# swayconfig

Снимок конфигурации рабочего окружения Sway (ноутбук, Ubuntu 26.04).
Создан 2026-12-11 из `~/.config`, в тот же день обновлён после удаления KDE
и перехода на `mate-polkit` + `gnome-keyring`.

Здесь только конфиги и скрипты. После миграции правки вносились и в проект,
и в живые `~/.config` — файлы синхронизированы (проверяется через `diff`).

## Структура

```
config/                     ← этот каталог по смыслу равен ~/.config
├── sway/                   точка входа и всё, что относится к sway
│   ├── config              переменные и include
│   ├── config.d/
│   │   ├── 10-input.conf   клавиатура (us,ru, Alt+Shift), тачпад, мыши
│   │   ├── 20-outputs.conf монитор eDP-1, масштаб, обои
│   │   ├── 30-theme.conf   отступы, бордюры, цвета, курсор
│   │   ├── 35-apps.conf    правила окон (Firefox на столе 5)
│   │   ├── 40-keybinds.conf горячие клавиши
│   │   └── 50-autostart.conf автозапуск сессии
│   └── scripts/            bar.sh, меню (сеть/звук/система), ночной режим,
│                           mic-mute, скриншоты, watchdog, запуск swayosd,
│                           шпаргалка клавиш (keybindings-help.sh)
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
├── xfce4/xfconf/…/thunar.xml  настройки вида Thunar (иконки, размер окна)
├── mimeapps.list           обработчики по умолчанию (каталоги — Thunar)
└── user-dirs.dirs          XDG-каталоги
```

## Что важно знать

- `config/waybar/menus/power-profile.xml` **генерируется** скриптом
  `config/sway/scripts/bar.sh` при каждом запуске/перезапуске бара из
  `waybar/scripts/power-menu-xml.sh`. Править его в проекте бессмысленно,
  файл указан в `.gitignore` и в репозиторий не попадает.
- `config/sway/scripts/net-settings.sh` — старый скрипт, больше не используется
  (клик по сети вызывает `network-menu.sh`).
- Обои берутся из `/usr/share/backgrounds/Resolute_Raccoon_Wallpaper_Dimmed_3840x2160.png`
  (пакет `ubuntu-wallpapers`) — системный файл, в проект не входит. Раньше здесь
  были обои KDE `DarkestHour`; 11.12.2026 они исчезли вместе с пакетом
  `plasma-workspace-wallpapers`, и sway показывал красную полосу с ошибкой
  конфига. Если файл пропадёт снова — `bg` можно заменить на `bg #1b1e20 solid_color`.
- В файлах нет жёстко прописанного домашнего каталога и имени пользователя:
  используются `~` и `$HOME`; `system/greetd/start-greeter.sh` определяет HOME
  первого обычного пользователя через `getent` (он работает от `_greetd`).
  Проект переносим между пользователями, кроме путей к системным пакетам и
  обоям.
- Секретов, токенов, паролей и адресов электронной почты в файлах нет
  (проверено grep). В `.gitignore` — только сгенерированный
  `waybar/menus/power-profile.xml` и личные бэкапы `*.bak-*`: в репозиторий
  попадают лишь исходные конфиги и скрипты.
- `swaymsg reload` сбрасывает раскладку на `us`; после reload нужно вернуть `ru`
  (например `swaymsg input type:keyboard xkb_switch_layout next`).

## Чего здесь нет

- `waybar/backup-2026-12-10/` — старый бэкап;
- логи `~/.local/share/sway/logs/` — runtime;
- резервные копии `*.bak-20261211` в `config.d/` — личные бэкапы правок;
- `gtk-3.0/bookmarks` и `gtk-4.0/servers` (заметки файлового диалога GTK,
  личные пути и SMB-ссылки);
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

