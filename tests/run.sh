#!/bin/bash
# Regression tests:  tests/run.sh [test name...]
# Every test runs the real scripts in a throwaway $HOME, with stand-ins for nmcli, rofi, swaymsg
# and so on, so nothing here touches your session, network or files.
repo="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT

# ---- helpers ----------------------------------------------------------------
setup() {  # fresh $HOME with the repo in place; stand-ins log their arguments to ~/log
    export HOME="$work/$1" SWAYSOCK="" XDG_STATE_HOME="" XDG_CONFIG_HOME=""
    mkdir -p "$HOME/.config/sway" "$HOME/bin"; cd "$HOME" || exit 1; : > log
    tar -C "$repo" --exclude=.git --exclude=.theme --exclude=screenshots -c . | tar -x -C .config/sway
    sway="$HOME/.config/sway"; s="$sway/scripts"
    local c; for c in nmcli rofi notify-send pkill bluetoothctl busctl swaymsg wlsunset pamixer pactl \
        gsettings systemctl gtklock cliphist setsid wf-recorder curl git fc-list fc-cache kbuildsycoca6; do stub $c; done
    stub pgrep 'exit 1'
    export PATH="$HOME/bin:/usr/bin:/bin"
    bash "$s/theme" blue   # known starting point, whatever theme is checked out
    : > log
}
stub()   { printf '#!/bin/bash\necho "%s $*" >> ~/log\n%s\n' "$1" "${2:-}" > "$HOME/bin/$1"; chmod +x "$HOME/bin/$1"; }
picks()  { printf '%s\n' "$@" > picks; stub rofi 'cat > ~/rows; a=$(head -1 ~/picks); sed -i 1d ~/picks; [[ -n $a ]] || exit 1; echo "$a"'; }  # answers, in order; then Esc
wifi()   { printf '%s\n' "$1" > list; printf '%s\n' "$2" > saved; stub nmcli "case \"\$*\" in *'wifi list'*) cat ~/list;; *'connection show --active'*) cat ~/active;; *'connection show') cat ~/saved;; ${3:-} esac"; }
logged() { grep -qE -- "$1" log || { echo "expected in log: $1"; sed 's/^/    /' log; return 1; }; }
never()  { ! grep -E -- "$1" log || { echo "should not have happened: $1"; return 1; }; }
same()   { [[ "$1" == "$2" ]] || { echo "expected '$2', got '$1'"; return 1; }; }
open_()  { out="$(bash "$s/$1" 2>&1)"; }   # the menus fork into the background; $(...) waits for them
bg()     { awk '$2 == "$bg" { print $3 }' "$sway/config"; }

# ---- Wi-Fi menu -------------------------------------------------------------
t_wifi_failed_connect_keeps_saved_profile() {   # out of range, then Esc at the password prompt
    wifi ' :80:WPA2:Uni' 'u-1:802-11-wireless:Uni' '*key-mgmt*) echo wpa-psk;; *"connection up"*) exit 4;;'
    picks 0; open_ waybar-network; never 'connection delete'
}
t_wifi_enterprise_profile_is_never_replaced() { # 802.1X can't be fixed with a plain password
    wifi ' :80:WPA2 802.1X:Uni' 'u-1:802-11-wireless:Uni' '*key-mgmt*) echo wpa-eap;; *"connection up"*) exit 4;;'
    picks 0 typed; open_ waybar-network; never 'connection (delete|modify)' && never 'password typed' && logged "notify-send.*Couldn't connect"
}
t_wifi_wrong_new_password_restores_old_one() {
    wifi ' :80:WPA2:Uni' 'u-1:802-11-wireless:Uni' '*key-mgmt*) echo wpa-psk;; *"-g 802-11-wireless-security.psk"*) echo oldpass;; *"connection up"*) exit 4;;'
    picks 0 newpass; open_ waybar-network; never 'connection delete' && same "$(grep -o 'psk [a-z]*pass$' log | tail -1)" 'psk oldpass'
}
t_wifi_failed_new_network_only_removes_its_own_profile() {   # a VPN has the same name as the network
    wifi ' :80:WPA2:Cafe' 'v-1:vpn:Cafe' '*"wifi connect"*) echo "n-1:802-11-wireless:Cafe" >> ~/saved; exit 4;;'
    picks 0 pw; open_ waybar-network; logged 'connection delete uuid n-1$' && never 'delete (id|uuid v-1)'
}
t_wifi_hidden_failure_keeps_old_profile() {
    wifi ' :80:WPA2:Other' 'u-1:802-11-wireless:Lab' '*"connection add"*) echo "Connection (Lab) (11111111-2222-3333-4444-555555555555) successfully added.";; *"connection up"*) exit 4;;'
    picks 1 Lab 0 pw; open_ waybar-network; logged 'delete uuid 11111111' && never 'delete (id|uuid u-1)'
}
t_wifi_forget_ignores_vpn_on_same_device() {
    local d; for d in /sys/class/net/*/phy80211; do [[ -e $d ]] || { echo "SKIP: no Wi-Fi card"; return 0; }; d=${d%/phy80211}; d=${d##*/}; break; done
    printf '%s\n' "v-1:vpn:$d" "u-1:802-11-wireless:$d" > active
    wifi '*:80:WPA2:Home' 'u-1:802-11-wireless:Home'
    picks 0 1; open_ waybar-network; logged 'connection delete uuid u-1$' && never 'MyVPN|v-1'
}
t_wifi_saved_name_with_colon() {
    wifi ' :80:WPA2:My\:Net' 'u-1:802-11-wireless:My\:Net'; picks; open_ waybar-network; grep -q 'My:Net.*saved' rows || { cat rows; return 1; }
}
t_wifi_hostile_names_run_nothing() {
    local n; for n in '$(>~/PWN)' '`>~/PWN`' 'x]+q[$(>~/PWN)' "a'b" 'a]b' '@' '<b>&'; do
        wifi "*:80:WPA2:$n" ''; picks; open_ waybar-network; same "$out" '' || return 1
        [[ ! -e PWN ]] || { echo "ran a command from the network name $n"; return 1; }
    done
}

