-- Software Foundations in Lean, student edition (Apache-2.0).
-- Project-local imports adapted from the Penn distribution.
-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
import SoftwareFoundation.«02_PLF».ch08_StlcProp
import SoftwareFoundation.«02_PLF».Support.LF.CustomTactics

import SoftwareFoundation.«02_PLF».Support.SFLCompat

--  # MoreStlc: More on the Simply Typed Lambda-Calculus
-- # MoreStlc: 단순 타입 람다 계산의 확장

--  ## Simple Extensions to STLC
-- ## STLC에 기본 기능 추가하기

--  The simply typed lambda-calculus has a rich enough structure to make
--  its theoretical properties interesting, but it is not much of a
--  programming language!
-- 단순 타입 람다 계산은 이론적 성질을 살펴보기에 충분히 풍부한 구조를 갖췄지만, 프로그래밍 언어로
-- 쓰기에는 기능이 빈약하다.
--
--  In this chapter, we begin to close the gap with real-world languages by
--  introducing a number of familiar features that have straightforward
--  treatments at the level of typing.
-- 이 장에서는 실제 언어에서 익숙하게 쓰는 기능 가운데 타입 규칙을 비교적 간단하게 정의할 수 있는
-- 것부터 추가한다.

--  ### Numbers
-- ### 수

--  As we saw in the `StlcExtended` exercises at the end of the StlcProp
--  chapter, adding types, constants, and primitive operations for natural
--  numbers is easy — basically just a matter of combining the Types and
--  Stlc chapters. Adding more realistic numeric types like machine
--  integers and floats is also straightforward, though of course the
--  specifications of the numeric primitives become more fiddly.
-- StlcProp 장 끝의 `StlcExtended` 연습문제에서 보았듯이, 자연수 타입과 상수, 기본 연산을
-- 추가하려면 Types 장과 Stlc 장에서 다룬 내용을 결합하면 된다. 기계 정수나 부동소수점 수처럼 실제
-- 언어에서 쓰는 수 타입도 비슷하게 추가할 수 있다. 다만 기본 연산의 동작을 명세할 때는 더 많은
-- 세부 사항을 다뤄야 한다.
--
--  When writing a complex expression, it is useful to be able to give
--  names to some of its subexpressions to avoid repetition and increase
--  readability. Most languages provide one or more ways of doing this. In
--  OCaml and Haskell, for example, we can write `let x = t₁ in t₂` to mean
--  "reduce the expression `t₁` to a value and bind the name `x` to this
--  value while reducing `t₂`."
-- 복잡한 식을 쓸 때 부분식에 이름을 붙이면 같은 식을 반복하지 않아도 되고 코드를 읽기도 쉽다.
-- 대부분의 언어가 이를 지원한다. 예를 들어 OCaml과 Haskell에서 쓰는 `let x = t₁ in t₂`는 “식 `t₁`을
-- 값으로 환원하고, `t₂`를 환원하는 동안 이름 `x`를 그 값에 바인딩한다”는 뜻을 나타낼 수 있다.
--
--  Our `let`-binder follows OCaml in choosing a standard *call-by-value*
--  evaluation order, where the `let`-bound term must be fully reduced
--  before reduction of the `let`-body can begin. The typing rule `let`
--  tells us that the type of a `let` can be calculated by calculating the
--  type of the `let`-bound term, extending the context with a binding with
--  this type, and in this enriched context calculating the type of the
--  body (which is then the type of the whole `let` expression).
-- 여기서 `let`은 OCaml처럼 *값에 의한 호출* 순서로 평가한다. 바인딩할 항을 값까지 환원한 다음에야
-- 본문을 환원하기 시작한다. 타입 규칙 `let`도 비슷한 순서로 읽을 수 있다. 먼저 바인딩할 항의
-- 타입을 구하고, 그 타입을 갖는 바인딩을 문맥에 추가한다. 이 문맥에서 구한 본문의 타입이 `let` 식
-- 전체의 타입이다.
--
--  At this point in the book, it's probably easier simply to look at the
--  rules defining this new feature than to wade through a lot of English
--  text conveying the same information. Here they are:
-- 여기까지 읽었다면 긴 설명보다 새 기능을 정의하는 규칙을 직접 보는 편이 더 쉬울 것이다.
--
--  Syntax:
-- 구문

--  t ::= ...
--      | let x = t in t    (let-binding)

--  Reduction:
-- 환원
--
--                    t₁ ⟶ t₁'
--      ------------------------------------  (let₁)
--      let x = t₁ in t₂ ⟶ let x = t₁' in t₂
--
--                 v₁.IsValue
--      -------------------------------       (letValue)
--      let x = v₁ in t₂ ⟶ [x := v₁] t₂
--
--  Typing:
-- 타입 규칙
--
--             Γ ⊢ t₁ ⦂ τ₁
--        x ↦ τ₁ ; Γ ⊢ t₂ ⦂ τ₂
--      -------------------------  (let)
--      Γ ⊢ let x = t₁ in t₂ ⦂ τ₂

--  ### Pairs
-- ### 쌍

--  Our functional programming examples in Lean have made frequent use of
--  *pairs* of values. The type of such a pair is called a *product type*.
-- 지금까지 살펴본 Lean 함수형 프로그래밍 예제에서는 두 값을 묶은 *쌍*을 자주 사용했다. 이런 쌍의
-- 타입을 *곱 타입*이라고 한다.
--
--  The formalization of pairs is almost too simple to be worth discussing.
--  However, let's look briefly at the various parts of the definition to
--  emphasize the common pattern.
-- 쌍을 형식화하는 방법은 간단하다. 앞으로도 반복해서 쓸 정의 방식을 익히기 위해 각 부분을
-- 살펴보자.
--
--  In Lean, there are two ways of extracting the components of a pair:
--  *pattern matching* and the projection operators `fst` and `snd`. We'll
--  do our pairs the latter way. For example, here's how we'd write a
--  function that takes a pair of numbers and returns the pair of their sum
--  and difference:
-- Lean에서는 *패턴 매칭*이나 사영 연산자 `fst`, `snd`로 쌍의 각 성분을 꺼낼 수 있다. 여기서는 사영
-- 연산자를 사용한다. 예를 들어 두 수의 쌍을 받아 그 합과 차를 쌍으로 반환하는 함수는 다음처럼
-- 쓴다.
--
--      λX : Nat × Nat.
--         let Sum = fst X + snd X in
--         let Diff = fst X - snd X in
--         (Sum, Diff)
--
--  Adding pairs to the simply typed lambda-calculus, then, involves adding
--  two new forms of term — pairing, written `(t₁,t₂)`, and projection,
--  written `fst t` for the first projection from `t` and `snd t` for the
--  second projection — plus one new type constructor, `τ₁ × τ₂`, called
--  the *product* of `τ₁` and `τ₂`.
-- 단순 타입 람다 계산에 쌍을 도입하려면 새 항 형식 두 가지가 필요하다. `(t₁,t₂)`는 두 항을 쌍으로
-- 묶고, 사영 `fst t`와 `snd t`는 각각 `t`의 첫째와 둘째 성분을 꺼낸다. 새 타입 생성자 `τ₁ × τ₂`는
-- `τ₁`과 `τ₂`의 *곱*이라고 한다.
--
--  We present a grammar with these changes to terms `t` and types `τ`
--  below. Along with these, we also present a change to the definition of
--  *values*, characterized as a grammar on the metavariable `v`. Think of
--  this not as a real, separate syntactic category from terms `t`, but
--  rather as a grammar-based presentation of `IsValue`, which makes the
--  rules a bit more intuitive. We say more about this below.
-- 아래 문법에는 항 `t`와 타입 `τ`에 추가한 형식이 들어 있다. *값*의 정의에서 달라진 부분은
-- 메타변수 `v`의 문법으로 나타냈다. `v`는 항 `t`와 구별되는 별도의 구문 범주라기보다, 규칙을
-- 직관적으로 읽도록 `IsValue`를 문법으로 표현한 것이다. 이 표기 관례는 아래에서 다시 살펴본다.
--
--  Syntax:
-- 구문

--  t ::= ...
--      | ( t , t )    (pair)
--      | fst t        (first projection)
--      | snd t        (second projection)
--  v ::= ...
--      | ( v , v )    (pair value)
--  τ ::= ...
--      | τ × τ        (product type)

