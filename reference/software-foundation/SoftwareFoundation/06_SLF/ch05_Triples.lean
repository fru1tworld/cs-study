import SoftwareFoundation.«06_SLF».ch04_Himpl

/-!
# 구조적 추론 규칙

이 장은 `Hprop` 장과 `Himpl` 장의 정의를 그대로 이어받는다. 그 정의들은 평범한 `def`이므로 증명에서
`hstar`나 `hpure`를 펼치는 것을 막는 장치는 없다. 그래도 되도록 `hstar_intro`, `hstar_inv` 같은
도입·제거 보조정리로 추론한다. 이처럼 추상화의 경계를 지키면 분리 논리를 구성할 때 어떤 정의를
택했는지에 증명이 의존하지 않는다. 예를 들어 `hpure p`를 내부에서 `fun h => h = Heap.empty ∧ p`로
구현하든 `fun h => ∃ _ : p, hempty h`로 구현하든 증명은 달라지지 않아야 한다. 두 정의가 같다는 사실은
`hpure_eq_hexists_proof`가 보여 준다.

`Rules`, `Basic`, `Arrays`, `Records`, `Repr` 장은 여기서 정의하는 언어와 트리플 위에 세워진다. `Wand`
장부터는 같은 내용을 따로 전개한 `LibSepReference`를 사용한다.
-/

namespace SLF.Triples

open SLF.Hprop SLF.Himpl

/-!
## 기본 내용

`Hprop` 장에서는 `HProp α` 타입의 힙 술어와 그 연산자 `hempty`, `hpure p`, `hsingle p v`, `hstar P Q`,
`hexists J`를 형식화했다. 사후조건 `Q`에 힙 술어 `F`를 덧붙인 것은 `fun v => hstar (Q v) F`로 쓴다.
`Himpl` 장에서는 힙 술어와 사후조건 사이의 함의 관계 `himpl P Q`와 `qimpl Q Q'`를 형식화했다. 이 장과
다음 장에서는 `triple t P Q`로 적는 트리플의 정의와 분리 논리의 추론 규칙을 형식화한다.

이 장에서는 특히 트리플의 정의와 ‘구조 규칙’의 증명에 집중한다. 이후에 나오는 프로그램 증명은 모두 이
규칙에 의존한다. 그중에는 분리 논리의 핵심인 ‘프레임 규칙’, 그리고 호어 논리와 비슷한 형태로 기술하는
‘귀결 규칙’과 두 ‘추출 규칙’이 있다. 개별 항의 구문에 따른 추론 규칙은 다음 장(`Rules`)에서 다룬다.

먼저 예제에 사용할 프로그래밍 언어의 구문과 의미론을 형식화한다. 의미론은 큰걸음 의미론의 변형인
‘옴니 큰걸음 의미론(omni-big-step semantics)’으로, 귀납적 정의를 사용해 제시한다. 이 방식은 비결정적
언어의 안전성과 종료성을 나타내기에 적합하다. 이 장 끝에서는 옴니 큰걸음 의미론과 표준 작은걸음
의미론이 어떻게 연결되는지 형식적으로 설명한다.

아래 증명들은 몇 가지 Lean 관용구 덕분에 대체로 짧다. 보조정리에 인자를 넣는 일은 함수 적용과 같고,
밑줄을 쓰면 그 인자를 Lean이 단일화로 찾는다.

  - `have h := L x y`는 보조정리 `L`에 `x`와 `y`를 대입해 얻은 명제를 가설 `h`로 도입한다.
  - `specialize h x y`는 기존 가설 `h`에 인자를 대입해 그 자리에서 바꾼다.
  - `refine L x ?_`는 `L`을 적용하고 `?_`로 적은 인자를 새 목표로 남긴다.
  - `obtain ⟨a, b, ha, hb⟩ := h`는 존재 명제나 연언을 분해한다. `rintro`는 가설을 도입하면서 바로
    분해한다. 등식 자리에 패턴 `rfl`을 쓰면 그 등식으로 치환하고 등식은 없앤다.
-/

/-!
### 프로그래밍 언어의 구문 형식화

#### 값과 항

예제 언어의 구문은 _추상 구문 트리_로 표현한다. 이때 닫힌 값, 즉 안에 자유 변수가 없는 값과 항을
구별한다. 이렇게 하면 치환 함수의 정의와 계산이 간단해진다. 값은 언제나 닫혀 있으므로 치환할 때
그 안을 순회할 필요가 없기 때문이다.

값의 문법 `Val`에는 유닛값, 불리언, 정수, 주소, 함수, 재귀 함수, 기본 연산이 들어간다. 예를 들어
`Val.int 3`은 정숫값 `3`을, `Val.fn x t`는 함수 `fun x => t`를 나타낸다. `Val.fix f x t`는 이름이 `f`,
인자가 `x`, 본문이 `t`인 재귀 함수이며, OCaml 구문으로는 `let rec f x = t in f`에 해당한다. 프로그램
변수는 Lean 문자열로, 주소는 자연수로 나타낸다. `Val.uninit`은 할당만 하고 아직 값을 쓰지 않은 블록의
내용을 나타내며 `Arrays` 장에서 사용한다.

기본 연산은 별도의 타입 `Prim`에 모으고, `Val.prim`으로 값으로 만든다. 이 장을 따라가려면 일곱 가지만 보면
된다. 가변 상태를 다루는 `alloc`, `get`, `set`, `free`, 간단한 산술 연산의 예인 `add`, 일부 입력에만
정의되는 연산의 예인 `div`, 비결정성의 예인 `rand`다. 나머지는 뒤 장의 프로그램에서 쓴다. 산술 연산
`sub`와 `mul`, 비교 `lt`, `le`, `gt`, 주소 비교 `eqLoc`과 `neLoc`, 연속한 셀로 이루어진 블록을 다루는
`ptrAdd`, `allocBlock`, `deleteBlock`이다.

항의 문법 `Term`에는 값, 변수, 함수 정의, 재귀 함수 정의, 함수 적용, 순차 실행, let 바인딩, 조건문이
있다. 값 안에 항이 있고 항 안에 값이 있으므로 두 타입을 `mutual` 블록에서 함께 정의한다.
-/

inductive Prim where
  | alloc | get | set | free | add | div | rand
  | sub | mul | lt | le | gt | ptrAdd | allocBlock | deleteBlock | eqLoc | neLoc

mutual
  inductive Val where
    | unit | uninit | bool (b : Bool) | int (n : Int) | loc (p : Nat)
    | fn (x : String) (body : Term)
    | fix (f x : String) (body : Term)
    | prim (op : Prim)
  inductive Term where
    | val (v : Val) | var (x : String)
    | fn (x : String) (body : Term) | fix (f x : String) (body : Term)
    | app (f arg : Term) | seq (first next : Term)
    | letE (x : String) (rhs body : Term) | ite (cond yes no : Term)
end

abbrev State := Heap Val
abbrev Post := Val → HProp Val

/-!
`Term.fn`과 `Term.fix`는 자유 변수를 포함할 수 있는 함수를 나타내고, `Val.fn`과 `Val.fix`는 닫힌 값을
나타낸다. 구체적으로 `Term.fn x t`의 본문 `t`는 `x` 외의 자유 변수를 참조할 수 있다. 반면 `Val.fn x t`에서
`t`에 자유롭게 나타날 수 있는 변수는 `x`뿐이라고 약속한다.

마지막 조건은 관례일 뿐이다. `Val` 타입이 이를 강제하지는 않으므로 본문에 다른 자유 변수가 남은 ‘값’도 Lean은
받아들인다. 아래의 어떤 규칙도 이 관례에 의존하지 않는다. 관례를 어기면 치환이 그 변수를 그대로 두고, 평가가
그 변수에 이르렀을 때 막힐 뿐이다.

아래의 평가 규칙에서 보겠지만 `Term.fn x t`는 값 `Val.fn x t`로 축약된다. 마찬가지로 `Term.fix f x t`는
`Val.fix f x t`로 축약된다.

`Val.fn x t`는 `Term.fn x t`에 ‘이 항이 닫혀 있다’는 약속을 덧붙인 것으로 이해할 수 있다. 덕분에 곧 살펴볼
치환 함수 `subst`는 값 안으로 들어가 재귀 호출할 필요가 없다. 특정 항이 닫혔다는 증명을 따로 조작할 필요도
없다.

인자가 여러 개인 함수는 함수를 중첩해 표현한다(커링). 예를 들어 최상위 함수 `fun x₁ x₂ x₃ => t`는
`Val.fn x₁ (.fn x₂ (.fn x₃ t))`로 나타낸다. 바깥쪽 생성자는 함수 전체가 값임을 나타내지만, 안쪽 함수들은
항이다. 특히 `t`는 `x₁`과 `x₂`를 참조할 수 있으며, 이 둘은 `Term.fn x₃ t` 안에서는 자유 변수다.

마찬가지로 이름이 `f`이고 인자가 셋인 닫힌 재귀 함수는 `Val.fix f x₁ (.fn x₂ (.fn x₃ t))`로 표현한다.
가장 바깥 함수만 재귀 함수이자 닫힌 값이다.
-/

example : Val := .fn "x" (.fn "y" (.var "x"))

example (t : Term) : Val := .fix "f" "x₁" (.fn "x₂" (.fn "x₃" t))

/-!
이 장과 다음 장에서는 인자가 하나인 함수에 집중한다. 커링한 함수를 호출하면 적용을 하나씩 평가하며, 이 과정은
아래의 각 의미론에 있는 `appLeft` 규칙이 맡는다.

#### 상태

우리가 다루는 언어는 상태를 조작하는 기본 함수를 갖춘 명령형 언어다. 따라서 평가 규칙에도 메모리
상태가 등장한다.

`Hprop` 장에서 상태를 주소에서 값으로 가는 유한 맵으로 나타냈다. `Heap α` 타입은 `Nat → Option α` 타입의
조회 함수와, 어떤 한계 이후의 주소는 모두 할당되지 않았다는 증명을 묶은 것이다. 위의 약칭 `State`는
`Heap Val`이고, 사후조건의 타입 `Post`는 `Val → HProp Val`이다. 할당되지 않은 주소를 조회하면 `none`이
나오므로 읽기 연산을 위한 기본값은 필요하지 않다.

#### 치환

프로그램 함수를 평가하는 의미론은 치환 함수 `subst y w t`를 사용해 기술한다. 이 함수는 항 `t` 안에서 변수
`y`가 자유롭게 나타나는 곳을 값 `w`로 바꾼다.

이 언어에서는 닫힌 값만 쓰므로 치환 함수가 값에 적용되면 항상 원래 값을 그대로 돌려준다. 즉
`subst y w (.val v)`는 `.val v`다. 변수를 만나면 두 변수가 같은지 비교한다. 변수는 문자열이고 문자열의 같음은
판정할 수 있으므로 `if x = y then ... else ...`라고 쓰면 된다.

나머지 구문은 구조에 따라 순회한다. 변수를 묶는 구문에서는 이름이 가려지는 경우에 주의해야 한다.
`subst y w t`는 묶인 이름이 `y`와 같으면 그 범위 안으로 재귀 호출하지 않는다. 예를 들어
`subst y w (.letE x a b)`의 결과는 `.letE x (subst y w a) (if x = y then b else subst y w b)`다. 재귀 함수는
이름을 둘 묶으므로 둘 중 하나라도 `y`이면 본문을 그대로 둔다.
-/

def subst (y : String) (w : Val) : Term → Term
  | .val v => .val v
  | .var x => if x = y then .val w else .var x
  | .fn x t => .fn x (if x = y then t else subst y w t)
  | .fix f x t => .fix f x (if f = y ∨ x = y then t else subst y w t)
  | .app f a => .app (subst y w f) (subst y w a)
  | .seq a b => .seq (subst y w a) (subst y w b)
  | .letE x a b => .letE x (subst y w a) (if x = y then b else subst y w b)
  | .ite c a b => .ite (subst y w c) (subst y w a) (subst y w b)

/-!
아래 첫 예에서는 변수 `"y"`가 let 바인딩의 양쪽에서 모두 자유롭다. 둘째 예에서는 본문이 let으로 묶은 변수를
가리키므로 정의 쪽만 바뀐다.
-/

example : subst "y" (.int 3) (.letE "x" (.var "y") (.var "y"))
    = .letE "x" (.val (.int 3)) (.val (.int 3)) := by simp [subst]

example : subst "x" (.int 3) (.letE "x" (.var "x") (.var "x"))
    = .letE "x" (.val (.int 3)) (.var "x") := by simp [subst]

