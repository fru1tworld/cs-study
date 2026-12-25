import SoftwareFoundation.«01_LF».ch07_IndProp
import Std

/-!
# 간결하게 배우는 증명 자동화
-/

namespace LF.AltAuto

/-!
지금까지는 Lean의 전술을 몇 가지만 사용해 직접 증명했다. Lean에는 증명의 일부를 자동으로 구성하는 강력한
기능도 있다. 익숙해지는 데는 수고가 들지만, 반복적인 세부 단계에 매달리지 않고 더 복잡한 정의와 흥미로운
성질을 다룰 수 있다.

이 장에서는 다음 내용을 살펴본다.

  - 여러 전술을 조합하는 _전술 조합자_
  - 가설의 이름을 쉽게 다루고 증명을 유지보수하기 편하게 해 주는 전술
  - 일정한 범위의 정리를 사람의 도움 없이 증명하는 _자동 해결기_
  - `solve_by_elim` 전술을 이용한 _증명 탐색_
  - 전술을 직접 작성하는 _매크로_

이 기능들을 쓰면 놀랄 만큼 짧게 증명할 수 있다. 잘 활용하면 기반이 되는 정의가 바뀌어도 증명이 쉽게
깨지지 않고 유지보수하기 편해진다.

이 장은 `Imp`와 `Auto` 두 장을 대신해 읽을 수 있다. 두 장은 프로그래밍 언어의 메타이론을 예로 들어 자동화를
설명하지만, 다루는 내용은 대체로 같다. 증명 탐색은 _Programming Language Foundations_의 `UseAuto` 장에서 더
깊이 다룬다.

자동화의 장점을 간단한 예로 살펴보자. `IndProp`에서 형식화한 정규식으로 돌아가 보자. 서로 다른 정규식들이
같은 문자열 집합을 나타낼 수 있다. 예를 들어 `.app .eps r`이 인식하는 문자열은 정확히 `r`이 인식하는
문자열이다. 이 사실을 정규식 전체에 적용해 원래 식보다 간단한 식을 얻는 ‘최적화’ 함수를 작성할 수 있다.
편의상 한 번 최적화한 결과에 새로 나타난 식을 다시 최적화하지는 않는다.

흥미로운 경우는 보조 함수 `dropEps`가 처리한다. 인수 `l`은 이어 붙이기의 원래 왼쪽 식이고, `a`와 `b`는 양쪽을
각각 최적화한 식이다.
-/

open LF.IndProp

private def dropEps (l a b : RegExp α) : RegExp α :=
  match l with
  | .eps => b
  | _ => .app a b

def re_opt_e : RegExp α → RegExp α
  | .app l r => dropEps l (re_opt_e l) (re_opt_e r)
  | .union l r => .union (re_opt_e l) (re_opt_e r)
  | .star r => .star (re_opt_e r)
  | .eps => .eps
  | .emptySet => .emptySet
  | .char x => .char x

/-!
정규식과 ‘최적화한’ 정규식이 동치임을 보이고 싶다. 동치의 한 방향은 다음과 같고 반대 방향도 비슷하다.
-/

private theorem dropEps_sound {s t : List α} {l a b : RegExp α}
    (hl : Matches s l) (ha : Matches s a) (hb : Matches t b) : Matches (s ++ t) (dropEps l a b) := by
  cases l with
  | emptySet =>
    simp only [dropEps]
    apply Matches.app
    · exact ha
    · exact hb
  | eps =>
    simp only [dropEps]
    cases hl
    exact hb
  | char x =>
    simp only [dropEps]
    apply Matches.app
    · exact ha
    · exact hb
  | app l₁ l₂ =>
    simp only [dropEps]
    apply Matches.app
    · exact ha
    · exact hb
  | union l₁ l₂ =>
    simp only [dropEps]
    apply Matches.app
    · exact ha
    · exact hb
  | star l₁ =>
    simp only [dropEps]
    apply Matches.app
    · exact ha
    · exact hb

theorem re_opt_e_match {s : List α} {r : RegExp α} (h : Matches s r) : Matches s (re_opt_e r) := by
  induction h with
  | eps => simp only [re_opt_e]; apply Matches.eps
  | char x => simp only [re_opt_e]; apply Matches.char
  | app hl _ il ir =>
    simp only [re_opt_e]
    apply dropEps_sound
    · exact hl
    · exact il
    · exact ir
  | unionL _ ih => simp only [re_opt_e]; apply Matches.unionL; exact ih
  | unionR _ ih => simp only [re_opt_e]; apply Matches.unionR; exact ih
  | star0 r => simp only [re_opt_e]; apply Matches.star0
  | starApp _ _ il ir =>
    simp only [re_opt_e]
    apply Matches.starApp
    · exact il
    · exact ir

/-!
이 증명에서는 같은 과정을 너무 많이 반복한다. 다른 유사한 변환까지 처리하도록 최적화 함수를 확장하면
반복이 실제 문제가 된다. 다음에 살펴볼 _전술 조합자_로 증명을 간결하게 만들어 보자.

## 전술 조합자

_전술 조합자_는 다른 전술을 인수로 받는 전술이다. 말하자면 ‘고차 전술’이다.

### `try` 조합자

`t`가 전술이라면 `try t`는 대체로 `t`처럼 동작한다. 단, `t`가 실패하면 `try t`는 아무것도 바꾸지 않고
_성공_한다.
-/

theorem silly1 (n : Nat) : 1+n = Nat.succ n := by
  try rfl         -- `rfl`이 실패하므로 아무 일도 하지 않는다
  try omega       -- 여기서는 `omega`를 실행하는 것과 같다

theorem silly2 {P : Prop} : P → P := by
  intro h
  fail_if_success rfl
  try rfl         -- 증명 상태는 그대로다
  exact h

/-!
(`fail_if_success t`는 `t`가 실패할 때만 성공하고 아무것도 바꾸지 않는다. 이 장에서는 어떤 방법이 통하지
않는다는 말을 확인하는 데 쓴다.)

이렇게 모든 단계를 직접 작성하는 증명에는 `try`를 쓸 이유가 별로 없다. 하지만 자동화할 때는 다음에 소개할
`<;>` 조합자와 함께 쓰면 유용하다.

### 순차 조합자 `<;>`

`t <;> t'`는 먼저 `t`를 실행한 뒤 `t`가 만든 _각 하위 목표에_ `t'`를 실행한다. (`t; t'`로 쓰거나 두 줄에 나누어
쓰면 `t'`가 남은 목표 가운데 _첫 번째_만 다룬다는 점이 다르다.)

예를 들어 다음의 간단한 보조정리를 보자.
-/

theorem simple_semi (n : Nat) : ((n+1) == 0) = false := by
  cases n with
  -- 하위 목표 두 개가 남고, 둘 다 같은 방식으로 해결한다.
  | zero => simp
  | succ n' => simp

/-!
`<;>` 조합자를 사용하면 증명을 다음과 같이 줄일 수 있다.
-/

theorem simple_semi' (n : Nat) : ((n+1) == 0) = false := by
  cases n <;>     -- 현재 목표를 나누고
    simp          -- 그 결과로 생긴 각 하위 목표에 `simp`를 적용한다

/-!
이 예에서는 계산만으로 하위 목표가 끝나므로 `rfl`을 써도 된다. (사실 `n+1`이 어떤 수의 다음 수라는 것이 바로
보이므로 경우를 나누지 않고 `rfl`만으로도 증명된다.)
-/

theorem simple_semi'' (n : Nat) : ((n+1) == 0) = false := by
  cases n <;> rfl

/-!
#### 연습문제: 별 3개, 표준 (try_sequence)

`try`와 `<;>`를 사용해 다음 정리들을 증명하라. 위의 `simple_semi''`처럼 각 증명 스크립트는 하나로 이어진 전술의
열 `t₁ <;> ... <;> tₙ`이어야 한다. 이런 증명을 ‘한 번에 끝내는’ 증명이라고 하자. (여러 단계를 사슬의 한
고리로 묶으려면 `(t; t')`처럼 괄호를 쓴다.)

힌트: `induction l <;> ...` 다음에는 새 변수와 가설에 직접 쓸 수 있는 이름이 없다. `rename_i h t ih`는 그중
마지막 세 개에 이름을 붙인다.
-/

theorem andb_eq_orb (b c : Bool) : (b && c) = (b || c) → b = c := by sorry

theorem add_assoc (n m p : Nat) : n+(m+p) = n+m+p := by sorry

def nonzeros : List Nat → List Nat
  | [] => []
  | 0 :: t => nonzeros t
  | (n+1) :: t => (n+1) :: nonzeros t

theorem nonzeros_app (l₁ l₂ : List Nat) : nonzeros (l₁ ++ l₂) = nonzeros l₁ ++ nonzeros l₂ := by sorry

/-!
`try`와 `<;>`를 함께 사용하면 정규식 최적화에 관한 증명도 개선할 수 있다. 경우마다 `simp only [re_opt_e]`를 적을
필요도 없다. `with` 바로 뒤에 쓴 전술은 각 분기보다 먼저 모든 경우에 실행된다.
-/

