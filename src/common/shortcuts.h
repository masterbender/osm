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
#ifndef SHORTCUTS_H
#define SHORTCUTS_H

#include <QAbstractListModel>
#include <QVariantMap>
#include "settings.h"

class Shortcuts : public QAbstractListModel
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap sequences READ sequences NOTIFY sequencesChanged)

public:
    explicit Shortcuts(Settings *settings = nullptr, QObject *parent = nullptr);

    enum Roles {
        IdRole = Qt::UserRole + 1,
        CategoryRole,
        DescriptionRole,
        SequenceRole,
        DefaultSequenceRole,
        IsDefaultRole
    };

    QHash<int, QByteArray> roleNames() const override;
    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;

    QVariantMap sequences() const;

    Q_INVOKABLE QString sequence(const QString &id) const;
    Q_INVOKABLE QString defaultSequence(const QString &id) const;
    Q_INVOKABLE void setSequence(const QString &id, const QString &sequence);
    Q_INVOKABLE void resetToDefault(const QString &id);
    Q_INVOKABLE void resetAll();

    //returns the id of another action already bound to sequence (excluding excludingId), or "" if none
    Q_INVOKABLE QString ownerOf(const QString &sequence, const QString &excludingId) const;

signals:
    void sequencesChanged();

private:
    struct Definition {
        QString id;
        QString category;
        QString description;
        QString defaultSequence;
    };

    int indexOf(const QString &id) const;

    static const QVector<Definition> m_definitions;

    Settings *m_settings;
    QMap<QString, QString> m_current;
};

#endif // SHORTCUTS_H
