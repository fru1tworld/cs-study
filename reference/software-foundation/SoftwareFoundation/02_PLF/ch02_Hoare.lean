import SoftwareFoundation.«02_PLF».Support.LF.CustomTactics
import SoftwareFoundation.«02_PLF».Support.HL.Imp

import SoftwareFoundation.«02_PLF».Support.SFLCompat

/-!
# 호어 논리 1부

이 장의 Lean 본문과 코드는 _Software Foundations_의
[Lean 학생판](https://www.engineering.upenn.edu/~cis5000/current/sf-lean/hl/sf-hl-lean.zip)을 바탕으로 한다
(`Support/LICENSE`와 `Support/NOTICE` 참고).

_Software Foundations_ 1권 _Logical Foundations_의 마지막 장에서는 강의 앞부분에서 익힌 수학적
도구로 작은 프로그래밍 언어 Imp의 이론을 살펴보기 시작했다.

  - Imp의 *추상 구문 트리*를 나타내는 타입과 프로그램의 *연산 의미론*을 규정하는 *평가 관계*를
    정의했다. 이 관계는 상태에서 상태로 가는 부분 함수다.

    Imp는 작은 언어지만 변경 가능한 상태와 흔히 쓰는 제어 구조를 갖췄다. C, C++, Java 같은
    언어에서도 핵심이 되는 기능들이다.

  - 여러 *메타이론적 성질*을 증명했다. 여기서 ‘메타’는 개별 프로그램이 아니라 언어 전체에 관한
    성질이라는 뜻이다. 다음이 그 예다.

      - 평가 결과의 결정성
      - 같은 개념을 서로 다르게 정의했을 때의 동치성. 예를 들어 산술식 평가는 함수로 정의해도 관계로
        정의해도 결과가 같다.
      - 특정 부류의 프로그램이 반드시 종료한다는 성질
      - 여러 유용한 프로그램 변환의 정확성. 여기서 정확성이란 변환이 프로그램의 의미를 보존한다는
        뜻이다.
      - 프로그램 간의 동작 동치(`Equiv` 장)

여기까지만 해도 프로그래밍 언어와 그 기능을 수학적으로 엄밀하면서도 유연하게 정의하고 논의할
도구를 갖췄다. 또 이 도구로 언어 설계자와 컴파일러 개발자, 사용자 모두가 궁금해할 핵심 성질을
증명했다. 그중에는 우리가 언어를 이해하는 데 너무나 기본적이어서 굳이 ‘정리’라고 의식하지 않는
성질도 많다. 하지만 직관적으로 당연해 보이는 성질이 알고 보면 미묘할 수 있고, 미처 눈치채지 못한
부분에서 틀리기도 한다.

이 책 뒷부분에서 *타입*과 *타입 건전성*을 다룰 때 언어 전체의 메타이론적 성질로 돌아온다. 이
장에서는 시선을 개별 프로그램으로 돌려, 한 프로그램이 우리가 의도한 대로 동작하는지 살펴보자.

이 장의 목표는 간단한 *프로그램 검증*에 필요한 도구를 마련하는 것이다. Imp의 엄밀한 정의를
사용해 개별 프로그램이 그 동작에 관한 명세를 만족함을 형식적으로 증명한다.

이를 위해 *플로이드-호어 논리*, 줄여서 *호어 논리*라고 부르는 추론 체계를 만든다. Imp의 각
구문에 일반적인 ‘증명 규칙’을 하나씩 대응시켜, 구문을 조합해 프로그램을 만들듯 각 부분의 증명을
조합해 프로그램 전체의 정확성을 증명한다.

호어 논리는 1960년대에 등장했으며 지금도 활발히 연구되고 있다. 학계와 산업계에서 실제 소프트웨어
시스템을 명세하고 검증하는 많은 도구가 호어 논리를 바탕으로 한다.

호어 논리는 두 가지 아이디어를 결합한다. 프로그램의 *명세*를 자연스럽게 쓰는 표기법과,
프로그램이 그 명세를 만족한다는 사실을 보이는 *구조적 증명 기법*이다. 여기서 ‘구조적’이라는 말은
증명의 구조가 대상 프로그램의 구조를 그대로 따른다는 뜻이다.

## 단언

*단언*은 프로그램의 메모리 상태에 관한 논리적 주장이다. 형식적으로는 `State`에 대한 술어다.
-/

open scoped Com MyGetElem KVPair
open Com

abbrev Assertion := State → Prop

/-!
예를 들어 다음과 같다.

  - `fun st => st[X] = 3`은 `X`의 값이 `3`인 상태 `st`에서 성립한다.
  - `fun st => True`는 모든 상태에서 성립한다.
  - `fun st => False`는 어떤 상태에서도 성립하지 않는다.

#### 연습문제: 별 1개, 표준, 선택 (assertions)

다음 단언을 영어 또는 자신에게 익숙한 자연어로 풀어 써 보자. 각 단언이 어떤 상태에서 성립하는지
설명하면 된다.
-/

namespace ExAssertions
def assertion1 : Assertion := fun st => st[X] ≤ st[Y]
def assertion2 : Assertion :=
  fun st => st[X] = 3 ∨ st[X] ≤ st[Y]
def assertion3 : Assertion :=
  fun st => st[Z] * st[Z] ≤ st[X] ∧
            ¬ ((st[Z] + 1) * (st[Z] + 1) ≤ st[X])
def assertion4 : Assertion :=
  fun st => st[Z] = max st[X] st[Y]

-- 여기에 작성한다.

end ExAssertions

/-!
### 단언의 표기법

이렇게 단언을 적으면 두 가지 이유로 표기가 번거롭다. 첫째, 모든 단언이 `fun st => `로 시작한다.
둘째, 단언 안에서 변숫값을 조회하는 데 쓰는 상태는 늘 이 `st`다. 서로 다른 메모리 상태 두 개를
한꺼번에 언급할 일은 거의 없다. 그래서 예제를 비형식적으로 설명할 때는 앞의 `fun st =>`를
생략하고 `st[X]`를 `X`라고만 쓰기로 하자. 예를 들어 다음 식을

```
fun st => st[X] = m
```

이렇게 줄여 쓴다.

```
{{ X = m }}
```

여기서 겹중괄호 `{{`와 `}}`는 단언의 범위를 표시한다. 아래 예제에서도 이 표기를 볼 수 있다.

이 예제에는 호어 논리를 다루는 장 전체에서 적용할 약속이 하나 더 있다. 비형식적으로 쓴 단언에서
`X`, `Y`, `Z` 같은 대문자는 Imp 변수이고, `x`, `y`, `m`, `n` 같은 소문자는 일반 Lean 변수다.
그래서 형식적 표현으로 옮길 때 `X`는 `st[X]`로 바꾸고 `m`은 그대로 둔다.

이 약속을 형식화하려면 일반 명제와 수, `Aexp`를 상태에 대한 함수로 ‘올려야’ 한다. 이를 각각 함수로
쓰면 다음과 같다.
-/

namespace PLF.Hoare

abbrev ArithmeticAssertion := State → Nat

def assert_of_Prop (p : Prop) : Assertion := fun _ => p

def Aexp_of_nat (n : Nat) : ArithmeticAssertion := fun _ => n

def Aexp_of_aexp (a : Aexp) : ArithmeticAssertion := fun st => a.eval st

end PLF.Hoare

/-!
이 함수들을 직접 적용하지는 않는다. 명령을 쓰는 `imp { … }` 표기처럼 구문을 조금 손보면 이 변환을
자동으로 넣을 수 있다. `{{ _ }}` 안에 등장하는 `Aexp`, 수, `Prop`은 자동으로 `Assertion`의 일부로
해석된다.

표기법의 세부 구현까지 이해할 필요는 없다. 아래에서 선택이라고 표시한 부분은 건너뛰어도 된다.

**선택 세부 사항** (표기법: 단언). 이 부분은 건너뛰어도 된다.
-/

namespace Assertion

open Lean Elab Term Meta Imp.Elab

scoped syntax:max "assn(" ident "; " term ")" : term
scoped syntax:lead "{{" term "}}" : term

-- `: Assertion`은 결과의 타입이 `State → Prop`인지 검사한다.
macro_rules
  | `({{ $t }}) =>
      `((fun st : _root_.State => assn(st; $t) : Assertion))

macro_rules
  | `(assn($st; $t)) => do
    let result ← match t with
      | `(($P)) => ``((assn($st; $P)))
      | `($l = $r) => ``(assn($st; $l) = assn($st; $r))
      | `($l + $r) => ``(assn($st; $l) + assn($st; $r))
      | `($l - $r) => ``(assn($st; $l) - assn($st; $r))
      | `($l * $r) => ``(assn($st; $l) * assn($st; $r))
      | `($l ≤ $r) => ``(assn($st; $l) ≤ assn($st; $r))
      | `($l < $r) => ``(assn($st; $l) < assn($st; $r))
      | `($l ≥ $r) => ``(assn($st; $l) ≥ assn($st; $r))
      | `($l > $r) => ``(assn($st; $l) > assn($st; $r))
      | `($l ∧ $r) => ``(assn($st; $l) ∧ assn($st; $r))
      | `($l ∨ $r) => ``(assn($st; $l) ∨ assn($st; $r))
      | `($l → $r) => ``(assn($st; $l) → assn($st; $r))
      | `($l ↔ $r) => ``(assn($st; $l) ↔ assn($st; $r))
      | `(¬ $p) => ``(¬ assn($st; $p))
      | `($f $args*) => do
        let mut result := f
        for arg in args do
          result ← `($result assn($st; $arg))
        pure result
      | _ => Macro.throwUnsupported
    return withSourceInfoOf t result

elab_rules : term
  | `(assn($st; $t:term)) => do
    let t ← elabTerm t none
    let ty ← whnf (← inferType t)
    tryPostponeIfMVar ty
    let st ← elabTerm st none
    match_expr ty with
    | String => mkAppM ``_root_.MyGetElem.getElem #[st, t]
    | Aexp => mkAppM ``Aexp.eval #[st, t]
    | Bexp => mkAppM ``Bexp.eval #[st, t]
    | _ =>
      match ty with
      | .forallE _ domain body _ =>
        if body.isProp &&
            (← isDefEq domain (mkConst ``_root_.State)) then
          pure <| mkApp t st
        else
          pure t
      | _ => pure t

end Assertion
open scoped Assertion

/-!
_(선택 세부 사항 끝.)_

단언 안에서 함수를 호출하면 각 인수를 현재 상태에서 자동으로 해석한다. 따라서
`{{ f e1 ... en }}`은 `fun st => f (e1 st) ... (en st)`를 뜻한다.

간혹 단언을 Lean 함수로 직접 쓰는 편이 간단하다. 단언 표기 안에 `fun st => …`를 별도 표시 없이
그대로 적을 수 있으며, 단언의 이름도 마찬가지다.

예를 들어 `{{ fun st => ∀ x, st[x] = 0 }}`은 주어진 상태에서 모든 변수의 값이 `0`이라는
단언이다.

(함수를 인수에 *적용해서* 얻은 단언, 예를 들어 `f x y`는 `fun st => f x y st`로 적어야 한다.
그렇지 않으면 단언 표기가 `x`와 `y`를 현재 상태에서 해석하기 때문이다. 이 장 끝의 `havoc`
연습문제에서 그 예를 볼 수 있다.)

**선택 세부 사항** (표기법 구현: 단언 출력). 이 부분은 건너뛰어도 된다. `imp { … }`에서처럼 위 단언 표기는
*입력*에만 적용된다. Lean은 `{{ X ≤ 5 }}`를 읽을 수 있지만 기본적으로 내부의 함수를 출력한다.
아래의 역정교화기(delaborator)는 일반적인 단언을 다시 표기법으로 출력한다. Lean이 본문을
재구성할 수 있는 상태 람다는 `{{ … }}`로 표시하고, 재구성할 수 없으면 `fun st => …`를 그대로
출력한다. 이 람다도 중괄호 안에 직접 쓸 수 있는 형식이다.
아래에 함의, 호어 삼중항, 치환 등 새 표기가 등장할 때마다 곁에 정의한 작은 역정교화기가 해당
표기의 출력도 맡는다. 앞에서처럼 세부 사항을 모두 이해할 필요는 없다.
-/

namespace Assertion.Delab

open Lean PrettyPrinter Delaborator SubExpr Imp.Elab Imp.Delab

private def getAssn (stx : Term) : Term :=
  withSourceInfoOf (canonical := false) stx <| Unhygienic.run do
  match stx with
  | `({{ $P }}) => return P
  | _ => return stx

/--
`assn` 정교화기가 각 부분에 전달한 상태 인수를 걷어 내 단언 본문의 표면 구문을 복원한다. `st[X]`는
`X`, `Aexp.eval st a`는 `a`, `Bexp.eval st b = true`는 `b`, 상태에 적용한 단언 `P st`는 `P`로
출력한다. 상태를 언급하지 않는 부분식은 그대로 출력한다. -/
partial def delabBody (stId : FVarId) : DelabM Term := do
  let e ← getExpr
  if !e.containsFVar stId then
    delab
  else
    match_expr e with
    | MyGetElem.getElem _ _ _ _ st k =>
      guard (st == .fvar stId)
      if let .lit (.strVal s) := k then
        `($(mkIdent (Name.mkSimple s)):ident)
      else
        withAppArg delab
    | Aexp.eval st _ =>
      guard (st == .fvar stId)
      withAppArg delab
    | HAdd.hAdd _ _ _ _ _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) +
        $(← withAppArg (delabBody stId)))
    | HSub.hSub _ _ _ _ _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) -
        $(← withAppArg (delabBody stId)))
    | HMul.hMul _ _ _ _ _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) *
        $(← withAppArg (delabBody stId)))
    | Eq _ l r =>
      -- `Bexp.eval st b = true`는 불 식 `b`에 상태 인수를 전달한 형태다.
      if r.isConstOf ``Bool.true && l.isAppOfArity ``Bexp.eval 2
          && l.appFn!.appArg! == .fvar stId then
        withAppFn <| withAppArg <| withAppArg delab
      else
        `($(← withAppFn <| withAppArg (delabBody stId)) =
          $(← withAppArg (delabBody stId)))
    | Ne _ _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) ≠
        $(← withAppArg (delabBody stId)))
    | LE.le _ _ _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) ≤
        $(← withAppArg (delabBody stId)))
    | LT.lt _ _ _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) <
        $(← withAppArg (delabBody stId)))
    | GE.ge _ _ _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) ≥
        $(← withAppArg (delabBody stId)))
    | GT.gt _ _ _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) >
        $(← withAppArg (delabBody stId)))
    | And _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) ∧
        $(← withAppArg (delabBody stId)))
    | Or _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) ∨
        $(← withAppArg (delabBody stId)))
    | Iff _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) ↔
        $(← withAppArg (delabBody stId)))
    | Not _ =>
      `(¬ $(← withAppArg (delabBody stId)))
    | _ =>
      if e.isArrow then
        `($(← withBindingDomain (delabBody stId)) →
          $(← withBindingBody `h (delabBody stId)))
      else if let .app f v := e then
        if v == .fvar stId && !f.containsFVar stId then
          -- 상태에 적용한 단언 `P st` 또는 상태에 적용한 직접 작성 람다를 처리한다. 다른 식에 상태를 적용한
          -- 경우(예: `Result.normal st`)는 단언이 아니므로 람다 전체를 원래 형태로 출력한다.
          let fty ← Meta.whnfR (← Meta.inferType f)
          guard <| fty.isArrow && fty.bindingBody!.isProp
          guard <|
            ← Meta.isDefEq fty.bindingDomain! (mkConst ``_root_.State)
          if f.isLambda then
            -- 직접 작성한 람다를 적용한 `(fun st' => …) st`는 변수 자리에 구체적인 단언을 치환하면 남는
            -- 식이다. 본문의 `st'` 자리에 `st`를 넣어 출력한다.
            descend (f.bindingBody!.instantiate1 v) 0 (delabBody stId)
          else
            -- 중괄호 안에서 다시 읽어도 의미가 같은 것은 이름과 치환뿐이다. 그 밖의 적용식(예:
            -- `havoc_pre x Q st`)은 인수에 상태가 전달되어 의미가 달라지므로 직접 작성한 형태를 유지한다.
            guard <| f.isFVar || f.isConst || f.isMVar ||
              f.isAppOf `Assertion.subst
            withAppFn delab
        else
          `($(← withAppFn (delabBody stId))
            $(← withAppArg (delabBody stId)))
      else
        failure

