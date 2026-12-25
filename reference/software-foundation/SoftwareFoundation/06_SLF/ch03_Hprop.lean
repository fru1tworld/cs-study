import Std

namespace SLF.Hprop

/-!
# 힙 술어

## 기본 내용

첫 두 장에서는 분리 논리를 이용해 프로그램을 명세하고 검증하는 과정을 살펴보았다. 이제부터는 명세에 쓰는 연산자(예를
들어 분리곱)에 형식적인 의미를 부여하고, 분리 논리의 트리플을 정의한 뒤 추론 규칙을 증명한다. 첫 두 장의 증명이 거친
단계는 모두 이 규칙들을 근거로 한다. 실제로 그 두 장의 Lean 파일은 여기서 마련하는 결과를 불러와서 쓴다.

이 장에서는 분리 논리의 주요 힙 술어 연산자를 형식적으로 정의한다.

  - `hempty`는 빈 힙을 나타내는 술어다.
  - `hpure p`는 순수 명제를 나타낸다.
  - `p ↦ₕ v`는 셀이 하나인 힙을 나타내는 술어다.
  - `H₁ ⋆ H₂`는 분리곱을 나타낸다.
  - `fun v => Q v ⋆ H`는 사후조건과 힙 술어의 분리곱을 나타낸다.
  - `hexists (fun x => H x)`는 존재 양화사를 나타낸다.

먼저 메모리 상태 전체나 그 일부를 표현할 `Heap` 타입을 정의한다.

분리 논리의 명세는 힙에 대한 술어인 ‘힙 술어’로 작성한다. 그 타입은 `Heap α → Prop`이며, 이를 줄여서 `HProp α`라 하자.
매개변수 `α`는 메모리에 저장하는 값의 타입이다.

설명에서는 다음 표기를 사용한다.

  - `H`는 타입이 `HProp α`인 힙 술어로, 상태의 일부를 기술한다.
  - `Q`는 결과값을 받아 힙 술어를 돌려주는 함수인 사후조건으로, 결과값과 상태의 일부를 함께 기술한다.

Lean 명제에서는 일반 힙 술어에 `P`, `Q`, `R`, `F`라는 글자를 쓰는 곳도 많다. 둘 중 무엇을 뜻하는지는 변수의 타입을
보면 알 수 있다.

### 메모리 상태의 표현

분리 논리는 명령형 프로그램을 추론하기 위해 메모리 상태를 힙 술어로 나타낸다. 이름에서 알 수 있듯 ‘힙 술어’는 힙, 곧
메모리 상태에 대한 술어다. `p ↦ₕ n`이나 `H₁ ⋆ H₂` 같은 힙 술어의 타입은 `Heap α → Prop`이다. 여기서 `Heap α`는 메모리
일부분의 내용을 나타내는 유한 맵 타입이다. 이제 `Heap`과 힙 술어의 타입을 형식적으로 정의해 보자.

이 장의 내용은 값이 구체적으로 무엇인지에 의존하지 않으므로 타입 `α`를 추상적으로 남겨 둔다. 프로그램 값의 구체적인
타입 `Val`과 `Heap Val`을 가리키는 `State`는 `Triples` 장에서 소개한다. 메모리 주소는 단순히 자연수로 나타낸다.

힙은 주소를 값에 대응시키는 유한 맵이다. 내부적으로는 《Logical Foundations》의 `Maps` 장에서 본 부분 맵처럼
`Nat → Option α` 타입의 함수로 구현한다. 주소 `p`에 셀이 할당되어 있고 값이 `v`이면 `lookup p`는 `some v`이고, 그런
셀이 없으면 `none`이다. 두 번째 필드 `bounded`는 어떤 주소부터는 할당된 셀이 하나도 없다는 뜻이다. 이 조건이 맵을
유한하게 만든다.
-/

structure Heap (α : Type) where
  lookup : Nat → Option α
  bounded : ∃ n, ∀ i, n ≤ i → lookup i = none

/-!
힙의 주요 연산은 다음과 같다.

  - `Heap.empty`는 빈 상태다.
  - `Heap.write h p v`는 힙 `h`에서 주소 `p`의 내용을 `v`로 바꾼 힙이다. `v`의 타입이 `Option α`이므로 값을 저장할
    수도 있고(`some v`) 셀을 없앨 수도 있다(`none`).
  - `Heap.single p v`는 주소 `p`에 값 `v`가 든 셀 하나로만 이루어진 상태다.
  - `Heap.union h₁ h₂`는 두 상태 `h₁`과 `h₂`의 합집합이다. `h₁.union h₂`로도 쓴다.
  - `Heap.disjoint h₁ h₂`, 곧 `h₁.disjoint h₂`는 `h₁`과 `h₂`의 정의역이 서로소라는 뜻이다.

힙을 만드는 연산은 `bounded`에 대한 새 증명도 함께 제공해야 한다. 이 증명들은 `omega`로 해결되는 간단한 산술이다.
-/

