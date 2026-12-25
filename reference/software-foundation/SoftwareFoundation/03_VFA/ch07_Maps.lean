import Std

namespace VFA.Maps

/-!
# 전체 맵과 부분 맵

이 짧은 장에서는 두 종류의 맵을 정의한다. 전체 맵은 찾는 키가 없으면 미리 정한 기본값을 반환한다. 부분 맵은
조회의 성공과 실패를 `Option`으로 구분한다. 이후 장에서는 다른 자료구조를 검증할 때 이 맵들을 사용한다.
-/

/-!
## 전체 맵

1권의 `Lists` 장에서는 키와 값의 쌍을 리스트에 담아 맵을 구현했다. 여기서는 함수를 사용한다. 함수로 구현하면 모든
키의 조회 결과가 같은 두 맵을 같은 맵으로 보는 외연적 관점을 취할 수 있다. 리스트 안의 키 중복이나 쌍의 순서를
따질 필요가 없어 맵을 쓰는 증명도 단순해진다.

타입 `α`의 값을 담는 전체 맵은 키를 받아 `α` 값을 돌려주는 함수다. 여기서는 간단히 자연수를 키로 사용한다.
-/

abbrev TotalMap (α : Type) := Nat → α

/-!
`t_empty`에 기본값을 주면 빈 전체 맵을 얻는다. 이 맵은 어떤 키를 조회해도 그 기본값을 반환한다.
-/

def t_empty (v : α) : TotalMap α := fun _ => v

/-!
더 흥미로운 것은 `t_update`다. 이 함수는 맵 `m`, 키 `k`, 값 `v`를 받아 새 맵을 반환한다. 새 맵은 `k`에 `v`를
대응시키고, 나머지 키에는 `m`과 같은 값을 대응시킨다.
-/

def t_update (m : TotalMap α) (k : Nat) (v : α) : TotalMap α :=
  fun j => if k = j then v else m j

/-!
이 정의는 고차 프로그래밍의 좋은 예다. `t_update`는 함수 `m`을 받아 원하는 맵처럼 동작하는 새 함수
`fun j => ...`를 돌려준다.

예를 들어 자연수를 불리언에 대응시키되 `3`에는 `true`, 나머지 키에는 `false`를 주는 맵을 다음과 같이 만들 수
있다.
-/

def examplemap := t_update (t_update (t_empty false) 1 false) 3 true

/-!
이로써 전체 맵의 정의가 끝났다. 키 조회는 곧 함수 적용이므로 `find` 연산을 따로 정의할 필요가 없다.
-/

theorem update_example1 : examplemap 0 = false := rfl
theorem update_example2 : examplemap 1 = false := rfl
theorem update_example3 : examplemap 2 = false := rfl
theorem update_example4 : examplemap 3 = true := rfl

/-!
뒤의 장에서 맵을 사용하려면 몇 가지 기본 성질이 필요하다. 다음 연습문제를 직접 풀지 않더라도 각 보조정리가 정확히
무슨 뜻인지는 짚고 넘어가라. 일부 증명에는 `Logic` 장에서 다룬 함수 외연성이 필요하다. Lean에서 함수 외연성은
정리 `funext`다. `funext j` 전술을 쓰면 두 맵의 등식이 임의의 키 `j`에서 조회한 값의 등식으로 바뀐다.

#### 연습문제: 별 1개, 표준 (t_apply_empty)

빈 맵은 모든 키에 대해 기본값을 반환한다.
-/

theorem t_apply_empty (x : Nat) (v : α) : t_empty v x = v := by sorry

/-!
#### 연습문제: 별 1개, 표준 (t_update_eq)

맵 `m`에서 키 `x`의 값을 `v`로 갱신한 뒤 같은 키 `x`를 조회하면 `v`를 얻는다.
-/

theorem t_update_eq (m : TotalMap α) (x : Nat) (v : α) :
    t_update m x v x = v := by sorry

/-!
#### 연습문제: 별 1개, 표준 (t_update_neq)

맵 `m`에서 키 `x`를 갱신한 뒤 다른 키 `y`를 조회하면 갱신 전 `m`에서 조회한 것과 같은 값을 얻는다.
-/

theorem t_update_neq (m : TotalMap α) (x y : Nat) (v : α) (h : x ≠ y) :
    t_update m x v y = m y := by sorry

/-!
#### 연습문제: 별 1개, 표준 (t_update_shadow)

맵 `m`에서 키 `x`의 값을 `v`로 갱신한 뒤 다시 `w`로 갱신해 보자. 어느 키를 조회해도 `m`에 두 번째 갱신만 적용한
맵과 결과가 같다.
-/

theorem t_update_shadow (m : TotalMap α) (x : Nat) (v w : α) :
    t_update (t_update m x v) x w = t_update m x w := by sorry

/-!
#### 연습문제: 별 1개, 표준 (t_update_same)

맵 `m`의 키 `x`에 이미 저장된 값을 그대로 다시 넣으면 `m`과 같은 맵을 얻는다.
-/

theorem t_update_same (m : TotalMap α) (x : Nat) : t_update m x (m x) = m := by sorry

/-!
#### 연습문제: 별 1개, 표준 (t_update_permute)

맵 `m`에서 서로 다른 두 키를 갱신할 때는 어떤 키를 먼저 갱신해도 결과가 같다.
-/

theorem t_update_permute (m : TotalMap α) (x y : Nat) (v w : α) (h : y ≠ x) :
    t_update (t_update m y w) x v = t_update (t_update m x v) y w := by sorry

/-!
## 부분 맵

`α` 타입의 값을 담는 부분 맵은 값의 타입이 `Option α`이고 기본값이 `none`인 전체 맵이다.
-/

abbrev PartialMap (α : Type) := TotalMap (Option α)
def empty : PartialMap α := t_empty none
def update (m : PartialMap α) (x : Nat) (v : α) := t_update m x (some v)

/-!
따라서 전체 맵에서 증명한 기본 보조정리를 모두 부분 맵에도 쉽게 적용할 수 있다. `update`를 `t_update`로 정의했으므로
대부분은 전체 맵에 대한 보조정리의 특수한 경우일 뿐이다. 이 정리들은 위 연습문제에 의존하므로 연습문제를 풀어야
완성된다.
-/

theorem apply_empty (x : Nat) : (empty : PartialMap α) x = none := rfl
theorem update_eq (m : PartialMap α) (x : Nat) (v : α) : update m x v x = some v :=
  t_update_eq _ _ _
theorem update_neq (m : PartialMap α) (x y : Nat) (v : α) (h : x ≠ y) :
    update m x v y = m y := t_update_neq _ _ _ _ h
theorem update_shadow (m : PartialMap α) (x : Nat) (v w : α) :
    update (update m x v) x w = update m x w := t_update_shadow _ _ _ _

/-!
`update_same`에서는 먼저 가정 `h : m x = some v`를 오른쪽에서 왼쪽으로 사용한다. 그러면 목표가 `t_update_same`의
특수한 경우로 바뀐다.
-/

theorem update_same (m : PartialMap α) (x : Nat) (v : α) (h : m x = some v) :
    update m x v = m := by
  unfold update
  rw [← h]
  exact t_update_same m x
theorem update_permute (m : PartialMap α) (x y : Nat) (v w : α) (h : y ≠ x) :
    update (update m y w) x v = update (update m x v) y w := t_update_permute _ _ _ _ _ h

end VFA.Maps
