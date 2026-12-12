import SoftwareFoundation.«06_SLF».ch06_Rules

namespace SLF.Basic

-- (** * Basic: Basic Proofs in Separation Logic *)
-- * Basic: 분리 논리의 기본 증명
-- 
-- Set Implicit Arguments.
-- From SLF Require Import LibSepReference.
-- Import ProgramSyntax DemoPrograms.
-- 
-- Implicit Types n m : int.
-- Implicit Types p q : loc.
-- 
-- (* ################################################################# *)
-- (** * A First Taste *)
-- * 첫 예제
-- 
-- (** This chapter gives an overview of the basic features of Separation Logic, by
--     means of examples. Example programs are specified and verified using a
--     Separation Logic framework whose construction is explained throughout the
--     course. *)
-- 이 장에서는 예제를 통해 분리 논리의 기본 기능을 살펴본다. 예제 프로그램의 명세를 작성하고
-- 검증하는 데 사용할 분리 논리 프레임워크는 이 책을 따라가면서 직접 구성한다.
-- 
-- (* ================================================================= *)
-- (** ** Parsing of Programs *)
-- ** 프로그램 파싱
-- 
-- (** The programs we consider are written within Rocq, using a "custom grammar"
--     that allows writing code that reads almost like OCaml code. For example,
--     consider the function [incr], which increments the contents of a mutable
--     cell that stores an integer. In OCaml syntax, this function could be defined
--     as:
-- 이 책에서는 Rocq 안에서 사용자 정의 문법으로 프로그램을 작성한다. 이 문법을 쓰면 코드가 OCaml과
-- 거의 똑같이 읽힌다. 예를 들어 정수가 들어 있는 가변 셀의 값을 1 늘리는 함수 [incr]를 OCaml로
-- 정의하면 다음과 같다.
-- 
-- OCaml:
-- 
--   let incr =
--     fun p ->
--       let n = !p in
--       let m = n + 1 in
--       p := m
-- *)
-- 
-- (** In Rocq, the corresponding program is described as shown below. The function
--     defined, named [incr], admits the type [val]. This type is defined by the
--     framework. Observe that all variable names are prefixed with a quote symbol.
--     This presentation avoids conflict between program variables and Rocq
--     constants. *)
-- 같은 프로그램을 Rocq로 표현하면 아래와 같다. 여기서 정의한 함수 [incr]의 타입은 프레임워크에서
-- 정의한 [val]이다. 모든 변수 이름 앞에는 작은따옴표가 붙어 있다. 이렇게 하면 프로그램 변수가
-- Rocq의 상수와 충돌하지 않는다.
-- 
-- Definition incr : val :=
--   <{ fun 'p =>
--        let 'n = !'p in
--        let 'm = 'n + 1 in
--        'p := 'm }>.

open SLF.Triples SLF.Hprop SLF.Rules

/-- 함수 호출의 본문으로 들어가거나 재귀 호출을 한 번 펼친다. -/
scoped macro "xwp" : tactic => `(tactic| first | apply Eval.appFn | apply Eval.appFix)

/-- 값으로 계산이 끝나면 반환값과 힙이 사후조건을 만족하는지 증명한다. -/
scoped macro "xval" : tactic => `(tactic| apply Eval.val)

/-- 호출의 명세를 선택해 현재 평가 목표에 적용한다. -/
scoped macro "xapp " rule:term : tactic => `(tactic| apply $rule)

/-- 불리언 조건의 값을 기준으로 두 분기를 나눈다. -/
scoped macro "xif " cond:term : tactic =>
  `(tactic| (apply Eval.ite; by_cases h : $cond = true <;> simp [h]))

/-- 프레임을 붙인 원래 명세를 재사용할 때 쓰는 [xapp]에 대응한다. -/
example (p : Nat) (v : Val) (F : HProp Val) :
    triple (unary .get (.val (.loc p))) (hstar (hsingle p v) F)
      (fun r => hstar (fun h => r = v ∧ hsingle p v h) F) := by
  xapp (triple_frame F (triple_get p v))

private abbrev variableTerm := Term.var
private def num (n : Int) := Term.val (.int n)
private abbrev bind := Term.letE
private abbrev seq := Term.seq
private def call (f : Val) (x : Term) := Term.app (.val f) x
private def get (p : Term) := unary .get p
private def setCell (p x : Term) := binary .set p x
private def unit := Term.val .unit

def incr : Val := .fn "p" <|
  bind "n" (get (variableTerm "p")) <|
  bind "m" (binary .add (variableTerm "n") (num 1)) <|
  setCell (variableTerm "p") (variableTerm "m")

-- 
-- (** There is no need to learn how to write programs in this custom syntax:
--     source code is provided for all the programs involved in this course. *)
-- 이 사용자 정의 문법으로 프로그램을 직접 작성하는 방법까지 익힐 필요는 없다. 이 책에서 다루는
-- 프로그램은 모두 소스 코드가 제공된다.
-- 
-- (** To simplify the implementation of the framework and the reasoning about
--     programs, we make throughout the course the simplifying assumption that
--     programs are written in "A-normal form": all intermediate expressions must
--     be named using a let-binding. *)
-- 프레임워크를 구현하고 프로그램에 관해 추론하는 일을 단순하게 하기 위해, 이 책에서는 모든
-- 프로그램이 A-정규형(A-normal form)으로 작성되어 있다고 가정한다. 즉, 모든 중간 식에는 let
-- 바인딩으로 이름을 붙인다.
-- 
-- (* ================================================================= *)
-- (** ** Specification of the Increment Function *)
-- ** 증가 함수의 명세
-- 
-- (** The specification of [incr p] is expressed using a "Separation Logic
--     triple", that is, a predicate of the form [triple t H Q]. The term [t] here
--     corresponds to the application of the function [incr] to the argument [p].
--     We could write this application in the form [<{ incr p }>], using the custom
--     syntax for parsing programs.
-- [incr p]의 명세는 [triple t H Q] 형태의 술어인 ‘분리 논리 트리플’로 표현한다. 여기서 항 [t]는
-- 함수 [incr]에 인자 [p]를 적용한 식이다. 프로그램을 파싱하는 사용자 정의 문법으로 이 식을
-- [<{ incr p }>]라고 쓸 수 있다.
-- 
--     The components [H] and [Q] correspond to the precondition and to the
--     postcondition, which are explained next. To improve readability, we follow
--     the convention of writing both the precondition and the postcondition on
--     separate lines. *)
-- [H]와 [Q]는 각각 사전조건과 사후조건을 나타낸다. 두 조건의 의미는 아래에서 설명한다. 명세를 쉽게
-- 읽을 수 있도록 사전조건과 사후조건은 각각 별도의 줄에 쓴다.
-- 
-- Lemma triple_incr : forall (p:loc) (n:int),
--   triple <{ incr p }>
--     (p ~~> n)
--     (fun _ => (p ~~> (n+1))).

theorem triple_incr (p : Nat) (n : Int) : triple (call incr (.val (.loc p)))
    (hsingle p (.int n)) (fun _ => hsingle p (.int (n + 1))) := by
  intro s hs
  change s = Heap.single p (.int n) at hs
  subst s
  apply Eval.appFn
  apply Eval.letE (R := fun v h => v = .int n ∧ h = Heap.single p (.int n))
  · exact Eval.get (by simp [Heap.single, Heap.write]) ⟨rfl, rfl⟩
  · rintro v h ⟨rfl, rfl⟩
    apply Eval.letE (R := fun w k => w = .int (n + 1) ∧ k = Heap.single p (.int n))
    · exact Eval.add ⟨rfl, rfl⟩
    · rintro w k ⟨rfl, rfl⟩
      apply Eval.set (old := .int n)
      · simp [Heap.single, Heap.write]
      · apply Heap.ext_lookup
        intro i
        by_cases e : i = p <;> simp [Heap.single, Heap.write, e]

-- 
-- (** In the specification above, [p] denotes the "location" -- that is, the
--     address in memory of the reference cell provided as argument to the
--     increment function. Locations have type [loc] in the framework.
-- 위 명세에서 [p]는 ‘위치’, 즉 증가 함수에 인자로 넘긴 참조 셀의 메모리 주소를 가리킨다. 이
-- 프레임워크에서 위치의 타입은 [loc]이다.
-- 
--     The precondition is written [p ~~> n]. This Separation Logic predicate
--     describes a memory state in which the contents of the location [p] is the
--     value [n]. In the present example, [n] stands for an integer value.
-- 사전조건은 [p ~~> n]으로 쓴다. 이 분리 논리 술어는 위치 [p]에 값 [n]이 저장된 메모리 상태를
-- 나타낸다. 이 예제에서 [n]은 정수다.
-- 
--     The behavior of the operation [incr p] consists of updating the memory state
--     by incrementing the contents of the cell at location [p], updating its
--     contents to [n+1]. Thus, the memory state posterior to the increment
--     operation is described by the predicate [p ~~> (n+1)].
-- [incr p]를 실행하면 위치 [p]에 있는 셀의 값이 1 늘어나 [n+1]이 된다. 따라서 증가 연산을 마친
-- 뒤의 메모리 상태는 술어 [p ~~> (n+1)]로 표현한다.
-- 
--     The result value returned by [incr p] is the unit value, which does not
--     carry any useful information. In the specification of [incr], the
--     postcondition is of the form [fun _ => ...], indicating that there is no
--     need to bind a name for the unit result value. *)
-- [incr p]가 반환하는 단위값(unit)은 유용한 정보를 담고 있지 않다. 그래서 [incr] 명세의 사후조건은
-- [fun _ => ...] 형태로 쓴다. 반환된 단위값에 이름을 붙일 필요가 없다는 뜻이다.
-- 
-- (** The general pattern of a specification admits the following scheme.
-- 명세는 보통 다음과 같은 순서로 작성한다.
-- 
--     - Quantification of the arguments of the functions---here, the variable
--       [p].
-- - 먼저 함수 인자를 양화한다. 이 예에서는 변수 [p]에 해당한다.
--     - Quantification of the "ghost variables" used to describe the input
--       state---here, the variable [n].
-- - 입력 상태를 기술하는 데 쓰는 ‘유령 변수(ghost variable)’를 양화한다. 여기서는 [n]이다.
--     - The application of the predicate [triple] to the function application
--       [incr p]---here, the term being specified by the triple.
-- - 함수 적용식에 술어 [triple]을 적용한다. 여기서 트리플이 동작을 명세하는 항은 [incr p]이다.
--     - The precondition describing the input state---here, the predicate
--       [p ~~> n].
-- - 사전조건으로 입력 상태를 기술한다. 여기서는 술어 [p ~~> n]이다.
--     - The postcondition describing both the output value and the output state.
--       The general pattern is [fun r => H'], where [r] names the result and
--       [H'] describes the final state. Here, [r] is just an underscore symbol,
--       and the final state is described by [p ~~> (n+1)]. *)
-- - 사후조건으로 반환값과 출력 상태를 함께 기술한다. 일반적인 형태는 [fun r => H']이며, [r]은
-- 반환값의 이름이고 [H']는 최종 상태를 나타낸다. 이 예에서는 [r] 자리에 밑줄을 쓰고 최종 상태를
-- [p ~~> (n+1)]로 표현한다.
-- 
-- (** Note that we have to write [p ~~> (n+1)] using parentheses around [n+1],
--     because otherwise [p ~~> n+1] would get parsed as [(p ~~> n) + 1]. *)
-- [p ~~> (n+1)]에서 [n+1]에 괄호를 씌워야 한다. 괄호 없이 [p ~~> n+1]로 쓰면 [(p ~~> n) + 1]로
-- 해석된다.
-- 
-- (* ================================================================= *)
-- (** ** Verification of the Increment Function *)
-- ** 증가 함수의 검증
-- 
-- (** Our next step is to prove the specification lemma [triple_incr] which
--     specifies the behavior of the function [incr]. We conduct the proof using
--     tactics provided by the frameworks, collectively called "x-tactics" because
--     their names all start with the letter "x". These tactics include [xwp] for
--     starting a proof, [xapp] for reasoning about a function call, and [xsimpl]
--     for proving that a description of a state entails another one. *)
-- 이제 함수 [incr]의 동작을 명세하는 보조정리 [triple_incr]를 증명한다. 증명에는 프레임워크가
-- 제공하는 전술을 사용한다. 이름이 모두 “x”로 시작해서 ‘x-전술’이라고 부른다. 예를 들어 [xwp]로
-- 증명을 시작하고, [xapp]로 함수 호출을 다루며, [xsimpl]로 한 상태 기술이 다른 상태 기술을
-- 함의한다는 것을 증명한다.
-- 
-- Proof.
-- (** [xwp] begins the verification proof. *)
-- [xwp]로 검증 증명을 시작한다.
--   xwp.
-- (** The proof obligation is displayed using a custom notation of the form
--     [PRE H CODE F POST Q]. In the [CODE] section, one should be able to somewhat
--     recognize the body of [incr]. Indeed, if we ignore the back-ticks and
--     perform the alpha-renaming from [v] to [n] and [v0] to [m], the [CODE]
--     section reads like:
-- 증명해야 할 목표는 [PRE H CODE F POST Q] 형태의 사용자 정의 표기법으로 표시된다. [CODE] 부분을
-- 보면 [incr]의 본문과 닮았다. 역따옴표를 무시하고 알파 이름 바꾸기로 [v]를 [n]으로, [v0]를 [m]으로
-- 바꾸면 [CODE] 부분이 다음처럼 읽힌다.
-- 
--       <[ Let n := App val_get p in
--          Let m := App val_add n 1 in
--          App val_set p ) ]>
-- 
--     which is somewhat similar to the original source code, but displayed using a
--     special syntax whose meaning will be explained in chapter [WPgen]. *)
-- 원래 소스 코드와 비슷하지만 표기법이 조금 다르다. 이 표기법의 의미는 [WPgen] 장에서 설명한다.
-- 
-- (** The remainder of the proof performs essentially a symbolic execution of the
--     code. At each step, one should not attempt to read the full proof
--     obligation, but instead only look at the current state, described by the
--     [PRE] part (here, [p ~~> n]), and at the first line only of the [CODE] part,
--     which corresponds to the next operation to reason about. Each of the
--     operations involved here is handled using the tactic [xapp]. *)
-- 이후의 증명은 사실상 코드를 기호적으로 실행하는 과정이다. 매 단계마다 증명 목표 전체를 읽을
-- 필요는 없다. [PRE] 부분에서 현재 상태(여기서는 [p ~~> n])를 보고, [CODE]의 첫 줄에서 다음에 다룰
-- 연산을 확인하면 된다. 이 예제에 나오는 연산은 각각 [xapp] 전술로 처리한다.
-- 
-- (** First, we reason about the operation [!p] that reads into [p]; this read
--     operation returns the value [n]. *)
-- 먼저 [p]에 저장된 값을 읽는 연산 [!p]를 다룬다. 이 연산은 [n]을 반환한다.
--   xapp.
-- (** Second, we reason about the addition operation [n+1]. *)
-- 두 번째로 덧셈 연산 [n+1]을 다룬다.
--   xapp.
-- (** Third, we reason about the update operation [p := n+1], thereby updating the
--     state to [p ~~> (n+1)]. *)
-- 세 번째로 대입 연산 [p := n+1]을 다룬다. 대입 후 상태는 [p ~~> (n+1)]이 된다.
--   xapp.
-- (** At this stage, the proof obligation takes the form [H1 ==> H2]. It requires
--     us to check that the final state matches what is claimed in the
--     postcondition. We discharge it using the tactic [xsimpl]. *)
-- 이 단계의 증명 목표는 [H1 ==> H2] 형태다. 최종 상태가 사후조건의 설명에 들어맞음을 확인해야
-- 한다. [xsimpl] 전술로 이 목표를 해결한다.
--   xsimpl.
-- Qed.
-- 
-- (** This completes the verification of the lemma [triple_incr], which
--     establishes a formal specification for the increment function. Before moving
--     on to another function, we add the lemma [triple_incr] to a hint database
--     called [triple], using the command shown below. If at some point we verify a
--     function that includes a call to [incr], the [xapp] tactic will be able to
--     automatically invoke the lemma [triple_incr]. *)
-- 이로써 증가 함수의 형식 명세를 담은 보조정리 [triple_incr]의 검증이 끝났다. 다른 함수로 넘어가기
-- 전에 아래 명령으로 [triple_incr]를 [triple]이라는 힌트 데이터베이스에 추가한다. 나중에 [incr]를
-- 호출하는 함수를 검증할 때 [xapp] 전술이 [triple_incr]를 자동으로 적용할 수 있다.
-- 
-- #[global] Hint Resolve triple_incr : triple.
-- 
-- (** To minimize the amount of syntactic noise in specifications, we leverage an
--     advanced feature of Rocq's coercion mechanism. Concretely, instead of writing
--     the specification in the form [triple <{ incr p }> ...], we write it in the
--     form [triple (incr p) ...], that is, with just parentheses. Thanks to the
--     coercion mecanism, explained in more detail in chapter [Rules], when
--     Rocq sees a "program value" [incr] being applied to an argument [p], it
--     automatically interprets this as a "program function call" of [incr] to [p].
--     Thus, the specification of the increment function can be written as follows.
-- 명세에서 번거로운 표기를 줄이기 위해 Rocq의 강제 변환(coercion) 기능을 활용한다. 가령
-- [triple <{ incr p }> ...]라고 쓰던 명세를 괄호만 써서 [triple (incr p) ...]로 적을 수 있다.
-- Rocq는 ‘프로그램 값’ [incr]가 인자 [p]에 적용된 것을 보면 [p]를 인자로 하는 [incr]의 ‘프로그램
-- 함수 호출’로 자동 해석한다. 이 강제 변환은 [Rules] 장에서 자세히 설명한다. 따라서 증가 함수의
-- 명세는 다음처럼 쓸 수 있다.
--     *)
-- 
theorem triple_incr' (p : Nat) (n : Int) : triple (call incr (.val (.loc p)))
    (hsingle p (.int n)) (fun _ => hsingle p (.int (n + 1))) := triple_incr p n

-- Lemma triple_incr' : forall (p:loc) (n:int),
--   triple (incr p)
--     (p ~~> n)
--     (fun _ => (p ~~> (n+1))).
-- Proof.
--   (* Here, to view coercions, use [Set Printing Coercions.] *)
-- 이때 적용된 강제 변환을 확인하려면 [Set Printing Coercions.]를 사용한다.
--   xwp. xapp. xapp. xapp. xsimpl.
-- Qed.
-- 
-- (** The existence of implicit coercions might be a little confusing at times,
--     but coercions make specifications so much more readable that it would be a
--     pity to not exploit them. *)
-- 암시적인 강제 변환이 때로는 다소 혼란스러울 수 있다. 그래도 명세를 훨씬 읽기 쉽게 해 주므로
-- 활용할 만하다.
-- 
-- (** The reader may be curious to know what the notation [PRE H CODE F POST Q]
--     stands for, and what the x-tactics are doing. Everything will be explained
--     as we move through the course. This chapter and the next avoid such
--     explanations to focus on surveying the features of Separation Logic and
--     showing how x-tactics can be used to verify programs. *)
-- [PRE H CODE F POST Q] 표기가 무엇을 뜻하는지, x-전술이 어떤 일을 하는지 궁금할 수 있다. 책을
-- 따라가다 보면 모두 설명한다. 이 장과 다음 장에서는 분리 논리의 기능을 살펴보고 x-전술로
-- 프로그램을 검증하는 방법을 익히는 데 집중한다.
-- 
-- (* ================================================================= *)
-- (** ** A Function with a Return Value *)
-- ** 값을 반환하는 함수
-- 
-- (** As a second example, let us specify a function that performs simple
--     arithmetic computations. The function, whose code appears below, expects an
--     integer argument [n] (in [Z]). It evaluates [a] as [n+1], then evaluates [b]
--     as [n-1], and finally returns the sum [a+b]. The function thus always
--     returns [2*n]. *)
-- 두 번째 예제로 간단한 산술 계산을 수행하는 함수의 명세를 작성해 보자. 아래 함수는 정수([Z]) 인자
-- [n]을 받아 [a]를 [n+1]로, [b]를 [n-1]로 계산한 다음 합 [a+b]를 반환한다. 따라서 반환값은 언제나
-- [2*n]이다.
-- 
-- Definition example_let : val :=
--   <{ fun 'n =>
--       let 'a = 'n + 1 in
--       let 'b = 'n - 1 in
--       'a + 'b }>.

def example_let : Val := .fn "n" <|
  bind "a" (binary .add (variableTerm "n") (num 1)) <|
  bind "b" (binary .sub (variableTerm "n") (num 1)) <|
  binary .add (variableTerm "a") (variableTerm "b")

-- 
-- (** The specification takes the form [triple (example_let n) H (fun r => H')],
--     where [r], of type [val], denotes the output value.
-- 명세의 형태는 [triple (example_let n) H (fun r => H')]이다. 여기서 [r]은 [val] 타입의
-- 반환값이다.
-- 
--     The precondition [H] describes what we need to assume about the input state.
--     For this function, we need not assume anything, hence we write [\[]] to
--     denote the empty precondition. The program might have allocated data prior
--     to the call to the function [example_let], but this function will not
--     interfere in any way with this previously allocated data.
-- 사전조건 [H]는 입력 상태에 대해 무엇을 가정해야 하는지 나타낸다. 이 함수가 요구하는 것이
-- 없으므로 빈 사전조건을 뜻하는 [\[]]를 쓴다. 프로그램이 [example_let]을 호출하기 전에 이미
-- 데이터를 할당했을 수도 있지만, 함수는 그 데이터에 아무 영향도 주지 않는다.
-- 
--     The postcondition describes what the function produces. More precisely, the
--     postcondition specifies both the output that the function returns and the
--     data from memory that the function has allocated, accessed, or updated. The
--     function [example_let] does not interact with the memory, thus the
--     postcondition could be described using the empty predicate [\[]].
-- 사후조건은 함수가 무엇을 산출하는지 기술한다. 구체적으로는 함수가 반환하는 값과 메모리에서
-- 할당하거나 접근하거나 갱신한 데이터를 함께 명세한다. [example_let]은 메모리를 건드리지 않으므로
-- 메모리에 관한 사후조건은 빈 술어 [\[]]로 표현할 수 있다.
-- 
--     Yet, if we write just [fun (r:val) => \[]] as postcondition, we would have
--     said nothing about the output value [r] produced by a call [example_let].
--     Instead, we would like to specify that the result [r] is equal to [2*n]. To
--     that end, we write the postcondition [fun r => \[r = 2*n]]. Here, we use the
--     predicate format [\[P]], which allows to embed "pure facts", of type [Prop]
--     in preconditions and postconditions.
-- 다만 사후조건을 [fun (r:val) => \[]]로만 쓰면 [example_let] 호출이 반환하는 값 [r]에 대해서는
-- 아무것도 알 수 없다. 반환값 [r]이 [2*n]과 같다는 사실까지 명세하려면 사후조건을
-- [fun r => \[r = 2*n]]이라고 쓴다. 여기서 [\[P]]는 [Prop] 타입의 ‘순수 명제’를 사전조건이나
-- 사후조건에 넣는 표기다.
-- 
--     The equality [r = 2*n] actually resolves to [r = val_int (2*n)], where
--     [val_int] is a coercion that translates the integer value [2*n] into the
--     corresponding integer value, of type [val], from the programming language.
--     If you do not know what a coercion is, just ignore the previous sentence. *)
-- 등식 [r = 2*n]은 실제로 [r = val_int (2*n)]으로 해석된다. [val_int]는 정수 [2*n]을 대상
-- 프로그래밍 언어에서 그 정수를 나타내는 [val] 타입의 값으로 바꾸는 강제 변환이다. 강제 변환이
-- 아직 낯설다면 이 설명은 건너뛰어도 된다.
-- 
-- Lemma triple_example_let : forall (n:int),
--   triple (example_let n)
--     \[]
--     (fun r => \[r = 2*n]).

theorem triple_example_let (n : Int) : triple (call example_let (num n)) hempty
    (fun v => hpure (v = .int (2 * n))) := by
  intro s hs
  apply Eval.appFn
  apply Eval.letE (R := fun v h => v = .int (n + 1) ∧ h = s)
  · exact Eval.add ⟨rfl, rfl⟩
  · rintro v h ⟨hv, hh⟩
    subst v
    subst h
    apply Eval.letE (R := fun v h => v = .int (n - 1) ∧ h = s)
    · exact Eval.sub ⟨rfl, rfl⟩
    · rintro v h ⟨rfl, rfl⟩
      apply Eval.add
      refine ⟨hs, ?_⟩
      congr 1
      omega

-- 
-- (** The proof script is quite similar to the previous one: [xwp] begins the
--     proof, [xapp] performs symbolic execution. and [xsimpl] simplifies the
--     entailment. Ultimately, we need to check that the expression computed,
--     [(n + 1) + (n - 1)], is equal to the specified result, that is, [2*n]. To
--     prove this equality, we invoke the tactic [math] provided by the TLC
--     library. Recall from the preface that this course leverages TLC for enhanced
--     definitions and tactics. (Technically, [math] is a wrapper around the
--     standard Rocq tactic [lia]; this wrapper is needed because TLC uses different
--     definitions for arithmetic inequalities than Rocq's standard library.) *)
-- 증명 스크립트는 앞선 예제와 비슷하다. [xwp]로 증명을 시작하고 [xapp]로 기호 실행한 뒤 [xsimpl]로
-- 함의식을 단순화한다. 마지막에는 계산된 식 [(n + 1) + (n - 1)]이 명세에 적힌 [2*n]과 같음을
-- 보여야 한다. 이 등식은 TLC 라이브러리의 [math] 전술로 증명한다. 서문에서 설명했듯이 이 책에서는
-- TLC가 제공하는 향상된 정의와 전술을 사용한다. 구체적으로 [math]는 Rocq의 표준 전술 [lia]를 감싼
-- 전술이다. TLC의 산술 부등식 정의가 Rocq 표준 라이브러리의 정의와 다르기 때문에 이런 처리가
-- 필요하다.
-- 
-- Proof.
--   xwp. xapp. xapp. xapp. xsimpl. math.
-- Qed.
-- 
-- (** **** Exercise: 1 star, standard, especially useful (triple_quadruple) *)
-- **** 연습문제: 별 1개, 표준, 특히 유용 (triple_quadruple)
-- 
-- (** Consider the function [quadruple], which expects an integer [n] and returns
--     its quadruple, that is, the value [4*n]. *)
-- 함수 [quadruple]은 정수 [n]을 받아 그 네 배인 [4*n]을 반환한다.
-- 
-- Definition quadruple : val :=
--   <{ fun 'n =>
--        let 'm = 'n + 'n in
--        'm + 'm }>.

def quadruple : Val := .fn "n" <|
  bind "m" (binary .add (variableTerm "n") (variableTerm "n")) <|
  binary .add (variableTerm "m") (variableTerm "m")

-- 
theorem triple_quadruple (n : Int) : triple (call quadruple (num n)) hempty
    (fun r => hpure (r = .int (4 * n))) := by
  sorry

-- (** Specify and verify the function [quadruple] to express that it returns
--     [4*n]. Follow the pattern of the previous proof. *)
-- [quadruple]이 [4*n]을 반환한다는 명세를 작성하고 앞선 증명과 같은 방식으로 검증하라.
-- 
-- (* FILL IN HERE *)
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (triple_inplace_double) *)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (triple_inplace_double)
-- 
-- (** Consider the function [inplace_double], which expects a reference to an
--     integer, reads its contents, then updates the contents with the double of
--     the original value. *)
-- 함수 [inplace_double]은 정수에 대한 참조를 인자로 받아 값을 읽고, 원래 값의 두 배를 같은 셀에
-- 저장한다.
-- 
-- Definition inplace_double : val :=
--   <{ fun 'p =>
--        let 'n = !'p in
--        let 'm = 'n + 'n in
--        'p := 'm }>.

def inplace_double : Val := .fn "p" <|
  bind "n" (get (variableTerm "p")) <|
  bind "m" (binary .add (variableTerm "n") (variableTerm "n")) <|
  setCell (variableTerm "p") (variableTerm "m")

-- 
theorem triple_inplace_double (p : Nat) (n : Int) : triple (call inplace_double (.val (.loc p)))
    (hsingle p (.int n)) (fun _ => hsingle p (.int (n + n))) := by
  sorry

-- (** Specify and verify the function [inplace_double], following the pattern of
--     the first example, [triple_incr]. *)
-- 첫 번째 예제인 [triple_incr]의 방식을 따라 [inplace_double]의 명세를 작성하고 검증하라.
-- 
-- (* FILL IN HERE *)
-- 
-- (** [] *)
-- 
-- (** From here on, we use the command [Proof using] for introducing a proof
--     instead of writing just [Proof]. Writing [Proof using.] tells Rocq that the
--     proof of the lemma does not depend on section variables others than the ones
--     involved for typechecking the statement of the lemma. The [Proof using.]
--     enables Rocq to compile proofs in parallel when the [-vos] flag is passed.
--     For more details, see the "Need for Proof using" section from:
-- 이제부터는 증명을 시작할 때 단순히 [Proof]라고 쓰는 대신 [Proof using] 명령을 사용한다.
-- [Proof using.]이라고 쓰면 보조정리의 타입을 검사하는 데 쓰인 섹션 변수 외에는 증명이 의존하는
-- 섹션 변수가 없음을 Rocq에 알린다. 그러면 [-vos] 플래그를 줄 때 Rocq가 증명을 병렬로 컴파일할 수
-- 있다. 자세한 내용은 다음 문서의 “Need for Proof using” 절을 참고하라.
--     https://rocq-prover.org/doc/V9.1.0/refman/practical-tools/coq-commands.html *)
-- 
-- (* ################################################################# *)
-- (** * Separation Logic Operators *)
-- * 분리 논리의 연산자
-- 
-- (* ================================================================= *)
-- (** ** Increment of Two References *)
-- ** 두 참조 셀의 값 증가시키기
-- 
-- (** Consider the following function, which expects the addresses of two
--     reference cells and increments both of them. *)
-- 다음 함수는 참조 셀 두 개의 주소를 받아 두 셀의 값을 각각 1씩 늘린다.
-- 
-- Definition incr_two : val :=
--   <{ fun 'p 'q =>
--        incr 'p;
--        incr 'q }>.

def incr_two : Val := .fn "p" <| .fn "q" <|
  seq (call incr (variableTerm "p")) (call incr (variableTerm "q"))

-- 
-- (** The specification of this function takes the form
--     [triple (incr_two p q) H (fun _ => H')], where again the underscore symbol
--     denotes the unit result value.
-- 이 함수의 명세는 [triple (incr_two p q) H (fun _ => H')] 형태다. 앞에서처럼 밑줄은 반환된
-- 단위값을 나타낸다.
-- 
--     The precondition describes two references cells: [p ~~> n] and [q ~~> m]. To
--     assert that the two cells are distinct from each other, we separate their
--     description with the operator [\*]. Thus, the precondition is
--     [(p ~~> n) \* (q ~~> m)], or simply [p ~~> n \* q ~~> m]. The operator [\*]
--     is called the "separating conjunction" of Separation Logic. It is also known
--     as the "star" operator.
-- 사전조건에는 두 참조 셀 [p ~~> n]과 [q ~~> m]을 기술한다. 두 셀이 서로 다름을 명시하려면 각 셀의
-- 기술을 연산자 [\*]로 연결한다. 이때 사전조건은 [(p ~~> n) \* (q ~~> m)]이며, 괄호를 생략하고
-- [p ~~> n \* q ~~> m]로 써도 된다. 분리 논리에서 [\*]는 ‘분리 논리곱(separating conjunction)’
-- 또는 ‘별표(star) 연산자’라고 부른다.
-- 
--     The postcondition describes the final state in a similar way, as
--     [p ~~> (n+1) \* q ~~> (m+1)]. This predicate reflects the fact that both
--     references have their contents increased by one unit.
-- 사후조건도 같은 방식으로 최종 상태를 [p ~~> (n+1) \* q ~~> (m+1)]로 기술한다. 두 참조 셀의 값이
-- 각각 1씩 증가했다는 뜻이다.
-- 
--     The specification triple for [incr_two] is thus as follows. *)
-- 따라서 [incr_two]의 명세 트리플은 다음과 같다.
-- 
private def call₂ (f : Val) (a b : Val) := Term.app (call f (.val a)) (.val b)
private def call₃ (f : Val) (a b c : Val) := Term.app (call₂ f a b) (.val c)

private theorem eval_curried {s : State} {x y : String} {a b : Val} {body : Term} {Q : Post}
    (hne : y ≠ x) (bodyEval : Eval s (subst y b (subst x a body)) Q) :
    Eval s (call₂ (.fn x (.fn y body)) a b) Q := by
  apply Eval.appLeft (R := fun v h => v = .fn y (subst x a body) ∧ h = s)
  · intro v e
    cases e
  · apply Eval.appFn
    simpa [subst, hne] using
      (Eval.fn ⟨rfl, rfl⟩ : Eval s (.fn y (subst x a body))
        (fun v h => v = .fn y (subst x a body) ∧ h = s))
  · rintro v h ⟨hv, hh⟩
    subst v
    subst h
    exact Eval.appFn bodyEval

theorem triple_incr_two (p q : Nat) (n m : Int) :
    triple (call₂ incr_two (.loc p) (.loc q)) (hstar (hsingle p (.int n)) (hsingle q (.int m)))
      (fun _ => hstar (hsingle p (.int (n + 1))) (hsingle q (.int (m + 1)))) := by
  intro s hs
  apply eval_curried (by decide)
  apply Eval.seq (R := fun _ => hstar (hsingle p (.int (n + 1))) (hsingle q (.int m)))
  · exact triple_frame _ (triple_incr p n) s hs
  · intro _ h hpq
    rw [hstar_comm] at hpq
    have next := triple_frame (hsingle p (.int (n + 1))) (triple_incr q m) h hpq
    change Eval h (call incr (.val (.loc q))) _
    simpa only [hstar_comm (hsingle q (Val.int (m + 1))) (hsingle p (Val.int (n + 1)))] using next

-- Lemma triple_incr_two : forall (p q:loc) (n m:int),
--   triple (incr_two p q)
--     (p ~~> n \* q ~~> m)
--     (fun _ => p ~~> (n+1) \* q ~~> (m+1)).
-- Proof using.
--   xwp. xapp. xapp. xsimpl.
-- Qed.
-- 
-- (** We will make use of the function [incr_two] later in this chapter, so we
--     register the specification [triple_incr_two] in the [triple] database. *)
-- 이 장 뒤에서 [incr_two]를 다시 사용할 예정이므로 명세 [triple_incr_two]를 [triple]
-- 데이터베이스에 등록한다.
-- 
-- #[global] Hint Resolve triple_incr_two : triple.
-- 
-- (** Separation Logic expressions such as [p ~~> n] or [\[]] or [H1 \* H2] are
--     called "heap predicates", because they corresponding to predicates over
--     "heaps", i.e., over memory states. *)
-- [p ~~> n], [\[]], [H1 \* H2]와 같은 분리 논리 식을 ‘힙 술어’라고 부른다. 힙, 즉 메모리 상태에
-- 관한 술어이기 때문이다.
-- 
-- (* ================================================================= *)
-- (** ** Aliased Arguments *)
-- ** 같은 셀을 가리키는 인자
-- 
-- (** The specification [triple_incr_two] describes the behavior of calls to the
--     function [incr_two] _only_ when the two arguments provided correspond to
--     distinct reference cells. It says nothing at all about a call of the form
--     [incr_two p p]. Indeed, in Separation Logic, a state described by [p ~~> n]
--     cannot be matched against a state described by [p ~~> n \* p ~~> n], because
--     the star operator requires its operand to correspond to disjoint pieces of
--     state.
-- 명세 [triple_incr_two]는 두 인자가 서로 다른 참조 셀을 가리킬 _때에만_ [incr_two] 호출의 동작을
-- 기술한다. [incr_two p p]처럼 호출했을 때의 동작은 전혀 말해 주지 않는다. 별표 연산자는 양쪽
-- 피연산자가 서로 겹치지 않는 상태의 일부를 나타내도록 요구한다. 따라서 분리 논리에서 [p ~~> n]이
-- 나타내는 상태는 [p ~~> n \* p ~~> n]이 나타내는 상태와 일치할 수 없다.
-- 
--     What happens if we nevertheless try to exploit [triple_incr_two] to reason
--     about a call of the form [incr_two p p], that is, with aliased arguments?
--     Let's find out, by considering the operation [aliased_call p], which does
--     execute such a call. *)
-- 그래도 [triple_incr_two]를 이용해서 [incr_two p p], 즉 두 인자가 같은 셀을 가리키는 호출을
-- 추론하려 하면 어떻게 될까? 실제로 이렇게 호출하는 연산 [aliased_call p]를 살펴보자.
-- 
-- Definition aliased_call : val :=
--   <{ fun 'p =>
--        incr_two 'p 'p }>.

def aliased_call : Val := .fn "p" <| .app (call incr_two (variableTerm "p")) (variableTerm "p")

-- 
-- (** A call to [aliased_call p] increases the contents of [p] by [2]. This
--     property can be specified as follows. *)
-- [aliased_call p]를 호출하면 [p]에 저장된 값은 [2]만큼 증가한다. 이 성질은 다음과 같이 명세할 수
-- 있다.
-- 
-- Lemma triple_aliased_call : forall (p:loc) (n:int),
--   triple (aliased_call p)
--     (p ~~> n)
--     (fun _ => p ~~> (n+2)).
-- 
-- (** If we attempt the proof, we get stuck. The tactic [xapp] reports its failure
--     by issuing a proof obligation of the form [\[] ==> (p ~~> ?m) \* _]. This
--     proof obligation requires us to show that, from the empty heap predicate
--     state, one can extract a heap predicate [p ~~> ?m] describing a reference at
--     location [p] with some integer contents [?m]. *)
-- 증명을 시도하면 도중에 막힌다. [xapp]는 [\[] ==> (p ~~> ?m) \* _] 형태의 증명 목표를 남겨 실패를
-- 알린다. 빈 힙 술어가 나타내는 상태에서, 위치 [p]에 어떤 정수 [?m]이 저장되어 있음을 나타내는 힙
-- 술어 [p ~~> ?m]을 꺼낼 수 있다는 것을 보여야 하는 상황이다.
-- 
-- Proof using.
--   xwp. xapp.
-- Abort.
-- 
-- (** On the one hand, the precondition of the specification [triple_incr_two],
--     with [q = p], requires providing [p ~~> ?n \* p ~~> ?m]. On the other hand,
--     the current state is described as [p ~~> n]. When trying to match the two,
--     the internal simplification tactic [xsimpl] is able to cancel out one
--     occurrence of [p ~~> n] from both expressions, but then there remains to
--     match the empty heap predicate [\[]] against [(p ~~> ?m)]. The issue here is
--     that the specification [triple_incr_two] is specialized for the case of
--     "non-aliased" references. *)
-- [triple_incr_two]에서 [q = p]로 두면 사전조건으로 [p ~~> ?n \* p ~~> ?m]을 제공해야 한다. 그런데
-- 현재 상태는 [p ~~> n]이다. 둘을 맞춰 보는 내부 단순화 전술 [xsimpl]은 양쪽에서 [p ~~> n] 한
-- 항씩을 소거한다. 그러면 빈 힙 술어 [\[]]를 [(p ~~> ?m)]에 맞춰야 하는 문제가 남는다.
-- [triple_incr_two]가 두 참조가 서로 다른 셀을 가리키는 경우에만 맞는 명세이기 때문이다.
-- 
-- (** One thing we can do is to state and prove an alternative specification for
--     the function [incr_two] to cover the case of aliased arguments. The
--     precondition of this alternative specification mentions a single reference,
--     [p ~~> n]. Its postcondition asserts that the contents of that reference is
--     increased by two units. This alternative specification is stated and proved
--     as follows. *)
-- 두 인자가 같은 셀을 가리키는 경우에는 [incr_two]에 대한 명세를 하나 더 작성하고 증명할 수 있다.
-- 이 명세의 사전조건에서는 참조 셀 하나만 [p ~~> n]으로 나타내고, 사후조건에서는 그 셀의 값이
-- 2만큼 증가했다고 명시한다. 명세와 증명은 다음과 같다.
-- 
theorem triple_incr_two_aliased (p : Nat) (n : Int) :
    triple (call₂ incr_two (.loc p) (.loc p)) (hsingle p (.int n)) (fun _ => hsingle p (.int (n + 2))) := by
  intro s hs
  apply eval_curried (by decide)
  apply Eval.seq (triple_incr p n s hs)
  intro _ h hh
  have hadd : n + 1 + 1 = n + 2 := by omega
  change Eval h (call incr (.val (.loc p))) _
  simpa only [hadd] using triple_incr p (n + 1) h hh

theorem triple_aliased_call (p : Nat) (n : Int) : triple (call aliased_call (.val (.loc p)))
    (hsingle p (.int n)) (fun _ => hsingle p (.int (n + 2))) :=
  fun s hs => Eval.appFn (triple_incr_two_aliased p n s hs)

-- Lemma triple_incr_two_aliased : forall (p:loc) (n:int),
--   triple (incr_two p p)
--     (p ~~> n)
--     (fun _ => p ~~> (n+2)).
-- Proof using.
--   xwp. xapp. xapp. xsimpl. math.
-- Qed.
-- 
-- (** By exploiting the alternative specification for [incr_two], we are able to
--     prove the specification of the function [aliased_call]. In order to indicate
--     to the tactic [xapp] that it should not invoke the lemma [triple_incr_two]
--     registered for [incr_two], but instead invoke the lemma
--     [triple_incr_two_aliased], we provide that lemma as an explicit argument to
--     [xapp], writing [xapp triple_incr_two_aliased]. *)
-- 이제 [incr_two]의 두 번째 명세를 이용해 [aliased_call]의 명세를 증명할 수 있다. [xapp]가
-- [incr_two]에 대해 등록된 [triple_incr_two] 대신 [triple_incr_two_aliased]를 적용하도록,
-- 보조정리를 인자로 명시해 [xapp triple_incr_two_aliased]라고 쓴다.
-- 
-- Lemma triple_aliased_call : forall (p:loc) (n:int),
--   triple (aliased_call p)
--     (p ~~> n)
--     (fun _ => p ~~> (n+2)).
-- Proof using.
--   xwp. xapp triple_incr_two_aliased. xsimpl.
-- Qed.
-- 
-- (** Taking a step back, it may be somewhat disappointing that we need two
--     different specifications for the same function, depending on whether its
--     arguments are aliased on not. There are advanced features of Separation
--     Logic that do allow handling the two cases through a single specification.
--     However, for such a simple function, it is easiest to just state and prove
--     the two specifications separately. *)
-- 같은 함수인데 두 인자가 같은 셀을 가리키는지에 따라 명세를 둘이나 써야 한다니 조금 아쉬울 수
-- 있다. 분리 논리의 고급 기능을 이용하면 한 명세로 두 경우를 모두 다룰 수 있다. 다만 이렇게 간단한
-- 함수에서는 명세를 따로 작성하고 각각 증명하는 편이 가장 쉽다.
-- 
-- (* ================================================================= *)
-- (** ** A Function that Takes Two References and Increments One *)
-- ** 참조 셀 두 개를 받아 하나의 값만 증가시키는 함수
-- 
-- (** Consider the following function, which expects the addresses of two
--     reference cells and increments only the first one. What is interesting about
--     this function is precisely the fact that it does nothing with its second
--     argument. *)
-- 다음 함수는 참조 셀 두 개의 주소를 받아 첫 번째 셀의 값만 1 늘린다. 여기서 흥미로운 점은 두 번째
-- 인자로는 아무것도 하지 않는다는 사실이다.
-- 
-- Definition incr_first : val :=
--   <{ fun 'p 'q =>
--        incr 'p }>.

def incr_first : Val := .fn "p" <| .fn "q" <| call incr (variableTerm "p")

-- 
-- (** We can specify this function by describing its input state as
--     [p ~~> n \* q ~~> m] and describing its output state as
--     [p ~~> (n+1) \* q ~~> m]. Formally: *)
-- 입력 상태를 [p ~~> n \* q ~~> m], 출력 상태를 [p ~~> (n+1) \* q ~~> m]로 기술하면 이 함수의
-- 명세를 작성할 수 있다. 형식적으로 쓰면 다음과 같다.
-- 
theorem triple_incr_first' (p q : Nat) (n : Int) : triple (call₂ incr_first (.loc p) (.loc q))
    (hsingle p (.int n)) (fun _ => hsingle p (.int (n + 1))) :=
  fun s hs => eval_curried (by decide : "q" ≠ "p") (body := call incr (.var "p")) (triple_incr p n s hs)

theorem triple_incr_first (p q : Nat) (n m : Int) : triple (call₂ incr_first (.loc p) (.loc q))
    (hstar (hsingle p (.int n)) (hsingle q (.int m)))
    (fun _ => hstar (hsingle p (.int (n + 1))) (hsingle q (.int m))) :=
  triple_frame _ (triple_incr_first' p q n)

theorem triple_incr_first_derived (p q : Nat) (n m : Int) : triple (call₂ incr_first (.loc p) (.loc q))
    (hstar (hsingle p (.int n)) (hsingle q (.int m)))
    (fun _ => hstar (hsingle p (.int (n + 1))) (hsingle q (.int m))) :=
  triple_incr_first p q n m

-- Lemma triple_incr_first : forall (p q:loc) (n m:int),
--   triple (incr_first p q)
--     (p ~~> n \* q ~~> m)
--     (fun _ => p ~~> (n+1) \* q ~~> m).
-- Proof using.
--   xwp. xapp. xsimpl.
-- Qed.
-- 
-- (** The second reference plays absolutely no role in the execution of the
--     function. Thus, we could equally well consider a specification that mentions
--     only the first reference. *)
-- 두 번째 참조는 함수를 실행할 때 전혀 쓰이지 않는다. 따라서 첫 번째 참조만 언급하는 명세도
-- 성립한다.
-- 
-- Lemma triple_incr_first' : forall (p q:loc) (n:int),
--   triple (incr_first p q)
--     (p ~~> n)
--     (fun _ => p ~~> (n+1)).
-- Proof using.
--   xwp. xapp. xsimpl.
-- Qed.
-- 
-- (** Interestingly, the specification [triple_incr_first], which mentions the two
--     references, is derivable from the specification [triple_incr_first'], which
--     mentions only the first. To prove the implication, it suffices to invoke the
--     tactic [xapp] with argument [triple_incr_first']. *)
-- 흥미롭게도 두 참조를 모두 언급하는 명세 [triple_incr_first]는 첫 번째 참조만 언급하는 명세
-- [triple_incr_first']에서 유도할 수 있다. 이 함의를 증명하려면 [triple_incr_first']를 인자로 주어
-- [xapp] 전술을 호출하면 된다.
-- 
-- Lemma triple_incr_first_derived : forall (p q:loc) (n m:int),
--   triple (incr_first p q)
--     (p ~~> n \* q ~~> m)
--     (fun _ => p ~~> (n+1) \* q ~~> m).
-- Proof using.
--   intros. xapp triple_incr_first'. xsimpl.
-- Qed.
-- 
-- (** More generally, in Separation Logic, if a specification triple holds, then
--     this triple remains valid when we add the same heap predicate to both the
--     precondition and the postcondition. This is the "frame" principle, a key
--     modularity feature that we'll come back to later on in the course. *)
-- 일반적으로 분리 논리에서 명세 트리플이 성립하면, 사전조건과 사후조건에 똑같은 힙 술어를 덧붙여도
-- 그 트리플은 여전히 성립한다. 이를 ‘프레임’ 원리라고 한다. 모듈식 검증을 가능하게 해 주는 핵심
-- 원리로, 이 책에서 다시 살펴볼 것이다.
-- 
-- (* ================================================================= *)
-- (** ** Transfer from one Reference to Another *)
-- ** 한 참조 셀에서 다른 셀로 값 옮기기
-- 
-- (** Consider the [transfer] function, whose code appears below. Recall that, to
--     simplify the implementation of the framework used in the course, we need to
--     write in A-normal form, assigning a name to every intermediate result. *)
-- 아래의 [transfer] 함수를 살펴보자. 이 책에서는 프레임워크의 구현을 단순하게 하기 위해 모든 중간
-- 결과에 이름을 붙이는 A-정규형으로 프로그램을 작성한다는 점을 떠올리자.
-- 
-- Definition transfer : val :=
--   <{ fun 'p 'q =>
--        let 'n = !'p in
--        let 'm = !'q in
--        let 's = 'n + 'm in
--        'p := 's;
--        'q := 0 }>.

def transfer : Val := .fn "p" <| .fn "q" <|
  bind "n" (get (variableTerm "p")) <|
  bind "m" (get (variableTerm "q")) <|
  bind "s" (binary .add (variableTerm "n") (variableTerm "m")) <|
  seq (setCell (variableTerm "p") (variableTerm "s")) (setCell (variableTerm "q") (num 0))

-- 
theorem triple_transfer (p q : Nat) (n m : Int) : triple (call₂ transfer (.loc p) (.loc q))
    (hstar (hsingle p (.int n)) (hsingle q (.int m)))
    (fun _ => hstar (hsingle p (.int (n + m))) (hsingle q (.int 0))) := by
  sorry

-- (** **** Exercise: 1 star, standard, especially useful (triple_transfer)
-- **** 연습문제: 별 1개, 표준, 특히 유용 (triple_transfer)
-- 
--     State and prove a lemma called [triple_transfer], specifying the behavior of
--     [transfer p q] in the case where [p] and [q] denote two distinct references.
-- [p]와 [q]가 서로 다른 참조를 나타낼 때 [transfer p q]의 동작을 명세하는 보조정리
-- [triple_transfer]를 작성하고 증명하라.
--     *)
-- 
-- (* FILL IN HERE *)
-- 
-- (** [] *)
-- 
theorem triple_transfer_aliased (p : Nat) (n : Int) : triple (call₂ transfer (.loc p) (.loc p))
    (hsingle p (.int n)) (fun _ => hsingle p (.int 0)) := by
  sorry

-- (** **** Exercise: 1 star, standard, especially useful (triple_transfer_aliased)
-- **** 연습문제: 별 1개, 표준, 특히 유용 (triple_transfer_aliased)
-- 
--     State and prove a lemma called [triple_transfer_aliased] specifying the
--     behavior of [transfer] when it is applied twice to the same argument. It
--     should take the form [triple (transfer p p) _ _]. *)
-- 같은 참조를 두 인자에 모두 넘겼을 때 [transfer]의 동작을 명세하는 보조정리
-- [triple_transfer_aliased]를 작성하고 증명하라. 명세는 [triple (transfer p p) _ _] 형태여야 한다.
-- 
-- (* FILL IN HERE *)
-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Specification of Allocation *)
-- ** 할당 연산의 명세
-- 
-- (** Consider the operation [ref v], which allocates a memory cell with contents
--     [v]. How can we specify this operation using a triple? The precondition of
--     this triple should be the empty heap predicate, written [\[]], because the
--     allocation can execute in an empty state. The postcondition should assert
--     that the output value is a pointer [p], such that the final state is
--     described by [p ~~> v].
-- 값 [v]를 담은 메모리 셀을 할당하는 연산 [ref v]를 살펴보자. 이 연산은 트리플로 어떻게 명세할 수
-- 있을까? 빈 상태에서도 할당할 수 있으므로 사전조건은 빈 힙 술어 [\[]]다. 사후조건에서는 반환값이
-- 포인터 [p]이며 최종 상태를 [p ~~> v]로 기술할 수 있다고 명시해야 한다.
-- 
--     It would be tempting to write the postcondition [fun p => p ~~> v]. Yet, the
--     triple would be ill-typed, because the postcondition of a triple must be a
--     predicate over values, of type [val] in the framework, whereas here [p] is
--     an address, of type [loc]. We thus need to write the postcondition in the
--     form [fun (r:val) => H'], where [r] denotes the result value, and somehow
--     assert that [r] is the value that corresponds to the location [p]. This
--     value is written [val_loc p], where [val_loc] denotes the constructor that
--     injects locations into the grammar of program values.
-- 사후조건을 [fun p => p ~~> v]라고 쓰고 싶겠지만, 이렇게 하면 트리플의 타입이 맞지 않는다.
-- 사후조건은 [val] 타입의 프로그램 값을 받아야 하는데, 여기서 [p]는 [loc] 타입의 주소이기
-- 때문이다. 따라서 [fun (r:val) => H'] 형태로 반환값 [r]을 받아, [r]이 위치 [p]에 대응하는
-- 값이라는 사실을 표현해야 한다. 이 값은 [val_loc p]로 쓴다. [val_loc]는 위치를 프로그램 값의 문법
-- 안에 넣어 주는 생성자다.
-- 
--     To formally quantify the variable [p], we use the existential quantifier for
--     heap predicates, written [\exists]. The correct postcondition for [ref v] is
--     thus [fun r => \exists (p:loc), \[r = val_loc p] \* (p ~~> v)]. The complete
--     statement of the specification of [ref] appears below. It is introduced as a
--     [Parameter] instead of a [Lemma], because the proof of the specification of
--     this primitive operation is postponed to the chapter [Rules]. *)
-- 변수 [p]를 형식적으로 양화할 때는 힙 술어의 존재 한정사 [\exists]를 사용한다. 따라서 [ref v]의
-- 올바른 사후조건은 [fun r => \exists (p:loc), \[r = val_loc p] \* (p ~~> v)]이다. 아래는 [ref]의
-- 전체 명세다. 이 기본 연산의 명세는 [Rules] 장에서 증명할 예정이므로 여기서는 [Lemma] 대신
-- [Parameter]로 도입한다.
-- 
theorem triple_ref (v : Val) : triple (unary .alloc (.val v)) hempty
    (fun r => hexists fun p => hstar (hpure (r = .loc p)) (hsingle p v)) := by
  intro s hs
  change s = Heap.empty at hs
  subst s
  exact Eval.alloc (fun p _ => ⟨p, (hstar_hpure_l _ _ _).mpr ⟨rfl, rfl⟩⟩)

theorem triple_ref' (v : Val) : triple (unary .alloc (.val v)) hempty (locPost (fun p => hsingle p v)) :=
  SLF.Rules.triple_ref' v

-- Parameter triple_ref : forall (v:val),
--   triple <{ ref v }>
--     \[]
--     (fun r => \exists p, \[r = val_loc p] \* p ~~> v).
-- 
-- (** The pattern [fun r => \exists p, \[r = val_loc p] \* H)] occurs whenever a
--     function returns a pointer. To improve concision for this frequent pattern,
--     we introduce a specific notation: [funloc p => H]. *)
-- 함수가 포인터를 반환할 때마다 [fun r => \exists p, \[r = val_loc p] \* H)]라는 형태가 나타난다.
-- 자주 쓰는 이 식을 간결하게 적기 위해 [funloc p => H]라는 표기법을 도입한다.
-- 
-- Notation "'funloc' p '=>' H" :=
--   (fun (r:val) => \exists p, \[r = val_loc p] \* H)
--   (at level 200, p name, format "'funloc'  p  '=>'  H").
-- 
-- (** Using this notation, the specification [triple_ref] can be reformulated more
--     concisely: *)
-- 이 표기법을 사용하면 명세 [triple_ref]를 다음처럼 줄여 쓸 수 있다.
-- 
-- Parameter triple_ref' : forall (v:val),
--   triple <{ ref v }>
--     \[]
--     (funloc p => p ~~> v).
-- 
-- (** The CFML tool, which leverages techniques similar to those described in this
--     course, leverages type-classes to generalize the notation [funloc] to all
--     return types. Here, in order to avoid technical difficulties associated with
--     type-classes, we will not go for the general presentation, but instead
--     exploit the [funloc] notation, which is specific to the case where the
--     return type is a location. For other types, we can quantify over the result
--     value explicitly. *)
-- 이 책에서 설명하는 것과 비슷한 기법을 사용하는 도구 CFML은 타입 클래스로 [funloc] 표기법을 모든
-- 반환 타입에 일반화한다. 여기서는 타입 클래스에 따르는 기술적 어려움을 피하기 위해 반환 타입이
-- 위치인 경우에만 [funloc] 표기법을 사용한다. 다른 타입에 대해서는 반환값을 명시적으로 양화하면
-- 된다.
-- 
-- (* ================================================================= *)
-- (** ** Allocation of a Reference with Greater Contents *)
-- ** 더 큰 값을 담은 참조 셀 할당하기
-- 
-- (** Consider the function [ref_greater], which takes as argument the address [p]
--     of a memory cell with contents [n], allocates a fresh memory cell with
--     contents [n+1], and returns the address of that fresh cell. *)
-- 함수 [ref_greater]는 [n]이 저장된 메모리 셀의 주소 [p]를 인자로 받아, [n+1]이 들어 있는 새
-- 메모리 셀을 할당하고 그 주소를 반환한다.
-- 
-- Definition ref_greater : val :=
--   <{ fun 'p =>
--        let 'n = !'p in
--        let 'm = 'n + 1 in
--        ref 'm }>.

def ref_greater : Val := .fn "p" <|
  bind "n" (get (variableTerm "p")) <|
  bind "m" (binary .add (variableTerm "n") (num 1)) <|
  unary .alloc (variableTerm "m")

-- 
-- (** The precondition of [ref_greater] asserts the existence of a cell [p ~~> n].
--     The postcondition asserts the existence of two cells, [p ~~> n] and
--     [q ~~> (n+1)], where [q] denotes the location returned by the function. The
--     postcondition is thus written [funloc q => p ~~> n \* q ~~> (n+1)], which is
--     a shorthand for
--     [fun (r:val) => \exists q, \[r = val_loc q] \* p ~~> n \* q ~~> (n+1)]. In
--     the proof below, observe that the operation [ref] is displayed as [val_ref],
--     because this is the name of the operation in the internal abstrat syntax
--     tree. *)
-- [ref_greater]의 사전조건은 셀 [p ~~> n]이 존재한다고 명시한다. 사후조건은 두 셀 [p ~~> n]과
-- [q ~~> (n+1)]이 존재한다고 명시하며, 여기서 [q]는 함수가 반환한 위치다. 이를
-- [funloc q => p ~~> n \* q ~~> (n+1)]로 쓴다. 이 표기는
-- [fun (r:val) => \exists q, \[r = val_loc q] \* p ~~> n \* q ~~> (n+1)]를 줄인 것이다. 아래
-- 증명에서 연산 [ref]가 [val_ref]로 표시되는 이유는 내부 추상 구문 트리에서 이 연산의 이름이
-- [val_ref]이기 때문이다.
-- 
private theorem freshCell {s : State} {p : Nat} (fresh : s.lookup p = none) (v : Val)
    {P : HProp Val} (hold : P s) : hstar (hsingle p v) P (s.write p (some v)) := by
  refine ⟨Heap.single p v, s, rfl, hold, ?_, Heap.ext_lookup ?_⟩
  · intro i
    by_cases e : i = p
    · exact Or.inr (by simpa [e] using fresh)
    · exact Or.inl (by simp [Heap.single, Heap.write, Heap.empty, e])
  · intro i
    by_cases e : i = p <;> simp [Heap.single, Heap.write, Heap.empty, Heap.union, e]

theorem triple_ref_greater (p : Nat) (n : Int) : triple (call ref_greater (.val (.loc p)))
    (hsingle p (.int n)) (locPost (fun q => hstar (hsingle p (.int n)) (hsingle q (.int (n + 1))))) := by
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
      apply Eval.alloc
      intro q fresh
      change hstar _ _ _
      rw [hstar_comm]
      exact freshCell fresh _ (P := hsingle p (.int n)) rfl

-- Lemma triple_ref_greater : forall (p:loc) (n:int),
--   triple (ref_greater p)
--     (p ~~> n)
--     (funloc q => p ~~> n \* q ~~> (n+1)).
-- Proof using.
--   xwp. xapp. xapp. xapp. intros q. xsimpl. auto.
-- Qed.
-- 
theorem triple_ref_greater_abstract (p : Nat) (n : Int) :
    triple (call ref_greater (.val (.loc p))) (hsingle p (.int n))
      (locPost (fun q => hexists fun m : Int =>
        hstar (hpure (m > n)) (hstar (hsingle p (.int n)) (hsingle q (.int m))))) := by
  sorry

-- (** **** Exercise: 2 stars, standard, especially useful (triple_ref_greater_abstract)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (triple_ref_greater_abstract)
-- 
--     State another specification for the function [ref_greater] with a
--     postcondition that does not reveal the contents of the fresh reference [q],
--     but instead only asserts that it is greater than the contents of [p]. To
--     that end, introduce in the postcondition an existentially quantified
--     variable called [m], with [m > n]. This new specification, to be called
--     [triple_ref_greater_abstract], should be derived from [triple_ref_greater],
--     following the proof pattern employed in [triple_incr_first_derived].
-- [ref_greater]의 명세를 하나 더 작성하라. 새로 할당한 참조 셀 [q]의 값이 정확히 얼마인지는 밝히지
-- 않고 [p]의 값보다 크다는 사실만 사후조건에 담는다. 사후조건에 존재 한정된 변수 [m]을 도입하고
-- [m > n]을 명시하라. 새 명세의 이름은 [triple_ref_greater_abstract]로 하고,
-- [triple_incr_first_derived]의 증명 방식을 따라 [triple_ref_greater]에서 유도하라.
-- 
--     Hint: Remember that the notation [\[P]] injects a Rocq proposition into the
--     language of Separation Logic predicates. *)
-- 힌트: [\[P]]는 Rocq 명제를 분리 논리 술어에 넣는 표기법이다.
-- 
-- (* FILL IN HERE *)
-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** The Power of the Frame Rule with Respect to Allocation *)
-- ** 할당을 추론할 때 프레임 규칙이 해 주는 일
-- 
-- (** Recall the specification [triple_ref'], which describes the behavior of an
--     allocation of a memory cell with contents [v], performed at location [p].
-- 명세 [triple_ref']를 떠올려 보자. 이 명세는 위치 [p]에 값 [v]가 담긴 메모리 셀을 할당하는 연산의
-- 동작을 기술한다.
-- 
--   Parameter triple_ref' : forall (v:val),
--     triple <{ ref v }>
--       \[]
--       (funloc p => p ~~> v).
-- *)
-- 
-- (** According to the frame rule presented in the preface, the above
--     specification would remain valid if we extend the precondition and the
--     postcondition with a heap predicate. Consider, for example, extending the
--     precondition with the predicate [p' ~~> v']. By doing so, we derive a lemma
--     describing the behavior of the allocation of a cell at location [p],
--     starting from a state that already contains a cell allocated at location
--     [p']. *)
-- 서문에서 소개한 프레임 규칙에 따르면 위 명세의 사전조건과 사후조건에 같은 힙 술어를 덧붙여도
-- 명세가 성립한다. 예를 들어 사전조건에 [p' ~~> v']를 추가해 보자. 그러면 위치 [p']에 이미 셀이
-- 할당된 상태에서 위치 [p]에 새 셀을 할당하는 동작을 기술하는 보조정리를 얻는다.
-- 
theorem triple_ref_with_frame (q : Nat) (w v : Val) : triple (unary .alloc (.val v))
    (hsingle q w) (locPost (fun p => hstar (hsingle p v) (hsingle q w))) :=
  fun _ hs => Eval.alloc (fun _ fresh => freshCell fresh _ hs)

-- Parameter triple_ref_with_frame : forall (p':loc) (v':val) (v:val),
--   triple <{ ref v }>
--     (p' ~~> v')
--     (funloc p => p ~~> v \* p' ~~> v').
-- 
-- (** The separating conjunction that appears in the above postcondition captures
--     the fact that the location [p] is distinct from [p']. As illustrated here,
--     the frame rule indirectly captures the property that any piece of freshly
--     allocated data is distinct from any piece of previously existing data. This
--     property may seem obvious, but in the work on program verification prior to
--     Separation Logic it was challenging to capture. *)
-- 이 사후조건에서 분리 논리곱은 위치 [p]와 [p']가 서로 다르다는 사실을 나타낸다. 이처럼 프레임
-- 규칙에는 새로 할당한 데이터가 기존 데이터와 겹치지 않는다는 성질이 간접적으로 담겨 있다. 당연해
-- 보일 수 있지만, 분리 논리 이전의 프로그램 검증 연구에서는 이 성질을 표현하기가 쉽지 않았다.
-- 
-- (* ================================================================= *)
-- (** ** Deallocation in Separation Logic *)
-- ** 분리 논리에서의 메모리 해제
-- 
-- (** Separation Logic, in its simplest form, enforces that every piece of
--     allocated data is eventually deallocated. But OCaml is a programming
--     language equipped with a garbage collector: programs do not contain explicit
--     deallocation operations.
-- 가장 단순한 형태의 분리 논리에서는 할당한 데이터를 언젠가는 모두 해제해야 한다. 그런데 OCaml은
-- 가비지 컬렉터가 있는 언어이므로 프로그램 안에 명시적인 해제 연산이 없다.
-- 
--     Thus, concretely, if we consider an OCaml program that allocates a
--     reference, and if this reference is not described in the postcondition, we
--     get stuck in the proof. Let us see how we get stuck and what we can do about
--     it. *)
-- 따라서 OCaml 프로그램이 참조 셀을 할당했는데 그 셀을 사후조건에 기술하지 않으면 증명이 막힌다.
-- 어디서 막히는지 살펴보고 해결 방법을 생각해 보자.
-- 
-- (** To begin with, consider the function shown below. This function computes the
--     successor of a integer [n]. It does so using a reference: it first stores
--     [n] into a reference cell, then it increments that reference, and finally it
--     returns the new contents of the reference. *)
-- 아래 함수는 참조 셀을 이용해 정수 [n]의 다음 수를 계산한다. 먼저 셀에 [n]을 저장하고, 셀 안의
-- 값을 1 늘린 다음, 새 값을 읽어 반환한다.
-- 
-- Definition succ_using_incr_attempt :=
--   <{ fun 'n =>
--        let 'p = ref 'n in
--        incr 'p;
--        ! 'p }>.

def succ_using_incr_attempt : Val := .fn "n" <|
  bind "p" (unary .alloc (variableTerm "n")) <|
  seq (call incr (variableTerm "p")) (get (variableTerm "p"))

-- 
-- (** A call to that function can be specified using an empty precondition and a
--     postcondition asserting that the final result is equal to [n+1]. The
--     postcondition has no reason to mention the reference used internally by the
--     function. But we get stuck on the last step when trying to prove this
--     specification. *)
-- 이 함수의 호출은 빈 사전조건과 최종 결과가 [n+1]이라는 사후조건으로 명세할 수 있다. 함수
-- 안에서만 쓰는 참조 셀을 사후조건에 언급할 이유는 없어 보인다. 하지만 이 명세를 증명하려고 하면
-- 마지막 단계에서 막힌다.
-- 
/-- 할당한 셀을 반환하거나 해제하지 않아 원문에서 증명을 중단하는 명세. -/
def triple_succ_using_incr_attempt : Prop :=
  ∀ n : Int, triple (call succ_using_incr_attempt (num n)) hempty (fun r => hpure (r = .int (n + 1)))

-- Lemma triple_succ_using_incr_attempt : forall (n:int),
--   triple (succ_using_incr_attempt n)
--     \[]
--     (fun r => \[r = n+1]).
-- Proof using.
--   xwp. xapp. intros p. xapp. xapp. xsimpl. { auto. }
-- Abort.
-- 
-- (** We get stuck with the unprovable entailment [p ~~> (n+1) ==> \[]], where the
--     left-hand side describes a state with one reference, whereas the right-hand
--     side describes an empty state. There are three possibilities to work around
--     the issue. *)
-- 마지막에 남는 함의식 [p ~~> (n+1) ==> \[]]는 증명할 수 없다. 왼쪽은 참조 셀이 하나 있는 상태를,
-- 오른쪽은 빈 상태를 나타내기 때문이다. 이 문제를 해결하는 방법은 세 가지다.
-- 
-- (** The first possibility consists of extending the postcondition to account for
--     the existence of the reference [p]. This yields a provable specification. *)
-- 첫 번째 방법은 참조 셀 [p]가 존재한다는 사실을 담도록 사후조건을 확장하는 것이다. 그러면 명세를
-- 증명할 수 있다.
-- 
theorem triple_succ_using_incr_attempt' (n : Int) :
    triple (call succ_using_incr_attempt (num n)) hempty
      (fun r => hstar (hpure (r = .int (n + 1))) (hexists (fun p => hsingle p (.int (n + 1))))) := by
  intro s hs
  change s = Heap.empty at hs
  subst s
  apply Eval.appFn
  apply Eval.letE (R := fun v h => ∃ p, v = .loc p ∧ h = Heap.single p (.int n))
  · exact Eval.alloc (fun p _ => ⟨p, rfl, rfl⟩)
  · rintro _ _ ⟨p, rfl, rfl⟩
    apply Eval.seq (triple_incr p n _ rfl)
    intro _ h hp
    change h = Heap.single p (.int (n + 1)) at hp
    subst h
    apply Eval.get (v := .int (n + 1))
    · simp [Heap.single, Heap.write]
    · exact (hstar_hpure_l _ _ _).mpr ⟨rfl, p, rfl⟩

-- Lemma triple_succ_using_incr_attempt' : forall (n:int),
--   triple (succ_using_incr_attempt n)
--     \[]
--     (fun r => \[r = n+1] \* \exists p, (p ~~> (n+1))).
-- Proof using.
--   xwp. xapp. intros p. xapp. xapp. xsimpl. { auto. }
-- Qed.
-- 
-- (** However, while the specification above is provable, it is pretty
--     unsatisfying. The postcondition [\exists p, p ~~> (n+1)] is of absolutely no
--     use to the caller of the function. Worse, the caller will get its own heap
--     predicate polluted with [\exists p, p ~~> (n+1)], with no way of throwing
--     away this predicate. *)
-- 하지만 이렇게 얻은 명세는 증명할 수 있어도 그다지 만족스럽지 않다. 사후조건
-- [\exists p, p ~~> (n+1)]는 함수를 호출한 쪽에 아무 쓸모가 없다. 더구나 호출자의 힙 술어에도
-- [\exists p, p ~~> (n+1)]가 따라붙으며, 이 술어를 버릴 방법도 없다.
-- 
-- (** A second solution is to alter the code to include an explicit free
--     operation, written [free p], for deallocating the reference. This operation
--     does not exist in OCaml, but let us nevertheless assume it to be able to
--     demonstrate how Separation Logic supports reasoning about explicit
--     deallocation. *)
-- 두 번째 방법은 코드에 [free p]라는 명시적인 해제 연산을 추가해 참조 셀을 해제하는 것이다.
-- OCaml에는 이 연산이 없지만, 분리 논리로 명시적 해제를 어떻게 추론하는지 보이기 위해 있다고
-- 가정하자.
-- 
-- Definition succ_using_incr :=
--   <{ fun 'n =>
--        let 'p = ref 'n in
--        incr 'p;
--        let 'x = !'p in
--        free 'p;
--        'x }>.

def succ_using_incr : Val := .fn "n" <|
  bind "p" (unary .alloc (variableTerm "n")) <|
  seq (call incr (variableTerm "p")) <|
  bind "x" (get (variableTerm "p")) <|
  seq (unary .free (variableTerm "p")) (variableTerm "x")

-- 
-- (** This program may be proved correct with respect to the intended
--     postcondition [fun r => \[r = n+1]], without the need to mention [p]. In the
--     proof below, the key step is the last call to [xapp]. This call is for
--     reasoning about the operation [free p], which consumes the heap predicate
--     [p ~~> _]. At the last proof step, we invoke the tactic [xval] for reasoning
--     about the return value. When applied to a piece of code that consists of a
--     value [v], in a precondition [H] and a postcondition [Q], [xval] transforms
--     the goal into [H ==> Q v], which asserts that the current state matches the
--     state described by the postcondition, for the return value at hand. *)
-- 이 프로그램은 [p]를 언급하지 않고도 의도한 사후조건 [fun r => \[r = n+1]]에 대해 검증할 수 있다.
-- 아래 증명에서 중요한 부분은 마지막 [xapp] 호출이다. 여기서 다루는 [free p]가 힙 술어 [p ~~> _]를
-- 소비한다. 증명의 마지막 단계에서는 [xval]로 반환값을 다룬다. 남은 코드가 값 [v]이고 사전조건과
-- 사후조건이 각각 [H]와 [Q]일 때, [xval]은 목표를 [H ==> Q v]로 바꾼다. 반환값 [v]에 대해 현재
-- 상태가 사후조건이 기술하는 상태에 들어맞음을 보이면 된다.
-- 
theorem triple_succ_using_incr (n : Int) : triple (call succ_using_incr (num n)) hempty
    (fun r => hpure (r = .int (n + 1))) := by
  intro s hs
  change s = Heap.empty at hs
  subst s
  apply Eval.appFn
  apply Eval.letE (R := fun v h => ∃ p, v = .loc p ∧ h = Heap.single p (.int n))
  · exact Eval.alloc (fun p _ => ⟨p, rfl, rfl⟩)
  · rintro _ _ ⟨p, rfl, rfl⟩
    apply Eval.seq (triple_incr p n _ rfl)
    intro _ h hp
    change h = Heap.single p (.int (n + 1)) at hp
    subst h
    apply Eval.letE (R := fun v h => v = .int (n + 1) ∧ h = Heap.single p (.int (n + 1)))
    · exact Eval.get (by simp [Heap.single, Heap.write]) ⟨rfl, rfl⟩
    · rintro _ _ ⟨rfl, rfl⟩
      exact Eval.seq (triple_free p (.int (n + 1)) _ rfl)
        (fun _ _ empty => Eval.val ⟨empty, rfl⟩)

-- Lemma triple_succ_using_incr : forall n,
--   triple (succ_using_incr n)
--     \[]
--     (fun r => \[r = n+1]).
-- Proof using.
--   xwp. xapp. intros p. xapp. xapp.
--   xapp. (* reasoning about the call [free p] *)
-- [free p] 호출을 다룬다.
--   xval. (* reasoning about the return value, named [r]. *)
-- [r]이라는 이름을 붙인 반환값을 다룬다.
--   xsimpl. auto.
-- Qed.
-- 
-- (** The third solution for handling garbage collection involves a generalized
--     version of Separation Logic in which specific classes of heap predicates may
--     be freely discarded from the current state, at any point during a proof.
--     This variant is described in the chapter [Affine]. For the moment, we
--     will keep assuming a language equipped with [free]. *)
-- 가비지 컬렉션을 다루는 세 번째 방법은 분리 논리를 일반화하는 것이다. 이 변형에서는 특정 부류의
-- 힙 술어를 증명 도중 언제든지 현재 상태에서 버릴 수 있다. 자세한 내용은 [Affine] 장에서 설명한다.
-- 당분간은 [free]가 있는 언어를 가정한다.
-- 
-- (* ================================================================= *)
-- (** ** Combined Reading and Freeing of a Reference *)
-- ** 참조 셀을 읽고 해제하기
-- 
-- (** The function [get_and_free] takes as argument the address [p] of a reference
--     cell. It reads the contents of that cell, frees the cell, and returns its
--     contents. *)
-- 함수 [get_and_free]는 참조 셀의 주소 [p]를 인자로 받는다. 셀에 저장된 값을 읽고 셀을 해제한
-- 다음, 읽어 둔 값을 반환한다.
-- 
-- Definition get_and_free : val :=
--   <{ fun 'p =>
--       let 'v = ! 'p in
--       free 'p;
--       'v }>.

def get_and_free : Val := .fn "p" <|
  bind "v" (get (variableTerm "p")) <|
  seq (unary .free (variableTerm "p")) (variableTerm "v")

-- 
-- (** **** Exercise: 2 stars, standard, especially useful (triple_get_and_free)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (triple_get_and_free)
-- 
--     Prove the correctness of the function [get_and_free]. *)
-- 함수 [get_and_free]의 정확성을 증명하라.
-- 
-- Lemma triple_get_and_free : forall p v,
--   triple (get_and_free p)
--     (p ~~> v)
--     (fun r => \[r = v]).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_get_and_free (p : Nat) (v : Val) : triple (call get_and_free (.val (.loc p)))
    (hsingle p v) (fun r => hpure (r = v)) := by
  sorry

-- 
-- (** [] *)
-- 
-- #[global] Hint Resolve triple_get_and_free : triple.
-- 
-- (* ================================================================= *)
-- (** ** Nondeterminism: Specifying Random Output Values *)
-- ** 비결정성: 무작위 반환값의 명세
-- 
-- (** Given a positive integer [n], the primitive operation [val_rand n] returns
--     an integer in the range [0] inclusive to [n] exclusive. This operation may
--     be specified by the following triple, which asserts that the output value
--     [r] is an integer [m] satisfying [0 <= m < n]. *)
-- 양의 정수 [n]에 대해 기본 연산 [val_rand n]은 [0] 이상 [n] 미만의 정수를 반환한다. 다음 트리플은
-- 반환값 [r]이 [0 <= m < n]을 만족하는 정수 [m]이라고 명시하여 이 연산의 동작을 기술한다.
-- 
theorem triple_rand (n : Int) (hn : 0 < n) : triple (unary .rand (.val (.int n))) hempty
    (fun r => hexists fun m : Int => hstar (hpure (r = .int m)) (hpure (0 ≤ m ∧ m < n))) :=
  fun _ hs => Eval.rand hn (fun m lo hi => ⟨m, (hstar_hpure_l _ _ _).mpr ⟨rfl, hs, lo, hi⟩⟩)

-- Parameter triple_rand : forall n,
--   n > 0 ->
--   triple (val_rand n)
--     \[]
--     (fun r => \exists m, \[r = val_int m] \* \[0 <= m < n]).
-- 
-- (** Consider the function [two_dice], which simulates the throw of two dice and
--     returns their sum. *)
-- 두 주사위를 던지는 과정을 모의 실행하고 두 눈의 합을 반환하는 함수 [two_dice]를 살펴보자.
-- 
-- Definition two_dice : val :=
--   <{ fun 'u =>
--       let 'n1 = val_rand 6 in
--       let 'n2 = val_rand 6 in
--       let 's = 'n1 + 'n2 in
--       's + 2 }>.

def two_dice : Val := .fn "u" <|
  bind "n1" (unary .rand (num 6)) <|
  bind "n2" (unary .rand (num 6)) <|
  bind "s" (binary .add (variableTerm "n1") (variableTerm "n2")) <|
  binary .add (variableTerm "s") (num 2)

-- 
-- (** **** Exercise: 2 stars, standard, optional (triple_two_dice)
-- **** 연습문제: 별 2개, 표준, 선택 (triple_two_dice)
-- 
--     Prove the correctness of the function [two_dice]. Hint: you'll need to use
--     [xapp triple_rand], because [xapp] is not able to discharge the
--     side-condition [n > 0] automatically. Use [math] for handling arithmetic
--     proof obligations. *)
-- 함수 [two_dice]의 정확성을 증명하라. 힌트: [xapp]만으로는 부수 조건 [n > 0]을 자동으로 증명할 수
-- 없으므로 [xapp triple_rand]를 사용해야 한다. 산술 증명 목표는 [math]로 처리하라.
-- 
-- Lemma triple_two_dice :
--   triple <{ two_dice () }>
--     \[]
--     (fun r => \exists n, \[r = val_int n] \* \[2 <= n <= 12]).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_two_dice : triple (call two_dice unit) hempty
    (fun r => hpure (∃ n : Int, r = .int n ∧ 2 ≤ n ∧ n ≤ 12)) := by
  sorry

-- 
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Recursive Functions *)
-- * 재귀 함수
-- 
-- (* ###########################################LeadingDash################ *)
-- (* ================================================================= *)
-- (** ** Axiomatization of the Mathematical Factorial Function *)
-- ** 수학적 팩토리얼 함수의 공리화
-- 
-- (** Our next example consists of a program that evaluates the factorial
--     function. To specify this function, we consider a Rocq axiomatization of the
--     mathematical factorial function, named [facto]. We wrap the axiomatization
--     inside a module, so that we can later refer to it from other files. *)
-- 다음 예제는 팩토리얼을 계산하는 프로그램이다. 프로그램의 동작을 명세하기 위해 수학적 팩토리얼
-- 함수를 Rocq에서 [facto]라는 이름으로 공리화한다. 나중에 다른 파일에서도 참조할 수 있도록 이
-- 공리들을 모듈 안에 둔다.
-- 
-- Module Facto.
-- 
private def factorialNat : Nat → Int
  | 0 => 1
  | n + 1 => (n + 1 : Nat) * factorialNat n

private theorem factorialExists : Nonempty FactorialSpec := by
  refine ⟨{ value := fun n => factorialNat n.toNat, init := ?_, step := ?_ }⟩
  · intro n hz ho
    have e : n = 0 ∨ n = 1 := by omega
    rcases e with rfl | rfl <;> rfl
  · intro n hn
    let k := (n - 1).toNat
    have h₁ : n.toNat = k + 1 := by dsimp [k]; omega
    have h₂ : ((k + 1 : Nat) : Int) = n := by dsimp [k]; omega
    rw [h₁, factorialNat, h₂]

/-- 원문에서 주어진 두 등식만 노출한다. 음수에서의 함수값은 정하지 않는다. -/
private noncomputable def factorialSpec : FactorialSpec := Classical.choice factorialExists

noncomputable def facto (n : Int) : Int := factorialSpec.value n

theorem facto_init (n : Int) (lo : 0 ≤ n) (hi : n ≤ 1) : facto n = 1 :=
  factorialSpec.init n lo hi

theorem facto_step (n : Int) (hn : 1 ≤ n) : facto n = n * facto (n - 1) :=
  factorialSpec.step n hn

theorem facto_succ (i : Int) (hi : 0 ≤ i) : facto (i + 1) = (i + 1) * facto i := by
  simpa using facto_step (i + 1) (by omega)

-- Parameter facto : int -> int.
-- 
-- (** The factorial of [0] and [1] is equal to [1], and the factorial of [n] for
--     [n > 1] is equal to [n * facto (n-1)]. Note that we purposely leave
--     unspecified the value of [facto] on negative arguments. *)
-- [0]과 [1]의 팩토리얼은 [1]이고, [n > 1]이면 [n]의 팩토리얼은 [n * facto (n-1)]이다. 음수에서의
-- [facto] 값은 의도적으로 정하지 않는다.
-- 
-- Parameter facto_init : forall n,
--   0 <= n <= 1 ->
--   facto n = 1.
-- 
-- Parameter facto_step : forall n,
--   n >= 1 ->
--   facto n = n * (facto (n-1)).
-- 
-- (** Sometimes it is more convenient to simplify the value of an expression of
--     the form [facto (n+1)], as captured by the following lemma. *)
-- 때로는 [facto (n+1)] 형태의 식을 바로 정리하는 편이 편리하다. 다음 보조정리가 이를 표현한다.
-- 
-- Lemma facto_succ : forall i,
--   i >= 0 ->
--   facto (i + 1) = (i + 1) * facto i.
-- Proof using.
--   introv Hi. rewrite (@facto_step (i+1)). f_equal. f_equal. math. math.
-- Qed.
-- 
-- End Facto.
-- 
-- Import Facto.
-- 
-- (* ================================================================= *)
-- (** ** A Partial Recursive Function, Without State *)
-- ** 가변 상태가 없는 부분 재귀 함수
-- 
-- (** As a warm-up, we first consider consider a recursive function that does not
--     involve any mutable state. The program function [factorec] computes the
--     factorial of its argument: it implements the logical function [facto].
-- 준비 단계로 가변 상태를 사용하지 않는 재귀 함수부터 살펴보자. 프로그램 함수 [factorec]은 인자의
-- 팩토리얼을 계산한다. 즉, 논리 함수 [facto]를 구현한다.
-- 
-- OCaml:
-- 
--     let rec factorec n =
--       if n <= 1
--         then 1
--         else n * factorec (n-1)
-- 
--     The corresponding code in A-normal form is slightly more verbose. *)
-- 같은 코드를 A-정규형으로 작성하면 조금 더 길어진다.
-- 
-- Definition factorec : val :=
--   <{ fix 'f 'n =>
--        let 'b = 'n <= 1 in
--        if 'b
--          then 1
--          else let 'x = 'n - 1 in
--               let 'y = 'f 'x in
--               'n * 'y }>.

def factorec : Val := .fix "f" "n" <|
  bind "b" (binary .le (variableTerm "n") (num 1)) <|
  .ite (variableTerm "b") (num 1) <|
    bind "x" (binary .sub (variableTerm "n") (num 1)) <|
    bind "y" (.app (variableTerm "f") (variableTerm "x")) <|
    binary .mul (variableTerm "n") (variableTerm "y")

-- 
-- (** A call to [factorec n] can be specified as follows:
-- [factorec n] 호출은 다음과 같이 명세할 수 있다.
-- 
--     - the initial state is empty,
-- - 초기 상태는 비어 있다.
--     - the final state is empty,
-- - 최종 상태도 비어 있다.
--     - the result value [r] is such that [r = facto n], when [n >= 0].
-- - [n >= 0]이면 반환값 [r]은 [r = facto n]을 만족한다.
-- 
--     In case [n < 0], we have two choices:
-- [n < 0]인 경우에는 두 가지 선택지가 있다.
-- 
--     - either we explicitly specify that the result is [1] in this case,
-- - 이 경우에는 결과가 [1]이라고 명시한다.
--     - or we rule out this possibility by requiring [n >= 0].
-- - 또는 [n >= 0]을 요구해 음수인 경우를 배제한다.
-- 
--     Let us follow the second approach, in order to illustrate the specification
--     of partial functions.
-- 부분 함수의 명세를 예시하기 위해 여기서는 두 번째 방법을 택한다.
-- 
--     There are two possibilities for expressing the constraint [n >= 0]:
-- 제약 조건 [n >= 0]을 표현하는 방법도 두 가지다.
-- 
--     - either we use as precondition [\[n >= 0]],
-- - 사전조건으로 [\[n >= 0]]을 사용한다.
--     - or we we use the empty precondition, that is, [\[]], and we place an
--       assumption [(n >= 0) -> _] at the front of the triple.
-- - 또는 빈 사전조건 [\[]]를 사용하고, 트리플 앞에 [(n >= 0) -> _]라는 가정을 붙인다.
-- 
--     The two presentations are formally equivalent, but we prefer the second,
--     which tends to improve both the readability of specifications and the
--     conciseness of proof scripts. In that style, the specification of [factorec]
--     is stated as follows. *)
-- 두 표현은 형식적으로 동치다. 여기서는 명세를 읽기 쉽고 증명 스크립트도 간결하게 만드는 경우가
-- 많은 두 번째 방식을 선호한다. 이 방식으로 [factorec]의 명세를 작성하면 다음과 같다.
-- 
theorem triple_factorec (n : Int) (hn : 0 ≤ n) : triple (call factorec (num n)) hempty
    (fun r => hpure (r = .int (facto n))) :=
  SLF.Rules.triple_factorec factorialSpec n hn

-- Lemma triple_factorec : forall n,
--   n >= 0 ->
--   triple (factorec n)
--     \[]
--     (fun r => \[r = facto n]).
-- 
-- (** In general, we prove specifications for recursive functions by exploiting a
--     strong induction principle statement ("well-founded induction") that allows
--     us to assume, while we try to prove the specification, that the
--     specification already holds for any "smaller input". The (well-founded)
--     order relation that defines whether an input is smaller than another one is
--     specified by the user. In the present example of [factorec], we use the
--     well-founded relation [downto 0], where [downto 0 m n] asserts that
--     [0 <= m < n].
-- 일반적으로 재귀 함수의 명세를 증명할 때는 강한 귀납 원리인 ‘정초 귀납법(well-founded
-- induction)’을 이용한다. 현재 입력에 대한 명세를 증명하면서, 그보다 ‘작은’ 모든 입력에 대해서는
-- 명세가 이미 성립한다고 가정할 수 있다. 입력 간의 크기를 비교할 정초 순서 관계는 사용자가 정한다.
-- [factorec] 예제에서는 정초 관계 [downto 0]을 쓴다. [downto 0 m n]은 [0 <= m < n]이라는 뜻이다.
-- 
--     Let's walk through the proof script in detail, to see how to set up the
--     induction, how we exploit it for reasoning about the recursive call, and how
--     we justify that the recursive call is made on a smaller input. *)
-- 증명 스크립트를 한 단계씩 살펴보자. 귀납법을 어떻게 설정하는지, 재귀 호출을 추론할 때 귀납
-- 가설을 어떻게 쓰는지, 또 재귀 호출의 입력이 더 작다는 사실을 어떻게 증명하는지 확인한다.
-- 
-- Proof using.
-- (** We set up a proof by induction on [n] to obtain an induction hypothesis for
--     the recursive calls. The tactic [induction_wf], provided by the TLC library,
--     helps setting up well-founded inductions. Its usage is
--     [induction_wf IH: R x], where [R] denotes a well-founded relation, [x] is
--     the name of a variable, and [IH] is the name assigned to the induction
--     hypothesis. *)
-- 재귀 호출에 적용할 귀납 가설을 얻기 위해 [n]에 대한 귀납 증명을 시작한다. TLC 라이브러리의
-- [induction_wf] 전술로 정초 귀납법을 설정할 수 있다. 사용법은 [induction_wf IH: R x]다. [R]은
-- 정초 관계, [x]는 변수 이름이고, [IH]는 귀납 가설에 붙일 이름이다.
--   intros n. induction_wf IH: (downto 0) n.
-- (** Observe the induction hypothesis [IH]. By unfolding [downto] as in the next
--     step, we can see that this hypothesis asserts that, given the current
--     argument [n], the specification of [factorec] can be exploited for any [m]
--     such that [0 <= m < n]. *)
-- 귀납 가설 [IH]를 살펴보자. 다음 단계처럼 [downto]의 정의를 펼치면 이 가설의 의미가 드러난다.
-- 현재 인자가 [n]일 때 [0 <= m < n]인 모든 [m]에 대해 [factorec]의 명세를 사용할 수 있다.
--   unfold downto in IH. (* optional
-- 선택 사항
-- 
--     We may then begin the interactive verification proof. *)
-- 이제 대화형 검증 증명을 시작할 수 있다.
--   intros Hn. xwp.
-- (** We reason about the evaluation of the boolean condition [n <= 1]. *)
-- 불리언 조건 [n <= 1]이 어떻게 평가되는지 살펴본다.
--   xapp.
-- (** The result of the evaluation of [n <= 1] in the source program is described
--     by the boolean value [isTrue (n <= 1)], which appears in the [CODE] section
--     after [Ifval]. The operation [isTrue] is provided by the TLC library as a
--     conversion function from [Prop] to [bool]. The use of such a conversion
--     function (which leverages classical logic) greatly simplifies the process of
--     automatically performing substitutions after calls to [xapp].
-- 소스 프로그램에서 [n <= 1]을 평가한 결과는 불리언 값 [isTrue (n <= 1)]로 표현된다. 이 값은
-- [CODE] 부분의 [Ifval] 뒤에 나타난다. [isTrue]는 TLC 라이브러리가 제공하는 [Prop]에서 [bool]로의
-- 변환 함수다. 고전 논리를 이용하는 이 변환 덕분에 [xapp] 호출 후 치환을 자동으로 수행하는 과정이
-- 훨씬 단순해진다.
-- 
--     We next perform the case analysis on the test [n <= 1]. *)
-- 이제 조건 [n <= 1]이 참인지에 따라 경우를 나눈다.
--   xif.
-- (** Doing so gives two cases.
-- 두 가지 경우가 생긴다.
-- 
--     In the "then" branch, we can assume [n <= 1]. *)
-- “then” 분기에서는 [n <= 1]을 가정할 수 있다.
--   { intros C.
-- (** Here, the return value is [1]. *)
-- 이때 반환값은 [1]이다.
--     xval. xsimpl.
-- (** We check that [1 = facto n] when [n <= 1]. *)
-- [n <= 1]일 때 [1 = facto n]임을 확인한다.
--     rewrite facto_init. math. math. }
-- (** In the "else" branch, we can assume [n > 1]. *)
-- “else” 분기에서는 [n > 1]을 가정할 수 있다.
--   { intros C.
-- (** We reason about the evaluation of [n-1] *)
-- [n-1]의 평가를 다룬다.
--     xapp.
-- (** We reason about the recursive call, implicitly exploiting the induction
--     hypothesis [IH] with [n-1]. *)
-- 재귀 호출을 다룰 때 [n-1]에 대한 귀납 가설 [IH]를 암시적으로 사용한다.
--     xapp.
-- (** We justify that the recursive call is indeed made on a smaller argument than
--     the current one, that is, a nonnegative integer smaller than [n]. *)
-- 재귀 호출의 인자가 현재 인자보다 실제로 작음을 보인다. 선택한 순서 관계에 따르면 이 인자는 음이
-- 아닌 정수이고 [n]보다 작아야 한다.
--     { math. }
-- (** We justify that the recursive call is also made on a nonnegative argument,
--     as required by the specification. *)
-- 이어서 명세가 요구하는 대로 재귀 호출의 인자가 음이 아님을 보인다.
--     { math. }
-- (** We reason about the multiplication [n * facto(n-1)]. *)
-- 곱셈 [n * facto(n-1)]을 다룬다.
--     xapp.
-- (** We check that [n * facto (n-1)] matches [facto n]. *)
-- [n * facto (n-1)]이 [facto n]과 일치하는지 확인한다.
--     xsimpl. rewrite (@facto_step n). math. math. }
-- Qed.
-- 
-- (** This completes our first proof of a recursive function. Further on, we will
--     investigate a proof of an imperative implementation of a factorial function.
-- 이로써 재귀 함수에 대한 첫 증명을 마쳤다. 뒤에서는 팩토리얼의 명령형 구현도 검증해 본다.
--     *)
-- 
-- (* ================================================================= *)
-- (** ** A Recursive Function with State *)
-- ** 상태가 있는 재귀 함수
-- 
-- (** Let's now tackle a recursive function involving some mutable state. The
--     function [repeat_incr p m] makes, [m] times, a call to [incr p], where [m]
--     is assumed to be nonnegative.
-- 이제 가변 상태를 사용하는 재귀 함수를 살펴보자. [m]이 음이 아니라고 가정할 때, 함수
-- [repeat_incr p m]은 [incr p]를 [m]번 호출한다.
-- 
-- OCaml:
-- 
--     let rec repeat_incr p m =
--       if m > 0 then (
--         incr p;
--         repeat_incr p (m - 1)
--       )
-- *)
-- 
-- (** In the concrete syntax for programs, conditionals without an 'else' branch
--     are written [if t1 then t2 end]. The keyword [end] avoids ambiguities in
--     cases where this construct is followed by a semicolon. *)
-- 프로그램의 구체 문법에서는 ‘else’ 분기가 없는 조건문을 [if t1 then t2 end]로 쓴다. 이 구문 뒤에
-- 세미콜론이 올 때 [end]가 있으면 어디서 조건문이 끝나는지 분명하다.
-- 
-- Definition repeat_incr : val :=
--   <{ fix 'f 'p 'm =>
--        let 'b = 'm > 0 in
--        if 'b then
--          incr 'p;
--          let 'x = 'm - 1 in
--          'f 'p 'x
--        end }>.

def repeat_incr : Val := .fix "f" "p" <| .fn "m" <|
  bind "b" (binary .gt (variableTerm "m") (num 0)) <|
  .ite (variableTerm "b") (seq (call incr (variableTerm "p")) <|
    bind "x" (binary .sub (variableTerm "m") (num 1)) <|
    .app (.app (variableTerm "f") (variableTerm "p")) (variableTerm "x")) unit

-- 
-- (** The specification for [repeat_incr p] requires that the initial state
--     contains a reference [p] with some integer contents [n], that is, [p ~~> n].
--     Its postcondition asserts that the resulting state is [p ~~> (n+m)], which
--     is the result after incrementing, [m] times, the reference [p]. Observe that
--     this postcondition is only valid under the assumption that [m >= 0]. *)
-- [repeat_incr p]의 명세는 초기 상태에 어떤 정수 [n]을 담은 참조 [p]가 존재할 것을 요구한다. 이를
-- [p ~~> n]으로 쓴다. 사후조건은 최종 상태를 [p ~~> (n+m)]로 기술한다. 참조 [p]에 저장된 값을 [m]번
-- 증가시킨 결과다. 이 사후조건은 [m >= 0]이라는 가정 아래에서만 성립한다.
-- 
theorem triple_repeat_incr (m n : Int) (p : Nat) (hm : 0 ≤ m) :
    triple (call₂ repeat_incr (.loc p) (.int m)) (hsingle p (.int n))
      (fun _ => hsingle p (.int (n + m))) := by
  sorry

theorem triple_repeat_incr_nonnegative (p : Nat) (n m : Int) (hm : 0 ≤ m) :
    triple (call₂ repeat_incr (.loc p) (.int m)) (hsingle p (.int n))
      (fun _ => hsingle p (.int (n + m))) := triple_repeat_incr m n p hm

-- Lemma triple_repeat_incr : forall (m n:int) (p:loc),
--   m >= 0 ->
--   triple (repeat_incr p m)
--     (p ~~> n)
--     (fun _ => p ~~> (n + m)).
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (triple_repeat_incr)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (triple_repeat_incr)
-- 
--     Prove the specification of the function [repeat_incr], by following the
--     template of the proof of [triple_factorec'].
-- [triple_factorec']의 증명 방식을 따라 함수 [repeat_incr]의 명세를 증명하라.
-- 
--     Hint: begin the proof with [intros m. induction_wf IH: ...], without
--     introducing [n] or [p], otherwise the induction principle obtained is too
--     weak. *)
-- 힌트: [n]과 [p]를 도입하지 않은 채 [intros m. induction_wf IH: ...]로 증명을 시작하라. 두 변수를
-- 먼저 도입하면 귀납 원리가 너무 약해진다.
-- 
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** In the previous examples of recursive functions, the induction was always
--     performed on the first argument quantified in the specification. When the
--     decreasing argument is not the first one, additional manipulations are
--     required for re-generalizing into the goal the variables that may change
--     during the course of the induction. Here is an example illustrating how to
--     deal with such a situation. *)
-- 앞의 재귀 함수 예제에서는 항상 명세에서 첫 번째로 양화한 인자에 귀납법을 적용했다. 감소하는
-- 인자가 첫 번째가 아니면 귀납 과정에서 달라질 수 있는 변수들을 다시 증명 목표로 돌려 일반화하는
-- 과정이 필요하다. 다음 예제에서 그 방법을 살펴보자.
-- 
-- Lemma triple_repeat_incr' : forall (p:loc) (n m:int),
--   m >= 0 ->
--   triple (repeat_incr p m)
--     (p ~~> n)
--     (fun _ => p ~~> (n + m)).
-- Proof using.
-- (** First, we introduce all variables and hypotheses. *)
-- 먼저 모든 변수와 가설을 도입한다.
--   intros p n m Hm.
-- (** Next, we generalize variables and hypotheses that are not constant during
--     the recursion, using the TLC tactic [gen], which is similar to Rocq's tactics
--     [revert] and [dependent generalize]. *)
-- 다음으로 재귀 호출마다 달라질 수 있는 변수와 가설을 일반화한다. 여기서는 Rocq의 [revert],
-- [dependent generalize]와 비슷한 TLC 전술 [gen]을 사용한다.
--   gen n Hm.
-- (** Then, we set up the induction. *)
-- 그런 다음 귀납법을 설정한다.
--   induction_wf IH: (downto 0) m. unfold downto in IH.
-- (** Finally, we re-introduce the generalized hypotheses. *)
-- 마지막으로 일반화했던 가설들을 다시 도입한다.
--   intros.
-- (** The rest of the proof is exactly the same as before. *)
-- 나머지 증명은 앞에서와 완전히 같다.
-- Abort.
-- 
-- (* ================================================================= *)
-- (** ** Trying to Prove Incorrect Specifications *)
-- ** 잘못된 명세를 증명하려 하면
-- 
-- (** We established for [repeat_incr p m] a specification featuring the
--     hypothesis [m >= 0], but what if we had omitted this hypothesis? At which
--     step would we get stuck in the proof? What feedback would we get at that
--     point?
-- 앞서 [repeat_incr p m]의 명세에 [m >= 0]이라는 가정을 넣었다. 이 가정을 빼면 어떻게 될까? 증명은
-- 어느 단계에서 막히고, 그때 어떤 정보를 얻을 수 있을까?
-- 
--     Certainly, we expect the proof to get stuck if [m < 0]. Indeed, in this
--     case, the call to [repeat_incr p m] terminates immediately, so the final
--     state is [p ~~> n], like the initial state, and the final state does not
--     match the claimed postcondition [p ~~> (n + m)]. Let us investigate how the
--     proof of lemma [triple_repeat_incr] breaks. *)
-- [m < 0]이면 증명이 막힐 것으로 예상할 수 있다. 이때 [repeat_incr p m]은 즉시 종료하므로 최종
-- 상태는 초기 상태와 같은 [p ~~> n]이다. 명세의 사후조건 [p ~~> (n + m)]과 맞지 않는다. 실제로
-- [triple_repeat_incr]의 증명이 어디서 막히는지 살펴보자.
-- 
/-- 원문에서 음수인 반복 횟수의 반례를 살펴보는 증명 목표. -/
def triple_repeat_incr_incorrect : Prop :=
  ∀ (p : Nat) (n m : Int), triple (call₂ repeat_incr (.loc p) (.int m)) (hsingle p (.int n))
    (fun _ => hsingle p (.int (n + m)))

-- Lemma triple_repeat_incr_incorrect : forall (p:loc) (n m:int),
--   triple (repeat_incr p m)
--     (p ~~> n)
--     (fun _ => p ~~> (n + m)).
-- Proof using.
--   intros. gen n. induction_wf IH: (downto 0) m. unfold downto in IH.
--   intros. xwp. xapp. xif; intros C.
--   { (* In the 'then' branch: [m > 0] *)
-- ‘then’ 분기에서는 [m > 0]이다.
--     xapp. xapp. xapp. { math. } xsimpl. math. }
--   { (* In the 'else' branch: [m <= 0] *)
-- ‘else’ 분기에서는 [m <= 0]이다.
--     xval.
-- (** At this point, we are requested to justify that the current state [p ~~> n]
--     matches the postcondition [p ~~> (n + m)], which amounts to proving
--     [n = n + m]. *)
-- 여기서는 현재 상태 [p ~~> n]이 사후조건 [p ~~> (n + m)]에 들어맞음을 보여야 한다. 결국 증명할
-- 등식은 [n = n + m]이다.
--     xsimpl.
-- Abort.
-- 
-- (** When the specification includes the assumption [m >= 0], we can prove this
--     equality because the fact that we are in the else branch means that
--     [m <= 0], thus [m = 0]. However, without the assumption [m >= 0], the value
--     of [m] could very well be negative. In that case, the equality [n = n + m]
--     is unprovable. As users, the proof obligation [(m <= 0) -> (n = n + m)]
--     gives us a very strong hint that either the code or the specification is not
--     handling the case [m < 0] properly.
-- 명세에 [m >= 0]이라는 가정이 있으면 이 등식을 증명할 수 있다. ‘else’ 분기에 들어왔으므로
-- [m <= 0]이고, 두 조건을 합치면 [m = 0]이기 때문이다. 반면 [m >= 0]이라는 가정이 없으면 [m]이
-- 음수일 수도 있으므로 [n = n + m]을 증명할 수 없다. 이때 남은 증명 목표 [(m <= 0) -> (n = n + m)]는
-- 코드나 명세가 [m < 0]인 경우를 제대로 처리하지 않았다는 강한 단서다.
-- 
--     This concludes our example attempt at proving an incorrect specification. *)
-- 여기까지가 잘못된 명세를 증명하려 한 예다.
-- 
-- (** There exists a valid specification for [repeat_incr] that does not constrain
--     [m] but instead specifies that, regardless of the value of [m], the state
--     evolves from [p ~~> n] to [p ~~> (n + max 0 m)]. The corresponding proof
--     script exploits two characteristic properties of the function [max]. *)
-- [m]에 제약을 두지 않고도 성립하는 [repeat_incr]의 명세가 있다. [m]의 값에 관계없이 상태가
-- [p ~~> n]에서 [p ~~> (n + max 0 m)]로 바뀐다고 명시하면 된다. 이 명세의 증명에는 [max]를
-- 특징짓는 두 성질을 이용한다.
-- 
theorem max_l (n m : Int) (h : m ≤ n) : max n m = n := by omega

theorem max_r (n m : Int) (h : n ≤ m) : max n m = m := by omega

-- Lemma max_l : forall n m,
--   n >= m ->
--   max n m = n.
-- Proof using. intros. unfold max. case_if; math. Qed.
-- 
-- Lemma max_r : forall n m,
--   n <= m ->
--   max n m = m.
-- Proof using. intros. unfold max. case_if; math. Qed.
-- 
theorem triple_repeat_incr' (p : Nat) (n m : Int) :
    triple (call₂ repeat_incr (.loc p) (.int m)) (hsingle p (.int n))
      (fun _ => hsingle p (.int (n + max 0 m))) := by
  sorry

-- (** Here is the most general specification for the function [repeat_incr]. *)
-- 다음은 함수 [repeat_incr]의 가장 일반적인 명세다.
-- 
-- (** **** Exercise: 2 stars, standard, optional (triple_repeat_incr')
-- **** 연습문제: 별 2개, 표준, 선택 (triple_repeat_incr')
-- 
--     Prove the general specification for the function [repeat_incr], covering
--     also the case [m < 0]. *)
-- [m < 0]인 경우까지 포함하는 함수 [repeat_incr]의 일반 명세를 증명하라.
-- 
-- Lemma triple_repeat_incr' : forall (p:loc) (n m:int),
--   triple (repeat_incr p m)
--     (p ~~> n)
--     (fun _ => p ~~> (n + max 0 m)).
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** A Recursive Function Involving two References *)
-- ** 두 참조 셀을 사용하는 재귀 함수
-- 
-- (** Consider the function [step_transfer p q], which repeatedly increments a
--     reference [p] and decrements a reference [q], as long as the contents of [q]
--     is positive.
-- 함수 [step_transfer p q]는 [q]에 저장된 값이 양수인 동안 참조 셀 [p]의 값을 1씩 늘리고 [q]의
-- 값을 1씩 줄인다.
-- 
-- OCaml:
-- 
--     let rec step_transfer p q =
--       if !q > 0 then (
--         incr p;
--         decr q;
--         step_transfer p q
--       )
-- *)
-- 
-- Definition step_transfer :=
--   <{ fix 'f 'p 'q =>
--        let 'm = !'q in
--        let 'b = 'm > 0 in
--        if 'b then
--          incr 'p;
--          decr 'q;
--          'f 'p 'q
--        end }>.

def step_transfer (decr : Val) : Val := .fix "f" "p" <| .fn "q" <|
  bind "m" (get (variableTerm "q")) <|
  bind "b" (binary .gt (variableTerm "m") (num 0)) <|
  .ite (variableTerm "b") (seq (call incr (variableTerm "p")) <| seq (call decr (variableTerm "q")) <|
    .app (.app (variableTerm "f") (variableTerm "p")) (variableTerm "q")) unit

-- 
-- (** The specification of [step_transfer] is essentially the same as that of the
--     function [transfer] presented previously, the only difference being that we
--     now assume the contents of [q] to be nonnegative. *)
-- [step_transfer]의 명세는 앞서 살펴본 [transfer]의 명세와 거의 같다. 다만 이번에는 [q]에 저장된
-- 값이 음이 아니라고 가정한다.
-- 
def decr : Val := .fn "p" <|
  bind "n" (get (variableTerm "p")) <|
  bind "m" (binary .sub (variableTerm "n") (num 1)) <|
  setCell (variableTerm "p") (variableTerm "m")

theorem triple_step_transfer (p q : Nat) (n m : Int) (hm : 0 ≤ m) :
    triple (call₂ (step_transfer decr) (.loc p) (.loc q))
      (hstar (hsingle p (.int n)) (hsingle q (.int m)))
      (fun _ => hstar (hsingle p (.int (n + m))) (hsingle q (.int 0))) := by
  sorry

-- Lemma triple_step_transfer : forall p q n m,
--   m >= 0 ->
--   triple (step_transfer p q)
--     (p ~~> n \* q ~~> m)
--     (fun _ => p ~~> (n + m) \* q ~~> 0).
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (triple_step_transfer)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (triple_step_transfer)
-- 
--     Verify the function [step_transfer]. Hint: to set up the induction, follow
--     the pattern from [triple_repeat_incr']. *)
-- 함수 [step_transfer]를 검증하라. 힌트: [triple_repeat_incr']에서처럼 귀납법을 설정하라.
-- 
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Computing Factorial using State *)
-- ** 상태를 이용한 팩토리얼 계산
-- 
-- (** To conclude this chapter, consider a function that computes factorial using
--     mutable state. *)
-- 이 장의 마지막 예제로 가변 상태를 이용해 팩토리얼을 계산하는 함수를 살펴보자.
-- 
-- (** A standard OCaml implementation would be:
-- 일반적인 OCaml 구현은 다음과 같다.
-- 
-- OCaml:
-- 
--     let factoimp n =
--       let r = ref 1 in
--       for i = 1 to n do
--         r := !r * (i+1);
--       done;
--       !r
-- 
--     Rather than explaining how to handle for loops at this stage, let us instead
--     encode the loop using an auxiliary recursive function. *)
-- 여기서 for 반복문의 처리 방법까지 설명하는 대신, 보조 재귀 함수로 반복문을 표현해 보자.
-- 
-- (** The auxiliary function [factoimp_aux r i n] performs the operations of the
--     above for-loop starting at loop index [i], until reaching [n]. The main
--     function [factoimp n] computes the factorial of [n] in a fresh reference
--     cell named [r]. Then, it returns the contents of [r].
-- 보조 함수 [factoimp_aux r i n]은 반복 인덱스 [i]에서 시작해 [n]에 이를 때까지 위 for 반복문의
-- 연산을 수행한다. 주 함수 [factoimp n]은 새로 할당한 참조 셀 [r]에 [n]의 팩토리얼을 계산해 저장한
-- 뒤 [r]의 값을 반환한다.
-- 
-- OCaml:
-- 
--     let rec factoimp_aux r i n =
--       if i < n then (
--         r := !r * (i+1);
--         factoimp_aux r (i+1) n
--       )
-- 
--     let factoimp n =
--       let r = ref 1 in
--       factoimp_aux r 1 n;
--       !r
-- *)
-- 
-- Definition factoimp_aux : val :=
--   <{ fix 'f 'r 'i 'n =>
--        let 'b = 'i < 'n in
--        if 'b then
--          let 'j = 'i + 1 in
--          let 's = !'r in
--          let 'p = 's * 'j in
--          'r := 'p;
--          'f 'r 'j 'n
--        end }>.

private def factoimpBody : Term :=
  bind "b" (binary .lt (variableTerm "i") (variableTerm "n")) <|
  .ite (variableTerm "b")
    (bind "j" (binary .add (variableTerm "i") (num 1)) <|
     bind "s" (get (variableTerm "r")) <|
     bind "p" (binary .mul (variableTerm "s") (variableTerm "j")) <|
     seq (setCell (variableTerm "r") (variableTerm "p")) <|
     .app (.app (.app (variableTerm "f") (variableTerm "r")) (variableTerm "j")) (variableTerm "n"))
    unit

def factoimp_aux : Val := .fix "f" "r" (.fn "i" (.fn "n" factoimpBody))

-- 
-- Definition factoimp : val :=
--   <{ fun 'n =>
--        let 'r = ref 1 in
--        factoimp_aux 'r 1 'n;
--        let 'm = !'r in
--        free 'r;
--        'm }>.

def factoimp : Val := .fn "n" <|
  bind "r" (unary .alloc (num 1)) <|
  seq (.app (.app (call factoimp_aux (variableTerm "r")) (num 1)) (variableTerm "n")) <|
  bind "m" (get (variableTerm "r")) <|
  seq (unary .free (variableTerm "r")) (variableTerm "m")

-- 
-- (** **** Exercise: 3 stars, standard, especially useful (triple_factoimp_aux)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (triple_factoimp_aux)
-- 
--     Verify the function [triple_factoimp_aux]. Hint: the set up of the induction
--     is provided. Use [facto_succ] in the proof. *)
-- [triple_factoimp_aux]를 증명해 보조 함수를 검증하라. 힌트: 귀납법을 설정하는 부분은 주어져 있다.
-- 증명에서 [facto_succ]를 사용하라.
-- 
theorem triple_factoimp_aux (p : Nat) (i n : Int) (lo : 0 ≤ i) (hi : i ≤ n) :
    triple (call₃ factoimp_aux (.loc p) (.int i) (.int n)) (hsingle p (.int (facto i)))
      (fun _ => hsingle p (.int (facto n))) := by
  sorry

-- Lemma triple_factoimp_aux : forall (r:loc) (i n:int),
--   0 <= i <= n ->
--   triple (factoimp_aux r i n)
--     (r ~~> facto i)
--     (fun _ => r ~~> facto n).
-- Proof using.
--   introv. induction_wf IH: (upto n) i. introv Hn.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, especially useful (triple_factoimp)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (triple_factoimp)
-- 
--     Now verify the function [factoimp]. Hint: use [xapp triple_factoimp_aux] to
--     reason about the call to the auxiliary function [factoimp_aux]. Use
--     [facto_init]. For simplicity, we assume [n >= 1] instead of [n >= 0]. In the
--     optional material section further on, we explain how to generalize the proof
--     to handle the case [n = 0] *)
-- 이제 함수 [factoimp]를 검증하라. 힌트: 보조 함수 [factoimp_aux]의 호출을 다룰 때는
-- [xapp triple_factoimp_aux]를 사용하라. [facto_init]도 이용하라. 단순하게 하기 위해 여기서는
-- [n >= 0] 대신 [n >= 1]을 가정한다. 뒤의 선택 학습 부분에서 [n = 0]까지 다루도록 증명을
-- 일반화하는 방법을 설명한다.
-- 
theorem triple_factoimp (n : Int) (hn : 1 ≤ n) : triple (call factoimp (num n)) hempty
    (fun r => hpure (r = .int (facto n))) := by
  sorry

-- Lemma triple_factoimp : forall n,
--   n >= 1 ->
--   triple (factoimp n)
--     \[]
--     (fun r => \[r = facto n]).
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Summary *)
-- * 요약
-- 
-- (** This chapter introduced the following notions:
-- 이 장에서는 다음 개념을 살펴보았다.
-- 
--     - "Heap predicates", which are used to describe memory states in Separation
--       Logic.
-- - ‘힙 술어’는 분리 논리에서 메모리 상태를 기술한다.
--     - "Specification triples" of the form [triple t H Q], which relate a term
--       [t], a precondition [H], and a postcondition [Q].
-- - ‘명세 트리플’은 [triple t H Q] 형태로, 항 [t]와 사전조건 [H], 사후조건 [Q] 사이의 관계를
-- 나타낸다.
--     - "Verification triples", of the form [PRE H CODE F POST Q], are triples of
--       a specific form, produced by the framework.
-- - ‘검증 트리플’은 프레임워크가 생성하는 [PRE H CODE F POST Q] 형태의 트리플이다.
--     - "Entailments", of the form [H ==> H'] or [Q ===> Q'], which assert that
--       one pre- or post-condition is weaker than another one.
-- - ‘함의’는 [H ==> H'] 또는 [Q ===> Q'] 형태로, 한 사전조건이나 사후조건이 다른 조건보다 약하다는
-- 사실을 나타낸다.
--     - Custom proof tactics, called "x-tactics", which are specialized tactics
--       for discharging these proof obligations.
-- - ‘x-전술’은 이러한 증명 목표를 해결하기 위해 만든 전용 전술이다.
-- 
--     Several specific heap predicates for describing memory states were presented
--     in this introductory chapter. They include:
-- 이 장에서는 메모리 상태를 기술하는 구체적인 힙 술어도 몇 가지 소개했다.
-- 
--     - [p ~~> n], which describes a memory cell at location [p] with contents
--       [n],
-- - [p ~~> n]은 위치 [p]에 값 [n]이 저장된 메모리 셀을 나타낸다.
--     - [\[]], which describes an empty state,
-- - [\[]]는 빈 상태를 나타낸다.
--     - [\[P]], which also describes an empty state and moreover asserts that the
--       proposition [P] is true,
-- - [\[P]]도 빈 상태를 나타내며, 명제 [P]가 참임을 함께 명시한다.
--     - [H1 \* H2], which describes a state made of two disjoint parts, one
--       satisfying [H1] and another satisfying [H2],
-- - [H1 \* H2]는 서로 겹치지 않는 두 부분으로 이루어진 상태를 나타낸다. 한쪽은 [H1]을, 다른 쪽은
-- [H2]를 만족한다.
--     - [\exists x, H], which is used to quantify variables in postconditions.
-- - [\exists x, H]는 사후조건에서 변수를 존재 양화할 때 쓴다.
-- 
--     All these heap predicates have type [hprop], which describes predicates over
--     memory states. A memory state has type [heap], thus [hprop] is defined as
--     [heap->Prop].
-- 이 힙 술어들은 모두 메모리 상태에 대한 술어의 타입인 [hprop]을 갖는다. 메모리 상태의 타입이
-- [heap]이므로 [hprop]은 [heap->Prop]로 정의된다.
-- 
--     The verification of practical programs is carried out using x-tactics,
--     identified by the leading "x" letter in their name. These tactics include:
-- 실제 프로그램을 검증할 때는 이름이 “x”로 시작하는 x-전술을 사용한다. 여기서 사용한 전술은 다음과
-- 같다.
-- 
--     - [xwp] to begin a proof,
-- - [xwp]로 증명을 시작한다.
--     - [xapp] to reason about an application,
-- - [xapp]로 함수 적용을 다룬다.
--     - [xval] to reason about a return value,
-- - [xval]로 반환값을 다룬다.
--     - [xif] to reason about a conditional,
-- - [xif]로 조건문을 다룬다.
--     - [xsimpl] to simplify or prove entailments ([H ==> H'] and [Q ===> Q']).
-- - [xsimpl]로 함의식([H ==> H']와 [Q ===> Q'])을 단순화하거나 증명한다.
-- 
--     In addition to x-tactics, the proof scripts exploit standard Rocq tactics, as
--     well as tactics from the TLC library, which provides a bunch of useful,
--     general purpose tactics. In this chapter, we used a few TLC tactics:
-- 증명 스크립트에서는 x-전술 외에 표준 Rocq 전술과 TLC 라이브러리의 전술도 사용한다. TLC는 여러
-- 상황에서 쓸 수 있는 범용 전술을 제공한다. 이 장에서는 다음 세 가지를 사용했다.
-- 
--     - [math], which is a variant of [lia] for proving mathematical goals,
-- - [math]는 산술 목표를 증명하는 [lia]의 변형이다.
--     - [induction_wf], which sets up proofs by well-founded induction,
-- - [induction_wf]는 정초 귀납법으로 증명을 시작할 때 쓴다.
--     - [gen], for generalizing variables for inductions. *)
-- - [gen]은 귀납법을 적용하기 위해 변수를 일반화한다.
-- 
-- (* ################################################################# *)
-- (** * Optional Material *)
-- * 선택 학습
-- 
-- (** The function [factoimp n] correctly computes the factorial of [n] not just
--     when [n >= 1], but also when [n = 0]. Yet, the argument for justifying this
--     fact is not entirely straightforward. A naive approach would be to develop a
--     separate proof that [factoimp 0] returns [1]. Such a separate proof would
--     look as follows. *)
-- [factoimp n]은 [n >= 1]일 때뿐 아니라 [n = 0]일 때도 [n]의 팩토리얼을 올바르게 계산한다. 다만 이
-- 사실을 증명하는 과정은 그리 간단하지 않다. 가장 직접적인 방법은 [factoimp 0]이 [1]을 반환한다는
-- 사실을 따로 증명하는 것이다. 그렇게 하면 다음과 같은 증명이 나온다.
-- 
private theorem applyComputed {s : State} {f : Term} {a : Val} {x : String} {t : Term} {Q : Post}
    (nf : ∀ v, f ≠ .val v)
    (fnEval : Eval s f (fun r h => r = .fn x t ∧ h = s)) (body : Eval s (subst x a t) Q) :
    Eval s (.app f (.val a)) Q := by
  apply Eval.appLeft nf fnEval
  rintro r h ⟨hr, hh⟩
  subst r
  subst h
  exact Eval.appFn body

theorem triple_factoimp_aux_zero (p : Nat) (i n : Int) (hi : i = 1) (hn : n = 0) :
    triple (call₃ factoimp_aux (.loc p) (.int i) (.int n)) (hsingle p (.int (facto i)))
      (fun _ => hsingle p (.int (facto n))) := by
  subst i
  subst n
  intro s hs
  let afterR := subst "r" (.loc p) (subst "f" factoimp_aux factoimpBody)
  let afterI := subst "i" (.int 1) afterR
  refine applyComputed (x := "n") (t := afterI) (fun _ h => by cases h) ?_ ?_
  · refine applyComputed (x := "i") (t := .fn "n" afterR) (fun _ h => by cases h) ?_ ?_
    · exact Eval.appFix (Eval.fn ⟨rfl, rfl⟩)
    · exact Eval.fn ⟨rfl, rfl⟩
  · apply Eval.letE (R := fun b h => b = .bool false ∧ h = s)
    · exact Eval.lt ⟨rfl, rfl⟩
    · rintro b h ⟨hb, hh⟩
      subst b
      subst h
      apply Eval.ite
      apply Eval.val
      rw [facto_init 0 (by decide) (by decide)]
      simpa only [facto_init 1 (by decide) (by decide)] using hs

-- Lemma triple_factoimp_aux_zero : forall (r:loc) (i n:int),
--   i = 1 ->
--   n = 0 ->
--   triple (factoimp_aux r i n)
--     (r ~~> facto i)
--     (fun _ => r ~~> facto n).
-- Proof using.
--   introv. introv Hi Hn.
--   xwp. xapp. xif; intros C.
-- (** Case [i >= n] cannot happen *)
-- [i >= n]인 경우는 발생할 수 없다.
--   { false. math. }
-- (** Case [i < n] holds because [facto 0 = facto 1] *)
-- [facto 0 = facto 1]이므로 [i < n]인 경우가 성립한다.
--   { xval. xsimpl. subst.
--     rewrite facto_init; [|math].
--     rewrite facto_init; [|math]. auto. }
-- Qed.
-- 
theorem triple_factoimp_zero (n : Int) (hn : n = 0) : triple (call factoimp (num n)) hempty
    (fun r => hpure (r = .int (facto n))) := by
  subst n
  intro s hs
  change s = Heap.empty at hs
  subst s
  apply Eval.appFn
  apply Eval.letE (R := fun r h => ∃ p, r = .loc p ∧ h = Heap.single p (.int 1))
  · exact Eval.alloc (fun p _ => ⟨p, rfl, rfl⟩)
  · rintro _ _ ⟨p, rfl, rfl⟩
    apply Eval.seq (R := fun _ => hsingle p (.int (facto 0)))
    · exact triple_factoimp_aux_zero p 1 0 rfl rfl _ (by simp [hsingle, facto_init 1 (by decide) (by decide)])
    · intro _ h hh
      change h = Heap.single p (.int (facto 0)) at hh
      subst h
      apply Eval.letE (R := fun r k => r = .int (facto 0) ∧ k = Heap.single p (.int (facto 0)))
      · exact Eval.get (by simp [Heap.single, Heap.write]) ⟨rfl, rfl⟩
      · rintro _ _ ⟨rfl, rfl⟩
        exact Eval.seq (triple_free p (.int (facto 0)) _ rfl)
          (fun _ _ empty => Eval.val ⟨empty, rfl⟩)

-- Lemma triple_factoimp_zero : forall n,
--   n = 0 ->
--   triple (factoimp n)
--     \[]
--     (fun r => \[r = facto n]).
-- Proof using.
--   introv Hn. xwp. xapp. intros r.
-- (** Here we invoke the specification of [factoimp_aux] specialized for the case
--     [n = 0]. *)
-- 여기서는 [n = 0]인 경우에 맞춰 특수화한 [factoimp_aux]의 명세를 사용한다.
--   xapp triple_factoimp_aux_zero. { math. } { math. }
--   { rewrite* facto_init. { math. } }
--   xapp. xapp. xval. xsimpl. auto.
-- Qed.
-- 
-- (** What we have done here is to go twice over the whole code, once to verify
--     correctness in the case [n >= 1], and once for the case [n = 0]. Going twice
--     over the same piece of code is, in general, bad practice. Indeed, the
--     resulting script involves a fair amount of duplication. Fortunately, in most
--     situations it is possible to verify code in a single pass. In the present
--     example, it suffices to consider as precondition the disjunction of the two
--     possible cases: either [i = 1 /\ n = 0] or [0 <= i <= n]. *)
-- 지금까지는 코드 전체를 두 번 살펴보았다. 한 번은 [n >= 1]인 경우를, 한 번은 [n = 0]인 경우를
-- 검증했다. 같은 코드를 두 번 검증하는 방식은 일반적으로 바람직하지 않다. 증명 스크립트가 상당
-- 부분 중복되기 때문이다. 다행히 대부분은 한 번만 살펴보고도 코드를 검증할 수 있다. 이 예에서는 두
-- 경우의 논리합, 즉 [i = 1 /\ n = 0]이거나 [0 <= i <= n]이라는 조건을 사전조건으로 삼으면 된다.
-- 
-- (** **** Exercise: 4 stars, standard, especially useful (triple_factoimp_aux')
-- **** 연습문제: 별 4개, 표준, 특히 유용 (triple_factoimp_aux')
-- 
--     Refine the proof of [triple_factoimp_aux] for a relaxed precondition
--     accounting also for the case [n = 0]. Hint: use [destruct Hn as [(?&?)|?]]
--     to perform the case analyses. *)
-- [n = 0]인 경우까지 포함하도록 사전조건을 완화하고 [triple_factoimp_aux]의 증명을 고쳐라. 힌트:
-- [destruct Hn as [(?&?)|?]]로 경우를 나누어라.
-- 
theorem triple_factoimp_aux' (p : Nat) (i n : Int) (h : i = 1 ∧ n = 0 ∨ 0 ≤ i ∧ i ≤ n) :
    triple (call₃ factoimp_aux (.loc p) (.int i) (.int n)) (hsingle p (.int (facto i)))
      (fun _ => hsingle p (.int (facto n))) := by
  sorry

-- Lemma triple_factoimp_aux' : forall (r:loc) (i n:int),
--   (i = 1 /\ n = 0) \/ (0 <= i <= n) ->
--   triple (factoimp_aux r i n)
--     (r ~~> facto i)
--     (fun _ => r ~~> facto n).
-- Proof using.
--   introv. induction_wf IH: (upto n) i. introv Hn.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** **** Exercise: 4 stars, standard, especially useful (triple_factoimp')
-- **** 연습문제: 별 4개, 표준, 특히 유용 (triple_factoimp')
-- 
--     Refine the proof of [triple_factoimp] for a relaxed precondition accounting
--     also for the case [n = 0]. Hint: use the tactic [destruct (classic (n = 0))]
--     to perform a case analysis on whether [n] is zero; but make sure to perform
--     the case analysis as late in the proof as possible, in order to avoid
--     duplication. *)
-- [n = 0]인 경우까지 포함하도록 사전조건을 완화하고 [triple_factoimp]의 증명을 고쳐라. 힌트:
-- [destruct (classic (n = 0))] 전술로 [n]이 0인지에 따라 경우를 나눌 수 있다. 증명 단계가 중복되지
-- 않도록 가능한 한 뒤에서 나누어라.
-- 
theorem triple_factoimp' (n : Int) (hn : 0 ≤ n) : triple (call factoimp (num n)) hempty
    (fun r => hpure (r = .int (facto n))) := by
  sorry

-- Lemma triple_factoimp' : forall n,
--   n >= 0 ->
--   triple (factoimp n)
--     \[]
--     (fun r => \[r = facto n]).
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (* ################################################################# *)
-- (** * Historical Notes *)
-- * 역사적 배경
-- 
-- (** The key ideas of Separation Logic were devised by John Reynolds, inspired in
--     part by older work by [Burstall 1972] (in Bib.v). Reynolds presented his ideas in
--     lectures given in the fall of 1999. The proposed rules turned out to be
--     unsound, but [Ishtiaq and O'Hearn 2001] (in Bib.v) noticed a strong relationship
--     with the logic of bunched implications by [O'Hearn and Pym 1999] (in Bib.v),
--     leading to ideas on how to set up a sound program logic. Soon afterwards,
--     the seminal publications on Separation Logic appeared at the CSL workshop
--     [O'Hearn, Reynolds, and Yang 2001] (in Bib.v) and at the LICS conference
--     [Reynolds 2002] (in Bib.v).
-- 분리 논리의 핵심 아이디어를 고안한 사람은 John Reynolds다. 그는 Burstall의 선행 연구
-- [Burstall 1972] (Bib.v 참고) 등에서 영감을 받아 1999년 가을 강의에서 자신의 아이디어를 발표했다.
-- 당시 제안한 규칙은 건전하지 않은 것으로 드러났다. 이후 Ishtiaq과 O'Hearn은
-- [Ishtiaq and O'Hearn 2001] (Bib.v 참고)에서 이 규칙과 [O'Hearn and Pym 1999] (Bib.v 참고)의 묶음
-- 함의 논리(logic of bunched implications) 사이에 밀접한 관련이 있음을 발견했다. 여기서 건전한
-- 프로그램 논리를 구성할 실마리가 나왔다. 얼마 뒤 CSL 워크숍의 [O'Hearn, Reynolds, and Yang 2001]
-- (Bib.v 참고)과 LICS 학회의 [Reynolds 2002] (Bib.v 참고)에서 분리 논리의 토대를 놓은 논문들이
-- 발표되었다.
-- 
--     The Separation Logic specifications and proof scripts using x-tactics
--     presented in this file are directly adapted from the CFML tool (2010-2023),
--     developed mainly by Arthur Charguéraud. The notations for Separation Logic
--     predicates are directly inspired from those introduced in the Ynot project
--     [Chlipala et al 2009] (in Bib.v). See chapter [Bib] for references. *)
-- 이 파일의 분리 논리 명세와 x-전술 증명 스크립트는 Arthur Charguéraud가 주로 개발한 CFML
-- 도구(2010~2023)에서 직접 가져와 교재에 맞게 고쳤다. 분리 논리 술어의 표기법은 Ynot 프로젝트에서
-- 도입한 표기 [Chlipala et al 2009] (Bib.v 참고)에서 직접 영감을 받았다. 참고문헌은 [Bib] 장에
-- 있다.
-- 
-- (* 2026-08-24 10:09 *)

end SLF.Basic
