file(MAKE_DIRECTORY "${QF_BUILD_DIR}/packaging" "${QF_BUILD_DIR}/packages")
configure_file("${QF_BINARY}" "${QF_BUILD_DIR}/packaging/qf" COPYONLY)
configure_file("${QF_BUILD_DIR}/qf.1" "${QF_BUILD_DIR}/packaging/qf.1" COPYONLY)
configure_file("${QF_SOURCE_DIR}/LICENSE" "${QF_BUILD_DIR}/packaging/LICENSE" COPYONLY)
execute_process(
   COMMAND "${CMAKE_COMMAND}" -E env
      "PKGDEST=${QF_BUILD_DIR}/packages" "PKGEXT=.pkg.tar.zst"
      "BUILDDIR=${QF_BUILD_DIR}/packaging" "PACKAGER=Spock <spock@git.elmo.lan>"
      "${QF_MAKEPKG}" --force --noconfirm --nosign
   WORKING_DIRECTORY "${QF_BUILD_DIR}/packaging"
   RESULT_VARIABLE QF_PACKAGE_RESULT)
if(NOT QF_PACKAGE_RESULT EQUAL 0)
   message(FATAL_ERROR "makepkg failed (${QF_PACKAGE_RESULT})")
endif()
file(SHA256 "${QF_BUILD_DIR}/packages/${QF_PACKAGE_NAME}" QF_PACKAGE_SHA256)
file(WRITE "${QF_BUILD_DIR}/packages/${QF_PACKAGE_NAME}.sha256"
   "${QF_PACKAGE_SHA256}  ${QF_PACKAGE_NAME}\n")
