#!/bin/sh
# Печатает флаг текущей раскладки для модуля custom/language в баре.
# Раскладку берём из sway, поэтому флаг всегда совпадает с тем, что набрано.
# Флаги — это эмодзи, для них нужен шрифт Noto Color Emoji.

layout=$(swaymsg -t get_inputs -r 2>/dev/null |
    jq -r '[.[] | select(.type == "keyboard") | .xkb_active_layout_name][0] // ""')

case "$layout" in
    Russian*) printf '🇷🇺\n' ;;
    English*) printf '🇺🇸\n' ;;
    *) printf '%s\n' "${layout:-?}" ;;
esac
