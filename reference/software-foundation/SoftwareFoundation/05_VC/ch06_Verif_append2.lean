import SoftwareFoundation.«05_VC».ch05_Verif_append1

-- https://softwarefoundations.cis.upenn.edu/vc-current/Verif_append2.html

-- (** * Verif_append2: Magic wand, partial data structure *)
-- * Verif_append2: 매직 완드와 부분 자료구조
-- 
-- (* ================================================================= *)
-- (** ** Separating Implication *)
-- ** 분리 함의
-- 
-- (** Separating implication is another separation logic operator. It is
--  written as  [-*]  in  Verifiable C. Because of its shape, it is usually
--  called "magic wand". The following [Locate] command and [Check] command
--  show this notation definition and its typing information. *)
-- 분리 논리에는 분리 함의(separating implication)라는 연산자도 있다. Verifiable C에서는 [-*]로
-- 표기하며, 기호의 모양을 따서 흔히 ‘매직 완드(magic wand)’라고 부른다. 다음 [Locate]와 [Check]
-- 명령으로 이 표기의 정의와 타입을 확인할 수 있다.
-- 
-- Require VC.Preface. (* Check for the right version of VST *)
-- VST 버전이 맞는지 확인한다.
-- 
-- Require Import VST.floyd.proofauto.
-- 
-- Locate "-*".
--    (* Notation "P '-*' Q" := wand P Q : logic (default interpretation) *)
-- Check wand. (* : mpred -> mpred -> mpred *)
-- 
-- (** In separation logic, a heaplet (piece of memory) [m] satisfies [P -* Q]
--   if and only if: for any possible heaplet [n], if [n] and [m] are disjoint
--   and [n] satisfies [P], then the combination of [n] and [m] will satisfy [Q].
-- 분리 논리에서 힙 조각(메모리의 일부분) [m]이 [P -* Q]를 만족한다는 것은 다음과 동치다. 임의의 힙
-- 조각 [n]에 대해, [n]이 [m]과 겹치지 않고 [P]를 만족하면 [n]과 [m]을 합친 힙이 [Q]를 만족한다.
-- 
--   The most important proof rule for separating implication is the adjoint
--   property. It says, [P*Q] derives [R] if and only if [P] derives [Q-*R].
--   This rule is called [wand_sepcon_adjoint] in Verifiable C. *)
-- 분리 함의에서 가장 중요한 추론 규칙은 수반성이다. [P*Q]에서 [R]을 이끌어 낼 수 있다는 것과 [P]에서
-- [Q-*R]을 이끌어 낼 수 있다는 것은 동치다. Verifiable C에서 이 규칙의 이름은
-- [wand_sepcon_adjoint]다.
-- 
-- Check wand_sepcon_adjoint.
--   (* : forall P Q R : mpred, P * Q |-- R   <->   P |-- Q -* R *)
-- 
-- (** Because of this property, we also call [-*] a right adjoint of [*].
--   In propositional logic,
--   implication [->] is a right adjoint of conjunction [/\].
-- 이 성질 때문에 [-*]를 [*]의 오른쪽 수반이라고 부른다. 명제 논리에서도 함의 [->]는 논리곱 [/\]의
-- 오른쪽 수반이다.
--  *)
-- 
-- Lemma implies_and_adjoint:
--    forall P Q R : Prop, (P /\ Q -> R)  <->  (P -> (Q -> R)).
-- Proof. intuition. Qed.
-- 
-- (** This intrinsic similarity gives [-*] the name "separating implication".
--   The following are two other important properties of [-*]; we can easily
--   find their counterparts about propositional-logic "implication". *)
-- 바로 이 공통점 때문에 [-*]를 ‘분리 함의’라고 한다. 다음은 [-*]의 또 다른 중요한 성질 두 가지다.
-- 각각에 대응하는 성질을 명제 논리의 함의에서도 쉽게 찾을 수 있다.
-- 
-- (** Proof rules for separating implication: *)
-- 분리 함의의 추론 규칙
-- 
-- Check wand_derives.
--   (* : forall P P' Q Q' : mpred,
--        P' |-- P -> Q |-- Q' -> P -* Q |-- P' -* Q' *)
-- 
-- Check modus_ponens_wand.
--   (*   : forall P Q : mpred, P * (P -* Q) |-- Q  *)
-- 
-- (** Now, we learn to use the adjoint property to prove other
--   separation-logic rules about [-*]. We will start from an easy one. *)
-- 수반성을 사용해 [-*]에 관한 분리 논리의 다른 규칙들을 증명해 보자. 간단한 규칙부터 시작한다.
-- 
-- Lemma wand_trivial: forall P Q: mpred, P |-- Q -* (P * Q).
-- Proof.
--   intros.
--   rewrite <- wand_sepcon_adjoint.
--   apply derives_refl.
-- Qed.
-- 
-- (** Then, we will reprove the modus ponens rule for [-*] and [*] from
--   the adjoint property. *)
-- 다음으로 수반성을 이용해 [-*]와 [*]에 대한 전건 긍정법(modus ponens)을 다시 증명한다.
-- 
-- Lemma modus_ponens_wand_from_adjoint: forall P Q : mpred, P * (P -* Q) |-- Q.
-- Proof.
--   intros.
--   rewrite sepcon_comm.
--   rewrite -> wand_sepcon_adjoint.
--   apply derives_refl.
-- Qed.
-- 
-- (** Now prove [wand_derives] using [wand_sepcon_adjoint] and
--  [modus_ponens_wand]. You can use other proof rules about [*], such as
--  [sepcon_derives].  Also, the tactic [sep_apply] may be useful. *)
-- [wand_sepcon_adjoint]와 [modus_ponens_wand]를 사용해 [wand_derives]를 증명하라. [sepcon_derives]처럼
-- [*]에 관한 다른 추론 규칙도 사용할 수 있다. [sep_apply] 전술도 도움이 될 수 있다.
-- 
-- (** **** Exercise: 2 stars, standard: (wand_derives) *)
-- **** 연습문제: 별 2개, 표준 (wand_derives)
-- Lemma wand_derives_from_adjoint_and_modus_ponens:
--   forall P P' Q Q' : mpred,
--    P' |-- P  ->  Q |-- Q'  ->  P -* Q |-- P' -* Q'.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Theorem [wand_frame_ver] is the counterpart of implication's transitivity.
--   As we will see, it allows "vertical composition" of wand frames.  *)
-- 정리 [wand_frame_ver]는 함의의 추이성에 대응한다. 앞으로 살펴보겠지만 이 정리를 사용하면 완드
-- 프레임을 ‘수직으로 합성’할 수 있다.
-- 
-- Check wand_frame_ver.
--   (*   : forall P Q R : mpred, (P -* Q) * (Q -* R) |-- P -* R  *)
-- 
-- (** Prove it by [wand_sepcon_adjoint] and [sep_apply (modus_ponens_wand ...)] *)
-- [wand_sepcon_adjoint]와 [sep_apply (modus_ponens_wand ...)]를 사용해 증명하라.
-- 
-- (** **** Exercise: 2 stars, standard: (wand_frame_ver) *)
-- **** 연습문제: 별 2개, 표준 (wand_frame_ver)
-- Lemma wand_frame_ver_from_adjoint_and_modus_ponens:
--   forall P Q R : mpred, (P -* Q) * (Q -* R) |-- P -* R.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** More exercises: prove that [emp -* emp] and [emp] are equivalent. *)
-- 추가 연습문제: [emp -* emp]와 [emp]가 동치임을 증명하라.
-- 
-- (** **** Exercise: 3 stars, standard: (emp_wand_emp) *)
-- **** 연습문제: 별 3개, 표준 (emp_wand_emp)
-- Lemma emp_wand_emp_right: emp |-- emp -* emp.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- 
-- Lemma emp_wand_emp_left: emp -* emp |-- emp.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** List segments by magic wand *)
-- ** 매직 완드로 리스트 구간 표현하기
-- 
-- Require Import VC.append.
-- Require Import VC.Verif_append1.
-- 
-- (** In [Verif_append1], we recursively defined a new separation logic
--   predicate: list segment. That predicate describes a heaplet that contains
--   a partial linked list.
-- [Verif_append1]에서는 리스트 구간을 나타내는 분리 논리 술어를 재귀적으로 정의했다. 이 술어는
-- 연결 리스트의 일부를 담고 있는 힙 조각을 나타낸다.
-- 
--   In this chapter, we learn a different way of describing partial data
--   structures--we use magic wand together with quantifiers.
-- 이 장에서는 매직 완드와 양화사를 함께 사용해 부분 자료구조를 표현하는 방법을 배운다.
-- 
--   This is a natural idea. Using linked lists as an example, adding a linked
--   list to the tail of a partial linked list (or a list segment) will result
--   in a complete linked list from the head. Thus, a partial linked list
--   can be described by "the added list -* the complete list". Formally: *)
-- 연결 리스트를 예로 들어 보자. 리스트 구간의 끝에 연결 리스트를 덧붙이면 구간의 머리에서 시작하는
-- 완전한 리스트가 된다. 따라서 구간 자체는 ‘덧붙일 리스트 -* 완전한 리스트’로 표현할 수 있다. 이를
-- 형식화하면 다음과 같다.
-- 
-- Definition wlseg (contents: list val) (x y: val) : mpred :=
--   ALL tail: list val, listrep tail y -* listrep (contents ++ tail) x.
-- 
-- (** Here, "w" in "wlseg" represents "wand".
-- wlseg에서 w는 완드(wand)를 뜻한다.
-- 
--    This definition is very different from [lseg] and is beautifully
--    simple, and it generalizes nicely to other data structures such as trees.
-- [lseg]와는 사뭇 다른 이 정의는 간결할 뿐 아니라 트리 같은 다른 자료구조로도 자연스럽게
-- 일반화된다.
-- 
--    Let's prove some basic properties of [wlseg]. The following lemmas
--    show how a wand expression can be introduced ([emp_wlseg] and
--    [singleton_wlseg]), how a wand expression can be eliminated ([wlseg_list])
--    and how two wand expressions can merge ([wlseg_wlseg]).
-- [wlseg]의 기본 성질을 증명해 보자. 다음 보조정리에서는 완드 식을 도입하고([emp_wlseg]와
-- [singleton_wlseg]), 제거하고([wlseg_list]), 두 식을 하나로 합치는([wlseg_wlseg]) 방법을
-- 살펴본다.
-- 
--    There are two logical operators in this definition, [-*] and the
--    universal quantifier. Previously, we have learned how to prove
--    properties about [*] and [-*].  To prove properties about universal
--    quantifiers, we will use [allp_left] and [allp_right]. *)
-- 이 정의에는 [-*]와 전칭 양화사라는 두 논리 연산자가 등장한다. 앞에서 [*]와 [-*]의 성질을
-- 증명하는 방법을 배웠다. 전칭 양화사의 성질을 증명할 때는 [allp_left]와 [allp_right]를 사용한다.
-- 
-- Check allp_left.
--   (*  : forall (P : ?B -> mpred) (x : ?B) (Q : mpred),
--        P x |-- Q -> ALL x : _ , P x |-- Q   *)
-- Check allp_right.
--   (*  : forall (P : mpred) (Q : ?B -> mpred),
--        (forall v : ?B, P |-- Q v) -> P |-- ALL x : _ , Q x  *)
-- 
-- (** The first property of [wlseg] is that we can introduce [wlseg] from
--    [emp]. *)
-- [wlseg]의 첫 번째 성질은 [emp]에서 [wlseg]를 도입할 수 있다는 것이다.
-- 
-- Lemma emp_wlseg: forall (x: val),
--   emp |-- wlseg [] x x.
-- Proof.
--   intros.
--   unfold wlseg.
--   apply allp_right; intro tail.
--   rewrite <- wand_sepcon_adjoint.
--   rewrite emp_sepcon.
--   simpl app.
--   apply derives_refl.
-- Qed.
-- 
-- (** Next, we show that two [wlseg] predicates can be merged into one. *)
-- 다음으로 [wlseg] 술어 두 개를 하나로 합칠 수 있음을 보인다.
-- 
-- Lemma wlseg_wlseg: forall (s1 s2: list val) (x y z: val),
--   wlseg s2 y z * wlseg s1 x y |-- wlseg (s1 ++ s2) x z.
-- Proof.
--  intros.
--  unfold wlseg.
--  (** First, extract the universally quantified variable [tail] on
--     the right side. *)
-- 먼저 오른쪽에서 전칭 양화된 변수 [tail]을 꺼낸다.
--  apply allp_right; intro tail.
--  (** Next, instantiate the first quantified [tail0] on the left
--     with [tail]. *)
-- 이어서 왼쪽의 첫 번째 전칭 변수 [tail0]에 [tail]을 대입한다.
--  rewrite -> wand_sepcon_adjoint.
--  apply (allp_left _ tail).
--  rewrite <- wand_sepcon_adjoint.
--  (** Then, instantiate the other quantified [tail0] on the left
--     with [s2 ++ tail]. *)
-- 왼쪽의 나머지 전칭 변수 [tail0]에는 [s2 ++ tail]을 대입한다.
--  rewrite sepcon_comm, -> wand_sepcon_adjoint.
--  apply (allp_left _ (s2 ++ tail)).
--  rewrite <- wand_sepcon_adjoint, sepcon_comm.
--  (** Finally, complete the proof with wand_frame_ver. *)
-- 마지막으로 wand_frame_ver를 적용해 증명을 마친다.
--  rewrite <- app_assoc.
--  apply wand_frame_ver.
-- Qed.
-- 
-- (** This theorem [wlseg_wlseg] shares the same form with [lseg_lseg].
--  In fact, properties about [lseg] and [wlseg] are very similar.
--  The following exercises are to prove the counterparts of
--  [singleton_lseg] and [lseg_list]. *)
-- 정리 [wlseg_wlseg]는 [lseg_lseg]와 같은 꼴이다. 실제로 [lseg]와 [wlseg]의 성질은 많이 닮았다.
-- 다음 연습문제에서는 [singleton_lseg]와 [lseg_list]에 각각 대응하는 정리를 증명한다.
-- 
-- (** **** Exercise: 2 stars, standard: (singleton_wlseg) *)
-- **** 연습문제: 별 2개, 표준 (singleton_wlseg)
-- Lemma singleton_wlseg: forall (a: val) (x y: val),
--   data_at Tsh t_list (a, y) x |-- wlseg [a] x y.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard: (wlseg_list) *)
-- **** 연습문제: 별 2개, 표준 (wlseg_list)
-- Lemma wlseg_list: forall (s1 s2: list val) (x y: val),
--   wlseg s1 x y * listrep s2 y |-- listrep (s1 ++ s2) x.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Proof of the [append] function by [wlseg] *)
-- ** [wlseg]를 이용한 [append] 함수의 증명
-- 
-- (** Now, we are ready to reprove the correctness for the C program [append].
--     This time, we will use [wlseg] to write the loop invariant. *)
-- 이제 C 프로그램 [append]의 정확성을 다시 증명할 수 있다. 이번에는 [wlseg]로 루프 불변식을
-- 작성한다.
-- 
-- (** **** Exercise: 3 stars, standard: (body_append_alter2) *)
-- **** 연습문제: 별 3개, 표준 (body_append_alter2)
-- Lemma body_append_alter2: semax_body Vprog Gprog f_append append_spec.
-- Proof.
-- start_function.
-- forward_if. (* if (x == NULL) *)
-- - (* If-then *)
-- if 문의 참 분기
--   rewrite (listrep_null _ x) by auto.
--   (* FILL IN HERE *) admit.
-- - (* If-else *)
-- if 문의 거짓 분기
--   rewrite (listrep_nonnull _ x) by auto.
--   Intros h r u.
--   forward. (* t = x; *)
--   forward. (* u = t -> tail; *)
--   (** Here, we use [wlseg] to represent a list segment. *)
-- 여기서는 [wlseg]로 리스트 구간을 나타낸다.
--   forward_while
--     (EX s1a: list val, EX b: val, EX s1c: list val, EX t: val, EX u: val,
--        PROP (s1 = s1a ++ b :: s1c)
--        LOCAL (temp _x x; temp _t t; temp _u u; temp _y y)
--        SEP (wlseg s1a x t;
--             data_at Tsh t_list (b, u) t;
--             listrep s1c u;
--             listrep s2 y))%assert.
--  + (* current assertion implies loop invariant *)
-- 현재 단언에서 루프 불변식이 따라온다.
--    (** To derive a loop invariant from the current assertion, the key
--      point is to introduce [wlseg]. You may find [emp_wlseg] helpful here. *)
-- 현재 단언에서 루프 불변식을 이끌어 내려면 [wlseg]를 도입해야 한다. 여기에 [emp_wlseg]를 활용할
-- 수 있다.
--   (* FILL IN HERE *) admit.
--  + (* loop test is safe to execute *)
-- 루프 조건을 안전하게 평가할 수 있다.
--      entailer!.
--  + (* loop body preserves invariant *)
-- 루프 본문을 실행해도 불변식이 유지된다.
--    (** Step forward through the loop body; along the way you'll need to do
--   other transformations on the current assertion, to uncover opportunities
--   to step [forward]. At the end of the loop body, you need to prove that a
--   list segment for [s1a] and a singleton cell for [b] forms a longer list
--   segment, whose contents is [s1a ++ b :: nil]. You may find
--   [singleton_wlseg] and [wlseg_wlseg] useful there. *)
-- 루프 본문을 한 단계씩 기호 실행하라. 도중에 [forward]를 적용할 수 있게 현재 단언을 변형해야 하는
-- 곳이 있다. 본문 끝에서는 [s1a]를 담은 리스트 구간과 [b]를 담은 셀 하나가 [s1a ++ b :: nil]을
-- 담은 더 긴 구간을 이룬다는 것을 보여야 한다. 이때 [singleton_wlseg]와 [wlseg_wlseg]를 활용할 수
-- 있다.
--   (* FILL IN HERE *) admit.
--  + (* after the loop *)
-- 루프를 빠져나온 뒤
--    (** After you symbolicly execute the return command, you need to establish
--     one single linked list with contents [s1a ++ b :: s2] from a list segment
--     for [s1a], a singleton cell for [b] and another linked list for [s2].
--     You may find [singleton_wlseg] and [wlseg_list] useful there. *)
-- return 문을 기호 실행한 뒤에는 [s1a]를 담은 리스트 구간, [b]를 담은 셀 하나, [s2]를 담은 연결
-- 리스트를 합쳐 내용이 [s1a ++ b :: s2]인 연결 리스트 하나를 얻어야 한다. 이때 [singleton_wlseg]와
-- [wlseg_list]를 활용할 수 있다.
--   (* FILL IN HERE *) admit.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** The general idea: magic wand as frame *)
-- ** 매직 완드를 프레임으로 사용하는 원리
-- 
-- (** Let's review the proof script above. Before the loop, we first derive
-- [wlseg [] x x] from [emp]. After every iteration of the loop body, we merge
-- a piece of singleton list segment [wlseg [b] t u] into it. When exiting the
-- loop, we get [wlseg [s1a] x t] where [s1 = s1a ++ [b]]. Eventually, this
-- list segment is merged with a tail [listrep ([b] ++ s2) t], which results in
-- [listrep (s1 ++ s2) x].
-- 앞의 증명 스크립트를 돌아보자. 루프에 들어가기 전에 [emp]에서 [wlseg [] x x]를 얻는다. 루프를 한
-- 번 돌 때마다 셀 하나짜리 구간 [wlseg [b] t u]를 여기에 합친다. 루프에서 나오면 [s1 = s1a ++ [b]]를
-- 만족하는 [wlseg [s1a] x t]가 남는다. 마지막으로 이 구간과 꼬리 [listrep ([b] ++ s2) t]를 합치면
-- [listrep (s1 ++ s2) x]를 얻는다.
-- 
-- From where the list segment is introduced in the proof, to where the list
-- segment is eliminated by merging, the C program never modifies the submemory
-- described by that [wlseg] predicate. In separation logic, such a separating
-- conjunct is called a "frame". Thus, the general idea here is to use a wand
-- expression to describe a partial data structure and this wand expression
--  will act as a frame in program verification.
-- 증명에서 리스트 구간을 도입한 뒤 다른 리스트와 합쳐 제거할 때까지, C 프로그램은 그 [wlseg]
-- 술어가 나타내는 메모리를 수정하지 않는다. 분리 논리에서는 이렇게 유지되는 분리 논리곱의 항을
-- ‘프레임’이라고 한다. 부분 자료구조를 완드 식으로 표현해 두면 프로그램을 검증할 때 그 식을
-- 프레임으로 사용할 수 있다.
-- 
-- In the proof of [body_append_alter2], we only need four of [wlseg]'s
-- properties: [emp_wlseg], [singleton_wlseg], [wlseg_wlseg] and [wlseg_list].
-- They are used to introduce, merge and eliminate [wlseg] predicates. Here are
-- some general patterns beyond these specific rules. *)
-- [body_append_alter2]를 증명하는 데 필요한 [wlseg]의 성질은 [emp_wlseg], [singleton_wlseg],
-- [wlseg_wlseg], [wlseg_list] 네 개뿐이다. 이 성질들로 [wlseg] 술어를 도입하거나 합치거나
-- 제거한다. 이제 개별 규칙에 담긴 공통 원리를 살펴보자.
-- 
-- Lemma wandQ_frame_elim_mpred: forall {A: Type} (P Q: A -> mpred) (a: A),
--   (ALL x : A, P x -* Q x) * P a |-- Q a.
-- Proof.
--   intros.
--   rewrite -> wand_sepcon_adjoint.
--   apply (allp_left _ a).
--   apply derives_refl.
-- Qed.
-- 
-- (** "ver" in the name of the next lemma stands for "vertical composition"
--    of wand frames.   One wand-frame is nested inside another.  *)
-- 다음 보조정리의 이름에서 ver는 완드 프레임의 ‘수직 합성(vertical composition)’을 뜻한다. 한 완드
-- 프레임을 다른 프레임 안에 넣는 방식이다.
-- Lemma wandQ_frame_ver_mpred: forall {A: Type} (P Q R: A -> mpred),
--   (ALL x : A, P x -* Q x) * (ALL x: A, Q x -* R x) |-- ALL x: A, P x -* R x.
-- Proof.
--   intros.
--   apply allp_right; intro a.
--   rewrite -> wand_sepcon_adjoint.
--   apply (allp_left _ a).
--   rewrite <- wand_sepcon_adjoint.
--   rewrite sepcon_comm, -> wand_sepcon_adjoint.
--   apply (allp_left _ a).
--   rewrite <- wand_sepcon_adjoint, sepcon_comm.
--   apply wand_frame_ver.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Case study: list segments for linked list box *)
-- ** 사례 연구: 연결 리스트 포인터를 담는 박스의 리스트 구간
-- 
-- (** In the following exercise, you are going to apply the magic-wand-as-frame
-- method on a slightly different data structure.
-- 다음 연습문제에서는 조금 다른 자료구조에 매직 완드를 프레임으로 사용하는 방법을 적용해 본다.
-- 
--    Consider the following C function, [append2].
-- 다음 C 함수 [append2]를 보자.
-- 
-- struct list * append2 (struct list * x, struct list * y) {
--   struct list **retp, **curp;
--   retp = & x;
--   curp = & x;
--   while ( *curp != NULL ) {
--     curp = & (( *curp ) -> tail);
--   }
--   *curp = y;
--   return *retp;
-- }
-- 
--  In comparison, this is [append].
-- 비교를 위해 [append]도 다시 살펴보자.
-- 
-- struct list *append (struct list *x, struct list *y) {
--   struct list *t, *u;
--   if (x==NULL)
--     return y;
--   else {
--     t = x;
--     u = t->tail;
--     while (u!=NULL) {
--       t = u;
--       u = t->tail;
--     }
--     t->tail = y;
--     return x;
--   }
-- }
-- 
--   In [append], [u] always equals [t -> tail] after every iteration. When
--   exiting the loop, the value of [u] is always null; that is not important.
--   More important is the address from whence the null value is loaded. A new
--   value will be stored into that location in memory. The program variable
--   [t] is used to remember that address.
-- [append]에서는 반복이 한 번 끝날 때마다 [u]가 [t -> tail]과 같다. 루프에서 나오면 [u]의 값은
-- 항상 null이다. 중요한 것은 null이라는 값 자체보다 그 값을 읽어 온 주소다. 프로그램은 그 메모리
-- 위치에 새 값을 저장해야 하므로 변수 [t]를 사용해 주소를 기억해 둔다.
-- 
--   The C function [append2] implements linked-list append in an
--   alternative way.  In this function, [curp]'s value is not an address
--   in the linked list. Instead, it records where a linked list address is
--   stored in memory. Specifically, when [curp] points the head
--   pointer [x], the value of [curp] is the address of [x].  When [curp]
--   points to some intermediate linked list node, the value of [curp] is
--   the predecessor node's [tail] field address. Using this implementation,
--   we do not need to test whether [x] is null in the beginning.
-- C 함수 [append2]는 다른 방식으로 연결 리스트를 이어 붙인다. [curp]에는 리스트 노드의 주소가
-- 아니라 그 주소를 저장한 위치가 들어간다. 머리 포인터 [x]를 가리킬 때 [curp]의 값은 [x] 자체의
-- 주소다. 리스트 중간에 있는 노드를 가리킬 때는 그 노드의 주소가 들어 있는 앞 노드의 [tail] 필드
-- 주소다. 따라서 처음에 [x]가 null인지 따로 검사할 필요가 없다.
-- 
--   The following separation logic predicate defines this data structure. *)
-- 이 자료구조를 다음 분리 논리 술어로 정의한다.
-- 
-- Definition t_list_box := tptr t_list.
-- 
-- Definition listboxrep (contents: list val) (x: val) :=
--   EX y: val, data_at Tsh t_list_box y x * listrep contents x.
-- 
-- Definition lbseg (contents: list val) (x y: val) :=
--   ALL tail: list val, listboxrep tail y -* listboxrep (contents ++ tail) x.
-- 
-- (** Previously, we have shown that we can introduce, eliminate and merge
--   wand expressions by proving [emp_wlseg], [singleton_wlseg], [wlseg_list]
--   and [wlseg_wlseg]. Now, your task is to prove [lbseg]'s properties. Hint:
--   proving [wlseg]'s properties and proving [lbseg]'s properties should be very
--   similar. *)
-- 앞에서는 [emp_wlseg], [singleton_wlseg], [wlseg_list], [wlseg_wlseg]를 증명해 완드 식을 도입하고
-- 제거하고 합치는 방법을 살펴보았다. 이제 [lbseg]의 성질을 증명하라. 힌트: [wlseg]의 성질을 증명한
-- 방법을 [lbseg]에도 거의 그대로 적용할 수 있다.
-- 
-- (** **** Exercise: 1 star, standard: (emp_lbseg)
-- **** 연습문제: 별 1개, 표준 (emp_lbseg)
-- 
--     Introducing a wand expression, [lbseg], from [emp]. *)
-- [emp]에서 완드 식 [lbseg]를 도입한다.
-- Lemma emp_lbseg: forall (x: val),
--   emp |-- lbseg [] x x.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard: (lbseg_lbseg)
-- **** 연습문제: 별 2개, 표준 (lbseg_lbseg)
-- 
--     Merging two wand expressions. *)
-- 완드 식 두 개를 합친다.
-- Lemma lbseg_lbseg: forall (s1 s2: list val) (x y z: val),
--   lbseg s2 y z * lbseg s1 x y |-- lbseg (s1 ++ s2) x z.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard: (listbox_lbseg)
-- **** 연습문제: 별 2개, 표준 (listbox_lbseg)
-- 
--     Eliminating a wand expression. *)
-- 완드 식을 제거한다.
-- Lemma listbox_lbseg: forall (s1 s2: list val) (x y: val),
--   lbseg s1 x y * listboxrep s2 y |-- listboxrep (s1 ++ s2) x.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Comparison and connection: [lseg] vs. [wlseg] *)
-- ** [lseg]와 [wlseg]의 관계
-- 
-- (** We have demonstrated two different approaches to define a
--   separation logic predicate for list segments. In [Verif_append1]
--   we define it using recursive definition over the list. In this chapter,
--   we use a quantifed magic wand expression.  It is natural to ask: what
--   is the relation between [lseg] and [wlseg]? Are they equivalent to each
--   other? They following theorems can offer a brief answer. *)
-- 지금까지 리스트 구간을 나타내는 분리 논리 술어를 두 가지 방법으로 정의했다. [Verif_append1]에서는
-- 리스트 구조에 따라 재귀적으로 정의했고, 이 장에서는 양화사가 붙은 매직 완드 식을 사용했다.
-- 그렇다면 [lseg]와 [wlseg]는 어떤 관계일까? 두 술어는 동치일까? 다음 정리들이 그 답을 보여 준다.
-- 
-- (** First of all, recursive defined [lseg] is a logically stronger
--   predicate than [wlseg]. *)
-- 우선 재귀적으로 정의한 [lseg]가 [wlseg]보다 논리적으로 더 강한 술어다.
-- Lemma lseg2wlseg: forall s x y, lseg s x y |-- wlseg s x y.
-- Proof.
--   intros.
--   unfold wlseg.
--   apply allp_right; intros tail.
--   rewrite <- wand_sepcon_adjoint.
--   sep_apply (lseg_list s tail x y).
--   apply derives_refl.
-- Qed.
-- 
-- (** In some special cases, [wlseg] derives [lseg] as well. *)
-- 몇몇 특수한 경우에는 [wlseg]에서도 [lseg]가 따라온다.
-- Lemma wlseg2lseg_nullval: forall s x, wlseg s x nullval |-- lseg s x nullval.
-- Proof.
--   intros.
--   unfold wlseg.
--   apply allp_left with (@nil val).
--   unfold listrep at 1.
--   rewrite prop_true_andp by auto.
--   entailer!.
--   rewrite app_nil_r.
-- 
--   (** The proof goal now has the form: a wand expression derives some
--   wand-free assertion.  Usually, this is a tough task because there is
--   no good way to eliminate magic wand on left side. But this proof
--   goal is special. We can add an extra separating conjunct [emp] to
--   the left side and use [modus_ponens_wand] to eliminate wand. *)
-- 이제 남은 목표는 완드 식에서 완드가 없는 단언을 이끌어 내는 것이다. 왼쪽에 놓인 매직 완드를
-- 제거할 마땅한 방법이 없어 보통은 까다롭지만, 이번 목표에는 한 가지 수가 있다. 왼쪽의 분리
-- 논리곱에 [emp]를 추가하면 [modus_ponens_wand]로 완드를 제거할 수 있다.
--   rewrite <- (emp_sepcon (emp -* listrep s x)).
--   sep_apply (modus_ponens_wand emp (listrep s x)).
-- 
--   (** Then, easy! *)
-- 그러면 나머지는 간단하다.
--   apply listrep2lseg.
-- Qed.
-- 
-- (** Combining these two lemmas above together, we know that
--   [wlseg]-to-null equals [lseg]. *)
-- 앞의 두 보조정리를 합치면 null에서 끝나는 [wlseg]가 같은 구간을 나타내는 [lseg]와 같다는 것을 알
-- 수 있다.
-- Lemma wlseg_nullval: forall s x, wlseg s x nullval = lseg s x nullval.
-- Proof.
--   intros.
--   apply pred_ext.
--   + apply wlseg2lseg_nullval.
--   + apply lseg2wlseg.
-- Qed.
-- 
-- Corollary wlseg_listrep_equiv: forall s x, wlseg s x nullval = listrep s x.
-- Proof.
--   intros.
--   rewrite wlseg_nullval, lseg_listrep_equiv.
--   reflexivity.
-- Qed.
-- 
-- (** However, [wlseg] does not derive [lseg] in general. As mentioned
--   above, to eliminate magic wand on the left side is hard. When
--   [y <> nullval], we cannot instantiate the universally quantified variable
--   [tail] inside [(wlseg s x y)] to get the form [emp -* _].  The
--   following is a counterexample of the general entailment from [wlseg]
--   to [lseg].  On one hand, it is obvious that
--   [data_at_ Tsh t_list y |-/- lseg [a] x y]. On the other hand,
--   [data_at_ Tsh t_list y |-- wlseg [a] x y]. See the following theorem: *)
-- 그러나 일반적으로는 [wlseg]에서 [lseg]가 따라오지 않는다. 앞서 보았듯이 왼쪽의 매직 완드는
-- 제거하기 어렵다. [y <> nullval]이면 [(wlseg s x y)] 안에서 전칭 양화된 [tail]에 값을 대입해도
-- [emp -* _] 꼴을 얻을 수 없다. [wlseg]가 언제나 [lseg]를 함의하지는 않는다는 반례가 있다.
-- 한편으로 [data_at_ Tsh t_list y |-/- lseg [a] x y]임은 분명하다. 다른 한편으로
-- [data_at_ Tsh t_list y |-- wlseg [a] x y]는 성립한다. 다음 정리를 보자.
-- 
-- Lemma wlseg_weird: forall a x y,
--   data_at_ Tsh t_list y |-- wlseg [a] x y.
-- Proof.
--   intros.
--   unfold wlseg.
--   apply allp_right; intros s.
--   rewrite <- wand_sepcon_adjoint.
--   destruct s.
--   + unfold listrep at 1.
--     entailer!.
--     destruct H as [H _].
--     contradiction.
--   + unfold listrep at 1; fold listrep.
--     Intros u.
--     sep_apply (data_at_conflict Tsh t_list (default_val t_list) (v, u) y); auto.
--     entailer!.
-- Qed.
-- 
-- (* 2026-08-24 10:27 *)

