#!/bin/sh
# Сторож сессии: если бар не поднялся — сказать об этом на экране.
#
# Зачем: пустая сессия sway (обои и ничего больше) выглядит как «всё сломалось»,
# хотя чаще всего просто не запустилась панель. Молчаливый отказ недопустим.

LOGDIR="${XDG_STATE_HOME:-$HOME/.local/share}/sway/logs"
LOG="$LOGDIR/waybar.log"
DELAY="${1:-15}"

mkdir -p "$LOGDIR"
sleep "$DELAY"

pgrep -x waybar >/dev/null && exit 0

echo "$(date +%T) watchdog: waybar не найден, показываю ошибку" >>"$LOGDIR/timeline.log"

detail=$(tail -n 15 "$LOG" 2>/dev/null)
[ -n "$detail" ] || detail="Лог пуст: $LOG"

# --detailed-message (-l) читает подробности со stdin, аргументом его не передать
printf '%s\n' "$detail" | swaynag \
    --type error \
    --message "Waybar не запустился — сверху не будет панели" \
    --detailed-message \
    --button-dismiss-no-terminal "Перезапустить бар" "setsid $HOME/.config/sway/scripts/bar.sh >/dev/null 2>&1 &" \
    --button-dismiss-no-terminal "Закрыть" "true"
