import Std

namespace SLF.Hprop

-- (** * Hprop: Heap Predicates *)
-- * Hprop: 힙 술어
-- 
-- Set Implicit Arguments.
-- From SLF Require Export LibSepReference.
-- Import ProgramSyntax.
-- 
-- (* ################################################################# *)
-- (** * First Pass *)
-- * 기본 내용
-- 
-- (** The first two chapters have illustrated how to specify and verify programs
--     using Separation Logic. The purpose of the coming chapters is to explain how
--     to formally assign meaning to the tokens used in the statement of
--     specifications (e.g., the star operator), formally define the notion of
--     Separation Triples, and prove the reasoning rules of Separation Logic. These
--     rules are exploited by the "x-tactics" used in the first two chapters. *)
-- 첫 두 장에서는 분리 논리를 이용해 프로그램을 명세하고 검증하는 과정을 살펴보았다. 이제부터는
-- 명세에 쓰는 기호(예를 들어 분리곱 연산자)에 형식적인 의미를 부여하고, 분리 논리의 트리플을
-- 정의한 뒤 추론 규칙을 증명한다. 이 규칙들이 바로 앞에서 사용한 ‘x 전술’의 근거다.
-- 
-- (** This chapter presents the formal definitions of the key heap predicate
--     operators from Separation Logic:
-- 이 장에서는 분리 논리의 주요 힙 술어 연산자를 형식적으로 정의한다.
-- 
--     - [\[]] denotes the empty heap predicate,
-- - [\[]]는 빈 힙을 나타내는 술어다.
--     - [\[P]] denotes a pure fact,
-- - [\[P]]는 순수 명제를 나타낸다.
--     - [p ~~> v] denotes a predicate that characterizes a singleton heap,
-- - [p ~~> v]는 셀이 하나인 힙을 나타내는 술어다.
--     - [H1 \* H2] denotes the separating conjunction,
-- - [H1 \* H2]는 분리곱을 나타낸다.
--     - [Q1 \*+ H2] denotes the separating conjunction between a
--                   postcondition and a heap predicate,
-- - [Q1 \*+ H2]는 사후조건과 힙 술어의 분리곱을 나타낸다.
--     - [\exists x, H] denotes an existential quantifier. *)
-- - [\exists x, H]는 존재 양화사를 나타낸다.
-- 
-- (** To begin with, we define the types [heap], used to represent a memory state,
--     or a piece of a memory state.
-- 먼저 메모리 상태 전체나 그 일부를 표현할 [heap] 타입을 정의한다.
-- 
--     In Separation Logic, specifications are expressed using "heap predicates",
--     predicates over heaps, of type [heap->Prop]. We define [hprop] to be a
--     shorthand for that type.
-- 분리 논리의 명세는 힙에 대한 술어인 ‘힙 술어’로 작성한다. 그 타입은 [heap->Prop]이며, 이를
-- 줄여서 [hprop]이라 하자.
-- 
--     By convention, throughout the course:
-- 이 강의 전체에서 다음 표기를 사용한다.
-- 
--     - [H] denotes a heap predicate of type [hprop]; it describes a
--       piece of state,
-- - [H]는 타입이 [hprop]인 힙 술어로, 상태의 일부를 기술한다.
--     - [Q] denotes a postcondition, of type [val->hprop]; it describes
--       both a result value and a piece of state. *)
-- - [Q]는 타입이 [val->hprop]인 사후조건으로, 결과값과 상태의 일부를 함께 기술한다.
-- 
-- (* ================================================================= *)
-- (** ** Description of Memory States *)
-- ** 메모리 상태의 표현
-- 
-- (** To reason about imperative programs, Separation Logic relies on heap
--     predicates for describing memory states. As the name suggests, a "heap
--     predicate" is a predicate over heaps, i.e., over memory states. Heap
--     predicates such as [p ~~> n], or [H1 \* H2] admit the type [heap -> Prop],
--     where the type [heap] corresponds to a finite map used to describe the
--     contents of a piece of the memory. In what follows, we give the formal
--     definition of [heap] and of the type of heap predicates. *)
-- 분리 논리는 명령형 프로그램을 추론하기 위해 메모리 상태를 힙 술어로 나타낸다. 이름에서 알 수
-- 있듯 ‘힙 술어’는 힙, 곧 메모리 상태에 대한 술어다. [p ~~> n]이나 [H1 \* H2] 같은 힙 술어의
-- 타입은 [heap -> Prop]이다. 여기서 [heap]은 메모리 일부분의 내용을 나타내는 유한 맵 타입이다.
-- 이제 [heap]과 힙 술어의 타입을 형식적으로 정의해 보자.
-- 
-- (** In the previous chapters, we have assumed a type [val] to range over program
--     values and a type [loc] to denote memory locations. Concrete definitions
--     will be provided later on, in chapter [Rules]. At this point, we are
--     interested in the definition of the type [heap], used to describe the
--     contents of the memory during the execution of a program. *)
-- 앞 장에서는 프로그램 값의 타입 [val]과 메모리 주소의 타입 [loc]이 있다고 가정했다. 구체적인
-- 정의는 뒤의 [Rules] 장에서 살펴본다. 여기서는 프로그램 실행 중 메모리의 내용을 기술하는 [heap]
-- 타입을 정의하는 데 집중한다.
-- 
-- (** A [heap] is a finite map from locations to values. The file [LibSepFmap.v]
--     provides a self-contained formalization of finite maps. An object of type
--     [fmap A B] represents a finite map binding keys of type [A] to values of
--     type [B]. We define the type [heap] as a map from locations, of type [loc],
--     to program values, of type [val]. Internally, [fmap A B] is implemented as a
--     function of type [A -> option B], like in [Maps.v] from the LF volume. *)
-- [heap]은 주소를 값에 대응시키는 유한 맵이다. [LibSepFmap.v]에는 유한 맵 자체의 형식화가 모두
-- 들어 있다. [fmap A B] 타입의 객체는 타입 [A]의 키를 타입 [B]의 값에 연결한다. 따라서 [heap]은
-- 타입 [loc]의 주소를 타입 [val]의 프로그램 값에 대응시키는 맵으로 정의한다. [fmap A B]는
-- 내부적으로 LF 권의 [Maps.v]에서처럼 [A -> option B] 타입의 함수를 사용해 구현한다.
-- 
-- Definition heap : Type := fmap loc val.

structure Heap (α : Type) where
  lookup : Nat → Option α
  bounded : ∃ n, ∀ i, n ≤ i → lookup i = none

namespace Heap

def empty : Heap α := ⟨fun _ => none, ⟨0, by simp⟩⟩

def write (h : Heap α) (p : Nat) (v : Option α) : Heap α where
  lookup i := if i = p then v else h.lookup i
  bounded := by
    obtain ⟨n, hn⟩ := h.bounded
    refine ⟨max n (p + 1), ?_⟩
    intro i hi
    have hne : i ≠ p := by omega
    simp [hne, hn i (by omega : n ≤ i)]

def single (p : Nat) (v : α) : Heap α := empty.write p (some v)

def disjoint (a b : Heap α) : Prop := ∀ i, a.lookup i = none ∨ b.lookup i = none

def union (a b : Heap α) : Heap α where
  lookup i := (a.lookup i).orElse (fun _ => b.lookup i)
  bounded := by
    obtain ⟨m, hm⟩ := a.bounded
    obtain ⟨n, hn⟩ := b.bounded
    refine ⟨max m n, ?_⟩
    intro i hi
    simp [hm i (by omega : m ≤ i), hn i (by omega : n ≤ i)]

theorem ext_lookup {a b : Heap α} (eq : ∀ i, a.lookup i = b.lookup i) : a = b := by
  cases a with
  | mk fa ha =>
    cases b with
    | mk fb hb =>
      have e : fa = fb := funext eq
      cases e
      rfl

end Heap

-- 
-- (** The file [LibSepReference] introduces the module name [Fmap] as a shorthand
--     for [LibSepFmap]. The key operations associated with finite maps are:
-- [LibSepReference]에서는 [LibSepFmap] 모듈을 줄여서 [Fmap]이라고 부른다. 유한 맵의 주요 연산은
-- 다음과 같다.
-- 
--     - [Fmap.empty] denotes the empty state,
-- - [Fmap.empty]는 빈 상태다.
--     - [Fmap.single p v] denotes a singleton state, that is, a unique cell
--       at location [p] with contents [v],
-- - [Fmap.single p v]는 주소 [p]에 값 [v]가 든 셀 하나로만 이루어진 상태다.
--     - [Fmap.union h1 h2] denotes the union of the two states [h1] and [h2].
-- - [Fmap.union h1 h2]는 두 상태 [h1]과 [h2]의 합집합이다.
--     - [Fmap.disjoint h1 h2] asserts that [h1] and [h2] have disjoint domains.
-- - [Fmap.disjoint h1 h2]는 [h1]과 [h2]의 정의역이 서로소라는 뜻이다.
-- 
--     Note that the union operation is commutative only when its arguments have
--     disjoint domains. Throughout the course, we only consider disjoint unions,
--     for which commutativity holds.
-- 합집합의 두 인자를 바꾸어도 결과가 같다는 보장은 두 정의역이 서로소일 때만 있다. 이 강의에서는
-- 서로소인 맵의 합집합만 다루므로 교환법칙이 성립한다.
-- 
--     Hereafter, to improve readability of statements in proofs, we introduce the
--     notation [h1 \u h2] for heap union. *)
-- 앞으로는 증명에 나오는 식을 읽기 쉽도록 힙의 합집합을 [h1 \u h2]로 적는다.
-- 
-- Notation "h1 \u h2" := (Fmap.union h1 h2) (at level 37, right associativity).
-- 
-- (* ================================================================= *)
-- (** ** Heap Predicates *)
-- ** 힙 술어
-- 
-- (** In Separation Logic, the state is described using "heap predicates", of type
--     [hprop]. *)
-- 분리 논리에서는 [hprop] 타입의 ‘힙 술어’로 상태를 기술한다.
-- 
-- Definition hprop := heap -> Prop.

abbrev HProp (α : Type) := Heap α → Prop

-- 
-- (** [H] ranges over heap predicates. *)
-- [H]는 임의의 힙 술어를 가리킨다.
-- 
-- Implicit Type H : hprop.
-- 
-- (** An essential aspect of Separation Logic is that all heap predicates defined
--     and used in practice are built using a few basic combinators. In other
--     words, except for the definition of the combinators themselves, we will
--     never define a custom heap predicate directly as a function of the state. *)
-- 분리 논리의 중요한 특징은 실제로 정의하고 사용하는 모든 힙 술어를 소수의 기본 결합자로
-- 구성한다는 점이다. 결합자 자체를 정의할 때를 제외하고는 상태에 대한 함수를 직접 작성해 새로운 힙
-- 술어를 정의할 일이 없다.
-- 
-- (** We next describe the most important combinators, which were used pervasively
--     throughout the first two chapters. *)
-- 앞의 두 장에서 줄곧 사용한 주요 결합자를 하나씩 살펴보자.
-- 
-- (** The [hempty] predicate, usually written [\[]], characterizes an empty heap.
-- 보통 [\[]]로 적는 [hempty]는 힙이 비어 있을 때 성립한다.
--     *)
-- 
-- Definition hempty : hprop :=
--   fun (h:heap) => (h = Fmap.empty).

def hempty : HProp α := fun h => h = Heap.empty

-- 
-- Notation "\[]" := (hempty) (at level 0).
-- 
-- (** The pure fact predicate, written [\[P]], characterizes an empty state and
--     moreover asserts that the proposition [P] is true. *)
-- [\[P]]로 적는 순수 명제 술어는 상태가 비어 있고 명제 [P]가 참임을 뜻한다.
-- 
-- Definition hpure (P:Prop) : hprop :=
--   fun (h:heap) => (h = Fmap.empty) /\ P.

def hpure (p : Prop) : HProp α := fun h => h = Heap.empty ∧ p

-- 
-- Notation "\[ P ]" := (hpure P) (at level 0, format "\[ P ]").
-- 
-- (** The singleton heap predicate, written [p ~~> v], characterizes a state with
--     a single allocated cell, at location [p], storing the value [v]. *)
-- [p ~~> v]로 적는 단일 셀 술어는 주소 [p]에 할당된 셀 하나만 있고 그 셀이 값 [v]를 저장하는
-- 상태를 뜻한다.
-- 
-- Definition hsingle (p:loc) (v:val) : hprop :=
--   fun (h:heap) => (h = Fmap.single p v).

def hsingle (p : Nat) (v : α) : HProp α := fun h => h = Heap.single p v

-- 
-- Notation "p '~~>' v" := (hsingle p v) (at level 32).
-- 
-- (** The "separating conjunction", written [H1 \* H2], characterizes a state that
--     can be decomposed in two disjoint parts, one that satisfies [H1] and another
--     that satisfies [H2]. *)
-- ‘분리곱’ [H1 \* H2]는 상태를 서로 겹치지 않는 두 부분으로 나눌 수 있고, 한쪽은 [H1]을, 다른 쪽은
-- [H2]를 만족한다는 뜻이다.
-- 
-- Definition hstar (H1 H2 : hprop) : hprop :=
--   fun (h:heap) => exists h1 h2, H1 h1
--                              /\ H2 h2
--                              /\ Fmap.disjoint h1 h2
--                              /\ h = h1 \u h2.

def hstar (P Q : HProp α) : HProp α := fun h =>
  ∃ a b, P a ∧ Q b ∧ a.disjoint b ∧ h = a.union b

-- 
-- Notation "H1 '\*' H2" := (hstar H1 H2) (at level 41, right associativity).
-- 
-- (** The existential quantifier for heap predicates, written [\exists x, H]
--     characterizes a heap that satisfies [H] for some [x]. The variable [x] has
--     type [A], for some arbitrary [A]. *)
-- 힙 술어의 존재 양화사 [\exists x, H]는 어떤 [x]에서 [H]를 만족하는 힙을 나타낸다. 변수 [x]는
-- 임의의 타입 [A]에 속할 수 있다.
-- 
-- (** The notation [\exists x, H] stands for [hexists (fun x => H)]. The
--     generalized notation [\exists x1 ... xn, H] is also available.
-- [\exists x, H]는 [hexists (fun x => H)]를 뜻한다. 여러 변수를 묶는 표기 [\exists x1 ... xn, H]도
-- 사용할 수 있다.
-- 
--     The definition of [hexists] is a bit technical, and it is not essential to
--     master it at this point. Additional explanations are provided near the end
--     of this chapter. *)
-- [hexists]의 정의에는 기술적인 세부 사항이 있지만 지금 당장 모두 이해할 필요는 없다. 이 장의
-- 끝부분에서 더 자세히 설명한다.
-- 
-- Definition hexists (A:Type) (J:A->hprop) : hprop :=
--   fun (h:heap) => exists x, J x h.

def hexists (J : β → HProp α) : HProp α := fun h => ∃ x, J x h

-- 
-- Notation "'\exists' x1 .. xn , H" :=
--   (hexists (fun x1 => .. (hexists (fun xn => H)) ..))
--   (at level 39, x1 binder, H at level 50, right associativity,
--    format "'[' '\exists' '/ '  x1  ..  xn , '/ '  H ']'").
-- 
-- (** Universal quantification in [hprop] is also possible, but it is only useful
--     for more advanced features of Separation Logic. We postpone its introduction
--     to chapter [Wand]. *)
-- [hprop]에서 전칭 양화도 가능하다. 다만 분리 논리의 더 고급 기능을 다룰 때 유용하므로 [Wand]
-- 장에서 소개한다.
-- 
-- (** All the definitions above will eventually be made [Opaque], after the
--     appropriate introduction and elimination lemmas have been established,
--     making it no longer possible to execute, say, [unfold hstar]. Opacity is
--     essential to ensure that proofs do not depend on the details of the
--     definitions. *)
-- 위 정의들에 적절한 도입·제거 보조 정리를 마련한 뒤에는 모두 [Opaque]로 지정한다. 그러면 예를
-- 들어 [unfold hstar]를 실행할 수 없게 된다. 이렇게 정의를 불투명하게 해야 증명이 정의의 세부
-- 사항에 의존하지 않는다.
-- 
-- (* ================================================================= *)
-- (** ** Extensionality for Heap Predicates *)
-- ** 힙 술어의 외연성
-- 
-- (** To work in Separation Logic, it is extremely convenient to be able to state
--     equalities between heap predicates. For example, we wish to establish the
--     associativity property for the star operator in the form of an equality: *)
-- 분리 논리에서는 힙 술어 사이의 관계를 등식으로 나타낼 수 있으면 매우 편리하다. 예를 들어
-- 분리곱의 결합법칙을 다음과 같은 등식으로 증명하고 싶다.
-- 
-- Parameter hstar_assoc_statement : forall H1 H2 H3,
--   ((H1 \* H2) \* H3) = (H1 \* (H2 \* H3)).
-- 
-- (** How can we prove a goal of the form [H1 = H2] when [H1] and [H2] have type
--     [hprop], that is, [heap->Prop]? Intuitively, [H] and [H'] are equal if and
--     only if they characterize exactly the same set of heaps, that is, if
--     [forall (h:heap), H1 h <-> H2 h].
-- [H1]과 [H2]의 타입이 [hprop], 즉 [heap->Prop]일 때 [H1 = H2]라는 목표를 어떻게 증명할 수 있을까?
-- 직관적으로 [H]와 [H']가 같다는 것은 정확히 같은 힙의 집합을 나타낸다는 뜻이다. 즉,
-- [forall (h:heap), H1 h <-> H2 h]와 동치여야 한다.
-- 
--     This reasoning principle, a specific form of extensionality property, is not
--     available by default in Rocq. But we can safely assume it if we extend the
--     logic of Rocq with a standard axiom called "predicate extensionality". *)
-- 이 추론 원리는 외연성의 한 형태이며 Rocq가 기본으로 제공하지는 않는다. 다만 ‘술어 외연성’이라는
-- 표준 공리로 Rocq의 논리를 확장해 안전하게 가정할 수 있다.
-- 
-- Axiom predicate_extensionality : forall (A:Type) (P Q:A->Prop),
--   (forall x, P x <-> Q x) ->
--   P = Q.

theorem predicate_extensionality {A : Sort u} {P Q : A → Prop}
    (e : ∀ x, P x ↔ Q x) : P = Q := funext fun x => propext (e x)

-- 
-- (** By specializing [P] and [Q] above to the type [hprop], we obtain exactly the
--     desired extensionality principle. *)
-- 위에서 [P]와 [Q]의 타입을 [hprop]으로 한정하면 우리가 원하는 외연성 원리가 그대로 나온다.
-- 
-- Lemma hprop_eq : forall (H1 H2:hprop),
--   (forall (h:heap), H1 h <-> H2 h) ->
--   H1 = H2.
-- Proof using. apply predicate_extensionality. Qed.

theorem hprop_eq {P Q : HProp α} (e : ∀ h, P h ↔ Q h) : P = Q := funext fun h => propext (e h)

-- 
-- (** More information about extensionality axioms may be found near the end of
--     this chapter. *)
-- 외연성 공리에 대해서는 이 장 끝부분에서 더 자세히 다룬다.
-- 
-- (* ================================================================= *)
-- (** ** Fundamental Properties of Operators *)
-- ** 연산자의 기본 성질
-- 
-- (** By exploiting extensionality, the following properties of Separation Logic
--     operators can be established (they are proved further on in the chapter). *)
-- 외연성을 이용하면 분리 논리 연산자의 다음 성질들을 보일 수 있다. 증명은 이 장의 뒷부분에 나온다.
-- 
-- (** (1) The star operator is associative. *)
-- (1) 분리곱은 결합법칙을 만족한다.
-- 
-- Parameter hstar_assoc : forall H1 H2 H3,
--   (H1 \* H2) \* H3 = H1 \* (H2 \* H3).
-- 
-- (** (2) The star operator is commutative. *)
-- (2) 분리곱은 교환법칙을 만족한다.
-- 
-- Parameter hstar_comm : forall H1 H2,
--    H1 \* H2 = H2 \* H1.
-- 
-- (** (3) The empty heap predicate is a neutral element for the star.
-- (3) 빈 힙 술어는 분리곱의 항등원이다.
-- 
--     Because star is commutative, it is equivalent to state that [hempty] is a
--     left or a right neutral element for [hstar]. We choose, arbitrarily, to
--     state the left-neutrality property. *)
-- 분리곱에는 교환법칙이 있으므로 [hempty]가 [hstar]의 왼쪽 항등원이라는 말과 오른쪽 항등원이라는
-- 말은 동치다. 여기서는 편의상 왼쪽 항등원 성질을 기술한다.
-- 
-- Parameter hstar_hempty_l : forall H,
--   \[] \* H = H.
-- 
-- (** (4) Existentials can be "extruded" out of stars, that is:
--     [(\exists x, J x) \* H] is equivalent to [\exists x, (J x \* H)]. *)
-- (4) 존재 양화사를 분리곱 밖으로 꺼낼 수 있다. 즉, [(\exists x, J x) \* H]와
-- [\exists x, (J x \* H)]는 동치다.
-- 
-- Parameter hstar_hexists : forall A (J:A->hprop) H,
--   (\exists x, J x) \* H = \exists x, (J x \* H).
-- 
-- (** (5) Pure facts can be extruded out of stars. *)
-- (5) 순수 명제도 분리곱 밖으로 꺼낼 수 있다.
-- 
-- Parameter hstar_hpure_l : forall P H h,
--   (\[P] \* H) h = (P /\ H h).
-- 
-- (* ================================================================= *)
-- (** ** Postconditions: Type, Syntax, and Extensionality *)
-- ** 사후조건의 타입, 문법, 외연성
-- 
-- (** A specification takes the form [triple t H Q], where [t] is a term, [H] is a
--     precondition of type [hprop], and [Q] is a postcondition.
-- 명세는 [triple t H Q] 형태다. [t]는 항이고 [H]는 [hprop] 타입의 사전조건이며 [Q]는 사후조건이다.
-- 
--     For example, a read at location [p], written [!p] in OCaml, is specified as:
--     [triple <{ !p }> (p ~~> v) (fun r => (p ~~> v) \* \[r = v])].
-- 예를 들어 주소 [p]에서 값을 읽는 연산을 OCaml에서는 [!p]로 적는다. 명세는
-- [triple <{ !p }> (p ~~> v) (fun r => (p ~~> v) \* \[r = v])]이다.
-- 
--     In general, a postcondition has type [val -> hprop], which is equivalent to
--     [val -> heap -> Prop]. The postcondition thereby capture the properties of
--     both the output value and the output state. *)
-- 일반적으로 사후조건의 타입은 [val -> hprop]이며, 이는 [val -> heap -> Prop]과 같다. 따라서
-- 사후조건은 결과값과 실행 후 상태의 성질을 함께 기술한다.
-- 
-- Implicit Type Q : val -> hprop.
-- 
-- (** One common operation is augmenting a postcondition with a description of
--     another piece of state. This operation is written as [Q \*+ H], which is
--     just a convenient notation for [fun x => (Q x \* H)]. We will use this
--     operator in particular in the statement of the frame rule in the next
--     chapter. *)
-- 사후조건에 다른 메모리 부분의 설명을 덧붙이는 일은 흔하다. 이 연산은 [Q \*+ H]로 적으며, 이는
-- [fun x => (Q x \* H)]의 약기다. 다음 장에서는 특히 프레임 규칙을 기술할 때 이 연산자를 쓴다.
-- 
-- Notation "Q \*+ H" := (fun x => hstar (Q x) H) (at level 40).
-- 
-- (** Intuitively, in order to prove that two postconditions [Q1] and [Q2] are
--     equal, it suffices to show that the heap predicates [Q1 v] and [Q2 v] are
--     equal for any value [v].
-- 직관적으로 두 사후조건 [Q1]과 [Q2]가 같음을 보이려면 모든 값 [v]에 대해 힙 술어 [Q1 v]와 [Q2 v]가
-- 같음을 보이면 충분하다.
-- 
--     Again, the extensionality property that we need is not built into Rocq. We
--     need another axiom called "functional extensionality". *)
-- 여기서 필요한 외연성도 Rocq에 내장되어 있지 않다. 이번에는 ‘함수 외연성’이라는 공리가 더
-- 필요하다.
-- 
-- Axiom functional_extensionality : forall A B (f g:A->B),
--   (forall x, f x = g x) ->
--   f = g.

theorem functional_extensionality {A : Sort u} {B : Sort v} {f g : A → B}
    (e : ∀ x, f x = g x) : f = g := funext e

-- 
-- (** The desired equality property for postconditions follows directly from this
--     axiom. *)
-- 이 공리를 적용하면 사후조건에 대해 원하는 등식이 바로 나온다.
-- 
-- Lemma qprop_eq : forall (Q1 Q2:val->hprop),
--   (forall (v:val), Q1 v = Q2 v) ->
--   Q1 = Q2.
-- Proof using. apply functional_extensionality. Qed.

theorem qprop_eq {P Q : β → HProp α} (e : ∀ v h, P v h ↔ Q v h) : P = Q := funext fun v => hprop_eq (e v)

-- 
-- (* ================================================================= *)
-- (** ** Introduction and Inversion Lemmas for Basic Operators *)
-- ** 기본 연산자의 도입 및 역전 보조 정리
-- 
-- (** This section presents a collection of lemmas capturing the properties of the
--     definitions of heap predicates. They include "introduction lemmas" for
--     proving goals of the form [H h], and "inversion lemmas" for extracting
--     information from hypotheses of the form [H h]. These lemmas will be
--     exploited pervasively in the next chapters for establishing reasoning rules.
-- 이 절에서는 힙 술어의 정의가 지니는 성질을 보조 정리로 나타낸다. 여기에는 [H h] 형태의 목표를
-- 증명하는 ‘도입 보조 정리’와 [H h] 형태의 가설에서 정보를 꺼내는 ‘역전 보조 정리’가 있다. 다음
-- 장들에서 추론 규칙을 증명할 때 자주 사용한다.
--     *)
-- 
-- Implicit Types P : Prop.
-- Implicit Types v : val.
-- 
-- (** The introduction lemmas show how to prove goals of the form [H h], for
--     various forms of the heap predicate [H]. *)
-- 도입 보조 정리는 힙 술어 [H]의 형태에 따라 [H h]를 어떻게 증명할 수 있는지 보여 준다.
-- 
-- Lemma hempty_intro :
--   \[] Fmap.empty.
-- Proof using.
-- (** The tactic [hnf], for "head normal form", unfolds the head constants. *)
-- ‘머리 정규형(head normal form)’의 약자인 [hnf] 전술은 식의 머리에 있는 상수 정의를 펼친다.
--   hnf. auto.
-- Qed.

theorem hempty_intro : @hempty α Heap.empty := rfl

-- 
-- Lemma hpure_intro : forall P,
--   P ->
--   \[P] Fmap.empty.
-- Proof using. introv M. hnf. auto. Qed.

theorem hpure_intro {p : Prop} (hp : p) : @hpure α p Heap.empty := ⟨rfl, hp⟩

-- 
-- Lemma hsingle_intro : forall p v,
--   (p ~~> v) (Fmap.single p v).
-- Proof using. intros. hnf. auto. Qed.

theorem hsingle_intro (p : Nat) (v : α) : hsingle p v (Heap.single p v) := rfl

-- 
-- Lemma hstar_intro : forall H1 H2 h1 h2,
--   H1 h1 ->
--   H2 h2 ->
--   Fmap.disjoint h1 h2 ->
--   (H1 \* H2) (h1 \u h2).
-- Proof using. intros. exists* h1 h2. Qed.

theorem hstar_intro {P Q : HProp α} {a b : Heap α} (pa : P a) (qb : Q b) (hd : a.disjoint b) :
    hstar P Q (a.union b) := ⟨a, b, pa, qb, hd, rfl⟩

-- 
-- Lemma hexists_intro : forall A (x:A) (J:A->hprop) h,
--   J x h ->
--   (\exists x, J x) h.
-- Proof using. introv M. hnf. eauto. Qed.

theorem hexists_intro {J : β → HProp α} {x : β} {h : Heap α} (hj : J x h) : hexists J h := ⟨x, hj⟩

-- 
-- (** The inversion lemmas show how to extract information from hypotheses of the
--     form [H h], for various forms of the heap predicate [H].*)
-- 역전 보조 정리는 힙 술어 [H]의 형태에 따라 가설 [H h]에서 정보를 어떻게 꺼낼 수 있는지 보여
-- 준다.
-- 
-- Lemma hempty_inv : forall h,
--   \[] h ->
--   h = Fmap.empty.
-- Proof using. introv M. hnf in M. auto. Qed.

theorem hempty_inv {h : Heap α} (e : hempty h) : h = Heap.empty := e

-- 
-- Lemma hpure_inv : forall P h,
--   \[P] h ->
--   P /\ h = Fmap.empty.
-- Proof using. introv M. hnf in M. autos*. Qed.

theorem hpure_inv {h : Heap α} {P : Prop} (e : hpure P h) : h = Heap.empty ∧ P := e

-- 
-- Lemma hsingle_inv: forall p v h,
--   (p ~~> v) h ->
--   h = Fmap.single p v.
-- Proof using. introv M. hnf in M. auto. Qed.

theorem hsingle_inv {h : Heap α} {p : Nat} {v : α} (e : hsingle p v h) : h = Heap.single p v := e

-- 
-- Lemma hstar_inv : forall H1 H2 h,
--   (H1 \* H2) h ->
--   exists h1 h2, H1 h1 /\ H2 h2 /\ Fmap.disjoint h1 h2 /\ h = h1 \u h2.
-- Proof using. introv M. hnf in M. eauto. Qed.

theorem hstar_inv {h : Heap α} {P Q : HProp α} (e : hstar P Q h) :
    ∃ a b, P a ∧ Q b ∧ a.disjoint b ∧ h = a.union b := e

-- 
-- Lemma hexists_inv : forall A (J:A->hprop) h,
--   (\exists x, J x) h ->
--   exists x, J x h.
-- Proof using. introv M. hnf in M. eauto. Qed.

theorem hexists_inv {h : Heap α} {J : β → HProp α} (e : hexists J h) : ∃ x, J x h := e

-- 
-- (* ================================================================= *)
-- (** ** Proofs of Fundamental Properties *)
-- ** 기본 성질의 증명
-- 
-- (** The fundamental properties of Separation Logic operators were stated earlier
--     in this chapter. This section presents their proofs. To avoid name
--     conflicts, we wrap the new statements in a module. *)
-- 앞에서 기술한 분리 논리 연산자의 기본 성질을 이제 증명해 보자. 이름이 충돌하지 않도록 새
-- 정리들은 모듈 안에 둔다.
-- 
-- Module HpropProofs.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Extraction of Existential Quantifiers *)
-- *** 존재 양화사 꺼내기
-- 
-- (** Let us prove that [(\exists x, J x) \* H] is equivalent to
--     [\exists x, (J x \* H)].
-- [(\exists x, J x) \* H]와 [\exists x, (J x \* H)]가 동치임을 증명해 보자.
-- 
--     Note that, somewhat confusingly, Rocq displays none of the parentheses. You
--     may want to use [Set Printing Parentheses] to more easily follow through the
--     proof. *)
-- Rocq는 다소 헷갈리게도 여기 나오는 괄호를 모두 생략해 표시한다. [Set Printing Parentheses]를
-- 켜면 증명을 따라가기가 더 쉬울 수 있다.
-- 
-- Lemma hstar_hexists : forall A (J:A->hprop) H,
--   (\exists x, J x) \* H = \exists x, (J x \* H).
-- Proof using.
-- (** First, we exploit extensionality, using [hprop_eq] or [himpl_antisym]. *)
-- 먼저 [hprop_eq]나 [himpl_antisym]을 사용해 외연성을 적용한다.
--   intros. apply hprop_eq. split.
-- (** Then we reveal the definitions of [==>], [hexists] and [hstar]. *)
-- 그다음 [==>], [hexists], [hstar]의 정의를 펼친다.
--   { intros (h1&h2&M1&M2&D&U). destruct M1 as (x&M1). exists* x h1 h2. }
--   { intros (x&M). destruct M as (h1&h2&M1&M2&D&U). exists h1 h2.
--     splits~. exists* x. }
-- Qed.

theorem hstar_hexists (J : β → HProp α) (H : HProp α) :
    hstar (hexists J) H = hexists (fun x => hstar (J x) H) := by
  apply hprop_eq
  intro h
  constructor
  · rintro ⟨a, b, ⟨x, j⟩, hb, d, e⟩
    exact ⟨x, a, b, j, hb, d, e⟩
  · rintro ⟨x, a, b, j, hb, d, e⟩
    exact ⟨a, b, ⟨x, j⟩, hb, d, e⟩

-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Neutral of Separating Conjunction *)
-- *** 분리곱의 항등원
-- 
-- (** **** Exercise: 3 stars, standard, especially useful (hstar_hempty_l)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (hstar_hempty_l)
-- 
--     Prove that the empty heap predicate is a neutral element for the star. You
--     will need to exploit the fact that the union with an empty map is the
--     identity, as captured by lemma [Fmap.union_empty_l].
-- 빈 힙 술어가 분리곱의 항등원임을 증명하라. 빈 맵과 합집합을 취하면 원래 맵이 그대로 남는다는
-- 성질, 즉 [Fmap.union_empty_l]이 필요하다.
-- 
--   Check Fmap.union_empty_l : forall h,
--     Fmap.empty \u h = h.
-- *)
-- 
-- Lemma hstar_hempty_l : forall H,
--   \[] \* H = H.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem hstar_hempty_l (P : HProp α) : hstar hempty P = P := by
  apply hprop_eq
  intro h
  constructor
  · rintro ⟨a, b, ha, hb, _, he⟩
    change a = Heap.empty at ha
    subst a
    have hu : Heap.empty.union b = b := Heap.ext_lookup (fun _ => rfl)
    rwa [he, hu]
  · intro hp
    exact ⟨Heap.empty, h, rfl, hp, fun _ => Or.inl rfl, (Heap.ext_lookup (fun _ => rfl))⟩

-- 
-- (** [] *)
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Commutativity of Separating Conjunction *)
-- *** 분리곱의 교환법칙
-- 
-- (** We next aim to prove the commutativity of the star operator, i.e., that
--     [H1 \* H2] is equivalent to [H2 \* H1]. By symmetry, it suffices to prove
--     the entailment in one direction, e.g., [H1 \* H2 ==> H2 \* H1]. The
--     symmetry argument for any binary operator on heap predicates is captured by
--     the lemma [hprop_op_comm] shown below. *)
-- 이제 분리곱의 교환법칙, 즉 [H1 \* H2]와 [H2 \* H1]가 동치임을 증명하자. 대칭성에 의해 한 방향의
-- 함의, 예를 들어 [H1 \* H2 ==> H2 \* H1]만 보이면 된다. 힙 술어의 임의의 이항 연산자에 적용할 수
-- 있는 이 대칭성 논증을 아래의 보조 정리 [hprop_op_comm]으로 기술한다.
-- 
-- Lemma hprop_op_comm : forall (op:hprop->hprop->hprop),
--   (forall H1 H2 h, op H1 H2 h -> op H2 H1 h) ->
--   (forall H1 H2, op H1 H2 = op H2 H1).
-- Proof using. introv M. intros. apply hprop_eq. split; apply M. Qed.

