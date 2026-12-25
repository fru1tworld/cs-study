import SoftwareFoundation.«07_SECF».ch02_StaticIFC

/-!
# 암호 연산의 상수 시간과 추측 실행의 상수 시간

이 장에서는 먼저 간단한 타입 시스템으로 정적으로 강제할 수 있는 암호 연산의 상수 시간(CCT) 원칙을 소개한다. 이
원칙만으로는 Spectre([Kocher et al 2019], `ch05_Bib` 참고)와 같은 추측 실행 공격까지 막을 수 없다. 더 강력한 이
공격자 모델에서 CCT 프로그램을 보호하기 위해 _추측적 로드 강화_(SLH)라는 프로그램 변환을 추가로 적용한다. 원래의
전개에서는 SLH를 적용한 CCT 프로그램이 추측 실행 상수 시간 보안을 만족함을 증명한다.

_이 파일에서 형식화하는 범위._ 암호 연산의 상수 시간을 다루는 부분은 의미론, 타입 시스템, 타입 검사기, 보안 정리까지
모두 Lean으로 옮겼다. 추측 실행을 다루는 부분에서는 구체적인 재현 예제와 실행 모델 자체가 담긴 구간을 의도적으로
생략했으며, 생략한 자리마다 표시를 남겼다. 그 모델이 없어도 되는 `sel_slh` 변환, 이상적 의미론, 이상적 의미론의 보안
증명은 Lean 코드로 제시한다. 강화된 프로그램을 생략된 모델에서 실행할 때의 정리는 글로만 서술하고, 해당 위치에서 그
사실을 밝힌다.

## 암호 연산의 상수 시간

암호 연산의 상수 시간(CCT)은 타이밍 부채널 공격에 대응하는 소프트웨어 기법이다. 암호 키 유출 방지 등을 목적으로 실제
암호 구현에 널리 쓰인다([Barthe et al 2019], `ch05_Bib` 참고).

CCT 원칙에서는 프로그램의 각 입력이 공개인지 비밀인지 지정해야 한다. 그 취지는 명령어 캐시와 데이터 캐시가 있는
프로세서에서도 프로그램의 실행 시간이 비밀 입력에 따라 달라지지 않게 하는 것이다.

다만 여기서는 실행 시간이나 캐시를 직접 모델링하지 않는다. 그 이유는 다음과 같다.

  - 정확하게 모델링하기가 매우 어렵다.
  - 특정 컴파일러(Clang/LLVM 20.1.6)와 하드웨어 마이크로아키텍처(Intel Core i7-8650U)의 저수준 세부 사항이
    지나치게 많이 들어간다.

대신 CCT는 다음 정보가 노출된다고 가정하는 _더 추상적인 누출 모델_을 사용한다.

  - _프로그램이 어떤 분기를 택했는지 모두 노출된다._
    - 어느 경로를 택하느냐에 따라 실행 시간이 크게 달라질 수 있기 때문이다.
    - 이 가정은 `ch02_StaticIFC`에서 다룬 제어 흐름(CF) 보안 모델과 정확히 같다.
  - _프로그램이 접근한 메모리 주소가 모두 노출된다._
    - 데이터 캐시 적중과 실패 사이의 지연 시간 차이도 타이밍 공격에 이용될 수 있기 때문이다.
  - _실행 시간이 가변적인 연산에서는 실행 시간에 영향을 주는 피연산자가 노출된다._
    - 연습문제에서는 두 피연산자가 모두 노출되는 나눗셈 연산을 추가한다.

이 누출 모델에서 보안을 보장하기 위해 CCT 프로그래밍 원칙은 다음을 요구한다.

  - _프로그램의 제어 흐름은 비밀에 의존하지 않아야 한다._
    - 이는 서로 다른 실행 경로에서 걸리는 시간이 비밀값에 직접 의존하는 상황을 막는다.
      `if Wsecret then ... slow computation ... else skip`
  - _접근하는 메모리 주소는 비밀에 의존하지 않아야 한다._
    - 비밀값에 따라 정해진 주소가 데이터 캐시에 흔적을 남기는 일을 막으려는 것이다. `Vsecret <- AP[Wsecret]`
  - _실행 시간이 가변적인 연산에서 노출되는 피연산자는 비밀에 의존하지 않아야 한다._
    - 예를 들어 나눗셈을 통해 비밀에 관한 정보가 노출되는 것을 막는다. `Usecret := div Vsecret Wsecret`

비밀에 의존하는 메모리 접근을 모델링하기 위해 Imp에 배열을 추가해 언어를 좀 더 현실적으로 만든다.

기존 Imp에서 변수 접근은 위치가 고정된 메모리 연산에 대응하므로 접근 주소가 비밀에 따라 달라질 수 없다. 따라서 CF
타입 검사를 통과하는 모든 Imp 프로그램은 자연히 CCT도 만족한다. 반면 배열 인덱스는 실행 중에 계산하므로 접근 주소가
비밀값에 의존할 수 있다. 배열이 있는 Imp에서는 CCT를 별도로 검토해야 하는 이유다.

앞에서 이미 분기가 없어 CF 기준으로는 안전하지만 비밀 정보에 따라 메모리에 접근해서 CCT를 위반하는 간단한 프로그램
`Vsecret <- AP[Wsecret]`을 보았다.

### 상수 시간 조건식 추가와 식 구조 정리

먼저 상수 시간에 실행되는 조건식 `b ? e1 : e2`를 추가한다. 예를 들어 상수 시간 조건부 이동 명령어로 컴파일하면 이런
연산을 구현할 수 있다. 연습문제에서는 이 조건식을 사용해 일부 CCT 위반을 고친다. 장의 후반부에서 다룰 SLH 방어
기법에도 같은 조건식이 쓰인다.

이 조건식을 Imp의 산술식에 추가하면 산술식이 불리언 식에 의존하게 된다. 그런데 불리언 식은 이미 산술식에 의존하고
있다.

산술식과 불리언 식을 상호 귀납적으로 정의하는 일을 피하기 위해 불리언 식을 별도 문법에서 없애고 산술식으로 표현한다.
C와 비슷하게 자연수 0은 거짓으로, 0이 아닌 수는 모두 참으로 해석한다.

Imp에 있던 중복을 줄이기 위해 이항 연산자의 의미도 아래의 열거형 `BinOp`을 중심으로 다시 정의한다.
-/

namespace SoftwareFoundation.SECF.SpecCT

inductive BinOp where
  | plus | minus | mult | eq | le | conj | impl

/-!
`BinOp` 연산자의 의미는 `Nat` 위에서 직접 정의한다. 이때 0 이외의 자연수는 어느 것이나 참을 나타낼 수 있다는 점에
유의한다.
-/

def not_zero (n : Nat) : Bool := n != 0
def bool_to_nat (b : Bool) : Nat := if b then 1 else 0

def eval_binop (o : BinOp) (a b : Nat) : Nat :=
  match o with
  | .plus => a + b
  | .minus => a - b
  | .mult => a * b
  | .eq => bool_to_nat (a == b)
  | .le => bool_to_nat (decide (a ≤ b))
  | .conj => bool_to_nat (not_zero a && not_zero b)
  | .impl => bool_to_nat (!(not_zero a) || not_zero b)

/-!
식의 구문에서 `bin`은 구조를 정리한 결과이고, `ctIf`는 새로 추가한 상수 시간 조건식이다.
-/

inductive Exp where
  | num (n : Nat)
  | var (x : String)
  | bin (op : BinOp) (a b : Exp)
  | ctIf (b t f : Exp)

/-!
상수 시간 조건식에서 중요한 점은 이 구문이 식이라는 것이다. 따라서 이 조건식 자체는 관찰값을 남기지 않는다.

기존의 모든 산술·불리언 연산을 이 표현으로 정의한다. 모두 `abbrev`이므로 Lean이 필요할 때 자유롭게 펼치며, 점 표기법
덕분에 식을 `.lt (.var "X") (.num 3)`처럼 쓸 수 있다.
-/

namespace Exp

abbrev plus := bin .plus
abbrev minus := bin .minus
abbrev mult := bin .mult
abbrev yes := num 1
abbrev no := num 0
abbrev and := bin .conj
abbrev impl := bin .impl
abbrev not (b : Exp) := impl b no
abbrev or (a b : Exp) := impl (not a) b
abbrev eq := bin .eq
abbrev ne (a b : Exp) := not (eq a b)
abbrev le := bin .le
abbrev gt (a b : Exp) := not (le a b)
abbrev lt (a b : Exp) := gt b a

end Exp

/-!
코드에서는 생성자로 구문 트리를 만든다. 설명에서는 Imp의 익숙한 표기를 그대로 쓰고, `.ctIf be e1 e2`는 새 표기
`be ? e1 : e2`로 쓴다. 변수와 배열의 이름은 문자열이다. 변수로는 `"U"`, `"V"`, `"W"`, `"X"`, `"Y"`, `"Z"`를, 배열로는
`"AP"`와 `"AS"`를 사용한다.

평가할 때 변수는 상태에서 찾고, `ctIf`에서는 두 값 중 하나를 고른다.
-/

def eval (s : State) : Exp → Nat
  | .num n => n
  | .var x => s x
  | .bin o a b => eval_binop o (eval s a) (eval s b)
  | .ctIf b t f => if not_zero (eval s b) then eval s t else eval s f

example : eval (fun _ => 5) (.ctIf (.lt (.var "X") (.num 3)) (.num 10) (.num 20)) = 20 := rfl

/-!
수를 불리언으로 읽는 방식을 풀어 쓴 간단한 보조정리 두 개를 둔다.
-/

theorem not_zero_eval_S {b : Exp} {n : Nat} {s : State} (h : eval s b = n + 1) :
    not_zero (eval s b) = true := by
  rw [h]
  rfl

theorem not_zero_eval_O {b : Exp} {s : State} (h : eval s b = 0) :
    not_zero (eval s b) = false := by
  rw [h]
  rfl

/-!
### 배열 추가

이제 다시 명령으로 돌아가 배열 읽기와 쓰기를 추가하자. 설명에서는 `.load x a i`를 `x <- a[i]`로, `.store a i e`를
`a[i] <- e`로 쓴다.
-/

inductive Com where
  | skip
  | assign (x : String) (e : Exp)
  | seq (a b : Com)
  | branch (b : Exp) (t f : Com)
  | loop (b : Exp) (body : Com)
  | load (x a : String) (i : Exp)
  | store (a : String) (i e : Exp)

/-!
_상태_는 변수마다 수를 대응시키고(타입 `State`는 `ch01_Noninterference`에 있다), _메모리_는 배열마다 수의 리스트를
대응시킨다.
-/

abbrev Mem := String → List Nat

/-!
배열을 읽을 때는 `Option`을 반환하는 표준 조회 연산 `xs[i]?`를 쓰고, `.getD 0`으로 수를 꺼낸다. `0`은 인덱스가 범위를
벗어났을 때의 기본값이다. 여기서 정의할 의미론은 그런 접근을 미리 검사해 차단하므로 실제로는 이 기본값이 쓰이지 않는다.
-/

example : [10, 20, 30][1]?.getD 0 = 20 := rfl
example : [10, 20, 30][7]?.getD 0 = 0 := rfl

/-!
아래에서 배열 쓰기의 의미를 정의할 때 사용할 배열 갱신 연산도 정의한다. 인덱스가 범위를 벗어나면 리스트는 그대로다.
-/

def upd : Nat → List Nat → Nat → List Nat
  | _, [], _ => []
  | 0, _ :: xs, v => v :: xs
  | n + 1, x :: xs, v => x :: upd n xs v

example : upd 1 [10, 20, 30] 99 = [10, 99, 30] := rfl
example : upd 7 [10, 20, 30] 99 = [10, 20, 30] := rfl

/-!
아래 규칙에서는 조회를 `xs.[i]`로, 갱신을 `xs.[i <- n]`으로 쓴다.

상태와 메모리는 모두 이름을 받는 함수이므로 갱신 함수 하나를 함께 쓴다. 설명에서 `x !-> v; s`는 `update s x v`를
뜻한다.
-/

def update (s : String → α) (x : String) (v : α) : String → α :=
  fun y => if y = x then v else s y

/-!
다음은 갱신에 관한 익숙한 성질로, 이후 증명에서 사용한다.
-/

theorem update_eq (s : String → α) (x : String) (v : α) : update s x v x = v := by
  simp [update]

theorem update_neq (s : String → α) {x y : String} (v : α) (h : y ≠ x) :
    update s x v y = s y := by simp [update, h]

theorem update_same (s : String → α) (x : String) : update s x (s x) = s := by
  funext y; by_cases h : y = x <;> simp [update, h]

theorem update_shadow (s : String → α) (x : String) (v w : α) :
    update (update s x v) x w = update s x w := by
  funext y; by_cases h : y = x <;> simp [update, h]

theorem update_permute (s : String → α) {x y : String} (v w : α) (h : x ≠ y) :
    update (update s x v) y w = update (update s y w) x v := by
  funext z
  by_cases hx : z = x
  · subst hx; simp [update, h]
  · simp [update, hx]

/-!
### 관찰값을 기록하는 의미론

CF 보안 모델에서 관찰할 수 있었던 불리언 분기에 더해, CCT 보안 모델에서는 배열을 읽거나 쓸 때 어느 배열의 몇 번째
원소에 접근하는지도 관찰할 수 있다.
-/

inductive Observation where
  | branch (taken : Bool)
  | load (a : String) (i : Nat)
  | store (a : String) (i : Nat)
  deriving DecidableEq, Repr

/-!
변수는 접근이 관찰되지 않는 기계 레지스터처럼, 배열은 어느 배열의 어느 인덱스에 접근했는지가 관찰되는 메모리처럼
동작한다고 생각하면 된다.

이러한 관찰값을 기록하는 실행 의미론을 정의한다.

```
<(s, m)> =[ c ]=> <(s', m', os)>
```

이 표기는 `CTEval c s m s' m' os`를 뜻한다. 상태 `s`와 메모리 `m`에서 `c`를 실행하면 상태 `s'`와 메모리 `m'`에서 끝나고
관찰값의 리스트 `os`가 생긴다.

```
          ---------------------------------  (skip)
          <(s, m)> =[ skip ]=> <(s, m, [])>

                  eval s e = n
  --------------------------------------------  (assign)
  <(s, m)> =[ x := e ]=> <(x !-> n; s, m, [])>

        <(s, m)> =[ c1 ]=> <(s', m', os1)>
        <(s', m')> =[ c2 ]=> <(s'', m'', os2)>
  -------------------------------------------------  (seq)
  <(s, m)>  =[ c1 ; c2 ]=> <(s'', m'', os1 ++ os2)>

    <(s, m)> =[ if not_zero (eval s be) then c1 else c2 ]=> <(s', m', os1)>
  -----------------------------------------------------------------------------  (branch)
   <(s, m)> =[ if be then c1 else c2 end ]=>
     <(s', m', branch (not_zero (eval s be)) :: os1)>

  <(s, m)> =[ if be then (c; while be do c end) else skip end ]=> <(s', m', os)>
  ------------------------------------------------------------------------------  (loop)
    <(s, m)> =[ while be do c end ]=> <(s', m', os)>

      eval s ie = i       i < (m a).length
     ---------------------------------------  (load)
     <(s, m)> =[ x <- a[ie] ]=>
       <(x !-> (m a).[i]; s, m, [load a i])>

  eval s e = n     eval s ie = i     i < (m a).length
  ---------------------------------------------------  (store)
     <(s, m)> =[ a[ie] <- e ]=>
       <(s, a !-> (m a).[i <- n]; m, [store a i])>
```

