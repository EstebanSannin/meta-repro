FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

# sign_encrypt.py --deterministic-salt: reproducible RSASSA-PSS TA signatures (enabled in
# conf/repro-release.conf through TA_SUBKEY_ARGS)
SRC_URI += "file://0001-scripts-sign_encrypt.py-add-deterministic-salt.patch"
