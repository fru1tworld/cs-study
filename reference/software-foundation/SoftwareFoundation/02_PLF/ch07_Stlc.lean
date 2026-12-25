-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
import SoftwareFoundation.«02_PLF».Support.TS.StlcCommon
import SoftwareFoundation.«02_PLF».ch05_Smallstep

import SoftwareFoundation.«02_PLF».Support.SFLCompat

/-!
# Stlc: 단순 타입 람다 계산

단순 타입 람다 계산(STLC)은 *함수 추상화*라는 핵심 개념을 담은 작은 계산 체계다. 실제 프로그래밍 언어라면 거의
어디서나 함수, 프로시저, 메서드 같은 형태로 함수 추상화를 만날 수 있다.

이 계산 체계의 구문, 작은 단계 의미론, 타입 규칙과 그 주요 성질인 진행성과 보존성을 형식화하는 순서는 앞 장과 같다.
다만 이번에는 *변수 바인딩*과 *치환*을 어떻게 다룰지가 새로운 과제다. 이를 해결하려면 조금 더 작업이 필요하다.

유명한 *람다 큐브*(*바렌드레흐트 큐브*라고도 한다)에서 STLC는 앞면 왼쪽 아래 꼭짓점에 놓인다. 이 큐브는 단순한 핵심
계산 체계에 추가할 수 있는 기능 세 종류를 나타낸다.

                           Calculus of Constructions
      type operators +--------+
                    /|       /|
                   / |      / |
     polymorphism +--------+  |
                  |  |     |  |
                  |  +-----|--+
                  | /      | /
                  |/       |/
                  +--------+ dependent types
                STLC

아래에서 위로 이동하면 `∀ α : Type, α → α` 같은 *다형 타입*을 추가한다. 다형성*만* 추가한 것이 지라르–레이놀즈의
유명한 계산 체계 System F다.

앞에서 뒤로 이동하면 `List` 같은 *타입 연산자*를 추가한다.

왼쪽에서 오른쪽으로 이동하면 `∀ n m : Nat, n = m` 같은 *의존 타입*을 추가한다.

뒷면 오른쪽 위 꼭짓점에서는 세 기능이 모두 만난다. 이를 *구성 계산*(Calculus of Constructions)이라고 한다.
코캉과 위에가 처음 연구한 이 계산 체계는 Lean 논리의 토대다.

## 개요

STLC는 불리언, 수, 문자열과 같은 *기본 타입* 몇 가지에서 출발한다. 무엇을 기본 타입으로 택해도 언어의 정의와 이론적
성질을 다루는 방식은 같으므로, 여기서는 간단히 `Bool`만 사용한다. 다음 장에서는 기본 타입을 추가하는 방법을
살펴보고, 이후에는 순서쌍, 레코드, 부분 타입, 가변 상태 등의 기능을 추가해 순수 STLC를 확장한다.

불리언 상수와 조건식에서 출발해 다음 세 가지를 추가한다.

  - 변수
  - 함수 추상화
  - 함수 적용

이제 STLC의 항 `t`를 만드는 추상 구문 생성자는 다음과 같다. 먼저 비형식적인 BNF 표기로 쓰고 아래에서 형식화한다.

    t ::= x                     (variable)
        | λ x : T . t           (abstraction)
        | t t                   (application)
        | true                  (constant true)
        | false                 (constant false)
        | if t then t else t    (conditional)

함수 추상화 `λx:T. t`에 쓰이는 그리스 문자 λ(람다)에서 람다 계산이라는 이름이 나왔다. 변수 `x`를 함수의
*매개변수*, 항 `t`를 *본문*이라고 한다. 표기 `:T`는 이 함수에 전달할 수 있는 인수의 *타입*을 지정한다.

STLC의 타입에는 불리언 상수 `true`, `false`와 불리언 값을 내는 복합적인 계산을 분류하는 `Bool`이 있다. Lean과
마찬가지로 함수는 *화살표 타입*으로 분류한다.

    T ::= Bool
        | T → T

STLC 항의 예를 살펴보자.

  - `λx:Bool. x`

    불리언의 항등 함수.

  - `(λx:Bool. x) true`

    불리언 항등 함수를 불리언 값 `true`에 적용한 항.

  - `λx:Bool. if x then false else true`

    불리언 부정 함수.

  - `λx:Bool. true`

    어떤 불리언 인수에도 `true`를 돌려주는 상수 함수.

  - `λx:Bool. λy:Bool. x`

    불리언 두 개를 받아 첫 번째 값을 돌려주는 함수. (Lean과 마찬가지로 람다 계산에서 인수 두 개를 받는 함수는 실제로
    인수 하나를 받는 함수이고, 그 본문이 다시 인수 하나를 받는 함수다.)

  - `(λx:Bool. λy:Bool. x) false true`

    불리언 두 개를 받아 첫 번째 값을 돌려주는 함수에 `false`와 `true`를 차례로 적용한 항. (Lean처럼 함수 적용은
    왼쪽으로 결합한다. 따라서 이 식은 `((λx:Bool. λy:Bool. x) false) true`로 해석한다.)

  - `λf:Bool → Bool. f (f true)`

    *함수* `f`(불리언에서 불리언으로 가는 함수)를 인수로 받아, `f`를 `true`에 적용하고 그 결과에 다시 `f`를
    적용하는 고차 함수.

  - `(λf:Bool → Bool. f (f true)) (λx:Bool. false)`

    같은 고차 함수를 언제나 `false`를 돌려주는 함수에 적용한 항.

마지막 두 예처럼 STLC에서는 *고차* 함수를 쓸 수 있다. 다른 함수를 인수로 받거나 결과로 반환할 수 있고, 두 가지를
함께 할 수도 있다.

STLC에는 *이름 있는* 함수를 정의하는 기본 구문이 없으므로 모든 함수가 익명이다. MoreStlc 장에서 보겠지만 함수에
이름을 붙이는 기능은 쉽게 추가할 수 있다. 이름을 짓고 바인딩하는 기본 원리가 같기 때문이다.

