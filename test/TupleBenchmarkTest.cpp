#include "../benchmark/TupleBenchmarkWorkload.h"

#include <Framework/AssertionsV1/ShaderTestFixture.h>

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <array>
#include <cstdint>
#include <filesystem>
#include <functional>
#include <stdexcept>
#include <unordered_set>

namespace tb = tuple_benchmark;

TEST_CASE("Tuple benchmark workloads preserve reuse patterns", "[benchmark]")
{
    const auto prefix = tb::MakeCases("prefix", 2, 4);
    const auto suffix = tb::MakeCases("suffix", 2, 4);
    const auto repeated = tb::MakeCases("repeated", 2, 4);
    const auto unrelated = tb::MakeCases("unrelated", 2, 4);
    REQUIRE(prefix[0] == tb::Tuple{prefix[3].front()});
    REQUIRE(suffix[0] == tb::Tuple{suffix[3].back()});
    const auto hashTuple = [](const tb::Tuple& tuple)
    {
        std::size_t result = 0;
        for (const auto& type : tuple)
        {
            result ^= std::hash<std::string>{}(type) + 0x9e3779b9u + (result << 6) + (result >> 2);
        }
        return result;
    };
    const std::unordered_set<tb::Tuple, decltype(hashTuple)> uniqueRepeated(
        repeated.begin(), repeated.end(), 0, hashTuple);
    REQUIRE(uniqueRepeated.size() == 2);
    const auto elements = [&]
    {
        std::unordered_set<std::string> result;
        for (const auto& tuple : unrelated)
        {
            result.insert(tuple.begin(), tuple.end());
        }
        return result;
    }();
    REQUIRE(elements.size() == 32);
    const auto mixed = tb::MakeCases("mixed", 2, 4);
    REQUIRE(mixed.size() == 32);
    for (const auto& cases : {prefix, suffix, repeated, unrelated})
    {
        REQUIRE(cases.size() == 8);
        for (const auto& tuple : cases)
        {
            REQUIRE(std::ranges::find(mixed, tuple) != mixed.end());
        }
    }
    REQUIRE_THROWS_AS(tb::MakeCases("invalid", 1, 4), std::invalid_argument);
    REQUIRE_THROWS_AS(tb::MakeCases("prefix", 0, 4), std::invalid_argument);
}

TEST_CASE("Tuple benchmark sources isolate versions and preserve v1 aggregate initialization", "[benchmark]")
{
    const tb::Cases cases{{"BenchmarkValue<0>", "BenchmarkValue<1>"}};
    const std::string first = "(BenchmarkValue<0>)(Input[inputBase + 0u])";
    const std::string second = "(BenchmarkValue<1>)(Input[inputBase + 1u])";
    for (const std::string_view version : tb::Versions)
    {
        const auto source = tb::MakeShaderSource(cases, version);
        const auto workload = tb::MakeCaseSource(cases, version);
        REQUIRE(source.find(workload) != std::string::npos);
        REQUIRE(workload.find("static_assert") == std::string::npos);
        REQUIRE(workload.find("::tuple_element<") == std::string::npos);
        REQUIRE(workload.find("::set<") == std::string::npos);
        REQUIRE(workload.find("benchmark_read") == std::string::npos);
        for (const std::string_view candidate : tb::Versions)
        {
            if (candidate == "direct")
            {
                continue;
            }
            const auto include = "#include \"/Tests/TupleV" + std::string(candidate.substr(1)) + ".hlsli\"";
            REQUIRE((source.find(include) != std::string::npos) == (version == candidate));
        }
        if (version == "direct")
        {
            REQUIRE(source.find("void produce_0(uint inputBase, out BenchmarkValue<0> element0, "
                "out BenchmarkValue<1> element1)") != std::string::npos);
            REQUIRE(source.find("element0 = " + first + ";") != std::string::npos);
            REQUIRE(source.find("element1 = " + second + ";") != std::string::npos);
            REQUIRE(workload.find("BenchmarkValue<0> element0;") != std::string::npos);
            REQUIRE(workload.find("BenchmarkValue<1> element1;") != std::string::npos);
            const auto callPosition = workload.find("produce_0(inputBase + 0u, element0, element1);");
            REQUIRE(callPosition != std::string::npos);
            for (const auto& read : {"result += element0.value;", "result += element1.value;"})
            {
                const auto readPosition = workload.find(read);
                REQUIRE(readPosition != std::string::npos);
                REQUIRE(callPosition < readPosition);
            }
            REQUIRE(source.find("::make_tuple(") == std::string::npos);
        }
        else
        {
            if (version == "v1")
            {
                REQUIRE(source.find("v1::tuple<BenchmarkValue<0>, BenchmarkValue<1>> "
                    "produce_0(uint inputBase)") != std::string::npos);
                REQUIRE(source.find("result = {" + second + ", " + first + "};") != std::string::npos);
                REQUIRE(source.find("::make_tuple(") == std::string::npos);
            }
            else
            {
                REQUIRE(source.find("auto produce_0(uint inputBase)") != std::string::npos);
                REQUIRE(source.find("return " + std::string(version) + "::make_tuple("
                    + first + ", " + second + ");") != std::string::npos);
            }
            const auto callPosition = workload.find("const auto value = produce_0(inputBase + 0u);");
            REQUIRE(callPosition != std::string::npos);
            for (std::size_t index = 0; index < cases.front().size(); ++index)
            {
                const auto read = "result += " + std::string(version) + "::get<"
                    + std::to_string(index) + ">(value).value;";
                const auto readPosition = workload.find(read);
                REQUIRE(readPosition != std::string::npos);
                REQUIRE(callPosition < readPosition);
            }
        }
    }
}

