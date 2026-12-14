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
#include "sourcemodel.h"
#include "sourcelist.h"
#include "source/group.h"
#include <algorithm>
#include <numeric>

SourceModel::SourceModel(QObject *parent)
    : QAbstractListModel(parent), m_list(nullptr), m_sectioned(false), m_order(), m_moveAnnounced(false),
      m_sectionCounts(), m_filter(),
      m_addNone(false), m_addAll(false), m_unrollGroups(false),
      m_noneIndex(-1), m_allIndex(-1),
      m_noneTitle("None"), m_allTitle("All")
{
}

int SourceModel::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid() || !m_list)
        return 0;
    return m_order.size();
}

QVariant SourceModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || !m_list || index.row() >= m_order.size())
        return QVariant();

    auto j = m_order[index.row()];
    const Shared::Source &source = m_list->get(j);
    QVariant r = {};
    switch (role) {
    case NameRole:
        r.setValue(source ? source->objectName() : m_noneTitle);
        break;

    case SourceRole:
        if (source) {
            r.setValue(source);
        }
        break;

    case TitleRole:
        if (j == m_noneIndex) {
            r.setValue(m_noneTitle);
        } else if (j == m_allIndex) {
            r.setValue(m_allTitle);
        } else {
            r.setValue(source ? source->name() : "");
        }
        break;

    case CheckedRole:
        r.setValue(m_list->isChecked(source ? source->uuid() : QUuid()));
        break;

    case ColorRole:
        r.setValue(source ? source->color() : QColor());
        break;

    case SectionRole:
        // the section the row is placed in (a group's content may have changed since)
        r.setValue(j < m_ranks.size() && m_sectioned ? sectionName(m_ranks[j]) : section(source));
        break;
    }

    return r;
}

Qt::ItemFlags SourceModel::flags(const QModelIndex &index) const
{
    if (!index.isValid())
        return Qt::NoItemFlags;

    return Qt::ItemIsSelectable;
}

QHash<int, QByteArray> SourceModel::roleNames() const
{
    QHash<int, QByteArray> names;
    names[SourceRole]   = "source";
    names[NameRole]     = "name";
    names[TitleRole]    = "title";
    names[CheckedRole]  = "checked";
    names[ColorRole]    = "color";
    names[SectionRole]  = "section";
    return names;
}

SourceList *SourceModel::list() const
{
    return m_list;
}

void SourceModel::setList(SourceList *list)
{
    beginResetModel();

    if (m_addAll || m_addNone || !m_filter.isNull() || m_unrollGroups) {
        list = list->clone(this, filter(), m_unrollGroups);
    }

    if (m_addNone) {
        m_noneIndex = list->appendNone();
    }
    if (m_addAll) {
        m_allIndex = list->appendAll();
        if (m_addNone) {
            m_noneIndex ++;
        }
    }

    if (m_list)
        m_list->disconnect(this);

    if (m_list != list) {
        m_list = list;
        emit listChanged();
    }

    m_ranks = listSections();
    m_order = orderFor(m_ranks);
    m_moveAnnounced = false;
    applyOrder(m_order);
    m_watched.clear();

    if (m_list) {
        if (m_sectioned) {
            watchGroups(m_list);
        }
        // The item is already in the list here, but the rows still follow m_order,
        // so announcing the insert now is consistent for the views.
        // These keep the sections the rows already have and only add, drop or move one row:
        // a group that changes section with its content is moved by refreshSections().
        connect(m_list, &SourceList::postItemAppended, this, [ = ](const Shared::Source &item) {
            auto ranks = m_ranks;
            ranks.append(m_sectioned ? sectionRank(section(item)) : 0);
            auto order = orderFor(ranks);
            const int row = order.indexOf(m_list->size() - 1);
            beginInsertRows(QModelIndex(), row, row);
            m_ranks = ranks;
            m_order = order;
            endInsertRows();
            applyOrder(m_order);
            if (m_sectioned) {
                watchGroups(m_list);
            }
        });

        connect(m_list, &SourceList::preItemRemoved, this, [ = ](auto uuid) {
            m_removedIndex = m_list->getIndexByUUid(uuid);
            const int row = m_order.indexOf(m_removedIndex);
            beginRemoveRows(QModelIndex(), row, row);
        });
        connect(m_list, &SourceList::postItemRemoved, this, [ = ]() {
            if (m_removedIndex >= 0 && m_removedIndex < m_ranks.size()) {
                m_ranks.removeAt(m_removedIndex);
            }
            m_removedIndex = -1;
            m_order = orderFor(m_ranks);
            endRemoveRows();
            applyOrder(m_order);
        });

        // SourceList::move takes the item at `from` and inserts it at `to`.
        // Items keep their section, so this is a single row move here as well.
        connect(m_list, &SourceList::preItemMoved, this, [ = ](int from, int to) {
            auto ranks = m_ranks;
            if (from < 0 || from >= ranks.size() || to < 0 || to >= ranks.size()) {
                return;
            }
            const int moved = ranks.takeAt(from);
            ranks.insert(to, moved);
            const auto order = orderFor(ranks);
            m_movedRanks = ranks;

            const int oldRow = m_order.indexOf(from);
            const int newRow = order.indexOf(to);
            m_moveAnnounced = oldRow != newRow;
            if (m_moveAnnounced) {
                beginMoveRows(QModelIndex(), oldRow, oldRow, QModelIndex(), newRow > oldRow ? newRow + 1 : newRow);
            }
        });
        connect(m_list, &SourceList::postItemMoved, this, [ = ]() {
            if (m_movedRanks.size() == m_ranks.size()) {
                m_ranks = m_movedRanks;
            }
            m_movedRanks.clear();
            m_order = orderFor(m_ranks);
            if (m_moveAnnounced) {
                m_moveAnnounced = false;
                endMoveRows();
            }
        });

        connect(m_list, &SourceList::postItemChanged, this, &SourceModel::itemChanged);
        connect(m_list, &SourceList::countChanged, this, &SourceModel::countChanged);
    }
    endResetModel();
}

