import SoftwareFoundation.«06_SLF».ch17_LibSepFmap
import SoftwareFoundation.«06_SLF».ch18_LibSepVar

/-!
# 부록: 전체 구성

이 파일은 이 권의 후반부가 바탕으로 삼는 분리 논리의 Lean 구성을 모아 둔 참고 자료다. 작은 명령형 언어와
그 의미론, 힙 술어, 함의, 트리플, 최약 사전 조건을 정의하고 추론 규칙을 증명한 뒤 몇 가지 프로그램을
검증한다. 강의가 아니라 라이브러리 코드이므로 부분마다 무엇을 정의하는지 짧게 설명하고 어느 장에서 그
내용을 배우는지 적어 둔다.

## 다른 장과의 관계

이 권의 Lean 개발은 크게 두 갈래다. `Hprop`, `Himpl`, `Triples`, `Rules` 장은 논리를 한 단계씩 만들고
`Basic`, `Repr`, `Arrays`, `Records` 장은 그 위에서 프로그램을 검증한다. `Wand`, `WPsem`, `WPgen`,
`WPsound`, `Affine` 장과 `LibSepSimpl` 라이브러리는 이 파일을 쓴다. 두 갈래의 발상은 같지만 항, 값, 힙이
서로 다른 Lean 타입이므로, 한 언어에 대한 정리가 다른 언어의 프로그램에 관해 말해 주는 것은 없다.
(`LibSepMinimal`은 이 둘과 별개인 훨씬 작은 개발이다.)

| 주제 | 이 파일 | 배우는 장 |
| --- | --- | --- |
| 힙 술어 | `hempty`, `hpure`, `hsingle`, `hstar`, `hexists`, `hforall` | `Hprop`, `Wand` |
| 함의 | `himpl`, `qimpl` | `Himpl` |
| 의미론과 트리플 | `Step`, `Eval`, `triple` | `Triples` |
| 추론 규칙 | `triple_conseq`, `triple_frame`, `triple_get`, ... | `Triples`, `Rules` |
| 분리 함의 | `Full.hwand`, `Full.qwand` | `Wand` |
| 최약 사전 조건 | `Full.wp` | `WPsem` |
| 생성기 `wpgen` | 없음 | `WPgen`, `WPsound` |
| 아핀 술어 | 없음 | `Affine` |
| 함의 단순화 | 없음 | `Himpl`, `LibSepSimpl` |
| 배열과 레코드 | 없음 | `Arrays`, `Records` |

선언은 두 무리로 나뉜다. `SLF.LibSepReference` 이름공간에 바로 속한 선언은 뒤의 장들이 `open`해서 쓰는
핵심부다. 나머지는 안쪽 이름공간 `SLF.LibSepReference.Full`에 있다. `Wand`나 `WPsem` 같은 장은 `hwand`와
`wp`를 직접 정의하면서 핵심부도 함께 `open`한다. 이 파일의 정의를 `Full`에 따로 두어야 그런 장에서 짧은
이름이 모호해지지 않는다.

## 이 구성이 기대는 것들

힙 술어는 `Prop`을 값으로 내는 함수이고, 우리는 `hstar P Q = hstar Q P`처럼 술어 사이의 등식을 증명하려
한다. 여기에는 두 가지 외연성 원리가 필요하다. 함수 외연성은 모든 인수에서 값이 같은 두 함수가 같다는
원리로, Lean에서는 공리 `Quot.sound`에서 유도한 정리 `funext`다. 명제 외연성은 동치인 두 명제가 같다는
원리로, 공리 `propext`다.

프로그램 변수는 `LibSepVar`에서 가져온다. 거기서 `Var`는 `String`의 별칭이다. 문자열이 같은지는 판정할 수
있으므로 `if y = x then ... else ...`를 그대로 쓸 수 있다.

유한 맵은 `LibSepFmap`에서 가져온다. `Fmap α β`는 함수 `α → Option β`에 값이 정해진 키가 유한 개뿐이라는
증명을 붙인 것이다. 필요한 연산은 `empty`, `single`, `union`, `update`, `remove`이고, 관계는 `disjoint`와
`indom`이다. 힙의 합집합 사이의 등식을 자동으로 판정하는 전술은 없다. 아래 증명은 `union_comm`,
`union_assoc`, `disjoint_union_l` 같은 라이브러리 보조정리를 직접 쓴다.
-/

namespace SLF.LibSepReference

open SLF.LibSepFmap SLF.LibSepVar

/-!
## 대상 언어

### 구문

메모리 위치는 자연수다. 기본 연산에는 참조 셀, 산술, 비교, 난수, 포인터 산술을 다루는 연산이 있다.
-/

abbrev Loc := Nat

inductive Prim where
  | ref | get | set | free | neg | opp | eq | add | neq | sub | mul | div | mod | rand | le | lt | ge | gt | ptrAdd

/-!
값과 항은 함께 정의한다. 함수 값은 항을 포함하고 항도 값을 포함할 수 있기 때문이다.

값에는 정수와 불리언 같은 기초 값, 위치, 기본 연산, 클로저가 있다. `fn x body`는 함수이고
`fixpoint f x body`는 자신을 `f`라는 이름으로 부르는 재귀 함수다. 특수한 값이 둘 있다. `uninit`은 배열처럼
할당했지만 아직 초기화하지 않은 메모리의 내용을 나타내고, `error`는 오류를 전파하는 의미론에 쓰려고 둔
값이다. 이 파일의 연산 가운데 두 값을 만들어 내는 것은 없다.

항에는 값, 변수, 함수, 재귀 함수, 함수 적용, let 바인딩, 조건식, 순차 실행이 있다. 순차 실행은 let
바인딩으로도 표현할 수 있지만, 따로 두면 쓰지 않을 이름을 붙이지 않아도 된다. let 바인딩의 성질을 증명하기
전에 더 간단한 순차 실행부터 연습하기에도 좋다.
-/

mutual
  inductive Val where
    | unit
    | bool (b : Bool)
    | int (n : Int)
    | loc (p : Loc)
    | prim (op : Prim)
    | fixpoint (f x : Var) (body : Trm)
    | fn (x : Var) (body : Trm)
    | uninit
    | error

  inductive Trm where
    | val (v : Val)
    | var (x : Var)
    | fixpoint (f x : Var) (body : Trm)
    | app (t u : Trm)
    | letIn (x : Var) (t u : Trm)
    | ite (c t u : Trm)
    | fn (x : Var) (body : Trm)
    | seq (t u : Trm)
end

/-!
상태, 즉 힙은 위치를 값에 대응시키는 유한 맵이다. 힙 술어는 힙의 성질이고, 사후 조건은 항의 결과값을 힙
술어에 대응시킨다.
-/

abbrev Heap := Fmap Loc Val
abbrev Hprop := Heap → Prop
abbrev Post := Val → Hprop

/-!
### 치환

`subst x v t`는 `t`에서 자유롭게 나타나는 `x`를 값 `v`로 바꾼다. 같은 이름을 다시 묶는 곳을 만나면 그
안으로 들어가지 않는다. 값은 닫혀 있다고 보므로 값의 내부도 건드리지 않는다. 같은 이유로 바인더 아래에 값을
넣어도 변수가 포획될 일이 없다.
-/

def subst (x : Var) (v : Val) : Trm → Trm
  | .val w => .val w
  | .var y => if y = x then .val v else .var y
  | .fixpoint f y body =>
    .fixpoint f y (if f = x ∨ y = x then body else subst x v body)
  | .app t u => .app (subst x v t) (subst x v u)
  | .letIn y t u => .letIn y (subst x v t) (if y = x then u else subst x v u)
  | .ite c t u => .ite (subst x v c) (subst x v t) (subst x v u)
  | .fn y body => .fn y (if y = x then body else subst x v body)
  | .seq t u => .seq (subst x v t) (subst x v u)

/-!
### 기본 연산

`unary op v`와 `binary op v w`는 연산을 값 하나 또는 둘에 적용한 항이다.
-/

def unary (op : Prim) (v : Val) : Trm := .app (.val (.prim op)) (.val v)

def binary (op : Prim) (a b : Val) : Trm := .app (unary op a) (.val b)

/-!
힙을 건드리지 않는 연산은 두 관계로 명세한다. `EvalUnop op v P`는 `op`를 `v`에 적용하는 계산이 성공하며 그
결과로 나올 수 있는 값이 정확히 `P`를 만족하는 값들이라는 뜻이다. 대부분의 연산은 결과가 하나이므로 `P`가
`(· = r)` 꼴이다. `rand`는 예외다. `rand n`은 `0`부터 `n - 1`까지의 정수 가운데 무엇이든 반환할 수 있다.
-/

inductive EvalUnop : Prim → Val → (Val → Prop) → Prop where
  | neg (b : Bool) : EvalUnop .neg (.bool b) (· = .bool (!b))
  | opp (n : Int) : EvalUnop .opp (.int n) (· = .int (-n))
  | rand {n : Int} : n > 0 → EvalUnop .rand (.int n) (fun v => ∃ i, v = .int i ∧ 0 ≤ i ∧ i < n)

/-!
두 값이 같다는 것은 명제다. `DecidableEq Val` 인스턴스를 정의하지 않았으므로 `valEq`는 고전 논리를 써서
명제를 `Bool`로 바꾼다. 그래서 `noncomputable`이다. 이 함수에 관해 추론할 수는 있지만 실행할 수는 없다.
-/

noncomputable def valEq (v w : Val) : Bool := by classical exact decide (v = w)

/-!
`EvalBinop op v w P`는 이항 연산에서 같은 역할을 한다. 나눗셈과 나머지는 나누는 수가 0이 아니어야 하며
`Int.tdiv`와 `Int.tmod`처럼 0 쪽으로 버림한다. 포인터 산술은 결과 주소가 자연수여야 한다.
-/

inductive EvalBinop : Prim → Val → Val → (Val → Prop) → Prop where
  | eq (v w : Val) : EvalBinop .eq v w (· = .bool (valEq v w))
  | neq (v w : Val) : EvalBinop .neq v w (· = .bool (!(valEq v w)))
  | add (a b : Int) : EvalBinop .add (.int a) (.int b) (· = .int (a + b))
  | sub (a b : Int) : EvalBinop .sub (.int a) (.int b) (· = .int (a - b))
  | mul (a b : Int) : EvalBinop .mul (.int a) (.int b) (· = .int (a * b))
  | div (a b : Int) : b ≠ 0 → EvalBinop .div (.int a) (.int b) (· = .int (Int.tdiv a b))
  | mod (a b : Int) : b ≠ 0 → EvalBinop .mod (.int a) (.int b) (· = .int (Int.tmod a b))
  | le (a b : Int) : EvalBinop .le (.int a) (.int b) (· = .bool (decide (a ≤ b)))
  | lt (a b : Int) : EvalBinop .lt (.int a) (.int b) (· = .bool (decide (a < b)))
  | ge (a b : Int) : EvalBinop .ge (.int a) (.int b) (· = .bool (decide (a ≥ b)))
  | gt (a b : Int) : EvalBinop .gt (.int a) (.int b) (· = .bool (decide (a > b)))
  | ptrAdd (p q : Nat) (n : Int) : (q : Int) = (p : Int) + n →
    EvalBinop .ptrAdd (.loc p) (.int n) (· = .loc q)

