#!/usr/bin/env bash
# Sway dotfiles installer.
# Clone this repo to ~/.config/sway, then run:  ~/.config/sway/install.sh [--no-download]
# --no-download skips fetching the Nerd Font and the Orchis GTK theme.
# Safe to re-run. Any existing (non-symlink) file it would replace is moved to *.bak-<date>.
set -euo pipefail

DOT="$(cd "$(dirname "$0")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"

if [[ "$DOT" != "$HOME/.config/sway" ]]; then
    echo "!! Repo must live at ~/.config/sway (it is at $DOT)."
    echo "   git clone https://github.com/seifelbasha/sway-dotfiles.git ~/.config/sway"
    exit 1
fi

link() {  # link <source-in-repo> <target>
    local src="$DOT/$1" dst="$2"
    mkdir -p "$(dirname "$dst")"
    if [[ -L "$dst" ]]; then
        rm "$dst"
    elif [[ -e "$dst" ]]; then
        mv "$dst" "$dst.bak-$STAMP"
        echo "   backed up $dst -> $dst.bak-$STAMP"
    fi
    ln -s "$src" "$dst"
    echo "   $dst -> $src"
}

echo "==> Linking app configs"
link waybar   "$HOME/.config/waybar"
link foot     "$HOME/.config/foot"
link gtklock  "$HOME/.config/gtklock"
link wezterm  "$HOME/.config/wezterm"

echo "==> Linking scripts into ~/.local/bin (sway itself runs them from scripts/)"
chmod +x "$DOT"/scripts/*
for s in rec-toggle waybar-battery waybar-bluetooth waybar-network waybar-power waybar-sound; do
    link "scripts/$s" "$HOME/.local/bin/$s"
done

echo "==> Folders used by keybinds"
mkdir -p "$HOME/Screenshots" "$HOME/Videos"

echo "==> Session environment (Dolphin 'Open with' needs XDG_MENU_PREFIX)"
mkdir -p "$HOME/.config/environment.d"
echo 'XDG_MENU_PREFIX=plasma-' > "$HOME/.config/environment.d/kde-menu.conf"
for rc in "$HOME/.zprofile" "$HOME/.profile"; do
    [[ -f "$rc" ]] || continue
    grep -q 'XDG_MENU_PREFIX' "$rc" || echo 'export XDG_MENU_PREFIX=plasma-' >> "$rc"
done
command -v kbuildsycoca6 >/dev/null && XDG_MENU_PREFIX=plasma- kbuildsycoca6 --noincremental >/dev/null 2>&1 || true

if [[ "${1:-}" != "--no-download" ]]; then
    echo "==> Font: JetBrainsMono Nerd Font"
    if fc-list | grep -qi 'JetBrainsMono Nerd Font'; then
        echo "   already installed"
    else
        tmp="$(mktemp -d)"
        curl -fL --progress-bar -o "$tmp/JetBrainsMono.zip" \
            https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip
        mkdir -p "$HOME/.local/share/fonts/JetBrainsMono"
        unzip -oq "$tmp/JetBrainsMono.zip" -d "$HOME/.local/share/fonts/JetBrainsMono"
        rm -rf "$tmp"
        fc-cache -f >/dev/null
        echo "   installed to ~/.local/share/fonts/JetBrainsMono"
    fi

    echo "==> GTK theme: Orchis-Grey-Dark"
    if [[ -d "$HOME/.themes/Orchis-Grey-Dark" || -d /usr/share/themes/Orchis-Grey-Dark ]]; then
        echo "   already installed"
    else
        tmp="$(mktemp -d)"
        git clone --depth 1 -q https://github.com/vinceliuice/Orchis-theme "$tmp/orchis"
        (cd "$tmp/orchis" && ./install.sh -t grey -c dark -d "$HOME/.themes" >/dev/null)
        rm -rf "$tmp"
        echo "   installed to ~/.themes/Orchis-Grey-Dark"
    fi
fi

echo "==> Dark mode (GTK apps + file chooser / download dialogs)"
if command -v gsettings >/dev/null; then
    gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
    if [[ -d "$HOME/.themes/Orchis-Grey-Dark" || -d /usr/share/themes/Orchis-Grey-Dark ]]; then
        gsettings set org.gnome.desktop.interface gtk-theme 'Orchis-Grey-Dark'
    else
        gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'
        echo "   (Orchis-Grey-Dark not installed; using Adwaita-dark)"
    fi
    gsettings set org.gnome.desktop.interface icon-theme 'Papirus' || true
fi
for v in 3.0 4.0; do
    f="$HOME/.config/gtk-$v/settings.ini"
    mkdir -p "$(dirname "$f")"
    [[ -f "$f" ]] || printf '[Settings]\n' > "$f"
    if grep -q '^gtk-application-prefer-dark-theme' "$f"; then
        sed -i 's/^gtk-application-prefer-dark-theme=.*/gtk-application-prefer-dark-theme=true/' "$f"
    else
        sed -i '/^\[Settings\]/a gtk-application-prefer-dark-theme=true' "$f"
    fi
done

echo
echo "Done. Install the packages listed in packages.txt if you haven't, then log into sway"
echo "(or press Super+Shift+R if you're already in it)."