theorem re_opt_e_match' {s : List α} {r : RegExp α} : Matches s r → Matches s (re_opt_e r) := by
  intro h
  -- 여기서 모든 경우에 `simp only`를 적용한다.
  induction h with simp only [re_opt_e]
  | eps => exact .eps
  | char x => exact .char x
  | @app s l t r hl _ il ir =>
    cases l <;> simp only [dropEps] <;>
      -- 대부분의 경우는 같은 패턴을 따른다. `apply Matches.app`은 하위 목표 두 개를 만든다.
      -- `try exact il`은 _양쪽 모두_에 실행되지만 첫 번째에서만 성공한다. 남은 두 번째 목표에는
      -- `exact ir`이 실행된다.
      try (apply Matches.app <;> (try exact il) <;> exact ir)
    -- 따로 살펴볼 것은 `l = .eps`인 경우다. 이때 `try ...`는 아무것도 하지 않으므로 `l`이 빈 문자열만
    -- 인식한다는 사실을 사용해야 한다.
    cases hl
    exact ir
  | unionL _ ih => exact .unionL ih
  | unionR _ ih => exact .unionR ih
  | star0 r => exact .star0 _
  | starApp _ _ il ir => exact .starApp il ir

/-!
(`@app s l t r hl _ il ir`의 `@`를 쓰면 생성자의 암시적 인수에도 이름을 붙일 수 있다. 여기서는 `l`이라는 이름이
필요하다.)

### 목표마다 다른 전술 적용하기

`t <;> t'`는 모든 하위 목표를 똑같이 다룬다. 목표마다 다르게 다루어야 하면 지금까지 써 온 것처럼 `with` 뒤에
분기를 적는다. 예를 들어 다음 증명에서는 기초 경우와 귀납 경우에 각각 어느 전술을 쓰는지 한눈에 볼 수 있다.
-/

theorem app_length (a b : List α) : (a ++ b).length = a.length + b.length := by
  induction a with
  | nil => simp only [List.nil_append, List.length_nil]; omega
  | cons x t ih => simp only [List.cons_append, List.length_cons]; omega

/-!
두 경우에 공통된 부분은 밖으로 빼낼 수 있다. 첫 단계는 `with` 뒤로 옮기고, 같은 방식으로 끝나는 분기들은
오른쪽을 하나로 합친다.
-/

theorem app_length' (a b : List α) : (a ++ b).length = a.length + b.length := by
  induction a with simp only [List.nil_append, List.cons_append, List.length_nil, List.length_cons]
  | nil | cons => omega

/-!
여기서 유용한 재료가 두 가지 더 있다. 항등 전술 `skip`은 증명 상태를 바꾸지 않고 항상 성공한다. `first | t₁ |
t₂ | ...`는 주어진 전술 가운데 처음으로 성공하는 것을 실행하고, 모두 실패하면 실패한다. (따라서 `try t`는
`first | t | skip`과 같다.) `first`를 쓰면 `<;>`로 이은 사슬에서도 목표를 서로 다르게 다룰 수 있다. 각 목표에
맞는 첫 번째 대안이 쓰이기 때문이다.
-/

example (b c : Bool) (h : (b && c) = true) : b = true := by
  cases b <;> first
    | rfl
    | contradiction

/-!
#### 연습문제: 별 1개, 표준 (notry_sequence)

다음 정리를 `induction`으로 시작하는 한 번에 끝나는 증명으로 증명하라. 이번에는 `try`를 사용하지 마라.
-/

theorem add_assoc' (n m p : Nat) : n+(m+p) = n+m+p := by sorry

/-!
이 방법들을 쓰면 최적화 증명을 조금 더 정리할 수 있다. 분기 `| _ =>`는 앞에서 언급하지 않은 모든 생성자를
처리한다.
-/

theorem re_opt_e_match'' {s : List α} {r : RegExp α} : Matches s r → Matches s (re_opt_e r) := by
  intro h
  induction h with simp only [re_opt_e]
  | eps | char | star0 => constructor               -- <===
  | @app s l t r hl _ il ir =>
    cases l with simp only [dropEps]
    | eps => cases hl; exact ir
    | _ => exact .app il ir                         -- <===
  | unionL _ ih => exact .unionL ih
  | unionR _ ih => exact .unionR ih
  | starApp _ _ il ir => exact .starApp il ir

/-!
`IndProp`에서 증명한 보조정리도 예로 보자.
-/

theorem star_app' {s t : List α} {r : RegExp α} :
    Matches s (.star r) → Matches t (.star r) → Matches (s ++ t) (.star r) := by
  intro h
  generalize hq : RegExp.star r = r' at h
  induction h with
  | eps => contradiction
  | char x => contradiction
  | app _ _ _ _ => contradiction
  | unionL _ _ => contradiction
  | unionR _ _ => contradiction
  | star0 r'' => intro ht; exact ht
  | starApp hs _ _ ih =>
    intro ht
    rw [List.append_assoc]
    apply Matches.starApp
    · exact hs
    · apply ih
      · exact hq
      · exact ht

/-!
`| _ =>`를 사용하면 다음과 같이 줄일 수 있다.
-/

theorem star_app'' {s t : List α} {r : RegExp α} :
    Matches s (.star r) → Matches t (.star r) → Matches (s ++ t) (.star r) := by
  intro h
  generalize hq : RegExp.star r = r' at h
  induction h with
  | star0 r'' => intro ht; exact ht
  | starApp hs _ _ ih =>
    intro ht
    rw [List.append_assoc]
    exact .starApp hs (ih hq ht)
  | _ => contradiction                              -- <===

/-!
### `repeat` 조합자

`repeat`는 전술 하나를 받아 그 전술이 실패할 때까지 적용한다. 긴 리스트에 `10`이 들어 있음을 보이는 예를
살펴보자. 원소가 리스트에 있다는 것은 생성자가 두 개인 귀납적 명제다. `List.Mem.head`는 첫 번째 원소가
리스트에 있다는 뜻이고, `List.Mem.tail`은 나머지 부분에 있으면 충분하다는 뜻이다.
-/

theorem In10 : 10 ∈ ([1,2,3,4,5,6,7,8,9,10] : List Nat) := by
  repeat (first | exact List.Mem.head _ | apply List.Mem.tail)

/-!
`repeat t`는 실패하지 않는다. 처음부터 목표에 `t`를 적용할 수 없어도 `repeat`는 원래 목표를 그대로 두고
성공한다. 즉, 반복 횟수는 0이 된다.
-/

example : 10 ∈ ([1,2,3,4,5,6,7,8,9,10] : List Nat) := by
  repeat exact List.Mem.head _      -- 0번 반복한다
  repeat (apply List.Mem.tail; try exact List.Mem.head _)

/-!
`repeat t`가 `t`를 적용하는 횟수에는 상한도 없다. `t`가 항상 성공하면 `repeat t`는 계속 반복된다. 예를 들어
`skip`은 항상 성공하므로 `repeat skip`은 끝나지 않고, 결국 Lean이 기다리다 못해 “(deterministic) timeout”
오류를 낸다. Lean의 일반적인 재귀 정의는 반드시 종료하지만, 전술 실행에는 그런 보장이 없다. 그래도 Lean의
논리적 일관성에는 영향이 없다. `repeat`를 비롯한 전술은 Lean이 증명을 구성하도록 안내할 뿐이다. 그 과정이
끝나지 않으면 증명을 얻지 못한 것이지 잘못된 증명을 얻은 것은 아니다.

#### 연습문제: 별 1개, 표준 (ev100)

100이 짝수임을 증명하라. 짧은 스크립트로 증명할 수 있다.
-/

theorem ev100 : Ev 100 := by sorry

/-!
### 최적화 연습문제

#### 연습문제: 별 4개, 표준 (re_opt)

다음은 더 많은 변환을 처리하는 정규식 최적화 함수다. 앞에서처럼 패턴 매칭은 보조 함수가 맡는다. `l`과 `r`은
원래의 하위 식이고 `a`와 `b`는 이를 최적화한 식이다.
-/

private def optApp (l r a b : RegExp α) : RegExp α :=
  match l, r with
  | _, .emptySet => .emptySet
  | .eps, _ => b
  | _, .eps => a
  | _, _ => .app a b

private def optUnion (l r a b : RegExp α) : RegExp α :=
  match l, r with
  | .emptySet, _ => b
  | _, .emptySet => a
  | _, _ => .union a b

private def optStar (r a : RegExp α) : RegExp α :=
  match r with
  | .emptySet | .eps => .eps
  | _ => .star a

def re_opt : RegExp α → RegExp α
  | .app l r => optApp l r (re_opt l) (re_opt r)
  | .union l r => optUnion l r (re_opt l) (re_opt r)
  | .star r => optStar r (re_opt r)
  | .emptySet => .emptySet
  | .eps => .eps
  | .char x => .char x

/-!
다음은 이 함수의 정확성을 한 방향으로 직접 증명한 것이다. 같은 작업을 상당히 많이 반복한다. 보조 함수가
쓰이는 경우마다 보조정리가 하나씩 있고, 정리 `re_opt_match`가 이들을 모은다.
-/

