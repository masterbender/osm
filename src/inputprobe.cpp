/**
 *  OSM
 *  Copyright (C) 2026  Open Sound Meter contributors

 *  This program is free software: you can redistribute it and/or modify
 *  it under the terms of the GNU General Public License as published by
 *  the Free Software Foundation, either version 3 of the License, or
 *  (at your option) any later version.

 *  This program is distributed in the hope that it will be useful,
 *  but WITHOUT ANY WARRANTY; without even the implied warranty of
 *  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 *  GNU General Public License for more details.

 *  You should have received a copy of the GNU General Public License
 *  along with this program.  If not, see <http://www.gnu.org/licenses/>.
 */
#include "inputprobe.h"

#include <algorithm>
#include <cmath>
#include <cstring>

#include "audio/client.h"
#include "audio/stream.h"
#include "generator/generatorthread.h"
#include "math/crosscorrelation.h"

namespace {

constexpr float SILENCE = -140.f;
constexpr int LEVEL_INTERVAL = 100;        // ms
constexpr int CORRELATION_INTERVAL = 1000; // ms
constexpr int PEAK_HOLD_TICKS = 10;        // 1 s at LEVEL_INTERVAL

float toDb(double value)
{
    if (value <= 0) {
        return SILENCE;
    }
    return std::max(SILENCE, static_cast<float>(10.0 * std::log10(value)));
}

//! correlation window: about half a second, as a power of two
std::size_t windowSize(unsigned int sampleRate)
{
    std::size_t size = 4096;
    while (size < sampleRate / 2 && size < 65536) {
        size <<= 1;
    }
    return size;
}

//! copy the last `count` samples of a ring buffer, oldest first
std::vector<float> unroll(const std::vector<float> &ring, std::size_t write, std::size_t count)
{
    std::vector<float> out(count);
    const std::size_t size = ring.size();
    const std::size_t start = (write + size - count) % size;
    for (std::size_t i = 0; i < count; ++i) {
        out[i] = ring[(start + i) % size];
    }
    return out;
}

} // namespace

InputProbe::InputProbe(QObject *parent) : QObject(parent),
    m_input(this)
{
    m_levelTimer.setInterval(LEVEL_INTERVAL);
    connect(&m_levelTimer, &QTimer::timeout, this, &InputProbe::updateLevels);

    m_correlationTimer.setInterval(CORRELATION_INTERVAL);
    connect(&m_correlationTimer, &QTimer::timeout, this, &InputProbe::updateCorrelation);

    auto generator = GeneratorThread::getInstance();
    if (generator) {
        m_generatorEnabled = generator->enabled();
        connect(generator, &GeneratorThread::sampleOut, this, &InputProbe::newGeneratorSample,
                Qt::DirectConnection);
        connect(generator, &GeneratorThread::enabledChanged, this, &InputProbe::onGeneratorEnabledChanged,
                Qt::QueuedConnection);
    }
}

InputProbe::~InputProbe()
{
    close();
}

QString InputProbe::deviceId() const
{
    return m_deviceId;
}

void InputProbe::setDeviceId(const QString &deviceId)
{
    if (m_deviceId == deviceId) {
        return;
    }
    m_deviceId = deviceId;
    emit deviceIdChanged();
    if (m_active) {
        close();
        open();
    } else {
        // still report the channel layout, so the wizard can list inputs before listening
        auto format = audio::Client::getInstance()->deviceInputFormat(m_deviceId);
        m_channelCount = format.channelCount;
        m_sampleRate = format.sampleRate;
        emit formatChanged();
    }
}

bool InputProbe::active() const
{
    return m_active;
}

void InputProbe::setActive(bool active)
{
    if (m_active == active) {
        return;
    }
    m_active = active;
    if (m_active) {
        open();
    } else {
        close();
    }
    emit activeChanged();
}

bool InputProbe::error() const
{
    return m_error;
}

int InputProbe::channelCount() const
{
    return static_cast<int>(m_channelCount);
}

int InputProbe::sampleRate() const
{
    return static_cast<int>(m_sampleRate);
}

QStringList InputProbe::channelNames() const
{
    auto client = audio::Client::getInstance();
    for (auto &device : client->getDeviceList()) {
        if (device.id() == m_deviceId) {
            auto names = device.inputChannels();
            while (static_cast<unsigned int>(names.size()) < m_channelCount) {
                names << QString::number(names.size() + 1);
            }
            return names;
        }
    }
    QStringList names;
    for (unsigned int i = 0; i < m_channelCount; ++i) {
        names << QString::number(i + 1);
    }
    return names;
}

