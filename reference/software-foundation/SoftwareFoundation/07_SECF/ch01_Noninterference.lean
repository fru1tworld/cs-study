/-!
# 기밀성의 정의와 안전한 다중 실행

프로그래머는 비밀 데이터가 새어 나가지 않도록 소프트웨어에서 정보가 어떻게 흐르는지 살펴야 한다. 예를 들어 강의
관리 시스템에서는 학생이 다른 학생의 성적이나 비밀번호에 관한 정보를 알아낼 수 없어야 한다.

정보 흐름 제어는 이런 비밀 정보의 유출을 막으려 한다. 그렇다면 프로그램의 공개 출력을 보아도 비밀 입력에 관해
아무것도 알아낼 수 없다는 조건을 어떻게 형식화할 수 있을까?

먼저 인자 두 개를 받는 간단한 Lean 함수에서 기밀성을 정의해 보자. 첫 번째 인자는 공개 입력, 두 번째 인자는 비밀
입력이다. 함수가 반환하는 순서쌍에서도 첫 번째 원소를 공개 출력, 두 번째 원소를 비밀 출력으로 둔다.

자연수를 다루는 다음 함수를 살펴보자.
-/

namespace SoftwareFoundation.SECF

def secure_f (pi si : Nat) := (pi + 1, pi + si * 2)

/-!
직관적으로 이 함수는 안전해 보인다. 공개한다고 가정한 첫 번째 출력 `pi + 1`은 공개 입력 `pi`만으로 정해지므로
비밀 입력 `si`의 영향을 받지 않는다. 두 번째 출력 `pi + si * 2`는 공개 입력과 비밀 입력 모두에 따라 달라지지만,
이 출력은 비밀로 둔다고 가정했으므로 괜찮다.

이 함수가 안전하다는 직관을 수학적으로 어떻게 정의할 수 있을까?

## 기밀성 정의의 첫 시도

먼저 단순한 정의를 세우고 어디서 문제가 생기는지 살펴보자. 함수 `f`에 어떤 입력을 주더라도 공개 출력이 비밀
입력과 다르기만 하면 안전하다고 해 보자.
-/

def broken_sec_def (f : Nat → Nat → Nat × Nat) :=
  ∀ pi si, (f pi si).1 ≠ si

/-!
이 정의에 따르면 앞의 `secure_f`도 안전하지 않다. 다음 입력이 반례가 된다.
-/

theorem example_secure_f : secure_f 7 8 = (8, 23) := rfl

theorem broken_sec_def_rejects_secure_f : ¬ broken_sec_def secure_f :=
  fun h => h 7 8 rfl

/-!
이 겉보기 반례에서는 공개 출력 `8`과 비밀 입력 `8`의 값이 우연히 같다. 하지만 공개 출력을 계산할 때 비밀 입력은
전혀 쓰이지 않았다. _공개_ 입력 `7`로 `7 + 1`을 계산했을 뿐이다. 결과가 비밀 입력과 일치한다는 사실만으로 정보가
유출되었다고 볼 수는 없다.

이 정의에는 더 큰 문제도 있다. 다음 함수처럼 공개 출력이 `si + 1`인 _안전하지 않은_ 함수도 허용한다.
-/

def insecure_f (pi si : Nat) := (si + 1, pi + si * 2)

/-!
이 함수에서는 공개 출력과 비밀 입력이 _항상 다르다_. 그런데도 공격자는 공개 출력에서 `1`을 빼기만 하면 비밀
입력을 그대로 알아낸다. 비밀이 통째로 드러나는데도 앞의 정의는 이 함수를 안전하다고 판정한다.

증명에는 `n.succ ≠ n`이라는 라이브러리 정리 `Nat.succ_ne_self`만 있으면 된다. `si + 1`은 계산하면 `si.succ`가
되므로 Lean이 둘을 같은 식으로 본다.
-/

theorem broken_sec_def_accepts_insecure_f : broken_sec_def insecure_f := by
  intro pi si
  exact Nat.succ_ne_self si

/-!
프로그램을 한 번 실행한 뒤 그 입력과 출력의 관계만으로 안전한 정보 흐름을 정의하려던 시도는 실패했다. 형식적
보안 연구에서는 실행 한 번만 살펴보는 것으로 안전한 정보 흐름을 정의할 수 *없다*는 사실이 잘 알려져 있다.

## 순수 함수의 비간섭성

안전한 정보 흐름을 올바르게 정의하는 가장 간단한 방법은 *비간섭성*이라는 성질을 쓰는
것이다([Sabelfeld and Myers 2003], `Bib` 참고). 표준적인 정의는 프로그램 실행 *두 번*을 비교한다. 공개 입력이
같으면 서로 다른 비밀 입력을 주어도 공개 출력이 같아야 한다.
-/

variable {PI SI PO SO : Type}

def noninterferent (f : PI → SI → PO × SO) :=
  ∀ pi s₁ s₂, (f pi s₁).1 = (f pi s₂).1

/-!
이 정의에 따르면 비밀 입력을 바꾸어도 공개 출력은 달라지지 않는다. 비밀 입력이 공개 출력에 영향을 줄 수 없다는
뜻이다. 한편 비밀 입력은 비밀 출력에 영향을 줄 수 있고, 공개 입력은 두 출력 모두에 영향을 줄 수 있다.

```
                                ┌───╮
                                │ f │
                           pi ─>┼───┼─> po
                                │╲  │
                                │ ╲ │
                                │  ╲│
                           si ─>┼───┼─> so
                                └───╯
```

비간섭성은 임의의 입출력 타입에 대해 정의했다. 앞의 예제 함수를 다룰 때는 이 타입들을 `Nat`으로 놓으면 된다.

`secure_f`의 공개 출력은 두 실행에서 모두 `pi + 1`이므로 `rfl`로 증명된다. 반대로 `insecure_f`의 비간섭성을
반증하려면 공개 입력 하나와 비밀 입력 둘을 골라 공개 출력 `si + 1`이 서로 다름을 보이면 된다.
-/

theorem noninterferent_secure_f : noninterferent secure_f := fun _ _ _ => rfl

theorem interferent_insecure_f : ¬ noninterferent insecure_f := by
  intro h
  have := h 0 0 1
  contradiction

/-!
앞의 `secure_f`가 비간섭성을 만족한다는 점은 식만 보아도 알 수 있다. 공개 출력을 계산하는 식 `pi + 1`에는 비밀
입력이 아예 등장하지 않는다. 하지만 비간섭성은 함수의 동작에 관한 의미론적 성질이다. 공개 출력을 계산하는 식에
비밀 입력이 등장해도 함수는 비간섭성을 만족할 수 있다. 첫 번째 예를 살펴보자.
-/

def less_obvious_f1 (pi si : Nat) := (si * 0, pi + si)

/-!
이 함수도 비간섭성을 만족한다. 식에 `si`가 등장하지만 공개 출력은 언제나 상수 `0`이므로 `si`에 따라 달라지지
않는다.

Lean의 `Nat` 곱셈은 두 번째 인수에 대해 재귀하므로 `si * 0`은 계산만으로 `0`이 된다. 아래에서는 `simp`를 썼지만
`fun _ _ _ => rfl`로도 증명할 수 있다.
-/

theorem noninterferent_less_obvious_f1 : noninterferent less_obvious_f1 := by
  intro p s t
  simp [less_obvious_f1]

/-!
식만으로 분명하게 드러나지 않아도 비간섭성을 만족하는 예가 하나 더 있다.
-/

def less_obvious_f2 (pi si : Nat) := (if si = 1 then si * pi else pi, pi + si)

/-!
이 함수의 비간섭성을 증명하려면 먼저 공개 출력이 언제나 공개 입력과 같다는 사실을 보인다.

`split` 전술은 목표에 있는 `if`를 두 경우로 나눈다. 이어서 `simp_all`이 각 경우에서 `si`에 관한 가정을 사용한다.
-/

theorem po_equal_pi_f2 (si pi : Nat) : (if si = 1 then si * pi else pi) = pi := by
  split <;> simp_all

theorem noninterferent_less_obvious_f2 : noninterferent less_obvious_f2 := by
  intro p s t
  simp [less_obvious_f2, po_equal_pi_f2]

/-!
비밀 입력에 따라 분기하면 두 분기 `then`과 `else`가 모두 공개 상수를 반환해도 비밀이 새어 나가기 쉽다. 예를 들어
다음 함수의 출력을 보면 `si`가 0인지 알 수 있으므로 이 함수는 안전하지 않다.
-/

def less_obvious_f3 (pi si : Nat) := (if si = 0 then 1 else 0, pi + si)

theorem interferent_less_obvious_f3 : ¬ noninterferent less_obvious_f3 := by
  intro h
  have := h 42 0 10
  contradiction

/-!
### 비간섭성 연습문제

각 함수가 비간섭성을 만족하는지 증명하거나 반증해 보자. 명제가 모두 `P ∨ ¬P` 꼴이므로 `Classical.em _`을 쓰면 함수에
관해 아무것도 말하지 않고도 전부 증명된다. 이것은 답으로 치지 않는다. 증명은 구성적이어야 한다. 곧 배중률을 쓰지 않고
`left`나 `right` 전술로 `Or.inl`과 `Or.inr` 가운데 하나를 고른 뒤, 고른 쪽을 증명해야 한다.
-/

/-!
#### 연습문제: 별 1개, 표준 (prove_or_disprove_obvious_f1)
-/

def obvious_f1 (_pi _si : Nat) : Nat × Nat := (0,0)

theorem prove_or_disprove_obvious_f1 : noninterferent obvious_f1 ∨ ¬ noninterferent obvious_f1 := by
  sorry

/-!
#### 연습문제: 별 1개, 표준 (prove_or_disprove_obvious_f2)
-/

def obvious_f2 (pi si : Nat) := (pi + 2 * si, 2 * pi + si)

theorem prove_or_disprove_obvious_f2 : noninterferent obvious_f2 ∨ ¬ noninterferent obvious_f2 := by
  sorry

/-!
#### 연습문제: 별 2개, 표준 (prove_or_disprove_less_obvious_f4)

함수 `less_obvious_f4`는 비간섭성을 만족하는가?
-/

def less_obvious_f4 (pi si : Nat) := (if si = 0 then si * pi else pi, pi + si)