이제 앞에서 본 각 예의 타입을 살펴보자.

  - `λx:Bool. x`의 타입은 `Bool → Bool`이다.
  - `(λx:Bool. x) true`의 타입은 `Bool`이다.
  - `λx:Bool. if x then false else true`의 타입은 `Bool → Bool`이다.
  - `λx:Bool. true`의 타입은 `Bool → Bool`이다.
  - `λx:Bool. λy:Bool. x`의 타입은 `Bool → Bool → Bool`, 즉 `Bool → (Bool → Bool)`이다.
  - `(λx:Bool. λy:Bool. x) false`의 타입은 `Bool → Bool`이다.
  - `(λx:Bool. λy:Bool. x) false true`의 타입은 `Bool`이다.

마지막 고차 함수 예 두 개는 일부러 목록에서 뺐다. 이어지는 퀴즈에서 타입을 직접 구해 보자.

#### 퀴즈

다음 항의 타입은 무엇인가?

    λf:Bool → Bool. f (f true)

  - (A) `Bool → (Bool → Bool)`
  - (B) `(Bool → Bool) → Bool`
  - (C) `Bool → Bool`
  - (D) `Bool`
  - (E) 위 보기 중 없음

#### 퀴즈

이번 항의 타입은 무엇인가?

    (λf:Bool → Bool. f (f true)) (λx:Bool. false)

  - (A) `Bool → (Bool → Bool)`
  - (B) `(Bool → Bool) → Bool`
  - (C) `Bool → Bool`
  - (D) `Bool`
  - (E) 위 보기 중 없음

## 구문

이제 STLC의 구문을 형식화한다.
-/

namespace Stlc

open scoped MyGetElem

/-!
### 타입
-/

inductive Ty where
  | bool
  | arrow (τ₁ τ₂ : Ty)

/-!
### 항
-/

inductive Tm where
  | var (x : String)
  | app (t₁ t₂ : Tm)
  | abs (x : String) (τ : Ty) (t : Tm)
  | tru
  | fls
  | ite (c t e : Tm)

/-!
위 생성자로 STLC 구문을 정확하게 표현할 수 있지만, 생성자만으로 식을 쓰면 금세 읽기가 어려워진다. Types 장에서처럼
구체 구문을 위한 표기법을 마련하자.

STLC 구문은 `<{ ... }>`로 감싼다. 예를 들어 `<{ λ X : Bool . X }>`는 `Tm.abs "X" Ty.bool (Tm.var "X")`를
나타낸다.

이 표기로 *임의의* STLC 구문에 대한 정의나 증명도 쓸 수 있어야 한다. 정리에서 Lean 변수 `t : Tm`과 `τ : Ty`로
임의의 STLC 항과 타입을 나타낸다고 하자. 이제 `<{ λ X : τ . t }>`라고 쓸 수 있다. 여기서 `X`는 표현하려는 STLC
항의 변수 이름이고 `τ`, `t`는 그 정리에서 선언한 Lean 변수다.

이 두 용법을 구별하기 위해 STLC를 다루는 장 전체에서 다음 명명 관례를 사용한다.

  - 라틴 대문자로 시작하는 이름은 STLC의 이름을 그대로 나타낸다. 예를 들어 `X`, `Y`, `Z`는 STLC 항 변수다. 이런
    이름은 점을 포함하지 않는 하나의 Lean 식별자여야 한다. Sub 장에서 다룰 언어처럼 기본 타입에 이름을 붙일 수
    있다면 `A`, `Int`, `Bool`도 그런 타입의 이름이다.
  - 소문자나 그리스 문자로 시작하는 이름은 현재 정의나 증명에 있는 Lean 변수를 가리킨다. 그래서 다른 기호를
    덧붙이지 않아도 문자열은 `x`, `y`, 항은 `t`, `u`, 타입은 `τ`, 문맥은 `Γ`로 표기할 수 있다.
  - 더 큰 Lean 식을 삽입하려면 앞에 `~`를 붙인다. 예를 들어 `<{ ~(Tm.var "X") t }>`에서는 `Tm.var "X"`라는
    식이 함수 자리에, Lean 변수 `t`가 인수 자리에 들어간다. 대문자로 시작하는 Lean 변수를 넣을 때도 같은 표시가
    필요하다. 그렇지 않으면 STLC 이름으로 해석된다.

이 대소문자 관례는 구체적인 STLC 예제의 변수 이름과 `<{ ... }>` 안에서 적용된다. 문법, 추론 규칙, 일반 설명에서
`x`, `t`, `T` 같은 기호는 임의의 변수 이름, 항, 타입을 나타낸다. 이렇게 구문 전체를 대신하는 기호에는 통상적인
소문자 표기를 유지한다.

(다음 표기법의 내부 구현은 건너뛰어도 된다.)
-/

syntax:50 "if " stlcTm:51 " then " stlcTm:50 " else " stlcTm:50 : stlcTm

namespace Elab

open StlcCommon
open Lean Meta Elab Term

def language : Language where
  tyType := ``Ty
  tmType := ``Tm
  arrowCtor := ``Ty.arrow
  varCtor := ``Tm.var
  appCtor := ``Tm.app
  absCtor := ``Tm.abs

  -- 뒤에서 정의한다.
  subst := `Stlc.subst
  hasType := `Stlc.HasType

def boolTyHandler : TyElabHandler :=
  fun _recur k T => do
    match T with
    | `(stlcTy| Bool) =>
        return mkConst ``Ty.bool
    | _ => k T

def tyHandlers : TyElabHandler :=
  boolTyHandler.orElse (commonTyHandler language)

partial def elabTy : TyElab :=
  tyHandlers elabTy <| unsupportedTy language

def boolTmHandler : TmElabHandler :=
  fun recur k Γ free t => do
    match t with
    | `(stlcTm| true) => do
        return (mkConst ``Tm.tru, free)
    | `(stlcTm| false) => do
        return (mkConst ``Tm.fls, free)
    | `(stlcTm| Bool) => do
        throwError "`Bool` is not a valid term."
    | `(stlcTm| if $c:stlcTm then $t:stlcTm else $e:stlcTm) => do
        let (c, free) ← recur Γ free c
        let (t, free) ← recur Γ free t
        let (e, free) ← recur Γ free e
        return (mkApp3 (mkConst ``Tm.ite) c t e, free)
    | _ => k Γ free t

def tmHandlers : TmElabHandler :=
  boolTmHandler.orElse (commonTmHandler language elabTy)

partial def elabTm : TmElab :=
  tmHandlers elabTm unsupportedTm

def elabCtx : CtxElab := elabCtxCommon language elabTy

@[scoped term_elab StlcCommon.bracket]
def elabBracket : TermElab :=
  fun stx expectedType? => do
    let `(<{ $q:stlcQuoted }>) := stx
      | throwUnsupportedSyntax
    elabQuoted language elabTy elabTm elabCtx q expectedType?

