#!/usr/bin/env bash
# Меню сети для rofi: подключение и отключение сохранённых соединений
# NetworkManager, плюс вход в полный редактор соединений.
#
# Зачем: nm-connection-editor умеет только редактировать профили, включать и
# выключать их из него нельзя. Здесь то же самое в один клик: список
# сохранённых профилей, у активного — маркер ●; Enter на профиле открывает
# действия «Подключить/Отключить», «Изменить», «Удалить».
#
# Клавиатурой: Super+M — звук, это меню — клик по значку сети в баре.
# Esc закрывает, ввод текста фильтрует список (например, «mamba» + Enter).
#
# Зависимости: nmcli (NetworkManager), rofi, notify-send, nm-connection-editor.

set -u
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

ROFI=(rofi -dmenu -show-icons -i -p "Сеть")

# Строка меню: текст и иконка из темы оформления.
row() { printf '%s\0icon\x1f%s\n' "$1" "$2"; }

notify() { # $1 = заголовок, $2 = иконка, $3 = текст (необязательно)
    notify-send -a "Сеть" -i "$2" "$1" "${3:-}"
}

# Человеческое имя типа соединения. Типы — из `nmcli connection show`.
type_name() {
    case "$1" in
        802-11-wireless) echo "Wi-Fi" ;;
        802-3-ethernet | ethernet) echo "Ethernet" ;;
        gsm | cdma) echo "Мобильная сеть" ;;
        vpn) echo "VPN" ;;
        wireguard) echo "WireGuard" ;;
        bridge) echo "Мост" ;;
        bond) echo "Bond" ;;
        vlan) echo "VLAN" ;;
        loopback) echo "loopback" ;;
        *) echo "$1" ;;
    esac
}

# Иконка соединения: по типу, а для Wi-Fi/Ethernet — ещё и по состоянию.
type_icon() { # $1 = тип, $2 = активно (1/0)
    case "$1" in
        802-11-wireless)
            [ "$2" = 1 ] && echo network-wireless-signal-excellent || echo network-wireless
            ;;
        802-3-ethernet | ethernet)
            [ "$2" = 1 ] && echo network-wired || echo network-wired-disconnected
            ;;
        gsm | cdma) echo network-mobile-100 ;;
        vpn | wireguard) echo network-vpn ;;
        *) echo network-workgroup ;;
    esac
}

# Список сохранённых соединений: uuid, имя, тип, устройство (через TAB).
#
# `nmcli -t` экранирует двоеточия в именах как «\:», поэтому перед разбором
# по «:» подменяем их на \x01, а в имени возвращаем обратно.
connections() {
    nmcli -t -f UUID,NAME,TYPE,DEVICE connection show 2>/dev/null |
        while IFS= read -r line; do
            line=${line//\\:/$'\x01'}
            IFS=: read -r uuid name type device <<<"$line"
            name=${name//$'\x01'/:}
            printf '%s\t%s\t%s\t%s\n' "$uuid" "$name" "$type" "${device:--}"
        done
}

# UUID активных соединений — по одному в строке.
active_uuids() {
    nmcli -t -f UUID connection show --active 2>/dev/null
}

is_active() { # $1 = uuid
    active_uuids | grep -qxF "$1"
}

wifi_enabled() {
    [ "$(nmcli -t -f WIFI radio 2>/dev/null)" = enabled ]
}

# Пояснение в шапке подменю: тип, устройство, адрес, автоподключение.
details() { # $1 = uuid, $2 = тип, $3 = устройство
    local uuid=$1 text addr auto
    text=$(type_name "$2")
    if [ "$3" != "-" ]; then
        text+=" · $3"
        addr=$(nmcli -g IP4.ADDRESS connection show "$uuid" 2>/dev/null | tr '\n' ' ')
        [ -n "$addr" ] && text+=" · $addr"
    fi
    auto=$(nmcli -g connection.autoconnect connection show "$uuid" 2>/dev/null)
    [ "$auto" = yes ] && text+=" · автоподключение"
    printf '%s' "$text"
}

# Первая содержательная строка ошибки nmcli, чтобы не вываливать весь вывод.
# Длинный хвост в скобках («device lo not available…») только путает.
error_text() { # $1 = вывод nmcli
    printf '%s\n' "$1" | sed -e 's/^Ошибка: //' -e 's/^Error: //' \
        -e 's/ (.*)$//' |
        grep -v '^$' | tail -n 1 | cut -c1-160
}

# Подключить или отключить соединение и честно сказать, что вышло.
switch_connection() { # $1 = up|down, $2 = uuid, $3 = имя, $4 = тип
    local out type
    if [ "$1" = up ]; then
        # Без радио Wi-Fi активация падает невнятной ошибкой про «lo» —
        # говорим причину прямо.
        type=$(nmcli -g connection.type connection show "$2" 2>/dev/null)
        if [ "$type" = 802-11-wireless ] && ! wifi_enabled; then
            notify "Wi-Fi выключен" network-wireless-off \
                "Включите Wi-Fi в этом меню, затем подключитесь снова"
            return
        fi
        notify "Подключение: $3" "$(type_icon "${type:-$4}" 1)"
        if out=$(nmcli -w 45 connection up uuid "$2" 2>&1); then
            notify "Подключено: $3" network-wireless-signal-excellent
        else
            notify "Не удалось подключить: $3" dialog-error "$(error_text "$out")"
        fi
    else
        if out=$(nmcli connection down uuid "$2" 2>&1); then
            notify "Отключено: $3" network-offline
        else
            notify "Не удалось отключить: $3" dialog-error "$(error_text "$out")"
        fi
    fi
}

# Подтверждение удаления: два пункта, по умолчанию «Отмена».
confirm_delete() { # $1 = имя, $2 = тип
    local ans
    ans=$(printf 'Удалить\nОтмена\n' |
        rofi -dmenu -i -p "Удалить соединение?" \
            -mesg "$1 · $(type_name "$2") — профиль будет удалён из NetworkManager") || return 1
    [ "$ans" = "Удалить" ]
}

delete_connection() { # $1 = uuid, $2 = имя
    local out
    if out=$(nmcli connection delete uuid "$1" 2>&1); then
        notify "Удалено: $2" edit-delete
    else
        notify "Не удалось удалить: $2" dialog-error "$(error_text "$out")"
    fi
}

# Действия над одним соединением. Возврат — в главное меню.
connection_loop() { # $1 = uuid, $2 = имя, $3 = тип, $4 = устройство
    local uuid=$1 name=$2 type=$3 device=$4 choice action icon
    while :; do
        if is_active "$uuid"; then
            action="Отключить"
            icon=network-offline
        else
            action="Подключить"
            icon=$(type_icon "$type" 1)
        fi
        choice=$(
            {
                row "$action" "$icon"
                row "Изменить…" document-edit
                row "Удалить…" edit-delete
                row "Назад" go-previous
            } | "${ROFI[@]}" -mesg "$(details "$uuid" "$type" "$device")"
        ) || return

        case "$choice" in
            "Подключить") switch_connection up "$uuid" "$name" "$type" ;;
            "Отключить") switch_connection down "$uuid" "$name" ;;
            "Изменить…")
                nm-connection-editor --edit "$uuid" >/dev/null 2>&1 &
                return
                ;;
            "Удалить…")
                confirm_delete "$name" "$type" && delete_connection "$uuid" "$name"
                return
                ;;
            "Назад" | "") return ;;
        esac
    done
}

