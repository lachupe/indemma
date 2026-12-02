# The MMapper core inside the game (ADRs 0170 and 0188): MumeCoreGodot, a GDExtension Node over indemma-libs' static
# library `mumecore` (MMapper's core: Qt Core and zlib only, no I/O, no event loop, no threads; mumecore/CORE-BACKEND.md
# there). Built by tools/build_native.sh --only=mumecore_godot (Release, -j4); the library lands in
# native/bin/libmumecore_godot.so.
#
# INDEMMA_LIBS_DIR is the indemma-libs checkout (github.com/lachupe/indemma-libs); tools/build_native.sh passes it from the
# environment (default: indemma-libs beside the main checkout; tools/native_libs.py libs-dir). Qt 6 Core's development
# files must be found (CMAKE_PREFIX_PATH where they are not the system's).
cmake_minimum_required(VERSION 3.19)
project(mumecore_godot LANGUAGES C CXX)

set(GODOT_CPP_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../godot-cpp" CACHE PATH "godot-cpp checkout (10.0.0-stable)")
set(INDEMMA_LIBS_DIR "" CACHE PATH "indemma-libs checkout (mumetext, mumesync, mumeproto, mumecore)")
if(NOT EXISTS "${INDEMMA_LIBS_DIR}/mumecore/src/core/MumeCore.h")
    message(FATAL_ERROR "INDEMMA_LIBS_DIR (${INDEMMA_LIBS_DIR}) has no mumecore/src/core/MumeCore.h")
endif()
# MMapper's Debug adds ASan/UBSan and _GLIBCXX_DEBUG, a different std ABI: its part is always Release.
if(NOT CMAKE_BUILD_TYPE OR CMAKE_BUILD_TYPE STREQUAL "Debug")
    set(CMAKE_BUILD_TYPE "Release" CACHE STRING "" FORCE)
endif()
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

set(GODOTCPP_API_VERSION "4.7" CACHE STRING "" FORCE)
set(GODOTCPP_TARGET "template_release" CACHE STRING "" FORCE)
set(GODOTCPP_BUILD_PROFILE "${CMAKE_CURRENT_SOURCE_DIR}/build_profile.json" CACHE FILEPATH "" FORCE)
add_subdirectory("${GODOT_CPP_DIR}" godot-cpp)

set(WITH_STANDALONE OFF CACHE BOOL "" FORCE)
set(INDEMMA_LIBS_TESTS OFF CACHE BOOL "" FORCE)
add_subdirectory("${INDEMMA_LIBS_DIR}" indemma-libs EXCLUDE_FROM_ALL)

add_library(mumecore_godot SHARED src/register_types.cpp src/mumecore_godot_node.cpp src/tt_language.cpp
    src/icmp_probe.cpp src/icmp_echo.cpp)
# IcmpProbe (FEAT.466): its own thread; Windows' ICMP echo is iphlpapi's, its address lookup ws2_32's.
find_package(Threads REQUIRED)
target_link_libraries(mumecore_godot PRIVATE Threads::Threads)
if(WIN32)
    target_link_libraries(mumecore_godot PRIVATE iphlpapi ws2_32)
endif()
# mumeproto: the client language's reader (TtScript, TtKeys; ADR 0214), TtLanguage's.
target_link_libraries(mumecore_godot PRIVATE godot-cpp mumecore mumeproto)
target_compile_options(mumecore_godot PRIVATE -O2)
set_target_properties(mumecore_godot PROPERTIES
    CXX_STANDARD 20
    CXX_EXTENSIONS OFF
    CXX_VISIBILITY_PRESET hidden
    POSITION_INDEPENDENT_CODE ON
    PREFIX "lib"
    OUTPUT_NAME "mumecore_godot"
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/../bin"
    # Qt6Core is looked up beside the library first (an export bundles it there), then where the system has it.
    BUILD_RPATH "$ORIGIN"
    INSTALL_RPATH "$ORIGIN"
)
# Keep the static library's symbols (the parsers, Qt's inline code) out of the extension's export table.
target_link_options(mumecore_godot PRIVATE -Wl,--exclude-libs,ALL)
