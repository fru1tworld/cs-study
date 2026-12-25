/-!
# 전체 맵과 부분 맵

맵(또는 사전)은 일반 프로그래밍과 프로그래밍 언어 이론 양쪽에서 널리 쓰이는 자료 구조다. 앞으로 여러 장에 걸쳐
사용한다.

맵은 앞에서 본 기법을 함께 연습하기에도 좋다. `Basics`와 `Poly`에서 배운 고차 함수로 자료 구조를 만들고,
`IndProp`에서 배운 반영을 활용해 증명을 간결하게 한다.

여기서는 두 종류의 맵을 정의한다. 전체 맵(total map)은 없는 키를 조회하면 지정해 둔 기본 원소를 반환한다. 부분
맵(partial map)은 `Option`으로 조회 성공과 실패를 나타낸다. 부분 맵은 `none`을 기본 원소로 갖는 전체 맵을 이용해
정의한다.
-/

namespace LF.Maps

/-!
## 표준 라이브러리

시작하기 전에 한 가지 짚고 넘어가자.

지금까지 본 장 대부분과 달리 이 장에서는 앞 장을 `import`하지 않는다. 대신 필요한 정의와 정리를 Lean 표준 라이브러리에서
직접 가져온다. 파일 맨 위에 `import` 줄조차 없다. 라이브러리의 기본 부분인 `Init`은 언제나 쓸 수 있고, `String`과
`Option`을 비롯해 여기서 필요한 것이 모두 들어 있기 때문이다.

직접 만든 정의가 라이브러리와 겹치는 부분에서는 앞에서 배운 생각이 그대로 통한다. 예를 들어 `Basics`에서 `eqb`라고 부른
불리언 상등 비교를 라이브러리에서는 `x == y`로 쓴다. 수뿐 아니라 이 비교를 지원하는 모든 타입에 쓸 수 있다.

언어에 관한 문서는 https://lean-lang.org/doc/reference/latest/ 에서, 라이브러리 문서는
https://leanprover-community.github.io/mathlib4_docs/ 에서 볼 수 있다. 이름이 `Init`이나 `Std`로 시작하는 모듈이 Lean에
기본으로 딸려 오는 것이다.

특정 목표에 관한 정리를 찾을 때는 전술 `exact?`가 유용하다. 사용법은 `Lists` 장을 참고하자.

표기를 어디에서 어떻게 정의했는지 알고 싶다면 에디터에서 표기 위에 커서를 올리거나 ‘정의로 이동’을 쓴다. 표기를 쓰지
말고 식을 출력하라고 할 수도 있다. 예를 들어 표준 라이브러리에서 자연수 덧셈은 어디에 정의되어 있을까?
-/

set_option pp.notation false in
#check 1 + 2
-- ==> HAdd.hAdd 1 2 : Nat

/-!
`+` 표기는 여러 타입에 쓰이지만 모두 `HAdd.hAdd`를 나타낸다. 이것이 실제로 어떤 함수인지는 타입에 따라 다르며
인스턴스에 적혀 있다. 자연수에 해당하는 인스턴스가 무엇인지 물어보자.
-/

#synth Add Nat
-- ==> instAddNat

#print instAddNat
-- ==> @[instance_reducible] def instAddNat : Add Nat :=
--     { add := Nat.add }

/-!
따라서 자연수의 `+`는 함수 `Nat.add`다.

## 식별자

맵을 정의하려면 먼저 값을 조회할 때 사용할 키의 타입이 필요하다. `Lists`에서는 비슷한 용도로 새 타입 `Id'`를
정의했다. 여기부터 _Software Foundations_의 나머지 장에서는 Lean 표준 라이브러리의 `String`을 사용한다.

문자열을 비교할 때는 불리언 비교 `x == y`를 쓸 수 있다. 앞으로 문자열 상등의 몇 가지 기본 성질을 자주 사용한다.
-/

example (x : String) : (x == x) = true := beq_self_eq_true x
example (x y : String) : (x == y) = true ↔ x = y := beq_iff_eq
example (x y : String) : (x == y) = false ↔ x ≠ y := beq_eq_false_iff_ne

