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
#ifndef MATH_CROSSCORRELATION_H
#define MATH_CROSSCORRELATION_H

#include <complex>
#include <vector>

namespace math {

/**
 * @brief FFT cross-correlation of signals against one reference.
 *
 * Both the reference and every signal are windows of the same length. The lag is positive when
 * the signal is behind the reference. The coefficient is the normalised correlation (0..1, polarity
 * ignored), corrected for the partial overlap at that lag.
 */
class CrossCorrelation
{
public:
    struct Peak {
        float coefficient = 0.f;
        long lag = 0;
    };

    //! set the reference window; its length must be a power of two
    void setReference(const std::vector<float> &reference);
    std::size_t window() const;
    bool valid() const;

    Peak find(const std::vector<float> &signal) const;

    //! in-place radix-2 FFT, size must be a power of two
    static void fft(std::vector<std::complex<float>> &data, bool inverse);

private:
    std::vector<std::complex<float>> m_reference;
    std::size_t m_window = 0;
    double m_energy = 0;
};

} // namespace math

#endif // MATH_CROSSCORRELATION_H