namespace Heap

def empty : Heap α := ⟨fun _ => none, ⟨0, by simp⟩⟩

def write (h : Heap α) (p : Nat) (v : Option α) : Heap α where
  lookup i := if i = p then v else h.lookup i
  bounded := by
    obtain ⟨n, hn⟩ := h.bounded
    refine ⟨max n (p + 1), ?_⟩
    intro i hi
    have hne : i ≠ p := by omega
    simp [hne, hn i (by omega : n ≤ i)]

def single (p : Nat) (v : α) : Heap α := empty.write p (some v)

def disjoint (a b : Heap α) : Prop := ∀ i, a.lookup i = none ∨ b.lookup i = none

def union (a b : Heap α) : Heap α where
  lookup i := (a.lookup i).orElse (fun _ => b.lookup i)
  bounded := by
    obtain ⟨m, hm⟩ := a.bounded
    obtain ⟨n, hn⟩ := b.bounded
    refine ⟨max m n, ?_⟩
    intro i hi
    simp [hm i (by omega : m ≤ i), hn i (by omega : n ≤ i)]

/-!
두 힙은 모든 주소에서 내용이 같으면 서로 같다. `bounded`의 증명이 무엇인지는 상관없다. Lean에서는 증명 무관성 덕분에
같은 명제의 두 증명이 언제나 같으므로, 두 `lookup` 함수가 같아지고 나면 `rfl`로 증명이 끝난다.
-/

theorem ext_lookup {a b : Heap α} (eq : ∀ i, a.lookup i = b.lookup i) : a = b := by
  cases a with
  | mk fa ha =>
    cases b with
    | mk fb hb =>
      have e : fa = fb := funext eq
      cases e
      rfl

/-!
빈 힙은 모든 힙과 서로소이고, 빈 힙과 합집합을 취해도 원래 힙이 그대로 남는다.
-/

theorem empty_disjoint (h : Heap α) : empty.disjoint h := fun _ => Or.inl rfl

theorem empty_union (h : Heap α) : empty.union h = h := ext_lookup fun _ => rfl

/-!
합집합의 두 인자를 바꾸어도 결과가 같다는 보장은 두 정의역이 서로소일 때만 있다. 두 힙이 같은 주소에 셀을 가지고
있으면 `union`은 첫째 인자의 셀을 남기기 때문이다. 이 강의에서는 서로소인 힙의 합집합만 다루므로 교환법칙이 성립한다.
-/

theorem union_comm_of_disjoint {a b : Heap α} (d : a.disjoint b) : a.union b = b.union a := by
  apply ext_lookup
  intro i
  change (a.lookup i).orElse _ = (b.lookup i).orElse _
  rcases d i with e | e
  · rw [e]
    cases b.lookup i <;> rfl
  · rw [e]
    cases a.lookup i <;> rfl

end Heap

/-!
### 힙 술어

분리 논리에서는 `HProp α` 타입의 ‘힙 술어’로 상태를 기술한다.
-/

abbrev HProp (α : Type) := Heap α → Prop

/-!
분리 논리의 중요한 특징은 실제로 정의하고 사용하는 모든 힙 술어를 소수의 기본 결합자로 구성한다는 점이다. 결합자
자체를 정의할 때를 제외하고는 상태에 대한 함수를 직접 작성해 새로운 힙 술어를 정의할 일이 거의 없다.

앞의 두 장에서 줄곧 사용한 주요 결합자를 하나씩 살펴보자.

`hempty`는 힙이 비어 있을 때 성립한다.
-/

def hempty : HProp α := fun h => h = Heap.empty

/-!
`hpure p`로 적는 순수 명제 술어는 상태가 비어 있고 명제 `p`가 참임을 뜻한다.
-/

def hpure (p : Prop) : HProp α := fun h => h = Heap.empty ∧ p

/-!
`p ↦ₕ v`로 적는 단일 셀 술어는 주소 `p`에 할당된 셀 하나만 있고 그 셀이 값 `v`를 저장하는 상태를 뜻한다.
-/

def hsingle (p : Nat) (v : α) : HProp α := fun h => h = Heap.single p v

/-!
‘분리곱’ `H₁ ⋆ H₂`는 상태를 서로 겹치지 않는 두 부분으로 나눌 수 있고, 한쪽은 `H₁`을, 다른 쪽은 `H₂`를 만족한다는
뜻이다.
-/

def hstar (P Q : HProp α) : HProp α := fun h =>
  ∃ a b, P a ∧ Q b ∧ a.disjoint b ∧ h = a.union b

