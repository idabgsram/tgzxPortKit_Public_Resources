# Stock firmware of the phone

Put your phone's stock firmware here, the same way as for a source ROM:

- the file named in `DEVICE_IMAGE_FILE` (`../config`), for example
  `super.img` (a super image, `payload.bin`, firmware zip or tar);
- or the partition images. This device is A/B (`DEVICE_AB_SLOT=true`), so
  name them with the slot: `system_a.img`, `vendor_a.img`,
  `vendor_dlkm_a.img`, `odm_dlkm_a.img`, `product_a.img`,
  `system_ext_a.img`.

Every partition in `DEVICE_MAKE_FILE` is looked up here.

To get the images from your phone, dump the super partition with a custom
recovery, or use the stock firmware package of the exact build your phone
runs. The vendor side must match the phone's boot image and kernel.

These files are large and are kept out of git by the `.gitignore`.
