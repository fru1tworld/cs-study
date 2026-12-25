import SoftwareFoundation.«07_SECF».ch01_Noninterference

/-!
# 정보 흐름 제어 타입 시스템
-/

namespace SoftwareFoundation.SECF

/-!
## 비간섭성을 다시 살펴보기

`Noninterference` 장에서 설명했듯 데이터 기밀성을 형식적으로 나타낼 때 가장 흔히 쓰는 성질이 _비간섭성_이다.

Imp 프로그램의 비간섭성을 형식화할 때는 모든 변수에 라벨을 부여하는 맵 `L : LabelMap`을 사용해 변수를 공개와
비밀로 분류했다. `LabelMap`은 함수 타입 `String → Label`이고, `Label`의 생성자는 둘이다. `.low`는 공개 데이터의
라벨, `.high`는 비밀 데이터의 라벨이다. 본문에서는 계속 ‘공개’와 ‘비밀’이라고 부른다.
-/

#print Label
#print LabelMap

/-!
간단히 하기 위해 각 변수의 라벨은 한 번 정하면 실행 중에는 바뀌지 않는다고 가정한다.

비간섭성에서 가정하는 공격자는 공개 변수의 최종값만 볼 수 있고 비밀 변수의 값은 볼 수 없다. 그다지 현실적으로
들리지 않을 수도 있지만 이 모델을 쓰는 이유가 있다.

  - 현재 Imp에는 다른 형태의 출력이 없다. 출력 명령이나 부채널처럼 더 현실적인 출력을 추가하기 전에 이 모델로
    간단히 시작한다.
  - Imp 같은 명령형 언어에서는 더 현실적인 출력을 추가한 뒤에도 비밀값이 상태에 어떤 영향을 미치는지 추론할 수
    있어야 한다.

이 관찰 모델을 형식화하기 위해 모든 공개 변수의 값이 일치하는 두 상태를 _공개 관점에서 동치인 상태_로 정의했다.
`pub_equiv L s t`는 `∀ x, L x = .low → s x = t x`라는 뜻이다. 어떤 라벨 맵 `L`을 쓰더라도 `pub_equiv L`은 상태
사이의 동치 관계이므로 반사성, 대칭성, 추이성을 만족한다. 이 세 사실 `pub_equiv_refl`, `pub_equiv_sym`,
`pub_equiv_trans`는 `Noninterference` 장에서 증명했다.

프로그램 `c`가 (종료 비민감) _비간섭성_을 만족한다는 것은 공개 관점에서 동치인 두 초기 상태 `s`와 `t`에서 시작한
두 실행이 모두 종료하면 최종 상태 `s'`과 `t'`도 공개 관점에서 동치라는 뜻이다.
-/

example (L : LabelMap) (c : Command) :
    noninterferent_com L c ↔
      ∀ s t s' t', pub_equiv L s t → CEval c s s' → CEval c t t' → pub_equiv L s' t' :=
  Iff.rfl

/-!
`pub_equiv L s t`는 비밀 변수의 초기값이 달라도 된다고 허용한다. 그래도 `pub_equiv L s' t'`가 요구하듯 공개 변수의
최종값은 달라지지 않아야 한다.

예를 들어 `Noninterference`에서 가져온 명령 `secure_com`을 보자. 이 프로그램은
`X := X + 1; Y := (X - 1) + Y * 2`다. 라벨 맵으로는 `LXP`를 쓴다. `LXP`에서는 변수 `"X"`만 공개이고 `"Y"`를 포함한
나머지 변수는 모두 비밀이다.

`Noninterference`에서는 의미론을 직접 사용해 이 프로그램이 안전하다는 것을 손으로 증명했다
(`noninterferent_secure_com`). 이 장에서는 타입 규칙을 만족하는 모든 프로그램에 비간섭성을 보장하는 여러 _정보 흐름
제어_(IFC) 타입 시스템을 사용한다. 이를 이용하면 프로그램의 구문을 검사하는 것만으로 같은 증명을 자동화할 수
있다([Sabelfeld and Myers 2003], `Bib` 참고).

### 명시적 흐름

IFC 타입 시스템이 어떤 정보 유출을 막아야 하는지 알아보기 위해 비간섭성을 _만족하지 않는_ 프로그램을 살펴보자.
비밀 변수를 읽어 그 값으로 공개 변수를 바꾸는 프로그램은 비간섭성을 깨뜨리기 쉽다. 이런 흐름을 _명시적 흐름_이라고
한다. 이 장의 타입 시스템들은 이런 명시적 흐름을 _모두_ 막는다.

`Noninterference`의 `insecure_com1`에는 명시적 흐름이 있고, 이 경우에는 실제로 비간섭성이 깨진다.

```
X := Y + 1;             -- bad explicit flow! / 허용되지 않은 명시적 흐름
Y := (X - 1) + Y * 2
```

그 장에서는 반복문 없는 프로그램의 인터프리터 `cinterp`에 대해 이를 증명했다. 다음은 평가 관계 `CEval`에 대한 같은
사실이다. 비밀 변수 `"Y"`의 값만 다른 두 상태에서 프로그램을 실행하고 `"X"`의 최종값을 비교한다.
-/

theorem interferent_com_insecure_com1 : ¬ noninterferent_com LXP insecure_com1 := by
  intro hni
  let s : State := fun _ => 0
  let t : State := update_state s "Y" 1
  have heq : pub_equiv LXP s t := by
    intro x hx
    rw [LXP_public x hx]
    rfl
  -- `"X"`의 최종값을 계산하면 결론은 `1 = 2`가 된다.
  have h : 1 = 2 := hni s t _ _ heq (.seq .assign .assign) (.seq .assign .assign) "X" LXPX
  contradiction

/-!
두 최종 상태를 직접 적을 필요는 없었다. `hni s t _ _ heq run₁ run₂`에서 밑줄 자리는 평가 유도와의 단일화로 정해지고,
양변을 계산하면 `1`과 `2`가 되므로 `h`의 타입을 `1 = 2`라고 적어도 받아들여진다.

### 암시적 흐름

비밀은 명시적 흐름 이외의 경로로도 유출될 수 있다. 비밀값을 기준으로 분기한 뒤 공개 변수에 값을 대입하면 프로그램의
제어 흐름을 통해 비밀이 드러나기도 한다. 이런 흐름을 _암시적 흐름_이라고 한다. `Noninterference`의 `insecure_com2`가
그 예다.

```
if Y = 0
then Y := 42
else X := X + 1         -- bad implicit flow! / 허용되지 않은 암시적 흐름
end
```

`X`에 대입하는 식 `X + 1` 자체는 공개 정보다. 하지만 이 대입을 실행할지가 비밀 조건 `Y = 0`에 따라 결정되므로 `Y`의
값에 관한 정보가 간접적으로 드러난다. 이 예에서는 `X`가 증가했다면 `Y`의 값이 `0`이 아니었다고 추론할 수 있다. 이
프로그램은 안전하지 않다. 이 장의 타입 시스템은 암시적 흐름도 _모두_ 막아 비간섭성을 강제하므로 이 프로그램을
거부한다.
-/

theorem interferent_insecure_com2_a_bit_harder : ¬ noninterferent_com LXP insecure_com2 := by
  intro hni
  let s : State := fun _ => 0
  let t : State := update_state s "Y" 1
  have heq : pub_equiv LXP s t := by
    intro x hx
    rw [LXP_public x hx]
    rfl
  -- `"X"`의 최종값은 첫 실행에서 `0`, 두 번째 실행에서 `1`이다.
  have h : 0 = 1 := hni s t _ _ heq (.ifTrue rfl .assign) (.ifFalse rfl .assign) "X" LXPX
  contradiction

/-!
### 해롭지 않은 흐름

이어지는 비간섭성 정리들은 명시적 흐름과 암시적 흐름을 모두 막는 것이 비간섭성을 보장하는 _충분조건_임을 보여 준다.

하지만 명시적 흐름이나 암시적 흐름이 있다고 해서 언제나 비간섭성이 깨지지는 않는다. 다음 프로그램은 두 흐름을 모두
포함하면서도 비간섭성을 만족한다. 이름공간 `StaticIFC`에 넣었으므로 전체 이름은 `StaticIFC.secure_com2`다.
-/

namespace StaticIFC

def secure_com2 : Command :=
  .branch (.eq (.var "Y") (.num 0))
    (.assign "X" (.var "Y")) -- 해롭지 않은 명시적 흐름
    (.assign "X" (.num 0))   -- 해롭지 않은 암시적 흐름

/-!
이 프로그램은 명시적 흐름과 암시적 흐름이 있지만 언제나 `X`에 `0`을 대입하므로 비밀이 새어 나가지 않는다. 우선
실행이 끝나면 `X`의 값이 항상 `0`이라는 사실을 의미론으로 증명한다.
-/

theorem secure_com2_leaves_X_eq_0 {s s' : State} (h : CEval secure_com2 s s') : s' "X" = 0 := by
  cases h with
  | ifTrue guard h =>
      -- then 분기에서는 `X := Y`를 실행하지만 분기 조건에 의해 `Y = 0`이다.
      cases h
      simpa [beval, aeval, update_state] using guard
  | ifFalse _ h =>
      -- else 분기에서는 `X := 0`을 실행한다.
      cases h
      rfl

/-!
여기서 `secure_com2`의 비간섭성이 따라온다. `Noninterference` 장에서 증명한 `LXP_public`은 공개 변수가 `"X"`뿐이라는
사실이다.
-/

theorem noninterference_secure_com2 : noninterferent_com LXP secure_com2 := by
  intro s t s' t' _ hs ht x hx
  rw [LXP_public x hx, secure_com2_leaves_X_eq_0 hs, secure_com2_leaves_X_eq_0 ht]

end StaticIFC

/-!
그래도 이 장의 타입 시스템은 명시적 흐름이나 암시적 흐름이 하나라도 있는 프로그램을 거부한다. 이 예도 마찬가지다.
라이스 정리에 따르면 프로그램의 자명하지 않은 의미론적 성질을 정적으로 판정하는 문제는 결정 불가능하다. 비간섭성도
자명한 성질이 아니므로 정적 분석에서는 유출 가능성을 보수적으로 잡아야 한다.

#### 연습문제: 별 2개, 표준 (noninterferent_secure_com1')

앞에서 보았듯 모든 명시적 흐름이 비간섭성을 깨뜨리지는 않는다. 다음은 `insecure_com1`을 변형한 또 다른 예로, 명시적
흐름이 있어도 비간섭성을 만족한다. 뒤이은 대입이 `X`를 공개 정보로 덮어쓰며, 여기서 가정하는 공격자는 공개 변수의
_최종값_만 관찰하기 때문이다.

```
X := Y + 1;             -- harmless explicit flow / 해롭지 않은 명시적 흐름
Y := X + Y * 2;
X := 42                 -- X is overwritten afterwards / 뒤에서 X를 덮어쓴다
```
-/

def secure_com1' : Command :=
  .seq (.assign "X" (.plus (.var "Y") (.num 1)))
    (.seq (.assign "Y" (.plus (.var "X") (.mult (.var "Y") (.num 2)))) (.assign "X" (.num 42)))

/-!
어떤 실행에서든 `X`의 최종값이 상수 `42`임을 증명하라.
-/

theorem secure_com1'_leaves_X_eq_42 {s t : State} (h : CEval secure_com1' s t) : t "X" = 42 := by
  sorry

/-!
이 사실을 사용해 `secure_com1'`가 비간섭성을 만족함을 증명하라.
-/

theorem noninterferent_secure_com1' : noninterferent_com LXP secure_com1' := by
  sorry

/-!
## 식에 라벨을 붙이는 타입 시스템

명시적 흐름과 암시적 흐름을 모두 막음으로써 비간섭성을 정적으로 강제하는 IFC 타입 시스템들을 만들어 보자.

먼저 간단한 구성 요소인 산술식용 IFC 타입 시스템부터 시작한다. 타이핑 판단 `AExpHasLabel L a l`은 산술식 `a`가 읽는
변수들의 라벨을 바탕으로 그 식의 라벨 `l`을 지정한다. 종이에 쓸 때는 `L ⊢ₐ a ∈ l`로 적는다.

구체적으로 `L ⊢ₐ a ∈ low`는 식 `a`가 공개 변수만 읽으므로 공개 값을 계산한다는 뜻이다. `L ⊢ₐ a ∈ high`는 식 `a`가 비밀
변수를 하나 이상 읽으므로 결과가 비밀값에 의존할 수 있다는 뜻이다.

몇 가지 예를 보자.

  - 상수 `n`의 라벨은 공개이므로 `L ⊢ₐ n ∈ low`다.
  - 변수 `X`의 라벨은 `L`에서 조회하면 되므로 `L ⊢ₐ X ∈ L X`다.
  - 변수 `X1`의 라벨이 `l1`이고 변수 `X2`의 라벨이 `l2`라면 `X1 + X2`의 라벨은 무엇이어야 할까?

### 라벨 합치기

두 부분식의 라벨을 합치는 방법이 필요하다. 이렇게 얻는 라벨을 두 라벨의 _조인_(최소 상계)이라고 한다.
-/

def join : Label → Label → Label
  | .low, .low => .low
  | _, _ => .high

/-!
라벨이 `l1`인 식 `a`와 라벨이 `l2`인 식 `b`를 더하면 그 합의 라벨은 `join l1 l2`다. 이 라벨이 공개일 필요충분조건은
`l1`과 `l2`가 _모두_ 공개라는 것이다.
-/

theorem join_public_iff (a b : Label) : join a b = .low ↔ a = .low ∧ b = .low := by
  cases a <;> cases b <;> decide

theorem join_public {a b : Label} (h : join a b = .low) : a = .low ∧ b = .low :=
  (join_public_iff a b).mp h

/-!
`join`은 교환법칙, 결합법칙, 멱등법칙을 만족한다. 따라서 라벨들의 집합과 `join` 연산은 _조인 반격자_를 이룬다.
-/

theorem join_commutative (a b : Label) : join a b = join b a := by
  cases a <;> cases b <;> rfl

theorem join_assoc (a b c : Label) : join (join a b) c = join a (join b c) := by
  cases a <;> cases b <;> cases c <;> rfl

theorem join_idem (a : Label) : join a a = a := by cases a <;> rfl

/-!
공개 라벨은 `join`의 항등원이고, 비밀 라벨은 무엇과 합쳐도 비밀이다.
-/

theorem join_public_l (a : Label) : join .low a = a := by cases a <;> rfl
theorem join_public_r (a : Label) : join a .low = a := by cases a <;> rfl
theorem join_secret_l (a : Label) : join .high a = .high := by cases a <;> rfl
theorem join_secret_r (a : Label) : join a .high = .high := by cases a <;> rfl

/-!
### 산술식의 타이핑

이제 산술식의 IFC 타이핑 관계 `L ⊢ₐ a ∈ l`을 정의하는 규칙을 정한다. 이 판단은 ‘라벨 맵 `L`이 주어졌을 때 식 `a`의
라벨은 `l`이다’라고 읽는다.

