# The Gag matcher in C++ (FEAT.34, docs/adr/0001-gags-in-a-client-engine.md): NativeGagIndex, a GDExtension; GDScript's
# GagIndex (src/runtime/session/gags/gag_index.gd) is its reference. Built by tools/build_native.sh (Release, -j4); the library
# lands in native/bin/.
cmake_minimum_required(VERSION 3.17)
project(gag_index LANGUAGES CXX)

set(GODOT_CPP_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../godot-cpp" CACHE PATH "godot-cpp checkout (10.0.0-stable)")
set(GODOTCPP_API_VERSION "4.7" CACHE STRING "" FORCE)
set(GODOTCPP_TARGET "template_release" CACHE STRING "" FORCE)
set(GODOTCPP_BUILD_PROFILE "${CMAKE_CURRENT_SOURCE_DIR}/build_profile.json" CACHE FILEPATH "" FORCE)
add_subdirectory("${GODOT_CPP_DIR}" godot-cpp)

add_library(gag_index SHARED src/register_types.cpp src/gag_index.cpp)
target_link_libraries(gag_index PRIVATE godot-cpp)
target_compile_options(gag_index PRIVATE -O2)
get_target_property(GODOTCPP_SUFFIX godot-cpp GODOTCPP_SUFFIX)
set_target_properties(gag_index PROPERTIES
    CXX_STANDARD 17
    CXX_EXTENSIONS OFF
    CXX_VISIBILITY_PRESET hidden
    POSITION_INDEPENDENT_CODE ON
    PREFIX "lib"
    OUTPUT_NAME "gag_index"
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/../bin"
)
if(APPLE)
    # Mach-O: the entry symbol alone is exported (FEAT.426), so no godot-cpp symbol meets Godot's own.
    target_link_options(gag_index PRIVATE "LINKER:-exported_symbol,_gag_index_init")
endif()
