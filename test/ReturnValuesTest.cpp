#include <D3D12/Shader/ShaderCompiler.h>

#include <catch2/catch_test_macros.hpp>

#include <cstddef>
#include <filesystem>
#include <string>
#include <vector>

TEST_CASE("Compare optimized DXIL for two-value return styles", "[dxil]")
{
    const auto directory = std::filesystem::current_path();
    const stf::ShaderCompiler compiler({
        {.VirtualPath = "/Tests", .RealPath = directory / "Shader"},
        {.VirtualPath = "/Test", .RealPath = directory / "Shaders"}
    });
    const auto utils = []
    {
        stf::ComPtr<IDxcUtils> result;
        REQUIRE(SUCCEEDED(DxcCreateInstance(CLSID_DxcUtils, IID_PPV_ARGS(result.GetAddressOf()))));
        return result;
    }();
    const auto compile = [&](const int style, const int tupleVersion = 3)
    {
        CAPTURE(style, tupleVersion);
        const stf::ShaderCompilationJobDesc job{
            .Source = std::filesystem::path("/Tests/ReturnValues.hlsl"),
            .Defines = {
                {.Name = "RETURN_STYLE", .Definition = std::to_string(style)},
                {.Name = "TUPLE_VERSION", .Definition = std::to_string(tupleVersion)}
            },
            .AdditionalFlags = {L"-enable-16bit-types", L"-Wno-c++14-extensions"},
            .EntryPoint = "ReturnValues",
            .ShaderModel = D3D_SHADER_MODEL_6_8,
            .ShaderType = stf::EShaderType::Compute,
            .HLSLVersion = stf::EHLSLVersion::v202x,
            .Flags = stf::EShaderCompileFlags::O3
        };
        const auto result = compiler.CompileShader(job);
        if (!result)
        {
            FAIL(result.error());
        }
        REQUIRE(static_cast<bool>(result));
        auto* const shader = result->GetCompiledShader();
        REQUIRE(shader != nullptr);
        const DxcBuffer buffer{
            .Ptr = shader->GetBufferPointer(),
            .Size = shader->GetBufferSize(),
            .Encoding = 0
        };
        void* data = nullptr;
        UINT32 size = 0;
        REQUIRE(SUCCEEDED(utils->GetDxilContainerPart(&buffer, DXC_PART_DXIL, &data, &size)));
        REQUIRE(data != nullptr);
        REQUIRE(size > 0);
        const auto* const begin = static_cast<const std::byte*>(data);
        return std::vector<std::byte>(begin, begin + size);
    };
    const auto baseline = compile(0);
    SECTION("Return style 1: return value and out parameter")
    {
        // Style 1 computes the product before the sum, unlike style 0.
        REQUIRE(baseline != compile(1));
    }
    for (int version = 1; version <= 8; ++version)
    {
        DYNAMIC_SECTION("Return style 2: tuple v" << version)
        {
            const auto dxil = compile(2, version);
            // v1's reversed initializer also computes the product before the sum.
            const bool expectIdentical = version != 1;
            CAPTURE(version, expectIdentical);
            REQUIRE((baseline == dxil) == expectIdentical);
            if (version == 1)
            {
                REQUIRE(dxil == compile(1));
            }
        }
    }
}
