-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
import Lean.PrettyPrinter.Delaborator
import Lean.PrettyPrinter.Parenthesizer
import SoftwareFoundation.«02_PLF».Support.LF.CustomTactics
import SoftwareFoundation.«02_PLF».ch05_Smallstep

import SoftwareFoundation.«02_PLF».Support.SFLCompat

/-!
# Types: 타입 체계

이제 식을 평가한 결과가 어떤 형태일지 정적으로 분류하는 타입 체계를 살펴본다. 먼저 아주 단순한
언어에 타입을 도입해 타입과 타입 규칙이 무엇인지 알아보고, 타입 체계의 두 기본 정리인 타입 보존과
진행성을 증명한다. 다음 장에서는 Lean을 비롯한 현대 함수형 언어의 바탕이 되는 단순 타입 람다
계산을 살펴본다.

## 타입이 있는 산술식

타입 체계가 왜 필요한지 작은 예제 언어로 살펴보자. 실행 중에 타입 오류가 날 수 있어야 하므로
Smallstep 장에서 쓴 상수와 덧셈만 있는 언어보다는 조금 더 복잡해야 한다. 수처럼 데이터가 한
종류뿐이면 지나치게 단순하지만, 수와 불리언 두 종류를 넣고 각 연산이 받을 수 있는 데이터의 종류를
제한하면 흥미로운 현상을 볼 수 있다. 예를 들어 이 언어에서는 `5 + true`나
`if 42 then 0 else 1`처럼 연산자가 지원하지 않는 종류의 값을 넘겼을 때의 동작을 정의하지 않는다.

언어는 앞에서와 같은 방식으로 정의한다.

### 구문

프로그램 항의 구문을 비형식적으로 쓰면 다음과 같다.

```
t ::= true
    | false
    | if t then t else t
    | 0
    | succ t
    | pred t
    | iszero t
```

같은 구문을 형식적으로 정의해 보자.
-/

namespace TM

inductive Tm where
  | tru
  | fls
  | ite (c t e : Tm)
  | zero
  | succ (t : Tm)
  | pred (t : Tm)
  | isZero (t : Tm)

/-!
#### 표기법

항을 생성자로만 쓰면 `.ite .fls .zero (.succ .zero)`처럼 금세 읽기 어려워진다. 앞에서 본 문법에
맞춰 `<{ if false then 0 else succ 0 }>`처럼 쓸 수 있도록 `<{ … }>` 안의 구체 구문을 정의한다.
식별자 하나는 그대로 Lean 항으로 끼워 넣으므로 변수 `t`는 그냥 `t`라고 쓰면 된다. 임의의 Lean 식을
넣을 때는 `~e`, 묶을 때는 `( … )`를 쓴다.

아래 선언이 어떻게 동작하는지 세세히 알 필요는 없다.

(이 절의 나머지는 표기법 구현에 관한 설명이므로 건너뛰어도 된다.) 이 책에 나오는 대상 언어는 모두
다음 방식으로 구문을 정의한다.

- `declare_syntax_cat`으로 Lean 문법에 새 비단말 기호를 추가한다. 여기서는 이 장의 언어에 속하는
  항을 나타내는 `tm`이다.
- 각 `syntax` 지시문은 이 비단말 기호의 생성 규칙 하나와 우선순위를 정한다. 마지막 지시문은 Lean
  항이 필요한 자리에 `tm`을 쓸 수 있게 하는 괄호 `<{ … }>`를 선언한다.
- `macro_rules`는 이렇게 얻은 구문을 각각에 해당하는 `Tm` 생성자로 바꾼다.

키워드 `true`, `false`, `succ`, `pred`, `iszero`는 일반 식별자로 파싱한 뒤 아래 매크로에서
구별한다. 예약 기호로 선언하면 Lean에서 평소처럼 `true`와 `false`를 쓸 수 없고 생성자나 분기 이름
`succ`, `pred`와도 충돌한다.
-/

declare_syntax_cat tm
syntax:max num : tm
syntax:max ident : tm
syntax:75 ident ppHardSpace tm:76 : tm
syntax:max "(" tm ")" : tm
syntax:max "~" term:max : tm
syntax:50 "if " tm:51 " then " tm:51 " else " tm:51 : tm
syntax:max "<{ " tm " }>" : term

open Lean in
macro_rules
  | `(<{ $n:num }>) =>
      if n.getNat == 0 then `(Tm.zero)
      else Macro.throwErrorAt n
        "the only numeric literal in this language is 0"
  | `(<{ $x:ident }>) =>
      match x.getId.toString with
      | "true"  => `(Tm.tru)
      | "false" => `(Tm.fls)
      -- 식별자 하나는 Lean 항(대개 변수)으로 끼워 넣는다.
      | _ => `($x)
  | `(<{ $f:ident $e:tm }>) =>
      match f.getId.toString with
      | "succ"   => `(Tm.succ <{ $e }>)
      | "pred"   => `(Tm.pred <{ $e }>)
      | "iszero" => `(Tm.isZero <{ $e }>)
      | _ => Macro.throwErrorAt f s!"unknown operator `{f.getId}`"
  | `(<{ ($e) }>) => `(<{ $e }>)
  | `(<{ ~$e }>) => pure e
  | `(<{ if $c then $t else $e }>) =>
      `(Tm.ite <{ $c }> <{ $t }> <{ $e }>)

/-!
역정교화기(delaborator)는 목표나 `#check`, `#eval` 결과에 나오는 항을 생성자의 나열 대신
`<{ … }>`로 읽을 수 있도록 `Tm` 값을 순회해 구체 구문으로 되돌린다. `pp.notation false`를 설정하면
원래 생성자가 보인다. `Ty`는 `Bool` 또는 `Nat`로 표시한다.
-/

