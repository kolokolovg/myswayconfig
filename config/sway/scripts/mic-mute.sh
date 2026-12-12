#!/usr/bin/env bash
# Кнопка «выключить микрофон»: глушит все входы и показывает OSD.
#
# Почему не swayosd-client --input-volume: в этой сборке он не работает —
# сервер пишет «Error getting the default device: GetInfo error», а mute
# источника не меняется (проверено: `pactl get-source-mute` до и после —
# одно и то же). Поэтому mute ставим через pactl, а OSD показываем готовым
# сообщением.
#
# Глушим все входы, а не только выбранный по умолчанию: у машины два
# микрофона (Mic1/Mic2), и приложение может захватывать любой из них.

set -u
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

# Мониторы вывода — это не микрофоны, их не трогаем.
sources=$(pactl -f json list sources 2>/dev/null |
    jq -r '.[] | select(.name | endswith(".monitor") | not) | "\(.name)\t\(.mute)"')

if [ -z "$sources" ]; then
    swayosd-client --custom-message "Микрофон не найден" \
        --custom-icon audio-input-microphone-muted-symbolic
    exit 0
fi

# Если хоть один вход открыт — глушим все; если все уже заглушены — включаем.
if printf '%s\n' "$sources" | cut -f2 | grep -qx false; then
    state=1
    message="Микрофон выключен"
    icon=audio-input-microphone-muted-symbolic
else
    state=0
    message="Микрофон включён"
    icon=audio-input-microphone-symbolic
fi

printf '%s\n' "$sources" | cut -f1 | while read -r name; do
    pactl set-source-mute "$name" "$state"
done

swayosd-client --custom-message "$message" --custom-icon "$icon"
