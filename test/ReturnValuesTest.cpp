#include <D3D12/Shader/ShaderCompiler.h>

#include <catch2/catch_test_macros.hpp>

#include <array>
#include <cstddef>
#include <filesystem>
#include <string>
#include <vector>

namespace
{
    struct CompiledReturnValues
    {
        std::vector<std::byte> Program;
        std::string Disassembly;
        std::size_t ContainerSize;
    };
}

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
    const auto disassembler = []
    {
        stf::ComPtr<IDxcCompiler3> result;
        REQUIRE(SUCCEEDED(DxcCreateInstance(CLSID_DxcCompiler, IID_PPV_ARGS(result.GetAddressOf()))));
        return result;
    }();
    const auto compile = [&](const int style)
    {
        CAPTURE(style);
        const stf::ShaderCompilationJobDesc job{
            .Source = std::filesystem::path("/Tests/ReturnValues.hlsl"),
            .Defines = {{.Name = "RETURN_STYLE", .Definition = std::to_string(style)}},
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
        auto* const shader = result->GetCompiledShader();
        REQUIRE(shader != nullptr);
        const DxcBuffer buffer{
            .Ptr = shader->GetBufferPointer(),
            .Size = shader->GetBufferSize(),
            .Encoding = 0
        };
        const auto program = [&]
        {
            void* data = nullptr;
            UINT32 size = 0;
            REQUIRE(SUCCEEDED(utils->GetDxilContainerPart(&buffer, DXC_PART_DXIL, &data, &size)));
            REQUIRE(data != nullptr);
            REQUIRE(size > 0);
            const auto* const begin = static_cast<const std::byte*>(data);
            return std::vector<std::byte>(begin, begin + size);
        }();
        const auto disassembly = [&]
        {
            stf::ComPtr<IDxcResult> result;
            REQUIRE(SUCCEEDED(disassembler->Disassemble(&buffer, IID_PPV_ARGS(result.GetAddressOf()))));
            stf::ComPtr<IDxcBlobUtf8> text;
            REQUIRE(SUCCEEDED(result->GetOutput(
                DXC_OUT_DISASSEMBLY, IID_PPV_ARGS(text.GetAddressOf()), nullptr)));
            REQUIRE(text != nullptr);
            return std::string(text->GetStringPointer(), text->GetStringLength());
        }();
        return CompiledReturnValues{
            .Program = program,
            .Disassembly = disassembly,
            .ContainerSize = buffer.Size
        };
    };
    const std::array results{compile(0), compile(1), compile(2)};
    INFO("Two out parameters (" << results[0].ContainerSize << " container bytes, "
        << results[0].Program.size() << " DXIL bytes):\n" << results[0].Disassembly);
    INFO("Return plus out parameter (" << results[1].ContainerSize << " container bytes, "
        << results[1].Program.size() << " DXIL bytes):\n" << results[1].Disassembly);
    INFO("v3 tuple return (" << results[2].ContainerSize << " container bytes, "
        << results[2].Program.size() << " DXIL bytes):\n" << results[2].Disassembly);
    SUCCEED("Two out parameters versus return plus out: "
        << (results[0].Program == results[1].Program ? "identical DXIL" : "different DXIL"));
    CHECK((results[0].Program == results[2].Program));
}
