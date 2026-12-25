import SoftwareFoundation.«06_SLF».ch05_Triples

/-!
# 항의 구문별 추론 규칙
-/

namespace SLF.Rules

open SLF.Triples SLF.Hprop SLF.Himpl

/-!
## 기본 내용

이 장에서는 분리 논리에서 아직 다루지 않은 규칙, 즉 각 언어 구문과 기본 연산을 다루는 추론 규칙을 확립한다. 모두
`triple` 술어로 표현하며, 앞 장(`Triples`)에서 도입한 `Eval` 술어의 형식 의미론을 바탕으로 증명한다. 이 장을 읽는
동안에는 다음 `triple`의 정의를 염두에 두자.

```lean
def triple (t : Term) (H : HProp Val) (Q : Post) := ∀ s, H s → Eval s t Q
```

따라서 트리플의 증명은 상태 `s`와, `s`가 사전조건을 만족한다는 증명 `hs`를 받는 함수다. 아래 규칙은 대부분 이런
함수로 증명하며, 함수 본문에서는 대응하는 `Eval` 규칙을 적용한다.

추론 규칙을 확립한 다음에는 규칙을 직접 적용해 구체적인 프로그램을 증명한다. 이 예제를 보면 검증 증명마다 되풀이되는
패턴이 드러난다. 뒤의 장들에서 추가 장치를 도입하는 것도 이 지루한 반복을 피하기 위해서다.
-/

/-!
### 항 생성자의 규칙

#### 순차 실행

순차 실행 `t₁; t₂`의 분리 논리 추론 규칙은 호어 논리의 규칙과 본질적으로 같다. 아래 규칙의 밑줄은 `t₁`이 내놓는 값이
순차 실행의 의미에 관여하지 않는다는 뜻이다. `Eval.seq` 규칙에도 이 점이 반영되어 있다.

```
{P} t₁ {fun _ => I}     {I} t₂ {Q}
----------------------------------
         {P} (t₁; t₂) {Q}
```

#### 연습문제: 별 2개, 표준, 특히 유용 (triple_seq)

`triple`의 정의를 펼치고 `Eval.seq`를 사용해 `triple_seq`를 증명하라.
-/

theorem triple_seq {a b P Q} {I : HProp Val}
    (first : triple a P (fun _ => I)) (next : triple b I Q) :
    triple (.seq a b) P Q :=
  fun s hs => Eval.seq (first s hs) (fun _ h hi => next h hi)

/-!
#### let 바인딩

다음은 let 바인딩의 추론 규칙이다. 이번에도 분리 논리에만 있는 특징은 없으며 호어 논리의 규칙과 정확히 같다. let
바인딩 `let x = t₁ in t₂`의 규칙을 비형식적으로 쓰면 다음과 같다.

```
{P} t₁ {R}     (∀ x, {R x} t₂ {Q})
----------------------------------
    {P} (let x = t₁ in t₂) {Q}
```

하지만 이 표기는 `let x = t₁ in t₂`의 프로그램 변수 `x`와 전칭 양화된 Lean 값을 가리키는 `x`를 혼동하게 한다. 정확한
규칙에서는 프로그램 변수 `x`를 `∀ v : Val`로 양화한 값으로 치환한다.

```
{P} t₁ {R}     (∀ v, {R v} (subst x v t₂) {Q})
----------------------------------------------
          {P} (let x = t₁ in t₂) {Q}
```

따라서 Lean으로 작성한 명제는 다음과 같다.
-/

theorem triple_let {x a b P Q} {R : Post} (first : triple a P R)
    (next : ∀ v, triple (subst x v b) (R v) Q) : triple (.letE x a b) P Q :=
  fun s hs => Eval.letE (first s hs) (fun v h hr => next v h hr)

/-!
실제 증명에서 `triple_let`을 적용하면 두 번째 하위 목표는 가령 `∀ v, triple (subst "a" v rest) (R v) Q` 형태가 된다.
여기서 `"a"`는 원래 소스 코드의 let 바인딩으로 묶은 프로그램 변수의 이름이다. 보통 이 시점에 `intro a`를 써서
`Val` 타입의 Lean 변수를 소스 코드와 같은 이름으로 도입한다. 그러면 `triple (subst "a" a rest) (R a) Q`를 얻는다. 이제
`simp [subst]`를 쓰면 치환이 계산되어, 프로그램 변수 `"a"`가 자유롭게 나타나는 모든 자리가 Lean 변수 `a`로 바뀐다.
뒤에서 `triple_incr`를 증명하면서 이 과정을 살펴본다.

#### 조건문

조건문의 규칙 역시 호어 논리에서와 정확히 같다.

```
b = true → {P} t {Q}     b = false → {P} e {Q}
----------------------------------------------
        {P} (if b then t else e) {Q}
```

#### 연습문제: 별 2개, 표준, 특히 유용 (triple_if_case)

`triple`의 정의를 펼치고 `Eval.ite`를 사용해 `triple_if_case`를 증명하라. 힌트: `cases b with`로 경우를 나누어라.
-/

theorem triple_if_case (b : Bool) {t e P Q} (yes : b = true → triple t P Q)
    (no : b = false → triple e P Q) : triple (.ite (.val (.bool b)) t e) P Q := by
  cases b with
  | false => exact fun s hs => Eval.ite (no rfl s hs)
  | true => exact fun s hs => Eval.ite (yes rfl s hs)

/-!
`Eval.ite`에서처럼 Lean의 조건식을 사용하면 if 문의 규칙에 있는 두 전제를 하나로 합칠 수 있다.
-/

theorem triple_if (b : Bool) {t e P Q} (h : triple (if b then t else e) P Q) :
    triple (.ite (.val (.bool b)) t e) P Q := fun s hs => Eval.ite (h s hs)

/-!
#### 값

값 `v`의 동작은 빈 사전조건과 ‘힙이 비어 있고 반환값 `r`이 `v`와 같다’는 사후조건을 갖는 트리플로 명세할 수 있다.
형식적으로 쓰면 다음과 같다.

```
------------------------------------
{hempty} v {fun r => hpure (r = v)}
```

실제로는 임의의 사전조건 `P`와 사후조건 `Q`에 대해 결론이 `{P} v {Q}` 형태인 판단을 쓰는 편이 더 편리하다.

```
himpl P (Q v)
-------------
  {P} v {Q}
```

아래 첫 정리가 이 규칙이다. 둘째 정리 `triple_val`은 사전조건이 `Q v` 자체인 특수한 경우다.
-/

theorem triple_val_of_entails (v : Val) {P : HProp Val} {Q : Post}
    (h : SLF.Himpl.himpl P (Q v)) : triple (.val v) P Q := fun s hs => Eval.val (h s hs)

