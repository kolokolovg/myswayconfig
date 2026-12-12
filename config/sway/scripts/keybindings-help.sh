#!/bin/sh
# Шпаргалка по горячим клавишам.
#
# Ключи и команды берутся из текущего ~/.config/sway/config.d/*.conf,
# поэтому список не разъезжается с конфигом. Жесты — из 10-input.conf,
# остальные бинды — из 40-keybinds.conf.
#
# Использование:
#   keybindings-help.sh          — показать список в rofi (или fuzzel)
#   keybindings-help.sh --dump   — напечатать текст в stdout

set -u

cfg_dir="${XDG_CONFIG_HOME:-$HOME/.config}/sway/config.d"

generate() {
    # shellcheck disable=SC2086
    set -- "$cfg_dir"/*.conf
    [ -e "$1" ] || return 0

    awk '
      BEGIN { pending = "" }

      /^# --- / {
        s = $0
        sub(/^# --- /, "", s)
        sub(/ ---$/, "", s)
        pending = "── " s " ──"
        next
      }

      function flush_header() {
        if (pending != "") {
          print ""
          print pending
          pending = ""
        }
      }

      /^bindgesture / {
        flush_header()
        if ($0 ~ /swipe:3:right/)      print "3 пальца вправо               - предыдущий рабочий стол"
        else if ($0 ~ /swipe:3:left/)  print "3 пальца влево                - следующий рабочий стол"
        else if ($0 ~ /swipe:3:down/)  print "3 пальца вниз                 - плавающий режим"
        else                           print $0
        next
      }

      /^\$bindsym / || /^bindsym / || /^bindcode / {
        flush_header()
        line = $0
        sub(/^\$bindsym /, "", line)
        sub(/^bindsym /, "", line)
        sub(/^bindcode /, "", line)
        sub(/^--locked /, "", line)
        sub(/^--to-code /, "", line)
        gsub(/\$mod/, "Super", line)
        gsub(/\$term/, "foot", line)
        gsub(/\$menu/, "fuzzel", line)
        gsub(/ --locked /, " ", line)
        sub(/^exec /, "", line)
        sub(/ exec /, " ", line)
        gsub(/~\/\.config\/sway\/scripts\//, "", line)
        sub(/\.sh$/, "", line)
        sub(/\.sh /, " ", line)

        # Читаемые подписи для длинных или неочевидных команд.
        # Если команда изменится, строка просто останется как есть.
        gsub(/swayosd-client --output-volume raise/, "громкость +", line)
        gsub(/swayosd-client --output-volume lower/, "громкость -", line)
        gsub(/swayosd-client --output-volume mute-toggle/, "звук вкл/выкл", line)
        gsub(/swayosd-client --brightness raise --device intel_backlight/, "яркость +", line)
        gsub(/swayosd-client --brightness lower --device intel_backlight/, "яркость -", line)
        gsub(/swaync-client -t -sw/, "уведомления", line)
        gsub(/swaync-client -d -sw/, "не беспокоить", line)
        gsub(/wlogout -p layer-shell -b 6 -s/, "меню выхода", line)
        gsub(/cliphist list \| fuzzel --dmenu --prompt="Буфер: " \| cliphist decode \| wl-copy/, "история буфера", line)
        gsub(/playerctl play-pause/, "плеер: пауза/играть", line)
        gsub(/playerctl next/, "плеер: следующий", line)
        gsub(/playerctl previous/, "плеер: предыдущий", line)
        gsub(/swaylock -f -c 1e1e1e/, "заблокировать экран", line)
        gsub(/nightlight toggle/, "ночной режим вкл/выкл", line)
        gsub(/mic-mute/, "микрофон вкл/выкл", line)
        gsub(/sound-menu/, "меню звука", line)
        gsub(/screenshot-window/, "скриншот окна", line)
        gsub(/rofi -show window -show-icons/, "переключатель окон", line)
        gsub(/ reload$/, " перечитать конфиг", line)
        gsub(/ bar$/, " перезапустить бар", line)
        gsub(/ logout$/, " выход из сессии", line)
        gsub(/grim -g "\$\(slurp\)" - \| swappy -f -/, "скриншот области -> swappy", line)
        gsub(/grim - \| wl-copy/, "весь экран -> буфер", line)
        gsub(/grim -o .* - \| wl-copy/, "текущий монитор -> буфер", line)
        gsub(/wf-recorder .*/, "запись экрана", line)

        n = index(line, " ")
        if (n > 0) {
            key = substr(line, 1, n - 1)
            cmd = substr(line, n + 1)
        } else {
            key = line
            cmd = ""
        }
        gsub(/slash/, "/", key)
        gsub(/minus/, "-", key)
        gsub(/question/, "?", key)
        printf "%-32s %s\n", key, cmd
        next
      }
    ' "$@"
}

if [ "${1:-}" = "--dump" ]; then
    generate
    exit 0
fi

text=$(generate)

if command -v rofi >/dev/null 2>&1; then
    printf '%s\n' "$text" | rofi -dmenu -i -no-custom -p "Клавиши" \
        -theme-str 'listview { lines: 22; }' >/dev/null
elif command -v fuzzel >/dev/null 2>&1; then
    printf '%s\n' "$text" | fuzzel --dmenu --prompt="Клавиши: " --lines=22 >/dev/null
else
    printf '%s\n' "$text"
fi
