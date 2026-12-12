import Std

namespace SoftwareFoundation.QC.Typeclasses

/-
(** * Typeclasses: A Tutorial on Typeclasses in Rocq *)

* Typeclasses: Rocq 타입클래스 입문

From Stdlib Require Import Bool.
From Stdlib Require Import Strings.String.
From Stdlib Require Import Arith.
From Stdlib Require Import Lia.
From Stdlib Require Import List. Import ListNotations.
Local Open Scope string.

(** In real-world programming, it is often necessary to convert
    various kinds of data structures into strings so that they can be
    printed out, written to files, marshalled for sending over the
    network, or whatever.  This can be accomplished by writing string
    converters for each basic type

실제 프로그램에서는 자료구조를 출력하거나 파일에 쓰거나 네트워크로 전송할 형태로 직렬화하기 위해
문자열로 바꿀 때가 많다. 기본 타입마다 문자열 변환 함수를 작성하고

       - [showBool : bool -> string]
       - [showNat : nat -> string]
       - etc.

    plus combinators for structured types like [list] and pairs

[list]나 쌍처럼 구조가 있는 타입에는

       - [showList : {A : Type}
                     (A -> string) -> (list A) -> string]
       - [showPair : {A B : Type}
                     (A -> string) -> (B -> string) -> A * B -> string]

    that take string converters for their element types as arguments.
    Once we've done this, we can build string converters for more
    complex structured types by assembling them from these pieces:

원소 타입의 문자열 변환 함수를 인자로 받는 조합기를 두면 된다. 이렇게 준비한 조각을 조립하면 더
복잡한 자료구조를 위한 문자열 변환 함수도 만들 수 있다.

       - [showListOfPairsOfNats = showList (showPair showNat showNat)]
 *)

(** While this idiom gets the job done, it feels a bit clunky in
    at least two ways.  First, it demands that we give names to all
    these string converters (which must later be remembered!) whereas
    it seems the names could really just be generated in a uniform way
    from the types involved.  Moreover, the definitions of converters
    like [showListOfPairsOfNats] are always derived in a quite
    mechanical way from their types, together with a small collection
    of primitive converters and converter combinators.

이 방식으로도 목적은 달성하지만 적어도 두 가지가 번거롭다. 우선 변환 함수마다 이름을 지어 나중에
기억해야 한다. 관련 타입만 알아도 일관된 방식으로 이름을 정할 수 있을 듯하다. 또
[showListOfPairsOfNats] 같은 변환 함수의 정의는 그 타입과 몇 가지 기본 변환 함수 및 조합기에서
기계적으로 얻을 수 있다.

    The designers of Haskell addressed this clunkiness through
    _typeclasses_, a mechanism by which the typechecker is instructed
    to automatically construct "type-driven" functions
    [Wadler and Blott 1989] (in Bib.v). (Readers not already familiar with
    typeclasses should note that, although the word sounds a bit like
    "classes" from object-oriented programming, this apparent connection
    is rather misleading.  A better analogy is actually with _interfaces_
    from languages like Java.  But best of all is to set aside
    object-oriented preconceptions and try to approach typeclasses
    with an empty mind!)

Haskell 설계자들은 타입클래스로 이 불편을 해결했다. 타입 검사기가 타입을 따라 함수를 자동으로
구성하도록 하는 방식이다(Bib.v의 [Wadler and Blott 1989]). 처음 접한다면 ‘클래스’라는 말 때문에
객체 지향 프로그래밍을 떠올릴 수 있지만 오해하기 쉽다. 굳이 비유하면 Java 같은 언어의
인터페이스가 더 가깝다. 가장 좋은 방법은 객체 지향에 관한 선입견을 잠시 내려놓는 것이다.

    Many other modern language designs have followed Haskell's lead,
    and Rocq is no exception.  However, because Rocq's type system is so
    much richer than that of Haskell, and because typeclasses in Rocq
    are used to automatically construct not only programs but also
    proofs, Rocq's presentation of typeclasses is quite a bit less
    "transparent": to use typeclasses effectively, one must have a
    fairly detailed understanding of how they are implemented.  Rocq
    typeclasses are a power tool: they can make complex developments
    much more elegant and easy to manage when used properly, and they
    can cause a great deal of trouble when things go wrong!

오늘날 많은 언어가 Haskell의 뒤를 따랐고 Rocq도 마찬가지다. 하지만 Rocq의 타입 시스템은
Haskell보다 훨씬 풍부하고 타입클래스로 프로그램 외에 증명도 자동 구성한다. 그래서 Rocq의
타입클래스는 내부 동작이 덜 ‘투명하다’. 제대로 활용하려면 구현 방식을 제법 자세히 알아야 한다.
잘 쓰면 복잡한 코드를 간결하게 관리할 수 있지만, 일이 어긋나면 원인을 찾느라 애를 먹기도 한다.

    This tutorial introduces the core features of Rocq's typeclasses,
    explains how they are implemented, surveys some useful typeclasses
    that can be found in Rocq's standard library and other contributed
    libraries, and collects some advice about the pragmatics of using
    typeclasses. *)

이 장에서는 Rocq 타입클래스의 핵심 기능과 구현 원리를 설명한다. 표준 라이브러리와 외부
라이브러리의 유용한 타입클래스를 살펴보고 실제 사용에 관한 조언도 소개한다.

(* ################################################################# *)
(** * Basics *)

* 기초

(* ================================================================= *)
(** ** Classes and Instances *)

** 클래스와 인스턴스

(** To automate converting various kinds of data into strings, we
    begin by defining a typeclass called [Show]. *)

여러 종류의 데이터를 문자열로 바꾸는 작업을 자동화하기 위해 먼저 [Show] 타입클래스를 정의한다.

Class Show A : Type :=
  {
    show : A -> string
  }.

-/

class Show (α : Type) where
  render : α → String

/-
(** The [Show] typeclass can be thought of as "classifying" types
    whose values can be converted to strings -- that is, types [A]
    such that we can define a function [show] of type [A -> string].

[Show]는 값을 문자열로 변환할 수 있는 타입을 모아 둔 클래스라고 볼 수 있다. 즉, [A -> string]
타입의 [show] 함수를 정의할 수 있는 타입 [A]가 이 클래스에 속한다.

    We can declare that [bool] is such a type by giving an [Instance]
    declaration that witnesses this function: *)

[bool]에도 그런 함수가 있음을 [Instance] 선언으로 보일 수 있다.

#[export] Instance showBool : Show bool :=
  {
    show := fun b:bool => if b then "true" else "false"
  }.

(** Here, the [export] pragma instructs Rocq to export this instance

여기서 [export] 지시문은 Rocq에 이 인스턴스를 내보내라고 지시한다.
-/

instance : Show Bool := ⟨fun b => if b then "true" else "false"⟩

/-
    whenever this module is loaded. Other options are [local] (which
    never exports the instance), and [global] (which always does). *)

이 모듈을 불러올 때마다 적용된다. 인스턴스를 내보내지 않는 [local]과 항상 내보내는 [global]도
사용할 수 있다.

Compute (show true).

(** Other types can similarly be equipped with [Show] instances --
    including, of course, new types that we define. *)

이와 같이 다른 타입에도 [Show] 인스턴스를 줄 수 있다. 직접 정의한 새 타입도 마찬가지다.

Inductive primary := Red | Green | Blue.

#[export] Instance showPrimary : Show primary :=
  {
    show :=
      fun c:primary =>
        match c with
        | Red => "Red"
        | Green => "Green"
        | Blue => "Blue"
        end
  }.

-/

inductive Primary where
  | red | green | blue
  deriving DecidableEq

instance : Show Primary where
  render
    | .red => "Red"
    | .green => "Green"
    | .blue => "Blue"

/-
Compute (show Green).

(** The [show] function is sometimes said to be _overloaded_, since it
    can be applied to arguments of many types, with potentially
    radically different behavior depending on the type of its
    argument. *)

[show]는 여러 타입의 인자를 받고 인자 타입에 따라 전혀 다르게 동작하기도 하므로 ‘오버로딩된’
함수라고 한다.

(** Converting natural numbers to strings is conceptually similar,
    though it requires a tiny bit of programming: *)

자연수를 문자열로 바꾸는 방법도 개념은 같지만 이번에는 코드를 조금 작성해야 한다.

Fixpoint string_of_nat_aux (time n : nat) (acc : string) : string :=
  let d := match n mod 10 with
           | 0 => "0" | 1 => "1" | 2 => "2" | 3 => "3" | 4 => "4" | 5 => "5"
           | 6 => "6" | 7 => "7" | 8 => "8" | _ => "9"
           end in
  let acc' := d ++ acc in
  match time with
    | 0 => acc'
    | S time' =>
      match n / 10 with
        | 0 => acc'
        | n' => string_of_nat_aux time' n' acc'
      end
  end.

Definition string_of_nat (n : nat) : string :=
  string_of_nat_aux n n "".

#[export] Instance showNat : Show nat :=
  {
    show := string_of_nat
  }.

Compute (show 42).

-/

def stringOfNatAux : Nat → Nat → String → String
  | 0, n, acc => toString (n % 10) ++ acc
  | fuel+1, n, acc =>
    let acc' := toString (n % 10) ++ acc
    if n / 10 = 0 then acc' else stringOfNatAux fuel (n / 10) acc'

def stringOfNat (n : Nat) := stringOfNatAux n n ""
instance : Show Nat := ⟨stringOfNat⟩

/-
(** **** Exercise: 1 star, standard (showNatBool)

**** 연습문제: 별 1개, 표준 (showNatBool)

    Write a [Show] instance for pairs of a nat and a bool. *)

nat와 bool의 쌍을 위한 [Show] 인스턴스를 작성해 보자.

(* FILL IN HERE

    [] *)

-/

def showNatBool : Show (Nat × Bool) := by sorry

/-
(** Next, we can define functions that use the overloaded function
    [show] like this: *)

이제 오버로딩된 [show]를 사용하는 함수를 다음과 같이 정의할 수 있다.

Definition showOne {A : Type} `{Show A} (a : A) : string :=
  "The value is " ++ show a.

Compute (showOne true).
Compute (showOne 42).

(** The parameter [`{Show A}] is a _class constraint_, which states
    that the function [showOne] is expected to be applied only to
    types [A] that belong to the [Show] class.

