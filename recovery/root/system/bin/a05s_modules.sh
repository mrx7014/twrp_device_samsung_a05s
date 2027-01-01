#!/system/bin/sh
for m in $(cat /system/etc/a05s_modules.txt); do
  /system/bin/modprobe -d /lib/modules $m 2>/dev/null
done

L=/tmp/a05s_touch_load.log
T=/vendor/lib/modules/touch
for m in lct_tp cmd tp_info mbhc_dlkm; do
  /system/bin/toybox insmod $T/$m.ko >>$L 2>&1
done

# bootloader strings only: drop the built-in *.tpsensor= defaults
C=$(cat /proc/cmdline /proc/bootconfig 2>/dev/null | tr ' ' '\n' | grep -v 'tpsensor=')
has() { echo "$C" | grep -qiE "$1"; }

load() {
  echo "== insmod $1 $2" >>$L
  /system/bin/toybox insmod $T/$1.ko $2 >>$L 2>&1
  echo "rc=$?" >>$L
}

himax() {
  V=TXD
  has "hx83112[a-z0-9_]*boe|boe[a-z0-9_]*hx83112" && V=BOE
  load hx83112f tpsensor=HIMAX_${V}_HX83112F
}

ili() {
  P=TMB_ILI7807S
  has "ili7807[a-z0-9_]*xl|xl[a-z0-9_]*ili7807" && P=XL_ILI7807S
  if has "ili7760"; then
    P=TM_ILI77600A
    has "inx" && P=INX_ILI77600A
    has "xl[a-z0-9_]*ili7760|ili7760[a-z0-9_]*xl" && P=XL_ILI77600A
  fi
  load ilitek tpsensor=ILITEK_$P
}

chip() { load icnl9922c tpsensor=CHIPONE_INX_ICNL9922C; }

found() { sleep 2; grep -i '^N: Name=' /proc/bus/input/devices | grep -qiE "$1"; }

if has "hx83112"; then himax
elif has "ili7807|ili7760"; then ili
elif has "icnl9922|chipone"; then chip
else
  echo "panel unknown, probing" >>$L
  himax
  if ! found "himax|hx83"; then
    /system/bin/toybox rmmod hx83112f >>$L 2>&1
    ili
    if ! found "ilitek"; then
      /system/bin/toybox rmmod ilitek >>$L 2>&1
      chip
    fi
  fi
fi

echo "$C" >>$L
dmesg | grep -iE "HXTP|himax|hx83|ilitek|chipone|icnl|Unknown symbol" >>$L
cat /proc/bus/input/devices >>$L
