# swayconfig

Снимок конфигурации рабочего окружения Sway на ноутбуке: Ubuntu 26.04.1 LTS,
sway 1.11, Wayland, экран eDP-1 1920x1200 при scale 1.25.

Создан 2026-12-11 из `~/.config`. Актуализирован 2026-12-13: KDE удалён
(`mate-polkit` + `gnome-keyring`), SDDM заменён на `greetd` + `cage` +
`gtkgreet`, история репозитория переписана в один подписанный коммит.

`config/` по смыслу равен `~/.config` и копируется туда. `system/` — отдельная
часть: системные файлы, которые кладутся в `/etc` и `/var/lib` от root.

Это копия, а не симлинки: правки в проекте не меняют живые конфиги, пока их
не развернуть (см. «Развёртывание»).

## Структура

```
config/                     ← по смыслу равен ~/.config
├── sway/                   точка входа и всё, что относится к sway
│   ├── config              переменные и include
│   ├── config.d/
│   │   ├── 10-input.conf   клавиатура (us,ru, Alt+Shift), тачпад, мыши
│   │   ├── 20-outputs.conf монитор eDP-1, масштаб, обои
│   │   ├── 30-theme.conf   отступы, бордюры, цвета, курсор
│   │   ├── 35-apps.conf    правила окон (Firefox на столе 5)
│   │   ├── 40-keybinds.conf горячие клавиши
│   │   └── 50-autostart.conf автозапуск сессии
│   └── scripts/
│       ├── bar.sh, watchdog.sh, swayosd-start.sh
│       ├── network-menu.sh, sound-menu.sh, system-menu.sh
│       ├── keybindings-help.sh, screenshot-window.sh, nightlight.sh
│       ├── mic-mute.sh, logout.sh, sway-session
│       └── net-settings.sh       устарел, нигде не вызывается
├── waybar/                 config.jsonc, style.css, scripts/, menus/
├── rofi/                   config.rasi, themes/
├── swaync/                 уведомления: config.json, style.css
├── swayosd/                OSD громкости/яркости: config.toml, style.css
├── foot/                   foot.ini
├── fuzzel/                 fuzzel.ini
├── kanshi/                 профили мониторов (laptop/hdmi/dp)
├── swaylock/               индикаторы раскладки/Caps на экране блокировки
├── wlogout/                меню выхода: layout, style.css (Adwaita)
├── gtk-3.0/settings.ini    тема Adwaita-dark, иконки Papirus-Dark, курсор Adwaita
├── gtk-4.0/settings.ini
├── xdg-desktop-portal/portals.conf  ScreenCast/Screenshot=wlr, Secret=gnome-keyring
├── xfce4/helpers.rc        терминал для Thunar = foot
├── xfce4/xfconf/…/thunar.xml  app-state Thunar, не версионируется
├── mimeapps.list           живые ассоциации, не версионируется
└── user-dirs.dirs          XDG-каталоги

system/greetd/              ← /etc/greetd и /var/lib/greetd (root)
├── config.toml             VT7, source_profile=true, запуск start-greeter.sh
├── start-greeter.sh        cage + gtkgreet, лог в /tmp/greetd-greeter.log
├── gtkgreet.css            оформление экрана входа
├── gtk-settings.ini        GTK-настройки пользователя _greetd
├── install.sh              раскладывает файлы и включает greetd
└── README.md               порядок перехода, откат, подводные камни

AGENTS.md                   контекст проекта для ассистента (agents.md → симлинк)
```

## Что важно знать

- `config/waybar/menus/power-profile.xml` **генерируется** скриптом
  `config/sway/scripts/bar.sh` при каждом запуске/перезапуске бара из
  `waybar/scripts/power-menu-xml.sh`. Править его в проекте бессмысленно:
  он в `.gitignore` и в репозиторий не попадает.
- `config/mimeapps.list` и `config/xfce4/xfconf/xfce-perchannel-xml/thunar.xml` —
  app-state (живые ассоциации MIME и геометрия окна Thunar). Они лежат в
  рабочей копии для развёртывания, но в `.gitignore` и в git не входят.
  В свежем клоне их не будет.
- Обои берутся из
  `/usr/share/backgrounds/Resolute_Raccoon_Wallpaper_Dimmed_3840x2160.png`
  (пакет `ubuntu-wallpapers`) — системный файл, в проект не входит. Если файл
  пропадёт, `bg` можно заменить на `bg #1b1e20 solid_color`.
- В файлах нет жёстко прописанного домашнего каталога и имени пользователя:
  используются `~` и `$HOME`. Исключение — `system/greetd/start-greeter.sh`:
  он работает от `_greetd`, поэтому HOME первого обычного пользователя
  определяет через `getent`.
- Секретов, токенов и паролей в файлах нет (проверено grep). В метаданных
  коммитов стоит имя автора и его личная почта — это осознанно, репозиторий
  публичный. `.gitignore` исключает `waybar/menus/power-profile.xml`,
  `*.bak-*`, `*~`, `config/mimeapps.list` и `thunar.xml`.