namespace VC.Verif_append2

open VC.Verif_reverse (Heap Node listrep)
open VC.Verif_append1 (lseg disjoint lseg_list)

abbrev Assertion (α : Type) := Heap α → Prop

/-- The heap enumeration follows the segment and then the supplied tail. -/
-- 힙의 노드는 구간을 먼저 순회한 뒤 주어진 꼬리 부분을 순회하는 순서로 나열한다.
def wand (P Q : Assertion α) : Assertion α :=
  fun segment => ∀ tail, disjoint segment tail → P tail → Q (segment ++ tail)

def wlseg (contents : List α) (x y : Nat) : Assertion α :=
  fun segment => ∀ tailContents,
    wand (listrep tailContents y) (listrep (contents ++ tailContents) x) segment

theorem emp_wlseg (x : Nat) : wlseg ([] : List α) x x [] :=
  fun _ _ _ h => h

theorem lseg2wlseg (contents : List α) (x y : Nat) (h : Heap α)
    (hl : lseg contents x y h) : wlseg contents x y h :=
  fun ys tail hd ht => lseg_list contents ys x y h tail hd hl ht

theorem wlseg_list (xs ys : List α) (x y : Nat) (left right : Heap α)
    (hw : wlseg xs x y left) (hd : disjoint left right) (ht : listrep ys y right) :
    listrep (xs ++ ys) x (left ++ right) := hw ys right hd ht