theorem prove_or_disprove_less_obvious_f4 : noninterferent less_obvious_f4 ∨ ¬ noninterferent less_obvious_f4 := by
  sorry

/-!
#### 연습문제: 별 2개, 표준 (prove_or_disprove_less_obvious_f5)

함수 `less_obvious_f5`는 비간섭성을 만족하는가?
-/

def less_obvious_f5 (pi si : Nat) := (if si = 0 then si + pi else pi, pi + si)

theorem prove_or_disprove_less_obvious_f5 : noninterferent less_obvious_f5 ∨ ¬ noninterferent less_obvious_f5 := by
  sorry

/-!
#### 연습문제: 별 2개, 표준 (prove_or_disprove_less_obvious_f6)

함수 `less_obvious_f6`는 비간섭성을 만족하는가?
-/

def less_obvious_f6 (pi si : Nat) := (if si < pi then 0 else pi, pi + si)

theorem prove_or_disprove_less_obvious_f6 : noninterferent less_obvious_f6 ∨ ¬ noninterferent less_obvious_f6 := by
  sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (prove_or_disprove_less_obvious_f7)
-/

def less_obvious_f7 (pi si : Nat) := if si + pi = 0 then (si, pi) else (pi, si)

theorem prove_or_disprove_less_obvious_f7 : noninterferent less_obvious_f7 ∨ ¬ noninterferent less_obvious_f7 := by
  sorry

/-!
#### 연습문제: 별 2개, 표준 (noninterferent_diff_si_same)

마지막으로 두 비밀 입력이 서로 달라야 한다는 조건을 넣은 비간섭성 정의를 살펴보자. 비밀 입력을 _바꾸어도_ 공개
출력은 달라지지 않아야 한다는 직관이 더 직접적으로 드러난다.
-/

def noninterferent_diff_si (f : PI → SI → PO × SO) :=
  ∀ pi s₁ s₂, s₁ ≠ s₂ → (f pi s₁).1 = (f pi s₂).1

/-!
적어도 타입 `Nat`에서는 이 정의와 원래 정의가 동치임을 증명하라. 자연수는 두 값이 같은지 결정할 수 있다. 그런
결정 절차가 없다면 이 증명에는 배중률이 필요하다.
-/

theorem noninterferent_diff_si_same (f : Nat → Nat → Nat × Nat) :
    noninterferent_diff_si f ↔ noninterferent f := by
  sorry

/-!
## 지나치게 강한 기밀성 정의

앞의 비간섭성 정의에서는 두 실행에 같은 공개 입력을 준다. 그래서 공개 출력이 공개 입력에 의존해도 된다. 이
조건이 어떤 차이를 만드는지 보려면 다음과 같이 지나치게 강한 보안 정의를 생각해 보자.
-/

def too_strong_sec_def (f : PI → SI → PO × SO) :=
  ∀ p₁ p₂ s₁ s₂, (f p₁ s₁).1 = (f p₂ s₂).1

/-!
이 정의에 따르면 `f`의 공개 출력은 공개 입력과 비밀 입력 어느 쪽에도 의존할 수 없으므로 상수여야 한다. 앞에서 본
`secure_f`는 이 조건을 만족하지 않는다.
-/

theorem secure_f_rejected_again : ¬ too_strong_sec_def secure_f := by
  intro h
  have := h 0 1 0 0
  contradiction

/-!
## 비간섭성과 함수 분할 가능성의 동치

그렇더라도 비간섭성은 상당히 강한 성질이다. 특히 `f`가 비간섭성을 만족한다는 것은 `f`를 두 함수로 분할할 수
있다는 것과 동치다. 공개 함수는 비밀 입력을 받지 않고, 비밀 함수는 그 입력을 받는다.
-/

def splittable (f : PI → SI → PO × SO) :=
  ∃ (pf : PI → PO) (sf : PI → SI → SO), ∀ pi si, f pi si = (pf pi, sf pi si)

/-!
동치의 한쪽 방향은 쉽게 증명할 수 있다.
-/

theorem splittable_noninterferent {f : PI → SI → PO × SO} :
    splittable f → noninterferent f := by
  rintro ⟨pf, sf, h⟩ pi s₁ s₂
  rw [h, h]

/-!
반대 방향의 증명이 더 흥미롭다.

`pf`와 `sf`는 `f` 자체를 이용해 만든다. `pf`에서도 `f`에 비밀 입력을 하나 넘겨야 하므로 `SI`에 속하는 값이 적어도 하나
필요하다. 그 값을 인수 `dummy`로 받아 비밀 입력의 대역으로 쓴다. 그런 다음 비간섭성 가설 `h`로 대역 값을 실제 비밀
입력으로 바꾼다. `Prod.ext`는 순서쌍의 등식을 성분별 등식으로 바꾼다.
-/

theorem noninterferent_splittable (dummy : SI) {f : PI → SI → PO × SO}
    (h : noninterferent f) : splittable f := by
  refine ⟨fun pi => (f pi dummy).1, fun pi si => (f pi si).2, ?_⟩
  intro pi si
  exact Prod.ext (h pi si dummy) rfl

/-!
이 분할 가능성은 정적 *프로그램 분할*의 바탕이기도 하다([Zdancewic et al 2002], `Bib` 참고). 프로그램을 나누어
공개 부분에는 비밀이 아예 등장하지 않게 한다. 아래에서 다룰 안전한 다중 실행은 프로그램을 그대로 두고 대역 값을
비밀 입력으로 넘겨 실행한다. `StaticIFC`의 프로그램 분할 절에서는 이 기법의 간단한 형태를 Imp에서 형식화한다.

## 안전한 다중 실행(SME)

앞의 증명에는 안전한 다중 실행(SME)의 아이디어도 담겨 있다([Devriese and Piessens 2010], `Bib` 참고). SME는
_어떤_ 함수라도 비간섭성을 만족하게 하는 기법이다. 함수를 두 번 실행해, 대역 값을 비밀 입력으로 넣은 실행에서
공개 출력을 얻고 실제 비밀 입력을 넣은 실행에서 비밀 출력을 얻는다.
-/

def sme (dummy : SI) (f : PI → SI → PO × SO) (pi : PI) (si : SI) :=
  ((f pi dummy).1, (f pi si).2)

/-!
`sme`로 보호한 함수는 항상 비간섭성을 만족한다.
-/

theorem noninterferent_sme (dummy : SI) (f : PI → SI → PO × SO) :
    noninterferent (sme dummy f) := fun _ _ _ => rfl

/-!
`sme`에 넘긴 함수가 이미 비간섭성을 만족한다면 그 동작도 그대로 유지된다. 이런 의미에서 `sme`를 비간섭성을
강제하는 _투명한_ 기법이라고 한다.

증명은 `noninterferent_splittable`과 같다.
-/

theorem transparent_sme (dummy : SI) (f : PI → SI → PO × SO) (h : noninterferent f)
    (pi : PI) (si : SI) : sme dummy f pi si = f pi si :=
  Prod.ext (h pi dummy si) rfl

/-!
공개 출력이 비밀 입력에 `1`을 더한 값이었던 `insecure_f`처럼 _간섭이 있는_ 함수에 `sme`를 적용하면 어떻게 될까?
-/

theorem example1_sme_insecure_f : sme 0 insecure_f 0 0 = (1, 0) := rfl

theorem example2_sme_insecure_f : sme 0 insecure_f 0 1 = (1, 2) := rfl

theorem example3_sme_insecure_f : sme 0 insecure_f 1 1 = (1, 3) := rfl

/-!
이제 `sme 0 insecure_f`의 공개 출력은 대역 값 `0`에 `1`을 더한 값이므로 항상 상수 `1`이다.
-/

theorem constant_sme_insecure_f (pi si : Nat) : (sme 0 insecure_f pi si).1 = 1 := rfl

/-!
이 동작은 안전하지만 원래 `insecure_f`가 내던 결과와는 다르다. 보안성을 얻는 대신 원래 계산 결과의 일부를 포기한
셈이다.

물론 공개 입력을 계속 사용하는 함수도 있으므로 `sme`를 적용한다고 해서 공개 출력이 언제나 상수가 되는 것은
아니다.
-/

def another_insecure_f (pi si : Nat) := (pi + si, pi + si)

theorem sme_another_insecure_f (pi si : Nat) : sme 0 another_insecure_f pi si = (pi, pi + si) := rfl

/-!
#### 연습문제: 별 1개, 표준 (sme_another_insecure_f2)
-/

def another_insecure_f2 (pi si : Nat) := (if si = 0 then 2*pi else pi, pi+si)

theorem sme_another_insecure_f2 (pi si : Nat) : sme 0 another_insecure_f2 pi si = (2*pi, pi+si) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준 (sme_another_insecure_f3)
-/

def another_insecure_f3 (pi si : Nat) := (if si = pi then si*pi else pi, pi+si)

theorem sme_another_insecure_f3 (pi si : Nat) : sme 0 another_insecure_f3 pi si = (pi, pi+si) := by
  sorry

/-!
#### 연습문제: 별 1개, 표준 (sme_correct_so)

`sme`의 공개 출력은 원래 함수와 다를 수 있다. 반면 `sme`의 비밀 출력은 언제나 원래 함수의 비밀 출력과 일치한다.
-/

theorem sme_correct_so (dummy : SI) (f : PI → SI → PO × SO) (pi : PI) (si : SI) :
    (f pi si).2 = (sme dummy f pi si).2 := by
  sorry

/-!
SME의 단점은 안전하지 않은 함수의 공개 출력이 달라진다는 것만이 아니다. 공개와 비밀이라는 두 보안 수준을 다루기
위해 함수를 두 번 실행해야 한다. 일반적으로 보안 수준의 수만큼 프로그램을 실행해야 하는데, 이 수는 매우 클 수
있다. 예를 들어 사용자의 부분집합 하나하나를 보안 수준으로 삼으면 사용자 수에 따라 실행 횟수가 지수적으로
늘어난다.

이런 단점을 보완하는 다른 정보 흐름 제어 기법에도 각각 장단점이 있다.

  - _정보 흐름 타입 시스템_(`StaticIFC`)은 실행 시간에 비용을 추가하지 않는다. 다만 정적 분석에서 가능한 동작의
    범위를 실제보다 넓게 잡기 때문에 안전한 프로그램도 일부 거부한다.
  - *관계적 호어 논리*는 정적이면서도 정밀하지만 프로그램마다 상당한 노력을 들여 직접 증명해야 한다.
  - *동적 정보 흐름 제어*는 동적 오염 추적을 안전하게 만든 방식으로, 대체로 SME보다 효율적이다. 다만 실행 중에도
    유출 가능성을 실제보다 넓게 잡기 때문에 일부 프로그램의 동작을 불필요하게 바꾼다. 예를 들어 안전한
    프로그램을 강제로 종료하기도 하므로 투명성을 만족하지 않는다.

