#pragma once

#include "/Test/TTL/type_traits.hlsli"

namespace v5
{
    struct empty{};

    template<uint Index, typename T, typename TupleImplType>
    struct tuple_impl : TupleImplType
    {
        T val;

        using TupleImplType::get_type;

        static tuple_impl get_type(ttl::integral_constant<uint, Index>);
    };

    template<typename T>
    struct tuple_impl<0, T, empty>
    {
        T val;

        static tuple_impl get_type(ttl::integral_constant<uint, 0>);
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
        using tuple_type = __decltype(tuple<InTypes...>::get_type((ttl::integral_constant<uint, Index>)0));
        return InTuple.tuple_type::val;
    }

    template<uint Index, typename T, typename... InTypes>
    void set(inout tuple<InTypes...> InOutTuple, const T InValue)
    {
        using tuple_type = __decltype(tuple<InTypes...>::get_type((ttl::integral_constant<uint, Index>)0));
        InOutTuple.tuple_type::val = InValue;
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
}
