import SoftwareFoundation.«04_QC».ch06_QuickChickInterface

namespace SoftwareFoundation.QC.TImp

/-
(** * TImp: Case Study: a Typed Imperative Language *)

* TImp: 타입이 있는 명령형 언어 사례 연구

Set Warnings "-notation-overridden,-parsing".
Set Warnings "-extraction-opaque-accessed,-extraction".
Set Warnings "-deprecated-dirpath-Coq".
Set Warnings "-notation-incompatible-prefix".
Set Warnings "-non-recursive".

From Stdlib Require Import Bool Arith EqNat List. Import ListNotations.

From QuickChick Require Import QuickChick Tactics.
Import QcNotation QcDefaultNotation. Open Scope qc_scope.

Set Bullet Behavior "Strict Subproofs".

From QC Require Import QC.

(** Having covered the basics of QuickChick in the previous
    chapter, we are ready to dive into a more realistic case study: a
    typed variant of Imp, the simple imperative language introduced in
    _Logical Foundations_.

앞 장에서 QuickChick의 기초를 익혔으니 좀 더 현실적인 사례를 살펴보자. _Logical Foundations_에서
소개한 간단한 명령형 언어 Imp에 타입을 추가해 본다.

    The version of Imp presented there enforces a syntactic separation
    between boolean and arithmetic expressions: [bexp] just ranges
    over boolean expressions, while [aexp] ranges over arithmetic
    ones.  Moreover, variables are only allowed in [aexp] and hence
    only take numeric values.  By contrast, in _Typed Imp_ (TImp) we
    collapse the expression syntax and allow variables to range over
    both numbers and booleans. With the unified syntax, we introduce
    the notion of _well-typed_ Imp expressions and programs (where
    every variable only ranges over values of a single type throughout
    the whole program).  We then give an operational semantics to TImp
    in the form of a (partial) evaluation function -- partial since,
    in the unified syntax, we can write nonsensical expressions such
    as [0 + True].

이전 Imp에서는 불리언 식과 산술식을 문법부터 구분했다. [bexp]는 불리언 식만, [aexp]는 산술식만
나타낸다. 변수도 [aexp]에서만 쓸 수 있어 수만 저장한다. _Typed Imp_(TImp)에서는 식 문법을 하나로
합쳐 변수가 수나 불리언을 가리킬 수 있게 한다. 대신 프로그램 전체에서 각 변수가 한 타입의 값만
가리키는, 타입이 올바른 식과 프로그램의 개념을 도입한다. TImp의 연산 의미론은 부분 평가 함수로
정의한다. 통합 문법으로는 [0 + True]처럼 뜻이 통하지 않는 식도 쓸 수 있기 때문이다.

    A common mantra in functional programming is "well-typed programs
    cannot go wrong," and TImp is no exception. The _soundness_
    property for TImp will state that evaluating well-typed
    expressions and programs always succeeds.

함수형 프로그래밍에서는 흔히 “타입이 올바른 프로그램은 잘못된 상태에 빠지지 않는다”라고 한다.
TImp에서도 마찬가지다. TImp의 건전성은 타입이 올바른 식과 프로그램을 평가하면 항상 성공한다는
성질로 표현한다.

    From the point of view of testing, soundness is interesting
    because it is a _conditional_ property. As we saw in the previous
    chapter, testing such properties effectively requires custom
    generators.  In this chapter, we show how to scale the techniques
    for writing generators explained in [QC] to more realistic
    generators for well-typed expressions and programs. In addition,
    we dicuss the need for custom shrinkers preserving invariants, a
    problem dual to that of custom generators. *)

테스트 관점에서 건전성이 흥미로운 이유는 조건부 성질이기 때문이다. 앞 장에서 보았듯 이런 성질을
효과적으로 검사하려면 전용 생성기가 필요하다. 이 장에서는 [QC]에서 배운 기법을 확장해 타입이
올바른 식과 프로그램을 생성한다. 생성기와 짝을 이루는 문제로, 불변조건을 보존하는 전용 축소기가
왜 필요한지도 살펴본다.

(** Acknowledgement: We are grateful to Nicolas Koh for important
    contributions to an early version of this chapter. *)

이 장의 초판에 중요한 기여를 해 준 Nicolas Koh에게 감사한다.

