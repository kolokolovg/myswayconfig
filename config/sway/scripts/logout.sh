#!/bin/sh
# Выход из сессии sway в SDDM.
#
# Почему не голый `swaymsg exit`:
#  * при KillUserProcesses=no logind не убивает процессы сессии. Она висит в
#    состоянии closing, а bar.sh успевает поднять второй waybar уже в
#    следующей сессии;
#  * xdg-desktop-portal живёт в user@.service и переживает смену сессии с
#    протухшим WAYLAND_DISPLAY. Waybar в новой сессии 50 секунд ждёт от него
#    ответа о тёмной теме.
#
# Почему НЕ `loginctl terminate-session`: он посылает SIGTERM sddm-helper.
# SDDM принимает это за падение авторизации («Process crashed») и не поднимает
# гредитер — экран остаётся мёртвым. Helper должен выйти сам после sway.

set -u

SID="${XDG_SESSION_ID:-}"
[ -n "$SID" ] || SID=$(loginctl show-session self -p Id --value 2>/dev/null)
SOCK="${SWAYSOCK:-}"

if ! swaymsg -t get_version >/dev/null 2>&1; then
    echo "logout.sh: композитор недоступен (SWAYSOCK=${SOCK:-не задан})" >&2
    exit 1
fi

# Портал и уведомления привязаны к дисплею: если оставить их до обрыва
# Wayland-соединения, они застревают на закрытии сессий и тормозят следующую.
# Клиент уведомлений при обрыве связи просит D-Bus поднять swaync.service, и
# тот стартует без дисплея — пачка «Failed to open display». Гасим клиент до
# остановки сервиса, иначе эта пачка повторяется при каждом выходе.
pkill -x swaync-client 2>/dev/null
systemctl --user stop xdg-desktop-portal.service \
    xdg-desktop-portal-gtk.service \
    xdg-desktop-portal-wlr.service \
    swaync.service >/dev/null 2>&1

# Уборщик живёт отдельно: он лежит в той же cgroup сессии, которую чистит,
# и должен пережить выход sway.
if [ -n "$SID" ]; then
    setsid -f sh -c '
        sock=$1
        sid=$2

        # Ждём штатного выхода композитора.
        i=0
        while [ -S "$sock" ] && [ "$i" -lt 100 ]; do
            sleep 0.1
            i=$((i + 1))
        done

        # Лидер сессии — sddm-helper. Его нельзя трогать ни в каком случае,
        # иначе SDDM решает, что авторизация упала, и не возвращает гредитер.
        leader=$(loginctl show-session "$sid" -p Leader --value 2>/dev/null)

        # Остатки (bar.sh, swaync-client, swayidle…) не должны переживать
        # сессию: иначе её scope висит в closing.
        victims=
        for dir in /proc/[0-9]*; do
            pid=${dir#/proc/}
            [ "$pid" = "$$" ] && continue
            [ -n "$leader" ] && [ "$pid" = "$leader" ] && continue
            [ "$(cat "$dir/comm" 2>/dev/null)" = "sddm-helper" ] && continue
            grep -q "session-$sid.scope" "$dir/cgroup" 2>/dev/null || continue
            victims="$victims $pid"
        done

        mkdir -p "$HOME/.local/share/sway/logs"
        echo "$(date +%F_%T) sid=$sid leader=${leader:-?} victims:${victims:- нет}" \
            >>"$HOME/.local/share/sway/logs/logout.log" 2>/dev/null

        [ -n "$victims" ] || exit 0

        kill -TERM $victims 2>/dev/null
        sleep 0.5
        for pid in $victims; do
            [ -d "/proc/$pid" ] && kill -KILL "$pid" 2>/dev/null
        done
    ' sh "$SOCK" "$SID" </dev/null >/dev/null 2>&1
fi

exec swaymsg exit >/dev/null 2>&1
