#!/bin/bash
#
# sources/sample_a0_device/vendor.sh
#
# Source ROM script for the vendor partition. The vendor being built is the
# PHONE's own vendor (DEVICE_USE_IMAGE=vendor in the device config), so this
# script brings over what the source ROM's system side expects to find in
# a vendor: props, config files, small data files. It runs for every device.
#
# Larger things (HAL services, libraries, policy) depend on the phone and go
# into vendor.<device>.sh, see vendor.sample_device.sh.
#

# ── Arguments ───────────────────────────────────────────────────────────────
projectDir=$1        # the vendor partition being built (the phone's vendor)
sourceDir=$2         # the SOURCE ROM's vendor partition, untouched
deviceSourceDir=$3   # this recipe folder
buildType=$4
toolsDirectory=$5
featureConfig=$6

# ── 1. Vendor build.prop ────────────────────────────────────────────────────
# Comment out stock values and add the ones the source ROM expects.
sudo chmod 666 $projectDir/build.prop
sudo sed -i "s/^ro.config.ringtone=/#ro.config.ringtone=/" $projectDir/build.prop
echo "
# sources/sample_a0_device/vendor.sh
ro.config.ringtone=Sample_Ringtone.ogg
ro.vendor.sample.rom_feature=1
" | sudo tee -a $projectDir/build.prop > /dev/null
sudo chmod 600 $projectDir/build.prop
sudo chcon u:object_r:vendor_file:s0 $projectDir/build.prop

# A vendor prop that no vendor_property_contexts line covers can not be set
# on an enforcing build: add one.
sudo chmod 666 $projectDir/etc/selinux/vendor_property_contexts
echo "
ro.vendor.sample. u:object_r:build_vendor_prop:s0
" | sudo tee -a $projectDir/etc/selinux/vendor_property_contexts > /dev/null
sudo chmod 644 $projectDir/etc/selinux/vendor_property_contexts
sudo chcon u:object_r:vendor_configs_file:s0 $projectDir/etc/selinux/vendor_property_contexts

# ── 2. Copy config files from the source vendor ─────────────────────────────
# `cp -a` keeps the source file's owner, mode and label, which is right for
# config files that sit at the same path on both vendors.
# OPTIONAL: each file only when the source vendor has it.
for f in etc/sample_audio_policy_volumes.xml etc/sample_media_codecs.xml; do
    if [ -f $sourceDir/$f ]; then
        sudo cp -a $sourceDir/$f $projectDir/$f
    fi
done

# ── 3. Read another partition of the source ROM ─────────────────────────────
# Every partition of the build has its own folders next to each other:
#   <part>_src     the source ROM's partition (untouched)
#   <part>_target  the phone's stock partition (untouched)
#   <part>_build   the partition being built
# From any script, reach them through ".." of your own folders, for example
# $sourceDir/../odm_src or $projectDir/../system_build. Here: the source
# ROM's odm build.prop goes into the phone's vendor/odm folder.
# OPTIONAL: only when odm is in SOURCE_MAKE_FILE and has the file.
if [ -f $sourceDir/../odm_src/etc/build.prop ] && [ -d $projectDir/odm/etc ]; then
    sudo cp -a $sourceDir/../odm_src/etc/build.prop $projectDir/odm/etc/build.prop
fi