theorem wlseg_listrep_equiv (xs : List α) (x : Nat) (h : Heap α) :
    wlseg xs x 0 h ↔ listrep xs x h := by
  constructor
  · intro hw
    have hd : disjoint h [] := fun _ _ => by simp
    simpa using hw [] [] hd ⟨rfl, rfl⟩
  · intro hl
    exact lseg2wlseg xs x 0 h ((VC.Verif_append1.lseg_listrep_equiv _ _ _).mpr hl)

end VC.Verif_append2


namespace VC.Verif_append2

open VC.Verif_reverse (Heap Node)
open VC.Verif_append1 (disjoint)

theorem wlseg_wlseg (xs ys : List α) (x y z : Nat) (left right : Heap α)
    (hl : wlseg xs x y left) (hr : wlseg ys y z right) (hd : disjoint left right) :
    wlseg (xs ++ ys) x z (left ++ right) := by
  intro tailContents tail separated ht
  have hrt : disjoint right tail := by
    intro a ha
    exact separated a (by simpa using Or.inr (a := a ∈ left.map Node.address) ha)
  have hlrt : disjoint left (right ++ tail) := by
    intro a ha
    have outsideTail : a ∉ tail.map Node.address :=
      separated a (by simpa using Or.inl (b := a ∈ right.map Node.address) ha)
    simp [hd a ha, outsideTail]
  simpa [List.append_assoc] using
    hl (ys ++ tailContents) (right ++ tail) hlrt (hr tailContents tail hrt ht)

