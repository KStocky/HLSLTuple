#pragma once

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
    struct tuple_element;

    template<uint Index, typename T, typename... InOtherTypes>
    struct tuple_element<Index, tuple<T, InOtherTypes...>> : tuple_element<Index - 1, tuple<InOtherTypes...>>
    {
    };

    template<typename T, typename... InOtherTypes>
    struct tuple_element<0, tuple<T, InOtherTypes...>>
    {
        using type = T;
        using tuple_type = tuple<T, InOtherTypes...>;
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
}
