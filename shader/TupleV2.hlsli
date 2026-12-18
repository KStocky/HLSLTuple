#pragma once

#include "/Test/TTL/type_traits.hlsli"

namespace v2
{
    template<typename... Ts>
    struct type_list{};

    template<uint Index, typename InTypeListType>
    struct type_list_elemment;

    template<uint Index, typename T, typename... InOtherTypes>
    struct type_list_elemment<Index, type_list<T, InOtherTypes...>> : type_list_elemment<Index - 1, type_list<InOtherTypes...>>
    {
    };

    template<typename T, typename... InOtherTypes>
    struct type_list_elemment<0, type_list<T, InOtherTypes...>>
    {
        using type = T;
        using type_list_type = type_list<T, InOtherTypes...>;
    };

    template<uint Index, typename TypeListType, typename... RemainingTypes>
    struct indexed_type_list_elem;

    template<uint Index, typename T, typename... InOtherTypes, typename... RemainingTypes>
    struct indexed_type_list_elem<Index, type_list<InOtherTypes...>, T, RemainingTypes...> 
        : indexed_type_list_elem<Index + 1, type_list<InOtherTypes...>, RemainingTypes...>
    {
        using base = indexed_type_list_elem<Index + 1, type_list<InOtherTypes...>, RemainingTypes...>;
        
        using base::get;

        static T get(ttl::integral_constant<uint, Index>);
    };

    template<typename T, typename... InOtherTypes>
    struct indexed_type_list_elem<sizeof...(InOtherTypes) - 1, type_list<InOtherTypes...>, T>
    {
        static T get(ttl::integral_constant<uint, sizeof...(InOtherTypes) - 1>);
    };

    template<typename... InTypes>
    struct indexed_type_list
        : indexed_type_list_elem<0, type_list<InTypes...>, InTypes...>
    {
    };

    template<uint Index, typename TypeList>
    struct tuple_impl;

    template<uint Index, typename... InOtherTypes>
    struct tuple_impl<Index, type_list<InOtherTypes...>> 
        : tuple_impl<Index - 1, type_list<InOtherTypes...>>
    {
        using type = __decltype(indexed_type_list<InOtherTypes...>::get((ttl::integral_constant<uint, Index>)0));
        type val;
    };

    template<typename... InOtherTypes>
    struct tuple_impl<0, type_list<InOtherTypes...>>
    {
        using type = __decltype(indexed_type_list<InOtherTypes...>::get((ttl::integral_constant<uint, 0>)0));
        type val;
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

    template<uint Index, typename... InOtherTypes>
    struct tuple_element<Index, tuple<InOtherTypes...>>
    {
        using type = typename tuple_impl<Index, type_list<InOtherTypes...>>::type;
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