end VC.Verif_append2


namespace VC.Verif_append2

theorem implies_and_adjoint (P Q R : Prop) : (P ∧ Q → R) ↔ (P → Q → R) :=
  ⟨fun f p q => f ⟨p,q⟩, fun f h => f h.1 h.2⟩

/-- 독립적으로 소유하는 자원 조각의 결합. 결합에 실패하는 경우도 관계로 표현한다. -/
structure ResourceAlgebra (H : Type) where
  empty : H
  join : H → H → H → Prop
  comm : ∀ {a b c}, join a b c → join b a c
  unit : ∀ {a b}, join empty a b ↔ a = b
  assoc : ∀ {a b ab c total}, join a b ab → join ab c total →
    ∃ bc, join b c bc ∧ join a bc total

namespace ResourceAlgebra

variable {H : Type} (A : ResourceAlgebra H)

def entails (P Q : H → Prop) := ∀ h, P h → Q h
def emp (h : H) : Prop := h = A.empty
def sep (P Q : H → Prop) (h : H) : Prop :=
  ∃ a b, A.join a b h ∧ P a ∧ Q b
def magicWand (P Q : H → Prop) (a : H) : Prop :=
  ∀ b h, A.join a b h → P b → Q h

theorem wand_sepcon_adjoint (P Q R : H → Prop) :
    entails (A.sep P Q) R ↔ entails P (A.magicWand Q R) := by
  constructor
  · intro f a pa b h j qb
    exact f h ⟨a,b,j,pa,qb⟩
  · intro f h sepHyp
    rcases sepHyp with ⟨a,b,j,pa,qb⟩
    exact f a pa b h j qb

