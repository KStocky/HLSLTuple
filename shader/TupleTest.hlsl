#include "/Test/STF/ShaderTestFramework.hlsli"
#include "/Test/TTL/macro.hlsli"
#include "/Tests/TupleV1.hlsli"
#include "/Tests/TupleV2.hlsli"
#include "/Tests/TupleV3.hlsli"
#include "/Tests/TupleV4.hlsli"
#include "/Tests/TupleV5.hlsli"
#include "/Tests/TupleV6.hlsli"

#define TTL_IS_EMPTY_N( \
          _1,  _2,  _3,  _4,  _5,  _6,  _7,  _8,  _9, _10, \
         _11, _12, _13, _14, _15, _16, _17, _18, _19, _20, \
         _21, _22, _23, _24, _25, _26, _27, _28, _29, _30, \
         _31, _32, _33, _34, _35, _36, _37, _38, _39, _40, \
         _41, _42, _43, _44, _45, _46, _47, _48, _49, _50, \
         _51, _52, _53, _54, _55, _56, _57, _58, _59, _60, \
         _61, _62, _63, N, ...) N

#define TTL_IS_EMPTY_RSEQ_N()                    \
         0, 0, 0,                                \
         0, 0, 0, 0, 0, 0, 0, 0, 0, 0,           \
         0, 0, 0, 0, 0, 0, 0, 0, 0, 0,           \
         0, 0, 0, 0, 0, 0, 0, 0, 0, 0,           \
         0, 0, 0, 0, 0, 0, 0, 0, 0, 0,           \
         0, 0, 0, 0, 0, 0, 0, 0, 0, 0,           \
         0, 0, 0, 0, 0, 0, 0, 0, 0, 1

#define TTL_IS_EMPTY_IMPL(...) TTL_IS_EMPTY_N(__VA_ARGS__)    

#define TTL_IS_EMPTY(...) TTL_IS_EMPTY_IMPL(Ignored, ##__VA_ARGS__, TTL_IS_EMPTY_RSEQ_N())

[numthreads(1, 1, 1)]
void TupleTest()
{
    SCENARIO("tuple tests")
    {
        SECTION("IsEmpty tests")
        {
            ASSERT(IsTrue, TTL_IS_EMPTY());
            ASSERT(IsFalse, TTL_IS_EMPTY(1));
            ASSERT(IsFalse, TTL_IS_EMPTY(1, 2));
        }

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
