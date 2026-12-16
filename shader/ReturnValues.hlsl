#if RETURN_STYLE == 0
void MakePair(uint2 input, out uint first, out uint second)
{
    first = input.x + input.y;
    second = input.x * input.y;
}
#elif RETURN_STYLE == 1
uint MakePair(uint2 input, out uint second)
{
    second = input.x * input.y;
    return input.x + input.y;
}
#elif RETURN_STYLE == 2
#include "/Tests/TupleV3.hlsli"

v3::tuple<uint, uint> MakePair(uint2 input)
{
    const v3::tuple<uint, uint> result = {input.x + input.y, input.x * input.y};
    return result;
}
#else
#error Unknown return style
#endif

StructuredBuffer<uint2> Input : register(t0);
RWStructuredBuffer<uint2> Output : register(u0);

[numthreads(1, 1, 1)]
void ReturnValues(uint3 id : SV_DispatchThreadID)
{
    const uint2 input = Input[id.x];

#if RETURN_STYLE == 0
    uint first;
    uint second;
    MakePair(input, first, second);
#elif RETURN_STYLE == 1
    uint second;
    const uint first = MakePair(input, second);
#else
    const v3::tuple<uint, uint> pair = MakePair(input);
    const uint first = v3::get<0>(pair);
    const uint second = v3::get<1>(pair);
#endif

    Output[id.x] = uint2(first, second);
}
