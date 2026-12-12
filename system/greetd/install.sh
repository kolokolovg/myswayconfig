#!/bin/sh
# Установка системных файлов greetd. Запускать от root из корня репозитория:
#   sudo ./system/greetd/install.sh
# Пакеты ставятся отдельно: greetd cage gtkgreet.
set -eu

if ! getent passwd _greetd >/dev/null; then
    echo "ОШИБКА: нет пользователя _greetd — сначала установи пакеты:" >&2
    echo "  sudo apt install greetd cage gtkgreet" >&2
    exit 1
fi

here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

install -Dm644 "$here/config.toml"        /etc/greetd/config.toml
install -Dm644 "$here/gtkgreet.css"       /etc/greetd/gtkgreet.css
install -Dm755 "$here/start-greeter.sh"   /etc/greetd/start-greeter.sh
install -Dm644 "$here/gtk-settings.ini"   /var/lib/greetd/.config/gtk-3.0/settings.ini
chown -R _greetd:_greetd /var/lib/greetd

# У greetd в [Install] только Alias=display-manager.service, а graphical.target
# тянет именно его. Пустой /etc/systemd/system/display-manager.service = greetd
# выключен и система грузится в getty. Пакетный postinst алиас создаёт, но любой
# purge DM-пакета (например, sddm) его снимает — поэтому включаем явно.
systemctl enable greetd

echo "OK: /etc/greetd/config.toml, /etc/greetd/gtkgreet.css, gtk-3.0/settings.ini"
echo "OK: greetd включён (display-manager.service → greetd.service)"