이번에도 모든 장점을 한꺼번에 얻을 수는 없다.

## 상태 변환기의 비간섭성

앞에서 형식화한 비간섭성을 상태에서 상태로 가는 Lean 함수, 즉 `State → State` 타입의 함수에도 적용할 수 있다.
이때 각 변수가 공개인지 비밀인지는 *라벨 맵*으로 지정한다.

상태는 『논리적 기초』의 `Imp` 장에서처럼 변수 이름에 수를 대응시킨다. 라벨은 두 가지로, 공개 변수에는 `.low`를, 비밀
변수에는 `.high`를 쓴다.
-/

inductive Label where
  | low | high
  deriving DecidableEq, BEq

abbrev State := String → Nat

abbrev LabelMap := String → Label

/-!
라벨 두 개가 같은지는 결정할 수 있다. `deriving DecidableEq` 덕분에 아래에서 `if L x = .low then ... else ...`라고 쓸 수
있고, 증명에서는 `by_cases`로 `L x = .low`인지에 따라 경우를 나눌 수 있다. `deriving BEq`는 불리언 동등성 검사 `==`를
만들어 준다. 다음 보조정리들은 둘의 관계를 보여 준다. `deriving BEq`는 검사만 만들 뿐 그 결과가 등식과 일치한다는 증명은
만들지 않는다. 그래서 `simp`가 혼자서는 `l == .low`를 `l = .low`로 바꾸지 못하며, 이 보조정리들이 필요하다.
-/

theorem label_eqb_refl (l : Label) : (l == l) = true := by cases l <;> rfl

theorem label_eqb_eq (a b : Label) : (a == b) = true ↔ a = b := by
  cases a <;> cases b <;> decide

theorem label_eqb_neq (a b : Label) : (a == b) = false ↔ a ≠ b := by
  cases a <;> cases b <;> decide

/-!
변환기는 상태를 바꾸지만 각 변수에 붙은 라벨은 고정되어 있다.

비간섭성의 공격자 모델에서는 라벨 맵 `L`이 공개로 분류한 변수(`L x = .low`)의 최종값만 관찰할 수 있다. 비밀
변수(`L x = .high`)의 값은 관찰할 수 없다. 그래서 모든 공개 변수의 값이 일치하는 두 상태를 *공개 관점에서 동치인
상태*로 정의한다.

(아래 정의는 `State`뿐 아니라 값의 타입이 임의의 `α`인 맵에도 쓸 수 있다.)
-/

def pub_equiv (L : LabelMap) (s t : String → α) :=
  ∀ x, L x = .low → s x = t x

/-!
`pub_equiv L`은 상태 사이의 동치 관계이므로 반사성·대칭성·추이성을 만족한다.
-/

theorem pub_equiv_refl (L : LabelMap) (s : String → α) : pub_equiv L s s :=
  fun _ _ => rfl

theorem pub_equiv_sym {L : LabelMap} {s t : String → α}
    (h : pub_equiv L s t) : pub_equiv L t s := fun x hx => (h x hx).symm

theorem pub_equiv_trans {L : LabelMap} {s t u : String → α}
    (h : pub_equiv L s t) (j : pub_equiv L t u) : pub_equiv L s u :=
  fun x hx => (h x hx).trans (j x hx)

/-!
초기 상태, 곧 입력과 최종 상태, 곧 출력에 같은 `pub_equiv` 관계를 쓸 수 있으므로 비간섭성 정의의 양쪽이 대칭을
이룬다.
-/

def noninterferent_state (L : LabelMap) (f : State → State) :=
  ∀ s t, pub_equiv L s t → pub_equiv L (f s) (f t)

/-!
형식적으로는 공개 관점에서 동치인 임의의 초기 상태 `s`과 `t`를 변환했을 때, 최종 상태 `f s`와 `f t` 역시 공개
관점에서 동치이면 상태 변환기 `f`가 *비간섭성*을 만족한다고 한다.

이 조건은 공개 변수의 최종값이 공개 변수의 초기값에만 의존하고 비밀 변수의 초기값에는 의존하지 않는다는 뜻이다.
`pub_equiv L s t`는 비밀 변수의 초기값이 달라도 된다고 허용한다. 그래도 `pub_equiv L (f s) (f t)`가 요구하듯
공개 변수의 최종값은 달라지지 않아야 한다.

첫 번째 예로, 상태를 그대로 돌려주는 항등 변환기는 비간섭성을 만족한다.
-/

def tid (s : State) := s

theorem noninterferent_tid (L : LabelMap) : noninterferent_state L tid := fun _ _ h => h

/-!
예를 더 쓰려면 상태를 갱신하는 연산이 필요하다. `update_state s x v`는 `x`를 `v`로 보내고 나머지 변수에서는 `s`와
일치하는 상태다. `Maps` 장에서 `x !→ v; s`로 쓰던 연산이다. 본문에서는 이름이 문자열 `"X"`인 변수를
간단히 `X`로 쓴다.
-/

def update_state (s : State) (x : String) (v : Nat) : State := fun y => if y = x then v else s y

/-!
공개 변수 `X`에 상수 `c`를 대입하는 변환기도 비간섭성을 만족한다.
-/

def tconstX (c : Nat) (s : State) := update_state s "X" c

/-!
이 예와 이어지는 예에서는 변수의 라벨을 `LXP`로 고정한다. `X`만 공개 변수이고 나머지 변수는 모두 비밀이다.
-/

def LXP (x : String) : Label := if x = "X" then .low else .high

/-!
`tconstX`가 라벨 맵 `LXP`에 대해 비간섭성을 만족함을 보이기 전에 `LXP`에 관한 보조정리 하나를 증명하자.
-/

theorem LXP_public (x : String) : LXP x = .low → x = "X" := by
  by_cases hx : x = "X" <;> simp [LXP, hx]

/-!
위 증명에서 `by_cases hx : x = "X"`는 `x`가 `"X"`와 같은지에 따라 경우를 나눈다. 같으면 목표가 `hx`에서 바로 나온다.
다르면 `simp`가 `hx`를 이용해 `LXP x`를 `.high`로 계산하므로 가설 `LXP x = .low`가 성립할 수 없다.

이제 `tconstX`의 비간섭성 증명으로 돌아가자.
-/

theorem noninterferent_tconstX (c : Nat) : noninterferent_state LXP (tconstX c) := by
  intro s t _ x hx
  simp [tconstX, update_state, LXP_public x hx]

/-!
#### 연습문제: 별 2개, 표준 (noninterferent_tincX)

`pub_equiv` 가설을 이용해 `X`를 1 증가시키는 변환기가 비간섭성을 만족함을 증명하라.
-/

def tincX (s : State) := update_state s "X" (s "X" + 1)

theorem noninterferent_tincX : noninterferent_state LXP tincX := by
  sorry

/-!
#### 연습문제: 별 2개, 표준 (noninterferent_tincY)

`Y`를 1 증가시키면 공개 변수 `X`의 값은 그대로다. 이를 이용해 이 변환기도 비간섭성을 만족함을 증명하라.
-/

def tincY (s : State) := update_state s "Y" (s "Y" + 1)

theorem noninterferent_tincY : noninterferent_state LXP tincY := by
  sorry

/-!
`Y`의 비밀값을 공개 변수 `X`에 복사하는 변환기는 안전하지 않다.
-/

def tYtoX (s : State) := update_state s "X" (s "Y")

/-!
아래 증명에 사용할 간단한 보조정리부터 증명하자.
-/

theorem LXPX : LXP "X" = .low := rfl

/-!
비밀 변수 `Y`의 값이 서로 다른 두 상태 `s`와 `t`를 고른다. 두 상태는 `LXP`에 대해 동치이므로 가설 `h`에 대입할 수 있다.
그러면 `s "Y"`와 `t "Y"`가 같다는 결론, 곧 `0 = 1`이 나와 모순이다.
-/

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

/-!
위 증명에 쓴 `let` 전술은 복잡한 식에 이름을 붙여 증명을 읽고 다루기 쉽게 해 준다. 특히 특정 값을 골라 구체적인 반례를
만들 때 편리하다. `have`와 달리 `let`으로 붙인 이름은 그 값이 계속 보인다. 그래서 `rfl`도, `bad`에 적은 타입도 `s`와
`t`의 값을 계산해 확인할 수 있다.
-/

/-!
#### 연습문제: 별 3개, 표준 (interferent_tXtimesYtoX)

`X`와 `Y`를 곱해 그 결과를 `X`에 저장하는 변환기도 안전하지 않음을 증명하라. `Y`가 비밀 변수라는 점에 주목하라.
-/

def tXtimesYtoX (s : State) := update_state s "X" (s "X" * s "Y")

theorem interferent_tXtimesYtoX : ¬ noninterferent_state LXP tXtimesYtoX := by
  sorry

/-!
### 두 비간섭성 정의의 관계

지금 정의한 `noninterferent_state`는 `State → State` 타입의 함수에 적용한다.

처음에 정의한 `noninterferent`는 두 입력을 받아 순서쌍을 반환하는 함수를 다루었다.

`noninterferent_state`와 원래 정의 `noninterferent`가 동치임을 증명할 수 있다. 이를 위해 상태를 분리하고
병합하는 함수와 몇 가지 보조정리가 필요하다.

`split_state`와 `merge_states`를 정의하는 방식은 고차 함수로 프로그램을 작성하는 좋은 예다. 『논리적 기초』의
`Maps` 장에서 비슷한 예를 더 살펴볼 수 있다.

`split_state`는 상태 `s`에서 `L x`가 인자로 받은 라벨 `l`과 다른 변수 `x`의 값을 0으로 바꾼다. 따라서
`split_state s L .low`는 공개 변수만 그대로 두고 비밀 변수는 0으로 만든다. 반대로 `split_state s L .high`는 비밀
변수만 그대로 두고 공개 변수를 0으로 만든다.
-/

