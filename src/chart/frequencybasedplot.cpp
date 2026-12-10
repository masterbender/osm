/**
 *  OSM
 *  Copyright (C) 2019  Pavel Smokotnin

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
#include "frequencybasedplot.h"
#include "frequencybasedserieshelper.h"
#include "magnitudeplot.h"
#include "phaseplot.h"
#include <cmath>
using namespace Chart;

namespace {

/// Evaluates a source's band splines at one frequency (see FrequencyBasedPlot::readout).
class ReadoutHelper : public FrequencyBasedSeriesHelper
{
public:
    explicit ReadoutHelper(const Shared::Source &source) : m_source(source) {}

    // same accumulation as MagnitudeSeriesNode in dB mode
    bool magnitude(float frequency, unsigned int pointsPerOctave, bool invert, float &magnitude, float &coherence)
    {
        float value = 0.f, coherenceSum = 0.f;
        bool found = false;
        auto accumulate = [&] (const unsigned int &i) {
            coherenceSum += m_source->coherence(i);
            value += (invert ? -1 : 1) * m_source->magnitude(i);
        };
        auto collected = [&] (const float &f1, const float &f2, const float a[4], const float c[4]) {
            if (!found && frequency >= f1 && frequency <= f2) {
                const float t = position(frequency, f1, f2);
                magnitude = a[0] + a[1] * t + a[2] * t * t + a[3] * t * t * t;
                coherence = c[0] + c[1] * t + c[2] * t * t + c[3] * t * t * t;
                found = true;
            }
            value = 0.f;
            coherenceSum = 0.f;
        };
        iterateForSpline<float, float>(pointsPerOctave, &value, &coherenceSum, accumulate, collected);
        return found;
    }

    // same accumulation as PhaseSeriesNode; rotate in radians
    bool phase(float frequency, unsigned int pointsPerOctave, float rotate, float &phase)
    {
        Complex value(0);
        float coherenceSum = 0.f;
        bool found = false;
        auto accumulate = [&] (const unsigned int &i) {
            value += m_source->phase(i);
            coherenceSum += m_source->coherence(i);
        };
        auto beforeSpline = [rotate] (const Complex *v, auto, const unsigned int &count) {
            return v->rotate(rotate) / count;
        };
        auto collected = [&] (const float &f1, const float &f2, const Complex a[4], const float *) {
            if (!found && frequency >= f1 && frequency <= f2) {
                const float t = position(frequency, f1, f2);
                const Complex v = a[0] + a[1] * t + a[2] * t * t + a[3] * t * t * t;
                phase = std::atan2(v.imag, v.real);
                found = true;
            }
            value = 0.f;
            coherenceSum = 0.f;
        };
        iterateForSpline<Complex, Complex>(pointsPerOctave, &value, &coherenceSum, accumulate, collected, beforeSpline);
        return found;
    }

protected:
    const Shared::Source &source() const override
    {
        return m_source;
    }

private:
    static float position(float frequency, float f1, float f2)
    {
        return f2 > f1 ? std::log(frequency / f1) / std::log(f2 / f1) : 0.f;
    }

    Shared::Source m_source;
};

} // namespace

FrequencyBasedPlot::FrequencyBasedPlot(Settings *settings, QQuickItem *parent): XYPlot(settings,
                                                                                           parent),
    m_pointsPerOctave(12), m_coherenceThreshold(0.7f), m_coherence(true)
{
    configureXAxis();
}
void FrequencyBasedPlot::setCoherenceThreshold(float coherenceThreshold) noexcept
{
    if (!qFuzzyCompare(m_coherenceThreshold, coherenceThreshold)) {
        m_coherenceThreshold = coherenceThreshold;
        emit coherenceThresholdChanged(m_coherenceThreshold);
        update();
    }
}

void FrequencyBasedPlot::configureXAxis()
{
    m_x.configure(AxisType::Logarithmic, 12.f, 96000.f);
    m_x.setUnit("Hz");
    m_x.setReset(20.f, 20'000.f);
    m_x.setISOLabels();
    m_x.reset();
}

bool FrequencyBasedPlot::isPointsPerOctaveValid(unsigned int &value) const
{
    return value >= 1 && value <= 48;
}

void FrequencyBasedPlot::setPointsPerOctave(unsigned int p) noexcept
{
    if (m_pointsPerOctave == p)
        return;

    if (isPointsPerOctaveValid(p)) {
        m_pointsPerOctave = p;
        emit pointsPerOctaveChanged(m_pointsPerOctave);
        update();
    }
}

bool FrequencyBasedPlot::coherence() const noexcept
{
    return  m_coherence;
}
void FrequencyBasedPlot::setCoherence(bool coherence) noexcept
{
    if (m_coherence == coherence)
        return;

    m_coherence = coherence;
    emit coherenceChanged(m_coherence);
    update();
}

float FrequencyBasedPlot::coherenceThreshold() const noexcept
{
    return m_coherenceThreshold;
}
void FrequencyBasedPlot::setSettings(Settings *settings) noexcept
{
    XYPlot::setSettings(settings);
    setCoherence(
        m_settings->reactValue<FrequencyBasedPlot, bool>("coherence", this,
                                                         &FrequencyBasedPlot::coherenceChanged, m_coherence).toBool());
    setCoherenceThreshold(
        m_settings->reactValue<FrequencyBasedPlot, float>("coherenceThreshold", this,
                                                          &FrequencyBasedPlot::coherenceThresholdChanged, m_coherenceThreshold).toFloat());
    setPointsPerOctave(
        m_settings->reactValue<FrequencyBasedPlot, unsigned int>("ppo", this,
                                                                 &FrequencyBasedPlot::pointsPerOctaveChanged, m_pointsPerOctave).toUInt());
}
void FrequencyBasedPlot::storeSettings() noexcept
{
    if (!m_settings)
        return;

    XYPlot::storeSettings();
    m_settings->setValue("coherence", m_coherence);
    m_settings->setValue("coherenceThreshold", m_coherenceThreshold);
    m_settings->setValue("ppo", m_pointsPerOctave);
}

unsigned int FrequencyBasedPlot::pointsPerOctave() const noexcept
{
    return m_pointsPerOctave;
}

QVariantMap FrequencyBasedPlot::readout(const Shared::Source &source, qreal frequency) const
{
    QVariantMap result{{"valid", false}};
    if (!source || frequency <= 0) {
        return result;
    }

    bool invert = false;
    float rotate = 0.f;
    if (auto magnitudePlot = dynamic_cast<const MagnitudePlot *>(this)) {
        invert = magnitudePlot->invert();
    }
    if (auto phasePlot = dynamic_cast<const PhasePlot *>(this)) {
        rotate = phasePlot->rotate() * static_cast<float>(-M_PI / 180.0);
    }

    ReadoutHelper helper(source);
    float magnitude = 0.f, coherence = 0.f, phase = 0.f;

    source->lock();
    const bool magnitudeFound = helper.magnitude(frequency, m_pointsPerOctave, invert, magnitude, coherence);
    const bool phaseFound = helper.phase(frequency, m_pointsPerOctave, rotate, phase);
    source->unlock();

    if (!magnitudeFound || !phaseFound || !std::isfinite(magnitude)) {
        return result;
    }
    result["valid"]     = true;
    result["magnitude"] = magnitude;
    result["phase"]     = phase * 180.0 / M_PI;
    result["coherence"] = std::clamp(coherence, 0.f, 1.f);
    return result;
}
