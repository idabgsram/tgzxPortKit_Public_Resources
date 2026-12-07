#!/bin/bash
#
# common/patches/example_jar_patch/patch.sh
#
# Example of a shared patch script: change the Java code of a jar in the ROM.
#
#   patch.sh <projectDir> <jar path inside projectDir> <tools dir>
#
# Example call (from a system script):
#   $resources/common/patches/example_jar_patch/patch.sh $projectDir system/framework/services.jar $toolsDirectory
#
# Steps:
#   1. copy the jar to a work folder
#   2. decompile it to smali with APKEditor
#   3. change the smali with sed
#   4. build it again with APKEditor
#   5. put the new classes*.dex into a copy of the ORIGINAL jar (so its
#      other files stay as they are), zipalign it, and write it back
#   6. remove the precompiled code (odex/vdex/art) that no longer matches
#
# The change made here is made up: it makes the method
#   com.android.server.example.ExampleService.isFeatureAllowed()Z
# always return true. Replace the class, method and sed lines with yours.
# Tip: decompile the jar once by hand and read the smali before you write the
# sed lines, and make the script fail when the pattern is not found (step 3),
# so a new ROM version can not silently skip the patch.
#

projectDir=$1
jarPath=$2
toolsDir=$3

workDir=$projectDir/../example_jar_patch
javaOpts="-Xmx4096M -Dfile.encoding=utf-8"
apkeditor=$toolsDir/apkeditor/APKEditor.jar

echo "example_jar_patch: patching $jarPath"

# 1. Work folder next to the partition tree (not inside the image).
sudo rm -rf $workDir
mkdir -p $workDir
sudo cp "$projectDir/$jarPath" $workDir/source.jar

# 2. Decompile: smali files go to $workDir/decompiled/smali/<dex name>/...
java $javaOpts -jar $apkeditor d -i $workDir/source.jar -o $workDir/decompiled > /dev/null

# 3. Edit the smali. The class can be in any classesN.dex, so look in each.
#    The sed range /^\.method .../,/^\.end method/ limits the change to one
#    method; the `c` command replaces that whole range with a new body.
patched=false
for dex in $workDir/decompiled/smali/*; do
    F=$dex/com/android/server/example/ExampleService.smali
    if [ -f $F ]; then
        sed -i '/^\.method public isFeatureAllowed()Z$/,/^\.end method$/c\
.method public isFeatureAllowed()Z\
    .locals 1\
\
    const/4 v0, 0x1\
\
    return v0\
.end method' $F
        grep -q "const/4 v0, 0x1" $F && patched=true
    fi
done
if [[ $patched != true ]]; then
    echo "example_jar_patch: ExampleService.isFeatureAllowed() not found in $jarPath"
    exit 1
fi

# 4. Build the jar again.
java $javaOpts -jar $apkeditor b -i $workDir/decompiled -o $workDir/patched.jar > /dev/null

# 5. Take only the dex files from the new jar and put them into the original
#    one (zip -0: stored, as Android expects for dex in framework jars), then
#    align it. rsync --inplace writes the content into the existing file and
#    keeps its owner, mode and SELinux label.
mkdir -p $workDir/dex
unzip -q $workDir/patched.jar "classes*.dex" -d $workDir/dex
zip -qj0 $workDir/source.jar $workDir/dex/classes*.dex
zipalign -p -f 4 $workDir/source.jar $workDir/aligned.jar > /dev/null
sudo rsync --inplace --no-owner --no-group --no-perms $workDir/aligned.jar "$projectDir/$jarPath"

# 6. The precompiled code of this jar is out of date now: remove it, and
#    Android compiles the jar again at boot. For services.jar it is in
#    system/framework/oat/<arch>/services.{odex,vdex,art}.
name=$(basename $jarPath .jar)
for arch in arm arm64; do
    sudo rm -f $projectDir/system/framework/oat/$arch/$name.odex
    sudo rm -f $projectDir/system/framework/oat/$arch/$name.vdex
    sudo rm -f $projectDir/system/framework/oat/$arch/$name.art
done

sudo rm -rf $workDir
echo "example_jar_patch: done"
