#!/bin/sh
# Запуск waybar с перезапуском.
#
# Зачем: `exec_always waybar` — выстрелил и забыл. Если бар по любой причине
# завершился (гонка с готовностью композитора, ошибка в конфиге модуля),
# экран остаётся пустым, и понять это со стороны нельзя. Здесь бар
# перезапускается, а всё, что он пишет, попадает в лог.
#
# Использование: bar.sh          — запустить/перезапустить бар
#                bar.sh --check  — только показать, что в логе

LOG="${XDG_STATE_HOME:-$HOME/.local/share}/sway/logs/waybar.log"
mkdir -p "$(dirname "$LOG")"

if [ "${1:-}" = "--check" ]; then
    pgrep -a waybar
    echo "--- последние строки $LOG"
    tail -n 20 "$LOG" 2>/dev/null
    exit 0
fi

# Не рисуем бар поверх чужого композитора, если запустили не из сессии sway.
if [ -z "${WAYLAND_DISPLAY:-}" ]; then
    echo "WAYLAND_DISPLAY не задан — запускать нужно внутри сессии sway" >&2
    exit 1
fi

# Убираем предыдущий экземпляр: при reload `exec_always` иначе плодит бары.
pkill -x waybar 2>/dev/null && sleep 0.3

CONFIG="$HOME/.config/waybar/config.jsonc"
STYLE="$HOME/.config/waybar/style.css"

# Меню профиля питания Waybar читает один раз при старте, поэтому галочку
# актуального профиля обновляем перед каждым запуском бара.
mkdir -p "$HOME/.config/waybar/menus"
"$HOME/.config/waybar/scripts/power-menu-xml.sh" >"$HOME/.config/waybar/menus/power-profile.xml" 2>>"$LOG"

i=0
while [ "$i" -lt 20 ]; do
    # Композитор, из которого нас запустили, должен быть жив. После логаута
    # SWAYSOCK мёртв, а waybar умирает с rc=1; без этой проверки цикл
    # перезапуска поднимает второй бар уже в следующей сессии.
    if ! swaymsg -t get_version >/dev/null 2>&1; then
        echo "=== $(date +%F_%T) композитор недоступен, выходим ===" >>"$LOG"
        break
    fi
    echo "=== $(date +%F_%T) start attempt $((i + 1)) ===" >>"$LOG"
    waybar -c "$CONFIG" -s "$STYLE" >>"$LOG" 2>&1
    rc=$?
    echo "=== $(date +%F_%T) waybar exited rc=$rc ===" >>"$LOG"
    case "$rc" in
        0 | 130 | 143) break ;;   # штатный выход или нас остановили (SIGTERM)
    esac
    i=$((i + 1))
    sleep 1
done
