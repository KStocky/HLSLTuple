#include "/Test/STF/ShaderTestFramework.hlsli"
#include "/Test/TTL/type_traits.hlsli"

namespace a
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
    struct tuple_elemment<Index, tuple<T, InOtherTypes...>>
    {
        using type = typename tuple_elemment<Index - 1, tuple<InOtherTypes...>>::type;
        using tuple_type = tuple<InOtherTypes...>;
    };

    template<typename T, typename... InOtherTypes>
    struct tuple_elemment<0, tuple<T, InOtherTypes...>>
    {
        using type = T;
        using tuple_type = tuple<T, InOtherTypes...>;
    };
}

static_assert(ttl::is_same_v<a::tuple_elemment<0, a::tuple<int, float, bool>>::type, int>);
static_assert(ttl::is_same_v<a::tuple_elemment<1, a::tuple<int, float, bool>>::type, float>);
static_assert(ttl::is_same_v<a::tuple_elemment<2, a::tuple<int, float, bool>>::type, bool>);




[numthreads(1, 1, 1)]
void TupleTest()
{
    ASSERT(AreEqual, 42, 42);
}
