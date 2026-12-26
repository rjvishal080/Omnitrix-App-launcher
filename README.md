# Omnitrix

A custom application launcher for [Quickshell](https://quickshell.org/), written in QML. Built for Hyprland/Wayland, with a glass-style look and wallpaper-driven colors.

<p align="center">
  <img src="images/img1.png" alt="Omnitrix launcher - screenshot 1" width="48%">
  <img src="images/img2.png" alt="Omnitrix launcher - screenshot 2" width="48%">
</p>

> Screenshots live in the `images/` folder: `images/img1.png` and `images/img2.png`.

## Demo

Click the preview to watch the full-quality screen recording, including the spin animation.

[![Omnitrix demo](images/demo.gif)](live-demos/demo.mp4)

---

## Features

- Fast app launcher built on Quickshell + QML
- **Omnitrix-style spin animation**: the dial spins as the launcher opens and as you move through apps, inspired by the Omnitrix watch
- Glass-style UI with a themeable color system
- Colors loaded from `colors.json`, so they can follow your wallpaper palette
- Favorites pinned via `favorites.json`
- Fully modular: launcher logic, app list, and theme are separate files

## Project structure

| File | Purpose |
| --- | --- |
| `shell.qml` | Entry point, loaded by Quickshell |
| `Launcher.qml` | Launcher window and UI |
| `Apps.qml` | Application list and search/filter logic |
| `Theme.qml` | Colors, sizes, fonts, and glass styling |
| `colors.json` | Color palette consumed by the theme |
| `favorites.json` | Pinned/favorite apps |

## Requirements

- [Quickshell](https://quickshell.org/)
- A Wayland compositor (developed on [Hyprland](https://hypr.land/))
- A Nerd Font or icon font, if your theme uses glyph icons

## Installation

```bash
git clone https://github.com/rjvishal080/omnitrix ~/.config/quickshell/omnitrix
```

## Usage

Run it with Quickshell:

```bash
qs -c omnitrix
```

Bind it to a key in Hyprland. The exact line depends on how you trigger the launcher (IPC call, or start/kill the process):

```ini
bind = SUPER, SPACE, exec, qs -c omnitrix
```

## Customization

- **Colors:** edit `colors.json`, or generate it from your wallpaper with your theming script.
- **Look and feel:** tweak sizes, radius, opacity, and fonts in `Theme.qml`.
- **Favorites:** edit `favorites.json` to pin your own apps.

## License

Add a license of your choice (MIT is a common default for dotfiles and configs).

Custom app icons: in progress.
