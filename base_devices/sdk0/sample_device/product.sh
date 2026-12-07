#!/bin/bash
#
# base_devices/sdk0/sample_device/product.sh
#
# Device script for the product partition: runs last among the product
# scripts, for every source ROM.
#

# ── Arguments ───────────────────────────────────────────────────────────────
projectDir=$1        # the product partition being built
targetDir=$2         # the phone's stock product partition, untouched
deviceTargetDir=$3   # this recipe folder
buildType=$4
toolsDirectory=$5
featureConfig=$6

# Example: keep the phone's own boot animation, if the stock product has one.
# OPTIONAL: only when the file exists.
if [ -f $targetDir/media/bootanimation.zip ]; then
    sudo cp -a $targetDir/media/bootanimation.zip $projectDir/media/bootanimation.zip
fi