theorem wand_trivial (P Q : H → Prop) :
    entails P (A.magicWand Q (A.sep P Q)) :=
  fun a pa b _ j qb => ⟨a,b,j,pa,qb⟩

theorem modus_ponens_wand_from_adjoint (P Q : H → Prop) :
    entails (A.sep P (A.magicWand P Q)) Q := by
  intro h hs
  rcases hs with ⟨a,b,j,pa,w⟩
  exact w a h (A.comm j) pa

theorem wand_derives_from_adjoint_and_modus_ponens (P P' Q Q' : H → Prop)
    (h₁ : entails P' P) (h₂ : entails Q Q') :
    entails (A.magicWand P Q) (A.magicWand P' Q') := by sorry

theorem wand_frame_ver_from_adjoint_and_modus_ponens (P Q R : H → Prop) :
    entails (A.sep (A.magicWand P Q) (A.magicWand Q R)) (A.magicWand P R) := by sorry

theorem emp_wand_emp_right : entails A.emp (A.magicWand A.emp A.emp) := by sorry
theorem emp_wand_emp_left : entails (A.magicWand A.emp A.emp) A.emp := by sorry

theorem wandQ_frame_elim_mpred (P Q : α → H → Prop) (i : α) :
    entails (A.sep (fun h => ∀ j, A.magicWand (P j) (Q j) h) (P i)) (Q i) := by
  intro h hs
  rcases hs with ⟨a,b,j,w,pi⟩
  exact w i b h j pi