/-!
마지막 두 연산자에 표기를 붙이자. `p ↦ₕ v`는 `⋆`보다 강하게 결합하고 `⋆`는 오른쪽으로 결합하므로
`p ↦ₕ v ⋆ q ↦ₕ w ⋆ H`를 괄호 없이 쓸 수 있다. `local`을 붙였으므로 이 선언의 효력은 현재 파일 안으로 한정된다. 같은
표기를 쓰는 다른 장은 똑같은 선언을 다시 두고, 그 밖의 곳에서는 `hsingle`과 `hstar`라는 원래 이름이 나온다. 에디터에서
기호 위에 마우스를 올리면 입력 방법을 볼 수 있다.
-/

local infix:70 " ↦ₕ " => hsingle
local infixr:65 " ⋆ " => hstar

example (p q : Nat) (v w : α) (H : HProp α) :
    (p ↦ₕ v ⋆ q ↦ₕ w ⋆ H) = hstar (hsingle p v) (hstar (hsingle q w) H) := rfl

/-!
힙 술어의 존재 양화사 `hexists (fun x => H x)`는 어떤 `x`에서 `H x`를 만족하는 힙을 나타낸다. 변수 `x`의 타입 `β`는
무엇이든 될 수 있다.

`hexists`의 정의에는 기술적인 세부 사항이 있지만 지금 당장 모두 이해할 필요는 없다. 이 장의 끝부분에서 더 자세히
설명한다.
-/

def hexists (J : β → HProp α) : HProp α := fun h => ∃ x, J x h

/-!
힙 술어에 전칭 양화를 할 수도 있다. 다만 분리 논리의 더 고급 기능을 다룰 때 유용하므로 `Wand` 장에서 소개한다.

증명이 위 정의들의 세부 사항에 의존하지 않도록 하는 것이 좋다. 적절한 도입·제거 보조 정리를 마련하고 나면 나머지는
모두 그 보조 정리들로 유도할 수 있다. Lean에서는 `hstar` 같은 정의에 `irreducible` 속성을 붙여 이런 규율을 어느 정도
강제할 수 있다. 그러면 가설 `hh : (P ⋆ Q) h`에 `obtain ⟨a, b, _⟩ := hh`처럼 패턴 매칭을 할 수 없고, `unfold hstar`로
명시적으로 펼쳐야만 정의가 드러난다. 이 판에서는 정의를 평범한 상태로 두었고, 정의를 들여다보는 편이 가장 짧은
증명에서는 실제로 그렇게 한다.

### 힙 술어의 외연성

분리 논리에서는 힙 술어 사이의 관계를 등식으로 나타낼 수 있으면 매우 편리하다. 예를 들어 분리곱의 결합법칙을 다음과
같은 등식으로 증명하고 싶다.

```
(H₁ ⋆ H₂) ⋆ H₃ = H₁ ⋆ (H₂ ⋆ H₃)
```

등식으로 나타내면 `rw`나 `simp`를 써서 목표의 어느 곳에서든 한쪽을 다른 쪽으로 바꿀 수 있다.

`H₁`과 `H₂`의 타입이 `HProp α`, 즉 `Heap α → Prop`일 때 `H₁ = H₂`라는 목표를 어떻게 증명할 수 있을까? 직관적으로
`H₁`과 `H₂`가 같다는 것은 정확히 같은 힙의 집합을 나타낸다는 뜻이다. 즉, `∀ h, H₁ h ↔ H₂ h`와 동치여야 한다.

이 추론 원리는 ‘술어 외연성’이라고 하는 외연성의 한 형태다. 계산 규칙만으로는 나오지 않지만, Lean에는 이를 증명하는 데
필요한 것이 모두 갖추어져 있다. 모든 인자에서 값이 같은 두 함수는 정리 `funext`에 의해 같고, 서로를 함의하는 두 명제는
공리 `propext`에 의해 같다.
-/

theorem predicate_extensionality {A : Sort u} {P Q : A → Prop}
    (e : ∀ x, P x ↔ Q x) : P = Q := funext fun x => propext (e x)

/-!
위에서 `A`를 `Heap α`로 한정하면 우리가 원하는 외연성 원리가 그대로 나온다.
-/

theorem hprop_eq {P Q : HProp α} (e : ∀ h, P h ↔ Q h) : P = Q := funext fun h => propext (e h)

/-!
외연성에 대해서는 이 장 끝부분에서 더 자세히 다룬다.

### 연산자의 기본 성질

외연성을 이용하면 분리 논리 연산자의 다음 성질들을 보일 수 있다. 여기서는 참고할 수 있도록 명제만 모아 둔다. 증명은
왼쪽에 적은 이름으로 이 장의 뒷부분에 나온다.

(1) 분리곱은 결합법칙을 만족한다.

```
hstar_assoc :      (H₁ ⋆ H₂) ⋆ H₃ = H₁ ⋆ (H₂ ⋆ H₃)
```

(2) 분리곱은 교환법칙을 만족한다.

```
hstar_comm :       H₁ ⋆ H₂ = H₂ ⋆ H₁
```

