#!/bin/sh
# Иконка ночного режима для бара (JSON для custom-модуля Waybar).
#
# Состояние — только наличие wlsunset: выключен → солнце, включён → луна.
# Никакого расписания и вычислений по времени нет: в nightlight.sh включение
# сразу даёт фиксированные 3700K.
#
# FontAwesome: sun-o U+F185, moon-o U+F186 (UTF-8 октетами — printf в dash
# не умеет \u).

CFG="$HOME/.config/sway/scripts/nightlight.sh"
TEMP=$(sed -n 's/^TEMP=\([0-9]\{1,\}\).*/\1/p' "$CFG")
[ -n "$TEMP" ] || TEMP=3700

SUN=$(printf '\357\206\205')
MOON=$(printf '\357\206\206')

if pgrep -x wlsunset >/dev/null; then
    printf '{"text":"%s","class":"on","tooltip":"Ночной режим включён: %sK\\nКлик — выключить"}\n' \
        "$MOON" "$TEMP"
else
    printf '{"text":"%s","class":"off","tooltip":"Дневной режим: ночной выключен\\nКлик — включить (%sK)"}\n' \
        "$SUN" "$TEMP"
fi
