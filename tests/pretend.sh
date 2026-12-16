#!/bin/sh
# A chip with 32 pins that aren't really there: Linux has
# a driver that pretends - & lets us press the buttons
#
#   sudo sh tests/pretend.sh
#
# (gpio-sim - or gpio-mockup, where that's the one
# there is: e.g. on Raspberry Pi OS)

set -e

if modprobe gpio-sim 2>/dev/null; then
    sim=/sys/kernel/config/gpio-sim/arturo
    [ -d $sim ] && exit 0
    mountpoint -q /sys/kernel/config || mount -t configfs none /sys/kernel/config
    mkdir -p $sim/bank
    echo 32 > $sim/bank/num_lines
    echo 1 > $sim/live
else
    modprobe gpio-mockup gpio_mockup_ranges=-1,32
fi
sleep 0.5
