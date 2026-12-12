import Std
import SoftwareFoundation.«03_VFA».ch01_Perm

namespace VFA.Extract

-- (** * Extract: Running Coq Programs in OCaml *)
-- * Extract: Coq 프로그램을 OCaml에서 실행하기
-- 
-- (** Coq's [Extraction] feature enables you to write a functional
--     program inside Coq, use Coq's logic to prove some correctness
--     properties about it, and translate it into an OCaml program that
--     you can compile with your optimizing OCaml compiler.  Haskell is
--     also supported. *)
-- Coq의 [Extraction] 기능을 쓰면 Coq 안에서 함수형 프로그램을 작성해 정확성을 증명한 다음 OCaml
-- 프로그램으로 변환해 최적화 컴파일러로 빌드할 수 있다. Haskell도 지원한다.
-- 
-- (** The [Extraction] chapter of _Logical Foundations_ has
--     a simple example of Coq's program extraction features, but it's
--     not required reading. This chapter starts from scratch and goes
--     deeper. *)
-- 《논리적 기초》의 [Extraction] 장에 간단한 추출 예제가 있다. 이 장은 처음부터 다시 시작해 더
-- 깊이 들어가므로 미리 읽지 않아도 된다.
-- 
-- Set Warnings "-notation-overridden,-parsing,-deprecated-hint-without-locality".
-- From VFA Require Import Perm.
-- Require Extraction.
-- #[global]
-- Set Extraction Output Directory ".".
-- 
-- (* ################################################################# *)
-- (** * Extraction *)
-- * 프로그램 추출
-- 
-- (** As an example, let's extract insertion sort, which we implemented
--     in [Sort]. *)
-- [Sort]에서 구현한 삽입 정렬을 추출해 보자.
-- 

def ins (i : Nat) : List Nat → List Nat
  | [] => [i]
  | h :: t => if i ≤ h then i :: h :: t else h :: ins i t

-- Fixpoint ins (i : nat) (l : list nat) :=
--   match l with
--   | [] => [i]
--   | h :: t => if i <=? h then i :: h :: t else h :: ins i t
--   end.
-- 

def sort : List Nat → List Nat
  | [] => []
  | h :: t => ins h (sort t)

-- Fixpoint sort (l : list nat) : list nat :=
--   match l with
--   | [] => []
--   | h :: t => ins h (sort t)
--   end.
-- 
-- (** The [Extraction] command prints out a function as OCaml code. *)
-- [Extraction] 명령은 함수를 OCaml 코드로 출력한다.
-- 
-- Lean 컴파일러는 함수 정의에서 직접 코드를 생성한다. `#print`로 재귀식을
-- 살펴보고, `#eval`로 같은 함수를 실행할 수 있다.
#print sort
#eval sort [3, 1, 4, 1, 5]

-- Extraction sort.
-- 
-- (** You can see the translation of [sort] from Rocq to OCaml in
--     your IDE.  Examine it there, and notice the similarities and
--     differences.  To get the whole program, we need [Recursive
--     Extraction]: *)
-- IDE에서 [sort]를 Rocq에서 OCaml로 옮긴 결과를 보고 어떤 부분이 비슷하고 어떻게 달라졌는지
-- 살펴보자. 의존하는 정의까지 포함한 프로그램 전체를 얻으려면 [Recursive Extraction]을 사용한다.
-- 
-- Recursive Extraction sort.
-- 
-- (** The first thing you see there is a redefinition of the [bool] type.
--     But OCaml already has a [bool] type whose inductive structure is
--     isomorphic. We want our extracted functions to be compatible
--     with, i.e. callable by, ordinary OCaml code. So we want to use
--     OCaml's standard definition of [bool] in place of Coq's inductive
--     definition, [bool]. You'll notice the same issue with lists. The
--     following directive causes Coq to use OCaml's definitions of [bool]
--     and [list] in the extracted code: *)
-- 출력 첫머리에는 [bool]을 다시 정의하는 코드가 보인다. OCaml에는 이미 귀납적 구조가 같은 [bool]이
-- 있다. 일반 OCaml 코드에서 추출한 함수를 호출하려면 Coq의 [bool]을 새로 만드는 대신 OCaml의 표준
-- [bool]을 사용해야 한다. 리스트도 마찬가지다. 다음 지시문은 추출 결과에서 OCaml의 [bool]과 [list]
-- 정의를 사용하게 한다.
-- 
#check Bool
#check List.cons
#check List.nil

-- Extract Inductive bool => "bool" [ "true" "false" ].
-- Extract Inductive list => "list" [ "[]" "(::)" ].
-- Recursive Extraction sort.
-- 
-- (** But the program still uses a unary representation of natural
--     numbers: the number 7 is really [(S (S (S (S (S (S (S O)))))))],
--     which in OCaml will be a data structure that's seven pointers
--     deep. The [leb] function takes linear time, proportional to the
--     difference in value between [n] and [m]. *)
-- 그래도 자연수는 여전히 단항 표현을 쓴다. 예를 들어 7은 실제로 [(S (S (S (S (S (S (S O)))))))]이며,
-- OCaml에서는 포인터를 일곱 번 따라가는 자료구조가 된다. [leb]의 실행 시간은 [n]과 [m]의 값 차이에
-- 비례하는 선형 시간이다.
-- 
-- (** We could instead use Coq's [Z], which is a binary representation
--     of integers. But that is logarithmic-time, not constant. *)
-- 정수의 이진 표현인 Coq의 [Z]를 쓸 수도 있다. 그래도 상수 시간이 아니라 로그 시간이 든다.
-- 
-- From Stdlib Require Import ZArith.
-- Open Scope Z_scope.
-- 

def insZ (i : Int) : List Int → List Int
  | [] => [i]
  | h :: t => if i ≤ h then i :: h :: t else h :: insZ i t

-- Fixpoint insZ (i : Z) (l : list Z) :=
--   match l with
--   | [] => [i]
--   | h :: t => if i <=? h then i :: h :: t else h :: insZ i t
--   end.
-- 

def sortZ : List Int → List Int
  | [] => []
  | h :: t => insZ h (sortZ t)

-- Fixpoint sortZ (l : list Z) : list Z :=
--   match l with
--   | [] => []
--   | h :: t => insZ h (sortZ t)
--   end.
-- 
#eval sortZ [-4, 3, -9, 3]

-- Recursive Extraction sortZ.
-- 
-- (** Of course, for that extraction to be meaningful, we would need
--     to prove that [sortZ] is a sorting algorithm. *)
-- 물론 추출 결과에 의미가 있으려면 [sortZ]가 정렬 알고리즘임을 증명해야 한다.
-- 
-- (** Other alternatives include:
-- 다른 선택지도 있다.
-- 
--     - Extract [nat] directly to OCaml [int].  But [int] is finite (2^63
--       in modern implementations), so there are theorems we could prove
--       in Coq that wouldn't hold in OCaml.
-- - [nat]를 OCaml의 [int]로 바로 추출한다. 하지만 [int]가 나타낼 수 있는 값은 유한하므로(현대
-- 구현에서 2^63개) Coq에서 증명한 정리가 OCaml에서는 성립하지 않을 수 있다.
-- 
--     - Use Coq's [Int63], which faithfully models 63-bit cyclic
--       arithmetic, and extract directly to OCaml [int]. But that's
--       painful.
-- - 63비트 순환 산술을 정확히 모델링하는 Coq의 [Int63]을 사용해 OCaml [int]로 곧바로 추출한다.
-- 다만 이 방식은 다루기가 까다롭다.
-- 
--     - Define and axiomatize our own lightweight abstract type of
--       naturals, but extract it to OCaml [int].  But, this is
--       dangerous! If our axioms are inconsistent, we can prove anything
--       at all. If they are not faithful to OCaml, our proofs will be
--       meaningless. *)
-- - 자연수를 표현하는 간단한 추상 타입과 공리를 직접 정의하고 OCaml [int]로 추출한다. 주의가
-- 필요하다. 공리에 모순이 있으면 무엇이든 증명할 수 있고, 공리가 OCaml의 동작과 맞지 않으면 증명이
-- 의미를 잃는다.
-- 
-- (* ################################################################# *)
-- (** * Lightweight Extraction to [int] *)
-- * 간단한 인터페이스로 [int]에 추출하기
-- 
-- (** We begin by positing a Coq type [int] that will be extracted to
--     OCaml's [int]: *)
-- 먼저 OCaml의 [int]로 추출할 Coq 타입 [int]가 있다고 하자.
-- 

-- Lean의 기계 정수와 그 수학적 해석으로 원문의 추상 정수 인터페이스를 구현한다.
abbrev MachineInt := Int64

-- Parameter int : Type.
-- `Int64`의 범위는 -2^63부터 2^63 - 1까지다. 값이 이 범위를 넘는
-- 덧셈에서는 `Int`의 덧셈과 달리 최솟값으로 돌아간다.
#eval (Int64.maxValue + 1).toInt

-- Extract Inlined Constant int => "int".
-- 
-- (** We'll abstract OCaml [int] to Coq [Z].  Every [int] does have a
--     representation as a [Z], though the other direction cannot
--     hold. *)
-- OCaml [int]의 의미를 Coq의 [Z]로 나타내자. 모든 [int]에는 대응하는 [Z]가 있지만 그 역은 성립하지
-- 않는다.
-- 

def absInt (n : MachineInt) : Int := n.toInt

-- Parameter Abs : int -> Z.

theorem absInt_inj (n m : MachineInt) (h : absInt n = absInt m) : n = m := by
  exact Int64.toInt_inj.mp h

-- Axiom Abs_inj: forall (n m : int), Abs n = Abs m -> n = m.
-- 
-- (** Nothing else is known so far about [int]. Let's add less-than
--     operators, which are extracted to OCaml's: *)
-- 아직 [int]에 대해 아는 사실은 이것이 전부다. OCaml의 비교 연산자로 추출할 작다 관계 연산자들을
-- 추가하자.
-- 

def ltb (x y : MachineInt) : Bool := decide (x < y)

-- Parameter ltb: int -> int -> bool.
-- Extract Inlined Constant ltb => "( < )".

theorem ltb_lt (x y : MachineInt) : ltb x y = true ↔ absInt x < absInt y := by
  simp [ltb, absInt, Int64.lt_iff_toInt_lt]

-- Axiom ltb_lt : forall (n m : int), ltb n m = true <-> Abs n < Abs m.
-- 

def leb (x y : MachineInt) : Bool := decide (x ≤ y)

-- Parameter leb: int -> int -> bool.
-- Extract Inlined Constant leb => "( <= )".

theorem leb_le (x y : MachineInt) : leb x y = true ↔ absInt x ≤ absInt y := by
  simp [leb, absInt, Int64.le_iff_toInt_le]

-- Axiom leb_le : forall (n m : int), leb n m = true <-> Abs n <= Abs m.
-- 
-- (** Those axioms are sound: OCaml's [<] and [<=] are consistent with
--     Coq's on any [int]. Note that we do not give extraction directives
--     for [Abs], [ltb_lt], or [leb_le].  They will not appear in
--     programs, only in proofs --which are not meant to be extracted. *)
-- 이 공리들은 타당하다. 모든 [int]에서 OCaml의 [<], [<=]는 Coq의 비교와 일치한다. [Abs], [ltb_lt],
-- [leb_le]에는 추출 지시문이 필요 없다. 추출 대상인 프로그램에는 나타나지 않고 증명에서만 쓰이기
-- 때문이다.
-- 
-- (** You could imagine doing the same thing we just did with [( + )], but
--     that would be wrong:
-- [( + )]에 대해서도 같은 일을 할 수 있을 듯하지만 다음 방식은 잘못이다.
-- 
--       Parameter ocaml_plus : int -> int -> int.
--       Extract Inlined Constant ocaml_plus => "( + )".
--       Axiom ocaml_plus_plus: forall a b c: int,
--         ocaml_plus a b = c <-> Abs a + Abs b = Abs c.
-- 
--     The first two lines are OK: there really is a [+] function in
--     OCaml, and its type really is [int -> int -> int].
-- 처음 두 줄은 괜찮다. OCaml에는 실제로 [+] 함수가 있고 타입도 [int -> int -> int]다.
-- 
--     But [ocaml_plus_plus] is unsound. From it, you could prove,
-- 그러나 [ocaml_plus_plus]는 타당하지 않다. 이 공리가 있으면 다음을 증명할 수 있다.
-- 
--       Abs max_int + Abs max_int = Abs (ocaml_plus max_int max_int)
-- 
--     which is not true in OCaml because of overflow.
-- OCaml에서는 오버플로가 일어나므로 이 등식이 성립하지 않는다.
-- 
-- *)
-- 
-- (** In [Perm] we proved several theorems showing that Boolean
--     operators were reflected in propositions.  Below, we do that
--     for [int] and [Z] comparisons. *)
-- [Perm]에서는 불리언 연산과 명제 사이의 반영 관계를 증명했다. 이제 [int]와 [Z]의 비교에 대해 같은
-- 작업을 한다.
-- 

def int_ltb_reflect (x y : MachineInt) : VFA.Perm.Reflect (absInt x < absInt y) (ltb x y) := by
  cases h : ltb x y with
  | true => exact .isTrue ((ltb_lt x y).mp h)
  | false => exact .isFalse (fun p => Bool.noConfusion (h.symm.trans ((ltb_lt x y).mpr p)))

-- Lemma int_ltb_reflect : forall x y, reflect (Abs x < Abs y) (ltb x y).
-- Proof.
--   intros x y.
--   apply iff_reflect. symmetry. apply ltb_lt.
-- Qed.
-- 

def int_leb_reflect (x y : MachineInt) : VFA.Perm.Reflect (absInt x ≤ absInt y) (leb x y) := by
  cases h : leb x y with
  | true => exact .isTrue ((leb_le x y).mp h)
  | false => exact .isFalse (fun p => Bool.noConfusion (h.symm.trans ((leb_le x y).mpr p)))

-- Lemma int_leb_reflect : forall x y, reflect (Abs x <= Abs y) (leb x y).
-- Proof.
--   intros x y.
--   apply iff_reflect. symmetry. apply leb_le.
-- Qed.
-- 

def Z_eqb_reflect (x y : Int) := VFA.Perm.reflect_decide (x = y)

-- Lemma Z_eqb_reflect : forall x y, reflect (x = y) (Z.eqb x y).
-- Proof.
--   intros x y.
--   apply iff_reflect. symmetry. apply Z.eqb_eq.
-- Qed.
-- 

def Z_ltb_reflect (x y : Int) := VFA.Perm.reflect_decide (x < y)

-- Lemma Z_ltb_reflect : forall x y, reflect (x < y) (Z.ltb x y).
-- Proof.
--   intros x y.
--   apply iff_reflect. symmetry. apply Z.ltb_lt.
-- Qed.
-- 

def Z_leb_reflect (x y : Int) := VFA.Perm.reflect_decide (x ≤ y)

-- Lemma Z_leb_reflect : forall x y, reflect (x <= y) (Z.leb x y).
-- Proof.
--   intros x y.
--   apply iff_reflect. symmetry. apply Z.leb_le.
-- Qed.
-- 

def Z_gtb_reflect (x y : Int) := VFA.Perm.reflect_decide (x > y)

-- Lemma Z_gtb_reflect : forall x y, reflect (x > y) (Z.gtb x y).
-- Proof.
--   intros x y.
--   apply iff_reflect. symmetry. rewrite Z.gtb_ltb. rewrite Z.gt_lt_iff. apply Z.ltb_lt.
-- Qed.
-- 

def Z_geb_reflect (x y : Int) := VFA.Perm.reflect_decide (x ≥ y)

-- Lemma Z_geb_reflect : forall x y, reflect (x >= y) (Z.geb x y).
-- Proof.
--   intros x y.
--   apply iff_reflect. symmetry. rewrite Z.geb_leb. rewrite Z.ge_le_iff. apply Z.leb_le.
-- Qed.
-- 
-- (** Now we upgrade [bdall] to work with [Z] and [int].  *)
-- 이제 [bdall]을 확장해 [Z]와 [int]에서도 사용할 수 있게 하자.
-- 
-- Hint Resolve
--      int_ltb_reflect int_leb_reflect
--      Z_eqb_reflect Z_ltb_reflect Z_leb_reflect Z_gtb_reflect Z_geb_reflect
--   : bdestruct.
-- 
-- `split`은 목표 안의 조건식을 나누고 각 가지에 조건의 참·거짓을 기록한다.
-- `leb_le`, `ltb_lt`를 사용하면 기계 정수의 비교를 수학적 정수의 부등식으로 바꾼다.
local macro "bdestruct_guard" : tactic => `(tactic| split)
local macro "bdall" : tactic =>
  `(tactic| (repeat' bdestruct_guard) <;> simp_all [ltb_lt, leb_le] <;> try omega)

example (x y : MachineInt) :
    (if leb x y then absInt x else absInt y) ≤ absInt y := by
  bdall

-- Ltac bdestruct_guard:=
--   match goal with
--   | |- context [ if Nat.eqb ?X ?Y then _ else _] => bdestruct (Nat.eqb X Y)
--   | |- context [ if Nat.ltb ?X ?Y then _ else _] => bdestruct (Nat.ltb X Y)
--   | |- context [ if Nat.leb ?X ?Y then _ else _] => bdestruct (Nat.leb X Y)
--   | |- context [ if Z.eqb ?X ?Y then _ else _] => bdestruct (Z.eqb X Y)
--   | |- context [ if Z.ltb ?X ?Y then _ else _] => bdestruct (Z.ltb X Y)
--   | |- context [ if Z.leb ?X ?Y then _ else _] => bdestruct (Z.leb X Y)
--   | |- context [ if Z.gtb ?X ?Y then _ else _] => bdestruct (Z.gtb X Y)
--   | |- context [ if Z.geb ?X ?Y then _ else _] => bdestruct (Z.geb X Y)
--   | |- context [ if ltb ?X ?Y then _ else _] => bdestruct (ltb X Y)
--   | |- context [ if leb ?X ?Y then _ else _] => bdestruct (leb X Y)
--   end.
-- 
-- Ltac bdall :=
--   repeat (simpl; bdestruct_guard; try lia; auto).
-- 
-- (* ################################################################# *)
-- (** * Insertion Sort, Extracted *)
-- * 삽입 정렬 추출하기
-- 
-- (** We're ready to state insertion sort with [int], and to extract it: *)
-- 이제 [int]를 사용하는 삽입 정렬을 정의하고 추출할 수 있다.
-- 

def ins_int (i : MachineInt) : List MachineInt → List MachineInt
  | [] => [i]
  | h :: t => if leb i h then i :: h :: t else h :: ins_int i t

-- Fixpoint ins_int (i : int) (l : list int) :=
--   match l with
--   | [] => [i]
--   | h :: t => if leb i h then i :: h :: t else h :: ins_int i t
--   end.
-- 

def sort_int : List MachineInt → List MachineInt
  | [] => []
  | h :: t => ins_int h (sort_int t)

-- Fixpoint sort_int (l : list int) : list int :=
--   match l with
--   | [] => []
--   | h :: t => ins_int h (sort_int t)
--   end.
-- 
#eval sort_int [3, -1, 4, -1, 5]

-- Recursive Extraction sort_int.
-- 
-- (** Again, for that extraction to be meaningful, we need to prove that
--     [sort_int] is a sorting algorithm.  We can do that with the same
--     techniques we used in [Sort].  In particular, [lia] works
--     with [Z], so we can enjoy automation without having to do any
--     unnecessary work axiomatizing and proving lemmas about [int]. *)
-- 여기서도 추출 결과에 의미가 있으려면 [sort_int]가 정렬 알고리즘임을 증명해야 한다. [Sort]에서
-- 사용한 증명 기법을 그대로 적용하면 된다. 특히 [lia]는 [Z]에서도 동작하므로 [int]에 대한 공리나
-- 보조정리를 불필요하게 늘리지 않고도 자동화의 도움을 받을 수 있다.
-- 

inductive Sorted : List MachineInt → Prop where
  | nil : Sorted []
  | one (x : MachineInt) : Sorted [x]
  | cons : absInt x ≤ absInt y → Sorted (y :: l) → Sorted (x :: y :: l)

-- Inductive sorted : list int -> Prop :=
-- | sorted_nil:
--     sorted []
-- | sorted_1: forall x,
--     sorted [x]
-- | sorted_cons: forall x y l,
--     Abs x <= Abs y -> sorted (y :: l) -> sorted (x :: y :: l).
-- 
-- Hint Constructors sorted : core.
-- 
-- (** **** Exercise: 3 stars, standard (sort_int_correct) *)
-- **** 연습문제: 별 3개, 표준 (sort_int_correct)
-- 
-- (** Prove the correctness of [sort_int] by adapting your solution to
--     [insertion_sort_correct] from [Sort]. Note that notations
--     such as [<=?] refer to [nat] comparisons, so you might need to
--     adjust those in your proof. *)
-- [Sort]의 [insertion_sort_correct] 풀이를 응용해 [sort_int]의 정확성을 증명하자. [<=?] 등의
-- 표기는 [nat] 비교를 뜻하므로 증명에서 알맞게 바꿔야 할 수 있다.
-- 

theorem sort_int_correct (al : List MachineInt) : al.Perm (sort_int al) ∧ Sorted (sort_int al) := by sorry

-- Theorem sort_int_correct : forall (al : list int),
--     Permutation al (sort_int al) /\ sorted (sort_int al).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Binary Search Trees, Extracted *)
-- * 이진 탐색 트리 추출하기
-- 
-- (** We can reimplement BSTs with [int] keys. *)
-- [int]를 키로 쓰는 이진 탐색 트리를 다시 구현할 수 있다.
-- 

abbrev Key := MachineInt

-- Definition key := int.
-- 

inductive Tree (V : Type) where
  | empty
  | node (l : Tree V) (k : Key) (v : V) (r : Tree V)

-- Inductive tree (V : Type) : Type :=
--   | E : tree V
--   | T : tree V -> key -> V -> tree V -> tree V.
-- 
#check @Tree.empty
#check @Tree.node

-- Arguments E {V}.
-- Arguments T {V}.
-- 

def empty_tree : Tree V := .empty

-- Definition empty_tree {V : Type} : tree V := E.
-- 

def lookup (fallback : V) (x : Key) : Tree V → V
  | .empty => fallback
  | .node l k v r =>
    if ltb x k then lookup fallback x l else if ltb k x then lookup fallback x r else v

-- Fixpoint lookup {V : Type} (default : V) (x : key) (t : tree V) : V :=
--   match t with
--   | E => default
--   | T l k v r => if ltb x k then lookup default x l
--                 else if ltb k x then lookup default x r
--                      else v
--   end.
-- 

def insert (x : Key) (v : V) : Tree V → Tree V
  | .empty => .node .empty x v .empty
  | .node l k w r =>
    if ltb x k then .node (insert x v l) k w r
    else if ltb k x then .node l k w (insert x v r)
    else .node l x v r

-- Fixpoint insert {V : Type} (x : key) (v : V) (t : tree V) : tree V :=
--   match t with
--   | E => T E x v E
--   | T l y v' r => if ltb x y then T (insert x v l) y v' r
--                  else if ltb y x then T l y v' (insert x v r)
--                       else T l x v r
--   end.
-- 

def elements_aux : Tree V → List (Key × V) → List (Key × V)
  | .empty, acc => acc
  | .node l k v r, acc => elements_aux l ((k,v) :: elements_aux r acc)

-- Fixpoint elements_aux {V : Type}
--          (t : tree V) (acc : list (key * V)) : list (key * V) :=
--   match t with
--   | E => acc
--   | T l k v r => elements_aux l ((k, v) :: elements_aux r acc)
--   end.
-- 

def elements (t : Tree V) := elements_aux t []

-- Definition elements {V : Type} (t : tree V) : list (key * V) :=
--   elements_aux t [].
-- 

theorem lookup_empty (fallback : V) (k : Key) : lookup fallback k empty_tree = fallback := rfl

-- Theorem lookup_empty : forall (V : Type) (default : V) (k : key),
--     lookup default k empty_tree = default.
-- Proof. auto. Qed.
-- 
-- (** **** Exercise: 1 star, standard (lookup_insert_eq) *)
-- **** 연습문제: 별 1개, 표준 (lookup_insert_eq)

theorem lookup_insert_eq (fallback : V) (t : Tree V) (k : Key) (v : V) :
    lookup fallback k (insert k v t) = v := by sorry

-- Theorem lookup_insert_eq :
--   forall (V : Type) (default : V) (t : tree V) (k : key) (v : V),
--     lookup default k (insert k v t) = v.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (lookup_insert_neq) *)
-- **** 연습문제: 별 2개, 표준 (lookup_insert_neq)

theorem lookup_insert_neq (fallback : V) (t : Tree V) (k k' : Key) (v : V) (h : k ≠ k') :
    lookup fallback k' (insert k v t) = lookup fallback k' t := by sorry

-- Theorem lookup_insert_neq :
--   forall (V : Type) (default : V) (t : tree V) (k k' : key) (v : V),
--     k <> k' -> lookup default k' (insert k v t) = lookup default k' t.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 4 stars, standard, optional (int_elements) *)
-- **** 연습문제: 별 4개, 표준, 선택 (int_elements)
-- 
/-! `int_elements`에서는 `Tree V`에 대한 술어를 정의하고
왼쪽의 키들은 `absInt k`보다 작고 오른쪽의 키들은 큰지 명시한다.
`(elements t).map Prod.fst`가 키 목록이다. 이 목록의 오름차순은
`List.Pairwise (fun x y : Key => absInt x < absInt y)`로 표현할 수 있다. -/

-- (** Port the definition of [BST] and re-prove the properties of
--     [elements] for [int]-keyed trees. Send us your solution so
--     we can include it! *)
-- [int] 키를 쓰는 트리에 맞게 [BST]의 정의를 옮기고 [elements]의 성질을 다시 증명하자. 풀이를 보내
-- 주면 책에 실을 수 있다.
-- 
-- (** [] *)
-- 
-- (** Now see the extraction in your IDE: *)
-- 이제 IDE에서 추출 결과를 살펴보자.
-- 
-- 트리의 타입 매개변수는 삽입하는 값에서 결정된다. `elements`는 키 순서대로
-- 순회한 `List (Key × V)`를 만들어 낸다.
#eval lookup "없음" 3 (insert 3 "셋" empty_tree)
#eval elements (insert 1 "하나" (insert 3 "셋" empty_tree))

-- Extract Inductive prod => "( * )"  [ "( , )" ]. (* extract pairs natively *)
-- 쌍을 대상 언어의 쌍 타입으로 추출한다.
-- Recursive Extraction empty_tree insert lookup elements.
-- 
-- (* ################################################################# *)
-- (** * Performance Tests *)
-- * 성능 측정
-- 
-- (** Let's measure the performance of BSTs.  First, we extract to
--     an OCaml file: *)
-- 이진 탐색 트리의 성능을 측정하자. 먼저 OCaml 파일로 추출한다.
-- 
-- 배포본의 `test_searchtree.ml`처럼 트리를 먼저 채운 다음 조회 구간만 측정한다.
-- 난수 키는 삽입과 조회에서 각각 새로 뽑으므로 조회 성공 횟수가 달라질 수 있다.
def benchmarkLookup (n : Nat) (keyAt : Nat → IO Key) : IO (Nat × Nat) := do
  let mut tree : Tree Nat := empty_tree
  for i in [:n] do
    tree := insert (← keyAt i) 1 tree
  let start ← IO.monoNanosNow
  let mut hits := 0
  for i in [:n] do
    if lookup 0 (← keyAt i) tree = 1 then
      hits := hits + 1
  let finish ← IO.monoNanosNow
  return (hits, finish - start)

def benchmarkRandom (n : Nat) : IO (Nat × Nat) :=
  benchmarkLookup n (fun _ => do return Int64.ofInt (Int.ofNat (← IO.rand 0 (n - 1))))

def benchmarkConsecutive (n : Nat) : IO (Nat × Nat) :=
  benchmarkLookup n (fun i => pure (Int64.ofInt (Int.ofNat i)))

/-! 원문의 세 입력은 `benchmarkRandom 1000000`, `benchmarkRandom 20000`,
`benchmarkConsecutive 20000`이다. 각 함수는 조회 성공 횟수와 경과 시간(ns)을 반환한다.
작은 입력으로 실행하려면 Lean 편집기에서 `#eval benchmarkConsecutive 100`을 사용한다. -/

-- Extraction "searchtree.ml" empty_tree insert lookup elements.
-- 
-- (** Second, in the same directory as this file ([Extract.v])
--     you will find the file [test_searchtree.ml]. You can
--     run it using the OCaml toplevel with these commands:
-- 다음으로 이 파일([Extract.v])과 같은 디렉터리에서 [test_searchtree.ml]을 찾자. OCaml 최상위
-- 대화형 환경에서 다음 명령을 실행하면 된다.
-- 
-- # #use "searchtree.ml";;
-- # #use "test_searchtree.ml";;
-- 
-- On a recent machine with a 2.9 GHz Intel Core i9 that prints:
-- 저자가 사용한 2.9 GHz Intel Core i9 컴퓨터에서는 다음과 같이 출력된다.
-- 
-- Insert and lookup 1000000 random integers in .889566 seconds.
-- Insert and lookup 20000 random integers in 0.009918 seconds.
-- Insert and lookup 20000 consecutive integers in 2.777335 seconds.
-- 무작위 정수 1000000개 삽입·조회에 .889566초, 무작위 정수 20000개에 0.009918초, 연속된 정수
-- 20000개에 2.777335초가 걸렸다.
-- 
-- That execution uses the bytecode interpreter.  The native compiler
-- will have better performance:
-- 이 결과는 바이트코드 인터프리터로 실행한 것이다. 네이티브 컴파일러로 빌드하면 더 빠르다.
-- 
-- $ ocamlopt -c searchtree.mli searchtree.ml
-- $ ocamlopt searchtree.cmx -open Searchtree test_searchtree.ml -o test_searchtree
-- $ ./test_searchtree
-- 
-- On the same machine that prints,
-- 같은 기기에서 실행한 결과다.
-- 
-- Insert and lookup 1000000 random integers in 0.488973 seconds.
-- Insert and lookup 20000 random integers in 0.003237 seconds.
-- Insert and lookup 20000 consecutive integers in 0.387535 seconds.
-- 무작위 정수 1000000개 삽입·조회에 0.488973초, 무작위 정수 20000개에 0.003237초, 연속된 정수
-- 20000개에 0.387535초가 걸렸다.
-- *)
-- 
-- (** Of course, the reason why the performance is so much worse with
--     consecutive integers is that BSTs exhibit worst-case performance
--     under that workload: linear time instead of logarithmic.  We need
--     balanced search trees to achieve logarithmic.  [Redblack]
--     will do that. *)
-- 연속된 정수에서 훨씬 느린 이유는 이 입력이 이진 탐색 트리의 최악의 경우를 만들기 때문이다. 연산
-- 시간이 로그 시간이 아니라 선형 시간이 된다. 로그 시간을 보장하려면 균형 탐색 트리가 필요하다.
-- [Redblack]에서 이를 다룬다.
-- 
-- (* 2026-08-24 09:43 *)

end VFA.Extract
