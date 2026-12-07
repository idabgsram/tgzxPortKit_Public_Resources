#!/bin/bash
#
# common/global/system.sh
#
# Runs for EVERY build (any source ROM, any device), first among the scripts
# of the system partition. Keep only changes here that every port needs.
#
# How tgzx runs it: on its built-in shell (`tgzx sh`), not on your system's
# bash. It looks and works like bash, but only a fixed set of commands exists
# (cp, rm, mkdir, chmod, chown, chcon, sed, grep, cat, tee, echo, ...).
# `sudo` is accepted and does nothing: there is no root and no mount, tgzx
# keeps owners, modes and SELinux labels itself. The sudo is kept only because
# recipes written for a plain Linux shell (mounted images, root-only writes) use
# it everywhere, so they run unchanged; new scripts may drop it.
# Check a script with:
#   tgzx sh --check common/global
#

# ── Arguments ───────────────────────────────────────────────────────────────
projectDir=$1        # the system partition being built (this is what you change)
commonDir=$2         # this folder: common/global (read only)
buildType=$3         # debug, release, or a variant like debug_enforcing
toolsDirectory=$4    # tools folder (APKEditor, apktool, smali, ...)
isSar=$5             # DEVICE_SYSTEM_AS_ROOT of the device: true or false
builderName=$6       # the user who runs the build
builderMachine=$7    # the build machine's OS name
sourceCodeName=$8    # source ROM name, e.g. sample_a0_device
deviceCodeName=$9    # target device name, e.g. sample_device
featureConfig=${10}  # DEVICE_FEATURE_CONFIG of the device (use ${10}, not $10)

# On a system-as-root device the system files are in $projectDir/system and
# $projectDir is the root folder (/). Otherwise $projectDir is /system itself.
rootSystem=""
if [ "$isSar" == "true" ]; then
    rootSystem="system/"
fi
sys=$projectDir/${rootSystem}

buildDate=$(date +%Y%m%d)

# ── 1. Add properties to build.prop ─────────────────────────────────────────
# Make the file writable, append lines with `tee -a`, then put back the
# normal mode and SELinux label. A file's label must match what the phone
# expects, or init can not read it.
sudo chmod 666 ${sys}build.prop
echo "
# Added by tgzx (common/global/system.sh)
ro.tgzx.port=1
ro.tgzx.build_type=${buildType}
ro.tgzx.build_date=${buildDate}
ro.tgzx.builder=${builderName}
ro.tgzx.source=${sourceCodeName}
ro.tgzx.device=${deviceCodeName}
" | sudo tee -a ${sys}build.prop > /dev/null
sudo chmod 600 ${sys}build.prop
sudo chcon u:object_r:system_file:s0 ${sys}build.prop

# ── 2. Change existing properties with sed ──────────────────────────────────
# Debug builds: adb without authorization and a debuggable system, handy
# while you look for bugs. "debug*" matches debug and debug_<anything>.
if [[ $buildType == debug* ]]; then
    sudo sed -i "s/^ro.adb.secure=1/ro.adb.secure=0/" ${sys}build.prop
    sudo sed -i "s/^ro.debuggable=0/ro.debuggable=1/" ${sys}build.prop
fi
# Privileged app permission checks: only log problems instead of refusing to
# boot. Ported ROMs often miss a whitelist entry or two.
sudo sed -i "s/^ro.control_privapp_permissions=.*/ro.control_privapp_permissions=log/" ${sys}build.prop

# ── 3. Give new properties an SELinux context ───────────────────────────────
# Each new property needs a line in a property_contexts file, or reading it
# is refused on an enforcing build. ro.tgzx. covers every ro.tgzx.* above.
sudo chmod 666 ${sys}etc/selinux/plat_property_contexts
echo "
ro.tgzx. u:object_r:build_prop:s0
" | sudo tee -a ${sys}etc/selinux/plat_property_contexts > /dev/null
sudo chmod 644 ${sys}etc/selinux/plat_property_contexts
sudo chcon u:object_r:property_contexts_file:s0 ${sys}etc/selinux/plat_property_contexts

# ── 4. Install the boot script ──────────────────────────────────────────────
# common/global/system/bin/tgzx-boot.sh sets SELinux to permissive;
# tgzx-boot_enforcing.sh keeps it enforcing. Build types ending in
# "enforcing" (debug_enforcing, release_enforcing) get the enforcing one.
bootScript=tgzx-boot.sh
if [[ $buildType == *enforcing ]]; then
    bootScript=tgzx-boot_enforcing.sh
fi
sudo cp $commonDir/system/bin/$bootScript ${sys}bin/tgzx-boot.sh
# An executable gets root:shell (0:2000) and 0755. Its label decides which
# SELinux domain it runs in: update_engine_exec makes init start it in the
# update_engine domain, which may change the SELinux mode with the rules in
# step 6.
sudo chown 0:2000 ${sys}bin/tgzx-boot.sh
sudo chmod 0755 ${sys}bin/tgzx-boot.sh
sudo chcon u:object_r:update_engine_exec:s0 ${sys}bin/tgzx-boot.sh

# ── 5. Start it from an init .rc file ───────────────────────────────────────
# Every .rc file in /system/etc/init is read by init at boot.
sudo cp $commonDir/system/etc/init/tgzx-boot.rc ${sys}etc/init/tgzx-boot.rc
sudo chown 0:0 ${sys}etc/init/tgzx-boot.rc
sudo chmod 0644 ${sys}etc/init/tgzx-boot.rc
sudo chcon u:object_r:system_file:s0 ${sys}etc/init/tgzx-boot.rc

# ── 6. SELinux: file label and policy ───────────────────────────────────────
# chcon labels the file in this image. The same label also has to be in
# plat_file_contexts, or a relabel on the phone (restorecon) would reset it.
sudo chmod 666 ${sys}etc/selinux/plat_file_contexts
echo "
/system/bin/tgzx-boot\.sh u:object_r:update_engine_exec:s0
" | sudo tee -a ${sys}etc/selinux/plat_file_contexts > /dev/null
sudo chmod 644 ${sys}etc/selinux/plat_file_contexts
sudo chcon u:object_r:file_contexts_file:s0 ${sys}etc/selinux/plat_file_contexts

# Policy rules in CIL, appended to the platform policy. They let the boot
# script run toybox commands and change the SELinux mode. A build checks the
# whole policy with secilc when it is installed; errors stop the build and
# the log is in work/logs/selinux/.
sudo chmod 666 ${sys}etc/selinux/plat_sepolicy.cil
echo "
; tgzx-boot.sh (common/global/system.sh)
(allow update_engine toolbox_exec (file (getattr execute execute_no_trans read open map)))
(allow update_engine selinuxfs (file (read write open getattr)))
(allow update_engine self (capability (sys_admin)))
(allow update_engine kernel (security (setenforce)))
" | sudo tee -a ${sys}etc/selinux/plat_sepolicy.cil > /dev/null
sudo chmod 644 ${sys}etc/selinux/plat_sepolicy.cil
sudo chcon u:object_r:sepolicy_file:s0 ${sys}etc/selinux/plat_sepolicy.cil
