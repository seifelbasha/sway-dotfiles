# sway dotfiles

Sway setup for **Debian 13 (trixie)**: Waybar, rofi, swaync, gtklock, foot and wezterm.
`Super+Shift+T` switches between two themes: blue and green (forest). The bar, borders,
menus, notifications, lock screen, terminal, zsh prompt, Dolphin and wallpaper all follow.

## What's included

- **Bar** (Waybar, at the bottom): workspaces and open apps, clock with calendar, night
  light, Wi-Fi, Bluetooth, battery, volume, notifications and power. Click a module to open
  its menu.
- **Menus** (rofi): app launcher, Wi-Fi, Bluetooth, sound, battery, power, layout,
  clipboard history and a searchable keybind list.
- **Notifications** (swaync): notification center with media controls and Do Not Disturb.
- **Lock screen** (gtklock), **terminals** (foot, wezterm), **Powerlevel10k prompt colors**.
- **Login screen** (SDDM, optional): a matching forest theme, `sudo bash ~/.config/sway/sddm/install.sh`.
- **Shake to find the cursor**: shake the mouse or touchpad and the cursor grows, like in KDE.
  It reads the mouse directly, so your user must be in the `input` group
  (`sudo usermod -aG input $USER`, then log in again).
- **Extras**: screenshots, screen recording, night light, and KDE apps (Dolphin, Ark)
  themed to match without touching Plasma's own settings.

![App launcher](screenshots/1-blue-launcher.webp)
![Wi-Fi menu and terminal](screenshots/2-blue-wifi-menu.webp)
![Green theme with Dolphin and power menu](screenshots/3-green-power-menu.webp)
![Notification center](screenshots/4-green-notifications.webp)

## Install

```sh
sudo apt update && sudo apt install git
git clone https://github.com/seifelbasha/sway-dotfiles.git ~/.config/sway
sudo apt install $(sed 's/#.*//' ~/.config/sway/packages.txt | xargs)
~/.config/sway/install.sh
```

Then log out, pick **Sway** at the login screen and log in.

- Optional apps the keybinds open: `sudo apt install $(sed 's/#.*//' ~/.config/sway/packages-optional.txt | xargs)`
- `install.sh` links the configs into `~/.config`, downloads JetBrainsMono Nerd Font, the
  Orchis-Grey-Dark GTK theme and the Fluent icons, and turns on dark mode. It never deletes anything (files in the
  way are renamed to `*.bak-<date>`) and is safe to run again.
- Brave, Discord and WezTerm aren't in Debian's repos. Links are in `packages-optional.txt`.

## Change for your machine

In `config`: the `output` lines (monitors, wallpaper), `xkb_layout` (keyboard layouts) and
the app keybinds near the bottom.

## Keybinds

`Super+/` shows all of them.

| Key | Action |
|---|---|
| Super+Return | terminal |
| Super+Space | app launcher |
| Super+Q | close window |
| Super+X | lock |
| Super+Shift+Q | power menu |
| Super+Shift+T | switch blue / green theme |
| Super+N / Super+Shift+N | clipboard / notifications |
| Super+Ctrl+N | clear clipboard history (logging out clears it too) |
| Super+1…0 | workspaces (add Shift to move the window) |
| Print / Shift+Print | screenshot full / area |
| Super+M / Super+Shift+M | screen recording / with audio |
| Super+F / Super+B / Super+D | Dolphin / Brave / Discord |

## Troubleshooting

- **Boxes instead of icons:** the Nerd Font is missing, re-run `install.sh`.
- **Bar or notifications missing:** run `waybar` or `swaync` in a terminal to see the error.
- **Check the config:** `sway -C`. After changing a script: `tests/run.sh` (it doesn't touch your session).
