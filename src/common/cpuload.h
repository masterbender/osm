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
#ifndef CPULOAD_H
#define CPULOAD_H

#include <QObject>
#include <QTimer>
#include <QElapsedTimer>

/**
 * CPU time this process used over the last second, as a share of the whole machine
 * (100 % = every core busy). Samples once a second while it exists.
 */
class CpuLoad : public QObject
{
    Q_OBJECT
    Q_PROPERTY(float load READ load NOTIFY loadChanged)
    Q_PROPERTY(int cores READ cores CONSTANT)

public:
    explicit CpuLoad(QObject *parent = nullptr);

    float load() const noexcept;
    int cores() const noexcept;

signals:
    void loadChanged();

private:
    void sample();
    static double processSeconds();

    QTimer m_timer;
    QElapsedTimer m_wall;
    double m_lastCpu;
    float m_load;
    int m_cores;
};

#endif // CPULOAD_H
