-- (** * Noninterference: Defining Secrecy and Secure Multi-Execution *)
-- * Noninterference: 기밀성의 정의와 안전한 다중 실행
-- 
-- Set Warnings "-notation-overridden,-parsing,-deprecated-hint-without-locality".
-- From Stdlib Require Import Bool.Bool.
-- From Stdlib Require Import Init.Nat.
-- From Stdlib Require Import Arith.Arith.
-- From Stdlib Require Import Arith.EqNat. Import Nat.
-- Set Default Goal Selector "!".
-- 
-- (** Programmers have to be very careful about how information flows in
--     the software they develop to prevent leaking secret data. For
--     instance, in course management systems students shouldn't be able
--     to obtain information about other students' grades or passwords. *)
-- 프로그래머는 비밀 데이터가 새어 나가지 않도록 소프트웨어에서 정보가 어떻게 흐르는지 살펴야 한다.
-- 예를 들어 강의 관리 시스템에서는 학생이 다른 학생의 성적이나 비밀번호에 관한 정보를 알아낼 수
-- 없어야 한다.
-- 
-- (** Information-flow control tries to prevent leaking such secret
--     information.  But how does one formalize that a program doesn't
--     leak any information about the secret inputs to public outputs? *)
-- 정보 흐름 제어는 이런 비밀 정보의 유출을 막으려 한다. 그렇다면 프로그램의 공개 출력을 보아도
-- 비밀 입력에 관해 아무것도 알아낼 수 없다는 조건을 어떻게 형식화할 수 있을까?
-- 
-- (** We first investigate this question of how to define secrecy in the
--     very simple setting of Rocq functions taking two arguments, one we
--     call the public input and the other one we call the secret
--     input. Our functions return a pair where the first element is the
--     public output and the second one the secret output. *)
-- 먼저 인자 두 개를 받는 간단한 Rocq 함수에서 기밀성을 정의해 보자. 첫 번째 인자는 공개 입력, 두
-- 번째 인자는 비밀 입력이다. 함수가 반환하는 순서쌍에서도 첫 번째 원소를 공개 출력, 두 번째 원소를
-- 비밀 출력으로 둔다.
-- 
-- (** Say we have the following function working on natural numbers: *)
-- 자연수를 다루는 다음 함수를 살펴보자.
-- 
-- Definition secure_f (pi si : nat) : nat*nat := (pi+1, pi+si*2).
-- 
-- (** This function seems intuitively secure, since the first output [pi+1], which
--     we assume to be public, only depends on the public input [pi], but not on
--     the secret input [si]. The second output [pi+si*2] depends on both the
--     public input and the secret input, but that's okay, since we assume this
--     second output to be secret. *)
-- 직관적으로 이 함수는 안전해 보인다. 공개한다고 가정한 첫 번째 출력 [pi+1]은 공개 입력 [pi]만으로
-- 정해지므로 비밀 입력 [si]의 영향을 받지 않는다. 두 번째 출력 [pi+si*2]는 공개 입력과 비밀 입력
-- 모두에 따라 달라지지만, 이 출력은 비밀로 둔다고 가정했으므로 괜찮다.
-- 
-- (** Still, how can we mathematically define that this function is secure? *)
-- 이 함수가 안전하다는 직관을 수학적으로 어떻게 정의할 수 있을까?
-- 
-- (* ################################################################# *)
-- (** * Naive attempt at defining secrecy *)
-- * 기밀성 정의의 첫 시도
-- 
-- (** A naive security definition, which we'll only use as a
--     strawman, is one that simply requires that the public output is
--     different from the secret input, for all inputs of function [f]: *)
-- 먼저 단순한 정의를 세우고 어디서 문제가 생기는지 살펴보자. 함수 [f]에 어떤 입력을 주더라도 공개
-- 출력이 비밀 입력과 다르기만 하면 안전하다고 해 보자.
-- 
-- Definition broken_sec_def (f : nat -> nat -> nat*nat) :=
--   forall pi si, fst (f pi si) <> si.
-- 
-- (** This broken definition would reject our [secure_f] above as
--     insecure though. Here is a counterexample: *)
-- 이 정의에 따르면 앞의 [secure_f]도 안전하지 않다. 다음 입력이 반례가 된다.
-- 
-- Example example_secure_f : secure_f 7 8 = (8,23).
-- Proof. reflexivity. Qed.
-- 
-- Lemma broken_sec_def_rejects_secure_f : ~broken_sec_def secure_f.
-- Proof. intros Hc. apply (Hc 7 8). reflexivity. Qed.
-- 
-- (** In this (spurious) counterexample the public output [8] happens to
--     be equal to the value of the secret input [8]. But the secret
--     input wasn't used at all in computing the public output. The
--     public output was simply computed as [7+1], where [7] is the
--     _public_ input. The fact that this returns the same value as the
--     secret input is just a coincidence, not an information leak. *)
-- 이 겉보기 반례에서는 공개 출력 [8]과 비밀 입력 [8]의 값이 우연히 같다. 하지만 공개 출력을 계산할
-- 때 비밀 입력은 전혀 쓰이지 않았다. _공개_ 입력 [7]로 [7+1]을 계산했을 뿐이다. 결과가 비밀 입력과
-- 일치한다는 사실만으로 정보가 유출되었다고 볼 수는 없다.
-- 
-- (** Even worse, this broken definition of security would allow _insecure_
--     functions, such as the following one whose public output is [si+1]: *)
-- 이 정의에는 더 큰 문제도 있다. 다음 함수처럼 공개 출력이 [si+1]인 _안전하지 않은_ 함수도
-- 허용한다.
-- 
-- Definition insecure_f (pi si : nat) : nat*nat := (si+1, pi+si*2).
-- 
-- (** This function's public output is _never equal_ to its secret
--     input, yet an attacker can easily compute one from the other by
--     just subtracting [1]. So the secret is entirely leaked, yet our
--     broken definition accepts this as secure: *)
-- 이 함수에서는 공개 출력과 비밀 입력이 _항상 다르다_. 그런데도 공격자는 공개 출력에서 [1]을
-- 빼기만 하면 비밀 입력을 그대로 알아낸다. 비밀이 통째로 드러나는데도 앞의 정의는 이 함수를
-- 안전하다고 판정한다.
-- 
-- Lemma broken_sec_def_accepts_insecure_f : broken_sec_def insecure_f.
-- Proof.
--   unfold broken_sec_def. intros pi si. induction si as [| si' IH].
--   - simpl. intros contra. discriminate contra.
--   - simpl in *. intro Hc. injection Hc as Hc. apply IH. apply Hc.
-- Qed.
-- 
-- (** This naive attempt at defining secure information flow by looking at how
--     inputs and outputs are related for a single execution of the
--     program was a complete failure. In fact, it is well known in the
--     formal security research community that secure information flow
--     _cannot_ be defined by looking at just one single program execution. *)
-- 프로그램을 한 번 실행한 뒤 그 입력과 출력의 관계만으로 안전한 정보 흐름을 정의하려던 시도는
-- 실패했다. 형식적 보안 연구에서는 실행 한 번만 살펴보는 것으로 안전한 정보 흐름을 정의할 수
-- _없다_는 사실이 잘 알려져 있다.
-- 
-- (* ################################################################# *)
-- (** * Noninterference for pure functions *)
-- * 순수 함수의 비간섭성
-- 
-- (** The simplest correct way to define secure information flow is a
--     property called _noninterference_ [Sabelfeld and Myers 2003] (in Bib.v),
--     which in its most standard form looks at _two_ program executions:
--     for two different secret inputs the public outputs should not change: *)
-- 안전한 정보 흐름을 올바르게 정의하는 가장 간단한 방법은 _비간섭성_이라는 성질을 쓰는 것이다([Sabelfeld and Myers 2003],
-- Bib.v 참고). 표준적인 정의는 프로그램 실행 _두 번_을 비교한다. 공개 입력이 같으면 서로 다른 비밀
-- 입력을 주어도 공개 출력이 같아야 한다.
-- 
-- Definition noninterferent {PI SI PO SO : Type} (f:PI->SI->PO*SO) :=
--   forall (pi:PI) (si1 si2:SI), fst (f pi si1) = fst (f pi si2).
-- 
-- (** This definition prevents changes in secret inputs from changing the
--     public outputs, so it prevents secret inputs from interfering with
--     public outputs in any way. At the same time it allows secret
--     inputs to influence secret outputs and also public inputs to
--     influence both public and secret outputs:
-- 이 정의에 따르면 비밀 입력을 바꾸어도 공개 출력은 달라지지 않는다. 비밀 입력이 공개 출력에
-- 영향을 줄 수 없다는 뜻이다. 한편 비밀 입력은 비밀 출력에 영향을 줄 수 있고, 공개 입력은 두 출력
-- 모두에 영향을 줄 수 있다.
-- 
--                                 ┌───╮
--                                 │ f │
--                            pi ─>┼───┼─> po
--                                 │╲  │
--                                 │ ╲ │
--                                 │  ╲│
--                            si ─>┼───┼─> so
--                                 └───╯
-- *)
-- 
-- (** The definition above states noninterference for arbitrary types
--     of inputs and outputs, so we can instantiate them to [nat] when
--     looking at our example functions above: *)
-- 비간섭성은 임의의 입출력 타입에 대해 정의했다. 앞의 예제 함수를 다룰 때는 이 타입들을 [nat]으로
-- 놓으면 된다.
-- 
-- Print secure_f. (* fun pi si : nat => (pi + 1, pi + si * 2) *)
-- 
-- Lemma noninterferent_secure_f : noninterferent secure_f.
-- Proof. unfold noninterferent, secure_f. simpl. reflexivity. Qed.
-- 
-- Print insecure_f. (* fun pi si : nat => (si + 1, pi + si * 2) *)
-- 
-- Lemma interferent_insecure_f : ~noninterferent insecure_f.
-- Proof.
--   (* WORKED IN CLASS *)
--   unfold noninterferent. simpl. intros contra.
--   specialize (contra 42 3 7). simpl in contra. discriminate contra.
-- Qed.
-- 
-- (** The [secure_f] function above is quite obviously noninterferent,
--     because the expression [pi+1] computing the public output doesn't
--     syntactically mention the secret input at all. Since
--     noninterference is a semantic property though (not a syntactic
--     one), functions where the expression computing the public output
--     does syntactically mention the secret input can still be
--     noninterferent. Here is a first example: *)
-- 앞의 [secure_f]가 비간섭성을 만족한다는 점은 식만 보아도 알 수 있다. 공개 출력을 계산하는 식
-- [pi+1]에는 비밀 입력이 아예 등장하지 않는다. 하지만 비간섭성은 함수의 동작에 관한 의미론적
-- 성질이다. 공개 출력을 계산하는 식에 비밀 입력이 등장해도 함수는 비간섭성을 만족할 수 있다. 첫
-- 번째 예를 살펴보자.
-- 
-- Definition less_obvious_f1 (pi si : nat) : nat*nat := (si * 0, pi+si).
-- 
-- (** This new function is noninterferent: since the public output is
--     the constant [0], it can't depend on [si], even if it syntactically
--     mentions it: *)
-- 이 함수도 비간섭성을 만족한다. 식에 [si]가 등장하지만 공개 출력은 언제나 상수 [0]이므로 [si]에
-- 따라 달라지지 않는다.
-- 
-- Lemma noninterferent_less_obvious_f1 : noninterferent less_obvious_f1.
-- Proof.
--   unfold noninterferent, less_obvious_f1. intros pi si1 si2. simpl.
--   rewrite <- mult_n_O. rewrite <- mult_n_O. reflexivity.
-- Qed.
-- 
-- 
-- 
-- 
-- (** Here is another example of a function that is noninterferent, even
--     if this is not syntactically obvious: *)
-- 식만으로 분명하게 드러나지 않아도 비간섭성을 만족하는 예가 하나 더 있다.
-- 
-- Definition less_obvious_f2 (pi si : nat) : nat*nat :=
--   (if si =? 1 then si*pi else pi, pi+si).
-- 
-- (** For proving this function noninterferent we first show that the
--     public output of this function is in fact always equal to just its
--     public input: *)
-- 이 함수의 비간섭성을 증명하려면 먼저 공개 출력이 언제나 공개 입력과 같다는 사실을 보인다.
-- 
-- Lemma po_equal_pi_f2 : forall si pi, (if si =? 1 then si*pi else pi) = pi.
-- Proof.
--   intros si pi. destruct (si =? 1) eqn:Eq.
--   - apply Nat.eqb_eq in Eq. rewrite Eq.
--     simpl. rewrite <- plus_n_O. reflexivity.
--   - reflexivity.
-- Qed.
-- 
-- Lemma noninterferent_less_obvious_f2 : noninterferent less_obvious_f2.
-- Proof.
--   unfold noninterferent, less_obvious_f2. intros pi si1 si2.
--   rewrite po_equal_pi_f2. rewrite po_equal_pi_f2. simpl. reflexivity.
-- Qed.
-- 
-- (** Branching on a secret is dangerous, since one can
--     easily leak the secret this way, even if both the [then] and the
--     [else] branches are public constants. For instance the following
--     function leaks whether [si] is zero or not, so it is not secure. *)
-- 비밀 입력에 따라 분기하면 두 분기 [then]과 [else]가 모두 공개 상수를 반환해도 비밀이 새어 나가기
-- 쉽다. 예를 들어 다음 함수의 출력을 보면 [si]가 0인지 알 수 있으므로 이 함수는 안전하지 않다.
-- 
-- Definition less_obvious_f3 (pi si : nat) : nat*nat :=
--   (if si =? 0 then 1 else 0, pi+si).
-- 
-- Lemma interferent_less_obvious_f3 : ~noninterferent less_obvious_f3.
-- Proof.
--   unfold noninterferent, less_obvious_f3. simpl. intros contra.
--   specialize (contra 42 0 10). simpl in contra. discriminate contra.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Noninterference Exercises *)
-- ** 비간섭성 연습문제
-- 
-- (** Let's practice with some "prove or disprove noninterference"
--     exercises, for which you are required to give constructive proofs,
--     i.e. the use of classical axioms like excluded middle is not allowed. *)
-- 각 함수가 비간섭성을 만족하는지 증명하거나 반증해 보자. 모든 답은 구성적으로 증명해야 하므로
-- 배중률과 같은 고전 논리의 공리는 사용할 수 없다.
-- 
-- (** **** Exercise: 1 star, standard (prove_or_disprove_obvious_f1) *)
-- **** 연습문제: 별 1개, 표준 (prove_or_disprove_obvious_f1)
-- Definition obvious_f1 (pi si : nat) : nat*nat := (0,0).
-- 
-- Lemma prove_or_disprove_obvious_f1 :
--   noninterferent obvious_f1 \/ ~noninterferent obvious_f1.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (prove_or_disprove_obvious_f2) *)
-- **** 연습문제: 별 1개, 표준 (prove_or_disprove_obvious_f2)
-- Definition obvious_f2 (pi si : nat) : nat*nat := (pi+(2*si),(2*pi)+si).
-- 
-- Lemma prove_or_disprove_obvious_f2 :
--   noninterferent obvious_f2 \/ ~noninterferent obvious_f2.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (prove_or_disprove_less_obvious_f4) *)
-- **** 연습문제: 별 2개, 표준 (prove_or_disprove_less_obvious_f4)
-- 
-- Definition less_obvious_f4 (pi si : nat) : nat*nat :=
--   (if si =? 0 then si * pi else pi, pi+si).
-- 
-- (** Is the [less_obvious_f4] function noninterferent or not? *)
-- 함수 [less_obvious_f4]는 비간섭성을 만족하는가?
-- 
-- Lemma prove_or_disprove_less_obvious_f4 :
--   noninterferent less_obvious_f4 \/ ~noninterferent less_obvious_f4.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (prove_or_disprove_less_obvious_f5) *)
-- **** 연습문제: 별 2개, 표준 (prove_or_disprove_less_obvious_f5)
-- 
-- Definition less_obvious_f5 (pi si : nat) : nat*nat :=
--   (if si =? 0 then si + pi else pi, pi+si).
-- 
-- (** Is the [less_obvious_f5] function noninterferent or not? *)
-- 함수 [less_obvious_f5]는 비간섭성을 만족하는가?
-- 
-- Lemma prove_or_disprove_less_obvious_f5 :
--   noninterferent less_obvious_f5 \/ ~noninterferent less_obvious_f5.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (prove_or_disprove_less_obvious_f6) *)
-- **** 연습문제: 별 2개, 표준 (prove_or_disprove_less_obvious_f6)
-- 
-- Definition less_obvious_f6 (pi si : nat): nat*nat :=
--   (if Nat.ltb si pi then 0 else pi, pi+si).
-- 
-- (** Is the [less_obvious_f6] function noninterferent or not? *)
-- 함수 [less_obvious_f6]는 비간섭성을 만족하는가?
-- 
-- Lemma prove_or_disprove_less_obvious_f6 :
--   noninterferent less_obvious_f6 \/ ~noninterferent less_obvious_f6.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, optional (prove_or_disprove_less_obvious_f7) *)
-- **** 연습문제: 별 3개, 표준, 선택 (prove_or_disprove_less_obvious_f7)
-- 
-- Definition less_obvious_f7 (pi si : nat): nat*nat :=
--   if si + pi =? 0 then (si,pi) else (pi,si).
-- 
-- Lemma prove_or_disprove_less_obvious_f7 :
--   noninterferent less_obvious_f7 \/ ~noninterferent less_obvious_f7.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (noninterferent_diff_si_same) *)
-- **** 연습문제: 별 2개, 표준 (noninterferent_diff_si_same)
-- 
-- (** Finally, consider the following alternative definition of
--     noninterference, which requires the two secret inputs to be
--     different. It more directly captures the original intuition that
--     _changing_ the secret input should not change the public output: *)
-- 마지막으로 두 비밀 입력이 서로 달라야 한다는 조건을 넣은 비간섭성 정의를 살펴보자. 비밀 입력을
-- _바꾸어도_ 공개 출력은 달라지지 않아야 한다는 직관이 더 직접적으로 드러난다.
-- 
-- Definition noninterferent_diff_si {PI SI PO SO : Type} (f:PI->SI->PO*SO) :=
--   forall (pi:PI) (si1 si2:SI), si1 <> si2 -> fst (f pi si1) = fst (f pi si2).
-- 
-- (** Prove that this definition of noninterference is equivalent to the
--     original one, at least on type [nat] (which supports decidable
--     equality; otherwise we would need excluded middle to prove this). *)
-- 적어도 타입 [nat]에서는 이 정의와 원래 정의가 동치임을 증명하라. 자연수는 두 값이 같은지 결정할
-- 수 있다. 그런 결정 절차가 없다면 이 증명에는 배중률이 필요하다.
-- 
-- Lemma noninterferent_diff_si_same : forall (f:nat->nat->nat*nat),
--   noninterferent_diff_si f <-> noninterferent f.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * A too-strong secrecy definition *)
-- * 지나치게 강한 기밀성 정의
-- 
-- (** In the definition of noninterference above we pass the same public
--     inputs to the two executions and this allows public outputs to
--     depend on public inputs. To convince ourselves of this, let's look
--     at the following overly strong definition of security: *)
-- 앞의 비간섭성 정의에서는 두 실행에 같은 공개 입력을 준다. 그래서 공개 출력이 공개 입력에
-- 의존해도 된다. 이 조건이 어떤 차이를 만드는지 보려면 다음과 같이 지나치게 강한 보안 정의를
-- 생각해 보자.
-- 
-- Definition too_strong_sec_def {PI SI PO SO : Type} (f:PI->SI->PO*SO) :=
--   forall (pi1 pi2:PI) (si1 si2:SI), fst (f pi1 si1) = fst (f pi2 si2).
-- 
-- (** This basically says that the public output of [f] can depend
--     neither on the public input nor on the secret input, so it has to
--     be constant, which is not the case for our [secure_f]. *)
-- 이 정의에 따르면 [f]의 공개 출력은 공개 입력과 비밀 입력 어느 쪽에도 의존할 수 없으므로 상수여야
-- 한다. 앞에서 본 [secure_f]는 이 조건을 만족하지 않는다.
-- 
-- Print secure_f. (* fun pi si : nat => (pi + 1, pi + si * 2) *)
-- 
-- Lemma secure_f_rejected_again : ~too_strong_sec_def secure_f.
-- Proof.
--   unfold too_strong_sec_def, secure_f. simpl. intros contra.
--   specialize (contra 0 1 0 0). discriminate contra.
-- Qed.
-- 
-- (* ################################################################# *)
-- (** * Noninterferent the same as being splittable *)
-- * 비간섭성과 함수 분할 가능성의 동치
-- 
-- (** Noninterference is still a very strong property, though. In
--     particular, [f] being noninterferent is equivalent to [f] being
--     splittable into two distinct functions: a public function that
--     doesn't get the secret input, and a secret function that does. *)
-- 그렇더라도 비간섭성은 상당히 강한 성질이다. 특히 [f]가 비간섭성을 만족한다는 것은 [f]를 두
-- 함수로 분할할 수 있다는 것과 동치다. 공개 함수는 비밀 입력을 받지 않고, 비밀 함수는 그 입력을
-- 받는다.
-- 
-- Definition splittable {PI SI PO SO : Type} (f:PI->SI->PO*SO) :=
--   exists (pf : PI -> PO) (sf : PI -> SI -> SO),
--     forall pi si , f pi si = (pf pi, sf pi si).
-- 
-- (** One of the equivalence directions is easy: *)
-- 동치의 한쪽 방향은 쉽게 증명할 수 있다.
-- 
-- Theorem splittable_noninterferent : forall PI SI PO SO : Type,
--   forall f : PI -> SI -> PO*SO, splittable f -> noninterferent f.
-- Proof.
--   unfold splittable, noninterferent.
--   intros PI SI PO SO f [pf [sf H]] pi si1 si2.
--   rewrite H. rewrite H. simpl. reflexivity.
-- Qed.
-- 
-- (** The other equivalence direction is more interesting: *)
-- 반대 방향의 증명이 더 흥미롭다.
-- 
-- Theorem noninterferent_splittable : forall PI SI PO SO : Type,
--   forall some_si : SI, (* we require SI to be an inhabited type! *)
-- 여기서는 SI에 속하는 값이 적어도 하나 필요하다.
--   forall f : PI -> SI -> PO*SO, noninterferent f -> splittable f.
-- Proof.
--   unfold splittable, noninterferent.
--   intros PI SI PO SO some_si f NI.
--   (* we construct pf and sf using f itself *)
-- f 자체를 이용해 pf와 sf를 만든다.
--   (* for pf we pass the SI inhabitant as a dummy secret value! *)
-- pf에는 SI의 원소 하나를 비밀 입력의 대역으로 넘긴다.
--   exists (fun pi => fst (f pi some_si)).
--   exists (fun pi si => snd (f pi si)).
--   (* we then use NI to change from dummy secret to real one *)
-- 그런 다음 NI를 사용해 대역 값을 실제 비밀 입력으로 바꾼다.
--   intros pi si. rewrite (NI _ _ si).
--   destruct (f pi si) as [po so]. reflexivity.
-- Qed.
-- 
-- (** This splittability result is also the key idea behind static
--     _program partitioning_ [Zdancewic et al 2002] (in Bib.v), where a
--     program is split so that its public part never even mentions
--     the secrets -- in contrast to secure multi-execution below,
--     which runs the unchanged program on dummy secret inputs. We
--     formalize a simple variant of program partitioning for Imp in
--     the "Program partitioning" section of [StaticIFC]. *)
-- 이 분할 가능성은 정적 _프로그램 분할_의 바탕이기도 하다([Zdancewic et al 2002], Bib.v 참고).
-- 프로그램을 나누어 공개 부분에는 비밀이 아예 등장하지 않게 한다. 아래에서 다룰 안전한 다중 실행은
-- 프로그램을 그대로 두고 대역 값을 비밀 입력으로 넘겨 실행한다. [StaticIFC]의 프로그램 분할
-- 절에서는 이 기법의 간단한 형태를 Imp에서 형식화한다.
-- 
-- (* ################################################################# *)
-- (** * Secure Multi-Execution (SME) *)
-- * 안전한 다중 실행(SME)
-- 
-- (** The previous proof also captures the key idea behind Secure
--     Multi-Execution (SME) [Devriese and Piessens 2010] (in Bib.v), an
--     enforcement mechanism that can make _any_ function
--     noninterferent. To achieve this SME runs the function twice, once
--     passing a dummy secret as input to obtain the public output, and
--     once using the real secret input to obtain the secret output. *)
-- 앞의 증명에는 안전한 다중 실행(SME)의 아이디어도 담겨 있다([Devriese and Piessens 2010], Bib.v
-- 참고). SME는 _어떤_ 함수라도 비간섭성을 만족하게 하는 기법이다. 함수를 두 번 실행해, 대역 값을
-- 비밀 입력으로 넣은 실행에서 공개 출력을 얻고 실제 비밀 입력을 넣은 실행에서 비밀 출력을 얻는다.
-- 
-- Definition sme {PI SI PO SO : Type} (some_si : SI)
--   (f:PI->SI->PO*SO) : PI->SI->PO*SO :=
--     fun pi si => (fst (f pi some_si), snd (f pi si)).
-- 
-- (** Functions protected by [sme] are guaranteed to satisfy noninterference: *)
-- [sme]로 보호한 함수는 항상 비간섭성을 만족한다.
-- 
-- Theorem noninterferent_sme :  forall PI SI PO SO : Type,
--   forall some_si : SI,
--   forall f : PI -> SI -> PO*SO,
--     noninterferent (sme some_si f).
-- Proof. intros PI SI PO SO some_si f pi si1 si2. simpl. reflexivity. Qed.
-- 
-- (** Moreover, if the function we pass to [sme] is already noninterferent,
--     then its behavior will not change; so we say that [sme] is a _transparent_
--     enforcement mechanism for noninterference: *)
-- [sme]에 넘긴 함수가 이미 비간섭성을 만족한다면 그 동작도 그대로 유지된다. 이런 의미에서 [sme]를
-- 비간섭성을 강제하는 _투명한_ 기법이라고 한다.
-- 
-- Theorem transparent_sme : forall PI SI PO SO : Type,
--   forall some_si : SI,
--   forall f : PI -> SI -> PO*SO,
--     noninterferent f -> forall pi si, f pi si = sme some_si f pi si.
-- Proof.
--   unfold noninterferent, sme. intros PI SI PO SP some_si f NI.
--   (* The rest is the same as [noninterferent_splittable] proof *)
-- 나머지는 [noninterferent_splittable]의 증명과 같다.
--   intros pi si. rewrite (NI _ _ si).
--   destruct (f pi si) as [po so]. reflexivity.
-- Qed.
-- 
-- (** It is interesting to look at what [sme] does for _interferent_ functions,
--     like [insecure_f], whose public output was its secret input plus [1]: *)
-- 공개 출력이 비밀 입력에 [1]을 더한 값이었던 [insecure_f]처럼 _간섭이 있는_ 함수에 [sme]를
-- 적용하면 어떻게 될까?
-- 
-- Print insecure_f. (* fun pi si : nat => (si + 1, pi + si * 2) *)
-- 
-- Example example1_sme_insecure_f: sme 0 insecure_f 0 0 = (1, 0).
-- Proof. reflexivity. Qed.
-- 
-- Example example2_sme_insecure_f: sme 0 insecure_f 0 1 = (1, 2).
-- Proof. reflexivity. Qed.
-- 
-- Example example3_sme_insecure_f: sme 0 insecure_f 1 1 = (1, 3).
-- Proof. reflexivity. Qed.
-- 
-- (** Now the public output of [sme insecure_f 0] is the dummy secret
--     [0] plus [1], so always the constant [1]. *)
-- 이제 [sme insecure_f 0]의 공개 출력은 대역 값 [0]에 [1]을 더한 값이므로 항상 상수 [1]이다.
-- 
-- Lemma constant_sme_insecure_f: forall pi si,
--   fst (sme 0 insecure_f pi si) = 1.
-- Proof. unfold sme, insecure_f. reflexivity. Qed.
-- 
-- (** This is a secure behavior, but it is different from that of the
--     original [insecure_f] function. So we are giving up some
--     correctness for security. There is no free lunch! *)
-- 이 동작은 안전하지만 원래 [insecure_f]가 내던 결과와는 다르다. 보안성을 얻는 대신 원래 계산
-- 결과의 일부를 포기한 셈이다.
-- 
-- (** Of course the public output of [sme] does not always become constant,
--     since some functions still use the public input. *)
-- 물론 공개 입력을 계속 사용하는 함수도 있으므로 [sme]를 적용한다고 해서 공개 출력이 언제나 상수가
-- 되는 것은 아니다.
-- 
-- Definition another_insecure_f (pi si : nat) := (pi+si, pi+si).
-- 
-- Lemma sme_another_insecure_f : forall pi si,
--   sme 0 (another_insecure_f) pi si = (pi,pi+si).
-- Proof. unfold sme, another_insecure_f.
--   intros pi si. simpl. rewrite <- plus_n_O. reflexivity. Qed.
-- 
-- (** **** Exercise: 1 star, standard (sme_another_insecure_f2) *)
-- **** 연습문제: 별 1개, 표준 (sme_another_insecure_f2)
-- Definition another_insecure_f2 (pi si : nat) : nat*nat :=
--   (if si =? 0 then 2*pi else pi, pi+si).
-- 
-- Lemma sme_another_insecure_f2 : forall pi si,
--     sme 0 (another_insecure_f2) pi si = (2*pi, pi+si).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (sme_another_insecure_f3) *)
-- **** 연습문제: 별 2개, 표준 (sme_another_insecure_f3)
-- Definition another_insecure_f3 (pi si : nat) : nat*nat :=
--   (if si =? pi then si * pi else pi, pi+si).
-- 
-- Lemma sme_another_insecure_f3 : forall pi si,
--     sme 0 (another_insecure_f3) pi si = (pi, pi+si).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (sme_correct_so)
-- **** 연습문제: 별 1개, 표준 (sme_correct_so)
-- 
--     While the public output of [sme] can be incorrect,
--     the secret output of [sme] is obviously always correct: *)
-- [sme]의 공개 출력은 원래 함수와 다를 수 있다. 반면 [sme]의 비밀 출력은 언제나 원래 함수의 비밀
-- 출력과 일치한다.
-- Lemma sme_correct_so : forall PI SI PO SO : Type,
--   forall some_si : SI,
--   forall f : PI -> SI -> PO*SO,
--   forall pi si, snd (f pi si) = snd (sme some_si f pi si).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Beyond giving up on correctness for the public outputs of insecure functions,
--     the other downside of SME is that we have to run the function
--     twice for our two security levels, public and secret. In general,
--     we need to run the program as many times as we have security
--     levels, which can be a large number (e.g., exponential if we take our
--     security levels to be sets of users). This is inefficient! *)
-- SME의 단점은 안전하지 않은 함수의 공개 출력이 달라진다는 것만이 아니다. 공개와 비밀이라는 두
-- 보안 수준을 다루기 위해 함수를 두 번 실행해야 한다. 일반적으로 보안 수준의 수만큼 프로그램을
-- 실행해야 하는데, 이 수는 매우 클 수 있다. 예를 들어 사용자의 부분집합 하나하나를 보안 수준으로
-- 삼으면 사용자 수에 따라 실행 횟수가 지수적으로 늘어난다.
-- 
-- (** Other information-flow control mechanisms overcome these downsides,
--     but have their own pros and cons, for instance:
-- 이런 단점을 보완하는 다른 정보 흐름 제어 기법에도 각각 장단점이 있다.
--         - _Information-flow type systems_ ([StaticIFC]) do not
--           introduce any runtime overhead, but use static
--           overapproximations that reject some secure programs.
-- - _정보 흐름 타입 시스템_([StaticIFC])은 실행 시간에 비용을 추가하지 않는다. 다만 정적 분석에서
-- 가능한 동작의 범위를 실제보다 넓게 잡기 때문에 안전한 프로그램도 일부 거부한다.
--         - _Relational Hoare Logic_ is static and precise, but requires
--           nontrivial manual proofs for each individual program.
-- - _관계적 호어 논리_는 정적이면서도 정밀하지만 프로그램마다 상당한 노력을 들여 직접 증명해야
-- 한다.
--         - _Dynamic information-flow control_ (a secure variant of dynamic
--           taint tracking) is generally more efficient than SME, but
--           uses dynamic overapproximations that unnecessarily change
--           some program behavior to prevent leaks, for instance forcefully
--           terminating even some secure programs (which is not transparent).
-- - _동적 정보 흐름 제어_는 동적 오염 추적을 안전하게 만든 방식으로, 대체로 SME보다 효율적이다.
-- 다만 실행 중에도 유출 가능성을 실제보다 넓게 잡기 때문에 일부 프로그램의 동작을 불필요하게
-- 바꾼다. 예를 들어 안전한 프로그램을 강제로 종료하기도 하므로 투명성을 만족하지 않는다.
-- 
--     Again, there is no free lunch! *)
-- 이번에도 모든 장점을 한꺼번에 얻을 수는 없다.
-- 
-- From Stdlib Require Import Lia.
-- From SECF Require Import Maps.
-- From SECF Require Import Imp.
-- 
-- (* ################################################################# *)
-- (** * Noninterference for state transformers *)
-- * 상태 변환기의 비간섭성
-- 
-- (** The noninterference formalization above can be adapted to Rocq
--     functions that transform states to states (of type
--     [state->state]), where we label each variable as either public or
--     secret using a _label map_. *)
-- 앞에서 형식화한 비간섭성을 상태에서 상태로 가는 Rocq 함수, 즉 [state->state] 타입의 함수에도
-- 적용할 수 있다. 이때 각 변수가 공개인지 비밀인지는 _라벨 맵_으로 지정한다.
-- 
-- Print state. (* state = total_map nat = string -> nat *)
-- 
-- Inductive label : Type :=
--   | public
--   | secret.
-- 
-- Definition label_map := total_map label. (* = string -> label *)
-- 
-- (** Equality of labels is decidable, and we introduce the usual [=?]
--     notation for the corresponding boolean equality test: *)
-- 라벨 두 개가 같은지는 결정할 수 있다. 이 불리언 동등성 검사에도 익숙한 [=?] 표기법을 사용한다.
-- 
-- Definition label_eqb (l1 l2 : label) : bool :=
--   match l1, l2 with
--   | public, public | secret, secret => true
--   | _, _ => false
--   end.
-- 
-- Declare Scope label_scope.
-- Infix "=?" := label_eqb : label_scope.
-- Delimit Scope label_scope with label.
-- Open Scope label_scope.
-- 
-- Lemma label_eqb_refl : forall {l : label}, (l =? l) = true.
-- Proof. intros [|]; reflexivity. Qed.
-- 
-- Lemma label_eqb_eq : forall {l1 l2 : label},
--   (l1 =? l2) = true <-> l1 = l2.
-- Proof.
--   intros [|] [|]; split; intros H; try reflexivity; discriminate H.
-- Qed.
-- 
-- Lemma label_eqb_spec : forall l1 l2 : label,
--   reflect (l1 = l2) (l1 =? l2).
-- Proof.
--   intros [|] [|]; constructor; (reflexivity || discriminate).
-- Qed.
-- 
-- Lemma label_eqb_neq : forall {l1 l2 : label},
--   (l1 =? l2) = false <-> l1 <> l2.
-- Proof.
--   intros l1 l2. destruct (label_eqb_spec l1 l2) as [Heq | Hneq].
--   - split.
--     + intros H. discriminate H.
--     + intros H. exfalso. apply H. apply Heq.
--   - split.
--     + intros _. apply Hneq.
--     + intros _. reflexivity.
-- Qed.
-- 
-- (** As opposed to the state, which the transformer changes, the label
--     of the variables is fixed. *)
-- 변환기는 상태를 바꾸지만 각 변수에 붙은 라벨은 고정되어 있다.
-- 
-- (** A noninterference attacker can only observe the final values of
--     variables our label map ([L]) considers public ([L x = public]),
--     not of secret ones ([L x = secret]). We formalize this as a notion
--     of _publicly equivalent states_ that agree on the values of all
--     public variables: *)
-- 비간섭성의 공격자 모델에서는 라벨 맵 [L]이 공개로 분류한 변수([L x = public])의 최종값만 관찰할
-- 수 있다. 비밀 변수([L x = secret])의 값은 관찰할 수 없다. 그래서 모든 공개 변수의 값이 일치하는
-- 두 상태를 _공개 관점에서 동치인 상태_로 정의한다.
-- 
-- Definition pub_equiv (L : label_map) (s1 s2 : state) :=
--   forall x:string, L x = public -> s1 x = s2 x.
-- 
-- (** [pub_equiv L] is an equivalence relation on states -- reflexive,
--     symmetric, and transitive. *)
-- [pub_equiv L]은 상태 사이의 동치 관계이므로 반사성·대칭성·추이성을 만족한다.
-- 
-- Lemma pub_equiv_refl : forall (L:label_map) (s:state),
--   pub_equiv L s s.
-- Proof. intros L s x Hx. reflexivity. Qed.
-- 
-- Lemma pub_equiv_sym : forall (L:label_map) (s1 s2:state),
--   pub_equiv L s1 s2 ->
--   pub_equiv L s2 s1.
-- Proof. unfold pub_equiv. intros L s1 s2 H x Px. rewrite H; auto. Qed.
-- 
-- Lemma pub_equiv_trans : forall (L:label_map) (s1 s2 s3:state),
--   pub_equiv L s1 s2 ->
--   pub_equiv L s2 s3 ->
--   pub_equiv L s1 s3.
-- Proof. unfold pub_equiv. intros L s1 s2 s3 H12 H23 x Px.
--        rewrite H12; try rewrite H23; auto. Qed.
-- 
-- (** This makes this noninterference definition symmetric, since we can
--     use [pub_equiv] both for the initial states (i.e., inputs) and for
--     the final states (i.e., outputs): *)
-- 초기 상태, 곧 입력과 최종 상태, 곧 출력에 같은 [pub_equiv] 관계를 쓸 수 있으므로 비간섭성 정의의
-- 양쪽이 대칭을 이룬다.
-- 
-- Definition noninterferent_state L (f : state -> state) :=
--   forall s1 s2, pub_equiv L s1 s2 -> pub_equiv L (f s1) (f s2).
-- 
-- (** Formally, a state transformer [f] is _noninterferent_
--     whenever it maps any two publicly equivalent initial states [s1]
--     and [s2] to publicly equivalent final states [f s1] and [f s2]. *)
-- 형식적으로는 공개 관점에서 동치인 임의의 초기 상태 [s1]과 [s2]를 변환했을 때, 최종 상태 [f s1]과
-- [f s2] 역시 공개 관점에서 동치이면 상태 변환기 [f]가 _비간섭성_을 만족한다고 한다.
-- 
-- (** Intuitively, this ensures that the values of the public variables
--     in the final state can only depend on the value of public
--     variables in the initial state, and do not depend on the initial
--     value of secret variables. In particular, changing the value of
--     the secret variables in the initial state (as allowed by
--     [pub_equiv L s1 s2]), should lead to no change in the final value
--     of the public variables (as required by [pub_equiv L s1' s2']). *)
-- 이 조건은 공개 변수의 최종값이 공개 변수의 초기값에만 의존하고 비밀 변수의 초기값에는 의존하지
-- 않는다는 뜻이다. [pub_equiv L s1 s2]는 비밀 변수의 초기값이 달라도 된다고 허용한다. 그래도
-- [pub_equiv L s1' s2']가 요구하듯 공개 변수의 최종값은 달라지지 않아야 한다.
-- 
-- (** As a first example, the identity state transformer is noninterferent: *)
-- 첫 번째 예로, 상태를 그대로 돌려주는 항등 변환기는 비간섭성을 만족한다.
-- 
-- Definition tid (s:state) : state := s.
-- 
-- Lemma noninterferent_tid : forall L : label_map,
--   noninterferent_state L tid.
-- Proof.
--   unfold noninterferent_state. intros L s1 s2 PEq.
--   unfold tid. apply PEq.
-- Qed.
-- 
-- (** Another simple example, the transformer that assigns the constant
--     [c] to the public variable [X] is also noninterferent: *)
-- 공개 변수 [X]에 상수 [c]를 대입하는 변환기도 비간섭성을 만족한다.
-- 
-- Definition tconstX c (s:state) : state := (X !-> c; s).
-- 
-- (** This is just syntactic sugar defined in [Maps] for
--     [t_update s X c]. *)
-- 이 표기는 [Maps]에서 [t_update s X c]를 간단히 쓰기 위해 정의한 것이다.
-- 
-- (** In this and the further examples we will consider a fixed variable
--     assignment [LXP], in which [X] is the only public variable, and
--     all other variables are secret. *)
-- 이 예와 이어지는 예에서는 변수의 라벨을 [LXP]로 고정한다. [X]만 공개 변수이고 나머지 변수는 모두
-- 비밀이다.
-- 
-- Definition LXP : label_map := (X !-> public; __ !-> secret).
-- 
-- (** For proving [tconstX] noninterferent with respect to the
--     [LXP] variable mapping we first prove a lemma specific to [LXP]: *)
-- [tconstX]가 라벨 맵 [LXP]에 대해 비간섭성을 만족함을 보이기 전에 [LXP]에 관한 보조정리 하나를
-- 증명하자.
-- 
-- Lemma LXP_public : forall x, LXP x = public -> x = X.
-- Proof.
--   unfold LXP. intros x Hx.
--   destruct (String.eqb_spec x X).
--   - subst. reflexivity.
--   - rewrite t_update_neq in Hx.
--     + rewrite t_apply_empty in Hx. discriminate.
--     + intro contra. subst. contradiction.
-- Qed.
-- 
-- (** In the proof above we are using the [t_update_neq] and
--     [t_apply_empty] lemmas from [Maps]. We also used lemma
--     [String.eqb_spec] to do case analysis on whether the [x] is
--     equal to [X]. For more details on how this works, please check
--     out the explanations about the [reflect] inductive predicate in
--     the [IndProp] chapter from Logical Foundations.
-- 위 증명에서는 [Maps]의 보조정리 [t_update_neq]와 [t_apply_empty]를 썼다. [x]와 [X]가 같은지에
-- 따라 경우를 나눌 때는 [String.eqb_spec]을 사용했다. 이 방식이 어떻게 동작하는지는 『논리적
-- 기초』 [IndProp] 장에서 귀납적 술어 [reflect]를 설명한 부분을 참고하라.
-- 
--     Now back to our noninterference proof for [tconstX]: *)
-- 이제 [tconstX]의 비간섭성 증명으로 돌아가자.
-- 
-- Lemma noninterferent_tconstX : forall c,
--     noninterferent_state LXP (tconstX c).
-- Proof.
--   unfold noninterferent_state, tconstX. intros c s1 s2 _PEq.
--   unfold pub_equiv. intros x Px. apply LXP_public in Px. subst.
--   repeat rewrite t_update_eq. reflexivity.
-- Qed.
-- 
-- (** **** Exercise: 2 stars, standard (noninterferent_tincX) *)
-- **** 연습문제: 별 2개, 표준 (noninterferent_tincX)
-- 
-- (** Prove that the transformer incrementing [X] is
--     noninterferent, using the [pub_equiv] hypothesis: *)
-- [pub_equiv] 가설을 이용해 [X]를 1 증가시키는 변환기가 비간섭성을 만족함을 증명하라.
-- 
-- Definition tincX (s:state) : state := (X !-> s X + 1; s).
-- 
-- Lemma noninterferent_tincX : noninterferent_state LXP tincX.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (noninterferent_tincY) *)
-- **** 연습문제: 별 2개, 표준 (noninterferent_tincY)
-- 
-- (** Prove that the transformer incrementing [Y] is also noninterferent,
--     since the value of the public variable [X] is unaffected: *)
-- [Y]를 1 증가시키면 공개 변수 [X]의 값은 그대로다. 이를 이용해 이 변환기도 비간섭성을 만족함을
-- 증명하라.
-- 
-- Definition tincY (s:state) : state := (Y !-> s Y + 1; s).
-- 
-- Lemma noninterferent_tincY : noninterferent_state LXP tincY.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** The transformer copying the secret in [Y] to public variable [X]
--     is insecure: *)
-- [Y]의 비밀값을 공개 변수 [X]에 복사하는 변환기는 안전하지 않다.
-- 
-- Definition tYtoX (s:state) : state := (X !-> s Y; s).
-- 
-- (** We prove a trivial lemma to be used in the proof below: *)
-- 아래 증명에 사용할 간단한 보조정리부터 증명하자.
-- Lemma LXPX : LXP X = public.
-- Proof. reflexivity. Qed.
-- 
-- Lemma interferent_YtoX : ~noninterferent_state LXP tYtoX.
-- Proof.
--   unfold noninterferent_state, tYtoX. intros Hc.
--   (* We choose two states that differ in secret variable [Y] *)
-- 비밀 변수 [Y]의 값이 서로 다른 두 상태를 고른다.
--   set (s1 := Y !-> 0; __ !-> 0).
--   set (s2 := Y !-> 1; __ !-> 0).
--   (* These two states are equivalent wrt [LXP]
--      so we can instantiate [Hc] with them *)
-- 두 상태는 [LXP]에 대해 동치이므로 [Hc]에 대입할 수 있다.
--   assert (Peq: pub_equiv LXP s1 s2).
--   { clear Hc. intros x H. apply LXP_public in H. subst. reflexivity. }
--   specialize (Hc s1 s2 Peq). unfold pub_equiv in Hc.
--   specialize (Hc X LXPX). repeat rewrite t_update_eq in Hc.
--   (* We obtained [Hc : s1 Y = s2 Y], but that is a contradiction *)
-- 이렇게 얻은 [Hc : s1 Y = s2 Y]는 두 상태를 고른 조건과 모순이다.
--   unfold s1, s2, t_update in Hc. simpl in Hc. discriminate Hc.
-- Qed.
-- 
-- (** The [set] tactic in the proof above allows us to give names
--     to complex expressions, making proofs more readable and
--     manageable. It's particularly useful when constructing concrete
--     counterexamples where one needs to work with specific values. *)
-- 위 증명에 쓴 [set] 전술은 복잡한 식에 이름을 붙여 증명을 읽고 다루기 쉽게 해 준다. 특히 특정
-- 값을 골라 구체적인 반례를 만들 때 편리하다.
-- 
-- (** **** Exercise: 3 stars, standard (interferent_tXtimesYtoX)
-- **** 연습문제: 별 3개, 표준 (interferent_tXtimesYtoX)
-- 
--     Prove that multiplying [X] and [Y] and storing the result in [X]
--     is also insecure, since [Y] is secret: *)
-- [X]와 [Y]를 곱해 그 결과를 [X]에 저장하는 변환기도 안전하지 않음을 증명하라. [Y]가 비밀 변수라는
-- 점에 주목하라.
-- 
-- Definition tXtimesYtoX (s:state) : state := (X !-> s X * s Y; s).
-- 
-- Lemma interferent_tXtimesYtoX : ~noninterferent_state LXP tXtimesYtoX.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- 
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Relating current and previous noninterference definitions *)
-- *** 두 비간섭성 정의의 관계
-- 
-- (** Our [noninterferent_state] definition works for [state->state] functions. *)
-- 지금 정의한 [noninterferent_state]는 [state->state] 타입의 함수에 적용한다.
-- 
-- Print noninterferent_state.
-- (* fun (L : label_map) (f : state -> state) =>
--    forall s1 s2 : state, pub_equiv L s1 s2 -> pub_equiv L (f s1) (f s2) *)
-- 
-- (** In contrast, our original [noninterferent] definition was for
--     functions on pairs: *)
-- 처음에 정의한 [noninterferent]는 두 입력을 받아 순서쌍을 반환하는 함수를 다루었다.
-- 
-- Print noninterferent.
-- (* fun {PI SI PO SO : Type} (f : PI -> SI -> PO * SO) =>
--    forall (pi : PI) (si1 si2 : SI), fst (f pi si1) = fst (f pi si2) *)
-- 
-- (** We can prove an equivalence between [noninterferent_state]
--     and our original [noninterferent] definition. For this we need to
--     split and merge states. We also need a few helper lemmas. *)
-- [noninterferent_state]와 원래 정의 [noninterferent]가 동치임을 증명할 수 있다. 이를 위해 상태를
-- 분리하고 병합하는 함수와 몇 가지 보조정리가 필요하다.
-- 
-- (** The way we define [split_state] and [merge_state] is a good
--     example of programming with higher-order functions, and there's
--     more of this in the [Maps] chapter of Logical Foundations.
-- [split_state]와 [merge_state]를 정의하는 방식은 고차 함수로 프로그램을 작성하는 좋은 예다.
-- 『논리적 기초』의 [Maps] 장에서 비슷한 예를 더 살펴볼 수 있다.
-- 
--     The [split_state] function takes a state [s] and zeroes out the variables
--     [x] for which [L x] is different from an argument label [l]. So
--     [split_state s L public] keeps the public variables, and zeroes out the
--     secret ones. Dually, [split_state s L secret] keeps the secret variables,
--     and zeroes out the public ones.  *)
-- [split_state]는 상태 [s]에서 [L x]가 인자로 받은 라벨 [l]과 다른 변수 [x]의 값을 0으로 바꾼다.
-- 따라서 [split_state s L public]은 공개 변수만 그대로 두고 비밀 변수는 0으로 만든다. 반대로
-- [split_state s L secret]은 비밀 변수만 그대로 두고 공개 변수를 0으로 만든다.
-- 
-- Definition split_state (s:state) (L:label_map) (l:label) : state :=
--   fun x : string => if L x =? l then s x else 0.
-- 
-- (** The [merge_state] function takes in two states [ps] and [ss]
--     and produces a new state that contains the public variables from
--     [ps] and the secret variables from [ss]. *)
-- [merge_state]는 두 상태 [ps]와 [ss]를 받아 새 상태를 만든다. 공개 변수의 값은 [ps]에서 가져오고
-- 비밀 변수의 값은 [ss]에서 가져온다.
-- 
-- Definition merge_states (ps ss:state) (L:label_map) : state :=
--   fun x : string => if L x =? public then ps x else ss x.
-- 
-- (** Using [merge_states] and [split_state] we can convert state
--     transformers working on merged states into functions working on
--     split states (which we will use to instantiate the original
--     [noninterferent] definition): *)
-- [merge_states]와 [split_state]를 사용하면 병합된 상태를 다루는 상태 변환기를 분리된 상태를
-- 다루는 함수로 바꿀 수 있다. 이렇게 얻은 함수에 원래 정의 [noninterferent]를 적용할 것이다.
-- 
-- Definition split_state_fun (L : label_map) (mf : state -> state) :=
--   fun ps ss : state =>
--     let ms := mf (merge_states ps ss L) in
--     (split_state ms L public, split_state ms L secret).
-- 
-- (** The technical development needed for the equivalence proof between
--     [noninterferent_state] and our original [noninterferent]
--     definition is not that interesting though, and one can skip
--     directly to the [noninterferent_state_ni] statement on first read. *)
-- [noninterferent_state]와 원래 정의 [noninterferent]의 동치를 보이기 위한 준비 과정은 다소
-- 기계적이다. 처음 읽을 때는 [noninterferent_state_ni]의 명제로 바로 넘어가도 된다.
-- 
-- Definition pub_equiv_split (L : label_map) (s1 s2 : state) :=
--   forall x:string, (split_state s1 L public) x = (split_state s2 L public) x.
-- 
-- Theorem pub_equiv_split_iff : forall L s1 s2,
--   pub_equiv L s1 s2 <-> pub_equiv_split L s1 s2.
-- Proof.
--   unfold pub_equiv, pub_equiv_split, split_state. intros. split.
--   - intros H x. destruct (label_eqb_spec (L x) public).
--     + apply H. apply e.
--     + reflexivity.
--   - intros H x. specialize (H x).
--     destruct (label_eqb_spec (L x) public).
--     + intros _. apply H.
--     + contradiction.
-- Qed.
-- 
-- Theorem pub_equiv_merge_states : forall L ps ss1 ss2,
--   pub_equiv L (merge_states ps ss1 L) (merge_states ps ss2 L).
-- Proof.
--   unfold pub_equiv, merge_states. intros L ps ss1 ss2 x Hx.
--   rewrite Hx. reflexivity.
-- Qed.
-- 
-- From Stdlib Require Import FunctionalExtensionality.
-- 
-- Theorem merge_states_split_state : forall s L,
--   merge_states (split_state s L public) (split_state s L secret) L = s.
-- Proof.
--   unfold merge_states, split_state. intros s L.
--   apply functional_extensionality. intro x.
--   destruct (L x) eqn:Heq; reflexivity.
-- Qed.
-- 
-- (** Now we can finally state our equivalence theorem between
--     [noninterferent_state] and [noninterferent]: *)
-- 이제 [noninterferent_state]와 [noninterferent]가 동치라고 말하는 정리를 쓸 수 있다.
-- 
-- Theorem noninterferent_state_ni : forall L f,
--   noninterferent_state L f <->
--   noninterferent (split_state_fun L f).
-- Proof.
--   unfold noninterferent_state, noninterferent, split_state_fun.
--   intros L f. split.
--   - intros H ps ss1 ss2. simpl.
--     assert (H' : pub_equiv L (merge_states ps ss1 L)
--                              (merge_states ps ss2 L)).
--       { apply pub_equiv_merge_states. }
--     apply H in H'. rewrite pub_equiv_split_iff in H'.
--     unfold pub_equiv_split in H'.
--     apply functional_extensionality. apply H'.
--   - intros H s1 s2 Hequiv. simpl in H.
--     rewrite pub_equiv_split_iff in *. unfold pub_equiv_split in *.
--     intro x.
--     specialize (H (split_state s1 L public)
--                   (split_state s1 L secret)
--                   (split_state s2 L secret)).
--     rewrite merge_states_split_state in H.
--     apply functional_extensionality in Hequiv. rewrite Hequiv in H.
--     rewrite merge_states_split_state in H.
--     rewrite H. reflexivity.
-- Qed.
-- 
-- (* ################################################################# *)
-- (** * Secure Multi-Execution for state transformers *)
-- * 상태 변환기의 안전한 다중 실행
-- 
-- (** We can use the [split_state] and [merge_states] functions above to
--     also define SME for state transformers. We call the [split_state]
--     below to zero out all secret variables before calling [f] the first
--     time to obtain the final value of the public variables. *)
-- 앞에서 정의한 [split_state]와 [merge_states]를 사용하면 상태 변환기에도 SME를 적용할 수 있다.
-- 공개 변수의 최종값은 [f]를 처음 실행할 때 얻는다. 이 실행에 앞서 [split_state]로 모든 비밀
-- 변수의 값을 0으로 바꾼다.
-- 
-- Definition sme_state (f : state -> state) (L:label_map) :=
--   fun s => merge_states (f (split_state s L public)) (f s) L.
-- 
-- (** We will see examples of this below, but for now we prove the
--     same two theorems for [sme_state] as for [sme]; first noninterference: *)
-- 구체적인 예는 아래에서 살펴보고, 먼저 [sme]에 대해 보였던 두 정리를 [sme_state]에 대해서도
-- 증명하자. 첫 번째는 비간섭성이다.
-- 
-- Theorem noninterferent_sme_state : forall L f,
--   noninterferent_state L (sme_state f L).
-- Proof.
--   unfold noninterferent_state, sme_state.
--   intros L f s1 s2 Hequiv.
--   rewrite pub_equiv_split_iff in Hequiv.
--   unfold pub_equiv_split in Hequiv.
--   apply functional_extensionality in Hequiv. rewrite Hequiv.
--   apply pub_equiv_merge_states.
-- Qed.
-- 
-- (** Then for transparency we first need a few extra lemmas:  *)
-- 두 번째 성질인 투명성을 증명하려면 보조정리가 몇 개 더 필요하다.
-- 
-- Lemma pub_equiv_split_state : forall (L:label_map) s,
--   pub_equiv L (split_state s L public) s.
-- Proof.
--   unfold pub_equiv, split_state.
--   intros L s x Hx. destruct (label_eqb_spec (L x) public).
--   - reflexivity.
--   - contradiction.
-- Qed.
-- 
-- Lemma merge_state_pub_equiv : forall L ss ps,
--   pub_equiv L ps ss ->
--   merge_states ps ss L = ss.
-- Proof.
--   unfold pub_equiv, merge_states.
--   intros L ss ps H. apply functional_extensionality.
--   intros x. destruct (L x) eqn:Heq.
--   - rewrite H.
--     + reflexivity.
--     + assumption.
--   - reflexivity.
-- Qed.
-- 
-- Theorem transparent_sme_state : forall f L,
--   noninterferent_state L f -> forall s, f s = sme_state f L s.
-- Proof.
--   intros f L Hni s. unfold sme_state.
--   symmetry. apply merge_state_pub_equiv.
--   apply Hni. apply pub_equiv_split_state.
-- Qed.
-- 
-- (** Before turning to concrete [sme_state] examples we prove some
--     more lemmas that allow us to reason at a higher level, without
--     unfolding [merge_states] and [split_state] by hand everywhere.
-- [sme_state]의 예를 살펴보기 전에 보조정리를 몇 개 더 증명하자. 이 정리들을 사용하면 매번
-- [merge_states]와 [split_state]의 정의를 직접 펼치지 않고도 추론할 수 있다.
-- 
--     The first two characterize [split_state _ _ public]: it keeps the
--     public variables unchanged and zeroes out the secret ones. *)
-- 처음 두 정리는 [split_state _ _ public]의 동작을 설명한다. 공개 변수는 그대로 두고 비밀 변수의
-- 값은 0으로 만든다.
-- 
-- Lemma split_state_public_id : forall s L x,
--   L x = public -> split_state s L public x = s x.
-- Proof. intros s L x H. unfold split_state. rewrite H. reflexivity. Qed.
-- 
-- Lemma split_state_secret_zero : forall s L x,
--   L x = secret -> split_state s L public x = 0.
-- Proof. intros s L x H. unfold split_state. rewrite H. reflexivity. Qed.
-- 
-- (** The next two lemmas spell out the interaction between
--     [merge_states] and updates to public variables. Recall that a
--     merge takes its public variables from the first argument and its
--     secret variables from the second.  So updating a _public_ variable
--     [x] on the first argument survives the merge ... *)
-- 다음 두 보조정리는 공개 변수를 갱신하면 [merge_states]의 결과가 어떻게 달라지는지 보여 준다.
-- 병합할 때 공개 변수는 첫 번째 인자에서, 비밀 변수는 두 번째 인자에서 가져온다. 따라서 첫 번째
-- 인자의 _공개_ 변수 [x]를 갱신하면 그 값은 병합한 뒤에도 남는다.
-- 
-- Lemma merge_states_update_pub_fst : forall (L:label_map) x v s1 s2,
--   L x = public ->
--   merge_states (x !-> v; s1) s2 L = (x !-> v; merge_states s1 s2 L).
-- Proof.
--   intros L x v s1 s2 Hx. apply functional_extensionality. intros y.
--   unfold merge_states. destruct (String.eqb_spec x y).
--   - subst y. rewrite Hx. repeat rewrite t_update_eq. reflexivity.
--   - repeat rewrite t_update_neq; try assumption. reflexivity.
-- Qed.
-- 
-- (** ... while updating a public variable [x] on the second argument is
--     a no-op, since the merge never reads public variables from there. *)
-- 반대로 두 번째 인자의 공개 변수 [x]를 갱신해도 병합 결과에는 영향이 없다. 공개 변수의 값은
-- 여기서 읽지 않기 때문이다.
-- 
-- Lemma merge_states_update_pub_snd : forall (L:label_map) x v s1 s2,
--   L x = public ->
--   merge_states s1 (x !-> v; s2) L = merge_states s1 s2 L.
-- Proof.
--   intros L x v s1 s2 Hx. apply functional_extensionality. intros y.
--   unfold merge_states. destruct (String.eqb_spec x y).
--   - subst y. rewrite Hx. reflexivity.
--   - rewrite t_update_neq; try assumption. reflexivity.
-- Qed.
-- 
-- (** Dually, updating a _secret_ variable [x] on the first argument is a
--     no-op (the merge reads public variables from the first argument,
--     not secret ones) ... *)
-- 첫 번째 인자의 _비밀_ 변수 [x]를 갱신해도 마찬가지다. 첫 번째 인자에서 가져오는 값은 공개
-- 변수뿐이다.
-- 
-- Lemma merge_states_update_sec_fst : forall (L:label_map) x v s1 s2,
--   L x = secret ->
--   merge_states (x !-> v; s1) s2 L = merge_states s1 s2 L.
-- Proof.
--   intros L x v s1 s2 Hx. apply functional_extensionality. intros y.
--   unfold merge_states. destruct (String.eqb_spec x y).
--   - subst y. rewrite Hx. reflexivity.
--   - rewrite t_update_neq; try assumption. reflexivity.
-- Qed.
-- 
-- (** ... while updating a secret variable [x] on the second argument
--     survives the merge. *)
-- 두 번째 인자의 비밀 변수 [x]를 갱신하면 그 값은 병합 결과에 남는다.
-- 
-- Lemma merge_states_update_sec_snd : forall (L:label_map) x v s1 s2,
--   L x = secret ->
--   merge_states s1 (x !-> v; s2) L = (x !-> v; merge_states s1 s2 L).
-- Proof.
--   intros L x v s1 s2 Hx. apply functional_extensionality. intros y.
--   unfold merge_states. destruct (String.eqb_spec x y).
--   - subst y. rewrite Hx. repeat rewrite t_update_eq. reflexivity.
--   - (repeat rewrite t_update_neq); try assumption. reflexivity.
-- Qed.
-- 
-- (** Combining the previous lemmas, we get what happens when _both_ runs
--     update the same variable [x] (with possibly different values), which
--     is the situation that arises in practice.  For a public [x] the merge
--     keeps the first argument's value... *)
-- 앞의 정리들을 조합하면 실제로 자주 만나는 경우도 다룰 수 있다. 두 실행 _모두_ 같은 변수 [x]를
-- 갱신하지만 대입하는 값은 서로 다를 수 있다. [x]가 공개 변수이면 병합 결과에는 첫 번째 인자의
-- 값이 남는다.
-- 
-- Lemma merge_states_update_pub : forall (L:label_map) x v1 v2 s1 s2,
--   L x = public ->
--   merge_states (x !-> v1; s1) (x !-> v2; s2) L
--     = (x !-> v1; merge_states s1 s2 L).
-- Proof.
--   intros L x v1 v2 s1 s2 Hx.
--   rewrite merge_states_update_pub_fst; try assumption.
--   rewrite merge_states_update_pub_snd; try assumption.
--   reflexivity.
-- Qed.
-- 
-- (** ... while for a secret [x] it keeps the second argument's value. *)
-- [x]가 비밀 변수이면 두 번째 인자의 값이 남는다.
-- 
-- Lemma merge_states_update_sec : forall (L:label_map) x v1 v2 s1 s2,
--   L x = secret ->
--   merge_states (x !-> v1; s1) (x !-> v2; s2) L
--     = (x !-> v2; merge_states s1 s2 L).
-- Proof.
--   intros L x v1 v2 s1 s2 Hx.
--   rewrite merge_states_update_sec_fst; try assumption.
--   rewrite merge_states_update_sec_snd; try assumption.
--   reflexivity.
-- Qed.
-- 
-- (** The final lemma captures what [sme_state] does to a transformer
--     that updates a single _public_ variable [x] (leaving everything
--     else untouched): the value written to [x] is computed from the
--     public projection [split_state s L public] of the state, rather
--     than from the full state [s].  This is exactly the mechanism by
--     which SME severs the dependency of public outputs on secret
--     inputs. Using the lemmas above we can prove it purely by
--     rewriting, without unfolding [merge_states]: *)
-- 마지막 보조정리는 _공개_ 변수 [x] 하나만 갱신하는 변환기에 [sme_state]를 적용한 결과를 설명한다.
-- [x]에 대입할 값을 계산할 때는 전체 상태 [s]에서 공개 부분만 남긴 [split_state s L public]을
-- 사용한다. 이렇게 SME는 공개 출력이 비밀 입력에 의존하지 않게 한다. 위의 보조정리들을 쓰면
-- [merge_states]의 정의를 펼칠 필요 없이 식을 다시 쓰는 것만으로 증명할 수 있다.
-- 
-- Lemma sme_state_update_pub : forall (x:string) (e:state->nat) (L:label_map) s,
--   L x = public ->
--   sme_state (fun s => (x !-> e s; s)) L s
--     = (x !-> e (split_state s L public); s).
-- Proof.
--   intros x e L s Hx. unfold sme_state.
--   rewrite merge_states_update_pub_fst; try assumption.
--   rewrite merge_states_update_pub_snd; try assumption.
--   rewrite merge_state_pub_equiv.
--   - reflexivity.
--   - apply pub_equiv_split_state.
-- Qed.
-- 
-- (** Here is an example showing how [sme_state] changes the behavior
--     of insecure transformers so that they become secure: *)
-- 다음 예는 [sme_state]가 안전하지 않은 변환기의 동작을 어떻게 바꾸어 안전하게 만드는지 보여 준다.
-- 
-- Lemma sme_state_tYtoX : sme_state tYtoX LXP = tconstX 0.
-- Proof.
--   apply functional_extensionality. intros s.
--   unfold tYtoX, tconstX.
--   assert (HX : LXP X = public). { reflexivity. }
--   assert (HY : LXP Y = secret). { reflexivity. }
--   rewrite sme_state_update_pub; try assumption.
--   (* the public run reads [Y] from the secret-zeroed state, so [X := 0] *)
-- 공개 실행에서는 비밀 변수의 값을 0으로 바꾼 상태에서 [Y]를 읽으므로 [X := 0]이 된다.
--   rewrite split_state_secret_zero; try assumption.
--   reflexivity.
-- Qed.
-- 
-- (** **** Exercise: 3 stars, standard (sme_state_tXplusYtoX) *)
-- **** 연습문제: 별 3개, 표준 (sme_state_tXplusYtoX)
-- 
-- (** Show that applying [sme_state] to the following transformer turns
--     it into identity. (Hint: It helps if, like in the proof above, one
--     uses high-level lemmas instead of unfolding everything.) *)
-- 다음 변환기에 [sme_state]를 적용하면 항등 변환기가 됨을 보여라. 위의 증명처럼 모든 정의를 펼치지
-- 않고 앞에서 얻은 보조정리를 사용하면 편리하다.
-- 
-- Definition tXplusYtoX (s:state) : state := (X !-> s X + s Y; s).
-- 
-- Lemma sme_state_tXplusYtoX : sme_state tXplusYtoX LXP = tid.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Optional: Connection between [sme] and [sme_state]  *)
-- ** 선택: [sme]와 [sme_state]의 관계
-- 
-- (** We can formally relate [sme] and [sme_state], but this gets pretty
--     technical, so the curious reader can directly skip to the two
--     theorems at the end of this subsection. *)
-- [sme]와 [sme_state]의 관계도 형식적으로 보일 수 있다. 증명 과정에는 세부 사항이 많으므로 결과가
-- 궁금하다면 이 절의 마지막 두 정리로 바로 넘어가도 된다.
-- 
-- Lemma split_merge_public: forall s L,
--     split_state s L public = merge_states s (fun _ => 0) L.
-- Proof.
--   intros. eapply functional_extensionality. intro x.
--   unfold split_state, merge_states.
--   destruct (L x) eqn:PUB; simpl; reflexivity.
-- Qed.
-- 
-- Lemma split_merge_split_public: forall s s' L,
--     split_state (merge_states s s' L) L public = split_state s L public.
-- Proof.
--   intros. eapply functional_extensionality. intro x.
--   unfold split_state, merge_states.
--   destruct (L x) eqn:PUB; simpl; reflexivity.
-- Qed.
-- 
-- Lemma split_merge_split_secret: forall s s' L,
--     split_state (merge_states s s' L) L secret = split_state s' L secret.
-- Proof.
--   intros. eapply functional_extensionality. intro x.
--   unfold split_state, merge_states.
--   destruct (L x) eqn:PUB; simpl; reflexivity.
-- Qed.
-- 
-- Lemma merge_states_same: forall s L,
--     merge_states s s L = s.
-- Proof.
--   unfold merge_states. intros.
--   eapply functional_extensionality. intro x.
--   destruct (L x); reflexivity.
-- Qed.
-- 
-- Lemma split_state_idem: forall s L l,
--     split_state (split_state s L l) L l = split_state s L l.
-- Proof.
--   unfold split_state. intros.
--   eapply functional_extensionality. intro x.
--   destruct (L x =? l); reflexivity.
-- Qed.
-- 
-- Lemma split_state_orthogonal: forall s L l1 l2,
--     l1 <> l2 ->
--     split_state (split_state s L l1) L l2 = fun _ => 0.
-- Proof.
--   unfold split_state. intros s L l1 l2 Hneq.
--   eapply functional_extensionality. intro x.
--   destruct (label_eqb_spec (L x) l2) as [Heq2 | Hneq2];
--     [| reflexivity].
--   destruct (label_eqb_spec (L x) l1) as [Heq1 | Hneq1];
--     [| reflexivity].
--   exfalso. apply Hneq. rewrite <- Heq1. apply Heq2.
-- Qed.
-- 
-- (** First, we show a relationship between [sme] and [sme_state] using
--     [split_state_fun]: *)
-- 먼저 [split_state_fun]을 이용해 [sme]와 [sme_state]의 관계를 보인다.
-- 
-- Theorem split_sme_state_sme: forall L f,
--     split_state_fun L (sme_state f L) = sme (fun _ => 0) (split_state_fun L f).
-- Proof.
--   intros.
--   eapply functional_extensionality. intro PI.
--   eapply functional_extensionality. intro SI.
--   unfold split_state_fun, sme.
--   rewrite pair_equal_spec. split.
--   - simpl. unfold sme_state.
--     rewrite <- split_merge_public.
--     repeat rewrite split_merge_split_public. reflexivity.
--   - simpl. unfold sme_state.
--     rewrite split_merge_split_secret. reflexivity.
-- Qed.
-- 
-- (** Second, we also show a relationship between [sme] and [sme_state]
--     using [merge_state_fun]: *)
-- 이번에는 [merge_state_fun]을 이용해 [sme]와 [sme_state]의 관계를 보인다.
-- 
-- Definition merge_state_fun (L : label_map) (sf : state -> state -> state*state) :=
--   fun s : state =>
--     let ps := sf (split_state s L public) (split_state s L secret) in
--     merge_states (fst ps) (snd ps) L.
-- 
-- Theorem merge_sme_state_sme: forall L f,
--     sme_state (merge_state_fun L f) L = merge_state_fun L (sme (fun _ => 0) f).
-- Proof.
--   intros.
--   eapply functional_extensionality. intro s.
--   eapply functional_extensionality. intro x.
--   unfold merge_state_fun. simpl.
--   unfold sme_state. unfold merge_states.
--   destruct (L x) eqn:PUB.
--   - rewrite split_state_idem.
--     rewrite split_state_orthogonal; [reflexivity | discriminate].
--   - reflexivity.
-- Qed.
-- 
-- (* ################################################################# *)
-- (** * Noninterference for Imp programs without loops *)
-- * 반복문이 없는 Imp 프로그램의 비간섭성
-- 
-- (** For programs without loops the "failed attempt" evaluation function from
--     [Imp] works well and allows us to easily define a state transformer
--     function for each Imp command. *)
-- [Imp]에서 ‘실패한 시도’로 소개한 평가 함수도 반복문이 없는 프로그램에서는 잘 동작한다. 이 함수를
-- 사용하면 각 Imp 명령을 해석하는 상태 변환기를 쉽게 정의할 수 있다.
-- 
-- Print ceval_fun_no_while.
-- (* = fix ceval_fun_no_while (st : state) (c : com) : state := *)
-- (*   match c with                                             *)
-- (*     | <{ skip }> =>                                        *)
-- (*         st                                                 *)
-- (*     | <{ x := a }> =>                                      *)
-- (*         (x !-> aeval st a ; st)                            *)
-- (*     | <{ c1 ; c2 }> =>                                     *)
-- (*         let st' := ceval_fun_no_while st c1 in             *)
-- (*         ceval_fun_no_while st' c2                          *)
-- (*     | <{ if b then c1 else c2 end}> =>                     *)
-- (*         if (beval st b)                                    *)
-- (*           then ceval_fun_no_while st c1                    *)
-- (*           else ceval_fun_no_while st c2                    *)
-- (*     | <{ while b do c end }> =>                            *)
-- (*         st  (/* bogus */)                                  *)
-- st (/* 임시로 넣은 잘못된 결과 */)
-- (*   end.                                                     *)
-- Definition flip {A B C : Type} (f : A -> B -> C) := fun b a => f a b.
-- Definition cinterp : com -> state -> state := flip ceval_fun_no_while.
-- 
-- Definition noninterferent_no_while L c : Prop :=
--   noninterferent_state L (cinterp c).
-- 
-- (** A command [c] without loops is noninterferent if the state
--     transformer obtained by interpreting the command with [cinterp]
--     maps public-equivalent states to public-equivalent states. *)
-- 반복문이 없는 명령 [c]를 [cinterp]로 해석하면 상태 변환기를 얻는다. 이 변환기가 공개 관점에서
-- 동치인 상태들을 다시 공개 관점에서 동치인 상태들로 보낸다면 [c]는 비간섭성을 만족한다.
-- 
-- (** We can use this definition to prove that the following command is
--     noninterferent: *)
-- 이 정의를 사용해 다음 명령이 비간섭성을 만족함을 증명할 수 있다.
-- 
-- Definition secure_com : com :=
--   <{ X := X+1;
--      Y := (X-1)+Y*2 }>.
-- 
-- Lemma noninterferent_secure_com :
--   noninterferent_no_while LXP secure_com.
-- Proof.
--   unfold noninterferent_no_while, noninterferent_state, secure_com.
--   intros s1 s2 PEQUIV x Hx.
-- 
--   (* Since x is the only public variable in LXP, we know [x = X] *)
-- LXP에서 공개 변수는 X뿐이므로 [x = X]이다.
--   apply LXP_public in Hx. subst.
-- 
--   (* From public equivalence we show [s1 X = s2 X]. *)
-- 두 상태가 공개 관점에서 동치이므로 [s1 X = s2 X]를 얻는다.
--   specialize (PEQUIV X LXPX).
-- 
--   (* We use computation (running [cinterp]) to show that
--      [X] in [secure_com] depends only on the initial [X]. *)
-- [cinterp]로 [secure_com]을 실행해 보면 [X]의 최종값은 [X]의 초기값에만 의존한다.
--   simpl. rewrite PEQUIV. reflexivity.
-- Qed.
-- 
-- (** **** Exercise: 2 stars, standard (noninterferent_secure_ex1) *)
-- **** 연습문제: 별 2개, 표준 (noninterferent_secure_ex1)
-- Definition secure_ex1 :=
--   <{ Y := Y - 1;
--      X := 1 }>.
-- 
-- Lemma noninterferent_secure_ex1 :
--   noninterferent_no_while LXP secure_ex1.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, optional (noninterferent_secure_ex2) *)
-- **** 연습문제: 별 3개, 표준, 선택 (noninterferent_secure_ex2)
-- Definition secure_ex2 :=
--   <{ if X = 0 then
--        X := X + 5
--      else
--        Y := X
--      end }>.
-- 
-- Lemma noninterferent_secure_ex2 :
--   noninterferent_no_while LXP secure_ex2.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Now let's look at a couple of insecure commands: *)
-- 이번에는 안전하지 않은 명령을 두 개 살펴보자.
-- 
-- Definition insecure_com1 : com :=
--   <{ X := Y+1; (* <- bad explicit flow! *)
--      Y := (X-1)+Y*2 }>.
-- 
-- (** An _explicit flow_ is when a command directly assigns an expression
--     depending on secret variables to a public variable, like the [X := Y+1]
--     assignment above. Explicit flows are easier to find automatically
--     and even simple taint-tracking would be enough for discovering this.
-- _명시적 흐름_은 앞의 대입 [X := Y+1]처럼 비밀 변수에 의존하는 식을 공개 변수에 직접 대입할 때
-- 생긴다. 이런 흐름은 자동으로 찾아내기 비교적 쉽다. 이 예는 간단한 오염 추적만으로도 발견할 수
-- 있다.
-- 
--     We prove that [insecure_com1] is insecure: *)
-- [insecure_com1]이 안전하지 않음을 증명하자.
-- 
-- Lemma interferent_insecure_com1 :
--   ~noninterferent_no_while LXP insecure_com1.
-- Proof.
--   unfold noninterferent_no_while, noninterferent_state, insecure_com1.
--   intro Hc.
-- 
--   (* Choose [s1] and [s2] that are [pub_equiv]
--      but that differ in secret variable [Y]. *)
-- [pub_equiv]를 만족하지만 비밀 변수 [Y]의 값이 다른 두 상태 [s1]과 [s2]를 고른다.
--   set (s1 := (Y !-> 0)).
--   set (s2 := (Y !-> 1)).
-- 
--   assert (PEq: pub_equiv LXP s1 s2).
--   { clear Hc. intros x H. apply LXP_public in H. subst. reflexivity. }
-- 
--   specialize (Hc s1 s2 PEq X LXPX).
-- 
--   (* Computing reveals that the final value of [X] in [insecure_com1]
--      depends on the initial [Y]. *)
-- [insecure_com1]을 실행해 보면 [X]의 최종값이 [Y]의 초기값에 따라 달라진다.
--   simpl in Hc. unfold s1, s2, t_update in Hc. simpl in Hc.
-- 
--   (* Contradiction: LHS gives X = 1, RHS gives X = 2,
--                     but Hc claims they're equal. *)
-- 왼쪽에서는 X = 1이고 오른쪽에서는 X = 2인데 Hc에 따르면 두 값이 같아야 하므로 모순이다.
--   discriminate Hc.
-- Qed.
-- 
-- (** **** Exercise: 2 stars, standard (interferent_insecure_com_explicit) *)
-- **** 연습문제: 별 2개, 표준 (interferent_insecure_com_explicit)
-- Definition insecure_com_explicit :=
--   <{ X := Y * X; (* <- bad explicit flow! *)
--      Y := Y - 1 }>.
-- 
-- Lemma interferent_insecure_com_explicit :
--   ~noninterferent_no_while LXP insecure_com_explicit.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Noninterference can be violated not only by explicit flows,
--     but also by _implicit flows_, which leak secret information via
--     the control-flow of the program. Here is a simple example: *)
-- _암시적 흐름_도 비간섭성을 깨뜨릴 수 있다. 명시적 흐름에서는 비밀값이 대입할 식에 나타나지만,
-- 암시적 흐름에서는 프로그램이 어떤 제어 경로를 택했는지에 따라 비밀 정보가 드러난다. 간단한 예를
-- 보자.
-- 
-- Definition insecure_com2 : com :=
--   <{ if Y = 0 then
--        Y := 42
--      else
--        X := X+1 (* <- bad implicit flow! *)
-- 분기 조건에서 대입으로 흘러가는 허용되지 않은 암시적 정보 흐름이다.
--      end }>.
-- 
-- (** Here the expression [X+1] we are assigning to [X] is public
--     information, but we are doing this assignment after we branched on
--     a secret condition [Y = 0], which indirectly leaks information
--     about the value of [Y]: an attacker can infer that if [X] got
--     incremented the initial value of [Y] was not [0]. *)
-- 여기서 [X]에 대입하는 식 [X+1] 자체는 공개 정보다. 하지만 비밀 조건 [Y = 0]에 따라 분기한 뒤 이
-- 대입을 실행하므로 [Y]의 값에 관한 정보가 간접적으로 드러난다. 공격자는 [X]가 증가한 것을 보고
-- [Y]의 초기값이 [0]이 아니었다고 추론할 수 있다.
-- 
-- Lemma interferent_insecure_com2 :
--   ~noninterferent_no_while LXP insecure_com2.
-- Proof.
--   (* The same proof as for [insecure_com1] does the job *)
-- [insecure_com1]과 같은 방식으로 증명할 수 있다.
--   unfold noninterferent_no_while, noninterferent_state, insecure_com1.
--   intro Hc.
-- 
--   (* Choose [s1] and [s2] that are pub_equiv but have different secret inputs. *)
-- pub_equiv를 만족하면서 비밀 입력이 서로 다른 두 상태 [s1]과 [s2]를 고른다.
--   set (s1 := (X !-> 0 ; Y !-> 0)).
--   set (s2 := (X !-> 0 ; Y !-> 1)).
--   specialize (Hc s1 s2).
-- 
--   assert (PEq: pub_equiv LXP s1 s2).
--   { clear Hc. intros x H. apply LXP_public in H. subst. reflexivity. }
-- 
--   specialize (Hc PEq X LXPX).
-- 
--   (* Computing reveals that X in [insecure_com2] depends on the initial Y. *)
-- 계산해 보면 [insecure_com2]에서 X의 최종값은 Y의 초기값에 따라 달라진다.
--   simpl in Hc. unfold s1, s2, t_update in Hc. simpl in Hc.
-- 
--   (* Contradiction: LHS gives X = 0, RHS gives X = 1,
--                     but Hc claims they're equal. *)
-- 왼쪽에서는 X = 0이고 오른쪽에서는 X = 1인데 Hc에 따르면 두 값이 같아야 하므로 모순이다.
--   discriminate Hc.
-- Qed.
-- 
-- (** **** Exercise: 3 stars, standard (interferent_insecure_com_implicit) *)
-- **** 연습문제: 별 3개, 표준 (interferent_insecure_com_implicit)
-- Definition insecure_com_implicit :=
--   <{ if Y = 42 then
--        X := X - 1 (* <- bad implicit flow! *)
-- 분기 조건에서 대입으로 흘러가는 허용되지 않은 암시적 정보 흐름이다.
--      else
--        Y := 2 * Y
--      end }>.
-- 
-- Lemma interferent_insecure_com_implicit :
--   ~noninterferent_no_while LXP insecure_com_implicit.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** We will return to explicit and implicit flows in the [StaticIFC] chapter. *)
-- 명시적 흐름과 암시적 흐름은 [StaticIFC] 장에서 다시 다룬다.
-- 
-- (* ################################################################# *)
-- (** * Optional: SME for Imp programs without loops *)
-- * 선택: 반복문이 없는 Imp 프로그램의 SME
-- 
-- (** We can use [sme_state] on such insecure programs to obtain a
--     noninterferent state transformer which runs programs 2 times, once
--     on a state where the secrets are zeroed out and once on the
--     original input state, and then merging the final states. *)
-- 이처럼 안전하지 않은 프로그램에 [sme_state]를 적용하면 비간섭성을 만족하는 상태 변환기를 얻는다.
-- 이 변환기는 비밀값을 모두 0으로 바꾼 상태와 원래 입력 상태에서 프로그램을 한 번씩 실행한 뒤 두
-- 최종 상태를 병합한다.
-- 
-- Print sme_state.
-- (*  fun f L s => merge_states (f (split_state s L public)) (f s) L. *)
-- 
-- Definition sme_no_while (c:com) : label_map -> state -> state :=
--   sme_state (cinterp c).
-- 
-- (** The result of applying [sme_no_while] to a program is not a
--     program, but a state transformer. *)
-- 프로그램에 [sme_no_while]을 적용해 얻는 결과는 상태 변환기다.
-- 
-- (** We prove noninterference and transparency for the state
--     transformers obtained by [sme_no_while] using our noninterference
--     and transparency theorems about [sme_state]: *)
-- [sme_no_while]로 얻은 상태 변환기의 비간섭성과 투명성은 [sme_state]에 대해 이미 증명한 비간섭성
-- 정리와 투명성 정리에서 따라온다.
-- 
-- Theorem noninterferent_sme_no_while : forall c L,
--   noninterferent_state L (sme_no_while c L).
-- Proof. intros c p. apply noninterferent_sme_state. Qed.
-- 
-- Theorem transparent_sme_no_while : forall c L,
--     noninterferent_state L (cinterp c) ->
--     forall s, cinterp c s = sme_no_while c L s.
-- Proof.
--   unfold sme_no_while. intros c L NI.
--   apply transparent_sme_state. apply NI.
-- Qed.
-- 
-- (** Perhaps more interesting is to look at how [sme_no_while]
--     changes the behavior of some insecure commands: *)
-- 이제 [sme_no_while]이 안전하지 않은 명령의 동작을 구체적으로 어떻게 바꾸는지 살펴보자.
-- 
-- Print insecure_com1. (* <{ X := Y + 1; Y := X - 1 + Y * 2 }> *)
-- Definition secure_com1 : com :=
--   <{ X := 1; (* no explicit flow *)
-- 명시적 흐름은 없다.
--      Y := Y*3 (* but Y has to be computed in a different way *) }>.
-- 다만 Y를 계산하는 방법은 달라져야 한다.
-- 
-- Lemma sme_insecure_com1 :
--   sme_no_while insecure_com1 LXP = cinterp secure_com1.
-- Proof.
--   apply functional_extensionality. intros st.
--   unfold sme_no_while, sme_state, insecure_com1, secure_com1. simpl.
--   (* Both runs update the secret [Y]; the merge keeps the secret run's. *)
-- 두 실행 모두 비밀 변수 [Y]를 갱신한다. 병합할 때는 비밀 실행에서 얻은 값을 취한다.
--   rewrite merge_states_update_sec; try reflexivity.
--   (* Both runs update the public [X]; the merge keeps the public run's. *)
-- 두 실행 모두 공개 변수 [X]를 갱신한다. 병합할 때는 공개 실행에서 얻은 값을 취한다.
--   rewrite merge_states_update_pub; try reflexivity.
--   (* Merging the public projection with [st] gives back [st]. *)
-- 공개 부분만 남긴 상태와 [st]를 병합하면 다시 [st]가 된다.
--   rewrite merge_state_pub_equiv; try apply pub_equiv_split_state.
--   (* Both sides update [X] then [Y] over [st].  The values of [X]
--      agree definitionally (they are both [1]), so [f_equal] leaves
--      only the values of [Y], which we show are the same in the two runs: *)
-- 양쪽 모두 [st]에서 [X]를 먼저 갱신한 뒤 [Y]를 갱신한다. [X]의 값은 양쪽 다 [1]이므로 정의상
-- 같다. 따라서 [f_equal]을 적용하고 나면 두 실행에서 [Y]의 값이 같다는 것만 보이면 된다.
--   f_equal.
--   repeat rewrite t_update_eq.
--   repeat (rewrite t_update_neq; try (intro c; discriminate)).
--   lia.
-- Qed.
-- 
-- (** The example above shows that the effect of applying [sme_no_while]
--     is hard to predict statically and it is not just a simple
--     syntactic transformation of the original command. *)
-- 위 예에서 보듯 [sme_no_while]의 효과를 실행 전에 예측하기는 쉽지 않다. 이 동작을 단순히 원래
-- 명령의 구문을 바꾸는 것으로 설명할 수는 없다.
-- 
-- (** Here is another example of that: *)
-- 다른 예를 하나 더 보자.
-- 
-- Definition insecure_com2' : com :=
--   <{ if Y = 0 then
--        X := 42  (* <- bad implicit flow! *)
-- 분기 조건에서 대입으로 흘러가는 허용되지 않은 암시적 정보 흐름이다.
--      else
--        X := X + 1 (* <- bad implicit flow! *)
-- 분기 조건에서 대입으로 흘러가는 허용되지 않은 암시적 정보 흐름이다.
--      end }>.
-- 
-- Definition secure_com2' : com :=
--   <{ X := 42 (* <- no implicit flow (no branching) *) }>.
-- 분기하지 않으므로 암시적인 정보 흐름이 없다.
-- 
-- Lemma sme_insecure_com2' :
--   sme_no_while insecure_com2' LXP = cinterp secure_com2'.
-- Proof.
--   apply functional_extensionality. intros st.
--   unfold sme_no_while, sme_state, insecure_com2', secure_com2'. simpl.
--   (* The public run takes the [then] branch (it sees [Y = 0]); the secret
--      run branches on [st Y].  Either way both runs update [X], and the
--      merge keeps the public run's value [42]. *)
-- 공개 실행에서는 [Y = 0]이므로 [then] 분기를 택한다. 비밀 실행에서는 [st Y]에 따라 분기한다. 어느
-- 경우든 두 실행 모두 [X]를 갱신하고, 병합 결과에는 공개 실행의 값 [42]가 남는다.
--   destruct (st Y =? 0)%nat.
--   - rewrite merge_states_update_pub; [|reflexivity].
--     rewrite merge_state_pub_equiv; [reflexivity|].
--     apply pub_equiv_split_state.
--   - rewrite merge_states_update_pub; [|reflexivity].
--     rewrite merge_state_pub_equiv; [reflexivity|].
--     apply pub_equiv_split_state.
-- Qed.
-- 
-- (** For simplicity, above we looked at a modified [insecure_com2'].
--     What about the effect of [sme_no_while] on the _original_ [insecure_com2]? *)
-- 위에서는 설명을 간단히 하려고 변형한 프로그램 [insecure_com2']를 사용했다. 그렇다면 _원래_
-- 프로그램 [insecure_com2]에 [sme_no_while]을 적용하면 어떻게 될까?
-- Print insecure_com2.
--   (* <{ if Y = 0 then *)
--   (*      Y := 42  <- updating Y here *)
--   (*    else *)
--   (*      X := X+1 <- bad implicit flow! *)
-- X := X+1 대입에는 허용되지 않은 암시적 정보 흐름이 있다.
--   (*    end }>. *)
-- 
-- (** This is more challenging, but it turns out there is a general and
--     systematic way to characterize the effect of [sme_no_while] as a single
--     program. We borrow ideas from _self-composition_ [Barthe et al 2004] (in Bib.v)
--     and construct one program that captures two executions of the
--     original program. In our case the two executions are the ones
--     performed by [sme_no_while]: first a secret execution on the unmodified
--     initial state and then a public execution with zeroed out secret
--     variables. Finally, we merge the results of these two executions. *)
-- 조금 더 까다롭지만 [sme_no_while]의 효과를 한 프로그램으로 나타내는 일반적인 방법이 있다. _자기
-- 합성_([Barthe et al 2004], Bib.v 참고)에서 아이디어를 빌려 원래 프로그램의 두 실행을 한 프로그램
-- 안에 담는다. 여기서는 [sme_no_while]이 수행하는 두 실행을 담으면 된다. 먼저 원래 초기 상태로
-- 비밀 실행을 하고, 다음에는 비밀 변수의 값을 0으로 바꾸어 공개 실행을 한다. 마지막으로 두 실행의
-- 결과를 병합한다.
-- 
-- Definition pX := "pX"%string.
-- Definition pY := "pY"%string.
-- Definition secure_com2 :=
--   <{ (* we save a copy of the initial values of public variables *)
-- 공개 변수의 초기값을 복사해 둔다.
--      pX := X;
--      (* we run the original program to simulate the secret run *)
-- 원래 프로그램을 실행해 비밀 실행을 재현한다.
--      if Y = 0 then Y := 42
--               else X := X+1 end; (* <- X later overwritten *)
--      (* for the public run we zero the [p]-version of secret variables *)
-- 공개 실행을 위해 비밀 변수의 [p] 사본을 0으로 초기화한다.
--      pY := 0;
--      (* we simulate the effect of the public run using the [p] variables *)
-- [p] 변수들로 공개 실행의 효과를 재현한다.
--      if pY = 0 then pY := 42
--                else pX := pX+1 end; (* <- the branching is on pY *)
-- 여기서는 pY의 값을 기준으로 분기한다.
--      (* we merge the results of the two runs *)
-- 두 실행의 결과를 병합한다.
--      X := pX
-- }>.
-- 
-- (** Because in our simple Imp language we have no way to restore the
--     [pX] and [pY] variables to their original state, the equivalence
--     lemma below needs to account for the fact that their values will be
--     different. We do this by reusing our old friend [pub_equiv]: *)
-- 간단한 언어인 Imp에서는 [pX]와 [pY]를 원래 상태로 복원할 방법이 없다. 따라서 아래 동치 정리는 이
-- 두 변수의 최종값이 다를 수 있음을 반영해야 한다. 앞에서 사용한 [pub_equiv]를 다시 이용하면 된다.
-- 
-- Definition psecret := (pX !-> secret; pY !-> secret; __ !-> public).
-- 
-- Lemma sme_insecure_com2 : forall st,
--     pub_equiv psecret (sme_no_while insecure_com2 LXP st)
--                       (cinterp secure_com2 st).
-- Proof.
--   intros st.
--   (* The left side collapses directly: the public run takes the [then]
--      branch and updates the secret [Y], and the merge keeps secret
--      variables from the secret run and public ones from the public run.
--      We reuse the [merge_states_update_*] lemmas. *)
-- 좌변은 곧바로 단순화된다. 공개 실행은 [then] 분기를 택해 비밀 변수 [Y]를 갱신한다. 병합할 때
-- 비밀 변수는 비밀 실행의 값을, 공개 변수는 공개 실행의 값을 취하므로 앞의 [merge_states_update_*]
-- 정리들을 다시 쓸 수 있다.
--   assert (HL : sme_no_while insecure_com2 LXP st
--                = if (st Y =? 0)%nat then (Y !-> 42; st) else st).
--   { unfold sme_no_while, sme_state, insecure_com2. simpl.
--     destruct (st Y =? 0)%nat.
--     - rewrite merge_states_update_sec; [|reflexivity].
--       rewrite merge_state_pub_equiv; [reflexivity|].
--       apply pub_equiv_split_state.
--     - rewrite merge_states_update_sec_fst; [|reflexivity].
--       rewrite merge_states_update_pub_snd; [|reflexivity].
--       rewrite merge_state_pub_equiv; [reflexivity|].
--       apply pub_equiv_split_state. }
--   rewrite HL.
--   (* It remains to compare with [secure_com2], which also writes
--      the auxiliary secret variables [pX] and [pY].  This part is an
--      ordinary variable-by-variable check. *)
-- 이제 보조 비밀 변수 [pX]와 [pY]에도 값을 쓰는 [secure_com2]와 비교하면 된다. 이 부분은 변수를
-- 하나씩 확인하면 된다.
--   unfold pub_equiv. intros x PSEC.
--   assert (HpXY: x <> pX /\ x <> pY).
--   { unfold psecret in PSEC.
--     destruct (eqb x pX) eqn:HpX.
--     - rewrite eqb_eq in HpX. subst.
--       rewrite t_update_eq in PSEC. discriminate.
--     - destruct (eqb x pY) eqn:HpY.
--       + rewrite eqb_eq in HpY. subst.
--         rewrite t_update_neq in PSEC; discriminate.
--       + rewrite eqb_neq in HpX. rewrite eqb_neq in HpY. auto. }
--   destruct HpXY as [HpX HpY].
--   unfold secure_com2. simpl.
-- 
--   (* The interpreter's inner branch also tests [st Y] (read via [pX := X]). *)
-- 인터프리터의 안쪽 분기도 [pX := X]를 거친 상태에서 [st Y]의 값을 검사한다.
--   assert (HcY : (pX !-> st X; st) Y = st Y).
--   { apply t_update_neq. intro c. discriminate. }
--   rewrite HcY.
-- 
--   (* Both sides now branch on [st Y =? 0]; check each variable. *)
-- 이제 양쪽 모두 [st Y =? 0]에 따라 분기하므로 각 변수의 값을 확인한다.
--   destruct (st Y =? 0)%nat; destruct (String.eqb_spec x X);
--   destruct (String.eqb_spec x Y); subst;
--   (repeat rewrite t_update_eq);
--   (repeat (rewrite t_update_neq; [| congruence]));
--   reflexivity.
-- Qed.
-- 
-- (** By optimizing the [secure_com2] program above quite a bit we
--     can finally figure out what [sme_no_while] does for [insecure_com2]: *)
-- 위에서 만든 [secure_com2]를 좀 더 최적화하면 [sme_no_while]이 [insecure_com2]의 동작을 어떻게
-- 바꾸는지 분명해진다.
-- 
-- Definition secure_com2_simple :=
--   <{ if Y = 0 then
--        Y := 42
--      else
--        skip (* <- implicit flow gone *)
--      end
-- }>.
-- 
-- Lemma sme_insecure_com2_simple :
--   sme_no_while insecure_com2 LXP = cinterp secure_com2_simple.
-- Proof.
--   apply functional_extensionality. intros st.
--   unfold sme_no_while, sme_state, insecure_com2, secure_com2_simple. simpl.
--   (* The public run always takes the [then] branch (it sees [Y = 0]) and
--      updates the secret [Y]; the secret run branches on [st Y]. *)
-- 공개 실행에서는 [Y = 0]이므로 항상 [then] 분기를 택해 비밀 변수 [Y]를 갱신한다. 비밀 실행에서는
-- [st Y]에 따라 분기한다.
--   destruct (st Y =? 0)%nat.
--   - (* Both runs update the secret [Y]; the merge keeps the secret run's. *)
-- 두 실행 모두 비밀 변수 [Y]를 갱신한다. 병합할 때는 비밀 실행에서 얻은 값을 취한다.
--     rewrite merge_states_update_sec; [|reflexivity].
--     rewrite merge_state_pub_equiv; [reflexivity|].
--     apply pub_equiv_split_state.
--   - (* The public run updated the secret [Y] (dropped by the merge) and
--        the secret run updated the public [X] (also dropped), leaving [st]. *)
-- 공개 실행에서 갱신한 비밀 변수 [Y]와 비밀 실행에서 갱신한 공개 변수 [X]는 모두 병합할 때
-- 버려진다. 따라서 [st]가 그대로 남는다.
--     rewrite merge_states_update_sec_fst; [|reflexivity].
--     rewrite merge_states_update_pub_snd; [|reflexivity].
--     rewrite merge_state_pub_equiv; [reflexivity|].
--     apply pub_equiv_split_state.
-- Qed.
-- 
-- (** As mentioned above, to construct [secure_com2] we used ideas
--     from self-composition [Barthe et al 2004] (in Bib.v).  Self-composition
--     and the more general concept of a _product program_
--     [Barthe et al 2011] (in Bib.v) are generally useful techniques of their
--     own (e.g., for reducing relational properties proved by Relational
--     Hoare Logic to regular properties proved by standard Hoare Logic),
--     but we will not discuss them here any further. *)
-- 앞서 [secure_com2]를 만들 때 자기 합성([Barthe et al 2004], Bib.v 참고)을 이용했다. 자기 합성과
-- 이를 일반화한 _곱 프로그램_([Barthe et al 2011], Bib.v 참고)은 그 자체로 활용 범위가 넓다. 예를
-- 들어 관계적 호어 논리로 증명하는 관계적 성질을 표준 호어 논리로 증명할 수 있는 성질로 환원할 때
-- 쓸 수 있다. 여기서는 더 다루지 않는다.
-- 
-- (* ################################################################# *)
-- (** * Noninterference for Imp programs with loops *)
-- * 반복문이 있는 Imp 프로그램의 비간섭성
-- 
-- (** In the presence of loops, we need to define noninterference using the
--     evaluation relation of Imp ([ceval]): *)
-- 반복문이 있으면 Imp의 평가 관계 [ceval]을 사용해 비간섭성을 정의해야 한다.
-- 
-- Definition noninterferent_com L c := forall s1 s2 s1' s2',
--   pub_equiv L s1 s2 ->
--   s1 =[ c ]=> s1' ->
--   s2 =[ c ]=> s2' ->
--   pub_equiv L s1' s2'.
-- 
-- Ltac invert H := inversion H; subst; clear H.
-- 
-- (** We re-prove noninterference of [secure_com] for this new definition: *)
-- 새 정의에 맞추어 [secure_com]의 비간섭성을 다시 증명하자.
-- 
-- Print secure_com. (* = <{ X := X+1; Y := (X-1)+Y*2 }> *)
-- 
-- Lemma noninterferent_secure_com_a_bit_harder :
--   noninterferent_com LXP secure_com.
-- Proof.
--   unfold noninterferent_com, secure_com, pub_equiv.
--   intros s1 s2 s1' s2' H H1 H2 x Hx.
--   apply LXP_public in Hx. subst.
--   (* the proof is the same, but with additional ugly [invert]s *)
-- 증명은 같지만 [invert]를 몇 번 더 써야 해서 조금 번거롭다.
--   invert H1. invert H4. invert H7.
--   invert H2. invert H3. invert H6. simpl.
--   rewrite (H X LXPX). reflexivity.
-- Qed.
-- 
-- (** Before turning to loops, here are two exercises on applying the
--     new [noninterferent_com] definition to a couple other simple
--     loop-free programs. *)
-- 반복문을 살펴보기 전에, 반복문이 없는 간단한 프로그램 두 개에 새 정의 [noninterferent_com]을
-- 적용해 보자.
-- 
-- (** **** Exercise: 2 stars, standard (noninterferent_incX) *)
-- **** 연습문제: 별 2개, 표준 (noninterferent_incX)
-- Lemma noninterferent_incX :
--   noninterferent_com LXP <{ X := X + 1 }>.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (interferent_YtoX_com) *)
-- **** 연습문제: 별 2개, 표준 (interferent_YtoX_com)
-- Lemma interferent_YtoX_com :
--   ~ noninterferent_com LXP <{ X := Y }>.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** The advantage of the new definition is that it also says
--     something meaningful about programs with while loops, since it
--     uses a proper semantics for such loops. *)
-- 새 정의는 while 반복문의 의미를 제대로 반영하므로 반복문이 있는 프로그램의 비간섭성도 다룰 수
-- 있다.
-- 
-- (** For instance, we can prove that [subtract_slowly] from
--     [Imp] does not leak the initial value of [Z] to [X]: *)
-- 예를 들어 [Imp]의 [subtract_slowly]가 [Z]의 초기값을 [X]로 유출하지 않음을 보일 수 있다.
-- 
-- Print subtract_slowly.
-- (* = <{ while X <> 0 do *)
-- (*        Z := Z - 1;   *)
-- (*        X := X - 1    *)
-- (*      end }>.         *)
-- 
-- (** To prove this we use the fact that in this example the final
--     value of [X] is constant [0].  The general observation is that a
--     [while] loop can only stop once its guard has become false: *)
-- 이 예에서는 [X]의 최종값이 언제나 [0]이라는 사실을 이용한다. 더 일반적으로 [while] 반복문은
-- 조건이 거짓이 되어야만 종료할 수 있다.
-- 
-- Lemma while_ends_guard_false : forall b c s s',
--   s =[ while b do c end ]=> s' -> beval s' b = false.
-- Proof.
--   intros b c s s' H.
--   remember <{ while b do c end }> as loopdef eqn:Eq.
--   generalize dependent Eq.
--   induction H; intros; try discriminate Eq.
--   - (* E_WhileFalse: the loop stopped, so the guard is false *)
-- E_WhileFalse에서는 반복문이 종료했으므로 조건이 거짓이다.
--     invert Eq. assumption.
--   - (* E_WhileTrue: the IH gives the guard false after the rest *)
-- E_WhileTrue에서는 나머지 반복이 끝난 뒤 조건이 거짓이라는 사실을 귀납 가설로 얻는다.
--     invert Eq. apply IHceval2. reflexivity.
-- Qed.
-- 
-- (** For [subtract_slowly] the guard is [X <> 0], so once the
--     loop stops [X] must be [0]: *)
-- [subtract_slowly]의 반복 조건은 [X <> 0]이다. 따라서 반복문이 끝났다면 [X]의 값은 반드시 [0]이다.
-- 
-- Lemma subtract_slowly_leaves_X_eq_0 : forall s s',
--   s =[ subtract_slowly ]=> s' -> s' X = 0.
-- Proof.
--   intros s s' H. unfold subtract_slowly in H.
--   apply while_ends_guard_false in H.
--   simpl in H. rewrite negb_false_iff in H.
--   rewrite Nat.eqb_eq in H. apply H.
-- Qed.
-- 
-- Lemma noninterferent_subtract_slowly_LXP :
--   noninterferent_com LXP subtract_slowly.
-- Proof.
--   unfold noninterferent_com, pub_equiv.
--   intros s1 s2 s1' s2' H H1 H2 x Hx.
--   apply LXP_public in Hx. subst.
--   apply subtract_slowly_leaves_X_eq_0 in H1. rewrite H1.
--   apply subtract_slowly_leaves_X_eq_0 in H2. rewrite H2.
--   reflexivity.
-- Qed.
-- 
-- Print subtract_slowly.
-- (* = <{ while X <> 0 do *)
-- (*        Z := Z - 1;   *)
-- (*        X := X - 1    *)
-- (*      end }>.         *)
-- 
-- (** We now change to a different label map [LZP], for which
--     [subtract_slowly] is not secure. This is a nice example of leakage
--     through an implicit flow: the number of loop iterations depends on
--     the secret [X], and each iteration decreases the public [Z], so
--     the final value of [Z] leaks the initial value of [X]. *)
-- 이번에는 라벨 맵을 [LZP]로 바꾸어 보자. 이때 [subtract_slowly]는 안전하지 않다. 비밀 변수 [X]에
-- 따라 반복 횟수가 정해지고, 반복할 때마다 공개 변수 [Z]가 줄어든다. 따라서 [Z]의 최종값을 통해
-- [X]의 초기값에 관한 정보가 새어 나간다. 암시적 흐름으로 정보가 유출되는 예다.
-- 
-- Definition LZP : label_map := (Z !-> public; __ !-> secret).
-- 
-- Lemma LZP_public : forall x, LZP x = public -> x = Z.
-- Proof.
--   unfold LZP. intros x Hx.
--   destruct (eqb_spec x Z).
--   - subst. reflexivity.
--   - rewrite t_update_neq in Hx.
--     + rewrite t_apply_empty in Hx. discriminate.
--     + intro contra. subst. contradiction.
-- Qed.
-- 
-- Lemma interferent_subtract_slowly_LZP :
--   ~noninterferent_com LZP subtract_slowly.
-- Proof.
--   unfold noninterferent_com, subtract_slowly, pub_equiv.
--   intros Hc.
--   remember (X !-> 1; Z !-> 2) as s1.
--   remember (X !-> 0; Z !-> 2) as s2.
--   (* [s1] (with [X = 1]) runs the loop body once and ends in [s1']... *)
-- [X = 1]인 상태 [s1]에서는 반복문 본문을 한 번 실행한 뒤 [s1']에서 종료한다.
--   remember (X !-> 0; Z !-> 1; X !-> 1; Z !-> 2) as s1'.
--   (* ... while [s2] (with [X = 0]) doesn't enter the loop, so [s2' = s2]. *)
-- 반면 [X = 0]인 상태 [s2]에서는 반복문에 들어가지 않으므로 [s2' = s2]이다.
--   remember (X !-> 0; Z !-> 2) as s2'.
--   specialize (Hc s1 s2 s1' s2').
--   assert (contra: s1' Z = s2' Z).
--   { eapply Hc.
--     - intros. eapply LZP_public in H. subst.
--       rewrite t_update_neq; [| discriminate].
--       rewrite t_update_eq.
--       rewrite t_update_neq; [| discriminate].
--       rewrite t_update_eq. reflexivity.
--     - eapply E_WhileTrue with (st':= s1').
--       + subst. simpl. reflexivity.
--       + unfold subtract_slowly_body. eapply E_Seq.
--         * eapply E_Asgn. reflexivity.
--         * subst. simpl. eapply E_Asgn. reflexivity.
--       + eapply E_WhileFalse. subst. simpl. reflexivity.
--     - subst. eapply E_WhileFalse. simpl. reflexivity.
--     - unfold LZP. rewrite t_update_eq. reflexivity. }
--   subst. rewrite t_update_neq in contra; [| discriminate].
--   rewrite t_update_eq in contra.
--   rewrite t_update_neq in contra; [| discriminate].
--   rewrite t_update_eq in contra. discriminate contra.
-- Qed.
-- 
-- (** **** Exercise: 2 stars, standard, optional (noninterferent_fact_in_coq_LXP)
-- **** 연습문제: 별 2개, 표준, 선택 (noninterferent_fact_in_coq_LXP)
-- 
--     As an exercise, we prove that [fact_in_coq] from [Imp] does
--     not leak the initial value of [Y] or [Z] to [X]: *)
-- 연습으로 [Imp]의 [fact_in_coq]가 [Y]나 [Z]의 초기값을 [X]로 유출하지 않음을 증명해 보자.
-- 
-- Print fact_in_coq.
-- (* = <{ Z := X;                    *)
-- (*      Y := 1;                    *)
-- (*      while Z <> 0 do            *)
-- (*        Y := Y * Z;              *)
-- (*        Z := Z - 1               *)
-- (*      end }>.                    *)
-- 
-- (** One reason for this is that the variable [X] is never assigned.
--     We capture this once and for all: a command leaves unchanged every
--     variable to which it does not assign: *)
-- 그 이유 중 하나는 프로그램이 [X]에 값을 대입하지 않는다는 것이다. 이를 일반화해, 명령이 어떤
-- 변수에도 값을 대입하지 않았다면 그 변수의 값은 그대로라는 사실을 한 번 증명해 두자.
-- 
-- Fixpoint assigned_in (c : com) (x : string) : bool :=
--   match c with
--   | <{ skip }> => false
--   | <{ y := _ }> => (x =? y)%string
--   | <{ c1 ; c2 }> => assigned_in c1 x || assigned_in c2 x
--   | <{ if _ then c1 else c2 end }> =>
--       assigned_in c1 x || assigned_in c2 x
--   | <{ while _ do c1 end }> => assigned_in c1 x
--   end.
-- 
-- Lemma ceval_preserves_unassigned : forall c s s' x,
--   s =[ c ]=> s' -> assigned_in c x = false -> s x = s' x.
-- Proof.
--   intros c s s' x Heval. induction Heval; simpl; intros Hna.
--   - reflexivity.
--   - apply String.eqb_neq in Hna.
--     rewrite t_update_neq; [reflexivity | congruence].
--   - apply orb_false_iff in Hna. destruct Hna as [H1 H2].
--     rewrite IHHeval1; [| assumption]. apply IHHeval2. assumption.
--   - apply orb_false_iff in Hna. apply IHHeval. apply Hna.
--   - apply orb_false_iff in Hna. apply IHHeval. apply Hna.
--   - reflexivity.
--   - rewrite IHHeval1; [| assumption]. apply IHHeval2. assumption.
-- Qed.
-- 
-- (** Hence [fact_in_coq] leaves [X] unchanged: it only assigns [Z] and
--     [Y], never [X]. *)
-- 따라서 [fact_in_coq]는 [X]의 값을 바꾸지 않는다. [Z]와 [Y]에만 값을 대입하고 [X]에는 대입하지
-- 않기 때문이다.
-- Lemma fact_in_coq_preserves_X : forall s s',
--   s =[ fact_in_coq ]=> s' -> s X = s' X.
-- Proof.
--   intros s s' H. eapply ceval_preserves_unassigned.
--   - apply H.
--   - reflexivity.
-- Qed.
-- 
-- Lemma noninterferent_fact_in_coq_LXP :
--   noninterferent_com LXP fact_in_coq.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (noninterferent_fact_in_coq_LZP)
-- **** 연습문제: 별 2개, 표준, 선택 (noninterferent_fact_in_coq_LZP)
-- 
--     The same [fact_in_coq] is _also_ noninterferent under the labeling
--     [LZP], where [Z] is public and [X], [Y] are secret -- but for a very
--     different reason than under [LXP].  Here [Z] _is_ assigned (indeed
--     [Z := X] even copies the secret [X] into it!), yet the loop
--     [while Z <> 0 do ...; Z := Z - 1 end] then drives [Z] back down to
--     [0], so the final [Z] is [0] no matter what the secrets were.
--     (This is analogous to [subtract_slowly] leaving [X] equal to [0].) *)
-- 같은 [fact_in_coq]는 [Z]만 공개하고 [X]와 [Y]를 비밀로 두는 [LZP]에서도 비간섭성을 만족한다.
-- 다만 [LXP]에서와는 이유가 다르다. 여기서는 [Z]에 실제로 값을 대입하며, [Z := X]는 비밀인 [X]를
-- 그대로 복사하기까지 한다. 하지만 뒤따르는 반복문 [while Z <> 0 do ...; Z := Z - 1 end]이 [Z]를
-- [0]까지 감소시키므로 비밀값이 무엇이든 최종 [Z]는 [0]이다. [subtract_slowly]가 끝날 때 [X]가 [0]인
-- 것과 비슷하다.
-- 
-- Lemma fact_in_coq_leaves_Z_eq_0 : forall s s',
--   s =[ fact_in_coq ]=> s' -> s' Z = 0.
-- Proof.
--   unfold fact_in_coq. intros s s' H0. invert H0. invert H5.
--   apply while_ends_guard_false in H6.
--   simpl in H6. rewrite negb_false_iff in H6.
--   rewrite Nat.eqb_eq in H6. apply H6.
-- Qed.
-- 
-- Lemma noninterferent_fact_in_coq_LZP :
--   noninterferent_com LZP fact_in_coq.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * SME for Imp programs with loops *)
-- * 반복문이 있는 Imp 프로그램의 SME
-- 
-- (** The definition of SME in the presence of while loops also needs to
--     be a relation, of a similar type to [ceval]: *)
-- while 반복문이 있을 때는 SME 역시 [ceval]과 비슷한 타입의 관계로 정의해야 한다.
-- 
-- Check ceval : com -> state -> state -> Prop.
-- 
-- Definition sme_com (L:label_map) (c:com) (s s':state) : Prop :=
--   exists ps ss, split_state s L public =[ c ]=> ps /\
--     s =[ c ]=> ss /\
--     merge_states ps ss L = s'.
-- 
-- (** **** Exercise: 2 stars, standard (sme_com_YtoX)
-- **** 연습문제: 별 2개, 표준 (sme_com_YtoX)
-- 
--     As a warm-up, here is a concrete computation showing how
--     [sme_com] changes the behavior of a leaky program:
--     running [X := Y] under SME sets [X] to [0],
--     because the secret [Y] is zeroed out in the public run.
-- 먼저 값을 직접 계산해 보며 [sme_com]이 정보를 유출하는 프로그램의 동작을 어떻게 바꾸는지
-- 살펴보자. SME로 [X := Y]를 실행하면 [X]에는 [0]이 들어간다. 공개 실행에 앞서 비밀 변수 [Y]의
-- 값을 0으로 바꾸기 때문이다.
-- 
--     (Hint: For extra elegance [merge_states_update_pub],
--     [merge_state_pub_equiv], and [pub_equiv_split_state] let you
--     discharge the final [merge_states] goal without unfolds.) *)
-- 힌트: [merge_states_update_pub], [merge_state_pub_equiv], [pub_equiv_split_state]를 사용하면
-- 정의를 펼치지 않고도 마지막 [merge_states] 목표를 해결할 수 있다.
-- 
-- Lemma sme_com_YtoX :
--   sme_com LXP <{ X := Y }> (Y !-> 5) (X !-> 0; Y !-> 5).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** To state that [sme_com] is secure, we need to generalize our noninterference
--     definition, so that we can apply it not only to [ceval], but to
--     any evaluation relation, including [sme_com L]. *)
-- [sme_com]이 안전하다는 명제를 쓰려면 비간섭성 정의를 일반화해야 한다. 그래야 [ceval]뿐 아니라
-- [sme_com L]을 비롯한 임의의 평가 관계에 적용할 수 있다.
-- 
-- Definition noninterferent_com_R (R:com->state->state->Prop) L c :=
--   forall s1 s2 s1' s2',
--   pub_equiv L s1 s2 ->
--   R c s1 s1' ->
--   R c s2 s2' ->
--   pub_equiv L s1' s2'.
-- 
-- (** The proof that [sme_com] is noninterferent is as before, but now it relies
--     on the determinism of [ceval], which was obvious for state transformer
--     functions, but is not obvious for evaluation relations. *)
-- [sme_com]의 비간섭성 증명은 앞과 같은 흐름이지만, 이번에는 [ceval]의 결정성을 이용한다. 상태
-- 변환기가 함수라면 입력 하나에 결과 하나만 대응한다는 점이 명백하지만 평가 관계에서는 따로 보여야
-- 한다.
-- 
-- Check ceval_deterministic : forall (c : com) (st st1 st2 : state),
--     st =[ c ]=> st1 ->
--     st =[ c ]=> st2 ->
--     st1 = st2.
-- 
-- Theorem noninterferent_com_sme : forall L c,
--   noninterferent_com_R (sme_com L) L c.
-- Proof.
--   unfold noninterferent_com_R, sme_com.
--   intros L c s1 s2 s1' s2' H [ps1 [ss1 [H1p [H1s H1m]]]]
--                              [ps2 [ss2 [H2p [H2s H2m]]]].
--   subst. rewrite pub_equiv_split_iff in H. unfold pub_equiv_split in H.
--   apply functional_extensionality in H. rewrite H in H1p.
--   rewrite (ceval_deterministic _ _ _ _ H1p H2p).
--   apply pub_equiv_merge_states.
-- Qed.
-- 
-- (** Turns out we can only prove a weak version of transparency for
--     noninterferent programs, and this has to do with nontermination
--     (more later). *)
-- 비간섭성을 만족하는 프로그램에 대해서도 투명성은 약한 형태만 증명할 수 있다. 그 이유는 뒤에서
-- 살펴볼 비종료에 있다.
-- 
-- (** More specifically, we can only prove that an [sme_com] execution
--     implies a [ceval] execution: *)
-- 구체적으로는 [sme_com]으로 실행이 존재하면 [ceval]로도 실행이 존재한다는 방향만 증명할 수 있다.
-- 
-- Theorem somewhat_transparent_sme_com : forall L c,
--   noninterferent_com L c ->
--   (forall s s', (sme_com L) c s s' -> s =[ c ]=> s').
-- Proof.
--   unfold noninterferent_com, sme_com.
--   intros L c Hni s s' [ps [ss [Hp [Hs Hm]]]]. subst s'.
--     assert(H:pub_equiv L s (split_state s L public)).
--     { apply pub_equiv_sym. apply pub_equiv_split_state. }
--     specialize (Hni s (split_state s L public) ss ps H Hs Hp).
--     apply pub_equiv_sym in Hni. apply merge_state_pub_equiv in Hni.
--     rewrite Hni. apply Hs.
-- Qed.
-- 
-- (** But we cannot prove the reverse implication, since a command
--     terminating when starting in state [s], does not necessarily still
--     terminate when starting in state [split_state s L public], as
--     would be needed for proving [sme_com]. *)
-- 역방향은 성립하지 않는다. 상태 [s]에서 종료하는 명령이라도 비밀값을 지운
-- [split_state s L public]에서 시작하면 종료하지 않을 수 있는데, [sme_com]의 실행을 구성하려면 이
-- 두 번째 실행도 종료해야 한다.
-- 
-- (** The _program partitioning_ mechanism from [StaticIFC] will
--     overcome precisely this limitation: instead of running the whole
--     program on the state with the secrets zeroed out, it runs only its
--     _public slice_, which drops the code guarded by secrets, and thus
--     terminates whenever the original program terminates. This will
--     make partitioned execution enforce noninterference for all
--     programs, while being _fully transparent_ for the well-typed ones. *)
-- [StaticIFC]의 _프로그램 분할_은 바로 이 한계를 극복한다. 비밀값을 0으로 바꾼 상태에서는 비밀
-- 조건에 따라 실행되는 코드를 제거한 _공개 부분_만 실행한다. 그래서 타입이 올바른 프로그램은 원래
-- 실행이 종료할 때 공개 부분도 종료한다. 분할 실행은 모든 프로그램에 비간섭성을 강제하면서 타입이
-- 올바른 프로그램에 대해서는 _완전한 투명성_까지 보장한다.
-- 
-- (** Yet it seems we can still do most of the things as in the setting
--     without while loops, including SME (just not fully transparent).
--     So is there anything special about loops and nontermination?
-- 그런데 완전히 투명하지는 않더라도 SME를 적용할 수 있고, 반복문이 없을 때 하던 일도 대부분 할 수
-- 있어 보인다. 그렇다면 반복문과 비종료 때문에 달라지는 점은 무엇일까?
-- 
--     Yes, there is! Let's look at our noninterference definition again:
-- 비간섭성의 정의를 다시 살펴보면 차이가 드러난다.
-- 
-- Definition noninterferent_com L c := forall s1 s2 s1' s2',
--   pub_equiv L s1 s2 ->
--   s1 =[ c ]=> s1' ->
--   s2 =[ c ]=> s2' ->
--   pub_equiv L s1' s2'.
-- 
--     It says that for any two _terminating_ executions, if the initial states
--     agree on their public variables, then so do the final states. This is
--     traditionally called _termination-insensitive_ noninterference (TINI),
--     since it doesn't consider nontermination to be observable to an attacker. *)
-- 이 정의는 _종료하는_ 두 실행을 비교한다. 초기 상태에서 공개 변수의 값이 같으면 최종 상태에서도
-- 그 값이 같아야 한다. 공격자가 비종료 여부를 관찰할 수 있다고 보지 않으므로 이를 _종료 비민감
-- 비간섭성_(TINI)이라고 한다.
-- 
-- (** In particular, the following program is _secure_ wrt TINI: *)
-- 특히 다음 프로그램은 TINI를 기준으로 보면 _안전하다_.
-- 
-- Definition termination_leak : com :=
--   <{ if Y = 0                    (* Y is a secret variable *)
-- Y는 비밀 변수다.
--      then while true do skip end (* if Y = 0 run forever *)
--      else skip                   (* if Y <> 0 terminate immediately *)
-- Y <> 0이면 즉시 종료한다.
--      end }>.
-- 
-- (** We use a lemma that is a homework exercise in Imp: *)
-- 여기서는 Imp 장에 과제로 나온 보조정리를 사용한다.
-- Check loop_never_stops : forall st st',
--   ~(st =[ loop ]=> st').
-- 
-- Definition tini_secure_termination_leak :
--   noninterferent_com LXP termination_leak.
-- Proof.
--   unfold noninterferent_com, termination_leak, pub_equiv.
--   intros s1 s2 s1' s2' H H1 H2 x Hx. apply LXP_public in Hx.
--   subst. specialize (H X LXPX).
--   invert H1.
--   + apply loop_never_stops in H8. contradiction.
--   + invert H8. invert H2.
--     * apply loop_never_stops in H8. contradiction.
--     * invert H8. assumption.
-- Qed.
-- 
-- (* ################################################################# *)
-- (** * Termination-Sensitive Noninterference *)
-- * 종료 민감 비간섭성
-- 
-- (** We can give a stronger definition of security that disallows such
--     nontermination leaks. It is traditionally called
--     _termination-sensitive noninterference_ (TSNI) and it is defined
--     as follows: *)
-- 비종료를 통해 정보가 새어 나가는 것까지 막으려면 더 강한 보안 조건이 필요하다. 이를 _종료 민감
-- 비간섭성_(TSNI)이라고 하며 다음과 같이 정의한다.
-- 
-- Definition tsni_com_R (R:com->state->state->Prop) L c :=
--   forall s1 s2 s1',
--   R c s1 s1' ->
--   pub_equiv L s1 s2 ->
--   (exists s2', R c s2 s2' /\ pub_equiv L s1' s2').
-- 
-- (** First a simple program that does satisfy TSNI.  Note that, unlike for
--     [noninterferent_com], you now have to _exhibit_ the second run and
--     show it terminates (the [exists s2']). *)
-- 먼저 TSNI를 만족하는 간단한 프로그램을 보자. [noninterferent_com]을 증명할 때와 달리, 여기서는
-- 두 번째 실행을 _직접 제시하고_ 그 실행이 종료함을 보여야 한다. 정의에서 [exists s2']에 해당하는
-- 부분이다.
-- 
-- (** **** Exercise: 2 stars, standard (tsni_incX) *)
-- **** 연습문제: 별 2개, 표준 (tsni_incX)
-- Lemma tsni_incX : tsni_com_R ceval LXP <{ X := X + 1 }>.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** We can prove that [termination_leak] doesn't satisfy TSNI: *)
-- [termination_leak]가 TSNI를 만족하지 않는다는 것도 증명할 수 있다.
-- 
-- Definition tsni_insecure_termination_leak :
--   ~tsni_com_R ceval LXP termination_leak.
-- Proof.
--   unfold tsni_com_R, termination_leak.
--   intros Hc.
--   specialize (Hc (X !-> 0 ; Y !-> 1) (X !-> 0 ; Y !-> 0)
--                  (X !-> 0 ; Y !-> 1)).
--   assert (HH : (X !-> 0; Y !-> 1) =[ termination_leak ]=>
--                (X !-> 0; Y !-> 1)).
--   { clear. unfold termination_leak. apply E_IfFalse.
--     - reflexivity.
--     - apply E_Skip. }
--   specialize (Hc HH). clear HH.
--   assert (H: forall x, LXP x = public ->
--                        (X !-> 0; Y !-> 1) x = (X !-> 0; Y !-> 0) x).
--   { clear Hc. intros x H. apply LXP_public in H. subst. reflexivity. }
--   specialize (Hc H). clear H.
--   destruct Hc as [s2' [Hc _]].
--   invert Hc.
--   - apply loop_never_stops in H5. contradiction.
--   - simpl in H4. discriminate.
-- Qed.
-- 
-- (** More generally, we can prove that TSNI is strictly stronger than
--     TINI (noninterferent_com). *)
-- 더 일반적으로 TSNI가 TINI(noninterferent_com)보다 엄밀히 강한 조건임을 증명할 수 있다.
-- 
-- Lemma tsni_noninterferent : forall L c,
--   tsni_com_R ceval L c ->
--   noninterferent_com_R ceval L c.
-- Proof.
--   unfold noninterferent_com_R, tsni_com_R.
--   intros L c Htsni s1 s2 s1' s2' Hequiv H1 H2.
--   specialize (Htsni s1 s2 s1' H1 Hequiv).
--   destruct Htsni as [s2'' [H2' Hequiv']].
--   rewrite (ceval_deterministic _ _ _ _ H2 H2').
--   apply Hequiv'.
-- Qed.
-- 
-- (** The reverse direction of the implication doesn't hold in general,
--     and we already proved above that the program called
--     [termination_leak] is a counterexample: *)
-- 그 역은 일반적으로 성립하지 않는다. 앞에서 [termination_leak]가 반례임을 이미 보였다.
-- 
-- Lemma noninterferent_not_tsni :
--   ~ (forall L c, noninterferent_com_R ceval L c ->
--                  tsni_com_R ceval L c).
-- Proof.
--   intros H. apply tsni_insecure_termination_leak.
--   apply H. apply tini_secure_termination_leak.
-- Qed.
-- 
-- (** The reverse direction of the implication only holds for programs
--     that always terminate (such as most of our simple examples above,
--     except [termination_leak]). *)
-- 항상 종료하는 프로그램이라면 역방향도 성립한다. 앞의 간단한 예들 중에서는 [termination_leak]를
-- 제외한 대부분이 여기에 해당한다.
-- 
-- Lemma terminating_noninterferent_tsni: forall L c,
--   (forall s, exists s', s =[ c ]=> s') ->
--   noninterferent_com_R ceval L c ->
--   tsni_com_R ceval L c.
-- Proof.
--   unfold noninterferent_com_R, tsni_com_R.
--   intros L c Hterminating Hni s1 s2 s1' H Eq.
--   destruct (Hterminating s2) as [s2' H'].
--   exists s2'; split; [assumption|].
--   apply Hni with (s1 := s1) (s2 := s2); assumption.
-- Qed.
-- 
-- (** For instance, since [subtract_slowly] terminates on every initial
--     state ([X] counts down to [0]), TSNI follows from
--     [terminating_noninterferent_tsni]. *)
-- 예를 들어 [subtract_slowly]는 [X]가 [0]까지 줄어들기 때문에 어떤 초기 상태에서도 종료한다.
-- 따라서 [terminating_noninterferent_tsni]를 적용해 TSNI를 얻을 수 있다.
-- 
-- Lemma subtract_slowly_terminates : forall s,
--   exists s', s =[ subtract_slowly ]=> s'.
-- Proof.
--   unfold subtract_slowly. intros s. remember (s X) as n eqn:Hn.
--   generalize dependent s. induction n as [| n IH]; intros s Hn.
--   - exists s. apply E_WhileFalse. simpl. rewrite <- Hn. reflexivity.
--   - assert (Hn'' : n = (X !-> s X - 1; Z !-> s Z - 1; s) X).
--     { rewrite t_update_eq. lia. }
--     destruct (IH _ Hn'') as [s' Hs'].
--     exists s'. eapply E_WhileTrue with (st' := (X !-> s X - 1; Z !-> s Z - 1; s)).
--     + simpl. rewrite <- Hn. reflexivity.
--     + unfold subtract_slowly_body. eapply E_Seq.
--       * eapply E_Asgn. reflexivity.
--       * eapply E_Asgn. reflexivity.
--     + apply Hs'.
-- Qed.
-- 
-- Definition tsni_secure_subtract_slowly :
--   tsni_com_R ceval LXP subtract_slowly.
-- Proof.
--   apply terminating_noninterferent_tsni.
--   - apply subtract_slowly_terminates.
--   - apply noninterferent_subtract_slowly_LXP.
-- Qed.
-- 
-- (** Now for a more interesting use of TSNI: it turns out that
--     [sme_com] is fully transparent for programs satisfying TSNI. *)
-- TSNI를 활용하는 더 흥미로운 예도 있다. TSNI를 만족하는 프로그램에 대해서는 [sme_com]이 완전히
-- 투명하다.
-- 
-- Theorem tsni_transparent_sme_com : forall L c,
--   tsni_com_R ceval L c ->
--   (forall s s', s =[ c ]=> s' <-> (sme_com L) c s s').
-- Proof.
--   unfold tsni_com_R, sme_com.
--   intros L c Hni s s'.
--   assert(HH:pub_equiv L s (split_state s L public)).
--     { apply pub_equiv_sym. apply pub_equiv_split_state. }
--   split.
--   - intros H. specialize (Hni s (split_state s L public) s' H HH).
--     destruct Hni as [s'' [Heval Hequiv]].
--     exists s''. exists s'. split.
--     + assumption.
--     + split.
--       * assumption.
--       * apply merge_state_pub_equiv. apply pub_equiv_sym. assumption.
--   - intros [ps [ss [Hp [Hs Hm]]]]. subst s'.
--     specialize (Hni s (split_state s L public) ss Hs HH).
--     destruct Hni as [s' [Hp' Hni]].
--     rewrite (ceval_deterministic _ _ _ _ Hp Hp').
--     apply pub_equiv_sym in Hni. apply merge_state_pub_equiv in Hni.
--     rewrite Hni. apply Hs.
-- Qed.
-- 
-- (** Unfortunately [sme_com] does not _enforce_ TSNI and this is hard
--     to fix in our current setting, where programs only return a result
--     in the end, a final state, which for [sme_com] merges the results
--     of the public and the secret executions. Instead, SME is commonly
--     defined in a setting with interactive IO, in which public outputs
--     and secret outputs can be performed independently, during the
--     execution [Devriese and Piessens 2010] (in Bib.v). In that setting,
--     an SME version was proved to transparently enforce a version of
--     noninterference called Indirect TSNI [Ngo et al 2018] (in Bib.v). *)
-- 하지만 [sme_com] 자체가 TSNI를 _강제_하지는 않는다. 여기서 프로그램은 끝까지 실행된 뒤에야 최종
-- 상태를 반환하고, [sme_com]은 공개 실행과 비밀 실행의 결과를 병합해 그 상태를 만든다. 이런
-- 설정에서는 문제를 고치기 어렵다. SME는 보통 실행 중에 공개 출력과 비밀 출력을 독립적으로 내보낼
-- 수 있는 대화형 입출력 환경에서 정의한다([Devriese and Piessens 2010], Bib.v 참고). 그런
-- 환경에서는 SME의 한 변형이 간접 TSNI(Indirect TSNI)라는 비간섭성 조건을 투명하게 강제한다는
-- 결과가 증명되어 있다([Ngo et al 2018], Bib.v 참고).
-- 
-- (* ================================================================= *)
-- (** ** Optional: Counterexample showing that SME doesn't enforce TSNI *)
-- ** 선택: SME가 TSNI를 강제하지 못함을 보이는 반례
-- 
-- (** We build a counterexample command that does not satisfy TSNI and
--     for which the same publicly equivalent initial states [s1] and
--     [s2] can be used to show that it still does not satisfy TSNI when
--     run with [sme_com].
-- TSNI를 만족하지 않는 명령을 구성해 보자. 공개 관점에서 동치인 초기 상태 [s1]과 [s2]로 원래
-- 명령의 TSNI를 반증하고, 같은 두 상태를 사용해 [sme_com]으로 실행해도 TSNI가 성립하지 않음을
-- 보인다.
-- 
--     In particular, we choose [s1] below so that the command terminates
--     and so that zeroing out the secret variable Y has no effect on [s1].
--     We choose [s2] so that the command loops, which implies that it
--     will still loop on [s2] also when executed with [sme_com]. *)
-- [s1]은 명령이 종료하면서 비밀 변수 Y를 0으로 바꾸어도 상태가 달라지지 않도록 고른다. 반대로 [s2]에서는
-- 명령이 계속 반복하게 한다. 그러면 [sme_com]을 사용해도 [s2]에서 시작한 실행은 종료할 수 없다.
-- 
-- Section TSNICOUNTER.
-- 
-- Definition counter : com := <{ while (Y = 1) do skip end; X := 1 }>.
-- 
-- Definition s1: state := X !-> 0; Y !-> 0; empty_st.
-- Definition s2: state := X !-> 0; Y !-> 1; empty_st.
-- Definition s1': state := X !-> 1; s1.
-- 
-- Lemma counter_s1_terminates_s1': s1 =[ counter ]=> s1'.
-- Proof.
--   unfold counter, s1. eapply E_Seq.
--   - eapply E_WhileFalse. simpl. reflexivity.
--   - eapply E_Asgn. simpl. reflexivity.
-- Qed.
-- 
-- Lemma counter_s2_loops : forall s2',
--   ~ (s2 =[ counter ]=> s2').
-- Proof.
--   unfold counter. intros s2' Hcontra.
-- 
--   assert (NSTOP: forall s s', s Y = 1 ->
--                          s =[ while Y = 1 do skip end ]=> s' ->
--                          False).
--   { clear. intros.
--     remember <{ while Y = 1 do skip end }> as loopdef
--              eqn:Heqloopdef.
--     generalize dependent H.
--     induction H0; try (discriminate Heqloopdef).
--     (* E_WhileFalse *)
--     - intros HY.
--       injection Heqloopdef as H0 H1. subst.
--       simpl in H. rewrite HY in H. discriminate H.
--     (* E_WhileTrue *)
--     - intros HY.
--       injection Heqloopdef as H0 H1. subst.
--       inversion H0_; subst. eapply IHceval2; eauto. }
-- 
--   inversion Hcontra; subst. eapply NSTOP in H1; auto.
-- Qed.
-- 
-- Lemma initial_pub_equiv: pub_equiv LXP s1 s2.
-- Proof.
--   unfold s1, s2, pub_equiv. intros.
--   eapply LXP_public in H. subst.
--   repeat rewrite t_update_eq. reflexivity.
-- Qed.
-- 
-- Lemma not_tsni_counter :
--   ~ (tsni_com_R ceval LXP counter).
-- Proof.
--   intros Htsni. unfold tsni_com_R in Htsni.
--   specialize (Htsni _ _ _ counter_s1_terminates_s1' initial_pub_equiv).
--   destruct Htsni as [s2' [D _]].
--   eapply counter_s2_loops. eassumption.
-- Qed.
-- 
-- Lemma sme_counter_s1_terminates_s1' : sme_com LXP counter s1 s1'.
-- Proof.
--   unfold sme_com, counter.
--   exists s1', s1'.
--   split; [|split].
--   - assert (Hsplit: split_state s1 LXP public = s1).
--     { apply functional_extensionality. intros x.
--       destruct (LXP x) eqn:Hx.
--       - apply split_state_public_id. assumption.
--       - (* [x] is secret, and [s1] is zero on all secret variables *)
-- [x]는 비밀 변수이고 [s1]의 모든 비밀 변수 값은 0이다.
--         rewrite split_state_secret_zero; try assumption.
--         unfold s1. symmetry.
--         destruct (String.eqb_spec X x).
--         + subst. apply t_update_eq.
--         + rewrite t_update_neq; try assumption.
--           destruct (String.eqb_spec Y x).
--           * subst. apply t_update_eq.
--           * rewrite t_update_neq; try assumption. apply t_apply_empty. }
--     rewrite Hsplit. eapply counter_s1_terminates_s1'.
--   - eapply counter_s1_terminates_s1'.
--   - eapply functional_extensionality. intros x.
--     unfold merge_states, LXP.
--     destruct ((X !-> public; __ !-> secret) x); reflexivity.
-- Qed.
-- 
-- Lemma sme_counter_s2_loops: forall s2',
--   ~ (sme_com LXP counter s2 s2').
-- Proof.
--   unfold not, sme_com. intros s2' H.
--   destruct H as [ps [ss [A [B C]]]].
--   eapply counter_s2_loops. eassumption.
-- Qed.
-- 
-- Lemma not_tsni_sme_com :
--   ~ (tsni_com_R (sme_com LXP) LXP counter).
-- Proof.
--   intros Htsni. unfold tsni_com_R in Htsni.
--   specialize (Htsni _ _ _ sme_counter_s1_terminates_s1' initial_pub_equiv).
--   destruct Htsni as [s2' [D _]].
--   eapply sme_counter_s2_loops. eassumption.
-- Qed.
-- 
-- End TSNICOUNTER.
-- 
-- (* 2026-08-24 10:13 *)


namespace SoftwareFoundation.SECF

def secure_f (pi si : Nat) := (pi + 1, pi + si * 2)
def insecure_f (pi si : Nat) := (si + 1, pi + si * 2)
def broken_sec_def (f : Nat → Nat → Nat × Nat) :=
  ∀ pi si, (f pi si).1 ≠ si

theorem example_secure_f : secure_f 7 8 = (8, 23) := rfl
theorem broken_sec_def_rejects_secure_f : ¬ broken_sec_def secure_f :=
  fun h => h 7 8 rfl

theorem broken_sec_def_accepts_insecure_f : broken_sec_def insecure_f := by
  intro pi si
  exact Nat.succ_ne_self si

variable {PI SI PO SO : Type}
def noninterferent (f : PI → SI → PO × SO) :=
  ∀ pi s₁ s₂, (f pi s₁).1 = (f pi s₂).1

theorem noninterferent_secure_f : noninterferent secure_f := fun _ _ _ => rfl
theorem interferent_insecure_f : ¬ noninterferent insecure_f := by
  intro h
  have := h 0 0 1
  contradiction

def less_obvious_f1 (pi si : Nat) := (si * 0, pi + si)
def less_obvious_f2 (pi si : Nat) := (if si = 1 then si * pi else pi, pi + si)
def less_obvious_f3 (pi si : Nat) := (if si = 0 then 1 else 0, pi + si)

theorem noninterferent_less_obvious_f1 : noninterferent less_obvious_f1 := by
  intro p s t
  simp [less_obvious_f1]

theorem po_equal_pi_f2 (si pi : Nat) : (if si = 1 then si * pi else pi) = pi := by
  split <;> simp_all

theorem noninterferent_less_obvious_f2 : noninterferent less_obvious_f2 := by
  intro p s t
  simp [less_obvious_f2, po_equal_pi_f2]

theorem interferent_less_obvious_f3 : ¬ noninterferent less_obvious_f3 := by
  intro h
  have := h 42 0 10
  contradiction

def obvious_f1 (_pi _si : Nat) : Nat × Nat := (0,0)
def obvious_f2 (pi si : Nat) := (pi + 2 * si, 2 * pi + si)
def less_obvious_f4 (pi si : Nat) := (if si = 0 then si * pi else pi, pi + si)
def less_obvious_f5 (pi si : Nat) := (if si = 0 then si + pi else pi, pi + si)
def less_obvious_f6 (pi si : Nat) := (if si < pi then 0 else pi, pi + si)
def less_obvious_f7 (pi si : Nat) := if si + pi = 0 then (si, pi) else (pi, si)

theorem prove_or_disprove_obvious_f1 : noninterferent obvious_f1 ∨ ¬ noninterferent obvious_f1 := by
  sorry

theorem prove_or_disprove_obvious_f2 : noninterferent obvious_f2 ∨ ¬ noninterferent obvious_f2 := by
  sorry

theorem prove_or_disprove_less_obvious_f4 : noninterferent less_obvious_f4 ∨ ¬ noninterferent less_obvious_f4 := by
  sorry

theorem prove_or_disprove_less_obvious_f5 : noninterferent less_obvious_f5 ∨ ¬ noninterferent less_obvious_f5 := by
  sorry

theorem prove_or_disprove_less_obvious_f6 : noninterferent less_obvious_f6 ∨ ¬ noninterferent less_obvious_f6 := by
  sorry

theorem prove_or_disprove_less_obvious_f7 : noninterferent less_obvious_f7 ∨ ¬ noninterferent less_obvious_f7 := by
  sorry

def noninterferent_diff_si (f : PI → SI → PO × SO) :=
  ∀ pi s₁ s₂, s₁ ≠ s₂ → (f pi s₁).1 = (f pi s₂).1

theorem noninterferent_diff_si_same (f : Nat → Nat → Nat × Nat) :
    noninterferent_diff_si f ↔ noninterferent f := by
  sorry

def too_strong_sec_def (f : PI → SI → PO × SO) :=
  ∀ p₁ p₂ s₁ s₂, (f p₁ s₁).1 = (f p₂ s₂).1

theorem secure_f_rejected_again : ¬ too_strong_sec_def secure_f := by
  intro h
  have := h 0 1 0 0
  contradiction

def splittable (f : PI → SI → PO × SO) :=
  ∃ (pf : PI → PO) (sf : PI → SI → SO), ∀ pi si, f pi si = (pf pi, sf pi si)

theorem splittable_noninterferent {f : PI → SI → PO × SO} :
    splittable f → noninterferent f := by
  rintro ⟨pf, sf, h⟩ pi s₁ s₂
  rw [h, h]

theorem noninterferent_splittable (dummy : SI) {f : PI → SI → PO × SO}
    (h : noninterferent f) : splittable f := by
  refine ⟨fun pi => (f pi dummy).1, fun pi si => (f pi si).2, ?_⟩
  intro pi si
  exact Prod.ext (h pi si dummy) rfl

def sme (dummy : SI) (f : PI → SI → PO × SO) (pi : PI) (si : SI) :=
  ((f pi dummy).1, (f pi si).2)

theorem noninterferent_sme (dummy : SI) (f : PI → SI → PO × SO) :
    noninterferent (sme dummy f) := fun _ _ _ => rfl

theorem transparent_sme (dummy : SI) (f : PI → SI → PO × SO) (h : noninterferent f)
    (pi : PI) (si : SI) : sme dummy f pi si = f pi si :=
  Prod.ext (h pi dummy si) rfl

theorem sme_correct_so (dummy : SI) (f : PI → SI → PO × SO) (pi : PI) (si : SI) :
    (f pi si).2 = (sme dummy f pi si).2 := by
  sorry

inductive Label where
  | low | high
  deriving DecidableEq, BEq

abbrev LabelMap := String → Label
abbrev State := String → Nat
def pub_equiv (L : LabelMap) (s t : String → α) :=
  ∀ x, L x = .low → s x = t x

theorem pub_equiv_refl (L : LabelMap) (s : String → α) : pub_equiv L s s :=
  fun _ _ => rfl

theorem pub_equiv_sym {L : LabelMap} {s t : String → α}
    (h : pub_equiv L s t) : pub_equiv L t s := fun x hx => (h x hx).symm

theorem pub_equiv_trans {L : LabelMap} {s t u : String → α}
    (h : pub_equiv L s t) (j : pub_equiv L t u) : pub_equiv L s u :=
  fun x hx => (h x hx).trans (j x hx)

def noninterferent_state (L : LabelMap) (f : State → State) :=
  ∀ s t, pub_equiv L s t → pub_equiv L (f s) (f t)

def split_state (s : State) (L : LabelMap) (l : Label) : State :=
  fun x => if L x = l then s x else 0

def merge_states (ps ss : State) (L : LabelMap) : State :=
  fun x => if L x = .low then ps x else ss x

end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

def split_state_fun (L : LabelMap) (f : State → State) (ps ss : State) :=
  let ms := f (merge_states ps ss L)
  (split_state ms L .low, split_state ms L .high)

def pub_equiv_split (L : LabelMap) (s t : State) :=
  ∀ x, split_state s L .low x = split_state t L .low x

theorem pub_equiv_split_iff (L : LabelMap) (s t : State) :
    pub_equiv L s t ↔ pub_equiv_split L s t := by
  constructor
  · intro h x
    by_cases hx : L x = .low
    · simp [split_state, hx, h x hx]
    · simp [split_state, hx]
  · intro h x hx
    simpa [split_state, hx] using h x

theorem pub_equiv_merge_states (L : LabelMap) (ps a b : State) :
    pub_equiv L (merge_states ps a L) (merge_states ps b L) := by
  intro x hx
  simp [merge_states, hx]

theorem merge_states_split_state (s : State) (L : LabelMap) :
    merge_states (split_state s L .low) (split_state s L .high) L = s := by
  funext x
  cases hx : L x <;> simp [merge_states, split_state, hx]

def sme_state (f : State → State) (L : LabelMap) (s : State) : State :=
  merge_states (f (split_state s L .low)) (f s) L

theorem noninterferent_sme_state (L : LabelMap) (f : State → State) :
    noninterferent_state L (sme_state f L) := by
  intro s t h
  have heq := funext ((pub_equiv_split_iff L s t).mp h)
  unfold sme_state
  rw [heq]
  exact pub_equiv_merge_states _ _ _ _

theorem pub_equiv_split_state (L : LabelMap) (s : State) :
    pub_equiv L (split_state s L .low) s := by
  intro x hx
  simp [split_state, hx]

theorem merge_state_pub_equiv (L : LabelMap) (ss ps : State) (h : pub_equiv L ps ss) :
    merge_states ps ss L = ss := by
  funext x
  by_cases hx : L x = .low
  · simp [merge_states, hx, h x hx]
  · simp [merge_states, hx]

theorem transparent_sme_state (f : State → State) (L : LabelMap) (h : noninterferent_state L f)
    (s : State) : f s = sme_state f L s :=
  (merge_state_pub_equiv L _ _ (h _ _ (pub_equiv_split_state L s))).symm

theorem split_merge_public (s : State) (L : LabelMap) :
    split_state s L .low = merge_states s (fun _ => 0) L := rfl

theorem split_merge_split_public (s t : State) (L : LabelMap) :
    split_state (merge_states s t L) L .low = split_state s L .low := by
  funext x
  cases hx : L x <;> simp [split_state, merge_states, hx]

theorem split_merge_split_secret (s t : State) (L : LabelMap) :
    split_state (merge_states s t L) L .high = split_state t L .high := by
  funext x
  cases hx : L x <;> simp [split_state, merge_states, hx]

theorem merge_states_same (s : State) (L : LabelMap) : merge_states s s L = s := by
  funext x
  simp [merge_states]

theorem split_state_idem (s : State) (L : LabelMap) (l : Label) :
    split_state (split_state s L l) L l = split_state s L l := by
  funext x
  by_cases hx : L x = l <;> simp [split_state, hx]

theorem split_state_orthogonal (s : State) (L : LabelMap) (a b : Label) (hne : a ≠ b) :
    split_state (split_state s L a) L b = fun _ => 0 := by
  funext x
  by_cases hx : L x = b
  · simp [split_state, hx, Ne.symm hne]
  · simp [split_state, hx]

def noninterferent_com_R (R : Cmd → State → State → Prop) (L : LabelMap) (c : Cmd) :=
  ∀ s t s' t', pub_equiv L s t → R c s s' → R c t t' → pub_equiv L s' t'

def tsni_com_R (R : Cmd → State → State → Prop) (L : LabelMap) (c : Cmd) :=
  ∀ s t s', R c s s' → pub_equiv L s t → ∃ t', R c t t' ∧ pub_equiv L s' t'

theorem terminating_noninterferent_tsni {R : Cmd → State → State → Prop}
    {L : LabelMap} {c : Cmd} (terminates : ∀ s, ∃ t, R c s t)
    (hni : noninterferent_com_R R L c) : tsni_com_R R L c := by
  intro s t s' hs heq
  obtain ⟨t', ht⟩ := terminates t
  exact ⟨t', ht, hni s t s' t' heq hs ht⟩

end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

inductive AExp where
  | num (n : Nat)
  | var (x : String)
  | plus (a b : AExp)
  | minus (a b : AExp)
  | mult (a b : AExp)

inductive BExp where
  | yes | no
  | eq (a b : AExp)
  | neq (a b : AExp)
  | le (a b : AExp)
  | gt (a b : AExp)
  | neg (b : BExp)
  | conj (a b : BExp)

inductive Command where
  | skip
  | assign (x : String) (e : AExp)
  | seq (a b : Command)
  | branch (b : BExp) (t f : Command)
  | loop (b : BExp) (body : Command)

def aeval (s : State) : AExp → Nat
  | .num n => n
  | .var x => s x
  | .plus a b => aeval s a + aeval s b
  | .minus a b => aeval s a - aeval s b
  | .mult a b => aeval s a * aeval s b

def beval (s : State) : BExp → Bool
  | .yes => true
  | .no => false
  | .eq a b => aeval s a == aeval s b
  | .neq a b => aeval s a != aeval s b
  | .le a b => decide (aeval s a ≤ aeval s b)
  | .gt a b => decide (aeval s a > aeval s b)
  | .neg b => !(beval s b)
  | .conj a b => beval s a && beval s b

def update_state (s : State) (x : String) (v : Nat) : State := fun y => if y = x then v else s y

inductive CEval : Command → State → State → Prop where
  | skip : CEval .skip s s
  | assign : CEval (.assign x e) s (update_state s x (aeval s e))
  | seq : CEval a s t → CEval b t u → CEval (.seq a b) s u
  | ifTrue : beval s b = true → CEval a s t → CEval (.branch b a c) s t
  | ifFalse : beval s b = false → CEval c s t → CEval (.branch b a c) s t
  | whileFalse : beval s b = false → CEval (.loop b c) s s
  | whileTrue : beval s b = true → CEval c s t → CEval (.loop b c) t u → CEval (.loop b c) s u

end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

theorem ceval_deterministic {c : Command} {s t u : State} (h : CEval c s t)
    (h' : CEval c s u) : t = u := by
  induction h generalizing u <;> cases h' <;> grind

def sme_com (L : LabelMap) (c : Command) (s s' : State) :=
  ∃ ps ss, CEval c (split_state s L .low) ps ∧ CEval c s ss ∧ merge_states ps ss L = s'

abbrev noninterferent_com := noninterferent_com_R CEval
abbrev tsni_com := tsni_com_R CEval

theorem noninterferent_com_sme (L : LabelMap) (c : Command) :
    noninterferent_com_R (sme_com L) L c := by
  rintro s t _ _ heq ⟨ps, ss, hs, _, rfl⟩ ⟨pt, st, ht, _, rfl⟩
  have hsplit := funext ((pub_equiv_split_iff L s t).mp heq)
  rw [hsplit] at hs
  have hsame := ceval_deterministic hs ht
  subst pt
  exact pub_equiv_merge_states L ps ss st

theorem somewhat_transparent_sme_com {L : LabelMap} {c : Command}
    (h : noninterferent_com L c) {s s' : State} (run : sme_com L c s s') : CEval c s s' := by
  obtain ⟨ps, ss, hp, hs, rfl⟩ := run
  rw [merge_state_pub_equiv L ss ps (h _ _ _ _ (pub_equiv_split_state L s) hp hs)]
  exact hs

theorem tsni_noninterferent {L : LabelMap} {c : Command} (h : tsni_com L c) :
    noninterferent_com L c := by
  intro s t s' t' heq hs ht
  obtain ⟨u, hu, hequ⟩ := h s t s' hs heq
  exact ceval_deterministic hu ht ▸ hequ

theorem tsni_transparent_sme_com {L : LabelMap} {c : Command} (h : tsni_com L c)
    (s s' : State) : CEval c s s' ↔ sme_com L c s s' := by
  symm
  constructor
  · exact somewhat_transparent_sme_com (tsni_noninterferent h)
  · intro hs
    obtain ⟨ps, hp, heq⟩ := h _ _ _ hs (pub_equiv_sym (pub_equiv_split_state L s))
    exact ⟨ps, s', hp, hs, merge_state_pub_equiv L s' ps (pub_equiv_sym heq)⟩

def assigned_in : Command → String → Bool
  | .skip, _ => false
  | .assign x _, y => x == y
  | .seq a b, x | .branch _ a b, x => assigned_in a x || assigned_in b x
  | .loop _ c, x => assigned_in c x

end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

theorem example1_sme_insecure_f : sme 0 insecure_f 0 0 = (1, 0) := rfl
theorem example2_sme_insecure_f : sme 0 insecure_f 0 1 = (1, 2) := rfl
theorem example3_sme_insecure_f : sme 0 insecure_f 1 1 = (1, 3) := rfl
theorem constant_sme_insecure_f (pi si : Nat) : (sme 0 insecure_f pi si).1 = 1 := rfl

def another_insecure_f (pi si : Nat) := (pi + si, pi + si)
theorem sme_another_insecure_f (pi si : Nat) : sme 0 another_insecure_f pi si = (pi, pi + si) := rfl

def another_insecure_f2 (pi si : Nat) := (if si = 0 then 2*pi else pi, pi+si)
theorem sme_another_insecure_f2 (pi si : Nat) : sme 0 another_insecure_f2 pi si = (2*pi, pi+si) := by
  sorry

def another_insecure_f3 (pi si : Nat) := (if si = pi then si*pi else pi, pi+si)
theorem sme_another_insecure_f3 (pi si : Nat) : sme 0 another_insecure_f3 pi si = (pi, pi+si) := by
  sorry

def tid (s : State) := s
theorem noninterferent_tid (L : LabelMap) : noninterferent_state L tid := fun _ _ h => h

def LXP (x : String) : Label := if x = "X" then .low else .high
def LZP (x : String) : Label := if x = "Z" then .low else .high

theorem LXP_public (x : String) : LXP x = .low → x = "X" := by
  by_cases hx : x = "X" <;> simp [LXP, hx]

theorem LZP_public (x : String) : LZP x = .low → x = "Z" := by
  by_cases hx : x = "Z" <;> simp [LZP, hx]

def tconstX (c : Nat) (s : State) := update_state s "X" c

theorem noninterferent_tconstX (c : Nat) : noninterferent_state LXP (tconstX c) := by
  intro s t _ x hx
  simp [tconstX, update_state, LXP_public x hx]

def tincX (s : State) := update_state s "X" (s "X" + 1)
def tincY (s : State) := update_state s "Y" (s "Y" + 1)

theorem noninterferent_tincX : noninterferent_state LXP tincX := by
  sorry
theorem noninterferent_tincY : noninterferent_state LXP tincY := by
  sorry

def tYtoX (s : State) := update_state s "X" (s "Y")
def tXtimesYtoX (s : State) := update_state s "X" (s "X" * s "Y")
theorem interferent_tXtimesYtoX : ¬ noninterferent_state LXP tXtimesYtoX := by
  sorry

def cinterp : Command → State → State
  | .skip, s => s
  | .assign x a, s => update_state s x (aeval s a)
  | .seq c d, s => cinterp d (cinterp c s)
  | .branch b c d, s => if beval s b then cinterp c s else cinterp d s
  | .loop _ _, s => s

def noninterferent_no_while (L : LabelMap) (c : Command) := noninterferent_state L (cinterp c)

def sme_no_while (c : Command) (L : LabelMap) := sme_state (cinterp c) L
theorem noninterferent_sme_no_while (c : Command) (L : LabelMap) :
    noninterferent_state L (sme_no_while c L) := noninterferent_sme_state _ _

theorem transparent_sme_no_while (c : Command) (L : LabelMap) (h : noninterferent_no_while L c)
    (s : State) : cinterp c s = sme_no_while c L s := transparent_sme_state _ _ h _

theorem sme_com_YtoX :
    sme_com LXP (.assign "X" (.var "Y")) (update_state (fun _ => 0) "Y" 5)
       (update_state (update_state (fun _ => 0) "Y" 5) "X" 0) := by
  sorry

theorem tsni_incX : tsni_com LXP (.assign "X" (.plus (.var "X") (.num 1))) := by
  sorry

end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

def tXplusYtoX (s : State) := update_state s "X" (s "X" + s "Y")
theorem sme_state_tXplusYtoX : sme_state tXplusYtoX LXP = tid := by
  sorry

def secure_com : Command :=
  .seq (.assign "X" (.plus (.var "X") (.num 1)))
       (.assign "Y" (.plus (.minus (.var "X") (.num 1)) (.mult (.var "Y") (.num 2))))

def secure_ex1 : Command := .seq (.assign "Y" (.minus (.var "Y") (.num 1))) (.assign "X" (.num 1))
theorem noninterferent_secure_ex1 : noninterferent_no_while LXP secure_ex1 := by
  sorry

def secure_ex2 : Command := .branch (.eq (.var "X") (.num 0))
  (.assign "X" (.plus (.var "X") (.num 5))) (.assign "Y" (.var "X"))
theorem noninterferent_secure_ex2 : noninterferent_no_while LXP secure_ex2 := by
  sorry

def insecure_com_explicit : Command :=
  .seq (.assign "X" (.mult (.var "Y") (.var "X"))) (.assign "Y" (.minus (.var "Y") (.num 1)))
theorem interferent_insecure_com_explicit : ¬ noninterferent_no_while LXP insecure_com_explicit := by
  sorry

def insecure_com_implicit : Command := .branch (.eq (.var "Y") (.num 42))
  (.assign "X" (.minus (.var "X") (.num 1))) (.assign "Y" (.mult (.num 2) (.var "Y")))
theorem interferent_insecure_com_implicit : ¬ noninterferent_no_while LXP insecure_com_implicit := by
  sorry

theorem noninterferent_incX : noninterferent_com LXP (.assign "X" (.plus (.var "X") (.num 1))) := by
  sorry
theorem interferent_YtoX_com : ¬ noninterferent_com LXP (.assign "X" (.var "Y")) := by
  sorry

def fact_in_coq : Command :=
  .seq (.assign "Z" (.var "X")) (.seq (.assign "Y" (.num 1))
     (.loop (.neq (.var "Z") (.num 0))
       (.seq (.assign "Y" (.mult (.var "Y") (.var "Z")))
             (.assign "Z" (.minus (.var "Z") (.num 1))))))

theorem noninterferent_fact_in_coq_LXP : noninterferent_com LXP fact_in_coq := by
  sorry
theorem noninterferent_fact_in_coq_LZP : noninterferent_com LZP fact_in_coq := by
  sorry

def termination_leak : Command := .branch (.eq (.var "Y") (.num 0)) (.loop .yes .skip) .skip

end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

theorem LXPX : LXP "X" = .low := rfl

theorem label_eqb_refl (l : Label) : (l == l) = true := by cases l <;> rfl

theorem label_eqb_eq (a b : Label) : (a == b) = true ↔ a = b := by
  cases a <;> cases b <;> decide

theorem label_eqb_neq (a b : Label) : (a == b) = false ↔ a ≠ b := by
  cases a <;> cases b <;> decide

theorem split_state_public_id (s : State) (L : LabelMap) (x : String) (hx : L x = .low) :
    split_state s L .low x = s x := by simp [split_state, hx]

theorem split_state_secret_zero (s : State) (L : LabelMap) (x : String) (hx : L x = .high) :
    split_state s L .low x = 0 := by simp [split_state, hx]

theorem merge_states_update_pub_fst (L : LabelMap) (x : String) (v : Nat) (s t : State)
    (hx : L x = .low) :
    merge_states (update_state s x v) t L = update_state (merge_states s t L) x v := by
  funext y
  by_cases hy : y = x <;> simp [merge_states, update_state, hy, hx]

theorem merge_states_update_pub_snd (L : LabelMap) (x : String) (v : Nat) (s t : State)
    (hx : L x = .low) : merge_states s (update_state t x v) L = merge_states s t L := by
  funext y
  by_cases hy : y = x <;> simp [merge_states, update_state, hy, hx]

theorem merge_states_update_sec_fst (L : LabelMap) (x : String) (v : Nat) (s t : State)
    (hx : L x = .high) : merge_states (update_state s x v) t L = merge_states s t L := by
  funext y
  by_cases hy : y = x <;> simp [merge_states, update_state, hy, hx]

theorem merge_states_update_sec_snd (L : LabelMap) (x : String) (v : Nat) (s t : State)
    (hx : L x = .high) :
    merge_states s (update_state t x v) L = update_state (merge_states s t L) x v := by
  funext y
  by_cases hy : y = x <;> simp [merge_states, update_state, hy, hx]

theorem merge_states_update_pub (L : LabelMap) (x : String) (v w : Nat) (s t : State)
    (hx : L x = .low) :
    merge_states (update_state s x v) (update_state t x w) L = update_state (merge_states s t L) x v := by
  rw [merge_states_update_pub_fst _ _ _ _ _ hx, merge_states_update_pub_snd _ _ _ _ _ hx]

theorem merge_states_update_sec (L : LabelMap) (x : String) (v w : Nat) (s t : State)
    (hx : L x = .high) :
    merge_states (update_state s x v) (update_state t x w) L = update_state (merge_states s t L) x w := by
  rw [merge_states_update_sec_fst _ _ _ _ _ hx, merge_states_update_sec_snd _ _ _ _ _ hx]

/-- 상태에서 공개·비공개 부분을 분리하면 공개 상태 동치는 순수 함수의 공개 출력 동치가 된다. -/
theorem noninterferent_state_ni (L : LabelMap) (f : State → State) :
    noninterferent_state L f ↔ noninterferent (split_state_fun L f) := by
  constructor
  · intro h p s t
    exact funext ((pub_equiv_split_iff L _ _).mp (h _ _ (pub_equiv_merge_states L p s t)))
  · intro h s t heq
    have hp := funext ((pub_equiv_split_iff L _ _).mp heq)
    have hh := h (split_state s L .low) (split_state s L .high) (split_state t L .high)
    change split_state (f (merge_states (split_state s L .low) (split_state s L .high) L)) L .low =
           split_state (f (merge_states (split_state s L .low) (split_state t L .high) L)) L .low at hh
    rw [merge_states_split_state, hp, merge_states_split_state] at hh
    exact (pub_equiv_split_iff L _ _).mpr (congrFun hh)

def merge_state_fun (L : LabelMap) (f : State → State → State × State) (s : State) : State :=
  let parts := f (split_state s L .low) (split_state s L .high)
  merge_states parts.1 parts.2 L

theorem split_sme_state_sme (L : LabelMap) (f : State → State) :
    split_state_fun L (sme_state f L) = sme (fun _ => 0) (split_state_fun L f) := by
  funext p s
  apply Prod.ext <;> simp [split_state_fun, sme_state, sme, split_merge_split_public,
    split_merge_split_secret, ← split_merge_public]

theorem interferent_YtoX : ¬ noninterferent_state LXP tYtoX := by
  intro h
  let s : State := fun _ => 0
  let t : State := update_state s "Y" 1
  have hp : pub_equiv LXP s t := by
    intro x hx
    rw [LXP_public x hx]
    rfl
  have bad : (0 : Nat) = 1 := h s t hp "X" LXPX
  contradiction

end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

def insecure_com1 : Command :=
  .seq (.assign "X" (.plus (.var "Y") (.num 1)))
       (.assign "Y" (.plus (.minus (.var "X") (.num 1)) (.mult (.var "Y") (.num 2))))

def insecure_com2 : Command := .branch (.eq (.var "Y") (.num 0))
  (.assign "Y" (.num 42)) (.assign "X" (.plus (.var "X") (.num 1)))

theorem noninterferent_secure_com : noninterferent_no_while LXP secure_com := by
  intro s t h x hx
  rw [LXP_public x hx]
  change s "X" + 1 = t "X" + 1
  rw [h "X" LXPX]

theorem interferent_insecure_com1 : ¬ noninterferent_no_while LXP insecure_com1 := by
  intro h
  let s : State := fun _ => 0
  let t : State := update_state s "Y" 1
  have hp : pub_equiv LXP s t := by
    intro x hx
    rw [LXP_public x hx]
    rfl
  have bad : (1 : Nat) = 2 := h s t hp "X" LXPX
  contradiction

theorem interferent_insecure_com2 : ¬ noninterferent_no_while LXP insecure_com2 := by
  intro h
  let s : State := fun _ => 0
  let t : State := update_state s "Y" 1
  have hp : pub_equiv LXP s t := by
    intro x hx
    rw [LXP_public x hx]
    rfl
  have bad : (0 : Nat) = 1 := h s t hp "X" LXPX
  contradiction

theorem sme_state_update_pub (x : String) (e : State → Nat) (L : LabelMap) (s : State)
    (hx : L x = .low) :
    sme_state (fun t => update_state t x (e t)) L s = update_state s x (e (split_state s L .low)) := by
  unfold sme_state
  rw [merge_states_update_pub _ _ _ _ _ _ hx, merge_state_pub_equiv L s _ (pub_equiv_split_state L s)]

theorem sme_state_tYtoX : sme_state tYtoX LXP = tconstX 0 := by
  funext s
  exact sme_state_update_pub "X" (fun t => t "Y") LXP s LXPX

theorem merge_sme_state_sme (L : LabelMap) (f : State → State → State × State) :
    sme_state (merge_state_fun L f) L = merge_state_fun L (sme (fun _ => 0) f) := by
  funext s x
  cases hx : L x <;>
    simp [sme_state, merge_state_fun, merge_states, sme, hx, split_state_idem,
      split_state_orthogonal s L .low .high (by decide)]

end SoftwareFoundation.SECF

namespace SoftwareFoundation.SECF

theorem ceval_preserves_unassigned {c : Command} {s t : State} (x : String) (run : CEval c s t) :
    assigned_in c x = false → s x = t x := by
  induction run with
  | skip | whileFalse => exact fun _ => rfl
  | assign =>
      intro hx
      simp [assigned_in] at hx
      simp [update_state, Ne.symm hx]
  | seq _ _ ha hb =>
      intro h
      simp [assigned_in] at h
      exact (ha h.1).trans (hb h.2)
  | ifTrue _ _ ha =>
      intro h
      simp [assigned_in] at h
      exact ha h.1
  | ifFalse _ _ hb =>
      intro h
      simp [assigned_in] at h
      exact hb h.2
  | whileTrue _ _ _ ha hb =>
      intro h
      exact (ha h).trans (hb h)

theorem fact_in_coq_preserves_X {s t : State} (h : CEval fact_in_coq s t) : s "X" = t "X" :=
  ceval_preserves_unassigned _ h rfl

private theorem ends_with_false_guard {c : Command} {s t : State} (h : CEval c s t) :
    ∀ b body, c = .loop b body → beval t b = false := by
  induction h <;> intro b body heq <;> cases heq
  · assumption
  · rename_i ih
    exact ih _ _ rfl

theorem while_ends_guard_false {b : BExp} {c : Command} {s t : State} (h : CEval (.loop b c) s t) :
    beval t b = false := ends_with_false_guard h b c rfl

def subtract_slowly_body : Command :=
  .seq (.assign "Z" (.minus (.var "Z") (.num 1))) (.assign "X" (.minus (.var "X") (.num 1)))

def subtract_slowly : Command := .loop (.neq (.var "X") (.num 0)) subtract_slowly_body

theorem subtract_slowly_leaves_X_eq_0 {s t : State} (h : CEval subtract_slowly s t) : t "X" = 0 := by
  simpa [beval, aeval] using while_ends_guard_false h

theorem noninterferent_subtract_slowly_LXP : noninterferent_com LXP subtract_slowly := by
  intro s t u v _ hs ht x hx
  rw [LXP_public x hx, subtract_slowly_leaves_X_eq_0 hs, subtract_slowly_leaves_X_eq_0 ht]

theorem fact_in_coq_leaves_Z_eq_0 {s t : State} (h : CEval fact_in_coq s t) : t "Z" = 0 := by
  cases h with
  | seq _ tail =>
      cases tail with
      | seq _ loopRun => simpa [beval, aeval] using while_ends_guard_false loopRun

theorem tini_secure_termination_leak : noninterferent_com LXP termination_leak := by
  intro s t u v heq hs ht x hx
  rw [LXP_public x hx]
  exact (ceval_preserves_unassigned "X" hs rfl).symm.trans
    ((heq "X" LXPX).trans (ceval_preserves_unassigned "X" ht rfl))

theorem tsni_insecure_termination_leak : ¬ tsni_com LXP termination_leak := by
  intro h
  let s : State := update_state (fun _ => 0) "Y" 1
  let t : State := fun _ => 0
  have hs : CEval termination_leak s s := .ifFalse rfl .skip
  have eq : pub_equiv LXP s t := by
    intro x hx
    rw [LXP_public x hx]
    rfl
  obtain ⟨_, ht, _⟩ := h s t s hs eq
  cases ht with
  | ifTrue _ run =>
      have bad : true = false := while_ends_guard_false run
      contradiction
  | ifFalse hb _ =>
      have bad : true = false := hb
      contradiction

theorem noninterferent_not_tsni : ¬ ∀ L c, noninterferent_com L c → tsni_com L c :=
  fun h => tsni_insecure_termination_leak (h _ _ tini_secure_termination_leak)

/-- 첫 실행은 종료한다. 두 번째 실행은 같은 공개 입력을 받지만 비공개 변수 Y 때문에 반복한다. -/
def counter : Command := .seq (.loop (.eq (.var "Y") (.num 1)) .skip) (.assign "X" (.num 1))
def s1 : State := update_state (update_state (fun _ => 0) "Y" 0) "X" 0
def s2 : State := update_state (update_state (fun _ => 0) "Y" 1) "X" 0
def s1' : State := update_state s1 "X" 1

theorem counter_s1_terminates_s1' : CEval counter s1 s1' := .seq (.whileFalse rfl) .assign

theorem counter_s2_loops (s' : State) : ¬ CEval counter s2 s' := by
  intro h
  cases h with
  | seq run _ =>
      have y := ceval_preserves_unassigned "Y" run rfl
      have guard := while_ends_guard_false run
      simp [beval, aeval, ← y, s2, update_state] at guard

theorem initial_pub_equiv : pub_equiv LXP s1 s2 := by
  intro x hx
  rw [LXP_public x hx]
  rfl

theorem not_tsni_counter : ¬ tsni_com LXP counter := by
  intro h
  obtain ⟨t, run, _⟩ := h _ _ _ counter_s1_terminates_s1' initial_pub_equiv
  exact counter_s2_loops t run

theorem sme_counter_s1_terminates_s1' : sme_com LXP counter s1 s1' := by
  have hs : split_state s1 LXP .low = s1 := by
    funext x
    by_cases hx : x = "X" <;> by_cases hy : x = "Y" <;> simp [split_state, s1, LXP, update_state, hx, hy]
  exact ⟨s1', s1', (by rw [hs]; exact counter_s1_terminates_s1'), counter_s1_terminates_s1', merge_states_same _ _⟩

theorem sme_counter_s2_loops (t : State) : ¬ sme_com LXP counter s2 t := by
  rintro ⟨_, u, _, run, _⟩
  exact counter_s2_loops u run

theorem not_tsni_sme_com : ¬ tsni_com_R (sme_com LXP) LXP counter := by
  intro h
  obtain ⟨t, run, _⟩ := h _ _ _ sme_counter_s1_terminates_s1' initial_pub_equiv
  exact sme_counter_s2_loops t run

end SoftwareFoundation.SECF