/-!
라이브러리에는 명제 `x = y`를 판정하는 함수도 있다.
-/

#check String.decEq
-- ==> String.decEq (s₁ s₂ : String) : Decidable (s₁ = s₂)

/-!
`Decidable P` 타입의 값은 `isTrue h`이거나 `isFalse h`다. 앞의 `h`는 `P`의 증명이고 뒤의 `h`는 `¬P`의 증명이다.
`IndProp`의 `Reflect` 타입과 같은 생각으로, 판정 결과에 그 근거가 함께 딸려 온다. 이 함수 덕분에 문자열에 대해
`if x = y then ... else ...`처럼 명제를 조건으로 쓸 수 있다. 아래 정의에서는 이 형태를 쓴다.

불리언 비교 `x == y`에서도 같은 근거를 얻는다. 조건식의 각 분기에서 두 문자열이 같은지 다른지 알 수 있다.
-/

theorem string_eqb_spec (x y : String) :
    if x == y then x = y else x ≠ y := by
  by_cases h : x = y <;> simp [h]

/-!
## 전체 맵

이 장의 중심 과제는 `Lists`에서 본 것과 비슷하게 동작하는 부분 맵을 정의하고, 그 동작을 기술하는 보조정리들을
증명하는 것이다.

이번에는 키-값 쌍의 리스트 대신 함수로 맵을 만든다. 그러면 맵을 좀 더 ‘외연적’인 관점에서 볼 수 있다. 어떤 키로
조회하든 같은 값을 주는 두 맵은 단지 동등하게 동작하는 별개의 리스트 구조가 아니라 같은 함수로 표현된다. 덕분에 맵을
사용하는 증명이 단순해진다.

부분 맵은 두 단계로 구성한다. 먼저 없는 키를 조회하면 기본값을 돌려주는 전체 맵의 타입을 정의한다.
-/

abbrev totalMap (α : Type u) := String → α

/-!
원소 타입이 `α`인 전체 맵은 `String`으로 조회하면 `α`를 돌려주는 함수라고 보면 된다.

`empty`는 기본 원소를 받아 빈 전체 맵을 만든다. 이 맵은 어떤 문자열을 인자로 받아도 기본 원소를 반환한다.
-/

def empty (v : α) : totalMap α := fun _ => v

/-!
맵을 갱신하는 함수는 조금 더 흥미롭다. 평소처럼 맵 `m`, 키 `x`, 값 `v`를 받아 `x`에는 `v`를 돌려주고 다른 모든 키에는
`m`이 주던 값을 돌려주는 새 맵을 만든다. 이번에는 기존 함수를 새 함수로 감싸서 이 동작을 구현한다.
-/

def updateTotal (m : totalMap α) (x : String) (v : α) : totalMap α :=
  fun key => if x = key then v else m key

/-!
고차 프로그래밍의 좋은 예다. `updateTotal`은 함수 `m`을 받아 우리가 원하는 맵처럼 동작하는 새 함수 `fun key => ...`를
반환한다.

예를 들어 `String`에서 `Bool`로 가는 맵으로, `"foo"`와 `"bar"`는 `true`에, 그 밖의 키는 모두 `false`에 대응시키려면
다음과 같이 쓴다.
-/

def examplemap := updateTotal (updateTotal (empty false) "foo" true) "bar" true

/-!
맵을 편하게 다루기 위한 표기를 도입하자. 아래 보조정리들은 함수 이름으로 적을 것이므로 표기는 `local`로 선언해 이 섹션
안에서만 쓴다.

먼저 기본값을 갖는 빈 전체 맵을 다음 표기로 나타낸다.
-/

section
local notation:20 "__" " !-> " v:21 => empty v

def exampleEmpty := (__ !-> false)

/-!
이어서 기존 맵에 새 바인딩을 추가하는 기호 표기를 도입한다.
-/

local notation:20 x:21 " !-> " v:21 " ; " m:20 => updateTotal m x v

/-!
그러면 앞의 `examplemap`을 다음처럼 정의할 수 있다.
-/

def examplemap' :=
  ( "bar" !-> true ;
    "foo" !-> true ;
    __    !-> false )