def split_state (s : State) (L : LabelMap) (l : Label) : State :=
  fun x => if L x = l then s x else 0

/-!
`merge_states`는 두 상태 `ps`와 `ss`를 받아 새 상태를 만든다. 공개 변수의 값은 `ps`에서 가져오고 비밀 변수의
값은 `ss`에서 가져온다.
-/

def merge_states (ps ss : State) (L : LabelMap) : State :=
  fun x => if L x = .low then ps x else ss x

/-!
`merge_states`와 `split_state`를 사용하면 병합된 상태를 다루는 상태 변환기를 분리된 상태를 다루는 함수로 바꿀 수
있다. 이렇게 얻은 함수에 원래 정의 `noninterferent`를 적용할 것이다.
-/

def split_state_fun (L : LabelMap) (f : State → State) (ps ss : State) :=
  let ms := f (merge_states ps ss L)
  (split_state ms L .low, split_state ms L .high)

/-!
`noninterferent_state`와 원래 정의 `noninterferent`의 동치를 보이기 위한 준비 과정은 다소 기계적이다. 처음 읽을
때는 `noninterferent_state_ni`의 명제로 바로 넘어가도 된다.
-/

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

/-!
상태는 함수이므로 두 상태가 같음을 보이려면 모든 변수에서 값이 같음을 보이면 된다. `funext x` 전술이 이 단계를 맡는다.
이 전술이 적용하는 함수 외연성 정리 `funext`는 Lean 라이브러리에서 공리 `Quot.sound`로 증명한 것이다.
-/

theorem merge_states_split_state (s : State) (L : LabelMap) :
    merge_states (split_state s L .low) (split_state s L .high) L = s := by
  funext x
  cases hx : L x <;> simp [merge_states, split_state, hx]

/-!
이제 `noninterferent_state`와 `noninterferent`가 동치라고 말하는 정리를 쓸 수 있다.
-/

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

/-!
## 상태 변환기의 안전한 다중 실행

앞에서 정의한 `split_state`와 `merge_states`를 사용하면 상태 변환기에도 SME를 적용할 수 있다. 공개 변수의
최종값은 `f`를 처음 실행할 때 얻는다. 이 실행에 앞서 `split_state`로 모든 비밀 변수의 값을 0으로 바꾼다.
-/

def sme_state (f : State → State) (L : LabelMap) (s : State) : State :=
  merge_states (f (split_state s L .low)) (f s) L

/-!
구체적인 예는 아래에서 살펴보고, 먼저 `sme`에 대해 보였던 두 정리를 `sme_state`에 대해서도 증명하자. 첫 번째는
비간섭성이다.
-/

theorem noninterferent_sme_state (L : LabelMap) (f : State → State) :
    noninterferent_state L (sme_state f L) := by
  intro s t h
  have heq := funext ((pub_equiv_split_iff L s t).mp h)
  unfold sme_state
  rw [heq]
  exact pub_equiv_merge_states _ _ _ _

/-!
두 번째 성질인 투명성을 증명하려면 보조정리가 몇 개 더 필요하다.
-/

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

/-!
`sme_state`의 예를 살펴보기 전에 보조정리를 몇 개 더 증명하자. 이 정리들을 사용하면 매번 `merge_states`와
`split_state`의 정의를 직접 펼치지 않고도 추론할 수 있다.

처음 두 정리는 `split_state _ _ .low`의 동작을 설명한다. 공개 변수는 그대로 두고 비밀 변수의 값은 0으로 만든다.
-/

theorem split_state_public_id (s : State) (L : LabelMap) (x : String) (hx : L x = .low) :
    split_state s L .low x = s x := by simp [split_state, hx]

theorem split_state_secret_zero (s : State) (L : LabelMap) (x : String) (hx : L x = .high) :
    split_state s L .low x = 0 := by simp [split_state, hx]

/-!
다음 두 보조정리는 공개 변수를 갱신하면 `merge_states`의 결과가 어떻게 달라지는지 보여 준다. 병합할 때 공개
변수는 첫 번째 인자에서, 비밀 변수는 두 번째 인자에서 가져온다. 따라서 첫 번째 인자의 _공개_ 변수 `x`를 갱신하면
그 값은 병합한 뒤에도 남는다.
-/

theorem merge_states_update_pub_fst (L : LabelMap) (x : String) (v : Nat) (s t : State)
    (hx : L x = .low) :
    merge_states (update_state s x v) t L = update_state (merge_states s t L) x v := by
  funext y
  by_cases hy : y = x <;> simp [merge_states, update_state, hy, hx]

/-!
반대로 두 번째 인자의 공개 변수 `x`를 갱신해도 병합 결과에는 영향이 없다. 공개 변수의 값은 여기서 읽지 않기
때문이다.
-/

theorem merge_states_update_pub_snd (L : LabelMap) (x : String) (v : Nat) (s t : State)
    (hx : L x = .low) : merge_states s (update_state t x v) L = merge_states s t L := by
  funext y
  by_cases hy : y = x <;> simp [merge_states, update_state, hy, hx]

/-!
첫 번째 인자의 _비밀_ 변수 `x`를 갱신해도 마찬가지다. 첫 번째 인자에서 가져오는 값은 공개 변수뿐이다.
-/

theorem merge_states_update_sec_fst (L : LabelMap) (x : String) (v : Nat) (s t : State)
    (hx : L x = .high) : merge_states (update_state s x v) t L = merge_states s t L := by
  funext y
  by_cases hy : y = x <;> simp [merge_states, update_state, hy, hx]

/-!
두 번째 인자의 비밀 변수 `x`를 갱신하면 그 값은 병합 결과에 남는다.
-/

theorem merge_states_update_sec_snd (L : LabelMap) (x : String) (v : Nat) (s t : State)
    (hx : L x = .high) :
    merge_states s (update_state t x v) L = update_state (merge_states s t L) x v := by
  funext y
  by_cases hy : y = x <;> simp [merge_states, update_state, hy, hx]

/-!
앞의 정리들을 조합하면 실제로 자주 만나는 경우도 다룰 수 있다. 두 실행 _모두_ 같은 변수 `x`를 갱신하지만
대입하는 값은 서로 다를 수 있다. `x`가 공개 변수이면 병합 결과에는 첫 번째 인자의 값이 남는다.
-/

theorem merge_states_update_pub (L : LabelMap) (x : String) (v w : Nat) (s t : State)
    (hx : L x = .low) :
    merge_states (update_state s x v) (update_state t x w) L = update_state (merge_states s t L) x v := by
  rw [merge_states_update_pub_fst _ _ _ _ _ hx, merge_states_update_pub_snd _ _ _ _ _ hx]

/-!
`x`가 비밀 변수이면 두 번째 인자의 값이 남는다.
-/

theorem merge_states_update_sec (L : LabelMap) (x : String) (v w : Nat) (s t : State)
    (hx : L x = .high) :
    merge_states (update_state s x v) (update_state t x w) L = update_state (merge_states s t L) x w := by
  rw [merge_states_update_sec_fst _ _ _ _ _ hx, merge_states_update_sec_snd _ _ _ _ _ hx]

/-!
마지막 보조정리는 _공개_ 변수 `x` 하나만 갱신하는 변환기에 `sme_state`를 적용한 결과를 설명한다. `x`에 대입할
값을 계산할 때는 전체 상태 `s`에서 공개 부분만 남긴 `split_state s L .low`를 사용한다. 이렇게 SME는 공개 출력이
비밀 입력에 의존하지 않게 한다. 위의 보조정리들을 쓰면 `merge_states`의 정의를 펼칠 필요 없이 식을 다시 쓰는
것만으로 증명할 수 있다.
-/

theorem sme_state_update_pub (x : String) (e : State → Nat) (L : LabelMap) (s : State)
    (hx : L x = .low) :
    sme_state (fun t => update_state t x (e t)) L s = update_state s x (e (split_state s L .low)) := by
  unfold sme_state
  rw [merge_states_update_pub _ _ _ _ _ _ hx, merge_state_pub_equiv L s _ (pub_equiv_split_state L s)]

/-!
다음 예는 `sme_state`가 안전하지 않은 변환기의 동작을 어떻게 바꾸어 안전하게 만드는지 보여 준다.

공개 실행에서는 비밀 변수의 값을 0으로 바꾼 상태에서 `Y`를 읽으므로 `X`에 `0`을 대입한다.
-/

theorem sme_state_tYtoX : sme_state tYtoX LXP = tconstX 0 := by
  funext s
  exact sme_state_update_pub "X" (fun t => t "Y") LXP s LXPX

/-!
#### 연습문제: 별 3개, 표준 (sme_state_tXplusYtoX)

다음 변환기에 `sme_state`를 적용하면 항등 변환기가 됨을 보여라. 위의 증명처럼 모든 정의를 펼치지 않고 앞에서
얻은 보조정리를 사용하면 편리하다.
-/

def tXplusYtoX (s : State) := update_state s "X" (s "X" + s "Y")

theorem sme_state_tXplusYtoX : sme_state tXplusYtoX LXP = tid := by
  sorry

/-!
### 선택: `sme`와 `sme_state`의 관계

`sme`와 `sme_state`의 관계도 형식적으로 보일 수 있다. 증명 과정에는 세부 사항이 많으므로 결과가 궁금하다면 이
절의 마지막 두 정리로 바로 넘어가도 된다.
-/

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

/-!
먼저 `split_state_fun`을 이용해 `sme`와 `sme_state`의 관계를 보인다.
-/

theorem split_sme_state_sme (L : LabelMap) (f : State → State) :
    split_state_fun L (sme_state f L) = sme (fun _ => 0) (split_state_fun L f) := by
  funext p s
  apply Prod.ext <;> simp [split_state_fun, sme_state, sme, split_merge_split_public,
    split_merge_split_secret, ← split_merge_public]

/-!
이번에는 `merge_state_fun`을 이용해 `sme`와 `sme_state`의 관계를 보인다.
-/

def merge_state_fun (L : LabelMap) (f : State → State → State × State) (s : State) : State :=
  let parts := f (split_state s L .low) (split_state s L .high)
  merge_states parts.1 parts.2 L

theorem merge_sme_state_sme (L : LabelMap) (f : State → State → State × State) :
    sme_state (merge_state_fun L f) L = merge_state_fun L (sme (fun _ => 0) f) := by
  funext s x
  cases hx : L x <;>
    simp [sme_state, merge_state_fun, merge_states, sme, hx, split_state_idem,
      split_state_orthogonal s L .low .high (by decide)]