```
               --------------                      (num)
               L ⊢ₐ n ∈ low

               --------------                      (var)
               L ⊢ₐ X ∈ L X

       L ⊢ₐ a ∈ l1    L ⊢ₐ b ∈ l2
       ---------------------------                (plus)
         L ⊢ₐ a + b ∈ join l1 l2

       L ⊢ₐ a ∈ l1    L ⊢ₐ b ∈ l2
       ---------------------------               (minus)
         L ⊢ₐ a - b ∈ join l1 l2

       L ⊢ₐ a ∈ l1    L ⊢ₐ b ∈ l2
       ---------------------------                (mult)
         L ⊢ₐ a * b ∈ join l1 l2
```
-/

/-- 두 피연산자의 라벨을 합치면 식을 평가할 때 읽는 변수의 기밀성을 보존한다. -/
inductive AExpHasLabel (L : LabelMap) : AExp → Label → Prop where
  | num : AExpHasLabel L (.num n) .low
  | var : AExpHasLabel L (.var x) (L x)
  | plus : AExpHasLabel L a i → AExpHasLabel L b j → AExpHasLabel L (.plus a b) (join i j)
  | minus : AExpHasLabel L a i → AExpHasLabel L b j → AExpHasLabel L (.minus a b) (join i j)
  | mult : AExpHasLabel L a i → AExpHasLabel L b j → AExpHasLabel L (.mult a b) (join i j)

/-!
### 산술식의 라벨 계산

어떤 식에 특정 라벨이 붙는 조건을 귀납적 관계로 _명세_할 수 있을 뿐 아니라 그 식의 라벨을 직접 _계산_하기도 쉽다.
-/

def label_of_aexp (L : LabelMap) : AExp → Label
  | .num _ => .low
  | .var x => L x
  | .plus a b | .minus a b | .mult a b => join (label_of_aexp L a) (label_of_aexp L b)

/-!
계산한 라벨은 위의 관계를 만족하며, 그 관계를 만족하는 라벨은 이것뿐이다.
-/

theorem label_of_aexp_sound (L : LabelMap) (a : AExp) : AExpHasLabel L a (label_of_aexp L a) := by
  induction a with
  | num => exact .num
  | var => exact .var
  | plus _ _ ha hb => exact .plus ha hb
  | minus _ _ ha hb => exact .minus ha hb
  | mult _ _ ha hb => exact .mult ha hb

theorem label_of_aexp_unique {L : LabelMap} {a : AExp} {l : Label} (h : AExpHasLabel L a l) :
    l = label_of_aexp L a := by
  induction h <;> simp_all [label_of_aexp]

/-!
따라서 관계와 함수가 담고 있는 정보는 같다. 이 장의 나머지에서는 식에 관한 타이핑 가정을 함수를 써서
`label_of_aexp L a = .low` 같은 등식으로 적는다. Lean에서는 `simp`와 `rw`가 이런 등식을 바로 사용할 수 있어 편리하다.

### 타이핑으로 보이는 산술식의 비간섭성

라벨이 공개인 식을 공개 관점에서 동치인 두 상태에서 평가하면 같은 수가 나온다.
-/

theorem noninterferent_aexp {L : LabelMap} {s t : State} (h : pub_equiv L s t)
    (a : AExp) : label_of_aexp L a = .low → aeval s a = aeval t a := by
  induction a with
  | num => intro _; rfl
  | var x => exact h x
  | plus a b ha hb | minus a b ha hb | mult a b ha hb =>
      intro hl
      obtain ⟨hla, hlb⟩ := (join_public_iff _ _).mp hl
      simp [aeval, ha hla, hb hlb]

/-!
증명은 식에 대한 귀납법이다. 변수의 경우 `L x = .low`라는 가정이 공개 관점의 동치가 요구하는 조건과 정확히 같다.
연산자의 경우 `join_public_iff`로 가정을 각 피연산자에 대한 가정으로 나눈다.

### 불리언 식의 타이핑

```
               -----------------                   (yes)
               L ⊢ᵇ true ∈ low

               ------------------                   (no)
               L ⊢ᵇ false ∈ low

       L ⊢ₐ a ∈ l1    L ⊢ₐ b ∈ l2
       ---------------------------                  (eq)
         L ⊢ᵇ a = b ∈ join l1 l2

       ...  (`neq`, `le` and `gt` are similar / `neq`, `le`, `gt`도 같다)

                 L ⊢ᵇ b ∈ l
                -------------                      (neg)
                L ⊢ᵇ ¬b ∈ l

       L ⊢ᵇ a ∈ l1    L ⊢ᵇ b ∈ l2
       ---------------------------                (conj)
         L ⊢ᵇ a && b ∈ join l1 l2
```
-/

inductive BExpHasLabel (L : LabelMap) : BExp → Label → Prop where
  | yes : BExpHasLabel L .yes .low
  | no : BExpHasLabel L .no .low
  | eq : AExpHasLabel L a i → AExpHasLabel L b j → BExpHasLabel L (.eq a b) (join i j)
  | neq : AExpHasLabel L a i → AExpHasLabel L b j → BExpHasLabel L (.neq a b) (join i j)
  | le : AExpHasLabel L a i → AExpHasLabel L b j → BExpHasLabel L (.le a b) (join i j)
  | gt : AExpHasLabel L a i → AExpHasLabel L b j → BExpHasLabel L (.gt a b) (join i j)
  | neg : BExpHasLabel L b i → BExpHasLabel L (.neg b) i
  | conj : BExpHasLabel L a i → BExpHasLabel L b j → BExpHasLabel L (.conj a b) (join i j)

/-!
### 불리언 식의 라벨 계산
-/

def label_of_bexp (L : LabelMap) : BExp → Label
  | .yes | .no => .low
  | .eq a b | .neq a b | .le a b | .gt a b => join (label_of_aexp L a) (label_of_aexp L b)
  | .neg b => label_of_bexp L b
  | .conj a b => join (label_of_bexp L a) (label_of_bexp L b)

theorem label_of_bexp_sound (L : LabelMap) (b : BExp) : BExpHasLabel L b (label_of_bexp L b) := by
  induction b with
  | yes => exact .yes
  | no => exact .no
  | eq a b => exact .eq (label_of_aexp_sound L a) (label_of_aexp_sound L b)
  | neq a b => exact .neq (label_of_aexp_sound L a) (label_of_aexp_sound L b)
  | le a b => exact .le (label_of_aexp_sound L a) (label_of_aexp_sound L b)
  | gt a b => exact .gt (label_of_aexp_sound L a) (label_of_aexp_sound L b)
  | neg _ h => exact .neg h
  | conj _ _ ha hb => exact .conj ha hb

theorem label_of_bexp_unique {L : LabelMap} {b : BExp} {l : Label} (h : BExpHasLabel L b l) :
    l = label_of_bexp L b := by
  induction h with
  | yes | no => rfl
  | eq ha hb | neq ha hb | le ha hb | gt ha hb =>
      simp [label_of_bexp, label_of_aexp_unique ha, label_of_aexp_unique hb]
  | neg _ hb => exact hb
  | conj _ _ ha hb => simp [label_of_bexp, ha, hb]

/-!
### 타이핑으로 보이는 불리언 식의 비간섭성
-/

theorem noninterferent_bexp {L : LabelMap} {s t : State} (h : pub_equiv L s t)
    (b : BExp) : label_of_bexp L b = .low → beval s b = beval t b := by
  induction b with
  | yes | no => intro _; rfl
  | eq a b | neq a b | le a b | gt a b =>
      intro hl
      obtain ⟨hla, hlb⟩ := (join_public_iff _ _).mp hl
      simp [beval, noninterferent_aexp h a hla, noninterferent_aexp h b hlb]
  | neg b hb =>
      intro hl
      simp [beval, hb hl]
  | conj a b ha hb =>
      intro hl
      obtain ⟨hla, hlb⟩ := (join_public_iff _ _).mp hl
      simp [beval, ha hla, hb hlb]

/-!
## 비밀값에 따른 분기를 금지하는 제한적 타입 시스템

명령에 대해서는 비밀값에 따른 분기를 전혀 허용하지 않는 간단한 타입 시스템부터 살펴본다. 이 조건은 그 자체로 모든
암시적 흐름을 막을 만큼 강하다.

대입에서 명시적 흐름을 막으려면 라벨이 `l1`인 식에서 라벨이 `l2`인 변수로 정보가 흘러도 되는 조건을 정해야 한다.
-/

def can_flow : Label → Label → Bool
  | .high, .low => false
  | _, _ => true

/-!
`can_flow l1 l2`는 `l1 = .high`이면서 `l2 = .low`일 때만 `false`다. 따라서 비밀 식의 값을 공개 변수에 대입할 수 없다.
공개 정보는 어디로든 흐를 수 있고 비밀 정보는 비밀 변수로 흐를 수 있다.

`can_flow l1 l2`가 성립할 필요충분조건은 출발 라벨 `l1`이 공개이거나 도착 라벨 `l2`가 비밀인 것이다. 이 성질을
사용하면 타입 시스템이 대입을 허용한 이유에 따라 경우를 나눌 수 있다.
-/

theorem can_flow_true_iff (a b : Label) : can_flow a b = true ↔ a = .low ∨ b = .high := by
  cases a <;> cases b <;> decide

theorem can_flow_secret_l {l : Label} (h : can_flow .high l = true) : l = .high := by
  cases l <;> simp_all [can_flow]

theorem can_flow_public {l : Label} (h : can_flow l .low = true) : l = .low := by
  cases l <;> simp_all [can_flow]

/-!
이 관계는 반사성과 추이성을 만족하며, `join`과도 최소 상계답게 맞물린다. 라벨은 유한개뿐이므로 모든 라벨로 경우를
나눈 뒤 각 경우를 `decide`나 `rfl`로 확인한다.
-/

theorem can_flow_refl (l : Label) : can_flow l l = true := by cases l <;> rfl

theorem can_flow_trans (a b c : Label) :
    can_flow a b = true → can_flow b c = true → can_flow a c = true := by
  cases a <;> cases b <;> cases c <;> decide

theorem can_flow_join_1 (a b l : Label) :
    can_flow (join a b) l = true → can_flow a l = true := by
  cases a <;> cases b <;> cases l <;> decide

theorem can_flow_join_2 (a b l : Label) :
    can_flow (join a b) l = true → can_flow b l = true := by
  cases a <;> cases b <;> cases l <;> decide

theorem can_flow_join_l (a b l : Label) :
    can_flow a l = true → can_flow b l = true → can_flow (join a b) l = true := by
  cases a <;> cases b <;> cases l <;> decide

theorem can_flow_join_r1 (l a b : Label) :
    can_flow l a = true → can_flow l (join a b) = true := by
  cases a <;> cases b <;> cases l <;> decide

theorem can_flow_join_r2 (l a b : Label) :
    can_flow l b = true → can_flow l (join a b) = true := by
  cases a <;> cases b <;> cases l <;> decide

/-!
명령에는 식의 라벨을 사용한다. 다음 규칙들로 `CFWellTyped` 관계를 귀납적으로 정의한다. 종이에 쓸 때는 `L ⊢cf c`로
적는다.

```
                    -------------                        (skip)
                    L ⊢cf skip

       L ⊢ₐ a ∈ l    can_flow l (L X) = true
       --------------------------------------          (assign)
                   L ⊢cf X := a

              L ⊢cf c1    L ⊢cf c2
              ---------------------                       (seq)
                  L ⊢cf c1; c2

       L ⊢ᵇ b ∈ low    L ⊢cf c1    L ⊢cf c2
       ---------------------------------------         (branch)
          L ⊢cf if b then c1 else c2 end

            L ⊢ᵇ b ∈ low    L ⊢cf c
            ------------------------                     (loop)
            L ⊢cf while b do c end
```

대입 규칙의 `can_flow` 조건이 명시적 흐름을 막는다. 암시적 흐름은 `if`와 `while`의 불리언 조건이 공개 식이어야 한다는
조건이 막는다.

Lean 정의에는 전제 `L ⊢ₐ a ∈ l`이 따로 없다. `a`의 라벨은 유일하므로 `l` 자리에 `label_of_aexp L a`를 바로 쓴다.
-/

inductive CFWellTyped (L : LabelMap) : Command → Prop where
  | skip : CFWellTyped L .skip
  | assign : can_flow (label_of_aexp L a) (L x) = true → CFWellTyped L (.assign x a)
  | seq : CFWellTyped L a → CFWellTyped L b → CFWellTyped L (.seq a b)
  | branch : label_of_bexp L b = .low → CFWellTyped L t → CFWellTyped L f →
      CFWellTyped L (.branch b t f)
  | loop : label_of_bexp L b = .low → CFWellTyped L c → CFWellTyped L (.loop b c)

/-!
### `CFWellTyped` 타입 검사기
-/

def cf_type_checker (L : LabelMap) : Command → Bool
  | .skip => true
  | .assign x a => can_flow (label_of_aexp L a) (L x)
  | .seq a b => cf_type_checker L a && cf_type_checker L b
  | .branch b t f => (label_of_bexp L b == .low) && cf_type_checker L t && cf_type_checker L f
  | .loop b body => (label_of_bexp L b == .low) && cf_type_checker L body

/-!
이 타입 검사기는 `CFWellTyped` 관계에 대해서 건전하고 완전하다. 다만 앞에서 설명했듯 비간섭성 자체에 대해서까지 완전할
수는 없다.
-/

private theorem low_beq_iff (l : Label) : (l == Label.low) = true ↔ l = .low := by
  cases l <;> decide