theorem hprop_op_comm (op : HProp α → HProp α → HProp α)
    (swap : ∀ P Q h, op P Q h → op Q P h) (P Q) : op P Q = op Q P :=
  hprop_eq fun h => ⟨swap P Q h, swap Q P h⟩

-- 
-- (** To prove commutativity of star, we need to exploit the fact that the union
--     of two finite maps with disjoint domains commutes. This fact is captured by
--     a lemma coming from the finite map library.
-- 분리곱의 교환법칙을 증명하려면 정의역이 서로소인 두 유한 맵을 합칠 때 순서를 바꿔도 된다는
-- 사실이 필요하다. 유한 맵 라이브러리에 이 성질을 나타내는 보조 정리가 있다.
-- 
--     Check Fmap.union_comm_of_disjoint : forall h1 h2,
--       Fmap.disjoint h1 h2 ->
--       h1 \u h2 = h2 \u h1.
-- 
--     The commutativity result is then proved as follows. *)
-- 이를 이용해 교환법칙을 다음과 같이 증명한다.
-- 
-- Lemma hstar_comm : forall H1 H2,
--    H1 \* H2 = H2 \* H1.
-- Proof using.
--   (* Exploit symmetry. *)
-- 대칭성을 적용한다.
--   apply hprop_op_comm.
--   (* Unfold the definition of [star]. *)
-- [star]의 정의를 펼친다.
--   introv (h1&h2&M1&M2&D&U).
--   exists h2 h1. subst. splits~.
--   (* Exploit commutativity of disjoint union *)
-- 서로소인 맵의 합집합에 대한 교환법칙을 적용한다.
--   { rewrite Fmap.union_comm_of_disjoint; auto. }
-- Qed.