TEST_CASE("Tuple benchmark sources reuse producers with distinct input ranges", "[benchmark]")
{
    const tb::Tuple first{"BenchmarkValue<0>", "BenchmarkValue<1>"};
    const tb::Tuple second{"BenchmarkValue<2>"};
    const tb::Cases cases{first, second, first};
    for (const std::string_view version : tb::Versions)
    {
        CAPTURE(version);
        const auto source = tb::MakeShaderSource(cases, version);
        const auto workload = tb::MakeCaseSource(cases, version);
        REQUIRE(source.find("const uint inputBase = inputIndex * 5u;") != std::string::npos);
        for (const auto& signature : {"produce_0(uint inputBase", "produce_1(uint inputBase"})
        {
            REQUIRE(source.find(signature) != std::string::npos);
            REQUIRE(source.find(signature) == source.rfind(signature));
        }
        REQUIRE(source.find("produce_2") == std::string::npos);
        REQUIRE(workload.find("produce_0(inputBase + 0u") != std::string::npos);
        REQUIRE(workload.find("produce_1(inputBase + 2u") != std::string::npos);
        REQUIRE(workload.find("produce_0(inputBase + 3u") != std::string::npos);
    }
}

TEST_CASE("Tuple benchmark producers return the expected values", "[benchmark]")
{
    stf::AssertionsV1::ShaderTestFixture fixture({
        .Mappings{{"/Tests", std::filesystem::current_path() / "Shader"}}
    });
    const tb::Cases cases{
        {"BenchmarkValue<0>"},
        {"BenchmarkValue<0>", "BenchmarkValue<1>"},
        {"BenchmarkValue<0>"},
        {"BenchmarkValue<1>", "BenchmarkValue<2>", "BenchmarkValue<3>"}
    };
    const std::array<std::uint32_t, 21> values{
        2, 3, 5, 7, 11, 13, 17,
        19, 23, 29, 31, 37, 41, 43,
        0xffffffffu, 1, 0, 0, 0, 0, 0
    };
    std::array<std::uint32_t, 81> inputData{};
    for (std::size_t index = 0; index < values.size(); ++index)
    {
        inputData[index * 4] = values[index];
    }
    for (const std::string_view version : tb::Versions)
    {
        CAPTURE(version);
        auto source = tb::MakeShaderSource(cases, version);
        const std::string benchmarkInclude = "#include \"/Tests/TupleBenchmark.hlsl\"";
        const auto includePosition = source.find(benchmarkInclude);
        REQUIRE(includePosition != std::string::npos);
        // The fixture binds value data, so use a constant-buffer array instead of an SRV.
        source.replace(includePosition, benchmarkInclude.size(), R"(
            template<uint Id>
            struct BenchmarkValue { uint value; };
            uint Input[21];
        )");
        source += R"(
            #include "/Test/STF/ShaderTestFramework.hlsli"
            [numthreads(1, 1, 1)]
            void TupleBenchmarkProducerTest()
            {
                ASSERT(AreEqual, benchmark_evaluate(0u), 58u);
                ASSERT(AreEqual, benchmark_evaluate(1u), 223u);
                ASSERT(AreEqual, benchmark_evaluate(2u), 0u);
            }
        )";
        REQUIRE(fixture.RunTest(
            stf::AssertionsV1::ShaderTestFixture::RuntimeTestDesc{
                .CompilationEnv{
                    .Source = source,
                    .CompilationFlags{
                        L"-enable-16bit-types", L"-Wno-c++14-extensions", L"-Wno-hlsl-fold-expressions"
                    },
                    .ShaderModel = D3D_SHADER_MODEL_6_8
                },
                .TestName = "TupleBenchmarkProducerTest",
                .Bindings{{"Input", inputData}},
                .ThreadGroupCount{1, 1, 1}
            }));
    }
}
