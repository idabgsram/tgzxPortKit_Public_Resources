#!/bin/bash
#
# base_devices/sdk0/sample_device/vendor.sh
#
# Device script for the vendor partition. The vendor being built starts as a
# copy of this phone's stock vendor (DEVICE_USE_IMAGE=vendor). It runs for
# every source ROM, after common/global/vendor.sh and sources/<rom>/vendor.sh.
# (sources/<rom>/vendor.<device>.sh runs after it, at the end of the build.)
#

# ── Arguments ───────────────────────────────────────────────────────────────
projectDir=$1        # the vendor partition being built
targetDir=$2         # the phone's stock vendor, untouched
deviceTargetDir=$3   # this recipe folder: base_devices/sdk0/sample_device
buildType=$4
toolsDirectory=$5
featureConfig=$6

# ── 1. Overwrite a file's content but keep its owner, mode and label ────────
# `rsync --inplace --no-owner --no-group --no-perms` writes only the content
# into the existing file. Here: a volume curve tuned for this phone, kept in
# base_devices/sdk0/sample_device/vendor/etc/.
# OPTIONAL: only when the stock vendor has the file.
if [ -f $projectDir/etc/sample_audio_policy_volumes.xml ]; then
    sudo rsync --inplace --no-owner --no-group --no-perms \
        $deviceTargetDir/vendor/etc/sample_audio_policy_volumes.xml \
        $projectDir/etc/sample_audio_policy_volumes.xml
fi

# ── 2. Edit the fstab (OPTIONAL) ────────────────────────────────────────────
# The fstab says how the phone mounts its partitions. Example: when the
# device lists "no_avb_check" in DEVICE_FEATURE_CONFIG, drop the "avb" flags
# so a changed system still mounts on a phone with verified boot turned off.
# The fstab name differs per phone (fstab.<hardware>): check yours.
if [[ $featureConfig == *no_avb_check* ]] && [ -f $projectDir/etc/fstab.sample ]; then
    sudo sed -i -e "s/,avb=vbmeta_system//g" -e "s/,avb_keys=[^,]*//g" -e "s/,avb//g" \
        $projectDir/etc/fstab.sample
fi

# ── 3. Vendor build.prop ────────────────────────────────────────────────────
sudo chmod 666 $projectDir/build.prop
sudo sed -i "s/^ro.vendor.sample.stock_only=/#ro.vendor.sample.stock_only=/" $projectDir/build.prop
sudo chmod 600 $projectDir/build.prop
sudo chcon u:object_r:vendor_file:s0 $projectDir/build.prop