end

/-!
이것으로 전체 맵의 정의는 끝났다. 이 표현에서 조회는 바로 함수 적용이므로 `find` 연산을 따로 정의할 필요가 없다.
-/

example : examplemap' "baz" = false := rfl
example : examplemap' "foo" = true := rfl
example : examplemap' "quux" = false := rfl
example : examplemap' "bar" = true := rfl

/-!
이후 장에서 맵을 쓰려면 맵의 동작에 관한 몇 가지 기본 성질이 필요하다.

다음 연습문제를 직접 풀지 않더라도 각 보조정리가 무엇을 말하는지는 확실히 이해하고 넘어가자.

몇몇 증명에는 `Logic` 장에서 다룬 함수 외연성이 필요하다. 모든 인수에 대해 결과가 같은 두 함수는 서로 같다는 원리다.
Lean에서는 이를 위해 공리를 추가할 필요가 없다. 함수 외연성은 `funext`라는 정리이며, 라이브러리가 Lean의 표준 공리 가운데
하나인 `Quot.sound`로부터 증명해 두었다.
-/

#check @funext
-- ==> @funext : ∀ {α : Sort u_1} {β : α → Sort u_2} {f g : (x : α) → β x}, (∀ (x : α), f x = g x) → f = g

#print axioms funext
-- ==> 'funext' depends on axioms: [Quot.sound]

/-!
같은 이름의 전술도 있다. 목표가 맵 같은 두 함수 사이의 등식 `f = g`일 때 `funext key`를 쓰면 임의의 인수 `key`가 도입되고
목표는 `f key = g key`로 바뀐다.

#### 연습문제: 별 1개, 표준, 선택 (t_apply_empty)

먼저 빈 맵은 어떤 키로 조회하든 기본 원소를 반환한다.
-/

theorem t_apply_empty (x : String) (v : α) : empty v x = v := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (t_update_eq)

맵 `m`에서 키 `x`의 값을 `v`로 바꾼 뒤 `updateTotal`의 결과에서 `x`를 조회하면 `v`를 얻는다.
-/

theorem t_update_eq (m : totalMap α) (x : String) (v : α) : updateTotal m x v x = v := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (t_update_neq)

반대로 맵 `m`에서 키 `x`를 갱신한 뒤 다른 키 `y`를 조회하면 `m`에서 조회했을 때와 같은 값이 나온다.
-/

theorem t_update_neq (m : totalMap α) (x y : String) (v : α) (h : x ≠ y) :
    updateTotal m x v y = m y := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (t_update_shadow)

맵 `m`에서 키 `x`의 값을 `v`로 갱신한 뒤 다시 `w`로 갱신해 보자. 어느 키를 조회해도 `m`에 두 번째 갱신만 적용한 맵과
결과가 같다.
-/

theorem t_update_shadow (m : totalMap α) (x : String) (v w : α) :
    updateTotal (updateTotal m x v) x w = updateTotal m x w := by sorry

/-!
#### 연습문제: 별 2개, 표준 (t_update_same)

문자열 `x`와 `y`에 전술 `by_cases h : x = y`를 쓰면 둘이 같은지에 따라 경우를 나눈다. 한 목표에는 가정 `h : x = y`가, 다른
목표에는 `h : ¬x = y`가 생긴다. 각 경우에 `h`를 쓰면 `if x = y then ... else ...`의 분기를 고를 수 있다. 예를 들어 `Basics`에서
본 `rw [ite_eq_left h]`나 `rw [ite_eq_right h]`를 쓴다. `by_cases`로 다음 정리를 증명한다. 키 `x`에 `m`에서 이미 갖고 있던
값을 다시 대입하면 결과는 `m`과 같다.
-/

theorem t_update_same (m : totalMap α) (x : String) : updateTotal m x (m x) = m := by sorry

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (t_update_permute)

마찬가지로 `by_cases`를 사용해 `updateTotal`의 마지막 성질을 증명한다. `m`의 서로 다른 두 키를 갱신할 때는 갱신 순서가
결과에 영향을 주지 않는다.
-/