private theorem optApp_sound {s t : List α} {l r a b : RegExp α}
    (hl : Matches s l) (hr : Matches t r) (ha : Matches s a) (hb : Matches t b) :
    Matches (s ++ t) (optApp l r a b) := by
  cases l with
  | emptySet => cases hl
  | eps =>
    cases hl
    cases r with
    | emptySet => cases hr
    | eps => exact hb
    | char y => exact hb
    | app r₁ r₂ => exact hb
    | union r₁ r₂ => exact hb
    | star r₁ => exact hb
  | char x =>
    cases r with
    | emptySet => cases hr
    | eps => cases hr; rw [List.append_nil]; exact ha
    | char y =>
      apply Matches.app
      · exact ha
      · exact hb
    | app r₁ r₂ =>
      apply Matches.app
      · exact ha
      · exact hb
    | union r₁ r₂ =>
      apply Matches.app
      · exact ha
      · exact hb
    | star r₁ =>
      apply Matches.app
      · exact ha
      · exact hb
  | app l₁ l₂ =>
    cases r with
    | emptySet => cases hr
    | eps => cases hr; rw [List.append_nil]; exact ha
    | char y =>
      apply Matches.app
      · exact ha
      · exact hb
    | app r₁ r₂ =>
      apply Matches.app
      · exact ha
      · exact hb
    | union r₁ r₂ =>
      apply Matches.app
      · exact ha
      · exact hb
    | star r₁ =>
      apply Matches.app
      · exact ha
      · exact hb
  | union l₁ l₂ =>
    cases r with
    | emptySet => cases hr
    | eps => cases hr; rw [List.append_nil]; exact ha
    | char y =>
      apply Matches.app
      · exact ha
      · exact hb
    | app r₁ r₂ =>
      apply Matches.app
      · exact ha
      · exact hb
    | union r₁ r₂ =>
      apply Matches.app
      · exact ha
      · exact hb
    | star r₁ =>
      apply Matches.app
      · exact ha
      · exact hb
  | star l₁ =>
    cases r with
    | emptySet => cases hr
    | eps => cases hr; rw [List.append_nil]; exact ha
    | char y =>
      apply Matches.app
      · exact ha
      · exact hb
    | app r₁ r₂ =>
      apply Matches.app
      · exact ha
      · exact hb
    | union r₁ r₂ =>
      apply Matches.app
      · exact ha
      · exact hb
    | star r₁ =>
      apply Matches.app
      · exact ha
      · exact hb

private theorem optUnion_left {s : List α} {l a : RegExp α} (r b : RegExp α)
    (hl : Matches s l) (ha : Matches s a) : Matches s (optUnion l r a b) := by
  cases l with
  | emptySet => cases hl
  | eps =>
    cases r with
    | emptySet => exact ha
    | eps => apply Matches.unionL; exact ha
    | char y => apply Matches.unionL; exact ha
    | app r₁ r₂ => apply Matches.unionL; exact ha
    | union r₁ r₂ => apply Matches.unionL; exact ha
    | star r₁ => apply Matches.unionL; exact ha
  | char x =>
    cases r with
    | emptySet => exact ha
    | eps => apply Matches.unionL; exact ha
    | char y => apply Matches.unionL; exact ha
    | app r₁ r₂ => apply Matches.unionL; exact ha
    | union r₁ r₂ => apply Matches.unionL; exact ha
    | star r₁ => apply Matches.unionL; exact ha
  | app l₁ l₂ =>
    cases r with
    | emptySet => exact ha
    | eps => apply Matches.unionL; exact ha
    | char y => apply Matches.unionL; exact ha
    | app r₁ r₂ => apply Matches.unionL; exact ha
    | union r₁ r₂ => apply Matches.unionL; exact ha
    | star r₁ => apply Matches.unionL; exact ha
  | union l₁ l₂ =>
    cases r with
    | emptySet => exact ha
    | eps => apply Matches.unionL; exact ha
    | char y => apply Matches.unionL; exact ha
    | app r₁ r₂ => apply Matches.unionL; exact ha
    | union r₁ r₂ => apply Matches.unionL; exact ha
    | star r₁ => apply Matches.unionL; exact ha
  | star l₁ =>
    cases r with
    | emptySet => exact ha
    | eps => apply Matches.unionL; exact ha
    | char y => apply Matches.unionL; exact ha
    | app r₁ r₂ => apply Matches.unionL; exact ha
    | union r₁ r₂ => apply Matches.unionL; exact ha
    | star r₁ => apply Matches.unionL; exact ha

private theorem optUnion_right {s : List α} {r b : RegExp α} (l a : RegExp α)
    (hr : Matches s r) (hb : Matches s b) : Matches s (optUnion l r a b) := by
  cases l with
  | emptySet => exact hb
  | eps =>
    cases r with
    | emptySet => cases hr
    | eps => apply Matches.unionR; exact hb
    | char y => apply Matches.unionR; exact hb
    | app r₁ r₂ => apply Matches.unionR; exact hb
    | union r₁ r₂ => apply Matches.unionR; exact hb
    | star r₁ => apply Matches.unionR; exact hb
  | char x =>
    cases r with
    | emptySet => cases hr
    | eps => apply Matches.unionR; exact hb
    | char y => apply Matches.unionR; exact hb
    | app r₁ r₂ => apply Matches.unionR; exact hb
    | union r₁ r₂ => apply Matches.unionR; exact hb
    | star r₁ => apply Matches.unionR; exact hb
  | app l₁ l₂ =>
    cases r with
    | emptySet => cases hr
    | eps => apply Matches.unionR; exact hb
    | char y => apply Matches.unionR; exact hb
    | app r₁ r₂ => apply Matches.unionR; exact hb
    | union r₁ r₂ => apply Matches.unionR; exact hb
    | star r₁ => apply Matches.unionR; exact hb
  | union l₁ l₂ =>
    cases r with
    | emptySet => cases hr
    | eps => apply Matches.unionR; exact hb
    | char y => apply Matches.unionR; exact hb
    | app r₁ r₂ => apply Matches.unionR; exact hb
    | union r₁ r₂ => apply Matches.unionR; exact hb
    | star r₁ => apply Matches.unionR; exact hb
  | star l₁ =>
    cases r with
    | emptySet => cases hr
    | eps => apply Matches.unionR; exact hb
    | char y => apply Matches.unionR; exact hb
    | app r₁ r₂ => apply Matches.unionR; exact hb
    | union r₁ r₂ => apply Matches.unionR; exact hb
    | star r₁ => apply Matches.unionR; exact hb

private theorem optStar_zero (r a : RegExp α) : Matches [] (optStar r a) := by
  cases r with
  | emptySet => apply Matches.eps
  | eps => apply Matches.eps
  | char x => apply Matches.star0
  | app r₁ r₂ => apply Matches.star0
  | union r₁ r₂ => apply Matches.star0
  | star r₁ => apply Matches.star0

private theorem optStar_step {s t : List α} {r a : RegExp α} (hr : Matches s r)
    (ha : Matches s a) (ht : Matches t (optStar r a)) : Matches (s ++ t) (optStar r a) := by
  cases r with
  | emptySet => cases hr
  | eps => cases hr; exact ht
  | char x =>
    apply Matches.starApp
    · exact ha
    · exact ht
  | app r₁ r₂ =>
    apply Matches.starApp
    · exact ha
    · exact ht
  | union r₁ r₂ =>
    apply Matches.starApp
    · exact ha
    · exact ht
  | star r₁ =>
    apply Matches.starApp
    · exact ha
    · exact ht

theorem re_opt_match {s : List α} {r : RegExp α} (h : Matches s r) : Matches s (re_opt r) := by
  induction h with
  | eps => apply Matches.eps
  | char x => apply Matches.char
  | app hl hr il ir =>
    apply optApp_sound
    · exact hl
    · exact hr
    · exact il
    · exact ir
  | unionL hl il =>
    apply optUnion_left
    · exact hl
    · exact il
  | unionR hr ir =>
    apply optUnion_right
    · exact hr
    · exact ir
  | star0 r => apply optStar_zero
  | starApp hr _ ir it =>
    apply optStar_step
    · exact hr
    · exact ir
    · exact it

/-!
지금까지 배운 전술 조합자로 증명을 줄여 보라. 위의 보조정리와 정리는 모두 합해 200줄이 넘는다. 한 줄에 담는
내용의 양을 비슷하게 유지하면서 `re_opt_match'`를 50줄 이하로 증명하라. `re_opt_match`와 그 앞의 보조정리는
쓰지 않는다. `induction`의 일곱 경우를 각각 한 번에 끝나는 증명으로 해결해 보라.

힌트: 안쪽부터 작업하라. 먼저 `induction`을 쓰고 각 경우에 보조정리의 증명을 복사한다. 함수는
`simp only [re_opt, optApp]`로 펼친다. 그런 다음 가장 안쪽 경우부터 자동화하고 바깥으로 나아가라. 증명 전체가
여전히 컴파일되는지 자주 확인하라. 컴파일에 실패하면 다시 컴파일되는 지점까지 최근 변경을 되돌려라.
-/

theorem re_opt_match' {s : List α} {r : RegExp α} : Matches s r → Matches s (re_opt r) := by sorry

/-!
## 가설 이름을 직접 쓰지 않아도 되는 전술

지금까지는 가설의 이름을 알아야 했다. 예를 들어 다음의 간단한 정리를 증명할 때는 `h`라는 이름을 스크립트에
직접 쓴다.
-/

theorem hyp_name {P : Prop} : P → P := by
  intro h
  exact h

