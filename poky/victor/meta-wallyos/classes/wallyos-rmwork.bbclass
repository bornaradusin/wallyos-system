# WallyOS: qprebuilt recipes put their files into ${D} in their own tasks (do_prebuilt_install,
# do_prebuilt). rm_work deletes ${D} but keeps those stamps, so when a dependency changes (e.g. the
# kernel), do_package reruns on an empty ${D} and the package comes out empty, or do_prebuilt fails.
# Keep the work dirs of all qprebuilt recipes.
python __anonymous () {
    if bb.data.inherits_class("qprebuilt", d):
        d.appendVar("RM_WORK_EXCLUDE", " " + d.getVar("PN"))
}
