# ~/.config/sway/zsh/p10k-theme.zsh
# Powerlevel10k colors matching the sway theme. Source it at the END of ~/.zshrc
# (after ~/.p10k.zsh). scripts/theme swaps these hex values between blue and green,
# and open shells pick up the change at their next prompt.

typeset -g POWERLEVEL9K_OS_ICON_BACKGROUND='#3d8fb8'
typeset -g POWERLEVEL9K_OS_ICON_FOREGROUND='#0e1a22'

typeset -g POWERLEVEL9K_DIR_BACKGROUND='#1f3a4d'
typeset -g POWERLEVEL9K_DIR_FOREGROUND='#d8e4ea'
typeset -g POWERLEVEL9K_DIR_SHORTENED_FOREGROUND='#8396a1'
typeset -g POWERLEVEL9K_DIR_ANCHOR_FOREGROUND='#ffffff'

typeset -g POWERLEVEL9K_VCS_{CLEAN,UNTRACKED}_BACKGROUND='#9cc4d8'
typeset -g POWERLEVEL9K_VCS_{MODIFIED,CONFLICTED}_BACKGROUND='#d7b46a'
typeset -g POWERLEVEL9K_VCS_LOADING_BACKGROUND='#5c6f7a'
typeset -g POWERLEVEL9K_VCS_{CLEAN,UNTRACKED,MODIFIED,CONFLICTED,LOADING}_FOREGROUND='#0e1a22'

typeset -g POWERLEVEL9K_PROMPT_CHAR_OK_{VIINS,VICMD,VIVIS,VIOWR}_FOREGROUND='#3d8fb8'
typeset -g POWERLEVEL9K_MULTILINE_FIRST_PROMPT_PREFIX='%F{#5c6f7a}╭─'
typeset -g POWERLEVEL9K_MULTILINE_NEWLINE_PROMPT_PREFIX='%F{#5c6f7a}├─'
typeset -g POWERLEVEL9K_MULTILINE_LAST_PROMPT_PREFIX='%F{#5c6f7a}╰─'

# Re-apply when the theme is switched while this shell is open
typeset -g _sway_p10k_theme_file=${${(%):-%x}:A}
zmodload -F zsh/stat b:zstat 2>/dev/null
typeset -ga _sway_p10k_theme_mtime
zstat -A _sway_p10k_theme_mtime +mtime -- $_sway_p10k_theme_file 2>/dev/null
_sway_p10k_theme_check() {
    local -a m   # zstat -A fills it without forking a subshell on every prompt
    zstat -A m +mtime -- $_sway_p10k_theme_file 2>/dev/null
    [[ -n $m && $m != $_sway_p10k_theme_mtime ]] || return
    source $_sway_p10k_theme_file && (( $+functions[p10k] )) && p10k reload
}
autoload -Uz add-zsh-hook
add-zsh-hook precmd _sway_p10k_theme_check