/-!
`h`라는 이름을 지어 주고 그 이름을 기억해야 했다. 나중에 이름을 바꾸려면 쓰인 곳을 모두 고쳐야 한다. 정리에
인수를 추가할 때도 `intro` 뒤의 이름 목록을 손봐야 한다. 증명이 커지면 이런 작업 때문에 유지보수가 어렵다.
그래서 Lean은 가설 이름을 직접 쓰지 않고 스크립트를 작성할 수 있는 전술을 제공한다.

`intros`만 써서 이름을 정하지 않으면 Lean이 임의로 이름을 지어 `a✝`처럼 단검표를 붙인다. 이런 이름은 _직접 쓸
수 없는_ 이름이다. 스크립트에서 언급할 수 없으므로 아무도 그 이름에 의존하지 않게 된다.

### `assumption` 전술

`assumption`을 사용하면 앞의 증명이 간결해진다. 이 전술은 가설 중에 목표와 같은 것이 있으면 그 가설로 증명을
끝낸다.
-/

theorem no_hyp_name {P : Prop} : P → P := by
  intros
  assumption

/-!
가설에 이름을 붙이면 스크립트 자체만으로도 증명을 이해하기 쉽다는 의견도 있다. 경우에 따라서는 맞는 말이다.
하지만 위의 두 증명을 비교하면 첫 번째는 불필요한 세부 사항까지 적은 반면, 두 번째는 ‘가정으로부터 결론이
바로 따른다’는 한마디로 읽을 수 있다.

어쨌든 Lean 증명 스크립트는 잘 쓴 비형식적 수학 증명처럼 독자에게 통찰을 주는 경우가 많지 않다. 가설 이름
하나하나에 설명을 담는 데 너무 신경 쓸 필요는 없을지도 모른다.

### `contradiction` 전술

`contradiction`은 가설이 `False`이거나 서로 다른 생성자가 같다는 등식처럼 명백히 불가능한 경우, 또는 두 가설이
서로 모순인 경우를 처리한다.
-/

theorem false_assumed : False → 0 = 1 := by
  intro h
  cases h

theorem false_assumed' : False → 0 = 1 := by
  intros
  contradiction

theorem contras {P : Prop} : P → ¬P → 0 = 1 := by
  intro hp hnp
  exfalso
  apply hnp
  exact hp

theorem contras' {P : Prop} : P → ¬P → 0 = 1 := by
  intros
  contradiction

/-!
### `subst` 전술

`subst`는 변수를 모든 곳에서 다른 식으로 치환한 뒤 문맥에서 없앤다. 변형인 `subst_vars`는 가능한 모든 변수에
이 일을 한다. 덕분에 `rw`에 가설 이름을 적지 않아도 된다.
-/

theorem many_eq (n m o p : Nat) : n = m → o = p → [n,o] = [m,p] := by
  intro hnm hop
  rw [hnm]
  rw [hop]

theorem many_eq' (n m o p : Nat) : n = m → o = p → [n,o] = [m,p] := by
  intros
  subst_vars
  rfl

/-!
이 전술의 형태를 정리하면 다음과 같다.

  - `subst x`는 문맥에서 `x = e`나 `e = x` 형태의 가정을 찾은 뒤, 문맥 전체와 현재 목표에서 `x`를 `e`로 바꾸고 그
    가정을 제거한다.
  - `subst h`는 특정한 가정 `h`로 같은 일을 한다.
  - `subst_vars`는 `x = e`나 `e = x` 형태의 가정을 _모두_ 치환해 없앤다.

### `constructor` 전술

`constructor`는 알맞은 `inductive` 정의에서 목표에 적용할 수 있는 생성자 `c`를 찾는다.
-/

#check (Ev.zero : Ev 0)
-- ==> Ev.zero : Ev 0

#check @Ev.step
-- ==> @Ev.step : ∀ {n : Nat}, Ev n → Ev (n + 2)

example (n : Nat) : Ev (n+n) := by
  induction n with
  | zero => constructor             -- `Ev.zero`를 적용한다
  | succ n _ =>
    rw [Nat.add_add_add_comm]       -- 이제 목표는 `Ev (n + n + (1 + 1))`이다
    constructor                     -- `Ev.step`을 적용한다
    assumption

/-!
여러 생성자를 적용할 수 있으면 `constructor`는 `inductive` 정의에 먼저 나온 생성자를 선택한다. 그것이 원하는
생성자와 다를 수 있으므로 이런 경우 Lean이 경고를 출력한다. 예를 들어 목표가 `P ∨ Q`이면 항상 왼쪽을 고른다.

## 자동 해결기

Lean에는 특정 종류의 목표를 완전히 자동으로 해결하는 전용 전술이 여럿 있다. 각각 특정한 수학 또는 논리 분야의
검증을 위해 개발한 알고리즘을 사용한다.

일부 자동 해결기는 _결정 절차_다. 결정 절차는 반드시 종료하고 항상 올바른 답을 낸다. 여기서는 올바른 증명을
찾거나 목표가 타당하지 않다는 것을 정확히 판정한다는 뜻이다. 반면 _불완전한_ 자동 해결기는 목표가 타당해도
증명을 찾지 못할 수 있다.

### 선형 정수 산술과 `omega` 전술

`omega`는 선형 정수 산술(프레스버거 산술)의 결정 절차 대부분을 구현한다. 입력으로는 다음 요소를 조합한 목표와
가설을 받는다.

  - `Nat`과 `Int` 타입의 변수와 상수
  - 산술 연산자 `+`, `-`와 상수에 의한 `*`, `/`, `%`
  - 등호 `=`, `≠`와 순서 관계 `<`, `>`, `≤`, `≥`
  - 논리 연결자 `∧`, `∨`, `¬`, `→`, `↔`

_선형_ 목표는 `c₁ * x₁ + ... + cₙ * xₙ` 형태의 식 사이에 성립하는 등식이나 부등식을 다룬다. 여기서 `cᵢ`는
상수이고 `xᵢ`는 변수다.

  - 선형 목표에서는 `omega`가 목표를 해결하거나 실패한다. 실패하면 대개 실제로 그 목표가 타당하지 않다는
    뜻이며, 오류 메시지가 반례가 될 만한 값을 설명해 준다. (드물게 예외가 있다. 전체 알고리즘의 일부 단계는
    구현되지 않았다.)
  - 비선형 목표에서도 `omega`는 목표를 해결하거나 실패한다. 두 변수의 곱이나 지수가 변수인 거듭제곱은
    미지수 하나로 취급한다. 따라서 이 경우 실패했다고 해서 목표가 타당하지 않은 것은 아니다. 비선형성 때문에
    `omega`가 증명할 수 있는 범위를 벗어났을 수도 있다.

`omega`는 필요에 따라 가설 도입도 수행한다.
-/

theorem lia_succeed1 (n : Nat) : n > 0 → n*2 > n := by
  omega

example (n k : Nat) (h : n*k = 3) : n*k + 1 = 4 := by
  omega     -- 비선형이지만 해결할 수 있다

theorem lia_succeed2 (n m : Nat) : n*m = m*n := by
  fail_if_success omega   -- `n*m`과 `m*n`은 서로 다른 미지수다
  exact Nat.mul_comm n m

example : (0 : Nat) ≠ 1 := by
  fail_if_success
    have : (0 : Nat) = 1 := by omega    -- 이 주장은 타당하지 않다
  omega

example (n : Nat) (h : n ≥ 1) : 2 ^ n = 2 * 2 ^ (n - 1) := by
  fail_if_success omega   -- 타당한 비선형 목표지만 `omega`로는 해결할 수 없다
  cases n with
  | zero => contradiction
  | succ n => rw [Nat.add_sub_cancel, Nat.pow_succ, Nat.mul_comm]

/-!
산술 목표를 해결하는 다른 전술도 있다. 예를 들어 잠시 뒤 다시 만날 `grind`에는 정수의 덧셈과 곱셈을 일반화한
대수 구조인 _가환환_의 방정식을 푸는 해결기가 들어 있다. 이 해결기는 `Nat`에도 쓸 수 있다.
-/

theorem mult_comm (n m : Nat) : n*m = m*n := by
  grind

example (a b : Nat) : (a+b)*(a+b) = a*a + 2*a*b + b*b := by
  fail_if_success omega
  grind

/-!
### 등식과 `grind` 전술

`omega`는 덧셈과 상수를 곱하는 곱셈의 성질을 이용해 등식을 증명한다. 더 기초적인 접근법은 식에 나타나는 모든
함수를 동작을 알 수 없는 블랙박스로 보는 것이다. 그래도 등호 자체의 성질만으로 증명할 수 있는 식이 있다.
예를 들어 `f`와 `g`에 대해 아무것도 몰라도 `y = f x → g y = g (f x)`가 성립한다.
-/

theorem eq_example1 (f : α → β) (g : β → γ) (x : α) (y : β) (h : y = f x) : g y = g (f x) := by
  rw [h]

/-!
등호의 핵심 성질은 다음과 같다.

  - 반사성
  - 대칭성
  - 추이성
  - _합동성_. 같은 값은 함수나 술어에
    대입해도 같다.

위 증명에서 `rw`가 이용한 것이 바로 합동성이다. `a = b`이면 `f a = f b`이다. `ProofObjects` 장에서는 이
생각을 ‘라이프니츠 등식’이라는 이름으로 더 자세히 다룬다.

