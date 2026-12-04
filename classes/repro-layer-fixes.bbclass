# Reproducibility fixes for functions in other layers (meta-qcom, meta-updater, meta-torizon),
# carried here until they land upstream. Each one edits the function text after parsing and stops
# the build if the expected text is not found, so a layer update can't silently drop a fix.
# Inherit globally (INHERIT); recipes without these functions are not touched.

def repro_fix_func(d, var, old, new, count=1):
    import re
    val = d.getVar(var, False)
    if val is None:
        return
    val2, n = re.subn(old, lambda m: m.expand(new), val)
    if n != count:
        bb.fatal("repro-layer-fixes: %s in %s: expected %d match(es) of %r, found %d. "
                 "Update meta-repro (upstream may have changed or fixed it)."
                 % (var, d.getVar('PN'), count, old, n))
    # the value already has its appends/prepends applied: drop them so they are not added twice
    d.delVarFlag(var, '_append')
    d.delVarFlag(var, '_prepend')
    d.setVar(var, val2)

python () {
    import re
    pn = d.getVar('PN')

    # meta-torizon: ostree-kernel-initramfs wrote the generated overlays.txt into DEPLOY_DIR_IMAGE,
    # outside sstate, so it was missing from builds that took the recipe from the cache.
    # Write it into the package only.
    if pn == 'ostree-kernel-initramfs' and 'meta-torizon' in (d.getVar('BBFILE_COLLECTIONS') or '').split():
        repro_fix_func(d, 'do_install',
            r'(echo "fdt_overlays=\$\(echo \$ostree_overlays\)" > )"\$\{DEPLOY_DIR_IMAGE\}/overlays\.txt"'
            r'(\s*)install -m 0644 \$\{DEPLOY_DIR_IMAGE\}/overlays\.txt \$kerneldir/dtb',
            r'\1"$kerneldir/dtb/overlays.txt"\2chmod 0644 "$kerneldir/dtb/overlays.txt"')

    # meta-updater: mcopy -s follows the build host's readdir order, and the order of the ESP's
    # FAT directory entries with it. Copy in sorted order.
    repro_fix_func(d, 'oe_mkotaespfs',
        re.escape('mcopy -i ${IMGDEPLOYDIR}/${IMAGE_NAME}.$fstype -s ${OTA_BOOT}/boot/* ::/'),
        '(cd ${OTA_BOOT}/boot && find . -mindepth 1 | LC_ALL=C sort | while read -r p; do '
        'p="${p#./}"; '
        'if [ -d "$p" ]; then mmd -i ${IMGDEPLOYDIR}/${IMAGE_NAME}.$fstype "::/$p"; '
        'else mcopy -i ${IMGDEPLOYDIR}/${IMAGE_NAME}.$fstype "$p" "::/$p"; fi; done)')

    # meta-qcom: the DTB copied into the vfat image keeps the time of the copy (mcopy -m).
    repro_fix_func(d, 'do_qcom_dtbbin_deploy',
        re.escape('cp $deployDir/$dtb_base_name.dtb ${DTBBIN_DEPLOYDIR}/$dtb_base_name/combined-dtb.dtb'),
        r'\g<0>; touch -d @${SOURCE_DATE_EPOCH} ${DTBBIN_DEPLOYDIR}/$dtb_base_name/combined-dtb.dtb')

    # meta-qcom: qcomflash.tar.gz stored the build user id of the copied files.
    repro_fix_func(d, 'create_qcomflash_pkg',
        re.escape('${IMAGE_CMD_TAR} --numeric-owner --transform='),
        '${IMAGE_CMD_TAR} --owner=0 --group=0 --numeric-owner --transform=')

    # meta-qcom: qcom-ptool makes random disk and partition GUIDs unless PTOOL_SEED is set.
    if pn == 'qcom-partition-conf':
        d.setVar('PTOOL_SEED', '${SOURCE_DATE_EPOCH}')
        d.setVarFlag('PTOOL_SEED', 'export', '1')
}
