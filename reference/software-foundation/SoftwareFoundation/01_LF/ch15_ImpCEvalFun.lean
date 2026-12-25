import SoftwareFoundation.«01_LF».ch13_Imp

/-!
# Imp의 평가 함수

`Imp` 장에서는 Imp의 평가를 함수로 정의하려는 단순한 시도가 어디서 막히는지 살펴보았다. 그때는 평가를 함수 대신
관계로 정의해 문제를 해결했다. 이 선택 장에서는 함수로 정의하는 접근법을 어떻게 살릴 수 있는지 살펴본다.
-/

namespace LF.ImpCEvalFun

open LF.Imp

/-!
## 동작하지 않는 평가기

처음 시도한 명령 평가 함수는 다음과 같다. `while`의 경우에는 상태를 그대로 반환하는 잘못된 값을 임시로 넣었다.
여기서는 이 함수에 이름을 하나 더 붙인다.
-/

abbrev cevalStep1 := cevalFunNoWhile

/-!
`Imp` 장에서 언급했듯이 ML이나 Haskell 같은 전통적인 함수형 언어에서는 while의 경우를 다음과 같이 작성할 수
있다.

```
  | .whileDo b p => if beval st b then cevalStep1 st (.seq p (.whileDo b p)) else st
```

Lean은 이런 정의를 받아들이지 않고 "fail to show termination"이라는 오류를 낸다. Lean은 먼저 모든 재귀 호출이
원래 인수의 일부를 받는 구조적 재귀인지 살핀다. 그런데 여기서 재귀 호출의 인수 `.seq p (.whileDo b p)`는 원래
명령보다 오히려 크다. 그다음 감소하는 다른 양을 찾아보지만 이 역시 실패한다. `termination_by`로 직접 척도를
지정해도 소용없다. 수정한 `cevalStep1`을 `Imp`의 `loop` 프로그램에 적용하면 영원히 종료하지 않으므로 그런 척도가
존재하지 않기 때문이다.

Lean은 함수형 프로그래밍 언어이면서 일관된 논리 체계이므로 종료하지 않을 수 있는 함수를 논리 안에 들일 수 없다.
다음은 종료하지 않는 재귀 함수를 허용할 때 무엇이 잘못되는지 보여 주는 유효하지 않은(!) Lean 프로그램이다.

```
theorem loopFalse (n : Nat) : False := loopFalse n
```

이렇게 하면 `False` 같은 명제도 증명할 수 있다. 예를 들어 `loopFalse 0`이 `False`의 증명이 되어 Lean 논리의
일관성이 무너진다.

따라서 모든 입력에서 종료하지는 않는 완전한 버전의 `cevalStep1`은 평범한 Lean 정의로 작성할 수 없다. 한 가지
장치를 더 써야 한다.

## 단계 인덱스를 사용하는 평가기

필요한 장치는 평가 함수에 얼마나 오래 실행할지 알려 주는 매개변수를 하나 더 주는 것이다. 비유하자면 평가기에
일정량의 ‘연료’를 넣고, 정상적으로 종료하거나 연료가 바닥날 때까지 실행한다. 연료가 다 떨어지면 평가를 멈추고 빈
메모리를 최종 결과로 반환한다. 그 대신 연료가 떨어진 시점의 상태를 반환해도 된다. 어느 쪽도 올바른 결과가
아니므로 여기서는 큰 차이가 없다.

아래의 모든 재귀 호출은 `fuel + 1`을 받았을 때 `fuel`을 넘긴다. 따라서 연료에 대한 구조적 재귀가 되어 Lean이
정의를 바로 받아들인다.
-/

def cevalStep2 (st : State) (c : Com) : Nat → State
  | 0 => emptyState
  | fuel + 1 =>
    match c with
    | .skip => st
    | .assign x a => update st x (aeval st a)
    | .seq p q => cevalStep2 (cevalStep2 st p fuel) q fuel
    | .ite b p q => cevalStep2 st (if beval st b then p else q) fuel
    | .whileDo b p =>
      if beval st b then cevalStep2 (cevalStep2 st p fuel) (.whileDo b p) fuel else st

