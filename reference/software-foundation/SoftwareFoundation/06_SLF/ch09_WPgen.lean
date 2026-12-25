import SoftwareFoundation.«06_SLF».ch08_WPsem
import SoftwareFoundation.«06_SLF».ch07_Wand

/-!
# WPgen: 최약 사전 조건 생성기
-/

namespace SLF.WPgen

open SLF.LibSepReference SLF.WPsem SLF.Wand

/-!
이 장에서는 `hstar P Q`를 `P ⋆ Q`로, `himpl P Q`를 `P ⊢ₕ Q`로, `hsingle p v`를 `p ↦ₕ v`로 쓴다. 이
표기는 이 파일 안에서만 유효하다.
-/

local infixr:65 " ⋆ " => hstar
local infix:50 " ⊢ₕ " => himpl
local infix:70 " ↦ₕ " => hsingle

/-!
## 기본 내용

앞 장에서는 주어진 사후 조건 `Q`에 대한 항 `t`의 최약 사전 조건을 나타내는 술어 `wp`를 도입했다.

`wp`가 최약 사전 조건이라는 성질은 `H ⊢ₕ wp t Q`와 `triple t H Q`의 동치로 나타냈다. 다음과 같은 최약
사전 조건 방식의 추론 규칙도 증명했다.

```lean
wp t1 (fun _ => wp t2 Q) ⊢ₕ wp (.seq t1 t2) Q
```

이 장에서는 항의 최약 사전 조건을 _계산하는_ 함수 `wpgen`을 도입한다.

`wpgen t Q`는 항 `t`의 구조를 따라 재귀적으로 정의하며, `wp t Q`와 같은 의미를 갖도록 만든 공식을
계산한다. `wp`와 `wpgen`의 중요한 차이는 추론 방법이다. `wp t Q`를 다룰 때는 추론 규칙을 적용하지만
`wpgen t Q`는 그 정의를 _펼치는_ 것만으로 추론할 수 있다. 이 차이는 뒤에서 실제 정의를 보면 더 분명해질
것이다.

`wp`와 `wpgen`의 또 다른 차이는 `wpgen`이 만든 공식에서는 프로그램의 제어 구조가 더 이상 구문으로 남지
않는다는 점이다. 특히 `t` 안에서 바인딩되는 프로그램 변수는 문자열인데, `wpgen t Q`를 계산하면 이들이
Lean 변수로 바뀐다. 그래서 생성된 공식을 다룰 때 `subst x v t2` 꼴의 치환을 직접 단순화할 필요가 없다.
Lean의 베타 축약이 Lean 변수에 대한 치환을 처리한다.

‘최약 사전 조건 생성기’라는 말을 이미 들어 보았을 수도 있다. 보통 이런 생성기는 함수 명세와 루프
불변식을 모두 표시한 프로그램을 입력받아, 코드가 그 주석을 만족하려면 무엇을 증명해야 하는지 알려준다.
여기서 `wpgen`이 계산하는 최약 사전 조건은 특정한 명세나 불변식에 의존하지 않는다. 정확히 말하면
`wpgen t Q`를 계산할 때 사후 조건 `Q`를 추상적인 변수로 취급한다.

`wpgen`은 분리 논리에서 대화식 증명을 수월하게 해 준다. 이름이 `x`로 시작하는 몇 가지 전술로 프로그램을
한 단계씩 따라갈 수 있는 것도 `wpgen` 덕분이다. 이 장에서 다룰 내용은 다음과 같다.

  - Lean에서 `wpgen t Q`를 재귀 함수로 정의하는 방법
  - 이 정의에서 프레임 규칙을 지원하는 방법
  - `wpgen`을 이용해 실제 증명을 작성하는 방법

‘기본 내용’ 절의 나머지 부분에서는 `wpgen`을 구성하는 단계를 개괄한다. ‘더 알아보기’ 절에서는 형식적인
정의와 x 계열 전술의 구현을 살펴본다. 지역 함수의 본문까지 재귀하는 방법은 ‘선택 학습’ 절에서 다룬다.

이 장은 강의에서 기술적으로 가장 까다로운 장일 수 있다. 장 전체를 따라가기 어렵다면 ‘기본 내용’ 절을 읽은
뒤 언제든 다음 장으로 넘어가도 좋다.
-/

/-!
### `wpgen`의 기본 구조

우선 `wpgen t Q`를 인자 `t`에 대해 패턴 매칭하고 각 경우에 알맞은 힙 술어를 만드는 재귀 함수로 생각해
보자. 정의는 대체로 `wp`의 추론 규칙을 따른다. 먼저 정의의 골격을 본 뒤 각 부분을 설명한다. 설명 안의
코드 블록은 개요일 뿐이고, Lean이 실제로 검사하는 정의는 ‘더 알아보기’ 절에 나온다.

```lean
def wpgen (t : Trm) (Q : Post) : Hprop :=
  match t with
  | .val v => Q v
  | .var x => hpure False
  | .app t1 t2 => hexists fun H => H ⋆ hpure (triple (.app t1 t2) H Q)
  | .letIn x t1 t2 => wpgen t1 (fun v => wpgen (subst x v t2) Q)
  ...
```

앞 장의 `wp_val` 규칙에서는 `Q v`가 `wp (.val v) Q`를 함의했다. 이에 따라 `wpgen (.val v) Q`를 바로
`Q v`로 정의한다.

마찬가지로 `wp_let`에 따르면 `wp t1 (fun v => wp (subst x v t2) Q)`는 `wp (.letIn x t1 t2) Q`를
함의한다. `wpgen`에서는 `wpgen (.letIn x t1 t2) Q`를 `wpgen t1 (fun v => wpgen (subst x v t2) Q)`로
정의한다. `wp_let`의 식에서 `wp`만 `wpgen`으로 바꾼 셈이다.

`wpgen (.var x) Q`도 생각해 보자. 변수는 더 진행할 수 없는 항이므로 `wp`에는 변수를 추론하는 규칙이 없다.
`wpgen (.var x) Q`를 유도할 수 없다는 사실을 반영해 이를 `hpure False`로 정의한다.

마지막으로 중요한 경우는 함수 호출이다. `wpgen (.app t1 t2) Q`를 어떻게 정의할까? 함수 호출
`.app t1 t2`의 사전 조건이 `H`이고 사후 조건이 `Q`가 되게 하는 힙 술어 `H`가 필요하다. 다시 말해
`triple (.app t1 t2) H Q`가 성립하는 `H`를 나타내야 한다. `H`가 무엇인지는 모르므로 존재 한정자를 쓴다.
이렇게 해서 `hexists fun H => H ⋆ hpure (triple (.app t1 t2) H Q)`라는 정의를 얻는다.

이 개략적인 정의를 네 단계에 걸쳐 다듬으면 실제 `wpgen`의 정의가 된다.
-/

/-!
### 1단계: 항에 대한 재귀 함수로 `wpgen` 정의하기

먼저 구조적 재귀가 되도록 정의를 바꾼다. 위에서 `wpgen (subst x v t2)`를 재귀 호출할 때 인자는
`.letIn x t1 t2`의 진부분항이 아니다. 따라서 Lean은 종료를 보일 수 없다며 이 정의를 그대로 받아들이지
않는다. `termination_by` 절을 쓰고 `subst`가 항의 적당한 크기를 늘리지 않는다는 보조정리를 증명하면 Lean을
설득할 수는 있다. 그러나 이렇게 정초 재귀로 정의한 함수는 기본적으로 `irreducible`이어서 단순한 계산으로는
펼쳐지지 않는다. 우리가 원하는 것은 계산되는 `wpgen`이다.

해결하려면 `wpgen e t Q`처럼 변수와 값의 바인딩을 담은 연관 리스트 `e`를 추가로 받게 한다. `wpgen e t Q`는
`e`의 모든 바인딩을 `t`에 치환해 얻은 항의 최약 사전 조건을 계산한다. 이 항을 `isubst e t`로 나타내며,
`isubst`의 정식 정의는 뒤에서 제시한다.

바뀐 정의는 다음과 같다. `.letIn x t1 t2`를 지날 때 문맥 `e`를 `(x,v) :: e`로 확장한다. 변수 `x`에
도달하면 문맥 `e`에서 `x`를 찾아 바인딩된 값을 꺼낸다.

```lean
def wpgen (e : Ctx) (t : Trm) (Q : Post) : Hprop :=
  match t with
  | .val v => Q v
  | .var x =>
    match lookup x e with
    | some v => Q v
    | none => hpure False
  | .app t1 t2 => hexists fun H => H ⋆ hpure (triple (isubst e (.app t1 t2)) H Q)
  | .letIn x t1 t2 => wpgen e t1 (fun v => wpgen ((x,v) :: e) t2 Q)
  ...
```
-/

/-!
### 2단계: `wpgen`이 항을 먼저 패턴 매칭하도록 바꾸기

다음으로 사후 조건을 인자로 받는 `fun (Q : Post) =>`를 패턴 매칭의 각 분기 안으로 옮긴다. 이렇게 하면
`Q`를 몰라도 `wpgen e t`를 계산할 수 있다는 점이 명확해진다. 아래 정의에서 `Formula`는 `wpgen e t`의 타입
`Post → Hprop`를 줄여 쓴 이름이다.

```lean
def wpgen (e : Ctx) : Trm → Formula
  | .val v => fun Q => Q v
  | .var x => fun Q =>
    match lookup x e with
    | some v => Q v
    | none => hpure False
  | .app t1 t2 => fun Q => hexists fun H => H ⋆ hpure (triple (isubst e (.app t1 t2)) H Q)
  | .letIn x t1 t2 => fun Q => wpgen e t1 (fun v => wpgen ((x,v) :: e) t2 Q)
  ...
```
-/

/-!
### 3단계: 보조 정의로 `wpgen` 다시 쓰기

세 번째 단계에서는 `wpgen`의 출력이 읽기 쉽도록 보조 정의를 도입한다. 예를 들어 `wpgenVal v`는
`fun Q => Q v`의 약칭이다. 마찬가지로 `wpgenLet F G`는 `fun Q => F (fun v => G v Q)`의 약칭이다. 두 번째
공식은 값 `v`에 따라 달라지므로 `G`는 함수다. 이 보조 정의들을 쓰면 `wpgen`을 다음과 같이 다시 쓸 수 있다.

```lean
def wpgen (e : Ctx) : Trm → Formula
  | .val v => wpgenVal v
  | .var x => wpgenVar e x
  | .app t1 t2 => wpgenApp (isubst e (.app t1 t2))
  | .letIn x t1 t2 => wpgenLet (wpgen e t1) (fun v => wpgen ((x,v) :: e) t2)
  ...
```

`wpgen`의 보조 정의마다 결과를 읽기 좋게 표시하는 표기를 둔다. 예를 들어 `Let' v := F in G`는
`wpgenLet F (fun v => G)`를 뜻한다. `Trm` 타입의 Lean 식인 원본 항 `.letIn x t1 t2`에 `wpgen`을 적용하면
결과는 `Formula` 타입의 Lean 식이고, 화면에는 `Let' v := F in G`로 표시된다.

보조 정의와 표기를 쓰면 `wpgen`이 출력한 공식이 입력으로 준 원본 항과 비슷하게 읽힌다. 덕분에 증명 목표가
소스 코드의 어느 부분에서 생겼는지 알아보기 쉽다.
-/

/-!
### 4단계: `wpgen`에 구조 규칙 추가하기

마지막 단계에서는 프레임 규칙과 귀결 규칙을 `wpgen` 안에서 바로 적용할 수 있도록 정의를 다듬는다. 이를 위해
`mkstruct`라는 술어를 만들고, 재귀 호출까지 포함한 모든 `wpgen` 호출의 결과 맨 앞에 붙인다. 따라서
`wpgen`의 정의는 다음 형태가 된다.

```lean
def wpgen (e : Ctx) : Trm → Formula
  | .val v => mkstruct (...)
  | .var x => mkstruct (...)
  ...
```

자세한 내용은 뒤에서 살펴본다. `mkstruct`는 `Formula → Formula` 타입의 함수이며 앞 장에서 본 최약 사전 조건
방식의 귀결·프레임 규칙 `wp_conseq_frame`을 담는다. 이 규칙에 따르면 `qimpl (fun v => Q v ⋆ F) R`이면
`wp t Q ⋆ F ⊢ₕ wp t R`이 성립한다.

여기까지가 `wpgen` 정의의 개요다. 실제 증명에 쓰려면 `wpgen`이 만들어 낸 공식을 다루는 보조정리와 x 계열
전술을 마련해야 한다. 이를 갖추면 사용자는 x 계열 전술만으로 증명할 수 있고 `wpgen`의 내부 정의까지 알
필요는 없다.

‘더 알아보기’ 절에서는 이 네 단계를 다시 살펴보면서 관련된 Lean 정의를 자세히 설명한다.
-/

/-!
## 더 알아보기

### 항의 구문별 `wpgen` 정의

`wpgen`은 `wp`와 같은 의미를 갖는 힙 술어를 계산한다. `wp`처럼 항 `t`와 사후 조건 `Q`를 받아 힙 술어를
돌려주는 재귀 함수이며, `Trm`의 생성자마다 경우가 하나씩 있다.

```lean
def wpgen (t : Trm) (Q : Post) : Hprop :=
  match t with
  | .val v => ..
  | .seq t1 t2 => ..
  | .letIn x t1 t2 => ..
  | .var x => ..
  | .app t1 t2 => ..
  | .fn x t1 => ..
  | .fixpoint f x t1 => ..
  | .ite t0 t1 t2 => ..
```

첫 목표는 항의 생성자별로 빈칸을 채우는 것이다. 다음 형태의 `wpgen` 건전성 정리를 기준으로 각 경우에
들어갈 식을 정한다.

```lean
wpgen t Q ⊢ₕ wp t Q
```

이 함의에 따르면 `H ⊢ₕ wpgen t Q`를 보일 수 있으면 `H ⊢ₕ wp t Q`를 얻는다. 후자는 `triple t H Q`와
동치이므로, `wpgen`은 트리플을 증명하는 실용적인 도구가 된다.

역방향 함의 `wp t Q ⊢ₕ wpgen t Q`가 완전성 정리에 해당한다. 완전성은 강의 범위를 벗어나지만, 장 끝의
역사적 배경에서 관련 내용을 간단히 언급한다.
-/

/-!
#### 값에 대한 `wpgen`의 정의

먼저 값 `v`를 보자. 값에 대한 최약 사전 조건 방식의 추론 규칙을 떠올려 보자.
-/

example (v : Val) (Q : Post) : Q v ⊢ₕ wp (.val v) Q := wp_val v Q

/-!
`wpgen`의 건전성 정리가 성립하려면 `wpgen (.val v) Q ⊢ₕ wp (.val v) Q`여야 한다. `wp_val`에 따르면
`wpgen (.val v) Q`를 `Q v`로 정의하면 이 함의가 성립한다. 따라서 첫 번째 빈칸을 다음과 같이 채운다.

```lean
  | .val v => Q v
```
-/

/-!
#### 함수에 대한 `wpgen`의 정의

함수 정의 `.fn x t1`을 살펴보자. 함수에 대한 `wp` 추론 규칙은 값의 규칙과 매우 비슷하다. 아래 규칙에서 첫
번째 `.fn x t1`은 값이고 두 번째는 항이다. 어느 생성자를 뜻하는지는 Lean이 그 자리에 올 타입을 보고
판단한다.
-/

example (x : String) (t1 : Trm) (Q : Post) : Q (.fn x t1) ⊢ₕ wp (.fn x t1) Q := wp_fun x t1 Q

/-!
이 규칙에 따라 `wpgen (.fn x t1) Q`를 `Q (.fn x t1)`로 정의한다. 재귀 함수에서도
`wpgen (.fixpoint f x t1) Q`를 `Q (.fixpoint f x t1)`로 정의한다.

```lean
  | .fn x t1 => Q (.fn x t1)
  | .fixpoint f x t1 => Q (.fixpoint f x t1)
```

그런데 왜 `wpgen (.fn x t1) Q`에서는 본문 `t1`에 대해 `wpgen`을 재귀 호출하지 않을까? 자세한 답은 이 장의
끝부분, 지역 함수 안으로 재귀하는 방법을 설명하는 절에서 다룬다. 요점은 다음과 같다.

  - 지역 함수의 본문에 재귀적으로 들어가지 않아도 사용자는 지역 함수에 대해 필요한 추론을 모두 할 수 있다.
  - 반면 본문까지 재귀하면 사용자가 지역 함수마다 직접 `xwp`를 호출하는 수고를 덜 수 있다.
-/

