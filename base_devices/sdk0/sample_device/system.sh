#!/bin/bash
#
# base_devices/sdk0/sample_device/system.sh
#
# Device script for the system partition. It runs for every source ROM you
# build for this phone, LAST among the system scripts:
#   common/global/system.sh
#   common/sdk0/system.sh
#   sources/<rom>/system.sh
#   sources/<rom>/system.sample_device.sh
#   base_devices/sdk0/sample_device/system.sh   <- this one
# so it has the final word. Put here what this phone needs from ANY ROM.
#

# ── Arguments ───────────────────────────────────────────────────────────────
projectDir=$1        # the system partition being built
targetDir=$2         # the phone's stock system partition, untouched
deviceTargetDir=$3   # this recipe folder: base_devices/sdk0/sample_device
buildType=$4
toolsDirectory=$5
featureConfig=$6     # DEVICE_FEATURE_CONFIG from ./config

# This device is system-as-root (DEVICE_SYSTEM_AS_ROOT=true), so the /system
# files are in $projectDir/system.
sys=$projectDir/system

# ── 1. Screen density and other phone props ─────────────────────────────────
# The source ROM's value fits the source phone; comment it out and set this
# phone's own.
sudo chmod 666 $sys/build.prop
sudo sed -i "s/^ro.sf.lcd_density=/#ro.sf.lcd_density=/" $sys/build.prop
echo "
# base_devices/sdk0/sample_device/system.sh
ro.sf.lcd_density=420
" | sudo tee -a $sys/build.prop > /dev/null

# ── 2. Feature flags from the device config ─────────────────────────────────
# DEVICE_FEATURE_CONFIG=sample_feature,demo_mode switches these on.
if [[ $featureConfig == *demo_mode* ]]; then
    echo "persist.sample.demo_mode=1" | sudo tee -a $sys/build.prop > /dev/null
fi
sudo chmod 600 $sys/build.prop
sudo chcon u:object_r:system_file:s0 $sys/build.prop

# ── 3. Build type switches ──────────────────────────────────────────────────
# buildType is what you typed after the device name: debug, release, or a
# variant like debug_enforcing. Test it with patterns.
if [[ $buildType == debug* ]]; then
    echo "system.sh: debug build, keeping extra logging"
fi

# ── 4. Copy a file kept in this device folder ───────────────────────────────
# base_devices/sdk0/sample_device/system/etc/sample_device_permissions.xml
# goes to /system/etc/permissions/ on the phone.
sudo cp $deviceTargetDir/system/etc/sample_device_permissions.xml \
    $sys/etc/permissions/sample_device_permissions.xml
sudo chown 0:0 $sys/etc/permissions/sample_device_permissions.xml
sudo chmod 644 $sys/etc/permissions/sample_device_permissions.xml
sudo chcon u:object_r:system_file:s0 $sys/etc/permissions/sample_device_permissions.xml

# ── 5. Take a file from the phone's stock system (OPTIONAL) ─────────────────
# $targetDir is the stock system of the phone: copy from it when the phone's
# own version of a file works better than the source ROM's.
if [ -f $targetDir/system/etc/sample_stock_only.conf ]; then
    sudo cp -a $targetDir/system/etc/sample_stock_only.conf $sys/etc/sample_stock_only.conf
fi