(3) 빈 힙 술어는 분리곱의 항등원이다. 분리곱에는 교환법칙이 있으므로 `hempty`가 `hstar`의 왼쪽 항등원이라는 말과
오른쪽 항등원이라는 말은 동치다. 여기서는 편의상 왼쪽 항등원 성질을 기술한다.

```
hstar_hempty_l :   hempty ⋆ H = H
```

(4) 존재 양화사를 분리곱 밖으로 꺼낼 수 있다.

```
hstar_hexists :    hexists J ⋆ H = hexists (fun x => J x ⋆ H)
```

(5) 순수 명제도 분리곱 밖으로 꺼낼 수 있다.

```
hstar_hpure_l :    (hpure p ⋆ H) h ↔ p ∧ H h
```

### 사후조건의 타입, 문법, 외연성

명세는 `triple t H Q` 형태다. `t`는 항이고 `H`는 사전조건이며 `Q`는 사후조건이다. 예를 들어 주소 `p`를 읽으면 셀은
그대로 남고 그 내용이 반환된다. 따라서 사전조건은 `p ↦ₕ v`이고 사후조건은 `fun r => hpure (r = v) ⋆ p ↦ₕ v`다. 여기서
`r`은 결과값이다.

일반적으로 사후조건의 타입은 `Val → HProp Val`이며, 이는 `Val → Heap Val → Prop`과 같다. 따라서 사후조건은 결과값과
실행 후 상태의 성질을 함께 기술한다. 이 장의 보조 정리에서는 결과값의 타입을 임의의 `β`로 둔다.

사후조건에 다른 메모리 부분의 설명을 덧붙이는 일은 흔하다. 여기서는 이 연산에 별도의 기호를 두지 않고
`fun v => Q v ⋆ H`로 쓴다. 특히 프레임 규칙을 기술할 때 이 형태를 쓴다.

직관적으로 두 사후조건 `Q₁`과 `Q₂`가 같음을 보이려면 모든 값 `v`에 대해 힙 술어 `Q₁ v`와 `Q₂ v`가 같음을 보이면
충분하다. 여기에 필요한 외연성은 함수 외연성이다. Lean에서는 따로 가정하는 것이 아니라 정리 `funext`로 증명되어 있다.
아래에서는 더 긴 이름으로 다시 적어 둔다.
-/

theorem functional_extensionality {A : Sort u} {B : Sort v} {f g : A → B}
    (e : ∀ x, f x = g x) : f = g := funext e

/-!
사후조건에 대해 원하는 등식 성질은 여기서 바로 나온다. 다음 명제는 두 외연성을 한데 묶어, 모든 값 `v`와 모든 힙 `h`에
대한 동치를 요구한다.
-/

theorem qprop_eq {P Q : β → HProp α} (e : ∀ v h, P v h ↔ Q v h) : P = Q := funext fun v => hprop_eq (e v)

/-!
### 기본 연산자의 도입 및 역전 보조 정리

이 절에서는 힙 술어의 정의가 지니는 성질을 보조 정리로 나타낸다. 여기에는 `H h` 형태의 목표를 증명하는 ‘도입 보조
정리’와 `H h` 형태의 가설에서 정보를 꺼내는 ‘역전 보조 정리’가 있다. 추론 규칙을 증명할 때 이 보조 정리들이 바탕이
된다.

도입 보조 정리는 힙 술어 `H`의 형태에 따라 `H h`를 어떻게 증명할 수 있는지 보여 준다. 정의를 Lean이 알아서 펼치므로
증명은 아주 짧다. `hempty Heap.empty`는 정의상 등식 `Heap.empty = Heap.empty`이므로 `rfl`로 증명된다. 나머지 목표는
정의상 등식이나 논리곱, 존재 명제이며, 뒤의 둘은 익명 생성자 `⟨...⟩`로 만든다.
-/

theorem hempty_intro : @hempty α Heap.empty := rfl

theorem hpure_intro {p : Prop} (hp : p) : @hpure α p Heap.empty := ⟨rfl, hp⟩

theorem hsingle_intro (p : Nat) (v : α) : hsingle p v (Heap.single p v) := rfl

theorem hstar_intro {P Q : HProp α} {a b : Heap α} (pa : P a) (qb : Q b) (hd : a.disjoint b) :
    hstar P Q (a.union b) := ⟨a, b, pa, qb, hd, rfl⟩

theorem hexists_intro {J : β → HProp α} {x : β} {h : Heap α} (hj : J x h) : hexists J h := ⟨x, hj⟩

/-!
역전 보조 정리는 힙 술어 `H`의 형태에 따라 가설 `H h`에서 정보를 어떻게 꺼낼 수 있는지 보여 준다. 결론은 모두 가설의
정의를 펼쳐 적은 것이다.
-/

theorem hempty_inv {h : Heap α} (e : hempty h) : h = Heap.empty := e

theorem hpure_inv {h : Heap α} {P : Prop} (e : hpure P h) : h = Heap.empty ∧ P := e