/-!
참고: 인덱스 `fuel`이 ‘평가 단계 수’를 센다고 생각하기 쉽지만 자세히 보면 그렇지 않다. 예를 들어 순차 실행
규칙에서는 두 재귀 호출에 같은 `fuel`을 넘긴다. 아래 연습문제의 `cevalStep_complete`를 증명할 때 `fuel`이 정확히
어떻게 쓰이는지 아는 것이 중요하다.

이 평가기는 결과만 보고는 프로그램이 정상적으로 종료했는지 아니면 연료가 떨어졌는지 구분할 수 없다는 단점이
있다. 예를 들어 프로그램 `loop`는 절대 종료하지 않는데도 답이 나온다.
-/

#eval cevalStep2 emptyState loop 100 X
-- ==> 0

/-!
다음 버전은 `State` 대신 `Option State`를 반환해 정상 종료와 비정상 종료를 구별한다.
-/

def cevalStep3 (st : State) (c : Com) : Nat → Option State
  | 0 => none
  | fuel + 1 =>
    match c with
    | .skip => some st
    | .assign x a => some (update st x (aeval st a))
    | .seq p q =>
      match cevalStep3 st p fuel with
      | some mid => cevalStep3 mid q fuel
      | none => none
    | .ite b p q => cevalStep3 st (if beval st b then p else q) fuel
    | .whileDo b p =>
      if beval st b then
        match cevalStep3 st p fuel with
        | some mid => cevalStep3 mid (.whileDo b p) fuel
        | none => none
      else some st

/-!
선택적 상태에 대해 패턴 매칭을 반복하는 부분을 숨기면 이 버전을 읽기 쉽게 만들 수 있다. 라이브러리 함수
`Option.bind`가 바로 그런 일을 한다. `o.bind f`는 `o`가 `none`이면 `none`이고, `o`가 `some x`이면 `f x`다.
-/

example (f : State → Option State) : (none : Option State).bind f = none := rfl
example (st : State) (f : State → Option State) : (some st).bind f = f st := rfl

def cevalStep (st : State) (c : Com) : Nat → Option State
  | 0 => none
  | fuel + 1 =>
    match c with
    | .skip => some st
    | .assign x a => some (update st x (aeval st a))
    | .seq p q => (cevalStep st p fuel).bind (fun mid => cevalStep mid q fuel)
    | .ite b p q => if beval st b then cevalStep st p fuel else cevalStep st q fuel
    | .whileDo b p =>
      if beval st b then (cevalStep st p fuel).bind (fun mid => cevalStep mid (.whileDo b p) fuel)
      else some st

/-!
(Lean의 `do` 표기로도 같은 내용을 쓸 수 있다. `do let mid ← cevalStep st p fuel; cevalStep mid q fuel`은
`.seq`의 우변과 뜻이 같다.)
-/

example (st : State) (p q : Com) (fuel : Nat) : cevalStep st (.seq p q) (fuel + 1) =
    (do let mid ← cevalStep st p fuel; cevalStep mid q fuel) := rfl

/-!
평가기를 시험하기 위해 연료를 넉넉히 주고 프로그램을 실행한 뒤 `X`, `Y`, `Z`의 최종 값을 살펴보자.
-/

def testCeval (st : State) (c : Com) : Option (Nat × Nat × Nat) :=
  (cevalStep st c 500).map fun out => (out X, out Y, out Z)

example : testCeval emptyState (.seq (.assign X (.num 2))
    (.ite (.le (.id X) (.num 1)) (.assign Y (.num 3)) (.assign Z (.num 4)))) = some (2,0,4) := rfl

#eval testCeval (update emptyState X 5) factorial
-- ==> some (5, 120, 0)

#eval testCeval emptyState loop
-- ==> none

/-!
#### 연습문제: 별 1개, 표준, 선택 (pupToN)

`1`부터 `X`까지 양 끝을 포함한 수의 합 `1 + 2 + ... + X`를 변수 `Y`에 저장하는 Imp 프로그램을 작성한다. `Imp`
장의 `pupToN`과 같은 프로그램이므로 정의는 그곳에 작성한다. 바로 뒤의 테스트를 만족하는지 확인한다.
-/

example : testCeval (update emptyState X 5) LF.Imp.pupToN = some (0,15,0) := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (peven)

`X`가 짝수면 `Z`에 `0`을, 아니면 `1`을 저장하는 Imp 프로그램을 작성한다. `testCeval`로 프로그램을 시험한다.
-/

