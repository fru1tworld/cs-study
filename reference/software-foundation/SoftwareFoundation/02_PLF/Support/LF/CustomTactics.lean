-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
module

public meta import Lean.Elab.ConfigEval
public meta import Lean.Elab.Tactic.RenameInaccessibles
public meta import Lean.Elab.Tactic.ElabTerm
meta import all Lean.Meta.Tactic.Cases

meta section

namespace Lean.Parser
open Tactic

/--
  `inversion h`는 보통 `cases h`처럼 동작한다. 다만 `cases`가 “Dependent elimination failed:
  Failed to solve equation ...”로 실패하는 경우를 다르게 처리한다. `inversion`은 풀 수 없는 동등식을
  문맥에 남긴다. 이 식들은 `h`의 타입 인덱스를 일반화하면서 생긴다. 이때 각 분기에서는 `h` 자체도
  일반화하고, `h`와 해당 생성자의 관계를 이종 동등식 `heq`로 남긴다.

  예를 들어 가정 `h : f n ≤ 0`에 `inversion h`를 적용하면 `Nat.le.refl {n} : n ≤ n`인 경우의 목표
  하나와 동등식 `heq : h ≍ Nat.le.refl`, `eq : 0 = f n`이 생긴다. `0 = f n`을 풀지 못한다고 해서
  실패하지 않는다.

  * `inversion +clear h`를 지정하면 문맥에 있는 `heq`를 `clear`로 제거한다. `h`에 의존하는 항이
    없으면 `h`도 함께 제거한다. 일반적인 `cases`의 동작이다.
  * `inversion t with (tac ...) | tag₁ x ... => tac ... | ... | tagₙ z ... => tac ...` 형식을
    `cases`, `induction`과 비슷하게 사용할 수 있다.
-/
syntax (name := inversion)
  "inversion " optConfig ident (" with " (tacticSeq)? (colGe inductionAlt)*)? : tactic

end Lean.Parser

namespace Lean.Meta

/--
주어진 메타변수를 사용자에게 표시할 때 쓰는 이름을 구한다.
-/
def _root_.Lean.MVarId.getUserName (mvarId : MVarId) : MetaM Name := do
  let decl ← mvarId.getDecl
  return decl.userName

/-- 이름 끝의 문자열을 이름 타입으로 반환한다. -/
def _root_.Lean.Name.getSuffix : Name → Name
| .anonymous => .anonymous
| .str _ s => .str .anonymous s
| .num n _ => n.getSuffix

/--
이 함수는 `forallMetaTelescopeReducing`과 비슷하다. `forall ..xs, A` 꼴인 `e`에서 `xs`의 각 `x`에
대해 새 메타변수를 만들다가 타입이 `t`와 정의적으로 같은 `x`를 만나면 멈춘다. 필요하면 `A`를
축약하면서 이 메타변수들로 `A`를 인스턴스화한다. 내부에서 `forallMetaTelescopeReducing`을
사용한다.

함수는 다음 세 값의 튜플 `(mvs, bis, out)`을 반환한다.
- `mvs`는 새 메타변수의 배열이다.
- `bis`는 `mvs`의 각 바인더 정보를 담은 배열이다.
- `out`은 `e`를 `mvs`로 인스턴스화한 결과다.

위 주소의 구현에서 가져왔다.
-/
def forallMetaTelescopeReducingUntilDefEq
    (e t : Expr) (kind : MetavarKind := MetavarKind.natural) :
    MetaM (Array Expr × Array BinderInfo × Expr) := do
  let (ms, bs, tp) ← forallMetaTelescopeReducing e (some 1) kind
  unless ms.size == 1 do
    if ms.size == 0 then throwError m!"Failed: {← ppExpr e} is not the type of a function."
    else throwError m!"Failed"
  let mut mvs := ms
  let mut bis := bs
  let mut out : Expr := tp
  while !(← isDefEq (← inferType mvs.toList.getLast!) t) do
    let (ms, bs, tp) ← forallMetaTelescopeReducing out (some 1) kind
    unless ms.size == 1 do
      throwError m!"Failed to find {← ppExpr t} as the type of a parameter of {← ppExpr e}."
    mvs := mvs ++ ms
    bis := bis ++ bs
    out := tp
  return (mvs, bis, out)

