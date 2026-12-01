# MumeTracy: Tracy zones from GDScript (src/shared/core/prof.gd), a profiling build only. tools/build_tracy.sh clones Tracy
# (TRACY_DIR, the tag in that script) and builds this into native/tracy/bin/libmume_tracy.so; the normal native build
# (tools/build_native.sh) does not touch it, and nothing loads it unless INDEMMA_TRACY=1.
cmake_minimum_required(VERSION 3.17)
project(mume_tracy LANGUAGES CXX)

set(GODOT_CPP_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../godot-cpp" CACHE PATH "godot-cpp checkout (10.0.0-stable)")
set(TRACY_DIR "${CMAKE_CURRENT_SOURCE_DIR}/tracy-src" CACHE PATH "Tracy source checkout (its public/ folder)")
set(GODOTCPP_API_VERSION "4.7" CACHE STRING "" FORCE)
set(GODOTCPP_TARGET "template_release" CACHE STRING "" FORCE)
set(GODOTCPP_BUILD_PROFILE "${CMAKE_CURRENT_SOURCE_DIR}/build_profile.json" CACHE FILEPATH "" FORCE)
add_subdirectory("${GODOT_CPP_DIR}" godot-cpp)

add_library(mume_tracy SHARED src/register_types.cpp src/mume_tracy.cpp "${TRACY_DIR}/public/TracyClient.cpp")
target_include_directories(mume_tracy PRIVATE "${TRACY_DIR}/public")
# Not TRACY_ON_DEMAND: the client keeps every event from the library's load until a viewer or tracy-capture takes them, so
# the map load's first zones are there even when the capture connects a moment later (on demand dropped them, 2026-11-27).
# A run with INDEMMA_TRACY=1 and nobody connecting therefore grows in memory: connect, or run without it. The port is
# Tracy's 8086 unless TRACY_PORT says otherwise.
target_compile_definitions(mume_tracy PRIVATE TRACY_ENABLE)
target_link_libraries(mume_tracy PRIVATE godot-cpp pthread dl)
target_compile_options(mume_tracy PRIVATE -O2 -g)
get_target_property(GODOTCPP_SUFFIX godot-cpp GODOTCPP_SUFFIX)
set_target_properties(mume_tracy PROPERTIES
    CXX_STANDARD 17
    CXX_EXTENSIONS OFF
    CXX_VISIBILITY_PRESET hidden
    POSITION_INDEPENDENT_CODE ON
    PREFIX "lib"
    OUTPUT_NAME "mume_tracy"
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/bin"
)
