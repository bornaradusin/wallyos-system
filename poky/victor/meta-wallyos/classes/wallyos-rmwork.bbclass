# WallyOS: recipes using qprebuilt with a source dir get a do_prebuilt task that copies ${D} after the
# build. rm_work deletes ${D} and that task's stamp, so the next build reruns do_prebuilt and fails.
# Keep the work dirs of those recipes.
python __anonymous () {
    import os
    if bb.data.inherits_class('qprebuilt', d):
        srcdir = d.getVar('SRC_DIR')
        if srcdir and os.path.isdir(srcdir):
            d.appendVar('RM_WORK_EXCLUDE', ' ' + d.getVar('PN'))
}
