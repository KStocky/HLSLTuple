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
#ifndef TUPLE_VERSION
#define TUPLE_VERSION 3
#endif

#if TUPLE_VERSION == 1
#include "/Tests/TupleV1.hlsli"
#define RETURN_TUPLE_NAMESPACE v1
#elif TUPLE_VERSION == 2
#include "/Tests/TupleV2.hlsli"
#define RETURN_TUPLE_NAMESPACE v2
#elif TUPLE_VERSION == 3
#include "/Tests/TupleV3.hlsli"
#define RETURN_TUPLE_NAMESPACE v3
#elif TUPLE_VERSION == 4
#include "/Tests/TupleV4.hlsli"
#define RETURN_TUPLE_NAMESPACE v4
#elif TUPLE_VERSION == 5
#include "/Tests/TupleV5.hlsli"
#define RETURN_TUPLE_NAMESPACE v5
#elif TUPLE_VERSION == 6
#include "/Tests/TupleV6.hlsli"
#define RETURN_TUPLE_NAMESPACE v6
#elif TUPLE_VERSION == 7
#include "/Tests/TupleV7.hlsli"
#define RETURN_TUPLE_NAMESPACE v7
#elif TUPLE_VERSION == 8
#include "/Tests/TupleV8.hlsli"
#define RETURN_TUPLE_NAMESPACE v8
#else
#error Unknown tuple implementation
#endif

using ReturnTuple = RETURN_TUPLE_NAMESPACE::tuple<uint, uint>;

ReturnTuple MakePair(uint2 input)
{
#if TUPLE_VERSION == 1
    // v1 aggregate initialization follows its base-first, reversed element order.
    const ReturnTuple result = {input.x * input.y, input.x + input.y};
#else
    const ReturnTuple result = {input.x + input.y, input.x * input.y};
#endif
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
    const ReturnTuple pair = MakePair(input);
    const uint first = RETURN_TUPLE_NAMESPACE::get<0>(pair);
    const uint second = RETURN_TUPLE_NAMESPACE::get<1>(pair);
#endif

    Output[id.x] = uint2(first, second);
}