theorem hsingle_inv {h : Heap α} {p : Nat} {v : α} (e : hsingle p v h) : h = Heap.single p v := e

theorem hstar_inv {h : Heap α} {P Q : HProp α} (e : hstar P Q h) :
    ∃ a b, P a ∧ Q b ∧ a.disjoint b ∧ h = a.union b := e

theorem hexists_inv {h : Heap α} {J : β → HProp α} (e : hexists J h) : ∃ x, J x h := e

/-!
### 기본 성질의 증명

앞에서 기술한 분리 논리 연산자의 기본 성질을 이제 증명해 보자.

#### 존재 양화사 꺼내기

`hexists J ⋆ H`와 `hexists (fun x => J x ⋆ H)`가 같음을 증명해 보자. 먼저 `hprop_eq`를 사용해 외연성을 적용한다. 그런
다음 각 방향에서 `rintro`에 준 패턴으로 `hexists`와 `hstar`의 정의를 분해하고, `exact`로 같은 조각들을 다른 순서로
조립한다.
-/

theorem hstar_hexists (J : β → HProp α) (H : HProp α) :
    hstar (hexists J) H = hexists (fun x => hstar (J x) H) := by
  apply hprop_eq
  intro h
  constructor
  · rintro ⟨a, b, ⟨x, j⟩, hb, d, e⟩
    exact ⟨x, a, b, j, hb, d, e⟩
  · rintro ⟨x, a, b, j, hb, d, e⟩
    exact ⟨a, b, ⟨x, j⟩, hb, d, e⟩

/-!
#### 분리곱의 항등원

##### 연습문제: 별 3개, 표준, 특히 유용 (hstar_hempty_l)

빈 힙 술어가 분리곱의 항등원임을 증명하라. 빈 힙과 합집합을 취하면 원래 힙이 그대로 남는다는 성질, 즉
`Heap.empty_union`이 필요하다.
-/

theorem hstar_hempty_l (P : HProp α) : hstar hempty P = P := by
  apply hprop_eq
  intro h
  constructor
  · rintro ⟨a, b, ha, hb, _, he⟩
    change a = Heap.empty at ha
    subst a
    have hu : Heap.empty.union b = b := Heap.ext_lookup (fun _ => rfl)
    rwa [he, hu]
  · intro hp
    exact ⟨Heap.empty, h, rfl, hp, fun _ => Or.inl rfl, (Heap.ext_lookup (fun _ => rfl))⟩

/-!
#### 분리곱의 교환법칙

이제 분리곱의 교환법칙, 즉 `H₁ ⋆ H₂`와 `H₂ ⋆ H₁`이 같음을 증명하자. 대칭성에 의해 한 방향의 함의만 보이면 된다. 곧
`H₁ ⋆ H₂`를 만족하는 모든 힙이 `H₂ ⋆ H₁`도 만족함을 보이면 충분하다. 힙 술어의 임의의 이항 연산자에 적용할 수 있는 이
대칭성 논증을 아래의 보조 정리 `hprop_op_comm`으로 기술한다.
-/

theorem hprop_op_comm (op : HProp α → HProp α → HProp α)
    (swap : ∀ P Q h, op P Q h → op Q P h) (P Q) : op P Q = op Q P :=
  hprop_eq fun h => ⟨swap P Q h, swap Q P h⟩

/-!
분리곱의 교환법칙을 증명하려면 정의역이 서로소인 두 힙을 합칠 때 순서를 바꿔도 된다는 사실이 필요하다. 이 장의
앞부분에 나온 보조 정리 `Heap.union_comm_of_disjoint`가 바로 그것이다. 서로소라는 조건도 뒤집어야 한다. `d i`는
논리합이므로 `(d i).symm`으로 양쪽을 맞바꾼다.
-/

theorem hstar_comm (P Q : HProp α) : hstar P Q = hstar Q P := by
  -- 대칭성을 적용한다.
  apply hprop_op_comm
  -- `hstar`의 정의를 분해한다.
  rintro P Q _ ⟨a, b, ha, hb, d, rfl⟩
  -- 서로소인 합집합의 교환법칙을 적용한다.
  exact ⟨b, a, hb, ha, fun i => (d i).symm, Heap.union_comm_of_disjoint d⟩

/-!
#### 분리곱의 결합법칙

분리곱의 결합법칙은 증명이 조금 더 번거롭다. 힙 합집합의 결합법칙뿐 아니라, 한 힙과 다른 두 힙의 합집합이 서로소인
조건에 관한 보조 정리들도 필요하다. 이 보조 결과들을 먼저 증명한다. 어떤 주소에서 합집합에 셀이 없을 필요충분조건은 두
힙 모두에 그 셀이 없는 것이며, 여기서 서로소에 관한 두 보조 정리가 나온다.
-/

theorem union_assoc (a b c : Heap α) : (a.union b).union c = a.union (b.union c) := by
  apply Heap.ext_lookup
  intro i
  simp only [Heap.union]
  cases a.lookup i <;> rfl