end Elab

open scoped Elab

namespace Delab

open StlcCommon Delab
open Lean PrettyPrinter Delaborator

@[app_unexpander Ty.bool]
private def Ty.unexpandBool : Unexpander
  | _ => do
    let T ← `(stlcTy| $(mkIdent `Bool):ident)
    `(<{ $T:stlcTy }>)

@[app_unexpander Ty.arrow]
private def Ty.unexpandArrow : Unexpander := Delab.unexpandArrow

@[app_unexpander Tm.tru]
private def Tm.unexpandTru : Unexpander
  | _ => do
    let t ← `(stlcTm| $(mkIdent `true):ident)
    `(<{ $t:stlcTm }>)

@[app_unexpander Tm.fls]
private def Tm.unexpandFls : Unexpander
  | _ => do
    let t ← `(stlcTm| $(mkIdent `false):ident)
    `(<{ $t:stlcTm }>)

private def reservedNames : String → Bool
  | "true" | "false" | "Bool" => true
  | _ => false

@[app_unexpander Tm.var]
private def Tm.unexpandVar : Unexpander := Delab.unexpandVar reservedNames ``Tm.var

@[app_delab Tm.var]
private def Tm.delabVar : Delab := Delab.delabVar ``Tm.var

@[app_unexpander Tm.app]
private def Tm.unexpandApp : Unexpander := Delab.unexpandApp

@[app_unexpander Tm.abs]
private def Tm.unexpandAbs : Unexpander := Delab.unexpandAbs

@[app_unexpander Tm.ite]
private def Tm.unexpandIte : Unexpander
  | `($_ $c $t $e) =>
      `(<{ if $(getTm c) then $(getTm t) else $(getTm e) }>)
  | _ => throw ()

end Delab

/-!
새 표기로 이 장에서 계속 사용할 예제 항을 써 보자.

추상화 `λ x : T . t`(형식적으로는 `Tm.abs`에 `x`, `T`, `t`를 적용한 항)에는 매개변수의 타입 `T`를 항상 적는다.
Lean이나 ML, Haskell과 같은 함수형 언어에서는 생략된 타입을 추론할 수 있지만 여기서는 타입 추론을 다루지 않는다.
-/

abbrev idB := <{ λ X : Bool . X }>

abbrev idBB := <{ λ X : Bool → Bool . X }>

abbrev idBBBB := <{ λ X : (Bool → Bool) → (Bool → Bool) . X }>

abbrev k := <{ λ X : Bool . λ Y : Bool . X }>

abbrev notB := <{ λ X : Bool . if X then false else true }>

/-!
## 연산 의미론

STLC 항의 작은 단계 의미론을 정의하려면 먼저 값의 집합을 정한다. 그런 다음 함수 적용의 축약 규칙에 필요한 *자유
변수*와 *치환*을 정의하고, 마지막으로 작은 단계 관계 자체를 정의한다.

### 값

STLC에서 무엇을 값으로 볼지 몇 가지 경우로 나누어 보자.

첫째, 불리언에 대해서는 명확하다. `true`와 `false`만 값이고 `if` 식은 값이 아니다.

둘째, 함수 적용은 인수에 대해 함수를 호출하는 계산이 아직 남아 있으므로 값이 아니다.

셋째, 추상화에 대해서는 두 가지 선택이 가능하다.

  - `t`가 값일 때만 `λx:T. t`도 값이라고 정할 수 있다. 즉 어떤 인수가 들어올지 몰라도 줄일 수 있는 데까지 함수
    본문을 축약한다.
  - 또는 `t`가 값인지와 무관하게 `λx:T. t`를 항상 값이라고 정할 수 있다. 이 경우 축약은 추상화에서 멈춘다.

Lean의 `#reduce` 명령은 첫 번째 선택을 따른다. `fun` 안쪽까지 축약하므로 아래 명령은 `fun _x => 7`을 출력한다.

이 점에서 `#reduce`는 조금 특별하다. 대부분의 함수형 프로그래밍 언어는 두 번째 방식을 택해 함수가 실제로 인수에
적용될 때부터 본문을 축약한다. `#eval`이 실행하는 컴파일된 Lean 프로그램도 마찬가지다.

(처음 읽을 때는 건너뛰어도 되는 차이가 하나 더 있다. `#eval`을 쓸 수 없는 곳에서도 `#reduce`를 쓸 수 있을 때가 있다.
`#eval`은 코드를 컴파일해 실행하므로 최종 결과를 표시할 방법이 필요하고, 이를 타입클래스 `ToExpr`, `Repr`,
`ToString`에서 찾는다. `Bool → Nat` 같은 함수 타입에는 이런 인스턴스가 없어서 `#eval`은 아래 함수를 거부한다. 반면
`#reduce`는 식 자체를 단순화해 다른 Lean 식처럼 출력하므로 특별한 타입클래스가 필요 없다.)
-/

#reduce fun _x : Bool => 3 + 4
-- ==> fun _x => 7

/-!
STLC에서는 두 번째 방식을 택한다. 즉 추상화는 언제나 값이다.
-/

inductive Tm.IsValue : Tm → Prop where
  | abs (x : String) (τ₂ : Ty) (t₁ : Tm) :
      IsValue <{ λ x : τ₂ . t₁ }>
  | tru : IsValue <{ true }>
  | fls : IsValue <{ false }>

/-!
나중에 `normalize` 전술이 찾을 수 있도록 생성자에 `StlcEval` 속성을 붙여 둔다.
-/

attribute [StlcEval] Tm.IsValue.abs Tm.IsValue.tru Tm.IsValue.fls

/-!
앞에서 이름을 붙인 예제 항들은 모두 추상화이므로 값이다. 매번 정의를 다시 펼치지 않고 이름으로 인용할 수 있도록 각각
값이라는 사실을 기록해 둔다.

여기서 `..`는 생성자의 나머지 명시적 인수인 매개변수 이름, 타입, 본문을 밑줄로 채우라고 Lean에 지시한다. 실제
인수는 목표와의 단일화로 정해진다.
-/

