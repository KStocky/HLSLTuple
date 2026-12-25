#pragma once

#include <array>
#include <string>
#include <string_view>
#include <vector>

namespace tuple_benchmark
{
    inline constexpr std::array Versions{"direct", "v1", "v2", "v3", "v4", "v5", "v6", "v7", "v8", "v9"};
    inline constexpr std::array Scenarios{"prefix", "suffix", "unrelated", "repeated", "mixed"};
    using Tuple = std::vector<std::string>;
    using Cases = std::vector<Tuple>;

    Cases MakeCases(std::string_view scenario, int families, int maxArity);
    std::string MakeCaseSource(const Cases& cases, std::string_view version);
    std::string MakeShaderSource(const Cases& cases, std::string_view version);
}
