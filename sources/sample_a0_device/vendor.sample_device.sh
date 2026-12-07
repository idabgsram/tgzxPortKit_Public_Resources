#!/bin/bash
#
# sources/sample_a0_device/vendor.sample_device.sh
#
# Per-device vendor script: runs only when this ROM is built for
# sample_device. For vendor (a DEVICE_USE_IMAGE partition) it runs near the
# end of the build, after base_devices/sdk0/sample_device/vendor.sh.
#
# This is where a port does its heaviest work: the source ROM's system side
# often needs HAL services (hardware services) the phone's vendor does not
# have, or has in another version. A real One UI port, for example, replaces
# the phone's vibrator, NFC and health services with the source ROM's own,
# adds their SELinux rules, and installs shared modules from common/hals.
#
# The names below (vendor.sample.hardware.light, ...) are made up. Every
# block that needs files checks that they exist first, so the sample runs as
# it is; in your recipe, drop the checks for files that must be there, so a
# missing file stops the build instead of making a broken ROM.
#

# ── Arguments ───────────────────────────────────────────────────────────────
projectDir=$1        # the vendor partition being built (the phone's vendor)
sourceDir=$2         # the SOURCE ROM's vendor partition, untouched
deviceSourceDir=$3   # this recipe folder: sources/sample_a0_device
buildType=$4
toolsDirectory=$5
deviceDir=$6         # the device recipe folder
featureConfig=$7

resources=$deviceSourceDir/../..
pairDir=$deviceSourceDir/sample_device

# Two small helpers so each copy is one line. A function works like in bash.
#   copyConfig <from> <to>   config file: root:root 0644, vendor_configs_file
#   copyLib    <from> <to>   library:     root:root 0644, vendor_file
copyConfig() {
    sudo cp $1 $2
    sudo chown 0:0 $2
    sudo chmod 0644 $2
    sudo chcon u:object_r:vendor_configs_file:s0 $2
}
copyLib() {
    sudo cp $1 $2
    sudo chown 0:0 $2
    sudo chmod 0644 $2
    sudo chcon u:object_r:vendor_file:s0 $2
}

# ── 1. Replace a HAL service with the source ROM's one ──────────────────────
# A HAL service has up to four parts: the binary (bin/hw), its libraries
# (lib64), an init .rc that starts it (etc/init) and a VINTF manifest entry
# that declares it (etc/vintf). Remove the phone's old service first, so two
# services do not fight over the same hardware.
svc=vendor.sample.hardware.light-service
if [ -f $sourceDir/bin/hw/$svc ]; then
    # Remove the phone's old service and its .rc and manifest fragment.
    sudo rm -f $projectDir/bin/hw/android.hardware.light-service.sample
    sudo rm -f $projectDir/etc/init/android.hardware.light-service.sample.rc
    sudo rm -f $projectDir/etc/vintf/manifest/android.hardware.light-service.sample.xml

    # Binary: root:shell (0:2000), 0755, and the "exec" label of its domain.
    # The label decides which SELinux domain the service runs in.
    sudo cp $sourceDir/bin/hw/$svc $projectDir/bin/hw/$svc
    sudo chown 0:2000 $projectDir/bin/hw/$svc
    sudo chmod 0755 $projectDir/bin/hw/$svc
    sudo chcon u:object_r:hal_light_default_exec:s0 $projectDir/bin/hw/$svc

    # Libraries it links to that the phone's vendor does not have.
    for lib in vendor.sample.hardware.light-V2-ndk.so; do
        copyLib $sourceDir/lib64/$lib $projectDir/lib64/$lib
    done

    # Its init .rc and its VINTF manifest fragment (etc/vintf/manifest/*.xml
    # are merged with etc/vintf/manifest.xml on the phone).
    copyConfig $sourceDir/etc/init/vendor.sample.hardware.light-service.rc \
        $projectDir/etc/init/vendor.sample.hardware.light-service.rc
    copyConfig $sourceDir/etc/vintf/manifest/vendor.sample.hardware.light-service.xml \
        $projectDir/etc/vintf/manifest/vendor.sample.hardware.light-service.xml

    # The file label must also be in vendor_file_contexts (see block 4).
fi

# ── 2. Remove a HAL block from the main VINTF manifest ──────────────────────
# Some vendors declare their HALs in etc/vintf/manifest.xml itself instead
# of in fragments. This sed deletes one <hal> ... </hal> block: it finds a
# <hal format="hidl"> line, looks at the next line (N), and when that line
# is <name>android.hardware.sample</name> it reads on to </hal> (:a ... ba)
# and deletes the whole block (d). It needs <name> right after <hal ...>,
# which is how stock manifests are written.
if [ -f $projectDir/etc/vintf/manifest.xml ]; then
    sudo sed -i '/<hal format="hidl">/{N;/<name>android\.hardware\.sample<\/name>/{:a;N;/<\/hal>/!ba;d}}' \
        $projectDir/etc/vintf/manifest.xml