/-!
다음 세 정의를 쓰면 프로그램이 읽기 쉬워진다. `unary op x`와 `binary op x y`는 기본 연산을 항 하나 또는 둘에
적용한다. `callArgs f args`는 `f`를 인자 목록에 차례로 적용한다.
-/

def unary (op : Prim) (x : Term) := Term.app (.val (.prim op)) x
def binary (op : Prim) (x y : Term) := Term.app (unary op x) y

def callArgs (f : Term) (args : List Term) := args.foldl Term.app f

/-!
#### 암시적 인자와 자동 형변환

아래 명제들을 읽기 쉽게 해 주는 Lean 기능이 두 가지 있다. 첫째, 정의나 정리에서 `s`, `t`, `Q` 같은 이름을
타입 없이 중괄호 안에 적거나 `α` 같은 이름을 아예 선언하지 않으면, Lean이 타입을 추론하고 빠진 암시적 인자를
채운다.

둘째, Lean에는 _자동 형변환(coercion)_이 있다. 식의 타입이 기대하는 타입과 다를 때 Lean이 함수 호출을 대신 끼워
넣는 기능이다. 이 파일은 자동 형변환에 의존하지 않고, 정수 `n`으로 이루어진 항을 `.val (.int n)`으로 쓴다. 맨 앞의
점은 그 자리에 기대하는 타입 이름을 줄인 것이다. 아래 구역에서는 자동 형변환으로 무엇을 할 수 있는지
살펴본다. 인스턴스를 `local`로 선언했으므로 구역이 끝나면 효력도 사라진다.

`Int`에서 `Val`로 가는 자동 형변환이 있으면 값이 필요한 곳에 정수를 쓸 수 있고, `Val`에서 `Term`으로 가는
변환이 있으면 항이 필요한 곳에 값을 쓸 수 있다. `CoeFun` 인스턴스는 한 걸음 더 나아가, `t₁ t₂`처럼 항을 함수처럼
쓰면 `Term.app t₁ t₂`로 해석하게 한다. Lean은 `t₁ t₂ t₃`를 `(t₁ t₂) t₃`로 읽으므로 이 변환은 거듭 적용된다.
-/

section CoercionExamples

local instance : Coe Bool Val := ⟨.bool⟩
local instance : Coe Int Val := ⟨.int⟩
local instance : Coe Val Term := ⟨.val⟩
local instance : CoeFun Term (fun _ => Term → Term) := ⟨.app⟩

example (n : Int) : (n : Term) = .val (.int n) := rfl
example (t₁ t₂ t₃ : Term) : t₁ t₂ t₃ = .app (.app t₁ t₂) t₃ := rfl

end CoercionExamples

/-!
### 프로그래밍 언어의 의미론 형식화

#### 표준 큰걸음 의미론

이제 이 언어의 형식 의미론을 제시할 준비가 되었다. 먼저 큰걸음 평가 판단 `Big s t h v`를 살펴보자. 이는
상태 `s`에서 항 `t`를 평가하면 상태 `h`에서 종료하며 결과값 `v`를 낸다는 뜻이다.

간단히 하기 위해 항은 ‘A-정규형’이라고 가정한다. 함수 적용의 인자나 조건식에는 변수와 값만 쓸 수 있다.
표현력을 잃지 않으면서 평가 규칙을 단순하게 쓸 수 있는 조건이다.

예를 들어 원본 프로그램에 조건문 `.ite t₀ t₁ t₂`가 있으면 `t₀`는 변수이거나 값이어야 한다. `t₁`과 `t₂`에
나타나지 않는 변수 `x`를 골라 언제든 `let x = t₀ in if x then t₁ else t₂`로 바꿔 쓸 수 있으므로 실질적인
제약은 아니다. `Term` 타입이 이 형태를 강제하지는 않는다. 이를 어긴 항에는 적용할 평가 규칙이 없을 뿐이다.

큰걸음 판단은 두 부분으로 나누어 정의한다. 관계 `PrimitiveStep`은 기본 연산을, 관계 `Big`은 나머지를 기술한다.
앞부분을 따로 떼어 두면 이 장 끝의 작은걸음 의미론에서 다시 사용할 수 있다. 관례에 따라 `s`는 평가를 시작하는
상태를, `h`는 그 밖의 상태를 나타낸다.

1. 상태를 사용하지 않는 기본 연산.

A-정규형에서는 인자 자리에 있던 변수도 평가할 때쯤이면 값으로 치환되어 있어야 하므로, 기본 함수를 적용할 때에는
인자가 값인 경우만 기술하면 된다.

산술 연산은 정수 인자를 받는다. `.int a`와 `.int b`를 더하면 `.int (a + b)`가 나온다.

같은 두 인자를 나누면 제수 `b`가 0이 아닐 때 0 쪽으로 반올림한 몫 `a.tdiv b`가 나온다. 즉 0으로 나누기를
수행하는 프로그램에 대해서는 `Big` 판단을 유도할 수 없다.

난수 생성기를 `.int n`에 적용하면 `0` 이상 `n` 미만 범위에서 정수 `x`를 하나 낸다.

2. 메모리 기본 연산.

연산 `alloc`을 `v`에 적용하면 값 `v`가 들어 있는 셀을 새로 할당하고 그 셀의 주소 `p`를 반환한다. 이 주소는 할당 전
상태 `s`에서 쓰이지 않아야 하며, 이를 `s.lookup p = none`으로 표현한다.

연산 `get`은 상태 `s`에서 주소 `p`의 값을 읽는다. 이 주소에 연결된 값이 없으면 평가가 막힌다.

연산 `set`은 이미 값이 연결되어 있다고 가정한 주소 `p`를 갱신하고 유닛값을 반환한다.

연산 `free`는 주소 `p`에 있는 셀의 할당을 해제한다. 조회 함수의 그 자리에 `none`을 쓰는 방식이다.

3. 블록 연산.

상태 `cells p xs`에는 `p`에서 시작하는 연속한 셀에 값 `xs`가 들어 있다. 연산 `allocBlock`은 0이 아닌 어떤 주소에서
시작하는 초기화되지 않은 셀 `n`개를 연속으로 할당한다. `deleteBlock`은 뒤따르는 셀의 개수를 첫 셀에 헤더로 저장한
블록을 제거한다. `ptrAdd`는 결과가 음수가 아닐 때 주소에 정수 오프셋을 더한다. 이 연산들은 `Arrays` 장에
이르기 전까지 건너뛰어도 된다.
-/

def cells (p : Nat) : List Val → State
  | [] => Heap.empty
  | x :: xs => (Heap.single p x).union (cells (p + 1) xs)

inductive PrimitiveStep : State → Term → State → Val → Prop where
  | add {s a b} : PrimitiveStep s (binary .add (.val (.int a)) (.val (.int b))) s (.int (a + b))
  | div {s a b} : b ≠ 0 → PrimitiveStep s (binary .div (.val (.int a)) (.val (.int b))) s (.int (a.tdiv b))
  | rand {s n x} : 0 ≤ x → x < n → PrimitiveStep s (unary .rand (.val (.int n))) s (.int x)
  | alloc {s : State} {p v} : s.lookup p = none →
      PrimitiveStep s (unary .alloc (.val v)) (s.write p (some v)) (.loc p)
  | get {s : State} {p v} : s.lookup p = some v → PrimitiveStep s (unary .get (.val (.loc p))) s v
  | set {s : State} {p old v} : s.lookup p = some old →
      PrimitiveStep s (binary .set (.val (.loc p)) (.val v)) (s.write p (some v)) .unit
  | free {s : State} {p old} : s.lookup p = some old →
      PrimitiveStep s (unary .free (.val (.loc p))) (s.write p none) .unit
  | sub {s a b} : PrimitiveStep s (binary .sub (.val (.int a)) (.val (.int b))) s (.int (a - b))
  | mul {s a b} : PrimitiveStep s (binary .mul (.val (.int a)) (.val (.int b))) s (.int (a * b))
  | lt {s a b} : PrimitiveStep s (binary .lt (.val (.int a)) (.val (.int b))) s (.bool (decide (a < b)))
  | le {s a b} : PrimitiveStep s (binary .le (.val (.int a)) (.val (.int b))) s (.bool (decide (a ≤ b)))
  | gt {s a b} : PrimitiveStep s (binary .gt (.val (.int a)) (.val (.int b))) s (.bool (decide (a > b)))
  | ptrAdd {s p n} : (0 : Int) ≤ Int.ofNat p + n →
      PrimitiveStep s (binary .ptrAdd (.val (.loc p)) (.val (.int n))) s (.loc (Int.ofNat p + n).natAbs)
  | allocBlock {s : State} {n : Int} {p} : 0 ≤ n → p ≠ 0 →
      s.disjoint (cells p (List.replicate n.toNat .uninit)) →
      PrimitiveStep s (unary .allocBlock (.val (.int n))) ((cells p (List.replicate n.toNat .uninit)).union s) (.loc p)
  | deleteBlock {s : State} {p} {xs : List Val} : (cells p (.int xs.length :: xs)).disjoint s →
      PrimitiveStep ((cells p (.int xs.length :: xs)).union s) (unary .deleteBlock (.val (.loc p))) s .unit
  | eqLoc {s p q} : PrimitiveStep s (binary .eqLoc (.val (.loc p)) (.val (.loc q))) s (.bool (decide (p = q)))
  | neLoc {s p q} : PrimitiveStep s (binary .neLoc (.val (.loc p)) (.val (.loc q))) s (.bool (decide (p ≠ q)))

/-!
나머지 구문은 귀납적 관계 `Big`이 다룬다.

   값과 함수 정의. 값을 평가하면 그 값이 그대로 나온다. 함수 항은 함수 값으로 평가되며 재귀 함수도
   마찬가지다.

   함수 적용. 베타 축약 규칙에 따르면 `Val.fn x t`를 `w`에 적용한 결과는 `subst x w t`의 결과와 같다.
   마찬가지로 `Val.fix f x t`를 `w`에 적용한 결과는 `subst x w (subst f (.fix f x t) t)`의 결과와 같으며, 이때
   이름 `f`는 재귀 함수 자체로 바뀐다. `appLeft` 규칙은 함수 자리가 아직 값이 아닐 때 그 자리를 먼저 평가한다.
   커링한 함수를 호출할 때 이런 일이 생긴다.

   구조적 구문. 순차 실행 `.seq a b`는 먼저 `a`를 평가해 상태를 `s`에서 `mid`로 바꾼다. 그다음 `a`의 결과를
   버리고 `b`를 평가해 상태를 `mid`에서 `h`로 바꾼다. let 바인딩 `.letE x a b`도 비슷하다. 다만 `b` 안에서 변수
   `x`를 `a`의 결과로 치환한다.

   조건문. 원본 프로그램의 조건문은 `if t₀ then t else e` 형태이고 `t₀`는 변수 또는 값이라고 가정한다. `t₀`가
   변수였다면 그 자리를 평가할 때쯤에는 이미 값으로 치환되어 있어야 한다. 이 값은 불리언이어야 하며, 그렇지
   않으면 평가가 막힌다. 항 `.ite (.val (.bool true)) t e`는 `t`처럼, `.ite (.val (.bool false)) t e`는 `e`처럼
   동작한다. 전제에 Lean의 `if b then t else e`를 써서 두 경우를 하나의 규칙으로 나타낸다.
-/