theorem idB_value : Tm.IsValue idB := by exact .abs ..
theorem idBB_value : Tm.IsValue idBB := by exact .abs ..
theorem notB_value : Tm.IsValue notB := by exact .abs ..

/-!
### STLC 프로그램

마지막으로 무엇을 *완전한* 프로그램이라 할지 정하자.

직관적으로 완전한 프로그램은 정의되지 않은 변수를 참조해서는 안 된다. STLC 항의 *자유* 변수는 StlcProp 장에서
형식적으로 정의한다. 완전한 프로그램은 *닫힌* 프로그램, 즉 자유 변수가 하나도 없는 프로그램이다.

(반대로 자유 변수가 있을 수 있는 항을 흔히 *열린 항*이라 부른다.)

추상화 안에서 축약하지 않기로 했으므로 변수가 값인지 따질 필요는 없다. 프로그램은 언제나 바깥쪽에서 안쪽으로
축약하며, 따라서 `Step` 관계가 다루는 항은 항상 닫혀 있다.

### 치환

이제 STLC의 핵심인 *치환*을 살펴보자. 한 항 안의 변수를 다른 항으로 바꾸는 연산이다. 아래에서 함수 적용의 연산
의미론을 정의할 때는 함수 본문에서 매개변수를 인수 항으로 치환한다. 예를 들어 다음 항은

    (λX:Bool. if X then true else X) false

다음 항으로 축약된다.

함수 본문의 매개변수 `X`를 `false`로 치환한 결과다.

일반적으로는 항 `t` 안에 나타나는 변수 `x`를 주어진 항 `s`로 바꿀 수 있어야 한다. 이를 비형식적으로 `[x:=s]t`라
쓰고 “`t`에서 `x`를 `s`로 치환한다”라고 읽는다.

몇 가지 예를 보자.

  - `[X:=true] (if X then true else false)`의 결과는 `if true then true else false`다.
  - `[X:=true] X`의 결과는 `true`다.
  - `[X:=true] (if X then X else Y)`의 결과는 `if true then true else Y`다.
  - `[X:=true] Y`의 결과는 `Y`다.
  - `[X:=true] false`의 결과는 `false`다. 치환할 변수가 없기 때문이다.
  - `[X:=true] (λY:Bool. if Y then X else false)`의 결과는 `λY:Bool. if Y then true else false`다.
  - `[X:=true] (λY:Bool. X)`의 결과는 `λY:Bool. true`다.
  - `[X:=true] (λY:Bool. Y)`의 결과는 `λY:Bool. Y`다.
  - `[X:=true] (λX:Bool. X)`의 결과는 `λX:Bool. X`다.

마지막 예에 주목하자. `λX:Bool. X`에서 `X`를 `true`로 치환해도 결과는 `λX:Bool. true`가 *아니다*.
`λX:Bool. X`의 본문에 있는 `X`는 이 추상화에 *바인딩*되어 있다. 바깥의 이름 `X`와 철자만 같을 뿐 새로 도입한 지역
이름이다.

먼저 비형식적으로 정의하면 다음과 같다.

    [x:=s]x               = s
    [x:=s]y               = y                     if x ≠ y
    [x:=s](λx:T. t)       = λx:T. t
    [x:=s](λy:T. t)       = λy:T. [x:=s]t         if x ≠ y
    [x:=s](t₁ t₂)         = ([x:=s]t₁) ([x:=s]t₂)
    [x:=s]true            = true
    [x:=s]false           = false
    [x:=s](if t₁ then t₂ else t₃) =
                    if [x:=s]t₁ then [x:=s]t₂ else [x:=s]t₃

이를 형식적으로 쓰면 다음과 같다.

`match`의 패턴에는 사용자 정의 구문 대신 생성자 이름을 쓴다. `<{ ... }>`는 항을 해석하는 정교화기가 처리하는데,
Lean은 이를 패턴으로 받아들이지 않기 때문이다.
-/

def subst (x : String) (s : Tm) (t : Tm) : Tm :=
  match t with
  | .var y =>
      if x = y then s else t
  | .abs y τ t₁ =>
      if x = y then t else <{ λ y : τ . [x := s] t₁ }>
  | .app t₁ t₂ =>
      <{ ([x := s] t₁) ([x := s] t₂) }>
  | .tru => .tru
  | .fls => .fls
  | .ite t₁ t₂ t₃ =>
      <{ if [x := s] t₁ then [x := s] t₂ else [x := s] t₃ }>

/-!
(다음 표기법의 내부 구현은 건너뛰어도 된다.)
-/

open Lean PrettyPrinter in
@[app_unexpander subst]
def unexpandSubst : Unexpander := StlcCommon.Delab.unexpandSubst

/-!
`Support/TS/Slang.lean`의 평가 함수에서 했듯이 각 생성자에 대해 `subst`의 동작을 알려 주는 *단순화 보조정리*를 하나씩 둔다.
변수와 추상화에는 각각 두 개가 필요하다. 바인딩한 이름이 치환할 이름과 같은지에 따라 치환의 동작이 달라지기
때문이다.
-/

section
variable (x y : String) (s t t₁ t₂ t₃ : Tm) (τ : Ty)

@[simp] theorem subst_var_eq : <{ [x := s] ~(Tm.var x) }> = s := by
  simp [subst]

@[simp] theorem subst_var_ne (h : x ≠ y) :
    <{ [x := s] ~(Tm.var y) }> = .var y := by
  simp [subst, h]

@[simp] theorem subst_abs_eq :
    <{ [x := s] (λ x : τ . t) }> = <{ λ x : τ . t }> := by
  simp [subst]

@[simp] theorem subst_abs_ne (h : x ≠ y) :
    <{ [x := s] (λ y : τ . t) }> = <{ λ y : τ . [x := s] t }> := by
  simp [subst, h]

@[simp] theorem subst_app :
    <{ [x := s] (t₁ t₂) }> = <{ ([x := s] t₁) ([x := s] t₂) }> := by rfl

@[simp] theorem subst_tru : <{ [x := s] true }> = <{ true }> := by rfl

@[simp] theorem subst_fls : <{ [x := s] false }> = <{ false }> := by rfl

@[simp] theorem subst_ite :
    <{ [x := s] (if t₁ then t₂ else t₃) }> =
      <{ if [x := s] t₁ then [x := s] t₂ else [x := s] t₃ }> := by rfl
end

