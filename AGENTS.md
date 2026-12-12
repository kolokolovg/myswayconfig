# AGENTS.md — контекст проекта swayconfig

Инструкции для ассистента при работе в `~/dev/swayconfig`.
Читай вместе с `README.md` в этой же папке.

## Что это за проект

Снимок пользовательской конфигурации рабочего окружения **Sway** на ноутбуке
(Ubuntu 26.04.1 LTS, sway 1.11, Wayland, экран eDP-1 1920x1200 при scale 1.25).

- `config/` — по смыслу это `~/.config`; при развёртывании копируется туда.
- Это **копия**, а не симлинки: правки в проекте не меняют живые конфиги,
  пока их не развернуть (см. README).
- Снимок сделан 2026-12-11; живые конфиги лежат в `~/.config/...`.

## Жёсткие правила работы

1. **Сначала предложить — потом делать.** Не вносить правки без явного
   разрешения пользователя, особенно в общие конфиги и другие меню.
2. Не выходить за рамки запроса: не «улучшать» соседние файлы, не менять
   глобальные темы/иконки/меню, если об этом не просили.
3. Пакеты ставит пользователь сам (sudo с паролем). Ассистент не запускает
   `sudo`, `apt install` и не трогает системные файлы в `/usr`, `/etc`.
4. Пользователь не любит предположения: проверять фактами (конфиг, `--validate`,
   `pgrep`, скриншот), а не «должно работать».
5. Не использовать `pkill -f` с подстрокой, которая встречается в собственной
   команде (убивает свой же shell). Искать процессы по точному имени/pid.
6. Перед перезапуском/перечитыванием конфигов предупредить о побочных эффектах.

## Источник истины и порядок правок

Источник истины — этот git-проект. `~/.config` — его развёрнутая копия.

1. Любая правка идёт **сначала в проект**: правим файлы в `config/`, проверяем
   (`sway --validate`, JSON бара, тест меню), коммитим — и только потом
   разворачиваем в систему и перечитываем конфиг.
2. Править живой `~/.config` напрямую можно лишь в аварийной ситуации (сессия
   не стартует). Такую правку сразу переносим в проект и коммитим.
3. Расхождение проекта и системы разбираем по содержимому: смотрим, какая
   версия новее и правильнее. Если правился живой файл — переносим его
   в проект (`cp -a ~/.config/<путь> config/<путь>`), проверяем, коммитим,
   и только затем разворачиваем. **Не затирать живой файл устаревшей
   проектной копией** (так 2026-12-12 был потерян более новый
   `scripts/sway-session`).
4. После развёртывания система обязана совпадать с git. Проверка:

   ```bash
   cd ~/dev/swayconfig
   git ls-files config | while read -r f; do
       rel=${f#config/}; cmp -s "$f" "$HOME/.config/$rel" || echo "DIFF: $rel"
   done
   ```

   Пустой вывод — всё синхронно.
5. Не коммитить сгенерированное и рантайм-состояние:
   `waybar/menus/power-profile.xml` (создаёт `bar.sh`), `gtk-3.0/bookmarks`,
   `gtk-4.0/servers`, `*.bak-*`.

## Структура

```
config/sway/                 точка входа и блоки
  config                     переменные, include
  config.d/10-input.conf     клавиатура (us,ru, Alt+Shift), тачпад, мыши
  config.d/20-outputs.conf   eDP-1, scale 1.25, обои /usr/share/backgrounds/Resolute_Raccoon…
  config.d/30-theme.conf     gaps, бордюры, цвета, курсор
  config.d/35-apps.conf      Firefox на рабочем столе 5
  config.d/40-keybinds.conf  все горячие клавиши
  config.d/50-autostart.conf автозапуск (waybar, swaync, swayosd, kanshi, polkit, …)
  scripts/                   bar.sh, logout.sh, menu-скрипты, nightlight, mic-mute,
                             watchdog, swayosd-start.sh
config/waybar/               config.jsonc, style.css, scripts/, menus/
config/rofi/                 config.rasi, themes/adwaita-dark.rasi
config/wlogout/              layout и style.css (Adwaita) меню выхода
config/swaync/               уведомления (config.json, style.css)
config/swayosd/              OSD громкости/яркости
config/foot/, fuzzel/, kanshi/
config/gtk-3.0, gtk-4.0, xdg-desktop-portal, xfce4, mimeapps.list, user-dirs.dirs
```

## Текущее состояние (на момент снимка)

- `$mod` = Super.
- `Super+o` — Thunar; `Super+Return` — foot; `Super+d` — fuzzel; `Super+m` — меню звука.
- Клик по значку сети в баре — `network-menu.sh`; по звуку — `sound-menu.sh`;
  шестерёнка справа — `system-menu.sh` (батарея, профиль питания, Bluetooth,
  «не гасить экран»).
- В баре `modules-right`: трей, сеть, звук, яркость, луна, раскладка, уведомления,
  система, часы, питание. **Трей стоит первым** — так он растёт влево и не
  сдвигает остальные значки; не переставлять без просьбы.
