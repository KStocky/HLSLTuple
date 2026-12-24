#include <Framework/AssertionsV1/ShaderTestFixture.h>

#include <catch2/catch_test_macros.hpp>

#include <filesystem>

TEST_CASE("TupleTest")
{
    stf::AssertionsV1::ShaderTestFixture fixture(
        stf::AssertionsV1::ShaderTestFixture::FixtureDesc
        {
            .Mappings
            {
                { "/Tests", std::filesystem::current_path() / "Shader" }
            }
        }
    );

    REQUIRE(fixture.RunTest(
        stf::AssertionsV1::ShaderTestFixture::RuntimeTestDesc
        {
            .CompilationEnv
            {
                .Source = std::filesystem::path("/Tests/TupleTest.hlsl"),
                .CompilationFlags{ L"-Wno-hlsl-fold-expressions" }
            },
            .TestName = "TupleTest",
            .ThreadGroupCount{ 1, 1, 1 }
        }
    ));
}
