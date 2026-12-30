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

        Cases UniqueCases(const Cases& cases)
        {
            Cases result;
            for (const auto& types : cases)
            {
                if (std::ranges::find(result, types) == result.end())
                {
                    result.push_back(types);
                }
            }
            return result;
        }

        std::string MakeProducerSource(const Cases& uniqueCases, std::string_view version)
        {
            std::string source;
            for (std::size_t caseIndex = 0; caseIndex < uniqueCases.size(); ++caseIndex)
            {
                const auto& types = uniqueCases[caseIndex];
                Tuple values;
                for (std::size_t index = 0; index < types.size(); ++index)
                {
                    values.push_back(std::format("({})(Input[inputBase + {}u])", types[index], index));
                }
                if (version == "direct")
                {
                    Tuple parameters{"uint inputBase"};
                    for (std::size_t index = 0; index < types.size(); ++index)
                    {
                        parameters.push_back(std::format("out {} element{}", types[index], index));
                    }
                    source += std::format("void produce_{}({})\n{{\n", caseIndex, Join(parameters));
                    for (std::size_t index = 0; index < types.size(); ++index)
                    {
                        source += std::format("    element{} = {};\n", index, values[index]);
                    }
                }
                else if (version == "v1")
                {
                    std::ranges::reverse(values);
                    source += std::format(
                        "v1::tuple<{}> produce_{}(uint inputBase)\n{{\n"
                        "    const v1::tuple<{}> result = {{{}}};\n"
                        "    return result;\n",
                        Join(types), caseIndex, Join(types), Join(values));
                }
                else
                {
                    source += std::format(
                        "auto produce_{}(uint inputBase)\n{{\n"
                        "    return {}::make_tuple({});\n",
                        caseIndex, version, Join(values));
                }
                source += "}\n";
            }
            return source;
        }
    }

    Cases MakeCases(std::string_view scenario, int families, int maxArity)
    {
        if (families < 1 || maxArity < 1 || std::ranges::find(Scenarios, scenario) == Scenarios.end())
        {
            throw std::invalid_argument("Invalid tuple workload settings");
        }
        Cases result;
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
        const auto uniqueCases = UniqueCases(cases);
        std::size_t inputOffset = 0;
        for (const auto& types : cases)
        {
            const auto producerIndex = std::ranges::find(uniqueCases, types) - uniqueCases.begin();
            const auto inputArgument = std::format("inputBase + {}u", inputOffset);
            source += "{\n";
            if (version == "direct")
            {
                Tuple arguments{inputArgument};
                for (std::size_t index = 0; index < types.size(); ++index)
                {
                    source += std::format("    {} element{};\n", types[index], index);
                    arguments.push_back(std::format("element{}", index));
                }
                source += std::format("    produce_{}({});\n", producerIndex, Join(arguments));
            }
            else
            {
                source += std::format("    const auto value = produce_{}({});\n", producerIndex, inputArgument);
            }
            for (std::size_t index = 0; index < types.size(); ++index)
            {
                const auto expression = version == "direct"
                    ? std::format("element{}", index)
                    : std::format("{}::get<{}>(value)", version, index);
                source += std::format("    result += {}.value;\n", expression);
            }
            source += "}\n";
            inputOffset += types.size();
        }
        return source;
    }

    std::string MakeShaderSource(const Cases& cases, std::string_view version)
    {
        if (std::ranges::find(Versions, version) == Versions.end())
        {
            throw std::invalid_argument("Unknown tuple implementation");
        }
        std::size_t elementsPerInvocation = 0;
        for (const auto& types : cases)
        {
            elementsPerInvocation += types.size();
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
            {1}
            uint benchmark_evaluate(uint inputIndex)
            {{
                const uint inputBase = inputIndex * {2}u;
                uint result = 0;
                {3}
                return result;
            }}
            )",
            source, MakeProducerSource(UniqueCases(cases), version), elementsPerInvocation,
            MakeCaseSource(cases, version));
    }
}