cp -a config/gtk-3.0/settings.ini ~/.config/gtk-3.0/
cp -a config/gtk-4.0/settings.ini ~/.config/gtk-4.0/
cp -a config/xdg-desktop-portal/portals.conf ~/.config/xdg-desktop-portal/
cp -a config/xfce4/helpers.rc ~/.config/xfce4/
mkdir -p ~/.config/xfce4/xfconf/xfce-perchannel-xml
cp -a config/xfce4/xfconf/xfce-perchannel-xml/thunar.xml \
      ~/.config/xfce4/xfconf/xfce-perchannel-xml/
cp -a config/mimeapps.list ~/.config/
cp -a config/user-dirs.dirs ~/.config/
```

Вариант 2 — симлинки (проект становится источником истины):

```bash
mv ~/.config/sway ~/.config/sway.bak
ln -s ~/dev/swayconfig/config/sway ~/.config/sway
# то же для waybar, rofi, swaync, swayosd, foot, fuzzel, kanshi, swaylock, wlogout
```

При симлинках `bar.sh` будет писать сгенерированный `power-profile.xml`
внутрь проекта — это нормально, просто не коммитьте его изменения.

Тема Qt/GTK в `config/` умещается не целиком: в `~/.profile` (его читает
`/etc/sddm/wayland-session` до запуска sway) должно быть:

```bash
export QT_QPA_PLATFORMTHEME=gtk3
export XCURSOR_THEME=Adwaita
export XCURSOR_SIZE=24
```

Нужны пакеты `papirus-icon-theme` и `qt5-gtk-platformtheme` (Qt6-плагин
`qt6-gtk-platformtheme` уже в системе). После правки `~/.profile` нужен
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

## Основные зависимости

```
sway swaybg swayidle swaylock
waybar rofi fuzzel foot
swaync swayosd kanshi wlsunset
grim slurp swappy wf-recorder
cliphist wl-clipboard
playerctl pavucontrol pipewire-pulse jq
network-manager nm-connection-editor blueman
mate-polkit gnome-keyring
thunar
xdg-desktop-portal-wlr xdg-desktop-portal-gtk
xwayland
wlogout
fonts-font-awesome fonts-jetbrains-mono
papirus-icon-theme qt5-gtk-platformtheme
```

- Тема: `Adwaita-dark` для GTK3/GTK4, иконки `Papirus-Dark` (GTK и Qt), курсор
  `Adwaita`. Qt-приложения берут тему из GTK через
  `QT_QPA_PLATFORMTHEME=gtk3` (`qt6-gtk-platformtheme`, `qt5-gtk-platformtheme`);
  переменная экспортируется в `~/.profile`, который читает
  `/etc/sddm/wayland-session` перед запуском sway.

- `mate-polkit` — агент GUI-авторизации (blueman, `nm-connection-editor`,
  `pkexec`). Проверенные альтернативы не подошли: `policykit-1-gnome` 0.105
  падает с segfault при показе диалога, `hyprpolkitagent` даёт светлый
  непереведённый диалог. Пакет `polkit-kde-agent-1` удалён вместе с KDE.
- `gnome-keyring` — секреты (`org.freedesktop.secrets`) и портал
  `Secret=gnome-keyring`. KWallet (`kwalletd6`) в сессии больше не запускается.
- `kdeconnect` — оставлен сознательно (единственная связка с Android). Тянет
  KF6-рантайм: `kio6` → `kded6` + `kwallet6`. Поэтому KF6-библиотеки из
  системы не вычищены полностью; это цена за KDE Connect.
- `sddm` — дисплей-менеджер, greeter на X11 (`/etc/sddm.conf.d/50-sway.conf`),
  тема `debian-elarun`, сессия по умолчанию `sway`.

## Приложения, заменившие KDE

| Было (KDE) | Сейчас |
|---|---|
| dolphin | thunar |
| konsole | foot |
| kate | gnome-text-editor |
| okular | papers (PDF по умолчанию — Firefox) |
| ark | file-roller + thunar-archive-plugin |
| gwenview | swayimg |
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