/-!
#### 순차 실행에 대한 `wpgen`의 정의

순차 실행 `.seq t1 t2`에 대한 `wp` 추론 규칙을 떠올려 보자.
-/

example (t1 t2 : Trm) (Q : Post) : wp t1 (fun _ => wp t2 Q) ⊢ₕ wp (.seq t1 t2) Q := wp_seq t1 t2 Q

/-!
`wpgen`과 `wp`의 의미가 같아야 하므로 `wpgen (.seq t1 t2) Q`의 정의도 `wp t1 (fun _ => wp t2 Q)`와 비슷한
형태일 것으로 예상할 수 있다. 따라서 `wpgen t1 (fun _ => wpgen t2 Q)`로 정의한다.

```lean
  | .seq t1 t2 => wpgen t1 (fun _ => wpgen t2 Q)
```
-/

/-!
#### let 바인딩에 대한 `wpgen`의 정의

let 바인딩은 순차 실행과 비슷하지만 치환이 필요하다. `wp` 규칙을 다시 보자.
-/

example (x : String) (t1 t2 : Trm) (Q : Post) :
    wp t1 (fun v => wp (subst x v t2) Q) ⊢ₕ wp (.letIn x t1 t2) Q := wp_let x t1 t2 Q

/-!
빈칸에는 다음 식이 들어간다.

```lean
  | .letIn x t1 t2 => wpgen t1 (fun v => wpgen (subst x v t2) Q)
```

두 번째 재귀 호출은 `subst x v t2`에 적용되는데, 이는 진부분항이 아니다. 앞서 설명했듯이 치환 문맥 `e`를
도입하는 이유다. 이를 쓰면 재귀의 잎에 도달할 때까지 실제 치환을 미룰 수 있다.
-/

/-!
#### 변수에 대한 `wpgen`의 정의

프로그램 변수의 트리플 `triple (.var x) H Q`를 증명하는 규칙은 본 적이 없다. `.var x`는 진행할 수 없는
항이므로 아무 결과도 내지 못하기 때문이다. 소스 항에 변수가 나타날 수는 있지만 실행이 그 위치에 이르기 전에
해당 변수는 모두 치환되어야 한다.

`wpgen`은 let 바인딩을 지날 때 그 바인딩이 도입한 변수를 치환한다. 따라서 `wpgen`이 자유 변수에 도달했다면
처음부터 바인딩되지 않은 변수가 있었던 것이며, 원본 항이 올바르지 않았다는 뜻이다.

`triple (.var x) H Q`나 `H ⊢ₕ wp (.var x) Q`를 위한 추론 규칙이 없더라도 `wpgen (.var x) Q`에는 의미 있는
정의가 필요하다. 이 경우에는 도달해서는 안 된다는 사실을 힙 술어 `hpure False`로 표현한다.

```lean
  | .var x => hpure False
```

참고로 `hpure False`를 쓰는 것은 `False`를 사전 조건으로 하면 자유 변수에 대해서도 분리 논리 규칙을 진술할 수
있다는 사실을 반영한다. 그 규칙은 세 가지 방식으로 쓸 수 있다.
-/

theorem wp_var (x : String) (Q : Post) : hpure False ⊢ₕ wp (.var x) Q :=
  fun _ no => no.1.elim

theorem triple_var (x : String) (H : Hprop) (Q : Post) (no : False) : triple (.var x) H Q :=
  no.elim

theorem triple_var' (x : String) (Q : Post) : triple (.var x) (hpure False) Q :=
  (wp_equiv _ _ _).mp (wp_var x Q)

/-!
세 규칙은 모두 올바르지만 쓸모는 없다.
-/

/-!
#### 함수 적용에 대한 `wpgen`의 정의

A-정규형의 함수 적용, 즉 값 `v1`을 값 `v2`에 적용하는 항을 살펴보자. `v1`이 `.fn x t1` 꼴이어서 함수 정의를
아는 경우에는 `wp` 방식의 추론 규칙을 이미 보았다. 실제로는 `v1`의 명세를 `triple`로 주는 경우가 많다.
`v1`이 기본 함수이거나 함수 인자로 받은 값이라면 `.fn x t1` 꼴이 아닐 수도 있다.

따라서 함수 적용 `t`를 추론할 때 `triple t H Q` 꼴의 트리플을 제시하고 싶다. 앞에서 설명한 대로 `wpgen t Q`는
`triple t H Q`가 성립하는 어떤 힙 술어 `H`에 대응해야 한다. 이를 공식으로 쓰면 다음과 같다.

```lean
  | .app t1 t2 => hexists fun H => H ⋆ hpure (triple (.app t1 t2) H Q)
```

또 다른 방법은 `wpgen (.app t1 t2) Q`를 `wp (.app t1 t2) Q`로 정의하는 것이다. 즉 함수 적용에 대해서는
`wp`의 의미론적 정의를 그대로 사용해도 된다. 다만 명세는 관례상 `triple`로 쓰므로 이 정의에서는 매번
`wp`를 `triple`로 바꿔야 한다.

두 선택은 서로 같다. 위의 공식은 앞 장의 `wp₁`과 똑같은 정의이며, `wp t Q`와 같다는 사실도 바로 보일 수
있다.
-/

example (t : Trm) (Q : Post) : (hexists fun H => H ⋆ hpure (triple t H Q)) = wp t Q := by
  apply himpl_antisymm
  · rintro h ⟨H, hh⟩
    obtain ⟨run, pre⟩ := (hstar_pure_r _ _ _).mp hh
    exact run h pre
  · intro h run
    exact ⟨wp t Q, (hstar_pure_r _ _ _).mpr ⟨wp_pre t Q, run⟩⟩

/-!
강의에서는 항이 A-정규형이라고 가정하지만 `wpgen` 자체는 A-정규형이 아닌 항에서도 정의해야 한다. 그런 항을
모두 `hpure False`로 보내는 방법도 있다. 그러나 `.app t1 t2`에서 `t1`과 `t2`가 둘 다 값은 아니더라도 위의
공식은 올바르다. 따라서 `wpgen`의 정의에서 `.app`의 인자가 값인지 따로 검사할 필요가 없다.
-/

/-!
#### 조건식에 대한 `wpgen`의 정의

마지막으로 if 문을 살펴보자. Lean의 조건식을 사용해 진술한 `wp` 방식의 추론 규칙을 떠올려 보자. 앞 장의
변형 `wp_if'`에서는 조건식이 `wp` 바깥에 놓인다.
-/

example (b : Bool) (t1 t2 : Trm) (Q : Post) :
    wp (if b then t1 else t2) Q ⊢ₕ wp (.ite (.val (.bool b)) t1 t2) Q := wp_if b t1 t2 Q

/-!
소스 프로그램에는 `.ite (.var x) t1 t2`가 나올 수 있다. `x`를 치환하면 타입 `Val`의 추상적인 값 `v`를
조건으로 갖는 `.ite (.val v) t1 t2`가 된다. 여기서는 타입이 맞지 않는 프로그램도 다루므로 `v`가 불리언이라는
보장은 없다. 따라서 `v0`의 형태를 모르는 `.ite (.val v0) t1 t2`에 대해서도 `wpgen`을 정의해야 한다.

그런데 `wp_if`는 `.ite`의 첫 번째 인자가 구문상 불리언 값 `b`일 때만 적용할 수 있다. 그러므로
`.ite t0 t1 t2`의 `wpgen` 정의에서 `t0 = .val (.bool b)`를 만족하는 불리언 `b`에 존재 한정자를 붙인다.
`t0`가 불리언이 아니면 `wpgen (.ite t0 t1 t2) Q`는 `hpure False`와 동치다. `t0`가 `.val (.bool b)` 꼴이면
`b`의 값에 따라 `wpgen t1 Q`와 `wpgen t2 Q` 중 하나로 나누어 추론할 수 있다.

```lean
  | .ite t0 t1 t2 =>
    hexists fun b : Bool => hpure (t0 = .val (.bool b)) ⋆ (if b then wpgen t1 Q else wpgen t2 Q)
```
-/

/-!
#### 지금까지의 정의 모아 보기

지금까지 다음과 같이 정의했다.

```lean
def wpgen (t : Trm) (Q : Post) : Hprop :=
  match t with
  | .val v => Q v
  | .fn x t1 => Q (.fn x t1)
  | .fixpoint f x t1 => Q (.fixpoint f x t1)
  | .seq t1 t2 => wpgen t1 (fun _ => wpgen t2 Q)
  | .letIn x t1 t2 => wpgen t1 (fun v => wpgen (subst x v t2) Q)
  | .var x => hpure False
  | .app t1 t2 => hexists fun H => H ⋆ hpure (triple (.app t1 t2) H Q)
  | .ite t0 t1 t2 =>
    hexists fun b : Bool => hpure (t0 = .val (.bool b)) ⋆ (if b then wpgen t1 Q else wpgen t2 Q)
```

앞에서 보았듯이 `wpgen (subst x v t2) Q` 재귀 호출 때문에 Lean은 이 정의를 받아들이지 않는다. 다음
단계에서 이 문제를 해결한다.
-/

/-!
### `wpgen`으로 계산하기

`wpgen`을 구조적 재귀 함수로 만들려면 실제 치환을 재귀의 잎까지 미룬다. 수행해야 할 치환들을 치환 문맥
`e`에 기록한다. `wpgen e t`는 `t`에 `e`의 모든 바인딩을 치환해 얻은 항 `isubst e t`의 최약 사전 조건을
계산한다.
-/

/-!
#### 문맥

문맥 `e`는 변수와 값을 짝지은 연관 리스트로 표현한다. 치환은 값 안으로 들어가지 않으므로, 값은 자유 변수가
없는 닫힌 것으로 취급한다.
-/

abbrev Ctx := List (String × Val)

/-!
‘반복 치환’ `isubst e t`는 문맥 `e`의 모든 바인딩을 항 `t`에 치환한다. 함수는 항을 재귀적으로 순회하다가
변수를 만나면 문맥 `e`에서 찾는다. 이때 안쪽 바인딩이 바깥쪽 변수를 가리는 경우를 처리해야 한다. 변수
`x`의 바인더를 지나갈 때는 `e`에 들어 있던 `x`의 바인딩을 모두 지운다.

`isubst`를 정의할 때 연관 리스트에서 조회와 삭제를 수행하는 보조 함수 두 개를 사용한다. 조회 연산
`lookup x e`는 찾은 값을 옵션으로 반환한다.
-/

def lookup (x : String) : Ctx → Option Val
  | [] => none
  | (y,v) :: rest => if x = y then some v else lookup x rest

/-!
삭제 연산 `rem x e`는 해당 변수의 바인딩을 걸러 낸 문맥을 반환한다.
-/

def rem (x : String) : Ctx → Ctx
  | [] => []
  | (y,v) :: rest => if x = y then rem x rest else (y,v) :: rem x rest

/-!
이제 `isubst e t`를 항 `t`에 대한 재귀 함수로 정의할 수 있다. 변수 `x`를 만나면 `lookup x e`를 호출하고
이름 `x`의 바인더를 지나갈 때는 `rem x e`를 호출한다.
-/

def isubst (e : Ctx) : Trm → Trm
  | .val v => .val v
  | .var x => match lookup x e with
    | some v => .val v
    | none => .var x
  | .fn x t => .fn x (isubst (rem x e) t)
  | .fixpoint f x t => .fixpoint f x (isubst (rem x (rem f e)) t)
  | .seq t u => .seq (isubst e t) (isubst e u)
  | .app t u => .app (isubst e t) (isubst e u)
  | .letIn x t u => .letIn x (isubst e t) (isubst (rem x e) u)
  | .ite c t u => .ite (isubst e c) (isubst e t) (isubst e u)

/-!
예를 들어 다음에서 바깥쪽 `"x"`는 치환되지만, 바인더 `"x"` 아래에 있는 것은 그대로 남는다.
-/

example : isubst [("x", .int 1)] (.seq (.var "x") (.fn "x" (.var "x"))) =
    .seq (.val (.int 1)) (.fn "x" (.var "x")) := by
  simp [isubst, lookup, rem]

/-!
참고로 문맥 `e`의 바인딩을 순회하며 단일 치환 `subst`를 반복해도 된다. 다만 이 방법은 효율이 떨어지고
증명도 복잡해진다.
-/

/-!
#### 반복 치환의 성질

이 장의 나머지 부분과 다음 장의 건전성 증명에서는 `isubst`에 관한 몇 가지 사실을 쓴다. 증명은 건너뛰어도
된다. 먼저 귀납 원리가 필요하다. `Trm`과 `Val`은 상호 귀납으로 정의했지만 `subst`, `isubst`, `wpgen`은 모두
값에서 멈추므로, 우리 증명에서는 값의 경우에 귀납 가설이 필요 없다. `induction` 전술은 상호 귀납 타입을
바로 지원하지 않으며, `induction t using term_induction`이라고 쓰면 아래 원리를 사용한다.
-/

@[elab_as_elim] theorem term_induction {P : Trm → Prop}
    (valCase : ∀ v, P (.val v)) (varCase : ∀ x, P (.var x))
    (funCase : ∀ x t, P t → P (.fn x t))
    (fixCase : ∀ f x t, P t → P (.fixpoint f x t))
    (appCase : ∀ t u, P t → P u → P (.app t u))
    (seqCase : ∀ t u, P t → P u → P (.seq t u))
    (letCase : ∀ x t u, P t → P u → P (.letIn x t u))
    (ifCase : ∀ c t u, P c → P t → P u → P (.ite c t u)) (t : Trm) : P t := by
  let rec go (t : Trm) : P t :=
    match t with
    | .val v => valCase v
    | .var x => varCase x
    | .fn x u => funCase x u (go u)
    | .fixpoint f x u => fixCase f x u (go u)
    | .app a b => appCase a b (go a) (go b)
    | .seq a b => seqCase a b (go a) (go b)
    | .letIn x a b => letCase x a b (go a) (go b)
    | .ite c a b => ifCase c a b (go c) (go a) (go b)
  exact go t

/-!
빈 문맥을 치환하면 아무것도 바뀌지 않는다. `lookup`과 `rem`을 함께 쓰거나 이어 붙인 문맥에 적용한 결과도
예상한 대로다.
-/

theorem isubst_nil (t : Trm) : isubst [] t = t := by
  induction t using term_induction <;> simp [isubst, rem, lookup, *]

theorem lookup_rem (x y : String) (e : Ctx) :
    lookup x (rem y e) = if x = y then none else lookup x e := by
  induction e with
  | nil => simp [lookup, rem]
  | cons binding e ih =>
    obtain ⟨z, v⟩ := binding
    by_cases xy : x = y <;> by_cases yz : y = z <;> by_cases xz : x = z <;>
      simp_all [rem, lookup]

theorem rem_app (x : String) (e f : Ctx) : rem x (e ++ f) = rem x e ++ rem x f := by
  induction e with
  | nil => rfl
  | cons binding e ih =>
    obtain ⟨y, v⟩ := binding
    by_cases eq : x = y
    · subst y; simpa [rem] using ih
    · simp [rem, eq, ih]

theorem lookup_app (x : String) (e f : Ctx) :
    lookup x (e ++ f) = (lookup x e).orElse (fun _ => lookup x f) := by
  induction e with
  | nil => rfl
  | cons binding e ih =>
    obtain ⟨y, v⟩ := binding
    by_cases eq : x = y <;> simp [lookup, eq, ih, Option.orElse]

/-!
모든 변수의 조회 결과가 같으면 두 문맥은 동치다. 동치인 문맥은 같은 치환 결과를 낸다.
-/

def ctxEquiv (e f : Ctx) := ∀ x, lookup x e = lookup x f

theorem ctx_equiv_rem (x : String) {e f : Ctx} (eq : ctxEquiv e f) : ctxEquiv (rem x e) (rem x f) :=
  fun y => by simp only [lookup_rem, eq y]

theorem isubst_ctx_equiv (t : Trm) {e f : Ctx} (eq : ctxEquiv e f) :
    isubst e t = isubst f t := by
  induction t using term_induction generalizing e f with
  | valCase v => rfl
  | varCase x => simp [isubst, eq x]
  | funCase x t ih => simp [isubst, ih (ctx_equiv_rem x eq)]
  | fixCase f' x t ih => simp [isubst, ih (ctx_equiv_rem x (ctx_equiv_rem f' eq))]
  | appCase t u ih jh => simp [isubst, ih eq, jh eq]
  | seqCase t u ih jh => simp [isubst, ih eq, jh eq]
  | letCase x t u ih jh => simp [isubst, ih eq, jh (ctx_equiv_rem x eq)]
  | ifCase c t u ch ih jh => simp [isubst, ch eq, ih eq, jh eq]

