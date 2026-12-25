-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
-- 원본 리비전: 57ee1a8
import SoftwareFoundation.«02_PLF».ch07_Stlc
import SoftwareFoundation.«02_PLF».ch05_Smallstep
import SoftwareFoundation.«02_PLF».Support.LF.CustomTactics

import SoftwareFoundation.«02_PLF».Support.SFLCompat

/-!
# References: 가변 참조의 타입

지금까지 함수 추상화, 수와 불리언 같은 기본 타입, 레코드와 변형 타입 같은 구조화된 타입을 비롯해 여러 *순수한* 언어
기능을 살펴보았다. 이 기능들은 Haskell 같은 순수 함수형 언어와 ML 같은 ‘대체로 함수형인’ 언어부터 C 같은 명령형
언어와 Java, C#, Scala 같은 객체 지향 언어까지 대부분의 프로그래밍 언어에서 뼈대를 이룬다.

실용 언어 대부분에는 지금까지 사용한 단순한 의미론으로 설명하기 어려운 *비순수* 기능도 있다. 계산은 결과를 내는 것
외에도 가변 변수(참조 셀, 배열, 가변 레코드 필드 등)에 값을 대입하거나, 파일이나 화면, 네트워크 연결을 통해
입출력을 수행할 수 있다. 예외, 점프, 계속(continuation)을 통해 멀리 떨어진 곳으로 제어를 넘기기도 하고,
프로세스끼리 동기화하거나 통신하기도 한다. 프로그래밍 언어 문헌에서는 계산의 이런 ‘부수 효과’를 통틀어 *계산
효과*라고 한다.

이 장에서는 앞서 살펴본 계산 체계에 계산 효과의 한 종류인 가변 참조를 추가한다. 이를 위해 *저장소*(또는 *힙*)와
저장 위치를 가리키는 *포인터*를 명시적으로 다룬다. 확장 자체를 정의하기는 비교적 쉽다. 흥미로운 부분은 타입 보존
정리의 명제를 어떻게 다듬어야 하는가다.

## 정의

거의 모든 프로그래밍 언어는 이미 할당한 저장 공간의 내용을 바꾸는 대입 연산을 제공한다. (Lean의 항 언어는 드문
예외다. `do` 블록 안의 `let mut`과 `:=`는 순수한 코드로 번역되고, `IO.Ref` 같은 실제 가변 셀은 `IO` 같은 모나드
코드에서만 쓸 수 있다.)

ML과 그 계열 언어에서는 이름을 값에 묶는 일과 값을 대입하는 일을 구분한다. 변수 `x`의 *값*이 수 `5`일 수도 있고,
변수 `y`의 값이 현재 `5`를 담은 가변 셀에 대한 *참조*(또는 *포인터*)일 수도 있다. 프로그래머는 둘을 다르게 다룬다.
`x`를 다른 수에 더할 수는 있지만 그 자리에 새 값을 대입할 수는 없다. `y:=84`처럼 쓰면 `y`가 가리키는 셀에 새 값을
대입할 수 있다. 반면 `+` 같은 연산의 인자로는 `y`를 바로 넘길 수 없다. 현재 내용을 얻으려면 `!y`라고 써서
명시적으로 *역참조*해야 한다.

이와 달리 다른 언어 대부분에서는, 특히 Java를 비롯한 모든 C 계열 언어에서는 *모든* 변수 이름이 가변 셀을 가리킨다.
변수에서 현재 내용을 읽을 때 역참조는 암묵적으로 일어난다.

형식적으로 연구할 때는 두 연산을 구분하는 편이 편리하다. 이 장에서는 ML의 모델을 충실히 따른다. 여기서 배운 결과를
C 계열 언어에 적용하기는 쉽다. 몇 가지 구분을 합치고 역참조 같은 연산을 암묵적으로 처리하면 된다.

### 구문

이 장에서는 자연수를 갖춘 단순 타입 람다 계산에 가변 참조를 추가한다.
-/

namespace STLCRef

open scoped MyGetElem

/-!
참조에 대한 기본 연산은 *할당*, *역참조*, *대입*이다.

  - 참조를 할당하려면 `ref` 연산자에 새 셀의 초깃값을 준다.

    예를 들어 `ref 5`는 값 `5`를 담은 새 셀을 만들고 그 셀을 가리키는 참조로 축약된다.

  - 셀의 현재 값을 읽을 때는 역참조 연산자 `!`를 사용한다.

    예를 들어 `!(ref 5)`는 `5`로 축약된다.

  - 셀에 저장된 값을 바꿀 때는 대입 연산자를 사용한다.

    `r`이 참조이면 `r := 7`은 `r`이 가리키는 셀에 값 `7`을 저장한다.

### 타입

자연수를 갖춘 단순 타입 람다 계산에서 시작한다. 기본 타입인 자연수 타입과 화살표 타입에 더해 참조를 다룰 타입 두
가지를 추가한다. 먼저 대입 연산의 결과 타입으로 사용할 *유닛 타입*이 필요하다. 여기에 *참조 타입*을 추가한다.

`τ`가 타입이면 `Ref τ`는 타입이 `τ`인 값을 담는 셀에 대한 참조 타입이다.

```text
τ ::= Nat
    | Unit
    | τ → τ
    | Ref τ
```
-/

inductive Ty : Type where
  | nat : Ty
  | unit : Ty
  | arrow : Ty → Ty → Ty
  | ref : Ty → Ty

/-!
### 항

기존의 변수, 추상화, 적용, 자연수 관련 항, `unit`에 더해 가변 참조를 다룰 네 종류의 항이 필요하다.

```text
t ::= ref t     (reference)
    | ! t       (dereference)
    | t := t    (assignment)
    | l         (location)
```
-/

inductive Tm  : Type where
  -- 수를 갖춘 STLC
  | var    : String → Tm
  | app    : Tm → Tm → Tm
  | abs    : String → Ty → Tm → Tm
  | const  : Nat → Tm
  | succ    : Tm → Tm
  | pred    : Tm → Tm
  | mult    : Tm → Tm → Tm
  | ite0  : Tm → Tm → Tm → Tm
  -- 새로 추가하는 항
  | unit   : Tm
  | ref    : Tm → Tm
  | deref  : Tm → Tm
  | assign : Tm → Tm → Tm
  | loc    : Nat → Tm

/-!
여기부터 `Delab` 네임스페이스 끝까지는 타입, 항, 타이핑 판단의 표기법을 구현한 코드다. 세부 내용은 건너뛰어도 된다.
-/

scoped syntax:max num : stlcTm
scoped syntax:60 stlcTm:60 " * " stlcTm:61 : stlcTm
scoped syntax:50 "if0 " stlcTm:51 " then " stlcTm:50 " else " stlcTm:50 : stlcTm

scoped syntax:60 stlcTm:60 " := " stlcTm:61 : stlcTm
scoped syntax:60 "Ref " stlcTy:61 : stlcTy
scoped syntax:60 "ref " stlcTm:61 : stlcTm
scoped syntax:60 "loc " stlcTm:61 : stlcTm
scoped syntax:60 "!" stlcTm:61 : stlcTm
scoped syntax:55 stlcTm:56 " ; " stlcTm:55 : stlcTm

scoped syntax stlcCtx " / " term:max " ⊢ " stlcTm " ⦂ " stlcTy : stlcQuoted

abbrev Tm.tseq t₁ t₂ :=
  Tm.app (.abs "X" .unit t₂) t₁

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
  subst := `STLCRef.subst
  hasType := `STLCRef.HasType

def extendedTyHandler : TyElabHandler :=
  fun recur k T => do
    match T with
    | `(stlcTy| Nat) =>
        return mkConst ``Ty.nat
    | `(stlcTy| Unit) =>
        return mkConst ``Ty.unit
    | `(stlcTy| Ref $τ:stlcTy) => do
        let τ ← recur τ
        return mkApp (mkConst ``Ty.ref) τ
    | _ => k T

def tyHandlers : TyElabHandler :=
  extendedTyHandler.orElse (commonTyHandler language)

partial def elabTy : TyElab :=
  tyHandlers elabTy <| unsupportedTy language

def extendedTmHandler : TmElabHandler :=
  fun recur k Γ free t => do
    match t with
    | `(stlcTm| $n:num) => do
        return (mkApp (mkConst ``Tm.const) (mkNatLit n.getNat), free )

    | `(stlcTm| Nat) => do
        throwError "`Nat` is not a valid term."

    | `(stlcTm| succ $t:stlcTm) => do
        let (t, free) ← recur Γ free t
        return (mkApp (mkConst ``Tm.succ) t, free)

    | `(stlcTm| pred $t:stlcTm) => do
        let (t, free) ← recur Γ free t
        return (mkApp (mkConst ``Tm.pred) t, free)

    | `(stlcTm| $t₁:stlcTm * $t₂:stlcTm) => do
        let (t₁, free) ← recur Γ free t₁
        let (t₂, free) ← recur Γ free t₂
        return (mkApp2 (mkConst ``Tm.mult) t₁ t₂, free)

    | `(stlcTm| if0 $c:stlcTm then $t:stlcTm else $e:stlcTm) => do
        let (c, free) ← recur Γ free c
        let (t, free) ← recur Γ free t
        let (e, free) ← recur Γ free e
        return (mkApp3 (mkConst ``Tm.ite0) c t e, free)

    | `(stlcTm| Unit) => do
        throwError "`Unit` is not a valid term."

    | `(stlcTm| unit) => do
        return (mkConst ``Tm.unit, free)

    | `(stlcTm| ref $t:stlcTm) => do
        let (t, free) ← recur Γ free t
        return (mkApp (mkConst ``Tm.ref) t, free)

    | `(stlcTm| !$t:stlcTm) => do
        let (t, free) ← recur Γ free t
        return (mkApp (mkConst ``Tm.deref) t, free)

    | `(stlcTm| loc $n:num) => do
        return (mkApp (mkConst ``Tm.loc) (mkNatLit n.getNat), free )

    | `(stlcTm| $t₁:stlcTm := $t₂:stlcTm) => do
        let (t₁, free) ← recur Γ free t₁
        let (t₂, free) ← recur Γ free t₂
        return (mkApp2 (mkConst ``Tm.assign) t₁ t₂, free)

    | `(stlcTm| $t₁:stlcTm ; $t₂:stlcTm) => do
        let (t₁, free) ← recur Γ free t₁
        let (t₂, free) ← recur Γ free t₂
        return (mkApp2 (mkConst ``Tm.tseq) t₁ t₂, free)

    | _ => k Γ free t

def tmHandlers : TmElabHandler :=
  extendedTmHandler.orElse (commonTmHandler language elabTy)

partial def elabTm : TmElab :=
  tmHandlers elabTm unsupportedTm

def elabCtx : CtxElab := elabCtxCommon language elabTy

/-!
`HasType`은 저장소 타이핑을 첫 번째 인자로 추가로 받는다. 따라서 타이핑 판단은 `elabQuoted` 대신 여기서 구성한다.
-/

def mkHasType (δ Γ t T : Expr) : TermElabM Expr := do
  let some hasType ← resolveId? (mkIdent language.hasType)
    | throwError "unknown declaration `{language.hasType}`"
  return mkApp4 hasType δ Γ t T