theorem t_update_permute (m : totalMap α) (v w : α) (x y : String) (h : y ≠ x) :
    updateTotal (updateTotal m y w) x v = updateTotal (updateTotal m x v) y w := by sorry

/-!
## 부분 맵

마지막으로 전체 맵을 바탕으로 부분 맵을 정의한다. 원소 타입이 `α`인 부분 맵은 원소 타입이 `Option α`이고 기본 원소가
`none`인 전체 맵이다.
-/

abbrev partialMap (α : Type u) := totalMap (Option α)

def emptyPartial : partialMap α := empty none

def update (m : partialMap α) (x : String) (v : α) := updateTotal m x (some v)

def examplepmap := update (update emptyPartial "Turing" false) "Church" true

/-!
부분 맵에도 비슷한 표기를 도입한다. 마지막 부분이 비어 있을 때는 그 부분을 생략하는 표기도 쓸 수 있다.
-/

section
local notation:20 x:21 " |-> " v:21 " ; " m:20 => update m x v
local notation:20 x:21 " |-> " v:21 => update emptyPartial x v

example : examplepmap = ("Church" |-> true ; "Turing" |-> false) := rfl
end

/-!
전체 맵의 기본 보조정리들은 부분 맵으로 곧바로 옮길 수 있다.
-/

theorem apply_empty (x : String) : (emptyPartial : partialMap α) x = none := rfl

/-!
`update m x v`는 `updateTotal m x (some v)`로 계산되므로, 전체 맵에 관한 보조정리가 그대로 부분 맵에 관한 명제의 증명이
된다. 밑줄은 인수를 목표에서 알아내라는 뜻이다.
-/

theorem update_eq (m : partialMap α) (x : String) (v : α) : update m x v x = some v :=
  t_update_eq _ _ _

/-!
`update_eq`는 증명에서 매우 자주 쓴다. 이 보조정리에 `simp` 속성을 붙이면 전술 `simp`가 따로 알려 주지 않아도 찾아서
사용한다. `local`을 붙이면 속성의 효력이 현재 섹션이나 이름 공간, 파일 안으로 한정된다.
-/

section
attribute [local simp] update_eq

example (m : partialMap α) (x : String) (v : α) : update m x v x = some v := by simp
end

theorem update_neq (m : partialMap α) (x y : String) (v : α) (h : y ≠ x) :
    update m y v x = m x := t_update_neq _ _ _ _ h

theorem update_shadow (m : partialMap α) (x : String) (v w : α) :
    update (update m x v) x w = update m x w := t_update_shadow _ _ _ _

theorem update_same (m : partialMap α) (x : String) (v : α) (h : m x = some v) :
    update m x v = m := by
  unfold update
  rw [← h, t_update_same]

theorem update_permute (m : partialMap α) (x y : String) (v w : α) (h : y ≠ x) :
    update (update m y w) x v = update (update m x v) y w := t_update_permute _ _ _ _ _ h

/-!
한 가지 더 있다. 부분 맵에서는 한 맵의 모든 항목이 다른 맵에도 들어 있다는 ‘맵의 포함 관계’를 정의해 두면 편리하다.
-/

def includedin (m m' : partialMap α) := ∀ x v, m x = some v → m' x = some v

/-!
그러면 맵 갱신이 포함 관계를 보존한다는 다음 성질을 증명할 수 있다.
-/

theorem includedin_update {m m' : partialMap α} (x : String) (v : α) (h : includedin m m') :
    includedin (update m x v) (update m' x v) := by
  intro y w hy
  by_cases hxy : x = y
  · rw [hxy, update_eq] at hy
    rw [hxy, update_eq]
    exact hy
  · rw [update_neq _ _ _ _ hxy] at hy
    rw [update_neq _ _ _ _ hxy]
    exact h y w hy

/-!
이 성질은 변수를 바인딩하는 언어를 다룰 때 유용하다. 예를 들어 _Programming Language Foundations_에서 다룰 단순 타입 람다
계산에서는 주어진 스코프에 어떤 프로그램 변수가 정의되어 있는지 맵으로 기록한다.
-/

end LF.Maps
