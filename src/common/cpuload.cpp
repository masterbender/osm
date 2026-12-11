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
#include "cpuload.h"
#include <QThread>
#include <algorithm>

#ifdef Q_OS_WINDOWS
#define NOMINMAX
#include <windows.h>
#else
#include <sys/resource.h>
#endif

CpuLoad::CpuLoad(QObject *parent) : QObject(parent), m_timer(), m_wall(), m_lastCpu(processSeconds()),
    m_load(0), m_cores(std::max(1, QThread::idealThreadCount()))
{
    m_wall.start();
    m_timer.setInterval(1000);
    connect(&m_timer, &QTimer::timeout, this, &CpuLoad::sample);
    m_timer.start();
}

float CpuLoad::load() const noexcept
{
    return m_load;
}

int CpuLoad::cores() const noexcept
{
    return m_cores;
}

void CpuLoad::sample()
{
    auto cpu = processSeconds();
    auto wall = m_wall.restart() / 1000.0;
    if (wall <= 0) {
        return;
    }
    auto load = static_cast<float>(100.0 * (cpu - m_lastCpu) / wall / m_cores);
    m_lastCpu = cpu;
    load = std::clamp(load, 0.f, 100.f);
    if (!qFuzzyCompare(load, m_load)) {
        m_load = load;
        emit loadChanged();
    }
}

double CpuLoad::processSeconds()
{
#ifdef Q_OS_WINDOWS
    FILETIME creation, exit, kernel, user;
    if (!GetProcessTimes(GetCurrentProcess(), &creation, &exit, &kernel, &user)) {
        return 0;
    }
    auto toSeconds = [](const FILETIME & t) {
        ULARGE_INTEGER v;
        v.LowPart = t.dwLowDateTime;
        v.HighPart = t.dwHighDateTime;
        return v.QuadPart / 1e7; // 100 ns units
    };
    return toSeconds(kernel) + toSeconds(user);
#else
    rusage usage;
    if (getrusage(RUSAGE_SELF, &usage) != 0) {
        return 0;
    }
    auto toSeconds = [](const timeval & t) {
        return t.tv_sec + t.tv_usec / 1e6;
    };
    return toSeconds(usage.ru_utime) + toSeconds(usage.ru_stime);
#endif
}