매개변수 [`{Show A}]는 클래스 제약이다. [showOne]을 [Show] 클래스에 속하는 타입 [A]의 값에만
적용할 수 있다는 뜻이다.

    Concretely, this constraint should be thought of as an extra
    parameter to [showOne] supplying _evidence_ that [A] is an
    instance of [Show] -- i.e., it is essentially just a [show]
    function for [A], which is implicitly invoked by the expression
    [show a]. *)

구체적으로 이 제약은 [A]가 [Show]의 인스턴스라는 증거를 전달하는 [showOne]의 추가 매개변수다.
사실상 [A]의 [show] 함수이며, [show a]를 쓸 때 이 함수가 암묵적으로 호출된다.

(** More interestingly, a single function can come with multiple class
    constraints: *)

한 함수에 클래스 제약이 여러 개 있을 수도 있다.

Definition showTwo {A B : Type}
           `{Show A} `{Show B} (a : A) (b : B) : string :=
  "First is " ++ show a ++ " and second is " ++ show b.

-/

def showOne [Show α] (a : α) := "The value is " ++ Show.render a
def showTwo [Show α] [Show β] (a : α) (b : β) :=
  "First is " ++ Show.render a ++ " and second is " ++ Show.render b

/-
Compute (showTwo true 42).
Compute (showTwo Red Green).

(** In the body of [showTwo], the type of the argument to each
    instance of [show] determines which of the implicitly supplied
    show functions (for [A] or [B]) gets invoked. *)

[showTwo] 본문에서는 각 [show]에 전달한 인자의 타입에 따라 [A]용과 [B]용 중 어떤 show 함수를
암묵적으로 호출할지가 정해진다.

(** **** Exercise: 1 star, standard (missingConstraint)

**** 연습문제: 별 1개, 표준 (missingConstraint)

    What happens if we forget the class constraints in the definitions
    of [showOne] or [showTwo]?  Try deleting them and see what
    happens.

[showOne]이나 [showTwo] 정의에서 클래스 제약을 빠뜨리면 어떻게 될까? 직접 지워 보고 결과를
확인해 보자.

    [] *)

(** Of course, [Show] is not the only interesting typeclass.  There
    are many other situations where it is useful to be able to
    choose (and construct) specific functions depending on the type of
    an argument that is supplied to a generic function like [show].
    Another typical example is equality checkers. *)

타입클래스는 [Show] 외에도 여러 곳에서 유용하다. [show] 같은 범용 함수에 전달한 인자의 타입에
따라 특정 함수를 고르거나 구성해야 할 때가 많다. 동등성 검사기가 또 하나의 대표적인 예다.

(** Here is another basic example of typeclasses: a class [Eq]
    describing types with a (boolean) test for equality. *)

다음은 동등성을 불리언으로 검사할 수 있는 타입을 나타내는 기본 타입클래스 [Eq]다.

Class Eq A :=
  {
    eqb: A -> A -> bool;
  }.

Notation "x =? y" := (eqb x y) (at level 70).

(** And here are some basic instances: *)

기본 인스턴스는 다음과 같다.

#[export] Instance eqBool : Eq bool :=
  {
    eqb := fun (b c : bool) =>
       match b, c with
         | true, true => true
         | true, false => false
         | false, true => false
         | false, false => true
       end
  }.

#[export] Instance eqNat : Eq nat :=
  {
    eqb := Nat.eqb
  }.

(** One possible confusion should be addressed here: Why should we
    need to define a typeclass for boolean equality when Rocq's
    _propositional_ equality ([x = y]) is completely generic?  The
    answer is that, while it makes sense to _claim_ that two values
    [x] and [y] are equal no matter what their type is, it is not
    possible to write a decidable equality _checker_ for arbitrary
    types.  In particular, equality at types like [nat->nat] is
    undecidable. *)

Rocq의 명제적 동등성 [x = y]는 모든 타입에서 쓸 수 있는데 불리언 동등성에 왜 타입클래스가 따로
필요할까? [x]와 [y]가 같다고 주장하는 것은 두 값의 타입이 무엇이든 가능하지만, 모든 타입에 대해
동등성을 판정하는 검사기를 작성할 수는 없다. 특히 [nat->nat] 같은 함수 타입의 동등성은 판정할 수
없다.
-/

class EqTest (α : Type) where
  eqb : α → α → Bool

instance : EqTest Nat := ⟨(· == ·)⟩
instance : EqTest Bool := ⟨(· == ·)⟩
instance : EqTest Primary := ⟨fun x y => decide (x = y)⟩

/-

(** **** Exercise: 3 stars, standard, optional (boolArrowBool)

**** 연습문제: 별 3개, 표준, 선택 (boolArrowBool)

    There are some function types, like [bool->bool], for which
    checking equality makes perfect sense.  Write an [Eq] instance for
    this type. *)

[bool->bool]처럼 동등성을 검사할 수 있는 함수 타입도 있다. 이 타입을 위한 [Eq] 인스턴스를 작성해
보자.

(* FILL IN HERE

    [] *)

(* ================================================================= *)
-/

def boolArrowBool : EqTest (Bool → Bool) := by sorry

/-
(** ** Parameterized Instances: New Typeclasses from Old *)

** 매개변수화한 인스턴스: 기존 타입클래스로 새 인스턴스 만들기

(** What about a [Show] instance for pairs? *)

쌍의 [Show] 인스턴스는 어떻게 만들까?

(** Since we can have pairs of any types, we'll want to parameterize
    our [Show] instance by two types.  Moreover, we'll need to
    constrain both of these types to be instances of [Show]. *)

어떤 두 타입의 값이라도 쌍으로 묶을 수 있으므로 [Show] 인스턴스는 두 타입을 매개변수로 받아야
한다. 두 타입 모두 [Show]의 인스턴스여야 한다는 제약도 필요하다.

#[export] Instance showPair {A B : Type} `{Show A} `{Show B} : Show (A * B) :=
  {
    show p :=
      let (a,b) := p in
        "(" ++ show a ++ "," ++  show b ++ ")"
  }.

Compute (show (true,42)).

(** Similarly, here is an [Eq] instance for pairs... *)

마찬가지로 쌍의 [Eq] 인스턴스는 다음과 같다.

#[export] Instance eqPair {A B : Type} `{Eq A} `{Eq B} : Eq (A * B) :=
  {
    eqb p1 p2 :=
      let (p1a,p1b) := p1 in
      let (p2a,p2b) := p2 in
      andb (p1a =? p2a) (p1b =? p2b)
  }.

(** ...and here is [Show] for lists: *)

리스트의 [Show] 인스턴스도 정의할 수 있다.

Fixpoint showListAux {A : Type} (s : A -> string) (l : list A) : string :=
  match l with
    | nil => ""
    | cons h nil => s h
    | cons h t => append (append (s h) ", ") (showListAux s t)
  end.

#[export] Instance showList {A : Type} `{Show A} : Show (list A) :=
  {
    show l := append "[" (append (showListAux show l) "]")
  }.

-/

instance [Show α] [Show β] : Show (α × β) where
  render p := "(" ++ Show.render p.1 ++ "," ++ Show.render p.2 ++ ")"

instance [EqTest α] [EqTest β] : EqTest (α × β) where
  eqb p q := EqTest.eqb p.1 q.1 && EqTest.eqb p.2 q.2

instance [Show α] : Show (List α) where
  render xs := "[" ++ String.intercalate ", " (xs.map Show.render) ++ "]"

/-
(** **** Exercise: 3 stars, standard (eqEx)

**** 연습문제: 별 3개, 표준 (eqEx)

    Write an [Eq] instance for lists and [Show] and [Eq] instances for
    the [option] type constructor. *)

리스트의 [Eq] 인스턴스와 [option] 타입 생성자의 [Show], [Eq] 인스턴스를 작성해 보자.

(* FILL IN HERE

    [] *)

(** **** Exercise: 3 stars, standard, optional (boolArrowA)

**** 연습문제: 별 3개, 표준, 선택 (boolArrowA)

    Generalize your solution to the [boolArrowBool] exercise to build
    an equality instance for any type of the form [bool->A], where [A]
    itself is an [Eq] type.  Show that it works for [bool->bool->nat]. *)

[boolArrowBool]의 풀이를 일반화해 [A]에 [Eq] 인스턴스가 있을 때 모든 [bool->A] 타입의 동등성
인스턴스를 만들자. [bool->bool->nat]에서도 동작함을 보여 보자.

(* FILL IN HERE

    [] *)

(* ================================================================= *)
-/

def eqList [EqTest α] : EqTest (List α) := by sorry
def showOption [Show α] : Show (Option α) := by sorry
def eqOption [EqTest α] : EqTest (Option α) := by sorry
def boolArrowA [EqTest α] : EqTest (Bool → α) := by sorry

/-
(** ** Class Hierarchies *)

** 클래스 계층

(** We often want to organize typeclasses into hierarchies.  For
    example, we might want a typeclass [Ord] for "ordered types" that
    support both equality and a less-or-equal comparison operator. *)

타입클래스를 계층으로 묶고 싶을 때가 많다. 예를 들어 동등성 검사와 ‘작거나 같다’ 비교를 모두
지원하는 순서 타입을 위해 [Ord]를 정의할 수 있다.

(** A possible (but bad) way to do this is to define a new class with
    two associated functions: *)

한 가지 방법은 두 연산을 모두 포함하는 새 클래스를 만드는 것이다. 하지만 좋은 방법은 아니다.

Class OrdBad A :=
  {
    eqbad : A -> A -> bool;
    lebad : A -> A -> bool
  }.

(** The reason this is bad is because we now need to use a new
    equality operator ([eqbad]) if we want to test for equality on
    ordered values. *)

이렇게 하면 순서가 있는 값의 동등성을 검사하는 데 새 연산자 [eqbad]를 따로 써야 하기 때문이다.

Definition lt {A: Type} `{Eq A} `{OrdBad A} (x y : A) : bool :=
  andb (lebad x y) (negb (eqbad x y)).

(** A much better way is to parameterize the definition of [Ord] on an
    [Eq] class constraint: *)

더 나은 방법은 [Eq] 클래스 제약을 매개변수로 받아 [Ord]를 정의하는 것이다.

Class Ord A `{Eq A} : Type :=
  {
    le : A -> A -> bool
  }.

Notation "x <=? y" := (le x y) (at level 70).

Check Ord.

(** (The old class [Eq] is sometimes called a "superclass" of [Ord],
    but, again, this terminology is potentially confusing: Try to
    avoid thinking about analogies with object-oriented
    programming!) *)

기존 [Eq]를 [Ord]의 ‘상위 클래스’라고도 하지만 이 말도 오해를 부를 수 있다. 객체 지향
프로그래밍과의 비유에 얽매이지 말자.

(** When we define instances of [Ord], we just have to implement the
    [le] operation. *)

[Ord] 인스턴스를 정의할 때는 [le] 연산만 구현하면 된다.

#[export] Instance natOrd : Ord nat :=
  {
    le := Nat.leb
  }.

(** Functions expecting to be instantiated with an instance of [Ord]
    now have two class constraints, one witnessing that they have an
    associated [eqb] operation, and one for [le]. *)

[Ord] 인스턴스를 사용할 함수에는 이제 클래스 제약이 둘 붙는다. 하나는 [eqb] 연산이 있다는
증거이고, 다른 하나는 [le]가 있다는 증거다.

Definition max {A: Type} `{Eq A} `{Ord A} (x y : A) : A :=
  if le x y then y else x.

-/

class OrdBad (α : Type) where
  eqbad : α → α → Bool
  lebad : α → α → Bool

def lt [OrdBad α] (x y : α) := OrdBad.lebad x y && !OrdBad.eqbad x y

class OrderTest (α : Type) [EqTest α] where
  le : α → α → Bool

instance : OrderTest Nat := ⟨fun x y => decide (x ≤ y)⟩
def maximum [EqTest α] [OrderTest α] (x y : α) :=
  if OrderTest.le x y then y else x

/-
(** **** Exercise: 1 star, standard (missingConstraintAgain)

**** 연습문제: 별 1개, 표준 (missingConstraintAgain)

    What does Rocq say if the [Ord] class constraint is left out of the
    definition of [max]?  What about the [Eq] class constraint?

[max]의 정의에서 [Ord] 제약을 빼면 Rocq은 어떤 메시지를 내는가? [Eq] 제약을 빼면 어떻게 될까?

    [] *)

(** **** Exercise: 3 stars, standard (ordMisc)

**** 연습문제: 별 3개, 표준 (ordMisc)

    Define [Ord] instances for options and pairs. *)

옵션과 쌍의 [Ord] 인스턴스를 정의해 보자.

(* FILL IN HERE

    [] *)

(** **** Exercise: 3 stars, standard (ordList)

**** 연습문제: 별 3개, 표준 (ordList)

    For a little more practice, define an [Ord] instance for lists. *)

연습 삼아 리스트의 [Ord] 인스턴스도 정의해 보자.

(* FILL IN HERE

    [] *)

(* ################################################################# *)
(** * How It Works *)

* 동작 원리

(** Typeclasses in Rocq are a powerful tool, but the expressiveness of
    the Rocq logic makes it hard to implement sanity checks like
    Haskell's "overlapping instances" detector.

Rocq의 타입클래스는 강력하지만, Rocq 논리의 표현력이 높아 Haskell의 ‘인스턴스 중첩’ 탐지기 같은
검사를 구현하기는 어렵다.

    As a result, using Rocq's typeclasses effectively -- and figuring
    out what is wrong when things don't work -- requires a clear
    understanding of the underlying mechanisms. *)

따라서 타입클래스를 효과적으로 쓰고 문제가 생겼을 때 원인을 찾으려면 내부 동작을 정확히 이해해야
한다.

(* ================================================================= *)
(** ** Implicit Generalization *)

** 암묵적 일반화

(** The first thing to understand is exactly what the "backtick"
    notation means in declarations of classes, instances, and
    functions using typeclasses.  This is actually a quite generic
    mechanism, called _implicit generalization_, that was added to Rocq
    to support typeclasses but that can also be used to good effect
    elsewhere.

먼저 클래스, 인스턴스, 타입클래스를 쓰는 함수의 선언에서 백틱이 정확히 무슨 뜻인지 알아보자.
이는 타입클래스를 지원하려고 Rocq에 추가한 ‘암묵적 일반화’라는 범용 기능으로, 다른 곳에서도
유용하다.

    The basic idea is that unbound variables mentioned in bindings
    marked with [`] are automatically bound in front of the binding
    where they occur. *)

