# WallyOS: release images (oskr/prod, or WALLY_SLIM=1) build the kernel without debug info and ftrace.
FILESEXTRAPATHS:prepend := "${THISDIR}/files:"
SRC_URI:append = "${@' file://wallyos-release.cfg' if d.getVar('WALLY_SLIM_BUILD') == '1' else ''}"