- `swaymsg reload` сбрасывает раскладку на `us`; после reload нужно вернуть
  `ru` (`swaymsg input type:keyboard xkb_switch_layout next`).
- `swaymsg reload` выполняет только `exec_always` (перезапускается
  `bar.sh` → Waybar), а `exec`-строки заново не запускаются. Поэтому
  `swayidle` после reload остаётся со старыми аргументами — его надо
  перезапустить или перелогиниться.
- `swayidle` (см. `config.d/50-autostart.conf`): через 5 минут простоя гасит
  панель (`output * dpms off`), через 10 минут запускает `swaylock`; кроме
  того блокирует экран перед сном и по сигналу logind (`loginctl lock-session`).
  Пункт Lock в `wlogout` и `Super+Escape` запускают `swaylock` напрямую.
  Пункт «Не гасить экран» в `system-menu.sh` перезапускает `swayidle` без
  `timeout`-событий, сохраняя `before-sleep`.
- `greetd` включается только алиасом `/etc/systemd/system/display-manager.service`:
  в его `[Install]` нет `WantedBy`, а `graphical.target` тянет именно
  `display-manager.service`. Любой `purge` DM-пакета алиас снимает, и после
  перезагрузки система остаётся на getty. Проверка — `systemctl is-enabled
  greetd`; лечится `sudo systemctl enable greetd` (то же делает
  `system/greetd/install.sh`). Подробности — `system/greetd/README.md`.
- Thunar держится в памяти демоном `thunar --daemon` (автозапуск), а терминал
  для него — foot через `config/xfce4/helpers.rc`.
- Qt-приложения ходят через GTK-платформу: `QT_QPA_PLATFORMTHEME=gtk3`
  экспортируется в `~/.profile`, который читает `greetd` при
  `source_profile = true`. В текущей сессии переменную задним числом не
  поменять — нужен перелогин.

## Чего здесь нет (не версионируется)

- `waybar/backup-*` и любые `*.bak-*`, `*~` — личные резервные копии правок;
- логи `~/.local/share/sway/logs/` — runtime;
- `config/mimeapps.list` и `thunar.xml` — app-state (см. выше);
- `waybar/menus/power-profile.xml` — генерируется при старте бара;
- `gtk-3.0/bookmarks` и `gtk-4.0/servers` (личные пути и SMB-ссылки
  файлового диалога GTK);
- шрифты, обои и прочие системные файлы.

## Развёртывание

Сначала бэкап текущих конфигов:

```bash
cp -a ~/.config/sway ~/.config/sway.bak-$(date +%F)
```

Вариант 1 — копирование (просто и безопасно):

```bash
cd ~/dev/swayconfig
for d in sway waybar rofi swaync swayosd foot fuzzel kanshi swaylock wlogout; do
    rsync -a "config/$d/" "$HOME/.config/$d/"
done

install -Dm644 config/gtk-3.0/settings.ini  ~/.config/gtk-3.0/settings.ini
install -Dm644 config/gtk-4.0/settings.ini  ~/.config/gtk-4.0/settings.ini
install -Dm644 config/xdg-desktop-portal/portals.conf \
               ~/.config/xdg-desktop-portal/portals.conf
install -Dm644 config/xfce4/helpers.rc      ~/.config/xfce4/helpers.rc
install -Dm644 config/user-dirs.dirs        ~/.config/user-dirs.dirs

# app-state: только если файлы есть в рабочей копии
install -Dm644 config/mimeapps.list ~/.config/mimeapps.list
install -Dm644 config/xfce4/xfconf/xfce-perchannel-xml/thunar.xml \
               ~/.config/xfce4/xfconf/xfce-perchannel-xml/thunar.xml
```

Вариант 2 — симлинки (проект становится источником истины):

```bash
mv ~/.config/sway ~/.config/sway.bak
ln -s ~/dev/swayconfig/config/sway ~/.config/sway
# то же для waybar, rofi, swaync, swayosd, foot, fuzzel, kanshi, swaylock, wlogout
```

При симлинках `bar.sh` будет писать сгенерированный `power-profile.xml`
внутрь проекта — это нормально, просто не коммитьте его изменения.

Системная часть — экран входа (нужен root; пакеты ставит пользователь):

```bash
sudo apt install greetd cage gtkgreet
sudo ./system/greetd/install.sh     # раскладывает файлы и включает greetd
systemctl is-enabled greetd         # ожидается enabled
readlink -f /etc/systemd/system/display-manager.service
```

`install.sh` до установки пакетов запускать нельзя: пакет создаёт
пользователя `_greetd` и каталог `/var/lib/greetd`.

В `~/.profile` (его читает greetd благодаря `source_profile = true`) должно
быть:

```bash
export QT_QPA_PLATFORMTHEME=gtk3
export XCURSOR_THEME=Adwaita
export XCURSOR_SIZE=24
```