(* ################################################################# *)
(** * Identifiers, Types and Contexts *)

* 식별자, 타입, 문맥
-/

open SoftwareFoundation.QC.QuickChickInterface

/-

(* ================================================================= *)
(** ** Identifiers *)

** 식별자

(** For the type of identifiers of TImp we will use a wrapper around
    plain natural numbers. *)

TImp 식별자는 자연수를 감싸는 별도의 타입으로 정의한다.

Inductive id :=
|  Id : nat -> id.

(** We will need one identifier-specific operation, [fresh]: given any
    finite set of identifiers, we can produce one that is distinct
    from all other identifiers in the set.

식별자에는 [fresh] 연산이 필요하다. 식별자의 유한 집합이 주어졌을 때 집합 안의 어떤 식별자와도
다른 새 식별자를 만드는 연산이다.

    To compute a fresh [id] given a list of [id]s we can just produce
    the number that is 1 larger than the maximum element: *)

[id]의 리스트에서 새 [id]를 만들려면 리스트의 최댓값보다 1 큰 수를 쓰면 된다.

Fixpoint max_elt (al:list id) : nat :=
  match al with
  | nil => 0
  | (Id n')::al' => max n' (max_elt al')
  end.

Definition fresh (al:list id) : id :=
  Id (S (max_elt al)).

(** We will also need a way of testing for equality, which we can
    derive with the standard [dec_eq] tactic. *)

식별자가 같은지도 검사해야 한다. 표준 전술 [dec_eq]로 이 검사를 유도할 수 있다.
#[export] Instance eq_id_dec (x1 x2 : id) : Dec (x1 = x2).
Proof. dec_eq. Defined.

(** One advantage of using natural numbers as identifiers is that
    we can take advantage of the [Show] instance of [nat] to print
    them. *)

자연수를 식별자로 쓰면 [nat]의 [Show] 인스턴스를 그대로 이용해 식별자를 출력할 수 있다.

#[export] Instance show_id : Show id :=
  { show x := let '(Id n) := x in show n }.

(** To generate identifiers for TImp, we will not just generate
    arbitrary natural numbers. More often than not, we will need to
    generate a set of identifiers, or pick an identifier from such a
    set. If we represent a set as a list, we can do the former with a
    recursive function that generates [n] fresh [nat]s starting from
    the empty list. For the latter, we have QuickChick's [elems_]
    combinator. *)

TImp의 식별자는 아무 자연수나 뽑아서 만들지 않는다. 보통 식별자 집합을 만들거나 주어진 집합에서
식별자 하나를 골라야 한다. 집합을 리스트로 나타내면 빈 리스트에서 출발해 서로 다른 [nat] 값 [n]개를
재귀적으로 만들 수 있다. 하나를 뽑을 때는 QuickChick의 [elems_]를 쓴다.

Fixpoint get_fresh_ids n l :=
  match n with
  | 0 => l
  | S n' => get_fresh_ids n' ((fresh l) :: l)
  end.

(** **** Exercise: 2 stars, standard (genId)

**** 연습문제: 별 2개, 표준 (genId)
-/

structure Id where
  index : Nat
  deriving DecidableEq, Repr

instance : Shrink Id := ⟨fun _ => []⟩

def fresh (ids : List Id) : Id := ⟨1 + (ids.map Id.index).foldr Nat.max 0⟩

def getFreshIds : Nat → List Id → List Id
  | 0, ids => ids
  | n+1, ids => getFreshIds n (fresh ids :: ids)

/-

    Write a [Gen] instance for [id] using the [elems_]
    combinator and [get_fresh_ids].  *)

[elems_] 조합기와 [get_fresh_ids]를 사용해 [id]의 [Gen] 인스턴스를 작성해 보자.

(* FILL IN HERE

    [] *)

(** There remains the question of how to [shrink] [id]s.
    We will answer that question when [id]s are used later
    in the chapter. For now, let's leave the [Shrink] instance
    as a no-op.

[id]에 대한 [shrink]를 어떻게 정의할지는 이 장의 뒤에서 [id]를 실제로 쓸 때 살펴본다. 지금은
[Shrink] 인스턴스가 아무것도 축소하지 않도록 둔다.
 *)
#[export] Instance shrinkId : Shrink id :=
  { shrink x := [] }.

(* ================================================================= *)
(** ** Types *)

** 타입

(** Here is the type of TImp types: *)

TImp의 타입을 나타내는 자료형은 다음과 같다.

Inductive ty := TBool | TNat.

(** That is, TImp has two kinds of values: booleans and natural
    numbers. *)

즉, TImp의 값은 불리언과 자연수 두 종류다.

(** To use [ty] in testing, we will need [Arbitrary], [Show], and
    [Dec] instances. *)

테스트에서 [ty]를 사용하려면 [Arbitrary], [Show], [Dec] 인스턴스가 필요하다.

(** In QC.v, we saw how to write such generators by hand.
    We also saw, however, that this process can largely be automated
    for simple inductive types (like [ty], [nat], [list], [tree], etc.).
    QuickChick provides a top-level vernacular command to derive such
    instances. *)

QC.v에서는 이런 생성기를 직접 작성하는 법을 보았다. [ty], [nat], [list], [tree] 같은 단순한 귀납
타입에서는 이 과정을 대부분 자동화할 수 있다. QuickChick은 인스턴스를 유도하는 최상위 명령을
제공한다.

QCDerive (Arbitrary, Show) for ty.
(* ==>
    GenSizedty is defined
    Shrinkty is defined
    Showty is defined
*)

Check GenSizedty.
(* ==> GenSizedty : GenSized ty *)
Check Shrinkty.
(* ==> Shrinkty  : Shrink ty   *)
Check Showty.
(* ==> Showty : Show ty     *)

(** Decidable equality instances are not yet derived fully
    automatically by QuickChick.  However, the boilerplate we have to
    write is largely straightforward. As we saw in the previous
    chapters, [Dec] is a typeclass wrapper around ssreflect's
    [decidable] and we can use the [dec_eq] tactic to automate
    the process. *)

QuickChick은 아직 동등성 판정 인스턴스를 완전히 자동으로 유도하지는 못한다. 그래도 직접 작성할
코드는 대체로 단순하다. 앞선 장에서 본 [Dec]는 ssreflect의 [decidable]을 감싼 타입클래스이며
[dec_eq] 전술로 과정을 자동화할 수 있다.

#[export] Instance eq_dec_ty (x y : ty) : Dec (x = y).
Proof. dec_eq. Defined.

(* ================================================================= *)
-/

inductive Ty where
  | bool | nat
  deriving DecidableEq, Repr

instance : Gen Ty := ⟨elems .bool [.bool, .nat]⟩

deriveQC Ty

/-
(** ** List-Based Maps *)

** 리스트로 구현한 맵

(** To encode typing environments (and, later on, states), we will
    need maps from identifiers to values. However, the function-based
    representation in the _Software Foundations_ version of Imp is not
    well suited for testing: we need to be able to access the domain
    of the map, fold over it, and test for equality; these are all
    awkward to define for Rocq functions. Therefore, we introduce a
    simple list-based map representation that uses [id]s as the keys.

타입 환경과 뒤에서 볼 상태를 나타내려면 식별자로 값을 찾는 맵이 필요하다. _Software
Foundations_의 Imp에서 쓴 함수 기반 표현은 테스트에 불편하다. 맵의 정의역을 가져오고 원소를
순회해 누적 연산을 하고 두 맵의 동등성을 검사해야 하는데, Rocq 함수에는 어느 것도 간단하지 않다.
따라서 [id]를 키로 쓰는 간단한 리스트 기반 맵을 도입한다.

    The operations we need are:

필요한 연산은 다음과 같다.
       - [empty] : To create the empty map.

- [empty]는 빈 맵을 만든다.
       - [get] : To look up the binding of an element, if any.

- [get]은 원소에 연결된 값이 있는지 찾아본다.
       - [set] : To update the binding of an element.

- [set]은 원소에 연결된 값을 갱신한다.
       - [dom] : To get the list of keys in the map. *)

- [dom]은 맵의 키 리스트를 구한다.



(** The implementation of a map is a simple association list.  If a
    list contains multiple tuples with the same key, then the binding
    of the key in the map is the one that appears first in the list;
    that is, later bindings can be shadowed. *)

맵은 단순한 연관 리스트로 구현한다. 같은 키를 가진 쌍이 여러 개면 맨 앞에 있는 쌍의 값을 쓴다.
따라서 뒤쪽에 있는 바인딩은 앞의 바인딩에 가려질 수 있다.

Definition Map A := list (id * A).

(** The [empty] map is the empty list. *)

[empty] 맵은 빈 리스트다.

Definition map_empty {A} : Map A := [].

(** To [get] the binding of an identifier [x], we just need to walk
    through the list and find the first [cons] cell where the key
    is equal to [x], if any. *)

식별자 [x]의 값을 [get]으로 찾으려면 리스트를 앞에서부터 순회해 키가 [x]와 같은 첫 번째 [cons]
셀을 찾으면 된다.

Fixpoint map_get {A} (m : Map A) x : option A :=
  match m with
  | [] => None
  | (k, v) :: m' => if x = k ? then Some v else map_get m' x
  end.

(** To [set] the binding of an identifier, we just need to [cons]
    it at the front of the list. *)

[set]으로 식별자의 값을 갱신할 때는 새 바인딩을 [cons]로 리스트 맨 앞에 붙인다.

Definition map_set {A} (m:Map A) (x:id) (v:A) : Map A := (x, v) :: m.

(** Finally, the domain of a map is just the set of its keys. *)

맵의 정의역은 그 맵에 들어 있는 키들의 집합이다.
Fixpoint map_dom {A} (m:Map A) : list id :=
  match m with
  | [] => []
  | (k', v) :: m' => k' :: map_dom m'
  end.

(** We next introduce a simple inductive relation, [bound_to m x a], that
    holds precisely when the binding of some identifier [x] is equal to [a] in
    [m] *)

다음으로 간단한 귀납적 관계 [bound_to m x a]를 정의한다. [m]에서 식별자 [x]에 연결된 값이 [a]일
때, 그리고 그때에만 성립한다.

Inductive bound_to {A} : Map A -> id -> A -> Prop :=
  | Bind : forall x m a, map_get m x = Some a -> bound_to m x a.

(* ================================================================= *)
(** ** Deciding [bound_to] (optional) *)

** [bound_to] 판정하기(선택)
-/

abbrev Map (α : Type) := List (Id × α)

def mapGet (x : Id) : Map α → Option α
  | [] => none
  | (y, a) :: m => if x = y then some a else mapGet x m

def mapEmpty : Map α := []
def mapDom (m : Map α) := m.map Prod.fst

def mapSet (m : Map α) (x : Id) (v : α) : Map α := (x, v) :: m
def boundTo (m : Map α) (x : Id) (a : α) : Prop := mapGet x m = some a

/-

(** We can now decide whether [bound_to m x a] holds for a given
    arrangement of [m], [x] and [a].  On a first reading, you may
    prefer to skip the next few paragraphs (until the start of the
    [Context] subsection), which deal with partially automating the
    proofs for such instances. *)

이제 [m], [x], [a]가 주어졌을 때 [bound_to m x a]가 성립하는지 판정할 수 있다. 이어지는 몇
문단은 이런 인스턴스의 증명을 부분적으로 자동화하는 방법을 다룬다. 처음 읽을 때는 [Context] 절로
건너뛰어도 좋다.

#[export] Instance dec_bound_to {A : Type} Gamma x (T : A)
         `{D : forall (x y : A), Dec (x = y)}
          : Dec (bound_to Gamma x T).
Proof.
  constructor. unfold ssrbool.decidable.
  destruct (map_get Gamma x) eqn:Get.

(** After unfolding [decidable] and destructing [map_get Gamma x], we are
    left with two subgoals. In the first, we know that [map_get Gamma x =
    Some a] and effectively want to decide whether [map_get Gamma x = Some
    T] or not. Which means we need to decide whether [a = T]. Thankfully,
    we can decide that using our hypothesis [D]. *)

[decidable]의 정의를 펼치고 [map_get Gamma x]를 경우별로 나누면 두 목표가 남는다. 첫 번째
경우에는 [map_get Gamma x = Some a]를 알고 있으며, [map_get Gamma x = Some T]인지 판정하려 한다.
결국 [a = T]인지 판정하면 되고, 이를 위해 가정 [D]를 쓸 수 있다.

  - destruct (D a T) as [[Eq | NEq]]; subst.

(** At this point, the first goal can be immediately decided positevely
    using constructor. *)

이때 첫 번째 목표는 생성자를 적용해 곧바로 참이라고 판정할 수 있다.

    + left. constructor. auto.

(** In the second subgoal, we can show that [bound_to] doesn't hold. *)

두 번째 목표에서는 [bound_to]가 성립하지 않음을 보일 수 있다.

    + right; intro Contra; inversion Contra; subst; clear Contra.
      congruence.

(** Both of these tactic patterns are very common in non-trival [Dec]
    instances. It is worth we automating them a bit using LTac. *)

조금만 복잡한 [Dec] 인스턴스에서도 이 두 전술 패턴이 자주 등장한다. LTac으로 일부를 자동화해
보자.

Abort.

(** A lot of the time, we can immediately decide a property positivly
    using constructor applications. That is captured in [solve_left]. *)

생성자를 적용하는 것만으로 성질이 참임을 곧바로 판정할 때가 많다. [solve_left]가 이 방식을
구현한다.

Ltac solve_left  := try solve [left; econstructor; eauto].

(** Much of the time, we can also immediately decide that a property
    _doesn't_ hold by assuming it, doing inversion, and using
    [congruence]. *)

성질이 참이라고 가정한 뒤 역전과 [congruence]를 사용해, 성질이 성립하지 않음을 즉시 보일 수 있는
경우도 많다.

Ltac solve_right :=
  let Contra := fresh "Contra" in
  try solve [right; intro Contra; inversion Contra; subst;
             clear Contra; eauto; congruence].

(** We group both in a single tactic, which does nothing at all if
    it fails to solve a goal, thanks to [try solve]. *)

두 방법을 하나의 전술로 묶는다. [try solve]를 사용하므로 목표를 해결할 수 없을 때는 그대로 둔다.

Ltac solve_sum := solve_left; solve_right.

(** We can now prove the [Dec] instance quite concisely. *)

이제 [Dec] 인스턴스를 짧게 증명할 수 있다.

#[export] Instance dec_bound_to {A : Type} Gamma x (T : A)
         `{D : forall (x y : A), Dec (x = y)}
  : Dec (bound_to Gamma x T).
Proof.
  constructor. unfold ssrbool.decidable.
  destruct (map_get Gamma x) eqn:Get; solve_sum.
  destruct (D a T) as [[Eq | NEq]]; subst; solve_sum.
Defined.

(* ================================================================= *)
(** ** Contexts *)

** 문맥

(** Typing contexts in TImp are just maps from identifiers to types. *)

TImp의 타입 문맥은 식별자를 타입에 대응시키는 맵이다.

Definition context := Map ty.

(** Given a context [Gamma] and a type [T], we can try to generate a
    random [identifier] whose binding in [Gamma] is [T].

문맥 [Gamma]와 타입 [T]가 주어졌을 때 [Gamma]에서 [T]에 연결된 [identifier] 하나를 무작위로
생성해 보자.

    We use [List.filter] to extract all of the elements in [Gamma]
    whose type is equal to [T] and then, for each [(a,T')] that
    remains, return the name [a]. We use the [oneOf_] combinator to
    pick an generator from this list at random.

[List.filter]로 [Gamma]에서 타입이 [T]인 원소만 남기고 각 [(a,T')]에서 이름 [a]를 돌려주는
생성기를 만든다. [oneOf_]는 이 리스트에서 생성기 하나를 무작위로 뽑는다.

    Since the filtered list might be empty we return an [option],
    we use [ret None] as the default element for [oneOf_].

조건을 만족하는 원소가 하나도 없을 수 있으므로 결과는 [option]이다. [oneOf_]의 기본값으로
[ret None]을 쓴다.
 *)

Definition gen_typed_id_from_context (Gamma : context) (T : ty)
            : G (option id) :=
  oneOf_ (ret None)
         (List.map (fun '(x,T') => ret (Some x))
                   (List.filter (fun '(x,T') => T = T'?) Gamma)).

(** We also need to generate typing contexts. *)

타입 문맥 자체도 생성해야 한다.

(** Given some natural number [n] to serve as the size of the context,
    we first create its domain, [n] fresh identifiers.  We then create [n]
    arbitrary types with [vectorOf], using the [Gen] instance for [ty]
    we derived earlier.  Finally, we zip ([List.combine]) the domain
    with the ranges which creates the (list-based) map.

문맥의 크기인 자연수 [n]이 주어지면 먼저 서로 다른 식별자 [n]개를 만들어 정의역을 구성한다.
이어서 앞에서 유도한 [ty]의 [Gen] 인스턴스와 [vectorOf]로 임의의 타입 [n]개를 만든다. 마지막으로
[List.combine]으로 정의역의 식별자와 이 타입들을 짝지어 리스트 기반 맵을 얻는다.
*)

Definition gen_context (n : nat) : G context :=
  let domain := get_fresh_ids n [] in
  range <- vectorOf n arbitrary ;;
  ret (List.combine domain range).

(* ################################################################# *)
-/

abbrev Context := Map Ty

def genTypedIdFromContext (ctx : Context) (t : Ty) : G (Option Id) :=
  elems none ((ctx.filter (fun p => decide (p.2 = t))).map (fun p => some p.1))

def genContext (n : Nat) : G Context := do
  let ts ← vectorOf n Gen.arbitrary
  pure ((getFreshIds n []).zip ts)

/-
(** * Expressions *)

* 식

(** We are now ready to introduce the syntax of expressions in TImp.
    The original Imp had two distinct types of expressions,
    arithmetic and boolean expressions; variables were only
    allowed to range over natural numbers. In TImp, we extend
    variables to range over boolean values as well, and we collapse
    expressions into a single type [exp]. *)

이제 TImp의 식 문법을 소개할 차례다. 원래 Imp는 산술식과 불리언 식을 서로 다른 타입으로
구분했고, 변수는 자연수만 가리킬 수 있었다. TImp에서는 변수에 불리언 값도 허용하고 모든 식을
하나의 타입 [exp]로 합친다.

Inductive exp : Type :=
  | EVar : id -> exp
  | ENum : nat -> exp
  | EPlus : exp -> exp -> exp
  | EMinus : exp -> exp -> exp
  | EMult : exp -> exp -> exp
  | ETrue : exp
  | EFalse : exp
  | EEq : exp -> exp -> exp
  | ELe : exp -> exp -> exp
  | ENot : exp -> exp
  | EAnd : exp -> exp -> exp.

(** To print expressions we derive a [Show] Instance. *)

식을 출력하기 위해 [Show] 인스턴스를 유도한다.

QCDerive Show for exp.

(* ================================================================= *)
(** ** Typed Expressions *)

** 타입이 있는 식

(** The following inductive relation characterizes well-typed
    expressions of a particular type. It is straightforward, using
    [bound_to] to access the typing context in the variable case *)

다음 귀납적 관계는 식이 주어진 타입을 갖는 조건을 나타낸다. 규칙은 단순하다. 변수의 경우
[bound_to]를 사용해 타입 문맥에서 그 변수가 가리키는 타입을 찾는다.

Reserved Notation "Gamma '||-' e '\IN' T" (at level 40).

Inductive has_type : context -> exp -> ty -> Prop :=
| Ty_Var : forall x T Gamma,
    bound_to Gamma x T -> Gamma ||- EVar x \IN T
| Ty_Num : forall Gamma n,
    Gamma ||- ENum n \IN TNat
| Ty_Plus : forall Gamma e1 e2,
    Gamma ||- e1 \IN TNat -> Gamma ||- e2 \IN TNat ->
    Gamma ||- EPlus e1 e2 \IN TNat
| Ty_Minus : forall Gamma e1 e2,
    Gamma ||- e1 \IN TNat -> Gamma ||- e2 \IN TNat ->
    Gamma ||- EMinus e1 e2 \IN TNat
| Ty_Mult : forall Gamma e1 e2,
    Gamma ||- e1 \IN TNat -> Gamma ||- e2 \IN TNat ->
    Gamma ||- EMult e1 e2 \IN TNat
| Ty_True : forall Gamma, Gamma ||- ETrue \IN TBool
| Ty_False : forall Gamma, Gamma ||- EFalse \IN TBool
| Ty_Eq : forall Gamma e1 e2,
    Gamma ||- e1 \IN TNat -> Gamma ||- e2 \IN TNat ->
    Gamma ||- EEq e1 e2 \IN TBool
| Ty_Le : forall Gamma e1 e2,
    Gamma ||- e1 \IN TNat -> Gamma ||- e2 \IN TNat ->
    Gamma ||- ELe e1 e2 \IN TBool
| Ty_Not : forall Gamma e,
    Gamma ||- e \IN TBool ->  Gamma ||- ENot e \IN TBool
| Ty_And : forall Gamma e1 e2,
    Gamma ||- e1 \IN TBool -> Gamma ||- e2 \IN TBool ->
    Gamma ||- EAnd e1 e2 \IN TBool

-/

inductive Exp where
  | var (x : Id)
  | num (n : Nat)
  | plus (a b : Exp) | minus (a b : Exp) | mult (a b : Exp)
  | litTrue | litFalse
  | eq (a b : Exp) | le (a b : Exp) | neg (a : Exp) | and (a b : Exp)
  deriving Repr, DecidableEq

inductive Typing (ctx : Context) : Exp → Ty → Prop where
  | var {x t} : boundTo ctx x t → Typing ctx (.var x) t
  | num (n) : Typing ctx (.num n) .nat
  | plus {a b} : Typing ctx a .nat → Typing ctx b .nat → Typing ctx (.plus a b) .nat
  | minus {a b} : Typing ctx a .nat → Typing ctx b .nat → Typing ctx (.minus a b) .nat
  | mult {a b} : Typing ctx a .nat → Typing ctx b .nat → Typing ctx (.mult a b) .nat
  | litTrue : Typing ctx .litTrue .bool
  | litFalse : Typing ctx .litFalse .bool
  | eq {a b} : Typing ctx a .nat → Typing ctx b .nat → Typing ctx (.eq a b) .bool
  | le {a b} : Typing ctx a .nat → Typing ctx b .nat → Typing ctx (.le a b) .bool
  | neg {a} : Typing ctx a .bool → Typing ctx (.neg a) .bool
  | and {a b} : Typing ctx a .bool → Typing ctx b .bool → Typing ctx (.and a b) .bool

def checkBinary (want result : Ty) (a b : Option Ty) : Option Ty :=
  if a = some want ∧ b = some want then some result else none

def inferTy (ctx : Context) : Exp → Option Ty
  | .var x => mapGet x ctx
  | .num _ => some .nat
  | .plus a b | .minus a b | .mult a b => checkBinary .nat .nat (inferTy ctx a) (inferTy ctx b)
  | .litTrue | .litFalse => some .bool
  | .eq a b | .le a b => checkBinary .nat .bool (inferTy ctx a) (inferTy ctx b)
  | .neg a => if inferTy ctx a = some .bool then some .bool else none
  | .and a b => checkBinary .bool .bool (inferTy ctx a) (inferTy ctx b)

def HasType (ctx : Context) (e : Exp) (t : Ty) : Prop := inferTy ctx e = some t

/-
where "Gamma '||-' e '\IN' T" := (has_type Gamma e T).

(** While the typing relation is almost entirely standard, there is a
    choice to make about the [Ty_Eq] rule. The [Ty_Eq] constructor
    above requires that the arguments to an equality check are both
    arithmetic expressions (just like it was in Imp), which simplifies
    some of the discussion in the remainder of the chapter. We could
    have allowed for equality checks between booleans as well - that will
    become an exercise at the end of this chapter. *)

타입 관계의 규칙은 대부분 표준적이지만 [Ty_Eq]에서는 한 가지 선택이 필요하다. 위의 [Ty_Eq]
생성자는 Imp에서처럼 동등성 검사의 두 인자를 모두 산술식으로 제한한다. 그래야 이 장의 나머지
설명이 조금 단순해진다. 불리언끼리의 동등성 검사도 허용할 수 있는데, 이 장 끝의 연습문제로 남겨
둔다.

(** Once again, we need a decidable instance for the typing relation of
    TImp. You can skip to the next exercise if you are not interested in
    specific proof details. Or read later in the chapter about how to automatically derive such instances! *)

TImp의 타입 관계에도 판정 가능성 인스턴스가 필요하다. 증명 세부 사항에 관심이 없다면 다음
연습문제로 건너뛰어도 좋다. 이런 인스턴스를 자동으로 유도하는 방법은 이 장의 뒤에서 다룬다.

(** We will need a bit more automation for this proof. We will
    have a lot of hypotheses of the form:

이 증명에는 자동화가 조금 더 필요하다. 다음 형태의 귀납 가설이 많이 등장한다.

   IH : forall (T : ty) (Gamma : context),
          ssrbool.decidable (Gamma ||- e1 \IN T)

    Using a brute-force approach, we instantiate such [IH]
    with both [TNat] and [TBool], destruct them and then
    call [solve_sum].

단순하게 모든 경우를 확인하기 위해 [IH]를 [TNat]과 [TBool] 각각에 적용하고, 그 결과를 경우별로
나눈 뒤 [solve_sum]을 호출한다.

    The [pose proof] tactic introduces a new hypothesis
    in our context, while [clear IH] removes it so that
    we don't try the same instantiations again and
    again.

[pose proof]는 문맥에 새 가설을 도입한다. 같은 가설을 계속 반복 적용하지 않도록 [clear IH]로
원래 가설을 지운다.
*)

Ltac solve_inductives Gamma :=
  repeat (match goal with
      [ IH : forall _ _, _ |- _ ] =>
      let H1 := fresh "H1" in
      pose proof (IH TNat Gamma) as H1;
      let H2 := fresh "H2" in
      pose proof (IH TBool Gamma) as H2;
      clear IH;
      destruct H1; destruct H2; solve_sum
    end).

(** Typing in TImp is decidable: given an expression [e], a context [Gamma]
    and a type [T], we can decide whether [has_type Gamma e T] holds. *)

TImp에서는 타입을 판정할 수 있다. 식 [e], 문맥 [Gamma], 타입 [T]가 주어지면 [has_type Gamma e T]가
성립하는지 결정할 수 있다는 뜻이다.

#[export] Instance dec_has_type (e : exp) (Gamma : context) (T : ty)
  : Dec (Gamma ||- e \IN T).
Proof with solve_sum.
  constructor.
  generalize dependent Gamma.
  generalize dependent T.
  induction e; intros T Gamma; unfold ssrbool.decidable;
    try solve [destruct T; solve_sum];
    try solve [destruct T; solve_inductives Gamma].
  (* bound_to case: *)

bound_to의 경우
  destruct (dec_bound_to Gamma i T); destruct dec; solve_sum.
Defined.

(** **** Exercise: 3 stars, standard (arbitraryExp)

**** 연습문제: 별 3개, 표준 (arbitraryExp)

    Derive [Arbitrary] for expressions.  To see how good it is at
    generating _well-typed_ expressions, write a conditional property
    [cond_prop] that is (trivially) always true, with the precondition
    that some expression is well-typed. Try to check that property like
    this:

식의 [Arbitrary] 인스턴스를 유도해 보자. 타입이 올바른 식을 얼마나 잘 생성하는지 알아보기 위해
조건부 속성 [cond_prop]을 작성한다. 식의 타입이 올바르다는 사전조건을 두고 결론은 항상 참이
되도록 한 뒤, 다음과 같이 검사해 보자.

    QuickChickWith (updMaxSize stdArgs 3) cond_prop.

    This idiom sets the maximum-size parameter for all generators to
    [3], rather the default, which is something larger like 10.  When
    generating examples, QuickChick will start with size 0, gradually
    increase the size until the maximum size is reached, and then
    start over.  What happens when you vary the size bound? *)

이 방식은 모든 생성기의 최대 크기를 기본값인 10 안팎의 수 대신 [3]으로 설정한다. QuickChick은
크기 0부터 시작해 최대 크기까지 서서히 올리고 다시 처음부터 반복한다. 상한을 바꾸면 어떻게 될까?

(* FILL IN HERE

    [] *)

(* ================================================================= *)
(** ** Generating Typed Expressions *)

** 타입이 올바른 식 생성하기
-/

theorem inferTy_of_typing (h : Typing ctx e t) : inferTy ctx e = some t := by
  induction h <;> simp_all [inferTy, checkBinary, boundTo]

/-- Each binary check succeeds exactly when both input types match the rule. -/
-- 각 이항 연산의 타입 검사는 두 입력의 타입이 모두 규칙에 맞을 때, 그리고 그때에만 성공한다.
private theorem checkBinary_eq_some {need out t : Ty} {l r : Option Ty} :
    checkBinary need out l r = some t ↔ l = some need ∧ r = some need ∧ out = t := by
  unfold checkBinary
  split <;> simp_all

theorem typing_of_inferTy (e : Exp) {t : Ty} (h : inferTy ctx e = some t) : Typing ctx e t := by
  induction e generalizing t with
  | var x => exact .var h
  | num n => simp [inferTy] at h; subst t; exact .num n
  | litTrue => simp [inferTy] at h; subst t; exact .litTrue
  | litFalse => simp [inferTy] at h; subst t; exact .litFalse
  | neg e ih =>
    simp only [inferTy] at h
    split at h
    next ht => cases h; exact .neg (ih ht)
    next => contradiction
  | plus a b ha hb =>
    obtain ⟨l,r,rfl⟩ := checkBinary_eq_some.mp h
    exact .plus (ha l) (hb r)
  | minus a b ha hb =>
    obtain ⟨l,r,rfl⟩ := checkBinary_eq_some.mp h
    exact .minus (ha l) (hb r)
  | mult a b ha hb =>
    obtain ⟨l,r,rfl⟩ := checkBinary_eq_some.mp h
    exact .mult (ha l) (hb r)
  | eq a b ha hb =>
    obtain ⟨l,r,rfl⟩ := checkBinary_eq_some.mp h
    exact .eq (ha l) (hb r)
  | le a b ha hb =>
    obtain ⟨l,r,rfl⟩ := checkBinary_eq_some.mp h
    exact .le (ha l) (hb r)
  | and a b ha hb =>
    obtain ⟨l,r,rfl⟩ := checkBinary_eq_some.mp h
    exact .and (ha l) (hb r)

instance (ctx : Context) (e : Exp) (t : Ty) : Decidable (Typing ctx e t) :=
  if h : inferTy ctx e = some t then isTrue (typing_of_inferTy e h)
  else isFalse (fun derivation => h (inferTy_of_typing derivation))

instance [DecidableEq α] (m : Map α) (x : Id) (v : α) : Decidable (boundTo m x v) :=
  inferInstanceAs (Decidable (mapGet x m = some v))

def genId : G Id := by sorry

def arbitraryExp (size : Nat) : G Exp := by sorry

/-

(** Instead of generating expressions and filtering them using
    [has_type], we can be smarter and generate _well-typed_
    expressions for a given context directly.

식을 생성한 뒤 [has_type]으로 걸러 내는 대신, 주어진 문맥에서 타입이 올바른 식만 직접 만들어
보자.

    It is common for conditional generators to return [option]s,
    allowing the possibility of failure if a wrong choice is made
    internally. For example, if we wanted to generate an expression of
    type [TNat] and chose to try to do so by generating a variable,
    then we might not be able to finish (if the context is empty or
    only binds booleans). *)

조건부 생성기는 내부에서 잘못된 선택을 해 실패할 가능성을 나타내려고 흔히 [option]을 반환한다.
예를 들어 [TNat] 타입의 식을 만들기로 하고 변수를 선택했는데 문맥이 비어 있거나 불리언 변수만
있다면 생성할 수 없다.

(** To chain together two generators with types of the form
    [G (option ...)], we need to execute the first generator, match
    on its result, and, when it is a [Some], apply the second generator. *)

[G (option ...)] 형태의 생성기를 둘 이어 붙이려면 첫 번째 생성기를 실행한 뒤 결과를 검사해
[Some]일 때만 두 번째 생성기를 적용한다.

Definition bindGenOpt {A B : Type}
             (gma : G (option A)) (k : A -> G (option B))
           : G (option B) :=
  ma <- gma ;;
  match ma with
  | Some a => k a
  | None => ret None
  end.

(** This pattern is common enough that QuickChick introduces explicit
monadic notations, using a double arrow, that have to be explicitly
imported. *)

이 패턴이 자주 쓰여 QuickChick은 이중 화살표를 쓰는 전용 모나드 표기법을 제공한다. 사용하려면
명시적으로 가져와야 한다.

Import BindOptNotation.

(** This brings us to our first interesting generator -- one for typed
    expressions.  We assume that [Gamma] and [T] are inputs to the
    generation process.  We also use a [size] parameter to control the
    depth of generated expressions (i.e., we'll define a sized
    generator). *)

이제 타입이 올바른 식의 생성기를 만들어 보자. 생성 과정의 입력은 [Gamma]와 [T]이고, 생성할 식의
깊이를 제어하는 [size] 매개변수도 받는다. 즉, 크기를 받는 생성기를 정의한다.

(** Let's start with a much smaller relation: [has_type_1] (which
    consists of just the first constructor of [has_type]), to
    demonstrate how to build up complex generators for typed
    expressions from smaller parts. *)

작은 부분부터 조합해 복잡한 생성기를 만드는 방법을 보기 위해 [has_type]의 첫 번째 생성자만 가진
작은 관계 [has_type_1]에서 시작하자.

Module TypePlayground1.

Inductive has_type : context -> exp -> ty -> Prop :=
  | Ty_Var : forall x T Gamma,
      bound_to Gamma x T -> has_type Gamma (EVar x) T.

End TypePlayground1.

(** To generate [e] such that [has_type Gamma e T] holds, we need to
    pick one of its constructors (there is only one choice, here) and
    then try to satisfy its preconditions by generating more things.
    To satisfy [Ty_Var] (given [Gamma] and [T]), we need to generate
    [x] such that [bound_to Gamma x T]. But we already have such a
    generator!  We just need to wrap it in an [EVar].  *)

[has_type Gamma e T]를 만족하는 [e]를 생성하려면 생성자 하나를 고른 뒤 그 전제들을 만족할 값을
만들어야 한다. 여기서는 생성자가 하나뿐이다. [Gamma]와 [T]로 [Ty_Var]를 만족시키려면
[bound_to Gamma x T]를 만족하는 [x]가 필요하다. 이 생성기는 이미 있으니 결과를 [EVar]로 감싸기만
하면 된다.

Definition gen_typed_evar (Gamma : context) (T : ty) : G (option exp) :=
  x <-- gen_typed_id_from_context Gamma T;;
  ret (Some (EVar x)).

(** (Note that this is the [ret] of the [GOpt] monad.) *)

여기서 [ret]는 [GOpt] 모나드의 연산이다.

(** Now let's consider an extended typing relation, extending the
    previous one with all of the constructors of [has_type] that do
    not recursively require [has_type] as a side-condition. These will
    be the _base cases_ for our final generator. *)

이제 앞의 타입 관계에 [has_type]을 전제로 재귀적으로 요구하지 않는 생성자를 모두 추가해 보자. 이
생성자들이 최종 생성기의 기본 경우가 된다.

Module TypePlayground2.

Inductive has_type : context -> exp -> ty -> Prop :=
| Ty_Var : forall x T Gamma,
    bound_to Gamma x T -> has_type Gamma (EVar x) T
| Ty_Num : forall Gamma n,
    has_type Gamma  (ENum n) TNat
| Ty_True : forall Gamma, has_type Gamma ETrue TBool
| Ty_False : forall Gamma, has_type Gamma EFalse TBool.

End TypePlayground2.

(** We can already generate values satisfying [Ty_Var] using
    [gen_typed_evar].  For the rest of the rules, we will need to
    pattern match on the input [T], since [Ty_Num] can only be used if
    [T = TNat], while [Ty_True] and [Ty_False] can only be used if [T
    = TBool].  *)

[Ty_Var]를 만족하는 값은 [gen_typed_evar]로 만들 수 있다. 다른 규칙은 입력 타입 [T]에 대해 패턴
매칭해야 한다. [Ty_Num]은 [T = TNat]일 때만, [Ty_True]와 [Ty_False]는 [T = TBool]일 때만 쓸 수
있기 때문이다.

Definition base' Gamma T : list (G (option exp)) :=
      gen_typed_evar Gamma T ::
      match T with
      | TNat  => [ n <- arbitrary;; ret (Some (ENum n))]
      | TBool => [ ret (Some ETrue) ; ret (Some EFalse) ]
      end.

(** We now need to go from a list of (optional) generators to a
    single generator. We could do that using the [oneOf] combinator (which
    chooses uniformly), or the [freq] combinator (by adding weights).

이제 실패할 수 있는 여러 생성기를 담은 리스트를 하나의 생성기로 합칠 차례다. 균등하게 고르는
[oneOf]나 가중치를 붙여 고르는 [freq]를 써도 된다.

    Instead, we introduce a new one, called [backtrack]:

여기서는 대신 [backtrack]이라는 새 조합기를 도입한다.

       backtrack : list (nat * GOpt ?A) -> GOpt ?A
*)

(** Just like [freq], [backtrack] selects one of the generators
    according to the input weights. Unlike [freq], if the chosen
    generator fails (i.e. produces [None]), [backtrack] will discard
    it, choose another, and keep going until one succeeds or all
    possibilities are exhausted. Our base-case generator could then be
    like this: *)

[backtrack]은 [freq]와 같이 가중치에 따라 생성기 하나를 선택한다. 다만 고른 생성기가 [None]을
반환하면 그 생성기를 제외하고 다른 생성기를 고른다. 하나가 성공하거나 모든 후보가 소진될 때까지
반복한다. 이를 이용하면 기본 경우의 생성기를 다음처럼 쓸 수 있다.

Definition base Gamma T :=
      (2, gen_typed_evar Gamma T) ::
      match T with
      | TNat  => [ (2, n <- arbitrary;; ret (Some (ENum n)))]
      | TBool => [ (1, ret (Some ETrue))
                 ; (1, ret (Some EFalse)) ]
      end.

Definition gen_has_type_2 Gamma T := backtrack (base Gamma T).

(** To see how we handle recursive rules, let's consider a third
    sub-relation, [has_type_3], with just variables and addition: *)

재귀 규칙을 처리하는 방법을 보기 위해 이번에는 변수와 덧셈만 있는 세 번째 부분 관계 [has_type_3]를
살펴보자.

Module TypePlayground3.

Inductive has_type : context -> exp -> ty -> Prop :=
 | Ty_Var : forall x T Gamma,
     bound_to Gamma x T -> has_type Gamma (EVar x) T
 | Ty_Plus : forall Gamma e1 e2,
    has_type Gamma e1 TNat -> has_type Gamma e2 TNat ->
    has_type Gamma (EPlus e1 e2) TNat.

End TypePlayground3.

(** Typing derivations involving [EPlus] nodes are binary trees, so we
    need to add a [size] parameter to enforce termination. The base
    case ([Ty_Var3]) is handled using [gen_typed_evar] just like
    before.  The non-base case can choose between trying to generate
    [Ty_Var3] and trying to generate [Ty_Plus3]. For the latter, the
    input type [T] must be [TNat], otherwise it is not
    applicable. Once again, this leads to a match on [T]: *)

[EPlus] 노드를 포함한 타입 유도는 이진 트리이므로 종료를 보장하려면 [size] 매개변수가 필요하다.
기본 경우인 [Ty_Var3]은 앞에서처럼 [gen_typed_evar]로 처리한다. 재귀 경우에는 [Ty_Var3]이나
[Ty_Plus3] 생성을 시도할 수 있다. 후자는 입력 타입 [T]가 [TNat]일 때만 적용되므로 다시 [T]에
대해 패턴 매칭한다.

Fixpoint gen_has_type_3 size Gamma T : G (option exp) :=
  match size with
  | O => gen_typed_evar Gamma T
  | S size' =>
    backtrack
      ([ (1, gen_typed_evar Gamma T) ]
      ++ match T with
         | TNat =>
           [ (size, e1 <-- gen_has_type_3 size' Gamma TNat;;
                    e2 <-- gen_has_type_3 size' Gamma TNat;;
                    ret (Some (EPlus e1 e2))) ]
         | _ => []
         end)
  end.

(** Putting all this together, we get the full generator for
    well-typed expressions. *)

지금까지의 내용을 합치면 타입이 올바른 식을 만드는 완전한 생성기를 얻는다.

Fixpoint gen_exp_typed_sized
            (size : nat) (Gamma : context) (T : ty)
       : G (option exp) :=
  let base := base Gamma T in
  let recs size' :=
    match T with
    | TNat =>
      [ (size, e1 <-- gen_exp_typed_sized size' Gamma TNat ;;
            e2 <-- gen_exp_typed_sized size' Gamma TNat ;;
            ret (Some (EPlus e1 e2)) )
      ; (size, e1 <-- gen_exp_typed_sized size' Gamma TNat ;;
            e2 <-- gen_exp_typed_sized size' Gamma TNat ;;
            ret (Some (EMinus e1 e2)) )
      ; (size, e1 <-- gen_exp_typed_sized size' Gamma TNat ;;
            e2 <-- gen_exp_typed_sized size' Gamma TNat ;;
            ret (Some (EMult e1 e2)))]
    | TBool =>
    [ (size, e1 <-- gen_exp_typed_sized size' Gamma TNat ;;
             e2 <-- gen_exp_typed_sized size' Gamma TNat ;;
             ret (Some (EEq e1 e2)) )
       ; (size, e1 <-- gen_exp_typed_sized size' Gamma TNat ;;
             e2 <-- gen_exp_typed_sized size' Gamma TNat ;;
             ret (Some (ELe e1 e2)) )
       ; (size, e1 <-- gen_exp_typed_sized size' Gamma TBool ;;
             ret (Some (ENot e1)))
       ; (size, e1 <-- gen_exp_typed_sized size' Gamma TBool ;;
             e2 <-- gen_exp_typed_sized size' Gamma TBool ;;
             ret (Some (EAnd e1 e2))) ]
    end in
  match size with
  | O =>
    backtrack base
  | S size' =>
    backtrack (base ++ recs size')
  end.

(** When writing such complex generators, it's good to have some tests
    to verify that we are generating what we expect. For example, here
    we would expect [gen_exp_typed_sized] to always return expressions
    that are well typed.

복잡한 생성기를 작성할 때는 의도한 값이 나오는지도 검사해 두는 편이 좋다. 예를 들어
[gen_exp_typed_sized]가 반환하는 식은 항상 타입이 올바를 것으로 기대한다.

    We can use [forAll] to encode such a property. *)

이런 성질은 [forAll]로 표현할 수 있다.

Definition gen_typed_has_type :=
  let num_vars := 4 in
  let top_level_size := 3 in
  forAll (gen_context num_vars) (fun Gamma =>
  forAll arbitrary (fun T =>
  forAll (gen_exp_typed_sized top_level_size Gamma T) (fun me =>
  match me with
  | Some e => (has_type Gamma e T)?
  | None => false
  end))).

(* QuickChick gen_typed_has_type. *)

(* ################################################################# *)
(** * Values and States *)

* 값과 상태

(* ================================================================= *)
(** ** Values *)

** 값

(** In the original Imp language from _Logical Foundations_, variables
    ranged over natural numbers, so states were just maps from
    identifiers to [nat].  Since we now want to extend this to also
    include booleans, we need a type of [value]s that includes
    both. *)

_Logical Foundations_의 Imp에서는 변수가 자연수만 가리켰으므로 상태는 식별자를 [nat]로 보내는
맵이었다. 이제 불리언도 담으려면 두 종류를 모두 포함하는 [value] 타입이 필요하다.

Inductive value := VNat : nat -> value | VBool : bool -> value.

QCDerive Show for value.

(** We can also quickly define a typing relation for values, a Dec instance
    for it, and a generator for values of a given type. *)

값의 타입 관계와 그 관계의 Dec 인스턴스, 그리고 주어진 타입의 값을 만드는 생성기도 쉽게 정의할
수 있다.

Inductive has_type_value : value -> ty -> Prop :=
  | TyVNat  : forall n, has_type_value (VNat  n) TNat
  | TyVBool : forall b, has_type_value (VBool b) TBool.

#[export] Instance dec_has_type_value v T : Dec (has_type_value v T).
Proof. constructor; unfold ssrbool.decidable.
destruct v; destruct T; solve_sum.
Defined.

Definition gen_typed_value (T : ty) : G value :=
  match T with
  | TNat  => n <- arbitrary;; ret (VNat n)
  | TBool => b <- arbitrary;; ret (VBool b)
  end.

(* ================================================================= *)
(** ** States *)

** 상태

(** _States_ in TImp are just maps from identifiers to values *)

TImp의 상태는 식별자를 값에 대응시키는 맵이다.

Definition state := Map value.

(** We introduce an inductive relation that specifies when a state is
    well typed in a context (that is, when all of its variables are
    mapped to values of appropriate types).

이제 어떤 상태가 문맥에서 올바른 타입을 갖는지 나타내는 귀납적 관계를 도입한다. 즉, 상태의 모든
변수가 문맥에서 요구하는 타입의 값에 연결되는지를 표현한다.

    We encode this in an element-by-element style inductive relation:
    empty states are only well typed with respect to an empty context,
    while non-empty states need to map their head identifier to a value of
    the appropriate type (and their tail must similarly be well
    typed). *)

이 관계는 원소별로 정의한다. 빈 상태는 빈 문맥에서만 타입이 올바르다. 비어 있지 않은 상태에서는
첫 식별자에 맞는 타입의 값이 연결되어야 하고 남은 상태도 남은 문맥에서 타입이 올바라야 한다.

Inductive well_typed_state : context -> state -> Prop :=
| TS_Empty : well_typed_state map_empty map_empty
| TS_Elem  : forall x v T st Gamma,
    has_type_value v T -> well_typed_state Gamma st ->
    well_typed_state ((x,T)::Gamma) ((x,v)::st).

#[export] Instance dec_well_typed_state Gamma st : Dec (well_typed_state Gamma st).
Proof.
constructor; unfold ssrbool.decidable.
generalize dependent Gamma.
induction st; intros; destruct Gamma; solve_sum.
destruct a as [a v]; destruct p as [a' T].
destruct (@dec (a = a') _ ); solve_sum.
subst; specialize (IHst Gamma); destruct IHst; solve_sum.
destruct (dec_has_type_value v T); destruct dec; solve_sum.
Defined.

(** To write a generator for well-typed states given a context
    [Gamma], we use the QuickChick combinator
    [sequenceGen : list (G A) -> G (list A)], which takes a list of
    generators and produces a generator for lists.

주어진 문맥 [Gamma]에서 타입이 올바른 상태를 생성하기 위해 QuickChick의
[sequenceGen : list (G A) -> G (list A)]를 쓴다. 생성기의 리스트를 받아 리스트의 생성기로 바꾸는
조합기다.

    We just need to iterate ([map]) through the context, producing an
    arbitrary value of the appropriate type for each pair [(x,T)]. The
    [sequenceGen] combinator will then chain all those generators in
    sequence, producing a generator for well-typed states *)

문맥의 각 [(x,T)]를 [map]으로 순회해 해당 타입의 임의 값을 생성하도록 한다. [sequenceGen]은 이
생성기들을 순서대로 연결해 타입이 올바른 상태의 생성기를 만든다.

Definition gen_well_typed_state (Gamma : context) : G state :=
  sequenceGen (List.map (fun '(x, T) =>
                           v <- gen_typed_value T;;
                           ret (x, v)) Gamma).

(* ################################################################# *)
-/

namespace TypePlayground1
inductive HasType (ctx : Context) : Exp → Ty → Prop where
  | var {x t} : boundTo ctx x t → HasType ctx (.var x) t
end TypePlayground1

def genTypedEVar (ctx : Context) (t : Ty) : G (Option Exp) :=
  Option.map Exp.var <$> genTypedIdFromContext ctx t

namespace TypePlayground2
inductive HasType (ctx : Context) : Exp → Ty → Prop where
  | var {x t} : boundTo ctx x t → HasType ctx (.var x) t
  | num (n) : HasType ctx (.num n) .nat
  | litTrue : HasType ctx .litTrue .bool
  | litFalse : HasType ctx .litFalse .bool
end TypePlayground2

def genBase (ctx : Context) (t : Ty) : List (Nat × G (Option Exp)) :=
  let variableChoice := (Option.map Exp.var) <$> genTypedIdFromContext ctx t
  let constants : List (Nat × G (Option Exp)) := match t with
    | .nat => [(2, (fun (n : Nat) => some (Exp.num n)) <$> Gen.arbitrary)]
    | .bool => [(1, pure (some .litTrue)), (1, pure (some .litFalse))]
  (2, variableChoice) :: constants

private def genBinary (ctor : Exp → Exp → Exp) (g : G (Option Exp)) : G (Option Exp) :=
  bindGenOpt g fun l => bindGenOpt g fun r => pure (some (ctor l r))

def genBaseUnweighted (ctx : Context) (t : Ty) := (genBase ctx t).map Prod.snd
def genHasType2 (ctx : Context) (t : Ty) := backtrack (genBase ctx t)

namespace TypePlayground3
inductive HasType (ctx : Context) : Exp → Ty → Prop where
  | var {x t} : boundTo ctx x t → HasType ctx (.var x) t
  | plus {a b} : HasType ctx a .nat → HasType ctx b .nat → HasType ctx (.plus a b) .nat
end TypePlayground3

def genHasType3 : Nat → Context → Ty → G (Option Exp)
  | 0, ctx, t => genTypedEVar ctx t
  | n+1, ctx, t =>
    let base := [(1, genTypedEVar ctx t)]
    match t with
    | .bool => backtrack base
    | .nat => backtrack (base ++ [(n+1, genBinary .plus (genHasType3 n ctx .nat))])

def genExpTypedSized : Nat → Context → Ty → G (Option Exp)
  | 0, ctx, t => backtrack (genBase ctx t)
  | n+1, ctx, t =>
    let numbers := genExpTypedSized n ctx .nat
    let bools := genExpTypedSized n ctx .bool
    let recursiveChoices : List (G (Option Exp)) := match t with
      | .nat => [genBinary .plus numbers, genBinary .minus numbers, genBinary .mult numbers]
      | .bool => [genBinary .eq numbers, genBinary .le numbers,
          (Option.map Exp.neg) <$> bools, genBinary .and bools]
    backtrack (genBase ctx t ++ recursiveChoices.map (fun g => (n+1, g)))

inductive Value where
  | nat (n : Nat)
  | bool (b : Bool)
  deriving Repr, DecidableEq

abbrev State := Map Value

def valueTy : Value → Ty
  | .nat _ => .nat
  | .bool _ => .bool

inductive WellTypedState : Context → State → Prop where
  | empty : WellTypedState [] []
  | cons {ctx st x t v} : valueTy v = t → WellTypedState ctx st →
      WellTypedState ((x, t) :: ctx) ((x, v) :: st)

def genTypedValue : Ty → G Value
  | .nat => Value.nat <$> Gen.arbitrary
  | .bool => Value.bool <$> Gen.arbitrary

def genTypedSubtype : (t : Ty) → G {v : Value // valueTy v = t}
  | .nat => (fun n => ⟨.nat n, rfl⟩) <$> Gen.arbitrary
  | .bool => (fun b => ⟨.bool b, rfl⟩) <$> Gen.arbitrary

instance (t : Ty) : GenSizedSuchThat Value (fun v => valueTy v = t) :=
  genSuchThatFromSubtype (fun v => valueTy v = t) fun _ => genTypedSubtype t

def decOptHasTypeValue (v : Value) (t : Ty) : Option Bool := some (decide (valueTy v = t))

theorem decOptHasTypeValue_correct (v : Value) (t : Ty) :
    decOptHasTypeValue v t = some true ↔ valueTy v = t := by simp [decOptHasTypeValue]

def canonicalState (st : State) : Context := st.map fun (x,v) => (x, valueTy v)

theorem wellTypedState_iff (ctx : Context) (st : State) :
    WellTypedState ctx st ↔ canonicalState st = ctx := by
  constructor
  · intro h
    induction h with
    | empty => rfl
    | cons hv _ ih => simp_all [canonicalState]
  · intro h
    subst ctx
    induction st with
    | nil => exact .empty
    | cons p rest ih => exact .cons rfl ih

instance (ctx : Context) (st : State) : Decidable (WellTypedState ctx st) :=
  if h : canonicalState st = ctx then isTrue ((wellTypedState_iff ctx st).mpr h)
  else isFalse (fun typed => h ((wellTypedState_iff ctx st).mp typed))

def genWellTypedState (ctx : Context) : G State :=
  ctx.mapM fun (x,t) => do pure (x, ← genTypedValue t)

/-
(** * Evaluation *)

* 평가

(** The evaluation function takes a state and an expression and
    returns an optional value, which can be [None] if the expression
    encounters a dynamic type error like trying to perform addition on
    a boolean. *)

평가 함수는 상태와 식을 받아 값이 있을 수도, 없을 수도 있는 결과를 반환한다. 예를 들어 불리언에
덧셈을 적용하는 동적 타입 오류를 만나면 [None]을 반환할 수 있다.

Fixpoint eval (st : state) (e : exp) : option value :=
  match e with
  | EVar x => map_get st x
  | ENum n => Some (VNat n)
  | EPlus e1 e2 =>
    match eval st e1, eval st e2 with
    | Some (VNat n1), Some (VNat n2) => Some (VNat (n1 + n2))
    | _, _ => None
    end
  | EMinus e1 e2 =>
    match eval st e1, eval st e2 with
    | Some (VNat n1), Some (VNat n2) => Some (VNat (n1 - n2))
    | _, _ => None
    end
  | EMult e1 e2 =>
    match eval st e1, eval st e2 with
    | Some (VNat n1), Some (VNat n2) => Some (VNat (n1 * n2))
    | _, _ => None
    end
  | ETrue       => Some (VBool true  )
  | EFalse      => Some (VBool false )
  | EEq e1 e2 =>
    match eval st e1, eval st e2 with
    | Some (VNat n1), Some (VNat n2) => Some (VBool (n1 =? n2))
    | _, _ => None
    end
  | ELe e1 e2 =>
    match eval st e1, eval st e2 with
    | Some (VNat n1), Some (VNat n2) => Some (VBool (n1 <? n2))
    | _, _ => None
    end
  | ENot e =>
    match eval st e with
    | Some (VBool b) => Some (VBool (negb b))
    | _ => None
    end
  | EAnd e1 e2  =>
    match eval st e1, eval st e2 with
(* Let's include a silly bug here! *)

여기에 일부러 단순한 오류 하나를 넣어 보자.
    | Some (VBool b), Some (VNat n2) => Some (VBool (negb b))
(*  | Some (VBool b1), Some (VBool b2) => Some (VBool (andb b1 b2)) *)
    | _, _ => None
    end
  end.

(** We will see in a later chapter ([QuickChickTool]) how we can
    use QuickChick to introduce such _mutations_ and have them

뒤의 [QuickChickTool] 장에서는 QuickChick으로 이런 변이를 도입하고
-/

private def onNats (f : Nat → Nat → Value) : Option Value → Option Value → Option Value
  | some (.nat x), some (.nat y) => some (f x y)
  | _, _ => none

def eval (st : State) : Exp → Option Value
  | .var x => mapGet x st
  | .num n => some (.nat n)
  | .plus a b => onNats (fun x y => .nat (x+y)) (eval st a) (eval st b)
  | .minus a b => onNats (fun x y => .nat (x-y)) (eval st a) (eval st b)
  | .mult a b => onNats (fun x y => .nat (x*y)) (eval st a) (eval st b)
  | .litTrue => some (.bool true)
  | .litFalse => some (.bool false)
  | .eq a b => onNats (fun x y => .bool (x == y)) (eval st a) (eval st b)
  | .le a b => onNats (fun x y => .bool (decide (x < y))) (eval st a) (eval st b)
  | .neg a => match eval st a with
    | some (.bool b) => some (.bool (!b))
    | _ => none
  | .and a b => match eval st a, eval st b with
    | some (.bool v), some (.nat _) => some (.bool (!v))
    | _, _ => none

example : eval [] (.and .litTrue .litFalse) = none := rfl

/-
    automatically checked. *)

자동으로 검사하는 방법을 살펴본다.

(** _Type soundness_ states that, if we have an expression [e] of a
    given type [T] as well as a well-typed state [st], then evaluating
    [e] in [st] will never fail.*)

타입 건전성이란 타입 [T]인 식 [e]와 타입이 올바른 상태 [st]가 주어졌을 때 [st]에서 [e]를
평가하면 절대 실패하지 않는다는 성질이다.

Definition isNone {A : Type} (m : option A) :=
  match m with
  | None => true
  | Some _ => false
  end.

Conjecture expression_soundness : forall Gamma st e T,
    well_typed_state Gamma st ->  Gamma ||- e \IN T ->
    isNone (eval st e) = false.

(** To test this property, we construct an appropriate checker: *)

이 성질을 테스트할 검사기를 다음처럼 구성한다.

Definition expression_soundness_exec :=
  let num_vars := 4 in
  let top_level_size := 3 in
  forAll (gen_context num_vars)  (fun Gamma =>
  forAll (gen_well_typed_state Gamma) (fun st =>
  forAll arbitrary (fun T =>
  forAll (gen_exp_typed_sized 3 Gamma T) (fun me =>
  match me with
  | Some e => negb (isNone (eval st e))
  | _ => true
  end)))).

(* QuickChick expression_soundness_exec.

     ===>
       QuickChecking expression_soundness_exec
       [(1,TNat), (2,TNat), (3,TBool), (4,TNat)]
       [(1,VNat 0), (2,VNat 0), (3,VBool true), (4,VNat 0)]
       TBool
       Some EAnd (EAnd (EEq (EVar 4) (EVar 1)) (EEq (ENum 0) (EVar 4))) EFalse
       *** Failed after 8 tests and 0 shrinks. (0 discards)
*)
(** Where is the bug??  Looks like we need some shrinking! *)

어디가 잘못됐을까? 반례를 좀 더 줄여야 할 듯하다.

(* ================================================================= *)
(** ** Shrinking for Expressions *)

** 식 축소하기

(** Let's see what happens if we use the default shrinker for
    expressions carelessly. *)

식의 기본 축소기를 그대로 적용하면 무슨 일이 생기는지 보자.

QCDerive Shrink for exp.

Definition expression_soundness_exec_firstshrink :=
  let num_vars := 4 in
  let top_level_size := 3 in
  forAll (gen_context num_vars)  (fun Gamma =>
  forAll (gen_well_typed_state Gamma) (fun st =>
  forAll arbitrary (fun T =>
  forAllShrink (gen_exp_typed_sized 3 Gamma T) shrink (fun me =>
  match me with
  | Some e => negb (isNone (eval st e))
  | _ => true
  end)))).

(* QuickChick expression_soundness_exec_firstshrink.

     ===>
       QuickChecking expression_soundness_exec_firsttry
       [(1,TBool), (2,TNat), (3,TBool), (4,TBool)]
       [(1,VBool false), (2,VNat 0), (3,VBool true), (4,VBool false)]
       TBool
       Some EAnd (ENum 0) ETrue
       *** Failed after 28 tests and 7 shrinks. (0 discards)
*)

(** The expression shrank to something ill-typed! Since it causes the
    checker to fail, QuickChick views this as a succesfull shrink, even
    though this could not actually be produced by our generator and
    doesn't satisfy our preconditions!  One solution would be to check
    the preconditions in the Checker, filtering out shrinks.  But that
    would be inefficient. *)

축소한 결과는 타입이 올바르지 않은 식이다. 이 식도 검사기를 실패하게 하므로 QuickChick은 축소에
성공했다고 본다. 하지만 원래 생성기는 이런 식을 만들 수 없고 사전조건도 만족하지 않는다.
검사기에서 사전조건을 확인해 축소 결과를 걸러 낼 수도 있지만 비효율적이다.

(** We not only need to shrink expressions, we need to shrink them so
    that their type is preserved! To accomplish this, we need to
    intuitively follow the opposite of the procedure we did for
    generators: look at a typing derivation and see what parts of it
    we can shrink to while maintaining their types so that the type of
    the entire thing is preserved.

식의 크기를 줄이면서 타입도 보존해야 한다. 생성기를 만들 때의 과정을 거꾸로 따라가면 된다. 타입
유도에서 어느 부분으로 줄여도 그 부분의 타입이 유지되고 식 전체의 타입도 달라지지 않는지
살펴보자.

    As in the case of [gen_exp_typed], we are going to build up the
    full shrinker in steps. Let's begin with shrinking constants.

[gen_exp_typed] 때와 마찬가지로 축소기도 단계적으로 완성하자. 우선 상수를 줄인다.

    - If [e = ENum x] for some [x], all we can do is try to shrink
      [x].

- 어떤 [x]에 대해 [e = ENum x]라면 [x]를 줄이는 방법밖에 없다.
    - If [e = ETrue] or [e = EFalse], we could shrink it to the other.
      But remember, we don't want to do both, as this would lead to an
      infinite loop in shrinking!  We choose to shrink [EFalse] to
      [ETrue]. *)

- [e = ETrue]나 [e = EFalse]라면 다른 쪽으로 바꿀 수 있다. 하지만 두 방향을 모두 허용하면 축소가
무한히 반복된다. 여기서는 [EFalse]에서 [ETrue]로만 줄인다.

Definition shrink_base (e : exp) : list exp :=
  match e with
  | ENum n => map ENum (shrink n)
  | ETrue => []
  | EFalse => [ETrue]
  | _ => []
  end.

(** The next case, [EVar], must take the type [T] to be preserved into
    account. To shrink an [EVar] we could try shrinking the inner
    identifier, but shrinking an identifier by shrinking its natural
    number representation makes little sense. Better, we can try to
    shrink the [EVar] to a constant of the appropriate type. *)

다음 경우인 [EVar]에서는 보존할 타입 [T]를 고려해야 한다. 식별자 내부의 자연수를 줄일 수도
있지만, 이름을 나타내는 숫자를 줄여 봐야 의미가 없다. 대신 [EVar]를 같은 타입의 상수로 바꾼다.

Definition shrink_evar (T : ty) (e : exp) : list exp :=
  match e with
  | EVar x =>
    match T with
    | TNat => [ENum 0]
    | TBool => [ETrue ; EFalse]
    end
  | _ => []
  end.

(** Finally, we need to be able to shrink the recursive cases. Consider
    [EPlus e1 e2]:

마지막으로 재귀 경우도 축소할 수 있어야 한다. [EPlus e1 e2]를 살펴보자.
      - We could try (recursively) shrinking [e1] or [e2] preserving their
        [TNat] type.

- [e1]이나 [e2]의 [TNat] 타입을 유지하면서 재귀적으로 줄일 수 있다.
      - We could try to shrink directly to [e1] or [e2] since their type
        is the same as [EPlus e1 e2]. *)

- [e1]과 [e2]의 타입은 [EPlus e1 e2]와 같으므로 둘 중 하나만 남길 수도 있다.

(** On the other hand, consider [EEq e1 e2]:

이번에는 [EEq e1 e2]를 살펴보자.
      - Again, we could recursively shrink [e1] or [e2].

- 마찬가지로 [e1]이나 [e2]를 재귀적으로 줄일 수 있다.
      - But we can't shrink _to_ [e1] or [e2] since they are of a
        different type.

- 하지만 타입이 다르므로 [e1]이나 [e2]만 남길 수는 없다.
      - For faster shrinking, we can also try to shrink such expressions
        to boolean constants directly. *)

- 더 빨리 줄이려면 이런 식을 불리언 상수로 바로 바꾸는 방법도 있다.

Fixpoint shrink_rec (T : ty) (e : exp) : list exp :=
  match e with
  | EPlus e1 e2 =>
    e1 :: e2
       :: (List.map (fun e1' => EPlus e1' e2) (shrink_rec T e1))
       ++ (List.map (fun e2' => EPlus e1 e2') (shrink_rec T e2))
  | EEq e1 e2 =>
    ETrue :: EFalse
       :: (List.map (fun e1' => EEq e1' e2) (shrink_rec TNat e1))
       ++ (List.map (fun e2' => EEq e1 e2') (shrink_rec TNat e2))
  | _ => []
  end.

(** Putting it all together yields the following smart shrinker: *)

이를 모두 합치면 타입을 고려하는 다음 축소기를 얻는다.

Fixpoint shrink_exp_typed (T : ty) (e : exp) : list exp :=
  match e with
  | EVar _ =>
    match T with
    | TNat => [ENum 0]
    | TBool => [ETrue ; EFalse]
    end
  | ENum _ => []
  | ETrue => []
  | EFalse => [ETrue]
  | EPlus e1 e2 =>
    e1 :: e2
       :: (List.map (fun e1' => EPlus e1' e2) (shrink_exp_typed T e1))
       ++ (List.map (fun e2' => EPlus e1 e2') (shrink_exp_typed T e2))
  | EMinus e1 e2 =>
    e1 :: e2 :: (EPlus e1 e2)
       :: (List.map (fun e1' => EMinus e1' e2) (shrink_exp_typed T e1))
       ++ (List.map (fun e2' => EMinus e1 e2') (shrink_exp_typed T e2))
  | EMult e1 e2 =>
    e1 :: e2 :: (EPlus e1 e2)
       :: (List.map (fun e1' => EMult e1' e2) (shrink_exp_typed T e1))
       ++ (List.map (fun e2' => EMult e1 e2') (shrink_exp_typed T e2))
  | EEq e1 e2 =>
    ETrue :: EFalse
       :: (List.map (fun e1' => EEq e1' e2) (shrink_exp_typed TNat e1))
       ++ (List.map (fun e2' => EEq e1 e2') (shrink_exp_typed TNat e2))
  | ELe e1 e2 =>
    ETrue :: EFalse :: (EEq e1 e2)
       :: (List.map (fun e1' => ELe e1' e2) (shrink_exp_typed TNat e1))
       ++ (List.map (fun e2' => ELe e1 e2') (shrink_exp_typed TNat e2))
  | ENot e =>
    ETrue :: EFalse :: e :: (List.map ENot (shrink_exp_typed T e))
  | EAnd e1 e2 =>
    ETrue :: EFalse :: e1 :: e2
       :: (List.map (fun e1' => EAnd e1' e2) (shrink_exp_typed TBool e1))
       ++ (List.map (fun e2' => EAnd e1 e2') (shrink_exp_typed TBool e2))
  end.

(** As we saw for generators, we can also perform sanity checks on our
    shrinkers.  Here, when the shrinker is applied to an expression of
    a given type, all of its results should have the same type. *)

생성기와 마찬가지로 축소기도 의도대로 동작하는지 검사할 수 있다. 주어진 타입의 식을 축소하면
결과로 나오는 식들의 타입이 모두 원래 타입과 같아야 한다.

Definition shrink_typed_has_type :=
  let num_vars := 4 in
  let top_level_size := 3 in
  forAll (gen_context num_vars) (fun Gamma =>
  forAll arbitrary (fun T =>
  forAll (gen_exp_typed_sized top_level_size Gamma T) (fun me =>
  match me with
  | Some e =>
    List.forallb (fun e' => (has_type Gamma e' T)?) (shrink_exp_typed T e)
  | _ => false
  end))).

(* QuickChick shrink_typed_has_type. *)

(* ================================================================= *)
(** ** Back to Soundness

** 다시 건전성으로

    To lift the shrinker to optional expressions, QuickChick provides
    the following function. *)

QuickChick은 축소기를 선택적 식에도 적용할 수 있도록 다음 함수를 제공한다.

Definition lift_shrink {A}
              (shr : A -> list A) (m : option A)
           : list (option A) :=
  match m with
  | Some x => List.map Some (shr x)
  | _ => []
  end.

(** Armed with shrinking, we can pinpoint the bug in the [EAnd] branch
    of the evaluator. *)

이제 반례를 축소해 평가기의 [EAnd] 분기에 있는 오류를 정확히 짚을 수 있다.

Definition expression_soundness_exec' :=
  let num_vars := 4 in
  let top_level_size := 3 in
  forAll (gen_context num_vars)  (fun Gamma =>
  forAll (gen_well_typed_state Gamma) (fun st =>
  forAll arbitrary (fun T =>
  forAllShrink (gen_exp_typed_sized 3 Gamma T)
               (lift_shrink (shrink_exp_typed T))
               (fun me =>
  match me with
  | Some e => negb (isNone (eval st e))
  | _ => true
  end)))).

(* QuickChick expression_soundness_exec'.

     ===>
        QuickChecking expression_soundness_exec'
        [(1,TNat), (2,TNat), (3,TNat), (4,TBool)]
        [(1,VNat 0), (2,VNat 0), (3,VNat 0), (4,VBool false)]
        TBool
        Some EAnd ETrue ETrue
        *** Failed after 8 tests and 1 shrinks. (0 discards)
*)

(* ################################################################# *)
(** * Well-Typed Programs *)

* 타입이 올바른 프로그램

(** Now we're ready to introduce TImp commands; they are just like the
    ones in Imp. *)

이제 TImp의 명령문을 소개한다. 명령문의 종류는 Imp와 같다.

Inductive com : Type :=
  | CSkip  : com
  | CAsgn   : id  -> exp -> com
  | CSeq   : com -> com -> com
  | CIf    : exp -> com -> com -> com
  | CWhile : exp -> com -> com.

Notation "'SKIP'" :=
  CSkip.
Notation "x '::=' a" :=
  (CAsgn x a) (at level 60).
Notation "c1 ;;; c2" :=
  (CSeq c1 c2) (at level 80, right associativity).
Notation "'WHILE' b 'DO' c 'END'" :=
  (CWhile b c) (at level 80, right associativity).
Notation "'TEST' c1 'THEN' c2 'ELSE' c3 'FI'" :=
  (CIf c1 c2 c3) (at level 80, right associativity).

QCDerive Show for com.

(** (Of course, the derived [Show] instance is not going to use these
    notations!) *)

물론 자동으로 유도한 [Show] 인스턴스는 이 표기법으로 출력하지 않는다.

(** We can now define what it means for a command to be well typed
    for a given context. The interesting cases are [TAsgn] and [TIf]/[TWhile].
    The first one, ensures that the type of the variable we are
    assigning to is the same as that of the expression. The latter,
    requires that the conditional is indeed a boolean expression.

주어진 문맥에서 명령문의 타입이 올바르다는 것이 무엇인지 정의하자. 눈여겨볼 규칙은 [TAsgn]과
[TIf]/[TWhile]이다. [TAsgn]은 대입할 변수와 식의 타입이 같아야 한다고 요구한다. [TIf]와 [TWhile]은
조건식이 불리언이어야 한다고 요구한다.
 *)

Inductive well_typed_com : context -> com -> Prop :=
  | TSkip : forall Gamma, well_typed_com Gamma CSkip
  | TAsgn  : forall Gamma x e T,
      bound_to Gamma x T ->
      Gamma ||- e \IN T ->
      well_typed_com Gamma (CAsgn x e)
  | TSeq  : forall Gamma c1 c2,
      well_typed_com Gamma c1 -> well_typed_com Gamma c2 ->
      well_typed_com Gamma (CSeq c1 c2)
  | TIf : forall Gamma b c1 c2,
      Gamma ||- b \IN TBool ->
      well_typed_com Gamma c1 -> well_typed_com Gamma c2 ->
      well_typed_com Gamma (CIf b c1 c2)
  | TWhile : forall Gamma b c,
      Gamma ||- b \IN TBool -> well_typed_com Gamma c ->
      well_typed_com Gamma (CWhile b c).

(* ================================================================= *)
-/

def genTypedHasType : Checker :=
  forAll (genContext 4) fun ctx =>
  forAll (Gen.arbitrary : G Ty) fun t =>
  forAll (genExpTypedSized 3 ctx t) fun candidate =>
    match candidate with
    | none => true
    | some e => decide (inferTy ctx e = some t)

def expressionSoundnessExec : Checker :=
  forAll (genContext 4) fun ctx =>
  forAll (genWellTypedState ctx) fun st =>
  forAll (Gen.arbitrary : G Ty) fun t =>
  forAll (genExpTypedSized 3 ctx t) fun candidate =>
    match candidate with
    | none => true
    | some e => (eval st e).isSome

private def shrinkBinary (ctor : Exp → Exp → Exp) (a b : Exp)
    (left right : List Exp) :=
  left.map (fun e => ctor e b) ++ right.map (fun e => ctor a e)

def shrinkExpTyped (t : Ty) : Exp → List Exp
  | .var _ => match t with
    | .nat => [.num 0]
    | .bool => [.litTrue, .litFalse]
  | .num _ | .litTrue => []
  | .litFalse => [.litTrue]
  | .plus a b => [a,b] ++ shrinkBinary .plus a b (shrinkExpTyped t a) (shrinkExpTyped t b)
  | .minus a b => [a,b,.plus a b] ++ shrinkBinary .minus a b (shrinkExpTyped t a) (shrinkExpTyped t b)
  | .mult a b => [a,b,.plus a b] ++ shrinkBinary .mult a b (shrinkExpTyped t a) (shrinkExpTyped t b)
  | .eq a b => [.litTrue,.litFalse] ++ shrinkBinary .eq a b (shrinkExpTyped .nat a) (shrinkExpTyped .nat b)
  | .le a b => [.litTrue,.litFalse,.eq a b] ++ shrinkBinary .le a b (shrinkExpTyped .nat a) (shrinkExpTyped .nat b)
  | .neg e => [.litTrue,.litFalse,e] ++ (shrinkExpTyped t e).map Exp.neg
  | .and a b => [.litTrue,.litFalse,a,b] ++ shrinkBinary .and a b (shrinkExpTyped .bool a) (shrinkExpTyped .bool b)

def shrinkBase : Exp → List Exp
  | .num n => (Shrink.shrink n).map Exp.num
  | .litFalse => [.litTrue]
  | _ => []

def shrinkEVar (t : Ty) : Exp → List Exp
  | .var _ => if t = .nat then [.num 0] else [.litTrue,.litFalse]
  | _ => []

def shrinkRec (t : Ty) : Exp → List Exp
  | .plus l r => [l,r] ++ shrinkBinary .plus l r (shrinkRec t l) (shrinkRec t r)
  | .eq l r => [.litTrue,.litFalse] ++ shrinkBinary .eq l r (shrinkRec .nat l) (shrinkRec .nat r)
  | _ => []

def shrinkUntyped : Exp → List Exp
  | .var _ => []
  | .litTrue => []
  | .litFalse => [.litTrue]
  | .num n => (Shrink.shrink n).map Exp.num
  | .neg a => a :: (shrinkUntyped a).map Exp.neg
  | .plus a b => [a,b] ++ shrinkBinary .plus a b (shrinkUntyped a) (shrinkUntyped b)
  | .minus a b => [a,b] ++ shrinkBinary .minus a b (shrinkUntyped a) (shrinkUntyped b)
  | .mult a b => [a,b] ++ shrinkBinary .mult a b (shrinkUntyped a) (shrinkUntyped b)
  | .eq a b => [a,b] ++ shrinkBinary .eq a b (shrinkUntyped a) (shrinkUntyped b)
  | .le a b => [a,b] ++ shrinkBinary .le a b (shrinkUntyped a) (shrinkUntyped b)
  | .and a b => [a,b] ++ shrinkBinary .and a b (shrinkUntyped a) (shrinkUntyped b)

def liftShrink (shrink : α → List α) : Option α → List (Option α)
  | some x => (shrink x).map some
  | none => []

def expressionSoundnessExecFirstShrink : Checker :=
  forAll (genContext 4) fun ctx =>
  forAll (genWellTypedState ctx) fun st =>
  forAll (Gen.arbitrary : G Ty) fun t =>
    forAllShrink (genExpTypedSized 3 ctx t) (liftShrink shrinkUntyped) fun candidate =>
      match candidate with
      | none => true
      | some e => (eval st e).isSome

def shrinkTypedHasType : Checker :=
  forAll (genContext 4) fun ctx =>
  forAll (Gen.arbitrary : G Ty) fun t =>
  forAll (genExpTypedSized 3 ctx t) fun candidate =>
    match candidate with
    | none => false
    | some e => (shrinkExpTyped t e).all fun s => decide (Typing ctx s t)

def expressionSoundnessExecShrink : Checker :=
  forAll (genContext 4) fun ctx =>
  forAll (genWellTypedState ctx) fun st =>
  forAll (Gen.arbitrary : G Ty) fun t =>
    let shrink : Option Exp → List (Option Exp) := fun candidate =>
      match candidate with
      | none => []
      | some e => (shrinkExpTyped t e).map some
    forAllShrink (genExpTypedSized 3 ctx t) shrink fun candidate =>
      match candidate with
      | none => true
      | some e => (eval st e).isSome

inductive Com where
  | skip
  | assign (x : Id) (e : Exp)
  | seq (a b : Com)
  | branch (e : Exp) (yes no : Com)
  | loop (e : Exp) (body : Com)
  deriving Repr

inductive WellTypedCom (ctx : Context) : Com → Prop where
  | skip : WellTypedCom ctx .skip
  | assign {x e t} : boundTo ctx x t → HasType ctx e t → WellTypedCom ctx (.assign x e)
  | seq {a b} : WellTypedCom ctx a → WellTypedCom ctx b → WellTypedCom ctx (.seq a b)
  | branch {e a b} : HasType ctx e .bool → WellTypedCom ctx a → WellTypedCom ctx b →
      WellTypedCom ctx (.branch e a b)
  | loop {e a} : HasType ctx e .bool → WellTypedCom ctx a → WellTypedCom ctx (.loop e a)

/-
(** ** Decidable instance for well-typed. *)

** 명령문 타입의 판정 가능성 인스턴스

(** A couple of lemmas and a custom tactic will help the decidability
    proof... *)

보조정리 두 개와 전용 전술을 이용하면 판정 가능성을 증명하기가 쉬워진다.

Lemma bind_deterministic Gamma x (T1 T2 : ty) :
  bound_to Gamma x T1 -> bound_to Gamma x T2 ->
  T1 = T2.
Proof.
  destruct T1; destruct T2; intros H1 H2; eauto;
    inversion H1; inversion H2; congruence.
Qed.

Lemma has_type_deterministic Gamma e (T1 T2 : ty) :
  has_type e Gamma T1 -> has_type e Gamma T2 ->
  T1 = T2.
Proof.
  destruct T1; destruct T2; intros H1 H2; eauto;
    inversion H1; inversion H2; subst; eauto; try congruence;
  inversion H7; subst;
    eapply bind_deterministic; eauto.
Qed.

Ltac solve_det :=
  match goal with
  | [ H1 : bound_to _ _ ?T1 ,
      H2 : bound_to _ _ ?T2 |- _ ] =>
    assert (T1 = T2) by (eapply bind_deterministic; eauto)
  | [ H1 : has_type _ _ ?T1 ,
      H2 : has_type _ _ ?T2 |- _ ] =>
    assert (T1 = T2) by (eapply bind_deterministic; eauto)
  end.

(** Now, here is a brute-force decision procedure for the typing
    relation (which amounts to a simple typechecker). *)

다음은 가능한 경우를 모두 따져 타입 관계를 판정하는 절차다. 간단한 타입 검사기에 해당한다.

-/

def checkCommand (ctx : Context) : Com → Bool
  | .skip => true
  | .assign x e => match mapGet x ctx with
    | none => false
    | some t => decide (inferTy ctx e = some t)
  | .seq a b => checkCommand ctx a && checkCommand ctx b
  | .branch e a b =>
    decide (inferTy ctx e = some .bool) && checkCommand ctx a && checkCommand ctx b
  | .loop e body => decide (inferTy ctx e = some .bool) && checkCommand ctx body

theorem checkCommand_of_typed (h : WellTypedCom ctx c) : checkCommand ctx c = true := by
  induction h <;> simp_all [checkCommand, boundTo, HasType]

theorem typed_of_checkCommand (c : Com) (h : checkCommand ctx c = true) : WellTypedCom ctx c := by
  induction c with
  | skip => exact .skip
  | assign x e =>
    cases hx : mapGet x ctx with
    | none => simp [checkCommand,hx] at h
    | some t =>
      have he : inferTy ctx e = some t := by simpa [checkCommand,hx] using h
      exact .assign hx he
  | seq a b ha hb =>
    obtain ⟨l,r⟩ := Bool.and_eq_true_iff.mp h
    exact .seq (ha l) (hb r)
  | branch e a b ha hb =>
    have hh : (inferTy ctx e = some .bool ∧ checkCommand ctx a = true) ∧ checkCommand ctx b = true := by
      simpa [checkCommand] using h
    exact .branch hh.1.1 (ha hh.1.2) (hb hh.2)
  | loop e body ih =>
    have hh : inferTy ctx e = some .bool ∧ checkCommand ctx body = true := by simpa [checkCommand] using h
    exact .loop hh.1 (ih hh.2)

instance (ctx : Context) (c : Com) : Decidable (WellTypedCom ctx c) :=
  decidable_of_iff (checkCommand ctx c = true) ⟨typed_of_checkCommand c, checkCommand_of_typed⟩

theorem bindDeterministic {ctx : Context} {x : Id} {a b : Ty} (ha : boundTo ctx x a) (hb : boundTo ctx x b) : a = b :=
  Option.some.inj (ha.symm.trans hb)

theorem hasTypeDeterministic (ha : HasType ctx e a) (hb : HasType ctx e b) : a = b :=
  Option.some.inj (ha.symm.trans hb)

/-
#[export] Instance dec_well_typed_com (Gamma : context) (c : com)
  : Dec (well_typed_com Gamma c).
Proof with eauto.
  constructor. unfold ssrbool.decidable.
  induction c; solve_sum.
  - destruct (dec_bound_to Gamma i TNat); destruct dec;
    destruct (dec_has_type e Gamma TNat); destruct dec;
    destruct (dec_bound_to Gamma i TBool); destruct dec;
    destruct (dec_has_type e Gamma TBool); destruct dec; solve_sum;
    try solve_det; try congruence;
    right; intro Contra; inversion Contra; subst; clear Contra;
    try solve_det; try congruence;
    destruct T; eauto.
  - destruct IHc1; destruct IHc2; subst; eauto; solve_sum.
  - destruct IHc1; destruct IHc2; subst; eauto; solve_sum.
    destruct (dec_has_type e Gamma TBool); destruct dec; solve_sum.
  - destruct IHc;
    destruct (dec_has_type e Gamma TBool); destruct dec; solve_sum.
Qed.

(** **** Exercise: 4 stars, standard (arbitrary_well_typed_com)

**** 연습문제: 별 4개, 표준 (arbitrary_well_typed_com)

    Write a generator and a shrinker for well_typed programs given
    some context [Gamma].  Write some appropriate sanity checks and
    make sure they give expected results. *)

주어진 문맥 [Gamma]에서 타입이 올바른 프로그램의 생성기와 축소기를 작성해 보자. 이들이 기대대로
동작하는지 확인할 검사도 작성하고 결과를 확인한다.

(* FILL IN HERE

    [] *)

(** To complete the tour of testing for TImp, here is a (buggy??)
    evaluation function for commands given a state. To ensure
    termination, we've included a "fuel" parameter: if it gets to zero
    we return [OutOfGas], signifying that we're not sure if evaluation
    would have succeeded, failed, or diverged if we'd gone on
    evaluating. *)

TImp 테스트의 마지막 예는 주어진 상태에서 명령문을 평가하는 함수다. 여기에도 오류가 있을까?
종료를 보장하려고 ‘연료’ 매개변수를 넣었다. 연료가 0이 되면 [OutOfGas]를 반환한다. 평가를
계속했다면 성공했을지, 실패했을지, 끝나지 않았을지는 알 수 없다는 뜻이다.

Inductive result :=
| Success : state -> result
| Fail : result
| OutOfGas : result.

Fixpoint ceval (fuel : nat) (st : state) (c : com) : result :=
  match fuel with
  | O => OutOfGas
  | S fuel' =>
    match c with
    | SKIP =>
        Success st
    | x ::= e =>
        match eval st e with
        | Some v => Success (map_set st x v)
        | _ => Fail
        end
    | c1 ;;; c2 =>
        match ceval fuel' st c1 with
        | Success st' =>  ceval fuel' st' c2
        | _ => Fail
        end
    | TEST b THEN c1 ELSE c2 FI =>
      match eval st b with
      | Some (VBool b) =>
        ceval fuel' st (if b then c1 else c2)
      | _ => Fail
      end
    | WHILE b DO c END =>
      match eval st b with
      | Some (VBool b') =>
        if b'
          then ceval fuel' st (c ;;; WHILE b DO c END)
          else Success st
      | _ => Fail
      end
    end
  end.

Definition isFail r :=
  match r with
  | Fail => true
  | _ => false
  end.

-/

inductive Result where
  | success (st : State)
  | fail | outOfGas
  deriving Repr

def ceval : Nat → State → Com → Result
  | 0, _, _ => .outOfGas
  | _+1, st, .skip => .success st
  | _+1, st, .assign x e =>
    match eval st e with
    | some v => .success (mapSet st x v)
    | none => .fail
  | n+1, st, .seq a b =>
    match ceval n st a with
    | .success st' => ceval n st' b
    | _ => .fail
  | n+1, st, .branch e yes no =>
    match eval st e with
    | some (.bool b) => ceval n st (if b then yes else no)
    | _ => .fail
  | n+1, st, .loop e body =>
    match eval st e with
    | some (.bool true) => ceval n st (.seq body (.loop e body))
    | some (.bool false) => .success st
    | _ => .fail

def isFail : Result → Bool
  | .fail => true
  | _ => false

/-
(** _Type soundness_: well-typed commands never fail. *)

타입 건전성: 타입이 올바른 명령문의 평가는 실패하지 않는다.

Conjecture well_typed_state_never_stuck :
  forall Gamma st, well_typed_state Gamma st ->
  forall c, well_typed_com Gamma c ->
  forall fuel, isFail (ceval fuel st c) = false.

(** **** Exercise: 4 stars, standard (well_typed_state_never_stuck)

**** 연습문제: 별 4개, 표준 (well_typed_state_never_stuck)

    Write a checker for the above property, find any bugs, and fix them. *)

위 성질의 검사기를 작성하고 오류가 있다면 찾아 수정해 보자.

(* FILL IN HERE *)

(** **** Exercise: 4 stars, standard (ty_eq_polymorphic)

**** 연습문제: 별 4개, 표준 (ty_eq_polymorphic)

    In the [has_type] relation we allowed equality checks between
    only arithmetic expressions. Introduce an additional typing
    rule that allows for equality checks between booleans.

[has_type]에서는 산술식 사이의 동등성 검사만 허용했다. 불리언 식끼리도 같은지 검사할 수 있도록
타입 규칙을 추가해 보자.

    | Ty_Eq : forall Gamma e1 e2,
        Gamma ||- e1 \IN TBool -> Gamma ||- e2 \IN TBool ->
        Gamma ||- EEq e1 e2 \IN TBool

   Make sure you also update the evaluation relation to
   compare boolean values. Update the generators and shrinkers
   accordingly to find counterexamples to the buggy properties
   above.

불리언 값을 비교할 수 있게 평가 관계도 수정한다. 생성기와 축소기를 이에 맞게 바꾸어 위의 잘못된
성질에 대한 반례를 찾아보자.

   HINT: When updating the shrinker, you will need to
   come up with the type of the equated expressions. The
   [Dec] instance of [has_type] will come in handy.

힌트: 축소기를 수정할 때는 동등성을 비교하는 두 식의 타입을 알아내야 한다. [has_type]의 [Dec]
인스턴스가 유용하다.
*)

(* ################################################################# *)
(** * Automation (Revisited) *)

* 다시 보는 자동화

(** QuickChick is under very active development.  Our vision is that
    it should automate most of the tedious parts of testing, while
    retaining full customizability.

QuickChick은 지금도 활발하게 개발되고 있다. 모든 부분을 필요에 맞게 바꿀 수 있으면서도 반복적인
테스트 작업은 대부분 자동화하는 도구가 목표다.

    We close this case study with a brief demo of some things it can
    do now. *)

이 사례 연구를 마무리하며 현재 가능한 기능 몇 가지를 간단히 살펴보자.

(** Recall the [has_type_value] property and its corresponding generator:

[has_type_value] 성질과 이에 대응하는 생성기를 떠올려 보자.

  Inductive has_type_value : value -> ty -> Prop :=
    | TyVNat  : forall n, has_type_value (VNat  n) TNat
    | TyVBool : forall b, has_type_value (VBool b) TBool.

  Definition gen_typed_value (T : ty) : G value :=
    match T with
    | TNat  => n <- arbitrary;; ret (VNat n)
    | TBool => b <- arbitrary;; ret (VBool b)
    end.

    QuickChick includes a derivation mechanism that can _automatically_
    produce such generators -- i.e., generators for data structures
    satisfying inductively defined properties! *)

QuickChick은 이와 같은 생성기, 즉 귀납적으로 정의한 성질을 만족하는 자료구조의 생성기를 자동으로
유도할 수 있다.

QCDerive ArbitrarySizedSuchThat for (fun v => has_type_value v T).
(** ===>
  GenSizedSuchThathas_type_value is defined. *)

(** Let's take a closer look at what is being generated (after
    doing some renaming and reformatting). *)

실제로 생성된 코드를 자세히 보자. 읽기 쉽게 이름과 형식을 조금 다듬었다.

Print GenSizedSuchThathas_type_value.
(**
     ===>
       GenSizedSuchThathas_type_value = fun T : ty =>
       {| arbitrarySizeST :=
          let fix aux_arb (size0 : nat) (T : ty) {struct size0}
                : G (option value) :=
            match size0 with
            | 0 => backtrack [(1, match T with
                                  | TBool => ret None
                                  | TNat => n <- arbitrary;;
                                            ret (Some (VNat n))
                                  end)
                             ;(1, match T with
                                  | TBool => b <- arbitrary;;
                                             ret (Some (VBool b)))
                                  | TNat => ret None
                                  end)]
            | S _ => backtrack [(1, match T with
                                    | TBool => ret None
                                    | TNat => n <- arbitrary;;
                                              ret (Some (VNat n))
                                    end)
                               ;(1, match T with
                                    | TBool => b <- arbitrary;;
                                               ret (Some (VBool b)))
                                    | TNat => ret None
                                    end)]
            end in
            fun size0 : nat => aux_arb size0 T |}

       : forall T : ty,
           GenSizedSuchThat value
               (fun v => has_type_value v T)
*)

(** This is a rather more verbose version of the [gen_typed_value]
    generator, but the end result is actually exactly the same
    distribution! *)

[gen_typed_value]보다 정의는 길지만 최종적으로 생성하는 값의 분포는 정확히 같다.

(** Moreover, QuickChick can also derive DecOpt instances automatically, as well as proofs of correctness! *)

QuickChick은 DecOpt 인스턴스뿐 아니라 그 정확성 증명도 자동으로 유도할 수 있다.

QCDerive DecOpt for (has_type_value v T).

Print DecOpthas_type_value.

(* For more information as to how that's possible, look at the PLDI
'22 paper [Computing Correctly with Inductive Relations] *)

어떻게 가능한지 더 알고 싶다면 PLDI '22 논문 [Computing Correctly with Inductive Relations]를
참고하자.

(* ================================================================= *)
(** ** (More) Typeclasses for Generation *)

** 생성을 위한 타입클래스 더 살펴보기

(** QuickChick provides typeclasses for automating the generation
    for data satisfying predicates. *)

QuickChick은 술어를 만족하는 데이터의 생성을 자동화하는 타입클래스를 제공한다.

Module GenSTPlayground.

(** A variant that takes a size,... *)

먼저 크기 인자를 받는 버전,

Class GenSizedSuchThat (A : Type) (P : A -> Prop) :=
  { arbitrarySizeST : nat -> G (option A) }.

(** ...an unsized variant,... *)

크기 인자를 받지 않는 버전,

Class GenSuchThat (A : Type) (P : A -> Prop) :=
  { arbitraryST : G (option A) }.

(** ...convenient notation,... *)

간편한 표기법,

(*
Notation "'genST' x" := (@arbitraryST _ x _) (at level 70).
 *)

(** ...and a coercion between the two: *)

그리고 첫 번째 버전에서 두 번째 버전으로 가는 자동 변환이 있다.

#[export] Instance GenSuchThatOfBounded (A : Type) (P : A -> Prop)
         (H : GenSizedSuchThat A P)
  : GenSuchThat A P :=
  { arbitraryST := sized arbitrarySizeST }.

End GenSTPlayground.

(* ================================================================= *)
(** ** Using "SuchThat" Typeclasses *)

** “SuchThat” 타입클래스 사용하기

(** QuickChick can now (ab)use the typeclass resolution mechanism to
    perform a bit of black magic: *)

이제 QuickChick이 타입클래스 해석을 활용해 어떻게 이런 결과를 내는지 보자.

Conjecture conditional_prop_example :
  forall (x y : nat), x = y -> x = y.

(* QuickChick conditional_prop_example.

  ==>
    QuickChecking conditional_prop_example
    +++ Passed 10000 tests (0 discards)
*)

(** Notice the "0 discards": that means that quickchick is using
    generators that produce [x] and [y] such that [x = y]! *)

“0 discards”에 주목하자. quickChick은 [x = y]가 성립하도록 [x]와 [y]를 만드는 생성기를 쓰므로 한
번도 폐기하지 않았다.

(* ################################################################# *)
(** * Acknowledgements *)

* 감사의 글

(** The first version of this material was developed in collaboration
    with Nicolas Koh. *)

이 자료의 첫 버전은 Nicolas Koh와 함께 작성했다.

(* 2026-08-24 10:31 *)
-/

def arbitraryWellTypedCom (size : Nat) (ctx : Context) : G (Option Com) := by sorry

def wellTypedStateNeverStuck (fuel : Nat) (st : State) (cmd : Com) : Bool :=
  !isFail (ceval fuel st cmd)

/-- The typed-value generator returns only values at its requested type. -/
-- 타입을 지정해 값을 만드는 생성기는 요청받은 타입의 값만 반환한다.
theorem genTypedValue_sound (t : Ty) (n : Nat) (seed : StdGen) :
    valueTy ((genTypedValue t).run n seed) = t := by cases t <;> rfl

/- Exercise: update the equality rule, evaluator, generators and shrinkers so

연습문제: 동등성 규칙, 평가기, 생성기, 축소기를 수정해
that equal-typed boolean operands can also be compared. -/
-- 두 피연산자가 모두 불리언일 때도 서로 비교할 수 있게 해 보자.
namespace PolymorphicEqualityExercise
def inferTy (ctx : Context) (e : Exp) : Option Ty := by sorry
def eval (st : State) (e : Exp) : Option Value := by sorry
def genExp (n : Nat) (ctx : Context) (t : Ty) : G (Option Exp) := by sorry
def shrink (t : Ty) (e : Exp) : List Exp := by sorry
end PolymorphicEqualityExercise

def checkStateNeverStuck (fuel : Nat) (ctx : Context) : Checker := by sorry

theorem conditionalPropExample (x y : Nat) (h : x = y) : x = y := h

/-- Generate both sides from the same draw so that the equality precondition
holds for every generated case. -/
-- 같은 난수 추출 결과로 양쪽 값을 만들어, 생성하는 모든 사례에서 두 값이 같다는 사전조건을
-- 만족시킨다.
def checkConditionalProp : Checker :=
  forAll ((fun n : Nat => (n,n)) <$> Gen.arbitrary) fun p => decide (p.1 = p.2)

end SoftwareFoundation.QC.TImp