`grind`는 같다고 알려진 것들을 모두 추적하면서 이 네 성질에 대해 닫히도록 확장한다. 이 알고리즘을 _합동
폐포_(congruence closure)라고 한다. 목표를 증명할 때는 목표의 부정을 가정하고 모순을 찾는다.
-/

theorem eq_example1' (f : α → β) (g : β → γ) (x : α) (y : β) : y = f x → g y = g (f x) := by
  grind

/-!
`grind`는 생성자도 처리할 수 있다. 각 생성자가 단사라는 점과 서로 다른 생성자가 구별된다는 점도 이용한다.
-/

theorem eq_example2 (n m o p : Nat) : n = m → o = p → (n,o) = (m,p) := by
  grind

theorem eq_example3 (h : α) (t : List α) : [] ≠ h :: t := by
  grind

/-!
### 명제

_항진식_은 항상 증명할 수 있는 논리식이다. 한정자가 없거나, 적어도 증명 과정에서 한정된 변수에 값을 대입할
필요가 없는 식을 여기서 _명제논리식_이라고 한다. `grind`는 명제논리 추론도 처리한다. `∧`, `∨`, `¬`, `→`, `↔`를
분해하고 필요하면 경우를 나눈다.
-/

theorem intuition_succeed1 {P : Prop} : P → P := by
  grind

theorem intuition_succeed2 {P Q : Prop} (h : ¬ (P ∨ Q)) : ¬P ∧ ¬Q := by
  grind

/-!
`grind`는 _고전_ 논리로 추론하므로 구성적으로는 증명할 수 없는 식도 증명한다.
-/

example {P : Prop} : ¬¬P → P := by
  grind

/-!
대신 `grind`가 찾은 증명은 공리가 필요 없는 정리에서도 Lean의 공리에 의존한다. 같은 명제를 직접 증명한 것과
비교해 보자.
-/

#print axioms intuition_succeed1
-- ==> 'LF.AltAuto.intuition_succeed1' depends on axioms: [propext, Classical.choice, Quot.sound]

#print axioms hyp_name
-- ==> 'LF.AltAuto.hyp_name' does not depend on any axioms

/-!
한 목표에 여러 종류의 추론이 섞이는 일도 많다. 다음 예에서 `omega`는 목표가 산술에 관한 것이 아니라서 해결하지
못하고, 다음 절에서 볼 탐색 전술 `solve_by_elim`은 가설을 분해하지 않으므로 해결하지 못한다. 직접 한다면 먼저
명제 부분을 분해하고, 치환한 뒤 탐색하면 된다.
-/

theorem intuition_simplify2 (x y : Nat) (P Q : Nat → Prop) : x = y ∧ (P x → Q x) ∧ P x → Q y := by
  fail_if_success omega
  intro h
  fail_if_success solve_by_elim
  obtain ⟨_, _, _⟩ := h
  subst_vars
  solve_by_elim

/-!
`grind`의 강점은 각 부분이 알아낸 사실을 공유한다는 것이다. 여기서는 명제논리 추론이 등식 `x = y`와 사실 `Q x`를
찾아내고, 합동 폐포가 `Q y`라는 결론을 얻는다.
-/

theorem intuition_simplify2' (x y : Nat) (P Q : Nat → Prop) : x = y ∧ (P x → Q x) ∧ P x → Q y := by
  grind

/-!
### 자동 해결기 연습문제

#### 연습문제: 별 2개, 표준 (automatic_solvers)

다음 문제들은 앞 장에서 비교적 긴 스크립트로 증명한 것들이다. 이제는 각 문제를 자동 해결기 한 번으로 증명할
수 있다.
-/

theorem plus_id_exercise_from_basics (n m o : Nat) : n = m → m = o → n+m = m+o := by sorry

theorem add_assoc_from_induction (n m p : Nat) : n+(m+p) = n+m+p := by sorry

theorem S_injective_from_tactics (n m : Nat) : Nat.succ n = Nat.succ m → n = m := by sorry

theorem or_distributes_over_and_from_logic {P Q R : Prop} : P ∨ (Q ∧ R) ↔ (P ∨ Q) ∧ (P ∨ R) := by sorry

/-!
## 탐색 전술

방금 살펴본 자동 해결기는 특정 분야에서 증명을 찾는다. 일부는 지역 가설을 참고하지만, 직접 증명한 보조정리는
대체로 알지 못한다.

Lean에는 바로 그런 사실을 이용하는 자동화도 있다. `solve_by_elim`과 그 친척들은 가설과 보조정리를 조합해
만들 수 있는 증명을 탐색한다.

### `solve_by_elim` 전술

이전 장까지는 대부분 필요한 가설이나 보조정리의 이름을 지정해 한 번에 하나씩 적용했다.
-/

theorem auto_example_1 {P Q R : Prop} (pq : P → Q) (qr : Q → R) (p : P) : R := by
  apply qr
  apply pq
  exact p

/-!
`solve_by_elim`은 어떤 순서로 적용하면 목표를 증명할 수 있을지 _탐색_해 이 수고를 덜어 준다.
-/

theorem auto_example_1' {P Q R : Prop} : (P → Q) → (Q → R) → P → R := by
  intros
  solve_by_elim

/-!
`solve_by_elim`은 `intro`와 `apply`를 조합해 해결할 수 있는 목표를 다룬다. 다만 잠시 뒤에 보듯이 탐색
길이에 제한이 있다. 탐색 도중에 생긴 하위 목표의 가설은 스스로 도입하지만 처음 목표의 가설은 도입하지
않는다. 위 증명이 `intros`로 시작하는 이유다.

`solve_by_elim`은 목표를 풀다 만 상태로 남기지 않는다. 현재 목표를 완전히 해결하거나 실패한다. `try
solve_by_elim`이라고 쓰면 실패하지도 않으므로 항상 ‘안전하다’. 목표를 해결하거나 원래대로 둔다.
-/

example {P Q : Prop} (h : P ∧ Q) : Q := by
  try solve_by_elim     -- 아무 일도 하지 않는다
  exact h.2

/-!
`solve_by_elim`이 어떤 일을 할 수 있는지 조금 더 흥미로운 예로 살펴보자.
-/

theorem auto_example_2 {P Q R S T U : Prop} :
    (P → Q) → (P → R) → (T → R) → (S → T → U) → ((P → Q) → P → S) → T → P → U := by
  intros
  solve_by_elim

/-!
원칙적으로 증명 탐색에는 얼마든지 오랜 시간이 걸릴 수 있으므로, `solve_by_elim`은 기본적으로 탐색 깊이에
한도를 둔다.
-/

theorem auto_example_3 {P Q R S T U : Prop} :
    (P → Q) → (Q → R) → (R → S) → (S → T) → (T → U) → P → U := by
  intros
  -- 기본 한도로는 한 단계가 모자란다.
  fail_if_success solve_by_elim
  -- 옵션 `maxDepth`로 탐색 깊이를 지정한다. 기본값은 6이다.
  solve_by_elim (maxDepth := 7)

/-!
`solve_by_elim`은 현재 문맥의 가설과 더불어 `rfl`, `trivial` 같은 몇 가지 사실만 살펴본다. 다른 명제의 생성자는
`∧`와 `∨`의 생성자라도 이 목록에 없다. 추가할 사실은 대괄호 안에 적는다.
-/

theorem auto_example_4 {P Q R : Prop} (q : Q) (qr : Q → R) : P ∨ (Q ∧ R) := by
  fail_if_success solve_by_elim
  solve_by_elim [Or.inl, Or.inr, And.intro]

/-!
성공한 탐색이 어떤 사실을 사용했는지 보고 싶으면 앞에 `show_term`을 붙이자.
-/

example : 2 = 2 := by
  -- `rfl`은 항상 시도하는 사실에 들어 있으므로 `solve_by_elim`은 `rfl`이 하는 일도 할 수 있다.
  show_term solve_by_elim
-- ==> Try this: exact rfl

/-!
대괄호 안에는 생성자뿐 아니라 보조정리도 쓸 수 있다. 이 사실들은 해당 호출에서만 쓰인다.
-/

theorem le_antisym (n m : Nat) (h : n ≤ m ∧ m ≤ n) : n = m := by
  omega

theorem auto_example_6 (n m p : Nat) (h : n ≤ p → n ≤ m ∧ m ≤ n) (k : n ≤ p) : n = m := by
  solve_by_elim [le_antisym]

/-!
한 주제를 형식화하다 보면 증명에서 자주 쓰는 생성자나 보조정리가 생긴다. 호출 전체에 이름을 붙이면 이를 매번
반복해 적지 않아도 된다.
-/

