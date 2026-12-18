#pragma once

#include "/Test/TTL/type_traits.hlsli"

namespace v6
{
    struct empty{};

    template<typename T, typename TupleImplType>
    struct tuple_impl : TupleImplType
    {
        T val;
    };

    template<typename T>
    struct tuple_impl<T, empty>
    {
        T val;
    };

    template<typename TupleImplType, typename... InTypes>
    struct build_tuple_impl;

    template<typename TupleImplType>
    struct build_tuple_impl<TupleImplType>
    {
        using type = TupleImplType;
    };

    template<typename TupleImplType, typename T, typename... InOtherTypes>
    struct build_tuple_impl<TupleImplType, T, InOtherTypes...>
        : build_tuple_impl<tuple_impl<T, TupleImplType>, InOtherTypes...>
    {
    };

    template<typename... InTypes>
    struct tuple : build_tuple_impl<empty, InTypes...>::type
    {
    };

    template<uint Index, typename TupleImplType>
    struct tuple_impl_element;

    template<uint Index, typename T, typename TupleImplType>
    struct tuple_impl_element<Index, tuple_impl<T, TupleImplType>> 
        : tuple_impl_element<Index - 1, TupleImplType>
    {
    };

    template<typename T, typename TupleImplType>
    struct tuple_impl_element<0, tuple_impl<T, TupleImplType>>
    {
        using type = T;
        using tuple_type = tuple_impl<T, TupleImplType>;
    };

    template<uint Index, typename InTupleType>
    struct tuple_element;

    template<uint Index, typename T, typename... InOtherTypes>
    struct tuple_element<Index, tuple<T, InOtherTypes...>>
    {
        using impl_type = tuple_impl_element<
                            sizeof...(InOtherTypes) - Index, 
                            typename build_tuple_impl<empty, T, InOtherTypes...>::type
                          >;
        using type = typename impl_type::type;
        using tuple_type = typename impl_type::tuple_type;
    };

    template<uint Index, typename... InTypes>
    struct tuple_element<Index, const tuple<InTypes...>> : tuple_element<Index, tuple<InTypes...>>
    {
    };

    template<typename TupleType>
    struct tuple_size;

    template<typename... InTypes>
    struct tuple_size<tuple<InTypes...>> : ttl::integral_constant<uint, sizeof...(InTypes)>{};

    template<typename... InTypes>
    struct tuple_size<const tuple<InTypes...>> : ttl::integral_constant<uint, sizeof...(InTypes)>{};

    template<typename TupleType>
    static const uint tuple_size_v = tuple_size<TupleType>::value;

    template<uint Index, typename... InTypes>
    auto get(const tuple<InTypes...> InTuple)
    {
        using tuple_type = typename tuple_element<Index, tuple<InTypes...>>::tuple_type;
        return InTuple.tuple_type::val;
    }

    template<uint Index, typename T, typename... InTypes>
    void set(inout tuple<InTypes...> InOutTuple, const T InValue)
    {
        using tuple_type = typename tuple_element<Index, tuple<InTypes...>>::tuple_type;
        InOutTuple.tuple_type::val = InValue;
    }

    template<typename... InTypes>
    auto make_tuple(InTypes... InArgs)
    {
        const tuple<InTypes...> ret = {InArgs...};    
        return ret;
    }

    static_assert(ttl::is_same_v<tuple_element<0, tuple<int, float, bool>>::type, int>);
    static_assert(ttl::is_same_v<tuple_element<1, tuple<int, float, bool>>::type, float>);
    static_assert(ttl::is_same_v<tuple_element<2, tuple<int, float, bool>>::type, bool>);

    static_assert(ttl::is_same_v<tuple_element<0, const tuple<int, float, bool>>::type, int>);
    static_assert(ttl::is_same_v<tuple_element<1, const tuple<int, float, bool>>::type, float>);
    static_assert(ttl::is_same_v<tuple_element<2, const tuple<int, float, bool>>::type, bool>);

    static_assert(ttl::is_same_v<__decltype(get<0>(ttl::declval<tuple<int, float, bool>>())), int>);
    static_assert(ttl::is_same_v<__decltype(get<1>(ttl::declval<tuple<int, float, bool>>())), float>);
    static_assert(ttl::is_same_v<__decltype(get<2>(ttl::declval<tuple<int, float, bool>>())), bool>);

    static_assert(tuple_size_v<tuple<int, float, bool>> == 3);
    static_assert(tuple_size_v<tuple<int>> == 1);
}
