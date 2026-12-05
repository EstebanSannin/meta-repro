FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

# BaseTools: the PCD sizes in AutoGen.c depended on the AutoGen work order (IScsiDxe)
SRC_URI += "file://0001-BaseTools-AutoGen-don-t-change-shared-library-PCDs.patch"