/-!
앞에서 본 두 치환 예를 형식화해 정의를 확인해 보자.
-/

example : <{ [X := true] (if X then true else false) }> =
    <{ if true then true else false }> := by rfl

example : <{ [X := true] (λ Y : Bool . if Y then X else false) }> =
    <{ λ Y : Bool . if Y then true else false }> := by rfl

/-!
#### 퀴즈

다음 치환의 결과는 무엇인가?

    [X:=s](λY:T₁. X (λX:T₂. X))

  - (1) `(λY:T₁. X (λX:T₂. X))`
  - (2) `(λY:T₁. s (λX:T₂. s))`
  - (3) `(λY:T₁. s (λX:T₂. X))`
  - (4) 위 보기 중 없음

*기술적 참고.* 어떤 항의 변수 자리에 대입할 항 `s` 자체에 자유 변수가 들어 있으면 치환을 정의하기가 더 까다롭다.
자유 변수가 들어 있는 `s`를 *열린* 항이라고 한다.

예를 들어 앞의 정의로 다음 열린 항을

    s = λX:Bool. R

(여기서 `R`은 전역 자원에 대한 *자유* 참조다) 다음 항의 자유 변수 `Z` 자리에 넣는다고 하자.

    t = λR:Bool. Z

여기서 `R`은 바인딩된 변수다. 치환하면 다음을 얻는다.

    λR:Bool. λX:Bool. R

그 결과 `s`에서 자유로웠던 `R` 참조가 `t`의 맨 앞에 있는 바인더에 “포획”된다.

왜 문제일까? 바인딩된 변수의 이름은 의미에 영향을 주지 않아야 하기 때문이다. 예를 들어 `t`의 바인딩된 변수 이름을
다음처럼 바꾸면

    t' = λW:Bool. Z

`[Z:=s]t'`은 다음과 같다.

    λW:Bool. λX:Bool. R

이 결과는 원래 `t`에서 치환했을 때와 다르게 동작한다.

    [Z:=s]t = λR:Bool. λX:Bool. R

즉 단순한 치환을 쓰면 `t`에서 바인딩된 변수의 이름을 바꾸는 것만으로 동작이 달라질 수 있다. 이런 상황에서 올바른
치환은 더 복잡하지만 여기서 다루는 STLC에는 이 문제가 없다. 자세한 논의는 Bib 장의 [Aydemir 2008]을 참고하자.

여기서 `Step` 관계는 *닫힌* 항에 대해서만 정의한다. 예컨대 `λX:Bool. X`는 사용하는 모든 변수에 바인더가 있다.
그래서 이 복잡한 문제를 피할 수 있다. 더 풍부한 언어를 형식화할 때는 이를 처리해야 한다.

#### 연습문제: 별 3개, 표준 (substi_correct)

위에서는 치환을 *함수*로 정의했다. 이번에는 귀납적 *관계* `Substi`로 정의해 보자. `inductive` 머리와 생성자
하나를 제시해 두었다. 나머지 생성자를 채우고, 완성한 관계가 앞의 함수와 일치함을 증명하라.
-/

inductive Substi (s : Tm) (x : String) : Tm → Tm → Prop where
  | var1 :
      Substi s x (.var x) s
  -- FILL IN HERE

