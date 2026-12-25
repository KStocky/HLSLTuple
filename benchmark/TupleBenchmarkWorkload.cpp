#include "TupleBenchmarkWorkload.h"

#include <algorithm>
#include <format>
#include <stdexcept>

namespace tuple_benchmark
{
    namespace
    {
        std::string Join(const Tuple& values)
        {
            std::string result;
            for (const auto& value : values)
            {
                if (!result.empty())
                {
                    result += ", ";
                }
                result += value;
            }
            return result;
        }
    }

    Cases MakeCases(std::string_view scenario, int families, int maxArity)
    {
        if (families < 1 || maxArity < 1 || std::ranges::find(Scenarios, scenario) == Scenarios.end())
        {
            throw std::invalid_argument("Invalid tuple workload settings");
        }
        Cases result{{"float"}, {"float", "int"}, {"int"}, {"int", "float"}, {"float", "int", "bool"}, {"int", "bool"}};
        for (const std::string_view kind : std::array{"prefix", "suffix", "unrelated", "repeated"})
        {
            if (scenario != "mixed" && scenario != kind)
            {
                continue;
            }
            for (int family = 0; family < families; ++family)
            {
                const auto types = [&]
                {
                    Tuple result;
                    for (int index = 0; index < maxArity; ++index)
                    {
                        result.push_back(std::format("BenchmarkValue<{}>",
                            static_cast<long long>(family) * maxArity + index));
                    }
                    return result;
                }();
                for (int length = 1; length <= maxArity; ++length)
                {
                    if (kind == "prefix")
                    {
                        result.emplace_back(types.begin(), types.begin() + length);
                    }
                    else if (kind == "suffix")
                    {
                        result.emplace_back(types.end() - length, types.end());
                    }
                    else if (kind == "repeated")
                    {
                        result.push_back(types);
                    }
                    else
                    {
                        result.push_back([&]
                        {
                            Tuple unrelated;
                            const auto first = (static_cast<long long>(families)
                                + static_cast<long long>(family) * maxArity + length) * maxArity;
                            for (int index = 0; index < maxArity; ++index)
                            {
                                unrelated.push_back(std::format("BenchmarkValue<{}>", first + index));
                            }
                            return unrelated;
                        }());
                    }
                }
            }
        }
        return result;
    }

    std::string MakeCaseSource(const Cases& cases, std::string_view version)
    {
        if (std::ranges::find(Versions, version) == Versions.end())
        {
            throw std::invalid_argument("Unknown tuple implementation");
        }
        std::string source;
        for (const auto& types : cases)
        {
            const auto values = [&]
            {
                Tuple result;
                for (std::size_t index = 0; index < types.size(); ++index)
                {
                    result.push_back(std::format("({})((input + {}u) & 31u)", types[index], index + 1));
                }
                return result;
            }();
            source += "{\n";
            if (version != "direct")
            {
                const auto initializer = [&]
                {
                    if (version == "v1")
                    {
                        auto initializers = values;
                        std::ranges::reverse(initializers);
                        return std::format("{{{}}}", Join(initializers));
                    }
                    return std::format("{}::make_tuple({})", version, Join(values));
                }();
                source += std::format(
                    R"(
                    using Tuple = {0}::tuple<{1}>;
                    Tuple value = {2};
                    )",
                    version, Join(types), initializer);
            }
            for (std::size_t index = 0; index < types.size(); ++index)
            {
                if (version != "direct")
                {
                    source += std::format(
                        R"(
                        using Element{0} = {1}::tuple_element<{0}, Tuple>::type;
                        static_assert(ttl::is_same_v<Element{0}, {2}>);
                        static_assert(ttl::is_same_v<__decltype({1}::get<{0}>(value)), {2}>);
                        {1}::set<{0}>(value, {3});
                        )",
                        index, version, types[index], values[index]);
                }
                const auto expression = version == "direct"
                    ? values[index]
                    : std::format("{}::get<{}>(value)", version, index);
                source += std::format("    result += benchmark_read({});\n", expression);
            }
            source += "}\n";
        }
        return source;
    }

    std::string MakeShaderSource(const Cases& cases, std::string_view version)
    {
        if (std::ranges::find(Versions, version) == Versions.end())
        {
            throw std::invalid_argument("Unknown tuple implementation");
        }
        const auto source = [&]
        {
            std::string result = "#include \"/Test/TTL/type_traits.hlsli\"\n";
            if (version != "direct")
            {
                result += std::format("#include \"/Tests/TupleV{}.hlsli\"\n", version.substr(1));
            }
            return result;
        }();
        return std::format(
            R"(
            {0}
            #include "/Tests/TupleBenchmark.hlsl"
            uint benchmark_evaluate(uint input)
            {{
                uint result = 0;
                {1}
                return result;
            }}
            )",
            source, MakeCaseSource(cases, version));
    }
}