/-!
## 반복문이 없는 Imp 프로그램의 비간섭성

이제 Lean 함수 대신 작은 명령형 언어 Imp의 프로그램을 다룬다. 언어는 여기서 다시 정의한다. `Imp` 장에서처럼 식과 명령은
평범한 귀납적 타입 `AExp`, `BExp`, `Command`다. 명령은 생성자로 직접 쓰고, 각 정의 앞의 설명에 익숙한 구문으로 된
프로그램을 함께 싣는다. `minus`는 `Nat`의 뺄셈이므로 0보다 작아지지 않는다.
-/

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

/-!
`Imp`에서 ‘실패한 시도’로 소개한 평가 함수도 반복문이 없는 프로그램에서는 잘 동작한다. 이 함수를 사용하면 각 Imp
명령을 해석하는 상태 변환기를 쉽게 정의할 수 있다.

`loop`의 결과로 상태를 그대로 돌려주는 부분은 임시로 넣은 잘못된 정의다.
-/

def cinterp : Command → State → State
  | .skip, s => s
  | .assign x a, s => update_state s x (aeval s a)
  | .seq c d, s => cinterp d (cinterp c s)
  | .branch b c d, s => if beval s b then cinterp c s else cinterp d s
  | .loop _ _, s => s

/-!
반복문이 없는 명령 `c`를 `cinterp`로 해석하면 상태 변환기를 얻는다. 이 변환기가 공개 관점에서 동치인 상태들을
다시 공개 관점에서 동치인 상태들로 보낸다면 `c`는 비간섭성을 만족한다.
-/

def noninterferent_no_while (L : LabelMap) (c : Command) := noninterferent_state L (cinterp c)

/-!
이 정의를 사용해 다음 명령이 비간섭성을 만족함을 증명할 수 있다.

```
X := X+1;
Y := (X-1)+Y*2
```
-/

def secure_com : Command :=
  .seq (.assign "X" (.plus (.var "X") (.num 1)))
       (.assign "Y" (.plus (.minus (.var "X") (.num 1)) (.mult (.var "Y") (.num 2))))

/-!
`LXP`에서 공개 변수는 `X`뿐이므로 `X`만 살펴보면 된다. `cinterp`로 실행해 보면 `X`의 최종값은 초기값에 `1`을 더한 값이고,
`change` 전술은 목표를 이 모양으로 바꾸어 쓴다. 마지막으로 두 상태가 공개 관점에서 동치이므로 `s "X" = t "X"`를 얻는다.
-/

theorem noninterferent_secure_com : noninterferent_no_while LXP secure_com := by
  intro s t h x hx
  rw [LXP_public x hx]
  change s "X" + 1 = t "X" + 1
  rw [h "X" LXPX]

/-!
#### 연습문제: 별 2개, 표준 (noninterferent_secure_ex1)

```
Y := Y - 1;
X := 1
```
-/

def secure_ex1 : Command := .seq (.assign "Y" (.minus (.var "Y") (.num 1))) (.assign "X" (.num 1))

theorem noninterferent_secure_ex1 : noninterferent_no_while LXP secure_ex1 := by
  sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (noninterferent_secure_ex2)

```
if X = 0 then X := X + 5
else Y := X
end
```
-/

def secure_ex2 : Command := .branch (.eq (.var "X") (.num 0))
  (.assign "X" (.plus (.var "X") (.num 5))) (.assign "Y" (.var "X"))

theorem noninterferent_secure_ex2 : noninterferent_no_while LXP secure_ex2 := by
  sorry

/-!
이번에는 안전하지 않은 명령을 두 개 살펴보자.

```
X := Y+1;          -- bad explicit flow!
Y := (X-1)+Y*2
```
-/

def insecure_com1 : Command :=
  .seq (.assign "X" (.plus (.var "Y") (.num 1)))
       (.assign "Y" (.plus (.minus (.var "X") (.num 1)) (.mult (.var "Y") (.num 2))))

/-!
*명시적 흐름*은 앞의 대입 `X := Y+1`처럼 비밀 변수에 의존하는 식을 공개 변수에 직접 대입할 때 생긴다. 이런
흐름은 자동으로 찾아내기 비교적 쉽다. 이 예는 간단한 오염 추적만으로도 발견할 수 있다.

`insecure_com1`이 안전하지 않음을 증명하자.

공개 관점에서 동치이지만 비밀 변수 `Y`의 값이 다른 두 상태 `s`와 `t`를 고른다. 실행해 보면 `X`의 최종값이 `Y`의 초기값에
따라 달라진다. `s`에서 시작하면 `1`이고 `t`에서 시작하면 `2`인데, `h`에 따르면 두 값이 같아야 하므로 모순이다.
-/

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

/-!
#### 연습문제: 별 2개, 표준 (interferent_insecure_com_explicit)

```
X := Y * X;        -- bad explicit flow!
Y := Y - 1
```
-/

def insecure_com_explicit : Command :=
  .seq (.assign "X" (.mult (.var "Y") (.var "X"))) (.assign "Y" (.minus (.var "Y") (.num 1)))

theorem interferent_insecure_com_explicit : ¬ noninterferent_no_while LXP insecure_com_explicit := by
  sorry

/-!
*암시적 흐름*도 비간섭성을 깨뜨릴 수 있다. 명시적 흐름에서는 비밀값이 대입할 식에 나타나지만, 암시적 흐름에서는
프로그램이 어떤 제어 경로를 택했는지에 따라 비밀 정보가 드러난다. 간단한 예를 보자.

```
if Y = 0 then Y := 42
else X := X+1      -- bad implicit flow!
end
```
-/

def insecure_com2 : Command := .branch (.eq (.var "Y") (.num 0))
  (.assign "Y" (.num 42)) (.assign "X" (.plus (.var "X") (.num 1)))

/-!
여기서 `X`에 대입하는 식 `X+1` 자체는 공개 정보다. 하지만 비밀 조건 `Y = 0`에 따라 분기한 뒤 이 대입을
실행하므로 `Y`의 값에 관한 정보가 간접적으로 드러난다. 공격자는 `X`가 증가한 것을 보고 `Y`의 초기값이 `0`이
아니었다고 추론할 수 있다.

`insecure_com1`과 같은 방식으로 증명할 수 있다. 이번에는 `X`의 최종값이 한 실행에서는 `0`이고 다른 실행에서는 `1`이다.
-/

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

/-!
#### 연습문제: 별 3개, 표준 (interferent_insecure_com_implicit)

```
if Y = 42 then X := X - 1      -- bad implicit flow!
else Y := 2 * Y
end
```
-/

def insecure_com_implicit : Command := .branch (.eq (.var "Y") (.num 42))
  (.assign "X" (.minus (.var "X") (.num 1))) (.assign "Y" (.mult (.num 2) (.var "Y")))

theorem interferent_insecure_com_implicit : ¬ noninterferent_no_while LXP insecure_com_implicit := by
  sorry

/-!
명시적 흐름과 암시적 흐름은 `StaticIFC` 장에서 다시 다룬다.

## 선택: 반복문이 없는 Imp 프로그램의 SME

이처럼 안전하지 않은 프로그램에 `sme_state`를 적용하면 비간섭성을 만족하는 상태 변환기를 얻는다. 이 변환기는
비밀값을 모두 0으로 바꾼 상태와 원래 입력 상태에서 프로그램을 한 번씩 실행한 뒤 두 최종 상태를 병합한다.
-/

def sme_no_while (c : Command) (L : LabelMap) := sme_state (cinterp c) L

/-!
프로그램에 `sme_no_while`을 적용해 얻는 결과는 상태 변환기다.

`sme_no_while`로 얻은 상태 변환기의 비간섭성과 투명성은 `sme_state`에 대해 이미 증명한 비간섭성 정리와 투명성
정리에서 따라온다.
-/

theorem noninterferent_sme_no_while (c : Command) (L : LabelMap) :
    noninterferent_state L (sme_no_while c L) := noninterferent_sme_state _ _

theorem transparent_sme_no_while (c : Command) (L : LabelMap) (h : noninterferent_no_while L c)
    (s : State) : cinterp c s = sme_no_while c L s := transparent_sme_state _ _ h _

/-!
이제 `sme_no_while`이 안전하지 않은 명령의 동작을 구체적으로 어떻게 바꾸는지 살펴보자.

`insecure_com1`에 적용하면 다음 프로그램처럼 동작한다. 명시적 흐름은 사라졌지만 `Y`를 계산하는 방법은 달라져야 한다.

```
X := 1;
Y := Y*3
```
-/

def secure_com1 : Command :=
  .seq (.assign "X" (.num 1)) (.assign "Y" (.mult (.var "Y") (.num 3)))

/-!
두 실행 모두 비밀 변수 `Y`를 갱신하고, 병합할 때는 비밀 실행에서 얻은 값을 취한다. 공개 변수 `X`도 두 실행에서 모두
갱신되는데, 이번에는 공개 실행에서 얻은 값을 취한다. 공개 부분만 남긴 상태와 `st`를 병합하면 다시 `st`가 된다. 그러면
양쪽 모두 `st`에서 `X`와 `Y`를 갱신한 상태가 된다. `X`의 값은 양쪽 다 `1`이고, `Y`의 두 값이 같다는 것은 `omega`로
보인다.
-/

theorem sme_insecure_com1 : sme_no_while insecure_com1 LXP = cinterp secure_com1 := by
  funext st
  simp only [sme_no_while, sme_state, insecure_com1, secure_com1, cinterp]
  rw [merge_states_update_sec _ _ _ _ _ _ rfl, merge_states_update_pub _ _ _ _ _ _ rfl,
    merge_state_pub_equiv _ _ _ (pub_equiv_split_state _ _)]
  congr 1
  simp [aeval, update_state]
  omega

/-!
위 예에서 보듯 `sme_no_while`의 효과를 실행 전에 예측하기는 쉽지 않다. 이 동작을 단순히 원래 명령의 구문을
바꾸는 것으로 설명할 수는 없다.

다른 예를 하나 더 보자.

```
if Y = 0 then X := 42      -- bad implicit flow!
else X := X + 1            -- bad implicit flow!
end
```
-/

