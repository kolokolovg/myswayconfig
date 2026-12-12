#!/bin/sh
# Грейтер greetd: cage + gtkgreet.
# stderr пишем в файл, потому что greetd привязывает грейтер к tty7 и
# сообщения GTK/cage не попадают в journal. Читать: cat /tmp/greetd-greeter.log
#
# Тема — встроенная Adwaita (не внешняя Adwaita-dark): у _greetd нет
# dconf-профиля, внешняя тема в его окружении может не найтись.

log=/tmp/greetd-greeter.log
umask 022

{
    echo "=== $(date '+%F %T') greeter start ==="
    echo "HOME=$HOME"
    echo "XDG_DATA_DIRS=$XDG_DATA_DIRS"
    echo "themes: $(ls /usr/share/themes 2>/dev/null | tr '\n' ' ')"
    echo "icons:  $(ls /usr/share/icons 2>/dev/null | tr '\n' ' ')"
} >>"$log" 2>&1

exec >>"$log" 2>&1
set -x

# Adwaita встроена в GTK3, поэтому «не найдена» тут невозможно.
export GTK_THEME=Adwaita:dark
export XCURSOR_THEME=Adwaita
export XCURSOR_SIZE=24

# Грейтер работает от _greetd, поэтому ~ здесь — не домашний каталог
# пользователя. Берём HOME первого обычного пользователя (UID >= 1000).
user_home=$(getent passwd | awk -F: '$3 >= 1000 && $3 < 60000 { print $6; exit }')
if [ -z "$user_home" ]; then
    echo "не найден обычный пользователь (UID >= 1000)" >&2
    exit 1
fi

exec cage -s -- gtkgreet \
    -x \
    -c "$user_home/.config/sway/scripts/sway-session" \
    -s /etc/greetd/gtkgreet.css
