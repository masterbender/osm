#!/usr/bin/env bash
# Package a Linux build of Open Sound Meter as an AppImage, with linuxdeploy and its Qt plugin.
#
#   ./linux-appimage.sh <build dir> [version]
#
# <build dir> holds the OpenSoundMeter binary (qmake + make). The version defaults to
# `git describe`. qmake is taken from $QMAKE, then qmake6 or qmake on $PATH, and must be the Qt
# the build used. The tools are downloaded once into <build dir>/appimage-tools. Needs
# ImageMagick for the icon; without FUSE (containers, CI) set APPIMAGE_EXTRACT_AND_RUN=1.
# Writes OpenSoundMeter-<version>-linux-x86_64.AppImage to the current folder.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
BUILD="$(cd "${1:?usage: $0 <build dir> [version]}" && pwd)"
VERSION="${2:-$(git -C "$ROOT" describe --tags --always 2>/dev/null || echo dev)}"
OUT="$PWD"
TOOLS="$BUILD/appimage-tools"
WORK="$BUILD/appimage"

if [ ! -x "$BUILD/OpenSoundMeter" ]; then
    echo "no OpenSoundMeter binary in $BUILD: build first (qmake, make)" >&2
    exit 1
fi
QMAKE="${QMAKE:-$(command -v qmake6 || command -v qmake || true)}"
if [ -z "$QMAKE" ]; then
    echo "qmake not found: set QMAKE to the Qt 6 qmake the build used" >&2
    exit 1
fi
export QMAKE

mkdir -p "$TOOLS"
for tool in linuxdeploy linuxdeploy-plugin-qt; do
    if [ ! -x "$TOOLS/$tool" ]; then
        echo "downloading $tool"
        curl -fsSL -o "$TOOLS/$tool" \
            "https://github.com/linuxdeploy/$tool/releases/download/continuous/$tool-x86_64.AppImage"
        chmod +x "$TOOLS/$tool"
    fi
done
export PATH="$TOOLS:$PATH"
# the Qt plugin deploys the QML modules the sources import
export QML_SOURCES_PATHS="$ROOT/qml"
export LINUXDEPLOY_OUTPUT_VERSION="$VERSION"

rm -rf "$WORK"
mkdir -p "$WORK"
cd "$WORK"

# the desktop file's icon is "white"; AppImage icons may be at most 512 px
if command -v magick >/dev/null; then
    magick "$ROOT/icons/white.png" -resize 256x256 white.png
else
    convert "$ROOT/icons/white.png" -resize 256x256 white.png
fi

linuxdeploy --appdir AppDir \
    --executable "$BUILD/OpenSoundMeter" \
    --desktop-file "$ROOT/OpenSoundMeter.desktop" \
    --icon-file white.png \
    --plugin qt --output appimage

TARGET="$OUT/OpenSoundMeter-$VERSION-linux-x86_64.AppImage"
mv ./*.AppImage "$TARGET"
echo "packaged $TARGET"
