import SoftwareFoundation.«05_VC».ch12_Spec_triang
import SoftwareFoundation.«05_VC».ch14_VSU_stack

/-!
# 검증 단위로 구성한 Triang 모듈

이 장에서는 `ch12_Spec_triang`의 인터페이스를 구현하는 `triang2.c`를 다룬다. 두 부분으로 나눈다. 먼저 스택을 리스트로 보는 순수한
수학적 모델을 살펴본다. 그다음에는 루프를 스택 _인터페이스_를 통한 호출의 열로 나타내고, 그 인터페이스의 모든 구현에 대해 루프가
하는 일을 증명한다. 이번에도 정리는 C 코드가 아니라 Lean 모델에 관한 것이다.

## C 프로그램

`triang2.c`의 코드는 `ch12_Spec_triang`에 있다. `push_increasing`은 루프에서 1, 2, ..., n을 넣고, `pop_and_add`는 수 n개를 꺼내
더하며, `triang`은 `newstack`을 호출한 다음 이 두 함수를 호출한다.

## 가져올 모듈

각 항목이 필요한 이유는 다음과 같다.

  - 이 모듈은 `stack2.c`의 함수를 호출하므로 `ch11_Spec_stack`이 필요하다.
  - `TriangASI`를 구현하는 모듈이므로 이를 정의하는 `ch12_Spec_triang`도 필요하다.
  - 이 모듈은 `MallocFreeAPD`를 사용하지만 `MallocFreeASI`를 직접 사용하지는 않는다. 술어 `memMgr`는 사용해도 `malloc`이나 `free`는
    호출하지 않기 때문이다. APD와 ASI를 다른 파일에 정의했다면 그중 APD 파일 하나만 있으면 된다. 지금은 `ch13_Spec_stdlib`를
    사용한다.
  - 이 Lean 파일은 구조체 `StackCalls`와 `Implements` 때문에 `ch14_VSU_stack`을 가져온다. 스택 인터페이스를 구현한다는 말의 뜻이
    거기에 정의되어 있다. 아래에서는 그 장의 표현 `STACK`을 사용하지 않는다. 이 표현을 명시적으로 다루는 정리 두 개만
    예외다.
-/

namespace VC.VSU_triang

/-!
## Lean 모델: 리스트로 본 스택

`pushIncreasing n st`는 `push_increasing(st, n)`이 끝난 뒤의 스택 내용이다. 스택의 맨 위 원소가 왼쪽에 온다. C 루프는 1, 2, ..., n을
이 순서로 넣으므로 `n`이 맨 위에 놓인다.
-/

def pushIncreasing : Nat → List Nat → List Nat
  | 0, st => st
  | n + 1, st => (n + 1) :: pushIncreasing n st

/-!
`popAndAdd n st`는 수 `n`개를 꺼내어 그 합과 남은 스택을 반환한다. 빈 스택에서 꺼내려고 하면 `none`이 된다.
-/

def popAndAdd : Nat → List Nat → Option (Nat × List Nat)
  | 0, st => some (0, st)
  | _ + 1, [] => none
  | n + 1, i :: rest => do
    let (s, st) ← popAndAdd n rest
    pure (i + s, st)

def triangular : Nat → Nat
  | 0 => 0
  | n + 1 => (n + 1) + triangular n

#eval pushIncreasing 4 [7]
-- ==> [4, 3, 2, 1, 7]

#eval popAndAdd 4 (pushIncreasing 4 [7])
-- ==> some (10, [7])

/-!
### 연습문제 (popAfterPush)

두 루프를 이어서 실행하면 삼각수를 계산하고 스택의 나머지 부분은 그대로 남긴다는 것을 증명하자. 이것이 C 모듈의 수학적 핵심이다.
여기서는 자연수로 계산하므로 오버플로가 없다.
-/

theorem popAfterPush (n : Nat) (st : List Nat) :
    popAndAdd n (pushIncreasing n st) = some (triangular n, st) := by
  sorry

/-!
따라서 빈 스택에서 시작하는 함수 전체의 모델은 삼각수를 반환한다.
-/

def triang (n : Nat) : Option Nat :=
  (popAndAdd n (pushIncreasing n [])).map Prod.fst