theorem triple_val (v : Val) (Q : Post) : triple (.val v) (Q v) Q := fun _ hv => Eval.val hv

/-!
처음 보면 `triple_val_of_entails`가 ‘최소한의’ 규칙 `{hempty} v {fun r => hpure (r = v)}`와 왜 동치인지 분명하지 않을 수
있다. 두 규칙이 동치임을 증명해 보자.

#### 연습문제: 별 1개, 표준, 특히 유용 (triple_val_minimal)

`triple_val_of_entails`에서 값에 대한 첫 번째 규칙을 유도할 수 있음을 증명하라. 힌트: 함의 `himpl P Q`는 힙과 그 힙이
`P`를 만족한다는 증명을 받는 함수다. (아래에 적힌 증명은 `Eval.val`을 직접 사용한다. 이 규칙을 쓰는 증명을 찾아보라.)
-/

theorem triple_val_minimal (v : Val) : triple (.val v) hempty (fun r => hpure (r = v)) :=
  fun _ hs => Eval.val ⟨hs, rfl⟩

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (triple_val')

이번에는 반대로 `triple_val_minimal`에서 일반적인 규칙을 유도할 수 있음을 증명하라. 구체적인 목표는 `triple`의 정의를
펼치지 않고 `triple_val'`를 증명하는 것이다. `triple_conseq_frame`과 `triple_val_minimal`을 사용하고, 함의를 증명할
때는 `hstar_hempty_l`, `himpl_refl`, `himpl_hstar_hpure_l`을 사용하라. (아래에 적힌 증명은 정의를 펼치므로 바꾸어야
한다.)
-/

theorem triple_val' (v : Val) {P : HProp Val} {Q : Post} (pre : SLF.Himpl.himpl P (Q v)) :
    triple (.val v) P Q := fun s hs => Eval.val (pre s hs)

/-!
#### 연습문제: 별 4개, 표준, 특히 유용 (triple_let_val)

`let x = v in b`처럼 let 바인딩의 인자가 이미 값인 항을 생각해 보자. 다음 형태의 추론 규칙을 작성하고 증명하라.

```lean
theorem triple_let_val {x v b P Q} ... : triple (.letE x (.val v) b) P Q
```
-/

/-!
#### 함수 정의

앞 장에서 구분한 `Val.fn x t`와 `Term.fn x t`를 떠올려 보자. 전자는 닫힌 값이고 후자는 자유 변수를 포함할 수 있는
항이다. 프로그램 평가가 `Term.fn`에 도달했을 때는 모든 자유 변수가 이미 값으로 치환되어 있어야 한다. 이때 `Eval.fn`
규칙이 `Term.fn`을 `Val.fn`으로 바꾼다.

프로그램 논리에서도 이 전이에 대응하는 규칙이 필요하다. 값에 대한 규칙과 마찬가지로 두 가지 방식으로 쓸 수 있다.
첫 번째는 빈 사전조건을 사용하는 것이다.

```
-----------------------------------------------------
{hempty} (Term.fn x t) {fun r => hpure (r = .fn x t)}
```

두 번째 방식은 `P`와 `Q`에 제약을 두지 않고 결론을 `{P} (Term.fn x t) {Q}` 형태로 쓰는 것이다. 이 편이 실제로 쓰기
편하며, 이렇게 얻은 규칙 `triple_fun_of_entails`의 구조는 `triple_val_of_entails`와 비슷하다. `triple_fun`은 이번에도
사전조건이 값을 대입한 사후조건 자체인 특수한 경우다.
-/

theorem triple_fun_of_entails (x : String) (t : Term) {P : HProp Val} {Q : Post}
    (h : SLF.Himpl.himpl P (Q (.fn x t))) : triple (.fn x t) P Q :=
  fun s hs => Eval.fn (h s hs)

theorem triple_fun (x : String) (t : Term) (Q : Post) : triple (.fn x t) (Q (.fn x t)) Q :=
  fun _ hv => Eval.fn hv

/-!
이 함수 추론 규칙은 재귀 함수로 일반화된다. 재귀 함수를 기술하는 항은 `Term.fix f x t`로 쓰며 대응하는 값은
`Val.fix f x t`로 쓴다.
-/

theorem triple_fix_of_entails (f x : String) (t : Term) {P : HProp Val} {Q : Post}
    (h : SLF.Himpl.himpl P (Q (.fix f x t))) : triple (.fix f x t) P Q :=
  fun s hs => Eval.fix (h s hs)

theorem triple_fix (f x : String) (t : Term) (Q : Post) :
    triple (.fix f x t) (Q (.fix f x t)) Q := fun _ hv => Eval.fix hv

/-!
#### 함수 호출

마지막으로 함수 적용을 다루는 추론 규칙이 필요하다. 적용식 `.app (.val f) (.val v)`에서 `f`가 함수, 즉 `Val.fn x t`
형태라고 가정하자. 베타 축약 규칙에 따르면 이 적용식과 `subst x v t`의 의미는 같다. 따라서 추론 규칙은 다음과 같다.

```
f = Val.fn x t     {P} (subst x v t) {Q}
----------------------------------------
   {P} (.app (.val f) (.val v)) {Q}
```

이 규칙을 적용하려면 `f`가 어떤 값인지 알아야 한다. 특히 `f`가 프로그램 변수이거나 구체적으로 주어지지 않은 프로그램
값이면 안 된다. 조금 더 자세히 살펴보자.

  - 원래 소스 코드에서 함수 자리가 프로그램 변수, 즉 `Term.var`였다면 함수 호출에 도달할 때까지는 그 변수가 `Val` 타입의
    Lean 값이나 변수로 치환되어 있어야 한다. 그렇지 않으면 어떤 바인딩에도 연결되지 않은 자유 변수가 남는다.
  - `f`가 `Val` 타입의 Lean 변수인데 `f = Val.fn x t` 형태의 가정이 없다면, 앞선 추론 과정에서 함수 `f`에 대한 명세
    보조정리를 이미 얻었을 가능성이 크다. 이 경우에는 대개 위 규칙을 적용할 수 없다. 대신 `f`의 명세 보조정리를 적용한다.
    그 결론은 `{..} (.app (.val f) ..) {..}` 형태여서 현재 증명 목표와 들어맞을 것이다.

이제 코드를 알고 있는 구체적인 함수에 대해 트리플을 증명하는 경우로 돌아가자. Lean 명제에서는 등식을 쓰는 대신 결론에
`Val.fn x t`를 직접 적는다. 함수가 아래의 `incr`처럼 정의로 주어지면 `apply`가 알아서 정의를 펼쳐 `x`와 `t`를 찾는다.
-/

theorem triple_app_fun {x t v P Q} (h : triple (subst x v t) P Q) :
    triple (.app (.val (.fn x t)) (.val v)) P Q := fun s hs => Eval.appFn (h s hs)

/-!
재귀 함수의 베타 축약에 대응하는 추론 규칙에서는 치환을 _두 번_ 한다. 먼저 본문에서 재귀적으로 등장하는 함수 이름을
치환하고, 그다음 호출에 넘긴 인자를 매개변수 자리에 치환한다.
-/

theorem triple_app_fix {f x t v P Q} (h : triple (subst x v (subst f (.fix f x t) t)) P Q) :
    triple (.app (.val (.fix f x t)) (.val v)) P Q := fun s hs => Eval.appFix (h s hs)

/-!
이로써 항의 구문별 추론 규칙을 모두 살펴보았다. 실제 프로그램을 검증하려면 기본 연산의 명세도 필요하다. 산술 연산부터
살펴보고, 그다음에 힙을 조작하는 연산을 다룬다.
-/

/-!
### 기본 산술 연산

#### 덧셈

두 정수의 덧셈 `binary .add (.val (.int x)) (.val (.int y))`를 생각해 보자. 정의를 펼치면
`.app (.app (.val (.prim .add)) (.val (.int x))) (.val (.int y))`가 된다.

덧셈은 빈 상태에서도 실행할 수 있다. 상태를 바꾸지 않고 값 `.int (x + y)`를 반환한다. 옴니 큰걸음(omni-big-step) 방식의
평가 규칙을 떠올려 보자. 여기서는 정수 인자를 명시적으로 받는 이름을 따로 붙였다.
-/

theorem eval_add {s} (x y : Int) {Q : Post} (h : Q (.int (x + y)) s) :
    Eval s (binary .add (.val (.int x)) (.val (.int y))) Q := Eval.add h

/-!
아래 명세에서 사전조건은 `hempty`이다. 사후조건은 `Val` 타입의 반환값에 `v`라는 이름을 붙이고 그 값이 `.int (x + y)`와
같다고 명시한다.
-/

theorem triple_add (x y : Int) : triple (binary .add (.val (.int x)) (.val (.int y))) hempty
    (fun v => hpure (v = .int (x + y))) := fun _ hs => Eval.add ⟨hs, rfl⟩

/-!
덧셈처럼 간단한 함수라면 아래와 같이 `himpl P (Q v)` 형태의 함의를 두어 `triple_val_of_entails`와 비슷한 명세를 작성할 수도
있다.
-/

theorem triple_add' (x y : Int) {P : HProp Val} {Q : Post}
    (pre : SLF.Himpl.himpl P (Q (.int (x + y)))) :
    triple (binary .add (.val (.int x)) (.val (.int y))) P Q :=
  fun s hs => Eval.add (pre s hs)

/-!
이 형태가 새로운 내용을 더하지는 않는다. 사전조건 `P` 전체를 프레임으로 삼으면 귀결-프레임 규칙으로 `triple_add`에서 유도할
수 있다.
-/

example (x y : Int) {P : HProp Val} {Q : Post} (pre : himpl P (Q (.int (x + y)))) :
    triple (binary .add (.val (.int x)) (.val (.int y))) P Q := by
  apply triple_conseq_frame (P₂ := P) (triple_add x y)
  · rw [hstar_hempty_l]
    exact himpl_refl P
  · intro r
    apply himpl_hstar_hpure_l
    rintro rfl
    exact pre

/-!
하지만 이 방식은 사전조건이 비어 있지 않은 복잡한 함수에는 잘 맞지 않는다. 그래서 함수의 명세를 작성할 때는 관례상 ‘최소
메모리 범위 명세(minimal footprint specification)’를 사용한다. 사전조건에 함수가 접근해야 하는 범위까지만 기술하는
방식이다. 예를 들어 보자.

  - `add` 연산은 메모리 상태에 접근하지 않으므로 사전조건을 `hempty`로 두어야 한다.
  - 참조에 대한 `get` 연산은 셀 하나에만 접근하므로 `hsingle p v` 형태의 사전조건을 사용해야 한다.
  - 가변 연결 리스트의 길이를 구하는 연산은 그 리스트 하나를 순회하므로 `MList xs p` 형태의 사전조건을 사용해야 한다. 이
    술어는 `Repr` 장에서 정의한다.

복잡한 명세를 피하기 위해 함수의 사전조건에 실제로 접근하는 범위보다 넓은 범위를 기술하는 경우도 있다. 예를 들어 주소
`p`의 가변 리스트에서 값 `v`가 처음 나타나는 인덱스를 반환하는 함수라면, 대개 연결 리스트 전체를 나타내는 `MList xs p`를
사전조건으로 쓴다. 값 `v`가 든 첫 셀에 이르는 가장 짧은 접두 부분만을 기술하는 사전조건은 굳이 쓰지 않는다.

#### 나눗셈

나눗셈 연산의 명세도 비슷하지만 제수 `y`가 0이 아니어야 한다는 조건이 추가된다. 이 조건 `y ≠ 0`은 평가 규칙과 추론 규칙
양쪽에 나타난다.
-/

theorem eval_div {s} (x y : Int) {Q : Post} (hy : y ≠ 0) (h : Q (.int (x.tdiv y)) s) :
    Eval s (binary .div (.val (.int x)) (.val (.int y))) Q := Eval.div hy h

theorem triple_div (x y : Int) (hy : y ≠ 0) :
    triple (binary .div (.val (.int x)) (.val (.int y))) hempty
      (fun v => hpure (v = .int (x.tdiv y))) := fun _ hs => Eval.div hy ⟨hs, rfl⟩

/-!
정수에 대한 다른 연산에는 추가 조건이 필요하지 않다. 이 장 끝에서 팩토리얼 함수를 검증할 때 쓰는 세 가지만 적어 둔다.
-/

theorem triple_sub (x y : Int) : triple (binary .sub (.val (.int x)) (.val (.int y))) hempty
    (fun r => hpure (r = .int (x - y))) := fun _ hs => Eval.sub ⟨hs, rfl⟩

theorem triple_mul (x y : Int) : triple (binary .mul (.val (.int x)) (.val (.int y))) hempty
    (fun r => hpure (r = .int (x * y))) := fun _ hs => Eval.mul ⟨hs, rfl⟩

theorem triple_le (x y : Int) : triple (binary .le (.val (.int x)) (.val (.int y))) hempty
    (fun r => hpure (r = .bool (decide (x ≤ y)))) := fun _ hs => Eval.le ⟨hs, rfl⟩

/-!
#### 난수 생성

`unary .rand (.val (.int n))`의 평가는 비결정성을 포함한다는 점에서 특히 흥미롭다. `0 < n`이라 가정하면 반환값은
`0 ≤ x < n` 범위에 있는 어떤 `x`라도 될 수 있다. 이 항에 대한 옴니 큰걸음 판단은 반환될 수 있는 모든 정수 `x`에 대해
`Q (.int x) s`가 성립한다는 뜻을 담아야 한다. 이 조건은 `∀ x, 0 ≤ x → x < n → Q (.int x) s`로 표현한다.
-/

theorem eval_rand {s} (n : Int) {Q : Post} (hn : 0 < n)
    (h : ∀ x, 0 ≤ x → x < n → Q (.int x) s) : Eval s (unary .rand (.val (.int n))) Q := Eval.rand hn h

/-!
난수 생성기의 트리플에 쓰인 사후조건은 반환값 `v`가 `0 ≤ x < n` 범위에 있는 정수 `x`를 나타낸다고 명시한다.

#### 연습문제: 별 2개, 표준, 특히 유용 (triple_rand)

난수 생성기 호출의 추론 규칙을 증명하라.
-/

theorem triple_rand (n : Int) (hn : 0 < n) : triple (unary .rand (.val (.int n))) hempty
    (fun v => hpure (∃ x : Int, v = .int x ∧ 0 ≤ x ∧ x < n)) :=
  fun _ hs => Eval.rand hn (fun x hx hx' => ⟨hs, x, rfl, hx, hx'⟩)

/-!
### 힙을 조작하는 기본 연산

`alloc`, `get`, `set`, `free` 연산의 트리플을 증명하려면 일부 기본 힙 술어의 정의에 관해 추론해야 한다. `Hprop` 장의 도입
및 제거 보조정리가 이를 기술한다. 예를 들어 `hsingle_intro`는 `hsingle p v (Heap.single p v)`를 증명하고, `hsingle_inv`는
`hsingle p v s`에서 등식 `s = Heap.single p v`를 꺼낸다. 아래 증명들은 `change ... at hs`로 이 등식을 얻는다.
`hsingle p v s`의 정의가 바로 이 등식이기 때문에 가능하다. 그다음 `subst s`로 치환한다. `hstar (hpure p) P h ↔ p ∧ P h`를
보이는 보조정리 `hstar_hpure_l`도 여러 번 사용할 것이다.

#### 할당

연산 `alloc`을 `v`에 적용하면 값 `v`가 담긴 셀을 할당한다. 이 호출은 현재 상태에 어떤 값이 들어 있는지에 의존하지 않는다.
어떤 위치 `p`에 새 셀 하나를 추가해 상태를 확장하고 그 셀에 `v`를 저장한다. 새 셀은 힙 술어 `hsingle p v`로 기술한다. 평가
결과는 `.loc p`이므로 반환값을 `r`이라 하면 어떤 `p`에 대해 `r = .loc p`이다. 아래 명세의 사후조건에서 위치 `p`를 어떻게
존재 양화하는지 살펴보자.
-/

theorem triple_ref (v : Val) : triple (unary .alloc (.val v)) hempty
    (fun r h => ∃ p, r = .loc p ∧ hsingle p v h) := by
  intro s hs
  change s = Heap.empty at hs
  subst s
  exact Eval.alloc (fun p _ => ⟨p, rfl, rfl⟩)

/-!
이 사후조건은 힙 `h`에 대한 평범한 존재 명제와 연언으로 쓰여 있다. 여기에 추출 규칙 `triple_hexists`와 `triple_hpure`를
적용하려면 같은 명세를 `hexists`, `hstar`, `hpure`로 표현해야 한다. 보조정리 `hstar_hpure_l`로 두 형태를 서로 바꿀 수 있다.
-/

theorem triple_ref_star (v : Val) : triple (unary .alloc (.val v)) hempty
    (fun r => hexists fun p => hstar (hpure (r = .loc p)) (hsingle p v)) :=
  triple_conseq (triple_ref v) (himpl_refl _)
    (fun _ h ⟨p, hr⟩ => ⟨p, (hstar_hpure_l _ _ h).mpr hr⟩)

/-!
‘결과는 어떤 주소 `p`이고 상태는 `P p`를 만족한다’는 형태의 사후조건은 자주 나오므로 `locPost P`라는 이름을 붙인다. 이를
쓰면 `alloc`의 명세가 더 간결해진다. 정의에서는 존재 한정사 대신 반환값에 대한 패턴 매칭을 사용한다. 두 방식에 차이가 없음은
보조정리 `locPost_eq_hexists`가 보여 준다.
-/

def locPost (P : Nat → HProp Val) : Post
  | .loc p => P p
  | _ => hpure False

theorem locPost_eq_hexists (P : Nat → HProp Val) :
    locPost P = fun r => hexists fun p => hstar (hpure (r = .loc p)) (P p) := by
  apply qprop_eq
  intro r h
  constructor
  · intro hr
    cases r with
    | loc p => exact ⟨p, (hstar_hpure_l _ _ h).mpr ⟨rfl, hr⟩⟩
    | _ => exact hr.2.elim
  · rintro ⟨p, hp⟩
    obtain ⟨rfl, hh⟩ := (hstar_hpure_l _ _ h).mp hp
    exact hh

theorem triple_ref' (v : Val) : triple (unary .alloc (.val v)) hempty (locPost (fun p => hsingle p v)) := by
  intro s hs
  change s = Heap.empty at hs
  subst s
  exact Eval.alloc (fun _ _ => rfl)

/-!
#### 해제

`free`는 주어진 주소의 셀을 해제하는 연산이다. 인자가 `.loc p`인 호출은 `hsingle p v`로 기술되는 상태에서 안전하게
실행된다. 실행 후에는 상태가 비어 있으며, `r`이라고 이름 붙인 반환값은 유닛값이다.

#### 연습문제: 별 2개, 표준, 특히 유용 (triple_free')

셀 하나를 해제하는 연산의 추론 규칙을 증명하라. 힌트: `simp [Heap.single, Heap.write]`는 셀 하나짜리 힙에서 주어진 주소의
내용을 계산하고, `Heap.ext_lookup`은 힙 사이의 등식을 조회 결과에 대한 등식으로 바꾼다.
-/

theorem triple_free' (p : Nat) (v : Val) : triple (unary .free (.val (.loc p))) (hsingle p v)
    (fun r => hpure (r = .unit)) := by
  intro s hs
  change s = Heap.single p v at hs
  subst s
  apply Eval.free (old := v)
  · simp [Heap.single, Heap.write]
  · refine ⟨Heap.ext_lookup ?_, rfl⟩
    intro i
    by_cases e : i = p <;> simp [Heap.single, Heap.write, Heap.empty, e]

/-!
실제로는 `r = .unit`이라는 정보가 대개 필요하지 않으므로 `triple_free`의 사후조건은 빈 힙 술어로 둔다. 귀결 규칙을 써서
`triple_free'`로부터 유도할 수도 있지만, 아래 증명은 앞의 직접적인 논증을 되풀이한다.
-/

theorem triple_free (p : Nat) (v : Val) : triple (unary .free (.val (.loc p))) (hsingle p v)
    (fun _ => hempty) := by
  intro s hs
  change s = Heap.single p v at hs
  subst s
  apply Eval.free (old := v)
  · simp [Heap.single, Heap.write]
  · apply Heap.ext_lookup
    intro i
    by_cases e : i = p <;> simp [Heap.single, Heap.write, Heap.empty, e]

/-!
#### 읽기

`get`은 메모리 셀의 값을 읽는 연산이다. 호출이 안전하게 실행되려면 인자가 어떤 위치 `p`에 대한 `.loc p` 형태이고, 현재 상태의
그 위치에 값 `v`가 들어 있는 메모리 셀이 있어야 한다. 이 상태는 `hsingle p v`로 기술한다. 읽기 연산은 `r = v`인 값 `r`을
반환하고 메모리 상태는 그대로 둔다. 따라서 `get`의 명세는 다음과 같다. 할당과 마찬가지로 `hstar`와 `hpure`를 쓰는 형태도 함께
적어 둔다.
-/

theorem triple_get (p : Nat) (v : Val) : triple (unary .get (.val (.loc p))) (hsingle p v)
    (fun r => fun s => r = v ∧ hsingle p v s) := by
  intro s hs
  change s = Heap.single p v at hs
  subst s
  exact Eval.get (by simp [Heap.single, Heap.write]) ⟨rfl, rfl⟩

theorem triple_get_star (p : Nat) (v : Val) : triple (unary .get (.val (.loc p))) (hsingle p v)
    (fun r => hstar (hpure (r = v)) (hsingle p v)) :=
  triple_conseq (triple_get p v) (himpl_refl _)
    (fun _ h hr => (hstar_hpure_l _ _ h).mpr hr)

/-!
#### 쓰기

`set`은 메모리 셀에 값을 쓰는 연산이다. 인자가 `.loc p`와 `v`인 호출은 상태가 `hsingle p old`일 때 안전하게 실행된다. 쓰기
연산은 상태를 `hsingle p v`로 바꾸고 무시해도 되는 유닛값을 반환한다. 따라서 `set`을 다음과 같이 명세한다.

#### 연습문제: 별 2개, 표준, 특히 유용 (triple_set)

쓰기 연산의 추론 규칙을 증명하라. 힌트: 셀 하나짜리 힙에 쓰면 다시 셀 하나짜리 힙이 된다. `triple_free'`에서 쓴 보조정리를
사용하라.
-/

theorem triple_set (p : Nat) (old v : Val) : triple (binary .set (.val (.loc p)) (.val v))
    (hsingle p old) (fun _ => hsingle p v) := by
  intro s hs
  change s = Heap.single p old at hs
  subst s
  apply Eval.set (old := old)
  · simp [Heap.single, Heap.write]
  · apply Heap.ext_lookup
    intro i
    by_cases e : i = p <;> simp [Heap.single, Heap.write, e]

/-!
반환값이 필요한 경우를 위해, 그 값이 유닛값이라는 사실까지 적은 변형도 둔다.
-/

theorem triple_set_unit (p : Nat) (old v : Val) :
    triple (binary .set (.val (.loc p)) (.val v)) (hsingle p old)
      (fun r => hstar (hpure (r = .unit)) (hsingle p v)) := by
  intro s hs
  change s = Heap.single p old at hs
  subst s
  apply Eval.set (old := old)
  · simp [Heap.single, Heap.write]
  · apply (hstar_hpure_l _ _ _).mpr
    refine ⟨rfl, Heap.ext_lookup ?_⟩
    intro i
    by_cases e : i = p <;> simp [Heap.single, Heap.write, e]

/-!
### 추론 규칙을 이용한 프로그램 검증

이제 분리 논리에서 실제 프로그램을 검증하는 데 필요한 규칙이 모두 갖추어졌다.
-/

namespace ExamplePrograms

/-!
#### `incr`의 증명

먼저 증가 함수를 검증해 보자. OCaml 문법으로 쓰면 다음과 같다.

```ocaml
let incr p =
  p := !p + 1
```

같은 함수를 A-정규형으로 쓰면 다음과 같다.

```ocaml
let incr p =
  let n = !p in
  let m = n+1 in
  p := m
```

우리가 내장한 프로그래밍 언어의 구문으로 `incr`의 정의를 형식화하면 아래와 같다.
-/

def incr : Val := .fn "p" <|
  .letE "n" (.app (.val (.prim .get)) (.var "p")) <|
  .letE "m" (.app (.app (.val (.prim .add)) (.var "n")) (.val (.int 1))) <|
  .app (.app (.val (.prim .set)) (.var "p")) (.var "m")

/-!
`unary`와 `binary`를 사용하면 같은 프로그램을 더 간결하게 작성할 수 있다.
-/

def incr' : Val := .fn "p" <|
  .letE "n" (unary .get (.var "p")) <|
  .letE "m" (binary .add (.var "n") (.val (.int 1))) <|
  binary .set (.var "p") (.var "m")

/-!
두 정의가 실제로 같은지 확인해 보자.
-/

theorem incr_eq_incr' : incr = incr' := rfl

/-!
증가 함수의 명세에서 사전조건은 `hsingle p (.int n)` 형태의 단일 셀 상태를 요구하고, 사후조건은
`hsingle p (.int (n + 1))` 형태의 상태를 기술한다.

아래의 자세한 증명은 여러 종류의 규칙이 어떻게 함께 쓰이는지 보여 준다. 증명에 쓰이는 요소는 다음과 같다.

  - 구조적 추론 규칙
  - 항에 대한 추론 규칙
  - 기본 함수의 명세
  - `hstar_hempty_l`, `himpl_refl`처럼 함의를 단순화하는 보조정리

증명 스크립트를 한 단계씩 실행하면 중간 목표에 _메타변수_가 나타난다. 이름 앞에 물음표가 붙으므로 `?R`처럼 보인다. 규칙의
전제에 결론만으로는 정해지지 않는 것이 있을 때 `apply`가 이런 자리표시자를 만들고, 대개 그것이 처음 등장하는 목표를 풀면서
구체적인 값이 정해진다.

증명의 각 단계가 하는 일은 다음과 같다.

  1. `apply triple_app_fun`이 `incr`의 인자 이름과 함수 본문을 찾고, `simp [subst]`가 프로그램 변수 `"p"`를 주소 `p`로
     치환한다.
  2. `apply triple_let`으로 `let n = ..`을 다룬다. 이때 읽기 연산의 사후조건을 나타내는 메타변수 `?R`이 생긴다. 다행히
     여기서는 귀결 규칙이나 프레임 규칙이 필요하지 않다. `triple_get_star`를 바로 적용할 수 있고, `?R`은
     `fun r => hstar (hpure (r = .int n)) (hsingle p (.int n))`으로 정해진다.
  3. 읽기 연산의 결과에 `n'`이라는 이름을 붙이고 다시 한번 프로그램 변수를 치환한다. 규칙 `triple_hpure`로 등식
     `n' = .int n`을 꺼내고, `rintro rfl`로 치환해 없앤다.
  4. 두 번째 `apply triple_let`으로 `let m = ..`을 다룬다. 덧셈의 명세는 사전조건이 비어 있으므로 `triple_conseq_frame`을
     적용해 `hsingle p (.int n)`을 잠시 따로 둔다. 남는 두 함의는 곧바로 증명되며, 둘째 함의를 풀 때 새 `?R`이 정해진다.
  5. 덧셈의 결과에 `m'`이라는 이름을 붙이고, 등식 `m' = .int (n + 1)`을 꺼내 치환해 없앤다.
  6. 마지막으로 `triple_set`이 쓰기 연산을 처리한다.
-/

theorem triple_incr (p : Nat) (n : Int) : triple (.app (.val incr) (.val (.loc p)))
    (hsingle p (.int n)) (fun _ => hsingle p (.int (n + 1))) := by
  apply triple_app_fun
  simp [subst]
  -- `let n = ..`
  apply triple_let
  · exact triple_get_star p (.int n)
  intro n'
  simp [subst]
  apply triple_hpure
  rintro rfl
  -- `let m = ..`
  apply triple_let
  · apply triple_conseq_frame (P₂ := hsingle p (.int n))
    · exact triple_add n 1
    · rw [hstar_hempty_l]
      exact himpl_refl _
    · exact qimpl_refl _
  intro m'
  simp [subst]
  apply triple_hpure
  rintro rfl
  -- `p := m`
  exact triple_set p (.int n) (.int (n + 1))

/-!
프로그램을 `unary`와 `binary`로 작성했다면 `simp [subst]`가 이 정의들 앞에서 멈출 수 있다. 그럴 때는
`simp [subst, unary, binary]`라고 써서 `simp`가 정의를 펼치게 한다.

#### `succ_using_incr`의 증명

함수 `succ_using_incr`는 임시 참조 셀을 사용해 `n` 다음의 수를 계산한다.

```ocaml
let succ_using_incr n =
  let r = ref n in
  incr r;
  let x = !r in
  free r;
  x
```
-/

def succ_using_incr : Val := .fn "n" <|
  .letE "r" (unary .alloc (.var "n")) <|
  .seq (.app (.val incr) (.var "r")) <|
  .letE "x" (unary .get (.var "r")) <|
  .seq (unary .free (.var "r")) (.var "x")

/-!
명세에 따르면 이 함수는 빈 상태에서 시작해 `n + 1`을 반환하고 빈 상태를 남긴다. 호출하는 쪽에서는 임시 셀이 보이지 않는다.

#### 연습문제: 별 4개, 표준, 특히 유용 (triple_succ_using_incr)

함수 `succ_using_incr`를 검증하라. 힌트: `triple_incr`의 증명 방식을 따르라. 순차 실행에는 `apply triple_seq`를, 마지막
반환값 `x`에는 `apply triple_val_of_entails`를 사용하라.

(아래에 적힌 증명은 한 단계 아래에서 진행한다. 상태를 고정하고 `Eval`의 규칙을 적용하며, 중간 사후조건을 매번
`(R := ...)`로 직접 지정한다. 트리플의 규칙을 적용하는 증명과 비교해 보라. 프레임과 순수 명제의 추출은 나타나지 않지만, 대신
구체적인 힙을 직접 다루어야 한다.)
-/

theorem triple_succ_using_incr (n : Int) :
    triple (.app (.val succ_using_incr) (.val (.int n))) hempty
      (fun v => hpure (v = .int (n + 1))) := by
  intro s hs
  change s = Heap.empty at hs
  subst s
  apply Eval.appFn
  apply Eval.letE (R := fun v h => ∃ p, v = .loc p ∧ h = Heap.single p (.int n))
  · exact Eval.alloc (fun p _ => ⟨p, rfl, rfl⟩)
  · rintro v h ⟨p, rfl, rfl⟩
    apply Eval.seq (R := fun _ => hsingle p (.int (n + 1)))
    · exact triple_incr p n _ rfl
    · intro _ k hk
      change k = Heap.single p (.int (n + 1)) at hk
      subst k
      apply Eval.letE (R := fun r h => r = .int (n + 1) ∧ h = Heap.single p (.int (n + 1)))
      · exact Eval.get (by simp [Heap.single, Heap.write]) ⟨rfl, rfl⟩
      · rintro _ _ ⟨rfl, rfl⟩
        exact Eval.seq (triple_free p (.int (n + 1)) _ rfl)
          (fun _ _ empty => Eval.val ⟨empty, rfl⟩)

end ExamplePrograms

/-!
다음 장들에서는 증명 과정을 간소화하는 기법을 소개한다. 특히 다음 두 가지를 다룬다.

  - 프레임 규칙의 적용을 자동화한다.
  - 검증 도중에 프로그램 변수와 치환을 직접 조작할 필요가 없도록 한다.
-/

/-!
## 더 알아보기

이 절에서는 추론 규칙을 몇 가지 더 소개한다.

### 의미가 같은 항의 트리플

의미론에서 두 항 `t`와 `u`에 허용되는 동작이 같으면 두 항은 같은 트리플을 만족한다. 이 원리는 비대칭으로도 표현할 수 있다.
`u`에 허용되는 동작이 `t`에 허용되는 동작에 모두 포함되면, `u`는 `t`가 만족하는 모든 트리플을 만족한다. 이 절에서는 더
일반적이고 실제로도 유용한 후자의 명제를 형식화한다.

판단 `eval_like t u`는 `t`가 종료하고 그 결과들이 `Q`를 만족하면 `u`도 종료하고 그 결과들이 `Q`를 만족한다는 뜻이다.
-/

def eval_like (t u : Term) := ∀ s Q, Eval s t Q → Eval s u Q

/-!
#### 연습문제: 별 1개, 표준, 특히 유용 (triple_eval_like)

관계 `eval_like t u`가 성립할 때 `t`가 만족하는 모든 트리플을 `u`도 만족함을 증명하라.
-/

theorem triple_eval_like {t u H Q} (sim : eval_like t u) (ht : triple t H Q) : triple u H Q :=
  fun s hs => sim s Q (ht s hs)

/-!
이 절의 나머지 부분에서는 이 추론 원리를 적용하는 네 예를 살펴본다. 먼저 `let x = t in x`를 보자. 변수 이름이 `x`일 때 이 항을
`.letE x t (.var x)`로 나타낸다. 이 항은 `t`와 같은 결과를 계산하므로 `eval_like t (.letE x t (.var x))`가 성립한다.
-/

theorem eval_like_eta_reduction (t : Term) (x : String) : eval_like t (.letE x t (.var x)) := by
  intro s Q ev
  apply Eval.letE ev
  intro v h hv
  simpa [subst] using (Eval.val hv : Eval h (.val v) Q)

/-!
#### 연습문제: 별 4개, 표준, 선택 (eval_like_eta_expansion)

반대 방향의 관계 `eval_like (.letE x t (.var x)) t`도 성립함을 증명하라.
-/

theorem eval_like_eta_expansion (t : Term) (x : String) : eval_like (.letE x t (.var x)) t := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (eta_same_triples)

`t`와 `.letE x t (.var x)`가 정확히 같은 트리플들을 만족한다는 결론을 도출하라. 이런 결과는 `Affine` 장의 주제인 가비지 컬렉션
규칙의 두 형태가 동치임을 증명할 때 쓸모가 있다. 앞 연습문제를 풀기 전까지 이 정리는 그 `sorry`에 의존한다.
-/

theorem eta_same_triples (t : Term) (x : String) (H : HProp Val) (Q : Post) :
    triple t H Q ↔ triple (.letE x t (.var x)) H Q :=
  ⟨triple_eval_like (eval_like_eta_reduction t x), triple_eval_like (eval_like_eta_expansion t x)⟩

/-!
`triple_eval_like`의 또 다른 활용 예로 `triple_app_fun`을 다시 증명할 수 있다. `.app (.val (.fn x t)) (.val w)`가
`subst x w t`로 축약되므로 뒤 항의 결과가 모두 앞 항의 결과가 된다는 사실을 이용한다. 아래 명제는 등식 `f = Val.fn x t`를
가설로 받는다.
-/

namespace ProofsSameSemantics

theorem triple_app_fun {f w x t H Q} (hf : f = Val.fn x t) (ht : triple (subst x w t) H Q) :
    triple (.app (.val f) (.val w)) H Q := by
  subst f
  exact triple_eval_like (fun _ _ ev => Eval.appFn ev) ht

end ProofsSameSemantics

/-!
더 흥미로운 예로, 순차 실행의 괄호를 `t₁; (t₂; t₃)`에서 `(t₁; t₂); t₃`로 옮길 수 있는 규칙이 있다. 예를 들어 `t₁; t₂` 전체에
프레임 규칙을 적용하고 싶을 때 이렇게 괄호를 바꾸면 편리하다.

#### 연습문제: 별 3개, 표준, 선택 (triple_trm_seq_assoc)

세 항을 차례로 실행할 때 보통 쓰는 형태인 `a; (b; c)`가 `(a; b); c`가 만족하는 모든 트리플을 만족함을 증명하라.
-/

theorem triple_trm_seq_assoc {a b c H Q} (ht : triple (.seq (.seq a b) c) H Q) :
    triple (.seq a (.seq b c)) H Q := by
  intro s hs
  cases ht s hs with
  | seq first next =>
    cases first with
    | seq initial middle =>
      exact Eval.seq initial (fun v h hv => Eval.seq (middle v h hv) next)

/-!
### let 규칙과 프레임 규칙의 결합

분리 논리의 let 규칙 `triple_let`을 떠올려 보자. 사전조건 `H`가 기술하는 상태에서 `let x = a in b`를 추론하려면 먼저 같은 상태
전체를 대상으로 `a`를 추론해야 할 것처럼 보인다. 하지만 `a`를 평가하는 데는 `H`가 기술하는 상태의 일부만 필요할 수도 있다.

‘let-프레임’ 규칙은 let 바인딩 규칙과 프레임 규칙을 결합해, 사전조건 `H`를 `hstar P F` 형태로 나눌 수 있음을 명시한다. `P`는
`a`에 필요한 부분이고 `F`는 상태의 나머지다. `F`가 기술하는 부분은 `a`를 평가하는 동안 바뀌지 않으며 `b`의 사전조건에
포함된다.

#### 연습문제: 별 3개, 표준, 특히 유용 (triple_let_frame)

let-프레임 규칙을 증명하라.
-/

theorem triple_let_frame {x a b H P F Q} {R : Post}
    (first : triple a P R) (split : SLF.Himpl.himpl H (hstar P F))
    (next : ∀ v, triple (subst x v b) (hstar (R v) F) Q) :
    triple (.letE x a b) H Q :=
  fun s hs => Eval.letE (triple_frame F first s (split s hs)) (fun v h hv => next v h hv)

/-!
`triple_incr`의 증명에서 덧셈은 빈 힙만 필요로 하는 let 바인딩이었다. let-프레임 규칙은 이런 상황을 한 번에 처리한다.
-/

example (p : Nat) (n : Int) {b : Term} {Q : Post}
    (next : ∀ v, triple (subst "m" v b)
      (hstar (hpure (v = .int (n + 1))) (hsingle p (.int n))) Q) :
    triple (.letE "m" (binary .add (.val (.int n)) (.val (.int 1))) b) (hsingle p (.int n)) Q := by
  apply triple_let_frame (F := hsingle p (.int n)) (triple_add n 1)
  · rw [hstar_hempty_l]
    exact himpl_refl _
  · exact next

/-!
## 선택 학습

### 순수 사전조건을 표현하는 다른 방식

나눗셈의 명세 `triple_div`를 떠올려 보자. 여기서는 `y ≠ 0`이 정리의 인자다. 이 조건을 사전조건 안에 넣어도 동치인 명세를
얻는다. 두 표현이 동치임을 보이기 위해, 먼저 추출 규칙 `triple_hpure'`를 써서 `triple_div`로부터 둘째 형태를 증명하자.
-/

theorem triple_div'_from_triple_div (x y : Int) :
    triple (binary .div (.val (.int x)) (.val (.int y))) (hpure (y ≠ 0))
      (fun r => hpure (r = .int (x.tdiv y))) := by
  apply SLF.Triples.triple_hpure'
  intro nz
  exact triple_div x y nz

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (triple_div_from_triple_div')

위 정리를 사용해 원래 명세를 증명하라.
-/

theorem triple_div_from_triple_div' (x y : Int) (nz : y ≠ 0) :
    triple (binary .div (.val (.int x)) (.val (.int y))) hempty
      (fun r => hpure (r = .int (x.tdiv y))) :=
  fun s empty => triple_div'_from_triple_div x y s ⟨empty, nz⟩

/-!
순수 사전조건을 트리플 밖에 두면 명세를 활용하기가 조금 더 편하다. 그래서 이 책에서는 사전조건에 힙에 할당된 자료구조만
기술한다.

### 반환값을 표현하는 다른 방식

할당의 명세는 두 가지를 보았다. `triple_ref`와 `triple_ref_star`에서는 사후조건에서 주소를 존재 양화한다. `triple_ref'`의
사후조건 `locPost`는 존재 한정사 대신 패턴 매칭을 쓴다.

```lean
fun r => match r with
  | .loc p => hsingle p v
  | _ => hpure False
```

이처럼 전체를 풀어 쓰면 패턴 매칭을 사용한 표현은 읽기 어렵고 실제 증명에서 다루기도 꽤 번거롭다. 사후조건을 쓰기 전에 매번
`r`의 경우를 나누어야 하기 때문이다. 그래서 이 형태는 `locPost`라는 이름 뒤에 감추고, 주소를 꺼내야 할 때는
`locPost_eq_hexists`를 써서 존재 양화된 형태로 바꾼다.

### `factorec`의 증명

이 절에서는 재귀 함수를 직접 증명한다. 이때 앞 장에서 증명한 따름정리 `triple_hpure'`가 유용하다. 여기에 같은 이름으로 다시
적어 둔다.
-/

theorem triple_hpure' {t : Term} {p : Prop} {Q : Post}
    (h : p → triple t hempty Q) : triple t (hpure p) Q := fun s ⟨empty, hp⟩ => h hp s empty

/-!
팩토리얼 함수를 재귀로 구현한 다음 프로그램을 생각해 보자.

```ocaml
let rec factorec n =
  if n <= 1 then 1 else n * factorec (n-1)
```

이 프로그램을 명세하려면 정수에 대한 수학적 팩토리얼 함수가 필요하다. 구조체 `FactorialSpec`은 함수 `value`와, 검증에 필요한 두
등식을 묶은 것이다. 아래 증명은 이런 함수라면 무엇에든 통한다. 그런 함수를 실제로 만드는 일은 `Basic` 장에서 한다.
-/

structure FactorialSpec where
  value : Int → Int
  init : ∀ n, 0 ≤ n → n ≤ 1 → value n = 1
  step : ∀ n, 1 ≤ n → value n = n * value (n - 1)

def factorec : Val := .fix "f" "n" <|
  .letE "b" (binary .le (.var "n") (.val (.int 1))) <|
  .ite (.var "b") (.val (.int 1)) <|
  .letE "x" (binary .sub (.var "n") (.val (.int 1))) <|
  .letE "y" (.app (.var "f") (.var "x")) <|
  binary .mul (.var "n") (.var "y")

/-!
#### 연습문제: 별 4개, 표준, 특히 유용 (triple_factorec)

함수 `factorec`를 검증하라. 힌트: 재귀 함수에는 `triple_app_fix`를 적용하고, `triple_hpure`의 따름정리인 `triple_hpure'`를
사용하라. 기본 연산들의 동작에는 `triple_le`, `triple_sub`, `triple_mul`을 사용하라. 조건문은 `triple_if_case`로 다룬다. 이때
`decide (n ≤ 1) = true` 같은 가설을 얻는데, `simp`를 쓰면 `n ≤ 1`로 바뀐다. 재귀 호출에는 증명하려는 정리 자체를 적용한다. 다만
`termination_by n.toNat`으로 감소하는 양을 Lean에 알려 주어야 한다.

(`triple_succ_using_incr`와 마찬가지로, 아래에 적힌 증명은 트리플의 규칙 대신 `Eval`의 규칙을 적용한다.)
-/

theorem triple_factorec (fac : FactorialSpec) (n : Int) (hn : 0 ≤ n) :
    triple (.app (.val factorec) (.val (.int n))) hempty
      (fun r => hpure (r = .int (fac.value n))) := by
  intro s hs
  apply Eval.appFix
  apply Eval.letE (R := fun r h => r = .bool (decide (n ≤ 1)) ∧ h = s)
  · exact Eval.le ⟨rfl, rfl⟩
  · rintro r h ⟨hr, hh⟩
    subst r
    subst h
    apply Eval.ite
    by_cases small : n ≤ 1
    · simp [small]
      exact Eval.val ⟨hs, congrArg Val.int (fac.init n hn small).symm⟩
    · simp [small]
      apply Eval.letE (R := fun r h => r = .int (n - 1) ∧ h = s)
      · exact Eval.sub ⟨rfl, rfl⟩
      · rintro r h ⟨hr, hh⟩
        subst r
        subst h
        apply Eval.letE (R := fun v => hpure (v = .int (fac.value (n - 1))))
        · exact triple_factorec fac (n - 1) (by omega) s hs
        · rintro v k ⟨hk, hv⟩
          subst v
          exact Eval.mul ⟨hk, congrArg Val.int (fac.step n (by omega)).symm⟩
termination_by n.toNat
decreasing_by omega

/-!
### 역사적 배경

[Gordon 1989](`Bib` 장 참고)는 HOL을 이용해 증명 보조기에서 처음으로 호어 논리를 기계화했다. 이 선구적인 연구 이후 여러 프로그래밍
언어를 대상으로 호어 논리를 형식화한 작업이 이어졌다.

분리 논리가 처음 발표된 1999~2001년에는 규칙들을 종이에 적어 제시했다. 당시에는 증명 보조기 안에서 이 규칙들을 형식적으로
기술하지 않았지만, 몇 년 후 분리 논리를 기계화한 작업들이 나타났다.

[Yu, Hamid, and Shao 2003]은 증명 보조기에서 어셈블리 수준 코드를 검증하는 CAP 프레임워크를 소개했다. 이 프레임워크는 분리 논리식
명세를 사용하며, 리스트와 리스트 구간을 나타내는 술어에 분리 논리곱 연산자를 쓴다.

비슷한 시기에 Nipkow의 지도를 받은 Weber는 [Weber 2004]에서 Isabelle/HOL을 사용해 while 언어에 대한 분리 논리 규칙을 처음
기계화했다. 여기서 제시한 형식화는 원래 논문에 적힌 표현과 상당히 가깝다.

이후 여러 언어(어셈블리, C, core-Java, ML 등)를 대상으로 다양한 도구(Isabelle/HOL, PVS, HOL4, HOL 등)를 사용한 분리 논리의
기계화가 이루어졌다. 자세한 목록은 `Preface`에서 링크한 보충 노트의 마지막 장을 참고하라.
-/

end SLF.Rules
