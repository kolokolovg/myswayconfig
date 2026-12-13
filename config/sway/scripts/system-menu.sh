#!/usr/bin/env bash
# Меню «Система» для rofi: батарея, профиль питания, Bluetooth и «не гасить
# экран».
#
# Зачем: в баре редкие значки (bluetooth, батарея с меню профиля питания,
# ингибитор простоя) свёрнуты в один пункт-шестерёнку рядом с часами.
#
# «Не гасить экран» держится основным swayidle: при включении он
# перезапускается без `timeout` (ни DPMS, ни блокировка по простою не
# срабатывают), при выключении — с ними. before-sleep (swaylock) сохраняется
# в обоих случаях.
#
# Зависимости: rofi, notify-send, powerprofilesctl, bluetoothctl, blueman,
# swayidle, util-linux (setsid).

set -u
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export SWAYSOCK="${SWAYSOCK:-$(ls -t "$XDG_RUNTIME_DIR"/sway-ipc.*.sock 2>/dev/null | head -1)}"

ROFI=(rofi -dmenu -show-icons -i -p "Система")

# Строка меню: текст и иконка из темы оформления.
row() { printf '%s\0icon\x1f%s\n' "$1" "$2"; }

notify() { # $1 = заголовок, $2 = иконка
    notify-send -a "Система" -i "$2" "$1"
}

# --- батарея ---------------------------------------------------------------

battery_status_text() {
    case "$(cat /sys/class/power_supply/BAT0/status 2>/dev/null)" in
        Charging)       echo "заряжается" ;;
        Discharging)    echo "разряжается" ;;
        "Not charging") echo "не заряжается" ;;
        Full)           echo "заряжена" ;;
        "")             echo "нет данных" ;;
        *)              cat /sys/class/power_supply/BAT0/status ;;
    esac
}

battery_icon() { # $1 = ёмкость, %
    local cap=${1:-0}
    if [ "$cap" -ge 90 ]; then
        echo battery-full
    elif [ "$cap" -ge 40 ]; then
        echo battery-good
    else
        echo battery-caution
    fi
}

# --- профиль питания -------------------------------------------------------

profile_name() {
    case "$1" in
        performance) echo "Производительность" ;;
        balanced)    echo "Сбалансированный" ;;
        power-saver) echo "Энергосбережение" ;;
        "")          echo "неизвестно" ;;
        *)           echo "$1" ;;
    esac
}

profile_menu() {
    local cur p
    cur=$(powerprofilesctl get 2>/dev/null)
    for p in performance balanced power-saver; do
        if [ "$p" = "$cur" ]; then
            row "● $(profile_name "$p")" preferences-system-power-management
        else
            row "$(profile_name "$p")" preferences-system-power-management
        fi
    done
    row "Назад" go-previous
}

profile_loop() {
    local choice p
    while :; do
        choice=$(profile_menu | "${ROFI[@]}") || return 0
        case "$choice" in
            "Назад" | "") return 0 ;;
            "● "*) continue ;;
            "Производительность") p=performance ;;
            "Сбалансированный")   p=balanced ;;
            "Энергосбережение")   p=power-saver ;;
            *) continue ;;
        esac
        if powerprofilesctl set "$p" 2>/dev/null; then
            notify "Профиль питания: $(profile_name "$p")" preferences-system-power-management
        else
            notify "Не удалось переключить профиль питания" dialog-error
        fi
        return 0
    done
}

# --- Bluetooth -------------------------------------------------------------

bt_enabled() {
    bluetoothctl show 2>/dev/null | grep -q "Powered: yes"
}

toggle_bluetooth() {
    if bt_enabled; then
        bluetoothctl power off >/dev/null 2>&1
        notify "Bluetooth выключен" network-bluetooth-inactive-symbolic
    else
        bluetoothctl power on >/dev/null 2>&1
        notify "Bluetooth включён" network-bluetooth
    fi
}

# --- «не гасить экран» -----------------------------------------------------
#
# Аргументы повторяют строку из config.d/50-autostart.conf: так состояние
# читается по /proc/<pid>/cmdline, а не по отдельному файлу, который может
# разъехаться после `swaymsg reload`.

SWAYIDLE_FULL=(
    swayidle -w
    timeout 300 'swaymsg "output * dpms off"'
    timeout 600 'swaylock -f -c 1e1e1e'
    resume 'swaymsg "output * dpms on"'
    lock 'swaylock -f -c 1e1e1e'
    before-sleep 'swaylock -f -c 1e1e1e'
)
SWAYIDLE_KEEP=(
    swayidle -w
    lock 'swaylock -f -c 1e1e1e'
    before-sleep 'swaylock -f -c 1e1e1e'
)

idle_inhibited() {
    local pid
    pid=$(pgrep -x swayidle | head -1)
    [ -n "$pid" ] || return 1
    ! tr '\0' ' ' <"/proc/$pid/cmdline" 2>/dev/null | grep -q "timeout 300"
}

restart_swayidle() { # $1 = full|keep
    pkill -x swayidle 2>/dev/null
    for _ in $(seq 1 40); do
        pgrep -x swayidle >/dev/null || break
        sleep 0.05
    done
    if [ "$1" = keep ]; then
        setsid -f "${SWAYIDLE_KEEP[@]}" </dev/null >/dev/null 2>&1
    else
        setsid -f "${SWAYIDLE_FULL[@]}" </dev/null >/dev/null 2>&1
    fi
    for _ in $(seq 1 40); do
        pgrep -x swayidle >/dev/null && break
        sleep 0.05
    done
}

toggle_idle() {
    if idle_inhibited; then
        restart_swayidle full
        notify "Экран гаснет через 5 минут, блокировка через 10" chronometer
    else
        restart_swayidle keep
        notify "Экран не гаснет" object-visible
    fi
}

# --- меню ------------------------------------------------------------------

main_menu() {
    local cap status
    row "Закрыть" window-close

    cap=$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null)
    if [ -n "$cap" ]; then
        status=$(battery_status_text)
        row "Батарея: $cap% · $status" "$(battery_icon "$cap")"
    else
        row "Батарея: нет данных" battery
    fi

    row "Профиль питания: $(profile_name "$(powerprofilesctl get 2>/dev/null)")…" \
        preferences-system-power-management

    if bt_enabled; then
        row "Bluetooth: включён" network-bluetooth
    else
        row "Bluetooth: выключен" network-bluetooth-inactive-symbolic
    fi
    row "Устройства Bluetooth…" preferences-system-bluetooth

    if idle_inhibited; then
        row "Не гасить экран: включено" object-visible
    else
        row "Не гасить экран: выключено" object-hidden
    fi
}

while :; do
    choice=$(main_menu | "${ROFI[@]}") || exit 0
    case "$choice" in
        "Батарея: "*) continue ;;
        "Профиль питания: "*) profile_loop ;;
        "Bluetooth: "*) toggle_bluetooth ;;
        "Устройства Bluetooth…") blueman-manager >/dev/null 2>&1 & exit 0 ;;
        "Не гасить экран: "*) toggle_idle ;;
        "Закрыть" | "") exit 0 ;;
    esac
done
