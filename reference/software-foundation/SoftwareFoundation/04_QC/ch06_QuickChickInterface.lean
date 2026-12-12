import Std
import Lean
import Init.Data.Random

namespace SoftwareFoundation.QC.QuickChickInterface

/-
(** * QuickChickInterface: QuickChick Reference Manual *)

* QuickChickInterface: QuickChick 참조 설명서

From QuickChick Require Import QuickChick.
From Stdlib Require Import ZArith Strings.Ascii Strings.String.

From ExtLib.Structures Require Import Functor Applicative.

(** QuickChick provides a large collection of combinators and
    notations for writing property-based random tests.  This file
    documents the entire public interface (the module type
    [QuickChickSig]). *)

QuickChick은 속성 기반 무작위 테스트를 작성하는 조합기와 표기법을 다양하게 제공한다. 이
파일에서는 전체 공개 인터페이스인 모듈 타입 [QuickChickSig]를 설명한다.

Module Type QuickChickSig.

(* ################################################################# *)
(** * The [Show] Typeclass *)

* [Show] 타입클래스

(** [Show] typeclass allows the test case to be printed as a string.

[Show] 타입클래스를 사용하면 테스트 입력을 문자열로 출력할 수 있다.

    Class Show (A : Type) : Type :=
      {
        show : A -> string
      }.
*)

(** Here are some [Show] instances for some basic types: *)

몇 가지 기본 타입의 [Show] 인스턴스는 다음과 같다.
#[export] Declare Instance showNat    : Show nat.
#[export] Declare Instance showBool   : Show bool.
#[export] Declare Instance showZ      : Show Z.
#[export] Declare Instance showString : Show string.

#[export] Declare Instance showList :
  forall {A : Type} `{Show A}, Show (list A).
#[export] Declare Instance showPair :
  forall {A B : Type} `{Show A} `{Show B}, Show (A * B).
#[export] Declare Instance showOpt :
  forall {A : Type} `{Show A}, Show (option A).
#[export] Declare Instance showEx :
  forall {A} `{Show A} P, Show ({x : A | P x}).

(** When defining [Show] instance for your own datatypes, you sometimes need to
    start a new line for better printing. [nl] is a shorthand for it. *)

직접 정의한 자료형의 [Show] 인스턴스를 작성하다 보면 읽기 좋게 줄을 바꿀 때가 있다. [nl]은
줄바꿈을 나타낸다.
Definition nl : string := String (ascii_of_nat 10) EmptyString.

(* ################################################################# *)
(** * Generators *)

* 생성기

(* ================================================================= *)
(** ** Fundamental Types *)

** 기본 타입

(** A [RandomSeed] represents a particular starting point in a
    pseudo-random sequence. *)

[RandomSeed]는 의사 난수열의 특정 출발점을 나타낸다.
Parameter RandomSeed : Type.

(** [G A] is the type of random generators for type [A]. *)

[G A]는 타입 [A]의 값을 무작위로 만드는 생성기의 타입이다.
Parameter G : Type -> Type.

(** Run a generator with a size parameter (a natural number denoting
    the maximum depth of the generated A) and a random seed. *)

크기 매개변수와 난수 시드를 주어 생성기를 실행한다. 크기는 생성할 A의 최대 깊이를 나타내는
자연수다.
Parameter run  : forall {A : Type}, G A -> nat -> RandomSeed -> A.

(** The semantics of a generator is its set of possible outcomes. *)

생성기의 의미는 그 생성기가 낼 수 있는 결과들의 집합이다.
Parameter semGen : forall {A : Type} (g : G A), set A.
Parameter semGenSize : forall {A : Type} (g : G A) (size : nat), set A.


-/

abbrev RandomSeed := StdGen

structure G (α : Type) where
  run : Nat → RandomSeed → α

def semGenSize (g : G α) (size : Nat) (x : α) : Prop :=
  ∃ seed, g.run size seed = x

def semGen (g : G α) (x : α) : Prop := ∃ size, semGenSize g size x

/-
(* ================================================================= *)
(** ** Structural Combinators *)

** 구조적 조합기

(** Generators are also instances of several generic typeclasses.
    Many handy generator combinators can be found in the [Monad],
    [Functor], [Applicative], [Foldable], and [Traversable] modules in
    the [ExtLib.Structures] library from [coq-ext-lib]. *)

생성기는 여러 범용 타입클래스의 인스턴스이기도 하다. [coq-ext-lib]의 [ExtLib.Structures]
라이브러리에 있는 [Monad], [Functor], [Applicative], [Foldable], [Traversable] 모듈에서 유용한
생성기 조합기를 찾을 수 있다.

#[export] Declare Instance Monad_G : Monad G.
#[export] Declare Instance Functor_G : Functor G.
#[export] Declare Instance Applicative_G : Applicative G.

(** A variant of bind for the [(G (option --))] monad.  Useful for
    chaining generators that can fail / backtrack. *)

[(G (option --))] 모나드에 맞춘 bind 연산이다. 실패하거나 되추적할 수 있는 생성기를 이어 붙일 때
유용하다.
Parameter bindGenOpt : forall {A B : Type},
    G (option A) -> (A -> G (option B)) -> G (option B).

(* ================================================================= *)
-/

instance : Monad G where
  pure a := ⟨fun _ _ => a⟩
  bind x f := ⟨fun size seed =>
    let (s₁, s₂) := RandomGen.split seed
    (f (x.run size s₁)).run size s₂⟩

def bindGenOpt (g : G (Option α)) (f : α → G (Option β)) : G (Option β) := do
  match ← g with
  | some x => f x
  | none => pure none

/-
(** ** Basic Generator Combinators *)

** 기본 생성기 조합기

(** The [listOf] and [vectorOf] combinators construct generators for
    [list A], provided a generator [g] for type [A]: [listOf g] yields
    an arbitrary-sized list (which might be empty), while [vectorOf n
    g] yields a list of fixed size [n]. *)

[listOf]와 [vectorOf]는 타입 [A]의 생성기 [g]를 받아 [list A]의 생성기를 만든다. [listOf g]는 빈
리스트를 포함해 다양한 길이의 리스트를 만들고, [vectorOf n g]는 길이가 [n]인 리스트만 만든다.
Parameter listOf : forall {A : Type}, G A -> G (list A).
Parameter vectorOf : forall {A : Type}, nat -> G A -> G (list A).

(** [elems_ a l] constructs a generator from a list [l] and a
    default element [a]. If [l] is non-empty, the generator picks an
    element from [l] uniformly; otherwise it always yields [a]. *)

[elems_ a l]은 리스트 [l]과 기본 원소 [a]로 생성기를 만든다. [l]에 원소가 있으면 그중 하나를
균등하게 뽑고, 비어 있으면 항상 [a]를 돌려준다.
Parameter elems_ : forall {A : Type}, A -> list A -> G A.

(** Similar to [elems_], instead of choosing from a list of [A]s,
    [oneOf_ g l] returns [g] if [l] is empty; otherwise it uniformly
    picks a generator for [A] in [l]. *)

[oneOf_ g l]은 [elems_]와 비슷하지만 [A] 값 대신 [A]의 생성기 중 하나를 고른다. [l]이 비면 [g]를
돌려주고, 그렇지 않으면 [l]에서 생성기를 균등하게 뽑는다.
Parameter oneOf_ : forall {A : Type}, G A -> list (G A) -> G A.

(** We can also choose generators with distributions other than the
    uniform one. [freq_ g l] returns [g] if [l] is empty;
    otherwise it chooses a generator from [l], where the first field
    indicates the chance that the second field is chosen. For example,
    [freq_ z [(2, x); (3, y)]] has 40%% probability of choosing
    [x] and 60%% probability of choosing [y]. *)

균등 분포 외의 분포로도 생성기를 고를 수 있다. [freq_ g l]은 [l]이 비면 [g]를 돌려주고, 그렇지
않으면 각 쌍의 첫 번째 값에 비례하는 확률로 두 번째 값인 생성기를 고른다. 예를 들어
[freq_ z [(2, x); (3, y)]]는 [x]를 40%, [y]를 60% 확률로 고른다.
Parameter freq_ :
  forall {A : Type}, G A -> list (nat * G A) -> G A.

(** Try all generators until one returns a [Some] value or all failed once with
    [None]. The generators are picked at random according to their weights
    (like [frequency]), and each one is run at most once. *)

생성기 하나가 [Some]을 돌려주거나 모든 생성기가 한 번씩 [None]을 돌려줄 때까지 시도한다.
[frequency]에서처럼 가중치에 비례해 무작위로 고르되 각 생성기는 최대 한 번 실행한다.
Parameter backtrack :
  forall {A : Type}, list (nat * G (option A)) -> G (option A).

(** Internally, the G monad hides a [size] parameter that can be accessed by
    generators. The [sized] combinator provides such access. The [resize]
    combinator sets it. *)

G 모나드에는 생성기가 읽어 쓸 수 있는 [size] 매개변수가 들어 있다. [sized]로 이 값을 읽고
[resize]로 설정한다.
Parameter sized : forall {A: Type}, (nat -> G A) -> G A.
Parameter resize : forall {A: Type}, nat -> G A -> G A.

(** Generate-and-test approach to generate data with preconditions. *)

후보를 생성한 뒤 조건을 검사하는 방식으로 사전조건을 만족하는 데이터를 만든다.
Parameter suchThatMaybe :
  forall {A : Type}, G A -> (A -> bool) -> G (option A).
Parameter suchThatMaybeOpt :
  forall {A : Type}, G (option A) -> (A -> bool) -> G (option A).

(** The [elems_], [oneOf_], and [freq_] combinators all take
    default values; these are only used if their list arguments are
    empty, which should not normally happen. The [QcDefaultNotation]
    sub-module exposes notation (without the underscores) to hide this default.

[elems_], [oneOf_], [freq_]는 모두 기본값을 받는다. 이 값은 리스트가 빈 경우에만 쓰이는데,
보통은 그런 일이 없다. [QcDefaultNotation] 하위 모듈에서 밑줄을 뺀 표기법을 제공하므로 기본값을
생략할 수 있다.
*)

-/

def sized (f : Nat → G α) : G α := ⟨fun n seed => (f n).run n seed⟩
def resize (n : Nat) (g : G α) : G α := ⟨fun _ seed => g.run n seed⟩

def choose (lo hi : Nat) : G Nat := ⟨fun _ seed =>
  if hi < lo then panic! "choose expects lo ≤ hi" else (randNat seed lo hi).1⟩

def nl : String := "\n"

def vectorOf : Nat → G α → G (List α)
  | 0, _ => pure []
  | n+1, g => do
    let head ← g
    return head :: (← vectorOf n g)

def listOf (g : G α) : G (List α) := sized fun n => do
  let length ← choose 0 n
  vectorOf length g

def elems (fallback : α) (xs : List α) : G α :=
  if xs.isEmpty then pure fallback else do
    let i ← choose 0 (xs.length - 1)
    pure (xs[i]?.getD fallback)

def oneOf (fallback : G α) (gs : List (G α)) : G α := do
  let selected ← elems fallback gs
  selected

def frequency (fallback : G α) (gs : List (Nat × G α)) : G α :=
  let total := (gs.map Prod.fst).sum
  let rec pick (i : Nat) : List (Nat × G α) → G α
    | [] => fallback
    | (w, g) :: rest => if i < w then g else pick (i - w) rest
  if total = 0 then fallback else do
    let i ← choose 0 (total - 1)
    pick i gs

def suchThatMaybe (g : G α) (p : α → Bool) : G (Option α) :=
  let rec attempt : Nat → G (Option α)
    | 0 => pure none
    | n+1 => do
      let x ← g
      if p x then pure (some x) else attempt n
  sized fun n => attempt (n+1)

def suchThatMaybeOpt (g : G (Option α)) (p : α → Bool) : G (Option α) :=
  Option.join <$> suchThatMaybe g (fun candidate => (candidate.map p).getD false)

def chooseInt (lo hi : Int) : G Int := ⟨fun _ seed =>
  if hi < lo then panic! "chooseInt expects lo ≤ hi"
  else lo + Int.ofNat (randNat seed 0 (hi - lo).toNat).1⟩

def backtrack (choices : List (Nat × G (Option α))) : G (Option α) :=
  let rec tryRemaining : Nat → List (Nat × G (Option α)) → G (Option α)
    | 0, _ => pure none
    | n+1, gs => do
      let indexed := gs.zipIdx.map fun (entry, i) => (entry.1, (pure (some i) : G (Option Nat)))
      match ← frequency (pure none) indexed with
      | none => pure none
      | some i =>
        match gs[i]? with
        | none => pure none
        | some (_, g) =>
          match ← g with
          | some value => pure (some value)
          | none => tryRemaining n (gs.eraseIdx i)
  tryRemaining choices.length choices

/-
Module QcDefaultNotation.

  (** [elems] is a shorthand for [elems_] without a default argument. *)

[elems]는 [elems_]의 기본값 인자를 생략하는 표기법이다.
  Notation " 'elems' [ x ] " :=
    (elems_ x (cons x nil)) : qc_scope.
  Notation " 'elems' [ x ; y ] " :=
    (elems_ x (cons x (cons y nil))) : qc_scope.
  Notation " 'elems' [ x ; y ; .. ; z ] " :=
    (elems_ x (cons x (cons y .. (cons z nil) ..))) : qc_scope.

  (** [oneOf] is a shorthand for [oneOf_] without a default argument. *)

[oneOf]는 [oneOf_]의 기본값 인자를 생략하는 표기법이다.
  Notation " 'oneOf' [ x ] " :=
    (oneOf_ x (cons x nil)) : qc_scope.
  Notation " 'oneOf' [ x ; y ] " :=
    (oneOf_ x (cons x (cons y nil))) : qc_scope.
  Notation " 'oneOf' [ x ; y ; .. ; z ] " :=
    (oneOf_ x (cons x (cons y .. (cons z nil) ..))) : qc_scope.

  (** [freq] is a shorthand for [freq_] without a default argument. *)

[freq]는 [freq_]의 기본값 인자를 생략하는 표기법이다.
  Notation " 'freq' [ x ] " :=
    (freq_ x (cons x nil)) : qc_scope.
  Notation " 'freq' [ ( n , x ) ; y ] " :=
    (freq_ x (cons (n, x) (cons y nil))) : qc_scope.
  Notation " 'freq' [ ( n , x ) ; y ; .. ; z ] " :=
    (freq_ x (cons (n, x) (cons y .. (cons z nil) ..))) : qc_scope.

End QcDefaultNotation.

(** The original version of QuickChick used [elements], [oneof] and [frequency]
    as the default-argument versions of the corresponding combinators.
    These have since been deprecated in favor of a more consistent
    naming scheme.

QuickChick 초기 버전은 기본값 인자를 받는 조합기에 [elements], [oneof], [frequency]라는 이름을
썼다. 이름을 일관되게 정리하면서 이 이름들은 더 이상 권장하지 않는다.
*)

(* ================================================================= *)
(** ** Choosing from Intervals *)

** 구간에서 값 뽑기

(** The combinators above allow us to generate elements by enumeration
    and lifting. However, for numeric data types, we sometimes hope to
    choose from an interval without writing down all the possible
    values.

앞의 조합기들은 후보를 열거하거나 기존 연산을 생성기 위로 올려 값을 만든다. 하지만 수를 뽑을
때는 후보를 일일이 적지 않고 구간을 지정하고 싶을 때가 있다.

    We also expect the random function to be able to pick every element in any
    given interval. This is encoded in the [ChoosableFromInterval] typeclass. *)

주어진 구간 내의 모든 원소를 난수 함수가 뽑을 수 있어야 한다. 이 조건을 표현하는 타입클래스가
[ChoosableFromInterval]이다.

(** QuickChick has provided some instances for ordered data types that are
    choosable from intervals, including [nat] and [Z], using
the ordering available in the standard library. *)

QuickChick은 구간에서 값을 뽑을 수 있는 순서 타입의 인스턴스를 제공한다. [nat]와 [Z]도 여기
포함되며, 순서는 표준 라이브러리에 정의된 것을 쓴다.
#[export] Declare Instance ChooseNat : ChoosableFromInterval nat Nat.le.
#[export] Declare Instance ChooseZ : ChoosableFromInterval Z Z.le.

(** [choose l r] generates a value between [l] and [r], inclusive the two
    extremes. It causes a runtime error if [r < l]. *)

[choose l r]은 양 끝을 포함해 [l]과 [r] 사이의 값을 만든다. [r < l]이면 실행 중 오류가 난다.
Parameter choose :
  forall {A : Type} {le} `{ChoosableFromInterval A le}, (A * A) -> G A.

(* ================================================================= *)
(** ** The [Gen] and [GenSized] Typeclasses *)

** [Gen]과 [GenSized] 타입클래스

(** [GenSized] and [Gen] are typeclasses whose instances can be generated
    randomly. More specifically, [GenSized] depends on a generator for any given
    natural number that indicate the size of output.

[GenSized]와 [Gen]은 값을 무작위로 생성할 수 있는 타입을 나타낸다. 특히 [GenSized] 인스턴스는
결과의 크기를 나타내는 자연수를 받을 때마다 그에 맞는 생성기를 제공한다.

    Class GenSized (A : Type) := { arbitrarySized : nat -> G A }.
    Class Gen (A : Type) := { arbitrary : G A }.
*)

(** Given an instance of [GenSized], we can convert it to [Gen] automatically,
    using [sized] function. *)

[GenSized] 인스턴스가 있으면 [sized] 함수를 이용해 [Gen] 인스턴스를 자동으로 얻을 수 있다.
#[export] Declare Instance GenOfGenSized {A} `{GenSized A} : Gen A.

(** Here are some basic instances for generators: *)

다음은 생성기의 기본 인스턴스다.
#[export] Declare Instance genBoolSized : GenSized bool.
#[export] Declare Instance genNatSized  : GenSized nat.
#[export] Declare Instance genZSized    : GenSized Z.

#[export] Declare Instance genListSized :
  forall {A : Type} `{GenSized A}, GenSized (list A).
#[export] Declare Instance genList :
  forall {A : Type} `{Gen A}, Gen (list A).
#[export] Declare Instance genOption :
  forall {A : Type} `{Gen A}, Gen (option A).
#[export] Declare Instance genPairSized :
  forall {A B : Type} `{GenSized A} `{GenSized B}, GenSized (A*B).
#[export] Declare Instance genPair :
  forall {A B : Type} `{Gen A} `{Gen B}, Gen (A * B).

(* ================================================================= *)
-/

class GenSized (α : Type) where
  arbitrarySized : Nat → G α
class Gen (α : Type) where
  arbitrary : G α

instance [GenSized α] : Gen α := ⟨sized GenSized.arbitrarySized⟩
instance : GenSized Nat := ⟨choose 0⟩
instance : GenSized Bool := ⟨fun _ => elems false [false, true]⟩
instance [Gen α] : Gen (List α) := ⟨listOf Gen.arbitrary⟩
instance [GenSized α] : GenSized (List α) :=
  ⟨fun n => resize n (listOf (GenSized.arbitrarySized n))⟩
instance [GenSized α] [GenSized β] : GenSized (α × β) where
  arbitrarySized n := do pure (← GenSized.arbitrarySized n, ← GenSized.arbitrarySized n)

/-
(** ** Generators for Data Satisfying Inductive Predicates *)

** 귀납적 술어를 만족하는 데이터 생성기

(** Just as QuickChick provides the [GenSized] and [Gen] typeclasses
    for generators of type [A], it provides constrained variants for
    generators of type [A] such that [P : A -> Prop] holds of all
    generated values.  Since it is not guaranteed that any such [A]
    exist, these generators are partial.

QuickChick이 [A] 값의 생성기에 [GenSized]와 [Gen]을 제공하듯이, 생성한 모든 값이 [P : A -> Prop]를
만족해야 할 때 쓸 타입클래스도 제공한다. 조건을 만족하는 [A] 값이 하나라도 존재한다는 보장이
없으므로 이 생성기는 실패할 수 있다.

     Class GenSizedSuchThat (A : Type) (P : A -> Prop) :=
       {
         arbitrarySizeST : nat -> G (option A)
       }.

     Class GenSuchThat (A : Type) (P : A -> Prop) :=
       {
         arbitraryST : G (option A)
       }.
*)

(** So, for example, if you have a typing relation
    [has_type : exp -> type -> Prop] for some language, you could,
    given some type [T] as input, write (or derive as we will see later on)
    an instance of [GenSizedSuchThat (fun e => has_type e T)], that produces
    an expression of with type [T].

예를 들어 어떤 언어에 타입 관계 [has_type : exp -> type -> Prop]가 있다고 하자. 타입 [T]를
입력으로 받아 타입이 [T]인 식을 만드는 [GenSizedSuchThat (fun e => has_type e T)] 인스턴스를
직접 작성할 수 있다. 뒤에서 보듯 자동 유도도 가능하다.

    Calling [arbitraryST] through such an instance would require
    making an explicit application to [@arbitraryST] as follows:

이 인스턴스로 [arbitraryST]를 호출하려면 다음처럼 [@arbitraryST]의 인자를 명시해야 한다.

    @arbitraryST _ (fun e => has_type e T) _
]]
    where the first placeholder is the type of expressions [exp]
    and the second placeholder is the actual instance to be inferred.

첫 번째 빈칸은 식의 타입 [exp]이고, 두 번째 빈칸은 추론할 인스턴스다.

    To avoid this, QuickChick also provides convenient notation to call
    by providing only the predicate [P] that constraints the generation.
    The typeclass constraint is inferred. *)

이렇게 길게 쓰지 않아도 되도록 생성 조건인 술어 [P]만 지정하는 표기법이 있다. 타입클래스 제약은
자동으로 추론한다.

(*
Notation "'genST' x" := (@arbitraryST _ x _) (at level 70).
 *)

(* ################################################################# *)
(** * Shrinking *)

* 축소

(* ================================================================= *)
(** ** The [Shrink] Typeclass *)

** [Shrink] 타입클래스

(** [Shrink] is a typeclass whose instances have an operation for
    shrinking larger elements to smaller ones, allowing QuickChick to
    search for a minimal counter example when errors occur.

[Shrink]의 인스턴스는 큰 값을 더 작은 값들로 줄이는 연산을 제공한다. QuickChick은 오류가
발견되면 이 연산으로 최소 반례를 찾는다.

    Class Shrink (A : Type) :=
      {
        shrink : A -> list A
      }.
*)

(** Default shrinkers for some basic datatypes: *)

다음은 기본 자료형에 제공되는 축소기다.
#[export] Declare Instance shrinkBool : Shrink bool.
#[export] Declare Instance shrinkNat : Shrink nat.
#[export] Declare Instance shrinkZ : Shrink Z.

#[export] Declare Instance shrinkList {A : Type} `{Shrink A} : Shrink (list A).
#[export] Declare Instance shrinkPair {A B} `{Shrink A} `{Shrink B} : Shrink (A * B).
#[export] Declare Instance shrinkOption {A : Type} `{Shrink A} : Shrink (option A).

(* ================================================================= *)
(** ** The [Arbitrary] Typeclass *)

** [Arbitrary] 타입클래스

(** The [Arbitrary] typeclass combines generation and shrinking.

[Arbitrary]는 생성과 축소를 하나의 타입클래스로 묶는다.

    Class Arbitrary (A : Type) `{Gen A} `{Shrink A}.
*)

(* ================================================================= *)
(** ** The Generator Typeclass Hierarchy *)

** 생성기 타입클래스의 계층 구조

(**
                            GenSized
                               |
                               |
                              Gen   Shrink
                                \    /
                                 \  /
                               Arbitrary
*)

(** If a type has a [Gen] and a [Shrink] instance, it automatically gets
    an [Arbitrary] one. *)

어떤 타입에 [Gen]과 [Shrink] 인스턴스가 있으면 [Arbitrary] 인스턴스도 자동으로 얻는다.
#[export] Declare Instance ArbitraryOfGenShrink :
  forall {A} `{Gen A} `{Shrink A}, Arbitrary A.

(* ################################################################# *)
-/

instance : GenSized Int := ⟨fun n => chooseInt (-Int.ofNat n) (Int.ofNat n)⟩

instance [Gen α] : Gen (Option α) :=
  ⟨oneOf (pure none) [pure none, some <$> Gen.arbitrary]⟩

instance [Gen α] [Gen β] : Gen (α × β) where
  arbitrary := do pure (← Gen.arbitrary, ← Gen.arbitrary)

class GenSizedSuchThat (α : Type) (p : α → Prop) where
  arbitrarySizeST : Nat → G (Option α)
class GenSuchThat (α : Type) (p : α → Prop) where
  arbitraryST : G (Option α)
instance [GenSizedSuchThat α p] : GenSuchThat α p :=
  ⟨sized (GenSizedSuchThat.arbitrarySizeST (p := p))⟩

class Shrink (α : Type) where
  shrink : α → List α
instance : Shrink Bool := ⟨fun b => if b then [false] else []⟩
instance : Shrink Nat := ⟨fun n => if n = 0 then [] else [0, n / 2]⟩
instance [Shrink α] : Shrink (Option α) where
  shrink
    | none => []
    | some a => none :: (Shrink.shrink a).map some

instance : Shrink Int := ⟨fun n => if n = 0 then [] else [0, n / 2]⟩

def shrinkList (s : α → List α) : List α → List (List α)
  | [] => []
  | x :: xs => [xs] ++ (s x).map (fun y => y :: xs) ++ (shrinkList s xs).map (x :: ·)

instance [Shrink α] : Shrink (List α) := ⟨shrinkList Shrink.shrink⟩
instance [Shrink α] [Shrink β] : Shrink (α × β) where
  shrink p := (Shrink.shrink p.1).map (fun x => (x, p.2)) ++
              (Shrink.shrink p.2).map (fun y => (p.1, y))

class Arbitrary (α : Type) extends Gen α, Shrink α

def arbitraryOfGenShrink [g : Gen α] [s : Shrink α] : Arbitrary α :=
  { toGen := g, toShrink := s }

/-
(** * Checkers *)

* 검사기

(* ================================================================= *)
(** ** Basic Definitions *)

** 기본 정의

(** [Checker] is the opaque type of QuickChick properties. *)

[Checker]는 QuickChick이 검사할 속성을 나타내는 불투명 타입이다.
Parameter Checker : Type.

(** The [Checkable] class indicates we can check a type A.

[Checkable] 클래스는 타입 A의 값을 검사할 수 있음을 나타낸다.

    Class Checkable (A : Type) : Type :=
      {
        checker : A -> Checker
      }.
*)

(** Boolean checkers always pass or always fail. *)

불리언 검사기는 주어진 값에 따라 항상 성공하거나 항상 실패한다.
#[export] Declare Instance testBool : Checkable bool.

(** The unit checker is always discarded (that is, it represents a
    useless test).  It is used, for example, in the implementation of
    the "implication [Checker]" combinator [==>]. *)

unit 검사기는 언제나 폐기된다. 즉, 검사할 내용이 없는 경우를 나타낸다. 예를 들어 함의를 표현하는
[Checker] 조합기 [==>]의 구현에서 쓴다.
#[export] Declare Instance testUnit : Checkable unit.

(** Given a generator for showable [A]s, construct a [Checker]. *)

출력할 수 있는 [A] 값의 생성기를 받아 [Checker]를 구성한다.
Parameter forAll :
  forall {A prop : Type} `{Checkable prop} `{Show A}
         (gen : G A)  (pf : A -> prop), Checker.

(** A variant of [forAll] that provides evidence that the generated
    values are members of the semantics of the generator. (Such evidence
    can be useful when constructing dependently typed data, such as
    bounded integers.) *)

[forAll]의 변형으로, 생성된 값이 해당 생성기가 낼 수 있는 결과 집합에 속한다는 증거도 제공한다.
범위가 제한된 정수처럼 의존 타입을 가진 값을 만들 때 이 증거가 유용하다.
Parameter forAllProof :
  forall {A prop : Type} `{Checkable prop} `{Show A}
         (gen : G A)  (pf : forall (x : A), semGen gen x -> prop), Checker.

(** Given a generator and a shrinker for showable [A]s, construct a
    [Checker]. *)

출력할 수 있는 [A] 값의 생성기와 축소기를 받아 [Checker]를 구성한다.
Parameter forAllShrink :
  forall {A prop : Type} `{Checkable prop} `{Show A}
         (gen : G A) (shrinker : A -> list A) (pf : A -> prop), Checker.

(** Lift ([Show], [Gen], [Shrink]) instances for [A]
    to a [Checker] for functions [A] -> prop.  This is what makes it
    possible to write (for some example property [foo := fun x => x >?
    0], say) [QuickChick foo] instead of [QuickChick (forAllShrink
    arbitrary shrink foo)]. *)

[A]의 [Show], [Gen], [Shrink] 인스턴스로 함수 [A] -> prop의 [Checker]를 구성한다. 따라서 가령
[foo := fun x => x >? 0]에 대해 [QuickChick (forAllShrink arbitrary shrink foo)] 대신
[QuickChick foo]라고 쓸 수 있다.
#[export] Declare Instance testFun :
  forall {A prop : Type} `{Show A} `{Arbitrary A} `{Checkable prop},
    Checkable (A -> prop).

(** Lift products similarly. *)

의존 곱도 같은 방식으로 검사기로 올린다.
#[export] Declare Instance testProd :
  forall {A : Type} {prop : A -> Type} `{Show A} `{Arbitrary A}
         `{forall x : A, Checkable (prop x)},
    Checkable (forall (x : A), prop x).

(** Lift polymorphic functions by instantiating to 'nat'. :-) *)

다형 함수는 타입 인자에 'nat'를 대입해 검사기로 올린다.
#[export] Declare Instance testPolyFun :
  forall {prop : Type -> Type} `{Checkable (prop nat)},
    Checkable (forall T, prop T).

(* ================================================================= *)
-/

inductive Outcome where
  | pass | fail | discard
  deriving DecidableEq, Repr

structure Result where
  outcome : Outcome
  arguments : List String := []
  labels : List String := []
  failureTag : Option String := none
  expectsFailure : Bool := false
  deriving Repr

abbrev Checker := G Result

class Checkable (α : Type) where
  checker : α → Checker

instance : Checkable Bool :=
  ⟨fun b => pure { outcome := if b then .pass else .fail }⟩
instance : Checkable Checker := ⟨id⟩
instance : Checkable Unit := ⟨fun _ => pure { outcome := .discard }⟩

def forAll [Repr α] [Checkable β] (g : G α) (property : α → β) : Checker := do
  let x ← g
  let r ← Checkable.checker (property x)
  return { r with arguments := reprStr x :: r.arguments }

def forAllProof [Repr α] [Checkable β] (g : G α)
    (property : (x : α) → semGen g x → β) : Checker := ⟨fun size seed =>
  let (a, b) := RandomGen.split seed
  let x := g.run size a
  let r := (Checkable.checker (property x ⟨size, a, rfl⟩)).run size b
  { r with arguments := reprStr x :: r.arguments }⟩

def whenFail [Checkable α] (str : String) (value : α) : Checker := do
  let r ← Checkable.checker value
  if r.outcome = .fail then return { r with arguments := str :: r.arguments }
  return r

def forAllShrink [Repr α] [Checkable β] (g : G α) (shrink : α → List α)
    (property : α → β) (maxShrinks : Nat := 1000) : Checker := ⟨fun size seed =>
  let (genSeed, testSeed) := RandomGen.split seed
  let x := g.run size genSeed
  let run (a : α) := (Checkable.checker (property a)).run size testSeed
  let first := run x
  let rec minimize : Nat → α → Result → Result
    | 0, bad, r => { r with arguments := reprStr bad :: r.arguments }
    | n+1, bad, r =>
      let smaller := (shrink bad).findSome? fun a =>
        let next := run a
        if next.outcome = .fail ∧ next.failureTag = r.failureTag then some (a,next) else none
      match smaller with
      | some (a,next) => minimize n a next
      | none => { r with arguments := reprStr bad :: r.arguments }
  if first.outcome = .fail then minimize maxShrinks x first else first⟩

def collect [Repr α] [Checkable β] (label : α) (property : β) : Checker := do
  let r ← Checkable.checker property
  return { r with labels := reprStr label :: r.labels }

def tag [Checkable α] (name : String) (property : α) : Checker := do
  let r ← Checkable.checker property
  return { r with failureTag := some name }

def expectFailure [Checkable α] (property : α) : Checker := do
  let r ← Checkable.checker property
  return { r with expectsFailure := true }

def conjoin : List Checker → Checker
  | [] => pure { outcome := .pass }
  | c :: cs => do
    let r ← c
    if r.outcome = .fail then return r
    let tail ← conjoin cs
    if tail.outcome = .pass then return { r with labels := r.labels ++ tail.labels }
    return tail

def disjoin : List Checker → Checker
  | [] => pure { outcome := .fail }
  | c :: cs => do
    let r ← c
    if r.outcome = .pass then return r
    let tail ← disjoin cs
    if tail.outcome = .fail then return r
    return tail

instance [Repr α] [Gen α] [Shrink α] [Checkable β] : Checkable (α → β) :=
  ⟨fun property => forAllShrink Gen.arbitrary Shrink.shrink property⟩

def checkDecidable (p : Prop) [Decidable p] : Checker := Checkable.checker (decide p)

def checkDependent [Gen α] [Repr α] {β : α → Type} [∀ a, Checkable (β a)]
    (f : ∀ a, β a) : Checker := do
  let x ← (Gen.arbitrary : G α)
  let r ← Checkable.checker (f x)
  return { r with arguments := reprStr x :: r.arguments }

def checkPolymorphic {p : Type → Type} [Checkable (p Nat)] (f : ∀ α, p α) : Checker :=
  Checkable.checker (f Nat)

def implication (condition : Bool) (property : Checker) : Checker :=
  if condition then property else pure { outcome := .discard }

/-
(** ** Checker Combinators *)

** 검사기 조합기

(** Print a specific string if the property fails. *)

속성 검사에 실패하면 지정된 문자열을 출력한다.
Parameter whenFail :
  forall {prop : Type} `{Checkable prop} (str : string), prop -> Checker.

(** Record an expectation that a property should fail, i.e.
    the property will fail if all the tests succeed. *)

속성이 실패할 것으로 예상한다고 기록한다. 모든 테스트가 성공하면 오히려 검사 결과가 실패가 된다.
Parameter expectFailure :
  forall {prop: Type} `{Checkable prop} (p: prop), Checker.

(** Collect statistics across all tests. *)

전체 테스트에서 통계를 수집한다.
Parameter collect :
  forall {A prop : Type} `{Show A} `{Checkable prop} (x : A),
    prop -> Checker.

(** Set the reason for failure.  Will only count shrinks as valid if
    they preserve the tag. *)

실패 사유를 설정한다. 축소 전후에 태그가 같아야 유효한 축소로 인정한다.
Parameter tag :
  forall {prop : Type} `{Checkable prop} (t : string), prop -> Checker.

(** Form the conjunction / disjunction of a list of checkers. *)

검사기 리스트의 논리곱 또는 논리합을 구성한다.
Parameter conjoin : forall (l : list Checker), Checker.
Parameter disjoin : forall (l : list Checker), Checker.

(** Define a checker for a conditional property. Invalid generated
    inputs (ones for which the antecedent fails) are discarded. *)

조건부 속성의 검사기를 정의한다. 생성된 입력이 전건을 만족하지 않으면 폐기한다.
Parameter implication :
  forall {prop : Type} `{Checkable prop} (b : bool) (p : prop), Checker.

(** Notation for implication. Clashes with many other notations in
    other libraries, so it lives in its own module. Note that this
    includes the notations for the generator combinators above
    to avoid needing to import two modules.

함의 표기법은 다른 라이브러리의 표기법들과 충돌해 별도 모듈에 둔다. 모듈 두 개를 가져올 필요가
없도록 앞의 생성기 조합기 표기법도 여기에 포함했다.
 *)
Module QcNotation.
  Export QcDefaultNotation.

  Notation "x ==> y" :=
    (implication x y) (at level 55, right associativity)
    : Checker_scope.
End QcNotation.

(* ################################################################# *)
(** * Decidability *)

* 판정 가능성

(* ================================================================= *)
(** ** The [Dec] Typeclass

** [Dec] 타입클래스

    Decidability typeclass using ssreflect's 'decidable'.

ssreflect의 'decidable'을 사용하는 판정 가능성 타입클래스다.

     Class Dec (P : Prop) : Type := { dec : decidable P }.
*)

(** Decidable properties are Checkable. *)

판정 가능한 속성은 검사할 수 있다.
#[export] Declare Instance testDec {P} `{H : Dec P} : Checkable P.

(** Logic Combinator instances. *)

논리 연산에 대한 인스턴스다.
#[export] Declare Instance Dec_neg {P} {H : Dec P} : Dec (~ P).
#[export] Declare Instance Dec_conj {P Q} {H : Dec P} {I : Dec Q} : Dec (P /\ Q).
#[export] Declare Instance Dec_disj {P Q} {H : Dec P} {I : Dec Q} : Dec (P \/ Q).

(** A convenient notation for coercing a decidable proposition to a [bool]. *)

판정 가능한 명제를 [bool] 값으로 바꾸는 편의 표기법이다.
Notation "P '?'" := (match (@dec P _) with
                     | left _ => true
                     | right _ => false
                     end) (at level 100).

(* ================================================================= *)
(** ** The [Dec_Eq] Typeclass *)

** [Dec_Eq] 타입클래스

(**
     Class Dec_Eq (A : Type) :=
       {
         dec_eq : forall (x y : A), decidable (x = y)
       }.
*)

(** Automation and conversions for Dec. *)

Dec에 관한 자동화와 변환을 다룬다.
#[export] Declare Instance Eq__Dec {A} `{H : Dec_Eq A} (x y : A) : Dec (x = y).

(** Since deciding equalities is a very common requirement in testing,
    QuickChick provides a tactic that can define instances of the form
    [Dec (x = y)].

동등성 판정은 테스트에서 자주 필요하다. QuickChick은 [Dec (x = y)] 형태의 인스턴스를 정의할 수
있는 전술을 제공한다.
*)
(**
     Ltac dec_eq.
*)

(** QuickChick also lifts common decidable instances to the [Dec] typeclass. *)

QuickChick은 흔히 쓰이는 판정 가능성 인스턴스들을 [Dec] 타입클래스의 인스턴스로도 제공한다.
#[export] Declare Instance Dec_eq_bool (x y : bool) : Dec (x = y).
#[export] Declare Instance Dec_eq_nat (m n : nat) : Dec (m = n).
#[export] Declare Instance Dec_eq_opt (A : Type) (m n : option A)
`{_ : forall (x y : A), Dec (x = y)} : Dec (m = n).
#[export] Declare Instance Dec_eq_prod (A B : Type) (m n : A * B)
`{_ : forall (x y : A), Dec (x = y)}
`{_ : forall (x y : B), Dec (x = y)}
: Dec (m = n).
#[export] Declare Instance Dec_eq_list (A : Type) (m n : list A)
`{_ : forall (x y : A), Dec (x = y)} : Dec (m = n).

#[export] Declare Instance Dec_ascii (m n : Ascii.ascii) : Dec (m = n).
#[export] Declare Instance Dec_string (m n : string) : Dec (m = n).

(* ################################################################# *)
(** * Automatic Instance Derivation *)

* 인스턴스 자동 유도

(** QuickChick allows the automatic derivation of typeclass instances
    for simple types:

QuickChick은 단순한 타입의 타입클래스 인스턴스를 자동으로 유도할 수 있다.

       Derive <class> for T.

    Here [<class>] must be one of [GenSized], [Shrink], [Arbitrary],
    or [Show], and [T] must be an inductive defined datatype (think
    Haskell/OCaml).

여기서 [<class>]에는 [GenSized], [Shrink], [Arbitrary], [Show] 중 하나를 쓴다. [T]는 Haskell이나
OCaml에서처럼 귀납적으로 정의한 자료형이어야 한다.

    To derive multiple classes at once, write:

여러 클래스의 인스턴스를 한 번에 유도하려면 다음과 같이 쓴다.

       Derive (<class>,...,<class>) for T.
*)

(** QuickChick also allows for the automatic derivation of generators
    satisfying preconditions in the form of inductive relations:

QuickChick은 귀납적 관계로 표현한 사전조건을 만족하는 생성기도 자동으로 유도할 수 있다.

     Derive ArbitrarySizedSuchThat for (fun x => P x1 ... x .... xn).

    <P> must be an inductively defined relation.
    <x> is the function to be generated.
    <x1...xn> are (implicitly universally quantified) variable names.
*)

(** QuickChick also allows automatic derivations of proofs of
    correctness of its derived generators! For more, look
    at:

자동 유도한 생성기가 정확하다는 증명까지 유도할 수 있다. 자세한 내용은 다음 자료를 참고한다.

    - A paper on deriving QuickChick generators for a large class of

- 폭넓은 종류의 관계에 대해 QuickChick 생성기를 유도하는 방법을 다룬 논문.
      inductive relations.
      {https://lemonidas.github.io/pdf/GeneratingGoodGenerators.pdf}

    - Leo's PhD dissertation.

- Leo의 박사 학위 논문.
      {https://lemonidas.github.io/pdf/Leo-PhD-Thesis.pdf}

    - examples/DependentTest.v

*)

(* ################################################################# *)
(** * Top-level Commands and Settings *)

* 최상위 명령과 설정

(** QuickChick provides a series of toplevel commands to sample
    generators, test properties, and derive useful typeclass
    instances. *)

QuickChick은 생성기를 샘플링하고 속성을 검사하고 타입클래스 인스턴스를 유도하는 최상위 명령을
제공한다.

(** The [Sample] command samples a generator. The argument [g] needs
    to have type [G A] for some showable type [A].

[Sample]은 생성기를 샘플링한다. 인자 [g]의 타입은 출력 가능한 타입 [A]에 대한 [G A]여야 한다.

    Sample g.
*)

(** The main testing command, [QuickChick], runs a test. The argument
    [prop] must belong to a type that is an instance of [Checkable].

테스트를 실행하는 기본 명령은 [QuickChick]이다. 인자 [prop]의 타입에는 [Checkable] 인스턴스가
있어야 한다.

     QuickChick prop.
*)

(** QuickChick uses arguments to customize execution. *)

QuickChick의 실행 방식은 인자로 조정한다.
Record Args :=
  MkArgs
    {
      (* Re-execute a test. *)

이전 테스트를 다시 실행한다.
      (* Default: None *)

기본값은 None이다.
      replay     : option (RandomSeed * nat);
      (* Maximum number of successful tests to run. *)

성공한 테스트를 몇 회까지 실행할지 지정한다.
      (* Default: 10000 *)

기본값은 10000이다.
      maxSuccess : nat;
      (* Maximum number of discards to accept. *)

허용할 테스트 폐기 횟수의 상한이다.
      (* Default: 20000 *)

기본값은 20000이다.
      maxDiscard : nat;
      (* Maximum number of shrinks to perform before terminating. *)

종료하기 전에 수행할 최대 축소 횟수다.
      (* Default : 1000 *)
      maxShrinks : nat;
      (* Maximum size of terms to generate (depth). *)

생성할 항의 최대 크기(깊이)다.
      (* Default : 7 *)
      maxSize    : nat;
      (* Verbosity. Note: Doesn't do much... *)

출력의 상세도를 정한다. 현재는 큰 차이가 없다.
      (* Default true. *)

기본값은 true다.
      chatty     : bool
    }.

(** Instead of record updates, you should overwrite extraction constants.

레코드를 갱신하는 대신 코드 추출에 사용할 상수를 재정의한다.

   Extract Constant defNumTests    => "10000".
   Extract Constant defNumDiscards => "(2 * defNumTests)".
   Extract Constant defNumShrinks  => "1000".
   Extract Constant defSize        => "7".
*)

(* ################################################################# *)
-/

structure Args where
  replay : Option (RandomSeed × Nat) := none
  maxSuccess : Nat := 10000
  maxDiscard : Nat := 20000
  maxShrinks : Nat := 1000
  maxSize : Nat := 7
  chatty : Bool := true

/-
(** * The [quickChick] Command-Line Tool *)

* [quickChick] 명령줄 도구

(** QuickChick comes with a command-line tool that supports:

QuickChick에 포함된 명령줄 도구는 다음 기능을 지원한다.
      - Batch processing, compilation and execution of tests

- 테스트 일괄 처리, 컴파일, 실행
      - Mutation testing

- 변이 테스트
      - Sectioning of tests and mutants

- 테스트와 변이를 섹션별로 묶기

    Comments that begin with an exclamation mark are special to the
    QuickChick command-line tool parser and signify a test, a section,
    or a mutant. *)

느낌표로 시작하는 주석은 QuickChick 명령줄 도구의 파서가 특별하게 처리한다. 이런 주석으로
테스트, 섹션, 변이를 표시한다.

(* ================================================================= *)
(** ** Test Annotations *)

** 테스트 주석

(** A test annotation is just a [QuickChick] command wrapped inside
    a comment with an exclamation mark.

테스트 주석은 느낌표로 시작하는 주석 안에 [QuickChick] 명령을 넣은 것이다.

    (*! QuickChick prop. *)

   Only tests that are annotated this way will be processed. Only property
   names are allowed. *)

이렇게 표시된 테스트만 처리한다. 속성의 이름만 지정할 수 있다.

(* ================================================================= *)
(** ** Mutant Annotations *)

** 변이 주석

(** A mutant annotation consists of 4 components. First an anottation
    that signifies the beginning of the mutant [(*! *)]. That is followed

변이 주석은 네 부분으로 나뉜다. 먼저 변이의 시작을 표시하는 주석 [
    by the actual code. Then, we can include an optional annotation
    (in a comment with double exclamation marks) that corresponds to
    the mutant names. Finally, we can add a list of mutations inside
    normal annotated comments. Each mutant should be able to be
    syntactically substituted in for the normal code.

]을 적고 그 뒤에 실제 코드를 둔다. 필요하면 느낌표 두 개로 시작하는 주석에 변이 이름을 적는다.
마지막으로 일반 주석 표식 안에 변이들을 나열한다. 각 변이 코드는 원래 코드 자리에 그대로 넣어도
문법적으로 성립해야 한다.


    (*! *)
    Normal code

원래 코드
    (*!! mutant-name *)
    (*! mutant 1 *)
    (*! mutant 2 *)
    ... etc ...

그 밖의 변이도 같은 방식으로 추가한다.
*)

(* ================================================================= *)
(** ** Section Annotations *)

** 섹션 주석

(** To organize larger developments better, we can group together
    different tests and mutants in sections. A section annotation is
    a single annotation that defines the beginning of the section
    (which lasts until the next section or the end of the file).

큰 프로젝트에서는 여러 테스트와 변이를 섹션별로 묶어 관리할 수 있다. 섹션은 시작을 표시하는 주석
하나로 선언하며 다음 섹션이 시작되거나 파일이 끝날 때까지 이어진다.

      (*! Section section-name *)

    Optionally, one can include an extends clause

선택적으로 extends 절을 추가할 수 있다.

      (*! Section section-name *)(*! extends other-section-name *)

   This signifies that the section being defined also
   contains all tests and mutants from [other-section-name].

이 절은 지금 정의하는 섹션에 [other-section-name]의 테스트와 변이도 모두 포함한다는 뜻이다.
*)

(* ================================================================= *)
(** ** Command-Line Tool Flags *)

** 명령줄 옵션

(** The QuickChick command line tool can be passed the following options:

QuickChick 명령줄 도구에는 다음 옵션을 줄 수 있다.
    - [-s <section>]: Specify which sections properties and mutants to test

- [-s <section>]: 속성과 변이를 검사할 섹션을 지정한다.
    - [-v]: Verbose mode for debugging

- [-v]: 디버깅을 위한 상세 출력을 켠다.
    - [-failfast]: Stop as soon as a problem is detected

- [-failfast]: 문제를 발견하는 즉시 멈춘다.
    - [-color]: Use colors on an ANSI-compatible terminal

- [-color]: ANSI를 지원하는 터미널에서 색을 사용한다.
    - [-cmd <command>]: What compile command is used to compile the current directory
      if it is not [make]

- [-cmd <command>]: [make] 대신 현재 디렉터리를 컴파일할 명령을 지정한다.
    - [-top <name>]: Specify the name of the top-level logical module. That should
      be the same as the [-Q] or [-R] directive in [_CoqProject] or [Top]
      which is the default

- [-top <name>]: 최상위 논리 모듈의 이름을 지정한다. [_CoqProject]의 [-Q] 또는 [-R] 지시문에
지정한 이름과 같아야 하며 기본값은 [Top]이다.
    - [-ocamlbuild <args>]: Any arguments necessary to pass to ocamlbuild when
      compiling the extracted code (e.g. linked libraries)

- [-ocamlbuild <args>]: 추출한 코드를 컴파일할 때 ocamlbuild에 넘길 인자를 지정한다. 예를 들면
링크할 라이브러리가 있다.
    - [-nobase]: Pass this option to not test the base mutant

- [-nobase]: 변이를 적용하지 않은 기준 코드의 테스트를 건너뛴다.
    - [-m <number>]: Pass this to only test a mutant with a specific id number

- [-m <number>]: 지정한 번호의 변이만 검사한다.
    - [-tag <name>]: Pass this to only test a mutant with a specific tag

- [-tag <name>]: 지정한 태그가 붙은 변이만 검사한다.
    - [-include <name>]: Specify a to include in the compilation

- [-include <name>]: 컴파일에 포함할 대상을 지정한다.
    - [-exclude <names>]: Specify files to be excluded from compilation. Must be the last argument passed.

- [-exclude <names>]: 컴파일에서 제외할 파일을 지정한다. 이 옵션은 마지막 인자로 넘겨야 한다.
*)

End QuickChickSig.

(* 2026-08-24 10:31 *)
-/

inductive RunResult where
  | passed (successes discards : Nat)
  | failed (successes discards : Nat) (counterexample : List String)
  | gaveUp (successes discards : Nat)
  deriving Repr

structure Report where
  result : RunResult
  counts : List (String × Nat)
  deriving Repr

def runReport (args : Args) (seed : RandomSeed) (checker : Checker) : Report :=
  let (initialSeed, startSize) := args.replay.getD (seed, 0)
  let increment (counts : List (String × Nat)) (label : String) :=
    let count := (counts.lookup label).getD 0
    (label, count+1) :: counts.filter (fun p => p.1 != label)
  let rec loop : Nat → RandomSeed → Nat → Nat → Bool → List (String × Nat) → Report
    | 0, _, ok, discarded, _, counts => ⟨.gaveUp ok discarded, counts⟩
    | fuel+1, s, ok, discarded, expected, counts =>
      if ok ≥ args.maxSuccess then
        let result := if expected then RunResult.failed ok discarded ["expected a counterexample"]
                      else .passed ok discarded
        ⟨result, counts⟩
      else if discarded > args.maxDiscard then ⟨.gaveUp ok discarded, counts⟩
      else
        let (current, next) := RandomGen.split s
        let size := (startSize + ok + discarded) % (args.maxSize + 1)
        let r := checker.run size current
        let counts' := r.labels.foldl (fun acc label =>
          increment acc (if r.outcome = .discard then "(Discarded) " ++ label else label)) counts
        match r.outcome with
        | .pass => loop fuel next (ok+1) discarded r.expectsFailure counts'
        | .discard => loop fuel next ok (discarded+1) expected counts'
        | .fail =>
          let result := if r.expectsFailure then RunResult.passed ok discarded
                        else .failed ok discarded r.arguments
          ⟨result, counts'⟩
  loop (args.maxSuccess + args.maxDiscard + 1) initialSeed 0 0 false []

def runChecks (args : Args) (seed : RandomSeed) (checker : Checker) : RunResult :=
  (runReport args seed checker).result

def sample (g : G α) (seed : StdGen) (count : Nat := 11) : List α :=
  let rec loop : Nat → Nat → StdGen → List α
    | 0, _, _ => []
    | n+1, size, s =>
      let (head,tail) := RandomGen.split s
      g.run size head :: loop n (size+1) tail
  loop count 0 seed

/-- Supply a seed to replay a sample or a randomized property check in Lean. -/
-- Lean에서 같은 샘플이나 무작위 속성 검사를 재현하려면 시드를 지정한다.
macro "#sampleQC " generator:term " using " seed:term : command =>
  `(#eval sample $generator (mkStdGen $seed))

macro "#checkQC " property:term " using " seed:term : command =>
  `(#eval runReport {} (mkStdGen $seed) (Checkable.checker $property))

/-- A property-constrained generator can be built from a generator of subtypes.
The proof carried by every generated value establishes soundness at every size
and seed. -/
-- 주어진 성질을 만족하는 값만 생성하려면 그 성질로 정의한 부분타입의 생성기를 사용하면 된다.
-- 생성된 값에는 그 성질의 증명이 함께 들어 있다. 이로써 어떤 크기와 시드를 사용하더라도 생성기가
-- 건전하다는 것을 알 수 있다.
def genSuchThatFromSubtype (p : α → Prop) (generator : Nat → G {x // p x}) :
    GenSizedSuchThat α p where
  arbitrarySizeST n := (fun (x : {v // p v}) => some x.val) <$> generator n

def genST (p : α → Prop) [GenSuchThat α p] : G (Option α) :=
  GenSuchThat.arbitraryST (p := p)

namespace Derivation
open Lean Elab Command

private structure Shape where
  ctor : String
  recursive : List Bool

private def domains : Expr → List Expr
  | .forallE _ type body _ => type :: domains body
  | _ => []

private def emit (source : String) : CommandElabM Unit := do
  match Parser.runParserCategory (← getEnv) `command source with
  | .error msg => throwError "could not parse the generated declaration: {msg}"
  | .ok declaration => elabCommand declaration

private def api := "_root_.SoftwareFoundation.QC.QuickChickInterface."

private def genCase (aux : String) (shape : Shape) : String :=
  let draws := shape.recursive.map fun recursive =>
    if recursive then "(← " ++ aux ++ " n)" else "(← " ++ api ++ "Gen.arbitrary)"
  "(do pure (" ++ String.intercalate " " (shape.ctor :: draws) ++ "))"

private def shrinkCase (aux : String) (shape : Shape) : String :=
  let fields := (List.range shape.recursive.length).map fun n => "f" ++ toString n
  let direct := (fields.zip shape.recursive).filterMap fun (f,r) => if r then some f else none
  let branches := (fields.zip shape.recursive).zipIdx.map fun ((f,r),i) =>
    let rebuilt := fields.zipIdx.map fun (arg,j) => if i = j then "smaller" else arg
    let shrink := if r then aux else api ++ "Shrink.shrink"
    "(" ++ shrink ++ " " ++ f ++ ").map (fun smaller => " ++
      String.intercalate " " (shape.ctor :: rebuilt) ++ ")"
  "| " ++ String.intercalate " " (shape.ctor :: fields) ++ " => " ++
    String.intercalate " ++ " (("[" ++ String.intercalate ", " direct ++ "]") :: branches)

/-- Generate sized generators and structural shrinkers from ordinary inductive
types. Each recursive constructor field must have the declared type itself.
Nonrecursive fields are handled by their own Gen and Shrink instances. -/
-- 일반 귀납 타입의 정의에서 크기를 받는 생성기와 구조적 축소기를 만든다. 재귀 생성자 필드의 타입은
-- 선언하는 타입 자체여야 한다. 비재귀 필드는 각 필드 타입의 Gen 및 Shrink 인스턴스로 처리한다.
elab "deriveQC " typeName:ident : command => do
  let name ← liftCoreM (realizeGlobalConstNoOverloadWithInfo typeName)
  let info ← getConstInfoInduct name
  unless info.numIndices = 0 && info.all.length = 1 do
    throwError "deriveQC requires a non-indexed inductive type outside a mutual group"
  unless (domains info.type).all Expr.isSort do
    throwError "deriveQC expects type parameters"
  let mut shapes : List Shape := []
  for ctor in info.ctors do
    let c ← getConstInfoCtor ctor
    let fields := (domains c.type).drop c.numParams
    let recursive := fields.map fun type => type.getAppFn.constName? == some name
    shapes := shapes ++ [⟨"_root_." ++ ctor.toString, recursive⟩]
  let namespaceName := "_root_." ++ name.toString
  let gen := name.getString! ++ "QCGenerate"
  let shrink := name.getString! ++ "QCShrink"
  let params := (List.range info.numParams).map fun i => "T" ++ toString i
  let target := "(" ++ String.intercalate " " (namespaceName :: params) ++ ")"
  let binders (cls : String) := String.intercalate " " (params.map fun p =>
    "{" ++ p ++ " : Type} [" ++ api ++ cls ++ " " ++ p ++ "]")
  let choices := shapes.map (genCase gen)
  let bases := (shapes.filter fun s => !s.recursive.contains true).map (genCase gen)
  let base :: _ := bases | throwError "deriveQC needs a constructor without recursive fields"
  let choose (gs : List String) := api ++ "oneOf " ++ base ++ " [" ++ String.intercalate ", " gs ++ "]"
  emit ("def " ++ gen ++ " " ++ binders "Gen" ++ " : Nat → " ++ api ++ "G " ++ target ++
    "\n| 0 => " ++ choose bases ++ "\n| n+1 => " ++ choose choices)
  emit ("def " ++ shrink ++ " " ++ binders "Shrink" ++ " : " ++ target ++ " → List " ++ target ++
    "\n" ++ String.intercalate "\n" (shapes.map (shrinkCase shrink)))
  emit ("instance (priority := low) " ++ binders "Gen" ++ " : " ++ api ++ "GenSized " ++ target ++ " := ⟨" ++ gen ++ "⟩")
  emit ("instance (priority := low) " ++ binders "Shrink" ++ " : " ++ api ++ "Shrink " ++ target ++ " := ⟨" ++ shrink ++ "⟩")

end Derivation

end SoftwareFoundation.QC.QuickChickInterface