이 파일에서 증명을 단순화하기 위해 의미론을 두 가지 방식으로 구성한다.

  - 전제에서 Lean의 `if ... then ... else`를 사용한다. 덕분에 Imp에서 둘로 나뉘었던 조건문의 평가 규칙을 하나로 쓸
    수 있다.
  - `while be do c end`를 한 단계 펼친 코드 `if be then (c; while be do c end) else skip end`로 평가한다. 이렇게
    하면 Imp에서 둘로 나뉘었던 반복문 규칙도 하나가 된다.
-/

inductive CTEval : Com → State → Mem → State → Mem → List Observation → Prop where
  | skip : CTEval .skip s m s m []
  | assign : CTEval (.assign x e) s m (update s x (eval s e)) m []
  | seq : CTEval a s m t n os → CTEval b t n u p ps → CTEval (.seq a b) s m u p (os ++ ps)
  | branch : CTEval (if not_zero (eval s b) then c else d) s m t n os →
      CTEval (.branch b c d) s m t n (.branch (not_zero (eval s b)) :: os)
  | loop : CTEval (.branch b (.seq c (.loop b c)) .skip) s m t n os →
      CTEval (.loop b c) s m t n os
  | load {m : Mem} {s : State} {a x : String} {e : Exp} : (i : Nat) → eval s e = i → i < (m a).length →
      CTEval (.load x a e) s m (update s x ((m a)[i]?.getD 0)) m [.load a i]
  | store {m : Mem} {s : State} {a : String} {ie e : Exp} : (i : Nat) → eval s ie = i → i < (m a).length →
      CTEval (.store a ie e) s m s (update m a (upd i (m a) (eval s e))) [.store a i]

/-!
### 상수 시간 보안의 정의

CCT 보안을 정의하기 위해 `ch01_Noninterference`의 라벨을 다시 사용한다. `Label`은 `.low` 아니면 `.high`다. `.low`는
_공개_ 데이터를, `.high`는 _비밀_ 데이터를 나타내며 `LabelMap`은 이름마다 라벨을 붙인다. `pub_equiv L s t`는 `L`이
공개로 분류한 모든 이름에서 `s`와 `t`의 값이 같다는 관계다. 공역이 어떤 타입이든 쓸 수 있게 정의했으므로 상태와 메모리
모두에 적용할 수 있다. 보조정리 `pub_equiv_refl`, `pub_equiv_sym`, `pub_equiv_trans`도 마찬가지다.

`Label`은 별도의 귀납적 타입이고 동등성을 판정할 수 있으므로 `l₁ == l₂`로 두 라벨을 비교해 `Bool`을 얻는다. 다음 비공개
보조정리는 이런 검사를 등식으로 바꾼다.
-/

private theorem label_is_public (l : Label) : (l == Label.low) = true ↔ l = .low := by
  cases l <;> decide

/-!
여기에 더해 임의 타입의 값에 대해 갱신과 `pub_equiv`의 관계를 알아야 한다. 양쪽에서 같은 이름을 갱신할 때, 그 이름이
공개일 때마다 두 값이 같다면 공개 동치가 유지된다. 특히 두 경우에 이름을 붙여 둔다. 비밀 이름에는 서로 다른 값을 넣어도
되고, 같은 값이라면 어느 이름에 넣어도 된다.
-/

private theorem update_public_agreement {L : LabelMap} {s t : String → α} {x : String} {u v : α}
    (heq : pub_equiv L s t) (huv : L x = .low → u = v) : pub_equiv L (update s x u) (update t x v) := by
  intro y hy
  by_cases hx : y = x
  · subst y
    simpa [update] using huv hy
  · simpa [update, hx] using heq y hy

theorem pub_equiv_update_secret {L : LabelMap} {s t : String → α} {x : String} {u v : α}
    (heq : pub_equiv L s t) (hx : L x = .high) : pub_equiv L (update s x u) (update t x v) :=
  update_public_agreement heq (by intro h; simp_all)

theorem pub_equiv_update_public {L : LabelMap} {s t : String → α} {x : String} {u v : α}
    (heq : pub_equiv L s t) (h : u = v) : pub_equiv L (update s x u) (update t x v) :=
  update_public_agreement heq (fun _ => h)

/-!
프로그램이 CCT 보안을 만족하려면 공격자가 실행 중에 관찰하는 내용이 비밀값에 의존하지 않아야 한다. 이를 CF 보안과
비슷하게 형식화한다. 두 초기 상태에서 `L`이 공개로 분류한 변수의 값이 모두 같고 두 초기 메모리에서 `LA`가 공개로 분류한
배열의 내용이 모두 같다면, 두 실행이 만들어 내는 관찰값도 순서까지 정확히 일치해야 한다.
-/

def cct_secure (L LA : LabelMap) (c : Com) :=
  ∀ s t m n s' t' m' n' os ps, pub_equiv L s t → pub_equiv LA m n →
    CTEval c s m s' m' os → CTEval c t n t' n' ps → os = ps

/-!
### CF 보안은 만족하지만 CCT 보안은 위반하는 프로그램

`W`와 `V`를 비밀 변수라고 하자. 다음 프로그램은 분기를 전혀 하지 않으므로 CF 보안을 자명하게 만족한다. 그러나 CCT
보안은 만족하지 않는다.
-/

/-- `V <- AP[W]` -/
def cct_insecure_load : Com := .load "V" "AP" (.var "W")

/-!
이를 증명하기에 앞서 이 장에서 예제를 다룰 때 사용할 변수 라벨 맵과 배열 라벨 맵을 정의한다. `X`, `Y`, `Z`, `AP`는
공개이고 나머지는 모두 비밀이다.
-/

def LXYZpub : LabelMap := fun x => if x = "X" ∨ x = "Y" ∨ x = "Z" then .low else .high

def LAPpub : LabelMap := fun a => if a = "AP" then .low else .high

/-!
그다음 앞의 장들에서 본 것과 비슷한 보조정리를 몇 개 준비한다.
-/

theorem LXYZpub_public_iff (x : String) :
    LXYZpub x = .low ↔ x = "X" ∨ x = "Y" ∨ x = "Z" := by
  unfold LXYZpub
  split <;> simp_all

theorem LAPpub_public_iff (a : String) : LAPpub a = .low ↔ a = "AP" := by
  unfold LAPpub
  split <;> simp_all

/-!
이제 `W`의 값이 달라지면 `load` 관찰값도 달라짐을 이용해 `cct_insecure_load`가 의미론적으로 CCT를 위반함을 증명할 수
있다.
-/

theorem cct_insecure_load_is_not_cct_secure :
    ¬ cct_secure LXYZpub LAPpub cct_insecure_load := by
  intro h
  let s : State := fun _ => 0
  let m : Mem := update (fun _ => []) "AP" [1, 2, 3]
  have contra : [Observation.load "AP" 1] = [Observation.load "AP" 2] := by
    apply h (update s "W" 1) (update s "W" 2) m m
    · -- 공개 변수의 값이 일치한다
      exact pub_equiv_update_secret (pub_equiv_refl _ s) (by decide)
    · -- 공개 배열의 내용이 일치한다
      exact pub_equiv_refl _ m
    · exact .load 1 rfl (by decide)
    · exact .load 2 rfl (by decide)
  simp at contra

/-!
#### 연습문제: 별 2개, 표준 (cct_insecure_store_is_not_cct_secure)

다음 프로그램이 비밀 배열에 값을 쓰는데도 CCT 보안을 만족하지 않는다는 것을 보여라.
-/

/-- `AS[W] <- 42` -/
def cct_insecure_store : Com := .store "AS" (.var "W") (.num 42)

theorem cct_insecure_store_is_not_cct_secure :
    ¬ cct_secure LXYZpub LAPpub cct_insecure_store := by sorry

/-!
### 암호 연산의 상수 시간 프로그래밍을 위한 타입 시스템

CCT 타입 시스템은 상수 시간 조건식을 구성하는 세 식의 라벨을 합쳐 결과에 붙일 라벨을 정한다.

```
  L |- be ∈ l   L |- e1 ∈ l1    L |- e2 ∈ l2
  -------------------------------------------  (ctIf)
      L |- be ? e1 : e2 ∈ join l (join l1 l2)
```

다른 식의 규칙은 표준적이다. 앞서 식의 구조를 정리한 덕분에 필요한 규칙 수도 크게 줄었다.

```
        -------------  (num)
        L |- n ∈ .low

        -------------  (var)
        L |- X ∈ L X

    L |- e1 ∈ l1      L |- e2 ∈ l2
  ----------------------------------  (bin)
    L |- (e1 `op` e2) ∈ join l1 l2
```

함수 `join`과 `can_flow`, 그리고 `join_public_iff`, `can_flow_true_iff`, `can_flow_public` 같은 보조정리는
`ch02_StaticIFC`에서 가져온다. 식에 라벨을 붙이는 판단 `L |- e ∈ l`을 형식적으로 쓰면 다음 관계 `ExpHasLabel L e l`이
된다.
-/

inductive ExpHasLabel (L : LabelMap) : Exp → Label → Prop where
  | num : ExpHasLabel L (.num n) .low
  | var : ExpHasLabel L (.var x) (L x)
  | bin : ExpHasLabel L a l → ExpHasLabel L b k → ExpHasLabel L (.bin o a b) (join l k)
  | ctIf : ExpHasLabel L b i → ExpHasLabel L t j → ExpHasLabel L f k →
      ExpHasLabel L (.ctIf b t f) (join i (join j k))

/-!
식의 라벨은 계산할 수도 있다. 이 함수는 아래 타입 검사기의 핵심이 된다. 또한 관계와 일치하므로 증명에도 쓸모가 있다.
-/

def label_of_exp (L : LabelMap) : Exp → Label
  | .num _ => .low
  | .var x => L x
  | .bin _ a b => join (label_of_exp L a) (label_of_exp L b)
  | .ctIf b t f => join (label_of_exp L b) (join (label_of_exp L t) (label_of_exp L f))

theorem label_of_exp_sound (L : LabelMap) (e : Exp) : ExpHasLabel L e (label_of_exp L e) := by
  induction e with
  | num => exact .num
  | var => exact .var
  | bin _ _ _ ha hb => exact .bin ha hb
  | ctIf _ _ _ hb ht hf => exact .ctIf hb ht hf

theorem label_of_exp_unique {L : LabelMap} {e : Exp} {l : Label} (h : ExpHasLabel L e l) :
    l = label_of_exp L e := by
  induction h <;> simp_all [label_of_exp]

/-!
식의 구조를 정리했으므로 이제 식에 관한 비간섭성 정리는 하나면 된다. 관계를 계산한 라벨로 바꾼 뒤 식에 대해 귀납한다.
-/

theorem noninterferent_exp {L : LabelMap} {s t : State} (heq : pub_equiv L s t)
    (e : Exp) (h : ExpHasLabel L e .low) : eval s e = eval t e := by
  have hl : label_of_exp L e = .low := (label_of_exp_unique h).symm
  clear h
  induction e with
  | num => rfl
  | var x => exact heq x hl
  | bin o a b ha hb =>
      obtain ⟨hla, hlb⟩ := (join_public_iff _ _).mp hl
      simp only [eval, ha hla, hb hlb]
  | ctIf b a c hb ha hc =>
      obtain ⟨hlb, hlac⟩ := (join_public_iff _ _).mp hl
      obtain ⟨hla, hlc⟩ := (join_public_iff _ _).mp hlac
      simp only [eval, hb hlb, ha hla, hc hlc]

/-!
명령에 대한 규칙은 `ch02_StaticIFC`의 `CFWellTyped`와 같다. 배열을 위해 새로 도입한 `load`와 `store`만 추가된다.
대입에서는 값이 대상의 라벨로 흐를 수 있어야 한다. 분기 결과와 접근 위치는 관찰할 수 있으므로 조건식과 인덱스는 공개여야
한다.

```
                   ------------------  (skip)
                   L ;; LA |-ct- skip

        L |- e ∈ l    can_flow l (L X) = true
        -------------------------------------  (assign)
                 L ;; LA |-ct- X := e

          L ;; LA |-ct- c1    L ;; LA |-ct- c2
          ------------------------------------  (seq)
                 L ;; LA |-ct- c1;c2

  L |- be ∈ .low    L ;; LA |-ct- c1    L ;; LA |-ct- c2
  ------------------------------------------------------  (branch)
         L ;; LA |-ct- if be then c1 else c2 end

           L |- be ∈ .low    L ;; LA |-ct- c
           ---------------------------------  (loop)
             L ;; LA |-ct- while be do c end

      L |- i ∈ .low   can_flow (LA a) (L x) = true
      --------------------------------------------  (load)
               L ;; LA |-ct- x <- a[i]

  L |- i ∈ .low   L |- e ∈ l   can_flow l (LA a) = true
  -----------------------------------------------------  (store)
               L ;; LA |-ct- a[i] <- e
```
-/

/-- 변수 대입은 목적지 라벨로 값이 흐를 수 있어야 한다. 메모리의 접근 위치와
분기 결과는 관찰 가능하므로 인덱스와 조건식에는 공개 라벨을 요구한다. -/
inductive CCTWellTyped (L LA : LabelMap) : Com → Prop where
  | skip : CCTWellTyped L LA .skip
  | assign : ExpHasLabel L e l → can_flow l (L x) = true → CCTWellTyped L LA (.assign x e)
  | seq : CCTWellTyped L LA a → CCTWellTyped L LA b → CCTWellTyped L LA (.seq a b)
  | branch : ExpHasLabel L b .low → CCTWellTyped L LA t → CCTWellTyped L LA f →
      CCTWellTyped L LA (.branch b t f)
  | loop : ExpHasLabel L b .low → CCTWellTyped L LA c → CCTWellTyped L LA (.loop b c)
  | load : ExpHasLabel L i .low → can_flow (LA a) (L x) = true → CCTWellTyped L LA (.load x a i)
  | store : ExpHasLabel L i .low → ExpHasLabel L e l → can_flow l (LA a) = true →
      CCTWellTyped L LA (.store a i e)

/-!
### CCT 타입 검사기

`ch02_StaticIFC`에서 사용한 방법에 따라 위의 CCT 타입 시스템에도 검사기를 정의한다. 식의 라벨은 이미 `label_of_exp`로
구한다. 명령에서 새로 처리할 경우는 두 배열 연산뿐이다. 인덱스 식이 공개인지, 배열 라벨 `LA a`가 허용하는 방향으로 값이
흐르는지 검사한다.
-/

