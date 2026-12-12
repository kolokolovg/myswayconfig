#!/bin/sh
# Настройки сети по клику на значок в баре. Пишет след в лог, чтобы было видно,
# дошёл ли клик до скрипта и что случилось дальше.
#
# Открываем тот же графический редактор соединений, что и nm-applet.
# Если его нет — запасной вариант: nmtui в терминале.
LOG="${XDG_STATE_HOME:-$HOME/.local/share}/sway/logs/net-click.log"
mkdir -p "$(dirname "$LOG")"
echo "$(date +%T) click: WAYLAND_DISPLAY=$WAYLAND_DISPLAY SWAYSOCK=$SWAYSOCK" >>"$LOG"

if command -v nm-connection-editor >/dev/null 2>&1; then
    setsid nm-connection-editor >>"$LOG" 2>&1 &
    echo "$(date +%T) nm-connection-editor started rc=$?" >>"$LOG"
else
    setsid foot -e nmtui >>"$LOG" 2>&1 &
    echo "$(date +%T) foot started rc=$?" >>"$LOG"
fi