/--
`mvarId`의 지역 문맥에 있는 등식 목록 `eqs`의 각 항목에 `Lean.Meta.unifyEq?`를 적용해 양변을
단일화한다. 단일화에 실패한 등식은 문맥에 남겨 두므로 “Dependent elimination failed” 오류가
발생할 일은 없다. 이 함수에는 partial 표시가 붙어 있지만, 단계마다 남은 모든 등식에 들어 있는
항의 크기 합이 줄어들므로 항상 종료할 것으로 기대할 수 있다.

`Lean.Meta.Cases.unifyEqs`에서 가져왔다.
-/
partial def unifyEqs (eqs : List FVarId) (mvarId : MVarId) (subst : FVarSubst) (caseName? : Option Name) : MetaM (MVarId × FVarSubst) := withIncRecDepth do
  match eqs with
  | [] => return (mvarId, subst)
  | eq :: eqs =>
    let some { mvarId, subst, numNewEqs } ← Option.join <$> (observing? $ unifyEq? mvarId eq subst MVarId.acyclic caseName?)
      | unifyEqs eqs mvarId subst caseName?
    let (newEqs, mvarId) ← mvarId.introN numNewEqs
    let eqs := eqs.map (Expr.fvarId! ∘ subst.get)
    unifyEqs (newEqs.toList ++ eqs) mvarId subst caseName?

/--
`Lean.Meta.Cases.unifyCasesEqs`에서 가져왔다.
-/
def unifyCasesEqs (eqs : List FVarId) (subgoals : Array CasesSubgoal) : MetaM (Array CasesSubgoal) :=
  subgoals.filterMapM fun s => do
    let eqs := eqs.filterMap (Expr.fvarId? ∘ s.subst.get)
    let (mvarId, subst) ← unifyEqs eqs s.mvarId s.subst s.ctorName
    if (← mvarId.isAssignedOrDelayedAssigned) then return none
    else return some { s with
      mvarId := mvarId,
      subst  := subst,
      fields := s.fields.map (subst.apply ·)
    }

/--
각 하위 목표의 치환 정보에서 주어진 자유 변수들을 찾아 그 목표의 지역 문맥에서 제거해 본다.

`MVarId.tryClearMany`와 마찬가지로 자유 변수는 문맥에 나타나는 순서대로 주어야 한다.
-/
def casesClearMany (subgoals : Array CasesSubgoal) (fvarIds : Array FVarId) : MetaM (Array CasesSubgoal) :=
  subgoals.mapM fun s => do
    let fvarIds := fvarIds.filterMap (Expr.fvarId? ∘ s.subst.get)
    let mvarId ← s.mvarId.tryClearMany fvarIds
    return { s with mvarId }

end Lean.Meta

namespace Lean.Elab.Tactic
open Lean.Parser.Tactic (inductionAlt)
open Meta Term

