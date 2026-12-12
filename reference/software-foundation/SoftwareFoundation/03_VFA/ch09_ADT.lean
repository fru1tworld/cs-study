import SoftwareFoundation.«03_VFA».ch08_SearchTree
import Std

namespace VFA.ADT

-- (** * ADT: Abstract Data Types *)
-- * ADT: 추상 자료형
-- 
-- (** An _abstract data type_ (ADT) can be defined as a set of values
--     together with some operations.  From the perspective of formal
--     verification, the specifications of those operations should also
--     be a part of an ADT.
-- 추상 자료형(ADT)은 값의 집합과 그 값에 적용할 수 있는 연산으로 정의한다. 정형 검증에서는 각
-- 연산이 어떤 성질을 만족해야 하는지 밝히는 명세도 추상 자료형에 포함한다.
-- 
--     When we implemented BSTs in [SearchTree], we saw that
--     maintaining a representation invariant was important to rule out
--     trees that could never be constructed through operations of the
--     data structure.  That invariant became a precondition for many
--     operations, though there was no need for _clients_ of the data
--     structure to know any details of the invariant.
-- [SearchTree]에서 이진 탐색 트리(BST)를 구현할 때, 자료구조의 연산만으로는 만들 수 없는 트리를
-- 배제하기 위해 표현 불변식을 유지했다. 이 불변식은 여러 연산의 사전 조건이 되었지만, 자료구조를
-- 사용하는 쪽에서는 불변식의 세부 내용을 알 필요가 없었다.
-- 
--     In this chapter we'll study a little of Coq's _module system_,
--     which enables hiding some details of the implementation of an ADT,
--     while also exposing the formal specification of the ADT.
-- 이 장에서는 Coq의 모듈 시스템을 살펴본다. 모듈을 사용하면 추상 자료형의 정형 명세를 공개하면서
-- 구현의 세부 사항은 감출 수 있다.
-- 
--     Some prior knowledge of an ML-style module system, especially
--     OCaml's, will be helpful.  Here are some sources that cover it:
-- ML 계열 언어, 특히 OCaml의 모듈 시스템을 알고 있으면 도움이 된다. 다음 자료에서 이 주제를
-- 다룬다.
-- 
--     - _Introduction to Objective Caml_, chapters 12 and 13.  Jason
--       Hickey, 2008.  Available from
-- - Jason Hickey, _Introduction to Objective Caml_, 12장과 13장, 2008. 아래에서 읽을 수 있다.
--       {https://ocaml.org/learn/books.html}.
-- 
--     - The OCaml System Manual, chapter 2.  Xavier Leroy et al.,
-- - Xavier Leroy 외, _The OCaml System Manual_, 2장,
--       2020. Available from
-- 2020년. 아래에서 읽을 수 있다.
--       {http://caml.inria.fr/pub/docs/manual-ocaml/}.  *)
-- 
-- From Stdlib Require Import String.  (* for manual grading *)
-- 수동 채점용
-- From VFA Require Import Perm.
-- From VFA Require Import Maps.
-- From VFA Require Import SearchTree.
-- 
-- (* ################################################################# *)
-- (** * The Table ADT *)
-- * 테이블 추상 자료형
-- 
-- (** An _association table_ is an ADT that binds keys to values.  There
--     are many other names for this concept, including _map_.  We've
--     already used that name before, though, for a specific data
--     structure using higher-order functions.  So for clarity in this
--     chapter we use _table_.
-- 연관 테이블은 키를 값에 대응시키는 추상 자료형이다. 맵(map)이라고도 하지만, 앞에서는 고차 함수로
-- 구현한 특정 자료구조를 맵이라고 불렀다. 혼동을 피하기 위해 이 장에서는 테이블이라고 부른다.
-- 
--     Below is a Coq [Module Type] that declares an _interface_ for the
--     table ADT. A _parameter_ is like a definition, except it declares
--     only the type of an identifier, not the value to which it is
--     bound.  An _axiom_ is similarly like a theorem, except no proof is
--     provided. *)
-- 아래 Coq [Module Type]은 테이블 추상 자료형의 인터페이스를 선언한다. 매개변수는 식별자의 타입만
-- 선언하고 어떤 값을 가질지는 정하지 않는다. 마찬가지로 공리는 정리의 명제를 제시하고 증명은
-- 요구하지 않는다.
-- 
-- Module Type Table.
-- 
--   (** A [table] is a binding from keys to values. It is _total_,
--       meaning it binds all keys. *)
-- [table]은 키와 값의 대응 관계다. 모든 키에 값이 대응되므로 전함수다.
--   Parameter table : Type.
-- 
--   (** Keys are natural numbers. *)
-- 키는 자연수다.
--   Definition key := nat.
-- 
--   (** Values are an arbitrary type [V]. *)
-- 값은 임의의 타입 [V]에 속한다.
--   Parameter V : Type.
-- 
--   (** The default value to which keys are bound. *)
-- 키에 처음 대응시키는 기본값이다.
--   Parameter default : V.
-- 
--   (** [empty] is the table that binds all keys to the default value. *)
-- [empty]는 모든 키에 기본값을 대응시키는 테이블이다.
--   Parameter empty : table.
-- 
--   (** [get k t] is the value [v] to which [k] is bound in [t]. *)
-- [get k t]는 테이블 [t]에서 키 [k]에 대응하는 값 [v]다.
--   Parameter get : key -> table -> V.
-- 
--   (** [set k v t] is the table that binds [k] to [v] and otherwise has
--       the same bindings as [t]. *)
-- [set k v t]는 키 [k]에 [v]를 대응시키고 나머지 키에는 [t]와 같은 값을 대응시키는 테이블이다.
--   Parameter set : key -> V -> table -> table.
-- 
--   (** The following three axioms are an equational specification for
--       the table ADT. *)
-- 다음 세 공리는 테이블 연산이 만족해야 할 성질을 등식으로 나타낸다.
-- 
--   Axiom get_empty_default : forall (k : key),
--       get k empty = default.
-- 
--   Axiom get_set_same : forall (k : key) (v : V) (t : table),
--       get k (set k v t) = v.
-- 
--   Axiom get_set_other : forall (k k' : key) (v : V) (t : table),
--       k <> k' -> get k' (set k v t) = get k' t.
-- 
-- End Table.
-- 
-- (* ################################################################# *)

structure Table (α : Type) (T : Type) where
  defaultValue : α
  empty : T
  get : Nat → T → α
  set : Nat → α → T → T
  get_empty_default : ∀ k, get k empty = defaultValue
  get_set_same : ∀ k v t, get k (set k v t) = v
  get_set_other : ∀ k k' v t, k ≠ k' → get k' (set k v t) = get k' t

-- (** * Implementing [Table] with Functions *)
-- * 함수로 [Table] 구현하기
-- 
-- (** We can _implement_ [Table] with a [Module] that is
--     parameterized on the type of values -- or, rather, parameterized
--     on a module that contains such a type.  A parameterized module is
--     also called a _functor_.
-- [Table]을 구현하는 [Module]은 값의 타입을 매개변수로 받는다. 정확히는 그 타입을 담은 모듈을
-- 받는다. 이렇게 매개변수를 받는 모듈을 펑터(functor)라고 한다.
-- 
--     Module type [ValType] says that there must be a type named [V],
--     with a default value provided: *)
-- 모듈 타입 [ValType]은 이름이 [V]인 타입과 그 타입의 기본값을 요구한다.
-- 
-- Module Type ValType.
--   Parameter V : Type.
--   Parameter default : V.
-- End ValType.
-- 
-- (** Functor [FunTable] takes as input a module of type
--     [ValType], which must therefore contain a type [V].  As output,
--     [FunTable] produces a module of type [Table].  By writing [<:
--     Table], below, we ask Coq to check that the output module contains
--     all the components required by [Table]. *)
-- 펑터 [FunTable]은 타입이 [ValType]인 모듈을 입력으로 받으므로 그 안에는 타입 [V]가 있어야 한다.
-- [FunTable]의 결과는 타입이 [Table]인 모듈이다. 아래의 [<: Table]은 결과 모듈이 [Table]에서
-- 요구하는 구성 요소를 모두 갖췄는지 Coq에 확인하도록 한다.
-- 
-- Module FunTable (VT : ValType) <: Table.
-- 
--   Definition V := VT.V.
--   Definition default := VT.default.
--   Definition key := nat.
-- 
--   (** A [table] is a function from keys to values. *)
-- [table]은 키를 받아 값을 돌려주는 함수다.
--   Definition table := key -> V.
-- 
--   Definition empty : table :=
--     fun _ => default.
-- 
--   Definition get (k : key) (t : table) : V :=
--     t k.
-- 
--   Definition set (k : key) (v : V) (t : table) : table :=
--     fun k' => if k =? k' then v else t k'.
-- 
--   (** The implementation must prove the theorems that the interface
--       specified as axioms. *)
-- 구현을 작성할 때는 인터페이스에서 공리로 제시한 성질을 정리로 증명해야 한다.
-- 
--   Theorem get_empty_default: forall (k : key),
--       get k empty = default.
--   Proof. intros. unfold get, empty. reflexivity. Qed.
-- 
--   Theorem get_set_same: forall (k : key) (v : V) (t : table),
--       get k (set k v t) = v.
--   Proof. intros. unfold get, set. bdall. Qed.
-- 
--   Theorem get_set_other: forall (k k' : key) (v : V) (t : table),
--       k <> k' -> get k' (set k v t) = get k' t.
--   Proof. intros. unfold get, set. bdall. Qed.
-- End FunTable.

def funTable (d : α) : Table α (Nat → α) where
  defaultValue := d
  empty := fun _ => d
  get := fun k t => t k
  set := fun k v t k' => if k = k' then v else t k'
  get_empty_default := fun _ => rfl
  get_set_same := by intros; simp
  get_set_other := by intros; simp_all

-- 
-- (** As an example, let's instantiate [FunTable] with strings as
--     values. *)
-- 예를 들어 값의 타입을 문자열로 정해 [FunTable]로 테이블을 만들어 보자.
-- 
-- Module StringVal.
--   Definition V := string.
--   Definition default := ""%string.
-- End StringVal.
-- 
-- Module FunTableExamples.
-- 
--   Module StringFunTable := FunTable StringVal.
--   Import StringFunTable.
--   Open Scope string_scope.
-- 
--   Example ex1 : get 0 empty = "".
--   Proof. reflexivity. Qed.
-- 
--   Example ex2 : get 0 (set 0 "A" empty) = "A".
--   Proof. reflexivity. Qed.
-- 
--   Example ex3 : get 1 (set 0 "A" empty) = "".
--   Proof. reflexivity. Qed.
-- 
-- End FunTableExamples.
-- 
-- (** **** Exercise: 2 stars, standard, optional (NatFunTableExamples) *)
-- **** 연습문제: 별 2개, 표준, 선택 (NatFunTableExamples)
-- 
-- (** Define a module that uses [FunTable] to implement a table mapping
--     keys to values, where the values have type [nat], with a default of [0].
--     Write unit tests to check the operation of [get] and [set]. *)
-- [FunTable]로 키를 [nat] 타입의 값에 대응시키고 기본값은 [0]으로 쓰는 테이블 모듈을 정의하라.
-- [get]과 [set]의 동작을 확인하는 단위 테스트를 작성하라.
-- 
abbrev StringFunTable := funTable ""
example : StringFunTable.get 0 StringFunTable.empty = "" := rfl
example : StringFunTable.get 0 (StringFunTable.set 0 "A" StringFunTable.empty) = "A" := rfl
example : StringFunTable.get 1 (StringFunTable.set 0 "A" StringFunTable.empty) = "" := rfl

-- Module NatFunTableExamples.
--   (* FILL IN HERE *)
abbrev natFunTable := funTable (0 : Nat)
example : natFunTable.get 1 (natFunTable.set 1 7 natFunTable.empty) = 7 := by sorry
example : natFunTable.get 2 (natFunTable.set 1 7 natFunTable.empty) = 0 := by sorry

-- End NatFunTableExamples.
-- 
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Implementing [Table] with Lists *)
-- * 리스트로 [Table] 구현하기
-- 
-- (** **** Exercise: 3 stars, standard (lists_table) *)
-- **** 연습문제: 별 3개, 표준 (lists_table)
-- 
-- (** Use association lists to implement [Table]. *)
-- 연관 리스트로 [Table]을 구현하라.
-- 
-- Module ListsTable (VT : ValType) <: Table.
-- 
--   Definition V := VT.V.
--   Definition default := VT.default.
--   Definition key := nat.
--   Definition table := list (key * V).
-- 
--   Definition empty : table := [].
-- 
--   Fixpoint get (k : key) (t : table) : V
--     (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
--   Definition set (k : key) (v : V) (t : table) : table
--     (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
--   Theorem get_empty_default: forall (k : key),
--       get k empty = default.
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
--   Theorem get_set_same: forall (k : key) (v : V) (t : table),
--       get k (set k v t) = v.
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
--   Theorem get_set_other: forall (k k' : key) (v : V) (t : table),
--       k <> k' -> get k' (set k v t) = get k' t.
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
-- End ListsTable.

namespace ListsTable
def get (d : α) (k : Nat) (t : List (Nat × α)) : α := by sorry
def set (k : Nat) (v : α) (t : List (Nat × α)) : List (Nat × α) := by sorry
theorem get_empty_default (d : α) (k : Nat) : get d k [] = d := by sorry
theorem get_set_same (d : α) (k : Nat) (v : α) (t : List (Nat × α)) :
    get d k (set k v t) = v := by sorry
theorem get_set_other (d : α) (k j : Nat) (v : α) (t : List (Nat × α)) :
    k ≠ j → get d j (set k v t) = get d j t := by sorry
end ListsTable

def listsTable (d : α) : Table α (List (Nat × α)) where
  defaultValue := d
  empty := []
  get := ListsTable.get d
  set := ListsTable.set
  get_empty_default := ListsTable.get_empty_default d
  get_set_same := ListsTable.get_set_same d
  get_set_other := ListsTable.get_set_other d

-- 
-- (** Instantiate your table and prove the following facts. *)
-- 앞에서 정의한 테이블의 인스턴스를 만들고 다음 성질들을 증명하라.
-- 
-- Module StringListsTableExamples.
-- 
--   Module StringListsTable := ListsTable StringVal.
--   Import StringListsTable.
--   Open Scope string_scope.
-- 
--   Example ex1 : get 0 empty = "".
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
--   Example ex2 : get 0 (set 0 "A" empty) = "A".
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
--   Example ex3 : get 1 (set 0 "A" empty) = "".
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
-- End StringListsTableExamples.
-- 
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Implementing [Table] with BSTs *)
-- * 이진 탐색 트리로 [Table] 구현하기
-- 
-- (** Tables implemented with functions and association lists are, of course,
--     inefficient.  For a more efficient implementation, we can use BSTs. *)
-- 함수나 연관 리스트로 테이블을 구현하면 효율이 떨어진다. 더 효율적인 테이블을 만들려면 이진 탐색
-- 트리를 쓸 수 있다.
-- 
abbrev StringListsTable := listsTable ""
example : StringListsTable.get 0 StringListsTable.empty = "" := StringListsTable.get_empty_default 0
example : StringListsTable.get 0 (StringListsTable.set 0 "A" StringListsTable.empty) = "A" :=
  StringListsTable.get_set_same _ _ _
example : StringListsTable.get 1 (StringListsTable.set 0 "A" StringListsTable.empty) = "" := by
  rw [StringListsTable.get_set_other 0 1 _ _ (by decide)]
  exact StringListsTable.get_empty_default 1

-- Module TreeTable (VT : ValType) <: Table.
-- 
--   Definition V := VT.V.
--   Definition default := VT.default.
--   Definition key := nat.
--   Definition table := tree V.
-- 
--   Definition empty : table :=
--     @empty_tree V.
-- 
--   Definition get (k : key) (t: table) : V :=
--     lookup default k t.
-- 
--   Definition set (k : key) (v : V) (t : table) : table :=
--     insert k v t.
-- 
--   (** The three basic equations we proved about [tree] in
--       [SearchTree] make short work of the theorems we need to
--       prove for [Table]. *)
-- [SearchTree]에서 [tree]에 대해 증명한 세 가지 기본 등식을 이용하면 [Table]에 필요한 정리들을
-- 쉽게 증명할 수 있다.
-- 
--   Theorem get_empty_default: forall (k : key),
--       get k empty = default.
--   Proof.
--     apply lookup_empty.
--   Qed.
-- 
--   Theorem get_set_same: forall (k : key) (v : V) (t : table),
--       get k (set k v t) = v.
--   Proof.
--     intros. unfold get, set. apply lookup_insert_eq.
--   Qed.
-- 
--   Theorem get_set_other: forall (k k' : key) (v : V) (t : table),
--       k <> k' -> get k' (set k v t) = get k' t.
--   Proof.
--     intros. unfold get, set. apply lookup_insert_neq. assumption.
--   Qed.
-- 
-- End TreeTable.
-- 
-- (* ################################################################# *)
-- (** * Tables with an [elements] Operation *)
-- * [elements] 연산을 제공하는 테이블
-- 

def treeTable (d : α) : Table α (VFA.SearchTree.Tree α) where
  defaultValue := d
  empty := .empty
  get := VFA.SearchTree.lookup d
  set := VFA.SearchTree.insert
  get_empty_default := fun _ => rfl
  get_set_same := fun k v t => VFA.SearchTree.lookup_insert_eq t d k v
  get_set_other := fun k j v t h => VFA.SearchTree.lookup_insert_neq t d k j v h

-- (** Now let's consider a richer interface [ETable] for Tables that support
--     [bound] and [elements] operation. *)
-- 이제 [bound]와 [elements] 연산도 지원하는 테이블 인터페이스 [ETable]을 살펴보자.
-- 
-- (* ================================================================= *)
-- (** ** A First Attempt at [ETable] *)
-- ** [ETable]을 정의하는 첫 시도
-- 
-- Module Type ETable_first_attempt.
-- 
--   (** [Include], as the name suggests, includes all the declarations
--       from [Table].  Not only does that save keystrokes, it also means
--       if we ever update [Table] to have new operations or new types,
--       they automatically get included here, too. *)
-- [Include]는 [Table]의 선언을 모두 가져온다. 같은 내용을 다시 쓰지 않아도 되고, 나중에 [Table]에
-- 연산이나 타입을 추가하면 이 인터페이스에도 자동으로 반영된다.
--   Include Table.
-- 
--   Parameter bound : key -> table -> bool.
--   Parameter elements : table -> list (key * V).
-- 
--   Axiom elements_complete : forall (k : key) (v : V) (t : table),
--       bound k t = true ->
--       get k t = v ->
--       In (k, v) (elements t).
-- 
--   Axiom elements_correct : forall (k : key) (v : V) (t : table),
--       In (k, v) (elements t) ->
--       bound k t = true /\ get k t = v.
-- 
-- End ETable_first_attempt.
-- 
-- (** We proved in [SearchTree] that the BST [elements] operation is
--     correct and complete.  So we ought to be able to implement
--     [ETable] with BSTs.  Let's try. *)
-- [SearchTree]에서는 이진 탐색 트리의 [elements] 연산이 정확하고 완전하다는 사실을 증명했다.
-- 그러니 이진 탐색 트리로 [ETable]을 구현할 수 있을 것이다. 직접 해 보자.
-- 
-- Module TreeETable_first_attempt (VT : ValType) <: ETable_first_attempt.
-- 
--   (** Include all the definitions from [TreeTable], instantiated on
--       [VT]. *)
-- [TreeTable]에 [VT]를 적용한 뒤 그 안의 정의를 모두 가져온다.
--   Include TreeTable VT.
-- 
--   (** Thanks to the [Include], we now have all the tree operations
--       defined "for free" in this module.  For example: *)
-- [Include] 덕분에 이 모듈 안에서 트리 연산을 다시 정의할 필요가 없다. 예를 들어 다음과 같이 그
-- 타입을 확인할 수 있다.
--   Check get : key -> table -> V.
-- 
--   Definition bound (k : key) (t : table) : bool :=
--     SearchTree.bound k t.
-- 
--   Definition elements (t : table) : list (key * V) :=
--     SearchTree.elements t.
-- 
--   Theorem elements_complete : forall (k : key) (v : V) (t : table),
--       bound k t = true ->
--       get k t = v ->
--       In (k, v) (elements t).
--   Proof.
--     intros k v t Hbound Hlookup.
--     eapply SearchTree.elements_complete; eauto.
--   Qed.
-- 
--   Theorem elements_correct : forall (k : key) (v : V) (t : table),
--       In (k, v) (elements t) ->
--       bound k t = true /\ get k t = v.
--   Proof.
--     intros k v t Hin.
--     pose proof (SearchTree.elements_correct) as Hcorrect.
--     unfold elements_correct_spec in Hcorrect.
--     apply Hcorrect.
--     - (** Stuck! We don't know that [t] satisfies the BST invariant. *)
-- 여기서 증명이 막힌다. [t]가 이진 탐색 트리의 불변식을 만족하는지 알 수 없기 때문이다.
--   Admitted.
-- 
-- End TreeETable_first_attempt.
-- 
-- (* ================================================================= *)
-- (** ** A Revised [ETable] *)
-- ** [ETable] 인터페이스 수정하기
-- 
-- (** To prove that [elements] is correct, we need to know that
--     trees satisfy the BST invariant. So, we declare a function
--     [rep_ok] in the interface, and use it as a precondition for values
--     of type [table]. We also add axioms to state that the ADT
--     operations produce values that satisfy the representation
--     invariant, i.e., it is a postcondition. And, we add a
--     specification of [bound]. *)
-- [elements]의 정확성을 증명하려면 트리가 이진 탐색 트리의 불변식을 만족해야 한다. 따라서
-- 인터페이스에 [rep_ok]를 선언하고, [table] 타입의 값을 받는 연산에서 이를 사전 조건으로 사용한다.
-- 연산의 결과도 표현 불변식을 만족한다는 공리를 추가하면 불변식은 사후 조건이기도 하다. 여기에
-- [bound]의 명세도 추가한다.
-- 
structure ETableFirstAttempt (α T : Type) extends Table α T where
  bound : Nat → T → Bool
  elements : T → List (Nat × α)
  elements_complete : ∀ k v t, bound k t = true → get k t = v → (k,v) ∈ elements t
  elements_correct : ∀ k v t, (k,v) ∈ elements t → bound k t = true ∧ get k t = v

-- Module Type ETable.
-- 
--   Include Table.
-- 
--   Parameter rep_ok : table -> Prop.
--   Parameter bound : key -> table -> bool.
--   Parameter elements : table -> list (key * V).
-- 
--   (** [empty] and [set] produce valid representations. *)
-- [empty]와 [set]이 돌려주는 값은 표현 불변식을 만족한다.
-- 
--   Axiom empty_ok : rep_ok empty.
-- 
--   Axiom set_ok : forall (k : key) (v : V) (t : table),
--       rep_ok t -> rep_ok (set k v t).
-- 
--   (** The specification of [bound]: *)
-- [bound]의 명세는 다음과 같다.
-- 
--   Axiom bound_empty : forall (k : key),
--       bound k empty = false.
-- 
--   Axiom bound_set_same : forall (k : key) (v : V) (t : table),
--       bound k (set k v t) = true.
-- 
--   Axiom bound_set_other : forall (k k' : key) (v : V) (t : table),
--       k <> k' -> bound k' (set k v t) = bound k' t.
-- 
--   (** The specification of [elements]: *)
-- [elements]의 명세는 다음과 같다.
-- 
--   Axiom elements_complete : forall (k : key) (v : V) (t : table),
--       rep_ok t ->
--       bound k t = true ->
--       get k t = v ->
--       In (k, v) (elements t).
-- 
--   Axiom elements_correct : forall (k : key) (v : V) (t : table),
--       rep_ok t ->
--       In (k, v) (elements t) ->
--       bound k t = true /\ get k t = v.
-- 
-- End ETable.
-- 

/- BST 조건을 요구하지 않는 첫 번째 인터페이스에는 반례가 있다.
   잘못 배치한 키 2는 중위 순회 결과에는 있지만 lookup으로 찾을 수 없다. -/
theorem treeETable_first_attempt_counterexample :
    (2,"two") ∈ VFA.SearchTree.elements VFA.SearchTree.NotBst.t ∧
      VFA.SearchTree.bound 2 VFA.SearchTree.NotBst.t = false := by decide

structure ETable (α T : Type) extends Table α T where
  rep_ok : T → Prop
  bound : Nat → T → Bool
  elements : T → List (Nat × α)
  empty_ok : rep_ok empty
  set_ok : ∀ k v t, rep_ok t → rep_ok (set k v t)
  bound_empty : ∀ k, bound k empty = false
  bound_set_same : ∀ k v t, bound k (set k v t) = true
  bound_set_other : ∀ k j v t, k ≠ j → bound j (set k v t) = bound j t
  elements_complete : ∀ k v t, rep_ok t → bound k t = true → get k t = v → (k,v) ∈ elements t
  elements_correct : ∀ k v t, rep_ok t → (k,v) ∈ elements t → bound k t = true ∧ get k t = v

-- Module TreeETable (VT : ValType) <: ETable.
-- 
--   Include TreeTable VT.
-- 
--   Definition rep_ok (t : table) : Prop :=
--     BST t.
-- 
--   Definition bound (k : key) (t : table) : bool :=
--     SearchTree.bound k t.
-- 
--   Definition elements (t : table) : list (key * V) :=
--     SearchTree.elements t.
-- 
--   Theorem empty_ok : rep_ok empty.
--   Proof.
--     apply empty_tree_BST.
--   Qed.
-- 
--   Theorem set_ok : forall (k : key) (v : V) (t : table),
--       rep_ok t -> rep_ok (set k v t).
--   Proof.
--     apply insert_BST.
--   Qed.
-- 
--   Theorem bound_empty : forall (k : key),
--       bound k empty = false.
--   Proof.
--     reflexivity.
--   Qed.
-- 
--   Theorem bound_set_same : forall (k : key) (v : V) (t : table),
--       bound k (set k v t) = true.
--   Proof.
--     intros k v t. unfold bound, set. induction t; bdall.
--   Qed.
-- 
--   Theorem bound_set_other : forall (k k' : key) (v : V) (t : table),
--       k <> k' -> bound k' (set k v t) = bound k' t.
--   Proof.
--     intros k k' v t Hneq. unfold bound, set. induction t; bdall.
--   Qed.
-- 
--   Theorem elements_complete : forall (k : key) (v : V) (t : table),
--       rep_ok t ->
--       bound k t = true ->
--       get k t = v ->
--       In (k, v) (elements t).
--   Proof.
--     intros k v t Hbound Hlookup.
--     pose proof SearchTree.elements_complete as Hcomplete.
--     unfold elements_complete_spec in Hcomplete.
--     apply Hcomplete; assumption.
--   Qed.
-- 
--   Theorem elements_correct : forall (k : key) (v : V) (t : table),
--       rep_ok t ->
--       In (k, v) (elements t) ->
--       bound k t = true /\ get k t = v.
--   Proof.
--     intros k v t. simpl. intros Hin.
--     pose proof SearchTree.elements_correct as Hcorrect.
--     unfold elements_correct_spec in Hcorrect.
--     apply Hcorrect; assumption.
--   Qed.
-- 
-- End TreeETable.
-- 

def treeETable (d : α) : ETable α (VFA.SearchTree.Tree α) where
  toTable := treeTable d
  rep_ok := VFA.SearchTree.BST
  bound := VFA.SearchTree.bound
  elements := VFA.SearchTree.elements
  empty_ok := .empty
  set_ok := VFA.SearchTree.insert_BST
  bound_empty := fun _ => rfl
  bound_set_same := VFA.SearchTree.bound_set_same
  bound_set_other := VFA.SearchTree.bound_set_other
  elements_complete := fun k v t _ => VFA.SearchTree.elements_complete _ k v d t
  elements_correct := fun k v t => VFA.SearchTree.elements_correct _ k v d t

-- (** Now we can use the table. *)
-- 이제 테이블을 사용해 보자.
-- 
-- Module StringTreeETableExample.
-- 
--   Module StringTreeETable := TreeETable StringVal.
--   Import StringTreeETable.
--   Open Scope string_scope.
-- 
--   Example ex1 :
--     In (0, "A") (elements (set 0 "A" (set 1 "B" empty))).
--   Proof.
--     apply elements_complete;
--       auto using empty_ok, set_ok, bound_set_same, get_set_same.
--   Qed.
-- 
-- End StringTreeETableExample.
-- 
-- (* ################################################################# *)
-- (** * Encapsulation with the Coq Module System (Advanced) *)
-- * Coq 모듈 시스템을 이용한 캡슐화 (심화)
-- 
-- (** Functor [TreeETable], above, reveals internal implementation
--     details that your data structures class probably taught you are
--     better kept private.  For example, the constructors [E] and [T] of
--     trees and the implementation of [get] are publicly exposed: *)
-- 위의 펑터 [TreeETable]은 내부 구현을 공개한다. 자료구조 수업에서 보통 감춰 두는 편이 좋다고
-- 배우는 부분이다. 예를 들어 외부에서도 트리의 생성자 [E], [T]와 [get]의 구현을 볼 수 있다.
-- 
-- Example exposed_trees_ex :
--   (StringTreeETableExample.StringTreeETable.get 0 (T E 0 "A" E) = "A")%string.
-- Proof.
--   unfold StringTreeETableExample.StringTreeETable.get. (* we can see [lookup] *)
-- [lookup]의 정의가 드러난다.
--   reflexivity.
-- Qed.
-- 
-- (** Like many languages, Coq makes it possible to _encapsulate_
--     these details, meaning that they become hidden outside the module.
--     It's a simple matter of changing the [<:] syntax to [:] in the
--     functor's type.  The only change in the implementation below is
--     that one character. *)
-- 다른 많은 언어처럼 Coq에서도 이런 세부 사항을 모듈 밖에서 볼 수 없도록 캡슐화할 수 있다. 펑터의
-- 타입에 쓴 [<:]를 [:]로 바꾸면 된다. 아래 구현에서 바뀐 것은 문자 하나뿐이다.
-- 
-- (** The [:] syntax makes the module type _opaque_: only what is
--     revealed in the type is available for code outside the module to
--     use.  The [<:] syntax, however, makes the module type
--     _transparent_: the module must conform to the type, but everything
--     about the module is still revealed. *)
-- [:]를 쓰면 모듈 타입이 불투명해져서 모듈 밖에서는 타입에 명시된 내용만 쓸 수 있다. [<:]를 쓰면
-- 모듈 타입이 투명하다. 모듈은 지정한 타입을 만족해야 하지만 구현 내용은 모두 외부에 드러난다.
-- 
abbrev StringTreeETable := treeETable ""
example : (0,"A") ∈ StringTreeETable.elements
    (StringTreeETable.set 0 "A" (StringTreeETable.set 1 "B" StringTreeETable.empty)) := by decide
theorem exposed_trees_ex : StringTreeETable.get 0 (.node .empty 0 "A" .empty) = "A" := rfl
example : StringTreeETable.get 0 StringTreeETable.empty = "" := rfl

-- Module TreeETableFullyEncapsulated (VT : ValType) : ETable.
--   Include TreeTable VT.
-- 
--   Definition rep_ok (t : table) : Prop :=
--     BST t.
-- 
--   Definition bound (k : key) (t : table) : bool :=
--     SearchTree.bound k t.
-- 
--   Definition elements (t : table) : list (key * V) :=
--     SearchTree.elements t.
-- 
--   Theorem empty_ok : rep_ok empty.
--   Proof.
--     apply empty_tree_BST.
--   Qed.
-- 
--   Theorem set_ok : forall (k : key) (v : V) (t : table),
--       rep_ok t -> rep_ok (set k v t).
--   Proof.
--     apply insert_BST.
--   Qed.
-- 
--   Theorem bound_empty : forall (k : key),
--       bound k empty = false.
--   Proof.
--     reflexivity.
--   Qed.
-- 
--   Theorem bound_set_same : forall (k : key) (v : V) (t : table),
--       bound k (set k v t) = true.
--   Proof.
--     intros k v t. unfold bound, set. induction t; bdall.
--   Qed.
-- 
--   Theorem bound_set_other : forall (k k' : key) (v : V) (t : table),
--       k <> k' -> bound k' (set k v t) = bound k' t.
--   Proof.
--     intros k k' v t Hneq. unfold bound, set. induction t; bdall.
--   Qed.
-- 
--   Theorem elements_complete : forall (k : key) (v : V) (t : table),
--       rep_ok t ->
--       bound k t = true ->
--       get k t = v ->
--       In (k, v) (elements t).
--   Proof.
--     intros k v t Hbound Hlookup.
--     pose proof SearchTree.elements_complete as Hcomplete.
--     unfold elements_complete_spec in Hcomplete.
--     apply Hcomplete; assumption.
--   Qed.
-- 
--   Theorem elements_correct : forall (k : key) (v : V) (t : table),
--       rep_ok t ->
--       In (k, v) (elements t) ->
--       bound k t = true /\ get k t = v.
--   Proof.
--     intros k v t. simpl. intros Hin.
--     pose proof SearchTree.elements_correct as Hcorrect.
--     unfold elements_correct_spec in Hcorrect.
--     apply Hcorrect; assumption.
--   Qed.
-- 
-- End TreeETableFullyEncapsulated.
-- 
-- (** Unfortunately, the module is now too encapsulated to be useful: *)
-- 그런데 이번에는 너무 많은 것을 감춘 탓에 모듈을 사용하기가 어렵다.
-- 
structure PackedETable where
  Value : Type
  Rep : Type
  ops : ETable Value Rep

/- Lean에서는 구현 타입까지 레코드에 묶고 opaque로 공개하면 외부에서는
   Value나 Rep를 특정 타입으로 계산할 수 없다. -/
opaque treeETableFullyEncapsulated (α : Type) (d : α) : PackedETable :=
  ⟨α, VFA.SearchTree.Tree α, treeETable d⟩

-- Module OverlyEncapsulatedExample.
-- 
--   Module StringTreeETableFullyEncapsulated := TreeETableFullyEncapsulated StringVal.
--   Import StringTreeETableFullyEncapsulated.
--   Open Scope string_scope.
-- 
--   Fail Example ex1 : get 0 empty = "".
--   (* fails with an error about [""] not having type [V] *)
-- [""]의 타입이 [V]가 아니라는 오류가 발생한다.
-- 
-- End OverlyEncapsulatedExample.
-- 
-- (** The problem is that the module now hides not only the internal
--     implementation, but also the value type [V]. The functor was
--     instantiated on [StringVal], which defines that type as [string].
--     But the output of the functor has type [ETable], which doesn't
--     reveal anything about [V] except that it is a [Type]. Note in the
--     output of the following command how [V] is printed like an axiom
--     would be, indicating that nothing is known (externally) about its
--     implementation: *)
-- 내부 구현과 함께 값의 타입 [V]까지 감춘 것이 문제다. 펑터에 전달한 [StringVal]에서는 [V]를
-- [string]으로 정의했다. 하지만 결과 모듈의 타입인 [ETable]에서 알 수 있는 것은 [V]가 [Type]이라는
-- 사실뿐이다. 다음 명령의 출력에서 [V]가 공리처럼 표시되는 것을 보자. 모듈 밖에서는 그 정의를 알
-- 수 없다는 뜻이다.
-- 
-- Print OverlyEncapsulatedExample.StringTreeETableFullyEncapsulated.V.
-- 
-- (** We need to selectively expose certain implementation details.
--     We've just seen that [V] should be exposed.  Along with it, we'll
--     also want [default] to be exposed.  We can accomplish that with an
--     advanced feature of Coq's module system.  The Coq manual doesn't
--     give this feature a name, but OCaml (in which Coq is implemented)
--     calls it a _sharing constraint_, so we'll use that term here. A
--     sharing constraint enables us to constrain definitions shared by
--     modules to be the same. *)
-- 구현 중 필요한 부분은 골라서 공개해야 한다. 방금 본 [V]와 기본값 [default]가 그렇다. 이를 위해
-- Coq 모듈 시스템의 기능 하나를 사용한다. Coq 매뉴얼에는 따로 이름이 없지만 Coq를 구현한 언어인
-- OCaml에서는 공유 제약(sharing constraint)이라고 부른다. 여기서도 그 이름을 쓰겠다. 공유 제약을
-- 두면 여러 모듈에서 공유하는 정의가 서로 같아야 한다고 지정할 수 있다.
-- 
-- Module Type SimpleTable.
--   Parameter key : Type.
--   Parameter V : Type.
--   Parameter default : V.
--   Parameter table : Type.
--   (* We omit everything else for sake of a simple example. *)
-- 예제를 간단히 하기 위해 나머지 항목은 생략한다.
-- End SimpleTable.
-- 
-- Module SimpleStringTable1 : SimpleTable.
--   Definition key := nat.
--   Definition V := string.
--   Definition default : string := "".
--   Definition table := tree V.
-- End SimpleStringTable1.
-- 
-- (* [V] is abstract. *)
-- [V]의 구체적인 타입은 감춰져 있다.
-- Print SimpleStringTable1.V.
-- 
-- Module Type SimpleTable2 := SimpleTable with Definition V := string.
-- 
-- Module SimpleStringTable2 : SimpleTable2.
--   Definition key := nat.
--   Definition V := string.
--   Definition default : string := "".
--   Definition table := tree V.
-- End SimpleStringTable2.
-- 
-- (* [V] is exposed, but [default] is abstract. *)
-- [V]는 공개되지만 [default]의 정의는 감춰져 있다.
-- Print SimpleStringTable2.V.
-- Print SimpleStringTable2.default.
-- 
-- Module Type SimpleTable3 := SimpleTable
--   with Definition V := string
--   with Definition default := ""%string.
-- 
-- Module SimpleStringTable3 : SimpleTable3.
--   Definition key := nat.
--   Definition V := string.
--   Definition default : string := "".
--   Definition table := tree V.
-- End SimpleStringTable3.
-- 
-- (* Both [V] and [default] are exposed. *)
-- [V]와 [default]의 정의가 모두 공개된다.
-- Print SimpleStringTable3.V.
-- Print SimpleStringTable3.default.
-- 
-- (** Putting sharing constraints to use, let's expose [V] and [default]
--     in our implementation of tree-based tables. *)
-- 공유 제약을 사용해 트리 기반 테이블 구현에서 [V]와 [default]를 공개해 보자.
-- 
structure SimpleTable where
  Key : Type
  Value : Type
  defaultValue : Value
  Rep : Type

opaque simpleStringTable1 : SimpleTable := ⟨Nat, String, "", VFA.SearchTree.Tree String⟩

structure SimpleTable2 (α : Type) where
  Key : Type
  defaultValue : α
  Rep : Type

opaque simpleStringTable2 : SimpleTable2 String := ⟨Nat, "", VFA.SearchTree.Tree String⟩

structure SimpleTable3 (α : Type) (d : α) where
  Key : Type
  Rep : Type

opaque simpleStringTable3 : SimpleTable3 String "" := ⟨Nat, VFA.SearchTree.Tree String⟩

-- Module TreeETableEncapsulated (VT : ValType) : (ETable with Definition V := VT.V with Definition default := VT.default).
-- 
--   Include TreeTable VT.
-- 
--   Definition rep_ok (t : table) : Prop :=
--     BST t.
-- 
--   Definition bound (k : key) (t : table) : bool :=
--     SearchTree.bound k t.
-- 
--   Definition elements (t : table) : list (key * V) :=
--     SearchTree.elements t.
-- 
--   Theorem empty_ok : rep_ok empty.
--   Proof.
--     apply empty_tree_BST.
--   Qed.
-- 
--   Theorem set_ok : forall (k : key) (v : V) (t : table),
--       rep_ok t -> rep_ok (set k v t).
--   Proof.
--     apply insert_BST.
--   Qed.
-- 
--   Theorem bound_empty : forall (k : key),
--       bound k empty = false.
--   Proof.
--     reflexivity.
--   Qed.
-- 
--   Theorem bound_set_same : forall (k : key) (v : V) (t : table),
--       bound k (set k v t) = true.
--   Proof.
--     intros k v t. unfold bound, set. induction t; bdall.
--   Qed.
-- 
--   Theorem bound_set_other : forall (k k' : key) (v : V) (t : table),
--       k <> k' -> bound k' (set k v t) = bound k' t.
--   Proof.
--     intros k k' v t Hneq. unfold bound, set. induction t; bdall.
--   Qed.
-- 
--   Theorem elements_complete : forall (k : key) (v : V) (t : table),
--       rep_ok t ->
--       bound k t = true ->
--       get k t = v ->
--       In (k, v) (elements t).
--   Proof.
--     intros k v t Hbound Hlookup.
--     pose proof SearchTree.elements_complete as Hcomplete.
--     unfold elements_complete_spec in Hcomplete.
--     apply Hcomplete; assumption.
--   Qed.
-- 
--   Theorem elements_correct : forall (k : key) (v : V) (t : table),
--       rep_ok t ->
--       In (k, v) (elements t) ->
--       bound k t = true /\ get k t = v.
--   Proof.
--     intros k v t. simpl. intros Hin.
--     pose proof SearchTree.elements_correct as Hcorrect.
--     unfold elements_correct_spec in Hcorrect.
--     apply Hcorrect; assumption.
--   Qed.
-- 
-- End TreeETableEncapsulated.
-- 
structure SharedETable (α : Type) (d : α) where
  Rep : Type
  ops : ETable α Rep
  default_eq : ops.defaultValue = d

opaque treeETableEncapsulated (α : Type) (d : α) : SharedETable α d :=
  ⟨VFA.SearchTree.Tree α, treeETable d, rfl⟩

example (k : Nat) :
    let t := treeETableEncapsulated String ""
    t.ops.get k t.ops.empty = "" := by
  exact ((treeETableEncapsulated String "").ops.get_empty_default k).trans
    (treeETableEncapsulated String "").default_eq

-- Module NicelyEncapsulatedExample.
-- 
--   Module StringTreeETableEncapsulated := TreeETableEncapsulated StringVal.
--   Import StringTreeETableEncapsulated.
--   Open Scope string_scope.
-- 
--   Example ex1 : get 0 empty = "".
--   Proof.
--     (* We can't directly simplify, because [get] is encapsulated. *)
-- [get]의 구현을 감췄기 때문에 정의를 직접 펼쳐 식을 단순화할 수 없다.
--     Fail reflexivity.
--     (* But we can use the specifications exposed in the interface. *)
-- 대신 인터페이스가 공개한 명세를 이용할 수 있다.
--     apply get_empty_default.
--   Qed.
-- 
--   (* We can't fabricate trees with [T] and [E] anymore, because [tree]
--      is encapsulated. *)
-- [tree]의 구현을 감췄으므로 이제 [T]와 [E]를 사용해 임의로 트리를 만들어 넣을 수 없다.
--   Fail Example ex2 : get 0 (T E 0 "A" E) = "A".
-- End NicelyEncapsulatedExample.
-- 
-- (** Note what we've happily achieved: we can reason about the behavior
--     of an ADT entirely from its specification, rather than depending
--     on the implementation code.  This is what specification comments
--     in interfaces attempt to achieve in real-world code. *)
-- 이제 구현 코드를 들여다보지 않고도 명세만으로 추상 자료형의 동작을 추론할 수 있다. 실제 코드에서
-- 인터페이스에 명세 주석을 다는 것도 이런 추론을 가능하게 하기 위해서다.
-- 
-- (** **** Exercise: 4 stars, advanced, optional (elements_spec) *)
-- **** 연습문제: 별 4개, 심화, 선택 (elements_spec)
-- 
-- (** Develop a nicely-encapsulated interface and implementation of
--     tree-based tables that exposes the rest of the specification of
--     [elements] from [SearchTree], including the inverses of
--     correctness and completenesss, sortedness, and
--     non-duplication. Send us your solution, so we can include it! *)
-- [SearchTree]에서 다룬 [elements] 명세의 나머지 성질도 공개하는 트리 기반 테이블 인터페이스와
-- 구현을 작성하라. 정확성과 완전성의 역방향 성질, 정렬 여부, 중복이 없다는 성질을 포함하되 내부
-- 표현은 캡슐화하라. 교재에 실을 수 있도록 풀이를 보내 주면 좋겠다.
-- 
-- (** [] *)
-- 
-- (* ################################################################# *)
structure SortedETable (α T : Type) extends ETable α T where
  complete_inverse : ∀ k v t, rep_ok t → bound k t = false → (k,v) ∉ elements t
  correct_inverse : ∀ k t, (∀ v, (k,v) ∉ elements t) → bound k t = false
  sorted : ∀ t, rep_ok t → ((elements t).map Prod.fst).Pairwise (· ≤ ·)
  nodup : ∀ t, rep_ok t → ((elements t).map Prod.fst).Nodup

def sortedTreeTable (d : α) : SortedETable α (VFA.SearchTree.Tree α) := by sorry

-- (** * Model-based Specification *)
-- * 모델 기반 명세
-- 
-- (** The interfaces above have been based on equational specification
--     of tables.  Let's consider model-based specifications.  Recall
--     from [SearchTree] that in this style of specification, we
-- 지금까지는 테이블 연산의 성질을 등식으로 명시했다. 이번에는 [SearchTree]에서 살펴본 모델 기반
-- 명세를 사용해 보자. 이 방식에서는 다음 두 가지를 한다.
-- 
--     - introduce an abstraction function (or relation) that associates
--       a _concrete value_ of the ADT implementation with an _abstract
--       value_ in an already well-understood type; and
-- - 추상화 함수나 관계를 정의해 구현의 구체적인 값을 이미 잘 아는 타입의 추상적인 값에 대응시킨다.
-- 
--     - show that the concrete and abstract operations are related in a
--       sensible way. *)
-- - 구체적인 값에 적용하는 연산과 추상적인 값에 적용하는 연산이 어떤 관계를 만족하는지 보인다.
-- 
-- (** We begin by defining a new map operation, [bound], and redefining
--     existing operations to make them more clear in the table
--     specification we are about to write. *)
-- 먼저 맵에 [bound] 연산을 추가한다. 이어서 기존 연산도 다시 정의해 앞으로 쓸 테이블 명세에서 각
-- 연산의 역할이 잘 드러나도록 한다.
-- 
-- Definition map_update {V : Type}
--            (k : key) (v : V) (m : partial_map V) : partial_map V :=
--   update m k v.
-- 
-- Definition map_find {V : Type} := @find V.
-- 
-- Definition empty_map {V : Type} := @Maps.empty V.
-- 
-- (** Now we can define an interface for tables that includes an
--     abstraction function [Abs], and specifications written in terms of
--     it. *)
-- 이제 테이블 인터페이스에 추상화 함수 [Abs]를 포함시키고, 이 함수를 사용해 연산의 명세를 작성할
-- 수 있다.
-- 
-- Module Type ETableAbs.
-- 
--   Parameter table : Type.
--   Definition key := nat.
--   Parameter V : Type.
--   Parameter default : V.
-- 
--   Parameter empty : table.
--   Parameter get : key -> table -> V.
--   Parameter set : key -> V -> table -> table.
--   Parameter bound : key -> table -> bool.
--   Parameter elements : table -> list (key * V).
-- 
--   Parameter Abs : table -> partial_map V.
--   Parameter rep_ok : table -> Prop.
-- 
--   Axiom empty_ok :
--       rep_ok empty.
-- 
--   Axiom set_ok : forall (k : key) (v : V) (t : table),
--       rep_ok t -> rep_ok (set k v t).
-- 
--   Axiom empty_relate :
--       Abs empty = empty_map.
-- 
--   Axiom bound_relate : forall (t : table) (k : key),
--       rep_ok t ->
--       map_bound k (Abs t) = bound k t.
-- 
--   Axiom lookup_relate : forall (t : table) (k : key),
--       rep_ok t ->
--       map_find default k (Abs t) = get k t.
-- 
--   Axiom insert_relate : forall (t : table) (k : key) (v : V),
--       rep_ok t ->
--       map_update k v (Abs t) = Abs (set k v t).
-- 
--   Axiom elements_relate : forall (t : table),
--       rep_ok t ->
--       Abs t = map_of_list (elements t).
-- 
-- End ETableAbs.
-- 
-- (** **** Exercise: 4 stars, standard (list_etable_abs) *)
-- **** 연습문제: 별 4개, 표준 (list_etable_abs)
-- 

def map_update (k : Nat) (v : α) (m : VFA.SearchTree.PartialMap α) :=
  VFA.SearchTree.update m k v
def map_find (d : α) (k : Nat) (m : VFA.SearchTree.PartialMap α) :=
  VFA.SearchTree.find d k m
def empty_map : VFA.SearchTree.PartialMap α := fun _ => none

structure ETableAbs (α T : Type) where
  defaultValue : α
  empty : T
  get : Nat → T → α
  set : Nat → α → T → T
  bound : Nat → T → Bool
  elements : T → List (Nat × α)
  Abs : T → VFA.SearchTree.PartialMap α
  rep_ok : T → Prop
  empty_ok : rep_ok empty
  set_ok : ∀ k v t, rep_ok t → rep_ok (set k v t)
  empty_relate : Abs empty = fun _ => none
  bound_relate : ∀ t k, rep_ok t → VFA.SearchTree.map_bound k (Abs t) = bound k t
  lookup_relate : ∀ t k, rep_ok t → VFA.SearchTree.find defaultValue k (Abs t) = get k t
  insert_relate : ∀ t k v, rep_ok t → VFA.SearchTree.update (Abs t) k v = Abs (set k v t)
  elements_relate : ∀ t, rep_ok t → Abs t = VFA.SearchTree.map_of_list (elements t)

-- (** Implement [ETableAbs] using association lists as the
--     representation type. *)
-- 연관 리스트를 내부 표현으로 사용해 [ETableAbs]를 구현하라.
-- 
-- Module ListETableAbs (VT : ValType) <: ETableAbs.
-- 
--   Definition V := VT.V.
--   Definition default := VT.default.
--   Definition key := nat.
--   Definition table := list (key * V).
-- 
--   Definition empty : table
--     (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
--   Fixpoint get (k : key) (t : table) : V
--     (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
--   Definition set (k : key) (v : V) (t : table) : table
--     (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
--   Fixpoint bound (k : key) (t : table) : bool
--     (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
--   Definition elements (t : table) : list (key * V)
--     (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
--   Definition Abs (t : table) : partial_map V
--     (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
--   Definition rep_ok (t : table) : Prop
--     (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
--   Theorem empty_ok : rep_ok empty.
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
--   Theorem set_ok : forall (k : key) (v : V) (t : table),
--       rep_ok t -> rep_ok (set k v t).
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
--   Theorem empty_relate :
--     Abs empty = empty_map.
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
--   Theorem bound_relate : forall (t : table) (k : key),
--       rep_ok t ->
--       map_bound k (Abs t) = bound k t.
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
--   Theorem lookup_relate : forall (t : table) (k : key),
--       rep_ok t ->
--       map_find default k (Abs t) = get k t.
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
--   Theorem insert_relate : forall (t : table) (k : key) (v : V),
--       rep_ok t ->
--       map_update k v (Abs t) = Abs (set k v t).
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
--   Theorem elements_relate : forall (t : table),
--       rep_ok t ->
--       Abs t = map_of_list (elements t).
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
-- End ListETableAbs.
-- 
-- (* Instantiate functor for sake of autograding. *)
-- 자동 채점을 위해 펑터에 인자를 적용한다.

def treeTableModel (d : α) : ETableAbs α (VFA.SearchTree.Tree α) := by sorry
def treeTableModel' (d : α) : ETableAbs α (VFA.SearchTree.Tree α) := by sorry

-- Module StringListETableAbs := ListETableAbs StringVal.

def listETableAbs (d : α) : ETableAbs α (List (Nat × α)) where
  defaultValue := d
  empty := by sorry
  get := by sorry
  set := by sorry
  bound := by sorry
  elements := by sorry
  Abs := by sorry
  rep_ok := by sorry
  empty_ok := by sorry
  set_ok := by sorry
  empty_relate := by sorry
  bound_relate := by sorry
  lookup_relate := by sorry
  insert_relate := by sorry
  elements_relate := by sorry

abbrev StringListETableAbs := listETableAbs ""

-- 
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, optional (TreeTableModel)
-- **** 연습문제: 별 3개, 표준, 선택 (TreeTableModel)
-- 
--     Give an implementation of [ETableAbs] using the abstraction
--     function [Abs] from [SearchTree]. All the proofs of the
--     [relate] axioms should be simple applications of the lemmas
--     already proved as exercises in that chapter. *)
-- [SearchTree]의 추상화 함수 [Abs]를 사용해 [ETableAbs]를 구현하라. 각 [relate] 공리는 그 장의
-- 연습문제에서 증명한 보조정리를 적용하면 쉽게 증명할 수 있다.
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_TreeTableModel : option (nat*string) := None.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, advanced, optional (TreeTableModel') *)
-- **** 연습문제: 별 2개, 심화, 선택 (TreeTableModel')
-- 
-- (** Repeat the previous exercise, this time using the alternative
--     [Abs'] function from [SearchTree]. Hint: Just tweak your
--     solution to the previous exercise. *)
-- 이번에는 [SearchTree]의 다른 추상화 함수 [Abs']를 사용해 앞 문제를 다시 풀어라. 앞의 풀이를
-- 조금만 바꾸면 된다.
-- 
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Summary of ADT Verification *)
-- * 추상 자료형 검증 정리
-- 
-- (** With equational specifications:
-- 등식으로 쓴 명세는 다음과 같이 검증한다.
-- 
--     - Define a _representation invariant_ to characterize which
--       values of the _representation type_ are legal.  Prove that each
--       operation on the representation type _preserves_ the representation
--       invariant.
-- - 표현 타입의 어떤 값이 유효한지 나타내는 표현 불변식을 정의한다. 표현 타입에 적용하는 각 연산이
-- 이 불변식을 보존함을 증명한다.
-- 
--     - Using the representation invariant, verify the equational
--       specification.
-- - 표현 불변식을 이용해 명세에 적힌 등식이 성립함을 확인한다.
-- 
--     With model-based specifications:
-- 모델 기반 명세는 다음과 같이 검증한다.
-- 
--     - Define and verify preservation of the the representation invariant.
-- - 표현 불변식을 정의하고 각 연산이 이를 보존함을 증명한다.
-- 
--     - Define an _abstraction function_ that relates the
--       representation type to another type that is easier to reason
--       about.
-- - 표현 타입의 값을 추론하기 쉬운 다른 타입의 값에 대응시키는 추상화 함수를 정의한다.
-- 
--     - Prove that operations of the abstract and concrete types commute
--       with the abstraction function. *)
-- - 구체적인 연산을 한 뒤 추상화한 결과가 먼저 추상화한 뒤 대응하는 추상 연산을 한 결과와 같음을
-- 증명한다.
-- 
-- (* ################################################################# *)
-- (** * Another ADT: Queue *)
-- * 또 다른 추상 자료형, 큐
-- 
-- (** Here is an interface and algebraic specification for FIFO queues. To
--     ensure totality, [peek] takes a default value and [deq] returns the
--     empty queue when applied to the empty queue. *)
-- 다음은 먼저 넣은 값이 먼저 나오는 FIFO 큐의 인터페이스와 대수적 명세다. 빈 큐에도 연산을
-- 정의하기 위해 [peek]는 기본값을 인자로 받고, [deq]는 빈 큐에 적용하면 빈 큐를 돌려준다.
-- 
-- Module Type Queue.
--   Parameter V : Type.
--   Parameter queue : Type.
--   Parameter empty: queue.
--   Parameter is_empty : queue -> bool.
--   Parameter enq : queue -> V -> queue.
--   Parameter deq : queue -> queue.
--   Parameter peek : V -> queue -> V.
--   Axiom is_empty_empty : is_empty empty = true.
--   Axiom is_empty_nonempty : forall q v, is_empty (enq q v) = false.
--   Axiom peek_empty : forall d, peek d empty = d.
--   Axiom peek_nonempty : forall d q v, peek d (enq q v) = peek v q.
--   Axiom deq_empty : deq empty = empty.
--   Axiom deq_nonempty : forall q v, deq (enq q v) = if is_empty q then q else enq (deq q) v.
-- End Queue.

structure Queue (α Q : Type) where
  empty : Q
  is_empty : Q → Bool
  enq : Q → α → Q
  deq : Q → Q
  peek : α → Q → α
  is_empty_empty : is_empty empty = true
  is_empty_nonempty : ∀ q v, is_empty (enq q v) = false
  peek_empty : ∀ d, peek d empty = d
  peek_nonempty : ∀ d q v, peek d (enq q v) = peek v q
  deq_empty : deq empty = empty
  deq_nonempty : ∀ q v, deq (enq q v) = if is_empty q then q else enq (deq q) v

-- 
-- (** **** Exercise: 3 stars, standard (list_queue) *)
-- **** 연습문제: 별 3개, 표준 (list_queue)
-- 
-- (** Implement that interface and verify your implementation.  As the
--     representation type, use [list V].  At least one operation will
--     have to be linear time; we recommend that it be [enq]. All the
--     proofs should be quite easy. *)
-- [list V]를 내부 표현으로 사용해 인터페이스를 구현하고 검증하라. 적어도 한 연산에는 선형 시간이
-- 걸린다. 그 연산을 [enq]로 정하는 편을 권한다. 증명은 모두 어렵지 않다.
-- 
-- Module ListQueue <: Queue.
--   Definition V := nat. (* for simplicity *)
-- 예제를 간단히 하기 위해서다.
--   Definition queue := list V.
-- 
--   Definition empty : queue
--     (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
--   Definition is_empty (q : queue) : bool
--     (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
--   Definition enq (q : queue) (v : V) : queue
--     (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
--   Definition deq (q : queue) : queue
--     (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
--   Definition peek (default : V) (q : queue) : V
--     (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
--   Theorem is_empty_empty : is_empty empty = true.
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
--   Theorem is_empty_nonempty : forall q v,
--       is_empty (enq q v) = false.
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
--   Theorem peek_empty : forall d,
--       peek d empty = d.
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
--   Theorem peek_nonempty : forall d q v,
--       peek d (enq q v) = peek v q.
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
--   Theorem deq_empty :
--     deq empty = empty.
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
--   Theorem deq_nonempty : forall q v,
--       deq (enq q v) = if is_empty q then q else enq (deq q) v.
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
-- End ListQueue.

def listQueue : Queue Nat (List Nat) where
  empty := by sorry
  is_empty := by sorry
  enq := by sorry
  deq := by sorry
  peek := by sorry
  is_empty_empty := by sorry
  is_empty_nonempty := by sorry
  peek_empty := by sorry
  peek_nonempty := by sorry
  deq_empty := by sorry
  deq_nonempty := by sorry

-- 
-- (** [] *)
-- 
-- (** Here is an interface and model-based specification for queues. We omit
--     [rep_ok] from it, because our intended implementation isn't going
--     to require a representation invariant. *)
-- 다음은 큐의 인터페이스와 모델 기반 명세다. 여기서 사용할 구현은 표현 불변식이 필요 없으므로
-- [rep_ok]는 생략한다.
-- 
-- Module Type QueueAbs.
--   Parameter V : Type.
--   Parameter queue : Type.
--   Parameter empty : queue.
--   Parameter is_empty : queue -> bool.
--   Parameter enq : queue -> V -> queue.
--   Parameter deq : queue -> queue.
--   Parameter peek : V -> queue -> V.
--   Parameter Abs : queue -> list V.
--   Axiom empty_relate : Abs empty = [].
--   Axiom enq_relate : forall q v,  Abs (enq q v) = (Abs q) ++ [v].
--   Axiom peek_relate : forall d q, peek d q = hd d (Abs q).
--   Axiom deq_relate : forall q, Abs (deq q) = tl (Abs q).
-- End QueueAbs.
-- 
-- (** **** Exercise: 3 stars, standard (two_list_queue) *)
-- **** 연습문제: 별 3개, 표준 (two_list_queue)
-- 

structure QueueAbs (α Q : Type) where
  empty : Q
  is_empty : Q → Bool
  enq : Q → α → Q
  deq : Q → Q
  peek : α → Q → α
  Abs : Q → List α
  empty_relate : Abs empty = []
  enq_relate : ∀ q v, Abs (enq q v) = Abs q ++ [v]
  peek_relate : ∀ d q, peek d q = (Abs q).headD d
  deq_relate : ∀ q, Abs (deq q) = (Abs q).tail

-- (** Below is an implementation of [QueueAbs] using two lists.  It
--     achieves amortized constant-time performance, improving on the
--     single-list implementation. Verify this implementation. *)
-- 아래 [QueueAbs] 구현은 리스트 두 개를 사용한다. 리스트 하나를 쓸 때와 달리 연산당 분할 상환
-- 시간이 상수다. 이 구현을 검증하라.
-- 
-- Module TwoListQueueAbs <: QueueAbs.
--   Definition V := nat. (* for simplicity *)
-- 예제를 간단히 하기 위해서다.
-- 
--   Definition queue : Type := list V * list V.
-- 
--   (* [(f, b)] represents a queue with a front list [f] and a back list
--      [b], where the back list is stored in reverse order. *)
-- [(f, b)]는 앞쪽 리스트 [f]와 뒤쪽 리스트 [b]로 이루어진 큐다. [b]에는 원소를 거꾸로 저장한다.
--   Definition Abs '((f, b) : queue) : list V :=
--     f ++ (rev b).
-- 
--   Definition empty : queue :=
--     ([], []).
-- 
--   Definition is_empty (q: queue) :=
--     match q with
--     | ([], []) => true
--     | _ => false
--     end.
-- 
--   Definition enq '((f, b) : queue) (v : V) :=
--     (f, v :: b).
-- 
--   Definition deq (q : queue) :=
--     match q with
--     | ([], []) => ([], [])
--     | ([], b) =>
--       match rev b with
--       | [] => ([], [])
--       | _ :: f => (f, [])
--       end
--     | (_ :: f, b) => (f, b)
--     end.
-- 
--   Definition peek (d : V) (q : queue) :=
--     match q with
--     | ([], []) => d
--     | ([], b) =>
--       match rev b with
--       | [] => d
--       | v :: _ => v
--       end
--     | (v :: _, _) => v

namespace TwoListQueue
abbrev Q := List Nat × List Nat
def Abs (q : Q) := q.1 ++ q.2.reverse
def empty : Q := ([],[])
def is_empty (q : Q) := q.1.isEmpty && q.2.isEmpty
def enq (q : Q) (v : Nat) : Q := (q.1,v :: q.2)
def deq : Q → Q
  | ([],b) => (b.reverse.tail,[])
  | (_ :: f,b) => (f,b)
def peek (d : Nat) : Q → Nat
  | ([],b) => b.reverse.headD d
  | (x :: _,_) => x
theorem empty_relate : Abs empty = [] := rfl
theorem enq_relate (q : Q) (v : Nat) : Abs (enq q v) = Abs q ++ [v] := by
  simp [Abs, enq, List.append_assoc]
end TwoListQueue

--     end.
-- 
--   Theorem empty_relate : Abs empty = [].
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
--   Theorem enq_relate : forall q v,
--       Abs (enq q v) = (Abs q) ++ [v].
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
--   Theorem peek_relate : forall d q,
--       peek d q = hd d (Abs q).
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
--   Theorem deq_relate : forall q,
--       Abs (deq q) = tl (Abs q).
--   Proof.
--     (* FILL IN HERE *) Admitted.
-- 
-- End TwoListQueueAbs.
-- 
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Representation Invariants and Subset Types *)
-- * 표현 불변식과 부분집합 타입
-- 
-- (** In specifications thus far, whenever there was a representation
--     invariant that needed to be enforced we had to add it as a
--     precondition and postcondition for operations.  For example, the
--     correctness of the table [get] operation depended on its [table]
--     input satisfying [rep_ok].  We had to write propositions like [forall
--     (t : table), rep_ok t -> ...], in which we had a type [table] with
--     lots of values, and we got rid of some of those values by
--     requiring [rep_ok] to hold of them. *)
-- 지금까지는 표현 불변식을 지켜야 할 때마다 연산에 사전 조건과 사후 조건을 붙였다. 예를 들어
-- 테이블의 [get] 연산이 올바르게 동작하려면 입력 [table]이 [rep_ok]를 만족해야 했다. 그래서
-- [forall (t : table), rep_ok t -> ...]처럼 명제를 썼다. [table]에는 여러 값이 속하지만 [rep_ok]를
-- 요구해 그중 일부만 대상으로 삼은 것이다.
-- 
-- (** Coq makes it possible to directly express the requirement that
--     values of a type must satisfy a proposition.  The type
-- Coq에서는 어떤 타입의 값이 특정 명제를 만족해야 한다는 요구를 타입에 직접 담을 수 있다. 다음
-- 타입을 보자.
-- 

def twoListQueueAbs : QueueAbs Nat TwoListQueue.Q where
  empty := TwoListQueue.empty
  is_empty := TwoListQueue.is_empty
  enq := TwoListQueue.enq
  deq := TwoListQueue.deq
  peek := TwoListQueue.peek
  Abs := TwoListQueue.Abs
  empty_relate := TwoListQueue.empty_relate
  enq_relate := TwoListQueue.enq_relate
  peek_relate := by sorry
  deq_relate := by sorry

--       {x : A | P}
-- 
--     is the type of all values [x] of type [A] that satisfy property
--     [P], which itself has type [A -> Prop].  The notation is deliberately
--     suggestive of set-builder notation used in mathematics. Such types
--     are known as _subset types_. *)
-- 이 타입은 [A]의 값 [x] 중 [P]를 만족하는 값들로 이루어진다. [P]의 타입은 [A -> Prop]이다.
-- 수학에서 조건으로 집합을 나타내는 표기와 닮은 것은 의도적인 선택이다. 이런 타입을 부분집합
-- 타입이라고 부른다.
-- 
-- (* ================================================================= *)
-- (** ** Example: The Even Naturals *)
-- ** 예제: 짝수인 자연수
-- 
-- (** We can define the subset type of even natural numbers using
--     the property [Nat.Even] from the standard library: *)
-- 표준 라이브러리의 [Nat.Even]을 사용하면 자연수 중 짝수만 모은 부분집합 타입을 정의할 수 있다.
-- 
-- Definition even_nat := {x : nat | Nat.Even x}.
-- 
-- (** But when we try to say that [2] is an [even_nat], Coq rejects the
--     definition: *)
-- 하지만 [2]를 [even_nat] 타입의 값으로 정의하려 하면 Coq는 거부한다.
-- 
-- Fail Definition two : even_nat := 2.
-- 
-- (** The problem is that [2] is a [nat], but we haven't proved [Nat.Even 2].
--     The proof is easy: *)
-- [2]는 [nat]이고, 아직 [Nat.Even 2]가 성립함을 보이지 않았기 때문이다. 증명은 간단하다.
-- 
-- Lemma Even2 : Nat.Even 2.
-- Proof. exists 1. reflexivity. Qed.
-- 
-- (** Now we can provide that proof to convince Coq [two] is an [even_nat].
--     We can do that with function [exist], which is suggestive of
--     "there exists an [x : A] such that [P x]." *)
-- 이제 이 증명을 함께 제출하면 Coq가 [two]를 [even_nat] 값으로 받아들인다. 이때 사용하는 함수
-- [exist]의 이름은 “[P x]를 만족하는 [x : A]가 존재한다”는 뜻을 떠올리게 한다.
-- 
-- Check exist : forall {A : Type} (P : A -> Prop) (x : A), P x -> {x : A | P x}.
-- 
-- Definition two : even_nat := exist Nat.Even 2 Even2.
-- 
-- (** Another way of constructing [two] is to enter Coq's proof scripting
--     mode and use tactics.  We saw this briefly in [ProofObjects]. *)
-- [two]를 만드는 또 다른 방법은 Coq의 증명 모드에서 전술을 사용하는 것이다. [ProofObjects]에서
-- 잠깐 본 방법이다.
-- 
-- Definition two' : even_nat.
-- Proof.
--   apply exist with (x := 2).
--   exists 1. reflexivity.
-- Defined.
-- 
-- (** That technique is often useful with subset types, because it
--     helps us more easily build the proof objects, rather than have to
--     write them ourselves. *)
-- 부분집합 타입을 다룰 때는 이 기법이 유용하다. 증명 객체를 직접 작성하는 수고를 덜 수 있기
-- 때문이다.
-- 
-- (** A value of type [even_nat] is like a "package" containing the [nat]
--     and the proof that the [nat] is even.  We have to use functions to
--     extract those components from the package. *)
-- [even_nat] 값 하나에는 [nat] 값과 그 수가 짝수라는 증명이 함께 들어 있다. 각 구성 요소를
-- 꺼내려면 해당 함수를 사용한다.
-- 
-- Fail Example plus_two : 1 + two = 3.
-- 
-- Check proj1_sig : forall {A : Type} {P : A -> Prop} (e : {x : A | P x}), A.
-- 
-- Example plus_two : 1 + proj1_sig two = 3.
-- Proof. reflexivity. Qed.
-- 
-- Check proj2_sig : forall {A : Type} {P : A -> Prop} (e : {x : A | P x}), P (proj1_sig e).
-- 
-- Example Even2' : Nat.Even 2 := proj2_sig two.
-- 
-- (* ================================================================= *)
-- (** ** Defining Subset Types *)
-- ** 부분집합 타입 정의하기
-- 
-- (** Like nearly everything else we've seen in Coq's logic, subset
-- 지금까지 Coq의 논리에서 접한 대부분의 개념처럼, 부분집합 타입도

def EvenNat := { x : Nat // ∃ k, x = 2*k }
theorem Even2 : ∃ k : Nat, 2 = 2*k := ⟨1,rfl⟩
def two : EvenNat := ⟨2,Even2⟩
example : 1 + two.val = 3 := rfl

--     types are actually defined in the standard library rather than
--     being built-in to the language. *)
-- 언어에 내장된 기능이 아니라 표준 라이브러리에서 정의한 것이다.
-- 
def two' : EvenNat := ⟨2, Even2⟩
theorem plus_two : 1 + two.val = 3 := rfl
theorem Even2' : ∃ k, two.val = 2*k := two.property

namespace SigSandbox
inductive Sig (p : α → Prop) where
  | exist (x : α) : p x → Sig p

inductive Ex (p : α → Prop) : Prop where
  | intro (x : α) : p x → Ex p

def proj1_sig {p : α → Prop} : Sig p → α
  | .exist x _ => x
theorem proj2_sig {p : α → Prop} (e : Sig p) : p (proj1_sig e) := by
  cases e with
  | exist x hx => exact hx
end SigSandbox

-- Module SigSandbox.
-- 
--   (** Subset types are just a syntactic notation for [sig]: *)
-- 부분집합 타입의 표기는 [sig]를 쓰는 구문 표기다.
-- 
--   Inductive sig {A : Type} (P : A -> Prop) : Type :=
--   | exist (x : A) : P x -> sig P.
-- 
--   Notation "{ x : A | P }" := (sig A (fun x => P)).
-- 
--   (** The name [sig] is short for the Greek capital letter sigma,
--       because subset types are similar to something known in type
--       theory as _sigma types_, aka _dependent sums_. *)
-- [sig]라는 이름은 그리스 대문자 시그마에서 따왔다. 부분집합 타입은 타입 이론에서 시그마 타입 또는
-- 의존 합이라고 부르는 타입과 비슷하다.
-- 
--   (** Subset types and existential quantification are quite similar.
--       Recall how the latter is defined: *)
-- 부분집합 타입은 존재 한정과도 닮았다. 존재 한정을 어떻게 정의했는지 떠올려 보자.
-- 
--   Inductive ex {A : Type} (P : A -> Prop) : Prop :=
--   | ex_intro (x : A) : P x -> ex P.
-- 
--   (** The only difference is that [sig] creates a [Type] whereas [ex]
--       creates a [Prop].  That is, the former is computational in content,
--       whereas the latter is logical.  Therefore we can pattern match
--       to recover the witness from a [sig], but we cannot do the same
--       with an [ex]. *)
-- 차이는 [sig]가 [Type]을 만들고 [ex]가 [Prop]을 만든다는 점이다. 앞의 값은 계산에 사용할 수 있고
-- 뒤의 값은 논리적 명제의 증명이다. 그래서 [sig]는 패턴 매칭으로 조건을 만족하는 값을 꺼낼 수
-- 있지만 [ex]에서는 그렇게 할 수 없다.
-- 
--   Definition proj1_sig {A : Type} {P : A -> Prop} (e : sig P) : A :=
--     match e with
--     | exist _ x _ => x
--     end.
-- 
--   Definition proj2_sig {A : Type} {P : A -> Prop} (e : sig P) : P (proj1_sig e) :=
--     match e with
--     | exist _ _ p => p
--     end.
-- 
--   Fail Definition proj1_ex {A : Type} {P : A -> Prop} (e : ex P) : A :=
--     match e with
--     | ex_intro _ x _ => x
--     end.
-- 
-- End SigSandbox.
-- 
-- (* ================================================================= *)
-- (** ** Example: Vectors *)
-- ** 예제: 벡터
-- 
-- (** A _vector_ is a list of a known length. Type [vector X] contains
--     values [(xs, n)] with a particular representation invariant: [n]
--     must be the length of [xs].  *)
-- 벡터는 길이를 알고 있는 리스트다. [vector X]의 값 [(xs, n)]에는 [n]이 [xs]의 길이와 같아야
-- 한다는 표현 불변식이 있다.
-- 
-- Definition vector (X : Type) :=
--   { '(xs, n) : list X * nat | length xs = n }.
-- 
-- (** The type itself enforces the representation invariant, because a
--     value of type [vector X] cannot be constructed without first
--     proving that the invariant holds. *)
-- 이 불변식은 타입 자체가 보장한다. 불변식을 증명하지 않고는 [vector X] 값을 만들 수 없기
-- 때문이다.
-- 
-- (** **** Exercise: 1 star, standard (a_vector) *)
-- **** 연습문제: 별 1개, 표준 (a_vector)
-- 
-- (** Construct any vector of your choice. *)
-- 원하는 벡터를 하나 만들어라.
-- 
-- Example a_vector : vector nat.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (vector_cons_correct) *)
-- **** 연습문제: 별 2개, 표준 (vector_cons_correct)
-- 
-- (** Define a cons operation on vectors. Remember to end with
--     [Defined] rather than [Qed]. *)
-- 벡터 맨 앞에 원소를 붙이는 cons 연산을 정의하라. [Qed] 대신 [Defined]로 끝내야 한다.
-- 
-- Definition vector_cons {X : Type} (x : X) (v : vector X) : vector X.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** Prove the correctness of your cons operation. *)
-- 작성한 cons 연산이 올바르게 동작함을 증명하라.
-- 
-- Definition list_of_vector {X : Type} (v : vector X) : list X :=
--   fst (proj1_sig v).
-- 
-- Theorem vector_cons_correct : forall (X : Type) (x : X) (v : vector X),
--     list_of_vector (vector_cons x v) = x :: (list_of_vector v).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (vector_app_correct) *)
-- **** 연습문제: 별 2개, 표준 (vector_app_correct)
-- 
-- (** Define an append operation on vectors. *)
-- 벡터 두 개를 이어 붙이는 연산을 정의하라.
-- 
-- Definition vector_app {X : Type} (v1 v2 : vector X) : vector X.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** Prove the correctness of your append operation. *)
-- 작성한 이어 붙이기 연산의 정확성을 증명하라.
-- 
-- Theorem vector_app_correct : forall (X : Type) (v1 v2 : vector X),
--     list_of_vector (vector_app v1 v2) =
--     list_of_vector v1 ++ list_of_vector v2.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 

abbrev VectorRep (α : Type) := { p : List α × Nat // p.1.length = p.2 }
def a_vector : VectorRep Nat := by sorry
def vector_cons (x : α) (v : VectorRep α) : VectorRep α := by sorry
def list_of_vector (v : VectorRep α) := v.val.1
theorem vector_cons_correct (x : α) (v : VectorRep α) :
    list_of_vector (vector_cons x v) = x :: list_of_vector v := by sorry
def vector_app (v w : VectorRep α) : VectorRep α := by sorry
theorem vector_app_correct (v w : VectorRep α) :
    list_of_vector (vector_app v w) = list_of_vector v ++ list_of_vector w := by sorry

-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Using Subset Types to Enforce the BST Invariant *)
-- ** 부분집합 타입으로 이진 탐색 트리의 불변식 보장하기
-- 
-- (** Let's use subset types to reimplement tree-based tables with an
--     [elements] operation.  Previously we had to add [rep_ok] to the
--     interface and specifications.  With subset types we can eliminate
--     that. *)
-- 이번에는 부분집합 타입으로 [elements] 연산을 지원하는 트리 기반 테이블을 다시 구현해 보자.
-- 앞에서는 인터페이스와 명세에 [rep_ok]를 추가해야 했지만, 부분집합 타입을 쓰면 이 조건을 따로
-- 적을 필요가 없다.
-- 
-- Module Type ETableSubset.
-- 
--   Include Table.
-- 
--   (** Note: no [rep_ok] anywhere. *)
-- 어디에도 [rep_ok]가 나오지 않는다는 점에 주목하라.
-- 
--   Parameter bound : key -> table -> bool.
--   Parameter elements : table -> list (key * V).
-- 
--   Axiom bound_empty : forall (k : key),
--       bound k empty = false.
-- 
--   Axiom bound_set_same : forall (k : key) (v : V) (t : table),
--       bound k (set k v t) = true.
-- 
--   Axiom bound_set_other : forall (k k' : key) (v : V) (t : table),
--       k <> k' -> bound k' (set k v t) = bound k' t.
-- 
--   Axiom elements_complete : forall (k : key) (v : V) (t : table),
--       bound k t = true ->
--       get k t = v ->
--       In (k, v) (elements t).
-- 
--   Axiom elements_correct : forall (k : key) (v : V) (t : table),
--       In (k, v) (elements t) ->
--       bound k t = true /\ get k t = v.
-- 
-- End ETableSubset.
-- 

structure ETableSubset (α T : Type) extends Table α T where
  bound : Nat → T → Bool
  elements : T → List (Nat × α)
  bound_empty : ∀ k, bound k empty = false
  bound_set_same : ∀ k v t, bound k (set k v t) = true
  bound_set_other : ∀ k j v t, k ≠ j → bound j (set k v t) = bound j t
  elements_complete : ∀ k v t, bound k t = true → get k t = v → (k,v) ∈ elements t
  elements_correct : ∀ k v t, (k,v) ∈ elements t → bound k t = true ∧ get k t = v

-- Module TreeETableSubset (VT : ValType) <: ETableSubset.
-- 
--   Definition V := VT.V.
--   Definition default := VT.default.
--   Definition key := nat.
-- 
--   (** [table] now is required to enforce [BST]. *)
-- 이제 [table] 타입 자체가 [BST] 조건을 보장해야 한다.
--   Definition table := { t : tree V | BST t }.
-- 
--   (** Now instead of proving separate theorems that operations return
--       valid representations, the proofs are "baked in" to the
--       operations. *)
-- 연산 결과의 내부 표현이 유효함을 별도 정리로 증명하던 대신, 연산이 만들어 내는 값에 그 증명을
-- 함께 담는다.
--   Definition empty : table.
--   Proof.
--     apply (exist _ empty_tree).
--     apply empty_tree_BST.
--   Defined.
-- 
--   (** Now we insert a projection to get to the tree. *)
-- 테이블에서 트리를 꺼내기 위해 사영 함수를 사용한다.
--   Definition get (k : key) (t : table) : V :=
--     lookup default k (proj1_sig t).
-- 
--   Definition set (k : key) (v : V) (t : table) : table.
--   Proof.
--     destruct t as [t Ht].
--     apply (exist _ (insert k v t)).
--     apply insert_BST. assumption.
--   Defined.
-- 
--   Definition bound (k : key) (t : table) : bool :=
--     SearchTree.bound k (proj1_sig t).
-- 
--   Definition elements (t : table) : list (key * V) :=
--     elements (proj1_sig t).
-- 
--   Theorem get_empty_default: forall (k : key),
--       get k empty = default.
--   Proof.
--     apply lookup_empty.
--   Qed.
-- 
--   (** Now the rest of the proofs require minor modifications to
--       destruct the table to get the tree and the representation
--       invariant, and use the latter where needed. *)
-- 남은 증명은 조금만 바꾸면 된다. 테이블을 분해해 트리와 표현 불변식의 증명을 얻고, 불변식이
-- 필요한 곳에서 그 증명을 사용한다.
-- 
--   Theorem get_set_same: forall (k : key) (v : V) (t : table),
--       get k (set k v t) = v.
--   Proof.
--     intros. unfold get, set.
--     destruct t as [t Hbst]. simpl.
--     apply lookup_insert_eq.
--   Qed.
-- 
--   Theorem get_set_other: forall (k k' : key) (v : V) (t : table),
--       k <> k' -> get k' (set k v t) = get k' t.
--   Proof.
--     intros. unfold get, set.
--     destruct t as [t Hbst]. simpl.
--     apply lookup_insert_neq. assumption.
--   Qed.
-- 
--   Theorem bound_empty : forall (k : key),
--       bound k empty = false.
--   Proof.
--     reflexivity.
--   Qed.
-- 
--   Theorem bound_set_same : forall (k : key) (v : V) (t : table),
--       bound k (set k v t) = true.
--   Proof.
--     intros k v t. unfold bound, set.
--     destruct t as [t Hbst]. simpl in *.
--     induction t; inv Hbst; bdall.
--   Qed.
-- 
--   Theorem bound_set_other : forall (k k' : key) (v : V) (t : table),
--       k <> k' -> bound k' (set k v t) = bound k' t.
--   Proof.
--     intros k k' v t Hneq. unfold bound, set.
--     destruct t as [t Hbst]. simpl in *.
--     induction t; inv Hbst; bdall.
--   Qed.
-- 
--   Theorem elements_complete : forall (k : key) (v : V) (t : table),
--       bound k t = true ->
--       get k t = v ->
--       In (k, v) (elements t).
--   Proof.
--     intros k v t Hbound Hlookup.
--     pose proof SearchTree.elements_complete as Hcomplete.
--     unfold elements_complete_spec in Hcomplete.
--     apply Hcomplete with default; try assumption.
--   Qed.
-- 
--   Theorem elements_correct : forall (k : key) (v : V) (t : table),
--       In (k, v) (elements t) ->
--       bound k t = true /\ get k t = v.
--   Proof.
--     intros k v t. simpl. intros Hin.
--     pose proof SearchTree.elements_correct as Hcorrect.
--     unfold elements_correct_spec in Hcorrect.
--     apply Hcorrect; try assumption.
--     destruct t as [t Hbst]. assumption.
--   Qed.
-- 
-- End TreeETableSubset.
-- 
-- (** **** Exercise: 4 stars, advanced (ListsETable) *)
-- **** 연습문제: 별 4개, 심화 (ListsETable)
-- 
-- (** Implement [ETableSubset] using association lists that are not
--     permitted to contain duplicate keys.  Enforce that representation
--     invariant with a subset type.  Note that you do not have to keep
--     the lists in a sorted order. The implementation of [elements]
--     should therefore just be quite easy: just return the association
--     list.  The implementation of [set], though, will have to be a
--     linear-time operation. *)
-- 중복 키를 허용하지 않는 연관 리스트로 [ETableSubset]을 구현하라. 이 표현 불변식은 부분집합
-- 타입으로 보장하라. 리스트를 정렬해 둘 필요는 없으므로 [elements]는 연관 리스트를 그대로 반환하면
-- 된다. 반면 [set]에는 선형 시간이 걸린다.
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_ListsETable : option (nat*string) := None.

abbrev ValidTree (α : Type) := {t : VFA.SearchTree.Tree α // VFA.SearchTree.BST t}
def treeETableSubset (d : α) : ETableSubset α (ValidTree α) where
  defaultValue := d
  empty := ⟨.empty, .empty⟩
  get := fun k t => VFA.SearchTree.lookup d k t.val
  set := fun k v t => ⟨VFA.SearchTree.insert k v t.val,
    VFA.SearchTree.insert_BST k v t.val t.property⟩
  get_empty_default := fun _ => rfl
  get_set_same := fun k v t => VFA.SearchTree.lookup_insert_eq t.val d k v
  get_set_other := fun k j v t h => VFA.SearchTree.lookup_insert_neq t.val d k j v h
  bound := fun k t => VFA.SearchTree.bound k t.val
  elements := fun t => VFA.SearchTree.elements t.val
  bound_empty := fun _ => rfl
  bound_set_same := fun k v t => VFA.SearchTree.bound_set_same k v t.val
  bound_set_other := fun k j v t => VFA.SearchTree.bound_set_other k j v t.val
  elements_complete := fun k v t => VFA.SearchTree.elements_complete α k v d t.val
  elements_correct := fun k v t => VFA.SearchTree.elements_correct α k v d t.val t.property
def listsETable (d : α) : ETableSubset α {xs : List (Nat × α) // (xs.map Prod.fst).Nodup} := by sorry

-- (** [] *)
-- 
-- (* 2026-08-24 09:43 *)

end VFA.ADT
