#include "/Test/STF/ShaderTestFramework.hlsli"
#include "/Test/TTL/type_traits.hlsli"

namespace v1
{
    template<typename... InTypes>
    struct tuple
    {
    };

    template<typename T, typename... InOtherTypes>
    struct tuple<T, InOtherTypes...> : tuple<InOtherTypes...>
    {
        T val;
    };

    template<uint Index, typename InTupleType>
    struct tuple_elemment;

    template<uint Index, typename T, typename... InOtherTypes>
    struct tuple_elemment<Index, tuple<T, InOtherTypes...>> : tuple_elemment<Index - 1, tuple<InOtherTypes...>>
    {
    };

    template<typename T, typename... InOtherTypes>
    struct tuple_elemment<0, tuple<T, InOtherTypes...>>
    {
        using type = T;
        using tuple_type = tuple<T, InOtherTypes...>;
    };

    template<uint Index, typename... InTypes>
    auto get(const tuple<InTypes...> InTuple)
    {
        using tuple_type = typename tuple_elemment<Index, tuple<InTypes...>>::tuple_type;
        return InTuple.tuple_type::val;
    }

    static_assert(ttl::is_same_v<tuple_elemment<0, tuple<int, float, bool>>::type, int>);
    static_assert(ttl::is_same_v<tuple_elemment<1, tuple<int, float, bool>>::type, float>);
    static_assert(ttl::is_same_v<tuple_elemment<2, tuple<int, float, bool>>::type, bool>);

    static_assert(ttl::is_same_v<__decltype(get<0>(ttl::declval<tuple<int, float, bool>>())), int>);
    static_assert(ttl::is_same_v<__decltype(get<1>(ttl::declval<tuple<int, float, bool>>())), float>);
    static_assert(ttl::is_same_v<__decltype(get<2>(ttl::declval<tuple<int, float, bool>>())), bool>);
}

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
        }
    }
}
