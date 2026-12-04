FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

# Fixed serial and validity in the x509 certificates of signed firmware when SOURCE_DATE_EPOCH is set
SRC_URI += "file://0001-scripts-reproducible-x509-certificates.patch"
