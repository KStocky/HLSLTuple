#include "../benchmark/TupleBenchmarkWorkload.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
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
    REQUIRE(prefix[6] == tb::Tuple{prefix[9].front()});
    REQUIRE(suffix[6] == tb::Tuple{suffix[9].back()});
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
        repeated.begin() + 6, repeated.end(), 0, hashTuple);
    REQUIRE(uniqueRepeated.size() == 2);
    const auto elements = [&]
    {
        std::unordered_set<std::string> result;
        for (auto it = unrelated.begin() + 6; it != unrelated.end(); ++it)
        {
            result.insert(it->begin(), it->end());
        }
        return result;
    }();
    REQUIRE(elements.size() == 32);
    const auto mixed = tb::MakeCases("mixed", 2, 4);
    REQUIRE(mixed.size() == 38);
    for (const auto& cases : {prefix, suffix, repeated, unrelated})
    {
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
    const tb::Cases cases{{"float", "int"}};
    const std::string first = "(float)((input + 1u) & 31u)";
    const std::string second = "(int)((input + 2u) & 31u)";
    for (const std::string_view version : tb::Versions)
    {
        const auto source = tb::MakeShaderSource(cases, version);
        const auto workload = tb::MakeCaseSource(cases, version);
        REQUIRE(source.find(workload) != std::string::npos);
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
            REQUIRE(workload.find("result += benchmark_read(" + first + ");") != std::string::npos);
            REQUIRE(workload.find("::set<") == std::string::npos);
            REQUIRE(workload.find("::make_tuple(") == std::string::npos);
        }
        else
        {
            if (version == "v1")
            {
                REQUIRE(workload.find("Tuple value = {" + second + ", " + first + "};") != std::string::npos);
                REQUIRE(workload.find("::make_tuple(") == std::string::npos);
            }
            else
            {
                REQUIRE(workload.find("Tuple value = " + std::string(version) + "::make_tuple("
                    + first + ", " + second + ");") != std::string::npos);
                REQUIRE(workload.find("Tuple value = {") == std::string::npos);
            }
            REQUIRE(workload.find(std::string(version) + "::tuple_element<0, Tuple>::type") != std::string::npos);
            REQUIRE(workload.find("is_same_v<Element0, float>") != std::string::npos);
            REQUIRE(workload.find("__decltype(" + std::string(version) + "::get<1>(value)), int>") != std::string::npos);
            for (std::size_t index = 0; index < cases.front().size(); ++index)
            {
                const auto setter = std::string(version) + "::set<" + std::to_string(index)
                    + ">(value, " + (index == 0 ? first : second) + ");";
                const auto read = "result += benchmark_read(" + std::string(version) + "::get<"
                    + std::to_string(index) + ">(value));";
                const auto setterPosition = workload.find(setter);
                const auto readPosition = workload.find(read);
                REQUIRE(setterPosition != std::string::npos);
                REQUIRE(readPosition != std::string::npos);
                REQUIRE(setterPosition < readPosition);
            }
        }
    }
}