theorem wandQ_frame_ver_mpred (P Q R : α → H → Prop) :
    entails (A.sep (fun h => ∀ i, A.magicWand (P i) (Q i) h)
                   (fun h => ∀ i, A.magicWand (Q i) (R i) h))
            (fun h => ∀ i, A.magicWand (P i) (R i) h) := by
  intro h hs i
  rcases hs with ⟨a,b,j,wa,wb⟩
  exact A.wand_frame_ver_from_adjoint_and_modus_ponens (P i) (Q i) (R i) h ⟨a,b,j,wa i,wb i⟩

variable (pointsTo : Nat → Nat → H → Prop) (rep : List α → Nat → H → Prop)

def listboxrep (xs : List α) (x : Nat) (h : H) : Prop :=
  ∃ q, A.sep (pointsTo x q) (rep xs q) h

def lbseg (xs : List α) (x y : Nat) (h : H) : Prop :=
  ∀ tail, A.magicWand (A.listboxrep pointsTo rep tail y)
    (A.listboxrep pointsTo rep (xs ++ tail) x) h

theorem emp_lbseg (x : Nat) : entails A.emp (A.lbseg pointsTo rep [] x x) := by sorry

theorem lbseg_lbseg (xs ys : List α) (x y z : Nat) :
    entails (A.sep (A.lbseg pointsTo rep ys y z) (A.lbseg pointsTo rep xs x y))
            (A.lbseg pointsTo rep (xs ++ ys) x z) := by sorry