int SourceModel::count() const noexcept
{
    auto cnt = m_list ? m_list->count() : 0;
    if (m_noneIndex > -1) {
        cnt--;
    }
    if (m_allIndex > -1) {
        cnt--;
    }
    return std::max(cnt, 0);
}

int SourceModel::indexOf(const QUuid &item) const noexcept
{
    return rowOf(m_list->indexOf(item));
}

QUuid SourceModel::get(const int &index) const noexcept
{
    return m_list->getUUid(listIndex(index));
}

Shared::Source SourceModel::getShared(const int &index) const noexcept
{
    return m_list->get(listIndex(index));
}

int SourceModel::listIndex(int row) const noexcept
{
    return row >= 0 && row < m_order.size() ? m_order[row] : -1;
}

int SourceModel::rowOf(int listIndex) const noexcept
{
    return listIndex < 0 ? -1 : m_order.indexOf(listIndex);
}

QString SourceModel::sectionAt(int row) const noexcept
{
    const int index = listIndex(row);
    if (index < 0 || !m_list) {
        return QString();
    }
    return index < m_ranks.size() && m_sectioned ? sectionName(m_ranks[index]) : section(m_list->get(index));
}

void SourceModel::check(const int &index, const bool &checked) noexcept
{
    if (index == m_allIndex) {
        m_list->checkAll();
    } else if (index == m_noneIndex) {
        m_list->uncheckAll();
    } else if (checked) {
        m_list->check(get(index));
    } else {
        m_list->uncheck(get(index));
    }
    emit checkedChanged();
}

int SourceModel::checkedCount() const
{
    return m_list->checkedCount();
}

QUuid SourceModel::firstChecked() const noexcept
{
    return m_list->firstChecked();
}

bool SourceModel::addNone() const noexcept
{
    return m_addNone;
}

void SourceModel::setAddNone(bool addNone) noexcept
{
    m_addNone = addNone;
    emit addNoneChanged();
}

QString SourceModel::noneTitle() const
{
    return m_noneTitle;
}

void SourceModel::setNoneTitle(const QString &noneTitle)
{
    m_noneTitle = noneTitle;
}

bool SourceModel::addAll() const
{
    return m_addAll;
}

void SourceModel::setAddAll(bool addAll)
{
    m_addAll = addAll;
    emit addAllChanged();
}

QString SourceModel::allTitle() const
{
    return m_allTitle;
}

void SourceModel::setAllTitle(const QString &allTitle)
{
    m_allTitle = allTitle;
}

QList<QUuid> SourceModel::checked() const
{
    return m_list->checked();
}

void SourceModel::setChecked(const QList<QUuid> &selected)
{
    m_list->setChecked(selected);
}

QUuid SourceModel::filter() const
{
    return m_filter;
}

void SourceModel::setFilter(const QUuid filter)
{
    if (m_filter != filter) {
        m_filter = filter;
        emit filterChanged();
    }
}

void SourceModel::itemChanged(const Shared::Source &item, const QVector<int> &roles)
{
    auto index = indexOf(item->uuid());
    if (index < 0) {
        return;
    }
    emit dataChanged(createIndex(index, 0), createIndex(index, 0), roles );
}

bool SourceModel::sectioned() const noexcept
{
    return m_sectioned;
}