/--
`Assertion` 값인 항을 `{{ … }}` 안에서 보이는 형태로 출력한다. 상태 람다에서 암묵적으로 전달된
상태 인수를 걷어 내고, 출력기가 재구성할 수 없으면 단언 표기의 직접 작성 형식인 원래 람다를
쓴다. 본문 맨 앞이 `fun st => (fun st' => …) st`처럼 람다 적용이면 먼저 축약해 직접 작성 형식에
람다가 하나만 남도록 한다. -/
partial def delabAssn : DelabM Term := do
  let e ← getExpr
  if e.isLambda then
    let e := e.updateLambdaE! e.bindingDomain! e.bindingBody!.headBeta
    descend e 0 do
      (withBindingBody' `st (pure ·.fvarId!) fun stId =>
          delabBody stId)
        <|> Delaborator.delab
  else
    delab

/--
단언 자리에 오는 인수를 출력한다. 상태 람다는 `{{ … }}`로 표시하고, 다른 항(이름이 붙은 단언이나
치환)은 그대로 읽을 수 있으므로 감싸지 않는다. -/
def delabAssnArg (i : Nat) : DelabM Term := do
  if (← withNaryArg i getExpr).isLambda then
    `({{ $(← withNaryArg i delabAssn) }})
  else
    withNaryArg i Delaborator.delab

/--
별도 표기 없이 쓴 단언 람다를 `{{ … }}`로 출력한다. 모든 람다에 대해 호출되므로, 바인더가
`State`이고 본문이 출력기가 재구성할 수 있는 명제인 경우만 처리하고 나머지는 빠르게 건너뛴다. -/
@[delab lam]
def delabAssertion : Delab := whenPPOption getPPNotation do
  let e ← getExpr
  guard <| e.isLambda && e.bindingDomain!.isConstOf ``_root_.State
  let P ← withBindingBody' `st (pure ·.fvarId!) fun stId => do
    guard (← Meta.inferType (← getExpr)).isProp
    delabBody stId
  `({{ $P }})

/--
상태에 대한 존재 양화 `∃ st, …`는 `Exists {{ … }}`가 아니라 바인더 형태로 출력한다. 본문을
추상화하면 상태 람다가 되지만 여기서는 단언으로 쓰이지 않기 때문이다. -/
@[delab app.Exists]
def delabExistsState : Delab := whenPPOption getPPNotation do
  let e ← getExpr
  guard <| e.isAppOfArity ``Exists 2
  let lam := e.appArg!
  guard <| lam.isLambda && lam.bindingDomain!.isConstOf ``_root_.State
  withAppArg <| withBindingBodyUnusedName fun x => do
    let x : TSyntax `ident := ⟨x⟩
    let body ← delab
    `(∃ $x:ident, $body)

end Assertion.Delab

/-!
_(선택 세부 사항 끝.)_

### 단언 예제

다음은 새 표기법을 사용한 단언의 예다.
-/

namespace ExamplePrettyAssertions

def assertion1 : Assertion := {{ X = 3 }}
def assertion2 : Assertion := {{ True }}
def assertion3 : Assertion := {{ False }}
def assertion4 : Assertion := {{ True ∨ False }}
def assertion5 : Assertion := {{ X ≤ Y }}
def assertion6 : Assertion := {{ X = 3 ∨ X ≤ Y }}
def assertion7 : Assertion := {{ Z = max X Y }}
def assertion8 : Assertion := {{ Z * Z ≤ X
                                 ∧ ¬ (((Z + 1) * (Z + 1)) ≤ X) }}
def assertion9 : Assertion := {{ Nat.add X Y > max Y X }}

#print assertion8
-- ==> def ExamplePrettyAssertions.assertion8 : Assertion :=
--     {{Z * Z ≤ X ∧ ¬(Z + 1) * (Z + 1) ≤ X}}

end ExamplePrettyAssertions

/-!
### 단언 사이의 함의

어떤 상태 `st`에서든 단언 `P`가 성립할 때마다 `Q`도 성립하면 `P`가 `Q`를 *함의*한다고 하고
`P ↠ Q`라고 쓴다.
-/

def AssertImplies (P Q : Assertion) : Prop :=
  ∀ st : State, P st → Q st

/-!
*단언 사이의 함의* 표기는 Lean에서 흔히 쓰는 함의 표기 `→`와 닮았다.
-/

namespace Assertion
scoped notation:26 P:27 " ↠ " Q:27 => AssertImplies P Q
end Assertion

theorem assertImplies_def {P Q : Assertion} :
    P ↠ Q ↔ ∀ st : State, P st → Q st := by rfl

/-!
(`scoped` 키워드는 이 표기를 `Assertion` 이름 공간이 열려 있는 문맥에서만 사용할 수 있다고
Lean에 알려 준다. 이 장에서는 계속 이 이름 공간을 열어 둔다.)

VS Code에서 `↠`를 입력하려면 `\rr-`를 쓴다.

두 단언이 서로를 함의하는 ‘필요충분조건’ 표기도 쓰게 될 것이다.
-/

def AssertIff (P Q : Assertion) : Prop :=
  (P ↠ Q) ∧ (Q ↠ P)

namespace Assertion
scoped notation:26 P:27 " ↞↠ " Q:27 => AssertIff P Q
end Assertion

theorem assertIff_def {P Q : Assertion} :
    P ↞↠ Q ↔ (P ↠ Q) ∧ (Q ↠ P) := by rfl

/-!
VS Code에서 `↞↠`를 입력하려면 `\llrr` 또는 `\ll-\rr-`를 쓴다.

**선택 세부 사항** (표기법 구현: 함의 출력). 이 부분은 건너뛰어도 된다. 각 표기에 대응하는 역정교화기는 단언
사이의 함의와 동치를 각각 `↠`와 `↞↠`로 출력한다.
-/

namespace Assertion.Delab
open Lean PrettyPrinter Delaborator SubExpr

@[delab app.AssertImplies]
def delabAssertImplies : Delab := whenPPOption getPPNotation do
  guard <| (← getExpr).isAppOfArity ``AssertImplies 2
  `($(← delabAssnArg 0) ↠ $(← delabAssnArg 1))

@[delab app.AssertIff]
def delabAssertIff : Delab := whenPPOption getPPNotation do
  guard <| (← getExpr).isAppOfArity ``AssertIff 2
  `($(← delabAssnArg 0) ↞↠ $(← delabAssnArg 1))

end Assertion.Delab

/-!
_(선택 세부 사항 끝.)_

## 예제로 보는 호어 삼중항

*호어 삼중항*은 명령을 실행하기 전과 후의 상태에 관한 주장이다. 이 책에서는 흔히 쓰이는 다음
표기법을 사용한다.

```
{{P}} c {{Q}}
```

이 표기는 다음과 같이 읽는다.

  - 단언 `P`를 만족하는 상태에서 명령 `c`를 실행하고,
  - `c`가 언젠가 종료하여 최종 상태에 이르면,
  - 그 최종 상태는 단언 `Q`를 만족한다.

단언 `P`를 삼중항의 *사전조건*, `Q`를 *사후조건*이라 한다.

(종이에 쓸 때는 보통 `{P} c {Q}`처럼 홑중괄호를 쓴다. Lean에서는 홑중괄호를 암묵적 인수나 구조체 인스턴스 등
다른 용도로 이미 쓰고 있으므로 여기서는 겹중괄호를 쓴다.)

예를 들어 다음과 같다.

  - 호어 삼중항

    `{{X = 0}} X := X + 1 {{X = 1}}`

    은 명령 `X := X + 1`이 `X = 0`인 상태를 `X = 1`인 상태로 바꾼다는 뜻이다.

  - 한편

    `∀ m, {{X = m}} X := X + 1 {{X = m + 1}}`

    은 어떤 `m`을 택하더라도 호어 삼중항 `{{X = m}} X := X + 1 {{X = m + 1}}`이 타당하다는 *명제*다.
    두 단언의 `m`은 호어 삼중항 바깥에서 바인딩한 *Lean* 변수 `m`을 가리킨다.

#### 연습문제: 별 1개, 표준, 선택 (triples)

다음 식을 영어로 풀어 써 보자. (`realFact`는 `Nat` 위의 팩토리얼 함수다.)

```
1) {{True}} c {{X = 5}}

2) ∀ m, {{X = m}} c {{X = m + 5}}

3) {{X ≤ Y}} c {{Y ≤ X}}

4) {{True}} c {{False}}

5) ∀ m,
     {{X = m}}
     c
     {{Y = realFact m}}

6) ∀ m,
     {{X = m}}
     c
     {{(Z * Z) ≤ m ∧ ¬ ((Z + 1) * (Z + 1) ≤ m)}}
```

#### 연습문제: 별 1개, 표준, 선택 (valid_triples)

다음 호어 삼중항 중 *타당한* 것은 어느 것인가? 다시 말해, `P`, `c`, `Q` 사이에 주장한 관계가
실제로 성립하는 것은 어느 것인가?

```
1) {{True}} X := 5 {{X = 5}}

2) {{X = 2}} X := X + 1 {{X = 3}}

3) {{True}} X := 5; Y := 0 {{X = 5}}

4) {{X = 2 ∧ X = 3}} X := 5 {{X = 0}}

5) {{True}} skip {{False}}

6) {{False}} skip {{True}}

7) {{True}} while (true) { skip } {{False}}

8) {{X = 0}}
     while (X = 0) { X := X + 1 }
   {{X = 1}}

9) {{X = 1}}
     while (X ≠ 0) { X := X + 1 }
   {{X = 100}}
```

## 호어 삼중항의 형식적 정의

타당한 호어 삼중항을 Lean에서 다음과 같이 정의한다.
-/

open scoped HasEval

def ValidHoareTriple
    (P : Assertion) (c : Com) (Q : Assertion) : Prop :=
  ∀ {st st' : State},
    (st =[ c ]=> st') →
    P st →
    Q st'

/-!
`Equiv` 장에서 `Equiv` 타입 클래스로 `≃`를 여러 타입에 사용했듯이, 여기서는 타입 클래스를 사용해
`{{ P }} c {{ Q }}` 표기를 여러 명령 타입에 공통으로 쓴다.
-/

class HasTriple (α : Type) where
  Triple : Assertion → α → Assertion → Prop

instance : HasTriple Com where
  Triple := ValidHoareTriple

/-!
**선택 세부 사항** (표기법: 호어 삼중항). 이 부분은 건너뛰어도 된다.
-/

namespace HasTriple

/--
호어 삼중항 표기 `{{ P }} c {{ Q }}`에서 명령은 `imp_com` 구문을 따른다. -/
scoped syntax:lead "{{" term "}} " imp_com:min " {{" term "}}" : term
scoped macro_rules
  | `({{ $P }} $c:imp_com {{ $Q }}) =>
      ``(HasTriple.Triple ({{ $P }}) (imp { $c }) ({{ $Q }}))

end HasTriple

/-!
_(선택 세부 사항 끝.)_

아래에서는 `ValidHoareTriple`에 `irreducible`을 표시해 전술이 정의를 스스로 펼치지 않게 한다. 특히
`intro`는 삼중항 안에 숨은 `∀`를 보지 못한다. 정의로부터 호어 삼중항의 타당성을 증명해야 할 때는 먼저
`rw`나 `simp`와 함께 `validHoareTriple_def`를 사용해 정의를 드러내자.
-/

open scoped HasTriple

