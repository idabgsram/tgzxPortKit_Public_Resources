#!/bin/bash
#
# sources/sample_a0_device/system.sample_device.sh
#
# A per-device variant: <partition>.<device>.sh runs ONLY when this source
# ROM is built for that device (here: sample_device), right after the
# general system.sh of this recipe. Use it for changes that only make sense
# for one source + device pair: screen size, refresh rate, camera ids, which
# fingerprint HAL the phone has, and so on.
#
# Files used only by this pair live in a folder named after the device:
#   sources/sample_a0_device/sample_device/<partition>/...
#

# ── Arguments ───────────────────────────────────────────────────────────────
projectDir=$1        # the system partition being built
sourceDir=$2         # the source ROM's system partition, untouched
deviceSourceDir=$3   # this recipe folder: sources/sample_a0_device
buildType=$4
toolsDirectory=$5
deviceDir=$6         # the device recipe folder: base_devices/sdk0/sample_device
featureConfig=$7     # DEVICE_FEATURE_CONFIG (one place later than in system.sh)

sys=$projectDir
if [ -d $projectDir/system/etc ]; then
    sys=$projectDir/system
fi
pairDir=$deviceSourceDir/sample_device

# ── 1. Change an OEM feature file for this phone ────────────────────────────
# Many ROMs read device features from an XML file (a real One UI port edits
# its floating feature file the same way). This phone's panel runs at 60 or
# 120 Hz while the source phone's ran at 60 or 90: change the values.
# OPTIONAL: only when the file exists.
featureXml=$sys/etc/sample_feature.xml
if [ -f $featureXml ]; then
    sudo sed -i -e 's|<SUPPORTED_REFRESH_RATE>60,90<|<SUPPORTED_REFRESH_RATE>60,120<|' \
        -e 's|<DEFAULT_REFRESH_RATE>90<|<DEFAULT_REFRESH_RATE>120<|' $featureXml
fi

# ── 2. Replace a config file with one kept in this recipe ───────────────────
# The file is in sources/sample_a0_device/sample_device/system/etc/.
# cp (without -a) keeps the label of the file it overwrites; set owner,
# mode and label anyway, so the result is the same when the file is new.
sudo cp $pairDir/system/etc/sample_pair_config.xml $sys/etc/sample_pair_config.xml
sudo chown 0:0 $sys/etc/sample_pair_config.xml
sudo chmod 644 $sys/etc/sample_pair_config.xml
sudo chcon u:object_r:system_file:s0 $sys/etc/sample_pair_config.xml

# ── 3. Add props only this phone needs ──────────────────────────────────────
sudo chmod 666 $sys/build.prop
echo "
# sample_a0_device on sample_device
ro.sample.pair.camera_ids=0,1
" | sudo tee -a $sys/build.prop > /dev/null
sudo chmod 600 $sys/build.prop
sudo chcon u:object_r:system_file:s0 $sys/build.prop