- Глобальная тема иконок rofi — `Papirus-Dark`.
- В меню rofi нет `-mesg`; пункт «Закрыть» — сверху; выбор одним кликом.
- Каталоги по умолчанию открывает Thunar:
  `inode/directory` и `inode/mount-point` = `thunar.desktop` в `~/.config/mimeapps.list`.
  Для мгновенного запуска в автозапуске держится демон `thunar --daemon`.
- Терминал для Thunar — foot (`~/.config/xfce4/helpers.rc`, `TerminalEmulator=foot`).
- Polkit-агент — `mate-polkit` (`/usr/libexec/polkit-mate-authentication-agent-1`).
  `policykit-1-gnome` 0.105 падает с segfault при показе диалога,
  `hyprpolkitagent` даёт светлый английский диалог — оба отклонены.
- Секреты — `gnome-keyring` (владеет `org.freedesktop.secrets`); портал
  `Secret=gnome-keyring` в `config/xdg-desktop-portal/portals.conf`.
  `kwalletd6` в автозапуске больше нет.
- KDE Connect сохранён: `kdeconnectd` и сопряжение в `~/.config/kdeconnect`.
  Ради него в системе остаются `kio6`, `kded6`, `kwallet6`.
- Дисплей-менеджер — `greetd` (VT7) + `cage` + `gtkgreet`; файлы в
  `system/greetd`, сессия — `~/.config/sway/scripts/sway-session`.
  `sddm` вычищен 2026-12-12. Важно: `greetd` включается только алиасом
  `/etc/systemd/system/display-manager.service` (в `[Install]` нет `WantedBy`),
  и purge любого DM-пакета этот алиас снимает — после ребута система грузится
  в getty. Проверка: `systemctl is-enabled greetd`; лечится
  `sudo systemctl enable greetd` (то же делает `system/greetd/install.sh`).
- GTK3/GTK4 — `Adwaita-dark`, иконки `Papirus-Dark`, курсор `Adwaita`;
  KDE-шные `colors.css`, `gtk.css`, `window_decorations.css`, `assets/` и
  `gtk-modules=` удалены.

## Особенности, которые уже проверены

- `swaymsg reload` перечитывает конфиг, но **сбрасывает раскладку на `us`**.
  После reload вернуть русский:
  `swaymsg input type:keyboard xkb_switch_layout next`
- Бинды объявляются через `set $bindsym bindsym --to-code`. Без `--to-code`
  бинды на латинские буквы не работают в русской раскладке (keysym зависит
  от активной группы). Старый костыль `bindcode $mod+40` убран как дубль.
- Жесты тачпада (три пальца): `swipe:3:left/right` — соседний рабочий стол,
  `swipe:3:down` — плавающий режим.
- `Super+/` — шпаргалка по биндам (`scripts/keybindings-help.sh`). Список
  генерируется из `config.d` при каждом вызове, отдельного файла нет.
- `poweralertd` прописан в автозапуске через `command -v`; сам пакет ставится
  отдельно (`sudo apt install poweralertd`), уведомления идут через swaync.
- `swayidle` обрабатывает событие `lock` (сигнал logind), поэтому
  `loginctl lock-session` действительно блокирует экран; пункт Lock в wlogout
  вызывает `swaylock` напрямую. Настройки локскрина (индикатор раскладки,
  Caps Lock) — `~/.config/swaylock/config`.
- При reload выполняются только `exec_always` (перезапускается `bar.sh` → Waybar),
  а `exec`-строки (swayidle и т.п.) заново не запускаются.
- Выход из сессии — только через `scripts/logout.sh` (`Super+Shift+E` и Logout
  в wlogout). Голый `swaymsg exit` при `KillUserProcesses=no` оставляет процессы
  сессии (bar.sh поднимает второй waybar в новой сессии), а `xdg-desktop-portal`
  с протухшим `WAYLAND_DISPLAY` заставляет бар ждать 50 с. `loginctl
  terminate-session` использовать нельзя: SIGTERM убивает `sddm-helper`, SDDM
  считает это падением авторизации и не поднимает гредитер (проверено
  2026-12-11 23:58). `logout.sh` гасит порталы/`swaync`, закрывает sway, а
  остатки cgroup сессии убивает по одному, кроме `sddm-helper`.
- `config/waybar/menus/power-profile.xml` генерируется `bar.sh` при каждом
  старте бара (`waybar/scripts/power-menu-xml.sh`); править его бессмысленно,
  в git он не входит (см. `.gitignore`).
- `config/sway/scripts/net-settings.sh` — старый неиспользуемый скрипт.
- `swayosd-client --input-volume` в этой сборке не работает (в логе `GetInfo`);
  микрофон глушится через `mic-mute.sh` + `--custom-message`.
