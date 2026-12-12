import SoftwareFoundation.«01_LF».ch09_ProofObjects

namespace LF.IndPrinciples

-- (** * IndPrinciples: Induction Principles *)
-- * IndPrinciples: 귀납 원리
--
-- (** Every time we declare a new [Inductive] datatype, Rocq
--     automatically generates an _induction principle_ for this type.
--     This induction principle is a theorem like any other: If [t] is
--     defined inductively, the corresponding induction principle is
--     called [t_ind]. *)
-- [Inductive]로 새 자료형을 선언할 때마다 Rocq는 해당 타입의 _귀납 원리_를 자동으로 생성한다. 귀납
-- 원리도 다른 정리와 같은 정리다. 귀납적으로 정의한 타입이 [t]라면 그 귀납 원리의 이름은 [t_ind]다.
--
-- Set Warnings "-notation-overridden".
-- From LF Require Export ProofObjects.
--
-- (* ################################################################# *)
-- (** * Basics *)
-- * 기초
--
-- (** Here is the induction principle for natural numbers: *)
-- 자연수의 귀납 원리는 다음과 같다.
--
-- Check nat_ind :
--   forall P : nat -> Prop,
--     P 0 ->
--     (forall n : nat, P n -> P (S n)) ->
--     forall n : nat, P n.
--
-- (** In English: Suppose [P] is a property of natural numbers (that is,
--       [P n] is a [Prop] for every [n]). To show that [P n] holds of all
--       [n], it suffices to show:
-- 말로 풀면 이렇다. [P]가 자연수의 성질이라고 하자. 즉 모든 [n]에서 [P n]은 [Prop]이다. 모든 [n]에서
-- [P n]이 성립함을 보이려면 다음 두 가지를 보이면 된다.
--
--       - [P] holds of [0]
-- - [0]에서 [P]가 성립한다.
--       - for any [n], if [P] holds of [n], then [P] holds of [S n]. *)
-- - 임의의 [n]에 대해, [n]에서 [P]가 성립하면 [S n]에서도 [P]가 성립한다.
--

#check @Nat.rec
-- Lean의 귀납 원리는 결론의 타입을 motive라는 인수로 받는다.
#check (fun (P : Nat → Prop) (z : P 0) (step : ∀ n, P n → P (n+1)) =>
  (Nat.rec (motive := P) z step : ∀ n, P n))

