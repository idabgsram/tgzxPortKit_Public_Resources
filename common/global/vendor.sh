#!/bin/bash
#
# common/global/vendor.sh
#
# Runs for EVERY build, first among the scripts of the vendor partition.
# In this sample the vendor is the phone's own (DEVICE_USE_IMAGE), so this
# script changes the stock vendor of whatever device you build for.
#

# ── Arguments (same list as common/global/system.sh) ────────────────────────
projectDir=$1        # the vendor partition being built
commonDir=$2         # common/global
buildType=$3
toolsDirectory=$4
isSar=$5             # not used for vendor: vendor files are always at the top
builderName=$6
builderMachine=$7
sourceCodeName=$8
deviceCodeName=$9
featureConfig=${10}

# ── 1. Add a property to the vendor build.prop ──────────────────────────────
# The vendor build.prop is at the top of the vendor partition.
sudo chmod 666 $projectDir/build.prop
echo "
# Added by tgzx (common/global/vendor.sh)
ro.vendor.tgzx.port=1
ro.vendor.tgzx.source=${sourceCodeName}
" | sudo tee -a $projectDir/build.prop > /dev/null
sudo chmod 600 $projectDir/build.prop
sudo chcon u:object_r:vendor_file:s0 $projectDir/build.prop

# Vendor properties get their context in vendor_property_contexts.
# Vendor config files are labeled vendor_configs_file.
sudo chmod 666 $projectDir/etc/selinux/vendor_property_contexts
echo "
ro.vendor.tgzx. u:object_r:build_vendor_prop:s0
" | sudo tee -a $projectDir/etc/selinux/vendor_property_contexts > /dev/null
sudo chmod 644 $projectDir/etc/selinux/vendor_property_contexts
sudo chcon u:object_r:vendor_configs_file:s0 $projectDir/etc/selinux/vendor_property_contexts

# ── 2. Remove the precompiled SELinux policy ────────────────────────────────
# The stock vendor ships a policy compiled together with the STOCK system.
# init only uses it while the system policy hashes next to it still match;
# a ported system never matches, but removing the files makes it plain that
# init must compile the policy at boot from the new system + this vendor.
sudo rm -f $projectDir/etc/selinux/precompiled_sepolicy
sudo rm -f $projectDir/etc/selinux/precompiled_sepolicy.plat_sepolicy_and_mapping.sha256
sudo rm -f $projectDir/etc/selinux/precompiled_sepolicy.system_ext_sepolicy_and_mapping.sha256
sudo rm -f $projectDir/etc/selinux/precompiled_sepolicy.product_sepolicy_and_mapping.sha256
