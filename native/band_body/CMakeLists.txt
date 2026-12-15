# The bands' bodies in C++ (the native-bands experiment, 2026-10-09): RoomBands.band_body()'s common path as a
# GDExtension, NativeBands. Built by tools/build_native.sh (Release, -j4); the library lands in native/bin/.
cmake_minimum_required(VERSION 3.17)
project(band_body LANGUAGES CXX)

set(GODOT_CPP_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../godot-cpp" CACHE PATH "godot-cpp checkout (10.0.0-stable)")
set(GODOTCPP_API_VERSION "4.7" CACHE STRING "" FORCE)
set(GODOTCPP_TARGET "template_release" CACHE STRING "" FORCE)
set(GODOTCPP_BUILD_PROFILE "${CMAKE_CURRENT_SOURCE_DIR}/build_profile.json" CACHE FILEPATH "" FORCE)
add_subdirectory("${GODOT_CPP_DIR}" godot-cpp)

add_library(band_body SHARED src/register_types.cpp src/native_bands.cpp src/terrain.cpp src/body.cpp src/tile_arrays.cpp)
target_link_libraries(band_body PRIVATE godot-cpp)
# GDScript's arithmetic, to the bit: no fused multiply-add, no fast math, the plain x86-64 instruction set.
# the parity flags come from tools/native_cache.py (PARITY_FLAGS), passed in by tools/build_native.sh: one definition for every native build
if(NOT MUME_PARITY_FLAGS)
    message(FATAL_ERROR "MUME_PARITY_FLAGS is empty: build with tools/build_native.sh")
endif()
target_compile_options(band_body PRIVATE ${MUME_PARITY_FLAGS})
get_target_property(GODOTCPP_SUFFIX godot-cpp GODOTCPP_SUFFIX)
set_target_properties(band_body PROPERTIES
    CXX_STANDARD 17
    CXX_EXTENSIONS OFF
    CXX_VISIBILITY_PRESET hidden
    POSITION_INDEPENDENT_CODE ON
    PREFIX "lib"
    OUTPUT_NAME "band_body"
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/../bin"
)
if(APPLE)
    # Mach-O: the entry symbol alone is exported (FEAT.426), so no godot-cpp symbol meets Godot's own.
    target_link_options(band_body PRIVATE "LINKER:-exported_symbol,_band_body_init")
endif()
