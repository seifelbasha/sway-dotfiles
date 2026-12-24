#!/bin/bash
# Layout picker (Super+Shift+P)
choice=$(rofi -dmenu -i -format i -no-custom -p "Select Layout" -theme ~/.config/sway/rofi/launcher.rasi <<'EOL'
󰙀 Horizontal Split      Shift+Control+1
󰕴 Vertical Split        Shift+Control+2
󰝘 Tabbed                Shift+Control+3
󰕬 Stacked               Shift+Control+4
󰕮 Toggle Split          Shift+Control+5
EOL
) || exit 0

case $choice in
    0) swaymsg "layout splith; border pixel 2" ;;
    1) swaymsg "layout splitv; border pixel 2" ;;
    2) swaymsg "layout tabbed; border normal 2" ;;
    3) swaymsg "layout stacking; border normal 2" ;;
    4) swaymsg "layout toggle split; border pixel 2" ;;
esac
