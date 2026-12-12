import SoftwareFoundation.«06_SLF».ch05_Triples

namespace SLF.Rules

-- (** * Rules: Reasoning Rules for Term Constructs *)
-- * Rules: 항의 구문별 추론 규칙
-- 
-- Set Implicit Arguments.
-- 
-- From SLF Require Export LibSepReference.
-- From SLF Require Basic.
-- 
-- Implicit Types n : int.
-- Implicit Types t : trm.
-- Implicit Types r v : val.
-- Implicit Types p : loc.
-- Implicit Types H : hprop.
-- Implicit Types Q : val->hprop.
-- 
-- (* ################################################################# *)
-- (** * First Pass *)
-- * 기본 내용
-- 
-- (** This chapter establishes the remaining reasoning rules of Separation Logic:
--     rules for reasoning about each language construct, and rules for reasoning
--     about primitive operations. All these reasoning rules are expressed using
--     the predicate [triple], and are proved with respect to the formal semantics
--     captured by the predicate [eval] introduced in the previous chapter
--     ([Triples]). Throughout the chapter, one needs to have in mind the
--     definition of [triple]:
-- 이 장에서는 분리 논리에서 아직 다루지 않은 규칙, 즉 각 언어 구문과 기본 연산을 다루는 추론
-- 규칙을 확립한다. 모두 [triple] 술어로 표현하며, 앞 장([Triples])에서 도입한 [eval] 술어의 형식
-- 의미론을 바탕으로 증명한다. 이 장을 읽는 동안에는 다음 [triple]의 정의를 염두에 두자.
-- 
--     Definition triple (t:trm) (H:hprop) (Q:val->hprop) : Prop :=
--       forall s, H s -> eval s t Q.
-- 
--     After establishing the reasoning rules, we present an example proof of a
--     concrete program, using directly these reasoning rules, as opposed to using
--     high-level "x-tactics" as in the first two chapters. This example proof
--     reveals the proof patterns employed by the x-tactics. It also motivates the
--     introduction of the x-tactics to avoid the tedious, repetitive proof
--     patterns. *)
-- 추론 규칙을 확립한 다음에는 처음 두 장에서처럼 고수준의 ‘x-전술’을 쓰지 않고 규칙을 직접 적용해
-- 구체적인 프로그램을 증명한다. 이 예제를 보면 x-전술이 어떤 증명 패턴을 사용하는지, 그리고
-- 지루하게 반복되는 패턴을 피하려고 왜 x-전술을 도입하는지 알 수 있다.
-- 
-- (* ================================================================= *)
-- (** ** Rules for Term Constructors *)
-- ** 항 생성자의 규칙
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Sequences *)
-- *** 순차 실행
-- 
-- (** The Separation Logic reasoning rule for a sequence [t1;t2] is essentially
--     the same as that from Hoare logic. In the rule shown below, the underscore
--     symbol indicates that the output value produced by [t1] is irrelevant to the
--     semantics, as captured by the rule [eval_seq].
-- 순차 실행 [t1;t2]의 분리 논리 추론 규칙은 호어 논리의 규칙과 본질적으로 같다. 아래 규칙의 밑줄은
-- [t1]이 내놓는 값이 순차 실행의 의미에 관여하지 않는다는 뜻이다. [eval_seq] 규칙에도 이 점이
-- 반영되어 있다.
-- 
--       {H} t1 {fun _ => H1}     {H1} t2 {Q}
--       ------------------------------------
--               {H} (t1;t2) {Q}
-- 
--     The Rocq statement corresponding to the above rule is: *)
-- 위 규칙에 대응하는 Rocq 명제는 다음과 같다.
-- 
-- Lemma triple_seq : forall t1 t2 H Q H1,
--   triple t1 H (fun _ => H1) ->
--   triple t2 H1 Q ->
--   triple (trm_seq t1 t2) H Q.

open SLF.Triples SLF.Hprop
theorem triple_seq {a b P Q} {I : HProp Val}
    (first : triple a P (fun _ => I)) (next : triple b I Q) :
    triple (.seq a b) P Q :=
  fun s hs => Eval.seq (first s hs) (fun _ h hi => next h hi)

-- 
-- (** **** Exercise: 2 stars, standard, especially useful (triple_seq)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (triple_seq)
-- 
--     Prove [triple_seq] by unfolding [triple] and using [eval_seq]. *)
-- [triple]의 정의를 펼치고 [eval_seq]를 사용해 [triple_seq]를 증명하라.
-- 
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Let-Bindings *)
-- *** let 바인딩
-- 
-- (** Next, we present the reasoning rule for let-bindings. Here again, there is
--     nothing specific to Separation Logic: the rule is exactly the same as in
--     Hoare Logic. The rule for a [let]-binding [let x = t1 in t2] could be
--     stated, informally, in the form:
-- 다음은 let 바인딩의 추론 규칙이다. 이번에도 분리 논리에만 있는 특징은 없으며 호어 논리의 규칙과
-- 정확히 같다. [let] 바인딩 [let x = t1 in t2]의 규칙을 비형식적으로 쓰면 다음과 같다.
-- 
--       {H} t1 {Q1}     (forall x, {Q1 x} t2 {Q})
--       -----------------------------------------
--             {H} (let x = t1 in t2) {Q}
-- 
--    However, this presentation confuses the [x] that denotes a program variable
--    in [let x = t1 in t2], and the [x] that denotes a universally quantified Rocq
--    value. The correct statement involves a substitution from the variable [x] to
--    a value quantified as [forall (v:val)].
-- 하지만 이 표기는 [let x = t1 in t2]의 프로그램 변수 [x]와 전칭 양화된 Rocq 값을 가리키는 [x]를
-- 혼동하게 한다. 정확한 규칙에서는 변수 [x]를 [forall (v:val)]로 양화한 값으로 치환한다.
-- 
--       {H} t1 {Q1}     (forall v, {Q1 v} (subst x v t2) {Q})
--       -----------------------------------------------------
--                 {H} (let x = t1 in t2) {Q}
-- 
--    The corresponding Rocq statement is thus. *)
-- 따라서 Rocq로 작성한 명제는 다음과 같다.
-- 
-- Lemma triple_let : forall x t1 t2 Q1 H Q,
--   triple t1 H Q1 ->
--   (forall v1, triple (subst x v1 t2) (Q1 v1) Q) ->
--   triple (trm_let x t1 t2) H Q.
-- Proof using. introv M1 M2 Hs. applys* eval_let. Qed.

theorem triple_let {x a b P Q} {R : Post} (first : triple a P R)
    (next : ∀ v, triple (subst x v b) (R v) Q) : triple (.letE x a b) P Q :=
  fun s hs => Eval.letE (first s hs) (fun v h hr => next v h hr)

-- 
-- (** When we carry out proofs in practice, the application of the rule
--     [triple_let] produces a second sub-goal of the form, e.g.:
--     [forall v1, triple (subst "a" v1 rest_of_the_program) (post1 v1) post2],
--     where "a" denotes the name of the program variable that was bound by the
--     let-binding in the original source code. At this point, the user would
--     typically type [intros a], to introduce the Rocq variable [v1] under the same
--     name that it had in the source code. This operations produces:
--     [triple (subst "a" a rest_of_the_program) (post1 a) post2]. At that point,
--     the user may call [simpl] to effectively replace all occurences of the
--     program variable ["a"] with the Rocq variable [a] of type [val]. Doing so
--     produces: [triple rest_of_the_program_updated (post1 a) post2], where
--     [rest_of_the_program_updated] refers to the Rocq variable [a]. This process
--     will be illustrated in the proof of [triple_incr] further on. *)
-- 실제 증명에서 [triple_let]을 적용하면 두 번째 하위 목표는 가령
-- [forall v1, triple (subst "a" v1 rest_of_the_program) (post1 v1) post2] 형태가 된다. 여기서
-- "a"는 원래 소스 코드의 let 바인딩으로 묶은 프로그램 변수의 이름이다. 보통 이 시점에 [intros a]를
-- 입력해 Rocq 변수 [v1]을 소스 코드와 같은 이름으로 도입한다. 그러면
-- [triple (subst "a" a rest_of_the_program) (post1 a) post2]를 얻는다. 이제 [simpl]을 호출하면
-- 프로그램 변수 ["a"]가 나타나는 모든 자리를 [val] 타입의 Rocq 변수 [a]로 바꿀 수 있다. 결과는
-- [triple rest_of_the_program_updated (post1 a) post2]이며, [rest_of_the_program_updated] 안에서는
-- Rocq 변수 [a]를 참조한다. 뒤에서 [triple_incr]를 증명하면서 이 과정을 살펴본다.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Conditionals *)
-- *** 조건문
-- 
-- (** The rule for a conditional is, again, exactly like in Hoare logic.
-- 조건문의 규칙 역시 호어 논리에서와 정확히 같다.
-- 
--       b = true -> {H} t1 {Q}     b = false -> {H} t2 {Q}
--       --------------------------------------------------
--                {H} (if b then t1 in t2) {Q}
-- 
--   The corresponding Rocq statement is: *)
-- 이에 대응하는 Rocq 명제는 다음과 같다.
-- 
theorem triple_if_case (b : Bool) {t e P Q} (yes : b = true → triple t P Q)
    (no : b = false → triple e P Q) : triple (.ite (.val (.bool b)) t e) P Q := by
  cases b with
  | false => exact fun s hs => Eval.ite (no rfl s hs)
  | true => exact fun s hs => Eval.ite (yes rfl s hs)

-- Lemma triple_if_case : forall b t1 t2 H Q,
--   (b = true -> triple t1 H Q) ->
--   (b = false -> triple t2 H Q) ->
--   triple (trm_if (val_bool b) t1 t2) H Q.
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (triple_if_case)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (triple_if_case)
-- 
--     Prove [triple_if_case] by unfolding [triple] and using [eval_if]. Hint: use
--     the tactic [case_if] to perform a case analysis. *)
-- [triple]의 정의를 펼치고 [eval_if]를 사용해 [triple_if_case]를 증명하라. 힌트: [case_if] 전술로
-- 경우를 나누어라.
-- 
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** The two premises of the rule for if-statements may be factorized into a
--     single one using Rocq's conditional construct, as in [eval_if]. *)
-- [eval_if]에서처럼 Rocq의 조건식을 사용하면 if 문의 규칙에 있는 두 전제를 하나로 합칠 수 있다.
-- 
-- Lemma triple_if : forall (b:bool) t1 t2 H Q,
--   triple (if b then t1 else t2) H Q ->
--   triple (trm_if b t1 t2) H Q.
-- Proof using. introv M Hs. applys* eval_if. Qed.