theorem cf_type_checker_sound {L : LabelMap} (c : Command) :
    cf_type_checker L c = true → CFWellTyped L c := by
  induction c with
  | skip => exact fun _ => .skip
  | assign x a => exact CFWellTyped.assign
  | seq a b ha hb =>
      intro h
      obtain ⟨pa, pb⟩ := Bool.and_eq_true_iff.mp h
      exact .seq (ha pa) (hb pb)
  | branch b t f ht hf =>
      intro h
      obtain ⟨ht', hf'⟩ := Bool.and_eq_true_iff.mp h
      obtain ⟨hl, hp⟩ := Bool.and_eq_true_iff.mp ht'
      exact .branch ((low_beq_iff _).mp hl) (ht hp) (hf hf')
  | loop b c hc =>
      intro h
      obtain ⟨hl, hp⟩ := Bool.and_eq_true_iff.mp h
      exact .loop ((low_beq_iff _).mp hl) (hc hp)

/-!
위 증명은 `.seq (ha pa) (hb pb)`처럼 생성자를 조합해 타이핑 유도를 만든다. 생성자의 암시적 인수는 적지 않아도 Lean이
단일화로 찾는다. 존재 명제에서도 마찬가지다. `⟨_, .skip⟩`의 밑줄은 당장 제시하지 않은 구체적인 값이고, 뒤 성분의
타입에서 나중에 정해진다. 이 장에서는 평가 유도를 만들 때 이 방법을 자주 쓴다. 최종 상태를 일일이 적으려면 번거롭기
때문이다.

완전성은 타입 규칙을 만족하는 명령이면 검사기가 모두 받아들인다는 뜻이다.
-/

theorem cf_type_checker_complete {L : LabelMap} {c : Command} (h : CFWellTyped L c) :
    cf_type_checker L c = true := by
  induction h <;> simp_all [cf_type_checker, low_beq_iff]

/-!
완전성을 거꾸로 읽으면 어떤 명령이 타입 규칙을 만족하지 _않음_을 보일 수 있다. 만족한다면 검사기가 `true`를 내야
하는데 실제로 계산하면 `false`가 나오기 때문이다.

타입 검사기는 `CFWellTyped` 관계를 정확히 판정한다. 하지만 아래에서 증명하듯 그 관계는 비간섭성을 보수적으로 근사한다.
관계가 성립하면 비간섭성을 보장할 수 있어도 모든 비간섭 프로그램을 받아들이지는 못한다. 따라서 검사기도 비간섭성에
대해 완전하지는 않지만 비간섭성을 효율적으로 증명하는 수단은 된다. 먼저 실제 프로그램 몇 개에 대해 검사기를 계산해
`CFWellTyped`가 성립하는지 확인하자.

### `CFWellTyped`가 성립하는 안전한 프로그램

```
X := X + 1;             -- check: can_flow .low .low (OK!)
Y := (X - 1) + Y * 2    -- check: can_flow .high .high (OK!)
```
-/

theorem cf_wt_secure_com : CFWellTyped LXP secure_com := cf_type_checker_sound _ rfl

/-!
### `CFWellTyped`가 막는 명시적 흐름

```
X := Y + 1;             -- check: can_flow .high .low (FAILS! / 실패)
Y := (X - 1) + Y * 2    -- check: can_flow .high .high (OK!)
```
-/

theorem not_cf_wt_insecure_com1 : ¬ CFWellTyped LXP insecure_com1 := by
  intro h
  have bad : false = true := cf_type_checker_complete h
  contradiction

/-!
### `CFWellTyped`가 막는 암시적 흐름

```
if Y = 0                -- check: L ⊢ᵇ Y = 0 ∈ low (FAILS! / 실패)
then Y := 42
else X := X + 1         -- bad implicit flow! / 허용되지 않은 암시적 흐름
end
```
-/

theorem not_cf_wt_insecure_com2 : ¬ CFWellTyped LXP insecure_com2 := by
  intro h
  have bad : false = true := cf_type_checker_complete h
  contradiction

/-!
### `CFWellTyped`가 보장하는 비간섭성

먼저 공개 관점에서의 동치와 상태 갱신 사이의 관계를 보조정리로 정리하자. 두 상태가 공개 관점에서 동치이면 양쪽에서
같은 변수에 _같은_ 값을 대입해도 동치다. 어느 한쪽의 _비밀_ 변수만 갱신해도, 양쪽의 비밀 변수에 _임의의_ 값을 각각
대입해도 동치가 유지된다.
-/

theorem pub_equiv_update_same {L : LabelMap} {s t : State} (h : pub_equiv L s t)
    (x : String) (v : Nat) : pub_equiv L (update_state s x v) (update_state t x v) := by
  intro y hy
  by_cases hx : y = x <;> simp [update_state, hx, h y hy]

theorem pub_equiv_update_secret_l {L : LabelMap} {s t : State} (h : pub_equiv L s t)
    {x : String} (hx : L x = .high) (v : Nat) : pub_equiv L (update_state s x v) t := by
  intro y hy
  have hne : y ≠ x := by
    intro heq
    subst y
    simp_all
  simpa [update_state, hne] using h y hy

theorem pub_equiv_update_secret_r {L : LabelMap} {s t : State} (h : pub_equiv L s t)
    {x : String} (hx : L x = .high) (v : Nat) : pub_equiv L s (update_state t x v) :=
  pub_equiv_sym (pub_equiv_update_secret_l (pub_equiv_sym h) hx v)

theorem pub_equiv_update_secret {L : LabelMap} {s t : State} (h : pub_equiv L s t)
    {x : String} (hx : L x = .high) (v w : Nat) :
    pub_equiv L (update_state s x v) (update_state t x w) := by
  intro y hy
  have hne : y ≠ x := by
    intro heq
    subst y
    simp_all
  simp [update_state, hne, h y hy]

/-!
비밀 변수에 관한 증명의 핵심은 `hne : y ≠ x`다. 갱신하는 변수 `x`는 비밀이고 비교하는 변수 `y`는 공개이므로 둘은 같을
수 없다.

이 보조정리들을 합치면 `can_flow`를 지키는 대입을 처리할 수 있다. 변수가 공개이면 식도 공개이므로 두 실행이 같은 값을
대입한다. 변수가 비밀이면 어떤 값을 대입하는지는 중요하지 않다.
-/

private theorem pub_equiv_assign {L : LabelMap} {s t : State} {x : String} {a : AExp}
    (h : pub_equiv L s t) (flow : can_flow (label_of_aexp L a) (L x) = true) :
    pub_equiv L (update_state s x (aeval s a)) (update_state t x (aeval t a)) := by
  cases hx : L x with
  | low =>
      rw [hx] at flow
      rw [noninterferent_aexp h a (can_flow_public flow)]
      exact pub_equiv_update_same h _ _
  | high => exact pub_equiv_update_secret h hx _ _

/-!
`CFWellTyped`인 모든 명령이 비간섭성을 만족함을 보인다. 모든 분기 조건이 공개여야 하므로 두 실행에서 각 조건을 평가하면
같은 불리언 값이 나온다. 그래서 두 실행은 같은 분기를 택하며 보조를 맞춰 진행한다.

증명은 첫 번째 평가 `CEval c s s'`에 대한 귀납법이며, 두 번째 평가 `CEval c t t'`와 타이핑 유도에 대해 경우를 나눈다.
중요한 두 경우의 증명을 살펴보자.

  - 조건문인 경우 `c`는 `if b then c1 else c2`이고 `c1`과 `c2`는 타입 규칙을 만족하며 `label_of_bexp L b = .low`가
    성립한다. 마지막 사실에 불리언 식의 비간섭성을 적용하면 `beval s b = beval t b`를 얻는다. 양쪽 모두 `true`이면
    `c1`의 귀납 가설을, 양쪽 모두 `false`이면 `c2`의 귀납 가설을 사용한다. 양쪽 값이 엇갈리는 두 경우는 모순이다.
  - 대입인 경우 `c`는 `X := a`이고 `can_flow (label_of_aexp L a) (L X) = true`가 성립한다. 바로 위의 보조정리
    `pub_equiv_assign`이 이 경우다.
-/

theorem cf_well_typed_noninterferent (L : LabelMap) (c : Command) (wt : CFWellTyped L c) :
    noninterferent_com L c := by
  intro s t s' t' heq hs ht
  induction hs generalizing t t' with
  | skip =>
      cases ht
      exact heq
  | assign =>
      cases ht
      cases wt with
      | assign flow => exact pub_equiv_assign heq flow
  | seq _ _ ih₁ ih₂ =>
      cases wt with
      | seq h₁ h₂ =>
        cases ht with
        | seq ht₁ ht₂ => exact ih₂ h₂ _ _ (ih₁ h₁ _ _ heq ht₁) ht₂
  | ifTrue hb _ ih =>
      cases wt with
      | branch hl h₁ _ =>
        cases ht with
        | ifTrue _ ht => exact ih h₁ _ _ heq ht
        | ifFalse hb' _ =>
          -- 타입 규칙이 배제하므로 모순이다.
          rw [noninterferent_bexp heq _ hl, hb'] at hb
          contradiction
  | ifFalse hb _ ih =>
      cases wt with
      | branch hl _ h₂ =>
        cases ht with
        | ifFalse _ ht => exact ih h₂ _ _ heq ht
        | ifTrue hb' _ =>
          -- 타입 규칙이 배제하므로 모순이다.
          rw [noninterferent_bexp heq _ hl, hb'] at hb
          contradiction
  | whileFalse hb =>
      cases wt with
      | loop hl _ =>
        cases ht with
        | whileFalse _ => exact heq
        | whileTrue hb' _ _ =>
          rw [noninterferent_bexp heq _ hl, hb'] at hb
          contradiction
  | whileTrue hb _ _ ih₁ ih₂ =>
      cases wt with
      | loop hl hc =>
        cases ht with
        | whileTrue _ ht₁ ht₂ => exact ih₂ (.loop hl hc) _ _ (ih₁ hc _ _ heq ht₁) ht₂
        | whileFalse hb' =>
          rw [noninterferent_bexp heq _ hl, hb'] at hb
          contradiction

/-!
여기서 `generalizing t t'`가 꼭 필요하다. 순차 합성과 반복문에서는 프로그램의 뒷부분이 새로운 상태에서 시작하므로,
귀납 가설이 처음에 고른 상태뿐 아니라 모든 `t`와 `t'`에 대해 성립해야 한다.

이제 `noninterferent_com LXP secure_com`은 한 줄로 증명된다. 타입 검사기가 받아들이는 프로그램이라면 어느 것이든
똑같은 한 줄이면 된다.
-/

example : noninterferent_com LXP secure_com :=
  cf_well_typed_noninterferent _ _ (cf_type_checker_sound _ rfl)

/-!
### 비간섭성만 보장하기에는 지나치게 강한 `CFWellTyped`

`CFWellTyped`이면 비간섭성을 만족한다는 것을 방금 증명했다. 하지만 비간섭성만 강제하려는 목적에는 이 타입 시스템이
지나치게 엄격하다. 예를 들어 다음 프로그램은 비밀값에 따라 분기한다는 이유만으로 거부된다.

```
if Y = 0                -- check: L ⊢ᵇ Y = 0 ∈ low (FAILS! / 실패)
then Z := 0
else skip
end
```

#### 연습문제: 별 1개, 표준 (not_cf_wt_noninterferent_com)

타입 검사기를 사용해 이 프로그램이 `CFWellTyped`를 만족하지 않음을 증명하라. 앞의 예를 참고하면 간단히 증명할 수 있다.
-/

theorem not_cf_wt_noninterferent_com :
    ¬ CFWellTyped LXP (.branch (.eq (.var "Y") (.num 0)) (.assign "Z" (.num 0)) .skip) := by
  sorry

/-!
그렇지만 대입하는 변수 `Z`가 비밀이어서 이 프로그램에는 명시적 흐름도 암시적 흐름도 없다. 따라서 직관적으로 안전하다.
조금 더 수고하면 이 사실을 형식적으로도 증명할 수 있다.
-/

theorem not_cf_wt_noninterferent_com_is_noninterferent :
    noninterferent_com LXP
      (.branch (.eq (.var "Y") (.num 0)) (.assign "Z" (.num 0)) .skip) := by
  intro s t s' t' heq hs ht
  have hz : LXP "Z" = .high := rfl
  cases hs with
  | ifTrue _ hs =>
      cases hs
      cases ht with
      | ifTrue _ ht =>
          -- 두 실행 모두 비밀 변수 `Z`에 대입한다.
          cases ht
          exact pub_equiv_update_secret heq hz _ _
      | ifFalse _ ht =>
          -- 첫 번째 실행만 `Z`에 대입한다.
          cases ht
          exact pub_equiv_update_secret_l heq hz _
  | ifFalse _ hs =>
      cases hs
      cases ht with
      | ifTrue _ ht =>
          -- 두 번째 실행만 `Z`에 대입한다.
          cases ht
          exact pub_equiv_update_secret_r heq hz _
      | ifFalse _ ht =>
          -- 어느 실행도 대입하지 않으므로 두 상태 모두 그대로다.
          cases ht
          exact heq

/-!
뒤에서 보겠지만 `CFWellTyped`는 비간섭성에 더해 제어 흐름 보안(Control Flow security)도 보장한다. 이 성질은 일부
부채널 공격을 막고 암호 연산의 상수 시간 보안을 정의하는 바탕이 된다.

## 비밀값에 따른 분기를 허용하는 IFC 타입 시스템

이제 비밀값에 따른 분기를 허용하면서 비간섭성을 보장하는, 조금 더 유연한 타입 시스템을 살펴보자([Volpano et al 1996],
`Bib` 참고).

이제 암시적 흐름을 막으려면 현재 실행 지점에 도달하기까지 비밀값에 따라 분기했는지를 추적해야 한다. 이를 위해
_프로그램 카운터_(`pc`) 라벨을 사용한다. 현재 실행 지점을 둘러싼 분기 조건들의 라벨을 합친 값이다.

```
                     ----------------                             (skip)
                     L; pc ⊢ni skip

       L ⊢ₐ a ∈ l    can_flow (join pc l) (L X) = true
       ------------------------------------------------         (assign)
                    L; pc ⊢ni X := a

               L; pc ⊢ni c1    L; pc ⊢ni c2
               -----------------------------                       (seq)
                    L; pc ⊢ni c1; c2

       L ⊢ᵇ b ∈ l    L; join pc l ⊢ni c1    L; join pc l ⊢ni c2
       ---------------------------------------------------------  (branch)
               L; pc ⊢ni if b then c1 else c2 end

               L ⊢ᵇ b ∈ l    L; join pc l ⊢ni c
               ---------------------------------                  (loop)
                 L; pc ⊢ni while b do c end
```

`if`와 `while` 모두 임의의 불리언 식을 조건으로 쓸 수 있게 하되, 분기 조건식의 라벨을 `pc`와 합친다. 그다음 대입
규칙에서 `pc` 라벨의 정보도 대입 대상 변수의 라벨로 흐를 수 있어야 한다고 요구해 암시적 흐름을 막는다.

순차 합성 규칙에도 눈여겨볼 점이 있다. `c1`과 `c2`는 모두 전체 순차 합성과 _같은_ `pc` 라벨로 검사한다. `c1` _안에서_
비밀값에 따라 분기하면 pc 라벨은 `c1`의 각 분기 안에서만 올라간다. 분기가 끝나면 제어 흐름이 한 지점으로 모이고,
어느 분기를 택했든 `c2`를 실행한다. 따라서 `c1` 안의 분기와 관계없이 `c2`는 원래 `pc` 라벨에서 검사해도 된다. 예를
들어 `if Y = 0 then Z := 0 else skip end; X := 42`는 타입 규칙을 만족한다. 공개 변수 `X`에 대입하는 시점에는 제어
흐름이 이미 한 지점으로 모였으므로 비밀 변수 `Y`에 관한 정보가 새어 나가지 않는다. 이렇게 pc 라벨을 되돌릴 수 있는
것은 Imp의 제어 흐름이 구조화되어 있기 때문이다. `goto`처럼 비구조적 점프가 있는 언어라면 pc 라벨을 추적하기가 훨씬
어렵다.
-/

inductive NIWellTyped (L : LabelMap) : Label → Command → Prop where
  | skip : NIWellTyped L pc .skip
  | assign : can_flow (join pc (label_of_aexp L a)) (L x) = true →
      NIWellTyped L pc (.assign x a)
  | seq : NIWellTyped L pc a → NIWellTyped L pc b → NIWellTyped L pc (.seq a b)
  | branch : NIWellTyped L (join pc (label_of_bexp L b)) t →
      NIWellTyped L (join pc (label_of_bexp L b)) f → NIWellTyped L pc (.branch b t f)
  | loop : NIWellTyped L (join pc (label_of_bexp L b)) c → NIWellTyped L pc (.loop b c)

/-!
### `NIWellTyped` 관계의 타입 검사기
-/

def ni_type_checker (L : LabelMap) (pc : Label) : Command → Bool
  | .skip => true
  | .assign x a => can_flow (join pc (label_of_aexp L a)) (L x)
  | .seq a b => ni_type_checker L pc a && ni_type_checker L pc b
  | .branch b t f =>
      let pc' := join pc (label_of_bexp L b)
      ni_type_checker L pc' t && ni_type_checker L pc' f
  | .loop b body => ni_type_checker L (join pc (label_of_bexp L b)) body

/-!
검사기는 분기 안에서 다른 `pc`로 자신을 호출한다. 그래서 건전성 증명에는 모든 `pc`에 대한 귀납 가설이 필요하고,
`generalizing pc`가 그런 가설을 만들어 준다.
-/

theorem ni_type_checker_sound {L : LabelMap} (pc : Label) (c : Command) :
    ni_type_checker L pc c = true → NIWellTyped L pc c := by
  induction c generalizing pc with
  | skip => exact fun _ => .skip
  | assign x a => exact NIWellTyped.assign
  | seq a b ha hb =>
      intro h
      obtain ⟨pa, pb⟩ := Bool.and_eq_true_iff.mp h
      exact .seq (ha _ pa) (hb _ pb)
  | branch b t f ht hf =>
      intro h
      obtain ⟨pt, pf⟩ := Bool.and_eq_true_iff.mp h
      exact .branch (ht _ pt) (hf _ pf)
  | loop b c hc => exact fun h => .loop (hc _ h)

theorem ni_type_checker_complete {L : LabelMap} {pc : Label} {c : Command}
    (h : NIWellTyped L pc c) : ni_type_checker L pc c = true := by
  induction h <;> simp_all [ni_type_checker]

/-!
더 유연한 이 타입 시스템은 `CFWellTyped`가 거부하던 비간섭 프로그램도 일부 받아들인다. 다음은 앞에서 본 프로그램을
확장한 예다.

```
if Y = 0                -- raises the pc label from .low to .high / pc 라벨이 .low에서 .high로 올라간다
then Z := 0             -- check: can_flow .high .high (OK!)
else skip
end;
X := 42                 -- pc reset to .low; check: can_flow .low .low (OK!) / pc 라벨이 .low로 돌아온다
```
-/

def secure_com3 : Command :=
  .seq (.branch (.eq (.var "Y") (.num 0)) (.assign "Z" (.num 0)) .skip)
       (.assign "X" (.num 42))

theorem secure_com3_ni_well_typed : NIWellTyped LXP .low secure_com3 :=
  ni_type_checker_sound _ _ rfl

/-!
암시적 흐름은 여전히 차단한다. `insecure_com2`에서는 조건 `Y = 0`이 pc 라벨을 `.high`로 올리므로 대입 `X := X + 1`은
`can_flow .high .low`로 검사되어 실패한다.
-/

theorem not_ni_wt_insecure_com2 : ¬ NIWellTyped LXP .low insecure_com2 := by
  intro h
  have bad : false = true := ni_type_checker_complete h
  contradiction

/-!
### 서로 다른 코드를 실행해 보조가 맞지 않는 두 실행 다루기

이 타입 시스템이 비밀값에 따른 분기를 허용하면서도 비간섭성을 보장한다는 증명에서는 아래의 정리 `different_code`가
핵심이다. 이 정리는 다음 기본 보조정리에서 쉽게 따라온다. 대입의 경우가 암시적 흐름을 막는 데 핵심인데, 비밀값에 따라
분기한 뒤에는 타입 시스템이 공개 변수에 대입하지 못하게 한다.
-/

/-- 비공개 조건의 영향을 받는 구간은 공개 변수를 바꿀 수 없다.
따라서 두 실행이 다른 분기를 선택해도 공개 상태는 계속 일치한다. -/
theorem secret_run {L : LabelMap} {c : Command} {s t : State}
    (wt : NIWellTyped L .high c) (run : CEval c s t) : pub_equiv L s t := by
  induction run with
  | skip => exact pub_equiv_refl _ _
  | assign =>
      cases wt with
      | assign flow =>
          apply pub_equiv_update_secret_r (pub_equiv_refl _ _)
          exact can_flow_secret_l (by simpa [join_secret_l] using flow)
  | seq _ _ ha hb =>
      cases wt with
      | seq ta tb => exact pub_equiv_trans (ha ta) (hb tb)
  | ifTrue _ _ h =>
      cases wt with
      | branch ta _ => exact h (by simpa [join_secret_l] using ta)
  | ifFalse _ _ h =>
      cases wt with
      | branch _ tb => exact h (by simpa [join_secret_l] using tb)
  | whileFalse => exact pub_equiv_refl _ _
  | whileTrue _ _ _ ha hb =>
      have tail := hb wt
      cases wt with
      | loop tc => exact pub_equiv_trans (ha (by simpa [join_secret_l] using tc)) tail

theorem different_code {L : LabelMap} {a b : Command} {s t u v : State}
    (ta : NIWellTyped L .high a) (tb : NIWellTyped L .high b) (heq : pub_equiv L s t)
    (ha : CEval a s u) (hb : CEval b t v) : pub_equiv L u v :=
  pub_equiv_trans (pub_equiv_sym (secret_run ta ha)) (pub_equiv_trans heq (secret_run tb hb))

/-!
### `NIWellTyped` 명령의 비간섭성 증명

두 실행은 언제 다른 코드를 실행할까? 공개 관점에서 동치인 두 상태에서 조건이 서로 다른 불리언으로 평가될 때뿐이다.
그렇다면 조건은 공개일 수 없고, 그 조건 아래에서 pc 라벨은 `.high`다.
-/

private theorem different_guards {L : LabelMap} {s t : State} {b : BExp} {u v : Bool}
    (pc : Label) (heq : pub_equiv L s t) (hs : beval s b = u) (ht : beval t b = v)
    (hne : u ≠ v) : join pc (label_of_bexp L b) = .high := by
  cases hl : label_of_bexp L b with
  | low => exact False.elim (hne (hs.symm.trans ((noninterferent_bexp heq b hl).trans ht)))
  | high => exact join_secret_r pc

/-!
증명은 `CFWellTyped`에서처럼 첫 번째 평가에 대한 귀납법이다. 두 실행이 같은 분기를 택하면 귀납 가설을 쓴다. 서로 다른
분기를 택하는 경우는 이제 모순이 아니므로 `different_guards`에 이어 `different_code`를 적용한다. 반복문에서는 바로
빠져나가는 쪽의 상태가 전혀 바뀌지 않으므로 `secret_run`을 쓴다.
-/

private theorem ni_run_pair {L : LabelMap} {c : Command} {s u : State} (run : CEval c s u) :
    ∀ {pc}, NIWellTyped L pc c → ∀ {t v}, pub_equiv L s t → CEval c t v → pub_equiv L u v := by
  induction run with
  | skip =>
      intro pc wt t v heq ht
      cases ht
      exact heq
  | assign =>
      intro pc wt t v heq ht
      cases ht
      cases wt with
      | assign flow => exact pub_equiv_assign heq (can_flow_join_2 _ _ _ flow)
  | seq _ _ ha hb =>
      intro pc wt t v heq ht
      cases wt with
      | seq ta tb =>
          cases ht with
          | seq ra rb => exact hb tb (ha ta heq ra) rb
  | ifTrue hs ra ha =>
      intro pc wt t v heq rt
      cases wt with
      | branch ta tb =>
          cases rt with
          | ifTrue _ rb => exact ha ta heq rb
          | ifFalse ht rb =>
              have hl := different_guards pc heq hs ht (by decide)
              rw [hl] at ta tb
              exact different_code ta tb heq ra rb
  | ifFalse hs ra ha =>
      intro pc wt t v heq rt
      cases wt with
      | branch ta tb =>
          cases rt with
          | ifFalse _ rb => exact ha tb heq rb
          | ifTrue ht rb =>
              have hl := different_guards pc heq hs ht (by decide)
              rw [hl] at ta tb
              exact different_code tb ta heq ra rb
  | whileFalse hs =>
      intro pc wt t v heq rt
      cases wt with
      | loop tc =>
          cases rt with
          | whileFalse => exact heq
          | whileTrue ht body tail =>
              have hl := different_guards pc heq hs ht (by decide)
              rw [hl] at tc
              exact pub_equiv_trans heq (pub_equiv_trans (secret_run tc body)
                (secret_run (.loop (by simpa [join_secret_l] using tc)) tail))
  | whileTrue hs body tail ha hb =>
      intro pc wt t v heq rt
      cases wt with
      | loop tc =>
          cases rt with
          | whileTrue _ rb rl => exact hb (.loop tc) (ha tc heq rb) rl
          | whileFalse ht =>
              have hl := different_guards pc heq hs ht (by decide)
              rw [hl] at tc
              exact pub_equiv_trans (pub_equiv_sym (pub_equiv_trans (secret_run tc body)
                (secret_run (.loop (by simpa [join_secret_l] using tc)) tail))) heq

theorem ni_well_typed_noninterferent {L : LabelMap} {pc : Label} {c : Command}
    (h : NIWellTyped L pc c) : noninterferent_com L c :=
  fun _ _ _ _ heq hs ht => ni_run_pair hs h heq ht

/-!
비밀 정보 때문에 두 실행이 다른 분기를 택하는 경우를 모두 `secret_run`과 `different_code`로 처리할 수 있어 비간섭성
증명은 여전히 비교적 간단하다. Imp의 큰걸음 의미론을 사용한다는 점도 증명을 간단하게 해 준다.

## 종료 민감 비간섭성을 위한 타입 시스템

지금까지 사용한 비간섭성은 종료 여부에 민감하지 않았다. 비밀값에 의존하는 반복 조건을 거부하면 공격자가 프로그램의
종료 여부까지 관찰하는 종료 민감 비간섭성(TSNI)도 강제할 수 있다.

`CFWellTyped`가 TSNI를 강제함을 증명할 수 있지만 이 타이핑 관계는 지나치게 엄격하다. TSNI를 만족하려면 if-then-else
조건이 비밀값에 의존해도 되기 때문이다. 그래서 _반복_ 조건이 비밀에 의존하는 것만 막는 다른 타입 시스템을
정의한다([Volpano and Smith 1997], `Bib` 참고).

`NIWellTyped`의 `loop` 규칙만 바꾸면 된다. 먼저 종료 비민감 비간섭성(TINI)에 쓰던 기존 규칙을 보자.

```
       L ⊢ᵇ b ∈ l    L; join pc l ⊢ni c
       ---------------------------------        (NIWellTyped.loop)
         L; pc ⊢ni while b do c end
```

다음은 종료 민감 비간섭성(TSNI)을 위한 새 규칙이다.

```
       L ⊢ᵇ b ∈ low    L; low ⊢ts c
       -----------------------------            (TSWellTyped.loop)
        L; low ⊢ts while b do c end
```

이 규칙은 `b`의 라벨이 공개여야 한다고 요구한다. 또 if-then-else가 비밀값을 기준으로 분기한 뒤에는(`pc = .high`) while
반복문을 허용하지 않는다.
-/

inductive TSWellTyped (L : LabelMap) : Label → Command → Prop where
  | skip : TSWellTyped L pc .skip
  | assign : can_flow (join pc (label_of_aexp L a)) (L x) = true →
      TSWellTyped L pc (.assign x a)
  | seq : TSWellTyped L pc a → TSWellTyped L pc b → TSWellTyped L pc (.seq a b)
  | branch : TSWellTyped L (join pc (label_of_bexp L b)) t →
      TSWellTyped L (join pc (label_of_bexp L b)) f → TSWellTyped L pc (.branch b t f)
  | loop : label_of_bexp L b = .low → TSWellTyped L .low c → TSWellTyped L .low (.loop b c)

/-!
### TSNI 타입 검사기

다음 연습문제에서는 위의 TSNI 타입 시스템에 대한 검사기를 작성하고 그 건전성과 완전성을 증명한다.

#### 연습문제: 별 2개, 표준 (ts_type_checker)

`.loop` 경우의 `sorry`를 반복문을 검사하는 코드로 바꾸어라. 지금은 `_`로 적어 둔 `.loop`의 두 인수에 이름을 붙여야 한다.
-/

def ts_type_checker (L : LabelMap) (pc : Label) : Command → Bool
  | .skip => true
  | .assign x a => can_flow (join pc (label_of_aexp L a)) (L x)
  | .seq a b => ts_type_checker L pc a && ts_type_checker L pc b
  | .branch b t f =>
      let pc' := join pc (label_of_bexp L b)
      ts_type_checker L pc' t && ts_type_checker L pc' f
  | .loop _ _ => sorry

/-!
#### 연습문제: 별 2개, 표준 (ts_type_checker_sound)
-/

theorem ts_type_checker_sound {L : LabelMap} {pc : Label} {c : Command} :
    ts_type_checker L pc c = true → TSWellTyped L pc c := by
  sorry

/-!
#### 연습문제: 별 2개, 표준 (ts_type_checker_complete)
-/

theorem ts_type_checker_complete {L : LabelMap} {pc : Label} {c : Command} :
    TSWellTyped L pc c → ts_type_checker L pc c = true := by
  sorry

/-!
종료에 민감한 이 타입 시스템은 종료 여부 자체가 비밀 정보를 드러내는 프로그램을 거부한다. `Noninterference`의
`termination_leak`을 다시 보자.

```
if Y = 0                     -- Y is a secret variable / Y는 비밀 변수다
then while true do skip end  -- if Y = 0 run forever / Y = 0이면 무한히 실행한다
else skip                    -- if Y ≠ 0 terminate immediately / Y ≠ 0이면 즉시 종료한다
end
```

앞의 종료 비민감 타입 시스템은 이 프로그램을 허용한다.
-/

theorem ni_termination_leak : NIWellTyped LXP .low termination_leak :=
  ni_type_checker_sound _ _ rfl

/-!
새로 정의한 종료 민감 타입 시스템은 이 프로그램을 거부한다. 직접 만든 검사기를 사용해 이를 증명해 보자.

#### 연습문제: 별 1개, 표준 (not_ts_non_termination_com)
-/

theorem not_ts_non_termination_com : ¬ TSWellTyped LXP .low termination_leak := by
  sorry

/-!
`Noninterference`에서는 임의의 평가 관계 `R`에 대해 TSNI를 정의했다(`tsni_com_R`). 여기에 `CEval`을 넣은 것이
`tsni_com`이다.
-/

example (L : LabelMap) (c : Command) :
    tsni_com L c ↔
      ∀ s t s', CEval c s s' → pub_equiv L s t → ∃ t', CEval c t t' ∧ pub_equiv L s' t' :=
  Iff.rfl

/-!
### TSNI와 동치인 조건

종료 민감 타입 시스템의 보안성을 증명할 때는 TSNI와 동치인 조건을 이용한다. TSNI를 비간섭성과 _종료 여부의 일치_로
나눈 것이다. 후자는 프로그램이 어떤 상태에서 종료하면 그와 공개 관점에서 동치인 모든 상태에서도 종료한다는 뜻이다.
-/

def pub_equiv_equiterminating (L : LabelMap) (c : Command) :=
  ∀ s s', CEval c s s' → ∀ t, pub_equiv L s t → ∃ t', CEval c t t'

def tsni_alt (L : LabelMap) (c : Command) :=
  noninterferent_com_R CEval L c ∧ pub_equiv_equiterminating L c

/-!
정방향에서는 `Noninterference`의 `tsni_noninterferent`를 사용한다. 이 보조정리에는 Imp의 결정성이 필요하다. TSNI는 두
번째 상태에서 시작해 공개 관점에서 동치인 상태로 끝나는 실행이 _존재_한다고만 말하는데, 결정성 덕분에 그 실행이 주어진
실행과 같음을 알 수 있다.
-/

theorem tsni_com_tsni_alt_same (L : LabelMap) (c : Command) :
    tsni_com L c ↔ tsni_alt L c := by
  constructor
  · intro h
    refine ⟨tsni_noninterferent h, ?_⟩
    intro s s' hs t heq
    obtain ⟨t', ht, _⟩ := h s t s' hs heq
    exact ⟨t', ht⟩
  · rintro ⟨hni, term⟩ s t s' hs heq
    obtain ⟨t', ht⟩ := term s s' hs t heq
    exact ⟨t', ht, hni s t s' t' heq hs ht⟩

/-!
### `TSWellTyped`가 비간섭성을 보장함을 먼저 증명하기

`TSWellTyped`이면 `NIWellTyped`임을 보인다. 그러면 앞의 정리에 따라 (종료 비민감) 비간섭성도 성립한다.
-/

theorem ts_well_typed_ni_well_typed {L : LabelMap} {pc : Label} {c : Command}
    (h : TSWellTyped L pc c) : NIWellTyped L pc c := by
  induction h with
  | skip => exact .skip
  | assign h => exact .assign h
  | seq _ _ ha hb => exact .seq ha hb
  | branch _ _ ht hf => exact .branch ht hf
  | loop h _ hc =>
      apply NIWellTyped.loop
      simpa [h, join] using hc

theorem ts_well_typed_noninterferent {L : LabelMap} {pc : Label} {c : Command}
    (h : TSWellTyped L pc c) : noninterferent_com L c :=
  ni_well_typed_noninterferent (ts_well_typed_ni_well_typed h)

/-!
### `TSWellTyped`가 공개 관점에서 동치인 두 상태의 종료 여부를 일치시킴을 증명하기

다음으로 pc 라벨이 `.high`일 때 `TSWellTyped`이면 모든 초기 상태에서 `c`가 종료한다는 것을 보인다. 반복문의 경우는
`cases wt`만으로 끝난다. pc 라벨 `.high`에서 반복문을 허용하는 타입 규칙이 없기 때문이다.
-/

/-- TS에서 비공개 제어 구간에는 반복문을 넣을 수 없으므로 모든 초기 상태에서 종료한다. -/
theorem ts_secret_run_terminating {L : LabelMap} {c : Command} (s : State)
    (wt : TSWellTyped L .high c) : ∃ t, CEval c s t := by
  induction c generalizing s with
  | skip => exact ⟨_, .skip⟩
  | assign => exact ⟨_, .assign⟩
  | loop => cases wt
  | seq a b ha hb =>
      cases wt with
      | seq ta tb =>
          obtain ⟨u, hu⟩ := ha s ta
          obtain ⟨v, hv⟩ := hb u tb
          exact ⟨v, .seq hu hv⟩
  | branch b a c ha hc =>
      cases wt with
      | branch ta tc =>
          cases h : beval s b with
          | true =>
              obtain ⟨u, hu⟩ := ha s (by simpa [join_secret_l] using ta)
              exact ⟨u, .ifTrue h hu⟩
          | false =>
              obtain ⟨u, hu⟩ := hc s (by simpa [join_secret_l] using tc)
              exact ⟨u, .ifFalse h hu⟩

/-!
특히 두 분기가 `.high`에서 타입 규칙을 만족하는 조건문은 조건의 값과 관계없이 항상 종료한다.
-/

private theorem ts_branch_on_secret {L : LabelMap} {b : BExp} {a c : Command} (s : State)
    (ta : TSWellTyped L .high a) (tc : TSWellTyped L .high c) :
    ∃ u, CEval (.branch b a c) s u := by
  cases h : beval s b with
  | true =>
      obtain ⟨u, hu⟩ := ts_secret_run_terminating s ta
      exact ⟨u, .ifTrue h hu⟩
  | false =>
      obtain ⟨u, hu⟩ := ts_secret_run_terminating s tc
      exact ⟨u, .ifFalse h hu⟩

private theorem by_guard_label {L : LabelMap} {s : State} {b : BExp} {v : Bool} {P : Prop}
    (_ : beval s b = v) (lo : label_of_bexp L b = .low → P)
    (hi : label_of_bexp L b = .high → P) : P := by
  cases h : label_of_bexp L b with
  | low => exact lo h
  | high => exact hi h

/-!
이를 이용해 `TSWellTyped`이면 공개 관점에서 동치인 두 초기 상태에서 종료 여부가 같음을 증명한다. `seq`와 `whileTrue`의
경우에 귀납을 진행하려면 앞서 보인 `ts_well_typed_noninterferent`가 필요하다. 프로그램의 뒷부분이 중간 상태에서
시작하는데, 두 중간 상태가 다시 공개 관점에서 동치임을 알아야 하기 때문이다.
-/

private theorem ts_match_run {L : LabelMap} {c : Command} {s u : State} (run : CEval c s u) :
    TSWellTyped L .low c → ∀ t, pub_equiv L s t → ∃ v, CEval c t v := by
  induction run with
  | skip => exact fun _ _ _ => ⟨_, .skip⟩
  | assign => exact fun _ _ _ => ⟨_, .assign⟩
  | seq ra _ ha hb =>
      intro wt t heq
      cases wt with
      | seq ta tb =>
          obtain ⟨v, hv⟩ := ha ta t heq
          obtain ⟨w, hw⟩ := hb tb v (ts_well_typed_noninterferent ta _ _ _ _ heq ra hv)
          exact ⟨w, .seq hv hw⟩
  | ifTrue hs _ ha =>
      intro wt t heq
      cases wt with
      | branch ta tc =>
          apply by_guard_label (L := L) hs
          · intro hl
            obtain ⟨u, hu⟩ := ha (by simpa [hl, join] using ta) t heq
            exact ⟨u, .ifTrue ((noninterferent_bexp heq _ hl).symm.trans hs) hu⟩
          · intro hl
            exact ts_branch_on_secret t (by simpa [hl, join] using ta) (by simpa [hl, join] using tc)
  | ifFalse hs _ hc =>
      intro wt t heq
      cases wt with
      | branch ta tc =>
          apply by_guard_label (L := L) hs
          · intro hl
            obtain ⟨u, hu⟩ := hc (by simpa [hl, join] using tc) t heq
            exact ⟨u, .ifFalse ((noninterferent_bexp heq _ hl).symm.trans hs) hu⟩
          · intro hl
            exact ts_branch_on_secret t (by simpa [hl, join] using ta) (by simpa [hl, join] using tc)
  | whileFalse hs =>
      intro wt t heq
      cases wt with
      | loop hl _ => exact ⟨_, .whileFalse ((noninterferent_bexp heq _ hl).symm.trans hs)⟩
  | whileTrue hs ra _ ha hb =>
      intro wt t heq
      cases wt with
      | loop hl tc =>
          obtain ⟨u, hu⟩ := ha tc t heq
          obtain ⟨v, hv⟩ := hb (.loop hl tc) u (ts_well_typed_noninterferent tc _ _ _ _ heq ra hu)
          exact ⟨v, .whileTrue ((noninterferent_bexp heq _ hl).symm.trans hs) hu hv⟩

theorem ts_wt_pub_equiv_equiterminating {L : LabelMap} {c : Command} (wt : TSWellTyped L .low c) :
    pub_equiv_equiterminating L c := fun _ _ run => ts_match_run run wt

/-!
### 두 결과를 합쳐 `TSWellTyped`가 TSNI를 보장함을 증명하기

마지막으로 (종료 비민감) 비간섭성과 종료 여부의 일치를 합치면 TSNI가 바로 따라온다.
-/

theorem ts_well_typed_tsni {L : LabelMap} {c : Command} (wt : TSWellTyped L .low c) :
    tsni_com L c := (tsni_com_tsni_alt_same L c).mpr
      ⟨ts_well_typed_noninterferent wt, ts_wt_pub_equiv_equiterminating wt⟩

/-!
#### 연습문제: 별 2개, 표준 (cf_well_typed_tsni)

이 장의 처음에 다룬 `CFWellTyped`는 `TSWellTyped`보다 더 강한 조건을 요구한다. 반복 조건만이 아니라 모든 분기
조건에서 비밀값에 의존하는 것을 금지하기 때문이다. `CFWellTyped`인 모든 명령은 pc 라벨이 `.low`일 때 `TSWellTyped`이기도
하다는 것을 증명하라. 힌트: 한 줄로 증명할 수 있다.
-/

theorem cf_well_typed_ts_well_typed {L : LabelMap} {c : Command} :
    CFWellTyped L c → TSWellTyped L .low c := by
  sorry

/-!
이 결과에서 `CFWellTyped`도 TSNI를 보장한다는 것을 이끌어 내라.
-/

theorem cf_well_typed_tsni {L : LabelMap} {c : Command} : CFWellTyped L c → tsni_com L c := by
  sorry

/-!
## 프로그램 분할(선택)

`Noninterference`에서는 비간섭성을 만족하는 모든 함수를 공개 부분과 비밀 부분으로 나눌 수 있음을
증명했다(`noninterferent_splittable`). 공개 부분은 공개 입력만으로 공개 출력을 계산한다. 안전한 다중 실행(SME)은 이
성질을 동적으로 활용한다. 원래 프로그램을 두 번 실행하되 그중 한 번은 비밀 입력에 대역 값을 넣는다. _프로그램 분할_은
이와 비슷한 분리를 구문적으로 수행해 공개 부분에 비밀이 아예 등장하지 않는 프로그램을 만든다. 분산 프로그램에서는
이렇게 얻은 공개 부분을 신뢰할 수 없는 호스트에서 실행하는 방법이 연구되었다([Zdancewic et al 2002],
[Fournet et al 2009], `Bib` 참고). 여기서는 Imp에 대해 훨씬 간단한 변형을 형식화한다. `NIWellTyped`인 프로그램에서는
단순한 구문적 추출만으로 충분하다는 것을 보인다. 게다가 분할 실행은 모든 `NIWellTyped` 프로그램에 대해 _완전히
투명_하다. SME로 완전한 투명성을 얻으려면 프로그램이 더 강한 조건인 TSNI를 만족해야 했다(`tsni_transparent_sme_com`).

공개 부분에는 라벨이 `.low`로 흐를 수 있는 구문만 남긴다. 나머지는 `.skip`으로 바꾸는데, 비밀 조건에 따라 분기하거나
반복하는 경우에는 조건문이나 반복문 전체를 바꾼다.
-/

def pub_slice (L : LabelMap) : Command → Command
  | .skip => .skip
  | .assign x a => if can_flow (L x) .low then .assign x a else .skip
  | .seq c d => .seq (pub_slice L c) (pub_slice L d)
  | .branch b c d =>
      if can_flow (label_of_bexp L b) .low then .branch b (pub_slice L c) (pub_slice L d) else .skip
  | .loop b c => if can_flow (label_of_bexp L b) .low then .loop b (pub_slice L c) else .skip

/-!
`pub_slice`에서는 라벨이 같은지 직접 비교하는 대신 `can_flow (L x) .low`를 검사한다. 이렇게 쓰면 더 복잡한 라벨
격자에도 일반화할 수 있다. 위의 분산 프로그램 분할 연구처럼, 수준 `l`에 해당하는 부분을 추출할 때는 라벨에서 `l`로
정보가 흐를 수 있는 구문만 남기면 된다. 라벨이 두 개뿐인 경우 `.low`로 흐를 수 있다는 것은 곧 라벨이 `.low`라는
뜻이다. 앞에서 증명한 보조정리 `can_flow_public`이 그 사실이다.

`X`만 공개인 라벨 맵 `LXP`를 사용해 앞의 예제에 `pub_slice`를 적용해 보자. `termination_leak`은
`NIWellTyped`다(`ni_termination_leak`). 여기서 공개 부분을 추출하면 프로그램 전체가 사라진다. 분기 조건이 비밀이어서
안에 있는 반복문을 포함해 조건문 전체가 `.skip`으로 바뀌기 때문이다.
-/

def pub_slice_termination_leak : Command := .skip
theorem pub_slice_termination_leak_check : pub_slice LXP termination_leak = pub_slice_termination_leak := rfl

/-!
공개 데이터를 처리하는 코드도 있으면 비밀 조건에 따라 실행되는 부분만 제거한다. `secure_com3`는 비밀값에 따라
분기하면서도 `NIWellTyped`였다(`secure_com3_ni_well_typed`). 이 프로그램에서는 조건문 전체가 `.skip`으로 바뀌지만 공개
변수에 대입하는 `X := 42`는 남는다.
-/

def pub_slice_secure_com3 : Command := .seq .skip (.assign "X" (.num 42))
theorem pub_slice_secure_com3_check : pub_slice LXP secure_com3 = pub_slice_secure_com3 := rfl

/-!
#### 연습문제: 별 1개, 표준, 선택 (pub_slice_secure_com)

`Noninterference`의 예제 `secure_com`, 곧 `X := X + 1; Y := (X - 1) + Y * 2`에 `pub_slice`를 적용하면 어떤 프로그램이
나오는지 직접 적은 뒤 실제 변환 결과와 비교하라. 이 예도 `NIWellTyped`를 만족한다.
-/

theorem secure_com_ni_well_typed : NIWellTyped LXP .low secure_com :=
  ni_type_checker_sound _ _ rfl

def pub_slice_secure_com : Command := by sorry
theorem pub_slice_secure_com_check : pub_slice LXP secure_com = pub_slice_secure_com := by
  sorry

/-!
### 공개 부분의 정방향 정확성

`NIWellTyped`인 프로그램에서는 비밀 조건의 조건문과 반복문을 통째로 제거해도 된다. pc 라벨 규칙에 따라 비밀 조건
아래에서는 비밀 변수에만 대입할 수 있기 때문이다. 이것이 `secret_run`에서 증명한 제한 성질이다. 여기서 정확성 정리를
얻는다. 공개 변수의 값이 원래 초기 상태 `s`와 같다면 임의의 상태 `t`에서 공개 부분을 실행해도 된다. 즉 공개 부분의
실행에는 공개 입력만 필요하다. `pub_slice`를 프로그램에서 공개 부분을 생성하는 컴파일러로 보면, 이는 공개 관점에서의
동치까지 고려한 _정방향 컴파일러 정확성_이다. 원래 프로그램의 각 실행에 대응하는 컴파일된 프로그램의 실행이 존재한다.

프로그램에서 공개 부분으로, 또 그 반대로 양쪽 방향에 같은 꼴의 명제가 필요하므로 이름을 붙여 둔다.
`Simulates L a b`는 공개 관점의 동치를 허용할 때 `a`의 종료한 실행마다 `b`의 실행이 대응한다는 뜻이다.
-/

/-- 원본과 공개 부분의 시작 상태가 공개 변수에서 일치할 때 종료한 실행을 대응시킨다. -/
private def Simulates (L : LabelMap) (a b : Command) : Prop :=
  ∀ {s t u}, CEval a s u → pub_equiv L s t → ∃ v, CEval b t v ∧ pub_equiv L u v

/-!
이제 두 프로그램의 공개 부분이 일치하는 한 명령의 각 생성자가 이 관계를 보존한다는 것을 한 번만 증명해 둔다.
-/

private theorem sim_skip (L : LabelMap) : Simulates L .skip .skip := by
  intro s t u run heq
  cases run
  exact ⟨t, .skip, heq⟩

private theorem sim_assign {L : LabelMap} {x : String} {a : AExp}
    (flow : can_flow (label_of_aexp L a) (L x) = true) :
    Simulates L (.assign x a) (.assign x a) := by
  intro s t u run heq
  cases run
  exact ⟨_, .assign, pub_equiv_assign heq flow⟩

private theorem sim_seq {L : LabelMap} {a b a' b' : Command}
    (ha : Simulates L a a') (hb : Simulates L b b') : Simulates L (.seq a b) (.seq a' b') := by
  intro s t u run heq
  cases run with
  | seq ra rb =>
      obtain ⟨v, va, hv⟩ := ha ra heq
      obtain ⟨w, wb, hw⟩ := hb rb hv
      exact ⟨w, .seq va wb, hw⟩

private theorem sim_branch {L : LabelMap} {b : BExp} {a c a' c' : Command}
    (hl : label_of_bexp L b = .low) (ha : Simulates L a a') (hc : Simulates L c c') :
    Simulates L (.branch b a c) (.branch b a' c') := by
  intro s t u run heq
  have hb := noninterferent_bexp heq b hl
  cases run with
  | ifTrue guard ra =>
      obtain ⟨v, va, hv⟩ := ha ra heq
      exact ⟨v, .ifTrue (hb.symm.trans guard) va, hv⟩
  | ifFalse guard rc =>
      obtain ⟨v, vc, hv⟩ := hc rc heq
      exact ⟨v, .ifFalse (hb.symm.trans guard) vc, hv⟩

/-!
반복문에는 반복문의 평가에 대한 귀납법이 필요하다. `induction` 전술은 가정의 인덱스가 변수여야 하므로
`CEval (.loop b a) s u`에는 바로 쓸 수 없다. 그래서 임의의 명령 `k`와 등식 `k = .loop b a`로 보조정리를 서술한다. 그러면
이 등식이 반복문의 두 규칙을 제외한 모든 평가 규칙을 배제한다.
-/

private theorem sim_loop_run {L : LabelMap} {k : Command} {s u : State} (run : CEval k s u) :
    ∀ {b a a'}, k = .loop b a → label_of_bexp L b = .low → Simulates L a a' →
      ∀ {t}, pub_equiv L s t → ∃ v, CEval (.loop b a') t v ∧ pub_equiv L u v := by
  induction run with
  | skip | assign | seq | ifTrue | ifFalse =>
      intro b a a' hk
      cases hk
  | whileFalse guard =>
      intro b a a' hk
      cases hk
      intro hl _ t heq
      exact ⟨t, .whileFalse ((noninterferent_bexp heq _ hl).symm.trans guard), heq⟩
  | whileTrue guard body _ _ ih =>
      intro b a a' hk
      cases hk
      intro hl sim t heq
      obtain ⟨v, hv, heq'⟩ := sim body heq
      obtain ⟨w, hw, heq''⟩ := ih rfl hl sim heq'
      exact ⟨w, .whileTrue ((noninterferent_bexp heq _ hl).symm.trans guard) hv hw, heq''⟩

private theorem sim_loop {L : LabelMap} {b : BExp} {a a' : Command}
    (hl : label_of_bexp L b = .low) (ha : Simulates L a a') : Simulates L (.loop b a) (.loop b a') :=
  fun run heq => sim_loop_run run rfl hl ha heq

/-!
남은 두 보조정리는 비밀 코드에 관한 것이다. `secret_run`에 따라 비밀 코드는 제거해도, 곧 `.skip`으로 바꾸어도 된다.
반대로 `.skip`을 비밀 코드로 바꾸려면 그 코드가 항상 종료해야 한다. 그래서 이 보조정리는 `TSWellTyped`를 가정한다. 두
번째 보조정리는 아래의 역방향에서만 필요하다.
-/

private theorem sim_drop_secret {L : LabelMap} {c : Command} (wt : NIWellTyped L .high c) :
    Simulates L c .skip := by
  intro s t u run heq
  exact ⟨t, .skip, pub_equiv_trans (pub_equiv_sym (secret_run wt run)) heq⟩

private theorem sim_restore_secret {L : LabelMap} {c : Command} (wt : TSWellTyped L .high c) :
    Simulates L .skip c := by
  intro s t u run heq
  cases run
  obtain ⟨v, hv⟩ := ts_secret_run_terminating t wt
  exact ⟨v, hv, pub_equiv_trans heq (secret_run (ts_well_typed_ni_well_typed wt) hv)⟩

/-!
공개 부분의 정확성은 명령에 대한 귀납법으로 따라온다. 각 경우에 해당 라벨이 공개인지 묻는다. 공개이면 구문이 그대로
남으므로 위의 보조정리 가운데 하나를 쓴다. 공개가 아니면 구문이 제거되는데, 이 구문은 pc 라벨 `.high`에서 타입 규칙을
만족하므로 `sim_drop_secret`을 쓴다.
-/

private theorem sim_pub_slice {L : LabelMap} {c : Command} (wt : NIWellTyped L .low c) :
    Simulates L c (pub_slice L c) := by
  induction c with
  | skip => exact sim_skip _
  | assign x a =>
      cases wt with
      | assign flow =>
          cases hl : L x with
          | low =>
              simp [pub_slice, hl, can_flow]
              exact
                (sim_assign (L := L) (x := x) (a := a) (by simpa [join_public_l] using flow))
          | high =>
              have wt' : NIWellTyped L .high (.assign x a) :=
                .assign (by simp [join_secret_l, hl, can_flow])
              simp [pub_slice, hl, can_flow]
              intro s t u run heq
              exact sim_drop_secret wt' run heq
  | seq a c ha hc =>
      cases wt with
      | seq ta tc => exact sim_seq (ha ta) (hc tc)
  | branch b a c ha hc =>
      cases wt with
      | branch ta tc =>
          cases hl : label_of_bexp L b with
          | low =>
              simp [pub_slice, hl, can_flow]
              exact
                sim_branch hl (ha (by simpa [hl, join] using ta)) (hc (by simpa [hl, join] using tc))
          | high =>
              have wt' : NIWellTyped L .high (.branch b a c) :=
                .branch (by simpa [hl, join] using ta) (by simpa [hl, join] using tc)
              simp [pub_slice, hl, can_flow]
              intro s t u run heq
              exact sim_drop_secret wt' run heq
  | loop b c hc =>
      cases wt with
      | loop tc =>
          cases hl : label_of_bexp L b with
          | low =>
              simp [pub_slice, hl, can_flow]
              exact sim_loop hl (hc (by simpa [hl, join] using tc))
          | high =>
              have wt' : NIWellTyped L .high (.loop b c) := .loop (by simpa [hl, join] using tc)
              simp [pub_slice, hl, can_flow]
              intro s t u run heq
              exact sim_drop_secret wt' run heq

theorem pub_slice_fwd_correct {L : LabelMap} {c : Command} {s s' t : State}
    (wt : NIWellTyped L .low c) (run : CEval c s s') (heq : pub_equiv L s t) :
    ∃ t', CEval (pub_slice L c) t t' ∧ pub_equiv L s' t' :=
  sim_pub_slice wt run heq

/-!
`pub_slice_fwd_correct`가 임의의 공개 동치 상태 `t`에서 공개 부분을 실행하도록 허용한다는 데 이 정리의 보안상 의미가
있다. 비밀 변수에 대해서는 `t`가 `s`와 아무리 달라도 되므로, 비밀이 아예 없는 상태에서 실행해도 올바른 공개 출력을
계산한다. 이 덕분에 비밀을 전달받은 적이 없는 호스트에서도 공개 부분을 실행할 수 있다. 구체적으로는
`Noninterference`의 `split_state`로 비밀 변수를 모두 0으로 만들 수 있다. 이 연산이 공개 관점에서 동치를 보존한다는 것은
그 장의 `pub_equiv_split_state`에서 이미 증명했다.

#### 연습문제: 별 1개, 표준, 선택 (pub_slice_fwd_correct_split)

`pub_slice_fwd_correct`에 적절한 초기 상태를 대입해, 비밀 변수의 값을 모두 0으로 만든 상태에서 공개 부분을 실행해도
원래 프로그램과 같은 공개 출력을 계산한다는 것을 보여라. 뒤의 정리들이 이 결과를 사용하므로 파일에는 완성된 증명이
들어 있다. 먼저 증명을 가리고 직접 풀어 보자.
-/

theorem pub_slice_fwd_correct_split {L : LabelMap} {c : Command} {s s' : State}
    (wt : NIWellTyped L .low c) (run : CEval c s s') :
    ∃ t', CEval (pub_slice L c) (split_state s L .low) t' ∧ pub_equiv L s' t' :=
  pub_slice_fwd_correct wt run (pub_equiv_sym (pub_equiv_split_state L s))

/-!
### 타이핑 가설이 필요한 이유

`pub_slice_fwd_correct`의 `NIWellTyped` 가설은 생략할 수 없으며, 의미론적 비간섭성만 요구하는 더 약한 가설로 바꿀 수도
없다. 이 장의 처음에 본 `StaticIFC.secure_com2`, 곧 `if Y = 0 then X := Y else X := 0 end`는 비간섭성을
만족하지만(`StaticIFC.noninterference_secure_com2`), 비밀 조건 아래에서 공개 변수 `X`에 대입하므로 `NIWellTyped`는
아니다. 이 프로그램에서 공개 부분을 추출하면 비밀 조건이 붙은 조건문 전체가 사라진다.
-/

theorem pub_slice_secure_com2 : pub_slice LXP StaticIFC.secure_com2 = .skip := rfl

/-!
그 결과는 올바른 공개 부분이 아니다. `secure_com2`는 항상 `X = 0`인 상태에서 끝나지만(`secure_com2_leaves_X_eq_0`),
추출된 `.skip`은 `X`를 그대로 둔다. 따라서 `X = 1`인 상태에서 시작하면 두 최종 상태는 공개 관점에서 동치가 아니다.
-/

theorem pub_slice_secure_com2_incorrect :
    ¬ (∀ s s' t', CEval StaticIFC.secure_com2 s s' →
        CEval (pub_slice LXP StaticIFC.secure_com2) s t' → pub_equiv LXP s' t') := by
  intro h
  let s : State := update_state (fun _ => 0) "X" 1
  have hx : 0 = 1 := h s _ s (.ifTrue rfl .assign) .skip "X" LXPX
  contradiction

/-!
문제의 원인은 프로그램의 보안성이 아니다. `secure_com2`는 비간섭성을 만족하며 반복문이 없으므로 상태를 변환하는 함수로
볼 수 있다. 따라서 `Noninterference`에서 본 의미로는 분할도 가능하다. 문제는 단순한 _구문적_ 추출만으로 두 분기가
우연히 같은 공개 결과를 계산한다는 사실을 알아낼 수 없다는 데 있다. 그 사실을 안다면 `X := 0`만 공개 부분으로 삼아
비밀을 전혀 언급하지 않고도 올바른 공개 출력을 얻을 수 있다. 하지만 이런 의미론적 일치를 알아내는 일은 구문적 변환의
범위를 벗어난다. 그래서 `pub_slice`의 정확성은 이 예처럼 판별하기 어려운 프로그램을 보수적으로 거부하는 타입 시스템에
의존한다.

### 두 부분 합치기

두 부분을 합쳐 원래 동작을 복원할 수도 있다. 공개 부분의 최종 상태에서 공개 변수를 가져오고 원래 실행의 최종 상태에서
비밀 변수를 가져와 병합하면 원래 최종 상태가 정확히 복원된다. 분할이 안전할 뿐 아니라 실용적인 이유다. 이는
`splittable`의 정의에 나오는 등식 `f pi si = (pf pi, sf pi si)`를 프로그램 수준에서 나타낸 것이다. 공개 부분은 공개
입력만으로 최종 상태의 공개값을 계산한다. 공개 변수 값만 `s`와 같으면 어느 상태 `t`에서 실행해도 되므로 신뢰할 수 없는
호스트의 비밀 변수에 무관한 값이 들어 있어도 괜찮다. 비밀값은 원래 실행에서 가져온다. 아래 증명에서는 주어진 공개
부분의 실행과 `pub_slice_fwd_correct`가 구성한 실행을 연결하기 위해 Imp 평가의 결정성도 사용한다.
-/

theorem pub_slice_merge {L : LabelMap} {c : Command} {s s' t t' : State}
    (wt : NIWellTyped L .low c) (run : CEval c s s') (heq : pub_equiv L s t)
    (part : CEval (pub_slice L c) t t') : merge_states t' s' L = s' := by
  obtain ⟨v, hv, hpub⟩ := pub_slice_fwd_correct wt run heq
  have eq := ceval_deterministic hv part
  subst v
  exact merge_state_pub_equiv L s' t' (pub_equiv_sym hpub)

/-!
`t`에 비밀 변수를 모두 0으로 만든 상태를 대입하면 `Noninterference`의 `sme_com`에서 본 절차를 얻는다. 한 사본은 비밀값을
지운 상태에서 실행해 공개 결과를 취하고, 다른 사본은 전체 상태에서 실행해 비밀 결과를 취한 뒤 둘을 합친다. 여기서
달라지는 점은 첫 사본으로 프로그램 전체가 아닌 공개 부분만 실행한다는 것이다. 아래 정리는 SME의 투명성 정리
`somewhat_transparent_sme_com` 증명에서 핵심이 된 단계에 해당한다. 병합하면 원래 최종 상태가 정확히 복원된다.
-/

theorem pub_slice_split_merge {L : LabelMap} {c : Command} {s ss ps : State}
    (wt : NIWellTyped L .low c) (run : CEval c s ss)
    (part : CEval (pub_slice L c) (split_state s L .low) ps) : merge_states ps ss L = ss :=
  pub_slice_merge wt run (pub_equiv_sym (pub_equiv_split_state L s)) part

/-!
### 분할 실행

한 걸음 더 나아가 `sme_com`처럼 분할 실행을 초기 상태와 최종 상태 사이의 관계로 정의할 수 있다. `sme_com`과 다른 점은
비밀값을 0으로 만든 상태에서 `c` 대신 `pub_slice L c`를 실행한다는 것뿐이다.
-/

def partition_com (L : LabelMap) (c : Command) (s s' : State) :=
  ∃ ps ss, CEval (pub_slice L c) (split_state s L .low) ps ∧ CEval c s ss ∧
    merge_states ps ss L = s'

/-!
#### 연습문제: 별 2개, 표준, 선택 (noninterferent_com_partition)

보안을 _강제하는 기법_이라면 타입 검사를 통과한 프로그램에 한정하지 않고 모든 프로그램에 보안성을 보장해야 한다. 실제로
`partition_com L`은 안전하지 않은 프로그램을 포함한 _모든_ 프로그램 `c`에 대해 비간섭성을 만족하는 평가 관계다. 공개
부분은 비밀값을 지운 상태에서 공개 출력을 계산하므로 공개 관점에서 동치인 두 초기 상태는 정확히 같은 공개 출력을 낸다.
`Noninterference`의 `noninterferent_com_sme` 증명을 응용해 이 사실을 증명하라.
-/

theorem noninterferent_com_partition (L : LabelMap) (c : Command) :
    noninterferent_com_R (partition_com L) L c := by
  sorry

/-!
`NIWellTyped` 프로그램에서 분할 실행은 원래 프로그램과 동작이 정확히 일치하는 _완전히 투명한_ 보안 기법이다. 분할
실행은 원래 프로그램과 그 공개 부분을 각각 한 번씩 실행한 것이며, 앞의 정리들이 두 실행의 관계를 이미 보여 준다.
정방향으로는 원래 프로그램이 종료할 때마다 `pub_slice_fwd_correct_split`로 공개 부분의 실행을 얻는다. 역방향으로는
`pub_slice_split_merge`에 의해 병합 결과가 원래 실행의 최종 상태와 정확히 같다.

SME에서는 비간섭성만으로 역방향만 보장되고(`somewhat_transparent_sme_com`), 정방향에는 TSNI가
필요하다(`tsni_transparent_sme_com`). SME의 공개 사본은 프로그램 전체를 실행하므로 원래 실행이 종료해도 비밀값을 지운
상태에서는 발산할 수 있기 때문이다. `termination_leak`에서 `Y ≠ 0`일 때가 그 예다. 추출된 공개 부분도 발산할 수는 있지만
공개 조건의 반복문에서만 가능하므로 그 반복문은 비밀값을 지운 상태와 원래 상태에서 같은 방식으로 실행된다.
-/

/-- 공개 부분 실행과 원본 실행의 결과를 합치면 원본의 최종 상태를 복원한다. -/
theorem transparent_partition_com {L : LabelMap} {c : Command} (wt : NIWellTyped L .low c)
    (s s' : State) : CEval c s s' ↔ partition_com L c s s' := by
  constructor
  · intro run
    obtain ⟨ps, hp, heq⟩ := pub_slice_fwd_correct_split wt run
    exact ⟨ps, s', hp, run, merge_state_pub_equiv L s' ps (pub_equiv_sym heq)⟩
  · rintro ⟨ps, ss, hp, hs, rfl⟩
    rw [pub_slice_split_merge wt hs hp]
    exact hs

/-!
분할 실행은 원래 프로그램과 동작이 정확히 같으므로 원래 프로그램의 보안성도 물려받는다. 예를 들어 `TSWellTyped`인
프로그램은 일반 실행이 TSNI를 만족하므로(`ts_well_typed_tsni`) 분할 실행 역시 추가 증명 없이 TSNI를 만족한다. 임의의
프로그램에 대해 `partition_com`이 TSNI를 강제하는 것은 아니다. 분할 실행이 존재하려면 원래 프로그램이 종료해야 하는데,
안전하지 않은 프로그램에서는 종료 여부가 비밀에 의존할 수 있기 때문이다.
-/

theorem tsni_com_partition {L : LabelMap} {c : Command} (wt : TSWellTyped L .low c) :
    tsni_com_R (partition_com L) L c := by
  intro s t s' hr heq
  have ht := transparent_partition_com (ts_well_typed_ni_well_typed wt)
  obtain ⟨t', hrun, hpub⟩ := ts_well_typed_tsni wt s t s' ((ht s s').mpr hr) heq
  exact ⟨t', (ht t t').mp hrun, hpub⟩

/-!
### 공개 부분의 역방향 정확성

지금까지는 원래 실행이 함께 있을 때에만 공개 부분을 신뢰할 수 있었다. `partition_com` 실행에는 항상 원래 프로그램의
실행이 포함되며 지금까지의 모든 결과가 이 실행을 전제했다. `tsni_com_partition`도 `TSWellTyped`를 요구하는 이유가 원래
프로그램 자체의 TSNI를 보장하기 위해서였다. 그렇다면 공개 부분 _하나만_ 실행한 결과로 원래 프로그램의 동작을 알아낼 수
있을까? 가능하다면 공개 부분은 분할 실행의 올바른 _구성 요소_를 넘어, 공개 출력의 관점에서 원래 프로그램을 _대체_할 수
있다. 그러려면 `pub_slice_fwd_correct`의 역방향, 곧 공개 부분의 실행에서 원래 프로그램의 대응 실행을 구성하는 정리가
필요하다.

정방향과 마찬가지로 역방향에도 타이핑 가설이 필요하다. 그런데 지금까지의 정확성과 투명성에 충분했던
`NIWellTyped`만으로는 부족하다. 투명성 증명에서 유용했던 성질이 역방향에서는 걸림돌이 된다. 원래 프로그램이 종료하면
공개 부분도 종료하지만, 공개 부분은 비밀 조건에 들어 있는 반복문을 제거하므로 원래 프로그램이 종료하지 않아도 종료할 수
있다. 예를 들어 `termination_leak`의 공개 부분은 언제나 종료하는 `.skip`이지만 `termination_leak` 자체는 `Y = 0`일 때
무한히 반복한다. 따라서 정방향 컴파일러 정확성은 이 장의 다른 결과 대부분과 마찬가지로 종료 비민감 성질이다.

`TSWellTyped`인 프로그램에서는 상황이 달라진다. 비밀 조건 아래에서는 반복문이 허용되지 않고 그 구간의 코드는 언제나
종료한다(`ts_secret_run_terminating`). 이 성질 덕분에 공개 부분의 종료한 실행으로부터 원래 프로그램의 대응 실행도 구성할
수 있다. 앞의 용어로는 공개 부분도 프로그램을 시뮬레이션한다. 이번에도 명령에 대한 귀납법으로 증명하며
`sim_drop_secret` 자리에 `sim_restore_secret`을 쓴다. 반복문에서는 비밀인 경우가 아예 없다. `cases wt`에서
`hl : label_of_bexp L b = .low`를 얻으므로 반복문은 항상 남는다.
-/

private theorem sim_from_pub_slice {L : LabelMap} {c : Command} (wt : TSWellTyped L .low c) :
    Simulates L (pub_slice L c) c := by
  induction c with
  | skip => exact sim_skip _
  | assign x a =>
      cases wt with
      | assign flow =>
          cases hl : L x with
          | low =>
              simp [pub_slice, hl, can_flow]
              exact
                (sim_assign (L := L) (x := x) (a := a) (by simpa [join_public_l] using flow))
          | high =>
              have wt' : TSWellTyped L .high (.assign x a) :=
                .assign (by simp [join_secret_l, hl, can_flow])
              simp [pub_slice, hl, can_flow]
              intro s t u run heq
              exact sim_restore_secret wt' run heq
  | seq a c ha hc =>
      cases wt with
      | seq ta tc => exact sim_seq (ha ta) (hc tc)
  | branch b a c ha hc =>
      cases wt with
      | branch ta tc =>
          cases hl : label_of_bexp L b with
          | low =>
              simp [pub_slice, hl, can_flow]
              exact
                sim_branch hl (ha (by simpa [hl, join] using ta)) (hc (by simpa [hl, join] using tc))
          | high =>
              have wt' : TSWellTyped L .high (.branch b a c) :=
                .branch (by simpa [hl, join] using ta) (by simpa [hl, join] using tc)
              simp [pub_slice, hl, can_flow]
              intro s t u run heq
              exact sim_restore_secret wt' run heq
  | loop b c hc =>
      cases wt with
      | loop hl tc =>
          simp [pub_slice, hl, can_flow]
          exact sim_loop hl (hc tc)

/-!
다음 정리는 `TSWellTyped`인 프로그램에 대해 앞에서 예고한 역을 보인다. `s`와 공개 관점에서 동치인 상태 `t`에서 공개
부분의 실행이 종료하면, `s`에서 시작해 공개 부분의 최종 상태와 공개 관점에서 동치인 상태에 도달하는 원래 프로그램의
실행을 구성할 수 있다. 컴파일러의 용어로는 컴파일된 프로그램의 각 실행에 원래 프로그램의 실행이 대응하는 _역방향
컴파일러 정확성_이다. `SpecCT`에서는 다른 보안 관련 프로그램 변환의 역방향 정확성을 다룬다.
-/

theorem pub_slice_bwd_correct {L : LabelMap} {c : Command} {s t t' : State}
    (wt : TSWellTyped L .low c) (run : CEval (pub_slice L c) t t') (heq : pub_equiv L s t) :
    ∃ s', CEval c s s' ∧ pub_equiv L s' t' := by
  obtain ⟨s', hs, eq⟩ := sim_from_pub_slice wt run (pub_equiv_sym heq)
  exact ⟨s', hs, pub_equiv_sym eq⟩

/-!
`pub_slice_fwd_correct`와 그 역인 `pub_slice_bwd_correct`를 합치면 `TSWellTyped` 프로그램과 그 공개 부분 사이에
`Noninterference`의 TSNI 정의와 비슷한 관계가 성립한다. 어느 쪽을 택해도 그쪽의 종료한 실행마다 다른 쪽에 대응하는
실행이 존재하며, 두 최종 상태는 공개 관점에서 동치다.
-/

theorem pub_slice_tsni {L : LabelMap} {c : Command} {s t : State}
    (wt : TSWellTyped L .low c) (heq : pub_equiv L s t) :
    (∀ s', CEval c s s' → ∃ t', CEval (pub_slice L c) t t' ∧ pub_equiv L s' t') ∧
    (∀ t', CEval (pub_slice L c) t t' → ∃ s', CEval c s s' ∧ pub_equiv L s' t') :=
  ⟨fun _ hs => pub_slice_fwd_correct (ts_well_typed_ni_well_typed wt) hs heq,
   fun _ ht => pub_slice_bwd_correct wt ht heq⟩

/-!
#### 연습문제: 별 2개, 표준, 선택 (pub_slice_equiterminating)

특히 최종 상태 자체를 비교할 필요가 없다면 `TSWellTyped`인 프로그램과 그 공개 부분은 정확히 같은 공개 입력에서 종료한다.
위의 `pub_slice_tsni`에서 필요한 부분을 꺼내 이 결과를 유도하라. 파일에 완성된 증명이 이미 있으니 읽기 전에 직접 풀어
보자.
-/

theorem pub_slice_equiterminating {L : LabelMap} {c : Command} {s t : State}
    (wt : TSWellTyped L .low c) (heq : pub_equiv L s t) :
    (∃ u, CEval c s u) ↔ ∃ v, CEval (pub_slice L c) t v := by
  obtain ⟨forward, backward⟩ := pub_slice_tsni wt heq
  constructor
  · rintro ⟨u, hu⟩
    obtain ⟨v, hv, _⟩ := forward u hu
    exact ⟨v, hv⟩
  · rintro ⟨v, hv⟩
    obtain ⟨u, hu, _⟩ := backward v hv
    exact ⟨u, hu⟩

/-!
이 절의 결과를 정리하면 다음과 같다.

  - 안전하지 않은 프로그램까지 포함한 _모든_ 프로그램에 대해 분할 실행은 비간섭성을
    만족한다(`noninterferent_com_partition`). 분할이 보안을 강제하는 기법인 이유다.
  - `NIWellTyped` 프로그램의 공개 부분은 올바른 _구성 요소_다. `partition_com`처럼 원래 프로그램과 함께 실행해도 동작은
    달라지지 않는다(`transparent_partition_com`). 따라서 원래 프로그램이 `TSWellTyped`일 때의 TSNI처럼 원래 실행에 주어진
    보안 보장도 분할 실행이 그대로 물려받는다(`tsni_com_partition`).
  - `TSWellTyped`인 프로그램에서 공개 부분은 공개 출력의 관점에서 원래 프로그램을 올바르게 _대체_할 수도 있다. 종료
    여부가 같고 같은 공개 출력을 계산하므로(`pub_slice_tsni`) 공개 출력만 필요하다면 공개 부분을 단독으로 실행해도 된다.
-/

/-!
## 제어 흐름 보안

특히 암호 코드에서는 프로그램의 실행 시간 등을 통해 비밀이 유출되는 부채널 공격도 고려해야 한다. 다른 명령어 경로를
실행하면 걸리는 시간이 달라지기 쉽다. 게다가 대부분의 프로세서에는 명령어 캐시가 있어 캐시에 있는 명령어는 없는
명령어보다 빠르게 실행된다. 이런 타이밍 공격을 막기 위해 암호 코드는 보통 비밀값에 따른 분기 없이 작성한다.

이를 추상적으로 형식화하기 위해 프로그램이 택한 분기를 공격자가 관찰할 수 있다고 가정하는 _제어 흐름(CF) 보안_을
도입한다. PC 보안이라고도 한다([Molnar et al 2005], `Bib` 참고). 구체적으로는 Imp의 실행 의미론을 확장해 프로그램이
제어 흐름에서 내린 결정도 `List Bool`로 기록한다.

### 분기를 기록하는 실행 의미론

종이에는 `CFCEval c s s' bs`를 `s =[ c ]=> s', bs`로 적는다.

```
                   ---------------------                       (skip)
                   s =[ skip ]=> s, []

                     aeval s a = n
             ---------------------------------               (assign)
             s =[ x := a ]=> (x ↦ n; s), []

       s =[ c1 ]=> t, bs1    t =[ c2 ]=> u, bs2
       ----------------------------------------                 (seq)
            s =[ c1; c2 ]=> u, bs1 ++ bs2

         beval s b = true    s =[ c1 ]=> t, bs
     ----------------------------------------------          (ifTrue)
     s =[ if b then c1 else c2 end ]=> t, true :: bs

         beval s b = false    s =[ c2 ]=> t, bs
     -----------------------------------------------        (ifFalse)
     s =[ if b then c1 else c2 end ]=> t, false :: bs

   s =[ if b then (c; while b do c end) else skip end ]=> t, bs
   ------------------------------------------------------------ (loop)
             s =[ while b do c end ]=> t, bs
```

마지막 규칙에서는 while을 조건문으로 한 번 펼쳐 평가하는 방법을 쓴다. 그래서 반복 조건이 참인 경우와 거짓인 경우에
규칙을 따로 둘 필요가 없다.
-/

inductive CFCEval : Command → State → State → List Bool → Prop where
  | skip : CFCEval .skip s s []
  | assign : CFCEval (.assign x a) s (update_state s x (aeval s a)) []
  | seq : CFCEval a s t bs → CFCEval b t u bs' → CFCEval (.seq a b) s u (bs ++ bs')
  | ifTrue : beval s b = true → CFCEval a s t bs → CFCEval (.branch b a c) s t (true :: bs)
  | ifFalse : beval s b = false → CFCEval c s t bs → CFCEval (.branch b a c) s t (false :: bs)
  | loop : CFCEval (.branch b (.seq c (.loop b c)) .skip) s t bs → CFCEval (.loop b c) s t bs

/-!
기록한 분기를 잊으면 보통의 평가가 된다. `loop`의 경우에는 반복문을 펼치는 방법이 타당함을 보여야 한다. 펼친 반복문의
평가를 분해한 뒤 `CEval`의 두 반복문 규칙 가운데 하나를 쓴다.
-/

theorem cf_ceval_ceval {c : Command} {s s' : State} {bs : List Bool} (h : CFCEval c s s' bs) :
    CEval c s s' := by
  induction h with
  | skip => exact .skip
  | assign => exact .assign
  | seq _ _ ih₁ ih₂ => exact .seq ih₁ ih₂
  | ifTrue hb _ ih => exact .ifTrue hb ih
  | ifFalse hb _ ih => exact .ifFalse hb ih
  | loop _ ih =>
      cases ih with
      | ifTrue hb h =>
          cases h with
          | seq h₁ h₂ => exact .whileTrue hb h₁ h₂
      | ifFalse hb h =>
          cases h
          exact .whileFalse hb

/-!
### 제어 흐름 보안의 정의

관찰값을 기록하는 의미론을 사용해 제어 흐름(CF) 보안을 정의한다.
-/

def cf_secure (L : LabelMap) (c : Command) :=
  ∀ s t s' t' bs bs', pub_equiv L s t → CFCEval c s s' bs → CFCEval c t t' bs' → bs = bs'

/-!
CF 보안과 비간섭성은 대체로 서로 독립적인 성질이다. 비간섭성이 최종 상태 사이의 관계를 다룬다면 CF 보안은 프로그램이
택하는 분기가 비밀과 독립이어야 한다고 요구한다.

### 제어 흐름 보안의 증명

장의 시작에서 증명했듯 제한적 타이핑 관계 `CFWellTyped`는 비간섭성을 보장한다. 아래에서 보듯 CF 보안 역시 보장한다.
-/

theorem cf_well_typed_cf_secure {L : LabelMap} {c : Command} (wt : CFWellTyped L c) :
    cf_secure L c := by
  intro s t s' t' bs bs' heq hs ht
  induction hs generalizing t t' bs' with
  | skip | assign =>
      cases ht
      rfl
  | seq hs₁ _ ih₁ ih₂ =>
      cases wt with
      | seq h₁ h₂ =>
        cases ht with
        | seq ht₁ ht₂ =>
          -- 순차 합성의 경우에는 실제로 비간섭성을 이용한다.
          have heq₁ := cf_well_typed_noninterferent _ _ h₁ _ _ _ _ heq
            (cf_ceval_ceval hs₁) (cf_ceval_ceval ht₁)
          rw [ih₁ h₁ _ _ _ heq ht₁, ih₂ h₂ _ _ _ heq₁ ht₂]
  | ifTrue hb _ ih =>
      cases wt with
      | branch hl h₁ h₂ =>
        cases ht with
        | ifTrue _ ht => rw [ih h₁ _ _ _ heq ht]
        | ifFalse hb' _ =>
          rw [noninterferent_bexp heq _ hl, hb'] at hb
          contradiction
  | ifFalse hb _ ih =>
      cases wt with
      | branch hl h₁ h₂ =>
        cases ht with
        | ifFalse _ ht => rw [ih h₂ _ _ _ heq ht]
        | ifTrue hb' _ =>
          rw [noninterferent_bexp heq _ hl, hb'] at hb
          contradiction
  | loop _ ih =>
      cases wt with
      | loop hl hc =>
        cases ht with
        | loop ht => exact ih (.branch hl (.seq hc (.loop hl hc)) .skip) _ _ _ heq ht

/-!
이 증명은 앞에서 종료 여부의 일치를 증명할 때처럼 타이핑이 비간섭성을 보장한다는 사실에 의존한다. 이 사실 없이는 순차
합성에서 귀납을 진행할 수 없다. `loop`의 경우에도 간접적으로 필요하다. 관찰값을 기록하는 의미론에서는 반복문을 한 번
펼친 뒤 나머지 반복과 순차 합성하여 평가하기 때문이다.

제어 흐름 보안은 다음 `SpecCT` 장에서 암호 연산의 상수 시간 성질을 정의할 때 기초가 된다.

이 그림은 이 장의 타입 시스템들 사이에서 어떤 것이 더 강한 조건을 요구하는지, 각 시스템이 어떤 의미론적 보안 성질을
강제하는지를 보여 준다. 맨 위에는 그보다 더 강한 암호 연산의 상수 시간 성질이 있다. 다음 `SpecCT` 장에서 살펴본다.

```
     typing              |          semantic security
                         |        state          observations
  -----------------------+--------------------------------------
                         |
   CCTWellTyped  --------|-------------------->  cct_secure
        :                |                           :
        v                |                           v
   CFWellTyped  ---------|-------------------->  cf_secure
        |                |
        v                |
   TSWellTyped  ---------|------>  tsni_com
        |                |            |
        v                |            v
   NIWellTyped  ---------|------>  noninterferent_com
```

#### 연습문제: 별 4개, 표준 (cf_well_typed_ts_cf_secure)

제어 흐름 보안도 종료 여부까지 고려해 더 강하게 정의할 수 있다.
-/

def ts_cf_secure (L : LabelMap) (c : Command) :=
  ∀ s t s' bs, pub_equiv L s t → CFCEval c s s' bs → ∃ t', CFCEval c t t' bs

/-!
`CFWellTyped`가 `ts_cf_secure`도 보장한다는 것을 증명하라. 앞의 `CFCEval.loop` 규칙에서 반복문의 평가를 순차 합성과
조건문으로 바꾸었다는 점을 활용하면 `loop`의 경우도 쉽게 다룰 수 있다.
-/

theorem cf_well_typed_ts_cf_secure {L : LabelMap} {c : Command} :
    CFWellTyped L c → ts_cf_secure L c := by
  sorry

/-!
## 연습문제: 공개 출력 추가하기
-/

namespace WithOutput

/-!
#### 연습문제: 별 5개, 표준 (public_outputs)

지금까지 다룬 간단한 명령형 언어 Imp에는 출력 연산이 없다. 하지만 실제 프로그램에서는 외부에서 관찰할 수 있는 출력을
내보내야 할 때가 많다. 이 문제에서는 언어에 출력 명령을 추가하고 그런 프로그램이 만족해야 할 보안 성질을 하나 더
정의한다.

새 언어 `Com`은 `Command`의 생성자에 새 생성자 `output`을 더한 것이다.
-/

inductive Com where
  | skip
  | assign (x : String) (a : AExp)
  | seq (a b : Com)
  | branch (b : BExp) (t f : Com)
  | loop (b : BExp) (c : Com)
  | output (a : AExp)

/-!
명령을 평가할 때 출력도 명시적으로 기록하도록 의미론을 수정한다. 이전의 `CEval c s s'` 대신 아래의 관계
`OCEval c s s' os`를 사용한다. 여기서 `os`는 평가하는 동안 생성한 출력의 순서열이다.
-/

inductive OCEval : Com → State → State → List Nat → Prop where
  | skip : OCEval .skip s s []
  | assign : OCEval (.assign x a) s (update_state s x (aeval s a)) []
  | seq : OCEval a s t os → OCEval b t u os' → OCEval (.seq a b) s u (os ++ os')
  | ifTrue : beval s b = true → OCEval a s t os → OCEval (.branch b a c) s t os
  | ifFalse : beval s b = false → OCEval c s t os → OCEval (.branch b a c) s t os
  | whileFalse : beval s b = false → OCEval (.loop b c) s s []
  | whileTrue : beval s b = true → OCEval c s t os → OCEval (.loop b c) t u os' →
      OCEval (.loop b c) s u (os ++ os')
  | output : OCEval (.output a) s s [aeval s a]

/-!
기존 비간섭성 정의는 최종 상태만 비교하므로 외부에서 관찰할 수 있는 출력의 보안성까지 보장하지는 않는다. 아래의 두
프로그램 `output Y`와 `if Y = 0 then output 1 else skip end`는 출력으로 비밀을 유출하지만 기존 정의의 비간섭성은 여전히
만족한다.
-/

def noninterferent (L : LabelMap) (c : Com) :=
  ∀ s t s' t' os os', pub_equiv L s t → OCEval c s s' os → OCEval c t t' os' → pub_equiv L s' t'

def output_insecure_com1 : Com := .output (.var "Y")

theorem noninterferent_output_insecure_com1 : noninterferent LXP output_insecure_com1 := by
  intro s t u v os ps heq hs ht
  cases hs
  cases ht
  exact heq

def output_insecure_com2 : Com := .branch (.eq (.var "Y") (.num 0)) (.output (.num 1)) .skip

theorem noninterferent_output_insecure_com2 : noninterferent LXP output_insecure_com2 := by
  intro s t u v os ps heq hs ht
  cases hs <;> cases ht <;>
    repeat first | cases ‹OCEval (.output _) _ _ _› | cases ‹OCEval .skip _ _ _›
  all_goals exact heq

/-!
제어 흐름 보안에서 아이디어를 얻어 출력 보안 성질을 정의한다. 비간섭성처럼 최종 상태를 비교하는 대신 프로그램의 출력이
비밀과 독립이어야 한다고 요구한다.
-/

def output_secure (L : LabelMap) (c : Com) :=
  ∀ s t s' t' os os', pub_equiv L s t → OCEval c s s' os → OCEval c t t' os' → os = os'

/-!
이 성질은 출력이 비밀값에 의존하는 프로그램을 허용하지 않는다.
-/

theorem output_insecure_output_insecure_com1 : ¬ output_secure LXP output_insecure_com1 := by
  intro h
  let s : State := fun _ => 0
  let t : State := update_state s "Y" 1
  have heq : pub_equiv LXP s t := by
    intro x hx
    rw [LXP_public x hx]
    rfl
  have hos : [0] = [1] := h s t s t _ _ heq .output .output
  contradiction

theorem output_insecure_output_insecure_com2 : ¬ output_secure LXP output_insecure_com2 := by
  intro h
  let s : State := fun _ => 0
  let t : State := update_state s "Y" 1
  have heq : pub_equiv LXP s t := by
    intro x hx
    rw [LXP_public x hx]
    rfl
  have hos : [1] = [] := h s t s t _ _ heq (.ifTrue rfl .output) (.ifFalse rfl .skip)
  contradiction

/-!
다음 문제들에서는 비간섭성과 출력 보안을 모두 강제하는 타입 시스템을 정의한다. 이어 타입 검사기를 작성해 그 시스템에
대한 건전성과 완전성을 증명한다. 마지막으로 작성한 타입 시스템이 실제로 비간섭성과 출력 보안을 모두 보장한다는 것을
증명한다.

먼저 `ONIWellTyped`에 출력을 위한 타이핑 규칙을 추가하라. 이미 있는 규칙은 `NIWellTyped`의 규칙과 같다. 새 규칙이 없는
동안에는 `.output`이 들어 있는 프로그램은 타입 규칙을 만족할 수 없으므로 아래의 정리들에 아직 의미 있는 내용이 없다.
-/

inductive ONIWellTyped (L : LabelMap) : Label → Com → Prop where
  | skip : ONIWellTyped L pc .skip
  | assign : can_flow (join pc (label_of_aexp L a)) (L x) = true → ONIWellTyped L pc (.assign x a)
  | seq : ONIWellTyped L pc a → ONIWellTyped L pc b → ONIWellTyped L pc (.seq a b)
  | branch : ONIWellTyped L (join pc (label_of_bexp L b)) t →
      ONIWellTyped L (join pc (label_of_bexp L b)) f → ONIWellTyped L pc (.branch b t f)
  | loop : ONIWellTyped L (join pc (label_of_bexp L b)) c → ONIWellTyped L pc (.loop b c)
  -- 연습문제: 여기에 출력을 위한 새 타이핑 규칙을 추가하라.

/-!
이어서 타입 검사기의 `.output` 경우에 있는 `sorry`를 직접 작성한 코드로 바꾸고, 검사기의 건전성과 완전성을 증명하라.
-/

def oni_type_checker (L : LabelMap) (pc : Label) : Com → Bool
  | .skip => true
  | .assign x a => can_flow (join pc (label_of_aexp L a)) (L x)
  | .seq a b => oni_type_checker L pc a && oni_type_checker L pc b
  | .branch b t f =>
      let pc' := join pc (label_of_bexp L b)
      oni_type_checker L pc' t && oni_type_checker L pc' f
  | .loop b c => oni_type_checker L (join pc (label_of_bexp L b)) c
  | .output _ => sorry

theorem oni_type_checker_sound {L : LabelMap} {pc : Label} {c : Com} :
    oni_type_checker L pc c = true → ONIWellTyped L pc c := by
  sorry

/-!
이번에는 완전성을 부정형으로 서술한다. 검사기가 `false`를 내면 그 명령은 타입 규칙을 만족하지 않는다. 안전하지 않은 두
프로그램을 거부할 때 필요한 형태다.
-/

theorem oni_type_checker_complete {L : LabelMap} {pc : Label} {c : Com} :
    oni_type_checker L pc c = false → ¬ ONIWellTyped L pc c := by
  sorry

theorem not_ni_wt_output1 : ¬ ONIWellTyped LXP .low output_insecure_com1 := by
  sorry

theorem not_ni_wt_output2 : ¬ ONIWellTyped LXP .low output_insecure_com2 := by
  sorry

/-!
비간섭성 증명의 구조는 `NIWellTyped`에서와 같다. 비밀 pc 라벨에서 실행하는 코드에 관한 두 보조정리도 그대로 옮겨 온다.
출력은 상태를 바꾸지 않으므로 어떤 타이핑 규칙을 추가하든 `secret_run`에서 출력의 경우는 `.skip`만큼 간단하다.
-/

theorem secret_run {L : LabelMap} {c : Com} {s t : State} {os : List Nat}
    (wt : ONIWellTyped L .high c) (run : OCEval c s t os) : pub_equiv L s t := by
  induction run with
  | skip | whileFalse | output => exact pub_equiv_refl _ _
  | assign =>
      cases wt with
      | assign flow =>
          -- 타입 시스템이 공개 변수에 대입하는 것을 막는다.
          apply pub_equiv_update_secret_r (pub_equiv_refl _ _)
          exact can_flow_secret_l (by simpa [join_secret_l] using flow)
  | seq _ _ ha hb =>
      cases wt with
      | seq ta tb => exact pub_equiv_trans (ha ta) (hb tb)
  | ifTrue _ _ h =>
      cases wt with
      | branch ta _ => exact h (by simpa [join_secret_l] using ta)
  | ifFalse _ _ h =>
      cases wt with
      | branch _ tb => exact h (by simpa [join_secret_l] using tb)
  | whileTrue _ _ _ ha hb =>
      have tail := hb wt
      cases wt with
      | loop tc => exact pub_equiv_trans (ha (by simpa [join_secret_l] using tc)) tail

theorem different_code {L : LabelMap} {a b : Com} {s t u v : State} {os ps : List Nat}
    (ta : ONIWellTyped L .high a) (tb : ONIWellTyped L .high b) (heq : pub_equiv L s t)
    (ha : OCEval a s u os) (hb : OCEval b t v ps) : pub_equiv L u v :=
  pub_equiv_trans (pub_equiv_sym (secret_run ta ha)) (pub_equiv_trans heq (secret_run tb hb))

theorem oni_well_typed_noninterferent {L : LabelMap} {pc : Label} {c : Com} :
    ONIWellTyped L pc c → noninterferent L c := by
  sorry

/-!
출력 보안을 증명할 때는 `different_code`와 비슷하되 출력에 관한 정리를 사용할 수 있다. 이 정리는 비밀 pc 라벨에서
실행하는 코드가 출력을 전혀 내지 않는다는 사실에서 따라오며, 그 사실은 직접 증명해야 한다. 증명을 마치기 전까지는
`different_code_no_output`도 `sorry`에 의존한다.
-/

theorem secret_run_no_output {L : LabelMap} {c : Com} {s t : State} {os : List Nat} :
    ONIWellTyped L .high c → OCEval c s t os → os = [] := by
  sorry

theorem different_code_no_output {L : LabelMap} {a b : Com} {s t u v : State} {os ps : List Nat}
    (ta : ONIWellTyped L .high a) (tb : ONIWellTyped L .high b) (_ : pub_equiv L s t)
    (ha : OCEval a s u os) (hb : OCEval b t v ps) : os = ps := by
  rw [secret_run_no_output ta ha, secret_run_no_output tb hb]

theorem oni_well_typed_output_secure {L : LabelMap} {pc : Label} {c : Com} :
    ONIWellTyped L pc c → output_secure L c := by
  sorry

end WithOutput

end SoftwareFoundation.SECF