# ---- other bar menus --------------------------------------------------------
t_bluetooth_no_battery_info() {
    stub busctl 'case "$*" in *Powered*) echo "b true";; *) echo '"'"'{"data":[{"/d":{"org.bluez.Device1":{"Address":{"data":"AA:BB:CC:DD:EE:FF"},"Alias":{"data":"My\n\tMouse"},"Paired":{"data":true},"Connected":{"data":true}}}}]}'"'"';; esac'
    picks; open_ waybar-bluetooth; same "$(head -1 rows)" '󰂯  <b>My Mouse</b>   <span alpha="55%">connected</span>'
}
t_volume_with_leading_zero() {
    stub pamixer 'case "$*" in *get-volume*) echo "false 40";; esac'; picks 5 08
    open_ waybar-sound; same "$out" '' && logged 'set-volume 8$'
}
t_nightlight_fast_scrolling() {
    mkdir -p .local/state; echo 'on 4000' > .local/state/nightlight
    local i; for i in 1 2 3 4 5 6 7 8; do bash "$s/nightlight" cooler & done; wait
    same "$(cat .local/state/nightlight)" 'on 6000'
}
t_nightlight_lock_is_not_inherited() {   # wlsunset outlives the script and must not keep the lock
    rm bin/setsid; stub wlsunset 'exec sleep 5'
    bash "$s/nightlight" toggle; timeout 2 bash "$s/nightlight" cooler || { echo "second call blocked"; return 1; }
}
t_kde_app_keeps_settings_saved_for_the_first_time() {
    export SWAYSOCK=x; bash "$s/kde-app" sh -c 'echo mine > "$XDG_CONFIG_HOME/dolphinrc"'; bash "$s/kde-app" true
    same "$(cat .config/dolphinrc 2>&1)" mine && same "$(readlink .local/state/sway-kde/config/dolphinrc)" "$HOME/.config/dolphinrc"
}
t_recording_failure_is_reported() { stub wf-recorder 'exit 1'; sh "$s/rec-toggle"; logged 'notify-send.*failed'; }

# ---- theme ------------------------------------------------------------------
t_theme_round_trip() { cp -r .config/sway before; bash "$s/theme" green; same "$(bg)" '#161b18' && bash "$s/theme" blue && rm -f before/.theme .config/sway/.theme && diff -r before .config/sway; }
t_theme_without_state_file() {   # .theme isn't in git, so a fresh clone may be green and not say so
    bash "$s/theme" green; rm .config/sway/.theme; bash "$s/theme" blue; same "$(bg)" '#00141d'
}
t_theme_empty_state_file()   { bash "$s/theme" green; : > .config/sway/.theme; bash "$s/theme" toggle; same "$(bg)" '#00141d'; }
t_theme_restore_writes_state() { bash "$s/theme" green; rm .config/sway/.theme; bash "$s/theme" restore; same "$(cat .config/sway/.theme)" green; }