open Lean PrettyPrinter Delaborator SubExpr Parenthesizer in
/--
문법의 우선순위에 맞게 `tm` 출력에 괄호를 다시 넣는다. -/
@[category_parenthesizer tm]
def tm.parenthesizer : CategoryParenthesizer | prec => do
  maybeParenthesize `tm true wrapParens prec <|
    parenthesizeCategoryCore `tm prec
where
  wrapParens (stx : Syntax) : Syntax := Unhygienic.run do
    let pstx ← `(tm| ($(⟨stx⟩)))
    return pstx.raw.setInfo (SourceInfo.fromRef stx)

open Lean PrettyPrinter Delaborator SubExpr in
/--
`Tm` 항에서 `tm`의 구체 구문을 복원한다. -/
partial def delabTmInner : DelabM (TSyntax `tm) := do
  let stx ←
    match_expr ← getExpr with
    | Tm.tru => `(tm| $(mkIdent `true):ident)
    | Tm.fls => `(tm| $(mkIdent `false):ident)
    | Tm.zero => `(tm| 0)
    | Tm.succ _ => do
        `(tm| $(mkIdent `succ):ident $(← withAppArg delabTmInner))
    | Tm.pred _ => do
        `(tm| $(mkIdent `pred):ident $(← withAppArg delabTmInner))
    | Tm.isZero _ => do
        `(tm| $(mkIdent `iszero):ident $(← withAppArg delabTmInner))
    | Tm.ite _ _ _ => do
        let c ← withAppFn <| withAppFn <| withAppArg delabTmInner
        let t ← withAppFn <| withAppArg delabTmInner
        let e ← withAppArg delabTmInner
        `(tm| if $c then $t else $e)
    | _ => do
        -- 변수 하나는 이스케이프 기호 `~` 없이 출력하고, 그 밖의 항에는 기호를 남긴다.
        match ← delab with
        | `($i:ident) => `(tm| $i:ident)
        | e => `(tm| ~$e)
  (⟨·⟩) <$> annotateTermInfo ⟨stx.raw⟩

open Lean PrettyPrinter Delaborator SubExpr in
-- 키에는 상수의 전체 이름을 쓴다. `Tm`이 `TM` 이름공간 안에 있고, `delab` 속성은 인자의 이름을
-- 찾을 때 현재 이름공간을 고려하지 않기 때문이다.
@[delab app.TM.Tm.tru, delab app.TM.Tm.fls, delab app.TM.Tm.zero,
  delab app.TM.Tm.succ, delab app.TM.Tm.pred, delab app.TM.Tm.isZero,
  delab app.TM.Tm.ite]
partial def delabTm : Delab := whenPPOption getPPNotation do
  guard <| match_expr ← getExpr with
    | Tm.tru => true | Tm.fls => true | Tm.zero => true
    | Tm.succ _ => true | Tm.pred _ => true | Tm.isZero _ => true
    | Tm.ite _ _ _ => true | _ => false
  match ← delabTmInner with
  | `(tm| ~$e) => pure e
  | e => `(<{ $e }>)

/-!
#### 값

값은 `true`, `false` 또는 수 값이다. 수 값은 `0`이거나 다른 수 값에 `succ`를 적용한 것이다.
-/

inductive Tm.IsBValue : Tm → Prop where
  | tru : Tm.IsBValue <{ true }>
  | fls : Tm.IsBValue <{ false }>

inductive Tm.IsNValue : Tm → Prop where
  | zero : Tm.IsNValue <{ 0 }>
  | succ (t : Tm) (h : Tm.IsNValue t) : Tm.IsNValue <{ succ t }>

def Tm.IsValue (t : Tm) : Prop := Tm.IsBValue t ∨ Tm.IsNValue t

/-!
### 연산 의미론

한 걸음 평가 관계를 비형식적으로 쓰면 다음과 같다.

```
             ----------------------------           (ifTrue)
             if true then t₁ else t₂ ⟶ t₁

            -----------------------------           (ifFalse)
            if false then t₁ else t₂ ⟶ t₂

                       t₁ ⟶ t₁'
    ----------------------------------------------  (ifStep)
    if t₁ then t₂ else t₃ ⟶ if t₁' then t₂ else t₃

                       t₁ ⟶ t₁'
                  ------------------                (succStep)
                  succ t₁ ⟶ succ t₁'

                      ----------                    (predZero)
                      pred 0 ⟶ 0

                     IsNValue v
                  -----------------                 (predSucc)
                  pred (succ v) ⟶ v

                       t₁ ⟶ t₁'
                  ------------------                (predStep)
                  pred t₁ ⟶ pred t₁'

                   ---------------                  (isZeroZero)
                   iszero 0 ⟶ true

                     IsNValue v
               -----------------------              (isZeroSucc)
               iszero (succ v) ⟶ false

                       t₁ ⟶ t₁'
                ----------------------              (isZeroStep)
                iszero t₁ ⟶ iszero t₁'
```

아래 형식 규칙에서는 이전과 달리 생성자 안에서도 관계 자체의 표기 `⟶`를 쓴다. 이를 위해 `section`
안에서 `Tm.Step`을 정의하고, 그 안에서 `⟶`에 `set_option hygiene false`를 적용해 생성자가 이
표기법을 쓰게 한다. `section`이 끝나면 앞에서처럼 `scoped notation`을 선언한다.
-/

section
set_option hygiene false in
local notation:40 t:41 " ⟶ " t':41 => Tm.Step t t'
inductive Tm.Step : Tm → Tm → Prop where
  | ifTrue {t₁ t₂ : Tm} : <{ if true then t₁ else t₂ }> ⟶ t₁
  | ifFalse {t₁ t₂ : Tm} : <{ if false then t₁ else t₂ }> ⟶ t₂
  | ifStep {c c' t₂ t₃ : Tm} (h : c ⟶ c') :
      <{ if c then t₂ else t₃ }> ⟶ <{ if c' then t₂ else t₃ }>
  | succStep {t₁ t₁' : Tm} (h : t₁ ⟶ t₁') :
      <{ succ t₁ }> ⟶ <{ succ t₁' }>
  | predZero : <{ pred 0 }> ⟶ <{ 0 }>
  | predSucc {v : Tm} (hv : Tm.IsNValue v) : <{ pred (succ v) }> ⟶ v
  | predStep {t₁ t₁' : Tm} (h : t₁ ⟶ t₁') :
      <{ pred t₁ }> ⟶ <{ pred t₁' }>
  | isZeroZero : <{ iszero 0 }> ⟶ <{ true }>
  | isZeroSucc {v : Tm} (hv : Tm.IsNValue v) :
      <{ iszero (succ v) }> ⟶ <{ false }>
  | isZeroStep {t₁ t₁' : Tm} (h : t₁ ⟶ t₁') :
      <{ iszero t₁ }> ⟶ <{ iszero t₁' }>
end

scoped notation:40 t:41 " ⟶ " t':41 => Tm.Step t t'

/-!
`predSucc`와 `isZeroSucc`에서 `Tm.IsNValue`를 전제로 두어야 평가가 결정적이다. 아래 선택
연습문제에서 증명한다.

`Tm.Step`은 식 전체가 의미 있는지 검사하지 않는다. 다음 축약 단계에서 수행할 연산이 올바른 종류의
피연산자를 받는지만 확인한다. 예를 들어 `succ true`는 한 걸음도 진행할 수 없지만, 얼핏 보아도
비슷하게 앞뒤가 맞지 않는 다음 항은

```
succ (if true then true else true)
```

한 걸음을 진행한 뒤에야 막힌다.

### 정규형과 값

`Tm.Step`을 보면 Smallstep 장의 강한 진행성 정리가 여기서는 성립하지 않는다. 더는 평가할 수 없어
정규형이지만, 가능한 평가 결과로 정의한 값에는 속하지 않는 항이 있다.

이런 항을 막힌 항이라고 한다.
-/

def Tm.IsNormalForm (t : Tm) : Prop := _root_.IsNormalForm Tm.Step t

def Tm.IsStuck (t : Tm) : Prop := Tm.IsNormalForm t ∧ ¬ Tm.IsValue t

/-!
#### 연습문제: 별 2개, 표준 (some_term_is_stuck)
-/

theorem some_term_is_stuck : ∃ t, Tm.IsStuck t := by
  sorry

/-!
이 언어에서 값과 정규형이 완전히 일치하지는 않아도, 값의 집합은 정규형 집합의 부분집합이다.

따라서 정의를 잘못해서 값을 한 걸음 더 평가할 수 있는 경우는 없다.
-/

theorem nvalue_is_nf (t : Tm)
    (h : Tm.IsNValue t) : Tm.IsNormalForm t := by
  induction h with
  | zero => intro hc; obtain ⟨t', hstp⟩ := hc; inversion hstp
  | succ t₀ hn₀ ih =>
      intro hc; obtain ⟨t', hstp⟩ := hc
      inversion hstp with
      | succStep t₁' h => apply ih; exists t₁'

/-!
#### 연습문제: 별 3개, 표준 (value_is_nf)

힌트. 증명 도중 어떤 항이 수 값이라는 사실을 가지고 귀납법을 써야 한다. 항 자체에 대한 귀납법과 그
항이 수 값이라는 증거에 대한 귀납법 모두 가능하지만, 한쪽 증명이 훨씬 짧다. 연습 삼아 두 방법을
모두 시도해 보자.
-/

theorem value_is_nf (t : Tm)
    (h : Tm.IsValue t) : Tm.IsNormalForm t := by
  sorry

/-!
힌트에서 말한 다른 방법은 항이 수 값이라는 증거 대신 항 자체에 귀납법을 적용한다. 같은 사실을
증명하지만 위의 `nvalue_is_nf`를 이용하는 방법보다 조금 길다.
-/

theorem value_is_nf' (t : Tm)
    (h : Tm.IsValue t) : Tm.IsNormalForm t := by
  sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (step_deterministic)

`value_is_nf`(여기서는 `nvalue_is_nf`)를 이용해 `Tm.Step` 관계도 결정적임을 보이자.
-/

theorem step_deterministic : Deterministic Tm.Step := by
  sorry

/-!
#### 퀴즈

다음 항은 막혀 있는가?

```
iszero (if true then (succ 0) else 0)
```

- (A) 그렇다
- (B) 아니다

#### 퀴즈

이 항은 어떤가? 막혀 있는가?

```
if (succ 0) then true else false
```

- (A) 그렇다
- (B) 아니다

#### 퀴즈

이 항은 어떤가? 막혀 있는가?

```
succ (succ 0)
```

- (A) 그렇다
- (B) 아니다

#### 퀴즈

이 항은 어떤가? 막혀 있는가?

```
succ (if true then true else true)
```

- (A) 그렇다
- (B) 아니다

힌트. `Tm.Step`은 식 전체가 의미 있는지 따지지 않고, 바로 다음 축약 단계의 연산이 올바른 종류의
피연산자를 받는지만 확인한다.

*선택 학습: 한 걸음 평가 관계를 연습하기에 좋지만 이 장의 주된 논의와는 별개다.* 기존 규칙을 바꾼
평가 관계 `⇢`와 그 관계에 대응하는 한 걸음 평가 *함수*를 정의한다.

`predSucc`와 `isZeroSucc`에서 `Tm.IsNValue` 전제를 뺀 한 걸음 평가 관계를 `t ⇢ t'`라고 쓰자.
그러면 `t`가 수 값이 아니어도 `pred (succ t)`와 `iszero (succ t)`를 평가할 수 있다. 표기법은
`Tm.Step`과 같은 방식으로 정의하지만, 이제 두 규칙은 전제를 받지 않는다.
-/

section
set_option hygiene false in
local notation:40 t:41 " ⇢ " t':41 => Tm.AltStep t t'
inductive Tm.AltStep : Tm → Tm → Prop where
  | ifTrue {t₁ t₂ : Tm} : <{ if true then t₁ else t₂ }> ⇢ t₁
  | ifFalse {t₁ t₂ : Tm} : <{ if false then t₁ else t₂ }> ⇢ t₂
  | ifStep {t₁ t₁' t₂ t₃ : Tm} : t₁ ⇢ t₁' →
      <{ if t₁ then t₂ else t₃ }> ⇢ <{ if t₁' then t₂ else t₃ }>
  | succStep {t₁ t₁' : Tm} : t₁ ⇢ t₁' → <{ succ t₁ }> ⇢ <{ succ t₁' }>
  | predZero : <{ pred 0 }> ⇢ <{ 0 }>
  | predSucc {t₁ : Tm} : <{ pred (succ t₁) }> ⇢ t₁
  | predStep {t₁ t₁' : Tm} : t₁ ⇢ t₁' → <{ pred t₁ }> ⇢ <{ pred t₁' }>
  | isZeroZero : <{ iszero 0 }> ⇢ <{ true }>
  | isZeroSucc {t₁ : Tm} : <{ iszero (succ t₁) }> ⇢ <{ false }>
  | isZeroStep {t₁ t₁' : Tm} : t₁ ⇢ t₁' →
      <{ iszero t₁ }> ⇢ <{ iszero t₁' }>
end

scoped notation:40 t:41 " ⇢ " t':41 => Tm.AltStep t t'

/-!
이 관계에 관한 몇 가지 질문과 답을 살펴보자.

- `⇢`는 결정적인가? 즉, `∀ t t' t'', t ⇢ t' → t ⇢ t'' → t' = t''`인가?

  아니다. `pred (succ (pred 0))`에 `predSucc`를 적용하면 `pred 0`이 된다. 한편 `pred 0 ⇢ 0`이므로
  `predStep`을 적용하면 `pred (succ 0)`도 된다.

- 모든 `Tm.Step` 정규형은 `⇢`의 정규형인가?

  아니다. `pred (succ true)`는 `Tm.Step`에서 막힌다. 반면 `⇢`의 `predSucc`에는 `Tm.IsNValue`
  전제가 없으므로 `true`로 진행한다.

- 모든 `⇢` 정규형은 `Tm.Step`의 정규형인가?

  그렇다. `Tm.Step`은 `⇢`의 부분 관계이므로 `⇢`에서 더 진행할 수 없는 항은 `Tm.Step`에서도 진행할
  수 없다.

- `Tm.Step`을 여러 번 적용해서 도달할 수 있는 값에는 `⇢`를 여러 번 적용해서도 도달할 수 있는가?

  그렇다. 앞에서 본 부분 관계의 성질 때문이다.

- 그 역도 성립하는가?

  아니다. `iszero (succ true)`는 `⇢`에서 값 `false`에 도달하지만 `Tm.Step`에서는 막힌다.

함수로도 항을 `⇢`에 따라 한 걸음 평가할 수 있다. 항이 `⇢`의 정규형이면 `none`을 반환한다. `⇢`는
결정적이지 않으므로 함수는 가능한 걸음 가운데 하나를 골라야 하는데, 여기서는 부분항부터 축약한다.
이 장에서 줄곧 관계로 다뤘던 한 걸음 평가를 함수로 살펴볼 기회다.
-/

def alt_simplify_step (t : Tm) : Option Tm :=
  match t with
  | <{ if t₁ then t₂ else t₃ }> =>
      match alt_simplify_step t₁ with
      | some t₁' => some <{ if t₁' then t₂ else t₃ }>
      | none =>
        match t₁ with
        | <{ true }>  => some t₂
        | <{ false }> => some t₃
        | _           => none
  | <{ succ t₁ }> =>
      match alt_simplify_step t₁ with
      | some t₁' => some <{ succ t₁' }>
      | none     => none
  | <{ pred t₁ }> =>
      match alt_simplify_step t₁ with
      | some t₁' => some <{ pred t₁' }>
      | none =>
        match t₁ with
        | <{ 0 }>       => some <{ 0 }>
        | <{ succ t₂ }> => some t₂
        | _             => none
  | <{ iszero t₁ }> =>
      match alt_simplify_step t₁ with
      | some t₁' => some <{ iszero t₁' }>
      | none =>
        match t₁ with
        | <{ 0 }>       => some <{ true }>
        | <{ succ t₂ }> => some <{ false }>
        | _             => none
  | _ => none

/-!
`pred (succ true)`는 `Tm.Step`에서 막히지만 `IsNValue` 전제를 없앤 `⇢`에서는 한 걸음 진행한다.
-/

example :
    alt_simplify_step <{ pred (succ true) }> = some <{ true }> := by
  rfl
example :
    alt_simplify_step <{ if true then 0 else succ 0 }> =
      some <{ 0 }> := by
  rfl
example : alt_simplify_step <{ 0 }> = none := by rfl

/-!
### 타입 부여

이 언어에서 막히는 항을 보면 불리언과 수를 애초에 의미를 부여하고 싶지 않은 방식으로 섞어 쓰고
있다. 항과 최종 결과의 타입(수 또는 불리언)을 연결하는 타입 관계를 정의하면 이런 항을 걸러낼 수
있다.

타입 관계 `⊢ t ⦂ τ`는 항과 그 결과의 타입을 연결한다. `⊢ t ⦂ τ`는 “`t`의 타입은 `τ`이다”라고
읽는다. `⊢`는 턴스타일(turnstile)이라 부른다. 항과 타입 사이의 `⦂`는 일반 콜론 `:`과 다른 기호다.
편집기에서 Lean 입력 약어 `\tc` 뒤에 공백을 입력하면 된다. 뒤에서는 턴스타일 왼쪽에 문맥을 하나
이상 적는 타입 관계도 본다. 지금은 문맥이 항상 비어 있다.

```
           -------------         (tru)
           ⊢ true ⦂ Bool

          --------------         (fls)
          ⊢ false ⦂ Bool

            ⊢ t₁ ⦂ Bool
             ⊢ t₂ ⦂ τ
             ⊢ t₃ ⦂ τ
    ---------------------------  (ite)
    ⊢ if t₁ then t₂ else t₃ ⦂ τ

             ---------           (zero)
             ⊢ 0 ⦂ Nat

            ⊢ t₁ ⦂ Nat
          ---------------        (succ)
          ⊢ succ t₁ ⦂ Nat

            ⊢ t₁ ⦂ Nat
          ---------------        (pred)
          ⊢ pred t₁ ⦂ Nat

            ⊢ t₁ ⦂ Nat
        ------------------       (isZero)
        ⊢ iszero t₁ ⦂ Bool
```

형식 규칙은 다음과 같다.

타입 판단은 `<{ ⊢ t ⦂ T }>`처럼 전체를 `<{ … }>`로 감싼다. 항은 대상 언어 문법으로 쓰므로 변수
앞에 별도 표시나 안쪽 `<{ }>`가 필요 없다. 타입은 `Bool`이나 `Nat`로 쓰고, 타입 변수는 그대로 끼워
넣으며 `~T`로 Lean의 `Ty`를 쓸 수 있다. `Tm.Step`과 마찬가지로 타입 관계를 정의할 때도 그 관계의
표기법을 쓴다. 표기법을 어떻게 정의하는지는 아래에서 설명한다.
-/

inductive Ty where
  | bool
  | nat

syntax:max "<{ " "⊢ " tm " ⦂ " ident " }>" : term
syntax:max "<{ " "⊢ " tm " ⦂ " "~" term:max " }>" : term

/-!
(이 부분은 건너뛰어도 된다.) `section` 안에서 `set_option hygiene false`로 표기법을 정의하면
매크로가 만들어 낸 이름 `Tm.HasType`이 지금 정의하는 관계를 가리킨다. 관계를 정의한 직후에는
실제로 사용할 수 있도록 같은 규칙을 `local` 없이, 매크로 위생을 켠 채 다시 선언한다. `⟶`와 달리 이
판단은 사용자 정의 구문 범주 `tm`에 의존하므로 `notation` 대신 `syntax`와 `macro_rules`를 써야
한다. 판단을 원래 표기로 출력하려면 `app_unexpander`도 필요하다.
-/

section
set_option hygiene false in
local macro_rules
  | `(<{ ⊢ $t ⦂ $T:ident }>) =>
      match T.getId.toString with
      | "Bool" => `(Tm.HasType <{ $t }> Ty.bool)
      | "Nat"  => `(Tm.HasType <{ $t }> Ty.nat)
      | _      => `(Tm.HasType <{ $t }> $T)
  | `(<{ ⊢ $t ⦂ ~$T }>) => `(Tm.HasType <{ $t }> $T)

/-!
위 표기법을 사용한 실제 정의다.
-/

inductive Tm.HasType : Tm → Ty → Prop where
  | tru : <{ ⊢ true ⦂ Bool }>
  | fls : <{ ⊢ false ⦂ Bool }>
  | ite {t₁ t₂ t₃ : Tm} {τ : Ty}
      (h₁ : <{ ⊢ t₁ ⦂ Bool }>)
      (h₂ : <{ ⊢ t₂ ⦂ τ }>)
      (h₃ : <{ ⊢ t₃ ⦂ τ }>) :
      <{ ⊢ if t₁ then t₂ else t₃ ⦂ τ }>
  | zero : <{ ⊢ 0 ⦂ Nat }>
  | succ {t₁ : Tm} (h : <{ ⊢ t₁ ⦂ Nat }>) : <{ ⊢ succ t₁ ⦂ Nat }>
  | pred {t₁ : Tm} (h : <{ ⊢ t₁ ⦂ Nat }>) : <{ ⊢ pred t₁ ⦂ Nat }>
  | isZero {t₁ : Tm} (h : <{ ⊢ t₁ ⦂ Nat }>) : <{ ⊢ iszero t₁ ⦂ Bool }>

/-!
(이 부분은 건너뛰어도 된다.) 구역 밖에서 사용할 수 있도록 매크로 위생을 켜고 같은 규칙을 다시
선언한다.
-/

macro_rules
  | `(<{ ⊢ $t ⦂ $T:ident }>) =>
      match T.getId.toString with
      | "Bool" => `(Tm.HasType <{ $t }> Ty.bool)
      | "Nat"  => `(Tm.HasType <{ $t }> Ty.nat)
      | _      => `(Tm.HasType <{ $t }> $T)
  | `(<{ ⊢ $t ⦂ ~$T }>) => `(Tm.HasType <{ $t }> $T)

/-!
마지막으로 `delabTy`와 역확장기(unexpander)는 `Ty`와 `Tm.HasType` 값을 `Bool`, `Nat`,
`<{ ⊢ … ⦂ … }>` 표기로 되돌려 출력한다.
-/

open Lean PrettyPrinter Delaborator SubExpr in
@[delab app.TM.Ty.bool, delab app.TM.Ty.nat]
def delabTy : Delab := whenPPOption getPPNotation do
  match_expr ← getExpr with
  | Ty.bool => `($(mkIdent `Bool):ident)
  | Ty.nat  => `($(mkIdent `Nat):ident)
  | _ => failure

@[app_unexpander Tm.HasType]
def Tm.HasType.unexpand : Lean.PrettyPrinter.Unexpander
  | `($_ <{ $t }> $T:ident) => `(<{ ⊢ $t ⦂ $T }>)
  | `($_ $t:ident $T:ident)  => `(<{ ⊢ $(⟨t.raw⟩) ⦂ $T }>)
  | `($_ $t $T)              => `(<{ ⊢ ~$t ⦂ ~$T }>)
  | _ => throw ()
end

/-!
타입 유도는 규칙을 하나씩 차례로 적용해 만든다. 다음은 규칙마다 전술 한 단계를 써서 증명한 예와
같은 유도를 증명항 하나로 쓴 예다.
-/

example : <{ ⊢ if false then 0 else succ 0 ⦂ Nat }> := by
  apply Tm.HasType.ite
  · apply Tm.HasType.fls
  · apply Tm.HasType.zero
  · apply Tm.HasType.succ
    apply Tm.HasType.zero

example : <{ ⊢ if false then 0 else succ 0 ⦂ Nat }> := by
  exact .ite .fls .zero (.succ .zero)

/-!
항의 형태마다 적용할 수 있는 타입 규칙이 정확히 하나이므로 이런 유도는 Lean이 스스로 찾을 수도
있다. `repeat constructor`는 맞는 생성자를 찾아 반복해서 적용한다.
-/

example : <{ ⊢ if false then 0 else succ 0 ⦂ Nat }> := by
  repeat constructor

/-!
타입 관계는 보수적인 정적 근사라는 점에 주목하자. 항을 실제로 축약하는 과정은 살펴보지 않으므로,
특히 정규형이 무엇인지 구해서 그 타입을 계산하지 않는다. 다음 두 예에서는 조건에 따라 어느 분기로
갈지 이미 정해져 있지만 그래도 타입을 붙일 수 없다. 두 증명 모두 타입 유도가 있다고 가정하고
역전을 두 번 적용한다. 첫 번째 역전으로 타입이 맞지 않는 분기에 관한 전제를 꺼내고, 두 번째
역전으로 그 전제를 증명할 규칙이 없음을 확인한다.
-/

example : ¬ <{ ⊢ if false then 0 else true ⦂ Bool }> := by
  intro hc; inversion hc with | ite h₁ h₂ h₃ => inversion h₂

example :
    ¬ <{ ⊢ if iszero (succ 0) then succ false else true ⦂ Bool }> :=
  by intro hc; inversion hc with | ite h₁ h₂ h₃ => inversion h₂

/-!
#### 연습문제: 별 1개, 표준, 선택 (succ_hastype_nat__hastype_nat)
-/

example (t : Tm) (h : <{ ⊢ succ t ⦂ Nat }>) : <{ ⊢ t ⦂ Nat }> := by
  sorry

/-!
### 표준형

다음 두 보조정리는 불리언 값과 수 값의 정의가 타입 관계와 일치함을 보여 준다. 타입이 올바른 값
가운데 타입이 `Bool`인 것은 불리언 값이고 `Nat`인 것은 수 값이다.
-/

theorem bool_canonical (t : Tm) (hT : <{ ⊢ t ⦂ Bool }>)
    (hv : Tm.IsValue t) : Tm.IsBValue t := by
  inversion hv with
  | inl hb => exact hb
  | inr hn => cases hn with
    | zero => inversion hT
    | succ t₀ h => inversion hT

theorem nat_canonical (t : Tm) (hT : <{ ⊢ t ⦂ Nat }>)
    (hv : Tm.IsValue t) : Tm.IsNValue t := by
  cases hv with
  | inl hb => inversion hb <;> inversion hT
  | inr hn => exact hn

/-!
### 진행성

타입 관계에는 중요한 성질 두 가지가 있다.

첫째, 타입이 올바른 정규형은 막히지 않는다. 같은 뜻으로, 타입이 올바른 항은 이미 값이거나 적어도
한 걸음은 평가할 수 있다. 이를 진행성이라고 한다.

#### 연습문제: 별 3개, 표준 (finish_progress)

`progress`의 형식 증명을 완성하자. 먼저 다음 연습문제의 비형식적 증명에서 이미 주어진 부분을
이해해 두면 시간을 많이 아낄 수 있다. `ite`의 경우는 미리 증명해 두었으니 마지막의
`| _ => sorry`를 나머지 경우로 바꾸면 된다.
-/

theorem progress (t : Tm) (τ : Ty) (hT : <{ ⊢ t ⦂ τ }>) :
    Tm.IsValue t ∨ ∃ t', t ⟶ t' := by
  induction hT with
  | ite h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
      right
      cases ih₁ with
      | inl hv =>
          -- `t₁`은 값이다
          cases bool_canonical _ h₁ hv with
          | tru => exact ⟨_, .ifTrue⟩
          | fls => exact ⟨_, .ifFalse⟩
      | inr hs =>
          -- `t₁`이 한 걸음 진행할 수 있다
          obtain ⟨t₁', hs⟩ := hs
          exact ⟨_, .ifStep hs⟩
  | _ => sorry

/-!
#### 퀴즈

여기서 정의한 진행성과 Smallstep 장의 강한 진행성은 어떤 관계인가?

(A) 둘은 같은 뜻이다.

(B) 진행성이 강한 진행성을 함의한다.

(C) 강한 진행성이 진행성을 함의한다.

(D) 아무 관계가 없다.

(E) 모르겠다.

#### 연습문제: 별 3개, 심화, 선택 (finish_progress_informal)

이에 대응하는 비형식적 증명을 완성하자.

정리. `⊢ t ⦂ T`이면 `t`는 값이거나 어떤 `t'`에 대해 `t ⟶ t'`이다.

증명. `⊢ t ⦂ T`의 유도에 귀납법을 적용한다.

- 유도의 마지막 규칙이 `ite`라면 `t = if t₁ then t₂ else t₃`이고 `⊢ t₁ ⦂ Bool`, `⊢ t₂ ⦂ T`,
  `⊢ t₃ ⦂ T`이다. 귀납 가설에 따라 `t₁`은 값이거나 어떤 `t₁'`로 한 걸음 진행한다.
  - `t₁`이 값이라면 표준형 보조정리와 `⊢ t₁ ⦂ Bool`에 따라 불리언 값(`Tm.IsBValue`)이다. 따라서
    `true`이거나 `false`이다. `t₁ = true`이면 `ifTrue`에 따라 `t`가 `t₂`로, `t₁ = false`이면
    `ifFalse`에 따라 `t₃`로 진행한다. 어느 쪽이든 보이려던 대로 `t`가 한 걸음 진행한다.
  - `t₁`이 한 걸음 진행할 수 있다면 `ifStep`에 따라 `t`도 진행할 수 있다.

Smallstep 장의 강한 진행성 정리에서는 모든 정규형이 값이었다. 이 언어에는 막힌 항도 있지만, 타입이
올바르지 않을 때만 막힌다는 점에서 이번 정리가 더 흥미롭다.

#### 퀴즈

잠시 복습해 보자. 이 장 처음에 정의한 언어에서 다음 주장은 참인가?

- 타입이 올바른 모든 정규형은 값이다.

- (A) 참
- (B) 거짓

#### 퀴즈

이 언어에서 다음 주장은 참인가?

- 모든 값은 정규형이다.

- (A) 참
- (B) 거짓

#### 퀴즈

이 언어에서 다음 주장은 참인가?

- 한 걸음 축약 관계는 부분 함수이다. 즉, 결정적이다.

- (A) 참
- (B) 거짓

#### 퀴즈

이 언어에서 다음 주장은 참인가?

- 한 걸음 축약 관계는 전함수이다.

- (A) 참
- (B) 거짓

### 타입 보존

둘째, 타입이 올바른 항을 한 걸음 평가하면 결과도 같은 타입을 갖는 올바른 항이다.

#### 연습문제: 별 2개, 표준 (finish_preservation)

`preservation`의 형식 증명을 완성하자. 이번에도 먼저 다음 연습문제에 주어진 비형식적 증명의 일부를
이해하고 시작하자. 여기서도 `ite`의 경우는 미리 증명해 두었다. 각 경우에서 한 걸음 진행한 결과를
모두 고려해야 하므로 `t'`을 일반화했다는 점에 주목하자.
-/

theorem preservation (t t' : Tm) (τ : Ty) (hT : <{ ⊢ t ⦂ τ }>)
    (he : t ⟶ t') : <{ ⊢ t' ⦂ τ }> := by
  induction hT generalizing t' with
  | ite h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
      cases he with
      | ifTrue => exact h₂
      | ifFalse => exact h₃
      | ifStep hs => exact .ite (ih₁ _ hs) h₂ h₃
  | _ => sorry

/-!
#### 연습문제: 별 3개, 심화, 선택 (finish_preservation_informal)

다음 비형식적 증명을 완성하자.

정리. `⊢ t ⦂ T`이고 `t ⟶ t'`이면 `⊢ t' ⦂ T`이다.

증명. `⊢ t ⦂ T`의 유도에 귀납법을 적용한다.

- 마지막으로 쓴 규칙이 `ite`라면 `t = if t₁ then t₂ else t₃`이고 `⊢ t₁ ⦂ Bool`, `⊢ t₂ ⦂ T`,
  `⊢ t₃ ⦂ T`이다.

  작은걸음 축약 규칙을 살펴보자. `t`가 `if ...` 꼴이므로 `t ⟶ t'`를 증명하는 데 썼을 만한 규칙은
  `ifTrue`, `ifFalse`, `ifStep`뿐이다.

  - 마지막 규칙이 `ifTrue`라면 `t' = t₂`이다. 이미 `⊢ t₂ ⦂ T`를 알고 있으므로 증명이 끝난다.
  - 마지막 규칙이 `ifFalse`라면 `t' = t₃`이다. 이미 `⊢ t₃ ⦂ T`를 알고 있으므로 증명이 끝난다.
  - 마지막 규칙이 `ifStep`이면 `t' = if t₁' then t₂ else t₃`이고 `t₁ ⟶ t₁'`이다.
    `⊢ t₁ ⦂ Bool`이므로 귀납 가설에 따라 `⊢ t₁' ⦂ Bool`이다. 이제 `ite`를 적용하면 원하는
    `⊢ if t₁' then t₂ else t₃ ⦂ T`를 얻는다.

#### 연습문제: 별 3개, 표준 (preservation_alternate_proof)

이번에는 평가 유도에 대한 귀납법으로 같은 성질을 증명하자. 위 증명의 첫 몇 줄을 꼼꼼히 읽고 각
줄이 무슨 일을 하는지 살펴보자. 이번 증명도 비슷하게 시작하지만 준비 과정이 완전히 같지는 않다.
-/

theorem preservation' (t t' : Tm) (τ : Ty) (hT : <{ ⊢ t ⦂ τ }>)
    (he : t ⟶ t') : <{ ⊢ t' ⦂ τ }> := by
  sorry

/-!
타입 보존을 주어 축약(subject reduction)이라고도 한다. 타입 판단을 문장으로 보면 항이 주어이고
타입이 술어인데, 이 정리는 그 주어를 축약했을 때 무슨 일이 일어나는지를 말해 주기 때문이다.

### 타입 건전성

진행성과 타입 보존을 합치면 타입이 올바른 항은 결코 막힌 상태에 이르지 않는다는 결론을 얻는다.
-/

def Tm.MultiStep (t₁ t₂ : Tm) : Prop := Multi Tm.Step t₁ t₂

scoped notation:40 t₁:41 " ⟶* " t₂:41 => Tm.MultiStep t₁ t₂

theorem soundness (t t' : Tm) (τ : Ty) (hT : <{ ⊢ t ⦂ τ }>)
    (hm : t ⟶* t') : ¬ Tm.IsStuck t' := by
  induction hm generalizing τ with
  | refl a =>
      intro hst; obtain ⟨hnf, hnv⟩ := hst
      cases progress a τ hT with
      | inl hv => exact hnv hv
      | inr hs => exact hnf hs
  | step a b c h₁ h₂ ih => exact ih τ (preservation a b τ hT h₁)

/-!
#### 퀴즈

축약 관계에 다음 두 규칙을 추가한다고 하자.

```
| predTrue  : pred true  ⟶ pred false
| predFalse : pred false ⟶ pred true
```

두 규칙을 추가한 뒤에도 다음 중 어떤 성질이 성립하는가? 그렇다면 1, 아니라면 2를 고르자.

- `Tm.Step`의 결정성
- 진행성
- 타입 보존

#### 퀴즈

이번에는 타입 관계에 다음 규칙을 추가한다고 하자.

```
| ifFunny : ⊢ t₂ ⦂ Nat → ⊢ if true then t₂ else t₃ ⦂ Nat
```

이 규칙을 추가한 뒤에도 다음 중 어떤 성질이 성립하는가?

- `Tm.Step`의 결정성
- 진행성
- 타입 보존

## 추가 연습문제

#### 연습문제: 별 3개, 표준, 특히 유용 (subject_expansion)

주어 축약의 역인 주어 확장(subject expansion)도 성립할까? 다시 말해 `t ⟶ t'`이고 `⊢ t' ⦂ T`이면
언제나 `⊢ t ⦂ T`인가? 참이면 증명하고 거짓이면 반례를 들자.
-/

theorem subject_expansion :
    (∀ (t t' : Tm) (τ : Ty), t ⟶ t' ∧ <{ ⊢ t' ⦂ τ }> → <{ ⊢ t ⦂ τ }>)
    ∨ ¬ (∀ (t t' : Tm) (τ : Ty),
          t ⟶ t' ∧ <{ ⊢ t' ⦂ τ }> → <{ ⊢ t ⦂ τ }>) := by
  sorry

end TM

/-!
다음은 사고 연습문제다. 각 변경에 대해 결정성, 진행성, 타입 보존 중 무엇이 여전히 성립하는지
밝히고, 깨지는 성질에는 반례를 들자. 완성할 Lean 코드는 없다.

#### 연습문제: 별 2개, 표준 (variation1)

타입 관계에 다음 규칙을 추가한다고 하자.

```
succBool : ⊢ t ⦂ Bool → ⊢ succ t ⦂ Bool
```

규칙을 추가한 뒤에도 다음 중 어떤 성질이 성립하는가? 각각에 대해 “여전히 성립한다” 또는 “성립하지
않는다”라고 쓰고, 성립하지 않으면 반례를 들자.

- `Tm.Step`의 결정성
- 진행성
- 타입 보존

#### 연습문제: 별 2개, 표준 (variation2)

대신 `Tm.Step` 관계에 다음 규칙을 추가한다고 하자.

```
funny1 : if true then t₂ else t₃ ⟶ t₃
```

이 규칙을 추가하면 앞의 성질 중 무엇이 성립하지 않게 되는가? 각각에 대해 반례를 들자.

#### 연습문제: 별 2개, 표준, 선택 (variation3)

이번에는 다음 규칙을 추가한다고 하자.

```
funny2 : t₂ ⟶ t₂' → if t₁ then t₂ else t₃ ⟶ if t₁ then t₂' else t₃
```

이 규칙을 추가하면 앞의 성질 중 무엇이 성립하지 않게 되는가? 각각에 대해 반례를 들자.

#### 연습문제: 별 2개, 표준, 선택 (variation4)

이번에는 다음 규칙을 추가한다고 하자.

```
funny3 : pred false ⟶ pred (pred false)
```

이 규칙을 추가하면 앞의 성질 중 무엇이 성립하지 않게 되는가? 각각에 대해 반례를 들자.

#### 연습문제: 별 2개, 표준, 선택 (variation5)

이번에는 다음 규칙을 추가한다고 하자.

```
funny4 : ⊢ 0 ⦂ Bool
```

이 규칙을 추가하면 앞의 성질 중 무엇이 성립하지 않게 되는가? 각각에 대해 반례를 들자.

#### 연습문제: 별 2개, 표준, 선택 (variation6)

이번에는 다음 규칙을 추가한다고 하자.

```
funny5 : ⊢ pred 0 ⦂ Bool
```

이 규칙을 추가하면 앞의 성질 중 무엇이 성립하지 않게 되는가? 각각에 대해 반례를 들자.

#### 연습문제: 별 3개, 표준, 선택 (more_variations)

앞의 예를 따라 직접 몇 가지 문제를 만들어 보자. 정의를 바꿔서 다른 성질은 유지하면서 한 가지
성질만 깨뜨릴 수 있는지 생각해 보자.

#### 연습문제: 별 1개, 표준 (remove_pred0)

`predZero`는 다소 직관에 어긋난다. `0`의 직전 수를 `0`으로 정의하는 대신 아예 정의하지 않는 편이
자연스러워 보일 수 있다. `Tm.Step`에서 이 규칙만 빼면 그렇게 되는가? 다른 곳에 문제는 생기지
않을까?

#### 연습문제: 별 4개, 심화 (prog_pres_bigstep)

평가 관계를 큰걸음 방식으로 정의했다고 하자. 이에 맞는 진행성과 타입 보존의 명제를 각각 서술하자.
증명할 필요는 없다.

두 명제에는 어떤 한계가 있는가? 종료하지 않는 프로그램도 허용하는가? 진행성과 타입 보존을 서술할
때 작은걸음 의미론을 선호할 만한 이유는 무엇인가?
-/

/-!
원본: 『Software Foundations in Lean』 학생용 판 리비전 57ee1a8
(https://github.com/plclub/sf-in-lean).
-/
