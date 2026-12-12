import SoftwareFoundation.«04_QC».ch06_QuickChickInterface

namespace SoftwareFoundation.QC.QC

/-
(** * QC: Core QuickChick *)

* QC: QuickChick의 핵심 기능

(* Suppress some annoying warnings: *)

일부 번거로운 경고를 끈다.
Set Warnings "-extraction-opaque-accessed,-extraction".
Set Warnings "-deprecated-dirpath-Coq".
Set Warnings "-notation-incompatible-prefix".

From Stdlib Require Import Arith Bool List ZArith. Import ListNotations.
From QuickChick Require Import QuickChick. Import QcNotation.

Require Export ExtLib.Structures.Monads.
Export MonadNotation. Open Scope monad_scope.

From Stdlib Require Import String. Local Open Scope string.

(* ################################################################# *)
-/

open SoftwareFoundation.QC.QuickChickInterface

/-
(** * Generators *)

* 생성기

(** The heart of property-based random testing is generation of random
    inputs.  *)

속성 기반 무작위 테스트의 핵심은 입력을 무작위로 생성하는 데 있다.

(* ================================================================= *)
(** ** The [G] Monad *)

** [G] 모나드

(** In QuickChick, a generator for elements of some type [A] belongs
    to the type [G A].  Intuitively, this type describes functions
    that take a random seed to an element of [A].  We will see below
    that [G] is actually a bit more than this, but this intuition will
    do for now. *)

QuickChick에서 타입 [A]의 값을 만드는 생성기의 타입은 [G A]다. 우선 난수 시드를 받아 [A]의
원소를 돌려주는 함수라고 생각하면 된다. 실제 [G]에는 뒤에서 살펴볼 기능이 조금 더 있다.

(** QuickChick provides a number of primitives for building
    generators.  First, [returnGen] takes a constant value and yields
    a generator that always returns this value. *)

QuickChick은 생성기를 만드는 기본 연산을 여러 개 제공한다. 그중 [returnGen]은 상숫값을 받아
언제나 그 값만 돌려주는 생성기를 만든다.

Check returnGen.
(**

     ===> returnGen : ?A -> G ?A
*)

(** We can see how it behaves by using the [Sample] command, which
    supplies its generator argument with several different random
    seeds: *)

[Sample] 명령으로 동작을 확인해 보자. 이 명령은 인자로 받은 생성기를 서로 다른 난수 시드로 여러
번 실행한다.

(* Sample (returnGen 42).

     ===> [42, 42, 42, 42, 42, 42, 42, 42, 42, 42, 42]
*)

(** Next, given a random generator for [A] and a _function_ [f] taking
    an [A] and yielding a random generator for [B], we can plumb the
    two together into a generator for [B] that works by internally
    generating a random [A] and applying [f] to it. *)

이번에는 [A]의 무작위 생성기와, [A]의 값 하나를 받아 [B]의 무작위 생성기를 돌려주는 함수 [f]가
있다고 하자. 둘을 연결하면 [A]의 값을 무작위로 하나 만든 뒤 그 값에 [f]를 적용하는 [B]의
생성기가 된다.

Check bindGen.
(**

     ===> bindGen : G ?A -> (?A -> G ?B) -> G ?B
*)

(** Naturally, the implementation of [bindGen] must take care
    to pass different random seeds to the two sub-generators! *)

이때 [bindGen]은 두 하위 생성기에 서로 다른 난수 시드를 넘겨야 한다.

(** With these two primitives in hand, we can make [G] an instance of
    the [Monad] typeclass. *)

이 두 기본 연산만 있으면 [G]를 [Monad] 타입클래스의 인스턴스로 만들 수 있다.

Section GMonadDef.

Instance GMonad : `{Monad G} | 3 :=
  {
    ret := @returnGen;
    bind := @bindGen
  }.

End GMonadDef.

(* ================================================================= *)
(** ** Primitive generators *)

** 기본 생성기

(** QuickChick provides several primitive generators for "ordered
    types," accessed via the [choose] combinator. *)

QuickChick은 순서가 정의된 타입에 쓸 기본 생성기들을 제공한다. [choose] 조합기로 이 생성기들을
사용한다.

Check @choose.
(**

     ===>
     @choose
     : forall G : Type -> Type,
       Producer G ->
       forall A : Type,
       ChoosableFromInterval A -> A * A -> G A
*)

(** The [ChoosableFromInterval] typeclass describes primitive types
    [A], like natural numbers and integers ([Z]), for which it makes
    sense to randomly generate elements from a given interval. The
    [Producer] typeclass is another QuickChick abstraction that
    generalizes generators and also encompasses enumerators --- you can safely ignore it for now.

[ChoosableFromInterval]은 자연수나 정수([Z])처럼 주어진 구간에서 무작위로 값을 뽑을 수 있는 기본
타입 [A]를 나타내는 타입클래스다. [Producer]는 생성기를 일반화해 열거기까지 포괄하는
QuickChick의 타입클래스인데, 지금은 넘어가도 된다.
*)

Print ChoosableFromInterval.
(**

     ===>
     Record ChoosableFromInterval (A : Type) : Type :=
       Build_ChoosableFromInterval
       { super : Ord A;
         randomR : A * A -> RandomSeed -> A * RandomSeed;
         ...
       }.
*)

(* Sample (choose (0,10)).

     ===> [ 1, 2, 1, 9, 8, 10, 3, 6, 0, 1, 8 ]
*)

(** **** Exercise: 1 star, standard, optional (cfi)

**** 연습문제: 별 1개, 표준, 선택 (cfi)

    Print out the full definition of [ChoosableFromInterval].  Can you
    understand what it means?

[ChoosableFromInterval]의 정의 전체를 출력하고 어떤 뜻인지 살펴보자.

    [] *)

(* ================================================================= *)
(** ** Lists *)

** 리스트

(** Since they are a very commonly used compound datatype, lists have
    special combinators in QuickChick: [listOf] and [vectorOf]. *)

리스트는 자주 쓰이는 복합 자료형이라 QuickChick에서는 리스트 전용 조합기인 [listOf]와 [vectorOf]를
제공한다.

(** The [listOf] combinator takes as input a generator for elements of
    type [A] and returns a generator for lists of [A]s. *)

[listOf]는 [A]의 원소를 만드는 생성기를 받아 [A]의 리스트를 만드는 생성기를 돌려준다.

Check listOf.
(**

     ===> listOf : G ?A -> G (list ?A)
*)

(* Sample (listOf (choose (0,4))).

     ===>
      [ [ 0, 3, 2, 0 ],
        [ 1, 3, 4, 1, 0, 3, 0, 2, 2, 3, 2, 2, 2, 0, 4, 2, 3, 0, 1 ],
        [ 3, 4, 3, 1, 2, 4, 4, 1, 0, 3, 4, 3, 2, 2, 4, 4, 1 ],
        [ 0 ],
        [ 4, 2, 3 ],
        [ 3, 3, 4, 0, 1, 4, 3, 2, 4, 1 ],
        [ 0, 4 ],
        [  ],
        [ 1, 0, 1, 3, 1 ],
        [ 0, 0 ],
        [ 1, 4 ],
        [ 4, 3, 2, 0, 2, 2, 4, 0 ],
        [ 1, 1, 0, 0, 1, 4 ],
        [ 2, 0, 2, 1, 3, 3 ],
        [ 4, 3, 3, 0, 1 ],
        [ 3, 3, 3 ],
        [ 3, 2, 4 ],
        [ 1, 2 ],
        [  ],
        [  ] ]
*)

(** The second combinator, [vectorOf], receives an additional numeric
    argument [n], the length of the list to be generated. *)

두 번째 조합기 [vectorOf]에는 추가로 수 [n]을 넘긴다. [n]은 생성할 리스트의 길이다.

Check vectorOf.
(**

     ===> vectorOf : nat -> G ?A -> G (list ?A)
*)

(* Sample (vectorOf 3 (choose (0,4))).

     ===>
      [ [0, 1, 4],
        [1, 1, 0],
        [3, 3, 3],
        [0, 2, 1],
        [1, 3, 2],
        [3, 3, 0],
        [3, 0, 4],
        [2, 3, 3],
        [3, 2, 4],
        [1, 2, 3],
        [2, 0, 4]  ]
*)

(** This raises a question.  It's clear how [vectorOf] decides how big
    to make its lists (we tell it!), but how does [listOf] do it?  The
    answer is hidden inside [G].

[vectorOf]는 우리가 직접 길이를 알려 준다. 그렇다면 [listOf]는 리스트 길이를 어떻게 정할까? 답은
[G] 안에 있다.

    In addition to handling random-seed plumbing, the [G] monad also
    maintains a "current maximum size" (in the style of a "reader
    monad", if you like that terminology): a natural number that
    can be used as an upper bound on the depth of generated objects. *)

[G] 모나드는 난수 시드를 전달할 뿐 아니라 ‘현재 최대 크기’라는 자연수도 관리한다. 리더 모나드에
익숙하다면 같은 방식이라고 생각해도 좋다. 생성기는 이 수를 생성할 자료의 깊이 상한으로 사용할 수
있다.

(** Internally, [G A] is just a synonym for [nat -> RandomSeed -> A]. *)

내부에서 [G A]는 [nat -> RandomSeed -> A]의 다른 이름일 뿐이다.

Module DefineG.

Inductive G (A:Type) : Type :=
| MkG : (nat -> RandomSeed -> A) -> G A.
Arguments MkG {A}.

End DefineG.

(** When it is searching for counterexamples, QuickChick progressively
    tries larger and larger values for the size bound [n], to
    gradually explore deeper into the search space.

QuickChick은 반례를 찾을 때 크기 상한 [n]을 점점 키우면서 탐색 공간을 더 깊이 살펴본다.

    Each generator can choose to interpret the size bound however it
    wants, and there is no _enforced_ guarantee that generators pay
    any attention to it at all; however, it is good practice to
    respect this bound when programming generators. *)

생성기는 크기 상한의 의미를 자유롭게 정할 수 있다. 상한을 아예 사용하지 않아도 이를 강제할
장치는 없지만, 생성기를 작성할 때는 상한을 지키는 편이 좋다.

(* ================================================================= *)
(** ** Custom Generators *)

** 직접 만드는 생성기

(** Naturally, we also need generators for user-defined datatypes.
    Here's a simple one to play with: *)

사용자가 정의한 자료형에도 생성기가 필요하다. 다음과 같은 간단한 예로 시작해 보자.

Inductive color := Red | Green | Blue | Yellow.

(** In order for commands like [Sample] to display colors, we should
    make [color] an instance of the [Show] typeclass: *)

[Sample] 등의 명령이 색을 출력할 수 있도록 [color]를 [Show] 타입클래스의 인스턴스로 만든다.

#[export] Instance show_color : Show color :=
  {| show c :=
       match c with
         | Red    => "Red"
         | Green  => "Green"
         | Blue   => "Blue"
         | Yellow => "Yellow"
       end
  |}.

(** To generate a random color, we just need to pick one of the
    constructors [Red], [Green], [Blue], or [Yellow]. This is done
    using [elems_]. *)

색을 무작위로 만들려면 [Red], [Green], [Blue], [Yellow] 중 하나를 뽑으면 된다. 여기에 [elems_]를
쓴다.

Check elems_.
(**

     ===> elems_ : ?A -> list ?A -> G ?A
*)

Definition genColor' : G color :=
  elems_ Red [ Red ; Green ; Blue ; Yellow ].

(* Sample genColor'.

     ===>
   [Red, Green, Blue, Blue, Red, Yellow, Blue, Red, Blue, Blue, Red]
*)

(** The first argument to [elems_] serves as a default result.  If
    its list argument is not empty, [elems_] returns a generator
    that always picks an element of that list; otherwise the generator
    always returns the default object.  This makes Rocq's totality
    checker happy, but makes [elems_] a little awkward to use, since
    typically its second argument will be a non-empty constant list. *)

[elems_]의 첫 번째 인자는 기본값이다. 두 번째 인자인 리스트에 원소가 있으면 그중 하나를 뽑는
생성기를, 리스트가 비었으면 언제나 기본값을 돌려주는 생성기를 만든다. 덕분에 Rocq은 모든
입력에서 결과가 나온다는 사실을 확인할 수 있다. 다만 두 번째 인자로는 대개 비어 있지 않은 리스트
상수를 주므로 매번 기본값을 따로 쓰기는 번거롭다.

(** To make the common case smoother, QuickChick provides convenient
    notations that automatically extract the default element. *)

이처럼 자주 쓰는 경우를 위해 QuickChick은 리스트에서 기본 원소를 자동으로 꺼내는 표기법을
제공한다.

(**

     " 'elems' [ x ] "
         := elems_ x (cons x nil)
     " 'elems' [ x ; y ] "
         := elems_ x (cons x (cons y nil))
     " 'elems' [ x ; y ; .. ; z ] "
         := elems_ x (cons x (cons y (.. (cons z nil))))
*)

(** Armed with [elems], we can write a [color] generator the way we'd
    hope. *)

[elems]를 쓰면 기대했던 대로 간결하게 [color] 생성기를 작성할 수 있다.

Definition genColor : G color :=
  elems [ Red ; Green ; Blue ; Yellow ].
-/

inductive Color where
  | red | green | blue | yellow
  deriving Repr, DecidableEq

def genColor : G Color := elems .red [.red, .green, .blue, .yellow]

/-

(* Sample genColor.

     ===> [Red, Green, Blue, Blue, Red, Yellow, Blue, Red, Blue, Blue, Red]
*)

(** For more complicated ADTs, QuickChick provides more combinators.

QuickChick은 더 복잡한 대수적 자료형을 위한 조합기도 제공한다.

    We showcase these using everyone's favorite datatype: trees! *)

친숙한 자료형인 트리를 예로 들어 살펴보자.

(** Our trees are standard polymorphic binary trees; either [Leaf]s or
    [Node]s containing some payload of type [A] and two subtrees. *)

여기서 쓸 트리는 다형 이진 트리다. [Leaf]이거나, 타입 [A]의 값 하나와 두 서브트리를 담은 [Node]다.

Inductive Tree A :=
| Leaf : Tree A
| Node : A -> Tree A -> Tree A -> Tree A.

Arguments Leaf {A}.
Arguments Node {A} _ _ _.

(** Before getting to generators for trees, we again give a

트리 생성기를 만들기에 앞서 이번에도 먼저
-/

inductive Tree (α : Type) where
  | leaf
  | node (x : α) (l r : Tree α)
  deriving Repr, DecidableEq

/-
    straightforward [Show] instance.  (The need for a local [let fix]
    declaration stems from the fact that Rocq's typeclasses, unlike
    Haskell's, are not automatically recursive.  We could
    alternatively define [aux] with a separate top-level
    [Fixpoint].) *)

간단한 [Show] 인스턴스를 정의한다. Haskell과 달리 Rocq의 타입클래스는 자동으로 재귀 정의가 되지
않아 지역 [let fix] 선언이 필요하다. [aux]를 별도의 최상위 [Fixpoint]로 정의해도 된다.

#[export] Instance showTree {A} `{_ : Show A} : Show (Tree A) :=
  {| show := let fix aux t :=
       match t with
         | Leaf => "Leaf"
         | Node x l r =>
             "Node (" ++ show x ++ ") ("
                      ++ aux l ++ ") ("
                      ++ aux r ++ ")"
       end
     in aux
  |}.

(** This brings us to our first generator _combinator_, called [oneOf_]. *)

여기서 처음 쓸 생성기 조합기는 [oneOf_]다.

Check oneOf_.
(**

     ===> oneOf_ : G ?A -> list (G ?A) -> G ?A
*)

(** This combinator takes a default generator and a list of
    generators, and it picks one of the generators from the list
    uniformly at random (unless the list is empty, in which case it
    picks from the default generator).  As with [elems_], QuickChick
    introduces a more convenient notation [oneOf] to hide this default
    element. *)

[oneOf_]는 기본 생성기와 생성기 리스트를 받아 리스트에서 생성기 하나를 균등하게 뽑는다. 리스트가
비었을 때는 기본 생성기를 사용한다. QuickChick은 [elems_]에서처럼 기본 생성기를 직접 쓰지 않아도
되는 [oneOf] 표기법을 제공한다.

(** Next, Rocq's termination checker will save us from shooting
    ourselves in the foot!

이제 Rocq의 종료 검사가 어떤 실수를 막아 주는지 살펴보자.

    The "obvious" first attempt at a generator is the following
    function [genTree], which generates either a [Leaf] or else a
    [Node] whose subtrees are generated recursively (and whose payload
    is produced by a generator [g] for elements of type [A]).*)

처음 떠올리기 쉬운 생성기는 다음의 [genTree]다. [Leaf]를 만들거나 [Node]를 만드는데, [Node]의 두
서브트리는 재귀 호출로 만들고 저장할 값은 [A]의 원소를 만드는 생성기 [g]에서 얻는다.

(**

     Fixpoint genTree {A} (g : G A) : G (Tree A) :=
        oneOf [ ret Leaf ;;
                liftM3 Node g (genTree g) (genTree g) ].
*)

(** Of course, this fixpoint will not pass Rocq's termination
    checker. Attempting to justify this fixpoint informally, one might
    first say that at some point the random generation will pick a
    [Leaf] so it will eventually terminate.  But the termination
    checker cannot understand this kind of probabilistic reasoning.
    Moreover, even informally, the reasoning is wrong: Every time we
    choose to generate a [Node], we create two separate branches that
    must both be terminated with leaves.  It is not hard to show that
    the _expected_ size of the generated trees is actually
    infinite! *)

이 재귀 정의는 Rocq의 종료 검사를 통과하지 못한다. 무작위로 선택하다 보면 언젠가 [Leaf]가 나와
끝난다고 생각하기 쉽다. 종료 검사는 이런 확률적 논증을 이해하지 못한다. 게다가 이 논증은
직관적으로도 틀렸다. [Node]를 만들 때마다 가지가 둘로 나뉘고, 두 가지 모두 리프로 끝나야 한다.
실제로 생성되는 트리 크기의 기댓값이 무한대라는 사실은 어렵지 않게 보일 수 있다.

(** The solution is to use the standard "fuel" idiom that Rocq users
    are familiar with.  We add a natural number [sz] as a parameter.  We
    decrease this size in each recursive call, and when it reaches
    [O], we always generate [Leaf].  Thus, the initial [sz] parameter
    serves as a bound on the depth of the tree. *)

해법은 Rocq 사용자에게 익숙한 ‘연료’ 기법이다. 자연수 매개변수 [sz]를 추가해 재귀 호출마다 값을
줄이고, [O]에 도달하면 반드시 [Leaf]를 만든다. 처음에 넘긴 [sz]가 트리 깊이의 상한이 된다.

Fixpoint genTreeSized {A} (sz : nat) (g : G A) : G (Tree A) :=
  match sz with
    | O => ret Leaf
    | S sz' =>
        oneOf [
          ret Leaf ;
          liftM3 Node g (genTreeSized sz' g) (genTreeSized sz' g)
        ]
  end.

(* Sample (genTreeSized 3 (choose(0,3))).
-/

def showTree [ToString α] : Tree α → String
  | .leaf => "Leaf"
  | .node x l r => "Node (" ++ toString x ++ ") (" ++ showTree l ++ ") (" ++ showTree r ++ ")"

def genTreeSized : Nat → G α → G (Tree α)
  | 0, _ => pure .leaf
  | n+1, g => oneOf (pure .leaf) [pure .leaf, do
      let x ← g
      let l ← genTreeSized n g
      let r ← genTreeSized n g
      pure (.node x l r)]

/-

     ===>
       [ Leaf,
         Leaf,
         Node (3) (Node (0) (Leaf) (Leaf))
                  (Node (2) (Leaf) (Node (3) (Leaf) (Leaf))),
         Leaf,
         Leaf,
         Leaf,
         Node (1) (Leaf) (Node (1) (Leaf) (Node (0) (Leaf) (Leaf))),
         Leaf,
         Node (3) (Leaf) (Leaf),
         Node (1) (Leaf) (Leaf),
         Leaf,
         Leaf,
         Node (0) (Leaf) (Node (0) (Leaf) (Node (2) (Leaf) (Leaf))),
         Node (0) (Node (2) (Node (3) (Leaf) (Leaf)) (Leaf)) (Leaf),
         Node (0) (Leaf) (Leaf),
         Leaf,
         Leaf,
         Leaf,
         Leaf,
         Leaf ]
*)

(** While this generator succeeds in avoiding nontermination, we can
    see just by observing the result of [Sample] that there is a
    problem: it produces way too many [Leaf]s!  This is actually not
    surprising, since half the time we generate a [Leaf] right at the
    outset.  *)

생성기가 끝나지 않는 문제는 해결했다. 그런데 [Sample]의 결과만 봐도 [Leaf]가 지나치게 많다.
애초에 절반의 확률로 루트에서 바로 [Leaf]를 뽑으니 당연한 결과다.

(** We can obtain bigger trees more often if we skew the distribution
    towards [Node]s using a more expressive QuickChick combinator,
    [freq_]. *)

더 다양한 분포를 표현할 수 있는 조합기 [freq_]로 [Node]가 뽑힐 확률을 높이면 큰 트리를 더 자주
만들 수 있다.

Check freq_.
(**

     ===> freq_ : G ?A -> list (nat * G ?A) -> G ?A
*)

(** As with [oneOf], we usually use a convenient derived notation,
    called [freq], that takes a list of generators, each tagged with a
    natural number that serves as the weight of that generator.  For
    example, in the following generator, a [Leaf] will be generated 1
    / (sz + 1) of the time and a [Node] the remaining sz / (sz + 1) of
    the time. *)

[oneOf]에서처럼 여기서도 편의 표기법인 [freq]를 주로 쓴다. [freq]는 생성기마다 자연수 가중치를
붙인 리스트를 받는다. 다음 생성기는 1 / (sz + 1)의 확률로 [Leaf]를, 나머지 sz / (sz + 1)의
확률로 [Node]를 만든다.

Fixpoint genTreeSized' {A} (sz : nat) (g : G A) : G (Tree A) :=
  match sz with
    | O => ret Leaf
    | S sz' =>
        freq [ (1,  ret Leaf) ;
               (sz, liftM3 Node g (genTreeSized' sz' g)
                                  (genTreeSized' sz' g))
             ]
  end.

(* Sample (genTreeSized' 3 (choose(0,3))).
-/

def genTreeSized' : Nat → G α → G (Tree α)
  | 0, _ => pure .leaf
  | n+1, g => frequency (pure .leaf) [(1, pure .leaf), (n+1, do
      let x ← g
      let l ← genTreeSized' n g
      let r ← genTreeSized' n g
      pure (.node x l r))]

/-

     ===>
         [ Node (3) (Node (1) (Node (3) (Leaf) (Leaf)) (Leaf))
                    (Node (0) (Leaf) (Node (3) (Leaf) (Leaf))),
           Leaf,
           Node (2) (Node (1) (Leaf) (Leaf)) (Leaf),
           Node (0) (Leaf) (Node (0) (Node (2) (Leaf) (Leaf))
                                     (Node (0) (Leaf) (Leaf))),
           Node (1) (Node (2) (Leaf) (Node (0) (Leaf) (Leaf))) (Leaf),
           Node (0) (Node (0) (Leaf) (Node (3) (Leaf) (Leaf)))
                    (Node (2) (Leaf) (Leaf)),
           Node (1) (Node (3) (Node (2) (Leaf) (Leaf)) (Node (3) (Leaf) (Leaf)))
                    (Node (1) (Leaf) (Node (2) (Leaf) (Leaf))),
           Node (0) (Node (0) (Node (0) (Leaf) (Leaf)) (Node (1) (Leaf) (Leaf)))
                    (Node (2) (Node (3) (Leaf) (Leaf)) (Node (0) (Leaf) (Leaf))),
           Node (2) (Node (2) (Leaf) (Leaf)) (Node (1) (Node (2) (Leaf) (Leaf))
                                                       (Node (2) (Leaf) (Leaf))),
           Node (2) (Node (3) (Node (2) (Leaf) (Leaf)) (Leaf))
                    (Node (0) (Node (2) (Leaf) (Leaf)) (Leaf)),
           Leaf,
           Node (2) (Node (3) (Node (3) (Leaf) (Leaf)) (Leaf)) (Leaf),
           Leaf,
           Node (1) (Leaf) (Leaf),
           Leaf,
           Node (1) (Node (2) (Leaf) (Node (3) (Leaf) (Leaf)))
                    (Node (0) (Leaf) (Node (1) (Leaf) (Leaf))),
           Leaf,
           Node (3) (Node (0) (Node (0) (Leaf) (Leaf)) (Leaf))
                    (Node (0) (Leaf) (Node (2) (Leaf) (Leaf))),
           Node (2) (Node (2) (Node (0) (Leaf) (Leaf)) (Leaf))
                    (Node (1) (Leaf) (Node (2) (Leaf) (Leaf))),
           Leaf ]
*)

(** This looks better. *)

이제 분포가 한결 낫다.

(** **** Exercise: 2 stars, standard (genListSized)

**** 연습문제: 별 2개, 표준 (genListSized)

    Write a sized generator for lists, following [genTreeSized']. *)

[genTreeSized']를 참고해 크기를 인자로 받는 리스트 생성기를 작성해 보자.

(* FILL IN HERE

    [] *)

(** **** Exercise: 3 stars, standard (genColorOption)

**** 연습문제: 별 3개, 표준 (genColorOption)

    Write a custom generator for values of type [option color].  Make
    it generate [None] about 1/10th of the time, and make it generate
    [Some Red] three times as often as the other colors. *)

[option color] 값을 만드는 생성기를 작성해 보자. 대략 10번 중 1번은 [None]이 나오고, [Some Red]는
다른 색 각각보다 세 배 자주 나오게 한다.

(* FILL IN HERE

    [] *)

-/

def genListSized (n : Nat) (g : G α) : G (List α) := by sorry
def genColorOption : G (Option Color) := by sorry

/-
(* ================================================================= *)
(** ** Checkers *)

** 검사기

(** To showcase how such generators can be used to find
    counterexamples, suppose we define a function for "mirroring" a
    tree -- swapping its left and right subtrees recursively. *)

이런 생성기로 반례를 어떻게 찾을까? 두 서브트리의 위치를 재귀적으로 맞바꾸어 트리를 거울에 비춘
모양으로 만드는 함수를 정의해 보자.

Fixpoint mirror {A : Type} (t : Tree A) : Tree A :=
  match t with
    | Leaf => Leaf
    | Node x l r => Node x (mirror r) (mirror l)
  end.

(** To formulate a property about [mirror], we need a structural
    equality test on trees.  We can obtain that with minimal effort
    using the [Dec] typeclass and the [dec_eq] tactic. *)

[mirror]의 성질을 표현하려면 두 트리의 구조가 같은지 검사해야 한다. [Dec] 타입클래스와 [dec_eq]
전술을 쓰면 손쉽게 이 검사를 얻을 수 있다.

#[export] Instance eq_dec_tree (t1 t2 : Tree nat) : Dec (t1 = t2).
Proof. constructor; dec_eq. Defined.

(** We expect that mirroring a tree twice should yield the original
    tree.  *)

트리를 두 번 뒤집으면 원래 트리로 돌아올 것이다.

Definition mirrorP (t : Tree nat) := (mirror (mirror t)) = t?.

-/

def mirror : Tree α → Tree α
  | .leaf => .leaf
  | .node x l r => .node x (mirror r) (mirror l)

def mirrorP (t : Tree Nat) := decide (mirror (mirror t) = t)

theorem mirror_involutive (t : Tree α) : mirror (mirror t) = t := by
  induction t with
  | leaf => rfl
  | node x l r ihl ihr => simp [mirror, ihl, ihr]

/-
(** Now we want to use our generator to create a lot of random trees
    and, for each one, check whether [mirrorP] returns [true] or
    [false].

이제 생성기로 무작위 트리를 많이 만들고 각 트리에서 [mirrorP]가 [true]와 [false] 중 어느 값을
돌려주는지 검사하고 싶다.

    Another way to say this is that we want to use [mirrorP] to build
    a _generator for test results_.

달리 말하면 [mirrorP]를 이용해 테스트 결과를 만드는 생성기를 구성하려는 것이다.

    Let's see how this works. *)

어떻게 동작하는지 살펴보자.

(** (Let's open a playground module so we can show simplified
    versions of the actual QuickChick definitions.) *)

실제 QuickChick 정의를 단순화해서 살펴볼 수 있도록 실습용 모듈을 연다.

Module CheckerPlayground1.

(** First, we need a type of test results -- let's call it [Result].
    For the moment, think of [Result] as just an enumerated type with
    constructors [Success] and [Failure].  *)

우선 테스트 결과를 담을 타입 [Result]가 필요하다. 지금은 생성자가 [Success]와 [Failure] 두
개뿐인 열거형이라고 생각하자.

Inductive Result := Success | Failure.

#[export] Instance showResult : Show Result :=
  {
    show r := match r with Success => "Success" | Failure => "Failure" end
  }.

(** Then we can define the type [Checker] to be [G Result]. *)

그러면 [Checker]를 [G Result]로 정의할 수 있다.

Definition Checker := G Result.

(** That is, a [Checker] embodies some way of performing a randomized
    test of the truth of some proposition, which, when applied to a
    random seed, will yield either [Success] (meaning that the
    proposition survived this test) or [Failure] (meaning that this
    test demonstrates that the proposition was false).

[Checker]는 어떤 명제가 참인지 무작위로 검사하는 방법을 나타낸다. 난수 시드를 넘기면 [Success]
또는 [Failure]를 돌려준다. [Success]는 이번 테스트를 통과했다는 뜻이고, [Failure]는 이번
테스트가 명제가 거짓임을 보였다는 뜻이다.

    Sampling a [Checker] many times with different seeds will cause
    many different tests to be performed. *)

[Checker]에 서로 다른 시드를 여러 번 주어 샘플링하면 여러 테스트가 실행된다.

(** To check [mirrorP], we'll need a way to build a [Checker] out of a
    function from trees to booleans.

[mirrorP]를 검사하려면 트리를 불리언으로 보내는 함수에서 [Checker]를 만들 수 있어야 한다.

    Actually, we will be wanting to build [Checker]s based on many
    different types.  So let's begin by defining a typeclass
    [Checkable], where an instance for [Checkable A] will provide a
    way of converting an [A] into a [Checker]. *)

앞으로는 여러 타입에서 [Checker]를 만들어야 한다. [Checkable] 타입클래스를 정의하고
[Checkable A]의 인스턴스가 [A] 값을 [Checker]로 변환하는 방법을 제공하도록 하자.

Class Checkable A :=
  {
    checker : A -> Checker
  }.

(** It is easy to give a [bool] instance for [Checkable]. *)

[bool]의 [Checkable] 인스턴스는 간단하다.

#[export] Instance checkableBool : Checkable bool :=
  {
    checker b := if b then ret Success else ret Failure
  }.

(** That is, the boolean value [true] passes every test we might
    subject it to (i.e., the result of [checker] is a [G] that returns
    [true] for every seed), while [false] fails all tests. *)

불리언 값 [true]는 어떤 테스트도 통과한다. 즉, [checker]의 결과는 모든 시드에서 [true]를
돌려주는 [G]다. 반면 [false]는 모든 테스트에서 실패한다.

(** Let's see what happens if we sample checkers for our favorite
    booleans, [true] and [false].  *)

친숙한 두 불리언 값 [true]와 [false]의 검사기를 샘플링해 보자.

(** (We need to exit the playground so that we can do [Sample]:
    because [Sample] is implemented internally via extraction to
    OCaml, which usually does not work from inside a [Module].) *)

[Sample]은 내부에서 OCaml 코드 추출을 사용하는데, 보통 [Module] 안에서는 이 추출이 동작하지
않는다. 따라서 [Sample]을 실행하기 전에 실습용 모듈을 닫는다.

End CheckerPlayground1.

(* Sample (CheckerPlayground1.checker true).

     ===>
      [Success, Success, Success, Success, Success, Success, Success,
       Success, Success, Success, Success]
*)

(* Sample (CheckerPlayground1.checker false).

     ===>
      [Failure, Failure, Failure, Failure, Failure, Failure, Failure,
       Failure, Failure, Failure, Failure]
*)

(** What we've done so far may look a a bit strange, since these
    checkers always generate the same results.  We'll make things more
    interesting in a bit, but first let's pause to define one more
    basic instance of [Checkable]. *)

지금까지 본 검사기는 언제나 같은 결과를 내므로 조금 이상해 보일 수 있다. 곧 더 흥미로운 예를 볼
텐데, 그 전에 [Checkable]의 기본 인스턴스를 하나 더 정의하자.

(** A decidable [Prop] is not too different from a boolean, so we
    should be able to build a checker from that too. *)

판정 가능한 [Prop]은 불리언과 비슷하므로 여기서도 검사기를 만들 수 있다.

Module CheckerPlayground2.
Export CheckerPlayground1.

#[export] Instance checkableDec `{P : Prop} `{Dec P} : Checkable P :=
  {
    checker p := if P? then ret Success else ret Failure
  }.

(** (The definition looks a bit strange since it doesn't use its
    argument [p].  The intuition is that all the information in [p] is
    already encoded in [P]!) *)

정의가 인자 [p]를 쓰지 않아 이상해 보일 수 있다. [p]에 담긴 정보가 이미 [P]에 들어 있다고
생각하면 된다.

(** Now suppose we pose a couple of (decidable) conjectures: *)

이제 판정 가능한 추측 두 개를 세워 보자.

Conjecture c1 : 0 = 42.
Conjecture c2 : 41 + 1 = 42.

End CheckerPlayground2.

(** The somewhat astononishing thing about the [Checkable] instance
    for decidable [Prop]s is that, even though these are
    _conjectures_ (we haven't proved them, so the "evidence" that Rocq
    has for them internally is just an uninstantiated "evar"), we can
    still build checkers from them and sample from these
    checkers! (Why?  Technically, it is because the [Checkable]
    instance for decidable properties does not look at its
    argument.) *)

판정 가능한 [Prop]에 대한 [Checkable] 인스턴스에는 흥미로운 점이 있다. 이 둘은 아직 증명하지
않은 추측이어서 Rocq이 내부에 가진 ‘증거’는 값이 정해지지 않은 ‘evar’일 뿐이다. 그래도 검사기를
만들어 샘플링할 수 있다. 판정 가능한 성질의 [Checkable] 인스턴스는 인자로 받은 증거를 들여다보지
않기 때문이다.

(*  Sample (CheckerPlayground1.checker CheckerPlayground2.c1).

     ===>
      [Failure, Failure, Failure, Failure, Failure, Failure, Failure,
       Failure, Failure, Failure, Failure]
*)

(* Sample (CheckerPlayground1.checker CheckerPlayground2.c2).

     ===>
      [Success, Success, Success, Success, Success, Success, Success,
       Success, Success, Success, Success]
*)

(** Again, the intuition is that, although we didn't present
    proofs (and could not have, in the first case!), Rocq already
    "knows" either a proof or a disproof of each of these conjectures
    because they are decidable. *)

증명을 직접 주지 않았고 첫 번째 추측에는 증명을 줄 수도 없다. 그래도 두 추측 모두 판정
가능하므로 Rocq은 이미 각 추측을 증명하거나 반증하는 방법을 ‘안다’고 볼 수 있다.

Module CheckerPlayground3.
Import CheckerPlayground2.

(** Now let's go back to [mirrorP].

이제 [mirrorP]로 돌아가자.

    We have seen that the result of [mirrorP] is [Checkable].  What we
    need is a way to take a function returning a checkable thing and
    make the function itself checkable.

[mirrorP]의 결과가 [Checkable]이라는 사실은 확인했다. 이제는 검사 가능한 값을 돌려주는 함수
자체를 검사할 수 있도록 만들 차례다.

    We can easily do this, as long as the argument type of the
    function is something we know how to generate! *)

함수의 인자 타입에 맞는 값을 생성할 수만 있다면 쉽게 할 수 있다.

Definition forAll {A B : Type} `{Checkable B}
             (g : G A) (f : A -> B)
           : Checker :=
  a <- g ;;
  checker (f a).

End CheckerPlayground3.

(** Let's try this out!

직접 해 보자.

    First, let's revisit our color example to execute a simple check.
    We can define a boolean test that returns [true] for [Red] and
    [false] for other colors. *)

먼저 색 예제로 간단한 검사를 해 보자. [Red]에는 [true]를, 다른 색에는 [false]를 돌려주는 불리언
검사를 정의한다.

Definition isRed c :=
  match c with
    Red => true
  | _ => false
  end.

(** Since we can generate elements of [color] and we have a
    [Checkable] instance for [bool], we can apply [forAll] to [isRed]
    and sample from the resulting [Checker] to run some tests. *)

[color] 값을 생성할 수 있고 [bool]에는 [Checkable] 인스턴스가 있으므로, [forAll]을 [isRed]에
적용한 후 그 결과인 [Checker]를 샘플링해 테스트할 수 있다.

(* Sample (CheckerPlayground3.forAll genColor isRed).

     ===>
      [Success, Failure, Failure, Failure, Success, Failure,
       Failure, Success, Failure, Failure, Success]
*)

(** Looks like not all colors are [Red].

모든 색이 [Red]인 것은 아닌 모양이다.

    Good to know. *)

한 가지는 확인했다.

(** Now back to a more realistic example. What about [mirrorP]? *)

이제 조금 더 현실적인 예인 [mirrorP]를 살펴보자.

(*
Sample (CheckerPlayground3.forAll
          (genTreeSized' 3 (choose(0,3)))
          mirrorP).
*)
(**

     ===>
      [Success, Success, Success, Success, Success, Success, Success,
       Success, Success, Success, Success]
*)

(** Excellent: It looks like many tests are succeeding -- maybe the
    property is true. *)

많은 테스트를 통과했다. 이 성질은 참일지도 모른다.

(** Let's instead try defining a bad property and see if we can detect
    that it's bad... *)

이번에는 일부러 잘못된 성질을 정의하고 문제를 찾아내는지 확인해 보자.

Definition faultyMirrorP (t : Tree nat) := (mirror t) = t ?.
-/

namespace CheckerPlayground1

inductive Result where
  | success | failure
  deriving Repr, DecidableEq

abbrev Checker := G Result

class Checkable (α : Type) where
  checker : α → Checker

instance : Checkable Bool := ⟨fun b => pure (if b then .success else .failure)⟩

end CheckerPlayground1

namespace CheckerPlayground2

def checkProp (p : Prop) [Decidable p] : CheckerPlayground1.Checker :=
  CheckerPlayground1.Checkable.checker (decide p)

def c1 := checkProp (0 = 42)
def c2 := checkProp (41 + 1 = 42)

end CheckerPlayground2

namespace CheckerPlayground3

def forAll [CheckerPlayground1.Checkable β] (g : G α) (f : α → β) :
    CheckerPlayground1.Checker := do
  let x ← g
  CheckerPlayground1.Checkable.checker (f x)

end CheckerPlayground3

def isRed : Color → Bool
  | .red => true
  | _ => false

def colorExample := CheckerPlayground3.forAll genColor isRed

def faultyMirrorP (t : Tree Nat) := decide (mirror t = t)

/-

(*
Sample (CheckerPlayground3.forAll
          (genTreeSized' 3 (choose(0,3)))
          faultyMirrorP).
*)
(**

     ===>
      [Failure, Success, Failure, Success, Success, Success, Failure,
       Success, Failure, Failure, Success]
*)

(** Great -- looks like a good number of tests are failing now, as
    expected. *)

예상대로 꽤 많은 테스트가 실패한다.

(** There's only one little issue: What _are_ the tests that are
    failing?  We can tell by looking at the samples that the property
    is bad, but we can't see the counterexamples!

한 가지 아쉬운 점이 있다. 도대체 어떤 입력에서 실패했을까? 샘플을 보면 성질이 잘못됐다는 사실은
알 수 있지만 반례 자체는 볼 수 없다.

    We can fix this by going back to the beginning and enriching the
    [Result] type to keep track of failing counterexamples. *)

처음으로 돌아가 [Result] 타입에 실패를 일으킨 반례도 기록하도록 바꾸면 된다.

Module CheckerPlayground4.

Inductive Result :=
  | Success : Result
  | Failure : forall {A} `{Show A}, A -> Result.

#[export] Instance showResult : Show Result :=
  {
    show r := match r with
                Success => "Success"
              | Failure a => "Failure: " ++ show a
              end
  }.

Definition Checker := G Result.

Class Checkable A :=
  {
    checker : A -> Checker
  }.

#[export] Instance showUnit : Show unit :=
  {
    show u := "tt"
  }.

(** The failure cases in the [bool] and [Dec] checkers don't need to
    record anything except the [Failure], so we put [tt] (the sole
    value of type [unit]) as the "failure reason." *)

[bool]과 [Dec]의 검사기는 실패 시 [Failure] 외에 기록할 정보가 없다. 그래서 [unit] 타입의 유일한
값 [tt]를 ‘실패 이유’로 넣는다.

#[export] Instance checkableBool : Checkable bool :=
  {
    checker b := if b then ret Success else ret (Failure tt)
  }.

#[export] Instance checkableDec `{P : Prop} `{Dec P} : Checkable P :=
  {
    checker p := if P? then ret Success else ret (Failure tt)
  }.

(** The interesting case is the [forAll] combinator.  Here, we _do_
    have some useful information to record in the failure case --
    namely, the argument that caused the failure. *)

[forAll] 조합기에는 실패할 때 기록할 정보가 있다. 바로 실패를 일으킨 인자다.

Definition forAll {A B : Type} `{Show A} `{Checkable B}
                  (g : G A) (f : A -> B)
                : Checker :=
  a <- g ;;
  r <- checker (f a) ;;
  match r with
    Success => ret Success
  | Failure b => ret (Failure (a,b))
  end.

(** Note that, rather than just returning [Failure a], we package up
    [a] together with [b], which explains the reason for the failure
    of [f a].  This allows us to write several [forAll]s in sequence
    and capture all of their results in a nested tuple. *)

그냥 [Failure a]를 돌려주지 않고 [a]를 [f a]가 실패한 이유인 [b]와 묶는다. 이렇게 하면 [forAll]을
여러 번 이어 써도 모든 결과가 중첩된 튜플에 남는다.

End CheckerPlayground4.

(*
Sample (CheckerPlayground4.forAll
          (genTreeSized' 3 (choose(0,3)))
          faultyMirrorP).
*)
(**

     ===>
      [Failure: (Node (2) (Node (3) (Node (2) (Leaf) (Leaf)) (Leaf))
                          (Node (0) (Node (2) (Leaf) (Leaf)) (Leaf)), tt),
      Success,
      Failure: (Node (2) (Node (3) (Node (3) (Leaf) (Leaf)) (Leaf)) (Leaf), tt),
      Success, Success, Success,
      Failure: (Node (1) (Node (2) (Leaf) (Node (3) (Leaf) (Leaf)))
                         (Node (0) (Leaf) (Node (1) (Leaf) (Leaf))), tt),
      Success,
      Failure: (Node (3) (Node (0) (Node (0) (Leaf) (Leaf)) (Leaf))
                         (Node (0) (Leaf) (Node (2) (Leaf) (Leaf))), tt),
      Failure: (Node (2) (Node (2) (Node (0) (Leaf) (Leaf)) (Leaf))
                         (Node (1) (Leaf) (Node (2) (Leaf) (Leaf))), tt),
      Success]
*)

(** The bug is found several times and actual counterexamples are
    reported: nice! *)

오류를 여러 차례 발견했고 이번에는 실제 반례도 볼 수 있다.

(** Sampling repeatedly from a generator is just what the [QuickChick]
    command does, except that, instead of running a fixed number of
    tests and returning their results in a list, it runs tests only
    until the first counterexample is found. *)

[QuickChick] 명령도 생성기를 반복해서 샘플링한다. 다만 정해진 횟수만큼 실행해 결과를 리스트로
모으는 대신, 첫 번째 반례를 찾으면 멈춘다.

(*
QuickChick
  (forAll
     (genTreeSized' 3 (choose(0,3)))
     faultyMirrorP).
*)
(**

     ===>
     QuickChecking (forAll (genTreeSized' 3 (choose (0, 3))) faultyMirrorP)

     Node (0) (Node (0) (Node (2) (Leaf) (Leaf))
                        (Node (1) (Leaf) (Leaf)))
              (Node (1) (Node (0) (Leaf) (Leaf)) (Leaf))

     *** Failed after 1 tests and 0 shrinks. (0 discards)
*)

(** However, these counterexamples themselves still leave something to
    be desired: they are all _much_ larger than is really needed to
    illustrate the bad behavior of [faultyMirrorP].

그런데 이 반례들도 아직 아쉽다. [faultyMirrorP]가 왜 잘못됐는지 보이는 데 필요한 것보다 훨씬
크다.

    This is where _shrinking_ comes in. *)

이때 쓰는 기법이 축소다.

(* ################################################################# *)
(** * Shrinking *)

* 축소

(** Shrinking (sometimes known as "delta debugging") is a process
    that, given a counterexample to some property, searches (greedily)
    for smaller counterexamples.

축소는 어떤 성질의 반례에서 시작해 더 작은 반례를 탐욕적으로 찾는 과정이다. ‘델타
디버깅’이라고도 한다.

    Given a shrinking function [s] of type [A -> list A] and a value
    [x] of type [A] that is known to falsify some property [P],
    QuickChick tries [P] on all members of [s x] until it finds
    another counterexample.  It repeats this process, starting from
    the new counterexample, until it reaches a point where [x] fails
    property [P] but every element of [s x] succeeds.  This [x] is a
    "locally minimal" counterexample. *)

타입이 [A -> list A]인 축소 함수 [s]와 성질 [P]의 반례인 [A] 값 [x]가 있다고 하자. QuickChick은
[s x]의 원소에 차례로 [P]를 검사해 다른 반례를 찾는다. 새 반례에서 이 과정을 반복하다가, [x]는
[P]를 만족하지 않지만 [s x]의 원소는 모두 [P]를 만족하면 멈춘다. 이렇게 얻은 [x]를 ‘국소적으로
최소인’ 반례라고 한다.

(** Clearly, this greedy algorithm only work if all elements of
    [s x] are strictly "smaller" than [x] for all [x] -- that is,
    there should be some total order on the type of [x] such that [s]
    is strictly decreasing in this order.  This is the basic
    correctness requirement for a shrinker.  It is guaranteed by all
    the shrinkers that QuickChick derives automatically, but ifyou
    roll your own shrinkers you need to be careful to maintain it. *)

이 탐욕 알고리즘이 제대로 작동하려면 모든 [x]에 대해 [s x]의 원소 각각이 [x]보다 엄격히 ‘작아야’
한다. 즉, [x]의 타입에 전순서가 있고, 그 순서에서 [s]가 만드는 값은 항상 작아져야 한다. 이는
축소기의 기본 정확성 조건이다. QuickChick이 자동으로 유도한 축소기는 모두 이 조건을 보장하지만,
직접 작성할 때는 스스로 지켜야 한다.

(** Here is a shrinker for [color]s. *)

다음은 [color]의 축소기다.

#[export] Instance shrinkColor : Shrink color :=
  {
    shrink c :=
      match c with
      | Red => [ ]
      | Green => [ Red ]
      | Blue => [ Red; Green ]
      | Yellow => [ Red; Green; Blue ]
      end
  }.

(** Most of the time, shrinking functions should try to return
    elements that are "just one step" smaller than the one they are
    given. For example, consider the default shrinking function for
    lists provided by QuickChick. *)

대개 축소 함수는 입력보다 ‘한 단계만’ 작은 값들을 돌려주는 편이 좋다. QuickChick의 기본 리스트
축소기를 살펴보자.

Print shrinkList.
(**

     ===>
       shrinkList =
         fun (A : Type) (H : Shrink A) =>
            {| shrink := shrinkListAux shrink |}
       : forall A : Type, Shrink A -> Shrink (list A)

*)

Print shrinkListAux.
(**

     ===>
       shrinkListAux =
         fix shrinkListAux (A : Type) (shr : A -> list A) (l : list A) :
           list (list A) :=
           match l with
           | [] => []
           | x :: xs =>
               ((xs :: map (fun xs' : list A => x :: xs')
                           (shrinkListAux A shr xs)) ++
                map (fun x' : A => x' :: xs) (shr x))
           end
       : forall A : Type, (A -> list A) -> list A -> list (list A)
*)

(** An empty list cannot be shrunk, as there is no smaller list.  A
    cons cell can be shrunk in three ways: by returning the tail of
    the list, by shrinking the tail of the list and keeping the same
    head, or by shrinking the head and keeping the same tail. By
    induction, this process can generate all smaller lists.

빈 리스트보다 작은 리스트는 없으므로 빈 리스트는 줄이지 못한다. 원소가 있는 리스트는 세 가지
방법으로 줄일 수 있다. 첫 원소를 제거하고 꼬리만 남기거나, 첫 원소를 유지하면서 꼬리를 줄이거나,
꼬리를 유지하면서 첫 원소를 줄인다. 귀납적으로 보면 이 과정을 반복해 더 작은 리스트를 모두 만들
수 있다.

    (Pro tip: One refinement to the advice that shrinkers should
    return "one step smaller" values is that, for potentially large
    data structures, it can sometimes greatly improve performance if a
    shrinker returns not only all the "slightly smaller" structures
    but also one or two "much smaller" structures.  E.g. for a number
    [x] greater than [2], we might shrink to [0; x div 2; pred x].) *)

실용적인 요령도 있다. 커질 수 있는 자료구조에서는 ‘조금 작은’ 후보를 모두 반환하면서 ‘훨씬 작은’
후보도 한두 개 넣으면 성능이 크게 좋아질 때가 있다. 예를 들어 [2]보다 큰 수 [x]의 축소 후보로
[0; x div 2; pred x]를 쓸 수 있다.

(** Writing a shrinking instance for trees is equally straightforward:
    we don't shrink [Leaf]s, while for [Node]s we can either return
    the left or right subtree, or shrink the payload, or shrink one of
    the subtrees. *)

트리의 축소 인스턴스도 비슷하다. [Leaf]는 줄이지 않고, [Node]는 왼쪽이나 오른쪽 서브트리만
남기거나 저장된 값이나 서브트리 하나를 줄인다.

Open Scope list.
Fixpoint shrinkTreeAux {A}
              (s : A -> list A) (t : Tree A)
            : list (Tree A) :=
  match t with
    | Leaf => []
    | Node x l r => [l] ++ [r] ++
                    map (fun x' => Node x' l r) (s x) ++
                    map (fun l' => Node x l' r) (shrinkTreeAux s l) ++
                    map (fun r' => Node x l r') (shrinkTreeAux s r)
  end.

#[export] Instance shrinkTree {A} `{Shrink A} : Shrink (Tree A) :=
  {| shrink x := shrinkTreeAux shrink x |}.

-/

namespace CheckerPlayground4

inductive Result where
  | success
  | failure (arguments : List String)
  deriving Repr

abbrev Checker := G Result

class Checkable (α : Type) where
  checker : α → Checker

instance : Checkable Bool := ⟨fun b => pure (if b then .success else .failure [])⟩
instance : Checkable Checker := ⟨id⟩

def forAll [Repr α] [Checkable β] (g : G α) (f : α → β) : Checker := do
  let a ← g
  match ← Checkable.checker (f a) with
  | .success => pure .success
  | .failure args => pure (.failure (reprStr a :: args))

def treeExample := forAll (genTreeSized' 3 (choose 0 3)) faultyMirrorP

end CheckerPlayground4

def shrinkTreeAux (shrink : α → List α) : Tree α → List (Tree α)
  | .leaf => []
  | .node x l r =>
    [l, r] ++ (shrink x).map (fun y => .node y l r) ++
      (shrinkTreeAux shrink l).map (fun t => .node x t r) ++
      (shrinkTreeAux shrink r).map (fun t => .node x l t)

instance [Shrink α] : Shrink (Tree α) := ⟨shrinkTreeAux Shrink.shrink⟩

/-
(** With [shrinkTree] in hand, we can use the [forAllShrink] property
    combinator, a variant of [forAll] that takes a shrinker as an
    additional argument, to test properties like [faultyMirrorP]. *)

[shrinkTree]가 생겼으니 [forAll]에 축소기 인자를 추가한 속성 조합기 [forAllShrink]로
[faultyMirrorP] 같은 성질을 검사할 수 있다.

(*
  QuickChick
       (forAllShrink
          (genTreeSized' 5 (choose (0,5)))
          shrink
          faultyMirrorP).
*)
(**

     ===>
       Node (0) (Leaf) (Node (0) (Leaf) (Leaf))

       *** Failed! After 1 tests and 8 shrinks
*)

(** We now get a quite simple counterexample (in fact, one of two
    truly minimal ones), from which it is easy to see that the bad
    behavior occurs when the subtrees of a [Node] are different. *)

이제 아주 간단한 반례가 나온다. 실제로 두 개뿐인 진짜 최소 반례 가운데 하나다. [Node]의 두
서브트리가 서로 다를 때 문제가 생긴다는 사실이 한눈에 보인다.

(* ================================================================= *)
(** ** Exercise: Ternary Trees *)

** 연습문제: 삼진 트리

(** For a comprehensive but still fairly simple exercise involving
    most of what we have seen, let's consider ternary trees, whose
    nodes have three childen instead of two. *)

지금까지 본 내용 대부분을 활용하면서도 비교적 간단한 연습문제를 풀어 보자. 각 노드의 자식이 둘이
아니라 셋인 삼진 트리를 사용한다.

Inductive TernaryTree A :=
| TLeaf : TernaryTree A
| TNode :
    A -> TernaryTree A -> TernaryTree A -> TernaryTree A -> TernaryTree A.

Arguments TLeaf {A}.
Arguments TNode {A} _ _ _ _.

(** Also consider the following (faulty?) mirror function. We'll want to do some
    testing to see what we can find about this function. *)

다음의 뒤집기 함수도 살펴보자. 혹시 잘못된 곳이 있을까? 테스트로 무엇을 알아낼 수 있는지 확인해
보자.

Fixpoint tern_mirror {A : Type} (t : TernaryTree A) : TernaryTree A :=
  match t with
    | TLeaf => TLeaf
    | TNode x l m r => TNode x (tern_mirror r) m (tern_mirror l)
  end.

-/

inductive TernaryTree (α : Type) where
  | leaf
  | node (x : α) (l m r : TernaryTree α)
  deriving Repr, DecidableEq

def ternMirror : TernaryTree α → TernaryTree α
  | .leaf => .leaf
  | .node x l m r => .node x (ternMirror r) m (ternMirror l)

/-
(** **** Exercise: 1 star, standard (show_tern_tree)

**** 연습문제: 별 1개, 표준 (show_tern_tree)

    Write a [Show] instance for Ternary Trees. *)

삼진 트리의 [Show] 인스턴스를 작성해 보자.

(* FILL IN HERE

    [] *)

(** **** Exercise: 2 stars, standard (gen_tern_tree)

**** 연습문제: 별 2개, 표준 (gen_tern_tree)

    Write a generator for ternary trees. *)

삼진 트리 생성기를 작성해 보자.

(* FILL IN HERE *)

(** The following line should generate a bunch of nat ternary trees. *)

다음 줄을 실행하면 자연수를 담은 삼진 트리가 여러 개 생성되어야 한다.
(* Sample (@genTernTreeSized nat 3 (choose (0,10))).

    [] *)

(** **** Exercise: 2 stars, standard (shrink_tern_tree)

**** 연습문제: 별 2개, 표준 (shrink_tern_tree)

    Write a shrinker for ternary trees. *)

삼진 트리의 축소기를 작성해 보자.

(* FILL IN HERE

    [] *)

(** From the root node, we can define a path in a ternary tree by first
    defining a direction corresponding to a choice of child tree... *)

삼진 트리의 루트에서 출발하는 경로를 정의해 보자. 먼저 어느 자식으로 내려갈지를 나타내는 방향을
정의한다.

-/

def showTernTree [ToString α] (t : TernaryTree α) : String := by sorry
def genTernTree (size : Nat) (g : G α) : G (TernaryTree α) := by sorry
def shrinkTernTree (s : α → List α) (t : TernaryTree α) : List (TernaryTree α) := by sorry

/-
Inductive direction := Left | Middle | Right.

(** A direction tells us which child node we wish to visit. The
    [traverse_node] function uses a [direction] to visit the
    corresponding child. *)

방향은 방문할 자식을 가리킨다. [traverse_node] 함수는 [direction]을 받아 해당 자식으로 이동한다.

Definition traverse_node {A} (t:direction) (l m r: TernaryTree A) :=
  match t with
  | Left => l
  | Middle => m
  | Right => r
  end.

(** A [path] in a ternary tree is a list of [direction]s. *)

삼진 트리의 경로 [path]는 [direction]의 리스트다.
Definition path := list direction.

(** We can traverse a path by iterating over the [direction]s in the
    path and traversing the corresponding nodes. *)

경로에 적힌 [direction]을 차례로 읽고 해당 노드로 이동하면 경로를 따라갈 수 있다.

Fixpoint traverse_path {A} (p:path) (t: TernaryTree A) :=
  match t with
  | TLeaf =>
    TLeaf
  | TNode x l m r =>
    match p with
    | h :: tl => traverse_path tl (traverse_node h l m r)
    | [] => t
    end
  end.

(** And we can mirror a path by simply swapping left and
    right throughout. *)

경로를 좌우로 뒤집으려면 경로 전체에서 왼쪽과 오른쪽을 맞바꾸면 된다.

Definition path_mirror := map (fun t => match t with
                                     | Left => Right
                                     | Right => Left
                                     | _ => t
                                     end).

(** Before we can state some properties about paths in ternary trees, it's
    useful to have a decidable equality for ternary trees of [nat]s. *)

삼진 트리의 경로에 관한 성질을 기술하기 전에 [nat] 값을 담은 삼진 트리의 동등성을 판정할 수 있게
해 두자.

#[export] Instance eq_dec_tern_tree (t1 t2 : TernaryTree nat) : Dec (t1 = t2).
Proof. constructor; dec_eq. Defined.

(** Traversing a path in a tree should be the same as traversing the
    mirror of the path in the mirror of the tree, just with a mirrored
    tree result. *)

원래 트리에서 경로를 따라간 결과와, 트리와 경로를 모두 뒤집은 뒤 그 경로를 따라간 결과는 서로
거울상이 되어야 한다.

Definition tern_mirror_path_flip (t:TernaryTree nat) (p:path) :=
  (  traverse_path p t
   = tern_mirror (traverse_path (path_mirror p) (tern_mirror t))) ?.

(** Before using this property to test [tern_mirror], we'll need to be

이 성질로 [tern_mirror]를 검사하려면
-/

inductive Direction where
  | left | middle | right
  deriving Repr, DecidableEq

abbrev Path := List Direction

def traverseNode : Direction → TernaryTree α → TernaryTree α → TernaryTree α → TernaryTree α
  | .left, l, _, _ => l
  | .middle, _, m, _ => m
  | .right, _, _, r => r

def traversePath : Path → TernaryTree α → TernaryTree α
  | [], t => t
  | _ :: _, .leaf => .leaf
  | d :: ds, .node _ l m r => traversePath ds (traverseNode d l m r)

def pathMirror (p : Path) : Path := p.map fun d =>
  match d with
  | .left => .right
  | .right => .left
  | .middle => .middle

def ternMirrorPathFlip (t : TernaryTree Nat) (p : Path) : Bool :=
  decide (traversePath p t = ternMirror (traversePath (pathMirror p) (ternMirror t)))

/-
    able to generate, show, and shrink paths. To start, we'll derive
    those For [directions]. The [Show] and [G] definitions for
    [direction] are simple to write; the [shrink] will by default go
    left. *)

경로를 생성하고 출력하고 축소할 수 있어야 한다. 먼저 [directions]에 이 연산들을 정의하자.
[direction]에 대한 [Show]와 [G]는 간단하다. [shrink]는 기본적으로 왼쪽 방향을 택한다.

#[export] Instance showDirection : Show direction :=
  {| show x :=
       match x with
       | Left => "Left"
       | Middle => "Middle"
       | Right => "Right"
       end |}.

Definition genDirection : G direction :=
  elems [Left; Middle; Right].

#[export] Instance shrinkDirection : Shrink direction :=
  {| shrink d :=
       match d with
       | Left => []
       | Right | Middle => [Left]
       end |}.

(** For generating a list of paths, we'll use the built-in function
    [listOf], which takes a generator for a type and generates lists
    of elements of that type.  We do the same for [show] and [shrink]
    with [showList] and [shrinkList] respectively. *)

경로를 이루는 리스트는 내장 함수 [listOf]로 생성한다. 이 함수는 한 타입의 생성기를 받아 그
타입의 원소로 이루어진 리스트를 만든다. [show]에는 [showList]를, [shrink]에는 [shrinkList]를
사용한다.

#[export] Instance showPath : Show path := showList.

#[export] Instance genPath : Gen path :=
  {arbitrary := listOf genDirection }.

#[export] Instance shrinkPath : Shrink path := shrinkList.

-/

def genDirection : G Direction := elems .left [.left, .middle, .right]

instance : Shrink Direction where
  shrink
    | .left => []
    | _ => [.left]

instance : Gen Direction := ⟨genDirection⟩
instance [Gen α] : GenSized (Tree α) := ⟨fun n => genTreeSized' n Gen.arbitrary⟩

/-- Instances filled in by the learner in the ternary-tree exercise. -/
-- 삼진 트리 연습문제에서 학습자가 직접 채울 인스턴스다.
def genSizedTernary [Gen α] : GenSized (TernaryTree α) := by sorry
def shrinkTernary [Shrink α] : Shrink (TernaryTree α) := by sorry

def genPath : G Path := listOf genDirection

/-
(** **** Exercise: 4 stars, standard (bug_finding_tern_tree)

**** 연습문제: 별 4개, 표준 (bug_finding_tern_tree)

    Using [genTernTreeSized] and [shrinkTernTree] find (and fix!) any
    bugs in [tern_mirror]. *)

[genTernTreeSized]와 [shrinkTernTree]로 [tern_mirror]에 오류가 있는지 찾아보고, 발견하면 수정해
보자.

(* FILL IN HERE

    [] *)

(* ################################################################# *)
(** * Putting it all Together *)

* 구성 요소 연결하기

(** Now we've got pretty much all the basic machinery we need, but the
    way we write properties -- using [forAllShrink] and explicitly
    providing generators and shrinkers -- is still heavier than it
    needs to be.  We can use a bit more typeclass magic to further
    lighten things.

기본 도구는 거의 다 갖췄다. 다만 성질을 작성할 때마다 [forAllShrink]에 생성기와 축소기를 하나씩
넘기는 일은 번거롭다. 타입클래스를 조금 더 활용해 보자.

    First, we introduce a typeclass [Gen A] with a single operator
    [arbitrary] of type [G A]. *)

먼저 타입이 [G A]인 연산 [arbitrary] 하나만 가진 타입클래스 [Gen A]를 도입한다.

Module DefineGen.

Class Gen (A : Type) :=
  {
    arbitrary : G A
  }.

End DefineGen.

(** Intuitively, [Gen] is a way of uniformly packaging up the
    generators for various types so that we do not need to remember
    their individual names -- we can just call them all
    [arbitrary]. *)

[Gen]은 타입마다 다른 생성기를 같은 방식으로 묶어 준다. 생성기의 개별 이름을 기억할 필요 없이
모두 [arbitrary]로 부르면 된다.

#[export] Instance gen_color : Gen color :=
  {
    arbitrary := genColor
  }.

(** Next, for convenience we package [Gen] and [Shrink] together into
    an [Arbitrary] typeclass that is a subclass of both. *)

다음으로 [Gen]과 [Shrink]를 한데 묶어 두 타입클래스의 하위 클래스인 [Arbitrary]를 만든다.

Module DefineArbitrary.
Import DefineGen.

Class Arbitrary (A : Type) `{Gen A} `{Shrink A}.

(** (The empty "body" of [Arbitrary] is elided.) *)

[Arbitrary]의 본문은 비어 있어 생략했다.

End DefineArbitrary.

(** We can use the top-level [QuickChick] command on quantified
    propositions with generatable and decidable conclusions, stating
    just the property and letting the typeclass machinery figure out
    the rest.

입력을 생성할 수 있고 결론을 판정할 수 있는 한정 명제에는 최상위 [QuickChick] 명령을 바로 쓸 수
있다. 성질만 적으면 타입클래스가 나머지를 해결한다.

    For example, suppose we want to test this: *)

예를 들어 다음 성질을 검사한다고 하자.

Conjecture every_color_is_red : forall c, c = Red.

(** Since we have already defined [Gen] and [Shrink] instances for
    [color], we automatically get an [Arbitrary] instance.  The [Gen]
    part is used by the checker instance for "forall" propositions to
    generate random [color] arguments.

[color]에는 이미 [Gen]과 [Shrink] 인스턴스가 있으므로 [Arbitrary] 인스턴스도 자동으로 생긴다.
전칭 명제의 검사기는 이 가운데 [Gen]을 사용해 [color] 인자를 무작위로 만든다.

    To show that the conclusion is decidable, we need to define a
    [Dec] instance for equality on colors. *)

결론을 판정할 수 있음을 보이려면 색의 동등성에 대한 [Dec] 인스턴스를 정의해야 한다.

#[export] Instance eq_dec_color (x y : color) : Dec (x = y).
Proof. dec_eq. Defined.

(** Putting it all together: *)

지금까지의 결과를 모아 보자.

(* QuickChick every_color_is_red.

     ===>
       QuickChecking every_color_is_red
       Green
       *** Failed after 1 tests and 1 shrinks. (0 discards)
*)

(* ################################################################# *)
(** * Sized Generators *)

* 크기를 인자로 받는 생성기

(** Suppose we want to build an [Arbitrary] instance for trees.

트리의 [Arbitrary] 인스턴스를 만든다고 하자.

    We would like to use [genTreeSized']; however, that generator
    takes an additional [size] argument.

[genTreeSized']를 쓰고 싶은데, 이 생성기는 [size] 인자를 하나 더 받는다.

    Fortunately, since the [G] monad itself includes a size argument,
    we can "plumb" this argument into generators like [genTreeSized'].

다행히 [G] 모나드 자체가 크기 인자를 갖고 있으므로 이 값을 [genTreeSized'] 같은 생성기에 전달할
수 있다.

    In other words, we can define an operator [sized] that takes a
]    sized generator and produces an unsized one. *)

즉, 크기를 인자로 받는 생성기를 받아 그 인자를 직접 넘길 필요가 없는 생성기로 바꾸는 연산
[sized]를 정의할 수 있다.

Module DefineSized.
Import DefineG.

Definition sized {A : Type} (f : nat -> G A) : G A :=
  MkG
      (fun n r =>
         match f n with
           MkG g => g n r
         end).

End DefineSized.

(** To streamline assembling generators, it is convenient to introduce
    one more typeclass, [GenSized], whose instances are sized
    generators. *)

생성기를 더 쉽게 조합하려면 크기를 인자로 받는 생성기를 위한 타입클래스 [GenSized]를 하나 더
두는 편이 편리하다.

Module DefineGenSized.

Class GenSized (A : Type) :=
  {
    arbitrarySized : nat -> G A
  }.

(** We can then define a generic [Gen] instance for types that have a
    [GenSized] instance, using [sized]: *)

그런 다음 [sized]를 사용해 [GenSized] 인스턴스가 있는 모든 타입에 대한 [Gen] 인스턴스를 정의할
수 있다.

#[export] Instance GenOfGenSized {A} `{GenSized A} : Gen A :=
  {
    arbitrary := sized arbitrarySized
  }.

End DefineGenSized.

(** Now we can make a [Gen] instance for trees by providing just an
    implementation of [arbitrarySized]. *)

이제 트리에서는 [arbitrarySized]만 구현하면 [Gen] 인스턴스를 얻는다.

#[export] Instance genTree {A} `{Gen A} : GenSized (Tree A) :=
  {| arbitrarySized n := genTreeSized' n arbitrary |}.

(** Finally, with the [Arbitrary] instance for trees, we can supply
    just [faultyMirrorP] to the [QuickChick] command. *)

마지막으로 트리의 [Arbitrary] 인스턴스가 생겼으니 [QuickChick] 명령에 [faultyMirrorP]만 넘기면
된다.

(* QuickChick faultyMirrorP. *)

(** **** Exercise: 2 stars, standard (tern_tree_typeclasses)

**** 연습문제: 별 2개, 표준 (tern_tree_typeclasses)

    Add typeclass instances for [GenSized] and [Shrink] so that you
    can [QuickChick tern_mirror_path_flip] directly. *)

[QuickChick tern_mirror_path_flip]을 바로 실행할 수 있도록 [GenSized]와 [Shrink]의 타입클래스
인스턴스를 추가해 보자.

(* FILL IN HERE *)

(*QuickChick tern_mirror_path_flip.

    [] *)

(* ################################################################# *)
(** * Automation *)

* 자동화

(** Writing [Show] and [Arbitrary] instances is usually not hard, but
    it can get tedious when we are testing code that involves many new
    [Inductive] type declarations.  To streamline this process,
    [QuickChick] provides some automation for deriving such instances
    for simple datatypes automatically! *)

[Show]와 [Arbitrary] 인스턴스 작성은 대개 어렵지 않지만, 새로운 [Inductive] 타입을 많이 선언하면
같은 작업을 반복하게 된다. [QuickChick]은 단순한 자료형에 대해 이런 인스턴스를 자동으로 유도할
수 있다.

QCDerive Arbitrary for Tree.
(**

     ===> GenSizedree is defined
     ===> ShrinkTree is defined
*)
Print GenSizedTree.
Print ShrinkTree.

QCDerive Show for Tree.
(**
     ===> ShowTree is defined
*)
Print ShowTree.

(* ################################################################# *)
(** * Collecting Statistics *)

* 통계 수집

(** Earlier in this tutorial we observed that our first definition of
    [genTreeSized] seemed to be producing too many [Leaf]
    constructors.

앞에서 처음 정의한 [genTreeSized]는 [Leaf]를 너무 자주 생성하는 듯했다.

    In that case, just eyeballing at a few results from [Sample] gave
    us an idea that something was wrong with the distribution of test
    cases, but it's often useful to collect more extensive statistics
    from larger sets of samples.

그때는 [Sample]의 결과 몇 개만 봐도 테스트 케이스 분포에 문제가 있음을 짐작할 수 있었다. 하지만
보통은 샘플을 더 많이 모아 통계를 살펴보는 편이 유용하다.

    This is where [collect], another property combinator, comes in. *)

이때 쓰는 또 다른 속성 조합기가 [collect]다.

Check @collect.
(**

     ===>
     @collect
       : forall A prop : Type, Show A -> Checkable prop ->
           A -> prop -> Checker
*)

(** That is, [collect] takes a checkable proposition and returns a new
    [Checker] (for the same proposition).

[collect]는 검사할 수 있는 명제를 받아 같은 명제에 대한 새 [Checker]를 돌려준다.

    On the side, it takes a value from some [Show]able type [A], which
    it remembers internally (in an enriched variant of the [Result]
    structure that we saw above) so that it can be collated and
    displayed at the end. *)

이와 함께 [Show] 인스턴스가 있는 타입 [A]의 값도 받아 내부에 기록한다. 앞서 본 [Result] 구조를
확장해 기록을 담아 두었다가 테스트가 끝나면 집계해 보여 준다.

(** For example, suppose we measure the [size] of [Tree]s like this: *)

예를 들어 [Tree]의 크기 [size]를 다음과 같이 잰다고 하자.

Fixpoint size {A} (t : Tree A) : nat :=
  match t with
    | Leaf => O
    | Node _ l r => 1 + size l + size r
  end.

(** We can write a dummy property [treeProp] to collect the sizes of
    the trees we are generating. *)

생성 중인 트리의 크기를 수집하기만 하는 성질 [treeProp]을 작성할 수 있다.

-/

def size : Tree α → Nat
  | .leaf => 0
  | .node _ l r => 1 + size l + size r

/-
Definition treeProp (g : nat -> G nat -> G (Tree nat)) n :=
  forAll (g n (choose (0,n))) (fun t => collect (size t) true).

(* QuickChick (treeProp genTreeSized 5).

     ===>
       4947 : 0
       1258 : 1
       673 : 2
       464 : 6
       427 : 5
       393 : 3
       361 : 7
       302 : 4
       296 : 8
       220 : 9
       181 : 10
       127 : 11
       104 : 12
       83 : 13
       64 : 14
       32 : 15
       25 : 16
       16 : 17
       13 : 18
       6 : 19
       5 : 20
       2 : 21
       1 : 23

       +++ OK, passed 10000 tests
*)

(** We see that 62.5%% of the tests (4947 + 1258 / 10000) are either
    [Leaf]s or empty [Node]s, while rather few tests have larger
    sizes.  *)

테스트 트리의 62.5%가 [Leaf]이거나 자식이 모두 비어 있는 [Node]다. 전체 10,000개 중 각각
4,947개와 1,258개이며, 큰 트리는 드물다.

(** Compare this with [genTreeSized'].  *)

이 결과를 [genTreeSized']와 비교해 보자.

(* QuickChick (treeProp genTreeSized' 5).

     ===>
       1624 : 0
       571 : 10
       564 : 12
       562 : 11
       559 : 9
       545 : 8
       539 : 14
       534 : 13
       487 : 7
       487 : 15
       437 : 16
       413 : 6
       390 : 17
       337 : 5
       334 : 1
       332 : 18
       286 : 19
       185 : 4
       179 : 20
       179 : 2
       138 : 21
       132 : 3
       87 : 22
       62 : 23
       19 : 24
       10 : 25
       6 : 26
       2 : 27

       +++ OK, passed 10000 tests
*)

(** This generates far fewer tiny examples, likely leading to more
    efficient testing of interesting properties. However, there are
    still a lot of empty trees being generated.  Can we do something
    about that?

아주 작은 예가 훨씬 적어졌다. 흥미로운 성질을 더 효율적으로 검사할 수 있을 듯하다. 그래도 빈
트리가 아직 많이 나온다. 어떻게 줄일 수 있을까?
 *)

(** **** Exercise: 2 stars, standard (genTreeSized'')

**** 연습문제: 별 2개, 표준 (genTreeSized'')

    Write a generator [genTreeSized''] that generates fewer empty
    trees. Check your results using [collect].

빈 트리를 더 적게 만드는 생성기 [genTreeSized'']를 작성하고 [collect]로 결과를 확인해 보자.
*)

(* FILL IN HERE

    [] *)

(* ################################################################# *)
(** * Dealing with Preconditions *)

* 사전조건 다루기

(** A large class of properties that are commonly encountered in
    property-based testing are _properties with preconditions_.  The
    default QuickChick approach of generating inputs based on type
    information can be inefficient for such properties, especially for
    those with sparse preconditions (i.e. ones that are satisfied
    rarely with respect to their input domain). *)

속성 기반 테스트에서는 특정 사전조건에서만 성립하는 성질을 자주 만난다. 이런 성질은 타입
정보만으로 입력을 만드는 QuickChick의 기본 방식으로 검사하면 비효율적일 수 있다. 입력 영역에서
사전조건을 만족하는 값이 드물수록 이 문제가 커진다.

Open Scope bool. Open Scope nat.

(** Consider a function that inserts a natural number into a sorted list. *)

정렬된 리스트에 자연수를 삽입하는 함수를 생각해 보자.

Fixpoint sorted (l : list nat) :=
  match l with
  | [] => true
  | x::xs => match xs with
             | [] => true
             | y :: ys => (x <=? y) && (sorted xs)
             end
  end.

Fixpoint insert (x : nat) (l : list nat) :=
  match l with
  | [] => [x]
  | y::ys => if x <=? y then x :: l
             else y :: insert x ys
  end.

(** We could test [insert] using a _conditional_ property, which uses _==>_ to encode implication:

[insert]는 함의를 _==>_로 표현한 조건부 성질로 검사할 수 있다.
 *)

Check implication.
(*

     ===> implication : bool -> Checker -> Checker
*)

(**
   The _implication_ function takes a boolean (the precondition) and a
   Checker (the conclusion of the property); if the boolean is true,
   it tests the Checker, otherwise, it rejects the current test. The _==>_ notation is in _Checker_scope_.

_implication_ 함수는 사전조건인 불리언과 결론을 나타내는 Checker를 받는다. 불리언이 참이면
Checker를 실행하고, 거짓이면 이번 테스트를 폐기한다. _==>_ 표기는 _Checker_scope_에 정의되어
있다.

 *)

Open Scope Checker_scope.
Definition insert_spec (x : nat) (l : list nat) :=
  sorted l ==> sorted (insert x l).

Definition test_insert_spec :=
-/

/-- Exercise: find a path and a tree that expose the middle-child bug. -/
-- 연습문제: 가운데 자식을 처리하는 오류가 드러나는 경로와 트리를 찾아보자.
def bugFindingTernTree : Checker := by sorry

namespace Automatic
deriveQC Tree
end Automatic

def treeProp (g : Nat → G Nat → G (Tree Nat)) (n : Nat) : Checker :=
  forAll (g n (choose 0 n)) fun t => collect (size t) true

def treeSizes (g : Nat → G Nat → G (Tree Nat)) (n samples : Nat) (seed : StdGen) : List Nat :=
  ((vectorOf samples (g n (choose 0 n))).run n seed).map size

def genTreeSized'' (n : Nat) (g : G α) : G (Tree α) := by sorry

def sorted : List Nat → Bool
  | [] | [_] => true
  | x :: y :: ys => decide (x ≤ y) && sorted (y :: ys)

def insert (x : Nat) : List Nat → List Nat
  | [] => [x]
  | y :: ys => if x ≤ y then x :: y :: ys else y :: insert x ys

def insertSpec (x : Nat) (xs : List Nat) :=
  implication (sorted xs) (Checkable.checker (sorted (insert x xs)))

/-
  forAll (choose (0,10)) (fun x =>
  forAll (listOf (choose (0,10))) (fun l =>
  insert_spec x l)).

(* QuickChick test_insert_spec.

     ===>
       QuickChecking test_insert_spec
       +++ Passed 10000 tests (17325 discards)
*)

(** To test this property, QuickChick will try to generate random
    integers [x] and lists [l], _check_ whether the generated [l] is
    sorted, and, if it is, proceed to check the conclusion. If it is
    not, it will discard the generated inputs and try again.

이 성질을 검사할 때 QuickChick은 수 [x]와 리스트 [l]을 무작위로 만든다. 생성한 [l]이 정렬되어
있으면 결론을 검사하고, 정렬되어 있지 않으면 입력을 버리고 다시 시도한다.

    As we can see, this can lead to many discarded tests (in this
    case, about twice as many as successful ones), which wastes a
    lot of CPU and leads to inefficient testing. *)

이렇게 하면 테스트를 많이 버릴 수 있다. 이 예에서는 성공한 테스트의 약 두 배를 버렸으니 CPU
시간을 상당히 낭비했다.

(** But the wasted effort is the least of our problems! Let's take a
    peek at the distribution of the lengths of generated lists using
    [collect]. *)

그런데 낭비보다 더 큰 문제가 있다. [collect]로 생성된 리스트의 길이 분포를 살펴보자.

Definition insert_spec' (x : nat) (l : list nat) :=
  collect (List.length l) (insert_spec x l).

Definition test_insert_spec' :=
  forAll (choose (0,10)) (fun x =>
  forAll (listOf (choose (0,10))) (fun l =>
  insert_spec' x l)).

(* QuickChick test_insert_spec'.

     ===>
   QuickChecking insert_spec'
   3652 : (Discarded) 7
   3582 : 0
   3568 : (Discarded) 6
   3542 : 1
   3469 : (Discarded) 5
   3200 : (Discarded) 4
   2830 : (Discarded) 3
   1842 : 2
   1606 : (Discarded) 2
   716 : 3
   248 : 4
   61 : 5
   8 : 6
   1 : 7
   +++ Passed 10000 tests (18325 discards)
*)
(** The vast majority of inputs have length 2 or less, while the larger
    lists are almost always discarded!

실제 검사에 쓰인 입력은 대부분 길이가 2 이하다. 긴 리스트는 거의 언제나 폐기된다.

    (This explains something you might have found suspicious in the
    previous statistics: that 1/3 of the randomly generated lists were
    already sorted!) *)

앞선 통계에서 무작위 리스트의 1/3이 이미 정렬되어 있다는 점이 의아했다면, 이제 그 이유를 알 수
있다.

(** When dealing with properties with preconditions, it is common
    practice to write custom generators for well-distributed random
    data that satisfy the property. *)

사전조건이 있는 성질을 검사할 때는 조건을 만족하면서도 고르게 분포하는 입력을 만드는 생성기를
직접 작성하는 경우가 많다.

(** For example, we can generate sorted lists with elements between
    [low] and [high] like this... *)

예를 들어 [low]와 [high] 사이의 원소로 이루어진 정렬된 리스트를 다음과 같이 생성할 수 있다.

Fixpoint genSortedList (low high : nat) (size : nat)
             : G (list nat) :=
  match size with
  | O => ret []
  | S size' =>
    if high <? low then
      ret []
    else
      freq [ (1, ret []) ;
             (size, x <- choose (low, high);;
                    xs <- genSortedList x high size';;
                    ret (x :: xs)) ] end.

-/

def genSortedList (low high : Nat) : Nat → G (List Nat)
  | 0 => pure []
  | n+1 => if high < low then pure [] else
    frequency (pure []) [(1, pure []), (n+1, do
      let x ← choose low high
      let xs ← genSortedList x high n
      pure (x :: xs))]

/-
(** We use a [size] parameter as usual to control the length of generated
    lists. *)

앞에서처럼 [size] 매개변수로 생성할 리스트의 길이를 제한한다.

(** If [size] is zero, we can only return the empty list which
    is always sorted. If [size] is nonzero, we need to perform an
    additional check whether [high] is less than [low] (in which case
    we also return the empty list).  If it is not, we can proceed to
    choose to generate a cons cell, with its head generated between
    [low] and [high] and its tail generated recursively. *)

[size]가 0이면 빈 리스트만 돌려준다. 빈 리스트는 항상 정렬되어 있다. [size]가 0이 아니면 [high]가
[low]보다 작은지 먼저 확인한다. 그렇다면 역시 빈 리스트를 돌려주고, 그렇지 않다면 cons 셀을
생성할 수도 있다. 첫 원소는 [low]와 [high] 사이에서 뽑고, 꼬리는 재귀적으로 만든다.

(* Sample (genSortedList 0 10 10). *)

(** Finally, we can use [forAllShrink] to define a property using the
    new generator: *)

마지막으로 [forAllShrink]를 사용해 새 생성기로 검사할 성질을 정의한다.

Definition insert_spec_sorted (x : nat) :=
  forAllShrink
    (genSortedList 0 10 10)
    shrink
    (fun l => insert_spec' x l).

(** Now the distribution of lengths looks much better, and we don't
    discard any tests! *)

이제 길이 분포가 훨씬 고르고 버린 테스트도 없다.

QuickChick insert_spec_sorted.
(**

     ===>
       QuickChecking insert_spec_sorted
       947 : 0
       946 : 4
       946 : 10
       938 : 6
       922 : 9
       916 : 2
       900 : 7
       899 : 3
       885 : 8
       854 : 5
       847 : 1
       +++ Passed 10000 tests (0 discards)
*)
(** Does this mean we are happy? *)

이제 만족해도 될까?

(** **** Exercise: 5 stars, standard, optional (uniform_sorted)

**** 연습문제: 별 5개, 표준, 선택 (uniform_sorted)

    Using "collect", find out whether generating a sorted list of
    numbers between 0 and 5 is uniform in the frequencies with which
    different _numbers_ are found in the generated lists.

0에서 5 사이의 숫자로 정렬된 리스트를 생성할 때, 리스트에 각 숫자가 얼마나 자주 등장하는지
“collect”로 조사해 보자. 숫자별 빈도는 균등한가?

    If not, figure out why.  Then write a different generator that
    achieves a more uniform distribution (preserving uniformity in the
    lengths). *)

균등하지 않다면 원인을 찾고, 길이 분포의 균등성은 유지하면서 숫자가 더 고르게 등장하는 생성기를
작성해 보자.

(* FILL IN HERE

    [] *)

(* ================================================================= *)
(** ** Another Precondition: Binary Search Trees *)

** 또 다른 사전조건: 이진 탐색 트리

(** To conclude this chapter, let's look at _binary search trees_.

마지막으로 이진 탐색 트리를 살펴보자.

    The [isBST] predicate characterizes trees with elements between
    [low] and [high]. *)

[isBST] 술어는 원소가 [low]와 [high] 사이에 있는 이진 탐색 트리의 성질을 기술한다.

Fixpoint isBST (low high: nat) (t : Tree nat) :=
  match t with
  | Leaf => true
  | Node x l r => (low <? x) && (x <? high)
                  && (isBST low x l) && (isBST x high r)
  end.

(** Here is a (faulty?) insertion function for binary search trees. *)

다음은 이진 탐색 트리의 삽입 함수다. 잘못된 곳이 있을까?

Fixpoint insertBST (x : nat) (t : Tree nat) :=
  match t with
  | Leaf => Node x Leaf Leaf
  | Node x' l r => if x <? x' then Node x' (insertBST x l) r
                   else Node x' l (insertBST x r)
  end.

(** We would expect that if we insert an element that is within
    the bounds [low] and [high] into a binary search tree, then
    the result is also a binary search tree. *)

[low]와 [high] 범위 안의 원소를 이진 탐색 트리에 삽입하면 그 결과도 이진 탐색 트리여야 한다.

Definition insertBST_spec (low high : nat) (x : nat) (t : Tree nat) :=
  (low <? x) ==>
  (x <? high) ==>
  (isBST low high t) ==>
  isBST low high (insertBST x t).
-/

def testInsertSpec : Checker :=
  forAll (choose 0 10) fun x => forAll (listOf (choose 0 10)) (insertSpec x)

def insertSpec' (x : Nat) (l : List Nat) : Checker := collect l.length (insertSpec x l)
def testInsertSpec' : Checker :=
  forAll (choose 0 10) fun x => forAll (listOf (choose 0 10)) (insertSpec' x)

def insertSpecSorted (x : Nat) : Checker :=
  forAll (genSortedList 0 10 10) fun xs => collect xs.length (sorted (insert x xs))

def uniformSorted (low high size : Nat) : G (List Nat) := by sorry

def isBST (lo hi : Nat) : Tree Nat → Bool
  | .leaf => true
  | .node x l r => decide (lo < x ∧ x < hi) && isBST lo x l && isBST x hi r

def insertBST (x : Nat) : Tree Nat → Tree Nat
  | .leaf => .node x .leaf .leaf
  | .node y l r =>
    if x < y then .node y (insertBST x l) r else .node y l (insertBST x r)

def insertBSTSpec (lo hi x : Nat) (t : Tree Nat) :=
  implication (decide (lo < x ∧ x < hi) && isBST lo hi t)
    (Checkable.checker (isBST lo hi (insertBST x t)))

/-

(* QuickChick insertBST_spec.

    ===>
      QuickChecking insertBST_spec
      0
      5
      4
      Node (4) (Leaf) (Leaf)
      *** Failed after 85 tests and 1 shrinks. (1274 discards)
*)

(** We can see that a bug exists when inserting an element into a
    [Node] with the same payload: if the element already exists in the
    binary search tree, we should not change it. *)

반례를 보면 [Node]에 이미 저장된 값과 같은 원소를 삽입할 때 문제가 생긴다. 이진 탐색 트리에 그
원소가 이미 있다면 트리를 그대로 두어야 한다.

(** However we are wasting too much testing effort.  Indeed, if we fix the
    bug ... *)

그런데 검사에 들이는 노력 중 너무 많은 부분이 헛수고다. 오류를 고치고

Fixpoint insertBST' (x : nat) (t : Tree nat) :=
  match t with
  | Leaf => Node x Leaf Leaf
  | Node x' l r => if x <? x' then Node x' (insertBST' x l) r
                   else if x' <? x then Node x' l (insertBST' x r)
                   else t
  end.

Definition insertBST_spec' (low high : nat) (x : nat) (t : Tree nat) :=
  (low <? x) ==> (x <? high) ==> (isBST low high t) ==>
  isBST low high (insertBST' x t).

-/

def insertBST' (x : Nat) : Tree Nat → Tree Nat
  | .leaf => .node x .leaf .leaf
  | .node y l r =>
    if x < y then .node y (insertBST' x l) r
    else if y < x then .node y l (insertBST' x r)
    else .node y l r

/-
(** ... and try again... *)

다시 검사해 보면

(* QuickChick insertBST_spec'.

     ===>
     QuickChecking insertBST_spec'
     *** Gave up! Passed only 1281 tests
     Discarded: 20000
*)
(** ... we see that 90%% of tests are being discarded. *)

테스트의 90%를 버린다는 사실을 알 수 있다.

(** **** Exercise: 4 stars, standard (gen_bst)

**** 연습문제: 별 4개, 표준 (gen_bst)

    Write a generator that produces binary search trees directly, so
    that you run 10000 tests with 0 discards. *)

이진 탐색 트리를 직접 만드는 생성기를 작성해, 입력을 하나도 폐기하지 않고 10,000회 검사해 보자.

(* FILL IN HERE

    [] *)

(* 2026-08-24 10:31 *)
-/

def insertBSTSpec' (lo hi x : Nat) (t : Tree Nat) :=
  implication (decide (lo < x ∧ x < hi) && isBST lo hi t)
    (Checkable.checker (isBST lo hi (insertBST' x t)))

def genBST (lo hi size : Nat) : G (Tree Nat) := by sorry

def checkMirror (n : Nat) : Checker :=
  forAllShrink (genTreeSized' n (choose 0 n)) (shrinkTreeAux fun _ => []) mirrorP

def checkFaultyMirror (n : Nat) : Checker :=
  forAllShrink (genTreeSized' n (choose 0 n)) (shrinkTreeAux fun _ => []) faultyMirrorP

/-- Lean evaluates generators directly. Sampling a checker exposes individual
outcomes, while running it aggregates successes, discards and collected labels. -/
-- Lean에서는 생성기를 직접 실행한다. 검사기를 샘플링하면 개별 결과를 볼 수 있고, 검사기를 반복
-- 실행하면 성공 횟수, 폐기 횟수, 수집한 레이블의 집계가 나온다.
def checkInsertBST (n : Nat) : Checker :=
  forAll (choose 1 (n+1)) fun x =>
    forAll (genTreeSized' n (choose 0 (n+2))) (insertBSTSpec 0 (n+2) x)

end SoftwareFoundation.QC.QC