def insecure_com2' : Command := .branch (.eq (.var "Y") (.num 0))
  (.assign "X" (.num 42)) (.assign "X" (.plus (.var "X") (.num 1)))

/-!
이 프로그램은 `X := 42`처럼 동작한다. 분기하지 않으므로 암시적인 정보 흐름도 없다.
-/

def secure_com2' : Command := .assign "X" (.num 42)

/-!
공개 실행에서는 `Y = 0`이므로 `then` 분기를 택한다. 비밀 실행에서는 `st "Y"`에 따라 분기한다. 어느 경우든 두 실행 모두
`X`를 갱신하고, 병합 결과에는 공개 실행의 값 `42`가 남는다.
-/

theorem sme_insecure_com2' : sme_no_while insecure_com2' LXP = cinterp secure_com2' := by
  funext st
  have hpub : cinterp insecure_com2' (split_state st LXP .low) =
      update_state (split_state st LXP .low) "X" 42 := rfl
  simp only [sme_no_while, sme_state, hpub]
  simp only [insecure_com2', secure_com2', cinterp]
  split <;>
    rw [merge_states_update_pub _ _ _ _ _ _ rfl,
      merge_state_pub_equiv _ _ _ (pub_equiv_split_state _ _)] <;> rfl

/-!
위에서는 설명을 간단히 하려고 변형한 프로그램 `insecure_com2'`를 사용했다. 그렇다면 _원래_ 프로그램
`insecure_com2`에 `sme_no_while`을 적용하면 어떻게 될까?

```
if Y = 0 then Y := 42      -- updating Y here
else X := X+1              -- bad implicit flow!
end
```

조금 더 까다롭지만 `sme_no_while`의 효과를 한 프로그램으로 나타내는 일반적인 방법이 있다. _자기
합성_([Barthe et al 2004], `Bib` 참고)에서 아이디어를 빌려 원래 프로그램의 두 실행을 한 프로그램 안에 담는다.
여기서는 `sme_no_while`이 수행하는 두 실행을 담으면 된다. 먼저 원래 초기 상태로 비밀 실행을 하고, 다음에는 비밀
변수의 값을 0으로 바꾸어 공개 실행을 한다. 마지막으로 두 실행의 결과를 병합한다.

```
pX := X;                   -- save the initial values of public variables
if Y = 0 then Y := 42      -- run the original program to simulate the secret run
else X := X+1 end;         -- (this X is later overwritten)
pY := 0;                   -- zero the p-version of secret variables
if pY = 0 then pY := 42    -- simulate the public run using the p-variables
else pX := pX+1 end;       -- (the branching is on pY)
X := pX                    -- merge the results of the two runs
```

프로그램은 먼저 공개 변수의 초기값을 복사해 두고, 원래 프로그램을 그대로 실행해 비밀 실행을 재현한다. 이어서 비밀 변수의
`p` 사본을 0으로 만든 뒤 `p` 변수들로 공개 실행을 재현한다. 이때는 `pY`의 값을 기준으로 분기한다. 마지막으로 두 실행의
결과를 병합한다.
-/

def secure_com2 : Command :=
  .seq (.assign "pX" (.var "X"))
    (.seq (.branch (.eq (.var "Y") (.num 0))
        (.assign "Y" (.num 42)) (.assign "X" (.plus (.var "X") (.num 1))))
      (.seq (.assign "pY" (.num 0))
        (.seq (.branch (.eq (.var "pY") (.num 0))
            (.assign "pY" (.num 42)) (.assign "pX" (.plus (.var "pX") (.num 1))))
          (.assign "X" (.var "pX")))))

/-!
간단한 언어인 Imp에서는 `pX`와 `pY`를 원래 상태로 복원할 방법이 없다. 따라서 아래 동치 정리는 이 두 변수의
최종값이 다를 수 있음을 반영해야 한다. 앞에서 사용한 `pub_equiv`를 다시 이용하면 된다.
-/

def psecret (x : String) : Label := if x = "pX" ∨ x = "pY" then .high else .low

/-!
먼저 좌변만 따로 계산한다. 공개 실행은 `then` 분기를 택해 비밀 변수 `Y`를 갱신한다. 병합할 때 비밀 변수는 비밀 실행의
값을, 공개 변수는 공개 실행의 값을 취하므로 앞의 `merge_states_update_*` 정리들을 다시 쓸 수 있다.
-/

theorem sme_insecure_com2_eval (st : State) :
    sme_no_while insecure_com2 LXP st = if st "Y" = 0 then update_state st "Y" 42 else st := by
  have hpub : cinterp insecure_com2 (split_state st LXP .low) =
      update_state (split_state st LXP .low) "Y" 42 := rfl
  simp only [sme_no_while, sme_state, hpub]
  by_cases hY : st "Y" = 0
  · have hsec : cinterp insecure_com2 st = update_state st "Y" 42 := by
      simp [insecure_com2, cinterp, beval, aeval, hY]
    rw [hsec, ite_eq_left hY, merge_states_update_sec _ _ _ _ _ _ rfl,
      merge_state_pub_equiv _ _ _ (pub_equiv_split_state _ _)]
  · have hsec : cinterp insecure_com2 st = update_state st "X" (st "X" + 1) := by
      simp [insecure_com2, cinterp, beval, aeval, hY]
    rw [hsec, ite_eq_right hY, merge_states_update_sec_fst _ _ _ _ _ rfl,
      merge_states_update_pub_snd _ _ _ _ _ rfl,
      merge_state_pub_equiv _ _ _ (pub_equiv_split_state _ _)]

/-!
이제 보조 비밀 변수 `pX`와 `pY`에도 값을 쓰는 `secure_com2`와 비교하면 된다. 이 부분은 변수를 하나씩 확인하면 된다.
`st "Y" = 0`인지에 따라 나눈 다음, `x`가 `X`인지 `Y`인지에 따라 다시 나눈다.
-/

theorem sme_insecure_com2 (st : State) :
    pub_equiv psecret (sme_no_while insecure_com2 LXP st) (cinterp secure_com2 st) := by
  intro x hx
  have hp : x ≠ "pX" ∧ x ≠ "pY" := by simpa [psecret] using hx
  rw [sme_insecure_com2_eval]
  by_cases hY : st "Y" = 0 <;> by_cases h1 : x = "X" <;> by_cases h2 : x = "Y" <;>
    simp_all [secure_com2, cinterp, beval, aeval, update_state]

/-!
위에서 만든 `secure_com2`를 좀 더 최적화하면 `sme_no_while`이 `insecure_com2`의 동작을 어떻게 바꾸는지
분명해진다.

```
if Y = 0 then Y := 42
else skip                  -- implicit flow gone
end
```
-/

def secure_com2_simple : Command :=
  .branch (.eq (.var "Y") (.num 0)) (.assign "Y" (.num 42)) .skip

theorem sme_insecure_com2_simple :
    sme_no_while insecure_com2 LXP = cinterp secure_com2_simple := by
  funext st
  rw [sme_insecure_com2_eval]
  simp [secure_com2_simple, cinterp, beval, aeval]

/-!
앞서 `secure_com2`를 만들 때 자기 합성([Barthe et al 2004], `Bib` 참고)을 이용했다. 자기 합성과 이를 일반화한
_곱 프로그램_([Barthe et al 2011], `Bib` 참고)은 그 자체로 활용 범위가 넓다. 예를 들어 관계적 호어 논리로
증명하는 관계적 성질을 표준 호어 논리로 증명할 수 있는 성질로 환원할 때 쓸 수 있다. 여기서는 더 다루지 않는다.

## 반복문이 있는 Imp 프로그램의 비간섭성

반복문이 있으면 명령을 상태 변환 함수로 볼 수 없으므로 평가 관계를 사용해 비간섭성을 정의해야 한다. `CEval c s t`는 상태
`s`에서 `c`를 실행하면 상태 `t`에서 끝날 수 있다는 뜻이다.
-/

inductive CEval : Command → State → State → Prop where
  | skip : CEval .skip s s
  | assign : CEval (.assign x e) s (update_state s x (aeval s e))
  | seq : CEval a s t → CEval b t u → CEval (.seq a b) s u
  | ifTrue : beval s b = true → CEval a s t → CEval (.branch b a c) s t
  | ifFalse : beval s b = false → CEval c s t → CEval (.branch b a c) s t
  | whileFalse : beval s b = false → CEval (.loop b c) s s
  | whileTrue : beval s b = true → CEval c s t → CEval (.loop b c) t u → CEval (.loop b c) s u

/-!
정의는 임의의 평가 관계 `R`에 대해 쓴다. 뒤에서 `CEval`뿐 아니라 안전한 다중 실행을 나타내는 관계에도 적용할 것이기
때문이다. `CEval`에 적용한 경우가 `noninterferent_com`이다.
-/

def noninterferent_com_R (R : Cmd → State → State → Prop) (L : LabelMap) (c : Cmd) :=
  ∀ s t s' t', pub_equiv L s t → R c s s' → R c t t' → pub_equiv L s' t'

abbrev noninterferent_com := noninterferent_com_R CEval

/-!
새 정의에 맞추어 `secure_com`의 비간섭성을 다시 증명하자.

증명은 같지만 먼저 두 실행을 분해해야 한다. `CEval (.seq a b) s u`의 유도에 `cases`를 적용하면 그 결론을 만들 수 있는
생성자만 남고, 최종 상태는 유도에서 정해지는 상태로 바뀐다.
-/

theorem noninterferent_secure_com_a_bit_harder : noninterferent_com LXP secure_com := by
  intro s t s' t' h hs ht x hx
  rw [LXP_public x hx]
  cases hs with
  | seq hs₁ hs₂ =>
    cases hs₁
    cases hs₂
    cases ht with
    | seq ht₁ ht₂ =>
      cases ht₁
      cases ht₂
      change s "X" + 1 = t "X" + 1
      rw [h "X" LXPX]

/-!
반복문을 살펴보기 전에, 반복문이 없는 간단한 프로그램 두 개에 새 정의 `noninterferent_com`을 적용해 보자.
-/

/-!
#### 연습문제: 별 2개, 표준 (noninterferent_incX)

`X := X + 1`
-/

theorem noninterferent_incX : noninterferent_com LXP (.assign "X" (.plus (.var "X") (.num 1))) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준 (interferent_YtoX_com)

`X := Y`
-/

theorem interferent_YtoX_com : ¬ noninterferent_com LXP (.assign "X" (.var "Y")) := by
  sorry

