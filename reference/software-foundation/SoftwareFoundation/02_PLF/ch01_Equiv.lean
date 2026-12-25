import SoftwareFoundation.«02_PLF».Support.LF.CustomTactics
import SoftwareFoundation.«02_PLF».Support.LF.Typeclasses
import SoftwareFoundation.«02_PLF».Support.HL.Imp

import SoftwareFoundation.«02_PLF».Support.SFLCompat

/-!
# Equiv: 프로그램 동치

이 장의 Lean 본문과 코드는 *Software Foundations in Lean* 학생판(원본 리비전 480044d, Apache-2.0)을 바탕으로 고친 것이다.
라이선스는 `Support/LICENSE`와 `Support/NOTICE`에 있다.
-/

open scoped HasEval MyGetElem Com

/-!
이 장에서는 Imp의 식과 명령이 같은 동작을 한다는 것, 즉 동작 동치의 의미를 정의한다.

그 쓰임을 살펴보기 위해 상수 접기와 같은 프로그램 변환이 동작을 보존함을 검증한다. 두 프로그램이
동치가 아님을 보이는 방법도 함께 살펴본다. 마지막으로 Imp에 비결정성을 도입하면 동치가 무엇을
뜻하는지 자세히 알아본다.

### 연습문제 풀이 요령

- 이 장의 Lean 연습문제는 대부분 앞서 보여 준 증명과 비슷하다. 문제를 풀기 전에 비형식적인 설명과
  Lean 증명을 모두 한 단계씩 따라가며 이해해 두면 수고를 많이 덜 수 있다.
- 이제 Lean 증명은 되는 대로 전술을 바꾸어 가며 시도하는 것만으로는 완성하기 어려울 만큼 복잡하다.
  먼저 왜 성질이 참이며 어떻게 증명할지 생각해야 한다. 형식 증명에 들어가기 전에 적어도 종이에
  비형식 증명의 개요를 써 보고, 그 개요로 스스로 납득할 수 있는지 확인하자. 친구에게 정리가 왜 참인지
  설명해 설득한 뒤 그 설명을 형식화해 보는 방법도 있다.
- 자동화를 활용하자. 이 장에서는 모든 경우를 하나씩 적으면 증명이 상당히 길어진다.

## 동작 동치

Slang 장(`Support/TS/Slang.lean`)에서는 `optimize0plus`라는 단순한 프로그램 변환의 정확성을 살펴보았다. 당시 언어는 변수가
없는 산술식만으로 이루어져 있어 정확성의 뜻도 간단했다. 식을 변환한 뒤 평가한 수가 변환하기 전과
언제나 같으면 된다.

대입을 비롯해 Imp 언어 전체에서 프로그램 변환의 정확성을 다루려면 실행 중에 변하는 상태를 고려해야
한다. 이를 위해 *동작 동치*라는 개념을 도입한다.

예를 들면 다음과 같다.

- `X + 2`와 `1 + X + 1`은 동작 동치다.
- `X - X`와 `0`은 동작 동치다.
- `(X - 1) + 1`과 `X`는 동작 동치가 *아니다*.

### 정의

변수를 포함하는 `Aexp`와 `Bexp`에서는 정의가 분명하다. 두 `Aexp` 또는 두 `Bexp`가 모든 상태에서 같은
값으로 평가되면 두 식은 동작 동치다.

타입 클래스 `Equiv`의 인스턴스로 동작 동치의 의미를 정의하고 기호 `≃`로 표기한다. 에디터에서는
`\simeq`로 입력한다.
-/

class Equiv (α : Type) where
  equiv : α → α → Prop

infix:70 " ≃ " => Equiv.equiv

instance : Equiv Aexp where
  equiv := fun a₁ a₂ =>
    ∀ (st : State), Aexp.eval st a₁ = Aexp.eval st a₂

instance : Equiv Bexp where
  equiv := fun b₁ b₂ =>
    ∀ (st : State), Bexp.eval st b₁ = Bexp.eval st b₂

@[simp]
theorem Aexp.equiv_def {a₁ a₂ : Aexp} :
    a₁ ≃ a₂ ↔ ∀ (st : State), a₁.eval st = a₂.eval st := by rfl

@[simp]
theorem Bexp.equiv_def {b₁ b₂ : Bexp} :
    b₁ ≃ b₂ ↔ ∀ (st : State), b₁.eval st = b₂.eval st := by rfl

/-!
다음은 산술식과 불리언 식의 간단한 동치 예다.
-/

example : aexp { X - X } ≃ aexp { 0 } := by simp

example : bexp { X - X = 0 } ≃ bexp { true } := by simp

/-!
명령에서는 종료 여부도 고려해야 한다. “같은 초기 상태에서 시작하면 같은 최종 상태에 도달한다”는
말만으로는 충분하지 않다. 어떤 명령은 특정 상태에서 시작하면 끝없이 실행되어 최종 상태에 도달하지
않기 때문이다.

두 명령이 동작 동치라는 말은 같은 상태에서 시작하면 둘 다 발산해 어떤 최종 상태에도 도달하지 않거나,
둘 다 같은 최종 상태에서 종료한다는 뜻이다. 짧게 쓰면 “첫 번째가 어떤 상태에서 종료하면 두 번째도 그
상태에서 종료하며, 그 역도 성립한다”이다.
-/