@[scoped term_elab StlcCommon.bracket]
def elabBracket : TermElab :=
  fun stx expectedType? => do
    match stx with
    | `(<{ $Γ:stlcCtx / $δ:term ⊢ $t:stlcTm ⦂ $T:stlcTy }>) => do
        let (Γ, scope) ← elabCtx Γ
        let (t, _) ← elabTm scope [] t
        let T ← elabTy T
        let δ ← elabTermEnsuringType δ (mkApp (mkConst ``List [Level.zero]) (mkConst ``Ty))
        mkHasType δ Γ t T
    | `(<{ $_:stlcCtx ⊢ $_:stlcTm ⦂ $_:stlcTy }>) =>
        throwError "typing judgments need a store typing: write `Γ / δ ⊢ t ⦂ τ`"
    | `(<{ $q:stlcQuoted }>) =>
        elabQuoted language elabTy elabTm elabCtx q expectedType?
    | _ => throwUnsupportedSyntax

end Elab

open scoped Elab

namespace Delab

open StlcCommon Elab Delab
open Lean PrettyPrinter Delaborator

@[app_unexpander Ty.nat]
private def Ty.unexpandNat : Unexpander
  | stx => do
    let Nat := mkObjectIdentFrom stx "Nat"
    let T ← `(stlcTy| $Nat:ident)
    `(<{ $T:stlcTy }>)

@[app_unexpander Ty.unit]
private def Ty.unexpandUnit : Unexpander
  | stx => do
    let Unit := mkObjectIdentFrom stx "Unit"
    let T ← `(stlcTy| $Unit:ident)
    `(<{ $T:stlcTy }>)

@[app_unexpander Ty.arrow]
private def Ty.unexpandArrow : Unexpander := Delab.unexpandArrow

@[app_unexpander Ty.ref]
private def Ty.unexpandRef : Unexpander
  | `($_ $T) => do
      let T' := getTy T
      `(<{ Ref $T':stlcTy }>)
  | _ => throw ()

private def reservedNames : String → Bool
  | "Nat" | "Unit" | "succ" | "pred"
  | "if0" | "ref" | "loc" | "Ref"
  | "unit" => true
  | _ => false

@[app_unexpander Tm.var]
private def Tm.unexpandVar : Unexpander := Delab.unexpandVar reservedNames ``Tm.var

@[app_delab Tm.var]
private def Tm.delabVar : Delab := Delab.delabVar ``Tm.var

@[app_unexpander Tm.app]
private def Tm.unexpandApp : Unexpander := Delab.unexpandApp

@[app_unexpander Tm.abs]
private def Tm.unexpandAbs : Unexpander := Delab.unexpandAbs

@[app_unexpander Tm.const]
private def Tm.unexpandConst : Unexpander
  | `($_ $n:num) => `(<{ $n:num }>)
  | _ => throw ()

@[app_unexpander Tm.succ]
private def Tm.unexpandSucc : Unexpander
  | stx@`($_ $t) => do
      let succ := mkObjectIdentFrom stx "succ"
      let t' := getTm t
      `(<{ $succ:ident $t':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.pred]
private def Tm.unexpandPred : Unexpander
  | stx@`($_ $t) => do
      let pred := mkObjectIdentFrom stx "pred"
      let t' := getTm t
      `(<{ $pred:ident $t':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.mult]
private def Tm.unexpandMult : Unexpander
  | `($_ $t₁ $t₂) => do
      let t₁' := getTm t₁
      let t₂' := getTm t₂
      `(<{ $t₁':stlcTm * $t₂':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.tseq]
private def Tm.unexpandTseq : Unexpander
  | `($_ $t₁ $t₂) => do
      let t₁' := getTm t₁
      let t₂' := getTm t₂
      `(<{ $t₁':stlcTm ; $t₂':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.ite0]
private def Tm.unexpandIte0 : Unexpander
  | `($_ $c $t $e) => do
      let c' := getTm c
      let t' := getTm t
      let e' := getTm e
      `(<{ if0 $c':stlcTm then $t':stlcTm else $e':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.unit]
private def Tm.unexpandUnit : Unexpander
  | stx => do
      let unit := mkObjectIdentFrom stx "unit"
      let t ← `(stlcTm| $unit:ident)
      `(<{ $t:stlcTm }>)

@[app_unexpander Tm.assign]
private def Tm.unexpandAssign : Unexpander
  | `($_ $t₁ $t₂) => do
      let t₁' := getTm t₁
      let t₂' := getTm t₂
      `(<{ $t₁':stlcTm := $t₂':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.ref]
private def Tm.unexpandRef : Unexpander
  | `($_ $t₁) => do
      let t₁' := getTm t₁
      `(<{ ref $t₁':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.deref]
private def Tm.unexpandDeref : Unexpander
  | `($_ $t₁) => do
      let t₁' := getTm t₁
      `(<{ !$t₁':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.loc]
private def Tm.unexpandLoc : Unexpander
  | `($_ $n:num) => `(<{ loc $n:num }>)
  | _ => throw ()

end Delab

/-!
각 항의 의미는 다음과 같다.

  - `ref t`(형식 표기로는 `Tm.ref t`)는 값 `t`를 담은 새 참조 셀을 할당하고 그 셀의 위치로 축약된다.
  - `!t`(형식 표기로는 `Tm.deref t`)는 `t`가 가리키는 셀의 내용으로 축약된다.
  - `t₁ := t₂`(형식 표기로는 `Tm.assign t₁ t₂`)는 `t₁`이 가리키는 셀에 `t₂`를 대입한다.
  - `l`(형식 표기로는 `Tm.loc l`)은 위치 `l`에 있는 셀에 대한 참조다. 위치는 뒤에서 다시 다룬다.

비형식적인 예에서는 MoreStlc 장에서 살펴본 STLC의 확장 기능도 자유롭게 사용한다. 증명을 짧게 유지하기 위해 여기서
그 기능을 다시 형식화하지는 않는다. (참조와 특별히 복잡하게 상호작용하는 기능은 없으므로 다시 형식화하기는 쉽다.)

### 타이핑 미리 보기

할당, 역참조, 대입의 타이핑 규칙을 비형식적으로 쓰면 대략 다음과 같다.

```text
      Γ ⊢ t₁ ⦂ τ₁
---------------------  (ref)
  Γ ⊢ ref t₁ ⦂ Ref τ₁

      Γ ⊢ t₁ ⦂ Ref τ₁
---------------------  (deref)
     Γ ⊢ !t₁ ⦂ τ₁

      Γ ⊢ t₁ ⦂ Ref τ₂
      Γ ⊢ t₂ ⦂ τ₂
---------------------  (assign)
Γ ⊢ t₁ := t₂ ⦂ Unit
```

위치에 대한 규칙을 세우려면 몇 가지 개념을 더 도입해야 하고, 그에 맞춰 다른 규칙도 수정해야 한다. 이 문제는 뒤에서
다시 살펴본다.

### 값과 치환

추상화, 수, 유닛 값에 더해 위치라는 새 종류의 값이 생긴다.

위치는 메모리 주소처럼 구체적인 포인터 값이다. 프로그래머가 프로그램에 위치를 직접 쓰는 일은 없다. 위치는 참조를
사용하는 프로그램이 거치는 중간 상태를 나타내는 데 쓰인다. 특히 `ref` 식의 결과가 위치다.
-/

inductive Tm.IsValue : Tm → Prop where
  | abs : forall x τ₂ t₁,
      IsValue <{λx : τ₂. t₁}>
  | nat : forall (n : Nat),
      IsValue (.const n)
  | unit :
      IsValue <{ unit }>
  | loc_ : forall (l : Nat),
      IsValue (.loc l)

attribute [StlcRefEval] Tm.IsValue.abs Tm.IsValue.nat Tm.IsValue.unit Tm.IsValue.loc_

/-!
`loc`는 참조 표기법 `<{ ... }>`에서 도입하는 키워드라서 여기서는 `loc_`로 쓴다. 끝에 밑줄을 붙이면
`induction`이나 `cases`에서 이 경우의 이름을 쓸 때 충돌을 피할 수 있다. 아래의 `ref_`도 마찬가지다.

새 항 구문에 맞춰 치환을 확장하기는 쉽다. 포인터를 치환하면 원래 포인터가 그대로 남는다.
-/

def subst (x : String) (s : Tm) (t : Tm) : Tm :=
  match t with
  -- 순수 STLC
  | .var y =>
      if x = y then s else t
  | .abs y τ t₁ =>
      if x = y then t else <{ λ y : τ . [x := s] t₁ }>
  | .app t₁ t₂ =>
      <{ ([x := s] t₁) ([x := s] t₂) }>
  -- 수
  | .const _ =>
      t
  | .succ t₁ =>
      <{ succ ([x := s] t₁) }>
  | .pred t₁ =>
      <{ pred ([x := s] t₁) }>
  | .mult t₁ t₂ =>
      <{ ([x := s] t₁) * ([x := s] t₂) }>
  | .ite0 t₁ t₂ t₃ =>
      <{
        if0 [x := s] t₁
        then [x := s] t₂
        else [x := s] t₃
      }>
  -- 유닛 값
  | .unit => <{ unit }>
  -- 참조
  | .ref t₁ =>  <{ ref ([x := s] t₁) }>
  | .deref t₁ =>  <{ !([x := s] t₁) }>
  | .loc n => .loc n
  | .assign t₁ t₂ =>
      <{ ([x := s] t₁) := ([x := s] t₂) }>

/-!
다음 블록은 표기법 구현이므로 세부 내용은 건너뛰어도 된다.
-/

open Lean PrettyPrinter in
@[app_unexpander subst]
def unexpandSubst : Unexpander := StlcCommon.Delab.unexpandSubst

/-!
## 참조의 활용

### 부수 효과와 순차 실행

대입식의 결과를 유일한 유닛 값 `unit`으로 정한 덕분에 *순차 실행*을 간결하게 표기할 수 있다. 예를 들어 다음 식은

```text
R:=succ(!R); !R
```

아래 식을 줄여 쓴 것이다.

```text
(λX:Unit. !R) (R:=succ(!R))
```

두 식을 순서대로 축약한 뒤 두 번째 식의 값을 돌려준다. 첫 번째 식의 타입을 `Unit`으로 제한하면 그 결과가 반드시
자명한 값일 때만 버릴 수 있어서 타입 검사기가 부주의한 실수를 일부 잡아낸다.

두 번째 식도 대입이라면 전체 식의 타입도 `Unit`이다. 따라서 이 식을 다시 `;` 왼쪽에 놓아 대입을 더 길게 이어 쓸 수
있다.

```text
R:=succ(!R); R:=succ(!R); R:=succ(!R); R:=succ(!R); !R
```

형식적으로는 순차 실행을 추상화와 적용으로 전개되는 *파생 구문* `tseq`로 도입한다. 표기법에 필요해서 이미 앞에서
정의했으므로 여기서는 그 정의를 다시 보인다. (`t₂`가 `X`라는 이름의 바인더 아래에 놓이므로 `t₂`에서 바깥의 변수
`X`를 가리키면 안 된다.)
-/

sf_recall
  abbrev Tm.tseq (t₁ t₂ : Tm) : Tm :=
    Tm.app (.abs "X" .unit t₂) t₁

/-!
세미콜론을 사용하는 순차 실행 전용 표기법도 정의한다.
-/

/-- info: <{ R := succ (!R) ; !R }> : Tm -/
#guard_msgs in
#check Tm.tseq <{R := succ (!R)}> <{!R}>

/-!
### 참조와 별칭

변수 `r`에 묶인 *참조*와 그 참조가 가리키는 저장소의 *셀*은 구분해야 한다.

예를 들어 `r`의 값을 다른 변수 `s`에 묶어 복사하면 참조만 복사되고 셀의 내용은 복사되지 않는다.

예를 들어 다음 식을 축약하고 나면

```text
let R = ref 4 in
let S = R in
S := 82;
(!R)+1
```

`R`이 가리키는 셀에는 값 `82`가 들어 있고 식 전체의 결과는 `83`이다. 이때 참조 `R`과 `S`를 같은 셀의 *별칭*이라고
한다.

별칭이 생길 수 있어서 참조를 사용하는 프로그램의 동작을 추론하기가 꽤 까다롭다. 예를 들어 다음 식은

```text
R := 4; R := !S
```

`R`에 `4`를 대입한 직후 그 자리에 `S`의 현재 값을 덮어쓴다. 따라서 다음 한 번의 대입과 효과가 정확히 같다.

```text
R := !S
```

단, `R`과 `S`가 같은 셀의 별칭인 상황에서 실행하면 이야기가 *달라진다*!

```text
let R = ref 0 in
let S = R in
R := 4; R := !S
```

### 공유 상태

물론 참조가 유용한 이유 중 하나도 별칭이다. 특히 프로그램의 여러 부분이 공유 상태를 통해 암묵적으로 통신할 수 있다.
예를 들어 참조 셀 하나와 그 내용을 바꾸는 함수 두 개를 다음처럼 정의한다고 하자.

```text
let C = ref 0 in
let Incc = λ_:Unit. (C := succ (!C); !C) in
let Decc = λ_:Unit. (C := pred (!C); !C) in
  ...
```

`Incc`와 `Decc`의 정의에서 추상화의 인자 타입은 `Unit`이므로 인자는 함수 본문에 유용한 정보를 주지 않는다.
바인딩되는 변수 이름에 와일드카드 `_`를 쓴 것도 이 때문이다. 여기서 추상화의 목적은 본문 실행을 ‘미루는’ 데 있다.
함수 추상화는 값이므로 두 `let`은 실제로 `C`를 증가시키거나 감소시키지 않고 함수를 `Incc`와 `Decc`라는 이름에
묶는다. 이후 두 함수 중 하나를 호출할 때마다 그 본문을 한 번 실행해 `C`를 바꾼다. 이런 함수를 흔히
*성크(thunk)*라고 한다.

이 선언들이 있는 곳에서는 `Incc`를 호출해서 `C`를 변경한 결과를 `Decc` 호출로 관찰할 수 있다. 예를 들어 `...`
자리에 `(Incc unit; Incc unit; Decc unit)`를 넣으면 프로그램 전체의 결과는 `1`이다.

### 객체

한 걸음 더 나아가 `C`, `Incc`, `Decc`를 만들고 `Incc`와 `Decc`를 레코드로 묶어 돌려주는 *함수*를 작성할 수 있다.

```text
Newcounter =
  λ_:Unit.
      let C = ref 0 in
      let Incc = λ_:Unit. (C := succ (!C); !C) in
      let Decc = λ_:Unit. (C := pred (!C); !C) in
      {i=Incc, d=Decc}
```

이제 `Newcounter`를 호출할 때마다 같은 저장 셀 `C`를 공유하는 함수들이 담긴 새 레코드를 얻는다. `Newcounter`의
호출자는 셀에 직접 접근할 수는 없지만 두 함수를 호출해 간접적으로 내용을 바꿀 수 있다. 이렇게 간단한 형태의 *객체*를
만들었다.

```text
let C₁ = Newcounter unit in
let C₂ = Newcounter unit in
// we've allocated two separate storage cells now!
let R₁ = C₁.i unit in
let R₂ = C₂.i unit in
R₂  // yields 1, not 2!
```

### 연습문제: 별 1개, 표준, 선택 (store_draw)

첫 두 `let`의 실행이 끝나고 세 번째를 시작하기 직전의 저장소 내용을 종이에 그려 보라.

### 복합 타입에 대한 참조

참조 셀에는 수 외에도 여러 값을 담을 수 있다. 앞서 정의한 기본 연산으로 함수를 포함한 모든 타입의 값에 대한 참조를
만들 수 있다. 예를 들어 함수에 대한 참조로 수의 배열을 다음처럼 구현할 수 있다. 다만 효율적이지는 않다.

`Ref (Nat→Nat)` 타입을 `NatArray`라고 쓰자.

MoreStlc 장의 `Equal` 함수를 떠올려 보자.

```text
Equal =
  fix
    (λEq:Nat→Nat→Bool.
        λM:Nat. λN:Nat.
          if M=0 then iszero N
          else if N=0 then false
          else Eq (pred M) (pred N))
```

새 배열을 만들 때는 참조 셀을 할당하고, 어떤 인덱스를 주어도 항상 `0`을 돌려주는 함수를 그 셀에 넣는다.

```text
Newarray = λ_:Unit. ref (λN:Nat.0)
```

배열의 원소를 읽을 때는 원하는 인덱스에 그 함수를 적용한다.

```text
Lookup = λA:NatArray. λN:Nat. (!A) N
```

이 표현에서 흥미로운 부분은 `Update` 함수다. 배열과 인덱스, 그 인덱스에 저장할 새 값을 받아 새 함수를 만든 뒤 참조
셀에 저장한다. 새 함수는 바로 그 인덱스의 값을 요청받으면 `Update`에 전달된 새 값을 돌려주고, 다른 모든
인덱스에서는 참조 셀에 전에 들어 있던 함수에 조회를 맡긴다.

```text
Update = λA:NatArray. λM:Nat. λV:Nat.
  let Oldf = !A in
  A := (λN:Nat. if Equal M N then V else Oldf N);
