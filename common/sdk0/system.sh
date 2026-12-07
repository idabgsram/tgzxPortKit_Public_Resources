#!/bin/bash
#
# common/sdk0/system.sh
#
# Runs for every build whose SOURCE ROM has this Android SDK level (here the
# made-up level 0), right after common/global/system.sh. Put fixes here that
# every port of one Android version needs, whatever the source ROM or device.
# For Android 16 the folder would be common/sdk36/.
#

# ── Arguments ───────────────────────────────────────────────────────────────
projectDir=$1        # the system partition being built
sdkDir=$2            # this folder: common/sdk0
buildType=$3
toolsDirectory=$4
isSar=$5             # DEVICE_SYSTEM_AS_ROOT of the device
featureConfig=$6     # DEVICE_FEATURE_CONFIG of the device

rootSystem=""
if [ "$isSar" == "true" ]; then
    rootSystem="system/"
fi
sys=$projectDir/${rootSystem}

# Example: a property every port of this Android version needs.
sudo chmod 666 ${sys}build.prop
echo "
# Added by common/sdk0/system.sh
ro.tgzx.sdk_fixes=1
" | sudo tee -a ${sys}build.prop > /dev/null
sudo chmod 600 ${sys}build.prop
sudo chcon u:object_r:system_file:s0 ${sys}build.prop