/-!
새 정의는 while 반복문의 의미를 제대로 반영하므로 반복문이 있는 프로그램의 비간섭성도 다룰 수 있다.

예를 들어 `Imp`의 `subtract_slowly`가 `Z`의 초기값을 `X`로 유출하지 않음을 보일 수 있다.

```
while X <> 0 do
  Z := Z - 1;
  X := X - 1
end
```
-/

def subtract_slowly_body : Command :=
  .seq (.assign "Z" (.minus (.var "Z") (.num 1))) (.assign "X" (.minus (.var "X") (.num 1)))

def subtract_slowly : Command := .loop (.neq (.var "X") (.num 0)) subtract_slowly_body

/-!
이 예에서는 `X`의 최종값이 언제나 `0`이라는 사실을 이용한다. 더 일반적으로 `while` 반복문은 조건이 거짓이
되어야만 종료할 수 있다.

반복문의 평가에 대한 귀납법으로 증명한다. `induction` 전술을 쓰려면 명령이 변수여야 하므로, 보조정리에서는 임의의 명령
`c`와 등식 `c = .loop b body`를 함께 둔다. 다른 명령의 경우는 불가능하므로 `cases heq`가 없앤다. `whileFalse`에서는
반복문이 종료했으므로 조건이 거짓이다. `whileTrue`에서는 나머지 반복이 끝난 뒤 조건이 거짓이라는 사실을 귀납 가설로
얻는다.
-/

private theorem ends_with_false_guard {c : Command} {s t : State} (h : CEval c s t) :
    ∀ b body, c = .loop b body → beval t b = false := by
  induction h <;> intro b body heq <;> cases heq
  · assumption
  · rename_i ih
    exact ih _ _ rfl

theorem while_ends_guard_false {b : BExp} {c : Command} {s t : State} (h : CEval (.loop b c) s t) :
    beval t b = false := ends_with_false_guard h b c rfl

/-!
`subtract_slowly`의 반복 조건은 `X ≠ 0`이다. 따라서 반복문이 끝났다면 `X`의 값은 반드시 `0`이다.
-/

theorem subtract_slowly_leaves_X_eq_0 {s t : State} (h : CEval subtract_slowly s t) : t "X" = 0 := by
  simpa [beval, aeval] using while_ends_guard_false h

theorem noninterferent_subtract_slowly_LXP : noninterferent_com LXP subtract_slowly := by
  intro s t u v _ hs ht x hx
  rw [LXP_public x hx, subtract_slowly_leaves_X_eq_0 hs, subtract_slowly_leaves_X_eq_0 ht]

/-!
이번에는 라벨 맵을 `LZP`로 바꾸어 보자. 이때 `subtract_slowly`는 안전하지 않다. 비밀 변수 `X`에 따라 반복 횟수가
정해지고, 반복할 때마다 공개 변수 `Z`가 줄어든다. 따라서 `Z`의 최종값을 통해 `X`의 초기값에 관한 정보가 새어
나간다. 암시적 흐름으로 정보가 유출되는 예다.
-/

def LZP (x : String) : Label := if x = "Z" then .low else .high

theorem LZP_public (x : String) : LZP x = .low → x = "Z" := by
  by_cases hx : x = "Z" <;> simp [LZP, hx]

/-!
`Z = 2`에서 시작하는 두 실행을 비교한다. `X = 1`인 상태 `s`에서는 반복문 본문을 한 번 실행하므로 `Z`가 `1`이 된다. 반면
`X = 0`인 상태 `t`에서는 반복문에 들어가지 않으므로 `Z`가 `2`로 남는다.
-/

theorem interferent_subtract_slowly_LZP : ¬ noninterferent_com LZP subtract_slowly := by
  intro h
  let t : State := update_state (fun _ => 0) "Z" 2
  let s : State := update_state t "X" 1
  have hp : pub_equiv LZP s t := by
    intro x hx
    rw [LZP_public x hx]
    rfl
  have hs : CEval subtract_slowly s (update_state (update_state s "Z" 1) "X" 0) :=
    .whileTrue rfl (.seq .assign .assign) (.whileFalse rfl)
  have ht : CEval subtract_slowly t t := .whileFalse rfl
  have bad : (1 : Nat) = 2 := h s t _ _ hp hs ht "Z" rfl
  contradiction

/-!
#### 연습문제: 별 2개, 표준, 선택 (noninterferent_fact_in_lean_LXP)

연습으로, `X`의 계승을 `Y`에 계산하는 다음 프로그램이 `Y`나 `Z`의 초기값을 `X`로 유출하지 않음을 증명해 보자.

```
Z := X;
Y := 1;
while Z <> 0 do
  Y := Y * Z;
  Z := Z - 1
end
```
-/

def fact_in_lean : Command :=
  .seq (.assign "Z" (.var "X")) (.seq (.assign "Y" (.num 1))
     (.loop (.neq (.var "Z") (.num 0))
       (.seq (.assign "Y" (.mult (.var "Y") (.var "Z")))
             (.assign "Z" (.minus (.var "Z") (.num 1))))))

/-!
그 이유 중 하나는 프로그램이 `X`에 값을 대입하지 않는다는 것이다. 이를 일반화해, 명령이 어떤 변수에도 값을
대입하지 않았다면 그 변수의 값은 그대로라는 사실을 한 번 증명해 두자.
-/

def assigned_in : Command → String → Bool
  | .skip, _ => false
  | .assign x _, y => x == y
  | .seq a b, x | .branch _ a b, x => assigned_in a x || assigned_in b x
  | .loop _ c, x => assigned_in c x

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

/-!
따라서 `fact_in_lean`은 `X`의 값을 바꾸지 않는다. `Z`와 `Y`에만 값을 대입하고 `X`에는 대입하지 않기 때문이다.

`assigned_in fact_in_lean "X"`는 계산하면 `false`가 되므로 두 번째 전제는 `rfl`로 증명된다.
-/

theorem fact_in_lean_preserves_X {s t : State} (h : CEval fact_in_lean s t) : s "X" = t "X" :=
  ceval_preserves_unassigned _ h rfl

theorem noninterferent_fact_in_lean_LXP : noninterferent_com LXP fact_in_lean := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (noninterferent_fact_in_lean_LZP)

같은 `fact_in_lean`은 `Z`만 공개하고 `X`와 `Y`를 비밀로 두는 `LZP`에서도 비간섭성을 만족한다. 다만 `LXP`에서와는
이유가 다르다. 여기서는 `Z`에 실제로 값을 대입하며, `Z := X`는 비밀인 `X`를 그대로 복사하기까지 한다. 하지만
뒤따르는 반복문 `while Z <> 0 do ...; Z := Z - 1 end`이 `Z`를 `0`까지 감소시키므로 비밀값이 무엇이든 최종 `Z`는
`0`이다. `subtract_slowly`가 끝날 때 `X`가 `0`인 것과 비슷하다.
-/

theorem fact_in_lean_leaves_Z_eq_0 {s t : State} (h : CEval fact_in_lean s t) : t "Z" = 0 := by
  cases h with
  | seq _ tail =>
      cases tail with
      | seq _ loopRun => simpa [beval, aeval] using while_ends_guard_false loopRun

theorem noninterferent_fact_in_lean_LZP : noninterferent_com LZP fact_in_lean := by
  sorry

/-!
## 반복문이 있는 Imp 프로그램의 SME

while 반복문이 있을 때는 SME 역시 `CEval`과 비슷한 타입의 관계로 정의해야 한다.
-/

