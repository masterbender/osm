/**
 *  OSM
 *  Copyright (C) 2024  Pavel Smokotnin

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
#include "shortcuts.h"

const QVector<Shortcuts::Definition> Shortcuts::m_definitions = {
    //project
    {"newProject",         "Project",      "new project",                                   "Ctrl+N"},
    {"saveProject",        "Project",      "save current measurements and stores",          "Ctrl+S"},
    {"openProject",        "Project",      "open saved project",                            "Ctrl+O"},
    {"importData",         "Project",      "import data",                                   "Ctrl+I"},
    {"quit",               "Project",      "quit application",                              "Ctrl+Q"},

    //measurements
    {"addMeasurement",     "Measurements", "append new measurement",                        "Ctrl+A"},
    {"addMathSource",      "Measurements", "append new math source",                        "Ctrl+M"},
    {"addStandardLine",    "Measurements", "append new equal Loudness contour",              "Ctrl+L"},
    {"addFilter",          "Measurements", "append new filter",                             "Ctrl+F"},
    {"addEqualizer",       "Measurements", "append new equalizer",                          "Ctrl+E"},
    {"addWindowing",       "Measurements", "append new windowing",                          "Ctrl+W"},
    {"storeAll",           "Measurements", "store all measurements",                        "Ctrl+X"},
    {"resetAverages",      "Measurements", "reset averages",                                "Ctrl+R"},
    {"storeCurrent",       "Measurements", "store current measurement",                     "Ctrl+C"},
    {"estimatedDelay",     "Measurements", "apply estimated delay for current measurements", "Ctrl+9"},

    //generator
    {"generatorToggle",    "Generator",    "enable/disable generator",                      "Ctrl+G"},

    //charts
    {"showChart1",         "Charts",       "show 1 chart",                                  "Ctrl+1"},
    {"showChart2",         "Charts",       "show 2 charts",                                 "Ctrl+2"},
    {"showChart3",         "Charts",       "show 3 charts",                                 "Ctrl+3"},
    {"chartsEqualHeights", "Charts",       "equal heights",                                 "Ctrl+4"},
    {"showHiddenSources",  "Charts",       "show hidden sources",                           "Ctrl+5"},

    //tools
    {"addGroup",           "Tools",        "add group",                                    "Ctrl+0"},
    {"showTarget",         "Tools",        "show target trace",                            "Ctrl+T"},
    {"darkMode",           "Tools",        "toggle dark mode",                             "Ctrl+D"},
    {"calculator",         "Tools",        "show calculator",                              "Ctrl+K"},
    {"showShortcuts",      "Tools",        "show keys combinations",                       "F1"},
    {"showAbout",          "Tools",        "show info",                                    "F2"},
    {"checkUpdate",        "Tools",        "check for update",                             "F3"},
};

Shortcuts::Shortcuts(Settings *settings, QObject *parent) : QAbstractListModel(parent),
    m_settings(settings)
{
    for (const auto &definition : m_definitions) {
        QString stored = m_settings ?
                          m_settings->value(definition.id, definition.defaultSequence).toString() :
                          definition.defaultSequence;
        m_current.insert(definition.id, stored);
    }
}

QHash<int, QByteArray> Shortcuts::roleNames() const
{
    return {
        {IdRole,              "id"},
        {CategoryRole,        "category"},
        {DescriptionRole,     "description"},
        {SequenceRole,        "sequence"},
        {DefaultSequenceRole, "defaultSequence"},
        {IsDefaultRole,       "isDefault"},
    };
}

int Shortcuts::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid()) {
        return 0;
    }
    return m_definitions.size();
}

QVariant Shortcuts::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_definitions.size()) {
        return QVariant();
    }
    const auto &definition = m_definitions.at(index.row());

    switch (role) {
    case IdRole:
        return definition.id;
    case CategoryRole:
        return definition.category;
    case DescriptionRole:
        return definition.description;
    case SequenceRole:
        return m_current.value(definition.id);
    case DefaultSequenceRole:
        return definition.defaultSequence;
    case IsDefaultRole:
        return m_current.value(definition.id) == definition.defaultSequence;
    default:
        return QVariant();
    }
}

QVariantMap Shortcuts::sequences() const
{
    QVariantMap map;
    for (auto it = m_current.constBegin(); it != m_current.constEnd(); ++it) {
        map.insert(it.key(), it.value());
    }
    return map;
}

QString Shortcuts::sequence(const QString &id) const
{
    return m_current.value(id);
}

QString Shortcuts::defaultSequence(const QString &id) const
{
    int i = indexOf(id);
    return i >= 0 ? m_definitions.at(i).defaultSequence : QString();
}

void Shortcuts::setSequence(const QString &id, const QString &sequence)
{
    if (indexOf(id) < 0 || m_current.value(id) == sequence) {
        return;
    }
    m_current.insert(id, sequence);
    if (m_settings) {
        m_settings->setValue(id, sequence);
    }

    int row = indexOf(id);
    auto modelIndex = index(row);
    emit dataChanged(modelIndex, modelIndex);
    emit sequencesChanged();
}

void Shortcuts::resetToDefault(const QString &id)
{
    int i = indexOf(id);
    if (i < 0) {
        return;
    }
    setSequence(id, m_definitions.at(i).defaultSequence);
}

void Shortcuts::resetAll()
{
    for (const auto &definition : m_definitions) {
        setSequence(definition.id, definition.defaultSequence);
    }
}

QString Shortcuts::ownerOf(const QString &sequence, const QString &excludingId) const
{
    if (sequence.isEmpty()) {
        return QString();
    }
    for (auto it = m_current.constBegin(); it != m_current.constEnd(); ++it) {
        if (it.key() != excludingId && it.value() == sequence) {
            return it.key();
        }
    }
    return QString();
}

int Shortcuts::indexOf(const QString &id) const
{
    for (int i = 0; i < m_definitions.size(); ++i) {
        if (m_definitions.at(i).id == id) {
            return i;
        }
    }
    return -1;
}
