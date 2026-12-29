#!/usr/bin/env bash
# Build the small QML plugin (libkzmasksetter.so) and install the plasmoid
# into ~/.local/share/plasma/plasmoids/panel.maskfix.
set -euo pipefail

# Qt6 dev paths: override via QTBASE / QTDECLARATIVE if needed.
QTBASE="${QTBASE:-$(pkg-config --variable=prefix Qt6Core 2>/dev/null || true)}"
QTDECL="${QTDECL:-$(pkg-config --variable=prefix Qt6Qml 2>/dev/null || true)}"
if [ -z "$QTBASE" ] || [ -z "$QTDECL" ]; then
    echo "Set QTBASE and QTDECL to the Qt6 runtime prefixes (e.g. /nix/store/...-qtbase-6.12.1)." >&2
    echo "On NixOS you can get them with:" >&2
    echo "  QTBASE=\$(nix eval --raw nixpkgs#kdePackages.qtbase.outPath)" >&2
    echo "  QTDECL=\$(nix eval --raw nixpkgs#kdePackages.qtdeclarative.outPath)" >&2
    exit 1
fi

BUILD="$(mktemp -d)"
trap 'rm -rf "$BUILD"' EXIT
cp src/plugin/* "$BUILD/"
cd "$BUILD"

MOC="${QTBASE}/libexec/moc"
if [ ! -x "$MOC" ]; then MOC="$(command -v moc || true)"; fi
[ -n "$MOC" ] || { echo "moc not found" >&2; exit 1; }

"$MOC" masksetter.h -o moc_masksetter.cpp
"$MOC" -DQQmlEngineExtensionInterface_iid='"org.qt-project.Qt.QQmlEngineExtensionInterface"' \
    plugin.cpp -o plugin.moc

g++ -fPIC -shared -O2 -o libkzmasksetter.so \
    moc_masksetter.cpp plugin.cpp \
    -I. -I"${QTBASE}/include" -I"${QTBASE}/include/QtCore" -I"${QTBASE}/include/QtGui" \
    -I"${QTDECL}/include" -I"${QTDECL}/include/QtQml" -I"${QTDECL}/include/QtQuick" \
    -L"${QTBASE}/lib" -L"${QTDECL}/lib" \
    -lQt6Core -lQt6Qml -lQt6Quick

DEST="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids/panel.maskfix"
mkdir -p "$DEST/contents/ui/lib/kz/toxesfoxes/masksetter"
cp "$OLDPWD/plasmoid/metadata.json" "$DEST/"
cp "$OLDPWD/plasmoid/contents/ui/main.qml" "$DEST/contents/ui/"
cp "$OLDPWD/plasmoid/contents/ui/lib/kz/toxesfoxes/masksetter/qmldir" \
    "$DEST/contents/ui/lib/kz/toxesfoxes/masksetter/"
cp libkzmasksetter.so "$DEST/contents/ui/lib/kz/toxesfoxes/masksetter/"
echo "Installed to $DEST"