theorem hstar_comm (P Q : HProp α) : hstar P Q = hstar Q P := by
  have swap {F G : HProp α} {h} : hstar F G h → hstar G F h := by
    rintro ⟨a, b, ha, hb, d, rfl⟩
    refine ⟨b, a, hb, ha, fun i => (d i).symm, Heap.ext_lookup ?_⟩
    intro i
    change (a.lookup i).orElse _ = (b.lookup i).orElse _
    rcases d i with e | e
    · rw [e]
      cases b.lookup i <;> rfl
    · rw [e]
      cases a.lookup i <;> rfl
  exact hprop_eq fun _ => ⟨swap, swap⟩

-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Associativity of Separating Conjunction *)
-- *** 분리곱의 결합법칙
-- 
-- (** Associativity of star is slightly more tedious to derive. We need to exploit
--     the associativity of union on finite maps, as well as lemmas about the
--     disjointness of a map with the result of the union of two maps.
-- 분리곱의 결합법칙은 증명이 조금 더 번거롭다. 유한 맵 합집합의 결합법칙뿐 아니라, 한 맵과 다른 두
-- 맵의 합집합이 서로소인 조건에 관한 보조 정리들도 필요하다.
-- 
--   Check Fmap.union_assoc : forall h1 h2 h3,
--     (h1 \u h2) \u h3 = h1 \u (h2 \u h3).
-- 
--   Check Fmap.disjoint_union_eq_l : forall h1 h2 h3,
--       Fmap.disjoint (h2 \u h3) h1
--     = (Fmap.disjoint h1 h2 /\ Fmap.disjoint h1 h3).
-- 
--   Check Fmap.disjoint_union_eq_r : forall h1 h2 h3,
--      Fmap.disjoint h1 (h2 \u h3)
--    = (Fmap.disjoint h1 h2 /\ Fmap.disjoint h1 h3).
-- *)
-- 
-- (** **** Exercise: 1 star, standard, optional (hstar_assoc)
-- **** 연습문제: 별 1개, 표준, 선택 (hstar_assoc)
-- 
--     Complete the right-to-left part of the proof of associativity of the star
--     operator. *)
-- 분리곱 결합법칙 증명에서 오른쪽에서 왼쪽으로 가는 부분을 완성하라.
-- 
-- Lemma hstar_assoc : forall H1 H2 H3,
--   (H1 \* H2) \* H3 = H1 \* (H2 \* H3).
-- Proof using.
--   intros. apply hprop_eq. split.
--   { intros (h'&h3&M1&M2&D&U). destruct M1 as (h1&h2&M3&M4&D'&U').
--     subst h'. rewrite Fmap.disjoint_union_eq_l in D.
--     exists h1 (h2 \u h3). splits.
--     { apply M3. }
--     { exists* h2 h3. }
--     { rewrite* @Fmap.disjoint_union_eq_r. }
--     { rewrite* @Fmap.union_assoc in U. } }
-- (* FILL IN HERE *) Admitted.

theorem union_assoc (a b c : Heap α) : (a.union b).union c = a.union (b.union c) := by
  apply Heap.ext_lookup
  intro i
  simp only [Heap.union]
  cases a.lookup i <;> rfl

theorem none_union {a b : Heap α} {i} : (a.union b).lookup i = none ↔
    a.lookup i = none ∧ b.lookup i = none := by
  cases ha : a.lookup i <;> cases hb : b.lookup i <;> simp [Heap.union, ha, hb]

theorem disjoint_union_left {a b c : Heap α} :
    (a.union b).disjoint c ↔ a.disjoint c ∧ b.disjoint c := by
  constructor
  · intro d
    constructor
    · intro i
      rcases d i with ab | hc
      · exact Or.inl (none_union.mp ab).1
      · exact Or.inr hc
    · intro i
      rcases d i with ab | hc
      · exact Or.inl (none_union.mp ab).2
      · exact Or.inr hc
  · rintro ⟨ac, bc⟩ i
    rcases ac i with ha | hc
    · rcases bc i with hb | hc
      · exact Or.inl (none_union.mpr ⟨ha, hb⟩)
      · exact Or.inr hc
    · exact Or.inr hc

theorem disjoint_union_right {a b c : Heap α} :
    a.disjoint (b.union c) ↔ a.disjoint b ∧ a.disjoint c := by
  have sym {x y : Heap α} (d : x.disjoint y) : y.disjoint x := fun i => (d i).symm
  constructor
  · intro d
    obtain ⟨ba, ca⟩ := disjoint_union_left.mp (sym d)
    exact ⟨sym ba, sym ca⟩
  · rintro ⟨ab, ac⟩
    exact sym (disjoint_union_left.mpr ⟨sym ab, sym ac⟩)

theorem hstar_assoc (P Q R : HProp α) : hstar (hstar P Q) R = hstar P (hstar Q R) := by
  apply hprop_eq
  intro h
  constructor
  · rintro ⟨ab, c, ⟨a, b, pa, qb, dab, rfl⟩, rc, d, rfl⟩
    obtain ⟨ac, bc⟩ := disjoint_union_left.mp d
    exact ⟨a, b.union c, pa, ⟨b, c, qb, rc, bc, rfl⟩,
      disjoint_union_right.mpr ⟨dab, ac⟩, union_assoc a b c⟩
  · rintro ⟨a, bc, pa, ⟨b, c, qb, rc, dbc, rfl⟩, d, rfl⟩
    obtain ⟨ab, ac⟩ := disjoint_union_right.mp d
    exact ⟨a.union b, c, ⟨a, b, pa, qb, ab, rfl⟩, rc,
      disjoint_union_left.mpr ⟨ac, dbc⟩, (union_assoc a b c).symm⟩

-- 
-- (** [] *)
-- 
-- (** The lemma showing that [hempty] is a right neutral can be derived from the
--     fact that [hempty] is a left neutral, plus commutativity. *)
-- [hempty]가 오른쪽 항등원이라는 보조 정리는 [hempty]가 왼쪽 항등원이라는 사실에 교환법칙을 적용해
-- 얻을 수 있다.
-- 
-- Lemma hstar_hempty_r : forall H,
--   H \* \[] = H.
-- Proof using.
--   intros. rewrite hstar_comm. rewrite hstar_hempty_l. auto.
-- Qed.

theorem hstar_hempty_r (P : HProp α) : hstar P hempty = P := (hstar_comm _ _).trans (hstar_hempty_l P)

-- 
-- (** **** Exercise: 1 star, standard, especially useful (hstar_comm_assoc)
-- **** 연습문제: 별 1개, 표준, 특히 유용 (hstar_comm_assoc)
-- 
--     The commutativity and associativity results combine into one result that is
--     sometimes convenient to exploit in proofs. *)
-- 교환법칙과 결합법칙을 하나로 묶어 두면 증명할 때 편리한 경우가 있다.
-- 
-- Lemma hstar_comm_assoc : forall H1 H2 H3,
--   H1 \* H2 \* H3 = H2 \* H1 \* H3.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem hstar_comm_assoc (P Q R : HProp α) :
    hstar P (hstar Q R) = hstar Q (hstar P R) := by
  rw [← hstar_assoc, hstar_comm P Q, hstar_assoc]

-- 
-- (** [] *)
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Extracting Pure Facts from Separating Conjunctions *)
-- *** 분리곱에서 순수 명제 꺼내기
-- 
-- (** The lemma [hstar_hpure_l] stated below explains how to extract a pure fact
--     from an assertion. It asserts that the proposition [(\[P] \* H) h] is
--     equivalent to [P /\ H h]. This lemma will also be used pervasively in proofs
--     in subsequent chapters. *)
-- 다음 보조 정리 [hstar_hpure_l]는 단언에서 순수 명제를 꺼내는 방법을 보여 준다. 명제
-- [(\[P] \* H) h]가 [P /\ H h]와 동치라는 뜻이다. 이후 여러 장의 증명에서 자주 사용할 정리다.
-- 
-- (** **** Exercise: 4 stars, standard, especially useful (hstar_hpure_l) *)
-- **** 연습문제: 별 4개, 표준, 특히 유용 (hstar_hpure_l)
-- 
-- (** Prove that a heap [h] satisfies [\[P] \* H] if and only if [P] is true and
--     [h] satisfies [H]. The proof requires two lemmas on finite maps from
--     [LibSepFmap.v]:
-- 힙 [h]가 [\[P] \* H]를 만족할 필요충분조건이 [P]가 참이고 [h]가 [H]를 만족하는 것임을 증명하라.
-- [LibSepFmap.v]에서 유한 맵에 관한 두 보조 정리가 필요하다.
-- 
--     Check Fmap.union_empty_l : forall h,
--       Fmap.empty \u h = h.
--     Check Fmap.disjoint_empty_l : forall h,
--       Fmap.disjoint Fmap.empty h.
-- 
--     Note that [auto] can apply [Fmap.disjoint_empty_l] automatically.
-- [auto]가 [Fmap.disjoint_empty_l]를 자동으로 적용할 수 있다는 점을 참고하라.
-- 
--     Hint: begin the proof by appyling [propositional_extensionality]. *)
-- 힌트: 먼저 [propositional_extensionality]를 적용하라.
-- 
-- Lemma hstar_hpure_l : forall P H h,
--   (\[P] \* H) h = (P /\ H h).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem hstar_hpure_l (p : Prop) (P : HProp α) (h : Heap α) :
    hstar (hpure p) P h ↔ p ∧ P h := by
  constructor
  · rintro ⟨a, b, ⟨ha, hp⟩, pb, _, he⟩
    subst a
    have hu : Heap.empty.union b = b := Heap.ext_lookup (fun _ => rfl)
    exact ⟨hp, (he.trans hu).symm ▸ pb⟩
  · rintro ⟨hp, ph⟩
    exact ⟨Heap.empty, h, ⟨rfl, hp⟩, ph, fun _ => Or.inl rfl, Heap.ext_lookup (fun _ => rfl)⟩

