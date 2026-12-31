#!/system/bin/sh
# Force the dwc3 controller into peripheral mode once its module is loaded
M=/sys/bus/platform/devices/4e00000.ssusb/mode
L=/tmp/usbfix.log
while true; do
    if [ -f $M ] && [ "$(cat $M)" = "none" ]; then
        C=$(getprop sys.usb.config)
        setprop sys.usb.config none
        sleep 1
        echo peripheral > $M
        sleep 1
        setprop sys.usb.config ${C:-adb}
        sleep 2
        echo "$(date) mode=$(cat $M) config=$(getprop sys.usb.config)" >> $L
    fi
    sleep 3
done