/-!
이어 붙인 문맥을 치환하는 것은 두 문맥을 차례로 치환하는 것과 같고, 단일 치환은 바인딩이 하나인 반복
치환이다. 마지막 두 보조정리는 문맥에 가장 나중에 추가한 바인딩이 어떻게 처리되는지를 말한다. 건전성
증명에서 let 바인딩과 함수를 다룰 때 쓴다.
-/

theorem isubst_app (t : Trm) (e f : Ctx) :
    isubst (e ++ f) t = isubst f (isubst e t) := by
  induction t using term_induction generalizing e f with
  | valCase v => rfl
  | varCase x =>
    cases h : lookup x e <;> simp [isubst, lookup_app, h, Option.orElse]
  | funCase x t ih => simp [isubst, rem_app, ih]
  | fixCase g x t ih => simp [isubst, rem_app, ih]
  | appCase t u ih jh => simp [isubst, ih, jh]
  | seqCase t u ih jh => simp [isubst, ih, jh]
  | letCase x t u ih jh => simp [isubst, rem_app, ih, jh]
  | ifCase c t u ch ih jh => simp [isubst, ch, ih, jh]

theorem subst_eq_isubst_one (x : String) (v : Val) (t : Trm) :
    subst x v t = isubst [(x,v)] t := by
  induction t using term_induction with
  | valCase w => rfl
  | varCase y => by_cases h : y = x <;> simp [subst, isubst, lookup, h]
  | funCase y t ih => by_cases h : y = x <;> simp [subst, isubst, rem, h, ih, isubst_nil]
  | fixCase g y t ih =>
    by_cases hg : g = x <;> by_cases hy : y = x <;>
      simp [subst, isubst, rem, hg, hy, ih, isubst_nil]
  | appCase t u ih jh => simp [subst, isubst, ih, jh]
  | seqCase t u ih jh => simp [subst, isubst, ih, jh]
  | letCase y t u ih jh =>
    by_cases h : y = x <;> simp [subst, isubst, rem, h, ih, jh, isubst_nil]
  | ifCase c t u ch ih jh => simp [subst, isubst, ch, ih, jh]

theorem isubst_rem (x : String) (v : Val) (e : Ctx) (t : Trm) :
    isubst ((x,v) :: e) t = subst x v (isubst (rem x e) t) := by
  rw [subst_eq_isubst_one, ← isubst_app]
  apply isubst_ctx_equiv
  intro y
  by_cases h : y = x <;> cases he : lookup y e <;> simp [lookup, lookup_app, lookup_rem, h, he, Option.orElse]

theorem isubst_rem_2 (f x : String) (vf vx : Val) (e : Ctx) (t : Trm) :
    isubst ((f,vf) :: (x,vx) :: e) t = subst x vx (subst f vf (isubst (rem x (rem f e)) t)) := by
  simp only [subst_eq_isubst_one, ← isubst_app]
  apply isubst_ctx_equiv
  intro y
  by_cases hf : y = f <;> by_cases hx : y = x <;> cases he : lookup y e <;>
    simp [lookup, lookup_app, lookup_rem, hf, hx, he, Option.orElse]

/-!
새로 정의한 `wpgen e t`를 경우별로 살펴보자. 각 경우에 `wpgen e t`는 `isubst e t`의 최약 사전 조건을
뜻한다.
-/

/-!
#### let 바인딩

`wpgen`은 let 바인딩을 만나면 치환을 미루고 현재 문맥을 확장한다. 구체적으로 `wpgen e (.letIn x t1 t2)`에서
`wpgen ((x,v) :: e) t2`를 재귀 호출한다. 정의는 다음과 같다.

```lean
  | .letIn x t1 t2 => wpgen e t1 (fun v => wpgen ((x,v) :: e) t2 Q)
```
-/

/-!
#### 변수

`wpgen`은 변수 `x`를 만나면 `lookup x e`를 호출한다. `e`가 `x`를 `v`에 바인딩했다면 조회 결과는
`some v`이고 `wpgen`은 값 `v`의 최약 사전 조건인 `Q v`를 반환한다. `x`에 바인딩이 없으면 조회 결과는
`none`이고 `wpgen`은 실행이 막힌 프로그램의 최약 사전 조건인 `hpure False`를 반환한다.

```lean
  | .var x =>
    match lookup x e with
    | some v => Q v
    | none => hpure False
```
-/

/-!
#### 함수 적용

문맥을 쓰는 정의에서는 `triple t H Q` 안의 항 `t`를 `isubst e t`로 바꿔야 한다.

```lean
  | .app t1 t2 => hexists fun H => H ⋆ hpure (triple (isubst e (.app t1 t2)) H Q)
```
-/

/-!
#### 함수 정의

항이 함수 정의라고 하자. 예를 들어 `.fn x t1`이 있다. 여기서도 공식 `wpgen e (.fn x t1)`은
`isubst e (.fn x t1)`의 최약 사전 조건이다. `isubst`의 정의를 펼치면 항 `.fn x (isubst (rem x e) t1)`을
얻는다. 이 항을 평가하면 본문이 같은 함수 값이 나오고, 그 값의 최약 사전 조건은
`Q (.fn x (isubst (rem x e) t1))`이다. 따라서 `wpgen e t`는 함수와 재귀 함수를 다음과 같이 처리한다.

```lean
  | .fn x t1 => Q (.fn x (isubst (rem x e) t1))
  | .fixpoint f x t1 => Q (.fixpoint f x (isubst (rem x (rem f e)) t1))
```
-/

/-!
#### 실행할 수 있는 `wpgen`

이제 Lean이 구조적 재귀로 받아들이며 분리 논리에서 최약 사전 조건을 실제로 계산할 수 있는 `wpgen`에
이르렀다. 여기서 ‘계산’이란 Lean이 증명을 검사하면서 정의를 펼친다는 뜻이다. 결과는 힙 술어이지 `#eval`로
출력할 수 있는 데이터가 아니다. 뒤에서 두 번 더 다듬을 것이므로 이 첫 판본은 `WpgenExec1` 이름공간에 둔다.
-/

namespace WpgenExec1

def wpgen (e : Ctx) (t : Trm) (Q : Post) : Hprop :=
  match t with
  | .val v => Q v
  | .fn x t1 => Q (.fn x (isubst (rem x e) t1))
  | .fixpoint f x t1 => Q (.fixpoint f x (isubst (rem x (rem f e)) t1))
  | .seq t1 t2 => wpgen e t1 (fun _ => wpgen e t2 Q)
  | .letIn x t1 t2 => wpgen e t1 (fun v => wpgen ((x,v) :: e) t2 Q)
  | .var x =>
    match lookup x e with
    | some v => Q v
    | none => hpure False
  | .app t1 t2 => hexists fun H => H ⋆ hpure (triple (isubst e (.app t1 t2)) H Q)
  | .ite t0 t1 t2 =>
    hexists fun b : Bool =>
      hpure (isubst e t0 = .val (.bool b)) ⋆ (if b then wpgen e t1 Q else wpgen e t2 Q)

/-!
다음 장에서 `wpgen` 최종 판본의 건전성을 증명한다. 여기서는 먼저 건전성이 무슨 뜻인지 진술하고 구체적인
프로그램 검증에 적용하는 방법을 살펴본다.
-/

def WpgenSound : Prop := ∀ (e : Ctx) (t : Trm) (Q : Post), wpgen e t Q ⊢ₕ wp (isubst e t) Q

/-!
이 건전성을 코드가 알려진 함수의 호출을 다루는 추론 규칙과 결합하면 유용한 따름정리를 얻는다. 그 규칙을
`wp` 방식으로 떠올려 보자.
-/

example (x : String) (v : Val) (t1 : Trm) (Q : Post) :
    wp (subst x v t1) Q ⊢ₕ wp (.app (.val (.fn x t1)) (.val v)) Q := wp_app_fun x v t1 Q

/-!
위 규칙을 `wpgen`에 대한 규칙으로 바꾸는 과정은 세 단계다.

첫째, `wp_equiv`에 따르면 호출의 트리플은 `wp`를 향한 함의다. 위 규칙을 쓰면 `H ⊢ₕ wp (subst x v t1) Q`만
증명하면 된다.

둘째, `subst x v t1`과 `isubst [(x,v)] t1`은 같다. 보조정리 `subst_eq_isubst_one`이 바로 이 등식이다.

셋째, `WpgenSound`에 따르면 `wpgen [(x,v)] t1 Q`가 `wp (isubst [(x,v)] t1) Q`를 함의하므로 전제를
`wpgen [(x,v)] t1 Q`로 바꿀 수 있다. 이렇게 얻은 다음 보조정리가 전술 `xwp`의 구현에서 핵심 역할을 한다.
건전성은 `sound`라는 이름의 가정으로 둔다.
-/

theorem triple_app_fun_from_wpgen (sound : WpgenSound) {f v : Val} {x : String} {t1 : Trm}
    {H : Hprop} {Q : Post} (code : f = .fn x t1) (pre : H ⊢ₕ wpgen [(x,v)] t1 Q) :
    triple (.app (.val f) (.val v)) H Q := by
  subst f
  apply (wp_equiv _ _ _).mp
  refine himpl_trans ?_ (wp_app_fun x v t1 Q)
  rw [subst_eq_isubst_one]
  exact himpl_trans pre (sound _ _ _)

end WpgenExec1

/-!
#### 구체적인 프로그램에서 `wpgen` 실행하기

실제 프로그램에서 `wpgen`을 계산해 보자. 참조 셀의 값을 1만큼 늘리는 함수 `incr`를 떠올려 보자. 여기서는
`LibSepReference`의 언어로 다시 정의한다. 그 파일에 트리플로 제공되지 않는 정수 덧셈의 명세도 함께
진술한다.
-/

namespace ExamplePrograms

def incr : Val :=
  .fn "p" <|
  .letIn "n" (.app (.val (.prim .get)) (.var "p")) <|
  .letIn "m" (.app (.app (.val (.prim .add)) (.var "n")) (.val (.int 1))) <|
  .app (.app (.val (.prim .set)) (.var "p")) (.var "m")

theorem triple_add (a b : Int) :
    triple (binary .add (.int a) (.int b)) hempty (fun r => hpure (r = .int (a + b))) :=
  fun _ hs => .binop (.add a b) (fun _ hr => ⟨hr, hs⟩)

end ExamplePrograms

open ExamplePrograms

/-!
위 보조정리로 `incr`의 명세를 증명하려고 하면, 목표에는 문맥 `[("p", .loc p)]`에서 `incr`의 본문에 적용한
`wpgen`이 나온다. `wpgen`, `isubst`, `lookup`의 정의로 단순화하면 다음 공식이 된다.
-/

example (sound : WpgenExec1.WpgenSound) (p : Loc) (n : Int)
    (formula : p ↦ₕ .int n ⊢ₕ
      hexists fun H => H ⋆ hpure (triple (unary .get (.loc p)) H fun v =>
        hexists fun H => H ⋆ hpure (triple (binary .add v (.int 1)) H fun w =>
          hexists fun H => H ⋆ hpure (triple (binary .set (.loc p) w) H fun _ =>
            p ↦ₕ .int (n + 1))))) :
    triple (.app (.val incr) (.val (.loc p))) (p ↦ₕ .int n) (fun _ => p ↦ₕ .int (n + 1)) := by
  apply WpgenExec1.triple_app_fun_from_wpgen sound rfl
  simp only [WpgenExec1.wpgen, isubst, lookup, String.reduceEq, reduceIte]
  -- 이 지점의 목표를 확인하자.
  exact formula

/-!
목표는 `H ⊢ₕ F Q` 꼴이다. `H`는 사전 조건, `Q`는 사후 조건이며 `F`는 함수 `incr`의 본문을 나타내는 공식이다.
공식 안에는 프로그램이 사용하는 기본 연산의 트리플이 보인다. 그래도 이 목표만 보고 원래 프로그램을
알아보기는 쉽지 않다. 이제 `wpgen`의 출력을 사람이 읽기 쉽고 원래 소스 코드와 비슷한 형태로 바꿔 보자.
-/

/-!
#### `wpgen`의 귀결 성질과 프레임 성질
-/

namespace WpgenExec1

/-!
##### 연습문제: 별 3개, 표준, 특히 유용 (wpgen_conseq)

`wpgen e t`가 `wp t`와 같은 귀결 규칙을 만족함을 증명하라. 명제는 앞 장의 `wp_conseq`에서 가져왔다. 힌트:
`induction t using term_induction generalizing e Q1 Q2`로 증명을 시작하라.
-/

theorem wpgen_conseq (t : Trm) (e : Ctx) {Q1 Q2 : Post} (post : qimpl Q1 Q2) :
    wpgen e t Q1 ⊢ₕ wpgen e t Q2 := by
  sorry

/-!
##### 연습문제: 별 4개, 표준, 특히 유용 (wpgen_frame)

`wpgen e t`가 `wp t`와 같은 프레임 규칙을 만족함을 증명하라. 명제는 앞 장의 `wp_frame`에서 가져왔다. 순차
실행을 다루는 경우가 까다롭다.
-/

theorem wpgen_frame (t : Trm) (e : Ctx) (H : Hprop) (Q : Post) :
    wpgen e t Q ⋆ H ⊢ₕ wpgen e t (fun v => Q v ⋆ H) := by
  sorry

end WpgenExec1

/-!
### `wpgen`의 출력을 읽기 쉽게 만들기

`wpgen`이 생성하는 공식을 읽기 쉽게 하려면 세 단계를 거친다.

  - 먼저 `wpgen`의 정의에서 `fun (Q : Post) =>`를 패턴 매칭의 각 분기 안으로 옮긴다.
  - 이어서 분기마다 보조 정의를 하나씩 도입한다.
  - 마지막으로 각 보조 정의에 표기법을 부여한다.
-/

/-!
#### 가독성 개선 1단계: 함수를 각 분기 안으로 옮기기

예를 들어 `Q`가 `wpgen`의 인자였을 때의 분기 `| .val v => Q v`를 `| .val v => fun Q => Q v`로 바꾼다. 두
형태는 동치다. 이제 `wpgen e t`의 결과 타입은 `Post → Hprop`이다. 앞으로 이 타입을 `Formula`라고 줄여 쓴다.
특히 타입이 `Formula → Formula`인 결합자 `mkstruct`를 정의할 때 읽기 편해진다.
-/

abbrev Formula := Post → Hprop

/-!
#### 순차 실행의 가독성 개선 2단계와 3단계

`wpgen`의 정의에는 다음 분기가 있다.

```lean
  | .seq t1 t2 => fun Q => wpgen e t1 (fun _ => wpgen e t2 Q)
```

이 분기를 다음과 같이 쓸 수도 있다.

```lean
  | .seq t1 t2 => wpgenSeq (wpgen e t1) (wpgen e t2)
```

이제 각 분기가 반환하는 결과에 이름을 붙이는 보조 정의를 도입한다. 구체적으로 위의 첫 번째 분기를 동치인
두 번째 형태로 바꾼다. 여기서 `wpgenSeq`는 다음과 같이 정의한다. 정의의 `F`와 `G`는 각각 재귀 호출
`wpgen e t1`과 `wpgen e t2`의 결과를 나타낸다.
-/

def wpgenSeq (F G : Formula) : Formula := fun Q => F (fun _ => G Q)

/-!
끝으로 각 경우의 표기법을 정한다. 순차 실행은 `wpgenSeq F G` 꼴의 공식이 `Seq' F ; G`로 표시되도록 한다.
Lean의 `notation` 명령은 표기를 읽는 방법과 목표에 출력하는 방법을 함께 정의한다. 표기는
`FormulaNotation` 이름공간의 `scoped` 표기로 두어 `open FormulaNotation`을 한 뒤에만 쓸 수 있게 한다.
숫자는 우선순위이며, 괄호가 필요한 곳을 정한다.
-/

namespace FormulaNotation

scoped notation:68 "Seq' " F:69 " ; " G:68 => wpgenSeq F G

end FormulaNotation

/-!
#### 가독성 개선 2단계: 다른 구문을 위한 보조 정의

순차 실행에서 사용한 방법을 나머지 항 구문에도 적용한다.
-/

def wpgenVal (v : Val) : Formula := fun Q => Q v

def wpgenLet (F : Formula) (G : Val → Formula) : Formula := fun Q => F (fun v => G v Q)

def wpgenIf (t : Trm) (F G : Formula) : Formula := fun Q =>
  hexists (fun (b : Bool) => hstar (hpure (t = .val (.bool b))) (if b then F Q else G Q))

def wpgenFail : Formula := fun _ => hpure False

