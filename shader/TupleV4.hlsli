#pragma once

#include "/Test/TTL/type_traits.hlsli"

namespace v4
{
    struct empty{};

    template<uint Index, typename T, typename TupleImplType>
    struct tuple_impl : TupleImplType
    {
        T val;

        using TupleImplType::get_impl;
        using TupleImplType::set_impl;

        T get_impl(ttl::integral_constant<uint, Index>) const 
        {
            return val;
        }

        void set_impl(ttl::integral_constant<uint, Index>, const T InValue)
        {
            val = InValue;
        }
    };

    template<typename T>
    struct tuple_impl<0, T, empty>
    {
        T val;

        T get_impl(ttl::integral_constant<uint, 0>) const 
        {
            return val;
        }

        void set_impl(ttl::integral_constant<uint, 0>, const T InValue)
        {
            val = InValue;
        }
    };

    template<uint Index, typename TupleImplType, typename... InTypes>
    struct build_tuple_impl;

    template<uint Index, typename TupleImplType>
    struct build_tuple_impl<Index, TupleImplType>
    {
        using type = TupleImplType;
    };

    template<uint Index, typename TupleImplType, typename T, typename... InOtherTypes>
    struct build_tuple_impl<Index, TupleImplType, T, InOtherTypes...>
        : build_tuple_impl<Index + 1, tuple_impl<Index, T, TupleImplType>, InOtherTypes...>
    {
    };

    template<typename... InTypes>
    struct tuple : build_tuple_impl<0, empty, InTypes...>::type
    {
    };

    template<uint Index, typename... InTypes>
    auto get(const tuple<InTypes...> InTuple)
    {
        return InTuple.template get_impl((ttl::integral_constant<uint, Index>)0);
    }

    template<uint Index, typename T, typename... InTypes>
    void set(inout tuple<InTypes...> InOutTuple, const T InValue)
    {
        InOutTuple.template set_impl((ttl::integral_constant<uint, Index>)0, InValue);
    }

    template<typename... InTypes>
    auto make_tuple(InTypes... InArgs)
    {
        const tuple<InTypes...> ret = {InArgs...};    
        return ret;
    }

    template<uint Index, typename InTupleType>
    struct tuple_element;

    template<uint Index, typename... InTypes>
    struct tuple_element<Index, tuple<InTypes...>>
    {
        using type = __decltype(get<Index>((tuple<InTypes...>)0));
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
