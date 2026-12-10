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
#include "crosscorrelation.h"

#include <algorithm>
#include <cmath>

namespace math {

void CrossCorrelation::fft(std::vector<std::complex<float>> &data, bool inverse)
{
    const std::size_t n = data.size();
    for (std::size_t i = 1, j = 0; i < n; ++i) {
        std::size_t bit = n >> 1;
        for (; j & bit; bit >>= 1) {
            j ^= bit;
        }
        j ^= bit;
        if (i < j) {
            std::swap(data[i], data[j]);
        }
    }
    for (std::size_t len = 2; len <= n; len <<= 1) {
        const double angle = 2 * M_PI / static_cast<double>(len) * (inverse ? 1 : -1);
        const std::complex<double> step(std::cos(angle), std::sin(angle));
        for (std::size_t i = 0; i < n; i += len) {
            std::complex<double> w(1.0, 0.0);
            for (std::size_t k = 0; k < len / 2; ++k) {
                const std::complex<float> wf(static_cast<float>(w.real()), static_cast<float>(w.imag()));
                auto u = data[i + k];
                auto v = data[i + k + len / 2] * wf;
                data[i + k] = u + v;
                data[i + k + len / 2] = u - v;
                w *= step;
            }
        }
    }
}

void CrossCorrelation::setReference(const std::vector<float> &reference)
{
    m_window = reference.size();
    m_energy = 0;
    m_reference.assign(m_window * 2, std::complex<float>(0.f, 0.f));
    for (std::size_t i = 0; i < m_window; ++i) {
        m_reference[i] = reference[i];
        m_energy += static_cast<double>(reference[i]) * reference[i];
    }
    if (m_energy > 0) {
        fft(m_reference, false);
    }
}

std::size_t CrossCorrelation::window() const
{
    return m_window;
}

bool CrossCorrelation::valid() const
{
    return m_window > 0 && m_energy > 0;
}

CrossCorrelation::Peak CrossCorrelation::find(const std::vector<float> &signal) const
{
    Peak result;
    if (!valid() || signal.size() != m_window) {
        return result;
    }
    const std::size_t size = m_window * 2;
    std::vector<std::complex<float>> data(size, std::complex<float>(0.f, 0.f));
    double energy = 0;
    for (std::size_t i = 0; i < m_window; ++i) {
        data[i] = signal[i];
        energy += static_cast<double>(signal[i]) * signal[i];
    }
    if (energy <= 0) {
        return result;
    }

    fft(data, false);
    for (std::size_t i = 0; i < size; ++i) {
        data[i] = std::conj(m_reference[i]) * data[i];
    }
    fft(data, true);

    // index i holds lag i (i < window) or lag i - size; lag -window never overlaps
    float peak = 0;
    for (std::size_t i = 0; i < size; ++i) {
        if (i == m_window) {
            continue;
        }
        float value = std::abs(data[i].real());
        if (value > peak) {
            peak = value;
            result.lag = i < m_window ? static_cast<long>(i) : static_cast<long>(i) - static_cast<long>(size);
        }
    }
    // the inverse FFT is not normalised; also compensate the partial overlap at that lag
    const double overlap = static_cast<double>(m_window - static_cast<std::size_t>(std::labs(result.lag))) / m_window;
    const double coefficient = peak / static_cast<double>(size) / std::sqrt(m_energy * energy) / std::max(overlap, 0.1);
    result.coefficient = static_cast<float>(std::min(1.0, coefficient));
    return result;
}

} // namespace math