fi

# ── 3. Add a new init .rc ───────────────────────────────────────────────────
# Write an .rc file from the script. `tee` without -a creates or replaces
# the file. Here: set a vendor prop once /data is mounted.
echo "
on post-fs-data
    setprop vendor.sample.data_ready 1
" | sudo tee $projectDir/etc/init/sample_pair.rc > /dev/null
sudo chown 0:0 $projectDir/etc/init/sample_pair.rc
sudo chmod 0644 $projectDir/etc/init/sample_pair.rc
sudo chcon u:object_r:vendor_configs_file:s0 $projectDir/etc/init/sample_pair.rc

# ── 4. SELinux: file, service and property contexts, and policy ─────────────
# The vendor policy is in etc/selinux/. Append to it:
#   vendor_file_contexts      label of each new file (by path, a regex)
#   vendor_service_contexts   label of each new AIDL service name
#   vendor_property_contexts  label of each new property prefix
#   vendor_sepolicy.cil       allow rules, in CIL
# Long policy is easier to keep in a file of this recipe: here
# sources/sample_a0_device/sample_device/vendor/etc/selinux/sample_pair.cil.
selDir=$pairDir/vendor/etc/selinux
sudo chmod 666 $projectDir/etc/selinux/vendor_file_contexts \
    $projectDir/etc/selinux/vendor_service_contexts \
    $projectDir/etc/selinux/vendor_property_contexts \
    $projectDir/etc/selinux/vendor_sepolicy.cil
echo "
/(vendor|system/vendor)/bin/hw/vendor\.sample\.hardware\.light-service u:object_r:hal_light_default_exec:s0
" | sudo tee -a $projectDir/etc/selinux/vendor_file_contexts > /dev/null
echo "
vendor.sample.hardware.light.ILight/default u:object_r:hal_light_service:s0
" | sudo tee -a $projectDir/etc/selinux/vendor_service_contexts > /dev/null
echo "
vendor.sample. u:object_r:vendor_default_prop:s0
" | sudo tee -a $projectDir/etc/selinux/vendor_property_contexts > /dev/null
cat $selDir/sample_pair.cil | sudo tee -a $projectDir/etc/selinux/vendor_sepolicy.cil > /dev/null
for f in vendor_file_contexts vendor_service_contexts vendor_property_contexts vendor_sepolicy.cil; do
    sudo chmod 644 $projectDir/etc/selinux/$f
    sudo chcon u:object_r:vendor_configs_file:s0 $projectDir/etc/selinux/$f
done

# ── 5. Install a shared module from common/hals ─────────────────────────────
# Things more than one port needs are kept once, in common/hals/<module>/,
# with an install.sh that copies them in. Call it with the vendor folder and
# the module folder (and any argument the module wants).
# See common/hals/example_module/README.md.
$resources/common/hals/example_module/install.sh $projectDir $resources/common/hals/example_module || exit 1

# ── 6. Shim library (OPTIONAL) ──────────────────────────────────────────────
# A binary from a newer ROM can need functions the phone's older libraries do
# not have; it then fails to start with "cannot locate symbol". A shim is a
# small library that provides them.
# CHECK FIRST, on your PC: list what the binary needs and what the phone's
# libraries give, for example
#   readelf --dyn-syms -W <binary> | grep UND
#   readelf --dyn-syms -W <phone library> | grep <symbol>
# Only write a shim for symbols that are really missing. Then add it to the
# binary's NEEDED list once, on your PC (patchelf --add-needed libsample_shim.so
# <binary>), keep that patched binary in your recipe, and copy both here.
# Another way, without patching the binary: start the service with
# "setenv LD_PRELOAD /vendor/lib64/libsample_shim.so" in its .rc file.
if [ -f $pairDir/vendor/lib64/libsample_shim.so ]; then
    copyLib $pairDir/vendor/lib64/libsample_shim.so $projectDir/lib64/libsample_shim.so
fi

# ── 7. Runtime resource overlay (RRO) (OPTIONAL) ────────────────────────────
# An RRO apk changes framework settings (config.xml values like the screen
# cutout, the minimum brightness, ...) without patching framework-res. Build
# it on your PC (aapt2 + apksigner), keep the apk in this recipe, and place
# it in vendor/overlay/<Name>/<Name>.apk with the vendor_overlay_file label.
rro=SampleFrameworkResOverlay
if [ -f $pairDir/overlay/$rro/$rro.apk ]; then
    sudo mkdir -p $projectDir/overlay/$rro
    sudo cp $pairDir/overlay/$rro/$rro.apk $projectDir/overlay/$rro/$rro.apk
    sudo chown -R 0:0 $projectDir/overlay/$rro
    sudo chmod 0755 $projectDir/overlay/$rro
    sudo chmod 0644 $projectDir/overlay/$rro/$rro.apk
    sudo chcon -R u:object_r:vendor_overlay_file:s0 $projectDir/overlay/$rro
fi
