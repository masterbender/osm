/**
 *  OSM
 *  Copyright (C) 2021  Pavel Smokotnin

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
#ifndef AUTOSAVER_H
#define AUTOSAVER_H

#include <QTimer>
#include <QThread>
#include <QDateTime>
#include <QtQml>
#include <atomic>

class SourceList;
class Settings;

class AutoSaver : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_UNCREATABLE("AutoSaver is created in main.cpp")
    const QString FILE_KEY = "filename";
    /// when the workspace was last written to the autosave file (invalid until then)
    Q_PROPERTY(QDateTime lastSaved READ lastSaved NOTIFY lastSavedChanged)

public:
    explicit AutoSaver(Settings *settings, const std::shared_ptr<SourceList> &list);
    ~AutoSaver();

    QUrl fileName() const;
    QDateTime lastSaved() const;

    Q_INVOKABLE void save();
    Q_INVOKABLE void stop();

signals:
    void lastSavedChanged();

private:
    void load();

    Settings *m_settings;
    QTimer m_timer;
    QThread m_timerThread;
    std::shared_ptr<SourceList> m_sourceList;
    // written by the timer thread, read by QML: msecs since epoch, 0 = never
    std::atomic<qint64> m_lastSaved {0};
};

#endif // AUTOSAVER_H
