#!/bin/bash
#
# common/hals/example_module/install.sh
#
#   install.sh <vendor tree> <this module's folder>
#
# Copies the module into the vendor partition being built: a small service
# script, the .rc file that starts it, its file label and its policy.
# Called from a recipe script, for example:
#   $resources/common/hals/example_module/install.sh $projectDir $resources/common/hals/example_module
#
# Paths are taken from the arguments, never from the current folder, so the
# module works from any recipe.
#

projectDir=$1
dir=$2

if [ ! -d $projectDir/etc/init ]; then
    echo "example_module: $projectDir does not look like a vendor tree"
    exit 1
fi

# The service: a shell script that runs on the phone.
sudo cp $dir/vendor/bin/example_module.sh $projectDir/bin/example_module.sh
sudo chown 0:2000 $projectDir/bin/example_module.sh
sudo chmod 0755 $projectDir/bin/example_module.sh
sudo chcon u:object_r:vendor_example_module_exec:s0 $projectDir/bin/example_module.sh

# The .rc file that starts it.
sudo cp $dir/vendor/etc/init/example_module.rc $projectDir/etc/init/example_module.rc
sudo chown 0:0 $projectDir/etc/init/example_module.rc
sudo chmod 0644 $projectDir/etc/init/example_module.rc
sudo chcon u:object_r:vendor_configs_file:s0 $projectDir/etc/init/example_module.rc

# Its SELinux file label and policy, appended to the vendor policy.
sudo chmod 666 $projectDir/etc/selinux/vendor_file_contexts $projectDir/etc/selinux/vendor_sepolicy.cil
cat $dir/sepolicy/file_contexts | sudo tee -a $projectDir/etc/selinux/vendor_file_contexts > /dev/null
cat $dir/sepolicy/example_module.cil | sudo tee -a $projectDir/etc/selinux/vendor_sepolicy.cil > /dev/null
for f in vendor_file_contexts vendor_sepolicy.cil; do
    sudo chmod 644 $projectDir/etc/selinux/$f
    sudo chcon u:object_r:vendor_configs_file:s0 $projectDir/etc/selinux/$f
done

echo "example_module: installed"