instance : Equiv Com where
  equiv := fun c₁ c₂ =>
    ∀ {st st' : State},
    (st =[ c₁ ]=> st') ↔ st =[ c₂ ]=> st'

@[simp]
theorem Com.equiv_def {c₁ c₂ : Com} : c₁ ≃ c₂ ↔
    ∀ {st st' : State},
      (st =[ c₁ ]=> st') ↔ (st =[ c₂ ]=> st') := by rfl

/-!
*퀴즈*

이 두 프로그램은 동치일까?

    X := 1;
    Y := 2

그리고

    Y := 2;
    X := 1

(A) 그렇다 (B) 아니다 (C) 모르겠다

*퀴즈*

다음 두 프로그램은 어떨까?

    X := 1;
    Y := 2

그리고

    X := 2;
    Y := 1

(A) 그렇다 (B) 아니다 (C) 모르겠다

*퀴즈*

다음 두 프로그램은 어떨까?

    while (1 ≤ X) {
      X := X + 1
    }

그리고

    while (2 ≤ X) {
      X := X + 1
    }

(A) 그렇다 (B) 아니다 (C) 모르겠다

*퀴즈*

이 둘은 어떨까?

    while (true) {
      while (false) { X := X + 1 }
    }

그리고

    while (false) {
      while (true) { X := X + 1 }
    }

(A) 그렇다 (B) 아니다 (C) 모르겠다

### 간단한 예
-/

namespace Com

/-!
명령의 동치를 보여 주는 첫 예로 `skip`이 들어간 간단한 동치를 살펴보자.
-/

theorem skip_left {c : Com} : imp { skip; c } ≃ c := by
  rw [equiv_def]
  intro st st''
  constructor
  · intro h
    inversion h with
    | seq st' h1 h2 =>
      inversion h1
      exact h2
  · intro h
    exact EvalR.seq EvalR.skip h

/-!
#### 연습문제: 별 2개, 표준 (skip_right)

어떤 명령 *뒤에* `skip`을 덧붙여도 원래 프로그램과 동치임을 증명하라.
-/

theorem skip_right {c : Com} : imp { c; skip } ≃ c := by
  sorry

/-!
비슷한 방식으로 `if` 명령을 최적화하는 간단한 동치도 얻을 수 있다.
-/

theorem if_true_simple {c₁ c₂ : Com} :
    imp {if (true) {c₁} else {c₂}} ≃ c₁ := by
  rw [equiv_def]
  intro st st'
  constructor
  · intro h
    inversion h with
    | ifTrue hb hc => exact hc
    | ifFalse hb hc => simp at hb
  · intro h
    apply EvalR.ifTrue _ h
    simp

/-!
개발자가 조건 자리에 문자 그대로 `true`를 써서 조건문을 만드는 일은 드물다. 적어도 사람이 직접
그렇게 쓰지는 않지만 컴파일러나 매크로 전처리기는 내부적으로 이런 코드를 흔히 만든다. 한편 사람이 쓴
조건식도 `true`와 동치일 수 있다.

*정리*: `b`가 `true`와 동치이면 `if (b) {c₁} else {c₂}`는 `c₁`과 동치다.

*증명*:

- (`→`) 모든 `st`와 `st'`에 대해 `st =[ if (b) {c₁} else {c₂} ]=> st'`이면
  `st =[ c₁ ]=> st'`임을 보인다.

  `st =[ if (b) {c₁} else {c₂} ]=> st'`를 유도할 때 마지막으로 쓸 수 있는 규칙은
  `Com.EvalR.ifTrue`와 `Com.EvalR.ifFalse`뿐이다. 두 경우를 나누어 보자.

  - `st =[ if (b) {c₁} else {c₂} ]=> st'`의 마지막 규칙이 `Com.EvalR.ifTrue`라고 하자. 그러면
    `Com.EvalR.ifTrue`의 전제에서 바로 `st =[ c₁ ]=> st'`를 얻는다. 이것이 보이려던 결론이다.
  - 이제 `st =[ if (b) {c₁} else {c₂} ]=> st'`의 마지막 규칙이 `Com.EvalR.ifFalse`라고 하자.
    그러면 `b.eval st = false`이고 `st =[ c₂ ]=> st'`다.

    `b`가 `true`와 동치이므로 모든 `st`에서 `b.eval st = (bexp {true}).eval st`이다.
    `(bexp {true}).eval st = true`이므로 `b.eval st = true`가 된다. 그런데 `Com.EvalR.ifFalse`의
    전제는 `b.eval st = false`이므로 모순이다. 따라서 마지막 규칙은 `Com.EvalR.ifFalse`일 수 없다.

- (`←`) 모든 `st`와 `st'`에 대해 `st =[ c₁ ]=> st'`이면
  `st =[ if (b) {c₁} else {c₂} ]=> st'`임을 보인다.

  `b`가 `true`와 동치이므로 `b.eval st = (bexp {true}).eval st = true`다. 여기에 가정
  `st =[ c₁ ]=> st'`를 결합하고 `Com.EvalR.ifTrue`를 적용하면
  `st =[ if (b) {c₁} else {c₂} ]=> st'`를 얻는다.

이를 형식적으로 증명하면 다음과 같다.
-/

theorem if_true {b : Bexp} {c₁ c₂ : Com} (hb : bexp {true} ≃ b ) :
    imp {if (b) {c₁} else {c₂}} ≃ c₁ := by
  rw [equiv_def]
  intro st st'
  constructor
  · intro h
    inversion h <;> simp_all
  · intro h
    apply EvalR.ifTrue _ h
    simp_all

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (if_false)
-/

theorem if_false {b : Bexp} {c₁ c₂ : Com} (hb : bexp {false} ≃ b) :
    imp {if (b) {c₁} else {c₂}} ≃ c₂ := by
  sorry

/-!
#### 연습문제: 별 3개, 표준 (swap_if_branches)

`if`의 조건을 부정하면서 두 분기를 서로 바꾸면 원래 명령과 동치임을 보여라.
-/

theorem swap_if_branches {b : Bexp} {c₁ c₂ : Com} :
    imp {if (b) {c₁} else {c₂}} ≃
    imp {if (¬ b) {c₂} else {c₁}} := by
  sorry

/-!
`while` 루프에도 비슷한 정리 두 개가 성립한다. 반복 조건이 `false`와 동치인 루프는 `skip`과 동치다.
조건이 `true`와 동치인 루프는 `while (true) {skip}`와 동치이며, 종료하지 않는 다른 어떤 프로그램과도
동치다.

첫 번째 사실은 쉽게 증명할 수 있다.
-/

theorem while_false {b : Bexp} {c : Com} (hb : b ≃ bexp {false}) :
    imp {while (b) {c}} ≃ imp {skip} := by
  rw [equiv_def]
  intro st st''
  constructor
  · intro h
    inversion h with
    | whileFalse => exact EvalR.skip
    | whileTrue st' hb' hc hloop =>
      simp_all
  · intro h
    inversion h
    apply EvalR.whileFalse
    simp_all

/-!
#### 연습문제: 별 2개, 심화, 선택 (while_false_informal)

`while_false`의 증명을 자연어로 써 보라.
-/

/-!
두 번째 사실을 증명하려면 먼저 반복 조건이 `true`와 동치인 `while` 루프는 결코 종료하지 않는다는
보조정리가 필요하다.

*보조정리*: `b`가 `true`와 동치라면 `st =[ while (b) {c} ]=> st'`는 성립할 수 없다.

*증명*: `st =[ while (b) {c} ]=> st'`라고 가정하자. `st =[ while (b) {c} ]=> st'`의 유도에 대한
귀납법으로 모순을 보인다. 살펴볼 경우는 `Com.EvalR.whileFalse`와 `Com.EvalR.whileTrue`뿐이다. 다른
경우는 명령의 형태부터 모순된다.

- `Com.EvalR.whileFalse`로 `st =[ while (b) {c} ]=> st'`를 유도했다고 하자. 그러면 전제에 따라
  `b.eval st = false`다. 이는 `b`가 `true`와 동치라는 가정에 어긋난다.
- `Com.EvalR.whileTrue`로 `st =[ while (b) {c} ]=> st'`를 유도했다면 다음이 성립한다.
  1. `b.eval st = true`다.
  2. 어떤 `st₀`에 대해 `st =[ c ]=> st₀`이고 `st₀ =[ while (b) {c} ]=> st'`다.
  3. 귀납 가정에 따르면 `st₀ =[ while (b) {c} ]=> st'`에서 모순이 따른다.

  2와 3으로부터 모순을 얻는다.
-/

theorem while_true_nonterm {b : Bexp} {c : Com} {st st' : State}
    (hb : b ≃ bexp {true}) :
    ¬ st =[ while (b) {c} ]=> st' := by
  intro contra
  generalize heq : (imp {while (b) {c}}) = com at contra
  induction contra with
  | whileFalse hb' =>
    injection heq with hbeq hceq
    subst hbeq
    -- `hb`와 `hb'`는 서로 모순된다
    simp_all
  | whileTrue hb' hc' hwhile ih1 ih2 =>
    exact ih2 heq
  | skip | asgn | seq | ifTrue | ifFalse =>
    -- `heq`는 서로 다른 명령이 같다고 말한다.
    contradiction

/-!
#### 연습문제: 별 2개, 표준, 선택 (while_true_nonterm_informal)

`while_true_nonterm` 보조정리의 뜻을 말로 풀어 설명하라.
-/

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (while_true)

다음 정리를 증명하라. *힌트*: `while_true_nonterm`을 이용하라.
-/

theorem while_true {b : Bexp} {c : Com} (hb : b ≃ bexp {true}) :
    imp {while (b) {c}} ≃ imp {while (true) {skip}} := by
  sorry

/-!
`while` 명령에는 더 흥미로운 성질도 있다. 본문을 몇 번이든 미리 펼쳐 써도 프로그램의 의미가 달라지지
않는다.

실제 컴파일러에서도 루프 펼치기는 중요한 프로그램 변환이므로, 그 정확성은 이론적인 관심사에 그치지
않는다.
-/

theorem loop_unrolling {b : Bexp} {c : Com} :
    imp { while (b) {c} } ≃
    imp {
      if (b) {c} else {skip};
      while (b) {c}
    } := by
  rw [equiv_def]
  intro st st'
  constructor
  · intro h
    inversion h with
    | whileFalse hb =>
      apply EvalR.seq (st' := st)
      · exact EvalR.ifFalse hb EvalR.skip
      · exact EvalR.whileFalse hb
    | whileTrue stmid hb hc hloop =>
      apply EvalR.seq _ hloop
      exact EvalR.ifTrue hb hc
  · intro h
    inversion h with
    | seq stmid h1 h2 =>
      inversion h1 with
      | ifTrue hb hc =>
        exact EvalR.whileTrue hb hc h2
      | ifFalse hb hc =>
        inversion hc
        exact h2

/-!
#### 연습문제: 별 2개, 표준, 선택 (seq_assoc)
-/

theorem seq_assoc {c₁ c₂ c₃ : Com} :
  imp {~(imp {c₁; c₂}); c₃} ≃ imp {c₁; c₂; c₃} := by
    sorry

/-!
대입이 포함된 프로그램의 성질을 증명할 때는 상태의 같음을 외연적으로 다룬다는 점이 유용하다. 예를
들어 `x →ₜ m[x] ; m`과 `m`은 모든 키에서 같은 값을 돌려주므로 같은 맵이다.
-/

theorem identity_assignment {x : Ident} :
    imp { x := ~(.id x) } ≃ imp { skip } := by
  rw [equiv_def]
  intro st st'
  constructor
  · intro h
    inversion h with
    | asgn n h =>
      subst h
      simp only [Aexp.eval_id, TotalMap.update_same]
      exact Com.EvalR.skip
  · intro h
    inversion h
    have h' : st =[ x := ~(.id x) ]=> x →ₜ st[x] ; st := by
      apply Com.EvalR.asgn
      simp
    simp_all [TotalMap.update_same]

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (assign_equiv)
-/

theorem assign_equiv {x : Ident} {a : Aexp} (ha : .id x ≃ a) :
    imp { skip } ≃ imp { x := a } := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (equiv_classes)

다음 프로그램 중 Imp에서 동치인 것끼리 묶어라. 답은 리스트의 리스트로 쓰고, 각 하위 리스트에는 서로
동치인 프로그램을 넣는다. 예를 들어 (a)부터 (h)까지가 서로 동치이고 (i)만 이들과 동치가 아니라고
생각한다면 다음처럼 적는다.

    [ [progA, progB, progC, progD, progE, progF, progG, progH], [progI] ]

아래 `equiv_classes`의 정의에 답을 써라.
-/

def progA : Com :=
  imp {
    while (X > 0) {
       X := X + 1
    }
  }

def progB : Com :=
  imp {
    if (X = 0) {
       X := X + 1;
       Y := 1
     } else {
       Y := 0
     };
     X := X - Y;
     Y := 0
  }

def progC : Com :=
  imp { skip }

def progD : Com :=
  imp {
    while (X ≠ 0) {
       X := (X * Y) + 1
    }
  }

def progE : Com :=
  imp { Y := 0 }

def progF : Com :=
  imp {
    Y := X + 1;
    while (X ≠ Y) {
      Y := X + 1
    }
  }

def progG : Com :=
  imp {
    while (true) {
      skip
    }
  }

def progH : Com :=
  imp {
    while (X ≠ X) {
      X := X + 1
    }
  }

def progI : Com :=
  imp {
    while (X ≠ Y) {
      X := Y + 1
    }
  }

def equiv_classes : List (List Com) := sorry

/-!
## 동작 동치의 성질

이제 프로그램 동치의 기본 성질을 살펴보자.

### 동작 동치는 동치 관계다

우선 `Aexp`, `Bexp`, `Com`에 정의한 동치가 실제로 동치 관계인지 확인하자. 즉 반사성, 대칭성,
추이성을 확인하면 된다. 세 성질 모두 쉽게 증명할 수 있다.

각 반사성 보조정리에 `@[refl]`을 붙이면 `rfl`이 `c = c`를 닫듯이 `c ≃ c`도 바로 닫을 수 있다.
마찬가지로 대칭성 보조정리에 `@[symm]`을 붙이면 `symm`이 `=`에서처럼 `≃`로 쓴 목표나 가설의 양변을
바꾼다.
-/

end Com

@[refl]
theorem Aexp.equiv_refl (a : Aexp) : a ≃ a := by simp_all
@[symm]
theorem Aexp.equiv_symm {a₁ a₂ : Aexp} (h : a₁ ≃ a₂) :
    a₂ ≃ a₁ := by simp_all
theorem Aexp.equiv_trans {a₁ a₂ a₃ : Aexp} (h₁ : a₁ ≃ a₂)
    (h₂ : a₂ ≃ a₃) : a₁ ≃ a₃ := by simp_all

@[refl]
theorem Bexp.equiv_refl {b : Bexp} : b ≃ b := by simp_all
@[symm]
theorem Bexp.equiv_symm {b₁ b₂ : Bexp} (h : b₁ ≃ b₂) :
    b₂ ≃ b₁ := by simp_all
theorem Bexp.equiv_trans {b₁ b₂ b₃ : Bexp} (h₁ : b₁ ≃ b₂)
    (h₂ : b₂ ≃ b₃) : b₁ ≃ b₃ := by simp_all

@[refl]
theorem Com.equiv_refl {c : Com} : c ≃ c := by simp_all
@[symm]
theorem Com.equiv_symm {c₁ c₂ : Com} (h : c₁ ≃ c₂) :
    c₂ ≃ c₁ := by simp_all
theorem Com.equiv_trans {c₁ c₂ c₃ : Com} (h₁ : c₁ ≃ c₂)
    (h₂ : c₂ ≃ c₃) : c₁ ≃ c₃ := by simp_all

/-!
Lean 표준 라이브러리에는 동치 관계를 나타내는 `Equivalence`가 정의되어 있다. 어떤 관계가
`Equivalence`임을 보이려면 앞의 세 성질에 대한 증명만 주면 된다.
-/

theorem Com.equiv_equivalence : Equivalence (Equiv.equiv (α := Com)) where
  refl := @Com.equiv_refl
  symm := Com.equiv_symm
  trans := Com.equiv_trans

/-!
### 동작 동치는 합동 관계다

덜 분명하지만 동작 동치는 *합동 관계*이기도 하다. 두 부분 프로그램이 동치이면 이들을 같은
자리에 넣어 만든 더 큰 프로그램도 동치다.

             a ≃ a'
      --------------------
      (x := a) ≃ (x := a')

            c₁ ≃ c₁'
            c₂ ≃ c₂'
      --------------------
      (c₁; c₂) ≃ (c₁'; c₂')

다른 형태의 명령에도 같은 방식으로 적용할 수 있다.

여기서 추론 규칙 표기는 성립하는 함의를 읽기 쉽게 나타내기 위해 썼다. 귀납적 정의를 새로 도입한 것은
아니다. 이 함의들은 아래에서 증명한다.

다음 절의 `Com.foldConstants_sound` 증명에서 합동성이 왜 중요한지 볼 수 있다. 큰 프로그램의 작은
부분을 그와 동치인 코드로 교체하면, 바뀌지 않은 부분을 다시 증명할 필요 *없이* 전체 프로그램의
동치를 알 수 있다. 작은 변경을 검증하는 데 드는 수고는 전체 프로그램의 크기가 아니라 변경한 부분의
크기에 비례한다.
-/

theorem Com.congruence_asgn {x : Ident} {a a' : Aexp} (ha : a ≃ a') :
    imp {x := a} ≃ imp {x := a'} := by
  rw [equiv_def]
  intro st st'
  constructor <;>
  · intro h
    inversion h with
    | asgn n h =>
      subst h
      apply Com.EvalR.asgn
      simp_all

/-!
루프의 합동성을 보일 때는 귀납법이 필요해 증명이 조금 더 흥미롭다.

*정리*: 동치 관계는 `while`에 대해 합동이다. 즉 `b`가 `b'`와 동치이고 `c`가 `c'`와 동치이면
`while (b) {c}`는 `while (b') {c'}`와 동치다.

*증명*: `b`와 `b'`가 동치이고 `c`와 `c'`가 동치라고 가정하자. 임의의 `st`, `st'`에 대해
`st =[ while (b) {c} ]=> st'`와 `st =[ while (b') {c'} ]=> st'`가 서로를 함의함을 보여야 한다. 두
방향을 따로 증명하자.

- (`→`) `st =[ while (b) {c} ]=> st'`의 유도에 대한 귀납법으로, `st =[ while (b) {c} ]=> st'`이면
  `st =[ while (b') {c'} ]=> st'`임을 보인다. 마지막 규칙이 `Com.EvalR.whileFalse`나
  `Com.EvalR.whileTrue`인 경우만 살펴보면 된다.
  - `Com.EvalR.whileFalse`: 이 규칙에 따르면 `b.eval st = false`이고 `st = st'`다. `b`와 `b'`가
    동치이므로 `b'.eval st = false`다. 따라서 `Com.EvalR.whileFalse`를 적용하면 원하는 결론
    `st =[ while (b') {c'} ]=> st'`를 얻는다.
  - `Com.EvalR.whileTrue`: 이 규칙에 따르면 `b.eval st = true`이고, 어떤 상태 `st'₀`에 대해
    `st =[ c ]=> st'₀`와 `st'₀ =[ while (b) {c} ]=> st'`가 성립한다. 이때 귀납
    가정은 `st'₀ =[ while (b') {c'} ]=> st'`이다.

    `c`와 `c'`가 동치이므로 `st =[ c' ]=> st'₀`이고, `b`와 `b'`가 동치이므로 `b'.eval st = true`다.
    이제 `Com.EvalR.whileTrue`를 적용하면 원하는 결론 `st =[ while (b') {c'} ]=> st'`를 얻는다.

- (`←`) Similar.
- (`←`) 같은 방법으로 증명한다.

‘같은 방법’이라는 말은 정확하게 옮길 수 있다. 역방향은 두 루프의 역할만 맞바꾼 같은 명제이기 때문이다. 그래서
임의의 조건과 본문에 대해 한 방향을 `have`로 증명한 뒤 두 번 사용한다. 두 번째에는 `Bexp.equiv_symm`과
`Com.equiv_symm`으로 양변을 뒤집은 두 가설을 넘긴다.
-/

theorem Com.congruence_while {b b' : Bexp} {c c' : Com}
    (hb : b ≃ b') (hc : c ≃ c') :
    imp {while (b) {c}} ≃ imp {while (b') {c'}} := by
  have key : ∀ {b b' : Bexp} {c c' : Com} {st st' : State},
      b ≃ b' → c ≃ c' →
      (st =[ while (b) {c} ]=> st') → (st =[ while (b') {c'} ]=> st') := by
    intro b b' c c' st st' hb hc h
    generalize heq : (imp {while (b) {c}}) = com at h
    induction h with
    | whileFalse hb' =>
      injection heq with hbeq hceq
      subst hbeq
      apply Com.EvalR.whileFalse
      rw [← hb]
      exact hb'
    | whileTrue hb' hc' hwhile _ ih2 =>
      injection heq with beq ceq
      subst beq ceq
      rw [hb] at hb'
      -- 본문의 실행
      rw [equiv_def] at hc
      apply Com.EvalR.whileTrue hb' (hc.mp hc')
      -- 이어지는 루프의 실행
      exact ih2 (by rfl)
    | skip | asgn | seq | ifTrue | ifFalse =>
      contradiction
  rw [equiv_def]
  intro st st'
  constructor
  · exact key hb hc
  · exact key (Bexp.equiv_symm hb) (Com.equiv_symm hc)

/-!
#### 연습문제: 별 3개, 표준, 선택 (Com.congruence_seq)
-/

theorem Com.congruence_seq {c₁ c₁' c₂ c₂' : Com}
    (hc₁ : c₁ ≃ c₁') (hc₂ : c₂ ≃ c₂') :
    imp {c₁ ; c₂} ≃ imp {c₁' ; c₂'} := by
  sorry

/-!
#### 연습문제: 별 3개, 표준 (Com.congruence_if)
-/

theorem Com.congruence_if {b b' : Bexp} {c₁ c₁' c₂ c₂' : Com}
   (hb : b ≃ b') (hc₁ : c₁ ≃ c₁') (hc₂ : c₂ ≃ c₂') :
    imp {if (b) {c₁} else {c₂}} ≃
    imp {if (b') {c₁'} else {c₂'}} := by
  sorry

/-!
예를 들어 다음 두 프로그램의 동치는 합동성 정리로 증명할 수 있다.
-/

example :
    imp {X := 0; if (X = 0) {Y := 0} else {Y := 42}} ≃
    imp {X := 0; if (X = 0) {Y := X - X} else {Y := 42}} := by
  apply Com.congruence_seq
  · apply Com.equiv_refl
  · apply Com.congruence_if
    · apply Bexp.equiv_refl
    · apply Com.congruence_asgn
      simp
    · apply Com.equiv_refl

/-!
#### 연습문제: 별 3개, 심화, 선택 (not_congr)

명령에 대한 `Equiv`가 동치 관계이면서 합동 관계라는 것을 보였다. 명령 사이의 동치 관계이지만 합동
관계는 아닌 예를 생각해 보라. 그 관계를 형식적으로 정의하고, 동치 관계인 이유를 비형식적으로 설명한
뒤 합동성이 깨지는 반례를 들어라.
-/

/-!
## 프로그램 변환

*프로그램 변환*은 프로그램을 입력받아 수정한 프로그램을 돌려주는 함수다. 상수 접기 같은 컴파일러
최적화가 대표적인 예이며, 이 밖에도 여러 종류의 변환이 있다.

원래 프로그램의 동작을 보존하는 변환을 건전하다고 한다. `Aexp`, `Bexp`, `Com` 모두 `Equiv` 클래스를
통해 `≃` 관계를 제공하므로, 구문 타입별로 같은 정의를 반복하지 않고 건전성을 한 번에 정의할 수 있다.
-/

def TransSound {T : Type} [Equiv T] (trans : T → T) : Prop :=
  ∀ (t : T), (trans t) ≃ t

@[simp]
theorem transSound_def {T : Type} [Equiv T] {trans : T → T} :
    TransSound trans ↔ ∀ (t : T), (trans t) ≃ t := by rfl

/-!
### 상수 접기 변환

변수를 참조하지 않는 식을 *상수식*이라고 한다.

상수 접기는 상수식을 찾아 미리 계산한 값으로 바꾸는 최적화다.
-/

def Aexp.foldConstants (a : Aexp) : Aexp :=
  match a with
  | .num n => .num n
  | .id x => .id x
  | aexp { a₁ + a₂ } =>
    match a₁.foldConstants, a₂.foldConstants with
    | .num n₁, .num n₂ => .num (n₁ + n₂)
    | a₁', a₂' => aexp { a₁' + a₂' }
  | aexp { a₁ - a₂ } =>
    match a₁.foldConstants, a₂.foldConstants with
    | .num n₁, .num n₂ => .num (n₁ - n₂)
    | a₁', a₂' => aexp { a₁' - a₂' }
  | aexp { a₁ * a₂ } =>
    match a₁.foldConstants, a₂.foldConstants with
    | .num n₁, .num n₂ => .num (n₁ * n₂)
    | a₁', a₂' => aexp { a₁' * a₂' }

@[simp]
theorem Aexp.foldConstants_num (n : Nat) :
    (Aexp.num n).foldConstants = .num n := by rfl
@[simp]
theorem Aexp.foldConstants_id (x : Ident) :
    (Aexp.id x).foldConstants = .id x := by rfl

theorem Aexp.foldConstants_cases (a₁ a₂ : Aexp) :
    (∃ n₁ n₂, a₁.foldConstants = .num n₁ ∧
      a₂.foldConstants = .num n₂) ∨
    (aexp {a₁ + a₂}).foldConstants =
      (aexp {~a₁.foldConstants + ~a₂.foldConstants}) ∧
    (aexp {a₁ - a₂}).foldConstants =
      (aexp {~a₁.foldConstants - ~a₂.foldConstants}) ∧
    (aexp {a₁ * a₂}).foldConstants =
      (aexp {~a₁.foldConstants * ~a₂.foldConstants}) := by
  cases ha₁ : a₁.foldConstants with
  | num n₁ =>
    cases ha₂ : a₂.foldConstants with
    | num n₂ =>
      left
      exists n₁, n₂
    | _ =>
      simp [foldConstants, ha₁, ha₂]
  | _ =>
    simp [foldConstants, ha₁]

/-!
`Aexp.foldConstants_cases`도 함수의 동작을 설명하는 보조정리지만, 지금까지 본 정리처럼 등식 하나로
끝나지는 않는다. 그동안의 형식을 고수한다면 다음 같은 정리를 여러 개 쓸 수도 있다. 실제로 simp
집합에 넣을 생각은 없으므로 `@[simp]`는 붙이지 않고, 두 번째 정리는 증명하지 않은 채 둔다.
-/

theorem Aexp.foldConstants_add_num
  (h₁ : a₁.foldConstants = .num n₁)
  (h₂ : a₂.foldConstants = .num n₂) :
  (aexp{a₁ + a₂}).foldConstants = .num (n₁ + n₂) := by
  simp only [Aexp.foldConstants]
  simp [h₁, h₂]

theorem Aexp.foldConstants_add_other
  (h : ¬∃ n₁ n₂,
    a₁.foldConstants = .num n₁ ∧ a₂.foldConstants = .num n₂) :
  (aexp{ a₁ + a₂ }).foldConstants =
    aexp { ~a₁.foldConstants + ~a₂.foldConstants} := by sorry

/-!
이런 정리는 조건이 달린 `simp` 보조정리다. 결론의 등식이 성립하려면 먼저 가설을 증명해야 한다. 그
가설 자체가 `Aexp.foldConstants`에 관한 것이어서 `simp`가 다시 단순화해야 하는데, 추상적인 `a₁`에
대해 “`a₁.foldConstants`가 수 리터럴과 같다”는 식은 더 줄일 수 없다. `Aexp.foldConstants_add_num`의
증명에서 `simp only [Aexp.foldConstants]` 직후의 목표를 보면, 따로 경우를 나눠야 하는 `match`가
그대로 남는다.

`Aexp.foldConstants_cases`는 복합식에서 공통으로 나타나는 두 경우를 나눈다. 임의의 `a₁`, `a₂`를 접어
둘 다 수 리터럴이 되면 `a₁ + a₂` 전체도 리터럴 하나로 줄어든다. `-`와 `*`도 마찬가지다. 하나라도
리터럴이 아니면 이미 접은 피연산자들을 원래 연산자로 다시 연결한다. `cases`로 이 정리를 사용하면 두
경우를 따로 증명할 수 있다. 잠시 뒤 `Aexp.foldConstants_sound`를 증명할 때 사용한다.

왼쪽 피연산자가 수 리터럴로 접히지 않는다는 것만 알아도 충분하다. 이번에는 Lean이 만들어 둔 `+`의 등식
`Aexp.foldConstants.eq_3`으로 정의를 펼치고 `match`를 경우별로 나누어 증명한다.
-/

theorem Aexp.foldConstants_add_other_left (h : ¬∃ n₁, a₁.foldConstants = .num n₁) :
    aexp{ a₁ + a₂ }.foldConstants = aexp { ~a₁.foldConstants + ~a₂.foldConstants} := by
  rw [Aexp.foldConstants.eq_3]
  split
  next n₁ n₂ h₁ h₂ =>
    exfalso
    apply h
    exists n₁
  next h => rfl

example : (aexp { (1 + 2) * X }).foldConstants =
        (aexp { 3 * X }) := by rfl

/-!
여기서 구현하는 상수 접기는 `0 + X`를 `X`로 바꾸는 것처럼 자명한 덧셈을 없애는 최적화까지 하지는
않는다. 설명을 단순하게 유지하기 위해 한 가지 최적화만 다룬다.

식을 단순화하는 다른 방법도 어렵지 않게 추가할 수 있다. 그만큼 정의와 증명이 길어질 뿐이다. 그중
일부는 연습문제에서 다룬다.
-/

example : (aexp { X - ((0 * 6) + Y) }).foldConstants =
      (aexp { X - (0 + Y) }) := by rfl

/-!
`Bexp.eq`, `Bexp.neq`, `Bexp.le`, `Bexp.gt`에서 피연산자에 `Aexp.foldConstants`를 적용해 `Bexp`를
단순화할 수 있다. 여기에 상수 불리언 식도 찾아 그 자리에서 평가할 수 있다.
-/

def Bexp.foldConstants (b : Bexp) : Bexp :=
  match b with
  | bexp { true } => bexp { true }
  | bexp { false } => bexp { false }
  | bexp { a₁ = a₂ } =>
    match a₁.foldConstants, a₂.foldConstants with
    | .num n₁, .num n₂ =>
      if n₁ = n₂ then bexp { true } else bexp { false }
    | a₁', a₂' => bexp { a₁' = a₂' }
  | bexp { a₁ ≠ a₂ } =>
    match a₁.foldConstants, a₂.foldConstants with
    | .num n₁, .num n₂ =>
      if n₁ ≠ n₂ then bexp { true } else bexp { false }
    | a₁', a₂' => bexp { a₁' ≠ a₂' }
  | bexp { a₁ ≤ a₂ } =>
    match a₁.foldConstants, a₂.foldConstants with
    | .num n₁, .num n₂ =>
      if n₁ ≤ n₂ then bexp { true } else bexp { false }
    | a₁', a₂' => bexp { a₁' ≤ a₂' }
  | bexp { a₁ > a₂ } =>
    match a₁.foldConstants, a₂.foldConstants with
    | .num n₁, .num n₂ =>
      if n₁ > n₂ then bexp { true } else bexp { false }
    | a₁', a₂' => bexp { a₁' > a₂' }
  | bexp { ¬ b₁ } =>
    match b₁.foldConstants with
    | bexp { true } => bexp { false }
    | bexp { false } => bexp { true }
    | b₁' => bexp { ¬ b₁' }
  | bexp { b₁ ∧ b₂ } =>
    match b₁.foldConstants, b₂.foldConstants with
    | bexp { true }, bexp { true } => bexp { true }
    | bexp { true }, bexp { false } => bexp { false }
    | bexp { false }, bexp { true } => bexp { false }
    | bexp { false }, bexp { false } => bexp { false }
    | b₁', b₂' => bexp { b₁' ∧ b₂' }

@[simp]
theorem Bexp.foldConstants_true :
    (bexp { true }).foldConstants = (bexp { true }) := by rfl
@[simp]
theorem Bexp.foldConstants_false :
    (bexp { false }).foldConstants = (bexp { false }) := by rfl

theorem Bexp.foldConstants_comp (a₁ a₂ : Aexp) :
    (∃ n₁ n₂, a₁.foldConstants = .num n₁ ∧
      a₂.foldConstants = .num n₂) ∨
    (bexp {a₁ = a₂}).foldConstants =
      (bexp {~a₁.foldConstants = ~a₂.foldConstants}) ∧
    (bexp {a₁ ≠ a₂}).foldConstants =
      (bexp {~a₁.foldConstants ≠ ~a₂.foldConstants}) ∧
    (bexp {a₁ ≤ a₂}).foldConstants =
      (bexp {~a₁.foldConstants ≤ ~a₂.foldConstants}) ∧
    (bexp {a₁ > a₂}).foldConstants =
      (bexp {~a₁.foldConstants > ~a₂.foldConstants}) := by
  cases ha₁ : a₁.foldConstants with
  | num n₁ =>
    cases ha₂ : a₂.foldConstants with
    | num n₂ =>
      left
      exists n₁, n₂
    | _ =>
      simp [foldConstants, ha₁, ha₂]
  | _ => simp [foldConstants, ha₁]

theorem Bexp.foldConstants_unary (b : Bexp) :
    (b.foldConstants = (bexp { true }) ∨
      b.foldConstants = (bexp { false })) ∨
    (bexp { ¬b }).foldConstants =
      (bexp { ¬~(b.foldConstants)}) := by
  cases hb : b.foldConstants with
  | bool b' =>
    simp_all
  | _ =>
    simp [foldConstants, hb]

theorem Bexp.foldConstants_binary (b₁ : Bexp) (b₂ : Bexp) :
    ((b₁.foldConstants = (bexp { true }) ∨
        b₁.foldConstants = (bexp { false })) ∧
      (b₂.foldConstants = (bexp { true }) ∨
        b₂.foldConstants = (bexp { false }))) ∨
    (bexp {b₁ ∧ b₂}).foldConstants =
      (bexp {~b₁.foldConstants ∧ ~b₂.foldConstants}) := by
  cases hb₁ : b₁.foldConstants with
  | bool b₁' =>
    cases hb₂ : b₂.foldConstants with
    | bool b₂' => simp_all
    | _ => simp [foldConstants, hb₁, hb₂]
  | _ => simp [foldConstants, hb₁]

example : (bexp { true ∧ ¬( false ∧ true) }).foldConstants =
      (bexp { true }) := by
  rfl
example : (bexp { (X = Y) ∧ ( 0 = (2 - (1 + 1))) }).foldConstants =
      (bexp { (X = Y) ∧ true }) := by
  rfl

/-!
명령 안의 상수를 접을 때는 그 안에 들어 있는 각 식에 알맞은 상수 접기 함수를 적용한다.
-/

def Com.foldConstants (c : Com) : Com :=
  match c with
  | imp { skip } => imp { skip }
  | imp { x := a } => imp { x := ~a.foldConstants }
  | imp { c₁ ; c₂ } => imp { ~c₁.foldConstants ; ~c₂.foldConstants }
  | imp { if (b) { c₁ } else { c₂ }} =>
    match b.foldConstants with
    | bexp { true } => c₁.foldConstants
    | bexp { false } => c₂.foldConstants
    | b' =>
      imp { if (b') {~c₁.foldConstants} else { ~c₂.foldConstants} }
  | imp { while (b) {c}} =>
    match b.foldConstants with
    | bexp { true } => imp { while (true) { skip }}
    | bexp { false } => imp { skip }
    | b' => imp { while (b') {~c.foldConstants}}

example :
  (imp {
    X := 4 + 5;
    Y := X - 3;
    if ((X - Y) = (2 + 4)) {skip} else {Y := 0};
    if (0 ≤ (4 - (2 - 1))) {Y := 0} else {skip};
    while (Y = 0) {X := X+1}
  }).foldConstants =
  (imp {
    X := 9;
    Y := X - 3;
    if ((X - Y) = 6) {skip} else {Y := 0};
    Y := 0;
    while (Y = 0) {X := X+1}
  }) := by rfl

/-!
### 상수 접기의 건전성

이제 이 변환이 올바르다는 것을 보여야 한다.

산술식의 경우에는 다음과 같이 증명한다.

`num`과 `id`의 경우는 바로 성립한다. `plus`, `minus`, `mult`의 경우에는 귀납 가정과 다음 등식을 쓴다.

`-`와 `*`도 마찬가지다.
-/

theorem Aexp.foldConstants_sound : TransSound Aexp.foldConstants := by
  intro a st
  induction a with
  | num n | id x => rfl
  | _ a₁ a₂ _ _ =>
    cases Aexp.foldConstants_cases a₁ a₂ with
    | inl h =>
      obtain ⟨n₁, n₂, h₁, h₂⟩ := h
      simp_all [foldConstants]
    | inr h =>
      simp_all

/-!
같은 증명을 `fun_induction` 전술로 쓰면 더 간단하다.
-/

theorem Aexp.foldConstants_sound' :
    TransSound Aexp.foldConstants := by
  intro a st
  fun_induction Aexp.foldConstants <;> simp_all

/-!
#### 연습문제: 별 3개, 표준, 선택 (Bexp.fold_eq_informal)

다음은 불리언 식의 상수 접기가 건전하다는 증명에서 `eq`의 경우를 비형식적으로 설명한 것이다. 뒤의
형식 증명과 비교하며 읽어 보라. 그런 다음 가능하면 `eq`의 경우를 다시 보지 않고 `le`와 `gt`의 형식
증명을 채워라.

*정리*: 불리언 식의 상수 접기 함수 `Bexp.foldConstants`는 건전하다.

*증명*: 모든 불리언 식 `b`에 대해 `b`와 `b.foldConstants`가 동치임을 보여야 한다. `b`에 대한
귀납법을 쓰며, 여기서는 `b`가 `a₁ = a₂` 형태인 경우만 보인다.

이 경우에는 다음 등식을 보여야 한다.

두 경우로 나누어 생각한다.

먼저 어떤 `n₁`, `n₂`에 대해 `a₁.foldConstants = .num n₁`, `a₂.foldConstants = .num n₂`라고 하자. 그러면
다음 등식을 얻는다.

그리고

산술식 상수 접기의 건전성(`Aexp.foldConstants_sound`)에서 다음 등식이 따라온다.

    a₁.eval st
      = a₁.foldConstants.eval st
      = (Aexp.num n₁).eval st
      = n₁

그리고

    a₂.eval st
      = a₂.foldConstants.eval st
      = (Aexp.num n₂).eval st
      = n₂

따라서 다음과 같다.

또한 `n₁ = n₂`인 경우와 `n₁ ≠ n₂`인 경우를 나누어 보면 다음 등식이 성립한다.

    (if n₁ = n₂ then bexp { true } else bexp { false }).eval st
      = (if n₁ = n₂ then (bexp { true }).eval st else (bexp { false }).eval st)
      = (if n₁ = n₂ then true else false)
      = (n₁ == n₂)

따라서

원하는 결론을 얻는다.

나머지 경우에는 `a₁.foldConstants`와 `a₂.foldConstants` 가운데 적어도 하나가 상수가 아니다. 이때 보일
식은 다음과 같다.

`Bexp.eval`의 정의를 펼치면 다음을 보이는 것과 같다.

그런데 산술식 상수 접기의 건전성(`Aexp.foldConstants_sound`)에 따라 다음 두 등식이 성립한다.

이로써 이 경우의 증명이 끝난다.
-/

theorem Bexp.foldConstants_sound :
    TransSound Bexp.foldConstants := by
  intro b st
  induction b with
  | bool b => cases b <;> rfl
  | eq a₁ a₂ =>
    have h₁ : Aexp.eval st a₁.foldConstants = Aexp.eval st a₁ :=
      Aexp.foldConstants_sound a₁ st
    have h₂ : Aexp.eval st a₂.foldConstants = Aexp.eval st a₂ :=
      Aexp.foldConstants_sound a₂ st
    cases Bexp.foldConstants_comp a₁ a₂ with
    | inl h =>
      -- 따로 살펴볼 경우는 `a₁`과 `a₂`가 모두 상수로 접힐 때다.
      obtain ⟨n₁, n₂, hn₁, hn₂⟩ := h
      by_cases n₁ = n₂ <;> simp_all [foldConstants]
    | inr h =>
      simp_all
  | neq a₁ a₂ =>
    have h₁ : Aexp.eval st a₁.foldConstants = Aexp.eval st a₁ :=
      Aexp.foldConstants_sound a₁ st
    have h₂ : Aexp.eval st a₂.foldConstants = Aexp.eval st a₂ :=
      Aexp.foldConstants_sound a₂ st
    cases Bexp.foldConstants_comp a₁ a₂ with
    | inl h =>
      obtain ⟨n₁, n₂, hn₁, hn₂⟩ := h
      by_cases n₁ = n₂ <;> simp_all [foldConstants]
    | inr h =>
      simp_all
  | le a₁ a₂ =>
    sorry
  | gt a₁ a₂ =>
    sorry
  | not b ih =>
    cases Bexp.foldConstants_unary b with
    | inl h =>
      rcases h with h | h <;> simp_all [foldConstants]
    | inr h =>
      simp_all
  | and b₁ b₂ ih₁ ih₂ =>
    cases Bexp.foldConstants_binary b₁ b₂ with
    | inl h =>
      obtain ⟨h₁ | h₁, h₂ | h₂⟩ := h <;> simp_all [foldConstants]
    | inr h =>
      simp_all

/-!
#### 연습문제: 별 3개, 표준 (Com.foldConstants_sound)

다음 증명에서 `while`의 경우를 완성하라.
-/

theorem Com.foldConstants_sound :
    TransSound Com.foldConstants := by
  intro c
  induction c with
  | skip =>
      simp [Com.foldConstants]
  | asgn x a =>
      apply Com.congruence_asgn
      apply Aexp.foldConstants_sound
  | seq c₁ c₂ ih₁ ih₂ =>
      apply Com.congruence_seq <;> assumption
  | cond b c₁ c₂ ih₁ ih₂ =>
      simp only [Com.foldConstants]
      have hb : b.foldConstants ≃ b := by
        apply Bexp.foldConstants_sound
      -- 최적화가 `if`를 없애지 않는 경우에는 `ih`와 `Bexp.foldConstants_sound`로 쉽게
      -- 증명할 수 있다.
      cases heq : b.foldConstants <;>
        try (apply Com.congruence_if <;> simp_all)
      · case cond.bool b =>
          cases b with
          | false =>
              apply Com.equiv_trans <;> try assumption
              symm; apply Com.if_false; simp_all
          | true =>
              apply Com.equiv_trans <;> try assumption
              symm; apply Com.if_true; simp_all
  | whileDo b c ih =>
      sorry

/-!
### 0 + n 제거의 건전성 다시 보기

#### 연습문제: 별 4개, 표준, 선택 (optimize0plus_var)

Slang 장에서 정의한 `optimize0plus`를 떠올려 보자.

    def optimize0plus (a : Aexp) : Aexp :=
      match a with
      | num   n          => num n
      | plus  (num 0) e₂ => optimize0plus e₂
      | plus  e₁      e₂ => plus  (optimize0plus e₁) (optimize0plus e₂)
      | minus e₁      e₂ => minus (optimize0plus e₁) (optimize0plus e₂)
      | mult  e₁      e₂ => mult  (optimize0plus e₁) (optimize0plus e₂)

이 함수는 상태를 사용하지 않는 이전 버전의 `Aexp`를 대상으로 정의했다.

변수를 만나면 그대로 두도록 함수를 새로 작성하라. `Bexp`와 명령에도 같은 방식으로 함수를 작성하라.

    Aexp.optimize0plus
    Bexp.optimize0plus
    Com.optimize0plus
-/

def Aexp.optimize0plus (a : Aexp) : Aexp := sorry

def Bexp.optimize0plus (b : Bexp) : Bexp := sorry

def Com.optimize0plus (c : Com) : Com := sorry

theorem test_optimize0plus :
    Com.optimize0plus
       (imp { while (X ≠ 0) { X := 0 + X - 1 } }) =
    (imp { while (X ≠ 0) { X := X - 1 } }) := by
  sorry

/-!
`foldConstants`에서 했듯이 세 함수가 모두 건전함을 증명하라. `Com.optimize0plus`의 증명에서 합동성
보조정리를 써라. 쓰지 않으면 증명이 길어진다. `foldConstants`의 증명처럼 `fun_induction` 전술이
도움이 될 수 있다.
-/

theorem Aexp.optimize0plus_sound :
    TransSound Aexp.optimize0plus := by
  sorry

theorem Bexp.optimize0plus_sound :
    TransSound Bexp.optimize0plus := by
  sorry

theorem Com.optimize0plus_sound :
    TransSound Com.optimize0plus := by
  sorry

/-!
마지막으로 명령에 두 최적화를 차례로 적용하는 함수를 정의하자. 먼저 `Com.foldConstants`로 상수를
접고, 이어서 `Com.optimize0plus`로 `0 + n` 항을 없앤다.
-/

def optimizer (c : Com) := Com.optimize0plus (Com.foldConstants c)

/-!
이 최적화 함수가 건전함을 증명하라.
-/

theorem optimizer_sound : TransSound optimizer := by
  sorry

/-!
## 동치가 아님을 증명하기

이번에는 서로 동치가 *아닌* 프로그램을 살펴보자.

`c₁`이 다음과 같은 명령이고

    X := a₁; Y := a₂

`c₂`는 다음 명령이라고 하자.

    X := a₁; Y := a₂'

여기서 `a₂'`는 `a₂`에 나타나는 `X`를 모두 `a₁`으로 치환한 식이다.

예를 들어 `c₁`과 `c₂`는 다음과 같을 수 있다.

    c₁  =  (X := 42 + 53;
            Y := Y + X)
    c₂  =  (X := 42 + 53;
            Y := Y + (42 + 53))

이 예제의 `c₁`과 `c₂`는 분명 동치다. 일반적으로도 그럴까?

곧 항상 그렇지는 않다는 것을 확인할 텐데, 그 전에 잠시 멈추고 직접 반례를 찾아보자.

이를 형식화하기 위해, 식 `a`에 나타나는 변수 `x`를 모두 산술식 `u`로 치환하는 함수를 정의한다.
-/

def Aexp.subst (x : Ident) (u : Aexp) (a : Aexp) : Aexp :=
  match a with
  | Aexp.num n       =>
      Aexp.num n
  | Aexp.id x'       =>
      if x = x' then u else Aexp.id x'
  | (aexp { a₁ + a₂ })  =>
      (aexp { ~(Aexp.subst x u a₁) + ~(Aexp.subst x u a₂) })
  | (aexp { a₁ - a₂ }) =>
      (aexp { ~(Aexp.subst x u a₁) - ~(Aexp.subst x u a₂) })
  | (aexp { a₁ * a₂ })  =>
      (aexp { ~(Aexp.subst x u a₁) * ~(Aexp.subst x u a₂) })

example :
  Aexp.subst X (aexp { 42 + 53 }) (aexp { Y + X })
  = (aexp { Y + (42 + 53) }) := by rfl

/-!
이제 앞에서 설명한 명령 `c₁`과 `c₂`가 언제나 동치라는 주장을 명제로 나타내 보자.
-/

def SubstEquivProperty : Prop := ∀ (x₁ x₂ : Ident) (a₁ a₂ : Aexp),
  (imp { x₁ := a₁; x₂ := a₂ }) ≃
  (imp { x₁ := a₁; x₂ := ~(Aexp.subst x₁ a₁ a₂) })

/-!
아쉽게도 이 성질이 항상 성립하는 것은 *아니다*.

다음 프로그램이 반례다.

    X := X + 1; Y := X

치환하면 다음 프로그램을 얻는다.

    X := X + 1; Y := X + 1

이 프로그램은 원래 프로그램과 동치가 아니다.
-/

theorem subst_inequiv : ¬ SubstEquivProperty := by
  rw [SubstEquivProperty]
  intro contra

  -- 반례를 살펴보자. `SubstEquivProperty`가 성립한다고 가정하면 다음 두 프로그램이 동치라고
  -- 증명할 수 있고,
  let c₁ := imp {X := X + 1; Y := X}
  let c₂ := imp {X := X + 1; Y := X + 1}
  have h : c₁ ≃ c₂ := by
    apply contra
  clear contra

  -- 그러면 명령 `c₂`가 서로 다른 두 최종 상태 `st₁`과 `st₂`에서 종료할 수 있음을 보일 수 있다.
  let st₁ := Y →ₜ 1 ; X →ₜ 1
  let st₂ := Y →ₜ 2 ; X →ₜ 1
  have h₁ : ∅ =[ c₁ ]=> st₁ := by
    constructor <;> constructor <;> rfl
  have h₂ : ∅ =[ c₂ ]=> st₂ := by
    constructor <;> constructor <;> rfl

  -- 그러나 평가는 결정적이므로 모순이다.
  apply h.mp at h₁
  apply ceval_deterministic h₁ at h₂
  have contra : st₁[Y] = st₂[Y] := by rw [h₂]
  rw [TotalMap.update_eq, TotalMap.update_eq] at contra
  contradiction

/-!
#### 연습문제: 별 4개, 표준, 선택 (better_subst_equiv)

앞에서 생각한 동치는 거의 맞았다. 첫 번째 대입문의 오른쪽에 변수 `X`가 나타나는 경우만 제외하면
올바른 명제를 얻을 수 있다.

술어 `VarNotUsedInAexp x a`는 변수 `x`가 `a`에 나타나지 않는다는 뜻이다. 그런 식의 값은 `x`에 좌우되지
않는다는 보조정리 `Aexp.eval_weakening`은 미리 증명해 두었다.
-/

inductive VarNotUsedInAexp (x : Ident) : Aexp → Prop where
  | num {n : Nat} : VarNotUsedInAexp x (Aexp.num n)
  | id {y : Ident} (h : x ≠ y) : VarNotUsedInAexp x (Aexp.id y)
  | plus {a₁ a₂ : Aexp}
      (h₁ : VarNotUsedInAexp x a₁)
      (h₂ : VarNotUsedInAexp x a₂) :
      VarNotUsedInAexp x ((aexp { a₁ + a₂ }))
  | minus {a₁ a₂ : Aexp}
      (h₁ : VarNotUsedInAexp x a₁)
      (h₂ : VarNotUsedInAexp x a₂) :
      VarNotUsedInAexp x ((aexp { a₁ - a₂ }))
  | mult {a₁ a₂ : Aexp}
      (h₁ : VarNotUsedInAexp x a₁)
      (h₂ : VarNotUsedInAexp x a₂) :
      VarNotUsedInAexp x ((aexp { a₁ * a₂ }))

theorem Aexp.eval_weakening {x : Ident} {st : State} {a : Aexp}
  {ni : Nat}
  (h : VarNotUsedInAexp x a) :
  a.eval (x →ₜ ni ; st) = a.eval st := by
  induction a with
  | num n => rfl
  | id y =>
      inversion h; simp only [Aexp.eval]
      apply TotalMap.update_neq; assumption
  | plus a₁ a₂ ih₁ ih₂
  | minus a₁ a₂ ih₁ ih₂
  | mult a₁ a₂ ih₁ ih₂ =>
      simp only [Aexp.eval]; inversion h;
      rw [ih₁, ih₂] <;> assumption

/-!
`VarNotUsedInAexp`를 사용하여 `SubstEquivProperty`를 올바르게 고쳐 형식화하고 증명하라.
-/

/-!
#### 연습문제: 별 3개, 표준 (inequiv_exercise)

무한 루프가 `skip`과 동치가 아님을 증명하라.
-/

theorem inequiv_exercise :
  ¬ (imp { while (true) {skip} } ≃ imp { skip }) := by
  sorry

/-!
## 확장 연습문제: 비결정적 Imp

`Support/HL/Imp.lean`의 `ceval_deterministic` 정리에서 보았듯이 Imp의 평가 관계는 결정적이다. 하지만 실제
프로그래밍 언어의 정의에서는 비결정성도 중요하다. 가령 C와 그 계열의 언어를 비롯한 여러 명령형
언어는 함수 인자의 평가 순서를 정하지 않는다. 따라서 다음 코드 조각은

    x = 0;
    f(++x, x)

컴파일러가 정한 평가 순서에 따라 `f`를 `(1, 0)` 또는 `(1, 1)`로 호출할 수 있다. 프로그래머
입장에서는 혼란스러울 수 있지만 컴파일러를 만드는 사람에게는 유용한 자유다.

이 연습문제에서는 Imp에 간단한 비결정적 명령을 추가하고, 이 변화가 프로그램 동치에 미치는 영향을
살펴본다. 새 명령의 문법은 `havoc X`이며 `X`는 식별자다. `havoc X`를 실행하면 비결정적으로 정한
*임의의* 수를 변수 `X`에 대입한다. 예를 들어 다음 프로그램을 실행해 보자.

    havoc Y;
    Z := Y * 2

`Y`에는 어떤 수든 들어갈 수 있지만 `Z`는 `Y`의 두 배이므로 항상 짝수다. 여기서는 각 결과가 나올
*확률*을 다루지 않는다. 이 비결정적 코드의 실행 결과로 무한히 많은 값이 가능하다는 뜻이다.

`havoc`를 적용한 변수는 C 같은 저수준 언어의 초기화되지 않은 변수에 대략 비유할 수 있다. `havoc`를
실행한 직후 변수에는 임의로 정해진 하나의 수가 들어 있다. 언어 정의에서 허용하는 비결정성은 대개
어떤 선택을 해도 프로그래머에게 차이가 없어서 생긴다. 이때는 컴파일러가 더 빠른 쪽을 선택할 수
있도록 여지를 남기는 편이 좋다.

이 언어를 *Himp*라고 부르자. “`havoc`로 확장한 Imp”라는 뜻이다.
-/

namespace Himp

/-!
Himp를 형식화하려면 먼저 명령의 정의에 생성자 하나를 추가한다.
-/

inductive Com : Type where
  | skip : Com
  | asgn : Ident → Aexp → Com
  | seq : Com → Com → Com
  | cond : Bexp → Com → Com → Com
  | whileDo : Bexp → Com → Com
  | havoc : Ident → Com  -- 새로 추가

/-!
다음 연습문제가 나올 때까지는 건너뛰어도 된다. `imp { ... }` 표기와 그 출력 형식을 새 명령 타입에 맞게 확장하는
부분이다.
-/

namespace Com

/-- Havoc -/
syntax:max "havoc" ppHardSpace ident : imp_com

open Lean

scoped macro_rules
  | `(imp { $s }) => do
    let stx ← match s with
      | `(imp_com| skip) => ``(Com.skip)
      | `(imp_com| havoc $x:ident) => ``(Com.havoc $x)
      | `(imp_com| $x:ident) => ``(($x : Com))
      | `(imp_com| $c₁ ; $c₂) =>
        ``(Com.seq (imp {$c₁}) (imp {$c₂}))
      | `(imp_com| $x:ident := $a) =>
        ``(Com.asgn $x (aexp {$a}))
      | `(imp_com| if ($b) {$c₁} else {$c₂}) =>
        ``(Com.cond (bexp {$b}) (imp {$c₁}) (imp {$c₂}))
      | `(imp_com| while ($b) {$c}) =>
        ``(Com.whileDo (bexp {$b}) (imp {$c}))
      | `(imp_com| ~$c) => `(($c : Com))
      | _ => Macro.throwUnsupported
    return Imp.Elab.withSourceInfoOf s stx

end Com

open scoped Com

namespace Delab
open Lean PrettyPrinter Imp.Delab

@[app_unexpander Com.havoc]
def unexpandComHavoc : Unexpander
  | `($_ $x:ident) => `(imp { havoc $x:ident })
  | _ => throw ()

attribute [app_unexpander Com.skip] unexpandComSkip
attribute [app_unexpander Com.asgn] unexpandComAsgn
attribute [app_unexpander Com.seq] unexpandComSeq
attribute [app_unexpander Com.cond] unexpandComCond
attribute [app_unexpander Com.whileDo] unexpandComWhileDo

end Delab

/-- info: imp {havoc X} : Com -/
#guard_msgs in
#check imp { havoc X }

/-!
#### 연습문제: 별 2개, 표준 (himp_eval)

이제 연산 의미론도 확장해야 한다. 아래에는 큰걸음 의미론을 나타내는 `Com.EvalR` 관계의 틀이 있다.
`havoc`의 동작을 형식화하려면 `Com.EvalR`의 정의에 어떤 규칙을 추가해야 하는가?

지금의 관계에는 `havoc`의 규칙이 없으므로 `havoc`를 실행해야 하는 프로그램은 종료하지 못한다. 이 절의 나머지
정리는 규칙을 추가한 관계에 관한 것이다.

한 가지 주의할 점이 있다. 앞의 `syntax` 선언 때문에 `havoc`는 예약어가 되었다. 규칙의 이름을 `havoc`로
정했다면 `induction`과 `inversion`의 경우를 나눌 때는 `«havoc»`라고 써야 한다.
-/

inductive Com.EvalR : Com → State → State → Prop where
  | skip {st : State} : EvalR (imp {skip}) st st
  | asgn {st : State} {a : Aexp} {n : Nat} {x : Ident}
      (h : a.eval st = n) :
      EvalR (imp {x := a}) st (x →ₜ n ; st)
  | seq {c₁ c₂ : Com} {st st' st'' : State}
      (h₁ : EvalR c₁ st st') (h₂ : EvalR c₂ st' st'') :
      EvalR (imp {c₁; c₂}) st st''
  | ifTrue {st st' : State} {b : Bexp} {c₁ c₂ : Com}
      (hb : b.eval st = true) (hc : EvalR c₁ st st') :
      EvalR (imp {if (b) {c₁} else {c₂}}) st st'
  | ifFalse {st st' : State} {b : Bexp} {c₁ c₂ : Com}
      (hb : b.eval st = false) (hc : EvalR c₂ st st') :
      EvalR (imp {if (b) {c₁} else {c₂}}) st st'
  | whileFalse {b : Bexp} {st : State} {c : Com}
      (hb : b.eval st = false) :
      EvalR (imp {while (b) {c}}) st st
  | whileTrue {st st' st'' : State} {b : Bexp} {c : Com}
      (hb : b.eval st = true) (hc : EvalR c st st')
      (hloop : Com.EvalR (imp {while (b) {c}}) st' st'') :
      EvalR (imp {while (b) {c}}) st st''
  -- 여기에 빠진 규칙을 추가한다

/-!
이어서 이 관계에도 `st =[ c ]=> st'` 표기를 쓸 수 있게 한다.
-/

open scoped HasEval

instance : HasEval Com State State where
  Eval := Com.EvalR

@[simp]
theorem Com.evalR_eq {c : Com} {st st' : State} :
    EvalR c st st' ↔ st =[ c ]=> st' := by rfl

/-!
정의가 의도와 맞는지 확인하기 위해 다음 명제들을 증명해 보라.
-/

example : ∅ =[ havoc X ]=> (X →ₜ 0) := by
  sorry

example : ∅ =[ skip; havoc Z ]=> (Z →ₜ 42) := by
  sorry

/-!
마지막으로 앞에서 본 명령 동치의 정의를 다시 적는다.
-/

def Com.Equiv (c₁ c₂ : Com) : Prop :=
    ∀ {st st' : State},
      (st =[ c₁ ]=> st') ↔ (st =[ c₂ ]=> st')

instance : Equiv Com where
  equiv := Com.Equiv

@[simp]
theorem Com.equiv_notation {c₁ c₂ : Com} :
    c₁.Equiv c₂ ↔ c₁ ≃ c₂ := by rfl
@[simp]
theorem Com.equiv_def {c₁ c₂ : Com} : c₁ ≃ c₂ ↔
    ∀ {st st' : State},
      (st =[ c₁ ]=> st') ↔ (st =[ c₂ ]=> st') := by rfl

/-!
이 정의를 적용해 비결정적 프로그램들이 동치인지 아닌지 증명해 보자.
-/

/-!
#### 연습문제: 별 3개, 표준 (havoc_swap)

다음 두 프로그램은 동치인가?
-/

def pXY := imp { havoc X; havoc Y }

def pYX := imp { havoc Y; havoc X }

/-!
동치라고 생각하면 동치임을, 그렇지 않다고 생각하면 동치가 아님을 증명하라.
-/

theorem pXY_cequiv_pYX :
  (pXY ≃ pYX) ∨ ¬ (pXY ≃ pYX) := by
  -- 힌트: 증명 중에 `TotalMap.update_permute`가 유용할 수 있다. 그러면 `X ≠ Y` 같은 목표가 남을 텐데,
  -- 이는 `decide`로 증명할 수 있다.
  sorry

/-!
#### 연습문제: 별 4개, 표준, 선택 (havoc_copy)

다음 두 프로그램은 동치인가?
-/

def ptwice :=
  (imp { havoc X; havoc Y })

def pcopy :=
  (imp { havoc X; Y := X })

/-!
동치라고 생각하면 동치임을, 그렇지 않다고 생각하면 동치가 아님을 증명하라. (힌트: `have` 전술이
유용할 수 있다.)
-/

theorem ptwice_equiv_pcopy :
  (ptwice ≃ pcopy) ∨ ¬(ptwice ≃ pcopy) := by
  sorry

/-!
여기서 쓰는 프로그램 동치의 정의에는 무한히 반복할 수 있는 프로그램에 관해 주의할 점이 있다.
`Equiv`는 두 프로그램이 종료할 때 도달할 수 있는 상태들의 집합이 같다는 뜻이다. 하지만 Himp처럼
비결정성이 있는 언어에서는 항상 종료하는 프로그램, 항상 발산하는 프로그램, 실행할 때마다 종료하거나
발산할 수 있는 프로그램이 모두 존재한다. 마지막 연습문제 `p₅_p₆_equiv`에서 이 현상을 확인한다.
-/

/-!
#### 연습문제: 별 4개, 심화 (p₁_p₂_term)

다음 명령들을 살펴보자.
-/

def p₁ : Com :=
  imp {
    while (¬ (X = 0)) {
       havoc Y;
       X := X + 1
    }
  }

def p₂ : Com :=
  imp {
    while (¬ (X = 0)) {
       skip
    }
  }

/-!
직관적으로 `p₁`과 `p₂`의 종료 동작은 같다. 끝없이 반복하거나, 시작한 상태 그대로 종료한다. 다음 두
보조정리로 `p₁`과 `p₂` 각각의 종료 동작을 표현할 수 있다.
-/

theorem p₁_may_diverge (st st' : State) (h : st[X] ≠ 0) :
  ¬ (st =[ p₁ ]=> st') := by
  sorry

theorem p₂_may_diverge (st st' : State) (h : st[X] ≠ 0) :
  ¬ (st =[ p₂ ]=> st') := by
  sorry

/-!
#### 연습문제: 별 4개, 심화 (p₁_p₂_equiv)

두 보조정리를 이용해 `p₁`과 `p₂`가 동치임을 증명하라.
-/

theorem p₁_p₂_equiv : p₁ ≃ p₂ := by
  sorry

/-!
#### 연습문제: 별 4개, 심화 (p₃_p₄_inequiv)

다음 프로그램이 동치가 *아님*을 증명하라. (힌트: `p₃`가 종료하면 `Z`는 어떤 값이어야 하는가? `p₄`는
어떠한가?)
-/

def p₃ : Com :=
  imp {
    Z := 1;
    while (X ≠ 0) {
      havoc X;
      havoc Z
    }
  }

def p₄ : Com :=
  imp {
    X := 0;
    Z := 1
  }

theorem p₃_p₄_inequiv : ¬ (p₃ ≃ p₄) := by
  sorry

/-!
#### 연습문제: 별 5개, 심화, 선택 (p₅_p₆_equiv)

다음 명령들이 동치임을 증명하라. 힌트: Himp의 `Equiv` 정의는 종료할 때 도달 가능한 상태들의 집합만
본다. 즉 같은 초기 상태 `st`를 주었을 때 두 프로그램의 최종 상태 집합이 같아야 하고, 그것만으로
충분하다. `p₅`가 종료하면 최종 상태는 어떠해야 할까? 반대로 `p₅`를 종료시키는 실행을 언제나 선택할
수 있을까?
-/

def p₅ : Com :=
  imp {
    while (X ≠ 1) {
      havoc X
    }
  }

def p₆ : Com := imp { X := 1 }

theorem p₅_p₆_equiv : p₅ ≃ p₆ := by
  sorry

end Himp

/-!
## 추가 연습문제

#### 연습문제: 별 3개, 표준, 선택 (swap_noninterfering_assignments)

(힌트: 접근 방법에 따라 `ext`를 명시적으로 써야 할 수도, 그렇지 않을 수도 있다.)
-/

theorem swap_noninterfering_assignments (l₁ l₂ : Ident) (a₁ a₂ : Aexp)
  (hl : l₁ ≠ l₂)
  (h₁ : VarNotUsedInAexp l₁ a₂)
  (h₂ : VarNotUsedInAexp l₂ a₁) :
  imp { l₁ := a₁; l₂ := a₂ } ≃ imp { l₂ := a₂; l₁ := a₁ } := by
    sorry

/-!
#### 연습문제: 별 4개, 표준, 선택 (for_while_equiv)

이 문제는 Imp 장에서 명령 언어에 C 스타일 `for` 루프를 추가했던 선택 연습문제 `add_for_loop`의 후속
문제다. 다음 명령이

    for (c₁; b; c₂) {
      c₃
    }

아래 명령과 동치임을 증명하라.

    c₁;
    while (b) {
      c₃;
      c₂
    }
-/

/-!
#### 연습문제: 별 4개, 심화, 선택 (cApprox)

이 문제에서는 프로그램 동치의 비대칭 변형인 *프로그램 근사*를 정의한다. `c₁`이 종료하는 모든 초기
상태에서 `c₂`도 종료하고 같은 최종 상태를 만들면 `c₁`이 `c₂`를 *근사한다*고 한다. 형식적인 정의는
다음과 같다.
-/

def Approx (c₁ c₂ : Com) : Prop := forall (st st' : State),
  (st =[ c₁ ]=> st') → (st =[ c₂ ]=> st')

/-!
예를 들어 다음 프로그램 `c₁`은

    while (X ≠ 1) {
      X := X - 1
    }

`c₂`, 즉 `X := 1`을 근사하지만, `c₂`는 `c₁`을 근사하지 않는다. `X = 0`이면 `c₂`는 종료하지만 `c₁`은
종료하지 않기 때문이다. 두 프로그램이 서로를 양방향으로 근사하면 둘은 동치다.

어느 쪽도 다른 쪽을 근사하지 않는 두 프로그램 `c₃`와 `c₄`를 찾아라.
-/

def c₃ : Com := sorry
def c₄ : Com := sorry

theorem c₃_c₄_different : ¬ (Approx c₃ c₄) ∧ ¬ (Approx c₄ c₃) := by
  sorry

/-!
다른 모든 프로그램을 근사하는 프로그램 `cMin`을 찾아라.
-/

def cMin : Com := sorry

theorem cMin_minimal (c : Com) : Approx cMin c := by
  sorry

/-!
마지막으로 프로그램 근사의 왼쪽에서 오른쪽으로 갈 때 보존되는, 자명하지 않은 성질을 찾아라.
-/

def zprop (c : Com) : Prop :=
  sorry

theorem zprop_preserving (c c' : Com) (hc : zprop c)
    (ha : Approx c c') : zprop c' := by
  sorry
