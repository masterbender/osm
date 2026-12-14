#!/usr/bin/env bash
# Rebuild Open Sound Meter out-of-tree and launch it (QML warnings go to this terminal).
#
#   ./dev.sh            incremental build + run
#   ./dev.sh --clean    wipe build-dev/ first
#   ./dev.sh --no-run   build only
#
# Qt 6.8 or newer is required (developed on 6.12 LTS). qmake is taken from $QMAKE, then
# Homebrew's qt, then qmake6 or qmake on $PATH.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
BUILD="$ROOT/build-dev"
RUN=1

for arg in "$@"; do
    case "$arg" in
        --clean)  rm -rf "$BUILD" ;;
        --no-run) RUN=0 ;;
        *) echo "unknown option: $arg" >&2; exit 2 ;;
    esac
done

QMAKE="${QMAKE:-}"
if [ -z "$QMAKE" ]; then
    if command -v brew >/dev/null 2>&1 && [ -x "$(brew --prefix qt 2>/dev/null)/bin/qmake6" ]; then
        QMAKE="$(brew --prefix qt)/bin/qmake6"
    elif command -v qmake6 >/dev/null 2>&1; then
        QMAKE="qmake6"
    else
        QMAKE="qmake"
    fi
fi

# start clean when the Qt version changes: objects built against another Qt would still link
QT_VERSION="$("$QMAKE" -query QT_VERSION)"
if [ -f "$BUILD/.qt-version" ] && [ "$(cat "$BUILD/.qt-version")" != "$QT_VERSION" ]; then
    echo "Qt changed from $(cat "$BUILD/.qt-version") to $QT_VERSION: rebuilding from scratch"
    rm -rf "$BUILD"
elif [ -d "$BUILD" ] && [ ! -f "$BUILD/.qt-version" ]; then
    rm -rf "$BUILD"
fi
mkdir -p "$BUILD"
echo "$QT_VERSION" > "$BUILD/.qt-version"
cd "$BUILD"

# re-run qmake when the project or resource list changed (new QML files are added to qml.qrc)
if [ ! -f Makefile ] || [ "$ROOT/OpenSoundMeter.pro" -nt Makefile ] || [ "$ROOT/qml.qrc" -nt Makefile ]; then
    "$QMAKE" "$ROOT/OpenSoundMeter.pro"
fi

JOBS="$(sysctl -n hw.ncpu 2>/dev/null || nproc 2>/dev/null || echo 4)"
make -j"$JOBS"

[ "$RUN" -eq 1 ] || exit 0

if [ -x "$BUILD/OpenSoundMeter.app/Contents/MacOS/OpenSoundMeter" ]; then
    exec "$BUILD/OpenSoundMeter.app/Contents/MacOS/OpenSoundMeter"
else
    exec "$BUILD/OpenSoundMeter"
fi