theorem triangResult (n : Nat) : triang n = some (triangular n) := by
  simp [triang, popAfterPush]

/-!
## Lean 모델: 스택 인터페이스 위의 루프

위 모델에는 힙도, 할당도, 포인터도 없다. 두 번째 모델에는 이들이 있지만 스택 모듈의 인터페이스가 보여 주는 만큼만 있다. 아래
정의들은 APD인 `M`(메모리 관리자)과 `S`(스택), 그리고 `newstack`, `push`, `pop`의 동작인 `ops : StackCalls H`를 매개변수로 받는다.
-/

open VC.Spec_stdlib VC.Spec_stack VC.Spec_triang VC.VSU_stack

variable {H : Type} {m : Memory H}

/-!
`descending n`은 리스트 `n, n-1, ..., 1`이다. `stackrep`이 정수 리스트를 받으므로 이번에는 정수를 쓴다.
-/

def descending : Nat → List Int
  | 0 => []
  | n + 1 => Int.ofNat (n + 1) :: descending n

/-!
`pushLoop ops p n h h'`는 첫 번째 루프를 `n`번 반복하면 힙 `h`에서 힙 `h'`로 갈 수 있다는 뜻이다. 앞의 `n`번을 실행한 다음 마지막
반복에서 `n + 1`을 넣는다. `popLoop`은 두 번째 루프를 나타낸다. C 코드의 누산기 `s`를 인수 `acc`로 전달한다.
-/

def pushLoop (ops : StackCalls H) (p : Nat) : Nat → H → H → Prop
  | 0, h, h' => h' = h
  | n + 1, h, h' => ∃ mid, pushLoop ops p n h mid ∧
      (Int.ofNat (n + 1) < 2^31) ∧ ops.push p (Int.ofNat (n + 1)) mid () h'

def popLoop (ops : StackCalls H) (p : Nat) : Nat → Int → Returns H Int
  | 0, acc, h, r, h' => r = acc ∧ h' = h
  | n + 1, acc, h, r, h' => ∃ x mid, ops.pop p h x mid ∧
      (-(2^31 : Int) ≤ acc + x ∧ acc + x < 2^31) ∧ popLoop ops p n (acc + x) mid r h'

/-!
부호 있는 정수의 오버플로는 C에서 정의되지 않은 동작이다. 그래서 두 관계에는 C 코드가 `i`를 증가시키거나 `s`에 더하는 자리에 조건을
두었다. 오버플로가 발생할 실행에는 여기에 전이가 없다. 따라서 아래 정리들은 그런 실행에 대해 아무 말도 하지 않는다. 오버플로가
일어나지 않음을 증명하는 것도 아니다. C 프로그램을 검증하려면 그것까지 증명해야 한다.

## 모델의 정확성

### 루프 불변식

첫 번째 루프의 불변식은 “`n`번 반복한 뒤 `p`의 스택에는 원래 내용 `xs` 위에 `descending n`이 쌓여 있다”는 것이다. `n`에 대한
귀납법으로 증명할 때는 이 불변식이 곧 정리의 문장이 된다. 귀납 단계에서는 `push`의 계약만 적용한다.
-/