- Гонка при старте `swayosd-server`: иногда он занимает только
  `org.erikreider.swayosd` и не берёт `org.erikreider.swayosd-server`. Тогда
  `swayosd-client` пишет «Could not connect to SwayOSD Server» и молча ничего
  не делает — кнопки громкости и яркости «не работают». Лечится перезапуском
  сервера; в автозапуске теперь `scripts/swayosd-start.sh`, который проверяет
  имя через `busctl --user list` и делает до 3 попыток.
  Диагностика: `busctl --user list | grep swayosd` (должно быть два имени).
- Устройство PipeWire по умолчанию меняется через `pw-metadata`, а не
  `pactl set-default-*`.
- `swayidle` может быть в режиме «не гасить экран» (без `timeout 300`).
  Проверять: `pgrep -a -x swayidle`; не считать это ошибкой без вопроса.
- В меню сети NUL-иконки нельзя сохранять в переменные bash (теряется `\0`) —
  строки печатать сразу в поток.
- `nmcli` экранирует `:` в именах как `\:` — при разборе учитывать.
- KDE из системы удалён (Plasma, kwin, приложения, `polkit-kde-agent-1`,
  `kwallet6`-демон). Остались только пакеты, нужные `kdeconnect`
  (`kio6` → `kded6` + `kwallet6`). Breeze-темы больше не используются
  (`Adwaita-dark` + `Papirus-Dark`): пакеты `breeze-gtk-theme`,
  `breeze-cursor-theme`, `kf6-breeze-icon-theme`, `kde-style-breeze`,
  `plasma-integration` пока стоят, но не задействованы.
- Если в `~/.config/gtk-3.0/` снова появятся `gtk.css`, `colors.css`,
  `window_decorations.css` или `assets/` (их генерировал `kde-config-gtk-style`),
  тема станет светлой: эти файлы надо убирать.
- `gtk-4.0` — `Adwaita-dark` + `prefer-dark`; приложения на libadwaita (`papers`,
  `gnome-text-editor`) рисуются Adwaita-dark и берут акцент из `gsettings`
  (`accent-color=blue`).
- Qt5/Qt6-приложения ходят через GTK-платформу:
  `QT_QPA_PLATFORMTHEME=gtk3` в `~/.profile` (его читает greetd при
  `source_profile = true`). В текущей сессии переменную задним числом не
  поменять — новые Qt-приложения получат `Adwaita-dark`/`Papirus-Dark` только
  после перелогина; для systemd-сервисов она импортируется в
  `50-autostart.conf`.
- Грейтер — `cage` + `gtkgreet` на VT7 (`vt = 7` в `/etc/greetd/config.toml`);
  stderr грейтера пишется в `/tmp/greetd-greeter.log`, а не в journal.
- X11-приложениям нужен пакет `xwayland`; он не входит в зависимости `sway`
  и однажды был снесён `autoremove` — проверять `pgrep -a Xwayland`.
- Не запускать массовый `dpkg --purge` по `rc`-пакетам и голый
  `apt autoremove`: 2026-12-11 это удалило snap Firefox вместе с профилем
  (postrm пакета `firefox` делает `snap remove`), `/etc/default/grub`
  (conffile `grub-pc`), `xwayland`, `unattended-upgrades`,
  `software-properties-common`. Сначала список, потом точечное удаление.

## Как проверять правки

```bash
# синтаксис конфига sway (включая config.d)
sway --validate -c ~/.config/sway/config

# JSON бара
python3 -c "import json;json.load(open('$HOME/.config/waybar/config.jsonc'))"

# перечитать бар без перезапуска сессии
pkill -USR2 -x waybar

# перечитать sway (помнить про раскладку!)
swaymsg reload

# эффективный конфиг rofi
rofi -dump-config | grep icon-theme

# скриншот
grim -o eDP-1 /tmp/opencode/check.png
```

Меню удобно проверять, подменив `rofi` в `PATH` тестовым скриптом, который
пишет вход в файл и отдаёт заранее заданные строки, — тогда видно, что именно
печатает скрипт, без реальных кликов.

## Развёртывание

Подробно — в `README.md`. Кратко: копировать `config/<name>/` в
`~/.config/<name>/` через `rsync -a`, предварительно сделав бэкап. Вариант с
симлинками описан там же; при симлинках сгенерированный
`waybar/menus/power-profile.xml` будет появляться внутри проекта.

## Чего не делать без разрешения

- Не менять `~/.config/mimeapps.list` вне проекта.
- Не трогать темы, иконки, курсоры, шрифты.
- Не менять порядок модулей Waybar и глобальные настройки rofi.
- Не удалять `mate-polkit` — он провайдер `polkit-1-auth-agent`; без него `apt`
  при пересчёте зависимостей тянет `gnome-shell` (72 пакета).
- Не удалять `kio6`, `kded6`, `kwallet6` — они нужны `kdeconnect`.
- Не запускать `apt autoremove` без `--dry-run` и разбора списка; нужное
  (`flatpak`, `xwayland`, `sddm`, `kdeconnect`, `libnotify-bin`, иконки Papirus)
  предварительно помечать `apt-mark manual`.
- Не добавлять биндинги/меню «на всякий случай».
