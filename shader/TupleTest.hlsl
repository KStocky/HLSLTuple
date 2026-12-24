#include "/Test/STF/ShaderTestFramework.hlsli"
#include "/Test/TTL/macro.hlsli"
#include "/Tests/TupleV1.hlsli"
#include "/Tests/TupleV2.hlsli"
#include "/Tests/TupleV3.hlsli"
#include "/Tests/TupleV4.hlsli"
#include "/Tests/TupleV5.hlsli"
#include "/Tests/TupleV6.hlsli"
#include "/Tests/TupleV7.hlsli"
#include "/Tests/TupleV8.hlsli"
#include "/Tests/TupleV9.hlsli"

#define TUP_TEMP_NAME(InId) TTL_JOIN(TUP_TEMP_, InId)

#define TUP_BIND_ELEM_1(InModifier, InId, InStartIndex, InName) \
    InModifier auto InName = v6::get<InStartIndex>(TUP_TEMP_NAME(InId));

#define TUP_BIND_ELEM_2(InModifier, InId, InStartIndex, InName, ...) \
    TUP_BIND_ELEM_1(InModifier, InId, InStartIndex, InName) \
    TUP_BIND_ELEM_1(InModifier, InId, InStartIndex + 1, __VA_ARGS__)

#define TUP_BIND_ELEM_3(InModifier, InId, InStartIndex, InName, ...) \
    TUP_BIND_ELEM_1(InModifier, InId, InStartIndex, InName) \
    TUP_BIND_ELEM_2(InModifier, InId, InStartIndex + 1, __VA_ARGS__)

#define TUP_BIND_ELEM_4(InModifier, InId, InStartIndex, InName, ...) \
    TUP_BIND_ELEM_1(InModifier, InId, InStartIndex, InName) \
    TUP_BIND_ELEM_3(InModifier, InId, InStartIndex + 1, __VA_ARGS__)

#define TUP_BIND_ELEM_5(InModifier, InId, InStartIndex, InName, ...) \
    TUP_BIND_ELEM_1(InModifier, InId, InStartIndex, InName) \
    TUP_BIND_ELEM_4(InModifier, InId, InStartIndex + 1, __VA_ARGS__)

#define TUP_BIND_IMPL(InModifier, InTuple, InId, InNumArgs, ...) \
    static_assert(InNumArgs <= 5, "TUP_BIND supports up to 5 elements."); \
    static_assert(v6::tuple_size_v<__decltype(InTuple)> == InNumArgs, "TUP_BIND: All arguments must be bound."); \
    const auto TUP_TEMP_NAME(InId) = InTuple; \
    TTL_JOIN_MACRO(TUP_BIND_ELEM_, InNumArgs, InModifier, InId, 0, __VA_ARGS__)


