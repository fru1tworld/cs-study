-- Software Foundations in Lean, student edition (Apache-2.0).
-- Project-local imports adapted from the Penn distribution.
-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
import SoftwareFoundation.«02_PLF».Support.SFLCompat

--  # Typeclasses
-- # 타입 클래스

--  Chapter Poly introduced **parametric polymorphism**, declaring a type
--  variable with no constraint on it.
-- Poly 장에서는 타입 변수를 아무 제약 없이 선언하는 **매개변수적 다형성**을 소개했다.
--
--  This lets us work with a type like `List α`, writing functions like
--  `List.reverse` and `List.length` and proofs like `List.length_reverse`,
--  which use only the list's structure and never inspect any particular
--  `a : α`.
-- 이 덕분에 `List α` 같은 타입에 대해 `List.reverse`, `List.length` 같은 함수와
-- `List.length_reverse` 같은 증명을 작성할 수 있다. 이들은 리스트의 구조만 사용하고 개별 원소
-- `a : α`의 값은 들여다보지 않는다.
--
--  Sometimes, though, we want less freedom: rather than leaving `α`
--  completely generic, we want to partially specify its behavior. In Lean,
--  this is done through a form of "ad hoc polymorphism" called
--  **typeclasses**. The concept originated in Haskell and is analogous to
--  features you may know from other languages, such as traits in Rust.
-- 하지만 때로는 `α`를 완전히 임의의 타입으로 두기보다 어떤 동작을 지원해야 하는지만 정하고 싶다.
-- Lean에서는 임시 다형성(ad hoc polymorphism)의 한 형태인 **타입 클래스**를 사용한다. Haskell에서
-- 시작된 개념으로 Rust의 트레이트 등 다른 언어에서도 비슷한 기능을 볼 수 있다.

--  ## Why We Need Typeclasses
-- ## 타입 클래스가 필요한 이유

--  Consider the following function, which checks whether a natural number
--  occurs in a list:
-- 다음 함수는 리스트 안에 특정 자연수가 있는지 검사한다.

def List.elemNat (n : Nat) (ms : List Nat) : Bool :=
  match ms with
  | [] => false
  | m :: ms' => bif n == m then true else elemNat n ms'

theorem List.elem_nat_nil (n : Nat) : [].elemNat n = false := by rfl

theorem List.elem_nat_cons (n m : Nat) (ms : List Nat) :
    (m :: ms).elemNat n = bif n == m then true else elemNat n ms := by rfl

#eval [0, 1].elemNat 0
#eval [0, 1].elemNat 1
#eval [0, 1].elemNat 2

--  What if we want this to work for lists of *any* element type, not just
--  `Nat`? Parametric polymorphism suggests simply replacing `Nat` with a
--  type variable `α`, but that produces a puzzling error:
-- `Nat`에 한정하지 않고 어떤 원소 타입의 리스트에서도 이 함수를 쓰려면 어떻게 해야 할까?
-- 매개변수적 다형성을 떠올리면 `Nat`을 타입 변수 `α`로 바꾸면 될 것 같지만 다음과 같은 오류가
-- 발생한다.

sf_expect_failure_in
  def List.elemPoly {α : Type} (x : α) (ys : List α) : Bool :=
    match ys with
    | [] => false
    | y :: ys' => bif x == y then true else elemPoly x ys'

--  Output:
--    failed to synthesize instance of type class
--      BEq α
--
--    Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
-- 힌트: `set_option trace.Meta.synthInstance true` 명령으로 타입 클래스 인스턴스 탐색이 실패한
-- 과정을 살펴볼 수 있다.

--  Lean is trying to use typeclasses to work out how `==` should behave on
--  a value of type `α`. We'll see exactly why shortly; for now, here's one
--  way to sidestep the problem: have the caller supply the equality test
--  to use.
-- Lean은 타입 클래스에서 `α` 타입 값의 `==` 연산을 찾으려 한다. 이유는 잠시 뒤에 살펴보자. 우선
-- 호출하는 쪽에서 동등성 검사 함수를 직접 넘겨 주면 문제를 피할 수 있다.

def List.elemPolyEq {α : Type} (eq : α → α → Bool) (x : α) (ys : List α) : Bool :=
  match ys with
  | [] => false
  | y :: ys' => bif eq x y then true else elemPolyEq eq x ys'

#eval [0, 1].elemPolyEq Nat.beq 0

--  This works, but it's tedious: every caller has to know, and remember to
--  supply, the right equality function.
-- 이 방식은 동작하지만 호출할 때마다 어떤 동등성 함수를 써야 하는지 알아야 하고 그 함수를 매번
-- 전달해야 한다.
--
--  Typeclasses automate this — instead of the programmer passing the
--  function explicitly, Lean searches for one and provides it on its own.
--  We specify something we want Lean to search for by declaring a `class`
--  with the needed function as a field; a `class` is like an interface in
--  Java or a trait in Rust. Particular implementations of that class are
--  called *instances*; each type can have its own instance of a class. For
--  functions that would use such instances, we specify the name of the
--  class in an *instance implicit* on the polymorphic variable that the
--  instance's function applies to. This directs Lean to rely on the class
--  inside the function, and to find and fill in the appropriate instance
--  when the function is called.
-- 타입 클래스를 쓰면 Lean이 필요한 함수를 찾아 전달한다. 먼저 찾으려는 함수를 필드로 갖는 `class`를
-- 선언한다. `class`는 Java의 인터페이스나 Rust의 트레이트와 비슷하다. 클래스의 구체적인 구현을
-- 인스턴스라고 하며 타입마다 자신에게 맞는 인스턴스를 가질 수 있다. 다형 함수에서는 해당 타입
-- 변수에 필요한 클래스 이름을 *인스턴스 암시적 인자*로 지정한다. 그러면 함수 본문은 그 클래스에
-- 의존하고, 함수가 호출되는 시점에 Lean이 알맞은 인스턴스를 찾아 넣는다.
--
--  Here is what this looks like for `List.elemPoly`:
-- `List.elemPoly`에 적용하면 다음과 같다.

def List.elemPoly {α : Type} [BEq α] (x : α) (ys : List α) : Bool :=
  match ys with
  | [] => false
  | y :: ys' => bif x == y then true else elemPoly x ys'

theorem List.elemPoly_nil {α : Type} [BEq α] (x : α) : [].elemPoly x = false := by rfl

theorem List.elemPoly_cons {α : Type} [BEq α] (x y : α) (ys : List α) :
    (y :: ys).elemPoly x = bif x == y then true else elemPoly x ys := by rfl

#eval [0, 1].elemPoly 0

