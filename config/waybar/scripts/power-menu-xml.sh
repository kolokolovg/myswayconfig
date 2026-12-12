#!/bin/sh
# Генерирует XML-меню выбора режима питания для Waybar.
#
# Waybar читает menu-file (см. man 5 waybar-menu) при создании модуля, то есть
# один раз при старте бара. Поэтому актуальный профиль отмечаем галочкой
# на момент запуска: bar.sh вызывает этот скрипт перед запуском waybar.
# Пункты меню — GtkRadioMenuItem, при клике GTK сам переставляет галочку.
#
# Иконки — глифы FontAwesome 4.7 (как в баре): лист, весы, молния.
# Глифы записаны UTF-8 через октеты, потому что printf в dash не умеет \u.

LEAF=$(printf '\357\201\254')    # U+F06C  leaf        — экономия
SCALE=$(printf '\357\211\216')   # U+F24E  balance-scale — сбалансированный
BOLT=$(printf '\357\203\247')    # U+F0E7  bolt        — производительность

cur=$(powerprofilesctl get 2>/dev/null)
[ -n "$cur" ] || cur=balanced

active() { [ "$1" = "$cur" ] && echo True || echo False; }

cat <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<interface>
  <object class="GtkMenu" id="menu">
    <child>
      <object class="GtkRadioMenuItem" id="power-saver">
        <property name="label">$LEAF  Экономия</property>
        <property name="active">$(active power-saver)</property>
      </object>
    </child>
    <child>
      <object class="GtkRadioMenuItem" id="balanced">
        <property name="label">$SCALE  Сбалансированный</property>
        <property name="group">power-saver</property>
        <property name="active">$(active balanced)</property>
      </object>
    </child>
    <child>
      <object class="GtkRadioMenuItem" id="performance">
        <property name="label">$BOLT  Производительность</property>
        <property name="group">power-saver</property>
        <property name="active">$(active performance)</property>
      </object>
    </child>
  </object>
</interface>
EOF