# ---- installers -------------------------------------------------------------
t_install_backs_up_what_it_replaces() {
    mkdir -p .config/environment.d; echo MINE=1 > .config/environment.d/kde-menu.conf
    bash "$sway/install.sh" --no-download >/dev/null || return 1
    grep -qx MINE=1 .config/environment.d/kde-menu.conf.bak-* || return 1
    bash "$sway/install.sh" --no-download >/dev/null; same "$(ls .config/environment.d | wc -l)" 2
}
t_install_leaves_the_repo_as_it_was() {   # no file changed or chmod-ed, or git shows it as modified
    (cd "$sway" && find . -type f -printf '%m %p\n' | sort) > before; bash "$sway/install.sh" --no-download >/dev/null
    (cd "$sway" && find . -type f -printf '%m %p\n' | sort) | diff before -
}
t_install_profile_without_final_newline() {
    printf 'export FOO=bar' > .profile; bash "$sway/install.sh" --no-download >/dev/null
    same "$(HOME=$HOME sh -c '. ~/.profile; echo $FOO')" bar
}
t_install_downloads() {   # font present in a long fc-list; icon links in an order that ends on a non-match
    stub fc-list 'echo "x.ttf: JetBrainsMono Nerd Font:style=Regular"; seq 200000'
    stub find 'case "$*" in *"-type l"*) /usr/bin/find "$@" | sort;; *) exec /usr/bin/find "$@";; esac'
    stub git 'd="${@: -1}"; mkdir -p "$d"; cat > "$d/install.sh" <<"X"
#!/bin/bash
[[ "$*" == *green* ]] || exit 0
o=$2; mkdir -p "$o/.Fluent-base" "$o/Fluent-green/scalable" "$o/Fluent-green-dark"
echo "#67cb6b" > "$o/Fluent-green/scalable/a.svg"; echo "Name=Fluent green" | tee "$o/Fluent-green/index.theme" > "$o/Fluent-green-dark/index.theme"
ln -s ../Fluent-green/scalable "$o/Fluent-green-dark/scalable"; ln -s scalable "$o/Fluent-green-dark/zz"
X
chmod +x "$d/install.sh"'
    bash "$sway/install.sh" > out 2>&1 || { echo "installer stopped early:"; tail -3 out; return 1; }
    never '^curl' && same "$(cat .local/share/icons/Fluent-forest-dark/zz/a.svg)" '#6b9080'
}
t_login_theme_without_last_user() {
    command -v sddm-greeter-qt6 >/dev/null || { echo "SKIP: no sddm-greeter-qt6"; return 0; }
    cp -r "$sway/sddm/forest" th; cp "$sway/wallpaper/forest.jpg" th/background.jpg
    sed -i 's/userModel\.lastUser/""/g; s/^    id: root$/    id: root\n    onUserNameChanged: console.log("PICKED=" + userName + ".")/' th/Main.qml
    QT_FORCE_STDERR_LOGGING=1 QT_QPA_PLATFORM=offscreen timeout 4 sddm-greeter-qt6 --test-mode --theme "$HOME/th" > out 2>&1
    grep -q 'PICKED=[^.]' out || { echo "login would use an empty user name"; return 1; }
}
t_syntax() {
    local f; for f in "$sway"/install.sh "$sway"/sddm/install.sh "$sway"/tests/run.sh "$s"/*; do
        case "$(head -1 "$f")" in *python*) python3 -c 'import ast,sys; ast.parse(open(sys.argv[1]).read())' "$f" ;; *) bash -n "$f" ;; esac || return 1; done
}

# ---- run (all at once) ------------------------------------------------------
(( $# )) && tests=("${@/#/t_}") || mapfile -t tests < <(compgen -A function t_)
for t in "${tests[@]}"; do ( setup "$t"; "$t" ) > "$work/$t.out" 2>&1 && : > "$work/$t.ok" & done; wait
fail=0
for t in "${tests[@]}"; do
    if [[ -e $work/$t.ok ]]; then r=ok; grep -q '^SKIP' "$work/$t.out" && r=skip; else r=FAIL; ((fail++)); fi
    printf '%-5s %s\n' "$r" "${t#t_}"; [[ $r == ok ]] || sed 's/^/        /' "$work/$t.out"
done
echo; echo "$(( ${#tests[@]} - fail )) of ${#tests[@]} passed"; (( fail == 0 ))