theorem triple_if (b : Bool) {t e P Q} (h : triple (if b then t else e) P Q) :
    triple (.ite (.val (.bool b)) t e) P Q := fun s hs => Eval.ite (h s hs)

-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Values *)
-- *** 값
-- 
-- (** The triple specifying the behavior of a value [v] can be written as a triple
--     with an empty precondition and a postcondition asserting that the result
--     value [r] is equal to [v], in the empty heap. Formally:
-- 값 [v]의 동작은 빈 사전조건과 ‘힙이 비어 있고 반환값 [r]이 [v]와 같다’는 사후조건을 갖는
-- 트리플로 명세할 수 있다. 형식적으로 쓰면 다음과 같다.
-- 
--      ----------------------------
--       {\[]} v {fun r => \[r = v]}
-- 
--     In practice, however, it is more convenient to work with a judgment whose
--     conclusion has the form [{H} v {Q}], for an arbitrary precondition [H] and
--     postcondition [Q].
-- 실제로는 임의의 사전조건 [H]와 사후조건 [Q]에 대해 결론이 [{H} v {Q}] 형태인 판단을 쓰는 편이 더
-- 편리하다.
-- 
--       H ==> Q v
--       ---------
--       {H} v {Q}
-- 
--     The Rocq statement of the rule for values is thus as follows. *)
-- 따라서 값에 대한 규칙을 Rocq로 작성하면 다음과 같다.
-- 
-- Lemma triple_val : forall v H Q,
--   H ==> Q v ->
--   triple (trm_val v) H Q.
-- Proof using. introv M Hs. applys* eval_val. Qed.

theorem triple_val_of_entails (v : Val) {P : HProp Val} {Q : Post}
    (h : SLF.Himpl.himpl P (Q v)) : triple (.val v) P Q := fun s hs => Eval.val (h s hs)

theorem triple_val (v : Val) (Q : Post) : triple (.val v) (Q v) Q := fun _ hv => Eval.val hv

-- 
-- (** It may not be obvious at first sight why [triple_val] is equivalent to the
--     "minimalistic" rule [{\[]} v {fun r => \[r = v]}]. Let us prove the
--     equivalence. *)
-- 처음 보면 [triple_val]이 ‘최소한의’ 규칙 [{\[]} v {fun r => \[r = v]}]와 왜 동치인지 분명하지
-- 않을 수 있다. 두 규칙이 동치임을 증명해 보자.
-- 
-- (** **** Exercise: 1 star, standard, especially useful (triple_val_minimal)
-- **** 연습문제: 별 1개, 표준, 특히 유용 (triple_val_minimal)
-- 
--     Prove that the first rule for values is derivable from [triple_val]. Hint:
--     use the tactic [xsimpl] to conclude the proof. *)
-- [triple_val]에서 값에 대한 첫 번째 규칙을 유도할 수 있음을 증명하라. 힌트: [xsimpl] 전술로
-- 증명을 마무리하라.
-- 
theorem triple_val_minimal (v : Val) : triple (.val v) hempty (fun r => hpure (r = v)) :=
  fun _ hs => Eval.val ⟨hs, rfl⟩

theorem triple_val' (v : Val) {P : HProp Val} {Q : Post} (pre : SLF.Himpl.himpl P (Q v)) :
    triple (.val v) P Q := fun s hs => Eval.val (pre s hs)

-- Lemma triple_val_minimal : forall v,
--   triple (trm_val v) \[] (fun r => \[r = v]).
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (triple_val')
-- **** 연습문제: 별 2개, 표준, 특히 유용 (triple_val')
-- 
--     More interestingly, prove that [triple_val] is derivable from
--     [triple_val_minimal]. Concretely, your goal is to prove [triple_val']
--     without unfolding the definition of [triple]. Use [triple_conseq_frame],
--     [triple_val_minimal], and [xsimpl]. *)
-- 이번에는 반대로 [triple_val_minimal]에서 [triple_val]을 유도할 수 있음을 증명하라. 구체적인
-- 목표는 [triple]의 정의를 펼치지 않고 [triple_val']를 증명하는 것이다. [triple_conseq_frame],
-- [triple_val_minimal], [xsimpl]을 사용하라.
-- 
-- Lemma triple_val' : forall v H Q,
--   H ==> Q v ->
--   triple (trm_val v) H Q.
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 4 stars, standard, especially useful (triple_let_val)
-- **** 연습문제: 별 4개, 표준, 특히 유용 (triple_let_val)
-- 
--     Consider a term of the form [let x = v1 in t2], that is, where the argument
--     of the let-binding is already a value. State and prove a reasoning rule of
--     the form:
-- [let x = v1 in t2]처럼 let 바인딩의 인자가 이미 값인 항을 생각해 보자. 다음 형태의 추론 규칙을
-- 작성하고 증명하라.
-- 
--       Lemma triple_let_val : forall x v1 t2 H Q,
--         ... ->
--         triple (trm_let x v1 t2) H Q.
-- *)
-- 
-- (* FILL IN HERE *)
-- 
-- (** [] *)
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Function Definitions *)
-- *** 함수 정의
-- 
-- (** Recall from the previous chapter the distinction between [val_fun x t1],
--     which denotes a closed value, and [trm_fun x t1], which corresponds to a
--     term that may contain free variables. By the time the evaluation of a
--     program reaches a [trm_fun], all its free variables should have been
--     substituted by values. At this point, the rule [eval_fun] reduces the
--     [trm_fun] into a [val_fun].
-- 앞 장에서 구분한 [val_fun x t1]과 [trm_fun x t1]을 떠올려 보자. 전자는 닫힌 값이고 후자는 자유
-- 변수를 포함할 수 있는 항이다. 프로그램 평가가 [trm_fun]에 도달했을 때는 모든 자유 변수가 이미
-- 값으로 치환되어 있어야 한다. 이때 [eval_fun] 규칙이 [trm_fun]을 [val_fun]으로 축약한다.
-- 
--     We need a rule in the program logic to mimic this transition from [trm_fun]
--     to [val_fun]. We have two ways to state this rule, similar to the two ways
--     of stating the rule for reasoning about values. The first possibility is to
--     consider a rule with an empty precondition.
-- 프로그램 논리에서도 [trm_fun]에서 [val_fun]으로의 전이에 대응하는 규칙이 필요하다. 값에 대한
-- 규칙과 마찬가지로 두 가지 방식으로 쓸 수 있다. 첫 번째는 빈 사전조건을 사용하는 것이다.
-- 
--      ------------------------------------------------------
--       {\[]} (trm_fun x t1) {fun r => \[r = val_fun x t1]}
-- 
--   The second possibility, which leads to a more practical rule, features a
--   conclusion of the form [{H} (trm_fun x t1) {Q}], with [H] and [Q]
--   unconstrained. The resulting rule, [triple_fun] is structured similarly to
--   [triple_val]. *)
-- 두 번째 방식은 [H]와 [Q]에 제약을 두지 않고 결론을 [{H} (trm_fun x t1) {Q}] 형태로 쓰는 것이다.
-- 이 편이 실제로 쓰기 편하며, 이렇게 얻은 규칙 [triple_fun]의 구조는 [triple_val]과 비슷하다.
-- 
-- Lemma triple_fun : forall x t1 H Q,
--   H ==> Q (val_fun x t1) ->
--   triple (trm_fun x t1) H Q.
-- Proof using. introv M Hs. applys* eval_fun. Qed.

theorem triple_fun_of_entails (x : String) (t : Term) {P : HProp Val} {Q : Post}
    (h : SLF.Himpl.himpl P (Q (.fn x t))) : triple (.fn x t) P Q :=
  fun s hs => Eval.fn (h s hs)

theorem triple_fun (x : String) (t : Term) (Q : Post) : triple (.fn x t) (Q (.fn x t)) Q :=
  fun _ hv => Eval.fn hv

-- 
-- (** This reasoning rules for functions generalizes to recursive functions. A
--     term describing a recursive function is written [trm_fix f x t1], and the
--     corresponding value is written [val_fix f x t1]. *)
-- 이 함수 추론 규칙은 재귀 함수로 일반화된다. 재귀 함수를 기술하는 항은 [trm_fix f x t1]로 쓰며
-- 대응하는 값은 [val_fix f x t1]로 쓴다.
-- 
-- Lemma triple_fix : forall f x t1 H Q,
--   H ==> Q (val_fix f x t1) ->
--   triple (trm_fix f x t1) H Q.
-- Proof using. introv M Hs. applys* eval_fix. Qed.

theorem triple_fix_of_entails (f x : String) (t : Term) {P : HProp Val} {Q : Post}
    (h : SLF.Himpl.himpl P (Q (.fix f x t))) : triple (.fix f x t) P Q :=
  fun s hs => Eval.fix (h s hs)

theorem triple_fix (f x : String) (t : Term) (Q : Post) :
    triple (.fix f x t) (Q (.fix f x t)) Q := fun _ hv => Eval.fix hv

-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Function Calls *)
-- *** 함수 호출
-- 
-- (** Last but not least, we need a reasoning rule to reason about function
--     applications. Consider an application [trm_app v1 v2]. Assume [v1] to be a
--     function, that is, to be of the form [val_fun x t1]. Then, according to the
--     beta-reduction rule, the semantics of [trm_app v1 v2] is the same as that of
--     [subst x v2 t1]. This reasoning rule is thus:
-- 마지막으로 함수 적용을 다루는 추론 규칙이 필요하다. 적용식 [trm_app v1 v2]에서 [v1]이 함수, 즉
-- [val_fun x t1] 형태라고 가정하자. 베타 축약 규칙에 따르면 [trm_app v1 v2]와 [subst x v2 t1]의
-- 의미는 같다. 따라서 추론 규칙은 다음과 같다.
-- 
--      v1 = val_fun x t1     {H} (subst x v2 t1) {Q}
--      ---------------------------------------------
--       {H} (trm_app v1 v2) {Q}
-- 
--    Observe that this reasoning rule requires [v1] to be a known value. In
--    particular, [v1] cannot be a program variable or an unspecified program
--    value. More precisely:
-- 이 규칙을 적용하려면 [v1]이 어떤 값인지 알아야 한다. 특히 [v1]이 프로그램 변수이거나 구체적으로
-- 주어지지 않은 프로그램 값이면 안 된다. 조금 더 자세히 살펴보자.
-- 
--    - If [v1] was a program variable (that is, a [trm_var]) in the original
--      source code, then this program variable should have been substituted by
--      a Rocq value or variable of type [val] by the time we reach this function
--      call. Otherwise, the variable would correspond to a dangling free variable.
-- - 원래 소스 코드에서 [v1]이 프로그램 변수, 즉 [trm_var]였다면 함수 호출에 도달할 때까지는 그
-- 변수가 [val] 타입의 Rocq 값이나 변수로 치환되어 있어야 한다. 그렇지 않으면 어떤 바인딩에도
-- 연결되지 않은 자유 변수가 남는다.
--    - If [v1] is a Rocq variable of type [val] but with no assumption of the form
--      [v1 = val_fun x t1], it is probably the case that we already have
--      established a specification lemma for the function [v1] earlier in the
--      reasoning. It this case, the rule above generally cannot be applied.
--      Instead, one should apply the specification lemma for [v1], which
--      is expected to have a conclusion of the form [{..} (trm_app v1 ..) {..}],
--      matching the proof obligation at hand.
-- - [v1]이 [val] 타입의 Rocq 변수인데 [v1 = val_fun x t1] 형태의 가정이 없다면, 앞선 추론 과정에서
-- 함수 [v1]에 대한 명세 보조정리를 이미 얻었을 가능성이 크다. 이 경우에는 대개 위 규칙을 적용할 수
-- 없다. 대신 [v1]의 명세 보조정리를 적용한다. 그 결론은 [{..} (trm_app v1 ..) {..}] 형태여서 현재
-- 증명 목표와 들어맞을 것이다.
-- 
--    Let's come back to the case where we are interested in establishing a triple
--    for a concrete function, whose code is known. The reasoning rule stated above
--    translates in Rocq as shown below. *)
-- 이제 코드를 알고 있는 구체적인 함수에 대해 트리플을 증명하는 경우로 돌아가자. 위의 추론 규칙을
-- Rocq로 옮기면 다음과 같다.
-- 
-- Lemma triple_app_fun : forall x v1 v2 t1 H Q,
--   v1 = val_fun x t1 ->
--   triple (subst x v2 t1) H Q ->
--   triple (trm_app v1 v2) H Q.
-- Proof using. introv E M Hs. applys* eval_app_fun. Qed.

