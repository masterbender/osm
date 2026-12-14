#ifndef REMOTE_METATYPES_H
#define REMOTE_METATYPES_H

#include <QMetaProperty>
#include <QMetaType>
#include <QVariant>

namespace remote {

/// Type id for the remote protocol's type switches: the QMetaType id, with every user type
/// (enums, gadgets) folded into QMetaType::User, as Qt 5's QVariant::UserType was.
inline int typeId(int id) noexcept
{
    return id >= QMetaType::User ? static_cast<int>(QMetaType::User) : id;
}
inline int typeId(const QMetaProperty &property) noexcept
{
    return typeId(property.typeId());
}
inline int typeId(const QVariant &value) noexcept
{
    return typeId(value.typeId());
}

} // namespace remote

#endif // REMOTE_METATYPES_H