-- (** The [induction] tactic is a straightforward wrapper that, at its
--     core, simply performs [apply t_ind].  To see this more clearly,
--     let's experiment with directly using [apply nat_ind], instead of
--     the [induction] tactic, to carry out some proofs.  Here, for
--     example, is an alternate proof of a theorem that we saw in the
--     [Induction] chapter. *)
-- [induction] 전술의 핵심은 [apply t_ind]다. 이를 확인하기 위해 [induction] 대신 [apply nat_ind]를
-- 직접 써서 몇 가지 증명을 해 보자. 다음은 [Induction] 장에서 본 정리를 이 방식으로 다시 증명한
-- 예다.
--
-- Theorem mul_0_r' : forall n:nat,
--   n * 0 = 0.
-- Proof.
--   apply nat_ind.
--   - (* n = O *) reflexivity.
--   - (* n = S n' *) simpl. intros n' IHn'. rewrite -> IHn'.
--     reflexivity.  Qed.
--

theorem mul_0_r' : ∀ n : Nat, n * 0 = 0 :=
  Nat.rec (motive := fun n => n * 0 = 0) rfl (fun n ih => by rw [Nat.succ_mul, ih])

-- (** This proof is basically the same as the earlier one, but a
--     few minor differences are worth noting.
-- 앞선 증명과 기본 구조는 같지만 몇 가지 작은 차이가 있다.
--
--     First, in the induction step of the proof (the [S] case), we
--     have to do a little bookkeeping manually (the [intros]) that
--     [induction] does automatically.
-- 첫째, 귀납 단계인 [S]의 경우 [induction]이 자동으로 처리하던 작업을 [intros]로 직접 수행해야
-- 한다.
--
--     Second, we do not introduce [n] into the context before applying
--     [nat_ind] -- the conclusion of [nat_ind] is a quantified formula,
--     and [apply] needs this conclusion to exactly match the shape of
--     the goal state, including the quantifier.  By contrast, the
--     [induction] tactic works either with a variable in the context or
--     a quantified variable in the goal.
-- 둘째, [nat_ind]를 적용하기 전에 [n]을 문맥에 도입하지 않는다. [nat_ind]의 결론에는 한정자가
-- 있으며, [apply]를 쓰려면 한정자까지 포함해 그 결론과 목표의 형태가 맞아야 한다. [induction]은
-- 문맥에 있는 변수에도, 목표에서 한정된 변수에도 사용할 수 있다.
--
--     Third, we had to manually supply the name of the induction principle
--     with [apply], but [induction] figures that out itself.
-- 셋째, [apply]에는 사용할 귀납 원리의 이름을 직접 지정해야 한다. [induction]은 그 이름을
-- 알아낸다.
--
--     These conveniences make [induction] nicer to use in practice than
--     applying induction principles like [nat_ind] directly.  But it is
--     important to realize that, modulo these bits of bookkeeping,
--     applying [nat_ind] is what we are really doing. *)
-- 그래서 실제 증명에서는 [nat_ind] 같은 귀납 원리를 직접 적용하는 것보다 [induction]이 편리하다.
-- 다만 이런 정리 작업을 걷어내고 보면 결국 [nat_ind]를 적용하고 있다는 점을 기억하자.
--
-- (** **** Exercise: 2 stars, standard (plus_one_r')
-- **** 연습문제: 별 2개, 표준 (plus_one_r')
--
--     Complete this proof without using the [induction] tactic. *)
-- [induction] 전술을 사용하지 않고 증명을 완성하라.
--
-- Theorem plus_one_r' : forall n:nat,
--   n + 1 = S n.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** Rocq generates induction principles for every datatype
--     defined with [Inductive], including those that aren't recursive.
--     Although of course we don't need the proof technique of induction
--     to prove properties of non-recursive datatypes, the idea of an
--     induction principle still makes sense for them: it gives a way to
--     prove that a property holds for all values of the type. *)
-- Rocq는 [Inductive]로 정의한 모든 자료형에 귀납 원리를 생성한다. 재귀적이지 않은 자료형도
-- 마찬가지다. 물론 이런 자료형의 성질을 증명하기 위해 귀납법이 필요한 것은 아니다. 그래도 귀납
-- 원리에는 의미가 있다. 그 타입의 모든 값에서 어떤 성질이 성립함을 보이는 방법을 주기 때문이다.

theorem plus_one_r' (n : Nat) : n + 1 = Nat.succ n := by sorry

--
-- (** These generated principles follow a similar pattern. If we
--     define a type [t] with constructors [c1] ... [cn], Rocq generates a
--     theorem with this shape:
-- 이렇게 생성되는 원리에는 공통된 틀이 있다. 생성자 [c1]부터 [cn]까지를 갖는 타입 [t]를 정의하면
-- Rocq는 다음 형태의 정리를 생성한다.
--
--     t_ind : forall P : t -> Prop,
--               ... case for c1 ... ->
--               ... case for c2 ... -> ...
--               ... case for cn ... ->
--               forall n : t, P n
--
--     The specific shape of each case depends on the arguments to the
--     corresponding constructor. *)
-- 각 경우의 구체적인 형태는 해당 생성자의 인자에 달려 있다.
--
-- (** Before trying to write down a general rule, let's look at
--     some more examples. First, an example where the constructors take
--     no arguments: *)
-- 일반 규칙을 적기 전에 예를 조금 더 살펴보자. 먼저 어느 생성자도 인자를 받지 않는 경우다.
--
-- Inductive time : Type :=
--   | day
--   | night.
--
-- Check time_ind :
--   forall P : time -> Prop,
--     P day ->
--     P night ->
--     forall t : time, P t.

inductive Time where | day | night
#check Time.rec

--
-- (** **** Exercise: 1 star, standard, optional (rgb)
-- **** 연습문제: 별 1개, 표준, 선택 (rgb)
--
--     Write out the induction principle that Rocq will generate for the
--     following datatype.  Write down your answer on paper or type it
--     into a comment, and then compare it with what Rocq prints. *)
-- Rocq가 다음 자료형에 대해 생성할 귀납 원리를 적어 보라. 종이나 주석에 먼저 답을 적은 다음 Rocq가
-- 출력한 내용과 비교하라.
--
-- Inductive rgb : Type :=
--   | red
--   | green
--   | blue.
-- Check rgb_ind.

inductive RGB where | red | green | blue
#check RGB.rec

-- (** [] *)
--
-- (** Here's another example, this time with one of the constructors
--     taking some arguments. *)
-- 이번에는 생성자 중 하나가 인자를 받는 예다.
--
-- Inductive natlist : Type :=
--   | nnil
--   | ncons (n : nat) (l : natlist).
--

inductive NatList where | nil | cons (x : Nat) (xs : NatList)
#check NatList.rec

-- Check natlist_ind :
--   forall P : natlist -> Prop,
--     P nnil  ->
--     (forall (n : nat) (l : natlist),
--         P l -> P (ncons n l)) ->
--     forall l : natlist, P l.
--

#check (fun (P : NatList → Prop) (hnil : P .nil)
    (hcons : ∀ x xs, P xs → P (.cons x xs)) =>
  (NatList.rec (motive := P) hnil hcons : ∀ xs, P xs))

-- (** In general, the automatically generated induction principle for
--     inductive type [t] is formed as follows:
-- 일반적으로 귀납 타입 [t]의 귀납 원리는 다음과 같이 만들어진다.
--
--     - Each constructor [c] generates one case of the principle.
-- - 각 생성자 [c]는 귀납 원리의 경우 하나를 만든다.
--     - If [c] takes no arguments, that case is:
-- - [c]가 인자를 받지 않으면 해당 경우는 다음과 같다.
--
--       "P holds of c"
-- “[c]에서 [P]가 성립한다.”
--
--     - If [c] takes arguments [x1:a1] ... [xn:an], that case is:
-- - [c]가 인자 [x1:a1] … [xn:an]을 받는다면 해당 경우는 다음과 같다.
--
--       "For all x1:a1 ... xn:an,
--           if [P] holds of each of the arguments of type [t],
--           then [P] holds of [c x1 ... xn]"
-- “모든 x1:a1 … xn:an에 대해, 타입이 [t]인 각 인자에서 [P]가 성립하면 [c x1 ... xn]에서도 [P]가
-- 성립한다.”
--
--       But that oversimplifies a little.  An assumption about [P]
--       holding of an argument [x] of type [t] actually occurs
--       immediately after the quantification of [x].
-- 정확히는 한 가지를 더 고려해야 한다. 타입이 [t]인 인자 [x]에서 [P]가 성립한다는 가정은 [x]를
-- 한정한 바로 다음에 나타난다.
-- *)
--
-- (** For example, suppose we had written the definition of [natlist] a little
--     differently: *)
-- 예를 들어 [natlist]를 조금 다르게 정의했다고 하자.
--
-- Inductive natlist' : Type :=
--   | nnil'
--   | nsnoc (l : natlist') (n : nat).
--
-- (** Now the induction principle case for [nsnoc] is a bit different
--     than the earlier case for [ncons]: *)
-- 이제 [nsnoc]에 대한 귀납 단계의 형태가 앞서 [ncons]에서 본 것과 조금 다르다.

inductive SnocList where | nil | snoc (xs : SnocList) (x : Nat)
#check SnocList.rec

--
-- Check natlist'_ind :
--   forall P : natlist' -> Prop,
--     P nnil' ->
--     (forall l : natlist', P l -> forall n : nat, P (nsnoc l n)) ->
--     forall n : natlist', P n.
--

#check (fun (P : SnocList → Prop) (hnil : P .nil)
    (hsnoc : ∀ xs x, P xs → P (.snoc xs x)) =>
  (SnocList.rec (motive := P) hnil hsnoc : ∀ xs, P xs))

-- (** **** Exercise: 2 stars, standard (booltree_ind)
-- **** 연습문제: 별 2개, 표준 (booltree_ind)
--
--     Here is a type for trees that contain a boolean value at each leaf
--     and branch. *)
-- 다음은 잎과 가지마다 불리언 값을 담는 트리의 타입이다.
--
-- Inductive booltree : Type :=
--   | bt_empty
--   | bt_leaf (b : bool)
--   | bt_branch (b : bool) (t1 t2 : booltree).
--

inductive BoolTree where
  | empty
  | leaf (b : Bool)
  | branch (b : Bool) (l r : BoolTree)

-- (** What is the induction principle for [booltree]? Of course you could
--    ask Rocq, but try not to do that. Instead, write it down yourself on
--    paper. Then look at the definition of [booltree_ind_type], below.
--    It has three missing pieces, which are provided by the definitions
--    in between here and there. Fill in those definitions based on what
--    you wrote on paper. *)
-- [booltree]의 귀납 원리는 무엇일까? Rocq에 물어볼 수 있지만, 이번에는 먼저 종이에 직접 써 보자.
-- 그런 다음 아래의 [booltree_ind_type] 정의를 보면 세 부분이 비어 있다. 지금부터 그 정의까지
-- 사이에 등장하는 정의들이 바로 그 세 부분이다. 종이에 적은 답에 따라 각 정의를 채워라.
--
-- Definition booltree_property_type : Type := booltree -> Prop.
--
-- Definition base_case (P : booltree_property_type) : Prop
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Definition leaf_case (P : booltree_property_type) : Prop
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Definition branch_case (P : booltree_property_type) : Prop
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Definition booltree_ind_type :=
--   forall (P : booltree_property_type),
--     base_case P ->
--     leaf_case P ->
--     branch_case P ->
--     forall (b : booltree), P b.
--

abbrev booltree_property_type := BoolTree → Prop
def base_case (_ : booltree_property_type) : Prop := by sorry
def leaf_case (_ : booltree_property_type) : Prop := by sorry
def branch_case (_ : booltree_property_type) : Prop := by sorry
def booltree_ind_type : Prop := ∀ P, base_case P → leaf_case P → branch_case P → ∀ t, P t

-- (** Now check the correctness of your answers by proving the following
--     theorem. If you have them right, you can complete the proof with
--     just one tactic: [exact booltree_ind]. That will work because the
--     automatically generated induction principle [booltree_ind] has the
--     same type as what you just defined. *)
-- 다음 정리를 증명해 답을 확인하라. 정의가 올바르면 [exact booltree_ind] 한 줄로 증명이 끝난다.
-- 자동으로 생성된 귀납 원리 [booltree_ind]의 타입과 방금 정의한 타입이 같기 때문이다.
--
-- Theorem booltree_ind_type_correct : booltree_ind_type.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (** [] *)

theorem booltree_ind_type_correct : booltree_ind_type := by sorry

--
-- (** **** Exercise: 2 stars, standard (toy_ind)
-- **** 연습문제: 별 2개, 표준 (toy_ind)
--
--     Here is an induction principle for a toy type:
-- 연습용 타입의 귀납 원리가 다음과 같다고 하자.
--
--   forall P : Toy -> Prop,
--     (forall b : bool, P (con1 b)) ->
--     (forall (n : nat) (t : Toy), P t -> P (con2 n t)) ->
--     forall t : Toy, P t
--
--     Give an [Inductive] definition of [Toy], such that the induction
--     principle Rocq generates is that given above: *)
-- Rocq가 위와 같은 귀납 원리를 생성하도록 [Toy]의 [Inductive] 정의를 작성하라.
--
-- Inductive Toy : Type :=
--   (* FILL IN HERE *)
-- .
--
-- (** Show that your definition is correct by proving the following theorem.
--     You should be able to instantiate [f] and [g] with your two constructors,
--     then immediately finish the proof with [exact Toy_ind]. As in the previous
--     exercise, that will work because the automatically generated induction
--     principle [Toy_ind] will have the same type. *)
-- 다음 정리를 증명해 정의가 올바름을 보여라. [f]와 [g]에 각각 직접 정의한 생성자를 대입한 다음
-- [exact Toy_ind]로 바로 끝낼 수 있어야 한다. 앞선 연습문제와 마찬가지로, 자동으로 생성된 귀납
-- 원리 [Toy_ind]의 타입이 목표와 같기 때문이다.
--
-- Theorem Toy_correct : exists f g,
--   forall P : Toy -> Prop,
--     (forall b : bool, P (f b)) ->
--     (forall (n : nat) (t : Toy), P t -> P (g n t)) ->
--     forall t : Toy, P t.
-- Proof. (* FILL IN HERE *) Admitted.
--

-- 연습문제에서 아래 귀납 타입의 생성자를 직접 작성한다.
inductive Toy : Type
theorem Toy_correct : ∃ (f : Bool → Toy) (g : Nat → Toy → Toy),
    ∀ P : Toy → Prop, (∀ b, P (f b)) → (∀ n t, P t → P (g n t)) → ∀ t, P t := by sorry

-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Polymorphism *)
-- * 다형성
--
-- (** What about polymorphic datatypes?
-- 다형 자료형은 어떨까?
--
--     The inductive definition of polymorphic lists
-- 다음은 다형 리스트의 귀납적 정의다.
--
--       Inductive list (X:Type) : Type :=
--         | nil : list X
--         | cons : X -> list X -> list X.
--
--     is very similar to that of [natlist].  The main difference is
--     that, here, the whole definition is _parameterized_ on a set [X]:
--     that is, we are defining a _family_ of inductive types [list X],
--     one for each [X].  (Note that, wherever [list] appears in the body
--     of the declaration, it is always applied to the parameter [X].)
-- 이 정의는 [natlist]와 매우 비슷하다. 핵심적인 차이는 정의 전체가 집합 [X]를 _매개변수_로
-- 받는다는 점이다. 다시 말해 [X]마다 하나의 귀납 타입 [list X]가 생기는 _타입족_을 정의하고 있다.
-- 선언 본문에서 [list]가 나타나는 곳마다 항상 매개변수 [X]에 적용된다는 점을 확인하자.
-- *)
--

#check @List.rec

-- (**  The induction principle is likewise parameterized on [X]:
-- 귀납 원리 역시 [X]를 매개변수로 받는다.
--
--       list_ind :
--         forall (X : Type) (P : list X -> Prop),
--            P [] ->
--            (forall (x : X) (l : list X), P l -> P (x :: l)) ->
--            forall l : list X, P l
--
--     Note that the _whole_ induction principle is parameterized on
--     [X].  That is, [list_ind] can be thought of as a polymorphic
--     function that, when applied to a type [X], gives us back an
--     induction principle specialized to the type [list X]. *)
-- 귀납 원리 _전체_가 [X]를 매개변수로 받는다. 따라서 [list_ind]는 타입 [X]에 적용하면 [list X]에
-- 맞는 귀납 원리를 돌려주는 다형 함수로 볼 수 있다.
--
-- (** **** Exercise: 1 star, standard, optional (tree)
-- **** 연습문제: 별 1개, 표준, 선택 (tree)
--
--     Write out the induction principle that Rocq will generate for
--    the following datatype.  Compare your answer with what Rocq
--    prints. *)
-- 다음 자료형에 대해 Rocq가 생성할 귀납 원리를 써 보고, Rocq가 출력하는 것과 비교하라.
--
-- Inductive tree (X:Type) : Type :=
--   | leaf (x : X)
--   | node (t1 t2 : tree X).
-- Check tree_ind.
-- (** [] *)

inductive Tree (α : Type) where
  | leaf (x : α)
  | node (l r : Tree α)
#check Tree.rec

--
-- (** **** Exercise: 1 star, standard, optional (mytype)
-- **** 연습문제: 별 1개, 표준, 선택 (mytype)
--
--     Find an inductive definition that gives rise to the
--     following induction principle:
-- 다음 귀납 원리를 생성하는 귀납적 정의를 찾아라.
--
--       mytype_ind :
--         forall (X : Type) (P : mytype X -> Prop),
--             (forall x : X, P (constr1 X x)) ->
--             (forall n : nat, P (constr2 X n)) ->
--             (forall m : mytype X, P m ->
--                forall n : nat, P (constr3 X m n)) ->
--             forall m : mytype X, P m
-- *)
-- (** [] *)
--

-- 원문에 주어진 귀납 원리를 보고 생성자를 작성한다.
inductive MyType (α : Type) : Type

-- (** **** Exercise: 1 star, standard, optional (foo)
-- **** 연습문제: 별 1개, 표준, 선택 (foo)
--
--     Find an inductive definition that gives rise to the
--     following induction principle:
-- 다음 귀납 원리를 생성하는 귀납적 정의를 찾아라.
--
--       foo_ind :
--         forall (X Y : Type) (P : foo X Y -> Prop),
--              (forall x : X, P (bar X Y x)) ->
--              (forall y : Y, P (baz X Y y)) ->
--              (forall f1 : nat -> foo X Y,
--                (forall n : nat, P (f1 n)) -> P (quux X Y f1)) ->
--              forall f2 : foo X Y, P f2
-- *)
-- (** [] *)
--

inductive FooExercise (α β : Type) : Type

-- (** **** Exercise: 1 star, standard, optional (foo')
-- **** 연습문제: 별 1개, 표준, 선택 (foo')
--
--     Consider the following inductive definition: *)
-- 다음 귀납적 정의를 살펴보자.
--
-- Inductive foo' (X:Type) : Type :=
--   | C1 (l : list X) (f : foo' X)
--   | C2.
--

inductive Foo (α : Type) where
  | c1 (l : List α) (f : Foo α)
  | c2

-- (** What induction principle will Rocq generate for [foo']?  (Fill
--    in the blanks, then check your answer with Rocq.)
-- Rocq는 [foo']에 어떤 귀납 원리를 생성할까? 빈칸을 채운 뒤 Rocq에서 확인하라.
--
--      foo'_ind :
--         forall (X : Type) (P : foo' X -> Prop),
--               (forall (l : list X) (f : foo' X),
--                     _______________________ ->
--                     _______________________   ) ->
--              ___________________________________________ ->
--              forall f : foo' X, ________________________
-- *)
--
-- (** [] *)
--
-- (* ################################################################# *)

#check Foo.rec

-- (** * Induction Hypotheses *)
-- * 귀납 가설
--
-- (** Where does the phrase "induction hypothesis" fit into this story?
-- 여기서 말하는 ‘귀납 가설’은 어디에 나타날까?
--
--     The induction principle for numbers
-- 자연수의 귀납 원리는 다음과 같다.
--
--        forall P : nat -> Prop,
--             P 0  ->
--             (forall n : nat, P n -> P (S n))  ->
--             forall n : nat, P n
--
--    is a generic statement that holds for all propositions
--    [P] (or rather, strictly speaking, for all families of
--    propositions [P] indexed by a number [n]).  Each time we
--    use this principle, we are choosing [P] to be a particular
--    expression of type [nat -> Prop].
-- 이 원리는 모든 명제 [P]에 대해 성립한다. 더 정확히 말하면, 자연수 [n]을 인덱스로 갖는 모든
-- 명제족 [P]에 대한 일반적인 명제다. 원리를 사용할 때마다 우리는 [nat -> Prop] 타입의 구체적인
-- 식을 [P]로 선택한다.
--
--    We can make proofs by induction more explicit by giving
--    this expression a name.  For example, instead of stating
--    the theorem [mul_0_r] as "[forall n, n * 0 = 0]," we can
--    write it as "[forall n, P_m0r n]", where [P_m0r] is defined
--    as... *)
-- 그 식에 이름을 붙이면 귀납 증명의 구조가 더 분명해진다. 예를 들어 [mul_0_r]을 “[forall n, n * 0 = 0]”이라고
-- 쓰는 대신 “[forall n, P_m0r n]”이라고 쓸 수 있다. 이때 [P_m0r]은 다음처럼 정의한다.
--
-- Definition P_m0r (n:nat) : Prop :=
--   n * 0 = 0.
--
-- (** ... or equivalently: *)
-- 같은 정의를 다음처럼 써도 된다.
--
-- Definition P_m0r' : nat -> Prop :=
--   fun n => n * 0 = 0.
--
-- (** Now it is easier to see where [P_m0r] appears in the proof. *)
-- 이제 증명에서 [P_m0r]이 어디에 나타나는지 더 쉽게 볼 수 있다.
--
-- Theorem mul_0_r'' : forall n:nat,
--   P_m0r n.
-- Proof.
--   apply nat_ind.
--   - (* n = O *) reflexivity.
--   - (* n = S n' *)
--     (* Note the proof state at this point! *)
-- 여기서 증명 상태를 확인하자.
--     intros n IHn.

def P_m0r (n : Nat) : Prop := n * 0 = 0
def P_m0r' : Nat → Prop := fun n => n * 0 = 0
theorem mul_0_r'' : ∀ n, P_m0r n := by
  apply Nat.rec (motive := P_m0r)
  · rfl
  · intro n ih
    unfold P_m0r at *
    rw [Nat.succ_mul, ih]

--     unfold P_m0r in IHn. unfold P_m0r. simpl. apply IHn. Qed.
--
-- (** This extra naming step isn't something that we do in
--     normal proofs, but it is useful to do it explicitly for an example
--     or two, because it allows us to see exactly what the induction
--     hypothesis is.  If we prove [forall n, P_m0r n] by induction on
--     [n] (using either [induction] or [apply nat_ind]), we see that the
--     first subgoal requires us to prove [P_m0r 0] ("[P] holds for
--     zero"), while the second subgoal requires us to prove [forall n',
--     P_m0r n' -> P_m0r (S n')] (that is "[P] holds of [S n'] if it
--     holds of [n']" or, more elegantly, "[P] is preserved by [S]").
--     The _induction hypothesis_ is the premise of this latter
--     implication -- the assumption that [P] holds of [n'], which we are
--     allowed to use in proving that [P] holds for [S n']. *)
-- 보통은 이런 식에 따로 이름을 붙이지 않는다. 하지만 한두 예에서 명시적으로 이름을 붙여 보면 귀납
-- 가설의 정확한 내용을 알 수 있다. [induction]이나 [apply nat_ind]를 이용해 [forall n, P_m0r n]을
-- [n]에 대한 귀납법으로 증명해 보자. 첫 번째 하위 목표는 [P_m0r 0], 곧 “[P]가 0에서 성립한다”이다.
-- 두 번째 하위 목표는 [forall n', P_m0r n' -> P_m0r (S n')], 곧 “[n']에서 [P]가 성립하면 [S n']에서도
-- 성립한다”이다. 간단히 말해 [S]가 [P]를 보존한다는 뜻이다. 이 함의의 전제인 “[n']에서 [P]가
-- 성립한다”가 바로 _귀납 가설_이다. [S n']에서 [P]가 성립함을 증명할 때 이 가정을 사용할 수 있다.
--
-- (* ################################################################# *)
-- (** * More on the [induction] Tactic *)
-- * [induction] 전술 더 살펴보기
--
-- (** The [induction] tactic actually does even more low-level
--     bookkeeping for us than we discussed above.
-- [induction] 전술은 앞서 설명한 것보다 더 많은 준비 작업을 알아서 해 준다.
--
--     Recall the informal statement of the induction principle for
--     natural numbers:
-- 자연수의 귀납 원리를 말로 풀어 보자.
--       - If [P n] is some proposition involving a natural number n, and
--         we want to show that P holds for _all_ numbers n, we can
--         reason like this:
-- - [P n]이 자연수 n에 관한 명제이고 _모든_ 자연수 n에서 P가 성립함을 보이고 싶다면 다음과 같이
-- 추론한다.
--           - show that [P O] holds
-- - [P O]가 성립함을 보인다.
--           - show that, if [P n'] holds, then so does [P (S n')]
-- - [P n']이 성립하면 [P (S n')]도 성립함을 보인다.
--           - conclude that [P n] holds for all n.
--     So, when we begin a proof with [intros n] and then [induction n],
--     we are first telling Rocq to consider a _particular_ [n] (by
--     introducing it into the context) and then telling it to prove
--     something about _all_ numbers (by using induction).
-- - 그러면 모든 n에서 [P n]이 성립한다. 따라서 [intros n] 다음에 [induction n]을 쓰면, 먼저 [n]을
-- 문맥에 넣어 _특정한_ 수 하나를 고려하도록 한 뒤, 귀납법으로 _모든_ 수에 관한 사실을 증명하도록
-- Rocq에 지시하는 셈이다.
-- *)
--
-- (**  What Rocq actually does in this situation, internally, is it
--     "re-generalizes" the variable we perform induction on.  For
--     example, in our original proof that [plus] is associative... *)
-- 이때 Rocq는 내부적으로 귀납 대상 변수를 다시 일반화한다. [plus]의 결합 법칙을 증명한 처음 예제를
-- 보자.
--
-- Theorem add_assoc' : forall n m p : nat,
--   n + (m + p) = (n + m) + p.
-- Proof.
--   (* ...we first introduce all 3 variables into the context,
--      which amounts to saying "Consider an arbitrary [n], [m], and
--      [p]..." *)
-- 먼저 변수 세 개를 모두 문맥에 도입한다. “임의의 [n], [m], [p]를 택하자”라는 뜻이다.
--   intros n m p.
--   (* ...We now use the [induction] tactic to prove [P n] (that
--      is, [n + (m + p) = (n + m) + p]) for _all_ [n],
--      and hence also for the particular [n] that is in the context
--      at the moment. *)
-- 이제 [induction]으로 모든 [n]에 대해 [P n], 곧 [n + (m + p) = (n + m) + p]를 증명한다. 따라서
-- 현재 문맥의 특정한 [n]에 대해서도 같은 명제가 성립한다.
--   induction n as [| n'].
--   - (* n = O *) reflexivity.
--   - (* n = S n' *)
--     simpl. rewrite -> IHn'. reflexivity.  Qed.
--
-- (** It also works to apply [induction] to a variable that is
--     quantified in the goal. *)
-- 목표에 한정되어 있는 변수에도 [induction]을 바로 적용할 수 있다.
--
-- Theorem add_comm' : forall n m : nat,
--   n + m = m + n.
-- Proof.
--   induction n as [| n'].
--   - (* n = O *) intros m. rewrite -> add_0_r. reflexivity.
--   - (* n = S n' *) intros m. simpl. rewrite -> IHn'.
--     rewrite <- plus_n_Sm. reflexivity.  Qed.
--
-- (** Note that [induction n] leaves [m] still bound in the goal --
--     i.e., what we are proving inductively is a statement beginning
--     with [forall m].
-- [induction n]을 써도 [m]은 여전히 목표 안에 한정되어 있다. 즉 귀납법으로 증명하는 명제는
-- [forall m]으로 시작한다.
--
--     If we do [induction] on a variable that is quantified in the goal
--     _after_ some other quantifiers, the [induction] tactic will
--     automatically introduce the variables bound by these quantifiers
--     into the context. *)
-- 목표의 다른 한정자들 _뒤에서_ 한정된 변수에 [induction]을 적용하면, 전술은 앞선 한정자들이 묶고
-- 있던 변수들을 문맥에 자동으로 도입한다.
--
-- Theorem add_comm'' : forall n m : nat,
--   n + m = m + n.
-- Proof.
--   (* Let's do induction on [m] this time, instead of [n]... *)
-- 이번에는 [n] 대신 [m]에 귀납법을 적용해 보자.
--   induction m as [| m']. (* [n] is already introduced into the context *)
-- [n]은 이미 문맥에 도입되어 있다.
--   - (* m = O *) simpl. rewrite -> add_0_r. reflexivity.
--   - (* m = S m' *) simpl. rewrite <- IHm'.
--     rewrite <- plus_n_Sm. reflexivity.  Qed.
--
-- (** **** Exercise: 1 star, standard, optional (plus_explicit_prop)
-- **** 연습문제: 별 1개, 표준, 선택 (plus_explicit_prop)
--
--     Rewrite both [add_assoc'] and [add_comm'] and their proofs in
--     the same style as [mul_0_r''] above -- that is, for each theorem,
--     give an explicit [Definition] of the proposition being proved by
--     induction, and state the theorem and proof in terms of this
--     defined proposition.  *)
-- [add_assoc']와 [add_comm']의 정리와 증명을 앞의 [mul_0_r'']와 같은 형식으로 다시 써라. 각
-- 정리에서 귀납법으로 증명할 명제를 [Definition]으로 명시하고, 그 정의를 이용해 정리를 서술하고
-- 증명하라.
--
-- (* FILL IN HERE
--
--     [] *)

theorem add_assoc' (n m p : Nat) : n + (m + p) = (n + m) + p := by
  induction n with
  | zero => simp
  | succ n ih => simp only [Nat.succ_add, ih]

theorem add_comm' (n : Nat) : ∀ m : Nat, n + m = m + n := by
  induction n with
  | zero => intro m; simp
  | succ n ih => intro m; rw [Nat.succ_add, Nat.add_succ, ih m]

theorem add_comm'' (n m : Nat) : n + m = m + n := by
  induction m with
  | zero => simp
  | succ m ih => rw [Nat.add_succ, Nat.succ_add, ih]

--
-- (* ################################################################# *)
def add_assoc_prop (m p n : Nat) : Prop := by sorry
theorem add_assoc_explicit (m p : Nat) : ∀ n, add_assoc_prop m p n := by sorry

def add_comm_prop (n : Nat) : Prop := by sorry
theorem add_comm_explicit : ∀ n, add_comm_prop n := by sorry

-- (** * Induction Principles for Propositions *)
-- * 명제의 귀납 원리
--
-- (** Inductive definitions of propositions also cause Rocq to generate
--     induction priniciples.  For example, recall our proposition [ev]
--     from [IndProp]: *)
--
-- Print ev.
--
-- (* ===>
--
--   Inductive ev : nat -> Prop :=
--   | ev_0 : ev 0
--   | ev_SS : forall n : nat, ev n -> ev (S (S n)))
--
-- *)
--
-- Check ev_ind :
--   forall P : nat -> Prop,
--     P 0 ->
--     (forall n : nat, ev n -> P n -> P (S (S n))) ->
--     forall n : nat, ev n -> P n.
--

#print LF.ProofObjects.Ev
#check @LF.ProofObjects.Ev.rec

-- (** In English, [ev_ind] says: Suppose [P] is a property of natural
--     numbers.  To show that [P n] holds whenever [n] is even, it suffices
--     to show:
-- [ev_ind]를 말로 풀면 이렇다. [P]가 자연수의 성질이라고 하자. [n]이 짝수일 때마다 [P n]이
-- 성립함을 보이려면 다음 두 가지를 보이면 된다.
--
--       - [P] holds for [0],
-- - [0]에서 [P]가 성립한다.
--
--       - for any [n], if [n] is even and [P] holds for [n], then [P]
--         holds for [S (S n)]. *)
-- - 임의의 [n]에 대해, [n]이 짝수이고 [n]에서 [P]가 성립하면 [S (S n)]에서도 [P]가 성립한다.
--
-- (** As expected, we can apply [ev_ind] directly instead of using
--     [induction].  For example, we can use it to show that [ev'] (the
--     slightly awkward alternate definition of evenness that we saw in
--     an exercise in the [IndProp] chapter) is equivalent to the
--     cleaner inductive definition [ev]: *)
-- 예상대로 [induction] 대신 [ev_ind]를 직접 적용할 수 있다. 예를 들어 [IndProp] 장의 연습문제에서
-- 본 다소 번거로운 짝수 판정 명제 [ev']가 더 간결한 귀납적 정의 [ev]와 동치임을 이 원리로 보일 수
-- 있다.
--
-- Inductive ev' : nat -> Prop :=
--   | ev'_0 : ev' 0
--   | ev'_2 : ev' 2
--   | ev'_sum n m (Hn : ev' n) (Hm : ev' m) : ev' (n + m).
--
-- Theorem ev_ev' : forall n, ev n -> ev' n.
-- Proof.
--   apply ev_ind.
--   - (* ev_0 *)
--     apply ev'_0.
--   - (* ev_SS *)
--     intros m Hm IH.
--     apply (ev'_sum 2 m).
--     + apply ev'_2.
--     + apply IH.
-- Qed.
--

abbrev Ev := LF.ProofObjects.Ev
inductive Ev' : Nat → Prop where
  | zero : Ev' 0
  | two : Ev' 2
  | sum : Ev' n → Ev' m → Ev' (n+m)
theorem ev_ev' {n : Nat} (h : Ev n) : Ev' n := by
  induction h with
  | zero => exact .zero
  | step _ ih => exact .sum ih .two

-- (** The precise form of an [Inductive] definition can affect the
-- [Inductive] 정의를 어떤 형태로 쓰느냐에 따라 생성되는 귀납 원리도 달라질 수 있다.
--     induction principle Rocq generates. *)
--
-- Inductive le1 : nat -> nat -> Prop :=
--   | le1_n : forall n, le1 n n
--   | le1_S : forall n m, (le1 n m) -> (le1 n (S m)).
--
-- Notation "m <=1 n" := (le1 m n) (at level 70).
--
-- (** This definition can be streamlined a little by observing that the
--     left-hand argument [n] is the same everywhere in the definition,
--     so we can actually make it a "general parameter" to the whole
--     definition, rather than an argument to each constructor. *)
-- 왼쪽 인자 [n]이 정의 전체에서 같다는 점을 이용하면 정의를 간결하게 만들 수 있다. 각 생성자에
-- 따로 인자로 전달하는 대신 정의 전체의 공통 매개변수로 삼으면 된다.
--
-- Inductive le2 (n:nat) : nat -> Prop :=
--   | le2_n : le2 n n
--   | le2_S m (H : le2 n m) : le2 n (S m).
--
-- Notation "m <=2 n" := (le2 m n) (at level 70).
--

inductive Le1 : Nat → Nat → Prop where
  | refl (n : Nat) : Le1 n n
  | step : Le1 n m → Le1 n (m+1)
inductive Le2 (n : Nat) : Nat → Prop where
  | refl : Le2 n n
  | step : Le2 n m → Le2 n (m+1)
#check Le1.rec
#check Le2.rec

-- (** The second one is better, even though it looks less symmetric.
--     Why?  Because it gives us a simpler induction principle. *)
-- 두 번째 정의는 덜 대칭적으로 보이지만 귀납 원리가 더 간단하다는 장점이 있다.
--
-- Check le1_ind :
--   forall P : nat -> nat -> Prop,
--     (forall n : nat, P n n) ->
--     (forall n m : nat, n <=1 m -> P n m -> P n (S m)) ->
--     forall n n0 : nat, n <=1 n0 -> P n n0.
--
-- Check le2_ind :
--   forall (n : nat) (P : nat -> Prop),
--     P n ->
--     (forall m : nat, n <=2 m -> P m -> P (S m)) ->
--     forall n0 : nat, n <=2 n0 -> P n0.
--
-- (* ################################################################# *)
-- (** * Another Form of Induction Principles on Propositions (Optional) *)
-- * 명제에 대한 다른 형태의 귀납 원리(선택)
--
-- (** The induction principle that Rocq generated for [ev] was parameterized
--     on a natural number [n].  It could have additionally been parameterized
--     on the evidence that [n] was even, which would have led to this
--     induction principle:
-- Rocq가 [ev]에 대해 생성한 귀납 원리는 자연수 [n]을 매개변수로 받았다. 여기에 [n]이 짝수라는
-- 증거까지 매개변수로 넣었다면 다음과 같은 귀납 원리를 얻었을 것이다.
--
--     forall P : (forall n : nat, ev'' n -> Prop),
--       P O ev_0 ->
--       (forall (m : nat) (E : ev'' m),
--         P m E -> P (S (S m)) (ev_SS m E)) ->
--       forall (n : nat) (E : ev'' n), P n E
-- *)
--
-- (**   ... because:
-- 그 이유를 살펴보자.
--
--      - Since [ev] is indexed by a number [n] (every [ev] object [E] is
--        a piece of evidence that some particular number [n] is even),
--        the proposition [P] is parameterized by both [n] and [E] --
--        that is, the induction principle can be used to prove
--        assertions involving both an even number and the evidence that
--        it is even.
-- - [ev]의 인덱스는 수 [n]이다. [ev]의 각 증명 객체 [E]는 특정한 수 [n]이 짝수라는 증거다. 명제
-- [P]가 [n]과 [E]를 모두 매개변수로 받으므로 이 귀납 원리로 짝수인 수와 그 수가 짝수라는 증거
-- 양쪽에 관한 명제를 증명할 수 있다.
--
--      - Since there are two ways of giving evidence of evenness ([even]
--        has two constructors), applying the induction principle
--        generates two subgoals:
-- - 짝수라는 증거를 만드는 방법은 두 가지다. 즉 [even]에 생성자가 두 개 있으므로 귀납 원리를
-- 적용하면 두 하위 목표가 생긴다.
--
--          - We must prove that [P] holds for [O] and [ev_0].
-- - [O]와 [ev_0]에 대해 [P]가 성립함을 증명한다.
--
--          - We must prove that, whenever [m] is an even number and [E]
--            is an evidence of its evenness, if [P] holds of [m] and
--            [E], then it also holds of [S (S m)] and [ev_SS m E].
-- - [m]이 짝수이고 [E]가 그 증거라고 하자. [m]과 [E]에 대해 [P]가 성립하면 [S (S m)]과 [ev_SS m E]에
-- 대해서도 성립함을 증명한다.
--
--      - If these subgoals can be proved, then the induction principle
--        tells us that [P] is true for _all_ even numbers [n] and
--        evidence [E] of their evenness.
-- - 두 하위 목표를 증명하면 귀납 원리에 따라 _모든_ 짝수 [n]과 그 증거 [E]에 대해 [P]가 참이다.
--
--     This is more flexibility than we normally need or want: it is
--     giving us a way to prove logical assertions where the assertion
--     involves properties of some piece of _evidence_ of evenness, while
--     all we really care about is proving properties of _numbers_ that
--     are even -- we are interested in assertions about numbers, not
--     about evidence.  It would therefore be more convenient to have an
--     induction principle for proving propositions [P] that are
--     parameterized just by [n] and whose conclusion establishes [P] for
--     all even numbers [n]:
-- 이 원리는 보통 필요한 것보다 일반적이다. 짝수라는 _증거_ 자체의 성질까지 언급할 수 있지만, 흔히
-- 알고 싶은 것은 짝수인 _수_의 성질뿐이다. 이럴 때는 [P]가 [n]만 매개변수로 받고, 모든 짝수 [n]에
-- 대해 [P]가 성립한다는 결론을 내는 귀납 원리가 더 편리하다.
--
--        forall P : nat -> Prop,
--          ... ->
--        forall n : nat,
--          even n -> P n
--
--     That is why Rocq actually generates the induction principle
--     [ev_ind] that we saw before. *)
-- 그래서 Rocq는 앞에서 본 형태의 귀납 원리 [ev_ind]를 실제로 생성한다.
--
-- (* ################################################################# *)

-- 결론이 짝수인 수와 그 증거에 함께 의존하는 귀납 원리.
theorem ev_ind_with_evidence
    (P : (n : Nat) → Ev n → Prop)
    (z : P 0 LF.ProofObjects.Ev.zero)
    (step : ∀ n (h : Ev n), P n h → P (n+2) (.step h)) :
    ∀ n (h : Ev n), P n h := by
  intro n h
  induction h with
  | zero => exact z
  | step h ih => exact step _ h ih

-- (** * Formal vs. Informal Proofs by Induction *)
-- * 형식적 귀납 증명과 비형식적 귀납 증명
--
-- (** Question: What is the relation between a formal proof of a
--     proposition [P] and an informal proof of the same proposition [P]?
-- 질문. 명제 [P]의 형식적 증명과 같은 명제의 비형식적 증명 사이에는 어떤 관계가 있을까?
--
--     Answer: The latter should _teach_ the reader everything they would
--     need to understand to be able to produce the former.
-- 답. 비형식적 증명은 독자가 형식적 증명을 스스로 작성하는 데 필요한 내용을 모두 _가르쳐 주어야_
-- 한다.
--
--     Question: How much detail does that require?
-- 질문. 그렇다면 얼마나 자세히 써야 할까?
--
--     Unfortunately, there is no single right answer; rather, there is a
--     range of choices.
-- 정답이 하나로 정해져 있지는 않다. 어느 정도까지 설명할지는 선택할 수 있다.
--
--     At one end of the spectrum, we can essentially give the reader the
--     whole formal proof (i.e., the "informal" proof will amount to just
--     transcribing the formal one into words).  This may give the reader
--     the ability to reproduce the formal one for themselves, but it
--     probably doesn't _teach_ them anything much.
-- 한쪽 극단에서는 형식적 증명을 거의 통째로 적어 줄 수 있다. ‘비형식적’ 증명이 형식적 증명을 말로
-- 옮겨 쓴 것에 지나지 않는 셈이다. 독자가 그 증명을 재현할 수는 있겠지만, 그 과정에서 배우는 것은
-- 많지 않을 수 있다.
--
--    At the other end of the spectrum, we can say "The theorem is true
--    and you can figure out why for yourself if you think about it hard
--    enough."  This is also not a good teaching strategy, because often
--    writing the proof requires one or more significant insights into
--    the thing we're proving, and most readers will give up before they
--    rediscover all the same insights as we did.
-- 반대쪽 극단에서는 “정리는 참이고, 충분히 생각하면 스스로 이유를 알아낼 수 있다”라고만 할 수도
-- 있다. 이 역시 좋은 설명은 아니다. 증명을 쓰려면 대상에 관한 중요한 통찰이 하나 이상 필요한
-- 경우가 많고, 대부분의 독자는 우리가 얻었던 통찰을 전부 다시 발견하기 전에 포기할 것이다.
--
--    In the middle is the golden mean -- a proof that includes all of
--    the essential insights (saving the reader the hard work that we
--    went through to find the proof in the first place) plus high-level
--    suggestions for the more routine parts to save the reader from
--    spending too much time reconstructing these (e.g., what the IH says
--    and what must be shown in each case of an inductive proof), but not
--    so much detail that the main ideas are obscured.
-- 적절한 설명은 그 중간에 있다. 증명을 발견하면서 힘들게 얻은 핵심 아이디어는 모두 전달하자.
-- 일상적인 단계에는, 예를 들어 귀납 가설의 내용이나 각 경우에 보여야 할 것이 무엇인지 정도의
-- 방향을 제시하면 독자가 세부 사항을 재구성하는 데 시간을 지나치게 쓰지 않는다. 다만 세부 사항에
-- 핵심이 묻히지는 않아야 한다.
--
--    Since we've spent much of this chapter looking "under the hood" at
--    formal proofs by induction, now is a good moment to talk a little
--    about _informal_ proofs by induction.
-- 이 장에서는 형식적 귀납 증명이 내부적으로 어떻게 작동하는지 상당 부분 살펴봤다. 이제 _비형식적_
-- 귀납 증명도 잠시 이야기해 보자.
--
--    In the real world of mathematical communication, written proofs
--    range from extremely longwinded and pedantic to extremely brief and
--    telegraphic.  Although the ideal is somewhere in between, while one
--    is getting used to the style it is better to start out at the
--    pedantic end.  Also, during the learning phase, it is probably
--    helpful to have a clear standard to compare against.  With this in
--    mind, we offer two templates -- one for proofs by induction over
--    _data_ (i.e., where the thing we're doing induction on lives in
--    [Type]) and one for proofs by induction over _evidence_ (i.e.,
--    where the inductively defined thing lives in [Prop]). *)
-- 수학에서 실제로 주고받는 증명을 보면 장황할 정도로 꼼꼼한 글도 있고 전보처럼 짧은 글도 있다.
-- 이상적인 지점은 중간이지만, 아직 형식에 익숙하지 않을 때는 자세하게 쓰는 편이 좋다. 처음에는
-- 비교해 볼 명확한 기준도 도움이 된다. 그래서 두 가지 틀을 제시한다. 하나는 [Type]에 속하는
-- _데이터_에 대한 귀납 증명이고, 다른 하나는 [Prop]에 속하는 귀납적 명제의 _증거_에 대한 귀납
-- 증명이다.
--
-- (* ================================================================= *)
-- (** ** Induction Over an Inductively Defined Set *)
-- ** 귀납적으로 정의한 집합에 대한 귀납법
--
-- (** _Template_:
--
--        - _Theorem_: <Universally quantified proposition of the form
--          "For all [n:S], [P(n)]," where [S] is some inductively defined
--          set.>
-- - _정리_: <귀납적으로 정의한 집합 [S]에 대해 “모든 [n:S]에서 [P(n)]” 형태로 전칭 한정한 명제.>
--
--          _Proof_: By induction on [n].
-- _증명_: [n]에 대한 귀납법을 사용한다.
--
--            <one case for each constructor [c] of [S]...>
--
--            - Suppose [n = c a1 ... ak], where <...and here we state
--              the IH for each of the [a]'s that has type [S], if any>.
--              We must show <...and here we restate [P(c a1 ... ak)]>.
-- - [n = c a1 ... ak]라고 하자. <타입이 [S]인 [a]가 있다면 각 [a]에 대한 귀납 가설을 여기에
-- 적는다.> 보여야 할 것은 <[P(c a1 ... ak)]를 다시 적는다>이다.
--
--              <go on and prove [P(n)] to finish the case...>
--
--            - <other cases similarly...>                        []
-- - <나머지 경우도 같은 방식으로 진행한다.> []
--
--     _Example_:
--
--       - _Theorem_: For all sets [X], lists [l : list X], and numbers
--         [n], if [length l = n] then [index (S n) l = None].
-- - _정리_: 모든 집합 [X], 리스트 [l : list X], 수 [n]에 대해 [length l = n]이면
-- [index (S n) l = None]이다.
--
--         _Proof_: By induction on [l].
-- _증명_: [l]에 대한 귀납법을 사용한다.
--
--         - Suppose [l = []].  We must show, for all numbers [n],
--           that, if [length [] = n], then [index (S n) [] =
--           None].
-- - [l = []]라고 하자. 모든 수 [n]에 대해 [length [] = n]이면 [index (S n) [] = None]임을 보여야
-- 한다.
--
--           This follows immediately from the definition of [index].
-- 이는 [index]의 정의에서 바로 따른다.
--
--         - Suppose [l = x :: l'] for some [x] and [l'], where
--           [length l' = n'] implies [index (S n') l' = None], for
--           any number [n'].  We must show, for all [n], that, if
--           [length (x::l') = n] then [index (S n) (x::l') =
--           None].
-- - 어떤 [x], [l']에 대해 [l = x :: l']라고 하자. 귀납 가설에 따르면 임의의 수 [n']에 대해
-- [length l' = n']이면 [index (S n') l' = None]이다. 모든 [n]에 대해 [length (x::l') = n]이면
-- [index (S n) (x::l') = None]임을 보여야 한다.
--
--           Let [n] be a number with [length l = n].  Since
-- [length l = n]인 수 [n]을 택하자. 다음 등식이 성립하므로
--
--             length l = length (x::l') = S (length l'),
--
--           it suffices to show that
-- 다음을 보이면 충분하다.
--
--             index (S (length l')) l' = None.
--
--           But this follows directly from the induction hypothesis,
--           picking [n'] to be [length l'].  [] *)
-- 이는 귀납 가설의 [n']에 [length l']를 대입하면 바로 따른다. []
--
-- (* ================================================================= *)
-- (** ** Induction Over an Inductively Defined Proposition *)
-- ** 귀납적으로 정의한 명제에 대한 귀납법
--
-- (** Since inductively defined proof objects are often called
--     "derivation trees," this form of proof is also known as _induction
--     on derivations_.
-- 귀납적으로 정의한 증명 객체를 흔히 ‘유도 트리’라고 부르므로, 이 증명 방법을 _유도에 대한
-- 귀납법_이라고도 한다.
--
--     _Template_:
--
--        - _Theorem_: <Proposition of the form "[Q -> P]," where [Q] is
--          some inductively defined proposition (more generally,
--          "For all [x] [y] [z], [Q x y z -> P x y z]")>
-- - _정리_: <귀납적으로 정의한 명제 [Q]가 들어간 “[Q -> P]” 형태의 명제. 더 일반적으로는 “모든 [x],
-- [y], [z]에 대해 [Q x y z -> P x y z]”.>
--
--          _Proof_: By induction on a derivation of [Q].  <Or, more
--          generally, "Suppose we are given [x], [y], and [z].  We
--          show that [Q x y z] implies [P x y z], by induction on a
--          derivation of [Q x y z]"...>
-- _증명_: [Q]의 유도에 대한 귀납법을 사용한다. <더 일반적으로는 “[x], [y], [z]가 주어졌다고 하자.
-- [Q x y z]의 유도에 대한 귀납법으로 [Q x y z]가 [P x y z]를 함의함을 보인다.”>
--
--            <one case for each constructor [c] of [Q]...>
--
--            - Suppose the final rule used to show [Q] is [c].  Then
--              <...and here we state the types of all of the [a]'s
--              together with any equalities that follow from the
--              definition of the constructor and the IH for each of
--              the [a]'s that has type [Q], if there are any>.  We must
--              show <...and here we restate [P]>.
-- - [Q]를 유도할 때 마지막으로 사용한 규칙이 [c]라고 하자. <각 [a]의 타입과 생성자 정의에서
-- 따라오는 등식을 적는다. 타입이 [Q]인 [a]가 있으면 그 귀납 가설도 적는다.> 보여야 할 것은 <[P]를
-- 다시 적는다>이다.
--
--              <go on and prove [P] to finish the case...>
--
--            - <other cases similarly...>                        []
-- - <나머지 경우도 같은 방식으로 진행한다.> []
--
--     _Example_
--
--        - _Theorem_: The [<=] relation is transitive -- i.e., for all
--          numbers [n], [m], and [o], if [n <= m] and [m <= o], then
--          [n <= o].
-- - _정리_: [<=] 관계에는 추이성이 있다. 즉 모든 수 [n], [m], [o]에 대해 [n <= m]이고 [m <= o]이면
-- [n <= o]다.
--
--          _Proof_: By induction on a derivation of [m <= o].
-- _증명_: [m <= o]의 유도에 대한 귀납법을 사용한다.
--
--            - Suppose the final rule used to show [m <= o] is
--              [le_n]. Then [m = o] and we must show that [n <= m],
--              which is immediate by hypothesis.
-- - [m <= o]를 보일 때 사용한 마지막 규칙이 [le_n]이라고 하자. 그러면 [m = o]이고, 보여야 할 것은
-- [n <= m]이다. 이는 가정으로 주어져 있다.
--
--            - Suppose the final rule used to show [m <= o] is
--              [le_S].  Then [o = S o'] for some [o'] with [m <= o'].
--              We must show that [n <= S o'].
--              By induction hypothesis, [n <= o'].
-- - [m <= o]를 보일 때 사용한 마지막 규칙이 [le_S]라고 하자. 그러면 어떤 [o']에 대해 [o = S o']이고
-- [m <= o']이다. [n <= S o']임을 보여야 한다. 귀납 가설에 의해 [n <= o']이다.
--
--              But then, by [le_S], [n <= S o'].  [] *)
-- 따라서 [le_S]에 의해 [n <= S o']이다. []
--
-- (* ################################################################# *)
-- (** * Explicit Proof Objects for Induction *)
-- * 귀납법의 명시적 증명 객체
--
-- (** Although tactic-based proofs are normally much easier to
--     work with, the ability to write a proof term directly is sometimes
--     very handy, particularly when we want Rocq to do something slightly
--     non-standard.  *)
-- 평소에는 전술로 증명하는 편이 훨씬 편하지만, 증명 항을 직접 작성하는 능력이 유용할 때도 있다.
-- 특히 Rocq에서 통상적인 방식과 조금 다른 작업을 하고 싶을 때 그렇다.
--
-- (** Recall again the induction principle on naturals that Rocq generates for
--     us automatically from the Inductive declaration for [nat]. *)
-- [nat]의 귀납적 선언에서 Rocq가 자동으로 생성하는 자연수의 귀납 원리를 다시 떠올려 보자.
--
-- Check nat_ind :
--   forall P : nat -> Prop,
--     P 0 ->
--     (forall n : nat, P n -> P (S n)) ->
--     forall n : nat, P n.
--
-- (** There's nothing magic about this induction lemma: it's just
--    another Rocq lemma that requires a proof.  Rocq generates the proof
--    automatically too...  *)
-- 이 귀납 보조정리도 여느 Rocq 보조정리처럼 증명을 필요로 한다. Rocq는 그 증명까지 자동으로
-- 생성한다.
--
-- Print nat_ind.
--

#print Nat.rec

-- (** We can rewrite that more tidily as follows: *)
-- 조금 더 읽기 쉽게 쓰면 다음과 같다.
-- Fixpoint build_proof
--          (P : nat -> Prop)
--          (evPO : P 0)
--          (evPS : forall n : nat, P n -> P (S n))
--          (n : nat) : P n :=
--   match n with
--   | 0 => evPO
--   | S k => evPS k (build_proof P evPO evPS k)
--   end.
--
-- Definition nat_ind_tidy := build_proof.
--

def build_proof (P : Nat → Prop) (z : P 0) (s : ∀ n, P n → P (n+1)) : ∀ n, P n
  | 0 => z
  | n+1 => s n (build_proof P z s n)
abbrev nat_ind_tidy := build_proof

-- (** We can read [build_proof] as follows: Suppose we have
--     evidence [evPO] that [P] holds on 0, and evidence [evPS] that [forall
--     n:nat, P n -> P (S n)].  Then we can prove that [P] holds of an
--     arbitrary nat [n] using recursive function [build_proof], which
--     pattern matches on [n]:
-- [build_proof]는 이렇게 읽을 수 있다. 0에서 [P]가 성립한다는 증거 [evPO]와
-- [forall n:nat, P n -> P (S n)]의 증거 [evPS]가 있다고 하자. 재귀 함수 [build_proof]는 임의의
-- 자연수 [n]을 패턴 매칭해 그 수에서 [P]가 성립함을 증명한다.
--
--       - If [n] is 0, [build_proof] returns [evPO] to show that [P n]
--         holds.
-- - [n]이 0이면 [build_proof]는 [evPO]를 반환해 [P n]이 성립함을 보인다.
--
--       - If [n] is [S k], [build_proof] applies itself recursively on
--         [k] to obtain evidence that [P k] holds; then it applies
--         [evPS] on that evidence to show that [P (S n)] holds. *)
-- - [n]이 [S k]이면 [build_proof]는 [k]에 대해 자신을 재귀 호출해 [P k]의 증거를 얻는다. 그런 다음
-- 그 증거에 [evPS]를 적용한다. 원문에서는 이 결론을 [P (S n)]으로 적었다. 이 분기에서 실제로 얻는
-- 증거의 타입은 [P (S k)], 즉 [P n]이다.
--
-- (** Recursive function [build_proof] thus pattern matches against
--     [n], recursing all the way down to 0, and building up a proof
--     as it returns. *)
-- 즉 재귀 함수 [build_proof]는 [n]을 패턴 매칭하고 0에 이를 때까지 재귀 호출한 다음, 돌아오면서
-- 증명을 쌓아 올린다.
--
-- (** The actual [nat_ind] that Rocq generates uses a recursive
--     function [F] defined with [fix] instead of [Fixpoint]. *)
-- Rocq가 실제로 생성한 [nat_ind]는 [Fixpoint] 대신 [fix]로 정의한 재귀 함수 [F]를 사용한다.
--
-- (** We can use our own hand-coded induction principle in place
--     of the automatically-generated induction principle with the
--     [induction ... using ...] variant of the usual [induction]
--     tactic. *)
-- [induction]의 변형인 [induction ... using ...]을 쓰면 자동 생성된 귀납 원리 대신 직접 작성한
-- 귀납 원리를 지정할 수 있다.
--
-- Theorem mul_0_r''' : forall n:nat,
--   n * 0 = 0.
-- Proof.
--   induction n as [ | n' IHn'] using nat_ind_tidy.
--   - reflexivity.
--   - simpl. rewrite -> IHn'. reflexivity.
-- Qed.
--

theorem mul_0_r''' : ∀ n : Nat, n * 0 = 0 :=
  nat_ind_tidy (fun n => n * 0 = 0) rfl (fun n ih => by rw [Nat.succ_mul, ih])

-- (** We can adapt this approach to proving [nat_ind] to help prove
--     _non-standard_ induction principles too.  As a motivating example,
--     suppose that we want to prove the following lemma, directly
--     relating the [ev] predicate we defined in [IndProp]
--     to the [even] function defined in [Basics]. *)
-- [nat_ind]를 증명한 방식을 응용하면 _표준적이지 않은_ 귀납 원리도 증명할 수 있다. 예를 들어
-- [IndProp]에서 정의한 술어 [ev]와 [Basics]에서 정의한 함수 [even] 사이의 관계를 나타내는 다음
-- 보조정리를 증명하고 싶다고 하자.
--
-- Lemma even_ev : forall n: nat, even n = true -> ev n.
-- Proof.
--   induction n; intros.
--   - apply ev_0.
--   - destruct n.
--     + simpl in H. inversion H.
--     + simpl in H.
--       apply ev_SS.
-- Abort.
--

-- n+2에서 필요한 귀납 가설은 n에 관한 것이다. 한 칸씩 줄이면 n+1에 대한 가설만 생긴다.
#check_failure (show ∀ n : Nat, n % 2 = 0 → Ev n from by
  intro n
  induction n with
  | zero => exact fun _ => .zero
  | succ n ih =>
    cases n with
    | zero => intro h; omega
    | succ n =>
      intro h
      apply LF.ProofObjects.Ev.step
      exact ih h)

-- (** Attempts to prove this by standard induction on [n] fail in the case for
--     [S (S n)], because the induction hypothesis only tells us something about
--     [S n], which is useless. There are various ways to hack around this problem;
--     for example, we _can_ use ordinary induction on [n] to prove this (try it!):
-- [n]에 대한 보통의 귀납법으로 시도하면 [S (S n)]의 경우에 막힌다. 귀납 가설은 [S n]에 대해서만
-- 알려 주기 때문이다. 우회하는 방법은 여러 가지다. 예를 들어 다음처럼 명제를 바꾸면 보통의
-- 귀납법으로 [n]에 대해 증명할 수 있다. 직접 해 보자.
--
--     [Lemma even_ev' : forall n : nat,
--      (even n = true -> ev n) /\ (even (S n) = true -> ev (S n))].
--
--     But we can make a much better proof by defining and proving a
--     non-standard induction principle that goes "by twos":
-- 하지만 두 칸씩 진행하는 귀납 원리를 정의하고 증명하면 훨씬 깔끔한 증명을 얻는다.
--  *)
--
-- Definition nat_ind2 :
--   forall (P : nat -> Prop),
--   P 0 ->
--   P 1 ->
--   (forall n : nat, P n -> P (S(S n))) ->
--   forall n : nat , P n :=
--     fun P => fun P0 => fun P1 => fun PSS =>
--       fix f (n:nat) := match n with
--                          0 => P0
--                        | 1 => P1
--                        | S (S n') => PSS n' (f n')
--                        end.
--

def nat_ind2 (P : Nat → Prop) (z : P 0) (one : P 1) (step : ∀ n, P n → P (n+2)) : ∀ n, P n
  | 0 => z
  | 1 => one
  | n+2 => step n (nat_ind2 P z one step n)

--  (** Once you get the hang of it, it is entirely straightforward to
--      give an explicit proof term for induction principles like this.
--      Proving this as a lemma using tactics is much less intuitive.
-- 요령을 익히면 이런 귀납 원리의 증명 항을 직접 작성하는 것은 어렵지 않다. 오히려 전술로
-- 보조정리처럼 증명하려는 편이 덜 직관적이다.
--
--      The [induction ... using] tactic variant gives a convenient way to
--      utilize a non-standard induction principle like this. *)
-- [induction ... using]을 쓰면 이렇게 정의한 귀납 원리를 편리하게 사용할 수 있다.
--
-- Lemma even_ev : forall n, even n = true -> ev n.
-- Proof.
--   intros.
--   induction n as [ | |n'] using nat_ind2.
--   - apply ev_0.
--   - simpl in H.
--     inversion H.
--   - simpl in H.
--     apply ev_SS.
--     apply IHn'.

theorem even_ev : ∀ n : Nat, n % 2 = 0 → Ev n := by
  apply nat_ind2
  · exact fun _ => .zero
  · intro h
    omega
  · intro n ih h
    exact .step (ih (by omega))

--     apply H.
-- Qed.
--
--
--
-- (** **** Exercise: 4 stars, standard (t_tree)
-- **** 연습문제: 별 4개, 표준 (t_tree)
--
--     What if we wanted to define binary trees as follows, using a
--     constructor that bundles the children and value at a node into a
--     tuple? *)
-- 노드의 자식들과 값을 튜플로 묶어 생성자 하나에 전달하도록 이진 트리를 다음과 같이 정의하면
-- 어떨까?
--
-- Notation "( x , y , .. , z )" := (pair .. (pair x y) .. z) : core_scope.
--
-- Inductive t_tree (X : Type) : Type :=
-- | t_leaf
-- | t_branch : (t_tree X * X * t_tree X) -> t_tree X.
--
-- Arguments t_leaf {X}.
-- Arguments t_branch {X}.
--
-- (** Unfortunately, the automatically-generated induction principle is
--     not as strong as we need. It doesn't introduce induction hypotheses
--     for the subtrees. *)
-- 자동으로 생성되는 귀납 원리는 우리가 쓰려는 목적에는 충분히 강하지 않다. 서브트리에 대한 귀납
-- 가설을 도입해 주지 않기 때문이다.
--
-- Check t_tree_ind.
--
-- (** That will get us in trouble if we want to prove something by
--     induction, such as that [reflect] is an involution. *)
-- 그러면 [reflect]를 두 번 적용하면 원래 트리로 돌아온다는 성질처럼 귀납법이 필요한 사실을 증명할
-- 때 문제가 생긴다.
--
-- Fixpoint reflect {X : Type} (t : t_tree X) : t_tree X :=
--   match t with
--   | t_leaf => t_leaf
--   | t_branch (l, v, r) => t_branch (reflect r, v, reflect l)
--   end.
--

inductive TTree (α : Type) where
  | leaf
  | branch (children : TTree α × α × TTree α)
def reflect : TTree α → TTree α
  | .leaf => .leaf
  | .branch (l, v, r) => .branch (reflect r, v, reflect l)

#check TTree.rec
-- Lean에서는 재귀 인수가 곱 속에 있을 때의 귀납 가설을 위 recursor의 타입에서 확인할 수 있다.

-- Theorem reflect_involution : forall (X : Type) (t : t_tree X),
--     reflect (reflect t) = t.
-- Proof.
--   intros X t. induction t.
--   - reflexivity.
--   - destruct p as [[l v] r]. simpl. Abort.
--
-- 한 번의 경우 분석으로는 두 서브트리에서 reflect를 두 번 적용한 결과를 계산할 수 없다.
#check_failure (show ∀ t : TTree Nat, reflect (reflect t) = t from by
  intro t
  cases t with
  | leaf => rfl
  | branch children =>
    rcases children with ⟨l, x, r⟩
    rfl)

-- (** We get stuck, because we have no inductive hypothesis for [l] or
--     [r]. So, we need to define our own custom induction principle, and
--     use it to complete the proof.
-- [l]과 [r]에 대한 귀납 가설이 없어 증명이 막힌다. 따라서 필요한 귀납 원리를 직접 정의한 다음
-- 그것으로 증명을 마쳐야 한다.
--
--     First, define the type of the induction principle that you want to
--     use. There are many possible answers. Recall that you can use
--     [match] as part of the definition. *)
-- 먼저 사용할 귀납 원리의 타입을 정의하라. 답은 여러 가지일 수 있다. 정의 안에 [match]를 사용할
-- 수도 있다는 점을 떠올려라.
--
-- Definition better_t_tree_ind_type : Prop
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- (** Second, define the induction principle by giving a term of that
--     type. Use the examples about [nat], above, as models. *)
-- 다음으로 그 타입을 갖는 항을 작성해 귀납 원리를 정의하라. 위에서 본 [nat]의 예를 참고하라.
--
-- Definition better_t_tree_ind : better_t_tree_ind_type
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--

def better_t_tree_ind_type : Prop := by sorry
def better_t_tree_ind : better_t_tree_ind_type := by sorry

-- (** Finally, prove the theorem. If [induction...using] gives you an
--     error about "Cannot recognize an induction scheme", don't worry
--     about it. The [induction] tactic is picky about the shape of the
--     theorem you pass to it, but it doesn't give you much information
--     to debug what is wrong about that shape.  You can use [apply]
--     instead, as we saw at the beginning of this file. *)
-- 마지막으로 정리를 증명하라. [induction...using]에서 “Cannot recognize an induction scheme”
-- 오류가 나더라도 당황할 필요는 없다. [induction]은 전달하는 정리의 형태에 까다롭지만, 어디가
-- 잘못되었는지는 자세히 알려 주지 않는다. 파일 첫머리에서 보았듯 [apply]를 대신 써도 된다.
--
-- Theorem reflect_involution : forall (X : Type) (t : t_tree X),
--     reflect (reflect t) = t.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
--

theorem reflect_involution (t : TTree α) : reflect (reflect t) = t := by sorry

-- (* 2026-08-24 10:03 *)

end LF.IndPrinciples