theorem triple_app_fun {x t v P Q} (h : triple (subst x v t) P Q) :
    triple (.app (.val (.fn x t)) (.val v)) P Q := fun s hs => Eval.appFn (h s hs)

-- 
-- (** The reasoning rule that corresponds to beta-reduction for a recursive
--     function involves _two_ substitutions: a first substitution for recursive
--     occurrences of the function, followed with a second substitution for the
--     argument provided to the call. *)
-- 재귀 함수의 베타 축약에 대응하는 추론 규칙에서는 치환을 _두 번_ 한다. 먼저 본문에서 재귀적으로
-- 등장하는 함수 이름을 치환하고, 그다음 호출에 넘긴 인자를 매개변수 자리에 치환한다.
-- 
-- Lemma triple_app_fix : forall v1 v2 f x t1 H Q,
--   v1 = val_fix f x t1 ->
--   triple (subst x v2 (subst f v1 t1)) H Q ->
--   triple (trm_app v1 v2) H Q.
-- Proof using. introv E M Hs. applys* eval_app_fix. Qed.

theorem triple_app_fix {f x t v P Q} (h : triple (subst x v (subst f (.fix f x t) t)) P Q) :
    triple (.app (.val (.fix f x t)) (.val v)) P Q := fun s hs => Eval.appFix (h s hs)

-- 
-- (** This concludes the presentation of the reasoning rules for term constructs.
--     Before we can tackle the verification of actual programs, there remains to
--     present the specifications for the primitive operations. We start with
--     arithmetic operations, then consider heap-manipulating operations. *)
-- 이로써 항의 구문별 추론 규칙을 모두 살펴보았다. 실제 프로그램을 검증하려면 기본 연산의 명세도
-- 필요하다. 산술 연산부터 살펴보고, 그다음에 힙을 조작하는 연산을 다룬다.
-- 
-- (* ================================================================= *)
-- (** ** Primitive Arithmetic Operations *)
-- ** 기본 산술 연산
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Addition *)
-- *** 덧셈
-- 
-- (** Consider a term of the form [val_add n1 n2], which is short for
--     [trm_app (trm_app (trm_val val_add) (val_int n1)) (val_int n2)], if we
-- [val_add n1 n2] 형태의 항을 생각해 보자. 이는
-- [trm_app (trm_app (trm_val val_add) (val_int n1)) (val_int n2)]를 줄여 쓴 것이다.
--     unfold the coercion [val_int].
-- 
--     The addition operation may execute in an empty state. It does not modify the
--     state, and returns the value [val_int (n1+n2)]. Recall the statement of the
--     evaluation rule, in omni-big-step style. *)
-- 덧셈은 빈 상태에서도 실행할 수 있다. 상태를 바꾸지 않고 값 [val_int (n1+n2)]를 반환한다. 옴니
-- 큰걸음(omni-big-step) 방식의 평가 규칙을 떠올려 보자.
-- 
theorem eval_add {s} (x y : Int) {Q : Post} (h : Q (.int (x + y)) s) :
    Eval s (binary .add (.val (.int x)) (.val (.int y))) Q := Eval.add h

-- Parameter eval_add : forall s n1 n2 Q,
--   Q (val_int (n1 + n2)) s ->
--   eval s (val_add (val_int n1) (val_int n2)) Q.
-- 
-- (** In the specification shown below, the precondition is written [\[]] and the
--     postcondition binds a return value [r] of type [val] specified to be equal
--     to [val_int (n1+n2)]. *)
-- 아래 명세에서 사전조건은 [\[]]이다. 사후조건은 [val] 타입의 반환값에 [r]이라는 이름을 붙이고 그
-- 값이 [val_int (n1+n2)]와 같다고 명시한다.
-- 
-- Lemma triple_add : forall n1 n2,
--   triple (val_add n1 n2)
--     \[]
--     (fun r => \[r = val_int (n1 + n2)]).
-- Proof using.
--   introv Hs. applys* eval_add. lets ->: hempty_inv Hs.
--   applys hpure_intro. auto.
-- Qed.

theorem triple_add (x y : Int) : triple (binary .add (.val (.int x)) (.val (.int y))) hempty
    (fun v => hpure (v = .int (x + y))) := fun _ hs => Eval.add ⟨hs, rfl⟩

-- 
-- (** Technically, for a simple function such as addition, we could state a
--     specification in a similar form as [triple_val], with an entailment of the
--     form [H ==> Q v], as shown below. *)
-- 덧셈처럼 간단한 함수라면 아래와 같이 [H ==> Q v] 형태의 함의식을 두어 [triple_val]과 비슷한
-- 명세를 작성할 수도 있다.
-- 
theorem triple_add' (x y : Int) {P : HProp Val} {Q : Post}
    (pre : SLF.Himpl.himpl P (Q (.int (x + y)))) :
    triple (binary .add (.val (.int x)) (.val (.int y))) P Q :=
  fun s hs => Eval.add (pre s hs)

-- Lemma triple_add' : forall H Q n1 n2,
--   H ==> Q (val_int (n1 + n2)) ->
--   triple (val_add n1 n2) H Q.
-- Proof using.
--   introv M. applys triple_conseq_frame.
--   { applys triple_add. }
--   { xsimpl. }
--   { xpull. intros ? ->. auto. }
-- Qed.
-- 
-- (** Yet, this pattern does not generalize well to more complex functions with
--     nonempty preconditions. Instead, for specifying functions, we follow by
--     convention the pattern of "minimal footprint specifications", where the
--     precondition of the function covers no more than what the function needs to
--     access. For example:
-- 하지만 이 방식은 사전조건이 비어 있지 않은 복잡한 함수에는 잘 맞지 않는다. 그래서 함수의 명세를
-- 작성할 때는 관례상 ‘최소 메모리 범위 명세(minimal footprint specification)’를 사용한다.
-- 사전조건에 함수가 접근해야 하는 범위까지만 기술하는 방식이다. 예를 들어 보자.
-- 
--     - the [add] operation does not access the memory state, so it should be
--       specified with [\[]] as precondition;
-- - [add] 연산은 메모리 상태에 접근하지 않으므로 사전조건을 [\[]]로 두어야 한다.
--     - the [get] operation on a reference accesses exactly one cell, so it
--       should be specified using a precondition of the form [p ~~> v];
-- - 참조에 대한 [get] 연산은 셀 하나에만 접근하므로 [p ~~> v] 형태의 사전조건을 사용해야 한다.
--     - the [mlist_length] operation traverses one mutable linked list, so it
--       should be specified using a precondition of the form [MList p L].
-- - [mlist_length] 연산은 가변 연결 리스트 하나를 순회하므로 [MList p L] 형태의 사전조건을
-- 사용해야 한다.
-- 
--     There are a few situations where the precondition of a function may be an
--     over-approximation, to avoid complications. For example, a function that
--     gives the index of the first occurrence of a value [v] in a mutable list at
--     address [p] would typically be specified with a precondition of the form
--     [MList p L] describing the full linked list, rather than a precondition
--     describing the the smallest prefix of the list that reaches a cell with
--     value [v]. *)
-- 복잡한 명세를 피하기 위해 함수의 사전조건에 실제로 접근하는 범위보다 넓은 범위를 기술하는 경우도
-- 있다. 예를 들어 주소 [p]의 가변 리스트에서 값 [v]가 처음 나타나는 인덱스를 반환하는 함수라면,
-- 대개 연결 리스트 전체를 나타내는 [MList p L]을 사전조건으로 쓴다. 값 [v]가 든 첫 셀에 이르는
-- 가장 짧은 접두 부분만을 기술하는 사전조건은 굳이 쓰지 않는다.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Division *)
-- *** 나눗셈
-- 
-- (** The specification of the division operation [val_div n1 n2] is similar, yet
--     with the extra requirement that the argument [n2] must be nonzero. This
--     requirement [n2 <> 0] appears in the evaluation rule as well as in the
--     reasoning rule. *)
-- 나눗셈 연산 [val_div n1 n2]의 명세도 비슷하지만 인자 [n2]가 0이 아니어야 한다는 조건이 추가된다.
-- 이 조건 [n2 <> 0]은 평가 규칙과 추론 규칙 양쪽에 나타난다.
-- 
theorem eval_div {s} (x y : Int) {Q : Post} (hy : y ≠ 0) (h : Q (.int (x.tdiv y)) s) :
    Eval s (binary .div (.val (.int x)) (.val (.int y))) Q := Eval.div hy h

