# ~/.config/sway/scripts/menu-lib.sh — shared helpers for the waybar rofi menus.
# Source it:  . "$(dirname "$(readlink -f "$0")")/menu-lib.sh"

MENU_THEME="$HOME/.config/sway/rofi/menu.rasi"

# Clicking a bar module while any menu is open just closes it
toggle_close() { if pgrep -x rofi >/dev/null; then pkill -x rofi; exit 0; fi; }

# (replacements are quoted: bash 5.2 treats a bare & there as "the matched text")
escape() { local s=$1; s=${s//&/"&amp;"}; s=${s//</"&lt;"}; s=${s//>/"&gt;"}; printf '%s' "$s"; }
dim()    { printf '<span alpha="55%%">%s</span>' "$1"; }

# menu "<prompt>" "<message>" [extra rofi args…] — rows on stdin, prints the chosen INDEX
menu() {
    local prompt="$1" mesg="$2"; shift 2
    rofi -dmenu -i -markup-rows -format i -no-custom -p "$prompt" \
        ${mesg:+-mesg "$mesg"} -theme "$MENU_THEME" "$@"
}

# ask "<prompt>" "<message>" "<placeholder>" [extra rofi args…] — free-text input, no list
ask() {
    local prompt="$1" mesg="$2" placeholder="$3"; shift 3
    rofi -dmenu -p "$prompt" ${mesg:+-mesg "$mesg"} -theme "$MENU_THEME" \
        -theme-str "listview { enabled: false; } entry { placeholder: \"$placeholder\"; }" \
        "$@" </dev/null
}

# confirm "<question>" — returns 0 on yes
confirm() {
    [[ "$(printf '%s\n' "  Yes" "  Cancel" | menu "" "$1" -u 0)" == 0 ]]
}

note() { notify-send -a "$1" "$1" "$2"; }