def peven : Com := by sorry

/-!
## 관계로 정의한 평가와 단계 인덱스로 정의한 평가

산술식과 불리언 식 때처럼 평가에 대한 두 정의가 결국 같은 것을 나타내기를 기대할 수 있다. 이 절에서는 실제로
그렇다는 것을 보인다.

먼저 단계 인덱스 평가기가 상태를 반환하면 관계로 정의한 평가도 같은 결과를 낸다. 명령과 두 상태를 일반화한 채
연료에 대한 귀납법을 쓰고, 이어서 명령의 형태를 경우 분석한다. `cases he : e with`는 `e`의 값에 따라 경우를
나누면서 그 결과를 등식 `he`로 남긴다. 재귀 호출이 `none`을 반환한 경우에는 이 등식이 `h`와 모순된다.
-/

theorem cevalStep_sound {c : Com} {st out : State} {fuel : Nat}
    (h : cevalStep st c fuel = some out) : CEval c st out := by
  induction fuel generalizing c st out with
  | zero => simp [cevalStep] at h
  | succ fuel ih =>
    cases c with
    | skip =>
      simp [cevalStep] at h
      cases h
      exact .skip
    | assign x a =>
      simp [cevalStep] at h
      cases h
      exact .assign
    | seq p q =>
      cases he : cevalStep st p fuel with
      | none => simp [cevalStep, he] at h
      | some mid => exact .seq (ih he) (ih (by simpa [cevalStep, he] using h))
    | ite b p q =>
      cases hb : beval st b with
      | false => exact .ifFalse hb (ih (by simpa [cevalStep, hb] using h))
      | true => exact .ifTrue hb (ih (by simpa [cevalStep, hb] using h))
    | whileDo b p =>
      cases hb : beval st b with
      | false =>
        simp [cevalStep, hb] at h
        cases h
        exact .whileFalse hb
      | true =>
        cases he : cevalStep st p fuel with
        | none => simp [cevalStep, hb, he] at h
        | some mid => exact .whileTrue hb (ih he) (ih (by simpa [cevalStep, hb, he] using h))

/-!
#### 연습문제: 별 4개, 심화 (cevalStep_sound_informal)

일반적인 증명 형식을 따라 `cevalStep_sound`의 비형식적 증명을 작성한다. 귀납적으로 정의한 값에 대한 경우 분석은
귀납 가설이 없다는 점만 빼면 귀납 증명과 같은 형식을 사용한다. 형식적 증명의 단계를 그대로 옮겨 적지 말고, 읽는
사람에게 핵심 아이디어가 전달되도록 작성한다.
-/

-- 여기에 작성한다.

/-!
다음으로, 이미 성공한 평가에는 연료를 더 넣어도 결과가 바뀌지 않는다.
-/

theorem cevalStep_more {i j : Nat} (hle : i ≤ j) {st out : State} {c : Com}
    (h : cevalStep st c i = some out) : cevalStep st c j = some out := by
  induction i generalizing j st c out with
  | zero => simp [cevalStep] at h
  | succ i ih =>
    cases j with
    | zero => omega
    | succ j =>
      have hle' : i ≤ j := by omega
      cases c with
      | skip => exact h
      | assign => exact h
      | seq p q =>
        cases he : cevalStep st p i with
        | none => simp [cevalStep, he] at h
        | some mid =>
          have hq : cevalStep mid q i = some out := by simpa [cevalStep, he] using h
          have hp : cevalStep st p j = some mid := ih hle' he
          simpa [cevalStep, hp] using ih hle' hq
      | ite b p q =>
        cases hb : beval st b with
        | false =>
          simp [cevalStep, hb] at h ⊢
          exact ih hle' h
        | true =>
          simp [cevalStep, hb] at h ⊢
          exact ih hle' h
      | whileDo b p =>
        cases hb : beval st b with
        | false => simpa [cevalStep, hb] using h
        | true =>
          cases he : cevalStep st p i with
          | none => simp [cevalStep, hb, he] at h
          | some mid =>
            have hw : cevalStep mid (.whileDo b p) i = some out := by simpa [cevalStep, hb, he] using h
            have hp : cevalStep st p j = some mid := ih hle' he
            simpa [cevalStep, hb, hp] using ih hle' hw

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (cevalStep_complete)

