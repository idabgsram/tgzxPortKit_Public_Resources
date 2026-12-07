#!/bin/bash
#
# base_devices/sdk0/sample_device/post-build.sh
#
# Post-build script of the device: runs once after all images (and the
# super image) are built, before the release zip is made. It runs for every
# build type. sources/<rom>/post-build.<device>.sh runs just before it.
#
# The arguments are different from the partition scripts:
#

outDirectory=$1      # the folder that holds the output folder (work/out)
outName=$2           # the output folder's name: <rom>_<device>_out
deviceDir=$3         # this recipe folder
buildType=$4
toolsDirectory=$5

out=$outDirectory/$outName

# The output folder has images/<partition>.img and, when built, super.img.
# A post-build script may add files there. Files added here are also in
# the super_zip package (DEVICE_BUILD_OUTPUT=super_zip), which zips this
# folder. Example: a short flashing guide.
echo "Flashing ${outName} (${buildType})

fastboot flash super super.img
fastboot reboot
" > $out/FLASHING.txt

ls $out/images