def wpgenVar (e : Ctx) (x : String) : Formula :=
  match lookup x e with
  | some v => wpgenVal v
  | none => wpgenFail

def wpgenApp (t : Trm) : Formula := fun Q => hexists (fun H => hstar H (hpure (triple t H Q)))

/-!
새로운 `wpgen`의 정의는 다음과 같다.
-/

namespace WpgenExec2

def wpgen (e : Ctx) : Trm → Formula
  | .val v => wpgenVal v
  | .var x => wpgenVar e x
  | .fn x t1 => wpgenVal (.fn x (isubst (rem x e) t1))
  | .fixpoint f x t1 => wpgenVal (.fixpoint f x (isubst (rem x (rem f e)) t1))
  | .app t1 t2 => wpgenApp (isubst e (.app t1 t2))
  | .seq t1 t2 => wpgenSeq (wpgen e t1) (wpgen e t2)
  | .letIn x t1 t2 => wpgenLet (wpgen e t1) (fun v => wpgen ((x,v) :: e) t2)
  | .ite t0 t1 t2 => wpgenIf (isubst e t0) (wpgen e t1) (wpgen e t2)

end WpgenExec2

/-!
달라진 것은 표현뿐이다. 두 판본은 같은 힙 술어를 계산한다.
-/

theorem wpgenExec2_eq_wpgenExec1 (t : Trm) (e : Ctx) (Q : Post) :
    WpgenExec2.wpgen e t Q = WpgenExec1.wpgen e t Q := by
  induction t using term_induction generalizing e Q with
  | varCase x =>
    cases h : lookup x e <;>
      simp [WpgenExec1.wpgen, WpgenExec2.wpgen, wpgenVar, wpgenVal, wpgenFail, h]
  | seqCase t u ih jh => simp [WpgenExec1.wpgen, WpgenExec2.wpgen, wpgenSeq, ih, jh]
  | letCase x t u ih jh => simp [WpgenExec1.wpgen, WpgenExec2.wpgen, wpgenLet, ih, jh]
  | ifCase c t u _ ih jh => simp [WpgenExec1.wpgen, WpgenExec2.wpgen, wpgenIf, ih, jh]
  | _ => rfl

/-!
#### 가독성 개선 3단계: 보조 정의에 표기 부여하기

순차 실행에 도입한 표기법을 나머지 항 구문에도 확장한다. 키워드마다 끝에 작은따옴표를 붙여 Lean의 `if`,
`let`이나 평범한 이름과 겹치지 않게 한다.

`Let'`은 변수를 바인딩하므로 `notation`만으로는 같은 형태로 다시 출력되지 않는다. 그래서 구문과 이를
`wpgenLet`으로 펼치는 매크로를 선언하고, `wpgenLet F (fun x => G)`를 어떻게 표시할지 Lean에 알려 주는
‘unexpander’를 더한다.
-/

namespace FormulaNotation

scoped notation:69 "Val' " v:max => wpgenVal v
scoped notation:69 "App' " t:max => wpgenApp t
scoped notation:69 "Fail'" => wpgenFail
scoped notation:68 "If' " c:max " Then' " F:69 " Else' " G:68 => wpgenIf c F G

scoped syntax:68 "Let' " ident " := " term:69 " in " term:68 : term

scoped macro_rules
  | `(Let' $x:ident := $F in $G) => `(wpgenLet $F (fun $x => $G))