local macro "le_search" : tactic => `(tactic| solve_by_elim [le_antisym])

theorem auto_example_6' (n m p : Nat) (h : n ≤ p → n ≤ m ∧ m ≤ n) (k : n ≤ p) : n = m := by
  le_search

/-!
`macro`는 아래에서 더 자세히 다룬다.

더 강력한 자동화 전술인 `simp`와 `grind`는 다른 방식으로 힌트를 모은다. 보조정리와 정의에 `@[simp]`나
`@[grind]`라는 _속성_을 표시하면 그때부터 전술이 이를 알게 된다. 정의가 대표적인 예다. 식의 형태를 비교하며
탐색하는 전술은 따로 알려 주지 않으면 정의 안을 들여다보지 않는다.
-/

def is_fortytwo (x : Nat) := x = 42

example (x : Nat) (h : x ≤ 42 ∧ 42 ≤ x) : is_fortytwo x := by
  fail_if_success grind     -- `is_fortytwo`의 뜻을 모른다
  grind [is_fortytwo]       -- 이 호출에만 주는 힌트

section
attribute [local grind =] is_fortytwo

theorem auto_example_7' (x : Nat) (h : x ≤ 42 ∧ 42 ≤ x) : is_fortytwo x := by
  grind     -- `grind?`도 실행해 보라

end

/-!
기호 `=`는 힌트를 왼쪽에서 오른쪽으로 쓰는 등식으로 사용하라는 뜻이다. `grind?`는 실제로 필요했던 힌트를
출력한다.

`inductive`로 정의한 명제라면 `grind [Ev]`라고 써서 `Ev`의 모든 생성자를 `grind`가 쓰게 할 수 있다.
-/

example : Ev 4 := by
  fail_if_success grind
  grind [Ev]

/-!
`local`이 없으면 우리 파일을 가져오는 모든 파일에도 속성이 적용된다. Lean의 라이브러리에는 이런 전역 `@[simp]`와
`@[grind]` 표시가 가득하다. 두 전술이 처음부터 수와 리스트에 관해 많이 아는 이유다. 직접 작성하는 파일에서는
`local`을 쓰고 속성을 `section` 안에 두는 편이 좋다. 힌트가 갑자기 늘어난 자동화는 느려지거나 다르게 동작할 수
있다.

어떤 라이브러리 보조정리가 필요한지 모른다면 어떻게 할까? `exact?`는 라이브러리 전체에서 목표를 해결하는
보조정리를 찾아 결과를 출력한다.
-/

example (n m : Nat) : n+m = m+n := by
  fail_if_success solve_by_elim     -- 진전 없음
  solve_by_elim [Nat.add_comm]
-- 대신 `exact?`를 쓰면:
-- ==> Try this: exact Nat.add_comm n m

/-!
#### 연습문제: 별 3개, 표준 (re_opt_match_auto)

탐색을 이용해 `re_opt_match'`의 증명을 더 줄여 보라. `apply`와 `exact`를 모두 `constructor`, `assumption`,
`contradiction`, `solve_by_elim` 같은 전술로 바꾸면 정규식에 관한 특정 생성자와 보조정리의 이름을 직접 쓸 필요도
거의 없어진다. 이 전술들 스스로는 `induction`이나 `cases`를 적용할 곳을 찾지 못하므로 전체 줄 수가 크게 줄지는
않는다. (`grind [optApp, Matches]`로도 일부 경우를 해결할 수 있다.)

힌트: 이번에도 안쪽부터 바깥쪽으로 진행하고 매 단계에서 전체 증명이 컴파일되는 상태를 유지하라.
`re_opt_match'`에서 출발하는 대신 처음의 긴 증명으로 돌아가 줄이는 편이 쉬울 수도 있다. 어느 방법이든
가능하다.
-/

theorem re_opt_match'' {s : List α} {r : RegExp α} : Matches s r → Matches s (re_opt r) := by sorry

/-!
#### 연습문제: 별 3개, 심화, 선택 (pumping_redux)

`IndProp`의 약한 펌핑 보조정리 연습문제에서 직접 작성한 증명을 가져오라. `solve_by_elim`, `omega`와 이 장에서
배운 다른 전술을 활용해 증명을 줄여라.
-/

theorem weak_pumping {s : List α} {r : RegExp α} (h : Matches s r) (len : pumping_constant r ≤ s.length) :
    ∃ s₁ s₂ s₃, s = s₁ ++ s₂ ++ s₃ ∧ s₂ ≠ [] ∧ ∀ m, Matches (s₁ ++ napp m s₂ ++ s₃) r := by sorry

/-!
#### 연습문제: 별 3개, 심화, 선택 (pumping_redux_strong)

`IndProp`의 더 강한 펌핑 보조정리 연습문제에서 직접 작성한 증명을 가져오라. `solve_by_elim`, `omega`와 이 장에서
배운 다른 전술을 활용해 증명을 줄여라.
-/

theorem pumping {s : List α} {r : RegExp α} (h : Matches s r) (len : pumping_constant r ≤ s.length) :
    ∃ s₁ s₂ s₃, s = s₁ ++ s₂ ++ s₃ ∧ s₂ ≠ [] ∧ s₁.length + s₂.length ≤ pumping_constant r ∧
      ∀ m, Matches (s₁ ++ napp m s₂ ++ s₃) r := by sorry

/-!
### 메타변수

정리를 적용할 때는 그 변수에 들어갈 값을 정해야 하는 경우가 많다. Lean에서는 이 선택을 늦출 수 있다. 왜 이런
기능이 필요한지 간단한 예를 보자.
-/

theorem trans_example1 (a b c d : Nat) (h : a ≤ b+b*c) (k : (1+c)*b ≤ d) : a ≤ d := by
  apply Nat.le_trans (m := b + b*c)
    -- 중간값을 직접 지정한다
  · exact h
  · rw [Nat.add_mul, Nat.one_mul, Nat.mul_comm c b] at k
    exact k

/-!
증명의 첫 단계에서 정리 `Nat.le_trans`의 ‘숨은’ 인수로 제법 긴 식을 직접 넘겼다. 그 이유는 `Nat.le_trans`의
타입을 보면 알 수 있다.

```
      Nat.le_trans : ∀ {n m k : Nat}, n ≤ m → m ≤ k → n ≤ k
```

여기서 양화된 변수 `m`은 결론에 나타나지 않는다. 따라서 결론을 목표와 단일화해도 Lean은 `m`의 값을 알아낼 수
없다.

값을 직접 쓰지 않는 방법은 이미 하나 알고 있다. `apply Nat.le_trans h`처럼 `h`를 첫 번째 명시적 인수로 주면
된다. 이번에는 다른 방법을 보자. 그냥 생략하면 된다.
-/

theorem trans_example1' (a b c d : Nat) (h : a ≤ b+b*c) (k : (1+c)*b ≤ d) : a ≤ d := by
  apply Nat.le_trans      -- 1
  · exact h               -- 2
  · rw [Nat.add_mul, Nat.one_mul, Nat.mul_comm c b] at k    -- 3
    exact k

/-!
`apply`는 정리의 결론을 현재 목표와 단일화한 뒤, 그 과정에서 도입한 변수들이 모두 구체적인 값으로 정해졌는지
따지지 않는다. 값이 없는 변수는 `?m`처럼 쓰는 _메타변수_가 되고, 그 값은 나중에 정해진다.

위 증명을 한 단계씩 실행하면 위치 1에서 두 하위 목표 `a ≤ ?m`과 `?m ≤ d` 모두에 메타변수 `?m`이 나타난다. (그
수 자체를 요구하는 목표 `case m`도 있다.) 다음 단계를 실행해 위치 2를 지나면 `?m`에 구체적인 값이 들어가고 `case
m`은 사라진다. 두 번째 하위 목표를 다루기 시작하는 위치 3을 보면, 여기 있던 `?m`도 첫 번째 하위 목표에서 정한
값으로 바뀌어 있다.

`constructor`와 `solve_by_elim`도 같은 방식으로 메타변수를 도입한다. 다음은 중간값을 탐색으로 찾는 증명이다.
-/

example (a b c d : Nat) : a ≤ b+b*c → b+b*c ≤ d → a ≤ d := by
  intros
  solve_by_elim [Nat.le_trans]

/-!
한 가지 요령이 있다. 힌트를 많이 준 탐색이 `apply` 몇 번보다 강력하니 가진 보조정리를 모두 주고 항상 탐색하고
싶을 수 있다. 하지만 탐색은 더 느리다. 특히 새 메타변수를 도입하고 자신이 만든 하위 목표에 다시 적용되는
`Nat.le_trans` 같은 보조정리는 시도할 조합의 수를 빠르게 늘린다. 익숙한 사람들은 힌트 목록을 짧게 유지하고, 느린
탐색은 `show_term`이 출력한 증명으로 바꾸는 경우가 많다.

## 전술 직접 작성하기

지금까지 사용한 전술은 대부분 Lean 자체로 작성한 프로그램이며 Lean의 내부 구조에 저수준으로 접근한다. 우리도
그렇게 할 수 있지만, 일반적인 용도에서 이만큼의 수고를 들일 일은 드물다.

새 전술을 만드는 훨씬 간단한 방법이 있다. _매크로_는 기존 전술의 조합을 줄여 쓴 것이다. 증명에서 매크로를 만나면
Lean은 그것을 원래의 전술들로 바꾼다. 이 장 처음에 배운 조합자가 있어서 이런 줄임말이 강력해진다.

이제 매크로를 사용해 직접 작성해야 하는 증명 스크립트를 줄이는 방법을 살펴보자.

### 전술 매크로

간단한 `macro` 예를 보자.
-/