```

다른 참조를 포함한 값에 대한 참조도 유용하다. 이를 이용하면 가변 리스트나 가변 트리 같은 자료 구조를 정의할 수 있다.

### 연습문제: 별 2개, 표준, 특히 유용 (compact_update)

`Update`를 다음처럼 더 간결하게 정의한다면

```text
Update = λA:NatArray. λM:Nat. λV:Nat.
    A := (λN:Nat. if Equal M N then V else (!A) N);
```

동작도 같을까?

### 널 참조

여기서 정의한 참조와 C 방식의 가변 변수 사이에는 중요한 차이가 하나 더 있다. C 계열 언어에서는 힙을 가리키는 포인터
변수의 값이 `NULL`일 수 있다. 이런 ‘널 포인터’를 역참조하면 오류가 난다. Java나 C#에서는 예외가 발생하고, C나 C++
같은 언어에서는 동작을 예측할 수 없어 보안 문제로 이어질 수도 있다. 널 포인터는 C 계열 언어에서 골칫거리다. 어떤
포인터든 널일 수 있으므로 프로그램 어디서든 역참조에 실패할 수 있다.

ML 계열 언어에서도 유효한 포인터가 있을 수도, 없을 수도 있는 상황이 생긴다. 다행히 이를 표현하기 위해 참조의 기본
기능을 확장할 필요는 없다. MoreStlc 장에서 도입한 합 타입이면 충분하다.

먼저 합 타입으로 *Logical Foundations*의 Lists 장에서 도입한 `option` 타입에 해당하는 것을 만들 수 있다.
`Option τ`를 `Unit + τ`의 약칭으로 정의하자.

그러면 ‘널일 수 있는 `τ`에 대한 참조’는 단순히 `Option (Ref τ)` 타입의 원소다.

### 가비지 컬렉션

참조를 형식화하기 전에 짚어 둘 마지막 주제는 저장 공간의 *할당 해제*다. 여기서는 불필요해진 참조 셀을 해제하는 기본
연산을 제공하지 않았다. OCaml, Haskell, Java 등 현대 언어 다수와 마찬가지로 런타임 시스템의 *가비지 컬렉션*에
의존한다. 프로그램이 더 이상 접근할 수 없는 셀을 런타임이 자동으로 찾아 재사용한다.

이는 언어 설계자의 취향만으로 정할 문제가 *아니다*. 명시적인 할당 해제 연산을 제공하면서 타입 안전성을 보장하기는
매우 어렵다. 주류 언어 가운데 이를 실용화한 것은 별칭의 생성과 사용을 크게 제한한 Rust뿐이다.

그 이유 하나는 잘 알려진 *댕글링 참조* 문제다. 수를 담는 셀을 할당하고 그 참조를 자료 구조에 보관한 뒤 한동안
사용하다가 해제했다고 하자. 이후 불리언 값을 담는 새 셀을 할당하면 같은 저장 공간을 재사용할 수 있다. 그러면 같은
셀을 가리키는 두 이름 중 하나의 타입은 `Ref Nat`이고 다른 하나의 타입은 `Ref Bool`이 된다.

### 연습문제: 별 2개, 표준 (type_safety_violation)

이 상황이 어떻게 타입 안전성을 깨뜨릴 수 있는지 보여라.

## 연산 의미론

### 위치

참조를 다룰 때 가장 미묘한 문제는 그 동작을 어떻게 형식화할지에서 드러난다. ‘`Ref τ` 타입의 *값*은 무엇이어야
할까?’라고 물어보면 이유를 알 수 있다. `ref` 연산자를 축약하는 일은 실제로 무언가를 *해야* 한다. 저장 공간을
할당하고, 연산의 결과로 그 공간에 대한 참조를 내놓아야 한다.

그렇다면 참조란 무엇일까?

대부분의 프로그래밍 언어 구현에서 런타임 저장소는 사실상 커다란 바이트 배열이다. 런타임은 배열의 어느 부분을 사용
중인지 추적한다. 새 참조 셀이 필요하면 저장소의 빈 영역에서 충분히 큰 구간을 할당하고(정수 셀은 4바이트, `Float`
셀은 8바이트 등) 그 구간이 사용 중임을 기록한다. 그런 다음 새 구간이 시작되는 인덱스(보통 32비트 또는 64비트
정수)를 돌려준다. 이 인덱스가 바로 참조다.

여기서는 그렇게 세부적으로 모델링할 필요가 없다. 저장소를 *값*의 배열로 생각하면 런타임에서 값마다 표현 크기가
다르다는 점을 생략할 수 있다. 그러면 참조는 단순한 저장소 인덱스다. (인덱스가 수라는 사실까지 추상화해도 되지만
Lean으로 형식화할 때는 수를 쓰는 편이 편리하다.) 이처럼 추상적이라는 점을 강조하기 위해 *참조*나 *포인터* 대신
*위치*라는 말을 쓴다.

위치를 이렇게 추상적으로 다루면 C 같은 저수준 언어의 *포인터 산술*은 모델링할 수 없다. 이는 의도적인 제약이다.
포인터 산술은 가비지 컬렉터 같은 저수준 서비스를 구현할 때 유용하지만 대부분의 타입 시스템은 그 결과를 추적할 수
없다. 저장소의 위치 `n`에 `Float`가 있다는 사실로는 위치 `n+4`의 타입을 짐작할 수 없다. C에서 포인터 산술은 타입
안전성을 깨뜨리기로 악명이 높다.

### 저장소

Imp의 작은 단계 연산 의미론에서 단계 관계는 실행 중인 프로그램과 함께 보조 상태를 전달했다. 마찬가지로 STLC에 참조
셀을 추가하면 셀의 내용을 추적하기 위해 단계 관계가 저장소도 전달해야 한다.

Imp의 상태처럼 함수로 표현해도 되지만, 이 장의 증명에서는 저장소를 값의 *리스트*로 나타내는 편이 편리하다.
(Imp에서는 프로그램이 언제든 어느 위치나 바꿀 수 있으므로 상태가 *어떤* 변수에도 값을 대응시킬 수 있어야 했다. 반면
참조를 갖춘 STLC에서는 `ref t₁`만이 새 참조 셀을 만든다. 이 식은 `t₁`의 값을 새 셀에 넣고 그 위치로 축약된다.
따라서 축약할 때 저장소를 나타내는 리스트 끝에 새 셀을 붙이면 된다.)
-/

abbrev Store := List Tm

/-!
저장소 `ρ`의 위치 `n`에 있는 참조 셀의 값은 `ρ[n]`으로 읽는다. 이는 인덱스가 범위 안에 있다는 증명을 요구하는 Lean
내장 리스트 인덱싱과 다르다. 아래의 `MyGetElem` 인스턴스는 `List.getD`로 정의했으므로 인덱스가 너무 크면 기본값
`unit`을 돌려준다. (실제로 그런 조회가 일어나지는 않지만, 이를 *증명*하려면 조금 수고해야 한다.)
-/

open scoped MyGetElem
instance : MyGetElem Store Nat Tm where
  getElem ρ n := ρ.getD n <{unit}>

@[simp]
theorem Store_get_succ_tl (hd : Tm) (tl : Store) (n : Nat) :
  (hd :: tl)[n + 1] = tl[n] := by rfl

@[simp]
theorem Store_get_zero_hd (hd : Tm) (tl : Store) :
  (hd :: tl)[0] = hd := by rfl

/-!
저장소를 갱신할 때는 라이브러리 함수 `List.set`을 사용한다. 특정 인덱스의 셀 내용을 교체하고, 인덱스가 범위를
벗어나면 리스트를 그대로 둔다.

```text
def List.set : (l : List α) → (n : Nat) → (a : α) → List α
  | cons _ as, 0,          b => cons b as
  | cons a as, Nat.succ n, b => cons a (set as n b)
  | nil,       _,          _ => nil
```
-/

example : [10, 20, 30].set 1 99 = [10, 99, 30] := rfl
example : [10, 20, 30].set 7 99 = [10, 20, 30] := rfl

/-!
증명에 필요한 보조정리가 몇 가지 더 있다. 모두 쉽게 증명할 수 있다.
-/

theorem Store_get_set_eq (ρ : Store) (l : Nat) (x : Tm)
  (h : l < ρ.length) :
  (ρ.set l x)[l] = x := by
  induction ρ generalizing l with
  | nil => simp_all
  | cons hd tl ih => cases l <;> simp_all

theorem Store_get_set_neq (l₁ l₂ : Nat) (t : Tm) (ρ : Store) :
  l₁ ≠ l₂ ->
  (ρ.set l₂ t)[l₁] = ρ[l₁] := by
  induction ρ generalizing l₁ l₂ with
  | nil => simp
  | cons hd tl ih => cases l₁ <;> cases l₂ <;> simp_all

/-!
같은 두 연산을 인덱스를 첫 인자로 받는 보통 함수 `store_lookup`과 `replace`로도 쓸 수 있다. 이와 관련된 사실 세
가지를 함께 증명한다. 빈 리스트에서는 교체해도 달라지는 것이 없고, 교체해도 길이는 그대로이며, `xs ++ [x]`에서
`xs`가 끝난 바로 다음 위치를 조회하면 `x`를 얻는다. 아래 `ref` 규칙에서 새 위치가 새 값을 가리키는 것은 마지막
사실 때문이다.
-/

def store_lookup (n : Nat) (st : Store) : Tm := st.getD n .unit

example (ρ : Store) (n : Nat) : store_lookup n ρ = ρ[n] := rfl

def replace (n : Nat) (x : α) (xs : List α) : List α := xs.set n x

theorem replace_nil (n : Nat) (x : α) : replace n x [] = [] := by
  cases n <;> rfl

theorem length_replace (n : Nat) (x : α) (xs : List α) :
    (replace n x xs).length = xs.length := by simp [replace]

theorem nth_eq_last (xs : List α) (x defaultValue : α) :
    (xs ++ [x]).getD xs.length defaultValue = x := by
  induction xs with
  | nil => rfl
  | cons _ xs ih => exact ih

/-!
### 축약

이제 저장소를 고려하도록 연산 의미론을 확장해야 한다. 일반적으로 식의 축약 결과는 그때의 저장소 내용에 의존하므로
평가 규칙은 항과 저장소를 함께 인자로 받아야 한다. 또한 항의 축약이 저장소에 부수 효과를 일으켜 다른 항의 이후
축약에 영향을 줄 수 있으므로 축약 규칙은 새 저장소도 돌려줘야 한다. 따라서 한 단계 축약 관계를 `t ⟶ t'`에서
`t / ρ ⟶ t' / ρ'`으로 바꾼다. 여기서 `ρ`와 `ρ'`은 각각 축약 전후의 저장소다.

이를 위해 먼저 기존의 모든 축약 규칙에 저장소를 추가한다.

```text
            v₂.IsValue
---------------------------------- (appAbs)
(λx:τ₂.t₁) v₂ / ρ ⟶ [x:=v₂]t₁ / ρ

           t₁ / ρ ⟶ t₁' / ρ'
--------------------------------   (app₁)
        t₁ t₂ / ρ ⟶ t₁' t₂ / ρ'

           v₁.IsValue
           t₂ / ρ ⟶ t₂' / ρ'
--------------------------------   (app₂)
        v₁ t₂ / ρ ⟶ v₁ t₂' / ρ'
```

첫 번째 규칙은 저장소를 그대로 돌려준다. 함수 적용 자체에는 부수 효과가 없기 때문이다. 나머지 두 규칙은 전제에서
발생한 부수 효과를 결론에 전달한다.

이제 `ref` 식을 축약하면 새 위치를 얻는다. 이것이 항의 구문과 값의 집합에 위치를 포함한 이유다. 구문을 확장해도
*프로그래머*가 구체적인 위치를 직접 적지는 않는다. 그런 항은 축약 도중 중간 결과로만 나타난다. 낯설게 보일 수 있지만
각 축약 단계의 결과를 수정된 *항*으로 표현하기로 한 데서 자연스럽게 따라온다. 예를 들어 바인딩된 식별자의 값을
명시적인 스택에 저장하는 식으로 기계에 더 가까운 모델을 택했다면, 허용하는 값의 집합에 위치를 추가하는 일이 더
당연해 보였을 것이다.

확장한 구문을 쓰면 위치와 저장소를 조작하는 새 구문의 축약 규칙을 기술할 수 있다. 먼저 역참조 식 `!t₁`을 축약하려면
`t₁`을 값이 될 때까지 축약한다.

```text
 t₁ / ρ ⟶ t₁' / ρ'
-------------------- (deref)
!t₁ / ρ ⟶ !t₁' / ρ'
```

`t₁`의 축약이 끝나면 식은 어떤 위치 `l`에 대해 `!l` 꼴이어야 한다. (함수나 `unit` 같은 다른 종류의 값을
역참조하는 항은 오류다. 현재 할당된 저장소의 크기 `ρ.length`를 넘어선 위치를 역참조하는 항도 마찬가지다. 그런
경우에는 적용할 축약 규칙이 없어 막힌다. 아래에서 증명할 타입 안전성 성질은 타입이 올바른 항에서 이런 오류가
발생하지 않음을 보장한다.)

```text
     l < ρ.length
------------------------ (derefLoc)
!(loc l) / ρ ⟶ ρ[l] / ρ
```

대입식 `t₁:=t₂`를 축약하려면 먼저 `t₁`을 값(위치)이 될 때까지 축약하고, 이어서 `t₂`를 값(어떤 종류든 가능)이 될
때까지 축약한다.

```text
      t₁ / ρ ⟶ t₁' / ρ'
------------------------------ (assign₁)
t₁ := t₂ / ρ ⟶ t₁' := t₂ / ρ'

         v₁.IsValue
      t₂ / ρ ⟶ t₂' / ρ'
------------------------------ (assign₂)
v₁ := t₂ / ρ ⟶ v₁ := t₂' / ρ'
```

`t₁`과 `t₂`의 축약이 끝나면 식은 `l:=v` 꼴이다. 이를 실행하면 저장소의 위치 `l`에 `v`가 들어가도록 갱신한다.

```text
           v.IsValue
         l < ρ.length
-------------------------------- (assign)
loc l := v / ρ ⟶ unit / [l:=v]ρ
```