theorem none_union {a b : Heap α} {i} : (a.union b).lookup i = none ↔
    a.lookup i = none ∧ b.lookup i = none := by
  cases ha : a.lookup i <;> cases hb : b.lookup i <;> simp [Heap.union, ha, hb]

theorem disjoint_union_left {a b c : Heap α} :
    (a.union b).disjoint c ↔ a.disjoint c ∧ b.disjoint c := by
  constructor
  · intro d
    constructor
    · intro i
      rcases d i with ab | hc
      · exact Or.inl (none_union.mp ab).1
      · exact Or.inr hc
    · intro i
      rcases d i with ab | hc
      · exact Or.inl (none_union.mp ab).2
      · exact Or.inr hc
  · rintro ⟨ac, bc⟩ i
    rcases ac i with ha | hc
    · rcases bc i with hb | hc
      · exact Or.inl (none_union.mpr ⟨ha, hb⟩)
      · exact Or.inr hc
    · exact Or.inr hc

theorem disjoint_union_right {a b c : Heap α} :
    a.disjoint (b.union c) ↔ a.disjoint b ∧ a.disjoint c := by
  have sym {x y : Heap α} (d : x.disjoint y) : y.disjoint x := fun i => (d i).symm
  constructor
  · intro d
    obtain ⟨ba, ca⟩ := disjoint_union_left.mp (sym d)
    exact ⟨sym ba, sym ca⟩
  · rintro ⟨ab, ac⟩
    exact sym (disjoint_union_left.mpr ⟨sym ab, sym ac⟩)

/-!
##### 연습문제: 별 1개, 표준, 선택 (hstar_assoc)

분리곱 결합법칙 증명에서 오른쪽에서 왼쪽으로 가는 부분을 완성하라.
-/

theorem hstar_assoc (P Q R : HProp α) : hstar (hstar P Q) R = hstar P (hstar Q R) := by
  apply hprop_eq
  intro h
  constructor
  · rintro ⟨ab, c, ⟨a, b, pa, qb, dab, rfl⟩, rc, d, rfl⟩
    obtain ⟨ac, bc⟩ := disjoint_union_left.mp d
    exact ⟨a, b.union c, pa, ⟨b, c, qb, rc, bc, rfl⟩,
      disjoint_union_right.mpr ⟨dab, ac⟩, union_assoc a b c⟩
  · rintro ⟨a, bc, pa, ⟨b, c, qb, rc, dbc, rfl⟩, d, rfl⟩
    obtain ⟨ab, ac⟩ := disjoint_union_right.mp d
    exact ⟨a.union b, c, ⟨a, b, pa, qb, ab, rfl⟩, rc,
      disjoint_union_left.mpr ⟨ac, dbc⟩, (union_assoc a b c).symm⟩

/-!
`hempty`가 오른쪽 항등원이라는 보조 정리는 `hempty`가 왼쪽 항등원이라는 사실에 교환법칙을 적용해 얻을 수 있다. 두 번의
치환을 여기서는 이어진 등식으로 적었다.
-/

theorem hstar_hempty_r (P : HProp α) : hstar P hempty = P := (hstar_comm _ _).trans (hstar_hempty_l P)

/-!
##### 연습문제: 별 1개, 표준, 특히 유용 (hstar_comm_assoc)

교환법칙과 결합법칙을 하나로 묶어 두면 증명할 때 편리한 경우가 있다.
-/

theorem hstar_comm_assoc (P Q R : HProp α) :
    hstar P (hstar Q R) = hstar Q (hstar P R) := by
  rw [← hstar_assoc, hstar_comm P Q, hstar_assoc]

/-!
`hstar_comm`과 `hstar_comm_assoc`가 있으면 단순화기로 분리곱의 나열을 정해진 순서로 정돈할 수 있다.
`H₁ ⋆ H₂ = H₂ ⋆ H₁` 같은 규칙은 끝없이 왔다 갔다 하며 적용될 수도 있지만, `simp`는 정해진 항의 순서에서 결과가 더
작아질 때만 이 규칙을 쓴다. 그래서 같은 조각으로 이루어진 두 나열은 똑같은 모양이 된다. 왼쪽으로 겹친 분리곱까지
확실히 펴기 위해 보통은 `hstar_assoc`도 함께 넣는다.
-/

example (H₁ H₂ H₃ H₄ : HProp α) : (H₁ ⋆ H₃) ⋆ H₂ ⋆ H₄ = H₄ ⋆ (H₂ ⋆ H₁) ⋆ H₃ := by
  simp only [hstar_comm, hstar_comm_assoc]

/-!
결합법칙과 교환법칙을 `Std.Associative`와 `Std.Commutative` 클래스의 인스턴스로 등록하면 `ac_rfl` 전술로도 같은 등식을
증명할 수 있다.
-/

