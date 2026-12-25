#include "TupleBenchmarkWorkload.h"

#include <D3D12/Shader/ShaderCompiler.h>

#include <benchmark/benchmark.h>

#include <exception>
#include <filesystem>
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
}

BENCHMARK_CAPTURE(CompileTuple, direct_prefix, "direct", "prefix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, direct_suffix, "direct", "suffix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, direct_unrelated, "direct", "unrelated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, direct_repeated, "direct", "repeated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, direct_mixed, "direct", "mixed")->Apply(Workloads);

BENCHMARK_CAPTURE(CompileTuple, v1_prefix, "v1", "prefix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v1_suffix, "v1", "suffix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v1_unrelated, "v1", "unrelated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v1_repeated, "v1", "repeated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v1_mixed, "v1", "mixed")->Apply(Workloads);

BENCHMARK_CAPTURE(CompileTuple, v2_prefix, "v2", "prefix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v2_suffix, "v2", "suffix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v2_unrelated, "v2", "unrelated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v2_repeated, "v2", "repeated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v2_mixed, "v2", "mixed")->Apply(Workloads);

BENCHMARK_CAPTURE(CompileTuple, v3_prefix, "v3", "prefix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v3_suffix, "v3", "suffix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v3_unrelated, "v3", "unrelated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v3_repeated, "v3", "repeated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v3_mixed, "v3", "mixed")->Apply(Workloads);

BENCHMARK_CAPTURE(CompileTuple, v4_prefix, "v4", "prefix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v4_suffix, "v4", "suffix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v4_unrelated, "v4", "unrelated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v4_repeated, "v4", "repeated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v4_mixed, "v4", "mixed")->Apply(Workloads);

BENCHMARK_CAPTURE(CompileTuple, v5_prefix, "v5", "prefix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v5_suffix, "v5", "suffix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v5_unrelated, "v5", "unrelated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v5_repeated, "v5", "repeated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v5_mixed, "v5", "mixed")->Apply(Workloads);

BENCHMARK_CAPTURE(CompileTuple, v6_prefix, "v6", "prefix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v6_suffix, "v6", "suffix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v6_unrelated, "v6", "unrelated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v6_repeated, "v6", "repeated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v6_mixed, "v6", "mixed")->Apply(Workloads);

BENCHMARK_CAPTURE(CompileTuple, v7_prefix, "v7", "prefix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v7_suffix, "v7", "suffix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v7_unrelated, "v7", "unrelated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v7_repeated, "v7", "repeated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v7_mixed, "v7", "mixed")->Apply(Workloads);

BENCHMARK_CAPTURE(CompileTuple, v8_prefix, "v8", "prefix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v8_suffix, "v8", "suffix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v8_unrelated, "v8", "unrelated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v8_repeated, "v8", "repeated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v8_mixed, "v8", "mixed")->Apply(Workloads);

BENCHMARK_CAPTURE(CompileTuple, v9_prefix, "v9", "prefix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v9_suffix, "v9", "suffix")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v9_unrelated, "v9", "unrelated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v9_repeated, "v9", "repeated")->Apply(Workloads);
BENCHMARK_CAPTURE(CompileTuple, v9_mixed, "v9", "mixed")->Apply(Workloads);