@[scoped app_unexpander wpgenLet]
def unexpandLet : Lean.PrettyPrinter.Unexpander
  | `($_ $F fun $x:ident => $G) => `(Let' $x:ident := $F in $G)
  | _ => throw ()

end FormulaNotation

/-!
#### 표기법을 적용한 `wpgen`의 실행 예

다시 `incr` 예제로 돌아가자. 새 정의와 표기를 쓰면 본문에 대해 계산한 공식은 다음과 같다.
-/

section
open FormulaNotation

example (p : Loc) :
    WpgenExec2.wpgen [("p", .loc p)]
      (.letIn "n" (.app (.val (.prim .get)) (.var "p")) <|
        .letIn "m" (.app (.app (.val (.prim .add)) (.var "n")) (.val (.int 1))) <|
        .app (.app (.val (.prim .set)) (.var "p")) (.var "m")) =
    Let' n := App' (unary .get (.loc p)) in
    Let' m := App' (binary .add n (.int 1)) in
    App' (binary .set (.loc p) m) := by
  simp only [WpgenExec2.wpgen, isubst, lookup, String.reduceEq, reduceIte, unary, binary]

end

/-!
증명 목표에서는 바인딩된 변수의 이름을 `wpgen`의 정의에서 가져오므로 `n`, `m`이 아니라 모두 `v`로
표시되고, `unary`와 `binary`는 펼쳐진 모습으로 나온다. 이런 세부 사항을 제외하면 공식은 소스 코드와 똑같이
읽힌다.

`wpgen`에 중간 정의를 추가하고 항 구문마다 표기를 도입했다. 그 결과 어떤 항 `t`를 입력해도 `wpgen`은 원래
항 `t`의 소스 코드와 닮은, 읽기 쉬운 공식을 출력한다.
-/

/-!
### 구조 규칙을 처리하도록 `wpgen` 확장하기

지금까지 정의한 `wpgen`에는 항에 대한 추론 규칙이 반영되어 있다. 연습문제 `wpgen_conseq`와
`wpgen_frame`에 따르면 `wpgen`은 구조 규칙도 만족한다. 그런데 구체적인 프로그램 `t`를 검증하다 보면 이미
`wpgen [] t`를 단순화한 상태라서 두 보조정리를 적용하기 어렵다.

프로그램을 검증하는 도중에도 두 규칙을 쉽게 적용하도록 `wpgen`의 정의를 조정한다. 단순화를 마친 뒤에도 귀결
규칙과 프레임 규칙이 성립한다는 사실이 드러나게 한다.
-/

/-!
#### `wpgen`의 정의에 `mkstruct` 도입하기

`wpgen`의 재귀 단계마다 `mkstruct`라는 술어를 추가한다. 이 술어는 그 자리에서 구조 규칙을 적용할 수 있음을
나타낸다. 모든 분기가 `mkstruct (...)` 꼴이 되므로 `wpgen e t`의 출력은 항상 `mkstruct F` 꼴이다. 여기서
공식 `F`는 `t`의 최약 사전 조건을 나타낸다. 이제 `mkstruct`가 만족해야 하는 성질을 살펴보자.
-/

/-!
#### `mkstruct`의 성질

`mkstruct`는 각 분기에서 계산한 공식을 변환하므로 타입은 `Formula → Formula`이어야 한다. 필요한 네 성질을
구조체에 모아 두자. `MkstructProp M` 타입의 값은 함수 `M`이 네 성질을 모두 만족한다는 증명이다.

각 필드의 역할은 다음과 같다.

  - `frame`과 `conseq`는 최약 사전 조건으로 표현한 프레임 규칙 `wp_frame`과 귀결 규칙 `wp_conseq`에
    해당한다.
  - `erase`는 프레임 규칙이나 귀결 규칙이 필요 없을 때 출력 맨 앞의 `mkstruct`를 제거하게 해 준다.
  - `monotone`은 `wpgen`의 건전성 증명을 마치는 데 필요하다. `mkstruct`는 공변이어야 한다. 즉 `F`가
    `G`를 함의하면 `mkstruct F`도 `mkstruct G`를 함의해야 한다.
-/

structure MkstructProp (M : Formula → Formula) : Prop where
  frame : ∀ F H Q, M F Q ⋆ H ⊢ₕ M F (fun v => Q v ⋆ H)
  conseq : ∀ F Q1 Q2, qimpl Q1 Q2 → M F Q1 ⊢ₕ M F Q2
  erase : ∀ F Q, F Q ⊢ₕ M F Q
  monotone : ∀ F G, (∀ Q, F Q ⊢ₕ G Q) → ∀ Q, M F Q ⊢ₕ M G Q

/-!
#### `mkstruct`의 구현

`mkstruct`에 필요한 네 성질을 모두 만족하는 술어가 실제로 존재한다. 처음에는 정의가 뜻밖으로 보일 수 있다.
여기서는 정의나 뒤따르는 증명의 세부 사항보다 필요한 성질을 만족하는 `mkstruct`를 구성할 수 있다는 점에
주목하자.
-/

def mkstruct (F : Formula) : Formula := fun Q =>
  hexists (fun R => hstar (F R) (qwand R Q))

/-!
분리 함의가 낯설다면 분리 논리의 모든 구조 규칙을 한꺼번에 표현하는 `wp_ramified`를 떠올려 보자. 분리 함의를
쓰지 않고 풀어 쓰면 `mkstruct F`의 뜻이 드러난다. 현재 상태에서 프로그램을 실행해 사후 조건 `Q`를 얻는 것은
다음 두 조건이 함께 성립하는 것과 동치다. 공식 `F`가 현재 상태의 일부에서 사후 조건 `R`을 내는 프로그램을
나타내고, 그 사후 조건 `R`에 상태의 나머지 부분(`H`)을 더하면 `Q`를 함의한다.
-/

def mkstruct' (F : Formula) : Formula := fun Q =>
  hexists fun R : Post => hexists fun H : Hprop =>
    hstar (F R) (hstar H (hpure (qimpl (fun v => hstar (R v) H) Q)))

theorem mkstruct_eq_mkstruct' : mkstruct = mkstruct' := by
  funext F Q
  apply himpl_antisymm
  · rintro s ⟨R, hs⟩
    refine ⟨R, qwand R Q, himpl_frame_r (F R) ?_ s hs⟩
    exact fun h wand => (hstar_pure_r _ _ _).mpr ⟨qwand_cancel R Q, wand⟩
  · rintro s ⟨R, H, hs⟩
    refine ⟨R, himpl_frame_r (F R) ?_ s hs⟩
    intro h rest
    obtain ⟨post, hh⟩ := (hstar_pure_r _ _ _).mp rest
    exact qwand_equiv.mpr post h hh

/-!
`mkstruct`의 네 성질은 쉽게 확인할 수 있다.
-/

theorem mkstruct_frame (F : Formula) (H : Hprop) (Q : Post) :
    himpl (hstar (mkstruct F Q) H) (mkstruct F (fun v => hstar (Q v) H)) := by
  rintro s ⟨a, b, dab, ⟨R, fa⟩, hb, rfl⟩
  refine ⟨R, ?_⟩
  have tripleStar : hstar (hstar (F R) (qwand R Q)) H (SLF.LibSepFmap.union a b) :=
    ⟨a, b, dab, fa, hb, rfl⟩
  rw [hstar_assoc] at tripleStar
  exact hstar_mono (himpl_refl _) (hstar_qwand R Q H) _ tripleStar

theorem mkstruct_conseq (F : Formula) {Q R : Post} (post : qimpl Q R) :
    himpl (mkstruct F Q) (mkstruct F R) := by
  rintro s ⟨P, hs⟩
  exact ⟨P, hstar_mono (himpl_refl _) (qwand_himpl (fun _ => himpl_refl _) post) s hs⟩

theorem mkstruct_erase (F : Formula) (Q : Post) : himpl (F Q) (mkstruct F Q) := by
  intro s fs
  refine ⟨Q, s, SLF.LibSepFmap.empty, SLF.LibSepFmap.disjoint_empty s, fs, ?_,
    (SLF.LibSepFmap.union_empty_r s).symm⟩
  exact fun v => himpl_hempty_hwand_same (Q v) _ rfl

theorem mkstruct_monotone {F G : Formula} (imp : ∀ R, himpl (F R) (G R)) (Q : Post) :
    himpl (mkstruct F Q) (mkstruct G Q) := by
  rintro s ⟨R, hs⟩
  exact ⟨R, hstar_mono (imp R) (himpl_refl _) s hs⟩

theorem mkstruct_prop : MkstructProp mkstruct where
  frame := mkstruct_frame
  conseq F _ _ post := mkstruct_conseq F post
  erase := mkstruct_erase
  monotone _ _ imp := mkstruct_monotone imp

/-!
#### `mkstruct`를 포함한 `wpgen`의 정의

이전 정의의 모든 분기 앞에 술어 `mkstruct`를 붙여 `wpgen`을 다듬는다. 이 판본은 함수 정의를 값으로 취급하며
본문 안을 들여다보지 않는다. 이름 `wpgen`은 지역 함수의 본문까지 처리하는 최종 판본을 위해 남겨 두고, 이
판본은 `wpgenClosedFun`이라고 부른다. 최종 판본은 ‘선택 학습’ 절에서 소개한다.
-/

def wpgenClosedFun (e : Ctx) : Trm → Formula
  | .val v => mkstruct (wpgenVal v)
  | .var x => mkstruct (wpgenVar e x)
  | .fn x t => mkstruct (wpgenVal (.fn x (isubst (rem x e) t)))
  | .fixpoint f x t => mkstruct (wpgenVal (.fixpoint f x (isubst (rem x (rem f e)) t)))
  | .app t u => mkstruct (wpgenApp (isubst e (.app t u)))
  | .seq t u => mkstruct (wpgenSeq (wpgenClosedFun e t) (wpgenClosedFun e u))
  | .letIn x t u => mkstruct (wpgenLet (wpgenClosedFun e t) (fun v => wpgenClosedFun ((x,v) :: e) u))
  | .ite c t u => mkstruct (wpgenIf (isubst e c) (wpgenClosedFun e t) (wpgenClosedFun e u))

/-!
`wpgen`의 출력을 읽기 편하게 `mkstruct F`를 `§F`로 표시하는 짧은 표기를 도입한다.
-/

namespace FormulaNotation

scoped notation:max "§" F:max => mkstruct F

end FormulaNotation

/-!
이 판본으로 실제 증명을 하려면 건전성이 필요하다. 다음 장에서 `wpgen` 최종 판본을 대상으로 이런 증명을
구문별로 자세히 설명한다. 아래 증명은 같은 계획을 짧게 따른 것이므로 건너뛰어도 된다. 각 구문에서
`mkstruct`를 뺀 공식은 해당하는 `wp` 규칙 덕분에 건전하고, `mkstruct`는 `wp_ramified`에 따라 건전성을
보존한다.
-/

theorem wpgenClosedFun_sound (e : Ctx) (t : Trm) (Q : Post) :
    wpgenClosedFun e t Q ⊢ₕ wp (isubst e t) Q := by
  have struct {t : Trm} {F : Formula} (sound : ∀ R, F R ⊢ₕ wp t R) (Q : Post) :
      mkstruct F Q ⊢ₕ wp t Q := by
    rintro s ⟨R, hs⟩
    exact wp_ramified t R Q s (himpl_frame_l _ (sound R) s hs)
  induction t using term_induction generalizing e Q with
  | valCase v => exact struct (wp_val v) Q
  | funCase x t _ => exact struct (wp_fun x _) Q
  | fixCase f x t _ => exact struct (wp_fix f x _) Q
  | varCase x =>
    simp only [wpgenClosedFun, wpgenVar, isubst]
    cases lookup x e with
    | none => exact struct (fun _ => wp_var x _) Q
    | some v => exact struct (wp_val v) Q
  | appCase t u _ _ =>
    refine struct (fun R s hs => ?_) Q
    obtain ⟨H, hs⟩ := hs
    obtain ⟨run, pre⟩ := (hstar_pure_r _ _ _).mp hs
    exact run s pre
  | seqCase t u ih jh =>
    exact struct (fun R s hs => .seq (ih e _ s hs) (fun _ _ next => jh e R _ next)) Q
  | letCase x t u ih jh =>
    refine struct (fun R s hs => .letIn (ih e _ s hs) (fun v s' next => ?_)) Q
    rw [← isubst_rem]
    exact jh _ R _ next
  | ifCase c t u _ ih jh =>
    refine struct (fun R s hs => ?_) Q
    obtain ⟨b, hs⟩ := hs
    obtain ⟨eq, branch⟩ := (hstar_pure_l _ _ _).mp hs
    simp only [isubst, eq]
    apply Eval.ite b
    cases b with
    | false => exact jh e R s branch
    | true => exact ih e R s branch

/-!
앞에서처럼 건전성으로부터 함수 호출의 트리플을 증명하는 규칙을 얻는다.
-/

theorem triple_app_fun_from_wpgen {f v : Val} {x : String} {t1 : Trm} {H : Hprop} {Q : Post}
    (code : f = .fn x t1) (pre : H ⊢ₕ wpgenClosedFun [(x,v)] t1 Q) :
    triple (.app (.val f) (.val v)) H Q := by
  subst f
  apply (wp_equiv _ _ _).mp
  refine himpl_trans ?_ (wp_app_fun x v t1 Q)
  rw [subst_eq_isubst_one]
  exact himpl_trans pre (wpgenClosedFun_sound _ _ _)

/-!
### X 전술 구현

#### X 전술 구현에 필요한 보조정리

검증 체계를 구성하는 마지막 단계는 `wpgen`이 만든 공식을 다룰 보조정리와 전술을 마련하는 것이다. 각 항
구문과 `mkstruct`에 대해 그 구문을 제거하는 전용 보조정리를 하나씩 도입한다. 이름은 x로 시작한다.

`xstruct_lemma`는 `mkstruct_erase`를 다시 표현한 것이다.
-/

theorem xstruct_lemma {F : Formula} {H : Hprop} {Q : Post} (M : H ⊢ₕ F Q) : H ⊢ₕ mkstruct F Q :=
  himpl_trans M (mkstruct_erase F Q)

/-!
`xval_lemma`, `xlet_lemma`, `xseq_lemma`는 `wpgenVal`, `wpgenLet`, `wpgenSeq`의 정의를 펼쳐 쓴 것이다. 정의를
펼치기만 하므로 가정이 그대로 증명이 된다.
-/

theorem xval_lemma {v : Val} {H : Hprop} {Q : Post} (M : H ⊢ₕ Q v) : H ⊢ₕ wpgenVal v Q := M

theorem xlet_lemma {F : Formula} {G : Val → Formula} {H : Hprop} {Q : Post}
    (M : H ⊢ₕ F (fun v => G v Q)) : H ⊢ₕ wpgenLet F G Q := M

theorem xseq_lemma {F G : Formula} {H : Hprop} {Q : Post}
    (M : H ⊢ₕ F (fun _ => G Q)) : H ⊢ₕ wpgenSeq F G Q := M

/-!
`xapp_lemma`는 함수 적용에서 `wpgen`이 생성한 목표에 적용한다. 이때 증명할 명제는 `H ⊢ₕ wpgenApp t Q`
꼴이다. `xapp_lemma`는 함수의 명세 트리플로 그 함수의 호출을 추론할 수 있도록 프레임·귀결 규칙을 다시
표현한다.
-/

theorem xapp_lemma {t : Trm} {H H1 H2 : Hprop} {Q Q1 : Post} (M : triple t H1 Q1)
    (WH : H ⊢ₕ H1 ⋆ H2) (WQ : qimpl (fun v => Q1 v ⋆ H2) Q) : H ⊢ₕ wpgenApp t Q :=
  fun _ hs => ⟨H, (hstar_pure_r _ _ _).mpr ⟨triple_conseq WH (triple_frame M) WQ, hs⟩⟩

/-!
조건식에서는 `xif_lemma`가 불리언에 대한 경우 분석을 수행한다.
-/

theorem xif_lemma {b : Bool} {F G : Formula} {H : Hprop} {Q : Post}
    (yes : b = true → H ⊢ₕ F Q) (no : b = false → H ⊢ₕ G Q) :
    H ⊢ₕ wpgenIf (.val (.bool b)) F G Q := by
  intro s hs
  refine ⟨b, (hstar_pure_l _ _ _).mpr ⟨rfl, ?_⟩⟩
  cases b with
  | false => exact no rfl s hs
  | true => exact yes rfl s hs

/-!
`xwp_lemma`는 `triple_app_fun_from_wpgen`의 다른 이름이다. 함수 적용의 트리플을 증명할 때 사용한다.
-/

theorem xwp_lemma {f v : Val} {x : String} {t1 : Trm} {H : Hprop} {Q : Post}
    (code : f = .fn x t1) (pre : H ⊢ₕ wpgenClosedFun [(x,v)] t1 Q) :
    triple (.app (.val f) (.val v)) H Q := triple_app_fun_from_wpgen code pre

/-!
`xapp_lemma`를 쓸 때마다 두 가지 정리 작업이 되풀이된다. 첫째는 전제 `H ⊢ₕ H1 ⋆ H2`다. 현재 상태 `H`에서
호출할 함수의 사전 조건 `H1`을 찾고 프레임 `H2`를 계산해야 한다. 다음 보조정리들은 우리가 만나는 형태를
처리한다. `H1`이 상태 전체이거나, 비어 있거나, 상태의 왼쪽 또는 오른쪽 부분에 들어 있는 경우다.
-/

theorem xframe_here (H : Hprop) : H ⊢ₕ H ⋆ hempty := by
  rw [hstar_hempty_r]
  exact himpl_refl H

theorem xframe_all (F : Hprop) : F ⊢ₕ hempty ⋆ F := by
  rw [hstar_hempty_l]
  exact himpl_refl F

theorem xframe_left {A B H F : Hprop} (M : A ⊢ₕ H ⋆ F) : A ⋆ B ⊢ₕ H ⋆ (F ⋆ B) := by
  rw [← hstar_assoc]
  exact himpl_frame_l B M

theorem xframe_right {A B H F : Hprop} (M : B ⊢ₕ H ⋆ F) : A ⋆ B ⊢ₕ H ⋆ (A ⋆ F) := by
  rw [hstar_left_comm]
  exact himpl_frame_r A M

/-!
둘째는 사후 조건에 관한 전제다. 호출한 함수의 명세는 결과 `r`에 대해 `r = v`라고 말하는 경우가 많다. 이
등식만 있을 수도 있고 상태에 대한 설명이 함께 있을 수도 있으며, 존재 한정자 아래에 놓이기도 한다. 어느
경우든 `r`을 그 값으로 바꾸고 계속 진행하면 된다.
-/

theorem xpost_eq {v : Val} {H F : Hprop} {Q : Post} (M : H ⋆ F ⊢ₕ Q v) :
    qimpl (fun r => (hpure (r = v) ⋆ H) ⋆ F) Q := by
  intro r s hs
  rw [hstar_assoc] at hs
  obtain ⟨rfl, rest⟩ := (hstar_pure_l _ _ _).mp hs
  exact M s rest

theorem xpost_pure {v : Val} {F : Hprop} {Q : Post} (M : F ⊢ₕ Q v) :
    qimpl (fun r => hpure (r = v) ⋆ F) Q := by
  intro r s hs
  obtain ⟨rfl, rest⟩ := (hstar_pure_l _ _ _).mp hs
  exact M s rest

theorem xpost_exists {α : Sort _} {f : α → Val} {J : α → Hprop} {F : Hprop} {Q : Post}
    (M : ∀ x, J x ⋆ F ⊢ₕ Q (f x)) :
    qimpl (fun r => hexists (fun x => hpure (r = f x) ⋆ J x) ⋆ F) Q := by
  rintro r _ ⟨a, b, d, ⟨x, ha⟩, hb, rfl⟩
  obtain ⟨rfl, ja⟩ := (hstar_pure_l _ _ _).mp ha
  exact M x _ ⟨a, b, d, ja, hb, rfl⟩

/-!
#### X 보조정리를 사용하는 증명 예제

X 보조정리를 사용하면 검증용 증명 스크립트가 어떻게 간결해지는지 살펴보자. 먼저 `xwp_lemma`로 증명을
시작하고 `simp only`로 `wpgenClosedFun`을 계산한다. 이때 나오는 목표를 보면 모든 노드가 `§`로 표시되는
`mkstruct`로 시작하고 프로그램의 변수는 모두 사라졌다. 그다음부터는 단계마다 공식의 구문을 하나씩 제거한다.
-/

namespace ProofsWithXlemmas

open FormulaNotation

theorem triple_incr (p : Loc) (n : Int) :
    triple (.app (.val incr) (.val (.loc p))) (p ↦ₕ .int n) (fun _ => p ↦ₕ .int (n + 1)) := by
  apply xwp_lemma rfl
  simp only [wpgenClosedFun, isubst, lookup, String.reduceEq, reduceIte]
  -- `incr`의 본문에서 첫 번째 명령을 읽는다.
  apply xstruct_lemma
  apply xlet_lemma
  apply xstruct_lemma
  apply xapp_lemma (triple_get _ _) (xframe_here _)
  apply xpost_eq
  rw [hstar_hempty_r]
  -- 덧셈은 힙을 건드리지 않으므로 상태 전체를 프레임으로 둔다.
  apply xstruct_lemma
  apply xlet_lemma
  apply xstruct_lemma
  apply xapp_lemma (triple_add _ _) (xframe_all _)
  apply xpost_pure
  -- 마지막 명령은 참조에 값을 쓴다.
  apply xstruct_lemma
  apply xapp_lemma (triple_set _ _ _) (xframe_here _)
  intro _
  rw [hstar_hempty_r]
  exact himpl_refl _

/-!
`Rules` 장의 함수 `succ_using_incr`를 살펴보자. 참조 셀을 할당하고, 값을 늘리고, 읽고, 해제하는 방식으로
`n + 1`을 계산한다.
-/

end ProofsWithXlemmas

namespace ExamplePrograms

def succ_using_incr : Val :=
  .fn "n" <|
  .letIn "r" (.app (.val (.prim .ref)) (.var "n")) <|
  .seq (.app (.val incr) (.var "r")) <|
  .letIn "x" (.app (.val (.prim .get)) (.var "r")) <|
  .seq (.app (.val (.prim .free)) (.var "r")) (.var "x")

end ExamplePrograms

namespace ProofsWithXlemmas

/-!
##### 연습문제: 별 2개, 표준, 특히 유용 (triple_succ_using_incr_with_xlemmas)

`Rules` 장에서 의미론을 직접 다루어 증명한 `succ_using_incr`의 명세를 X 보조정리로 증명하라. 힌트: 할당
다음에 `xpost_exists`와 `intro p`를 쓰면 새 위치에 이름을 붙일 수 있다. 본문 끝에 변수가 있으므로
`simp only`에 줄 목록에 `wpgenVar`도 넣어야 한다.
-/

theorem triple_succ_using_incr_with_xlemmas (n : Int) :
    triple (.app (.val succ_using_incr) (.val (.int n))) hempty
      (fun v => hpure (v = .int (n + 1))) := by
  sorry

end ProofsWithXlemmas

/-!
#### X 전술의 정의

각 X 보조정리를 적용하고 그에 따르는 정리 작업까지 수행하는 전용 전술을 도입한다. Lean에서 기존 전술을
조합하기만 하는 전술은 `macro`로 정의할 수 있다. 모두 `XTactics` 이름공간의 `scoped` 매크로로 선언하므로
`open XTactics`를 한 뒤에만 쓸 수 있고 다른 파일에는 영향을 주지 않는다.

`xstruct`는 `H ⊢ₕ mkstruct F Q` 꼴의 목표 맨 앞에 있는 `mkstruct`를 제거한다. `xval`, `xseq`, `xlet`,
`xif`는 각각 해당 보조정리를 호출한다. 맨 앞에 `mkstruct`가 있으면 먼저 `xstruct`를 호출한다.
`with_reducible apply`라고 쓰면 Lean은 `wpgenLet` 같은 보통의 정의를 펼치지 않고 목표와 보조정리를
비교한다. 그래서 목표가 눈에 보이는 모습 그대로 알맞은 형태일 때만 적용되고, 아니면 바로 실패한다.
-/

namespace XTactics

scoped macro "xstruct" : tactic => `(tactic| with_reducible apply xstruct_lemma)

scoped macro "xstruct_if_needed" : tactic => `(tactic| try xstruct)

scoped macro "xval" : tactic => `(tactic| (xstruct_if_needed; with_reducible apply xval_lemma))

scoped macro "xlet" : tactic => `(tactic| (xstruct_if_needed; with_reducible apply xlet_lemma))

scoped macro "xseq" : tactic => `(tactic| (xstruct_if_needed; with_reducible apply xseq_lemma))

scoped macro "xif" : tactic => `(tactic| (xstruct_if_needed; with_reducible apply xif_lemma))

/-!
`xframe_find`는 위의 보조정리로 `H ⊢ₕ H1 ⋆ ?H2` 꼴의 목표를 풀면서 프레임 `?H2`를 정한다. 재귀 전술이어서
`H`가 분리곱이면 양쪽을 모두 찾아본다. 아주 소박한 형태의 프레임 추론이다. `xsimpl`은 양변이 결합법칙,
교환법칙, 빈 힙 술어를 제외하고 같을 때 마지막 함의를 닫는다. `P`가 `rfl`이나 `trivial`로 증명되면
`hempty ⊢ₕ hpure P`도 닫는다. 구체적인 함의를 처리할 뿐이며 일반적인 결정 절차는 아니다.
-/

scoped syntax "xframe_find" : tactic
scoped macro_rules
  | `(tactic| xframe_find) => `(tactic| first
      | exact xframe_all _
      | exact himpl_refl _
      | exact xframe_here _
      | (apply xframe_left; xframe_find)
      | (apply xframe_right; xframe_find))

scoped macro "xsimpl" : tactic => `(tactic| first
  | exact himpl_refl _
  | exact qimpl_refl _
  | exact fun _ hs => ⟨by first | rfl | trivial, hs⟩
  | (simp only [hstar_hempty_l, hstar_hempty_r, hstar_assoc, hstar_comm, hstar_left_comm]
     try first | exact himpl_refl _ | exact fun _ hs => ⟨by first | rfl | trivial, hs⟩))

/-!
`xapp_nosubst E`는 적용할 수 있으면 먼저 `xseq`나 `xlet`을 호출한 뒤 명세 `E`로 `xapp_lemma`를 적용한다.
사후 조건에 관한 전제는 사용자에게 남긴다. 뒤에서는 이를 확장해 치환까지 자동으로 처리하는 `xapp`을
정의한다.
-/

scoped macro "xseq_xlet_if_needed" : tactic => `(tactic| try first | xseq | xlet)

scoped macro "xapp_nosubst" colGt E:term:max : tactic => `(tactic| (
  xseq_xlet_if_needed; xstruct_if_needed
  apply xapp_lemma
  apply $E
  any_goals xframe_find))

/-!
`xwp`는 `xwp_lemma`를 적용한 뒤 Lean에 `wpgenClosedFun`의 계산을 요청한다. 함수의 코드에 관한 등식은 `rfl`로
증명하거나 가정에서 찾는다. 나중에 다른 확장을 추가할 수 있도록 구문과 그 전개를 따로 선언한다.
-/

scoped syntax "xwp" : tactic
scoped macro_rules
  | `(tactic| xwp) => `(tactic| (
      intros
      refine xwp_lemma (by first | rfl | assumption) ?_
      simp only [wpgenClosedFun, wpgenVar, isubst, lookup, rem, String.reduceEq, reduceIte]))

end XTactics

/-!
앞의 증명 스크립트를 X 전술로 다시 작성해 보자. X 보조정리를 직접 썼을 때와 비교해 얼마나 짧아졌는지
확인할 수 있다.
-/

namespace ProofsWithXtactics

open XTactics FormulaNotation

theorem triple_incr (p : Loc) (n : Int) :
    triple (.app (.val incr) (.val (.loc p))) (p ↦ₕ .int n) (fun _ => p ↦ₕ .int (n + 1)) := by
  xwp
  xapp_nosubst triple_get
  apply xpost_eq
  xapp_nosubst triple_add
  apply xpost_pure
  xapp_nosubst triple_set
  intro _
  xsimpl

/-!
##### 연습문제: 별 2개, 표준, 특히 유용 (triple_succ_using_incr_with_xtactics)

X 전술로 `succ_using_incr`의 명세를 증명하라.
-/

theorem triple_succ_using_incr_with_xtactics (n : Int) :
    triple (.app (.val succ_using_incr) (.val (.int n))) hempty
      (fun v => hpure (v = .int (n + 1))) := by
  sorry

end ProofsWithXtactics

/-!
#### `xapp`의 후처리 개선

앞의 증명에는 호출 바로 뒤에 `xpost_eq`, `xpost_pure`, `intro`가 자주 나온다. 이 패턴을 자동으로 처리하는
전술 `xapp`을 만들자. 후처리 단계인 `xpost`는 사후 조건에 관한 세 보조정리를 차례로 시도하고, 아무것도
적용되지 않으면 결과를 도입하기만 한다. 그런 다음 빈 힙 술어를 없앤다. `xapp E`처럼 명세를 인자로 줄 수
있다. 할당처럼 사후 조건이 존재 명제이면
증인은 사용자가 직접 도입하도록 남겨 둔다.
-/

namespace XTactics

scoped macro "xpost" : tactic => `(tactic| (
  first
    | apply xpost_exists
    | apply xpost_eq
    | apply xpost_pure
    | intro _
  try simp only [hstar_hempty_l, hstar_hempty_r]))

scoped syntax "xapp" (ppSpace colGt term:max)? : tactic
scoped macro_rules
  | `(tactic| xapp $E:term) => `(tactic| (xapp_nosubst $E; xpost))

end XTactics

/-!
#### `xapp` 전술을 위한 명세 보조정리 데이터베이스

`xapp`에 매번 인자를 주는 일은 번거롭다. 명세 보조정리를 데이터베이스로 모아 두고 인자 없는 `xapp`이 그
안에서 찾게 하자. 이 강의의 바탕이 된 CFML 도구는 함수 이름과 명세 보조정리를 연결하는 조회 테이블을 쓴다.
여기서는 Lean의 더 간단한 방법을 쓴다. 구문 하나에 `macro_rules`를 여러 개 둘 수 있다. 실행할 때 Lean은
가장 최근의 규칙부터 시도하고, 전개된 전술이 실패하면 앞서 등록한 규칙으로 넘어간다. 그래서 명세를
적용하는 전술 `xspec`을 도입하고, `xspec`에 규칙을 추가하는 방식으로 명세를 등록한다.

아래에서 가장 먼저 등록하는 규칙 `apply_assumption`은 가정을 적용해 본다. 명세가 문맥에 있는 함수를 이
규칙으로 처리한다.
-/

namespace XTactics

scoped syntax "xspec" : tactic
scoped macro_rules | `(tactic| xspec) => `(tactic| apply_assumption)
scoped macro_rules | `(tactic| xspec) => `(tactic| apply triple_get)
scoped macro_rules | `(tactic| xspec) => `(tactic| apply triple_set)
scoped macro_rules | `(tactic| xspec) => `(tactic| apply triple_ref)
scoped macro_rules | `(tactic| xspec) => `(tactic| apply triple_free)
scoped macro_rules | `(tactic| xspec) => `(tactic| apply triple_add)

/-!
인자 없는 `xapp`에는 한계가 있다. 전제가 있는 명세는 처리하지 못한다. 이때는 `xapp E`로 명세와 전제의
증명을 명시한다.
-/

scoped macro_rules
  | `(tactic| xapp) => `(tactic| (
      xseq_xlet_if_needed; xstruct_if_needed
      apply xapp_lemma
      xspec
      any_goals xframe_find
      xpost))

end XTactics

/-!
#### x-전술로 검증하기

앞 절에서 정의한 전술을 사용하면 증가 함수의 증명이 코드를 그대로 따라간다. 기본 연산 세 개마다 `xapp`을
한 번씩 쓴다.
-/

namespace ProofsWithAdvancedXtactics

open XTactics FormulaNotation

theorem triple_incr (p : Loc) (n : Int) :
    triple (.app (.val incr) (.val (.loc p))) (p ↦ₕ .int n) (fun _ => p ↦ₕ .int (n + 1)) := by
  xwp
  xapp
  xapp
  xapp
  xsimpl

end ProofsWithAdvancedXtactics

/-!
이 명세도 등록해 두면 `xapp`으로 `incr` 호출을 처리할 수 있다.
-/

namespace XTactics

scoped macro_rules | `(tactic| xspec) => `(tactic| apply ProofsWithAdvancedXtactics.triple_incr)

end XTactics

/-!
지금까지 `wpgen`과 x-보조정리, x-전술을 사용해 분리 논리 기반 검증 프레임워크의 핵심 기능을 구현하는 방법을
살펴보았다. 여기서 만든 전술은 일부러 작게 유지했다. 이 장의 프로그램에는 충분하지만, 본격적인 도구라면
함의를 단순화하고 명세를 찾는 기능이 더 튼튼해야 한다.
-/

/-!
### 지역 함수에 관해 추론하기

다음 프로그램은 참조 셀 `p`의 값을 1 늘리는 지역 함수 `f`를 정의한 뒤 `f()`를 두 번 호출한다. 이 예제로
지역 함수를 어떻게 추론하는지 살펴보자.

```ocaml
fun p ->
  let f = (fun () -> incr p) in
  f();
  f()
```
-/

namespace ExampleLocalFunWpgen

open XTactics FormulaNotation

def incrtwice : Val :=
  .fn "p" <|
  .letIn "f" (.fn "u" (.app (.val incr) (.var "p"))) <|
  .seq (.app (.var "f") (.val .unit)) <|
  .app (.var "f") (.val .unit)

/-!
이 코드를 추론하는 방법은 두 가지다.

첫 번째 방법은 `f`의 코드가 `fun () -> incr p`라는 가설을 보관해 두었다가 `f`의 호출을 만날 때마다 호출
위치에 `f`의 코드를 직접 펼쳐 넣는 ‘인라이닝’이다. `f`가 한 번만 등장하면 효과적이지만 여러 번 등장하면
같은 코드를 번번이 다시 추론해야 한다.

두 번째 방법으로는 모듈식 증명을 얻는다. `f`의 정의를 다룰 때 `f`의 명세를 작성하고 증명한 뒤, `f`의 코드를
드러내는 정보는 곧바로 버린다. 그다음부터는 `f` 호출을 만날 때마다 `xapp`으로 지역 함수 `f`의 명세를
적용한다. 최상위 함수의 호출을 다루는 방식과 똑같다.

두 방법을 예제로 살펴보면서 지역 함수를 다루는 몇 가지 x-전술도 함께 도입한다.
-/

/-!
#### 1. 인라이닝으로 지역 함수 추론하기

먼저 `xlet`과 `xval` 전술을 그대로 사용해 함수 정의를 추론해 보자. `xwp` 다음에는 함수 `incrtwice`의
본문에 해당하는 공식이 나오고, 그 첫 바인딩이 함수 값이다. `xlet`을 입력하면 이 값에 집중할 수 있다.
이어서 `xval`을 적용하면 남은 공식 전체에서 변수가 이 값으로 치환된다. 아래의 가정 `rest`가 이 지점에 남는
목표다.
-/

example (p : Loc) (n : Int)
    (rest : p ↦ₕ .int n ⊢ₕ
      (§(Seq' §(App' (.app (.val (.fn "u" (.app (.val incr) (.val (.loc p))))) (.val .unit))) ;
         §(App' (.app (.val (.fn "u" (.app (.val incr) (.val (.loc p))))) (.val .unit)))))
        (fun _ => p ↦ₕ .int (n + 2))) :
    triple (.app (.val incrtwice) (.val (.loc p))) (p ↦ₕ .int n) (fun _ => p ↦ₕ .int (n + 2)) := by
  xwp
  xlet
  xval
  exact rest

/-!
`incrtwice`의 본문이 지역 함수 `f`를 두 번 호출하므로, 그 결과로 얻는 식에는 함수의 사본이 두 개 생긴다.
이런 중복은 논리식의 크기를 크게 키우므로 대체로 문제가 된다.

그래서 `let x = v1 in t2` 형태의 항에서 얻은 논리식에 적용하는 `xlet`의 변형 `xletval`을 도입한다. 이 전술은
바인딩을 처리할 때 목표에 변수 `x`와 `x = v1` 타입의 가설에 대한 전칭 양화를 도입한다. 지역 함수의 경우
`Val` 타입의 새 변수 `f`와, `f`가 그 함수 값과 같다는 가설이 문맥에 들어온다. Lean의 `generalize` 전술도
같은 생각을 이용한다.
-/

theorem xletval_lemma {H : Hprop} {v1 : Val} {G : Val → Formula} {Q : Post}
    (M : ∀ x, x = v1 → H ⊢ₕ G x Q) : H ⊢ₕ wpgenLet (mkstruct (wpgenVal v1)) G Q := by
  apply xlet_lemma
  apply xstruct_lemma
  apply xval_lemma
  exact M v1 rfl

end ExampleLocalFunWpgen

namespace XTactics

scoped macro "xletval" : tactic => `(tactic| (
  xstruct_if_needed; with_reducible apply ExampleLocalFunWpgen.xletval_lemma))

end XTactics

namespace ExampleLocalFunWpgen

open XTactics FormulaNotation

/-!
이제 함수 `f`의 호출을 추론할 차례다. 보조정리 `xappfun_lemma`는 호출의 공식을 그 호출의 트리플로 바꾼다.
`xletval`이 도입한 가설로 `f`의 코드를 알고 있다면, 이 트리플에 `xwp`를 적용해 `f`의 본문에 해당하는
논리식을 인자에 맞게 특수화한 형태로 펼쳐 넣을 수 있다. 전술 `xappfun`은 두 단계를 묶은 것이다.
-/

theorem xappfun_lemma {t : Trm} {H : Hprop} {Q : Post} (M : triple t H Q) : H ⊢ₕ wpgenApp t Q :=
  fun _ hs => ⟨H, (hstar_pure_r _ _ _).mpr ⟨M, hs⟩⟩

end ExampleLocalFunWpgen

namespace XTactics

scoped macro "xappfun" : tactic => `(tactic| (
  xseq_xlet_if_needed; xstruct_if_needed
  with_reducible apply ExampleLocalFunWpgen.xappfun_lemma
  first | xwp | apply_assumption))

end XTactics

namespace ExampleLocalFunWpgen

open XTactics FormulaNotation

/-!
다음 증명에서 `xletval`은 `f`의 정의를 다룬다. `xappfun`은 `f`의 호출을, 이어지는 `xapp`은 그 호출로
실행되는 `incr` 호출을 다룬다. 마지막에 셀에 든 값은 `n + 1 + 1`이다. `Int.add_assoc`을 쓰면
`n + (1 + 1)`이 되고, 이는 계산하면 `n + 2`다.
-/

theorem triple_incrtwice_using_xletval_and_xappfun (p : Loc) (n : Int) :
    triple (.app (.val incrtwice) (.val (.loc p))) (p ↦ₕ .int n) (fun _ => p ↦ₕ .int (n + 2)) := by
  xwp
  xletval
  intro f Hf
  xappfun
  xapp
  xappfun
  xapp
  rw [Int.add_assoc]
  exact himpl_refl _

/-!
이것으로 첫 번째 방법을 살펴보았다. 예제에서처럼 `f`의 본문을 두 번 추론하면 증명 일부가 중복된다. 두 번째
방법에서는 `f`의 명세를 작성하고 증명해 이 중복을 피한다.
-/

/-!
#### 2. 지역 함수를 모듈식으로 추론하기

두 번째 방법에서는 `f`의 코드에 관한 가설 `Hf`를 얻은 직후 트리플로 `f`의 명세를 작성하고 증명한다. 아래의
`Sf`가 그것이다. 명세를 증명하기 위해 `f`의 코드를 펼친다. 증명 전체에서 `f`의 코드를 펼치는 곳은 여기 한
군데뿐이다. 그러고 나면 `f`의 코드에 관한 가설을 버릴 수 있다. 이후에는 `f`가 최상위 함수일 때와 똑같이 `f`의
각 호출을 `xapp`으로 추론한다. 여기서 `xapp`은 가정에서 `Sf`를 찾아 쓴다.
-/

theorem triple_incrtwice_with_have (p : Loc) (n : Int) :
    triple (.app (.val incrtwice) (.val (.loc p))) (p ↦ₕ .int n) (fun _ => p ↦ₕ .int (n + 2)) := by
  xwp
  xletval
  intro f Hf
  have Sf : ∀ m : Int, triple (.app (.val f) (.val .unit)) (p ↦ₕ .int m)
      (fun _ => p ↦ₕ .int (m + 1)) := by
    xwp
    xapp
    xsimpl
  clear Hf
  xapp
  xapp
  rw [Int.add_assoc]
  exact himpl_refl _

/-!
`xfun` 전술은 `let f = (fun x -> t1) in t2` 형태의 항에서 얻은 논리식에 적용한다. 이 전술은 `f`에 대해
원하는 명세를 값에 대한 술어의 형태로 인자에 받아, 그 명세를 `have`로 증명하는 과정을 대신한다. 목표는 두
개가 생긴다. 하나는 함수가 명세를 만족한다는 것이고, 다른 하나는 명세를 만족하는 임의의 `f`에 대해 나머지
프로그램이 올바르다는 것이다. 두 번째 목표에서는 `f`의 코드에 관해 아무것도 알 수 없다.
-/

theorem xfun_lemma (S : Val → Prop) {H : Hprop} {v1 : Val} {G : Val → Formula} {Q : Post}
    (Sf : S v1) (M : ∀ x, S x → H ⊢ₕ G x Q) : H ⊢ₕ wpgenLet (mkstruct (wpgenVal v1)) G Q := by
  apply xletval_lemma
  rintro x rfl
  exact M x Sf

end ExampleLocalFunWpgen

namespace XTactics

scoped syntax "xfun" (ppSpace colGt term:max)? : tactic
scoped macro_rules
  | `(tactic| xfun $S:term) => `(tactic| (
      xstruct_if_needed; with_reducible apply ExampleLocalFunWpgen.xfun_lemma $S))

end XTactics

namespace ExampleLocalFunWpgen

open XTactics FormulaNotation

/-!
이제 `incrtwice`의 증명 스크립트를 간결하게 작성할 수 있다. 핵심 단계는 지역 함수 `f`에 대해 원하는 명세를
인자로 주어 `xfun`을 호출하는 것이다. 지역 함수 자체를 검증하는 과정은 최상위 함수를 검증할 때와 비슷하다.
그다음 함수와 그 명세에 각각 이름을 붙이면 나머지 증명은 앞에서와 같다.
-/

theorem triple_incrtwice_with_xfun (p : Loc) (n : Int) :
    triple (.app (.val incrtwice) (.val (.loc p))) (p ↦ₕ .int n) (fun _ => p ↦ₕ .int (n + 2)) := by
  xwp
  xfun (fun f => ∀ m : Int, triple (.app (.val f) (.val .unit)) (p ↦ₕ .int m)
    (fun _ => p ↦ₕ .int (m + 1)))
  · xwp
    xapp
    xsimpl
  · intro f Sf
    xapp
    xapp
    rw [Int.add_assoc]
    exact himpl_refl _

/-!
지금까지 살펴본 `xfun` 전술을 사용하면 최상위 함수와 똑같은 방식으로 지역 함수를 추론할 수 있다. 차이는
사용자가 명세를 별도의 보조정리로 제공하는 대신 `xfun`의 인자로 넘긴다는 것뿐이다. `xfun`으로 모듈식
증명을 구성하면 사용자는 지역 함수의 본문을 한 번만 다루면 된다.
-/

/-!
#### 3. 지역 함수 연습문제

이 절에서는 주어진 수에 1을 더하는 간단한 ‘후속자’ 함수를 지역 함수로 정의한 프로그램을 검증한다.

```ocaml
fun n ->
  let f = (fun m -> m + 1) in
  let a = f n in
  f a
```
-/

def succtwice : Val :=
  .fn "n" <|
  .letIn "f" (.fn "m" (.app (.app (.val (.prim .add)) (.var "m")) (.val (.int 1)))) <|
  .letIn "a" (.app (.var "f") (.var "n")) <|
  .app (.var "f") (.var "a")

/-!
##### 연습문제: 별 2개, 표준, 선택 (triple_succtwice_using_xletval)

`xfun`을 쓰지 않고 `xletval`과 `xappfun`으로 함수 `succtwice`를 검증하라.
-/

theorem triple_succtwice_using_xletval (n : Int) :
    triple (.app (.val succtwice) (.val (.int n))) hempty (fun r => hpure (r = .int (n + 2))) := by
  sorry

/-!
##### 연습문제: 별 2개, 표준, 선택 (triple_succtwice_using_xfun)

`xfun`을 사용해 함수 `succtwice`를 검증하라.
-/

theorem triple_succtwice_using_xfun (n : Int) :
    triple (.app (.val succtwice) (.val (.int n))) hempty (fun r => hpure (r = .int (n + 2))) := by
  sorry

/-!
이 장 끝부분에는 조금 더 어려운 연습문제 `forloop`가 있다.
-/

end ExampleLocalFunWpgen

/-!
### 증명 구조와 증명 자동화

`xwp; xapp; xapp; xapp; xsimpl` 형태의 증명을 보면 검증할 코드가 어떤 전술을 적용할지 전부 결정한다.
그렇다면 x-전술을 좀 더 자동화해도 되지 않을까? 예를 들어 더 진행할 수 없을 때까지 적절한 x-전술을 계속
적용하는 전술을 만들면 어떨까? 그런 전술을 `xgo`라고 부르자. Lean의 `repeat`로 정의할 수 있고, 짧은
프로그램의 증명을 간결하게 쓸 때 유용하다. `incr`에서는 세 번의 호출이 하나로 줄어든다.
-/

section
open XTactics

local macro "xgo" : tactic => `(tactic| (repeat xapp))

example (p : Loc) (n : Int) :
    triple (.app (.val incr) (.val (.loc p))) (p ↦ₕ .int n) (fun _ => p ↦ₕ .int (n + 1)) := by
  xwp
  xgo
  xsimpl

end

/-!
하지만 프로그램이 복잡해지면 오히려 방해가 되는 경우가 많다. 그 이유를 살펴보자.

복잡한 증명에서는 x-전술만 연이어서 호출하지 않는다. 도중에 일반 Lean 전술을 사용해 부수 조건도 증명한다.
명세의 전제마다 하위 목표를 하나씩 만드는 좀 더 완전한 `xapp`을 상상해 보자. 그런 함수를 세 번 연달아
호출한다면 증명 스크립트는 다음과 같은 형태가 된다.

```lean
xapp
· prove_side_1_1
· prove_side_1_2
xapp
· prove_side_2_1
· prove_side_2_2
· prove_side_2_3
xapp
· prove_side_3_1
· prove_side_3_2
```

`xapp` 호출 세 번을 `xgo` 한 번으로 대체하면 얼핏 개선된 듯하다. 그런데 이제 증명 스크립트는 다음처럼
된다.

```lean
xgo
· prove_side_1_1
· prove_side_1_2
· prove_side_2_1
· prove_side_2_2
· prove_side_2_3
· prove_side_3_1
· prove_side_3_2
```

`xgo`는 모든 부수 조건을 한꺼번에 생성한다. 무엇이 문제일까? 나중에 호출 대상 함수의 코드나 명세가
바뀌었다고 하자. `xgo`가 들어 있는 증명 스크립트를 다시 실행하면 어떤 증명 목표는 새로 생기고 어떤 목표는
사라진다. 그러면 사용자는 각 목표가 어느 함수 호출에서 나왔는지 파악하기 어렵다. 결국 복잡한 증명에서는
스크립트를 약간 줄이려고 `xgo`를 사용했다가 유지보수가 훨씬 어려워진다.

유지보수성을 해치지 않으면서 스크립트를 줄이는 한 가지 방법은 `xstep n`이라는 전술이다. 적절한 x-전술을
`n`번 연달아 호출하되, 마지막 전술만 하위 목표를 남길 수 있게 한다. 이렇게 하면 연속된 x-전술 호출을
묶으면서도 증명 스크립트의 구조를 드러내는 호출은 그대로 남길 수 있다. 이를 일반화해서, 마지막 이전의
전술도 자동으로 모두 해결되는 하위 목표라면 만들 수 있게 해도 유용하다. 그러면 절제된 형태의 `xgo`는
가능한 가장 큰 `n`에 대한 `xstep n`이 된다. 이때 코드 전체를 처리했는지, 즉 `xsimpl`을 적용할 지점에
이르렀는지도 검사한다. 이 강의에서는 `xstep`을 구현하지 않는다.
-/

/-!
## 선택 학습

### 추가 전술 `xconseq`와 `xframe`

`xconseq` 전술은 약화 규칙을 적용한다. 사용자의 입장에서 보면 현재 사후 조건을 더 강한 사후 조건으로 바꾸는
셈이다. `xconseq Q`처럼 새 사후 조건을 인자로 받는다. 이 전술은 아래의 보조정리 `xconseq_lemma`를 적용한다.
-/

/-!
#### 연습문제: 별 1개, 표준, 선택 (xconseq_lemma)

`xconseq_lemma`를 증명하라.
-/

theorem xconseq_lemma (Q1 : Post) {Q2 : Post} {H : Hprop} {F : Formula}
    (M : H ⊢ₕ mkstruct F Q1) (post : qimpl Q1 Q2) : H ⊢ₕ mkstruct F Q2 := by
  sorry

/-!
`xframe` 전술을 쓰면 `wpgen`이 생성한 논리식에 프레임 규칙을 적용할 수 있다. `xframe H`는 남겨 둘 힙 술어를
지정한다. `xframe_out H`는 따로 떼어 둘 힙 술어를 지정하며 나머지는 모두 남겨 둔다.
-/

/-!
#### 연습문제: 별 2개, 표준, 선택 (xframe_lemma)

`xframe_lemma`를 증명하라. `mkstruct`의 정의를 펼치지 말고 그 성질을 이용하라.
-/

theorem xframe_lemma (H1 H2 : Hprop) {H : Hprop} {Q Q1 : Post} {F : Formula}
    (split : H ⊢ₕ H1 ⋆ H2) (M : H1 ⊢ₕ mkstruct F Q1) (post : qimpl (fun v => Q1 v ⋆ H2) Q) :
    H ⊢ₕ mkstruct F Q := by
  sorry

/-!
두 경우 모두 상태의 다른 부분은 `xframe_find`가 계산한다. `xframe_out`에서는 두 부분의 순서를 바꾸어야 한다.
-/

theorem hstar_comm_himpl (P Q : Hprop) : P ⋆ Q ⊢ₕ Q ⋆ P := by
  rw [hstar_comm]
  exact himpl_refl _

namespace XTactics

scoped macro "xconseq" colGt Q:term:max : tactic => `(tactic| apply xconseq_lemma $Q)

scoped macro "xframe" colGt H:term:max : tactic => `(tactic| (
  apply xframe_lemma $H
  any_goals xframe_find))

scoped macro "xframe_out" colGt H:term:max : tactic => `(tactic| (
  apply xframe_lemma _ $H (himpl_trans (by xframe_find) (hstar_comm_himpl $H _))))

end XTactics

/-!
예를 들어 `xframe`을 사용해 보자. `xwp` 다음에 `xapp`을 호출하는 대신 `q ↦ₕ .int m`을 따로 떼어 두고
`p ↦ₕ .int n`에 집중한다. 여기서는 `xframe_out (q ↦ₕ .int m)`이라고 써도 같다. 그러면 참조 `p`만 들어 있는
더 작은 상태에서 추론할 수 있다. 마지막으로 현재 상태에 따로 떼어 둔 술어를 다시 더했을 때 목표로 삼은 사후
조건과 일치하는지 확인한다.

이 증명은 `xframe_lemma`에 의존하므로 앞의 연습문제를 풀어야 비로소 완성된다.
-/

namespace ProofsWithStructuralXtactics

open XTactics FormulaNotation

theorem triple_incr_frame (p q : Loc) (n m : Int) :
    triple (.app (.val incr) (.val (.loc p))) (p ↦ₕ .int n ⋆ q ↦ₕ .int m)
      (fun _ => p ↦ₕ .int (n + 1) ⋆ q ↦ₕ .int m) := by
  xwp
  xframe (p ↦ₕ .int n)
  · xapp
    xapp
    xapp
    exact himpl_refl _
  · exact qimpl_refl _

/-!
`xapp`도 스스로 프레임을 계산하므로 이 증명에 `xframe`이 꼭 필요한 것은 아니다. `triple_incr`의 증명
스크립트는 더 큰 상태에서도 그대로 통한다.
-/

example (p q : Loc) (n m : Int) :
    triple (.app (.val incr) (.val (.loc p))) (p ↦ₕ .int n ⋆ q ↦ₕ .int m)
      (fun _ => p ↦ₕ .int (n + 1) ⋆ q ↦ₕ .int m) := by
  xwp
  xapp
  xapp
  xapp
  xsimpl

end ProofsWithStructuralXtactics

/-!
### 지역 함수 내부에서 `wpgen` 재귀 평가하기

#### 1. `wpgen`이 지역 함수 안으로 재귀하는 이유

이 장에서는 지금까지 `wpgen`을 정의할 때 `.fn`과 `.fixpoint`를 `.val`과 마찬가지로 값을 직접 생성하는 항으로
다루었다.

이번 절에서는 `wpgen`을 확장해 함수 정의의 본문까지 재귀하도록 한다. 사용자는 이미 함수 값에 대해 `wpgen`
계산을 직접 요청할 수 있었으므로 표현력 자체가 늘어나지는 않는다. 하지만 `wpgen`이 자동으로 함수 본문에
재귀하면 `xfun` 전술을 더 간단하고 효율적으로 구현할 수 있다.

곧 소개할 `wpgenFun`과 `wpgenFix`를 적절히 정의하면 새로운 `wpgen`의 정의는 아래와 같은 꼴이 된다. 아래
코드에서 `v`는 함수에 전달할 수 있는 인숫값이고 `g`는 함수 자체의 값이다. `.fixpoint f x t`로 정의한 함수가
본문 `t` 안에서 자신을 재귀 호출할 때 이 값이 쓰인다.

```lean
  | .fn x t => mkstruct (wpgenFun (fun v => wpgen ((x,v) :: e) t))
  | .fixpoint f x t => mkstruct (wpgenFix (fun g v => wpgen ((f,g) :: (x,v) :: e) t))
```
-/

/-!
#### 2. 지역 함수 안으로 재귀하는 `wpgen`의 새 정의

우선 설명을 간단히 하기 위해 치환 문맥 `e`가 비어 있다고 가정하고 술어 `mkstruct`는 잠시 무시하자. 먼저
`wpgen (.fn x t1) Q`를 `wpgen t1`으로 정의해야 한다.

항 `.fn x t1`의 평가 결과인 함수 값을 `f`라 하자. 힙 술어 `wpgen (.fn x t1) Q`는 결과값 `f`에 대해 사후 조건
`Q`가 성립한다고 단언해야 한다. 즉, `Q f`가 성립해야 한다.

앞서처럼 `f`가 그 함수 값과 같다고 명시하는 대신, `f`가 가리키는 함수 본문의 최약 사전 조건이
`wpgen t1`이라고 명시하고 싶다. 이를 위해 힙 술어를 `hforall fun f => hwand (hpure (P f)) (Q f)` 꼴로
정의한다. 여기서 술어 `P`는 함수의 동작을 그 최약 사전 조건으로 기술하도록 정한다. `P`의 정의는 잠시 뒤에
살펴본다.

`f`를 전칭 한정하는 이유는 `f`가 실제로 본문이 `t1`인 함수를 가리킨다는 사실을 사용자에게 숨기기 위해서다.
전칭 한정자 대신 `let`으로 `f`를 정해도 옳지만, 여기서는 의도적으로 `t1`의 구문을 추상화하려고 `f`를 전칭
한정한다.

매직 완드의 왼쪽 항 `hpure (P f)`는 함수 본문 `t1`의 최약 사전 조건에 관한 정보를 제공한다. 사용자는 이를
바탕으로 지역 함수 `f`에 원하는 명세를 도출할 수 있다. 구체적으로 명제 `P f`를 이용하면 `f`를 인수 `v`에
적용하는 항의 성질을 증명할 수 있어야 한다. `P`의 명제를 구체적으로 작성하려면 최상위 함수를 추론할 때
사용한 보조정리 `triple_app_fun_from_wpgen`을 떠올려 보자. 이 보조정리는 `H'`가 본문의 공식을 `Q'`에 적용한
것을 함의하면 사전 조건이 `H'`이고 사후 조건이 `Q'`인 호출의 트리플을 도출한다. 따라서 `P f`는 다음과 같이
정하는 것이 자연스럽다.

```lean
∀ v H' Q', (H' ⊢ₕ wpgen [(x,v)] t1 Q') → triple (.app (.val f) (.val v)) H' Q'
```

비어 있지 않은 문맥에서는 리스트 `[(x,v)]`가 `(x,v) :: e`가 된다. 다음 중간 정의는 `v`를 본문의 공식으로
보내는 함수를 인자 `F`로 받는다.
-/

def wpgenFun' (F : Val → Formula) : Formula := fun Q =>
  hforall fun f => hwand (hpure (∀ v H R, himpl H (F v R) → triple (.app (.val f) (.val v)) H R)) (Q f)

/-!
위 정의에서 `f`에 관한 가정은 `triple` 대신 `wp`를 써서 `H`를 없애면 조금 더 간단해진다. 그 결과 `wpgenFun`을
더 간결하게 정의할 수 있다.
-/

def wpgenFun (F : Val → Formula) : Formula := fun Q =>
  hforall fun f => hwand (hpure (∀ v R, himpl (F v R) (wp (.app (.val f) (.val v)) R))) (Q f)

/-!
#### 연습문제: 별 2개, 표준, 선택 (wpgen_fun_eq)

`wpgenFun'`과 `wpgenFun`이 동치임을 증명하라. 이 파일에는 증명이 들어 있다. `f`에 관한 두 가정은 서로 동치인
명제이며, `propext`는 이 동치를 다시 쓸 수 있는 등식으로 바꿔 준다. 읽기 전에 스스로 증명해 보자.
-/

theorem wpgen_fun_eq : wpgenFun = wpgenFun' := by
  funext F Q
  unfold wpgenFun wpgenFun'
  congr 1
  funext f
  have equivSpec :
      (∀ v R, himpl (F v R) (wp (.app (.val f) (.val v)) R)) ↔
      (∀ v H R, himpl H (F v R) → triple (.app (.val f) (.val v)) H R) := by
    constructor
    · intro direct v H R stronger
      exact himpl_trans stronger (direct v R)
    · intro framed v R
      exact framed v _ R (himpl_refl _)
  rw [propext equivSpec]

/-!
#### 3. 재귀 함수 다루기

재귀 함수 `.fixpoint f x t`에 대해 `wpgen`이 생성하는 논리식은 비재귀 함수의 경우와 거의 같다. 주된 차이는
문맥 `e`에 바인딩을 두 개 추가한다는 점이다. 하나는 인수의 바인딩이고, 다른 하나는 이름 `f`를 함수 자체의
값에 대응시키는 바인딩이다. 그래서 보조 정의의 매개변수 `F`는 함수 값을 인자로 하나 더 받는다.
`wpgenFun`에서처럼 `wp`를 쓰는 간결한 정의를 바로 제시한다.
-/

def wpgenFix (F : Val → Val → Formula) : Formula := fun Q =>
  hforall fun f => hwand (hpure (∀ v R, himpl (F f v R) (wp (.app (.val f) (.val v)) R))) (Q f)

/-!
`wpgen`의 다른 보조 함수처럼 전용 표기법을 도입한다. `Fun' x := F`는 `wpgenFun (fun x => F)`를,
`Fix' f x := F`는 `wpgenFix (fun f x => F)`를 뜻한다.
-/

namespace FormulaNotation

scoped syntax:68 "Fun' " ident " := " term:68 : term
scoped syntax:68 "Fix' " ident ppSpace ident " := " term:68 : term

scoped macro_rules
  | `(Fun' $x:ident := $F) => `(wpgenFun (fun $x => $F))
  | `(Fix' $f:ident $x:ident := $F) => `(wpgenFix (fun $f $x => $F))

@[scoped app_unexpander wpgenFun]
def unexpandFun : Lean.PrettyPrinter.Unexpander
  | `($_ fun $x:ident => $F) => `(Fun' $x:ident := $F)
  | _ => throw ()

@[scoped app_unexpander wpgenFix]
def unexpandFix : Lean.PrettyPrinter.Unexpander
  | `($_ fun $f:ident $x:ident => $F) => `(Fix' $f:ident $x:ident := $F)
  | _ => throw ()

end FormulaNotation

/-!
#### 4. 지역 함수까지 처리하는 `wpgen`의 최종 정의

지역 함수 정의를 재귀적으로 처리하는 `wpgen`의 최종 정의는 아래와 같다. 다음 장에서 이 판본의 건전성을
증명한다. 인수가 여러 개인 지역 함수는 인수가 하나인 함수를 중첩해 나타내며, `wpgenFun`은 각 단계를 따로
기술한다. 인수가 n개인 지역 함수를 더 편리하게 처리하려면 각 지역 함수의 인수 목록을 모으는 중첩 재귀
함수가 필요하다. 이 주제는 이 강의의 범위를 벗어난다.
-/

def wpgen (e : Ctx) : Trm → Formula
  | .val v => mkstruct (wpgenVal v)
  | .var x => mkstruct (wpgenVar e x)
  | .fn x t => mkstruct (wpgenFun (fun v => wpgen ((x,v) :: e) t))
  | .fixpoint f x t => mkstruct (wpgenFix (fun g v => wpgen ((f,g) :: (x,v) :: e) t))
  | .app t u => mkstruct (wpgenApp (isubst e (.app t u)))
  | .seq t u => mkstruct (wpgenSeq (wpgen e t) (wpgen e u))
  | .letIn x t u => mkstruct (wpgenLet (wpgen e t) (fun v => wpgen ((x,v) :: e) u))
  | .ite c t u => mkstruct (wpgenIf (isubst e c) (wpgen e t) (wpgen e u))

/-!
`wpgen`의 첫 판본에 관한 연습문제 `wpgen_conseq`와 `wpgen_frame`을 떠올려 보자. 모든 분기의 맨 앞에
`mkstruct`가 있으면 귀납법 없이도 같은 성질이 성립한다. 항에 대해 경우를 나누기만 하면 `mkstruct`가
드러난다.
-/

theorem wpgen_conseq (t : Trm) (e : Ctx) {Q R : Post} (post : qimpl Q R) :
    himpl (wpgen e t Q) (wpgen e t R) := by
  cases t <;> exact mkstruct_conseq _ post

theorem wpgen_frame (t : Trm) (e : Ctx) (H : Hprop) (Q : Post) :
    himpl (hstar (wpgen e t Q) H) (wpgen e t (fun v => hstar (Q v) H)) := by
  cases t <;> exact mkstruct_frame _ _ _

/-!
#### 5. 함수에 대해 추론하는 전술

새 `wpgen` 정의 덕분에 지역 함수 본문에 대해 추론할 때 사용자가 직접 `xwp`를 호출할 필요가 없어졌다. 이번
절에서는 이에 맞추어 `xfun` 전술을 다듬는다. 여기서 소개하는 `xfun`은 지역 함수의 명세를 인수로 전달해도
되고 생략해도 된다. 생략하면 지역 함수에 대응하는 논리식이 명세가 된다. 이 논리식은 함수의 “가장 일반적인
명세”에 해당한다. 이를 이용하면 지역 함수의 코드를 호출 위치에 인라인한 것과 비슷한 효과를 얻는다.
-/

namespace WPgenRec

open XTactics FormulaNotation

/-!
먼저 지역 함수의 명세 `S`를 전달하는 전술 `xfun S`를 살펴보자. 이 전술은 두 개의 하위 목표를 생성한다. 첫째
목표에서는 함수가 명세 `S`를 만족함을 증명한다. 둘째 목표에서는 지역 함수가 `S`를 만족한다고 가정할 수 있는
문맥에서 나머지 프로그램이 올바름을 증명한다. 전술은 다음 보조정리를 이용한다.
-/

theorem xfun_spec_lemma (S : Val → Prop) {H : Hprop} {Q : Post} {F : Val → Formula}
    (M1 : ∀ f, (∀ v H' Q', H' ⊢ₕ F v Q' → triple (.app (.val f) (.val v)) H' Q') → S f)
    (M2 : ∀ f, S f → H ⊢ₕ Q f) : H ⊢ₕ wpgenFun F Q := by
  rw [wpgen_fun_eq]
  apply Wand.himpl_hforall_r
  intro f
  apply himpl_hwand_r
  intro s hs
  obtain ⟨body, pre⟩ := (hstar_pure_l _ _ _).mp hs
  exact M2 f (M1 f body) s pre

/-!
다음은 인수 없이 호출하는 `xfun`이다. 이 전술은 지역 함수에 관한 가정 하나를 제공한다. 이후 이 함수의 호출에
대해 추론할 때는 함수 코드를 호출 위치에 인라인한 것처럼 그 가정을 활용할 수 있다. 실제로 인수 없는 `xfun`은
정확히 한 번 호출하는 지역 함수에 특히 잘 맞는다. 예를 들어 리스트에 대한 고차 반복자를 호출할 때는 대개
그곳에만 한 번 등장하는 함수를 만들어 인수로 넘긴다.
-/

theorem xfun_nospec_lemma {H : Hprop} {Q : Post} {F : Val → Formula}
    (M : ∀ f, (∀ v H' Q', H' ⊢ₕ F v Q' → triple (.app (.val f) (.val v)) H' Q') → H ⊢ₕ Q f) :
    H ⊢ₕ wpgenFun F Q :=
  xfun_spec_lemma _ (fun _ body => body) M

/-!
정확히 같은 방식으로 `xfun`을 일반화해 재귀 함수도 처리할 수 있다. 본문에 관한 가정에 함수 자신이 나오므로
`S f`를 증명하려면 보통 귀납법이 필요하다.
-/

theorem xfix_spec_lemma (S : Val → Prop) {H : Hprop} {Q : Post} {F : Val → Val → Formula}
    (M1 : ∀ f, (∀ v H' Q', H' ⊢ₕ F f v Q' → triple (.app (.val f) (.val v)) H' Q') → S f)
    (M2 : ∀ f, S f → H ⊢ₕ Q f) : H ⊢ₕ wpgenFix F Q := by
  apply Wand.himpl_hforall_r
  intro f
  apply himpl_hwand_r
  intro s hs
  obtain ⟨body, pre⟩ := (hstar_pure_l _ _ _).mp hs
  exact M2 f (M1 f (fun v H' Q' pre' => himpl_trans pre' (body v Q'))) s pre

end WPgenRec

/-!
이 `xfun` 규칙들은 이미 있는 규칙에 추가된다. 나중 규칙이 실패하면 Lean은 앞선 규칙으로 넘어가므로, `xfun`은
이전 형태의 공식에서도 계속 동작한다.
-/

namespace XTactics

scoped macro_rules
  | `(tactic| xfun $S:term) => `(tactic| (
      xseq_xlet_if_needed; xstruct_if_needed
      first
        | with_reducible apply WPgenRec.xfun_spec_lemma $S
        | with_reducible apply WPgenRec.xfix_spec_lemma $S))
  | `(tactic| xfun) => `(tactic| (
      xseq_xlet_if_needed; xstruct_if_needed
      with_reducible apply WPgenRec.xfun_nospec_lemma))

end XTactics

/-!
이제 최종 `wpgen`을 위한 `xwp`를 마련하면 된다. 이 판본의 건전성은 다음 장의 주제이므로, 여기서는 보조정리와
뒤따르는 예제에 `sound`라는 가정으로 둔다. 다음 장의 정리 `WPsound.wpgen_sound_induct`가 정확히 이 명제이므로
그때 가정을 없앨 수 있다.
-/

namespace WPgenRec

open XTactics FormulaNotation

def WpgenSound : Prop := ∀ (e : Ctx) (t : Trm) (Q : Post), wpgen e t Q ⊢ₕ wp (isubst e t) Q

theorem xwp_lemma (sound : WpgenSound) {f v : Val} {x : String} {t1 : Trm} {H : Hprop} {Q : Post}
    (code : f = .fn x t1) (pre : H ⊢ₕ wpgen [(x,v)] t1 Q) :
    triple (.app (.val f) (.val v)) H Q := by
  subst f
  apply (wp_equiv _ _ _).mp
  refine himpl_trans ?_ (wp_app_fun x v t1 Q)
  rw [subst_eq_isubst_one]
  exact himpl_trans pre (sound _ _ _)

/-!
우리 언어에서 인수가 세 개인 함수는 함수를 반환하는 함수를 반환하는 함수다. 다음 보조정리는 인수의 이름이
서로 다를 때 세 번의 적용을 한꺼번에 처리한다.
-/

theorem xwp_lemma3 (sound : WpgenSound) {f v1 v2 v3 : Val} {x1 x2 x3 : String} {t1 : Trm}
    {H : Hprop} {Q : Post} (code : f = .fn x1 (.fn x2 (.fn x3 t1)))
    (h12 : x2 ≠ x1) (h13 : x3 ≠ x1) (h23 : x3 ≠ x2)
    (pre : H ⊢ₕ wpgen [(x1,v1),(x2,v2),(x3,v3)] t1 Q) :
    triple (.app (.app (.app (.val f) (.val v1)) (.val v2)) (.val v3)) H Q := by
  subst f
  have notVal (t u : Trm) : ¬ trmIsVal (.app t u) := fun ⟨_, h⟩ => nomatch h
  intro s hs
  refine .appLeft (R := fun r h => r = .fn x3 (subst x2 v2 (subst x1 v1 t1)) ∧ h = s) (notVal _ _) ?_ ?_
  · refine .appLeft (R := fun r h => r = .fn x2 (.fn x3 (subst x1 v1 t1)) ∧ h = s) (notVal _ _) ?_ ?_
    · apply Eval.appFn
      simp only [subst, h12, h13, ↓reduceIte]
      exact .fn ⟨rfl, rfl⟩
    · rintro _ _ ⟨rfl, rfl⟩
      apply Eval.appFn
      simp only [subst, h23, ↓reduceIte]
      exact .fn ⟨rfl, rfl⟩
  · rintro _ _ ⟨rfl, rfl⟩
    apply Eval.appFn
    simp only [subst_eq_isubst_one, ← isubst_app]
    exact sound _ _ _ _ (pre _ hs)

end WPgenRec

namespace XTactics

scoped macro_rules
  | `(tactic| xwp) => `(tactic| (
      intros
      first
        | refine WPgenRec.xwp_lemma (by assumption) (by first | rfl | assumption) ?_
        | refine WPgenRec.xwp_lemma3 (by assumption) (by first | rfl | assumption)
            (by decide) (by decide) (by decide) ?_
      simp only [wpgen, wpgenVar, isubst, lookup, rem, String.reduceEq, reduceIte]))

end XTactics

/-!
#### 6. 새 `wpgen`으로 예제 다시 살펴보기

예제 프로그램 `incrtwice`를 다시 살펴보자. 먼저 명세를 명시해 `xfun`을 호출하는 예를 보자. 여기서는 함수
`f`가 참조 `p`의 값을 1 증가시킨다고 명세한다. `f`의 본문은 한 번만 검증한다. 코드에 등장하는 `f`의 두 호출은
증명 스크립트에서 `xfun`에 인수로 넘긴 명세를 이용해 추론한다. 첫째 하위 목표에서 `body`는 `f`의 본문에 관한
가정이다. 이를 적용하면 이미 계산해 둔 본문의 공식이 목표로 남는다.
-/

namespace WPgenRec

open XTactics FormulaNotation ExampleLocalFunWpgen

theorem triple_incrtwice (sound : WpgenSound) (p : Loc) (n : Int) :
    triple (.app (.val incrtwice) (.val (.loc p))) (p ↦ₕ .int n) (fun _ => p ↦ₕ .int (n + 2)) := by
  xwp
  xfun (fun f => ∀ m : Int, triple (.app (.val f) (.val .unit)) (p ↦ₕ .int m)
    (fun _ => p ↦ₕ .int (m + 1)))
  · intro f body m
    apply body
    clear body
    xapp
    xsimpl
  · intro f Sf
    xapp
    xapp
    rw [Int.add_assoc]
    exact himpl_refl _

/-!
이번에는 인수 없이 `xfun`을 호출하는 예를 보자. 지역 함수에 관한 가정으로 주어지는 “일반 명세”는 함수 본문의
최약 사전 조건으로 함수의 동작을 기술하는 명제다. 함수 호출에 대해 추론할 때 이 일반 명세를 적용하면 함수
코드를 호출 위치에 인라인한 것과 같은 효과를 얻는다. 아래 예에서 `xappfun`은 가정 `body`를 이용해 `f`의
호출을, `xapp`은 명세 `triple_incr`를 이용해 `f`가 실행하는 `incr` 호출을 처리한다.
-/

theorem triple_incrtwice' (sound : WpgenSound) (p : Loc) (n : Int) :
    triple (.app (.val incrtwice) (.val (.loc p))) (p ↦ₕ .int n) (fun _ => p ↦ₕ .int (n + 2)) := by
  xwp
  xfun
  intro f body
  xappfun
  xapp
  xappfun
  xapp
  rw [Int.add_assoc]
  exact himpl_refl _

/-!
#### 7. 지역 재귀 함수 연습문제

지역 함수로 for 반복문을 구현하는 프로그램을 살펴보자. 이 프로그램은 `Repr` 장에서 소개한 `repeat`
프로그램을 일반화한다. 반복 함수는 반복 범위의 양 끝 `a`와 `b`, 그리고 반복문 본문을 나타내는 함수 `f`를
인수로 받는다. 지역 재귀 함수 `g`가 `a` 이상 `b` 미만인 모든 정수 `i`에 대해 `f i`를 실행한다.

```ocaml
fun a b f ->
  let rec g i = if i < b then (f i; g (i+1)) in
  g a
```
-/

def forloop : Val :=
  .fn "a" <| .fn "b" <| .fn "f" <|
  .letIn "g" (.fixpoint "g" "i" <|
    .letIn "c" (.app (.app (.val (.prim .lt)) (.var "i")) (.var "b")) <|
    .ite (.var "c")
      (.seq (.app (.var "f") (.var "i")) <|
        .letIn "j" (.app (.app (.val (.prim .add)) (.var "i")) (.val (.int 1))) <|
        .app (.var "g") (.var "j"))
      (.val .unit)) <|
  .app (.var "g") (.var "a")

/-!
비교 연산에도 명세가 필요하다. `xapp`이 쓸 수 있도록 등록도 해 둔다.
-/

theorem triple_lt (a b : Int) :
    triple (binary .lt (.int a) (.int b)) hempty (fun r => hpure (r = .bool (decide (a < b)))) :=
  fun _ hs => .binop (.lt a b) (fun _ hr => ⟨hr, hs⟩)

end WPgenRec

namespace XTactics

scoped macro_rules | `(tactic| xspec) => `(tactic| apply WPgenRec.triple_lt)

end XTactics

namespace WPgenRec

open XTactics FormulaNotation

/-!
`repeat`에서와 마찬가지로 `forloop`의 명세는 `Int → Hprop` 타입의 불변식 `I`로 표현한다. `f`에 관한 가정은
`I i`를 만족하는 상태에서 `f i`를 호출하면 `I (i + 1)`을 만족하는 상태에 도달한다고 말한다. 간단히 하기 위해
`a ≤ b`인 경우에만 함수의 명세를 제시한다.
-/

/-!
##### 연습문제: 별 4개, 표준, 특히 유용 (triple_forloop)

함수 `forloop`를 검증하라. 힌트: `g`의 명세를 `xfun`에 전달하라. 귀납법을 시작하려면 `i`와 그 범위 조건을
도입한 다음 `induction k : (b - i).toNat generalizing i`를 쓰라. 산술 부가 조건은 `omega`로 처리할 수 있다.
`xif` 다음에는 갈래마다 `decide (i < b)`에 관한 등식이 생기며, `of_decide_eq_true`와
`of_decide_eq_false`로 이를 명제로 바꿀 수 있다. `f`와 `g`의 명세에는 전제가 있으므로 `xapp`에 명시적으로
전달하라.
-/

theorem triple_forloop (sound : WpgenSound) (I : Int → Hprop) (a b : Int) (f : Val) (hab : a ≤ b)
    (hf : ∀ i, a ≤ i → i < b →
      triple (.app (.val f) (.val (.int i))) (I i) (fun _ => I (i + 1))) :
    triple (.app (.app (.app (.val forloop) (.val (.int a))) (.val (.int b))) (.val f))
      (I a) (fun _ => I b) := by
  sorry

end WPgenRec

/-!
### 역사적 배경

호어 논리의 검증 도구 중에는 최약 사전 조건 생성기를 기반으로 한 것이 많다. 대개 이런 도구는 명세와
불변식을 주석으로 단 소스 코드를 입력받고, 성립하면 프로그램의 올바름을 보장하는 논리식을 출력한다. 이
논리식은 보통 일차 논리로 표현하며 SMT 해결기 같은 자동화 도구로 증명한다.

이와 달리 이 장에서 소개한 최약 사전 조건 생성기는 주석 없는 코드에 적용한다. 따라서 생성되는 논리식은
명세나 불변식에 전혀 의존하지 않는다. 이처럼 체계적으로 구성할 수 있는 식을 문헌에서는 “특성 논리식”이라고
부른다. 이 개념은 [Hennessy and Milner 1985]의 프로세스 계산 연구에서 처음 등장했다. 이를 프로그램 논리에
처음 적용한 것은 [Honda, Berger, and Yoshida 2006]이며, 분리 논리에는 [Charguéraud 2010]의 박사학위 연구에서
처음 적용해 CFML로 이어졌다. 참고문헌은 `Bib` 장에 있다.

일반적으로 특성 논리식은 프로그램의 의미를 건전하고 완전하게 기술한다. Charguéraud의 박사학위 논문에서는
완전성을 지면에서 증명했고, 간단한 IMP 언어에 한해서만 기계화한 증명을 제시했다. 이 Lean 코드에서도
완전성은 증명하지 않는다. `wp t Q ⊢ₕ wpgen [] t Q` 꼴의 결과를 증명하더라도 이런 완전성만으로는 충분히
만족스럽지 않다. 이 함의는 프로그램이 어떤 동작을 보이면 프로그램 논리로 그 동작을 증명할 수 있다는 뜻이다.
하지만 이 명제는 지역 추론으로 프레임 규칙을 최대한 활용하는 _깔끔한_ 분리 논리 증명이 존재한다는 것까지
표현하지는 않는다.
-/

end SLF.WPgen
