#!/bin/bash
#
# sources/sample_a0_device/system_ext.sh
#
# Source ROM script for the system_ext partition. system_ext has its own
# SELinux files (etc/selinux/system_ext_*), including the mapping files
# (etc/selinux/mapping/<vendor version>.cil) that translate policy names
# between the new system and an older vendor.
#

# ── Arguments ───────────────────────────────────────────────────────────────
projectDir=$1        # the system_ext partition being built
sourceDir=$2         # the source ROM's system_ext partition, untouched
deviceSourceDir=$3   # this recipe folder
buildType=$4
toolsDirectory=$5
featureConfig=$6

# ── 1. Remove policy lines the phone's vendor can not load ──────────────────
# Example: a type that only the source phone's vendor policy declares. Find
# such names in the boot log ("unknown type") or in work/logs/selinux/.
for f in etc/selinux/system_ext_sepolicy.cil etc/selinux/mapping/0.0.cil; do
    if [ -f $projectDir/$f ]; then
        sudo sed -i "/sample_oem_only_type/d" $projectDir/$f
        sudo chcon u:object_r:system_file:s0 $projectDir/$f
    fi
done

# ── 2. Point a property at a context the phone knows ────────────────────────
if [ -f $projectDir/etc/selinux/system_ext_property_contexts ]; then
    sudo sed -i "s/sample_oem_camera_prop/exported_default_prop/g" \
        $projectDir/etc/selinux/system_ext_property_contexts
    sudo chcon u:object_r:property_contexts_file:s0 $projectDir/etc/selinux/system_ext_property_contexts
fi
