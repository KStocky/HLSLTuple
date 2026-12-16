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

    static_assert(ttl::is_same_v<tuple_element<0, tuple<int, float, bool>>::type, int>);
    static_assert(ttl::is_same_v<tuple_element<1, tuple<int, float, bool>>::type, float>);
    static_assert(ttl::is_same_v<tuple_element<2, tuple<int, float, bool>>::type, bool>);

    static_assert(ttl::is_same_v<__decltype(get<0>(ttl::declval<tuple<int, float, bool>>())), int>);
    static_assert(ttl::is_same_v<__decltype(get<1>(ttl::declval<tuple<int, float, bool>>())), float>);
    static_assert(ttl::is_same_v<__decltype(get<2>(ttl::declval<tuple<int, float, bool>>())), bool>);
}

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
    struct tuple : tuple_impl<sizeof...(InTypes) - 1, type_list<InTypes...>>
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

    static_assert(ttl::is_same_v<tuple_element<0, tuple<int, float, bool>>::type, int>);
    static_assert(ttl::is_same_v<tuple_element<1, tuple<int, float, bool>>::type, float>);
    static_assert(ttl::is_same_v<tuple_element<2, tuple<int, float, bool>>::type, bool>);

    static_assert(ttl::is_same_v<__decltype(get<0>(ttl::declval<tuple<int, float, bool>>())), int>);
    static_assert(ttl::is_same_v<__decltype(get<1>(ttl::declval<tuple<int, float, bool>>())), float>);
    static_assert(ttl::is_same_v<__decltype(get<2>(ttl::declval<tuple<int, float, bool>>())), bool>);
}

namespace v3
{
    struct empty{};

    template<typename T, typename TupleImplType>
    struct tuple_impl : TupleImplType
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

    static_assert(ttl::is_same_v<tuple_element<0, tuple<int, float, bool>>::type, int>);
    static_assert(ttl::is_same_v<tuple_element<1, tuple<int, float, bool>>::type, float>);
    static_assert(ttl::is_same_v<tuple_element<2, tuple<int, float, bool>>::type, bool>);

    static_assert(ttl::is_same_v<__decltype(get<0>(ttl::declval<tuple<int, float, bool>>())), int>);
    static_assert(ttl::is_same_v<__decltype(get<1>(ttl::declval<tuple<int, float, bool>>())), float>);
    static_assert(ttl::is_same_v<__decltype(get<2>(ttl::declval<tuple<int, float, bool>>())), bool>);
}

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

    template<uint Index, typename InTupleType>
    struct tuple_element;

    template<uint Index, typename... InTypes>
    struct tuple_element<Index, tuple<InTypes...>>
    {
        using type = __decltype(get<Index>((tuple<InTypes...>)0));
    };

    static_assert(ttl::is_same_v<tuple_element<0, tuple<int, float, bool>>::type, int>);
    static_assert(ttl::is_same_v<tuple_element<1, tuple<int, float, bool>>::type, float>);
    static_assert(ttl::is_same_v<tuple_element<2, tuple<int, float, bool>>::type, bool>);

    static_assert(ttl::is_same_v<__decltype(get<0>(ttl::declval<tuple<int, float, bool>>())), int>);
    static_assert(ttl::is_same_v<__decltype(get<1>(ttl::declval<tuple<int, float, bool>>())), float>);
    static_assert(ttl::is_same_v<__decltype(get<2>(ttl::declval<tuple<int, float, bool>>())), bool>);
}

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

    template<uint Index, typename InTupleType>
    struct tuple_element;

    template<uint Index, typename... InTypes>
    struct tuple_element<Index, tuple<InTypes...>>
    {
        using type = __decltype(get<Index>((tuple<InTypes...>)0));
    };

    static_assert(ttl::is_same_v<tuple_element<0, tuple<int, float, bool>>::type, int>);
    static_assert(ttl::is_same_v<tuple_element<1, tuple<int, float, bool>>::type, float>);
    static_assert(ttl::is_same_v<tuple_element<2, tuple<int, float, bool>>::type, bool>);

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
    }
}