-- Parameter eval_div : forall s n1 n2 Q,
--   n2 <> 0 ->
--   Q (val_int (Z.quot n1 n2)) s ->
--   eval s (val_div (val_int n1) (val_int n2)) Q.
-- 
-- Lemma triple_div : forall n1 n2,
--   n2 <> 0 ->
--   triple (val_div n1 n2)
--     \[]
--     (fun r => \[r = val_int (Z.quot n1 n2)]).
-- Proof using.
--   introv Hn2 Hs. applys* eval_div. lets ->: hempty_inv Hs.
--   applys hpure_intro. auto.
-- Qed.

theorem triple_div (x y : Int) (hy : y ≠ 0) :
    triple (binary .div (.val (.int x)) (.val (.int y))) hempty
      (fun v => hpure (v = .int (x.tdiv y))) := fun _ hs => Eval.div hy ⟨hs, rfl⟩

-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Random-Number Generation *)
-- *** 난수 생성
-- 
-- (** The evaluation of [val_rand n] is particularly interesting because it
--     involves nondeterminism. Assume [n > 0]. The output value may be any [n1] in
--     the range [0 <= n1 < n]. The statement [eval s (val_rand n) Q] should
--     capture the fact that [Q s n1] holds, for any possible output integer [n1].
--     This condition is captured by [forall n1, 0 <= n1 < n -> Q n1 s]. *)
-- [val_rand n]의 평가는 비결정성을 포함한다는 점에서 특히 흥미롭다. [n > 0]이라 가정하면 반환값은
-- [0 <= n1 < n] 범위에 있는 어떤 [n1]이라도 될 수 있다. 명제 [eval s (val_rand n) Q]는 반환될 수
-- 있는 모든 정수 [n1]에 대해 [Q s n1]이 성립한다는 뜻을 담아야 한다. 이 조건은
-- [forall n1, 0 <= n1 < n -> Q n1 s]로 표현한다.
-- 
theorem eval_rand {s} (n : Int) {Q : Post} (hn : 0 < n)
    (h : ∀ x, 0 ≤ x → x < n → Q (.int x) s) : Eval s (unary .rand (.val (.int n))) Q := Eval.rand hn h

-- Parameter eval_rand : forall s n Q,
--   n > 0 ->
--   (forall n1, 0 <= n1 < n -> Q n1 s) ->
--   eval s (val_rand (val_int n)) Q.
-- 
-- (** The postcondition of the triple for [val_rand n] asserts that the output
--     value [r] corresponds to an integer [n1] in the range [0 <= n1 < n]. *)
-- [val_rand n]의 트리플에 쓰인 사후조건은 반환값 [r]이 [0 <= n1 < n] 범위에 있는 정수 [n1]을
-- 나타낸다고 명시한다.
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (triple_rand)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (triple_rand)
-- 
--     Prove the reasoning rule for calls to the random number generator. *)
-- 난수 생성기 호출의 추론 규칙을 증명하라.
-- 
-- Lemma triple_rand : forall n,
--   n > 0 ->
--   triple (val_rand n)
--     \[]
--     (fun r => \[exists n1, r = val_int n1 /\ 0 <= n1 < n]).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_rand (n : Int) (hn : 0 < n) : triple (unary .rand (.val (.int n))) hempty
    (fun v => hpure (∃ x : Int, v = .int x ∧ 0 ≤ x ∧ x < n)) :=
  fun _ hs => Eval.rand hn (fun x hx hx' => ⟨hs, x, rfl, hx, hx'⟩)

-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Primitive Heap-Manipulating Operations *)
-- ** 힙을 조작하는 기본 연산
-- 
-- (** Establishing triples for the operations [ref], [get], [set] and [free]
--     requires reasoning about the definitions of certain primitive heap
--     predicates. This reasoning is carried out using the introduction and
--     elimination lemmas introduced in chapter [Hprop]. For example,
--     [hsingle_intro] proves [(p ~~> v) (Fmap.single p v)]. Also, the lemma
--     [hstar_hpure_l] establishing [(\[P] \* H) h = (P /\ H h)] will be used
--     pervasively. *)
-- [ref], [get], [set], [free] 연산의 트리플을 증명하려면 일부 기본 힙 술어의 정의에 관해 추론해야
-- 한다. 이때 [Hprop] 장에서 살펴본 도입 및 제거 보조정리를 사용한다. 예를 들어 [hsingle_intro]는
-- [(p ~~> v) (Fmap.single p v)]를 증명한다. [(\[P] \* H) h = (P /\ H h)]를 보이는 보조정리
-- [hstar_hpure_l]도 자주 사용할 것이다.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Allocation *)
-- *** 할당
-- 
-- (** Recall that [val_ref v] allocates a cell with contents [v]. A call to
--     [val_ref v] does not depend on the current contents of the state. The
--     operation extends the state with a fresh singleton cell, at some location
--     [p], assigning it [v] as contents. This fresh cell is described by the heap
--     predicate [p ~~> v]. The evaluation of [val_ref v] produces the value
--     [val_loc p]. Thus, if [r] denotes the result value, we have [r = val_loc p]
--     for some [p]. In the corresponding specification shown below, observe how
--     the location [p] is existentially quantified in the postcondition. *)
-- [val_ref v]는 값 [v]가 담긴 셀을 할당한다. 이 호출은 현재 상태에 어떤 값이 들어 있는지에
-- 의존하지 않는다. 어떤 위치 [p]에 새 셀 하나를 추가해 상태를 확장하고 그 셀에 [v]를 저장한다. 새
-- 셀은 힙 술어 [p ~~> v]로 기술한다. [val_ref v]를 평가한 결과는 [val_loc p]이므로 반환값을 [r]이라
-- 하면 어떤 [p]에 대해 [r = val_loc p]이다. 아래 명세의 사후조건에서 위치 [p]를 어떻게 존재
-- 양화하는지 살펴보자.
-- 
-- Lemma triple_ref : forall v,
--   triple (val_ref v)
--     \[]
--     (fun r => \exists p, \[r = val_loc p] \* p ~~> v).
-- Proof using.
--   intros. intros s1 K. applys eval_ref. intros p D.
--   lets ->: hempty_inv K. rewrite Fmap.update_empty.
--   applys hexists_intro p. rewrite hstar_hpure_l. split*.
--   applys hsingle_intro.
-- Qed.

theorem triple_ref (v : Val) : triple (unary .alloc (.val v)) hempty
    (fun r h => ∃ p, r = .loc p ∧ hsingle p v h) := by
  intro s hs
  change s = Heap.empty at hs
  subst s
  exact Eval.alloc (fun p _ => ⟨p, rfl, rfl⟩)

-- 
-- (** Using the notation [funloc p => H] as a shorthand for
--     [fun (r:val) => \exists (p:loc), \[r = val_loc p] \* H], the specification
--     for [val_ref] becomes more concise. *)
-- [fun (r:val) => \exists (p:loc), \[r = val_loc p] \* H] 대신 약식 표기 [funloc p => H]를 쓰면
-- [val_ref]의 명세가 더 간결해진다.
-- 
def locPost (P : Nat → HProp Val) : Post
  | .loc p => P p
  | _ => hpure False

theorem triple_ref' (v : Val) : triple (unary .alloc (.val v)) hempty (locPost (fun p => hsingle p v)) := by
  intro s hs
  change s = Heap.empty at hs
  subst s
  exact Eval.alloc (fun _ _ => rfl)

-- Lemma triple_ref' : forall v,
--   triple (val_ref v)
--     \[]
--     (funloc p => p ~~> v).
-- Proof using. apply triple_ref. Qed.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Deallocation *)
-- *** 해제
-- 
-- (** Recall that [val_free] denotes the operation for deallocating a cell at a
--     given address. A call of the form [val_free p] executes safely in a state
--     described by [p ~~> v]. The operation leaves an empty state, and asserts
--     that the return value, named [r], is equal to unit. *)
-- [val_free]는 주어진 주소의 셀을 해제하는 연산이다. [val_free p]는 [p ~~> v]로 기술되는 상태에서
-- 안전하게 실행된다. 실행 후에는 상태가 비어 있으며, [r]이라고 이름 붙인 반환값은 단위값이다.
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (triple_free')
-- **** 연습문제: 별 2개, 표준, 특히 유용 (triple_free')
-- 
--     Prove the reasoning rule for deallocation of a single cell. Hint: use
--     [Fmap.indom_single] and [Fmap.remove_single]. *)
-- 셀 하나를 해제하는 연산의 추론 규칙을 증명하라. 힌트: [Fmap.indom_single]과 [Fmap.remove_single]을
-- 사용하라.
-- 
theorem triple_free' (p : Nat) (v : Val) : triple (unary .free (.val (.loc p))) (hsingle p v)
    (fun r => hpure (r = .unit)) := by
  intro s hs
  change s = Heap.single p v at hs
  subst s
  apply Eval.free (old := v)
  · simp [Heap.single, Heap.write]
  · refine ⟨Heap.ext_lookup ?_, rfl⟩
    intro i
    by_cases e : i = p <;> simp [Heap.single, Heap.write, Heap.empty, e]

-- Lemma triple_free' : forall p v,
--   triple (val_free (val_loc p))
--     (p ~~> v)
--     (fun r => \[r = val_unit]).
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** In practice, the information [r = val_unit] is generally useless. Thus, we
--     state [triple_free] with an empty postcondition. *)
-- 실제로는 [r = val_unit]이라는 정보가 대개 필요하지 않으므로 [triple_free]의 사후조건은 빈 힙
-- 술어로 둔다.
-- 
-- Lemma triple_free : forall p v,
--   triple (val_free (val_loc p))
--     (p ~~> v)
--     (fun _ => \[]).
-- Proof using. intros. applys triple_conseq triple_free'; xsimpl*. Qed.