-- 
-- (** [] *)
-- 
-- End HpropProofs.
-- 
-- (* ################################################################# *)
-- (** * More Details *)
-- * 더 알아보기
-- 
-- (* ================================================================= *)
-- (** ** Alternative Definitions for Heap Predicates *)
-- ** 힙 술어의 또 다른 정의
-- 
-- (** We pause here to discuss some alternative, equivalent definitions for the
--     fundamental heap predicates. We write these equivalences using equalities of
--     the form [H1 = H2]. Recall that the lemma [hprop_eq] enables deriving such
--     equalities by invoking predicate extensionality. *)
-- 여기서 잠시 기본 힙 술어를 정의하는 다른 방법을 살펴보자. 기존 정의와 동치임은 [H1 = H2] 형태의
-- 등식으로 나타낸다. 보조 정리 [hprop_eq]를 사용하면 술어 외연성으로부터 이런 등식을 유도할 수
-- 있다.
-- 
-- (** The empty heap predicate [\[]] is equivalent to the pure fact predicate
--     [\[True]]. *)
-- 빈 힙 술어 [\[]]는 순수 명제 술어 [\[True]]와 동치다.
-- 
-- Lemma hempty_eq_hpure_true :
--   \[] = \[True].
-- Proof using.
--   unfold hempty, hpure. apply hprop_eq. intros h. iff Hh.
--   { auto. }
--   { destruct Hh. auto. }
-- Qed.

theorem hempty_eq_hpure_true : @hempty α = hpure True :=
  hprop_eq fun _ => ⟨fun e => ⟨e, trivial⟩, And.left⟩

-- 
-- (** Thus, [hempty] could be defined in terms of [hpure], as [hpure True],
--     written [\[True]]. *)
-- 따라서 [hempty]를 [hpure]를 이용해 [hpure True], 즉 [\[True]]로 정의할 수도 있다.
-- 
-- Definition hempty' : hprop :=
--   \[True].

def hempty' : HProp α := hpure True

-- 
-- (** The pure fact predicate [[\P]] is equivalent to the existential
--     quantification over a proof of [P] in the empty heap, that is, to the heap
--     predicate [\exists (p:P), \[]]. *)
-- 순수 명제 술어 [[\P]]는 빈 힙에서 [P]의 증명을 존재 양화한 술어, 즉 [\exists (p:P), \[]]와
-- 동치다.
-- 
-- Lemma hpure_eq_hexists_proof : forall P,
--   \[P] = (\exists (p:P), \[]).
-- Proof using.
--   unfold hempty, hpure, hexists. intros P.
--   apply hprop_eq. intros h. iff Hh.
--   { destruct Hh as (E&p). exists p. auto. }
--   { destruct Hh as (p&E). auto. }
-- Qed.

theorem hpure_eq_hexists_proof (p : Prop) :
    @hpure α p = fun h => ∃ _ : p, hempty h :=
  hprop_eq fun _ => ⟨fun ⟨e, hp⟩ => ⟨hp, e⟩, fun ⟨hp, e⟩ => ⟨e, hp⟩⟩

-- 
-- (** Thus, [hpure] could be defined in terms of [hexists] and [hempty], as
--     [hexists (fun (p:P) => hempty)], also written [\exists (p:P), \[]]. In fact,
--     this is how [hpure] is defined in the rest of the course. *)
-- 따라서 [hpure]를 [hexists]와 [hempty]로 정의할 수도 있다. [hexists (fun (p:P) => hempty)], 또는
-- 같은 뜻의 표기 [\exists (p:P), \[]]를 쓰면 된다. 실제로 이 강의의 나머지 부분에서는 [hpure]를
-- 이렇게 정의한다.
-- 
-- Definition hpure' (P:Prop) : hprop :=
--   \exists (p:P), \[].

def hpure' (p : Prop) : HProp α := fun h => ∃ _ : p, hempty h

-- 
-- (** It is useful to minimize the number of combinators, both for elegance and to
--     reduce proof effort. We cannot do without [hexists], thus there remains a
--     choice between considering either [hpure] or [hempty] as primitive, and the
--     other one as derived. The predicate [hempty] is simpler and appears as more
--     fundamental. Hence, in the subsequent chapters, we define [hpure] in terms
--     of [hexists] and [hempty], as in the definition of [hpure'] shown above. In
--     other words, we assume the definition:
-- 결합자의 수를 줄이면 정의가 간결해지고 증명할 것도 줄어든다. [hexists]는 꼭 필요하므로 [hpure]와
-- [hempty] 중 하나만 기본 연산으로 삼고 다른 하나를 유도할 수 있다. [hempty]가 더 간단하고
-- 기본적이므로, 이후 장에서는 위의 [hpure']처럼 [hpure]를 [hexists]와 [hempty]로 정의한다. 곧 다음
-- 정의를 사용한다.
-- 
--   Definition hpure (P:Prop) : hprop :=
--     \exists (p:P), \[].
-- *)
-- 
-- (* ################################################################# *)
-- (** * Optional Material *)
-- * 선택 학습
-- 
-- (* ================================================================= *)
-- (** ** More on the Definition of the Existential Quantifier *)
-- ** 존재 양화사의 정의 자세히 보기
-- 
-- (** The heap predicate [\exists (n:int), p ~~> (val_int n)] characterizes a
--     state that contains a single memory cell, at address [p], storing the
--     integer value [n], for "some" (unspecified) integer [n].
-- 힙 술어 [\exists (n:int), p ~~> (val_int n)]는 주소 [p]에 셀 하나만 있으며, 그 셀에 ‘어떤’ 정수
-- [n]이 저장되어 있음을 뜻한다. 이때 [n]의 구체적인 값은 정해 두지 않는다.
-- 
--     Parameter (p:loc).
--     Check (\exists (n:int), p ~~> (val_int n)) : hprop.
-- 
--     The type of [\exists], which operates on [hprop],is very similar to that of
--     [exists], which operates on [Prop]. The key difference is that a witness for
--     a [\exists] can depend on the current heap, whereas a witness for a [exists]
--     cannot.
-- [hprop]에 쓰는 [\exists]와 [Prop]에 쓰는 [exists]는 타입이 매우 비슷하다. 중요한 차이는
-- [\exists]의 존재 증거는 현재 힙에 의존할 수 있지만 [exists]의 존재 증거는 그럴 수 없다는 점이다.
-- 
--     The notation [exists x, P] stands for [ex (fun x => P)], where [ex] has the
--     following type:
-- [exists x, P]는 [ex (fun x => P)]를 뜻하며 [ex]의 타입은 다음과 같다.
-- 
--     Check ex : forall A : Type, (A -> Prop) -> Prop.
-- 
--     Likewise, [\exists x, H] stands for [hexists (fun x => H)], where [hexists]
--     has the following type:
-- 마찬가지로 [\exists x, H]는 [hexists (fun x => H)]를 뜻하며 [hexists]의 타입은 다음과 같다.
-- 
--     Check hexists : forall A : Type, (A -> hprop) -> hprop.
-- *)
-- 
-- (** The notation for [\exists] is directly adapted from that of [exists], which
--     supports the quantification an arbitrary number of variables, and is defined
--     in [Corelib.Init.Logic] as follows.
-- [\exists] 표기는 [exists] 표기에서 바로 따온 것이다. [exists]는 임의 개수의 변수를 양화할 수
-- 있으며 [Corelib.Init.Logic]에 다음과 같이 정의되어 있다.
-- 
--     Notation "'exists' x1 .. xn , p" := (ex (fun x1 => .. (ex (fun xn => p)) ..))
--       (at level 200, x1 binder, right associativity,
--        format "'[' 'exists' '/ ' x1 .. xn , '/ ' p ']'").
-- 
--     Notation "'\exists' x1 .. xn , H" :=
--       (hexists (fun x1 => .. (hexists (fun xn => H)) ..))
--       (at level 39, x1 binder, right associativity, H at level 50,
--       format "'[' '\exists' '/ '  x1  ..  xn , '/ '  H ']'").
-- *)
-- 
-- (* ================================================================= *)
-- (** ** Formulation of the Extensionality Axioms *)
-- ** 외연성 공리의 정식화
-- 
-- Module Extensionality.
-- 
-- (** To establish extensionality of entailment, we have used the predicate
--     extensionality axiom. In fact, this axiom can be derived by combining the
--     axiom of "functional extensionality" with another one called "propositional
--     extensionality". The axiom of "propositional extensionality" asserts that
--     two propositions that are logically equivalent, in the sense that they imply
--     each other, can be considered equal. *)
-- 함의의 외연성을 보이는 데 술어 외연성 공리를 사용했다. 사실 이 공리는 ‘함수 외연성’ 공리와 ‘명제
-- 외연성’ 공리를 결합해 유도할 수 있다. 명제 외연성은 두 명제가 서로를 함의해 논리적으로 동치라면
-- 두 명제를 같다고 보아도 된다는 공리다.
-- 
-- Axiom propositional_extensionality : forall (P Q:Prop),
--   (P <-> Q) ->
--   P = Q.

theorem propositional_extensionality {P Q : Prop} (e : P ↔ Q) : P = Q := propext e

-- 
-- (** The axiom of "functional extensionality", as we saw above, asserts that two
--     functions are equal if they provide equal result for every argument. *)
-- 앞에서 본 ‘함수 외연성’ 공리는 모든 인자에 대해 결과가 같은 두 함수는 같다고 말한다.
-- 
-- Axiom functional_extensionality : forall A B (f g:A->B),
--   (forall x, f x = g x) ->
--   f = g.
-- 
-- (** **** Exercise: 1 star, standard, especially useful (predicate_extensionality_derived)
-- **** 연습문제: 별 1개, 표준, 특히 유용 (predicate_extensionality_derived)
-- 
--     Use [propositional_extensionality] and [functional_extensionality] to derive
--     [predicate_extensionality]. *)
-- [propositional_extensionality]와 [functional_extensionality]로부터 [predicate_extensionality]를
-- 유도하라.
-- 
-- Lemma predicate_extensionality_derived : forall A (P Q:A->Prop),
--   (forall x, P x <-> Q x) ->
--   P = Q.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem predicate_extensionality_derived {α : Sort u} {P Q : α → Prop}
    (eq : ∀ x, P x ↔ Q x) : P = Q := funext fun x => propext (eq x)

-- 
-- (** [] *)
-- 
-- End Extensionality.
-- 
-- (* ================================================================= *)
-- (** ** Historical Notes *)
-- ** 역사적 배경
-- 
-- (** In this chapter, we have defined the Separation Logic operators, in
--     particular the "separating conjunction" operator, as a Rocq predicate. This
--     formalization style is called "shallow embedding". It has been employed in
--     the first mechanized formalizations of Separation Logic, in Rocq by
--     [Yu, Hamid, and Shao 2003] (in Bib.v), and in Isabelle/HOL by [Weber 2004] (in Bib.v).
--     These two formalizations were carried out soon after the invention of
--     Separation Logic, by researchers who were used to mechanizing Hoare logic and
--     had spotted the potential benefit of working with the separating
--     conjunction. *)
-- 이 장에서는 분리 논리의 연산자, 특히 ‘분리곱’을 Rocq 술어로 정의했다. 이런 형식화 방식을 ‘얕은
-- 임베딩(shallow embedding)’이라 한다. 분리 논리의 초기 기계화 작업에서도 이 방식을 썼다.
-- Rocq에서는 [Yu, Hamid, and Shao 2003]이, Isabelle/HOL에서는 [Weber 2004]가 사용했다(두 문헌 모두
-- Bib.v 참조). 분리 논리가 등장한 지 얼마 되지 않았을 때, 호어 논리를 기계화하던 연구자들이
-- 분리곱의 가능성에 주목해 수행한 작업들이다.
-- 
-- (* 2026-08-24 10:09 *)

end SLF.Hprop