inductive Big : State → Term → State → Val → Prop where
  | val {s v} : Big s (.val v) s v
  | fn {s x t} : Big s (.fn x t) s (.fn x t)
  | fix {s f x t} : Big s (.fix f x t) s (.fix f x t)
  | appFn {s x t w h v} : Big s (subst x w t) h v →
      Big s (.app (.val (.fn x t)) (.val w)) h v
  | appFix {s f x t w h v} : Big s (subst x w (subst f (.fix f x t) t)) h v →
      Big s (.app (.val (.fix f x t)) (.val w)) h v
  | seq {s a mid w b h v} : Big s a mid w → Big mid b h v → Big s (.seq a b) h v
  | letE {s x a mid w b h v} : Big s a mid w → Big mid (subst x w b) h v → Big s (.letE x a b) h v
  | ite {s} {b : Bool} {t e h v} : Big s (if b then t else e) h v → Big s (.ite (.val (.bool b)) t e) h v
  | prim {s t h v} : PrimitiveStep s t h v → Big s t h v
  | appLeft {s f x h v h' w} : (∀ z, f ≠ .val z) → Big s f h v →
      Big h (.app (.val v) x) h' w → Big s (.app f x) h' w

/-!
#### 옴니 큰걸음 의미론

트리플 `triple t P Q`로 나타내고 싶은 성질은 다음과 같다. 사전조건 `P`를 만족하는 어떤 입력 상태 `s`를
택하더라도, 초기 구성 `(s, t)`에서 출발하는 프로그램의 모든 실행은 종료하고 사후조건 `Q`를 만족하는 최종 구성에
도달한다.

그런데 표준 큰걸음 판단 `Big s t h v`는 가능한 실행 _하나_만 기술한다. 이 판단으로 ‘특정 실행이 종료하면 `Q`를
만족하는 최종 구성에 도달한다’는 말은 표현할 수 있지만, ‘가능한 모든 실행이 종료한다’는 말까지 담을 수는 없다.

옴니 큰걸음 판단은 표준 큰걸음 판단을 일반화해 가능한 모든 실행의 성질을 나타낸다. `Eval s t Q`에서 `Q`는 최종
구성들의 집합이다. `(s, t)`에서 출발하는 모든 실행이 안전하게 종료하고 `Q`에 속하는 최종 구성에 도달한다는
뜻이다. `Q`는 값과 상태로 이루어진 쌍들의 집합이며, 동등하게 `Post` 타입, 곧 `Val → State → Prop` 타입의
사후조건으로 보아도 된다.

표준 큰걸음에서 옴니 큰걸음으로 확장하는 방식에는 일정한 패턴이 있다. 각 규칙을 따라가며 확인해 보자.

   값과 함수 정의. 판단 `Eval s (.val v) Q`는 상태 `s`에서 값 `v`가 사후조건 `Q`를 만족한다는 뜻이다. 따라서 이
   판단을 유도하려면 `Q v s`가 성립해야 한다.

   함수 적용. 치환한 항 `subst x v t`가 사후조건 `Q`를 만족하며 종료하면 `Val.fn x t`를 `v`에 적용한 항도 `Q`를
   만족하며 종료한다. 함수 자리가 값이 아니면 `appLeft` 규칙이 순차 실행과 비슷하게 진행한다. 사후조건 `R`이 함수
   자리의 평가에서 나올 수 있는 결과를 기술하고, 그 각각에 대해 적용식이 성공해야 한다.

   순차 실행. 상태 `s`에서 순차 실행 `.seq a b`가 사후조건 `Q`를 만족하며 종료하려면 무엇이 필요할까? 먼저 `s`에서
   `a`의 평가가 종료해야 한다. `(s, a)`를 실행해 얻을 수 있는 결과들의 집합(또는 이를 포함하는 과대 근사 집합)을
   `R`이라 하자. 그러면 순차 실행이 `Q` 안에서 종료함을 보이려면 `R`을 만족하는 어떤 중간 상태 `h`에서든 `b`의
   평가가 `Q`를 만족하며 종료함을 보여야 한다. let 바인딩도 마찬가지이며 치환이 한 번 더 필요하다.

   조건문. 항 `.ite (.val (.bool b)) t e`는 `b`가 `true`일 때 `t`와, `false`일 때 `e`와 같은 동작을 한다.

   상태를 사용하지 않는 기본 연산. 덧셈에서는 바뀌지 않은 상태 `s`와 값 `.int (a + b)`의 쌍이 사후조건 `Q`를
   만족해야 한다. 따라서 전제는 `Q (.int (a + b)) s`다.

   비결정적 구문은 조금 더 흥미롭다. `Eval.rand` 규칙은 상태 `s`에서 난수 생성기를 `.int n`에 적용할 때 결과가 `Q`를
   만족하려면 어떤 조건이 필요한지 말해 준다. 첫 전제는 `0 < n`이다. 두 번째 전제는 나올 수 있는 모든 값 `x`, 즉
   `0 ≤ x`이고 `x < n`인 모든 `x`에 대해 `x`와 `s`가 이루는 구성이 `Q`를 만족해야 한다는 것이다.

   메모리 기본 연산. 여기서 가장 흥미로운 경우는 비결정적 연산인 할당이다. 상태 `s`에서 `alloc`을 `v`에 적용해 `Q`
   안의 구성을 얻으려면, `s`에서 아직 쓰지 않은 임의의 주소 `p`에 대해 `.loc p`와 `s.write p (some v)`의 쌍이 `Q`를
   만족해야 한다. `allocBlock`의 규칙도 같은 생각을 따른다.
-/

inductive Eval : State → Term → Post → Prop where
  | val {s v} {Q : Post} : Q v s → Eval s (.val v) Q
  | fn {s x t} {Q : Post} : Q (.fn x t) s → Eval s (.fn x t) Q
  | fix {s f x t} {Q : Post} : Q (.fix f x t) s → Eval s (.fix f x t) Q
  | appFn {s x t v Q} : Eval s (subst x v t) Q →
      Eval s (.app (.val (.fn x t)) (.val v)) Q
  | appFix {s f x t v Q} : Eval s (subst x v (subst f (.fix f x t) t)) Q →
      Eval s (.app (.val (.fix f x t)) (.val v)) Q
  | seq {s a b Q} {R : Post} : Eval s a R → (∀ v h, R v h → Eval h b Q) →
      Eval s (.seq a b) Q
  | letE {s x a b Q} {R : Post} : Eval s a R → (∀ v h, R v h → Eval h (subst x v b) Q) →
      Eval s (.letE x a b) Q
  | ite {s} {b : Bool} {t e Q} : Eval s (if b then t else e) Q →
      Eval s (.ite (.val (.bool b)) t e) Q
  | add {s a b} {Q : Post} : Q (.int (a + b)) s →
      Eval s (binary .add (.val (.int a)) (.val (.int b))) Q
  | div {s a b} {Q : Post} : b ≠ 0 → Q (.int (Int.tdiv a b)) s →
      Eval s (binary .div (.val (.int a)) (.val (.int b))) Q
  | rand {s n} {Q : Post} : 0 < n → (∀ x, 0 ≤ x → x < n → Q (.int x) s) →
      Eval s (unary .rand (.val (.int n))) Q
  | alloc {s : State} {v} {Q : Post} : (∀ p, s.lookup p = none → Q (.loc p) (s.write p (some v))) →
      Eval s (unary .alloc (.val v)) Q
  | get {s : State} {p v} {Q : Post} : s.lookup p = some v → Q v s →
      Eval s (unary .get (.val (.loc p))) Q
  | set {s : State} {p old v} {Q : Post} : s.lookup p = some old → Q .unit (s.write p (some v)) →
      Eval s (binary .set (.val (.loc p)) (.val v)) Q
  | free {s : State} {p old} {Q : Post} : s.lookup p = some old → Q .unit (s.write p none) →
      Eval s (unary .free (.val (.loc p))) Q
  | sub {s a b} {Q : Post} : Q (.int (a - b)) s →
      Eval s (binary .sub (.val (.int a)) (.val (.int b))) Q
  | mul {s a b} {Q : Post} : Q (.int (a * b)) s →
      Eval s (binary .mul (.val (.int a)) (.val (.int b))) Q
  | lt {s a b} {Q : Post} : Q (.bool (decide (a < b))) s →
      Eval s (binary .lt (.val (.int a)) (.val (.int b))) Q
  | le {s a b} {Q : Post} : Q (.bool (decide (a ≤ b))) s →
      Eval s (binary .le (.val (.int a)) (.val (.int b))) Q
  | gt {s a b} {Q : Post} : Q (.bool (decide (a > b))) s →
      Eval s (binary .gt (.val (.int a)) (.val (.int b))) Q

  | ptrAdd {s p n} {Q : Post} : (0 : Int) ≤ Int.ofNat p + n → Q (.loc (Int.ofNat p + n).natAbs) s →
      Eval s (binary .ptrAdd (.val (.loc p)) (.val (.int n))) Q
  | allocBlock {s : State} {n : Int} {Q : Post} : 0 ≤ n →
      (∀ p, p ≠ 0 → s.disjoint (cells p (List.replicate n.toNat .uninit)) →
        Q (.loc p) ((cells p (List.replicate n.toNat .uninit)).union s)) →
      Eval s (unary .allocBlock (.val (.int n))) Q
  | deleteBlock {s : State} {p} {xs : List Val} {Q : Post} :
      (cells p (.int xs.length :: xs)).disjoint s → Q .unit s →
      Eval ((cells p (.int xs.length :: xs)).union s) (unary .deleteBlock (.val (.loc p))) Q
  | eqLoc {s p q} {Q : Post} : Q (.bool (decide (p = q))) s →
      Eval s (binary .eqLoc (.val (.loc p)) (.val (.loc q))) Q
  | neLoc {s p q} {Q : Post} : Q (.bool (decide (p ≠ q))) s →
      Eval s (binary .neLoc (.val (.loc p)) (.val (.loc q))) Q
  | appLeft {s f x} {R Q : Post} : (∀ v, f ≠ .val v) → Eval s f R →
      (∀ v h, R v h → Eval h (.app (.val v) x) Q) → Eval s (.app f x) Q

/-!
`Eval s t Q`가 성립한다고 해서 `Q`가 `(s, t)`에서 도달할 수 있는 구성들의 집합과 꼭 같지는 않다. `Q`는 그 집합의
_과대 근사_여도 된다. `(s, t)`와 거기서 도달할 수 있는 구성의 _정확한_ 집합을 연결하는 귀납적 정의를 만들려 하면
불필요하게 복잡해진다.

또 `(s, t)`에서 출발하는 실행 중 하나라도 오류를 만나 더 진행할 수 없는 구성에 도달하면 `Eval s t Q`는 성립하지
않는다. `let n = rand 10 in (f n)`을 예로 보자. `Eval.letE` 규칙을 적용하면 `rand 10`의 사후조건 `R`은 `[0..9]`의
모든 정수를 포함해야 한다. 이 규칙의 두 번째 전제는 `∀ v h, R v h → Eval h (subst x v b) Q` 형태다. 이 예에서는
`R`에 속하는 모든 결과, 따라서 `[0..9]`의 모든 정수 `n`에 대해 `f n`이 종료해야 한다는 뜻이다.

프로그램 `let n = rand 2 in 1 / n`을 보면 두 판단의 차이가 분명해진다. 한 실행은 `1`을 뽑아 `1`을 반환하며, `Big`이
말할 수 있는 것은 여기까지다. 다른 실행은 `0`을 뽑아 0으로 나누게 되므로 어떤 사후조건에 대해서도 `Eval`이
성립하지 않는다.
-/

example (s : State) : Big s (.letE "n" (unary .rand (.val (.int 2)))
    (binary .div (.val (.int 1)) (.var "n"))) s (.int 1) := by
  apply Big.letE (Big.prim (.rand (x := 1) (by decide) (by decide)))
  exact Big.prim (.div (by decide))

example (s : State) (Q : Post) : ¬ Eval s (.letE "n" (unary .rand (.val (.int 2)))
    (binary .div (.val (.int 1)) (.var "n"))) Q := by
  intro e
  cases e with
  | letE first next =>
    cases first with
    | rand _ all =>
      cases next _ _ (all 0 (by decide) (by decide)) with
      | div nz _ => exact nz rfl
      | appLeft _ e _ => cases e with
        | appLeft h _ _ => exact h _ rfl
    | appLeft h _ _ => exact h _ rfl

/-!
나눗셈을 덧셈으로 바꾸면 모든 실행이 안전하다. 이때 `R`로는 난수에서 나올 수 있는 두 결과의 집합을 고르면 된다.
-/

example (s : State) : Eval s (.letE "n" (unary .rand (.val (.int 2)))
    (binary .add (.val (.int 1)) (.var "n")))
    (fun v h => (v = .int 1 ∨ v = .int 2) ∧ h = s) := by
  apply Eval.letE (R := fun v h => (v = .int 0 ∨ v = .int 1) ∧ h = s)
  · apply Eval.rand (by decide)
    intro x lo hi
    have cases01 : x = 0 ∨ x = 1 := by omega
    rcases cases01 with rfl | rfl <;> simp
  · rintro _ _ ⟨rfl | rfl, rfl⟩
    · exact .add ⟨.inl rfl, rfl⟩
    · exact .add ⟨.inr rfl, rfl⟩

/-!
### 트리플의 정의

이제 이 강의에서 가장 중요한 정의를 만날 차례다!

`triple t P Q`는 사전조건 `P`를 만족하는 임의의 입력 상태 `s`에서 `(s, t)`의 모든 가능한 실행이 종료하고 사후조건
`Q`를 만족하는 최종 구성에 도달한다는 뜻이다. 옴니 큰걸음 의미론으로는 이를 다음과 같이 나타낸다.
-/

def triple (t : Term) (H : HProp Val) (Q : Post) := ∀ s, H s → Eval s t Q

/-!
술어 `Eval s t Q`가 종료성을 포함하므로 이를 바탕으로 정의한 `triple t P Q`도 종료성을 포함한다. 따라서 이는 ‘전체
정확성’ 트리플이다. `Eval`을 `inductive` 대신 `coinductive` 명령으로 선언했다면 무한 실행도 허용했을 것이다.

`Eval`을 그렇게 공귀납적으로 정의하면 ‘부분 정확성’ 트리플을 얻는다. 그래도 어떤 실행도 도중에 막히지 않는다는
성질은 여전히 담긴다. 가능한 각 실행은 사후조건을 만족하는 결과와 함께 안전하게 종료하거나, 아니면 무한히
진행한다.

프로그램 논리가 발전하는 동안 대부분의 연구는 ‘부분 정확성’ 논리에 집중했다. 설정에 따라 ‘전체 정확성’을 표현하는
일은 훨씬 까다롭다. 비결정적 작은걸음 의미론을 쓰거나 특히 동시 프로그램을 다룰 때는 종료성을 어떻게 나타낼지
자명하지 않다. 다만 동시성이 없는 순차 프로그램을 다루는 한, 옴니 큰걸음 의미론을 사용하면 비결정적 실행의
종료성을 더 쉽게 추론할 수 있다.
-/

/-!
### 구조 규칙

트리플을 정의했으므로 이제 분리 논리의 추론 규칙을 기술하고 증명할 수 있다. 이 장에서는 구조 규칙에 집중하고
나머지 규칙은 다음 장에서 살펴본다. 먼저 규칙을 제시한 뒤 증명한다.

프레임 규칙은 임의의 트리플에서 사전조건과 사후조건 양쪽에 임의의 힙 술어를 덧붙일 수 있다고 말한다.

```lean
theorem triple_frame (F : HProp Val) (ht : triple t P Q) :
    triple t (hstar P F) (fun v => hstar (Q v) F)
```

귀결 규칙은 호어 논리에서와 마찬가지로 사전조건을 강화하거나 사후조건을 약화해도 트리플이 여전히 유효하다고
말한다.

```lean
theorem triple_conseq (ht : triple t P' Q') (pre : himpl P P') (post : qimpl Q' Q) :
    triple t P Q
```

‘순수 명제 추출 규칙’에 따르면 `p → triple t P Q`로부터 `triple t (hstar (hpure p) P) Q`를 유도할 수 있다. 함의에
대한 `himpl_hstar_hpure_l`처럼 트리플의 사전조건에서 순수 명제를 꺼내는 구조 규칙이다.

```lean
theorem triple_hpure (ht : p → triple t P Q) : triple t (hstar (hpure p) P) Q
```

‘존재 변수 추출 규칙’에 따르면 `∀ x, triple t (J x) Q`로부터 `triple t (hexists J) Q`를 유도할 수 있다. 함의에 대한
`himpl_hexists_l`에 대응하는 규칙이다.

```lean
theorem triple_hexists (hs : ∀ x, triple t (J x) Q) : triple t (hexists J) Q
```
-/

/-!
## 더 알아보기

### 귀결 규칙의 증명

귀결 규칙을 증명하려면 사후조건을 약화해도 옴니 큰걸음 판단이 보존됨을 보이면 된다. `Eval s t Q`에서 사후조건 `Q`는
`(s, t)`로부터 도달할 수 있는 구성 집합의 과대 근사다. 따라서 `Q`가 더 큰 집합 `Q'`에 포함되면 `Q'` 역시
`(s, t)`에서 도달할 수 있는 구성들의 과대 근사다. 귀납법으로 이를 곧바로 형식화할 수 있다. 전제에서 사후조건을
직접 요구하는 규칙에는 포함 관계 `inc`를, 나머지 규칙에는 귀납 가설을 쓴다.
-/

theorem eval_conseq {s t Q} (e : Eval s t Q) {Q' : Post}
    (inc : qimpl Q Q') : Eval s t Q' := by
  induction e generalizing Q' with
  | val hp => exact .val (inc _ _ hp)
  | fn hp => exact .fn (inc _ _ hp)
  | fix hp => exact .fix (inc _ _ hp)
  | add hp => exact .add (inc _ _ hp)
  | sub hp => exact .sub (inc _ _ hp)
  | mul hp => exact .mul (inc _ _ hp)
  | lt hp => exact .lt (inc _ _ hp)
  | le hp => exact .le (inc _ _ hp)
  | gt hp => exact .gt (inc _ _ hp)
  | eqLoc hp => exact .eqLoc (inc _ _ hp)
  | neLoc hp => exact .neLoc (inc _ _ hp)
  | appFn _ ih => exact .appFn (ih inc)
  | appFix _ ih => exact .appFix (ih inc)
  | ite _ ih => exact .ite (ih inc)
  | seq first _ _ ih => exact .seq first (fun v h hv => ih v h hv inc)
  | letE first _ _ ih => exact .letE first (fun v h hv => ih v h hv inc)
  | appLeft nv first _ _ ih => exact .appLeft nv first (fun v h hv => ih v h hv inc)
  | div hn hp => exact .div hn (inc _ _ hp)
  | rand hn hp => exact .rand hn (fun x lo hi => inc _ _ (hp x lo hi))
  | alloc hp => exact .alloc (fun p fresh => inc _ _ (hp p fresh))
  | get e hp => exact .get e (inc _ _ hp)
  | set e hp => exact .set e (inc _ _ hp)
  | free e hp => exact .free e (inc _ _ hp)
  | ptrAdd hn hp => exact .ptrAdd hn (inc _ _ hp)
  | allocBlock hn hp => exact .allocBlock hn (fun p nz d => inc _ _ (hp p nz d))
  | deleteBlock d hp => exact .deleteBlock d (inc _ _ hp)

/-!
여기서 귀결 규칙을 유도하는 것은 간단하다.
-/

theorem triple_conseq {t P' Q' P Q} (ht : triple t P' Q') (pre : himpl P P')
    (post : qimpl Q' Q) : triple t P Q := fun s hs => eval_conseq (ht s (pre s hs)) post

/-!
### 프레임 규칙의 증명

두 번째로 증명할 핵심 성질은 ‘프레임 규칙’이다. 명세 `triple t P Q`가 성립하면 임의의 `F`에 대해
`triple t (hstar P F) (fun v => hstar (Q v) F)`를 유도할 수 있다는 규칙이다.

직관적으로 항 `t`가 `P`를 만족하는 힙에서 안전하게 실행된다면, 그 힙에 `F`를 만족하는 겹치지 않는 부분을 덧붙인 어떤
힙에서도 같은 방식으로 동작해야 한다. 또한 `t`를 평가하는 동안 추가한 상태는 그대로여야 한다.

프레임 규칙 증명의 핵심은 서로소인 힙 조각을 덧붙여도 `Eval`이 보존된다는 점이다. 이를 기술하기 위해 보조 사후조건
`withFrame Q b`를 둔다. `Q`에 속하는 결과의 상태에 서로소인 힙 `b`를 덧붙인 것을 나타낸다. 이렇게 덧붙인 힙이 읽기,
쓰기와 어떻게 맞물리는지는 작은 보조정리 몇 개로 정리한다.
-/

private def withFrame (Q : Post) (b : State) : Post :=
  fun v h => ∃ a, Q v a ∧ a.disjoint b ∧ h = a.union b

private theorem in_frame {s b : State} {v} {Q : Post} (q : Q v s) (d : s.disjoint b) :
    withFrame Q b v (s.union b) := ⟨s, q, d, rfl⟩

private theorem lookup_union_some {s b : State} {p v} (e : s.lookup p = some v) :
    (s.union b).lookup p = some v := by simp [Heap.union, e]

private theorem frame_absent {s b : State} {p v} (d : s.disjoint b) (e : s.lookup p = some v) :
    b.lookup p = none := (d p).resolve_left (by simp [e])

private theorem frame_write {s b : State} {p v} (d : s.disjoint b) (absent : b.lookup p = none) :
    (s.write p v).disjoint b ∧ (s.union b).write p v = (s.write p v).union b := by
  constructor
  · intro i
    by_cases e : i = p
    · exact Or.inr (e.symm ▸ absent)
    · simpa [Heap.write, e] using d i
  · apply Heap.ext_lookup
    intro i
    by_cases e : i = p
    · subst i
      cases v <;> simp [Heap.write, Heap.union, absent]
    · simp [Heap.write, Heap.union, e]

/-!
증명은 유도에 대한 귀납법으로 진행하며, 가장 흥미로운 단계는 할당, 즉 아래의 `alloc` 경우다. `Eval.alloc`의 전제
`hp`는 `s`에서 아직 쓰지 않은 모든 주소 `p`에 대해 성립한다. 보일 것은 `s.union b`에서 아직 쓰지 않은 모든 주소
`p`에 대한 성질이다. 할당 후보가 되는 주소의 집합을 더 좁히는 것이므로 결론이 성립한다. 이 단계에서
`none_union`은 합집합에서 쓰이지 않은 주소가 양쪽 모두에서 쓰이지 않았음을 알려 준다.
-/

private theorem eval_with_frame {s t Q} (e : Eval s t Q) (b : State) (d : s.disjoint b) :
    Eval (s.union b) t (withFrame Q b) := by
  induction e with
  | val hp => exact .val (in_frame hp d)
  | fn hp => exact .fn (in_frame hp d)
  | fix hp => exact .fix (in_frame hp d)
  | add hp => exact .add (in_frame hp d)
  | sub hp => exact .sub (in_frame hp d)
  | mul hp => exact .mul (in_frame hp d)
  | lt hp => exact .lt (in_frame hp d)
  | le hp => exact .le (in_frame hp d)
  | gt hp => exact .gt (in_frame hp d)
  | eqLoc hp => exact .eqLoc (in_frame hp d)
  | neLoc hp => exact .neLoc (in_frame hp d)
  | appFn _ ih => exact .appFn (ih d)
  | appFix _ ih => exact .appFix (ih d)
  | ite _ ih => exact .ite (ih d)
  | seq _ _ ih₁ ih₂ =>
    exact .seq (ih₁ d) (fun v _ ⟨h, hv, dh, eq⟩ => eq.symm ▸ ih₂ v h hv dh)
  | letE _ _ ih₁ ih₂ =>
    exact .letE (ih₁ d) (fun v _ ⟨h, hv, dh, eq⟩ => eq.symm ▸ ih₂ v h hv dh)
  | appLeft nv _ _ ih₁ ih₂ =>
    exact .appLeft nv (ih₁ d) (fun v _ ⟨h, hv, dh, eq⟩ => eq.symm ▸ ih₂ v h hv dh)
  | div nz hp => exact .div nz (in_frame hp d)
  | rand lo hp => exact .rand lo (fun x hx hx' => in_frame (hp x hx hx') d)
  | get read hp => exact .get (lookup_union_some read) (in_frame hp d)
  | set read hp =>
    exact .set (lookup_union_some read) ⟨_, hp, (frame_write d (frame_absent d read)).1,
      (frame_write d (frame_absent d read)).2⟩
  | free read hp =>
    obtain ⟨dh, eq⟩ := frame_write (v := none) d (frame_absent d read)
    exact .free (lookup_union_some read) ⟨_, hp, dh, eq⟩
  | alloc hp =>
    apply Eval.alloc
    intro p fresh
    obtain ⟨a₀, b₀⟩ := none_union.mp fresh
    exact ⟨_, hp p a₀, (frame_write d b₀).1, (frame_write d b₀).2⟩
  | ptrAdd lo hp => exact .ptrAdd lo (in_frame hp d)
  | allocBlock hn hp =>
    apply Eval.allocBlock hn
    intro p nz hd
    obtain ⟨a₀, b₀⟩ := disjoint_union_left.mp hd
    exact ⟨_, hp p nz a₀, disjoint_union_left.mpr ⟨fun i => (b₀ i).symm, d⟩,
      (union_assoc _ _ _).symm⟩
  | deleteBlock d₀ hp =>
    obtain ⟨cb, sb⟩ := disjoint_union_left.mp d
    rw [union_assoc]
    exact .deleteBlock (disjoint_union_right.mpr ⟨d₀, cb⟩) (in_frame hp sb)

/-!
사후조건 `withFrame Q b`는 분리 논리곱으로도 쓸 수 있다. 이때 둘째 힙 술어는 힙 `b`만을 정확히 기술한다.
-/

theorem eval_frame {s t Q} (e : Eval s t Q) (b : State) (d : s.disjoint b) :
    Eval (s.union b) t (fun v => hstar (Q v) (fun h => h = b)) :=
  eval_conseq (eval_with_frame e b d) (fun _ _ ⟨h, hp, dh, eq⟩ => ⟨h, b, hp, rfl, dh, eq⟩)

/-!
힙을 덧붙여도 `Eval`이 보존된다는 사실과 `eval_conseq`로부터 프레임 규칙을 유도한다.
-/

theorem triple_frame {t P Q} (F : HProp Val) (ht : triple t P Q) :
    triple t (hstar P F) (fun v => hstar (Q v) F) := by
  rintro _ ⟨s, b, hp, fb, d, rfl⟩
  exact eval_conseq (eval_with_frame (ht s hp) b d)
    (fun _ _ ⟨h, hp', dh, eq⟩ => ⟨h, b, hp', fb, dh, eq⟩)

/-!
### 추출 규칙의 증명

`triple`의 정의를 펼친 뒤 입력 상태가 사전조건을 만족한다는 가설을 분해하면 추출 규칙을 증명할 수 있다. 순수 명제의
경우에는 보조정리 `hstar_hpure_l`이 이 일을 한다.
-/

theorem triple_hpure {p : Prop} {t P Q} (ht : p → triple t P Q) :
    triple t (hstar (hpure p) P) Q := by
  intro h pre
  obtain ⟨hp, ph⟩ := (hstar_hpure_l p P h).mp pre
  exact ht hp h ph

/-!
#### 연습문제: 별 1개, 표준, 특히 유용 (triple_hexists)

`triple_hexists`를 증명하라.
-/

theorem triple_hexists {J : α → HProp Val} {t Q} (hs : ∀ x, triple t (J x) Q) :
    triple t (hexists J) Q := fun h ⟨x, hx⟩ => hs x h hx

/-!
### 구조 규칙에서 유도한 규칙

트리플을 증명할 때 프레임 규칙을 그대로 적용할 수 있는 경우는 드물다. 어떤 `F`에 대해 사전조건이 정확히
`hstar P F` 형태이고 사후조건이 정확히 `fun v => hstar (Q v) F` 형태여야 하기 때문이다. 예를 들어
`triple t (hstar F P) (fun v => hstar (Q v) F)`라는 목표에서는 `hstar F P`가 `hstar P F`와 구문상 일치하지 않으므로
프레임 규칙을 바로 쓸 수 없다.

프레임 규칙과 귀결 규칙을 하나의 ‘귀결-프레임 규칙’으로 결합하면 이 제약을 없앨 수 있다. 아래 규칙을 사용하면 두
트리플의 사전조건과 사후조건이 어떤 구문 형태인지에 구애받지 않고, 한 트리플로부터 다른 트리플을 유도할 수 있다.

#### 연습문제: 별 1개, 표준, 특히 유용 (triple_conseq_frame)

귀결 규칙과 프레임 규칙을 결합한 규칙을 증명하라.
-/

theorem triple_conseq_frame {t P P₁ P₂ Q₁ Q} (ht : triple t P₁ Q₁)
    (pre : himpl P (hstar P₁ P₂)) (post : qimpl (fun v => hstar (Q₁ v) P₂) Q) :
    triple t P Q := triple_conseq (triple_frame P₂ ht) pre post

/-!
앞에서 든 예는 이제 교환법칙만으로 해결된다.
-/

example {t P Q} {F : HProp Val} (ht : triple t P Q) :
    triple t (hstar F P) (fun v => hstar (Q v) F) := by
  apply triple_conseq_frame (P₂ := F) ht
  · rw [hstar_comm]
    exact himpl_refl _
  · exact qimpl_refl _

/-!
추출 규칙 `triple_hpure`는 `hstar (hpure p) P` 형태의 사전조건을 가정한다. 아래의 변형 `triple_hpure'`에서는 순수
부분만 있는 사전조건 `hpure p`를 가정한다.

#### 연습문제: 별 1개, 표준, 선택 (triple_hpure')

`triple_hpure'`가 실제로 `triple_hpure`의 따름정리임을 증명하라. (아래에 적힌 증명은 `triple`의 정의로 되돌아간다.
`triple_hpure`를 사용하는 증명을 찾아보라.)
-/

theorem triple_hpure' {p : Prop} {t Q} (ht : p → triple t hempty Q) :
    triple t (hpure p) Q := fun h ⟨eq, hp⟩ => ht hp h eq

/-!
### 힙에 이름을 붙이는 규칙

`triple t P Q`를 증명하려면 `P`를 만족하는 모든 힙 `h`에 대해 `triple t (fun s => s = h) Q`가 성립함을 보이면 된다.
즉, `triple`이 입력 힙을 추상화하더라도, `t`를 평가하는 동안 다루는 구체적인 힙에 `h`라는 이름을 붙여 참조할 수
있다. 사용 예는 뒤의 `WPsem` 장에 있는 보조정리 `wp_equiv_2`에서 만난다.

#### 연습문제: 별 1개, 표준, 선택 (triple_named_heap)

추론 규칙 `triple_named_heap`을 증명하라.
-/

theorem triple_named_heap {t P Q} (ht : ∀ h, P h → triple t (fun s => s = h) Q) :
    triple t P Q := fun h hp => ht h hp h rfl

/-!
## 선택 학습

### 존재 양화사에 대한 또 다른 구조 규칙

초기의 분리 논리 논문에서는 `triple_hexists` 대신 여기서 `triple_hexists2`라고 부르는 규칙을 사용한다. 사전조건과
사후조건 모두에 존재 양화사가 등장하는 규칙이다. 다음에서 보듯 귀결 규칙이 있으면 두 규칙은 동치다.

#### 연습문제: 별 2개, 표준, 특히 유용 (triple_hexists2)

`triple_hexists`와 `triple_conseq`, 그리고 함의 보조정리 `himpl_hexists_r`를 사용해 `triple_hexists2`를 유도할 수
있음을 증명하라. (아래에 적힌 증명은 `Eval`을 직접 다룬다. 이 규칙들만 사용하는 증명을 찾아보라.)
-/

theorem triple_hexists2 {t} {P : α → HProp Val} {Q : α → Post}
    (ht : ∀ x, triple t (P x) (Q x)) : triple t (hexists P) (fun v => hexists fun x => Q x v) :=
  fun s ⟨x, hp⟩ => eval_conseq (ht x s hp) (fun _ _ h => ⟨x, h⟩)

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (triple_hexists_of_triple_hexists2)

반대로 `triple_hexists2`와 `triple_conseq`, 그리고 함의 보조정리 `himpl_hexists_l`을 사용해 `triple_hexists`를 유도할
수 있음을 증명하라. 물론 이 증명에서는 `triple_hexists`를 사용할 수 없다. (아래에 적힌 증명은 `triple_hexists`를
그대로 쓰고 있으므로 바꾸어야 한다.)
-/

theorem triple_hexists_of_triple_hexists2 {t} {P : α → HProp Val} {Q : Post}
    (ht : ∀ x, triple t (P x) Q) : triple t (hexists P) Q := triple_hexists ht

/-!
`triple_hexists`는 `triple_hexists2`보다 간결해 실제 증명에서 쓰기 쉽다.

### 작은걸음 의미론

언어의 형식 의미론이 큰걸음 방식 대신 작은걸음 방식으로 주어졌다고 하자. 이때 전체 정확성 트리플을 어떻게 형식화할
수 있을까? 두 가지 방법을 살펴본다. 첫째는 작은걸음 판단과 옴니 큰걸음 판단 사이의 관계를 형식적으로 보이는
방법이다. 둘째는 작은걸음 판단으로 트리플을 직접 정의하는 방법이다. 두 방법을 설명하기 전에 작은걸음 의미론의
형식화부터 살펴보자.

판단 `Step s t h u`는 작은걸음 축약 관계를 나타낸다. 프로그램 구성 `(s, t)`가 한 번의 축약으로 `(h, u)`에 도달할 수
있다는 뜻이다. 정의는 표준적인 형태다. 문맥 규칙 `seqCtx`, `letCtx`, `appLeft`는 항의 안쪽을 축약한다. 나머지
규칙은 항의 뿌리에서 축약하며, `prim` 규칙은 기본 연산의 동작을 관계 `PrimitiveStep`에서 가져온다.
-/

inductive Step : State → Term → State → Term → Prop where
  | seqCtx {s t h t' b} : Step s t h t' → Step s (.seq t b) h (.seq t' b)
  | letCtx {s t h t' x b} : Step s t h t' → Step s (.letE x t b) h (.letE x t' b)
  | fn {s x t} : Step s (.fn x t) s (.val (.fn x t))
  | fix {s f x t} : Step s (.fix f x t) s (.val (.fix f x t))
  | appFn {s x t w} : Step s (.app (.val (.fn x t)) (.val w)) s (subst x w t)
  | appFix {s f x t w} : Step s (.app (.val (.fix f x t)) (.val w)) s (subst x w (subst f (.fix f x t) t))
  | ite {s} {b : Bool} {t e} : Step s (.ite (.val (.bool b)) t e) s (if b then t else e)
  | seq {s v t} : Step s (.seq (.val v) t) s t
  | letE {s x v t} : Step s (.letE x (.val v) t) s (subst x v t)
  | prim {s t h v} : PrimitiveStep s t h v → Step s t h (.val v)
  | appLeft {s f x h f'} : Step s f h f' → Step s (.app f x) h (.app f' x)

/-!
판단 `Steps s t h u`는 `Step`의 반사·추이 폐포다. 즉, 구성 `(s, t)`가 0번, 1번 또는 그 이상의 축약을 거쳐
`(h, u)`에 도달할 수 있다는 뜻이다.
-/

inductive Steps : State → Term → State → Term → Prop where
  | refl {s t} : Steps s t s t
  | more {s t h u k v} : Step s t h u → Steps h u k v → Steps s t k v

theorem steps_of_step {s t h u} (one : Step s t h u) : Steps s t h u := .more one .refl

theorem steps_trans {s t h u k v} (a : Steps s t h u) (b : Steps h u k v) : Steps s t k v := by
  induction a with
  | refl => exact b
  | more one _ ih => exact .more one (ih b)

/-!
술어 `trm_is_val t`는 `t`가 값이라는 뜻이다.
-/

def trm_is_val : Term → Prop
  | .val _ => True
  | _ => False

/-!
`t`가 값이 아닌 구성 `(s, t)`를 생각하자. 한 단계도 축약할 수 없다면 그 구성이 _막혔다(stuck)_고 한다. 반대로
`(s, t)`에서 한 단계 진행할 수 있으면 _축약 가능하다(reducible)_고 한다.
-/

def reducible (s : State) (t : Term) := ∃ h u, Step s t h u

/-!
값은 축약할 수 없다.
-/

theorem reducible_val_inv (s : State) (v : Val) : ¬ reducible s (.val v) := by
  rintro ⟨_, _, st⟩
  cases st with
  | prim hp => cases hp

/-!
술어 `notstuck s t`는 `t`가 값이거나 `t`가 축약 가능하다는 뜻이다.
-/

def notstuck (s : State) (t : Term) := trm_is_val t ∨ reducible s t

/-!
### 작은걸음 의미론과 옴니 큰걸음 의미론의 동치

옴니 큰걸음 의미론을 출발점으로 삼으면 `triple`의 정의는 곧바로 이 의미론에 대해 건전하다. 결론 자체가
`Eval s t Q`이기 때문이다. 작은걸음 의미론에서 출발할 때는 `triple t P Q`가 다음을 보장함을 증명해야 한다. `P`를
만족하는 힙에서 `t`를 평가하는 모든 경우에 (1) 실행이 종료하고, (2) 반드시 어떤 값에 도달하며, (3) 그 값과 최종
상태가 사후조건 `Q`를 만족해야 한다. 먼저 각 성질을 형식화한다.

판단 `Terminates s t`는 귀납적으로 정의한다. `(s, t)`에서 가능한 모든 한 걸음이 종료하는 구성으로 이어지면
`(s, t)`에서 시작한 실행도 종료한다. 이미 값에 도달한 구성에서는 한 걸음도 진행할 수 없으므로 종료하는 것으로
간주한다.
-/

inductive Terminates : State → Term → Prop where
  | step {s t} : (∀ h u, Step s t h u → Terminates h u) → Terminates s t

/-!
판단 `safe s t`는 어떤 실행도 막힌 항에 도달할 수 없다는 뜻이다. 다시 말해 `(s, t)`에서 도달할 수 있는 모든 구성
`(h, u)`는 이미 값에 도달했거나 더 축약할 수 있다.
-/

def safe (s : State) (t : Term) := ∀ h u, Steps s t h u → notstuck h u

/-!
판단 `correct s t Q`는 `(s, t)`에서 시작한 실행이 최종 구성에 도달하면 그 구성이 `Q`를 만족한다는 뜻이다.
-/

def correct (s : State) (t : Term) (Q : Post) := ∀ h v, Steps s t h (.val v) → Q v h

/-!
`safe`와 `correct`를 함께 요구하면 ‘부분 정확성’이고, `safe`, `correct`, `Terminates`를 모두 요구하면 ‘전체
정확성’이다. 우리가 보일 건전성 정리는 `triple t P Q`가 전체 정확성을 함의한다는 것이다.

```lean
triple t P Q → ∀ s, P s → Terminates s t ∧ safe s t ∧ correct s t Q
```

건전성을 증명하기 위해 작은걸음 방식으로 전체 정확성을 표현하는 귀납적 술어 `SEval`을 도입한다. 먼저 `SEval`이
`safe`, `correct`, `Terminates`를 모두 함의함을 증명하고, 이어서 `SEval`이 옴니 큰걸음 판단 `Eval`과 어떻게
연결되는지 증명한다.

판단 `SEval s t Q`는 `(s, t)`에서 시작하는 모든 실행이 종료하며 `Q`를 만족하는 구성에 도달한다는 뜻이다. ‘기초’
경우에는 최종 구성 `(s, v)`가 `Q`를 만족하면 `SEval s (.val v) Q`가 성립한다. ‘단계’ 경우에는 두 조건이 갖추어지면
`SEval s t Q`가 성립한다. 첫째, 구성 `(s, t)`를 축약할 수 있어야 한다. 둘째, `(s, t)`에서 한 걸음에 도달할 수 있는
모든 `(h, u)`에 대해 `SEval h u Q`가 성립해야 한다.
-/

inductive SEval : State → Term → Post → Prop where
  | val {s v} {Q : Post} : Q v s → SEval s (.val v) Q
  | step {s t Q} : reducible s t → (∀ h u, Step s t h u → SEval h u Q) → SEval s t Q

/-!
#### 연습문제: 별 2개, 표준, 선택 (seval_val_inv)

`SEval`에 익숙해지기 위한 준비로 다음 역전 보조정리를 증명하라. 값 `v`에 대해 `SEval s (.val v) Q`가 성립하면
`Q v s`가 성립한다는 명제다.
-/

theorem seval_val_inv {s v Q} (e : SEval s (.val v) Q) : Q v s := by
  cases e with
  | val post => exact post
  | step red _ => exact False.elim (reducible_val_inv _ _ red)

/-!
먼저 `SEval`의 세 가지 핵심 성질인 종료성, 안전성, 정확성을 살펴보자.

#### 연습문제: 별 2개, 표준, 특히 유용 (seval_terminates)

`SEval`이 종료성을 보장함을 증명하라.
-/

theorem seval_terminates {s t Q} (e : SEval s t Q) : Terminates s t := by
  sorry

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (seval_safe)

`SEval`이 안전성을 보장함을 증명하라.
-/

theorem seval_safe {s t Q} (e : SEval s t Q) : safe s t := by
  sorry

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (seval_correct)

`SEval`이 정확성을 보장함을 증명하라.
-/

theorem seval_correct {s t Q} (e : SEval s t Q) : correct s t Q := by
  sorry

/-!
세 결과를 묶으면 `SEval`의 건전성 정리를 얻는다. 위의 세 연습문제에 `sorry`가 남아 있는 동안에는 이 정리와 이에
의존하는 정리들도 완전히 증명된 것이 아니다. `#print axioms seval_sound`를 실행하면 `sorryAx`가 목록에 나온다.
-/

theorem seval_sound {s t Q} (e : SEval s t Q) : Terminates s t ∧ safe s t ∧ correct s t Q :=
  ⟨seval_terminates e, seval_safe e, seval_correct e⟩

/-!
이제 옴니 큰걸음 평가 판단이 작은걸음에 기반한 `SEval` 판단을 함의함을 보인다. 옴니 큰걸음 관계에 대한 귀납법으로
증명한다. 여기에는 항의 각 구문에 대해 옴니 큰걸음 평가 규칙에 대응하는 `SEval`의 평가 규칙이 성립한다는
보조정리들이 필요하다.

이 구문들 중에는 진행할 수 있는 걸음이 하나뿐인 것이 많다. 이 공통된 경우를 `seval_single`로 묶는다. `(s, t)`에서
갈 수 있는 곳이 `(h, u)`뿐이라면 `SEval h u Q`만 보이면 된다.
-/

private theorem seval_single {s t h u Q} (can : Step s t h u)
    (only : ∀ h' u', Step s t h' u' → h' = h ∧ u' = u) (e : SEval h u Q) :
    SEval s t Q := by
  refine .step ⟨h, u, can⟩ ?_
  intro h' u' st
  obtain ⟨rfl, rfl⟩ := only h' u' st
  exact e

theorem seval_fun {s x t} {Q : Post} (hp : Q (.fn x t) s) :
    SEval s (.fn x t) Q := by
  refine seval_single Step.fn ?_ (SEval.val hp)
  intro _ _ st
  cases st with
  | fn => exact ⟨rfl, rfl⟩
  | prim prim => cases prim

theorem seval_fix {s f x t} {Q : Post} (hp : Q (.fix f x t) s) :
    SEval s (.fix f x t) Q := by
  refine seval_single Step.fix ?_ (SEval.val hp)
  intro _ _ st
  cases st with
  | fix => exact ⟨rfl, rfl⟩
  | prim prim => cases prim

theorem seval_app_fun {s x t v Q} (e : SEval s (subst x v t) Q) :
    SEval s (.app (.val (.fn x t)) (.val v)) Q := by
  refine seval_single Step.appFn ?_ e
  intro _ _ st
  cases st with
  | appFn => exact ⟨rfl, rfl⟩
  | prim prim => cases prim
  | appLeft inner => exact False.elim (reducible_val_inv _ _ ⟨_, _, inner⟩)

theorem seval_app_fix {s f x t v Q} (e : SEval s (subst x v (subst f (.fix f x t) t)) Q) :
    SEval s (.app (.val (.fix f x t)) (.val v)) Q := by
  refine seval_single Step.appFix ?_ e
  intro _ _ st
  cases st with
  | appFix => exact ⟨rfl, rfl⟩
  | prim prim => cases prim
  | appLeft inner => exact False.elim (reducible_val_inv _ _ ⟨_, _, inner⟩)

/-!
#### 연습문제: 별 5개, 표준, 특히 유용 (seval_seq)

`SEval`에서 순차 실행에 대한 큰걸음 추론 규칙을 증명하라.
-/

theorem seval_seq {s t₁ t₂ Q Q₁} (first : SEval s t₁ Q₁)
    (next : ∀ h v, Q₁ v h → SEval h t₂ Q) : SEval s (.seq t₁ t₂) Q := by
  induction first with
  | val hp =>
    refine seval_single Step.seq ?_ (next _ _ hp)
    intro _ _ st
    cases st with
    | seq => exact ⟨rfl, rfl⟩
    | seqCtx inner => exact False.elim (reducible_val_inv _ _ ⟨_, _, inner⟩)
    | prim prim => cases prim
  | step red _ ih =>
    obtain ⟨h, t, head⟩ := red
    refine SEval.step ⟨_, _, Step.seqCtx head⟩ ?_
    intro _ _ st
    cases st with
    | seqCtx inner => exact ih _ _ inner next
    | seq => exact False.elim (reducible_val_inv _ _ ⟨_, _, head⟩)
    | prim prim => cases prim

/-!
#### 연습문제: 별 5개, 표준, 선택 (seval_let)

`seval_let`의 증명은 본문의 치환을 빼면 `seval_seq`의 증명과 같다.
-/

theorem seval_let {s x t₁ t₂ Q Q₁} (first : SEval s t₁ Q₁)
    (next : ∀ h v, Q₁ v h → SEval h (subst x v t₂) Q) : SEval s (.letE x t₁ t₂) Q := by
  induction first with
  | val hp =>
    refine seval_single Step.letE ?_ (next _ _ hp)
    intro _ _ st
    cases st with
    | letE => exact ⟨rfl, rfl⟩
    | letCtx inner => exact False.elim (reducible_val_inv _ _ ⟨_, _, inner⟩)
    | prim prim => cases prim
  | step red _ ih =>
    obtain ⟨h, t, head⟩ := red
    refine SEval.step ⟨_, _, Step.letCtx head⟩ ?_
    intro _ _ st
    cases st with
    | letCtx inner => exact ih _ _ inner next
    | letE => exact False.elim (reducible_val_inv _ _ ⟨_, _, head⟩)
    | prim prim => cases prim

/-!
조건문의 규칙에도 `seval_single`을 쓴다.
-/

theorem seval_if {s t₁ t₂ Q} {b : Bool} (e : SEval s (if b then t₁ else t₂) Q) :
    SEval s (.ite (.val (.bool b)) t₁ t₂) Q := by
  refine seval_single Step.ite ?_ e
  intro _ _ st
  cases st with
  | ite => exact ⟨rfl, rfl⟩
  | prim prim => cases prim

/-!
기본 연산과 `appLeft` 규칙에는 준비가 조금 필요하다. 첫 묶음은 셀 블록에 관한 보조정리다. `deleteBlock`이 남기는
상태는 실행 전 상태로 정해진다는 것과, `allocBlock`이 새 블록을 둘 자리를 언제나 찾을 수 있다는 것을 보인다.
-/

private theorem cell_at_base (p : Nat) (v : Val) (xs : List Val) :
    (cells p (v :: xs)).lookup p = some v := by
  simp [cells, Heap.union, Heap.single, Heap.write]

private theorem cells_outside (p i : Nat) (xs : List Val)
    (out : i < p ∨ p + xs.length ≤ i) : (cells p xs).lookup i = none := by
  induction xs generalizing p with
  | nil => rfl
  | cons v xs ih =>
    simp only [List.length_cons] at out
    have ne : i ≠ p := by omega
    have tail := ih (p + 1) (by omega)
    simp [cells, Heap.single, Heap.write, Heap.empty, Heap.union, ne, tail]

private theorem cells_inside (p i : Nat) (xs : List Val) (lo : p ≤ i)
    (hi : i < p + xs.length) : ∃ v, (cells p xs).lookup i = some v := by
  induction xs generalizing p with
  | nil => simp at hi; omega
  | cons x xs ih =>
    by_cases atBase : i = p
    · subst i; exact ⟨x, cell_at_base p x xs⟩
    · obtain ⟨v, hv⟩ := ih (p + 1) (by omega) (by simp at hi; omega)
      exact ⟨v, by simp [cells, Heap.single, Heap.write, Heap.empty, Heap.union, atBase, hv]⟩

private theorem delete_result_unique {p : Nat} {xs ys : List Val} {s h : State}
    (same : (cells p (.int xs.length :: xs)).union s = (cells p (.int ys.length :: ys)).union h)
    (ds : (cells p (.int xs.length :: xs)).disjoint s)
    (dh : (cells p (.int ys.length :: ys)).disjoint h) : s = h := by
  have valEq := congrArg (fun m : State => m.lookup p) same
  simp only [Heap.union, cell_at_base, Option.orElse_some] at valEq
  have len : xs.length = ys.length := by injection valEq with v; injection v with n; omega
  apply Heap.ext_lookup
  intro i
  by_cases inside : p ≤ i ∧ i < p + xs.length + 1
  · obtain ⟨v, hv⟩ := cells_inside p i (.int xs.length :: xs) inside.1 (by simp; omega)
    obtain ⟨w, hw⟩ := cells_inside p i (.int ys.length :: ys) inside.1 (by simp; omega)
    rw [frame_absent ds hv, frame_absent dh hw]
  · have ho := cells_outside p i (.int xs.length :: xs) (by simp; omega)
    have ho' := cells_outside p i (.int ys.length :: ys) (by simp; omega)
    have eq := congrArg (fun m : State => m.lookup i) same
    simpa [Heap.union, ho, ho'] using eq

private theorem fresh_cells (s : State) (xs : List Val) : ∃ p, p ≠ 0 ∧ s.disjoint (cells p xs) := by
  obtain ⟨n, bound⟩ := s.bounded
  refine ⟨n + 1, Nat.succ_ne_zero _, ?_⟩
  intro i
  by_cases small : i < n + 1
  · exact Or.inr (cells_outside _ _ _ (Or.inl small))
  · exact Or.inl (bound i (by omega))

/-!
둘째 묶음은 값에 적용한 기본 연산이 `PrimitiveStep`으로 기술한 걸음만 진행할 수 있음을 보인다. 여기서 기본 연산의
규칙 `seval_primitive`와 적용식의 함수 자리에 대한 규칙 `seval_app_left`를 얻는다.
-/

private theorem primitive_head_stuck {s f x h v} (pr : PrimitiveStep s (.app f x) h v) :
    ∀ s', ¬ reducible s' f := by
  cases pr <;> rintro s' ⟨k, u, st⟩ <;> cases st <;>
    first
    | (rename_i inner; exact reducible_val_inv _ _ ⟨_, _, inner⟩)
    | (rename_i pr; cases pr)

private theorem primitive_step_only {s s' t h v k u} (pr : PrimitiveStep s t h v)
    (st : Step s' t k u) : ∃ w, u = .val w ∧ PrimitiveStep s' t k w := by
  cases st with
  | prim hp => exact ⟨_, rfl, hp⟩
  | appLeft inner => exact False.elim (primitive_head_stuck pr _ ⟨_, _, inner⟩)
  | _ => cases pr

private theorem seval_primitive {s t Q} {h v} (pr : PrimitiveStep s t h v)
    (post : ∀ k w, PrimitiveStep s t k w → Q w k) : SEval s t Q := by
  refine .step ⟨h, .val v, .prim pr⟩ ?_
  intro k u st
  obtain ⟨w, rfl, eval⟩ := primitive_step_only pr st
  exact .val (post k w eval)

private theorem seval_app_left {s f x R Q} (first : SEval s f R)
    (next : ∀ v h, R v h → SEval h (.app (.val v) x) Q) : SEval s (.app f x) Q := by
  induction first with
  | val hp => exact next _ _ hp
  | step red _ ih =>
    obtain ⟨h, u, head⟩ := red
    refine .step ⟨_, _, .appLeft head⟩ ?_
    intro _ _ st
    cases st with
    | appLeft inner => exact ih _ _ inner next
    | prim pr => exact False.elim (primitive_head_stuck pr _ ⟨_, _, head⟩)
    | appFn => exact False.elim (reducible_val_inv _ _ ⟨_, _, head⟩)
    | appFix => exact False.elim (reducible_val_inv _ _ ⟨_, _, head⟩)

/-!
이제 옴니 큰걸음 판단이 작은걸음 기반 판단 `SEval`을 함의함을 귀납법으로 증명할 준비가 되었다. 역방향 함의도
성립하지만 건전성을 증명하는 데 필요하지 않으므로 여기서 증명하지는 않는다.

기본 연산의 각 경우에는 그 연산이 한 걸음 진행할 수 있음을 보여야 한다. 그중 흥미로운 것은 `rand`와 `alloc`이다.
`rand`에서는 가능한 결과로 `0`을 제시하고, `alloc`에서는 상태에 저장된 한계에서 아직 쓰지 않은 주소를 얻는다.
-/

theorem seval_of_eval {s t Q} (e : Eval s t Q) : SEval s t Q := by
  induction e with
  | val hp => exact .val hp
  | fn hp => exact seval_fun hp
  | fix hp => exact seval_fix hp
  | appFn _ ih => exact seval_app_fun ih
  | appFix _ ih => exact seval_app_fix ih
  | seq _ _ ih₁ ih₂ => exact seval_seq ih₁ (fun h v hv => ih₂ v h hv)
  | letE _ _ ih₁ ih₂ => exact seval_let ih₁ (fun h v hv => ih₂ v h hv)
  | ite _ ih => exact seval_if ih
  | appLeft _ _ _ ih₁ ih₂ => exact seval_app_left ih₁ ih₂
  | add hp => exact seval_primitive .add (fun _ _ pr => by cases pr; exact hp)
  | sub hp => exact seval_primitive .sub (fun _ _ pr => by cases pr; exact hp)
  | mul hp => exact seval_primitive .mul (fun _ _ pr => by cases pr; exact hp)
  | lt hp => exact seval_primitive .lt (fun _ _ pr => by cases pr; exact hp)
  | le hp => exact seval_primitive .le (fun _ _ pr => by cases pr; exact hp)
  | gt hp => exact seval_primitive .gt (fun _ _ pr => by cases pr; exact hp)
  | eqLoc hp => exact seval_primitive .eqLoc (fun _ _ pr => by cases pr; exact hp)
  | neLoc hp => exact seval_primitive .neLoc (fun _ _ pr => by cases pr; exact hp)
  | div nz hp => exact seval_primitive (.div nz) (fun _ _ pr => by cases pr; exact hp)
  | ptrAdd lo hp => exact seval_primitive (.ptrAdd lo) (fun _ _ pr => by cases pr; exact hp)
  | rand hn hp =>
    exact seval_primitive (.rand (x := 0) (by decide) hn)
      (fun _ _ pr => by cases pr with | rand lo hi => exact hp _ lo hi)
  | @alloc s v Q hp =>
    obtain ⟨n, bound⟩ := s.bounded
    exact seval_primitive (.alloc (v := v) (bound n (Nat.le_refl _)))
      (fun _ _ pr => by cases pr with | alloc fresh => exact hp _ fresh)
  | get read hp =>
    refine seval_primitive (.get read) ?_
    intro _ _ pr
    cases pr with
    | get read' => rw [read] at read'; cases read'; exact hp
  | set read hp => exact seval_primitive (.set read) (fun _ _ pr => by cases pr; exact hp)
  | free read hp => exact seval_primitive (.free read) (fun _ _ pr => by cases pr; exact hp)
  | @allocBlock s n Q hn hp =>
    obtain ⟨p, nz, d⟩ := fresh_cells s (List.replicate n.toNat .uninit)
    refine seval_primitive (.allocBlock hn nz d) ?_
    intro _ _ pr
    cases pr with
    | allocBlock _ nz' d' => exact hp _ nz' d'
  | @deleteBlock s p xs Q d hp =>
    apply seval_primitive (PrimitiveStep.deleteBlock d)
    intro k w pr
    generalize he : (cells p (.int xs.length :: xs)).union s = whole at pr
    cases pr with
    | deleteBlock d' =>
      have eq := delete_result_unique he d d'
      exact eq ▸ hp

/-!
이 결과들을 종합하면 관계 `Step`으로 정의한 작은걸음 의미론에 대해 분리 논리가 건전하다는 결론을 얻는다.
-/

theorem soundness_small_step {t H Q} (ht : triple t H Q) {s} (hp : H s) :
    Terminates s t ∧ safe s t ∧ correct s t Q := seval_sound (seval_of_eval (ht s hp))

/-!
### 작은걸음에 기반한 트리플

작은걸음 의미론에서 출발해 분리 논리를 구성하는 두 번째 방법은 옴니 큰걸음 판단 `Eval`을 도입하지 않고 `SEval`로
트리플을 직접 정의하는 것이다. `SEval`로 구성한 트리플을 `striple`로 나타내자.
-/

def striple (t : Term) (H : HProp Val) (Q : Post) := ∀ s, H s → SEval s t Q

/-!
먼저 새로 정의한 트리플의 건전성을 확인한다. 이 성질은 앞 절의 보조정리 `seval_sound`에서 사실상 이미 증명했다.
-/

theorem striple_sound {t H Q} (h : striple t H Q) (s : State) (pre : H s) :
    Terminates s t ∧ safe s t ∧ correct s t Q := seval_sound (h s pre)

/-!
다음으로 `striple`의 추론 규칙을 증명한다. 귀결 규칙과 프레임 규칙부터 시작하자. 이를 위해서는 `SEval`에 대해 귀결
성질과 프레임 성질을 직접 증명해야 한다. 이 증명들은 `Eval`에 대한 증명과 방식이 다르다.

`SEval`의 귀결 규칙은 귀납법으로 증명한다.
-/

theorem seval_conseq {s t Q} (e : SEval s t Q) {Q' : Post}
    (inc : qimpl Q Q') : SEval s t Q' := by
  induction e with
  | val hp => exact .val (inc _ _ hp)
  | step red _ ih => exact .step red (fun h u st => ih h u st inc)

/-!
여기서 트리플의 귀결 규칙이 곧바로 따라온다.
-/

theorem striple_conseq {t P' Q' P Q} (ht : striple t P' Q') (pre : himpl P P')
    (post : qimpl Q' Q) : striple t P Q := fun s hs => seval_conseq (ht s (pre s hs)) post

/-!
`SEval`의 프레임 성질도 귀납법으로 증명하지만 과정은 좀 더 복잡하다. 서로소인 힙 `b`를 덧붙여도 축약 가능성이
보존되어야 하고, 확장된 구성의 모든 걸음은 `b`를 건드리지 않는 원래 구성의 걸음에서 나와야 한다. 술어
`FrameStep s t b`가 이 두 사실을 기술하며, `step_frame_step`은 한 걸음 진행할 수 있는 모든 구성에 대해 이를
증명한다.

기본 연산에서는 `eval_with_frame`을 다시 사용해 수고를 던다. 보조정리 `primitive_eval_graph`가 연산의 가능한 결과를
옴니 큰걸음 판단으로 기술하고, 거기에 `Eval`의 프레임 성질을 적용한다. `Eval`을 전혀 쓰지 않는 전개라면 여기서 각
연산을 하나씩 다루어야 한다.
-/

private theorem primitive_eval_graph {s t h v} (pr : PrimitiveStep s t h v) :
    Eval s t (fun w k => PrimitiveStep s t k w) := by
  cases pr with
  | add => exact .add .add
  | sub => exact .sub .sub
  | mul => exact .mul .mul
  | lt => exact .lt .lt
  | le => exact .le .le
  | gt => exact .gt .gt
  | eqLoc => exact .eqLoc .eqLoc
  | neLoc => exact .neLoc .neLoc
  | div nz => exact .div nz (.div nz)
  | rand lo hi => exact .rand (by omega) (fun _ low high => .rand low high)
  | alloc _ => exact .alloc (fun _ hf => .alloc hf)
  | get read => exact .get read (.get read)
  | set read => exact .set read (.set read)
  | free read => exact .free read (.free read)
  | ptrAdd hl => exact .ptrAdd hl (.ptrAdd hl)
  | allocBlock hn _ _ => exact .allocBlock hn (fun _ nz d => .allocBlock hn nz d)
  | deleteBlock d => exact .deleteBlock d (.deleteBlock d)

private def FrameStep (s : State) (t : Term) (b : State) : Prop :=
  reducible (s.union b) t ∧ ∀ k u, Step (s.union b) t k u →
    ∃ h, h.disjoint b ∧ k = h.union b ∧ Step s t h u

private theorem primitive_frame_step {s t h v} (pr : PrimitiveStep s t h v) {b} (d : s.disjoint b) :
    FrameStep s t b := by
  have e := seval_of_eval (eval_with_frame (primitive_eval_graph pr) b d)
  cases e with
  | val _ => cases pr
  | step can allNext =>
    refine ⟨can, ?_⟩
    intro k u st
    obtain ⟨w, rfl, _⟩ := primitive_step_only pr st
    obtain ⟨h', small, dh, eq⟩ := seval_val_inv (allNext k _ st)
    exact ⟨h', dh, eq, .prim small⟩

private theorem step_frame_step {s t h u} (small : Step s t h u) {b} (d : s.disjoint b) :
    FrameStep s t b := by
  induction small with
  | prim pr => exact primitive_frame_step pr d
  | seqCtx head ih =>
    obtain ⟨⟨_, _, next⟩, pull⟩ := ih
    refine ⟨⟨_, _, .seqCtx next⟩, ?_⟩
    intro _ _ st
    cases st with
    | seqCtx inner =>
      obtain ⟨h, dh, eq, small⟩ := pull _ _ inner
      exact ⟨h, dh, eq, .seqCtx small⟩
    | seq => exact False.elim (reducible_val_inv _ _ ⟨_, _, head⟩)
    | prim pr => generalize Heap.union _ _ = whole at pr; cases pr
  | letCtx head ih =>
    obtain ⟨⟨_, _, next⟩, pull⟩ := ih
    refine ⟨⟨_, _, .letCtx next⟩, ?_⟩
    intro _ _ st
    cases st with
    | letCtx inner =>
      obtain ⟨h, dh, eq, small⟩ := pull _ _ inner
      exact ⟨h, dh, eq, .letCtx small⟩
    | letE => exact False.elim (reducible_val_inv _ _ ⟨_, _, head⟩)
    | prim pr => generalize Heap.union _ _ = whole at pr; cases pr
  | fn =>
    refine ⟨⟨_, _, .fn⟩, ?_⟩
    intro _ _ st
    cases st with
    | fn => exact ⟨_, d, rfl, .fn⟩
    | prim pr => generalize Heap.union _ _ = whole at pr; cases pr
  | fix =>
    refine ⟨⟨_, _, .fix⟩, ?_⟩
    intro _ _ st
    cases st with
    | fix => exact ⟨_, d, rfl, .fix⟩
    | prim pr => generalize Heap.union _ _ = whole at pr; cases pr
  | appFn =>
    refine ⟨⟨_, _, .appFn⟩, ?_⟩
    intro _ _ st
    cases st with
    | appFn => exact ⟨_, d, rfl, .appFn⟩
    | prim pr => generalize Heap.union _ _ = whole at pr; cases pr
    | appLeft inner => exact False.elim (reducible_val_inv _ _ ⟨_, _, inner⟩)
  | appFix =>
    refine ⟨⟨_, _, .appFix⟩, ?_⟩
    intro _ _ st
    cases st with
    | appFix => exact ⟨_, d, rfl, .appFix⟩
    | prim pr => generalize Heap.union _ _ = whole at pr; cases pr
    | appLeft inner => exact False.elim (reducible_val_inv _ _ ⟨_, _, inner⟩)
  | ite =>
    refine ⟨⟨_, _, .ite⟩, ?_⟩
    intro _ _ st
    cases st with
    | ite => exact ⟨_, d, rfl, .ite⟩
    | prim pr => generalize Heap.union _ _ = whole at pr; cases pr
  | seq =>
    refine ⟨⟨_, _, .seq⟩, ?_⟩
    intro _ _ st
    cases st with
    | seq => exact ⟨_, d, rfl, .seq⟩
    | prim pr => generalize Heap.union _ _ = whole at pr; cases pr
    | seqCtx inner => exact False.elim (reducible_val_inv _ _ ⟨_, _, inner⟩)
  | letE =>
    refine ⟨⟨_, _, .letE⟩, ?_⟩
    intro _ _ st
    cases st with
    | letE => exact ⟨_, d, rfl, .letE⟩
    | prim pr => generalize Heap.union _ _ = whole at pr; cases pr
    | letCtx inner => exact False.elim (reducible_val_inv _ _ ⟨_, _, inner⟩)
  | appLeft head ih =>
    obtain ⟨⟨_, _, next⟩, pull⟩ := ih
    refine ⟨⟨_, _, .appLeft next⟩, ?_⟩
    intro _ _ st
    cases st with
    | appLeft inner =>
      obtain ⟨h, dh, eq, small⟩ := pull _ _ inner
      exact ⟨h, dh, eq, .appLeft small⟩
    | appFn => exact False.elim (reducible_val_inv _ _ ⟨_, _, head⟩)
    | appFix => exact False.elim (reducible_val_inv _ _ ⟨_, _, head⟩)
    | prim pr => exact False.elim (primitive_head_stuck pr _ ⟨_, _, head⟩)

private theorem seval_with_frame {s t Q} (e : SEval s t Q) (b : State) (d : s.disjoint b) :
    SEval (s.union b) t (withFrame Q b) := by
  induction e with
  | val hp => exact .val (in_frame hp d)
  | step red _ ih =>
    obtain ⟨_, _, st⟩ := red
    obtain ⟨can, pull⟩ := step_frame_step st d
    refine .step can ?_
    intro k u next
    obtain ⟨h, dh, eq, small⟩ := pull k u next
    exact eq.symm ▸ ih h u small dh

theorem seval_frame {s t Q} (e : SEval s t Q) (b : State) (d : s.disjoint b) :
    SEval (s.union b) t (fun v => hstar (Q v) (fun h => h = b)) :=
  seval_conseq (seval_with_frame e b d) (fun _ _ ⟨h, hp, dh, eq⟩ => ⟨h, b, hp, rfl, dh, eq⟩)

/-!
그러면 `SEval`의 프레임 성질과 귀결 성질에서 `striple`의 프레임 규칙을 얻는다.
-/

theorem striple_frame {t P Q} (F : HProp Val) (ht : striple t P Q) :
    striple t (hstar P F) (fun v => hstar (Q v) F) := by
  rintro _ ⟨s, b, hp, fb, d, rfl⟩
  exact seval_conseq (seval_with_frame (ht s hp) b d)
    (fun _ _ ⟨h, hp', dh, eq⟩ => ⟨h, b, hp', fb, dh, eq⟩)

/-!
`striple`의 나머지 추론 규칙을 얻으려면 앞서 제시한 보조정리 `seval_let`처럼 `SEval`에 대한 큰걸음 방식의 평가 규칙을
증명해야 한다.

요컨대 옴니 큰걸음 판단 `Eval`을 정의하는 단계를 거치지 않고 작은걸음 기반 판단 `SEval`만으로 분리 논리를 직접
구성할 수 있다. 그래도 프레임 성질을 증명하고 `seval_let`과 같은 큰걸음 방식의 평가 규칙을 유도해야 하므로 증명에
드는 수고는 대부분 그대로다.
-/

/-!
### 준결정적 의미론을 위한 분리 논리 트리플

새 위치를 임의로 선택할 수 있는 할당 연산을 제외하면 모든 연산이 결정적인 언어를 생각해 보자. 이런 언어에서는
‘프레임 규칙을 정의에 내장하는’ 기법으로 표준 큰걸음 의미론에서 분리 논리 트리플을 정의할 수 있다. 표준 큰걸음
판단을 `beval`이라고 하자. `beval s t h v`는 상태 `s`에서 `t`를 평가하면 상태 `h`에서 값 `v`를 얻는다는 뜻이다. 아래
정의들은 `beval`을 `BigStep` 타입의 매개변수로 받으므로 특정한 의미론에 의존하지 않는다.

먼저 전체 정확성을 나타내는 호어 트리플을 `hoare beval t P Q`로 정의한다. 사전조건 `P`를 만족하는 상태 `s`에서
시작하면 항 `t`를 평가해 값 `v`와 상태 `h`를 얻고, 이 둘이 함께 사후조건 `Q`를 만족한다는 판단이다. 형식적으로 쓰면
다음과 같다.
-/

abbrev BigStep := State → Term → State → Val → Prop
def hoare (beval : BigStep) (t : Term) (H : HProp Val) (Q : Post) :=
  ∀ s, H s → ∃ h v, beval s t h v ∧ Q v h

/-!
이 정의는 _어떤_ 실행이 성공한다는 것만 보장한다. 그래서 이 기법은 준결정적 언어를 위한 것이다. 이 장의 판단 `Big`을
`beval`로 쓸 수는 있지만, `rand`가 있으므로 준결정적이지 않다. 따라서 난수를 뽑는 프로그램에 대해서는 `hoare Big`이
말해 주는 내용이 `triple`보다 약하다.

#### 연습문제: 별 2개, 표준, 특히 유용 (hoare_conseq)

`hoare` 판단에 익숙해지기 위해 호어 트리플의 귀결 규칙을 증명하라.
-/

theorem hoare_conseq {beval t P P' Q Q'} (pre : himpl P P') (body : hoare beval t P' Q')
    (post : qimpl Q' Q) : hoare beval t P Q := by
  intro s hs
  obtain ⟨h, v, step, hv⟩ := body s (pre s hs)
  exact ⟨h, v, step, post v h hv⟩

/-!
판단 `hoare beval t P Q`는 귀결 규칙을 만족하지만 일반적으로 프레임 성질은 만족하지 않는다. 반례를 찾아볼 수 있는가?

그래도 프레임 규칙을 정의 안에 넣으면 `hoare`를 바탕으로 트리플을 정의할 수 있다. 그 정의는 다음과 같다.
-/

def btriple (beval : BigStep) (t : Term) (P : HProp Val) (Q : Post) :=
  ∀ F, hoare beval t (hstar P F) (fun v => hstar (Q v) F)

/-!
이 정의는 그 자체로 프레임 규칙을 만족한다. 아래 증명에서 핵심이 되는 성질은 분리 논리곱 연산자의 결합법칙이다.

#### 연습문제: 별 3개, 표준, 특히 유용 (btriple_frame)

판단 `btriple beval t P Q`가 프레임 규칙을 만족함을 증명하라.
-/

theorem btriple_frame {beval t P Q} (ht : btriple beval t P Q) (F : HProp Val) :
    btriple beval t (hstar P F) (fun v => hstar (Q v) F) := by
  intro F'
  apply hoare_conseq (P' := hstar P (hstar F F')) (Q' := fun v => hstar (Q v) (hstar F F'))
  · rw [hstar_assoc]
    exact himpl_refl _
  · exact ht (hstar F F')
  · intro v
    change himpl (hstar (Q v) (hstar F F')) (hstar (hstar (Q v) F) F')
    rw [hstar_assoc]
    exact himpl_refl _

/-!
앞에서는 분리 논리곱 연산자를 사용해 `hoare` 위에 `btriple`을 정의했다. 이제 힙과 힙 합집합만으로 같은 성질을 직접
표현해 보자.

새 정의는 다음과 같다. `a`가 사전조건 `P`를 만족하고 `b`가 상태의 나머지 부분을 나타낸다고 하자. 그러면 `t`의 평가
결과는 값 `v`이고, 최종 상태는 `c`와 바뀌지 않은 `b`로 분해할 수 있으며, `v`와 `c`가 함께 사후조건 `Q`를 만족한다.
형식적으로 쓰면 다음과 같다.
-/

def btriple_lowlevel (beval : BigStep) (t : Term) (P : HProp Val) (Q : Post) :=
  ∀ a b : State, a.disjoint b → P a →
    ∃ c v, c.disjoint b ∧ beval (a.union b) t (c.union b) v ∧ Q v c

/-!
이렇게 정의한 트리플과 원래 정의가 동치임을 증명하자. 첫 방향에서는 덧붙이는 힙 술어로 힙 `b`만을 정확히 기술하는
술어를 고른다.
-/

theorem btriple_iff_btriple_lowlevel {beval t P Q} :
    btriple beval t P Q ↔ btriple_lowlevel beval t P Q := by
  constructor
  · intro ht a b dab pa
    obtain ⟨h, v, run, c, d, qc, rfl, disj, rfl⟩ :=
      ht (fun h => h = b) (a.union b) ⟨a, b, pa, rfl, dab, rfl⟩
    exact ⟨c, v, disj, run, qc⟩
  · rintro ht F _ ⟨a, b, pa, fb, dab, rfl⟩
    obtain ⟨c, v, disj, run, qc⟩ := ht a b dab pa
    exact ⟨c.union b, v, run, c, b, qc, fb, disj, rfl⟩

/-!
프레임 규칙을 내장한 트리플의 저수준 정의는 분리 논리의 일부 확장을 형식화할 때 편리하다.

마지막으로 표준 큰걸음 의미론에서 프레임 규칙을 정의에 내장한 트리플의 추론 규칙을 어떻게 유도하는지 살펴보자. let
바인딩의 큰걸음 평가 규칙을 예로 든다. `beval`이 매개변수이므로 이 규칙을 큰걸음 판단이 가질 수 있는 성질
`HasLetRule`로 기술한다. 보조정리 `beval_let`은 판단 `Big`에 이 성질이 있음을 확인한다.
-/

def HasLetRule (beval : BigStep) :=
  ∀ {s₁ s₂ s₃ v w x t₁ t₂}, beval s₁ t₁ s₂ v → beval s₂ (subst x v t₂) s₃ w →
    beval s₁ (.letE x t₁ t₂) s₃ w

theorem beval_let : HasLetRule Big := fun ht₁ ht₂ => Big.letE ht₁ ht₂

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (hoare_let)

호어 트리플에서 let 바인딩의 추론 규칙을 증명하라.
-/

theorem hoare_let {beval : BigStep} (rule : HasLetRule beval) {x t₁ t₂ P Q Q₁}
    (first : hoare beval t₁ P Q₁) (next : ∀ v, hoare beval (subst x v t₂) (Q₁ v) Q) :
    hoare beval (.letE x t₁ t₂) P Q := by
  intro s hs
  obtain ⟨h, v, run₁, hv⟩ := first s hs
  obtain ⟨k, w, run₂, hw⟩ := next v h hv
  exact ⟨k, w, rule run₁ run₂, hw⟩

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (btriple_let)

프레임 규칙을 정의에 내장한 분리 논리 트리플에서 let 바인딩의 추론 규칙을 증명하라.
-/

theorem btriple_let {beval : BigStep} (rule : HasLetRule beval) {x t₁ t₂ P Q Q₁}
    (first : btriple beval t₁ P Q₁) (next : ∀ v, btriple beval (subst x v t₂) (Q₁ v) Q) :
    btriple beval (.letE x t₁ t₂) P Q :=
  fun F => hoare_let rule (first F) (fun v => next v F)

/-!
### 역사적 배경

옴니 큰걸음 의미론을 이용해 분리 논리 트리플을 정의하는 방법은 [Charguéraud et al 2023]의 연구 성과다(`Bib` 장 참고).
옴니 큰걸음 의미론 자체는 [Schäfer et al 2016]에서 도입해 호어 논리에 적용했다. 이 장 끝부분의 ‘프레임 규칙을 정의에
내장하는’ 기법은 고차 프로그래밍 언어를 위한 최초의 분리 논리를 개발한 [Birkedal, Torp-Smith and Yang 2006]에서
도입했다. 이후 여러 분리 논리 형식화에서 이 기법을 성공적으로 사용했다.
-/

end SLF.Triples