theorem triple_free (p : Nat) (v : Val) : triple (unary .free (.val (.loc p))) (hsingle p v)
    (fun _ => hempty) := by
  intro s hs
  change s = Heap.single p v at hs
  subst s
  apply Eval.free (old := v)
  · simp [Heap.single, Heap.write]
  · apply Heap.ext_lookup
    intro i
    by_cases e : i = p <;> simp [Heap.single, Heap.write, Heap.empty, e]

-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Read *)
-- *** 읽기
-- 
-- (** Recall that [val_get] denotes the operation for reading a memory cell. A
--     call of the form [val_get v'] executes safely if its argument [v'] is a
--     value of the form [val_loc p] for some location [p], in a state that
--     features a memory cell at location [p], storing some contents [v]. Such a
--     state is described as [p ~~> v]. The read operation returns a value [r] such
--     that [r = v], and the memory state of the operation remains unchanged. The
--     specification of [val_get] is thus expressed as follows. *)
-- [val_get]은 메모리 셀의 값을 읽는 연산이다. [val_get v'] 호출이 안전하게 실행되려면 인자 [v']가
-- 어떤 위치 [p]에 대한 [val_loc p] 형태이고, 현재 상태의 그 위치에 값 [v]가 들어 있는 메모리 셀이
-- 있어야 한다. 이 상태는 [p ~~> v]로 기술한다. 읽기 연산은 [r = v]인 값 [r]을 반환하고 메모리
-- 상태는 그대로 둔다. 따라서 [val_get]의 명세는 다음과 같다.
-- 
-- Lemma triple_get : forall v p,
--   triple (val_get p)
--     (p ~~> v)
--     (fun r => \[r = v] \* (p ~~> v)).
-- Proof using.
--   intros. intros s K. lets ->: hsingle_inv K. applys eval_get.
--   { applys* Fmap.indom_single. }
--   { rewrite hstar_hpure_l. split*. rewrite* Fmap.read_single. }
-- Qed.

theorem triple_get (p : Nat) (v : Val) : triple (unary .get (.val (.loc p))) (hsingle p v)
    (fun r => fun s => r = v ∧ hsingle p v s) := by
  intro s hs
  change s = Heap.single p v at hs
  subst s
  exact Eval.get (by simp [Heap.single, Heap.write]) ⟨rfl, rfl⟩

-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Write *)
-- *** 쓰기
-- 
-- (** Recall that [val_set] denotes the operation for writing a memory cell. A
--     call of the form [val_set v' w] executes safely if [v'] is of the form
--     [val_loc p] for some location [p], in a state [p ~~> v]. The write operation
--     updates this state to [p ~~> w], and returns the unit value, which can be
--     ignored. Hence, [val_set] is specified as follows. *)
-- [val_set]은 메모리 셀에 값을 쓰는 연산이다. [val_set v' w] 호출은 어떤 위치 [p]에 대해 [v']가
-- [val_loc p] 형태이고 상태가 [p ~~> v]일 때 안전하게 실행된다. 쓰기 연산은 상태를 [p ~~> w]로
-- 바꾸고 무시해도 되는 단위값을 반환한다. 따라서 [val_set]을 다음과 같이 명세한다.
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (triple_set)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (triple_set)
-- 
--     Prove the reasoning rule for a write operation. Hint: use
--     [Fmap.update_single]. *)
-- 쓰기 연산의 추론 규칙을 증명하라. 힌트: [Fmap.update_single]을 사용하라.
-- 
-- Lemma triple_set : forall w p v,
--   triple (val_set (val_loc p) v)
--     (p ~~> w)
--     (fun r => \[r = val_unit] \* (p ~~> v)).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_set (p : Nat) (old v : Val) : triple (binary .set (.val (.loc p)) (.val v))
    (hsingle p old) (fun _ => hsingle p v) := by
  intro s hs
  change s = Heap.single p old at hs
  subst s
  apply Eval.set (old := old)
  · simp [Heap.single, Heap.write]
  · apply Heap.ext_lookup
    intro i
    by_cases e : i = p <;> simp [Heap.single, Heap.write, e]

-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Program Verification using the Reasoning Rules *)
-- ** 추론 규칙을 이용한 프로그램 검증
-- 
-- (** We now have at hand all the necessary rules for carrying out actual
--     verification proofs in Separation Logic. *)
-- 이제 분리 논리에서 실제 프로그램을 검증하는 데 필요한 규칙이 모두 갖추어졌다.
-- 
theorem triple_set_unit (p : Nat) (old v : Val) :
    triple (binary .set (.val (.loc p)) (.val v)) (hsingle p old)
      (fun r => hstar (hpure (r = .unit)) (hsingle p v)) := by
  intro s hs
  change s = Heap.single p old at hs
  subst s
  apply Eval.set (old := old)
  · simp [Heap.single, Heap.write]
  · apply (hstar_hpure_l _ _ _).mpr
    refine ⟨rfl, Heap.ext_lookup ?_⟩
    intro i
    by_cases e : i = p <;> simp [Heap.single, Heap.write, e]

-- Module ExamplePrograms.
-- Export ProgramSyntax.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Proof of [incr] *)
-- *** [incr]의 증명
-- 
-- (** First, we consider the verification of the increment function, which is
--     written in OCaml syntax as:
-- 먼저 증가 함수를 검증해 보자. OCaml 문법으로 쓰면 다음과 같다.
-- 
-- OCaml:
-- 
--    let incr p =
--       p := !p + 1
-- 
--     and in "A-normal form" as:
-- 같은 함수를 A-정규형으로 쓰면 다음과 같다.
-- 
-- OCaml:
-- 
--    let incr p =
--       let n = !p in
--       let m = n+1 in
--       p := m
-- 
--     Using the construct from our embedded programming language, the definition
--     of [incr] is formalized as shown below. *)
-- 우리가 내장한 프로그래밍 언어의 구문으로 [incr]의 정의를 형식화하면 아래와 같다.
-- 
namespace ExamplePrograms

def incr : Val := .fn "p" <|
  .letE "n" (.app (.val (.prim .get)) (.var "p")) <|
  .letE "m" (.app (.app (.val (.prim .add)) (.var "n")) (.val (.int 1))) <|
  .app (.app (.val (.prim .set)) (.var "p")) (.var "m")

def incr' : Val := .fn "p" <|
  .letE "n" (unary .get (.var "p")) <|
  .letE "m" (binary .add (.var "n") (.val (.int 1))) <|
  binary .set (.var "p") (.var "m")

theorem incr_eq_incr' : incr = incr' := rfl

theorem triple_incr (p : Nat) (n : Int) : triple (.app (.val incr) (.val (.loc p)))
    (hsingle p (.int n)) (fun _ => hsingle p (.int (n + 1))) := by
  intro s hs
  change s = Heap.single p (.int n) at hs
  subst s
  apply Eval.appFn
  apply Eval.letE (R := fun v h => v = .int n ∧ h = Heap.single p (.int n))
  · exact Eval.get (by simp [Heap.single, Heap.write]) ⟨rfl, rfl⟩
  · rintro _ _ ⟨rfl, rfl⟩
    apply Eval.letE (R := fun v h => v = .int (n + 1) ∧ h = Heap.single p (.int n))
    · exact Eval.add ⟨rfl, rfl⟩
    · rintro _ _ ⟨rfl, rfl⟩
      exact triple_set p (.int n) (.int (n + 1)) _ rfl

def succ_using_incr : Val := .fn "n" <|
  .letE "r" (unary .alloc (.var "n")) <|
  .seq (.app (.val incr) (.var "r")) <|
  .letE "x" (unary .get (.var "r")) <|
  .seq (unary .free (.var "r")) (.var "x")

theorem triple_succ_using_incr (n : Int) :
    triple (.app (.val succ_using_incr) (.val (.int n))) hempty
      (fun v => hpure (v = .int (n + 1))) := by
  intro s hs
  change s = Heap.empty at hs
  subst s
  apply Eval.appFn
  apply Eval.letE (R := fun v h => ∃ p, v = .loc p ∧ h = Heap.single p (.int n))
  · exact Eval.alloc (fun p _ => ⟨p, rfl, rfl⟩)
  · rintro v h ⟨p, rfl, rfl⟩
    apply Eval.seq (R := fun _ => hsingle p (.int (n + 1)))
    · exact triple_incr p n _ rfl
    · intro _ k hk
      change k = Heap.single p (.int (n + 1)) at hk
      subst k
      apply Eval.letE (R := fun r h => r = .int (n + 1) ∧ h = Heap.single p (.int (n + 1)))
      · exact Eval.get (by simp [Heap.single, Heap.write]) ⟨rfl, rfl⟩
      · rintro _ _ ⟨rfl, rfl⟩
        exact Eval.seq (triple_free p (.int (n + 1)) _ rfl)
          (fun _ _ empty => Eval.val ⟨empty, rfl⟩)

end ExamplePrograms

