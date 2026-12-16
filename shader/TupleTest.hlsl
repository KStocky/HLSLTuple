#include "/Test/STF/ShaderTestFramework.hlsli"
#include "/Tests/TupleV1.hlsli"
#include "/Tests/TupleV2.hlsli"
#include "/Tests/TupleV3.hlsli"
#include "/Tests/TupleV4.hlsli"
#include "/Tests/TupleV5.hlsli"
#include "/Tests/TupleV6.hlsli"

[numthreads(1, 1, 1)]
void TupleTest()
{
    SCENARIO("tuple tests")
    {
        SECTION("v1::tuple tests")
        {
            v1::tuple<int, int, int> t = {1, 2, 3};

            ASSERT(AreEqual, v1::get<0>(t), 3);
            ASSERT(AreEqual, v1::get<1>(t), 2);
            ASSERT(AreEqual, v1::get<2>(t), 1);

            v1::set<0>(t, 10);
            v1::set<1>(t, 20);
            v1::set<2>(t, 30);

            ASSERT(AreEqual, v1::get<0>(t), 10);
            ASSERT(AreEqual, v1::get<1>(t), 20);
            ASSERT(AreEqual, v1::get<2>(t), 30);
        }

        SECTION("v2::tuple tests")
        {
            v2::tuple<int, int, int> t = {1, 2, 3};

            ASSERT(AreEqual, v2::get<0>(t), 1);
            ASSERT(AreEqual, v2::get<1>(t), 2);
            ASSERT(AreEqual, v2::get<2>(t), 3);

            v2::set<0>(t, 10);
            v2::set<1>(t, 20);
            v2::set<2>(t, 30);

            ASSERT(AreEqual, v2::get<0>(t), 10);
            ASSERT(AreEqual, v2::get<1>(t), 20);
            ASSERT(AreEqual, v2::get<2>(t), 30);
        }

        SECTION("v3::tuple tests")
        {
            v3::tuple<int, int, int> t = {1, 2, 3};

            ASSERT(AreEqual, v3::get<0>(t), 1);
            ASSERT(AreEqual, v3::get<1>(t), 2);
            ASSERT(AreEqual, v3::get<2>(t), 3);

            v3::set<0>(t, 10);
            v3::set<1>(t, 20);
            v3::set<2>(t, 30);

            ASSERT(AreEqual, v3::get<0>(t), 10);
            ASSERT(AreEqual, v3::get<1>(t), 20);
            ASSERT(AreEqual, v3::get<2>(t), 30);
        }

        SECTION("v4::tuple tests")
        {
            v4::tuple<int, int, int> t = {1, 2, 3};

            ASSERT(AreEqual, v4::get<0>(t), 1);
            ASSERT(AreEqual, v4::get<1>(t), 2);
            ASSERT(AreEqual, v4::get<2>(t), 3);

            v4::set<0>(t, 10);
            v4::set<1>(t, 20);
            v4::set<2>(t, 30);

            ASSERT(AreEqual, v4::get<0>(t), 10);
            ASSERT(AreEqual, v4::get<1>(t), 20);
            ASSERT(AreEqual, v4::get<2>(t), 30);
        }

        SECTION("v5::tuple tests")
        {
            v5::tuple<int, int, int> t = {1, 2, 3};

            ASSERT(AreEqual, v5::get<0>(t), 1);
            ASSERT(AreEqual, v5::get<1>(t), 2);
            ASSERT(AreEqual, v5::get<2>(t), 3);

            v5::set<0>(t, 10);
            v5::set<1>(t, 20);
            v5::set<2>(t, 30);

            ASSERT(AreEqual, v5::get<0>(t), 10);
            ASSERT(AreEqual, v5::get<1>(t), 20);
            ASSERT(AreEqual, v5::get<2>(t), 30);
        }

        SECTION("v6::tuple tests")
        {
            v6::tuple<int, int, int> t = {1, 2, 3};

            ASSERT(AreEqual, v6::get<0>(t), 1);
            ASSERT(AreEqual, v6::get<1>(t), 2);
            ASSERT(AreEqual, v6::get<2>(t), 3);

            v6::set<0>(t, 10);
            v6::set<1>(t, 20);
            v6::set<2>(t, 30);

            ASSERT(AreEqual, v6::get<0>(t), 10);
            ASSERT(AreEqual, v6::get<1>(t), 20);
            ASSERT(AreEqual, v6::get<2>(t), 30);
        }
    }
}