example : Int.tdiv (-7) 2 = -3 := by decide
example : Int.tmod (-7) 2 = -1 := by decide

/-!
`purepost h P`는 값의 성질을 사후 조건으로 바꾼다. 결과값이 `P`를 만족하고 힙은 여전히 `h`라는 뜻이다.
`purepostin h P Q`는 `P`를 만족하는 모든 값이 힙 `h`에서 `Q`를 만족한다는 뜻이다. 즉 `purepost h P`가 `Q`를
함의한다.
-/

def purepost (h : Heap) (P : Val → Prop) : Post := fun v h' => P v ∧ h' = h

def purepostin (h : Heap) (P : Val → Prop) (Q : Post) := ∀ v, P v → Q v h

def trmIsVal (t : Trm) := ∃ v, t = .val v

/-!
### 작은 단계 의미론

`Step s t s' t'`는 구성 `(s, t)`가 한 단계 축약되어 `(s', t')`가 될 수 있다는 뜻이다. 처음 네 규칙은 문맥
규칙이다. 순차 실행이나 let 바인딩의 앞부분을 평가하고, 함수 적용에서는 함수와 인수를 차례로 평가한다.
나머지는 축약 규칙이다.

할당은 사용 중이 아닌 위치라면 무엇이든 반환할 수 있다. 여기서 주소 `0`은 특별하지 않다. 널 포인터로 쓰려고
비워 두는 규칙은 없다.
-/

inductive Step : Heap → Trm → Heap → Trm → Prop where
  | seqCtx : Step s t s' t' → Step s (.seq t u) s' (.seq t' u)
  | letCtx : Step s t s' t' → Step s (.letIn x t u) s' (.letIn x t' u)
  | appLeft : Step s t s' t' → Step s (.app t u) s' (.app t' u)
  | appRight : Step s u s' u' → Step s (.app (.val v) u) s' (.app (.val v) u')
  | fn : Step s (.fn x t) s (.val (.fn x t))
  | fixpoint : Step s (.fixpoint f x t) s (.val (.fixpoint f x t))
  | appFn : Step s (.app (.val (.fn x t)) (.val v)) s (subst x v t)
  | appFix : Step s (.app (.val (.fixpoint f x t)) (.val v)) s (subst x v (subst f (.fixpoint f x t) t))
  | ite (b : Bool) : Step s (.ite (.val (.bool b)) t u) s (if b then t else u)
  | seq : Step s (.seq (.val v) t) s t
  | letIn : Step s (.letIn x (.val v) t) s (subst x v t)
  | unop {op v P w} : EvalUnop op v P → P w → Step s (unary op v) s (.val w)
  | binop {op v w P r} : EvalBinop op v w P → P r → Step s (binary op v w) s (.val r)
  | ref : ¬ indom s p → Step s (unary .ref v) (update s p v) (.val (.loc p))
  | get {s : Heap} : s.get p = some v → Step s (unary .get (.loc p)) s (.val v)
  | set : indom s p → Step s (binary .set (.loc p) v) (update s p v) (.val .unit)
  | free : indom s p → Step s (unary .free (.loc p)) (remove s p) (.val .unit)

/-!
`Steps step`은 한 단계 관계의 반사·추이 폐쇄, 즉 0번 이상의 단계다. 관계를 매개변수로 받으며 여기서는
`Step`을 넣어 쓴다. `reducible`은 어떤 구성이 한 단계 더 진행할 수 있다는 뜻이고, `notstuck`은 이미 값이거나
진행할 수 있다는 뜻이다.
-/

abbrev Transition := Heap → Trm → Heap → Trm → Prop

inductive Steps (step : Transition) : Transition where
  | refl (s t) : Steps step s t s t
  | cons : step s t s' t' → Steps step s' t' s'' t'' → Steps step s t s'' t''

def reducible (step : Transition) (s : Heap) (t : Trm) :=
  ∃ s' t', step s t s' t'

def notstuck (step : Transition) (s : Heap) (t : Trm) :=
  (∃ v, t = Trm.val v) ∨ reducible step s t

theorem steps_of_step {s t s' t'} (e : Step s t s' t') : Steps Step s t s' t' :=
  .cons e (.refl ..)

theorem steps_trans {step : Transition} (h₁ : Steps step s t s' t')
    (h₂ : Steps step s' t' s'' t'') : Steps step s t s'' t'' := by
  induction h₁ with
  | refl => exact h₂
  | cons hs _ ih => exact .cons hs (ih h₂)

/-!
### 모든 실행 경로를 다루는 큰 단계 의미론

`Eval s t Q`는 힙 `s`에서 시작한 `t`의 모든 실행이 막히지 않고 종료하며, 그때의 값과 힙이 `Q`를 만족한다는
뜻이다. 구성을 결과 하나가 아니라 사후 조건과 연결하므로 비결정적 프로그램도 다룰 수 있다. 예를 들어 규칙
`ref`에서는 할당기가 고를 수 있는 새 위치 모두에 대해 `Q`가 성립해야 한다.

순차 실행, let 바인딩, 함수 적용의 규칙에서 사후 조건 `R`은 가능한 중간 결과를 기술한다. 규칙 `appLeft`와
`appRight`는 평가할 부분이 아직 값이 아닐 때만 적용된다. 그래서 축약 규칙과 겹치지 않는다.
-/