theorem listbox_lbseg (xs ys : List α) (x y : Nat) :
    entails (A.sep (A.lbseg pointsTo rep xs x y) (A.listboxrep pointsTo rep ys y))
            (A.listboxrep pointsTo rep (xs ++ ys) x) := by sorry

end ResourceAlgebra
end VC.Verif_append2

namespace VC.Verif_append2

open VC.Verif_reverse (Heap Node listrep dataAtNode)
open VC.Verif_append1 (lseg disjoint)

theorem singleton_wlseg (a : α) (x y : Nat) (h : Heap α) (cell : dataAtNode a y x h) :
    wlseg [a] x y h := by sorry

theorem wlseg2lseg_nullval (xs : List α) (x : Nat) (h : Heap α)
    (w : wlseg xs x 0 h) : lseg xs x 0 h :=
  (VC.Verif_append1.lseg_listrep_equiv _ _ _).mpr ((wlseg_listrep_equiv _ _ _).mp w)

theorem wlseg_nullval (xs : List α) (x : Nat) (h : Heap α) :
    wlseg xs x 0 h ↔ lseg xs x 0 h := ⟨wlseg2lseg_nullval xs x h, lseg2wlseg xs x 0 h⟩

theorem wlseg_weird (a : α) (x y : Nat) (n : Node α) (hy : y ≠ 0) (hn : n.address = y) :
    wlseg [a] x y [n] := by
  intro s tail apart rep
  rcases VC.Verif_reverse.listrep_valid_pointer s y tail rep with eq | mem
  · exact False.elim (hy eq)
  · exact False.elim (apart y (by simp [hn]) mem)

theorem body_append_alter2 (xs ys : List α) (x y : Nat) (left right : Heap α)
    (hl : listrep xs x left) (hr : listrep ys y right) (hd : disjoint left right) :
    let result := VC.Verif_append1.append x y left right
    listrep (xs ++ ys) result.1 result.2 := by sorry

end VC.Verif_append2
