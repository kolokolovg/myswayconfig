#!/bin/sh
# Запуск swayosd-server с проверкой, что он занял D-Bus-имя.
#
# Известный баг (ловили 2026-12-11 после перезагрузки): при старте сессии
# сервер иногда занимает только org.erikreider.swayosd и НЕ берёт
# org.erikreider.swayosd-server. Внешне всё живо, но swayosd-client пишет
# «Could not connect to SwayOSD Server» и молча ничего не делает — из-за
# этого не работают кнопки громкости (XF86Audio*) и яркости.
# Поэтому: старт, проверка имени через busctl, при неудаче — перезапуск.

LOG="$HOME/.local/share/sway/logs/swayosd.log"
NAME=org.erikreider.swayosd-server
mkdir -p "$(dirname "$LOG")"

attempt=1
while [ "$attempt" -le 3 ]; do
    pkill -x swayosd-server 2>/dev/null
    sleep 0.3

    swayosd-server >"$LOG" 2>&1 &
    pid=$!
    sleep 1

    if busctl --user list 2>/dev/null | grep -q "$NAME"; then
        echo "swayosd-start: $NAME занят, pid $pid (попытка $attempt)" >>"$LOG"
        wait "$pid"
        exit 0
    fi

    kill "$pid" 2>/dev/null
    attempt=$((attempt + 1))
    sleep 0.5
done

echo "swayosd-start: не удалось занять $NAME за 3 попытки" >>"$LOG"
exit 1
