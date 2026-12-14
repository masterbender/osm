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
#ifndef INPUTPROBE_H
#define INPUTPROBE_H

#include <mutex>
#include <vector>
#include <QObject>
#include <QTimer>
#include <QVariantList>

#include "inputdevice.h"
#include "audio/deviceinfo.h"

namespace audio {
class Stream;
}

/**
 * @brief Listens to every channel of one input device without creating a measurement.
 *
 * Used by the setup wizard: it reports per-channel RMS and peak levels (dBFS) about ten times a
 * second, and, while the generator plays, cross-correlates each channel with the generator output.
 * A channel that carries the generator signal almost unchanged is reported as the loopback channel,
 * and the correlation lag of every channel gives the delay of each mic relative to the loopback.
 */
class InputProbe : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString deviceId READ deviceId WRITE setDeviceId NOTIFY deviceIdChanged)
    Q_PROPERTY(bool active READ active WRITE setActive NOTIFY activeChanged)
    Q_PROPERTY(bool error READ error NOTIFY errorChanged)
    Q_PROPERTY(int channelCount READ channelCount NOTIFY formatChanged)
    Q_PROPERTY(int sampleRate READ sampleRate NOTIFY formatChanged)
    Q_PROPERTY(QStringList channelNames READ channelNames NOTIFY formatChanged)

    //! RMS level per channel in dBFS (-140 when silent)
    Q_PROPERTY(QVariantList levels READ levels NOTIFY levelsChanged)
    //! peak level per channel in dBFS, held for about a second
    Q_PROPERTY(QVariantList peaks READ peaks NOTIFY levelsChanged)
    //! number of channels with a level above the signal threshold
    Q_PROPERTY(int signalCount READ signalCount NOTIFY levelsChanged)

    //! normalised correlation (0..1) of every channel with the generator output
    Q_PROPERTY(QVariantList correlations READ correlations NOTIFY correlationChanged)
    //! lag of every channel behind the generator output, in samples
    Q_PROPERTY(QVariantList lags READ lags NOTIFY correlationChanged)
    //! channel that carries the generator signal (loopback), or -1
    Q_PROPERTY(int loopChannel READ loopChannel NOTIFY correlationChanged)
    //! true when the generator plays and the probe can correlate with it
    Q_PROPERTY(bool correlating READ correlating NOTIFY correlationChanged)

public:
    explicit InputProbe(QObject *parent = nullptr);
    ~InputProbe();

    QString deviceId() const;
    void setDeviceId(const QString &deviceId);

    bool active() const;
    void setActive(bool active);

    bool error() const;
    int channelCount() const;
    int sampleRate() const;
    QStringList channelNames() const;

    QVariantList levels() const;
    QVariantList peaks() const;
    int signalCount() const;

    QVariantList correlations() const;
    QVariantList lags() const;
    int loopChannel() const;
    bool correlating() const;

    //! delay in samples of channel relative to the reference channel, from the generator correlation.
    //! Returns 0 if either channel has no usable correlation.
    Q_INVOKABLE int relativeDelay(int channel, int reference) const;

    //! level threshold that counts as "signal" (dBFS)
    static constexpr float SIGNAL_THRESHOLD = -60.f;
    //! correlation above which a channel is treated as a loopback
    static constexpr float LOOP_THRESHOLD = 0.8f;
    //! correlation above which a lag is trusted
    static constexpr float LAG_THRESHOLD = 0.2f;

signals:
    void deviceIdChanged();
    void activeChanged();
    void errorChanged();
    void formatChanged();
    void levelsChanged();
    void correlationChanged();

private slots:
    void updateLevels();
    void updateCorrelation();
    void onGeneratorEnabledChanged(bool enabled);

private:
    void open();
    void close();
    void writeData(const char *data, qint64 len);
    void newGeneratorSample(float sample);
    void resetCorrelation();

    QString m_deviceId;
    bool m_active = false;
    bool m_error = false;
    unsigned int m_channelCount = 0;
    unsigned int m_sampleRate = 0;

    InputDevice m_input;
    audio::Stream *m_stream = nullptr;

    // written by the audio thread, read by the GUI thread
    mutable std::mutex m_mutex;
    std::vector<double> m_sumSquares;
    std::vector<float> m_peaks;
    unsigned long m_frames = 0;

    // ring buffers for correlation: one per channel plus the generator
    std::vector<std::vector<float>> m_history;
    std::size_t m_historyWrite = 0;
    std::size_t m_historyFilled = 0;
    std::vector<float> m_generator;
    std::size_t m_generatorWrite = 0;
    std::size_t m_generatorFilled = 0;
    bool m_generatorEnabled = false;

    // GUI thread state
    QVariantList m_levels;
    QVariantList m_peakHold;
    std::vector<int> m_peakHoldAge;
    int m_emptyTicks = 0;
    QVariantList m_correlations;
    QVariantList m_lags;
    int m_loopChannel = -1;
    bool m_correlating = false;

    QTimer m_levelTimer;
    QTimer m_correlationTimer;
};

#endif // INPUTPROBE_H
