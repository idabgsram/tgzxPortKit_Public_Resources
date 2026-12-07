#!/bin/bash
#
# sources/sample_a0_device/post-build.sample_device.sh
#
# Post-build script of a source + device pair: runs once after the images
# are built, only when this ROM is built for sample_device, before the
# device's own post-build.sh.
#

outDirectory=$1      # the folder that holds the output folder (work/out)
outName=$2           # the output folder's name: <rom>_<device>_out
recipeDir=$3         # this recipe folder: sources/sample_a0_device
buildType=$4
toolsDirectory=$5
deviceDir=$6         # the device recipe folder

out=$outDirectory/$outName

# Example: note what was built, next to the images.
echo "source: sample_a0_device
device: $(basename $deviceDir)
build type: ${buildType}
date: $(date +%Y-%m-%d)" > $out/BUILD_INFO.txt