QVariantList InputProbe::levels() const
{
    return m_levels;
}

QVariantList InputProbe::peaks() const
{
    return m_peakHold;
}

int InputProbe::signalCount() const
{
    int count = 0;
    for (auto &level : m_levels) {
        if (level.toFloat() > SIGNAL_THRESHOLD) {
            ++count;
        }
    }
    return count;
}

QVariantList InputProbe::correlations() const
{
    return m_correlations;
}

QVariantList InputProbe::lags() const
{
    return m_lags;
}

int InputProbe::loopChannel() const
{
    return m_loopChannel;
}

bool InputProbe::correlating() const
{
    return m_correlating;
}

int InputProbe::relativeDelay(int channel, int reference) const
{
    auto usable = [this](int i) {
        return i >= 0 && i < m_correlations.size() && m_correlations[i].toFloat() >= LAG_THRESHOLD;
    };
    if (!usable(channel) || !usable(reference)) {
        return 0;
    }
    return m_lags[channel].toInt() - m_lags[reference].toInt();
}

void InputProbe::open()
{
    if (m_deviceId.isEmpty()) {
        return;
    }
    auto client = audio::Client::getInstance();
    audio::Format format = client->deviceInputFormat(m_deviceId);

    {
        std::lock_guard<std::mutex> guard(m_mutex);
        m_channelCount = format.channelCount;
        m_sampleRate = format.sampleRate;
        m_sumSquares.assign(m_channelCount, 0.0);
        m_peaks.assign(m_channelCount, 0.f);
        m_frames = 0;
        auto window = windowSize(m_sampleRate);
        m_history.assign(m_channelCount, std::vector<float>(window, 0.f));
        m_historyWrite = 0;
        m_historyFilled = 0;
        m_generator.assign(window, 0.f);
        m_generatorWrite = 0;
        m_generatorFilled = 0;
    }
    m_levels.clear();
    m_peakHold.clear();
    m_peakHoldAge.assign(m_channelCount, 0);
    for (unsigned int i = 0; i < m_channelCount; ++i) {
        m_levels << SILENCE;
        m_peakHold << SILENCE;
    }
    resetCorrelation();
    emit formatChanged();
    emit levelsChanged();

    m_input.setCallback([this](const char *data, qint64 len) {
        writeData(data, len);
    });
    m_stream = client->openInput(m_deviceId, &m_input, format);
    bool error = (m_stream == nullptr);
    if (error != m_error) {
        m_error = error;
        emit errorChanged();
    }
    if (!m_stream) {
        return;
    }
    connect(m_stream, &audio::Stream::sampleRateChanged, this, [this]() {
        // reopen with the new format
        close();
        open();
    }, Qt::QueuedConnection);

    m_levelTimer.start();
    if (m_generatorEnabled) {
        m_correlationTimer.start();
    }
}

void InputProbe::close()
{
    m_levelTimer.stop();
    m_correlationTimer.stop();
    if (m_stream) {
        m_input.close();
        m_stream->disconnect(this);
        m_stream->close();
    }
    std::lock_guard<std::mutex> guard(m_mutex);
    m_stream = nullptr;
}

void InputProbe::writeData(const char *data, qint64 len)
{
    std::lock_guard<std::mutex> guard(m_mutex);
    if (!m_stream || m_channelCount == 0) {
        return;
    }
    const std::size_t frames = static_cast<std::size_t>(len) / (sizeof(float) * m_channelCount);
    const std::size_t historySize = m_history.empty() ? 0 : m_history[0].size();
    float sample;
    for (std::size_t frame = 0; frame < frames; ++frame) {
        for (unsigned int channel = 0; channel < m_channelCount; ++channel) {
            std::memcpy(&sample, data + (frame * m_channelCount + channel) * sizeof(float), sizeof(float));
            m_sumSquares[channel] += static_cast<double>(sample) * sample;
            m_peaks[channel] = std::max(m_peaks[channel], std::abs(sample));
            if (historySize) {
                m_history[channel][m_historyWrite] = sample;
            }
        }
        if (historySize) {
            m_historyWrite = (m_historyWrite + 1) % historySize;
            m_historyFilled = std::min(m_historyFilled + 1, historySize);
        }
    }
    m_frames += frames;
}

