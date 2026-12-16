template<uint Id>
struct BenchmarkValue
{
    uint value;
};

uint benchmark_read(uint value) { return value; }
uint benchmark_read(int value) { return (uint)value; }
uint benchmark_read(float value) { return (uint)value; }
uint benchmark_read(bool value) { return (uint)value; }

template<uint Id>
uint benchmark_read(BenchmarkValue<Id> value)
{
    return value.value;
}

uint benchmark_evaluate(uint input)
{
    uint result = 0;
#include BENCHMARK_CASES
    return result;
}

StructuredBuffer<uint> Input : register(t0);
RWStructuredBuffer<uint> Output : register(u0);

[numthreads(1, 1, 1)]
void TupleBenchmark(uint3 id : SV_DispatchThreadID)
{
    Output[id.x] = benchmark_evaluate(Input[id.x]);
}