`[l:=v]ρ`는 위치 `l`을 `v`에 대응시키고 나머지 모든 위치는 `ρ`와 같은 값에 대응시키는 저장소다. Lean에서는
`ρ.set l v`로 쓴다. 이 단계에서 결과 항은 그저 `unit`이다. 눈여겨볼 결과는 갱신된 저장소다.

끝으로 `ref t₁` 꼴의 식을 축약하려면 `t₁`을 값이 될 때까지 축약한다.

```text
    t₁ / ρ ⟶ t₁' / ρ'
-------------------------- (ref)
ref t₁ / ρ ⟶ ref t₁' / ρ'
```

그런 다음 `ref` 자체를 축약하기 위해 현재 저장소 끝의 새 위치, 즉 `ρ.length`를 택하고 `ρ`에 새 값 `v`를 추가한
저장소를 돌려준다.

```text
           v.IsValue
-------------------------------- (refValue)
ref v / ρ ⟶ loc ρ.length / ρ, v
```

이 단계의 결괏값은 새로 할당한 위치 자체다. (형식적으로 `ρ, v`는 `ρ.concat v`를 뜻한다. 즉 저장소 끝에 새 참조
셀을 붙인다.)

이 축약 규칙들은 가비지 컬렉션을 수행하지 않는다. 축약이 진행됨에 따라 저장소가 제한 없이 자라도록 둔다. ‘쓰레기’는
더 이상 접근할 수 없어 이후 축약에 관여하지 않는 저장소 부분이므로 축약 결과의 정확성에는 영향이 없다. 다만 평가기를
단순하게 구현하면, 더 정교한 평가기가 쓰레기가 차지하던 위치를 재사용해 계속 실행할 수 있는 상황에서도 메모리가
고갈될 수 있다.

규칙을 형식적으로 다시 쓰면 다음과 같다. (맨 앞의 `local notation` 덕분에 `Step`을 정의하는 도중에도 규칙에서
`⟶`를 쓸 수 있다.)
-/

section
set_option hygiene false in
local notation:40
  t:71 " / " ρ:41 " ⟶ " t':71 " / " ρ':41 =>
  Step (t, ρ) (t', ρ')