def cct_typechecker (L LA : LabelMap) : Com → Bool
  | .skip => true
  | .assign x e => can_flow (label_of_exp L e) (L x)
  | .seq a b => cct_typechecker L LA a && cct_typechecker L LA b
  | .branch b t f => (label_of_exp L b == .low) && cct_typechecker L LA t && cct_typechecker L LA f
  | .loop b body => (label_of_exp L b == .low) && cct_typechecker L LA body
  | .load x a i => (label_of_exp L i == .low) && can_flow (LA a) (L x)
  | .store a i e => (label_of_exp L i == .low) && can_flow (label_of_exp L e) (LA a)

/-!
타입 검사기는 건전하다. `true`라고 답하면 타입 유도가 존재한다. 각 경우에 `Bool.and_eq_true_iff`로 검사들의 논리곱을
나눈다.
-/

private theorem has_public_label {L : LabelMap} {e : Exp} (h : (label_of_exp L e == .low) = true) :
    ExpHasLabel L e .low := ((label_is_public _).mp h) ▸ label_of_exp_sound L e

theorem cct_typechecker_sound (L LA : LabelMap) (c : Com) :
    cct_typechecker L LA c = true → CCTWellTyped L LA c := by
  induction c with
  | skip => exact fun _ => .skip
  | assign x e => exact fun h => .assign (label_of_exp_sound L e) h
  | seq a b ha hb =>
      intro h
      obtain ⟨pa, pb⟩ := Bool.and_eq_true_iff.mp h
      exact .seq (ha pa) (hb pb)
  | branch b t f ht hf =>
      intro h
      obtain ⟨hbt, hfalse⟩ := Bool.and_eq_true_iff.mp h
      obtain ⟨hb, htrue⟩ := Bool.and_eq_true_iff.mp hbt
      exact .branch (has_public_label hb) (ht htrue) (hf hfalse)
  | loop b c hc =>
      intro h
      obtain ⟨hb, hbody⟩ := Bool.and_eq_true_iff.mp h
      exact .loop (has_public_label hb) (hc hbody)
  | load x a i =>
      intro h
      obtain ⟨hi, hflow⟩ := Bool.and_eq_true_iff.mp h
      exact .load (has_public_label hi) hflow
  | store a i e =>
      intro h
      obtain ⟨hi, hflow⟩ := Bool.and_eq_true_iff.mp h
      exact .store (has_public_label hi) (label_of_exp_sound L e) hflow

/-!
검사기는 완전하기도 하다. 타입 규칙을 만족하는 명령을 모두 받아들인다. 대우로 읽으면 검사기가 거부한 명령은 타입 규칙을
만족하지 않는다. 예제에서는 이 형태를 쓴다.
-/

theorem cct_typechecker_complete {L LA : LabelMap} {c : Com} (h : CCTWellTyped L LA c) :
    cct_typechecker L LA c = true := by
  induction h with
  | skip => rfl
  | assign ht hf => simpa [cct_typechecker, ← label_of_exp_unique ht] using hf
  | seq _ _ ha hb => simp [cct_typechecker, ha, hb]
  | branch ht _ _ ha hb => simp [cct_typechecker, ← label_of_exp_unique ht, ha, hb, label_is_public]
  | loop ht _ hc => simp [cct_typechecker, ← label_of_exp_unique ht, hc, label_is_public]
  | load ht hf => simp [cct_typechecker, ← label_of_exp_unique ht, hf, label_is_public]
  | store hi he hf =>
      simp [cct_typechecker, ← label_of_exp_unique hi, ← label_of_exp_unique he, hf, label_is_public]

theorem ill_typed_of_rejected {L LA : LabelMap} {c : Com}
    (h : cct_typechecker L LA c = false) : ¬ CCTWellTyped L LA c := by
  intro wt
  rw [cct_typechecker_complete wt] at h
  contradiction

/-!
마지막으로 타입 검사기를 사용해 앞의 `cct_insecure_load`(`V <- AP[W]`)와 `cct_insecure_store`(`AS[W] <- 42`)가 타입
규칙을 위반함을 보인다. 여기서 `rfl`이 타입 검사기를 실행한다.
-/

theorem cct_insecure_load_ill_typed : ¬ CCTWellTyped LXYZpub LAPpub cct_insecure_load :=
  ill_typed_of_rejected rfl

theorem cct_insecure_store_ill_typed : ¬ CCTWellTyped LXYZpub LAPpub cct_insecure_store :=
  ill_typed_of_rejected rfl

/-!
### 비간섭성 보조정리

타입 시스템의 보안성을 증명하기 위해 먼저 비간섭성을 보장한다는 것을 보인다. 비밀값에 따른 분기를 아예 허용하지 않으므로
이 증명은 크게 어렵지 않다.

비간섭성과 관찰값의 일치는 둘 다 첫 번째 실행에 대해 귀납하고 두 번째 실행을 경우 분석해 증명한다. 그래서 Lean에서는 둘을
함께 증명한다. 처음에 두 실행의 공개 레지스터와 공개 배열이 일치하면 끝에서도 일치하고, 각 단계의 분기 결과와 접근 위치도
일치한다. 순차 합성에서는 앞 명령이 보장하는 공개 동치를 뒤 명령의 초기 조건으로 사용한다.

대부분의 경우는 `CFWellTyped`에서와 비슷하다. `load`와 `store`가 새로운 경우다. 둘 다 인덱스가 공개이므로 두 실행은 같은
위치에 접근한다. 대상이 공개라면 데이터의 출처도 공개이므로(`public_source`) 두 실행이 같은 값을 쓰고, 대상이 비밀이라면
보일 것이 없다. 배열 쓰기에서는 이로써 쓰기를 마친 뒤에도 두 메모리가 공개 관점에서 동치라는 것을 보인다.
-/

private theorem public_source {L : LabelMap} {x : String} {l : Label}
    (flow : can_flow l (L x) = true) (publicDest : L x = .low) : l = .low := by
  rw [publicDest] at flow
  exact can_flow_public flow