-- <https://github.com/leanprover-community/mathlib4/blob/master/Mathlib/Tactic/Lemma.lean>
-- <https://github.com/leanprover-community/batteries/blob/main/Batteries/Tactic/Lemma.lean>
/--
`theorem`의 다른 이름이다.
-/
macro "lemma " thm:declId sig:declSig val:declVal : command => `(theorem $thm $sig $val)

/--
`apply t at i`는 가정 `i`에 `t`를 적용해 순방향으로 추론한다. `t : α₁ → ⋯ → αᵢ → ⋯ → αₙ`이고 `i`의
타입이 `αᵢ`라면, 먼저 `j = 1, …, i-1`에 대해 `αⱼ` 타입의 항을 구하는 메타변수와 목표를 추가한다.
이들과 원래의 `i`를 적용한 뒤 `i`의 타입을 `αᵢ₊₁ → ⋯ → αₙ`으로 바꾼다.

위 주소의 구현에서 가져왔다.
-/
elab "apply " t:term " at " i:ident : tactic => withSynthesize <| withMainContext do
  let f ← elabTermForApply t
  let some ldecl := (← getLCtx).findFromUserName? i.getId
    | throwErrorAt i m!"Identifier {i} not found"
  let (mvs, bis, _) ← forallMetaTelescopeReducingUntilDefEq (← inferType f) ldecl.type
  for (m, b) in mvs.zip bis do
    if b.isInstImplicit && !(← m.mvarId!.isAssigned) then
      try m.mvarId!.inferInstance
      catch _ => continue
  let (_, mainGoal) ← (← getMainGoal).note ldecl.userName
    (← mkAppOptM' f (mvs.pop.push ldecl.toExpr |>.map some))
  let mainGoal ← mainGoal.tryClear ldecl.fvarId
  replaceMainGoal <| [mainGoal] ++ mvs.pop.toList.map (·.mvarId!)

structure InversionConfig where
  clear : Bool := false

declare_config_elab elabInversionConfig InversionConfig

open Cases in
/--
지정한 목표의 문맥에서 주어진 변수에 역전을 적용한다. `Lean.Meta.Cases.cases`처럼 인덱스들이
독립적이지 않으면 일반화한다. `Lean.Meta.Cases.unifyEqs`는 일반화에서 나온 동등식을 경우 분석과
치환으로 모두 없애지 못하면 실패한다. 여기서는 위에서 정의한 `unifyCasesEqs`를 사용해 풀 수 없는
동등식을 문맥에 남긴다.
-/
def _root_.Lean.MVarId.inversion (goal : MVarId) (h : FVarId) (config : InversionConfig)
    (givenNames : Array AltVarNames := #[]) (interestingCtors? : Option (Array Name) := none) :
    TacticM (Array CasesSubgoal) := goal.withContext do
  let some ctx ← mkCasesContext? h
  | throwTacticEx `inversion goal "Target {Expr.fvar h} does not belong to an inductive type"
  -- 대상의 타입이 인덱스를 가진 술어가 아니면 `cases`처럼 동작한다.
  if ← hasIndepIndices ctx then
    let subgoals ← inductionCasesOn goal h givenNames ctx (interestingCtors? := interestingCtors?)
    let subgoals ← if config.clear
      then casesClearMany subgoals #[h]
      else pure subgoals
    return subgoals
  -- 그 밖의 경우에는 별도의 `unifyEqs`를 사용해 이종 동등식을 통일하지 못해도 실패하지 않게 한다.
  else
    let gis@⟨newGoal, _, newTarget, numEqs⟩ ← generalizeIndices goal h
    let (newEqs, newGoal) ← newGoal.introN numEqs
    let some targetEq := newEqs.back?
    | throwTacticEx `inversion newGoal "Failed to generalize target"
    let subgoals ← inductionCasesOn newGoal newTarget givenNames ctx (interestingCtors? := interestingCtors?)
    let subgoals ← elimAuxIndices gis subgoals
    let subgoals ← unifyCasesEqs newEqs.toList subgoals
    let subgoals ← if config.clear
      then casesClearMany subgoals #[h, targetEq]
      else pure subgoals
    return subgoals

/--
역전 분기와 목표 목록을 받아 태그가 일치하는 목표를 주어진 전술로 닫는다. 목표가 없거나 풀리지
않으면 오류를 낸다.
-/
def evalInvAlt (goals : List MVarId) (alt : TSyntax ``inductionAlt) : TacticM (List MVarId) :=
  match alt with
  | `(inductionAlt| | $tag:ident $vars* => $tactics:tacticSeq) => do
    if let some goal ← goals.findM? (matchTag tag.getId <$> ·.getUserName) then
      return [← trySolveGoal alt vars tactics goal]
    else throwError m!"Invalid alternative name `{tag.getId}`: {← errorMsg}"
  | `(inductionAlt| | _ $vars* => $tactics:tacticSeq) => do
    if !goals.isEmpty then
      goals.mapM (trySolveGoal alt vars tactics)
    else throwErrorAt alt m!"Invalid wildcard alternative: {← errorMsg}"
  | _ => throwErrorAt alt "Could not parse inversion alternative"
where
  matchTag tag name : Bool :=
    tag == name || tag.isPrefixOf name || tag.isSuffixOf name
  trySolveGoal alt vars tactics goal : TacticM MVarId := do
    let vars := vars.map fun var => ⟨mkNode ``binderIdent #[var.raw]⟩
    let renamedGoal ← withRef alt.raw[1][0] $ renameInaccessibles goal vars
    let savedGoals ← getGoals
    try
      setGoals [renamedGoal]
      -- SubVerso가 증명 상태를 표시할 때 `cases`와 같은 분기 정보를 사용한다.
      withTacticInfoContext (mkNullNode #[alt.raw[0], alt.raw[1][0]]) do
        evalTactic tactics
        let goals ← getUnsolvedGoals
        unless goals.isEmpty do
          reportUnsolvedGoals goals
      return goal
    finally
      setGoals savedGoals
  errorMsg : TacticM MessageData := do
    let goalMsgs ← goals.mapM (.ofName <$> ·.getUserName)
    return if goals.isEmpty
      then m!"There are no unhandled alternatives"
      else m!"Expected {.orList goalMsgs}"

@[tactic Lean.Parser.inversion, inherit_doc Lean.Parser.inversion]
public meta def evalInversion : Tactic
  | `(tactic| inversion $config $h:ident $[with $[$tactics?:tacticSeq]? $[$alts?:inductionAlt]*]?) => do
    let casesSubgoals ← (← getMainGoal).inversion (← getFVarId h) (← elabInversionConfig config)
    let mut goals ← casesSubgoals.toList.mapM setUserName
    if let some tactics := tactics?.join then
      let subgoals ← goals.mapM (evalTacticAt tactics)
      goals ← subgoals.flatten.filterM (not <$> ·.isAssignedOrDelayedAssigned)
    if let some alts := alts? then
      let expandedAlts ← Array.flatten <$> alts.mapM expandInvAlts
      for alt in expandedAlts do
        let solvedGoals ← evalInvAlt goals alt
        goals := goals.removeAll solvedGoals
      unless goals.isEmpty do
        reportUnsolvedGoals goals
    replaceMainGoal goals
  | stx => throwErrorAt stx "Could not parse inversion tactic"