theorem pushLoopSpec (M : MallocFreeAPD m) (S : StackAPD m) (ops : StackCalls H)
    (api : Implements ops (stackASI M S)) (p : Nat) (xs : List Int) (n : Nat)
    {h h' : H} (start : sep m (S.stackrep xs p) M.memMgr h)
    (steps : pushLoop ops p n h h') : sep m (S.stackrep (descending n ++ xs) p) M.memMgr h' := by
  induction n generalizing h' with
  | zero =>
    change h' = h at steps
    cases steps
    exact start
  | succ n ih =>
    obtain ⟨mid, prev, bound, call⟩ := steps
    exact api.push p (Int.ofNat (n + 1)) (descending n ++ xs) mid () h'
      ⟨Int.le_trans (by decide : -(2^31 : Int) ≤ 0) (Int.natCast_nonneg _), bound, ih prev⟩ call

/-!
두 번째 루프는 스택 위쪽에서 리스트 `take`를 소비한다. 불변식은 누산기를 이미 꺼낸 부분과 연결한다. 그래서 `acc`를 일반화하고
`take`에 대한 귀납법을 쓴다.
-/

theorem popLoopSpec (M : MallocFreeAPD m) (S : StackAPD m) (ops : StackCalls H)
    (api : Implements ops (stackASI M S)) (p : Nat) (take rest : List Int) (acc : Int)
    {h h' : H} {r : Int} (start : sep m (S.stackrep (take ++ rest) p) M.memMgr h)
    (steps : popLoop ops p take.length acc h r h') :
    r = acc + take.sum ∧ sep m (S.stackrep rest p) M.memMgr h' := by
  induction take generalizing acc h with
  | nil =>
    obtain ⟨value, finalHeap⟩ := steps
    subst h'
    exact ⟨by simpa using value, start⟩
  | cons x xs ih =>
    obtain ⟨v, mid, call, _, tail⟩ := steps
    obtain ⟨hv, hmid⟩ := api.pop p x (xs ++ rest) h v mid start call
    subst v
    obtain ⟨hr, hend⟩ := ih (acc + x) hmid tail
    exact ⟨by simpa [List.sum_cons, Int.add_assoc] using hr, hend⟩

theorem descendingLength (n : Nat) : (descending n).length = n := by
  induction n with
  | zero => rfl
  | succ n ih => simp [descending, ih]

/-!
### 연습문제: 별 3개, 표준 (Triang_private)

비공개 내부 함수 두 개의 명세를 작성하자. `surelyMallocSpec`을 `ch14_VSU_stack`에 둔 것처럼, 이 명세들도 `ch12_Spec_triang`이 아니라
여기에 둔다. 매개변수 `xs`는 루프가 무언가를 넣기 전의 스택 내용이고 `n`은 C 함수의 두 번째 인수다. `pop_and_add`에서는 `pop`을
`n`번 호출할 수 있도록 사전조건에서 스택에 대해 무엇을 말해야 하는지 정해 보자.
-/

def pushIncreasingSpec (M : MallocFreeAPD m) (S : StackAPD m) (p n : Nat) (xs : List Int) :
    Contract H Unit := by
  sorry

def popAndAddSpec (M : MallocFreeAPD m) (S : StackAPD m) (p n : Nat) (xs : List Int) :
    Contract H Int := by
  sorry

/-!
### 연습문제: 별 2개, 표준 (body_push_increasing)

첫 번째 루프가 여러분의 명세를 만족함을 증명하자. 이 함수는 아무것도 반환하지 않으므로 결과의 타입은 `Unit`이다.
-/

theorem bodyPushIncreasing (M : MallocFreeAPD m) (S : StackAPD m) (ops : StackCalls H)
    (api : Implements ops (stackASI M S)) (p n : Nat) (xs : List Int) :
    CorrectReturn (fun h (_ : Unit) h' => pushLoop ops p n h h')
      (pushIncreasingSpec M S p n xs) := by
  sorry

/-!
### 연습문제: 별 2개, 표준 (body_pop_and_add)

누산기 `0`에서 시작하는 두 번째 루프가 여러분의 명세를 만족함을 증명하자.
-/

theorem bodyPopAndAdd (M : MallocFreeAPD m) (S : StackAPD m) (ops : StackCalls H)
    (api : Implements ops (stackASI M S)) (p n : Nat) (xs : List Int) :
    CorrectReturn (popLoop ops p n 0) (popAndAddSpec M S p n xs) := by
  sorry

/-!
### triang 함수

함수 전체의 모델은 `newstack`을 호출한 다음 두 루프를 실행한다.
-/

def triangRun (ops : StackCalls H) (n : Nat) : Returns H Int :=
  fun h r h' => ∃ p fresh filled, ops.newstack h p fresh ∧ pushLoop ops p n fresh filled ∧
    popLoop ops p n 0 filled r h'

/-!
`triangRun`이 인터페이스를 만족함을 증명하려고 하면 끝부분에서 어려움을 만난다. 두 번째 루프가 끝나면 힙은
`sep m (S.stackrep [] p) M.memMgr`를 만족하는데 `triang`의 사후조건에는 `M.memMgr`만 있다. 따라서 빈 스택이 메모리를 소유하지
않는다는 것, 즉 `Entails (S.stackrep [] p) m.emp`를 보여야 한다.

이는 명세와 추상화가 제대로 맞물리지 않는다는 신호다. 해결 방법은 세 가지다.

  - 남는 메모리를 허용하도록 `triang`의 사후조건을 바꾼다. 예를 들어 `sep m (fun _ => True) M.memMgr`로 쓴다. 이렇게 하면
    `triang`이 메모리를 할당한 뒤 해제하지 않고 반환하는 메모리 누수를 허용하게 된다.
  - `StackAPD`에 필드 `empty : ∀ p, Entails (stackrep [] p) m.emp`를 추가한다. 이 조건은 스택의 저수준 표현이 어떻든 빈 스택은 항상
    메모리를 사용하지 않는다고 명시한다. 빈 스택이 메모리를 사용하는 구현은 모두 제외되므로 인터페이스의 일반성이 줄어든다. 실은
    `newstack`이 헤더를 할당하는 `stack2.c`도 제외된다. 이 점은 곧 확인한다.
  - 스택 API에 `freestack` 함수를 추가한다. 사전조건은 `sep m (S.stackrep xs p) M.memMgr`, 사후조건은 `M.memMgr`로 둔다. 그런 다음
    `triang`이 끝날 때 이 함수를 호출한다.

어느 방법을 택할지는 소프트웨어 설계의 문제다. 다만 하나는 선택해야 한다. 그러지 않으면 이 모듈들(stack, triang)을 함께 검증할 수
없다.

#### 두 번째 방법: 버려도 되는 빈 스택

추가 조건은 `StackAPD`의 새 필드로 넣지 않고 가져온 술어에 대한 명시적 전제로 쓴다.
-/

def EmptyStackDisposable (S : StackAPD m) : Prop := ∀ p, Entails (S.stackrep [] p) m.emp

/-!
이 전제와, 빈 힙이 `split`의 항등원이라는 법칙이 있으면 마지막에 메모리 관리자만 남는다.
-/

theorem bodyTriangReturns (M : MallocFreeAPD m) (S : StackAPD m) (ops : StackCalls H)
    (api : Implements ops (stackASI M S)) (dispose : EmptyStackDisposable S)
    (empLeft : ∀ a b h, m.split a b h → m.emp a → b = h)
    (n : Nat) {h h' : H} {r : Int} (before : M.memMgr h) (run : triangRun ops n h r h') :
    r = (descending n).sum ∧ M.memMgr h' := by
  obtain ⟨p, fresh, filled, newstack, pushes, pops⟩ := run
  have initialHeap := api.newstack h p fresh before newstack
  have full := pushLoopSpec M S ops api p [] n initialHeap pushes
  have pops' : popLoop ops p (descending n).length 0 filled r h' := by
    simpa [descendingLength] using pops
  obtain ⟨result, empty⟩ := popLoopSpec M S ops api p (descending n) [] 0 full pops'
  obtain ⟨a, b, hab, stackEmpty, mgr⟩ := empty
  have hb := empLeft a b h' hab (dispose p a stackEmpty)
  exact ⟨by simpa using result, hb ▸ mgr⟩

/-!
그러나 `ch14_VSU_stack`의 표현에서는 이 전제가 거짓이다. 거기서는 빈 스택도 헤더 레코드를 소유한다. 빈 힙에서 유효한 널 아닌
포인터가 없다면, 빈 스택이 들어 있는 힙은 빈 힙이 아니다.
-/

theorem emptyStackOwnsHeader (M : MallocFreeAPD m) (f : Fields H) (laws : FieldRules m f)
    (noValid : ∀ p h, p ≠ 0 → m.emp h → ¬ m.validPointer p h) (p : Nat) (h : H)
    (rep : (STACK M f laws).stackrep [] p h) : ¬ m.emp h := by
  intro empty
  obtain ⟨nonnull, valid⟩ := stackPointerFacts M f laws [] p h rep
  exact noValid p h nonnull empty valid

theorem headerNotDisposable (M : MallocFreeAPD m) (f : Fields H) (laws : FieldRules m f)
    (noValid : ∀ p h, p ≠ 0 → m.emp h → ¬ m.validPointer p h)
    (someStack : ∃ p h, (STACK M f laws).stackrep [] p h) :
    ¬ EmptyStackDisposable (STACK M f laws) := by
  intro dispose
  obtain ⟨p, h, rep⟩ := someStack
  exact emptyStackOwnsHeader M f laws noValid p h rep (dispose p h rep)

/-!
따라서 `bodyTriangReturns`는 옳은 정리지만 이 스택 모듈과 링크하는 데는 쓸모가 없다.

#### 첫 번째 방법: 누수 허용하기

`triang2.c`가 실제로 하는 일은 이쪽이다. `newstack`이 헤더를 할당하고 아무도 해제하지 않는다. 사후조건을 약하게 바꾸면 `S`에 관한
전제가 전혀 필요 없다.
-/

def leakySpec (M : MallocFreeAPD m) (n : Nat) : Contract H Int where
  pre := M.memMgr
  post := fun r h => r = (descending n).sum ∧ sep m (fun _ => True) M.memMgr h

theorem triangLeaky (M : MallocFreeAPD m) (S : StackAPD m) (ops : StackCalls H)
    (api : Implements ops (stackASI M S)) (n : Nat) :
    CorrectReturn (triangRun ops n) (leakySpec M n) := by
  rintro h r h' before ⟨p, fresh, filled, newstack, pushes, pops⟩
  have initialHeap := api.newstack h p fresh before newstack
  have full := pushLoopSpec M S ops api p [] n initialHeap pushes
  have pops' : popLoop ops p (descending n).length 0 filled r h' := by
    simpa [descendingLength] using pops
  obtain ⟨result, a, b, hab, _, mgr⟩ :=
    popLoopSpec M S ops api p (descending n) [] 0 full pops'
  exact ⟨by simpa using result, a, b, hab, trivial, mgr⟩

/-!
#### 세 번째 방법: freestack

추가할 함수의 계약은 다음과 같다. 여기서는 계약만 적는다. `stack2.h`에도 이 책의 모델에도 `freestack`은 없다.
-/

def freestackSpec (M : MallocFreeAPD m) (S : StackAPD m) (p : Nat) (xs : List Int) :
    Contract H Unit where
  pre := sep m (S.stackrep xs p) M.memMgr
  post := fun _ => M.memMgr

/-!
#### 연습문제: 별 3개, 표준 (body_triang)

`triang`의 모델이 `ch12_Spec_triang`에서 작성한 명세를 만족함을 증명하자. 아래 문장은 사후조건에 `M.memMgr`만 있는 명세를 염두에 둔
것이라 전제 `dispose`가 있다. 누수를 허용하는 쪽을 택했다면 이 전제는 필요 없다. 명세가 틀려서 증명이 막히면 돌아가서 명세를
조정하자.
-/

theorem bodyTriang (M : MallocFreeAPD m) (S : StackAPD m) (ops : StackCalls H)
    (api : Implements ops (stackASI M S)) (dispose : EmptyStackDisposable S)
    (empLeft : ∀ a b h, m.split a b h → m.emp a → b = h) (n : Nat) :
    CorrectReturn (triangRun ops n) (triangSpec M (Int.ofNat n)) := by
  sorry

/-!
## 단위 완성하기

`ch14_VSU_stack`에서처럼 마지막 단계에서는 공개 함수가 모듈의 인터페이스를 만족한다고 적는다. 가져오는 것은 스택 인터페이스인
`api`이고, 공개하는 것은 `triangASI M`의 필드 `triang`이다. 비공개 명세 `pushIncreasingSpec`과 `popAndAddSpec`은 문장에 나오지
않는다.
-/

theorem triangVSU (M : MallocFreeAPD m) (S : StackAPD m) (ops : StackCalls H)
    (api : Implements ops (stackASI M S)) (dispose : EmptyStackDisposable S)
    (empLeft : ∀ a b h, m.split a b h → m.emp a → b = h) :
    ∀ n : Nat, CorrectReturn (triangRun ops n) ((triangASI M).triang (Int.ofNat n)) :=
  fun n => bodyTriang M S ops api dispose empLeft n

/-!
## 다음 장: `ch16_VSU_stdlib`
-/

end VC.VSU_triang
