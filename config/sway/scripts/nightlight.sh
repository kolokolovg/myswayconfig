#!/bin/sh
# Ночной режим экрана: фиксированные 3700K, без расписания.
#
# Включение: wlsunset с почти одинаковыми «дневной» и «ночной» температурами.
# wlsunset не принимает равные значения, поэтому 3701/3700; разница в 1K
# невидима — экран тёплый сразу и всё время, пока режим включён.
# Выключение: kill wlsunset, он возвращает гамму на нейтральную.
#
# Аргументы: on | off | toggle (по умолчанию toggle).

TEMP=3700
TEMP_HI=$((TEMP + 1))

LOG="$HOME/.local/share/sway/logs/nightlight.log"
mkdir -p "$(dirname "$LOG")"

is_running() { pgrep -x wlsunset >/dev/null; }

start() {
    # На случай повторного запуска — не плодим процессы.
    is_running && return 0
    setsid wlsunset -t "$TEMP" -T "$TEMP_HI" >>"$LOG" 2>&1 &
    sleep 0.3
    is_running && echo "$(date +%T) включён (${TEMP}K)" >>"$LOG"
}

stop() {
    pkill -x wlsunset 2>/dev/null
    echo "$(date +%T) выключен" >>"$LOG"
}

case "${1:-toggle}" in
    on)
        start
        ;;
    off)
        stop
        ;;
    toggle)
        if is_running; then
            stop
            notify-send -a "Ночной режим" "Выключен" "Цвет экрана нейтральный" 2>/dev/null
        else
            start
            notify-send -a "Ночной режим" "Включён" "Экран тёплый (${TEMP}K)" 2>/dev/null
        fi
        ;;
    *)
        echo "usage: $0 [on|off|toggle]" >&2
        exit 2
        ;;
esac
