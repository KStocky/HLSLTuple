template<uint Id>
struct BenchmarkValue
{
    uint value;
};

template<uint Id>
uint benchmark_read(BenchmarkValue<Id> value)
{
    return value.value;
}

uint benchmark_evaluate(uint input);

StructuredBuffer<uint> Input : register(t0);
RWStructuredBuffer<uint> Output : register(u0);

[numthreads(1, 1, 1)]
void TupleBenchmark(uint3 id : SV_DispatchThreadID)
{
    Output[id.x] = benchmark_evaluate(Input[id.x]);
}