--  For reduction, we need several new rules specifying how pairs and
--  projection behave.
-- 쌍과 사영을 어떻게 환원할지 정하려면 몇 가지 규칙이 더 필요하다.
--
--           t₁ ⟶ t₁'
--      ------------------  (pair₁)
--      (t₁,t₂) ⟶ (t₁',t₂)
--
--           v₁.IsValue
--           t₂ ⟶ t₂'
--      ------------------  (pair₂)
--      (v₁,t₂) ⟶ (v₁,t₂')
--
--            t ⟶ t'
--        --------------    (fst₁)
--        fst t ⟶ fst t'
--
--          v₁.IsValue
--          v₂.IsValue
--       ----------------   (fstPair)
--       fst (v₁,v₂) ⟶ v₁
--
--            t ⟶ t'
--        --------------    (snd₁)
--        snd t ⟶ snd t'
--
--          v₁.IsValue
--          v₂.IsValue
--       ----------------   (sndPair)
--       snd (v₁,v₂) ⟶ v₂
--
--  Rules `fstPair` and `sndPair` say that, when a fully reduced pair meets
--  a first or second projection, the result is the appropriate component.
--  The congruence rules `fst₁` and `snd₁` allow reduction to proceed under
--  projections, when the term being projected from has not yet been fully
--  reduced. `pair₁` and `pair₂` reduce the parts of pairs: first the left
--  part, and then — when a value appears on the left — the right part. The
--  ordering arising from the use of the metavariables `v` and `t` in these
--  rules enforces a left-to-right evaluation strategy for pairs. We've
--  also added a clause to the definition of values, above, specifying that
--  `(v₁,v₂)` is a value. The fact that the components of a pair value must
--  themselves be values ensures that a pair passed as an argument to a
--  function will be fully reduced before the function body starts
--  executing.
-- `fstPair`와 `sndPair` 규칙은 환원이 끝난 쌍에 사영을 적용하면 해당 성분이 나온다는 뜻이다. 합동
-- 규칙 `fst₁`과 `snd₁`은 사영 대상이 아직 값이 아닐 때 그 항을 먼저 환원하도록 한다. 쌍 자체는
-- `pair₁`로 왼쪽 성분을 환원하고, 왼쪽이 값이 된 뒤에 `pair₂`로 오른쪽 성분을 환원한다. 규칙에서
-- 메타변수 `v`와 `t`를 구별해 쓴 덕분에 평가 순서가 왼쪽에서 오른쪽으로 정해진다. 위의 값 정의에는
-- `(v₁,v₂)`도 값이라는 절을 추가했다. 쌍이 값이려면 두 성분이 모두 값이어야 하므로, 쌍을 함수의
-- 인자로 넘기면 함수 본문을 실행하기 전에 두 성분의 환원이 끝난다.
--
--  About values `v`: As noted above, `v` is written as its own set of BNF
--  productions, but the convention is that any occurrence of `v` in an
--  inference rule stands for a term `t` such that `t.IsValue` holds. Many
--  presentations, such as those in other textbooks and scientific papers,
--  rely on this convention alone, leaving the `v.IsValue` premises out of
--  the rules entirely; we include them anyway, for clarity. A reader who
--  misunderstands our grammar convention would be confused about
--  statements such as `snd (v₁,v₂) ⟶ v₂` (in the conclusion of rule
--  `sndPair`) since the `⟶` relation applies to terms `t` and not
--  (syntactic) values `v`. Since readers of this text are learning
--  semantics for the first time, to avoid this confusion we use the
--  grammar `v` to be suggestive, but specify `v.IsValue` directly to
--  emphasize that `v` is indeed a term. This approach also makes the
--  informal rules map more closely to their Lean formalization below.
-- 값 `v`의 표기를 조금 더 살펴보자. 위에서는 `v`를 별도의 BNF 생성 규칙으로 적었지만, 추론 규칙에
-- 등장하는 `v`는 `t.IsValue`가 성립하는 항 `t`를 가리킨다. 다른 교재나 논문에서는 이 관례에 따라
-- 전제 `v.IsValue`를 생략하기도 한다. 여기서는 의미를 분명히 하려고 전제를 적는다. 예를 들어
-- `sndPair`의 결론인 `snd (v₁,v₂) ⟶ v₂`를 보자. `⟶`는 항 `t` 사이의 관계이므로 `v`를 별도의 구문
-- 범주로 해석하면 이 결론을 이해하기 어렵다. 의미론을 처음 배우는 독자를 위해 `v`의 문법으로 값의
-- 형태를 보여 주면서도 `v.IsValue`를 명시해 `v` 역시 항이라는 점을 드러냈다. 이렇게 하면 아래 Lean
-- 형식화와 비형식적인 규칙을 대응시켜 읽기도 쉽다.
--
--  The typing rules for pairs and projections are straightforward.
-- 쌍과 사영의 타입 규칙은 간단하다.
--
--           Γ ⊢ t₁ ⦂ τ₁
--           Γ ⊢ t₂ ⦂ τ₂
--      ----------------------  (pair)
--      Γ ⊢ (t₁, t₂) ⦂ τ₁ × τ₂
--
--         Γ ⊢ t ⦂ τ₁ × τ₂
--         ---------------      (fst)
--         Γ ⊢ fst t ⦂ τ₁
--
--         Γ ⊢ t ⦂ τ₁ × τ₂
--         ---------------      (snd)
--         Γ ⊢ snd t ⦂ τ₂
--
--  `pair` says that `(t₁, t₂)` has type `τ₁ × τ₂` if `t₁` has type `τ₁`
--  and `t₂` has type `τ₂`. Conversely, `fst` and `snd` tell us that, if
--  `t` has a product type `τ₁ × τ₂` (i.e., if it will reduce to a pair),
--  then the types of the projections from this pair are `τ₁` and `τ₂`.
-- `pair` 규칙에 따르면 `t₁`의 타입이 `τ₁`이고 `t₂`의 타입이 `τ₂`이면 `(t₁, t₂)`의 타입은 `τ₁ × τ₂`다.
-- 반대로 `fst`와 `snd` 규칙은 `t`의 타입이 곱 타입 `τ₁ × τ₂`, 즉 `t`가 쌍으로 환원되는 경우 두
-- 사영의 타입이 각각 `τ₁`, `τ₂`라고 말한다.

--  ### Unit
-- ### 단위 타입

--  Another handy base type is the singleton type `Unit`.
-- 원소가 하나뿐인 `Unit`도 유용한 기본 타입이다.
--
--  It has a single element — the term constant `unit` (with a small `u`) —
--  and a typing rule making `unit` an element of `Unit`. We also add
--  `unit` to the set of possible values — indeed, `unit` is the *only*
--  possible result of reducing an expression of type `Unit`.
-- `Unit`에는 소문자 `u`로 시작하는 항 상수 `unit` 하나만 값으로 들어 있다. 타입 규칙은 `unit`의
-- 타입을 `Unit`으로 정한다. 값의 정의에도 `unit`을 추가한다. 타입이 `Unit`인 식을 끝까지 환원하면
-- 얻을 수 있는 결과는 `unit`뿐이다.
--
--  Syntax:
-- 구문

--  t ::= ...
--      | unit    (unit)
--  v ::= ...
--      | unit    (unit value)
--  τ ::= ...
--      | Unit    (unit type)

--  Typing:
-- 타입 규칙
--
--      ---------------  (unit)
--      Γ ⊢ unit ⦂ Unit
--
--  It may seem a little strange to bother defining a type that has just
--  one element — after all, wouldn't every computation living in such a
--  type be trivial?
-- 원소가 하나뿐인 타입을 굳이 정의하는 것이 이상해 보일 수도 있다. 그런 타입에서는 어떤 계산을
-- 해도 결과가 뻔하지 않을까?
--
--  This is a fair question, and indeed in the STLC the `Unit` type is not
--  especially critical (though we'll see two uses for it below). Where
--  `Unit` really comes in handy is in richer languages with *side effects*
--  — e.g., assignment statements that mutate variables or pointers,
--  exceptions and other sorts of nonlocal control structures, etc. In such
--  languages, it is convenient to have a type for the (trivial) result of
--  an expression that is evaluated only for its effect.
-- 타당한 의문이다. STLC에서는 `Unit`의 비중이 크지 않다. 그래도 아래에서 쓰임새 두 가지를
-- 살펴본다. `Unit`이 특히 유용한 곳은 *부수 효과*가 있는 더 풍부한 언어다. 예를 들어 변수나
-- 포인터가 가리키는 값을 바꾸는 대입문, 예외를 비롯해 실행 흐름을 다른 곳으로 옮기는 제어 구조가
-- 있다. 이런 언어에서는 효과를 일으키려고 평가하는 식에도 형식적인 결과를 나타낼 타입이 있으면
-- 편리하다.

--   ----------------------------------------

--  _Quiz:_

--  Is `unit` the only term of type `Unit`?
-- 타입이 `Unit`인 항은 `unit`뿐일까?
--
--  (A) Yes
-- (A) 그렇다
--
--  (B) No
-- (B) 아니다

--   ----------------------------------------

--  ### Sums
-- ### 합 타입

--  Many programs need to deal with values that can take two distinct
--  forms. For example, we might identify students in a university database
--  using *either* their name *or* their id number. A search function might
--  return *either* a matching value *or* an error code.
-- 많은 프로그램은 서로 다른 두 형태 가운데 하나를 취하는 값을 다룬다. 예를 들어 대학
-- 데이터베이스에서는 학생을 *이름*이나 *학번*으로 식별할 수 있다. 검색 함수는 *조건에 맞는 값*이나
-- *오류 코드*를 반환할 수 있다.
--
--  These are specific examples of a binary *sum type* (sometimes called a
--  *disjoint union*), which describes a set of values drawn from one of
--  two given types, e.g.:
-- 이들은 모두 이항 *합 타입*의 예다. *분리합*이라고도 부르는 합 타입은 주어진 두 타입 중 하나에서
-- 가져온 값들의 집합을 나타낸다. 예를 들어 다음과 같다.
--
--      Nat + Bool
--
--  We create elements of these types by *tagging* elements of the
--  component types. For example, if `n` is a `Nat` then `inl n` is an
--  element of `Nat + Bool`; similarly, if `b` is a `Bool` then `inr b` is
--  a `Nat + Bool`. The names of the tags `inl` and `inr` arise from
--  thinking of them as functions
-- 합 타입의 원소는 각 성분 타입의 원소에 *태그*를 붙여 만든다. 예를 들어 `n`의 타입이 `Nat`이면
-- `inl n`은 `Nat + Bool`의 원소이고, `b`의 타입이 `Bool`이면 `inr b`도 `Nat + Bool`의 원소다.
-- `inl`과 `inr`이라는 이름은 두 태그를 다음과 같은 함수로 보는 데서 왔다.
--
--      inl ⦂ Nat  → Nat + Bool
--      inr ⦂ Bool → Nat + Bool
--
--  that "inject" elements of `Nat` or `Bool` into the left and right
--  components of the sum type `Nat + Bool`. (But note that we don't
--  actually treat them as functions in the way we formalize them: `inl`
--  and `inr` are keywords, and `inl t` and `inr t` are primitive syntactic
--  forms, not function applications.)
-- 이 함수들은 `Nat`과 `Bool`의 원소를 각각 합 타입 `Nat + Bool`의 왼쪽과 오른쪽으로 ‘주입’한다.
-- 다만 실제 형식화에서 `inl`, `inr`은 키워드다. `inl t`와 `inr t`는 함수 적용과 구별되는 기본 구문
-- 형식이다.
--
--  In general, the elements of a type `τ₁ + τ₂` consist of the elements of
--  `τ₁` tagged with the token `inl`, plus the elements of `τ₂` tagged with
--  `inr`.
-- 일반적으로 타입 `τ₁ + τ₂`의 원소는 `τ₁`의 원소에 `inl`을 붙인 값과 `τ₂`의 원소에 `inr`을 붙인
-- 값으로 이루어진다.
--
--  As we've seen in Lean programming, one important use of sums is
--  signaling errors:
-- Lean으로 프로그래밍할 때 보았듯이 합 타입은 오류를 나타내는 데도 쓰인다.
--
--      Div ⦂ Nat → Nat → (Nat + Unit)
--      Div =
--        λX:Nat. λY:Nat.
--          if iszero Y then
--            inr unit
--          else
--            inl ...
--
--  The type `Nat + Unit` above is in fact isomorphic to `Option Nat` in
--  Lean - i.e., it's easy to write functions that translate back and
--  forth.
-- 위의 `Nat + Unit`은 Lean의 `Option Nat`과 동형이다. 두 타입의 값을 서로 변환하고 원래 값으로
-- 되돌리는 함수를 쉽게 작성할 수 있다.
--
--  To *use* elements of sum types, we introduce a `case` construct (a very
--  simplified form of Lean's `match`) to destruct them. For example, the
--  following procedure converts a `Nat + Bool` into a `Nat`:
-- 합 타입의 원소를 *사용*하려면 `case` 구문으로 값을 분해한다. `case`는 Lean의 `match`를 아주
-- 단순화한 형태다. 예를 들어 다음 프로시저는 `Nat + Bool` 값을 `Nat` 값으로 바꾼다.
--
--      GetNat ⦂ Nat + Bool → Nat
--      GetNat =
--        λX:Nat + Bool.
--          case X of
--            inl N => N
--          | inr B => if B then 1 else 0
--
--  More formally...
-- 이를 형식적으로 쓰면 다음과 같다.
--
--  Syntax:
-- 구문

--  t ::= ...
--      | inl τ t                              (tagging (left))
--      | inr τ t                              (tagging (right))
--      | case t of inl x => t | inr x => t    (case analysis)
--  v ::= ...
--      | inl τ v                              (tagged value (left))
--      | inr τ v                              (tagged value (right))
--  τ ::= ...
--      | τ + τ                                (sum type)

--  Reduction:
-- 환원
--
--                          t₁ ⟶ t₁'
--                   ----------------------                (inl)
--                   inl τ₂ t₁ ⟶ inl τ₂ t₁'
--
--                          t₂ ⟶ t₂'
--                   ----------------------                (inr)
--                   inr τ₁ t₂ ⟶ inr τ₁ t₂'
--
--                           t ⟶ t'
--           ---------------------------------------       (case)
--           case t of inl x₁ => t₁ | inr x₂ => t₂ ⟶
--           case t' of inl x₁ => t₁ | inr x₂ => t₂
--
--                       v₁.IsValue
--      -------------------------------------------------  (caseInl)
--      case (inl τ₂ v₁) of inl x₁ => t₁ | inr x₂ => t₂ ⟶
--                        [x₁ := v₁]t₁
--
--                       v₂.IsValue
--      -------------------------------------------------  (caseInr)
--      case (inr τ₁ v₂) of inl x₁ => t₁ | inr x₂ => t₂ ⟶
--                        [x₂ := v₂]t₂
--
--  Typing:
-- 타입 규칙
--
--                       Γ ⊢ t₁ ⦂ τ₁
--                 -----------------------              (inl)
--                 Γ ⊢ inl τ₂ t₁ ⦂ τ₁ + τ₂
--
--                       Γ ⊢ t₂ ⦂ τ₂
--                 -----------------------              (inr)
--                 Γ ⊢ inr τ₁ t₂ ⦂ τ₁ + τ₂
--
--                     Γ ⊢ t ⦂ τ₁ + τ₂
--                   x₁ ↦ τ₁; Γ ⊢ t₁ ⦂ τ₃
--                   x₂ ↦ τ₂; Γ ⊢ t₂ ⦂ τ₃
--      ----------------------------------------------  (case)
--      Γ ⊢ case t of inl x₁ => t₁ | inr x₂ => t₂ ⦂ τ₃
--
--  We use the type annotations on `inl` and `inr` to make the typing
--  relation deterministic (each term has at most one type), as we did for
--  functions.
-- 함수에서와 마찬가지로 `inl`과 `inr`에 타입을 명시해 타이핑 관계가 결정적이게 한다. 즉, 한 항에
-- 부여할 수 있는 타입은 많아야 하나다.
--
--  Without this extra information, the typing rule `inl`, for example,
--  would have to say that, once we have shown that `t₁` is an element of
--  type `τ₁`, we can derive that `inl t₁` is an element of `τ₁ + τ₂` for
--  *any* type `τ₂`. For example, we could derive both `inl 5 : Nat + Nat`
--  and `inl 5 : Nat + Bool` (and infinitely many other types). This
--  peculiarity (technically, a failure of uniqueness of types) would mean
--  that we cannot build a typechecking algorithm simply by "reading the
--  rules from bottom to top" as we could for all the other features seen
--  so far.
-- 이 정보가 없으면 `inl` 규칙은 다음과 같아야 한다. `t₁`이 `τ₁`의 원소임을 보였다면 *어떤* 타입
-- `τ₂`를 골라도 `inl t₁`이 `τ₁ + τ₂`의 원소라고 유도할 수 있다. 예를 들어 `inl 5 : Nat + Nat`과
-- `inl 5 : Nat + Bool`을 모두 유도할 수 있고, 이 밖에도 가능한 타입이 무한히 많다. 이렇게 타입의
-- 유일성이 깨지면 지금까지처럼 규칙을 아래에서 위로 읽는 것만으로는 타입 검사 알고리즘을 만들 수
-- 없다.
--
--  There are various ways to deal with this difficulty. One simple one —
--  which we've adopted here — forces the programmer to explicitly annotate
--  the "other side" of a sum type when performing an injection. This is a
--  bit heavy for programmers (so real languages adopt other solutions),
--  but it is easy to understand and formalize.
-- 이 문제를 해결하는 방법은 여러 가지다. 여기서는 주입할 때 프로그래머가 합 타입의 ‘반대쪽’ 타입을
-- 명시하게 한다. 코드를 쓰는 사람에게는 번거로워서 실제 언어에서는 다른 해법을 쓰지만, 이해하고
-- 형식화하기에는 간단하다.

--   ----------------------------------------

--  _Quiz:_

--  What does the following term step to (in one step)?
-- 다음 항을 한 단계 환원하면 무엇이 될까?
--
--            let F = λX : Nat + Bool.
--               case X of
--                 inl N => N + 3
--               | inr B => 0 in
--            F (inl Bool 4)
--
--          (A)  (λX : Nat + Bool.
--                  case X of
--                    inl N => N + 3
--                  | inr B => 0
--               ) (inl Bool 4)
--
--          (B) 7
--
--          (C)  case inl Bool 4 of
--                 inl N => N + 3
--               | inr B => 0
--
--          (D) F (inl Bool 4)

--   ----------------------------------------

--  _Quiz:_

--  What about this one?
-- 다음 항은 어떨까?
--
--        (λX : Nat + Bool.
--           case X of
--             inl N => N + 3
--           | inr B => 0
--        ) (inl Bool 4)
--
--         (A)  7
--
--         (B)  case inl Bool 4 of
--                inl N => N + 3
--              | inr B => 0
--
--         (C)  4 + 3

--   ----------------------------------------

--  _Quiz:_

--  What about this one?
-- 다음 항은 어떨까?
--
--             case inl Bool 4 of
--                 inl N => N + 3
--               | inr B => 0
--
--         (A)  4 + 3
--
--         (B)  7
--
--         (C)  0

--   ----------------------------------------

--  ### Lists
-- ### 리스트

--  The typing features we have seen can be classified into *base types*
--  like `Bool`, and *type constructors* like `→` and `×` that build new
--  types from old ones. Another useful type constructor is `List`. For
--  every type `τ`, the type `List τ` describes finite-length lists whose
--  elements are drawn from `τ`.
-- 지금까지 본 타입은 `Bool` 같은 *기본 타입*과 `→`, `×`처럼 기존 타입으로 새 타입을 만드는 *타입
-- 생성자*로 분류할 수 있다. `List`도 유용한 타입 생성자다. 임의의 타입 `τ`에 대해 `List τ`는 각
-- 원소가 `τ`에 속하고 길이가 유한한 리스트의 타입이다.
--
--  In principle, we could encode lists using pairs, sums, unit, and
--  *recursive* types. But giving semantics to recursive types is
--  non-trivial. Instead, we'll just discuss the special case of lists
--  directly.
-- 원칙적으로 쌍, 합, 단위 타입, *재귀 타입*을 조합해 리스트를 표현할 수도 있다. 하지만 재귀 타입에
-- 의미를 부여하는 일은 간단하지 않으므로 여기서는 리스트만 따로 다룬다.
--
--  Below we give the syntax, semantics, and typing rules for lists. Except
--  for the fact that explicit type annotations are mandatory on `nil` and
--  cannot appear on `cons`, these lists are essentially identical to those
--  we built in Lean. We use `case`, rather than `head` and `tail`
--  operators, to destruct lists, to avoid dealing with questions like
--  "what is the `head` of the empty list?"
-- 다음은 리스트의 구문, 의미론, 타입 규칙이다. `nil`에는 반드시 타입을 명시하고 `cons`에는 명시할
-- 수 없다는 점을 제외하면 Lean에서 만들었던 리스트와 거의 같다. 리스트는 `case`로 분해한다. 그러면
-- `head`와 `tail` 연산자를 둘 때 생기는 ‘빈 리스트의 `head`는 무엇인가?’와 같은 문제를 피할 수
-- 있다.
--
--  For example, here is a function that calculates the sum of the first
--  two elements of a list of numbers:
-- 예를 들어 다음 함수는 수로 이루어진 리스트의 첫 두 원소를 더한다.
--
--      λ X:List Nat.
--      case X of
--        nil   => 0
--        | A :: Xs' => case Xs' of
--                     nil    => A
--                     | B :: Xs'' => A + B
--
--  Syntax:
-- 구문

--  t ::= ...
--      | nil τ                               (empty list)
--      | t :: t                              (cons)
--      | case t of nil => t | x :: x => t    (case analysis)
--  v ::= ...
--      | nil τ                               (nil value)
--      | v :: v                              (cons value)
--  τ ::= ...
--      | List τ                              (list of τs)

--  Reduction:
-- 환원
--
--                          t₁ ⟶ t₁'
--                    --------------------                 (cons₁)
--                    t₁ :: t₂ ⟶ t₁' :: t₂
--
--                          v₁.IsValue
--                          t₂ ⟶ t₂'
--                    --------------------                 (cons₂)
--                    v₁ :: t₂ ⟶ v₁ :: t₂'
--
--                          t₁ ⟶ t₁'
--          -----------------------------------------      (listCase₁)
--          (case t₁ of nil => t₂ | xh :: xt => t₃) ⟶
--          (case t₁' of nil => t₂ | xh :: xt => t₃)
--
--      ------------------------------------------------   (listCaseNil)
--      (case nil τ₁ of nil => t₂ | xh :: xt => t₃) ⟶ t₂
--
--                        vh.IsValue
--                        vt.IsValue
--      -------------------------------------------------  (listCaseCons)
--      (case (vh :: vt) of nil => t₂ | xh :: xt => t₃) ⟶
--                     [xh:=vh][xt:=vt] t₃
--
--  Typing:
-- 타입 규칙
--
--                    --------------------                (nil)
--                    Γ ⊢ nil τ₁ ⦂ List τ₁
--
--                        Γ ⊢ t₁ ⦂ τ₁
--                      Γ ⊢ t₂ ⦂ List τ₁
--                   ----------------------               (cons)
--                   Γ ⊢ t₁ :: t₂ ⦂ List τ₁
--
--                      Γ ⊢ t₁ ⦂ List τ₁
--                        Γ ⊢ t₂ ⦂ τ₂
--            (xh ↦ τ₁; xt ↦ List τ₁; Γ) ⊢ t₃ ⦂ τ₂
--      ------------------------------------------------  (listCase)
--      Γ ⊢ (case t₁ of nil => t₂ | xh :: xt => t₃) ⦂ τ₂

--  ### General Recursion
-- ### 일반 재귀

--  Another facility found in most programming languages (including Lean)
--  is the ability to define recursive functions. For example, we would
--  like to be able to define and use the factorial function like this:
-- Lean을 비롯한 대부분의 프로그래밍 언어에서 재귀 함수를 정의할 수 있다. 예를 들어 팩토리얼 함수를
-- 다음처럼 정의하고 사용하고 싶다고 하자.
--
--      let Fact = λX:Nat.
--                   if X=0 then 1 else X * (Fact (pred X)) in
--      Fact 3
--
--  Note that the right-hand side of this binder mentions `Fact`, the
--  variable being bound — something that is not allowed according to the
--  way we defined `let` above.
-- 이 바인딩의 오른쪽에는 지금 바인딩하려는 변수 `Fact`가 등장한다. 앞에서 정의한 `let`으로는
-- 이렇게 쓸 수 없다.
--
--  (The body of a `let` is typechecked in the same context as the `let`
--  itself, which means that the recursive occurrence of `Fact` in the body
--  will not have a type in the context when it is looked up by the `var`
--  rule.)
-- `let`에서 바인딩할 함수의 본문은 `let` 식 자체와 같은 문맥에서 타입을 검사한다. 따라서 `var`
-- 규칙으로 본문에 재귀적으로 등장하는 `Fact`를 조회해도 그 문맥에는 `Fact`의 타입이 없다.
--
--  Changing the `let` rule to handle "recursive definitions" like this is
--  possible, but it requires some extra effort — e.g., passing around an
--  extra "environment" of recursive function definitions in the definition
--  of the `step` relation. We're going to take a simpler path here.
-- 이런 재귀 정의를 처리하도록 `let` 규칙을 바꿀 수도 있다. 다만 `step` 관계를 정의할 때 재귀 함수
-- 정의를 담은 ‘환경’을 추가로 전달하는 등 작업이 더 필요하다. 여기서는 간단한 방법을 택한다.
--
--  Here is another way of presenting recursive functions that is a bit
--  more verbose but equally powerful and much more straightforward to
--  formalize: instead of writing recursive definitions, we will define a
--  *fixed-point operator* called `fix` that performs the "unfolding" of
--  the recursive definition in the right-hand side as needed, during
--  reduction.
-- 조금 더 길게 쓰더라도 표현력은 같고 형식화는 훨씬 쉬운 방법이 있다. 재귀 정의를 직접 쓰는 대신
-- `fix`라는 *고정점 연산자*를 정의하고, 환원 과정에서 필요할 때 오른쪽의 재귀 정의를 한 번씩
-- 펼치게 한다.
--
--  For example, instead of
-- 예를 들어 다음과 같이 쓰던 식을
--
--      Fact = λX:Nat.
--                if X=0 then 1 else X * (Fact (pred X))
--
--  we will write:
-- 다음처럼 쓴다.
--
--      Fact =
--          fix
--            (λF:Nat → Nat.
--               λX:Nat.
--                  if X=0 then 1 else X * (F (pred X)))
--
--  We can derive the latter from the former as follows:
-- 앞의 정의에서 뒤의 식을 얻는 과정은 다음과 같다.
--  - In the right-hand side of the definition of `Fact`, replace recursive
--    references to `Fact` by a fresh variable `F`.
-- - `Fact` 정의의 오른쪽에서 `Fact`를 재귀적으로 참조하는 곳을 새 변수 `F`로 바꾼다.
--  - Add an abstraction binding `F` at the front, with an appropriate type
--    annotation. (Since we are using `F` in place of `Fact`, which had
--    type `Nat→Nat`, we should require `F` to have the same type.) The new
--    abstraction has type `(Nat→Nat) → (Nat→Nat)`.
-- - 맨 앞에 `F`를 바인딩하는 추상을 추가하고 타입을 명시한다. `F`가 대신하는 `Fact`의 타입이
-- `Nat→Nat`이므로 `F`에도 같은 타입을 부여한다. 새 추상의 타입은 `(Nat→Nat) → (Nat→Nat)`이다.
--  - Apply `fix` to this abstraction. This application has type `Nat→Nat`.
-- - 이 추상에 `fix`를 적용한다. 그 결과의 타입은 `Nat→Nat`이다.
--  - Use all of this as the right-hand side of an ordinary `let`-binding
--    for `Fact`.
-- - 이렇게 만든 식 전체를 일반 `let` 바인딩의 오른쪽에 두어 `Fact`를 정의한다.
--
--  For the mathematically inclined, the intuition here is that the
--  higher-order function `F` passed to `fix` is a *generator* for the
--  `Fact` function: if `F` is applied to a function that "approximates"
--  the desired behavior of `Fact` up to some number `n` (that is, a
--  function that returns correct results on inputs less than or equal to
--  `n` but we don't care what it does on inputs greater than `n`), then
--  `F` returns a slightly better approximation to `Fact` — a function that
--  returns correct results for inputs up to `n+1`. Applying `fix` to this
--  generator returns its *fixed point*, which is a function that gives the
--  desired behavior for all inputs `n`.
-- 수학적으로 보면 `fix`에 전달하는 고차 함수 `F`는 함수 `Fact`의 *생성자*다. 어떤 수 `n`까지
-- `Fact`의 동작을 ‘근사’하는 함수를 `F`에 전달한다고 하자. 이 함수는 `n` 이하인 입력에 대해서만
-- 정확한 결과를 반환하면 되고, 그보다 큰 입력에서 어떻게 동작하는지는 상관없다. 그러면 `F`는 `n+1`까지
-- 정확한 값을 내는, 한 단계 더 나은 근사를 반환한다. 이 생성자에 `fix`를 적용하면 모든 입력 `n`에서
-- 원하는 동작을 하는 함수, 곧 생성자의 *고정점*을 얻는다.
--
--  (The term "fixed point" is used here in exactly the same sense as in
--  ordinary mathematics, where a fixed point of a function `f` is an input
--  `x` such that `f(x) = x`. Here, a fixed point of a function `F` of type
--  `(Nat→Nat)→(Nat→Nat)` is a function `f` of type `Nat→Nat` such that
--  `F f` behaves the same as `f`.)
-- 여기서 ‘고정점’은 수학에서와 뜻이 같다. 함수 `f`의 고정점이란 `f(x) = x`인 입력 `x`다.
-- 마찬가지로 타입이 `(Nat→Nat)→(Nat→Nat)`인 함수 `F`의 고정점은 `F f`가 `f`와 똑같이 동작하게 하는
-- `Nat→Nat` 타입의 함수 `f`다.
--
--  Syntax:
-- 구문

--  t ::= ...
--      | fix t    (fixed-point operator)

--  Reduction:
-- 환원
--
--                   t₁ ⟶ t₁'
--      -------------------------                   (fix₁)
--               fix t₁ ⟶ fix t₁'
--
--      ------------------------------------------  (fixAbs)
--      fix (λxf:τ₁.t₁) ⟶ [xf:=fix (λxf:τ₁.t₁)] t₁
--
--  Typing:
-- 타입 규칙
--
--      Γ ⊢ t₁ ⦂ τ₁ → τ₁
--      ----------------  (fix)
--      Γ ⊢ fix t₁ ⦂ τ₁
--
--  Let's see how `fixAbs` works by reducing `Fact 3 = fix F 3`, where
-- `Fact 3 = fix F 3`을 환원하면서 `fixAbs`가 어떻게 동작하는지 살펴보자. 여기서 `F`는 다음과 같다.
--
--      F = (λF. λX. if X=0 then 1 else X * (F (pred X)))
--
--  (type annotations are omitted for brevity).
-- 간결하게 쓰기 위해 타입 표기는 생략한다.
--
--          fix F 3
--
--      ⟶ fixAbs + app₁
--
--          (λX. if X=0 then 1 else X * (fix F (pred X))) 3
--
--      ⟶ appAbs
--
--          if 3=0 then 1 else 3 * (fix F (pred 3))
--
--      ⟶ if0Nonzero
--
--          3 * (fix F (pred 3))
--
--      ⟶ fixAbs + mult₂ + app₁
--
--          3 * ((λX. if X=0 then 1 else X * (fix F (pred X))) (pred 3))
--
--      ⟶ predNat + mult₂ + app₂
--
--          3 * ((λX. if X=0 then 1 else X * (fix F (pred X))) 2)
--
--      ⟶ appAbs + mult₂
--
--          3 * (if 2=0 then 1 else 2 * (fix F (pred 2)))
--
--      ⟶ if0Nonzero + mult₂
--
--          3 * (2 * (fix F (pred 2)))
--
--      ⟶ fixAbs + 2 * mult₂ + app₁
--
--          3 * (2 * ((λX. if X=0 then 1 else X * (fix F (pred X))) (pred 2)))
--
--      ⟶ predNat + 2 * mult₂ + app₂
--
--          3 * (2 * ((λX. if X=0 then 1 else X * (fix F (pred X))) 1))
--
--      ⟶ appAbs + 2 * mult₂
--
--          3 * (2 * (if 1=0 then 1 else 1 * (fix F (pred 1))))
--
--      ⟶ if0Nonzero + 2 * mult₂
--
--          3 * (2 * (1 * (fix F (pred 1))))
--
--      ⟶ fixAbs + 3 * mult₂ + app₁
--
--          3 * (2 * (1 * ((λX. if X=0 then 1 else X * (fix F (pred X))) (pred 1))))
--
--      ⟶ predNat + 3 * mult₂ + app₂
--
--          3 * (2 * (1 * ((λX. if X=0 then 1 else X * (fix F (pred X))) 0)))
--
--      ⟶ appAbs + 3 * mult₂
--
--          3 * (2 * (1 * (if 0=0 then 1 else 0 * (fix F (pred 0)))))
--
--      ⟶ if0Zero + 3 * mult₂
--
--          3 * (2 * (1 * 1))
--
--      ⟶ multNats + 2 * mult₂
--
--          3 * (2 * 1)
--
--      ⟶ multNats + mult₂
--
--          3 * 2
--
--      ⟶ multNats
--
--          6
--
--  The simply typed lambda-calculus with fixed points is a famous and
--  extensively studied system. It is often called *PCF* because it is a
--  simple language of "partial computable functions".
-- 고정점을 갖춘 단순 타입 람다 계산은 오랫동안 폭넓게 연구된 체계다. ‘부분 계산 가능 함수(partial
-- computable functions)’를 표현하는 간단한 언어라는 뜻에서 흔히 *PCF*라고 부른다.

--   ----------------------------------------

--  _Quiz:_

--  Is this a well-typed Stlc term? What does it evaluate to?
-- 다음 Stlc 항에 타입을 부여할 수 있을까? 평가하면 어떻게 될까?
--
--              fix (λF: Nat→Nat. λX:Nat. F X) 0
--
--         (A) no
-- (A) 타입을 부여할 수 없다
--
--         (B) yes, diverges
-- (B) 타입을 부여할 수 있고, 평가는 발산한다
--
--         (C) yes, 42
-- (C) 타입을 부여할 수 있고, 결과는 42다
--
--         (D) yes, 0
-- (D) 타입을 부여할 수 있고, 결과는 0이다

--   ----------------------------------------

--  _Quiz:_

--  Which of the following are (intuitively) true for Stlc + fixpoints.
-- 고정점을 추가한 Stlc에서 다음 성질 중 무엇이 성립할지 생각해 보자.
--
--  (A) deterministic
-- (A) 결정성
--
--  (B) progress
-- (B) 진행성
--
--  (C) preservation
-- (C) 타입 보존성
--
--  (D) normalizing (i.e. every well-typed term reduces to a normal form)
-- (D) 정규화(타입이 올바른 모든 항이 정규형으로 환원된다)

--   ----------------------------------------

--  ### Exercise (1 star): halve_fix (Optional) ⭐
-- ### 연습문제(별 1개): halve_fix (선택) ⭐

--  Translate this informal recursive definition into one using `fix`:
-- 다음 비형식적 재귀 정의를 `fix`를 사용하는 정의로 바꿔 보자.
--
--      Halve =
--        λX:Nat.
--           if X=0 then 0
--           else if (pred X)=0 then 0
--           else 1 + (Halve (pred (pred X)))

--  ### Exercise (1 star): fact_steps (Optional) ⭐
-- ### 연습문제(별 1개): fact_steps (선택) ⭐

--  Write down the sequence of steps that the term `Fact 1` goes through to
--  reduce to a normal form (assuming the usual reduction rules for
--  arithmetic operations).
-- 항 `Fact 1`이 정규형에 이르기까지 어떤 환원 단계를 거치는지 적어 보자. 산술 연산에는 통상적인
-- 환원 규칙을 적용한다.

--  (End of exercise)
-- (연습문제 끝)

--  The ability to form the fixed point of a function of type `τ→τ` for any
--  `τ` has some surprising consequences. In particular, it implies that
--  *every* type is inhabited by some term. To see this, observe that, for
--  every type `τ`, we can define the term:
-- 임의의 `τ`에 대해 `τ→τ` 타입을 가진 함수의 고정점을 만들 수 있다는 데서 놀라운 결과가 따라온다.
-- 특히 *모든* 타입에 그 타입을 갖는 항이 적어도 하나씩 존재한다. 임의의 타입 `τ`에 대해 다음 항을
-- 정의할 수 있기 때문이다.
--
--      fix (λx:τ. x)
--
--  By `fix` and `abs`, this term has type `τ`. By `fixAbs` it reduces to
--  itself, over and over again. Thus it is a *diverging element* of `τ`.
-- `fix`와 `abs` 규칙에 따라 이 항의 타입은 `τ`다. `fixAbs` 규칙을 적용하면 계속해서 자기 자신으로
-- 환원된다. 따라서 이 항은 `τ`에 속하면서 *발산하는 원소*다.
--
--  More usefully, here's an example using `fix` to define a two-argument
--  recursive function:
-- 좀 더 실용적인 예로 `fix`를 써서 인자가 둘인 재귀 함수를 정의해 보자.
--
--      Equal =
--        fix
--          (λEq:Nat→Nat→Bool.
--             λM:Nat. λN:Nat.
--               if M=0 then iszero N
--               else if N=0 then false
--               else Eq (pred M) (pred N))
--
--  And finally, here is an example where `fix` is used to define a *pair*
--  of recursive functions (illustrating the fact that the type `τ₁` in the
--  rule `fix` need not be a function type):
-- 마지막으로 `fix`로 재귀 함수의 *쌍*을 정의하는 예를 보자. 이 예에서 알 수 있듯이 `fix` 규칙의
-- 타입 `τ₁`은 꼭 함수 타입일 필요가 없다.
--
--      let EvenOdd =
--           fix
--             (λEo: ((Nat → Nat) × (Nat → Nat)).
--                (λN:Nat. if0 N then 1 else (snd Eo (pred N)),
--                 λN:Nat. if0 N then 0 else (fst Eo (pred N)))) in
--      let Even = fst EvenOdd in
--      let Odd  = snd EvenOdd in
--      (Even 3, Even 4)

--  ## Records
-- ## 레코드

--  As a final example of a basic extension of the STLC, let's look briefly
--  at how to define *records* and their types. Intuitively, records can be
--  obtained from pairs by two straightforward generalizations: they are
--  n-ary (rather than just binary) and their fields are accessed by
--  *label* (rather than position).
-- STLC의 기본 확장을 다루는 마지막 예로 *레코드*와 레코드 타입의 정의를 간단히 살펴보자. 쌍을 두
-- 가지 방향으로 일반화하면 레코드가 된다. 성분 수를 둘에서 임의의 개수로 늘리고, 각 필드를 위치
-- 대신 *레이블*로 찾는다.
--
--  Syntax:
-- 구문

--  t ::= ...
--      | { i = t , ... , i = t }    (record)
--      | t . i                      (projection)
--  v ::= ...
--      | { i = v , ... , i = v }    (record value)
--  τ ::= ...
--      | { i : τ , ... , i : τ }    (record type)

--  The generalization from products should be pretty obvious. But it's
--  worth noticing the ways in which what we've actually written is even
--  *more* informal than the informal syntax we've used in previous
--  sections and chapters: we've used "`...`" in several places to mean
--  "any number of these," and we've omitted explicit mention of the usual
--  side condition that the labels of a record should not contain any
--  repetitions.
-- 곱을 어떻게 일반화했는지는 쉽게 보일 것이다. 다만 방금 쓴 표기는 앞 절과 앞 장에서 쓰던 비형식
-- 구문보다도 더 많은 부분을 생략했다. 여러 곳에서 `...`로 같은 형식이 몇 번이든 나올 수 있음을
-- 나타냈고, 레코드의 레이블이 중복되어서는 안 된다는 통상적인 부가 조건도 적지 않았다.
--
--  Reduction:
-- 환원
--
--                  ti ⟶ ti'
--      ---------------------------------  (rcd)
--      {i₁=v₁, ..., im=vm, in=ti, ...} ⟶
--      {i₁=v₁, ..., im=vm, in=ti', ...}
--
--                   t ⟶ t'
--                 ----------              (proj₁)
--                 t.i ⟶ t'.i
--
--           -----------------------       (projRcd)
--           {..., i=vi, ...}.i ⟶ vi
--
--  Again, these rules are a bit informal. For example, the first rule is
--  intended to be read "if `ti` is the leftmost field that is not a value
--  and if `ti` steps to `ti'`, then the whole record steps..." In the last
--  rule, the intention is that there should be only one field called `i`,
--  and that all the other fields must contain values.
-- 이 규칙들 역시 일부 내용을 생략한 표현이다. 첫 규칙에서 `ti`는 아직 값이 아닌 필드 중 가장
-- 왼쪽에 있는 필드다. `ti`가 `ti'`로 한 단계 환원되면 레코드 전체도 그 필드를 바꾼 레코드로 한
-- 단계 환원된다. 마지막 규칙에서는 이름이 `i`인 필드가 하나뿐이고 다른 필드도 모두 값이라고
-- 가정한다.
--
--  The typing rules are also simple:
-- 타입 규칙도 간단하다.
--
--           Γ ⊢ t₁ ⦂ τ₁     ...     Γ ⊢ tₙ ⦂ τₙ
--      ---------------------------------------------  (rcd)
--      Γ ⊢ {i₁=t₁, ..., iₙ=tₙ} ⦂ {i₁:τ₁, ..., iₙ:τₙ}
--
--                Γ ⊢ t ⦂ {..., i:τᵢ, ...}
--                ------------------------             (proj)
--                      Γ ⊢ t.i ⦂ τᵢ
--
--  There are several ways to approach formalizing the above definitions.
-- 위 정의를 형식화하는 데는 몇 가지 방법이 있다.
--  - We can directly formalize the syntactic forms and inference rules,
--    staying as close as possible to the form we've given them above. This
--    is conceptually straightforward, and it's probably what we'd want to
--    do if we were building a real compiler (in particular, it will allow
--    us to print error messages in the form that programmers will find
--    easy to understand). But the formal versions of the rules will not be
--    very pretty or easy to work with, because all the `...`s above will
--    have to be replaced with explicit quantifications or comprehensions.
--    For this reason, records are not included in the extended exercise at
--    the end of this chapter. (It is still useful to discuss them
--    informally here because they will help motivate the addition of
--    subtyping to the type system when we get to the Sub chapter.)
-- - 위에서 쓴 형태에 가깝게 구문과 추론 규칙을 그대로 형식화할 수 있다. 개념적으로 단순하고, 실제
-- 컴파일러를 만든다면 이 방식이 적합할 것이다. 특히 프로그래머가 이해하기 쉬운 형태로 오류
-- 메시지를 출력할 수 있다. 하지만 `...`를 모두 명시적인 양화나 모음 구성식으로 바꿔야 하므로
-- 형식화한 규칙은 읽고 다루기가 까다롭다. 그래서 이 장 끝의 종합 연습문제에는 레코드를 넣지
-- 않았다. 그래도 여기서 레코드를 비형식적으로 살펴보는 까닭은 Sub 장에서 타입 시스템에 부분형을
-- 도입하는 이유를 이해하는 데 도움이 되기 때문이다.
--  - Alternatively, we could look for a smoother way of presenting records
--    — for example, a binary presentation with one constructor for the
--    empty record and another constructor for adding a single field to an
--    existing record, instead of a single monolithic constructor that
--    builds a whole record at once. This is the right way to go if we are
--    primarily interested in studying the metatheory of the calculi with
--    records, since it leads to clean and elegant definitions and proofs.
-- - 레코드를 더 다루기 쉽게 표현할 수도 있다. 예를 들어 레코드 전체를 한 번에 만드는 생성자 대신
-- 빈 레코드를 만드는 생성자와 기존 레코드에 필드 하나를 추가하는 이항 생성자를 둔다. 레코드를
-- 포함한 계산 체계의 메타이론을 연구하는 데 관심이 있다면, 이 방식으로 정의와 증명을 깔끔하게
-- 구성할 수 있다.
--  - Finally, if we like, we can avoid formalizing records altogether, by
--    stipulating that record notations are just informal shorthands for
--    more complex expressions involving pairs and product types. We sketch
--    this approach in the next section.
-- - 레코드 표기를 쌍과 곱 타입을 조합한 더 복잡한 식의 약칭으로 정하면 레코드 자체를 따로 형식화할
-- 필요도 없다. 다음 절에서 이 방법의 개요를 살펴본다.
--
--  Let's see how records can be encoded using just pairs and `unit`. (This
--  clever encoding, as well as the observation that it also extends to
--  systems with subtyping, is due to Luca Cardelli.)
-- 쌍과 `unit`만으로 레코드를 인코딩해 보자. 이 아이디어를 제안하고 부분형을 갖는 체계에도 적용할
-- 수 있음을 알아낸 사람은 루카 카르델리(Luca Cardelli)다.
--
--  First, observe that we can encode arbitrary-size *tuples* using nested
--  pairs and the `unit` value. To avoid overloading the pair notation
--  `(t₁,t₂)`, we'll use curly braces without labels to write down tuples,
--  so `{}` is the empty tuple, `{5}` is a singleton tuple, `{5,6}` is a
--  2-tuple (morally the same as a pair), `{5,6,7}` is a triple, etc.
-- 먼저 쌍을 중첩하고 끝에 값 `unit`을 놓으면 임의의 길이를 갖는 *튜플*을 표현할 수 있다. 쌍 표기
-- `(t₁,t₂)`와 혼동되지 않도록 튜플에는 레이블 없는 중괄호를 사용한다. `{}`는 빈 튜플, `{5}`는
-- 원소가 하나인 튜플, `{5,6}`은 사실상 쌍과 같은 두 원소 튜플, `{5,6,7}`은 세 원소 튜플이다.
--
--      {}                 ⟶  unit
--      {t₁, t₂, ..., tn}  ⟶  (t₁, trest)
--                                where {t₂, ..., tn} ⟶ trest
--
--  Similarly, we can encode tuple types using nested product types:
-- 같은 방식으로 곱 타입을 중첩해 튜플 타입을 표현할 수 있다.
--
--      {}                 ⟶  Unit
--      {τ₁, τ₂, ..., τₙ}  ⟶  τ₁ × τrest
--                                where {τ₂, ..., τₙ} ⟶ τrest
--
--  The operation of projecting a field from a tuple can be encoded using a
--  sequence of second projections followed by a first projection:
-- 튜플의 특정 필드를 꺼내려면 둘째 성분을 필요한 만큼 차례로 꺼낸 다음 마지막에 첫째 성분을
-- 꺼낸다.
--
--      t.0        ⟶  fst t
--      t.(n+1)    ⟶  (snd t).n
--
--  Next, suppose that there is some total ordering on record labels, so
--  that we can associate each label with a unique natural number. This
--  number is called the *position* of the label. For example, we might
--  assign positions like this:
-- 이제 레코드 레이블에 전순서가 주어져 각 레이블에 고유한 자연수를 대응시킬 수 있다고 하자. 이
-- 수를 레이블의 *위치*라고 한다. 예를 들어 다음처럼 위치를 부여할 수 있다.
--
--      LABEL   POSITION
--      a       0
--      b       1
--      c       2
-- 레이블과 위치: a 0, b 1, c 2
--      ...     ...
--      bar     1395
--      ...     ...
--      foo     4460
--      ...     ...
--
--  We use these positions to encode record values as tuples (i.e., as
--  nested pairs) by sorting the fields according to their positions. For
--  example:
-- 필드를 위치순으로 정렬하면 레코드 값을 튜플, 즉 중첩된 쌍으로 인코딩할 수 있다. 예를 들어 다음과
-- 같다.
--
--      {a=5,b=6}       ⟶   {5,6}
--      {a=5,c=7}       ⟶   {5,unit,7}
--      {c=7,a=5}       ⟶   {5,unit,7}
--      {c=5,b=3}       ⟶   {unit,3,5}
--      {f=8,c=5,a=7}   ⟶   {7,unit,5,unit,unit,8}
--      {f=8,c=5}       ⟶   {unit,unit,5,unit,unit,8}
--
--  Note that each field appears in the position associated with its label,
--  that the size of the tuple is determined by the label with the highest
--  position, and that we fill in unused positions with `unit`.
-- 각 필드는 자기 레이블에 해당하는 위치에 놓인다. 가장 큰 위치를 차지하는 레이블이 튜플의 길이를
-- 결정하며, 사용하지 않는 위치는 `unit`으로 채운다.
--
--  We do exactly the same thing with record types:
-- 레코드 타입도 똑같은 방법으로 인코딩한다.
--
--      {a:Nat,b:Nat}       ⟶   {Nat,Nat}
--      {c:Nat,a:Nat}       ⟶   {Nat,Unit,Nat}
--      {f:Nat,c:Nat}       ⟶   {Unit,Unit,Nat,Unit,Unit,Nat}
--
--  Finally, record projection is encoded as a tuple projection from the
--  appropriate position:
-- 마지막으로 레코드에서 필드를 꺼내는 사영은 튜플의 해당 위치를 꺼내는 사영으로 바꾼다.
--
--      t.l ⟶ t.(position of l)
--
--  It is not hard to check that all the typing rules for the original
--  "direct" presentation of records are validated by this encoding. (The
--  reduction rules are "almost validated" — not quite, because the
--  encoding reorders fields.)
-- 레코드를 직접 정의할 때 썼던 타입 규칙이 이 인코딩에서도 모두 성립하는지는 쉽게 확인할 수 있다.
-- 환원 규칙은 거의 그대로 성립하지만, 인코딩 과정에서 필드 순서가 달라지므로 정확히 일치하지는
-- 않는다.
--
--  Of course, this encoding will not be very efficient if we happen to use
--  a record with label `foo`! But things are not actually as bad as they
--  might seem: for example, if we assume that our compiler can see the
--  whole program at the same time, we can *choose* the numbering of labels
--  so that we assign small positions to the most frequently used labels.
--  Indeed, there are industrial compilers that essentially do this!
-- 물론 레이블 `foo`가 들어 있는 레코드를 쓴다면 이 인코딩은 매우 비효율적이다. 그래도 보기만큼
-- 문제가 크지는 않다. 예를 들어 컴파일러가 프로그램 전체를 한꺼번에 볼 수 있다면 자주 쓰는
-- 레이블에 작은 위치 번호가 돌아가도록 번호 체계를 *선택*할 수 있다. 실제로 이와 비슷한 방식을
-- 쓰는 상용 컴파일러도 있다.
--
--  Just as products can be generalized to records, sums can be generalized
--  to n-ary labeled types called *variants*. Instead of `τ₁+τ₂`, we can
--  write something like `<l₁:τ₁,l₂:τ₂,...lₙ:τₙ>` where `l₁`,`l₂`,... are
--  field labels which are used both to build instances and as case arm
--  labels.
-- 곱을 레코드로 일반화한 것처럼 합도 레이블이 달린 n항 타입인 *배리언트*로 일반화할 수 있다.
-- `τ₁+τ₂` 대신 `<l₁:τ₁,l₂:τ₂,...lₙ:τₙ>`처럼 쓰고, 필드 레이블 `l₁`, `l₂`, …를 값을 만드는 데도,
-- 패턴 분기의 이름으로도 사용한다.
--
--  These n-ary variants give us almost enough mechanism to build arbitrary
--  inductive data types like lists and trees from scratch — the only thing
--  missing is a way to allow *recursion* in type definitions. We won't
--  cover this here, but detailed treatments can be found in many textbooks
--  — e.g., Types and Programming Languages (Pierce, 2002).
-- 이런 n항 배리언트만 있으면 리스트와 트리 같은 임의의 귀납적 자료형을 처음부터 만드는 데 필요한
-- 요소가 거의 모두 갖춰진다. 남은 하나는 타입 정의에서 *재귀*를 허용하는 방법이다. 여기서는 다루지
-- 않지만 『Types and Programming Languages』(Pierce, 2002) 등 여러 교재에서 자세히 설명한다.

--  ### Exercise: Formalizing the Extensions
-- ### 연습문제: 확장 기능 형식화하기

--  In this series of exercises, you will formalize some of the extensions
--  described in this chapter. We've provided the necessary additions to
--  the syntax of terms and types, and we've included a few examples that
--  you can test your definitions with to make sure they are working as
--  expected. You'll fill in the rest of the definitions and extend all the
--  proofs accordingly.
-- 이 연습문제에서는 이 장에서 소개한 확장 기능 중 일부를 형식화한다. 항과 타입의 구문에는 필요한
-- 형식을 미리 추가해 두었다. 작성한 정의가 예상대로 동작하는지 확인할 예제도 있다. 나머지 정의를
-- 채우고 그에 맞게 모든 증명을 확장해 보자.
--
--  To get you started, we've provided implementations for:
-- 출발점으로 다음 기능은 이미 구현되어 있다.
--  - numbers
-- - 수
--  - sums
-- - 합 타입
--  - lists
-- - 리스트
--  - unit
-- - 단위 타입
--
--  You need to complete the implementations for:
-- 구현을 완성할 기능은 다음과 같다.
--  - pairs
-- - 쌍
--  - let (which involves binding)
-- - 바인딩을 도입하는 `let`
--  - fix
-- - 고정점 연산자 `fix`
--
--  A good strategy is to work on the extensions one at a time (first
--  pairs, then let, then fix), in separate passes, rather than trying to
--  do all three at once in a single pass. For each definition or proof,
--  begin by reading carefully through the parts that are provided for you,
--  referring to the text in the Stlc chapter for high-level intuitions and
--  the embedded comments for detailed mechanics.
-- 세 가지를 한꺼번에 처리하기보다 쌍, `let`, `fix` 순서로 한 번에 하나씩 구현하는 편이 좋다. 각
-- 정의나 증명에서 이미 작성된 부분부터 꼼꼼히 읽어 보자. 전체적인 아이디어는 Stlc 장에서, 세부
-- 동작은 코드에 달린 주석에서 확인할 수 있다.
--
--  Syntax:
-- 구문

namespace StlcExtended

open scoped MyGetElem

inductive Ty : Type where
  | arrow : Ty → Ty → Ty
  | nat  : Ty
  | sum  : Ty → Ty → Ty
  | list : Ty → Ty
  | unit : Ty
  | prod : Ty → Ty → Ty

inductive Tm : Type where
  -- pure STLC
-- 순수 STLC
  | var : String → Tm
  | app : Tm → Tm → Tm
  | abs : String → Ty → Tm → Tm
  -- numbers
-- 수
  | const: Nat → Tm
  | succ : Tm → Tm
  | pred : Tm → Tm
  | mult : Tm → Tm → Tm
  | ite0  : Tm → Tm → Tm → Tm
  -- sums
-- 합 타입
  | sumInl : Ty → Tm → Tm
  | sumInr : Ty → Tm → Tm
  | sumCase : Tm → String → Tm → String → Tm → Tm
          -- i.e., `case t of inl x₁ => t₁ | inr x₂ => t₂`
  -- lists
-- 리스트
  | listNil : Ty → Tm
  | listCons : Tm → Tm → Tm
  | listCase : Tm → Tm → String → String → Tm → Tm
          -- i.e., [case t₁ of | nil => t₂ | x::y => t₃]
  -- unit
-- 단위 타입
  | unit : Tm

  -- You are going to be working on the following extensions:
-- 다음 확장 기능은 직접 구현할 부분이다.

  -- pairs
-- 쌍
  | pair : Tm → Tm → Tm
  | fst : Tm → Tm
  | snd : Tm → Tm
  -- let
-- let 바인딩
  | letIn : String → Tm → Tm → Tm
         -- i.e., [let x = t₁ in t₂]
  -- fix
-- 고정점 연산자 fix
  | fix  : Tm → Tm

--  Note that, for brevity, we've omitted booleans and instead provided a
--  single `if0` form combining a zero test and a conditional. That is,
--  instead of writing
-- 간결하게 쓰기 위해 불리언을 생략하고, 영인지 검사하는 연산과 조건식을 하나로 합친 `if0`를
-- 도입했다. 따라서 다음과 같이 쓰던 식을
--
--      if x = 0 then ... else ...
--
--  we'll write this:
-- 아래처럼 쓴다.
--
--      if0 x then ... else ...
--
--  As in Stlc, terms, types, contexts, and typing judgments use `<{ … }>`
--  brackets. Capital Latin identifiers are object-language names;
--  lowercase and Greek identifiers refer directly to in-scope Lean
--  variables; arbitrary Lean expressions require `~` antiquotation.
-- Stlc에서처럼 항, 타입, 문맥, 타이핑 판단은 `<{ … }>` 안에 쓴다. 라틴 문자 대문자로 시작하는
-- 식별자는 대상 언어의 이름이고, 소문자와 그리스 문자 식별자는 유효 범위 안에 있는 Lean 변수를
-- 직접 가리킨다. 임의의 Lean 식을 넣을 때는 `~` 역인용을 써야 한다.

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation)
-- 다음 표기법의 세부 구현은 건너뛰어도 된다.
scoped syntax:50 stlcTy:51 " × " stlcTy:50 : stlcTy
scoped syntax:50 stlcTy:51 " + " stlcTy:50 : stlcTy
scoped syntax:51 " [ " stlcTy:50  " ] " : stlcTy

scoped syntax:max num : stlcTm
scoped syntax:60 stlcTm:60 " * " stlcTm:61 : stlcTm
scoped syntax:50 "if0 " stlcTm:51 " then " stlcTm:50
  " else " stlcTm:50 : stlcTm

scoped syntax:60 " inr " stlcTy:60 ppSpace stlcTm:60 : stlcTm
scoped syntax:60 " inl " stlcTy:60 ppSpace stlcTm:60 : stlcTm
scoped syntax:50 "case " stlcTm:50 " of " "inl" stlcVar
  " => " stlcTm:50 " | " "inr" stlcVar " => " stlcTm:50 : stlcTm

scoped syntax:60 " nil " stlcTy:60 : stlcTm
scoped syntax:60 stlcTm:61 " :: " stlcTm:60 : stlcTm
scoped syntax:50 "case " stlcTm:50 " of " "nil" " => " stlcTm:50 " | "
  stlcVar " :: " stlcVar " => " stlcTm:50 : stlcTm

scoped syntax:max " ( " stlcTm:60 " , " stlcTm:60 " ) " : stlcTm

scoped syntax:50 "let " stlcVar " = " stlcTm:50
  " in " stlcTm:50 : stlcTm

namespace Elab

open StlcCommon
open Lean Meta Elab Term

def language : Language where
  tyType := ``Ty
  tmType := ``Tm
  arrowCtor := ``Ty.arrow
  varCtor := ``Tm.var
  appCtor := ``Tm.app
  absCtor := ``Tm.abs
  -- defined later
-- 뒤에서 정의한다.
  subst := `StlcExtended.subst
  hasType := `StlcExtended.HasType

def extendedTyHandler : TyElabHandler :=
  fun recur k T => do
    match T with
    | `(stlcTy| Nat) =>
        return mkConst ``Ty.nat
    | `(stlcTy| Unit) =>
        return mkConst ``Ty.unit
    | `(stlcTy| $T₁:stlcTy + $T₂:stlcTy) => do
        let T₁ ← recur T₁
        let T₂ ← recur T₂
        return mkApp2 (mkConst ``Ty.sum) T₁ T₂
    | `(stlcTy| [$T:stlcTy]) => do
        let T ← recur T
        return mkApp (mkConst ``Ty.list) T
    | `(stlcTy| $T₁:stlcTy × $T₂:stlcTy) => do
        let T₁ ← recur T₁
        let T₂ ← recur T₂
        return mkApp2 (mkConst ``Ty.prod) T₁ T₂
    | _ => k T

def tyHandlers : TyElabHandler :=
  extendedTyHandler.orElse (commonTyHandler language)

partial def elabTy : TyElab :=
  tyHandlers elabTy <| unsupportedTy language

def extendedTmHandler : TmElabHandler :=
  fun recur k Γ free t => do
    match t with
    | `(stlcTm| $n:num) => do
        return (mkApp (mkConst ``Tm.const) (mkNatLit n.getNat), free )

    | `(stlcTm| Nat) => do
        throwError "`Nat` is not a valid term."

    | `(stlcTm| succ $t:stlcTm) => do
        let (t, free) ← recur Γ free t
        return (mkApp (mkConst ``Tm.succ) t, free)

    | `(stlcTm| pred $t:stlcTm) => do
        let (t, free) ← recur Γ free t
        return (mkApp (mkConst ``Tm.pred) t, free)

    | `(stlcTm| $t₁:stlcTm * $t₂:stlcTm) => do
        let (t₁, free) ← recur Γ free t₁
        let (t₂, free) ← recur Γ free t₂
        return (mkApp2 (mkConst ``Tm.mult) t₁ t₂, free)

    | `(stlcTm| if0 $c:stlcTm then $t:stlcTm else $e:stlcTm) => do
        let (c, free) ← recur Γ free c
        let (t, free) ← recur Γ free t
        let (e, free) ← recur Γ free e
        return (mkApp3 (mkConst ``Tm.ite0) c t e, free)

    | `(stlcTm| inl $T:stlcTy $t:stlcTm) => do
        let T ← elabTy T
        let (t, free) ← recur Γ free t
        return (mkApp2 (mkConst ``Tm.sumInl) T t, free)

    | `(stlcTm| inr $T:stlcTy $t:stlcTm) => do
        let T ← elabTy T
        let (t, free) ← recur Γ free t
        return (mkApp2 (mkConst ``Tm.sumInr) T t, free)

    | `(stlcTm|
        case $t:stlcTm of
          inl $x₁:stlcVar => $t₁:stlcTm |
          inr $x₂:stlcVar => $t₂:stlcTm) => do

        let (t, free) ← recur Γ free t

        -- The branches start from the same lexical Γ
        -- Only `free` is threaded from branch 1 into branch 2
-- 두 분기는 같은 어휘적 문맥 Γ에서 시작한다. 첫 번째 분기에서 두 번째 분기로 전달하는 것은 `free`뿐이다.
        let (x₁, Γ₁) ← elabStlcBinder language Γ x₁
        let (t₁, free) ← recur Γ₁ free t₁

        let (x₂, Γ₂) ← elabStlcBinder language Γ x₂
        let (t₂, free) ← recur Γ₂ free t₂

        return (mkAppN (mkConst ``Tm.sumCase)
          #[t, x₁, t₁, x₂, t₂], free)

    | `(stlcTm| nil $T:stlcTy) => do
        let T ← elabTy T
        return (mkApp (mkConst ``Tm.listNil) T, free)

    | `(stlcTm| $t₁:stlcTm :: $t₂:stlcTm) => do
        let (t₁, free) ← recur Γ free t₁
        let (t₂, free) ← recur Γ free t₂
        return (mkApp2 (mkConst ``Tm.listCons) t₁ t₂,  free)

    | `(stlcTm|
        case $t₁:stlcTm of
          nil => $t₂:stlcTm |
          $x:stlcVar :: $xs:stlcVar => $t₃:stlcTm) => do

        let (t₁, free) ← recur Γ free t₁

        -- nil branch has no binders
-- nil 분기에는 바인더가 없다.
        let (t₂, free) ← recur Γ free t₂

        -- cons branch has two binders
-- cons 분기에는 바인더가 두 개 있다.
        let (x, Γ) ← elabStlcBinder language Γ x
        let (xs, Γ) ← elabStlcBinder language Γ xs

        let (t₃, free) ← recur Γ free t₃

        return (mkAppN (mkConst ``Tm.listCase)
          #[t₁, t₂, x, xs, t₃], free)

    | `(stlcTm| Unit) => do
        throwError "`Unit` is not a valid term."

    | `(stlcTm| unit) => do
        return (mkConst ``Tm.unit, free)

    | `(stlcTm| ($t₁:stlcTm, $t₂:stlcTm)) => do
        let (t₁, free) ← recur Γ free t₁
        let (t₂, free) ← recur Γ free t₂
        return (mkApp2 (mkConst ``Tm.pair) t₁ t₂, free)

    | `(stlcTm| fst $t:stlcTm) => do
        let (t, free) ← recur Γ free t
        return (mkApp (mkConst ``Tm.fst) t, free)

    | `(stlcTm| snd $t:stlcTm) => do
        let (t, free) ← recur Γ free t
        return (mkApp (mkConst ``Tm.snd) t, free)

    | `(stlcTm|
        let $x:stlcVar = $t₁:stlcTm
        in $t₂:stlcTm) => do

        -- x is NOT in scope in t₁
-- t₁에서는 x가 유효 범위에 들지 않는다.
        let (t₁, free) ← recur Γ free t₁

        -- but in scope in t₂
-- t₂에서는 x가 유효 범위에 들어간다.
        let (x, Γ₂) ← elabStlcBinder language Γ x

        let (t₂, free) ← recur Γ₂ free t₂

        return (mkApp3 (mkConst ``Tm.letIn) x t₁ t₂, free)

    | `(stlcTm| fix $t:stlcTm) => do
        let (t, free) ← recur Γ free t
        return (mkApp (mkConst ``Tm.fix) t, free)

    | _ => k Γ free t

def tmHandlers : TmElabHandler :=
  extendedTmHandler.orElse (commonTmHandler language elabTy)

partial def elabTm : TmElab :=
  tmHandlers elabTm unsupportedTm

def elabCtx : CtxElab := elabCtxCommon language elabTy

@[scoped term_elab StlcCommon.bracket]
def elabBracket : TermElab :=
  fun stx expectedType? => do
    let `(<{ $q:stlcQuoted }>) := stx
      | throwUnsupportedSyntax
    elabQuoted language elabTy elabTm elabCtx q expectedType?

end Elab

open scoped Elab

namespace Delab

open StlcCommon Elab Delab
open Lean PrettyPrinter Delaborator

@[app_unexpander Ty.nat]
private def Ty.unexpandNat : Unexpander
  | stx => do
    let Nat := mkObjectIdentFrom stx "Nat"
    let T ← `(stlcTy| $Nat:ident)
    `(<{ $T:stlcTy }>)

@[app_unexpander Ty.unit]
private def Ty.unexpandUnit : Unexpander
  | stx => do
    let Unit := mkObjectIdentFrom stx "Unit"
    let T ← `(stlcTy| $Unit:ident)
    `(<{ $T:stlcTy }>)

@[app_unexpander Ty.arrow]
private def Ty.unexpandArrow : Unexpander := Delab.unexpandArrow

@[app_unexpander Ty.sum]
private def Ty.unexpandSum : Unexpander
  | `($_ $T₁ $T₂) => do
      let T₁' := getTy T₁
      let T₂' := getTy T₂
      `(<{ $T₁':stlcTy + $T₂':stlcTy }>)
  | _ => throw ()

@[app_unexpander Ty.list]
private def Ty.unexpandList : Unexpander
  | `($_ $T) => do
      let T' := getTy T
      `(<{ [$T':stlcTy] }>)
  | _ => throw ()

@[app_unexpander Ty.prod]
private def Ty.unexpandProd : Unexpander
  | `($_ $T₁ $T₂) => do
      let T₁' := getTy T₁
      let T₂' := getTy T₂
      `(<{ $T₁':stlcTy × $T₂':stlcTy }>)
  | _ => throw ()

private def reservedNames : String → Bool
  | "Nat" | "Unit" | "succ" | "pred"
  | "if0" | "inl" | "inr" | "nil"
  | "unit" | "fst" | "snd" | "let"
  | "fix" | "case" => true
  | _ => false

@[app_unexpander Tm.var]
private def Tm.unexpandVar : Unexpander :=
  Delab.unexpandVar reservedNames ``Tm.var

@[app_delab Tm.var]
private def Tm.delabVar : Delab := Delab.delabVar ``Tm.var

@[app_unexpander Tm.app]
private def Tm.unexpandApp : Unexpander := Delab.unexpandApp

@[app_unexpander Tm.abs]
private def Tm.unexpandAbs : Unexpander := Delab.unexpandAbs

@[app_unexpander Tm.const]
private def Tm.unexpandConst : Unexpander
  | `($_ $n:num) => `(<{ $n:num }>)
  | _ => throw ()

@[app_unexpander Tm.succ]
private def Tm.unexpandSucc : Unexpander
  | stx@`($_ $t) => do
      let succ := mkObjectIdentFrom stx "succ"
      let t' := getTm t
      `(<{ $succ:ident $t':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.pred]
private def Tm.unexpandPred : Unexpander
  | stx@`($_ $t) => do
      let pred := mkObjectIdentFrom stx "pred"
      let t' := getTm t
      `(<{ $pred:ident $t':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.mult]
private def Tm.unexpandMult : Unexpander
  | `($_ $t₁ $t₂) => do
      let t₁' := getTm t₁
      let t₂' := getTm t₂
      `(<{ $t₁':stlcTm * $t₂':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.ite0]
private def Tm.unexpandIte0 : Unexpander
  | `($_ $c $t $e) => do
      let c' := getTm c
      let t' := getTm t
      let e' := getTm e
      `(<{ if0 $c':stlcTm then $t':stlcTm else $e':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.sumInl]
private def Tm.unexpandSumInl : Unexpander
  | `($_ $T $t) => do
      let T' := getTy T
      let t' := getTm t
      `(<{ inl $T':stlcTy $t':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.sumInr]
private def Tm.unexpandSumInr : Unexpander
  | `($_ $T $t) => do
      let T' := getTy T
      let t' := getTm t
      `(<{ inr $T':stlcTy $t':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.sumCase]
private def Tm.unexpandSumCase : Unexpander
  | `($_ $t $x₁ $t₁ $x₂ $t₂) => do
      let t' := getTm t
      let x₁' := getVar x₁
      let t₁' := getTm t₁
      let x₂' := getVar x₂
      let t₂' := getTm t₂

      `(<{
        case $t':stlcTm of
          inl $x₁':stlcVar => $t₁':stlcTm |
          inr $x₂':stlcVar => $t₂':stlcTm
      }>)
  | _ => throw ()

@[app_unexpander Tm.listNil]
private def Tm.unexpandListNil : Unexpander
  | `($_ $T) => do
      let T' := getTy T
      `(<{ nil $T':stlcTy }>)
  | _ => throw ()

@[app_unexpander Tm.listCons]
private def Tm.unexpandListCons : Unexpander
  | `($_ $t₁ $t₂) => do
      let t₁' := getTm t₁
      let t₂' := getTm t₂
      `(<{ $t₁':stlcTm :: $t₂':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.listCase]
private def Tm.unexpandListCase : Unexpander
  | `($_ $t₁ $t₂ $x $xs $t₃) => do
      let t₁' := getTm t₁
      let t₂' := getTm t₂
      let x' := getVar x
      let xs' := getVar xs
      let t₃' := getTm t₃
      `(<{
        case $t₁':stlcTm of
          nil => $t₂':stlcTm |
          $x':stlcVar :: $xs':stlcVar => $t₃':stlcTm
      }>)
  | _ => throw ()

@[app_unexpander Tm.unit]
private def Tm.unexpandUnit : Unexpander
  | stx => do
      let unit := mkObjectIdentFrom stx "unit"
      let t ← `(stlcTm| $unit:ident)
      `(<{ $t:stlcTm }>)

@[app_unexpander Tm.pair]
private def Tm.unexpandPair : Unexpander
  | `($_ $t₁ $t₂) => do
      let t₁' := getTm t₁
      let t₂' := getTm t₂
      `(<{ ($t₁':stlcTm, $t₂':stlcTm) }>)
  | _ => throw ()

@[app_unexpander Tm.fst]
private def Tm.unexpandFst : Unexpander
  | stx@`($_ $t) => do
      let fst := mkObjectIdentFrom stx "fst"
      let t' := getTm t
      `(<{ $fst:ident $t':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.snd]
private def Tm.unexpandSnd : Unexpander
  | stx@`($_ $t) => do
      let snd := mkObjectIdentFrom stx "snd"
      let t' := getTm t
      `(<{ $snd:ident $t':stlcTm }>)
  | _ =>
      throw ()

@[app_unexpander Tm.letIn]
private def Tm.unexpandLetIn : Unexpander
  | `($_ $x $t₁ $t₂) => do
      let x' := getVar x
      let t₁' := getTm t₁
      let t₂' := getTm t₂
      `(<{
        let $x':stlcVar =
          $t₁':stlcTm
        in
          $t₂':stlcTm
      }>)
  | _ => throw ()

@[app_unexpander Tm.fix]
private def Tm.unexpandFix : Unexpander
  | stx@`($_ $t) => do
      let fix := mkObjectIdentFrom stx "fix"
      let t' := getTm t
      `(<{ $fix:ident $t':stlcTm }>)
  | _ => throw ()

end Delab
--  END DETAILS
-- 세부 설명 끝

--  Here are a few example terms and types written in this notation:
-- 이 표기법으로 쓴 항과 타입의 예를 몇 가지 보자.

/-- info: <{ unit }> : Tm -/
#guard_msgs in
#check <{ unit }>

/-- info: <{ λ X : Nat . X }> : Tm -/
#guard_msgs in
#check <{ λ X : Nat . X }>

/-- info: <{ fix (λ X : Nat → Nat . X) }> : Tm -/
#guard_msgs in
#check <{ fix (λ X : Nat → Nat . X) }>

/-- info: <{ let X = 1 in ( X , unit ) }> : Tm -/
#guard_msgs in
#check <{ let X = 1 in (X, unit) }>

/-- info: <{ ( X , Y ) }> : Tm -/
#guard_msgs in
#check <{ (X , Y) }>

/-- info: <{ fst  ( X , Y ) }> : Tm -/
#guard_msgs in
#check <{ fst (X , Y) }>

/-- info: <{ inr Nat (λ X : Unit . X) }> : Tm -/
#guard_msgs in
#check <{ inr Nat (λ X : Unit . X) }>

/-- info: <{ nil Nat }> : Tm -/
#guard_msgs in
#check <{ nil Nat }>

/-- info: <{ 3 :: nil Nat }> : Tm -/
#guard_msgs in
#check <{ 3 :: nil Nat }>

/-- info: <{ ( [ Nat ] → Nat × Unit) → Nat + Unit }> : Ty -/
#guard_msgs in
#check <{ ([Nat] -> Nat × Unit) -> Nat + Unit }>

--  ### Exercise (3 stars): STLCExtended.subst (Manually graded) ⭐⭐⭐
-- ### 연습문제(별 3개): STLCExtended.subst (수동 채점) ⭐⭐⭐

def subst (x : String) (s : Tm) (t : Tm) : Tm :=
  match t with
  -- pure STLC
-- 순수 STLC
  | .var y =>
      if x = y then s else t
  | .abs y τ t₁ =>
      if x = y then t else <{ λ y : τ . [x := s] t₁ }>
  | .app t₁ t₂ =>
      <{ ([x := s] t₁) ([x := s] t₂) }>
  -- numbers
-- 수
  | .const _ =>
      t
  | .succ t₁ =>
      <{ succ ([x := s] t₁) }>
  | .pred t₁ =>
      <{ pred ([x := s] t₁) }>
  | .mult t₁ t₂ =>
      <{ ([x := s] t₁) * ([x := s] t₂) }>
  | .ite0 t₁ t₂ t₃ =>
      <{
        if0 [x := s] t₁
        then [x := s] t₂
        else [x := s] t₃
      }>
  -- sums
-- 합 타입
  | .sumInl τ₂ t₁ =>
      <{ inl τ₂ ([x := s] t₁) }>
  | .sumInr τ₂ t₁ =>
      <{ inr τ₂ ([x := s] t₁) }>
  | .sumCase t x₁ t₁ x₂ t₂ =>
      let t₁ := if x = x₁ then t₁ else <{ [x := s] t₁ }>
      let t₂ := if x = x₂ then t₂ else <{ [x := s] t₂ }>
      <{
        case ([x := s] t) of
          inl x₁ => t₁ |
          inr x₂ => t₂
      }>
  -- lists
-- 리스트
  | .listNil _ => t
  | .listCons t₁ t₂ => <{ ([x := s] t₁) :: ([x := s] t₂) }>
  | .listCase t₁ t₂ x₁ x₂ t₃ =>
      let t₃ := if x = x₁ || x = x₂ then t₃ else <{ [x := s] t₃ }>
      <{
        case ([x := s] t₁) of
          nil => [x := s] t₂ |
          x₁ :: x₂ => t₃
      }>
  -- unit
-- 단위 타입
  | .unit => <{ unit }>

  -- Complete the following cases.
-- 다음 경우의 정의를 완성해 보자.

  -- pairs
-- 쌍
  | .pair t₁ t₂ =>
      sorry
  | .fst t₁ =>
      sorry
  | .snd t₁ =>
      sorry
  -- let
-- let 바인딩
  | .letIn y t₁ t₂ => sorry
  -- fix
-- 고정점 연산자 fix
  | .fix t₁ => sorry

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding)
-- 다음 표기법의 내부 구현은 건너뛰어도 된다.
open Lean PrettyPrinter in
@[app_unexpander subst]
def unexpandSubst : Unexpander := StlcCommon.Delab.unexpandSubst
--  END DETAILS
-- 세부 설명 끝

--  Make sure the following tests are valid by reflexivity:
-- 다음 테스트의 등식이 반사성만으로 증명되는지 확인해 보자.

example : <{ [Z := 0] (let W = Z in Z) }> = <{ let W = 0 in 0 }> := by
  sorry

example : <{ [Z := 0] (let W = Z in W) }> = <{ let W = 0 in W }> := by
  sorry

example : <{ [Z := 0] (let Y = succ 0 in Z) }> =
    <{ let Y = succ 0 in 0 }> := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  Next we define the values of our language.
-- 다음으로 이 언어에서 어떤 항을 값으로 볼지 정의한다.

inductive Tm.IsValue : Tm → Prop where
  -- In pure STLC, function abstractions are values:
-- 순수 STLC에서 함수 추상은 값이다.
  | abs (x : String) (τ₂ : Ty) (t₁ : Tm) : IsValue <{λ x : τ₂ . t₁}>
  -- Numbers are values:
-- 수는 값이다.
  | nat (n : Nat) : IsValue (.const n)
  -- A tagged value is a value:
-- 값에 태그를 붙인 항도 값이다.
  | sumInl (v : Tm) (τ₁ : Ty) :
      IsValue v →
      IsValue <{inl τ₁ v}>
  | sumInr  (v : Tm) (τ₁ : Ty) :
      IsValue v →
      IsValue <{inr τ₁ v}>
  -- A list is a value iff its head and tail are values:
-- 비어 있지 않은 리스트가 값일 필요충분조건은 머리와 꼬리가 모두 값인 것이다.
  | listNil (τ₁ : Ty) : IsValue <{nil τ₁}>
  | listCons (v₁ v₂ : Tm) :
      IsValue v₁ →
      IsValue v₂ →
      IsValue <{v₁ :: v₂}>
  -- A unit is always a value
-- 단위 값은 언제나 값이다.
  | unit : IsValue <{unit}>
  -- A pair is a value if both components are:
-- 쌍의 두 성분이 모두 값이면 그 쌍도 값이다.
  | pair (v₁ v₂ : Tm) :
      IsValue v₁ →
      IsValue v₂ →
      IsValue <{(v₁, v₂)}>

attribute [ExtStlcEval] Tm.IsValue.abs Tm.IsValue.nat Tm.IsValue.sumInl
    Tm.IsValue.sumInr Tm.IsValue.listNil Tm.IsValue.listCons
    Tm.IsValue.unit Tm.IsValue.pair

--  ### Exercise (3 stars): STLCExtended.step (Manually graded) ⭐⭐⭐
-- ### 연습문제(별 3개): STLCExtended.step (수동 채점) ⭐⭐⭐

section
set_option hygiene false in
local notation:40 t:41 " ⟶ " t':41 => Step t t'

inductive Step : Tm → Tm → Prop where
  -- pure STLC
-- 순수 STLC
  | appAbs (x : String) (τ₂ : Ty) (t₁ v₂ : Tm) :
      v₂.IsValue →
      <{(λ x: τ₂ . t₁) v₂}> ⟶ <{ [x := v₂] t₁ }>
  | app₁ (t₁ t₁' t₂ : Tm) :
      t₁ ⟶ t₁' →
      <{t₁ t₂}> ⟶ <{t₁' t₂}>
  | app₂ (v₁ t₂ t₂' : Tm) :
      v₁.IsValue →
      t₂ ⟶ t₂' →
      <{v₁ t₂}> ⟶ <{v₁  t₂'}>
  -- numbers
-- 수
  | succ (t₁ t₁' : Tm) :
      t₁ ⟶ t₁' →
      <{succ t₁}> ⟶ <{succ t₁'}>
  | succNat (n : Nat) :
      <{ succ ~(Tm.const n) }> ⟶ Tm.const (n + 1)
  | pred (t₁ t₁' : Tm) (h : t₁ ⟶ t₁') :
      <{ pred t₁ }> ⟶ <{ pred t₁' }>
  | predConst (n : Nat) :
      <{ pred ~(Tm.const n) }> ⟶ Tm.const (n - 1)
  | multConst (n₁ n₂ : Nat) :
      <{ ~(Tm.const n₁) * ~(Tm.const n₂) }> ⟶ Tm.const (n₁ * n₂)
  | mult₁ (t₁ t₁' t₂ : Tm) (h : t₁ ⟶ t₁') :
      <{ t₁ * t₂ }> ⟶ <{ t₁' * t₂ }>
  | mult₂ (v₁ t₂ t₂' : Tm) (hv : v₁.IsValue) (h : t₂ ⟶ t₂') :
      <{ v₁ * t₂ }> ⟶ <{ v₁ * t₂' }>
  | if0Step (t₁ t₁' t₂ t₃ : Tm) (h : t₁ ⟶ t₁') :
      <{ if0 t₁ then t₂ else t₃ }> ⟶ <{ if0 t₁' then t₂ else t₃ }>
  | if0Zero (t₂ t₃ : Tm) :
      <{ if0 0 then t₂ else t₃ }> ⟶ t₂
  | if0Nonzero (n : Nat) (t₂ t₃ : Tm) :
      <{ if0 ~(Tm.const (n + 1)) then t₂ else t₃ }> ⟶ t₃
  -- sums
-- 합 타입
  | sumInl (t₁ t₁' : Tm) (τ₂ : Ty) :
      t₁ ⟶ t₁' →
      <{inl τ₂ t₁}> ⟶ <{inl τ₂ t₁'}>
  | sumInr (t₂ t₂' : Tm) (τ₁ : Ty) :
      t₂ ⟶ t₂' →
      <{inr τ₁ t₂}> ⟶ <{inr τ₁ t₂'}>
  | sumCase (t t' : Tm) (x₁ : String) (t₁ : Tm) (x₂ : String)
      (t₂ : Tm) :
      t ⟶ t' →
      <{case t of inl x₁ => t₁ | inr x₂ => t₂}> ⟶
      <{case t' of inl x₁ => t₁ | inr x₂ => t₂}>
  | sumCaseInl (v : Tm) (x₁ : String) (t₁ : Tm) (x₂ : String)
      (t₂ : Tm) (τ₂ : Ty) :
      v.IsValue →
      <{case inl τ₂ v of inl x₁ => t₁ | inr x₂ => t₂}> ⟶
      <{ [x₁ := v] t₁ }>
  | sumCaseInr (v : Tm) (x₁ : String) (t₁ : Tm) (x₂ : String)
      (t₂ : Tm) (τ₁ : Ty) :
      v.IsValue →
      <{case inr τ₁ v of inl x₁ => t₁ | inr x₂ => t₂}> ⟶
      <{ [x₂ := v] t₂ }>
  -- lists
-- 리스트
  | cons₁ (t₁ t₁' t₂ : Tm) :
      t₁ ⟶ t₁' →
      <{t₁ :: t₂}> ⟶ <{t₁' :: t₂}>
  | cons₂ (v₁ t₂ t₂' : Tm) :
      v₁.IsValue →
      t₂ ⟶ t₂' →
      <{v₁ :: t₂}> ⟶ <{v₁ :: t₂'}>
  | listCase₁ (t₁ t₁' t₂ : Tm) (x₁ x₂ : String) (t₃ : Tm) :
      t₁ ⟶ t₁' →
      <{case t₁ of nil => t₂ | x₁ :: x₂ => t₃}> ⟶
      <{case t₁' of nil => t₂ | x₁ :: x₂ => t₃}>
  | listCaseNil (τ₁ : Ty) (t₂ : Tm) (x₁ x₂ : String) (t₃ : Tm) :
      <{case nil τ₁ of nil => t₂ | x₁ :: x₂ => t₃}> ⟶ t₂
  | listCaseCons (v₁ vl t₂ : Tm) (x₁ x₂ : String) (t₃ : Tm) :
      v₁.IsValue →
      vl.IsValue →
      <{case v₁ :: vl of nil => t₂ | x₁ :: x₂ => t₃}>
         ⟶  <{ [x₂ := vl] ([x₁ := v₁] t₃) }>

  -- Add rules for the following extensions.
-- 다음 확장 기능의 규칙을 추가해 보자.

  -- pairs
-- 쌍
  --  FILL IN HERE
  -- let
-- let 바인딩
  --  FILL IN HERE
  -- fix
-- 고정점 연산자 fix
  --  FILL IN HERE
end

scoped notation:40 t:41 " ⟶ " t':41 => Step t t'
scoped notation:40 t:41 " ⟶* " t':41 => Multi Step t t'

-- Be sure to add your constructors to this list!
-- 이 목록에도 새로 만든 생성자를 추가해야 한다.
attribute [ExtStlcEval] Step.appAbs Step.app₁ Step.app₂
    Step.succ Step.succNat Step.pred Step.predConst
    Step.multConst Step.mult₁ Step.mult₂
    Step.if0Step Step.if0Zero Step.if0Nonzero
    Step.sumInl Step.sumInr Step.sumCase Step.sumCaseInl
    Step.sumCaseInr
    Step.cons₁ Step.cons₂ Step.listCase₁ Step.listCaseNil
    Step.listCaseCons
--  FILL IN HERE

--  ### Exercise (3 stars): STLCExtended.HasType (Manually graded) ⭐⭐⭐
-- ### 연습문제(별 3개): STLCExtended.HasType (수동 채점) ⭐⭐⭐

abbrev Context := PartialMap String Ty

inductive HasType : Context → Tm → Ty → Prop where
  -- pure STLC
-- 순수 STLC
  | var (Γ : Context) (x : String) (τ₁ : Ty) (h : Γ[x] = some τ₁) :
      <{ Γ ⊢ ~(Tm.var x) ⦂ τ₁ }>
  | abs (Γ : Context) (x : String) (τ₁ τ₂ : Ty) (t₁ : Tm)
      (h : <{ x ↦ τ₂ ; Γ ⊢ t₁ ⦂ τ₁ }>) :
      <{ Γ ⊢ λ x : τ₂ . t₁ ⦂ τ₂ → τ₁ }>
  | app (Γ : Context) (τ₁ τ₂ : Ty) (t₁ t₂ : Tm)
      (h₁ : <{ Γ ⊢ t₁ ⦂ τ₂ → τ₁ }>) (h₂ : <{ Γ ⊢ t₂ ⦂ τ₂ }>) :
      <{ Γ ⊢ t₁ t₂ ⦂ τ₁ }>
  -- numbers
-- 수
  | const (Γ : Context) (n : Nat) :
      <{ Γ ⊢ ~(Tm.const n) ⦂ Nat }>
  | succ (Γ : Context) (t₁ : Tm) (h : <{ Γ ⊢ t₁ ⦂ Nat }>) :
      <{ Γ ⊢ succ t₁ ⦂ Nat }>
  | pred (Γ : Context) (t₁ : Tm) (h : <{ Γ ⊢ t₁ ⦂ Nat }>) :
      <{ Γ ⊢ pred t₁ ⦂ Nat }>
  | mult (Γ : Context) (t₁ t₂ : Tm)
      (h₁ : <{ Γ ⊢ t₁ ⦂ Nat }>) (h₂ : <{ Γ ⊢ t₂ ⦂ Nat }>) :
      <{ Γ ⊢ t₁ * t₂ ⦂ Nat }>
  | ite0 (Γ : Context) (t₁ t₂ t₃ : Tm) (τ : Ty)
      (h₁ : <{ Γ ⊢ t₁ ⦂ Nat }>) (h₂ : <{ Γ ⊢ t₂ ⦂ τ }>)
      (h₃ : <{ Γ ⊢ t₃ ⦂ τ }>) :
      <{ Γ ⊢ if0 t₁ then t₂ else t₃ ⦂ τ }>
  -- sums
-- 합 타입
  | sumInl (Γ : Context) (t₁ : Tm) (τ₁ τ₂ : Ty) :
      <{ Γ ⊢ t₁ ⦂ τ₁ }> →
      <{ Γ ⊢ (inl τ₂ t₁) ⦂ τ₁ + τ₂ }>
  | sumInr (Γ : Context) (t₂ : Tm) (τ₁ τ₂ : Ty) :
      <{ Γ ⊢ t₂ ⦂ τ₂ }> →
      <{ Γ ⊢ (inr τ₁ t₂) ⦂ τ₁ + τ₂ }>
  | sumCase (Γ : Context) (x₁ x₂ : String) (τ₁ τ₂ τ₃ : Ty)
      (t t₁ t₂ : Tm) :
      <{ Γ ⊢ t ⦂ τ₁ + τ₂ }> →
      <{ x₁ ↦ τ₁ ; Γ ⊢ t₁ ⦂ τ₃ }> →
      <{ x₂ ↦ τ₂ ; Γ ⊢ t₂ ⦂ τ₃ }> →
      <{ Γ ⊢ case t of inl x₁ => t₁ | inr x₂ => t₂ ⦂ τ₃ }>
  -- lists
-- 리스트
  | listNil (Γ : Context) (τ₁ : Ty) :
      <{ Γ ⊢ nil τ₁ ⦂ [τ₁] }>
  | listCons (Γ : Context) (t₁ t₂ : Tm) (τ₁ : Ty) :
      <{ Γ ⊢ t₁ ⦂ τ₁ }> →
      <{ Γ ⊢ t₂ ⦂ [τ₁] }> →
      <{ Γ ⊢ t₁ :: t₂ ⦂ [τ₁] }>
  | listCase (Γ : Context) (t₁ t₂ t₃ : Tm) (x₁ x₂ : String)
      (τ₁ τ₂ : Ty) :
      <{ Γ ⊢ t₁ ⦂ [τ₁] }> →
      <{ Γ ⊢ t₂ ⦂ τ₂ }> →
      <{ x₁ ↦ τ₁ ; x₂ ↦ [τ₁] ; Γ ⊢ t₃ ⦂ τ₂ }> →
      <{ Γ ⊢ case t₁ of nil => t₂ | x₁ :: x₂ => t₃ ⦂ τ₂ }>
  -- unit
-- 단위 타입
  | unit (Γ : Context) :
      <{ Γ ⊢ unit ⦂ Unit }>

  -- Add rules for the following extensions.
-- 다음 확장 기능의 규칙을 추가해 보자.

  -- pairs
-- 쌍
  --  FILL IN HERE
  -- let
-- let 바인딩
  --  FILL IN HERE
  -- fix
-- 고정점 연산자 fix
  --  FILL IN HERE

-- Make sure to add your constructors here
-- 여기에도 새로 정의한 생성자를 추가해야 한다.
attribute [ExtStlcTyping] HasType.var HasType.abs HasType.app
    HasType.const HasType.succ HasType.pred HasType.mult
    HasType.ite0 HasType.sumInl HasType.sumInr HasType.sumCase
    HasType.listNil HasType.listCons HasType.listCase HasType.unit
--  FILL IN HERE

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding)
-- 다음 표기법의 내부 구현은 건너뛰어도 된다.
open Lean PrettyPrinter in
@[app_unexpander HasType]
def HasType.unexpand : Unexpander := StlcCommon.Delab.unexpandHasType
--  END DETAILS
-- 세부 설명 끝

--  ### Exercise (5 stars): STLCExtended.examples (Optional) ⭐⭐⭐⭐⭐
-- ### 연습문제(별 5개): STLCExtended.examples (선택) ⭐⭐⭐⭐⭐

--  This section presents formalized versions of the examples from above
--  (plus several more).
-- 이 절에서는 앞의 예제들을 형식화하고 몇 가지 예제를 더 살펴본다.
--
--  For each example, replace `sorry` once you've implemented enough of the
--  definitions for the tests to pass. If you've defined `Step` and
--  `HasType` correctly, these should all be solvable with
--  `apply_rules using ExtStlcTyping` or `normalize using ExtStlcEval`.
--  Make sure to give your new constructors the right attributes so that
--  Lean can find them. If these don't work, try working the proofs by
--  applying constructors manually to see where they go wrong.
-- 각 예제에 필요한 정의를 구현해 테스트를 통과할 수 있게 되면 `sorry`를 증명으로 바꿔 보자. `Step`과
-- `HasType`을 올바르게 정의했다면 `apply_rules using ExtStlcTyping` 또는
-- `normalize using ExtStlcEval`로 모두 증명할 수 있다. Lean이 새 생성자를 찾을 수 있도록 알맞은
-- 속성도 지정해야 한다. 이 방법으로 풀리지 않으면 생성자를 직접 적용하며 어느 단계에서 막히는지
-- 확인해 보자.
--
--  The examples at the beginning focus on specific features; you can use
--  these to make sure your definition of a given feature is reasonable
--  before moving on to extending the proofs later in the file with the
--  cases relating to this feature. The later examples require all the
--  features together, so you'll need to come back to these when you've got
--  all the definitions filled in.
-- 앞쪽 예제는 기능을 하나씩 다룬다. 파일 뒤쪽의 증명에 해당 기능의 경우를 추가하기 전에 이 예제로
-- 정의가 의도대로 동작하는지 확인할 수 있다. 뒤쪽 예제에서는 모든 기능을 함께 쓰므로 정의를 전부
-- 채운 뒤 돌아와야 한다.

namespace Examples

namespace Numbers

def tm_test := <{if0 (pred (succ (pred (2 * 0)))) then 5 else 6}>

theorem typechecks : <{ ∅ ⊢ tm_test ⦂ Nat }> := by
  sorry

theorem reduces : tm_test ⟶* (Tm.const 5) := by
  sorry

end Numbers

namespace Prod

def tm_test := <{ snd (fst ((5, 6), 7)) }>

theorem typechecks : <{ ∅ ⊢ tm_test ⦂ Nat }> := by
  sorry

theorem reduces : tm_test ⟶* Tm.const 6 := by
  sorry

end Prod

namespace Let

def tm_test := <{ let X = (pred 6) in (succ X) }>

theorem typechecks : <{ ∅ ⊢ tm_test ⦂ Nat }> := by
  sorry

theorem reduces :
  tm_test ⟶* Tm.const 6 := by
  sorry

end Let

namespace Let1

def tm_test :=
  <{ let Z = pred 6 in
     (succ Z) }>

theorem typechecks :
  <{ ∅ ⊢ tm_test ⦂ Nat }> := by
  sorry

theorem reduces :
  tm_test ⟶* Tm.const 6 := by
  sorry

end Let1

namespace Sums1

def tm_test :=
  <{ case (inl Nat 5) of
       inl X => X
     | inr Y => Y }>

theorem typechecks :
  <{ ∅ ⊢ tm_test ⦂ Nat }> := by
  sorry

theorem reduces :
  tm_test ⟶* Tm.const 5 := by
  sorry

end Sums1

namespace Sums2

def tm_test :=
  <{ let ProcessSum =
     (λ X : Nat + Nat .
       case X of
          inl N => N
        | inr N => (if0 N then 1 else 0)) in
     (ProcessSum (inl Nat 5), ProcessSum (inr Nat 5)) }>

theorem typechecks :
  <{ ∅ ⊢ tm_test ⦂ Nat × Nat }> := by
  sorry

theorem reduces :
  tm_test ⟶* <{ (5, ~(Tm.const 0)) }> := by
  sorry

end Sums2

namespace Lists

def tm_test :=
  <{ let L = (5 :: 6 :: (nil Nat)) in
     case L of
       nil => 0
     | X :: Xs => (X * X) }>

theorem typechecks :
  <{ ∅ ⊢ tm_test ⦂ Nat }> := by
  sorry

theorem reduces :
  tm_test ⟶* Tm.const 25 := by
  sorry

end Lists

namespace Fix1

def fact :=
  <{ fix
      (λ F : Nat → Nat .
        λ A : Nat .
         if0 A then 1 else (A * (F (pred A)))) }>

-- (Warning: you may be able to typecheck `fact` but still have some
-- rules wrong!)
-- 주의할 점은 일부 규칙에 오류가 있어도 `fact`가 타입 검사를 통과할 수 있다는 것이다.

theorem typechecks :
  <{ ∅ ⊢ fact ⦂ Nat → Nat }> := by
  sorry

theorem reduces :
  <{ fact 4 }> ⟶* Tm.const 24 := by
  sorry

end Fix1

namespace Fix2

def map :=
  <{ λ G : Nat → Nat .
       fix
         (λ F : [Nat] → [Nat] .
            λ L : [Nat] .
               case L of
                 nil => nil Nat
               | X :: Xs => ((G X) :: (F Xs))) }>

theorem typechecks :
  <{ ∅ ⊢ map ⦂
     (Nat → Nat) → [Nat] → [Nat] }> := by
  sorry

theorem reduces :
  <{ map (λ A : Nat . succ A) (1 :: 2 :: (nil Nat)) }>
  ⟶* <{ 2 :: 3 :: (nil Nat) }> := by
  sorry

end Fix2

namespace Fix3

def equal :=
  <{ fix
        (λ Eq : Nat → Nat → Nat .
           λ M : Nat . λ N : Nat .
             if0 M then (if0 N then 1 else 0)
             else (if0 N
                   then 0
                   else (Eq (pred M) (pred N)))) }>

theorem typechecks :
 <{ ∅ ⊢ equal ⦂ Nat → Nat → Nat }> := by
  sorry

theorem reduces :
  <{ equal 4 4 }> ⟶* Tm.const 1 := by
  sorry

theorem reduces2 :
  <{ equal 4 5 }> ⟶* Tm.const 0 := by
  sorry

end Fix3

namespace Fix4

def eotest :=
  <{ let EvenOdd =
           fix
           (λ Eo : (Nat → Nat) × (Nat → Nat) .
              ((λ N : Nat . if0 N then 1 else (snd Eo (pred N))),
               (λ N : Nat . if0 N then 0 else (fst Eo (pred N))))) in
     let Even = fst EvenOdd in
     let Odd  = snd EvenOdd in
     (Even 3, Even 4) }>

theorem typechecks :
  <{ ∅ ⊢ eotest ⦂ Nat × Nat }> := by
  sorry

theorem reduces :
  eotest ⟶* <{ (0, 1) }> := by
  sorry

end Fix4
end Examples

--  (End of exercise)
-- (연습문제 끝)

--  The proofs of progress and preservation for this enriched system are
--  essentially the same (though of course longer) as for the pure STLC.
-- 확장한 체계의 진행성과 보존성 증명은 길어지긴 해도 순수 STLC에서와 본질적으로 같다.

--  ### Exercise (3 stars): STLCExtended.progress ⭐⭐⭐
-- ### 연습문제(별 3개): STLCExtended.progress ⭐⭐⭐

--  Complete the proof of `progress`
-- `progress`의 증명을 완성해 보자.
--
--  Theorem: Suppose `∅ ⊢ t ⦂ τ`. Then either
-- 정리. `∅ ⊢ t ⦂ τ`라고 하자. 그러면 다음 둘 중 하나가 성립한다.
--  1. `t` is a value, or
-- 1. `t`는 값이다.
--  2. `t ⟶ t'` for some `t'`.
-- 2. 어떤 `t'`에 대해 `t ⟶ t'`이다.
--
--  Proof: By induction on the given typing derivation.
-- 증명. 주어진 타이핑 유도에 대한 귀납법을 사용한다.

theorem canonical_forms_fun (t : Tm) (τ₁ τ₂ : Ty)
    (ht : <{ ∅ ⊢ t ⦂ τ₁ → τ₂ }>) (hv : t.IsValue) :
    ∃ x u, t = <{ λ x : τ₁ . u }> := by
  inversion ht with (inversion hv)
  | abs x t h => exists x, t

theorem canonical_forms_nat (t : Tm)
    (ht : <{ ∅ ⊢ t ⦂ Nat }>) (hv : t.IsValue) :
    ∃ n, t = Tm.const n := by
  inversion ht with (inversion hv)
  | nat n => exists n

theorem canonical_forms_sum {t : Tm} {τ₁ τ₂ : Ty}
    (ht : <{ ∅ ⊢ t ⦂ τ₁ + τ₂ }>) (hv : t.IsValue) :
    ∃ v, v.IsValue ∧ (t = <{inl τ₂ v}> ∨ t = <{inr τ₁ v}>) := by
  inversion ht with (inversion hv)
  | sumInl v ht hv =>
    exists v; constructor; assumption; left; rfl
  | sumInr v ht hv =>
    exists v; constructor; assumption; right; rfl

theorem canonical_forms_list {t : Tm} {τ : Ty}
    (ht : <{ ∅ ⊢ t ⦂ [τ] }>) (hv : t.IsValue) :
    t = <{ nil τ }> ∨
      ∃ v₁ v₂, (v₁.IsValue ∧ v₂.IsValue ∧ t = <{v₁ :: v₂}>) := by
  inversion ht with (inversion hv)
  | listNil _ => left; rfl
  | listCons v₁ v₂ _ _ _ _ => right; exists v₁, v₂

-- Add your own canonical forms lemmas here as needed
-- 필요한 정규형 보조정리를 여기에 추가한다.

--  FILL IN HERE

theorem progress (t : Tm) (τ : Ty) (ht : <{ ∅ ⊢ t ⦂ τ }>) :
    t.IsValue ∨ ∃ t', t ⟶ t' := by

    generalize heq : (∅ : Context) = Γ at ht
    induction ht with (subst_vars; first
      -- discharge cases where `t` is obviously a value
-- `t`가 값임이 자명한 경우를 해결한다.
      | try (left; constructor; done)
    )
    | var => contradiction
    | app Γ τ₁ τ₂ t₁ t₂ h₁ h₂ ih₁ ih₂ =>
      right; cases ih₁ (by rfl)
      -- t₁ is a value
-- t₁이 값인 경우
      case _ ht₁ =>
        cases ih₂ (by rfl)
        -- t₂ is a value
-- t₂가 값인 경우
        case _ ht₂ =>
          apply canonical_forms_fun at h₁
          let ⟨x, v, hv⟩ := h₁ ht₁
          exists <{ [x := t₂] v }>; simp [hv]
          apply_rules using ExtStlcEval
        -- t₂ is not a value
-- t₂가 값이 아닌 경우
        case _ ht₂ =>
          obtain ⟨t₂', ht₂⟩ := ht₂
          exists <{t₁ t₂'}>; apply_rules using ExtStlcEval
      -- t₁ is not a value
-- t₁이 값이 아닌 경우
      case _ ht₁ =>
        obtain ⟨t₁', ht₁⟩ := ht₁
        exists <{t₁' t₂}>; apply_rules using ExtStlcEval
    | succ Γ t₁ h ih =>
      right; cases ih (by rfl)
      -- t₁ is a value
-- t₁이 값인 경우
      case _ ht₁ =>
        apply canonical_forms_nat at h
        obtain ⟨n, h⟩ := h ht₁; rw [h]
        exists (Tm.const (n + 1)); apply_rules using ExtStlcEval
      -- t₁ is not a value
-- t₁이 값이 아닌 경우
      case _ ht₁ =>
        obtain ⟨t₁', ht₁⟩ := ht₁
        exists <{succ t₁'}>; apply_rules using ExtStlcEval
    | pred Γ t₁ h ih =>
      right; cases ih (by rfl)
       -- t₁ is a value
-- t₁이 값인 경우
      case _ ht₁ =>
        apply canonical_forms_nat at h
        obtain ⟨n, h⟩ := h ht₁; rw [h]
        exists (Tm.const (n - 1)); apply_rules using ExtStlcEval
      case _ ht₁ =>
        obtain ⟨t₁', ht₁⟩ := ht₁
        exists <{pred t₁'}>; apply_rules using ExtStlcEval
    | mult Γ t₁ t₂ h₁ h₂ ih₁ ih₂ =>
      right; cases ih₁ (by rfl)
      -- t₁ is a value
-- t₁이 값인 경우
      case _ ht₁ =>
        cases ih₂ (by rfl)
        -- t₂ is a value
-- t₂가 값인 경우
        case _ ht₂ =>
          apply canonical_forms_nat at h₁
          apply canonical_forms_nat at h₂
          let ⟨n₁, h₁⟩ := h₁ ht₁
          let ⟨n₂, h₂⟩ := h₂ ht₂
          exists (Tm.const (n₁ * n₂)); simp [h₁, h₂]
          apply_rules using ExtStlcEval
        -- t₂ is not a value
-- t₂가 값이 아닌 경우
        case _ ht₂ =>
          obtain ⟨t₂', ht₂⟩ := ht₂
          exists <{t₁ * t₂'}>; apply_rules using ExtStlcEval
      -- t₁ is not a value
-- t₁이 값이 아닌 경우
      case _ ht₁ =>
        obtain ⟨t₁', ht₁⟩ := ht₁
        exists <{t₁' * t₂}>; apply_rules using ExtStlcEval
    | ite0 Γ t₁ t₂ t₃ τ h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
      right; cases ih₁ (by rfl)
      -- t₁ is a value
-- t₁이 값인 경우
      case _ ht₁ =>
        apply canonical_forms_nat at h₁
        let ⟨n₁, h₁⟩ := h₁ ht₁
        rw [h₁]; cases n₁
        · exists t₂; apply_rules using ExtStlcEval
        · exists t₃; apply_rules using ExtStlcEval
      -- t₁ is not a value
-- t₁이 값이 아닌 경우
      case _ ht₁ =>
        obtain ⟨t₁', ht₁⟩ := ht₁
        exists <{if0 t₁' then t₂ else t₃}>
        apply_rules using ExtStlcEval
    | sumInl Γ t₁ τ₁ τ₂ h ih =>
      cases ih (by rfl)
      -- t₁ is a value
-- t₁이 값인 경우
      case _ ht₁ =>
        left; apply_rules using ExtStlcEval
      -- t₁ is not a value
-- t₁이 값이 아닌 경우
      case _ ht₁ =>
        obtain ⟨t₁', ht₁⟩ := ht₁
        right; exists <{inl τ₂ t₁'}>; apply_rules using ExtStlcEval
    | sumInr Γ t₂ τ₁ τ₂ h ih =>
      cases ih (by rfl)
      -- t₁ is a value
-- t₁이 값인 경우
      case _ ht₁ =>
        left; apply_rules using ExtStlcEval
      -- t₁ is not a value
-- t₁이 값이 아닌 경우
      case _ ht₁ =>
        obtain ⟨t₂', ht₁⟩ := ht₁
        right; exists <{inr τ₁ t₂'}>; apply_rules using ExtStlcEval
    | sumCase Γ x₁ x₂ τ₁ τ₂ τ₃ t t₁ t₂ h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
      right; cases ih₁ (by rfl)
      -- t₁ is a value
-- t₁이 값인 경우
      case _ ht =>
        apply canonical_forms_sum at h₁
        obtain ⟨v, hv, hl | hr⟩ := h₁ ht
        · rw [hl]; exists <{ [x₁ := v] t₁ }>
          apply_rules using ExtStlcEval
        · rw [hr]; exists <{ [x₂ := v] t₂ }>
          apply_rules using ExtStlcEval
      -- t₁ is not a value
-- t₁이 값이 아닌 경우
      case _ ht =>
        obtain ⟨t', ht⟩ := ht
        exists <{case t' of inl x₁ => t₁ | inr x₂ => t₂}>
        apply_rules using ExtStlcEval
    | listCons Γ t₁ t₂ τ₁ h₁ h₂ ih₁ ih₂ =>
      cases ih₁ (by rfl)
      -- t₁ is a value
-- t₁이 값인 경우
      case _ ht₁ =>
        cases ih₂ (by rfl)
        -- t₂ is a value
-- t₂가 값인 경우
        case _ ht₂ =>
          left; apply_rules using ExtStlcEval
        -- t₂ is not a value
-- t₂가 값이 아닌 경우
        case _ ht₂ =>
          obtain ⟨t₂', ht₂⟩ := ht₂
          right; exists <{t₁ :: t₂'}>; apply_rules using ExtStlcEval
      -- t₁ is not a value
-- t₁이 값이 아닌 경우
      case _ ht₁ =>
        obtain ⟨t₁', ht₁⟩ := ht₁
        right; exists <{t₁' :: t₂}>; apply_rules using ExtStlcEval
    | listCase Γ t₁ t₂ t₃ x₁ x₂ τ₁ τ₂ h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
        right; cases ih₁ (by rfl)
        -- t₁ is a value
-- t₁이 값인 경우
        case _ ht =>
          apply canonical_forms_list at h₁
          obtain hnil | ⟨v₁, v₂, hv₁, hv₂, h⟩ := h₁ ht
          · rw [hnil]; exists t₂; apply_rules using ExtStlcEval
          · rw [h]; exists <{ [x₂ := v₂] [x₁ := v₁] t₃ }>; apply_rules using ExtStlcEval
        -- t₁ is not a value
-- t₁이 값이 아닌 경우
        case _ ht =>
          obtain ⟨t', ht⟩ := ht
          exists <{case t' of nil => t₂ | x₁ :: x₂ => t₃}>; apply_rules using ExtStlcEval
    -- complete the proof
-- 증명을 완성한다.
    --  FILL IN HERE

--  (End of exercise)
-- (연습문제 끝)

--  Through the power of automation, the weakening proof is exactly the
--  same as for the original STLC.
-- 자동화 덕분에 약화 정리의 증명은 원래 STLC에서 썼던 증명과 완전히 같다.

theorem weakening {Γ Γ' : Context} {t : Tm} {τ : Ty}
    (hi : Γ ⊆ Γ')
    (ht : <{ Γ ⊢ t ⦂ τ }>) :
    <{ Γ' ⊢ t ⦂ τ }> := by
  induction ht generalizing Γ' with
    (apply_rules [PartialMap.update_subset] using ExtStlcTyping)

theorem weakening_empty {Γ : Context} {t : Tm} {τ : Ty}
    (ht : <{ ∅ ⊢ t ⦂ τ }>) :
    <{ Γ ⊢ t ⦂ τ }> := by
  apply weakening (Γ := ∅)
  · intros x b contra
    contradiction
  · assumption

--  ### Exercise (2 stars): STLCExtended.substitution_preserves_typing ⭐⭐
-- ### 연습문제(별 2개): STLCExtended.substitution_preserves_typing ⭐⭐

--  Complete the proof of `substitution_preserves_typing`
-- `substitution_preserves_typing`의 증명을 완성한다.

theorem substitution_preserves_typing (Γ : Context) (x : String)
    (τ₁ : Ty) (t v : Tm) (τ : Ty)
    (ht : <{ x ↦ τ₁ ; Γ ⊢ t ⦂ τ }>)
    (hv : <{ ∅ ⊢ v ⦂ τ₁ }>) :
    <{ Γ ⊢ [x := v] t ⦂ τ }> := by
  sorry

--  ### Exercise (3 stars): STLCExtended.preservation ⭐⭐⭐
-- ### 연습문제(별 3개): STLCExtended.preservation ⭐⭐⭐

--  Complete the proof of `preservation`:
-- `preservation`의 증명을 완성해 보자.

theorem preservation (t t' : Tm) (τ : Ty)
    (ht : <{ ∅ ⊢ t ⦂ τ }>)
    (he : t ⟶ t') :
    <{ ∅ ⊢ t' ⦂ τ }> := by

    generalize heq : (∅ : Context) = Γ at ht
    induction ht generalizing t' with (subst_vars; first
      -- discharge the goals where `t` doesn't step
-- `t`가 한 단계 진행하지 않는 경우의 목표를 해결한다.
      | inversion he <;> constructor <;> simp_all; done
      | try (inversion he; apply_rules using ExtStlcTyping; done))
    | app Γ τ₁ τ₂ t₁ t₂ h₁ h₂ ih₁ ih₂ =>
      inversion he with (try (constructor <;> apply_rules; done))
      | appAbs _ h =>
          apply substitution_preserves_typing (τ₁:=τ₂)
          · inversion h₁; assumption
          · simp_all
    | ite0 Γ t₁ t₂ t₃ τ h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
      inversion he <;> first
      | constructor <;> simp_all
      | simp_all
    | sumCase Γ x₁ x₂ τ₁ τ₂ τ₃ t t₁ t₂ h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
      inversion he with
      | sumCase => constructor <;> apply_rules
      | sumCaseInl =>
        apply substitution_preserves_typing (τ₁:=τ₁)
        assumption
        inversion h₁; trivial
      | sumCaseInr =>
        apply substitution_preserves_typing (τ₁:=τ₂)
        assumption
        inversion h₁; trivial
    | listCase Γ t₁ t₂ t₃ x₁ x₂ τ₁ τ₂ h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
      inversion he with
      | listCase₁ => constructor <;> apply_rules
      | listCaseNil => trivial
      | listCaseCons =>
        apply substitution_preserves_typing (τ₁:= <{[ τ₁ ]}>)
        apply substitution_preserves_typing (τ₁:=τ₁)
        assumption
        inversion h₁; trivial
        inversion h₁; trivial
    -- Complete the proof...
-- 증명을 완성한다.
    --  FILL IN HERE

--  (End of exercise)
-- (연습문제 끝)

end StlcExtended

-- Source revision: 57ee1a8, committed 2026-12-03 15:09 UTC
-- 원본 리비전: 57ee1a8, 커밋 시각: 2026-12-03 15:09 UTC

-- Rocq 원문 (MoreStlc.v)
-- (** * MoreStlc: More on the Simply Typed Lambda-Calculus *)
-- * MoreStlc: 단순 타입 람다 계산의 확장
-- 
-- Set Warnings "-notation-overridden,-parsing".
-- From PLF Require Import Maps.
-- From PLF Require Import Types.
-- From PLF Require Import Smallstep.
-- From PLF Require Import Stlc.
-- 
-- (* ################################################################# *)
-- (** * Simple Extensions to STLC *)
-- * STLC에 기본 기능 추가하기
-- 
-- (** The simply typed lambda-calculus has a rich enough structure to make
--     its theoretical properties interesting, but it is not much of a
--     programming language!
-- 단순 타입 람다 계산은 이론적 성질을 살펴보기에 충분히 풍부한 구조를 갖췄지만, 프로그래밍 언어로
-- 쓰기에는 기능이 빈약하다.
-- 
--     In this chapter, we begin to close the gap with real-world languages by
--     introducing a number of familiar features that have straightforward
--     treatments at the level of typing. *)
-- 이 장에서는 실제 언어에서 익숙하게 쓰는 기능 가운데 타입 규칙을 비교적 간단하게 정의할 수 있는
-- 것부터 추가한다.
-- 
-- (* ================================================================= *)
-- (** ** Numbers *)
-- ** 수
-- 
-- (** As we saw in the [STLCArith] exercises at the end of the [StlcProp]
--     chapter, adding types, constants, and primitive operations for
--     natural numbers is easy -- basically just a matter of combining
--     the [Types] and [Stlc] chapters.  Adding more realistic
--     numeric types like machine integers and floats is also
--     straightforward, though of course the specifications of the
--     numeric primitives become more fiddly. *)
-- [StlcProp] 장 끝의 [STLCArith] 연습문제에서 보았듯이, 자연수 타입과 상수, 기본 연산을 추가하려면
-- [Types] 장과 [Stlc] 장에서 다룬 내용을 결합하면 된다. 기계 정수나 부동소수점 수처럼 실제
-- 언어에서 쓰는 수 타입도 비슷하게 추가할 수 있다. 다만 기본 연산의 동작을 명세할 때는 더 많은
-- 세부 사항을 다뤄야 한다.
-- 
-- (* ================================================================= *)
-- (** ** Let Bindings *)
-- ** Let 바인딩
-- 
-- (** When writing a complex expression, it is useful to be able
--     to give names to some of its subexpressions to avoid repetition
--     and increase readability.  Most languages provide one or more ways
--     of doing this.  In OCaml (and Rocq), for example, we can write [let
--     x=t1 in t2] to mean "reduce the expression [t1] to a value and
--     bind the name [x] to this value while reducing [t2]."
-- 복잡한 식을 쓸 때 부분식에 이름을 붙이면 같은 식을 반복하지 않아도 되고 코드를 읽기도 쉽다.
-- 대부분의 언어가 이를 지원한다. 예를 들어 OCaml과 Rocq에서 쓰는 [let x=t1 in t2]는 “식 [t1]을
-- 값으로 환원하고, [t2]를 환원하는 동안 이름 [x]를 그 값에 바인딩한다”는 뜻을 나타낼 수 있다.
-- 
--     Our [let]-binder follows OCaml in choosing a standard
--     _call-by-value_ evaluation order, where the [let]-bound term must
--     be fully reduced before reduction of the [let]-body can begin.
--     The typing rule [T_Let] tells us that the type of a [let] can be
--     calculated by calculating the type of the [let]-bound term,
--     extending the context with a binding with this type, and in this
--     enriched context calculating the type of the body (which is then
--     the type of the whole [let] expression).
-- 여기서 [let]은 OCaml처럼 _값에 의한 호출_ 순서로 평가한다. 바인딩할 항을 값까지 환원한 다음에야
-- 본문을 환원하기 시작한다. 타입 규칙 [T_Let]도 비슷한 순서로 읽을 수 있다. 먼저 바인딩할 항의
-- 타입을 구하고, 그 타입을 갖는 바인딩을 문맥에 추가한다. 이 문맥에서 구한 본문의 타입이 [let] 식
-- 전체의 타입이다.
-- 
--     At this point in the book, it's probably easier simply to look at
--     the rules defining this new feature than to wade through a lot of
--     English text conveying the same information.  Here they are: *)
-- 여기까지 읽었다면 긴 설명보다 새 기능을 정의하는 규칙을 직접 보는 편이 더 쉬울 것이다.
-- 
-- (** Syntax:
-- 구문
-- 
--        t ::=                Terms
--            | ...               (other terms same as before)
--            | let x=t1 in t2    let-binding
-- *)
-- 
-- (**
--     Reduction:
-- 환원
-- 
--                                  t1 --> t1'
--                      ----------------------------------               (ST_Let1)
--                      let x=t1 in t2 --> let x=t1' in t2
-- 
--                         ----------------------------              (ST_LetValue)
--                         let x=v1 in t2 --> [x:=v1]t2
-- 
--     Typing:
-- 타입 규칙
-- 
--              Gamma |-- t1 \in T1      x|->T1; Gamma |-- t2 \in T2
--              ----------------------------------------------------      (T_Let)
--                         Gamma |-- let x=t1 in t2 \in T2
-- *)
-- 
-- (* ================================================================= *)
-- (** ** Pairs *)
-- ** 쌍
-- 
-- (** Our functional programming examples in Rocq have made
--     frequent use of _pairs_ of values.  The type of such a pair is
--     called a _product type_.
-- 지금까지 살펴본 Rocq 함수형 프로그래밍 예제에서는 두 값을 묶은 _쌍_을 자주 사용했다. 이런 쌍의
-- 타입을 _곱 타입_이라고 한다.
-- 
--     The formalization of pairs is almost too simple to be worth
--     discussing.  However, let's look briefly at the various parts of
--     the definition to emphasize the common pattern. *)
-- 쌍을 형식화하는 방법은 간단하다. 앞으로도 반복해서 쓸 정의 방식을 익히기 위해 각 부분을
-- 살펴보자.
-- 
-- (** In Rocq, the primitive way of extracting the components of a pair
--     is _pattern matching_.  An alternative is to take [fst] and
--     [snd] -- the first- and second-projection operators -- as
--     primitives.  Just for fun, let's do our pairs this way.  For
--     example, here's how we'd write a function that takes a pair of
--     numbers and returns the pair of their sum and difference:
-- Rocq에서 쌍의 성분을 꺼내는 기본 방법은 _패턴 매칭_이다. 다른 방법으로는 첫째와 둘째 성분을
-- 돌려주는 [fst]와 [snd]를 기본 사영 연산으로 둘 수 있다. 여기서는 후자를 써 보자. 예를 들어 두
-- 수의 쌍에서 합과 차의 쌍을 구하는 함수는 다음처럼 쓴다.
-- 
--        \x : Nat*Nat,
--           let sum = x.fst + x.snd in
--           let diff = x.fst - x.snd in
--           (sum,diff)
-- *)
-- 
-- (** Adding pairs to the simply typed lambda-calculus, then, involves
--     adding two new forms of term -- pairing, written [(t1,t2)], and
--     projection, written [t.fst] for the first projection from [t] and
--     [t.snd] for the second projection -- plus one new type constructor,
--     [T1*T2], called the _product_ of [T1] and [T2].  *)
-- 단순 타입 람다 계산에 쌍을 추가하려면 몇 가지 새 구문이 필요하다. [(t1,t2)]로 두 항을 묶고
-- [t.fst]와 [t.snd]로 [t]의 첫째와 둘째 성분을 꺼낸다. 새 타입 생성자 [T1*T2]를 [T1]과 [T2]의
-- _곱_이라고 한다.
-- 
-- (** Syntax:
-- 구문
-- 
--        t ::=                Terms
--            | ...
--            | (t1,t2)           pair
--            | t0.fst            first projection
--            | t0.snd            second projection
-- 
--        v ::=                Values
--            | ...
--            | (v1,v2)           pair value
-- 
--        T ::=                Types
--            | ...
--            | T1 * T2           product type
-- *)
-- 
-- (** For reduction, we need several new rules specifying how pairs and
--     projection behave.
-- 쌍과 사영을 어떻게 환원할지 정하려면 몇 가지 규칙이 더 필요하다.
-- 
--                               t1 --> t1'
--                          --------------------                        (ST_Pair1)
--                          (t1,t2) --> (t1',t2)
-- 
--                               t2 --> t2'
--                          --------------------                        (ST_Pair2)
--                          (v1,t2) --> (v1,t2')
-- 
--                                t0 --> t0'
--                            ------------------                        (ST_Fst1)
--                            t0.fst --> t0'.fst
-- 
--                           ------------------                       (ST_FstPair)
--                           (v1,v2).fst --> v1
-- 
--                                t0 --> t0'
--                            ------------------                        (ST_Snd1)
--                            t0.snd --> t0'.snd
-- 
--                           ------------------                       (ST_SndPair)
--                           (v1,v2).snd --> v2
-- *)
-- 
-- (** Rules [ST_FstPair] and [ST_SndPair] say that, when a fully
--     reduced pair meets a first or second projection, the result is
--     the appropriate component.  The congruence rules [ST_Fst1] and
--     [ST_Snd1] allow reduction to proceed under projections, when the
--     term being projected from has not yet been fully reduced.
--     [ST_Pair1] and [ST_Pair2] reduce the parts of pairs: first the
--     left part, and then -- when a value appears on the left -- the right
--     part.  The ordering arising from the use of the metavariables [v]
--     and [t] in these rules enforces a left-to-right evaluation
--     strategy for pairs.  (Note the implicit convention that
--     metavariables like [v] and [v1] can only denote values.)  We've
--     also added a clause to the definition of values, above, specifying
--     that [(v1,v2)] is a value.  The fact that the components of a pair
--     value must themselves be values ensures that a pair passed as an
--     argument to a function will be fully reduced before the function
--     body starts executing. *)
-- [ST_FstPair]와 [ST_SndPair]는 값까지 환원한 쌍을 사영하면 해당 성분이 나온다는 규칙이다. 합동
-- 규칙 [ST_Fst1]과 [ST_Snd1]은 사영 대상이 아직 값이 아닐 때 그 항을 먼저 환원하게 한다.
-- [ST_Pair1]로 쌍의 왼쪽 성분을 환원하고, 왼쪽이 값이 된 뒤 [ST_Pair2]로 오른쪽을 환원한다.
-- 메타변수 [v]와 [t]를 구별해 쓰면 왼쪽에서 오른쪽으로 평가 순서가 정해진다. 여기서 [v]와 [v1]은
-- 관례상 값만을 가리킨다. 값의 정의에는 [(v1,v2)]도 값이라는 절을 추가했다. 쌍이 값이려면 두
-- 성분이 모두 값이어야 하므로, 쌍을 함수에 인자로 넘기면 본문 실행 전에 쌍 전체의 환원이 끝난다.
-- 
-- (** The typing rules for pairs and projections are straightforward.
-- 쌍과 사영의 타입 규칙은 간단하다.
-- 
--               Gamma |-- t1 \in T1     Gamma |-- t2 \in T2
--               -------------------------------------------              (T_Pair)
--                       Gamma |-- (t1,t2) \in T1*T2
-- 
--                         Gamma |-- t0 \in T1*T2
--                         -----------------------                        (T_Fst)
--                         Gamma |-- t0.fst \in T1
-- 
--                         Gamma |-- t0 \in T1*T2
--                         -----------------------                        (T_Snd)
--                         Gamma |-- t0.snd \in T2
-- *)
-- 
-- (** [T_Pair] says that [(t1,t2)] has type [T1*T2] if [t1] has
--     type [T1] and [t2] has type [T2].  Conversely, [T_Fst] and [T_Snd]
--     tell us that, if [t0] has a product type [T1*T2] (i.e., if it
--     will reduce to a pair), then the types of the projections from
--     this pair are [T1] and [T2]. *)
-- [T_Pair] 규칙에 따르면 [t1]의 타입이 [T1]이고 [t2]의 타입이 [T2]이면 [(t1,t2)]의 타입은 [T1*T2]다.
-- 반대로 [T_Fst]와 [T_Snd]는 [t0]의 타입이 [T1*T2]여서 [t0]가 쌍으로 환원될 때 두 사영의 타입이
-- 각각 [T1], [T2]라고 말한다.
-- 
-- (* ================================================================= *)
-- (** ** Unit *)
-- ** 단위 타입
-- 
-- (** Another handy base type, found especially in functional languages,
--     is the singleton type [Unit].
-- 함수형 언어에서 흔히 볼 수 있는 또 다른 유용한 기본 타입은 원소가 하나뿐인 [Unit]이다.
-- 
--     It has a single element -- the term constant [unit] (with a small
--     [u]) -- and a typing rule making [unit] an element of [Unit].  We
--     also add [unit] to the set of possible values -- indeed, [unit] is
--     the _only_ possible result of reducing an expression of type
--     [Unit]. *)
-- [Unit]에는 소문자 [u]로 시작하는 항 상수 [unit] 하나만 값으로 들어 있다. 타입 규칙은 [unit]의
-- 타입을 [Unit]으로 정한다. 값의 정의에도 [unit]을 추가한다. 타입이 [Unit]인 식을 끝까지 환원하면
-- 얻을 수 있는 결과는 [unit]뿐이다.
-- 
-- (** Syntax:
-- 구문
-- 
--        t ::=                Terms
--            | ...               (other terms same as before)
--            | unit              unit
-- 
--        v ::=                Values
--            | ...
--            | unit              unit value
-- 
--        T ::=                Types
--            | ...
--            | Unit              unit type
-- 
--     Typing:
-- 타입 규칙
-- 
--                          -----------------------                       (T_Unit)
--                          Gamma |-- unit \in Unit
-- *)
-- 
-- (** It may seem a little strange to bother defining a type that
--     has just one element -- after all, wouldn't every computation
--     living in such a type be trivial?
-- 원소가 하나뿐인 타입을 굳이 정의하는 것이 이상해 보일 수도 있다. 그런 타입에서는 어떤 계산을
-- 해도 결과가 뻔하지 않을까?
-- 
--     This is a fair question, and indeed in the STLC the [Unit] type is
--     not especially critical (though we'll see two uses for it below).
--     Where [Unit] really comes in handy is in richer languages with
--     _side effects_ -- e.g., assignment statements that mutate
--     variables or pointers, exceptions and other sorts of nonlocal
--     control structures, etc.  In such languages, it is convenient to
--     have a type for the (trivial) result of an expression that is
--     evaluated only for its effect. *)
-- 타당한 의문이다. STLC에서는 [Unit]의 비중이 크지 않다. 그래도 아래에서 쓰임새 두 가지를
-- 살펴본다. [Unit]이 특히 유용한 곳은 _부수 효과_가 있는 더 풍부한 언어다. 예를 들어 변수나
-- 포인터가 가리키는 값을 바꾸는 대입문, 예외를 비롯해 실행 흐름을 다른 곳으로 옮기는 제어 구조가
-- 있다. 이런 언어에서는 효과를 일으키려고 평가하는 식에도 형식적인 결과를 나타낼 타입이 있으면
-- 편리하다.
-- 
-- (** No! For instance (\x:Unit,x) unit is also a _term_ of type unit. *)
-- 아니다. 예를 들어 (\x:Unit,x) unit 역시 타입이 unit인 _항_이다.
-- 
-- (* ================================================================= *)
-- (** ** Sums *)
-- ** 합 타입
-- 
-- (** Many programs need to deal with values that can take two distinct
--    forms.  For example, we might identify students in a university
--    database using _either_ their name _or_ their id number. A search
--    function might return _either_ a matching value _or_ an error code.
-- 프로그램은 서로 다른 두 형태 중 하나를 취하는 값을 다뤄야 할 때가 많다. 대학 데이터베이스에서는
-- 이름이나 학번으로 학생을 식별하고, 검색 함수는 조건에 맞는 값이나 오류 코드를 반환할 수 있다.
-- 
--    These are specific examples of a binary _sum type_ (sometimes called
--    a _disjoint union_), which describes a set of values drawn from
--    one of two given types, e.g.:
-- 이들은 모두 이항 _합 타입_의 예다. _분리합_이라고도 부르는 합 타입은 주어진 두 타입 중 하나에서
-- 가져온 값들의 집합을 나타낸다. 예를 들어 다음과 같다.
-- 
--        Nat + Bool
-- *)
-- (** We create elements of these types by _tagging_ elements of
--     the component types.  For example, if [n] is a [Nat] then [inl n]
--     is an element of [Nat+Bool]; similarly, if [b] is a [Bool] then
--     [inr b] is a [Nat+Bool].  The names of the tags [inl] and [inr]
--     arise from thinking of them as functions
-- 합 타입의 원소는 각 성분 타입의 원소에 _태그_를 붙여 만든다. 예를 들어 [n]의 타입이 [Nat]이면
-- [inl n]은 [Nat+Bool]의 원소이고, [b]의 타입이 [Bool]이면 [inr b]도 [Nat+Bool]의 원소다. [inl]과
-- [inr]이라는 이름은 두 태그를 다음과 같은 함수로 보는 데서 왔다.
-- 
--        inl \in Nat  -> Nat + Bool
--        inr \in Bool -> Nat + Bool
-- 
--     that "inject" elements of [Nat] or [Bool] into the left and right
--     components of the sum type [Nat+Bool].  (But note that we don't
--     actually treat them as functions in the way we formalize them:
--     [inl] and [inr] are keywords, and [inl t] and [inr t] are primitive
--     syntactic forms, not function applications.) *)
-- 이 함수들은 [Nat]과 [Bool]의 원소를 각각 합 타입 [Nat+Bool]의 왼쪽과 오른쪽으로 ‘주입’한다. 다만
-- 실제 형식화에서 [inl], [inr]은 키워드다. [inl t]와 [inr t]는 함수 적용과 구별되는 기본 구문
-- 형식이다.
-- 
-- (** In general, the elements of a type [T1 + T2] consist of the
--     elements of [T1] tagged with the token [inl], plus the elements of
--     [T2] tagged with [inr]. *)
-- 일반적으로 타입 [T1 + T2]의 원소는 [T1]의 원소에 [inl]을 붙인 값과 [T2]의 원소에 [inr]을 붙인
-- 값으로 이루어진다.
-- 
-- (** As we've seen in Rocq programming, one important use of sums is
--     signaling errors:
-- Rocq으로 프로그래밍할 때 보았듯이 합 타입은 오류를 나타내는 데도 쓰인다.
-- 
--       div \in Nat -> Nat -> (Nat + Unit)
--       div =
--         \x:Nat, \y:Nat,
--           if iszero y then
--             inr unit
--           else
--             inl ...
-- *)
-- (** The type [Nat + Unit] above is in fact isomorphic to [option
--     nat] in Rocq -- i.e., it's easy to write functions that translate
--     back and forth. *)
-- 위의 [Nat + Unit]은 Rocq의 [option nat]과 동형이다. 두 타입의 값을 서로 변환하고 원래 값으로
-- 되돌리는 함수를 쉽게 작성할 수 있다.
-- 
-- (** To _use_ elements of sum types, we introduce a [case]
--     construct (a very simplified form of Rocq's [match]) to destruct
--     them. For example, the following procedure converts a [Nat+Bool]
--     into a [Nat]:
-- 합 타입의 원소를 _사용_할 때는 Rocq의 [match]를 단순화한 [case]로 값을 분해한다. 예를 들어 다음
-- 함수는 [Nat+Bool] 값을 [Nat] 값으로 바꾼다.
-- 
--     getNat \in Nat+Bool -> Nat
--     getNat =
--       \x:Nat+Bool,
--         case x of
--           inl n => n
--         | inr b => if b then 1 else 0
-- *)
-- 
-- (** More formally... *)
-- 이를 형식적으로 쓰면 다음과 같다.
-- 
-- (** Syntax:
-- 구문
-- 
--        t ::=                Terms
--            | ...               (other terms same as before)
--            | inl T2 t1         tagging (left)
--            | inr T1 t2         tagging (right)
--            | case t0 of        case analysis
--                inl x1 => t1
--              | inr x2 => t2
-- 
--        v ::=                Values
--            | ...
--            | inl T2 v1         tagged value (left)
--            | inr T1 v2         tagged value (right)
-- 
--        T ::=                Types
--            | ...
--            | T1 + T2           sum type
-- *)
-- 
-- (** Reduction:
-- 환원
-- 
--                                t1 --> t1'
--                         ------------------------                       (ST_Inl)
--                         inl T2 t1 --> inl T2 t1'
-- 
--                                t2 --> t2'
--                         ------------------------                       (ST_Inr)
--                         inr T1 t2 --> inr T1 t2'
-- 
--                                t0 --> t0'
--                -------------------------------------------            (ST_Case)
--                 case t0 of inl x1 => t1 | inr x2 => t2 -->
--                case t0' of inl x1 => t1 | inr x2 => t2
-- 
--             -----------------------------------------------        (ST_CaseInl)
--             case (inl T2 v1) of inl x1 => t1 | inr x2 => t2
--                            -->  [x1:=v1]t1
-- 
--             -----------------------------------------------        (ST_CaseInr)
--             case (inr T1 v2) of inl x1 => t1 | inr x2 => t2
--                            -->  [x2:=v2]t2
-- *)
-- 
-- (** Typing:
-- 타입 규칙
-- 
--                           Gamma |-- t1 \in T1
--                    -------------------------------                      (T_Inl)
--                    Gamma |-- inl T2 t1 \in T1 + T2
-- 
--                           Gamma |-- t2 \in T2
--                    --------------------------------                     (T_Inr)
--                     Gamma |-- inr T1 t2 \in T1 + T2
-- 
--                         Gamma |-- t0 \in T1+T2
--                      x1|->T1; Gamma |-- t1 \in T3
--                      x2|->T2; Gamma |-- t2 \in T3
--          -------------------------------------------------------        (T_Case)
--          Gamma |-- case t0 of inl x1 => t1 | inr x2 => t2 \in T3
-- 
--     We use the type annotations on [inl] and [inr] to make the typing
--     relation deterministic (each term has at most one type), as we
--     did for functions. *)
-- 함수에서와 마찬가지로 [inl]과 [inr]에 타입을 명시해 타이핑 관계가 결정적이게 한다. 즉, 한 항에
-- 부여할 수 있는 타입은 많아야 하나다.
-- 
-- (** Without this extra information, the typing rule [T_Inl], for
--     example, would have to say that, once we have shown that [t1] is
--     an element of type [T1], we can derive that [inl t1] is an element
--     of [T1 + T2] for _any_ type [T2].  For example, we could derive both
--     [inl 5 : Nat + Nat] and [inl 5 : Nat + Bool] (and infinitely many
--     other types).  This peculiarity (technically, a failure of
--     uniqueness of types) would mean that we cannot build a
--     typechecking algorithm simply by "reading the rules from bottom to
--     top" as we could for all the other features seen so far.
-- 이 정보가 없으면 [T_Inl] 규칙은 다음과 같아야 한다. [t1]이 [T1]의 원소임을 보였다면 _어떤_ 타입
-- [T2]를 골라도 [inl t1]이 [T1 + T2]의 원소라고 유도할 수 있다. 예를 들어 [inl 5 : Nat + Nat]과
-- [inl 5 : Nat + Bool]을 모두 유도할 수 있고, 이 밖에도 가능한 타입이 무한히 많다. 이렇게 타입의
-- 유일성이 깨지면 지금까지처럼 규칙을 아래에서 위로 읽는 것만으로는 타입 검사 알고리즘을 만들 수
-- 없다.
-- 
--     There are various ways to deal with this difficulty.  One simple
--     one -- which we've adopted here -- forces the programmer to
--     explicitly annotate the "other side" of a sum type when performing
--     an injection.  This is a bit heavy for programmers (so real
--     languages adopt other solutions), but it is easy to understand and
--     formalize. *)
-- 이 문제를 해결하는 방법은 여러 가지다. 여기서는 주입할 때 프로그래머가 합 타입의 ‘반대쪽’ 타입을
-- 명시하게 한다. 코드를 쓰는 사람에게는 번거로워서 실제 언어에서는 다른 해법을 쓰지만, 이해하고
-- 형식화하기에는 간단하다.
-- 
-- (* ================================================================= *)
-- (** ** Lists *)
-- ** 리스트
-- 
-- (** The typing features we have seen can be classified into
--     _base types_ like [Bool], and _type constructors_ like [->] and
--     [*] that build new types from old ones.  Another useful type
--     constructor is [List].  For every type [T], the type [List T]
--     describes finite-length lists whose elements are drawn from [T].
-- 지금까지 본 타입은 [Bool] 같은 _기본 타입_과 [->], [*]처럼 기존 타입으로 새 타입을 만드는 _타입
-- 생성자_로 분류할 수 있다. [List]도 유용한 타입 생성자다. 임의의 타입 [T]에 대해 [List T]는 각
-- 원소가 [T]에 속하고 길이가 유한한 리스트의 타입이다.
-- 
--     In principle, we could encode lists using pairs, sums, unit, and
--     _recursive_ types. But giving semantics to recursive types is
--     non-trivial. Instead, we'll just discuss the special case of lists
--     directly.
-- 원칙적으로 쌍, 합, 단위 타입, _재귀 타입_을 조합해 리스트를 표현할 수도 있다. 하지만 재귀 타입에
-- 의미를 부여하는 일은 간단하지 않으므로 여기서는 리스트만 따로 다룬다.
-- 
--     Below we give the syntax, semantics, and typing rules for lists.
--     Except for the fact that explicit type annotations are mandatory
--     on [nil] and cannot appear on [cons], these lists are essentially
--     identical to those we built in Rocq.  We use [case], rather than
--     [head] and [tail] operators, to destruct lists, to avoid dealing
--     with questions like "what is the [head] of the empty list?" *)
-- 다음은 리스트의 구문, 의미론, 타입 규칙이다. [nil]에는 반드시 타입을 명시하고 [cons]에는 명시할
-- 수 없다는 점을 제외하면 Rocq에서 만들었던 리스트와 거의 같다. 리스트는 [case]로 분해한다. 그러면
-- [head]와 [tail] 연산자를 둘 때 생기는 ‘빈 리스트의 [head]는 무엇인가?’와 같은 문제를 피할 수
-- 있다.
-- 
-- (** For example, here is a function that calculates the sum of
--     the first two elements of a list of numbers:
-- 예를 들어 다음 함수는 수로 이루어진 리스트의 첫 두 원소를 더한다.
-- 
--       \x:List Nat,
--       case x of
--         nil   => 0
--         | a::x' => case x' of
--                      nil    => a
--                      | b::x'' => a+b
-- *)
-- 
-- (**
--     Syntax:
-- 구문
-- 
--        t ::=                Terms
--            | ...
--            | nil T             empty list
--            | t1 :: t2          cons
--            | case t1 of        case analysis
--                nil      => t2
--                | xh::xt => t3
-- 
--        v ::=                Values
--            | ...
--            | nil T             nil value
--            | v1 :: v2          cons value
-- 
--        T ::=                Types
--            | ...
--            | List T            list of Ts
-- *)
-- 
-- (** Reduction:
-- 환원
-- 
--                                 t1 --> t1'
--                        --------------------------                    (ST_Cons1)
--                          t1 :: t2 --> t1' :: t2
-- 
--                                 t2 --> t2'
--                        --------------------------                    (ST_Cons2)
--                          v1 :: t2 --> v1 :: t2'
-- 
--                               t1 --> t1'
--                 -------------------------------------------         (ST_Lcase1)
--                  (case t1 of nil => t2 | xh::xt => t3) -->
--                 (case t1' of nil => t2 | xh::xt => t3)
-- 
--                ------------------------------------------          (ST_LcaseNil)
--                (case nil T1 of nil => t2 | xh::xt => t3)
--                                 --> t2
-- 
--               -------------------------------------------         (ST_LcaseCons)
--               (case (vh::vt) of nil => t2 | xh::xt => t3)
--                           --> [xh:=vh][xt:=vt]t3
-- *)
-- 
-- (** Typing:
-- 타입 규칙
-- 
--                         ----------------------------                    (T_Nil)
--                         Gamma |-- nil T1 \in List T1
-- 
--             Gamma |-- t1 \in T1      Gamma |-- t2 \in List T1
--             -------------------------------------------------           (T_Cons)
--                     Gamma |-- t1 :: t2 \in List T1
-- 
--                         Gamma |-- t1 \in List T1
--                         Gamma |-- t2 \in T2
--                 (xh|->T1; xt|->List T1; Gamma) |-- t3 \in T2
--           ----------------------------------------------------         (T_Lcase)
--           Gamma |-- (case t1 of nil => t2 | xh::xt => t3) \in T2
-- *)
-- 
-- (* ================================================================= *)
-- (** ** General Recursion *)
-- ** 일반 재귀
-- 
-- (** Another facility found in most programming languages (including
--     Rocq) is the ability to define recursive functions.  For example,
--     we would like to be able to define and use the factorial function
--     like this:
-- Rocq을 비롯한 대부분의 프로그래밍 언어에서 재귀 함수를 정의할 수 있다. 예를 들어 팩토리얼 함수를
-- 다음처럼 정의하고 사용하고 싶다고 하자.
-- 
--       let fact = \x:Nat,
--                    if x=0 then 1 else x * (fact (pred x))) in
--       fact 3.
-- 
--    Note that the right-hand side of this binder mentions [fact], the
--    variable being bound -- something that is not allowed according
--    to the way we defined [let] above. *)
-- 이 바인딩의 오른쪽에는 지금 바인딩하려는 변수 [fact]가 등장한다. 앞에서 정의한 [let]으로는
-- 이렇게 쓸 수 없다.
-- 
-- (** (The body of a [let] is typechecked in the same context as the
--    [let] itself, which means that the recursive occurrence of [fact] in the
--    body will not have a type in the context when it is looked up by the
--    [T_Var] rule.) *)
-- [let]에서 바인딩할 함수의 본문은 [let] 식 자체와 같은 문맥에서 타입을 검사한다. 따라서 [T_Var]
-- 규칙으로 본문에 재귀적으로 등장하는 [fact]를 조회해도 그 문맥에는 [fact]의 타입이 없다.
-- 
-- (** Changing the [let] rule to handle "recursive definitions"
--    like this is possible, but it requires some extra effort -- e.g.,
--    passing around an extra "environment" of recursive function
--    definitions in the definition of the [step] relation.  We're going
--    to take a simpler path here. *)
-- 이런 재귀 정의를 처리하도록 [let] 규칙을 바꿀 수도 있다. 다만 [step] 관계를 정의할 때 재귀 함수
-- 정의를 담은 ‘환경’을 추가로 전달하는 등 작업이 더 필요하다. 여기서는 간단한 방법을 택한다.
-- 
-- (** Here is another way of presenting recursive functions that is
--     a bit more verbose but equally powerful and much more straightforward
--     to formalize: instead of writing recursive definitions, we will define
--     a _fixed-point operator_ called [fix] that performs the "unfolding"
--     of the recursive definition in the right-hand side as needed, during
--     reduction.
-- 조금 더 길게 쓰더라도 표현력은 같고 형식화는 훨씬 쉬운 방법이 있다. 재귀 정의를 직접 쓰는 대신
-- [fix]라는 _고정점 연산자_를 정의하고, 환원 과정에서 필요할 때 오른쪽의 재귀 정의를 한 번씩
-- 펼치게 한다.
-- 
--     For example, instead of
-- 예를 들어 다음과 같이 쓰던 식을
-- 
--       fact = \x:Nat,
--                 if x=0 then 1 else x * (fact (pred x)))
-- 
--     we will write:
-- 다음처럼 쓴다.
-- 
--       fact =
--           fix
--             (\f:Nat->Nat,
--                \x:Nat,
--                   if x=0 then 1 else x * (f (pred x)))
-- *)
-- 
-- (** We can derive the latter from the former as follows:
-- 앞의 정의에서 뒤의 식을 얻는 과정은 다음과 같다.
-- 
--       - In the right-hand side of the definition of [fact], replace
--         recursive references to [fact] by a fresh variable [f].
-- - [fact] 정의의 오른쪽에서 [fact]를 재귀적으로 참조하는 곳을 새 변수 [f]로 바꾼다.
-- 
--       - Add an abstraction binding [f] at the front, with an
--         appropriate type annotation.  (Since we are using [f] in place
--         of [fact], which had type [Nat->Nat], we should require [f]
--         to have the same type.)  The new abstraction has type
--         [(Nat->Nat) -> (Nat->Nat)].
-- - 맨 앞에 [f]를 바인딩하는 추상을 추가하고 타입을 명시한다. [f]가 대신하는 [fact]의 타입이
-- [Nat->Nat]이므로 [f]에도 같은 타입을 부여한다. 새 추상의 타입은 [(Nat->Nat) -> (Nat->Nat)]이다.
-- 
--       - Apply [fix] to this abstraction.  This application has
--         type [Nat->Nat].
-- - 이 추상에 [fix]를 적용한다. 그 결과의 타입은 [Nat->Nat]이다.
-- 
--       - Use all of this as the right-hand side of an ordinary
--         [let]-binding for [fact].
-- - 이렇게 만든 식 전체를 일반 [let] 바인딩의 오른쪽에 두어 [fact]를 정의한다.
-- *)
-- 
-- (** For the mathematically inclined,
--     the intuition here is that the higher-order function [f]
--     passed to [fix] is a _generator_ for the [fact] function: if [f]
--     is applied to a function that "approximates" the desired behavior
--     of [fact] up to some number [n] (that is, a function that returns
--     correct results on inputs less than or equal to [n] but we don't
--     care what it does on inputs greater than [n]), then [f] returns a
--     slightly better approximation to [fact] -- a function that returns
--     correct results for inputs up to [n+1].  Applying [fix] to this
--     generator returns its _fixed point_, which is a function that
--     gives the desired behavior for all inputs [n].
-- 수학적으로 보면 [fix]에 전달하는 고차 함수 [f]는 함수 [fact]의 _생성자_다. 어떤 수 [n]까지
-- [fact]의 동작을 ‘근사’하는 함수를 [f]에 전달한다고 하자. 이 함수는 [n] 이하인 입력에 대해서만
-- 정확한 결과를 반환하면 되고, 그보다 큰 입력에서 어떻게 동작하는지는 상관없다. 그러면 [f]는 [n+1]까지
-- 정확한 값을 내는, 한 단계 더 나은 근사를 반환한다. 이 생성자에 [fix]를 적용하면 모든 입력 [n]에서
-- 원하는 동작을 하는 함수, 곧 생성자의 _고정점_을 얻는다.
-- 
--     (The term "fixed point" is used here in exactly the same sense as
--     in ordinary mathematics, where a fixed point of a function [f] is
--     an input [x] such that [f(x) = x].  Here, a fixed point of a
--     function [F] of type [(Nat->Nat)->(Nat->Nat)] is a function [f] of
--     type [Nat->Nat] such that [F f] behaves the same as [f].) *)
-- 여기서 ‘고정점’은 수학에서와 뜻이 같다. 함수 [f]의 고정점이란 [f(x) = x]인 입력 [x]다.
-- 마찬가지로 타입이 [(Nat->Nat)->(Nat->Nat)]인 함수 [F]의 고정점은 [F f]가 [f]와 똑같이 동작하게
-- 하는 [Nat->Nat] 타입의 함수 [f]다.
-- 
-- (** Syntax:
-- 구문
-- 
--        t ::=                Terms
--            | ...
--            | fix t1            fixed-point operator
-- 
--    Reduction:
-- 환원
-- 
--                                 t1 --> t1'
--                             ------------------                     (ST_Fix1)
--                             fix t1 --> fix t1'
-- 
--                --------------------------------------------      (ST_FixAbs)
--                fix (\xf:T1.t1) --> [xf:=fix (\xf:T1.t1)] t1
-- 
--    Typing:
-- 타입 규칙
-- 
--                            Gamma |-- t1 \in T1->T1
--                            -----------------------                    (T_Fix)
--                            Gamma |-- fix t1 \in T1
-- *)
-- 
-- (** Let's see how [ST_FixAbs] works by reducing [fact 3 = fix F 3],
--     where
-- [fact 3 = fix F 3]을 환원하면서 [ST_FixAbs]가 어떻게 동작하는지 살펴보자. 여기서 [F]는 다음과
-- 같다.
-- 
--     F = (\f. \x. if x=0 then 1 else x * (f (pred x)))
-- 
--     (type annotations are omitted for brevity).
-- 간결하게 쓰기 위해 타입 표기는 생략한다.
-- 
--     fix F 3
-- 
-- [-->] [ST_FixAbs] + [ST_App1]
-- 
--     (\x. if x=0 then 1 else x * (fix F (pred x))) 3
-- 
-- [-->] [ST_AppAbs]
-- 
--     if 3=0 then 1 else 3 * (fix F (pred 3))
-- 
-- [-->] [ST_If0_Nonzero]
-- 
--     3 * (fix F (pred 3))
-- 
-- [-->] [ST_FixAbs + ST_Mult2 + ST_App1]
-- 
--     3 * ((\x. if x=0 then 1 else x * (fix F (pred x))) (pred 3))
-- 
-- [-->] [ST_PredNat + ST_Mult2 + ST_App2]
-- 
--     3 * ((\x. if x=0 then 1 else x * (fix F (pred x))) 2)
-- 
-- [-->] [ST_AppAbs + ST_Mult2]
-- 
--     3 * (if 2=0 then 1 else 2 * (fix F (pred 2)))
-- 
-- [-->] [ST_If0_Nonzero + ST_Mult2]
-- 
--     3 * (2 * (fix F (pred 2)))
-- 
-- [-->] [ST_FixAbs + 2 x ST_Mult2 + ST_App1]
-- 
--     3 * (2 * ((\x. if x=0 then 1 else x * (fix F (pred x))) (pred 2)))
-- 
-- [-->] [ST_PredNat + 2 x ST_Mult2 + ST_App2]
-- 
--     3 * (2 * ((\x. if x=0 then 1 else x * (fix F (pred x))) 1))
-- 
-- [-->] [ST_AppAbs + 2 x ST_Mult2]
-- 
--     3 * (2 * (if 1=0 then 1 else 1 * (fix F (pred 1))))
-- 
-- [-->] [ST_If0_Nonzero + 2 x ST_Mult2]
-- 
--     3 * (2 * (1 * (fix F (pred 1))))
-- 
-- [-->] [ST_FixAbs + 3 x ST_Mult2 + ST_App1]
-- 
--     3 * (2 * (1 * ((\x. if x=0 then 1 else x * (fix F (pred x))) (pred 1))))
-- 
-- [-->] [ST_PredNat + 3 x ST_Mult2 + ST_App2]
-- 
--     3 * (2 * (1 * ((\x. if x=0 then 1 else x * (fix F (pred x))) 0)))
-- 
-- [-->] [ST_AppAbs + 3 x ST_Mult2]
-- 
--     3 * (2 * (1 * (if 0=0 then 1 else 0 * (fix F (pred 0)))))
-- 
-- [-->] [ST_If0Zero + 3 x ST_Mult2]
-- 
--     3 * (2 * (1 * 1))
-- 
-- [-->] [ST_MultNats + 2 x ST_Mult2]
-- 
--     3 * (2 * 1)
-- 
-- [-->] [ST_MultNats + ST_Mult2]
-- 
--     3 * 2
-- 
-- [-->] [ST_MultNats]
-- 
--     6
-- *)
-- 
-- (** The simply typed lambda-calculus with fixed points is a famous and
--     extensively studied system. It is often called _PCF_ because it is a
--     simple language of "partial computable functions". *)
-- 고정점을 갖춘 단순 타입 람다 계산은 오랫동안 폭넓게 연구된 체계다. ‘부분 계산 가능 함수(partial
-- computable functions)’를 표현하는 간단한 언어라는 뜻에서 흔히 _PCF_라고 부른다.
-- 
-- (** **** Exercise: 1 star, standard, optional (halve_fix)
-- **** 연습문제: 별 1개, 표준, 선택 (halve_fix)
-- 
--     Translate this informal recursive definition into one using [fix]:
-- 다음 비형식적 재귀 정의를 [fix]를 사용하는 정의로 바꿔 보자.
-- 
--       halve =
--         \x:Nat,
--            if x=0 then 0
--            else if (pred x)=0 then 0
--            else 1 + (halve (pred (pred x)))
-- 
--     (* FILL IN HERE *)
-- *)
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard, optional (fact_steps)
-- **** 연습문제: 별 1개, 표준, 선택 (fact_steps)
-- 
--     Write down the sequence of steps that the term [fact 1] goes
--     through to reduce to a normal form (assuming the usual reduction
--     rules for arithmetic operations).
-- 항 [fact 1]이 정규형에 이르기까지 어떤 환원 단계를 거치는지 적어 보자. 산술 연산에는 통상적인
-- 환원 규칙을 적용한다.
-- 
--     (* FILL IN HERE *)
-- *)
-- (** [] *)
-- 
-- (** The ability to form the fixed point of a function of type [T->T]
--     for any [T] has some surprising consequences.  In particular, it
--     implies that _every_ type is inhabited by some term.  To see this,
--     observe that, for every type [T], we can define the term
-- 임의의 [T]에 대해 [T->T] 타입을 가진 함수의 고정점을 만들 수 있다는 데서 놀라운 결과가 따라온다.
-- 특히 _모든_ 타입에 그 타입을 갖는 항이 적어도 하나씩 존재한다. 임의의 타입 [T]에 대해 다음 항을
-- 정의할 수 있기 때문이다.
-- 
--     fix (\x:T,x)
-- 
--     By [T_Fix]  and [T_Abs], this term has type [T].  By [ST_FixAbs]
--     it reduces to itself, over and over again.  Thus it is a
--     _diverging element_ of [T].
-- [T_Fix]와 [T_Abs] 규칙에 따라 이 항의 타입은 [T]다. [ST_FixAbs] 규칙을 적용하면 계속해서 자기
-- 자신으로 환원된다. 따라서 이 항은 [T]에 속하면서 _발산하는 원소_다.
-- 
--     More usefully, here's an example using [fix] to define a
--     two-argument recursive function:
-- 좀 더 실용적인 예로 [fix]를 써서 인자가 둘인 재귀 함수를 정의해 보자.
-- 
--     equal =
--       fix
--         (\eq:Nat->Nat->Bool,
--            \m:Nat, \n:Nat,
--              if m=0 then iszero n
--              else if n=0 then false
--              else eq (pred m) (pred n))
-- *)
-- (** And finally, here is an example where [fix] is used to define a
--     _pair_ of recursive functions (illustrating the fact that the type
--     [T1] in the rule [T_Fix] need not be a function type):
-- 마지막으로 [fix]로 재귀 함수의 _쌍_을 정의하는 예를 보자. 이 예에서 알 수 있듯이 [T_Fix] 규칙의
-- 타입 [T1]은 꼭 함수 타입일 필요가 없다.
-- 
--     let evenodd =
--          fix
--            (\eo: ((Nat -> Nat) * (Nat -> Nat)),
--               (\n:Nat, if0 n then 1 else (eo.snd (pred n)),
--                \n:Nat, if0 n then 0 else (eo.fst (pred n)))) in
--     let even = evenodd.fst in
--     let odd  = evenodd.snd in
--     (even 3, even 4)}
-- *)
-- 
-- (* ================================================================= *)
-- (** ** Records *)
-- ** 레코드
-- 
-- (** As a final example of a basic extension of the STLC, let's look
--     briefly at how to define _records_ and their types.  Intuitively,
--     records can be obtained from pairs by two straightforward
--     generalizations: they are n-ary (rather than just binary) and
--     their fields are accessed by _label_ (rather than position). *)
-- STLC의 기본 확장을 다루는 마지막 예로 _레코드_와 레코드 타입의 정의를 간단히 살펴보자. 쌍을 두
-- 가지 방향으로 일반화하면 레코드가 된다. 성분 수를 둘에서 임의의 개수로 늘리고, 각 필드를 위치
-- 대신 _레이블_로 찾는다.
-- 
-- (** Syntax:
-- 구문
-- 
--        t ::=                          Terms
--            | ...
--            | {i1=t1, ..., in=tn}         record
--            | t0.i                        projection
-- 
--        v ::=                          Values
--            | ...
--            | {i1=v1, ..., in=vn}         record value
-- 
--        T ::=                          Types
--            | ...
--            | {i1:T1, ..., in:Tn}         record type
-- *)
-- 
-- (** The generalization from products should be pretty obvious.  But
--    it's worth noticing the ways in which what we've actually written is
--    even _more_ informal than the informal syntax we've used in previous
--    sections and chapters: we've used "[...]" in several places to mean "any
--    number of these," and we've omitted explicit mention of the usual
--    side condition that the labels of a record should not contain any
--    repetitions. *)
-- 곱을 어떻게 일반화했는지는 쉽게 보일 것이다. 다만 방금 쓴 표기는 앞 절과 앞 장에서 쓰던 비형식
-- 구문보다도 더 많은 부분을 생략했다. 여러 곳에서 [...]로 같은 형식이 몇 번이든 나올 수 있음을
-- 나타냈고, 레코드의 레이블이 중복되어서는 안 된다는 통상적인 부가 조건도 적지 않았다.
-- 
-- (**
--    Reduction:
-- 환원
-- 
--                               ti --> ti'
--                  ------------------------------------                  (ST_Rcd)
--                      {i1=v1, ..., im=vm, in=ti , ...}
--                  --> {i1=v1, ..., im=vm, in=ti', ...}
-- 
--                               t0 --> t0'
--                             --------------                           (ST_Proj1)
--                             t0.i --> t0'.i
-- 
--                       -------------------------                    (ST_ProjRcd)
--                       {..., i=vi, ...}.i --> vi
-- *)
-- 
-- (** Again, these rules are a bit informal.  For example, the first rule
--     is intended to be read "if [ti] is the leftmost field that is not a
--     value and if [ti] steps to [ti'], then the whole record steps..."
--     In the last rule, the intention is that there should be only one
--     field called [i], and that all the other fields must contain values. *)
-- 이 규칙들 역시 일부 내용을 생략한 표현이다. 첫 규칙에서 [ti]는 아직 값이 아닌 필드 중 가장
-- 왼쪽에 있는 필드다. [ti]가 [ti']로 한 단계 환원되면 레코드 전체도 그 필드를 바꾼 레코드로 한
-- 단계 환원된다. 마지막 규칙에서는 이름이 [i]인 필드가 하나뿐이고 다른 필드도 모두 값이라고
-- 가정한다.
-- 
-- (** The typing rules are also simple:
-- 타입 규칙도 간단하다.
-- 
--             Gamma |-- t1 \in T1     ...     Gamma |-- tn \in Tn
--           -----------------------------------------------------        (T_Rcd)
--           Gamma |-- {i1=t1, ..., in=tn} \in {i1:T1, ..., in:Tn}
-- 
--                     Gamma |-- t0 \in {..., i:Ti, ...}
--                     ---------------------------------                  (T_Proj)
--                           Gamma |-- t0.i \in Ti
-- *)
-- 
-- (** There are several ways to approach formalizing the above
--     definitions.
-- 위 정의를 형식화하는 데는 몇 가지 방법이 있다.
-- 
--       - We can directly formalize the syntactic forms and inference
--         rules, staying as close as possible to the form we've given
--         them above.  This is conceptually straightforward, and it's
--         probably what we'd want to do if we were building a real
--         compiler (in particular, it will allow us to print error
--         messages in the form that programmers will find easy to
--         understand).  But the formal versions of the rules will not be
--         very pretty or easy to work with, because all the [...]s above
--         will have to be replaced with explicit quantifications or
--         comprehensions.  For this reason, records are not included in
--         the extended exercise at the end of this chapter.  (It is
--         still useful to discuss them informally here because they will
--         help motivate the addition of subtyping to the type system
--         when we get to the [Sub] chapter.)
-- - 위에서 쓴 형태에 가깝게 구문과 추론 규칙을 그대로 형식화할 수 있다. 개념적으로 단순하고, 실제
-- 컴파일러를 만든다면 이 방식이 적합할 것이다. 특히 프로그래머가 이해하기 쉬운 형태로 오류
-- 메시지를 출력할 수 있다. 하지만 [...]를 모두 명시적인 양화나 모음 구성식으로 바꿔야 하므로
-- 형식화한 규칙은 읽고 다루기가 까다롭다. 그래서 이 장 끝의 종합 연습문제에는 레코드를 넣지
-- 않았다. 그래도 여기서 레코드를 비형식적으로 살펴보는 까닭은 [Sub] 장에서 타입 시스템에 부분형을
-- 도입하는 이유를 이해하는 데 도움이 되기 때문이다.
-- 
--       - Alternatively, we could look for a smoother way of presenting
--         records -- for example, a binary presentation with one
--         constructor for the empty record and another constructor for
--         adding a single field to an existing record, instead of a
--         single monolithic constructor that builds a whole record at
--         once.  This is the right way to go if we are primarily
--         interested in studying the metatheory of the calculi with
--         records, since it leads to clean and elegant definitions and
--         proofs.  Chapter [Records] shows how this can be done.
-- - 레코드를 더 다루기 쉽게 표현하는 방법도 있다. 예를 들어 레코드 전체를 한 번에 만드는 생성자
-- 대신 빈 레코드를 만드는 생성자와 기존 레코드에 필드를 하나 더하는 이항 생성자를 둔다. 레코드가
-- 있는 계산 체계의 메타이론이 관심사라면 이 방법이 적합하다. 정의와 증명이 간결해지기 때문이다.
-- [Records] 장에서 실제로 어떻게 하는지 살펴본다.
-- 
--       - Finally, if we like, we can avoid formalizing records
--         altogether, by stipulating that record notations are just
--         informal shorthands for more complex expressions involving
--         pairs and product types.  We sketch this approach in the next
--         section. *)
-- - 레코드 표기를 쌍과 곱 타입을 조합한 더 복잡한 식의 약칭으로 정하면 레코드 자체를 따로 형식화할
-- 필요도 없다. 다음 절에서 이 방법의 개요를 살펴본다.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Encoding Records (Optional) *)
-- *** 레코드 인코딩 (선택)
-- 
-- (** Let's see how records can be encoded using just pairs and
--     [unit].  (This clever encoding, as well as the observation that it
--     also extends to systems with subtyping, is due to Luca Cardelli.)
-- 쌍과 [unit]만으로 레코드를 인코딩해 보자. 이 아이디어를 제안하고 부분형을 갖는 체계에도 적용할
-- 수 있음을 알아낸 사람은 루카 카르델리(Luca Cardelli)다.
-- 
--     First, observe that we can encode arbitrary-size _tuples_ using
--     nested pairs and the [unit] value.  To avoid overloading the pair
--     notation [(t1,t2)], we'll use curly braces without labels to write
--     down tuples, so [{}] is the empty tuple, [{5}] is a singleton
--     tuple, [{5,6}] is a 2-tuple (morally the same as a pair),
--     [{5,6,7}] is a triple, etc.
-- 먼저 쌍을 중첩하고 끝에 값 [unit]을 놓으면 임의의 길이를 갖는 _튜플_을 표현할 수 있다. 쌍 표기
-- [(t1,t2)]와 혼동되지 않도록 튜플에는 레이블 없는 중괄호를 사용한다. [{}]는 빈 튜플, [{5}]는
-- 원소가 하나인 튜플, [{5,6}]은 사실상 쌍과 같은 두 원소 튜플, [{5,6,7}]은 세 원소 튜플이다.
-- 
--       {}                 ---->  unit
--       {t1, t2, ..., tn}  ---->  (t1, trest)
--                                 where {t2, ..., tn} ----> trest
-- 
--     Similarly, we can encode tuple types using nested product types:
-- 같은 방식으로 곱 타입을 중첩해 튜플 타입을 표현할 수 있다.
-- 
--       {}                 ---->  Unit
--       {T1, T2, ..., Tn}  ---->  T1 * TRest
--                                 where {T2, ..., Tn} ----> TRest
-- 
--     The operation of projecting a field from a tuple can be encoded
--     using a sequence of second projections followed by a first
--     projection:
-- 튜플의 특정 필드를 꺼내려면 둘째 성분을 필요한 만큼 차례로 꺼낸 다음 마지막에 첫째 성분을
-- 꺼낸다.
-- 
--       t.0        ---->  t.fst
--       t.(n+1)    ---->  (t.snd).n
-- 
--     Next, suppose that there is some total ordering on record labels,
--     so that we can associate each label with a unique natural number.
--     This number is called the _position_ of the label.  For example,
--     we might assign positions like this:
-- 이제 레코드 레이블에 전순서가 주어져 각 레이블에 고유한 자연수를 대응시킬 수 있다고 하자. 이
-- 수를 레이블의 _위치_라고 한다. 예를 들어 다음처럼 위치를 부여할 수 있다.
-- 
--       LABEL   POSITION
--       a       0
--       b       1
--       c       2
-- 레이블과 위치: a 0, b 1, c 2
--       ...     ...
--       bar     1395
--       ...     ...
--       foo     4460
--       ...     ...
-- 
--     We use these positions to encode record values as tuples (i.e., as
--     nested pairs) by sorting the fields according to their positions.
--     For example:
-- 필드를 위치순으로 정렬하면 레코드 값을 튜플, 즉 중첩된 쌍으로 인코딩할 수 있다. 예를 들어 다음과
-- 같다.
-- 
--       {a=5,b=6}       ---->   {5,6}
--       {a=5,c=7}       ---->   {5,unit,7}
--       {c=7,a=5}       ---->   {5,unit,7}
--       {c=5,b=3}       ---->   {unit,3,5}
--       {f=8,c=5,a=7}   ---->   {7,unit,5,unit,unit,8}
--       {f=8,c=5}       ---->   {unit,unit,5,unit,unit,8}
-- 
--     Note that each field appears in the position associated with its
--     label, that the size of the tuple is determined by the label with
--     the highest position, and that we fill in unused positions with
--     [unit].
-- 각 필드는 자기 레이블에 해당하는 위치에 놓인다. 가장 큰 위치를 차지하는 레이블이 튜플의 길이를
-- 결정하며, 사용하지 않는 위치는 [unit]으로 채운다.
-- 
--     We do exactly the same thing with record types:
-- 레코드 타입도 똑같은 방법으로 인코딩한다.
-- 
--       {a:Nat,b:Nat}       ---->   {Nat,Nat}
--       {c:Nat,a:Nat}       ---->   {Nat,Unit,Nat}
--       {f:Nat,c:Nat}       ---->   {Unit,Unit,Nat,Unit,Unit,Nat}
-- 
--     Finally, record projection is encoded as a tuple projection from
--     the appropriate position:
-- 마지막으로 레코드에서 필드를 꺼내는 사영은 튜플의 해당 위치를 꺼내는 사영으로 바꾼다.
-- 
--       t.l ----> t.(position of l)
-- 
--     It is not hard to check that all the typing rules for the original
--     "direct" presentation of records are validated by this
--     encoding.  (The reduction rules are "almost validated" -- not
--     quite, because the encoding reorders fields.) *)
-- 레코드를 직접 정의할 때 썼던 타입 규칙이 이 인코딩에서도 모두 성립하는지는 쉽게 확인할 수 있다.
-- 환원 규칙은 거의 그대로 성립하지만, 인코딩 과정에서 필드 순서가 달라지므로 정확히 일치하지는
-- 않는다.
-- 
-- (** Of course, this encoding will not be very efficient if we
--     happen to use a record with label [foo]!  But things are not
--     actually as bad as they might seem: for example, if we assume that
--     our compiler can see the whole program at the same time, we can
--     _choose_ the numbering of labels so that we assign small positions
--     to the most frequently used labels.  Indeed, there are industrial
--     compilers that essentially do this! *)
-- 물론 레이블 [foo]가 들어 있는 레코드를 쓴다면 이 인코딩은 매우 비효율적이다. 그래도 보기만큼
-- 문제가 크지는 않다. 예를 들어 컴파일러가 프로그램 전체를 한꺼번에 볼 수 있다면 자주 쓰는
-- 레이블에 작은 위치 번호가 돌아가도록 번호 체계를 _선택_할 수 있다. 실제로 이와 비슷한 방식을
-- 쓰는 상용 컴파일러도 있다.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Variants (Optional) *)
-- *** 배리언트 (선택)
-- 
-- (** Just as products can be generalized to records, sums can be
--     generalized to n-ary labeled types called _variants_.  Instead of
--     [T1+T2], we can write something like [<l1:T1,l2:T2,...ln:Tn>]
--     where [l1],[l2],... are field labels which are used both to build
--     instances and as case arm labels.
-- 곱 타입을 레코드로 일반화하듯 합 타입도 레이블이 달린 n항 타입인 _배리언트_로 일반화할 수 있다.
-- [T1+T2] 대신 [<l1:T1,l2:T2,...ln:Tn>]과 같이 쓰고 [l1], [l2], …를 값을 구성하는 레이블로도, case
-- 분기를 선택하는 레이블로도 사용한다.
-- 
--     These n-ary variants give us almost enough mechanism to build
--     arbitrary inductive data types like lists and trees from
--     scratch -- the only thing missing is a way to allow _recursion_ in
--     type definitions.  We won't cover this here, but detailed
--     treatments can be found in many textbooks -- e.g., Types and
--     Programming Languages [Pierce 2002] (in Bib.v). *)
-- 이런 n항 배리언트만 있으면 리스트와 트리 같은 임의의 귀납적 자료형을 처음부터 만드는 데 필요한
-- 요소가 거의 모두 갖춰진다. 남은 하나는 타입 정의에서 _재귀_를 허용하는 방법이다. 여기서는 다루지
-- 않지만 『Types and Programming Languages』(Bib.v의 [Pierce 2002]) 등 여러 교재에서 자세히
-- 설명한다.
-- 
-- (* ################################################################# *)
-- (** * Exercise: Formalizing the Extensions *)
-- * 연습문제: 확장 기능 형식화하기
-- 
-- Module STLCExtended.
-- 
-- (** In this series of exercises, you will formalize some of the
--     extensions described in this chapter.  We've provided the
--     necessary additions to the syntax of terms and types, and we've
--     included a few examples that you can test your definitions with to
--     make sure they are working as expected.  You'll fill in the rest
--     of the definitions and extend all the proofs accordingly.
-- 이 연습문제에서는 이 장에서 소개한 확장 기능 중 일부를 형식화한다. 항과 타입의 구문에는 필요한
-- 형식을 미리 추가해 두었다. 작성한 정의가 예상대로 동작하는지 확인할 예제도 있다. 나머지 정의를
-- 채우고 그에 맞게 모든 증명을 확장해 보자.
-- 
--     To get you started, we've provided implementations for:
-- 출발점으로 다음 기능은 이미 구현되어 있다.
--      - numbers
-- - 수
--      - sums
-- - 합 타입
--      - lists
-- - 리스트
--      - unit
-- - 단위 타입
-- 
--     You need to complete the implementations for:
-- 구현을 완성할 기능은 다음과 같다.
--      - pairs
-- - 쌍
--      - let (which involves binding)
-- - 바인딩을 도입하는 `let`
--      - fix
-- - 고정점 연산자 `fix`
-- 
--     A good strategy is to work on the extensions one at a time (first
--     pairs, then let, then fix), in separate passes, rather than trying
--     to do all three at once in a single pass.  For each definition or
--     proof, begin by reading carefully through the parts that are
--     provided for you, referring to the text in the [Stlc] chapter
--     for high-level intuitions and the embedded comments for detailed
--     mechanics. *)
-- 세 가지를 한꺼번에 처리하기보다 쌍, [let], [fix] 순서로 한 번에 하나씩 구현하는 편이 좋다. 각
-- 정의나 증명에서 이미 작성된 부분부터 꼼꼼히 읽어 보자. 전체적인 아이디어는 [Stlc] 장에서, 세부
-- 동작은 코드에 달린 주석에서 확인할 수 있다.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Syntax *)
-- *** 구문
-- 
-- Inductive ty : Type :=
--   | Ty_Arrow : ty -> ty -> ty
--   | Ty_Nat  : ty
--   | Ty_Sum  : ty -> ty -> ty
--   | Ty_List : ty -> ty
--   | Ty_Unit : ty
--   | Ty_Prod : ty -> ty -> ty.
-- 
-- Inductive tm : Type :=
--   (* pure STLC *)
-- 순수 STLC
--   | tm_var : string -> tm
--   | tm_app : tm -> tm -> tm
--   | tm_abs : string -> ty -> tm -> tm
--   (* numbers *)
-- 수
--   | tm_const: nat -> tm
--   | tm_succ : tm -> tm
--   | tm_pred : tm -> tm
--   | tm_mult : tm -> tm -> tm
--   | tm_if0  : tm -> tm -> tm -> tm
--   (* sums *)
-- 합 타입
--   | tm_inl : ty -> tm -> tm
--   | tm_inr : ty -> tm -> tm
--   | tm_case : tm -> string -> tm -> string -> tm -> tm
--           (* i.e., [case t0 of inl x1 => t1 | inr x2 => t2] *)
--   (* lists *)
-- 리스트
--   | tm_nil : ty -> tm
--   | tm_cons : tm -> tm -> tm
--   | tm_lcase : tm -> tm -> string -> string -> tm -> tm
--            (* i.e., [case t1 of | nil => t2 | x::y => t3] *)
--   (* unit *)
-- 단위 타입
--   | tm_unit : tm
-- 
--   (* You are going to be working on the following extensions: *)
-- 다음 확장 기능은 직접 구현할 부분이다.
-- 
--   (* pairs *)
-- 쌍
--   | tm_pair : tm -> tm -> tm
--   | tm_fst : tm -> tm
--   | tm_snd : tm -> tm
--   (* let *)
-- let 바인딩
--   | tm_let : string -> tm -> tm -> tm
--          (* i.e., [let x = t1 in t2] *)
--   (* fix *)
-- 고정점 연산자 fix
--   | tm_fix  : tm -> tm.
-- 
-- (** Note that, for brevity, we've omitted booleans and instead
--     provided a single [if0] form combining a zero test and a
--     conditional.  That is, instead of writing
-- 간결하게 쓰기 위해 불리언을 생략하고, 영인지 검사하는 연산과 조건식을 하나로 합친 [if0]를
-- 도입했다. 따라서 다음과 같이 쓰던 식을
-- 
--        if x = 0 then ... else ...
-- 
--     we'll write this:
-- 아래처럼 쓴다.
-- 
--        if0 x then ... else ...
-- *)
-- Definition w : string := "w".
-- Definition x : string := "x".
-- Definition y : string := "y".
-- Definition z : string := "z".
-- 
-- Hint Unfold x : core.
-- Hint Unfold y : core.
-- Hint Unfold z : core.
-- 
-- Delimit Scope stlc_scope with stlc.
-- Open Scope stlc_scope.
-- 
-- Notation "x" := x (in custom stlc_ty at level 0, x global) : stlc_scope.
-- 
-- Notation "<{{ x }}>" := x (x custom stlc_ty).
-- 
-- Notation "( t )" := t (in custom stlc_ty at level 0, t custom stlc_ty) : stlc_scope.
-- Notation "S -> T" := (Ty_Arrow S T) (in custom stlc_ty at level 99, right associativity) : stlc_scope.
-- 
-- Notation "$( t )" := t (in custom stlc_ty at level 0, t constr) : stlc_scope.
-- 
-- Notation "x" := x (in custom stlc_tm at level 0, x global) : stlc_scope.
-- Notation "'_'" := _ (in custom stlc_tm at level 0) : stlc_scope.
-- Notation "'$' x" := x (in custom stlc_tm at level 0, x constr at level 0) : stlc_scope.
-- Notation "'$(' x ')'" := x (in custom stlc_tm at level 0, x constr, only parsing) : stlc_scope.
-- Notation "<{ e }>" := e (e custom stlc_tm at level 200) : stlc_scope.
-- Notation "( x )" := x (in custom stlc_tm at level 0, x custom stlc_tm) : stlc_scope.
-- 
-- Notation "x y" := (tm_app x y) (in custom stlc_tm at level 10, left associativity) : stlc_scope.
-- Notation "\ x : t , y" :=
--   (tm_abs x t y) (in custom stlc_tm at level 200, x global,
--                      t custom stlc_ty,
--                      y custom stlc_tm at level 200,
--                      left associativity).
-- Coercion tm_var : string >-> tm.
-- Arguments tm_var _%_string.
-- 
-- Notation "'Nat'" := Ty_Nat (in custom stlc_ty at level 0).
-- Notation "'succ' x" := (tm_succ x) (in custom stlc_tm at level 10,
--                                      x custom stlc_tm at level 0) : stlc_scope.
-- Notation "'pred' x" := (tm_pred x) (in custom stlc_tm at level 10,
--                                      x custom stlc_tm at level 0) : stlc_scope.
-- Notation "x * y" := (tm_mult x y) (in custom stlc_tm at level 95,
--                                       right associativity) : stlc_scope.
-- Notation "'if0' x 'then' y 'else' z" :=
--   (tm_if0 x y z) (in custom stlc_tm at level 0,
--                     x custom stlc_tm at level 0,
--                     y custom stlc_tm at level 0,
--                     z custom stlc_tm at level 0) : stlc_scope.
-- 
-- Coercion tm_const : nat >-> tm.
-- 
-- Notation "S + T" :=
--   (Ty_Sum S T) (in custom stlc_ty at level 3, left associativity).
-- Notation "'inl' T t" := (tm_inl T t) (in custom stlc_tm at level 10,
--                                          T custom stlc_ty,
--                                          t custom stlc_tm at level 0).
-- Notation "'inr' T t" := (tm_inr T t) (in custom stlc_tm at level 10,
--                                          T custom stlc_ty,
--                                          t custom stlc_tm at level 0).
-- Notation "'case' t0 'of' '|' 'inl' x1 '=>' t1 '|' 'inr' x2 '=>' t2" :=
--   (tm_case t0 x1 t1 x2 t2) (in custom stlc_tm at level 200,
--                                t0 custom stlc_tm at level 200,
--                                x1 global,
--                                t1 custom stlc_tm at level 200,
--                                x2 global,
--                                t2 custom stlc_tm at level 200,
--                                left associativity).
-- 
-- Notation "X * Y" :=
--   (Ty_Prod X Y) (in custom stlc_ty at level 2, X custom stlc_ty, Y custom stlc_ty at level 0) : stlc_scope.
-- 
-- Notation "( x ',' y )" := (tm_pair x y) (in custom stlc_tm at level 0,
--                                                 x custom stlc_tm,
--                                                 y custom stlc_tm) : stlc_scope.
-- Notation "t '.fst'" := (tm_fst t) (in custom stlc_tm at level 1) : stlc_scope.
-- Notation "t '.snd'" := (tm_snd t) (in custom stlc_tm at level 1) : stlc_scope.
-- 
-- Notation "'List' T" :=
--   (Ty_List T) (in custom stlc_ty at level 4) : stlc_scope.
-- Notation "'List' T" := (Ty_List T) (at level 0) : stlc_scope.
-- Notation "'nil' T" := (tm_nil T) (in custom stlc_tm at level 0, T custom stlc_ty) : stlc_scope.
-- Notation "h '::' t" := (tm_cons h t) (in custom stlc_tm at level 2, right associativity) : stlc_scope.
-- Notation "'case' t1 'of' '|' 'nil' '=>' t2 '|' x '::' y '=>' t3" :=
--   (tm_lcase t1 t2 x y t3) (in custom stlc_tm at level 200,
--                               t1 custom stlc_tm at level 200,
--                               t2 custom stlc_tm at level 0,
--                               x global,
--                               y global,
--                               t3 custom stlc_tm at level 0,
--                               left associativity) : stlc_scope.
-- 
-- Notation "'Unit'" :=
--   (Ty_Unit) (in custom stlc_ty at level 0) : stlc_scope.
-- Notation "'unit'" := tm_unit (in custom stlc_tm at level 0) : stlc_scope.
-- 
-- Notation "'let' x '=' t1 'in' t2" :=
--   (tm_let x t1 t2) (in custom stlc_tm at level 200) : stlc_scope.
-- 
-- Notation "'fix' t" := (tm_fix t) (in custom stlc_tm at level 200) : stlc_scope.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Substitution *)
-- *** 치환
-- 
-- Reserved Notation "'[' x ':=' s ']' t" (in custom stlc_tm at level 5, x global, s custom stlc_tm,
--       t custom stlc_tm at next level, right associativity).
-- 
-- (** **** Exercise: 3 stars, standard (STLCExtended.subst) *)
-- **** 연습문제: 별 3개, 표준 (STLCExtended.subst)
-- Fixpoint subst (x : string) (s : tm) (t : tm) : tm :=
--   match t with
--   (* pure STLC *)
-- 순수 STLC
--   | tm_var y =>
--       if String.eqb x y then s else t
--   | <{\y:T, t1}> =>
--       if String.eqb x y then t else <{\y:T, [x:=s] t1}>
--   | <{t1 t2}> =>
--       <{([x:=s] t1) ([x:=s] t2)}>
--   (* numbers *)
-- 수
--   | tm_const _ =>
--       t
--   | <{succ t1}> =>
--       <{succ ([x := s] t1)}>
--   | <{pred t1}> =>
--       <{pred ([x := s] t1)}>
--   | <{t1 * t2}> =>
--       <{ ([x := s] t1) * ([x := s] t2)}>
--   | <{if0 t1 then t2 else t3}> =>
--       <{if0 [x := s] t1 then [x := s] t2 else [x := s] t3}>
--   (* sums *)
-- 합 타입
--   | <{inl T2 t1}> =>
--       <{inl T2 ( [x:=s] t1) }>
--   | <{inr T1 t2}> =>
--       <{inr T1 ( [x:=s] t2) }>
--   | <{case t0 of | inl y1 => t1 | inr y2 => t2}> =>
--       <{case ([x:=s] t0) of
--          | inl y1 => $(if String.eqb x y1 then t1 else <{ [x:=s] t1 }> )
--          | inr y2 => $(if String.eqb x y2 then t2 else <{ [x:=s] t2 }> ) }>
--   (* lists *)
-- 리스트
--   | <{nil T}> =>
--       t
--   | <{t1 :: t2}> =>
--       <{ ([x:=s] t1) :: [x:=s] t2 }>
--   | <{case t1 of | nil => t2 | y1 :: y2 => t3}> =>
--       <{case ( [x:=s] t1 ) of
--         | nil => [x:=s] t2
--         | y1 :: y2 =>
--         $(if String.eqb x y1 then
--            t3
--          else if String.eqb x y2 then t3
--               else <{ [x:=s] t3 }>) }>
--   (* unit *)
-- 단위 타입
--   | <{unit}> => <{unit}>
-- 
--   (* Complete the following cases. *)
-- 다음 경우의 정의를 완성해 보자.
-- 
--   (* pairs *)
-- 쌍
--   (* FILL IN HERE *)
--   (* let *)
-- let 바인딩
--   (* FILL IN HERE *)
--   (* fix *)
-- 고정점 연산자 fix
--   (* FILL IN HERE *)
--   | _ => t  (* ... and delete this line when you finish the exercise *)
-- 연습문제를 마치면 이 줄을 삭제한다.
--   end
-- 
-- where "'[' x ':=' s ']' t" := (subst x s t) (in custom stlc_tm) : stlc_scope.
-- 
-- (* Make sure the following tests are valid by reflexivity: *)
-- 다음 테스트의 등식이 반사성만으로 증명되는지 확인해 보자.
-- Example substeg1 :
--   <{ [z:=$0] (let w = z in z) }> = <{ let w = $0 in $0 }>.
-- Proof.
-- (*
--   reflexivity.
-- *)
-- (* FILL IN HERE *) Admitted.
-- 
-- Example substeg2 :
--   <{ [z:=$0] (let w = z in w) }> = <{ let w = $0 in w }>.
-- Proof.
-- (*
--   reflexivity.
-- *)
-- (* FILL IN HERE *) Admitted.
-- 
-- Example substeg3 :
--   <{ [z:=$0] (let y = succ $0 in z) }> = <{ let y = succ $0 in $0 }>.
-- Proof.
-- (*
--   reflexivity.
-- *)
-- (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Reduction *)
-- *** 환원
-- 
-- (** Next we define the values of our language. *)
-- 다음으로 이 언어에서 어떤 항을 값으로 볼지 정의한다.
-- 
-- Inductive value : tm -> Prop :=
--   (* In pure STLC, function abstractions are values: *)
-- 순수 STLC에서 함수 추상은 값이다.
--   | v_abs : forall x T2 t1,
--       value <{\x:T2, t1}>
--   (* Numbers are values: *)
-- 수는 값이다.
--   | v_nat : forall n : nat,
--       value <{n}>
--   (* A tagged value is a value:  *)
-- 값에 태그를 붙인 항도 값이다.
--   | v_inl : forall v T1,
--       value v ->
--       value <{inl T1 v}>
--   | v_inr : forall v T1,
--       value v ->
--       value <{inr T1 v}>
--   (* A list is a value iff its head and tail are values: *)
-- 비어 있지 않은 리스트가 값일 필요충분조건은 머리와 꼬리가 모두 값인 것이다.
--   | v_lnil : forall T1, value <{nil T1}>
--   | v_lcons : forall v1 v2,
--       value v1 ->
--       value v2 ->
--       value <{v1 :: v2}>
--   (* A unit is always a value *)
-- 단위 값은 언제나 값이다.
--   | v_unit : value <{unit}>
--   (* A pair is a value if both components are: *)
-- 쌍의 두 성분이 모두 값이면 그 쌍도 값이다.
--   | v_pair : forall v1 v2,
--       value v1 ->
--       value v2 ->
--       value <{(v1, v2)}>.
-- 
-- Hint Constructors value : core.
-- 
-- Reserved Notation "t '-->' t'" (at level 40).
-- 
-- (** **** Exercise: 3 stars, standard (STLCExtended.step) *)
-- **** 연습문제: 별 3개, 표준 (STLCExtended.step)
-- Inductive step : tm -> tm -> Prop :=
--   (* pure STLC *)
-- 순수 STLC
--   | ST_AppAbs : forall x T2 t1 v2,
--          value v2 ->
--          <{(\x:T2, t1) v2}> --> <{ [x:=v2]t1 }>
--   | ST_App1 : forall t1 t1' t2,
--          t1 --> t1' ->
--          <{t1 t2}> --> <{t1' t2}>
--   | ST_App2 : forall v1 t2 t2',
--          value v1 ->
--          t2 --> t2' ->
--          <{v1 t2}> --> <{v1  t2'}>
--   (* numbers *)
-- 수
--   | ST_Succ : forall t1 t1',
--          t1 --> t1' ->
--          <{succ t1}> --> <{succ t1'}>
--   | ST_SuccNat : forall n : nat,
--          <{succ n}> --> <{ $(S n) }>
--   | ST_Pred : forall t1 t1',
--          t1 --> t1' ->
--          <{pred t1}> --> <{pred t1'}>
--   | ST_PredNat : forall n:nat,
--          <{pred n}> --> <{ $(n - 1) }>
--   | ST_Mulconsts : forall n1 n2 : nat,
--          <{n1 * n2}> --> <{ $(n1 * n2) }>
--   | ST_Mult1 : forall t1 t1' t2,
--          t1 --> t1' ->
--          <{t1 * t2}> --> <{t1' * t2}>
--   | ST_Mult2 : forall v1 t2 t2',
--          value v1 ->
--          t2 --> t2' ->
--          <{v1 * t2}> --> <{v1 * t2'}>
--   | ST_If0 : forall t1 t1' t2 t3,
--          t1 --> t1' ->
--          <{if0 t1 then t2 else t3}> --> <{if0 t1' then t2 else t3}>
--   | ST_If0_Zero : forall t2 t3,
--          <{if0 $0 then t2 else t3}> --> t2
--   | ST_If0_Nonzero : forall n t2 t3,
--          <{if0 $(S n) then t2 else t3}> --> t3
--   (* sums *)
-- 합 타입
--   | ST_Inl : forall t1 t1' T2,
--         t1 --> t1' ->
--         <{inl T2 t1}> --> <{inl T2 t1'}>
--   | ST_Inr : forall t2 t2' T1,
--         t2 --> t2' ->
--         <{inr T1 t2}> --> <{inr T1 t2'}>
--   | ST_Case : forall t0 t0' x1 t1 x2 t2,
--         t0 --> t0' ->
--         <{case t0 of | inl x1 => t1 | inr x2 => t2}> -->
--         <{case t0' of | inl x1 => t1 | inr x2 => t2}>
--   | ST_CaseInl : forall v0 x1 t1 x2 t2 T2,
--         value v0 ->
--         <{case inl T2 v0 of | inl x1 => t1 | inr x2 => t2}> --> <{ [x1:=v0]t1 }>
--   | ST_CaseInr : forall v0 x1 t1 x2 t2 T1,
--         value v0 ->
--         <{case inr T1 v0 of | inl x1 => t1 | inr x2 => t2}> --> <{ [x2:=v0]t2 }>
--   (* lists *)
-- 리스트
--   | ST_Cons1 : forall t1 t1' t2,
--        t1 --> t1' ->
--        <{t1 :: t2}> --> <{t1' :: t2}>
--   | ST_Cons2 : forall v1 t2 t2',
--        value v1 ->
--        t2 --> t2' ->
--        <{v1 :: t2}> --> <{v1 :: t2'}>
--   | ST_Lcase1 : forall t1 t1' t2 x1 x2 t3,
--        t1 --> t1' ->
--        <{case t1 of | nil => t2 | x1 :: x2 => t3}> -->
--        <{case t1' of | nil => t2 | x1 :: x2 => t3}>
--   | ST_LcaseNil : forall T1 t2 x1 x2 t3,
--        <{case nil T1 of | nil => t2 | x1 :: x2 => t3}> --> t2
--   | ST_LcaseCons : forall v1 vl t2 x1 x2 t3,
--        value v1 ->
--        value vl ->
--        <{case v1 :: vl of | nil => t2 | x1 :: x2 => t3}>
--          -->  <{ [x2 := vl] ([x1 := v1] t3) }>
-- 
--   (* Add rules for the following extensions. *)
-- 다음 확장 기능의 규칙을 추가해 보자.
-- 
--   (* pairs *)
-- 쌍
--   (* FILL IN HERE *)
--   (* let *)
-- let 바인딩
--   (* FILL IN HERE *)
--   (* fix *)
-- 고정점 연산자 fix
--   (* FILL IN HERE *)
-- 
--   where "t '-->' t'" := (step t t').
-- 
-- (** [] *)
-- 
-- Notation multistep := (multi step).
-- Notation "t1 '-->*' t2" := (multistep t1 t2) (at level 40).
-- 
-- Hint Constructors step : core.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Typing *)
-- *** 타입 규칙
-- 
-- Definition context := partial_map ty.
-- 
-- (** Next we define the typing rules.  These are nearly direct
--     transcriptions of the inference rules shown above. *)
-- 이제 타입 규칙을 정의한다. 위의 추론 규칙을 거의 그대로 옮기면 된다.
-- 
-- Notation "x '|->' v ';' m " := (update m x v)
--   (in custom stlc_tm at level 0, x global, v custom stlc_ty, right associativity) : stlc_scope.
-- 
-- Notation "x '|->' v " := (update empty x v)
--   (in custom stlc_tm at level 0, x global, v custom stlc_ty) : stlc_scope.
-- 
-- Notation "'empty'" := empty (in custom stlc_tm) : stlc_scope.
-- 
-- Reserved Notation "<{ Gamma '|--' t '\in' T }>"
--             (at level 0, Gamma custom stlc_tm at level 200, t custom stlc_tm, T custom stlc_ty).
-- 
-- (** **** Exercise: 3 stars, standard (STLCExtended.has_type) *)
-- **** 연습문제: 별 3개, 표준 (STLCExtended.has_type)
-- Inductive has_type : context -> tm -> ty -> Prop :=
--   (* pure STLC *)
-- 순수 STLC
--   | T_Var : forall Gamma x T1,
--       Gamma x = Some T1 ->
--       <{ Gamma |-- x \in T1 }>
--   | T_Abs : forall Gamma x T1 T2 t1,
--     <{ x |-> T2 ; Gamma |-- t1 \in T1 }> ->
--     <{ Gamma |-- \x:T2, t1 \in T2 -> T1 }>
--   | T_App : forall T1 T2 Gamma t1 t2,
--       <{ Gamma |-- t1 \in T2 -> T1 }> ->
--       <{ Gamma |-- t2 \in T2 }> ->
--       <{ Gamma |-- t1 t2 \in T1 }>
--   (* numbers *)
-- 수
--   | T_Nat : forall Gamma (n : nat),
--       <{ Gamma |-- n \in Nat }>
--   | T_Succ : forall Gamma t,
--       <{ Gamma |-- t \in Nat }> ->
--       <{ Gamma |-- succ t \in Nat }>
--   | T_Pred : forall Gamma t,
--       <{ Gamma |-- t \in Nat }> ->
--       <{ Gamma |-- pred t \in Nat }>
--   | T_Mult : forall Gamma t1 t2,
--       <{ Gamma |-- t1 \in Nat }> ->
--       <{ Gamma |-- t2 \in Nat }> ->
--       <{ Gamma |-- t1 * t2 \in Nat }>
--   | T_If0 : forall Gamma t1 t2 t3 T0,
--       <{ Gamma |-- t1 \in Nat }> ->
--       <{ Gamma |-- t2 \in T0 }> ->
--       <{ Gamma |-- t3 \in T0 }> ->
--       <{ Gamma |-- if0 t1 then t2 else t3 \in T0 }>
--   (* sums *)
-- 합 타입
--   | T_Inl : forall Gamma t1 T1 T2,
--       <{ Gamma |-- t1 \in T1 }> ->
--       <{ Gamma |-- (inl T2 t1) \in T1 + T2 }>
--   | T_Inr : forall Gamma t2 T1 T2,
--       <{ Gamma |-- t2 \in T2 }> ->
--       <{ Gamma |-- (inr T1 t2) \in T1 + T2 }>
--   | T_Case : forall Gamma t0 x1 T1 t1 x2 T2 t2 T3,
--       <{ Gamma |-- t0 \in T1 + T2 }> ->
--       <{ x1 |-> T1 ; Gamma |-- t1 \in T3 }> ->
--       <{ x2 |-> T2 ; Gamma |-- t2 \in T3 }> ->
--       <{ Gamma |-- case t0 of | inl x1 => t1 | inr x2 => t2 \in T3 }>
--   (* lists *)
-- 리스트
--   | T_Nil : forall Gamma T1,
--       <{ Gamma |-- nil T1 \in List T1 }>
--   | T_Cons : forall Gamma t1 t2 T1,
--       <{ Gamma |-- t1 \in T1 }> ->
--       <{ Gamma |-- t2 \in List T1 }> ->
--       <{ Gamma |-- t1 :: t2 \in List T1 }>
--   | T_Lcase : forall Gamma t1 T1 t2 x1 x2 t3 T2,
--       <{ Gamma |-- t1 \in List T1 }> ->
--       <{ Gamma |-- t2 \in T2 }> ->
--       <{ x1 |-> T1 ; x2 |-> List T1 ; Gamma |-- t3 \in T2 }> ->
--       <{ Gamma |-- case t1 of | nil => t2 | x1 :: x2 => t3 \in T2 }>
--   (* unit *)
-- 단위 타입
--   | T_Unit : forall Gamma,
--       <{ Gamma |-- unit \in Unit }>
-- 
--   (* Add rules for the following extensions. *)
-- 다음 확장 기능의 규칙을 추가해 보자.
-- 
--   (* pairs *)
-- 쌍
--   (* FILL IN HERE *)
--   (* let *)
-- let 바인딩
--   (* FILL IN HERE *)
--   (* fix *)
-- 고정점 연산자 fix
--   (* FILL IN HERE *)
-- 
-- where "<{ Gamma '|--' t '\in' T }>" := (has_type Gamma t T).
-- 
-- (** [] *)
-- 
-- Hint Constructors has_type : core.
-- 
-- (* ================================================================= *)
-- (** ** Examples *)
-- ** 예제
-- 
-- (** **** Exercise: 5 stars, standard, optional (STLCExtended_examples)
-- **** 연습문제: 별 5개, 표준, 선택 (STLCExtended_examples)
-- 
--     This section presents formalized versions of the examples from
--     above (plus several more).
-- 이 절에서는 앞의 예제들을 형식화하고 몇 가지 예제를 더 살펴본다.
-- 
--     For each example, uncomment proofs and replace [Admitted] by
--     [Qed] once you've implemented enough of the definitions for
--     the tests to pass.
-- 각 예제에 필요한 정의를 구현해 테스트를 통과할 수 있게 되면 증명의 주석을 풀고 [Admitted]를
-- [Qed]로 바꾼다.
-- 
--     The examples at the beginning focus on specific features; you can
--     use these to make sure your definition of a given feature is
--     reasonable before moving on to extending the proofs later in the
--     file with the cases relating to this feature.
--     The later examples require all the features together, so you'll
--     need to come back to these when you've got all the definitions
--     filled in. *)
-- 앞쪽 예제는 기능을 하나씩 다룬다. 파일 뒤쪽의 증명에 해당 기능의 경우를 추가하기 전에 이 예제로
-- 정의가 의도대로 동작하는지 확인할 수 있다. 뒤쪽 예제에서는 모든 기능을 함께 쓰므로 정의를 전부
-- 채운 뒤 돌아와야 한다.
-- 
-- Module Examples.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Preliminaries *)
-- *** 준비
-- 
-- (** First, let's define a few variable names: *)
-- 먼저 변수 이름 몇 개를 정의한다.
-- 
-- Open Scope string_scope.
-- Notation x := "x".
-- Notation y := "y".
-- Notation a := "a".
-- Notation f := "f".
-- Notation g := "g".
-- Notation l := "l".
-- Notation k := "k".
-- Notation i1 := "i1".
-- Notation i2 := "i2".
-- Notation processSum := "processSum".
-- Notation n := "n".
-- Notation eq := "eq".
-- Notation m := "m".
-- Notation evenodd := "evenodd".
-- Notation even := "even".
-- Notation odd := "odd".
-- Notation eo := "eo".
-- 
-- (** Next, a bit of Rocq hackery to automate searching for typing
--     derivations.  You don't need to understand this bit in detail --
--     just have a look over it so that you'll know what to look for if
--     you ever find yourself needing to make custom extensions to
--     [auto].
-- 다음은 Rocq에서 타이핑 유도의 탐색을 자동화하는 코드다. 세부 사항을 전부 이해할 필요는 없다.
-- 나중에 [auto]를 확장해야 할 때 어떤 코드를 찾아보면 될지 훑어 두자.
-- 
--     The following [Hint] declarations say that, whenever [auto]
--     arrives at a goal of the form [(Gamma |-- (tm_app e1 e1) \in T)], it
--     should consider [eapply T_App], leaving an existential variable
--     for the middle type T1, and similar for [lcase]. That variable
--     will then be filled in during the search for type derivations for
--     [e1] and [e2].  We also include a hint to "try harder" when
--     solving equality goals; this is useful to automate uses of
--     [T_Var] (which includes an equality as a precondition). *)
-- 다음 [Hint] 선언은 [auto]가 [(Gamma |-- (tm_app e1 e1) \in T)] 꼴의 목표를 만나면 [eapply T_App]을
-- 시도하고 중간 타입 T1을 존재 변수로 남기도록 한다. [lcase]도 비슷하게 처리한다. 이 변수는 [e1]과
-- [e2]의 타이핑 유도를 탐색하는 과정에서 채워진다. 등식 목표를 풀 때 탐색을 더 시도하도록 힌트도
-- 추가한다. 전제에 등식이 들어가는 [T_Var]의 적용을 자동화할 때 유용하다.
-- 
-- Hint Extern 2 (has_type _ (tm_app _ _) _) =>
--   eapply T_App; auto : core.
-- Hint Extern 2 (has_type _ (tm_lcase _ _ _ _ _) _) =>
--   eapply T_Lcase; auto : core.
-- Hint Extern 2 (_ = _) => compute; reflexivity : core.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Numbers *)
-- *** 수
-- 
-- Module Numtest.
-- 
-- Definition tm_test :=
--   <{if0
--     (pred
--       (succ
--         (pred
--           ($2 * $0))))
--     then $5
--     else $6}>.
-- 
-- Example typechecks :
--   <{ empty |-- tm_test \in Nat }>.
-- Proof.
--   unfold tm_test.
--   (* This typing derivation is quite deep, so we need
--      to increase the max search depth of [auto] from the
--      default 5 to 10. *)
-- 이 타이핑 유도는 깊이가 꽤 크므로 [auto]의 최대 탐색 깊이를 기본값 5에서 10으로 늘려야 한다.
--   auto 10.
-- (* FILL IN HERE *) Admitted.
-- 
-- Example reduces :
--   tm_test -->* 5.
-- Proof.
-- (*
--   unfold tm_test. normalize.
-- *)
-- (* FILL IN HERE *) Admitted.
-- 
-- End Numtest.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Products *)
-- *** 곱 타입
-- 
-- Module ProdTest.
-- 
-- Definition tm_test :=
--   <{(($5,$6),$7).fst.snd}>.
-- 
-- Example typechecks :
--   <{ empty |-- tm_test \in Nat }>.
-- Proof. unfold tm_test. eauto. (* FILL IN HERE *) Admitted.
-- 
-- Example reduces :
--   tm_test -->* 6.
-- Proof.
-- (*
--   unfold tm_test. normalize.
-- *)
-- (* FILL IN HERE *) Admitted.
-- 
-- End ProdTest.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** [let] *)
-- 
-- Module LetTest.
-- 
-- Definition tm_test :=
--   <{let x = (pred $6) in
--     (succ x)}>.
-- 
-- Example typechecks :
--   <{ empty |-- tm_test \in Nat }>.
-- Proof. unfold tm_test. eauto.
-- (* FILL IN HERE *) Admitted.
-- 
-- Example reduces :
--   tm_test -->* 6.
-- Proof.
-- (*
--   unfold tm_test. normalize.
-- *)
-- (* FILL IN HERE *) Admitted.
-- 
-- End LetTest.
-- 
-- Module LetTest1.
-- 
-- Definition tm_test :=
--   <{ let z = pred $6 in
--      (succ z) }>.
-- 
-- Example typechecks :
--   <{ empty |-- tm_test \in Nat }>.
-- Proof. unfold tm_test. eauto.
-- (* FILL IN HERE *) Admitted.
-- 
-- Example reduces :
--   tm_test -->* 6.
-- Proof.
-- (*
--   unfold tm_test. normalize.
-- *)
-- (* FILL IN HERE *) Admitted.
-- 
-- End LetTest1.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Sums *)
-- *** 합 타입
-- 
-- Module Sumtest1.
-- 
-- Definition tm_test :=
--   <{ case (inl Nat $5) of
--      | inl x => x
--      | inr y => y }>.
-- 
-- Example typechecks :
--   <{ empty |-- tm_test \in Nat }>.
-- Proof. unfold tm_test. eauto. (* FILL IN HERE *) Admitted.
-- 
-- Example reduces :
--   tm_test -->* 5.
-- Proof.
-- (*
--   unfold tm_test. normalize.
-- *)
-- (* FILL IN HERE *) Admitted.
-- 
-- End Sumtest1.
-- 
-- Module Sumtest2.
-- 
-- (* let processSum =
--      \x:Nat+Nat.
--         case x of
--           inl n => n
--           inr n => tm_test0 n then 1 else 0 in
--    (processSum (inl Nat 5), processSum (inr Nat 5))    *)
-- 
-- Definition tm_test :=
--   <{ let processSum =
--      (\x:Nat + Nat,
--        case x of
--         | inl n => n
--         | inr n => (if0 n then $1 else $0)) in
--      (processSum (inl Nat $5), processSum (inr Nat $5)) }>.
-- 
-- Example typechecks :
--   <{ empty |-- tm_test \in Nat * Nat }>.
-- Proof. unfold tm_test. eauto 10. (* FILL IN HERE *) Admitted.
-- 
-- Example reduces :
--   tm_test -->* <{ ($5, $0) }>.
-- Proof.
-- (*
--   unfold tm_test. normalize.
-- *)
-- (* FILL IN HERE *) Admitted.
-- 
-- End Sumtest2.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Lists *)
-- *** 리스트
-- 
-- Module ListTest.
-- 
-- (* let l = cons 5 (cons 6 (nil Nat)) in
--    case l of
--      nil => 0
--    | x::y => x*x *)
-- 
-- Definition tm_test :=
--   <{ let l = ($5 :: $6 :: (nil Nat)) in
--      case l of
--      | nil => $0
--      | x :: y => (x * x) }>.
-- 
-- Example typechecks :
--   <{ empty |-- tm_test \in Nat }>.
-- Proof. unfold tm_test. eauto. (* FILL IN HERE *) Admitted.
-- 
-- Example reduces :
--   tm_test -->* 25.
-- Proof.
-- (*
--   unfold tm_test. normalize.
-- *)
-- (* FILL IN HERE *) Admitted.
-- 
-- End ListTest.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** [fix] *)
-- 
-- Module FixTest1.
-- 
-- Definition fact :=
--   <{ fix
--       (\f:Nat->Nat,
--         \a:Nat,
--          if0 a then $1 else (a * (f (pred a)))) }>.
-- 
-- (** (Warning: you may be able to typecheck [fact] but still have some
--     rules wrong!) *)
-- 일부 규칙에 오류가 있어도 [fact]가 타입 검사를 통과할 수 있다는 점에 주의하자.
-- 
-- Example typechecks :
--   <{ empty |-- fact \in Nat -> Nat }>.
-- Proof. unfold fact. auto 10. (* FILL IN HERE *) Admitted.
-- 
-- Example reduces :
--   <{ fact $4 }> -->* 24.
-- Proof.
-- (*
--   unfold fact. normalize.
-- *)
-- (* FILL IN HERE *) Admitted.
-- 
-- End FixTest1.
-- 
-- Module FixTest2.
-- 
-- Definition map :=
--   <{ \g:Nat->Nat,
--        fix
--          (\f:(List Nat)->(List Nat),
--             \l:List Nat,
--                case l of
--                | nil => nil Nat
--                | x::l => ((g x)::(f l))) }>.
-- 
-- Example typechecks :
--   <{ empty |-- map \in
--      (Nat -> Nat) -> (List Nat) -> (List Nat) }>.
-- Proof. unfold map. auto 10. (* FILL IN HERE *) Admitted.
-- 
-- Example reduces :
--   <{ map (\a:Nat, succ a) ($1 :: $2 :: (nil Nat)) }>
--   -->* <{ $2 :: $3 :: (nil Nat) }>.
-- Proof.
-- (*
--   unfold map. normalize.
-- *)
-- (* FILL IN HERE *) Admitted.
-- 
-- End FixTest2.
-- 
-- Module FixTest3.
-- 
-- Definition equal :=
--   <{ fix
--         (\eq:Nat->Nat->Nat,
--            \m:Nat, \n:Nat,
--              if0 m then (if0 n then $1 else $0)
--              else (if0 n
--                    then $0
--                    else (eq (pred m) (pred n)))) }>.
-- 
-- Example typechecks :
--  <{ empty |-- equal \in Nat -> Nat -> Nat }>.
-- Proof. unfold equal. auto 10. (* FILL IN HERE *) Admitted.
-- 
-- Example reduces :
--   <{ equal $4 $4 }> -->* 1.
-- Proof.
-- (*
--   unfold equal. normalize.
-- *)
-- (* FILL IN HERE *) Admitted.
-- (* GRADE_THEOREM 0.25: reduces *)
-- 
-- Example reduces2 :
--   <{ equal $4 $5 }> -->* 0.
-- Proof.
-- (*
--   unfold equal. normalize.
-- *)
-- (* FILL IN HERE *) Admitted.
-- (* GRADE_THEOREM 0.25: reduces2 *)
-- 
-- End FixTest3.
-- 
-- Module FixTest4.
-- 
-- Definition eotest :=
--   <{ let evenodd =
--            fix
--            (\eo: (Nat -> Nat) * (Nat -> Nat),
--               (\n:Nat, if0 n then $1 else (eo.snd (pred n)),
--                \n:Nat, if0 n then $0 else (eo.fst (pred n)))) in
--      let even = evenodd.fst in
--      let odd  = evenodd.snd in
--      (even $3, even $4) }>.
-- 
-- Example typechecks :
--   <{ empty |-- eotest \in Nat * Nat }>.
-- Proof. unfold eotest. eauto 30. (* FILL IN HERE *) Admitted.
-- 
-- Example reduces :
--   eotest -->* <{ ($0, $1) }>.
-- Proof.
-- (*
--   unfold eotest. eauto 10. normalize.
-- *)
-- (* FILL IN HERE *) Admitted.
-- 
-- End FixTest4.
-- End Examples.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Properties of Typing *)
-- ** 타이핑의 성질
-- 
-- (** The proofs of progress and preservation for this enriched system
--     are essentially the same (though of course longer) as for the pure
--     STLC. *)
-- 확장한 체계의 진행성과 보존성 증명은 길어지긴 해도 순수 STLC에서와 본질적으로 같다.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Progress *)
-- *** 진행성
-- 
-- (** **** Exercise: 3 stars, standard (STLCExtended.progress)
-- **** 연습문제: 별 3개, 표준 (STLCExtended.progress)
-- 
--     Complete the proof of [progress].
-- [progress]의 증명을 완성한다.
-- 
--     Theorem: Suppose empty |-- t \in T.  Then either
-- 정리. empty |-- t \in T라고 하자. 그러면 다음 둘 중 하나가 성립한다.
--       1. t is a value, or
-- 1. t는 값이다.
--       2. t --> t' for some t'.
-- 2. 어떤 t'에 대해 t --> t'이다.
-- 
--     Proof: By induction on the given typing derivation. *)
-- 증명. 주어진 타이핑 유도에 대한 귀납법을 사용한다.
-- Theorem progress : forall t T,
--      <{ empty |-- t \in T }> ->
--      value t \/ exists t', t --> t'.
-- Proof with eauto.
--   intros t T Ht.
--   remember empty as Gamma.
--   generalize dependent HeqGamma.
--   induction Ht; intros HeqGamma; subst.
--   - (* T_Var *)
--     (* The final rule in the given typing derivation cannot be
--        [T_Var], since it can never be the case that
--        [empty |-- x \in T] (since the context is empty). *)
-- 주어진 타이핑 유도의 마지막 규칙은 [T_Var]일 수 없다. 문맥이 비어 있으므로 [empty |-- x \in T]는
-- 성립하지 않기 때문이다.
--     discriminate H.
--   - (* T_Abs *)
--     (* If the [T_Abs] rule was the last used, then
--        [t = \ x0 : T2, t1], which is a value. *)
-- 마지막에 쓴 규칙이 [T_Abs]라면 [t = \ x0 : T2, t1]이고, 이 항은 값이다.
--     left...
--   - (* T_App *)
--     (* If the last rule applied was T_App, then [t = t1 t2],
--        and we know from the form of the rule that
--          [empty |-- t1 \in T1 -> T2]
--          [empty |-- t2 \in T1]
--        By the induction hypothesis, each of t1 and t2 either is
--        a value or can take a step. *)
-- 마지막 규칙이 T_App라면 [t = t1 t2]다. 규칙의 전제로부터 [empty |-- t1 \in T1 -> T2]와
-- [empty |-- t2 \in T1]을 안다. 귀납 가설에 따라 t1과 t2는 각각 값이거나 한 단계 환원할 수 있다.
--     right.
--     destruct IHHt1; subst...
--     + (* t1 is a value *)
-- t1은 값이다.
--       destruct IHHt2; subst...
--       * (* t2 is a value *)
-- t2가 값이다.
--         (* If both [t1] and [t2] are values, then we know that
--            [t1 = \x0 : T0, t11], since abstractions are the
--            only values that can have an arrow type.  But
--            [(\x0 : T0, t11) t2 --> [x:=t2]t11] by [ST_AppAbs]. *)
-- [t1]과 [t2]가 모두 값이면 [t1 = \x0 : T0, t11]이다. 함수 타입을 가질 수 있는 값은 추상뿐이기
-- 때문이다. 이때 [ST_AppAbs]에 따라 [(\x0 : T0, t11) t2 --> [x:=t2]t11]이다.
--         destruct H; try solve_by_invert.
--         exists <{ [x0 := t2]t1 }>...
--       * (* t2 steps *)
-- t2가 한 단계 환원되는 경우
--         (* If [t1] is a value and [t2 --> t2'],
--            then [t1 t2 --> t1 t2'] by [ST_App2]. *)
-- [t1]이 값이고 [t2 --> t2']이면 [ST_App2]에 따라 [t1 t2 --> t1 t2']이다.
--         destruct H0 as [t2' Hstp]. exists <{t1 t2'}>...
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       (* Finally, If [t1 --> t1'], then [t1 t2 --> t1' t2]
--          by [ST_App1]. *)
-- 마지막으로 [t1 --> t1']이면 [ST_App1]에 따라 [t1 t2 --> t1' t2]이다.
--       destruct H as [t1' Hstp]. exists <{t1' t2}>...
--   - (* T_Nat *)
--     left...
--   - (* T_Succ *)
--     right.
--     destruct IHHt...
--     + (* t1 is a value *)
-- t1은 값이다.
--       destruct H; try solve_by_invert.
--       exists <{ $(S n) }>...
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       destruct H as [t' Hstp].
--       exists <{succ t'}>...
--   - (* T_Pred *)
--     right.
--     destruct IHHt...
--     + (* t1 is a value *)
-- t1은 값이다.
--       destruct H; try solve_by_invert.
--       exists <{ $(n - 1) }>...
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       destruct H as [t' Hstp].
--       exists <{pred t'}>...
--   - (* T_Mult *)
--     right.
--     destruct IHHt1...
--     + (* t1 is a value *)
-- t1은 값이다.
--       destruct IHHt2...
--       * (* t2 is a value *)
-- t2가 값이다.
--         destruct H; try solve_by_invert.
--         destruct H0; try solve_by_invert.
--         exists <{ $(n * n0) }>...
--       * (* t2 steps *)
-- t2가 한 단계 환원되는 경우
--         destruct H0 as [t2' Hstp].
--         exists <{t1 * t2'}>...
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       destruct H as [t1' Hstp].
--       exists <{t1' * t2}>...
--   - (* T_Test0 *)
--     right.
--     destruct IHHt1...
--     + (* t1 is a value *)
-- t1은 값이다.
--       destruct H; try solve_by_invert.
--       destruct n as [|n'].
--       * (* n1=0 *)
--         exists t2...
--       * (* n1<>0 *)
--         exists t3...
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       destruct H as [t1' H0].
--       exists <{if0 t1' then t2 else t3}>...
--   - (* T_Inl *)
--     destruct IHHt...
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       right. destruct H as [t1' Hstp]...
--       (* exists (tm_inl _ t1')... *)
--   - (* T_Inr *)
--     destruct IHHt...
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       right. destruct H as [t1' Hstp]...
--       (* exists (tm_inr _ t1')... *)
--   - (* T_Case *)
--     right.
--     destruct IHHt1...
--     + (* t0 is a value *)
-- t0가 값인 경우
--       destruct H; try solve_by_invert.
--       * (* t0 is inl *)
-- t0가 inl인 경우
--         exists <{ [x1:=v]t1 }>...
--       * (* t0 is inr *)
-- t0가 inr인 경우
--         exists <{ [x2:=v]t2 }>...
--     + (* t0 steps *)
-- t0가 한 단계 환원되는 경우
--       destruct H as [t0' Hstp].
--       exists <{case t0' of | inl x1 => t1 | inr x2 => t2}>...
--   - (* T_Nil *)
--     left...
--   - (* T_Cons *)
--     destruct IHHt1...
--     + (* head is a value *)
-- 리스트의 머리가 값인 경우
--       destruct IHHt2...
--       * (* tail steps *)
-- 리스트의 꼬리가 한 단계 환원되는 경우
--         right. destruct H0 as [t2' Hstp].
--         exists <{t1 :: t2'}>...
--     + (* head steps *)
-- 리스트의 머리가 한 단계 환원되는 경우
--       right. destruct H as [t1' Hstp].
--       exists <{t1' :: t2}>...
--   - (* T_Lcase *)
--     right.
--     destruct IHHt1...
--     + (* t1 is a value *)
-- t1은 값이다.
--       destruct H; try solve_by_invert.
--       * (* t1=tm_nil *)
--         exists t2...
--       * (* t1=tm_cons v1 v2 *)
--         exists <{ [x2:=v2]([x1:=v1]t3) }>...
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       destruct H as [t1' Hstp].
--       exists <{case t1' of | nil => t2 | x1 :: x2 => t3}>...
--   - (* T_Unit *)
--     left...
-- 
--   (* Complete the proof. *)
-- 증명을 완성한다.
-- 
--   (* pairs *)
-- 쌍
--   (* FILL IN HERE *)
--   (* let *)
-- let 바인딩
--   (* FILL IN HERE *)
--   (* fix *)
-- 고정점 연산자 fix
--   (* FILL IN HERE *)
-- (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Weakening *)
-- ** 약화
-- 
-- (** The weakening claim and (automated) proof are exactly the
--     same as for the original STLC. (We only need to increase the
--     search depth of eauto to 7.) *)
-- 약화 정리의 명제와 자동화된 증명은 원래 STLC와 같다. eauto의 탐색 깊이만 7로 늘리면 된다.
-- 
-- Lemma weakening : forall Gamma Gamma' t T,
--      includedin Gamma Gamma' ->
--      <{ Gamma  |-- t \in T }> ->
--      <{ Gamma' |-- t \in T }>.
-- Proof.
--   intros Gamma Gamma' t T H Ht.
--   generalize dependent Gamma'.
--   induction Ht; eauto 7 using includedin_update.
-- Qed.
-- 
-- Lemma weakening_empty : forall Gamma t T,
--      <{ empty |-- t \in T }> ->
--      <{ Gamma |-- t \in T }>.
-- Proof.
--   intros Gamma t T.
--   eapply weakening.
--   discriminate.
-- Qed.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Substitution *)
-- *** 치환
-- 
-- (** **** Exercise: 2 stars, standard (STLCExtended.substitution_preserves_typing)
-- **** 연습문제: 별 2개, 표준 (STLCExtended.substitution_preserves_typing)
-- 
--     Complete the proof of [substitution_preserves_typing]. *)
-- [substitution_preserves_typing]의 증명을 완성한다.
-- 
-- Lemma substitution_preserves_typing : forall Gamma x U t v T,
--   <{ x |-> U ; Gamma |-- t \in T }> ->
--   <{ empty |-- v \in U }>  ->
--   <{ Gamma |-- [x:=v]t \in T }>.
-- Proof with eauto.
--   intros Gamma x U t v T Ht Hv.
--   generalize dependent Gamma. generalize dependent T.
--   (* Proof: By induction on the term [t].  Most cases follow
--      directly from the IH, with the exception of [var]
--      and [abs]. These aren't automatic because we must
--      reason about how the variables interact. The proofs
--      of these cases are similar to the ones in STLC.
--      We refer the reader to StlcProp.v for explanations. *)
-- 증명. 항 [t]에 대한 귀납법을 쓴다. [var]와 [abs]를 제외하면 대부분의 경우가 귀납 가설에서 바로
-- 따라온다. 두 경우는 변수 사이의 관계를 따져야 해서 자동으로 풀리지 않는다. 이 경우의 증명은
-- STLC에서와 비슷하다. 자세한 설명은 StlcProp.v를 참고하자.
--   induction t; intros T Gamma H;
--   (* in each case, we'll want to get at the derivation of H *)
-- 각 경우에 H를 어떻게 유도했는지 살펴본다.
--     inversion H; clear H; subst; simpl; eauto.
--   - (* var *)
-- 변수(var)
--     rename s into y. destruct (eqb_spec x y); subst.
--     + (* x=y *)
--       rewrite update_eq in H2.
--       injection H2 as H2; subst.
--       apply weakening_empty. assumption.
--     + (* x<>y *)
--       apply T_Var. rewrite update_neq in H2; auto.
--   - (* abs *)
-- 추상화(abs)
--     rename s into y, t into S.
--     destruct (eqb_spec x y); subst; apply T_Abs.
--     + (* x=y *)
--       rewrite update_shadow in H5. assumption.
--     + (* x<>y *)
--       apply IHt.
--       rewrite update_permute; auto.
-- 
--   - (* tm_case *)
--     rename s into x1, s0 into x2.
--     eapply T_Case...
--     + (* left arm *)
-- 왼쪽 분기
--       destruct (eqb_spec x x1); subst.
--       * (* x = x1 *)
--         rewrite update_shadow in H8. assumption.
--       * (* x <> x1 *)
--         apply IHt2.
--         rewrite update_permute; auto.
--     + (* right arm *)
-- 오른쪽 분기
--       destruct (eqb_spec x x2); subst.
--       * (* x = x2 *)
--         rewrite update_shadow in H9. assumption.
--       * (* x <> x2 *)
--         apply IHt3.
--         rewrite update_permute; auto.
--   - (* tm_lcase *)
--     rename s into y1, s0 into y2.
--     eapply T_Lcase...
--     destruct (eqb_spec x y1); subst.
--     + (* x=y1 *)
--       destruct (eqb_spec y2 y1); subst.
--       * (* y2=y1 *)
--         repeat rewrite update_shadow in H9.
--         rewrite update_shadow.
--         assumption.
--       * rewrite update_permute in H9; [|assumption].
--         rewrite update_shadow in H9.
--         rewrite update_permute;  assumption.
--     + (* x<>y1 *)
--       destruct (eqb_spec x y2); subst.
--       * (* x=y2 *)
--         rewrite update_shadow in H9.
--         assumption.
--       * (* x<>y2 *)
--         apply IHt3.
--         rewrite (update_permute _ _ _ _ _ _ n0) in H9.
--         rewrite (update_permute _ _ _ _ _ _ n) in H9.
--         assumption.
-- 
--   (* Complete the proof. *)
-- 증명을 완성한다.
-- 
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Preservation *)
-- *** 보존성
-- 
-- (** **** Exercise: 3 stars, standard (STLCExtended.preservation)
-- **** 연습문제: 별 3개, 표준 (STLCExtended.preservation)
-- 
--     Complete the proof of [preservation]. *)
-- [preservation]의 증명을 완성한다.
-- 
-- Theorem preservation : forall t t' T,
--      <{ empty |-- t \in T }> ->
--      t --> t'  ->
--      <{ empty |-- t' \in T }>.
-- Proof with eauto.
--   intros t t' T HT. generalize dependent t'.
--   remember empty as Gamma.
--   (* Proof: By induction on the given typing derivation.  Many
--      cases are contradictory ([T_Var], [T_Abs]).  We show just
--      the interesting ones. Again, we refer the reader to
--      StlcProp.v for explanations. *)
-- 증명. 주어진 타이핑 유도에 대한 귀납법을 사용한다. [T_Var], [T_Abs]를 비롯해 여러 경우에서
-- 모순이 나온다. 여기서는 따로 살펴볼 만한 경우만 보인다. 자세한 설명은 StlcProp.v를 참고하자.
--   induction HT;
--     intros t' HE; subst; inversion HE; subst...
--   - (* T_App *)
--     inversion HE; subst...
--     + (* ST_AppAbs *)
--       apply substitution_preserves_typing with T2...
--       inversion HT1...
--   (* T_Case *)
--   - (* ST_CaseInl *)
--     inversion HT1; subst.
--     eapply substitution_preserves_typing...
--   - (* ST_CaseInr *)
--     inversion HT1; subst.
--     eapply substitution_preserves_typing...
--   - (* T_Lcase *)
--     + (* ST_LcaseCons *)
--       inversion HT1; subst.
--       apply substitution_preserves_typing with <{{List T1}}>...
--       apply substitution_preserves_typing with T1...
-- 
--   (* Complete the proof. *)
-- 증명을 완성한다.
-- 
--   (* fst and snd *)
-- fst와 snd
--   (* FILL IN HERE *)
--   (* let *)
-- let 바인딩
--   (* FILL IN HERE *)
--   (* fix *)
-- 고정점 연산자 fix
--   (* FILL IN HERE *)
-- (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- End STLCExtended.
-- 
-- (* 2026-08-24 09:57 *)