section
local instance : Std.Associative (hstar (α := α)) := ⟨hstar_assoc⟩
local instance : Std.Commutative (hstar (α := α)) := ⟨hstar_comm⟩

example (H₁ H₂ H₃ H₄ : HProp α) : (H₁ ⋆ H₃) ⋆ H₂ ⋆ H₄ = H₄ ⋆ (H₂ ⋆ H₁) ⋆ H₃ := by
  ac_rfl
end

/-!
#### 분리곱에서 순수 명제 꺼내기

다음 보조 정리 `hstar_hpure_l`은 단언에서 순수 명제를 꺼내는 방법을 보여 준다. 명제 `(hpure p ⋆ H) h`가 `p ∧ H h`와
동치라는 뜻이다. 이후 여러 장의 증명에서 자주 사용할 정리다.

##### 연습문제: 별 4개, 표준, 특히 유용 (hstar_hpure_l)

힙 `h`가 `hpure p ⋆ H`를 만족할 필요충분조건이 `p`가 참이고 `h`가 `H`를 만족하는 것임을 증명하라. 힙에 관한 두 보조
정리 `Heap.empty_union`과 `Heap.empty_disjoint`가 필요하다.

힌트: 명제가 동치이므로 `constructor`로 증명을 시작하라. (이를 명제 사이의 등식으로 바꾸려면 `propext`를 적용한다.
다만 `rw`는 동치도 그대로 받아들인다.)
-/

theorem hstar_hpure_l (p : Prop) (P : HProp α) (h : Heap α) :
    hstar (hpure p) P h ↔ p ∧ P h := by
  constructor
  · rintro ⟨a, b, ⟨ha, hp⟩, pb, _, he⟩
    subst a
    have hu : Heap.empty.union b = b := Heap.ext_lookup (fun _ => rfl)
    exact ⟨hp, (he.trans hu).symm ▸ pb⟩
  · rintro ⟨hp, ph⟩
    exact ⟨Heap.empty, h, ⟨rfl, hp⟩, ph, fun _ => Or.inl rfl, Heap.ext_lookup (fun _ => rfl)⟩

/-!
## 더 알아보기

### 힙 술어의 또 다른 정의

여기서 잠시 기본 힙 술어를 정의하는 다른 방법을 살펴보자. 기존 정의와 동치임은 `H₁ = H₂` 형태의 등식으로 나타낸다.
보조 정리 `hprop_eq`를 사용하면 술어 외연성으로부터 이런 등식을 유도할 수 있다.

빈 힙 술어 `hempty`는 순수 명제 술어 `hpure True`와 동치다.
-/

theorem hempty_eq_hpure_true : @hempty α = hpure True :=
  hprop_eq fun _ => ⟨fun e => ⟨e, trivial⟩, And.left⟩

/-!
따라서 `hempty`를 `hpure`를 이용해 `hpure True`로 정의할 수도 있다.
-/

def hempty' : HProp α := hpure True

/-!
순수 명제 술어 `hpure p`는 빈 힙에서 `p`의 증명을 존재 양화한 술어, 즉 `hexists (fun _ : p => hempty)`와 동치다.
`hexists`는 어떤 타입이든 양화할 수 있고, Lean에서는 명제 `p`도 그 증명들을 원소로 갖는 타입이기 때문에 이렇게 쓸 수
있다. 다음 명제에서는 같은 술어를 `hexists`를 펼친 모양으로 적었다.
-/

theorem hpure_eq_hexists_proof (p : Prop) :
    @hpure α p = fun h => ∃ _ : p, hempty h :=
  hprop_eq fun _ => ⟨fun ⟨e, hp⟩ => ⟨hp, e⟩, fun ⟨hp, e⟩ => ⟨e, hp⟩⟩

example (p : Prop) : @hpure α p = hexists (fun _ : p => hempty) := hpure_eq_hexists_proof p

/-!
따라서 `hpure`를 `hexists`와 `hempty`로 정의할 수도 있다.
-/

def hpure' (p : Prop) : HProp α := fun h => ∃ _ : p, hempty h

/-!
결합자의 수를 줄이면 정의가 간결해지고 증명할 것도 줄어든다. `hexists`는 꼭 필요하므로 `hpure`와 `hempty` 중 하나만
기본 연산으로 삼고 다른 하나를 유도할 수 있다. `hempty`가 더 간단하고 기본적이라는 점에서는 위의 `hpure'`이 좋은
정의다. 그래도 이 판에서는 곧바로 분해할 수 있는 논리곱으로 `hpure`를 따로 정의해 둔다. 다른 관점이 필요할 때는 등식
`hpure_eq_hexists_proof`로 바꾸면 된다. 다음 장에서는 순수 명제와 존재 양화사를 같은 방식으로 다루기 위해 이 등식을
쓴다.

## 선택 학습

### 존재 양화사의 정의 자세히 보기