theorem substi_correct (s : Tm) (x : String) (t t' : Tm) :
    <{ [x := s] t }> = t' ↔ Substi s x t t' := by
  sorry

/-!
### 축약

STLC의 작은 단계 축약 관계도 앞에서 본 방식을 따른다. 함수 적용을 축약하려면 먼저 왼쪽(함수)을 추상화가 될 때까지
축약하고, 다음으로 오른쪽(인수)을 값이 될 때까지 축약한다. 마지막으로 추상화 본문에서 바인딩된 변수를 그 인수로
치환한다. 이 마지막 규칙을 비형식적으로 쓰면 다음과 같으며,

    (λx:T. t₁₂) v₂ ⟶ [x:=v₂] t₁₂

이를 전통적으로 *베타 축약*이라고 한다.

             v.IsValue
      -----------------------   (appAbs)
      (λx:T. t) v ⟶ [x:=v]t

             t₁ ⟶ t₁'
          ----------------      (app1)
          t₁ t₂ ⟶ t₁' t₂

            v₁.IsValue
             t₂ ⟶ t₂'
          ----------------      (app2)
          v₁ t₂ ⟶ v₁ t₂'

여기에 조건식의 일반적인 규칙도 추가한다.

             ------------------------------              (ifTrue)
             (if true then t₁ else t₂) ⟶ t₁

             -------------------------------             (ifFalse)
             (if false then t₁ else t₂) ⟶ t₂

                        t₁ ⟶ t₁'
    ---------------------------------------------------  (ifStep)
    (if t₁ then t₂ else t₃) ⟶ (if t₁' then t₂ else t₃)

이 방식은 *값에 의한 호출*이다. 적용 `(t₁ t₂)`를 축약하는 순서는 다음과 같다.

  - 먼저 `t₁`을 값, 즉 함수 `λx:T. t`로 축약한다.
  - 다음으로 인수 `t₂`를 값 `v`로 축약한다.
  - 마지막으로 본문 `t`에서 바인딩된 변수 `x`를 `v`로 치환하여 적용 자체를 축약한다.

형식적으로 적으면 다음과 같다.
-/

section
set_option hygiene false in
local notation:40 t:41 " ⟶ " t':41 => Step t t'

inductive Step : Tm → Tm → Prop where
  | appAbs (x : String) (τ : Ty) (t v : Tm) (hv : v.IsValue) :
      <{ (λ x : τ . t) v }> ⟶ <{ [x := v] t }>
  | app1 (t₁ t₁' t₂ : Tm) (h : t₁ ⟶ t₁') :
      <{ t₁ t₂ }> ⟶ <{ t₁' t₂ }>
  | app2 (v₁ t₂ t₂' : Tm) (hv : v₁.IsValue) (h : t₂ ⟶ t₂') :
      <{ v₁ t₂ }> ⟶ <{ v₁ t₂' }>
  | ifTrue (t₁ t₂ : Tm) :
      <{ if true then t₁ else t₂ }> ⟶ t₁
  | ifFalse (t₁ t₂ : Tm) :
      <{ if false then t₁ else t₂ }> ⟶ t₂
  | ifStep (t₁ t₁' t₂ t₃ : Tm) (h : t₁ ⟶ t₁') :
      <{ if t₁ then t₂ else t₃ }> ⟶ <{ if t₁' then t₂ else t₃ }>
end

scoped notation:40 t:41 " ⟶ " t':41 => Step t t'
scoped notation:40 t:41 " ⟶* " t':41 => Multi Step t t'

attribute [StlcEval] Step.appAbs Step.app1 Step.app2
attribute [StlcEval] Step.ifTrue Step.ifFalse Step.ifStep

/-!
Smallstep 장에서처럼 `⟶*`는 `⟶`의 다단계 폐포, 즉 이 장의 한 단계 관계에 `Multi`를 적용한 것이다. 반사성
보조정리도 사용할 수 있으므로 0단계 실행 목표 `t ⟶* t`는 `rfl`로 끝난다.

#### 퀴즈

다음 항을 한 단계 축약하면 무엇이 되는가?

    (λX:Bool → Bool. X) (λX:Bool. X) ⟶ ???

  - (A) `λX:Bool. X`
  - (B) `λX:Bool → Bool. X`
  - (C) `(λX:Bool → Bool. X) (λX:Bool. X)`
  - (D) 위 보기 중 없음

#### 퀴즈

다음 항을 한 단계 축약하면 무엇이 되는가?

    (λX:Bool → Bool. X)
        ((λX:Bool → Bool. X) (λX:Bool. X)) ⟶ ???

  - (A) `λX:Bool. X`
  - (B) `λX:Bool → Bool. X`
  - (C) `(λX:Bool → Bool. X) (λX:Bool. X)`
  - (D) `(λX:Bool → Bool. X) ((λX:Bool → Bool. X) (λX:Bool. X))`
  - (E) 위 보기 중 없음

#### 퀴즈

다음 항의 *정규형*은 무엇인가?

    (λX:Bool → Bool. X) notB true ⟶* ???

여기서 `notB`는 `λX:Bool. if X then false else true`의 약칭이다.

  - (A) `λX:Bool. X`
  - (B) `true`
  - (C) `false`
  - (D) `notB`
  - (E) 위 보기 중 없음

#### 퀴즈

다음 항을 정규화하면 무엇이 되는가?

    (λX:Bool. X) (notB true) ⟶* ???

  - (A) `λX:Bool. X`
  - (B) `true`
  - (C) `false`
  - (D) `notB true`
  - (E) 위 보기 중 없음

### 예제

예:

    (λX:Bool → Bool. X) (λX:Bool. X) ⟶* λX:Bool. X

즉,

    idBB idB ⟶* idB
-/

example : <{ idBB idB }> ⟶* idB := by
  apply Multi.step (y := idB)
  · exact .appAbs "X" <{ Bool → Bool }> <{ X }> idB idB_value
  · rfl

/-!
예:

    (λX:Bool → Bool. X) ((λX:Bool → Bool. X) (λX:Bool. X))
          ⟶* λX:Bool. X

즉,

    (idBB (idBB idB)) ⟶* idB.
-/

example : <{ idBB (idBB idB) }> ⟶* idB := by
  -- 같은 축약이 두 번 일어나므로 이름을 붙여 둔다.
  have step₁ : <{ idBB idB }> ⟶ idB := by
    exact .appAbs "X" <{ Bool → Bool }> <{ X }> idB idB_value
  apply Multi.step (y := <{ idBB idB }>)
  · exact .app2 idBB <{ idBB idB }> idB idBB_value step₁
  apply Multi.step (y := idB)
  · exact step₁
  · rfl

/-!
예:

    (λX:Bool → Bool. X)
       (λX:Bool. if X then false else true)
       true
          ⟶* false

즉,

    (idBB notB) true ⟶* false.
-/

example : <{ idBB notB true }> ⟶* <{ false }> := by
  apply Multi.step (y := <{ notB true }>)
  · exact .app1 <{ idBB notB }> notB <{ true }>
      (.appAbs "X" <{ Bool → Bool }> <{ X }> notB notB_value)
  apply Multi.step (y := <{ if true then false else true }>)
  · exact .appAbs "X" <{ Bool }> <{ if X then false else true }>
      <{ true }> .tru
  apply Multi.step (y := <{ false }>)
  · exact .ifTrue <{ false }> <{ true }>
  · rfl

/-!
예:

    (λX:Bool → Bool. X)
       ((λX:Bool. if X then false else true) true)
          ⟶* false

즉,

    idBB (notB true) ⟶* false.

(이 항은 실제로는 타입 검사를 통과하지 않는다. 그래도 어떻게 축약되는지는 살펴볼 수 있다.)
-/

example : <{ idBB (notB true) }> ⟶* <{ false }> := by
  apply Multi.step (y := <{ idBB (if true then false else true) }>)
  · exact .app2 idBB <{ notB true }> <{ if true then false else true }> idBB_value
      (.appAbs "X" <{ Bool }> <{ if X then false else true }> <{ true }> .tru)
  apply Multi.step (y := <{ idBB false }>)
  · exact .app2 idBB <{ if true then false else true }> <{ false }> idBB_value
      (.ifTrue <{ false }> <{ true }>)
  apply Multi.step (y := <{ false }>)
  · exact .appAbs "X" <{ Bool → Bool }> <{ X }> <{ false }> .fls
  · rfl

/-!
Smallstep 장에서처럼 `normalize` 전술로 이 증명들을 간단히 쓸 수 있다.
-/

example : <{ idBB idB }> ⟶* idB := by
  normalize using StlcEval

example : <{ idBB (idBB idB) }> ⟶* idB := by
  normalize using StlcEval

example : <{ idBB notB true }> ⟶* <{ false }> := by
  normalize using StlcEval

example : <{ idBB (notB true) }> ⟶* <{ false }> := by
  normalize using StlcEval

/-!
#### 퀴즈

지금까지 정의한 언어에서 값과 정규형은 일치하는가?

  - (A) 그렇다.
  - (B) 그렇지 않다.

#### 연습문제: 별 2개, 표준 (step_example5)

`normalize`를 사용하는 방법과 사용하지 않는 방법으로 각각 풀어 보라.
-/

theorem stepExample5 : <{ idBBBB idBB idB }> ⟶* idB := by
  sorry

theorem stepExample5' : <{ idBBBB idBB idB }> ⟶* idB := by
  sorry

/-!
## 타입 부여

다음으로 축약이 도중에 막히는 것을 방지하기 위한 STLC의 타입 부여 관계를 살펴본다.

예를 들어 다음 두 STLC 항은 모두 더 축약하지 못하고 막힌다.

  - `if λX:Bool. X then true else false`에서는 함수를 불리언처럼 조건 분기에 사용한다.
  - `true false`에서는 불리언을 함수처럼 적용한다.

### 문맥

우리가 주로 관심을 두는 것은 닫힌 항 `t`와 그 타입 `T`를 연결하는 이항 관계 `⊢ t ⦂ T`다. 하지만 정의를 만들려면
조금 더 일반화해야 한다.

`λx:T₁₁. t₁₂`의 타입이 `T₁₁ → T₁₂`인지 검사한다고 하자. 본문 `t₁₂`의 타입이 `T₁₂`인지 확인해야 한다. 그런데
바인더 `λx`를 벗겼으므로 `x`가 `t₁₂`에서 자유롭게 나타날 수 있다. 즉 `t₁₂`는 *열린* 항일 수 있다. 따라서 `t₁₂`의
타입이 `T₁₂`인지 검사하는 동안 `x`의 타입이 `T₁₁`이라는 사실을 기억해야 한다. 또 `t₁₂` 안에 다른 추상화가 있다면
그 본문을 검사할 때 더 많은 자유 변수의 선언된 타입을 찾아야 할 수 있다.

이 정보를 담기 위해 관계의 세 번째 인수로 *타입 문맥* `Γ`를 추가한다. `Γ`는 항에 자유롭게 나타날 수 있는 변수의
타입을 저장하는, 변수에서 타입으로 가는 부분 맵이다.

새 *타입 판단*을 `Γ ⊢ t ⦂ T`로 쓰고 “`t`의 자유 변수에 `Γ`가 지정한 타입을 부여하면 항 `t`의 타입은 `T`다”라고
읽는다.

`Support/LF/Typeclasses.lean`의 표기를 따라, 부분 맵 `Γ`를 갱신해 `x`를 `T`에 대응시키는 것을 `x ↦ T ; Γ`로 쓴다.

이제 타입 부여 관계를 자연어와 형식적 정의로 각각 나타낼 수 있다.

문맥은 변수 이름에서 타입으로 가는 `PartialMap`이다. `Support/LF/Typeclasses.lean`에서
정의했듯이 부분 맵은 값이 옵션인 전체 맵이다. 어떤 변수의 값이 `none`이면 그 문맥에서는 바인딩되지 않았다는 뜻이다.
-/

abbrev Context := PartialMap String Ty

/-!
### 타입 부여 관계

               Γ x = τ₁
              ----------           (var)
              Γ ⊢ x ⦂ τ₁

         x ↦ τ₂ ; Γ ⊢ t₁ ⦂ τ₁
       -----------------------      (abs)
       Γ ⊢ λx:τ₂. t₁ ⦂ τ₂ → τ₁

           Γ ⊢ t₁ ⦂ τ₂ → τ₁
             Γ ⊢ t₂ ⦂ τ₂
           ----------------         (app)
            Γ ⊢ t₁ t₂ ⦂ τ₁

           ---------------          (tru)
           Γ ⊢ true ⦂ Bool

           ----------------         (fls)
           Γ ⊢ false ⦂ Bool

            Γ ⊢ t₁ ⦂ Bool
             Γ ⊢ t₂ ⦂ τ₁
             Γ ⊢ t₃ ⦂ τ₁
    ------------------------------  (ite)
    Γ ⊢ if t₁ then t₂ else t₃ ⦂ τ₁

세 인수를 갖는 관계 `Γ ⊢ t ⦂ T`는 “`Γ`의 가정 아래 항 `t`의 타입은 `T`다”라고 읽는다.

형식적으로는 타입과 항에 사용한 `<{ .. }>` 안에 다음 표기로 판단을 적는다.

빈 문맥은 `∅`, 바인딩을 추가한 문맥은 `x ↦ τ ; Γ`로 쓴다. 판단 전체는 Types 장에서 쓴 판단 기호와 콜론을 사용해
항과 같은 `<{ … }>` 안에 넣어 `<{ Γ ⊢ t ⦂ τ }>`로 쓴다.
-/

inductive HasType : Context → Tm → Ty → Prop where
  | var (Γ : Context) (x : String) (τ₁ : Ty)
      (h : Γ[x] = some τ₁) :
      <{ Γ ⊢ ~(Tm.var x) ⦂ τ₁ }>
  | abs (Γ : Context) (x : String)
      (τ₁ τ₂ : Ty) (t₁ : Tm)
      (h : <{ x ↦ τ₂ ; Γ ⊢ t₁ ⦂ τ₁ }>) :
      <{ Γ ⊢ λ x : τ₂ . t₁ ⦂ τ₂ → τ₁ }>
  | app (Γ : Context) (τ₁ τ₂ : Ty)
      (t₁ t₂ : Tm)
      (h₁ : <{ Γ ⊢ t₁ ⦂ τ₂ → τ₁ }>)
      (h₂ : <{ Γ ⊢ t₂ ⦂ τ₂ }>) :
      <{ Γ ⊢ t₁ t₂ ⦂ τ₁ }>
  | tru (Γ : Context) :
       <{ Γ ⊢ true ⦂ Bool }>
  | fls (Γ : Context) :
       <{ Γ ⊢ false ⦂ Bool }>
  | ite (Γ : Context) (t₁ t₂ t₃ : Tm) (τ₁ : Ty)
      (h₁ : <{ Γ ⊢ t₁ ⦂ Bool }>)
      (h₂ : <{ Γ ⊢ t₂ ⦂ τ₁ }>)
      (h₃ : <{ Γ ⊢ t₃ ⦂ τ₁ }>) :
      <{ Γ ⊢ if t₁ then t₂ else t₃ ⦂ τ₁ }>

/-!
나중에 `apply_rules`에서 사용할 수 있도록 타입 규칙에 `StlcTyping` 속성을 붙여 둔다.
-/

attribute [StlcTyping] HasType.var HasType.abs HasType.app
attribute [StlcTyping] HasType.tru HasType.fls HasType.ite

/-!
(다음 표기법의 내부 구현은 건너뛰어도 된다.)
-/

open Lean PrettyPrinter in
@[app_unexpander HasType]
def HasType.unexpand : Unexpander := StlcCommon.Delab.unexpandHasType

/-!
### 예제

첫 유도는 짧으므로 직접 적을 수 있다. 추상화 규칙의 전제에는 변수 규칙을 적용한다. 변수 규칙의 전제, 즉 확장한
문맥에서 `X`가 `Bool`에 대응한다는 사실은 계산으로 성립하므로 `rfl`로 끝난다.
-/

example : <{ ∅ ⊢ λ X : Bool . X ⦂ Bool → Bool }> := by
  apply HasType.abs
  apply HasType.var; rfl

/-!
축약열처럼 긴 타입 유도도 직접 쓰려면 번거롭다. 방금 본 증명은 단계마다 `HasType` 규칙 하나를 적용하고 마지막에
`rfl`로 끝났다. Lean의 `apply_rules` 전술은 이런 유도를 찾아준다. `normalize`처럼 `using` 인수로 생성자 집합을
지정하면 목표에 맞는 규칙을 반복해서 적용한다. `normalize`와 달리 목표를 완전히 해결하지 못해도 진행한 만큼은
남기며, 증명하지 못한 부분은 새 목표가 된다.
-/

example : <{ ∅ ⊢ λ X : Bool . X ⦂ Bool → Bool }> := by
  apply_rules using StlcTyping

/-!
이 방식은 이 예보다 훨씬 큰 유도에도 적용된다.

    ∅ ⊢ λX:Bool. λY:Bool → Bool. Y (Y X)
          ⦂ Bool → (Bool → Bool) → Bool.
-/

example :
    <{ ∅ ⊢ λ X : Bool . λ Y : Bool → Bool . Y (Y X) ⦂
       Bool → (Bool → Bool) → Bool }> := by
  apply_rules using StlcTyping

/-!
`apply_rules`가 잘 동작하는 이유는 타입 규칙이 *구문 지향적*이기 때문이다. 구문 지향적 판단에서는 항의 구문이
다음에 적용할 규칙을 완전히 결정하므로 각 항에 적용할 수 있는 규칙이 하나뿐이다. `apply_rules`는 주어진 생성자나
보조정리 가운데 처음 적용되는 것을 택하고, 그 선택이 잘못되어도 되돌아가지 않는다. 따라서 유도가 있을 때
`apply_rules`가 항상 그 유도를 찾게 하려면 항마다 규칙이 하나만 적용되도록 하는 것이 중요하다.

#### 연습문제: 별 2개, 표준, 선택 (typing_example_2_full)

각 함수 적용에서 인수의 타입을 명시하고 한 번에 규칙 하나씩 적용하여 같은 결과를 증명하라.
-/

theorem typing_example_2_full :
    <{ ∅ ⊢ λ X : Bool . λ Y : Bool → Bool . Y (Y X) ⦂
       Bool → (Bool → Bool) → Bool }> := by
  sorry

/-!
#### 연습문제: 별 2개, 표준 (typing_example_3)

다음 타입 유도가 성립함을 형식적으로 증명하라.

    ∃ τ,
       ∅ ⊢ λX : Bool → Bool . λY : Bool → Bool . λZ : Bool .
                   Y (X Z)
             ⦂ τ
-/

theorem typing_example_3 :
    ∃ τ,
      <{ ∅ ⊢ λ X : Bool → Bool . λ Y : Bool → Bool . λ Z : Bool .
              Y (X Z)
            ⦂ τ }> := by
  sorry

/-!
타입을 *부여할 수 없는* 항도 보일 수 있다. 예를 들어 `λX:Bool. λY:Bool. X Y`에 어떤 타입을 부여하는 유도도
존재하지 않음을 확인할 수 있다. 즉

    ¬ ∃ τ, ∅ ⊢ λX:Bool. λY:Bool. X Y ⦂ τ
-/

example :
    ¬ ∃ τ, <{ ∅ ⊢ λ X : Bool . λ Y : Bool . X Y ⦂ τ }> := by
  intro ⟨τ, hc⟩
  -- `inversion`은 유도에서 규칙을 하나씩 벗기고 남은 전제에 이름을 붙인다. 기존 가정은 사라지므로
  -- 문맥을 작게 유지할 수 있다.
  inversion hc with
  | abs h₁ =>
    inversion h₁ with
    | abs h₂ =>
      inversion h₂ with
      | app _ hf =>
        inversion hf with
        | var hx =>
          -- 문맥에서 `X`는 `Bool`에 바인딩되어 있지만 적용 규칙을 쓰려면 화살표 타입이어야 한다.
          injections

/-!
#### 연습문제: 별 3개, 표준, 선택 (typing_nonexample_3)

또 다른 반례다. 다음 항에 타입을 부여할 수 없음을 형식적으로 증명하라.

    ¬ ∃ σ τ, ∅ ⊢ λX:σ. X X ⦂ τ
-/

theorem typing_nonexample_3 : ¬ ∃ τ σ, <{ ∅ ⊢ λ X : τ . X X ⦂ σ }> := by
  sorry

/-!
#### 퀴즈

다음 명제 중 증명할 수 *없는* 것은 무엇인가?

  - (A) `Y ↦ Bool ; ∅ ⊢ λX:Bool. X ⦂ Bool → Bool`
  - (B) `∃ τ, ∅ ⊢ λY:Bool → Bool. λX:Bool. Y X ⦂ τ`
  - (C) `∃ τ, ∅ ⊢ λY:Bool → Bool. λX:Bool. X Y ⦂ τ`
  - (D) `∃ σ, X ↦ σ ; ∅ ⊢ λY:Bool → Bool. Y X ⦂ (Bool → Bool) → σ`

#### 퀴즈

다음 중 증명할 수 없는 것은 무엇인가?

  - (A) `∃ τ, ∅ ⊢ λY:Bool → Bool → Bool. λX:Bool. Y X ⦂ τ`
  - (B) `∃ σ τ, X ↦ σ ; ∅ ⊢ X X X ⦂ τ`
  - (C) `∃ σ υ τ, X ↦ σ ; Y ↦ υ ; ∅ ⊢ λZ:Bool. X (Y Z) ⦂ τ`
  - (D) `∃ σ τ, X ↦ σ ; ∅ ⊢ λY:Bool. X (X Y) ⦂ τ`
-/

end Stlc
