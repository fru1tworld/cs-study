import SoftwareFoundation.«07_SECF».ch01_Noninterference

-- (** * StaticIFC: Information-Flow-Control Type Systems *)
-- * StaticIFC: 정보 흐름 제어 타입 시스템
-- 
-- Set Warnings "-notation-overridden,-parsing".
-- Set Warnings "-deprecated-hint-without-locality".
-- From Stdlib Require Import Strings.String.
-- From SECF Require Import Maps.
-- From Stdlib Require Import Bool.Bool.
-- From Stdlib Require Import Arith.Arith.
-- From Stdlib Require Import Arith.EqNat.
-- From Stdlib Require Import Arith.PeanoNat. Import Nat.
-- From Stdlib Require Import Lia.
-- From SECF Require Import Imp.
-- From SECF Require Import Noninterference.
-- From Stdlib Require Import List. Import ListNotations.
-- Set Default Goal Selector "!".
-- Open Scope label_scope.
-- 
-- (* ################################################################# *)
-- (** * Noninterference recap and more *)
-- * 비간섭성을 다시 살펴보기
-- 
-- (** As explained in the [Noninterference] chapter, data
--     confidentiality is most often expressed formally as a property
--     called _noninterference_. *)
-- [Noninterference] 장에서 설명했듯 데이터 기밀성을 형식적으로 나타낼 때 가장 흔히 쓰는 성질이
-- _비간섭성_이다.
-- 
-- (** To formalize noninterference for Imp programs, we partitioned the
--     variables as either [public] or [secret] using a total map
--     [L : label_map] assigning each variable a label: *)
-- Imp 프로그램의 비간섭성을 형식화할 때는 모든 변수에 라벨을 부여하는 전체 맵 [L : label_map]을
-- 사용해 변수를 [public]과 [secret]으로 분류했다.
-- 
-- Print label. (* = Inductive label := public | secret *)
-- Print label_map. (* = total_map label = string -> label *)
-- 
-- (** For simplicity, we assume that the label of each variable is
--     assigned once and for all, and cannot change during execution. *)
-- 간단히 하기 위해 각 변수의 라벨은 한 번 정하면 실행 중에는 바뀌지 않는다고 가정한다.
-- 
-- (** We assume a noninterference attacker that can observe the
--     final values of public variables, but not of secret ones.
--     This may not sound particularly realistic, but:
-- 비간섭성에서 가정하는 공격자는 공개 변수의 최종값만 볼 수 있고 비밀 변수의 값은 볼 수 없다.
-- 그다지 현실적으로 들리지 않을 수도 있지만 이 모델을 쓰는 이유가 있다.
--     - as is, Imp doesn't have any other notion of outputs, so we use
--       this model to keep things simple in the beginning, before we
--       add more realistic outputs (e.g. an output command or side-channels);
-- - 현재 Imp에는 다른 형태의 출력이 없다. 출력 명령이나 부채널처럼 더 현실적인 출력을 추가하기
-- 전에 이 모델로 간단히 시작한다.
--     - in an imperative language like Imp, being able to reason about
--       how secrets influence the state will remain technically
--       necessary even once we add more realistic forms of output. *)
-- - Imp 같은 명령형 언어에서는 더 현실적인 출력을 추가한 뒤에도 비밀값이 상태에 어떤 영향을
-- 미치는지 추론할 수 있어야 한다.
-- 
-- (** We formalized this as a notion of _publicly equivalent states_
--     that agree on the values of all public variables: *)
-- 이 관찰 모델을 형식화하기 위해 모든 공개 변수의 값이 일치하는 두 상태를 _공개 관점에서 동치인
-- 상태_로 정의했다.
-- 
-- Print pub_equiv.
-- (* fun L s1 s2 => forall x : string, L x = public -> s1 x = s2 x *)
-- 
-- (** For any label map [L], [pub_equiv L] is an equivalence relation
--     on states, so reflexive, symmetric, and transitive. *)
-- 어떤 라벨 맵 [L]을 쓰더라도 [pub_equiv L]은 상태 사이의 동치 관계이므로 반사성, 대칭성, 추이성을
-- 만족한다.
-- 
-- (** These three lemmas ([pub_equiv_refl], [pub_equiv_sym], and
--     [pub_equiv_trans]) are proved in the [Noninterference] chapter. *)
-- 이 세 보조정리 [pub_equiv_refl], [pub_equiv_sym], [pub_equiv_trans]는 [Noninterference]에서
-- 증명했다.
-- 
-- (** Program [c] is (termination-insensitive) _noninterferent_ if
--     for any two terminating program runs from two publicly equivalent
--     initial states [s1] and [s2], the obtained final states [s1'] and
--     [s2'] are also publicly equivalent. *)
-- 프로그램 [c]가 (종료 비민감) _비간섭성_을 만족한다는 것은 공개 관점에서 동치인 두 초기 상태 [s1]과
-- [s2]에서 시작한 두 실행이 모두 종료하면 최종 상태 [s1']과 [s2']도 공개 관점에서 동치라는 뜻이다.
-- 
-- Print noninterferent_com. (* [[
-- fun L c => forall s1 s2 s1' s2',
--   pub_equiv L s1 s2 ->
--   s1 =[ c ]=> s1' ->
--   s2 =[ c ]=> s2' ->
--   pub_equiv L s1' s2'. ]]
-- *)
-- 
-- (** Intuitively, changing the value of the secret variables in the
--     initial state (as allowed by [pub_equiv L s1 s2]) should lead to
--     no change in the final value of the public variables (as required
--     by [pub_equiv L s1' s2']). *)
-- [pub_equiv L s1 s2]는 비밀 변수의 초기값이 달라도 된다고 허용한다. 그래도 [pub_equiv L s1' s2']가
-- 요구하듯 공개 변수의 최종값은 달라지지 않아야 한다.
-- 
-- (** For instance, consider the following command
--     (taken from [Noninterference]): *)
-- 예를 들어 [Noninterference]에서 가져온 다음 명령을 보자.
-- 
-- Print secure_com. (* = <{ X := X+1; Y := (X-1)+Y*2 }> *)
-- 
-- (** Assuming that variable [X] is public and variable [Y] is secret,
--     we have stated noninterference for [secure_com] as follows: *)
-- 변수 [X]가 공개이고 변수 [Y]가 비밀이라고 가정했을 때 [secure_com]의 비간섭성을 다음과 같이
-- 서술했다.
-- 
-- Print LXP. (* = (X !-> public; __ !-> secret) *)
-- 
-- Check noninterferent_secure_com_a_bit_harder :
--   noninterferent_com LXP secure_com.
-- 
-- (** We have already proved that [secure_com] is indeed noninterferent
--     directly using the semantics (in [Noninterference]).
--     This proof was manual though, while in this chapter we will show
--     how this proof can be done syntactically and automatically
--     using several _information-flow-control_ (IFC) type systems that
--     enforce noninterference for all well-typed programs
--     [Sabelfeld and Myers 2003] (in Bib.v). *)
-- [Noninterference]에서는 의미론을 직접 사용해 [secure_com]의 비간섭성을 손으로 증명했다. 이
-- 장에서는 타입 규칙을 만족하는 모든 프로그램에 비간섭성을 보장하는 여러 _정보 흐름 제어_(IFC)
-- 타입 시스템을 사용한다. 이를 이용하면 프로그램의 구문을 검사하는 것만으로 같은 증명을 자동화할
-- 수 있다([Sabelfeld and Myers 2003], Bib.v 참고).
-- 
-- (** To understand what kinds of information leaks an IFC type system
--     has to prevent, let us look at programs that are _not_ noninterferent.
--     For instance, a program that reads the contents of a secret
--     variable and uses that to change the value of a public variable is
--     unlikely to be noninterferent. We call this an _explicit flow_ and
--     all our type systems will prevent _all_ explicit flows.
-- IFC 타입 시스템이 어떤 정보 유출을 막아야 하는지 알아보기 위해 비간섭성을 _만족하지 않는_
-- 프로그램을 살펴보자. 비밀 변수를 읽어 그 값으로 공개 변수를 바꾸는 프로그램은 비간섭성을
-- 깨뜨리기 쉽다. 이런 흐름을 _명시적 흐름_이라고 한다. 이 장의 타입 시스템들은 이런 명시적 흐름을
-- _모두_ 막는다.
-- 
--     Here is a program that has an explicit flow, which in this case
--     breaks noninterference (as we also proved in
--     [Noninterference]): *)
-- 다음은 명시적 흐름이 있는 프로그램이다. [Noninterference]에서 이미 증명했듯 이 경우에는 실제로
-- 비간섭성이 깨진다.
-- 
-- Print insecure_com1.
-- (* = <{ X := Y+1; (* <- bad explicit flow! *)
--         Y := (X-1)+Y*2 }> *)
-- 
-- Lemma interferent_com_insecure_com1 :
--   ~noninterferent_com LXP insecure_com1.
-- Proof.
--   unfold noninterferent_com, insecure_com1. intros Hni.
--   assert (H1 : (Y !-> 0) =[ X := Y+1; Y := (X-1)+Y*2 ]=>
--                (Y !-> 0; X !-> 1; Y !-> 0)).
--   { eapply E_Seq; apply E_Asgn; reflexivity. }
--   assert (H2 : (Y !-> 1) =[ X := Y+1; Y := (X-1)+Y*2 ]=>
--                (Y !-> 3; X !-> 2; Y !-> 1)).
--   { eapply E_Seq; apply E_Asgn; reflexivity. }
--   assert (Heq : pub_equiv LXP (Y !-> 0) (Y !-> 1)).
--   { intros x Hx. apply LXP_public in Hx. subst. reflexivity. }
--   specialize (Hni _ _ _ _ Heq H1 H2 X LXPX).
--   (* Computing the final values of [X] yields contradiction [1 = 2] *)
-- [X]의 최종값을 계산하면 [1 = 2]라는 모순이 나온다.
--   unfold t_update in Hni. simpl in Hni. discriminate Hni.
-- Qed.
-- 
-- (** Explicit flows are not the only way to leak secrets though: one
--     can also leak secrets using the control flow of the program, by
--     branching on secrets and then assigning to public variables. We
--     call these leaks _implicit flows_. *)
-- 비밀은 명시적 흐름 이외의 경로로도 유출될 수 있다. 비밀값을 기준으로 분기한 뒤 공개 변수에 값을
-- 대입하면 프로그램의 제어 흐름을 통해 비밀이 드러나기도 한다. 이런 흐름을 _암시적 흐름_이라고
-- 한다.
-- 
-- Print insecure_com2.
-- (* = <{ if Y = 0
--         then Y := 42
--         else X := X+1 (* <- bad implicit flow! *)
-- 분기 조건에서 대입으로 흘러가는 허용되지 않은 암시적 정보 흐름이다.
--         end }> *)
-- 
-- (** Here the expression [X+1] we are assigning to [X] is public
--     information, but we are doing this assignment after we branched on
--     a secret condition [Y = 0], so we are indirectly leaking
--     information about the value of [Y]. In this case we can infer that
--     if [X] gets incremented the value of [Y] is not [0]. This program
--     is insecure, so it will be rejected by our type systems, which
--     enforce noninterference by also preventing _all_ implicit flows. *)
-- [X]에 대입하는 식 [X+1] 자체는 공개 정보다. 하지만 이 대입을 실행할지가 비밀 조건 [Y = 0]에 따라
-- 결정되므로 [Y]의 값에 관한 정보가 간접적으로 드러난다. 이 예에서는 [X]가 증가했다면 [Y]의 값이
-- [0]이 아니었다고 추론할 수 있다. 이 프로그램은 안전하지 않다. 이 장의 타입 시스템은 암시적
-- 흐름도 _모두_ 막아 비간섭성을 강제하므로 이 프로그램을 거부한다.
-- 
-- Lemma interferent_insecure_com2_a_bit_harder :
--   ~noninterferent_com LXP insecure_com2.
-- Proof.
--   unfold noninterferent_com, insecure_com2. intros Hni.
--   assert (H1 : (Y !-> 0) =[ if Y = 0 then Y := 42 else X := X+1 end ]=>
--                (Y !-> 42; Y !-> 0)).
--   { apply E_IfTrue; [reflexivity | apply E_Asgn; reflexivity]. }
--   assert (H2 : (Y !-> 1) =[ if Y = 0 then Y := 42 else X := X+1 end ]=>
--                (X !-> 1; Y !-> 1)).
--   { apply E_IfFalse; [reflexivity | apply E_Asgn; reflexivity]. }
--   assert (Heq : pub_equiv LXP (Y !-> 0) (Y !-> 1)).
--   { intros x Hx. apply LXP_public in Hx. subst. reflexivity. }
--   specialize (Hni _ _ _ _ Heq H1 H2 X LXPX).
--   (* Computing the final values of [X] yields contradiction [0 = 1] *)
-- [X]의 최종값을 계산하면 [0 = 1]이라는 모순이 나온다.
--   unfold t_update in Hni. simpl in Hni. discriminate Hni.
-- Qed.
-- 
-- (** Our noninterference theorems will show that preventing all explicit
--     and implicit flows is _sufficient_ for enforcing noninterference. *)
-- 이어지는 비간섭성 정리들은 명시적 흐름과 암시적 흐름을 모두 막는 것이 비간섭성을 보장하는
-- _충분조건_임을 보여 준다.
-- 
-- (** Not all explicit/implicit flows break noninterference though.
--     Here is a program that is noninterferent, even though it contains
--     both an explicit and an implicit flow: *)
-- 하지만 명시적 흐름이나 암시적 흐름이 있다고 해서 언제나 비간섭성이 깨지지는 않는다. 다음
-- 프로그램은 두 흐름을 모두 포함하면서도 비간섭성을 만족한다.
-- 
-- Definition secure_com2 :=
--   <{ if Y = 0
--      then X := Y (* <- harmless explicit flow *)
--      else X := 0 (* <- harmless implicit flow *)
--      end }>.
-- 
-- (** Despite the explicit and the implicit flow, this program always
--     assigns [0] to [X], so no secret is leaked. We first prove
--     semantically that this program always leaves [X] set to [0]: *)
-- 이 프로그램은 명시적 흐름과 암시적 흐름이 있지만 언제나 [X]에 [0]을 대입하므로 비밀이 새어
-- 나가지 않는다. 우선 실행이 끝나면 [X]의 값이 항상 [0]이라는 사실을 의미론으로 증명한다.
-- 
-- Lemma secure_com2_leaves_X_eq_0 : forall s s',
--   s =[ secure_com2 ]=> s' -> s' X = 0.
-- Proof.
--   unfold secure_com2. intros s s' H.
--   invert H.
--   - (* then branch: [X := Y], but the guard says [Y = 0] *)
-- then 분기에서는 [X := Y]를 실행하지만 분기 조건에 의해 [Y = 0]이다.
--     invert H6. simpl. rewrite t_update_eq.
--     simpl in H5. rewrite Nat.eqb_eq in H5. apply H5.
--   - (* else branch: [X := 0] *)
-- else 분기에서는 [X := 0]을 실행한다.
--     invert H6. simpl. rewrite t_update_eq. reflexivity.
-- Qed.
-- 
-- (** From this it follows that [secure_com2] is noninterferent: *)
-- 여기서 [secure_com2]의 비간섭성이 따라온다.
-- 
-- Lemma noninterference_secure_com2 :
--   noninterferent_com LXP secure_com2.
-- Proof.
--   unfold noninterferent_com, pub_equiv.
--   intros s1 s2 s1' s2' H H1 H2 x Hx.
--   (* [LXP_public] is proved in the [Noninterference] chapter *)
-- [LXP_public]은 [Noninterference] 장에서 증명했다.
--   apply LXP_public in Hx. subst.
--   apply secure_com2_leaves_X_eq_0 in H1. rewrite H1.
--   apply secure_com2_leaves_X_eq_0 in H2. rewrite H2.
--   reflexivity.
-- Qed.
-- 
-- (** Still, our type systems will reject programs containing any
--     explicit or implicit flows, this one included. C'est la vie!
--     Statically ensuring any non-trivial semantic property of programs
--     is undecidable (Rice's theorem), and noninterference is definitely
--     not trivial, so we need to statically overapproximate. *)
-- 그래도 이 장의 타입 시스템은 명시적 흐름이나 암시적 흐름이 하나라도 있는 프로그램을 거부한다. 이
-- 예도 마찬가지다. 라이스 정리에 따르면 프로그램의 자명하지 않은 의미론적 성질을 정적으로 판정하는
-- 문제는 결정 불가능하다. 비간섭성도 자명한 성질이 아니므로 정적 분석에서는 유출 가능성을
-- 보수적으로 잡아야 한다.
-- 
-- (** **** Exercise: 2 stars, standard (noninterferent_secure_com1') *)
-- **** 연습문제: 별 2개, 표준 (noninterferent_secure_com1')
-- 
-- (** As shown above, not all explicit flows break noninterference. As
--     another example, the following variant of [insecure_com1] is
--     noninterferent even though it has an explicit flow. The reason for
--     this is that the variable [X] is overwritten with public
--     information in a subsequent assignment and our noninterference
--     attacker only observes the _final_ values of public variables. *)
-- 앞에서 보았듯 모든 명시적 흐름이 비간섭성을 깨뜨리지는 않는다. 다음은 [insecure_com1]을 변형한
-- 또 다른 예로, 명시적 흐름이 있어도 비간섭성을 만족한다. 뒤이은 대입이 [X]를 공개 정보로
-- 덮어쓰며, 여기서 가정하는 공격자는 공개 변수의 _최종값_만 관찰하기 때문이다.
-- 
-- Definition secure_com1' : com :=
--   <{ X := Y+1; (* <- harmless explicit flow *)
--      Y := X+Y*2;
--      X := 42 (* <- X is overwritten afterwards *) }>.
-- 
-- (** Prove that the final value of [X] is the constant [42] in any
--     execution: *)
-- 어떤 실행에서든 [X]의 최종값이 상수 [42]임을 증명하라.
-- 
-- Lemma secure_com1'_leaves_X_eq_42 : forall s s',
--   s =[ secure_com1' ]=> s' -> s' X = 42.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** Using this prove that [secure_com1'] is noninterferent: *)
-- 이 사실을 사용해 [secure_com1']가 비간섭성을 만족함을 증명하라.
-- 
-- Lemma noninterferent_secure_com1' :
--   noninterferent_com LXP secure_com1'.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Type system for labeling expressions *)
-- * 식에 라벨을 붙이는 타입 시스템
-- 
-- (** We will build IFC type systems that prevent all explicit and
--     implicit flows in order to statically enforce noninterference.
-- 명시적 흐름과 암시적 흐름을 모두 막음으로써 비간섭성을 정적으로 강제하는 IFC 타입 시스템들을
-- 만들어 보자.
-- 
--     Let's start with a simple component of such type systems, an IFC
--     type system for arithmetic expressions: our typing judgement
--     [L |-a- a \in l] specifies the label [l] of an arithmetic
--     expression [a] in terms of the labels of the variables it reads.
-- 먼저 간단한 구성 요소인 산술식용 IFC 타입 시스템부터 시작한다. 타이핑 판단 [L |-a- a \in l]은
-- 산술식 [a]가 읽는 변수들의 라벨을 바탕으로 그 식의 라벨 [l]을 지정한다.
-- 
--     In particular, [L |-a- a \in public] says that expression [a] only
--     reads public variables, so it computes a public value.  [L |-a- a
--     \in secret] says that expression [a] reads some secret variable,
--     so it computes a value that may depend on secrets. *)
-- 구체적으로 [L |-a- a \in public]은 식 [a]가 공개 변수만 읽으므로 공개 값을 계산한다는 뜻이다.
-- [L |-a- a \in secret]은 식 [a]가 비밀 변수를 하나 이상 읽으므로 결과가 비밀값에 의존할 수 있다는
-- 뜻이다.
-- 
-- (** Here are some examples:
-- 몇 가지 예를 보자.
--     - For a constant [n] the label is [public], so
--       [L |-a- n \in public].
-- - 상수 [n]의 라벨은 [public]이므로 [L |-a- n \in public]이다.
--     - For a variable [X] we just look up its label in L, so
--       [L |-a- X \in (L X)].
-- - 변수 [X]의 라벨은 L에서 조회하면 되므로 [L |-a- X \in (L X)]이다.
--     - Given variable [X1] with label [l1] and variable [X2] with
--       label [l2], what should be the label of [X1 + X2] though? *)
-- - 변수 [X1]의 라벨이 [l1]이고 변수 [X2]의 라벨이 [l2]라면 [X1 + X2]의 라벨은 무엇이어야 할까?
-- 
-- (* ================================================================= *)
-- (** ** Combining labels *)
-- ** 라벨 합치기
-- 
-- (** We need a way to combine the labels of two sub-expressions, which
--     we call the _join_ (or least upper bound) of the two labels: *)
-- 두 부분식의 라벨을 합치는 방법이 필요하다. 이렇게 얻는 라벨을 두 라벨의 _조인_(최소 상계)이라고
-- 한다.
-- 
-- Definition join (l1 l2 : label) : label :=
--   match l1 with
--   | public => l2
--   | secret => secret
--   end.
-- 
-- (** If we add up two expressions [e1] labeled [l1] and [e2] labeled
--     [l2], the result of the addition will be labeled [join l1 l2],
--     which is public iff [l1] is public _and_ [l2] is public: *)
-- 라벨이 [l1]인 식 [e1]과 라벨이 [l2]인 식 [e2]를 더하면 그 합의 라벨은 [join l1 l2]다. 이 라벨이
-- 공개일 필요충분조건은 [l1]과 [l2]가 _모두_ 공개라는 것이다.
-- 
-- Lemma join_public_iff : forall {l1 l2},
--   join l1 l2 = public <-> l1 = public /\ l2 = public.
-- Proof.
--   intros [|] [|]; split; intros H; try discriminate H;
--     try destruct H; auto.
-- Qed.
-- 
-- (** The [join] operation is commutative, associative, and idempotent,
--     so the labels together with [join] form a _join-semilattice_. *)
-- [join]은 교환법칙, 결합법칙, 멱등법칙을 만족한다. 따라서 라벨들의 집합과 [join] 연산은 _조인
-- 반격자_를 이룬다.
-- 
-- Lemma join_commutative : forall {l1 l2},
--   join l1 l2 = join l2 l1.
-- Proof. intros l1 l2. destruct l1; destruct l2; reflexivity. Qed.
-- 
-- Lemma join_assoc : forall {l1 l2 l3},
--   join l1 (join l2 l3) = join (join l1 l2) l3.
-- Proof. intros l1 l2 l3. destruct l1; reflexivity. Qed.
-- 
-- Lemma join_idem : forall {l},
--   join l l = l.
-- Proof. intros [|]; reflexivity. Qed.
-- 
-- Lemma join_public : forall {l1 l2},
--   join l1 l2 = public -> l1 = public /\ l2 = public.
-- Proof. intros l1 l2 H. apply join_public_iff. apply H. Qed.
-- 
-- Lemma join_public_l : forall {l},
--   join public l = l.
-- Proof. reflexivity. Qed.
-- 
-- Lemma join_public_r : forall {l},
--   join l public = l.
-- Proof. intros l. rewrite join_commutative. reflexivity. Qed.
-- 
-- Lemma join_secret_l : forall {l},
--   join secret l = secret.
-- Proof. reflexivity. Qed.
-- 
-- Lemma join_secret_r : forall {l},
--   join l secret = secret.
-- Proof. intros l. rewrite join_commutative.  reflexivity. Qed.
-- 
-- (* ================================================================= *)
-- (** ** Typing of arithmetic expressions *)
-- ** 산술식의 타이핑
-- 
-- (** We now define a set of rules for the IFC typing relation for
--     arithmetic expressions [L |-a- a \in l], which we read as follows:
--     "given the label map [L] expression [a] has label [l]:" *)
-- 이제 산술식의 IFC 타이핑 관계 [L |-a- a \in l]를 정의하는 규칙을 정한다. 이 판단은 ‘라벨 맵 [L]이
-- 주어졌을 때 식 [a]의 라벨은 [l]이다’라고 읽는다.
-- 
-- (**
--                           -------------------                  (T_Num)
--                           L |-a- n \in public
-- 
--                            -----------------                    (T_Id)
--                            L |-a- X \in L X
-- 
--                   L |-a- a1 \in l1    L |-a- a2 \in l2
--                   ------------------------------------        (T_Plus)
--                       L |-a- a1+a2 \in join l1 l2
-- 
--                   L |-a- a1 \in l1    L |-a- a2 \in l2
--                   ------------------------------------       (T_Minus)
--                       L |-a- a1-a2 \in join l1 l2
-- 
--                   L |-a- a1 \in l1    L |-a- a2 \in l2
--                   ------------------------------------        (T_Mult)
--                       L |-a- a1*a2 \in join l1 l2
-- *)
-- 
-- Reserved Notation "L '|-a-' a \in l" (at level 40).
-- 
-- Inductive aexp_has_label (L:label_map) : aexp -> label -> Prop :=
--   | T_Num : forall n,
--        L |-a- (ANum n) \in public
--   | T_Id : forall X,
--        L |-a- (AId X) \in (L X)
--   | T_Plus : forall a1 l1 a2 l2,
--        L |-a- a1 \in l1 ->
--        L |-a- a2 \in l2 ->
--        L |-a- <{ a1 + a2 }> \in (join l1 l2)
--   | T_Minus : forall a1 l1 a2 l2,
--        L |-a- a1 \in l1 ->
--        L |-a- a2 \in l2 ->
--        L |-a- <{ a1 - a2 }> \in (join l1 l2)
--   | T_Mult : forall a1 l1 a2 l2,
--        L |-a- a1 \in l1 ->
--        L |-a- a2 \in l2 ->
--        L |-a- <{ a1 * a2 }> \in (join l1 l2)
-- 
-- where "L '|-a-' a '\in' l" := (aexp_has_label L a l).
-- 
-- (* ================================================================= *)
-- (** ** Computing labels of arithmetic expressions *)
-- ** 산술식의 라벨 계산
-- 
-- (** Beyond _specifying_ when an expression has a certain label as an
--     inductive relation, we can also easily _compute_ the label of an
--     expression: *)
-- 어떤 식에 특정 라벨이 붙는 조건을 귀납적 관계로 _명세_할 수 있을 뿐 아니라 그 식의 라벨을 직접
-- _계산_하기도 쉽다.
-- 
-- Fixpoint label_of_aexp (L:label_map) (a:aexp) : label :=
--   match a with
--   | ANum n => public
--   | AId X => L X
--   | <{ a1 + a2 }>
--   | <{ a1 - a2 }>
--   | <{ a1 * a2 }> => join (label_of_aexp L a1) (label_of_aexp L a2)
--   end.
-- 
-- Lemma label_of_aexp_sound : forall L a,
--     L |-a- a \in label_of_aexp L a.
-- Proof. intros L a. induction a; constructor; eauto. Qed.
-- 
-- Lemma label_of_aexp_unique : forall L a l,
--   L |-a- a \in l ->
--   l = label_of_aexp L a.
-- Proof.
--   intros L a l H. induction H; simpl in *; subst; auto.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Noninterference by typing for arithmetic expressions *)
-- ** 타이핑으로 보이는 산술식의 비간섭성
-- 
-- Theorem noninterferent_aexp : forall {L s1 s2 a},
--   pub_equiv L s1 s2 ->
--   L |-a- a \in public ->
--   aeval s1 a = aeval s2 a.
-- Proof.
--   intros L s1 s2 a Heq Ht. remember public as l.
--   induction Ht; simpl.
--   - reflexivity.
--   - apply Heq. apply Heql.
--   - destruct (join_public Heql) as [H1 H2].
--     rewrite (IHHt1 H1). rewrite (IHHt2 H2). reflexivity.
--   - destruct (join_public Heql) as [H1 H2].
--     rewrite (IHHt1 H1). rewrite (IHHt2 H2). reflexivity.
--   - destruct (join_public Heql) as [H1 H2].
--     rewrite (IHHt1 H1). rewrite (IHHt2 H2). reflexivity.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Typing of Boolean expressions *)
-- ** 불리언 식의 타이핑
-- 
-- (**
--                          ----------------------               (T_True)
--                          L |-b- true \in public
-- 
--                          -----------------------             (T_False)
--                          L |-b- false \in public
-- 
--                   L |-a- a1 \in l1    L |-a- a2 \in l2
--                   ------------------------------------          (T_Eq)
--                       L |-b- a1=a2 \in join l1 l2
-- 
-- ...
-- 
--                              L |-b- b \in l
--                             ---------------                    (T_Not)
--                             L |-b- ~b \in l
-- 
--                   L |-b- b1 \in l1    L |-b- b2 \in l2
--                   ------------------------------------         (T_And)
--                       L |-b- b1&&b2 \in join l1 l2
-- *)
-- 
-- Reserved Notation "L '|-b-' b \in l" (at level 40).
-- 
-- Inductive bexp_has_label (L:label_map) : bexp -> label -> Prop :=
--   | T_True :
--        L |-b- <{ true }> \in public
--   | T_False :
--        L |-b- <{ false }> \in public
--   | T_Eq : forall a1 l1 a2 l2,
--        L |-a- a1 \in l1 ->
--        L |-a- a2 \in l2 ->
--        L |-b- <{ a1 = a2 }> \in (join l1 l2)
--   | T_Neq : forall a1 l1 a2 l2,
--        L |-a- a1 \in l1 ->
--        L |-a- a2 \in l2 ->
--        L |-b- <{ a1 <> a2 }> \in (join l1 l2)
--   | T_Le : forall a1 l1 a2 l2,
--        L |-a- a1 \in l1 ->
--        L |-a- a2 \in l2 ->
--        L |-b- <{ a1 <= a2 }> \in (join l1 l2)
--   | T_Gt : forall a1 l1 a2 l2,
--        L |-a- a1 \in l1 ->
--        L |-a- a2 \in l2 ->
--        L |-b- <{ a1 > a2 }> \in (join l1 l2)
--   | T_Not : forall b l,
--        L |-b- b \in l ->
--        L |-b- <{ ~b }> \in l
--   | T_And : forall b1 l1 b2 l2,
--        L |-b- b1 \in l1 ->
--        L |-b- b2 \in l2 ->
--        L |-b- <{ b1 && b2 }> \in (join l1 l2)
-- 
-- where "L '|-b-' b '\in' l" := (bexp_has_label L b l).
-- 
-- (* ================================================================= *)
-- (** ** Computing labels of boolean expressions *)
-- ** 불리언 식의 라벨 계산
-- 
-- Fixpoint label_of_bexp (L:label_map) (a:bexp) : label :=
--   match a with
--   | <{ true }> | <{ false }> => public
--   | <{ a1 = a2 }>
--   | <{ a1 <> a2 }>
--   | <{ a1 <= a2 }>
--   | <{ a1 > a2 }> => join (label_of_aexp L a1) (label_of_aexp L a2)
--   | <{ ~b }> => label_of_bexp L b
--   | <{ b1 && b2 }> => join (label_of_bexp L b1) (label_of_bexp L b2)
--   end.
-- 
-- Lemma label_of_bexp_sound : forall L b,
--     L |-b- b \in label_of_bexp L b.
-- Proof.
--   intros L b. induction b; constructor;
--     eauto using label_of_aexp_sound. Qed.
-- 
-- Lemma label_of_bexp_unique : forall L b l,
--   L |-b- b \in l ->
--   l = label_of_bexp L b.
-- Proof.
--   intros L a l H.
--   induction H as [ | | a1 l1 a2 l2 H1 H2
--                      | a1 l1 a2 l2 H1 H2
--                      | a1 l1 a2 l2 H1 H2
--                      | a1 l1 a2 l2 H1 H2
--                      | b l H1
--                      | b1 l1 b2 l2 H1 H2];
--   try apply label_of_aexp_unique in H1;
--   try apply label_of_aexp_unique in H2; subst; reflexivity.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Noninterference by typing for Boolean expressions *)
-- ** 타이핑으로 보이는 불리언 식의 비간섭성
-- 
-- Theorem noninterferent_bexp : forall {L s1 s2 b},
--   pub_equiv L s1 s2 ->
--   L |-b- b \in public ->
--   beval s1 b = beval s2 b.
-- Proof.
--   intros L s1 s2 b Heq Ht. remember public as l.
--   induction Ht; simpl; try reflexivity;
--     try (destruct (join_public Heql) as [H1 H2];
--          rewrite H1 in *; rewrite H2 in *).
--   - rewrite (noninterferent_aexp Heq H).
--     rewrite (noninterferent_aexp Heq H0).
--     reflexivity.
--   - rewrite (noninterferent_aexp Heq H).
--     rewrite (noninterferent_aexp Heq H0).
--     reflexivity.
--   - rewrite (noninterferent_aexp Heq H).
--     rewrite (noninterferent_aexp Heq H0).
--     reflexivity.
--   - rewrite (noninterferent_aexp Heq H).
--     rewrite (noninterferent_aexp Heq H0).
--     reflexivity.
--   - rewrite (IHHt Heql). reflexivity.
--   - rewrite (IHHt1 Logic.eq_refl).
--     rewrite (IHHt2 Logic.eq_refl). reflexivity.
-- Qed.
-- 
-- (* ################################################################# *)
-- (** * Restrictive type system preventing branching on secrets *)
-- * 비밀값에 따른 분기를 금지하는 제한적 타입 시스템
-- 
-- (** For commands, we start with a simple type system that doesn't
--     allow any branching on secrets, which is so strong that on its own
--     it prevents all implicit flows. *)
-- 명령에 대해서는 비밀값에 따른 분기를 전혀 허용하지 않는 간단한 타입 시스템부터 살펴본다. 이
-- 조건은 그 자체로 모든 암시적 흐름을 막을 만큼 강하다.
-- 
-- (** For preventing explicit flows for assignments, we need to define
--     when it is okay for information to flow from an expression with
--     label [l1] to a variable with label [l2]. *)
-- 대입에서 명시적 흐름을 막으려면 라벨이 [l1]인 식에서 라벨이 [l2]인 변수로 정보가 흘러도 되는
-- 조건을 정해야 한다.
-- 
-- Definition can_flow (la lx : label) : bool :=
--   match la, lx with
--   | secret, public => false
--   | _, _ => true
--   end.
-- 
-- (** [can_flow la lx] is only [false] when [la = secret] and
--     [lx = public], which disallows that the value of secret
--     expressions be assigned to public variables. This allows public
--     information to flow everywhere, and secret information to flow to
--     secret variables. *)
-- [can_flow la lx]는 [la = secret]이면서 [lx = public]일 때만 [false]다. 따라서 비밀 식의 값을
-- 공개 변수에 대입할 수 없다. 공개 정보는 어디로든 흐를 수 있고 비밀 정보는 비밀 변수로 흐를 수
-- 있다.
-- 
-- (** Formally, [can_flow l1 l2] holds precisely when the source label
--     [l1] is public or the target label [l2] is secret. We use this
--     characterization below to case split on why an assignment was
--     accepted by our type systems: *)
-- [can_flow l1 l2]가 성립할 필요충분조건은 출발 라벨 [l1]이 공개이거나 도착 라벨 [l2]가 비밀인
-- 것이다. 아래에서는 이 성질을 사용해 타입 시스템이 대입을 허용한 이유에 따라 경우를 나눈다.
-- 
-- Lemma can_flow_true_iff : forall {l1 l2},
--   can_flow l1 l2 = true <-> l1 = public \/ l2 = secret.
-- Proof.
--   intros l1 l2. split.
--   - intros H. destruct l1.
--     + left. reflexivity.
--     + right. destruct l2.
--       * discriminate H.
--       * reflexivity.
--   - intros [H | H]; subst.
--     + reflexivity.
--     + destruct l1; reflexivity.
-- Qed.
-- 
-- Lemma can_flow_secret_l : forall {l},
--   can_flow secret l = true -> l = secret.
-- Proof.
--   intros l H. destruct l.
--   - discriminate H.
--   - reflexivity.
-- Qed.
-- 
-- Lemma can_flow_refl : forall {l},
--   can_flow l l = true.
-- Proof. intros [|]; reflexivity. Qed.
-- 
-- Lemma can_flow_trans : forall {l1 l2 l3},
--   can_flow l1 l2 = true ->
--   can_flow l2 l3 = true ->
--   can_flow l1 l3 = true.
-- Proof. intros l1 l2 l3 H12 H23.
--   destruct l1; destruct l2; simpl in *; auto. discriminate H12. Qed.
-- 
-- Lemma can_flow_join_1 : forall {l1 l2 l},
--   can_flow (join l1 l2) l = true ->
--   can_flow l1 l = true.
-- Proof. intros l1 l2 l. destruct l1; [reflexivity | auto ]. Qed.
-- 
-- Lemma can_flow_join_2 : forall {l1 l2 l},
--   can_flow (join l1 l2) l = true ->
--   can_flow l2 l = true.
-- Proof. intros l1 l2 l. destruct l1; auto. destruct l2; auto. Qed.
-- 
-- Lemma can_flow_join_l : forall {l1 l2 l},
--   can_flow l1 l = true ->
--   can_flow l2 l = true ->
--   can_flow (join l1 l2) l = true.
-- Proof. intros l1 l2 l H1 H2. destruct l1; simpl in *; auto. Qed.
-- 
-- Lemma can_flow_join_r1 : forall {l l1 l2},
--   can_flow l l1 = true ->
--   can_flow l (join l1 l2) = true.
-- Proof. intros l l1 l2 H. destruct l; destruct l1; simpl in *; auto.
--        discriminate H. Qed.
-- 
-- Lemma can_flow_join_r2 : forall {l l1 l2},
--   can_flow l l2 = true ->
--   can_flow l (join l1 l2) = true.
-- Proof. intros l l1 l2 H. destruct l; destruct l1; simpl in *; auto. Qed.
-- 
-- (** For commands we use the previous relations to define a
--     [cf_well_typed] relation inductively using the following rules: *)
-- 명령에는 앞의 관계들을 사용한다. 다음 규칙들로 [cf_well_typed] 관계를 귀납적으로 정의한다.
-- 
-- (**
--                             ------------                    (CFWT_Skip)
--                             L |-cf- skip
-- 
--              L |-a- a \in la   can_flow la (L X) = true
--              ------------------------------------------     (CFWT_Asgn)
--                            L |-cf- X := a
-- 
--                       L |-cf- c1    L |-cf- c2
--                       ------------------------               (CFWT_Seq)
--                             L |-cf- c1;c2
-- 
--            L |-b- b \in public    L |-cf- c1    L |-cf- c2
--            -----------------------------------------------    (CFWT_If)
--                     L |-cf- if b then c1 else c2 end
-- 
--                   L |-b- b \in public    L |-cf- c
--                   --------------------------------         (CFWT_While)
--                     L |-cf- while b do c end
-- *)
-- 
-- (** Intuitively, explicit flows are prevented by the [can_flow]
--     requirement in the assignment rule and implicit flows are
--     prevented by the requirement that the boolean condition of [if]
--     and [while] has to be a public expression. *)
-- 대입 규칙의 [can_flow] 조건이 명시적 흐름을 막는다. 암시적 흐름은 [if]와 [while]의 불리언 조건이
-- 공개 식이어야 한다는 조건이 막는다.
-- 
-- Reserved Notation "L '|-cf-' c" (at level 40).
-- 
-- Inductive cf_well_typed (L:label_map) : com -> Prop :=
--   | CFWT_Com :
--       L |-cf- <{ skip }>
--   | CFWT_Asgn : forall X a la,
--       L |-a- a \in la ->
--       can_flow la (L X) = true ->
--       L |-cf- <{ X := a }>
--   | CFWT_Seq : forall c1 c2,
--       L |-cf- c1 ->
--       L |-cf- c2 ->
--       L |-cf- <{ c1 ; c2 }>
--   | CFWT_If : forall b c1 c2,
--       L |-b- b \in public ->
--       L |-cf- c1 ->
--       L |-cf- c2 ->
--       L |-cf- <{ if b then c1 else c2 end }>
--   | CFWT_While : forall b c1,
--       L |-b- b \in public ->
--       L |-cf- c1 ->
--       L |-cf- <{ while b do c1 end }>
-- 
-- where "L '|-cf-' c" := (cf_well_typed L c).
-- 
-- (* ================================================================= *)
-- (** ** Type-Checker for [cf_well_typed] *)
-- ** [cf_well_typed] 타입 검사기
-- 
-- Fixpoint cf_type_checker (L:label_map) (c:com) : bool :=
--   match c with
--   | <{ skip }> => true
--   | <{ X := a }> => can_flow (label_of_aexp L a) (L X)
--   | <{ c1 ; c2 }> => cf_type_checker L c1 && cf_type_checker L c2
--   | <{ if b then c1 else c2 end }> =>
--       (label_of_bexp L b =? public) &&
--       cf_type_checker L c1 && cf_type_checker L c2
--   | <{ while b do c1 end }> =>
--       (label_of_bexp L b =? public) && cf_type_checker L c1
--   end.
-- 
-- (** This type-checker is sound and complete with respect to the
--     [cf_well_typed] relation (but as explained above,
--     it can't be complete with respect to noninterference). *)
-- 이 타입 검사기는 [cf_well_typed] 관계에 대해서 건전하고 완전하다. 다만 앞에서 설명했듯 비간섭성
-- 자체에 대해서까지 완전할 수는 없다.
-- 
-- Lemma cf_type_checker_sound : forall L c,
--   cf_type_checker L c = true ->
--   L |-cf- c.
-- Proof.
--   intros L c. induction c; simpl in *; econstructor;
--     try rewrite andb_true_iff in *; try tauto;
--     eauto using label_of_aexp_sound, label_of_bexp_sound.
--   - destruct H as [H1 H2]. rewrite andb_true_iff in H1; try tauto.
--     destruct H1 as [H11 H12]. apply label_eqb_eq in H11.
--     rewrite <- H11. apply label_of_bexp_sound.
--   - destruct H as [H1 H2]. rewrite andb_true_iff in H1; tauto.
--   - destruct H as [H1 H2]. apply label_eqb_eq in H1.
--     rewrite <- H1. apply label_of_bexp_sound.
-- Qed.
-- 
-- (** The proof above makes use of the [econstructor] tactic,
--     which can be seen as a mix between [constructor] and
--     [eapply]. Like [constructor], it applies the first constructor
--     that successfully applies to the goal. Like [eapply], not all
--     universally quantified variables of the applied constructor have
--     to be instantiated right away, but can instead be left as
--     existential variables to be instantiated later (e.g. by
--     [eassumption] or [eauto]). We use this tactic extensively in this
--     chapter, together with [eexists], which delays providing a witness
--     to an existential quantifier by introducing an existential variable. *)
-- 위 증명에 사용한 [econstructor] 전술은 [constructor]와 [eapply]의 특징을 함께 갖는다.
-- [constructor]처럼 목표에 적용할 수 있는 첫 번째 생성자를 적용한다. 또 [eapply]처럼 생성자의 전칭
-- 변수에 넣을 값을 당장 모두 정할 필요는 없다. 존재 변수로 남겨 두고 나중에 [eassumption]이나
-- [eauto] 등으로 정할 수 있다. 이 장에서는 [econstructor]와 함께 [eexists]도 자주 쓴다. [eexists]는
-- 존재 변수를 도입해 존재 한정사를 만족하는 구체적인 값을 나중에 제시할 수 있게 한다.
-- 
-- Lemma cf_type_checker_complete : forall L c,
--   cf_type_checker L c = false ->
--   ~(L |-cf- c).
-- Proof.
--   intros L c H Hc. induction Hc; simpl in *;
--     try rewrite andb_false_iff in *;
--     try tauto; try congruence.
--   - apply label_of_aexp_unique in H0.
--     rewrite H0 in *. congruence.
--   - destruct H; eauto. rewrite andb_false_iff in H.
--     destruct H; eauto. rewrite label_eqb_neq in H.
--     apply label_of_bexp_unique in H0. congruence.
--   - destruct H; eauto. rewrite label_eqb_neq in H.
--     apply label_of_bexp_unique in H0. congruence.
-- Qed.
-- 
-- (** It is worth noting that, while our type-checker is sound and
--     complete wrt the [cf_well_typed] relation, this relation is only a
--     sound overapproximation of noninterference (proved below), but not
--     complete. So the type-checker is also not complete wrt
--     noninterference, but it still provides an efficient way of proving
--     it. For a start, let's use the type-checker to prove or disprove the
--     [cf_well_typed] relation for concrete programs by computation: *)
-- 타입 검사기는 [cf_well_typed] 관계를 정확히 판정한다. 하지만 아래에서 증명하듯 그 관계는
-- 비간섭성을 보수적으로 근사한다. 관계가 성립하면 비간섭성을 보장할 수 있어도 모든 비간섭
-- 프로그램을 받아들이지는 못한다. 따라서 검사기도 비간섭성에 대해 완전하지는 않지만 비간섭성을
-- 효율적으로 증명하는 수단은 된다. 먼저 실제 프로그램 몇 개에 대해 검사기를 계산해 [cf_well_typed]가
-- 성립하는지 확인하자.
-- 
-- (* ================================================================= *)
-- (** ** Secure program that is [cf_well_typed]: *)
-- ** [cf_well_typed]가 성립하는 안전한 프로그램
-- 
-- Example cf_wt_secure_com :
--   LXP |-cf- <{ X := X+1;  (* check: can_flow public public (OK!)  *)
-- 검사: can_flow public public은 허용된다.
--                Y := X+Y*2 (* check: can_flow secret secret (OK!)  *)
-- 검사: can_flow secret secret은 허용된다.
--              }>.
-- Proof. apply cf_type_checker_sound. reflexivity. Qed.
-- 
-- (* ================================================================= *)
-- (** ** Explicit flow prevented by [cf_well_typed]: *)
-- ** [cf_well_typed]가 막는 명시적 흐름
-- 
-- Example not_cf_wt_insecure_com1 :
--   ~(LXP |-cf- <{ X := Y+1;  (* check: can_flow secret public (FAILS!) *)
-- 검사: can_flow secret public은 실패한다.
--                  Y := X+Y*2 (* check: can_flow secret secret (OK!)  *)
-- 검사: can_flow secret secret은 허용된다.
--                }>).
-- Proof. apply cf_type_checker_complete. reflexivity. Qed.
-- 
-- (* ================================================================= *)
-- (** ** Implicit flow prevented by [cf_well_typed]: *)
-- ** [cf_well_typed]가 막는 암시적 흐름
-- 
-- Example not_cf_wt_insecure_com2 :
--   ~(LXP |-cf- <{ if Y=0  (* check: L |-b- Y=0 \in public (FAILS!) *)
--                  then Y := 42
--                  else X := X+1 (* <- bad implicit flow! *)
-- 분기 조건에서 대입으로 흘러가는 허용되지 않은 암시적 정보 흐름이다.
--                  end }>).
-- Proof. apply cf_type_checker_complete. reflexivity. Qed.
-- 
-- (* ================================================================= *)
-- (** ** Noninterference enforced by [cf_well_typed] *)
-- ** [cf_well_typed]가 보장하는 비간섭성
-- 
-- (** We start with a few lemmas connecting public equivalence with
--     state updates: public equivalence of two states is preserved by
--     assigning the _same_ value to a variable in both states, and also
--     by updating a _secret_ variable on either side (or on both sides,
--     with _any_ two values). *)
-- 먼저 공개 관점에서의 동치와 상태 갱신 사이의 관계를 보조정리로 정리하자. 두 상태가 공개 관점에서
-- 동치이면 양쪽에서 같은 변수에 _같은_ 값을 대입해도 동치다. 어느 한쪽의 _비밀_ 변수만 갱신해도,
-- 양쪽의 비밀 변수에 _임의의_ 값을 각각 대입해도 동치가 유지된다.
-- 
-- Lemma pub_equiv_update_same : forall L s1 s2 x v,
--   pub_equiv L s1 s2 ->
--   pub_equiv L (x !-> v; s1) (x !-> v; s2).
-- Proof.
--   intros L s1 s2 x v Heq y Hy. unfold t_update.
--   (* the two sides differ only in the [else] branch *)
-- 양쪽은 [else] 분기에서만 다르다.
--   rewrite (Heq y Hy). reflexivity.
-- Qed.
-- 
-- Lemma pub_equiv_update_secret_l : forall L s1 s2 x v,
--   pub_equiv L s1 s2 ->
--   L x = secret ->
--   pub_equiv L (x !-> v; s1) s2.
-- Proof.
--   intros L s1 s2 x v Heq Hx y Hy.
--   (* the secret [x] cannot be the public [y] *)
-- [x]는 비밀 변수이고 [y]는 공개 변수이므로 서로 다르다.
--   assert (Hxy : x <> y).
--   { intro Hc. subst. rewrite Hy in Hx. discriminate Hx. }
--   rewrite (t_update_neq _ _ _ _ _ Hxy). apply Heq. apply Hy.
-- Qed.
-- 
-- Lemma pub_equiv_update_secret_r : forall L s1 s2 x v,
--   pub_equiv L s1 s2 ->
--   L x = secret ->
--   pub_equiv L s1 (x !-> v; s2).
-- Proof.
--   intros L s1 s2 x v Heq Hx. apply pub_equiv_sym.
--   apply pub_equiv_update_secret_l.
--   - apply pub_equiv_sym. apply Heq.
--   - apply Hx.
-- Qed.
-- 
-- Lemma pub_equiv_update_secret : forall L s1 s2 x v1 v2,
--   pub_equiv L s1 s2 ->
--   L x = secret ->
--   pub_equiv L (x !-> v1; s1) (x !-> v2; s2).
-- Proof.
--   intros L s1 s2 x v1 v2 Heq Hx.
--   apply pub_equiv_update_secret_l.
--   - apply pub_equiv_update_secret_r.
--     + apply Heq.
--     + apply Hx.
--   - apply Hx.
-- Qed.
-- 
-- (** We show that all [cf_well_typed] commands are [noninterferent]: *)
-- [cf_well_typed]인 모든 명령에 대해 [noninterferent]가 성립함을 보인다.
-- 
-- Theorem cf_well_typed_noninterferent : forall L c,
--   L |-cf- c ->
--   noninterferent_com L c.
-- Proof.
--   intros L c Hwt s1 s2 s1' s2' Heq Heval1 Heval2.
--   generalize dependent s2'. generalize dependent s2.
--   induction Heval1; intros s2 Heq s2' Heval2;
--     inversion Heval2; inversion Hwt; subst.
--   - (* Skip *) assumption.
--   - (* Asgn *)
--     apply can_flow_true_iff in H8.
--     destruct H8 as [Hla | Hx].
--     + (* la = public: both sides assign the same value to x *)
-- la = public이면 두 실행 모두 x에 같은 값을 대입한다.
--       rewrite Hla in H7. rewrite (noninterferent_aexp Heq H7).
--       apply pub_equiv_update_same. assumption.
--     + (* L x = secret: the assigned values don't matter *)
-- L x = secret이면 어떤 값을 대입하는지는 중요하지 않다.
--       apply pub_equiv_update_secret; assumption.
--   - (* Seq *)
--     eapply IHHeval1_2; try eassumption.
--     eapply IHHeval1_1; eassumption.
--   - (* IfTrue + IfTrue *) eapply IHHeval1; eassumption.
--   - (* IfTrue + IfFalse - contradiction (prevented by typing) *)
-- IfTrue와 IfFalse의 조합은 타입 규칙이 배제하므로 모순이다.
--     rewrite (noninterferent_bexp Heq H10) in H.
--     rewrite H in H5. discriminate H5.
--   - (* IfFalse + IfTrue - contradiction (prevented by typing) *)
-- IfFalse와 IfTrue의 조합은 타입 규칙이 배제하므로 모순이다.
--     rewrite (noninterferent_bexp Heq H10) in H.
--     rewrite H in H5. discriminate H5.
--   - (* IfFalse + IfFalse *) eapply IHHeval1; eassumption.
--   - (* WhileFalse + WhileFalse *) assumption.
--   - (* WhileFalse + WhileTrue - contradiction (prevented by typing) *)
-- WhileFalse와 WhileTrue의 조합은 타입 규칙이 배제하므로 모순이다.
--     rewrite (noninterferent_bexp Heq H9) in H.
--     rewrite H in H2. discriminate H2.
--   - (* WhileTrue + WhileFalse - contradiction (prevented by typing) *)
-- WhileTrue와 WhileFalse의 조합은 타입 규칙이 배제하므로 모순이다.
--     rewrite (noninterferent_bexp Heq H7) in H.
--     rewrite H in H4. discriminate H4.
--   - (* WhileTrue + WhileTrue *)
--     eapply IHHeval1_2; try eassumption. eapply IHHeval1_1; eassumption.
-- Qed.
-- 
-- (** Remember the definition of [noninterferent_com] is as follows:
-- [noninterferent_com]의 정의를 다시 살펴보자.
-- 
-- forall s1 s2 s1' s2',
--   pub_equiv L s1 s2 ->
--   s1 =[ c ]=> s1' ->
--   s2 =[ c ]=> s2' ->
--   pub_equiv L s1' s2'.
-- 
--    The main intuition is that the two executions will proceed "in
--    lockstep", because all the branch conditions are enforced to be
--    public, so they will evaluate to the same boolean in both executions. *)
-- 모든 분기 조건이 공개여야 하므로 두 실행에서 각 조건을 평가하면 같은 불리언 값이 나온다. 그래서
-- 두 실행은 같은 분기를 택하며 보조를 맞춰 진행한다.
-- 
-- (** The proof is by induction on [s1 =[ c ]=> s1'] and inversion
--     on [s2 =[ c ]=> s2'] and [L |-cf- c]. Here is an informal sketch of
--     the two most interesting cases:
-- 증명은 [s1 =[ c ]=> s1']의 유도에 대해 귀납하고 [s2 =[ c ]=> s2']와 [L |-cf- c]에 역산을
-- 적용한다. 중요한 두 경우의 증명을 살펴보자.
-- 
--     - In the conditional case we have that [c] is [if b then c1 else c2],
--       [L |-cf- c1], [L |-cf- c2], and [L |-b- b \in public]. Given this
--       last fact we can apply noninterference of boolean expressions to
--       show that [beval s1 b = beval s2 b]. If they are both [true],
--       we use the induction hypothesis for [c1], and if they are both
--       false we use the induction hypothesis for [c2] to conclude.
-- - 조건문인 경우 [c]는 [if b then c1 else c2]이고 [L |-cf- c1], [L |-cf- c2],
-- [L |-b- b \in public]가 성립한다. 마지막 사실에 불리언 식의 비간섭성을 적용하면
-- [beval s1 b = beval s2 b]를 얻는다. 양쪽 모두 [true]이면 [c1]의 귀납 가설을, 양쪽 모두 거짓이면
-- [c2]의 귀납 가설을 사용한다.
-- 
--     - In the assignment case we have that [c] is [X := a],
--       [L |-a- a \in la], and [can_flow la (L X) = true], which by
--       lemma [can_flow_true_iff] expands out to
--       [la = public \/ L X = secret].
-- - 대입인 경우 [c]는 [X := a]이고 [L |-a- a \in la]와 [can_flow la (L X) = true]가 성립한다.
-- 보조정리 [can_flow_true_iff]에 따라 마지막 조건을 풀어 쓰면 [la = public \/ L X = secret]이다.
-- 
--       If [la = public] then by noninterference of arithmetic
--       expressions [aeval s1 a = aeval s2 a], so we are
--       assigning the same value to X, which leads to public equivalent
--       final states, since the initial states were public equivalent.
--       Formally, this case uses lemma [pub_equiv_update_same] above.
-- [la = public]이면 산술식의 비간섭성에 의해 [aeval s1 a = aeval s2 a]이므로 두 실행은 X에 같은
-- 값을 대입한다. 처음 두 상태가 공개 관점에서 동치였으므로 최종 상태도 동치다. 형식적 증명에서는
-- 앞의 [pub_equiv_update_same]을 사용한다.
-- 
--       If [L X = secret] then the value we assign to [X] doesn't matter
--       for determining whether the final states are [pub_equiv].
--       Formally, this case uses lemma [pub_equiv_update_secret] above. *)
-- [L X = secret]이면 최종 상태가 [pub_equiv]를 만족하는지는 [X]에 대입하는 값과 무관하다. 형식적
-- 증명에서는 앞의 [pub_equiv_update_secret]을 사용한다.
-- 
-- (* ================================================================= *)
-- (** ** [cf_well_typed] too strong for just noninterference *)
-- ** 비간섭성만 보장하기에는 지나치게 강한 [cf_well_typed]
-- 
-- (** While we have just proved that [cf_well_typed] implies
--     noninterference, this type system is too restrictive for enforcing just
--     noninterference. For instance, the following program is rejected
--     by the type system just because it branches on a secret: *)
-- [cf_well_typed]이면 비간섭성을 만족한다는 것을 방금 증명했다. 하지만 비간섭성만 강제하려는
-- 목적에는 이 타입 시스템이 지나치게 엄격하다. 예를 들어 다음 프로그램은 비밀값에 따라 분기한다는
-- 이유만으로 거부된다.
-- 
-- (** **** Exercise: 1 star, standard (not_cf_wt_noninterferent_com) *)
-- **** 연습문제: 별 1개, 표준 (not_cf_wt_noninterferent_com)
-- 
-- (** Use the type-checker to prove that the following program is
--     not [cf_well_typed] (Hint: This can be proved very easily, if
--     stuck see examples above): *)
-- 타입 검사기를 사용해 다음 프로그램이 [cf_well_typed]를 만족하지 않음을 증명하라. 앞의 예를
-- 참고하면 간단히 증명할 수 있다.
-- Example not_cf_wt_noninterferent_com :
--   ~(LXP |-cf- <{ if Y=0 (* check: L |-b- Y=0 \in public (fails!) *)
--                  then Z := 0
--                  else skip
--                  end }>).
-- Proof. (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Yet this program contains no explicit flows and no implicit
--     flows (since the assigned variable [Z] is secret), so it is
--     intuitively secure. *)
-- 그렇지만 대입하는 변수 [Z]가 비밀이어서 이 프로그램에는 명시적 흐름도 암시적 흐름도 없다. 따라서
-- 직관적으로 안전하다.
-- 
-- (** With a bit more work we can prove this formally: *)
-- 조금 더 수고하면 이 사실을 형식적으로도 증명할 수 있다.
-- Example not_cf_wt_noninterferent_com_is_noninterferent:
--   noninterferent_com LXP <{ if Y=0
--                              then Z := 0
--                              else skip
--                              end }>.
-- Proof.
--   unfold noninterferent_com.
--   intros s1 s2 s1' s2' H red1 red2.
--   invert red1; invert red2; invert H6; invert H8.
--   - (* both runs assign to the secret [Z] *)
-- 두 실행 모두 비밀 변수 [Z]에 대입한다.
--     apply pub_equiv_update_secret; [apply H | reflexivity].
--   - (* only the first run assigns to [Z] *)
-- 첫 번째 실행만 [Z]에 대입한다.
--     apply pub_equiv_update_secret_l; [apply H | reflexivity].
--   - (* only the second run assigns to [Z] *)
-- 두 번째 실행만 [Z]에 대입한다.
--     apply pub_equiv_update_secret_r; [apply H | reflexivity].
--   - (* neither run assigns, so the states unchanged *)
-- 어느 실행도 대입하지 않으므로 두 상태 모두 그대로다.
--     apply H.
-- Qed.
-- 
-- (** We will later show that [cf_well_typed] enforces not just
--     noninterference, but also a security notion called Control Flow
--     security, which prevents some side-channel attacks and which also
--     serves as the base for cryptographic constant-time. *)
-- 뒤에서 보겠지만 [cf_well_typed]는 비간섭성에 더해 제어 흐름 보안(Control Flow security)도
-- 보장한다. 이 성질은 일부 부채널 공격을 막고 암호 연산의 상수 시간 보안을 정의하는 바탕이 된다.
-- 
-- (* ################################################################# *)
-- (** * IFC type system allowing branching on secrets *)
-- * 비밀값에 따른 분기를 허용하는 IFC 타입 시스템
-- 
-- (** Let's now investigate a more permissive type system for
--     noninterference in which we do allow branching on secrets
--     [Volpano et al 1996] (in Bib.v).
-- 이제 비밀값에 따른 분기를 허용하면서 비간섭성을 보장하는, 조금 더 유연한 타입 시스템을 살펴보자([Volpano et al 1996],
-- Bib.v 참고).
-- 
--     Now to prevent implicit flows we need to track whether we have
--     branched on secrets. We do this with a _program counter_ ([pc])
--     label, which records the labels of the branches we have taken at
--     the current point in the execution (joined together). *)
-- 이제 암시적 흐름을 막으려면 현재 실행 지점에 도달하기까지 비밀값에 따라 분기했는지를 추적해야
-- 한다. 이를 위해 _프로그램 카운터_([pc]) 라벨을 사용한다. 현재 실행 지점을 둘러싼 분기 조건들의
-- 라벨을 합친 값이다.
-- 
-- (**
--                       ----------------                      (NIWT_Skip)
--                       L ;; pc |-ni- skip
-- 
--       L |-a- a \in la   can_flow (join pc la) (L X) = true
--       ----------------------------------------------------  (NIWT_Asgn)
--                      L ;; pc |-ni- X := a
-- 
--                 L ;; pc |-ni- c1    L ;; pc |-ni- c2
--                 --------------------------------             (NIWT_Seq)
--                       L ;; pc |-ni- c1;c2
-- 
--            L |-b- b \in l    L ;; join pc l |-ni- c1
--                              L ;; join pc l |-ni- c2
--            ---------------------------------------            (NIWT_If)
--               L ;; pc |-ni- if b then c1 else c2 end
-- 
--               L |-b- b \in l    L ;; join pc l |-ni- c
--               --------------------------------------       (NIWT_While)
--                 L ;; pc |-ni- while b do c end
-- *)
-- 
-- (** We now allow branching on arbitrary boolean expressions in [if]
--     and [while], but join the label of the branch expression to the
--     [pc]. Then in the assignment rule we require that also the [pc]
--     label flows to the label of the assigned variable, in order to
--     still prevent implicit flows. *)
-- [if]와 [while] 모두 임의의 불리언 식을 조건으로 쓸 수 있게 하되, 분기 조건식의 라벨을 [pc]와
-- 합친다. 그다음 대입 규칙에서 [pc] 라벨의 정보도 대입 대상 변수의 라벨로 흐를 수 있어야 한다고
-- 요구해 암시적 흐름을 막는다.
-- 
-- (** Also the sequence rule is more interesting than it may look: both [c1]
--     and [c2] are type-checked under the _same_ [pc] label as the whole
--     sequence. In particular, branching on secrets _inside_ [c1] raises
--     the pc label only for the branches of [c1]: once these branches
--     finish, the control flow joins back at a single program point, and
--     [c2] gets executed no matter which branch was taken. So it is fine
--     to type-check [c2] at the original [pc] label, unaffected by the
--     branching in [c1]. For instance,
--     [[if Y = 0 then Z := 0 else skip end; X := 42]] is well-typed:
--     the assignment to the public variable [X] happens
--     only after the control flow has joined, so it doesn't leak any
--     information about the secret [Y]. Resetting the pc label this way
--     is possible because Imp only has structured control flow; in a
--     language with unstructured jumps (e.g. [goto]) tracking the pc
--     label would be much harder. *)
-- 순차 합성 규칙에도 눈여겨볼 점이 있다. [c1]과 [c2]는 모두 전체 순차 합성과 _같은_ [pc] 라벨로
-- 검사한다. [c1] _안에서_ 비밀값에 따라 분기하면 pc 라벨은 [c1]의 각 분기 안에서만 올라간다.
-- 분기가 끝나면 제어 흐름이 한 지점으로 모이고, 어느 분기를 택했든 [c2]를 실행한다. 따라서 [c1]
-- 안의 분기와 관계없이 [c2]는 원래 [pc] 라벨에서 검사해도 된다. 예를 들어
-- [[if Y = 0 then Z := 0 else skip end; X := 42]]는 타입 규칙을 만족한다. 공개 변수 [X]에 대입하는
-- 시점에는 제어 흐름이 이미 한 지점으로 모였으므로 비밀 변수 [Y]에 관한 정보가 새어 나가지 않는다.
-- 이렇게 pc 라벨을 되돌릴 수 있는 것은 Imp의 제어 흐름이 구조화되어 있기 때문이다. [goto]처럼
-- 비구조적 점프가 있는 언어라면 pc 라벨을 추적하기가 훨씬 어렵다.
-- 
-- Reserved Notation "L ';;' pc '|-ni-' c" (at level 40).
-- 
-- Inductive ni_well_typed (L:label_map) : label -> com -> Prop :=
--   | NIWT_Com : forall pc,
--       L ;; pc |-ni- <{ skip }>
--   | NIWT_Asgn : forall pc X a la,
--       L |-a- a \in la ->
--       can_flow (join pc la) (L X) = true ->
--       L ;; pc |-ni- <{ X := a }>
--   | NIWT_Seq : forall pc c1 c2,
--       L ;; pc |-ni- c1 ->
--       L ;; pc |-ni- c2 ->
--       L ;; pc |-ni- <{ c1 ; c2 }>
--   | NIWT_If : forall pc b l c1 c2,
--       L |-b- b \in l ->
--       L ;; (join pc l) |-ni- c1 ->
--       L ;; (join pc l) |-ni- c2 ->
--       L ;; pc |-ni- <{ if b then c1 else c2 end }>
--   | NIWT_While : forall pc b l c1,
--       L |-b- b \in l ->
--       L ;; (join pc l) |-ni- c1 ->
--       L ;; pc |-ni- <{ while b do c1 end }>
-- 
-- where "L ';;' pc '|-ni-' c" := (ni_well_typed L pc c).
-- 
-- (* ================================================================= *)
-- (** ** Type-Checker for [ni_well_typed] relation *)
-- ** [ni_well_typed] 관계의 타입 검사기
-- 
-- Fixpoint ni_type_checker (L:label_map) (pc:label) (c:com) : bool :=
--   match c with
--   | <{ skip }> => true
--   | <{ X := a }> => can_flow (join pc (label_of_aexp L a)) (L X)
--   | <{ c1 ; c2 }> => ni_type_checker L pc c1 && ni_type_checker L pc c2
--   | <{ if b then c1 else c2 end }> =>
--       ni_type_checker L (join pc (label_of_bexp L b)) c1 &&
--       ni_type_checker L (join pc (label_of_bexp L b)) c2
--   | <{ while b do c1 end }> =>
--       ni_type_checker L (join pc (label_of_bexp L b)) c1
--   end.
-- 
-- Lemma ni_type_checker_sound : forall L pc c,
--   ni_type_checker L pc c = true ->
--   L ;; pc |-ni- c.
-- Proof.
--   intros L pc c. generalize dependent pc.
--   induction c; intros pc H; simpl in *; econstructor;
--     try rewrite andb_true_iff in *;
--     try destruct H; try tauto;
--     eauto using label_of_aexp_sound, label_of_bexp_sound.
-- Qed.
-- 
-- Lemma ni_type_checker_complete : forall L pc c,
--   ni_type_checker L pc c = false ->
--   ~(L ;; pc |-ni- c).
-- Proof.
--   intros L pc c H Hc. induction Hc; simpl in *;
--     try rewrite andb_false_iff in *; try tauto; try congruence.
--   - apply label_of_aexp_unique in H0.
--     rewrite H0 in *. congruence.
--   - destruct H; apply label_of_bexp_unique in H0; subst; eauto.
--   - destruct H; apply label_of_bexp_unique in H0; subst; eauto.
-- Qed.
-- 
-- (** With this more permissive type system we can accept more
--     noninterferent programs that were rejected by [cf_well_typed],
--     including an extension of the one we saw above: *)
-- 더 유연한 이 타입 시스템은 [cf_well_typed]가 거부하던 비간섭 프로그램도 일부 받아들인다. 다음은
-- 앞에서 본 프로그램을 확장한 예다.
-- 
-- Definition secure_com3 : com :=
--   <{ if Y=0 (* raises pc label from public to secret *)
-- pc 라벨이 공개에서 비밀로 올라간다.
--      then Z := 0 (* check: [can_flow secret secret] (OK!) *)
-- 검사: [can_flow secret secret]은 허용된다.
--      else skip
--      end;
--      X := 42 (* pc reset to public;
--                 check: [can_flow public public] (OK!) *) }>.
-- pc 라벨이 공개로 돌아온다. [can_flow public public]은 허용된다.
-- 
-- Example secure_com3_ni_well_typed :
--   LXP ;; public |-ni- secure_com3.
-- Proof. apply ni_type_checker_sound. reflexivity. Qed.
-- 
-- (** And we still prevent implicit flows: *)
-- 암시적 흐름은 여전히 차단한다.
-- 
-- Example not_ni_wt_insecure_com2 :
--   ~(LXP ;; public |-ni-
--     <{ if Y=0  (* raises pc label from public to secret *)
-- pc 라벨이 공개에서 비밀로 올라간다.
--        then Y := 42
--        else X := X+1 (* check: [can_flow secret public] (FAILS!)  *)
-- 검사: [can_flow secret public]은 실패한다.
--        end }>).
-- Proof. apply ni_type_checker_complete. reflexivity. Qed.
-- 
-- (* ================================================================= *)
-- (** ** Dealing with unsynchronized executions running different code *)
-- ** 서로 다른 코드를 실행해 보조가 맞지 않는 두 실행 다루기
-- 
-- (** For proving that the type system above still enforces
--     noninterference even though it allows branching on secrets the
--     [different_code] corollary below is crucial, and its proof follows
--     easily from the following basic lemma: *)
-- 이 타입 시스템이 비밀값에 따른 분기를 허용하면서도 비간섭성을 보장한다는 증명에서는 아래의
-- 따름정리 [different_code]가 핵심이다. 이 따름정리는 다음 기본 보조정리에서 쉽게 따라온다.
-- 
-- Lemma secret_run : forall L c s s',
--   L;; secret |-ni- c ->
--   s =[ c ]=> s' ->
--   pub_equiv L s s'.
-- Proof.
--   intros L c s s' Hwt Heval. induction Heval; inversion Hwt;
--     subst; eauto using pub_equiv_trans, pub_equiv_refl.
--   - (* assignment case: crucial for preventing implicit flows *)
-- 대입의 경우는 암시적 흐름을 막는 데 핵심이다.
--     apply pub_equiv_update_secret_r.
--     + apply pub_equiv_refl.
--     + (* the type system prevents public variables from
--          being assigned after branching on secrets *)
-- 비밀값에 따라 분기한 뒤에는 타입 시스템이 공개 변수에 대입하지 못하게 한다.
--       rewrite join_secret_l in H4. apply can_flow_secret_l. apply H4.
-- Qed.
-- 
-- Corollary different_code : forall L c1 c2 s1 s2 s1' s2',
--   L;; secret |-ni- c1 ->
--   L;; secret |-ni- c2 ->
--   pub_equiv L s1 s2 ->
--   s1 =[ c1 ]=> s1' ->
--   s2 =[ c2 ]=> s2' ->
--   pub_equiv L s1' s2'.
-- Proof.
--   intros L c1 c2 s1 s2 s1' s2' Hwt1 Hwt2 Hequiv Heval1 Heval2.
--   eapply secret_run in Hwt1; [| eassumption].
--   eapply secret_run in Hwt2; [| eassumption].
--   apply pub_equiv_sym in Hwt1.
--   eapply pub_equiv_trans; try eassumption.
--   eapply pub_equiv_trans; eassumption.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** We show that [ni_well_typed] commands are noninterferent *)
-- ** [ni_well_typed] 명령의 비간섭성 증명
-- 
-- Theorem ni_well_typed_noninterferent : forall L pc c,
--   L;; pc |-ni- c ->
--   noninterferent_com L c.
-- Proof.
--   intros L pc c Hwt s1 s2 s1' s2' Heq Heval1 Heval2.
--   generalize dependent s2'. generalize dependent s2.
--   generalize dependent pc.
--   induction Heval1; intros pc Hwt s2 Heq s2' Heval2;
--     inversion Heval2; inversion Hwt; subst.
--   - assumption.
--   - (* Asgn *)
--     apply can_flow_true_iff in H9. destruct H9 as [Hla | Hx].
--     + (* la = public: both sides assign the same value to x *)
-- la = public이면 두 실행 모두 x에 같은 값을 대입한다.
--       apply join_public in Hla. destruct Hla as [_ Hla]. subst.
--       rewrite (noninterferent_aexp Heq H8).
--       apply pub_equiv_update_same. assumption.
--     + (* L x = secret: the assigned values don't matter *)
-- L x = secret이면 어떤 값을 대입하는지는 중요하지 않다.
--       apply pub_equiv_update_secret; assumption.
--   - eapply IHHeval1_2; try eassumption. eapply IHHeval1_1; eassumption.
--   - (* if true-true *)
-- if 조건이 양쪽 모두 참인 경우
--     eapply IHHeval1; eassumption.
--   - (* if true-false *) destruct l.
-- if 조건이 첫 실행에서는 참, 두 번째 실행에서는 거짓인 경우
--     + rewrite (noninterferent_bexp Heq H11) in H.
--       rewrite H in H5. discriminate H5.
--     + repeat rewrite join_secret_r in *.
--       eapply different_code with (c1:=c1) (c2:=c2); eassumption.
--   - (* if false-true *) destruct l.
-- if 조건이 첫 실행에서는 거짓, 두 번째 실행에서는 참인 경우
--     + rewrite (noninterferent_bexp Heq H11) in H.
--       rewrite H in H5. discriminate H5.
--     + repeat rewrite join_secret_r in *.
--       eapply different_code with (c1:=c2) (c2:=c1); eassumption.
--   - (* if false-false *)
-- if 조건이 양쪽 모두 거짓인 경우
--     eapply IHHeval1; eassumption.
--   - (* while false-false *) assumption.
-- while 조건이 양쪽 모두 거짓인 경우
--   - (* while false-true *) destruct l.
-- while 조건이 첫 실행에서는 거짓, 두 번째 실행에서는 참인 경우
--     + rewrite (noninterferent_bexp Heq H10) in H.
--       rewrite H in H2. discriminate H2.
--     + repeat rewrite join_secret_r in *.
--       eapply different_code
--         with (c1:=<{skip}>) (c2:=<{c;while b do c end}>);
--         repeat (try eassumption; try econstructor).
--   - (* while true-false *) destruct l.
-- while 조건이 첫 실행에서는 참, 두 번째 실행에서는 거짓인 경우
--     + rewrite (noninterferent_bexp Heq H8) in H.
--       rewrite H in H4. discriminate H4.
--     + repeat rewrite join_secret_r in *.
--       eapply different_code
--         with (c1:=<{c;while b do c end}>) (c2:=<{skip}>);
--         repeat (try eassumption; try econstructor).
--   - (* while true-true *)
-- while 조건이 양쪽 모두 참인 경우
--     eapply IHHeval1_2; try eassumption. eapply IHHeval1_1; eassumption.
-- Qed.
-- 
-- (** The noninterference proof is still relatively simple, since the
--     cases in which we take different branches based on secret
--     information are all handled by the [different_code] lemma.
-- 비밀 정보 때문에 두 실행이 다른 분기를 택하는 경우를 모두 [different_code]로 처리할 수 있어
-- 비간섭성 증명은 여전히 비교적 간단하다.
-- 
--     Another key ingredient for having a simple noninterference proof
--     is working with a big-step semantics for Imp. *)
-- Imp의 큰걸음 의미론을 사용한다는 점도 증명을 간단하게 해 준다.
-- 
-- (* ################################################################# *)
-- (** * Type system for termination-sensitive noninterference *)
-- * 종료 민감 비간섭성을 위한 타입 시스템
-- 
-- (** The noninterference notion we used above was "termination
--     insensitive". If we reject loop conditions depending on secrets we
--     can actually enforce termination-sensitive noninterference (TSNI),
--     in which the attacker can also observe whether the program
--     terminates or not. *)
-- 지금까지 사용한 비간섭성은 종료 여부에 민감하지 않았다. 비밀값에 의존하는 반복 조건을 거부하면
-- 공격자가 프로그램의 종료 여부까지 관찰하는 종료 민감 비간섭성(TSNI)도 강제할 수 있다.
-- 
-- (** So we can prove that [cf_well_typed] enforces TSNI, but that
--     typing relation is too restrictive, since for TSNI we can allow
--     if-then-else conditions to depend on secrets. So we define another
--     type system that only prevents _loop_ conditions from depending on
--     secrets [Volpano and Smith 1997] (in Bib.v). *)
-- [cf_well_typed]가 TSNI를 강제함을 증명할 수 있지만 이 타이핑 관계는 지나치게 엄격하다. TSNI를
-- 만족하려면 if-then-else 조건이 비밀값에 의존해도 되기 때문이다. 그래서 _반복_ 조건이 비밀에
-- 의존하는 것만 막는 다른 타입 시스템을 정의한다([Volpano and Smith 1997], Bib.v 참고).
-- 
-- (** We just need to update the while rule of [ni_well_typed].
--     Here is the old rule for termination-insensitive
--     noninterference (TINI):
-- [ni_well_typed]의 while 규칙만 바꾸면 된다. 먼저 종료 비민감 비간섭성(TINI)에 쓰던 기존 규칙을
-- 보자.
-- 
--               L |-b- b \in l    L ;; join pc l |-ni- c
--               --------------------------------------       (NIWT_While)
--                 L ;; pc |-ni- while b do c end
-- 
--     Here is the new rule for termination-sensitive noninterference (TSNI):
-- 다음은 종료 민감 비간섭성(TSNI)을 위한 새 규칙이다.
-- 
--           L |-b- b \in public    L ;; public |-ts- c
--           ------------------------------------------       (TSWT_While)
--              L ;; public |-ts- while b do c end
-- 
--    Beyond requiring the label of [b] to be [public], this rule also
--    requires that once one branches on secrets with if-then-else
--    (i.e. [pc=secret]) no while loops are allowed. *)
-- 이 규칙은 [b]의 라벨이 [public]이어야 한다고 요구한다. 또 if-then-else가 비밀값을 기준으로
-- 분기한 뒤에는([pc=secret]) while 반복문을 허용하지 않는다.
-- 
-- Reserved Notation "L ';;' pc '|-ts-' c" (at level 40).
-- 
-- Inductive ts_well_typed (L:label_map) : label -> com -> Prop :=
--   | TSWT_Com : forall pc,
--       L;; pc |-ts- <{ skip }>
--   | TSWT_Asgn : forall pc X a la,
--       L |-a- a \in la ->
--       can_flow (join pc la) (L X) = true ->
--       L;; pc |-ts- <{ X := a }>
--   | TSWT_Seq : forall pc c1 c2,
--       L;; pc |-ts- c1 ->
--       L;; pc |-ts- c2 ->
--       L;; pc |-ts- <{ c1 ; c2 }>
--   | TSWT_If : forall pc b l c1 c2,
--       L |-b- b \in l ->
--       L;; (join pc l) |-ts- c1 ->
--       L;; (join pc l) |-ts- c2 ->
--       L;; pc |-ts- <{ if b then c1 else c2 end }>
--   | TSWT_While : forall b c1,
--       L |-b- b \in public -> (* <-- NEW *)
--       L;; public |-ts- c1 -> (* <-- ONLY pc=public *)
--       L;; public |-ts- <{ while b do c1 end }>
-- 
-- where "L ';;' pc '|-ts-' c" := (ts_well_typed L pc c).
-- 
-- (* ================================================================= *)
-- (** ** TSNI Type-Checker *)
-- ** TSNI 타입 검사기
-- 
-- (** In the following exercises you will write a type-checker for
--     the TSNI type system above and prove your type-checker sound
--     and complete. *)
-- 다음 연습문제에서는 위의 TSNI 타입 시스템에 대한 검사기를 작성하고 그 건전성과 완전성을
-- 증명한다.
-- 
-- (** **** Exercise: 2 stars, standard (ts_type_checker) *)
-- **** 연습문제: 별 2개, 표준 (ts_type_checker)
-- Fixpoint ts_type_checker (L:label_map) (pc:label) (c:com) : bool :=
--   match c with
--   | <{ skip }> => true
--   | <{ X := a }> => can_flow (join pc (label_of_aexp L a)) (L X)
--   | <{ c1 ; c2 }> => ts_type_checker L pc c1 && ts_type_checker L pc c2
--   | <{ if b then c1 else c2 end }> =>
--       ts_type_checker L (join pc (label_of_bexp L b)) c1 &&
--       ts_type_checker L (join pc (label_of_bexp L b)) c2
--   (* FILL IN HERE *)
--    | _ => false (* <--- Add your type-checking code for while here *)
-- 여기에 while을 검사하는 타입 검사 코드를 추가하라.
--     end.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (ts_type_checker_sound) *)
-- **** 연습문제: 별 2개, 표준 (ts_type_checker_sound)
-- Lemma ts_type_checker_sound : forall L pc c,
--   ts_type_checker L pc c = true ->
--   L ;; pc |-ts- c.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (ts_type_checker_complete) *)
-- **** 연습문제: 별 2개, 표준 (ts_type_checker_complete)
-- Lemma ts_type_checker_complete : forall L pc c,
--   ts_type_checker L pc c = false ->
--   ~(L ;; pc |-ts- c).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** With this termination-sensitive type system, we reject programs
--     where the termination behavior itself leaks secret information: *)
-- 종료에 민감한 이 타입 시스템은 종료 여부 자체가 비밀 정보를 드러내는 프로그램을 거부한다.
-- 
-- Print termination_leak.
-- (* =  <{ if Y = 0                    (* Y is a secret variable *)
-- Y는 비밀 변수다.
--          then while true do skip end (* if Y = 0 run forever *)
--          else skip                   (* if Y <> 0 terminate immediately *)
-- Y <> 0이면 즉시 종료한다.
--          end }>. *)
-- 
-- (** Our previous termination-insensitive type system accepts this
--     program: *)
-- 앞의 종료 비민감 타입 시스템은 이 프로그램을 허용한다.
-- 
-- Example ni_termination_leak :
--   LXP ;; public |-ni- termination_leak.
-- Proof. apply ni_type_checker_sound. reflexivity. Qed.
-- 
-- (** But our new termination-sensitive type system rejects it,
--     and you can use your own type-checker to prove it: *)
-- 새로 정의한 종료 민감 타입 시스템은 이 프로그램을 거부한다. 직접 만든 검사기를 사용해 이를
-- 증명해 보자.
-- 
-- (** **** Exercise: 1 star, standard (not_ts_non_termination_com) *)
-- **** 연습문제: 별 1개, 표준 (not_ts_non_termination_com)
-- Example not_ts_non_termination_com :
--   ~(LXP ;; public |-ts- termination_leak).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** We defined TSNI in [Noninterference] as follows: *)
-- [Noninterference]에서는 TSNI를 다음과 같이 정의했다.
-- 
-- Print tsni_com_R.
-- (* fun R L c => *)
-- (*   forall s1 s2 s1', *)
-- (*   R c s1 s1' -> *)
-- (*   pub_equiv L s1 s2 -> *)
-- (*   (exists s2', R c s2 s2' /\ pub_equiv L s1' s2'). *)
-- 
-- (** We just instantiate relation [R] in this definition to [ceval]: *)
-- 이 정의의 관계 [R] 자리에 [ceval]을 넣으면 된다.
-- 
-- Definition tsni_com := tsni_com_R ceval.
-- 
-- (* ================================================================= *)
-- (** ** Equivalent [tsni] characterization *)
-- ** [tsni]와 동치인 조건
-- 
-- (** To prove the security of the termination-sensitive type system,
--     we rely on an equivalent characterization of [tsni]: *)
-- 종료 민감 타입 시스템의 보안성을 증명할 때는 [tsni]와 동치인 다음 조건을 이용한다.
-- 
-- Definition pub_equiv_equiterminating L c := forall s1 s1',
--   s1 =[ c ]=> s1' ->
--   forall s2, pub_equiv L s1 s2 ->
--   exists s2', s2 =[ c ]=> s2'.
-- 
-- Definition tsni_alt L c :=
--   noninterferent_com L c /\ pub_equiv_equiterminating L c.
-- 
-- Lemma tsni_com_tsni_alt_same: forall L c,
--   tsni_com L c <-> tsni_alt L c.
-- Proof.
--   unfold tsni_com, tsni_com_R, tsni_alt. split.
--   (* tsni_com -> tsni_alt *)
--   - intros H. split.
--     + (* noninterferent *)
-- 비간섭성
--       unfold noninterferent_com.
--       intros s1 s2 s1' s2' PEQ E1 E2.
--       eapply H in E1; eauto. destruct E1 as [s2'' [E2' PEQ']].
--       (* The [tsni] definition requires that Imp is deterministic. *)
-- 이 [tsni] 정의를 사용하는 여기의 증명에서는 Imp의 결정성이 필요하다.
--       eapply ceval_deterministic in E2; eauto. subst. eauto.
--     + (* pub_equiv_equiterminating *)
--       unfold pub_equiv_equiterminating. intros s1 s1' E1 s2 PEQ1.
--       eapply H in E1; eauto. destruct E1 as [s2' [E2 PEQ2]].
--       eexists. eassumption.
--   (* tsni_alt -> tsni_com *)
--   - intros [NI EQT] s1 s2 s1' E1 PEQ.
--     specialize (EQT s1 s1' E1 s2 PEQ). destruct EQT as [s2' E].
--     specialize (NI s1 s2 s1' s2' PEQ E1 E).
--     exists s2'. split; auto.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** We first prove that [ts_well_typed] enforces [noninterference] *)
-- ** [ts_well_typed]가 [noninterference]를 보장함을 먼저 증명하기
-- 
-- (** We show that [ts_well_typed] implies [ni_well_typed], so by our
--     previous theorem also (termination-insensitive) [noninterference]. *)
-- [ts_well_typed]이면 [ni_well_typed]임을 보인다. 그러면 앞의 정리에 따라 (종료 비민감)
-- [noninterference]도 성립한다.
-- 
-- Theorem ts_well_typed_ni_well_typed : forall L c pc,
--   L;; pc |-ts- c ->
--   L;; pc |-ni- c.
-- Proof.
--   intros L c pc H. induction H; econstructor; eassumption.
-- Qed.
-- 
-- Theorem ts_well_typed_noninterferent : forall L c,
--   L;; public |-ts- c ->
--   noninterferent_com L c.
-- Proof.
--   intros L c H. apply ts_well_typed_ni_well_typed in H.
--   apply ni_well_typed_noninterferent in H. apply H.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** We use this to show [ts_well_typed] enforces equitermination *)
-- ** [ts_well_typed]가 공개 관점에서 동치인 두 상태의 종료 여부를 일치시킴을 증명하기
-- 
-- (** Then we show that [L;; secret |-ts- c] ensures that [c] terminates
--     for all initial states: *)
-- 다음으로 [L;; secret |-ts- c]가 성립하면 모든 초기 상태에서 [c]가 종료한다는 것을 보인다.
-- 
-- Lemma ts_secret_run_terminating : forall L c s,
--   L;; secret |-ts- c ->
--   exists s', s =[ c ]=> s'.
-- Proof.
--   intros L c s Hwt. remember secret as l.
--   generalize dependent s. induction Hwt; intro s.
--   - eexists. econstructor.
--   - eexists. econstructor. reflexivity.
--   - destruct (IHHwt1 Heql s) as  [s' IH1].
--     destruct (IHHwt2 Heql s') as [s'' IH2].
--     eexists. econstructor; eassumption.
--   - rewrite Heql in *. rewrite join_secret_l in *.
--     destruct (IHHwt1 Logic.eq_refl s) as [s1 IH1].
--     destruct (IHHwt2 Logic.eq_refl s) as [s2 IH2].
--     destruct (beval s b) eqn:Heq; eexists; econstructor; eassumption.
--   - discriminate Heql.
-- Qed.
-- 
-- (** We use this to show that [ts_well_typed] implies equitermination.
--     This proof uses [ts_well_typed_noninterferent], since
--     otherwise induction doesn't go through for the [E_Seq] and
--     [E_WhileTrue] cases: *)
-- 이를 이용해 [ts_well_typed]이면 공개 관점에서 동치인 두 초기 상태에서 종료 여부가 같음을
-- 증명한다. [E_Seq]와 [E_WhileTrue]의 경우에 귀납을 진행하려면 앞서 보인
-- [ts_well_typed_noninterferent]가 필요하다.
-- 
-- Print pub_equiv_equiterminating. (* [[
-- = fun L c => forall s1 s1',
--     s1 =[ c ]=> s1' ->
--     forall s2, pub_equiv L s1 s2 ->
--     exists s2', s2 =[ c ]=> s2'. ]]
-- *)
-- 
-- Theorem ts_wt_pub_equiv_equiterminating : forall L c,
--   L;; public |-ts- c ->
--   pub_equiv_equiterminating L c.
-- Proof.
--   intros L C Hwt s1 s1' Heval.
--   induction Heval; intros s2 Heq; inversion Hwt; subst.
--   - eexists. constructor.
--   - eexists. econstructor. reflexivity.
--   - destruct (IHHeval1 H2 _ Heq) as [s2' IH1].
--     assert (Heq' : pub_equiv L st' s2').
--     { eapply ts_well_typed_noninterferent;
--         [ | eassumption | eassumption | eassumption]. assumption. }
--     destruct (IHHeval2 H3 _ Heq') as [s2'' IH2].
--     eexists. econstructor; eassumption.
--   - rewrite join_public_l in *. destruct l.
--     + destruct (IHHeval H5 _ Heq) as [s2' IH1].
--       eexists. apply E_IfTrue; [ | eassumption ].
--       * eapply noninterferent_bexp in Heq; [ | eassumption ]. congruence.
--     + eapply ts_secret_run_terminating in H5. destruct H5 as [s1' H5].
--       eapply ts_secret_run_terminating in H6. destruct H6 as [s2' H6].
--       destruct (beval s2 b) eqn:Heq2; eexists; econstructor; eassumption.
--   - rewrite join_public_l in *. destruct l.
--     + destruct (IHHeval H6 _ Heq) as [s2' IH1].
--       eexists. apply E_IfFalse; [ | eassumption ].
--       * eapply noninterferent_bexp in Heq; [ | eassumption ]. congruence.
--     + eapply ts_secret_run_terminating in H5. destruct H5 as [s1' H5].
--       eapply ts_secret_run_terminating in H6. destruct H6 as [s2' H6].
--       destruct (beval s2 b) eqn:Heq2; eexists; econstructor; eassumption.
--   - eapply noninterferent_bexp in Heq; [ | eassumption ].
--     eexists. apply E_WhileFalse. congruence.
--   - destruct (IHHeval1 H3 _ Heq) as [s2' IH1].
--     assert (Heq' : pub_equiv L st' s2').
--     { eapply ts_well_typed_noninterferent;
--         [ | eassumption | eassumption | eassumption]. assumption. }
--     destruct (IHHeval2 Hwt _ Heq') as [s2'' IH2].
--     eapply noninterferent_bexp in Heq; [ | eassumption ].
--     eexists. eapply E_WhileTrue; try congruence; eassumption.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** We put things together to prove [ts_well_typed] enforces [tsni] *)
-- ** 두 결과를 합쳐 [ts_well_typed]가 [tsni]를 보장함을 증명하기
-- 
-- (** Finally, (termination-insensitive) noninterference together with
--     equitermination directly implies [tsni]: *)
-- 마지막으로 (종료 비민감) 비간섭성과 종료 여부의 일치를 합치면 [tsni]가 바로 따라온다.
-- 
-- Corollary ts_well_typed_tsni : forall L c,
--   L;; public |-ts- c ->
--   tsni_com L c.
-- Proof.
--   intros L c Hwt. apply tsni_com_tsni_alt_same. split.
--   - apply ts_well_typed_noninterferent. assumption.
--   - eapply ts_wt_pub_equiv_equiterminating. assumption.
-- Qed.
-- 
-- (** **** Exercise: 2 stars, standard (cf_well_typed_tsni) *)
-- **** 연습문제: 별 2개, 표준 (cf_well_typed_tsni)
-- 
-- (** The restrictive [cf_well_typed] relation from the beginning of the
--     chapter is stronger than [ts_well_typed]: it prevents not only
--     loop conditions from depending on secrets, but any branching on
--     secrets at all. Prove that any [cf_well_typed] command is also
--     [ts_well_typed] under the [public] pc label. (Hint: this proof can
--     be done in one line.) *)
-- 이 장의 처음에 다룬 [cf_well_typed]는 [ts_well_typed]보다 더 강한 조건을 요구한다. 반복 조건만이
-- 아니라 모든 분기 조건에서 비밀값에 의존하는 것을 금지하기 때문이다. [cf_well_typed]인 모든
-- 명령은 pc 라벨이 [public]일 때 [ts_well_typed]이기도 하다는 것을 증명하라. 힌트: 한 줄로 증명할
-- 수 있다.
-- 
-- Theorem cf_well_typed_ts_well_typed : forall L c,
--   L |-cf- c ->
--   L;; public |-ts- c.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** Use this to conclude that [cf_well_typed] also enforces [tsni]: *)
-- 이 결과에서 [cf_well_typed]도 [tsni]를 보장한다는 것을 이끌어 내라.
-- 
-- Corollary cf_well_typed_tsni : forall L c,
--   L |-cf- c ->
--   tsni_com L c.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Program partitioning (optional) *)
-- * 프로그램 분할(선택)
-- 
-- (** In [Noninterference] we proved that every noninterferent
--     function can be split into a public part, which computes the
--     public outputs using only the public inputs, and a secret part
--     (see [noninterferent_splittable]). Secure multi-execution
--     exploited this dynamically, by running the unchanged program
--     twice, once on dummy secret inputs. _Program partitioning_
--     achieves a similar split syntactically: it produces a program for
--     the public part that never even mentions the secrets. This idea
--     has been studied for distributed programs, where the public part
--     can then run on an untrusted host [Zdancewic et al 2002] (in Bib.v)
--     [Fournet et al 2009] (in Bib.v).  Here we formalize a much simpler
--     variant of this idea for Imp, showing that for [ni_well_typed]
--     programs a naive syntactic slice already does the job. In fact
--     it does more: partitioning will give us a _fully transparent_
--     enforcement mechanism for all [ni_well_typed] programs, while
--     for SME full transparency required the program to satisfy the
--     stronger TSNI property ([tsni_transparent_sme_com]).
-- [Noninterference]에서는 비간섭성을 만족하는 모든 함수를 공개 부분과 비밀 부분으로 나눌 수 있음을
-- 증명했다([noninterferent_splittable]). 공개 부분은 공개 입력만으로 공개 출력을 계산한다. 안전한
-- 다중 실행은 이 성질을 동적으로 활용한다. 원래 프로그램을 두 번 실행하되 그중 한 번은 비밀 입력에
-- 대역 값을 넣는다. _프로그램 분할_은 이와 비슷한 분리를 구문적으로 수행해 공개 부분에 비밀이 아예
-- 등장하지 않는 프로그램을 만든다. 분산 프로그램에서는 이렇게 얻은 공개 부분을 신뢰할 수 없는
-- 호스트에서 실행하는 방법이 연구되었다([Zdancewic et al 2002], [Fournet et al 2009], Bib.v 참고).
-- 여기서는 Imp에 대해 훨씬 간단한 변형을 형식화한다. [ni_well_typed]인 프로그램에서는 단순한
-- 구문적 추출만으로 충분하다는 것을 보인다. 게다가 분할 실행은 모든 [ni_well_typed] 프로그램에
-- 대해 _완전히 투명_하다. SME로 완전한 투명성을 얻으려면 프로그램이 더 강한 조건인 TSNI를 만족해야
-- 했다([tsni_transparent_sme_com]).
-- 
--     The public slice keeps only the parts of the program whose labels
--     can flow to [public], and replaces everything else, including
--     whole conditionals and loops with secret guards, by [skip]: *)
-- 공개 부분에는 라벨이 [public]으로 흐를 수 있는 구문만 남긴다. 나머지는 [skip]으로 바꾸는데, 비밀
-- 조건에 따라 분기하거나 반복하는 경우에는 조건문이나 반복문 전체를 바꾼다.
-- 
-- Fixpoint pub_slice (L:label_map) (c:com) : com :=
--   match c with
--   | <{ skip }> => <{ skip }>
--   | <{ x := a }> =>
--       if can_flow (L x) public then <{ x := a }> else <{ skip }>
--   | <{ c1 ; c2 }> => <{ pub_slice L c1 ; pub_slice L c2 }>
--   | <{ if b then c1 else c2 end }> =>
--       if can_flow (label_of_bexp L b) public
--       then <{ if b then pub_slice L c1 else pub_slice L c2 end }>
--       else <{ skip }>
--   | <{ while b do c1 end }> =>
--       if can_flow (label_of_bexp L b) public
--       then <{ while b do pub_slice L c1 end }>
--       else <{ skip }>
--   end.
-- 
-- (** In [pub_slice] we test [can_flow (L x) public] instead of
--     directly comparing labels for equality, since this is the
--     formulation that generalizes to richer label lattices: the
--     slice at level [l] would keep the parts of the program whose
--     labels can flow to [l], as in the distributed program
--     partitioning works cited above. With only two labels, flowing
--     to [public] simply means being [public], as the following
--     lemma records: *)
-- [pub_slice]에서는 라벨이 같은지 직접 비교하는 대신 [can_flow (L x) public]을 검사한다. 이렇게
-- 쓰면 더 복잡한 라벨 격자에도 일반화할 수 있다. 위의 분산 프로그램 분할 연구처럼, 수준 [l]에
-- 해당하는 부분을 추출할 때는 라벨에서 [l]로 정보가 흐를 수 있는 구문만 남기면 된다. 라벨이 두
-- 개뿐인 경우 [public]으로 흐를 수 있다는 것은 곧 라벨이 [public]이라는 뜻이다. 다음 보조정리가 그
-- 사실을 나타낸다.
-- 
-- Lemma can_flow_public : forall {l},
--   can_flow l public = true -> l = public.
-- Proof. destruct l; [reflexivity | discriminate]. Qed.
-- 
-- (** Let us look at what [pub_slice] produces for some of our
--     earlier example programs, using the label map [LXP]
--     in which only [X] is public. Our old [termination_leak] example
--     is [ni_well_typed], which we can show using the type-checker: *)
-- [X]만 공개인 라벨 맵 [LXP]를 사용해 앞의 예제에 [pub_slice]를 적용해 보자. 예전에 본
-- [termination_leak]는 [ni_well_typed]이며, 타입 검사기로 이를 보일 수 있다.
-- 
-- Print termination_leak.
-- (* = <{ if Y = 0
--         then while true do skip end
--         else skip end }> *)
-- 
-- Example termination_leak_ni_well_typed :
--   LXP ;; public |-ni- termination_leak.
-- Proof. apply ni_type_checker_sound. reflexivity. Qed.
-- 
-- (** Its public slice drops the program entirely: the guard is
--     secret, so the whole conditional -- including the loop it
--     contains -- is replaced by [skip]: *)
-- 공개 부분을 추출하면 프로그램 전체가 사라진다. 분기 조건이 비밀이어서 안에 있는 반복문을 포함해
-- 조건문 전체가 [skip]으로 바뀌기 때문이다.
-- 
-- Definition pub_slice_termination_leak : com :=
--   <{ skip }>.
-- 
-- Lemma pub_slice_termination_leak_check :
--   pub_slice LXP termination_leak = pub_slice_termination_leak.
-- Proof. reflexivity. Qed.
-- 
-- (** For a program that also does something public, only the
--     secret-guarded part is dropped. Recall [secure_com3], which
--     branches on a secret and is nevertheless [ni_well_typed] (see
--     [secure_com3_ni_well_typed]): its whole conditional is replaced
--     by [skip], while the public assignment survives: *)
-- 공개 데이터를 처리하는 코드도 있으면 비밀 조건에 따라 실행되는 부분만 제거한다. [secure_com3]는
-- 비밀값에 따라 분기하면서도 [ni_well_typed]였다([secure_com3_ni_well_typed]). 이 프로그램에서는
-- 조건문 전체가 [skip]으로 바뀌지만 공개 변수에 대입하는 명령은 남는다.
-- 
-- Print secure_com3.
-- (* = <{ if Y=0 then Z := 0 else skip end; X := 42 }> *)
-- 
-- Definition pub_slice_secure_com3 : com :=
--   <{ skip; X := 42 }>.
-- 
-- Lemma pub_slice_secure_com3_check :
--   pub_slice LXP secure_com3 = pub_slice_secure_com3.
-- Proof. reflexivity. Qed.
-- 
-- (** **** Exercise: 1 star, standard, optional (pub_slice_secure_com)
-- **** 연습문제: 별 1개, 표준, 선택 (pub_slice_secure_com)
-- 
--     Write down explicitly the program that [pub_slice] produces for
--     the [secure_com] example from [Noninterference], and check
--     your answer using the transformation: *)
-- [Noninterference]의 예제 [secure_com]에 [pub_slice]를 적용하면 어떤 프로그램이 나오는지 직접
-- 적은 뒤 실제 변환 결과와 비교하라.
-- 
-- Print secure_com.
-- (* = <{ X := X+1; Y := (X-1)+Y*2 }> *)
-- 
-- (** This example is also [ni_well_typed]: *)
-- 이 예도 [ni_well_typed]를 만족한다.
-- 
-- Example secure_com_ni_well_typed :
--   LXP ;; public |-ni- secure_com.
-- Proof. apply ni_type_checker_sound. reflexivity. Qed.
-- 
-- Definition pub_slice_secure_com : com
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
-- Lemma pub_slice_secure_com_check :
--   pub_slice LXP secure_com = pub_slice_secure_com.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Dropping secret-guarded conditionals and loops wholesale is
--     justified for [ni_well_typed] programs: their pc discipline
--     ensures that under a secret guard only secret variables are
--     assigned, which is exactly the confinement property we proved
--     as [secret_run]. This gives the following correctness result,
--     in which the slice runs from any state [t] that agrees with the
--     original initial state [s] on the public variables -- making
--     explicit that the slice only needs the public inputs. Viewing
--     [pub_slice] as a compiler from a program to its public slice,
--     this is a _forward compiler correctness_ result, up to public
--     equivalence: every run of the original program is matched by a
--     run of the compiled one: *)
-- [ni_well_typed]인 프로그램에서는 비밀 조건의 조건문과 반복문을 통째로 제거해도 된다. pc 라벨
-- 규칙에 따라 비밀 조건 아래에서는 비밀 변수에만 대입할 수 있기 때문이다. 이것이 [secret_run]에서
-- 증명한 제한 성질이다. 여기서 다음 정확성 정리를 얻는다. 공개 변수의 값이 원래 초기 상태 [s]와
-- 같다면 임의의 상태 [t]에서 공개 부분을 실행해도 된다. 즉 공개 부분의 실행에는 공개 입력만
-- 필요하다. [pub_slice]를 프로그램에서 공개 부분을 생성하는 컴파일러로 보면, 이는 공개 관점에서의
-- 동치까지 고려한 _정방향 컴파일러 정확성_이다. 원래 프로그램의 각 실행에 대응하는 컴파일된
-- 프로그램의 실행이 존재한다.
-- 
-- Theorem pub_slice_fwd_correct : forall L c s s' t,
--   L ;; public |-ni- c ->
--   s =[ c ]=> s' ->
--   pub_equiv L s t ->
--   exists t', t =[ pub_slice L c ]=> t' /\ pub_equiv L s' t'.
-- Proof.
--   intros L c s s' t Hwt0 Heval.
--   generalize dependent t. generalize dependent Hwt0.
--   induction Heval
--     as [ s | s a n x Hae
--        | c1 c2 s s1 s2 Hev1 IH1 Hev2 IH2
--        | s s' b c1 c2 Hbv Hev IH
--        | s s' b c1 c2 Hbv Hev IH
--        | b s c1 Hbv
--        | s s1 s2 b c1 Hbv Hev1 IH1 Hev2 IH2 ];
--     intros Hwt t Ht;
--     inversion Hwt
--       as [ pc | pc X a' la Ha Hflow
--          | pc c1' c2' Hc1 Hc2
--          | pc b' l c1' c2' Hb Hc1 Hc2
--          | pc b' l c1' Hb Hc1 ]; subst; simpl.
--   - (* E_Skip *) exists t. split; [constructor | assumption].
--   - (* E_Asgn *)
--     destruct (L x) eqn:HLx; simpl.
--     + (* L x = public *)
--       simpl in Hflow. apply can_flow_public in Hflow. subst la.
--       exists (x !-> aeval t a; t). split.
--       * apply E_Asgn. reflexivity.
--       * rewrite (noninterferent_aexp Ht Ha).
--         apply pub_equiv_update_same. assumption.
--     + (* L x = secret *)
--       exists t. split; [constructor |].
--       apply pub_equiv_update_secret_l; assumption.
--   - (* E_Seq *)
--     edestruct IH1 as [t1 [He1 Hq1]]; eauto.
--     edestruct IH2 as [t2 [He2 Hq2]]; eauto.
--     exists t2. split; [eapply E_Seq; eauto | assumption].
--   - (* E_IfTrue *)
--     apply label_of_bexp_unique in Hb as Hlab.
--     rewrite <- Hlab. destruct l; simpl.
--     + (* public guard *)
-- 공개 조건
--       edestruct IH as [t' [He Hq]]; eauto.
--       exists t'. split; [| assumption].
--       apply E_IfTrue; [| assumption].
--       rewrite <- (noninterferent_bexp Ht Hb). assumption.
--     + (* secret guard *)
-- 비밀 조건
--       exists t. split; [constructor |].
--       assert (Hconf : pub_equiv L s s')
--         by (eapply secret_run; [exact Hc1 | assumption]).
--       eapply pub_equiv_trans;
--         [apply pub_equiv_sym; eassumption | assumption].
--   - (* E_IfFalse *)
--     apply label_of_bexp_unique in Hb as Hlab.
--     rewrite <- Hlab. destruct l; simpl.
--     + edestruct IH as [t' [He Hq]]; eauto.
--       exists t'. split; [| assumption].
--       apply E_IfFalse; [| assumption].
--       rewrite <- (noninterferent_bexp Ht Hb). assumption.
--     + exists t. split; [constructor |].
--       assert (Hconf : pub_equiv L s s')
--         by (eapply secret_run; [exact Hc2 | assumption]).
--       eapply pub_equiv_trans;
--         [apply pub_equiv_sym; eassumption | assumption].
--   - (* E_WhileFalse *)
--     apply label_of_bexp_unique in Hb as Hlab.
--     rewrite <- Hlab. destruct l; simpl.
--     + exists t. split; [| assumption].
--       apply E_WhileFalse.
--       rewrite <- (noninterferent_bexp Ht Hb). assumption.
--     + exists t. split; [constructor | assumption].
--   - (* E_WhileTrue *)
--     apply label_of_bexp_unique in Hb as Hlab.
--     rewrite <- Hlab. destruct l; simpl.
--     + (* public guard *)
-- 공개 조건
--       edestruct IH1 as [t1 [He1 Hq1]]; eauto.
--       edestruct IH2 as [t2 [He2 Hq2]]; eauto.
--       simpl in He2. rewrite <- Hlab in He2. simpl in He2.
--       exists t2. split; [| assumption].
--       eapply E_WhileTrue; [| eassumption | eassumption].
--       rewrite <- (noninterferent_bexp Ht Hb). assumption.
--     + (* secret guard *)
-- 비밀 조건
--       exists t. split; [constructor |].
--       assert (Hwtsec : L ;; secret |-ni- <{ while b do c1 end }>).
--       { eapply NIWT_While; [eassumption |]. exact Hc1. }
--       assert (Hfull : s =[ while b do c1 end ]=> s2)
--         by (eapply E_WhileTrue; eauto).
--       assert (Hconf : pub_equiv L s s2)
--         by (eapply secret_run; eassumption).
--       eapply pub_equiv_trans;
--         [apply pub_equiv_sym; eassumption | assumption].
-- Qed.
-- 
-- (** The generality of running the slice from any publicly
--     equivalent state [t] is precisely the security content of
--     [pub_slice_fwd_correct]: since [t] can differ arbitrarily from
--     [s] on the secret variables, the slice computes the right
--     public outputs even when run on a state from which the secrets
--     are simply absent. This is what makes partitioning meaningful:
--     the public part can run on a host that never receives the
--     secrets. Concretely, we can zero out all secret variables
--     using [split_state] from [Noninterference], which
--     preserves public equivalence, as we already proved there in
--     [pub_equiv_split_state]. *)
-- [pub_slice_fwd_correct]가 임의의 공개 동치 상태 [t]에서 공개 부분을 실행하도록 허용한다는 데 이
-- 정리의 보안상 의미가 있다. 비밀 변수에 대해서는 [t]가 [s]와 아무리 달라도 되므로, 비밀이 아예
-- 없는 상태에서 실행해도 올바른 공개 출력을 계산한다. 이 덕분에 비밀을 전달받은 적이 없는
-- 호스트에서도 공개 부분을 실행할 수 있다. 구체적으로는 [Noninterference]의 [split_state]로 비밀
-- 변수를 모두 0으로 만들 수 있다. 이 연산이 공개 관점에서 동치를 보존한다는 것은 그 장의
-- [pub_equiv_split_state]에서 이미 증명했다.
-- 
-- (** **** Exercise: 1 star, standard, optional (pub_slice_fwd_correct_split)
-- **** 연습문제: 별 1개, 표준, 선택 (pub_slice_fwd_correct_split)
-- 
--     Show that the slice still computes the same public outputs as
--     the original program when it is run on the state with the
--     secrets zeroed out, by instantiating [pub_slice_fwd_correct]: *)
-- [pub_slice_fwd_correct]에 적절한 초기 상태를 대입해, 비밀 변수의 값을 모두 0으로 만든 상태에서
-- 공개 부분을 실행해도 원래 프로그램과 같은 공개 출력을 계산한다는 것을 보여라.
-- 
-- Corollary pub_slice_fwd_correct_split : forall L c s s',
--   L ;; public |-ni- c ->
--   s =[ c ]=> s' ->
--   exists t',
--     split_state s L public =[ pub_slice L c ]=> t' /\
--     pub_equiv L s' t'.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** The [ni_well_typed] hypothesis of [pub_slice_fwd_correct]
--     cannot be dropped -- and it cannot even be weakened to semantic
--     noninterference. Recall [secure_com2] from the beginning of this
--     chapter, which is noninterferent (see
--     [noninterference_secure_com2]) but not [ni_well_typed], since it
--     assigns to the public variable [X] under a secret guard: *)
-- [pub_slice_fwd_correct]의 [ni_well_typed] 가설은 생략할 수 없으며, 의미론적 비간섭성만 요구하는
-- 더 약한 가설로 바꿀 수도 없다. 이 장의 처음에 본 [secure_com2]는 비간섭성을 만족하지만([noninterference_secure_com2]),
-- 비밀 조건 아래에서 공개 변수 [X]에 대입하므로 [ni_well_typed]는 아니다.
-- 
-- Print secure_com2.
-- (* = <{ if Y = 0 then X := Y else X := 0 end }> *)
-- 
-- (** Its public slice drops the whole secret-guarded conditional: *)
-- 이 프로그램에서 공개 부분을 추출하면 비밀 조건이 붙은 조건문 전체가 사라진다.
-- 
-- Lemma pub_slice_secure_com2 :
--   pub_slice LXP secure_com2 = <{ skip }>.
-- Proof. reflexivity. Qed.
-- 
-- (** This slice is not correct though: [secure_com2] always ends with
--     [X = 0] (we proved this as [secure_com2_leaves_X_eq_0]), while
--     the [skip] slice leaves [X] unchanged, so starting from a state
--     with [X = 1] the two final states are not publicly equivalent: *)
-- 그 결과는 올바른 공개 부분이 아니다. [secure_com2]는 항상 [X = 0]인 상태에서 끝나지만([secure_com2_leaves_X_eq_0]),
-- 추출된 [skip]은 [X]를 그대로 둔다. 따라서 [X = 1]인 상태에서 시작하면 두 최종 상태는 공개
-- 관점에서 동치가 아니다.
-- 
-- Lemma pub_slice_secure_com2_incorrect :
--   ~ (forall s s' t',
--        s =[ secure_com2 ]=> s' ->
--        s =[ pub_slice LXP secure_com2 ]=> t' ->
--        pub_equiv LXP s' t').
-- Proof.
--   intros H.
--   assert (Hc : (X !-> 1) =[ secure_com2 ]=> (X !-> 0; X !-> 1)).
--   { apply E_IfTrue; [reflexivity |]. apply E_Asgn. reflexivity. }
--   assert (Hs : (X !-> 1) =[ pub_slice LXP secure_com2 ]=> (X !-> 1)).
--   { rewrite pub_slice_secure_com2. constructor. }
--   specialize (H _ _ _ Hc Hs X Logic.eq_refl).
--   discriminate H.
-- Qed.
-- 
-- (** Interestingly, the culprit is not security: [secure_com2] is
--     noninterferent, and---since it has no loops---it can even be
--     viewed as a function on states, which is then semantically
--     splittable in the sense of [Noninterference]. The culprit
--     is rather the simple _syntactic_ slice, which cannot see that
--     the two branches happen to compute the same public result: a
--     partitioning that could see this would simply use [X := 0] as
--     the public part, which computes the correct public output
--     without mentioning any secrets. Discovering such semantic
--     coincidences is beyond a syntactic transformation though, so
--     the correctness of [pub_slice] has to rely on the type system,
--     which conservatively rejects programs like this one. *)
-- 문제의 원인은 프로그램의 보안성이 아니다. [secure_com2]는 비간섭성을 만족하며 반복문이 없으므로
-- 상태를 변환하는 함수로 볼 수 있다. 따라서 [Noninterference]에서 본 의미로는 분할도 가능하다.
-- 문제는 단순한 _구문적_ 추출만으로 두 분기가 우연히 같은 공개 결과를 계산한다는 사실을 알아낼 수
-- 없다는 데 있다. 그 사실을 안다면 [X := 0]만 공개 부분으로 삼아 비밀을 전혀 언급하지 않고도
-- 올바른 공개 출력을 얻을 수 있다. 하지만 이런 의미론적 일치를 알아내는 일은 구문적 변환의 범위를
-- 벗어난다. 그래서 [pub_slice]의 정확성은 이 예처럼 판별하기 어려운 프로그램을 보수적으로 거부하는
-- 타입 시스템에 의존한다.
-- 
-- (** We can also reassemble the original behavior from the two
--     parts: merging the public variables of the slice's final
--     state with the secret variables of the original run's final
--     state recovers the original final state exactly -- which is
--     what makes program partitioning not just secure, but also
--     useful. This is the program-level analogue of the equation
--     [f pi si = (pf pi, sf pi si)] from [noninterferent_splittable]:
--     the final state decomposes into a public half, computed by
--     the slice from the public inputs alone (the slice can run
--     from any state [t] that agrees with [s] on the public
--     variables, say on an untrusted host where the secret
--     variables hold arbitrary unrelated values), and a secret
--     half, taken here from the original run. In the proof below we
--     also use that Imp evaluation is deterministic, to relate the
--     given run of the slice to the one produced by
--     [pub_slice_fwd_correct]. *)
-- 두 부분을 합쳐 원래 동작을 복원할 수도 있다. 공개 부분의 최종 상태에서 공개 변수를 가져오고 원래
-- 실행의 최종 상태에서 비밀 변수를 가져와 병합하면 원래 최종 상태가 정확히 복원된다. 분할이 안전할
-- 뿐 아니라 실용적인 이유다. 이는 [noninterferent_splittable]의 등식 [f pi si = (pf pi, sf pi si)]을
-- 프로그램 수준에서 나타낸 것이다. 공개 부분은 공개 입력만으로 최종 상태의 공개값을 계산한다. 공개
-- 변수 값만 [s]와 같으면 어느 상태 [t]에서 실행해도 되므로 신뢰할 수 없는 호스트의 비밀 변수에
-- 무관한 값이 들어 있어도 괜찮다. 비밀값은 원래 실행에서 가져온다. 아래 증명에서는 주어진 공개
-- 부분의 실행과 [pub_slice_fwd_correct]가 구성한 실행을 연결하기 위해 Imp 평가의 결정성도
-- 사용한다.
-- 
-- Corollary pub_slice_merge : forall L c s s' t t',
--   L ;; public |-ni- c ->
--   s =[ c ]=> s' ->
--   pub_equiv L s t ->
--   t =[ pub_slice L c ]=> t' ->
--   merge_states t' s' L = s'.
-- Proof.
--   intros L c s s' t t' Hwt Hev Hpe Hevp.
--   destruct (pub_slice_fwd_correct L c s s' t Hwt Hev Hpe)
--     as [t'' [Hevp' Hq]].
--   assert (t' = t''). { eapply ceval_deterministic; eauto. }
--   subst t'.
--   apply merge_state_pub_equiv. apply pub_equiv_sym. assumption.
-- Qed.
-- 
-- (** Instantiating [t] with the state with the secrets zeroed out
--     gives exactly the recipe of [sme_com] from
--     [Noninterference]: run one copy of the code on the state
--     with the secrets zeroed out and keep its public results, run
--     another copy on the full state and keep its secret results,
--     then merge. The only difference is that here the first copy
--     runs just the public slice, instead of the whole program. The
--     corollary below corresponds to the key step in the proof of
--     SME's transparency result [somewhat_transparent_sme_com]: the
--     merge recovers the original final state exactly: *)
-- [t]에 비밀 변수를 모두 0으로 만든 상태를 대입하면 [Noninterference]의 [sme_com]에서 본 절차를
-- 얻는다. 한 사본은 비밀값을 지운 상태에서 실행해 공개 결과를 취하고, 다른 사본은 전체 상태에서
-- 실행해 비밀 결과를 취한 뒤 둘을 합친다. 여기서 달라지는 점은 첫 사본으로 프로그램 전체가 아닌
-- 공개 부분만 실행한다는 것이다. 아래 따름정리는 SME의 투명성 정리 [somewhat_transparent_sme_com]
-- 증명에서 핵심이 된 단계에 해당한다. 병합하면 원래 최종 상태가 정확히 복원된다.
-- 
-- Corollary pub_slice_split_merge : forall L c s ss ps,
--   L ;; public |-ni- c ->
--   s =[ c ]=> ss ->
--   split_state s L public =[ pub_slice L c ]=> ps ->
--   merge_states ps ss L = ss.
-- Proof.
--   intros L c s ss ps Hwt Hev Hevp.
--   assert (Hpe : pub_equiv L s (split_state s L public)).
--   { apply pub_equiv_sym. apply pub_equiv_split_state. }
--   apply (pub_slice_merge L c s ss (split_state s L public) ps
--            Hwt Hev Hpe Hevp).
-- Qed.
-- 
-- (** Going one step further, we can package partitioned execution
--     as a relation between initial and final states, in the style
--     of [sme_com] from [Noninterference]: *)
-- 한 걸음 더 나아가 [Noninterference]의 [sme_com]처럼 분할 실행을 초기 상태와 최종 상태 사이의
-- 관계로 정의할 수 있다.
-- 
-- Print sme_com. (* [[
-- = fun L c s s' => exists ps ss, split_state s L public =[ c ]=> ps /\
--     s =[ c ]=> ss /\
--     merge_states ps ss L = s'. ]]
-- *)
-- 
-- Definition partition_com (L:label_map) (c:com) (s s':state) : Prop :=
--   exists ps ss, split_state s L public =[ pub_slice L c ]=> ps /\
--     s =[ c ]=> ss /\
--     merge_states ps ss L = s'.
-- 
-- From Stdlib Require Import FunctionalExtensionality.
-- 
-- (** **** Exercise: 2 stars, standard, optional (noninterferent_com_partition)
-- **** 연습문제: 별 2개, 표준, 선택 (noninterferent_com_partition)
-- 
--     For an _enforcement mechanism_, security should hold for all
--     programs, not just for the well-typed ones. This is indeed
--     the case: [partition_com L] is a noninterferent evaluation
--     relation for _any_ program [c], even an insecure one.
--     Intuitively, the public outputs are computed by the slice
--     from the state with the secrets zeroed out, so two publicly
--     equivalent initial states lead to the very same public
--     outputs. Prove this by adapting the proof of
--     [noninterferent_com_sme] from [Noninterference]: *)
-- 보안을 _강제하는 기법_이라면 타입 검사를 통과한 프로그램에 한정하지 않고 모든 프로그램에
-- 보안성을 보장해야 한다. 실제로 [partition_com L]은 안전하지 않은 프로그램을 포함한 _모든_
-- 프로그램 [c]에 대해 비간섭성을 만족하는 평가 관계다. 공개 부분은 비밀값을 지운 상태에서 공개
-- 출력을 계산하므로 공개 관점에서 동치인 두 초기 상태는 정확히 같은 공개 출력을 낸다.
-- [Noninterference]의 [noninterferent_com_sme] 증명을 응용해 이 사실을 증명하라.
-- 
-- Theorem noninterferent_com_partition : forall L c,
--   noninterferent_com_R (partition_com L) L c.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** For [ni_well_typed] programs, partitioned execution is a _fully
--     transparent_ enforcement mechanism: it has exactly the same
--     behaviors as the original program. The intuition is that a
--     partitioned execution is nothing more than a run of the original
--     program plus a run of the slice, and our previous results already
--     relate the two. In the left-to-right direction,
--     [pub_slice_fwd_correct_split] provides the run of the slice
--     whenever the original program terminates; in the right-to-left
--     direction, [pub_slice_split_merge] shows that the merge lands back
--     exactly on the original run's final state. For SME, only the
--     right-to-left direction holds for noninterferent programs
--     ([somewhat_transparent_sme_com]); the left-to-right direction
--     needs TSNI ([tsni_transparent_sme_com]), since SME's public copy
--     runs the whole program, which can diverge on the state with the
--     secrets zeroed out even when the original run terminates (as
--     [termination_leak] does whenever [Y <> 0]). The slice can also
--     diverge, but only in loops under public control, which run the
--     same way on the zeroed state as in the original run. *)
-- [ni_well_typed] 프로그램에서 분할 실행은 원래 프로그램과 동작이 정확히 일치하는 _완전히 투명한_
-- 보안 기법이다. 분할 실행은 원래 프로그램과 그 공개 부분을 각각 한 번씩 실행한 것이며, 앞의
-- 정리들이 두 실행의 관계를 이미 보여 준다. 정방향으로는 원래 프로그램이 종료할 때마다
-- [pub_slice_fwd_correct_split]로 공개 부분의 실행을 얻는다. 역방향으로는 [pub_slice_split_merge]에
-- 의해 병합 결과가 원래 실행의 최종 상태와 정확히 같다. SME에서는 비간섭성만으로 역방향만
-- 보장되고([somewhat_transparent_sme_com]), 정방향에는 TSNI가 필요하다([tsni_transparent_sme_com]).
-- SME의 공개 사본은 프로그램 전체를 실행하므로 원래 실행이 종료해도 비밀값을 지운 상태에서는
-- 발산할 수 있기 때문이다. [termination_leak]에서 [Y <> 0]일 때가 그 예다. 추출된 공개 부분도
-- 발산할 수는 있지만 공개 조건의 반복문에서만 가능하므로 그 반복문은 비밀값을 지운 상태와 원래
-- 상태에서 같은 방식으로 실행된다.
-- 
-- Theorem transparent_partition_com : forall L c,
--   L ;; public |-ni- c ->
--   forall s s', s =[ c ]=> s' <-> partition_com L c s s'.
-- Proof.
--   intros L c Hwt s s'. unfold partition_com. split.
--   - intros Hev.
--     destruct (pub_slice_fwd_correct_split L c s s' Hwt Hev)
--       as [ps [Hp Hpe]].
--     exists ps. exists s'. split.
--     + assumption.
--     + split.
--       * assumption.
--       * apply merge_state_pub_equiv. apply pub_equiv_sym.
--         assumption.
--   - intros [ps [ss [Hp [Hs Hm]]]]. subst s'.
--     rewrite (pub_slice_split_merge L c s ss ps Hwt Hs Hp).
--     assumption.
-- Qed.
-- 
-- (** Since partitioned execution has exactly the same behaviors as the
--     original program, it also inherits its security. For instance, for
--     [ts_well_typed] programs ordinary execution satisfies TSNI
--     ([ts_well_typed_tsni]), so partitioned execution does too -- for
--     free. (For all other programs, [partition_com] still does not
--     enforce TSNI: a partitioned execution exists only when the
--     original program terminates, and for insecure programs termination
--     can depend on the secrets.) *)
-- 분할 실행은 원래 프로그램과 동작이 정확히 같으므로 원래 프로그램의 보안성도 물려받는다. 예를
-- 들어 [ts_well_typed]인 프로그램은 일반 실행이 TSNI를 만족하므로([ts_well_typed_tsni]) 분할 실행
-- 역시 추가 증명 없이 TSNI를 만족한다. 임의의 프로그램에 대해 [partition_com]이 TSNI를 강제하는
-- 것은 아니다. 분할 실행이 존재하려면 원래 프로그램이 종료해야 하는데, 안전하지 않은
-- 프로그램에서는 종료 여부가 비밀에 의존할 수 있기 때문이다.
-- 
-- Corollary tsni_com_partition : forall L c,
--   L ;; public |-ts- c ->
--   tsni_com_R (partition_com L) L c.
-- Proof.
--   intros L c Hwt.
--   assert (Hni : L ;; public |-ni- c).
--   { apply ts_well_typed_ni_well_typed. assumption. }
--   unfold tsni_com_R. intros s1 s2 s1' Hp1 Heq.
--   apply transparent_partition_com in Hp1; try assumption.
--   destruct (ts_well_typed_tsni L c Hwt s1 s2 s1' Hp1 Heq)
--     as [s2' [Hev2 Heq']].
--   exists s2'. split.
--   - apply transparent_partition_com; assumption.
--   - assumption.
-- Qed.
-- 
-- (** So far the slice is only trustworthy in the company of the
--     original program: a [partition_com] execution always carries a run
--     of the original program with it, and all our results assumed that
--     run as a hypothesis -- even [tsni_com_partition], whose
--     [ts_well_typed] assumption only serves to make the original
--     program itself TSNI. Can the slice also stand on its own though?
--     That is, can we conclude from a run of the slice _alone_ what the
--     original program would do -- turning the slice from a correct
--     _component_ of partitioned execution into a correct _replacement_
--     for the original program on the public side? For this we would
--     need the converse of [pub_slice_fwd_correct]: from a run of the
--     slice, reconstruct a matching run of the original program.
-- 지금까지는 원래 실행이 함께 있을 때에만 공개 부분을 신뢰할 수 있었다. [partition_com] 실행에는
-- 항상 원래 프로그램의 실행이 포함되며 지금까지의 모든 결과가 이 실행을 전제했다.
-- [tsni_com_partition]도 [ts_well_typed]를 요구하는 이유가 원래 프로그램 자체의 TSNI를 보장하기
-- 위해서였다. 그렇다면 공개 부분 _하나만_ 실행한 결과로 원래 프로그램의 동작을 알아낼 수 있을까?
-- 가능하다면 공개 부분은 분할 실행의 올바른 _구성 요소_를 넘어, 공개 출력의 관점에서 원래
-- 프로그램을 _대체_할 수 있다. 그러려면 [pub_slice_fwd_correct]의 역방향, 곧 공개 부분의 실행에서
-- 원래 프로그램의 대응 실행을 구성하는 정리가 필요하다.
-- 
--     Like the forward direction, this reconstruction can only work
--     under a typing assumption; but [ni_well_typed], which sufficed for
--     all our correctness and transparency results so far, is not strong
--     enough here. The obstacle is the very property that was a feature
--     for transparency just above. There we relied on the slice
--     terminating whenever the original program terminates; but this
--     implication only goes one way: since the slice drops
--     secret-guarded code containing loops, it can also terminate when
--     the original program does not. For instance, we saw above that the
--     slice of [termination_leak] is just [skip], which always
--     terminates, while [termination_leak] itself loops forever when
--     [Y = 0].  Like most results in this chapter, forward compiler
--     correctness is thus termination-insensitive.
-- 정방향과 마찬가지로 역방향에도 타이핑 가설이 필요하다. 그런데 지금까지의 정확성과 투명성에
-- 충분했던 [ni_well_typed]만으로는 부족하다. 투명성 증명에서 유용했던 성질이 역방향에서는 걸림돌이
-- 된다. 원래 프로그램이 종료하면 공개 부분도 종료하지만, 공개 부분은 비밀 조건에 들어 있는
-- 반복문을 제거하므로 원래 프로그램이 종료하지 않아도 종료할 수 있다. 예를 들어 [termination_leak]의
-- 공개 부분은 언제나 종료하는 [skip]이지만 [termination_leak] 자체는 [Y = 0]일 때 무한히 반복한다.
-- 따라서 정방향 컴파일러 정확성은 이 장의 다른 결과 대부분과 마찬가지로 종료 비민감 성질이다.
-- 
--     For [ts_well_typed] programs the situation is better:
--     secret-guarded loops are disallowed, and secret-guarded code
--     always terminates (we proved this as
--     [ts_secret_run_terminating]). This will allow us to also
--     reconstruct a run of the original program from any terminating run
--     of the slice. Towards proving this, we start with three simple
--     inversion lemmas for [ts_well_typed]: *)
-- [ts_well_typed]인 프로그램에서는 상황이 달라진다. 비밀 조건 아래에서는 반복문이 허용되지 않고 그
-- 구간의 코드는 언제나 종료한다([ts_secret_run_terminating]). 이 성질 덕분에 공개 부분의 종료한
-- 실행으로부터 원래 프로그램의 대응 실행도 구성할 수 있다. 이를 증명하기 위해 먼저 [ts_well_typed]에
-- 관한 간단한 역산 보조정리 세 개를 준비한다.
-- 
-- Lemma ts_asgn_inv : forall L pc x a,
--   L ;; pc |-ts- <{ x := a }> ->
--   can_flow (join pc (label_of_aexp L a)) (L x) = true.
-- Proof.
--   intros L pc x a H.
--   inversion H as [ pc0 | pc0 X0 a0 la Ha Hf | pc0 ca cb Hca Hcb
--     | pc0 b0 l ca cb Hb Hca Hcb | b0 ca Hb Hca ]; subst.
--   erewrite <- label_of_aexp_unique; eassumption.
-- Qed.
-- 
-- Lemma ts_if_inv : forall L pc b c1 c2,
--   L ;; pc |-ts- <{ if b then c1 else c2 end }> ->
--   L ;; join pc (label_of_bexp L b) |-ts- c1 /\
--   L ;; join pc (label_of_bexp L b) |-ts- c2.
-- Proof.
--   intros L pc b c1 c2 H.
--   inversion H as [ pc0 | pc0 X0 a0 la Ha Hf | pc0 ca cb Hca Hcb
--     | pc0 b0 l ca cb Hb Hca Hcb | b0 ca Hb Hca ]; subst.
--   apply label_of_bexp_unique in Hb. subst. auto.
-- Qed.
-- 
-- Lemma ts_while_inv : forall L pc b c1,
--   L ;; pc |-ts- <{ while b do c1 end }> ->
--   label_of_bexp L b = public /\ L ;; public |-ts- c1.
-- Proof.
--   intros L pc b c1 H.
--   inversion H as [ pc0 | pc0 X0 a0 la Ha Hf | pc0 ca cb Hca Hcb
--     | pc0 b0 l ca cb Hb Hca Hcb | b0 ca Hb Hca ]; subst.
--   apply label_of_bexp_unique in Hb.
--   split; [symmetry; assumption | assumption].
-- Qed.
-- 
-- (** The following theorem delivers the promised converse for
--     [ts_well_typed] programs: from any terminating run of the
--     slice, started in a state [t] publicly equivalent to [s], we
--     can reconstruct a run of the original program from [s] that
--     ends in a state publicly equivalent to the slice's final state.
--     In compiler terminology this is a _backward compiler
--     correctness_ result: every run of the compiled program is
--     matched by a run of the original one. We will prove another
--     backward compiler correctness result for a security-related
--     program transformation in [SpecCT]. The proof goes by
--     induction on the evaluation derivation of the slice, rebuilding
--     the corresponding run of the original program step by step: *)
-- 다음 정리는 [ts_well_typed]인 프로그램에 대해 앞에서 예고한 역을 보인다. [s]와 공개 관점에서
-- 동치인 상태 [t]에서 공개 부분의 실행이 종료하면, [s]에서 시작해 공개 부분의 최종 상태와 공개
-- 관점에서 동치인 상태에 도달하는 원래 프로그램의 실행을 구성할 수 있다. 컴파일러의 용어로는
-- 컴파일된 프로그램의 각 실행에 원래 프로그램의 실행이 대응하는 _역방향 컴파일러 정확성_이다.
-- [SpecCT]에서는 다른 보안 관련 프로그램 변환에 대해서도 역방향 정확성을 증명한다. 여기서는 공개
-- 부분의 평가 유도에 대해 귀납하면서 원래 프로그램의 대응 실행을 한 단계씩 복원한다.
-- 
-- Theorem pub_slice_bwd_correct : forall L c s t t',
--   L ;; public |-ts- c ->
--   t =[ pub_slice L c ]=> t' ->
--   pub_equiv L s t ->
--   exists s', s =[ c ]=> s' /\ pub_equiv L s' t'.
-- Proof.
--   intros L c s t t' Hwt0 Heval.
--   remember (pub_slice L c) as cw eqn:Hc0.
--   generalize dependent s.
--   generalize dependent Hwt0. generalize dependent c.
--   induction Heval
--     as [ t | t a n x Hae
--        | cw1 cw2 t t1 t2 Hev1 IH1 Hev2 IH2
--        | t t' b cw1 cw2 Hbv Hev IH
--        | t t' b cw1 cw2 Hbv Hev IH
--        | b t cw1 Hbv
--        | t t1 t2 b cw1 Hbv Hev1 IH1 Hev2 IH2 ];
--     intros c Hc Hwt s Hs;
--     destruct c as [| X A | C1 C2 | B C1 C2 | B C1];
--     simpl in Hc; try discriminate;
--     try (destruct (can_flow (L X) public); discriminate);
--     try (destruct (can_flow (label_of_bexp L B) public); discriminate).
--   - (* E_Skip / skip *)
--     exists s. split; [constructor | assumption].
--   - (* E_Skip / dropped assignment *)
--     destruct (can_flow (L X) public) eqn:HX; [discriminate |].
--     exists (X !-> aeval s A; s). split.
--     + apply E_Asgn. reflexivity.
--     + apply pub_equiv_update_secret_l; [assumption |].
--       destruct (L X); [discriminate | reflexivity].
--   - (* E_Skip / dropped if (secret guard) *)
-- E_Skip에 대응하는 경우다. 조건이 비밀이므로 if문을 제거했다.
--     destruct (can_flow (label_of_bexp L B) public) eqn:Hg;
--       [discriminate |].
--     apply ts_if_inv in Hwt. destruct Hwt as [HcA HcB].
--     destruct (label_of_bexp L B) eqn:Hlab; [discriminate |].
--     simpl in HcA, HcB.
--     destruct (beval s B) eqn:Hbv.
--     + destruct (ts_secret_run_terminating L C1 s HcA)
--         as [s' Hrun].
--       exists s'. split; [apply E_IfTrue; assumption |].
--       assert (Hconf : pub_equiv L s s').
--       { eapply secret_run; [| eassumption].
--         apply ts_well_typed_ni_well_typed. exact HcA. }
--       eapply pub_equiv_trans;
--         [apply pub_equiv_sym; eassumption | assumption].
--     + destruct (ts_secret_run_terminating L C2 s HcB)
--         as [s' Hrun].
--       exists s'. split; [apply E_IfFalse; assumption |].
--       assert (Hconf : pub_equiv L s s').
--       { eapply secret_run; [| eassumption].
--         apply ts_well_typed_ni_well_typed. exact HcB. }
--       eapply pub_equiv_trans;
--         [apply pub_equiv_sym; eassumption | assumption].
--   - (* E_Skip / dropped while: impossible for [ts_well_typed] *)
-- E_Skip에 대응하려면 while문이 제거되어야 하는데, [ts_well_typed]이면 이 경우는 불가능하다.
--     destruct (can_flow (label_of_bexp L B) public) eqn:Hg;
--       [discriminate |].
--     apply ts_while_inv in Hwt. destruct Hwt as [Hlab _].
--     rewrite Hlab in Hg. discriminate.
--   - (* E_Asgn / kept assignment *)
--     destruct (can_flow (L X) public) eqn:HX; [| discriminate].
--     inversion Hc; subst; clear Hc.
--     apply ts_asgn_inv in Hwt. simpl in Hwt.
--     apply can_flow_public in HX. rewrite HX in Hwt.
--     apply can_flow_public in Hwt.
--     assert (Ha : L |-a- A \in public).
--     { rewrite <- Hwt. apply label_of_aexp_sound. }
--     exists (X !-> aeval s A; s). split.
--     + apply E_Asgn. reflexivity.
--     + rewrite (noninterferent_aexp Hs Ha).
--       apply pub_equiv_update_same. assumption.
--   - (* E_Seq *)
--     inversion Hc; subst; clear Hc.
--     inversion Hwt; subst.
--     edestruct IH1 as [s1 [R1 Q1]]; eauto.
--     edestruct IH2 as [s2 [R2 Q2]]; eauto.
--     exists s2. split; [eapply E_Seq; eauto | assumption].
--   - (* E_IfTrue / kept if *)
--     destruct (can_flow (label_of_bexp L B) public) eqn:Hg;
--       [| discriminate].
--     inversion Hc; subst; clear Hc.
--     apply ts_if_inv in Hwt. destruct Hwt as [HcA HcB].
--     apply can_flow_public in Hg. rewrite Hg in HcA, HcB.
--     simpl in HcA, HcB.
--     assert (Hb : L |-b- B \in public).
--     { rewrite <- Hg. apply label_of_bexp_sound. }
--     edestruct IH as [s' [R Q]]; eauto.
--     exists s'. split; [| assumption].
--     apply E_IfTrue; [| assumption].
--     rewrite (noninterferent_bexp Hs Hb). assumption.
--   - (* E_IfFalse / kept if *)
--     destruct (can_flow (label_of_bexp L B) public) eqn:Hg;
--       [| discriminate].
--     inversion Hc; subst; clear Hc.
--     apply ts_if_inv in Hwt. destruct Hwt as [HcA HcB].
--     apply can_flow_public in Hg. rewrite Hg in HcA, HcB.
--     simpl in HcA, HcB.
--     assert (Hb : L |-b- B \in public).
--     { rewrite <- Hg. apply label_of_bexp_sound. }
--     edestruct IH as [s' [R Q]]; eauto.
--     exists s'. split; [| assumption].
--     apply E_IfFalse; [| assumption].
--     rewrite (noninterferent_bexp Hs Hb). assumption.
--   - (* E_WhileFalse / kept while *)
--     destruct (can_flow (label_of_bexp L B) public) eqn:Hg;
--       [| discriminate].
--     inversion Hc; subst; clear Hc.
--     apply ts_while_inv in Hwt. destruct Hwt as [Hlab HcB].
--     assert (Hb : L |-b- B \in public).
--     { rewrite <- Hlab. apply label_of_bexp_sound. }
--     exists s. split; [| assumption].
--     apply E_WhileFalse.
--     rewrite (noninterferent_bexp Hs Hb). assumption.
--   - (* E_WhileTrue / kept while *)
--     destruct (can_flow (label_of_bexp L B) public) eqn:Hg;
--       [| discriminate].
--     inversion Hc; subst; clear Hc.
--     pose proof Hwt as Hwt0.
--     apply ts_while_inv in Hwt0. destruct Hwt0 as [Hlab HcB].
--     assert (Hb : L |-b- B \in public).
--     { rewrite <- Hlab. apply label_of_bexp_sound. }
--     edestruct IH1 as [s1 [R1 Q1]]; eauto.
--     edestruct (IH2 <{ while B do C1 end }>)
--       as [s2 [R2 Q2]]; eauto.
--     + simpl. rewrite Hg. reflexivity.
--     + exists s2. split; [| assumption].
--       eapply E_WhileTrue; [| eassumption | eassumption].
--       rewrite (noninterferent_bexp Hs Hb). assumption.
-- Qed.
-- 
-- (** Together, [pub_slice_fwd_correct] and its converse
--     [pub_slice_bwd_correct] give a TSNI-style guarantee relating a
--     [ts_well_typed] program and its public slice, in the style of our
--     TSNI definitions from [Noninterference]: each terminating run
--     of one is matched by a run of the other that ends in a publicly
--     equivalent state: *)
-- [pub_slice_fwd_correct]와 그 역인 [pub_slice_bwd_correct]를 합치면 [ts_well_typed] 프로그램과 그
-- 공개 부분 사이에 [Noninterference]의 TSNI 정의와 비슷한 관계가 성립한다. 어느 쪽을 택해도 그쪽의
-- 종료한 실행마다 다른 쪽에 대응하는 실행이 존재하며, 두 최종 상태는 공개 관점에서 동치다.
-- 
-- Corollary pub_slice_tsni : forall L c s t,
--   L ;; public |-ts- c ->
--   pub_equiv L s t ->
--   (forall s', s =[ c ]=> s' ->
--      exists t', t =[ pub_slice L c ]=> t' /\ pub_equiv L s' t') /\
--   (forall t', t =[ pub_slice L c ]=> t' ->
--      exists s', s =[ c ]=> s' /\ pub_equiv L s' t').
-- Proof.
--   intros L c s t Hwt Hpe. split.
--   - intros s' Hev.
--     apply (pub_slice_fwd_correct L c s s' t
--       (ts_well_typed_ni_well_typed _ _ _ Hwt) Hev Hpe).
--   - intros t' Hevp.
--     apply (pub_slice_bwd_correct L c s t t' Hwt Hevp Hpe).
-- Qed.
-- 
-- (** **** Exercise: 2 stars, standard, optional (pub_slice_equiterminating)
-- **** 연습문제: 별 2개, 표준, 선택 (pub_slice_equiterminating)
-- 
--     In particular, forgetting about the final states, a
--     [ts_well_typed] program and its public slice terminate on
--     exactly the same public inputs. Derive this by projecting the
--     [pub_slice_tsni] corollary above: *)
-- 특히 최종 상태 자체를 비교할 필요가 없다면 [ts_well_typed]인 프로그램과 그 공개 부분은 정확히
-- 같은 공개 입력에서 종료한다. 위의 따름정리 [pub_slice_tsni]에서 필요한 부분을 꺼내 이 결과를
-- 유도하라.
-- 
-- Corollary pub_slice_equiterminating : forall L c s t,
--   L ;; public |-ts- c ->
--   pub_equiv L s t ->
--   ((exists s', s =[ c ]=> s') <->
--    (exists t', t =[ pub_slice L c ]=> t')).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** To recap, the results of this section add up to the
--     following story:
-- 이 절의 결과를 정리하면 다음과 같다.
-- 
--     - For _all_ programs, even insecure ones, partitioned execution is
--       noninterferent ([noninterferent_com_partition]): this is what
--       makes partitioning an enforcement mechanism.
-- - 안전하지 않은 프로그램까지 포함한 _모든_ 프로그램에 대해 분할 실행은 비간섭성을 만족한다([noninterferent_com_partition]).
-- 분할이 보안을 강제하는 기법인 이유다.
-- 
--     - For [ni_well_typed] programs the slice is a correct _component_:
--       running it next to the original program, as in [partition_com],
--       changes no behaviors ([transparent_partition_com]), and
--       partitioned execution thus also inherits any security guarantee
--       of the original program, such as TSNI for [ts_well_typed]
--       programs ([tsni_com_partition]).
-- - [ni_well_typed] 프로그램의 공개 부분은 올바른 _구성 요소_다. [partition_com]처럼 원래
-- 프로그램과 함께 실행해도 동작은 달라지지 않는다([transparent_partition_com]). 따라서 원래
-- 프로그램이 [ts_well_typed]일 때의 TSNI처럼 원래 실행에 주어진 보안 보장도 분할 실행이 그대로
-- 물려받는다([tsni_com_partition]).
-- 
--     - For [ts_well_typed] programs the slice is moreover a correct
--       _replacement_ for the original program on the public side: it
--       computes the same public outputs with the same termination
--       behavior ([pub_slice_tsni]), so it can also be run entirely on
--       its own to obtain the public outputs. *)
-- - [ts_well_typed]인 프로그램에서 공개 부분은 공개 출력의 관점에서 원래 프로그램을 올바르게
-- _대체_할 수도 있다. 종료 여부가 같고 같은 공개 출력을 계산하므로([pub_slice_tsni]) 공개 출력만
-- 필요하다면 공개 부분을 단독으로 실행해도 된다.
-- 
-- (* ################################################################# *)
-- (** * Control Flow security *)
-- * 제어 흐름 보안
-- 
-- (** Especially for cryptographic code one is also worried about
--     side-channel attacks, in which secrets are for instance leaked via
--     the execution time of the program. Running different sequences of
--     instructions will likely result in different execution times.
--     Moreover, most processors have instruction caches, which make
--     executing cached instructions faster than non-cached ones.
--     To prevent such timing attacks, cryptographic code is normally
--     written without any branching on secrets.
-- 특히 암호 코드에서는 프로그램의 실행 시간 등을 통해 비밀이 유출되는 부채널 공격도 고려해야 한다.
-- 다른 명령어 경로를 실행하면 걸리는 시간이 달라지기 쉽다. 게다가 대부분의 프로세서에는 명령어
-- 캐시가 있어 캐시에 있는 명령어는 없는 명령어보다 빠르게 실행된다. 이런 타이밍 공격을 막기 위해
-- 암호 코드는 보통 비밀값에 따른 분기 없이 작성한다.
-- 
--     To formalize this at a high-level we introduce a security notion
--     called _Control Flow (CF) security_ (sometimes called PC security
--     [Molnar et al 2005] (in Bib.v)), which considers the program's branching
--     visible to the attacker. More precisely, we instrument the
--     operational semantics of [Imp] to also record the control-flow
--     decisions of the program. *)
-- 이를 추상적으로 형식화하기 위해 프로그램이 택한 분기를 공격자가 관찰할 수 있다고 가정하는 _제어
-- 흐름(CF) 보안_을 도입한다. PC 보안이라고도 한다([Molnar et al 2005], Bib.v 참고). 구체적으로는
-- [Imp]의 실행 의미론을 확장해 프로그램이 제어 흐름에서 내린 결정도 기록한다.
-- 
-- Definition branches := list bool.
-- 
-- (* ================================================================= *)
-- (** ** Instrumented semantics with branches
-- ** 분기를 기록하는 실행 의미론
-- 
--                      ---------------------                       (CFE_Skip)
--                      st =[ skip ]=> st, []
-- 
--                        aeval st a = n
--                -----------------------------------               (CFE_Asgn)
--                st =[ x := a ]=> (x !-> n ; st), []
-- 
--       st  =[ c1 ]=> st', bs1   st' =[ c2 ]=> st'', bs2
--       ------------------------------------------------            (CFE_Seq)
--                st =[ c1;c2 ]=> st'', (bs1++bs2)
-- 
--             beval st b = true     st =[ c1 ]=> st', bs1
--         -------------------------------------------------      (CFE_IfTrue)
--         st =[ if b then c1 else c2 end ]=> st', true::bs1
-- 
--             beval st b = false    st =[ c2 ]=> st', bs2
--        --------------------------------------------------     (CFE_IfFalse)
--        st =[ if b then c1 else c2 end ]=> st', false::bs2
-- 
--  st =[ if b then (c; while b do c end) else skip end ]=> st', bs
--  -------------------------------------------------------------  (CFE_While)
--            st =[ while b do c end ]=> st', bs
-- *)
-- 
-- Reserved Notation
--          "st '=[' c ']=>' st' , bs"
--          (at level 40, c custom com at level 99,
--           st constr, st' constr at next level).
-- 
-- Inductive cf_ceval : com -> state -> state -> branches -> Prop :=
--   | CFE_Skip : forall st,
--       st =[ skip ]=> st, []
--   | CFE_Asgn  : forall st a n x,
--       aeval st a = n ->
--       st =[ x := a ]=> (x !-> n ; st), []
--   | CFE_Seq : forall c1 c2 st st' st'' bs1 bs2,
--       st  =[ c1 ]=> st', bs1  ->
--       st' =[ c2 ]=> st'', bs2 ->
--       st  =[ c1 ; c2 ]=> st'', (bs1++bs2)
--   | CFE_IfTrue : forall st st' b c1 c2 bs1,
--       beval st b = true ->
--       st =[ c1 ]=> st', bs1 ->
--       st =[ if b then c1 else c2 end]=> st', (true::bs1)
--   | CFE_IfFalse : forall st st' b c1 c2 bs1,
--       beval st b = false ->
--       st =[ c2 ]=> st', bs1 ->
--       st =[ if b then c1 else c2 end]=> st', (false::bs1)
--   | CFE_While : forall b st st' os c,
--       (* Nice trick: evaluate while to if+while *)
-- while을 if와 while의 조합으로 펼쳐 평가하는 방법을 쓴다.
--       st =[ if b then c; while b do c end else skip end ]=> st', os ->
--       st =[ while b do c end ]=> st', os
-- 
--   where "st =[ c ]=> st' , bs" := (cf_ceval c st st' bs).
-- 
-- Lemma cf_ceval_ceval : forall c st st' bs,
--   st =[ c ]=> st', bs ->
--   st =[ c ]=> st'.
-- Proof.
--   intros c st st' bs H. induction H; try (econstructor; eassumption).
--   - (* need to justify the while trick *)
-- while을 펼치는 방법이 타당함을 보여야 한다.
--     inversion IHcf_ceval.
--     + inversion H6. subst. eapply E_WhileTrue; eauto.
--     + subst. invert H6. eapply E_WhileFalse; eauto.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Control Flow security definition *)
-- ** 제어 흐름 보안의 정의
-- 
-- (** Using the instrumented semantics we define Control Flow (CF)
--     security: *)
-- 관찰값을 기록하는 의미론을 사용해 제어 흐름(CF) 보안을 정의한다.
-- 
-- Definition cf_secure L c := forall s1 s2 s1' s2' bs1 bs2,
--   pub_equiv L s1 s2 ->
--   s1 =[ c ]=> s1', bs1 ->
--   s2 =[ c ]=> s2', bs2 ->
--   bs1 = bs2.
-- 
-- (** CF security is mostly orthogonal to noninterference and
--     instead of relating the final states it requires the branches of
--     the program to be independent of secrets. *)
-- CF 보안과 비간섭성은 대체로 서로 독립적인 성질이다. 비간섭성이 최종 상태 사이의 관계를 다룬다면
-- CF 보안은 프로그램이 택하는 분기가 비밀과 독립이어야 한다고 요구한다.
-- 
-- (* ================================================================= *)
-- (** ** Control Flow security proof *)
-- ** 제어 흐름 보안의 증명
-- 
-- (** Our restrictive [cf_well_typed] relation enforces both
--     noninterference (as we already proved at the beginning of the
--     chapter) and CF security, as shown below: *)
-- 장의 시작에서 증명했듯 제한적 타이핑 관계 [cf_well_typed]는 비간섭성을 보장한다. 아래에서 보듯
-- CF 보안 역시 보장한다.
-- 
-- Theorem cf_well_typed_cf_secure : forall L c,
--   L |-cf- c ->
--   cf_secure L c.
-- Proof.
--   intros L c Hwt s1 s2 s1' s2' bs1 bs2 Heq Heval1 Heval2.
--   generalize dependent s2'. generalize dependent s2.
--   generalize dependent bs2.
--   induction Heval1; intros bs2' s2 Heq s2' Heval2;
--     inversion Heval2; inversion Hwt; subst.
--   - reflexivity.
--   - reflexivity.
--   - destruct (IHHeval1_1 H8 bs0 s2 Heq st'0 H1).
--     (* the proof does rely on noninterference for the sequencing case *)
-- 순차 합성의 경우에는 실제로 비간섭성을 이용한다.
--     assert (Heq': pub_equiv L st' st'0).
--     { eapply cf_ceval_ceval in Heval1_1.
--       eapply cf_ceval_ceval in H1.
--       eapply cf_well_typed_noninterferent with (c:=c1); eauto. }
--     erewrite IHHeval1_2; eauto.
--   - f_equal. eapply IHHeval1; try eassumption.
--   - rewrite (noninterferent_bexp Heq H11) in H.
--     rewrite H in H6. discriminate H6.
--   - rewrite (noninterferent_bexp Heq H11) in H.
--     rewrite H in H6. discriminate H6.
--   - f_equal. eapply IHHeval1; eassumption.
--   - eapply IHHeval1; try eassumption. repeat constructor; eassumption.
-- Qed.
-- 
-- (** Similarly to our previous equitermination proof, this proof relies
--     on typing implying noninterference, since otherwise the induction
--     doesn't go through for the sequencing case (and indirectly for the
--     while case too, since in our instrumented semantics while
--     evaluates to one loop unrolling sequenced with the rest of
--     the loop). *)
-- 이 증명은 앞에서 종료 여부의 일치를 증명할 때처럼 타이핑이 비간섭성을 보장한다는 사실에
-- 의존한다. 이 사실 없이는 순차 합성에서 귀납을 진행할 수 없다. while의 경우에도 간접적으로
-- 필요하다. 관찰값을 기록하는 의미론에서는 while을 한 번 펼친 뒤 나머지 반복과 순차 합성하여
-- 평가하기 때문이다.
-- 
-- (** Finally, it is worth noting that control flow security forms the
--     foundation on which we will define cryptographic constant time in
--     the [SpecCT] chapter. *)
-- 제어 흐름 보안은 다음 [SpecCT] 장에서 암호 연산의 상수 시간 성질을 정의할 때 기초가 된다.
-- 
-- (** This diagram summarizes the type systems from this chapter, the
--     strength relations between them, and the semantic security notions
--     they enforce. Even stronger (so at the top) is cryptographic
--     constant time, which we will see next in the [SpecCT] chapter.
-- 이 그림은 이 장의 타입 시스템들 사이에서 어떤 것이 더 강한 조건을 요구하는지, 각 시스템이 어떤
-- 의미론적 보안 성질을 강제하는지를 보여 준다. 맨 위에는 그보다 더 강한 암호 연산의 상수 시간
-- 성질이 있다. 다음 [SpecCT] 장에서 살펴본다.
-- 
--        typing               |          semantic security
--                             |        state         observations
--    -------------------------+--------------------------------------
--                             |
--     cct_well_typed  --------|-------------------->  cct_secure
--         :                   |                           :
--         v                   |                           v
--     cf_well_typed  ---------|-------------------->  cf_secure
--         |                   |
--         v                   |
--     ts_well_typed  ---------|------>   tsni
--         |                   |           |
--         v                   |           v
--     ni_well_typed  ---------|------>  noninterferent
-- *)
-- 
-- (** **** Exercise: 4 stars, standard (cf_well_typed_ts_cf_secure) *)
-- **** 연습문제: 별 4개, 표준 (cf_well_typed_ts_cf_secure)
-- 
-- (** We can also define a stronger, termination-sensitive version of
--     control flow security: *)
-- 제어 흐름 보안도 종료 여부까지 고려해 더 강하게 정의할 수 있다.
-- 
-- Definition ts_cf_secure L c := forall s1 s2 s1' bs1,
--   pub_equiv L s1 s2 ->
--   s1 =[ c ]=> s1', bs1 ->
--   exists s2', s2 =[ c ]=> s2', bs1.
-- 
-- (** In this exercise, you have to prove that [cf_well_typed] also
--     implies [ts_cf_secure]. The while case should actually be quite
--     easy, if you exploit how we reduced evaluation of while to
--     sequencing and [if-then-else] in rule [CFE_While] above. *)
-- [cf_well_typed]가 [ts_cf_secure]도 보장한다는 것을 증명하라. 앞의 [CFE_While] 규칙에서 while의
-- 평가를 순차 합성과 [if-then-else]로 바꾸었다는 점을 활용하면 while의 경우도 쉽게 다룰 수 있다.
-- 
-- Theorem cf_well_typed_ts_cf_secure : forall L c,
--   L |-cf- c ->
--   ts_cf_secure L c.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Exercise: Adding public outputs *)
-- * 연습문제: 공개 출력 추가하기
-- 
-- Module OUTPUT.
-- 
-- (** **** Exercise: 5 stars, standard (public_outputs) *)
-- **** 연습문제: 별 5개, 표준 (public_outputs)
-- 
-- (** Imp, the simple imperative language we have considered so far, doesn't
--     have an output operation. In practice, however, programs often
--     need to produce publicly-observable outputs. In this exercise, we
--     extend our language with an output command and introduce an
--     additional security property to be enforced for such programs. *)
-- 지금까지 다룬 간단한 명령형 언어 Imp에는 출력 연산이 없다. 하지만 실제 프로그램에서는 외부에서
-- 관찰할 수 있는 출력을 내보내야 할 때가 많다. 이 문제에서는 언어에 출력 명령을 추가하고 그런
-- 프로그램이 만족해야 할 보안 성질을 하나 더 정의한다.
-- 
-- Definition outputs := list nat.
-- 
-- Inductive com : Type :=
--   | Skip
--   | Asgn (x : string) (a : aexp)
--   | Seq (c1 c2 : com)
--   | If (b : bexp) (c1 c2 : com)
--   | While (b : bexp) (c : com)
--   | Output (a: aexp). (* <-- NEW *)
-- 
-- Open Scope com_scope.
-- 
-- Notation "'skip'"  :=
--   Skip (in custom com at level 0) : com_scope.
-- Notation "x := y"  :=
--   (Asgn x y)
--     (in custom com at level 0, x constr at level 0,
--       y custom com at level 85, no associativity) : com_scope.
-- Notation "x ; y" :=
--   (Seq x y)
--     (in custom com at level 90, right associativity) : com_scope.
-- Notation "'if' x 'then' y 'else' z 'end'" :=
--   (If x y z)
--     (in custom com at level 89, x custom com at level 99,
--      y at level 99, z at level 99) : com_scope.
-- Notation "'while' x 'do' y 'end'" :=
--   (While x y)
--     (in custom com at level 89, x custom com at level 99,
--      y at level 99) : com_scope.
-- 
-- Notation "'output' x" :=
--   (Output x)
--     (in custom com at level 89, x at level 99) : com_scope.
-- 
-- Check <{ skip }>.
-- Check <{ output 42 }>.
-- 
-- Reserved Notation
--          "st '=[' c ']=>' st' , os"
--          (at level 40, c custom com at level 99,
--           st constr, st' constr at next level).
-- 
-- (** We modify the command evaluation to explicitly track outputs.
--     Instead of the previous evaluation relation [st =[ c ]=> st'], we
--     now use the [st =[ c ]=> st', os] relation below, where [os]
--     represents the sequence of outputs produced during evaluation. *)
-- 명령을 평가할 때 출력도 명시적으로 기록하도록 의미론을 수정한다. 이전의 [st =[ c ]=> st'] 대신
-- 아래의 관계 [st =[ c ]=> st', os]를 사용한다. 여기서 [os]는 평가하는 동안 생성한 출력의
-- 순서열이다.
-- 
-- Inductive oceval : com -> state -> state -> outputs -> Prop :=
--   | OE_Skip : forall st,
--       st =[ skip ]=> st, []
--   | OE_Asgn  : forall st a n x,
--       aeval st a = n ->
--       st =[ x := a ]=> (x !-> n ; st), []
--   | OE_Seq : forall c1 c2 st st' st'' os1 os2,
--       st  =[ c1 ]=> st', os1  ->
--       st' =[ c2 ]=> st'', os2 ->
--       st  =[ c1 ; c2 ]=> st'', (os1++os2)
--   | OE_If : forall st st' b c1 c2 os,
--       (* Trick: one rule for both if branches *)
-- 두 if 분기를 하나의 규칙으로 처리한다.
--       let c := if (beval st b) then c1 else c2 in
--       st =[ c ]=> st', os ->
--       st =[ if b then c1 else c2 end]=> st', os
--   | OE_While : forall b st st' os c,
--       (* Trick: evaluate while to if+while *)
-- while을 if와 while의 조합으로 펼쳐 평가한다.
--       st =[ if b then c; while b do c end else skip end ]=> st', os ->
--       st =[ while b do c end ]=> st', os
--   | OE_Output : forall st a n, (* <-- NEW *)
--       aeval st a = n ->
--       st =[ output a ]=> st, [n]
--   where "st =[ c ]=> st' , os" := (oceval c st st' os).
-- 
-- (** The original noninterference definition, which only compares final
--     states, does not guarantee security of the publicly-observable outputs.
-- 기존 비간섭성 정의는 최종 상태만 비교하므로 외부에서 관찰할 수 있는 출력의 보안성까지 보장하지는
-- 않는다.
-- 
--     Although [output_insecure_com1] and [output_insecure_com2]
--     below obviously leak secrets through their outputs, they still
--     satisfy noninterference. *)
-- 아래의 [output_insecure_com1]과 [output_insecure_com2]는 출력으로 비밀을 유출하지만 기존 정의의
-- 비간섭성은 여전히 만족한다.
-- 
-- Definition noninterferent L c := forall s1 s2 s1' os1 s2' os2,
--   pub_equiv L s1 s2 ->
--   s1 =[ c ]=> s1', os1 ->
--   s2 =[ c ]=> s2', os2 ->
--   pub_equiv L s1' s2'.
-- 
-- Definition output_insecure_com1 : com :=
--   <{ output Y }>.
-- 
-- Lemma noninterferent_output_insecure_com1 :
--   noninterferent LXP output_insecure_com1.
-- Proof.
--   unfold noninterferent. intros.
--   invert H0. invert H1. auto.
-- Qed.
-- 
-- Definition output_insecure_com2 : com :=
--   <{ if Y=0 then (output 1) else skip end }>.
-- 
-- Lemma noninterferent_output_insecure_com2 :
--   noninterferent LXP output_insecure_com2.
-- Proof.
--   unfold noninterferent. intros.
--   invert H0. invert H1. simpl in *.
--   destruct (s1 Y), (s2 Y);
--   simpl in *; subst c c0; invert H8; invert H7; auto.
-- Qed.
-- 
-- (** We define an output security property inspired by control flow
--     security. Instead of relating final states like noninterference,
--     we require that a program's outputs be independent of secrets. *)
-- 제어 흐름 보안에서 아이디어를 얻어 출력 보안 성질을 정의한다. 비간섭성처럼 최종 상태를 비교하는
-- 대신 프로그램의 출력이 비밀과 독립이어야 한다고 요구한다.
-- 
-- Definition output_secure L c := forall s1 s2 s1' os1 s2' os2,
--   pub_equiv L s1 s2 ->
--   s1 =[ c ]=> s1', os1 ->
--   s2 =[ c ]=> s2', os2 ->
--   os1 = os2.
-- 
-- (** This property disallows programs whose outputs depend on secrets: *)
-- 이 성질은 출력이 비밀값에 의존하는 프로그램을 허용하지 않는다.
-- 
-- Lemma output_insecure_output_insecure_com1 :
--   ~ output_secure LXP output_insecure_com1.
-- Proof.
--   unfold output_secure, output_insecure_com1.
--   intro Hc.
-- 
--   set (s1 := Y !-> 0).
--   set (s2 := Y !-> 1).
-- 
--   specialize (Hc s1 s2).
-- 
--   assert (PEQUIV: pub_equiv LXP s1 s2).
--   { clear Hc. intros x H. apply LXP_public in H. subst. reflexivity. }
-- 
--   specialize (Hc s1 [0] s2 [1] PEQUIV). subst s1 s2.
-- 
--   assert (Hcontra: [0] = [1]).
--   { eapply Hc; econstructor; simpl; auto. }
-- 
--   discriminate Hcontra.
-- Qed.
-- 
-- Lemma output_insecure_output_insecure_com2 :
--   ~ output_secure LXP output_insecure_com2.
-- Proof.
--   unfold output_secure, output_insecure_com2.
--   intro Hc.
-- 
--   set (s1 := Y !-> 0).
--   set (s2 := Y !-> 1).
-- 
--   specialize (Hc s1 s2).
-- 
--   assert (PEQUIV: pub_equiv LXP s1 s2).
--   { clear Hc. intros x H. apply LXP_public in H. subst. reflexivity. }
-- 
--   specialize (Hc s1 [1] s2 [] PEQUIV). subst s1 s2.
-- 
--   assert (Hcontra: [1] = []).
--   { eapply Hc.
--     - repeat econstructor; simpl; auto.
--     - eapply OE_If; simpl; auto. econstructor. }
-- 
--   discriminate Hcontra.
-- Qed.
-- 
-- (** In the following tasks, you will define a type system enforcing
--     both noninterference and output security. Then, you will write a
--     type-checker and prove that it is sound and complete with respect
--     to the type system. Finally, you will prove that your type system
--     implies both noninterference and output security.
-- 다음 문제들에서는 비간섭성과 출력 보안을 모두 강제하는 타입 시스템을 정의한다. 이어 타입
-- 검사기를 작성해 그 시스템에 대한 건전성과 완전성을 증명한다. 마지막으로 작성한 타입 시스템이
-- 실제로 비간섭성과 출력 보안을 모두 보장한다는 것을 증명한다.
-- 
--     All lemmas and theorems marked as [Admitted] provide partial
--     credit, even if you cannot prove everything. *)
-- 전체 증명을 마치지 못해도 [Admitted]로 표시된 보조정리나 정리를 하나씩 증명할 때마다 부분 점수를
-- 받는다.
-- 
-- Reserved Notation "L ';;' pc '|-ni-' c" (at level 40).
-- 
-- Inductive oni_well_typed (L:label_map) : label -> com -> Prop :=
--   | ONIWT_Com : forall pc,
--       L ;; pc |-ni- <{ skip }>
--   | ONIWT_Asgn : forall pc X a la,
--       L |-a- a \in la ->
--       can_flow (join pc la) (L X) = true ->
--       L ;; pc |-ni- <{ X := a }>
--   | ONIWT_Seq : forall pc c1 c2,
--       L ;; pc |-ni- c1 ->
--       L ;; pc |-ni- c2 ->
--       L ;; pc |-ni- <{ c1 ; c2 }>
--   | ONIWT_If : forall pc b l c1 c2,
--       L |-b- b \in l ->
--       L ;; (join pc l) |-ni- c1 ->
--       L ;; (join pc l) |-ni- c2 ->
--       L ;; pc |-ni- <{ if b then c1 else c2 end }>
--   | ONIWT_While : forall pc b l c1,
--       L |-b- b \in l ->
--       L ;; (join pc l) |-ni- c1 ->
--       L ;; pc |-ni- <{ while b do c1 end }>
--   (* FILL IN HERE *)
--       (* <--- Add your new typing rule for output here *)
-- 여기에 출력을 위한 새 타이핑 규칙을 추가하라.
-- 
-- where "L ';;' pc '|-ni-' c" := (oni_well_typed L pc c).
-- 
-- Fixpoint oni_type_checker (L:label_map) (pc:label) (c:com) : bool :=
--   match c with
--   | <{ skip }> => true
--   | <{ X := a }> => can_flow (join pc (label_of_aexp L a)) (L X)
--   | <{ c1 ; c2 }> => oni_type_checker L pc c1 && oni_type_checker L pc c2
--   | <{ if b then c1 else c2 end }> =>
--       oni_type_checker L (join pc (label_of_bexp L b)) c1 &&
--       oni_type_checker L (join pc (label_of_bexp L b)) c2
--   | <{ while b do c1 end }> =>
--       oni_type_checker L (join pc (label_of_bexp L b)) c1
--   (* FILL IN HERE *)
--    | _ => false (* <--- Add your new type-checking code for output here *)
-- 여기에 출력을 검사하는 새 타입 검사 코드를 추가하라.
--     end.
-- 
-- Lemma oni_type_checker_sound : forall L pc c,
--   oni_type_checker L pc c = true ->
--   L ;; pc |-ni- c.
-- Proof.
--   intros L pc c. generalize dependent pc.
--   induction c; intros pc H; simpl in *; try econstructor;
--     try repeat rewrite andb_true_iff in *;
--     try destruct H; try tauto;
--     eauto using label_of_aexp_sound, label_of_bexp_sound.
--   (* FILL IN HERE *) Admitted.
-- 
-- Lemma oni_type_checker_complete : forall L pc c,
--   oni_type_checker L pc c = false ->
--   ~(L ;; pc |-ni- c).
-- Proof.
--   intros L pc c H Hc. induction Hc; simpl in *;
--     try rewrite andb_false_iff in *; try tauto; try congruence.
--   - apply label_of_aexp_unique in H0.
--     rewrite H0 in *. congruence.
--   - destruct H; apply label_of_bexp_unique in H0; subst; eauto.
--   - apply label_of_bexp_unique in H0. subst. auto.
--   (* FILL IN HERE *) Admitted.
-- 
-- Example not_ni_wt_output1 :
--   ~(LXP ;; public |-ni- output_insecure_com1).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- Example not_ni_wt_output2 :
--   ~(LXP ;; public |-ni- output_insecure_com2).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** The noninterference proof follows the same structure as for
--     [ni_well_typed]: *)
-- 비간섭성 증명의 구조는 [ni_well_typed]에서와 같다.
-- 
-- Lemma secret_run : forall L c s s' os,
--   L;; secret |-ni- c ->
--   s =[ c ]=> s', os ->
--   pub_equiv L s s'.
-- Proof.
--   intros L c s s' os Hwt Heval. induction Heval; inversion Hwt;
--     subst; eauto using pub_equiv_trans, pub_equiv_refl.
--   - (* assignment case: crucial for preventing implicit flows *)
-- 대입의 경우는 암시적 흐름을 막는 데 핵심이다.
--     apply pub_equiv_update_secret_r.
--     + apply pub_equiv_refl.
--     + (* the type system prevents public variables from being assigned *)
-- 타입 시스템이 공개 변수에 대입하는 것을 막는다.
--       rewrite join_secret_l in H4. apply can_flow_secret_l. apply H4.
--   - simpl in *. destruct (beval st b); eapply IHHeval; eauto.
--   - rewrite join_secret_l in H3.
--     eapply IHHeval. econstructor; eauto; simpl; econstructor; eauto.
-- Qed.
-- 
-- Corollary different_code : forall L c1 c2 s1 s2 s1' s2' os1 os2,
--   L;; secret |-ni- c1 ->
--   L;; secret |-ni- c2 ->
--   pub_equiv L s1 s2 ->
--   s1 =[ c1 ]=> s1', os1 ->
--   s2 =[ c2 ]=> s2', os2 ->
--   pub_equiv L s1' s2'.
-- Proof.
--   intros L c1 c2 s1 s2 s1' s2' os1 os2 Hwt1 Hwt2 Hequiv Heval1 Heval2.
--   eapply secret_run in Hwt1; [| eassumption].
--   eapply secret_run in Hwt2; [| eassumption].
--   apply pub_equiv_sym in Hwt1.
--   eapply pub_equiv_trans; try eassumption.
--   eapply pub_equiv_trans; eassumption.
-- Qed.
-- 
-- Theorem oni_well_typed_noninterferent : forall L pc c,
--   L;; pc |-ni- c ->
--   noninterferent L c.
-- Proof.
--   intros L pc c Hwt s1 s2 s1' os1 s2' os2 Heq Heval1 Heval2.
--   generalize dependent s2'. generalize dependent os2.
--   generalize dependent s2.
--   generalize dependent pc.
--   induction Heval1; intros pc Hwt s2 Heq os2' s2' Heval2;
--     invert Heval2; auto.
--   - (* Asgn *) invert Hwt.
--     apply can_flow_true_iff in H3. destruct H3 as [Hla | Hx].
--     + (* la = public: both sides assign the same value to x *)
-- la = public이면 두 실행 모두 x에 같은 값을 대입한다.
--       apply join_public in Hla. destruct Hla as [_ Hla]. subst.
--       rewrite (noninterferent_aexp Heq H2).
--       apply pub_equiv_update_same. assumption.
--     + (* L x = secret: the assigned values don't matter *)
-- L x = secret이면 어떤 값을 대입하는지는 중요하지 않다.
--       apply pub_equiv_update_secret; assumption.
--   - (* Seq *) invert Hwt. eapply IHHeval1_2; try eassumption.
--     eapply IHHeval1_1; eassumption.
--   (* We defined rules OE_If and OE_While so that the remaining cases
--      shouldn't be too hard (our proof has 15 lines for these cases) *)
-- 남은 경우를 쉽게 처리할 수 있도록 OE_If와 OE_While 규칙을 정의했다. 저자들의 증명에서는 이
-- 경우들에 15줄이 걸린다.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** To prove [output_secure] you can use a similar corollary to
--     [different_code], but about the outputs: *)
-- [output_secure]를 증명할 때는 [different_code]와 비슷하되 출력에 관한 따름정리를 사용할 수 있다.
-- 
-- Lemma secret_run_no_output : forall L c s s' os,
--   L;; secret |-ni- c ->
--   s =[ c ]=> s', os ->
--   os = [].
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- Corollary different_code_no_output : forall L c1 c2 s1 s2 s1' s2' os1 os2,
--   L;; secret |-ni- c1 ->
--   L;; secret |-ni- c2 ->
--   pub_equiv L s1 s2 ->
--   s1 =[ c1 ]=> s1', os1 ->
--   s2 =[ c2 ]=> s2', os2 ->
--   os1 = os2.
-- Proof.
--   intros L c1 c2 s1 s2 s1' s2' os1 os2 Hwt1 Hwt2 Hequiv Heval1 Heval2.
--   eapply secret_run_no_output in Hwt1; [| eassumption].
--   eapply secret_run_no_output in Hwt2; [| eassumption].
--   subst. auto.
-- Qed.
-- 
-- Theorem oni_well_typed_output_secure : forall L pc c,
--   L;; pc |-ni- c ->
--   output_secure L c.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- End OUTPUT.
-- 
-- (* 2026-08-24 10:13 *)


namespace SoftwareFoundation.SECF

def join : Label → Label → Label
  | .low, .low => .low
  | _, _ => .high

theorem join_public_iff (a b : Label) : join a b = .low ↔ a = .low ∧ b = .low := by
  cases a <;> cases b <;> decide

theorem join_commutative (a b : Label) : join a b = join b a := by
  cases a <;> cases b <;> rfl

theorem join_assoc (a b c : Label) : join (join a b) c = join a (join b c) := by
  cases a <;> cases b <;> cases c <;> rfl

theorem join_idem (a : Label) : join a a = a := by cases a <;> rfl

def can_flow : Label → Label → Bool
  | .high, .low => false
  | _, _ => true

theorem can_flow_refl (l : Label) : can_flow l l = true := by cases l <;> rfl

def label_of_aexp (L : LabelMap) : AExp → Label
  | .num _ => .low
  | .var x => L x
  | .plus a b | .minus a b | .mult a b => join (label_of_aexp L a) (label_of_aexp L b)

def label_of_bexp (L : LabelMap) : BExp → Label
  | .yes | .no => .low
  | .eq a b | .neq a b | .le a b | .gt a b => join (label_of_aexp L a) (label_of_aexp L b)
  | .neg b => label_of_bexp L b
  | .conj a b => join (label_of_bexp L a) (label_of_bexp L b)

def cf_type_checker (L : LabelMap) : Command → Bool
  | .skip => true
  | .assign x a => can_flow (label_of_aexp L a) (L x)
  | .seq a b => cf_type_checker L a && cf_type_checker L b
  | .branch b t f => (label_of_bexp L b == .low) && cf_type_checker L t && cf_type_checker L f
  | .loop b body => (label_of_bexp L b == .low) && cf_type_checker L body

def ni_type_checker (L : LabelMap) (pc : Label) : Command → Bool
  | .skip => true
  | .assign x a => can_flow (join pc (label_of_aexp L a)) (L x)
  | .seq a b => ni_type_checker L pc a && ni_type_checker L pc b
  | .branch b t f =>
      let pc' := join pc (label_of_bexp L b)
      ni_type_checker L pc' t && ni_type_checker L pc' f
  | .loop b body => ni_type_checker L (join pc (label_of_bexp L b)) body

def ts_type_checker (L : LabelMap) (pc : Label) : Command → Bool
  | .skip => true
  | .assign x a => can_flow (join pc (label_of_aexp L a)) (L x)
  | .seq a b => ts_type_checker L pc a && ts_type_checker L pc b
  | .branch b t f =>
      let pc' := join pc (label_of_bexp L b)
      ts_type_checker L pc' t && ts_type_checker L pc' f
  | .loop _ _ => sorry

end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

theorem join_public_l (a : Label) : join .low a = a := by cases a <;> rfl
theorem join_public_r (a : Label) : join a .low = a := by cases a <;> rfl
theorem join_secret_l (a : Label) : join .high a = .high := by cases a <;> rfl
theorem join_secret_r (a : Label) : join a .high = .high := by cases a <;> rfl

theorem can_flow_true_iff (a b : Label) : can_flow a b = true ↔ a = .low ∨ b = .high := by
  cases a <;> cases b <;> decide

theorem can_flow_secret_l {l : Label} (h : can_flow .high l = true) : l = .high := by
  cases l <;> simp_all [can_flow]

theorem can_flow_trans (a b c : Label) :
    can_flow a b = true → can_flow b c = true → can_flow a c = true := by
  cases a <;> cases b <;> cases c <;> decide

theorem noninterferent_aexp {L : LabelMap} {s t : State} (h : pub_equiv L s t)
    (a : AExp) : label_of_aexp L a = .low → aeval s a = aeval t a := by
  induction a with
  | num => intro _; rfl
  | var x => exact h x
  | plus a b ha hb | minus a b ha hb | mult a b ha hb =>
      intro hl
      obtain ⟨hla, hlb⟩ := (join_public_iff _ _).mp hl
      simp [aeval, ha hla, hb hlb]

theorem noninterferent_bexp {L : LabelMap} {s t : State} (h : pub_equiv L s t)
    (b : BExp) : label_of_bexp L b = .low → beval s b = beval t b := by
  induction b with
  | yes | no => intro _; rfl
  | eq a b | neq a b | le a b | gt a b =>
      intro hl
      obtain ⟨hla, hlb⟩ := (join_public_iff _ _).mp hl
      simp [beval, noninterferent_aexp h a hla, noninterferent_aexp h b hlb]
  | neg b hb =>
      intro hl
      simp [beval, hb hl]
  | conj a b ha hb =>
      intro hl
      obtain ⟨hla, hlb⟩ := (join_public_iff _ _).mp hl
      simp [beval, ha hla, hb hlb]

inductive CFWellTyped (L : LabelMap) : Command → Prop where
  | skip : CFWellTyped L .skip
  | assign : can_flow (label_of_aexp L a) (L x) = true → CFWellTyped L (.assign x a)
  | seq : CFWellTyped L a → CFWellTyped L b → CFWellTyped L (.seq a b)
  | branch : label_of_bexp L b = .low → CFWellTyped L t → CFWellTyped L f →
      CFWellTyped L (.branch b t f)
  | loop : label_of_bexp L b = .low → CFWellTyped L c → CFWellTyped L (.loop b c)

private theorem low_beq_iff (l : Label) : (l == Label.low) = true ↔ l = .low := by
  cases l <;> decide

theorem cf_type_checker_sound {L : LabelMap} (c : Command) :
    cf_type_checker L c = true → CFWellTyped L c := by
  induction c with
  | skip => exact fun _ => .skip
  | assign x a => exact CFWellTyped.assign
  | seq a b ha hb =>
      intro h
      obtain ⟨pa, pb⟩ := Bool.and_eq_true_iff.mp h
      exact .seq (ha pa) (hb pb)
  | branch b t f ht hf =>
      intro h
      obtain ⟨ht', hf'⟩ := Bool.and_eq_true_iff.mp h
      obtain ⟨hl, hp⟩ := Bool.and_eq_true_iff.mp ht'
      exact .branch ((low_beq_iff _).mp hl) (ht hp) (hf hf')
  | loop b c hc =>
      intro h
      obtain ⟨hl, hp⟩ := Bool.and_eq_true_iff.mp h
      exact .loop ((low_beq_iff _).mp hl) (hc hp)

theorem cf_type_checker_complete {L : LabelMap} {c : Command} (h : CFWellTyped L c) :
    cf_type_checker L c = true := by
  induction h <;> simp_all [cf_type_checker, low_beq_iff]

inductive NIWellTyped (L : LabelMap) : Label → Command → Prop where
  | skip : NIWellTyped L pc .skip
  | assign : can_flow (join pc (label_of_aexp L a)) (L x) = true →
      NIWellTyped L pc (.assign x a)
  | seq : NIWellTyped L pc a → NIWellTyped L pc b → NIWellTyped L pc (.seq a b)
  | branch : NIWellTyped L (join pc (label_of_bexp L b)) t →
      NIWellTyped L (join pc (label_of_bexp L b)) f → NIWellTyped L pc (.branch b t f)
  | loop : NIWellTyped L (join pc (label_of_bexp L b)) c → NIWellTyped L pc (.loop b c)

theorem ni_type_checker_sound {L : LabelMap} (pc : Label) (c : Command) :
    ni_type_checker L pc c = true → NIWellTyped L pc c := by
  induction c generalizing pc with
  | skip => exact fun _ => .skip
  | assign x a => exact NIWellTyped.assign
  | seq a b ha hb =>
      intro h
      obtain ⟨pa, pb⟩ := Bool.and_eq_true_iff.mp h
      exact .seq (ha _ pa) (hb _ pb)
  | branch b t f ht hf =>
      intro h
      obtain ⟨pt, pf⟩ := Bool.and_eq_true_iff.mp h
      exact .branch (ht _ pt) (hf _ pf)
  | loop b c hc => exact fun h => .loop (hc _ h)

theorem ni_type_checker_complete {L : LabelMap} {pc : Label} {c : Command}
    (h : NIWellTyped L pc c) : ni_type_checker L pc c = true := by
  induction h <;> simp_all [ni_type_checker]

end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

inductive TSWellTyped (L : LabelMap) : Label → Command → Prop where
  | skip : TSWellTyped L pc .skip
  | assign : can_flow (join pc (label_of_aexp L a)) (L x) = true →
      TSWellTyped L pc (.assign x a)
  | seq : TSWellTyped L pc a → TSWellTyped L pc b → TSWellTyped L pc (.seq a b)
  | branch : TSWellTyped L (join pc (label_of_bexp L b)) t →
      TSWellTyped L (join pc (label_of_bexp L b)) f → TSWellTyped L pc (.branch b t f)
  | loop : label_of_bexp L b = .low → TSWellTyped L .low c → TSWellTyped L .low (.loop b c)

theorem ts_type_checker_sound {L : LabelMap} {pc : Label} {c : Command} :
    ts_type_checker L pc c = true → TSWellTyped L pc c := by
  sorry

theorem ts_type_checker_complete {L : LabelMap} {pc : Label} {c : Command} :
    TSWellTyped L pc c → ts_type_checker L pc c = true := by
  sorry

theorem ts_well_typed_ni_well_typed {L : LabelMap} {pc : Label} {c : Command}
    (h : TSWellTyped L pc c) : NIWellTyped L pc c := by
  induction h with
  | skip => exact .skip
  | assign h => exact .assign h
  | seq _ _ ha hb => exact .seq ha hb
  | branch _ _ ht hf => exact .branch ht hf
  | loop h _ hc =>
      apply NIWellTyped.loop
      simpa [h, join] using hc

def pub_equiv_equiterminating (L : LabelMap) (c : Command) :=
  ∀ s s', CEval c s s' → ∀ t, pub_equiv L s t → ∃ t', CEval c t t'

def tsni_alt (L : LabelMap) (c : Command) :=
  noninterferent_com_R CEval L c ∧ pub_equiv_equiterminating L c

theorem pub_equiv_update_same {L : LabelMap} {s t : State} (h : pub_equiv L s t)
    (x : String) (v : Nat) : pub_equiv L (update_state s x v) (update_state t x v) := by
  intro y hy
  by_cases hx : y = x <;> simp [update_state, hx, h y hy]

theorem pub_equiv_update_secret {L : LabelMap} {s t : State} (h : pub_equiv L s t)
    {x : String} (hx : L x = .high) (v w : Nat) :
    pub_equiv L (update_state s x v) (update_state t x w) := by
  intro y hy
  have hne : y ≠ x := by
    intro heq
    subst y
    simp_all
  simp [update_state, hne, h y hy]

end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

theorem tsni_com_tsni_alt_same (L : LabelMap) (c : Command) :
    tsni_com L c ↔ tsni_alt L c := by
  constructor
  · intro h
    refine ⟨tsni_noninterferent h, ?_⟩
    intro s s' hs t heq
    obtain ⟨t', ht, _⟩ := h s t s' hs heq
    exact ⟨t', ht⟩
  · rintro ⟨hni, term⟩ s t s' hs heq
    obtain ⟨t', ht⟩ := term s s' hs t heq
    exact ⟨t', ht, hni s t s' t' heq hs ht⟩

end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

def pub_slice (L : LabelMap) : Command → Command
  | .skip => .skip
  | .assign x a => if can_flow (L x) .low then .assign x a else .skip
  | .seq c d => .seq (pub_slice L c) (pub_slice L d)
  | .branch b c d =>
      if can_flow (label_of_bexp L b) .low then .branch b (pub_slice L c) (pub_slice L d) else .skip
  | .loop b c => if can_flow (label_of_bexp L b) .low then .loop b (pub_slice L c) else .skip

theorem can_flow_public {l : Label} (h : can_flow l .low = true) : l = .low := by
  cases l <;> simp_all [can_flow]

def partition_com (L : LabelMap) (c : Command) (s s' : State) :=
  ∃ ps ss, CEval (pub_slice L c) (split_state s L .low) ps ∧ CEval c s ss ∧
    merge_states ps ss L = s'

theorem noninterferent_com_partition (L : LabelMap) (c : Command) :
    noninterferent_com_R (partition_com L) L c := by
  sorry

inductive CFCEval : Command → State → State → List Bool → Prop where
  | skip : CFCEval .skip s s []
  | assign : CFCEval (.assign x a) s (update_state s x (aeval s a)) []
  | seq : CFCEval a s t bs → CFCEval b t u bs' → CFCEval (.seq a b) s u (bs ++ bs')
  | ifTrue : beval s b = true → CFCEval a s t bs → CFCEval (.branch b a c) s t (true :: bs)
  | ifFalse : beval s b = false → CFCEval c s t bs → CFCEval (.branch b a c) s t (false :: bs)
  | loop : CFCEval (.branch b (.seq c (.loop b c)) .skip) s t bs → CFCEval (.loop b c) s t bs

def cf_secure (L : LabelMap) (c : Command) :=
  ∀ s t s' t' bs bs', pub_equiv L s t → CFCEval c s s' bs → CFCEval c t t' bs' → bs = bs'

def ts_cf_secure (L : LabelMap) (c : Command) :=
  ∀ s t s' bs, pub_equiv L s t → CFCEval c s s' bs → ∃ t', CFCEval c t t' bs

namespace WithOutput

inductive Com where
  | skip
  | assign (x : String) (a : AExp)
  | seq (a b : Com)
  | branch (b : BExp) (t f : Com)
  | loop (b : BExp) (c : Com)
  | output (a : AExp)

inductive OCEval : Com → State → State → List Nat → Prop where
  | skip : OCEval .skip s s []
  | assign : OCEval (.assign x a) s (update_state s x (aeval s a)) []
  | seq : OCEval a s t os → OCEval b t u os' → OCEval (.seq a b) s u (os ++ os')
  | ifTrue : beval s b = true → OCEval a s t os → OCEval (.branch b a c) s t os
  | ifFalse : beval s b = false → OCEval c s t os → OCEval (.branch b a c) s t os
  | whileFalse : beval s b = false → OCEval (.loop b c) s s []
  | whileTrue : beval s b = true → OCEval c s t os → OCEval (.loop b c) t u os' →
      OCEval (.loop b c) s u (os ++ os')
  | output : OCEval (.output a) s s [aeval s a]

def noninterferent (L : LabelMap) (c : Com) :=
  ∀ s t s' t' os os', pub_equiv L s t → OCEval c s s' os → OCEval c t t' os' → pub_equiv L s' t'

def output_secure (L : LabelMap) (c : Com) :=
  ∀ s t s' t' os os', pub_equiv L s t → OCEval c s s' os → OCEval c t t' os' → os = os'

def oni_type_checker (L : LabelMap) (pc : Label) : Com → Bool
  | .skip => true
  | .assign x a => can_flow (join pc (label_of_aexp L a)) (L x)
  | .seq a b => oni_type_checker L pc a && oni_type_checker L pc b
  | .branch b t f =>
      let pc' := join pc (label_of_bexp L b)
      oni_type_checker L pc' t && oni_type_checker L pc' f
  | .loop b c => oni_type_checker L (join pc (label_of_bexp L b)) c
  | .output _ => sorry

end WithOutput
end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

def secure_com1' : Command :=
  .seq (.assign "X" (.plus (.var "Y") (.num 1)))
    (.seq (.assign "Y" (.plus (.var "X") (.mult (.var "Y") (.num 2)))) (.assign "X" (.num 42)))

theorem secure_com1'_leaves_X_eq_42 {s t : State} (h : CEval secure_com1' s t) : t "X" = 42 := by
  sorry

theorem noninterferent_secure_com1' : noninterferent_com LXP secure_com1' := by
  sorry

theorem not_cf_wt_noninterferent_com :
    ¬ CFWellTyped LXP (.branch (.eq (.var "Y") (.num 0)) (.assign "Z" (.num 0)) .skip) := by
  sorry

theorem not_ts_non_termination_com : ¬ TSWellTyped LXP .low termination_leak := by
  sorry

theorem cf_well_typed_ts_well_typed {L : LabelMap} {c : Command} :
    CFWellTyped L c → TSWellTyped L .low c := by
  sorry

def pub_slice_secure_com : Command := by sorry
theorem pub_slice_secure_com_check : pub_slice LXP secure_com = pub_slice_secure_com := by
  sorry

theorem cf_well_typed_ts_cf_secure {L : LabelMap} {c : Command} :
    CFWellTyped L c → ts_cf_secure L c := by
  sorry

namespace WithOutput

inductive ONIWellTyped (L : LabelMap) : Label → Com → Prop where
  | skip : ONIWellTyped L pc .skip
  | assign : can_flow (join pc (label_of_aexp L a)) (L x) = true → ONIWellTyped L pc (.assign x a)
  | seq : ONIWellTyped L pc a → ONIWellTyped L pc b → ONIWellTyped L pc (.seq a b)
  | branch : ONIWellTyped L (join pc (label_of_bexp L b)) t →
      ONIWellTyped L (join pc (label_of_bexp L b)) f → ONIWellTyped L pc (.branch b t f)
  | loop : ONIWellTyped L (join pc (label_of_bexp L b)) c → ONIWellTyped L pc (.loop b c)
  -- Exercise: add the typing rule for output here, as in StaticIFC.v.
-- 연습문제: StaticIFC.v에서처럼 여기에 출력 타이핑 규칙을 추가하라.

theorem oni_type_checker_sound {L : LabelMap} {pc : Label} {c : Com} :
    oni_type_checker L pc c = true → ONIWellTyped L pc c := by
  sorry
theorem oni_type_checker_complete {L : LabelMap} {pc : Label} {c : Com} :
    oni_type_checker L pc c = false → ¬ ONIWellTyped L pc c := by
  sorry

def output_insecure_com1 : Com := .output (.var "Y")
def output_insecure_com2 : Com := .branch (.eq (.var "Y") (.num 0)) (.output (.num 1)) .skip

theorem not_ni_wt_output1 : ¬ ONIWellTyped LXP .low output_insecure_com1 := by
  sorry
theorem not_ni_wt_output2 : ¬ ONIWellTyped LXP .low output_insecure_com2 := by
  sorry

theorem oni_well_typed_noninterferent {L : LabelMap} {pc : Label} {c : Com} :
    ONIWellTyped L pc c → noninterferent L c := by
  sorry

theorem secret_run_no_output {L : LabelMap} {c : Com} {s t : State} {os : List Nat} :
    ONIWellTyped L .high c → OCEval c s t os → os = [] := by
  sorry

theorem oni_well_typed_output_secure {L : LabelMap} {pc : Label} {c : Com} :
    ONIWellTyped L pc c → output_secure L c := by
  sorry

end WithOutput
end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

theorem can_flow_join_1 (a b l : Label) :
    can_flow (join a b) l = true → can_flow a l = true := by
  cases a <;> cases b <;> cases l <;> decide

theorem can_flow_join_2 (a b l : Label) :
    can_flow (join a b) l = true → can_flow b l = true := by
  cases a <;> cases b <;> cases l <;> decide

theorem can_flow_join_l (a b l : Label) :
    can_flow a l = true → can_flow b l = true → can_flow (join a b) l = true := by
  cases a <;> cases b <;> cases l <;> decide

theorem can_flow_join_r1 (l a b : Label) :
    can_flow l a = true → can_flow l (join a b) = true := by
  cases a <;> cases b <;> cases l <;> decide

theorem can_flow_join_r2 (l a b : Label) :
    can_flow l b = true → can_flow l (join a b) = true := by
  cases a <;> cases b <;> cases l <;> decide

def secure_com3 : Command :=
  .seq (.branch (.eq (.var "Y") (.num 0)) (.assign "Z" (.num 0)) .skip)
       (.assign "X" (.num 42))

theorem secure_com3_ni_well_typed : NIWellTyped LXP .low secure_com3 :=
  ni_type_checker_sound _ _ rfl

theorem ni_termination_leak : NIWellTyped LXP .low termination_leak :=
  ni_type_checker_sound _ _ rfl

theorem secure_com_ni_well_typed : NIWellTyped LXP .low secure_com :=
  ni_type_checker_sound _ _ rfl

def pub_slice_secure_com3 : Command := .seq .skip (.assign "X" (.num 42))
theorem pub_slice_secure_com3_check : pub_slice LXP secure_com3 = pub_slice_secure_com3 := rfl

def pub_slice_termination_leak : Command := .skip
theorem pub_slice_termination_leak_check : pub_slice LXP termination_leak = pub_slice_termination_leak := rfl

end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

/-- 두 피연산자의 라벨을 합치면 식을 평가할 때 읽는 변수의 기밀성을 보존한다. -/
inductive AExpHasLabel (L : LabelMap) : AExp → Label → Prop where
  | num : AExpHasLabel L (.num n) .low
  | var : AExpHasLabel L (.var x) (L x)
  | plus : AExpHasLabel L a i → AExpHasLabel L b j → AExpHasLabel L (.plus a b) (join i j)
  | minus : AExpHasLabel L a i → AExpHasLabel L b j → AExpHasLabel L (.minus a b) (join i j)
  | mult : AExpHasLabel L a i → AExpHasLabel L b j → AExpHasLabel L (.mult a b) (join i j)

theorem label_of_aexp_sound (L : LabelMap) (a : AExp) : AExpHasLabel L a (label_of_aexp L a) := by
  induction a with
  | num => exact .num
  | var => exact .var
  | plus _ _ ha hb => exact .plus ha hb
  | minus _ _ ha hb => exact .minus ha hb
  | mult _ _ ha hb => exact .mult ha hb

theorem label_of_aexp_unique {L : LabelMap} {a : AExp} {l : Label} (h : AExpHasLabel L a l) :
    l = label_of_aexp L a := by
  induction h <;> simp_all [label_of_aexp]

inductive BExpHasLabel (L : LabelMap) : BExp → Label → Prop where
  | yes : BExpHasLabel L .yes .low
  | no : BExpHasLabel L .no .low
  | eq : AExpHasLabel L a i → AExpHasLabel L b j → BExpHasLabel L (.eq a b) (join i j)
  | neq : AExpHasLabel L a i → AExpHasLabel L b j → BExpHasLabel L (.neq a b) (join i j)
  | le : AExpHasLabel L a i → AExpHasLabel L b j → BExpHasLabel L (.le a b) (join i j)
  | gt : AExpHasLabel L a i → AExpHasLabel L b j → BExpHasLabel L (.gt a b) (join i j)
  | neg : BExpHasLabel L b i → BExpHasLabel L (.neg b) i
  | conj : BExpHasLabel L a i → BExpHasLabel L b j → BExpHasLabel L (.conj a b) (join i j)

theorem label_of_bexp_sound (L : LabelMap) (b : BExp) : BExpHasLabel L b (label_of_bexp L b) := by
  induction b with
  | yes => exact .yes
  | no => exact .no
  | eq a b => exact .eq (label_of_aexp_sound L a) (label_of_aexp_sound L b)
  | neq a b => exact .neq (label_of_aexp_sound L a) (label_of_aexp_sound L b)
  | le a b => exact .le (label_of_aexp_sound L a) (label_of_aexp_sound L b)
  | gt a b => exact .gt (label_of_aexp_sound L a) (label_of_aexp_sound L b)
  | neg _ h => exact .neg h
  | conj _ _ ha hb => exact .conj ha hb

theorem label_of_bexp_unique {L : LabelMap} {b : BExp} {l : Label} (h : BExpHasLabel L b l) :
    l = label_of_bexp L b := by
  induction h with
  | yes | no => rfl
  | eq ha hb | neq ha hb | le ha hb | gt ha hb =>
      simp [label_of_bexp, label_of_aexp_unique ha, label_of_aexp_unique hb]
  | neg _ hb => exact hb
  | conj _ _ ha hb => simp [label_of_bexp, ha, hb]

private theorem pub_equiv_assign {L : LabelMap} {s t : State} {x : String} {a : AExp}
    (h : pub_equiv L s t) (flow : can_flow (label_of_aexp L a) (L x) = true) :
    pub_equiv L (update_state s x (aeval s a)) (update_state t x (aeval t a)) := by
  cases hx : L x with
  | low =>
      rw [hx] at flow
      rw [noninterferent_aexp h a (can_flow_public flow)]
      exact pub_equiv_update_same h _ _
  | high => exact pub_equiv_update_secret h hx _ _

end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

theorem cf_wt_secure_com : CFWellTyped LXP secure_com := cf_type_checker_sound _ rfl

theorem not_cf_wt_insecure_com1 : ¬ CFWellTyped LXP insecure_com1 := by
  intro h
  have bad : false = true := cf_type_checker_complete h
  contradiction

theorem not_cf_wt_insecure_com2 : ¬ CFWellTyped LXP insecure_com2 := by
  intro h
  have bad : false = true := cf_type_checker_complete h
  contradiction

theorem not_ni_wt_insecure_com2 : ¬ NIWellTyped LXP .low insecure_com2 := by
  intro h
  have bad : false = true := ni_type_checker_complete h
  contradiction

theorem pub_equiv_update_secret_l {L : LabelMap} {s t : State} (h : pub_equiv L s t)
    {x : String} (hx : L x = .high) (v : Nat) : pub_equiv L (update_state s x v) t := by
  intro y hy
  have hne : y ≠ x := by
    intro heq
    subst y
    simp_all
  simpa [update_state, hne] using h y hy

theorem pub_equiv_update_secret_r {L : LabelMap} {s t : State} (h : pub_equiv L s t)
    {x : String} (hx : L x = .high) (v : Nat) : pub_equiv L s (update_state t x v) :=
  pub_equiv_sym (pub_equiv_update_secret_l (pub_equiv_sym h) hx v)

end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

/-- 비공개 조건의 영향을 받는 구간은 공개 변수를 바꿀 수 없다.
따라서 두 실행이 다른 분기를 선택해도 공개 상태는 계속 일치한다. -/
theorem secret_run {L : LabelMap} {c : Command} {s t : State}
    (wt : NIWellTyped L .high c) (run : CEval c s t) : pub_equiv L s t := by
  induction run with
  | skip => exact pub_equiv_refl _ _
  | assign =>
      cases wt with
      | assign flow =>
          apply pub_equiv_update_secret_r (pub_equiv_refl _ _)
          exact can_flow_secret_l (by simpa [join_secret_l] using flow)
  | seq _ _ ha hb =>
      cases wt with
      | seq ta tb => exact pub_equiv_trans (ha ta) (hb tb)
  | ifTrue _ _ h =>
      cases wt with
      | branch ta _ => exact h (by simpa [join_secret_l] using ta)
  | ifFalse _ _ h =>
      cases wt with
      | branch _ tb => exact h (by simpa [join_secret_l] using tb)
  | whileFalse => exact pub_equiv_refl _ _
  | whileTrue _ _ _ ha hb =>
      have tail := hb wt
      cases wt with
      | loop tc => exact pub_equiv_trans (ha (by simpa [join_secret_l] using tc)) tail

theorem different_code {L : LabelMap} {a b : Command} {s t u v : State}
    (ta : NIWellTyped L .high a) (tb : NIWellTyped L .high b) (heq : pub_equiv L s t)
    (ha : CEval a s u) (hb : CEval b t v) : pub_equiv L u v :=
  pub_equiv_trans (pub_equiv_sym (secret_run ta ha)) (pub_equiv_trans heq (secret_run tb hb))

namespace WithOutput

theorem noninterferent_output_insecure_com1 : noninterferent LXP output_insecure_com1 := by
  intro s t u v os ps heq hs ht
  cases hs
  cases ht
  exact heq

theorem noninterferent_output_insecure_com2 : noninterferent LXP output_insecure_com2 := by
  intro s t u v os ps heq hs ht
  cases hs <;> cases ht <;>
    repeat first | cases ‹OCEval (.output _) _ _ _› | cases ‹OCEval .skip _ _ _›
  all_goals exact heq

end WithOutput
end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

private theorem different_guards {L : LabelMap} {s t : State} {b : BExp} {u v : Bool}
    (pc : Label) (heq : pub_equiv L s t) (hs : beval s b = u) (ht : beval t b = v)
    (hne : u ≠ v) : join pc (label_of_bexp L b) = .high := by
  cases hl : label_of_bexp L b with
  | low => exact False.elim (hne (hs.symm.trans ((noninterferent_bexp heq b hl).trans ht)))
  | high => exact join_secret_r pc

private theorem ni_run_pair {L : LabelMap} {c : Command} {s u : State} (run : CEval c s u) :
    ∀ {pc}, NIWellTyped L pc c → ∀ {t v}, pub_equiv L s t → CEval c t v → pub_equiv L u v := by
  induction run with
  | skip =>
      intro pc wt t v heq ht
      cases ht
      exact heq
  | assign =>
      intro pc wt t v heq ht
      cases ht
      cases wt with
      | assign flow => exact pub_equiv_assign heq (can_flow_join_2 _ _ _ flow)
  | seq _ _ ha hb =>
      intro pc wt t v heq ht
      cases wt with
      | seq ta tb =>
          cases ht with
          | seq ra rb => exact hb tb (ha ta heq ra) rb
  | ifTrue hs ra ha =>
      intro pc wt t v heq rt
      cases wt with
      | branch ta tb =>
          cases rt with
          | ifTrue _ rb => exact ha ta heq rb
          | ifFalse ht rb =>
              have hl := different_guards pc heq hs ht (by decide)
              rw [hl] at ta tb
              exact different_code ta tb heq ra rb
  | ifFalse hs ra ha =>
      intro pc wt t v heq rt
      cases wt with
      | branch ta tb =>
          cases rt with
          | ifFalse _ rb => exact ha tb heq rb
          | ifTrue ht rb =>
              have hl := different_guards pc heq hs ht (by decide)
              rw [hl] at ta tb
              exact different_code tb ta heq ra rb
  | whileFalse hs =>
      intro pc wt t v heq rt
      cases wt with
      | loop tc =>
          cases rt with
          | whileFalse => exact heq
          | whileTrue ht body tail =>
              have hl := different_guards pc heq hs ht (by decide)
              rw [hl] at tc
              exact pub_equiv_trans heq (pub_equiv_trans (secret_run tc body)
                (secret_run (.loop (by simpa [join_secret_l] using tc)) tail))
  | whileTrue hs body tail ha hb =>
      intro pc wt t v heq rt
      cases wt with
      | loop tc =>
          cases rt with
          | whileTrue _ rb rl => exact hb (.loop tc) (ha tc heq rb) rl
          | whileFalse ht =>
              have hl := different_guards pc heq hs ht (by decide)
              rw [hl] at tc
              exact pub_equiv_trans (pub_equiv_sym (pub_equiv_trans (secret_run tc body)
                (secret_run (.loop (by simpa [join_secret_l] using tc)) tail))) heq

theorem ni_well_typed_noninterferent {L : LabelMap} {pc : Label} {c : Command}
    (h : NIWellTyped L pc c) : noninterferent_com L c :=
  fun _ _ _ _ heq hs ht => ni_run_pair hs h heq ht

theorem ts_well_typed_noninterferent {L : LabelMap} {pc : Label} {c : Command}
    (h : TSWellTyped L pc c) : noninterferent_com L c :=
  ni_well_typed_noninterferent (ts_well_typed_ni_well_typed h)

end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

theorem cf_well_typed_noninterferent (L : LabelMap) (c : Command) (wt : CFWellTyped L c) :
    noninterferent_com L c := by
  apply ni_well_typed_noninterferent (pc := .low)
  induction wt with
  | skip => exact .skip
  | assign flow => exact .assign (by simpa [join_public_l] using flow)
  | seq _ _ ha hb => exact .seq ha hb
  | branch guard _ _ ht hf =>
      exact .branch (by simpa [guard, join] using ht) (by simpa [guard, join] using hf)
  | loop guard _ hc =>
      exact .loop (by simpa [guard, join] using hc)

end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

/-- TS에서 비공개 제어 구간에는 반복문을 넣을 수 없으므로 모든 초기 상태에서 종료한다. -/
theorem ts_secret_run_terminating {L : LabelMap} {c : Command} (s : State)
    (wt : TSWellTyped L .high c) : ∃ t, CEval c s t := by
  induction c generalizing s with
  | skip => exact ⟨_, .skip⟩
  | assign => exact ⟨_, .assign⟩
  | loop => cases wt
  | seq a b ha hb =>
      cases wt with
      | seq ta tb =>
          obtain ⟨u, hu⟩ := ha s ta
          obtain ⟨v, hv⟩ := hb u tb
          exact ⟨v, .seq hu hv⟩
  | branch b a c ha hc =>
      cases wt with
      | branch ta tc =>
          cases h : beval s b with
          | true =>
              obtain ⟨u, hu⟩ := ha s (by simpa [join_secret_l] using ta)
              exact ⟨u, .ifTrue h hu⟩
          | false =>
              obtain ⟨u, hu⟩ := hc s (by simpa [join_secret_l] using tc)
              exact ⟨u, .ifFalse h hu⟩

private theorem ts_branch_on_secret {L : LabelMap} {b : BExp} {a c : Command} (s : State)
    (ta : TSWellTyped L .high a) (tc : TSWellTyped L .high c) :
    ∃ u, CEval (.branch b a c) s u := by
  cases h : beval s b with
  | true =>
      obtain ⟨u, hu⟩ := ts_secret_run_terminating s ta
      exact ⟨u, .ifTrue h hu⟩
  | false =>
      obtain ⟨u, hu⟩ := ts_secret_run_terminating s tc
      exact ⟨u, .ifFalse h hu⟩

private theorem by_guard_label {L : LabelMap} {s : State} {b : BExp} {v : Bool} {P : Prop}
    (_ : beval s b = v) (lo : label_of_bexp L b = .low → P)
    (hi : label_of_bexp L b = .high → P) : P := by
  cases h : label_of_bexp L b with
  | low => exact lo h
  | high => exact hi h

private theorem ts_match_run {L : LabelMap} {c : Command} {s u : State} (run : CEval c s u) :
    TSWellTyped L .low c → ∀ t, pub_equiv L s t → ∃ v, CEval c t v := by
  induction run with
  | skip => exact fun _ _ _ => ⟨_, .skip⟩
  | assign => exact fun _ _ _ => ⟨_, .assign⟩
  | seq ra _ ha hb =>
      intro wt t heq
      cases wt with
      | seq ta tb =>
          obtain ⟨v, hv⟩ := ha ta t heq
          obtain ⟨w, hw⟩ := hb tb v (ts_well_typed_noninterferent ta _ _ _ _ heq ra hv)
          exact ⟨w, .seq hv hw⟩
  | ifTrue hs _ ha =>
      intro wt t heq
      cases wt with
      | branch ta tc =>
          apply by_guard_label (L := L) hs
          · intro hl
            obtain ⟨u, hu⟩ := ha (by simpa [hl, join] using ta) t heq
            exact ⟨u, .ifTrue ((noninterferent_bexp heq _ hl).symm.trans hs) hu⟩
          · intro hl
            exact ts_branch_on_secret t (by simpa [hl, join] using ta) (by simpa [hl, join] using tc)
  | ifFalse hs _ hc =>
      intro wt t heq
      cases wt with
      | branch ta tc =>
          apply by_guard_label (L := L) hs
          · intro hl
            obtain ⟨u, hu⟩ := hc (by simpa [hl, join] using tc) t heq
            exact ⟨u, .ifFalse ((noninterferent_bexp heq _ hl).symm.trans hs) hu⟩
          · intro hl
            exact ts_branch_on_secret t (by simpa [hl, join] using ta) (by simpa [hl, join] using tc)
  | whileFalse hs =>
      intro wt t heq
      cases wt with
      | loop hl _ => exact ⟨_, .whileFalse ((noninterferent_bexp heq _ hl).symm.trans hs)⟩
  | whileTrue hs ra _ ha hb =>
      intro wt t heq
      cases wt with
      | loop hl tc =>
          obtain ⟨u, hu⟩ := ha tc t heq
          obtain ⟨v, hv⟩ := hb (.loop hl tc) u (ts_well_typed_noninterferent tc _ _ _ _ heq ra hu)
          exact ⟨v, .whileTrue ((noninterferent_bexp heq _ hl).symm.trans hs) hu hv⟩

theorem ts_wt_pub_equiv_equiterminating {L : LabelMap} {c : Command} (wt : TSWellTyped L .low c) :
    pub_equiv_equiterminating L c := fun _ _ run => ts_match_run run wt

theorem ts_well_typed_tsni {L : LabelMap} {c : Command} (wt : TSWellTyped L .low c) :
    tsni_com L c := (tsni_com_tsni_alt_same L c).mpr
      ⟨ts_well_typed_noninterferent wt, ts_wt_pub_equiv_equiterminating wt⟩

theorem cf_well_typed_tsni {L : LabelMap} {c : Command} : CFWellTyped L c → tsni_com L c := by
  sorry

end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

/-- 원본과 공개 부분의 시작 상태가 공개 변수에서 일치할 때 종료한 실행을 대응시킨다. -/
private def Simulates (L : LabelMap) (a b : Command) : Prop :=
  ∀ {s t u}, CEval a s u → pub_equiv L s t → ∃ v, CEval b t v ∧ pub_equiv L u v

private theorem sim_skip (L : LabelMap) : Simulates L .skip .skip := by
  intro s t u run heq
  cases run
  exact ⟨t, .skip, heq⟩

private theorem sim_assign {L : LabelMap} {x : String} {a : AExp}
    (flow : can_flow (label_of_aexp L a) (L x) = true) :
    Simulates L (.assign x a) (.assign x a) := by
  intro s t u run heq
  cases run
  exact ⟨_, .assign, pub_equiv_assign heq flow⟩

private theorem sim_seq {L : LabelMap} {a b a' b' : Command}
    (ha : Simulates L a a') (hb : Simulates L b b') : Simulates L (.seq a b) (.seq a' b') := by
  intro s t u run heq
  cases run with
  | seq ra rb =>
      obtain ⟨v, va, hv⟩ := ha ra heq
      obtain ⟨w, wb, hw⟩ := hb rb hv
      exact ⟨w, .seq va wb, hw⟩

private theorem sim_branch {L : LabelMap} {b : BExp} {a c a' c' : Command}
    (hl : label_of_bexp L b = .low) (ha : Simulates L a a') (hc : Simulates L c c') :
    Simulates L (.branch b a c) (.branch b a' c') := by
  intro s t u run heq
  have hb := noninterferent_bexp heq b hl
  cases run with
  | ifTrue guard ra =>
      obtain ⟨v, va, hv⟩ := ha ra heq
      exact ⟨v, .ifTrue (hb.symm.trans guard) va, hv⟩
  | ifFalse guard rc =>
      obtain ⟨v, vc, hv⟩ := hc rc heq
      exact ⟨v, .ifFalse (hb.symm.trans guard) vc, hv⟩

private theorem sim_loop_run {L : LabelMap} {k : Command} {s u : State} (run : CEval k s u) :
    ∀ {b a a'}, k = .loop b a → label_of_bexp L b = .low → Simulates L a a' →
      ∀ {t}, pub_equiv L s t → ∃ v, CEval (.loop b a') t v ∧ pub_equiv L u v := by
  induction run with
  | skip | assign | seq | ifTrue | ifFalse =>
      intro b a a' hk
      cases hk
  | whileFalse guard =>
      intro b a a' hk
      cases hk
      intro hl _ t heq
      exact ⟨t, .whileFalse ((noninterferent_bexp heq _ hl).symm.trans guard), heq⟩
  | whileTrue guard body _ _ ih =>
      intro b a a' hk
      cases hk
      intro hl sim t heq
      obtain ⟨v, hv, heq'⟩ := sim body heq
      obtain ⟨w, hw, heq''⟩ := ih rfl hl sim heq'
      exact ⟨w, .whileTrue ((noninterferent_bexp heq _ hl).symm.trans guard) hv hw, heq''⟩

private theorem sim_loop {L : LabelMap} {b : BExp} {a a' : Command}
    (hl : label_of_bexp L b = .low) (ha : Simulates L a a') : Simulates L (.loop b a) (.loop b a') :=
  fun run heq => sim_loop_run run rfl hl ha heq

private theorem sim_drop_secret {L : LabelMap} {c : Command} (wt : NIWellTyped L .high c) :
    Simulates L c .skip := by
  intro s t u run heq
  exact ⟨t, .skip, pub_equiv_trans (pub_equiv_sym (secret_run wt run)) heq⟩

private theorem sim_restore_secret {L : LabelMap} {c : Command} (wt : TSWellTyped L .high c) :
    Simulates L .skip c := by
  intro s t u run heq
  cases run
  obtain ⟨v, hv⟩ := ts_secret_run_terminating t wt
  exact ⟨v, hv, pub_equiv_trans heq (secret_run (ts_well_typed_ni_well_typed wt) hv)⟩

private theorem sim_pub_slice {L : LabelMap} {c : Command} (wt : NIWellTyped L .low c) :
    Simulates L c (pub_slice L c) := by
  induction c with
  | skip => exact sim_skip _
  | assign x a =>
      cases wt with
      | assign flow =>
          cases hl : L x with
          | low =>
              simp [pub_slice, hl, can_flow]
              exact
                (sim_assign (L := L) (x := x) (a := a) (by simpa [join_public_l] using flow))
          | high =>
              have wt' : NIWellTyped L .high (.assign x a) :=
                .assign (by simp [join_secret_l, hl, can_flow])
              simp [pub_slice, hl, can_flow]
              intro s t u run heq
              exact sim_drop_secret wt' run heq
  | seq a c ha hc =>
      cases wt with
      | seq ta tc => exact sim_seq (ha ta) (hc tc)
  | branch b a c ha hc =>
      cases wt with
      | branch ta tc =>
          cases hl : label_of_bexp L b with
          | low =>
              simp [pub_slice, hl, can_flow]
              exact
                sim_branch hl (ha (by simpa [hl, join] using ta)) (hc (by simpa [hl, join] using tc))
          | high =>
              have wt' : NIWellTyped L .high (.branch b a c) :=
                .branch (by simpa [hl, join] using ta) (by simpa [hl, join] using tc)
              simp [pub_slice, hl, can_flow]
              intro s t u run heq
              exact sim_drop_secret wt' run heq
  | loop b c hc =>
      cases wt with
      | loop tc =>
          cases hl : label_of_bexp L b with
          | low =>
              simp [pub_slice, hl, can_flow]
              exact sim_loop hl (hc (by simpa [hl, join] using tc))
          | high =>
              have wt' : NIWellTyped L .high (.loop b c) := .loop (by simpa [hl, join] using tc)
              simp [pub_slice, hl, can_flow]
              intro s t u run heq
              exact sim_drop_secret wt' run heq

private theorem sim_from_pub_slice {L : LabelMap} {c : Command} (wt : TSWellTyped L .low c) :
    Simulates L (pub_slice L c) c := by
  induction c with
  | skip => exact sim_skip _
  | assign x a =>
      cases wt with
      | assign flow =>
          cases hl : L x with
          | low =>
              simp [pub_slice, hl, can_flow]
              exact
                (sim_assign (L := L) (x := x) (a := a) (by simpa [join_public_l] using flow))
          | high =>
              have wt' : TSWellTyped L .high (.assign x a) :=
                .assign (by simp [join_secret_l, hl, can_flow])
              simp [pub_slice, hl, can_flow]
              intro s t u run heq
              exact sim_restore_secret wt' run heq
  | seq a c ha hc =>
      cases wt with
      | seq ta tc => exact sim_seq (ha ta) (hc tc)
  | branch b a c ha hc =>
      cases wt with
      | branch ta tc =>
          cases hl : label_of_bexp L b with
          | low =>
              simp [pub_slice, hl, can_flow]
              exact
                sim_branch hl (ha (by simpa [hl, join] using ta)) (hc (by simpa [hl, join] using tc))
          | high =>
              have wt' : TSWellTyped L .high (.branch b a c) :=
                .branch (by simpa [hl, join] using ta) (by simpa [hl, join] using tc)
              simp [pub_slice, hl, can_flow]
              intro s t u run heq
              exact sim_restore_secret wt' run heq
  | loop b c hc =>
      cases wt with
      | loop hl tc =>
          simp [pub_slice, hl, can_flow]
          exact sim_loop hl (hc tc)

theorem pub_slice_fwd_correct {L : LabelMap} {c : Command} {s s' t : State}
    (wt : NIWellTyped L .low c) (run : CEval c s s') (heq : pub_equiv L s t) :
    ∃ t', CEval (pub_slice L c) t t' ∧ pub_equiv L s' t' :=
  sim_pub_slice wt run heq

theorem pub_slice_bwd_correct {L : LabelMap} {c : Command} {s t t' : State}
    (wt : TSWellTyped L .low c) (run : CEval (pub_slice L c) t t') (heq : pub_equiv L s t) :
    ∃ s', CEval c s s' ∧ pub_equiv L s' t' := by
  obtain ⟨s', hs, eq⟩ := sim_from_pub_slice wt run (pub_equiv_sym heq)
  exact ⟨s', hs, pub_equiv_sym eq⟩

theorem pub_slice_fwd_correct_split {L : LabelMap} {c : Command} {s s' : State}
    (wt : NIWellTyped L .low c) (run : CEval c s s') :
    ∃ t', CEval (pub_slice L c) (split_state s L .low) t' ∧ pub_equiv L s' t' :=
  pub_slice_fwd_correct wt run (pub_equiv_sym (pub_equiv_split_state L s))

/-- 공개 부분 실행과 원본 실행의 결과를 합치면 원본의 최종 상태를 복원한다. -/
theorem transparent_partition_com {L : LabelMap} {c : Command} (wt : NIWellTyped L .low c)
    (s s' : State) : CEval c s s' ↔ partition_com L c s s' := by
  constructor
  · intro run
    obtain ⟨ps, hp, heq⟩ := pub_slice_fwd_correct_split wt run
    exact ⟨ps, s', hp, run, merge_state_pub_equiv L s' ps (pub_equiv_sym heq)⟩
  · rintro ⟨ps, ss, hp, hs, rfl⟩
    obtain ⟨ps', hp', heq⟩ := pub_slice_fwd_correct_split wt hs
    have eq := ceval_deterministic hp' hp
    subst ps'
    rw [merge_state_pub_equiv _ _ _ (pub_equiv_sym heq)]
    exact hs

theorem pub_slice_tsni {L : LabelMap} {c : Command} {s t : State}
    (wt : TSWellTyped L .low c) (heq : pub_equiv L s t) :
    (∀ s', CEval c s s' → ∃ t', CEval (pub_slice L c) t t' ∧ pub_equiv L s' t') ∧
    (∀ t', CEval (pub_slice L c) t t' → ∃ s', CEval c s s' ∧ pub_equiv L s' t') :=
  ⟨fun _ hs => pub_slice_fwd_correct (ts_well_typed_ni_well_typed wt) hs heq,
   fun _ ht => pub_slice_bwd_correct wt ht heq⟩

theorem tsni_com_partition {L : LabelMap} {c : Command} (wt : TSWellTyped L .low c) :
    tsni_com_R (partition_com L) L c := by
  intro s t s' hr heq
  have ht := transparent_partition_com (ts_well_typed_ni_well_typed wt)
  obtain ⟨t', hrun, hpub⟩ := ts_well_typed_tsni wt s t s' ((ht s s').mpr hr) heq
  exact ⟨t', (ht t t').mp hrun, hpub⟩

end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

theorem pub_slice_merge {L : LabelMap} {c : Command} {s s' t t' : State}
    (wt : NIWellTyped L .low c) (run : CEval c s s') (heq : pub_equiv L s t)
    (part : CEval (pub_slice L c) t t') : merge_states t' s' L = s' := by
  obtain ⟨v, hv, hpub⟩ := pub_slice_fwd_correct wt run heq
  have eq := ceval_deterministic hv part
  subst v
  exact merge_state_pub_equiv L s' t' (pub_equiv_sym hpub)

theorem pub_slice_split_merge {L : LabelMap} {c : Command} {s ss ps : State}
    (wt : NIWellTyped L .low c) (run : CEval c s ss)
    (part : CEval (pub_slice L c) (split_state s L .low) ps) : merge_states ps ss L = ss :=
  pub_slice_merge wt run (pub_equiv_sym (pub_equiv_split_state L s)) part

theorem pub_slice_equiterminating {L : LabelMap} {c : Command} {s t : State}
    (wt : TSWellTyped L .low c) (heq : pub_equiv L s t) :
    (∃ u, CEval c s u) ↔ ∃ v, CEval (pub_slice L c) t v := by
  obtain ⟨forward, backward⟩ := pub_slice_tsni wt heq
  constructor
  · rintro ⟨u, hu⟩
    obtain ⟨v, hv, _⟩ := forward u hu
    exact ⟨v, hv⟩
  · rintro ⟨v, hv⟩
    obtain ⟨u, hu, _⟩ := backward v hv
    exact ⟨u, hu⟩

end SoftwareFoundation.SECF
