# panel.maskfix — selective click-through for KDE Plasma 6 panels

Makes **empty / transparent areas of KDE Plasma panels pass clicks through** to
windows underneath, while keeping panel widgets (launcher, clock, system tray,
taskbar icons) clickable — and keeps the whole panel clickable in Edit Mode.

No Plasma rebuild, no auto-hide, no floating panels, no removal of
[Panel Colorizer](https://github.com/luisbocanegra/plasma-panel-colorizer).

## Why this is needed

Plasma 6's `PanelView::updateMask()` assigns a full-panel input mask to panels
with a transparent / SVG-less background. That means every click on the panel
is captured by `plasmashell`, even where nothing is drawn. Panel Colorizer's
`NoBackground` mode hits the same problem. Existing community widgets such as
`plasma-panel-passthrough` are all-or-nothing (either the whole panel is
clickable or the whole panel passes clicks through), which breaks taskbars.

## How it works

A tiny (~80 KB) Qt6 QML extension plugin (`libkzmasksetter.so`) plus a
zero-geometry Plasmoid (`panel.maskfix`) installed on each panel. Every 500 ms
the Plasmoid calls `MaskSetter::computeMask()` on the panel's root `QQuickItem`
and sets the `QQuickWindow`'s input mask to the union of the rects of:

1. `AppletContainer_*` items **smaller than the panel in both dimensions** —
   ordinary Plasma widget containers (clock, launcher, tray, etc.). This
   excludes Colorizer's full-panel background `AppletContainer`.
2. `Task_QMLTYPE_*` items — the individual task icons that Panel Colorizer's
   widget islands / `TaskList` creates. Their parent container spans the whole
   panel, so they cannot be found from container geometry alone.

In Edit Mode the mask is cleared so the panel remains fully editable.

## Compatibility / caveats

- Tested on **KDE Plasma 6.8.4** with **Panel Colorizer** (`islandsEnabled=true`,
  `Transparent` preset, `nativePanel.background.enabled=false`), Qt 6.12.1.
- The mask rules match QML meta-object class names (`AppletContainer_*`,
  `Task_QMLTYPE_*`), so they are heuristic and may need adjustment for other
  Plasma versions or task manager / Colorizer configurations.
- Running two instances of the Plasmoid on the same panel is harmless but
  redundant; install once per panel.
- If you use a different compositor than KWin / Wayland, `QWindow::setMask()`
  support may differ.

## Build & install

Requires Qt6 Core/Quick/Qml development headers (`moc`, `g++`) and
`plasmashell` 6.x. On NixOS:

```bash
export QTBASE=$(nix eval --raw nixpkgs#kdePackages.qtbase.outPath)
export QTDECL=$(nix eval --raw nixpkgs#kdePackages.qtdeclarative.outPath)
./build.sh
./install.sh
```

On other distributions, set `QTBASE` / `QTDECL` to the Qt6 prefix (e.g.
`/usr`, where `moc` is usually `/usr/lib/qt6/libexec/moc`).

`build.sh` compiles the plugin and installs the Plasmoid into
`~/.local/share/plasma/plasmoids/panel.maskfix`.
`install.sh` adds `panel.maskfix` to every Plasma panel in
`~/.config/plasma-org.kde.plasma.desktop-appletsrc` (making a `.bak` first)
and restarts `plasmashell`.

To uninstall, remove `panel.maskfix` entries and their IDs from `AppletOrder`
in `plasma-org.kde.plasma.desktop-appletsrc`, delete
`~/.local/share/plasma/plasmoids/panel.maskfix`, and restart `plasmashell`.

## License

MIT — see [LICENSE](LICENSE).