where
  setUserName subgoal : TacticM MVarId := do
    if let some name := subgoal.ctorName then
      subgoal.mvarId.setUserName name.getSuffix
    return subgoal.mvarId
  expandInvAlts (alt : TSyntax ``inductionAlt) : TacticM (Array (TSyntax ``inductionAlt)) :=
    match alt with
    | alt@`(inductionAlt| $lhs* => $_:tacticSeq) =>
      -- 한데 묶인 분기들을 나눌 때 원래 소스 노드들을 보존한다.
      pure <| lhs.map fun lhs => ⟨alt.raw.setArg 0 (mkNullNode #[lhs.raw])⟩
    | stx => throwErrorAt stx "Could not parse inversion alternatives"

end Lean.Elab.Tactic

end -- meta section

namespace Tests
open Nat

set_option autoImplicit false
set_option pp.proofs true
set_option pp.fieldNotation false
set_option trace.debug false

/-! # `inversion` 테스트 -/

/--
Lean에서 `f : Nat → Nat`에 대한 가정 `leq : f n ≤ 0`을 역전하려면 `generalizing e : f n = m`이
필요하다. Lean이 의존적인 경우 분석을 자동으로 수행하지 않으므로 여기서 `cases leq`는 실패한다.
프로그래밍 언어 이론에서는 “`h`가 참이라면 어떤 조건이 성립해야 `h`를 유도할 수 있는가?”라고
추론하는 일이 익숙하다. 논리나 증명 보조기를 처음 배우는 사람에게 일반화까지 직접 요구하면 이
추론을 익히기 어렵다. 그래서 변수를 자동으로 일반화하고 경우를 나눈 뒤 불가능한 경우를 제거하는
`inversion` 전술을 도입한다.
-/
example (f : Nat → Nat) (n : Nat) (leq : f n ≤ 0) : 0 = f n := by
  -- cases leq /- Dependent elimination failed: Failed to solve equation 0 = f n -/
  inversion leq; assumption

example (f : Nat → Nat) (n : Nat) (leq : f n ≤ 0) : 0 = f n := by
  inversion +clear leq; assumption

/-- error: Unknown identifier `leq` -/
#guard_msgs(error) in
example (f : Nat → Nat) (n : Nat) (leq : f n ≤ 0) : 0 = f n := by
  inversion +clear leq
  guard_hyp leq

example (f : Nat → Nat) (n : Nat) (leq : f n ≤ 0) : 0 = f n := by
  inversion leq with
  | refl heq eq =>
    guard_hyp heq : leq ≍ le.refl
    guard_hyp eq : 0 = f n
    assumption

/-- warning: declaration uses `sorry` -/
#guard_msgs(warning) in
example (f : Nat → Nat) (n m : Nat) (leq : f n ≤ f m) : f n = 0 := by
  inversion leq with
  | refl e _ | step k _ e _ =>
    try rw [← e]
    sorry

/-- error: Invalid wildcard alternative: There are no unhandled alternatives -/
#guard_msgs(error) in
example (f : Nat → Nat) (n m : Nat) (leq : f n ≤ f m) : f n = 0 := by
  inversion +clear leq with
  | refl e | step k _ e =>
    try rw [← e]
    sorry
  | _ => sorry

/-- error: Invalid alternative name `step`: There are no unhandled alternatives -/
#guard_msgs(error) in
example (f : Nat → Nat) (n m : Nat) (leq : f n ≤ f m) : f n = 0 := by
  inversion +clear leq with
  | _ e | step k _ e =>
    try rw [← e]
    sorry

inductive The : ∀ {α}, α → Prop where
  | mk : The zero

/--
sfl#40: 각 경우의 이름은 해당 생성자의 이름이어야 한다.
-/
example {x : Nat} (h : The x) : x = zero := by
  inversion h with
  | mk => rfl

example {α} {n m k : α} : [n, m] = [k, k] → [n] = [m] := by
  intro h
  inversion h; rfl

example {n : Nat} : n + 1 = 1 + n := by
  induction n with try rfl
  | succ => lia

inductive NoStutter {α : Type} : List α → Prop where
  | nostutter0: NoStutter []
  | nostutter1 {n} : NoStutter (n :: [])
  | nostutter2 {x y l} (hneq : x ≠ y) (h : NoStutter (y :: l)) : NoStutter (x :: y :: l)

/-- 마지막 하나뿐인 경우에는 이름을 생략할 수 있다. -/
example : ¬ (NoStutter [3, 1, 1, 4]) := by
  intro contra
  inversion contra with | _ contra =>
  inversion contra with | _ h _ =>
  apply h
  rfl

/--
역전 시 모든 목표에 적용할 전술 열을 지정할 수도 있다.
-/
example {α x y} {l : List α} (h : NoStutter l) (hl : l = x :: y :: []) : x ≠ y := by
  inversion h with
    injections
    try subst_vars
  | nostutter2 => assumption

/--
선택적으로 제공하는 전술 열에서 `with`는 `<;>`와 비슷하게 동작한다.
-/
example {α x y} {l : List α} (h : NoStutter l) (hl : l = x :: y :: []) : x ≠ y := by
  inversion h with
    injections
    try (subst_vars; assumption)

example {x y} {l : List Nat} (h : NoStutter l) (hl : l = x :: y :: []) : x ≠ y := by
  inversion h with
    injections
    try cases x
  | nostutter2.zero => subst_vars; assumption
  | nostutter2.succ => subst_vars; assumption

inductive Vec α : Nat → Type where
  | nil : Vec α 0
  | cons {n} : α → Vec α n → Vec α (n + 1)

/-- 인덱스가 있는 `Type`에도 역전을 적용할 수 있어야 한다. -/
example {α} (n : Nat) (v : Vec α (n + 1)) : ∃ hd tl, v = Vec.cons hd tl := by
  inversion v with
  | cons hd tl => exists hd, tl

/-- error: too many variable names provided -/
#guard_msgs(error) in
example {α} (n : Nat) (v : Vec α (n + 1)) : ∃ hd tl, v = Vec.cons hd tl := by
  inversion v with
  -- 오류는 다음 줄을 가리켜야 한다.
  | cons m hd tl => exists hd, tl

inductive Wec α : Nat → Type where
  | nil : Wec α 0
  | cons {n} (f : Nat → Nat) : α → Wec α n → Wec α (f n)

/-- warning: declaration uses `sorry` -/
#guard_msgs(warning) in
example {α} (n : Nat) (v : Wec α (succ n)) :
    ∃ hd tl, v = Wec.cons succ hd tl := by
  inversion v with
  | cons m f hd tl eq heq =>
    guard_hyp eq : succ n = f m
    guard_hyp heq : v ≍ Wec.cons f hd tl
    sorry

inductive EmptyRelation : Nat → Nat → Prop where

/--
sfl#52: 인덱스가 없는 `Prop`에도 계속 역전을 적용할 수 있어야 한다.
-/
example n m : ¬ EmptyRelation n m := by
  intro contra; inversion contra

/--
`inductive.autoPromoteIndices`가 true인 기본 설정에서는 이것도 인덱스가 없는 `Prop`이다.
-/
inductive silly : Nat → Prop where
| silly1 n (h : n > 1) : silly n
| silly2 n (h : exists m, m * 2 = n) : silly n
| silly3 n (h : exists m, n = m + 2) : silly n

/-- 이 경우에도 역전이 작동해야 한다. -/
example {n} (h : silly n) : n ≠ 1 := by
  inversion h <;> omega

/-- 인덱스가 없는 `Type`에도 역전을 적용할 수 있어야 한다. -/
example (n : Nat) : Nat := by
  inversion n with
  | zero => exact zero
  | succ n' => exact n'

/-! # `lemma` 테스트 -/

lemma doubleNegation : ∀ P, P → ¬ ¬ P := by
  intro P p np; exact (np p)

/-! # `apply` 테스트 -/

example (H : Bool → Nat → False) (n : Nat) : False := by
  apply H at n; apply n; exact true

end Tests
