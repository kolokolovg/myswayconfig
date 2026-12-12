#!/usr/bin/env bash
# Меню звука для rofi: громкость вывода и микрофона, выбор устройств.
#
# Зачем: в баре громкость есть цифрами, но переключить устройство вывода или
# выключить микрофон без pavucontrol нельзя. Здесь то же самое в два нажатия:
# Super+M, стрелки, Enter. После каждого действия меню перерисовывается с
# новыми значениями (громкость, mute, текущее устройство), Esc закрывает.
#
# Устройство по умолчанию меняется сразу; уже играющие приложения
# переносятся на новое устройство, а не остаются на старом.
#
# Зависимости: pactl (pipewire-pulse), jq, rofi.

set -u
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

ROFI=(rofi -dmenu -show-icons -i -p "Звук")

# Строка меню: текст и иконка из темы оформления.
# rofi читает иконку после NUL-разделителя, поэтому printf, а не echo.
row() { printf '%s\0icon\x1f%s\n' "$1" "$2"; }

# Поля устройства: описание, громкость без %, mute true/false.
# json, а не `pactl list`: текстовый вывод переведён на русский, и его
# разбор ломается при смене языка.
device_fields() { # $1 = sinks|sources, $2 = имя
    pactl -f json list "$1" 2>/dev/null |
        jq -r --arg n "$2" '.[] | select(.name == $n) |
            [.description, (.volume["front-left"].value_percent | sub("%"; "")), .mute] | @tsv'
}

# Устройство по умолчанию: метаданные PipeWire обновляются сразу, а
# pipewire-pulse отвечает на get-default-* с задержкой.
default_of() { # $1 = sink|source
    local name
    name=$(pw-metadata -n default 2>/dev/null |
        grep -m1 "'default.audio.$1'" |
        grep -oP '(?<=name":")[^"]+')
    [ -z "$name" ] && name=$(pactl "get-default-$1")
    printf '%s' "$name"
}

# Громкость и mute устройства по умолчанию: "60<TAB>false".
device_state() { # $1 = sinks|sources
    local name
    if [ "$1" = sinks ]; then
        name=$(default_of sink)
    else
        name=$(default_of source)
    fi
    device_fields "$1" "$name" | cut -f2,3
}

# "Описание · 60% · выключен" — строка для главного меню.
describe() { # $1 = sinks|sources, $2 = имя
    local desc vol mute state
    IFS=$'\t' read -r desc vol mute < <(device_fields "$1" "$2")
    [ -z "${desc:-}" ] && { printf '%s' "$2"; return; }
    state=""
    [ "$mute" = true ] && state=" · выключен"
    printf '%s · %s%%%s' "$desc" "${vol:-0}" "$state"
}

# Иконка по состоянию: выключено / пусто / играет.
volume_icon() { # $1 = sinks|sources
    local vol mute
    IFS=$'\t' read -r vol mute < <(device_state "$1")
    if [ "$mute" = true ] || [ "${vol:-0}" = 0 ]; then
        [ "$1" = sinks ] && echo audio-volume-muted || echo audio-input-microphone-muted
    else
        [ "$1" = sinks ] && echo audio-volume-high || echo audio-input-microphone
    fi
}

# Подменю громкости и mute для вывода или микрофона.
volume_loop() { # $1 = sinks|sources
    local kind=$1 sing=${1%s} target=@DEFAULT_SINK@ icon
    [ "$kind" = sources ] && target=@DEFAULT_SOURCE@
    icon=$( [ "$kind" = sinks ] && echo audio-speakers || echo audio-input-microphone )

    local vol mute choice
    while :; do
        IFS=$'\t' read -r vol mute < <(device_state "$kind")
        choice=$(
            {
                row "Громкость: ${vol}%" "$icon"
                row "+5%" audio-volume-high
                row "-5%" audio-volume-low
                if [ "$mute" = true ]; then
                    row "Включить" audio-volume-high
                else
                    row "Выключить" audio-volume-muted
                fi
                row "100%" audio-volume-high
                row "50%" audio-volume-medium
                row "0%" audio-volume-muted
                row "Назад" go-previous
            } | "${ROFI[@]}" -mesg "Можно ввести число, например 35"
        ) || return

        case "$choice" in
            "+5%") pactl "set-${sing}-volume" "$target" +5% ;;
            "-5%") pactl "set-${sing}-volume" "$target" -5% ;;
            "Выключить" | "Включить") pactl "set-${sing}-mute" "$target" toggle ;;
            "Назад") return ;;
            "Громкость: "*) : ;;
            [0-9]*) pactl "set-${sing}-volume" "$target" "${choice}%" ;;
        esac
    done
}

