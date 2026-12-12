import SoftwareFoundation.«06_SLF».ch08_WPsem
import SoftwareFoundation.«06_SLF».ch07_Wand

namespace SLF.WPgen

/-
(** * WPgen: Weakest Precondition Generator *)

* WPgen: 최약 사전 조건 생성기

Set Implicit Arguments.
From SLF Require Import WPsem.

Implicit Types f : var.
Implicit Types b : bool.
Implicit Types v : val.
Implicit Types h : heap.
Implicit Types P : Prop.
Implicit Types H : hprop.
Implicit Types Q : val->hprop.

(* ################################################################# *)
(** * First Pass *)

* 기본 내용

(** The previous chapter introduced a predicate called [wp] to describe the
    weakest precondition of a term [t] with respect to a given postcondition
    [Q]. *)

앞 장에서는 주어진 사후 조건 [Q]에 대한 항 [t]의 최약 사전 조건을 나타내는 술어 [wp]를 도입했다.

(** The weakest precondition [wp] was characterized by the equivalence
    [H ==> wp t Q] iff [triple t H Q]. We proved "wp-style" reasoning rules,
    such as:

[wp]가 최약 사전 조건이라는 성질은 [H ==> wp t Q]와 [triple t H Q]의 동치로 나타냈다. 다음과
같은 최약 사전 조건 방식의 추론 규칙도 증명했다.

    wp t1 (fun r => wp t2 Q) ==> wp (trm_seq t1 t2) Q

    In this chapter, we introduce a function, called [wpgen], to _compute_ the
    weakest precondition of a term. *)

이 장에서는 항의 최약 사전 조건을 _계산하는_ 함수 [wpgen]을 도입한다.

(** The value of [wpgen t Q] is defined recursively over the structure of the
    term [t], and it computes a formula that is logically equivalent to
    [wp t Q]. The fundamental difference between [wp] and [wpgen] is that,
    whereas [wp t Q] is a predicate that we can reason about by applying
    reasoning rules, [wpgen t Q] is a predicate that we can reason about simply
    by _unfolding_ its definition. (This sentence will probably make more sense
    to the reader later on in the chapter.)

[wpgen t Q]는 항 [t]의 구조를 따라 재귀적으로 정의하며, [wp t Q]와 논리적으로 동치인 공식을
계산한다. [wp]와 [wpgen]의 중요한 차이는 추론 방법이다. [wp t Q]를 다룰 때는 추론 규칙을
적용하지만 [wpgen t Q]는 그 정의를 _펼치는_ 것만으로 추론할 수 있다. 이 차이는 뒤에서 실제
정의를 보면 더 분명해질 것이다.

    Another key difference between [wp] and [wpgen] is that the formulae
    produced by [wpgen] no longer refer to program syntax. In particular, all
    program variables involved in a term [t] in a statement of the form [wp t Q]
    are replaced with Rocq variables when computing [wpgen t Q]. The benefit of
    eliminating program variables is that formulae produced by [wpgen] can be
    manipulated without the need to simplify substitutions of the form
    [subst x v t2]. Instead, the beta reduction mechanism of Rocq will
    automatically perform substitutions for Rocq variables.

[wp]와 [wpgen]의 또 다른 차이는 [wpgen]이 만든 공식에는 프로그램 구문이 남지 않는다는 점이다.
특히 [wp t Q]의 항 [t]에 나오는 프로그램 변수는 [wpgen t Q]를 계산할 때 모두 Rocq 변수로 바뀐다.
그래서 생성된 공식을 다룰 때 [subst x v t2] 꼴의 치환을 직접 단순화할 필요가 없다. Rocq의 베타
축약이 Rocq 변수에 대한 치환을 자동으로 처리한다.

    The reader might have encountered the term "weakest precondition generator"
    in the past. Such generators take as input a program annotated with all
    function specifications and loop invariants and produce a set of proof
    obligations that need to be checked in order to conclude that the code
    indeed satisfies its logical annotations. In contrast, the weakest
    preconditions computed by [wpgen] apply to a piece of code independent of
    any specification or invariant. More precisely, the computation of
    [wpgen t Q] treats the postcondition [Q] as an abstract variable.

‘최약 사전 조건 생성기’라는 말을 이미 들어 보았을 수도 있다. 보통 이런 생성기는 함수 명세와 루프
불변식을 모두 표시한 프로그램을 입력받아, 코드가 그 주석을 만족하려면 무엇을 증명해야 하는지
알려준다. 여기서 [wpgen]이 계산하는 최약 사전 조건은 특정한 명세나 불변식에 의존하지 않는다.
정확히 말하면 [wpgen t Q]를 계산할 때 사후 조건 [Q]를 추상적인 변수로 취급한다.

    At a high level, [wpgen] is a key ingredient for smoothing the user
    experience of conducting interactive proofs in Separation Logic. The
    x-tactics presented in the first two chapters of the course were built on
    top of [wpgen]. The matter of the present chapter is to show:

[wpgen]은 분리 논리에서 대화식 증명을 수월하게 해 준다. 처음 두 장에서 본 x 계열 전술도 [wpgen]
위에 만들었다. 이 장에서 다룰 내용은 다음과 같다.

    - how to define [wpgen t Q] as a recursive function in Rocq,

- Rocq에서 [wpgen t Q]를 재귀 함수로 정의하는 방법
    - how to integrate support for the frame rule in this definition,

- 이 정의에서 프레임 규칙을 지원하는 방법
    - how to carry out practical proofs using [wpgen].

- [wpgen]을 이용해 실제 증명을 작성하는 방법

  The rest of the "first pass" section gives a high-level tour of the steps of
  the construction of [wpgen]. The formal definitions and the set up of
  x-tactics follow in the "more details" section. The treatment of local
  functions is presented in the "optional material" section.

‘기본 내용’ 절의 나머지 부분에서는 [wpgen]을 구성하는 단계를 개괄한다. ‘더 알아보기’ 절에서는
형식적인 정의와 x 계열 전술의 구현을 살펴본다. 지역 함수는 ‘선택 학습’ 절에서 다룬다.

  This chapter is probably the most technical of the course. The reader who
  finds it hard to follow the entire chapter may safely jump to the next chapter
  at any point after the "first pass" section. *)

이 장은 강의에서 기술적으로 가장 까다로운 장일 수 있다. 장 전체를 따라가기 어렵다면 ‘기본 내용’
절을 읽은 뒤 언제든 다음 장으로 넘어가도 좋다.

(* ================================================================= *)
(** ** The Basic Structure of [wpgen] *)

** [wpgen]의 기본 구조

(** As first approximation, [wpgen t Q] is defined as a recursive function that
    pattern matches on its argument [t], and produces an appropriate heap
    predicate in each case. The definitions somewhat mimic the reasoning rules
    of [wp]. Let us show the pattern of the definition and comment it
    afterwards.

우선 [wpgen t Q]를 인자 [t]에 대해 패턴 매칭하고 각 경우에 알맞은 힙 술어를 만드는 재귀 함수로
생각해 보자. 정의는 대체로 [wp]의 추론 규칙을 따른다. 먼저 정의의 골격을 본 뒤 각 부분을
설명한다.

    Fixpoint wpgen (t:trm) (Q:val->hprop) : hprop :=
      match t with
      | trm_val v => Q v
      | trm_var x => \[False]
      | trm_app v1 v2 => \exists H, H \* \[triple t H Q]
      | trm_let x t1 t2 => wpgen t1 (fun v => wpgen (subst x v t2) Q)
      ...
      end.
*)
(** Recall from the previous chapter that the rule [wp_val] asserts that [Q v]
    entails [wp (trm_val v) Q]. Well, [wpgen (trm_val v) Q] is defined as [Q v].

앞 장의 [wp_val] 규칙에서는 [Q v]가 [wp (trm_val v) Q]를 함의했다. 이에 따라
[wpgen (trm_val v) Q]를 바로 [Q v]로 정의한다.

    Likewise, recall that the rule [wp_let] asserts that
    [wp t1 (fun v => wp (subst x v t2) Q)] entails [wp (trm_let x t1 t2) Q].
    Well, the definition of [wpgen] is such that [wpgen (trm_let x t1 t2) Q] is
    defined to be [wpgen t1 (fun v => wpgen (subst x v t2) Q)], that is, the
    same expression as in [wp_let] only with [wp] replaced by [wpgen].

마찬가지로 [wp_let]에 따르면 [wp t1 (fun v => wp (subst x v t2) Q)]는 [wp (trm_let x t1 t2) Q]를
함의한다. [wpgen]에서는 [wpgen (trm_let x t1 t2) Q]를
[wpgen t1 (fun v => wpgen (subst x v t2) Q)]로 정의한다. [wp_let]의 식에서 [wp]만 [wpgen]으로
바꾼 셈이다.

    An interesting case is [wgen (trm_var x) Q]. There are no rules on [wp] to
    reason about variables, because they correspond to stuck terms. To reflect
    the fact that [wgen (trm_var x) Q] cannot be derived, we define it as
    [\[False]].

[wgen (trm_var x) Q]도 생각해 보자. 변수는 더 진행할 수 없는 항이므로 [wp]에는 변수를 추론하는
규칙이 없다. [wgen (trm_var x) Q]를 유도할 수 없다는 사실을 반영해 이를 [\[False]]로 정의한다.

    The last key case is that of function calls. Consider a term [t] that
    consists of a function application [trm_app v1 v2]. How should we define
    [wpgen (trm_app t1 t2) Q]? We need to define it to be a heap predicate, call
    it [H], such that the function call [trm_app t1 t2] admits [H] as
    precondition and [Q] as postcondition. In other words, the definition of
    [wpgen (trm_app t1 t2) Q] should consist of a heap predicate [H] such that
    [triple t H Q] holds. We do not know what this [H] should be, so we simply
    quantify it existentially. This suggests why the definition of
    [wpgen (trm_app t1 t2) Q] should be [\exists H, H \* \[triple t H Q]]. *)

마지막으로 중요한 경우는 함수 호출이다. 항 [t]가 함수 적용 [trm_app v1 v2]라고 하자.
[wpgen (trm_app t1 t2) Q]를 어떻게 정의할까? 함수 호출 [trm_app t1 t2]의 사전 조건이 [H]이고
사후 조건이 [Q]가 되게 하는 힙 술어 [H]가 필요하다. 다시 말해 [wpgen (trm_app t1 t2) Q]는
[triple t H Q]가 성립하는 [H]를 나타내야 한다. [H]가 무엇인지는 모르므로 존재 한정자를 쓴다.
이렇게 해서 [wpgen (trm_app t1 t2) Q]의 정의 [\exists H, H \* \[triple t H Q]]를 얻는다.

(** To obtain the actual definition of [wpgen], we need to refine the above
    definition in four steps. *)

이 개략적인 정의를 네 단계에 걸쳐 다듬으면 실제 [wpgen]의 정의가 된다.

(* ================================================================= *)
(** ** Step 1: [wpgen] as a Recursive Function over Terms *)

** 1단계: 항에 대한 재귀 함수로 [wpgen] 정의하기

(** In a first step, we modify the definition in order to make it structurally
    recursive. Indeed, in the above the recursive call [wpgen (subst x v t2)] is
    not made on a strict subterm of [trm_let x t1 t2], so Rocq will reject this
    definition as it stands.

먼저 구조적 재귀가 되도록 정의를 바꾼다. 위에서 [wpgen (subst x v t2)]를 재귀 호출할 때 인자는
[trm_let x t1 t2]의 진부분항이 아니다. 따라서 Rocq는 이 정의를 그대로 받아들이지 않는다.

    To fix the issue, we change the definition to the form [wpgen E t Q], where
    [E] denotes an association list bindings values to variables. The intention
    is that [wpgen E t Q] computes the weakest precondition for the term
    obtained by substituting all the bindings from [E] in [t]. This term is
    described by the operation [isubst E t], which is formally defined later in
    the chapter.

해결하려면 [wpgen E t Q]처럼 변수와 값의 바인딩을 담은 연관 리스트 [E]를 추가로 받게 한다.
[wpgen E t Q]는 [E]의 모든 바인딩을 [t]에 치환해 얻은 항의 최약 사전 조건을 계산한다. 이 항을
[isubst E t]로 나타내며, [isubst]의 정식 정의는 뒤에서 제시한다.

    The updated definition looks as follows. Observe how, when traversing
    [trm_let x t1 t2], the context [E] gets extended as [(x,v)::E]. Observe also
    how, when reaching a variable [x], a lookup for [x] into the context [E] is
    performed for recovering the value bound to [x].

바뀐 정의는 다음과 같다. [trm_let x t1 t2]를 지날 때 문맥 [E]를 [(x,v)::E]로 확장한다. 변수 [x]에
도달하면 문맥 [E]에서 [x]를 찾아 바인딩된 값을 꺼낸다.

    Fixpoint wpgen (E:ctx) (t:trm) (Q:val->hprop) : hprop :=
      match t with
      | trm_val v => Q v
      | trm_var x =>
           match lookup x E with
           | Some v => Q v
           | None => \[False]
           end
      | trm_app v1 v2 => \exists H, H \* \[triple (isubst E t) H Q]
      | trm_let x t1 t2 => wpgen E t1 (fun v => wpgen ((x,v)::E) t2 Q)
      ...
      end.
*)

(* ================================================================= *)
(** ** Step 2: [wpgen] Reformulated to Eagerly Match on the Term *)

** 2단계: [wpgen]이 항을 먼저 패턴 매칭하도록 바꾸기

(** In a second step, we slightly tweak the definition in order to move the
    [fun (Q:val->hprop)], by which the postcondition is taken as argument, to
    place it inside every case of the pattern matching. The idea is to make it
    explicit that [wpgen E t] can be computed without any knowledge of [Q]. In
    the definition shown below, [formula] is a shorthand for the type
    [(val->hprop)->hprop], which is the type of [wpgen E t].

다음으로 사후 조건을 인자로 받는 [fun (Q:val->hprop)]를 패턴 매칭의 각 분기 안으로 옮긴다.
이렇게 하면 [Q]를 몰라도 [wpgen E t]를 계산할 수 있다는 점이 명확해진다. 아래 정의에서 [formula]는
[wpgen E t]의 타입 [(val->hprop)->hprop]를 줄여 쓴 이름이다.

    Fixpoint wpgen (E:ctx) (t:trm) : formula :=
      match t with
      | trm_val v =>  fun (Q:val->hprop) => Q v
      | trm_var x =>  fun (Q:val->hprop) =>
           match lookup x E with
           | Some v => Q v
           | None => \[False]
           end
      | trm_app t1 t2 => fun (Q:val->hprop) =>
                            \exists H, H \* \[triple (isubst E t) H Q]
      | trm_let x t1 t2 => fun (Q:val->hprop) =>
                              wpgen E t1 (fun v => wpgen ((x,v)::E) t2 Q)
      ...
      end.
*)

(* ================================================================= *)
(** ** Step 3: [wpgen] Reformulated with Auxiliary Definitions *)

** 3단계: 보조 정의로 [wpgen] 다시 쓰기

(** In a third step, we introduce auxiliary definitions to improve the
    readability of the output of [wpgen]. For example, we let [wpgen_val v] be a
    shorthand for [fun (Q:val->hprop) => Q v]. Likewise, we let
    [wpgen_let F1 F2] be a shorthand for
    [fun (Q:val->hprop) => F1 (fun v => F2 Q)], where [v] can appear in [F2].
    Using these auxiliary definitions, the definition of [wpgen] can be
    reformulated as follows.

세 번째 단계에서는 [wpgen]의 출력이 읽기 쉽도록 보조 정의를 도입한다. 예를 들어 [wpgen_val v]는
[fun (Q:val->hprop) => Q v]의 약칭이다. 마찬가지로 [wpgen_let F1 F2]는
[fun (Q:val->hprop) => F1 (fun v => F2 Q)]의 약칭이며 [F2]에는 [v]가 나타날 수 있다. 이 보조
정의들을 쓰면 [wpgen]을 다음과 같이 다시 쓸 수 있다.

    Fixpoint wpgen (E:ctx) (t:trm) : formula :=
      match t with
      | trm_val v => wpgen_val v
      | trm_var x => wpgen_var E x
      | trm_app t1 t2 => wpgen_app (isubst E t)
      | trm_let x t1 t2 => wpgen_let (wpgen E t1) (fun v => wpgen ((x,v)::E) t2)
      ...
      end.
*)
(** Each of the auxiliary definitions introduced for [wpgen] comes with a custom
    notation that enables a nice display of the output of [wpgen]. For example,
    the notation [Let' v := F1 in F2] stands for [wpgen_let F1 (fun v => F2)].
    Thanks to this notation, the result of computing [wpgen] on a source term
    [Let x := t1 in t2], which is an Rocq expression of type [trm], is a Rocq
    expression of type [formula] displayed as [Let' x := F1 in F2].

[wpgen]의 보조 정의마다 결과를 읽기 좋게 표시하는 표기를 둔다. 예를 들어 [Let' v := F1 in F2]는
[wpgen_let F1 (fun v => F2)]를 뜻한다. [trm] 타입의 Rocq 식인 원본 항 [Let x := t1 in t2]에
[wpgen]을 적용하면 결과는 [formula] 타입의 Rocq 식이고, 화면에는 [Let' x := F1 in F2]로
표시된다.

    Thanks to these auxiliary definitions and pieces of notation, the formula
    that [wpgen] produces as output reads pretty much like the source term
    provided as input. The benefits, illustrated in the first two chapters
    ([Basic] and [Repr]), is that the proof obligations can be easily
    related to the source code that they arise from. *)

보조 정의와 표기를 쓰면 [wpgen]이 출력한 공식이 입력으로 준 원본 항과 비슷하게 읽힌다. 처음 두
장([Basic]과 [Repr])에서 보았듯이, 덕분에 증명 목표가 소스 코드의 어느 부분에서 생겼는지
알아보기 쉽다.

(* ================================================================= *)
(** ** Step 4: [wpgen] Augmented with Support for Structural Rules *)

** 4단계: [wpgen]에 구조 규칙 추가하기

(** In a fourth step, we refine the definition of [wpgen] in order to equip it
    with inherent support for applications of the structural rules of the logic,
    namely the frame rule and the rule of consequence. To achieve this, we
    carefully craft a predicate called [mkstruct] and insert it at the head of
    the output of every call to [wpgen], including all its recursive calls. In
    other words, the definition of [wpgen] hereafter has the following

마지막 단계에서는 프레임 규칙과 귀결 규칙을 [wpgen] 안에서 바로 적용할 수 있도록 정의를
다듬는다. 이를 위해 [mkstruct]라는 술어를 만들고, 재귀 호출까지 포함한 모든 [wpgen] 호출의 결과
맨 앞에 붙인다. 따라서 [wpgen]의 정의는 다음 형태가 된다.
    structure.

    Fixpoint wpgen (E:ctx) (t:trm) : formula :=
      mkstruct (match t with
                | trm_val v => ...
                | ...
                end).
*)
(** Without going into the details at this stage, the predicate [mkstruct] is a
    function of type [formula->formula] that captures the essence of the
    wp-style consequence-frame rule [wp_conseq_frame], presented the previous
    chapter. This rule asserts that [Q1 \*+ H ===> Q2] implies
    [(wp t Q1) \* H ==> (wp t Q2)]. *)

자세한 내용은 뒤에서 살펴본다. [mkstruct]는 [formula->formula] 타입의 함수이며 앞 장에서 본 최약
사전 조건 방식의 귀결·프레임 규칙 [wp_conseq_frame]을 담는다. 이 규칙에 따르면
[Q1 \*+ H ===> Q2]이면 [(wp t Q1) \* H ==> (wp t Q2)]가 성립한다.

(** This concludes our little journey towards the definition of [wpgen]. For
    conducting proofs in practice, it remains to state lemmas and define
    "x-tactics" to assist the user in the manipulation of the formulae produced
    by [wpgen]. Ultimately, the end-user only manipulates "x-tactics" as in the
    first two chapters, without ever being required to understand how [wpgen] is
    defined.

여기까지가 [wpgen] 정의의 개요다. 실제 증명에 쓰려면 [wpgen]이 만들어 낸 공식을 다루는
보조정리와 x 계열 전술을 마련해야 한다. 이를 갖추면 사용자는 처음 두 장에서처럼 x 계열
전술만으로 증명할 수 있고 [wpgen]의 내부 정의까지 알 필요는 없다.

    The "more details" section recapitulates each of the four steps presented in
    the above summary, but explaining in detail all the Rocq definitions
    involved. *)

‘더 알아보기’ 절에서는 이 네 단계를 다시 살펴보면서 관련된 Rocq 정의를 자세히 설명한다.

(* ################################################################# *)
(** * More Details *)

* 더 알아보기

(* ================================================================= *)
(** ** Definition of [wpgen] for Each Term Construct *)

** 항의 구문별 [wpgen] 정의

(** The function [wpgen] computes a heap predicate that has the same meaning as
    [wp]. In essence, [wpgen] takes the form of a recursive function that, like
    [wp], expects a term [t] and a postcondition [Q] and produces a heap
    predicate. The function is recursively defined, and its result is guided by
    the structure of the term [t]. In essence, the definition of [wpgen] has the
    following shape:

[wpgen]은 [wp]와 같은 의미를 갖는 힙 술어를 계산한다. [wp]처럼 항 [t]와 사후 조건 [Q]를 받아 힙
술어를 돌려주는 함수이며, [t]의 구조에 따라 결과를 재귀적으로 정한다. 정의의 기본 형태는 다음과
같다.

    Fixpoint wpgen (t:trm) (Q:val->hprop) : hprop :=
      match t with
      | trm_val v => ..
      | trm_seq t1 t2 => ..
      | trm_let x t1 t2 => ..
      | trm_var x => ..
      | trm_app t1 t2 => ..
      | trm_fun x t1 => ..
      | trm_fix f x t1 => ..
      | trm_if v0 t1 t2 => ..
      end.

    Our first goal is to figure out how to fill in the dots for each of the term
    constructors. The intention that guides us is the soundness theorem for
    [wpgen], which has the following form:

첫 목표는 항의 생성자별로 빈칸을 채우는 것이다. 다음 형태의 [wpgen] 건전성 정리를 기준으로 각
경우에 들어갈 식을 정한다.

      wpgen t Q ==> wp t Q
*)
(** This entailment asserts in particular that, if we are able to establish a
    statement of the form [H ==> wpgen t Q], then we can derive [H ==> wp t Q]
    from it. The latter is also equivalent to [triple t H Q]. Thus, [wpgen] can
    be viewed as a practical tool for establishing triples.

이 함의에 따르면 [H ==> wpgen t Q]를 보일 수 있으면 [H ==> wp t Q]를 얻는다. 후자는
[triple t H Q]와 동치이므로, [wpgen]은 트리플을 증명하는 실용적인 도구가 된다.

    The reciprocal implication, namely [wp t Q ==> wpgen t Q], would correspond
    to a completeness theorem. Completeness is beyond the scope of this course.
    The historical notes section, located at the end of the chapter, contains a
    few comments on this question. *)

역방향 함의 [wp t Q ==> wpgen t Q]가 완전성 정리에 해당한다. 완전성은 강의 범위를 벗어나지만, 장
끝의 역사적 배경에서 관련 내용을 간단히 언급한다.

(* ----------------------------------------------------------------- *)
(** *** Definition of [wpgen] for Values *)

*** 값에 대한 [wpgen]의 정의

(** Consider first the case of a value [v]. Recall the reasoning rule for values
    in weakest-precondition style. *)

먼저 값 [v]를 보자. 값에 대한 최약 사전 조건 방식의 추론 규칙을 떠올려 보자.

Parameter wp_val : forall v Q,
  Q v ==> wp (trm_val v) Q.

(** The soundness theorem for [wpgen] requires the entailment
    [wpgen (trm_val v) Q ==> wp (trm_val v) Q] to hold.

[wpgen]의 건전성 정리가 성립하려면 [wpgen (trm_val v) Q ==> wp (trm_val v) Q]여야 한다.

    To satisfy this entailment, according to the rule [wp_val], it suffices to
    define [wpgen (trm_val v) Q] as [Q v].

[wp_val]에 따르면 [wpgen (trm_val v) Q]를 [Q v]로 정의하면 이 함의가 성립한다.

    Concretely, we fill in the first dots as follows:

따라서 첫 번째 빈칸을 다음과 같이 채운다.

    Fixpoint wpgen (t:trm) (Q:val->hprop) : hprop :=
      match t with
      | trm_val v => Q v
      ...
*)

(* ----------------------------------------------------------------- *)
(** *** Definition of [wpgen] for Functions *)

*** 함수에 대한 [wpgen]의 정의

(** Consider the case of a function definition [trm_fun x t]. Recall that the
    [wp] reasoning rule for functions is very similar to the one for values. *)

함수 정의 [trm_fun x t]를 살펴보자. 함수에 대한 [wp] 추론 규칙은 값의 규칙과 매우 비슷하다.

Parameter wp_fun : forall x t1 Q,
  Q (val_fun x t1) ==> wp (trm_fun x t1) Q.

(** Following this rule, we define [wpgen (trm_fun x t1) Q] as
    [Q (val_fun x t1)]. Likewise for recursive functions, we define
    [wpgen (trm_fix f x t1) Q] as [Q (val_fix f x t1)].

이 규칙에 따라 [wpgen (trm_fun x t1) Q]를 [Q (val_fun x t1)]로 정의한다. 재귀 함수에서도
[wpgen (trm_fix f x t1) Q]를 [Q (val_fix f x t1)]로 정의한다.

    Fixpoint wpgen (t:trm) (Q:val->hprop) : hprop :=
      match t with
      ...
      | trm_fun x t1   => Q (val_fun x t1)
      | trm_fix f x t1 => Q (val_fix f x t1)
      ...
*)

(** An interesting question that arises here is: why does
    [wpgen (trm_fun x t1) Q] not trigger a recursive call to [wpgen] on [t1]?
    The long answer is detailed in the last section of this chapter (module
    [WPgenRec]). The short answer is:

그런데 왜 [wpgen (trm_fun x t1) Q]에서는 본문 [t1]에 대해 [wpgen]을 재귀 호출하지 않을까? 자세한
답은 이 장의 마지막 절인 모듈 [WPgenRec]에서 다룬다. 요점은 다음과 같다.

    - it is not technically needed to recurse in the body of local functions, in
      the sense that the user does not loose any ability to reason about local
      functions;

- 지역 함수의 본문에 재귀적으로 들어가지 않아도 사용자는 지역 함수에 대해 필요한 추론을 모두 할
수 있다.
    - it may be interesting to recurse the body of local functions because it
      may save the need for the user to manually invoke the tactic [xwp] for
      each local function.

- 반면 본문까지 재귀하면 사용자가 지역 함수마다 직접 [xwp]를 호출하는 수고를 덜 수 있다.
*)

(* ----------------------------------------------------------------- *)
(** *** Definition of [wpgen] for Sequences *)

*** 순차 실행에 대한 [wpgen]의 정의

(** Recall the [wp] reasoning rule for a sequence [trm_seq t1 t2]. *)

순차 실행 [trm_seq t1 t2]에 대한 [wp] 추론 규칙을 떠올려 보자.

Parameter wp_seq : forall t1 t2 Q,
  wp t1 (fun v => wp t2 Q) ==> wp (trm_seq t1 t2) Q.

(** The intention is for [wpgen] to admit the same semantics as [wp]. We thus
    expect the definition of [wpgen (trm_seq t1 t2) Q] to have a similar shape
    to [wp t1 (fun v => wp t2 Q)].

[wpgen]과 [wp]의 의미가 같아야 하므로 [wpgen (trm_seq t1 t2) Q]의 정의도
[wp t1 (fun v => wp t2 Q)]와 비슷한 형태일 것으로 예상할 수 있다.

    We therefore define [wpgen (trm_seq t1 t2) Q] as
    [wpgen t1 (fun v => wpgen t2 Q)]. The definition of [wpgen] is extended as
    follows:

따라서 [wpgen (trm_seq t1 t2) Q]를 [wpgen t1 (fun v => wpgen t2 Q)]로 정의한다. [wpgen]의 정의에
다음 분기를 추가한다.

    Fixpoint wpgen (t:trm) (Q:val->hprop) : hprop :=
      match t with
      ...
      | trm_seq t1 t2 => wpgen t1 (fun v => wpgen t2 Q)
      ...
*)

(* ----------------------------------------------------------------- *)
(** *** Definition of [wpgen] for Let-Bindings *)

*** let 바인딩에 대한 [wpgen]의 정의

(** The case of let bindings is similar to that of sequences, except that it
    involves a substitution. Recall the [wp] rule: *)

let 바인딩은 순차 실행과 비슷하지만 치환이 필요하다. [wp] 규칙을 다시 보자.

Parameter wp_let : forall x t1 t2 Q,
  wp t1 (fun v => wp (subst x v t2) Q) ==> wp (trm_let x t1 t2) Q.

(** We fill in the dots as follows:

빈칸에는 다음 식이 들어간다.

    Fixpoint wpgen (t:trm) (Q:val->hprop) : hprop :=
      match t with
      ...
      | trm_let x t1 t2 => wpgen t1 (fun v => wpgen (subst x v t2) Q)
      ...
*)
(** Observe that in the above definition, the second recursive call is invoked
    on [subst x v t2], which is not a strict subterm of [t]. As explained
    earlier, this recursion pattern motivates the introduction of substitution
    contexts, written [E], to delay the computation of substitutions until the
    leaves of the recursion. *)

위 정의의 두 번째 재귀 호출은 [subst x v t2]에 적용되는데, 이는 [t]의 진부분항이 아니다. 앞서
설명했듯이 치환 문맥 [E]를 도입하는 이유다. 이를 쓰면 재귀의 잎에 도달할 때까지 실제 치환을 미룰
수 있다.

(* ----------------------------------------------------------------- *)
(** *** Definition of [wpgen] for Variables *)

*** 변수에 대한 [wpgen]의 정의

(** We have seen no reasoning rules for establishing a triple for a program
    variable, that is, to prove [triple (trm_var x) H Q]. Indeed, [trm_var x] is
    a stuck term: its execution does not produce an output. A source term may of
    course contain program variables, but all these variables should be
    substituted away before the execution reaches them.

프로그램 변수의 트리플 [triple (trm_var x) H Q]를 증명하는 규칙은 본 적이 없다. [trm_var x]는
진행할 수 없는 항이므로 아무 결과도 내지 못하기 때문이다. 소스 항에 변수가 나타날 수는 있지만
실행이 그 위치에 이르기 전에 해당 변수는 모두 치환되어야 한다.

    In the case of the function [wpgen], a variable bound by a let-binding get
    substituted while traversing that let-binding construct. Thus, if a free
    variable is reached by [wpgen], it means that this variable was originally a
    dangling free variable, and therefore that the initial source term was
    invalid.

[wpgen]은 let 바인딩을 지날 때 그 바인딩이 도입한 변수를 치환한다. 따라서 [wpgen]이 자유 변수에
도달했다면 처음부터 바인딩되지 않은 변수가 있었던 것이며, 원본 항이 올바르지 않았다는 뜻이다.

    But, although we have no reasoning rules for [triple (trm_var x) H Q] nor
    for [H ==> wp (trm_var x) Q], we nevertheless have to provide some
    meaningful definition for [wpgen (trm_var x) Q]. This definition should
    capture the fact that this case must not happen. The heap predicate
    [\[False]] appropriately captures this intention.

[triple (trm_var x) H Q]나 [H ==> wp (trm_var x) Q]를 위한 추론 규칙이 없더라도
[wpgen (trm_var x) Q]에는 의미 있는 정의가 필요하다. 이 경우에는 도달해서는 안 된다는 사실을 힙
술어 [\[False]]로 표현한다.

    Fixpoint wpgen (t:trm) (Q:val->hprop) : hprop :=
      match t with
      ...
      | trm_var x => \[False]
      ...
*)

(** Remark: the use of \[False] embodies the fact that, technically, we could
    have stated a Separation Logic rule for free variables, using [False] as
    precondition. There are three ways of presenting this rule: *)

참고로 \[False]를 쓰는 것은 [False]를 사전 조건으로 하면 자유 변수에 대해서도 분리 논리 규칙을
진술할 수 있다는 사실을 반영한다. 그 규칙은 세 가지 방식으로 쓸 수 있다.

Lemma wp_var : forall x Q,
  \[False] ==> wp (trm_var x) Q.
Proof using. intros. intros h Hh. destruct (hpure_inv Hh). false. Qed.

Lemma triple_var : forall x H Q,
  False ->
  triple (trm_var x) H Q.
Proof using. intros. false. Qed.

Lemma triple_var' : forall x Q,
  triple (trm_var x) \[False] Q.
Proof using. intros. rewrite <- wp_equiv. applys wp_var. Qed.

(** All these rules are correct, albeit totally useless. *)

세 규칙은 모두 올바르지만 쓸모는 없다.

(* ----------------------------------------------------------------- *)
(** *** Definition of [wpgen] for Function Applications *)

*** 함수 적용에 대한 [wpgen]의 정의

(** Consider an application in A-normal form, that is, an application of the
    form [trm_app v1 v2]. We have seen [wp]-style rules to reason about the
    application of a known function, e.g. [trm_app (val_fun x t1) v2]. Yet,
    typically the function [v1] is a function specified in terms of [triple].
    (If [v1] is a primitive function, or if it comes from a function argument,
    it might not even be the case that [v1] admits the shape [val_fun x t1].)

A-정규형의 함수 적용 [trm_app v1 v2]를 살펴보자. [trm_app (val_fun x t1) v2]처럼 함수 정의를
아는 경우에는 [wp] 방식의 추론 규칙을 이미 보았다. 실제로는 [v1]의 명세를 [triple]로 주는 경우가
많다. [v1]이 기본 함수이거나 함수 인자로 받은 값이라면 [val_fun x t1] 꼴이 아닐 수도 있다.

    Thus, we wish to reason about an application [trm_app v1 v2] by exhibiting a
    triple of the form [triple (trm_app v1 v2) H Q]. As suggested earlier in the
    chapter, the definition of [wpgen (trm_app t1 t2) Q] needs to correspond to
    some heap predicate [H] for which [triple (trm_app v1 v2) H Q] holds. *)

따라서 [trm_app v1 v2]를 추론할 때 [triple (trm_app v1 v2) H Q] 꼴의 트리플을 제시하고 싶다.
앞에서 설명한 대로 [wpgen (trm_app t1 t2) Q]는 [triple (trm_app v1 v2) H Q]가 성립하는 어떤 힙
술어 [H]에 대응해야 한다.

(** The formula that formalizes this intuition is:

이를 공식으로 쓰면 다음과 같다.

    Fixpoint wpgen (t:trm) (Q:val->hprop) : hprop :=
      match t with
      ...
      | trm_app t1 t2 => exists H, H \* \[triple t H Q]
      ...
*)

(** Another possibility would be to define [wpgen (trm_app t1 t2) Q] as
    [wp (trm_app t1 t2) Q]. In other words, to define [wpgen] for a function
    application, we could fall back to the semantic definition of [wp].

또 다른 방법은 [wpgen (trm_app t1 t2) Q]를 [wp (trm_app t1 t2) Q]로 정의하는 것이다. 즉 함수
적용에 대한 [wpgen]은 [wp]의 의미론적 정의를 그대로 사용해도 된다.

    Fixpoint wpgen (t:trm) (Q:val->hprop) : hprop :=
      match t with
      ...
      | trm_app t1 t2 => wp t Q
      ...

    However, this definition would require converting the [wp] into a [triple]
    each time, because specifications are, by convention, expressed using the
    predicate [triple]. *)

다만 명세는 관례상 [triple]로 쓰므로 이 정의에서는 매번 [wp]를 [triple]로 바꿔야 한다.

(** Remark: we assume throughout the course that terms are written in A-normal
    form. Nevertheless, we need to define [wpgen] even on terms that are not in
    A-normal form. One possibility is to map all these terms to [\[False]].
    However, even in the case of an application of the form [trm_app t1 t2]
    where [t1] and [t2] are not both values, it is still correct to define
    [wpgen (trm_app t1 t2))] as [wp (trm_app t1 t2)]. So, we need not bother
    checking in the definition of [wpgen] that the arguments of [trm_app] are
    actually values. *)

강의에서는 항이 A-정규형이라고 가정하지만 [wpgen] 자체는 A-정규형이 아닌 항에서도 정의해야 한다.
그런 항을 모두 [\[False]]로 보내는 방법도 있다. 그러나 [trm_app t1 t2]에서 [t1]과 [t2]가 둘 다
값은 아니더라도 [wpgen (trm_app t1 t2))]를 [wp (trm_app t1 t2)]로 정의하는 것은 올바르다. 따라서
[wpgen]의 정의에서 [trm_app]의 인자가 값인지 따로 검사할 필요가 없다.

(* ----------------------------------------------------------------- *)
(** *** Definition of [wpgen] for Conditionals *)

*** 조건식에 대한 [wpgen]의 정의

(** Finally, consider an if-statement. Recall the [wp]-style reasoning rule
    stated using a Rocq conditional. *)

마지막으로 if 문을 살펴보자. Rocq의 조건식을 사용해 진술한 [wp] 방식의 추론 규칙을 떠올려 보자.

Parameter wp_if : forall (b:bool) t1 t2 Q,
  (if b then (wp t1 Q) else (wp t2 Q)) ==> wp (trm_if (val_bool b) t1 t2) Q.

(** Typically, a source program may feature a conditional
    [trm_if (trm_var x) t1 t2] that, after substitution for [x], becomes
    [trm_if (trm_val v) t1 t2], for some abstract [v] of type [val]. Yet, in
    general, because we are working here with possibly ill-typed programs, this
    value is not know to be a boolean value. We therefore need to define [wpgen]
    for all if-statements of the form [trm_if (trm_val v0) t1 t2], where [v0]
    could be a value of unknown shape.

소스 프로그램에는 [trm_if (trm_var x) t1 t2]가 나올 수 있다. [x]를 치환하면 타입 [val]의
추상적인 값 [v]를 조건으로 갖는 [trm_if (trm_val v) t1 t2]가 된다. 여기서는 타입이 맞지 않는
프로그램도 다루므로 [v]가 불리언이라는 보장은 없다. 따라서 [v0]의 형태를 모르는
[trm_if (trm_val v0) t1 t2]에 대해서도 [wpgen]을 정의해야 한다.

    However, the reasoning rule [wp_if] stated above features a right-hand side
    of the form [wp (trm_if (val_bool b) t1 t2) Q]. It only applies when the
    first argument of [trm_if] is syntactically a boolean value [b]. To resolve
    this mismatch, the definition of [wpgen] for a term [trm_if t0 t1 t2]
    quantifies existentially over a boolean value [b] such that
    [t0 = trm_val (val_bool b)]. This way, if [t0] is not a boolean value, then
    [wpgen (trm_if t0 t1 t2) Q] is equivalent to [\[False]]. Otherwise, if [t0]
    is of the form [val_bool b], and we are able to perform a case analysis on
    [b], to switch between [wpgen t1 Q] and [wpgen t2 Q] depending on the value
    of [b]. *)

앞서 본 [wp_if]의 오른쪽은 [wp (trm_if (val_bool b) t1 t2) Q] 꼴이다. [trm_if]의 첫 번째 인자가
구문상 불리언 값 [b]일 때만 이 규칙을 적용할 수 있다. 그러므로 [trm_if t0 t1 t2]의 [wpgen]
정의에서 [t0 = trm_val (val_bool b)]를 만족하는 불리언 [b]에 존재 한정자를 붙인다. [t0]가
불리언이 아니면 [wpgen (trm_if t0 t1 t2) Q]는 [\[False]]와 동치다. [t0]가 [val_bool b] 꼴이면
[b]의 값에 따라 [wpgen t1 Q]와 [wpgen t2 Q] 중 하나로 나누어 추론할 수 있다.

(** The formal definition is:

형식적인 정의는 다음과 같다.

    Fixpoint wpgen (t:trm) (Q:val->hprop) : hprop :=
      match t with
      ...
      | trm_if t0 t1 t2 =>
          \exists (b:bool), \[t0 = trm_val (val_bool b)]
            \* (if b then (wpgen t1) Q else (wpgen t2) Q)
      ...
*)

(* ----------------------------------------------------------------- *)
(** *** Summary of the Definition So Far *)

*** 지금까지의 정의 모아 보기

(** In summary, we have defined:

지금까지 다음과 같이 정의했다.

    Fixpoint wpgen (t:trm) (Q:val->hprop) : hprop :=
      match t with
      | trm_val v => Q v
      | trm_fun x t1 => Q (val_fun x t)
      | trm_fix f x t1 => Q (val_fix f x t)
      | trm_seq t1 t2 => wpgen t1 (fun v => wpgen t2 Q)
      | trm_let x t1 t2 => wpgen t1 (fun v => wpgen (subst x v t2) Q)
      | trm_var x => \[False]
      | trm_app t1 t2 => exists H, H \* \[triple t H Q]
      | trm_if t0 t1 t2 =>
          \exists (b:bool), \[t0 = trm_val (val_bool b)]
            \* (if b then (wpgen t1) Q else (wpgen t2) Q)
      end.

    As pointed out earlier, this definition is not structurally recursive and is
    thus not accepted by Rocq, due to the recursive call
    [wpgen (subst x v t2) Q]. Our next step is to fix this issue. *)

앞에서 보았듯이 [wpgen (subst x v t2) Q] 재귀 호출 때문에 이 정의는 구조적 재귀가 아니어서
Rocq가 받아들이지 않는다. 다음 단계에서 이 문제를 해결한다.

(* ================================================================= *)
(** ** Computing with [wpgen] *)

** [wpgen]으로 계산하기

(** To make [wpgen] structurally recursive, the idea is to postpone the
    substitutions until the leaves of the recursion. To that end, we introduce a
    substitution context, written [E], to record the substitutions that must be
    performed. Concretely, we modify the function to take the form [wpgen E t],
    where [E] denotes a list of bindings from variables to values. The intention
    is that [wpgen E t] should compute the weakest precondition for the term
    [isubst E t], which denotes the result of substituting all bindings from E
    inside the term [t]. *)

[wpgen]을 구조적 재귀 함수로 만들려면 실제 치환을 재귀의 잎까지 미룬다. 수행해야 할 치환들을
치환 문맥 [E]에 기록하고, 변수에서 값으로 가는 바인딩 목록 [E]를 받는 [wpgen E t]로 함수를
바꾼다. [wpgen E t]는 [t]에 E의 모든 바인딩을 치환해 얻은 항 [isubst E t]의 최약 사전 조건을
계산한다.

(* ----------------------------------------------------------------- *)
(** *** Contexts *)

*** 문맥

(** A context [E] is represented as an association list relating variables to
    values. Recall that all values are closed, i.e., without free variables. *)

문맥 [E]는 변수와 값을 짝지은 연관 리스트로 표현한다. 모든 값은 닫혀 있으므로 자유 변수가 없다.


-/

open SLF.LibSepReference SLF.WPsem SLF.Wand

abbrev Ctx := List (String × Val)

def lookup (x : String) : Ctx → Option Val
  | [] => none
  | (y,v) :: rest => if x = y then some v else lookup x rest

def rem (x : String) : Ctx → Ctx
  | [] => []
  | (y,v) :: rest => if x = y then rem x rest else (y,v) :: rem x rest

def isubst (e : Ctx) : Trm → Trm
  | .val v => .val v
  | .var x => match lookup x e with
    | some v => .val v
    | none => .var x
  | .fn x t => .fn x (isubst (rem x e) t)
  | .fixpoint f x t => .fixpoint f x (isubst (rem x (rem f e)) t)
  | .seq t u => .seq (isubst e t) (isubst e u)
  | .app t u => .app (isubst e t) (isubst e u)
  | .letIn x t u => .letIn x (isubst e t) (isubst (rem x e) u)
  | .ite c t u => .ite (isubst e c) (isubst e t) (isubst e u)

/-
Definition ctx : Type := list (var * val).

(** The "iterated substitution" operation, written [isubst E t], describes the
    substitution of _all_ the bindings from a context [E] into a term [t]. *)

'반복 치환' [isubst E t]는 문맥 [E]의 모든 바인딩을 항 [t]에 치환한다.

(** Its implementation is standard: the function traverses the term recursively
    and, when reaching a variable, performs a lookup in the context [E]. The
    operation needs to take care to respect variable shadowing. To that end,
    when traversing a binder for a variable [x], all occurrences of [x] that
    might previously exist in [E] are removed.

함수는 항을 재귀적으로 순회하다가 변수를 만나면 문맥 [E]에서 찾는다. 이때 안쪽 바인딩이 바깥쪽
변수를 가리는 경우를 처리해야 한다. 변수 [x]의 바인더를 지나갈 때는 [E]에 들어 있던 [x]의
바인딩을 모두 지운다.

    The formal definition of [isubst] involves two auxiliary functions -- lookup
    and removal -- on association lists. The definition of the operation
    [lookup x E] on association lists is standard. It returns an option on a
    value. *)

[isubst]를 정의할 때 연관 리스트에서 조회와 삭제를 수행하는 보조 함수 두 개를 사용한다. 조회
연산 [lookup x E]은 찾은 값을 옵션으로 반환한다.

Fixpoint lookup (x:var) (E:ctx) : option val :=
  match E with
  | nil => None
  | (y,v)::E1 => if var_eq x y
                   then Some v
                   else lookup x E1
  end.

(** The definition of the removal operation, written [rem x E], is also
    standard. It returns a filtered context. *)

삭제 연산 [rem x E]는 해당 변수의 바인딩을 걸러 낸 문맥을 반환한다.

Fixpoint rem (x:var) (E:ctx) : ctx :=
  match E with
  | nil => nil
  | (y,v)::E1 =>
      let E1' := rem x E1 in
      if var_eq x y then E1' else (y,v)::E1'
  end.

(** The definition of the operation [isubst E t] can then be expressed as a
    recursive function over the term [t]. It invokes [lookup x E] when it
    reaches a variable [x]. It invokes [rem x E] when traversing a binding on
    the name [x]. *)

이제 [isubst E t]를 항 [t]에 대한 재귀 함수로 정의할 수 있다. 변수 [x]를 만나면 [lookup x E]를
호출하고 이름 [x]의 바인더를 지나갈 때는 [rem x E]를 호출한다.

Fixpoint isubst (E:ctx) (t:trm) : trm :=
  match t with
  | trm_val v =>
       v
  | trm_var x =>
       match lookup x E with
       | None => t
       | Some v => v
       end
  | trm_fun x t1 =>
       trm_fun x (isubst (rem x E) t1)
  | trm_fix f x t1 =>
       trm_fix f x (isubst (rem x (rem f E)) t1)
  | trm_app t1 t2 =>
       trm_app (isubst E t1) (isubst E t2)
  | trm_seq t1 t2 =>
       trm_seq (isubst E t1) (isubst E t2)
  | trm_let x t1 t2 =>
       trm_let x (isubst E t1) (isubst (rem x E) t2)
  | trm_if t0 t1 t2 =>
       trm_if (isubst E t0) (isubst E t1) (isubst E t2)
  end.

(** Remark: it is also possible to define the substitution by iterating the
    unary substitution [subst] over the list of bindings from [E]. However, this
    alternative approach yields a less efficient function and leads to more
    complicated proofs. *)

참고로 문맥 [E]의 바인딩을 순회하며 단일 치환 [subst]를 반복해도 된다. 다만 이 방법은 효율이
떨어지고 증명도 복잡해진다.

(** We now present the reformulated definition of [wpgen E t], case by case.
    Throughout these definitions, recall that [wpgen E t] is interpreted as the
    weakest precondition of [isubst E t]. *)

새로 정의한 [wpgen E t]를 경우별로 살펴보자. 각 경우에 [wpgen E t]는 [isubst E t]의 최약 사전
조건을 뜻한다.

(* ----------------------------------------------------------------- *)
(** *** The Let-Binding Case *)

*** let 바인딩

(** When the function [wpgen] traverses a let-binding, rather than eagerly
    performing a substitution, it simply extends the current context.
    Concretely, a call to [wpgen E (trm_let x t1 t2)] triggers a recursive call
    to [wpgen ((x,v)::E) t2]. The corresponding definition is:

[wpgen]은 let 바인딩을 만나면 치환을 미루고 현재 문맥을 확장한다. 구체적으로
[wpgen E (trm_let x t1 t2)]에서 [wpgen ((x,v)::E) t2]를 재귀 호출한다. 정의는 다음과 같다.

    Fixpoint wpgen (E:ctx) (t:trm) : formula :=
      mkstruct (match t with
        ...
        | trm_let x t1 t2 => fun Q =>
             (wpgen E t1) (fun v => wpgen ((x,v)::E) t2)
        ...
        ) end.
*)

(* ----------------------------------------------------------------- *)
(** *** The Variable Case *)

*** 변수

(** When [wpgen] reaches a variable, it looks for a binding on the variable [x]
    inside the context [E]. Concretely, the evaluation of [wpgen E (trm_var x)]
    triggers a call to [lookup x E]. If the context [E] binds the variable [x]
    to some value [v], then the operation [lookup x E] returns [Some v]. In that
    case, [wpgen] returns the weakest precondition for the value [v], that is,
    [Q v]. Otherwise, if [E] does not bind [x], the lookup operation returns
    [None]. In that case, [wpgen] returns [\[False]], the weakest precondition
    for a stuck program.

[wpgen]은 변수 [x]를 만나면 문맥 [E]에서 그 바인딩을 찾는다. [wpgen E (trm_var x)]를 계산할 때
[lookup x E]를 호출한다. [E]가 [x]를 [v]에 바인딩했다면 조회 결과는 [Some v]이고 [wpgen]은 값
[v]의 최약 사전 조건인 [Q v]를 반환한다. [x]에 바인딩이 없으면 조회 결과는 [None]이고 [wpgen]은
실행이 막힌 프로그램의 최약 사전 조건인 [\[False]]를 반환한다.

    Fixpoint wpgen (E:ctx) (t:trm) : formula :=
      mkstruct (match t with
        ...
        | trm_var x => fun Q =>
             match lookup x E with
             | Some v => Q v
             | None => \[False]
             end
        ...
        ) end.
*)

(* ----------------------------------------------------------------- *)
(** *** The Application Case *)

*** 함수 적용

(** Recall the definition of [wpgen] without substitution contexts:

치환 문맥을 쓰지 않을 때 [wpgen]의 정의는 다음과 같았다.

    Fixpoint wpgen (t:trm) (Q:val->hprop) : hprop :=
       match t with
       ..
       | trm_app t1 t2 => fun Q => exists H, H \* \[triple t H Q]
*)

(** In the definition with contexts, the term [t] appearing in [triple t H Q]
    needs to be replaced with [isubst E t].

문맥을 쓰는 정의에서는 [triple t H Q] 안의 항 [t]를 [isubst E t]로 바꿔야 한다.

    Fixpoint wpgen (t:trm) : formula :=
      mkstruct (match t with
        ...
        | trm_app v1 v2 => fun Q => exists H, H \* \[triple (isubst E t) H Q]
        ..
*)

(* ----------------------------------------------------------------- *)
(** *** The Function Definition Case *)

*** 함수 정의

(** Suppose [t] is a function definition, for example [trm_fun x t1]. Here
    again, the formula [wpgen E t] is interpreted as the weakest precondition of
    [isubst E t].

항 [t]가 함수 정의라고 하자. 예를 들어 [trm_fun x t1]이 있다. 여기서도 공식 [wpgen E t]는
[isubst E t]의 최약 사전 조건이다.

    By unfolding the definition of [isubst] in the case where [t] is
    [trm_fun x t1], we obtain [trm_fun x (isubst (rem x E) t1)].

[t]가 [trm_fun x t1]일 때 [isubst]의 정의를 펼치면 [trm_fun x (isubst (rem x E) t1)]을 얻는다.

    The corresponding value is [trm_val x (isubst (rem x E) t1)]. The weakest
    precondition for that value is
    [fun Q => Q (val_fun x (isubst (rem x E) t1))].

이에 해당하는 값은 [trm_val x (isubst (rem x E) t1)]이고 그 최약 사전 조건은
[fun Q => Q (val_fun x (isubst (rem x E) t1))]이다.

    Thus, [wpgen E t] handles functions (and recursive functions) as follows: *)

따라서 [wpgen E t]는 함수와 재귀 함수를 다음과 같이 처리한다.

(**
    Fixpoint wpgen (E:ctx) (t:trm) : formula :=
      mkstruct (match t with
        ...
        | trm_fun x t1 => fun Q => Q (val_fun x (isubst (rem x E) t1))
        | trm_fix f x t1 => fun Q => Q (val_fix f x (isubst (rem x (rem f E)) t1))
        ...
        ) end.
*)

(* ----------------------------------------------------------------- *)
(** *** [wpgen]: At Last, an Executable Function *)

*** 실행할 수 있는 [wpgen]

Module WpgenExec1.

(** At last, we arrive at a definition of [wpgen] that type-checks in Rocq and
    that can be used to effectively compute weakest preconditions in Separation
    Logic. *)

이제 Rocq의 타입 검사를 통과하며 분리 논리에서 최약 사전 조건을 실제로 계산할 수 있는 [wpgen]를
정의했다.

Fixpoint wpgen (E:ctx) (t:trm) (Q:val->hprop) : hprop :=
  match t with
  | trm_val v => Q v
  | trm_fun x t1 => Q (val_fun x (isubst (rem x E) t1))
  | trm_fix f x t1 => Q (val_fix f x (isubst (rem x (rem f E)) t1))
  | trm_seq t1 t2 => wpgen E t1 (fun v => wpgen E t2 Q)
  | trm_let x t1 t2 => wpgen E t1 (fun v => wpgen ((x,v)::E) t2 Q)
  | trm_var x =>
       match lookup x E with
       | Some v => Q v
       | None => \[False]
       end
  | trm_app v1 v2 => \exists H, H \* \[triple (isubst E t) H Q]
  | trm_if t0 t1 t2 =>
      \exists (b:bool), \[t0 = trm_val (val_bool b)]
        \* (if b then (wpgen E t1) Q else (wpgen E t2) Q)
  end.

(** In the next chapter, we will establish the soundness of the [wpgen]. For the
    moment, we simply state the soundness theorem, then explain how it can be
    exploited for verifying concrete programs. *)

다음 장에서 [wpgen]의 건전성을 증명한다. 여기서는 먼저 건전성 정리를 제시하고 구체적인 프로그램
검증에 적용하는 방법을 살펴본다.

Parameter wpgen_sound : forall E t Q,
   wpgen E t Q ==> wp (isubst E t) Q.

(** The entailment above asserts in particular that we can derive [triple t H Q]
    by proving [H ==> wpgen t Q]. A useful corollary combines this soundness
    theorem with the rule [triple_app_fun], which allows establishing triples
    for functions.

위 함의에 따르면 [H ==> wpgen t Q]를 증명해 [triple t H Q]를 얻을 수 있다. 이 건전성 정리를
함수의 트리플을 구하는 규칙 [triple_app_fun]와 결합하면 다음 따름정리를 얻는다.

    Recall [triple_app_fun] from chapter [Rules]. *)

[Rules] 장의 [triple_app_fun]을 떠올려 보자.

Parameter triple_app_fun : forall x v1 v2 t1 H Q,
  v1 = val_fun x t1 ->
  triple (subst x v2 t1) H Q ->
  triple (trm_app v1 v2) H Q.

(** Reformulating the rule above into a rule for [wpgen] takes 3 steps.

위 규칙을 [wpgen]에 대한 규칙으로 바꾸는 과정은 세 단계다.

    First, we rewrite the premise [triple (subst x v2 t1) H Q] using [wp]. It
    becomes [H ==> wp (subst x v2 t1) Q].

첫째, [wp]를 사용해 전제 [triple (subst x v2 t1) H Q]를 [H ==> wp (subst x v2 t1) Q]로 바꾼다.

    Second, we observe that the term [subst x v2 t1] is equal to
    [isubst ((x,v2)::nil) t1]. (This equality is captured by the lemma
    [subst_eq_isubst_one] proved in the next chapter.) Thus, the heap predicate
    [wp (subst x v2 t1) Q] is equivalent to [wp (isubst ((x,v2)::nil) t1)].

둘째, [subst x v2 t1]과 [isubst ((x,v2)::nil) t1]은 같다. 다음 장에서 증명할 보조정리
[subst_eq_isubst_one]가 바로 이 등식이다. 따라서 힙 술어 [wp (subst x v2 t1) Q]와
[wp (isubst ((x,v2)::nil) t1)]는 동치다.

    Third, according to [wpgen_sound], [wp (isubst ((x,v2)::nil) t1)] is
    entailed by [wpgen ((x,v2)::nil) t1]. Thus, we can use the latter as premise
    in place of the former. We thereby obtain the following lemma, which is at
    the heart of the implementation of the tactic [xwp]. *)

셋째, [wpgen_sound]에 따르면 [wpgen ((x,v2)::nil) t1]가 [wp (isubst ((x,v2)::nil) t1)]을
함의하므로 전제를 [wpgen ((x,v2)::nil) t1]로 바꿀 수 있다. 이렇게 얻은 다음 보조정리가 전술
[xwp]의 구현에서 핵심 역할을 한다.

Parameter triple_app_fun_from_wpgen : forall v1 v2 x t1 H Q,
  v1 = val_fun x t1 ->
  H ==> wpgen ((x,v2)::nil) t1 Q ->
  triple (trm_app v1 v2) H Q.

(* ----------------------------------------------------------------- *)
(** *** Executing [wpgen] on a Concrete Program *)

*** 구체적인 프로그램에서 [wpgen] 실행하기

Import ExamplePrograms.

(** Let us exploit [triple_app_fun_from_wpgen] to demonstrate the computation of
    [wpgen] on a practical program. Recall the function [incr] (defined in
    Rules), and its specification below. *)

[triple_app_fun_from_wpgen]를 사용해 실제 프로그램에서 [wpgen]을 계산해 보자. Rules 장에서
정의한 함수 [incr]와 그 명세는 다음과 같다.

Lemma triple_incr : forall (p:loc) (n:int),
  triple (trm_app incr p)
    (p ~~> n)
    (fun _ => p ~~> (n+1)).
Proof using.
  intros. applys triple_app_fun_from_wpgen. { reflexivity. }
  simpl. (* Read the goal here... *)

이 지점의 목표를 확인하자.
Abort.

(** At the end of the above proof fragment, the goal takes the form [H ==> F Q],
    where [H] denotes the precondition, [Q] the postcondition, and [F] is a
    formula describing the body of the function [incr]. Inside this formula, the
    reader can spot triples for the primitive operations involved. Observe that
    the goal is nevertheless somewhat hard to relate to the original program. In
    what follows, we explain how to remedy the situation by setting up [wpgen]
    so that its output is human-readable and resembles the original source code.

위 증명 조각의 끝에서 목표는 [H ==> F Q]이다. [H]는 사전 조건, [Q]는 사후 조건이며 [F]은 함수
[incr]의 본문을 나타내는 공식이다. 공식 안에는 프로그램이 사용하는 기본 연산의 트리플이 보인다.
그래도 이 목표만 보고 원래 프로그램을 알아보기는 쉽지 않다. 이제 [wpgen]의 출력을 사람이 읽기
쉽고 원래 소스 코드와 비슷한 형태로 바꿔 보자.
    *)

(* ----------------------------------------------------------------- *)
(** *** Consequence and Frame Properties for [wpgen] *)

*** [wpgen]의 귀결 성질과 프레임 성질

(** **** Exercise: 3 stars, standard, especially useful (wpgen_conseq)

**** 연습문제: 별 3개, 표준, 특히 유용 (wpgen_conseq)

    Prove that [wpgen E t] satisfies the same consequence rule as [wp t]. The
    statement is directly adapted from [wp_conseq], from [WPsem]. Hint:
    begin the proof with [intros t. induction t.]. *)

[wpgen E t]가 [wp t]와 같은 귀결 규칙을 만족함을 증명하라. 명제는 [WPsem] 장의 [wp_conseq]에서
가져왔다. 힌트: [intros t. induction t.]로 증명을 시작하라.

Lemma wpgen_conseq : forall t E Q1 Q2,
  Q1 ===> Q2 ->
  wpgen E t Q1 ==> wpgen E t Q2.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** **** Exercise: 4 stars, standard, especially useful (wpgen_frame)

**** 연습문제: 별 4개, 표준, 특히 유용 (wpgen_frame)

    Prove that [wpgen E t] satisfies the same frame rule as [wp t]. The
    statement is directly adapted from [wp_frame], from [WPsem]. The
    sequence case is not easy. *)

[wpgen E t]가 [wp t]와 같은 프레임 규칙을 만족함을 증명하라. 명제는 [WPsem] 장의 [wp_frame]에서
가져왔다. 순차 실행을 다루는 경우가 까다롭다.

Lemma wpgen_frame : forall t E H Q,
  (wpgen E t Q) \* H ==> wpgen E t (Q \*+ H).
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

End WpgenExec1.

(* ================================================================= *)
(** ** Optimizing the Readability of [wpgen]'s Output *)

** [wpgen]의 출력을 읽기 쉽게 만들기

(** To improve the readability of the formulae produced by [wpgen], we take the
    following 3 steps:

[wpgen]이 생성하는 공식을 읽기 쉽게 하려면 세 단계를 거친다.

    - first, we modify the presentation of [wpgen] so that the
      [fun (Q:val->hprop) =>] appears insides the branches of the
      [match t with] rather than around it,

- 먼저 [wpgen]의 정의에서 [fun (Q:val->hprop) =>]를 [match t with]의 각 분기 안으로 옮긴다.
    - second, we introduce one auxiliary definition for each branch
      of the [match t with], and

- 이어서 [match t with]의 분기마다 보조 정의를 하나씩 도입한다.
    - third, we introduce a Notation for each of these auxiliary definitions. *)

- 마지막으로 각 보조 정의에 표기법을 부여한다.

(* ----------------------------------------------------------------- *)
(** *** Reability Step 1: Moving the Function below the Branches. *)

*** 가독성 개선 1단계: 함수를 각 분기 안으로 옮기기

(** We distribute the [fun Q] into the branches of the [match t]. Concretely, we
    change from:

[match t]의 각 분기에 [fun Q]를 넣는다. 구체적으로 다음 식을

 Fixpoint wpgen (E:ctx) (t:trm) (Q:val->hprop) : hprop :=
   match t with
   | trm_val v     =>  Q v
   | trm_fun x t1  =>  Q (val_fun x (isubst (rem x E) t1))
   ...
   end.

    to the equivalent form:

동치인 다음 식으로 바꾼다.

 Fixpoint wpgen (E:ctx) (t:trm) : (val->hprop)->hprop :=
   match t with
   | trm_val v     =>  fun (Q:val->hprop) => Q v
   | trm_fun x t1  =>  fun (Q:val->hprop) => Q (val_fun x (isubst (rem x E) t1))
   ...
   end.
*)

(** The result type of [wpgen E t] is [(val->hprop)->hprop]. Hereafter, we let
    [formula] be a shorthand for this type. This shorthand will improve
    readability, especially when defining the [mkstruct] combinator, which has
    type [formula->formula]. *)

[wpgen E t]의 결과 타입은 [(val->hprop)->hprop]이다. 앞으로 이 타입을 [formula]라고 줄여 쓴다.
특히 타입이 [formula->formula]인 결합자 [mkstruct]을 정의할 때 읽기 편해진다.


-/

abbrev Formula := Post → Hprop

def wpgenVal (v : Val) : Formula := fun Q => Q v

def wpgenSeq (F G : Formula) : Formula := fun Q => F (fun _ => G Q)

def wpgenLet (F : Formula) (G : Val → Formula) : Formula := fun Q => F (fun v => G v Q)

def wpgenIf (t : Trm) (F G : Formula) : Formula := fun Q =>
  hexists (fun (b : Bool) => hstar (hpure (t = .val (.bool b))) (if b then F Q else G Q))

def wpgenFail : Formula := fun _ => hpure False

def wpgenVar (e : Ctx) (x : String) : Formula :=
  match lookup x e with
  | some v => wpgenVal v
  | none => wpgenFail

def wpgenApp (t : Trm) : Formula := fun Q => hexists (fun H => hstar H (hpure (triple t H Q)))

/-
Definition formula : Type := (val->hprop)->hprop.

(* ----------------------------------------------------------------- *)
(** *** Readability Steps 2 and 3 for the Case of Sequences *)

*** 순차 실행의 가독성 개선 2단계와 3단계

(** We next introduce auxiliary definitions to denote the result of each of the
    branches of the [match t] construct. Concretely, we change from

이제 [match t]의 각 분기가 반환하는 결과에 이름을 붙이는 보조 정의를 도입한다. 구체적으로 다음과
같이 바꾼다.

    Fixpoint wpgen (E:ctx) (t:trm) : formula :=
      match t with
      ...
      | trm_seq t1 t2 =>  fun Q => (wpgen E t1) (fun v => wpgen E t2 Q)
      ...
      end.

    to the equivalent form:

동치인 다음 식으로 바꾼다.

    Fixpoint wpgen (E:ctx) (t:trm) : formula :=
      match t with
      ...
      | trm_seq t1 t2 =>  wpgen_seq (wpgen E t1) (wpgen E t2)
      ...
     end.

    where [wpgen_seq] is defined below. *)

여기서 [wpgen_seq]는 다음과 같이 정의한다.

Definition wpgen_seq (F1 F2:formula) : formula := fun Q =>
  F1 (fun v => F2 Q).

(** Here, [F1] and [F2] denote the results of the recursive calls, [wpgen E t1]
    and [wpgen E t2], respectively.

[F1]과 [F2]는 각각 재귀 호출 [wpgen E t1]과 [wpgen E t2]의 결과다.

    With the above definitions, [wgpen E (trm_seq t1 t2)] evaluates to
    [wp_seq (wpgen E t1) (wpgen E t2)]. *)

이 정의를 사용하면 [wgpen E (trm_seq t1 t2)]를 계산한 결과는 [wp_seq (wpgen E t1) (wpgen E t2)]이다.

(** Finally, we introduce a piece of notation for each case. For sequence, we
    set up the notation defined next to so that any formula of the form
    [wpgen_seq F1 F2] gets displayed as [Seq F1 ; F2 ]. *)

끝으로 각 경우의 표기법을 정한다. 순차 실행은 [wpgen_seq F1 F2] 꼴의 공식이 [Seq F1 ; F2 ]로
표시되도록 다음 표기를 정의한다.

Notation "'Seq' F1 ; F2" :=
  ((wpgen_seq F1 F2))
  (at level 68, right associativity,
   format "'[v' 'Seq'  '[' F1 ']'  ';'  '/'  '[' F2 ']' ']'").

(** Thanks to this notation, the [wpgen] of a sequence [t1 ; t2] displays as
    [Seq F1 ; F2] where [F1] and [F2] denote the [wpgen] of [t1] and [t2],
    respectively. The "format" clause in the notation definition is there only
    to improve the pretty-printing of formulae. The semantics of ['/'] is to
    encourage a line break. The semantics of square brackets is to delimit
    blocks. The "v" character next to the leading bracket encourages a vertical
    alignement of the blocks. Double spaces in the format clause indicate the
    need to pretty-print a single space, as opposed to an empty spacing. *)

덕분에 순차 실행 [t1 ; t2]에 [wpgen]을 적용하면 [Seq F1 ; F2]로 표시된다. [F1]과 [F2]는 각각
[t1]과 [t2]에 [wpgen]을 적용한 결과다. 표기 정의의 format 절은 공식의 출력 형식을 정한다. ['/']는
줄바꿈을 유도하고 대괄호는 블록의 경계를 지정한다. 여는 대괄호 옆의 v는 블록을 세로로 정렬하도록
한다. format 절에서 공백을 두 번 넣으면 출력할 때 공백 한 칸을 넣는다.

(* ----------------------------------------------------------------- *)
(** *** Readability Step 2: Auxiliary Definitions for other Constructs *)

*** 가독성 개선 2단계: 다른 구문을 위한 보조 정의

(** We generalize the approach illustrated above for sequences to every other
    term construct... *)

순차 실행에서 사용한 방법을 나머지 항 구문에도 적용한다.

Definition wpgen_val (v:val) : formula := fun Q =>
  Q v.

Definition wpgen_let (F1:formula) (F2of:val->formula) : formula := fun Q =>
  F1 (fun v => F2of v Q).

Definition wpgen_if (t:trm) (F1 F2:formula) : formula := fun Q =>
  \exists (b:bool), \[t = trm_val (val_bool b)] \* (if b then F1 Q else F2 Q).

Definition wpgen_fail : formula := fun Q =>
  \[False].

Definition wpgen_var (E:ctx) (x:var) : formula :=
  match lookup x E with
  | None => wpgen_fail
  | Some v => wpgen_val v
  end.

Definition wpgen_app (t:trm) : formula := fun Q =>
  \exists H, H \* \[triple t H Q].

(** The new definition of [wpgen] reads as follows: *)

새로운 [wpgen]의 정의는 다음과 같다.

Module WpgenExec2.

Fixpoint wpgen (E:ctx) (t:trm) : formula :=
  match t with
  | trm_val v => wpgen_val v
  | trm_var x => wpgen_var E x
  | trm_fun x t1 => wpgen_val (val_fun x (isubst (rem x E) t1))
  | trm_fix f x t1 => wpgen_val (val_fix f x (isubst (rem x (rem f E)) t1))
  | trm_app t1 t2 => wpgen_app (isubst E t)
  | trm_seq t1 t2 => wpgen_seq (wpgen E t1) (wpgen E t2)
  | trm_let x t1 t2 => wpgen_let (wpgen E t1) (fun v => wpgen ((x,v)::E) t2)
  | trm_if t0 t1 t2 => wpgen_if (isubst E t0) (wpgen E t1) (wpgen E t2)
  end.

End WpgenExec2.

(* ----------------------------------------------------------------- *)
(** *** Readability Step 3: Notations for Auxiliary Definitions *)

*** 가독성 개선 3단계: 보조 정의에 표기 부여하기

(** We generalize the notation introduced for sequences to every other term
    construct. The corresponding notation is defined below. To avoid a conflict
    with the TLC notation for classical conditionals, we write [If_] in place of
    [If]. *)

순차 실행에 도입한 표기법을 나머지 항 구문에도 확장한다. 정의는 다음과 같다. 고전적 조건문을
위한 TLC의 표기와 충돌하지 않도록 [If] 대신 [If_]를 쓴다.

Declare Scope wpgen_scope.

Notation "'Val' v" :=
  ((wpgen_val v))
  (at level 69) : wpgen_scope.

Notation "'Let' x ':=' F1 'in' F2" :=
  ((wpgen_let F1 (fun x => F2)))
  (at level 69, x name, right associativity,
  format "'[v' '[' 'Let'  x  ':='  F1  'in' ']'  '/'  '[' F2 ']' ']'")
  : wpgen_scope.

Notation "'If_' b 'Then' F1 'Else' F2" :=
  ((wpgen_if b F1 F2))
  (at level 69) : wpgen_scope.

Notation "'Fail'" :=
  ((wpgen_fail))
  (at level 69) : wpgen_scope.

(** In addition, we introduce a handy notation for the result of [wpgen t] where
    [t] denotes an application. (We cover here only functions of arity one or
    two. The file [LibSepReference.v] provides arity-generic definitions.) *)

[t]가 함수 적용일 때 [wpgen t]의 결과에도 편리한 표기를 도입한다. 여기서는 인자가 하나나 둘인
함수만 다룬다. 임의 개수의 인자를 다루는 정의는 [LibSepReference.v]에 있다.

Notation "'App' f v1 " :=
  ((wpgen_app (trm_app f v1)))
  (at level 68, f, v1 at level 0) : wpgen_scope.

Notation "'App' f v1 v2 " :=
  ((wpgen_app (trm_app (trm_app f v1) v2)))
  (at level 68, f, v1, v2 at level 0) : wpgen_scope.

(* ----------------------------------------------------------------- *)
(** *** Demo of [wpgen] with Notation. *)

*** 표기법을 적용한 [wpgen]의 실행 예

Module WPgenWithNotation.
Import ExamplePrograms WpgenExec2.
Open Scope wpgen_scope.

(** Here again, we temporarily axiomatize the soundness result for the purpose
    of looking at how that result can be exploited in practice. *)

이번에도 우선 건전성을 공리로 두고 이 결과를 실제로 어떻게 사용하는지 살펴보자.

Parameter triple_app_fun_from_wpgen : forall v1 v2 x t1 H Q,
  v1 = val_fun x t1 ->
  H ==> wpgen ((x,v2)::nil) t1 Q ->
  triple (trm_app v1 v2) H Q.

(** Consider again the example of [incr]. *)

다시 [incr] 예제로 돌아가자.

Lemma triple_incr : forall (p:loc) (n:int),
  triple (trm_app incr p)
    (p ~~> n)
    (fun _ => p ~~> (n+1)).
Proof using.
  intros. applys triple_app_fun_from_wpgen. { reflexivity. }
  simpl. (* Read the goal here... It is of the form [H ==> F Q],
            where [F] vaguely looks like the code of the body of [incr]. *)

이 지점에서 목표를 확인해 보자. 목표는 [H ==> F Q] 꼴이고 [F]는 [incr]의 본문과 비슷하다.
Abort.

(** Up to whitespace, alpha-renaming, removal of parentheses, and removal of
    quotes after [Let] and [If]), the formula [F] reads as:

공백과 변수 이름을 조정하고 괄호와 [Let], [If] 뒤의 따옴표를 생략하면 공식 [F]는 다음과 같다.

      Let n := App val_get p in
      Let m := App (val_add n) 1 in
      App (val_set p) m
*)

(** With the introduction of intermediate definitions for [wpgen] and the
    introduction of associated notations for each term construct, what we have
    achieved is that the output of [wpgen] is, for any input term [t], a human-
    readable formula whose display closely resembles the source code of [t]. *)

[wpgen]에 중간 정의를 추가하고 항 구문마다 표기를 도입했다. 그 결과 어떤 항 [t]를 입력해도
[wpgen]은 원래 항 [t]의 소스 코드와 닮은, 읽기 쉬운 공식을 출력한다.

End WPgenWithNotation.

(* ================================================================= *)
(** ** Extension of [wpgen] to Handle Structural Rules *)

** 구조 규칙을 처리하도록 [wpgen] 확장하기

(** The definition of [wpgen] proposed so far integrates the logic of the
    reasoning rules for terms. The lemmas [wpgen_conseq] and [wpgen_frame]
    established earlier establish that [wpgen] moreover supports the structural
    rules of the logic. Yet, when we are in the middle of the verification of a
    concrete program [t], the expression [wpgen nil t] is already simplified,
    making it hard to exploit the lemmas [wpgen_conseq] and [wpgen_frame].

지금까지 정의한 [wpgen]에는 항에 대한 추론 규칙이 반영되어 있다. 앞에서 증명한 [wpgen_conseq]와
[wpgen_frame]에 따르면 [wpgen]은 구조 규칙도 만족한다. 그런데 구체적인 프로그램 [t]를 검증하다
보면 이미 [wpgen nil t]를 단순화한 상태라서 [wpgen_conseq]와 [wpgen_frame]을 적용하기 어렵다.

    In order to support convenient application of these rules during the
    verification of concrete programs, we tweak the definition of [wpgen] in
    such a way that, even after simplification, it obviously satisfies both the
    rule of consequence and the frame rule. *)

프로그램을 검증하는 도중에도 두 규칙을 쉽게 적용하도록 [wpgen]의 정의를 조정한다. 단순화를 마친
뒤에도 귀결 규칙과 프레임 규칙이 성립한다는 사실이 드러나게 한다.

(* ----------------------------------------------------------------- *)
(** *** Introduction of [mkstruct] in the Definition of [wpgen] *)

*** [wpgen]의 정의에 [mkstruct] 도입하기

(** The tweak consists of introducing, at every step of the recursion of
    [wpgen], a special predicate called [mkstruct] to capture the possibility of
    applying structural rules.

[wpgen]의 재귀 단계마다 [mkstruct]이라는 술어를 추가한다. 이 술어는 그 자리에서 구조 규칙을
적용할 수 있음을 나타낸다.

    Fixpoint wpgen (E:ctx) (t:trm) : (val->hprop)->hprop :=
      mkstruct (
        match t with
        | trm_val v => wpgen_val v
        ...
        end).

  With this definition, any output of [wpgen E t] is necessarily of the form
  [mkstruct F], for some formula [F] describing the weakest precondition of [t].

이 정의에서 [wpgen E t]의 출력은 항상 [mkstruct F] 꼴이다. 여기서 공식 [F]는 [t]의 최약 사전
조건을 나타낸다.

  The next step is to investigate what properties [mkstruct] should satisfy. *)

이제 [mkstruct]이 만족해야 하는 성질을 살펴보자.

(* ----------------------------------------------------------------- *)
(** *** Properties of [mkstruct] *)

*** [mkstruct]의 성질

Module MkstructProp.

(** Because [mkstruct] appears between the prototype and the [match] in the body
    of [wpgen], it must have type [formula->formula]. *)

[wpgen]의 본문에서 [mkstruct]은 함수의 선언부와 [match] 사이에 오므로 타입은 [formula->formula]이어야
한다.

Parameter mkstruct : formula->formula.

(** Next, [mkstruct] should satisfy reasoning rules that mimic the statements of
    the frame rule and the consequence rule in weakest-precondition style
    ([wp_frame] and [wp_conseq]). *)

또한 [mkstruct]은 최약 사전 조건으로 표현한 프레임 규칙 [wp_frame] 및 귀결 규칙 [wp_conseq]에
해당하는 추론 규칙을 만족해야 한다.

Parameter mkstruct_frame : forall (F:formula) H Q,
  (mkstruct F Q) \* H ==> mkstruct F (Q \*+ H).

Parameter mkstruct_conseq : forall (F:formula) Q1 Q2,
  Q1 ===> Q2 ->
  mkstruct F Q1 ==> mkstruct F Q2.

(** In addition, the user manipulating a formula produced by [wpgen] should be
    able to discard the predicate [mkstruct] from the head of the output when
    there is no need to apply the frame rule or the rule of consequence. The
    erasure property is captured by the following entailment. *)

[wpgen]이 만든 공식을 사용할 때 프레임 규칙이나 귀결 규칙이 필요 없으면 출력 맨 앞의 [mkstruct]을
제거할 수 있어야 한다. 다음 함의가 이 성질을 나타낸다.

Parameter mkstruct_erase : forall (F:formula) Q,
  F Q ==> mkstruct F Q.

(** Moreover, in order to complete the soundness proof for [wpgen], the
    predicate [mkstruct] should be covariant: if [F1] entails [F2], then
    [mkstruct F1] should entail [mkstruct F2]. *)

또한 [wpgen]의 건전성 증명을 마치려면 [mkstruct]이 공변이어야 한다. 즉 [F1]이 [F2]를 함의하면
[mkstruct F1]도 [mkstruct F2]를 함의해야 한다.

Parameter mkstruct_monotone : forall F1 F2 Q,
  (forall Q, F1 Q ==> F2 Q) ->
  mkstruct F1 Q ==> mkstruct F2 Q.

End MkstructProp.

(* ----------------------------------------------------------------- *)
(** *** Realization of [mkstruct] *)

*** [mkstruct]의 구현

(** The great news is that there exists a predicate satisfying the four required
    properties of [mkstruct]. The definition may appear magic at first, and
    indeed there is no need to deeply understand it or the proofs that follow.
    The only critical observation is that there exists a predicate [mkstruct]
    satisfying the required properties. *)

[mkstruct]에 필요한 네 성질을 모두 만족하는 술어가 실제로 존재한다. 처음에는 정의가 뜻밖으로
보일 수 있다. 여기서는 정의나 뒤따르는 증명의 세부 사항보다 필요한 성질을 만족하는 [mkstruct]을
구성할 수 있다는 점에 주목하자.


-/

def mkstruct (F : Formula) : Formula := fun Q =>
  hexists (fun R => hstar (F R) (qwand R Q))

def wpgenClosedFun (e : Ctx) : Trm → Formula
  | .val v => mkstruct (wpgenVal v)
  | .var x => mkstruct (wpgenVar e x)
  | .fn x t => mkstruct (wpgenVal (.fn x (isubst (rem x e) t)))
  | .fixpoint f x t => mkstruct (wpgenVal (.fixpoint f x (isubst (rem x (rem f e)) t)))
  | .app t u => mkstruct (wpgenApp (isubst e (.app t u)))
  | .seq t u => mkstruct (wpgenSeq (wpgenClosedFun e t) (wpgenClosedFun e u))
  | .letIn x t u => mkstruct (wpgenLet (wpgenClosedFun e t) (fun v => wpgenClosedFun ((x,v) :: e) u))
  | .ite c t u => mkstruct (wpgenIf (isubst e c) (wpgenClosedFun e t) (wpgenClosedFun e u))

/-
Definition mkstruct (F:formula) : formula :=
  fun Q => \exists Q1, F Q1 \* (Q1 \--* Q).

(** The magic wand may appear somewhat puzzling, but the above statement is
    reminiscent from the statement of [wp_ramified], which captures the
    expressive power of all the structural reasoning rules of Separation Logic
    at once. If we unfold the definition of the magic wand, we can see more
    clearly that [mkstruct F] is a formula that describes a program that
    produces a postcondition [Q] when executed in the current state if and only
    if the formula [F] describes a program that produces a postcondtion [Q1] in
    a subset of the current state and if the postcondition [Q1] augmented with
    the remainder of the current state (i.e., the piece described by [H])
    corresponds to the postcondition [Q]. *)

분리 함의가 낯설다면 분리 논리의 모든 구조 규칙을 한꺼번에 표현하는 [wp_ramified]를 떠올려 보자.
분리 함의의 정의를 펼치면 [mkstruct F]의 뜻이 드러난다. 현재 상태에서 프로그램을 실행해 사후
조건 [Q]를 얻는 것은 다음 두 조건이 함께 성립하는 것과 동치다. 공식 [F]이 현재 상태의 일부에서
사후 조건 [Q1]을 내는 프로그램을 나타내고, 그 사후 조건 [Q1]에 상태의 나머지 부분([H])을 더하면
[Q]에 해당한다.

Definition mkstruct' (F:formula) : formula :=
  fun (Q:val->hprop) => \exists Q1 H, F Q1 \* H \* \[Q1 \*+ H ===> Q].

(** The four properties of [mkstruct] can be easily verified. *)

[mkstruct]의 네 성질은 쉽게 확인할 수 있다.

Lemma mkstruct_frame : forall F H Q,
  (mkstruct F Q) \* H ==> mkstruct F (Q \*+ H).
Proof using. intros. unfold mkstruct. xpull. intros Q'. xsimpl*. Qed.

Lemma mkstruct_conseq : forall F Q1 Q2,
  Q1 ===> Q2 ->
  mkstruct F Q1 ==> mkstruct F Q2.
Proof using. introv WQ. unfold mkstruct. xpull. intros Q'. xsimpl*. Qed.

Lemma mkstruct_erase : forall F Q,
  F Q ==> mkstruct F Q.
Proof using. intros. unfold mkstruct. xsimpl. Qed.

Lemma mkstruct_monotone : forall F1 F2 Q,
  (forall Q, F1 Q ==> F2 Q) ->
  mkstruct F1 Q ==> mkstruct F2 Q.
Proof using. introv WF. unfolds mkstruct. xpull. intros Q'. xchanges WF. Qed.

(* ----------------------------------------------------------------- *)
(** *** Definition of [wpgen] with [mkstruct] *)

*** [mkstruct]을 포함한 [wpgen]의 정의

(** The final definition of [wpgen] refines the previous one by inserting the
    [mkstruct] predicate at the front of the [match t with] construct. *)

[wpgen]의 최종 정의는 이전 정의의 [match t with] 앞에 술어 [mkstruct]을 붙인 것이다.

Fixpoint wpgen (E:ctx) (t:trm) : formula :=
  mkstruct (match t with
  | trm_val v => wpgen_val v
  | trm_var x => wpgen_var E x
  | trm_fun x t1 => wpgen_val (val_fun x (isubst (rem x E) t1))
  | trm_fix f x t1 => wpgen_val (val_fix f x (isubst (rem x (rem f E)) t1))
  | trm_app t1 t2 => wpgen_app (isubst E t)
  | trm_seq t1 t2 => wpgen_seq (wpgen E t1) (wpgen E t2)
  | trm_let x t1 t2 => wpgen_let (wpgen E t1) (fun v => wpgen ((x,v)::E) t2)
  | trm_if t0 t1 t2 => wpgen_if (isubst E t0) (wpgen E t1) (wpgen E t2)
  end).

(** To avoid clutter in reading the output of [wpgen], we introduce a
    lightweight shorthand to denote [mkstruct F], allowing it to display simply
    as [`F]. *)

[wpgen]의 출력을 읽기 편하게 [mkstruct F]를 [`F]로 표시하는 짧은 표기를 도입한다.

Notation "` F" := (mkstruct F) (at level 10, format "` F") : wpgen_scope.

(** Once again, we temporarily axiomatize the soundness result for the purpose
    of looking at how that result can be exploited in practice. *)

이번에도 건전성을 잠시 공리로 두고 실제 증명에서 어떻게 쓰는지 살펴보자.

Parameter triple_app_fun_from_wpgen : forall v1 v2 x t1 H Q,
  v1 = val_fun x t1 ->
  H ==> wpgen ((x,v2)::nil) t1 Q ->
  triple (trm_app v1 v2) H Q.

(* ================================================================= *)
(** ** Implementation of X-tactics *)

** X 전술 구현

(* ----------------------------------------------------------------- *)
(** *** X-lemmas for Implementing X-tactics *)

*** X 전술 구현에 필요한 보조정리

(** The last major step in the setup of our verification framework consists of
    lemmas and tactics to assist in the processing of formulas produced by
    [wpgen]. For each term construct, and for [mkstruct], we introduce a
    dedicated lemma, called "x...-lemma", to help with the elimination of that
    construct. *)

검증 체계를 구성하는 마지막 단계는 [wpgen]이 만든 공식을 다룰 보조정리와 전술을 마련하는 것이다.
각 항 구문과 [mkstruct]에 대해 그 구문을 제거하는 전용 보조정리를 하나씩 도입한다. 이름은 x로
시작한다.

(** [xstruct_lemma] is a reformulation of [mkstruct_erase]. *)

[xstruct_lemma]는 [mkstruct_erase]을 다시 표현한 것이다.

Lemma xstruct_lemma : forall F H Q,
  H ==> F Q ->
  H ==> mkstruct F Q.
Proof using. introv M. xchange M. applys mkstruct_erase. Qed.

(** [xval_lemma] reformulates the definition of [wpgen_val]. It just unfolds the
    definition. *)

[xval_lemma]는 [wpgen_val]의 정의를 펼쳐 쓴 것이다.

Lemma xval_lemma : forall v H Q,
  H ==> Q v ->
  H ==> wpgen_val v Q.
Proof using. introv M. applys M. Qed.

(** [xlet_lemma] reformulates the definition of [wpgen_let]. It just unfolds the
    definition. *)

[xlet_lemma]는 [wpgen_let]의 정의를 펼쳐 쓴 것이다.

Lemma xlet_lemma : forall H F1 F2of Q,
  H ==> F1 (fun v => F2of v Q) ->
  H ==> wpgen_let F1 F2of Q.
Proof using. introv M. xchange M. Qed.

(** Likewise, [xseq_lemma] reformulates [wpgen_seq]. *)

마찬가지로 [xseq_lemma]는 [wpgen_seq]를 다시 표현한다.

Lemma xseq_lemma : forall H F1 F2 Q,
  H ==> F1 (fun v => F2 Q) ->
  H ==> wpgen_seq F1 F2 Q.
Proof using. introv M. xchange M. Qed.

(** [xapp_lemma] applies to goals produced by [wpgen] on an application. In such
    cases, the proof obligation is of the form [H ==> (wpgen_app t) Q].
    [xapp_lemma] reformulates the frame-consequence rule in a way that enables
    exploiting a specification triple for a function to reason about a call to
    that function. *)

[xapp_lemma]는 함수 적용에서 [wpgen]이 생성한 목표에 적용한다. 이때 증명할 명제는
[H ==> (wpgen_app t) Q] 꼴이다. [xapp_lemma]는 함수의 명세 트리플로 그 함수의 호출을 추론할 수
있도록 프레임·귀결 규칙을 다시 표현한다.

Lemma xapp_lemma : forall t Q1 H1 H2 H Q,
  triple t H1 Q1 ->
  H ==> H1 \* H2 ->
  Q1 \*+ H2 ===> Q ->
  H ==> wpgen_app t Q.
Proof using.
  introv M WH WQ. unfold wpgen_app. xsimpl. applys* triple_conseq_frame M.
Qed.

(** [xwp_lemma] is another name for [triple_app_fun_from_wpgen]. It is used for
    establishing a triple for a function application. *)

[xwp_lemma]는 [triple_app_fun_from_wpgen]의 다른 이름이다. 함수 적용의 트리플을 증명할 때
사용한다.

Lemma xwp_lemma : forall v1 v2 x t1 H Q,
  v1 = val_fun x t1 ->
  H ==> wpgen ((x,v2)::nil) t1 Q ->
  triple (trm_app v1 v2) H Q.
Proof using. introv M1 M2. applys* triple_app_fun_from_wpgen. Qed.

(* ----------------------------------------------------------------- *)
(** *** Example Proofs using X-lemmas *)

*** X 보조정리를 사용하는 증명 예제

(** Let us illustrate how "x-lemmas" help clarifying verification proof scripts.

X 보조정리를 사용하면 검증용 증명 스크립트가 어떻게 간결해지는지 살펴보자.
    *)

Module ProofsWithXlemmas.
Import ExamplePrograms.
Open Scope wpgen_scope.

Lemma triple_incr : forall (p:loc) (n:int),
  triple (trm_app incr p)
    (p ~~> n)
    (fun _ => p ~~> (n+1)).
Proof using.
  intros.
  applys xwp_lemma. { reflexivity. }
  (* Here the [wpgen] function computes. *)

여기서 [wpgen] 함수가 계산된다.
  simpl.
  (* Observe how each node begin with [mkstruct].
     Observe how program variables are all eliminated. *)

모든 노드가 [mkstruct]으로 시작하고 프로그램의 변수는 모두 사라졌음을 확인하자.
  applys xstruct_lemma.
  applys xlet_lemma.
  applys xstruct_lemma.
  applys xapp_lemma. { apply triple_get. } { xsimpl. }
  xpull; intros ? ->.
  applys xstruct_lemma.
  applys xlet_lemma.
  applys xstruct_lemma.
  applys xapp_lemma. { apply triple_add. } { xsimpl. }
  xpull; intros ? ->.
  applys xstruct_lemma.
  applys xapp_lemma. { apply triple_set. } { xsimpl. }
  xsimpl.
Qed.

(** **** Exercise: 2 stars, standard, especially useful (triple_succ_using_incr_with_xlemmas)

**** 연습문제: 별 2개, 표준, 특히 유용 (triple_succ_using_incr_with_xlemmas)

    Using x-lemmas, simplify the proof of [triple_succ_using_incr], which was
    carried out using triples in chapter [Rules]. *)

[Rules] 장에서 트리플로 증명한 [triple_succ_using_incr]를 X 보조정리로 더 간단하게 증명하라.

Lemma triple_succ_using_incr_with_xlemmas : forall (n:int),
  triple (trm_app succ_using_incr n)
    \[]
    (fun v => \[v = n+1]).
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

End ProofsWithXlemmas.


(* ----------------------------------------------------------------- *)
(** *** Definition of X-tactics *)

*** X 전술의 정의

(** Next, for each x-lemma, we introduce a dedicated tactic to apply that lemma
    and perform the associated bookkeeping. [xstruct] eliminates the leading
    [mkstruct] that appears in a goal of the form [H ==> mkstruct F Q]. *)

각 X 보조정리를 적용하고 그에 따르는 정리 작업까지 수행하는 전용 전술을 도입한다. [xstruct]는
[H ==> mkstruct F Q] 꼴의 목표 맨 앞에 있는 [mkstruct]을 제거한다.

Tactic Notation "xstruct" :=
  applys xstruct_lemma.

(** The tactics [xval], [xseq] and [xlet] invoke the corresponding x-lemmas,
    after calling [xstruct] if a leading [mkstruct] is in the way. *)

[xval], [xseq], [xlet]는 각각 해당 보조정리를 호출한다. 맨 앞에 [mkstruct]이 있으면 먼저
[xstruct]을 호출한다.

Tactic Notation "xstruct_if_needed" :=
  try match goal with |- ?H ==> mkstruct ?F ?Q => xstruct end.

Tactic Notation "xval" :=
  xstruct_if_needed; applys xval_lemma.

Tactic Notation "xlet" :=
  xstruct_if_needed; applys xlet_lemma.

Tactic Notation "xseq" :=
  xstruct_if_needed; applys xseq_lemma.

(** [xapp_nosubst] applys [xapp_lemma], after calling [xseq] or [xlet] if
    applicable. Further on, we will define [xapp] as an enhanced version of
    [xapp_nosubst] that is able to automatically perform substitutions. *)

[xapp_nosubst]는 적용할 수 있으면 먼저 [xseq]나 [xlet]를 호출한 뒤 [xapp_lemma]를 적용한다.
뒤에서는 [xapp_nosubst]를 확장해 치환까지 자동으로 처리하는 [xapp]을 정의한다.

Tactic Notation "xseq_xlet_if_needed" :=
  try match goal with |- ?H ==> mkstruct ?F ?Q =>
  match F with
  | wpgen_seq ?F1 ?F2 => xseq
  | wpgen_let ?F1 ?F2of => xlet
  end end.

Tactic Notation "xapp_nosubst" constr(E) :=
  xseq_xlet_if_needed; xstruct_if_needed;
  applys xapp_lemma E; [ xsimpl | xpull ].

(** [xwp] applys [xwp_lemma], then requests Rocq to evaluate the [wpgen]
    function. (For technical reasons, in the definition shown below we need to
    explicitly request the unfolding of [wpgen_var].) *)

[xwp]는 [xwp_lemma]를 적용한 뒤 Rocq에 [wpgen] 함수의 계산을 요청한다. 아래 정의에서는 기술적인
이유로 [wpgen_var]의 정의를 펼치라는 요청을 명시해야 한다.

Tactic Notation "xwp" :=
  intros; applys xwp_lemma;
  [ first [ reflexivity | eassumption ]
  | simpl; unfold wpgen_var; simpl ].

(** Now let us revisit the previous proof scripts using x-tactics instead of
    x-lemmas. The reader is invited to contemplate the gain in conciseness. *)

앞의 증명 스크립트를 X 전술로 다시 작성해 보자. X 보조정리를 직접 썼을 때와 비교해 얼마나
짧아졌는지 확인할 수 있다.

Module ProofsWithXtactics.
Import ExamplePrograms.
Open Scope wpgen_scope.

Lemma triple_incr : forall (p:loc) (n:int),
  triple (trm_app incr p)
    (p ~~> n)
    (fun _ => p ~~> (n+1)).
Proof using.
  xwp.
  xapp_nosubst triple_get. intros ? ->.
  xapp_nosubst triple_add. intros ? ->.
  xapp_nosubst triple_set.
  xsimpl.
Qed.

(** **** Exercise: 2 stars, standard, especially useful (triple_succ_using_incr_with_xtactics)

**** 연습문제: 별 2개, 표준, 특히 유용 (triple_succ_using_incr_with_xtactics)

    Using x-tactics, prove [succ_using_incr]. *)

X 전술로 [succ_using_incr]를 증명하라.

Lemma triple_succ_using_incr_with_xtactics : forall (n:int),
  triple (trm_app succ_using_incr n)
    \[]
    (fun v => \[v = n+1]).
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

End ProofsWithXtactics.

(* ----------------------------------------------------------------- *)
(** *** Improved Postprocessing for [xapp]. *)

*** [xapp]의 후처리 개선

(** The above proofs frequently exhibit the patterns [intros ? ->] or
    [intros ? x ->] for some variable [x]. This pattern is typically occurs
    whenever the specification of the function being called in the code features
    a postcondition of the form [fun v => \[v = ..]] or of the form
    [fun v => \[v = ..] \* ..]. Let us devise a tactic called [xapp] to
    automatically handle this pattern.

앞의 증명에는 [intros ? ->] 또는 어떤 변수 [x]에 대해 [intros ? x ->]가 자주 나온다. 대개
호출하는 함수의 명세에 [fun v => \[v = ..]]나 [fun v => \[v = ..] \* ..] 꼴의 사후 조건이 있을
때다. 이 패턴을 자동으로 처리하는 전술 [xapp]을 만들자.

    The pattern in its implementation matches on the shape of the goal being
    produced by a call to [xapp_nosubst]. It attempts to perform the
    introduction and the substitution. The reader need not follow through the
    details of this Ltac definition. *)

구현에서는 [xapp_nosubst]를 호출한 뒤 생긴 목표의 형태를 확인해 변수 도입과 치환을 시도한다.
여기서는 Ltac 정의의 세부 사항까지 이해할 필요는 없다.

Tactic Notation "xapp_try_subst" := (* for internal use only *)

내부용
  try match goal with
  | |- forall (r:val), (r = _) -> _ => intros ? ->
  | |- forall (r:val), forall x, (r = _) -> _ =>
      let y := fresh x in intros ? y ->; revert y
  end.

Tactic Notation "xapp" constr(E) :=
  xapp_nosubst E; xapp_try_subst.

(* ----------------------------------------------------------------- *)
(** *** Database of Specification Lemmas for the [xapp] Tactic. *)

*** [xapp] 전술을 위한 명세 보조정리 데이터베이스

(** Explicitly providing arguments to [xapp_nosubst] or [xapp] is tedious. To
    avoid this effort, we set up a database of specification lemmas. Using this
    database, [xapp] can automatically look up the relevant specification. The
    actual CFML tool uses a proper lookup table binding function names to
    specification lemmas. In this course, however, we'll rely on a simpler
    mechanism, based on standard hints for [eauto]. In this setting, we can
    register specification lemmas using the [Hint Resolve ... : triple] command,
    as illustrated below. *)

[xapp_nosubst]나 [xapp]에 매번 인자를 주는 일은 번거롭다. 명세 보조정리를 데이터베이스로 모아
두면 [xapp]이 적절한 명세를 자동으로 찾을 수 있다. 실제 CFML은 함수 이름과 명세 보조정리를
연결하는 조회 테이블을 쓴다. 이 수업에서는 [eauto]의 표준 힌트를 이용하는 더 간단한 방법을 쓴다.
다음 예처럼 [Hint Resolve ... : triple] 명령으로 명세를 등록할 수 있다.

#[global] Hint Resolve triple_get triple_set triple_ref
                       triple_free triple_add : triple.

(** The argument-free variants [xapp_subst] and [xapp] are implemented by
    invoking [eauto with triple] to retrieve the relevant specification.

인자가 없는 [xapp_subst]와 [xapp]은 [eauto with triple]을 호출해 알맞은 명세를 가져온다.

    One shortcoming of the version of the [xapp] tactic that leverages the
    [triple] database is that it is not able to automatically apply
    specifications that involve a premise that [eauto] cannot solve. To exploit
    such specifications, we need to provide the specification explicitly using
    [xapp E]. This tactic is defined in [LibSepReference.v]. Its implementation
    is a bit technical, we do not describe it here. *)

[triple] 데이터베이스를 쓰는 [xapp]에는 한계가 있다. 전제 중 [eauto]가 해결하지 못하는 것이
있으면 해당 명세를 자동 적용할 수 없다. 이때는 [xapp E]로 명세를 명시한다. 이 전술은
[LibSepReference.v]에 정의되어 있다. 구현이 다소 복잡해 여기서는 세부 사항을 생략한다.

Tactic Notation "xapp_nosubst" :=
  xseq_xlet_if_needed; xstruct_if_needed;
  applys xapp_lemma; [ solve [ eauto with triple ] | xsimpl | xpull ].

Tactic Notation "xapp" :=
  xapp_nosubst; xapp_try_subst.

(* ----------------------------------------------------------------- *)
(** *** Demo of Verification using X-tactics *)

*** x-전술로 검증하기

Module ProofsWithAdvancedXtactics.
Import ExamplePrograms.
Open Scope wpgen_scope.

(** The tactics defined in the previous sections may be used to complete proofs
    like done in the first two chapters of the course. For example, here is the
    proof of the increment function. *)

앞 절에서 정의한 전술을 사용하면 처음 두 장에서 보았던 방식으로 증명을 완성할 수 있다. 예를 들어
다음은 증가 함수를 검증하는 증명이다.

Lemma triple_incr : forall (p:loc) (n:int),
  triple (trm_app incr p)
    (p ~~> n)
    (fun _ => p ~~> (n+1)).
Proof using.
  xwp. xapp. xapp. xapp. xsimpl.
Qed.

#[global] Hint Resolve triple_incr : triple.

(** In summary, we have shown how to leverage [wpgen], x-lemmas and x-tactics to
    implement the core of a practical verification framework based on Separation
    Logic. *)

지금까지 [wpgen]과 x-보조정리, x-전술을 사용해 분리 논리 기반 검증 프레임워크의 핵심 기능을
구현하는 방법을 살펴보았다.

End ProofsWithAdvancedXtactics.

(* ================================================================= *)
(** ** Reasoning about Local Functions *)

** 지역 함수에 관해 추론하기

Module ExampleLocalFunWpgen.
Import DemoPrograms WpgenExec2.
Open Scope wpgen_scope.

(** Consider the following program, which defines a local function named [f] for
    incrementing a reference cell [p], then invokes [f()] twice. The purpose of
    this example is to illustrate how to reason about a local function.

다음 프로그램은 참조 셀 [p]의 값을 1 늘리는 지역 함수 [f]를 정의한 뒤 [f()]를 두 번 호출한다. 이
예제로 지역 함수를 어떻게 추론하는지 살펴보자.

OCaml:

  fun p ->
    let f = (fun () -> incr p) in
    f();
    f()
*)

Definition incrtwice : val :=
  <{ fun 'p =>
       let 'f = (fun_ 'u => incr 'p) in
       'f ();
       'f () }>.

(** There are two possible approaches to reasoning about this code.

이 코드를 추론하는 방법은 두 가지다.

    In the first approach, we store the hypothesis capturing that [f] has for
    code [fun () -> incr p], and each time we encounter a call to [f], we
    "inline" the code of [f] at the call site. This approach is very effective
    when [f] has a unique occurrence. However, if [f] has multiple occurrences,
    then the user has to reason several times about the same code pattern.

첫 번째 방법은 [f]의 코드가 [fun () -> incr p]라는 가설을 보관해 두었다가 [f]의 호출을 만날
때마다 호출 위치에 [f]의 코드를 직접 펼쳐 넣는 ‘인라이닝’이다. [f]가 한 번만 등장하면
효과적이지만 여러 번 등장하면 같은 코드를 번번이 다시 추론해야 한다.

    The second approach yields a modular proof. When reasoning about the
    definition of [f], we assert and prove a specification for [f], then
    immediately discard any information revealing what the code of [f] is. Then,
    each time we encounter a call to [f], we use [xapp] to leverage the
    specification of the local function [f], exactly like we have been doing
    everywhere for reasoning about calls to top-level functions.

두 번째 방법으로는 모듈식 증명을 얻는다. [f]의 정의를 다룰 때 [f]의 명세를 작성하고 증명한 뒤,
[f]의 코드를 드러내는 정보는 곧바로 버린다. 그다음부터는 [f] 호출을 만날 때마다 [xapp]로 지역
함수 [f]의 명세를 적용한다. 지금까지 최상위 함수의 호출을 다룬 방식과 똑같다.

    Let us illustrate the two approaches, and introduce on the way a few
    additional x-tactics relevant for local functions. *)

두 방법을 예제로 살펴보면서 지역 함수를 다루는 몇 가지 x-전술도 함께 도입한다.

(* ----------------------------------------------------------------- *)
(** *** 1. Reasoning about Local Functions by Inlining *)

*** 1. 인라이닝으로 지역 함수 추론하기

(** To begin with, let us naively attempt to use the tactics [xlet] and [xval]
    to reason about the function definitions. *)

먼저 [xlet]과 [xval] 전술을 그대로 사용해 함수 정의를 추론해 보자.

Lemma triple_incrtwice_using_xval : forall (p:loc) (n:int),
  triple (incrtwice p)
    (p ~~> n)
    (fun _ => p ~~> (n+2)).
Proof using.
  xwp.
(** At this point, we have the formula for the body of the function [incrtwice],
    which binds (under the name [v]) the value [fun {"u"} => {incr p}]. *)

이 시점에는 함수 [incrtwice]의 본문에 해당하는 논리식이 있다. 이 식은 값 [fun {"u"} => {incr p}]에
[v]라는 이름을 붙인다.
  xlet.
(** By typing [xlet], we focus on this value [fun {"u"} => {incr p}]. The tactic
    [xval] then substitutes this value throughout the remaining of the formula.

[xlet]을 입력하면 값 [fun {"u"} => {incr p}]에 집중할 수 있다. 이어서 [xval]을 적용하면 남은
논리식 전체에서 변수가 이 값으로 치환된다.
    *)
  xval.
(** Because the body of [incrtwice] contains two calls to the local function
    [f], the resulting formula contains two copies of the function
    [fun {"u"} => {incr p}]. This kind of duplication, in general, is
    problematic, because the size of the formulae grow significantly. *)

[incrtwice]의 본문이 지역 함수 [f]를 두 번 호출하므로, 그 결과로 얻는 식에는 함수
[fun {"u"} => {incr p}]의 사본이 두 개 생긴다. 이런 중복은 논리식의 크기를 크게 키우므로 대체로
문제가 된다.
Abort.

(** We therefore introduce a variant of the [xlet] tactic, called [xletval],
    that processes let-bindings by introducing an equality in the Rocq context.
    For example, for our local function [f], a fresh hypothesis named [f] of
    type [val] is introduced, and an hypothesis of type asserting that [f] is
    equal to [fun {"u"} => {incr p}] is provided to characterize the value [f].
    Let us first defined the tactic [xval], then illustrate its usage. *)

그래서 Rocq 문맥에 등식을 도입해 let 바인딩을 처리하는 [xlet]의 변형 [xletval]을 도입한다. 예를
들어 지역 함수 [f]의 경우, 문맥에 [val] 타입의 새 가설 [f]를 도입하고 [f]가
[fun {"u"} => {incr p}]와 같다는 가설을 추가해 값 [f]를 규정한다. 먼저 전술 [xval]을 정의한 뒤
사용 예를 보자.

(** The tactic [xletval] applies to formulae arising from terms of the form
    [let x = v1 in t2]. It processes the binding [let x = v1] by introducing in
    the goal a universal quantification over a variable [x] and over an
    hypothesis of type [x = v1]. *)

[xletval]은 [let x = v1 in t2] 형태의 항에서 얻은 논리식에 적용한다. [let x = v1] 바인딩을
처리할 때 목표에 변수 [x]와 [x = v1] 타입의 가설에 대한 전칭 양화를 도입한다.

Lemma xletval_lemma : forall H v1 F2of Q,
  (forall x, x = v1 -> H ==> F2of x Q) ->
  H ==> wpgen_let (mkstruct (wpgen_val v1)) F2of Q.
Proof using.
  introv M. applys xlet_lemma. apply xstruct_lemma.
  apply xval_lemma. applys* M.
Qed.

Tactic Notation "xletval" :=
  xstruct_if_needed; applys xletval_lemma.

Lemma triple_incrtwice_using_xletval : forall (p:loc) (n:int),
  triple (incrtwice p)
    (p ~~> n)
    (fun _ => p ~~> (n+2)).
Proof using.
  xwp. xletval. intros f Hf.
(** As announced, reasoning about the local function definition using [xletval]
    introduces a name [f] and an hypothesis [Hf] of type
    [f = <{ fun {"u"} => {incr p} }>]

앞서 설명한 대로 지역 함수 정의에 [xletval]을 적용하면 이름 [f]와
[f = <{ fun {"u"} => {incr p} }>] 타입의 가설 [Hf]가 도입된다.

    There remains to reason about calls to the function [f]. Let us first show
    how it could be done step by step. We will subsequently define a tactic,
    named [xappfun], to improve conciseness. To reason about the remaining of
    the code of [incrtwice], we begin by focusing on the first call to [f()],
    using [xseq]. *)

이제 함수 [f]의 호출을 추론할 차례다. 먼저 한 단계씩 살펴본 뒤 같은 과정을 더 짧게 쓸 수 있는
전술 [xappfun]을 정의한다. [incrtwice]의 나머지 코드를 다루려면 [xseq]로 첫 번째 [f()] 호출에
집중한다.
  xseq.
(** At this stage, we can remove the leading [mkstruct], unfold the definition
    of [wgpgen_app], and simplify the resulting statement using [xsimpl]. *)

여기서 맨 앞의 [mkstruct]를 제거하고 [wgpgen_app]의 정의를 펼친 뒤, [xsimpl]로 얻어진 명제를
단순화할 수 있다.
  xstruct. unfold wpgen_app. xsimpl.
(** We are left with proving that [f()] admits a certain behaviour, under the
    hypothesis that the code of [f] is [fun {"u"} => {incr p}]. We can make
    progress by invoking the tactic [xwp], exactly as we do for reasoning about
    top-level functions. *)

이제 [f]의 코드가 [fun {"u"} => {incr p}]라는 가정 아래에서 [f()]가 주어진 동작을 한다는 사실을
보이면 된다. 최상위 함수를 추론할 때와 똑같이 [xwp] 전술을 호출해 증명을 진행한다.
   xwp.
(** There remains to reason about the code from the body of the function [f],
    that is, the instruction [incr p]. We can use [xapp] for that purpose. *)

이제 함수 [f]의 본문인 명령 [incr p]를 다루면 된다. 여기에는 [xapp]을 사용할 수 있다.
  xapp.
(** We could similarly handle the second call to [f], then complete the proof.
    Let us show how to do so in the next lemma, after introducing a tactic to
    factorize the proof pattern for reasoning about calls to local functions. *)

두 번째 [f] 호출도 같은 방식으로 다루면 증명이 끝난다. 지역 함수 호출에 반복해서 쓰는 증명
단계를 전술 하나로 묶은 뒤, 다음 보조정리에서 증명을 마무리해 보자.
Abort.

(** The tactic [xappfun] applies to formulae arising from function calls of the
    form [f v] where [f] is a local function previously handled using [xletval].
    Essentially, this tactic inline the formula associated with the body of [f],
    specializing the body to the argument [v]. *)

[xappfun]은 [f v] 형태의 호출에서 얻은 논리식에 적용하며, 이때 [f]는 앞에서 [xletval]로 처리한
지역 함수다. 이 전술은 [f]의 본문에 해당하는 논리식을 호출 자리에 펼쳐 넣고 본문을 인자 [v]에
맞게 특수화한다.

Lemma xappfun_lemma : forall t H Q,
  triple t H Q ->
  H ==> wpgen_app t Q.
Proof using. introv M. unfold wpgen_app. xsimpl*. Qed.

Tactic Notation "xappfun" :=
  xseq_xlet_if_needed; xstruct_if_needed; applys xappfun_lemma; xwp.

(** Let us revisit the previous proof using this new tactic [xappfun]. *)

새 전술 [xappfun]을 사용해 앞의 증명을 다시 살펴보자.

Lemma triple_incrtwice_using_xletva_and_xapp_fun : forall (p:loc) (n:int),
  triple (incrtwice p)
    (p ~~> n)
    (fun _ => p ~~> (n+2)).
Proof using.
  xwp.
  xletval. intros f Hf. (* Reason about the definition of [f]. *)

[f]의 정의를 다룬다.
  xappfun. (* Reason about the 1st call to [f]. *)

[f]의 첫 번째 호출을 다룬다.
  xapp. (* Reason about the call to [incr] triggered by the 1st call to [f]. *)

첫 번째 [f] 호출로 실행되는 [incr] 호출을 다룬다.
  xappfun. (* Reason about the 2nd call to [f]. *)

[f]의 두 번째 호출을 다룬다.
  xapp. (* Reason about the call to [incr] triggered by the 2nd call to [f]. *)

두 번째 [f] 호출로 실행되는 [incr] 호출을 다룬다.
  xsimpl. math. (* Conclude the proof. *)

증명을 마무리한다.
Qed.

(** This completes the presentation of the first approach. As illustrated in the
    example proof above, reasoning twice about the body of the function [f]
    leads to some duplication. The second approach shows how to avoid
    duplication, by stating and proving a specification for [f]. *)

이것으로 첫 번째 방법을 살펴보았다. 예제에서처럼 [f]의 본문을 두 번 추론하면 증명 일부가
중복된다. 두 번째 방법에서는 [f]의 명세를 작성하고 증명해 이 중복을 피한다.

(* ----------------------------------------------------------------- *)
(** *** 2. Reasoning about Local Functions Modularly *)

*** 2. 지역 함수를 모듈식으로 추론하기

(** In the second approach, immediately after obtaining the hypothesis that [f]
    has code [fun {"u"} => {incr p}], we establish a specification for [f],
    expressed using a triple, then discard the hypothesis about the code of [f].

두 번째 방법에서는 [f]의 코드가 [fun {"u"} => {incr p}]라는 가설을 얻은 직후 트리플로 [f]의
명세를 작성하고 증명한다. 그러고 나서 [f]의 코드에 관한 가설을 버린다.
    *)

Lemma triple_incrtwice_with_assert : forall (p:loc) (n:int),
  triple (incrtwice p)
    (p ~~> n)
    (fun _ => p ~~> (n+2)).
Proof using.
(** We begin the proof like the previous one. *)

증명은 앞에서와 같은 방식으로 시작한다.
  xwp. xletval. intros f Hf.
(** As soon as [f] is introduced, we assert the specification of this function.

[f]를 도입하자마자 이 함수의 명세를 제시한다.
    *)
  assert (Sf : forall (m:int),
    triple <{ f () }> (p ~~> m) (fun _ => p ~~> (m+1))). {
(** To establish this specification, we inline the code of [f]. This is the one
    and only place where we inline the code of [f]. *)

명세를 증명하기 위해 [f]의 코드를 펼친다. 증명 전체에서 [f]의 코드를 펼치는 곳은 여기 한
군데뿐이다.
    intros. subst f.
(** Then, we complete the verification of [f] as usual. *)

그런 다음 평소처럼 [f]의 검증을 마친다.
    xwp. xapp. xsimpl. }
(** We have introduced an hypothesis [Sf] that characterizes the behavior of [f]
    by means of a triple. We can drop the hypothesis about the code of [f]. *)

이제 트리플로 [f]의 동작을 기술하는 가설 [Sf]가 생겼으므로 [f]의 코드에 관한 가설을 버릴 수
있다.
    clear Hf.
(** The remaining of the proof now proceeds just like if [f] was a top-level
    function, using [xapp] for reasoning about each call to [f]. *)

이후에는 [f]가 최상위 함수일 때와 똑같이 증명을 진행한다. [f]의 각 호출을 [xapp]로 추론하면
된다.
  xapp.
  xapp.
  xsimpl.
  math.
Qed.

(** The tactic [xfun] applies to a formula arising from terms of the form
    [let f = (fun x -> t1) in t2]. This tactic simulates the invokation of
    [assert] over the desired specification for [f]. The tactic [xfun] takes as
    argument the desired specification for the function. For example, in the
    proof of [incrtwice] we will use a call of the form:

[xfun] 전술은 [let f = (fun x -> t1) in t2] 형태의 항에서 얻은 논리식에 적용한다. 이 전술은 [f]에
대해 원하는 명세를 인자로 받아, 그 명세에 [assert]를 적용하는 과정을 대신한다. 예를 들어
[incrtwice]를 증명할 때는 다음처럼 호출한다.

    xfun (fun f => forall (m:int),
      triple <{ f () }> (p ~~> m) (fun _ => p ~~> (m+1)))
*)

Lemma xfun_lemma : forall (Sof:val->Prop) H v1 F2of Q,
  Sof v1 ->
  (forall x, Sof x -> H ==> F2of x Q) ->
  H ==> wpgen_let (mkstruct (wpgen_val v1)) F2of Q.
Proof using. introv Sf M. applys xletval_lemma. intros ? ->. applys* M. Qed.

Tactic Notation "xfun" constr(Sof) :=
  let f := fresh in let Hf := fresh in
  xstruct_if_needed; applys (@xfun_lemma Sof).

(** We are ready, at last, to show an elegant proof script for [incrtwice]. *)

이제 [incrtwice]의 증명 스크립트를 간결하게 작성할 수 있다.

Lemma triple_incrtwice_with_xfun : forall (p:loc) (n:int),
  triple (incrtwice p)
    (p ~~> n)
    (fun _ => p ~~> (n+2)).
Proof using.
  xwp.
(** The key step is to invoke [xfun] by providing the desired specification for
    the local function [f]. *)

핵심 단계는 지역 함수 [f]에 대해 원하는 명세를 인자로 주어 [xfun]을 호출하는 것이다.
  xfun (fun (f:val) => forall (m:int),
    triple <{ f () }> (p ~~> m) (fun _ => p ~~> (m+1))).
(** The verification of the local function [f] is similar to that of any
    top-level function. *)

지역 함수 [f] 자체를 검증하는 과정은 최상위 함수를 검증할 때와 비슷하다.
  { xwp. xapp. xsimpl. }
(** There remains to assign a name to the function and its specification. *)

남은 일은 함수와 그 명세에 각각 이름을 붙이는 것이다.
  intros f Sf.
(** The rest of the proof is the same as before. *)

나머지 증명은 앞에서와 같다.
  xapp.
  xapp.
  xsimpl.
  math.
Qed.

(** In summary, we have presented the tactic [xfun] for reasoning about local
    functions using the exact same mechanisms as for reasoning about top-level
    functions. The only difference is that the specification is not provided by
    the user as a lemma, but as an argument to [xfun]. Using the tactic [xfun]
    leads to modular proofs, whereby the body of the local function is only
    processed once by the user. *)

지금까지 살펴본 [xfun] 전술을 사용하면 최상위 함수와 똑같은 방식으로 지역 함수를 추론할 수 있다.
차이는 사용자가 명세를 별도의 보조정리로 제공하는 대신 [xfun]의 인자로 넘긴다는 것뿐이다. [xfun]으로
모듈식 증명을 구성하면 사용자는 지역 함수의 본문을 한 번만 다루면 된다.

(* ----------------------------------------------------------------- *)
(** *** 3. Exercises on Local Functions *)

*** 3. 지역 함수 연습문제

(** This section presents an exercice involving the verification of a program
    featuring a simple local functions, which consists of the 'successor'
    function.

이 절에서는 주어진 수에 1을 더하는 간단한 ‘후속자’ 함수를 지역 함수로 정의한 프로그램을
검증한다.

OCaml:

  fun n ->
    let f = (fun m -> m + 1) in
    let a = f 2 in
    f a
*)

Definition succtwice : val :=
  <{ fun 'n =>
       let 'f = (fun_ 'm => 'm + 1) in
       let 'a = 'f 'n in
       'f 'a }>.

(** **** Exercise: 2 stars, standard, optional (triple_succtwice_using_xletval)

**** 연습문제: 별 2개, 표준, 선택 (triple_succtwice_using_xletval)

    Verify the function [succtwice] using [xletval] and [xappfun], without using
    [xfun]. *)

[xfun]을 쓰지 않고 [xletval]과 [xappfun]으로 함수 [succtwice]를 검증하라.

Lemma triple_succtwice_using_xletval : forall (n:int),
  triple (succtwice n)
    \[]
    (fun r => \[r = n + 2]).
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** **** Exercise: 2 stars, standard, optional (triple_succtwice_using_xfun)

**** 연습문제: 별 2개, 표준, 선택 (triple_succtwice_using_xfun)

    Verify the function [succtwice] using [xfun]. *)

[xfun]을 사용해 함수 [succtwice]를 검증하라.

Lemma triple_succtwice_using_xfun : forall (n:int),
  triple (succtwice n)
    \[]
    (fun r => \[r = n + 2]).
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** A more challenging exercise, named [forloop], may be found near the end of
    the chapter. It can be resolved using the tactic [xfun], even without
    reading all the text from the 'optional material' section. *)

이 장 끝부분에는 조금 더 어려운 연습문제 [forloop]가 있다. ‘선택 학습’ 절을 다 읽지 않아도
[xfun] 전술을 이용해 풀 수 있다.

End ExampleLocalFunWpgen.

(* ================================================================= *)
(** ** Proof Structure and Proof Automation *)

** 증명 구조와 증명 자동화

(** When looking at a proof of the form [xwp. xapp. xapp. xapp. xsimpl.], where
    the application of tactics is fully directed by the code to be verified, one
    might wander why we do not take x-tactics one step further in terms of
    automation. Concretely, why not introduce a tactic for repeatedly applying
    the relevant x-tactics as far as possible?

[xwp. xapp. xapp. xapp. xsimpl.] 형태의 증명을 보면 검증할 코드가 어떤 전술을 적용할지 전부
결정한다. 그렇다면 x-전술을 좀 더 자동화해도 되지 않을까? 예를 들어 더 진행할 수 없을 때까지
적절한 x-전술을 계속 적용하는 전술을 만들면 어떨까?

    Such a tactic -- let's call it [xgo] -- can indeed be defined, and can prove
    handy for proving short programs compactly. However, it often turns out to
    be counterproductive when verifying nontrivial programs. Let us explain why.

그런 전술을 실제로 정의할 수 있다. 이를 [xgo]라고 부르자. 짧은 프로그램의 증명을 간결하게 쓸
때는 유용하지만, 프로그램이 복잡해지면 오히려 방해가 되는 경우가 많다. 그 이유를 살펴보자.

    In a nontrivial proof, calls to x-tactics do not appear in sequence: they
    are interleaved with conventional Rocq tactics for discharging side
    conditions. Typically, when reasoning about a function whose specification
    contains preconditions, [xapp] generates one subgoal for each precondition.
    Now, suppose that we have a sequence made of 3 such function calls. The
    proof script would look like:

복잡한 증명에서는 x-전술만 연이어서 호출하지 않는다. 도중에 일반 Rocq 전술을 사용해 부수 조건도
증명한다. 보통 함수 명세에 사전조건이 있으면 [xapp]는 사전조건마다 하위 목표를 하나씩 만든다.
이런 함수를 세 번 연달아 호출한다고 하자. 증명 스크립트는 다음과 같은 형태가 된다.

    xapp. { prove_side_1_1. } { prove_side_1_2. }
    xapp. { prove_side_2_1. } { prove_side_2_2. } { prove_side_2_3. }
    xapp. { prove_side_3_1. } { prove_side_3_2. } { prove_side_3_3. }

    If we use [xgo] instead of 3 calls to [xapp], we replace 3 calls to [xapp]
    with a single call to [xgo], which may seem at first sight like to be
    improvement. However, the proof script now looks like:

[xapp]를 세 번 호출하는 대신 [xgo]를 쓰면 [xgo] 한 번으로 그 세 호출을 대체할 수 있으니 얼핏
보면 개선된 듯하다. 그런데 이제 증명 스크립트는 다음처럼 된다.

    xgo. { prove_side_1_1. } { prove_side_1_2. }
    { prove_side_2_1. } { prove_side_2_2. } { prove_side_2_3. }
    { prove_side_3_1. } { prove_side_3_2. } { prove_side_3_3. }

    With [xgo], all the side-conditions are produced at once. Why is this a
    problem? Well suppose that either the code or the specifications of the
    functions being called are later modified. When we re-play the proof script
    with [xgo], a number of proof obligations will be added, others will be
    removed. The user will have no obvious way of associating proof obligations
    with the function call they arise from. In summary, in nontrivial proofs,
    the use of [xgo] just to make the proof script a tiny bit more concise makes
    proof scripts much harder to maintain.

[xgo]는 모든 부수 조건을 한꺼번에 생성한다. 무엇이 문제일까? 나중에 호출 대상 함수의 코드나
명세가 바뀌었다고 하자. [xgo]가 들어 있는 증명 스크립트를 다시 실행하면 어떤 증명 목표는 새로
생기고 어떤 목표는 사라진다. 그러면 사용자는 각 목표가 어느 함수 호출에서 나왔는지 파악하기
어렵다. 결국 복잡한 증명에서는 스크립트를 약간 줄이려고 [xgo]를 사용했다가 유지보수가 훨씬
어려워진다.

    One way to make proof script more concise without harming maintainability is
    to use a tactic call [xstep]. A call to [xstep n] invokes [n] times in a row
    the relevant x-tactic, with only the last of these x-tactics being allowed
    to produce subgoals. With [xstep n], we are able to factorize consecutive
    calls to certain x-tactics, yet we are forced to keep all the x-tactics that
    participate in structuring the proof scripts.

유지보수성을 해치지 않으면서 스크립트를 줄이는 한 가지 방법은 [xstep]이라는 전술을 사용하는
것이다. [xstep n]은 적절한 x-전술을 [n]번 연달아 호출하되, 마지막 전술만 하위 목표를 남길 수
있게 한다. 이렇게 하면 [xstep n]으로 연속된 x-전술 호출을 묶으면서도 증명 스크립트의 구조를
드러내는 호출은 그대로 남길 수 있다.

    A useful generalization is the tactic [xstep* n], which is like [xstep n]
    except that the x-tactics before the last one are allowed to produce
    subgoals as long as these subgoals are all solved by automation. The tactic
    [xgo*] can now be defined as [xstep* n] for the maximal possible value of
    [n], with a check that all the code has been processed, i.e., that the point
    of a [xsimpl] has been reached. Examples of usage of [xstep] and [xgo] are
    beyond the scope of this course. *)

이를 유용하게 일반화한 전술이 [xstep* n]이다. [xstep n]과 비슷하지만, 마지막 전술 이전에도 하위
목표가 생길 수 있으며 그 목표를 모두 자동으로 해결할 수 있어야 한다. 그러면 [xgo*]도 가능한 가장
큰 [n]에 대한 [xstep* n]으로 정의할 수 있다. 이때 코드 전체를 처리했는지, 즉 [xsimpl]을 적용할
지점에 이르렀는지도 검사한다. [xstep]과 [xgo]의 사용 예는 이 책에서 다루지 않는다.

(* ################################################################# *)
(** * Optional Material *)

* 선택 학습

(* ================================================================= *)
(** ** Additional Tactics [xconseq] and [xframe] *)

** 추가 전술 [xconseq]와 [xframe]

(** The tactic [xconseq] applies the weakening rule; from the perspective of the
    user, it replaces the current postcondition with a stronger one. Optionally,
    the tactic can be passed an explicit argument, using the syntax [xconseq Q].

[xconseq] 전술은 약화 규칙을 적용한다. 사용자의 입장에서 보면 현재 사후조건을 더 강한
사후조건으로 바꾸는 셈이다. 필요하면 [xconseq Q]처럼 명시적으로 인자를 넘길 수도 있다.

    The tactic is implemented by applying the lemma [xconseq_lemma], stated
    below. *)

이 전술은 아래의 보조정리 [xconseq_lemma]를 적용한다.

Lemma xconseq_lemma : forall Q1 Q2 H F,
  H ==> mkstruct F Q1 ->
  Q1 ===> Q2 ->
  H ==> mkstruct F Q2.

(** **** Exercise: 1 star, standard, optional (xconseq_lemma)

**** 연습문제: 별 1개, 표준, 선택 (xconseq_lemma)

    Prove the [xconseq_lemma]. *)

[xconseq_lemma]를 증명하라.

Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

Tactic Notation "xconseq" :=
  applys xconseq_lemma.

Tactic Notation "xconseq" constr(Q) :=
  applys xconseq_lemma Q.

(** The tactic [xframe] enables applying the frame rule on a formula produced by
    [wpgen]. The syntax [xframe H] is used to specify the heap predicate to
    keep, and the syntax [xframe_out H] is used to specify the heap predicate to
    frame out---everything else is kept. *)

[xframe] 전술을 쓰면 [wpgen]이 생성한 논리식에 프레임 규칙을 적용할 수 있다. [xframe H]는 남겨
둘 힙 술어를 지정한다. [xframe_out H]는 따로 떼어 둘 힙 술어를 지정하며 나머지는 모두 남겨 둔다.

Lemma xframe_lemma : forall H1 H2 H Q Q1 F,
  H ==> H1 \* H2 ->
  H1 ==> mkstruct F Q1 ->
  Q1 \*+ H2 ===> Q ->
  H ==> mkstruct F Q.

(** **** Exercise: 2 stars, standard, optional (xframe_lemma)

**** 연습문제: 별 2개, 표준, 선택 (xframe_lemma)

    Prove the [xframe_lemma]. Exploit the properties of [mkstruct]; do not try
    to unfold the definition of [mkstruct]. *)

[xframe_lemma]를 증명하라. [mkstruct]의 정의를 펼치지 말고 그 성질을 이용하라.

Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

Tactic Notation "xframe" constr(H) :=
  eapply (@xframe_lemma H); [ xsimpl | | ].

Tactic Notation "xframe_out" constr(H) :=
  eapply (@xframe_lemma _ H); [ xsimpl | | ].

(** Let's illustrate the use of [xframe] on an example. *)

예를 들어 [xframe]을 사용해 보자.

Module ProofsWithStructuralXtactics.
Import ExamplePrograms.
Open Scope wpgen_scope.

Lemma triple_incr_frame : forall (p q:loc) (n m:int),
  triple (trm_app incr p)
    (p ~~> n \* q ~~> m)
    (fun _ => (p ~~> (n+1)) \* (q ~~> m)).
Proof using.
  xwp.
(** Instead of calling [xapp], we put aside [q ~~> m] and focus on [p ~~> n]. *)

[xapp]를 호출하는 대신 [q ~~> m]을 따로 떼어 두고 [p ~~> n]에 집중한다.
  xframe (p ~~> n). (* equivalent to [xframe_out (q ~~> m)].

[xframe_out (q ~~> m)]과 같다.

    Then we can work in a smaller state that mentions only [p ~~> n]. *)

그러면 [p ~~> n]만 들어 있는 더 작은 상태에서 추론할 수 있다.
  xapp. xapp. xapp.
(** Finally we check the check that the current state augmented with the framed
    predicate [q ~~> m] matches with the claimed postcondition. *)

마지막으로 현재 상태에 따로 떼어 둔 술어 [q ~~> m]을 다시 더했을 때 목표로 삼은 사후조건과
일치하는지 확인한다.
  xsimpl.
Qed.

End ProofsWithStructuralXtactics.

(* ================================================================= *)
(** ** Evaluation of [wpgen] Recursively inside Local Functions *)

** 지역 함수 내부에서 [wpgen] 재귀 평가하기

Module WPgenRec.
Implicit Types vx vf : val.

(* ----------------------------------------------------------------- *)
(** *** 1. Motivation for [wpgen] to Recurse in Local Functions *)

*** 1. [wpgen]이 지역 함수 안으로 재귀하는 이유

(** So far in the chapter, in the definition of [wpgen], we have treated the
    constructions [trm_fun] and [trm_fix] as terms directly constructing a
    value, following the same pattern as for the construction [trm_val].

이 장에서는 지금까지 [wpgen]을 정의할 때 [trm_fun]과 [trm_fix]를 [trm_val]과 마찬가지로 값을
직접 생성하는 항으로 다루었다.

    Fixpoint wpgen (t:trm) (Q:val->hprop) : hprop :=
      match t with
      | trm_val v      => Q v
      | trm_fun x t1   => Q (val_fun x t1)
      | trm_fix f x t1 => Q (val_fix f x t1)
      ...
      end.

    This section explains how to extend the definition of [wpgen] to make it
    recurse inside the body of the function definitions. Doing so does not
    increase expressiveness, because the user had the possibility of manually
    requesting the computation of [wpgen] on a function value of the form
    [val_fun] or [val_fix]. However, having [wpgen] automatically recurse into
    function bodies simplifies and improves the efficiency of the implementation
    of the [xfun] tactic.

이번 절에서는 [wpgen]을 확장해 함수 정의의 본문까지 재귀하도록 한다. 사용자는 이미 [val_fun]이나
[val_fix] 형태의 함수 값에 대해 [wpgen] 계산을 직접 요청할 수 있었으므로 표현력 자체가
늘어나지는 않는다. 하지만 [wpgen]이 자동으로 함수 본문에 재귀하면 [xfun] 전술을 더 간단하고
효율적으로 구현할 수 있다.

    The new definition of [wpgen] takes the shape shown below, for well-suited
    definitions of [wpgen_fun] and [wpgen_fix] yet to be introduced. In the code
    snippet below, [vx] denotes a value to which the function may be applied,
    and [vf] denotes the value associated with the function itself. This value
    is involved where the function defined by [trm_fix f x t1] invokes itself
    recursively inside its body [t1].

곧 소개할 [wpgen_fun]과 [wpgen_fix]를 적절히 정의하면 새로운 [wpgen]의 정의는 아래와 같은 꼴이
된다. 아래 코드에서 [vx]는 함수에 전달할 수 있는 인숫값이고 [vf]는 함수 자체의 값이다.
[trm_fix f x t1]로 정의한 함수가 본문 [t1] 안에서 자신을 재귀 호출할 때 이 값이 쓰인다.

    Fixpoint wpgen (E:ctx) (t:trm) : formula :=
      mkstruct match t with
      | trm_val v      => wpgen_val v
      | trm_fun x t1   => wpgen_fun (fun vx => wpgen ((x,vx)::E) t1)
      | trm_fix f x t1 => wpgen_fix (fun vf vx => wpgen ((f,vf)::(x,vx)::E) t1)
      ...
      end.
*)

(* ----------------------------------------------------------------- *)
(** *** 2. A New Definition of [wpgen] that Recurses in Local Functions *)

*** 2. 지역 함수 안으로 재귀하는 [wpgen]의 새 정의

(** For simplicity, let us assume for now the substitution context [E] to be
    empty and ignore the presence of the predicate [mkstruct]. Our first task is
    to provide a definition for [wpgen (trm_fun x t1) Q], expressed in terms of
    [wpgen t1].

우선 설명을 간단히 하기 위해 치환 문맥 [E]가 비어 있다고 가정하고 술어 [mkstruct]는 잠시
무시하자. 먼저 [wpgen (trm_fun x t1) Q]를 [wpgen t1]으로 정의해야 한다.

    Let [vf] denote the function [val_fun x t1], which the term [trm_fun x t1]
    evaluates to. The heap predicate [wpgen (trm_fun x t1) Q] should assert that
    that the postcondition [Q] holds of the result value [vf], i.e., that [Q vf]
    should hold.

항 [trm_fun x t1]의 평가 결과인 함수 [val_fun x t1]을 [vf]라 하자. 힙 술어
[wpgen (trm_fun x t1) Q]는 결과값 [vf]에 대해 사후조건 [Q]가 성립한다고 단언해야 한다. 즉,
[Q vf]가 성립해야 한다.

    Rather than specifying that [vf] is equal to [val_fun x t1] as we were doing
    previously, we would like to specify that [vf] denotes a function whose body
    admits [wpgen t1] as weakest precondition. To that end, we define the heap
    predicate [wpgen (trm_fun x t1) Q] to be of the form
    [\forall vf, \[P vf] \-* Q vf] for a carefully crafted predicate [P] that
    describes the behavior of the function by means of its weakest precondition.
    This predicate [P] is defined further on.

앞서처럼 [vf]가 [val_fun x t1]과 같다고 명시하는 대신, [vf]가 가리키는 함수 본문의 최약
사전조건이 [wpgen t1]이라고 명시하고 싶다. 이를 위해 힙 술어 [wpgen (trm_fun x t1) Q]를
[\forall vf, \[P vf] \-* Q vf] 꼴로 정의한다. 여기서 술어 [P]는 함수의 동작을 그 최약
사전조건으로 기술하도록 정한다. [P]의 정의는 잠시 뒤에 살펴본다.

    The universal quantification on [vf] is intended to hide away from the user
    the fact that [vf] actually denotes [val_fun x t1]. It would be correct to
    replace [\forall vf, ...] with [let vf := val_fun x t1 in ...], yet we are
    purposely trying to abstract away from the syntax of [t1], hence the
    universal quantification of [vf].

[vf]를 전칭 한정하는 이유는 [vf]가 실제로 [val_fun x t1]을 가리킨다는 사실을 사용자에게 숨기기
위해서다. [\forall vf, ...]를 [let vf := val_fun x t1 in ...]로 바꾸어도 옳지만, 여기서는
의도적으로 [t1]의 구문을 추상화하려고 [vf]를 전칭 한정한다.

    In the heap predicate [\forall vf, \[P vf] \-* Q vf], the magic wand
    features a left-hand side of the form [\[P vf]] intended to provide to the
    user the knowledge of the weakest precondition of the body [t1] of the
    function, in such a way that the user is able to derive the specification
    aimed for the local function [vf].

힙 술어 [\forall vf, \[P vf] \-* Q vf]에서 매직 완드의 왼쪽 항 [\[P vf]]는 함수 본문 [t1]의 최약
사전조건에 관한 정보를 제공한다. 사용자는 이를 바탕으로 지역 함수 [vf]에 원하는 명세를 도출할 수
있다.

    Concretely, the proposition [P vf] should enable the user establishing
    properties of applications of the form [trm_app vf vx], where [vf] denotes
    the function and [vx] denotes an argument to which the function is applied.

구체적으로 명제 [P vf]를 이용하면 [trm_app vf vx] 꼴의 함수 적용이 갖는 성질을 증명할 수 있어야
한다. 여기서 [vf]는 함수이고 [vx]는 이 함수에 전달하는 인수다.

    To figure out the details of the statement of [P], it is useful to recall
    from chapter [WPgen] the statement of the lemma
    [triple_app_fun_from_wpgen], which we used for reasoning about top-level
    functions. *)

[P]의 명제를 구체적으로 작성하려면 [WPgen] 장에서 최상위 함수를 추론할 때 사용한 보조정리
[triple_app_fun_from_wpgen]을 떠올려 보자.

Parameter triple_app_fun_from_wpgen : forall vf vx x t1 H' Q',
  vf = val_fun x t1 ->
  H' ==> wpgen ((x,vx)::nil) t1 Q' ->
  triple (trm_app vf vx) H' Q'.

(** The lemma above enables establishing a triple for an application
    [trm_app vf vx] with precondition [H'] and postcondition [Q'], from the
    premise [H' ==> wgen ((x,vx)::nil) t1 Q'].

위 보조정리는 전제 [H' ==> wgen ((x,vx)::nil) t1 Q']로부터 함수 적용 [trm_app vf vx]의
사전조건이 [H']이고 사후조건이 [Q']인 트리플을 도출한다.

    It therefore makes sense, in our definition of the predicate
    [wpgen (trm_fun x t1) Q], which we said would take the form
    [\forall vf, \[P vf] \-* Q vf], to define [P vf] as:

따라서 술어 [wpgen (trm_fun x t1) Q]를 앞서 말한 [\forall vf, \[P vf] \-* Q vf] 꼴로 정의할 때
[P vf]는 다음과 같이 정하는 것이 자연스럽다.

    forall vx H' Q', (H' ==> wpgen ((x,vx)::nil) t1 Q') ->
                     triple (trm_app vf vx) H' Q'

    Overall, the definition of [wpgen E t] is as follows. Note that the
    occurence of [nil] is replaced with [E] to account for the case of a
    nonempty context.

이 내용을 종합하면 [wpgen E t]의 정의는 다음과 같다. 비어 있지 않은 문맥도 다루도록 [nil]이 있던
자리에 [E]를 썼다.

  Fixpoint wpgen (E:ctx) (t:trm) : formula :=
    mkstruct match t with
    ...
    | trm_fun x t1 => fun Q =>
       let P vf :=
         (forall vx H' Q',
            H' ==> wpgen ((x,vx)::E) t1 Q' ->
            triple (trm_app vf vx) H' Q') in
       \forall vf, \[P vf] \-* Q vf
   ...
   end.
*)

(** The actual definition of [wpgen] exploits an intermediate definition called
    [wpgen_fun], as shown below:

실제 [wpgen]의 정의에서는 다음과 같이 [wpgen_fun]이라는 중간 정의를 사용한다.

    Fixpoint wpgen (E:ctx) (t:trm) : formula :=
      mkstruct match t with
      ...
      | trm_fun x t1 => wpgen_fun (fun vx => wpgen ((x,vx)::E) t1)
      ...
      end.

    where [wpgen_fun] could be defined as follows: *)

여기서 [wpgen_fun]은 다음과 같이 정의할 수 있다.


-/

def wpgenFun (F : Val → Formula) : Formula := fun Q =>
  hforall fun f => hwand (hpure (∀ v R, himpl (F v R) (wp (.app (.val f) (.val v)) R))) (Q f)

def wpgenFix (F : Val → Val → Formula) : Formula := fun Q =>
  hforall fun f => hwand (hpure (∀ v R, himpl (F f v R) (wp (.app (.val f) (.val v)) R))) (Q f)

/-
Definition wpgen_fun' (Fof:val->formula) : formula := fun Q =>
  \forall vf, \[forall vx H' Q',
                  H' ==> Fof vx Q' ->
                  triple (trm_app vf vx) H' Q']
              \-* Q vf.

(** In the definition above, the assumption about [vf], enclosed above in
    brackets, can be slightly simplfied, by using [wp] instead of [triple],
    allowing to eliminate [H']. This observation leads to a more concise
    definition of [wpgen_fun]. *)

위 정의에서 대괄호로 묶은 [vf]에 관한 가정은 [triple] 대신 [wp]를 써서 [H']를 없애면 조금 더
간단해진다. 그 결과 [wpgen_fun]을 더 간결하게 정의할 수 있다.

Definition wpgen_fun (Fof:val->formula) : formula := fun Q =>
  \forall vf, \[forall vx Q', Fof vx Q' ==> wp (trm_app vf vx) Q'] \-* Q vf.

(** **** Exercise: 2 stars, standard, optional (wpgen_fun_eq)

**** 연습문제: 별 2개, 표준, 선택 (wpgen_fun_eq)

    Prove that [wpgen_fun'] is equivalent to [wpgen_fun]. *)

[wpgen_fun']과 [wpgen_fun]이 동치임을 증명하라.

Lemma wpgen_fun_eq :
  wpgen_fun = wpgen_fun'.
Proof using.
  unfold wpgen_fun, wpgen_fun'. applys fun_ext_2.
  intros Fof Q. applys himpl_antisym.
 { applys himpl_hforall_r. intros vf. xchange (hforall_specialize vf).
   xsimpl. intros M. rewrite hwand_hpure_l. xsimpl.
   introv. rewrite wp_equiv. applys M. xsimpl. }
 (* FILL IN HERE *) Admitted.

(** [] *)

(** Like for other auxiliary functions associated with [wpgen], we introduce a
    custom notation for [wpgen_fun]. Here, we let [Fun x := F] stand for
    [wpgen_fun (fun x => F)]. *)

[wpgen]의 다른 보조 함수처럼 [wpgen_fun]에도 전용 표기법을 도입한다. 여기서는 [Fun x := F]로
[wpgen_fun (fun x => F)]를 나타낸다.

Notation "'Fun' x ':=' F1" :=
  ((wpgen_fun (fun x => F1)))
  (at level 69, x name, right associativity,
  format "'[v' '[' 'Fun'  x  ':='  F1  ']' ']'").

(* ----------------------------------------------------------------- *)
(** *** 3. Treatment of Recursive Functions *)

*** 3. 재귀 함수 다루기

(** The formula produced by [wpgen] for a recursive function [trm_fix f x t1] is
    almost the same as for a non-recursive function. The main difference is that
    we need to add a binding in the context from the name [f] to the value [vf].
    Like for [trm_fun], the heap predicate [wpgen (trm_fix f x t1) Q] is of the
    form [\forall vf, \[P vf] \-* Q vf]. The predicate [P] is similar to that
    for [trm_fun], the only difference is that the context [E] needs to be
    extended not with one but with two bindings: one for the argument, and one
    for the function. Concretely, [P] is defined as:

재귀 함수 [trm_fix f x t1]에 대해 [wpgen]이 생성하는 논리식은 비재귀 함수의 경우와 거의 같다.
주된 차이는 이름 [f]를 값 [vf]에 대응시키는 바인딩을 문맥에 추가해야 한다는 점이다. [trm_fun]과
마찬가지로 힙 술어 [wpgen (trm_fix f x t1) Q]는 [\forall vf, \[P vf] \-* Q vf] 꼴이다. 술어 [P]도
[trm_fun]의 경우와 비슷하다. 다만 문맥 [E]에 인수의 바인딩과 함수의 바인딩을 하나씩, 총 두 개
추가한다. 구체적으로 [P]를 다음과 같이 정의한다.

    forall vx H' Q',
      H' ==> wpgen ((f,vf)::(x,vx)::E) t1 Q' ->
      triple (trm_app vf vx) H' Q'

    Like for [wpgen_fun], we can make the definition more concise by eliminating
    [H']. Concretely, we define: *)

[wpgen_fun]에서처럼 [H']를 없애면 정의를 더 간결하게 쓸 수 있다. 구체적인 정의는 다음과 같다.

Definition wpgen_fix (Fof:val->val->formula) : formula := fun Q =>
  \forall vf, \[forall vx Q', Fof vf vx Q' ==> wp (trm_app vf vx) Q'] \-* Q vf.

(** Then we integrate this definition is [wpgen] as shown below.

이 정의를 아래와 같이 [wpgen]에 반영한다.

    Fixpoint wpgen (E:ctx) (t:trm) : formula :=
      mkstruct match t with
      | ..
      | trm_fix f x t1 => wpgen_fix (fun vf v => wpgen ((f,vf)::(x,v)::E) t1)
      | ..
      end
*)

(** Here again, we introduce a piece of notation for [wpgen_fix]. We let
    [Fix f x := F] stand for [wpgen_fix (fun f x => F)]. *)

여기서도 [wpgen_fix]를 위한 표기법을 도입한다. [Fix f x := F]는 [wpgen_fix (fun f x => F)]를
뜻한다.

Notation "'Fix' f x ':=' F1" :=
  ((wpgen_fix (fun f x => F1)))
  (at level 69, f name, x name, right associativity,
  format "'[v' '[' 'Fix'  f  x  ':='  F1  ']' ']'").

(* ----------------------------------------------------------------- *)
(** *** 4. Final Definition of [wpgen], with Processing a Local Functions *)

*** 4. 지역 함수까지 처리하는 [wpgen]의 최종 정의

(** The final definition of [wpgen], including the recursive processing of local
    function definitions, appears below. Note that we here aim at supporting
    only local functions with one argument. The proper treatment of n-ary local
    functions would require a nested recursive function for accumulating the
    list of arguments involved in each local function. It is beyond the scope of
    this course. *)

지역 함수 정의를 재귀적으로 처리하는 [wpgen]의 최종 정의는 아래와 같다. 여기서는 인수가 하나인
지역 함수만 다룬다. 인수가 n개인 지역 함수를 제대로 처리하려면 각 지역 함수의 인수 목록을 모으는
중첩 재귀 함수가 필요하다. 이 주제는 이 강의의 범위를 벗어난다.

Fixpoint wpgen (E:ctx) (t:trm) : formula :=
  mkstruct match t with
  | trm_val v => wpgen_val v
  | trm_var x => wpgen_var E x
  | trm_fun x t1 => wpgen_fun (fun v => wpgen ((x,v)::E) t1)
  | trm_fix f x t1 => wpgen_fix (fun vf v => wpgen ((f,vf)::(x,v)::E) t1)
  | trm_app t1 t2 => wpgen_app (isubst E t)
  | trm_seq t1 t2 => wpgen_seq (wpgen E t1) (wpgen E t2)
  | trm_let x t1 t2 => wpgen_let (wpgen E t1) (fun v => wpgen ((x,v)::E) t2)
  | trm_if t0 t1 t2 => wpgen_if (isubst E t0) (wpgen E t1) (wpgen E t2)
  end.

(* ----------------------------------------------------------------- *)
(** *** 5. Tactic for Reasoning About Functions *)

*** 5. 함수에 대해 추론하는 전술

(** This section refines the tactic [fun], to reflect on the fact that the new
    definition of [wpgen] removes the need for the user to invoke [xwp] by hand
    for reasoning about the body of local functions. The tactic [xfun] presented
    here may be invoked either with or without providing a specification for the
    local function. If no specification is provided, the formula associated with
    the local function is taken as specification. This formula corresponds to
    the "most general specification" of the function. Exploiting this formula
    has a similar effect as inlining the code of the local function.

새 [wpgen] 정의 덕분에 지역 함수 본문에 대해 추론할 때 사용자가 직접 [xwp]를 호출할 필요가
없어졌다. 이번 절에서는 이에 맞추어 [fun] 전술을 다듬는다. 여기서 소개하는 [xfun]은 지역 함수의
명세를 인수로 전달해도 되고 생략해도 된다. 생략하면 지역 함수에 대응하는 논리식이 명세가 된다.
이 논리식은 함수의 “가장 일반적인 명세”에 해당한다. 이를 이용하면 지역 함수의 코드를 호출 위치에
인라인한 것과 비슷한 효과를 얻는다.

    First, we describe the tactic [xfun S], where [S] describes the
    specification of the local function. A typical call is of the form
    [xfun (fun (f:val) => forall ..., triple (f ..) .. ..)]. The tactic [xfun S]
    generates two subgoals. The first one requires the user to establish the
    specification [S] for the function. The second one requires the user to
    prove that the rest of the program is correct, in a context where the local
    function can be assumed to satisfy the specification [S]. The definition of
    [xfun S] appears next. It is not required to understand the details. An

먼저 지역 함수의 명세 [S]를 전달하는 전술 [xfun S]를 살펴보자. 보통
[xfun (fun (f:val) => forall ..., triple (f ..) .. ..)] 꼴로 호출한다. [xfun S]는 두 개의 하위
목표를 생성한다. 첫째 목표에서는 함수가 명세 [S]를 만족함을 증명한다. 둘째 목표에서는 지역
함수가 [S]를 만족한다고 가정할 수 있는 문맥에서 나머지 프로그램이 올바름을 증명한다. [xfun S]의
정의는 아래와 같다. 세부 사항을 모두 이해할 필요는 없다. 사용 예는 뒤에서 살펴본다.
    example use case appears further on. *)

Lemma xfun_spec_lemma : forall (S:val->Prop) H Q Fof,
  (forall vf,
    (forall vx H' Q', (H' ==> Fof vx Q') -> triple (trm_app vf vx) H' Q') ->
    S vf) ->
  (forall vf, S vf -> (H ==> Q vf)) ->
  H ==> wpgen_fun Fof Q.
Proof using.
  introv M1 M2. unfold wpgen_fun. xsimpl. intros vf N.
  applys M2. applys M1. introv K. rewrite <- wp_equiv.
  applys himpl_trans_r K. applys N.
Qed.

Tactic Notation "xfun" constr(S) :=
  xseq_xlet_if_needed; xstruct_if_needed; applys xfun_spec_lemma S.

(** Second, we describe the tactic [xfun] with no argument. It applies to a goal
    of the form [H ==> wpgen_fun Fof Q]. The tactic [xfun] simply provides an
    hypothesis about the local function. The user may subsequently exploit this
    hypothesis for reasoning about a call to that function, just like if the
    code of the function was inlined at its call site. In practice, the use of
    [xfun] without argument is most relevant for local functions that are
    invoked exactly once. For example, higher-order iterators such as
    [List.iter] or [List.map] are typically invoked with an ad-hoc functions
    that appears exactly once. *)

다음은 인수 없이 호출하는 [xfun]이다. 이 전술은 [H ==> wpgen_fun Fof Q] 꼴의 목표에 적용하며
지역 함수에 관한 가정 하나를 제공한다. 이후 이 함수의 호출에 대해 추론할 때는 함수 코드를 호출
위치에 인라인한 것처럼 그 가정을 활용할 수 있다. 실제로 인수 없는 [xfun]은 정확히 한 번 호출하는
지역 함수에 특히 잘 맞는다. 예를 들어 [List.iter]나 [List.map] 같은 고차 반복자를 호출할 때는
대개 그곳에만 한 번 등장하는 함수를 만들어 인수로 넘긴다.

Lemma xfun_nospec_lemma : forall H Q Fof,
  (forall vf,
     (forall vx H' Q', (H' ==> Fof vx Q') -> triple (trm_app vf vx) H' Q') ->
     (H ==> Q vf)) ->
  H ==> wpgen_fun Fof Q.
Proof using.
  introv M. unfold wpgen_fun. xsimpl. intros vf N. applys M.
  introv K. rewrite <- wp_equiv. applys himpl_trans_r K. applys N.
Qed.

Tactic Notation "xfun" :=
  xseq_xlet_if_needed; xstruct_if_needed; applys xfun_nospec_lemma.

(** A generalization of [xfun] that handles recursive functions may be defined
    following exactly the same pattern. Details may be found in the file
    [LibSepReference.v] *)

정확히 같은 방식으로 [xfun]을 일반화해 재귀 함수도 처리할 수 있다. 자세한 내용은
[LibSepReference.v] 파일에서 확인할 수 있다.

(** This completes our presentation of a version of [wpgen] that recursively
    processes the local definition of non-recursive functions. A practical

비재귀 지역 함수의 정의를 재귀적으로 처리하는 [wpgen]의 설명은 여기까지다. 다음으로 실제 예를
살펴본다.
    example is presented next. *)

(* ----------------------------------------------------------------- *)
(** *** 6. Example Revisited with the New [wpgen] *)

*** 6. 새 [wpgen]으로 예제 다시 살펴보기

Module ExampleLocalFunWpgenRec.
Import DemoPrograms ExampleLocalFunWpgen.

(** We import here the definitions from [LibSepReference], which provides the a
    definition of [wpgen] that recurse in function bodies exactly as defined in
    subsection #4 above, and which defines all the other x-tactics as previously
    but for this recursive version of [wpgen]. *)

여기서는 [LibSepReference]의 정의들을 불러온다. 이 모듈의 [wpgen]은 위의 4절에서 정의한 그대로
함수 본문에 재귀한다. 다른 x-전술 역시 이 재귀 버전의 [wpgen]에 맞추어 앞서와 같은 방식으로
정의되어 있다.

Import LibSepReference.
Open Scope wp_scope.

(** Consider again the example program [myincr], whose code is:

예제 프로그램 [myincr]를 다시 살펴보자. 코드는 다음과 같다.

OCaml:

  fun p ->
    let f = (fun () -> incr p) in
    f();
    f()
*)

(** We first illustrate a call to [xfun] with an explicit specification. Here,
    the function [f] is specified as incrementing the reference [p]. Observe
    that the body function of the function [f] is verified only once. The
    reasoning about the two calls to the function [f] that appears in the code
    are done with respect to the specification that we provide as argument to
    [xfun] in the proof script. *)

먼저 명세를 명시해 [xfun]을 호출하는 예를 보자. 여기서는 함수 [f]가 참조 [p]의 값을 1
증가시킨다고 명세한다. [f]의 본문은 한 번만 검증한다. 코드에 등장하는 [f]의 두 호출은 증명
스크립트에서 [xfun]에 인수로 넘긴 명세를 이용해 추론한다.

Lemma triple_incrtwice : forall (p:loc) (n:int),
  triple (trm_app incrtwice p)
    (p ~~> n)
    (fun _ => p ~~> (n+2)).
Proof using.
  xwp.
  xfun (fun (f:val) => forall (m:int),
    triple (f())
      (p ~~> m)
      (fun _ => p ~~> (m+1))); intros f Hf.
  { intros.
    applys Hf. (* [Hf] is the name of the hypothesis on the body of [f] *)

[Hf]는 [f]의 본문에 관한 가정의 이름이다.
    clear Hf.
    xapp. (* exploits [triple_incr] *) xsimpl. }

[triple_incr]를 이용한다.
  xapp. (* exploits [Hf]. *)

[Hf]를 이용한다.
  xapp. (* exploits [Hf]. *)

[Hf]를 이용한다.
  xsimpl. math.
Qed.

(** We next illustrate a call to [xfun] without argument. The "generic
    specification" that comes as hypothesis about the local function is a
    proposition that describes the behavior of the function in terms of the
    weakest-precondition of its body. When reasoning about a call to the
    function, one can invoke this generic specification. The effect is
    equivalent to that of inlining the code of the function at its call site.
    The example shown below contains two calls to the function [f]. The script
    invokes [xfun] without argument. Then, each of the two calls to [f] executes
    a call to [incr]. Thus the proof script involves two calls to [xapp] that
    each exploit the specification [triple_incr]. *)

이번에는 인수 없이 [xfun]을 호출하는 예를 보자. 지역 함수에 관한 가정으로 주어지는 “일반 명세”는
함수 본문의 최약 사전조건으로 함수의 동작을 기술하는 명제다. 함수 호출에 대해 추론할 때 이 일반
명세를 적용하면 함수 코드를 호출 위치에 인라인한 것과 같은 효과를 얻는다. 아래 예에서는 함수 [f]를
두 번 호출한다. 스크립트는 인수 없이 [xfun]을 호출한다. [f]가 호출될 때마다 [incr]가 한 번씩
실행되므로 증명 스크립트는 [xapp]를 두 번 호출하며 각각의 호출에서 명세 [triple_incr]를
이용한다.

Lemma triple_incrtwice' : forall (p:loc) (n:int),
  triple (trm_app incrtwice p)
    (p ~~> n)
    (fun _ => p ~~> (n+2)).
Proof using.
  xwp.
  xfun; intros f Hf.
  xapp. (* exploits [Hf] *)

[Hf]를 이용한다.
  xapp. (* exploits [triple_incr] *)

[triple_incr]를 이용한다.
  xapp. (* exploits [Hf] *)

[Hf]를 이용한다.
  xapp. (* exploits [triple_incr] *)

[triple_incr]를 이용한다.
  xsimpl. math.
Qed.

(* ----------------------------------------------------------------- *)
(** *** 7. Exercise on a Local Recursive Function *)

*** 7. 지역 재귀 함수 연습문제

(** Consider a program that uses a local function to encode a for-loop. This
    program generalizes the [repeat] program presented in the chapter
    [Repr]. The loop function takes as argument the loop bounds [a] and
    [b], as well a function [f] describing the body of the loop. A locally
    defined, recursive function named [g] is used to execute [f i] for every
    integer value of [i] in the range from [a] inclusive to [b] exclusive.

지역 함수로 for 반복문을 구현하는 프로그램을 살펴보자. 이 프로그램은 [Repr] 장에서 소개한
[repeat] 프로그램을 일반화한다. 반복 함수는 반복 범위의 양 끝 [a]와 [b], 그리고 반복문 본문을
나타내는 함수 [f]를 인수로 받는다. 지역 재귀 함수 [g]가 [a] 이상 [b] 미만인 모든 정수 [i]에 대해
[f i]를 실행한다.

OCaml:

  fun a b f ->
    let g = (fix g i -> if i < b then (f i; g (i+1)) end) in
    g a
*)

Definition forloop : val :=
  <{ fun 'a 'b 'f =>
       let 'g = (fix_ 'g 'i =>
          let 'c = 'i < 'b in
          if 'c then
            'f 'i ;
            let 'j = 'i + 1 in
            'g 'j
          end) in
       'g 'a }>.

(** Like for the function [repeat], the specification of [forloop] is expressed
    using an invariant, named [I], of type [int->hprop]. The hypothesis on [f]
    asserts that a call to [f i] takes a state satisfying [I i] to a state
    satisfying [I (i+1)]. For simplicity, we specify the function only in the
    case where [a <= b]. *)

[repeat]에서와 마찬가지로 [forloop]의 명세는 [int->hprop] 타입의 불변식 [I]로 표현한다. [f]에
관한 가정은 [I i]를 만족하는 상태에서 [f i]를 호출하면 [I (i+1)]을 만족하는 상태에 도달한다고
말한다. 간단히 하기 위해 [a <= b]인 경우에만 함수의 명세를 제시한다.

(** **** Exercise: 4 stars, standard, especially useful (triple_forloop)

**** 연습문제: 별 4개, 표준, 특히 유용 (triple_forloop)

    Verify the function [forloop]. Hint: provide the specification of [g] to
    [xfun]. To set up the induction, use the sequence:
    [intros i. induction_wf IH: (upto b) i. intros Hi.]. Besides, the tactics
    [math_rewrite] is helpful at one point in the proof. *)

함수 [forloop]를 검증하라. 힌트: [g]의 명세를 [xfun]에 전달하라. 귀납법을 시작하려면
[intros i. induction_wf IH: (upto b) i. intros Hi.]를 차례로 실행하라. 증명 도중 한 곳에서는
[math_rewrite] 전술이 도움이 된다.

Lemma triple_forloop : forall (I:int->hprop) (a b:int) (f:val),
  a <= b ->
  (forall i, a <= i <= b ->
    triple (f i)
      (I i)
      (fun u => I (i+1))) ->
  triple (forloop a b f)
    (I a)
    (fun r => I b).
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

End ExampleLocalFunWpgenRec.
End WPgenRec.

(* ================================================================= *)
(** ** Historical Notes *)

** 역사적 배경

(** Many verification tools for Hoare Logic are based on weakest-precondition
    generators. Typically, a tool takes as input source code annotated with
    specifications and invariants and produces a logical formula that entails
    the correctness of the program. This logical formula is typically expressed
    in first-order logic and is discharged using automated tools such as SMT
    solvers.

호어 논리의 검증 도구 중에는 최약 사전조건 생성기를 기반으로 한 것이 많다. 대개 이런 도구는
명세와 불변식을 주석으로 단 소스 코드를 입력받고, 성립하면 프로그램의 올바름을 보장하는 논리식을
출력한다. 이 논리식은 보통 일차 논리로 표현하며 SMT 해결기 같은 자동화 도구로 증명한다.

    In contrast, the weakest-precondition generator presented in this chapter
    applies to un-annotated code. It thus produces a logical formula that does
    not depend at all on the specifications and invariants. Such formula, which
    can be constructed in a systematic manner, is called a "characteristic
    formula" in the literature. The notion of characteristic formulae was
    introduced in work by [Hennessy and Milner 1985] (in Bib.v) on process calculi. It
    was first applied to program logics by
    [Honda, Berger, and Yoshida 2006] (in Bib.v) and to Separation Logic in the PhD
    work of [Charguéraud 2010] (in Bib.v), which led to CFML.

이와 달리 이 장에서 소개한 최약 사전조건 생성기는 주석 없는 코드에 적용한다. 따라서 생성되는
논리식은 명세나 불변식에 전혀 의존하지 않는다. 이처럼 체계적으로 구성할 수 있는 식을 문헌에서는
“특성 논리식”이라고 부른다. 이 개념은 [Hennessy and Milner 1985](Bib.v 참조)의 프로세스 계산
연구에서 처음 등장했다. 이를 프로그램 논리에 처음 적용한 것은 [Honda, Berger, and Yoshida 2006](Bib.v
참조)이며, 분리 논리에는 [Charguéraud 2010](Bib.v 참조)의 박사학위 연구에서 처음 적용해 CFML로
이어졌다.

    In general, a characteristic formula provides not just a sound but also a
    complete description of the semantics of a program. In Charguéraud's PhD
    thesis, completeness is established on paper, and a mechanized proof in Rocq
    is provided only for the simple IMP language. Even if a result of the form
    [wp t Q ==> wpgen t Q] were proved in Rocq, such a completeness result would
    be relatively unsatisfying. Indeed, this entailment asserts that if a
    program admits a behavior, then the program logic can be used to establish
    that this program admits that behavior. Yet, this statement does not capture
    the existence of a _pretty_ Separation Logic proof featuring local reasoning
    --that is, allowing for maximal usage of the frame rule. *)

일반적으로 특성 논리식은 프로그램의 의미를 건전하고 완전하게 기술한다. Charguéraud의 박사학위
논문에서는 완전성을 지면에서 증명했고, 간단한 IMP 언어에 한해서만 Rocq로 기계화한 증명을
제시했다. [wp t Q ==> wpgen t Q] 꼴의 결과를 Rocq로 증명하더라도 이런 완전성만으로는 충분히
만족스럽지 않다. 이 함의는 프로그램이 어떤 동작을 보이면 프로그램 논리로 그 동작을 증명할 수
있다는 뜻이다. 하지만 이 명제는 지역 추론으로 프레임 규칙을 최대한 활용하는 _깔끔한_ 분리 논리
증명이 존재한다는 것까지 표현하지는 않는다.

(* 2026-08-24 10:09 *)

-/

/- 값에 들어 있는 함수 본문은 닫혀 있다. 치환과 생성기의 귀납법은 값에서 멈춘다. -/
@[elab_as_elim] theorem term_induction {P : Trm → Prop}
    (valCase : ∀ v, P (.val v)) (varCase : ∀ x, P (.var x))
    (funCase : ∀ x t, P t → P (.fn x t))
    (fixCase : ∀ f x t, P t → P (.fixpoint f x t))
    (appCase : ∀ t u, P t → P u → P (.app t u))
    (seqCase : ∀ t u, P t → P u → P (.seq t u))
    (letCase : ∀ x t u, P t → P u → P (.letIn x t u))
    (ifCase : ∀ c t u, P c → P t → P u → P (.ite c t u)) (t : Trm) : P t := by
  let rec go (t : Trm) : P t :=
    match t with
    | .val v => valCase v
    | .var x => varCase x
    | .fn x u => funCase x u (go u)
    | .fixpoint f x u => fixCase f x u (go u)
    | .app a b => appCase a b (go a) (go b)
    | .seq a b => seqCase a b (go a) (go b)
    | .letIn x a b => letCase x a b (go a) (go b)
    | .ite c a b => ifCase c a b (go c) (go a) (go b)
  exact go t

theorem isubst_nil (t : Trm) : isubst [] t = t := by
  induction t using term_induction <;> simp [isubst, rem, lookup, *]

theorem lookup_rem (x y : String) (e : Ctx) :
    lookup x (rem y e) = if x = y then none else lookup x e := by
  induction e with
  | nil => simp [lookup, rem]
  | cons binding e ih =>
    obtain ⟨z, v⟩ := binding
    by_cases xy : x = y <;> by_cases yz : y = z <;> by_cases xz : x = z <;>
      simp_all [rem, lookup]

theorem rem_app (x : String) (e f : Ctx) : rem x (e ++ f) = rem x e ++ rem x f := by
  induction e with
  | nil => rfl
  | cons binding e ih =>
    obtain ⟨y, v⟩ := binding
    by_cases eq : x = y
    · subst y; simpa [rem] using ih
    · simp [rem, eq, ih]

def ctxEquiv (e f : Ctx) := ∀ x, lookup x e = lookup x f

theorem ctx_equiv_rem (x : String) {e f : Ctx} (eq : ctxEquiv e f) : ctxEquiv (rem x e) (rem x f) :=
  fun y => by simp only [lookup_rem, eq y]

theorem isubst_ctx_equiv (t : Trm) {e f : Ctx} (eq : ctxEquiv e f) :
    isubst e t = isubst f t := by
  induction t using term_induction generalizing e f with
  | valCase v => rfl
  | varCase x => simp [isubst, eq x]
  | funCase x t ih => simp [isubst, ih (ctx_equiv_rem x eq)]
  | fixCase f' x t ih => simp [isubst, ih (ctx_equiv_rem x (ctx_equiv_rem f' eq))]
  | appCase t u ih jh => simp [isubst, ih eq, jh eq]
  | seqCase t u ih jh => simp [isubst, ih eq, jh eq]
  | letCase x t u ih jh => simp [isubst, ih eq, jh (ctx_equiv_rem x eq)]
  | ifCase c t u ch ih jh => simp [isubst, ch eq, ih eq, jh eq]

theorem lookup_app (x : String) (e f : Ctx) :
    lookup x (e ++ f) = (lookup x e).orElse (fun _ => lookup x f) := by
  induction e with
  | nil => rfl
  | cons binding e ih =>
    obtain ⟨y, v⟩ := binding
    by_cases eq : x = y <;> simp [lookup, eq, ih, Option.orElse]

theorem isubst_app (t : Trm) (e f : Ctx) :
    isubst (e ++ f) t = isubst f (isubst e t) := by
  induction t using term_induction generalizing e f with
  | valCase v => rfl
  | varCase x =>
    cases h : lookup x e <;> simp [isubst, lookup_app, h, Option.orElse]
  | funCase x t ih => simp [isubst, rem_app, ih]
  | fixCase g x t ih => simp [isubst, rem_app, ih]
  | appCase t u ih jh => simp [isubst, ih, jh]
  | seqCase t u ih jh => simp [isubst, ih, jh]
  | letCase x t u ih jh => simp [isubst, rem_app, ih, jh]
  | ifCase c t u ch ih jh => simp [isubst, ch, ih, jh]

theorem subst_eq_isubst_one (x : String) (v : Val) (t : Trm) :
    subst x v t = isubst [(x,v)] t := by
  induction t using term_induction with
  | valCase w => rfl
  | varCase y => by_cases h : y = x <;> simp [subst, isubst, lookup, h]
  | funCase y t ih => by_cases h : y = x <;> simp [subst, isubst, rem, h, ih, isubst_nil]
  | fixCase g y t ih =>
    by_cases hg : g = x <;> by_cases hy : y = x <;>
      simp [subst, isubst, rem, hg, hy, ih, isubst_nil]
  | appCase t u ih jh => simp [subst, isubst, ih, jh]
  | seqCase t u ih jh => simp [subst, isubst, ih, jh]
  | letCase y t u ih jh =>
    by_cases h : y = x <;> simp [subst, isubst, rem, h, ih, jh, isubst_nil]
  | ifCase c t u ch ih jh => simp [subst, isubst, ch, ih, jh]

theorem isubst_rem (x : String) (v : Val) (e : Ctx) (t : Trm) :
    isubst ((x,v) :: e) t = subst x v (isubst (rem x e) t) := by
  rw [subst_eq_isubst_one, ← isubst_app]
  apply isubst_ctx_equiv
  intro y
  by_cases h : y = x <;> cases he : lookup y e <;> simp [lookup, lookup_app, lookup_rem, h, he, Option.orElse]

theorem isubst_rem_2 (f x : String) (vf vx : Val) (e : Ctx) (t : Trm) :
    isubst ((f,vf) :: (x,vx) :: e) t = subst x vx (subst f vf (isubst (rem x (rem f e)) t)) := by
  simp only [subst_eq_isubst_one, ← isubst_app]
  apply isubst_ctx_equiv
  intro y
  by_cases hf : y = f <;> by_cases hx : y = x <;> cases he : lookup y e <;>
    simp [lookup, lookup_app, lookup_rem, hf, hx, he, Option.orElse]

/- 함수 본문도 검사하는 마지막 판본. 앞에서 사용한 값 기반 판본은 wpgenClosedFun에 둔다. -/

def wpgen (e : Ctx) : Trm → Formula
  | .val v => mkstruct (wpgenVal v)
  | .var x => mkstruct (wpgenVar e x)
  | .fn x t => mkstruct (wpgenFun (fun v => wpgen ((x,v) :: e) t))
  | .fixpoint f x t => mkstruct (wpgenFix (fun g v => wpgen ((f,g) :: (x,v) :: e) t))
  | .app t u => mkstruct (wpgenApp (isubst e (.app t u)))
  | .seq t u => mkstruct (wpgenSeq (wpgen e t) (wpgen e u))
  | .letIn x t u => mkstruct (wpgenLet (wpgen e t) (fun v => wpgen ((x,v) :: e) u))
  | .ite c t u => mkstruct (wpgenIf (isubst e c) (wpgen e t) (wpgen e u))

theorem mkstruct_erase (F : Formula) (Q : Post) : himpl (F Q) (mkstruct F Q) := by
  intro s fs
  refine ⟨Q, s, SLF.LibSepFmap.empty, SLF.LibSepFmap.disjoint_empty s, fs, ?_,
    (SLF.LibSepFmap.union_empty_r s).symm⟩
  exact fun v => himpl_hempty_hwand_same (Q v) _ rfl

theorem mkstruct_monotone {F G : Formula} (imp : ∀ R, himpl (F R) (G R)) (Q : Post) :
    himpl (mkstruct F Q) (mkstruct G Q) := by
  rintro s ⟨R, hs⟩
  exact ⟨R, hstar_mono (imp R) (himpl_refl _) s hs⟩

theorem mkstruct_conseq (F : Formula) {Q R : Post} (post : qimpl Q R) :
    himpl (mkstruct F Q) (mkstruct F R) := by
  rintro s ⟨P, hs⟩
  exact ⟨P, hstar_mono (himpl_refl _) (qwand_himpl (fun _ => himpl_refl _) post) s hs⟩

theorem mkstruct_frame (F : Formula) (H : Hprop) (Q : Post) :
    himpl (hstar (mkstruct F Q) H) (mkstruct F (fun v => hstar (Q v) H)) := by
  rintro s ⟨a, b, dab, ⟨R, fa⟩, hb, rfl⟩
  refine ⟨R, ?_⟩
  have tripleStar : hstar (hstar (F R) (qwand R Q)) H (SLF.LibSepFmap.union a b) :=
    ⟨a, b, dab, fa, hb, rfl⟩
  rw [hstar_assoc] at tripleStar
  exact hstar_mono (himpl_refl _) (hstar_qwand R Q H) _ tripleStar

def mkstruct' (F : Formula) : Formula := fun Q =>
  hexists fun R : Post => hexists fun H : Hprop =>
    hstar (F R) (hstar H (hpure (qimpl (fun v => hstar (R v) H) Q)))

theorem wpgen_conseq (t : Trm) (e : Ctx) {Q R : Post} (post : qimpl Q R) :
    himpl (wpgen e t Q) (wpgen e t R) := by
  cases t <;> exact mkstruct_conseq _ post

theorem wpgen_frame (t : Trm) (e : Ctx) (H : Hprop) (Q : Post) :
    himpl (hstar (wpgen e t Q) H) (wpgen e t (fun v => hstar (Q v) H)) := by
  cases t <;> exact mkstruct_frame _ _ _

def wpgenFun' (F : Val → Formula) : Formula := fun Q =>
  hforall fun f => hwand (hpure (∀ v H R, himpl H (F v R) → triple (.app (.val f) (.val v)) H R)) (Q f)

theorem wpgen_fun_eq : wpgenFun = wpgenFun' := by
  funext F Q
  unfold wpgenFun wpgenFun'
  congr 1
  funext f
  have equivSpec :
      (∀ v R, himpl (F v R) (wp (.app (.val f) (.val v)) R)) ↔
      (∀ v H R, himpl H (F v R) → triple (.app (.val f) (.val v)) H R) := by
    constructor
    · intro direct v H R stronger
      exact himpl_trans stronger (direct v R)
    · intro framed v R
      exact framed v _ R (himpl_refl _)
  rw [propext equivSpec]

end SLF.WPgen