다음 정리를 `h`에 대한 귀납법으로 증명한다. 몇 군데에서 `cevalStep_more`가 필요하며 `≤`와 `+`의 기본 성질도
사용한다. 이런 성질은 `omega`로 쉽게 증명할 수 있다.
-/

theorem cevalStep_complete {c : Com} {st out : State} (h : CEval c st out) :
    ∃ fuel, cevalStep st c fuel = some out := by sorry

theorem ceval_and_cevalStep_coincide {c : Com} {st out : State} :
    CEval c st out ↔ ∃ fuel, cevalStep st c fuel = some out :=
  ⟨cevalStep_complete, fun ⟨_, h⟩ => cevalStep_sound h⟩

/-!
## 평가의 결정성 다시 보기

관계로 정의한 평가가 단계 인덱스로 정의한 평가와 같다는 사실을 이용하면 평가 관계의 결정성을 더 간결하게 증명할
수 있다. 함수의 결과는 하나뿐이므로 두 평가에 모두 충분한 연료로 함수를 실행하면 된다.
-/

example {c : Com} {st a b : State} (h : CEval c st a) (k : CEval c st b) : a = b := by
  obtain ⟨i, hi⟩ := cevalStep_complete h
  obtain ⟨j, hj⟩ := cevalStep_complete k
  have hi' := cevalStep_more (show i ≤ i + j by omega) hi
  have hj' := cevalStep_more (show j ≤ i + j by omega) hj
  rw [hi'] at hj'
  injection hj'

/-!
이 증명은 연습문제 `cevalStep_complete`에 의존하므로 그 문제를 풀어야 비로소 완성된다. 이름을 붙인 다음 정리에는
`Imp` 장에서 직접 증명한 결과를 사용한다.
-/

theorem deterministic {c : Com} {st a b : State} (h : CEval c st a) (k : CEval c st b) : a = b :=
  LF.Imp.ceval_deterministic h k

/-!
## 종료 검사를 다루는 다른 방법

종료하지 않을 수 있는 함수를 다루는 방법이 연료만은 아니다. Lean에는 다른 방법도 있다.

`partial`: 함수를 실행하기만 하면 된다면 정의에 `partial`을 붙인다. 그러면 Lean이 종료 검사를 건너뛴다.

```
partial def run (st : State) : Com → State
  | .skip => st
  | .assign x a => update st x (aeval st a)
  | .seq p q => run (run st p) q
  | .ite b p q => if beval st b then run st p else run st q
  | .whileDo b p => if beval st b then run (run st p) (.whileDo b p) else st

#eval run (update emptyState X 5) factorial Y
-- ==> 120
```

대신 논리에서는 `run`이 어떻게 계산되는지 전혀 알 수 없다. `run st .skip = st`조차 증명할 수 없다. `rfl`,
`simp [run]`, `unfold run`이 모두 실패한다. 그래도 일관성은 위험해지지 않는다. Lean은 결과 타입에 원소가 있음을
확인할 수 있을 때만 `partial` 정의를 받아들이기 때문이다. `loopFalse`에 `partial`을 붙여도 `False`에 원소가
있음을 보일 수 없으므로 거부된다.

`partial_fixpoint`: `Option`을 반환하는 함수라면 연료 없이도 `none`이 ‘종료하지 않음’을 뜻하도록 정의할 수 있다.

```
def run? (st : State) (c : Com) : Option State :=
  match c with
  | .skip => some st
  | .assign x a => some (update st x (aeval st a))
  | .seq p q => do run? (← run? st p) q
  | .ite b p q => if beval st b then run? st p else run? st q
  | .whileDo b p => if beval st b then do run? (← run? st p) (.whileDo b p) else some st
partial_fixpoint
```

이번에는 함수에 관해 추론할 수 있다. `rw [run?]`로 정의를 펼칠 수 있고, 함수가 반환하는 모든 결과의 성질을
증명할 때 쓰는 정리 `run?.partial_correctness`도 Lean이 만들어 준다. 하지만 `run? st loop`를 `#eval`로 실행하면
정말로 끝나지 않는다. 반면 `cevalStep`은 언제나 결과를 반환한다. 단계 인덱스 방식은 구조적 재귀만 있으면 되므로
널리 쓰인다.
-/

end LF.ImpCEvalFun