#define TUP_BIND_MUT(InTuple, ...) \
    TUP_BIND_IMPL(,InTuple, __COUNTER__, TTL_NUM_ARGS(__VA_ARGS__), ##__VA_ARGS__)

#define TUP_BIND(InTuple, ...) \
    TUP_BIND_IMPL(const ,InTuple, __COUNTER__, TTL_NUM_ARGS(__VA_ARGS__), ##__VA_ARGS__)

[numthreads(1, 1, 1)]
void TupleTest()
{
    SCENARIO("tuple tests")
    {

        SECTION("TUP_BIND tests")
        {
            const auto t = v6::make_tuple(1, 2, 3);
            TUP_BIND(t, a, b, c);
            ASSERT(AreEqual, a, 1);
            ASSERT(AreEqual, b, 2);
            ASSERT(AreEqual, c, 3);

            static_assert(ttl::is_same_v<__decltype(a), const int>);
            static_assert(ttl::is_same_v<__decltype(b), const int>);
            static_assert(ttl::is_same_v<__decltype(c), const int>);

            const auto t2 = v6::make_tuple(4, 5.0);
            TUP_BIND_MUT(t2, x, y);
            ASSERT(AreEqual, x, 4);
            ASSERT(AreEqual, y, 5.0);

            static_assert(ttl::is_same_v<__decltype(x), int>);
            static_assert(ttl::is_same_v<__decltype(y), float>);

            const auto t3 = v6::make_tuple(6);
            TUP_BIND(t3, z);
            ASSERT(AreEqual, z, 6);

            TUP_BIND(v6::make_tuple(7, 8.0, 9, 10.0), p, q, r, s);
            ASSERT(AreEqual, p, 7);
            ASSERT(AreEqual, q, 8.0);
            ASSERT(AreEqual, r, 9);
            ASSERT(AreEqual, s, 10.0);
        }

        SECTION("v1::tuple tests")
        {
            v1::tuple<> v1_empty;
            auto t = v1::make_tuple(1, 2, 3);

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
            v2::tuple<> v2_empty;  
            
            auto t = v2::make_tuple(1, 2, 3);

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
            v3::tuple<> v3_empty;
            
            auto t = v3::make_tuple(1, 2, 3);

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
            v4::tuple<> v4_empty;
            
            auto t = v4::make_tuple(1, 2, 3);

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
            v5::tuple<> v5_empty;
            auto t = v5::make_tuple(1, 2, 3);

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
            v6::tuple<> v6_empty;

            auto t = v6::make_tuple(1, 2, 3);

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

        SECTION("v7::tuple tests")
        {
            v7::tuple<> v7_empty;

            auto t = v7::make_tuple(1, 2, 3);

            ASSERT(AreEqual, v7::get<0>(t), 1);
            ASSERT(AreEqual, v7::get<1>(t), 2);
            ASSERT(AreEqual, v7::get<2>(t), 3);

            v7::set<0>(t, 10);
            v7::set<1>(t, 20);
            v7::set<2>(t, 30);

            ASSERT(AreEqual, v7::get<0>(t), 10);
            ASSERT(AreEqual, v7::get<1>(t), 20);
            ASSERT(AreEqual, v7::get<2>(t), 30);

            v7::tuple<int, float, bool, int> mixed = {4, 5.5f, true, 6};
            ASSERT(AreEqual, v7::get<0>(mixed), 4);
            ASSERT(AreEqual, v7::get<1>(mixed), 5.5f);
            ASSERT(AreEqual, v7::get<2>(mixed), true);
            ASSERT(AreEqual, v7::get<3>(mixed), 6);

            v7::set<0>(mixed, 40);
            v7::set<1>(mixed, 50.5f);
            v7::set<2>(mixed, false);
            v7::set<3>(mixed, 60);

            const auto updated = mixed;
            ASSERT(AreEqual, v7::get<0>(updated), 40);
            ASSERT(AreEqual, v7::get<1>(updated), 50.5f);
            ASSERT(AreEqual, v7::get<2>(updated), false);
            ASSERT(AreEqual, v7::get<3>(updated), 60);
        }

        SECTION("v8::tuple tests")
        {
            v8::tuple<> v8_empty;

            auto t = v8::make_tuple(1, 2, 3);

            ASSERT(AreEqual, v8::get<0>(t), 1);
            ASSERT(AreEqual, v8::get<1>(t), 2);
            ASSERT(AreEqual, v8::get<2>(t), 3);

            v8::set<0>(t, 10);
            v8::set<1>(t, 20);
            v8::set<2>(t, 30);

            ASSERT(AreEqual, v8::get<0>(t), 10);
            ASSERT(AreEqual, v8::get<1>(t), 20);
            ASSERT(AreEqual, v8::get<2>(t), 30);
        }

        SECTION("v9::tuple tests")
        {
            v9::tuple<> v9_empty;

            auto t = v9::make_tuple(1, 2, 3);

            ASSERT(AreEqual, v9::get<0>(t), 1);
            ASSERT(AreEqual, v9::get<1>(t), 2);
            ASSERT(AreEqual, v9::get<2>(t), 3);

            v9::set<0>(t, 10);
            v9::set<1>(t, 20);
            v9::set<2>(t, 30);

            ASSERT(AreEqual, v9::get<0>(t), 10);
            ASSERT(AreEqual, v9::get<1>(t), 20);
            ASSERT(AreEqual, v9::get<2>(t), 30);
        }
    }
}