Нужны пакеты `papirus-icon-theme` и `qt5-gtk-platformtheme` (Qt6-плагин
`qt6-gtk-platformtheme` тоже стоит). После правки `~/.profile` нужен
перелогин — иначе новые Qt-приложения не увидят переменную.

Тему для GTK4/порталов и libadwaita задать в dconf:

```bash
gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark'
gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'
gsettings set org.gnome.desktop.interface cursor-theme 'Adwaita'
```

После развёртывания:

```bash
swaymsg reload
pkill -USR2 -x waybar    # перечитать конфиг бара
```

`swayidle` перезапускается только вместе с сессией (строка `exec` в
`50-autostart.conf`) — либо вручную, либо перелогином.

Проверить, что проект и живая система совпадают:

```bash
cd ~/dev/swayconfig
git ls-files config | while read -r f; do
    rel=${f#config/}
    cmp -s "$f" "$HOME/.config/$rel" || echo "DIFF: $rel"
done
```

Пустой вывод — всё синхронно.

## Основные зависимости

```
sway swaybg swayidle swaylock
waybar rofi fuzzel foot
sway-notification-center swayosd kanshi wlsunset
grim slurp swappy wf-recorder
cliphist wl-clipboard
playerctl pavucontrol pipewire-pulse jq brightnessctl
network-manager nm-connection-editor blueman
bluez power-profiles-daemon upower
mate-polkit gnome-keyring
thunar file-roller thunar-archive-plugin
xdg-desktop-portal-wlr xdg-desktop-portal-gtk
xwayland wlogout libnotify-bin
greetd cage gtkgreet
fonts-font-awesome fonts-jetbrains-mono
papirus-icon-theme qt5-gtk-platformtheme qt6-gtk-platformtheme
```

- Пакет уведомлений называется `sway-notification-center` (бинарники
  `swaync`, `swaync-client`); отдельного пакета `swaync` в Ubuntu нет.
- `poweralertd` — опционален: автозапуск идёт через
  `command -v poweralertd`, уведомления о заряде приходят в `swaync`.
- Тема: `Adwaita-dark` для GTK3/GTK4, иконки `Papirus-Dark` (GTK и Qt),
  курсор `Adwaita`. Qt-приложения берут тему из GTK через
  `QT_QPA_PLATFORMTHEME=gtk3`.
- `mate-polkit` — агент GUI-авторизации (blueman, `nm-connection-editor`,
  `pkexec`). Проверенные альтернативы не подошли: `policykit-1-gnome` 0.105
  падает с segfault при показе диалога, `hyprpolkitagent` даёт светлый
  непереведённый диалог.
- `gnome-keyring` — секреты (`org.freedesktop.secrets`) и портал
  `Secret=gnome-keyring`. KWallet (`kwalletd6`) в сессии не запускается.
- `kdeconnect` — оставлен сознательно (связка с Android). Тянет KF6-рантайм:
  `kio6` → `kded6` + `kwallet6`; поэтому эти пакеты из системы не вычищены.
- `greetd` + `cage` + `gtkgreet` — экран входа на VT7. Грейтер работает от
  пользователя `_greetd`, сессия sway запускается через
  `config/sway/scripts/sway-session`, который выставляет
  `XDG_CURRENT_DESKTOP=sway:wlroots`, `XDG_SESSION_TYPE=wayland` (greetd,
  в отличие от SDDM, этого не делает).
- Flatpak-приложения: `org.keepassxc.KeePassXC` (автозапуск в сессии),
  `com.interversehq.qView` (просмотр изображений по умолчанию),
  `org.kde.okular` (PDF по умолчанию).

## Приложения, заменившие KDE

| Было (KDE) | Сейчас |
|---|---|
| dolphin | thunar |
| konsole | foot |
| kate | gnome-text-editor |
| okular | okular (flatpak; PDF по умолчанию) |
| ark | file-roller + thunar-archive-plugin |
| gwenview | qView (flatpak, обработчик по умолчанию); swayimg установлен |
| kcalc | gnome-calculator |
| kcharselect | gucharmap |
| kde-spectacle | grim + slurp + swappy (биндинги `Print`) |
| partitionmanager | gparted |
| plasma-systemmonitor, kinfocenter | btop |
| print-manager | system-config-printer |
| skanpage | simple-scan |
| usb-creator-kde | usb-creator-gtk |
| syncthingtray-kde-plasma | syncthingtray |
| plasma-nm | nmcli + `network-menu.sh` |
| bluedevil | blueman + `system-menu.sh` |
| powerdevil | power-profiles-daemon + `system-menu.sh` |
| kscreen | kanshi + wlr-randr |
| kscreenlocker | swaylock |
| knighttime | wlsunset + `nightlight.sh` |

## История репозитория

Репозиторий публичный: `kolokolovg/myswayconfig`. 2026-12-13 история переписана
в один корневой GPG-подписанный коммит; старые SHA из ветки убраны, но GitHub
может ещё отдавать их из кэша по прямому адресу.