inductive Eval : Heap → Trm → Post → Prop where
  | val {s v} {Q : Post} : Q v s → Eval s (.val v) Q
  | fn {s x t} {Q : Post} : Q (.fn x t) s → Eval s (.fn x t) Q
  | fixpoint {s f x t} {Q : Post} : Q (.fixpoint f x t) s → Eval s (.fixpoint f x t) Q
  | appLeft {s t u} {Q R : Post} : ¬ trmIsVal t → Eval s t R →
    (∀ v s', R v s' → Eval s' (.app (.val v) u) Q) → Eval s (.app t u) Q
  | appRight {s v u} {Q R : Post} : ¬ trmIsVal u → Eval s u R →
    (∀ w s', R w s' → Eval s' (.app (.val v) (.val w)) Q) →
    Eval s (.app (.val v) u) Q
  | appFn {s x t v Q} : Eval s (subst x v t) Q →
    Eval s (.app (.val (.fn x t)) (.val v)) Q
  | appFix {s f x t v Q} : Eval s (subst x v (subst f (.fixpoint f x t) t)) Q →
    Eval s (.app (.val (.fixpoint f x t)) (.val v)) Q
  | seq {s t u} {Q R : Post} : Eval s t R → (∀ v s', R v s' → Eval s' u Q) →
    Eval s (.seq t u) Q
  | letIn {s x t u} {Q R : Post} : Eval s t R →
    (∀ v s', R v s' → Eval s' (subst x v u) Q) → Eval s (.letIn x t u) Q
  | ite {s t u Q} (b : Bool) : Eval s (if b then t else u) Q →
    Eval s (.ite (.val (.bool b)) t u) Q
  | unop {s op v P Q} : EvalUnop op v P → purepostin s P Q → Eval s (unary op v) Q
  | binop {s op v w P Q} : EvalBinop op v w P → purepostin s P Q → Eval s (binary op v w) Q
  | ref {s v} {Q : Post} : (∀ p, ¬ indom s p → Q (.loc p) (update s p v)) →
    Eval s (unary .ref v) Q
  | get {s : Heap} {p v} {Q : Post} : s.get p = some v → Q v s →
    Eval s (unary .get (.loc p)) Q
  | set {s p v} {Q : Post} : indom s p → Q .unit (update s p v) →
    Eval s (binary .set (.loc p) v) Q
  | free {s p} {Q : Post} : indom s p → Q .unit (remove s p) →
    Eval s (unary .free (.loc p)) Q

/-!
이어서 특화된 규칙 셋을 둔다. `eval_val_minimal`은 값에 가장 정확한 사후 조건을 주고, 나머지 둘은
`EvalBinop`을 거치지 않게 해 준다.
-/

theorem eval_val_minimal (h : Heap) (v : Val) :
    Eval h (.val v) (fun w h' => w = v ∧ h' = h) := .val ⟨rfl, rfl⟩

theorem eval_add (h : Heap) (a b : Int) :
    Eval h (binary .add (.int a) (.int b)) (purepost h (· = .int (a + b))) :=
  .binop (.add a b) (fun _ hv => ⟨hv, rfl⟩)

theorem eval_div {b : Int} (h : Heap) (a : Int) (nonzero : b ≠ 0) :
    Eval h (binary .div (.int a) (.int b)) (purepost h (· = .int (Int.tdiv a b))) :=
  .binop (.div a b nonzero) (fun _ hv => ⟨hv, rfl⟩)

/-!
## 힙 술어

### 정의

핵심 힙 술어는 다음과 같다. 술어 하나하나는 `Hprop` 장에서 그 장의 힙을 가지고 설명한다.

| 술어 | 뜻 |
| --- | --- |
| `hempty` | 빈 힙 |
| `hsingle p v` | 위치 `p`에 값 `v`가 든 셀 하나뿐인 힙 |
| `hstar P Q` | `P`와 `Q`를 각각 만족하는 서로소인 두 부분으로 나뉘는 힙 |
| `hexists J` | 어떤 `x`에 대해 `J x`를 만족하는 힙 |
| `hforall J` | 모든 `x`에 대해 `J x`를 만족하는 힙 |
| `hpure p` | 빈 힙이고 명제 `p`가 성립 |

모두 평범한 정의이며 펼치지 못하게 막아 둔 것은 없다. 따라서 증명에서 정의 안을 들여다볼 수 있다. 예를 들어
`rintro _ ⟨a, b, d, pa, qb, rfl⟩`은 가정 `hstar P Q h`를 분해한다.
-/

def hempty (h : Heap) := h = empty

def hsingle (p : Loc) (v : Val) (h : Heap) := h = single p v

def hstar (P Q : Hprop) (h : Heap) :=
  ∃ a b, disjoint a b ∧ P a ∧ Q b ∧ h = union a b

def hexists (J : α → Hprop) (h : Heap) := ∃ x, J x h

def hforall (J : α → Hprop) (h : Heap) := ∀ x, J x h

def hpure (P : Prop) (h : Heap) := P ∧ hempty h

/-!
### 함의

`himpl P Q`는 `P`를 만족하는 모든 힙이 `Q`를 만족한다는 뜻이다. 이 함의는 선형이다. 양쪽이 모두 힙 전체를
기술하므로 셀을 버리거나 만들어 낼 수 없다. `qimpl`은 사후 조건을 결과값마다 비교한다. 함의는 부분
순서이고, 반대칭성 덕분에 두 방향의 함의를 등식으로 바꿀 수 있다. 이 내용은 `Himpl` 장에서 다룬다.
-/

def himpl (P Q : Hprop) := ∀ h, P h → Q h

def qimpl (P Q : Post) := ∀ v, himpl (P v) (Q v)

theorem himpl_refl (P : Hprop) : himpl P P := fun _ h => h

theorem himpl_trans {P Q R : Hprop} (pq : himpl P Q) (qr : himpl Q R) : himpl P R :=
  fun h p => qr h (pq h p)

theorem himpl_antisymm {P Q : Hprop} (pq : himpl P Q) (qp : himpl Q P) : P = Q :=
  funext fun h => propext ⟨pq h, qp h⟩

theorem qimpl_refl (Q : Post) : qimpl Q Q := fun _ => himpl_refl _

/-!
### 분리곱의 성질

`hstar`는 `hempty`를 항등원으로 하는 가환 모노이드를 이룬다. 이 법칙들은 등식이므로 `rw`와 `simp only`로 힙
술어를 재배열할 때 쓸 수 있다. `hstar_intro`는 서로소인 두 힙에서 `hstar`의 증명을 만든다.
-/

theorem hstar_intro {P Q : Hprop} {a b : Heap} (pa : P a) (qb : Q b) (d : disjoint a b) :
    hstar P Q (union a b) := ⟨a, b, d, pa, qb, rfl⟩

theorem hstar_comm (P Q : Hprop) : hstar P Q = hstar Q P := by
  have swap (A B : Hprop) : himpl (hstar A B) (hstar B A) := by
    rintro h ⟨a, b, disj, ha, hb, rfl⟩
    exact ⟨b, a, mapDisjoint_symm disj, hb, ha, union_comm disj⟩
  exact himpl_antisymm (swap P Q) (swap Q P)

theorem hstar_hempty_l (P : Hprop) : hstar hempty P = P := by
  apply himpl_antisymm
  · rintro _ ⟨a, b, _, (rfl : a = empty), hb, rfl⟩
    simpa using hb
  · intro h hp
    exact ⟨empty, h, empty_disjoint h, rfl, hp, (union_empty_l h).symm⟩

theorem hstar_hempty_r (P : Hprop) : hstar P hempty = P := by
  rw [hstar_comm, hstar_hempty_l]

theorem hstar_assoc (P Q R : Hprop) : hstar (hstar P Q) R = hstar P (hstar Q R) := by
  apply himpl_antisymm
  · rintro _ ⟨_, c, d, ⟨a, b, ab, pa, qb, rfl⟩, rc, rfl⟩
    obtain ⟨ac, bc⟩ := disjoint_union_l.mp d
    exact ⟨a, union b c, disjoint_union_r.mpr ⟨ab, ac⟩, pa,
      ⟨b, c, bc, qb, rc, rfl⟩, union_assoc a b c⟩
  · rintro _ ⟨a, _, d, pa, ⟨b, c, bc, qb, rc, rfl⟩, rfl⟩
    obtain ⟨ab, ac⟩ := disjoint_union_r.mp d
    exact ⟨union a b, c, disjoint_union_l.mpr ⟨ac, bc⟩,
      ⟨a, b, ab, pa, qb, rfl⟩, rc, (union_assoc a b c).symm⟩

theorem hstar_left_comm (P Q R : Hprop) : hstar P (hstar Q R) = hstar Q (hstar P R) := by
  rw [← hstar_assoc, hstar_comm P Q, hstar_assoc]

/-!
분리곱은 단조적이다. 한쪽만 바꾸는 두 정리는 함의에 대한 프레임 성질이다.
-/

theorem hstar_mono {P P' Q Q' : Hprop} (lp : himpl P P') (rq : himpl Q Q') :
    himpl (hstar P Q) (hstar P' Q') := by
  rintro _ ⟨a, b, dab, pa, qb, rfl⟩
  exact ⟨a, b, dab, lp _ pa, rq _ qb, rfl⟩

theorem himpl_frame_l {P Q : Hprop} (F : Hprop) (imp : himpl P Q) :
    himpl (hstar P F) (hstar Q F) := hstar_mono imp (himpl_refl F)

theorem himpl_frame_r {P Q : Hprop} (F : Hprop) (imp : himpl P Q) :
    himpl (hstar F P) (hstar F Q) := hstar_mono (himpl_refl F) imp

/-!
### 순수 명제, 한정자, 셀의 성질

`P` 옆에 놓인 순수 명제는 힙 술어 밖으로 꺼내 일반 논리의 명제로 다룰 수 있다. 두 보조정리 모두 오른쪽에서
명제를 앞에 둔다.
-/

theorem hstar_pure_l (p : Prop) (P : Hprop) (h : Heap) :
    hstar (hpure p) P h ↔ p ∧ P h := by
  constructor
  · rintro ⟨a, b, _, ⟨pr, (rfl : a = empty)⟩, pb, rfl⟩
    exact ⟨pr, by simpa using pb⟩
  · rintro ⟨pr, ph⟩
    exact ⟨empty, h, empty_disjoint h, ⟨pr, rfl⟩, ph, (union_empty_l h).symm⟩

theorem hstar_pure_r (P : Hprop) (p : Prop) (h : Heap) :
    hstar P (hpure p) h ↔ p ∧ P h := by
  rw [hstar_comm, hstar_pure_l]

/-!
존재 한정자는 `hstar`와 양방향으로 자리를 바꿀 수 있어 등식이 된다. 전칭 한정자에 대해서는 한 방향만 적는다.
-/

theorem hstar_hexists (J : α → Hprop) (F : Hprop) :
    hstar (hexists J) F = hexists (fun x => hstar (J x) F) := by
  apply himpl_antisymm
  · rintro h ⟨a,b,d,⟨x,p⟩,fb,e⟩
    exact ⟨x,a,b,d,p,fb,e⟩
  · rintro h ⟨x,a,b,d,p,fb,e⟩
    exact ⟨a,b,d,⟨x,p⟩,fb,e⟩

theorem hstar_hforall (P : Hprop) (J : α → Hprop) :
    himpl (hstar (hforall J) P) (hforall (fun x => hstar (J x) P)) := by
  rintro h ⟨a,b,d,pa,pb,e⟩ x
  exact ⟨a,b,d,pa x,pb,e⟩

/-!
다음 규칙들은 함의의 양쪽에서 한정자를 도입하거나 제거한다. 이름 끝의 `_l`과 `_r`이 어느 쪽인지를 나타낸다.
-/

theorem himpl_hexists_l {P : Hprop} {J : α → Hprop} (m : ∀ x, himpl (J x) P) :
    himpl (hexists J) P := fun h ⟨x,p⟩ => m x h p

theorem himpl_hexists_r {P : Hprop} {J : α → Hprop} (x : α) (m : himpl P (J x)) :
    himpl P (hexists J) := fun h p => ⟨x,m h p⟩

theorem himpl_hexists {J K : α → Hprop} (m : ∀ x, himpl (J x) (K x)) :
    himpl (hexists J) (hexists K) := fun h ⟨x,p⟩ => ⟨x,m x h p⟩

theorem himpl_hforall_l {P : Hprop} {J : α → Hprop} (x : α) (m : himpl (J x) P) :
    himpl (hforall J) P := fun h p => m h (p x)

theorem himpl_hforall_r {P : Hprop} {J : α → Hprop} (m : ∀ x, himpl P (J x)) :
    himpl P (hforall J) := fun h p x => m x h p

theorem himpl_hforall {J K : α → Hprop} (m : ∀ x, himpl (J x) (K x)) :
    himpl (hforall J) (hforall K) := fun h holds x => m x h (holds x)

/-!
같은 위치의 두 셀은 서로소일 수 없으므로 그런 사전 조건은 모순이다. 따라서 `hstar (hsingle p v)
(hsingle q w)`가 성립하면 `p`와 `q`가 다르다는 것을 알 수 있다.
-/

theorem hstar_hsingle_same_loc (p : Loc) (v w : Val) :
    himpl (hstar (hsingle p v) (hsingle p w)) (hpure False) := by
  rintro h ⟨a,b,d,(rfl : a = single p v),(rfl : b = single p w),_⟩
  exact False.elim ((disjoint_single_single ..).mp d rfl)

/-!
마지막 보조정리는 더 큰 술어 안에서 `P`를 `P'`로 바꾼다. 왼쪽에서 `P`와 나머지 프레임 `F`를 찾고, `P`를
바꾼 다음 `P'`와 `F`로 증명을 마무리한다. `LibSepSimpl`의 매크로 `slf_xchange`가 이 보조정리를 적용한다.
-/

theorem xchange_lemma {P P' H H' F : Hprop} (changeP : himpl P P')
    (find : himpl H (hstar P F)) (finish : himpl (hstar P' F) H') : himpl H H' :=
  himpl_trans find (himpl_trans (himpl_frame_l F changeP) finish)

/-!
## 트리플

`triple t P Q`는 `P`를 만족하는 모든 힙에서 `t`의 모든 실행이 종료하고 그 값과 힙이 `Q`를 만족한다는
뜻이다. `Eval`이 종료를 보장하므로 이것은 완전 정확성이다. 포인터를 반환하는 함수의 사후 조건은
`fun r => hexists fun p => hstar (hpure (r = .loc p)) ...` 꼴이다. 뒤에 나오는 `triple_ref`가 그 예다.
-/

def triple (t : Trm) (P : Hprop) (Q : Post) := ∀ h, P h → Eval h t Q

theorem triple_val (v : Val) (Q : Post) : triple (.val v) (Q v) Q :=
  fun _ hv => .val hv

/-!
### 의미론의 구조적 성질

트리플의 구조 규칙은 `Eval`의 두 성질에서 나온다. 첫째, 사후 조건을 약하게 바꿀 수 있다.
-/

theorem eval_conseq {s t P} (e : Eval s t P) {Q : Post} (w : qimpl P Q) : Eval s t Q := by
  induction e generalizing Q with
  | val hv => exact .val (w _ _ hv)
  | fn hv => exact .fn (w _ _ hv)
  | fixpoint hv => exact .fixpoint (w _ _ hv)
  | appLeft notVal first _ _ ih => exact .appLeft notVal first (fun v s hs => ih v s hs w)
  | appRight notVal first _ _ ih => exact .appRight notVal first (fun v s hs => ih v s hs w)
  | appFn _ ih => exact .appFn (ih w)
  | appFix _ ih => exact .appFix (ih w)
  | seq first _ _ ih => exact .seq first (fun v s hs => ih v s hs w)
  | letIn first _ _ ih => exact .letIn first (fun v s hs => ih v s hs w)
  | ite b _ ih => exact .ite b (ih w)
  | unop op post => exact .unop op (fun v hv => w _ _ (post v hv))
  | binop op post => exact .binop op (fun v hv => w _ _ (post v hv))
  | ref post => exact .ref (fun p fresh => w _ _ (post p fresh))
  | get mem post => exact .get mem (w _ _ post)
  | set mem post => exact .set mem (w _ _ post)
  | free mem post => exact .free mem (w _ _ post)

/-!
둘째, 서로소인 메모리를 더해도 실행은 영향을 받지 않고 그 메모리도 그대로 남는다.

증명은 평가에 대한 귀납법이다. 눈여겨볼 경우는 할당이다. 힙이 커지면 고를 수 있는 위치가 줄지만, 합집합에서
비어 있는 위치는 작은 힙에서도 비어 있다. 작은 힙에 대한 `Eval`은 비어 있는 위치를 모두 다루고 있으므로 그
가정을 쓰면 된다. 실행 하나만 기술하는 의미론이라면 이렇게 할 수 없다. 비공개 정의 `framedPost`는 귀납법에
쓰려고 프레임을 더한 사후 조건을 풀어 쓴 것이고, `eval_frame`은 그 결과를 `hstar`로 다시 쓴 것이다.
-/

private def framedPost (f : Heap) (Q : Post) : Post := fun v h =>
  ∃ s, disjoint s f ∧ Q v s ∧ h = union s f

private theorem framedEval {s t Q} (run : Eval s t Q) (f : Heap) (d : disjoint s f) :
    Eval (union s f) t (framedPost f Q) := by
  induction run with
  | val hv => exact .val ⟨_, d, hv, rfl⟩
  | fn hv => exact .fn ⟨_, d, hv, rfl⟩
  | fixpoint hv => exact .fixpoint ⟨_, d, hv, rfl⟩
  | appLeft notVal _ _ ih₁ ih₂ =>
    apply Eval.appLeft notVal (ih₁ d)
    rintro v _ ⟨s', ds, hs, rfl⟩
    exact ih₂ v s' hs ds
  | appRight notVal _ _ ih₁ ih₂ =>
    apply Eval.appRight notVal (ih₁ d)
    rintro v _ ⟨s', ds, hs, rfl⟩
    exact ih₂ v s' hs ds
  | appFn _ ih => exact .appFn (ih d)
  | appFix _ ih => exact .appFix (ih d)
  | seq _ _ ih₁ ih₂ =>
    apply Eval.seq (ih₁ d)
    rintro v _ ⟨s', ds, hs, rfl⟩
    exact ih₂ v s' hs ds
  | letIn _ _ ih₁ ih₂ =>
    apply Eval.letIn (ih₁ d)
    rintro v _ ⟨s', ds, hs, rfl⟩
    exact ih₂ v s' hs ds
  | ite b _ ih => exact .ite b (ih d)
  | unop op post => exact .unop op (fun v hv => ⟨_, d, post v hv, rfl⟩)
  | binop op post => exact .binop op (fun v hv => ⟨_, d, post v hv, rfl⟩)
  | @ref small _ _ post =>
    apply Eval.ref
    intro p fresh
    classical
    have noneAt : (union small f).get p = none := by
      apply Classical.byContradiction
      exact fresh
    obtain ⟨localFree, frameFree⟩ := union_get_none.mp noneAt
    exact ⟨_, disjoint_update _ d frameFree, post p (fun h => h localFree), update_union ..⟩
  | get found post => exact .get (get_union_of_some found) ⟨_, d, post, rfl⟩
  | set allocated post =>
    exact .set (indom_union_left allocated)
      ⟨_, disjoint_update _ d ((d _).resolve_left allocated), post, update_union ..⟩
  | free allocated post =>
    exact .free (indom_union_left allocated)
      ⟨_, disjoint_remove _ d, post, remove_union _ _ _ ((d _).resolve_left allocated)⟩

theorem eval_frame {s t Q} (run : Eval s t Q) (f : Heap) (d : disjoint s f) :
    Eval (union s f) t (fun v => hstar (Q v) (· = f)) := by
  apply eval_conseq (framedEval run f d)
  rintro v h ⟨a, da, qa, rfl⟩
  exact ⟨a, f, da, qa, rfl, rfl⟩

/-!
### 구조 규칙

귀결 규칙은 사전 조건을 강하게, 사후 조건을 약하게 바꾼다. 프레임 규칙은 프로그램이 건드리지 않는 술어 `F`를
덧붙인다. 명세를 지역적으로 쓸 수 있는 것은 이 규칙 덕분이다.
-/

theorem triple_conseq {t : Trm} {P P' : Hprop} {Q Q' : Post} (pre : himpl P P')
    (ht : triple t P' Q') (post : qimpl Q' Q) : triple t P Q :=
  fun s hs => eval_conseq (ht s (pre s hs)) post

theorem triple_frame {t : Trm} {P F : Hprop} {Q : Post} (run : triple t P Q) :
    triple t (hstar P F) (fun v => hstar (Q v) F) := by
  rintro _ ⟨s, f, ds, ps, ff, rfl⟩
  apply eval_conseq (framedEval (run s ps) f ds)
  rintro v _ ⟨s', ds', qs', rfl⟩
  exact ⟨s', f, ds', qs', ff, rfl⟩

/-!
추출 규칙은 사전 조건에 있는 순수 명제나 존재 한정자를 증명의 문맥으로 옮긴다. 전칭 한정자라면 필요한
인스턴스를 고른다.
-/

theorem triple_hpure (t : Trm) (p : Prop) (P : Hprop) (Q : Post)
    (run : p → triple t P Q) : triple t (hstar (hpure p) P) Q := by
  intro s hs
  obtain ⟨hp, hP⟩ := (hstar_pure_l _ _ _).mp hs
  exact run hp s hP

theorem triple_hexists (t : Trm) (J : α → Hprop) (Q : Post)
    (run : ∀ x, triple t (J x) Q) : triple t (hexists J) Q := by
  rintro s ⟨x, hx⟩
  exact run x s hx

theorem triple_hforall (t : Trm) (J : α → Hprop) (x : α) (Q : Post)
    (run : triple t (J x) Q) : triple t (hforall J) Q :=
  fun s hs => run s (hs x)

/-!
### 힙을 다루는 연산의 규칙

각 규칙은 연산이 사용하는 셀만 언급한다. 나머지 힙은 프레임 규칙이 처리한다. `triple_set'`과
`triple_free'`는 결과가 단위 값이라는 사실까지 적은 버전이다.
-/

theorem triple_ref (v : Val) : triple (unary .ref v) hempty
    (fun r => hexists (fun p => hstar (hpure (r = .loc p)) (hsingle p v))) := by
  rintro s (rfl : s = empty)
  apply Eval.ref
  intro p _
  refine ⟨p, (hstar_pure_l _ _ _).mpr ⟨rfl, ?_⟩⟩
  exact update_empty _ _

theorem triple_get (v : Val) (p : Loc) : triple (unary .get (.loc p)) (hsingle p v)
    (fun r => hstar (hpure (r = v)) (hsingle p v)) := by
  rintro s (rfl : s = single p v)
  exact Eval.get (by simp) ((hstar_pure_l _ _ _).mpr ⟨rfl,rfl⟩)

theorem triple_set' (old v : Val) (p : Loc) :
    triple (binary .set (.loc p) v) (hsingle p old)
      (fun r => hstar (hpure (r = .unit)) (hsingle p v)) := by
  rintro s (rfl : s = single p old)
  exact Eval.set ((indom_single_eq ..).mpr rfl)
    ((hstar_pure_l _ _ _).mpr ⟨rfl, update_single p v old⟩)

theorem triple_set (old v : Val) (p : Loc) :
    triple (binary .set (.loc p) v) (hsingle p old) (fun _ => hsingle p v) := by
  rintro s (rfl : s = single p old)
  exact Eval.set ((indom_single_eq ..).mpr rfl) (update_single p v old)

theorem triple_free' (v : Val) (p : Loc) :
    triple (unary .free (.loc p)) (hsingle p v) (fun r => hpure (r = .unit)) := by
  rintro s (rfl : s = single p v)
  exact Eval.free ((indom_single_eq ..).mpr rfl) ⟨rfl, remove_single p v⟩

theorem triple_free (v : Val) (p : Loc) :
    triple (unary .free (.loc p)) (hsingle p v) (fun _ => hempty) := by
  rintro s (rfl : s = single p v)
  exact Eval.free ((indom_single_eq ..).mpr rfl) (remove_single p v)

/-!
## 나머지 구성

여기서부터 나오는 선언은 `Full` 이름공간에 속한다.
-/

namespace Full

/-!
### 유도된 평가 규칙

규칙 `Eval.appLeft`와 `Eval.appRight`는 값이 아닌 항을 요구한다. 다음 두 보조정리는 항이 이미 값인지 경우를
나누어 이 조건을 없앤다. 세 번째는 `rand`에 특화한 규칙이다.
-/

theorem eval_app_left {s : Heap} {t u : Trm} {R Q : Post} (first : Eval s t R)
    (rest : ∀ v s', R v s' → Eval s' (.app (.val v) u) Q) : Eval s (.app t u) Q := by
  by_cases isVal : trmIsVal t
  · obtain ⟨v, rfl⟩ := isVal
    cases first with
    | val hv => exact rest v s hv
  · exact .appLeft isVal first rest

theorem eval_app_right {s : Heap} {v : Val} {u : Trm} {R Q : Post} (first : Eval s u R)
    (rest : ∀ w s', R w s' → Eval s' (.app (.val v) (.val w)) Q) :
    Eval s (.app (.val v) u) Q := by
  by_cases isVal : trmIsVal u
  · obtain ⟨w, rfl⟩ := isVal
    cases first with
    | val hw => exact rest w s hw
  · exact .appRight isVal first rest

theorem eval_rand {s : Heap} {n : Int} {Q : Post} (pos : n > 0)
    (post : ∀ i, 0 ≤ i → i < n → Q (.int i) s) : Eval s (unary .rand (.int n)) Q := by
  apply Eval.unop (.rand pos)
  rintro _ ⟨i, rfl, lo, hi⟩
  exact post i lo hi

/-!
`evalLike t u`는 `t`가 만족하는 모든 사후 조건을 `u`도 만족한다는 뜻이다. 예를 들어 `u`가 다른 선택지 없이
`t`로 축약되면 성립한다. 이 관계는 `Rules` 장에서 살펴본다.
-/

def evalLike (t u : Trm) := ∀ s Q, Eval s t Q → Eval s u Q

/-!
### 작은 단계 의미론에 대한 건전성

`Eval`을 프로그램 동작의 정의로 삼으면 `triple`은 정의에 따라 건전하다. 작은 단계 의미론에서 출발하면 증명할
것이 생긴다. `triple t P Q`가 성립할 때 `P`를 만족하는 힙에서 시작한 `t`의 모든 실행은 다음을 만족해야 한다.

  - 종료한다.
  - 막히지 않는다.
  - 값에 도달하면 `Q`를 만족한다.

`Terminates s t`는 귀납적으로 정의한다. 한 단계로 갈 수 있는 모든 구성이 종료하면 `(s, t)`도 종료한다. 값은
한 단계도 진행할 수 없으므로 종료한다. `safe`와 `correct`는 `Steps`로 도달할 수 있는 모든 구성에 관한
성질이다.
-/

inductive Terminates : Heap → Trm → Prop where
  | step {s t} : (∀ s' t', Step s t s' t' → Terminates s' t') → Terminates s t

def safe (s : Heap) (t : Trm) := ∀ s' t', Steps Step s t s' t' → notstuck Step s' t'

def correct (s : Heap) (t : Trm) (Q : Post) := ∀ s' v, Steps Step s t s' (.val v) → Q v s'

/-!
증명에는 중간 판단이 필요하다. `SEval s t Q`는 `t`가 `Q`를 만족하는 값이거나, `(s, t)`가 한 단계 진행할 수
있고 어느 쪽으로 진행하더라도 다시 `SEval`을 만족하는 구성에 이를 때 성립한다.
-/

inductive SEval : Heap → Trm → Post → Prop where
  | val {s v} {Q : Post} : Q v s → SEval s (.val v) Q
  | step {s t} {Q : Post} : reducible Step s t →
    (∀ s' t', Step s t s' t' → SEval s' t' Q) → SEval s t Q

/-!
이 판단에서 세 성질이 모두 나온다. `Triples` 장은 그 장의 언어에 대해 이 세 증명을 연습문제로 낸다. 먼저 풀어
보고 나서 읽는 편이 좋다.
-/

theorem step_val {s s' : Heap} {v : Val} {t : Trm} : ¬ Step s (.val v) s' t := by
  intro st
  cases st

theorem seval_terminates {s t Q} (run : SEval s t Q) : Terminates s t := by
  induction run with
  | val _ => exact .step fun _ _ st => (step_val st).elim
  | step _ _ ih => exact .step ih

theorem seval_safe {s t Q} (run : SEval s t Q) : safe s t := by
  intro s' t' path
  induction path with
  | refl s t =>
    cases run with
    | val _ => exact .inl ⟨_, rfl⟩
    | step can _ => exact .inr can
  | cons st _ ih =>
    cases run with
    | val _ => exact (step_val st).elim
    | step _ next => exact ih (next _ _ st)

theorem seval_correct {s t Q} (run : SEval s t Q) : correct s t Q := by
  induction run with
  | val hv =>
    intro s' w path
    cases path with
    | refl => exact hv
    | cons st _ => exact (step_val st).elim
  | step can _ ih =>
    intro s' w path
    cases path with
    | refl =>
      obtain ⟨_, _, st⟩ := can
      exact (step_val st).elim
    | cons st rest => exact ih _ _ st _ _ rest

/-!
남은 일은 `Eval`이 `SEval`을 함의함을 보이는 것이다. 기본 연산은 결과값의 선택을 제외하면 한 가지 방식으로만
축약되고, 두 번째 인수를 기다리는 연산은 전혀 축약되지 않는다.
-/

theorem step_partial {s s' op a b P t} (e : EvalBinop op a b P) :
    ¬ Step s (unary op a) s' t := by
  intro st
  cases st with
  | unop e' _ => cases e <;> cases e'
  | appLeft inner | appRight inner => exact step_val inner
  | ref _ | get _ | free _ => cases e

theorem step_partial_set {s s' a t} : ¬ Step s (unary .set a) s' t := by
  intro st
  cases st with
  | unop e' _ => cases e'
  | appLeft inner => exact step_val inner
  | appRight inner => exact step_val inner

theorem step_unop {s s' op a P t} (e : EvalUnop op a P) (st : Step s (unary op a) s' t) :
    ∃ w, t = .val w ∧ s' = s ∧ P w := by
  cases st with
  | unop e' h =>
    refine ⟨_, rfl, rfl, ?_⟩
    cases e <;> cases e' <;> exact h
  | appLeft inner | appRight inner => exact (step_val inner).elim
  | ref _ | get _ | free _ => cases e

theorem binop_result {op a b P} (e : EvalBinop op a b P) : ∃ w, P w := by
  cases e <;> exact ⟨_, rfl⟩

theorem step_binop {s s' op a b P t} (e : EvalBinop op a b P)
    (st : Step s (binary op a b) s' t) : ∃ w, t = .val w ∧ s' = s ∧ P w := by
  cases st with
  | binop e' h =>
    refine ⟨_, rfl, rfl, ?_⟩
    cases e <;> cases e' <;> first | exact h | (cases h; grind)
  | appLeft inner => exact (step_partial e inner).elim
  | set _ => cases e

/-!
부분항을 먼저 평가하는 구문마다 그 부분항의 실행과 나머지 실행을 이어 붙이는 보조정리를 둔다. 증명은 모두
첫 번째 `SEval`에 대한 귀납법이다.
-/

theorem seval_seq {s t u} {R Q : Post} (first : SEval s t R)
    (rest : ∀ v s', R v s' → SEval s' u Q) : SEval s (.seq t u) Q := by
  induction first with
  | val hv =>
    refine .step ⟨_, _, .seq⟩ ?_
    intro s' t' st
    cases st with
    | seqCtx inner => exact (step_val inner).elim
    | seq => exact rest _ _ hv
  | step can _ ih =>
    obtain ⟨_, _, go⟩ := can
    refine .step ⟨_, _, .seqCtx go⟩ ?_
    intro s' t' st
    cases st with
    | seqCtx inner => exact ih _ _ inner rest
    | seq => exact (step_val go).elim

theorem seval_let {s x t u} {R Q : Post} (first : SEval s t R)
    (rest : ∀ v s', R v s' → SEval s' (subst x v u) Q) : SEval s (.letIn x t u) Q := by
  induction first with
  | val hv =>
    refine .step ⟨_, _, .letIn⟩ ?_
    intro s' t' st
    cases st with
    | letCtx inner => exact (step_val inner).elim
    | letIn => exact rest _ _ hv
  | step can _ ih =>
    obtain ⟨_, _, go⟩ := can
    refine .step ⟨_, _, .letCtx go⟩ ?_
    intro s' t' st
    cases st with
    | letCtx inner => exact ih _ _ inner rest
    | letIn => exact (step_val go).elim

theorem seval_app_left {s t u} {R Q : Post} (first : SEval s t R)
    (rest : ∀ v s', R v s' → SEval s' (.app (.val v) u) Q) : SEval s (.app t u) Q := by
  induction first with
  | val hv => exact rest _ _ hv
  | @step s t _ can _ ih =>
    obtain ⟨_, _, go⟩ := can
    refine .step ⟨_, _, .appLeft go⟩ ?_
    intro s' t' st
    cases st with
    | appLeft inner => exact ih _ _ inner rest
    | binop e _ => exact (step_partial e go).elim
    | set _ => exact (step_partial_set go).elim
    | _ => exact (step_val go).elim

theorem seval_app_right {s v u} {R Q : Post} (first : SEval s u R)
    (rest : ∀ w s', R w s' → SEval s' (.app (.val v) (.val w)) Q) :
    SEval s (.app (.val v) u) Q := by
  induction first with
  | val hw => exact rest _ _ hw
  | @step s u _ can _ ih =>
    obtain ⟨_, _, go⟩ := can
    refine .step ⟨_, _, .appRight go⟩ ?_
    intro s' t' st
    cases st with
    | appLeft inner => exact (step_val inner).elim
    | appRight inner => exact ih _ _ inner rest
    | _ => exact (step_val go).elim

/-!
핵심 귀납법에서 `ref`의 경우에는 프로그램이 한 단계 진행할 수 있도록 비어 있는 위치가 있어야 한다. 힙은 유한
맵이므로 `exists_fresh`로 그런 위치를 얻는다.
-/

theorem seval_of_eval {s t Q} (run : Eval s t Q) : SEval s t Q := by
  induction run with
  | val hv => exact .val hv
  | fn hv =>
    refine .step ⟨_, _, .fn⟩ fun _ _ st => ?_
    cases st
    exact .val hv
  | fixpoint hv =>
    refine .step ⟨_, _, .fixpoint⟩ fun _ _ st => ?_
    cases st
    exact .val hv
  | appLeft _ _ _ first rest => exact seval_app_left first rest
  | appRight _ _ _ first rest => exact seval_app_right first rest
  | appFn _ ih =>
    refine .step ⟨_, _, .appFn⟩ fun _ _ st => ?_
    cases st with
    | appFn => exact ih
    | appLeft inner | appRight inner => exact (step_val inner).elim
  | appFix _ ih =>
    refine .step ⟨_, _, .appFix⟩ fun _ _ st => ?_
    cases st with
    | appFix => exact ih
    | appLeft inner | appRight inner => exact (step_val inner).elim
  | seq _ _ first rest => exact seval_seq first rest
  | letIn _ _ first rest => exact seval_let first rest
  | ite b _ ih =>
    refine .step ⟨_, _, .ite b⟩ fun _ _ st => ?_
    cases st
    exact ih
  | unop op post =>
    refine .step ?_ fun _ _ st => ?_
    · cases op with
      | neg b => exact ⟨_, _, .unop (.neg b) rfl⟩
      | opp n => exact ⟨_, _, .unop (.opp n) rfl⟩
      | rand pos => exact ⟨_, _, .unop (.rand pos) ⟨0, rfl, Int.le_refl _, pos⟩⟩
    · obtain ⟨w, rfl, rfl, hw⟩ := step_unop op st
      exact .val (post w hw)
  | binop op post =>
    refine .step ?_ fun _ _ st => ?_
    · obtain ⟨w, hw⟩ := binop_result op
      exact ⟨_, _, .binop op hw⟩
    · obtain ⟨w, rfl, rfl, hw⟩ := step_binop op st
      exact .val (post w hw)
  | @ref s v _ post =>
    obtain ⟨p, free, _⟩ := exists_fresh 0 s
    refine .step ⟨_, _, .ref free⟩ fun _ _ st => ?_
    cases st with
    | ref free => exact .val (post _ free)
    | unop e _ => cases e
    | appLeft inner | appRight inner => exact (step_val inner).elim
  | get found post =>
    refine .step ⟨_, _, .get found⟩ fun _ _ st => ?_
    cases st with
    | get found' =>
      cases found.symm.trans found'
      exact .val post
    | unop e _ => cases e
    | appLeft inner | appRight inner => exact (step_val inner).elim
  | set allocated post =>
    refine .step ⟨_, _, .set allocated⟩ fun _ _ st => ?_
    cases st with
    | set _ => exact .val post
    | binop e _ => cases e
    | appLeft inner => exact (step_partial_set inner).elim
  | free allocated post =>
    refine .step ⟨_, _, .free allocated⟩ fun _ _ st => ?_
    cases st with
    | free _ => exact .val post
    | unop e _ => cases e
    | appLeft inner | appRight inner => exact (step_val inner).elim

theorem triple_sound {t : Trm} {P : Hprop} {Q : Post} (spec : triple t P Q) (s : Heap)
    (pre : P s) : Terminates s t ∧ safe s t ∧ correct s t Q := by
  have run := seval_of_eval (spec s pre)
  exact ⟨seval_terminates run, seval_safe run, seval_correct run⟩

/-!
### 함의의 추가 성질

처음 두 등식은 자명한 순수 명제와 모순인 순수 명제에 관한 것이다. 나머지 두 보조정리는 함의의 양쪽에 있는
순수 명제를 다룬다. 왼쪽에 있으면 가정이 되고, 오른쪽에 있으면 증명해야 할 목표가 된다.
-/

theorem hempty_eq_hpure_true : hempty = hpure True :=
  funext fun _ => propext ⟨fun e => ⟨trivial, e⟩, fun h => h.2⟩

theorem hfalse_hstar_any (H : Hprop) : hstar (hpure False) H = hpure False :=
  himpl_antisymm (fun h hh => ((hstar_pure_l _ _ h).mp hh).1.elim) (fun _ hh => hh.1.elim)

theorem himpl_hstar_hpure_l {p : Prop} {P Q : Hprop} (under : p → himpl P Q) :
    himpl (hstar (hpure p) P) Q := fun h hh =>
  let ⟨hp, holds⟩ := (hstar_pure_l _ _ h).mp hh
  under hp h holds

theorem himpl_hstar_hpure_r {p : Prop} {P Q : Hprop} (hp : p) (imp : himpl P Q) :
    himpl P (hstar (hpure p) Q) := fun h holds => (hstar_pure_l _ _ h).mpr ⟨hp, imp h holds⟩

/-!
### 분리 함의

`hwand P Q`는 `P`를 만족하는 서로소인 힙을 더하면 `Q`를 만족하게 되는 힙을 기술한다. 여기서는 이미 있는
연산자로 정의한다. 즉 `P`와 합쳤을 때 `Q`를 함의하는 어떤 `F`다. `Wand` 장은 더해지는 힙을 직접 한정하는
방식으로 정의한다. 두 정의 모두 동치 `hwand_equiv`를 만족하고 이 동치가 연산자를 유일하게 결정하므로, 둘은
같은 힙을 기술한다.

`qwand`는 사후 조건에 대한 버전이다.
-/

def hwand (P Q : Hprop) : Hprop :=
  hexists fun F => hstar F (hpure (himpl (hstar P F) Q))

theorem hwand_equiv {P F Q : Hprop} : himpl F (hwand P Q) ↔ himpl (hstar P F) Q := by
  constructor
  · rintro imp _ ⟨a, b, d, pa, fb, rfl⟩
    obtain ⟨G, hG⟩ := imp b fb
    obtain ⟨enough, gb⟩ := (hstar_pure_r _ _ _).mp hG
    exact enough _ ⟨a, b, d, pa, gb, rfl⟩
  · intro imp h fh
    exact ⟨F, (hstar_pure_r _ _ _).mpr ⟨imp, fh⟩⟩

theorem hwand_cancel (P Q : Hprop) : himpl (hstar P (hwand P Q)) Q :=
  hwand_equiv.mp (himpl_refl _)

def qwand (P Q : Post) : Hprop := hforall fun v => hwand (P v) (Q v)

theorem qwand_equiv {F : Hprop} {P Q : Post} :
    himpl F (qwand P Q) ↔ qimpl (fun v => hstar (P v) F) Q :=
  ⟨fun imp v => hwand_equiv.mp (himpl_trans imp (himpl_hforall_l v (himpl_refl _))),
   fun imp => himpl_hforall_r fun v => hwand_equiv.mpr (imp v)⟩

theorem qwand_cancel (P Q : Post) : qimpl (fun v => hstar (P v) (qwand P Q)) Q :=
  qwand_equiv.mp (himpl_refl _)

/-!
### 추가 구조 규칙

`triple_hpure'`는 사전 조건이 순수 명제뿐인 경우를 다룬다. `triple_named_heap`을 쓰면 처음 힙에 이름을 붙일 수
있다.
-/

theorem triple_hpure' {t : Trm} {p : Prop} {Q : Post} (run : p → triple t hempty Q) :
    triple t (hpure p) Q := by
  rw [← hstar_hempty_r (hpure p)]
  exact triple_hpure t p hempty Q run

theorem triple_named_heap {t : Trm} {P : Hprop} {Q : Post}
    (run : ∀ h, P h → triple t (· = h) Q) : triple t P Q :=
  fun h holds => run h holds h rfl

/-!
`triple_conseq_frame`은 귀결 규칙과 프레임 규칙을 합친 것이다. 쓰려면 프레임 `F`가 무엇인지 정해야 한다.
`triple_ramified_frame`은 프레임을 분리 함의로 표현하므로 `F`를 고를 필요 없이 함의 하나만 증명하면 된다.
-/

theorem triple_conseq_frame {t : Trm} {P P₁ F : Hprop} {Q Q₁ : Post} (run : triple t P₁ Q₁)
    (split : himpl P (hstar P₁ F)) (join : qimpl (fun v => hstar (Q₁ v) F) Q) : triple t P Q :=
  triple_conseq split (triple_frame run) join

theorem triple_ramified_frame {t : Trm} {P P₁ : Hprop} {Q Q₁ : Post} (run : triple t P₁ Q₁)
    (split : himpl P (hstar P₁ (qwand Q₁ Q))) : triple t P Q :=
  triple_conseq_frame run split (qwand_cancel Q₁ Q)

/-!
`Wand` 장은 힙 술어의 논리합과 논리곱을 힙마다 따져 정의한다. 다음은 그에 대응하는 트리플 규칙이다.
논리합이면 두 경우를 모두 검증해야 하고, 논리곱이면 한쪽만 검증해도 된다.
-/

theorem triple_hor {t : Trm} {P P' : Hprop} {Q : Post} (left : triple t P Q)
    (right : triple t P' Q) : triple t (fun h => P h ∨ P' h) Q :=
  fun h holds => holds.elim (left h) (right h)

theorem triple_hand_l {t : Trm} {P : Hprop} (P' : Hprop) {Q : Post} (run : triple t P Q) :
    triple t (fun h => P h ∧ P' h) Q := fun h holds => run h holds.1

theorem triple_hand_r {t : Trm} (P : Hprop) {P' : Hprop} {Q : Post} (run : triple t P' Q) :
    triple t (fun h => P h ∧ P' h) Q := fun h holds => run h holds.2

/-!
### 항에 대한 규칙

구문마다 규칙이 하나씩 있다. `Rules` 장은 그 장의 언어로 이 규칙들을 소개한다. 값에 대한 규칙은 함의를
전제로 받으므로 증명을 마무리할 때 쓰기 좋다.
-/

theorem triple_eval_like {t u : Trm} {P : Hprop} {Q : Post} (sim : evalLike t u)
    (run : triple t P Q) : triple u P Q := fun h holds => sim h Q (run h holds)

theorem triple_val' (v : Val) {P : Hprop} {Q : Post} (imp : himpl P (Q v)) :
    triple (.val v) P Q := fun h holds => .val (imp h holds)

theorem triple_val_minimal (v : Val) : triple (.val v) hempty (fun r => hpure (r = v)) :=
  triple_val' v fun _ e => ⟨rfl, e⟩

theorem triple_fun (x : Var) (t : Trm) {P : Hprop} {Q : Post} (imp : himpl P (Q (.fn x t))) :
    triple (.fn x t) P Q := fun h holds => .fn (imp h holds)

theorem triple_fix (f x : Var) (t : Trm) {P : Hprop} {Q : Post}
    (imp : himpl P (Q (.fixpoint f x t))) : triple (.fixpoint f x t) P Q :=
  fun h holds => .fixpoint (imp h holds)

theorem triple_seq {t u : Trm} {P M : Hprop} {Q : Post} (first : triple t P (fun _ => M))
    (rest : triple u M Q) : triple (.seq t u) P Q :=
  fun h holds => .seq (first h holds) fun _ => rest

theorem triple_let {x : Var} {t u : Trm} {P : Hprop} {M Q : Post} (first : triple t P M)
    (rest : ∀ v, triple (subst x v u) (M v) Q) : triple (.letIn x t u) P Q :=
  fun h holds => .letIn (first h holds) rest

/-!
기본 연산은 대개 이미 아는 값을 반환한다. `triple_let_eq`는 그런 경우에 쓰는 let 규칙으로, 결과에 관한 등식을
꺼내 바로 값을 대입한다.
-/

theorem triple_let_eq {x : Var} {t u : Trm} {v : Val} {P M : Hprop} {Q : Post}
    (first : triple t P (fun r => hstar (hpure (r = v)) M)) (rest : triple (subst x v u) M Q) :
    triple (.letIn x t u) P Q :=
  triple_let first fun _ => triple_hpure _ _ _ _ fun e => e ▸ rest

theorem triple_let_val {x : Var} {v : Val} {u : Trm} {P : Hprop} {Q : Post}
    (rest : triple (subst x v u) P Q) : triple (.letIn x (.val v) u) P Q :=
  triple_let_eq (triple_val' v (himpl_hstar_hpure_r rfl (himpl_refl _))) rest

theorem triple_if (b : Bool) {t u : Trm} {P : Hprop} {Q : Post}
    (run : triple (if b then t else u) P Q) : triple (.ite (.val (.bool b)) t u) P Q :=
  fun h holds => .ite b (run h holds)

/-!
함수 호출은 함수 본문으로 축약된다. 재귀 함수라면 먼저 함수 자신을 그 이름에 대입한다.
-/

theorem triple_app_fun {x : Var} {v : Val} {t : Trm} {P : Hprop} {Q : Post}
    (run : triple (subst x v t) P Q) : triple (.app (.val (.fn x t)) (.val v)) P Q :=
  fun h holds => .appFn (run h holds)

theorem triple_app_fix {f x : Var} {v : Val} {t : Trm} {P : Hprop} {Q : Post}
    (run : triple (subst x v (subst f (.fixpoint f x t) t)) P Q) :
    triple (.app (.val (.fixpoint f x t)) (.val v)) P Q :=
  fun h holds => .appFix (run h holds)

/-!
### 순수 연산의 규칙

일반 규칙 둘이 관계 `EvalUnop`과 `EvalBinop`을 트리플로 바꾸며, 각 연산의 규칙은 그 인스턴스다. 이 연산들은
힙을 쓰지 않으므로 사전 조건이 모두 `hempty`다.
-/

theorem triple_unop {op : Prim} {v : Val} {A : Val → Prop} (e : EvalUnop op v A) :
    triple (unary op v) hempty (fun r => hpure (A r)) :=
  fun _ holds => .unop e fun _ hw => ⟨hw, holds⟩

theorem triple_binop {op : Prim} {v w : Val} {A : Val → Prop} (e : EvalBinop op v w A) :
    triple (binary op v w) hempty (fun r => hpure (A r)) :=
  fun _ holds => .binop e fun _ hr => ⟨hr, holds⟩

theorem triple_neg (b : Bool) :
    triple (unary .neg (.bool b)) hempty (fun r => hpure (r = .bool (!b))) := triple_unop (.neg b)

theorem triple_opp (n : Int) :
    triple (unary .opp (.int n)) hempty (fun r => hpure (r = .int (-n))) := triple_unop (.opp n)

theorem triple_rand {n : Int} (pos : n > 0) : triple (unary .rand (.int n)) hempty
    (fun r => hpure (∃ i, r = .int i ∧ 0 ≤ i ∧ i < n)) := triple_unop (.rand pos)

theorem triple_eq (v w : Val) :
    triple (binary .eq v w) hempty (fun r => hpure (r = .bool (valEq v w))) := triple_binop (.eq v w)

theorem triple_neq (v w : Val) :
    triple (binary .neq v w) hempty (fun r => hpure (r = .bool (!(valEq v w)))) :=
  triple_binop (.neq v w)

theorem triple_add (a b : Int) :
    triple (binary .add (.int a) (.int b)) hempty (fun r => hpure (r = .int (a + b))) :=
  triple_binop (.add a b)

theorem triple_sub (a b : Int) :
    triple (binary .sub (.int a) (.int b)) hempty (fun r => hpure (r = .int (a - b))) :=
  triple_binop (.sub a b)

theorem triple_mul (a b : Int) :
    triple (binary .mul (.int a) (.int b)) hempty (fun r => hpure (r = .int (a * b))) :=
  triple_binop (.mul a b)

theorem triple_div (a : Int) {b : Int} (nonzero : b ≠ 0) :
    triple (binary .div (.int a) (.int b)) hempty (fun r => hpure (r = .int (Int.tdiv a b))) :=
  triple_binop (.div a b nonzero)

theorem triple_mod (a : Int) {b : Int} (nonzero : b ≠ 0) :
    triple (binary .mod (.int a) (.int b)) hempty (fun r => hpure (r = .int (Int.tmod a b))) :=
  triple_binop (.mod a b nonzero)

theorem triple_le (a b : Int) :
    triple (binary .le (.int a) (.int b)) hempty (fun r => hpure (r = .bool (decide (a ≤ b)))) :=
  triple_binop (.le a b)

theorem triple_lt (a b : Int) :
    triple (binary .lt (.int a) (.int b)) hempty (fun r => hpure (r = .bool (decide (a < b)))) :=
  triple_binop (.lt a b)

theorem triple_ge (a b : Int) :
    triple (binary .ge (.int a) (.int b)) hempty (fun r => hpure (r = .bool (decide (a ≥ b)))) :=
  triple_binop (.ge a b)

theorem triple_gt (a b : Int) :
    triple (binary .gt (.int a) (.int b)) hempty (fun r => hpure (r = .bool (decide (a > b)))) :=
  triple_binop (.gt a b)

theorem triple_ptr_add (p : Loc) (n : Int) (nonneg : 0 ≤ (p : Int) + n) :
    triple (binary .ptrAdd (.loc p) (.int n)) hempty
      (fun r => hpure (r = .loc ((p : Int) + n).toNat)) :=
  triple_binop (.ptrAdd p _ n (Int.toNat_of_nonneg nonneg))

theorem triple_ptr_add_nat (p k : Nat) :
    triple (binary .ptrAdd (.loc p) (.int k)) hempty (fun r => hpure (r = .loc (p + k))) :=
  triple_binop (.ptrAdd p _ k (by omega))

/-!
프로그램 중간에서 연산을 실행할 때는 대개 힙이 비어 있지 않다. 다음 규칙은 `triple_binop`에 프레임을 더해
`triple_let_eq`가 요구하는 꼴로 쓴 것이다.
-/

theorem triple_binop_frame {op : Prim} {v w r : Val} (e : EvalBinop op v w (· = r)) (F : Hprop) :
    triple (binary op v w) F (fun x => hstar (hpure (x = r)) F) :=
  triple_conseq_frame (triple_binop e) (fun _ => (hstar_hempty_l F).symm ▸ id)
    (fun _ => himpl_refl _)

/-!
## 최약 사전 조건

`wp t Q`는 `t`가 사후 조건 `Q`를 만족하며 올바르게 실행되는 힙들의 집합이다. 정의에 따라 `P`가 `wp t Q`를
함의하는 것과 `triple t P Q`가 성립하는 것은 같은 말이다. 따라서 `wp t Q`가 가장 약한 사전 조건이다. `WPsem`
장은 같은 술어를 정의하고 가능한 다른 정의들과 비교한다.
-/

def wp (t : Trm) (Q : Post) : Hprop := fun h => Eval h t Q

theorem wp_equiv {t : Trm} {P : Hprop} {Q : Post} : himpl P (wp t Q) ↔ triple t P Q := Iff.rfl

/-!
### 최약 사전 조건의 구조 규칙

구조 규칙은 함의가 된다. `wp_ramified`는 귀결 규칙과 프레임 규칙을 모두 포함한다.
-/

theorem wp_conseq (t : Trm) {P Q : Post} (imp : qimpl P Q) : himpl (wp t P) (wp t Q) :=
  fun _ run => eval_conseq run imp

theorem wp_frame (t : Trm) (F : Hprop) (Q : Post) :
    himpl (hstar (wp t Q) F) (wp t (fun v => hstar (Q v) F)) :=
  triple_frame (wp_equiv.mp (himpl_refl _))

theorem wp_conseq_frame (t : Trm) {F : Hprop} {P Q : Post}
    (imp : qimpl (fun v => hstar (P v) F) Q) : himpl (hstar (wp t P) F) (wp t Q) :=
  himpl_trans (wp_frame t F P) (wp_conseq t imp)

theorem wp_ramified (t : Trm) (P Q : Post) :
    himpl (hstar (wp t P) (qwand P Q)) (wp t Q) :=
  wp_conseq_frame t (qwand_cancel P Q)

/-!
### 최약 사전 조건 방식으로 쓴 항의 규칙

각 규칙은 부분항의 최약 사전 조건에서 전체 구문의 사전 조건을 계산한다. 따로 생각해 내야 할 중간 단언이
없다. `wp_seq`에서는 두 번째 항의 최약 사전 조건이 그대로 첫 번째 항의 사후 조건이 된다.
-/

theorem wp_eval_like {t u : Trm} (sim : evalLike t u) (Q : Post) : himpl (wp t Q) (wp u Q) :=
  fun h run => sim h Q run

theorem wp_val (v : Val) (Q : Post) : himpl (Q v) (wp (.val v) Q) := fun _ => .val

theorem wp_fun (x : Var) (t : Trm) (Q : Post) : himpl (Q (.fn x t)) (wp (.fn x t) Q) :=
  fun _ => .fn

theorem wp_fix (f x : Var) (t : Trm) (Q : Post) :
    himpl (Q (.fixpoint f x t)) (wp (.fixpoint f x t) Q) := fun _ => .fixpoint

theorem wp_app_fun (x : Var) (v : Val) (t : Trm) (Q : Post) :
    himpl (wp (subst x v t) Q) (wp (.app (.val (.fn x t)) (.val v)) Q) := fun _ => .appFn

theorem wp_app_fix (f x : Var) (v : Val) (t : Trm) (Q : Post) :
    himpl (wp (subst x v (subst f (.fixpoint f x t) t)) Q)
      (wp (.app (.val (.fixpoint f x t)) (.val v)) Q) := fun _ => .appFix

theorem wp_seq (t u : Trm) (Q : Post) :
    himpl (wp t (fun _ => wp u Q)) (wp (.seq t u) Q) := fun _ run => .seq run fun _ _ h => h

theorem wp_let (x : Var) (t u : Trm) (Q : Post) :
    himpl (wp t (fun v => wp (subst x v u) Q)) (wp (.letIn x t u) Q) :=
  fun _ run => .letIn run fun _ _ h => h

theorem wp_if (b : Bool) (t u : Trm) (Q : Post) :
    himpl (wp (if b then t else u) Q) (wp (.ite (.val (.bool b)) t u) Q) := fun _ => .ite b

/-!
### `wp`에서 `wpgen`으로

`wp`는 의미론으로 정의한다. 함수 `wpgen`은 항의 구문에 대한 재귀로 공식을 계산하며, `wpgen [] t Q`는
`wp t Q`를 함의한다. 이 함수는 바로 이 파일의 언어를 대상으로 `WPgen` 장에서 정의하고, 건전성은 `WPsound`
장에서 증명한다. 줄거리는 다음과 같다.

  - `wpgen e t`는 변수를 값에 바인딩한 목록인 문맥 `e`를 받는다. 문맥이 치환을 미루어 주므로 재귀가 `t`의
    구조를 따를 수 있다. 결과는 `wp (isubst e t)`를 함의한다. `isubst`는 `e`의 치환을 모두 수행한다.
  - 공식의 각 마디는 `mkstruct`로 감싼다. 이 술어 변환기가 공식에 귀결 규칙과 프레임 규칙을 넣어 준다.
  - 조건식과 함수 적용의 경우는 중간 결과에 let으로 이름을 붙인 A-정규형을 전제로 한다. 다른 항에서도 공식은
    건전하지만 쓸모가 없을 수 있다.

OCaml 프로그램 검증 도구인 CFML은 이런 생성기 위에 전용 전술들을 구축한다. 그 전술들은 이 Lean 개발에 들어
있지 않다. 이 파일 끝의 예제 증명은 트리플 규칙을 직접 적용한다.
-/

/-!
## 여러 인수를 받는 함수

이 언어의 함수는 모두 인수를 하나만 받는다. 여러 인수를 받는 함수는 함수를 반환하는 함수다. 다음 정의들은
목록에서 그런 항을 만든다. `trmApps f ts`는 `f`를 항 목록 `ts` 전체에 적용하고, `trmFuns xs t`는 매개변수가
`xs`이고 본문이 `t`인 함수다. `valFuns`와 `valFixs`는 값을 만들며, 후자는 이름이 `f`인 재귀 함수를 만든다.
두 함수에는 매개변수가 적어도 하나 있어야 한다. 빈 목록을 받으면 임의로 정한 값 `error`를 반환한다.
-/

def trmApps : Trm → List Trm → Trm
  | f, [] => f
  | f, t :: ts => trmApps (.app f t) ts

def trmFuns : List Var → Trm → Trm
  | [], t => t
  | x :: xs, t => .fn x (trmFuns xs t)

def valFuns : List Var → Trm → Val
  | [], _ => .error
  | x :: xs, t => .fn x (trmFuns xs t)

def valFixs (f : Var) : List Var → Trm → Val
  | [], _ => .error
  | x :: xs, t => .fixpoint f x (trmFuns xs t)

/-!
`substs xs vs t`는 변수 `xs`에 값 `vs`를 하나씩 차례로 대입한다.
-/

def substs : List Var → List Val → Trm → Trm
  | x :: xs, v :: vs, t => substs xs vs (subst x v t)
  | _, _, t => t

/-!
### 호출의 평가

인수를 모두 준 호출은 모든 값을 대입한 본문처럼 동작한다. 증명은 인수를 하나씩 벗겨 낸다. 매개변수 이름은
서로 달라야 한다. 그렇지 않으면 안쪽 매개변수가 바깥쪽 것을 가려, 바깥쪽 변수를 치환해도 본문에 아무 영향이
없기 때문이다.
-/

theorem subst_trmFuns {x : Var} {v : Val} {t : Trm} {xs : List Var} (free : x ∉ xs) :
    subst x v (trmFuns xs t) = trmFuns xs (subst x v t) := by
  induction xs with
  | nil => rfl
  | cons y ys ih =>
    simp only [List.mem_cons, not_or] at free
    simp [trmFuns, subst, Ne.symm free.1, ih free.2]

theorem eval_like_app_fun {x : Var} {body t : Trm} {v : Val}
    (closure : evalLike (.val (.fn x body)) t) : evalLike (subst x v body) (.app t (.val v)) := by
  intro s Q run
  apply eval_app_left (closure s _ (eval_val_minimal s _))
  rintro _ _ ⟨rfl, rfl⟩
  exact .appFn run

theorem eval_like_trmFuns {xs : List Var} (nonempty : xs ≠ []) (t : Trm) :
    evalLike (.val (valFuns xs t)) (trmFuns xs t) := by
  intro s Q run
  cases xs with
  | nil => exact absurd rfl nonempty
  | cons x xs =>
    cases run with
    | val holds => exact .fn holds

theorem eval_like_trans {t u w : Trm} (tu : evalLike t u) (uw : evalLike u w) : evalLike t w :=
  fun s Q run => uw s Q (tu s Q run)

theorem eval_like_trmApps_funs {xs : List Var} {vs : List Val} {body t : Trm}
    (nonempty : xs ≠ []) (len : xs.length = vs.length) (distinct : xs.Nodup)
    (closure : evalLike (.val (valFuns xs body)) t) :
    evalLike (substs xs vs body) (trmApps t (vs.map .val)) := by
  induction xs generalizing vs body t with
  | nil => exact absurd rfl nonempty
  | cons x xs ih =>
    obtain ⟨free, distinct⟩ := List.nodup_cons.mp distinct
    cases vs with
    | nil => simp at len
    | cons v vs =>
      have one := eval_like_app_fun (v := v) closure
      cases xs with
      | nil =>
        have none : vs = [] := List.length_eq_zero_iff.mp (by simpa using len.symm)
        subst none
        exact one
      | cons y ys =>
        rw [subst_trmFuns free] at one
        exact ih (by simp) (by simpa using len) distinct
          (eval_like_trans (eval_like_trmFuns (by simp) _) one)

theorem eval_like_trmApps_fixs {f : Var} {xs : List Var} {vs : List Val} {body : Trm}
    (nonempty : xs ≠ []) (len : xs.length = vs.length) (distinct : (f :: xs).Nodup) :
    evalLike (substs (f :: xs) (valFixs f xs body :: vs) body)
      (trmApps (.val (valFixs f xs body)) (vs.map .val)) := by
  obtain ⟨freeF, distinct⟩ := List.nodup_cons.mp distinct
  cases xs with
  | nil => exact absurd rfl nonempty
  | cons x xs =>
    obtain ⟨freeX, distinct⟩ := List.nodup_cons.mp distinct
    cases vs with
    | nil => simp at len
    | cons v vs =>
      generalize self : valFixs f (x :: xs) body = g
      have one : evalLike (trmFuns xs (subst x v (subst f g body))) (.app (.val g) (.val v)) := by
        intro s Q run
        subst self
        apply Eval.appFix
        rw [subst_trmFuns (fun m => freeF (List.mem_cons_of_mem _ m)), subst_trmFuns freeX]
        exact run
      cases xs with
      | nil =>
        have none : vs = [] := List.length_eq_zero_iff.mp (by simpa using len.symm)
        subst none
        exact one
      | cons y ys =>
        exact eval_like_trmApps_funs (by simp) (by simpa using len) distinct
          (eval_like_trans (eval_like_trmFuns (by simp) _) one)

/-!
`triple_eval_like`를 쓰면 이 사실들이 트리플 규칙이 된다. 재귀 함수에서는 매개변수 앞에 함수 이름 `f`를 두고
함수 자신에 바인딩한다.
-/

theorem triple_apps_funs {xs : List Var} {vs : List Val} {body : Trm} {P : Hprop} {Q : Post}
    (nonempty : xs ≠ []) (len : xs.length = vs.length) (distinct : xs.Nodup)
    (run : triple (substs xs vs body) P Q) :
    triple (trmApps (.val (valFuns xs body)) (vs.map .val)) P Q :=
  triple_eval_like (eval_like_trmApps_funs nonempty len distinct fun _ _ h => h) run

theorem triple_apps_fixs {f : Var} {xs : List Var} {vs : List Val} {body : Trm} {P : Hprop}
    {Q : Post} (nonempty : xs ≠ []) (len : xs.length = vs.length) (distinct : (f :: xs).Nodup)
    (run : triple (substs (f :: xs) (valFixs f xs body :: vs) body) P Q) :
    triple (trmApps (.val (valFixs f xs body)) (vs.map .val)) P Q :=
  triple_eval_like (eval_like_trmApps_fixs nonempty len distinct) run

/-!
## 배열과 레코드

이 언어는 셀을 한 번에 하나씩 할당하며, 두 번 할당한 셀이 이웃한다고 보장하는 규칙이 없다. 그래서 블록을
할당할 방법이 없고, 배열과 레코드는 이 파일에서 형식화하지 않는다. `Arrays`와 `Records` 장은 연속된 셀로
이루어진 블록을 할당하는 연산이 있는 `Triples`의 언어를 대상으로 이들을 다룬다. 거기서는 레코드를 필드
목록으로 기술하고, 첫 셀은 필드 개수를 저장하는 헤더이며, 필드 읽기와 쓰기는 필드 주소를 계산하는 평범한
함수다.
-/

/-!
## 예제 프로그램

마지막으로 위 규칙들로 프로그램 몇 개를 검증한다. `unary`와 `binary`는 값을 받지만, 다음 두 보조 함수는
변수를 비롯한 임의의 항에 연산을 적용한다. 치환을 마치고 나면 두 형태는 정의에 따라 같다.
-/

namespace DemoPrograms

def unaryTrm (op : Prim) (t : Trm) : Trm := .app (.val (.prim op)) t

def binaryTrm (op : Prim) (t u : Trm) : Trm := .app (unaryTrm op t) u

/-!
### 증가 함수

A-정규형으로 쓴 증가 함수다. OCaml 구문으로는 다음과 같다.

```
let incr p =
  let n = !p in
  let m = n + 1 in
  p := m
```
-/

def incr : Val := .fn "p" <|
  .letIn "n" (unaryTrm .get (.var "p")) <|
  .letIn "m" (binaryTrm .add (.var "n") (.val (.int 1))) <|
  binaryTrm .set (.var "p") (.var "m")

/-!
증명은 프로그램을 따라간다. 호출에 규칙 하나를 쓰고, 명령마다 규칙을 하나씩 쓴다. 치환을 손으로 계산할 필요는
없다. `apply`가 규칙과 목표를 비교할 때 필요한 만큼 `subst`를 펼친다.
-/

theorem triple_incr (p : Loc) (n : Int) :
    triple (.app (.val incr) (.val (.loc p))) (hsingle p (.int n))
      (fun _ => hsingle p (.int (n + 1))) := by
  apply triple_app_fun
  apply triple_let_eq (triple_get (.int n) p)
  apply triple_let_eq (triple_binop_frame (.add n 1) (hsingle p (.int n)))
  exact triple_set (.int n) (.int (n + 1)) p

/-!
프레임 규칙을 쓰면 다른 셀이 있는 힙으로 명세를 넓힐 수 있다. `incr`에 대해 다시 증명할 것은 없다.
-/

theorem triple_incr_other_cell (p q : Loc) (n m : Int) :
    triple (.app (.val incr) (.val (.loc p))) (hstar (hsingle p (.int n)) (hsingle q (.int m)))
      (fun _ => hstar (hsingle p (.int (n + 1))) (hsingle q (.int m))) :=
  triple_frame (triple_incr p n)

/-!
### 감소 함수
-/

def decr : Val := .fn "p" <|
  .letIn "n" (unaryTrm .get (.var "p")) <|
  .letIn "m" (binaryTrm .sub (.var "n") (.val (.int 1))) <|
  binaryTrm .set (.var "p") (.var "m")

theorem triple_decr (p : Loc) (n : Int) :
    triple (.app (.val decr) (.val (.loc p))) (hsingle p (.int n))
      (fun _ => hsingle p (.int (n - 1))) := by
  apply triple_app_fun
  apply triple_let_eq (triple_get (.int n) p)
  apply triple_let_eq (triple_binop_frame (.sub n 1) (hsingle p (.int n)))
  exact triple_set (.int n) (.int (n - 1)) p

/-!
### 셀을 할당하고 해제하기

`mysucc`는 `n`의 다음 수를 일부러 돌아가는 방법으로 계산한다. 새 셀에 `n`을 저장하고, `incr`를 호출하고, 셀을
읽은 뒤 해제한다. 끝나면 남는 메모리가 없으므로 명세에는 결과만 나타난다.

```
let mysucc n =
  let r = ref n in
  incr r;
  let x = !r in
  free r;
  x
```
-/

def mysucc : Val := .fn "n" <|
  .letIn "r" (unaryTrm .ref (.var "n")) <|
  .seq (.app (.val incr) (.var "r")) <|
  .letIn "x" (unaryTrm .get (.var "r")) <|
  .seq (unaryTrm .free (.var "r")) (.var "x")

/-!
`triple_ref` 다음에는 추출 규칙으로 위치에 `p`라는 이름을 붙이고 결과 `r`를 `.loc p`로 바꾼다. `incr` 호출에는
`incr`의 코드가 아니라 앞에서 증명한 트리플을 쓴다.
-/

theorem triple_mysucc (n : Int) :
    triple (.app (.val mysucc) (.val (.int n))) hempty (fun r => hpure (r = .int (n + 1))) := by
  apply triple_app_fun
  apply triple_let (triple_ref (.int n))
  intro r
  apply triple_hexists
  intro p
  apply triple_hpure
  rintro rfl
  apply triple_seq (triple_incr p n)
  apply triple_let_eq (triple_get (.int (n + 1)) p)
  apply triple_seq (triple_free (.int (n + 1)) p)
  exact triple_val_minimal (.int (n + 1))

/-!
### 지역 함수

`myfun`은 `p`를 포획하는 지역 함수를 정의하고 두 번 호출한다.

```
let myfun p =
  let f = (fun u -> incr p) in
  f ();
  f ()
```
-/

def myfun : Val := .fn "p" <|
  .letIn "f" (.fn "u" (.app (.val incr) (.var "p"))) <|
  .seq (.app (.var "f") (.val .unit)) (.app (.var "f") (.val .unit))

/-!
눈여겨볼 곳은 중간 단언 `M`이다. `M`은 `f`의 명세를 트리플이 들어 있는 순수 명제로 적는다. 두 호출은 서로 다른
내용에서 시작하므로 셀의 내용 `m`에 대해 한정한다. 이제 `f`의 코드는 더 필요하지 않다.
-/

theorem triple_myfun (p : Loc) (n : Int) :
    triple (.app (.val myfun) (.val (.loc p))) (hsingle p (.int n))
      (fun _ => hsingle p (.int (n + 2))) := by
  apply triple_app_fun
  apply triple_let (M := fun f => hstar
    (hpure (∀ m, triple (.app (.val f) (.val .unit)) (hsingle p (.int m))
      (fun _ => hsingle p (.int (m + 1)))))
    (hsingle p (.int n)))
  · apply triple_fun
    apply himpl_hstar_hpure_r _ (himpl_refl _)
    intro m
    exact triple_app_fun (triple_incr p m)
  · intro f
    apply triple_hpure
    intro spec
    apply triple_seq (spec n)
    have twice : n + 2 = n + 1 + 1 := by omega
    rw [twice]
    exact spec (n + 1)

/-!
### 인수가 세 개인 함수

`project_32`는 세 인수 가운데 두 번째를 반환한다. 증명에서 `rfl`은 매개변수와 값의 개수가 같은지 확인하고
`decide`는 매개변수 이름이 서로 다른지 확인한다.
-/

def project_32 : Val := valFuns ["a", "b", "c"] (.var "b")

theorem triple_project_32 (a b c : Int) :
    triple (trmApps (.val project_32) [.val (.int a), .val (.int b), .val (.int c)]) hempty
      (fun r => hpure (r = .int b)) :=
  triple_apps_funs (vs := [.int a, .int b, .int c]) (by simp) rfl (by decide)
    (triple_val_minimal (.int b))

/-!
재귀 버전에는 자기 자신을 호출하는 코드가 있지만 그 분기는 실행되지 않는다. 그래서 귀납법이 필요 없다.
-/

def project_32_rec : Val := valFixs "f" ["a", "b", "c"] <|
  .ite (.val (.bool false)) (.app (.var "f") (.var "b")) (.val .unit)

theorem triple_project_32_rec (a b c : Int) :
    triple (trmApps (.val project_32_rec) [.val (.int a), .val (.int b), .val (.int c)]) hempty
      (fun _ => hempty) := by
  apply triple_apps_fixs (vs := [.int a, .int b, .int c]) (by simp) rfl (by decide)
  apply triple_if false
  exact triple_val' .unit (himpl_refl _)

end DemoPrograms

end Full

/-!
## 공리 확인하기

`#print axioms`는 어떤 증명이 의존하는 공리를 그 증명에 쓰인 보조정리의 것까지 모두 나열한다. 트리플의 건전성
정리는 Lean의 표준 공리 셋에만 의존한다. 특히 `sorryAx`가 없으므로 증명하지 않고 남겨 둔 부분은 없다.
-/

#print axioms himpl_antisymm
-- ==> 'SLF.LibSepReference.himpl_antisymm' depends on axioms: [propext, Quot.sound]

#print axioms Full.triple_sound
-- ==> 'SLF.LibSepReference.Full.triple_sound' depends on axioms: [propext, Classical.choice, Quot.sound]

end SLF.LibSepReference
