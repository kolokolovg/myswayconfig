# greetd + cage + gtkgreet вместо SDDM

Системные файлы для графического Wayland-грейтера. `config/` в этом
репозитории — это `~/.config`; этот каталог — отдельно, он кладётся в `/etc`
и `/var/lib` скриптом `install.sh`.

## Что и куда

| Файл | Куда |
|---|---|
| `config.toml` | `/etc/greetd/config.toml` |
| `gtkgreet.css` | `/etc/greetd/gtkgreet.css` |
| `gtk-settings.ini` | `/var/lib/greetd/.config/gtk-3.0/settings.ini` |
| `../../config/sway/scripts/sway-session` | `~/.config/sway/scripts/sway-session` (уже в проекте) |

## Порядок перехода

1. Пакеты (обязательно до `install.sh` — пакет создаёт пользователя
   `_greetd` и каталог `/var/lib/greetd`):

   ```bash
   sudo apt install greetd cage gtkgreet
   ```

2. Системные файлы:

   ```bash
   sudo ./system/greetd/install.sh
   ```

   Если `install.sh` уже запускали до установки пакетов, удали заранее
   скопированный конфиг, чтобы dpkg не спрашивал про conffile, и повтори:

   ```bash
   sudo rm -f /etc/greetd/config.toml
   sudo apt install greetd cage gtkgreet
   sudo ./system/greetd/install.sh
   ```

3. Если sddm ещё установлен — выключить его, включить greetd (не останавливая
   сессию вручную). `install.sh` из шага 2 включает greetd сам, так что здесь
   достаточно проверить:

   ```bash
   sudo systemctl disable sddm   # только если sddm ещё установлен
   sudo systemctl enable greetd  # повторно — безвредно
   systemctl is-enabled greetd sddm
   readlink -f /etc/systemd/system/display-manager.service
   ```

   Ожидается: `greetd` — enabled, `sddm` — disabled, alias ведёт на
   `/usr/lib/systemd/system/greetd.service`.

4. Перезагрузка. Проверить: экран входа с обоями и тёмной панелью, вход
   работает, после входа `pgrep -a Xorg` и `pgrep -a cage` пусты, в сессии
   только `greetd`.

## Откат

Если грейтер не поднялся: Ctrl+Alt+F2, вход в TTY, затем

```bash
sudo systemctl disable greetd
sudo systemctl enable sddm
sudo reboot
```

SDDM специально не удаляем, пока новый вход не проверен.

## Заметки

- `greetd.service` включается только алиасом
  `/etc/systemd/system/display-manager.service` (в `[Install]` нет `WantedBy`),
  а `graphical.target` тянет именно `display-manager.service`. Поэтому `purge`
  любого DM-пакета (`sddm` и т.п.) снимает алиас: greetd становится
  `disabled`, и после перезагрузки система остаётся на getty без грейтера.
  Проверка — `systemctl is-enabled greetd`; лечится
  `sudo systemctl enable greetd` (то же делает `install.sh`).
- `vt = 7` в `config.toml`: `greetd.service` уже конфликтует с
  `getty@tty7.service`. Для tty1 нужен drop-in с `Conflicts=getty@tty1.service`.
- `cage -s` разрешает переключение VT, иначе аварийный TTY недоступен.
- `source_profile = true` (дефолт) сохраняет `QT_QPA_PLATFORMTHEME=gtk3`
  из `~/.profile`; `XDG_*` дополняет `sway-session`.
- В `/etc/pam.d/greetd` есть строки `pam_kwallet5.so`, а пакета в системе нет
  (`optional`, не критично). Можно закомментировать, чтобы не было ошибок в
  журнале.
- GTK-тема грейтера — встроенная `Adwaita` + `prefer-dark` (`GTK_THEME=Adwaita:dark`),
  иконки `Papirus-Dark`, курсор `Adwaita`. Внешнюю `Adwaita-dark` не используем:
  у `_greetd` нет dconf-профиля, и именно она дала «тема не найдена».
- stderr грейтера пишется в `/tmp/greetd-greeter.log` (greetd привязывает
  грейтер к tty7, в journal эти сообщения не попадают). Там же видно
  `XDG_DATA_DIRS`, список тем и иконок и весь вывод cage/gtkgreet.
- После `apt install` конфиг в `/etc/greetd/config.toml` — дефолтный (agreety).
  `install.sh` его перезаписывает; если конфиг случайно удалён — просто
  запусти `install.sh` ещё раз.