void InputProbe::newGeneratorSample(float sample)
{
    std::lock_guard<std::mutex> guard(m_mutex);
    if (m_generator.empty()) {
        return;
    }
    m_generator[m_generatorWrite] = sample;
    m_generatorWrite = (m_generatorWrite + 1) % m_generator.size();
    m_generatorFilled = std::min(m_generatorFilled + 1, m_generator.size());
}

void InputProbe::onGeneratorEnabledChanged(bool enabled)
{
    m_generatorEnabled = enabled;
    {
        std::lock_guard<std::mutex> guard(m_mutex);
        m_generatorFilled = 0;
        m_historyFilled = 0;
    }
    if (enabled && m_stream) {
        m_correlationTimer.start();
    } else {
        m_correlationTimer.stop();
        resetCorrelation();
    }
}

void InputProbe::resetCorrelation()
{
    m_correlations.clear();
    m_lags.clear();
    for (unsigned int i = 0; i < m_channelCount; ++i) {
        m_correlations << 0.f;
        m_lags << 0;
    }
    m_loopChannel = -1;
    m_correlating = false;
    emit correlationChanged();
}

void InputProbe::updateLevels()
{
    std::vector<double> sums;
    std::vector<float> peaks;
    unsigned long frames;
    {
        std::lock_guard<std::mutex> guard(m_mutex);
        sums = m_sumSquares;
        peaks = m_peaks;
        frames = m_frames;
        std::fill(m_sumSquares.begin(), m_sumSquares.end(), 0.0);
        std::fill(m_peaks.begin(), m_peaks.end(), 0.f);
        m_frames = 0;
    }
    if (static_cast<std::size_t>(m_levels.size()) != sums.size()) {
        return;
    }
    // audio buffers can be longer than one meter tick: keep the last values until data arrives,
    // and only fall to silence when the input stopped delivering for a while
    if (frames == 0 && ++m_emptyTicks < PEAK_HOLD_TICKS) {
        return;
    }
    if (frames) {
        m_emptyTicks = 0;
    }
    for (std::size_t i = 0; i < sums.size(); ++i) {
        float level = frames ? toDb(sums[i] / frames) : SILENCE;
        float peak = toDb(static_cast<double>(peaks[i]) * peaks[i]);
        m_levels[static_cast<int>(i)] = level;

        float held = m_peakHold[static_cast<int>(i)].toFloat();
        if (peak >= held || ++m_peakHoldAge[i] > PEAK_HOLD_TICKS) {
            m_peakHold[static_cast<int>(i)] = peak;
            m_peakHoldAge[i] = 0;
        }
    }
    emit levelsChanged();
}

void InputProbe::updateCorrelation()
{
    const auto generator = GeneratorThread::getInstance();
    if (!generator || !m_stream) {
        return;
    }
    // the generator must run at the input's sample rate, or the lags mean nothing
    auto outputFormat = audio::Client::getInstance()->deviceOutputFormat(generator->deviceId());
    if (outputFormat.sampleRate != m_sampleRate) {
        resetCorrelation();
        return;
    }

    std::vector<float> reference;
    std::vector<std::vector<float>> channels;
    {
        std::lock_guard<std::mutex> guard(m_mutex);
        const std::size_t window = m_generator.size();
        if (!window || m_historyFilled < window || m_generatorFilled < window) {
            return;
        }
        reference = unroll(m_generator, m_generatorWrite, window);
        channels.reserve(m_channelCount);
        for (unsigned int i = 0; i < m_channelCount; ++i) {
            channels.push_back(unroll(m_history[i], m_historyWrite, window));
        }
    }

    math::CrossCorrelation correlation;
    correlation.setReference(reference);
    if (!correlation.valid()) {
        resetCorrelation();
        return;
    }

    QVariantList correlations, lags;
    int loop = -1;
    float best = 0;
    for (unsigned int c = 0; c < channels.size(); ++c) {
        auto peak = correlation.find(channels[c]);
        correlations << peak.coefficient;
        lags << static_cast<int>(peak.lag);
        if (peak.coefficient >= LOOP_THRESHOLD && peak.coefficient > best) {
            best = peak.coefficient;
            loop = static_cast<int>(c);
        }
    }

    m_correlations = correlations;
    m_lags = lags;
    m_loopChannel = loop;
    m_correlating = true;
    emit correlationChanged();
}
