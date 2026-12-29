#pragma once

#include "/Test/TTL/type_traits.hlsli"

namespace v8
{
    template<typename... Ts>
    struct type_list{};

    template<uint Index, typename InTupleType>
    struct type_list_element;

    template<uint Index, typename T, typename... InOtherTypes>
    struct type_list_element<Index, type_list<T, InOtherTypes...>> : type_list_element<Index - 1, type_list<InOtherTypes...>>
    {
    };

    template<typename T, typename... InOtherTypes>
    struct type_list_element<0, type_list<T, InOtherTypes...>>
    {
        using type = T;
        using type_list_type = type_list<T, InOtherTypes...>;
    };

    template<uint Index, typename TypeList>
    struct tuple_impl;

    template<uint Index, typename... InTypes>
    struct tuple_impl<Index, type_list<InTypes...>> 
        : tuple_impl<Index - 1, type_list<InTypes...>>
    {
        using type = typename type_list_element<Index, type_list<InTypes...>>::type;
        type val;
    };

    template<typename T, typename... InOtherTypes>
    struct tuple_impl<0, type_list<T, InOtherTypes...>>
    {
        T val;
    };

    template<typename... InTypes>
    struct tuple
    {
    };

    template<typename T, typename... InTypes>
    struct tuple<T, InTypes...> : tuple_impl<sizeof...(InTypes), type_list<T, InTypes...>>
    {
    };

    template<uint Index, typename InTupleType>
    struct tuple_element;

    template<uint Index, typename... InTypes>
    struct tuple_element<Index, tuple<InTypes...>>
    {
        using type = typename type_list_element<Index, type_list<InTypes...>>::type;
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
        using tuple_type = tuple_impl<Index, type_list<InTypes...>>;
        return InTuple.tuple_type::val;
    }

    template<uint Index, typename T, typename... InTypes>
    void set(inout tuple<InTypes...> InOutTuple, const T InValue)
    {
        using tuple_type = tuple_impl<Index, type_list<InTypes...>>;
        InOutTuple.tuple_type::val = InValue;
    }

    template<typename... InTypes>
    auto make_tuple(InTypes... InArgs)
    {
        const tuple<InTypes...> ret = {InArgs...};    
        return ret;
    }
}
