#!/bin/bash
# Install the "forest" SDDM login theme and make it the active one.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Run with sudo: sudo bash $0"; exit 1; }
src="$(cd "$(dirname "$0")" && pwd)/forest"
dst=/usr/share/sddm/themes/forest
rm -rf "$dst"
install -d -m 755 "$dst"
install -m 644 "$src"/* "$dst"/
install -m 644 "$src/../../wallpaper/forest.jpg" "$dst/background.jpg"

# The login screen runs as the "sddm" user, which can't read fonts in your home
# folder, so the icons need a system-wide copy of the font.
home="$(getent passwd "${SUDO_USER:-root}" | cut -d: -f6)"
fonts="$home/.local/share/fonts/JetBrainsMono"
if [ -f "$fonts/JetBrainsMonoNerdFont-Regular.ttf" ]; then
    fdst=/usr/local/share/fonts/JetBrainsMonoNerd
    install -d -m 755 "$fdst"
    install -m 644 "$fonts"/JetBrainsMonoNerdFont-{Thin,Regular,Medium}.ttf "$fdst"/
    fc-cache -f "$fdst"
else
    echo "Warning: JetBrainsMono Nerd Font not found in $fonts; icons may be missing." >&2
fi

install -d -m 755 /etc/sddm.conf.d
printf '[General]\nInputMethod=qtvirtualkeyboard\n\n[Theme]\nCurrent=forest\n' > /etc/sddm.conf.d/10-theme.conf
echo "Installed. It shows at the next login screen (log out or reboot)."
echo "Undo: sudo rm /etc/sddm.conf.d/10-theme.conf"
