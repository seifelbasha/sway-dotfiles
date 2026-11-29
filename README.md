# sway dotfiles

A Sway setup for **Debian 13 (trixie)** with Waybar, rofi, swaync, gtklock, foot and wezterm.
Everything uses one dark blue/cyan palette (`#00141d` background, `#3d8fb8` accent).
`Super+Shift+T` switches between that blue palette and a green (forest) one: the bar, borders,
menus, notifications, lock screen, terminal, zsh prompt, Dolphin and the wallpaper all follow.
New terminals and Dolphin windows pick up the switch. Open shells recolor their prompt at the
next command.

## Install on a fresh Debian 13

You need a normal Debian install with `sudo` set up. A desktop such as KDE can stay installed
next to Sway, and you pick the session at the login screen.

**1. Install the packages** (all from Debian's own repos):

```sh
sudo apt update
sudo apt install git
git clone https://github.com/seifelbasha/sway-dotfiles.git ~/.config/sway
sudo apt install $(sed 's/#.*//' ~/.config/sway/packages.txt | xargs)
```

The apps the keybinds open (Neovim, GIMP, OBS, Firefox, …) are optional:

```sh
sudo apt install $(sed 's/#.*//' ~/.config/sway/packages-optional.txt | xargs)
```

Brave, Discord and WezTerm are not in Debian's repos. Get them from the links in
`packages-optional.txt` if you want them.

**2. Run the installer** (no sudo):

```sh
~/.config/sway/install.sh
```

It will:

- symlink `waybar`, `foot`, `gtklock` and `wezterm` into `~/.config`
- symlink the bar scripts into `~/.local/bin`
- download **JetBrainsMono Nerd Font** to `~/.local/share/fonts` (icons in the bar, rofi
  and terminal need it)
- download and install the **Orchis-Grey-Dark** GTK theme to `~/.themes`
- make Dolphin use the sway colors even when opened from the app launcher
- if your `~/.zshrc` uses Powerlevel10k, add one line so the prompt matches the theme
- turn on dark mode for GTK apps and create `~/Screenshots` and `~/Videos`

It never deletes anything. If a real file is in the way, it gets renamed to `*.bak-<date>`.
It is safe to run again. Use `install.sh --no-download` to skip the font and theme downloads.

**3. Log in.** Log out, pick **Sway** on the login screen (the session icon or menu on SDDM
or GDM), and log in. On a system without a display manager, run `sway` from the TTY.

Press `Super+/` to see every keybind.

## Optional: native Wayland rofi

Debian's `rofi` package (1.7.5) is X11-only and runs through XWayland. It works, but a
native Wayland build fits sway better (right monitor, sharper on scaled screens). To get one,
build rofi 2.x from source:

```sh
sudo apt install meson ninja-build bison flex pkg-config libglib2.0-dev libcairo2-dev \
  libpango1.0-dev libgdk-pixbuf-2.0-dev libstartup-notification0-dev libxkbcommon-dev \
  libwayland-dev wayland-protocols libxcb1-dev libxcb-util-dev libxcb-ewmh-dev \
  libxcb-icccm4-dev libxcb-cursor-dev libxcb-randr0-dev libxcb-xinerama0-dev \
  libxcb-xkb-dev libxcb-imdkit-dev libxkbcommon-x11-dev check
git clone --recursive https://github.com/davatorium/rofi ~/src/rofi
cd ~/src/rofi && meson setup build && ninja -C build && sudo ninja -C build install
sudo apt remove rofi   # so /usr/local/bin/rofi is the one that runs
```

## Things to change for your machine

All of these are in `config`:

| What | Line |
|---|---|
| Monitor layout / resolution | `output ...` (run `swaymsg -t get_outputs` to see names) |
| Keyboard layouts | `xkb_layout us,ara` (`Alt+Shift` switches) |
| Wallpaper | `output * bg $config_dir/wallpaper/underwater.png fill` (green theme uses `forest.jpg`) |
| Brave web app on `Super+W` | the `--app-id=...` is specific to one installed web app |
| Burp Suite on `Super+Ctrl+B` | points at `~/BurpSuiteCommunity/BurpSuite` |

## Layout

```
~/.config/sway/
├── config                 sway config (keybinds, theme, window rules, startup)
├── waybar/                bar config + style        → linked to ~/.config/waybar
├── rofi/                  launcher / menu themes    (used straight from here)
├── swaync/                notification center       (used straight from here)
├── gtklock/               lock screen               → linked to ~/.config/gtklock
├── foot/                  terminal (Super+Return)   → linked to ~/.config/foot
├── wezterm/               alt terminal              → linked to ~/.config/wezterm
├── kde/                   colors for KDE apps (Dolphin, Ark) under sway
├── zsh/                   Powerlevel10k prompt colors (sourced from ~/.zshrc)
├── scripts/               bar menus (wifi, bluetooth, sound, battery, power), volume,
│                          night light, theme switcher, recording, keybind help
├── wallpaper/
├── packages.txt           apt packages needed
├── packages-optional.txt  apps the keybinds launch
└── install.sh             links, font, GTK theme, dark mode
```

KDE apps started from sway (`Super+F` opens Dolphin) go through `scripts/kde-app`. It gives
them the sway colors (`kde/<theme>.kdeglobals`) and Papirus icons without changing Plasma's
own settings.

## Main keybinds

`Super+/` opens a searchable list of all keybinds.

| Key | Action |
|---|---|
| Super+Return | terminal (foot) |
| Super+Space | app launcher |
| Super+Q | close window |
| Super+X | lock |
| Super+Shift+Q | power menu |
| Super+Shift+R | reload sway |
| Super+Shift+T | switch blue / green theme |
| Super+N / Super+Shift+N | clipboard history / notifications |
| Super+S / Super+Shift+S | show scratchpad / send to scratchpad |
| Super+Shift+P | layout menu |
| Super+1…0, -, = | workspaces 1–12 (add Shift to move the window) |
| Print / Shift+Print / Super+Print | screenshot full / area to clipboard / area to file |
| Super+M / Super+Shift+M | toggle screen recording / with audio |
| Super+F / Super+B / Super+D | Dolphin / Brave / Discord |

## Bar

The bar sits at the bottom. From left to right: workspaces and open apps, clock, idle
inhibitor and night light, Wi-Fi, Bluetooth, battery, volume, notifications, power. Click a
module to open its menu. Scroll on the night light to make it warmer or cooler, and scroll
on the volume to change it.

There is no system tray: apps like Discord show in the app list on the left instead. To
bring the tray back, add `"tray",` to `modules-right` in `waybar/config.jsonc`.

## Troubleshooting

- **Boxes instead of icons:** the Nerd Font isn't installed. Run `fc-list | grep -i nerd`
  and re-run `install.sh`.
- **Bar or notifications missing:** run `waybar` or `swaync` in a terminal to see the error.
- **Check the config:** `sway -C` validates it without starting sway.