void SourceModel::setSectioned(bool sectioned)
{
    if (m_sectioned == sectioned) {
        return;
    }
    beginResetModel();
    m_sectioned = sectioned;
    m_ranks = listSections();
    m_order = orderFor(m_ranks);
    endResetModel();
    applyOrder(m_order);
    if (m_sectioned && m_list) {
        watchGroups(m_list);
    }
    emit sectionedChanged();
}

QVariantMap SourceModel::sectionCounts() const noexcept
{
    return m_sectionCounts;
}

namespace {
/// a group holding stored traces only (nested groups may be empty) is listed with them
bool holdsStoredOnly(const SourceList *list, bool top)
{
    if (top && list->size() == 0) {
        return false;
    }
    for (auto &item : list->items()) {
        if (!item) {
            continue;
        }
        const auto type = item->objectName();
        if (type == "Stored" || type == "RemoteStored") {
            continue;
        }
        auto group = std::dynamic_pointer_cast<Source::Group>(item);
        if (!group || !holdsStoredOnly(group->sourceList(), false)) {
            return false;
        }
    }
    return true;
}
} // namespace

QString SourceModel::section(const Shared::Source &source) noexcept
{
    if (!source) {
        return "math";
    }
    const auto type = source->objectName();
    if (type == "Measurement" || type == "RemoteMeasurement") {
        return "live";
    }
    if (type == "Stored" || type == "RemoteStored") {
        return "stored";
    }
    if (type == "Group") {
        auto group = std::dynamic_pointer_cast<Source::Group>(source);
        return group && holdsStoredOnly(group->sourceList(), true) ? "stored" : "groups";
    }
    if (type == "RemoteGroup") {
        return "groups";
    }
    return "math"; // Union, Windowing, Filter, Equalizer, StandardLine, other remote items
}

QString SourceModel::sectionName(int rank) noexcept
{
    switch (rank) {
    case 0: return "live";
    case 1: return "math";
    case 2: return "groups";
    }
    return "stored";
}

int SourceModel::sectionRank(const QString &section) noexcept
{
    if (section == "live")   return 0;
    if (section == "math")   return 1;
    if (section == "groups") return 2;
    return 3;
}

QVector<int> SourceModel::listSections() const
{
    QVector<int> ranks;
    if (!m_list) {
        return ranks;
    }
    const int size = m_list->size();
    ranks.reserve(size);
    for (int i = 0; i < size; ++i) {
        ranks.append(m_sectioned ? sectionRank(section(m_list->get(i))) : 0);
    }
    return ranks;
}

QVector<int> SourceModel::orderFor(const QVector<int> &ranks) const
{
    QVector<int> order(ranks.size());
    std::iota(order.begin(), order.end(), 0);
    std::stable_sort(order.begin(), order.end(), [&ranks](int a, int b) {
        return ranks[a] < ranks[b];
    });
    return order;
}

void SourceModel::applyOrder(const QVector<int> &order)
{
    if (!m_sectioned || !m_list) {
        return;
    }
    QVariantMap counts;
    for (auto index : order) {
        auto key = index < m_ranks.size() ? sectionName(m_ranks[index]) : section(m_list->get(index));
        counts[key] = counts.value(key, 0).toInt() + 1;
    }
    if (counts != m_sectionCounts) {
        m_sectionCounts = counts;
        emit sectionCountsChanged();
    }
}

void SourceModel::watchGroups(const SourceList *list)
{
    for (auto &item : list->items()) {
        auto group = std::dynamic_pointer_cast<Source::Group>(item);
        if (!group) {
            continue;
        }
        const SourceList *groupList = group->sourceList();
        if (!m_watched.contains(groupList)) {
            m_watched.insert(groupList);
            // queued: the group's list is still busy with the change when these fire
            connect(groupList, &SourceList::postItemAppended, this, &SourceModel::refreshSections,
                    Qt::QueuedConnection);
            connect(groupList, &SourceList::postItemRemoved, this, &SourceModel::refreshSections,
                    Qt::QueuedConnection);
            connect(groupList, &QObject::destroyed, this, [this, groupList]() {
                m_watched.remove(groupList);
            });
        }
        watchGroups(groupList);
    }
}

void SourceModel::refreshSections()
{
    if (!m_sectioned || !m_list) {
        return;
    }
    watchGroups(m_list);
    auto ranks = listSections();
    if (ranks != m_ranks) {
        // a group changed section: rare (a user action), so a reset is fine
        beginResetModel();
        m_ranks = ranks;
        m_order = orderFor(m_ranks);
        endResetModel();
    }
    applyOrder(m_order);
}

bool SourceModel::unrollGroups() const
{
    return m_unrollGroups;
}

void SourceModel::setUnrollGroups(bool newUnrollGroups)
{
    if (m_unrollGroups == newUnrollGroups)
        return;
    m_unrollGroups = newUnrollGroups;
    emit unrollGroupsChanged();
}