# Строки активных/неактивных соединений. Через переменные их пропускать
# нельзя: bash теряет NUL из «\0icon\x1f», и иконка отваливается. Поэтому
# сначала собираем данные (uuid, имя, тип), а печатаем через row() сразу в
# поток меню.
render_connections() { # $1 = 1 для активных, 0 для остальных
    local uuid name type
    while IFS=$'\t' read -r uuid name type; do
        [ -z "$uuid" ] && continue
        if [ "$1" = 1 ]; then
            row "● $name · $(type_name "$type")" "$(type_icon "$type" 1)"
        else
            row "   $name · $(type_name "$type")" "$(type_icon "$type" 0)"
        fi
    done
}

# Главное меню: активные соединения сверху, затем остальные сохранённые.
main_menu() {
    local active_list inactive_list uuid name type device wifi=0
    active_list=""
    inactive_list=""
    wifi_enabled && wifi=1

    while IFS=$'\t' read -r uuid name type device; do
        # loopback — не то, что пользователь хочет включать или выключать.
        [ "$type" = loopback ] && continue
        # Сохранённые Wi-Fi-профили показываем только при включённом радио:
        # при выключенном они всё равно не подключатся.
        [ "$type" = 802-11-wireless ] && [ "$wifi" = 0 ] && continue
        if is_active "$uuid"; then
            active_list+="$uuid"$'\t'"$name"$'\t'"$type"$'\n'
        else
            inactive_list+="$uuid"$'\t'"$name"$'\t'"$type"$'\n'
        fi
    done < <(connections)

    row "Закрыть" window-close
    if [ "$wifi" = 1 ]; then
        row "Wi-Fi: включён" network-wireless
    else
        row "Wi-Fi: выключен" network-wireless-off
    fi
    printf '%s' "$active_list" | render_connections 1
    printf '%s' "$inactive_list" | render_connections 0
    row "Настройки сети…" preferences-system
}

while :; do
    choice=$(main_menu | "${ROFI[@]}") || exit 0

    case "$choice" in
        "Wi-Fi: "*) 
            if wifi_enabled; then
                nmcli radio wifi off >/dev/null 2>&1
                notify "Wi-Fi выключен" network-wireless-off
            else
                nmcli radio wifi on >/dev/null 2>&1
                notify "Wi-Fi включён" network-wireless
            fi
            ;;
        "Настройки сети…")
            nm-connection-editor >/dev/null 2>&1 &
            exit 0
            ;;
        "Закрыть" | "") exit 0 ;;
        *)
            # Строка соединения: «● имя · тип» или «   имя · тип». Сравниваем с
            # той же строкой, что строили для меню, — тогда имя с « · » внутри
            # не путается с разделителем. Список мог измениться, поэтому
            # ищем заново, а не запоминаем позицию.
            label=$(printf '%s' "$choice" | sed -e 's/^● *//' -e 's/^ *//')
            while IFS=$'\t' read -r uuid cname ctype cdevice; do
                [ "$ctype" = loopback ] && continue
                [ "$label" = "$cname · $(type_name "$ctype")" ] || continue
                connection_loop "$uuid" "$cname" "$ctype" "$cdevice"
                break
            done < <(connections)
            ;;
    esac
done