/-- 두 실행의 공개 레지스터와 공개 배열이 일치하면 각 단계의 분기 결과와 접근 위치가 일치한다.
순차 합성에서는 앞 명령의 공개 상태 동치를 뒤 명령의 초기 조건으로 사용한다. -/
private theorem cct_run_pair {L LA : LabelMap} {c : Com} {s u : State} {m p : Mem}
    {os : List Observation} (run : CTEval c s m u p os) :
    CCTWellTyped L LA c → ∀ {t n v q ps}, pub_equiv L s t → pub_equiv LA m n →
      CTEval c t n v q ps → pub_equiv L u v ∧ pub_equiv LA p q ∧ os = ps := by
  induction run with
  | skip =>
      intro _ t n v q ps heq hmem rt
      cases rt
      exact ⟨heq, hmem, rfl⟩
  | assign =>
      intro wt t n v q ps heq hmem rt
      cases rt
      cases wt with
      | assign typed flow =>
          refine ⟨update_public_agreement heq ?_, hmem, rfl⟩
          intro hx
          exact noninterferent_exp heq _ (public_source flow hx ▸ typed)
  | seq _ _ ha hb =>
      intro wt t n v q ps heq hmem rt
      cases rt with
      | seq ra rb =>
          cases wt with
          | seq ta tb =>
              obtain ⟨hu, hp, hobs⟩ := ha ta heq hmem ra
              obtain ⟨hv, hq, hobs'⟩ := hb tb hu hp rb
              exact ⟨hv, hq, by rw [hobs, hobs']⟩
  | branch ra ha =>
      intro wt t n v q ps heq hmem rt
      cases rt with
      | branch rb =>
          cases wt with
          | branch tb tt tf =>
              have hb := noninterferent_exp heq _ tb
              rw [← hb] at rb
              obtain ⟨hu, hp, ho⟩ := ha (by split <;> assumption) heq hmem rb
              exact ⟨hu, hp, by rw [hb, ho]⟩
  | loop _ ha =>
      intro wt t n v q ps heq hmem rt
      cases rt with
      | loop rb =>
          cases wt with
          | loop tb tc => exact ha (.branch tb (.seq tc (.loop tb tc)) .skip) heq hmem rb
  | load i hi _ =>
      intro wt t n v q ps heq hmem rt
      cases rt with
      | load j hj _ =>
          cases wt with
          | load ti flow =>
              have hij := hi.symm.trans ((noninterferent_exp heq _ ti).trans hj)
              cases hij
              refine ⟨update_public_agreement heq ?_, hmem, rfl⟩
              intro hx
              rw [hmem _ (public_source flow hx)]
  | store i hi _ =>
      intro wt t n v q ps heq hmem rt
      cases rt with
      | store j hj _ =>
          cases wt with
          | store ti te flow =>
              have hij := hi.symm.trans ((noninterferent_exp heq _ ti).trans hj)
              cases hij
              refine ⟨heq, update_public_agreement hmem ?_, rfl⟩
              intro hx
              rw [hmem _ hx, noninterferent_exp heq _ (public_source flow hx ▸ te)]

theorem cct_well_typed_noninterferent {L LA : LabelMap} {c : Com} {s t u v : State} {m n p q : Mem}
    {os ps : List Observation} (wt : CCTWellTyped L LA c) (heq : pub_equiv L s t)
    (hmem : pub_equiv LA m n) (hs : CTEval c s m u p os) (ht : CTEval c t n v q ps) :
    pub_equiv L u v ∧ pub_equiv LA p q := by
  obtain ⟨hu, hp, _⟩ := cct_run_pair hs wt heq hmem ht
  exact ⟨hu, hp⟩

/-!
### 정리: 타입 규칙이 보장하는 암호 연산의 상수 시간 보안

`cct_run_pair`의 나머지 절반이 바로 `cct_secure`다.
-/

theorem cct_well_typed_secure {L LA : LabelMap} {c : Com} (wt : CCTWellTyped L LA c) :
    cct_secure L LA c :=
  fun _ _ _ _ _ _ _ _ _ _ heq hmem hs ht => (cct_run_pair hs wt heq hmem ht).2.2

/-!
대부분의 경우는 `ch02_StaticIFC`에서 `CFWellTyped`의 보안성을 증명할 때와 비슷하다. 특히 두 증명 모두 순차 합성을 다룰 때
비간섭성을 사용한다.

새로운 경우는 배열 연산뿐이다. CCT 타입 시스템이 배열 인덱스의 라벨을 공개로 제한하므로 관찰값이 같다는 것은
`noninterferent_exp`에서 바로 따라온다.

결국 CCT 보안을 위해 정의한 관찰값을 기록하는 의미론, 타입 시스템, 보안성 증명은 모두 CF 보안을 다루던 간단한 구성을
자연스럽게 확장한 것이다.

이처럼 간단한 타입 시스템으로 실무에서 널리 쓰이는 CCT 프로그래밍 원칙을 형식화할 수 있다.

이 장의 타입 시스템은 높은 신뢰성이 필요한 암호 구현용 언어 Jasmin([Jasmin], `ch05_Bib` 참고)의 상수 시간
검사기([Shivakumar et al 2022], `ch05_Bib` 참고)를 단순화한 것으로 볼 수도 있다. Jasmin에서도 분기 조건과 배열 인덱스는
공개여야 하며 연산 결과에는 피연산자들의 라벨을 합친 라벨이 붙는다. 가장 큰 차이는 Jasmin 타입 시스템이 _흐름 민감_하다는
점이다. 변수마다 고정된 라벨을 붙이지 않고 대입할 때마다 변수의 라벨을 대입하는 식의 라벨로 바꾼다. Jasmin은 비밀 해제,
라벨 추론, 함수도 지원한다. 또 개발자가 직접 SLH로 강화한 코드의 추측 실행 상수 시간 성질을 강제하는 변형이
있다([Shivakumar et al 2023b], `ch05_Bib` 참고). 이 장의 뒷부분에서는 SLH를 자동 적용한 코드에 대해 같은 성질을 살펴본다.

### 연습문제: CCT 위반 고치기

타입 검사기는 CCT 위반을 _찾아내지만_, 많은 경우 안전하지 않은 프로그램을 _고칠_ 수도 있다. 상수 시간 조건식
`be ? e1 : e2`를 사용하면 비밀값에 의존하는 제어 흐름과 메모리 접근을 비밀값에 의존하는 _데이터 흐름_으로 바꿀 수 있다.
이런 데이터 흐름은 관찰값을 남기지 않는다.

먼저 비밀 변수 `W`에 따라 분기하는 다음 프로그램을 살펴보자.
-/

/-- `if W = 0 then V := 42 else skip end` -/
def cct_insecure_branch : Com :=
  .branch (.eq (.var "W") (.num 0)) (.assign "V" (.num 42)) .skip

/-!
이 프로그램은 CCT 보안을 위반한다. 분기하는 순간 `branch` 관찰값을 통해 `W = 0`인지가 공격자에게 드러난다. 타입 검사기도
이 프로그램을 거부한다.
-/

theorem cct_insecure_branch_ill_typed : ¬ CCTWellTyped LXYZpub LAPpub cct_insecure_branch :=
  ill_typed_of_rejected rfl

/-!
#### 연습문제: 별 3개, 표준 (fixing_cct_insecure_branch)

이 프로그램을 고쳐라. `V`에 상수 시간 조건식의 값을 대입해, 비밀값으로 분기하지 않으면서 원래 프로그램과 기능적으로
동치인 프로그램을 정의하라.
-/

def cct_fixed_branch : Com := by sorry

/-!
작성한 프로그램이 타입 검사를 통과한다는 것을 보여라.
-/

theorem cct_fixed_branch_well_typed :
    cct_typechecker LXYZpub LAPpub cct_fixed_branch = true := by sorry

/-!
그러면 타입 검사기의 건전성과 앞의 보안 정리에서 프로그램의 보안성이 바로 따라온다.
-/

theorem cct_fixed_branch_secure : cct_secure LXYZpub LAPpub cct_fixed_branch :=
  cct_well_typed_secure (cct_typechecker_sound _ _ _ cct_fixed_branch_well_typed)

/-!
수정한 프로그램이 원래 프로그램과 기능적으로 동치라는 것도 증명하라. 두 프로그램은 같은 최종 상태와 메모리에 도달해야
하며 관찰값만 달라질 수 있다.
-/

theorem cct_fixed_branch_equiv {s s' : State} {m m' : Mem} {os : List Observation}
    (h : CTEval cct_insecure_branch s m s' m' os) :
    ∃ os', CTEval cct_fixed_branch s m s' m' os' := by sorry

/-!
두 성질을 _함께_ 보여야 수정이 올바르다고 할 수 있으므로 두 가지 모두 증명해야 한다.
-/

theorem cct_fixed_branch_spec :
    cct_typechecker LXYZpub LAPpub cct_fixed_branch = true ∧
    (∀ s m s' m' os, CTEval cct_insecure_branch s m s' m' os →
      ∃ os', CTEval cct_fixed_branch s m s' m' os') :=
  ⟨cct_fixed_branch_well_typed, fun _ _ _ _ _ h => cct_fixed_branch_equiv h⟩

/-!
#### 연습문제: 별 4개, 심화 (fixing_cct_insecure_load)

`cct_insecure_load`, 즉 `V <- AP[W]`는 공개 배열 `AP`를 _비밀_ 인덱스 `W`로 읽는다. 이때 `load` 관찰값을 통해 인덱스가
노출된다는 점을 떠올려 보자.

공개 인덱스로 배열의 _모든_ 위치를 읽고, 상수 시간 조건식으로 필요한 값을 선택하면 이 프로그램도 고칠 수 있다.

`cct_insecure_load`를 고친 프로그램을 정의하라. 간단히 배열 `AP`의 크기를 2로 두어 비밀 인덱스 `W`가 0 또는 1이라고
가정한다. 식에서는 배열을 읽을 수 없으므로 공개 변수 `X`와 `Y`를 임시 변수로 사용해 읽은 값을 보관하라.
-/

def cct_fixed_load : Com := by sorry

/-!
작성한 프로그램이 타입 검사를 통과한다는 것을 보여라.
-/

theorem cct_fixed_load_well_typed :
    cct_typechecker LXYZpub LAPpub cct_fixed_load = true := by sorry

/-!
마지막으로 배열 `AP`의 원소가 정확히 두 개일 때 작성한 프로그램이 `V`에 대해 `cct_insecure_load`와 같은 값을 계산한다는
것을 증명하라. 임시 변수 `X`와 `Y`의 값은 달라져도 되고 관찰값도 달라도 되지만, 배열 메모리의 내용은 그대로여야 한다.

힌트:

  - 먼저 `cct_insecure_load`의 평가 유도에 `cases`를 적용하라. 그러면 비밀 인덱스 `s "W"`가 배열 범위 안에 있다는 조건
    등을 얻는다.
  - 특정 변수를 조회하거나 갱신하는 식을 계산하려면 `simp [update]`를 쓰면 된다.
  - 마지막으로 비밀 인덱스 `s "W"`의 값에 따라 경우를 나누어라. 인덱스가 범위 안에 있으므로 `0`과 `1`만 가능하다. 범위
    조건을 구체적인 수로 나타내면 `omega`로 이 논리합을 증명할 수 있다.
-/

theorem cct_fixed_load_correct {s s' : State} {m : Mem} {a₀ a₁ : Nat} {os : List Observation}
    (hap : m "AP" = [a₀, a₁]) (h : CTEval cct_insecure_load s m s' m os) :
    ∃ s'' os', CTEval cct_fixed_load s m s'' m os' ∧ s'' "V" = s' "V" := by sorry

/-!
여기서도 위의 두 성질을 모두 증명해야 프로그램을 올바르게 수정했다고 할 수 있다.
-/

theorem cct_fixed_load_spec :
    cct_typechecker LXYZpub LAPpub cct_fixed_load = true ∧
    (∀ s m a₀ a₁ s' os, m "AP" = [a₀, a₁] → CTEval cct_insecure_load s m s' m os →
      ∃ s'' os', CTEval cct_fixed_load s m s'' m os' ∧ s'' "V" = s' "V") :=
  ⟨cct_fixed_load_well_typed, fun _ _ _ _ _ _ hap h => cct_fixed_load_correct hap h⟩

/-!
이 문제에서 살펴본 방법은 암호 구현에서 상수 시간으로 배열을 조회하는 기본 원리다. 하지만 AES의 S-box처럼 배열이 크면
매번 모든 원소를 읽는 방식은 너무 느리다. 실제 구현에서는 SIMD 명령어로 탐색을 벡터화하거나 비트슬라이스 AES, 하드웨어
AES처럼 비밀 인덱스로 배열에 접근하는 연산 자체를 피한다.

#### 연습문제: 별 4개, 심화, 선택 (fixing_cct_insecure_store)

`cct_insecure_store`, 즉 `AS[W] <- 42`는 비밀 배열 `AS`의 _비밀_ 인덱스 `W`에 값을 쓴다. 이때 `store` 관찰값으로 인덱스가
노출된다.

이 프로그램도 고칠 수 있지만 `cct_insecure_load`보다 조금 더 까다롭다. 쓰기 대상 이외의 셀은 원래 값을 유지해야 하고
식에서는 배열을 읽을 수 없다. 따라서 먼저 각 셀의 값을 임시 변수에 _읽어 들인_ 뒤, 공개 인덱스로 _모든_ 셀에 다시 쓴다.
이때 상수 시간 조건식으로 대상 셀에만 새 값이 들어가도록 한다. 비밀 배열 `AS`에서 읽은 값이므로 임시 변수도 _비밀_ 변수여야
한다.

이번에도 `AS`의 크기가 2라고 가정하고 수정한 프로그램을 정의하라. 비밀 변수 `U`와 `V`를 임시 변수로 사용할 수 있다.
-/

def cct_fixed_store : Com := by sorry

/-!
작성한 프로그램이 타입 검사를 통과한다는 것을 보여라.
-/

theorem cct_fixed_store_well_typed :
    cct_typechecker LXYZpub LAPpub cct_fixed_store = true := by sorry

/-!
마지막으로 `AS`의 원소가 정확히 두 개일 때 작성한 프로그램이 `cct_insecure_store`와 같은 방식으로 배열 `AS`를 갱신함을
증명하라. 이번에는 원래의 쓰기 연산이 상태는 그대로 두고 메모리를 바꾼다. 따라서 `cct_fixed_load`에서와 반대로, 임시
변수와 관찰값은 달라져도 되지만 최종 배열 `AS`의 내용은 같아야 한다.

이 증명은 앞의 `cct_fixed_load_correct`와 매우 비슷하다. 필요하면 그 문제의 힌트를 참고하라.
-/

theorem cct_fixed_store_correct {s s' : State} {m m' : Mem} {a₀ a₁ : Nat} {os : List Observation}
    (has : m "AS" = [a₀, a₁]) (h : CTEval cct_insecure_store s m s' m' os) :
    ∃ s'' m'' os', CTEval cct_fixed_store s m s'' m'' os' ∧ m'' "AS" = m' "AS" := by sorry

/-!
암호 코드에서는 비밀 인덱스에 값을 쓰는 경우가 읽는 경우보다 드물다. 그런 쓰기가 필요할 때는 위의 방법으로 인덱스 유출을
막을 수 있지만, 읽기를 고칠 때보다 비용이 더 크다.

### 연습문제: 상수 시간 연산이 아닌 나눗셈 추가하기

CCT 원칙은 상수 시간이 아닌 연산에 비밀값을 넘기는 것도 막는다. 예를 들어 나눗셈에 걸리는 시간은 두 피연산자의 값에 따라
달라지는 경우가 많다. 손으로 긴 나눗셈을 하듯 하드웨어가 몫을 한 자리씩 계산하면 몫의 자릿수가 많을수록 일반적으로 시간이
더 걸린다. 이 문제에서는 나눗셈 명령 `x := e1 div e2`와 그에 대응하는 평가·타이핑 규칙을 추가하고, 보안성 증명도 나눗셈의
경우까지 확장한다.

이름공간 `Div` 안에서 `Com`, `Observation`, `CTEval`, `CCTWellTyped`, `cct_secure`는 새로 정의한 버전을 가리킨다. 식은 그대로다.
-/

namespace Div

inductive Com where
  | skip
  | assign (x : String) (e : Exp)
  | seq (a b : Com)
  | branch (b : Exp) (t f : Com)
  | loop (b : Exp) (body : Com)
  | load (x a : String) (i : Exp)
  | store (a : String) (i e : Exp)
  | div (x : String) (e₁ e₂ : Exp) -- NEW

inductive Observation where
  | branch (taken : Bool)
  | load (a : String) (i : Nat)
  | store (a : String) (i : Nat)
  | div (n₁ n₂ : Nat) -- NEW
  deriving DecidableEq, Repr

/-!
큰걸음 실행 의미론에 `div` 관찰값을 생성하는 규칙을 추가한다.

```
            eval s e1 = n1     eval s e2 = n2
  -------------------------------------------------------------  (div)
  <(s, m)> =[ x := e1 div e2 ]=> <(x !-> n1/n2; s, m, [div n1 n2])>
```

아래에서 새로 추가된 것은 마지막 규칙뿐이다. Lean에서 `Nat`의 나눗셈은 전함수이며 `n / 0 = 0`이다.
-/

inductive CTEval : Com → State → Mem → State → Mem → List Observation → Prop where
  | skip : CTEval .skip s m s m []
  | assign : CTEval (.assign x e) s m (update s x (eval s e)) m []
  | seq : CTEval a s m t n os → CTEval b t n u p ps → CTEval (.seq a b) s m u p (os ++ ps)
  | branch : CTEval (if not_zero (eval s b) then c else d) s m t n os →
      CTEval (.branch b c d) s m t n (.branch (not_zero (eval s b)) :: os)
  | loop : CTEval (.branch b (.seq c (.loop b c)) .skip) s m t n os →
      CTEval (.loop b c) s m t n os
  | load {m : Mem} {s : State} {a x : String} {e : Exp} (i : Nat) :
      eval s e = i → i < (m a).length →
      CTEval (.load x a e) s m (update s x ((m a)[i]?.getD 0)) m [.load a i]
  | store {m : Mem} {s : State} {a : String} {ie e : Exp} (i : Nat) :
      eval s ie = i → i < (m a).length →
      CTEval (.store a ie e) s m s (update m a (upd i (m a) (eval s e))) [.store a i]
  | div : CTEval (.div x e₁ e₂) s m (update s x (eval s e₁ / eval s e₂)) m
      [.div (eval s e₁) (eval s e₂)] -- NEW

/-!
#### 연습문제: 별 1개, 표준 (cct_well_typed_div)

아래의 `CCTWellTyped`에 나눗셈 타이핑 규칙을 추가하라. 관찰값을 통해 나눗셈의 비밀 피연산자가 새어 나가지 않도록 해야
한다.
-/

inductive CCTWellTyped (L LA : LabelMap) : Com → Prop where
  | skip : CCTWellTyped L LA .skip
  | assign : ExpHasLabel L e l → can_flow l (L x) = true → CCTWellTyped L LA (.assign x e)
  | seq : CCTWellTyped L LA a → CCTWellTyped L LA b → CCTWellTyped L LA (.seq a b)
  | branch : ExpHasLabel L b .low → CCTWellTyped L LA t → CCTWellTyped L LA f →
      CCTWellTyped L LA (.branch b t f)
  | loop : ExpHasLabel L b .low → CCTWellTyped L LA c → CCTWellTyped L LA (.loop b c)
  | load : ExpHasLabel L i .low → can_flow (LA a) (L x) = true → CCTWellTyped L LA (.load x a i)
  | store : ExpHasLabel L i .low → ExpHasLabel L e l → can_flow l (LA a) = true →
      CCTWellTyped L LA (.store a i e)
  -- 여기에 `div`의 타이핑 규칙을 추가하라

/-!
#### 연습문제: 별 2개, 표준 (cct_well_typed_div_noninterferent)

타입 규칙을 만족하면 비간섭성이 성립한다는 증명을 `div`의 경우까지 확장하라. `CCTWellTyped`에 `div` 규칙이 없으면 이 경우는
공허하게 참이 되므로 규칙부터 추가해야 한다.
-/

theorem cct_well_typed_div_noninterferent {L LA : LabelMap} {c : Com} {s t u v : State}
    {m n p q : Mem} {os ps : List Observation} (wt : CCTWellTyped L LA c) (heq : pub_equiv L s t)
    (hmem : pub_equiv LA m n) (hs : CTEval c s m u p os) (ht : CTEval c t n v q ps) :
    pub_equiv L u v ∧ pub_equiv LA p q := by
  induction hs generalizing t n v q ps with
  | skip => cases ht; exact ⟨heq, hmem⟩
  | assign =>
    cases ht
    cases wt with
    | assign typed flow =>
      exact ⟨update_public_agreement heq fun hx =>
        noninterferent_exp heq _ (public_source flow hx ▸ typed), hmem⟩
  | seq _ _ iha ihb =>
    cases wt with
    | seq ta tb =>
      cases ht with
      | seq ra rb =>
        obtain ⟨hu, hp⟩ := iha ta heq hmem ra
        exact ihb tb hu hp rb
  | branch _ ih =>
    cases wt with
    | branch tb tt tf =>
      cases ht with
      | branch r =>
        rw [← noninterferent_exp heq _ tb] at r
        exact ih (by split <;> assumption) heq hmem r
  | loop _ ih =>
    cases wt with
    | loop tb tc =>
      cases ht with
      | loop r => exact ih (.branch tb (.seq tc (.loop tb tc)) .skip) heq hmem r
  | load i hi _ =>
    cases wt with
    | load ti flow =>
      cases ht with
      | load j hj _ =>
        have hij := hi.symm.trans ((noninterferent_exp heq _ ti).trans hj)
        subst hij
        exact ⟨update_public_agreement heq fun hx => by rw [hmem _ (public_source flow hx)], hmem⟩
  | store i hi _ =>
    cases wt with
    | store ti te flow =>
      cases ht with
      | store j hj _ =>
        have hij := hi.symm.trans ((noninterferent_exp heq _ ti).trans hj)
        subst hij
        exact ⟨heq, update_public_agreement hmem fun ha => by
          rw [hmem _ ha, noninterferent_exp heq _ (public_source flow ha ▸ te)]⟩
  | div => sorry

/-!
새 명령 정의에 맞추어 `cct_secure`도 다시 정의해야 한다.
-/

def cct_secure (L LA : LabelMap) (c : Com) :=
  ∀ s t m n s' t' m' n' os ps, pub_equiv L s t → pub_equiv LA m n →
    CTEval c s m s' m' os → CTEval c t n t' n' ps → os = ps

/-!
#### 연습문제: 별 2개, 표준 (cct_well_typed_div_secure)

타입 시스템이 CCT 보안을 보장함을 다시 증명하라. 증명이 잘 진행되지 않는다면 앞에서 작성한 `div` 규칙을 다시 확인하고
고쳐야 할 수도 있다.
-/

theorem cct_well_typed_div_secure {L LA : LabelMap} {c : Com} (wt : CCTWellTyped L LA c) :
    cct_secure L LA c := by
  intro s t m n s' t' m' n' os ps heq hmem hs ht
  induction hs generalizing t n t' n' ps with
  | skip | assign => cases ht; rfl
  | seq ra _ iha ihb =>
    cases wt with
    | seq ta tb =>
      cases ht with
      | seq ra' rb' =>
        obtain ⟨hu, hp⟩ := cct_well_typed_div_noninterferent ta heq hmem ra ra'
        rw [iha ta _ _ _ _ _ heq hmem ra', ihb tb _ _ _ _ _ hu hp rb']
  | branch _ ih =>
    cases wt with
    | branch tb tt tf =>
      cases ht with
      | branch r =>
        rw [← noninterferent_exp heq _ tb] at r ⊢
        rw [ih (by split <;> assumption) _ _ _ _ _ heq hmem r]
  | loop _ ih =>
    cases wt with
    | loop tb tc =>
      cases ht with
      | loop r => exact ih (.branch tb (.seq tc (.loop tb tc)) .skip) _ _ _ _ _ heq hmem r
  | load i hi _ =>
    cases wt with
    | load ti _ =>
      cases ht with
      | load j hj _ => rw [← hi, ← hj, noninterferent_exp heq _ ti]
  | store i hi _ =>
    cases wt with
    | store ti _ _ =>
      cases ht with
      | store j hj _ => rw [← hi, ← hj, noninterferent_exp heq _ ti]
  | div => sorry

end Div

/-!
## 추측 실행의 상수 시간

이 장의 후반부는 논문 「Spectre Declassified」([Shivakumar et al 2023a], `ch05_Bib` 참고)의 내용을 비밀 해제 등을 제외해
단순화한 것이다. 논문과 마찬가지로 추측 실행 공격 중에서도 Spectre v1([Kocher et al 2019], `ch05_Bib` 참고)만 다룬다.

> [구체적인 추측 실행 재현 예제 또는 실행 모델이 포함된 구간 생략]
>
> [구체적인 추측 실행 재현 예제 또는 실행 모델이 포함된 구간 생략]
>
> _이후의 글에서 언급하는 추측 실행 의미론은 이 구간에 있었으므로 이 파일에는 정의되어 있지 않다._

### 추측 실행 의미론의 구조적 성질

생략된 의미론에서 실행은 _오추측 비트_를 지니며, 공격자의 선택을 나타내는 _지시_의 리스트를 소비한다. 여기서는 이 의미론의
구조적 성질 몇 가지를 글로만 정리한다. 같은 구조를 지니며 규칙이 모두 주어진 _이상적 의미론_에 대해서는 뒤에서 이 성질을
모두 Lean으로 다룬다.

  - _비트는 단조롭다._ 추측 실행 의미론은 추상화 수준이 높아서 잘못된 추측을 검출하거나 이전 상태로 되돌리는 과정을 다루지
    않는다. 따라서 잘못된 추측을 표시하는 비트는 한 번 참이 되면 계속 참이다.
  - _추측에는 `force`가 필요하다._ 반대로 잘못된 추측이 저절로 시작되지는 않는다. 이 비트가 꺼진 채 시작한 실행에서
    마지막에 비트가 켜져 있다면 모델의 공격자가 `force` 지시를 전달했다는 뜻이다.
  - _순차 실행은 특수한 경우다._ 추측이 없을 때, 즉 모든 지시가 `step`이고 오추측 비트의 초기값이 `false`일 때는 순차
    실행을 다시 얻을 수 있다. 이렇게 정의한 순차 실행은 기존 정의 `CTEval`과 동치다.
  - _앞의 보안 정리도 옮겨진다._ 이 동치에 따라, 공개 관점에서 동치인 상태와 메모리에서 시작한 두 순차 실행은 CCT 타입
    규칙을 만족하는 프로그램에 대해 같은 관찰값을 생성한다. 이는 새 의미론의 순차 실행으로 다시 쓴 `cct_secure`와 정확히
    같은 명제다.

### 추측 실행 상수 시간 보안의 정의

추측 실행 상수 시간 보안의 정의는 CCT 보안과 매우 비슷하다. 차이는 추측 실행 의미론에서 두 실행에 같은 지시열 `ds`를
준다는 점이다. 추측 실행 의미론 자체는 이 파일에 없으므로 Lean 정의에서는 실행 관계를 매개변수 `Run`으로 받는다.
`Run c s m b ds s' m' b' os`는 `<(s, m, b, ds)> =[ c ]=> <(s', m', b', os)>`로 읽는다. 지시의 타입 `δ`도 정해 두지 않는다.
-/

/-- 지시 `δ`와 오추측 비트가 있는 실행 관계의 타입. -/
abbrev SpecRun (δ : Type) :=
  Com → State → Mem → Bool → List δ → State → Mem → Bool → List Observation → Prop

def spec_ct_secure {δ : Type} (Run : SpecRun δ) (L LA : LabelMap) (c : Com) : Prop :=
  ∀ s t m n s' t' m' n' b₁ b₂ os ps ds, pub_equiv L s t → pub_equiv LA m n →
    Run c s m false ds s' m' b₁ os → Run c t n false ds t' n' b₂ ps → os = ps

/-!
`Run` 자리에 추측 실행 의미론을 넣으면 이 정의로 원래 장의 첫 번째 예가 추측 실행에서는 안전하지 않음을 보일 수 있다.

```
if Y < 3 then
  X <- AP[Y];
  if X <= 5 then X := 5 else skip end
else skip end
```

> [구체적인 추측 실행 재현 예제 또는 실행 모델이 포함된 구간 생략]
>
> _이 프로그램에 대한 구체적인 논의는 생략했다._

### 선택적 SLH 변환

CCT 프로그램을 추측 실행 공격으로부터 어떻게 보호할 수 있을까? Spectre v1에 대해서는 다음 두 가지 조치로 보호할 수 있다.

  - 상수 시간 조건식을 사용해 잘못된 추측 여부를 나타내는 플래그를 추적한다.
  - 이 플래그로 잘못 추측한 경로에서 읽은 공개 로드의 값을 마스킹한다.

이를 _선택적 추측적 로드 강화_(SLH) 변환으로 구현한다. 원래의 전개에서는 이 변환이 CCT 타입 규칙을 만족하는 모든
프로그램에서 추측 실행 상수 시간 보안을 강제함을 보인다.

이 SLH 변환을 ‘선택적’이라고 하는 이유는 _공개_ 로드만 마스킹하기 때문이다. 선택적이지 않은 SLH 변환은 LLVM에서
개발되었다([Carruth 2018], `ch05_Bib` 참고). 실제 LLVM 구현은 여기서 다루는 변환보다 훨씬 복잡하며 일관된 원리로 설명하기도
어렵다.

새 변수인 _오추측 플래그_를 도입해 추측이 잘못되었는지 추적한다.
-/

def msf : String := "msf"

/-!
아래의 `sel_slh` 변환은 잘못된 추측 경로에서 실행 중일 때만 `msf`의 값이 `1`이 되게 한다. 분기할 때마다 상수 시간
조건식으로 실제로 택한 분기와 분기 조건을 비교해 다르면 `msf`를 `1`로 설정하고, 같으면 `msf`를 그대로 둔다. 이후 _공개_
변수로 값을 읽을 때마다 이 플래그를 사용한다. `msf`가 잘못된 추측을 나타내면 또 다른 상수 시간 조건식으로 읽은 값을 `0`으로
덮어쓴다. 이렇게 하면 추측 실행에서 읽은 비밀값이 공개 변수에 남지 않는다.

설명에서 쓰는 표기로 나타내면 다음과 같다.

```
if be then c1 else c2 end   ⟼   if be then msf := (be ? msf : 1); sel_slh c1
                                 else msf := (be ? 1 : msf); sel_slh c2 end
while be do c end           ⟼   while be do msf := (be ? msf : 1); sel_slh c end;
                                 msf := (be ? 1 : msf)
x <- a[i]   (x public)      ⟼   x <- a[i]; x := ((msf <> 0) ? 0 : x)
x <- a[i]   (x secret)      ⟼   x <- a[i]
c1; c2                      ⟼   sel_slh c1; sel_slh c2
```

나머지 명령은 그대로 둔다.
-/

def sel_slh (L : LabelMap) : Com → Com
  | .branch b c d =>
      .branch b
        (.seq (.assign msf (.ctIf b (.var msf) (.num 1))) (sel_slh L c))
        (.seq (.assign msf (.ctIf b (.num 1) (.var msf))) (sel_slh L d))
  | .loop b c =>
      .seq
        (.loop b (.seq (.assign msf (.ctIf b (.var msf) (.num 1))) (sel_slh L c)))
        (.assign msf (.ctIf b (.num 1) (.var msf)))
  | .load x a i =>
      if L x = .low then
        .seq (.load x a i) (.assign x (.ctIf (.ne (.var msf) (.num 0)) (.num 0) (.var x)))
      else .load x a i
  | .seq a b => .seq (sel_slh L a) (sel_slh L b)
  | c => c

/-!
예를 들어 공개 변수 `X`로 읽는 로드에는 마스킹이 붙고, 비밀 변수 `V`로 읽는 로드에는 붙지 않는다.
-/

example : sel_slh LXYZpub (.load "X" "AP" (.var "Z")) =
    .seq (.load "X" "AP" (.var "Z"))
      (.assign "X" (.ctIf (.ne (.var msf) (.num 0)) (.num 0) (.var "X"))) := rfl

example : sel_slh LXYZpub (.load "V" "AP" (.var "Z")) = .load "V" "AP" (.var "Z") := rfl

/-!
`sel_slh`를 사용해 원래 장에서 추측 실행에 안전하지 않았던 예제 프로그램들을 강화할 수 있다. 원래 장은 위에서 본 첫 번째
예부터 살펴본다.

> [구체적인 추측 실행 재현 예제 또는 실행 모델이 포함된 구간 생략]
>
> _예제 프로그램을 강화한 결과와 그 논의는 생략했다._

### `sel_slh`의 보안성을 증명하는 핵심 아이디어: 이상적 의미론

「Spectre Declassified」에서는 선택적 추측 로드 강화를 추상화한 이상적 의미론을 사용해 `sel_slh`의 보안성을 증명한다. 증명은
두 부분으로 나뉜다.

  - 이상적 의미론에서 추측 실행 상수 시간 성질을 증명한다.
  - `sel_slh` 변환의 컴파일러 정확성을 증명한다. 원본 프로그램은 이상적 의미론으로 실행하고, 변환된 프로그램은 추측 실행
    의미론으로 실행한다.

첫 번째 부분은 아래에서 Lean으로 증명한다. 두 번째 부분은 생략된 의미론에 관한 것이므로 글로 설명한다.

직관적으로 증명하려는 내용을 조금 더 자세히 쓰면 다음과 같다.

```
∀ L LA c, L ;; LA |-ct- c → spec_ct_secure L LA (sel_slh L c)
```

이 명제의 결론을 풀어 쓰면 다음과 같다.

```
∀ s1 s2 m1 m2 s1' s2' m1' m2' b1' b2' os1 os2 ds,
  pub_equiv L s1 s2 →
  pub_equiv LA m1 m2 →
  <(s1, m1, false, ds)> =[ sel_slh L c ]=> <(s1', m1', b1', os1)> →
  <(s2, m2, false, ds)> =[ sel_slh L c ]=> <(s2', m2', b2', os2)> →
  os1 = os2
```

컴파일러 정확성을 적용하면 전제의 `sel_slh L c`를 없애고 `L |-i`로 표기하는 이상적 의미론에서의 실행으로 바꿀 수 있다.

```
<(s, m, b, ds)> =[ sel_slh L c ]=> <(s', m', b', os)> →
  L |-i <(s, m, b, ds)> =[ c ]=> <(msf !-> s msf; s', m', b', os)>
```

이상적 의미론은 `msf` 변수로 오추측 여부를 추적하지 않는다. 마스킹할 때 오추측 비트를 직접 사용한다. 덕분에 이상적 의미론을
단순하게 유지할 수 있다. `msf`가 오추측을 올바르게 추적한다는 사실은 컴파일러 정확성 증명에서 보인다.

### 이상적 의미론의 정의

이상적 의미론의 규칙은 배열 읽기를 제외하면 추측 실행 의미론의 규칙과 같다. 배열 읽기 규칙에는 `sel_slh`가 수행하는
마스킹이 추가된다.

```
       eval s ie = i      i < (m a).length
  let v := if b && (L x == .low) then 0 else (m a).[i]
  ----------------------------------------------------  (load)
     L |-i <(s, m, b, [step])> =[ x <- a[ie] ]=>
           <(x !-> v; s, m, b, [load a i])>
```

`load` 지시의 규칙도 유사하다. 다만 이 규칙은 비트가 `true`일 때만 적용되므로 그 경우에 맞게 단순화한다.

```
  eval s ie = i   i ≥ (m a).length   i' < (m a').length
    let v := if L x == .low then 0 else (m a').[i']
  -----------------------------------------------------  (loadOut)
     L |-i <(s, m, true, [load a' i'])> =[ x <- a[ie] ]=>
           <(x !-> v; s, m, true, [load a i])>
```

아래 타입에는 이 규칙들에 나오는 네 가지 지시만 둔다.
-/

inductive Direction where
  | step
  | force
  | load (a : String) (i : Nat)
  | store (a : String) (i : Nat)
  deriving DecidableEq, Repr

/-!
이를 형식화하면 다음과 같다. `branchForced`에서는 `branch`와 비교해 두 분기의 위치가 바뀌고 비트가 `true`가 된다.
-/

inductive IdealEval (L : LabelMap) :
    Com → State → Mem → Bool → List Direction →
      State → Mem → Bool → List Observation → Prop where
  | skip : IdealEval L .skip s m b [] s m b []
  | assign : IdealEval L (.assign x e) s m b [] (update s x (eval s e)) m b []
  | seq : IdealEval L c s m b ds s' m' b' os → IdealEval L d s' m' b' ds' s'' m'' b'' os' →
      IdealEval L (.seq c d) s m b (ds ++ ds') s'' m'' b'' (os ++ os')
  | branch : IdealEval L (if not_zero (eval s e) then c else d) s m b ds s' m' b' os →
      IdealEval L (.branch e c d) s m b (.step :: ds) s' m' b'
        (.branch (not_zero (eval s e)) :: os)
  | branchForced : IdealEval L (if not_zero (eval s e) then d else c) s m true ds s' m' true os →
      IdealEval L (.branch e c d) s m b (.force :: ds) s' m' true
        (.branch (not_zero (eval s e)) :: os)
  | loop : IdealEval L (.branch e (.seq c (.loop e c)) .skip) s m b ds s' m' b' os →
      IdealEval L (.loop e c) s m b ds s' m' b' os
  | load {s : State} {m : Mem} {x a : String} {e : Exp} (i : Nat) :
      eval s e = i → i < (m a).length →
      IdealEval L (.load x a e) s m b [.step]
        (update s x (if b && (L x == .low) then 0 else (m a)[i]?.getD 0)) m b [.load a i]
  | loadOut {s : State} {m : Mem} {x a a' : String} {e : Exp} {i' : Nat} (i : Nat) :
      eval s e = i → (m a).length ≤ i → i' < (m a').length →
      IdealEval L (.load x a e) s m true [.load a' i']
        (update s x (if L x == .low then 0 else (m a')[i']?.getD 0)) m true [.load a i]
  | store {s : State} {m : Mem} {a : String} {ie e : Exp} (i : Nat) :
      eval s ie = i → i < (m a).length →
      IdealEval L (.store a ie e) s m b [.step]
        s (update m a (upd i (m a) (eval s e))) b [.store a i]
  | storeOut {s : State} {m : Mem} {a a' : String} {ie e : Exp} {i' : Nat} (i : Nat) :
      eval s ie = i → (m a).length ≤ i → i' < (m a').length →
      IdealEval L (.store a ie e) s m true [.store a' i']
        s (update m a' (upd i' (m a') (eval s e))) true [.store a i]

/-!
#### 이상적 의미론의 구조적 성질

앞에서 본 구조적 성질을 Lean으로 옮기면 다음과 같다. 생략된 추측 실행 의미론이 아니라 `IdealEval`에 관한 정리다. 이
증명들이 살펴보는 비트와 지시에 관해서는 두 의미론이 같다.

#### 연습문제: 별 1개, 표준 (speculation_bit_monotonic)

오추측 비트가 한 번 참이 되면 계속 참임을 보여라.
-/

theorem ideal_speculation_bit_monotonic {L : LabelMap} {c : Com} {s s' : State} {m m' : Mem}
    {b b' : Bool} {ds : List Direction} {os : List Observation}
    (h : IdealEval L c s m b ds s' m' b' os) (hb : b = true) : b' = true := by sorry

/-!
반대로 비트는 `force`를 통해서만 참이 될 수 있다. 순차 합성에서는 두 명령 사이의 비트를 보고 어느 쪽이 `force`를 받았는지
판단한다.
-/

theorem ideal_speculation_needs_force {L : LabelMap} {c : Com} {s s' : State} {m m' : Mem}
    {b b' : Bool} {ds : List Direction} {os : List Observation}
    (h : IdealEval L c s m b ds s' m' b' os) (hb : b = false) (hb' : b' = true) :
    Direction.force ∈ ds := by
  induction h with
  | skip | assign | load | store => simp_all
  | loadOut | storeOut => contradiction
  | branchForced => exact .head _
  | branch _ ih => exact .tail _ (ih hb hb')
  | loop _ ih => exact ih hb hb'
  | @seq _ _ _ _ _ _ _ mid _ _ _ _ _ _ _ _ _ iha ihb =>
    cases mid with
    | true => exact List.mem_append_left _ (iha hb rfl)
    | false => exact List.mem_append_right _ (ihb rfl hb')

/-!
순차 실행은 모든 지시가 `step`이고 비트가 `false`로 시작해 그대로 유지되는 경우다. 마스킹은 비트가 켜져 있을 때만
일어나므로 라벨 맵 `L`이 무엇이든 `CTEval`과 동치다.
-/

def seq_ideal_eval (L : LabelMap) (c : Com) (s : State) (m : Mem)
    (s' : State) (m' : Mem) (os : List Observation) : Prop :=
  ∃ ds : List Direction, (∀ d ∈ ds, d = .step) ∧ IdealEval L c s m false ds s' m' false os

/-- 지시가 모두 `step`이고 비트가 꺼져 있으면 이상적 실행은 `CTEval` 실행이다. -/
private theorem cteval_of_ideal_steps {L : LabelMap} {c : Com} {s s' : State} {m m' : Mem}
    {b b' : Bool} {ds : List Direction} {os : List Observation}
    (h : IdealEval L c s m b ds s' m' b' os) (hb : b = false) (hstep : ∀ d ∈ ds, d = .step) :
    CTEval c s m s' m' os := by
  induction h with
  | skip => exact .skip
  | assign => exact .assign
  | seq ha _ iha ihb =>
    refine .seq (iha hb fun d hd => hstep d (List.mem_append_left _ hd))
      (ihb ?_ fun d hd => hstep d (List.mem_append_right _ hd))
    -- `force`를 받지 않았으므로 첫 번째 명령을 실행한 뒤에도 비트는 꺼져 있다.
    refine Bool.eq_false_iff.mpr fun ht => ?_
    have hforce := ideal_speculation_needs_force ha hb ht
    exact absurd (hstep _ (List.mem_append_left _ hforce)) (by decide)
  | branch _ ih => exact .branch (ih hb fun d hd => hstep d (.tail _ hd))
  | loop _ ih => exact .loop (ih hb hstep)
  | load i hi hlen => subst hb; exact .load i hi hlen
  | store i hi hlen => exact .store i hi hlen
  | branchForced => exact absurd (hstep .force (.head _)) (by decide)
  | loadOut | storeOut => contradiction

theorem cteval_equiv_seq_ideal_eval {L : LabelMap} {c : Com} {s s' : State} {m m' : Mem}
    {os : List Observation} : seq_ideal_eval L c s m s' m' os ↔ CTEval c s m s' m' os := by
  constructor
  · intro ⟨ds, hstep, h⟩
    exact cteval_of_ideal_steps h rfl hstep
  · intro h
    induction h with
    | skip => exact ⟨[], by simp, .skip⟩
    | assign => exact ⟨[], by simp, .assign⟩
    | seq _ _ iha ihb =>
      obtain ⟨ds, hds, ha⟩ := iha
      obtain ⟨ds', hds', hb⟩ := ihb
      refine ⟨ds ++ ds', ?_, .seq ha hb⟩
      intro d hd
      rcases List.mem_append.mp hd with h | h
      · exact hds d h
      · exact hds' d h
    | branch _ ih =>
      obtain ⟨ds, hds, h⟩ := ih
      exact ⟨.step :: ds, by simpa using hds, .branch h⟩
    | loop _ ih =>
      obtain ⟨ds, hds, h⟩ := ih
      exact ⟨ds, hds, .loop h⟩
    | load i hi hlen => exact ⟨[.step], by simp, .load i hi hlen⟩
    | store i hi hlen => exact ⟨[.step], by simp, .store i hi hlen⟩

/-!
#### 연습문제: 별 1개, 표준 (ct_well_typed_seq_spec_eval_ct_secure)

이 동치를 사용해 앞의 보안 정리를 이상적 의미론의 순차 실행으로 옮겨라. 힌트: 앞에서 증명한 결과를 조합하면 바로 따라온다.
-/

theorem ct_well_typed_seq_ideal_eval_ct_secure {L LA : LabelMap} {c : Com}
    {s t s' t' : State} {m n m' n' : Mem} {os ps : List Observation}
    (wt : CCTWellTyped L LA c) (heq : pub_equiv L s t) (hmem : pub_equiv LA m n)
    (hs : seq_ideal_eval L c s m s' m' os) (ht : seq_ideal_eval L c t n t' n' ps) : os = ps := by
  sorry

/-!
### 이상적 의미론에서 추측 실행 상수 시간 성질의 보장

CCT 타입 규칙을 만족하는 프로그램을 이상적 의미론으로 실행하면 추측 실행 상수 시간 성질이 성립함을 증명한다.

```
L ;; LA |-ct- c →
pub_equiv L s1 s2 →
pub_equiv LA m1 m2 →
L |-i <(s1, m1, false, ds)> =[ c ]=> <(s1', m1', b1', os1)> →
L |-i <(s2, m2, false, ds)> =[ c ]=> <(s2', m2', b2', os2)> →
os1 = os2
```

이 증명 자체는 간단하며 익숙한 방식을 따른다. 앞에서 CCT와 CF의 보안성을 증명할 때처럼 _비간섭성_ 증명에 의존한다. 핵심은
이 비간섭성을 보이는 과정에 있다.

  - 우선 추측 실행 공격으로 깨지는 성질이 비간섭성이다. 잘못 추측한 경로에서 공개 데이터를 읽을 때 마스킹하면 이 성질을
    회복할 수 있다.
  - 또한 이상적 의미론에서 비간섭성을 증명하려면 귀납 가설을 두 가지 방향으로 일반화해야 한다.

_첫 번째 일반화._ 비트가 `true`로 끝나는 실행도 다뤄야 한다. 이때는 두 배열 상태가 공개 관점에서 동치라고 보장할 수 없다.
선택적 SLH는 오추측 경로의 쓰기를 마스킹하지 않기 때문이다. 보안성에 필요 없는 처리를 덜어 효율을 높인 것이다. 따라서 명제의
전제 `pub_equiv LA m1 m2`도 일반화해야 한다.

_두 번째 일반화._ 두 실행이 같은 단계를 밟는다는 증명에는 비밀값에 따른 분기를 막는 CCT 타입 체계와 두 실행이 같은 지시를
받는다는 사실이 모두 쓰인다. 하지만 귀납 단계에서 두 지시 목록이 같다고 바로 가정할 수는 없다. 순차 합성의 경우 각 실행은
목록을 `ds1 ++ ds1'`와 `ds2 ++ ds2'`로 나누며, 분할 위치가 같다는 보장이 아직 없다. 따라서 귀납 가설에서는 한 목록이 다른
목록의 접두사라는 약한 전제만 두고, 두 목록이 실제로 같다는 사실을 결론에서 도출한다.

이렇게 일반화한 비간섭성 명제는 다음과 같다.

```
L ;; LA |-ct- c →
pub_equiv L s1 s2 →
(b = false → pub_equiv LA m1 m2) →           <-- Generalization 1
(ds1 <+: ds2 ∨ ds2 <+: ds1) →                <-- Generalization 2
L |-i <(s1, m1, b, ds1)> =[ c ]=> <(s1', m1', b1', os1)> →
L |-i <(s2, m2, b, ds2)> =[ c ]=> <(s2', m2', b2', os2)> →
pub_equiv L s1' s2' ∧ b1' = b2' ∧
  (b1' = false → pub_equiv LA m1' m2') ∧     <-- Generalization 1
  ds1 = ds2                                  <-- Generalization 2
```

자세한 내용은 아래 `ct_well_typed_ideal_noninterferent_general`의 증명을 참조하자.

일반화한 비간섭성을 보일 때는 목록의 접두사를 다뤄야 한다. Lean의 코어 라이브러리에는 이미 `∃ zs, xs ++ zs = ys`를 뜻하는
관계 `List.IsPrefix`가 있으며 `xs <+: ys`로 쓴다. 기본 보조정리도 있다. `List.prefix_rfl`은 모든 리스트가 자기 자신의
접두사라는 것, `List.nil_prefix`는 빈 리스트가 모든 리스트의 접두사라는 것, `List.cons_prefix_cons`는
`x :: xs <+: y :: ys ↔ x = y ∧ xs <+: ys`를 말한다. 여기에서 우리 증명에 필요한 사실을 이끌어 낸다.
-/

example : [1, 2] <+: [1, 2, 3] := ⟨[3], rfl⟩

theorem prefix_or_heads {x y : α} {xs ys : List α}
    (h : x :: xs <+: y :: ys ∨ y :: ys <+: x :: xs) : x = y := by
  rcases h with h | h
  · exact (List.cons_prefix_cons.mp h).1
  · exact (List.cons_prefix_cons.mp h).1.symm

theorem prefix_or_tails {x y : α} {xs ys : List α}
    (h : x :: xs <+: y :: ys ∨ y :: ys <+: x :: xs) : xs <+: ys ∨ ys <+: xs :=
  h.imp (fun h => (List.cons_prefix_cons.mp h).2) (fun h => (List.cons_prefix_cons.mp h).2)

theorem prefix_app {xs ys zs ws : List α} (h : xs ++ ys <+: zs ++ ws) :
    xs <+: zs ∨ zs <+: xs := by
  induction xs generalizing zs with
  | nil => exact .inl List.nil_prefix
  | cons x xs ih =>
    cases zs with
    | nil => exact .inr List.nil_prefix
    | cons z zs =>
      obtain ⟨hx, ht⟩ := List.cons_prefix_cons.mp h
      subst hx
      exact (ih ht).imp (List.cons_prefix_cons.mpr ⟨rfl, ·⟩) (List.cons_prefix_cons.mpr ⟨rfl, ·⟩)

theorem prefix_append_front {xs ys zs : List α} (h : xs ++ ys <+: xs ++ zs) : ys <+: zs :=
  (List.prefix_append_right_inj xs).mp h

theorem app_eq_prefix {xs ys zs ws : List α} (h : xs ++ ys = zs ++ ws) :
    xs <+: zs ∨ zs <+: xs :=
  prefix_app (ys := ys) (ws := ws) (h ▸ List.prefix_rfl)

/-!
마지막으로 이 결과들을 사용해 일반적인 비간섭성 명제를 증명한다. 앞의 증명들과 마찬가지로 첫 번째 평가 유도에 대해 귀납하고
두 번째 유도에 역산을 적용한다. 여기서 두 점이 중요하다. 첫째, 두 실행이 같은 지시를 받고 분기 조건이 공개이므로 추측이
틀려도 두 실행은 같은 단계로 진행한다. 이 모델에서 공격자는 두 실행을 _같은_ 잘못된 분기로만 보낼 수 있다. 둘째, 잘못된 추측
경로에서의 로드에 대해 증명이 성립하는 이유는 공개 로드의 값을 마스킹하기 때문이다. 두 실행이 서로 다른 비밀값을 읽더라도
양쪽 모두 그 값을 `0`으로 바꾸므로 결과 상태는 공개 관점에서 동치다.

두 실행이 `branch`와 `branchForced`처럼 서로 다른 규칙을 쓰는 경우에는 첫 지시가 달라 `prefix_or_heads`와 모순된다.
-/

theorem ct_well_typed_ideal_noninterferent_general {L LA : LabelMap} {c : Com}
    {s t s' t' : State} {m n m' n' : Mem} {b b₁ b₂ : Bool} {ds₁ ds₂ : List Direction}
    {os ps : List Observation} (wt : CCTWellTyped L LA c) (heq : pub_equiv L s t)
    (hmem : b = false → pub_equiv LA m n) (hds : ds₁ <+: ds₂ ∨ ds₂ <+: ds₁)
    (h₁ : IdealEval L c s m b ds₁ s' m' b₁ os) (h₂ : IdealEval L c t n b ds₂ t' n' b₂ ps) :
    pub_equiv L s' t' ∧ b₁ = b₂ ∧ (b₁ = false → pub_equiv LA m' n') ∧ ds₁ = ds₂ := by
  induction h₁ generalizing t n t' n' b₂ ds₂ ps with
  | skip => cases h₂; exact ⟨heq, rfl, hmem, rfl⟩
  | assign =>
    cases h₂
    cases wt with
    | assign typed flow =>
      refine ⟨update_public_agreement heq fun hx => ?_, rfl, hmem, rfl⟩
      exact noninterferent_exp heq _ (public_source flow hx ▸ typed)
  | seq _ _ iha ihb =>
    cases wt with
    | seq ta tb =>
      cases h₂ with
      | seq ra rb =>
        obtain ⟨hs, hb, hm, hd⟩ := iha ta heq hmem
          (hds.elim prefix_app fun h => (prefix_app h).symm) ra
        subst hb hd
        obtain ⟨hs', hb', hm', hd'⟩ := ihb tb hs hm
          (hds.imp prefix_append_front prefix_append_front) rb
        exact ⟨hs', hb', hm', by rw [hd']⟩
  | branch _ ih =>
    cases wt with
    | branch tb tc td =>
      cases h₂ with
      | branch r =>
        rw [← noninterferent_exp heq _ tb] at r
        obtain ⟨hs, hb, hm, hd⟩ := ih (by split <;> assumption) heq hmem (prefix_or_tails hds) r
        exact ⟨hs, hb, hm, by rw [hd]⟩
      | branchForced => exact absurd (prefix_or_heads hds) (by decide)
  | branchForced _ ih =>
    cases wt with
    | branch tb tc td =>
      cases h₂ with
      | branch => exact absurd (prefix_or_heads hds) (by decide)
      | branchForced r =>
        rw [← noninterferent_exp heq _ tb] at r
        obtain ⟨hs, _, _, hd⟩ := ih (by split <;> assumption) heq (fun h => nomatch h)
          (prefix_or_tails hds) r
        exact ⟨hs, rfl, fun h => (nomatch h), by rw [hd]⟩
  | loop _ ih =>
    cases wt with
    | loop tb tc =>
      cases h₂ with
      | loop r => exact ih (.branch tb (.seq tc (.loop tb tc)) .skip) heq hmem hds r
  | @load b _ _ x a _ i hi _ =>
    cases wt with
    | load ti flow =>
      cases h₂ with
      | load j hj _ =>
        have hij := hi.symm.trans ((noninterferent_exp heq _ ti).trans hj)
        subst hij
        refine ⟨update_public_agreement heq fun hx => ?_, rfl, hmem, rfl⟩
        cases b with
        | true => simp [hx, label_is_public]
        | false => rw [hmem rfl _ (public_source flow hx)]
      | loadOut => exact absurd (prefix_or_heads hds) (by simp)
  | loadOut i hi _ _ =>
    cases h₂ with
    | load => exact absurd (prefix_or_heads hds) (by simp)
    | loadOut j hj _ _ =>
      refine ⟨update_public_agreement heq fun hx => ?_, rfl, fun h => (nomatch h), ?_⟩
      · simp [hx, label_is_public]
      · rw [prefix_or_heads hds]
  | store i hi _ =>
    cases wt with
    | store ti te flow =>
      cases h₂ with
      | store j hj _ =>
        have hij := hi.symm.trans ((noninterferent_exp heq _ ti).trans hj)
        subst hij
        refine ⟨heq, rfl, fun hb => update_public_agreement (hmem hb) fun ha => ?_, rfl⟩
        rw [hmem hb _ ha, noninterferent_exp heq _ (public_source flow ha ▸ te)]
      | storeOut => exact absurd (prefix_or_heads hds) (by simp)
  | storeOut i hi _ _ =>
    cases h₂ with
    | store => exact absurd (prefix_or_heads hds) (by simp)
    | storeOut j hj _ _ =>
      exact ⟨heq, rfl, fun h => (nomatch h), by rw [prefix_or_heads hds]⟩

/-!
따름정리로 두 실행이 같은 지시를 받는 더 일반적인 형태의 비간섭성 명제를 증명한다. 이때 일반 정리의 접두 리스트 조건은
자명하게 성립하고 지시열이 같다는 결론도 새 정보를 주지 않으므로 결론에서 뺀다. 첫 번째 일반화의 조건은 여전히 남는다. 잘못된
추측이 없을 때만 최종 메모리가 공개 관점에서 동치라고 보장할 수 있다. 앞서 설명했듯 여기서 하지 않는 쓰기 마스킹까지 적용하지
않고는 이 제약을 없앨 수 없다.
-/

theorem ct_well_typed_ideal_noninterferent {L LA : LabelMap} {c : Com}
    {s t s' t' : State} {m n m' n' : Mem} {b b₁ b₂ : Bool} {ds : List Direction}
    {os ps : List Observation} (wt : CCTWellTyped L LA c) (heq : pub_equiv L s t)
    (hmem : b = false → pub_equiv LA m n)
    (h₁ : IdealEval L c s m b ds s' m' b₁ os) (h₂ : IdealEval L c t n b ds t' n' b₂ ps) :
    pub_equiv L s' t' ∧ b₁ = b₂ ∧ (b₁ = false → pub_equiv LA m' n') := by
  obtain ⟨hs, hb, hm, _⟩ :=
    ct_well_typed_ideal_noninterferent_general wt heq hmem (.inl List.prefix_rfl) h₁ h₂
  exact ⟨hs, hb, hm⟩

/-!
일반 정리의 또 다른 따름정리는 공개 관점에서 동치인 구성에서 타입 규칙을 만족하는 같은 명령을 실행하면 두 실행이 같은 지시를
소비한다는 것이다. 두 지시열이 한 리스트의 접두 리스트라면 반드시 서로 같다. 아래에서 순차 합성을 다룰 때 이 성질을 쓴다. 두
실행이 지시열을 서로 다른 지점에서 나누었을 가능성을 처음부터 배제할 수는 없기 때문이다.
-/

theorem ct_well_typed_ideal_same_dirs {L LA : LabelMap} {c : Com}
    {s t s' t' : State} {m n m' n' : Mem} {b b₁ b₂ : Bool} {ds₁ ds₂ ds₁' ds₂' : List Direction}
    {os ps : List Observation} (hds : ds₁ ++ ds₁' = ds₂ ++ ds₂') (wt : CCTWellTyped L LA c)
    (heq : pub_equiv L s t) (hmem : b = false → pub_equiv LA m n)
    (h₁ : IdealEval L c s m b ds₁ s' m' b₁ os) (h₂ : IdealEval L c t n b ds₂ t' n' b₂ ps) :
    ds₁ = ds₂ ∧ ds₁' = ds₂' := by
  obtain ⟨_, _, _, hd⟩ :=
    ct_well_typed_ideal_noninterferent_general wt heq hmem (app_eq_prefix hds) h₁ h₂
  subst hd
  exact ⟨rfl, List.append_cancel_left hds⟩

/-!
이제 이상적 의미론이 추측 실행 상수 시간을 보장한다는 증명은 앞과 같은 방식으로 진행할 수 있다. CF 보안과 CCT 보안을 증명할
때처럼 순차 합성이 핵심인 경우이며, 위의 비간섭성 따름정리들로 처리한다.
-/

theorem ideal_spec_ct_secure {L LA : LabelMap} {c : Com}
    {s t s' t' : State} {m n m' n' : Mem} {b b₁ b₂ : Bool} {ds : List Direction}
    {os ps : List Observation} (wt : CCTWellTyped L LA c) (heq : pub_equiv L s t)
    (hmem : b = false → pub_equiv LA m n)
    (h₁ : IdealEval L c s m b ds s' m' b₁ os) (h₂ : IdealEval L c t n b ds t' n' b₂ ps) :
    os = ps := by
  generalize hds : ds = ds₂ at h₂
  induction h₁ generalizing t n t' n' b₂ ds₂ ps with
  | skip | assign => cases h₂; rfl
  | seq ha₁ _ iha ihb =>
    cases wt with
    | seq ta tb =>
      cases h₂ with
      | seq ha₂ hb₂ =>
        obtain ⟨hd, hd'⟩ := ct_well_typed_ideal_same_dirs hds ta heq hmem ha₁ ha₂
        subst hd
        obtain ⟨hs, hb, hm⟩ := ct_well_typed_ideal_noninterferent ta heq hmem ha₁ ha₂
        subst hb
        rw [iha ta heq hmem _ rfl ha₂, ihb tb hs hm _ hd' hb₂]
  | branch _ ih =>
    cases wt with
    | branch tb tc td =>
      cases h₂ with
      | branch r =>
        rw [← noninterferent_exp heq _ tb] at r ⊢
        rw [ih (by split <;> assumption) heq hmem _ (List.cons.inj hds).2 r]
      | branchForced => simp at hds
  | branchForced _ ih =>
    cases wt with
    | branch tb tc td =>
      cases h₂ with
      | branch => simp at hds
      | branchForced r =>
        rw [← noninterferent_exp heq _ tb] at r ⊢
        rw [ih (by split <;> assumption) heq (fun h => nomatch h) _ (List.cons.inj hds).2 r]
  | loop _ ih =>
    cases wt with
    | loop tb tc =>
      cases h₂ with
      | loop r => exact ih (.branch tb (.seq tc (.loop tb tc)) .skip) heq hmem _ hds r
  | load i hi | loadOut i hi =>
    cases wt with
    | load ti _ =>
      cases h₂ with
      | load j hj | loadOut j hj => rw [← hi, ← hj, noninterferent_exp heq _ ti]
  | store i hi | storeOut i hi =>
    cases wt with
    | store ti _ _ =>
      cases h₂ with
      | store j hj | storeOut j hj => rw [← hi, ← hj, noninterferent_exp heq _ ti]

/-!
오추측 없이 시작한 실행의 경우, 이 정리는 실행 관계로 이상적 의미론을 넣은 `spec_ct_secure`다.
-/

theorem ideal_eval_spec_ct_secure {L LA : LabelMap} {c : Com} (wt : CCTWellTyped L LA c) :
    spec_ct_secure (IdealEval L) L LA c :=
  fun _ _ _ _ _ _ _ _ _ _ _ _ _ heq hmem h₁ h₂ =>
    ideal_spec_ct_secure wt heq (fun _ => hmem) h₁ h₂

/-!
### 이상적 의미론에서 추측 실행 의미론으로 옮기는 컴파일러로서 `sel_slh`의 정확성

원래 장에서는 이제 `sel_slh`로 변환한 프로그램을 추측 실행 의미론에서 실행했을 때의 동작을 이상적 의미론이 정확히 나타낸다는
것을 증명한다. 이를 `sel_slh`에 대한 역방향 컴파일러 정확성 정리로 서술한다. 직관적으로는 다음과 같다.

```
<(s, m, b, ds)> =[ sel_slh L c ]=> <(s', m', b', os)> →
L |-i <(s, m, b, ds)> =[ c ]=> <(msf !-> s msf; s', m', b', os)>
```

`msf !-> s msf; s'` 부분은 추가 변수 `msf`를 처리한다. 강화된 프로그램은 잘못된 추측 여부를 이 변수에 기록하지만, 이상적
의미론은 비트로 그 여부를 직접 추적하므로 별도 변수가 필요 없다. 따라서 두 최종 상태는 `msf` 이외의 모든 변수에서 일치한다.
이상적 의미론에서 `c`가 실행되는 동안 `msf`는 초기값을 유지하므로, 두 상태를 비교할 때도 그 값을 초기값으로 되돌려 둔다.

_이 정리는 여기서 형식화하지 않는다._ 전제가 생략된 의미론에서의 실행이기 때문이다. 아래에서는 그 의미론이 등장하지 않는 부분을
Lean으로 옮기고, 증명이 어떻게 진행되는지 설명한다.

이하 `sel_slh`에 관한 모든 결과는 원래 명령 `c`가 `sel_slh` 변환에 쓰일 변수 `msf`를 사용하지 않는다고 가정한다. 이 조건을
재귀적 명제 두 개로 정의한다.
-/

def e_unused (x : String) : Exp → Prop
  | .num _ => True
  | .var y => y ≠ x
  | .bin _ a b => e_unused x a ∧ e_unused x b
  | .ctIf b t f => e_unused x b ∧ e_unused x t ∧ e_unused x f

def unused (x : String) : Com → Prop
  | .skip => True
  | .assign y e => y ≠ x ∧ e_unused x e
  | .seq a b => unused x a ∧ unused x b
  | .branch e a b => e_unused x e ∧ unused x a ∧ unused x b
  | .loop e a => e_unused x e ∧ unused x a
  | .load y _ i => y ≠ x ∧ e_unused x i
  | .store _ i e => e_unused x i ∧ e_unused x e

/-!
원래 장에서는 먼저 `sel_slh`가 변수 `msf`를 올바르게 갱신한다는 것을 증명한다. 비트 `b`가 켜져 있으면 `s msf`가 `1`이고
아니면 `0`일 때, `sel_slh L c`를 실행한 뒤의 `s' msf`와 `b'`도 같은 관계를 만족한다는 것이다.

명령이나 평가 유도에 대해 귀납하면 반복문의 경우를 증명하기에 귀납 가설이 충분히 강하지 않다. 반복문 규칙의 전제는 반복문을
조건문으로 한 단계 펼친 뒤 평가하는데, 그 본문에는 같은 반복문이 그대로 들어 있으므로 명령의 크기가 줄지 않는다. 게다가 강화된
반복문은 순차 합성이라서 유도를 나눈 조각도 원래 반복문과 맞아떨어지지 않는다. 반면 펼친 조건문을 실행하면 지시를 적어도 하나
소비하므로 지시열은 짧아진다. 그래서 명령 `c`의 크기와 지시열 `ds`의 길이를 합친 척도 `size`를 사용한다. 이 척도는 실제로
감소하므로 귀납에 쓸 수 있다. 역방향 컴파일러 정확성 증명에서도 같은 문제가 나오며 같은 방법으로 해결한다.

이 귀납을 준비하는 데 몇 가지가 필요하다. 먼저 척도 `size` 자체를 정의한다. 아래에서 관찰값의 리스트에도 쓸 것이므로 임의
타입의 리스트를 받게 한다.
-/

def com_size : Com → Nat
  | .seq a b => 1 + com_size a + com_size b
  | .branch _ a b => 1 + max (com_size a) (com_size b)
  | .loop _ a => 1 + com_size a
  | _ => 1

def size (c : Com) (ds : List α) : Nat := com_size c + ds.length

/-!
자연수에 대한 강한 귀납법(`Nat.strongRecOn`)을 써서 `size`에 대한 귀납 원리를 하나 증명해 두면 편리하다.
-/

theorem size_ind {P : Com → List α → Prop}
    (step : ∀ c ds, (∀ c' ds', size c' ds' < size c ds → P c' ds') → P c ds) :
    ∀ c ds, P c ds := by
  intro c ds
  generalize hn : size c ds = n
  induction n using Nat.strongRecOn generalizing c ds with
  | ind n ih =>
    apply step
    intro c' ds' hlt
    exact ih (size c' ds') (hn ▸ hlt) c' ds' rfl

/-!
다음은 `size_ind`에서 귀납 가설을 쓸 때마다 생기는 크기 감소 조건을 처리하는 도구다. 아래 보조정리는 이런 조건을 명령의
크기와 리스트의 길이에 관한 더 간단한 조건으로 나눈다.
-/

theorem size_decreasing {c₁ c₂ : Com} {ds₁ ds₂ : List α}
    (h : (com_size c₁ < com_size c₂ ∧ ds₁.length ≤ ds₂.length) ∨
      (com_size c₁ ≤ com_size c₂ ∧ ds₁.length < ds₂.length)) :
    size c₁ ds₁ < size c₂ ds₂ := by
  unfold size
  omega

/-!
Lean에서는 `omega`가 합과 `max`를 직접 다루므로 한 걸음 더 나아갈 수 있다. 다음 지역 전술은 `size c' ds' < size c ds` 형태의
목표를 자동으로 푼다. 척도를 펼치고 길이를 계산한 뒤 남은 산술은 `omega`에 맡긴다.
-/

local macro "size_auto" : tactic =>
  `(tactic| (simp only [size, com_size, List.length_append, List.length_cons, List.length_nil]
             omega))

example (e : Exp) (a b : Com) (d : Direction) (ds : List Direction) :
    size b ds < size (.branch e a b) (d :: ds) := by size_auto

/-!
#### 여기서 증명할 수 있는 것: 순차 실행에서의 정확성

이 귀납법을 `CTEval`만으로 서술할 수 있는 `sel_slh`의 성질에 적용해 보자. _오추측이 없을 때 강화는 프로그램의 동작을 바꾸지
않는다_는 성질이다. `msf`가 `0`에서 시작하면 강화된 프로그램의 모든 순차 실행은 원래 프로그램의 실행이기도 하다. 최종 상태,
메모리, 관찰값이 같고 `msf`는 끝에서도 `0`이다. 이번에는 척도에 들어가는 리스트가 관찰값의 리스트다. 펼친 조건문마다 관찰값이
하나 생기므로 이 리스트가 짧아진다. 반복문의 경우에서 앞서 설명한 점이 드러난다. 강화된 반복문의 나머지 부분을 다시 합치면
`sel_slh L (.loop e a)`의 더 작은 실행이 되어 귀납 가설을 적용할 수 있다.

이 정리는 추측 실행에 관해 아무것도 말하지 않는다. 추가한 코드가 순차 실행에 영향을 주지 않는다는 확인일 뿐 보안 정리는 아니다.
-/

theorem sel_slh_sequential {L : LabelMap} : ∀ (c : Com) (os : List Observation),
    ∀ {s s' : State} {m m' : Mem}, unused msf c → s msf = 0 →
      CTEval (sel_slh L c) s m s' m' os → s' msf = 0 ∧ CTEval c s m s' m' os := by
  apply size_ind
  intro c os ih s s' m m' hu hs h
  have hsame : update s msf 0 = s := hs ▸ update_same s msf
  cases c with
  | skip => cases h; exact ⟨hs, .skip⟩
  | assign x e =>
    cases h
    exact ⟨(update_neq _ _ (Ne.symm hu.1)).trans hs, .assign⟩
  | store a i e =>
    cases h with
    | store i hi hlen => exact ⟨hs, .store i hi hlen⟩
  | seq a b =>
    cases h with
    | seq ha hb =>
      obtain ⟨hmid, ha'⟩ := ih a _ (by size_auto) hu.1 hs ha
      obtain ⟨hend, hb'⟩ := ih b _ (by size_auto) hu.2 hmid hb
      exact ⟨hend, .seq ha' hb'⟩
  | branch e a b =>
    cases h with
    | branch h =>
      cases he : not_zero (eval s e) with
      | true =>
        simp only [he, ite_true] at h
        cases h with
        | seq hset h =>
          cases hset
          simp only [eval, he, ite_true, hs, hsame] at h
          obtain ⟨hend, h'⟩ := ih a _ (by size_auto) hu.2.1 hs h
          exact ⟨hend, he ▸ .branch (by rw [he]; exact h')⟩
      | false =>
        simp only [he, Bool.false_eq_true, ite_false] at h
        cases h with
        | seq hset h =>
          cases hset
          simp only [eval, he, hs, Bool.false_eq_true, ite_false, hsame] at h
          obtain ⟨hend, h'⟩ := ih b _ (by size_auto) hu.2.2 hs h
          exact ⟨hend, he ▸ .branch (by rw [he]; exact h')⟩
  | loop e a =>
    cases h with
    | seq hloop hset =>
      cases hloop with
      | loop h =>
        cases h with
        | branch h =>
          cases he : not_zero (eval s e) with
          | true =>
            simp only [he, ite_true] at h
            cases h with
            | seq hbody hrest =>
              cases hbody with
              | seq hflag hbody =>
                cases hflag
                simp only [eval, he, ite_true, hs, hsame] at hbody
                obtain ⟨hmid, hbody'⟩ := ih a _ (by size_auto) hu.2 hs hbody
                have hwhile : CTEval (sel_slh L (.loop e a)) _ _ _ _ _ := .seq hrest hset
                obtain ⟨hend, hwhile'⟩ := ih (.loop e a) _ (by size_auto) hu hmid hwhile
                refine ⟨hend, .loop ?_⟩
                have hr := CTEval.branch (s := s) (b := e) (d := .skip)
                  (by rw [he]; exact .seq hbody' hwhile')
                simpa [he] using hr
          | false =>
            simp only [he, Bool.false_eq_true, ite_false] at h
            cases h
            cases hset
            simp only [eval, he, hs, Bool.false_eq_true, ite_false, hsame, true_and]
            exact .loop (he ▸ .branch (by rw [he]; exact .skip))
  | load x a i =>
    by_cases hx : L x = .low
    · simp only [sel_slh, hx, ite_true] at h
      cases h with
      | seq hload hmask =>
        cases hload with
        | load i hi hlen =>
          cases hmask
          have hne := update_neq s ((m a)[i]?.getD 0) (Ne.symm hu.1)
          have hmaskval : ∀ v, eval (update s x v)
              (.ctIf (.ne (.var msf) (.num 0)) (.num 0) (.var x)) = v := by
            intro v
            simp [eval, update_neq s v (Ne.symm hu.1), hs, update_eq, eval_binop,
              bool_to_nat, not_zero]
          rw [hmaskval, update_shadow]
          exact ⟨hne.trans hs, .load i hi hlen⟩
    · simp only [sel_slh, hx, ite_false] at h
      cases h with
      | load i hi hlen => exact ⟨(update_neq _ _ (Ne.symm hu.1)).trans hs, .load i hi hlen⟩

/-!
#### 사용하지 않는 변수

역방향 컴파일러 정확성을 증명하려면 보조정리가 몇 개 더 필요하다. 프로그램에서 사용하지 않는 변수의 값을 바꾸어도 식의 평가와
이상적 실행에는 영향이 없다는 정리들이다. 이를 `msf`에 적용해, 강화된 프로그램만 `msf`를 갱신하고 원래 프로그램은 이를 건드리지
않는 차이를 처리한다. 이상적 의미론에만 관한 정리이므로 여기서 증명할 수 있다.
-/

theorem eval_unused_update {x : String} {e : Exp} (s : State) (n : Nat) (h : e_unused x e) :
    eval (update s x n) e = eval s e := by
  induction e with
  | num => rfl
  | var y => exact update_neq s n h
  | bin o a b iha ihb => simp only [eval, iha h.1, ihb h.2]
  | ctIf b t f ihb iht ihf => simp only [eval, ihb h.1, iht h.2.1, ihf h.2.2]

theorem ideal_unused_overwrite {L : LabelMap} {c : Com} {s s' : State} {m m' : Mem} {b b' : Bool}
    {ds : List Direction} {os : List Observation} {x : String} (n : Nat) (hu : unused x c)
    (h : IdealEval L c s m b ds s' m' b' os) :
    IdealEval L c (update s x n) m b ds (update s' x n) m' b' os := by
  induction h with
  | skip => exact .skip
  | @assign y e s =>
    rw [update_permute _ _ _ hu.1, ← eval_unused_update s n hu.2]
    exact .assign
  | seq _ _ iha ihb => exact .seq (iha hu.1) (ihb hu.2)
  | @branch s e _ _ _ _ _ _ _ _ _ _ ih =>
    have h := ih (by split; exact hu.2.1; exact hu.2.2)
    rw [← eval_unused_update s n hu.1] at h ⊢
    exact .branch h
  | @branchForced s e _ _ _ _ _ _ _ _ _ ih =>
    have h := ih (by split; exact hu.2.2; exact hu.2.1)
    rw [← eval_unused_update s n hu.1] at h ⊢
    exact .branchForced h
  | loop _ ih => exact .loop (ih ⟨hu.1, ⟨hu.2, hu.1, hu.2⟩, trivial⟩)
  | load i hi hlen =>
    rw [update_permute _ _ _ hu.1]
    exact .load i ((eval_unused_update _ n hu.2).trans hi) hlen
  | loadOut i hi hlen hlen' =>
    rw [update_permute _ _ _ hu.1]
    exact .loadOut i ((eval_unused_update _ n hu.2).trans hi) hlen hlen'
  | @store _ s _ _ _ e i hi hlen =>
    rw [← eval_unused_update s n hu.2]
    exact .store i ((eval_unused_update _ n hu.1).trans hi) hlen
  | @storeOut s _ _ _ _ e _ i hi hlen hlen' =>
    rw [← eval_unused_update s n hu.2]
    exact .storeOut i ((eval_unused_update _ n hu.1).trans hi) hlen hlen'

theorem ideal_unused_update {L : LabelMap} {c : Com} {s s' : State} {m m' : Mem} {b b' : Bool}
    {ds : List Direction} {os : List Observation} {x : String} {n : Nat} (hu : unused x c)
    (h : IdealEval L c (update s x n) m b ds (update s' x n) m' b' os) :
    IdealEval L c s m b ds (update s' x (s x)) m' b' os := by
  have h' := ideal_unused_overwrite (s x) hu h
  rwa [update_shadow, update_shadow, update_same] at h'

theorem ideal_unused_update_rev {L : LabelMap} {c : Com} {s s' : State} {m m' : Mem} {b b' : Bool}
    {ds : List Direction} {os : List Observation} {x : String} (n : Nat) (hu : unused x c)
    (h : IdealEval L c s m b ds (update s' x (s x)) m' b' os) :
    IdealEval L c (update s x n) m b ds (update s' x n) m' b' os := by
  have h' := ideal_unused_overwrite n hu h
  rwa [update_shadow] at h'

/-!
역방향 컴파일러 정확성도 앞과 같은 이유로 `size_ind`를 써서 증명한다. 원래 프로그램의 각 구문에 대해 `sel_slh`가 생성하는
코드를 계산하고, 그 코드의 실행을 역산해 구성 요소의 실행으로 나눈다. 그런 다음 이 조각들로 원래 프로그램의 이상적 실행을
구성한다. 이때 중요한 불변식은 비트 `b`가 켜져 있으면 `s msf`가 `1`이고 아니면 `0`이라는 전제다. `msf`가 오추측 비트와
일치하면 강화된 프로그램의 마스킹(`(msf <> 0) ? 0 : x`)과 이상적 의미론에 내장한 마스킹의 결과가 같다. 순차 합성 때문에 강화된
프로그램의 앞부분을 이미 실행한 경우에는 `msf`에 관한 첫 보조정리를 사용해 중간 상태에서도 이 불변식이 성립함을 보인다. 그러면
나머지 프로그램에 귀납 가설을 적용할 수 있다.

생략된 의미론에 관한 것이라 글로만 남는 두 명제를 정리하면 다음과 같다. 둘 다 `unused msf c`와
`s msf = (if b then 1 else 0)`을 가정한다.

```
sel_slh_flag:
  <(s, m, b, ds)> =[ sel_slh L c ]=> <(s', m', b', os)> →
  s' msf = (if b' then 1 else 0)

sel_slh_compiler_correctness:
  <(s, m, b, ds)> =[ sel_slh L c ]=> <(s', m', b', os)> →
  L |-i <(s, m, b, ds)> =[ c ]=> <(msf !-> s msf; s', m', b', os)>
```

### 선택적 SLH가 보장하는 추측 실행 상수 시간 보안

마지막으로 컴파일러 정확성과 이상적 의미론의 `spec_ct_secure`를 합치면 `sel_slh`로 변환한 프로그램에 대한 `spec_ct_secure`를
얻는다. Lean에서는 이 마지막 단계를 _임의의_ 실행 관계 `Run`에 대해 서술하고 컴파일러 정확성을 명시적인 가정으로 둘 수 있다.
`SelSLHCorrect Run L c`는 `sel_slh_compiler_correctness`에서 추측 실행 의미론 자리에 `Run`을 넣은 명제다.
-/

def SelSLHCorrect (Run : SpecRun Direction) (L : LabelMap) (c : Com) : Prop :=
  ∀ s m (b : Bool) ds s' m' b' os, unused msf c → s msf = (if b then 1 else 0) →
    Run (sel_slh L c) s m b ds s' m' b' os →
    IdealEval L c s m b ds (update s' msf (s msf)) m' b' os

/-!
따라서 다음 정리는 `sel_slh_spec_ct_secure`의 _조건부_ 버전이다. 컴파일러 정확성만 알면 더 필요한 것이 없음을 보여 주지만,
추측 실행 의미론에 대한 가정 `correct`를 이 파일에서 증명하지는 않는다.
-/

theorem sel_slh_spec_ct_secure_of_correct {Run : SpecRun Direction} {L LA : LabelMap} {c : Com}
    (correct : SelSLHCorrect Run L c) {s t s' t' : State} {m n m' n' : Mem} {b₁ b₂ : Bool}
    {os ps : List Observation} {ds : List Direction} (wt : CCTWellTyped L LA c)
    (hu : unused msf c) (hs : s msf = 0) (ht : t msf = 0)
    (heq : pub_equiv L s t) (hmem : pub_equiv LA m n)
    (h₁ : Run (sel_slh L c) s m false ds s' m' b₁ os)
    (h₂ : Run (sel_slh L c) t n false ds t' n' b₂ ps) : os = ps :=
  ideal_spec_ct_secure wt heq (fun _ => hmem)
    (correct _ _ false _ _ _ _ _ hu hs h₁) (correct _ _ false _ _ _ _ _ hu ht h₂)

/-!
### 연구 수준에 이른 선택적 SLH의 형식화

원래 장은 지금까지 살펴본 개념을 사용해 연구 논문 「Spectre Declassified」([Shivakumar et al 2023a], `ch05_Bib` 참고)의
핵심을 기계로 검증할 수 있게 형식화한다.

그 형식화는 더 강한 SLH 변형을 사용해 CCT 원칙을 전제하지 않고도 _임의의_ 프로그램의 보안을 개선하는 두 후속 연구의 바탕이
되었다.

  - 더 강한 SLH 변형([Zhang et al 2023], `ch05_Bib` 참고)을 형식화하고 상대적 보안성을 증명했다. 강화된 프로그램이 추측
    실행에서 유출하는 정보는 원래 프로그램이 순차 실행에서 유출하는 정보를 넘지 않아야 한다. 다만 모든 곳에 방어를 적용하면
    느려질 수 있으므로 적용 지점을 선별하는 방법은 여전히 유용하다([Baumann et al 2025], `ch05_Bib` 참고).
  - SLH를 바탕으로 추측 실행 중의 제어 흐름 탈취(Spectre BTB 및 RSB)에 대응하는 방어 기법도 개발했다([Baumann et al
    2026], `ch05_Bib` 참고).

> [구체적인 추측 실행 재현 예제 또는 실행 모델이 포함된 구간 생략]
>
> _장의 마지막 구간은 생략했다._
-/

end SoftwareFoundation.SECF.SpecCT