local macro "simplAndTry " t:tacticSeq : tactic => `(tactic| (try simp) <;> (try $t))

/-!
새 전술 `simplAndTry`를 정의했다. 왼쪽부터 읽으면, 이 전술은 단어 `simplAndTry` 뒤에 전술(또는 전술의 열) `t`를
적는 형태이고, 결과는 `tactic`이며, `` `(tactic| ``와 닫는 괄호 사이에 적은 전술을 대신한다. `$t`는 인수가 들어갈
자리다. 이제 증명에서 `simplAndTry rfl`이라고 쓰면 `(try simp) <;> (try rfl)`을 쓴 것과 같다. `local`은 이 전술이
이 이름 공간의 나머지 부분에만 있다는 뜻이다.
-/

example : 1+1 = 2 := by simplAndTry rfl

example (n : Nat) : 1-1+n+1 = 1+n := by
  simplAndTry rfl
  omega

/-!
이 짧은 전술 자체가 대단히 유용한 것은 아니다. 하지만 매크로가 매개변수를 받을 수 있고, 그 매개변수가 증명
문맥에서 실행되는 전술일 수도 있음을 보여 준다. 즉, 매크로로 전술을 인수로 받는 함수를 만들 수 있다.

좀 더 유용한 전술을 만들어 보자. `Basics`에 나오는 다음 세 증명의 구조가 얼마나 비슷한지 살펴보라.
-/

theorem plus_1_neq_0 (n : Nat) : ((n+1) == 0) = false := by
  cases n with
  | zero => rfl
  | succ n' => rfl

theorem negb_involutive (b : Bool) : (!(!b)) = b := by
  cases b with
  | false => rfl
  | true => rfl

theorem andb_commutative (b c : Bool) : (b && c) = (c && b) := by
  cases b with
  | false =>
    cases c with
    | false => rfl
    | true => rfl
  | true =>
    cases c with
    | false => rfl
    | true => rfl

/-!
공통된 구조를 뽑아내면 다음과 같다.

  - `cases`로 경우를 나눈다.
  - 각 분기에서 가능하면 `rfl`로 끝낸다.
-/

local macro "destructpf " x:ident : tactic => `(tactic| cases $x:ident <;> try rfl)

/-!
여기서 매개변수 `x:ident`는 _식별자_, 곧 경우를 나눌 변수의 이름이다.
-/

theorem plus_1_neq_0' (n : Nat) : ((n+1) == 0) = false := by
  destructpf n

theorem negb_involutive' (b : Bool) : (!(!b)) = b := by
  destructpf b

theorem andb_commutative' (b c : Bool) : (b && c) = (c && b) := by
  destructpf b <;> destructpf c

/-!
#### 연습문제: 별 1개, 표준 (andb3_exchange)

`destructpf`와 `<;>`만 사용해서 `Basics`의 다음 정리를 다시 증명하라. 한 번에 끝나는 증명으로 작성하라.
-/

theorem andb3_exchange (b c d : Bool) : ((b && c) && d) = ((b && d) && c) := by sorry

/-!
#### 연습문제: 별 2개, 표준 (andb_true_elim2)

`Basics`의 다음 정리는 `destructpf`만으로 증명할 수 없다.
-/

theorem andb_true_elim2 (b c : Bool) : (b && c) = true → c = true := by
  intro h
  cases b with
  | false => contradiction
  | true =>
    cases c with
    | false => contradiction
    | true => rfl

/-!
아래 `destructpf'` 정의의 주석을 해제하고 `destructpf`를 개선한 전술을 직접 작성하라. 이를 사용해 다음 정리를
증명하라.
-/

-- local macro "destructpf' " x:ident : tactic => `(tactic| ...)

/-!
한 번에 끝나는 이 증명에는 `intros`, `<;>`, `destructpf'`만 있으면 된다.
-/

example (b c : Bool) : (b && c) = true → c = true := by sorry

/-!
새 `destructpf'`만으로 앞에서 본 다음 정리도 여전히 증명할 수 있는지 확인하라. 개선한 전술이 이 정리까지 한 번에
증명할 만큼 일반적이어야 한다.
-/

theorem andb3_exchange' (b c d : Bool) : ((b && c) && d) = ((b && d) && c) := by sorry

/-!
### 증명 상태에 따라 다르게 하기

다음은 간단한 귀납 증명에서 여러 번 보았던 또 하나의 공통 패턴이다.
-/

theorem app_nil_r (l : List α) : l ++ [] = l := by
  induction l with
  | nil => rfl
  | cons h t ih => rw [List.cons_append, ih]

/-!
`ih : t ++ [] = t`로 다시 쓰는 지점에서 매크로는 `ih`라는 이름을 알지 못한다. `induction $x <;> ...`를 실행한 뒤
귀납 가설에는 직접 쓸 수 없는 이름만 붙기 때문이다. (등호 양쪽에 `t`가 등장하므로 `subst`도 도움이 되지 않는다.)
어느 가설로 다시 쓸지 어떻게 정할까?

이런 문제를 해결하려면 _증명 상태_의 부분을 _형태_에 따라 검사하고 고르는 전술이 필요하다. 먼저 목표를 보자.
`show p`는 목표가 `p`와 일치할 때만 성공한다. `_`에는 무엇이든 올 수 있다.
-/

theorem match_ex1 : True := by
  show True
  exact True.intro

/-!
이것을 `first`와 함께 쓰면 목표에 따라 다른 일을 할 수 있다. 대안은 순서대로 시도한다.
-/

theorem match_ex2 : True ∧ True := by
  first
    | (show True; exact True.intro)
    | (show _ ∧ _; constructor <;> exact True.intro)

/-!
어떤 대안을 시도하는지 보려면 중간에 `trace`를 넣어 보자. `trace`는 메시지를 출력할 뿐 다른 일은 하지 않는다.
-/

theorem match_ex2' : True ∧ True := by
  first
    | (show True; trace "branch 1"; exact True.intro)
    | (show _ ∧ _; trace "branch 2"; constructor <;> exact True.intro)
-- ==> branch 2

/-!
두 번째 대안만 메시지까지 도달했다. 첫 번째 대안은 목표와 일치하지 않았다.

이는 Lean의 항 언어에 있는 `match`와 비슷해 보이지만 동작에는 중요한 차이가 있다. `match`에서는 처음 일치하는
패턴을 선택하고 이후 분기는 살펴보지 않는다. 뒤의 분기가 불필요하다는 것을 알아낼 수 있으면 오히려 오류가 난다.

```
      def redundant_match (n : Nat) : Nat :=
        match n with
        | x => x
        | 0 => 1
      -- ==> error: Redundant alternative: Any expression matching
      --       0
      --     will match one of the preceding alternatives
```

두 번째 분기를 빼면 정의가 받아들여지고, 패턴 `x`는 모든 수와 일치한다.
-/

def firstMatchingBranch (n : Nat) : Nat := match n with | x => x

example : firstMatchingBranch 0 = 0 := rfl

/-!
반면 `first`에서는 어떤 대안이 목표와 일치했더라도 그 _뒤의_ 전술이 실패하면 효과를 되돌리고 다음 대안으로
넘어간다. 어느 한 대안이 성공하거나 모든 대안이 실패할 때까지 계속한다.
-/

theorem match_ex2'' : True ∧ True := by
  first
    | (show _; trace "branch 1"; exact True.intro)
    | (show _ ∧ _; trace "branch 2"; constructor <;> exact True.intro)
-- ==> branch 1
-- ==> branch 2

/-!
첫 번째 대안은 시도했지만 실패했고, 그다음 두 번째 대안에서 성공했다. 모든 대안이 실패하면 `first` 전체도
실패한다.
-/

theorem match_ex2''' : True ∧ True := by
  fail_if_success
    first
      | (trace "branch 1"; exact True.intro)
      | (trace "branch 2"; exact True.intro)
  constructor <;> exact True.intro

/-!
이번에는 가설을 찾아보자. `rename p => h`는 타입이 패턴 `p`와 일치하는 가장 최근 가설을 찾아 `h`라는 이름을
붙인다.
-/

theorem match_ex3 {P : Prop} : P → P := by
  intros
  rename _ => h
  exact h

/-!
`rename`을 실행하기 전에 이 가설에는 직접 쓸 수 없는 이름이 붙어 있었다. `trace_state`로 증명 상태를 출력하면
무엇이 선택되었는지 볼 수 있다.
-/

theorem match_ex3' {P : Prop} : P → P := by
  intros
  rename _ => h
  trace_state
  exact h
-- ==> P : Prop
--     h : P
--     ⊢ P

/-!
여러 가설이 일치하면 `rename`은 가장 최근 것을 고르고 바꾸지 않는다. 다음 예에서는 `Q`의 증명이 선택되는데, 이
가설로는 목표를 해결할 수 없다.
-/

theorem match_ex4 {P Q : Prop} : P → Q → P := by
  intros
  fail_if_success
    rename _ => h
    exact h
  assumption

/-!
반면 `assumption`은 _백트래킹_한다. 가장 최근 가설을 먼저 시도하고, 그것이 아니면 그다음으로 최근에 도입된 가설을
시도하며, 성공할 때까지 계속한다. 하지만 알맞은 가설이 하나도 없으면 `assumption`도 실패한다.
-/

example {P Q R : Prop} (r : P → Q → R) : P → Q → R := by
  intros
  fail_if_success assumption
  apply r <;> assumption

/-!
가설 `r`이 없었다면 어떤 전술로도 증명할 수 없다. 모든 `P`, `Q`, `R`에 대해 참인 명제가 아니기 때문이다.
-/

example : ¬ (∀ P Q R : Prop, P → Q → R) :=
  fun h => h True True False True.intro True.intro

/-!
지금까지는 가설에 맞출 패턴을 까다롭게 고르지 않았다. _와일드카드_ 패턴 `_`는 무엇이든 일치한다. 찾는 것을 적으면
더 구체적으로 지정할 수 있다.
-/

example {P Q : Prop} : P → Q → P := by
  intros
  rename P => h
  exact h

/-!
이름을 전혀 붙이지 않고 가설을 쓰는 표기도 있다. `\f<`와 `\f>`로 입력하는 `‹p›`는 `assumption`으로 찾은 타입 `p`의
가설을 뜻한다. `Q`의 증명은 타입이 `P`가 아니므로 제외된다.
-/

example {P Q : Prop} : P → Q → P := by
  intros
  exact ‹P›

/-!
두 가설이 _서로_ 맞아야 한다는 것, 예를 들어 하나는 `P → Q`이고 다른 하나는 바로 그 `P`여야 한다는 것은 어떻게
표현할까? 보조정리를 쓰면 된다! 정리의 명제에서는 변수를 여러 번 쓸 수 있고 그때마다 같은 항을 가리킨다. 정리를
`apply`하면 단일화가 모든 자리의 항이 일치하는지 확인한다.
-/

example {a b c d : Nat} (_ : a < c) (_ : b < a) (_ : c < d) : b < c := by
  apply Nat.lt_trans <;> assumption

/-!
`Nat.lt_trans`는 `n < m → m < k → n < k`라는 정리다. 첫 번째 `assumption`은 `b < ?m` 형태의 가설을 찾아 `b < a`를
얻는다. 그때부터 `?m`은 `a`이므로 두 번째 `assumption`은 `a < c`를 찾아야 한다.

반면 항 언어의 `match` 패턴에서는 변수를 두 번 쓸 수 없다.

```
      def dup_first_two_elts (l : List Nat) : Bool :=
        match l with
        | x :: x :: _ => true
        | _ => false
      -- ==> error: Invalid pattern variable: Variable name `x` was already used
```

대신 두 원소에 서로 다른 이름을 붙이고 같은지 직접 비교한다.
-/

def dup_first_two_elts : List Nat → Bool
  | x :: y :: _ => x == y
  | _ => false

/-!
이 성질을 _선형성_이라고 한다. `match`의 패턴 변수는 _선형_이어야 하므로 한 번만 쓴다. 반면 정리의 명제는
_비선형_이어도 된다.

가설을 고르는 방법을 배웠으니 간단한 귀납 증명에서 보았던 패턴으로 돌아가 보자.
-/

theorem app_nil_r' (l : List α) : l ++ [] = l := by
  induction l with
  | nil => rfl
  | cons h t ih => rw [List.cons_append, ih]

/-!
`rename`을 사용하면 이 증명 패턴을 자동화할 수 있다. 귀납 경우에 매크로는 등식인 가설을 찾고, `::`나 다음 수를
바깥으로 옮긴 뒤 그 등식으로 다시 쓴다.
-/

local macro "simpleInduction " x:ident : tactic =>
  `(tactic| induction $x:ident <;> first
      | rfl
      | (rename _ = _ => ih; simp only [List.cons_append, Nat.add_succ, ih]))

theorem app_nil_r'' (l : List α) : l ++ [] = l := by
  simpleInduction l

/-!
이 방법은 잘 작동한다. 다음 증명들도 같은 패턴을 따른다. 덧셈은 두 번째 인수로 재귀하므로 그쪽에 귀납법을 써야
진전이 있다는 점을 떠올리자.
-/

theorem add_assoc'' (n m p : Nat) : n+(m+p) = n+m+p := by
  induction p with
  | zero => rfl
  | succ p ih => rw [Nat.add_succ, Nat.add_succ, Nat.add_succ, ih]

theorem add_assoc''' (n m p : Nat) : n+(m+p) = n+m+p := by
  simpleInduction p

example (n : Nat) : 0 + n = n := by
  simpleInduction n

/-!
다음은 양변이 계산하면 같은 수의 다음 수가 되므로 더 간단한 예다. 매크로도 여전히 동작하며, 모든 목표를 그 안의
`rfl`이 해결한다.
-/

theorem plus_n_Sm (n m : Nat) : Nat.succ (n+m) = n+Nat.succ m := by
  rfl

theorem plus_n_Sm' (n m : Nat) : Nat.succ (n+m) = n+Nat.succ m := by
  simpleInduction n

/-!
### 항진식을 증명하는 전술

명제논리 항진식을 증명하는 간단한 전술을 직접 만들어 보자. 핵심은 목표와 가설의 형태를 보고 다음에 할 일을
정하는 과정을 반복하는 것이다. 먼저 함의를 처리하는 것부터 시작한다.
-/

local macro "impIntuition" : tactic =>
  `(tactic| repeat first
      | assumption
      | intro _
      | apply_assumption)

/-!
이 전술은 어떤 대안도 적용할 수 없을 때까지 첫 번째 목표를 반복해서 처리한다. 각 단계에서 하는 일은 세 가지 중
하나다.

  - 결론이 이미 가설에 있으면 목표를 해결한다.
  - 결론이 함의이거나 양화된 명제이면 가정이나 변수를 도입한다. (함의 `P → Q`도 사실 `∀ (_ : P), Q` 형태의
    양화이므로 `intro`가 둘 다 처리한다.)
  - 그 외에는 `apply_assumption`이 `P → Q`처럼 결론이 목표 `Q`와 같은 가설을 찾아 적용하고, 새 목표는 `P`가 된다.
    `solve_by_elim`이 하는 일의 한 단계다.

이 전술만으로도 이미 여러 정리를 증명할 수 있다.
-/

example {P : Prop} : P → P := by impIntuition

example {P Q : Prop} : P → (P → Q) → Q := by impIntuition

example {P Q R : Prop} : (P → Q → R) → (Q → P → R) := by impIntuition

/-!
하지만 약점이 있다. `apply_assumption`이 한번 선택하면 `repeat`는 이를 되돌리지 않는다. 다음 예에서는 `P → R`을
적용했다면 성공했을 텐데 `Q → R`을 적용해 `Q`에서 막힌다. `solve_by_elim`은 백트래킹한다.
-/

example {P Q R S : Prop} : (Q → R) → (P → R) → (S → P) → S → R := by
  fail_if_success (impIntuition; done)
  intros
  solve_by_elim

/-!
(`done`은 목표가 남아 있으면 실패한다. `repeat`는 실패하지 않으므로 `impIntuition`도 실패하지 않는다. 그래서
여기에 `done`이 필요하다.)

‘논리합의 부정’을 뜻하는 새 논리 연결자 `Nor`를 추가한다고 하자.
-/

inductive Nor (P Q : Prop) : Prop where
  | stroke : (¬P) → (¬Q) → Nor P Q

theorem nor_not_or {P Q : Prop} (h : Nor P Q) : ¬ (P ∨ Q) := by
  cases h with
  | stroke hp hq =>
    intro h
    cases h with
    | inl p => exact hp p
    | inr q => exact hq q

theorem nor_comm {P Q : Prop} : Nor P Q ↔ Nor Q P := by
  constructor
  · intro h
    cases h
    constructor <;> assumption
  · intro h
    cases h
    constructor <;> assumption

theorem nor_not {P : Prop} : Nor P P ↔ ¬P := by
  constructor
  · intro h
    cases h
    assumption
  · intro h
    constructor <;> assumption

/-!
#### 연습문제: 별 4개, 심화 (nor_intuition)

전술 `norIntuition`을 직접 작성하라. 위의 세 정리 `nor_not_or`, `nor_comm`, `nor_not`과 아래의 정리들을 완전히
자동으로 증명할 수 있어야 한다. 풀이에 `grind`, `simp`나 다른 자동 해결기를 사용하면 안 된다.

먼저 `impIntuition`의 코드를 복사하라. 그런 다음 논리곱, 논리합, 부정, 쌍방 함의, `Nor`를 목표에 있을 때와 가설에
있을 때 모두 처리하도록 확장하라.
-/

-- local macro "norIntuition" : tactic => `(tactic| ...)

/-!
아래 세 정리뿐 아니라 이 논리 연결자를 사용하는 다른 여러 정리도 `by norIntuition`만으로 증명할 수 있어야 한다.
-/

theorem nor_comm' {P Q : Prop} : Nor P Q ↔ Nor Q P := by sorry

theorem nor_not' {P : Prop} : Nor P P ↔ ¬P := by sorry

theorem nor_not_and' {P Q : Prop} : Nor P Q → ¬(P ∧ Q) := by sorry

/-!
## 복습

이 장에서는 다음과 같은 새로운 기능과 전술을 배웠다.

  - `try`, `<;>`, `first`, `skip`, `repeat`
  - `assumption`, `contradiction`, `subst`, `constructor`
  - `omega`, `grind`
  - `solve_by_elim`, `show_term`, `exact?`, 메타변수
  - 전술 매크로와 `show`, `rename`, `‹p›`
-/

end LF.AltAuto