기본 원리는 [`] 표시가 붙은 바인딩에서 아직 묶이지 않은 변수가 나타나면 그 바인딩 앞에 변수의
바인딩을 자동으로 추가하는 것이다.

(** To enable this behavior for a particular variable, say [A], we
    first declare [A] to be implicitly generalizable: *)

특정 변수, 예를 들어 [A]에 이 기능을 적용하려면 먼저 [A]를 암묵적으로 일반화할 수 있다고
선언한다.

Generalizable Variables A.

(** By default, Rocq only implicitly generalizes variables declared in
    this way, to avoid puzzling behavior in case of typos.  There is
    also a [Generalize Variables All] command, but it's probably not a
    good idea to use it! *)

Rocq은 오타로 인한 예상 밖의 동작을 막기 위해 기본적으로 이렇게 선언한 변수만 암묵적으로
일반화한다. [Generalize Variables All] 명령도 있지만 권장하기는 어렵다.

(** Now, for example, we can shorten the declaration of the [showOne]
    function by omitting the binding for [A] at the front. *)

이제 예를 들어 맨 앞의 [A] 바인딩을 빼서 [showOne] 선언을 줄일 수 있다.

Definition showOne1 `{Show A} (a : A) : string :=
  "The value is " ++ show a.

(** Rocq will notice that the occurrence of [A] inside the [`{...}] is
    unbound and automatically insert the binding that we wrote
    explicitly before. *)

Rocq은 [`{...}] 속의 [A]가 묶이지 않았음을 알아보고 앞에서 직접 적었던 바인딩을 자동으로 넣는다.

Print showOne1.
(* ==>
    showOne1 =
      fun (A : Type) (H : Show A) (a : A) => "The value is " ++ show a
           : forall A : Type, Show A -> A -> string

    Arguments A, H are implicit and maximally inserted
*)

(** The "implicit and maximally generalized" annotation on the last
    line means that the automatically inserted bindings are treated as
    if they had been written with [{...}], rather than [(...)].  The
    "implicit" part means that the type argument [A] and the [Show]
    witness [H] are usually expected to be left implicit: whenever we
    write [showOne1], Rocq will automatically insert two unification
    variables as the first two arguments.  This automatic insertion
    can be disabled by writing [@], so a bare occurrence of [showOne1]
    means the same as [@showOne1 _ _].  The "maximally inserted" part
    says that these arguments should inserted automatically even when
    there is no following explicit argument. *)

마지막 줄의 ‘암묵적이며 최대한 일반화된다(implicit and maximally generalized)’는 표시는 자동
추가된 바인딩이 [(...)] 대신 [{...}]로 작성된 것처럼 취급된다는 뜻이다. ‘암묵적’이라는 말은 타입
인자 [A]와 [Show]의 증거 [H]를 보통 생략한다는 뜻이다. [showOne1]을 쓰면 Rocq이 앞의 두 인자
자리에 단일화 변수 두 개를 자동으로 넣는다. [@]를 쓰면 자동 삽입을 끌 수 있으므로 [showOne1]만
쓴 것은 [@showOne1 _ _]와 같다. ‘최대한 삽입’한다는 말은 뒤에 명시적 인자가 없어도 두 인자를
자동으로 넣는다는 뜻이다.

(** In fact, even the [`{Show A}] form hides one bit of implicit
    generalization: the bound name of the [Show] constraint itself.
    You will sometimes see class constraints written more explicitly,
    like this... *)

[`{Show A}] 자체에도 생략된 바인딩이 하나 더 있다. 바로 [Show] 제약 자체를 가리키는 이름이다.
클래스 제약을 다음처럼 조금 더 명시적으로 적기도 한다.

Definition showOne2 `{_ : Show A} (a : A) : string :=
  "The value is " ++ show a.

(** ... or even like this: *)

또는 이렇게 쓴다.

Definition showOne3 `{H : Show A} (a : A) : string :=
  "The value is " ++ show a.

(** The advantage of the latter form is that it gives a name that can
    be used, in the body, to explicitly refer to the supplied evidence
    for [Show A].  This can be useful when things get complicated and
    you want to make your code more explicit so you can better
    understand and control what's happening. *)

마지막 방식은 [Show A]의 증거에 이름을 주므로 함수 본문에서 그 증거를 명시적으로 가리킬 수 있다.
코드가 복잡해져 내부 동작을 자세히 파악하고 제어하려 할 때 유용하다.

(** We can actually go one bit further and omit [A] altogether, with
    no change in meaning (though, again, this may be more confusing
    than helpful): *)

의미를 바꾸지 않고 [A]까지 완전히 생략할 수도 있다. 다만 이해하기가 더 어려워질 수 있다.

Definition showOne4 `{Show} a : string :=
  "The value is " ++ show a.

(** If we ask Rocq to print the arguments that are normally implicit,
    we see that all these definitions are exactly the same
    internally. *)

Rocq에 원래는 숨기는 인자까지 출력하게 해 보면 이 정의들이 내부에서는 모두 정확히 같다는 사실을
확인할 수 있다.

Set Printing Implicit.
Print showOne.
Print showOne1.
Print showOne2.
Print showOne3.
Print showOne4.
(* ==>
    showOne =
        fun (A : Type) (H : Show A) (a : A) =>
          "The value is " ++ @show A H a
      : forall A : Type, Show A -> A -> string
*)
Unset Printing Implicit.

(** The examples we've seen so far illustrate how implicit
    generalization works, but you may not be convinced yet that it is
    actually saving enough keystrokes to be worth the trouble of
    adding such a fancy mechanism to Rocq.  Where things become more
    convincing is when classes are organized into hierarchies.  For
    example, here is an alternate definition of the [max] function: *)

지금까지의 예제로 암묵적 일반화의 동작은 알 수 있지만, Rocq에 이런 장치를 넣을 만큼 타이핑을
많이 줄여 주는지는 아직 의문일 수 있다. 클래스가 계층을 이룰 때 효과가 더 분명해진다. 예를 들어
[max] 함수를 다음처럼 정의할 수도 있다.

Definition max1 `{Ord A} (x y : A) :=
  if le x y then y else x.

(** If we print out [max1] in full detail, we can see that the
    implicit generalization around [`{Ord A}] led Rocq to fill in not
    only a binding for [A] but also a binding for [H], which it can
    see must be of type [Eq A] because it appears as the second
    argument to [Ord].  (And why is [Ord] applied here to two
    arguments instead of just the one, [A], that we wrote?  Because
    [Ord]'s arguments are maximally inserted!) *)

[max1]을 자세히 출력해 보자. [`{Ord A}]의 암묵적 일반화로 Rocq은 [A]뿐 아니라 [H]의 바인딩까지
추가했다. [H]가 [Ord]의 두 번째 인자라서 타입이 [Eq A]여야 함을 알 수 있다. [Ord]에 우리가 적은
[A] 외에 인자 하나가 더 붙은 것도 [Ord]의 인자가 최대한 자동 삽입되기 때문이다.

Set Printing Implicit.
Print max1.
(* ==>
     max1 =
       fun (A : Type) (H : Eq A) (H0 : @Ord A H) (x y : A) =>
         if @le A H H0 x y then y else x

   : forall (A : Type) (H : Eq A),
       @Ord A H -> A -> A -> A
*)

Check Ord.
(* ==> Ord : forall A : Type, Eq A -> Type *)

Unset Printing Implicit.

(** For completeness, a couple of final points about implicit
    generalization.  First, it can be used in situations where no
    typeclasses at all are involved.  For example, we can use it to
    write quantified propositions mentioning free variables, following
    the common informal convention that these are to be quantified
    implicitly. *)

암묵적 일반화에 대해 두 가지를 더 짚어 두자. 우선 타입클래스가 전혀 없는 자리에서도 쓸 수 있다.
예를 들어 비형식적 수학에서 자유 변수를 암묵적으로 한정하는 관례처럼, 자유 변수가 있는 명제에
한정자를 붙이는 데 쓸 수 있다.

Generalizable Variables x y.

Lemma commutativity_property : `{x + y = y + x}.
Proof. intros. lia. Qed.

Check commutativity_property.

(** The previous examples have all shown implicit generalization being
    used to fill in forall binders.  It will also create [fun]
    binders, when this makes sense: *)

지금까지는 암묵적 일반화가 forall 바인더를 채웠다. 적절한 자리에서는 [fun] 바인더도 만들어 준다.

Definition implicit_fun := `{x + y}.

(** Defining a function in this way is not very natural, however.  In
    particular, the arguments are all implicit and maximally
    inserted (as can be seen if we print out its definition)... *)

다만 이런 식으로 함수를 정의하는 것이 자연스럽지는 않다. 정의를 출력해 보면 모든 인자가
암묵적이며 최대한 삽입된다.

Print implicit_fun.

(** ... so we will need to use @ to actually apply the function: *)

그래서 함수를 실제로 적용할 때는 @를 써야 한다.

(* Compute (implicit_fun 2 3). *)
(* ==>
    Error: Illegal application (Non-functional construction):
    The expression "implicit_fun" of type "nat"
    cannot be applied to the term
     "2" : "nat"
*)

Compute (@implicit_fun 2 3).

(** Writing [`(...)], with parentheses instead of curly braces, causes
    Rocq to perform the same implicit generalization step, but does
    _not_ mark the inserted binders themselves as implicit. *)

중괄호 대신 소괄호로 [`(...)]를 쓰면 같은 암묵적 일반화가 일어나지만 추가한 바인더 자체를
암묵적으로 표시하지는 않는다.

Definition implicit_fun1 := `(x + y).
Print implicit_fun1.
Compute (implicit_fun1 2 3).

(* ================================================================= *)
(** ** Records are Products *)

** 레코드는 곱이다

(** Although records are not part of its core, Rocq does provide some
    simple syntactic sugar for defining and using records. *)

Rocq의 핵심 언어에 레코드가 들어 있지는 않지만 레코드를 정의하고 쓰는 간단한 표기법을 제공한다.

(** Record types must be declared before they are used.  For example:*)

레코드 타입은 사용하기 전에 선언해야 한다. 예를 들어 다음과 같다.

Record Point :=
  Build_Point
    {
      px : nat;
      py : nat
    }.

(** Internally, this declaration is desugared into a single-field
    inductive type, roughly like this:

내부에서는 이 선언이 대략 다음과 같은 귀납 타입으로 풀린다.

    Inductive Point : Set :=
      | Build_Point : nat -> nat -> Point.
*)

(** Elements of this type can be built, if we like, by applying the
    [Build_Point] constructor directly.

원한다면 [Build_Point] 생성자를 직접 적용해 이 타입의 값을 만들 수 있다.
*)

Check (Build_Point 2 4).

(** Or we can use more familar record syntax, which allows us to name
    the fields and write them in any order: *)

더 익숙한 레코드 표기법을 쓰면 필드 이름을 명시하고 원하는 순서로 적을 수도 있다.

Check {| px := 2; py := 4 |}.
Check {| py := 4; px := 2 |}.

(** We can also access fields of a record using conventional "dot notation"
    (with slightly clunky concrete syntax): *)

레코드의 필드는 흔히 쓰는 점 표기법으로 접근할 수도 있다. Rocq의 실제 문법은 약간 번거롭다.

Definition r : Point := {| px := 2; py := 4 |}.

Compute (r.(px) + r.(py)).

(** Record declarations can also be parameterized: *)

레코드 선언도 매개변수화할 수 있다.

Record LabeledPoint (A : Type) :=
  Build_LabeledPoint
    {
      lx    : nat;
      ly    : nat;
      label : A
    }.

(** (Note that the field names have to be different.  Any given field
    name can belong to only one record type.  This greatly simplifies
    type inference!) *)

필드 이름이 서로 달라야 한다는 점에 유의하자. 필드 이름 하나는 레코드 타입 하나에만 속할 수 있어
타입 추론이 한결 단순해진다.

Check {| lx:=2; ly:=4; label:="hello" |}.
(* ==>
     {| lx := 2; ly := 4; label := "hello" |}
        : LabeledPoint string
*)

-/

def ordOption [EqTest α] [OrderTest α] [EqTest (Option α)] : OrderTest (Option α) := by sorry
def ordPair [EqTest α] [EqTest β] [OrderTest α] [OrderTest β] : OrderTest (α × β) := by sorry
def ordList [EqTest α] [OrderTest α] [EqTest (List α)] : OrderTest (List α) := by sorry

def showOne1 {α : Type} [Show α] (a : α) := "The value is " ++ Show.render a
def showOne2 {α : Type} [Show α] (a : α) := "The value is " ++ Show.render a
def showOne3 {α : Type} [w : Show α] (a : α) := "The value is " ++ @Show.render α w a

def showOne4 [Show α] := fun (a : α) => "The value is " ++ Show.render a
def max1 [EqTest α] [OrderTest α] (x y : α) := maximum x y

theorem commutativityProperty (x y : Nat) : x + y = y + x := Nat.add_comm _ _
def implicitFun {x y : Nat} := x + y
def implicitFun1 (x y : Nat) := x + y

structure Point where
  px : Nat
  py : Nat

def r : Point := { px := 2, py := 4 }
example : r.px + r.py = 6 := rfl

structure LabeledPoint (α : Type) where
  lx : Nat
  ly : Nat
  label : α

/-
(** **** Exercise: 1 star, standard (rcdParens)

**** 연습문제: 별 1개, 표준 (rcdParens)

    Note that the [A] parameter in the definition of [LabeledPoint] is
    bound with parens, not curly braces. Why is this a better choice?

[LabeledPoint] 정의에서 매개변수 [A]를 중괄호가 아닌 소괄호로 묶었다. 이 선택이 더 나은 이유는
무엇일까?

    [] *)

(* ================================================================= *)
(** ** Typeclasses are Records *)

** 타입클래스는 레코드다

(** Typeclasses and instances, in turn, are basically just syntactic
    sugar for record types and values (together with a bit of magic
    for using proof search to fill in appropriate instances during
    typechecking, as described below).

타입클래스와 인스턴스는 기본적으로 레코드 타입과 값을 위한 표기법이다. 여기에 아래에서 볼 기능,
즉 타입을 검사할 때 증명 탐색으로 알맞은 인스턴스를 채워 넣는 기능이 더해진다.

    Internally, a typeclass declaration is elaborated into a
    parameterized [Record] declaration: *)

타입클래스 선언은 내부에서 매개변수화된 [Record] 선언으로 변환된다.

Set Printing All.
Print Show.
(* ==>
    Record Show (A : Type) : Type :=
      Build_Show
        { show : A -> string }
*)
Unset Printing All.
(** (If you run the [Print] command yourself, you'll see that [Show]
    actually displays as a [Variant]; this is Rocq's terminology for a
    single-field record.) *)

[Print] 명령을 직접 실행해 보면 [Show]가 [Variant]로 출력된다. Rocq에서 필드가 하나인 레코드를
부르는 이름이다.

(** Analogously, [Instance] declarations become record values: *)

마찬가지로 [Instance] 선언은 레코드 값이 된다.

Print showNat.
(* ==>
    showNat = {| show := string_of_nat |}
       : Show nat
*)

(** Note that the syntax for record values is slightly different from
    [Instance] declarations.  Record values are written with
    curly-brace-vertical-bar delimiters, while [Instance] declarations
    are written here with just curly braces.  (To be precise, both
    forms of braces are actually allowed for [Instance] declarations,
    and either will work in most situations; however, type inference
    sometimes works a bit better with bare curly braces.) *)

레코드 값을 적는 문법은 [Instance] 선언과 조금 다르다. 여기서 레코드 값은 중괄호와 세로줄로
감싸지만 [Instance] 선언에는 중괄호만 썼다. 정확히는 [Instance] 선언에서 두 형태를 모두 쓸 수
있고 대개 둘 다 동작한다. 때로는 중괄호만 쓸 때 타입 추론이 더 잘된다.

(** Similarly, overloaded functions like [show] are really just record
    projections, which in turn are just functions that select a
    particular argument of a one-constructor [Inductive] type. *)

[show]처럼 오버로딩된 함수도 실제로는 레코드의 사영이다. 사영은 생성자가 하나인 [Inductive]
타입에서 특정 인자를 꺼내는 함수다.

Set Printing All.
Print show.
(* ==>
    show =
      fun (A : Type) (Show0 : Show A) =>
        match Show0 with
          | Build_Show _ show => show
        end
   : forall (A : Type), Show A -> A -> string

   Arguments A, Show are implicit and maximally inserted  *)
Unset Printing All.

(* ================================================================= *)
(** ** Inferring Instances *)

** 인스턴스 추론

(** So far, all the mechanisms we've seen have been pretty simple
    syntactic sugar and binding munging.  The real "special sauce" of
    typeclasses is the way appropriate instances are automatically
    inferred (and/or constructed!) during typechecking. *)

지금까지는 대체로 간단한 표기법과 바인딩 처리를 살펴봤다. 타입클래스의 진가는 타입 검사 과정에서
알맞은 인스턴스를 자동으로 추론하고 필요하면 구성하는 데 있다.

(** For example, if we write [show 42], what we actually get is
    [@show nat showNat 42]: *)

예를 들어 [show 42]라고 쓰면 실제로는 [@show nat showNat 42]가 된다.

Definition eg42 := show 42.

Set Printing Implicit.
Print eg42.
Unset Printing Implicit.

(** How does this happen? *)

어떤 과정을 거치는 것일까?

(** First, since the arguments to [show] are marked implicit, what we
    typed is automatically expanded to [@show _ _ 42].  The first [_]
    should obviously be replaced by [nat].  But what about the second?

우선 [show]의 인자들이 암묵적으로 표시되어 입력한 식은 [@show _ _ 42]로 확장된다. 첫 번째 [_]에
[nat]이 들어가는 것은 분명하다. 두 번째 자리에는 무엇이 들어갈까?

    By ordinary type inference, Rocq knows that, to make the whole
    expression well typed, the second argument to [@show] must be a
    value of type [Show nat].  It attempts to find or construct such a
    value using a variant of the [eauto] proof search procedure that
    refers to a "hint database" called [typeclass_instances]. *)

일반적인 타입 추론을 통해 Rocq은 전체 식의 타입이 맞으려면 [@show]의 두 번째 인자가 [Show nat]
타입의 값이어야 한다는 것을 안다. 그리고 [typeclass_instances]라는 힌트 데이터베이스를 참조하는
[eauto]의 변형으로 그런 값을 찾거나 구성한다.

(** **** Exercise: 1 star, standard (HintDb)

**** 연습문제: 별 1개, 표준 (HintDb)

    Uncomment and execute the following command.  Search for "For
    Show" in the output and have a look at the entries for [showNat]
    and [showPair]. *)

다음 명령의 주석을 풀고 실행해 보자. 출력에서 “For Show”를 검색해 [showNat]과 [showPair] 항목을
살펴본다.

(* Print HintDb typeclass_instances.

    [] *)

(** We can see what's happening during the instance inference process
    if we issue the [Set Typeclasses Debug] command. *)

[Set Typeclasses Debug] 명령을 실행하면 인스턴스 추론 과정을 볼 수 있다.

Set Typeclasses Debug.
Check (show 42).
(* ==>
     Debug: 1: looking for (Show nat) without backtracking
     Debug: 1.1: exact showNat on (Show nat), 0 subgoal(s)
*)

(** In this simple example, the proof search succeeded immediately
    because [showNat] was in the hint database.  In more interesting
    cases, the proof search needs to try to assemble an _expression_
    of appropriate type using both functions and constants from the
    hint database.  (This is very like what happens when proof search
    is used as a tactic to automatically assemble compound proofs by
    combining theorems from the environment.) *)

이 간단한 예에서는 힌트 데이터베이스에 [showNat]이 있어서 증명 탐색이 즉시 성공했다. 더 복잡한
경우에는 데이터베이스의 함수와 상수를 조합해 원하는 타입의 식을 만들어야 한다. 증명 탐색 전술이
환경의 정리들을 조합해 복합적인 증명을 자동으로 만드는 과정과 아주 비슷하다.

Check (show (true,42)).
(* ==>
     Debug: 1: looking for (Show (bool * nat)) without backtracking
     Debug: 1.1: simple apply @showPair on (Show (bool * nat)), 2 subgoal(s)
     Debug: 1.1.3 : (Show bool)
     Debug: 1.1.3: looking for (Show bool) without backtracking
     Debug: 1.1.3.1: exact showBool on (Show bool), 0 subgoal(s)
     Debug: 1.1.3 : (Show nat)
     Debug: 1.1.3: looking for (Show nat) without backtracking
     Debug: 1.1.3.1: exact showNat on (Show nat), 0 subgoal(s)      *)

Unset Typeclasses Debug.

(** In the second line, the search procedure decides to try applying
    [showPair], from which it follows (after a bit of unification)
    that it needs to find an instance of [Show Nat] and an instance of
    [Show Bool], each of which succeeds immediately as before. *)

두 번째 줄에서 탐색기는 [showPair]를 적용해 보기로 한다. 단일화를 조금 진행하면 [Show Nat]과
[Show Bool]의 인스턴스가 각각 필요하다는 것을 알 수 있다. 두 탐색 모두 앞에서처럼 바로 성공한다.

(** In summary, here are the steps again:

전체 단계를 다시 펼쳐 보자.

    show 42
       ===>   { Implicit arguments }
    @show _ _ 42
       ===>   { Typing }
    @show (?A : Type) (?Show0 : Show ?A) 42
       ===>   { Unification }
    @show nat (?Show0 : Show nat) 42
       ===>   { Proof search for Show Nat returns showNat }
    @show nat showNat 42
*)

(* ################################################################# *)
(** * Typeclasses and Proofs *)

* 타입클래스와 증명

(** Since programs and proofs in Rocq are fundamentally made from the
    same stuff, the mechanisms of typeclasses extend smoothly to
    situations where classes contain not only data and functions but
    also proofs.

Rocq에서 프로그램과 증명은 근본적으로 같은 재료로 만들어진다. 따라서 데이터와 함수뿐 아니라
증명까지 클래스에 포함하는 경우에도 같은 타입클래스 장치를 자연스럽게 쓸 수 있다.

    This is a big topic -- too big for a basic tutorial -- but let's
    take a quick look at a few things. *)

기초 입문서에서 모두 다루기에는 큰 주제이므로 몇 가지만 짚어 보자.

(* ================================================================= *)
(** ** Propositional Typeclass Members *)

** 명제를 담은 타입클래스 필드

(** The [Eq] typeclass defines a single overloaded function that tests
    for equality between two elements of some type.  We can extend
    this to a subclass that also comes with a proof that the given
    equality tester is correct, in the sense that, whenever it returns
    [true], the two values are actually equal in the propositional
    sense (and vice versa).

[Eq]는 어떤 타입의 두 원소가 같은지 검사하는 오버로딩된 함수 하나를 정의한다. 이를 확장해 이
검사기가 정확하다는 증명도 가진 하위 클래스를 만들 수 있다. 즉, 검사기가 [true]를 반환할 때,
그리고 그때에만 두 값이 명제적 의미에서도 같음을 보장한다.
*)

Class EqDec (A : Type) {H : Eq A} :=
  {
    eqb_eq : forall x y, x =? y = true <-> x = y
  }.

(** To build an instance of [EqDec], we must now supply an appropriate
    proof. *)

이제 [EqDec] 인스턴스를 만들려면 적절한 증명을 제공해야 한다.

#[export] Instance eqdecNat : EqDec nat :=
  {
    eqb_eq := Nat.eqb_eq
  }.

(** If we do not happen to have an appropriate proof already in the
    environment, we can simply omit it. Rocq will enter
    proof mode and ask the user to use tactics to construct
    inhabitants for the fields. *)

환경에 바로 쓸 증명이 없으면 해당 필드를 비워 둘 수 있다. 그러면 Rocq이 증명 모드로 들어가
전술로 각 필드의 값을 구성하게 한다.

#[export] Instance eqdecBool' : EqDec bool.
Proof.
  constructor.
  intros x y. destruct x; destruct y; simpl; unfold iff; auto.
Defined.

(** Given a typeclass with propositional members, we can use these
    members in proving things involving this typeclass. *)

명제에 해당하는 필드가 있는 타입클래스에서는 그 필드를 이용해 해당 클래스에 관한 성질을 증명할
수 있다.

(** Here, for example, is a quick (and somewhat contrived)
    example of a proof of a property that holds for arbitrary values
    from the [EqDec] class... *)

예를 들어 다음은 [EqDec] 클래스의 임의의 값에 성립하는 성질을 증명하는 짧고 다소 인위적인 예다.

Lemma eqb_fact `{EqDec A} : forall (x y z : A),
  x =? y = true -> y =? z = true -> x = z.
Proof.
  intros x y z Exy Eyz.
  rewrite eqb_eq in Exy.
  rewrite eqb_eq in Eyz.
  subst. reflexivity. Qed.

(** There is much more to say about how typeclasses can be used (and

Rocq의 대규모 증명에서 타입클래스를 어떻게 써야 할지,
-/

class EqDec (α : Type) [EqTest α] where
  eqb_eq : ∀ x y : α, EqTest.eqb x y = true ↔ x = y

instance : EqDec Nat where
  eqb_eq := by intro x y; change (x == y) = true ↔ x = y; simp

instance : EqDec Bool where
  eqb_eq := by intro x y; cases x <;> cases y <;> decide

theorem eqb_fact [EqTest α] [EqDec α] (x y z : α)
    (h : EqTest.eqb x y = true) (k : EqTest.eqb y z = true) : x = z :=
  ((EqDec.eqb_eq x y).mp h).trans ((EqDec.eqb_eq y z).mp k)

/-
    how they should not be used) to support large-scale proofs in Rocq.
    See the suggested readings below. *)

또 어떤 방식은 피해야 할지에 대해서는 할 이야기가 더 많다. 아래 추천 자료를 참고하자.

(* ================================================================= *)
(** ** Substructures *)

** 부분 구조

(** Naturally, it is also possible to have typeclass instances as
    members of other typeclasses: these are called _substructures_.
    Here is an example adapted from the Rocq Reference Manual. *)

한 타입클래스의 필드로 다른 타입클래스의 인스턴스를 둘 수도 있다. 이를 부분 구조라고 한다. 다음
예제는 Rocq 참조 설명서에서 가져와 다듬은 것이다.

From Stdlib Require Import Relations.Relation_Definitions.

Class Reflexive (A : Type) (R : relation A) :=
  {
    reflexivity : forall x, R x x
  }.

Class Transitive (A : Type) (R : relation A) :=
  {
    transitivity : forall x y z, R x y -> R y z -> R x z
  }.

Generalizable Variables z w R.

Lemma trans3 : forall `{Transitive A R},
    `{R x y -> R y z -> R z w -> R x w}.
Proof.
  intros.
  apply (transitivity x z w). apply (transitivity x y z).
  assumption. assumption. assumption. Defined.

Class PreOrder (A : Type) (R : relation A) :=
  { PreOrder_Reflexive :: Reflexive A R ;
    PreOrder_Transitive :: Transitive A R }.

(** The syntax [:>] indicates that each [PreOrder] can be seen as a
    [Reflexive] and [Transitive] relation, so that, any time a
    reflexive relation is needed, a preorder can be used instead. *)

[:>] 표기는 [PreOrder]를 [Reflexive] 관계로도 [Transitive] 관계로도 볼 수 있게 한다. 그래서 반사
관계가 필요한 곳에 준순서(preorder) 인스턴스를 전달할 수 있다.

Lemma trans3_pre : forall `{PreOrder A R},
    `{R x y -> R y z -> R z w -> R x w}.
Proof. intros. eapply trans3; eassumption. Defined.

(* ################################################################# *)
-/

class TransitiveRel (R : α → α → Prop) where
  trans : ∀ {a b c}, R a b → R b c → R a c

theorem trans3 {R : α → α → Prop} [TransitiveRel R] {a b c d : α}
    (ab : R a b) (bc : R b c) (cd : R c d) : R a d :=
  TransitiveRel.trans (TransitiveRel.trans ab bc) cd

/-
(** * Some Useful Typeclasses *)

* 유용한 타입클래스

(* ================================================================= *)
(** ** [Dec] *)

(** The [ssreflect] library defines what it means for a proposition
    [P] to be decidable like this... *)

[ssreflect] 라이브러리는 명제 [P]가 판정 가능하다는 뜻을 다음과 같이 정의한다.

Require Import ssreflect ssrbool.

Print decidable.
(* ==>
     decidable = fun P : Prop => {P} + {~ P}
*)

(** ... where [{P} + {~ P}] is an "informative disjunction" of [P] and
    [~P].  *)

여기서 [{P} + {~ P}]는 [P]와 [~P] 중 어느 쪽인지 계산으로 구분할 수 있는 ‘정보를 담은
논리합’이다.

(** It is easy to wrap this in a typeclass of "decidable
    propositions": *)

이를 ‘판정 가능한 명제’의 타입클래스로 쉽게 감쌀 수 있다.

Class Dec (P : Prop) : Type :=
  {
    dec : decidable P
  }.

(** We can now create instances encoding the information that
    propositions of various forms are decidable.  For example, the
    proposition [x = y] is decidable (for any specific [x] and [y]),
    assuming that [x] and [y] belong to a type with an [EqDec]
    instance. *)

이제 여러 형태의 명제가 판정 가능하다는 정보를 인스턴스로 표현할 수 있다. 예를 들어 [x]와 [y]가
[EqDec] 인스턴스가 있는 타입에 속하면 구체적인 [x], [y]에 대한 [x = y]는 판정 가능하다.

#[export] Instance EqDec__Dec {A} `{H : EqDec A} (x y : A) : Dec (x = y).
Proof.
  constructor.
  unfold decidable.
  destruct (x =? y) eqn:E.
  - left. rewrite <- eqb_eq. assumption.
  - right. intros C. rewrite <- eqb_eq in C. rewrite E in C. inversion C.
Defined.

(** Similarly, we can lift decidability through logical operators like
    conjunction: *)

마찬가지로 논리곱 같은 논리 연산자를 통해 판정 가능성을 확장할 수 있다.

#[export] Instance Dec_conj {P Q} {H : Dec P} {I : Dec Q} : Dec (P /\ Q).
Proof.
  constructor. unfold decidable.
  destruct H as [D]; destruct D;
    destruct I as [D]; destruct D; auto;
      right; intro; destruct H; contradiction.
Defined.

(** **** Exercise: 3 stars, standard (dec_neg_disj)

**** 연습문제: 별 3개, 표준 (dec_neg_disj)

    Give instance declarations showing that, if [P] and [Q] are
    decidable propositions, then so are [~P] and [P\/Q]. *)

[P]와 [Q]가 판정 가능한 명제일 때 [~P]와 [P\/Q]도 판정 가능함을 보이는 인스턴스를 선언해 보자.

(* FILL IN HERE

    [] *)

(** **** Exercise: 4 stars, standard (Dec_All)

**** 연습문제: 별 4개, 표준 (Dec_All)

    The following function converts a list into a proposition claiming
    that every element of that list satiesfies some proposition
    [P]: *)

다음 함수는 리스트를 받아 그 안의 모든 원소가 술어 [P]를 만족한다는 명제를 만든다.

Fixpoint All {T : Type} (P : T -> Prop) (l : list T) : Prop :=
  match l with
  | [] => True
  | x :: l' => P x /\ All P l'
  end.

(** Create an instance of [Dec] for [All P l], given that [P a] is
    decidable for every [a]. *)

모든 [a]에 대해 [P a]가 판정 가능하다고 가정하고 [All P l]의 [Dec] 인스턴스를 만들어 보자.

(* FILL IN HERE
-/

class ReflexiveRel (R : α → α → Prop) where
  refl : ∀ a, R a a

class PreorderRel (R : α → α → Prop) extends ReflexiveRel R, TransitiveRel R

theorem trans3Pre {R : α → α → Prop} [PreorderRel R] {a b c d : α}
    (ab : R a b) (bc : R b c) (cd : R c d) : R a d :=
  trans3 ab bc cd

def decEqOfEqDec [EqTest α] [EqDec α] (x y : α) : Decidable (x = y) :=
  if h : EqTest.eqb x y = true then isTrue ((EqDec.eqb_eq x y).mp h)
  else isFalse (fun he => h ((EqDec.eqb_eq x y).mpr he))

def decNeg (p : Prop) [Decidable p] : Decidable (¬ p) := by sorry
def decDisj (p q : Prop) [Decidable p] [Decidable q] : Decidable (p ∨ q) := by sorry

def All (P : α → Prop) : List α → Prop
  | [] => True
  | x :: xs => P x ∧ All P xs

/-

    [] *)

(** One reason for doing all this is that it makes it easy to move
    back and forth between the boolean and propositional worlds,
    whenever we know we are dealing with decidable propositions.

이렇게 해 두면 다루는 명제가 판정 가능하다는 사실을 알 때마다 불리언과 명제 사이를 쉽게 오갈 수
있다.

    In particular, we can define a notation [P?] that converts a
    decidable proposition [P] into a boolean expression. *)

특히 판정 가능한 명제 [P]를 불리언 식으로 바꾸는 표기법 [P?]를 정의할 수 있다.

Notation "P '?'" :=
  (match (@dec P _) with
   | left _ => true
   | right _ => false
   end)
  (at level 100).

(** Now we don't need to remember that, for example, the test for
    equality on numbers is called [eqb], because instead of this... *)

이제 예를 들어 수의 동등성 검사 이름이 [eqb]라는 사실을 기억할 필요가 없다. 다음처럼 쓰던 코드를

Definition silly_fun1 (x y z : nat) :=
  if andb (x =? y) (andb (y =? z) (x =? z))
  then "all equal"
  else "not all equal".

(** ... we can just write this: *)

이렇게 쓸 수 있다.

Definition silly_fun2 (x y z : nat) :=
  if (x = y /\ y = z /\ x = z)?
  then "all equal"
  else "not all equal".

(* ================================================================= *)
(** ** [Monad] *)

(** In Haskell, one place typeclasses are used very heavily is with
    the [Monad] typeclass, especially in conjunction with Haskell's
    "[do] notation" for monadic actions.

Haskell에서 타입클래스를 특히 많이 쓰는 예가 [Monad]다. 모나드 연산을 작성하는 Haskell의 [do]
표기법과 함께 자주 사용한다.

    Monads are an extremely powerful tool for organizing and
    streamlining code in a wide range of situations where computations
    can be thought of as yielding a result along with some kind of
    "effect."  Examples of possible effects include

계산이 결과 외에도 어떤 ‘효과’를 낸다고 볼 수 있는 상황에서 모나드는 코드를 정리하고 간결하게
만드는 강력한 도구다. 효과에는 다음과 같은 것이 있다.
       - input / output

- 입출력
       - state mutation

- 상태 변경
       - failure

- 실패
       - nondeterminism

- 비결정성
       - randomness

- 무작위성
       - etc. *)

(** There are many good tutorials on the web about monadic programming
    in Haskell.  Readers who have never seen monads before may want to
    refer to one of these to fully understand the examples here. *)

웹에는 Haskell의 모나드 프로그래밍을 소개하는 좋은 자료가 많다. 모나드가 처음이라면 그런 자료를
먼저 읽어 두면 여기 나오는 예를 이해하는 데 도움이 된다.

(** In Rocq, monads are also heavily used, but the fact that
    typeclasses are a relatively recent addition to Rocq, together with
    the fact that Rocq's [Notation] extension mechanism allows users to
    define their own variants of [do] notation for specific situations
    where a monadic style is useful, have led to a proliferation of
    definitions of monads: most older projects simply define their own
    monads and monadic notations -- sometimes typeclass-based, often
    not -- while newer projects use one of several generic libraries
    for monads.  Our current favorite (as of Summer 2017) is the monad
    typeclasses in Gregory Malecha's [ext-lib] package:

Rocq에서도 모나드를 많이 사용하지만 정의는 여럿이다. 타입클래스가 비교적 늦게 도입된 데다
[Notation] 확장 기능으로 모나드가 필요한 상황마다 직접 [do] 표기법을 만들 수 있었기 때문이다.
오래된 프로젝트들은 대개 모나드와 표기법을 직접 정의했고 타입클래스를 쓴 경우도 있지만 쓰지 않은
경우가 더 많다. 비교적 새로운 프로젝트들은 범용 모나드 라이브러리 가운데 하나를 사용한다. 2017년
여름 기준으로 저자들이 선호하는 것은 Gregory Malecha의 [ext-lib] 패키지에 있는 모나드
타입클래스다.

    {https://github.com/coq-community/coq-ext-lib/blob/master/theories/Structures/Monad.v}

    Once the [ext-lib] package is installed (e.g., via OPAM), we can write: *)

[ext-lib] 패키지를 예컨대 OPAM으로 설치했다면 다음과 같이 쓸 수 있다.

Require Export ExtLib.Structures.Monads.
Export MonadNotation.
Open Scope monad_scope.

(** The main definition provided by this library is the following typeclass:

이 라이브러리의 핵심 정의는 다음 타입클래스다.

    Class Monad (M : Type -> Type) : Type :=
       {
         ret : forall {T : Type}, T -> M T ;
         bind : forall {T U : Type}, M T -> (T -> M U) -> M U
       }.
*)
(** That is, a type family [M] is an instance of the [Monad] class if
    we can define functions [ret] and [bind] of the appropriate types.

즉, 알맞은 타입의 [ret]와 [bind] 함수를 정의할 수 있으면 타입족 [M]은 [Monad]의 인스턴스가 된다.

    (If you [Print] the actual definition, you'll see something more
    complicated, involving [Polymorphic Record bla bla]...  The
    [Polymorphic] part refers to Rocq's "universe polymorphism," which
    does not concern us here.) *)

실제 정의를 [Print]로 출력하면 [Polymorphic Record bla bla] 같은 내용이 있어 조금 더 복잡하다.
[Polymorphic]은 Rocq의 유니버스 다형성을 가리키며 여기서는 다루지 않는다.

(** For example, we can define a monad instance for [option] like
    this: *)

예를 들어 [option]의 모나드 인스턴스는 다음처럼 정의할 수 있다.

#[export] Instance optionMonad : Monad option :=
  {
    ret T x :=
      Some x ;
    bind T U m f :=
      match m with
        None => None
      | Some x => f x
      end
  }.

(** The other nice thing we get from the [Monad] library is
    lightweight notation for bind: Instead of

[Monad] 라이브러리는 bind를 짧게 쓰는 표기법도 제공한다. 다음 식 대신

      bind m1 (fun x => m2),

    we can write

이렇게 쓸 수 있다.

      x <- m1 ;; m2.

    Or, if the result from [m1] is not needed in [m2], then instead of

[m1]의 결과가 [m2]에 필요하지 않다면 다음 식도

      bind m1 (fun _ => m2),

we can write

이렇게 쓸 수 있다.

      m1 ;; m2.
*)

(** This allows us to write functions involving "option plumbing" very
    compactly.

이 표기법 덕분에 option 값을 차례로 연결하는 함수를 짧게 쓸 수 있다.

    For example, suppose we have a function that looks up the [n]th
    element of a list, returning [None] if the list contains less than
    [n] elements. *)

예를 들어 리스트의 [n]번째 원소를 찾아보는 함수가 있고, 원소가 [n]개보다 적을 때는 [None]을
반환한다고 하자.

Fixpoint nth_opt {A : Type} (n : nat) (l : list A) : option A :=
  match l with
    [] => None
  | h::t => if n =? 0 then Some h else nth_opt (n-1) t
  end.

(** We can write a function that sums the first three elements of a
    list (returning [None] if the list is too short) like this: *)

리스트의 처음 세 원소를 더하고 너무 짧으면 [None]을 돌려주는 함수를 다음처럼 작성할 수 있다.

Definition sum3 (l : list nat) : option nat :=
  x0 <- nth_opt 0 l ;;
  x1 <- nth_opt 1 l ;;
  x2 <- nth_opt 2 l ;;
  ret (x0 + x1 + x2).

(** One final convenience for programming with monads is a collection
    of operators for "lifting" functions on ordinary values to
    functions on monadic computations.  [ExtLib] defines three -- one
    for unary functions, one for binary, and one for ternary.  The
    definitions (slightly simplified) look like this: *)

모나드 프로그래밍에서 쓸 만한 편의 기능이 하나 더 있다. 일반 값에 작용하는 함수를 모나드 계산에
작용하는 함수로 ‘올리는’ 연산이다. [ExtLib]은 인자가 한 개, 두 개, 세 개인 함수에 각각 하나씩,
모두 세 가지 연산을 정의한다. 조금 단순화한 정의는 다음과 같다.

Definition liftM
            {m : Type -> Type}
            {M : Monad m}
            {T U : Type} (f : T -> U)
          : m T -> m U :=
  fun x => bind x (fun x => ret (f x)).

Definition liftM2
            {m : Type -> Type}
            {M : Monad m}
            {T U V : Type} (f : T -> U -> V)
          : m T -> m U -> m V :=
    fun x y => bind x (fun x => liftM (f x) y).

Definition liftM3
            {m : Type -> Type}
            {M : Monad m}
            {T U V W : Type} (f : T -> U -> V -> W)
          : m T -> m U -> m V -> m W :=
    fun x y z => bind x (fun x => liftM2 (f x) y z).

(** For example, suppose we have two [option nat]s and we would like
    to calculate their sum (unless one of them is [None], in which
    case we want [None]).  Instead of this... *)

예를 들어 [option nat] 두 개를 더하되 어느 하나라도 [None]이면 [None]을 반환하고 싶다고 하자.
아래처럼 쓰는 대신

Definition sum3opt (n1 n2 : option nat) :=
  x1 <- n1 ;;
  x2 <- n2 ;;
  ret (x1 + x2).

(** ...we can use [liftM2] to write it more compactly: *)

[liftM2]를 쓰면 더 간결해진다.

Definition sum3opt' (n1 n2 : option nat) :=
  liftM2 plus n1 n2.

(** The [/examples] directory in the [ext-lib] Github

[ext-lib] GitHub 저장소의 [/examples] 디렉터리에는
-/

def decAll (P : α → Prop) [DecidablePred P] (xs : List α) : Decidable (All P xs) := by sorry

def sillyFun1 (x y z : Nat) :=
  if (x == y) && (y == z) && (x == z) then "all equal" else "not all equal"

def sillyFun2 (x y z : Nat) :=
  if x = y ∧ y = z ∧ x = z then "all equal" else "not all equal"

def optionMonad : Monad Option where
  pure := some
  bind o f := match o with
    | none => none
    | some a => f a

def eg42 := Show.render (42 : Nat)
def liftOne [Monad m] (f : α → β) (x : m α) : m β := do pure (f (← x))

def nthOpt (n : Nat) (l : List α) : Option α := l[n]?

def sum3 (l : List Nat) : Option Nat := do
  let a ← nthOpt 0 l
  let b ← nthOpt 1 l
  let c ← nthOpt 2 l
  pure (a + b + c)

def liftM₂ [Monad m] (f : α → β → γ) (a : m α) (b : m β) : m γ := do
  let x ← a
  let y ← b
  pure (f x y)

def liftM₃ [Monad m] (f : α → β → γ → δ) (a : m α) (b : m β) (c : m γ) : m δ := do
  let x ← a
  let y ← b
  let z ← c
  pure (f x y z)

def sum3optDirect (a b : Option Nat) : Option Nat := do
  let x ← a
  let y ← b
  pure (x + y)

def sum3opt (a b : Option Nat) := liftM₂ Nat.add a b

/-
    repository ({https://github.com/coq-community/coq-ext-lib/blob/master/}) includes
    some further examples of using monads in Rocq. *)

Rocq에서 모나드를 사용하는 예가 더 있다. {https://github.com/coq-community/coq-ext-lib/blob/master/}

(* ================================================================= *)
(** ** Others *)

** 그 밖의 타입클래스

(** Two popular typeclasses from the Rocq standard library are
    [Equivalence] (and the associated classes [Reflexive],
    [Transitive], etc.) and [Proper].  They are described in the
    second half of _A Gentle Introduction to Type Classes and
    Relations in Coq_, by Castéran and Sozeau.

Rocq 표준 라이브러리에서 자주 쓰는 타입클래스에는 [Equivalence]와 관련 클래스인 [Reflexive],
[Transitive] 등이 있고, [Proper]도 있다. Castéran과 Sozeau의 _A Gentle Introduction to Type
Classes and Relations in Coq_ 후반부에서 이들을 설명한다.
    {https://www.labri.fr/perso/casteran/CoqArt/TypeClassesTut/typeclassestut.pdf}.

    A much larger collection of typeclasses for formalizing
    mathematics is described in _Type Classes for Mathematics in Type
    Theory_, by Bas Spitters and Eelis van der
    Weegen. {https://arxiv.org/pdf/1102.1323.pdf}

수학을 형식화하는 데 쓰는 훨씬 다양한 타입클래스는 Bas Spitters와 Eelis van der Weegen의 _Type
Classes for Mathematics in Type Theory_에서 볼 수 있다. {https://arxiv.org/pdf/1102.1323.pdf}
*)

(* ################################################################# *)
(** * Controlling Instantiation *)

* 인스턴스 선택 제어하기

(* ================================================================= *)
(** ** "Defaulting" *)

** 기본 타입 선택

(** The type of the overloaded [eqb] operator... *)

오버로딩된 [eqb] 연산자의 타입을 보면

Check @eqb.
(* ==>
     @eqb : forall A : Type, Eq A -> A -> A -> bool    *)

(** ... says that it works for any [Eq] type.  Naturally, we can use
    it in a definition like this... *)

어떤 [Eq] 타입에서나 사용할 수 있음을 알 수 있다. 그렇다면 다음처럼 함수 정의에서 [eqb]를 쓰고

Definition foo x := if x =? x then "Of course" else "Impossible".

(** ... and then we can apply [foo] to arguments of any [Eq] type.

임의의 [Eq] 타입에 속하는 값을 [foo]에 넘길 수 있을 것이다.

    Right? *)

정말 그럴까?

Fail Check (foo true).
(* ==>
     The command has indeed failed with message:
     The term "true" has type "bool" while it is expected
       to have type "bool -> bool". *)

(** Huh?! *)

뜻밖이다. 왜 이런 결과가 나왔을까?

(** Here's what happened:

과정을 따라가 보자.
      - When we defined [foo], the type of [x] was not specified, so
        Rocq filled in a unification variable (an "evar") [?A].

- [foo]를 정의할 때 [x]의 타입을 지정하지 않아 Rocq은 그 자리에 단일화 변수, 즉 ‘evar’ [?A]를
넣었다.
      - When typechecking the expression [eqb x], the typeclass
        instance mechanism was asked to search for a type-correct
        instance of [Eq], i.e., an expression of type [Eq ?A].

- [eqb x]의 타입을 검사하는 동안 인스턴스 탐색기는 타입이 맞는 [Eq] 인스턴스, 즉 [Eq ?A] 타입의
식을 찾아야 했다.
      - This search immediately succeeded because the first thing it
        tried worked; this happened to be the constant [eqBoolBool :
        Eq (bool->bool)].  In the process, [?A] got instantiated to
        [bool->bool].

- 처음 시도한 후보가 맞아서 탐색은 즉시 성공했다. 그 후보가 마침 상수
[eqBoolBool : Eq (bool->bool)]여서 [?A]는 [bool->bool]로 정해졌다.
      - The type calculated for [foo] was therefore
        [(bool->bool)->(bool->bool)->bool].

- 따라서 [foo]의 타입은 [(bool->bool)->(bool->bool)->bool]로 계산됐다.

    The lesson is that it matters a great deal _exactly_ what problems
    are posed to the instance search engine. *)

인스턴스 탐색에 정확히 어떤 문제를 넘기는지에 따라 결과가 크게 달라진다는 점을 기억하자.

(** **** Exercise: 1 star, standard (debugDefaulting)

**** 연습문제: 별 1개, 표준 (debugDefaulting)

    Do [Set Typeclasses Debug] and verify that this is what happened.

[Set Typeclasses Debug]를 실행해 실제로 이 과정이 일어나는지 확인해 보자.

    [] *)

(* ================================================================= *)
(** ** Manipulating the Hint Database *)

** 힌트 데이터베이스 관리하기

(** One of the ways in which Rocq's typeclasses differ most from
    Haskell's is the lack, in Rocq, of an automatic check for
    "overlapping instances."

Rocq과 Haskell의 타입클래스 사이에서 큰 차이 하나는 Rocq이 ‘인스턴스 중첩’을 자동으로 검사하지
않는다는 점이다.

    That is, it is completely legal to define a given type to be an
    instance of a given class in two different ways. *)

즉, 같은 타입을 같은 클래스의 인스턴스로 만드는 방법을 서로 다르게 두 번 정의해도 된다.

Inductive baz := Baz : nat -> baz.

#[export] Instance baz1 : Show baz :=
  {
    show b :=
      match b with
        Baz n => "Baz: " ++ show n
      end
  }.

#[export] Instance baz2 : Show baz :=
  {
    show b :=
      match b with
        Baz n => "[" ++ show n ++ " is a Baz]"
      end
  }.

Compute (show (Baz 42)).
(* ==>
     = "[42 is a Baz]"
     : string   *)

(** When this happens, it is unpredictable which instance will be
    found first by the instance search process; here it just happened
    to be the second. The reason Rocq doesn't do the overlapping
    instances check is because its type system is much more complex
    than Haskell's -- so much so that it is very challenging in
    general to decide whether two given instances overlap.

그러면 탐색기가 어느 인스턴스를 먼저 찾을지 예측하기 어렵다. 여기서는 우연히 두 번째 것이
선택됐다. Rocq의 타입 시스템은 Haskell보다 훨씬 복잡해 일반적으로 두 인스턴스가 겹치는지
판정하기가 매우 어렵다. 그래서 Rocq은 이 검사를 하지 않는다.

    The reason this is unfortunate is that, in more complex
    situations, it may not be obvious when there are overlapping
    instances. *)

복잡한 상황에서는 인스턴스가 겹친다는 사실 자체를 눈치채기 어려워 곤란할 수 있다.

(** One way to deal with overlapping instances is to "curate" the hint
    database by explicitly adding and removing specific instances.

겹치는 인스턴스를 다루는 한 가지 방법은 필요한 인스턴스를 명시적으로 추가하거나 제거해 힌트
데이터베이스를 관리하는 것이다.

    To remove things, use [Remove Hints].
    Once again, [local], [global], and [export] pragmas ca apply: *)

항목을 제거할 때는 [Remove Hints]를 쓴다. 여기에도 [local], [global], [export]를 적용할 수 있다.

#[export] Remove Hints baz1 baz2 : typeclass_instances.

(** To add them back (or to add arbitrary constants that have the
    right type to be intances -- i.e., their type ends with an applied
    typeclass -- but that were not created by [Instance] declarations),
    use [Existing Instance]: *)

제거한 인스턴스를 다시 넣으려면 [Existing Instance]를 쓴다. [Instance]로 선언하지 않았더라도
타입의 마지막 결과가 타입클래스를 적용한 형태인 상수라면 추가할 수 있다.

#[export] Existing Instance baz1.
Compute (show (Baz 42)).
(* ==>
     = "Baz: 42"
     : string    *)

#[export] Remove Hints baz1 : typeclass_instances.

(** Another way of controlling which instances are chosen by proof
    search is to assign _priorities_ to overlapping instances: *)

증명 탐색이 선택할 인스턴스를 제어하는 다른 방법은 겹치는 인스턴스에 우선순위를 주는 것이다.

#[export] Instance baz3 : Show baz | 2 :=
  {
    show b :=
      match b with
        Baz n => "Use me first!  " ++ show n
      end
  }.

#[export] Instance baz4 : Show baz | 3 :=
  {
    show b :=
      match b with
        Baz n => "Use me second!  " ++ show n
      end
  }.

Compute (show (Baz 42)).
(* ==>
     = "Use me first!  42"
     : string  *)

(** 0 is the highest priority.

우선순위 0이 가장 높다.

    If the priority is not specified, it defaults to the number of
    binders of the instance.  (This means that more specific -- less
    polymorphic -- instances will be chosen over less specific
    ones.) *)

지정하지 않은 우선순위는 인스턴스의 바인더 개수로 정해진다. 덜 다형적이고 더 구체적인 인스턴스가
덜 구체적인 것보다 먼저 선택된다는 뜻이다.

(** [Existing Instance] declarations can also be given explicit
    priorities. *)

[Existing Instance] 선언에도 우선순위를 직접 줄 수 있다.

#[export] Existing Instance baz1 | 0.
Compute (show (Baz 42)).
(* ==>
     = "Baz: 42"
     : string    *)

(* ################################################################# *)
(** * Debugging *)

* 디버깅

(* ================================================================= *)
(** ** Instantiation Failures *)

** 인스턴스화 실패

(** One downside of using typeclasses, especially many typeclasses at
    the same time, is that error messages can become puzzling.

타입클래스를 쓸 때, 특히 여러 클래스를 한꺼번에 쓸 때의 단점은 오류 메시지가 난해해질 수 있다는
것이다.

    Here are some relatively easy ones. *)

비교적 이해하기 쉬운 예부터 보자.

Inductive bar :=
  Bar : nat -> bar.

Fail Definition eqBar :=
  (Bar 42) =? (Bar 43).

(* ===>
    The command has indeed failed with message:
    Unable to satisfy the following constraints:
       ?Eq : "Eq bar"  *)

Fail Definition ordBarList :=
  le [Bar 42] [Bar 43].

(* ===>
    The command has indeed failed with message:
    Unable to satisfy the following constraints:
      ?H : "Eq (list bar)"
      ?Ord : "Ord (list bar)" *)

(** In these cases, it's pretty clear what the problem is.  To fix it,
    we just have to define a new instance.  But in more complex
    situations it can be trickier. *)

이 경우에는 원인이 분명하다. 새 인스턴스를 정의하면 된다. 하지만 더 복잡한 상황에서는 그리
간단하지 않다.

(** A few simple tricks can be very helpful:

다음 방법들이 도움이 된다.
      - Do [Set Printing Implicit] and then use [Check] and [Print] to
        investigate the types of the things in the expression where
        the error is being reported.

- [Set Printing Implicit]를 실행한 뒤 [Check]와 [Print]로 오류가 보고된 식 안의 값들이 어떤
타입인지 조사한다.
      - Add some [@] annotations and explicitly fill in some of the
        arguments that should be getting instantiated automatically,
        to check your understanding of what they should be getting
        instantiated with.

- [@]를 붙이고 자동으로 채워져야 할 인자를 일부 직접 채워 보자. 어떤 값이 들어가야 한다고
생각했는지 검토할 수 있다.
      - Turn on tracing of instance search with [Set Typeclasses
        Debug.] *)

- [Set Typeclasses Debug.]로 인스턴스 탐색 추적을 켠다.

(** The [Set Typeclasses Debug] command has a variant that causes it
    to print even more information: [Set Typeclasses Debug Verbosity
    2.]  Writing just [Set Typeclasses Debug] is equivalent to [Set
    Typeclasses Debug Verbosity 1.] *)

[Set Typeclasses Debug]보다 상세하게 출력하려면 [Set Typeclasses Debug Verbosity 2.]를 쓴다.
[Set Typeclasses Debug] 자체는 [Set Typeclasses Debug Verbosity 1.]과 같다.

(** Another potential source of confusion with error messages comes up
if you forget a [`].  For example: *)

[`]를 빠뜨렸을 때도 이해하기 어려운 오류가 나올 수 있다. 예를 들어 다음과 같다.

Fail Definition max {A: Type} {Ord A} (x y : A) : A :=
  if le x y then y else x.
(* ===>
     The command has indeed failed with message:
     Unable to satisfy the following constraints:
     UNDEFINED EVARS:
      ?X354==[A |- Type] (type of Ord) {?T}
      ?X357==[A0 Ord A x y |- Eq A] (parameter H of @le) {?H}
      ?X358==[A0 Ord A x y |- Ord A] (parameter Ord of @le) {?Ord}  *)

(** The [UNDEFINED EVARS] here is because the binders that are
    automatically inserted by implicit generalization are missing.*)

여기서 [UNDEFINED EVARS]가 나타나는 것은 암묵적 일반화로 자동 삽입될 바인더들이 빠졌기 때문이다.

(* ================================================================= *)
(** ** Nontermination *)

** 종료하지 않는 탐색

(** An even more annoying way that typeclass instantiation can go
    wrong is by simply diverging.  Here is a small example of how this
    can happen. *)

인스턴스 탐색이 아예 끝나지 않을 때는 더 난감하다. 작은 예를 살펴보자.

(** Declare a typeclass involving two types parameters [A] and [B] --
    say, a silly typeclass that can be inhabited by arbitrary
    functions from [A] to [B]: *)

타입 매개변수 [A]와 [B]를 받는 타입클래스를 선언한다. [A]에서 [B]로 가는 아무 함수나 담을 수
있는 단순한 클래스다.

Class MyMap (A B : Type) : Type :=
  {
    mymap : A -> B
  }.

(** Declare instances for getting from [bool] to [nat]... *)

[bool]을 [nat]으로 바꾸는 인스턴스와

#[export] Instance MyMap1 : MyMap bool nat :=
  {
    mymap b := if b then 0 else 42
  }.

(** ... and from [nat] to [string]: *)

[nat]을 [string]으로 바꾸는 인스턴스를 선언한다.

#[export] Instance MyMap2 : MyMap nat string :=
  {
    mymap := fun n : nat =>
      if le n 20 then "Pretty small" else "Pretty big"
  }.

Definition e1 := mymap true.
Compute e1.

Definition e2 := mymap 42.
Compute e2.

(** Notice that these two instances don't automatically get us from
    [bool] to [string]: *)

이 두 인스턴스만으로는 [bool]에서 [string]으로 자동 변환되지 않는다.

Fail Definition e3 : string := mymap false.

(** We can try to fix this by defining a generic instance that
    combines an instance from [A] to [B] and an instance from [B] to
    [C]: *)

[A]에서 [B]로 가는 인스턴스와 [B]에서 [C]로 가는 인스턴스를 조합하는 범용 인스턴스를 정의해 볼
수 있다.

#[export] Instance MyMap_trans {A B C : Type} `{MyMap A B} `{MyMap B C} : MyMap A C :=
  { mymap a := mymap (mymap a) }.

(** This does get us from [bool] to [string] automatically: *)

이렇게 하면 [bool]에서 [string]으로 자동 변환할 수 있다.

Definition e3 : string := mymap false.
Compute e3.

(** However, although this example seemed to work, we are actually in
    a state of great peril: If we happen to ask for an instance that
    doesn't exist, the search procedure will diverge. *)

이 예는 잘된 것처럼 보이지만 위험이 있다. 존재하지 않는 인스턴스를 찾아 달라고 하면 탐색이
끝나지 않는다.

(*
Definition e4 : list nat := mymap false.
*)

(** **** Exercise: 1 star, standard (nonterm)

**** 연습문제: 별 1개, 표준 (nonterm)

    Why, exactly, did the search diverge?  Enable typeclass debugging,
    uncomment the above [Definition], and see what gets printed.  (You
    may want to do this from the command line rather than from inside
    an IDE, to make it easier to kill.) *)

정확히 무엇 때문에 탐색이 끝나지 않는가? 타입클래스 디버깅을 켜고 위 [Definition]의 주석을 풀어
출력을 살펴보자. 종료하기 쉽도록 IDE 대신 명령줄에서 실행해도 좋다.

(* ################################################################# *)
(** * Alternative Structuring Mechanisms *)

* 다른 구조화 방법

(** Typeclasses are just one of several mechanisms that can be used in
    Coq for structuring large developments.  Others include:

Coq에서 큰 프로젝트를 구조화하는 방법이 타입클래스만 있는 것은 아니다. 다음과 같은 대안도 있다.
      - canonical structures

- 정준 구조(canonical structures)
      - bare dependent records

- 의존 레코드를 직접 쓰는 방법
      - modules and functors *)

- 모듈과 펑터

(** An introduction to canonical structures and
    comparisons between canonical structures and typeclasses can be
    found here:

정준 구조의 입문 자료와 정준 구조를 타입클래스와 비교한 자료는 다음과 같다.

       - Assia Mahboubi and Enrico Tassi. Canonical Structures for the
         working Coq user. In Sandrine Blazy, Christine Paulin, and
         David Pichardie, editors, ITP 2013, 4th Conference on
         Interactive Theorem Proving, volume 7998 of LNCS, pages
         19–34, Rennes, France, 2013. Springer.

- Assia Mahboubi와 Enrico Tassi, “Canonical Structures for the working Coq user.” Sandrine
Blazy, Christine Paulin, David Pichardie 편, ITP 2013, 제4회 Conference on Interactive Theorem
Proving, LNCS 7998권, 19–34쪽. 프랑스 렌, 2013, Springer.
         {https://hal.inria.fr/hal-00816703v1/document}

       - Gonthier et al., "How to make ad hoc proof automation less ad
         hoc", JFP 23 (4): 357–401, 2013.  (This explains some
         weaknesses of typeclasses and why canonical structures are
         used in in the [mathcomp] libraries.)

- Gonthier 외, “How to make ad hoc proof automation less ad hoc”, JFP 23(4), 357–401, 2013.
타입클래스의 약점 몇 가지와 [mathcomp] 라이브러리가 정준 구조를 쓰는 이유를 설명한다.

    A useful discussion of typeclasses vs. dependent records is:

타입클래스와 의존 레코드를 비교한 다음 논의도 유용하다.
    {https://stackoverflow.com/questions/29872260/coq-typeclasses-vs-dependent-records}
*)

(* ################################################################# *)
(** * Advice from Experts *)

* 전문가의 조언

(** In the process of preparing this chapter, we asked people on the
    [coq-club] mailing list for their best tips on preventing and
    debugging typeclass confusions, and on best practices for choosing
    between typeclasses and other large-scale structuring mechanisms
    such as modules and canonical structures.  We received a number of
    generous replies, which we should eventually digest and
    incorporate into the material above.  For the moment, they are
    recorded here essentially as posted (lightly edited for ease of
    reading). *)

이 장을 준비하며 [coq-club] 메일링 리스트에 타입클래스 문제를 예방하고 디버깅하는 요령, 그리고
타입클래스와 모듈·정준 구조 같은 다른 구조화 방법 가운데 무엇을 선택할지 물었다. 여러 사람이
자세한 답을 보내 주었다. 나중에는 이 조언을 정리해 위 설명에 반영하고 싶다. 지금은 읽기 편하도록
조금 다듬어 거의 원문 그대로 싣는다.

(* ================================================================= *)
(** ** Matthieu Sozeau *)

(** The fact that typeclass resolution resorts to unrestricted proof
    search is a blessing and a curse for sure. Errors tell you only
    that proof search failed and the initial problem while in general
    you need to look at the trace of resolution steps to figure out
    what's missing or, in the worst case, making search diverge. If
    you are writing obviously recursive instances, not mixing
    computation with the search (e.g. Unfolding happening in the
    indices necessary for instances to match), and not creating
    dependent subgoals then you're basically writing Haskell 98-style
    instances and should get the same "simplicity".

타입클래스 해석이 제한 없는 증명 탐색에 의존한다는 점은 분명 장점이자 단점이다. 오류 메시지는
처음 어떤 문제에서 탐색이 실패했는지만 알려 준다. 무엇이 빠졌는지, 최악의 경우 무엇 때문에
탐색이 끝나지 않는지 알아내려면 대개 해석 단계의 추적 기록을 봐야 한다. 인스턴스의 재귀 구조가
분명하고, 인스턴스를 맞추려고 인덱스의 정의를 펼치는 식으로 계산이 탐색과 뒤섞이지 않으며,
종속된 하위 목표를 만들지 않는다면 사실상 Haskell 98 방식의 인스턴스를 작성하는 셈이어서 비슷한
단순성을 기대할 수 있다.

    I think for more elaborate use cases (terms in indices,
    dependencies and computation), when encountering unexpected
    failure the debug output (Set Typeclasses Debug) is
    necessary. Testing the logic program, using Checks for example is
    a good way to explore the proof search results. One can also debug
    interactively by switching to the tactic mode and looking at the
    [typeclasses eauto] behavior. We're facing the same issues as
    logic programming and I don't know of a silver bullet to debug
    these programs.

인덱스에 항이 들어가거나 의존성과 계산이 얽히는 경우에는 예상 밖의 실패가 생기면 디버그 출력(Set
Typeclasses Debug)이 필요하다고 본다. 예를 들어 Check 명령으로 논리 프로그램을 시험해 보면 증명
탐색의 결과를 파악하기 좋다. 전술 모드로 전환해 [typeclasses eauto]의 동작을 대화식으로 살펴볼
수도 있다. 우리가 겪는 문제는 논리 프로그래밍에서와 같고, 이런 프로그램을 디버깅하는 만능 해법은
나도 모른다.

    For common issues a newcomer is likely to get, there are missing
    instances which can be prevented/tested using some coverage tests,
    divergence which can be understood by looking at the
    trace (usually it's because of a dangerous instance like
    transitivity or symmetry which has to be restricted or removed,
    and sometimes because of a conversion which makes an instance
    always applicable), and ambiguity when the user does not get the
    instance he expected (due to overlapping mainly, priorities can
    help here).

처음 쓰는 사람이 흔히 겪는 문제로는 인스턴스 누락, 탐색의 비종료, 예상과 다른 인스턴스 선택이
있다. 누락은 필요한 경우를 포괄하는 테스트로 예방하거나 확인할 수 있다. 비종료는 추적 기록을
보면 이해할 수 있는데, 대개 추이성이나 대칭성 같은 위험한 인스턴스를 제한하거나 제거해야 하고,
때로는 변환 때문에 어떤 인스턴스가 늘 적용 가능한 것이 원인이다. 예상과 다른 인스턴스는 주로
중첩 때문에 선택되며 우선순위를 주면 도움이 된다.

    One advantage of modules (over typeclasses) is that everything is
    explicit but the abstraction cost a bit higher as you usually have
    to functorize whole modules instead of individual functions, and
    often write down signatures separate from the implementations. One
    rule of thumb is that if there are potentially multiple instances
    of the same interface for the same type/index then a module is
    preferable, but adding more indexes to distinguish the instances
    is also possible. *)

모듈은 타입클래스보다 모든 것이 명시적이라는 장점이 있다. 다만 함수 하나 대신 모듈 전체를 펑터로
만들어야 할 때가 많고 구현과 별도로 시그니처를 작성하곤 해서 추상화 비용이 조금 높다. 같은
타입이나 인덱스에 같은 인터페이스의 인스턴스가 여럿 있을 수 있다면 보통 모듈이 더 적합하다. 물론
인덱스를 더 추가해 인스턴스를 구별할 수도 있다.

(* ================================================================= *)
(** ** John Wiegley *)

(** One thing that always gets me is that overlapping instances are
    easy to write with no warning from Rocq (unlike Haskell, which
    ensures that resolution always pick a single instance). This
    requires me to often use:

내가 자주 부딪히는 문제는 Rocq이 경고하지 않아서 겹치는 인스턴스를 쉽게 작성하게 된다는 것이다.
Haskell은 해석할 때 항상 인스턴스 하나만 선택되도록 보장한다. 그래서 다음 명령을 자주 쓴다.

   Typeclasses eauto := debug.

   and switch to my *coq* buffer to see which lookup did not resolve to the
   instance I was expecting. This is usually fixed by one of two things:

그런 다음 *coq* 버퍼로 전환해 어느 조회에서 예상과 다른 인스턴스가 선택됐는지 본다. 대개 다음 두
방법 중 하나로 해결된다.

      - Change the "priority" of the overlapping instance (something we
        cannot do in Haskell).

- 겹치는 인스턴스의 우선순위를 바꾼다. Haskell에서는 할 수 없는 일이다.
      - Change the Instance to a Definition -- which I can still use it as an
        explicitly passed dictionary, but this removes it from resolution.

- Instance를 Definition으로 바꾼다. 그러면 명시적으로 전달하는 딕셔너리로는 계속 쓸 수 있고 자동
탐색에서는 제외된다.

    Another scenario that often bites me is when I define an instance
    for a type class, and then intend to write a function using the
    type class and forget to provide it as an argument. In Haskell
    this would be an error, but in Rocq it just resolves to whatever
    the last globally defined instance was.

또 자주 하는 실수가 있다. 타입클래스 인스턴스를 정의한 뒤 그 클래스를 쓸 함수를 작성하면서
인자로 전달하는 것을 잊는다. Haskell에서는 오류지만 Rocq은 전역에 마지막으로 정의한 인스턴스를
선택해 버린다.

    For example, say I write a function that uses a functor, but forget
    to mention the functor:

예를 들어 펑터를 쓰는 함수를 작성하면서 펑터를 인자로 지정하는 것을 잊었다고 하자.

   Definition foo (C D : Category) (x y : C) (f : x ~> y)
              : fobj x ~> fobj y :=
     fmap f.

    In Haskell this gives an error stating that no Functor is
    available. In Rocq, it type checks using the highest priority
    [C --> D] functor instance in scope. I typically discover that
    this has happened when I try to use [foo] and find the Functor to
    be too specific, or by turning on Printing All and looking at the
    definition of `foo`. However, there are times when `foo` is deep
    down in an expression, and then it's not obvious *at all* why it's
    failing.

Haskell에서는 쓸 수 있는 Functor가 없다는 오류가 난다. Rocq에서는 현재 범위 안에 있는 [C --> D]
펑터 인스턴스 중 우선순위가 가장 높은 것을 써서 타입 검사를 통과한다. 대개 [foo]를 사용하려다
Functor가 지나치게 구체적임을 발견하거나 Printing All을 켜서 `foo`의 정의를 보고 알게 된다.
하지만 긴 식 깊숙한 곳에 `foo`가 있으면 왜 실패하는지 도무지 알기 어려울 때도 있다.

    The other way to solve this is to manually ensure there are no
    Instance definitions that might overlap, such as a generic
    [Instance] for [C --> D], but only instances from specific
    categories to specific categories (though again, I might define
    several functors of that same type). It would be nice if I could
    make this situation into an error.

다른 해결책은 겹칠 수 있는 Instance 정의를 직접 배제하는 것이다. 예를 들어 [C --> D]의 범용
[Instance]를 두지 말고 특정 범주에서 특정 범주로 가는 인스턴스만 두는 식이다. 그래도 같은 타입의
펑터를 여러 개 정의할 수는 있다. 이런 상황을 오류로 처리하는 기능이 있으면 좋겠다.

    Finally, there is the dreaded "diamond problem", when referring to type
    classes as record members rather than type indices:

마지막으로 타입클래스를 타입 인덱스 대신 레코드 필드로 참조할 때에는 악명 높은 ‘다이아몬드
문제’가 생긴다.

   Class Foo := {
     method : Type -> Type
   }.

   Class Bar := {
     bar_is_foo :> Foo
   }.

   Class Baz := {
     baz_is_foo :> Foo
   }.

   Class Oops := {
     oops_is_bar :> Bar
     oops_is_baz :> Baz
   }.

    [Oops] refers to two [Foos], and I need explicit evidence to know when
    they are the same [Foo]. I work around this using indices:

[Oops]는 두 [Foos]를 참조한다. 두 경로가 같은 [Foo]에 도달한다는 사실을 알려면 명시적인 증거가
필요하다. 나는 인덱스를 써서 우회한다.

   Class Foo := {
     method : Type -> Type
   }.

   Class Bar (F : Foo) := {
   }.

   Class Baz (F : Foo) := {
   }.

   Class Oops (F : Foo) := {
     oops_is_bar :> Bar F
     oops_is_baz :> Baz F
   }.

    Only those classes which might be multiply-inherited need to be
    lifted like this. It forces me to use Sections to avoid
    repetition, but allows Rocq to see that base classes sharing is
    plainly evident.

여러 경로로 상속될 가능성이 있는 클래스만 이렇게 인덱스로 올리면 된다. 중복을 피하려면 Section을
써야 하지만, 여러 클래스가 같은 기반 클래스를 공유한다는 점이 Rocq에도 명백해진다.

    The main gotcha here for the newcomer is that it is not obvious at
    all when the diamond problem is what you're facing, since when it
    hits the parameters are hidden indices, and you end up with goals
    like:

처음에는 자신이 다이아몬드 문제를 겪고 있다는 사실부터 알아보기 어렵다. 문제가 생겼을 때
매개변수는 숨겨진 인덱스라서 실제 목표는 다음과 같다.

   A, B : Type
   F : Foo
   O : Oops
   H : @method (@bar_is_foo (@oops_is_bar O)) A = @method F B
   --------------------
   @method F A = @method F B

    You can't apply here without simplying in H. However, what you see at
    first is:

여기서는 H를 단순화하지 않으면 적용할 수 없다. 하지만 처음 보이는 화면은 이렇다.

   A, B : Type
   F : Foo
   O : Oops
   H : method A = method B
   --------------------
   method A = method B

    As a newcomer, knowing to turn on Printing All is just not obvious
    here, but it quickly becomes something you learn to do whenever
    what looks obvious is not.

초보자라면 이럴 때 Printing All을 켜야 한다고 떠올리기 어렵다. 하지만 분명해 보이는 일이 뜻대로
되지 않을 때마다 켜 보는 습관이 금방 생긴다.

    Other than these things, I use type classes heavily in my own
    libraries, and very much enjoy the facility they provide. I have a
    category-theory library that is nearly all type classes, and I ran
    into every one of the problems described above, before learning
    how to "work with Rocq" to make things happy. *)

이런 점을 빼면 나는 내 라이브러리에서 타입클래스를 무척 많이 쓰고 그 편리함을 즐기고 있다. 거의
전부가 타입클래스인 범주론 라이브러리도 있다. Rocq의 동작 방식에 맞춰 쓰는 법을 익히기까지 위에
든 문제를 모두 겪었다.

(* ================================================================= *)
(** ** Michael Soegtrop *)

(** What I had most problems with initially is that some type classes
    have implicit parameters. This works quite well when the nesting
    level of these parameters is small, but when the nesting of
    parameters gets deeper one can have the issue that unification
    takes long, that error messages are hard to understand and that
    later in a proof one might require certain relations between
    different parameters of a type class which are not explicit when
    the initial resolution was done and that an instance is chosen
    which is not compatible with these requirements, although there is
    one which would be compatible. The solution is typically to
    explicitly specify some of the implicit parameters, especially
    their relation to each other. Another advantage of stating certain
    things explicitly is that it is easier to understand what actually
    happens. *)

처음에 가장 힘들었던 점은 일부 타입클래스에 암묵적 매개변수가 있다는 사실이었다. 중첩이 얕으면
잘 동작하지만 깊어지면 단일화가 오래 걸리고 오류 메시지를 이해하기 어려워진다. 또 증명의
뒷부분에 가서 같은 타입클래스의 서로 다른 매개변수 사이에 특정 관계가 필요해질 수 있다. 최초
탐색 때 이 관계가 명시되지 않았다면 조건에 맞는 인스턴스가 있는데도 맞지 않는 것을 선택할 수
있다. 대개는 암묵적 매개변수 몇 개를 직접 지정하고 특히 서로의 관계를 명시하면 해결된다. 무엇이
실제로 일어나는지 파악하기 쉬워진다는 장점도 있다.

(* ================================================================= *)
(** ** Abhishek Anand *)

(** Typeclasses are merely about inferring some implicit arguments
    using proof search. The underlying modularity mechanism, which is
    the ability to define "existential types" using induction, was
    _always_ there in Rocq: typeclasses merely cuts down on verbosity
    because more arguments can now be implicit because they can be
    automatically inferred.  Relying on proof search often brings
    predictability concerns. So, guidance on taming proof search would
    be very useful: Chapter 13 of Chipala's Certified Programming with
    Dependent Types (CPDT) might be a good background for using
    typeclasses.  Also, it is good to keep in mind that if
    typeclass-resolution fails to instantiate an implicit argument,
    some/all of those arguments can be provided manually. Often, just
    providing one such implicit argument gives enough clues to the
    inference engine to infer all of them. I think it is important to
    emphasize that typeclass arguments are just implicit arguments.

타입클래스가 하는 일은 증명 탐색으로 일부 암묵적 인자를 추론하는 것뿐이다. 그 바탕이 되는 모듈화
장치, 즉 귀납 정의로 ‘존재 타입’을 만드는 기능은 Rocq에 늘 있었다. 타입클래스는 자동 추론할 수
있는 인자를 더 많이 생략하게 해 장황함을 줄인다. 증명 탐색에 의존하면 결과를 예측하기 어렵다는
문제가 따른다. 그래서 탐색을 제어하는 방법을 익히는 것이 유용한데, Chlipala의 _Certified
Programming with Dependent Types_(CPDT) 13장이 좋은 배경 지식이 될 수 있다. 타입클래스 해석이
암묵적 인자를 결정하지 못하면 인자의 일부나 전부를 직접 넘길 수 있다는 점도 기억할 만하다. 인자
하나만 알려 줘도 나머지를 전부 추론하기에 충분한 단서가 될 때가 많다. 타입클래스의 인자도 그저
암묵적 인자라는 점을 강조하고 싶다.

    Also, another design decision in typeclasses/records is whether to
    unbundle.  The following paper makes a great case for unbundling:
    Spitters, Bas, and Eelis Van Der Weegen. “Type Classes for
    Mathematics in Type Theory.” MSCS 21, no. Special Issue 04 (2011):
    795–825. doi:10.1017/S0960129511000119.

타입클래스나 레코드를 설계할 때는 여러 연산을 묶을지도 결정해야 한다. 다음 논문은 묶지 않는
방식을 설득력 있게 설명한다. Bas Spitters와 Eelis Van Der Weegen, “Type Classes for Mathematics
in Type Theory.” MSCS 21, 특별호 04 (2011), 795–825. doi:10.1017/S0960129511000119.
    {https://arxiv.org/pdf/1102.1323v1.pdf}.

    I think the above paper is missing one argument for unbundling:
    I've seen many libraries that begin by making an interface (say I)
    that bundles _all_ the operations (and their correctness
    properties) they will _ever_ need and then _all_ items in the
    library (say L) are parametrized by over I.  A problem with this
    bundled approach is impossible to use _any_ part of D if you are
    missing _any_ operation (or proof of a logical property of the
    operation) in the interface I, even if parts of D don't actually
    need that operation: I've run into situations where it is
    impossible to cook up an operation that 90 percent of L doesn't use
    anyway.  When using the unbundled approach, one can use Rocq's
    Section mechanism to ensure that definitions/proofs only depend on
    items of the interface they actually use, and not on a big
    bundle. *)

이 논문에 빠진 이유가 하나 더 있다고 생각한다. 흔히 앞으로 필요할 모든 연산과 정확성 조건을 전부
인터페이스 I에 넣고 라이브러리 L의 모든 항목이 I를 매개변수로 받게 한다. 이렇게 묶으면 I의 연산
하나나 그 연산의 논리적 성질에 대한 증명 하나만 빠져도, 실제로 그 연산을 쓰지 않는 부분까지
포함해 D의 어느 부분도 사용할 수 없다. L의 90%에서 쓰지 않는 연산을 도저히 구성할 수 없어
난처했던 적도 있다. 묶지 않는 방식에서는 Rocq의 Section으로 정의와 증명이 실제 사용하는
인터페이스 항목에만 의존하게 할 수 있다.

(* ################################################################# *)
(** * Further Reading *)

* 더 읽을거리

(** On the origins of typeclasses in Haskell:

Haskell 타입클래스의 기원에 관해서는 다음 논문을 참고한다.
      - How to make ad-hoc polymorphism less ad hoc Philip Wadler and
        Stephen Blott. 16'th Symposium on Principles of Programming
        Languages, ACM Press, Austin, Texas, January 1989.

- Philip Wadler와 Stephen Blott, “How to make ad-hoc polymorphism less ad hoc.” 제16회 Symposium
on Principles of Programming Languages, ACM Press, 미국 텍사스 오스틴, 1989년 1월.
        {https://homepages.inf.ed.ac.uk/wadler/topics/type-classes.html}

    The original paper on typeclasses In Coq:

Coq에 타입클래스를 도입한 원 논문은 다음과 같다.
      - Matthieu Sozeau and Nicolas Oury. First-Class Type
        Classes. TPHOLs 2008.

- Matthieu Sozeau와 Nicolas Oury, “First-Class Type Classes.” TPHOLs 2008.
        {https://link.springer.com/chapter/10.1007%%2F978-3-540-71067-7_23}

    Sources for this tutorial:

이 장을 작성할 때 참고한 자료는 다음과 같다.
     - Rocq Reference Manual:

- Rocq 참조 설명서
       {https://coq.inria.fr/refman/}
     - Casteran and Sozeau's "Gentle Introduction":

- Castéran과 Sozeau의 “Gentle Introduction”
       {https://www.labri.fr/perso/casteran/CoqArt/TypeClassesTut/typeclassestut.pdf}
     - Sozeau's slides from a talk at Penn:

- Sozeau가 펜실베이니아 대학교에서 발표한 강연 슬라이드
       {https://www.cis.upenn.edu/~bcpierce/courses/670Fall12/slides.pdf}

    Some of the many tutorials on typeclasses in Haskell:

Haskell의 타입클래스를 설명하는 여러 입문 자료 중 일부다.
     - {https://en.wikibooks.org/wiki/Haskell/Classes_and_types}
     - {http://learnyouahaskell.com/types-and-typeclasses} and

- {http://learnyouahaskell.com/types-and-typeclasses} 및 아래 자료
       {http://learnyouahaskell.com/making-our-own-types-and-typeclasses}
*)

(* 2026-08-24 10:31 *)
-/

inductive Baz where
  | mk (n : Nat)
def baz1 : Show Baz := ⟨fun (.mk n) => "Baz: " ++ Show.render n⟩
def baz2 : Show Baz := ⟨fun (.mk n) => "[" ++ Show.render n ++ " is a Baz]"⟩

class MyMap (α β : Type) where
  mymap : α → β

instance : MyMap Bool Nat := ⟨fun b => if b then 0 else 42⟩
instance : MyMap Nat String := ⟨fun n => if n ≤ 20 then "Pretty small" else "Pretty big"⟩

def myMapTrans [MyMap α β] [MyMap β γ] : MyMap α γ :=
  ⟨fun a => MyMap.mymap (MyMap.mymap a : β)⟩

def foo [EqTest α] (x : α) : String :=
  if EqTest.eqb x x then "Of course" else "Impossible"

inductive Bar where
  | mk (n : Nat)

section
attribute [local instance] baz1
def displayBaz1 := Show.render (Baz.mk 42)
end

section
local instance (priority := 1000) baz3 : Show Baz :=
  ⟨fun (.mk n) => "Use me first!  " ++ Show.render n⟩
local instance (priority := 900) baz4 : Show Baz :=
  ⟨fun (.mk n) => "Use me second!  " ++ Show.render n⟩
def preferredBaz := Show.render (Baz.mk 42)
end

def e1 : Nat := MyMap.mymap true
def e2 : String := MyMap.mymap (42 : Nat)
def e3 : String := @MyMap.mymap Bool String (myMapTrans (β := Nat)) false

/- Use `#synth Show Nat` to inspect the chosen instance and
`set_option trace.Meta.synthInstance true in #synth Show Nat` to follow
the search. Local instances above are visible only inside their sections.
A transitivity instance with an unconstrained intermediate type may loop.
Here that intermediate type is supplied explicitly. -/
-- `#synth Show Nat`으로 선택된 인스턴스를 확인하고,
-- `set_option trace.Meta.synthInstance true in #synth Show Nat`으로 탐색 과정을 살펴본다. 위의
-- 지역 인스턴스는 선언한 섹션 안에서만 보인다. 중간 타입에 제약이 없는 추이 인스턴스는 탐색이
-- 끝나지 않을 수 있으므로 여기서는 그 타입을 직접 지정한다.

end SoftwareFoundation.QC.Typeclasses
