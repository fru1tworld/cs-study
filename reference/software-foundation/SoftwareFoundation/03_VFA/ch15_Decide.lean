import Std
import SoftwareFoundation.«03_VFA».ch02_Sort

namespace VFA.Decide

-- (** * Decide: Programming with Decision Procedures *)
-- * Decide: 결정 절차로 프로그래밍하기
-- 
-- Set Warnings "-notation-overridden,-parsing,-deprecated-hint-without-locality".
-- From VFA Require Import Perm.
-- 
-- (* ################################################################# *)
-- (** * Using [reflect] to characterize decision procedures *)
-- * [reflect]로 결정 절차 표현하기
-- 
-- (** Thus far in _Verified Functional Algorithms_ we have been using
-- 지금까지 《검증된 함수형 알고리즘》에서는 다음 두 가지를 사용했다.
--    - propositions ([Prop]) such as [a<b] (which is Notation for [lt a b])
-- - [a<b]와 같은 명제([Prop]). [a<b]는 [lt a b]의 표기다.
--    - booleans ([bool]) such as [a<?b] (which is Notation for [ltb a b]). *)
-- - [a<?b]와 같은 불리언([bool]). [a<?b]는 [ltb a b]의 표기다.
-- 
#check (fun x y : Nat => x < y)
#check (fun x y : Nat => decide (x < y))

-- Check Nat.lt.  (* : nat -> nat -> Prop *)
-- Check Nat.ltb.  (* : nat -> nat -> bool *)
-- 
-- (** The [Perm] chapter defined a tactic called [bdestruct] that
--     does case analysis on (x <? y) while giving you hypotheses (above
--     the line) of the form (x<y).   This tactic is built using the [reflect]
--     type and the [ltb_reflect] theorem. *)
-- [Perm]에서 정의한 전술 [bdestruct]는 (x <? y)로 경우를 나누면서 증명 상태의 구분선 위에 (x<y)
-- 형태의 가설을 추가한다. 이 전술의 기반은 [reflect] 타입과 [ltb_reflect] 정리다.
-- 
#print VFA.Perm.Reflect
#check VFA.Perm.ltb_reflect

-- Print reflect.
-- (* Inductive reflect (P : Prop) : bool -> Set :=
--     | ReflectT : P -> reflect P true
--     | ReflectF : ~ P -> reflect P false  *)
-- 
-- Check ltb_reflect.  (* : forall x y, reflect (x<y) (x <? y) *)
-- 
-- (** The name [reflect] for this type is a reference to _computational
--    reflection_,  a technique in logic.  One takes a logical formula, or
--    proposition, or predicate,  and designs a syntactic embedding of
--    this formula as an "object value" in the logic.  That is, _reflect_ the
--    formula back into the logic. Then one can design computations
--    expressible inside the logic that manipulate these syntactic object
--    values.  Finally, one proves that the computations make transformations
--    that are equivalent to derivations (or equivalences) in the logic.
-- [reflect]라는 이름은 논리학의 계산적 반영(computational reflection)에서 왔다. 먼저 논리식이나
-- 명제, 술어의 구문을 논리 체계 안에서 다룰 수 있는 값으로 표현한다. 식을 논리 체계 안으로 다시
-- 비추는 셈이다. 그러면 이 구문 값들을 다루는 계산도 같은 체계 안에서 정의할 수 있다. 마지막으로
-- 계산이 수행하는 변환이 논리 체계의 유도나 동치 변환에 대응함을 증명한다.
-- 
--    The first use of computational reflection was by Goedel, in 1931:
--    his syntactic embedding encoded formulas as natural numbers, a
--    "Goedel numbering."  The second and third uses of reflection were
--    by Church and Turing, in 1936: they encoded (respectively)
--    lambda-expressions and Turing machines.
-- 계산적 반영을 처음 사용한 사람은 1931년의 괴델이다. 괴델은 논리식을 자연수로 부호화했는데, 이를
-- ‘괴델 번호 매기기’라 한다. 이어 1936년에는 처치와 튜링이 각각 람다식과 튜링 기계를 부호화했다.
-- 
--    In Coq it is easy to do reflection, because the Calculus of Inductive
--    Constructions (CiC) has Inductive data types that can easily encode
--    syntax trees.  We could, for example, take some of our propositional
--    operators such as [and], [or], and make an [Inductive] type that is an
--    encoding of these, and build a computational reasoning system for
--    boolean satisfiability.
-- Coq의 귀납적 구성 계산(CiC)에서는 귀납적 자료형으로 구문 트리를 쉽게 표현할 수 있어 반영을
-- 사용하기 편하다. 예를 들어 [and], [or] 같은 명제 연산자를 나타내는 [Inductive] 타입을 정의하면
-- 불리언 식의 만족 가능성을 계산으로 추론하는 체계를 만들 수 있다.
-- 
--    But in this chapter I will show something much simpler.  When
--    reasoning about less-than comparisons on natural numbers, we have
--    the advantage that [nat] is already an inductive type; it is "pre-reflected,"
--    in some sense.  (The same for [Z], [list], [bool], etc.)  *)
-- 이 장에서 다룰 예는 훨씬 간단하다. 자연수의 대소 관계를 추론할 때는 [nat]가 이미 귀납적
-- 타입이어서 어떤 의미에서는 반영을 마친 상태로 시작한다. [Z], [list], [bool] 등도 마찬가지다.
-- 
-- (** Now, let's examine how [reflect] expresses the coherence between
--   [lt] and [ltb]. Suppose we have a value [v] whose type is
--   [reflect (3<7) (3<?7)].  What is [v]?  Either it is
-- [reflect]가 [lt]와 [ltb]의 일치를 어떻게 나타내는지 보자. 타입이 [reflect (3<7) (3<?7)]인 값 [v]가
-- 있다면, [v]는 다음 둘 중 하나다.
--   - ReflectT [P] (3<?7), where [P] is a proof of [3<7],  and [3<?7] is [true], or
-- - ReflectT [P] (3<?7). 여기서 [P]는 [3<7]의 증명이고 [3<?7]은 [true]다.
--   - ReflectF [Q] (3<?7), where [Q] is a proof of [~(3<7)], and [3<?7] is [false].
--   In the case of [3,7], we are well advised to use [ReflectT], because
--    (3<?7) cannot match the [false] required by [ReflectF]. *)
-- - ReflectF [Q] (3<?7). 여기서 [Q]는 [~(3<7)]의 증명이고 [3<?7]은 [false]다. 그러나 [3,7]을
-- 대입하면 (3<?7)이 [ReflectF]가 요구하는 [false]와 일치하지 않으므로 [ReflectT]를 써야 한다.
-- 
example : decide (3 < 7) = true := rfl

-- Goal (3<?7 = true). Proof. reflexivity. Qed.
-- 
-- (** So [v] cannot be [ReflectF Q (3<?7)] for any [Q], because that would
--    not type-check.  Now, the next question:  must there exist a value
--    of type [reflect (3<7) (3<?7)]  ?  The answer is yes; that is the
--    [ltb_reflect] theorem.  The result of [Check ltb_reflect], above, says that
--    for any [x,y], there does exist a value (ltb_reflect x y) whose type
--    is exactly [reflect (x<y)(x<?y)].     So let's look at that value!  That is,
--    examine what [H], and [P], and [Q] are equal to at "Case 1" and "Case 2": *)
-- 어떤 [Q]를 택하더라도 [ReflectF Q (3<?7)]은 타입 검사를 통과하지 못하므로 [v]가 될 수 없다.
-- 그렇다면 타입이 [reflect (3<7) (3<?7)]인 값은 반드시 존재할까? 그렇다. 바로 그 사실을 보장하는
-- 것이 [ltb_reflect]다. 앞의 [Check ltb_reflect] 결과를 보면 모든 [x,y]에 대해 (ltb_reflect x y)의
-- 타입이 정확히 [reflect (x<y)(x<?y)]다. 다음 두 경우에서 [H], [P], [Q]가 각각 무엇인지 살펴보자.
-- 

theorem three_less_seven_1 : 3 < 7 := by omega

-- Theorem three_less_seven_1: 3<7.
-- Proof.
-- assert (H := ltb_reflect 3 7).
-- remember (3<?7) as b.
-- destruct H as [P|Q] eqn:?.
-- * (* Case 1: H = ReflectT (3<7) P *)
-- apply P.
-- * (* Case 2: H = ReflectF (3<7) Q *)
-- compute in Heqb.
-- inversion Heqb.
-- Qed.
-- 
-- (** Here is another proof that uses [inversion] instead of [destruct].
--    The [ReflectF] case is eliminated automatically by [inversion]
--    because [3<?7] does not match [false]. *)
-- 이번에는 [destruct] 대신 [inversion]으로 증명한다. [3<?7]과 [false]가 일치하지 않으므로
-- [inversion]이 [ReflectF]인 경우를 자동으로 제거한다.
-- 

theorem three_less_seven_2 : 3 < 7 := by decide

-- Theorem three_less_seven_2: 3<7.
-- Proof.
-- assert (H := ltb_reflect 3 7).
-- inversion H as [P|Q].
-- apply P.
-- Qed.
-- 
-- (** The [reflect] inductive data type is a way of relating a _decision
--    procedure_ (a function from X to [bool]) with a predicate (a function
--    from X to [Prop]).   The convenience of [reflect], in the verification
--    of functional programs, is that we can do [destruct (ltb_reflect a b)],
--    which relates [a<?b] (in the program) to the [a<b] (in the proof).
--    That's just how the [bdestruct] tactic works; you can go back
--    to [Perm.v] and examine how it is implemented in the [Ltac]
--    tactic-definition language. *)
-- 귀납적 자료형 [reflect]는 결정 절차(X에서 [bool]로 가는 함수)와 술어(X에서 [Prop]으로 가는
-- 함수)를 연결한다. 덕분에 함수형 프로그램을 검증할 때 [destruct (ltb_reflect a b)]로 프로그램의
-- [a<?b]와 증명의 [a<b]를 연결할 수 있다. [bdestruct] 전술도 이렇게 동작한다. [Perm.v]로 돌아가
-- [Ltac]으로 작성한 정의를 살펴봐도 좋다.
-- 
-- (* ################################################################# *)
-- (** * Using [sumbool] to Characterize Decision Procedures *)
-- * [sumbool]로 결정 절차 표현하기
-- 
-- Module ScratchPad.
-- 
-- (** An alternate way to characterize decision procedures,
--    widely used in Coq, is via the inductive type [sumbool].
-- Coq에서는 귀납적 타입 [sumbool]로 결정 절차를 표현하는 방법도 널리 쓴다.
-- 
--    Suppose [Q]  is a proposition, that is, [Q: Prop].  We say [Q] is
--    _decidable_ if there is an algorithm for computing a proof of
--    [Q] or [~Q].  More generally, when [P] is a predicate (a function
--    from some type [T] to [Prop]), we say [P] is decidable when
--    [forall x:T, decidable(P)].
-- [Q]가 명제, 즉 [Q: Prop]이라고 하자. [Q] 또는 [~Q]의 증명을 계산하는 알고리즘이 있으면 [Q]는
-- 결정 가능하다고 한다. 더 일반적으로 [P]가 어떤 타입 [T]에서 [Prop]으로 가는 술어라면 모든
-- 입력에서 [P]의 참·거짓을 결정할 수 있을 때, 즉 [forall x:T, decidable(P)]일 때 [P]가 결정
-- 가능하다고 한다.
-- 
--    We represent this concept in Coq by an inductive datatype: *)
-- Coq에서는 다음 귀납적 자료형으로 이 개념을 표현한다.
-- 

inductive SumBool (a b : Prop) where
  | left : a → SumBool a b
  | right : b → SumBool a b

-- Inductive sumbool (A B : Prop) : Set :=
--  | left : A -> sumbool A B
--  | right : B -> sumbool A B.
-- 
-- (** Let's consider [sumbool] applied to two propositions: *)
-- 두 명제에 [sumbool]을 적용해 보자.
-- 

abbrev t1 := SumBool (3 < 7) (3 > 2)

-- Definition t1 := sumbool (3<7) (3>2).

theorem less37 : 3 < 7 := by decide

-- Lemma less37: 3<7. Proof. lia. Qed.

theorem greater23 : 3 > 2 := by decide

-- Lemma greater23: 3>2. Proof. lia. Qed.
-- 

def v1a : t1 := .left less37

-- Definition v1a: t1 := left (3<7) (3>2) less37.

def v1b : t1 := .right greater23

-- Definition v1b: t1 := right (3<7) (3>2) greater23.
-- 
-- (** A value of type [sumbool (3<7) (3>2)] is either one of:
-- [sumbool (3<7) (3>2)] 타입의 값은 다음 둘 중 하나다.
--   - [left] applied to a proof of (3<7), or
-- - (3<7)의 증명에 [left]를 적용한 값
--   - [right] applied to a proof of (3>2).   *)
-- - (3>2)의 증명에 [right]를 적용한 값
-- 
-- (** Now let's consider: *)
-- 이번에는 다음 경우를 보자.
-- 

abbrev t2 := SumBool (3 < 7) (2 > 3)

-- Definition t2 := sumbool (3<7) (2>3).

def v2a : t2 := .left less37

-- Definition v2a: t2 := left (3<7) (2>3) less37.
-- 
-- (** A value of type [sumbool (3<7) (2>3)] is either one of:
-- [sumbool (3<7) (2>3)] 타입의 값도 다음 둘 중 하나다.
--   - [left] applied to a proof of (3<7), or
-- - (3<7)의 증명에 [left]를 적용한 값
--   - [right] applied to a proof of (2>3).
--   But since there are no proofs of 2>3, only [left] values (such as [v2a])
--   exist.  That's OK. *)
-- - (2>3)의 증명에 [right]를 적용한 값. 하지만 2>3의 증명은 없으므로 실제로 존재하는 값은 [v2a]처럼
-- [left]로 만든 값뿐이다. 그래도 문제없다.
-- 
-- (** [sumbool] is in the Coq standard library, where there is [Notation]
--    for it:  the expression [ {A}+{B} ] means [sumbool A B]. *)
-- Coq 표준 라이브러리는 [sumbool]의 [Notation]을 제공한다. [ {A}+{B} ]는 [sumbool A B]를 뜻한다.
-- 
local infixr:30 " ⊕ₚ " => SumBool
#check (3 < 7) ⊕ₚ (3 > 2)

-- Notation "{ A } + { B }" := (sumbool A B) : type_scope.
-- 
-- (** A very common use of [sumbool] is on a proposition and its negation.
--    For example, *)
-- [sumbool]의 두 인자로 어떤 명제와 그 부정을 쓰는 경우가 많다. 예를 들어 다음 식을 보자.
-- 

abbrev t4 := ∀ a b : Nat, SumBool (a < b) (¬ a < b)

-- Definition t4 := forall a b, {a<b}+{~(a<b)}.
-- 
-- (** That expression, [forall a b, {a<b}+{~(a<b)}], says that for any
--  natural numbers [a] and [b], either [a<b] or [a>=b].  But it is _more_
--  than that!  Because [sumbool] is an Inductive type with two constructors
--  [left] and [right], then given the [{3<7}+{~(3<7)}] you can pattern-match
--  on it and learn _constructively_ which thing is true.  *)
-- [forall a b, {a<b}+{~(a<b)}]는 임의의 자연수 [a], [b]에 대해 [a<b] 또는 [a>=b]라는 뜻이다. 이
-- 식은 그보다 더 많은 정보를 준다. [sumbool]에는 두 생성자 [left], [right]가 있으므로
-- [{3<7}+{~(3<7)}]의 값에 패턴 매칭하면 어느 쪽이 참인지 구성적으로 알 수 있다.
-- 

def v3 : SumBool (3 < 7) (¬ 3 < 7) := .left less37

-- Definition v3: {3<7}+{~(3<7)} := left _ _ less37.
-- 

def is_3_less_7 : Bool := match v3 with
  | .left _ => true
  | .right _ => false

-- Definition is_3_less_7:  bool :=
--  match v3 with
--  | left _ _ _ => true
--  | right _ _ _ => false
--  end.
-- 
#eval is_3_less_7
#print t4

-- Eval compute in is_3_less_7. (* = true : bool *)
-- 
-- Print t4.  (* = forall a b : nat, {a < b} + {~ a < b} *)
-- 
-- (** Suppose there existed a value [lt_dec] of type [t4].  That would be a
--   _decision procedure_ for the less-than function on natural numbers.
--   For any nats [a] and [b], you could calculate [lt_dec a b], which would
--   be either [left ...] (if [a<b] was provable) or [right ...] (if [~(a<b)] was
--   provable).
-- [t4] 타입의 값 [lt_dec]가 있다면 자연수의 작다 관계를 판정하는 결정 절차가 된다. 임의의 자연수
-- [a], [b]를 받아 [lt_dec a b]를 계산하면 [a<b]를 증명할 수 있는 경우 [left ...], [~(a<b)]를
-- 증명할 수 있는 경우 [right ...]를 얻는다.
-- 
--   Let's go ahead and implement [lt_dec].  We can base it on the function
--   [ltb: nat -> nat -> bool] which calculates whether [a] is less than [b],
--   as a boolean.  We already have a theorem that this function on booleans
--   is related to the proposition [a<b]; that theorem is called [ltb_reflect]. *)
-- 이제 [lt_dec]를 구현하자. [a]가 [b]보다 작은지 계산해 불리언을 돌려주는 함수
-- [ltb: nat -> nat -> bool]을 이용하면 된다. 이 함수의 결과를 명제 [a<b]와 연결하는 정리가 바로
-- [ltb_reflect]다.
-- 
-- Check ltb_reflect.  (* : forall x y, reflect (x<y) (x<?y) *)
-- 
-- (** It's not too hard to use [ltb_reflect] to define [lt_dec] *)
-- [ltb_reflect]를 사용하면 [lt_dec]를 어렵지 않게 정의할 수 있다.
-- 
-- Definition lt_dec (a: nat) (b: nat) : {a<b}+{~(a<b)} :=
-- match ltb_reflect a b with
-- | ReflectT _ P => left (a < b) (~ a < b) P
-- | ReflectF _ Q => right (a < b) (~ a < b) Q
-- end.
-- 
-- (** Another, equivalent way to define [lt_dec] is to use
--      definition-by-tactic: *)
-- 전술로 [lt_dec]를 정의해도 같은 결과를 얻는다.
-- 

private def sumOfReflect {p : Prop} {b : Bool} : VFA.Perm.Reflect p b → SumBool p (¬ p)
  | .isTrue hp => .left hp
  | .isFalse hn => .right hn

private def sumOfReflectByCases {p : Prop} {b : Bool} (w : VFA.Perm.Reflect p b) :
    SumBool p (¬ p) := by
  cases w with
  | isTrue hp => exact .left hp
  | isFalse hn => exact .right hn

def lt_dec_sum (a b : Nat) : SumBool (a < b) (¬ a < b) :=
  sumOfReflect (VFA.Perm.ltb_reflect a b)

def lt_dec' (a b : Nat) : SumBool (a < b) (¬ a < b) :=
  sumOfReflectByCases (VFA.Perm.ltb_reflect a b)

-- Definition lt_dec' (a: nat) (b: nat) : {a<b}+{~(a<b)}.
--   destruct (ltb_reflect a b) as [P|Q]. left. apply P.  right. apply Q.
-- Defined.
-- 
#print lt_dec_sum
#print lt_dec'

-- Print lt_dec.
-- Print lt_dec'.
-- 

theorem lt_dec_equivalent (a b : Nat) : lt_dec_sum a b = lt_dec' a b := by
  have same {p : Prop} {b : Bool} (w : VFA.Perm.Reflect p b) :
      sumOfReflect w = sumOfReflectByCases w := by cases w <;> rfl
  exact same (VFA.Perm.ltb_reflect a b)

-- Theorem lt_dec_equivalent: forall a b, lt_dec a b = lt_dec' a b.
-- Proof.
-- intros.
-- unfold lt_dec, lt_dec'.
-- reflexivity.
-- Qed.
-- 
-- (** Warning: these definitions of [lt_dec] are not as nice as the
--   definition in the Coq standard library, because these are not
--   fully computable.  See the discussion below. *)
-- 여기서 정의한 [lt_dec]는 완전히 계산할 수 없다는 점에서 Coq 표준 라이브러리의 정의와 차이가
-- 있다. 이유는 아래에서 살펴본다.
-- 
-- End ScratchPad.
-- 
-- (* ================================================================= *)
-- (** ** [sumbool] in the Coq Standard Library *)
-- ** Coq 표준 라이브러리의 [sumbool]
-- 
-- Module ScratchPad2.
-- Locate sumbool. (* Coq.Init.Specif.sumbool *)
#print SumBool
#print Decidable

-- Print sumbool.
-- 
-- (** The output of [Print sumbool] explains that the first two arguments
--    of [left] and [right] are implicit.  We use them as follows (notice that
--    [left] has only one explicit argument [P]:  *)
-- [Print sumbool]의 출력을 보면 [left]와 [right]의 처음 두 인자가 암묵적이다. 따라서 다음처럼 쓸
-- 수 있다. [left]에 명시적으로 넘기는 인자는 [P] 하나뿐이다.
-- 

def lt_dec (a b : Nat) : Decidable (a < b) := inferInstance

-- Definition lt_dec (a: nat) (b: nat) : {a<b}+{~(a<b)} :=
-- match ltb_reflect a b with
-- | ReflectT _ P => left P
-- | ReflectF _ Q => right Q
-- end.
-- 

def le_dec (a b : Nat) : Decidable (a ≤ b) := inferInstance

-- Definition le_dec (a: nat) (b: nat) : {a<=b}+{~(a<=b)} :=
-- match leb_reflect a b with
-- | ReflectT _ P => left P
-- | ReflectF _ Q => right Q
-- end.
-- 
-- (** Now, let's use [le_dec] directly in the implementation of insertion
--    sort, without mentioning [ltb] at all. *)
-- 이제 [ltb]를 따로 쓰지 않고 [le_dec]를 직접 사용해 삽입 정렬을 구현하자.
-- 

def insert (x : Nat) : List Nat → List Nat
  | [] => [x]
  | h :: t => @ite _ (x ≤ h) (le_dec x h) (x :: h :: t) (h :: insert x t)

-- Fixpoint insert (x:nat) (l: list nat) :=
--   match l with
--   | nil => x::nil
--   | h::t => if le_dec x h then x::h::t else h :: insert x t
--  end.
-- 

def sort : List Nat → List Nat
  | [] => []
  | h :: t => insert h (sort t)

-- Fixpoint sort (l: list nat) : list nat :=
--   match l with
--   | nil => nil
--   | h::t => insert h (sort t)
-- end.
-- 

abbrev Sorted := VFA.Sort.Sorted

-- Inductive sorted: list nat -> Prop :=
-- | sorted_nil:
--     sorted nil
-- | sorted_1: forall x,
--     sorted (x::nil)
-- | sorted_cons: forall x y l,
--    x <= y -> sorted (y::l) -> sorted (x::y::l).
-- 
-- (** **** Exercise: 2 stars, standard (insert_sorted_le_dec) *)
-- **** 연습문제: 별 2개, 표준 (insert_sorted_le_dec)

theorem insert_sorted (a : Nat) (l : List Nat) : Sorted l → Sorted (insert a l) := by sorry

-- Lemma insert_sorted:
--   forall a l, sorted l -> sorted (insert a l).
-- Proof.
--   intros a l H.
--   induction H.
--   - constructor.
--   - unfold insert.
--     destruct (le_dec a x) as [ Hle | Hgt].
-- 
--    (** Look at the proof state now.  In the first subgoal, we have
--       above the line, [Hle: a <= x].  In the second subgoal, we have
--       [Hgt: ~ (a < x)].  These are put there automatically by the
--       [destruct (le_dec a x)].  Now, the rest of the proof can proceed
--       as it did in [Sort.v], but using [destruct (le_dec _ _)] instead of
--       [bdestruct (_ <=? _)]. *)
-- 현재 증명 상태를 살펴보자. 첫 번째 하위 목표에는 구분선 위에 [Hle: a <= x]가 있고, 두 번째 하위
-- 목표에는 [Hgt: ~ (a < x)]가 있다. [destruct (le_dec a x)]가 자동으로 만든 가설들이다. 이제
-- [Sort.v]에서와 같은 방식으로 증명을 이어가되 [bdestruct (_ <=? _)] 자리에
-- [destruct (le_dec _ _)]를 사용하자.
-- 
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Decidability and Computability *)
-- * 결정 가능성과 계산 가능성
-- 
-- (** Before studying the rest of this chapter, it is helpful to study the
--    [ProofObjects] chapter of _Software Foundations volume 1_ if you
--    have not done so already.
-- 아직 《Software Foundations》 1권의 [ProofObjects]를 공부하지 않았다면 나머지 내용을 읽기 전에
-- 그 장을 살펴보면 좋다.
-- 
--    A predicate [P: T->Prop] is _decidable_ if there is a computable
--    function [f: T->bool] such that, forall [x:T], [f x = true <-> P x].
--    The second and most famous example of an _undecidable_ predicate
--    is the Halting Problem (Turing, 1936): [T] is the type of Turing-machine
--    descriptions, and [P(x)] is, Turing machine [x] halts.  The first, and not
--    as famous, example is due to Church, 1936 (six months earlier): test
--    whether a lambda-expression has a normal form.  In 1936-37, as a
--    first-year PhD student before beginning his PhD thesis work, Turing
--    proved these two problems are equivalent.
-- 술어 [P: T->Prop]에 대해 계산 가능한 함수 [f: T->bool]가 존재하고 모든 [x:T]에서
-- [f x = true <-> P x]이면 [P]는 결정 가능하다. 결정 불가능한 술어의 두 번째이자 가장 유명한 예는
-- 튜링의 정지 문제(1936년)다. 이때 [T]는 튜링 기계의 기술을 담은 타입이고, [P(x)]는 튜링 기계 [x]가
-- 정지한다는 명제다. 첫 번째 예는 그보다 6개월 앞서 처치가 발표한 것으로, 람다식이 정규형을 갖는지
-- 판정하는 문제다. 1936~37년 박사 과정 첫해에 튜링은 학위 논문에 착수하기 전 두 문제가 동치임을
-- 증명했다.
-- 
--    Classical logic contains the axiom [forall P, P \/ ~P].  This is not provable
--    in core Coq, that is, in the bare Calculus of Inductive Constructions.  But
--    its negation is not provable either.   You could add this axiom to Coq
--    and the system would still be consistent (i.e., no way to prove [False]).
-- 고전 논리는 공리 [forall P, P \/ ~P]를 포함한다. Coq의 핵심인 순수한 귀납적 구성 계산에서는 이
-- 공리를 증명할 수 없지만 그 부정도 증명할 수 없다. 따라서 Coq에 이 공리를 추가해도 체계는
-- 일관된다. 즉, [False]를 증명할 수 없다.
-- 
--    But [P \/ ~P] is a weaker statement than [ {P}+{~P} ], that is,
--    [sumbool P (~P)].  From [ {P}+{~P} ] you can actually _calculate_ or
--    [compute] either [left (x:P)] or [right(y: ~P)].     From [P \/ ~P] you cannot
--    [compute] whether [P] is true.  Yes, you can [destruct] it in a proof,
--    but not in a calculation.
-- 하지만 [P \/ ~P]는 [ {P}+{~P} ], 즉 [sumbool P (~P)]보다 약하다. [ {P}+{~P} ]에서는 실제로
-- [left (x:P)]나 [right(y: ~P)]를 계산할 수 있지만 [P \/ ~P]로는 [P]가 참인지 계산([compute])할 수
-- 없다. 증명 안에서 [destruct]로 경우를 나누는 것과 값의 계산에 사용하는 것은 다르다.
-- 
--    For most purposes its unnecessary to add the axiom [P \/ ~P] to Coq,
--    because for specific predicates there's a specific way to prove [P \/ ~P]
--    as a theorem.  For example,  less-than on natural numbers is decidable,
--    and the existence of [ltb_reflect] or [lt_dec] (as a theorem, not as an axiom)
--    is a demonstration of that.
-- 대개는 [P \/ ~P]를 Coq의 공리로 추가할 필요가 없다. 개별 술어에는 [P \/ ~P]를 정리로 증명하는
-- 구체적인 방법이 있기 때문이다. 예컨대 자연수의 작다 관계는 결정 가능하고, 공리 없이 증명한
-- [ltb_reflect]나 [lt_dec]가 그 사실을 보여 준다.
-- 
--    Furthermore, in this "book" we are interested in _algorithms_.  An axiom
--    [P \/ ~P] does not give us an algorithm to compute whether P is true.  As
--    you saw in the definition of [insert] above, we can use [lt_dec] not only as
--    a theorem that either [3<7] or [~(3<7)], we can use it as a function to
--    compute whether [3<7].  In Coq, you can't compute with axioms!
--    Let's try it: *)
-- 이 책의 관심사는 알고리즘이다. 공리 [P \/ ~P]만으로는 P가 참인지 판정하는 알고리즘을 얻을 수
-- 없다. 반면 앞의 [insert]에서 본 [lt_dec]는 [3<7] 또는 [~(3<7)]이라는 정리이면서 [3<7]인지
-- 계산하는 함수이기도 하다. Coq에서 공리로 계산하려 하면 어떻게 되는지 직접 보자.
-- 

theorem lt_dec_axiom_1 (i j : Nat) : i < j ∨ ¬ i < j := Classical.em _

-- Axiom lt_dec_axiom_1:  forall i j: nat, i<j \/ ~(i<j).
-- 
-- (** Now, can we use this axiom to compute with?  *)
-- 이 공리로 계산할 수 있을까?
-- 
-- (* Uncomment and try this:
-- 주석을 풀고 실행해 보자.
-- Definition max (i j: nat) : nat :=
--    if lt_dec_axiom_1 i j then j else i.
-- *)
-- 
-- (** That doesn't work, because an [if] statement requires an [Inductive]
--   data type with exactly two constructors; but [lt_dec_axiom_1 i j] has
--   type [i<j \/ ~(i<j)],  which is not Inductive.  But let's try a different axiom: *)
-- 이 정의는 동작하지 않는다. [if]에는 생성자가 정확히 두 개인, 계산에 쓸 수 있는 [Inductive]
-- 자료형이 필요하다. 그런데 [lt_dec_axiom_1 i j]의 타입 [i<j \/ ~(i<j)]은 그런 자료형이 아니다.
-- 다른 공리를 써 보자.
-- 

opaque lt_dec_axiom_2 (i j : Nat) : Decidable (i < j) := inferInstance

-- Axiom lt_dec_axiom_2:  forall i j: nat, {i<j} + {~(i<j)}.
-- 

def max_with_axiom (i j : Nat) := @ite Nat (i < j) (lt_dec_axiom_2 i j) j i

-- Definition max_with_axiom (i j: nat) : nat :=
--    if lt_dec_axiom_2 i j then j else i.
-- 
-- (** This typechecks, because [lt_dec_axiom_2 i j]  belongs to type
--      [sumbool (i<j) (~(i<j))]   (also written [ {i<j} + {~(i<j)} ]), which does have
--      two constructors.
-- 이번에는 타입 검사를 통과한다. [lt_dec_axiom_2 i j]의 타입은 [sumbool (i<j) (~(i<j))], 즉
-- [ {i<j} + {~(i<j)} ]이고 이 타입에는 두 생성자가 있다.
-- 
--      Now, let's use this function: *)
-- 이제 이 함수를 사용해 보자.
-- 
-- `#reduce`로 환원하면 불투명한 결정 절차에서 멈춘다. 아래의 등식 증명에서는
-- 그 결정 절차의 두 생성자를 분석해 모순인 가지를 제거한다.
#reduce max_with_axiom 3 7

-- Eval compute in max_with_axiom 3 7.
--   (*  = if lt_dec_axiom_2 3 7 then 7 else 3
--      : nat *)
-- 
-- (** This [compute] didn't compute very much!  Let's try to evaluate it
--     using [unfold]: *)
-- [compute]를 실행해도 계산이 거의 진행되지 않았다. [unfold]로 정의를 펼쳐 보자.
-- 

theorem prove_with_max_axiom : max_with_axiom 3 7 = 7 := by
  unfold max_with_axiom
  cases lt_dec_axiom_2 3 7 with
  | isTrue h => rfl
  | isFalse h => exact False.elim (h (by decide))

-- Lemma prove_with_max_axiom:   max_with_axiom 3 7 = 7.
-- Proof.
-- unfold max_with_axiom.
-- try reflexivity.  (* does not do anything, reflexivity fails *)
-- 아무 변화가 없다. reflexivity가 실패한다.
-- (* uncomment this line and try it:
-- 이 줄의 주석을 풀고 실행해 보자.
--    unfold lt_dec_axiom_2.
-- *)
-- destruct (lt_dec_axiom_2 3 7).
-- reflexivity.
-- contradiction n. lia.
-- Qed.
-- 
-- (** It is dangerous to add Axioms to Coq: if you add one that's inconsistent,
--    then it leads to the ability to prove [False].  While that's a convenient way
--    to get a lot of things proved, it's unsound; the proofs are useless.
-- Coq에 공리를 추가할 때는 주의해야 한다. 기존 체계와 모순되는 공리를 추가하면 [False]를 증명할 수
-- 있고, 그러면 어떤 명제든 증명할 수 있다. 그런 증명에는 의미가 없다.
-- 
--    The Axioms above, [lt_dec_axiom_1] and [lt_dec_axiom_2], are safe enough:
--    they are consistent.  But they don't help in computation.  Axioms are not
--    useful here. *)
-- 위의 두 공리 [lt_dec_axiom_1]과 [lt_dec_axiom_2] 자체는 일관성이 있다. 하지만 우리가 원하는
-- 계산에는 도움이 되지 않는다.
-- 
-- End ScratchPad2.
-- 
-- (* ################################################################# *)
-- (** * Opacity of [Qed] *)
-- * [Qed]로 끝낸 증명의 불투명성
-- 
-- (** This lemma [prove_with_max_axiom] turned out to be _provable_, but the proof
--     could not go by _computation_.  In contrast, let's use [lt_dec], which was built
--     without any axioms: *)
-- [prove_with_max_axiom]은 증명할 수 있었지만 계산만으로는 증명할 수 없었다. 이번에는 공리를
-- 추가하지 않고 만든 [lt_dec]를 써 보자.
-- 
-- 결정 절차의 계산을 살펴보려면 `@ite`의 인스턴스 인자에 `lt_dec`를 넘긴다.
example : @ite Nat (3 < 7) (lt_dec 3 7) 7 3 = 7 := rfl

-- Lemma compute_with_lt_dec:  (if ScratchPad2.lt_dec 3 7 then 7 else 3) = 7.
-- Proof.
-- compute.
-- (* uncomment this line and try it:
-- 이 줄의 주석을 풀고 실행해 보자.
--    unfold ltb_reflect.
-- *)
-- Abort.
-- 
-- (** Unfortunately, even though [ltb_reflect] was proved without any axioms, it
--     is an _opaque theorem_  (proved with [Qed] instead of with [Defined]), and
--     one cannot compute with opaque theorems.  Not only that, but it is proved with
--     other opaque theorems such as [iff_sym] and [Nat.ltb_lt].  If we want to
--     compute with an implementation of [lt_dec] built from [ltb_reflect], then
--     we will have to rebuild [ltb_reflect] without using [Qed] anywhere, only [Defined].
-- [ltb_reflect]는 공리 없이 증명했지만 [Defined] 대신 [Qed]로 끝낸 불투명한 정리라서 그 증명으로
-- 계산을 진행할 수 없다. 게다가 [iff_sym], [Nat.ltb_lt] 같은 다른 불투명한 정리에도 의존한다.
-- [ltb_reflect]로 만든 [lt_dec]를 계산하려면 증명 전체에서 [Qed] 대신 [Defined]만 쓰도록
-- [ltb_reflect]를 다시 만들어야 한다.
-- 
--     Instead, let's use the version of [lt_dec] from the Coq standard library,
--     which _is_ carefully built without any opaque ([Qed]) theorems.
-- 여기서는 Coq 표준 라이브러리의 [lt_dec]를 쓰자. 이 버전은 불투명한 정리([Qed])에 의존하지 않도록
-- 신중히 만들었다.
-- *)
-- 

theorem compute_with_StdLib_lt_dec : (if 3 < 7 then 7 else 3) = 7 := rfl

-- Lemma compute_with_StdLib_lt_dec:  (if lt_dec 3 7 then 7 else 3) = 7.
-- Proof.
-- compute.
-- reflexivity.
-- Qed.
-- 
-- (** The Coq standard library has many decidability theorems.  You can
--    examine them by doing the following [Search] command. The results
--    shown here are only for the subset of the library that's currently
--    imported (by the [Import] commands above); there's even more out there. *)
-- Coq 표준 라이브러리에는 결정 가능성에 관한 정리가 많다. 다음 [Search] 명령으로 찾아보자. 여기
-- 출력되는 것은 위의 [Import] 명령으로 불러온 라이브러리 안의 결과뿐이다. 다른 라이브러리에는 더
-- 많은 정리가 있다.
-- 
#synth Decidable (3 < 7)
#synth Decidable ([1, 2] = [2, 1])

-- Search ({_}+{~_}).
-- (*
-- reflect_dec: forall (P : Prop) (b : bool), reflect P b -> {P} + {~ P}
-- lt_dec: forall n m : nat, {n < m} + {~ n < m}
-- list_eq_dec:
--   forall A : Type,
--   (forall x y : A, {x = y} + {x <> y}) ->
--   forall l l' : list A, {l = l'} + {l <> l'}
-- le_dec: forall n m : nat, {n <= m} + {~ n <= m}
-- in_dec:
--   forall A : Type,
--   (forall x y : A, {x = y} + {x <> y}) ->
--   forall (a : A) (l : list A), {In a l} + {~ In a l}
-- gt_dec: forall n m : nat, {n > m} + {~ n > m}
-- ge_dec: forall n m : nat, {n >= m} + {~ n >= m}
-- eq_nat_decide: forall n m : nat, {eq_nat n m} + {~ eq_nat n m}
-- eq_nat_dec: forall n m : nat, {n = m} + {n <> m}
-- bool_dec: forall b1 b2 : bool, {b1 = b2} + {b1 <> b2}
-- Zodd_dec: forall n : Z, {Zodd n} + {~ Zodd n}
-- Zeven_dec: forall n : Z, {Zeven n} + {~ Zeven n}
-- Z_zerop: forall x : Z, {x = 0%Z} + {x <> 0%Z}
-- Z_lt_dec: forall x y : Z, {(x < y)%Z} + {~ (x < y)%Z}
-- Z_le_dec: forall x y : Z, {(x <= y)%Z} + {~ (x <= y)%Z}
-- Z_gt_dec: forall x y : Z, {(x > y)%Z} + {~ (x > y)%Z}
-- Z_ge_dec: forall x y : Z, {(x >= y)%Z} + {~ (x >= y)%Z}
-- *)
-- 
-- (** The type of [list_eq_dec] is worth looking at.  It says that if you
--      have  a decidable equality for an element type [A], then
--     [list_eq_dec] calculates for you a decidable equality for type [list A].
--     Try it out: *)
-- [list_eq_dec]의 타입을 살펴보자. 원소 타입 [A]에서 두 값이 같은지 결정할 수 있으면 [list_eq_dec]는
-- [list A]에서도 두 값이 같은지 결정해 준다. 직접 실행해 보자.
-- 

def list_nat_eq_dec (al bl : List Nat) : Decidable (al = bl) := inferInstance

-- Definition list_nat_eq_dec:
--     (forall al bl : list nat, {al=bl}+{al<>bl}) :=
--   list_eq_dec eq_nat_dec.
-- 
#eval @decide _ (list_nat_eq_dec [1, 3, 4] [1, 4, 3])
#eval @decide _ (list_nat_eq_dec [1, 3, 4] [1, 3, 4])

-- Eval compute in if list_nat_eq_dec [1;3;4] [1;4;3] then true else false.
--  (* = false : bool *)
-- 
-- Eval compute in if list_nat_eq_dec [1;3;4] [1;3;4] then true else false.
--  (* = true : bool *)
-- 
-- (** **** Exercise: 2 stars, standard (list_nat_in)
-- **** 연습문제: 별 2개, 표준 (list_nat_in)
-- 
--     Use [in_dec] to build this function. *)
-- [in_dec]를 사용해 이 함수를 작성하자.
-- 

def list_nat_in (i : Nat) (al : List Nat) : Decidable (i ∈ al) := by sorry

-- Definition list_nat_in: forall (i: nat) (al: list nat), {In i al}+{~ In i al}
--  (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 

example : @decide _ (list_nat_in 4 [3,1,4,1,5,9,2,6]) = true := by sorry

-- Example in_4_pi:  (if list_nat_in 4  [3;1;4;1;5;9;2;6] then true else false) = true.
-- Proof.
-- simpl.
-- (* reflexivity. *)
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** In general, beyond [list_eq_dec] and [in_dec], one can construct a
--      whole programmable calculus of decidability, using the
--      programs-as-proof  language of Coq.  But is it a good idea?  Read on! *)
-- [list_eq_dec]와 [in_dec]를 넘어, Coq에서 증명을 프로그램으로 작성하는 방식을 이용하면 여러 결정
-- 절차를 조합하는 계산 체계 전체를 만들 수 있다. 이것이 좋은 선택인지는 다음 절에서 살펴보자.
-- 
-- (* ################################################################# *)
-- (** * Advantages and Disadvantages of [reflect] Versus [sumbool] *)
-- * [reflect]와 [sumbool]의 장단점
-- 
-- (** I have shown two ways to program decision procedures in Coq,
--     one using [reflect] and the other using [{_}+{~_}], i.e., [sumbool].
-- Coq에서 결정 절차를 프로그래밍하는 두 가지 방법을 살펴봤다. 하나는 [reflect]를, 다른 하나는
-- [{_}+{~_}], 즉 [sumbool]을 사용한다.
-- 
--    - With [sumbool], you define _two_ things: the operator in [Prop]
--       such as [lt: nat -> nat -> Prop] and the decidability "theorem"
--       in [sumbool], such as [lt_dec: forall i j, {lt i j}+{~ lt i j}].  I say
--       "theorem" in quotes because it's not _just_ a theorem, it's also
--       a (nonopaque) computable function.
-- - [sumbool]을 쓰면 두 가지를 정의한다. 하나는 [lt: nat -> nat -> Prop]처럼 [Prop]을 반환하는
-- 연산자이고, 다른 하나는 [lt_dec: forall i j, {lt i j}+{~ lt i j}]처럼 [sumbool]로 결정 가능성을
-- 나타내는 ‘정리’다. 따옴표를 붙인 이유는 그 정리가 불투명하지 않아 계산 가능한 함수이기도 하기
-- 때문이다.
-- 
--    - With [reflect], you define _three_ things:  the operator in [Prop],
--       the operator in [bool] (such as [ltb: nat -> nat -> bool], and the
--       theorem that relates them (such as [ltb_reflect]).
-- - [reflect]를 쓰면 세 가지를 정의한다. [Prop]을 반환하는 연산자, [ltb: nat -> nat -> bool]처럼
-- [bool]을 반환하는 연산자, 그리고 둘을 연결하는 [ltb_reflect] 같은 정리다.
-- 
--    Defining three things seems like more work than defining two.
--    But it may be easier and more efficient.  Programming in [bool],
--    you may have more control over how your functions are implemented,
--    you will have fewer difficult uses of dependent types, and you
--    will run into fewer difficulties with opaque theorems.
-- 세 가지를 정의하는 쪽이 두 가지보다 손이 많이 갈 듯하지만 오히려 더 쉽고 효율적일 수 있다.
-- [bool]로 프로그래밍하면 함수의 구현 방식을 직접 제어하기 좋고, 의존 타입 때문에 정의가
-- 복잡해지거나 증명의 불투명성이 문제를 일으키는 경우도 줄어든다.
-- 
--    However, among Coq programmers, [sumbool] seems to be more
--    widely used, and it seems to have better support in the Coq standard
--    library.  So you may encounter it, and it is worth understanding what
--    it does.   Either of these two methods is a reasonable way of programming
--    with proof.  *)
-- 한편 Coq 사용자들 사이에서는 [sumbool]을 더 널리 쓰는 듯하고 표준 라이브러리의 지원도 더 충실해
-- 보인다. 다른 코드에서 마주칠 수 있으니 어떻게 동작하는지 알아 두면 좋다. 증명을 곁들인
-- 프로그램을 작성할 때는 두 방법 모두 타당한 선택이다.
-- 
-- (* 2026-08-24 09:43 *)

end VFA.Decide
