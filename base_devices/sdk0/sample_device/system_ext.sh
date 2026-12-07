#!/bin/bash
#
# base_devices/sdk0/sample_device/system_ext.sh
#
# Device script for the system_ext partition: runs last among the system_ext
# scripts, for every source ROM. Nothing to do for this sample phone; the
# file shows the arguments and where such a script goes. A device script is
# optional: tgzx skips scripts that do not exist.
#

projectDir=$1        # the system_ext partition being built
targetDir=$2         # the phone's stock system_ext, untouched
deviceTargetDir=$3   # this recipe folder
buildType=$4
toolsDirectory=$5
featureConfig=$6

echo "system_ext.sh (sample_device): nothing to change"
