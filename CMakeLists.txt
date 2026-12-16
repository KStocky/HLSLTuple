cmake_minimum_required(VERSION 3.26)

project(HLSLTuple VERSION 0.1.0 LANGUAGES CXX)

enable_testing()

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

include(FetchContent)

FetchContent_Declare(
    stf
    GIT_REPOSITORY https://github.com/KStocky/ShaderTestFramework.git
    GIT_TAG 75e7effb1ab7d280194196a43f3390b63e5423fe
)
FetchContent_MakeAvailable(stf)

list(APPEND CMAKE_MODULE_PATH "${stf_SOURCE_DIR}/cmake")
include(AssetDependencyManagement)
include(STF)

add_executable(HLSLTupleTests
    test/TupleTest.cpp
    shader/TupleTest.hlsl
    shader/TupleV1.hlsli
    shader/TupleV2.hlsli
    shader/TupleV3.hlsli
    shader/TupleV4.hlsli
    shader/TupleV5.hlsli
)

# STF compiles shaders at runtime rather than through Visual Studio.
set_source_files_properties(shader/TupleTest.hlsl PROPERTIES HEADER_FILE_ONLY TRUE)
set_target_properties(HLSLTupleTests PROPERTIES
    VS_DEBUGGER_WORKING_DIRECTORY "$<TARGET_FILE_DIR:HLSLTupleTests>"
)
set_property(DIRECTORY PROPERTY VS_STARTUP_PROJECT HLSLTupleTests)

asset_dependency_init(HLSLTupleTests)
target_add_asset_directory(HLSLTupleTests "${CMAKE_CURRENT_SOURCE_DIR}/shader" "/Shader")
add_stf_with_catch2(HLSLTupleTests)
