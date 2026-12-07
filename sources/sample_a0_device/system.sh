#!/bin/bash
#
# sources/sample_a0_device/system.sh
#
# Source ROM script for the system partition. It runs for every device you
# port this ROM to, after common/global/system.sh and common/sdk<N>/system.sh
# and before the device-only scripts. Fix things here that belong to the
# source ROM itself: its apps, its props, its policy.
#
# Every block below is one technique. Blocks marked OPTIONAL only run when
# the files they need exist, so the sample works on any ROM; copy the ones
# you need into your own recipe and change the names.
#

# ── Arguments ───────────────────────────────────────────────────────────────
projectDir=$1        # the system partition being built (change this one)
sourceDir=$2         # the source ROM's system partition, untouched (copy from it)
deviceSourceDir=$3   # this recipe folder: sources/sample_a0_device
buildType=$4         # debug, release, ...
toolsDirectory=$5    # tools folder (APKEditor, apktool, smali, ...)
featureConfig=$6     # DEVICE_FEATURE_CONFIG of the target device

# Paths inside a system-as-root image start with system/. Work out where the
# /system files are in the build and in the source, so the lines below work
# on both layouts.
sys=$projectDir
if [ -d $projectDir/system/etc ]; then
    sys=$projectDir/system
fi
srcSys=$sourceDir
if [ -d $sourceDir/system/etc ]; then
    srcSys=$sourceDir/system
fi

# Resources folder (the folder with sources/, base_devices/ and common/).
resources=$deviceSourceDir/../..

# ── 1. Remove apps the port does not need ───────────────────────────────────
# For long lists use an exclude list instead (excludes/system.list): it is
# applied before any script runs. rm -rf on a missing path is fine.
sudo rm -rf $sys/app/SampleMarketing
sudo rm -rf $sys/priv-app/SampleStoreClient

# ── 2. Copy root files of the source ROM ────────────────────────────────────
# On system-as-root the build keeps the PHONE's root folder. Some ROMs need
# their own root files too, like a real One UI port copies its init
# files. `cp -a` keeps owner, mode and SELinux label of the source file.
# OPTIONAL: only when the source has the file.
if [ -f $sourceDir/init.sample_rom.rc ]; then
    sudo cp -a $sourceDir/init.sample_rom.rc $projectDir/
fi

# ── 3. Edit build.prop ──────────────────────────────────────────────────────
# Comment out a line with sed, delete lines with /pattern/d, append new ones.
sudo chmod 666 $sys/build.prop
sudo sed -i "s/^ro.sample.oem.region_lock=/#ro.sample.oem.region_lock=/" $sys/build.prop
sudo sed -i "/^ro.sample.oem.debug_tag=/d" $sys/build.prop
echo "
# Added by sources/sample_a0_device/system.sh
ro.sample.rom.ported=true
" | sudo tee -a $sys/build.prop > /dev/null
sudo chmod 600 $sys/build.prop
sudo chcon u:object_r:system_file:s0 $sys/build.prop

# ── 4. Fix the platform SELinux policy ──────────────────────────────────────
# A newer ROM can use policy words an older phone's kernel or vendor policy
# does not know. Delete those lines (here every line naming a made-up class
# "sample_new_class"), then add what you need. Keep the file label.
sudo chmod 666 $sys/etc/selinux/plat_sepolicy.cil
sudo sed -i "/sample_new_class/d" $sys/etc/selinux/plat_sepolicy.cil
echo "
; sources/sample_a0_device/system.sh
(allow zygote sample_data_file (dir (read search open getattr)))
" | sudo tee -a $sys/etc/selinux/plat_sepolicy.cil > /dev/null
sudo chmod 644 $sys/etc/selinux/plat_sepolicy.cil
sudo chcon u:object_r:sepolicy_file:s0 $sys/etc/selinux/plat_sepolicy.cil

# ── 5. Patch a framework jar (OPTIONAL) ─────────────────────────────────────
# Java code in the ROM (framework.jar, services.jar, apps) is changed by
# decompiling it to smali, editing the smali text, and building it again.
# common/patches/example_jar_patch/patch.sh shows the whole flow with
# APKEditor. It needs Java and APKEditor (`tgzx tools check`), so it only
# runs when the device lists "example_jar_patch" in DEVICE_FEATURE_CONFIG.
# Real ports patch services.jar like this, for example to skip a check that
# needs hardware the new phone does not have.
if [[ $featureConfig == *example_jar_patch* ]]; then
    $resources/common/patches/example_jar_patch/patch.sh $projectDir system/framework/services.jar $toolsDirectory || exit 1
fi