# Сделать устройство устройством по умолчанию.
#
# Через метаданные PipeWire, а не `pactl set-default-sink`: в этой системе
# WirePlumber пишет в default.configured.*, но не пересчитывает текущее
# default.audio.*, поэтому pactl/wpctl возвращаются к прежнему устройству
# (проверено). Прямая запись работает и держится.
set_default() { # $1 = sink|source, $2 = имя
    pw-metadata -n default 0 "default.audio.$1" "{\"name\":\"$2\"}" >/dev/null 2>&1
    # Запоминаем выбор, чтобы он пережил перезапуск WirePlumber.
    pw-metadata -n default 0 "default.configured.audio.$1" "{\"name\":\"$2\"}" >/dev/null 2>&1
}

# Список устройств: Enter делает устройство устройством по умолчанию.
device_loop() { # $1 = sinks|sources
    local kind=$1 sing=${1%s} current choice icon label name
    [ "$kind" = sources ] && icon=audio-input-microphone || icon=audio-card

    while :; do
        current=$(default_of "$sing")
        choice=$(
            {
                pactl -f json list "$kind" 2>/dev/null |
                    jq -r '.[] | select(.name | endswith(".monitor") | not) |
                        [.name, .description] | @tsv' |
                    while IFS=$'\t' read -r name label; do
                        if [ "$name" = "$current" ]; then
                            row "● $label" audio-speakers
                        else
                            row "   $label" "$icon"
                        fi
                    done
                row "Назад" go-previous
            } | "${ROFI[@]}" -mesg "Enter — сделать устройством по умолчанию"
        ) || return

        [ "$choice" = "Назад" ] && return
        # Убираем маркер текущего устройства и ищем имя по описанию.
        label=$(printf '%s' "$choice" | sed -e 's/^● *//' -e 's/^ *//')
        name=$(pactl -f json list "$kind" 2>/dev/null |
            jq -r --arg d "$label" '.[] | select(.description == $d) | .name' |
            head -n 1)
        [ -z "$name" ] && continue
        [ "$name" = "$current" ] && return

        set_default "$sing" "$name"
        sleep 0.1
        if [ "$(default_of "$sing")" != "$name" ]; then
            swayosd-client --custom-message "Не удалось переключить устройство" \
                --custom-icon dialog-warning-symbolic
            return
        fi
        # Переносим уже играющие/пишущие приложения, иначе звук останется
        # на старом устройстве до перезапуска приложения.
        if [ "$kind" = sinks ]; then
            pactl list short sink-inputs | cut -f1 |
                xargs -r -n1 pactl move-sink-input "$name" 2>/dev/null
        else
            pactl list short source-outputs | cut -f1 |
                xargs -r -n1 pactl move-source-output "$name" 2>/dev/null
        fi
        return
    done
}

# Главное меню: строится заново после каждого действия.
main_menu() {
    local sink src mic_action mic_icon
    sink=$(default_of sink)
    src=$(default_of source)

    if [ "$(device_state sources | cut -f2)" = true ]; then
        mic_action="Включить микрофон"
        mic_icon=audio-input-microphone
    else
        mic_action="Выключить микрофон"
        mic_icon=audio-input-microphone-muted
    fi

    row "Вывод: $(describe sinks "$sink")" "$(volume_icon sinks)"
    row "Микрофон: $(describe sources "$src")" "$(volume_icon sources)"
    row "$mic_action" "$mic_icon"
    row "Устройства вывода…" audio-card
    row "Устройства ввода…" audio-input-microphone
    row "Микшер (pavucontrol)" multimedia-volume-control
    row "Закрыть" window-close
}

while :; do
    choice=$(main_menu | "${ROFI[@]}") || exit 0
    case "$choice" in
        "Вывод: "*) volume_loop sinks ;;
        "Микрофон: "*) volume_loop sources ;;
        "Выключить микрофон" | "Включить микрофон")
            ~/.config/sway/scripts/mic-mute.sh
            ;;
        "Устройства вывода…") device_loop sinks ;;
        "Устройства ввода…") device_loop sources ;;
        "Микшер"*) pavucontrol >/dev/null 2>&1 & exit 0 ;;
        "Закрыть" | "") exit 0 ;;
    esac
done
