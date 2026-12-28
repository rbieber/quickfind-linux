cmake_minimum_required(VERSION 3.20)
project(QuickFind VERSION 8.1.0 LANGUAGES C)

if(NOT CMAKE_SYSTEM_NAME STREQUAL "Linux")
   message(FATAL_ERROR "This CMake build targets Linux; see Makefile.dos for DOS")
endif()

option(QF_ENABLE_SANITIZERS "Enable address and undefined behavior sanitizers" OFF)
find_program(QF_MAKEPKG makepkg)
set(QF_PACKAGE_DEFAULT OFF)
if(QF_MAKEPKG)
   set(QF_PACKAGE_DEFAULT ON)
endif()
option(QF_BUILD_PACKAGE "Build an Omarchy/Arch install package with the executable" ${QF_PACKAGE_DEFAULT})

configure_file(cmake/QFVERSION.H.in QFVERSION.H @ONLY)
configure_file(DOC/qf.1.in qf.1 @ONLY)

add_executable(qf QFLINUX.C QFUTIL.C QFARCH.C QFLEGACY.C QFTAR.C)
target_include_directories(qf PRIVATE "${CMAKE_CURRENT_BINARY_DIR}")
# Preserve the historical uppercase filenames while compiling them as C.
set_source_files_properties(QFLINUX.C QFUTIL.C QFARCH.C QFLEGACY.C QFTAR.C
                           PROPERTIES LANGUAGE C)
set_target_properties(qf PROPERTIES C_STANDARD 99 C_STANDARD_REQUIRED YES C_EXTENSIONS NO)
target_compile_definitions(qf PRIVATE _POSIX_C_SOURCE=200809L _XOPEN_SOURCE=700 _FILE_OFFSET_BITS=64)

if(CMAKE_C_COMPILER_ID MATCHES "GNU|Clang")
   target_compile_options(qf PRIVATE -Wall -Wextra -Wpedantic -Wconversion -Wshadow)
   if(QF_ENABLE_SANITIZERS)
      target_compile_options(qf PRIVATE -fsanitize=address,undefined -fno-omit-frame-pointer)
      target_link_options(qf PRIVATE -fsanitize=address,undefined)
   endif()
elseif(QF_ENABLE_SANITIZERS)
   message(FATAL_ERROR "Sanitizer checks require GCC or Clang")
endif()

include(CTest)
if(BUILD_TESTING)
   find_package(Python3 3.9 REQUIRED COMPONENTS Interpreter)
   add_test(NAME quickfind-regression
            COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/tests/test_quickfind.py"
                    "$<TARGET_FILE:qf>")
   set_tests_properties(quickfind-regression PROPERTIES TIMEOUT 120)
endif()

include(GNUInstallDirs)
install(TARGETS qf RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}")
install(FILES LICENSE DESTINATION "${CMAKE_INSTALL_DOCDIR}")
install(FILES "${CMAKE_CURRENT_BINARY_DIR}/qf.1" DESTINATION "${CMAKE_INSTALL_MANDIR}/man1")

if(QF_BUILD_PACKAGE)
   if(NOT QF_MAKEPKG)
      message(FATAL_ERROR "Omarchy packages require makepkg; use -DQF_BUILD_PACKAGE=OFF on other distributions")
   endif()
   if(QF_ENABLE_SANITIZERS)
      message(FATAL_ERROR "Use -DQF_BUILD_PACKAGE=OFF for sanitizer builds; packages must use the release runtime")
   endif()
   set(QF_PACKAGE_ARCH "${CMAKE_SYSTEM_PROCESSOR}")
   set(QF_PACKAGE_NAME "quickfind-linux-${PROJECT_VERSION}-1-${QF_PACKAGE_ARCH}.pkg.tar.zst")
   set(QF_PACKAGE_DIR "${CMAKE_CURRENT_BINARY_DIR}/packages")
   configure_file(packaging/PKGBUILD.in packaging/PKGBUILD @ONLY)
   configure_file(packaging/README.md.in packages/quickfind-linux-README.md @ONLY)
   configure_file(packaging/release-omarchy.sh.in release-omarchy.sh @ONLY)
   add_custom_command(OUTPUT "${QF_PACKAGE_DIR}/${QF_PACKAGE_NAME}"
      BYPRODUCTS "${QF_PACKAGE_DIR}/${QF_PACKAGE_NAME}.sha256"
      COMMAND "${CMAKE_COMMAND}"
         "-DQF_BINARY=$<TARGET_FILE:qf>"
         "-DQF_BUILD_DIR=${CMAKE_CURRENT_BINARY_DIR}"
         "-DQF_SOURCE_DIR=${CMAKE_CURRENT_SOURCE_DIR}"
         "-DQF_MAKEPKG=${QF_MAKEPKG}"
         "-DQF_PACKAGE_NAME=${QF_PACKAGE_NAME}"
         -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/BuildPackage.cmake"
      DEPENDS qf "${CMAKE_CURRENT_BINARY_DIR}/qf.1"
         "${CMAKE_CURRENT_BINARY_DIR}/packaging/PKGBUILD"
         "${CMAKE_CURRENT_SOURCE_DIR}/LICENSE"
         "${CMAKE_CURRENT_SOURCE_DIR}/cmake/BuildPackage.cmake"
      COMMENT "Building ${QF_PACKAGE_NAME}" VERBATIM)
   add_custom_target(omarchy-package ALL DEPENDS "${QF_PACKAGE_DIR}/${QF_PACKAGE_NAME}")
endif()
