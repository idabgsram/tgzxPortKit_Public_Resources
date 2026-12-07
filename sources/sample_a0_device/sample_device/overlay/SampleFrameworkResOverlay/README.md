# SampleFrameworkResOverlay

Place for a runtime resource overlay (RRO) apk built for this source + device
pair: `SampleFrameworkResOverlay.apk`. `vendor.sample_device.sh` copies it to
`/vendor/overlay/SampleFrameworkResOverlay/` when it is here.

An RRO changes framework resources (for example values in
`frameworks/base/core/res/res/values/config.xml`: the screen cutout, the
minimum screen brightness, the headset jack) without changing
`framework-res.apk`. A minimal one is an `AndroidManifest.xml` with

```xml
<overlay android:targetPackage="android" android:isStatic="true" android:priority="1" />
```

and a `res/values/config.xml` with the values to change. Build and sign it on
your PC with `aapt2` and `apksigner` (from the Android SDK build tools), then
place the apk here. Keep the sources next to it so you can build it again.