힙 술어 `hexists (fun n : Int => p ↦ₕ n)`은 주소 `p`에 셀 하나만 있으며, 그 셀에 ‘어떤’ 정수 `n`이 저장되어 있음을
뜻한다. 이때 `n`의 구체적인 값은 정해 두지 않는다.
-/

#check fun p : Nat => hexists (fun n : Int => p ↦ₕ n)
-- ==> fun p => hexists fun n => p ↦ₕ n : Nat → HProp Int

/-!
힙 술어에 쓰는 `hexists`와 `Prop`에 쓰는 `∃`는 타입이 매우 비슷하다. 중요한 차이는 `hexists`의 존재 증거는 현재 힙에
의존할 수 있지만 `∃`의 존재 증거는 그럴 수 없다는 점이다.

`∃ x, P x`는 `Exists (fun x => P x)`를 뜻한다. `Exists`와 `hexists`의 타입을 비교해 보자.
-/

#check @Exists
-- ==> @Exists : {α : Sort u_1} → (α → Prop) → Prop

#check @hexists
-- ==> @hexists : {β : Sort u_1} → {α : Type} → (β → HProp α) → HProp α

/-!
`∃`와 똑같이 변수를 묶는 표기를 `hexists`에 붙일 수도 있다. 구문 분석기 `Lean.explicitBinders`가 임의 개수의 변수를
받아들이고, 함수 `Lean.expandExplicitBinders`가 `∃ₕ x y, H`를 겹쳐 쓴 `hexists`로 바꾼다. 이 표기를 다른 곳에서는 쓰지
않지만, 직접 만든 논리도 익숙한 모양으로 꾸미는 데 필요한 일이 얼마나 적은지 보여 준다.
-/

section
local macro:60 "∃ₕ " xs:Lean.explicitBinders ", " H:term:60 : term => do
  return ⟨← Lean.expandExplicitBinders ``hexists xs H⟩

example (p q : Nat) :
    (∃ₕ n m : Int, p ↦ₕ n ⋆ q ↦ₕ m) = hexists (fun n => hexists (fun m => p ↦ₕ n ⋆ q ↦ₕ m)) := rfl

example (p : Nat) (H : HProp Int) :
    (∃ₕ n : Int, p ↦ₕ n) ⋆ H = ∃ₕ n : Int, p ↦ₕ n ⋆ H := hstar_hexists _ _
end

/-!
### 외연성 원리의 정식화

힙 술어 사이의 등식을 보이는 데 술어 외연성을 사용했다. 이 원리는 ‘함수 외연성’과 ‘명제 외연성’을 결합해 유도했다.
명제 외연성은 두 명제가 서로를 함의해 논리적으로 동치라면 두 명제를 같다고 보아도 된다는 원리다. Lean은 이를 공리
`propext`로 가정한다.
-/

theorem propositional_extensionality {P Q : Prop} (e : P ↔ Q) : P = Q := propext e

/-!
앞에서 본 함수 외연성은 모든 인자에 대해 결과가 같은 두 함수는 같다고 말한다. Lean에서는 이것이 별도의 공리가 아니라
정리다. 몫 타입의 성질, 특히 공리 `Quot.sound`로부터 증명한다. 어떤 정리가 어느 공리에 의존하는지는 `#print axioms`
명령으로 볼 수 있다.
-/

#print axioms functional_extensionality
-- ==> 'SLF.Hprop.functional_extensionality' depends on axioms: [Quot.sound]

#print axioms hprop_eq
-- ==> 'SLF.Hprop.hprop_eq' depends on axioms: [propext, Quot.sound]

/-!
`propext`와 `Quot.sound`는 모두 Lean의 표준 공리이며 Lean의 라이브러리 전체가 이들을 바탕으로 한다. 따라서 힙 술어
사이의 등식을 다루기 위해 논리에 새로 추가할 것은 없다.

#### 연습문제: 별 1개, 표준, 특히 유용 (predicate_extensionality_derived)

`propositional_extensionality`와 `functional_extensionality`로부터 술어 외연성을 유도하라.
`predicate_extensionality`의 증명은 다시 보지 말고 풀어 보자.
-/

theorem predicate_extensionality_derived {α : Sort u} {P Q : α → Prop}
    (eq : ∀ x, P x ↔ Q x) : P = Q := funext fun x => propext (eq x)

/-!
### 역사적 배경

이 장에서는 분리 논리의 연산자, 특히 ‘분리곱’을 Lean 술어로 정의했다. 이런 형식화 방식을 ‘얕은 임베딩(shallow
embedding)’이라 한다. 분리 논리의 초기 기계화 작업인 [Yu, Hamid, and Shao 2003]과, Isabelle/HOL을 쓴 [Weber
2004]에서도 이 방식을 썼다(두 문헌 모두 `Bib` 장 참조). 분리 논리가 등장한 지 얼마 되지 않았을 때, 호어 논리를
기계화하던 연구자들이 분리곱의 가능성에 주목해 수행한 작업들이다.
-/

end SLF.Hprop
