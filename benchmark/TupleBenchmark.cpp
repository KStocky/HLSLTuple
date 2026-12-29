#include "TupleBenchmarkWorkload.h"

#include <D3D12/Shader/ShaderCompiler.h>

#include <benchmark/benchmark.h>

#include <exception>
#include <filesystem>
#include <format>
#include <sstream>

namespace
{
    namespace tb = tuple_benchmark;

    void CompileTuple(benchmark::State& state, std::string_view version, std::string_view scenario)
    {
        try
        {
            const auto directory = std::filesystem::current_path();
            const stf::ShaderCompiler compiler({
                {.VirtualPath = "/Tests", .RealPath = directory / "Shader"},
                {.VirtualPath = "/Test", .RealPath = directory / "Shaders"}
            });
            const auto families = static_cast<int>(state.range(0));
            const auto maxArity = static_cast<int>(state.range(1));
            const stf::ShaderCompilationJobDesc job{
                .Source = tb::MakeShaderSource(tb::MakeCases(scenario, families, maxArity), version),
                .AdditionalFlags = {L"-enable-16bit-types", L"-Wno-c++14-extensions", L"-Wno-hlsl-fold-expressions" },
                .EntryPoint = "TupleBenchmark",
                .ShaderModel = D3D_SHADER_MODEL_6_8,
                .ShaderType = stf::EShaderType::Compute,
                .HLSLVersion = stf::EHLSLVersion::v202x,
                .Flags = stf::EShaderCompileFlags::O3
            };
            for (const auto _ : state)
            {
                const auto result = compiler.CompileShader(job);
                if (!result)
                {
                    const auto error = [&]
                    {
                        std::ostringstream message;
                        message << result.error();
                        return message.str();
                    }();
                    state.SkipWithError(error.c_str());
                    break;
                }
                auto* const shader = result->GetCompiledShader();
                if (!shader || shader->GetBufferSize() == 0)
                {
                    state.SkipWithError("DXC produced no shader");
                    break;
                }
                benchmark::DoNotOptimize(result->GetCompiledShader());
            }
        }
        catch (const std::exception& error)
        {
            state.SkipWithError(error.what());
        }
    }

    void Workloads(benchmark::internal::Benchmark* benchmark)
    {
        benchmark->ArgNames({"families", "max_arity"})
            ->Args({1, 4})
            ->Args({4, 16})
            ->UseRealTime()->Unit(benchmark::kMillisecond);
    }

    [[maybe_unused]] const bool registered = []
    {
        for (const auto version : tb::Versions)
        {
            for (const auto scenario : tb::Scenarios)
            {
                const auto name = std::format("CompileTuple/{}_{}", version, scenario);
                benchmark::RegisterBenchmark(name.c_str(), CompileTuple, version, scenario)
                    ->Apply(Workloads);
            }
        }
        return true;
    }();
}