--  Comparing `List.elemPolyEq` with `List.elemPoly`, we see three
--  differences. First, `List.elemPolyEq` takes an *explicit* parameter
--  `eq`, whereas `List.elemPoly` specifies an instance implicit `[BEq α]`.
--  The instance implicit indicates that an instance of `BEq` must be
--  provided at call sites for the particular type `α` that is used.
--  Second, whereas `List.elemPolyEq` invokes the parameter `eq` to test
--  equality, `List.elemPoly` uses `==` instead. As Lists noted when we
--  first used it, `==` on `Nat` comes from the `BEq` typeclass. Finally,
--  whereas `[0, 1].elemPolyEq Nat.beq 0` passes the equality function
--  `Nat.beq` explicitly, in `[0, 1].elemPoly 0` Lean fills it in
--  automatically based on the type `Nat` of the `List`. (It's tempting to
--  assume Lean fills in `Nat.beq` itself here — it doesn't; we'll see
--  exactly which `BEq` instance it finds, and why, in "Deciding
--  Propositions" later in this chapter.)
-- `List.elemPolyEq`와 `List.elemPoly`를 비교하면 세 가지가 달라진다. 첫째, `List.elemPolyEq`는
-- 명시적 매개변수 `eq`를 받지만 `List.elemPoly`는 인스턴스 암시적 인자 `[BEq α]`를 지정한다. 호출
-- 시 실제 `α`에 맞는 `BEq` 인스턴스가 필요하다는 뜻이다. 둘째, `List.elemPolyEq`는 동등성을 검사할
-- 때 매개변수 `eq`를 호출하고 `List.elemPoly`는 `==`를 쓴다. Lists 장에서 처음 보았듯이 `Nat`의
-- `==`는 `BEq` 타입 클래스가 제공한다. 셋째, `[0, 1].elemPolyEq Nat.beq 0`에서는 `Nat.beq`를 직접
-- 전달하지만 `[0, 1].elemPoly 0`에서는 Lean이 `List`의 원소 타입 `Nat`을 보고 인스턴스를 채운다.
-- 이때 Lean이 `Nat.beq` 자체를 채울 것 같지만 실제로 어떤 `BEq`를 고르는지와 그 이유는 이 장의
-- ‘명제의 판정’에서 살펴본다.
--
--  Going back to the earlier version of `List.elemPoly`, without the
--  instance implicit, we can now understand the error message: `α` was
--  fully generic, so the `==` in its body would have needed to work for
--  *every* type `α`, and no single `BEq` instance can do that. So Lean's
--  search failed.
-- 인스턴스 암시적 인자가 없었던 처음의 `List.elemPoly`로 돌아가면 오류 메시지를 이해할 수 있다.
-- `α`에 아무 제약이 없으니 본문의 `==`는 가능한 모든 타입 `α`에서 동작해야 한다. 그런 `BEq`
-- 인스턴스 하나를 찾을 수 없어서 탐색이 실패했다.
--
--  Now it is time to dig into the details of what we have seen so far.
--  We'll see exactly how `[BEq α]` gets filled in below, starting with how
--  to define a typeclass in the first place.
-- 이제 타입 클래스를 직접 정의하는 일부터 시작해 `[BEq α]`가 실제로 어떻게 채워지는지 자세히
-- 알아보자.

--  ## Defining Your Own Typeclasses
-- ## 타입 클래스 직접 정의하기

--  `BEq` comes from Lean's standard library. Let's define a typeclass of
--  our own, to see the mechanism — classes, instances, and synthesis —
--  that made `==` resolve automatically above.
-- `BEq`는 Lean 표준 라이브러리가 제공한다. 직접 타입 클래스를 정의하면서 위의 `==`를 자동으로
-- 결정해 준 클래스, 인스턴스, 합성의 관계를 살펴보자.
--
--  Suppose we want a function that returns the first element of a list,
--  defaulting to a given value if the list is empty. As with
--  `List.elemPolyEq` above, here is a version that makes the default value
--  an explicit parameter:
-- 리스트의 첫 원소를 반환하되 빈 리스트에서는 지정한 기본값을 돌려주는 함수를 만들자. 앞의
-- `List.elemPolyEq`처럼 기본값을 명시적인 매개변수로 받으면 다음과 같다.

def List.headOrEx {α : Type} (defaultValue : α) (xs : List α) : α :=
  match xs with
  | [] => defaultValue
  | x :: _ => x

#eval [1, 2, 3].headOrEx 0
#eval ([] : List Nat).headOrEx 0

--  This works, but again it's tedious: every caller has to supply an
--  element of `α` to default to, even when there's an obvious choice based
--  on the type of the things in the list, like `0` for `Nat`.
-- 동작은 하지만 호출할 때마다 `α`의 원소 하나를 기본값으로 전달해야 한다. 리스트 원소가 `Nat`이면
-- `0`을 쓰는 것처럼 타입만 보면 기본값이 뻔한 경우에도 마찬가지다.
--
--  Getting Lean to fill in `defaultValue` automatically takes two things.
--  One is marking the parameter as "searchable," rather than something the
--  caller always supplies explicitly. The other is giving Lean some
--  information about what it should search *for*.
-- Lean이 `defaultValue`를 자동으로 채우게 하려면 두 가지가 필요하다. 호출자가 매번 직접 주는 대신
-- Lean이 검색할 매개변수라고 표시해야 하고, 무엇을 검색할지도 알려 줘야 한다.
--
--  Considering the second problem first: the way to provide this
--  information is to *name* the data we're after — the **default value**
--  of a type. In particular, a `structure` (chapter Lists) is a good way
--  to give this information a name; structures can also bundle together
--  more than one piece of data, which will come in handy later, though we
--  only need a single field here.
-- 둘째 문제부터 보자. 원하는 데이터, 곧 주어진 타입의 **기본값**에 이름을 붙이면 된다. Lists
-- 장에서 본 `structure`가 이 용도에 적합하다. 여기서는 필드 하나면 충분하지만, 여러 데이터를 한데
-- 묶을 수 있다는 점도 나중에 유용하다.
--
--  To address the first problem, we need to mark this particular structure
--  as one Lean should search for automatically — not every
--  `structure`-typed argument should be.
-- 첫째 문제를 해결하려면 Lean이 자동으로 검색할 구조체임을 따로 표시해야 한다. 모든 `structure`
-- 타입의 인자를 자동으로 검색하는 것은 아니기 때문이다.
--
--  Let's build up to what we want in two steps: first the naming, as a
--  plain `structure`; then the marking, by upgrading it to a `class`.
--  Here's the structure — we'll put it in its own namespace so we can
--  reuse the name `DefaultValue` for the class version below:
-- 먼저 일반 `structure`로 이름을 붙이고, 이어서 이를 `class`로 바꿔 검색 대상으로 표시하자. 아래
-- 클래스에서도 `DefaultValue`라는 이름을 쓸 수 있게 첫 구조체는 별도의 네임스페이스에 넣는다.

namespace DefaultValueScratch

structure DefaultValue (α : Type) where
  value : α

--  A value of type `DefaultValue Nat` picks out a particular `Nat` to
--  serve as the type's default: it's built the same way any structure is,
--  by supplying a `Nat` for the `value` field:
-- `DefaultValue Nat`의 값은 기본값으로 사용할 `Nat` 하나를 지정한다. 다른 구조체처럼 `value`
-- 필드에 `Nat` 값을 넣어 만들 수 있다.

def natDefault : DefaultValue Nat where
  value := 0

--  Naming the data this way already lets us take a step toward what we
--  want: a version of `List.headOrEx` can take a `DefaultValue α` argument
--  instead of a raw `α`, with callers supplying a value like `natDefault`
--  instead of a bare `Nat`:
-- 이렇게 이름을 붙이면 `List.headOrEx`가 단순한 `α` 대신 `DefaultValue α`를 받게 할 수 있다.
-- 호출자는 그저 `Nat` 값을 넘기는 대신 `natDefault`처럼 기본값임을 명시한 값을 전달한다.

def List.headOrEx {α : Type} (defaultValue : DefaultValue α) (xs : List α) : α :=
  match xs with
  | [] => defaultValue.value
  | x :: _ => x

end DefaultValueScratch

--  This is more verbose than before — callers must build a `DefaultValue`
--  value first — but it has the right shape: all that's left is marking
--  `DefaultValue` as searchable, so Lean can supply this argument itself.
--  How do we do that? We need to tell Lean that `DefaultValue` is the sort
--  of structure it should search for automatically. We do this by writing
--  `class` in place of `structure`:
-- 호출자가 먼저 `DefaultValue` 값을 만들어야 하니 오히려 코드가 늘었다. 하지만 이제 `DefaultValue`를
-- 검색 대상으로 표시하기만 하면 Lean이 이 인자를 채울 수 있다. `structure` 대신 `class`를 써서
-- `DefaultValue`를 자동으로 검색할 구조체로 선언하자.

class DefaultValue (α : Type) where
  value : α

--  We then provide values of this type a bit differently. Instead of
--  `def`, we use `instance`:
-- 이 타입의 값을 제공하는 방식도 조금 다르다. `def` 대신 `instance`를 쓴다.

instance instDefaultValueNat : DefaultValue Nat where
  value := 0

--  Lean can now find this instance on its own, via *typeclass synthesis*
--  (or *typeclass inference*) — the same process that found `BEq Nat`
--  earlier. That means we can rewrite `List.headOrEx` the same way we
--  rewrote `List.elemPolyEq` into `List.elemPoly` above, replacing the
--  explicit `defaultValue` parameter with an instance implicit:
-- 이제 Lean은 *타입 클래스 합성* 또는 *타입 클래스 추론*으로 이 인스턴스를 직접 찾을 수 있다.
-- 앞에서 `BEq Nat`을 찾은 것과 같은 과정이다. 위에서 `List.elemPolyEq`를 `List.elemPoly`로
-- 바꿨듯이 `List.headOrEx`의 명시적인 `defaultValue` 매개변수도 인스턴스 암시적 인자로 바꿀 수
-- 있다.

def List.headOr {α : Type} [DefaultValue α] (xs : List α) : α :=
  match xs with
  | [] => DefaultValue.value
  | x :: _ => x

#eval [1, 2, 3].headOr
#eval ([] : List Nat).headOr

example : DefaultValue.value = (0 : Nat) := by rfl

--  Notice that we refer to `DefaultValue.value` alone, with no instance
--  named. Because the expression equates `DefaultValue.value` with the
--  `Nat` `0`, Lean selects `instDefaultValueNat`, the instance for
--  `DefaultValue Nat`. We know this because we are able to prove that
--  `DefaultValue.value` is equal to `0`.
-- 여기서는 인스턴스 이름 없이 `DefaultValue.value`만 썼다. 이 식이 `DefaultValue.value`와 `Nat` 값
-- `0`을 비교하므로 Lean은 `DefaultValue Nat`의 인스턴스 `instDefaultValueNat`을 고른다. 실제로
-- `DefaultValue.value`가 `0`과 같다고 증명할 수 있다.
--
--  Let's declare a second instance, for `Int`, the type of integers
--  `... -2, -1, 0, 1, 2, ...`:
-- 이번에는 정수 `... -2, -1, 0, 1, 2, ...`의 타입 `Int`에 대해 두 번째 인스턴스를 선언하자.

instance instDefaultValueInt : DefaultValue Int where
  value := -1

--  We can also create instances for polymorphic types, like `Option α`,
--  whose default is `none`, by giving the instance declaration a
--  parameter:
-- 인스턴스 선언 자체에 매개변수를 두면 다형 타입의 인스턴스도 만들 수 있다. 예를 들어 `Option α`의
-- 기본값은 `none`이다.

instance instDefaultValueOption {α : Type} : DefaultValue (Option α) where
  value := none

--  Now, Lean can infer instances for all these types, including inside
--  `List.headOr`:
-- 이제 Lean이 `List.headOr` 안에서도 이 타입들의 인스턴스를 추론할 수 있다.

example : DefaultValue.value = (0 : Nat) := by rfl
example : DefaultValue.value = (-1 : Int) := by rfl
example : DefaultValue.value = (none : Option Bool) := by rfl
example : DefaultValue.value = (none : Option (List Nat)) := by rfl
example : ([] : List Nat).headOr = 0 := by rfl
example : ([] : List Int).headOr = -1 := by rfl
example : ([] : List (Option Bool)).headOr = none := by rfl
example : ([] : List (Option Bool)).headOr = none := by rfl

--  Synthesis infers instances we could have specified explicitly:
-- 합성은 직접 명시할 수도 있었던 인스턴스를 대신 추론한다.

example : instDefaultValueNat.value = (0 : Nat) := by rfl
example : instDefaultValueInt.value = (-1 : Int) := by rfl
example : instDefaultValueOption.value = (none : Option Nat) := by rfl

--  The option `pp.all` shows which instance Lean picked:
-- `pp.all` 옵션을 켜면 Lean이 선택한 인스턴스가 보인다.

set_option pp.all true in
#check (DefaultValue.value : Nat)

--  Output:
--    @DefaultValue.value Nat instDefaultValueNat : Nat

set_option pp.all true in
#check (DefaultValue.value : Int)

--  Output:
--    @DefaultValue.value Int instDefaultValueInt : Int

--  This reveals `instDefaultValueNat` and `instDefaultValueInt` as the
--  instances Lean picked. The `#synth` command runs the same search
--  directly:
-- Lean이 각각 `instDefaultValueNat`과 `instDefaultValueInt`를 골랐음을 확인할 수 있다. `#synth`
-- 명령으로 같은 탐색을 직접 실행해도 된다.

#synth DefaultValue Nat

--  Output:
--    instDefaultValueNat

--  For a typeclass like `DefaultValue` that carries data — a term, such as
--  the `0` above, rather than only proofs (which we will see below) — we
--  expect at most one instance per type, so this search has a unique
--  answer.
-- `DefaultValue`처럼 데이터를 담는 타입 클래스는 타입별로 인스턴스가 많아야 하나라고 기대한다.
-- 여기서 데이터란 아래에서 다룰 증명만이 아니라 위의 `0` 같은 항도 담는다는 뜻이다. 그러면 검색
-- 결과가 하나로 결정된다.
--
--  We'll put `DefaultValue`'s standard-library equivalent, `Inhabited`, to
--  work later in this chapter, when we define maps that need a default
--  value for a generic type. First, though, let's go back to
--  `List.elemPoly` and see how its `[BEq α]` argument actually gets
--  resolved.
-- 이 장 뒤쪽에서 임의 타입의 기본값이 필요한 맵을 정의할 때 `DefaultValue`에 대응하는 표준
-- 라이브러리의 `Inhabited`를 사용한다. 먼저 `List.elemPoly`로 돌아가 `[BEq α]` 인자가 어떻게
-- 결정되는지 보자.

--  ## Using Typeclasses
-- ## 타입 클래스 사용하기

--  Let's check what `==` meant for `List.elemNat`, with notation display
--  turned off:
-- 표기법 표시를 끄고 `List.elemNat`에 사용한 `==`의 뜻을 살펴보자.

set_option pp.notation false in
#check 1 == 2

--  Output:
--    BEq.beq 1 2 : Bool

--  Rather than `Nat.beq`, `==` turns out to be notation for `BEq.beq`, a
--  field of exactly the kind of typeclass we just learned to define:
-- `==`는 `Nat.beq` 자체가 아니라 `BEq.beq`의 표기법이다. 방금 배운 방식으로 정의한 타입 클래스의
-- 필드다.

sf_recall
  class BEq (α : Type) where
      beq : α → α → Bool

--  Writing `x == y` makes Lean search for an *instance* of `BEq` for the
--  type of `x` and `y`, the same way it searched for a `DefaultValue`
--  instance above. Here is one way to define such an instance for `Nat`:
-- `x == y`라고 쓰면 Lean은 `x`와 `y`의 타입에 맞는 `BEq` 인스턴스를 찾는다. 앞서 `DefaultValue`
-- 인스턴스를 찾았던 방식과 같다. `Nat`의 인스턴스는 다음처럼 직접 정의할 수 있다.

instance (priority := low) instNatbeq : BEq Nat where
  beq := Nat.beq

--  This instance is given low priority so that it doesn't override the
--  standard library's own `BEq Nat` instance — which, as we'll see later
--  in this chapter, is actually derived from `Nat`'s decidable equality
--  rather than from `Nat.beq` directly. Declaring it here just illustrates
--  what a hand-written `BEq` instance looks like, the same way
--  `instDefaultValueNat` illustrated a hand-written `DefaultValue`
--  instance earlier.
-- 이 인스턴스는 표준 라이브러리의 `BEq Nat`보다 우선순위를 낮게 지정했다. 뒤에서 보겠지만 표준
-- 인스턴스는 `Nat.beq`를 직접 쓰지 않고 `Nat`의 판정 가능한 동등성에서 유도한다. 여기서 직접
-- 작성한 이유는 앞의 `instDefaultValueNat`에서 `DefaultValue` 인스턴스를 보여 주었듯 `BEq`
-- 인스턴스가 어떻게 생겼는지 보여 주기 위해서다.
--
--  If you prefer a specific instance you can provide it explicitly, by
--  using `@` to make the instance argument explicit. Here we provide our
--  `instNatbeq` instance specifically.
-- 특정 인스턴스를 쓰고 싶다면 `@`로 인스턴스 인자를 명시적으로 지정할 수 있다. 여기서는 직접
-- 정의한 `instNatbeq`를 전달한다.

#eval @List.elemPoly Nat instNatbeq 1 [1,2,3]

--  Output:
--    true

--  ### Exercise (1 star): List.elem_poly_eq_elem_nat ⭐
-- ### 연습문제(별 1개): List.elem_poly_eq_elem_nat ⭐

--  Prove that `List.elemPoly` agrees with `List.elemNat` when specialized
--  to natural numbers.
-- 자연수에 적용한 `List.elemPoly`가 `List.elemNat`과 같은 결과를 낸다는 것을 증명하라.

theorem List.elemPoly_eq_elemNat (ms : List Nat) (n : Nat) : ms.elemPoly n = ms.elemNat n := by
  sorry

--  ## Proof-Carrying Typeclasses
-- ## 증명을 담는 타입 클래스

--  The above examples enforce no conditions on the data an instance may
--  carry — any value of the right type will do. But sometimes enforcing
--  constraints on data is useful. For example, suppose we want to specify
--  that a type has not just a single element, but two. Here is a first
--  attempt:
-- 앞선 예제에서는 인스턴스가 담는 데이터의 타입만 맞으면 어떤 값이든 쓸 수 있었다. 때로는 데이터에
-- 조건을 붙이는 편이 유용하다. 예를 들어 어떤 타입에 원소가 하나뿐 아니라 두 개 있다는 사실을
-- 표현하려고 한다. 먼저 다음처럼 시도해 보자.

sf_experiment
  class HasTwoIncomplete (α : Type) where
    one : α
    two : α

--  Unfortunately, this specification isn't precise because it allows `one`
--  and `two` to refer to the same term. Fortunately, Lean's typeclasses
--  can carry proofs along with data, so we can write the following to
--  enforce that `one` and `two` are distinct.
-- 이 명세는 `one`과 `two`가 같은 항을 가리킬 수 있어 정확하지 않다. Lean의 타입 클래스에는
-- 데이터와 증명을 함께 담을 수 있으므로 다음처럼 `one`과 `two`가 서로 다르다는 조건을 명시할 수
-- 있다.

class HasTwo (α : Type) where
  one : α
  two : α
  one_neq_two : one ≠ two

--  Declaring instances works in much the same way as before, except that
--  now the `HasTwo.one_neq_two` field requires a proof:
-- 인스턴스는 앞서와 거의 같은 방법으로 선언한다. 이번에는 `HasTwo.one_neq_two` 필드에 증명이
-- 필요하다.

instance : HasTwo Nat where
  one := 1
  two := 2
  one_neq_two := by lia

--  In most languages that support typeclasses (or traits), it is not
--  possible to formally enforce laws such as `one_neq_two`. Thus it falls
--  to the author to check, informally, that any required invariants are
--  satisfied, which can lead to bugs.
-- 타입 클래스나 트레이트를 지원하는 언어 대부분에서는 `one_neq_two` 같은 법칙을 형식적으로 강제할
-- 수 없다. 필요한 불변식이 성립하는지 작성자가 직접 확인해야 하므로 실수가 버그로 이어질 수 있다.

--  ### Exercise (1 star): HasThree (Manually graded) ⭐
-- ### 연습문제(별 1개): HasThree (수동 채점) ⭐

--  Following the pattern of `DefaultValue` and `HasTwo`, define a class
--  `HasThree` that specifies a type with at least three distinct elements,
--  and give an instance of it for `Nat`.
-- `DefaultValue`와 `HasTwo`를 참고해 서로 다른 원소가 적어도 세 개 있는 타입을 나타내는 클래스
-- `HasThree`를 정의하고, `Nat`의 인스턴스를 하나 작성하라.

class HasThree (α : Type) where
  one : α
  two : α
  three : α
  one_neq_two : one ≠ two
  --  FILL IN HERE

instance : HasThree Nat where
  one := 1
  two := 2
  three := 3
  one_neq_two := sorry
  --  FILL IN HERE

--  (End of exercise)
-- (연습문제 끝)

namespace Algebra

--  This facility is very powerful, and is used extensively in Lean to
--  define mathematical structures that carry both operators and laws about
--  how those operators interact. As a simple example, let's use a
--  typeclass to define a *monoid*, a simple algebraic structure that
--  includes four things:
-- Lean에서는 이 기능을 활용해 연산과 그 연산들이 만족하는 법칙을 함께 담은 수학 구조를 정의한다.
-- 간단한 예로 다음 네 요소로 구성되는 대수 구조인 *모노이드*를 타입 클래스로 정의해 보자.
--  - an underlying set of data, represented by a type `α`,
-- - 데이터의 바탕 집합을 나타내는 타입 `α`
--  - an operator (which we'll write `⊗`, typed `\otimes`) that combines
--    two elements of type `α` into one,
-- - `α`의 두 원소를 하나로 결합하는 연산 `⊗`(입력은 `\otimes`)
--  - a particular element `id` of type `α`, which we call the "identity
--    element," and
-- - 항등원이라고 부르는 `α`의 원소 `id`
--  - some laws about the interaction of `⊗` and `id`, namely that:
-- - `⊗`와 `id`가 따르는 다음 법칙들
--    - `∀ x, id ⊗ x = x = x ⊗ id`, and
-- - `∀ x, id ⊗ x = x = x ⊗ id`가 성립하고,
--    - `∀ x y z, x ⊗ (y ⊗ z) = (x ⊗ y) ⊗ z` (i.e., that `⊗` is
--      associative)
-- - `∀ x y z, x ⊗ (y ⊗ z) = (x ⊗ y) ⊗ z`, 즉 `⊗`의 결합법칙
--
--  We can express these requirements in the form of a typeclass:
-- 이 조건들을 타입 클래스로 표현하면 다음과 같다.

-- first we define a notation typeclass for our operator ⊗
-- 먼저 연산 기호 ⊗를 제공하는 타입 클래스를 정의한다.
class OpSet (α : Type) where
  op : α → α → α

infixr:70 " ⊗ " => OpSet.op

class Monoid (α : Type) extends (OpSet α) where
  id : α
  left_id  (x : α)  : id ⊗ x = x
  right_id (x : α)  : x ⊗ id = x
  assoc (x y z : α) : x ⊗ (y ⊗ z) = (x ⊗ y) ⊗ z

--  The `extends` keyword indicates that the `Monoid` typeclass extends the
--  `OpSet` typeclass, which just defines a set with an operator and some
--  notation for it. The `Monoid` typeclass "inherits" the fields of
--  `OpSet`, similar to how a class would in an object-oriented language.
-- `extends`는 `Monoid` 타입 클래스가 `OpSet`을 확장한다는 뜻이다. `OpSet`은 연산이 하나 있는
-- 집합과 그 연산의 표기를 정의한다. `Monoid`는 객체 지향 언어의 클래스처럼 `OpSet`의 필드를
-- 상속한다.
--
--  As one might expect, the `+` operator over `Nat`s forms a monoid, where
--  `0` is the identity element. Note that we don't have to define `Nat`'s
--  `OpSet` instance separately; we can define a single instance that
--  implements both classes.
-- 예상할 수 있듯 `Nat`의 `+`는 `0`을 항등원으로 하는 모노이드를 이룬다. `Nat`의 `OpSet` 인스턴스를
-- 따로 정의할 필요도 없다. 인스턴스 하나로 두 클래스를 모두 구현할 수 있다.

instance : Monoid Nat where
  op := Nat.add
  id := 0
  left_id := by lia
  right_id := by lia
  assoc := by lia

--  ### Exercise (1 star): NatMonoidMul (Manually graded) ⭐
-- ### 연습문제(별 1개): NatMonoidMul (수동 채점) ⭐

--  However, multiplication on `Nat`s *also* forms a monoid. What is its
--  identity element?
-- `Nat`의 곱셈도 모노이드를 이룬다. 이때 항등원은 무엇일까?

instance : Monoid Nat where
  op := Nat.mul
  id := sorry
  left_id := sorry
  right_id := sorry
  assoc := sorry

--  ### Exercise (1 star): ListMonoidAppend (Manually graded) ⭐
-- ### 연습문제(별 1개): ListMonoidAppend (수동 채점) ⭐

--  There are also many monoids over other types. Most usefully in computer
--  science, lists of any type also form a monoid, with `List.append` as
--  the operator in question:
-- 다른 타입에서도 많은 모노이드를 찾을 수 있다. 컴퓨터 과학에서 특히 유용한 예가 리스트다. 원소
-- 타입에 관계없이 리스트는 `List.append`를 연산으로 하는 모노이드를 이룬다.

instance {α : Type} : Monoid (List α) where
  op := List.append
  id := sorry
  left_id := sorry
  right_id := sorry
  assoc := sorry

--  (End of exercise)
-- (연습문제 끝)

--  In addition to defining instances of `Monoid`, we can also prove some
--  properties about monoids in general, just based on the laws defined on
--  the typeclass. One simple theorem about monoids is that the identity
--  element of a monoid is unique. That is, if we have two monoids over the
--  same set with the same operator, their identity elements must also be
--  the same:
-- `Monoid` 인스턴스를 하나씩 만드는 것 외에 타입 클래스의 법칙만 사용해 모든 모노이드의 성질을
-- 증명할 수도 있다. 간단한 예로 모노이드의 항등원은 유일하다. 같은 집합에서 같은 연산을 쓰는 두
-- 모노이드는 항등원까지 같아야 한다.

theorem id_unique {α : Type} {m₁ m₂ : Monoid α} (h : m₁.op = m₂.op) :
  m₁.id = m₂.id := by
    obtain @⟨op₁, id₁, left_id₁, right_id₁, assoc₁⟩ := m₁
    obtain @⟨op₂, id₂, left_id₂, right_id₂, assoc₂⟩ := m₂
    have h' : id₁ = id₂ := by
      -- this introduces a use of m₁'s operator
-- 여기서 m₁의 연산을 도입한다.
      rw [← left_id₁ id₂]
      -- we use our hypothesis to rewrite m₁'s operator into m₂'s
-- 가정을 이용해 m₁의 연산을 m₂의 연산으로 바꾼다.
      rw [h]
      -- then, we can use m₂'s right id
-- 그러면 m₂의 오른쪽 항등원 법칙을 쓸 수 있다.
      rw [right_id₂]
    -- the goal `m₁.id = m₂.id` is equivalent with `id₁ = id₂`
    -- even though it displays `Monoid.id = Monoid.id`
-- 목표가 `Monoid.id = Monoid.id`로 표시되지만 실제 목표 `m₁.id = m₂.id`는 `id₁ = id₂`와 같다.
    exact h'

--  In the above proof, we can destructure the monoid instances `m₁` and
--  `m₂` with the `obtain` tactic we saw in the Logic chapter. When we do
--  so, we prepend the `@` symbol to our tuple so that we can "flatten" the
--  `Monoid` to reveal both its `OpSet` field `op` and its `Monoid` (only)
--  fields `id`, `left_id`, etc., together. When stepping through the above
--  proof, if the notation is confusing to you, remember that you can set
--  `set_option pp.all true` or `set_option pp.explicit true` to make Lean
--  show you more clearly what is going on. For example, the goal is
--  displayed as `Monoid.id = Monoid.id` since the instances `m₁` and `m₂`
--  are implicit arguments to `Monoid.id`. Setting `pp.explicit true`
--  displays the goal as `@Eq α (@Monoid.id α m₁) (@Monoid.id α m₂)`.
-- 위 증명에서는 Logic 장에서 본 `obtain`으로 모노이드 인스턴스 `m₁`과 `m₂`를 분해한다. 튜플 앞에
-- `@`를 붙이면 `Monoid` 구조가 펼쳐져 `OpSet`의 필드 `op`와 `Monoid` 고유의 필드 `id`, `left_id`
-- 등을 한꺼번에 볼 수 있다. 증명을 따라가다가 표기가 헷갈리면 `set_option pp.all true`나
-- `set_option pp.explicit true`를 켜 보자. 예를 들어 `m₁`과 `m₂`는 `Monoid.id`의 암시적 인자이므로
-- 목표가 `Monoid.id = Monoid.id`로 표시된다. `pp.explicit true`를 설정하면
-- `@Eq α (@Monoid.id α m₁) (@Monoid.id α m₂)`로 표시된다.
--
--  A *group* is a special kind of monoid with an *inverse* operation
--  `inv`, which has the property that `∀ x, inv x ⊗ x = id = x ⊗ inv x`.
--  We can extend the definition of a `Monoid` to capture this new feature:
-- *군*은 모노이드에 *역원* 연산 `inv`가 더해진 구조다. 이 연산은 `∀ x, inv x ⊗ x = id = x ⊗ inv x`를
-- 만족한다. 이 성질을 표현하도록 `Monoid` 정의를 확장해 보자.

class Group (α : Type) extends (Monoid α) where
  inv : α → α
  left_inv  (x : α) : inv x ⊗ x = id
  right_inv (x : α) : x ⊗ inv x = id

--  Now, the monoids we described earlier are not groups: there is no
--  inverse operation on the natural numbers such that
--  `∀ x, x + inv x = 0 = inv x + x`, for example. However, addition does
--  form a group over the integers:
-- 앞서 본 모노이드들은 군이 아니다. 예를 들어 자연수에는 `∀ x, x + inv x = 0 = inv x + x`를
-- 만족하는 역원 연산이 없다. 하지만 정수의 덧셈은 군을 이룬다.

--  ### Exercise (1 star): IntGroupAdd (Manually graded) ⭐
-- ### 연습문제(별 1개): IntGroupAdd (수동 채점) ⭐

instance : Group Int where
  op := Int.add
  id := sorry
  inv := sorry
  left_id := sorry
  right_id := sorry
  assoc := sorry
  left_inv := sorry
  right_inv := sorry

--  (End of exercise)
-- (연습문제 끝)

--  In mathematics, the study of groups is called *group theory*. Let's
--  prove a handful of its simplest results:
-- 수학에서 군을 연구하는 분야를 군론이라고 한다. 가장 간단한 결과 몇 가지를 증명해 보자.

--  ### Exercise (1 star): InverseUnique ⭐
-- ### 연습문제(별 1개): InverseUnique ⭐

--  Two groups defined with the same operation over the same set must have
--  the same inverse as well.
-- 같은 집합에서 같은 연산으로 정의한 두 군은 역원도 같아야 한다.

theorem inv_unique {α : Type} {g₁ g₂ : Group α} (h : g₁.op = g₂.op) :
  g₁.inv = g₂.inv := by
    sorry

--  ### Exercise (1 star): IdentityUnique ⭐
-- ### 연습문제(별 1개): IdentityUnique ⭐

--  If an element of a monoid satisfies just one of the identity laws
--  (here, we take the left), then it must be equal to the monoid's
--  identity element.
-- 모노이드의 원소가 항등원 법칙 중 하나만 만족해도(여기서는 왼쪽 법칙을 택한다) 그 원소는
-- 모노이드의 항등원과 같아야 한다.

theorem Monoid.id_unique_left {α : Type} [Monoid α] (x : α)
    (hₗ : ∀ y, x ⊗ y = y) : x = id := by
  sorry

--  ### Exercise (2 stars): InverseInverse ⭐⭐
-- ### 연습문제(별 2개): InverseInverse ⭐⭐

--  The inverse of the inverse of an element is itself; we prove this using
--  an intermediate lemma.
-- 역원의 역원은 원래 원소다. 중간에 보조 정리를 하나 써서 증명한다.

theorem inv_inv' {α : Type} {g : Group α} (x y z : α)
    (h₁ : g.inv x = y) (h₂ : g.inv y = z) : x = z := by
  sorry

theorem inv_inv {α : Type} {g : Group α} (x : α) :
  g.inv (g.inv x) = x := by
    sorry

--  (End of exercise)
-- (연습문제 끝)

end Algebra

--  ## Maps
-- ## 맵

--  *Maps* (or "dictionaries") are ubiquitous data structures both in
--  ordinary programming and in the theory of programming languages; we're
--  going to need them in many places in later volumes.
-- *맵*(또는 사전)은 일반적인 프로그래밍에서도, 프로그래밍 언어 이론에서도 널리 쓰이는 자료구조다.
-- 이후의 여러 권에서도 자주 쓰게 된다.
--
--  Maps are also where the ideas in this chapter come together in a
--  single, realistic example: overloaded notation, typeclass-supplied
--  defaults, and proof-carrying instances that guarantee a data structure
--  behaves the way we expect.
-- 맵은 이 장의 개념들이 한데 모이는 실용적인 예다. 여러 타입이 함께 쓰는 표기법, 타입 클래스가
-- 제공하는 기본값, 자료 구조의 동작을 보장하는 증명을 담은 인스턴스가 모두 등장한다.
--
--  We'll define two flavors of maps: *total maps*, which include a
--  "default" element to be returned when a key being looked up doesn't
--  exist, and *partial maps*, which instead return an option to indicate
--  success or failure. Partial maps are defined in terms of total maps,
--  using `none` as the default element.
-- 두 종류의 맵을 정의한다. *전체 맵*은 찾는 키가 없을 때 기본 원소를 반환한다. *부분 맵*은 조회의
-- 성공 여부를 옵션으로 나타낸다. 부분 맵은 `none`을 기본값으로 하는 전체 맵을 이용해 정의한다.

--  ### Total Maps
-- ### 전체 맵

--  The Lists chapter introduced a partial map abstraction, `PartialMap`,
--  with a `find` function for lookup, based on lists of key-value pairs.
--  Here, we offer a map abstraction using functions instead. The advantage
--  of this representation is that it offers a more *extensional* view of
--  maps, as we saw with functions in the Logic chapter: two maps that
--  respond to every query in the same way will be represented as exactly
--  the same function. This simplifies proofs that use maps — we'll see
--  exactly how once we start relating different updates to each other,
--  below. We encapsulate them inside a `structure` which we call
--  `TotalMap`. Intuitively, a total map just contains a function `inner`
--  from a key of type `α` to a value of type `β`.
-- Lists 장의 `PartialMap`은 키와 값 쌍의 리스트를 바탕으로 `find`로 값을 찾는 부분 맵이었다.
-- 여기서는 함수를 바탕으로 맵을 구현한다. Logic 장에서 함수를 다룰 때처럼 외연적으로 접근할 수
-- 있다는 장점이 있다. 모든 조회에 같은 값을 반환하는 두 맵은 정확히 같은 함수로 표현된다. 덕분에
-- 맵을 사용하는 증명이 간결해지는데, 아래에서 서로 다른 갱신을 비교할 때 그 이유를 볼 수 있다.
-- 구현은 `TotalMap`이라는 `structure`에 감춘다. 전체 맵 안에는 키 타입 `α`에서 값 타입 `β`로 가는
-- 함수 `inner` 하나가 들어 있다.

structure TotalMap (α : Type) (β : Type) where
  inner : α → β

--  An "empty" `TotalMap` is one that maps every `α` to the same (default)
--  `β`. We capture this idea using the `Inhabited` typeclass, which is the
--  standard library's version of the `DefaultValue` class we developed
--  above. The function `TotalMap.empty` yields an empty total map with the
--  given default element.
-- ‘빈’ `TotalMap`은 어떤 `α`를 조회해도 같은 기본값 `β`를 돌려준다. 이 기본값을 표현하는
-- `Inhabited`는 앞서 만든 `DefaultValue` 클래스에 해당하는 표준 라이브러리 타입 클래스다.
-- `TotalMap.empty`는 주어진 기본 원소를 사용하는 빈 전체 맵을 만든다.

namespace TotalMap

def empty {α β : Type} [Inhabited β] : TotalMap α β where
  inner := fun _ => default

--  Just as declaring `BEq`/`DefaultValue` instances above hooked `==` and
--  `DefaultValue.value` up to our types, we can declare an instance of the
--  standard library's `EmptyCollection` typeclass to associate `∅` with
--  this empty map.
-- 앞에서 `BEq`/`DefaultValue`의 인스턴스를 선언해 `==`와 `DefaultValue.value`를 각 타입에 연결한
-- 것처럼, 표준 라이브러리의 `EmptyCollection` 인스턴스를 선언해 `∅`를 이 빈 맵에 연결할 수 있다.

instance {α β : Type} [Inhabited β] : EmptyCollection (TotalMap α β) where
  emptyCollection := TotalMap.empty

theorem empty_def {α β : Type} [Inhabited β] :
    (∅ : TotalMap α β) = { inner := fun _ => default } := by rfl

--  Here, for example, is an empty map that takes `Nat` keys to `Nat`
--  values:
-- 예를 들어 다음은 `Nat` 키에서 `Nat` 값을 찾는 빈 맵이다.

def emptyNatMap : TotalMap Nat Nat := ∅

--  #### Getting Elements
-- #### 원소 조회

--  While `TotalMap`s happen to be implemented as functions under the hood,
--  we would prefer not to expose this fact in their public interface.
--  Accordingly, we define a specific function for querying a map, rather
--  than expecting clients to call a `TotalMap`'s `inner` function
--  directly. This function `get`, for getting the value associated with a
--  key, plays the role that `find` played for the Lists chapter's
--  list-based maps.
-- `TotalMap`을 내부적으로 함수로 구현했다는 사실은 공개 인터페이스에 드러내지 않는 편이 좋다.
-- 사용자가 `TotalMap`의 `inner`를 직접 호출하게 하는 대신 조회 전용 함수를 정의한다. 키에 대응하는
-- 값을 찾는 `get`은 Lists 장의 리스트 기반 맵에서 `find`가 했던 역할을 한다.

def get {α β : Type} (m : TotalMap α β) (a : α) := m.inner a

theorem get_def {α β : Type} {m : TotalMap α β} {a : α} :
  m.get a = m.inner a := by rfl

example : emptyNatMap.get 2 = 0 := by rfl

--  Function `get` is the public API counterpart to `inner`, which is an
--  implementation-specific detail of `TotalMap`. Because `get_def` "peeks"
--  through the abstraction, it should be used sparingly, and only inside
--  the `TotalMap` namespace.
-- `get`은 공개 API이고 `inner`는 `TotalMap`의 구현 세부 사항이다. `get_def`는 추상화 너머의 구현을
-- 들여다보므로 `TotalMap` 네임스페이스 안에서만 꼭 필요할 때 사용한다.
--
--  Here is an example that uses the API lemmas `empty_def` and `get_def`:
-- 다음은 API 보조 정리 `empty_def`와 `get_def`를 사용한 예다.

example {n : Nat} : emptyNatMap.get n = 0 := by
  rewrite [get_def, emptyNatMap, empty_def, Nat.default_eq_zero]
  rfl

--  In the above example, we use `rewrite` and `rfl` instead of the usual
--  `rw` to highlight something interesting. After the rewrites in this
--  proof, we end up with a goal that looks like
--  `{ inner := fun x => 0 }.inner n = 0`, which we can solve with `rfl`.
--  This is because the projection `.inner` on a structure of the form
--  `{ inner := x }` is definitionally equal to `x`.
-- 이 예제에서 평소의 `rw` 대신 `rewrite`와 `rfl`을 따로 쓴 이유는 치환 직후의 목표를 보여 주기
-- 위해서다. 목표는 `{ inner := fun x => 0 }.inner n = 0`과 같은 꼴이 되어 `rfl`로 풀린다.
-- `{ inner := x }` 꼴의 구조체에서 `.inner`를 꺼내면 정의적으로 `x`와 같기 때문이다.
--
--  To make element-getting more convenient, let's define notation so we
--  can write `emptyNatMap[2]` rather than `emptyNatMap.get 2`. We could
--  notate `get` directly — we'll do exactly that for `update` below — but
--  here we'll instead make "getting an element" its own typeclass,
--  `MyGetElem`, and notate it. Doing so means `m[a]` resolves to
--  `MyGetElem.getElem m a` for any type with a `MyGetElem` instance, not
--  just `TotalMap`.
-- 원소를 편하게 조회하려고 `emptyNatMap.get 2`를 `emptyNatMap[2]`로 쓰는 표기를 정의하자. 아래의
-- `update`처럼 `get`에 직접 표기를 붙일 수도 있지만, 여기서는 ‘원소 조회’ 자체를 `MyGetElem`이라는
-- 타입 클래스로 만들고 여기에 표기를 붙인다. 그러면 `TotalMap`뿐 아니라 `MyGetElem` 인스턴스가
-- 있는 모든 타입에서 `m[a]`를 `MyGetElem.getElem m a`로 해석한다.
--
--  Using typeclasses to define notation is typical in Lean when the same
--  notation is useful for many different types. We have seen the approach
--  already with `==`: writing `x == y` is notation for `BEq.beq`, resolved
--  by instance search for whatever type `x` and `y` have. We also just saw
--  overloaded notation for `EmptyCollection` above, where `∅` is notation
--  for `EmptyCollection.emptyCollection`. Our typeclass `MyGetElem` is a
--  simpler version of the standard library's `GetElem` typeclass, which
--  has many instances such as `Array`, `List`, and `Vector`. We develop it
--  to illustrate the notation-as-typeclass approach.
-- 여러 타입에서 같은 표기가 유용할 때 Lean에서는 흔히 타입 클래스로 표기를 정의한다. 앞서 본 `==`가
-- 그 예다. `x == y`는 `BEq.beq`의 표기로, Lean이 `x`와 `y`의 타입에 맞는 인스턴스를 찾는다. 방금
-- 본 `EmptyCollection`의 `∅`도 `EmptyCollection.emptyCollection`의 표기다. 여기서 만들 `MyGetElem`은
-- `Array`, `List`, `Vector` 등 많은 인스턴스를 가진 표준 `GetElem`의 간소화된 버전이다. 직접
-- 만들어 보면서 타입 클래스로 표기를 정의하는 방식을 익히자.

end TotalMap

--  The `MyGetElem` typeclass takes three type parameters: the collection
--  implementation, its keys, and its values.
-- `MyGetElem`은 컬렉션 구현 타입, 키 타입, 값 타입의 세 매개변수를 받는다.

class MyGetElem (coll : Type) (idx : Type) (elem : outParam Type) where
  getElem (xs : coll) (i : idx) : elem

--  (Don't worry about the `outParam` qualifier; it is a hint to Lean that
--  helps typeclass inference.)
-- `outParam` 한정자는 타입 클래스 추론을 돕는 힌트다. 지금은 자세히 알 필요가 없다.
--
--  The appropriate instance of `MyGetElem` for our `TotalMap` is:
-- 우리 `TotalMap`에 맞는 `MyGetElem` 인스턴스는 다음과 같다.

instance {α β : Type} : MyGetElem (TotalMap α β) α β where
  getElem m a := m.get a

--  Now we can associate the bracket syntax with `MyGetElem.getElem`. We'll
--  do so with the more general `notation`/`macro_rules` forms, rather than
--  the `infixl`/`infixr`/`scoped macro` forms we've used for custom
--  notation so far.
-- 이제 대괄호 구문을 `MyGetElem.getElem`에 연결하자. 지금까지 사용자 표기를 정의할 때 쓴 `infixl`/`infixr`/`scoped macro`
-- 대신 더 일반적인 `notation`/`macro_rules` 형식을 쓴다.

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: `MyGetElem` brackets)
--  We've defined custom notation before — `::` and `[...]` for lists
--  (chapter Lists, including an `app_unexpander` for printing
--  `[...]`-notation lists back out), or `+`/`*`/`==` for arithmetic — but
--  always with `infixl`/`infixr` or `scoped macro`; this is the first time
--  we reach for the more general `notation`/`macro_rules` forms for
--  getting the `m[a]` syntax to work. Chapters 5 and 6 of [Metaprogramming
--  in Lean
--  4](https://leanprover-community.github.io/lean4-metaprogramming-book/)
--  contain more detail on this mechanism.
-- 다음 세부 사항은 건너뛰어도 좋다. `MyGetElem`의 대괄호를 구현하는 부분이다. Lists 장에서는
-- 리스트에 `::`와 `[...]`를 정의하고, `app_unexpander`로 다시 `[...]` 표기로 출력했다. 산술식의
-- `+`/`*`/`==`도 직접 정의한 표기다. 그때는 모두 `infixl`/`infixr` 또는 `scoped macro`를 썼고,
-- 여기서는 `m[a]`를 위해 처음으로 더 일반적인 `notation`/`macro_rules`를 쓴다. 자세한 원리는
-- [Metaprogramming in Lean 4](https://leanprover-community.github.io/lean4-metaprogramming-book/)
-- 5장과 6장에서 다룬다.

namespace MyGetElem

scoped macro_rules | `($xs[$i]) => ``(getElem $xs $i)

@[app_unexpander getElem]
def unexpandGetElem : Lean.PrettyPrinter.Unexpander
  | `($_ $xs $i) => `($xs[$i])
  | _ => throw ()
end MyGetElem

open scoped MyGetElem

--  Since the standard library already declares the `x[i]` syntax for
--  `GetElem`, we only need to define the `macro_rules`, not the `notation`
--  as we have done previously. It's scoped since we don't want to override
--  the default `GetElem` everywhere, but only when `open scoped MyGetElem`
--  is in force.
--  END DETAILS
-- 표준 라이브러리가 `GetElem`을 위해 이미 `x[i]` 구문을 선언했으므로 앞에서처럼 `notation`을
-- 정의할 필요 없이 `macro_rules`만 정의한다. `open scoped MyGetElem`이 적용되는 곳에서만 기본
-- `GetElem`의 해석을 바꾸도록 범위를 제한했다. 세부 설명 끝.

--  Since we provided a `MyGetElem` instance for `TotalMap`, we can now use
--  the notation `m[a]` to access elements of a map `m`.
-- `TotalMap`에 `MyGetElem` 인스턴스를 제공했으므로 이제 `m[a]`로 맵 `m`의 원소를 조회할 수 있다.

namespace TotalMap

theorem getElem_def {α β : Type} (m : TotalMap α β) (a : α) :
  m[a] = m.get a := by rfl

example : emptyNatMap[1] = default := by rfl

example {n : Nat} : emptyNatMap[n] = 0 := by
  rw [getElem_def, get_def, emptyNatMap]
  rw [empty_def, Nat.default_eq_zero]

--  We want the public API of `TotalMap` to use the `m[a]` notation instead
--  of `m.get a`, so we provide the reverse direction of `getElem_def` as a
--  `simp` lemma; the `m[a]` notation is the `TotalMap` API's `simp` normal
--  form.
-- `TotalMap`의 공개 API에서는 `m.get a`보다 `m[a]`를 쓰고 싶으므로 `getElem_def`의 역방향을 `simp`
-- 보조 정리로 제공한다. `m[a]`가 `TotalMap` API의 `simp` 정규형이다.

@[simp]
theorem get_eq_getElem {α β : Type} (m : TotalMap α β) (a : α) :
  m.get a = m[a] := by rfl

example {n : Nat} : emptyNatMap.get n = emptyNatMap[n] := by
  simp

--  This design minimizes the need to use `getElem_def` outside concrete
--  examples (which are typically solvable with `rfl` anyway).
-- 이 설계 덕분에 대부분 `rfl`로 풀리는 구체적인 예제 이외에는 `getElem_def`를 직접 쓸 일이 거의
-- 없다.

--  #### Updating Elements
-- #### 원소 갱신

--  Now we turn to the `update` function, which takes a map `m`, a key `a`,
--  and a value `b`, and returns a new map that takes `a` to `b` and takes
--  every other key to whatever `m` does. We do this by wrapping a new map
--  function around the old one.
-- `update`는 맵 `m`, 키 `a`, 값 `b`를 받아 새 맵을 반환한다. 새 맵은 `a`에서 `b`를 반환하고, 다른
-- 모든 키에서는 `m`과 같은 값을 반환한다. 기존 맵 함수를 새 함수로 감싸서 구현한다.

def update {α β : Type} (m : TotalMap α β) [BEq α] (a : α) (b : β) :
  TotalMap α β where
    inner := fun a' => bif a == a' then b else m[a']

--  For example, we can build a map taking `String` to `Bool`, where
--  `"foo"` and `"bar"` are mapped to `true` and every other key is mapped
--  to `false`, like this:
-- 예를 들어 `String`에서 `Bool`로 가는 맵 중 `"foo"`와 `"bar"`에서만 `true`이고 나머지 키에서는
-- 모두 `false`인 맵을 다음과 같이 만들 수 있다.

def exampleMap :=
  (∅ : TotalMap String Bool)
    |>.update "foo" true
    |>.update "bar" true

--  Here `|>` is Lean's **pipe** notation: `x |>.f y` means `x.f y`,
--  letting us chain a sequence of function or method calls left to right
--  without nested parentheses.
-- 여기서 `|>`는 Lean의 **파이프** 표기다. `x |>.f y`는 `x.f y`라는 뜻이며, 괄호를 중첩하지 않고
-- 함수나 메서드를 왼쪽부터 차례로 호출할 수 있다.

--  We also introduce a notation for updating maps — this time, rather than
--  going through a typeclass and its own `notation`/`macro_rules`
--  machinery as we did for `MyGetElem`, we write a `notation` that
--  references `TotalMap.update` directly. Unlike indexing, `update`
--  doesn't need to work generically across container types (there's no
--  standard-library operation like `GetElem` that we're mirroring here),
--  so the simpler, direct route suffices.
-- 맵을 갱신하는 표기도 도입하자. `MyGetElem`에서는 타입 클래스와 그에 대응하는 `notation`/`macro_rules`를
-- 거쳤지만 이번에는 `TotalMap.update`를 직접 가리키는 `notation`을 정의한다. 인덱싱과 달리
-- `update`는 여러 컨테이너 타입에서 공통으로 동작할 필요가 없다. 여기서 본뜰 `GetElem` 같은 표준
-- 라이브러리 연산도 없으므로 직접 연결하는 것으로 충분하다.

notation a:55 " →ₜ " b:55 " ; " m:55 => TotalMap.update m a b

theorem update_apply {α β : Type} [BEq α] (m : TotalMap α β)
  (a a' : α) (b : β) : (a →ₜ b ; m)[a'] =
  bif a == a' then b else m[a'] := by rfl

--  We can omit the map from the notation when we want it to be empty:
-- 빈 맵에서 시작할 때는 표기에서 맵을 생략할 수 있다.

notation a:55 " →ₜ " b:55 => TotalMap.update ∅ a b

--  The `exampleMap` above can now be defined as follows:
-- 앞의 `exampleMap`은 이제 다음처럼 정의할 수 있다.

def exampleMap' : TotalMap String Bool := "bar" →ₜ true ; "foo" →ₜ true ; ∅
def exampleMap'' : TotalMap String Bool := "bar" →ₜ true ; "foo" →ₜ true

example : exampleMap = exampleMap' := by rfl
example : exampleMap' = exampleMap'' := by rfl

example : exampleMap'["bar"] = true := by rfl
example : exampleMap'["foo"] = true := by rfl
example : exampleMap'["quux"] = false := by rfl

--  Let's also see a couple of examples of working with updated maps using
--  rewrites:
-- 치환을 이용해 갱신한 맵을 다루는 예도 두 가지 살펴보자.

example : exampleMap'["bar"] = true := by
  rw [exampleMap', update_apply, BEq.rfl, Bool.cond_true]

example : exampleMap'["foo"] = true := by
  have h : ("bar" == "foo") = false := by simp
  rw [exampleMap', update_apply, h, Bool.cond_false]
  rw [update_apply, BEq.rfl, Bool.cond_true]

example : exampleMap'["quux"] = false := by
  have h₁ : ("bar" == "quux") = false := by simp
  have h₂ : ("foo" == "quux") = false := by rfl
  rw [exampleMap', update_apply, h₁, Bool.cond_false]
  rw [update_apply, h₂, Bool.cond_false]
  rw [empty_def, getElem_def, get_def, Bool.default_bool]

--  Each `have ... = false by simp`/`by rfl` above goes through because
--  `String`'s `BEq` instance is ultimately derived from its `DecidableEq`
--  instance — "Deciding Propositions" below explains this mechanism in
--  full (worked out there for `Nat`, but the connection is general).
-- `String`의 `BEq` 인스턴스는 궁극적으로 `DecidableEq` 인스턴스에서 나온다. 이 장의 ‘명제의
-- 판정’에서 `Nat`을 예로 그 과정을 자세히 설명한다. 두 인스턴스의 관계는 다른 타입에서도 같다.

--  ### Reasoning About Total Maps
-- ### 전체 맵의 성질 증명하기

--  When we use maps in later volumes, we'll need several fundamental
--  properties about how they behave. Several of these properties depend on
--  `BEq`, which our maps use to compare keys of type `α`.
-- 다음 권들에서 맵을 사용하려면 그 동작에 관한 몇 가지 기본 성질이 필요하다. 그중 일부는 맵이 `α`
-- 타입의 키를 비교하는 데 사용하는 `BEq`에 의존한다.

sf_recall
  class ReflBEq (α : Type) [BEq α] : Prop where
      rfl {a : α} : (a == a) = true

sf_recall
  class LawfulBEq (α : Type) [BEq α] : Prop extends ReflBEq α where
      eq_of_beq : {a b : α} → (a == b) = true → a = b

--  These classes refine `BEq`, specifying that `==` is reflexive and
--  coincides with propositional equality `=`. Neither property is
--  automatic: `BEq`'s only obligation is to return *some* `Bool`, with no
--  proof attached, so an arbitrary `BEq` instance could compute anything
--  at all, whether or not it agrees with `=`. We'll need both facts below:
--  reflexivity to show that looking up the key you just updated returns
--  the new value, and agreement with `=` to show that updating one key
--  leaves lookups at every *other* key unchanged. We'll return to this
--  distinction between `BEq` and provable equality in "Deciding
--  Propositions" below.
-- 이 클래스들은 `BEq`에 조건을 더한다. `==`가 반사적이고 명제적 동등성 `=`와 일치해야 한다. `BEq`는
-- 증명 없이 `Bool` 하나만 반환하면 되므로 아무 `BEq` 인스턴스에서나 이 조건들이 성립하지는 않는다.
-- 실제로 `=`와 관계없이 어떤 계산을 해도 된다. 방금 갱신한 키를 조회하면 새 값이 나온다는 증명에는
-- 반사성이 필요하다. 한 키를 갱신해도 다른 키의 조회 결과는 바뀌지 않는다는 증명에는 `=`와
-- 일치한다는 사실이 필요하다. `BEq`와 증명 가능한 동등성의 차이는 아래의 ‘명제의 판정’에서 다시
-- 다룬다.
--
--  Even if you don't work the following exercises, make sure you
--  thoroughly understand the statements of the lemmas! Some of the proofs
--  require the extensionality tactic `ext`, discussed in the Logic
--  chapter.
-- 다음 연습문제를 풀지 않더라도 각 보조 정리가 무엇을 말하는지는 꼭 이해하자. 일부 증명에는 Logic
-- 장에서 다룬 외연성 전술 `ext`가 필요하다.
--
--  Here is our first property, that the empty map returns its default
--  element for all keys:
-- 첫 번째 성질은 빈 맵에서 어느 키를 조회해도 기본 원소를 얻는다는 것이다.

@[simp]
theorem getElem_empty {α β : Type} [BEq α] [Inhabited β] (a : α) :
  (∅ : TotalMap α β)[a] = default := by
    rw [empty_def, getElem_def, get_def]

--  Next, if we update a map `m` at a key `a` with a new value `b` and then
--  look up `a` in the map resulting from the `update`, we get back `b`:
-- 맵 `m`에서 키 `a`에 새 값 `b`를 저장하고 그 `update` 결과에서 `a`를 조회하면 `b`가 나온다.

@[simp]
theorem update_eq {α β : Type} [BEq α] [ReflBEq α] (m : TotalMap α β)
  (a : α) (b : β) : (a →ₜ b ; m)[a] = b := by
    rw [update_apply, BEq.rfl, Bool.cond_true]

--  On the other hand, if we update a map `m` at a key `a₁` and then look
--  up a *different* key `a₂` in the resulting map, we get the same result
--  that `m` would have given:
-- 반대로 맵 `m`의 키 `a₁`을 갱신한 뒤 *다른* 키 `a₂`를 조회하면 원래의 `m`에서와 같은 값이 나온다.

--  ### Exercise (2 stars): update_neq ⭐⭐
-- ### 연습문제(별 2개): update_neq ⭐⭐

@[simp]
theorem update_neq {α β : Type} [BEq α] [LawfulBEq α]
  {m : TotalMap α β} {a₁ a₂ : α} (h : a₁ ≠ a₂) (b : β) :
  (a₁ →ₜ b ; m)[a₂] = m[a₂] := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  The two remaining facts are equalities *between maps*, so we first need
--  to say when two maps are equal. Since a total map is implemented as a
--  function, this is effectively the functional extensionality principle
--  (`funext`) from the Logic chapter: two maps are equal when they agree
--  at every key. Recording it once, for maps, and tagging it `@[ext]` lets
--  the `ext` tactic reduce a goal `m₁ = m₂` to the pointwise one in the
--  proofs below.
-- 남은 두 성질은 *맵끼리* 같다는 명제이므로 먼저 두 맵이 언제 같은지 정해야 한다. 전체 맵은 함수로
-- 구현하므로 Logic 장에서 본 함수 외연성 원리(`funext`)를 쓸 수 있다. 모든 키에서 같은 값을
-- 반환하면 두 맵은 같다. 이 원리를 맵에 대한 정리로 한 번 등록하고 `@[ext]`를 붙여 두면 다음
-- 증명에서 `ext`가 목표 `m₁ = m₂`를 키별 동등성으로 바꾼다.
--
--  The fact that `TotalMap` is a structure complicates things slightly. We
--  need to use injectivity of its constructor `mk`, which Lean
--  automatically provides for us as `mk.injEq`. It lets us prove `m₁ = m₂`
--  from `m₁.inner = m₂.inner` or vice versa.
-- `TotalMap`이 구조체라서 단계가 하나 더 필요하다. Lean이 생성자 `mk`에 대해 자동으로 제공하는
-- 단사성 정리 `mk.injEq`를 쓰면 `m₁.inner = m₂.inner`에서 `m₁ = m₂`를 보이거나 역으로 추론할 수
-- 있다.

@[ext]
theorem ext {α β : Type} {m₁ m₂ : TotalMap α β}
  (h : ∀ a : α, m₁[a] = m₂[a]) : m₁ = m₂ := by
    rw [TotalMap.mk.injEq]
    ext a; specialize h a
    rw [getElem_def, get_def, getElem_def, get_def] at h
    exact h

--  This proof amounts to peeling off the `TotalMap` wrapper via
--  `mk.injEq`, making the goal an equality between the underlying `.inner`
--  functions. Then the inner `ext` call finishes it by invoking `funext` —
--  the standard library's extensionality principle for *every* function
--  type, already proved once and for all, with nothing `TotalMap`-specific
--  left to establish. This is the proof-simplifying payoff of representing
--  maps as functions.
-- 증명에서는 `mk.injEq`로 바깥의 `TotalMap` 구조체를 벗겨 내고 내부의 `.inner` 함수들이 같다는
-- 목표를 얻는다. 그다음 안쪽의 `ext`가 모든 함수 타입에 성립하는 표준 라이브러리의 외연성 원리
-- `funext`를 적용해 끝낸다. `TotalMap`에 대해서만 별도로 증명할 부분이 남지 않는 것이 맵을 함수로
-- 표현하는 이점이다.

--  To demonstrate this extensionality principle, let's look at an example:
-- 이 외연성 원리를 예제에 적용해 보자.

example : "bar" →ₜ true ; "foo" →ₜ true = "foo" →ₜ true ; "bar" →ₜ true := by
  ext a
  by_cases h : "bar" = a
  · subst h
    have h' : "foo" ≠ "bar" := by simp
    rw [update_eq, update_neq h', update_eq]
  · simp only [update_apply]
    rw [beq_false_of_ne h]
    simp

--  Given keys `a₁` and `a₂`, the tactic `by_cases` `h : a₁ = a₂` splits
--  the proof into the case where they are equal — where `subst h` then
--  replaces one by the other — and the case where they are not, which is
--  what `update_neq` wants. Use it to prove the following theorem, which
--  states that if we update a map to assign key `a` the same value as it
--  already has in `m`, then the result is equal to `m`:
-- 두 키 `a₁`, `a₂`에 대해 `by_cases` `h : a₁ = a₂`는 키가 같은 경우와 다른 경우로 증명을 나눈다.
-- 같다면 `subst h`로 하나를 다른 하나로 바꾸고, 다르다면 `update_neq`의 가정을 얻는다. 이를 이용해
-- 맵 `m`의 키 `a`에 이미 저장된 값을 다시 넣으면 결과가 `m`과 같음을 증명하라.

--  ### Exercise (2 stars): update_same ⭐⭐
-- ### 연습문제(별 2개): update_same ⭐⭐

@[simp]
theorem update_same {α β : Type} [BEq α] [LawfulBEq α] (m : TotalMap α β)
  (a : α) : (a →ₜ m[a] ; m) = m := by
    sorry

--  (End of exercise)
-- (연습문제 끝)

--  Similarly, if we update a map `m` at a key `a` with a value `b₁` and
--  then update again with the same key `a` and another value `b₂`, the
--  resulting map behaves the same (gives the same result when applied to
--  any key) as the simpler map obtained by performing just the second
--  `update` on `m`:
-- 마찬가지로 맵 `m`의 키 `a`를 `b₁`으로 갱신하고 같은 키 `a`를 다시 `b₂`로 갱신하면, `m`에 두 번째
-- `update`만 적용한 맵과 동작이 같다. 즉 어떤 키를 조회해도 결과가 같다.

--  ### Exercise (2 stars): update_shadow (Optional) ⭐⭐
-- ### 연습문제(별 2개): update_shadow (선택) ⭐⭐

@[simp]
theorem update_shadow {α β : Type} [BEq α] [LawfulBEq α] (m : TotalMap α β)
  (a : α) (b₁ b₂ : β) : (a →ₜ b₂ ; a →ₜ b₁ ; m) = (a →ₜ b₂ ; m) := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  Now prove one final property of the `update` function: if we update a
--  map `m` at two distinct keys, it doesn't matter in which order we do
--  the updates.
-- 마지막으로 맵 `m`의 서로 다른 두 키를 갱신할 때는 순서가 상관없다는 `update`의 성질을 증명하라.

--  ### Exercise (3 stars): update_permute ⭐⭐⭐
-- ### 연습문제(별 3개): update_permute ⭐⭐⭐

theorem update_permute {α β : Type} [BEq α] [LawfulBEq α]
  {m : TotalMap α β} {a₁ a₂ : α} {b₁ b₂ : β} (h : a₁ ≠ a₂) :
  (a₁ →ₜ b₁ ; a₂ →ₜ b₂ ; m) = (a₂ →ₜ b₂ ; a₁ →ₜ b₁ ; m) := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

end TotalMap

--  ### Notation for Concrete Maps
-- ### 구체적인 맵의 표기법

--  Wouldn't it be nice if we could use a more natural notation for
--  concrete maps like `{ "bar" ↦ true, "foo" ↦ true }`? To accomplish
--  this, we define a simple structure that consists of a key and a value,
--  along with `↦` notation for it.
-- 구체적인 맵을 `{ "bar" ↦ true, "foo" ↦ true }`처럼 자연스럽게 적어 보자. 이를 위해 키와 값으로
-- 이루어진 간단한 구조체를 정의하고 그 구조체의 표기로 `↦`를 쓴다.

@[ext]
structure KVPair (K : Type) (V : Type) where
  key : K
  value : V

namespace KVPair
scoped notation k " ↦ " v => KVPair.mk k v
end KVPair

open scoped KVPair

--  Next, we declare `Insert` and `Singleton` instances — the
--  standard-library typeclasses behind the `{x, y, ...}` and `{x}`
--  collection-literal notation that `List`, `Finset`, and other stdlib
--  containers already support — so that `TotalMap` can use it too.
-- 이어서 `Insert`와 `Singleton` 인스턴스를 선언한다. 이 표준 라이브러리 타입 클래스들은 `List`,
-- `Finset` 등에서 쓰는 컬렉션 리터럴 `{x, y, ...}`와 `{x}`를 제공한다. 이제 `TotalMap`에도 같은
-- 표기를 쓸 수 있다.

namespace TotalMap

instance {α β : Type} [BEq α] : Insert (KVPair α β) (TotalMap α β) where
  insert kv m := kv.key →ₜ kv.value ; m

instance {α β : Type} [BEq α] [Inhabited β] : Singleton (KVPair α β) (TotalMap α β) where
  singleton kv := insert kv ∅

instance {α β : Type} [BEq α] [Inhabited β] : LawfulSingleton (KVPair α β) (TotalMap α β) where
  insert_empty_eq _ := by rfl

end TotalMap

--  Here are a couple of examples using the new notation:
-- 새 표기법을 사용하는 예를 몇 가지 보자.

example : ({ "bar" ↦ true, "foo" ↦ true }) = "bar" →ₜ true ; "foo" →ₜ true := by rfl

example : ({ "foo" ↦ true } : TotalMap String Bool)["foo"] = true := by rfl

example : ({ 1 ↦ 2, 1 ↦ 3 } : TotalMap Nat Nat)[1] = 2 := by rfl

--  The reason we need to explicitly specify the type of the map is that
--  Lean doesn't know what type of collection `{ "foo" ↦ true }` is without
--  type hints, as we can see with `#check`:
-- 맵의 타입을 직접 지정해야 하는 이유는 타입 힌트 없이는 `{ "foo" ↦ true }`가 어떤 컬렉션인지
-- Lean이 알 수 없기 때문이다. `#check`로 확인해 보자.

#check { "foo" ↦ true }

--  Output:
--    {"foo" ↦ true} : ?m.4

--  The type shows a `?m.4`, which indicates that Lean can't infer the
--  type. A type which can't be inferred doesn't have any type classes like
--  `MyGetElem`, so typeclass resolution gets stuck in the following
--  example:
-- 타입에 나타난 `?m.4`는 Lean이 타입을 추론하지 못했다는 뜻이다. 타입이 정해져야 `MyGetElem` 같은
-- 타입 클래스 인스턴스도 찾을 수 있으므로 다음 예제에서는 인스턴스 탐색이 막힌다.

sf_expect_failure_in
  example : ({ "foo" ↦ true })["foo"] = true := by rfl

--  ### Partial Maps
-- ### 부분 맵

--  Lastly, we define *partial maps* on top of total maps. A partial map
--  with elements of type `β` is simply a total map with elements of type
--  `Option β`, whose default element is `none`.
-- 마지막으로 전체 맵을 바탕으로 *부분 맵*을 정의한다. 값 타입이 `β`인 부분 맵은 값 타입이
-- `Option β`이고 기본값이 `none`인 전체 맵이다.

structure PartialMap (α : Type) (β : Type) where
  inner : TotalMap α (Option β)

instance {α β : Type} : EmptyCollection (PartialMap α β) where
  emptyCollection := { inner := ∅ }

--  Note that the definition of `EmptyCollection` doesn't need `β` to have
--  an `Inhabited` instance like `TotalMap` did. This is because `Option β`
--  has its own `Inhabited` instance: `none` is a value of every `Option`
--  type.
-- 여기서 `EmptyCollection`의 정의에는 `TotalMap` 때와 달리 `β`의 `Inhabited` 인스턴스가 필요 없다.
-- 어떤 `Option` 타입이든 `none`이 있으므로 `Option β` 자체에 `Inhabited` 인스턴스가 있기 때문이다.
--
--  Now let's define a `PartialMap`'s operations. We will do so using those
--  of `TotalMap` via `PartialMap.toTotal`.
-- 이제 `PartialMap.toTotal`을 통해 `TotalMap`의 연산을 사용해 `PartialMap`의 연산을 정의하자.

namespace PartialMap

def toTotal {α β : Type} (m : PartialMap α β) : TotalMap α (Option β) := m.inner

theorem toTotal_def {α β : Type} (m : PartialMap α β) : m.toTotal = m.inner := by rfl

--  Note that `toTotal_def` exposes implementation-specific details of
--  `PartialMap`. So we should aovid using this outside the `PartialMap`
--  namespace. Now we can define the `getElem` operation.
-- `toTotal_def`는 `PartialMap`의 구현 세부 사항을 노출하므로 `PartialMap` 네임스페이스 밖에서는
-- 사용을 피하자. 이제 `getElem`을 정의할 수 있다.

instance {α β : Type} : MyGetElem (PartialMap α β) α (Option β) where
  getElem m a := m.toTotal[a]

theorem getElem_def {α β : Type} (m : PartialMap α β) (a : α) : m[a] = m.toTotal[a] := by rfl

--  Here are some examples.
-- 예를 몇 가지 보자.

def emptyNatMap : PartialMap Nat Nat where
  inner := ∅

example : emptyNatMap[1] = default := by rfl

example {n : Nat} : emptyNatMap[n] = none := by
  rw [getElem_def, toTotal_def, emptyNatMap]
  dsimp only
  rw [TotalMap.getElem_def, TotalMap.get_def]
  rw [TotalMap.empty_def, Option.default_eq_none]

--  We again want the public API to use the `m[a]` notation (instead of
--  `m.toTotal[a]`), so we provide the reverse direction of `getElem_def`
--  as a `simp` lemma to specify that the `simp` normal form is `m[a]`.
-- 공개 API에서 `m.toTotal[a]` 대신 `m[a]`를 쓰도록 여기서도 `getElem_def`의 역방향을 `simp` 보조
-- 정리로 제공한다. 따라서 `simp` 정규형은 `m[a]`다.

@[simp]
theorem toTotal_eq_getElem {α β : Type} (m : PartialMap α β) (a : α) :
    m.toTotal[a] = m[a] := by rfl

--  Now let's turn to the `update` operation. Updating a partial map at a
--  key means storing a `some` value there. So we create a new partial map
--  from `a →ₜ some b ; m.toTotal` by wrapping it in angle brackets, i.e.,
--  using the anonymous constructor syntax. This is equivalent to writing
--  `{ inner := a →ₜ some b ; m.toTotal }`. We also introduce a similar
--  notation for it as for total maps.
-- 다음은 `update`다. 부분 맵에서 키에 값을 저장하려면 `some`으로 감싸야 한다.
-- `a →ₜ some b ; m.toTotal`을 꺾쇠괄호로 감싸는 익명 생성자 구문으로 새 부분 맵을 만든다. 이는
-- `{ inner := a →ₜ some b ; m.toTotal }`과 같다. 전체 맵과 유사한 표기도 도입한다.

def update {α β : Type} [BEq α] (m : PartialMap α β) (a : α) (b : β) : PartialMap α β :=
  ⟨a →ₜ some b ; m.toTotal⟩

notation a:55 " →ₚ " b:55 " ; " m:55 => PartialMap.update m a b

notation a:55 " →ₚ " b:55 => PartialMap.update ∅ a b

def examplePmap : PartialMap String Bool := "Church" →ₚ true ; "Turing" →ₚ false

--  Now we can provide some fundamental properties about `toTotal`:
-- 이제 `toTotal`의 기본 성질 몇 가지를 정리할 수 있다.

@[simp]
theorem toTotal_empty {α β : Type} : (∅ : PartialMap α β).toTotal =
  (∅ : TotalMap α (Option β)) := by rfl

@[simp]
theorem toTotal_update {α β : Type} [BEq α] (m : PartialMap α β)
  (a : α) (b : β) : (a →ₚ b ; m).toTotal = a →ₜ some b ; m.toTotal := by rfl

--  As an example, here's how we can use these on some concrete maps:
-- 구체적인 맵에 이 성질들을 적용한 예다.

example : (2 →ₚ 3)[2] = some 3 := by
  rw [getElem_def, toTotal_update, toTotal_empty, TotalMap.update_eq]

--  This also holds by definition (`rfl`), since all the rewrites in the
--  above proof do the computation step-by-step.
-- 위 증명에서 한 줄씩 치환한 과정은 곧 계산 과정이므로 정의에 따라 `rfl`로도 성립한다.

example : (2 →ₚ 3)[2] = some 3 := by rfl

--  Next, we lift all of the basic lemmas about total maps to partial maps.
--  To do this, we should first prove an extensionality lemma about partial
--  maps. To prove extensionality, we employ injectivity of `PartialMap`'s
-- 이제 전체 맵의 기본 보조 정리를 모두 부분 맵으로 옮기자. 먼저 부분 맵의 외연성 보조 정리를
-- 증명해야 한다. 여기에는 `PartialMap` 생성자의 단사성을 이용한다.
--  constructor `mk` using `mk.injEq`.

theorem toTotal_eq_iff {α β : Type} (m₁ m₂ : PartialMap α β) :
  m₁.toTotal = m₂.toTotal ↔ m₁ = m₂ := by
    rw [mk.injEq]
    rfl

@[ext]
theorem ext {α β : Type} {m₁ m₂ : PartialMap α β}
  (h : ∀ a : α, m₁[a] = m₂[a]) : m₁ = m₂ := by
    rw [← toTotal_eq_iff]
    exact TotalMap.ext h

--  Now, let's lift the `TotalMap` lemmas:
-- 이제 `TotalMap`의 보조 정리를 옮겨 보자.

@[simp]
theorem getElem_empty {α β : Type} [BEq α] (a : α) :
  (∅ : PartialMap α β)[a] = none := by
    rw [getElem_def, toTotal_empty, TotalMap.getElem_empty, Option.default_eq_none]

@[simp]
theorem update_eq {α β : Type} [BEq α] [ReflBEq α]
  (m : PartialMap α β) (a : α) (b : β) : (a →ₚ b ; m)[a] = some b := by
    rw [getElem_def, toTotal_update, TotalMap.update_eq]

@[simp]
theorem update_neq {α β : Type} [BEq α] [LawfulBEq α]
  {m : PartialMap α β} {a₁ a₂ : α} (h : a₁ ≠ a₂) (b : β) :
  (a₁ →ₚ b ; m)[a₂] = m[a₂] := by
    simp only [getElem_def, toTotal_update]
    rw [TotalMap.update_neq h]

theorem update_shadow {α β : Type} [BEq α] [LawfulBEq α]
  (m : PartialMap α β) (a : α) (b₁ b₂ : β) :
  (a →ₚ b₂ ; a →ₚ b₁ ; m) = (a →ₚ b₂ ; m) := by
    apply ext
    intro x
    simp only [getElem_def, toTotal_update]
    rw [TotalMap.update_shadow]

theorem update_same {α β : Type} [BEq α] [LawfulBEq α] {m : PartialMap α β}
  {a : α} {b : β} (h : m[a] = some b) : (a →ₚ b ; m) = m := by
    apply ext
    intro x
    simp only [getElem_def, toTotal_update]
    rw [← h, getElem_def, TotalMap.update_same]

theorem update_permute {α β : Type} [BEq α] [LawfulBEq α]
  {m : PartialMap α β} {a₁ a₂ : α} {b₁ b₂ : β} (h : a₁ ≠ a₂) :
  (a₁ →ₚ b₁ ; a₂ →ₚ b₂ ; m) = (a₂ →ₚ b₂ ; a₁ →ₚ b₁ ; m) := by
    apply ext
    intro x
    simp only [getElem_def, toTotal_update]
    rw [TotalMap.update_permute h]

example : (2 →ₚ 3)[2] = some 3 := by
  simp

example : examplePmap["Post"] = none := by
  rw [examplePmap]
  simp

--  And let's add `{}`-notation for partial maps as well.
-- 부분 맵에도 `{}` 표기를 추가하자.

instance {α β : Type} [BEq α] : Insert (KVPair α β) (PartialMap α β) where
  insert kv m := kv.key →ₚ kv.value ; m

instance {α β : Type} [BEq α] : Singleton (KVPair α β) (PartialMap α β) where
  singleton kv := insert kv ∅

instance {α β : Type} [BEq α] : LawfulSingleton (KVPair α β) (PartialMap α β) where
  insert_empty_eq _ := by rfl

example : { 1 ↦ 2, 2 ↦ 3 } = 1 →ₚ 2 ; 2 →ₚ 3 := by rfl

--  One last thing: for partial maps, it's convenient to introduce a notion
--  of map inclusion, stating that all the entries in one map are also
--  present in another. Lean already has notation for this — `m₁ ⊆ m₂` —
--  which we get by supplying a `HasSubset` instance.
-- 부분 맵에서는 한 맵의 모든 항목이 다른 맵에도 있다는 포함 관계가 유용하다. Lean에는 이미
-- `m₁ ⊆ m₂` 표기가 있으므로 `HasSubset` 인스턴스를 제공하면 된다.

def Subset {α β : Type} (m₁ m₂ : PartialMap α β) : Prop :=
  ∀ {a : α} {b : β}, m₁[a] = some b → m₂[a] = some b

instance {α β : Type} : HasSubset (PartialMap α β) where
  Subset := PartialMap.Subset

theorem subset_def {α β : Type} (m₁ m₂ : PartialMap α β) :
    m₁ ⊆ m₂ ↔ (∀ {a : α} {b : β}, m₁[a] = some b → m₂[a] = some b) := by rfl

--  We can then show that map update preserves map inclusion, that is:
-- 그러면 맵 갱신이 포함 관계를 보존한다는 다음 성질을 증명할 수 있다.

theorem update_subset {α β : Type} [BEq α] [LawfulBEq α] (m₁ m₂ : PartialMap α β) (a : α) (b : β)
    (h : m₁ ⊆ m₂) : (a →ₚ b ; m₁) ⊆ (a →ₚ b ; m₂) := by
  rw [subset_def] at h ⊢
  intro a' b' hb
  by_cases ha : a = a'
  · subst ha
    rw [update_eq] at hb ⊢
    exact hb
  · rw [update_neq ha] at hb ⊢
    exact h hb

end PartialMap

--  This property is quite useful for reasoning about languages with
--  variable binding — e.g., the Simply Typed Lambda Calculus, which we
--  will see in *Type Systems*, where maps are used to keep track of which
--  program variables are defined in a given scope.
-- 이 성질은 변수 바인딩이 있는 언어를 다룰 때 유용하다. 예를 들어 *Type Systems*에서 배울 단순
-- 타입 람다 계산에서는 맵을 사용해 특정 스코프에 어떤 프로그램 변수가 정의되어 있는지 기록한다.

--  ## Deciding Propositions
-- ## 명제의 판정

--  The Logic chapter's "Working with Decidable Properties" section
--  explored the trade-offs between stating a claim as a boolean (of type
--  `Bool`) and as a proposition (of type `Prop`). Here, we tie up a loose
--  end from the start of this chapter, and along the way formalize
--  *decidability* itself as a typeclass.
-- Logic 장의 ‘판정 가능한 성질 다루기’에서는 주장을 불 값(`Bool`)과 명제(`Prop`)로 나타낼 때
-- 각각의 장단점을 살펴봤다. 여기서는 이 장의 첫머리에 남긴 질문을 해결하면서 *판정 가능성* 자체를
-- 타입 클래스로 형식화한다.

--  ### `Decidable` and Equality

--  Recall from "Why We Need Typeclasses" that `[0, 1].elemPoly 0`'s `==`
--  is filled in automatically by Lean, in contrast to
--  `[0, 1].elemPolyEq Nat.beq 0`, which is handed `Nat.beq` explicitly.
--  It's tempting to assume Lean fills in that very `Nat.beq` function as
--  the required `BEq` instance — but it doesn't. We can see this by asking
--  Lean to synthesize the instance directly:
-- ‘타입 클래스가 필요한 이유’에서 본 `[0, 1].elemPolyEq Nat.beq 0`에는 `Nat.beq`를 직접 전달했지만
-- `[0, 1].elemPoly 0`의 `==`는 Lean이 자동으로 채웠다. 이때도 Lean이 바로 그 `Nat.beq`를 `BEq`
-- 인스턴스로 넣을 것 같지만 그렇지 않다. Lean에게 인스턴스를 직접 합성하도록 해 보자.

#synth BEq Nat

--  Output:
--    instBEqOfDecidableEq

--  What is this? Recall that `BEq`'s only field is `beq : α → α → Bool`.
--  `instBEqOfDecidableEq` builds a `BEq α` instance by setting
--  `beq a b := decide (a = b)`. What is `decide`? Let's see:
-- 이 결과는 무슨 뜻일까? `BEq`의 유일한 필드는 `beq : α → α → Bool`이다. `instBEqOfDecidableEq`는
-- `beq a b := decide (a = b)`로 두어 `BEq α` 인스턴스를 만든다. 그렇다면 `decide`는 무엇일까?

#check @decide

--  Output:
--    decide : (p : Prop) → [h : Decidable p] → Bool

--  We can see that `decide` takes a proposition (like `a = b`) and a proof
--  that that proposition is decidable (i.e., `Decidable (a = b)`), and
--  returns a `Bool` corresponding to the truth or falsehood of that
--  proposition. What does it mean for a proposition to be `Decidable`?
--  Here is its definition:
-- `decide`는 `a = b` 같은 명제와 그 판정 가능성을 보이는 값(여기서는 `Decidable (a = b)`)을 받아
-- 참과 거짓에 대응하는 `Bool`을 반환한다. 명제가 `Decidable`이라는 뜻은 다음 정의에 담겨 있다.

#print Decidable
#check @Decidable.isFalse
#check @Decidable.isTrue

-- Lean 4.36 stores the decision and its proof together. The original
-- presentation below uses the two constructors from Lean 4.34.
-- sf_recall
--   class inductive Decidable (p : Prop) where
--     /-- Proves that `p` is decidable by supplying a proof of `¬ p` -/
-- Lean 4.36은 판정 결과와 증명을 함께 저장한다. 아래 원래 설명은 Lean 4.34의 두 생성자를 사용한다.
-- sf_recall class inductive Decidable (p : Prop) where /-- `¬ p`의 증명을 주어 `p`의 판정 가능성을
-- 보인다. -/
--     | isFalse (h : Not p) : Decidable p
--     /-- Proves that `p` is decidable by supplying a proof of `p` -/
-- `p`의 증명을 주어 `p`를 판정할 수 있음을 보인다.
--     | isTrue (h : p) : Decidable p

--  In other words, `Decidable p` expresses that a single proposition `p`
--  can be settled one way or the other, computationally. (But
--  "computationally" is caveated: later we'll see that classical axioms
--  can manufacture a `Decidable p` instance that doesn't compute, and
--  explain what that means.) Like `HasTwo`'s `one_neq_two` field earlier
--  in this chapter, `Decidable.isTrue`/`Decidable.isFalse` are
--  proof-carrying: each one packages a proof — of `p` or of `¬p` —
--  alongside which case holds. `instBEqOfDecidableEq` references
--  `DecidableEq α`, which means `∀ a b : α, Decidable (a = b)`, i.e., it's
--  a shorthand for having one of these proof-carrying values for every
--  equality proposition `a = b` in `α`.
-- 다시 말해 `Decidable p`는 명제 `p` 하나의 참과 거짓을 계산으로 판정할 수 있다는 뜻이다. 다만
-- 뒤에서 볼 고전 공리를 쓰면 실제로 계산하지 않는 `Decidable p` 인스턴스도 구성할 수 있다. 이 장
-- 앞부분의 `HasTwo`에서 `one_neq_two` 필드에 증명을 넣었듯 `Decidable.isTrue`와
-- `Decidable.isFalse`도 어느 경우인지와 함께 각각 `p` 또는 `¬p`의 증명을 담는다.
-- `instBEqOfDecidableEq`가 사용하는 `DecidableEq α`는 `∀ a b : α, Decidable (a = b)`의 약칭이다.
-- 즉 `α`에서 가능한 모든 동등성 명제 `a = b`마다 이런 증명 달린 값을 얻을 수 있다.
--
--  Because `decide (a = b)` genuinely computes whether `a = b` holds,
--  deriving `BEq` from `DecidableEq` this way also guarantees the result
--  is `LawfulBEq`: the `beq` it produces is certain to agree with `=`.
--  That guarantee is a fact about *this* instance, though, not something
--  `BEq` demands of every instance — as the Maps section noted, `beq`'s
--  only obligation is to return *some* `Bool`, with no proof attached,
--  unlike `Decidable`'s constructors, whose whole point is to carry one.
--  `List.elemPoly`'s `[BEq α]` constraint is therefore the weakest
--  assumption sufficient for a purely computational membership test: it
--  doesn't require the caller to have decidable equality, or even a
--  comparison that agrees with `=`, at all.
-- `decide (a = b)`는 실제로 `a = b`가 성립하는지 계산한다. 따라서 `DecidableEq`에서 유도한 `BEq`는
-- `LawfulBEq` 조건을 만족한다. 그 `beq`가 반드시 `=`와 일치한다는 뜻이다. 다만 이는 이 인스턴스의
-- 성질이다. 맵을 다룰 때 보았듯이 일반적인 `BEq`는 `beq`가 어떤 `Bool` 값이든 반환하기만 하면
-- 되고, 증명은 요구하지 않는다. 증명을 담는 것이 목적인 `Decidable`의 생성자와 다르다. 따라서
-- `List.elemPoly`의 `[BEq α]`는 계산으로 원소를 찾는 데 충분한 가장 약한 가정이다. 호출자에게 판정
-- 가능한 동등성도, 심지어 `=`에 일치하는 비교 함수도 요구하지 않는다.

--  This is also why the chapter's earlier hand-written `BEq Nat` instance
--  — the low-priority one built directly from `Nat.beq` — is a worse
--  choice, not just a redundant one. `Nat.beq` does happen to agree with
--  `=`, but nothing tells Lean that automatically: proving that
--  hand-written instance is `LawfulBEq` would take its own separate
--  induction on `Nat.beq`'s recursive definition. Deriving `BEq Nat` from
--  `DecidableEq Nat` sidesteps that work entirely — the proof of agreement
--  is already carried by the `Decidable` instance, as we saw above — which
--  is exactly why the standard library prefers it.
-- 앞서 `Nat.beq`로 직접 만든 낮은 우선순위의 `BEq Nat` 인스턴스가 단지 중복일 뿐 아니라 더 나쁜
-- 선택인 이유도 여기 있다. `Nat.beq`와 `=`가 실제로 일치하지만 Lean이 이를 자동으로 알지는 못한다.
-- 직접 만든 인스턴스의 `LawfulBEq`를 증명하려면 `Nat.beq`의 재귀 정의에 맞춰 별도로 귀납 증명을
-- 해야 한다. `DecidableEq Nat`에서 `BEq Nat`을 유도하면 `Decidable` 인스턴스가 이미 일치한다는
-- 증명을 담고 있어 이 작업이 사라진다. 표준 라이브러리가 이 방식을 택한 이유다.
--
--  A `Decidable` instance also allows computation — branching — on the
--  truth/falsehood of a proposition. You can write `if p then a else b`
--  where `p` is a `Prop` and `a` and `b` are expressions of some type `α`.
--  For example, we can write
-- `Decidable` 인스턴스가 있으면 명제의 참과 거짓에 따라 분기하는 계산도 가능하다. `p`가 `Prop`이고
-- `a`, `b`가 같은 타입 `α`의 식일 때 `if p then a else b`라고 쓸 수 있다. 예를 들어 다음과 같다.

#eval if 2 = 3 then "wrong" else "ok"

--  Output:
--    "ok"

--  Here, Lean synthesizes a `Decidable` instance for the proposition
--  `2 = 3` which `if` (under the covers: `ite`) case-splits on, returning
--  the `then` branch's result on matching the `isTrue` case and the `else`
--  branch's result on the `isFalse` case. Asking Lean to synthesize the
--  instance for this branched-on proposition shows which one gets used:
-- 여기서 Lean은 명제 `2 = 3`의 `Decidable` 인스턴스를 합성한다. `if`(내부적으로는 `ite`)는 이
-- 인스턴스를 경우 분석하여 `isTrue`이면 `then` 분기의 결과를, `isFalse`이면 `else` 분기의 결과를
-- 반환한다. 분기 조건인 명제의 인스턴스를 직접 합성해 보면 무엇이 쓰였는지 알 수 있다.

#synth Decidable (2 = 3)

--  Output:
--    instDecidableEqNat 2 3

--  What is this? Let's see.
-- 무엇인지 살펴보자.

#print instDecidableEqNat

--  Output:
--    @[instance_reducible] def instDecidableEqNat : DecidableEq Nat :=
--    Nat.decEq

--  Going one layer deeper ...
-- 한 단계 더 들여다보자.

#print Nat.decEq

--  Output:
--    @[reducible] protected def Nat.decEq : (n m : Nat) → Decidable (n = m) :=
--    fun n m =>
--      match h : n.beq m with
--      | true => isTrue ⋯
--      | false => isFalse ⋯

--  So we have landed back at `Nat.beq`! It computes the result as a `Bool`
--  and then `Nat.decEq` returns a proof of that computation's result in a
--  `Decidable` instance. Above, our synthesized `Decidable` instance was
--  for a particular equality, but it was just an application of
--  `instDecidableEqNat` to a particular pair of `Nat`s, so
--  `instDecidableEqNat` will get used in the general case, too.
-- 결국 다시 `Nat.beq`에 도달했다! `Nat.beq`가 결과를 `Bool`로 계산하면 `Nat.decEq`가 그 계산
-- 결과의 증명을 `Decidable` 인스턴스에 담아 반환한다. 앞에서 합성한 `Decidable`은 특정한 동등식에
-- 대한 인스턴스였지만, `instDecidableEqNat`을 두 `Nat` 값에 적용했을 뿐이다. 일반적인 자연수
-- 비교에도 똑같이 `instDecidableEqNat`이 쓰인다.

def nat_eq (m n : Nat) : Bool := if m = n then true else false

--  But if we slightly generalize this function, it will fail.
-- 하지만 이 함수를 조금만 일반화해도 실패한다.

sf_expect_failure_in
  def eq {α : Type} (x y : α) : Bool := if x = y then true else false

--  Output:
--    failed to synthesize instance of type class
--      Decidable (x = y)
--
--    Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
-- 힌트: `set_option trace.Meta.synthInstance true` 명령으로 타입 클래스 인스턴스 탐색이 실패한
-- 과정을 살펴볼 수 있다.

--  Lean cannot synthesize a decidable equality instance for arbitrary
--  types, and gives the same sort of error we saw at the beginning of this
--  chapter when defining `List.elemPoly`. And the solution is the same
--  too: Add an instance implicit.
-- 임의의 타입에 대해 Lean이 판정 가능한 동등성 인스턴스를 합성할 수는 없다. 이 장의 첫머리에서
-- `List.elemPoly`를 정의할 때와 비슷한 오류가 난다. 해결책도 같다. 인스턴스 암시적 인자를
-- 추가하자.

def eq_dec {α : Type} [DecidableEq α] (x y : α) : Bool :=
  if x = y then true else false

--  Lean provides some automation for proofs of propositions that are
--  `Decidable`, in the form of the `decide` tactic — not to be confused
--  with the `decide` *function* from earlier. The function merely computes
--  a `Bool` from a `Decidable` instance; the tactic instead closes a goal
--  `p` outright, by computing that `decide p` reduces to `true` and
--  invoking the connection between the two (made precise below):
-- Lean의 `decide` 전술은 `Decidable`인 명제의 증명을 자동화한다. 앞에서 본 `decide` *함수*는
-- `Decidable` 인스턴스로부터 `Bool`을 계산하기만 한다. 반면 전술은 `decide p`가 `true`로 축약됨을
-- 계산하고 아래에서 설명할 둘 사이의 관계를 이용해 목표 `p`를 닫는다.

example : 3 = 3 := by decide
example : 2 ≠ 3 := by decide

--  The `decide` tactic rests on two lemmas relating a `Decidable`
--  instance's underlying boolean to the proposition it decides:
--  `decide_eq_true_iff` says `decide p = true ↔ p`, and
--  `decide_eq_false_iff_not` says `decide p = false ↔ ¬p`. `decide`
--  reduces the goal `p` to computing whether `decide p` evaluates to
--  `true`, then invokes the first of these.
-- `decide` 전술의 근거는 `Decidable` 인스턴스에서 얻은 불 값과 판정 대상 명제를 연결하는 두
-- 정리다. `decide_eq_true_iff`는 `decide p = true ↔ p`를, `decide_eq_false_iff_not`은
-- `decide p = false ↔ ¬p`를 말한다. `decide`는 목표 `p`를 `decide p`가 `true`로 계산되는지
-- 확인하는 문제로 바꾸고 첫째 정리를 적용한다.

--  ### `Decidable` Beyond Equality

--  `instDecidableEqNat` works automatically because Lean's core library
--  derives it for us — but not every proposition we might want to `decide`
--  comes with a ready-made instance. Sometimes we have to build one
--  ourselves. Let's revisit the Logic chapter's "even" example to see what
--  that looks like: it stated the property as both `Nat.even` (a `Bool`
--  computation) and `Nat.Even` (a `Prop`), connected by *reflection* via
--  `Nat.even_bool_prop`. We restate the relevant pieces here, in their own
--  namespace (dropping the `Nat.` prefix), so they don't require that
--  chapter's import:
-- `instDecidableEqNat`은 Lean 핵심 라이브러리가 제공하므로 자동으로 작동하지만 `decide`하고 싶은
-- 모든 명제에 인스턴스가 준비되어 있지는 않다. 직접 만드는 방법을 알아보기 위해 Logic 장의 짝수
-- 예제로 돌아가자. 그 장에서는 같은 성질을 `Nat.even`이라는 `Bool` 계산과 `Nat.Even`이라는 `Prop`으로
-- 나타내고, 반영 정리 `Nat.even_bool_prop`으로 둘을 연결했다. 여기서는 그 장을 import하지 않아도
-- 되도록 관련 부분을 별도 네임스페이스에 옮기고 `Nat.` 접두사를 생략했다.

namespace Reflection

def even (n : Nat) :=
  match n with
  | 0     => true
  | 1     => false
  | n + 2 => even n

theorem even_zero : even 0 = true := by rfl

theorem even_succ (n : Nat) :
    even (n + 1) = !(even n) := by
  induction n with
  | zero =>
    rfl
  | succ n' ih =>
    rw [even, ih, Bool.not_not]

def double (n : Nat) : Nat :=
  match n with
  | 0    => 0
  | n' + 1 => double n' + 2

theorem double_zero : double 0 = 0 := by rfl

theorem double_succ (n : Nat) : double (n + 1) = double n + 2 := by rfl

def Even x := ∃ n : Nat, x = double n

theorem even_double (k : Nat) : even (double k) = true := by
  induction k with
  | zero =>
    rw [double_zero, even_zero]
  | succ n ih =>
    rw [double_succ, even_succ, even_succ, Bool.not_not]
    exact ih

theorem even_double_exists (n : Nat) :
    ∃ (k : Nat), n = bif even n then double k else double k + 1 := by
  induction n with
  | zero =>
    exists 0
  | succ n ih =>
    obtain ⟨k, ih⟩ := ih
    rewrite [even_succ]
    by_cases h : even n
    · exists k
      rw [h] at ih ⊢
      subst ih
      rfl
    · exists k + 1
      rw [Bool.not_eq_true] at h
      rw [h] at ih ⊢
      subst ih
      rw [Bool.cond_false, Bool.not_false, Bool.cond_true]
      rfl

theorem even_iff_Even {n : Nat} : even n = true ↔ Even n where
  mp h := by
    have ⟨k, hk⟩ := even_double_exists n
    rw [h, Bool.cond_true] at hk
    subst hk
    exists k
  mpr h := by
    obtain ⟨k, hk⟩ := h
    subst hk
    exact even_double k

--  `even_iff_Even` (our copied-in version of `Nat.even_bool_prop` from
--  Logic) is the kind of iff-shaped reflection lemma we need: the standard
--  library's `decidable_of_decidable_of_iff` carries a `Decidable`
--  instance across any `p ↔ q` — from `Decidable p` to `Decidable q`.
--  Applying it here is all it takes to build a custom `Decidable (Even n)`
--  instance:
-- Logic의 `Nat.even_bool_prop`을 옮긴 `even_iff_Even`은 필요한 동치 형태의 반영 정리다. 표준
-- 라이브러리의 `decidable_of_decidable_of_iff`는 `p ↔ q`가 주어지면 `Decidable p`를 `Decidable q`로
-- 옮겨 준다. 동치 양쪽에서 `Decidable` 인스턴스를 연결하는 셈이다. 이를 적용하기만 하면 원하는
-- `Decidable (Even n)` 인스턴스가 만들어진다.

instance (n : Nat) : Decidable (Even n) :=
  decidable_of_decidable_of_iff even_iff_Even

--  Its type shows exactly what it needs and produces:
-- 타입을 보면 필요한 입력과 결과가 정확히 드러난다.

#check @decidable_of_decidable_of_iff

--  Output:
--    @decidable_of_decidable_of_iff : {p q : Prop} → [Decidable p] → (p ↔ q) → Decidable q

--  Given a `Decidable p` instance and a proof `p ↔ q`, it produces a
--  `Decidable q`. Here, `p` is `even n = true` — already decidable, since
--  equality of `Bool`s always is — and `q` is `Even n`; `even_iff_Even`
--  supplies the connecting `p ↔ q`. Under the hood, it checks whether `p`
--  holds (using the `Decidable p` instance it was given) and uses the iff
--  to turn that proof of `p` or `¬p` into one of `q` or `¬q`, which it
--  then packages with `Decidable.isTrue`/`Decidable.isFalse`.
-- `Decidable p` 인스턴스와 `p ↔ q`의 증명을 주면 `Decidable q`를 얻는다. 여기서 `p`는
-- `even n = true`다. `Bool`의 동등성은 언제나 판정 가능하다. `q`는 `Even n`이고 `even_iff_Even`이
-- `p ↔ q`를 제공한다. 내부에서는 주어진 `Decidable p`로 `p`를 판정하고 동치를 이용해 `p` 또는 `¬p`의
-- 증명을 `q` 또는 `¬q`의 증명으로 바꾼 뒤 `Decidable.isTrue`/`Decidable.isFalse`에 담는다.
--
--  Now we can complete such proofs by computation, using the `decide`
--  tactic, and use `Even` in `if` expressions.
-- 이제 `decide` 전술로 계산을 통해 이런 증명을 끝내고 `if` 식의 조건에 `Even`을 쓸 수 있다.

#check if Even 2 then "is even" else "is odd"
def odd (n : Nat) : Bool :=
  if Even n then false else true
example : Even 2 := by decide
example : Even 4 := by decide
example : Even 6 := by decide
example : Even 100 := by decide
example : ¬ Even 101 := by decide
example : ∀ n < 10, Even (2 * n) := by decide
example : ∀ n < 10, Even (2 * n) ∧ ¬ Even (2 * n + 1) := by decide

--  ### `Decidable` and Classical Logic

--  Computable instances like `instDecidableEqNat` and the one we built for
--  `Even` are only half the story. Lean is also often used in applications
--  where we don't care about computability, such as pure mathematics. The
--  Logic chapter's "Classical vs. Constructive Logic" section already
--  showed how `Classical.choice` lets Lean prove `p ∨ ¬ p` for an
--  *arbitrary* proposition `p` via `Classical.em`, something no computable
--  procedure could do in general. The same axiom lets Lean manufacture a
--  `Decidable p` instance for arbitrary `p`, letting us write a function
--  for arbitrary equality that no decision procedure could actually
--  compute:
-- `instDecidableEqNat`이나 직접 만든 `Even` 인스턴스처럼 계산 가능한 경우만 있는 것은 아니다. 순수
-- 수학처럼 계산 가능성이 중요하지 않은 분야에서도 Lean은 자주 쓰인다. Logic 장의 ‘고전 논리와
-- 구성적 논리’에서 보았듯이 `Classical.choice`를 사용하면 임의의 명제 `p`에 대해 `Classical.em`으로
-- `p ∨ ¬ p`를 증명할 수 있다. 일반적으로 계산 절차로 할 수 없는 일이다. 같은 공리로 임의의 `p`에
-- 대한 `Decidable p` 인스턴스를 만들면 어떤 판정 절차로도 실제로 계산할 수 없는 임의 타입의 동등성
-- 함수까지 작성할 수 있다.

sf_experiment
  open scoped Classical in
  noncomputable def eq {α : Type} (x y : α) := if x = y then true else false
  
  set_option pp.all true in
  #print eq

--  Output:
-- 출력:
--    def Reflection.eq : {α : Type} → (x y : α) → Bool :=
--    fun {α : Type} (x y : α) => @ite.{1} Bool (@Eq.{1} α x y) (Classical.propDecidable (@Eq.{1} α x y)) Bool.true Bool.false

--  But we have indicated to Lean, using the `noncomputable` keyword and
--  `Classical` namespace, that we are *not* interested in computation.
--  What is happening in the background is that this allows typeclass
--  synthesis to find the scoped instance `Classical.propDecidable`, which
--  makes use of the axiom of choice to provide a proof that all
--  propositions are *classically* decidable. This sort of definition is
--  suitable for use with proofs, but is not allowed to be used in
--  conjunction with computational features of Lean such as the `decide`
--  tactic or the `#eval` command.
-- 여기서는 `noncomputable` 키워드와 `Classical` 네임스페이스로 계산이 목적이 아님을 표시했다.
-- 덕분에 타입 클래스 합성이 범위가 지정된 인스턴스 `Classical.propDecidable`을 찾는다. 이는 선택
-- 공리로 모든 명제가 *고전적으로* 판정 가능하다는 증명을 제공한다. 이런 정의는 증명에 사용할 수
-- 있지만 Lean의 계산 기능인 `decide` 전술이나 `#eval` 명령에는 쓸 수 없다.
--
--  To see this concretely, consider Maps section's `TotalMap.update_same`
--  exercise, proves that updating a map with the value already stored
--  there changes nothing, for a fully generic `α` constrained only by
--  `[BEq α] [LawfulBEq α]`. If you use `by_cases` `h : a = a'` in your
--  proof and then do `#print axioms update_same` you will see
--  `Classical.choice` in the list. If you additionally require
--  `[DecidableEq α]` along with `[BEq α]` and `[LawfulBEq α]`, though,
--  then you bring a genuine decision procedure for equality in scope, and
--  `by_cases` splits on it directly rather than falling back to the
--  excluded middle. Try it out!
-- 맵 절의 `TotalMap.update_same` 연습문제로 확인해 보자. 이 문제는 `[BEq α] [LawfulBEq α]`만
-- 가정한 임의의 `α`에서 맵에 기존 값을 다시 저장해도 바뀌지 않음을 보인다. 증명에 `by_cases`
-- `h : a = a'`를 쓰고 `#print axioms update_same`을 실행하면 `Classical.choice`가 나온다. 반면
-- `[BEq α]`와 `[LawfulBEq α]` 외에 `[DecidableEq α]`까지 요구하면 실제 동등성 판정 절차가 있으므로
-- `by_cases`가 배중률을 쓰지 않고 그 절차의 결과로 분기한다. 직접 확인해 보자.

end Reflection

-- Source revision: 57ee1a8, committed 2026-12-03 15:09 UTC
-- 원본 리비전: 57ee1a8, 커밋 시각: 2026-12-03 15:09 UTC