inductive Step : Tm × Store → Tm × Store → Prop where
  -- 순수 STLC
  | appAbs {x : String} {τ₂ : Ty} {t₁ v₂ : Tm} {ρ : Store}
      (h : v₂.IsValue) :
      <{(λ x : τ₂ . t₁) v₂}> / ρ ⟶
      <{ [x := v₂] t₁ }> / ρ
  | app₁ {t₁ t₁' t₂ : Tm} {ρ ρ' : Store}
      (h : t₁ / ρ ⟶ t₁' / ρ') :
      <{t₁ t₂}> / ρ ⟶ <{t₁' t₂}> / ρ'
  | app₂ {v₁ t₂ t₂' : Tm} {ρ ρ' : Store}
      (h₁ : v₁.IsValue)
      (h₂ : t₂ / ρ ⟶ t₂' / ρ') :
      <{v₁ t₂}> / ρ ⟶ <{v₁ t₂'}> / ρ'
  -- 수
  | succNat {n : Nat} {ρ : Store} :
      <{ succ ~(Tm.const n) }> / ρ ⟶ Tm.const (n + 1) / ρ
  | succ {t₁ t₁' : Tm} {ρ ρ' : Store}
      (h : t₁ / ρ ⟶ t₁' / ρ') :
      <{ succ t₁ }> / ρ ⟶ <{ succ t₁' }> / ρ'
  | predConst {n : Nat} {ρ : Store} :
      <{ pred ~(Tm.const n) }> / ρ ⟶ Tm.const (n - 1) / ρ
  | pred {t₁ t₁' : Tm} {ρ ρ' : Store}
      (h : t₁ / ρ ⟶ t₁' / ρ') :
      <{ pred t₁ }> / ρ ⟶ <{ pred t₁' }> / ρ'
  | multConst {n₁ n₂ : Nat} {ρ : Store} :
      <{ ~(Tm.const n₁) * ~(Tm.const n₂) }> / ρ ⟶
      Tm.const (n₁ * n₂) / ρ
  | mult₁ {t₁ t₁' t₂ : Tm} {ρ ρ' : Store}
      (h : t₁ / ρ ⟶ t₁' / ρ') :
      <{ t₁ * t₂ }> / ρ ⟶ <{ t₁' * t₂ }> / ρ'
  | mult₂ {v₁ t₂ t₂' : Tm} {ρ ρ' : Store}
      (h₁ : v₁.IsValue)
      (h₂ : t₂ / ρ ⟶ t₂' / ρ') :
      <{ v₁ * t₂ }> / ρ ⟶ <{ v₁ * t₂' }> / ρ'
  | if0Step {t₁ t₁' t₂ t₃ : Tm} {ρ ρ' : Store}
      (h : t₁ / ρ ⟶ t₁' / ρ') :
      <{ if0 t₁ then t₂ else t₃ }> / ρ ⟶
      <{ if0 t₁' then t₂ else t₃ }> / ρ'
  | if0Zero {t₂ t₃ : Tm} {ρ : Store} :
      <{ if0 0 then t₂ else t₃ }> / ρ ⟶ t₂ / ρ
  | if0Nonzero {n : Nat} {t₂ t₃ : Tm} {ρ : Store} :
      <{ if0 ~(Tm.const (n + 1)) then t₂ else t₃ }> / ρ ⟶
      t₃ / ρ
  -- 참조
  | refValue {v : Tm} {ρ : Store}
      (h : v.IsValue) :
      <{ ref v }> / ρ ⟶ Tm.loc ρ.length / ρ.concat v
  | ref_ {t₁ t₁' : Tm} {ρ ρ' : Store}
      (h : t₁ / ρ ⟶ t₁' / ρ') :
      <{ ref t₁ }> / ρ ⟶ <{ ref t₁' }> / ρ'
  | derefLoc {l : Nat} {ρ : Store}
      (h : l < ρ.length) :
      <{ !~(Tm.loc l) }> / ρ ⟶ ρ[l] / ρ
  | deref {t₁ t₁' : Tm} {ρ ρ' : Store}
      (h : t₁ / ρ ⟶ t₁' / ρ') :
      <{ !t₁ }> / ρ ⟶ <{ !t₁' }> / ρ'
  | assign {v : Tm} {l : Nat} {ρ : Store}
      (h₁ : v.IsValue)
      (h₂ : l < ρ.length) :
      <{ ~(Tm.loc l) := v }> / ρ ⟶ <{ unit }> / ρ.set l v
  | assign₁ {t₁ t₁' t₂ : Tm} {ρ ρ' : Store}
      (h : t₁ / ρ ⟶ t₁' / ρ') :
      <{ t₁ := t₂ }> / ρ ⟶ <{ t₁' := t₂ }> / ρ'
  | assign₂ {v₁ t₂ t₂' : Tm} {ρ ρ' : Store}
      (h₁ : v₁.IsValue)
      (h₂ : t₂ / ρ ⟶ t₂' / ρ') :
      <{ v₁ := t₂ }> / ρ ⟶ <{ v₁ := t₂' }> / ρ'
end

attribute [StlcRefEval] Step.appAbs Step.app₁ Step.app₂
    Step.succ Step.succNat Step.pred Step.predConst
    Step.multConst Step.mult₁ Step.mult₂
    Step.if0Step Step.if0Zero Step.if0Nonzero
    Step.refValue Step.ref_ Step.derefLoc Step.deref Step.assign
    Step.assign₁ Step.assign₂

/-!
다음 블록은 표기법 구현이므로 세부 내용은 건너뛰어도 된다.
-/

scoped notation:40
  t:71 " / " ρ:41 " ⟶ " t':71 " / " ρ':41 =>
  Step (t, ρ) (t', ρ')
scoped notation:40
  t:71 " / " ρ:41 " ⟶* " t':71 " / " ρ':41 =>
  Multi Step (t, ρ) (t', ρ')

/-!
## 타입 부여

자유 변수에 타입을 부여하는 문맥은 STLC에서와 같다. 식별자에서 타입으로 가는 부분 함수다.
-/

abbrev Context := PartialMap String Ty

/-!
### 저장소 타이핑

참조를 다루도록 구문과 축약 규칙을 확장했으니 이제 새 구문의 타이핑 규칙을 쓰고 그 규칙이 건전한지 확인할 차례다.

자연스럽게 ‘위치의 타입은 무엇인가?’라는 질문이 나온다.

먼저 프로그래머가 실제로 작성하는 항을 타입 검사할 때는 이 문제가 생기지 않는다. 구체적인 위치 상수는 프로그래머가
쓰는 언어에 없으며, 축약 도중에 얻는 중간 결과에만 나타난다. 따라서 위치의 타입을 알아야 하는 때는 축약 도중, 예를
들어 진행성이나 보존 보조정리를 적용할 때뿐이다. 보통 타이핑은 프로그램의 *정적* 성질이지만, 위치의 타이핑이
프로그램의 *동적* 진행 상황에도 의존하는 것은 자연스럽다.

먼저 구체적인 위치를 포함한 항을 축약하면 결과의 타입이 처음 저장소의 내용에 달려 있다는 점에 주목하자. 예를 들어
`unit, unit`에서 `!(loc 1)`을 축약하면 결과가 `unit`이지만, 같은 항을 `unit, λX:Unit.X`에서 축약하면 결과는
`λX:Unit.X`다. 위치 `1`의 타입은 첫 저장소에서 `Unit`, 둘째 저장소에서 `Unit→Unit`이다. 이 관찰을 바탕으로
위치의 타이핑 규칙을 처음에는 다음처럼 써 볼 수 있다.

```text
 Γ ⊢ ρ[l] : τ₁
------------------
Γ ⊢ loc l : Ref τ₁
```

그런데 `ρ`는 어디서 오는가?

위치 `l`의 타입을 구하려면 저장소에서 `l`의 현재 내용을 찾아 그 내용의 타입 `τ₁`을 계산한다. 그러면 위치의 타입은
`Ref τ₁`이다.

일관성을 유지하려면 한 걸음 더 나아가야 한다. 항의 타입이 저장소에 의존하게 되면서 타이핑 관계가 문맥, 항, 타입
사이의 3항 관계에서 문맥, *저장소*, 항, 타입 사이의 4항 관계로 바뀌었다. 저장소는 항의 타입을 계산하는 문맥의
일부로 볼 수 있으므로 판단 기호 왼쪽에 써서 `Γ; ρ ⊢ t : τ`로 나타내자. 이제 참조의 타이핑 규칙은 다음 형태가 된다.

```text
 Γ; ρ ⊢ ρ[l] : τ₁
---------------------
Γ; ρ ⊢ loc l : Ref τ₁
```

다른 타이핑 규칙에도 같은 방식으로 저장소를 추가한다. (다른 규칙은 저장소를 특별히 사용하지 않고 전제에서 결론으로
전달하기만 한다.)

하지만 이 규칙에는 문제가 있다. 먼저 위치 `l`의 타입을 구할 때마다 `l`에 들어 있는 값 `v`의 타입을 계산해야 해서
비효율적이다. 항 `t`에 `l`이 여러 번 나오면 `t`의 타이핑 유도를 구성하면서 `v`의 타입도 여러 번 계산한다. `v`
자체에 위치들이 들어 있으면 그 위치가 나타날 때마다 *그 타입까지* 다시 계산한다. 더 심각한 문제는 저장소에 *순환*이
있을 때 이 규칙으로는 아무것도 유도하지 못할 수 있다는 것이다. 예를 들어 다음 저장소에서는 위치 `0`의 타입을
유한하게 유도할 수 없다.

```text
λX:Nat. (!(loc 1)) X, λX:Nat. (!(loc 0)) X
```

### 연습문제: 별 3개, 표준 (cyclic_store)

축약하면 바로 이 순환 저장소를 만드는 항을 찾을 수 있는가?
-/

theorem cyclic_store:
  ∃ t,
    t / [] ⟶*
    <{ unit }> / (<{ λX:Nat. (!(loc 1)) X }> :: <{ λX:Nat. (!(loc 0)) X }> :: []) := by
  sorry

/-!
문제의 원인은 항에서 위치를 언급할 때마다 그 타입을 다시 계산하는 규칙에 있다. 직관적으로는 이럴 필요가 없다. 위치를
처음 만들 때 이미 저장할 초깃값의 타입을 알기 때문이다. 한 위치에 담긴 값의 타입이 *결코 바뀌지 않는다*는 불변식을
지킨다고 하자. 이후 그 위치에 다른 값을 넣더라도 항상 초깃값과 타입이 같아야 한다. 그러면 저장소의 각 위치에는
할당할 때 정한 타입 하나가 계속 대응한다. 이를 모으면 위치를 타입에 대응시키는 유한 함수인 *저장소 타이핑*을 얻는다.

앞서 본 다른 타입 시스템과 마찬가지로 허용할 갱신을 이렇게 보수적으로 제한하면, 실제로는 막히지 않고 잘 축약되는
프로그램 중 일부도 타입 오류로 제외된다.

저장소와 마찬가지로 저장소 타입도 단순히 타입의 리스트로 나타낸다. 인덱스 `i`의 타입은 셀 `i`에 저장될 값에
기대하는 타입이다.
-/

abbrev StoreTy := List Ty

open scoped MyGetElem
instance : MyGetElem StoreTy Nat Ty where
  getElem δ n := δ.getD n <{Unit}>

@[simp]
theorem StoreTy_get_succ_tl (hd : Ty) (tl : StoreTy) (n : Nat) :
  (hd :: tl)[n + 1] = tl[n] := by rfl

@[simp]
theorem StoreTy_get_zero_hd (hd : Ty) (tl : StoreTy) :
  (hd :: tl)[0] = hd := by rfl

/-!
저장소에서와 같이 `δ[n]`은 인덱스 `n`의 타입을 가져오고 기본값은 `Unit`이다. 함수 `store_Tlookup`은 같은 연산의
다른 이름이다.
-/

def store_Tlookup (n : Nat) (st : StoreTy) : Ty := st.getD n .unit

example (δ : StoreTy) (n : Nat) : store_Tlookup n δ = δ[n] := rfl

/-!
어떤 항 `t`를 축약할 저장소 `ρ`를 기술하는 저장소 타이핑 `δ`가 주어졌다고 하자. `ρ`를 직접 살펴보지 않고도 `δ`로
`t`의 결과 타입을 계산할 수 있다. 예를 들어 `δ`가 `Unit, Unit→Unit`이면 `!(loc 1)`의 타입이 `Unit→Unit`임을
바로 알 수 있다. 일반적으로 위치의 타이핑 규칙을 저장소 타이핑으로 다시 쓰면 다음과 같다.

```text
     l < δ.length
-----------------------
Γ; δ ⊢ loc l : Ref δ[l]
```

즉 `l`이 유효한 위치이면 `δ`에서 `l`을 조회하는 것만으로 타입을 구할 수 있다. 타이핑은 여전히 4항 관계지만 이제
구체적인 저장소 대신 저장소 *타이핑*을 받는다. 나머지 타이핑 규칙에도 같은 방식으로 저장소 타이핑을 추가한다.

### 타이핑 관계

이제 참조를 갖춘 STLC의 타이핑 관계를 형식화할 수 있다. 자연수와 `Unit`이 있는 기본 STLC에 추가할 규칙을 다시
적으면 다음과 같다.

```text
     l < δ.length
-----------------------  (loc)
Γ; δ ⊢ loc l : Ref δ[l]

    Γ; δ ⊢ t₁ : τ₁
----------------------   (ref)
Γ; δ ⊢ ref t₁ : Ref τ₁

  Γ; δ ⊢ t₁ : Ref τ₁
  ------------------     (deref)
  Γ; δ ⊢ !t₁ : τ₁

  Γ; δ ⊢ t₁ : Ref τ₂
    Γ; δ ⊢ t₂ : τ₂
----------------------   (assign)
Γ; δ ⊢ t₁ := t₂ : Unit
```
-/

inductive HasType (δ : StoreTy) : Context → Tm → Ty → Prop where
  -- 순수 STLC
  | var {Γ : Context} {x : String} {τ₁ : Ty}
      (h : Γ[x] = some τ₁) :
      <{ Γ / δ ⊢ ~(Tm.var x) ⦂ τ₁ }>
  | abs {Γ : Context} {x : String} {τ₁ τ₂ : Ty} {t₁ : Tm}
      (h : <{ x ↦ τ₂ ; Γ / δ ⊢ t₁ ⦂ τ₁ }>) :
      <{ Γ / δ ⊢ λ x : τ₂ . t₁ ⦂ τ₂ → τ₁ }>
  | app {Γ : Context} {τ₁ τ₂ : Ty} {t₁ t₂ : Tm}
      (h₁ : <{ Γ / δ ⊢ t₁ ⦂ τ₂ → τ₁ }>)
      (h₂ : <{ Γ / δ ⊢ t₂ ⦂ τ₂ }>) :
      <{ Γ / δ ⊢ t₁ t₂ ⦂ τ₁ }>
  -- 수
  | const {Γ : Context} {n : Nat} :
      <{ Γ / δ ⊢ ~(Tm.const n) ⦂ Nat }>
  | succ {Γ : Context} {t₁ : Tm}
      (h : <{ Γ / δ ⊢ t₁ ⦂ Nat }>) :
      <{ Γ / δ ⊢ succ t₁ ⦂ Nat }>
  | pred {Γ : Context} {t₁ : Tm}
      (h : <{ Γ / δ ⊢ t₁ ⦂ Nat }>) :
      <{ Γ / δ ⊢ pred t₁ ⦂ Nat }>
  | mult {Γ : Context} {t₁ t₂ : Tm}
      (h₁ : <{ Γ / δ ⊢ t₁ ⦂ Nat }>)
      (h₂ : <{ Γ / δ ⊢ t₂ ⦂ Nat }>) :
      <{ Γ / δ ⊢ t₁ * t₂ ⦂ Nat }>
  | ite0 {Γ : Context} {t₁ t₂ t₃ : Tm} {τ : Ty}
      (h₁ : <{ Γ / δ ⊢ t₁ ⦂ Nat }>)
      (h₂ : <{ Γ / δ ⊢ t₂ ⦂ τ }>)
      (h₃ : <{ Γ / δ ⊢ t₃ ⦂ τ }>) :
      <{ Γ / δ ⊢ if0 t₁ then t₂ else t₃ ⦂ τ }>
  -- 유닛 값
  | unit {Γ : Context} :
      <{ Γ / δ ⊢ unit ⦂ Unit }>
  -- 참조
  | loc_ {Γ : Context} {l : Nat}
      (h : l < δ.length) :
      <{ Γ / δ ⊢ ~(Tm.loc l) ⦂ Ref ~(δ[l]) }>
  | ref_ {Γ : Context} {t₁ : Tm} {τ₁ : Ty}
      (h : <{ Γ / δ ⊢ t₁ ⦂ τ₁ }>) :
      <{ Γ / δ ⊢ ref t₁ ⦂ Ref τ₁ }>
  | deref {Γ : Context} {t₁ : Tm} {τ₁ : Ty}
      (h : <{ Γ / δ ⊢ t₁ ⦂ Ref τ₁ }>) :
      <{ Γ / δ ⊢ !t₁ ⦂ τ₁ }>
  | assign {Γ : Context} {t₁ t₂ : Tm} {τ₂ : Ty}
      (h₁ : <{ Γ / δ ⊢ t₁ ⦂ Ref τ₂ }>)
      (h₂ : <{ Γ / δ ⊢ t₂ ⦂ τ₂ }>) :
      <{ Γ / δ ⊢ t₁ := t₂ ⦂ Unit }>

attribute [StlcRefTyping] HasType.var HasType.abs HasType.app
    HasType.const HasType.succ HasType.pred HasType.mult
    HasType.ite0 HasType.unit
    HasType.loc_ HasType.ref_ HasType.deref HasType.assign

/-!
다음 블록은 표기법 구현이므로 세부 내용은 건너뛰어도 된다.
-/

open Lean PrettyPrinter StlcCommon.Delab in
@[app_unexpander HasType]
def HasType.unexpand : Unexpander
  | `($_ $δ $Γ $t $T) => do
      let Γ' ← unexpandCtx Γ
      `(<{ $Γ':stlcCtx / $δ ⊢ $(getTm t):stlcTm ⦂ $(getTy T):stlcTy }>)
  | _ => throw ()

/-!
물론 축약에 쓰는 실제 저장소가 타입 검사에서 가정한 저장소 타이핑을 따를 때만 이 규칙들이 축약 결과를 정확히
예측한다. 이는 기본 STLC에서 자유 변수를 다룰 때와 정확히 대응한다. 치환 보조정리에 따르면 `Γ / δ ⊢ t ⦂ τ`일 때
`t`의 자유 변수를 `Γ`가 지정한 타입의 값으로 바꿔 타입이 `τ`인 닫힌 항을 얻을 수 있다. 타입 보존 정리에 따라 그
항이 최종 결과를 낸다면 그 결과의 타입도 `τ`다. 저장소와 저장소 타이핑에 대해서도 이와 유사한 직관을 어떻게
형식화하는지 아래에서 살펴본다.

프로그래머가 실제 작성하는 항을 검사할 때는 어느 저장소 타이핑을 쓸지 애써 추측할 필요가 없다. 구체적인 위치는 축약
도중의 항에만 나타나고 프로그래머가 쓰는 언어에는 없다. 따라서 프로그래머의 항은 *빈* 저장소 타이핑에서 검사하면
된다. 축약이 진행되어 새 위치가 생길 때마다 새 셀에 넣는 초깃값의 타입을 보면 저장소 타이핑을 어떻게 확장할지 알 수
있다. 아래의 타입 보존 정리가 이 직관을 형식화한다.

## 성질

끝으로 참조를 갖춘 STLC에서도 표준적인 타입 안전성 성질이 성립하는지 확인한다. 진행성 정리(‘타입이 올바른 항은
막히지 않는다’)는 기본 STLC에서와 거의 같은 명제와 증명을 쓴다. 새 구문에 해당하는 간단한 경우 몇 개만 추가하면
되므로 먼저 처리하자. 보존 정리는 조금 더 흥미롭고, 명제를 정확히 쓰는 데도 더 손이 간다.

### 타입이 올바른 저장소

축약 관계에는 처음과 끝의 저장소를, 타이핑 관계에는 저장소 타이핑을 추가했으므로 둘을 연결할 방법이 필요하다. `ρ`와
`δ`의 관계를 명시하지 않고 두 관계만으로 진행성을 기술해 보면 다음처럼 잘못된 명제를 얻는다. 그래서 증명은 비워
두었다. `sf_expect_failure_in`은 안에 든 명령을 Lean이 거부하는지 확인한다.
-/

sf_expect_failure_in
  theorem progress_wrong (δ : StoreTy) (t : Tm) (τ : Ty) (ρ : Store)
      (hTy : <{ ∅ / δ ⊢ t ⦂ τ }>) :
      (t.IsValue ∨ ∃ t' ρ', t / ρ ⟶ t' / ρ') := by

/-!
문제는 `hTy`가 실제 축약에 쓰는 저장소 `ρ`에 관해서는 아무것도 보장하지 않는다는 점이다. 예를 들어 `δ`가
`[Nat]`이면 `!(loc 0)`은 타입 `Nat`을 갖지만 `ρ`가 비어 있으면 위치 `0`은 존재하지 않는다. 이때 `!(loc 0)`은
값도 아니고, `derefLoc` 규칙의 전제 `0 < ρ.length`도 성립하지 않아 막힌다. 이 반례에서 알 수 있듯이 위 명제는
증명을 못 한 정도가 아니라 거짓이다.
-/

example : ¬ ∀ (δ : StoreTy) (t : Tm) (τ : Ty) (ρ : Store),
    <{ ∅ / δ ⊢ t ⦂ τ }> → t.IsValue ∨ ∃ t' ρ', t / ρ ⟶ t' / ρ' := by
  intro h
  have hTy : <{ ∅ / [<{Nat}>] ⊢ !(loc 0) ⦂ Nat }> := .deref (.loc_ (l := 0) (by decide))
  rcases h _ _ _ [] hTy with hv | ⟨t', ρ', hs⟩
  · cases hv
  · cases hs with
    | derefLoc hl => cases hl
    | deref hs => cases hs

/-!
이를 배제하려면 `ρ`가 실제로 `δ`의 가정을 만족해야 한다. `ρ`와 `δ`의 길이가 같고, `ρ`의 각 위치 `l`에 있는 항이
`δ`의 위치 `l`에 지정된 타입을 가지면 저장소 `ρ`는 저장소 타이핑 `δ`에 대해 *타입이 올바르다*고 한다. 위치에
저장되는 것은 닫힌 항뿐이므로(왜일까?) 빈 문맥에서 타입을 검사하면 충분하다. 이를 형식화한 정의가
`StoreWellTyped`다.
-/

def StoreWellTyped (δ:StoreTy) (ρ:Store) :=
  δ.length = ρ.length ∧
  (∀ (l : Nat), l < ρ.length → <{ ∅ / δ ⊢ ~(ρ[l]) ⦂ ~(δ[l]) }>)

/-!
`StoreWellTyped δ ρ`를 `δ ⊢ ρ`라고 쓴다.
-/

scoped notation:40 δ:41 " ⊢ " ρ:41 => StoreWellTyped δ ρ

/-!
직관적으로 저장소 `ρ`의 모든 값이 저장소 타이핑 `δ`가 지정한 타입을 가지면 둘은 일치한다. 주의할 점은 저장된 값의
타입을 판단할 때 타이핑 관계에 똑같은 저장소 타이핑을 준다는 것이다. 덕분에 앞에서 본 순환 저장소에도 타입을 부여할
수 있다.
-/

example : [<{ Nat → Nat }>, <{ Nat → Nat }>] ⊢
    [<{ λX:Nat. (!(loc 1)) X }>, <{ λX:Nat. (!(loc 0)) X }>] := by
  refine ⟨rfl, fun l hl => ?_⟩
  match l, hl with
  | 0, _ => exact .abs (.app (.deref (.loc_ (l := 1) (by decide))) (.var rfl))
  | 1, _ => exact .abs (.app (.deref (.loc_ (l := 0) (by decide))) (.var rfl))

/-!
### 연습문제: 별 3개, 표준 (store_not_unique)

한 저장소 `ρ`와 서로 다른 두 저장소 타이핑 `δ₁`, `δ₂`를 찾아 `δ₁ ⊢ ρ`와 `δ₂ ⊢ ρ`가 모두 성립하게 할 수 있는가?
-/

theorem store_not_unique:
  exists ρ, exists δ₁, exists δ₂,
    δ₁ ⊢ ρ ∧ δ₂ ⊢ ρ ∧ δ₁ ≠ δ₂ := by
  sorry

/-!
### 진행성

진행성 증명은 STLC의 증명과 매우 비슷하며 새 구문을 위한 경우만 몇 개 추가된다. `hStoreTy`는 `deref`와 `assign`
경우에 쓰인다.
-/

theorem progress (δ : StoreTy) (t : Tm) (τ : Ty) (ρ : Store)
  (hTy : <{ ∅ / δ ⊢ t ⦂ τ }>)
  (hStoreTy : δ ⊢ ρ) :
  (t.IsValue ∨ ∃ t' ρ', t / ρ ⟶ t' / ρ') := by
    have ⟨hLen, _⟩ := hStoreTy
    generalize heq : (∅ : Context) = Γ at hTy
    induction hTy with (subst_vars; first
      | contradiction
      -- `t`가 값임이 자명한 경우를 해결한다.
      | try (left; constructor; done))
    | app h₁ _ ih₁ ih₂ =>
      right; cases ih₁ (by rfl) with
      -- t₁이 값인 경우
      | inl hv₁ =>
        cases ih₂ (by rfl) with
        -- t₂가 값인 경우
        | inl hv₂ =>
          cases hv₁ <;> try contradiction
          apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
        -- t₂가 한 단계 축약된다.
        | inr hs₂ =>
          have ⟨t₂', ρ', hs₂⟩ := hs₂
          apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
      -- t₁이 한 단계 축약된다.
      | inr hs₁ =>
        have ⟨t₁', ρ', hs₁⟩ := hs₁
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
    | succ h ih
    | pred h ih =>
      -- 두 경우는 같은 방식으로 처리한다.
      right; cases ih (by rfl) with
      -- t₁이 값인 경우
      | inl hv =>
        cases hv <;> try contradiction
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
      -- t₁이 한 단계 축약된다.
      | inr hs =>
        have ⟨t₁', ρ', hs⟩ := hs
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
    | mult h₁ h₂ ih₁ ih₂ =>
      right; cases ih₁ (by rfl) with
      -- t₁이 값인 경우
      | inl hv₁ =>
        cases ih₂ (by rfl) with
        -- t₂가 값인 경우
        | inl hv₂ =>
          cases hv₁ <;> try contradiction
          cases hv₂ <;> try contradiction
          apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
        -- t₂가 한 단계 축약된다.
        | inr hs₂ =>
          have ⟨t₂', ρ', hs₂⟩ := hs₂
          apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
      -- t₁이 한 단계 축약된다.
      | inr hs₁ =>
        have ⟨t₁', ρ', hs₁⟩ := hs₁
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
    | ite0 h₁ _ _ ih₁ _ _ =>
      right; cases ih₁ (by rfl) with
      -- t₁이 값인 경우
      | inl hv₁ =>
        cases hv₁ with (try contradiction)
        | nat n =>
          cases n <;> (apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval)
      -- t₁이 한 단계 축약된다.
      | inr hs₁ =>
        have ⟨t₁', ρ', hs₁⟩ := hs₁
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
    | ref_ _ ih =>
      right; cases ih (by rfl) with
      -- t₁이 값인 경우
      | inl hv =>
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
      -- t₁이 한 단계 축약된다.
      | inr hs =>
        have ⟨t₁', ρ', hs⟩ := hs
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
    | deref h ih =>
      right; cases ih (by rfl) with
      -- t₁은 값이고 타이핑에서 `l < δ.length`를 얻는다. `hLen`으로 `l < ρ.length`를 얻으므로 `ρ[l]`이
      -- 실제로 정의되며 그 값으로 한 단계 축약할 수 있다.
      | inl hv =>
        cases hv with (inversion h)
        | loc_ l => exists ρ[l], ρ; apply Step.derefLoc; lia
      -- t₁이 한 단계 축약된다.
      | inr hs =>
        have ⟨t₁', ρ', hs⟩ := hs
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
    | @assign _ _ t₂ _ h₁ _ ih₁ ih₂ =>
      right; cases ih₁ (by rfl) with
      -- t₁이 값인 경우
      | inl hv₁ =>
        cases ih₂ (by rfl) with
        -- t₂가 값인 경우
        | inl hv₂ =>
          -- `deref`에서와 같이 `hLen`으로 `l < δ.length`에서 `l < ρ.length`를 얻으므로 `ρ.set l t₂`가 잘
          -- 정의된다.
          cases hv₁ with (inversion h₁)
          | loc_ l => exists <{ unit }>, ρ.set l t₂; apply Step.assign hv₂; lia
        -- t₂가 한 단계 축약된다.
        | inr hs₂ =>
          have ⟨_, _, _⟩ := hs₂
          apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
      -- t₁이 한 단계 축약된다.
      | inr hs₁ =>
        have ⟨t₁', ρ', hs₁⟩ := hs₁
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval

/-!
증명이 꽤 길고 비슷한 경우가 많다. 자동화를 적절히 사용하면 훨씬 짧아진다.
-/

theorem progress_shorter (δ : StoreTy) (t : Tm) (τ : Ty) (ρ : Store)
  (hTy : <{ ∅ / δ ⊢ t ⦂ τ }>)
  (hStoreTy : δ ⊢ ρ) :
  (t.IsValue ∨ ∃ t' ρ', t / ρ ⟶ t' / ρ') := by
    have ⟨hLen, _⟩ := hStoreTy
    generalize heq : (∅ : Context) = Γ at hTy
    induction hTy with (
      subst_vars; first
      | contradiction
      -- `t`가 값임이 자명한 경우를 해결한다.
      | (left; constructor; done)
      -- 그렇지 않으면 `t`가 한 단계 축약된다.
      | (right
         -- 귀납 가설을 적용하고 싶지만 자동화 안에서 그 이름을 쓸 수 없다. 원하는 결론을 다시 쓰고
         -- `solve_by_elim`이 이름 없는 `ih`를 이용한 증명을 찾게 한다.
         (obtain hv | ⟨t', ρ', hs⟩ : Tm.IsValue _ ∨ ∃ t' ρ', _ / ρ ⟶ t' / ρ' := by
           solve_by_elim) <;>
         -- `t`의 타입으로 가능한 값이 하나로 정해지는 간단한 경우를 처리한다.
         try
           (try (cases hv <;> try contradiction)) <;>
           (apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval)))
    | app h₁ _ _ ih₂ =>
      cases hv <;> inversion h₁
      obtain hv₂ | ⟨t₂', ρ', hs₂⟩ := ih₂ (by rfl) <;>
      (apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval)
    | mult h₁ h₂ _ ih₂ =>
      cases hv <;> try contradiction
      cases ih₂ (by rfl) with
      | inl hv₂ =>
        cases hv₂ <;> try contradiction
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
      | inr hs₂ =>
        have ⟨t₂', ρ', hs₂⟩ := hs₂
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
    | ite0 h₁ =>
      cases hv with (inversion h₁)
      | nat n =>
        cases n <;>
        (apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval)
    | deref h =>
      cases hv <;> inversion h
      apply Exists.intro; apply Exists.intro; apply Step.derefLoc; lia
    | assign h₁ _ _ ih₂ =>
      cases hv <;> inversion h₁
      cases ih₂ (by rfl) with
      | inl hv₂ =>
        apply Exists.intro; apply Exists.intro; apply Step.assign hv₂; lia
      | inr hs₂ =>
        have ⟨t₂', ρ', hs₂⟩ := hs₂
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval

/-!
### 저장소 타이핑의 확장

진행성을 증명했으니 보존을 살펴보자. 방금 정의한 `StoreWellTyped` 관계를 사용해 명제를 처음에는 다음처럼 써 볼 수
있다. 이 명제도 아직 틀렸으므로 이번에도 증명을 비워 두고 Lean이 거부하는지만 확인한다.
-/

sf_expect_failure_in
  theorem preservation_wrong (δ : StoreTy) (τ : Ty) (t t' : Tm) (ρ ρ' : Store) :
    <{ ∅ / δ ⊢ t ⦂ τ }> →
    t / ρ ⟶ t' / ρ' →
    δ ⊢ ρ →
    <{ ∅ / δ ⊢ t' ⦂ τ }> := by

/-!
할당 규칙 `refValue`를 제외한 모든 축약 규칙에서는 이 명제가 성립한다. 할당 후의 저장소는 정의역이 더 넓어서 결론이
깨진다. `ρ'`에 새 위치 `l`에 대한 바인딩이 있으면 `l`은 `δ`의 정의역에 없으므로 `l`을 반드시 포함하는 `t'`에는
`δ` 아래에서 타입을 부여할 수 없다.

예를 들어 빈 문맥과 빈 저장소 타이핑에서 항 `ref 5`에 타입을 부여할 수 있지만, 이를 한 단계 축약한 `loc 0`에는 빈
저장소 타이핑에서 타입을 부여할 수 없다. 따라서 위 명제(아래의 `preservation_lesswrong`)는 거짓이다. `δ`와 처음
저장소의 관계를 아예 언급하지 않는 더 단순한 명제 `preservation_wrong`도 마찬가지다.
-/

def preservation_wrong : Prop :=
  ∀ δ a t st u st', HasType δ ∅ t a → Step (t,st) (u,st') → HasType δ ∅ u a

def preservation_lesswrong : Prop :=
  ∀ δ a t st u st', HasType δ ∅ t a → Step (t,st) (u,st') →
    StoreWellTyped δ st → HasType δ ∅ u a

theorem not_preservation_lesswrong : ¬ preservation_lesswrong := by
  intro h
  have hTy : <{ ∅ / [] ⊢ ref 5 ⦂ Ref Nat }> := .ref_ .const
  have hStoreTy : ([] : StoreTy) ⊢ ([] : Store) := ⟨rfl, fun l hl => by cases hl⟩
  -- `h`에 따르면 빈 저장소 타이핑에서 `loc 0`에 타입을 부여할 수 있어야 한다.
  cases h _ _ _ _ _ _ hTy (.refValue (.nat 5)) hStoreTy

theorem not_preservation_wrong : ¬ preservation_wrong := fun h =>
  not_preservation_lesswrong fun δ a t st u st' hTy hStep _ =>
    h δ a t st u st' hTy hStep

/-!
축약 도중 저장소가 커질 수 있으므로 저장소 *타이핑*도 함께 커질 수 있어야 한다. 이를 위해 다음과 같이 정의한다.
저장소 타입 `δ'`이 `δ` 끝에 새 타입 몇 개를 붙인 것이면 `δ'`이 `δ`를 *확장한다*고 한다.
-/

inductive Extends : StoreTy → StoreTy → Prop where
  | nil (δ' : StoreTy) : Extends δ' []
  | cons (τ : Ty) {δ' δ : StoreTy} (h : Extends δ' δ) :
      Extends (τ::δ') (τ::δ)

attribute [StlcRefTyping] Extends.nil Extends.cons

/-!
예를 들어 타입이 `Nat`인 위치 하나를 갖는 저장소 타이핑 `[Nat]`은 빈 저장소 타이핑을 확장한다.

확장된 문맥에 대한 보조정리가 몇 개 필요하다. 먼저 원래 저장소 타이핑에 있던 타입을 확장된 타이핑에서 조회해도
결과는 같다.
-/

theorem extends_lookup {l : Nat} {δ δ' : StoreTy}
  (h₁ : l < δ.length)
  (h₂ : Extends δ' δ) :
  δ'[l] = δ[l] := by

    induction δ generalizing l δ' with
    | nil => simp_all
    | cons hd tl ih =>
      cases δ' with
      | nil => inversion h₂
      | cons hd' tl' =>
        inversion h₂
        cases l with
        | zero => rfl
        | succ l =>
          simp only [StoreTy_get_succ_tl]; apply ih
          · simp_all
          · assumption

/-!
다음으로 `δ'`이 `δ`를 확장하면 `δ'`의 길이는 `δ`의 길이 이상이다.
-/

theorem length_extends {l : Nat} {δ δ' : StoreTy}
  (h₁ : l < δ.length)
  (h₂ : Extends δ' δ) :
  l < δ'.length := by
    induction h₂ generalizing l with
    | nil => simp_all
    | cons τ h ih =>
        simp only [List.length_cons]
        cases l with
        | zero => lia
        | succ l' =>
          apply Nat.succ_lt_succ; apply ih
          simp_all

/-!
마지막으로 `δ ++ δ'`은 `δ`를 확장하고, `Extends`는 반사적이다.
-/

theorem extends_app (δ δ' : StoreTy) : Extends (δ ++ δ') δ := by
  induction δ generalizing δ' <;> apply_rules using StlcRefTyping

theorem extends_refl (δ : StoreTy) : Extends δ δ := by
  induction δ <;> apply_rules using StlcRefTyping

/-!
### 보존성

이제 타입 보존 성질을 정확히 기술할 수 있다.
-/

def preservation_theorem {δ : StoreTy} {t t' : Tm} {τ : Ty} {ρ ρ' : Store} :=
  (hTy : <{ ∅ / δ ⊢ t ⦂ τ }>) →
  (hStoreTy : δ ⊢ ρ) →
  (hEval : t / ρ ⟶ t' / ρ') →
    ∃ δ', Extends δ' δ ∧ (<{ ∅ / δ' ⊢ t' ⦂ τ }>) ∧ (δ' ⊢ ρ')

/-!
보존 정리가 보장하는 것은 `δ`를 확장하는(기존 모든 위치에서 `δ`와 일치하는) *어떤* 저장소 타이핑 `δ'`이 있어 새 항
`t'`의 타입이 `δ'`에 대해 올바르다는 사실이다. 어느 `δ'`인지는 명시하지 않는다. 물론 직관적으로 `δ'`은 `δ`이거나
정확히 `δ ++ [τ₁]`이다. 여기서 `τ₁`은 확장된 저장소 `ρ ++ [v₁]`의 값 `v₁`의 타입이다. 이를 명시해도 정리의
활용도는 그대로인데 명제만 복잡해진다. 위의 약한 정리도 결론이 다음 단계의 가정을 함의하므로 반복해서 적용할 수
있다. 이로써 어떤 축약 *열*을 따라서도 타입이 보존된다는 결론을 얻는다. 이를 진행성과 결합하면 ‘타입이 올바른
프로그램은 잘못된 상태에 빠지지 않는다’는 통상적인 보장을 얻는다.

증명에는 늘 그렇듯 보조정리가 몇 가지 필요하다.

#### 치환 보조정리

먼저 표준 치환 보조정리를 조금 확장해야 한다. STLC의 치환 보조정리를 증명할 때 쓴 약화 보조정리도 그대로 필요하다.
-/

theorem weakening {Γ Γ' : Context} {δ : StoreTy} {t : Tm} {τ: Ty}
    (hi : Γ ⊆ Γ')
    (ht : <{ Γ / δ ⊢ t ⦂ τ }>) :
     <{ Γ' / δ ⊢ t ⦂ τ }> := by
  induction ht generalizing Γ' with (apply_rules [PartialMap.update_subset] using StlcRefTyping)

theorem weakening_empty {Γ : Context} {δ : StoreTy} {t : Tm} {τ: Ty}
    (ht :<{ ∅ / δ ⊢ t ⦂ τ }>) :
    <{ Γ / δ ⊢ t ⦂ τ }> := by
  apply weakening (Γ := ∅)
  · intros x b contra
    contradiction
  · assumption

theorem substitution_preserves_typing (Γ : Context) (δ : StoreTy) (x : String)
    (τ₁ : Ty) (t v : Tm) (τ : Ty)
    (ht : <{ x ↦ τ₁ ; Γ / δ⊢ t ⦂ τ }>)
    (hv : <{ ∅ / δ ⊢ v ⦂ τ₁ }>) :
    <{ Γ / δ ⊢ [x := v] t ⦂ τ }> := by
  induction t generalizing Γ τ with (
    rw [subst]; try (inversion ht; apply_rules using StlcRefTyping; done))
    | var y =>
        inversion ht with | _ h =>
        by_cases h₁ : x = y
        · subst h₁; simp at h; subst h;
          apply weakening_empty at hv
          simp; assumption
        · rw [PartialMap.update_neq] at h <;> simp_all
          apply_rules using StlcRefTyping
    | abs y _ _ ih =>
        inversion ht with | _ h =>
        by_cases h₁ : x = y
        · simp_all [PartialMap.update_shadow]; apply_rules using StlcRefTyping
        · rw [PartialMap.update_permute] at h
          · simp_all; apply_rules using StlcRefTyping
          · lia

/-!
#### 대입은 저장소 타이핑을 보존한다

다음으로 저장소 셀의 내용을 적절한 타입의 새 값으로 바꿔도 전체 저장소의 타입은 변하지 않음을 보여야 한다.
(`assign` 규칙에 필요하다.)
-/

theorem assign_pres_store_typing {δ : StoreTy} {ρ : Store} {l : Nat} {t : Tm}
  (hLen : l < ρ.length)
  (hStoreTy : δ ⊢ ρ)
  (hTy : <{ ∅ / δ ⊢ t ⦂ ~(δ[l]) }>) :
  δ ⊢ ρ.set l t := by
    have ⟨h₁, h₂⟩ := hStoreTy
    constructor
    · simp_all [List.length_set]
    · intro l' hLen'
      by_cases h₁ : l' = l
      · subst_vars
        rw [Store_get_set_eq] <;> assumption
      · rw [Store_get_set_neq] <;> try assumption
        apply h₂
        simp_all [List.length_set]

/-!
#### 저장소의 약화

끝으로 저장소 타이핑에 새 위치를 추가해도 원래 타입을 부여할 수 있던 항에는 여전히 같은 타입을 부여할 수 있다는
보조정리가 필요하다.
-/

theorem store_weakening {Γ : Context} {δ δ' : StoreTy} {t : Tm} {τ : Ty}
  (hExt : Extends δ' δ)
  (hTy : <{ Γ / δ ⊢ t ⦂ τ }>) :
  <{ Γ / δ' ⊢ t ⦂ τ }> := by
    induction hTy with (try (apply_rules using StlcRefTyping; done))
    | loc_ h =>
        rw [←extends_lookup] <;> try assumption
        apply HasType.loc_
        apply length_extends <;> assumption

/-!
`store_weakening` 보조정리를 적용하면 다음 사실을 증명할 수 있다. 저장소가 어느 저장소 타이핑에 대해 타입이
올바르고 여기에 새 항 `t₁`을 추가하면, `t₁`의 타입 `τ₁`을 추가한 저장소 타이핑에 대해서도 확장된 저장소의 타입이
올바르다.
-/

theorem store_well_typed_app {δ : StoreTy} {ρ : Store} {t₁ : Tm} {τ₁ : Ty}
  (hStoreTy : δ ⊢ ρ)
  (hTy : <{ ∅ / δ ⊢ t₁ ⦂ τ₁ }>) :
  (δ.concat τ₁) ⊢ (ρ.concat t₁) := by
    have ⟨h₁, h₂⟩ := hStoreTy
    simp_all only [List.concat_eq_append]
    constructor
    · simp_all
    · simp_all only [List.length_append, List.length_cons, List.length_nil, Nat.zero_add]
      intro l hl
      inversion hl with
      | refl =>
          apply store_weakening <;> try assumption
          apply extends_app
          simp_all [MyGetElem.getElem]
      | step hl =>
          apply store_weakening <;> try assumption
          · apply extends_app
          · have hl' : l < ρ.length := by lia
            simp_all [MyGetElem.getElem, List.getElem?_append_left]

/-!
#### 보존 증명

필요한 준비를 마쳤으므로 보존 증명 자체는 비교적 간단하다. 진행성 증명의 `deref`와 `assign` 경우에는 위치가
저장소에 *존재한다*는 사실만 필요했다. 보존 증명의 두 경우에는 그 위치의 *내용*이 실제로 `δ`가 지정한 타입이라는
사실도 필요하다.
-/

theorem preservation {δ : StoreTy} {t t' : Tm} {τ : Ty} {ρ ρ' : Store}
  (hTy : <{ ∅ / δ ⊢ t ⦂ τ }>)
  (hStoreTy : δ ⊢ ρ)
  (hEval : t / ρ ⟶ t' / ρ') :
    ∃ δ', Extends δ' δ ∧ (<{ ∅ / δ' ⊢ t' ⦂ τ }>) ∧ (δ' ⊢ ρ') := by

    generalize heq : (∅ : Context) = Γ at hTy
    -- `t`가 한 단계 진행하지 않는 경우의 목표를 해결한다.
    induction hTy generalizing t' with (
      subst_vars; try (inversion hEval; done))
    | app h₁ h₂ ih₁ ih₂ =>
      inversion hEval with
      | appAbs =>
        inversion h₁ with | abs h =>
        exists δ; constructor
        apply extends_refl; constructor
        apply_rules [substitution_preserves_typing, extends_refl]
          using StlcRefTyping
        assumption
      | app₁ hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih₁ hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption
      | app₂ _ hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih₂ hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption
    | succ _ ih =>
      inversion hEval with
      | succNat =>
        exists δ; constructor
        apply extends_refl; constructor
        constructor
        assumption
      | succ hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption
    | pred _ ih =>
      inversion hEval with
      | predConst =>
        exists δ; constructor
        apply extends_refl; constructor
        constructor
        assumption
      | pred hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption
    | mult h₁ h₂ ih₁ ih₂ =>
      inversion hEval with
      | multConst =>
        exists δ; constructor
        apply extends_refl; constructor
        constructor
        assumption
      | mult₁ hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih₁ hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption
      | mult₂ _ hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih₂ hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption
    | ite0 _ h₂ h₃ ih₁ _ _ =>
      inversion hEval with
      | if0Step hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih₁ hs rfl
        exists δ'; constructor
        assumption; constructor
        constructor <;> solve_by_elim [store_weakening] using StlcRefTyping
        assumption
      | if0Zero =>
        exists δ; constructor
        apply extends_refl; constructor <;> assumption
      | if0Nonzero =>
        exists δ; constructor
        apply extends_refl; constructor <;> assumption
    | @ref_ _ _ τ₁ h ih =>
      inversion hEval with
      | refValue =>
        exists δ.concat τ₁; constructor
        · rw [List.concat_eq_append]; apply extends_app
        · constructor
          · have h : <{Ref τ₁}> = <{Ref ~((δ.concat τ₁)[ρ.length])}> := by
              simp_all [StoreWellTyped, MyGetElem.getElem]
            rw [h]
            constructor
            simp [StoreWellTyped] at hStoreTy ⊢; lia
          · apply store_well_typed_app <;> assumption
      | ref_ hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption
    | deref h ih =>
      inversion hEval with
      | derefLoc hl =>
        inversion h
        exists δ; constructor
        apply extends_refl; constructor
        -- `h₂`는 바로 `ρ[l]`이 `δ`가 지정한 타입이라는 사실이다.
        have ⟨h₁, h₂⟩ := hStoreTy
        apply h₂ <;> assumption
        assumption
      | deref hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption
    | assign h₁ h₂ ih₁ ih₂ =>
      inversion hEval with
      | assign _ hl =>
        inversion h₁
        exists δ; constructor
        apply extends_refl; constructor
        constructor
        -- `assign_pres_store_typing`을 쓰려면 새 값의 타입이 `δ[l]`과 일치해야 한다.
        apply assign_pres_store_typing <;> assumption
      | assign₁ hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih₁ hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption
      | assign₂ _ hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih₂ hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption

/-!
이 증명도 꽤 길지만 자동화를 적절히 사용하면 훨씬 짧게 쓸 수 있다.
-/

theorem preservation_shorter {δ : StoreTy} {t t' : Tm} {τ : Ty}
  {ρ ρ' : Store}
  (hTy : <{ ∅ / δ ⊢ t ⦂ τ }>)
  (hStoreTy : δ ⊢ ρ)
  (hEval : t / ρ ⟶ t' / ρ') :
    ∃ δ', Extends δ' δ ∧ (<{ ∅ / δ' ⊢ t' ⦂ τ }>) ∧ (δ' ⊢ ρ') := by

      generalize heq : (∅ : Context) = Γ at hTy
      induction hTy generalizing t' with (
        subst_vars <;>
        -- `t`가 한 단계 진행하지 않는 경우의 목표를 해결한다.
        inversion hEval <;>
        -- 저장소 타이핑이 단순하게 확장되는 합동 규칙의 경우를 처리한다.
        (try
          -- 위의 진행성 증명과 같은 방법으로 이름 없는 `ih`를 사용한다.
          obtain ⟨δ', hExt, hTy', hStoreTy'⟩ :
              ∃ δ', Extends δ' δ ∧ _ ∧ (δ' ⊢ ρ') := by
            solve_by_elim
          exists δ'; constructor
          assumption; constructor
          constructor <;>
            solve_by_elim [store_weakening] using StlcRefTyping
          assumption) <;>
        -- 저장소가 커지지 않는 경우를 처리한다.
        (try
          exists δ; constructor
          apply extends_refl; constructor
          solve_by_elim using StlcRefTyping
          assumption))
    | app h₁ h₂ ih₁ ih₂ =>
      inversion h₁
      exists δ; constructor
      apply extends_refl; constructor
      apply_rules [substitution_preserves_typing] using StlcRefTyping
      assumption
    | @ref_ _ _ τ₁ =>
      exists δ.concat τ₁; constructor
      · rw [List.concat_eq_append]; apply extends_app
      · constructor
        · have h : <{Ref τ₁}> = <{Ref ~((δ.concat τ₁)[ρ.length])}> := by
            simp_all [StoreWellTyped, MyGetElem.getElem]
          rw [h]
          constructor
          simp [StoreWellTyped] at hStoreTy ⊢; lia
        · apply store_well_typed_app <;> assumption
    | deref h =>
      inversion h
      exists δ; constructor
      apply extends_refl; constructor
      have ⟨_, h₂⟩ := hStoreTy; apply h₂; assumption
      assumption
    | assign h₁ =>
      inversion h₁
      exists δ; constructor
      apply extends_refl; constructor
      constructor
      apply assign_pres_store_typing <;> assumption

/-!
짧아진 증명에서는 중요한 네 경우(`app`, `deref`, `assign`, `ref`)만 직접 처리하고 기계적인 경우는 모두 자동으로
해결한다.

### 연습문제: 별 3개, 표준, 선택 (preservation_informal)

`app`, `deref`, `assign`, `ref` 경우를 중심으로 보존 정리의 비형식적 증명을 꼼꼼하게 작성하라.

## 참조와 비종료

STLC의 중요한 성질 가운데 하나는 `Norm` 장에서 다루는 *정규화*다. 즉 타입이 올바른 모든 항을 유한 번 축약해서 값에
도달할 수 있다.

참조를 갖춘 STLC에서는 어떨까? 놀랍게도 참조를 추가하면 정규화 성질을 잃는다. 타입이 올바른데도 정규형에 도달하지
않고 영원히 축약되는 항이 존재한다!

그런 항을 어떻게 구성할까? 자기 자신을 호출하는 함수를 만들면 된다. 먼저 참조 셀에 저장한 다른 함수를 호출하는
함수를 만든다. 그런 다음 그 셀을 통해 자기 자신을 가리키게 하는 것이 묘수다.

```text
(λR : Ref (Unit → Unit).
    R := (λX:Unit. (!R) unit); (!R) unit)
(ref (λX:Unit. unit))
```

먼저 `ref (λX:Unit.unit)`은 `Unit → Unit` 타입의 값을 담은 셀에 대한 참조를 만든다. 그 참조를 함수에 인자로 넘겨
`R`이라는 이름에 묶고, 셀에 함수 `λX:Unit.(!R) unit`을 대입한다. 이 함수는 인자를 무시하고 `R`에 저장된 함수에
`unit`을 인자로 넘겨 호출한다. 그런데 그 함수는 바로 자기 자신이다! `(!R) unit`을 평가해 셀에 저장된 함수를
실행하면 끝없이 반복된다.

발산하는 항을 Lean으로 쓰면 다음과 같다.
-/

namespace RefsAndNontermination

def loop_fun := <{ λX : Unit. (!R) unit }>

def loop :=
  <{ (λR : Ref (Unit → Unit). (( R := (λX : Unit. (!R) unit) );  ( (! R) unit ) ))
     (ref (λX : Unit. unit)) }>

/-!
이 항은 타입이 올바르다.
-/

theorem loop_typeable : ∃ τ, <{ ∅ / [] ⊢ loop ⦂ τ }> := by
  apply Exists.intro
  apply_rules using StlcRefTyping

/-!
항이 발산함을 형식적으로 보이기 위해 우선 한 단계 축약 관계의 `StepClosure`를 정의하고 `⟶+`라고 쓴다. 이는
지금까지 `⟶*`라고 쓴 반사적 단계 폐포와 비슷하지만 반사성을 요구하지 않는다. `t ⟶+ t'`은 `t`가 *한 번 이상*
축약되어 `t'`에 도달한다는 뜻이다.
-/

inductive StepClosure {X:Type} (R: Relation X) : X → X → Prop where
  | one {x y : X} (h₁ : R x y) : StepClosure R x y
  | step {x y z : X} (h₁ : R x y) (h₂ : StepClosure R y z) : StepClosure R x z

scoped notation:40
  t:71 " / " ρ:41 " ⟶+ " t':71 " / " ρ':41 =>
  StepClosure Step (t, ρ) (t', ρ')

/-!
이제 식 `loop`가 축약되면 식 `!(loc 0) unit`과 크기가 1인 저장소 `[R:=(loc 0)] loop_fun`을 얻음을 보일 수
있다.

편의를 위해 `normalize` 전술을 변형한 `reduce`를 도입한다. `normalize`처럼 한 단계씩 축약하면서 단계마다
`Multi.refl`로 목표를 해결해 본다. 여기에 `Nat.le.refl`과 `Nat.le.step`도 사용하므로, `normalize`가 막히는
`derefLoc`와 `assign` 규칙의 전제 `l < ρ.length`까지 증명할 수 있다.

물론 여기서 핵심은 `loop`가 정규화되지 않는다는 점이다. 그러므로 목표에는 `loop`가 실제로 도달하는 항을 적어야
한다. `unit`처럼 결코 도달하지 않는 항을 적으면 `reduce`는 시간 제한에 걸려 Lean이 중단할 때까지 같은 고리를 계속
돈다.
-/

syntax "reduce" " using " ident,+ : tactic

macro_rules
  | `(tactic| reduce using $xs,*) =>
    `(tactic|
      repeat
        (apply Multi.step
         · solve_by_elim (maxDepth := 15) (constructor := false) [Nat.le.refl, Nat.le.step] using $xs,*
         try apply Multi.refl))

/-!
다음으로 `reduce`를 사용해 빈 저장소 `[]`에서 시작한 `loop`가 `!(loc 0) unit`으로 축약됨을 보인다.
-/

theorem loop_steps_to_loop_fun :
  loop / [] ⟶*  <{ (! (loc 0)) unit }> / [<{ [R := loc 0] loop_fun }>] := by
    reduce using StlcRefEval

/-!
마지막으로 이 식을 두 단계 축약하면 자기 자신이 된다는 것을 보인다!
-/

theorem loop_fun_step_self :
  <{ (! (loc 0)) unit }> / [<{ [R := loc 0] loop_fun }>] ⟶+
  <{ (! (loc 0)) unit }> / [<{ [R := loc 0] loop_fun }>] := by
    apply StepClosure.step; solve_by_elim using StlcRefEval
    apply StepClosure.one; solve_by_elim using StlcRefEval

/-!
### 연습문제: 별 4개, 표준 (factorial_ref)

위의 아이디어를 사용해 참조가 있는 STLC에서 팩토리얼 함수를 구현하라. (실제로 팩토리얼을 계산한다는 사실을
형식적으로 증명할 필요는 없다. 아래 예제를 완성해 인자 `4`를 주었을 때 결과가 올바른지만 확인하라.)
-/

def factorial : Tm :=
  sorry

theorem factorial_type : <{ ∅ / [] ⊢ factorial ⦂ (Nat → Nat) }> := by
  sorry

/-!
정의가 올바르면 아래 예제를 완성할 수 있다. `apply Exists.intro`로 최종 저장소를 나중에 정하도록 남겨 두면,
나머지 증명은 `reduce` 전술이 자동으로 해결해야 한다.
-/

theorem factorial_4 : ∃ (ρ : Store), <{ factorial 4 }> / [] ⟶* .const 24 / ρ := by
  sorry

end RefsAndNontermination

/-!
## 참조와 서브타이핑

객체 지향 언어에서 흔히 쓰는 서브타이핑을 갖춘 타입 시스템에서는 참조를 어떻게 다룰까? 이 절에서는 비형식적으로
답한다. 이 장의 Lean 코드에는 서브타이핑, `⊤`, 읽기 전용 참조가 없다.

### 서브타이핑 복습

지금까지 타입 `τ`의 문법에는 `Nat`, `Unit`, 화살표 타입, 참조 타입이 있었다. 여기에 서브타입 관계의 최대 원소인
기본 타입 `⊤`를 추가한다.

```text
τ ::= ...    (other forms unchanged)
    | ⊤
```

Subtyping 장의 포섭 규칙을 떠올려 보자. 이 규칙에 따르면 항을 그 항에 대해 유도한 타입의 상위 타입으로도 사용할 수
있다.

```text
Γ ⊢ t₁ ⦂ τ₁
 τ₁ <: τ₂
-----------  (sub)
Γ ⊢ t₁ ⦂ τ₂
```

이들 타입 `τ`에 대한 서브타이핑 규칙도 떠올려 보자. 반사성과 추이성, `⊤`에 대한 규칙, 그리고 인자 타입에는 반변이고
결과 타입에는 공변인 화살표 타입 규칙이 있다.

```text
      σ <: υ
      υ <: τ
      ------        (trans)
      σ <: τ

      ------        (refl)
      τ <: τ

      ------        (⊤)
      σ <: ⊤

     τ₁ <: σ₁
     σ₂ <: τ₂
------------------  (arrow)
σ₁ → σ₂ <: τ₁ → τ₂
```

### 참조 타입의 서브타이핑

`Ref τ`의 서브타이핑 규칙은 어때야 할까? 먼저 `Ref`를 공변으로 다루는 방법을 생각할 수 있다.

```text
    τ <: τ'
---------------  (ref_co_wrong)
Ref τ <: Ref τ'
```

즉 내용의 타입 사이에 서브타입 관계가 있으면 참조 타입 사이에도 같은 관계가 있다는 규칙이다. 직관적으로 보이지만
건전하지 않다. 이유를 알아보려면 타입이 `Ref ⊤ → ⊤ → Unit`인 다음 함수를 보자.

```text
λx:Ref ⊤. λy:⊤. x := y
```

이 함수를 사용하는 프로그램을 생각해 보자.

```text
let f:Ref ⊤ → ⊤ → Unit = λx:Ref ⊤. λy:⊤. x := y in
let x:Ref (Unit → Unit) = ref (λx:Unit. x) in
f x 1
```

이 프로그램은 타입 검사를 통과한다. `ref (λx:Unit. x)`의 타입은 `Ref (Unit → Unit)`이고, `ref_co_wrong` 규칙에
따라 이를 `Ref ⊤`의 서브타입으로 취급할 수 있으므로 `f x` 호출의 타입이 올바르다. 프로그램은 안전하게 유닛 값을
내지만, 함수로 초기화한 참조에 수를 대입한다는 점이 수상하다. 실제로 문제가 생길 수 있을까? 프로그램을 조금 확장해
보면 그렇다는 것을 알 수 있다.

```text
let f:Ref ⊤ → ⊤ → Unit = λx:Ref ⊤. λy:⊤. x := y in
let x:Ref (Unit → Unit) = ref (λx:Unit. x) in
f x 1;
(!x) unit
```

이 프로그램도 타입 검사를 통과한다. 변수 `x`의 타입이 `Ref (Unit → Unit)`이므로 `!x`는 `Unit`을 받는 함수다.
따라서 `(!x) unit`의 타입도 올바르고 프로그램 전체의 타입은 `Unit`이다. 하지만 평가하면 막힌다. 바로 앞줄의 대입
때문에 `x`가 가리키는 위치에 함수 대신 수 `1`이 들어 있기 때문이다!

무엇이 잘못되었을까?

`(ref_co_wrong)` 규칙은 위치를 *읽는* 문맥에서만 건전하다고 생각하면 이해하기 쉽다. `Ref ⊤`를 기대하는 곳에서
타입이 `Ref Nat`인 위치를 역참조하는 것은 안전하다. 역참조 결과인 `Nat`은 서브타이핑에 따라 `⊤`가 필요한 어디서나
쓸 수 있기 때문이다. 그런데 예제에서는 위치에 *쓰는* 문맥에서 이 규칙을 적용했다. 이렇게 대입하면 타이핑 유도의 다른
곳에서 같은 위치의 타입에 대해 세운 가정이 깨질 수 있다. 유도의 한 지점(`f x 1` 호출)에서는 위치의 타입을
`Ref Nat <: Ref ⊤`로 취급하고, 다른 지점에서는 `Ref (Unit → Unit) <: Ref ⊤`로 취급한다. `f`가 자신의 가정에
따라 그 위치에 값을 쓰는 순간 다른 지점의 가정이 깨진다.

이 문제를 해결하려면 참조 타입에 *무공변성*을 적용하도록 서브타이핑 규칙을 바꾼다.

```text
    τ₁ = τ₂
----------------  (ref)
Ref τ₁ <: Ref τ₂
```

### 읽기 전용 참조

이 규칙은 앞에서 문제가 된 프로그램을 걸러 내지만, `(λx:Ref ⊤. !x) (ref 1)`처럼 안전한 프로그램도 받아들이지
않는다. `Ref Nat`이 `Ref ⊤`의 서브타입이 아니기 때문이다. 이때 `RefRO τ`라는 *읽기 전용* 참조 타입을 따로
도입하면 안전한 프로그램 중 일부를 다시 표현할 수 있다.

참조의 목적은 값을 바꾸는 것인데 쓸 수 없는 참조를 왜 만들까? 참조를 읽기만 하는 코드에서는 공변 서브타이핑에 따른
다형성을 활용하면서, 다른 문맥에서는 여전히 같은 참조에 쓸 수 있기 때문이다. C에서 함수 매개변수에 `const T*`
타입을 주거나 Rust에서 `&T` 타입을 주는 것과 같은 생각이다. 호출된 함수에서는 데이터를 읽을 수만 있지만 호출이
끝나면 호출자는 객체를 다시 온전히 사용할 수 있다.

읽기 전용 참조를 지원하려면 세 군데를 바꿔야 한다.

첫째, `!t`의 타이핑 규칙을 바꿔 `t`의 타입으로 `Ref τ` 대신 `RefRO τ`를 요구한다. 다른 참조 타이핑 규칙은 그대로
둔다.

```text
Γ ⊢ t₁ ⦂ RefRO τ₁
-----------------  (derefRO)
Γ ⊢ !t₁ ⦂ τ₁
```

둘째, 모든 참조가 읽기 전용 참조이기도 하다는 서브타이핑 규칙을 추가한다.

```text
----------------  (refRO_of_ref)
Ref τ <: RefRO τ
```

셋째, 읽기 전용 참조는 읽을 때만 쓰므로 `RefRO`를 공변으로 만드는 서브타이핑 규칙을 추가한다.

```text
      τ₁ <: τ₂
--------------------  (refRO)
RefRO τ₁ <: RefRO τ₂
```

이제 앞서 본 안전한 프로그램이 타입 검사를 통과한다. `Ref ⊤` 대신 `RefRO ⊤`를 통해 읽기 때문이다.

```text
-- (λx:Ref ⊤. !x) (ref 1) TYPE INCORRECT
(λx:RefRO ⊤. !x) (ref 1) -- Ok!
```

인자 `ref 1`의 타입은 `Ref Nat`이다. `refRO_of_ref`에서 `Ref Nat <: RefRO Nat`을 얻고 `refRO`와 추이성을
사용해 `RefRO Nat <: RefRO ⊤`를 얻으므로 포섭을 통해 함수 적용이 타입 검사를 통과한다. 본문 `!x`의 타입은 새
`derefRO` 규칙으로 확인한다.

더 현실적인 예로 앞서 설명한 방식을 살펴보자. Subtyping 장의 `Person`과 `Student` 레코드를 다시 사용하며
`Student <: Person`이 성립한다.

```text
let bob: Ref Student = ... in
let age: RefRO Person → Nat = λp:RefRO Person. (!p).age in
let x:Nat = age bob in
bob.gpa := 2
```

`age bob`이 타입 검사를 통과하는 이유는 이 적용에 필요한 `bob : RefRO Person`을 포섭으로 보일 수 있기 때문이다.
서브타이핑 규칙 `refRO_of_ref`를 쓰면 `Ref Student <: RefRO Student`이고, `Student <: Person`이므로
`refRO`에 따라 `RefRO Student <: RefRO Person`이다. 추이성으로 `Ref Student <: RefRO Person`을 얻는다.
중요한 점은 적용 이후 `bob`의 타입이 그대로라는 것이다. 여전히 `Ref Student`이므로 `bob`의 `gpa`에 대입할 수
있다. 타입이 `RefRO Person`이었다면 불가능했을 일이다.

### 연습문제: 별 2개, 표준, 선택 (refro_soundness_informal)

`RefRO`를 추가한 확장이 왜 건전한지 비형식적으로 논증하라. `Progress`에 필요하고 `Preservation`이 보존해야 할
저장소 타이핑의 불변식은 무엇인가?

### 연습문제: 별 3개, 표준, 선택 (refwo_design)

쌍대 개념으로, 대입은 허용하되 역참조는 허용하지 않는 *쓰기 전용* 참조 타입 `RefWO τ`를 추가한다고 하자.

  1. `RefWO` 자체의 서브타이핑 규칙은 어떻게 써야 하는가?
  2. `Ref`와 `RefWO`의 관계를 나타내는 서브타이핑 규칙은 무엇이고 대입의 타이핑 규칙은 어떻게 바꿔야 하는가?
  3. 새 규칙을 사용하면 타입 검사를 통과하지만 이 규칙들 없이는 통과하지 못하는 프로그램을 하나 제시하라.
  4. 새 규칙들이 왜 건전한지 비형식적으로 논증하라.

### 역사적 배경

가변 위치의 서브타이핑 문제에는 흥미로운 역사가 있다. 객체 지향 언어 Eiffel의 초기 버전에는 참조에 대해 잘못된 공변
서브타이핑 규칙이 있었다. 다른 서브타이핑 오류도 있었는데, Cook(1989)을 참고하라.

Java는 참조 타입의 배열에 다음과 같이 이 건전하지 않은 규칙을 적용한다.

```text
      τ₁ <: τ₂
--------------------  (array)
Array τ₁ <: Array τ₂
```

Java는 동적 검사로 배열의 타입 건전성 문제를 해결한다. 배열의 런타임 표현에는 원소의 선언 타입이 들어 있다. 앞의
예처럼 대입하려는 값의 런타임 타입이 이 선언 타입의 서브타입이 아니면 예외를 던진다. 덕분에 타입 시스템이
단순해지지만, 실행 중에 타입을 검사하는 비용이 들고 검사 실패도 처리해야 한다.

## 추가 연습문제

### 연습문제: 별 5개, 표준, 선택 (garbage_collector)

도전 문제. 가비지 컬렉션을 다루도록 이 장의 형식화를 수정하고, 가비지 컬렉션에 관해 떠올릴 수 있는 바람직한 성질을
증명하라.
-/

end STLCRef