def sme_com (L : LabelMap) (c : Command) (s s' : State) :=
  ∃ ps ss, CEval c (split_state s L .low) ps ∧ CEval c s ss ∧ merge_states ps ss L = s'

/-!
#### 연습문제: 별 2개, 표준 (sme_com_YtoX)

먼저 값을 직접 계산해 보며 `sme_com`이 정보를 유출하는 프로그램의 동작을 어떻게 바꾸는지 살펴보자. SME로
`X := Y`를 실행하면 `X`에는 `0`이 들어간다. 공개 실행에 앞서 비밀 변수 `Y`의 값을 0으로 바꾸기 때문이다.

힌트: `merge_states_update_pub`, `merge_state_pub_equiv`, `pub_equiv_split_state`를 사용하면 정의를 펼치지
않고도 마지막 `merge_states` 목표를 해결할 수 있다.
-/

theorem sme_com_YtoX :
    sme_com LXP (.assign "X" (.var "Y")) (update_state (fun _ => 0) "Y" 5)
       (update_state (update_state (fun _ => 0) "Y" 5) "X" 0) := by
  sorry

/-!
`sme_com`이 안전하다는 명제에는 일반적인 정의 `noninterferent_com_R`을 관계 `sme_com L`에 적용해 쓴다.

`sme_com`의 비간섭성 증명은 앞과 같은 흐름이지만, 이번에는 `CEval`의 결정성을 이용한다. 상태 변환기가 함수라면
입력 하나에 결과 하나만 대응한다는 점이 명백하지만 평가 관계에서는 따로 보여야 한다.
-/

theorem ceval_deterministic {c : Command} {s t u : State} (h : CEval c s t)
    (h' : CEval c s u) : t = u := by
  induction h generalizing u <;> cases h' <;> grind

theorem noninterferent_com_sme (L : LabelMap) (c : Command) :
    noninterferent_com_R (sme_com L) L c := by
  rintro s t _ _ heq ⟨ps, ss, hs, _, rfl⟩ ⟨pt, st, ht, _, rfl⟩
  have hsplit := funext ((pub_equiv_split_iff L s t).mp heq)
  rw [hsplit] at hs
  have hsame := ceval_deterministic hs ht
  subst pt
  exact pub_equiv_merge_states L ps ss st

/-!
비간섭성을 만족하는 프로그램에 대해서도 투명성은 약한 형태만 증명할 수 있다. 그 이유는 뒤에서 살펴볼 비종료에
있다.

구체적으로는 `sme_com`으로 실행이 존재하면 `CEval`로도 실행이 존재한다는 방향만 증명할 수 있다.
-/

theorem somewhat_transparent_sme_com {L : LabelMap} {c : Command}
    (h : noninterferent_com L c) {s s' : State} (run : sme_com L c s s') : CEval c s s' := by
  obtain ⟨ps, ss, hp, hs, rfl⟩ := run
  rw [merge_state_pub_equiv L ss ps (h _ _ _ _ (pub_equiv_split_state L s) hp hs)]
  exact hs

/-!
역방향은 성립하지 않는다. 상태 `s`에서 종료하는 명령이라도 비밀값을 지운 `split_state s L .low`에서 시작하면
종료하지 않을 수 있는데, `sme_com`의 실행을 구성하려면 이 두 번째 실행도 종료해야 한다.

`StaticIFC`의 *프로그램 분할*은 바로 이 한계를 극복한다. 비밀값을 0으로 바꾼 상태에서는 비밀 조건에 따라
실행되는 코드를 제거한 *공개 부분*만 실행한다. 그래서 타입이 올바른 프로그램은 원래 실행이 종료할 때 공개 부분도
종료한다. 분할 실행은 모든 프로그램에 비간섭성을 강제하면서 타입이 올바른 프로그램에 대해서는 *완전한
투명성*까지 보장한다.

그런데 완전히 투명하지는 않더라도 SME를 적용할 수 있고, 반복문이 없을 때 하던 일도 대부분 할 수 있어 보인다.
그렇다면 반복문과 비종료 때문에 달라지는 점은 무엇일까?

비간섭성의 정의를 다시 살펴보면 차이가 드러난다.

```
def noninterferent_com_R (R : Cmd → State → State → Prop) (L : LabelMap) (c : Cmd) :=
  ∀ s t s' t', pub_equiv L s t → R c s s' → R c t t' → pub_equiv L s' t'
```

이 정의는 _종료하는_ 두 실행을 비교한다. 초기 상태에서 공개 변수의 값이 같으면 최종 상태에서도 그 값이 같아야
한다. 공격자가 비종료 여부를 관찰할 수 있다고 보지 않으므로 이를 _종료 비민감 비간섭성_(TINI)이라고 한다.

특히 다음 프로그램은 TINI를 기준으로 보면 _안전하다_.

```
if Y = 0                       -- Y is a secret variable
then while true do skip end    -- if Y = 0 run forever
else skip                      -- if Y <> 0 terminate immediately
end
```
-/

def termination_leak : Command := .branch (.eq (.var "Y") (.num 0)) (.loop .yes .skip) .skip

/-!
이 프로그램은 `X`에 값을 대입하지 않는다. 따라서 `ceval_preserves_unassigned`에 의해, 종료하는 실행에서는 `X`의 값이
그대로다. `Y = 0`인 실행은 종료하지 않으며, 이 정의는 그런 실행에 관해 아무것도 요구하지 않는다.
-/

theorem tini_secure_termination_leak : noninterferent_com LXP termination_leak := by
  intro s t u v heq hs ht x hx
  rw [LXP_public x hx]
  exact (ceval_preserves_unassigned "X" hs rfl).symm.trans
    ((heq "X" LXPX).trans (ceval_preserves_unassigned "X" ht rfl))

/-!
## 종료 민감 비간섭성

비종료를 통해 정보가 새어 나가는 것까지 막으려면 더 강한 보안 조건이 필요하다. 이를 _종료 민감
비간섭성_(TSNI)이라고 하며 다음과 같이 정의한다.
-/

def tsni_com_R (R : Cmd → State → State → Prop) (L : LabelMap) (c : Cmd) :=
  ∀ s t s', R c s s' → pub_equiv L s t → ∃ t', R c t t' ∧ pub_equiv L s' t'

abbrev tsni_com := tsni_com_R CEval

/-!
먼저 TSNI를 만족하는 간단한 프로그램을 보자. `noninterferent_com`을 증명할 때와 달리, 여기서는 두 번째 실행을
_직접 제시하고_ 그 실행이 종료함을 보여야 한다. 정의에서 `∃ t'`에 해당하는 부분이다.
-/

/-!
#### 연습문제: 별 2개, 표준 (tsni_incX)

`X := X + 1`
-/

theorem tsni_incX : tsni_com LXP (.assign "X" (.plus (.var "X") (.num 1))) := by
  sorry

/-!
`termination_leak`가 TSNI를 만족하지 않는다는 것도 증명할 수 있다.

`Y = 1`에서 시작하면 프로그램이 즉시 종료한다. 공개 관점에서 이와 동치인 `Y = 0`인 상태에서 시작하면 조건이 항상 참인
반복문을 끝내야 하는데, `while_ends_guard_false`에 따르면 그럴 수 없다.
-/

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

/-!
더 일반적으로 TSNI가 TINI(`noninterferent_com`)보다 엄밀히 강한 조건임을 증명할 수 있다.
-/

theorem tsni_noninterferent {L : LabelMap} {c : Command} (h : tsni_com L c) :
    noninterferent_com L c := by
  intro s t s' t' heq hs ht
  obtain ⟨u, hu, hequ⟩ := h s t s' hs heq
  exact ceval_deterministic hu ht ▸ hequ

/-!
그 역은 일반적으로 성립하지 않는다. 앞에서 `termination_leak`가 반례임을 이미 보였다.
-/

theorem noninterferent_not_tsni : ¬ ∀ L c, noninterferent_com L c → tsni_com L c :=
  fun h => tsni_insecure_termination_leak (h _ _ tini_secure_termination_leak)

/-!
항상 종료하는 프로그램이라면 역방향도 성립한다. 앞의 간단한 예들 중에서는 `termination_leak`를 제외한 대부분이
여기에 해당한다.
-/

theorem terminating_noninterferent_tsni {R : Cmd → State → State → Prop}
    {L : LabelMap} {c : Cmd} (terminates : ∀ s, ∃ t, R c s t)
    (hni : noninterferent_com_R R L c) : tsni_com_R R L c := by
  intro s t s' hs heq
  obtain ⟨t', ht⟩ := terminates t
  exact ⟨t', ht, hni s t s' t' heq hs ht⟩

/-!
예를 들어 `subtract_slowly`는 `X`가 `0`까지 줄어들기 때문에 어떤 초기 상태에서도 종료한다. 따라서
`terminating_noninterferent_tsni`를 적용해 TSNI를 얻을 수 있다.

종료는 `X`의 초기값 `n`에 대한 귀납법으로 증명한다. 반복할 때마다 상태 `s`가 바뀌므로 귀납 가설은 모든 상태에 대해
성립해야 한다. `generalizing s`가 이를 요청한다.
-/

theorem subtract_slowly_terminates (s : State) : ∃ s', CEval subtract_slowly s s' := by
  generalize hn : s "X" = n
  induction n generalizing s with
  | zero => exact ⟨s, .whileFalse (by simp [beval, aeval, hn])⟩
  | succ n ih =>
    let s₁ := update_state s "Z" (s "Z" - 1)
    have hX : update_state s₁ "X" (s₁ "X" - 1) "X" = n := by
      simp [s₁, update_state, hn]
    obtain ⟨s', hs'⟩ := ih _ hX
    exact ⟨s', .whileTrue (by simp [beval, aeval, hn]) (.seq .assign .assign) hs'⟩

theorem tsni_secure_subtract_slowly : tsni_com LXP subtract_slowly :=
  terminating_noninterferent_tsni subtract_slowly_terminates noninterferent_subtract_slowly_LXP

/-!
TSNI를 활용하는 더 흥미로운 예도 있다. TSNI를 만족하는 프로그램에 대해서는 `sme_com`이 완전히 투명하다.
-/

theorem tsni_transparent_sme_com {L : LabelMap} {c : Command} (h : tsni_com L c)
    (s s' : State) : CEval c s s' ↔ sme_com L c s s' := by
  symm
  constructor
  · exact somewhat_transparent_sme_com (tsni_noninterferent h)
  · intro hs
    obtain ⟨ps, hp, heq⟩ := h _ _ _ hs (pub_equiv_sym (pub_equiv_split_state L s))
    exact ⟨ps, s', hp, hs, merge_state_pub_equiv L s' ps (pub_equiv_sym heq)⟩

/-!
하지만 `sme_com` 자체가 TSNI를 *강제*하지는 않는다. 여기서 프로그램은 끝까지 실행된 뒤에야 최종 상태를 반환하고,
`sme_com`은 공개 실행과 비밀 실행의 결과를 병합해 그 상태를 만든다. 이런 설정에서는 문제를 고치기 어렵다. SME는
보통 실행 중에 공개 출력과 비밀 출력을 독립적으로 내보낼 수 있는 대화형 입출력 환경에서
정의한다([Devriese and Piessens 2010], `Bib` 참고). 그런 환경에서는 SME의 한 변형이 간접 TSNI(Indirect TSNI)라는
비간섭성 조건을 투명하게 강제한다는 결과가 증명되어 있다([Ngo et al 2018], `Bib` 참고).

### 선택: SME가 TSNI를 강제하지 못함을 보이는 반례

TSNI를 만족하지 않는 명령을 구성해 보자. 공개 관점에서 동치인 초기 상태 `s1`과 `s2`로 원래 명령의 TSNI를
반증하고, 같은 두 상태를 사용해 `sme_com`으로 실행해도 TSNI가 성립하지 않음을 보인다.

`s1`은 명령이 종료하면서 비밀 변수 Y를 0으로 바꾸어도 상태가 달라지지 않도록 고른다. 반대로 `s2`에서는 명령이
계속 반복하게 한다. 그러면 `sme_com`을 사용해도 `s2`에서 시작한 실행은 종료할 수 없다.

```
while Y = 1 do skip end;
X := 1
```
-/

def counter : Command := .seq (.loop (.eq (.var "Y") (.num 1)) .skip) (.assign "X" (.num 1))

def s1 : State := update_state (update_state (fun _ => 0) "Y" 0) "X" 0

def s2 : State := update_state (update_state (fun _ => 0) "Y" 1) "X" 0

def s1' : State := update_state s1 "X" 1

theorem counter_s1_terminates_s1' : CEval counter s1 s1' := .seq (.whileFalse rfl) .assign

/-!
반복문은 `Y`에 값을 대입하지 않는다. 따라서 `s2`에서 시작한 반복문이 종료했다면 끝난 뒤에도 `Y`는 `1`이어야 한다. 그런데
반복문이 멈추려면 조건 `Y = 1`이 거짓이어야 하므로 모순이다.
-/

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

/-!
`sme_com`에서는 `split_state s1 LXP .low = s1`이 핵심이다. `s1`에서는 모든 비밀 변수의 값이 이미 0이기 때문이다.
-/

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
