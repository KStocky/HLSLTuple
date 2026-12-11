#include "/Test/STF/ShaderTestFramework.hlsli"

[numthreads(1, 1, 1)]
void TupleTest()
{
    ASSERT(AreEqual, 42, 42);
}