-- Definition incr : val :=
--   val_fun "p" (
--     trm_let "n" (trm_app val_get (trm_var "p")) (
--     trm_let "m" (trm_app (trm_app val_add
--                              (trm_var "n")) (val_int 1)) (
--     trm_app (trm_app val_set (trm_var "p")) (trm_var "m")))).
-- 
-- (** Alternatively, using notation and coercions, the same program can be written
--     more concisely. *)
-- 표기법과 강제 변환을 사용하면 같은 프로그램을 더 간결하게 작성할 수 있다.
-- 
-- Definition incr' : val :=
--   <{ fun 'p =>
--        let 'n = ! 'p in
--        let 'm = 'n + 1 in
--        'p := 'm }>.
-- 
-- (** Let us check that the two definitions are indeed the same. *)
-- 두 정의가 실제로 같은지 확인해 보자.
-- 
-- Lemma incr_eq_incr' :
--   incr = incr'.
-- Proof using. reflexivity. Qed.
-- 
-- (** Recall from the first chapter the specification of the increment function.
--     Its precondition requires a singleton state of the form [p ~~> n]. Its
--     postcondition describes a state of the form [p ~~> (n+1)]. *)
-- 첫 장에서 본 증가 함수의 명세를 떠올려 보자. 사전조건은 [p ~~> n] 형태의 단일 셀 상태를
-- 요구하고, 사후조건은 [p ~~> (n+1)] 형태의 상태를 기술한다.
-- 
-- Lemma triple_incr : forall (p:loc) (n:int),
--   triple (trm_app incr p)
--     (p ~~> n)
--     (fun _ => p ~~> (n+1)).
-- 
-- (** In chapter [Basic], we have seen that the proof of this lemma can be
--     completed by the short script [xwp. xapp. xapp. xapp. xsimpl.]. The purpose
--     of the detailed proof that follows is to explain how the x-tactics operate.
--     It shows how, under the hood, the proof exploits:
-- [Basic] 장에서는 짧은 스크립트 [xwp. xapp. xapp. xapp. xsimpl.]로 이 보조정리를 증명했다.
-- 아래에서는 x-전술이 어떻게 동작하는지 이해하기 위해 증명을 자세히 따라간다. 실제로 증명에 쓰이는
-- 요소는 다음과 같다.
-- 
--     - the structural reasoning rules,
-- - 구조적 추론 규칙
--     - the reasoning rules for terms,
-- - 항에 대한 추론 규칙
--     - the specification of the primitive functions,
-- - 기본 함수의 명세
--     - the [xsimpl] tactic for simplifying entailments.
-- - 함의식을 단순화하는 [xsimpl] 전술
-- 
--     Executing the proof script step by step leads to the display of intermediate
--     proof obligations that involve Rocq existential variables, a.k.a. "evars",
--     whose name is prefixed by a question mark, e.g., "?x". These placeholders
--     are typically introduced by [applys] (which calls [eapply]), and are
--     typically instantiated when solving subgoals. *)
-- 증명 스크립트를 한 단계씩 실행하면 중간 목표에 Rocq의 존재 변수, 즉 ‘evar’가 나타난다. 이름 앞에
-- 물음표가 붙으므로 “?x”처럼 보인다. 이런 자리표시자는 대개 [applys]가 내부적으로 [eapply]를
-- 호출할 때 생기며, 하위 목표를 풀면서 구체적인 값이 정해진다.
-- 
-- Proof using.
-- (** Initialize the proof *)
-- 증명을 시작한다.
--   intros. applys triple_app_fun.
-- (** Provide the argument name and body for [incr]. *)
-- [incr]의 인자 이름과 함수 본문을 지정한다.
--   { reflexivity. }
-- (** Compute the substitution from program variable ["p"] to Rocq variable [p] *)
-- 프로그램 변수 ["p"]를 Rocq 변수 [p]로 치환한다.
--   simpl.
-- (** Reason about [let n = ..]. Observe that this introduces an evar [?Q1], which
--     denotes the postcondition of [!p]. *)
-- [let n = ..]을 다룬다. 이때 [!p]의 사후조건을 나타내는 존재 변수 [?Q1]이 도입되는 것을 확인하자.
--   applys triple_let.
-- (** In the body of the let-binding, reason about [!p]. Here we are in a
--     favorable situation, where there is no need to apply a consequence or frame
--     rule. *)
-- let 바인딩에서 [!p]를 다룬다. 다행히 여기서는 귀결 규칙이나 프레임 규칙을 적용할 필요가 없다.
--   { apply triple_get. }
-- (** Observe how [?Q1] has been instantiated as [fun r => \[r = n] \* p ~~> n].
--     We next introduce a name [n'] for the result of [!p] *)
-- [?Q1]이 [fun r => \[r = n] \* p ~~> n]으로 정해졌음을 확인하자. 이어서 [!p]의 결과에 [n']이라는
-- 이름을 붙인다.
--   intros n'.
-- (** Once again, we compute the substitution of a program variable. *)
-- 다시 한번 프로그램 변수를 치환한다.
--   simpl.
-- (** We substitute away the equality [n' = n]. *)
-- 등식 [n' = n]을 이용해 치환하고 이 등식을 없앤다.
--   apply triple_hpure. intros ->.
-- (** Reason about [let m = ..]. Observe the introduction of another evar [?Q1].
-- [let m = ..]을 다룬다. 새로운 존재 변수 [?Q1]이 도입된다.
--     *)
--   applys triple_let.
-- (** Apply the frame rule to put aside [p ~~> n]. *)
-- 프레임 규칙을 적용해 [p ~~> n]을 잠시 따로 둔다.
--   { applys triple_conseq_frame.
-- (** We reason about [n+1] in the empty state. Doing so instantiates [?Q1]. *)
-- 빈 상태에서 [n+1]을 다루면 [?Q1]이 정해진다.
--     { applys triple_add. }
--     { xsimpl. }
--     { xsimpl. } }
-- (** We name [m'] the result of [n+1]. *)
-- [n+1]의 결과에 [m']이라는 이름을 붙인다.
--   intros m'. simpl.
-- (** We can extract the equality [m' = n + 1] and substitute it away. *)
-- 등식 [m' = n + 1]을 꺼내 치환하면 이 등식을 없앨 수 있다.
--   apply triple_hpure. intros ->.
-- (** Finally, we reason about [p := m]. *)
-- 마지막으로 [p := m]을 다룬다.
--   applys triple_conseq_frame.
--     { applys triple_set. }
--     { xsimpl. }
--     { xsimpl. }
-- Qed.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Proof of [succ_using_incr] *)
-- *** [succ_using_incr]의 증명
-- 
-- (** Recall from [Basic] the function [succ_using_incr]. *)
-- [Basic] 장의 함수 [succ_using_incr]를 떠올려 보자.
-- 
-- Definition succ_using_incr : val :=
--   <{ fun 'n =>
--        let 'r = val_ref 'n in
--        incr 'r;
--        let 'x = ! 'r in
--        val_free 'r;
--        'x }>.
-- 
-- (** Recall the specification of [succ_using_incr]. *)
-- [succ_using_incr]의 명세도 다시 살펴보자.
-- 
-- Lemma triple_succ_using_incr : forall (n:int),
--   triple (trm_app succ_using_incr n)
--     \[]
--     (fun v => \[v = val_int (n+1)]).
-- 
-- (** **** Exercise: 4 stars, standard, especially useful (triple_succ_using_incr)
-- **** 연습문제: 별 4개, 표준, 특히 유용 (triple_succ_using_incr)
-- 
--     Verify the function [triple_succ_using_incr]. Hint: follow the pattern of
--     [triple_incr]. Use [applys triple_seq] for reasoning about a sequence. Use
--     [applys triple_val] for reasoning about the final return value, namely [x].
-- [triple_succ_using_incr]를 증명해 함수를 검증하라. 힌트: [triple_incr]의 증명 방식을 따르라.
-- 순차 실행에는 [applys triple_seq]를, 마지막 반환값 [x]에는 [applys triple_val]을 사용하라.
--     *)
-- 
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- End ExamplePrograms.
-- 
-- (** The job of the following chapters is to introduce additional technology to
--     streamline the proof process, notably by:
-- 다음 장들에서는 증명 과정을 간소화하는 기법을 소개한다. 특히 다음 두 가지를 다룬다.
-- 
--     - automating the application of the frame rule, and
-- - 프레임 규칙의 적용을 자동화한다.
--     - eliminating the need to manipulate program variables
--       and substitutions during verification. *)
-- - 검증 도중에 프로그램 변수와 치환을 직접 조작할 필요가 없도록 한다.
-- 
-- (* ################################################################# *)
-- (** * More Details *)
-- * 더 알아보기
-- 
-- (** This "More Details" section presents several additional reasoning rules. *)
-- 이 절에서는 추론 규칙을 몇 가지 더 소개한다.
-- 
-- (* ================================================================= *)
-- (** ** Triple for Terms with Same Semantics *)
-- ** 의미가 같은 항의 트리플
-- 
namespace ProofsSameSemantics

theorem triple_app_fun {f w x t H Q} (hf : f = Val.fn x t) (ht : triple (subst x w t) H Q) :
    triple (.app (.val f) (.val w)) H Q := by
  subst f
  exact SLF.Rules.triple_app_fun ht

end ProofsSameSemantics

-- Module ProofsSameSemantics.
-- 
-- (** A general principle is that if, according to the semantics, the terms [t1]
--     and [t2] admit the same behaviors, then [t1] and [t2] satisfy the same
--     triples. The statement can also be reformulated in an asymmetric fashion: if
--     [t2] admits no more behaviors than [t1], then [t2] satisfies all the triples
--     that [t1] satisfies. This section explains how to formalize this asymmetric
--     statement, which is more general and more useful in practice.
-- 의미론에서 두 항 [t1]과 [t2]에 허용되는 동작이 같으면 두 항은 같은 트리플을 만족한다. 이 원리는
-- 비대칭으로도 표현할 수 있다. [t2]에 허용되는 동작이 [t1]에 허용되는 동작에 모두 포함되면, [t2]는
-- [t1]이 만족하는 모든 트리플을 만족한다. 이 절에서는 더 일반적이고 실제로도 유용한 후자의 명제를
-- 형식화한다.
-- 
--     The judgment [eval_like t1 t2] asserts that if [t1] terminates and produces
--     results in [Q], then so does [t2]. *)
-- 판단 [eval_like t1 t2]는 [t1]이 종료하고 그 결과들이 [Q]를 만족하면 [t2]도 종료하고 그 결과들이
-- [Q]를 만족한다는 뜻이다.
-- 
def eval_like (t u : Term) := ∀ s Q, Eval s t Q → Eval s u Q

theorem triple_eval_like {t u H Q} (sim : eval_like t u) (ht : triple t H Q) : triple u H Q :=
  fun s hs => sim s Q (ht s hs)

theorem eval_like_eta_reduction (t : Term) (x : String) : eval_like t (.letE x t (.var x)) := by
  intro s Q ev
  apply Eval.letE ev
  intro v h hv
  simpa [subst] using (Eval.val hv : Eval h (.val v) Q)

theorem eval_like_eta_expansion (t : Term) (x : String) : eval_like (.letE x t (.var x)) t := by
  sorry

theorem eta_same_triples (t : Term) (x : String) (H : HProp Val) (Q : Post) :
    triple t H Q ↔ triple (.letE x t (.var x)) H Q :=
  ⟨triple_eval_like (eval_like_eta_reduction t x), triple_eval_like (eval_like_eta_expansion t x)⟩

-- Definition eval_like (t1 t2:trm) : Prop :=
--   forall s Q, eval s t1 Q -> eval s t2 Q.
-- 
-- (** **** Exercise: 1 star, standard, especially useful (eval_like_eta_expansion)
-- **** 연습문제: 별 1개, 표준, 특히 유용 (eval_like_eta_expansion)
-- 
--     Prove that when the relation [eval_like t1 t2] holds, any triple that [t2]
--     satisfies any triple that [t1] satisfies. *)
-- 관계 [eval_like t1 t2]가 성립할 때 [t1]이 만족하는 모든 트리플을 [t2]도 만족함을 증명하라.
-- 
-- Lemma triple_eval_like : forall t1 t2 H Q,
--   eval_like t1 t2 ->
--   triple t1 H Q ->
--   triple t2 H Q.
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** The remaining of this section presents 4 examples applications of this
--     reasoning principle. To begin with, consider the term [let x = t in x],
--     represented as [trm_let x t x] for a variable named [x]. This term reduces
--     to [t], hence the relation [eval_like t (trm_let x t x)] holds. *)
-- 이 절의 나머지 부분에서는 이 추론 원리를 적용하는 네 예를 살펴본다. 먼저 [let x = t in x]를
-- 보자. 변수 이름이 [x]일 때 이 항을 [trm_let x t x]로 나타낸다. 이 항은 [t]로 축약되므로
-- [eval_like t (trm_let x t x)]가 성립한다.
-- 
-- Lemma eval_like_eta_reduction : forall (t:trm) (x:var),
--   eval_like t (trm_let x t x).
-- Proof using.
--   introv R. applys eval_let R.
--   simpl. rewrite var_eq_spec. case_if.
--   introv Hv. applys eval_val Hv.
-- Qed.
-- 
-- (** **** Exercise: 4 stars, standard, optional (eval_like_eta_expansion)
-- **** 연습문제: 별 4개, 표준, 선택 (eval_like_eta_expansion)
-- 
--     Prove that the symmetric relation [eval_like (trm_let x t x) t] also holds.
-- 반대 방향의 관계 [eval_like (trm_let x t x) t]도 성립함을 증명하라.
--     *)
-- 
-- Lemma eval_like_eta_expansion : forall (t:trm) (x:var),
--   eval_like (trm_let x t x) t.
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (eta_same_triples)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (eta_same_triples)
-- 
--     Conclude that [t] and [trm_let x t x] satisfy exactly the same set of
--     triples. (This result will be exploited in chapter [Affine], for
--     proving the equivalence of two versions of the garbage collection rule.) *)
-- [t]와 [trm_let x t x]가 정확히 같은 트리플들을 만족한다는 결론을 도출하라. 이 결과는 [Affine]
-- 장에서 두 가지 형태의 가비지 컬렉션 규칙이 동치임을 증명할 때 사용한다.
-- 
-- Lemma eta_same_triples : forall (t:trm) (x:var) H Q,
--    triple t H Q <-> triple (trm_let x t x) H Q.
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** Another application of the reasoning rule [triple_eval_like] is to revisit
--     the proof of [triple_app_fun] by arguing that [trm_app (val_fun x t1) v2]
--     reduces to [subst x v2 t1], hence they admit the same behavior. *)
-- [triple_eval_like]의 또 다른 활용 예로 [triple_app_fun]을 다시 증명할 수 있다.
-- [trm_app (val_fun x t1) v2]가 [subst x v2 t1]로 축약되므로 두 항의 동작이 같다는 사실을
-- 이용한다.
-- 
-- Lemma triple_app_fun : forall x v1 v2 t1 H Q,
--   v1 = val_fun x t1 ->
--   triple (subst x v2 t1) H Q ->
--   triple (trm_app v1 v2) H Q.
-- Proof using.
--   introv E M1. applys triple_eval_like M1.
--   introv R. applys eval_app_fun E R.
-- Qed.
-- 
-- (** A even more interesting application is a rule that allows to modify the
--     parenthesis structure of a sequence, from [t1; (t2; t3)] to [(t1;t2); t3].
--     Such a change in the parenthesis structure of a sequence might be helfpul to
--     apply the frame rule around [t1;t2], for example. *)
-- 더 흥미로운 예로, 순차 실행의 괄호를 [t1; (t2; t3)]에서 [(t1;t2); t3]로 옮길 수 있는 규칙이
-- 있다. 예를 들어 [t1;t2] 전체에 프레임 규칙을 적용하고 싶을 때 이렇게 괄호를 바꾸면 편리하다.
-- 
-- (** **** Exercise: 3 stars, standard, optional (triple_trm_seq_assoc)
-- **** 연습문제: 별 3개, 표준, 선택 (triple_trm_seq_assoc)
-- 
--     Prove that the term [t1; (t2; t3)], which corresponds to the natural parsing
--     of [t1; t2; t3], satisfies any triple that the term [(t1;t2); t3] satisfies.
-- [t1; t2; t3]를 통상적인 방식으로 파싱해 얻는 항 [t1; (t2; t3)]이 [(t1;t2); t3]이 만족하는 모든
-- 트리플을 만족함을 증명하라.
--     *)
-- 
theorem triple_trm_seq_assoc {a b c H Q} (ht : triple (.seq (.seq a b) c) H Q) :
    triple (.seq a (.seq b c)) H Q := by
  intro s hs
  cases ht s hs with
  | seq first next =>
    cases first with
    | seq initial middle =>
      exact Eval.seq initial (fun v h hv => Eval.seq (middle v h hv) next)

-- Lemma triple_trm_seq_assoc : forall t1 t2 t3 H Q,
--   triple (trm_seq (trm_seq t1 t2) t3) H Q ->
--   triple (trm_seq t1 (trm_seq t2 t3)) H Q.
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- End ProofsSameSemantics.
-- 
-- (* ================================================================= *)
-- (** ** The Combined Let-Frame Rule *)
-- ** let 규칙과 프레임 규칙의 결합
-- 
-- Module LetFrame.
-- 
-- (** Recall the Separation Logic let rule. *)
-- 분리 논리의 let 규칙을 떠올려 보자.
-- 
-- Parameter triple_let : forall x t1 t2 Q1 H Q,
--   triple t1 H Q1 ->
--   (forall v1, triple (subst x v1 t2) (Q1 v1) Q) ->
--   triple (trm_let x t1 t2) H Q.
-- 
-- (** At first sight, it seems that, to reason about [let x = t1 in t2] in a state
--     described by precondition [H], we need to first reason about [t1] in that
--     same state. But [t1] may well require only a subset of the state [H] to
--     evaluate.
-- 사전조건 [H]가 기술하는 상태에서 [let x = t1 in t2]를 추론하려면 먼저 같은 상태 전체를 대상으로
-- [t1]을 추론해야 할 것처럼 보인다. 하지만 [t1]을 평가하는 데는 [H]가 기술하는 상태의 일부만
-- 필요할 수도 있다.
-- 
--     The "let-frame" rule combines the rule for let-bindings with the frame rule
--     to make it more explicit that the precondition [H] may be decomposed in the
--     form [H1 \* H2], where [H1] is the part needed by [t1], and [H2] denotes the
--     rest of the state. The part of the state covered by [H2] remains unmodified
--     during the evaluation of [t1], and appears as part of the precondition of
--     [t2]. The corresponding statement is as follows. *)
-- ‘let-프레임’ 규칙은 let 바인딩 규칙과 프레임 규칙을 결합해, 사전조건 [H]를 [H1 \* H2] 형태로
-- 나눌 수 있음을 명시한다. [H1]은 [t1]에 필요한 부분이고 [H2]는 상태의 나머지다. [H2]가 기술하는
-- 부분은 [t1]을 평가하는 동안 바뀌지 않으며 [t2]의 사전조건에 포함된다. 명제는 다음과 같다.
-- 
theorem triple_let_frame {x a b H P F Q} {R : Post}
    (first : triple a P R) (split : SLF.Himpl.himpl H (hstar P F))
    (next : ∀ v, triple (subst x v b) (hstar (R v) F) Q) :
    triple (.letE x a b) H Q :=
  fun s hs => Eval.letE (triple_frame F first s (split s hs)) (fun v h hv => next v h hv)

-- Lemma triple_let_frame : forall x t1 t2 Q1 H H1 H2 Q,
--   triple t1 H1 Q1 ->
--   H ==> H1 \* H2 ->
--   (forall v1, triple (subst x v1 t2) (Q1 v1 \* H2) Q) ->
--   triple (trm_let x t1 t2) H Q.
-- 
-- (** **** Exercise: 3 stars, standard, especially useful (triple_let_frame)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (triple_let_frame)
-- 
--     Prove the let-frame rule. *)
-- let-프레임 규칙을 증명하라.
-- 
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- End LetFrame.
-- 
-- (* ################################################################# *)
-- (** * Optional Material *)
-- * 선택 학습
-- 
-- (* ================================================================= *)
-- (** ** Alternative Specification Style for Pure Preconditions *)
-- ** 순수 사전조건을 표현하는 다른 방식
-- 
-- Module DivSpec.
-- 
-- (** Recall the specification for division. *)
-- 나눗셈의 명세를 떠올려 보자.
-- 
-- Parameter triple_div : forall n1 n2,
--   n2 <> 0 ->
--   triple (val_div n1 n2)
--     \[]
--     (fun r => \[r = val_int (Z.quot n1 n2)]).
-- 
-- (** Equivalently, we could place the requirement [n2 <> 0] in the precondition:
-- 조건 [n2 <> 0]을 사전조건 안에 넣어도 동치인 명세를 얻는다.
--     *)
-- 
-- Parameter triple_div' : forall n1 n2,
--   triple (val_div n1 n2)
--     \[n2 <> 0]
--     (fun r => \[r = val_int (Z.quot n1 n2)]).
-- 
-- (** The two presentations are equivalent. First, let us prove [triple_div']
--     using [triple_div]. *)
-- 두 표현이 동치임을 보이기 위해 먼저 [triple_div]를 이용해 [triple_div']를 증명하자.
-- 
theorem triple_div'_from_triple_div (x y : Int) :
    triple (binary .div (.val (.int x)) (.val (.int y))) (hpure (y ≠ 0))
      (fun r => hpure (r = .int (x.tdiv y))) := fun s ⟨empty, nz⟩ => triple_div x y nz s empty

theorem triple_div_from_triple_div' (x y : Int) (nz : y ≠ 0) :
    triple (binary .div (.val (.int x)) (.val (.int y))) hempty
      (fun r => hpure (r = .int (x.tdiv y))) :=
  fun s empty => triple_div'_from_triple_div x y s ⟨empty, nz⟩

-- Lemma triple_div'_from_triple_div : forall n1 n2,
--   triple (val_div n1 n2)
--     \[n2 <> 0]
--     (fun r => \[r = val_int (Z.quot n1 n2)]).
-- Proof using.
--   intros. applys triple_hpure'. applys triple_div.
-- Qed.
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (triple_div_from_triple_div')
-- **** 연습문제: 별 2개, 표준, 특히 유용 (triple_div_from_triple_div')
-- 
--     Prove [triple_div] using [triple_div']. *)
-- [triple_div']를 사용해 [triple_div]를 증명하라.
-- 
-- Lemma triple_div_from_triple_div' : forall n1 n2,
--   n2 <> 0 ->
--   triple (val_div n1 n2)
--     \[]
--     (fun r => \[r = val_int (Z.quot n1 n2)]).
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** Placing pure preconditions outside of the triples makes it slightly more
--     convenient to exploit specifications. For this reason, we adopt the style
--     that precondition only contain the description of heap-allocated data
--     structures. *)
-- 순수 사전조건을 트리플 밖에 두면 명세를 활용하기가 조금 더 편하다. 그래서 이 책에서는 사전조건에
-- 힙에 할당된 자료구조만 기술한다.
-- 
-- End DivSpec.
-- 
-- (* ================================================================= *)
-- (** ** Alternative Specification Style for Result Values *)
-- ** 반환값을 표현하는 다른 방식
-- 
-- Module MatchStyle.
-- 
-- (** Recall the specification for the function [ref]. *)
-- 함수 [ref]의 명세를 떠올려 보자.
-- 
-- Parameter triple_ref : forall v,
--   triple (val_ref v)
--     \[]
--     (fun r => \exists p, \[r = val_loc p] \* p ~~> v).
-- 
-- (** Its postcondition could be equivalently stated by using, instead of an
--     existential quantifier, a pattern matching construct. *)
-- 사후조건에서 존재 한정사 대신 패턴 매칭을 써도 같은 내용을 표현할 수 있다.
-- 
-- Parameter triple_ref' : forall v,
--   triple (val_ref v)
--     \[]
--     (fun r => match r with
--               | val_loc p => (p ~~> v)
--               | _ => \[False]
--               end).
-- 
-- (** However, the pattern-matching presentation is less readable and would be
--     fairly cumbersome to work with in practice. *)
-- 다만 패턴 매칭을 사용한 표현은 읽기 어렵고 실제 증명에서 다루기도 꽤 번거롭다.
-- 
-- End MatchStyle.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Proof of [factorec] *)
-- *** [factorec]의 증명
-- 
-- (** This section presents a manual proof for a recursive function. *)
-- 이 절에서는 재귀 함수를 직접 증명한다.
-- 
-- Module ExamplePrograms2.
-- Export ProgramSyntax.
-- Import Basic.Facto.
-- 
-- (** In this section, the corollary [triple_hpure'] established in the previous
--     chapter, can be useful. *)
-- 이때 앞 장에서 증명한 따름정리 [triple_hpure']가 유용하다.
-- 
theorem triple_hpure' {t : Term} {p : Prop} {Q : Post}
    (h : p → triple t hempty Q) : triple t (hpure p) Q := fun s ⟨empty, hp⟩ => h hp s empty

-- Parameter triple_hpure' : forall t (P:Prop) Q,
--   (P -> triple t \[] Q) ->
--   triple t \[P] Q.
-- 
-- (** Recall the function [repeat_incr] from chapter [Basic].
-- [Basic] 장의 함수 [repeat_incr]를 떠올려 보자.
-- 
-- OCaml:
-- 
--     let rec factorec n =
--       if n <= 1 then 1 else n * factorec (n-1)
-- *)
-- 
structure FactorialSpec where
  value : Int → Int
  init : ∀ n, 0 ≤ n → n ≤ 1 → value n = 1
  step : ∀ n, 1 ≤ n → value n = n * value (n - 1)

def factorec : Val := .fix "f" "n" <|
  .letE "b" (binary .le (.var "n") (.val (.int 1))) <|
  .ite (.var "b") (.val (.int 1)) <|
  .letE "x" (binary .sub (.var "n") (.val (.int 1))) <|
  .letE "y" (.app (.var "f") (.var "x")) <|
  binary .mul (.var "n") (.var "y")

theorem triple_factorec (fac : FactorialSpec) (n : Int) (hn : 0 ≤ n) :
    triple (.app (.val factorec) (.val (.int n))) hempty
      (fun r => hpure (r = .int (fac.value n))) := by
  intro s hs
  apply Eval.appFix
  apply Eval.letE (R := fun r h => r = .bool (decide (n ≤ 1)) ∧ h = s)
  · exact Eval.le ⟨rfl, rfl⟩
  · rintro r h ⟨hr, hh⟩
    subst r
    subst h
    apply Eval.ite
    by_cases small : n ≤ 1
    · simp [small]
      exact Eval.val ⟨hs, congrArg Val.int (fac.init n hn small).symm⟩
    · simp [small]
      apply Eval.letE (R := fun r h => r = .int (n - 1) ∧ h = s)
      · exact Eval.sub ⟨rfl, rfl⟩
      · rintro r h ⟨hr, hh⟩
        subst r
        subst h
        apply Eval.letE (R := fun v => hpure (v = .int (fac.value (n - 1))))
        · exact triple_factorec fac (n - 1) (by omega) s hs
        · rintro v k ⟨hk, hv⟩
          subst v
          exact Eval.mul ⟨hk, congrArg Val.int (fac.step n (by omega)).symm⟩
termination_by n.toNat
decreasing_by omega

-- Definition factorec : val :=
--   <{ fix 'f 'n =>
--        let 'b = ('n <= 1) in
--        if 'b
--          then 1
--          else let 'x = 'n - 1 in
--               let 'y = 'f 'x in
--               'n * 'y }>.
-- 
-- (** **** Exercise: 4 stars, standard, especially useful (triple_factorec)
-- **** 연습문제: 별 4개, 표준, 특히 유용 (triple_factorec)
-- 
--     Verify the function [factorec]. Hint: exploit [triple_app_fix] for reasoning
--     about the recursive function. Use [triple_hpure'], the corollary of
--     [triple_hpure]. Exploit [triple_le] and [triple_sub] and [triple_mul] to
--     reason about the behavior of the primitive operations involved. Exploit
--     [applys triple_if. case_if as C.] to reason about the conditional;
--     alternatively, if using [triple_if_case], you'll need to use the tactic
--     [rew_bool_eq in *] to simplify, e.g., the expression
--     [isTrue (m <= 1)) = true]. *)
-- 함수 [factorec]를 검증하라. 힌트: 재귀 함수에는 [triple_app_fix]를 적용하고, [triple_hpure]의
-- 따름정리인 [triple_hpure']를 사용하라. 기본 연산들의 동작에는 [triple_le], [triple_sub],
-- [triple_mul]을 사용하라. 조건문은 [applys triple_if. case_if as C.]로 다룰 수 있다. 대신
-- [triple_if_case]를 사용한다면 [isTrue (m <= 1)) = true] 같은 식을 단순화할 때 [rew_bool_eq in *]
-- 전술이 필요하다.
-- 
-- Lemma triple_factorec : forall n,
--   n >= 0 ->
--   triple (factorec n)
--     \[]
--     (fun r => \[r = facto n]).
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- End ExamplePrograms2.
-- 
-- (* ================================================================= *)
-- (** ** Historical Notes *)
-- ** 역사적 배경
-- 
-- (** [Gordon 1989] (in Bib.v) gave the first mechanization of Hoare logic in a proof
--     assistant, using the HOL tool. Gordon's pioneering work was followed by
--     numerous formalizations of Hoare logic, targeting various programming
--     languages.
-- [Gordon 1989] (Bib.v 참고)는 HOL을 이용해 증명 보조기에서 처음으로 호어 논리를 기계화했다. 이
-- 선구적인 연구 이후 여러 프로그래밍 언어를 대상으로 호어 논리를 형식화한 작업이 이어졌다.
-- 
--     The original presentation of Separation Logic (1999-2001) consists of a set
--     of rules written down on paper. These rules were not formally described in a
--     proof assistant. Nevertheless, mechanized presentation of Separation Logic
--     emerged a few years later.
-- 분리 논리가 처음 발표된 1999~2001년에는 규칙들을 종이에 적어 제시했다. 당시에는 증명 보조기
-- 안에서 이 규칙들을 형식적으로 기술하지 않았지만, 몇 년 후 분리 논리를 기계화한 작업들이
-- 나타났다.
-- 
--     [Yu, Hamid, and Shao 2003] (in Bib.v) present the CAP framework for the
--     verification in Rocq of assembly-level code. This framework exploits
--     separation logic style specifications, with predicate for lists and list
--     segments involving the separating conjunction operator.
-- [Yu, Hamid, and Shao 2003] (Bib.v 참고)는 어셈블리 수준 코드를 Rocq로 검증하는 CAP 프레임워크를
-- 소개했다. 이 프레임워크는 분리 논리식 명세를 사용하며, 리스트와 리스트 구간을 나타내는 술어에
-- 분리 논리곱 연산자를 쓴다.
-- 
--     In parallel, [Weber 2004] (in Bib.v), advised by Nipkow, developed the first
--     mechanization of the rules of Separation Logic for a while language, using
--     the Isabelle/HOL tool. His presentation is quite close from the original,
--     paper presentation.
-- 비슷한 시기에 Nipkow의 지도를 받은 Weber는 [Weber 2004] (Bib.v 참고)에서 Isabelle/HOL을 사용해
-- while 언어에 대한 분리 논리 규칙을 처음 기계화했다. 그가 제시한 형식화는 원래 논문에 적힌 표현과
-- 상당히 가깝다.
-- 
--     Numerous mechanized presentations of Separation Logic, targeting various
--     languages (assembly, C, core-Java, ML, etc.) and using various tools
--     (Isabelle/HOL, Coq/Rocq, PVS, HOL4, HOL). For a detailed list, see the last
--     chapter of the companion notes, linked from the [Preface]. *)
-- 이후 여러 언어(어셈블리, C, core-Java, ML 등)를 대상으로 다양한 도구(Isabelle/HOL, Coq/Rocq,
-- PVS, HOL4, HOL)를 사용한 분리 논리의 기계화가 이루어졌다. 자세한 목록은 [Preface]에서 링크한
-- 보충 노트의 마지막 장을 참고하라.
-- 
-- (* 2026-08-24 10:09 *)

end SLF.Rules
