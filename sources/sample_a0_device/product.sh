#!/bin/bash
#
# sources/sample_a0_device/product.sh
#
# Source ROM script for the product partition (OEM apps, overlays, and the
# product build.prop at etc/build.prop). Runs for every device.
#

# ── Arguments ───────────────────────────────────────────────────────────────
projectDir=$1        # the product partition being built
sourceDir=$2         # the source ROM's product partition, untouched
deviceSourceDir=$3   # this recipe folder
buildType=$4
toolsDirectory=$5
featureConfig=$6

# ── 1. Product build.prop ───────────────────────────────────────────────────
# Example: the source phone had one SIM slot, most phones you port to have
# two. Delete the old lines and add the new ones.
sudo chmod 666 $projectDir/etc/build.prop
sudo sed -i "/^ro.telephony.sim_slots.count=/d" $projectDir/etc/build.prop
echo "
# sources/sample_a0_device/product.sh
ro.telephony.sim_slots.count=2
" | sudo tee -a $projectDir/etc/build.prop > /dev/null
sudo chmod 600 $projectDir/etc/build.prop
sudo chcon u:object_r:system_file:s0 $projectDir/etc/build.prop

# ── 2. Remove an overlay made for the source phone ──────────────────────────
# ROMs often ship a framework overlay generated for their own phone (screen
# cutout, rounded corners, ...). On another phone it does more harm than
# good: remove it, and give the new phone its own overlay (see
# vendor.sample_device.sh, block 7).
sudo rm -f $projectDir/overlay/framework-res__sample_a0__auto_generated_rro_product.apk
