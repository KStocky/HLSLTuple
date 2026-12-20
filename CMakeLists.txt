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

set(BENCHMARK_ENABLE_TESTING OFF CACHE BOOL "" FORCE)
set(BENCHMARK_ENABLE_INSTALL OFF CACHE BOOL "" FORCE)
set(BENCHMARK_ENABLE_WERROR OFF CACHE BOOL "" FORCE)
FetchContent_Declare(
    google_benchmark
    GIT_REPOSITORY https://github.com/google/benchmark.git
    GIT_TAG v1.9.4
    GIT_SHALLOW TRUE
)
FetchContent_MakeAvailable(google_benchmark)

list(APPEND CMAKE_MODULE_PATH "${stf_SOURCE_DIR}/cmake")
include(AssetDependencyManagement)
include(STF)

set(TUPLE_IMPLEMENTATION_HEADERS
    shader/TupleV1.hlsli
    shader/TupleV2.hlsli
    shader/TupleV3.hlsli
    shader/TupleV4.hlsli
    shader/TupleV5.hlsli
    shader/TupleV6.hlsli
    shader/TupleV7.hlsli
)

add_executable(HLSLTupleTests
    test/TupleTest.cpp
    test/TupleBenchmarkTest.cpp
    test/ReturnValuesTest.cpp
    benchmark/TupleBenchmarkWorkload.cpp
    benchmark/TupleBenchmarkWorkload.h
    shader/TupleTest.hlsl
    shader/ReturnValues.hlsl
    ${TUPLE_IMPLEMENTATION_HEADERS}
)

# STF compiles shaders at runtime rather than through Visual Studio.
set_source_files_properties(
    shader/TupleTest.hlsl
    shader/ReturnValues.hlsl
    shader/TupleBenchmark.hlsl
    ${TUPLE_IMPLEMENTATION_HEADERS}
    PROPERTIES HEADER_FILE_ONLY TRUE
)
set_target_properties(HLSLTupleTests PROPERTIES
    VS_DEBUGGER_WORKING_DIRECTORY "$<TARGET_FILE_DIR:HLSLTupleTests>"
)
set_property(DIRECTORY PROPERTY VS_STARTUP_PROJECT HLSLTupleTests)

asset_dependency_init(HLSLTupleTests)
target_add_asset_directory(HLSLTupleTests "${CMAKE_CURRENT_SOURCE_DIR}/shader" "/Shader")
add_stf_with_catch2(HLSLTupleTests)

add_executable(HLSLTupleBenchmarks EXCLUDE_FROM_ALL
    benchmark/TupleBenchmark.cpp
    benchmark/TupleBenchmarkWorkload.cpp
    benchmark/TupleBenchmarkWorkload.h
    shader/TupleBenchmark.hlsl
    ${TUPLE_IMPLEMENTATION_HEADERS}
)
target_link_libraries(HLSLTupleBenchmarks PRIVATE benchmark::benchmark_main ShaderTestFramework)
set_target_properties(HLSLTupleBenchmarks PROPERTIES
    VS_DEBUGGER_WORKING_DIRECTORY "$<TARGET_FILE_DIR:HLSLTupleBenchmarks>"
)

asset_dependency_init(HLSLTupleBenchmarks)
target_add_asset_directory(HLSLTupleBenchmarks "${CMAKE_CURRENT_SOURCE_DIR}/shader" "/Shader")
copy_all_dependent_assets(HLSLTupleBenchmarks)