theorem validHoareTriple_def
  {P : Assertion} {c : Com} {Q : Assertion} :
    {{ P }} c {{ Q }} ↔ ∀ {st st' : State},
      (st =[ c ]=> st') →
      P st →
      Q st' := by rfl

attribute [irreducible] ValidHoareTriple

/-!
**선택 세부 사항** (표기법 구현: 삼중항 출력). 이 부분은 건너뛰어도 된다. 역정교화기는 명령 타입에 의존하지
않는다. 각 생성자에 등록된 출력기로 명령을 출력한 다음 결과를 삼중항에 끼워 넣는다. 따라서
언어를 확장하는 장에서는 자체 `Com` 타입의 출력기만 등록하면 된다.
-/

namespace HasTriple.Delab

open Lean PrettyPrinter Delaborator SubExpr Assertion.Delab Imp.Delab
@[delab app.HasTriple.Triple]
def delabTriple : Delab := whenPPOption getPPNotation do
  guard <| (← getExpr).isAppOfArity ``HasTriple.Triple 5
  let P ← withNaryArg 2 delabAssn
  let c ← withNaryArg 3 delab
  let Q ← withNaryArg 4 delabAssn
  match c with
  | `(imp { $c:imp_com }) => ``({{ $P }} $c:imp_com {{ $Q }})
  | c => ``({{ $P }} ~$c {{ $Q }})

end HasTriple.Delab

namespace HasEval.Delab
open Lean PrettyPrinter Delaborator SubExpr Imp.Delab

def delabEvalR : Delab := whenPPOption getPPNotation do
  guard <| (← getExpr).getAppNumArgs == 3
  let c ← withNaryArg 0 delab
  let st ← withNaryArg 1 delab
  let st' ← withNaryArg 2 delab
  match c with
  | `(imp { $c:imp_com }) => ``($st =[ $c ]=> $st')
  | c => ``($st =[ ~$c ]=> $st')

attribute [app_delab Com.EvalR] delabEvalR

end HasEval.Delab

/-!
_(선택 세부 사항 끝.)_

#### 연습문제: 별 1개, 표준 (hoare_post_true)

`Q`가 모든 상태에서 성립하면 `Q`를 사후조건으로 갖는 모든 삼중항이 타당함을 증명하라.
-/

theorem hoare_post_true {P Q : Assertion} {c : Com}
    (h : ∀ st : State, Q st) :
    {{ P }} c {{ Q }} := by
  sorry

/-!
#### 연습문제: 별 1개, 표준, 선택 (hoare_pre_false)

`P`가 어떤 상태에서도 성립하지 않으면 `P`를 사전조건으로 갖는 모든 삼중항이 타당함을 증명하라.
-/

theorem hoare_pre_false {P Q : Assertion} {c : Com}
    (h : ∀ st : State, ¬ (P st)) :
    {{ P }} c {{ Q }} := by
  sorry

/-!
## 증명 규칙

호어 논리의 목표는 개별 삼중항의 타당성을 *조합적으로* 증명하는 것이다. 즉, 프로그램의 구조를
따라 정확성 증명을 구성하고자 한다. 다음 절에서는 대입, 순차 실행, 조건문 등 Imp의 각 명령
구문에 맞는 추론 규칙과 이들을 연결할 몇 가지 ‘구조적’ 규칙을 소개한다. 이 규칙들을 갖추면
`ValidHoareTriple`의 정의를 한 번도 펼치지 않고 프로그램의 정확성을 증명할 수 있다.

이 장에서 호어 논리를 다루는 방식은 *모형 이론적*이라고 할 수 있다. 각 구문의 증명 규칙을
프로그램 평가의 동작에 관한 *정리*로 제시하고 `ValidHoareTriple`의 정의에 따라 정당화한다. 다른
방법도 있다. 귀납 명제의 생성자로 공리와 추론 규칙을 정해 별도의 증명 체계를 만들고, 그 체계에서
올바르게 유도한 것을 호어 삼중항의 증명이라 하는 것이다. 이때는 그 논리의 모든 유도마다
`ValidHoareTriple`에 대응하는 Lean 증명이 있음을 보여 논리의 *건전성*을 증명한다. 이 방법은
*증명 이론적*이라고 할 수 있다. 건전성을 보이는 가장 자연스러운 증명이 모형 이론적 접근을
거치므로 여기서는 모형 이론적 방법을 소개한다. 증명 이론적 전개는 `HoareAsLogic` 장에서 다룬다.

### skip 명령

`skip`은 상태를 바꾸지 않으므로 어떤 단언 `P`든 그대로 보존한다.

```
--------------------  (hoare_skip)
{{ P }} skip {{ P }}
```
-/

theorem hoare_skip {P : Assertion} :
    {{ P }} skip {{ P }} := by
  rw [validHoareTriple_def]
  intro st st' h hpre
  inversion h
  exact hpre

/-!
(`inversion`은 `Support/LF/CustomTactics.lean`에 정의되어 있다. `cases`처럼 동작하되, `cases`라면
등식을 풀지 못해 실패할 경우에 그 등식을 문맥에 남겨 둔다.)

### 순차 실행

명령 `c₁`이 `P`가 성립하는 상태를 `Q`가 성립하는 상태로 바꾸고, `c₂`가 `Q`가 성립하는 상태를 `R`이
성립하는 상태로 바꾼다고 하자. 그러면 `c₁`에 이어 `c₂`를 실행하면 `P`가 성립하는 상태에서 `R`이
성립하는 상태에 이른다.

```
  {{ P }} c₁ {{ Q }}
  {{ Q }} c₂ {{ R }}
----------------------  (hoare_seq)
{{ P }} c₁; c₂ {{ R }}
```
-/

theorem hoare_seq {P Q R : Assertion} {c₁ c₂ : Com}
    (h₁ : {{ Q }} c₂ {{ R }}) (h₂ : {{ P }} c₁ {{ Q }}) :
    {{ P }} c₁; c₂ {{ R }} := by
  rw [validHoareTriple_def]
  intro st st' heval hpre
  inversion heval with
  | seq _ hc₁ hc₂ =>
    rw [validHoareTriple_def] at h₁ h₂
    -- 이제 각 단계에서 얻은 사실을 이어 붙여 결론을 도출한다.
    exact h₁ hc₂ (h₂ hc₁ hpre)

/-!
형식적 규칙 `hoare_seq`에서는 전제를 역순으로 적는다(`c₂`가 `c₁`보다 먼저 나온다). 이는 실제로
규칙을 쓸 때 정보가 흐르는 방향과 잘 맞는다. 호어 논리 증명은 보통 프로그램 끝의 최종
사후조건에서 출발해, 각 명령을 거꾸로 거슬러 올라가며 프로그램의 시작점에 이를 때까지 필요한
조건을 구하기 때문이다.

### 대입

대입 규칙은 호어 논리의 증명 규칙 가운데 가장 기본이 된다. 예제로 살펴보자.

다음은 사전조건을 비워 둔 호어 삼중항이다.

```
{{ ??? }}  X := Y  {{ X = 1 }}
```

`Y`를 `X`에 대입한 뒤 `X`가 `1`인 상태에 도달하려 한다. 어떤 사전조건이 필요할까?

한 가지 답은 `Y = 1`이다. `Y`가 이미 `1`이라면 그 값을 `X`에 대입했을 때 `X`도 `1`이 되므로 다음
삼중항은 타당하다.

```
{{ Y = 1 }}  X := Y  {{ X = 1 }}
```

이런 사전조건을 떠올리려면 묘수가 필요할 것 같지만 기계적으로 구할 수 있다. 사후조건 `X = 1`에서
`X`를 `Y`로 바꾸어 보자. 대입문의 좌변을 우변으로 바꾸기만 하면 사전조건 `Y = 1`을 얻는다.

조금 더 복잡한 식에도 같은 방법을 쓸 수 있다. 예를 들어 다음 식을 보자.

```
{{ ??? }}  X := X + Y  {{ X = 1 }}
```

`X = 1`의 `X`를 `X + Y`로 바꾸면 `X + Y = 1`이 된다. 이번에도 타당한 호어 삼중항을 얻는다.

```
{{ X + Y = 1 }}  X := X + Y  {{ X = 1 }}
```

왜 이 방법이 통할까? 사후조건은 대입을 마친 변수 `X`가 만족해야 할 성질 `P`를 정한다. 여기서 `P`는
‘`1`과 같다’이다. 삼중항을 타당하게 만들려면 대입 뒤의 `X`가 이 성질을 만족하도록 보장하는
사전조건이 필요하다. 그러려면 *`X`에 대입할 값*이 이미 그 성질을 만족해야 한다. 위 예제에서는
`X + Y`가 ‘`1`과 같다’를 만족해야 하는데, 바로 앞의 방법으로 얻은 조건이 이를 보장한다.

일반적으로 사후조건 자리에는 임의의 단언 `Q`가, 대입문의 우변에는 임의의 산술식 `a`가 올 수
있다.

```
{{ ??? }}  X := a  {{ Q }}
```

이때 사전조건은 `Q` 안에 나타나는 모든 `X`를 `a`로 바꾼 것이다.

이런 치환을 나타낼 표기를 도입하자. `Q [X ↦ a]`는 ‘`Q` 안의 `X` 자리에 `a`를 대입한 단언’이라는
뜻이다.

이 표기로 호어 논리의 대입 규칙을 쓸 수 있다.

```
{{ Q [X ↦ a] }}  X := a  {{ Q }}
```

이 규칙은 이렇게 읽을 수 있다. `X := a`가 단언 `Q`를 만족하는 상태에서 종료하도록 하려면, `Q`에
나타나는 모든 `X`를 `a`로 바꾼 단언을 만족하는 상태에서 시작하면 충분하다.

처음에는 사후조건에서 사전조건으로 거슬러 올라가는 이 규칙이 ‘거꾸로’처럼 보이기도 한다. 하지만
실행이 끝난 뒤 어떤 사실이 성립해야 하는지를 나타내는 사후조건이 주된 관심사인 경우가 많으므로
이 방향으로 생각하는 것이 자연스럽다.

물론 ‘순방향’ 대입 규칙을 만들 수도 있다. 뒤의 연습문제에서 직접 만들어 보자.

다음은 대입 규칙을 적용해 얻은 타당한 삼중항들이다.

```
{{ (X ≤ 5) [X ↦ X + 1] }}        -- that is / 즉, X + 1 ≤ 5
  X := X + 1
{{ X ≤ 5 }}

{{ (X = 3) [X ↦ 3] }}            -- that is / 즉, 3 = 3
  X := 3
{{ X = 3 }}

{{ (0 ≤ X ∧ X ≤ 5) [X ↦ 3] }}    -- that is / 즉, 0 ≤ 3 ∧ 3 ≤ 5
  X := 3
{{ 0 ≤ X ∧ X ≤ 5 }}
```

대입 규칙을 형식화하려면 먼저 ‘단언 속의 Imp 변수를 식으로 치환한다’는 말의 의미를 정의해야
한다. 이 연산을 단언 치환, 또는 `Assertion.subst`라고 부른다.

직관적으로는 명제 `P`, 변수 `X`, 산술식 `a`가 주어졌을 때 `P`에 나타나는 `X`만 전부 `a`로 바꾼
새 명제 `P'`를 얻고 싶다.

`Equiv` 장에서 `Aexp.subst` 등으로 Imp 변수를 Imp 식으로 치환한 일을 떠올려 보자. 이번에는 `P`가
임의의 Lean 단언이므로 그 내용을 직접 ‘편집’할 수 없다.

대신 다음과 같이 갱신한 상태에서 `P`를 평가하면 같은 효과를 얻을 수 있다.
-/

namespace Assertion

def subst (x : Ident) (a : Aexp) (P : Assertion) : Assertion :=
  fun (st : State) => P (x →ₜ a.eval st ; st)

theorem subst_def {x : Ident} {a : Aexp} {P : Assertion} :
    Assertion.subst x a P =
      fun (st : State) => P (x →ₜ a.eval st ; st) := by
  rfl

@[simp]
theorem subst_apply {x : Ident} {a : Aexp} {P : Assertion}
    {st : State} :
    Assertion.subst x a P st ↔ P (x →ₜ a.eval st ; st) := by rfl

end Assertion

/-!
단언 치환은 `P [X ↦ a]`라고 쓴다. 이 표기는 `{{ }}` 안에서 사용할 수 있다.

**선택 세부 사항** (표기법: 단언 치환). 이 부분은 건너뛰어도 된다.
-/

namespace Assertion

/--
단언 치환은 `{{ (P) [X ↦ a] }}`처럼 중괄호 안에 쓴다. 치환할 단언은 같은 표기법으로 다시
읽으므로 그 안의 Imp 변수는 평소처럼 상태 조회를 뜻하고, 이름이 붙은 단언은 그대로 전달한다. 이
표기법에 높은 우선순위를 주면 `P [X ↦ a]`를 `P`에 원소가 하나인 `KVPair` 리스트를 적용한 것으로
해석하는 일을 막는다. 이 장 전체에서 `{X ↦ 1}` 상태 표기를 열어 두기 때문에 이 구분이 필요하다. -/
scoped syntax:max (priority := high) term:arg " [" ident " ↦ "
  imp_aexp "]" : term

macro_rules
  | `(assn($st; $P [$x ↦ $a:imp_aexp])) =>
    match P with
    | `($_:ident) => ``(Assertion.subst $x (aexp { $a }) $P $st)
    | _ => ``(Assertion.subst $x (aexp { $a }) ({{ $P }}) $st)

end Assertion

namespace Assertion.Delab
open Lean PrettyPrinter Delaborator SubExpr Imp.Elab Imp.Delab

/--
`Assertion.subst`를 다시 `P [x ↦ a]` 표기로 출력한다. 중괄호 내부에 들어갈 부분만 내보내면
`delabBody`의 일반 함수 적용 처리가 이를 받아들이고, 바깥 출력기가 중괄호를 한 쌍 붙인다. -/
@[app_unexpander Assertion.subst]
def unexpandSubst : Unexpander
  | `($_ $x $a $P) => do
    let x ← match x with
      | `($x:ident) => pure x
      | `($s:str) => pure (mkObjectIdentFrom s.raw s.getString)
      | _ => throw ()
    match getAssn P with
    | `($P:ident) => `($P:ident [$x:ident ↦ $(getAexp a):imp_aexp])
    | P => `(($P) [$x:ident ↦ $(getAexp a):imp_aexp])
  | _ => throw ()

end Assertion.Delab

/-!
_(선택 세부 사항 끝.)_

`P [X ↦ a]`가 나타내는 단언을 `P'`라고 하자. `P'`는 `P`처럼 동작하되, `P`가 현재 상태에서 변수
`X`를 조회할 때마다 그 자리에 식 `a`의 값을 사용한다.

실제로 어떤 결과가 나오는지 두 가지 예제를 계산해 보자. 먼저 `P'`가 `(X ≤ 5) [X ↦ 3]`이라고
하자. 이를 Lean 식으로 풀어 쓰면 다음과 같다.

```
fun st =>
  (fun st' => st'[X] ≤ 5)
  (X →ₜ Aexp.eval st (aexp { 3 }) ; st)
```

이 식을 간단히 하면

```
fun st =>
  (fun st' => st'[X] ≤ 5)
  (X →ₜ 3 ; st)
```

이고, 함수를 적용하면

```
fun st =>
  ((X →ₜ 3 ; st)[X]) ≤ 5
```

가 된다. 마지막으로 변숫값을 조회하면 다음 식이 남는다.

```
fun st =>
  3 ≤ 5
```

예상대로 `P'`는 `3`이 `5`보다 작거나 같다는 단언이다.

이번에는 조금 더 흥미로운 예로 `P'`가 `(X ≤ 5) [X ↦ X + 1]`이라고 하자. Lean 식으로 쓰면 다음과
같다.

```
fun st =>
  (fun st' => st'[X] ≤ 5)
  (X →ₜ Aexp.eval st (aexp { X + 1 }) ; st)
```

이 식을 간단히 하면

```
fun st =>
  (X →ₜ Aexp.eval st (aexp { X + 1 }) ; st)[X] ≤ 5
```

이고, 함수를 적용하면

```
fun st =>
  (Aexp.eval st (aexp { X + 1 })) ≤ 5
```

즉, `P'`는 `X + 1`이 `5` 이하라는 단언이다.

다음 예제는 치환을 어떻게 쓰는지 보여 준다.
-/

#check {{ (X ≤ 10) [X ↦ 2 * X] }}
-- ==> {{(X ≤ 10) [X ↦ 2 * X]}} : State → Prop

#check (∀ st, ({{ (X ≤ 10) [X ↦ 2 * X] }}) st)
-- ==> ∀ (st : State), ({{(X ≤ 10) [X ↦ 2 * X]}}) st : Prop

-- 이를 명시적으로 쓰면 다음과 같다.
#check (fun st =>
  Assertion.subst X (aexp { 2 * X }) ({{ X ≤ 10 }}) st)
-- ==> {{(X ≤ 10) [X ↦ 2 * X]}} : State → Prop

/-!
다음 예제에서 두 단언이 논리적으로 동치임을 증명하면 방금 정의한 연산이 ‘단언 치환’의 직관과
일치하는지 형식적으로 확인할 수 있다.
-/

namespace ExampleAssertionSub
example :
    {{ (X ≤ 5) [X ↦ 3] }} ↞↠ {{ 3 ≤ 5 }} := by
  rw [assertIff_def]
  constructor
  · rw [assertImplies_def]
    intro st _
    simp
  · rw [assertImplies_def]
    intro st _
    simp

example :
    {{ (X ≤ 5) [X ↦ X + 1] }} ↞↠ {{ (X + 1) ≤ 5 }} := by
  rw [assertIff_def]
  constructor
  · rw [assertImplies_def]
    intro st
    simp
  · rw [assertImplies_def]
    intro st
    simp

end ExampleAssertionSub

/-!
대부분의 `simp` 호출은 `Assertion.subst_apply`, `TotalMap.update_eq`, 그리고 `Aexp.eval_num`처럼
`Aexp`의 동작을 기술하는 보조정리를 사용한다.

이제 방금 정의한 치환 연산으로 대입의 증명 규칙을 엄밀하게 쓸 수 있다.

```
-------------------------- (hoare_asgn)
{{Q [X ↦ a]}} X := a {{Q}}
```

이 규칙이 실제로 타당하다는 것도 형식적으로 증명할 수 있다.
-/

theorem hoare_asgn {Q : Assertion} {x : Ident} {a : Aexp} :
    {{ Q [x ↦ a] }} x := a {{ Q }} := by
  rw [validHoareTriple_def]
  intro st st' heval hQ
  inversion heval with
  | asgn n h =>
    subst h
    rw [Assertion.subst_def] at hQ
    exact hQ

/-!
다음은 이 규칙을 사용해 호어 삼중항을 형식적으로 증명하는 첫 예제다.
-/

theorem assertion_sub_example :
    {{ (X < 5) [X ↦ X + 1] }}
      X := X + 1
    {{ X < 5 }} := by
  exact hoare_asgn

/-!
실제로는 다음처럼 간단한 삼중항을 쓰고 싶을 것이다.

```
{{X < 4}} X := X + 1 {{X < 5}}
```

다음 절에서 그 방법을 살펴보자.

아래의 여러 증명은 `Support/LF/Typeclasses.lean`에서 전체 맵의 갱신에 관해 증명한 정리를 사용한다.
*Logical Foundations*의 `Maps` 장에 나온 전체 맵 보조정리에 대응하는 것들로, `TotalMap.update_eq`,
`TotalMap.update_neq`, `TotalMap.update_shadow`, `TotalMap.update_same`,
`TotalMap.update_permute`가 있다. 각 정리가 무엇을 말하는지 확인해 두자.

`exists`로 적절한 사전조건을 제시해 다음 호어 삼중항을 완성하고, `apply hoare_asgn`으로
증명하라. 이 전술만으로 증명이 끝나지 않으면 삼중항을 올바르게 완성했는지 다시 확인하라.

#### 연습문제: 별 2개, 표준, 선택 (hoare_asgn_examples1)
-/

theorem hoare_asgn_examples1 :
    ∃ P : Assertion,
      {{ P }}
        X := 2 * X
      {{ X ≤ 10 }} := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (hoare_asgn_examples2)
-/

theorem hoare_asgn_examples2 :
    ∃ P : Assertion,
      {{ P }}
        X := 3
      {{ 0 ≤ X ∧ X ≤ 5 }} := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (hoare_asgn_wrong)

대입 규칙을 처음 보면 대부분 방향이 거꾸로인 것 같다고 느낀다. 아직 낯설다면 ‘순방향’ 규칙을
생각해 보자. 다음은 얼핏 자연스러워 보이는 규칙이다.

```
----------------------------- (hoare_asgn_wrong)
{{ True }} X := a {{ X = a }}
```

이 규칙이 틀렸음을 보일 반례를 찾고, 아래 증명을 완성해 실제로 반례가 된다는 사실을 확인하라.
(힌트: 규칙은 모든 산술식 `a`에 대해 성립한다고 주장하므로, 성립하지 않는 식 `a` 하나를 제시하면
된다.)
-/

theorem hoare_asgn_wrong : ∃ a : Aexp,
    ¬ {{ True }} X := a {{ X = a }} := by
  sorry

/-!
#### 연습문제: 별 3개, 심화, 선택 (hoare_asgn_fwd)

Lean의 수 `m`을 *매개변수*로 두어 `X`의 원래 값을 기억하면 직관적으로 ‘앞으로’ 진행하는 호어
대입 규칙을 정의할 수 있다.

```
------------------------------------------ (hoare_asgn_fwd)
{{ P ∧ X = m }}
  X := a
{{ fun st => P (X →ₜ m ; st) ∧ st[X] = a.eval (X →ₜ m ; st) }}
```

사후조건에서는 서로 다른 두 상태를 다뤄야 하므로 간편 표기를 풀어 써야 한다. 현재 상태에서 `X`의
원래 값을 복원하면 대입 전의 상태 `st'`를 재구성할 수 있다. (이 규칙이 `hoare_asgn`보다
복잡하다는 점도 눈여겨보자!)

이 규칙이 옳음을 증명하라.
-/

theorem hoare_asgn_fwd {m : Nat} {a : Aexp} {P : Assertion} :
    {{ P ∧ X = m }}
      X := a
    {{ fun st => P (X →ₜ m ; st)
         ∧ st[X] = a.eval (X →ₜ m ; st) }} := by
  sorry

/-!
#### 연습문제: 별 2개, 심화, 선택 (hoare_asgn_fwd_exists)

순방향 대입 규칙을 정의하는 또 다른 방법은 대입할 변수의 이전 값에 존재 양화사를 쓰는 것이다. 이
규칙이 옳음을 증명하라.

```
------------------------------------ (hoare_asgn_fwd_exists)
{{ P }}
  X := a
{{ fun st => ∃ m, P (X →ₜ m ; st) ∧
                st[X] = a.eval (X →ₜ m ; st) }}
```
-/

theorem hoare_asgn_fwd_exists {a : Aexp} {P : Assertion} :
    {{ P }}
      X := a
    {{ fun st => ∃ m, P (X →ₜ m ; st) ∧
         st[X] = a.eval (X →ₜ m ; st) }} := by
  sorry

/-!
### 귀결 규칙

호어 규칙에서 얻은 사전조건과 사후조건이 지금 필요한 조건과 꼭 맞지는 않을 때가 있다.
논리적으로는 동치여도 식의 모양이 달라 증명 목표와 단일화되지 않을 수 있다. 또는 규칙에서 얻은
사전조건이 필요한 것보다 논리적으로 약하거나 사후조건이 더 강할 수도 있다.

예를 들어 다음 삼중항은

```
{{(X = 3) [X ↦ 3]}} X := 3 {{X = 3}},
```

대입 규칙에서 바로 얻을 수 있지만 다음 삼중항은 그렇지 않다.

```
{{True}} X := 3 {{X = 3}}
```

이 삼중항도 타당하지만 `True`와 `(X = 3) [X ↦ 3]`은 구문상 같은 단언이 아니므로 `hoare_asgn`을
직접 적용할 수 없다.

하지만 두 단언은 논리적으로 *동치*이므로 한 삼중항이 타당하면 다른 삼중항도 타당하다. 이 관찰을
다음 규칙으로 나타낼 수 있다.

```
{{P'}} c {{Q}}
    P ↞↠ P'
--------------
{{P}} c {{Q}}
```

여기서 한 걸음 더 나아가면, 타당한 삼중항의 사전조건을 강화하거나 사후조건을 약화해도 항상
타당한 삼중항을 얻는다는 것을 알 수 있다. 이를 나타내는 두 규칙을 *귀결 규칙*이라 한다.

```
{{P'}} c {{Q}}
    P ↠ P'
--------------   (hoare_consequence_pre)
{{P}} c {{Q}}

{{P}} c {{Q'}}
   Q' ↠ Q
--------------   (hoare_consequence_post)
{{P}} c {{Q}}
```

형식적으로 쓰면 다음과 같다.
-/

theorem hoare_consequence_pre {P P' Q : Assertion} {c : Com}
    (hhoare : {{ P' }} c {{ Q }}) (himp : P ↠ P') :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st st' heval hpre
  apply hhoare heval
  rw [assertImplies_def] at himp
  exact himp _ hpre

theorem hoare_consequence_post {P Q Q' : Assertion} {c : Com}
    (hhoare : {{ P }} c {{ Q' }}) (himp : Q' ↠ Q) :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st st' heval hpre
  rw [assertImplies_def] at himp
  apply himp
  exact hhoare heval hpre

/-!
예를 들어 첫 번째 귀결 규칙은 다음과 같이 쓸 수 있다.

```
{{ True }} ↠
{{ (X = 1) [X ↦ 1] }}
  X := 1
{{ X = 1 }}
```

이를 형식적 증명으로 쓰면 다음과 같다.
-/

theorem hoare_asgn_example1 :
    {{True}} X := 1 {{X = 1}} := by
  apply hoare_consequence_pre (P' := {{ (X = 1) [X ↦ 1] }})
  · exact hoare_asgn
  · rw [assertImplies_def]
    intro st _
    simp

/-!
앞에서 본 예제도 이 규칙으로 증명할 수 있다.

```
{{ X < 4 }} ↠
{{ (X < 5)[X ↦ X + 1] }}
  X := X + 1
{{ X < 5 }}
```

같은 내용을 형식적으로 써 보자.
-/

theorem assertion_sub_example2 :
    {{X < 4}}
      X := X + 1
    {{X < 5}} := by
  apply hoare_consequence_pre (P' := {{ (X < 5) [X ↦ X + 1] }})
  · exact hoare_asgn
  · rw [assertImplies_def]
    simp
    lia

/-!
마지막으로 사전조건과 사후조건을 한꺼번에 바꿀 수 있도록 두 귀결 규칙을 합치면 다음과 같다.

```
{{P'}} c {{Q'}}
     P ↠ P'
    Q' ↠ Q
---------------   (hoare_consequence)
 {{P}} c {{Q}}
```
-/

theorem hoare_consequence {P P' Q Q' : Assertion} {c : Com}
    (htriple : {{ P' }} c {{ Q' }}) (hpre : P ↠ P') (hpost : Q' ↠ Q) :
    {{ P }} c {{ Q }} := by
  apply hoare_consequence_pre (P' := P')
  · exact hoare_consequence_post htriple hpost
  · exact hpre

/-!
### 증명 자동화

지금까지 살펴본 호어 삼중항 증명 중 상당수는 *Logical Foundations*의 `Auto` 장에서 배운
자동화 기법으로 간결하게 쓸 수 있다.

`simp`는 인수로 받은 보조정리로 식을 다시 쓴다. 이 장에서 뜻을 자주 풀어 써야 하는 정의
`ValidHoareTriple`, `AssertImplies`, `Assertion.subst`에는 각각 정의를 등식이나 동치로 서술한 보조정리
`validHoareTriple_def`, `assertImplies_def`, `Assertion.subst_def`가 있다. 이 정리들을 `simp`에
주면 정의된 표현이 나타나는 곳마다 원래 의미로 바꾼다. 아래에서는 이 과정을 명시적으로 수행하고,
조금 뒤에 하나의 전술로 묶어 보자.

아래에 다시 적은 `hoare_consequence_pre`의 증명은 자동화를 시도하기에 알맞다. 정의를 기술하는
보조정리로 식을 다시 쓰고 `intro`와 `apply`를 적용하기만 하기 때문이다. (`exact`도 쓰지만 이것
역시 가설을 적용하는 일이다.) `sf_recall`은 앞의 선언을 다시 보여 주는 명령이며, Lean은 진술이 원래
선언과 같은지 검사한다.
-/

sf_recall
  theorem hoare_consequence_pre {P P' Q : Assertion} {c : Com}
      (hhoare : {{ P' }} c {{ Q }}) (himp : P ↠ P') :
      {{ P }} c {{ Q }} := by
    rw [validHoareTriple_def] at hhoare ⊢
    intro st st' heval hpre
    apply hhoare heval
    rw [assertImplies_def] at himp
    exact himp _ hpre

/-!
`AssertImplies`에는 `irreducible` 표시가 없고 `assertImplies_def`는 정의적 동등성에 의한
증명이다. 그러므로 `rw [assertImplies_def] at himp`를 생략하고 `P ↠ P'`를 함의처럼 바로 사용할
수 있다.
-/

theorem hoare_consequence_pre' {P P' Q : Assertion} {c : Com}
    (hhoare : {{ P' }} c {{ Q }}) (himp : P ↠ P') :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st st' heval hpre
  apply hhoare heval
  exact himp _ hpre

/-!
앞으로는 대개 `assertImplies_def`로 식을 다시 쓰는 단계를 명시하지 않는다.

`rw`와 `intro` 이후에 남은 일은 가설을 목표나 다른 가설에 적용하는 것뿐이다. 따라서 남은 증명을
`apply_rules` 하나로 줄일 수 있다. `apply_rules`는 현재 문맥의 가설 외에 `rfl`과 `trivial`도
자동으로 시도한다. `apply_rules [l₁, l₂, …]`라고 쓰면 지정한 보조정리도 시도한다.
-/

theorem hoare_consequence_pre'' {P P' Q : Assertion} {c : Com}
    (hhoare : {{ P' }} c {{ Q }}) (himp : P ↠ P') :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st st' heval hpre
  apply_rules

/-!
탐색은 시작 상태를 어떻게 찾을까? 어느 상태에서 시작하는지 밝히지 않고 `apply hhoare`라고 쓰면, 목표
`Q st'`만으로는 Lean이 시작 상태를 알아낼 수 없다. 이때 `apply`는 실패하지 않고 그 자리에 *메타변수*
`?st`를 둔다. 남는 목표는 `?st =[ c ]=> st'`와 `P' ?st`이며, 첫 번째 목표를 `heval`로 해결하는 순간
`?st`가 `st`로 채워진다. Lean에 “지금 비어 있는 부분은 증명을 더 진행하면서 채우면 된다”라고 알려 주는
셈이다.
-/

theorem hoare_consequence_pre''' {P P' Q : Assertion} {c : Com}
    (hhoare : {{ P' }} c {{ Q }}) (himp : P ↠ P') :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st st' heval hpre
  apply hhoare
  · exact heval
  · exact himp st hpre

/-!
`apply_rules`에는 직접 증명한 규칙도 넘길 수 있다. `hoare_consequence_pre`를 주면 이 정리를 적용한 뒤
두 전제를 가설로 해결한다.
-/

theorem hoare_consequence_pre'''' {P P' Q : Assertion} {c : Com}
    (hhoare : {{ P' }} c {{ Q }}) (himp : P ↠ P') :
    {{ P }} c {{ Q }} := by
  apply_rules [hoare_consequence_pre]

/-!
물론 `hoare_consequence_pre`의 원래 증명에서 어떤 전술을 썼는지 먼저 살펴보지 않았다면 `rw`와 `intro`
뒤에 `apply_rules`만으로 충분하다고 예상하기는 어렵다. 하지만 이 증명에서 통한다는 것을 확인했으니
`hoare_consequence_post`에서도 통하리라 기대할 수 있다.
-/

theorem hoare_consequence_post' {P Q Q' : Assertion} {c : Com}
    (hhoare : {{ P }} c {{ Q' }}) (himp : Q' ↠ Q) :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st st' heval hpre
  apply_rules

/-!
앞에서 귀결 규칙을 적용한 예제 `hoare_asgn_example1`에서도 `P'`를 메타변수로 남겨 둘 수 있다.
-/

theorem hoare_asgn_example1' :
    {{True}} X := 1 {{X = 1}} := by
  apply hoare_consequence_pre
  · -- 목표는 `{{?P'}} X := 1 {{X = 1}}`이다.
    exact hoare_asgn
    -- `?P'`에 `{{ (X = 1) [X ↦ 1] }}`를 대입해 `case P'`를 마친다.
  · intro st _
    -- `↠`는 함의이므로 `intro`를 바로 쓸 수 있다.
    simp

/-!
이 증명의 마지막 항목도 자동화할 수 있어 보인다.
-/

theorem hoare_asgn_example1'' :
    {{True}} X := 1 {{X = 1}} := by
  apply hoare_consequence_pre
  · exact hoare_asgn
  · simp [assertImplies_def]

/-!
이제 증명 스크립트에는 필요한 호어 규칙만 명시하면 된다. 나머지 세부 사항은 Lean이 처리한다.

호어 규칙까지 아는 전술을 만들면 증명 *전체*를 자동화할 수 있으리라는 생각이 들 것이다. 이
장에서는 호어 규칙을 언제 어떻게 쓰는지 익히기 위해 그런 전술을 만들지 않는다. 다음 장
*Hoare2*에서 호어 삼중항 증명 전체를 자동화하는 방법을 더 깊이 살펴본다.

앞에서 귀결 규칙의 또 다른 예로 본 `assertion_sub_example2`를 자동화하려면 작업이 조금 더
필요하다. `simp`는 마지막 항목에서 단언 사이의 함의를 단순화하지만, 남은 목표가 산술 명제이므로
마무리하려면 `lia`가 필요하다.
-/

theorem assertion_sub_example2' :
    {{X < 4}}
      X := X + 1
    {{X < 5}} := by
  apply hoare_consequence_pre
  · exact hoare_asgn
  · simp [assertImplies_def] -- 산술 목표 하나가 남는다.
    lia

/-!
이 항목과 첫 번째 예제의 항목을 모두 처리할 전술을 직접 만들어 보자. `macro` 선언은 미리 정한
전술의 실행 순서에 이름을 붙여 준다.
-/

macro "assertion_auto" : tactic =>
  `(tactic| focus
      (simp +decide
          [assertImplies_def, assertIff_def, validHoareTriple_def,
            Assertion.subst_def] at *
        <;> lia))

theorem assertion_sub_example2'' :
    {{X < 4}}
      X := X + 1
    {{X < 5}} := by
  apply hoare_consequence_pre
  · exact hoare_asgn
  · assertion_auto

theorem hoare_asgn_example1''' :
    {{True}} X := 1 {{X = 1}} := by
  apply hoare_consequence_pre
  · exact hoare_asgn
  · assertion_auto

/-!
이번에도 증명 스크립트가 간결해졌다. 단언을 다루는 증명의 세부 사항은 모두 자동으로 처리한다.
물론 `assertion_auto`가 단언에 대해 알고 싶은 모든 사실을 증명하지는 못한다. 마법은 아니지만 꽤
쓸 만한 전술이다.

#### 연습문제: 별 2개, 표준 (hoare_asgn_examples_2)

다음 삼중항들을 증명하라. 위의 예제를 참고해 증명 스크립트를 자동화해 보자.
-/

theorem assertion_sub_ex1' :
    {{ X ≤ 5 }}
      X := 2 * X
    {{ X ≤ 10 }} := by
  sorry

theorem assertion_sub_ex2' :
    {{ 0 ≤ 3 ∧ 3 ≤ 5 }}
      X := 3
    {{ 0 ≤ X ∧ X ≤ 5 }} := by
  sorry

/-!
### 순차 실행과 대입

다음은 순차 실행과 대입을 함께 사용하는 프로그램이다. `hoare_seq`를 `hoare_consequence_pre`,
그리고 `apply`가 도입하는 메타변수와 어떻게 조합하는지 살펴보자.
-/

theorem hoare_asgn_example3 (a : Aexp) (n : Nat) :
    {{a = n}}
      X := a;
      skip
    {{X = n}} := by
  apply hoare_seq
  · -- 순차 실행의 오른쪽 명령
    exact hoare_skip
  · -- 순차 실행의 왼쪽 명령
    apply hoare_consequence_pre
    · exact hoare_asgn
    · assertion_auto

/-!
순차 실행 규칙을 사용한 증명은 비형식적으로 ‘단언을 단 프로그램’으로 나타내면 읽기 좋다. 중간
단언 `Q`를 `c₁`과 `c₂` 사이에 적는 방식이다.

```
         {{ a = n }}
X := a
         {{ X = n }};    <--- decoration for Q / 여기에 Q를 표시한다
skip
         {{ X = n }}
```

다음 장에서는 이렇게 프로그램에 단언을 다는 방법을 더 자세히 살펴본다.

#### 연습문제: 별 2개, 표준, 특히 유용 (hoare_asgn_example4)

다음과 같이 단언을 단 프로그램을 형식적 증명으로 옮겨 보자.

```
               {{ True }} ↠
               {{ 1 = 1 }}
X := 1
               {{ X = 1 }} ↠
               {{ X = 1 ∧ 2 = 2 }};
Y := 2
               {{ X = 1 ∧ Y = 2 }}
```

`↠` 표기는 `hoare_consequence_pre`를 적용하는 곳마다 붙인다.

첫 단계로 `X = 1`을 중간 단언으로 명시한 `hoare_seq`의 적용을 적어 두었다.
-/

theorem hoare_asgn_example4 :
    {{ True }}
      X := 1;
      Y := 2
    {{ X = 1 ∧ Y = 2 }} := by
  apply hoare_seq (Q := {{ X = 1 }})
  · -- 순차 실행의 오른쪽 명령
    sorry
  · -- 순차 실행의 왼쪽 명령
    sorry

/-!
#### 연습문제: 별 3개, 표준 (swap_exercise)

`X`와 `Y`의 값을 맞바꾸는 Imp 프로그램 `c`를 작성하고 다음 명세를 만족함을 보여라.

```
{{X ≤ Y}} c {{Y ≤ X}}
```

증명에 `rw [validHoareTriple_def]`를 사용할 필요는 없다.

  - Imp 명령은 `imp { … }` 괄호로 감싸야 한다.
  - 대입 규칙은 사후조건에서 사전조건으로 ‘거슬러’ 적용하기 좋다. 프로그램 끝에서 증명을 시작해
    앞쪽으로 진행해 보자.
  - `apply`를 활용하자. 아직 정해지지 않은 단언은 메타변수로 남겨 둔다.
-/

def swapProgram : Com := sorry

theorem swap_exercise :
    {{X ≤ Y}}
      swapProgram
    {{Y ≤ X}} := by
  sorry

/-!
#### 연습문제: 별 4개, 심화 (invalid_triple)

다음 삼중항이

```
{{ a = n }} X := 3; Y := a {{ Y = n }}
```

`a`와 `n`의 선택에 따라 이 호어 삼중항이 타당하지 않을 수 있음을 보여라.

아이디어 힌트: 삼중항을 타당하지 않게 만드는 `a`와 `n`을 하나씩 고르고, 그 값으로 증명을
완성하자.

전술 힌트: 아래 가설 `h`는 `∀ a n, ...`으로 시작한다. 이 가설에 방금 고른 `a`와 `n`을 대입해야
한다. `have`와 `apply`로 해도 되지만, *Logical Foundations*의 `Tactics` 장에서 배운 `specialize`를
쓰면 더 간단하다. 이 가설은 암묵적 인수인 상태 `st`와 `st'`에 대해서도 양화되어 있다. `@h`라고 쓰면
Lean이 이 인수를 미리 채우려 하지 않고 그대로 둔다. 다음과 같이 쓰면

```
specialize @h your_a your_n
```

가설에 `your_a`와 `your_n`이 대입된다.

`a`와 `n`을 골랐다면 다음 순서로 진행하자.

  - 주어진 호어 삼중항이 타당하다는 가정으로부터 `Y`가 어떤 값 `y1`을 갖는 상태 `st'`를 도출한다.
  - 평가 규칙 `EvalR.seq`와 `EvalR.asgn`으로 같은 최종 상태 `st'`에서 `Y`의 값이 `y1`과 *다른*
    `y2`라는 사실을 보인다.
  - `y1`과 `y2`는 모두 `st'[Y]`와 같으므로 서로 같아야 한다. 그런데 두 값을 다르게 골랐으므로
    모순이다. 이로써 증명이 끝난다.
-/

theorem invalid_triple : ¬ ∀ (a : Aexp) (n : Nat),
    {{ a = n }}
      X := 3; Y := a
    {{ Y = n }} := by
  intro h
  simp only [validHoareTriple_def] at h
  sorry

/-!
### 조건문

조건문을 추론하려면 어떤 규칙이 필요할까?

어느 분기를 실행하더라도 같은 단언 `Q`가 성립한다면 조건문 전체를 실행한 뒤에도 `Q`가 성립한다.
그러니 다음과 같은 규칙을 떠올릴 수 있다.

```
           {{P}} c₁ {{Q}}
           {{P}} c₂ {{Q}}
--------------------------------------
{{P}} if (b) { c₁ } else { c₂ } {{Q}}
```

하지만 이 규칙은 다소 약하다. 예를 들어 다음 삼중항은 이 규칙으로 증명할 수 없다.

```
{{ True }}
  if (X = 0) {
    Y := 2
  } else {
    Y := X + 1
  }
{{ X ≤ Y }}
```

‘then’ 분기와 ‘else’ 분기에서 각각 어떤 상태로 대입을 실행하는지에 관한 정보가 부족하기
때문이다.

더 정확한 규칙을 만들 수 있다. ‘then’ 분기에서는 불 식 `b`가 `true`로 평가됐고, ‘else’
분기에서는 `false`로 평가됐다. 규칙의 전제에 이 정보를 포함하면 `c₁`과 `c₂`의 동작을 추론할 때,
즉 각 명령이 어떻게 사후조건 `Q`를 만족시키는지 밝힐 때 활용할 수 있다.

```
        {{P ∧   b}} c₁ {{Q}}
        {{P ∧ ¬ b}} c₂ {{Q}}
------------------------------------  (hoare_if)
{{P}} if (b) { c₁ } else { c₂ } {{Q}}
```

이 규칙을 형식적으로 해석하려면 한 단계가 더 필요하다. 엄밀히 말해 `P ∧ b`는 단언과 불 식을
논리곱으로 묶은 꼴이라 타입 검사를 통과하지 못한다. 따라서 `Bexp` 타입의 임의의 `b`를 단언으로
‘올리는’ 방법이 필요하다. `{{ }}` 안에서 불 식 `b`는 ‘주어진 상태에서 `b`가 `true`로 평가된다’는
단언, 곧 `fun st => b.eval st = true`를 뜻한다. 이 변환에는 `bassertion`이라는 이름도 붙여 둔다.
-/

def bassertion (b : Bexp) (st : State) : Prop := b.eval st = true

/-!
`bassertion`에 관해 다음 성질이 유용하다. `b`가 `false`로 평가되면 이 단언은 성립하지 않는다. `h`로 식을
다시 쓰면 증명할 명제가 `¬ (false = true)`가 되고, `simp`는 두 불리언 값이 서로 다르다는 것을 안다.
-/

theorem bexp_eval_false {b : Bexp} {st : State} (h : b.eval st = false) :
    ¬ bassertion b st := by
  simp [bassertion, h]

/-!
이제 조건문의 호어 증명 규칙을 형식화하고 그 규칙이 옳음을 증명할 수 있다.

표기를 풀어 쓰면 두 전제는 다음과 같다.

```
{{ fun st => P st ∧ b.eval st = true }} c₁ {{ Q }}
{{ fun st => P st ∧ ¬ (b.eval st = true) }} c₂ {{ Q }}
```
-/

theorem hoare_if {P Q : Assertion} {b : Bexp} {c₁ c₂ : Com}
    (htrue : {{ P ∧ b }} c₁ {{ Q }})
    (hfalse : {{ P ∧ ¬ b }} c₂ {{ Q }}) :
    {{ P }} if (b) { c₁ } else { c₂ } {{ Q }} := by
  rw [validHoareTriple_def] at htrue hfalse ⊢
  intro st st' heval hpre
  inversion heval with
  | ifTrue hb hc =>
    exact htrue hc ⟨hpre, hb⟩
  | ifFalse hb hc =>
    rw [← Bool.not_eq_true] at hb
    exact hfalse hc ⟨hpre, hb⟩

/-!
#### 예제

이 규칙을 도입할 때 예로 든 프로그램이 원하는 명세를 만족한다는 사실을 형식적으로 증명해 보자.
-/

theorem if_example :
    {{True}}
      if (X = 0) {
        Y := 2
      } else {
        Y := X + 1
      }
    {{X ≤ Y}} := by
  apply hoare_if
  · -- then 분기
    apply hoare_consequence_pre
    · exact hoare_asgn
    · assertion_auto
  · -- else 분기
    apply hoare_consequence_pre
    · exact hoare_asgn
    · assertion_auto

/-!
여기서 한 번 더 줄일 수 있다. Lean에서 어떤 타입의 항이 올 자리에는 `(by <tactics>)`를 쓸 수
있다. 그러면 Lean이 전술을 실행해 얻은 증명 항을 그 자리에 넣는다. (식의 나머지 부분을 먼저
정교화하므로 전술을 실행할 때는 `P'`가 이미 정해져 있다.) 여기서는
`hoare_consequence_pre`의 두 번째 인수인 함의 `P ↠ P'`의 증명을 호출 위치에 바로 쓴다. 덕분에
`apply`로 `hoare_consequence_pre`를 적용한 뒤 별도 항목에서 목표를 증명하는 단계를 줄일 수 있다.
-/

theorem if_example' :
    {{True}}
      if (X = 0) {
        Y := 2
      } else {
        Y := X + 1
      }
    {{X ≤ Y}} := by
  apply hoare_if <;>
    apply hoare_consequence_pre hoare_asgn (by assertion_auto)

theorem if_example'' :
    {{True}} if (X = 0) { Y := 2 } else { Y := X + 1 } {{X ≤ Y}} := by
  apply hoare_if
  · apply hoare_consequence_pre hoare_asgn
    assertion_auto
  · apply hoare_consequence_pre hoare_asgn
    assertion_auto

theorem if_example''' :
    {{True}} if (X = 0) { Y := 2 } else { Y := X + 1 } {{X ≤ Y}} := by
  apply hoare_if <;> apply hoare_consequence_pre hoare_asgn <;> assertion_auto

/-!
#### 연습문제: 별 2개, 표준 (if_minus_plus)

`hoare_if`를 사용해 아래 정리를 증명하라. `ValidHoareTriple`의 정의를 펼치지 않는다. 즉,
`validHoareTriple_def`를 사용하지 않는다. 앞서 정의한 `assertion_auto` 전술이 도움이 될 수 있다.
-/

theorem if_minus_plus :
    {{True}}
      if (X ≤ Y) {
        Z := Y - X
      } else {
        Y := X + Z
      }
    {{Y = X + Z}} := by
  sorry

/-!
#### else 없는 조건문

이 연습문제에서는 Imp에 `if1 (b) { c }` 형태의 ‘else 없는 조건문’을 추가한다. `b`는 불 식이고
`c`는 명령이다. `b`가 `true`로 평가되면 `c`를 실행하고, `false`로 평가되면 `if1 (b) { c }`는
아무 일도 하지 않는다.

지금까지의 내용을 확실히 익힐 수 있도록 뒤의 연습문제로 넘어가기 전에 이 문제를 먼저 풀어 보길
권한다.

첫 단계는 명령의 구문을 확장하고 익숙한 표기법을 도입하는 것이다. (전역 이름 공간에 영향을 주지
않도록 별도 이름 공간에 이 부분을 작성해 두었다. 아래의 `scoped` 표기는 `namespace If1` 안에서만
유효하다.)
-/

namespace If1

inductive Com : Type where
  | skip : Com
  | asgn : Ident → Aexp → Com
  | seq : Com → Com → Com
  | cond : Bexp → Com → Com → Com
  | whileDo : Bexp → Com → Com
  | if1 : Bexp → Com → Com

/-!
새 명령 `if1`을 파싱하도록 `imp { }` 표기도 확장해야 한다.

**선택 세부 사항** (표기법 구현: 명령과 매크로 규칙). 이 부분은 건너뛰어도 된다.
-/

/--
else 없는 조건문 -/
scoped syntax "if1 " "(" imp_bexp ")" ppHardSpace "{" imp_com "}" :
  imp_com

namespace Com

open Lean Imp.Elab

scoped macro_rules
  | `(imp { $s }) => do
    let stx ← match s with
      | `(imp_com| skip) => ``(Com.skip)
      | `(imp_com| $x:ident) => ``(($x : Com))
      | `(imp_com| $c₁ ; $c₂) =>
        ``(Com.seq (imp {$c₁}) (imp {$c₂}))
      | `(imp_com| $x:ident := $a) =>
        ``(Com.asgn $x (aexp {$a}))
      | `(imp_com| if ($b) {$c₁} else {$c₂}) =>
        ``(Com.cond (bexp {$b}) (imp {$c₁}) (imp {$c₂}))
      | `(imp_com| while ($b) {$c}) =>
        ``(Com.whileDo (bexp {$b}) (imp {$c}))
      | `(imp_com| if1 ($b) {$c}) =>
        ``(Com.if1 (bexp {$b}) (imp {$c}))
      | `(imp_com| ~$c) => `(($c : Com))
      | _ => Macro.throwUnsupported
    return withSourceInfoOf s stx

end Com

open scoped Com

/-!
역정교화기도 같은 방법으로 새 인스턴스를 만든다. Imp 출력기는 명령 생성자의 이름 공간을
매개변수로 받으므로, `If1.Com`을 넘긴 출력기에 `if1`을 처리하는 경우 하나만 추가하면 된다.
-/

namespace Delab

open Lean PrettyPrinter Imp.Delab

@[app_unexpander Com.if1]
private def Com.unexpandIf1 : Unexpander
  | `($_ $b $c) => `(imp { if1 ($(getBexp b)) { $(getImp c) } })
  | _ => throw ()

attribute [app_unexpander Com.skip] unexpandComSkip
attribute [app_unexpander Com.asgn] unexpandComAsgn
attribute [app_unexpander Com.seq] unexpandComSeq
attribute [app_unexpander Com.cond] unexpandComCond
attribute [app_unexpander Com.whileDo] unexpandComWhileDo

end Delab

/-!
_(선택 세부 사항 끝.)_

#### 연습문제: 별 2개, 표준, 특히 유용 (if1_ceval)

아래 `Com.EvalR` 관계에 `if1`을 위한 평가 규칙 두 개를 추가하라. `if`의 규칙을 참고하면 된다. (여기서는
`}}`가 하나의 토큰이므로 기존 규칙처럼 닫는 중괄호 두 개 사이를 띄어 써야 한다.)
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
      EvalR (imp {if (b) {c₁} else {c₂} }) st st'
  | ifFalse {st st' : State} {b : Bexp} {c₁ c₂ : Com}
      (hb : b.eval st = false) (hc : EvalR c₂ st st') :
      EvalR (imp {if (b) {c₁} else {c₂} }) st st'
  | whileFalse {b : Bexp} {st : State} {c : Com}
      (hb : b.eval st = false) :
      EvalR (imp {while (b) {c} }) st st
  | whileTrue {st st' st'' : State} {b : Bexp} {c : Com}
      (hb : b.eval st = true) (hc : EvalR c st st')
      (hloop : Com.EvalR (imp {while (b) {c} }) st' st'') :
      EvalR (imp {while (b) {c} }) st st''
  -- 여기에 작성한다.

instance : HasEval Com State State where
  Eval := Com.EvalR

@[simp]
theorem Com.evalR_eq {c : Com} {st st' : State} :
    EvalR c st st' ↔ st =[ c ]=> st' := by rfl

attribute [app_delab Com.EvalR] HasEval.Delab.delabEvalR

/-!
규칙을 올바르게 정의했다면 다음 단위 테스트들은 새 규칙을 적용하고 불 식에 관한 부가 조건을
`rfl`로 처리하는 것만으로 증명할 수 있다.
-/

theorem if1true_test :
    ∅ =[ if1 (X = 0) { X := 1 } ]=> {X ↦ 1} := by
  sorry

theorem if1false_test :
    {X ↦ 2} =[ if1 (X = 0) { X := 1 } ]=> {X ↦ 2} := by
  sorry

/-!
이제 갱신한 `Com` 타입을 쓰도록 호어 삼중항의 정의를 다시 적어야 한다. `{{ P }} c {{ Q }}` 표기
자체는 여러 타입에 공통으로 쓸 수 있으므로 `HasTriple` 인스턴스만 하나 추가하면 된다.
-/

def ValidHoareTriple
    (P : Assertion) (c : Com) (Q : Assertion) : Prop :=
  ∀ {st st' : State},
    (st =[ c ]=> st') →
    P st →
    Q st'

instance : HasTriple Com where
  Triple := ValidHoareTriple

theorem validHoareTriple_def {P : Assertion} {c : Com}
    {Q : Assertion} :
    {{ P }} c {{ Q }} ↔ ∀ {st st' : State},
      (st =[ c ]=> st') →
      P st →
      Q st' := by rfl

attribute [irreducible] ValidHoareTriple

/-!
#### 연습문제: 별 2개, 표준 (hoare_if1)

`if1`의 호어 논리 증명 규칙을 설계하고 그 규칙이 타당함을 보이는 정리를 `hoare_if1`이라는
이름으로 서술하고 증명하라. `hoare_if`를 참고하자. 가능한 한 많은 else 없는 조건문의 정확성을
증명할 수 있도록 *완전한* 규칙을 만드는 것이 목표다. 아울러 규칙이 *조합적*이어야 한다. 즉,
전제에 등장하는 모든 Imp 명령은 결론에 등장하는 명령의 구문상 일부여야 한다.

힌트: Lean이 규칙의 일부를 단언으로 해석하지 못한다면 그 부분을 `{{ … }}`로 감싸 보자. 예를 들어
`P ∧ ¬ b`를 단언으로 읽게 하려면 `{{ P ∧ ¬ b }}`라고 쓴다.
-/

-- 여기에 작성한다.

/-!
예를 들어 `hoare_if1_good`에서처럼 다음 호어 삼중항의 타당성을 보일 수 있을 만큼 강한 규칙이어야
한다.

```
{{ X + Y = Z }}
if1 (Y ≠ 0) {
  X := X + Y
}
{{ X = Z }}
```

다음 연습문제에 앞서 새 `Com` 타입에 맞게 사전조건에 대한 귀결 규칙과 대입 규칙을 다시 서술해야
한다.
-/

theorem hoare_consequence_pre {P P' Q : Assertion} {c : Com}
    (hhoare : {{ P' }} c {{ Q }}) (himp : P ↠ P') :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st st' heval hpre
  exact hhoare heval (himp st hpre)

theorem hoare_asgn {Q : Assertion} {x : Ident} {a : Aexp} :
    {{Q [x ↦ a]}} x := a {{ Q }} := by
  rw [validHoareTriple_def]
  intro st st' heval hQ
  rw [Assertion.subst_apply] at hQ
  inversion heval with
  | asgn n h =>
    subst h
    exact hQ

/-!
#### 연습문제: 별 2개, 표준 (hoare_if1_good)

직접 만든 `if1` 규칙으로 다음 호어 삼중항이 타당하다는 사실을 증명하라.

힌트: 이번에도 구체적인 단언 사이의 함의는 `assertion_auto`로 처리할 수 있다. 자신이 만든 규칙에서
`assertion_auto`가 해결하지 못하는 목표가 남으면 직접 증명하거나, 규칙이 충분한 정보를 주는지 살펴보자.

힌트: 겉보기에 똑같은 목표인데도 `apply`가 규칙의 결론과 단일화할 수 없다는 오류("could not unify the
conclusion")를 낸다면, 이 연습문제 앞에 나온 정리(예: `hoare_skip`)를 `if1`이 추가된 새 Imp에 맞게
다시 증명하지 않고 사용했을 가능성이 크다. 두 명령은 똑같이 출력되지만 하나는 최상위 `Com`에, 다른
하나는 `If1.Com`에 속한다.
-/

theorem hoare_if1_good :
    {{ X + Y = Z }}
      if1 (Y ≠ 0) {
        X := X + Y
      }
    {{ X = Z }} := by
  sorry

end If1

/-!
### while 반복문

`while` 반복문의 호어 규칙은 *명령 불변식*(줄여서 *불변식*)에 기반한다. 불변식은 명령을 실행하기
전에 참이었다면 실행한 뒤에도 참임이 보장되는 단언이다.

즉, 단언 `P`가 `c`의 명령 불변식이라는 말은 다음 삼중항이 성립한다는 뜻이다.

```
{{P}} c {{P}}
```

`c`가 실행되는 도중에는 잠시 불변식이 거짓이 되어도 되지만 `c`가 끝날 때에는 다시 참이어야 한다.

`while` 규칙을 처음 만들어 본다면 다음처럼 쓸 수 있다.

```
       {{P}} c {{P}}
---------------------------
{{P}} while (b) { c } {{P}}
```

이 규칙은 타당하다. 전제에서 요구하듯 `P`가 `c`의 명령 불변식이면 반복문 본문이 몇 번 실행되든
반복문이 종료하는 시점에 `P`가 참이기 때문이다.

하지만 이 규칙에는 중요한 정보 두 가지가 빠져 있다. 첫째, 반복문은 `b`가 거짓이 되면 종료한다.
따라서 결론의 사후조건을 강화할 수 있다.

```
          {{P}} c {{P}}
---------------------------------
{{P}} while (b) { c } {{P ∧ ¬b}}
```

둘째, 반복문 본문은 `b`가 참일 때만 실행한다. 그러므로 전제의 사전조건도 강화할 수 있다.

```
        {{P ∧ b}} c {{P}}
--------------------------------- (hoare_while)
{{P}} while (b) { c } {{P ∧ ¬b}}
```

이것이 호어 논리의 `while` 규칙이다. 이 규칙에는 `skip`과 조건문의 특징이 함께 나타난다.

  - 본문을 한 번도 실행하지 않으면 `skip`과 마찬가지로 사전조건이 사후조건의 일부로 그대로 남는다.
  - 조건문처럼 하위 명령을 시작할 때 가드 `b`가 성립한다고 가정할 수 있다.
-/

theorem hoare_while {P : Assertion} {b : Bexp} {c : Com}
    (hhoare : {{P ∧ b}} c {{ P }}) :
    {{ P }} while (b) { c } {{P ∧ ¬ b}} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st st' heval hpre
  /-
  여기서는 `heval`에 대한 귀납법을 사용한다. 그래야 ‘반복을 계속하는’ 경우의 귀납 가설이 `c`뿐만
  아니라 반복문 전체를 다루기 때문이다. 임의의 명령에 대해 일반화하되 새 명령이 원래 반복문과
  같다는 등식을 남겨 둔다. 그러면 `while` 이외의 명령에 해당하는 경우는 이 등식이 모순이므로
  제외할 수 있다. -/
  generalize heq : (imp { while (b) { c } }) = cmd at heval
  induction heval with
  | whileFalse hb =>
    injection heq with hbeq hceq
    subst hbeq hceq
    exact ⟨hpre, by simp [hb]⟩
  | whileTrue hb hc hloop ih₁ ih₂ =>
    injection heq with hbeq hceq
    subst hbeq hceq
    apply ih₂ (hhoare hc ⟨hpre, hb⟩) (by rfl)
  | skip | asgn | seq | ifTrue | ifFalse =>
    contradiction

/-!
이 증명에서 반복문을 빠져나오는 경우에는 `simp [hb]`가 `b.eval st = false`로부터 사후조건의 `¬ b`
부분을 얻는다. 반복을 계속하는 경우에는 본문을 한 번 실행한 뒤 `hhoare`가 `P`를 다시 보장하므로
나머지 반복에 관한 귀납 가설 `ih₂`를 적용할 수 있다.

`P`를 `while (b) { c }`의 *루프 불변식*이라 부르는 조건은 다음과 같다.

```
{{P ∧ b}} c {{P}}
```

이 삼중항이 타당해야 한다.

이는 본문 실행을 시작할 때 `P`가 참이면 본문이 끝날 때도 `P`가 참이라는 뜻이다. `P`와 `b`가 서로
모순이면 사전조건이 거짓이므로 이 삼중항은 자명하게 성립한다.

예를 들어 `X = 0`은 다음 반복문의 루프 불변식이다.

```
while (X = 2) { X := 1 }
```

`X = 0`이면 프로그램이 본문에 들어갈 일이 없기 때문이다.

_퀴즈_: 각 줄에서 왼쪽 단언은 오른쪽 반복문의 루프 불변식인가?

```
1) Y = 0        while (X < 100) { X := X + 1 }

2) X = 0        while (X < 100) { X := X + 1 }

3) X < Y        while (true) { X := X + 1; Y := Y + 1 }

4) X = Y + Z    while (Y > 10) { Y := Y - 1; Z := Z + 1 }
```

마지막 프로그램에는

```
while (Y > 10) { Y := Y - 1; Z := Z + 1 }
```

흥미로운 루프 불변식이 있다.

```
X = Y + Z
```

이 불변식은 반복 가드와 모순되지 않지만 다음 명령의 명령 불변식은 아니다.

```
Y := Y - 1; Z := Z + 1
```

`X = 5`, `Y = 0`, `Z = 5`일 때 명령을 실행하면 `Y + Z`의 값이 `6`이 되기 때문이다(`Nat`에서는
`0 - 1 = 0`이다). 반복 가드 `Y > 10`은 이런 상황에서 본문을 실행하지 않도록 보장한다. 다음 장에서
이와 같은 루프 불변식을 더 만나게 된다.
-/

theorem while_example :
    {{X ≤ 3}}
      while (X ≤ 2) {
        X := X + 1
      }
    {{X = 3}} := by
  apply hoare_consequence_post
  · apply hoare_while
    apply hoare_consequence_pre
    · exact hoare_asgn
    · assertion_auto
  · assertion_auto

/-!
_퀴즈_: 세 문제를 더 풀어 보자. 각 줄에서 왼쪽 단언은 오른쪽 반복문의 루프 불변식인가?

```
1) X > 0        while (X = 0) { X := X - 1 }

2) X < 100      while (X < 100) { X := X + 1 }

3) X > 10       while (X > 10) { X := X + 1 }
```

반복문이 영원히 종료하지 않으면 어떤 사후조건을 써도 된다.
-/

theorem always_loop_hoare (Q : Assertion) :
    {{True}} while (true) { skip } {{ Q }} := by
  apply hoare_consequence_post
  · apply hoare_while
    apply hoare_post_true
    intro st
    exact True.intro
  · intro st ⟨_, hguard⟩
    simp at hguard

/-!
`ValidHoareTriple`의 정의를 떠올리면 놀라운 결과는 아니다. 사후조건이 성립해야 하는 것은 명령이
종료할 *때뿐*이다. 명령이 종료하지 않는다면 사후조건에 관해 무엇이든 증명할 수 있다.

명령이 종료함을 증명하지 않고 *종료한다면* 어떤 결과를 얻는지만 명시하는 호어 규칙은 *부분*
정확성 논리를 이룬다. 여기에 명령이 반드시 종료한다는 조건까지 더한 *전체* 정확성의 호어 규칙도
만들 수 있다. 전체 정확성은 이 책의 범위를 벗어난다.

#### 연습문제: 별 4개, 심화, 선택 (hoare_repeat)

이 연습문제에서는 `repeat { c } until (b)`라는 새 명령을 언어에 추가한다. `repeat`의 평가 규칙을
작성하고 이 명령이 들어 있는 프로그램에 사용할 호어 규칙을 추가하라. (*Logical
Foundations*의 `Auto` 장에 나온 예제에 이런 반복문의 평가 규칙이 있지만, 다시 보기 전에 직접 생각해
보자.)
-/

namespace RepeatExercise

inductive Com : Type where
  | skip : Com
  | asgn : Ident → Aexp → Com
  | seq : Com → Com → Com
  | cond : Bexp → Com → Com → Com
  | whileDo : Bexp → Com → Com
  | repeatUntil : Com → Bexp → Com

/-!
`repeat`는 `while`과 비슷하지만 본문을 실행한 *뒤에* 가드를 검사하고, 가드가 *거짓*인 동안
반복한다. 따라서 본문을 언제나 적어도 한 번은 실행한다.

새 명령 `repeat`를 파싱하도록 `imp { }` 표기도 확장해야 한다.

**선택 세부 사항** (표기법 구현: 명령과 매크로 규칙). 이 부분은 건너뛰어도 된다.
-/

/--
repeat 반복문 -/
scoped syntax "repeat" ppHardSpace "{" ppLine imp_com
  ppDedent(ppLine "}") " until " "(" imp_bexp ")" : imp_com

open Lean in
scoped macro_rules
  | `(imp { $x:ident }) =>
    if x.getId == `skip then `(Com.skip)
    else pure x
  | `(imp { $c1; $c2 }) =>
    `(Com.seq (imp {$c1}) (imp {$c2}))
  | `(imp { $x:ident := $a }) =>
    `(Com.asgn $x (aexp {$a}))
  | `(imp { if ($b) {$c1} else {$c2} }) =>
    `(Com.cond (bexp {$b}) (imp {$c1}) (imp {$c2}))
  | `(imp { while ($b) {$c} }) =>
    `(Com.whileDo (bexp {$b}) (imp {$c}))
  | `(imp { repeat {$c} until ($b) }) =>
    `(Com.repeatUntil (imp {$c}) (bexp {$b}))
  | `(imp { ~$c }) =>
    pure c

namespace Delab

open Lean PrettyPrinter Imp.Delab

@[app_unexpander Com.repeatUntil]
private def Com.unexpandRepeatUntil : Unexpander
  | `($_ $c $b) =>
      `(imp { repeat { $(getImp c) } until ($(getBexp b)) })
  | _ => throw ()

attribute [app_unexpander Com.skip] unexpandComSkip
attribute [app_unexpander Com.asgn] unexpandComAsgn
attribute [app_unexpander Com.seq] unexpandComSeq
attribute [app_unexpander Com.cond] unexpandComCond
attribute [app_unexpander Com.whileDo] unexpandComWhileDo

end Delab

/-!
_(선택 세부 사항 끝.)_

아래 `Com.EvalR`에 `repeat`의 규칙을 추가하라. `while`의 규칙을 참고하되, `repeat`는 본문을
적어도 한 번 실행하고 가드가 참이 되면 종료한다는 점에 주의하자.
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
      EvalR (imp {if (b) {c₁} else {c₂} }) st st'
  | ifFalse {st st' : State} {b : Bexp} {c₁ c₂ : Com}
      (hb : b.eval st = false) (hc : EvalR c₂ st st') :
      EvalR (imp {if (b) {c₁} else {c₂} }) st st'
  | whileFalse {b : Bexp} {st : State} {c : Com}
      (hb : b.eval st = false) :
      EvalR (imp {while (b) {c} }) st st
  | whileTrue {st st' st'' : State} {b : Bexp} {c : Com}
      (hb : b.eval st = true) (hc : EvalR c st st')
      (hloop : Com.EvalR (imp {while (b) {c} }) st' st'') :
      EvalR (imp {while (b) {c} }) st st''
  -- 여기에 작성한다.

instance : HasEval Com State State where
  Eval := Com.EvalR

@[simp]
theorem Com.evalR_eq {c : Com} {st st' : State} :
    EvalR c st st' ↔ st =[ c ]=> st' := by rfl

attribute [app_delab Com.EvalR] HasEval.Delab.delabEvalR

/-!
위에서 쓴 정의 두 개가 새 `Com.EvalR`을 사용하도록 이곳에 다시 적었다.
-/

def ValidHoareTriple
    (P : Assertion) (c : Com) (Q : Assertion) : Prop :=
  ∀ {st st' : State},
    (st =[ c ]=> st') →
    P st →
    Q st'

instance : HasTriple Com where
  Triple := ValidHoareTriple

theorem validHoareTriple_def {P : Assertion} {c : Com}
    {Q : Assertion} :
    {{ P }} c {{ Q }} ↔ ∀ {st st' : State},
      (st =[ c ]=> st') →
      P st →
      Q st' := by rfl

attribute [irreducible] ValidHoareTriple

/-!
`ex1Repeat`가 올바르게 평가됨을 증명해 `repeat`의 평가 규칙을 제대로 정의했는지 확인하라.
-/

def ex1Repeat : Com :=
  imp {
    repeat {
      X := 1;
      Y := Y + 1
    } until (X = 1)
  }

theorem ex1Repeat_works :
    ∅ =[ ex1Repeat ]=> {Y ↦ 1, X ↦ 1} := by
  sorry

/-!
이제 `repeat` 명령에 알맞은 증명 규칙을 정리 `hoare_repeat`로 서술하고 증명하라. `hoare_while`을
참고해 가능한 한 정밀한 규칙을 만들어 보자.
-/

-- 여기에 작성한다.

/-!
규칙이 충분히 강한지 알아보려면 아래의 타당한 호어 삼중항을 자신이 만든 규칙으로 증명할 수 있는지
비형식적으로 확인하라.

```
{{ X > 0 }}
repeat {
  Y := X;
  X := X - 1
} until (X = 0)
{{ X = 0 ∧ Y > 0 }}
```
-/

end RepeatExercise

/-!
## 요약

지금까지 Imp 프로그램을 추론하는 도구로 호어 논리를 소개했다.

호어 논리의 규칙은 다음과 같다.

```
     --------------------------          (hoare_asgn)
     {{Q [X ↦ a]}} X := a {{Q}}

        --------------------             (hoare_skip)
        {{ P }} skip {{ P }}

         {{ P }} c₁ {{ Q }}
         {{ Q }} c₂ {{ R }}
        ----------------------            (hoare_seq)
        {{ P }} c₁; c₂ {{ R }}

        {{P ∧   b}} c₁ {{Q}}
        {{P ∧ ¬ b}} c₂ {{Q}}
------------------------------------       (hoare_if)
{{P}} if (b) { c₁ } else { c₂ } {{Q}}

         {{P ∧ b}} c {{P}}
 -----------------------------------    (hoare_while)
 {{P}} while (b) { c } {{P ∧ ¬ b}}

          {{P'}} c {{Q'}}
             P ↠ P'
             Q' ↠ Q
   -----------------------------  (hoare_consequence)
          {{P}} c {{Q}}
```

이 장에서는 호어 논리의 규칙을 *정의*하고 그 규칙들이 건전함을 증명했다. 이제부터는 호어 논리
*안에서* 개별 프로그램이 주어진 호어 삼중항을 만족한다는 사실을 증명할 수 있다. 다음 장에서는 더
흥미로운 프로그램의 동작이 주어진 명세를 만족함을 호어 논리로 증명하는 방법을 살펴본다.

이때는 `validHoareTriple_def`로 호어 삼중항의 정의를 다시 펼치지 않아도 된다는 점이 중요하다.
앞으로는 호어 논리의 규칙만으로 프로그램을 추론한다.

## 추가 연습문제

### havoc 명령

이 연습문제에서는 `havoc` 명령의 증명 규칙을 도출한다. `havoc`은 *Logical Foundations*의 `Imp` 장에
나온 비결정적 식 `any`와 비슷하다.

먼저 이 작업을 별도 이름 공간에 넣고 `Equiv` 장에서 다룬 Himp 명령의 구문과 큰 단계 의미론을 다시
살펴본다.
-/

namespace HimpHoare

inductive Com : Type where
  | skip : Com
  | asgn : Ident → Aexp → Com
  | seq : Com → Com → Com
  | cond : Bexp → Com → Com → Com
  | whileDo : Bexp → Com → Com
  | havoc : Ident → Com

/-!
새 명령 `havoc`을 파싱하고 같은 표기로 다시 출력하도록 `imp { }` 표기도 확장해야 한다.

**선택 세부 사항** (표기법 구현: 명령과 매크로 규칙). 이 부분은 건너뛰어도 된다.
-/

/--
Havoc은 비결정적으로 고른 수를 변수에 대입한다(`havoc x;`). `skip`과 마찬가지로 `havoc`은
예약어가 아니다. 이 생성 규칙은 임의의 식별자를 받아들이고 아래 매크로가 `havoc` 이외의 식별자를
거부한다. -/
scoped syntax ident ident : imp_com

open Lean in
scoped macro_rules
  | `(imp { $x:ident }) =>
    if x.getId == `skip then `(Com.skip)
    else pure x
  | `(imp { $c1; $c2 }) =>
    `(Com.seq (imp {$c1}) (imp {$c2}))
  | `(imp { $x:ident := $a }) =>
    `(Com.asgn $x (aexp {$a}))
  | `(imp { if ($b) {$c1} else {$c2} }) =>
    `(Com.cond (bexp {$b}) (imp {$c1}) (imp {$c2}))
  | `(imp { while ($b) {$c} }) =>
    `(Com.whileDo (bexp {$b}) (imp {$c}))
  | `(imp { $h:ident $x:ident }) =>
    if h.getId == `havoc then `(Com.havoc $x)
    else Macro.throwErrorAt h s!"expected 'havoc', got '{h.getId}'"
  | `(imp { ~$c }) =>
    pure c

namespace Delab

open Lean PrettyPrinter Imp.Delab

@[app_unexpander Com.havoc]
private def Com.unexpandHavoc : Unexpander
  | `($_ $x:ident) => `(imp { $(mkIdent `havoc):ident $x:ident })
  | _ => throw ()

attribute [app_unexpander Com.skip] unexpandComSkip
attribute [app_unexpander Com.asgn] unexpandComAsgn
attribute [app_unexpander Com.seq] unexpandComSeq
attribute [app_unexpander Com.cond] unexpandComCond
attribute [app_unexpander Com.whileDo] unexpandComWhileDo

end Delab

/-!
선택 세부 사항 끝.)_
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
      EvalR (imp {if (b) {c₁} else {c₂} }) st st'
  | ifFalse {st st' : State} {b : Bexp} {c₁ c₂ : Com}
      (hb : b.eval st = false) (hc : EvalR c₂ st st') :
      EvalR (imp {if (b) {c₁} else {c₂} }) st st'
  | whileFalse {b : Bexp} {st : State} {c : Com}
      (hb : b.eval st = false) :
      EvalR (imp {while (b) {c} }) st st
  | whileTrue {st st' st'' : State} {b : Bexp} {c : Com}
      (hb : b.eval st = true) (hc : EvalR c st st')
      (hloop : Com.EvalR (imp {while (b) {c} }) st' st'') :
      EvalR (imp {while (b) {c} }) st st''
  | havoc {st : State} {x : Ident} {n : Nat} :
      EvalR (imp {havoc x}) st (x →ₜ n ; st)

instance : HasEval Com State State where
  Eval := Com.EvalR

@[simp]
theorem Com.evalR_eq {c : Com} {st st' : State} :
    EvalR c st st' ↔ st =[ c ]=> st' := by rfl

attribute [app_delab Com.EvalR] HasEval.Delab.delabEvalR

/-!
호어 삼중항의 정의는 이전과 완전히 같다.
-/

def ValidHoareTriple
    (P : Assertion) (c : Com) (Q : Assertion) : Prop :=
  ∀ {st st' : State},
    (st =[ c ]=> st') →
    P st →
    Q st'

instance : HasTriple Com where
  Triple := ValidHoareTriple

theorem validHoareTriple_def {P : Assertion} {c : Com}
    {Q : Assertion} :
    {{ P }} c {{ Q }} ↔ ∀ {st st' : State},
      (st =[ c ]=> st') →
      P st →
      Q st' := by rfl

attribute [irreducible] ValidHoareTriple

/-!
사전조건에 대한 귀결 규칙도 이전과 완전히 같다.
-/

theorem hoare_consequence_pre {P P' Q : Assertion} {c : Com}
    (hhoare : {{ P' }} c {{ Q }}) (himp : P ↠ P') :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st st' heval hpre
  apply_rules

/-!
#### 연습문제: 별 3개, 심화 (hoare_havoc)

`havoc_pre`를 정의해 아래 `havoc` 명령의 호어 규칙을 완성하고 그 규칙이 옳음을 증명하라.
-/

def havoc_pre (x : Ident) (Q : Assertion) (st : State) : Prop :=
  sorry

theorem hoare_havoc {Q : Assertion} {x : Ident} :
    {{ fun st => havoc_pre x Q st }} havoc x {{ Q }} := by
  sorry

/-!
#### 연습문제: 별 3개, 심화 (havoc_post)

주어진 명령을 하나도 바꾸지 않고 다음 증명을 완성하라. 증명이 안 된다면 `havoc_pre`의 정의가
너무 강할 가능성이 크다. `havoc_post`를 증명할 수 있도록 조건을 완화하는 방법을 찾아보자.

힌트: 여기서는 앞서 만든 `assertion_auto` 전술이 도움이 되지 않으므로 직접 증명해야 한다.
-/

theorem havoc_post {P : Assertion} {x : Ident} :
    {{ P }}
    havoc x
    {{ fun st => ∃ (n : Nat), ({{ P [x ↦ ~(.num n)] }}) st }} := by
  apply hoare_consequence_pre
  · exact hoare_havoc
  · sorry

end HimpHoare

/-!
### Assert와 Assume

#### 연습문제: 별 4개, 표준 (assert_vs_assume)

이 연습문제에서는 Imp에 `assert`와 `assume` 두 명령을 추가한다. 두 명령 모두 실행이 프로그램의
해당 지점에 도달할 때마다 특정 단언이 성립해야 함을 나타내지만 동작은 다음과 같이 다르다.

  - `assert` 문이 실패하면 프로그램은 오류 상태로 들어가 종료한다.
  - `assume` 문이 실패하면 프로그램에 대한 평가 자체가 성립하지 않는다. 실행이 막히므로 최종
    상태도 없다.

새 명령 집합은 다음과 같다.
-/

namespace HoareAssertAssume

inductive Com : Type where
  | skip : Com
  | asgn : Ident → Aexp → Com
  | seq : Com → Com → Com
  | cond : Bexp → Com → Com → Com
  | whileDo : Bexp → Com → Com
  | assert : Bexp → Com
  | assume : Bexp → Com

/-!
새 명령 `assert`와 `assume`을 파싱하도록 `imp { }` 표기도 확장해야 한다.

**선택 세부 사항** (표기법 구현: 명령과 매크로 규칙). 이 부분은 건너뛰어도 된다.
-/

/--
`assert`와 `assume`은 예약어가 아니다. 이 생성 규칙은 임의의 식별자를 받아들이고, 아래 매크로가
두 이름 이외의 식별자를 거부한다. -/
scoped syntax ident " (" imp_bexp ")" : imp_com

open Lean in
scoped macro_rules
  | `(imp { $x:ident }) =>
    if x.getId == `skip then `(Com.skip)
    else pure x
  | `(imp { $h:ident ($b) }) =>
    if h.getId == `assert then `(Com.assert (bexp {$b}))
    else if h.getId == `assume then `(Com.assume (bexp {$b}))
    else
      Macro.throwErrorAt h
        s!"expected 'assert' or 'assume', got '{h.getId}'"
  | `(imp { $c1; $c2 }) =>
    `(Com.seq (imp {$c1}) (imp {$c2}))
  | `(imp { $x:ident := $a }) =>
    `(Com.asgn $x (aexp {$a}))
  | `(imp { if ($b) {$c1} else {$c2} }) =>
    `(Com.cond (bexp {$b}) (imp {$c1}) (imp {$c2}))
  | `(imp { while ($b) {$c} }) =>
    `(Com.whileDo (bexp {$b}) (imp {$c}))
  | `(imp { ~$c }) =>
    pure c

namespace Delab

open Lean PrettyPrinter Imp.Delab

@[app_unexpander Com.assert]
private def Com.unexpandAssert : Unexpander
  | `($_ $b) => `(imp { $(mkIdent `assert):ident ($(getBexp b)) })
  | _ => throw ()

@[app_unexpander Com.assume]
private def Com.unexpandAssume : Unexpander
  | `($_ $b) => `(imp { $(mkIdent `assume):ident ($(getBexp b)) })
  | _ => throw ()

attribute [app_unexpander Com.skip] unexpandComSkip
attribute [app_unexpander Com.asgn] unexpandComAsgn
attribute [app_unexpander Com.seq] unexpandComSeq
attribute [app_unexpander Com.cond] unexpandComCond
attribute [app_unexpander Com.whileDo] unexpandComWhileDo

end Delab

/-!
_(선택 세부 사항 끝.)_

`assert`와 `assume`의 동작을 정의하려면 단언 실패를 나타내는 오류 표기가 필요하다. 그래서
`Com.EvalR`이 시작 상태를 최종 상태 또는 `error`와 연결하도록 관계를 바꾼다. `Result` 타입은
프로그램의 최종 결과가 상태인지 오류인지를 나타낸다.
-/

inductive Result : Type where
  | normal (st : State) : Result
  | error : Result

/-!
이제 새 언어의 평가 관계를 정의할 수 있다.
-/

inductive Com.EvalR : Com → State → Result → Prop where
  /-
  기존 규칙 중 일부를 수정했다. -/
  | skip {st : State} :
      EvalR (imp {skip}) st (.normal st)
  | asgn {st : State} {a : Aexp} {n : Nat} {x : Ident}
      (h : a.eval st = n) :
      EvalR (imp {x := a}) st (.normal (x →ₜ n ; st))
  | seqNormal {c₁ c₂ : Com} {st st' : State} {r : Result}
      (h₁ : EvalR c₁ st (.normal st')) (h₂ : EvalR c₂ st' r) :
      EvalR (imp {c₁; c₂}) st r
  | seqError {c₁ c₂ : Com} {st : State} (h : EvalR c₁ st .error) :
      EvalR (imp {c₁; c₂}) st .error
  | ifTrue {st : State} {r : Result} {b : Bexp} {c₁ c₂ : Com}
      (hb : b.eval st = true) (hc : EvalR c₁ st r) :
      EvalR (imp {if (b) {c₁} else {c₂} }) st r
  | ifFalse {st : State} {r : Result} {b : Bexp} {c₁ c₂ : Com}
      (hb : b.eval st = false) (hc : EvalR c₂ st r) :
      EvalR (imp {if (b) {c₁} else {c₂} }) st r
  | whileFalse {b : Bexp} {st : State} {c : Com}
      (hb : b.eval st = false) :
      EvalR (imp {while (b) {c} }) st (.normal st)
  | whileTrueNormal {st st' : State} {r : Result} {b : Bexp} {c : Com}
      (hb : b.eval st = true) (hc : EvalR c st (.normal st'))
      (hloop : EvalR (imp {while (b) {c} }) st' r) :
      EvalR (imp {while (b) {c} }) st r
  | whileTrueError {st : State} {b : Bexp} {c : Com}
      (hb : b.eval st = true) (hc : EvalR c st .error) :
      EvalR (imp {while (b) {c} }) st .error
  /-
  Assert와 Assume의 규칙 -/
  | assertTrue {st : State} {b : Bexp} (hb : b.eval st = true) :
      EvalR (imp {assert (b)}) st (.normal st)
  | assertFalse {st : State} {b : Bexp} (hb : b.eval st = false) :
      EvalR (imp {assert (b)}) st .error
  | assume {st : State} {b : Bexp} (hb : b.eval st = true) :
      EvalR (imp {assume (b)}) st (.normal st)

instance : HasEval Com State Result where
  Eval := Com.EvalR

@[simp]
theorem Com.evalR_eq {c : Com} {st : State} {res : Result} :
    EvalR c st res ↔ st =[ c ]=> res := by rfl

attribute [app_delab Com.EvalR] HasEval.Delab.delabEvalR

/-!
호어 삼중항도 다시 정의한다. 이제 `{{ P }} c {{ Q }}`는 `P`를 만족하는 상태에서 `c`의 실행을
시작해 결과 `r`로 종료하면, `r`이 오류가 아니며 `r`에 담긴 상태가 `Q`를 만족한다는 뜻이다.
-/

def ValidHoareTriple
    (P : Assertion) (c : Com) (Q : Assertion) : Prop :=
  ∀ {st : State} {r : Result},
    (st =[ c ]=> r) → P st →
    ∃ st' : State, r = Result.normal st' ∧ Q st'

instance : HasTriple Com where
  Triple := ValidHoareTriple

theorem validHoareTriple_def {P : Assertion} {c : Com}
    {Q : Assertion} :
    {{ P }} c {{ Q }} ↔ ∀ {st : State} {r : Result},
      (st =[ c ]=> r) → P st →
      ∃ st' : State, r = Result.normal st' ∧ Q st' := by rfl

attribute [irreducible] ValidHoareTriple

/-!
바뀐 정의를 이해했는지 확인해 보자. `assume` 문은 만족하지만 `assert` 문은 만족하지 않는
사전조건과 사후조건의 예를 들어라.
-/

theorem assert_assume_differ :
    ∃ (P : Assertion) (b : Bexp) (Q : Assertion),
    ({{ P }} assume (b) {{ Q }})
    ∧ ¬ ({{ P }} assert (b) {{ Q }}) := by
  sorry

/-!
그런 다음 `assert`에 대해 타당한 어떤 삼중항이든 `assert`를 `assume`으로 바꿔도 타당함을
증명하라.
-/

theorem assert_implies_assume {P : Assertion} {b : Bexp}
    {Q : Assertion}
    (hhoare : {{ P }} assert (b) {{ Q }}) :
    {{ P }} assume (b) {{ Q }} := by
  sorry

/-!
다음은 기존 호어 규칙의 증명을 새 의미론에 맞춰 옮긴 것이다. 이 부분은 따로 작성할 것이 없다.
-/

theorem hoare_asgn {Q : Assertion} {x : Ident} {a : Aexp} :
    {{Q [x ↦ a]}} x := a {{ Q }} := by
  rw [validHoareTriple_def]
  intro st r heval hQ
  rw [Assertion.subst_apply] at hQ
  inversion heval with
  | asgn n h =>
    exists (x →ₜ n ; st)
    subst h
    exact ⟨by rfl, hQ⟩

theorem hoare_consequence_pre {P P' Q : Assertion} {c : Com}
    (hhoare : {{ P' }} c {{ Q }}) (himp : P ↠ P') :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st r hc hpre
  apply_rules

theorem hoare_consequence_post {P Q Q' : Assertion} {c : Com}
    (hhoare : {{ P }} c {{ Q' }}) (himp : Q' ↠ Q) :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st r hc hpre
  obtain ⟨st', hr, hQ'⟩ := hhoare hc hpre
  exists st'
  exact ⟨hr, himp _ hQ'⟩

theorem hoare_seq {P Q R : Assertion} {c₁ c₂ : Com}
    (h₁ : {{ Q }} c₂ {{R}}) (h₂ : {{ P }} c₁ {{ Q }}) :
    {{ P }} c₁; c₂ {{R}} := by
  rw [validHoareTriple_def] at h₁ h₂ ⊢
  intro st r heval hpre
  inversion heval with
  | seqNormal _ hc₁ hc₂ =>
    apply h₁ hc₂
    specialize h₂ hc₁ hpre
    obtain ⟨st'', heq, hQ⟩ := h₂
    injection heq with e
    subst e
    exact hQ
  | seqError hc₁ =>
    -- 모순되는 가설 찾기
    specialize h₂ hc₁ hpre
    obtain ⟨st', hC, _⟩ := h₂
    contradiction

/-!
나머지 증명 규칙도 확인해 보자.
-/

theorem hoare_skip {P : Assertion} :
    {{ P }} skip {{ P }} := by
  rw [validHoareTriple_def]
  intro st r h hpre
  inversion h
  exists st

theorem hoare_if {P Q : Assertion} {b : Bexp} {c₁ c₂ : Com}
    (htrue : {{ P ∧ b}} c₁ {{ Q }})
    (hfalse : {{ P ∧ ¬ b}} c₂ {{ Q }}) :
    {{ P }} if (b) { c₁ } else { c₂ } {{ Q }} := by
  rw [validHoareTriple_def] at htrue hfalse ⊢
  intro st r heval hpre
  inversion heval with
  | ifTrue hb hc =>
    -- b가 참인 경우다. `htrue`에는 `P st ∧ b.eval st = true`의 증명이 필요하다. `apply_rules`가
    -- `And.intro`를 적용해 `hpre`와 `hb`로부터 이 증명을 구성한다. 논리곱 도입은 이 전술이 기본으로
    -- 자동 적용하는 규칙에 포함되지 않는다.
    apply_rules [And.intro]
  | ifFalse hb hc =>
    -- b가 거짓인 경우
    apply hfalse hc
    exact ⟨hpre, by simp [hb]⟩

theorem hoare_while {P : Assertion} {b : Bexp} {c : Com}
    (hhoare : {{P ∧ b}} c {{ P }}) :
    {{ P }} while (b) { c } {{ P ∧ ¬ b}} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st r heval hpre
  generalize heq : (imp { while (b) { c } }) = cmd at heval
  induction heval generalizing P with
  | @whileFalse _ st _ hb =>
    injection heq with hbeq hceq
    subst hbeq hceq
    exists st
    simp_all
  | whileTrueNormal hb hc hloop ih₁ ih₂ =>
    injection heq with hbeq hceq
    subst hbeq hceq
    apply ih₂ hhoare _ (by rfl)
    obtain ⟨s₁, heq₁, hs₁⟩ := hhoare hc ⟨hpre, hb⟩
    injection heq₁ with he
    subst he
    exact hs₁
  | whileTrueError hb hc =>
    injection heq with hbeq hceq
    subst hbeq hceq
    obtain ⟨s₁, heq₁, hs₁⟩ := hhoare hc ⟨hpre, hb⟩
    simp at heq₁
  | skip | asgn | seqNormal | seqError | ifTrue | ifFalse | assertTrue
      | assertFalse | assume =>
    contradiction

/-!
마지막으로 `assert`와 `assume`의 호어 규칙을 서술하고 이 규칙으로 간단한 프로그램의 정확성을
증명하라. 규칙의 이름은 `hoare_assert`와 `hoare_assume`으로 한다.
-/

-- 여기에 작성한다.

/-!
직접 만든 규칙으로 다음 삼중항을 증명하라.
-/

theorem assert_assume_example :
    {{True}}
      assume (X = 1);
      X := X + 1;
      assert (X = 2)
    {{True}} := by
  sorry

end HoareAssertAssume
