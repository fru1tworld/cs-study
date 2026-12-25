-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
import SoftwareFoundation.«02_PLF».ch07_Stlc
import SoftwareFoundation.«02_PLF».Support.LF.CustomTactics
import SoftwareFoundation.«02_PLF».Support.LF.Typeclasses

import SoftwareFoundation.«02_PLF».Support.SFLCompat

/-!
# 부분타입

## 기본 개념

이제 여러 언어, 특히 객체 지향 프로그래밍 언어의 주요 특징인 부분타입을 살펴보자.
-/

/-!
### 부분타입이 필요한 예

다음 두 레코드 타입을 사용하는 프로그램을 작성한다고 하자.

    Person  = {name:String, age:Nat}
    Student = {name:String, age:Nat, gpa:Nat}

레코드를 갖춘 단순 타입 람다 계산에서 다음 항을 보자.

    (λ R:Person. (R.age)+1) {name="Pat", age=21, gpa=1}

이 항에는 타입을 부여할 수 없다. 필드 두 개짜리 레코드를 요구하는 함수에 필드 세 개짜리 레코드를
넘겼기 때문이다. `app` 규칙에서는 함수의 정의역 타입과 인자의 타입이 정확히 일치해야 한다.

그런데 함수가 요구한 것보다 더 많은 정보를 주었는데 왜 거부해야 할까? 함수 본문이 레코드 인자 `R`에
대해 실제로 하는 일은 `age` 필드를 읽는 것뿐이다. 타입이 허용하는 범위를 벗어난 연산은 할 수
없으므로 `gpa` 필드가 더 있든 없든 이 연산에는 영향이 없다. 직관적으로는 적어도 `age` 필드를 가진
모든 레코드 값에 이 함수를 적용할 수 있어야 한다.

더 일반적으로 필드가 많은 레코드는 그중 일부만 가진 레코드 자리에 안전하게 넣을 수 있다는 의미에서
어느 문맥에서나 적어도 그만큼 쓸모가 있다. 필드가 적은 타입을 기대하는 문맥에 필드가 더 많은 타입의
값을 주어도 문제가 생기지 않는다. 형식적으로 말하면 프로그램의 실행이 막히지 않는다.

여기에 쓰인 원리가 부분타입이다. 타입 `τ`의 값을 기대하는 모든 문맥에 타입 `σ`의 값을 안전하게 쓸 수
있으면 “`σ`는 `τ`의 부분타입이다”라고 하며 `σ <: τ`라고 쓴다. 부분타입은 레코드뿐 아니라 함수, 쌍 등
언어의 모든 타입 생성자에 적용할 수 있다.

안전한 대체 원리

    타입 `τ`의 값을 기대하는 모든 문맥에 타입 `σ`의 값을 안전하게 쓸 수 있으면 `σ`는 `τ`의
    부분타입이며 `σ <: τ`라고 쓴다.
-/

/-!
### 부분타입과 객체 지향 언어

부분타입은 여러 언어에서 중요한 역할을 한다. 특히 객체 지향 언어와 그 라이브러리의 설계에서 핵심이
된다.

Java나 C# 등의 객체는 레코드로 볼 수 있다. 어떤 필드에는 함수(메서드)가, 어떤 필드에는 데이터
값(필드 또는 인스턴스 변수)이 들어 있다. 객체 `o`의 메서드 `m`을 인자 `a₁..an`으로 호출하는 것은
대략 `o`에서 `m` 필드를 꺼내 `a₁..an`에 적용하는 일이다.

객체의 타입을 클래스라고 하며, 언어에 따라 인터페이스라고도 한다. 이 타입에는 객체가 제공하는
메서드와 데이터 필드가 나타난다. 클래스 사이에는 하위 클래스 관계가, 인터페이스 사이에는 하위
인터페이스 관계가 있다. 하위 클래스나 하위 인터페이스의 객체는 상위 클래스나 상위 인터페이스의
객체가 제공하는 메서드와 필드를 모두 제공해야 하며, 그 밖의 멤버를 추가로 가질 수도 있다.

상위 클래스 객체 자리에 하위 클래스 객체를 넣을 수 있다는 점은 복잡한 라이브러리를 구성할 때 특히
유용하다. 예를 들어 Java의 Swing 같은 GUI 도구 모음은 `Component`라는 추상 인터페이스를 정의할 수
있다. 버튼, 체크박스, 스크롤바처럼 화면에 표시되고 사용자와 상호작용하는 객체들의 공통 필드와
메서드를 이 인터페이스에 모은다. 공통 인터페이스만 사용하는 메서드는 이런 객체를 어느 것이든 받을 수
있다.

실제 객체 지향 언어에는 다른 기능도 많다. 필드를 갱신하거나 필드와 메서드를 비공개로 선언할 수 있다.
클래스는 객체를 생성할 때 쓰는 초기화 코드를 제공할 수 있고, 하위 클래스의 코드는 상속을 통해 상위
클래스의 코드와 협력할 수 있다. 정적 메서드와 정적 필드를 두기도 한다.

여기서는 논의를 단순하게 유지하기 위해 이런 기능들은 다루지 않는다. 이제부터는 객체나 클래스 자체도
더 언급하지 않는다. 관심이 있다면 Pierce(2002)에 자세한 설명이 있다. 대신 STLC라는 단순한 환경에서
하위 클래스·하위 인터페이스 관계의 핵심 개념을 살펴보자.
-/

/-!
### 포섭 규칙

이 장의 목표는 몇 가지 기본 기능을 갖춘 단순 타입 람다 계산에 부분타입을 추가하는 것이다. 두 단계가
필요하다.

  - 타입 사이의 이항 관계인 부분타입 관계를 정의한다.
  - 타입 부여 관계를 확장해 부분타입을 고려하게 한다.

두 번째 단계는 간단하다. 타입 부여 관계에 포섭(subsumption) 규칙 하나만 추가한다.

    Γ ⊢ t₁ ⦂ τ₁
     τ₁ <: τ₂
    -----------  (sub)
    Γ ⊢ t₁ ⦂ τ₂

직관적으로는 어떤 항에 대해 알고 있는 정보의 일부를 잊어도 된다는 규칙이다.

예를 들어 `t₁`이 필드 두 개를 가진 레코드(`τ₁ = {x:α→α, y:β→β}`)임을 알더라도 한 필드에 대한 정보를
잊어 `τ₂ = {y:β→β}`로 볼 수 있다. 그러면 필드 하나짜리 레코드를 요구하는 함수에도 `t₁`을 넘길 수
있다.
-/

/-!
### 부분타입 관계

핵심은 첫 번째 단계인 `σ <: τ`의 정의다. 정의의 각 규칙을 차례로 살펴보자.
-/

/-!
#### 구조 규칙

먼저 개별 타입 생성자와 무관한 두 가지 구조 규칙을 둔다. 첫 번째는 추이성이다. `σ`가 `υ`보다 더
풍부하거나 안전하고 `υ`가 `τ`보다 그렇다면 `σ`도 `τ`보다 그렇다는 뜻이다.

    σ <: υ
    υ <: τ
    ------  (trans)
    σ <: τ

두 번째는 반사성이다. 당연히 어떤 타입 `τ`든 자기 자신을 대신할 수 있다.

    ------  (refl)
    τ <: τ
-/

/-!
#### 곱 타입

이제 개별 타입 생성자를 살펴보자. 첫 번째는 곱 타입이다. 각 성분이 각각 대응하는 성분의 부분타입이면
쌍 전체도 부분타입 관계에 있다.

         σ₁ <: τ₁
         σ₂ <: τ₂
    ------------------  (prod)
    σ₁ × σ₂ <: τ₁ × τ₂
-/

/-!
#### 함수 타입

화살표로 나타내는 함수 타입의 부분타입 규칙은 조금 덜 직관적이다. 함수 `F`와 `G`의 타입이 다음과
같다고 하자.

    F : C → Student
    G : (C→Person) → D

`F`는 타입이 `Student`인 레코드를 반환하고, 고차 함수 `G`는 타입이 `Person`인 레코드를 반환하는
함수를 인자로 받는다. `Student`가 `Person`의 부분타입이라고 하자. 타입이 정확히 일치하지 않아도
`G F`는 안전하다. `G`는 `F`를 타입 `C`의 인자에 적용할 수 있을 뿐이다. 결과가 실제로는 `Student`이고
`G`는 `Person`을 기대하지만, `G`가 읽을 수 있는 `name`과 `age` 필드는 결과에 반드시 들어 있다.

이 예에 따르면 결과 타입이 부분타입 관계에 있을 때 두 함수 타입도 부분타입 관계에 놓을 수 있다.

         σ₂ <: τ₂
    ------------------  (arrow_co)
    σ₁ → σ₂ <: σ₁ → τ₂

두 함수 타입의 인자 타입까지 부분타입 관계에 있도록 일반화할 수도 있다.

         τ₁ <: σ₁
         σ₂ <: τ₂
    ------------------  (arrow)
    σ₁ → σ₂ <: τ₁ → τ₂

다만 인자 타입의 관계는 방향이 반대다. `σ₁→σ₂`가 `τ₁→τ₂`의 부분타입이 되려면 `τ₁`이 `σ₁`의
부분타입이어야 한다. 화살표 생성자는 첫 번째 인자에 대해 반공변이고 두 번째 인자에 대해 공변이라고
한다.

다음 예에서 이 차이를 살펴보자.

    F : Person → C
    G : (Student → C) → D

`G F`는 안전하다. `G`의 본문은 `F`를 타입 `Student`인 인자에 적용할 수 있을 뿐이다. `F`가 요구하는
것은 적어도 `Person`의 필드를 갖춘 레코드이므로 이 적용은 항상 성공한다. 그래서 `Student`가
`Person`의 부분타입이면 `Person → C`가 `Student → C`의 부분타입이다.

타입이 `σ₁→σ₂`인 함수 `f`는 `σ₁`의 값을 받을 수 있으므로 `σ₁`의 부분타입 `τ₁`에 속하는 값도 받을 수
있다. 또 `f`가 반환하는 `σ₂`의 값은 `σ₂`의 상위타입 `τ₂`의 값으로도 볼 수 있다. 따라서 타입
`σ₁→σ₂`인 모든 함수 `f`를 타입 `τ₁→τ₂`인 함수로 볼 수 있다.
-/

/-!
#### 퀴즈

`σ <: τ`이고 `υ <: δ`라고 하자. 다음 부분타입 명제 중 거짓인 것은 무엇인가?

(A) `σ×υ <: τ×δ`

(B) `τ→υ <: σ→υ`

(C) `(σ→υ) → (σ×δ)  <:  (σ→υ) → (τ×υ)`

(D) `(τ×υ) → δ  <:  (σ×υ) → δ`

(E) `σ→υ <: σ→δ`
-/

/-!
#### 퀴즈

다시 `σ <: τ`이고 `υ <: δ`라고 하자. 다음 중 틀린 것은 무엇인가?

(A) `(τ→τ)×υ  <: (σ→τ)×δ`

(B) `τ→υ <: σ→δ`

(C) `(σ→υ) → (σ→δ)  <:  (τ→υ) → (τ→δ)`

(D) `(σ→δ) → δ  <:  (τ→υ) → δ`

(E) `σ → (δ→υ) <: σ → (υ→υ)`
-/

/-!
#### 레코드

레코드 타입 사이의 부분타입 관계는 어떻게 정의할까?

기본 생각은 필드가 적은 레코드 자리에 더 많은 필드를 가진 레코드를 써도 안전하다는 것이다. 주어진
레코드 타입에 필드를 추가하면 항상 부분타입이 된다. `x`와 `y` 필드를 기대하는 코드는 `x`, `y`, `z`
필드를 가진 레코드를 받아도 상관없다. `z`가 쓰이지 않을 뿐이다. 예를 들면 다음과 같다.

    {name:String, age:Nat, gpa:Nat} <: {name:String, age:Nat}
             {name:String, age:Nat} <: {name:String}
                      {name:String} <: {}

이를 레코드의 너비 부분타입(width subtyping)이라 한다.

레코드의 한 필드 타입을 그 부분타입으로 바꾸어도 레코드의 부분타입이 된다. `τ` 타입의 `x` 필드를
기대하는 코드는 `σ`가 `τ`의 부분타입이기만 하면 `x`의 타입이 `σ`인 레코드도 받을 수 있다. 예를 들면
다음과 같다.

    {x:Student} <: {x:Person}

이를 깊이 부분타입(depth subtyping)이라 한다.

마지막으로 레코드 타입의 필드는 어떤 순서로든 적어야 하지만 실제로 그 순서에 의미는 없다. 다음 예를
보자.

    {name:String,age:Nat} <: {age:Nat,name:String}

이를 순열 부분타입(permutation subtyping)이라 한다.

이 요건을 다음과 같이 레코드의 부분타입 규칙 하나로 형식화할 수도 있다.

             ∀ jₖ in j₁..jₙ,
        ∃ iₚ in i₁..iₘ, such that
            jₖ=iₚ and σₚ <: τₖ
    ----------------------------------  (rcd)
    {i₁:σ₁...iₘ:σₘ} <: {j₁:τ₁...jₙ:τₙ}

왼쪽 레코드는 오른쪽 레코드의 필드 이름을 모두 가져야 하고 다른 필드를 더 가질 수 있다. 이름이 같은
필드끼리는 타입이 부분타입 관계에 있어야 한다.

하지만 이 규칙은 복잡하고 읽기 어려워 보통 더 단순한 세 규칙으로 나눈다. 세 규칙을 `trans`로
조합하면 같은 관계를 모두 유도할 수 있다.

첫째, 레코드 타입의 끝에 필드를 추가하면 부분타입이 된다.

                  n > m
    ----------------------------------  (rcdWidth)
    {i₁:τ₁...iₙ:τₙ} <: {i₁:τ₁...iₘ:τₘ}

`rcdWidth`를 쓰면 앞쪽 필드를 유지하고 뒤쪽 필드를 버릴 수 있다. 예를 들면
`{age:Nat,name:String} <: {age:Nat}`이다.

둘째, 복합 레코드 타입을 구성하는 각 성분 안에도 부분타입을 적용할 수 있다.

         σ₁ <: τ₁  ...  σₙ <: τₙ
    ----------------------------------  (rcdDepth)
    {i₁:σ₁...iₙ:σₙ} <: {i₁:τ₁...iₙ:τₙ}

예를 들어 `rcdDepth`와 `rcdWidth`를 함께 써서 `{y:Student, x:Nat} <: {y:Person}`을 보일 수 있다.

셋째, 부분타입 관계에서 필드의 순서를 바꿀 수 있다. 예를 들어
`{name:String, gpa:Nat, age:Nat} <: Person`을 유도하고 싶지만, `rcdDepth`와 `rcdWidth`만으로는 맨
끝의 필드밖에 버리지 못한다. 그래서 다음 규칙을 추가한다.

    {i₁:σ₁...iₙ:σₙ} is a permutation of {j₁:τ₁...jₙ:τₙ}
    ---------------------------------------------------  (rcdPerm)
            {i₁:σ₁...iₙ:σₙ} <: {j₁:τ₁...jₙ:τₙ}

실제 언어를 설계할 때는 이 규칙들 중 일부만 채택하기도 한다. Java의 예를 보자.

  - 각 클래스 멤버(필드 또는 메서드)에 인덱스를 하나씩 할당하고 하위 클래스에 멤버가 늘어나면
    오른쪽으로 새 인덱스를 추가할 수 있다. 즉 클래스에서는 순열을 허용하지 않는다.
  - 한 클래스가 여러 인터페이스를 구현할 수 있다. 이른바 인터페이스의 다중 상속이다. 즉
    인터페이스에서는 순열을 허용한다.
  - 초기 Java에서는 하위 클래스가 상위 클래스 메서드의 인자 타입이나 반환 타입을 바꿀 수 없었다.
    관점에 따라 깊이 부분타입 또는 함수 부분타입이 없다고 볼 수 있다.
-/

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (arrow_sub_wrong)

함수 타입의 왼쪽과 오른쪽을 모두 공변으로 잘못 정의했다고 하자.

         σ₁ <: τ₁
         σ₂ <: τ₂
    ------------------  (arrowWrong)
    σ₁ → σ₂ <: τ₁ → τ₂

다음 타입을 갖는 함수 `F`와 `G`의 구체적인 예를 제시하자.

    F : Student → Nat
    G : (Person → Nat) → Nat

`G F`의 실행이 도중에 막히도록 하자. 비형식적인 문법을 써도 되며 실행이 막힘을 형식적으로 증명할
필요는 없다.
-/

/-!
#### ⊤

끝으로 부분타입 관계에 최댓원소를 두면 편리하다. 다른 모든 타입보다 위에 있고 타입이 올바른 모든
값을 포함하는 타입이다. 이를 위해 `⊤`(‘톱’이라고 읽고 ⊤로 표기한다)이라는 새 타입 상수와 모든 타입을
그 아래에 놓는 부분타입 규칙을 추가한다.

    ------  (⊤)
    σ <: ⊤

`⊤` 타입은 Java와 C#의 `Object` 타입에 대응한다.
-/

/-!
#### 정리

기본 타입들의 집합 위에 정의된 순수 STLC에서 시작해 다음 요소를 추가하면 부분타입을 가진 STLC가
된다.

    기본 타입 `⊤`를 추가한다.

    타입 부여 관계에 포섭 규칙을 추가한다.

        Γ ⊢ t₁ ⦂ τ₁
         τ₁ <: τ₂
        -----------  (sub)
        Γ ⊢ t₁ ⦂ τ₂

    다음과 같이 부분타입 관계를 정의한다.

                              σ <: υ
                              υ <: τ
                              ------                         (trans)
                              σ <: τ

                              ------                         (refl)
                              τ <: τ

                              ------                         (⊤)
                              σ <: ⊤

                             σ₁ <: τ₁
                             σ₂ <: τ₂
                        ------------------                   (prod)
                        σ₁ × σ₂ <: τ₁ × τ₂

                             τ₁ <: σ₁
                             σ₂ <: τ₂
                        ------------------                   (arrow)
                        σ₁ → σ₂ <: τ₁ → τ₂

                              n > m
                ----------------------------------           (rcdWidth)
                {i₁:τ₁...iₙ:τₙ} <: {i₁:τ₁...iₘ:τₘ}

                     σ₁ <: τ₁  ...  σₙ <: τₙ
                ----------------------------------           (rcdDepth)
                {i₁:σ₁...iₙ:σₙ} <: {i₁:τ₁...iₙ:τₙ}

        {i₁:σ₁...iₙ:σₙ} is a permutation of {j₁:τ₁...jₙ:τₙ}
        ---------------------------------------------------  (rcdPerm)
                {i₁:σ₁...iₙ:σₙ} <: {j₁:τ₁...jₙ:τₙ}
-/

/-!
#### 퀴즈

`σ <: τ`이고 `υ <: δ`라고 하자. 다음 부분타입 명제 중 거짓인 것은 무엇인가?

(A) `σ×υ <: ⊤`

(B) `{i₁:σ,i₂:τ}→υ <: {i₁:σ,i₂:τ,i₃:δ}→υ`

(C) `(σ→τ) → (⊤ → ⊤)  <:  (σ→τ) → ⊤`

(D) `(⊤ → ⊤) → δ  <:  ⊤ → δ`

(E) `σ → {i₁:υ,i₂:δ} <: σ → {i₂:δ,i₁:υ}`
-/

/-!
#### 퀴즈

다음 보기들은 어떨까?

(A) `{i₁:⊤} <: ⊤`

(B) `⊤ → (⊤ → ⊤)  <:  ⊤ → ⊤`

(C) `{i₁:τ} → {i₁:τ}  <:  {i₁:τ,i₂:σ} → ⊤`

(D) `{i₁:τ,i₂:δ,i₃:δ} <: {i₁:σ,i₂:υ} × {i₃:δ}`

(E) `⊤ → {i₁:υ,i₂:δ} <: {i₁:σ} → {i₂:δ,i₁:δ}`
-/

/-!
### 연습문제

다음 사고 실험은 뒤에서 형식적인 연습문제로 다시 만난다.
-/

/-!
#### 연습문제: 별 1개, 표준, 선택 (subtype_instances_tf_1)

타입 `σ`, `τ`, `υ`, `δ`가 `σ <: τ`와 `υ <: δ`를 만족한다고 하자. 다음 각 부분타입 명제 뒤에 참이면
true, 거짓이면 false를 적자. 여기서 `A`, `B`, `C`는 `Bool`, `Nat` 같은 기본 타입이다.

  - `τ→σ <: τ→σ`
  - `⊤→υ <: σ→⊤`
  - `(C→C) → (A*B)  <:  (C→C) → (⊤*B)`
  - `τ→τ→υ <: σ→σ→δ`
  - `(τ→τ)→υ <: (σ→σ)→δ`
  - `((τ→σ)→τ)→υ <: ((σ→τ)→σ)→δ`
  - `σ*δ <: τ*υ`
-/

/-!
#### 연습문제: 별 2개, 표준 (subtype_order)

다음 타입들은 부분타입 관계에서 선형 순서를 이룬다.

  - `⊤`
  - `⊤ → Student`
  - `Student → Person`
  - `Student → ⊤`
  - `Person → Student`

이 타입들을 가장 구체적인 것부터 가장 일반적인 것까지 순서대로 적자.

이 순서에서 `⊤→⊤→Student`는 어디에 놓일까? `⊤ → (⊤ → Student)`와 위의 다섯 타입을 각각 비교하자.
일부와는 아무런 관계가 없을 수도 있다.
-/

/-!
#### 연습문제: 별 1개, 표준 (subtype_instances_tf_2)

다음 명제 각각에 참이면 true, 거짓이면 false를 적자.

    ∀ σ τ,
        σ <: τ  →
        σ→σ   <:  τ→τ

    ∀ σ,
         σ <: A→A →
         ∃ τ,
            σ = τ→τ  ∧  τ <: A

    ∀ σ τ₁ τ₂,
         (σ <: τ₁ → τ₂) →
         ∃ σ₁ σ₂,
            σ = σ₁ → σ₂  ∧  τ₁ <: σ₁  ∧  σ₂ <: τ₂

    ∃ σ, σ <: σ → σ

    ∃ σ, σ→σ <: σ

    ∀ σ τ₁ τ₂,
         σ <: τ₁×τ₂ →
         ∃ σ₁ σ₂,
            σ = σ₁×σ₂  ∧  σ₁ <: τ₁  ∧  σ₂ <: τ₂
-/

/-!
#### 연습문제: 별 1개, 표준 (subtype_concepts_tf)

다음 명제 가운데 참인 것과 거짓인 것을 가려내자.

  - 다른 모든 타입의 상위타입인 타입이 존재한다.
  - 다른 모든 타입의 부분타입인 타입이 존재한다.
  - 다른 모든 쌍 타입의 상위타입인 쌍 타입이 존재한다.
  - 다른 모든 쌍 타입의 부분타입인 쌍 타입이 존재한다.
  - 다른 모든 함수 타입의 상위타입인 함수 타입이 존재한다.
  - 다른 모든 함수 타입의 부분타입인 함수 타입이 존재한다.
  - 부분타입 관계에 서로 다른 타입들의 무한 하강 사슬이 존재한다. 즉 무한 타입열 `σ₀`, `σ₁`, …에서
    모든 `σi`가 서로 다르고 각 `σ(i+1)`은 `σi`의 부분타입이다.
  - 부분타입 관계에 서로 다른 타입들의 무한 상승 사슬이 존재한다. 즉 무한 타입열 `σ₀`, `σ₁`, …에서
    모든 `σi`가 서로 다르고 각 `σ(i+1)`은 `σi`의 상위타입이다.
-/

/-!
#### 연습문제: 별 2개, 표준 (proper_subtypes)

다음 명제가 참인지 거짓인지 판단하고 이유를 간단히 설명하자. 여기서부터 `A`는 임의의 기본 타입을
가리킨다. 아래의 형식 언어에서는 이름이 `n`인 기본 타입을 `Ty.base n`으로 쓰므로 두 번째 선택지는
`∃ n, τ = Ty.base n`이 된다.

    ∀ τ,
         ¬(τ = Bool ∨ τ = A) →
         ∃ σ,
            σ <: τ  ∧  σ ≠ τ
-/

/-!
#### 연습문제: 별 2개, 표준 (small_large_1)

    다음 명제를 참으로 만드는 가장 작은 타입 `τ`는 무엇인가? 크기는 부분타입 관계를 기준으로 한다.
    기본 타입에 `Unit`이 있고 `unit`은 그 타입의 상수라고 가정하자.

        ∅ ⊢ (λP:τ×⊤. P.fst) ((λZ:A. Z), unit) ⦂ A→A

    같은 명제를 참으로 만드는 가장 큰 타입 `τ`는 무엇인가?
-/

/-!
#### 연습문제: 별 2개, 표준 (small_large_2)

    다음 명제를 참으로 만드는 가장 작은 타입 `τ`는 무엇인가?

        ∅ ⊢ (λP:(A→A × B→B). P) ((λZ:A. Z), (λZ:B. Z)) ⦂ τ

    같은 명제를 참으로 만드는 가장 큰 타입 `τ`는 무엇인가?
-/

/-!
#### 연습문제: 별 2개, 표준, 선택 (small_large_3)

    다음 명제를 참으로 만드는 가장 작은 타입 `τ`는 무엇인가?

        X:A ⊢ (λP:(A×τ). (P.snd) (P.fst)) (X, λZ:A. Z) ⦂ A

    같은 명제를 참으로 만드는 가장 큰 타입 `τ`는 무엇인가?
-/

/-!
#### 퀴즈

다음 명제를 참으로 만드는 가장 작은 타입 `τ`는 무엇인가?

    X:A ⊢ (λP:(A×τ). (P.snd) (P.fst)) (X, λZ:A. Z) ⦂ A

(A) `⊤`

(B) `A`

(C) `⊤→⊤`

(D) `⊤→A`

(E) `A→A`

(F) `A→⊤`
-/

/-!
#### 퀴즈

다음 명제를 참으로 만드는 가장 큰 타입 `τ`는 무엇인가?

    X:A ⊢ (λP:(A×τ). (P.snd) (P.fst)) (X, λZ:A. Z) ⦂ A

(A) `⊤`

(B) `A`

(C) `⊤→⊤`

(D) `⊤→A`

(E) `A→A`

(F) `A→⊤`
-/

/-!
#### 퀴즈

“`Bool`에는 자기 자신과 다른 부분타입이 없다.” 즉 `Bool` 이하인 타입은 `Bool` 자신뿐이다.

참

거짓
-/

/-!
#### 퀴즈

“타입 `σ`, `τ₁`, `τ₂`에 대해 `σ <: τ₁ → τ₂`라고 하자. 그러면 `σ` 자체도 함수 타입이다. 즉 어떤
`σ₁`과 `σ₂`에 대해 `σ = σ₁ → σ₂`이며 `τ₁` <: `σ₁`이고 `σ₂ <: τ₂`이다.”

참

거짓
-/

/-!
#### 연습문제: 별 2개, 표준 (small_large_4)

    다음 명제를 참으로 만드는 가장 작은 타입 `τ`가 있다면 무엇인가?

        ∃ σ,
          ∅ ⊢ (λP:(A×τ). (P.snd) (P.fst)) ⦂ σ

    같은 명제를 참으로 만드는 가장 큰 타입 `τ`는 무엇인가?
-/

/-!
#### 연습문제: 별 2개, 표준 (smallest_1)

다음 명제를 참으로 만드는 가장 작은 타입 `τ`가 있다면 무엇인가?

    ∃ σ t,
      ∅ ⊢ (λX:τ. X X) t ⦂ σ
-/

/-!
#### 연습문제: 별 2개, 표준 (smallest_2)

다음 명제를 참으로 만드는 가장 작은 타입 `τ`는 무엇인가?

    ∅ ⊢ (λX:⊤. X) ((λZ:A. Z), (λZ:B. Z)) ⦂ τ
-/

/-!
#### 연습문제: 별 3개, 표준, 선택 (count_supertypes)

레코드 타입 `{x:A, y:C→C}`의 상위타입은 몇 개인가? 즉 `{x:A, y:C→C} <: τ`인 서로 다른 타입 `τ`의
개수를 구하자. 서로가 서로의 부분타입이더라도 표기가 다르면 다른 타입으로 센다. 예를 들어
`{x:A,y:B}`와 `{y:B,x:A}`는 다르다.
-/

/-!
#### 연습문제: 별 2개, 표준 (pair_permutation)

곱 타입의 부분타입 규칙은

       σ₁ <: τ₁
       σ₂ <: τ₂
    --------------  (prod)
    σ₁*σ₂ <: τ₁*τ₂

직관적으로 레코드의 깊이 부분타입 규칙에 대응한다. 이 비유를 확장해 다음과 같은 순열 규칙을

    --------------
    τ₁*τ₂ <: τ₂*τ₁

곱 타입에도 추가하는 것을 생각해 볼 수 있다. 좋은 생각일까? 그 이유를 간단히 설명하자.
-/

/-!
## 형식적 정의
-/

namespace StlcSub

open scoped MyGetElem

/-!
앞에서 설명한 내용을 형식화하는 데 필요한 정의는 대부분 지난 장과 같다. 특히 언어의 구문과 연산
의미론은 그대로다. 타입 부여 관계에 포섭 규칙을 추가하고 부분타입 관계를 `inductive`로 새로 정의하면
된다. 먼저 달라지지 않은 부분부터 살펴보자.

지금은 곱을 타입과 항의 구문에만 넣고 나머지 정의에서는 제외한다. 아래의 `products` 연습문제에서 값
관계, 연산 의미론, 부분타입 관계, 타입 부여 관계와 진행성·보존성 증명까지 확장하여 곱을 온전히
지원하게 된다.
-/

/-!
### 핵심 정의

#### 구문

이 장의 나머지 부분에서는 기본 타입, 불리언, 함수 타입, `Unit`, `⊤`만 형식화한다. 레코드는 생략하고
곱 타입은 연습문제로 남긴다. 예제를 다양하게 만들기 위해 `String`, `Float` 같은 기본 타입의 집합도
임의로 추가한다. 예제용이므로 이 타입에 대한 연산을 별도로 정의하지 않지만 원한다면 쉽게 추가할 수
있다.
-/

inductive Ty : Type where
  | top   : Ty
  | bool  : Ty
  | base  : String → Ty
  | arrow : Ty → Ty → Ty
  | unit  : Ty
  | prod : Ty → Ty → Ty

inductive Tm : Type where
  | var : String → Tm
  | app : Tm → Tm → Tm
  | abs : String → Ty → Tm → Tm
  | tru : Tm
  | fls : Tm
  | ite : Tm → Tm → Tm → Tm
  | unit : Tm
  | pair : Tm → Tm → Tm
  | fst : Tm → Tm
  | snd : Tm → Tm

/-!
이 언어에서는 Stlc와 같은 `<{ ... }>` 표기를 쓴다. 항의 위치에 오는 라틴 대문자 식별자는 대상 언어의
변수(`Tm.var`)다. 타입 위치에서는 `Bool`과 `Unit`이 앞서 정의한 지정 타입이고, `A`, `Int`,
`String`처럼 다른 라틴 대문자 식별자는 `Ty`의 기본 타입이다. 소문자와 그리스 문자 식별자는 현재
범위의 Lean 변수를 직접 가리킨다. 임의의 Lean 식을 넣을 때는 `~`로 역인용해야 한다.

다음 코드는 이 표기와 그 출력 형식을 구현한다. 건너뛰어도 된다.
-/

scoped syntax:50 stlcTy:51 " × " stlcTy:50 : stlcTy
scoped syntax:max " ⊤ " : stlcTy
scoped syntax:50 "if " stlcTm:51 " then " stlcTm:50
  " else " stlcTm:50 : stlcTm
scoped syntax:max " ( " stlcTm:60 " , " stlcTm:60 " ) " : stlcTm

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
  subst := `StlcSub.subst
  hasType := `StlcSub.HasType

def subTyHandler : TyElabHandler :=
  fun recur k T => do
    match T with
    | `(stlcTy| ⊤) => do
        return mkConst ``Ty.top
    | `(stlcTy| Bool) => do
        return mkConst ``Ty.bool
    | `(stlcTy| Unit) => do
        return mkConst ``Ty.unit
    | `(stlcTy| $T₁:stlcTy × $T₂:stlcTy) => do
        let T₁ ← recur T₁
        let T₂ ← recur T₂
        return mkApp2 (mkConst ``Ty.prod) T₁ T₂
    | _ => k T

/--
해석되지 않은 타입 식별자는 기본 타입으로 처리한다. 범위 안의 Lean 변수 `τ : Ty`에 암묵적
역인용이 먼저 적용되어야 하므로 이 처리는 `commonTyHandler` 다음에 실행한다.
-/

def baseTyHandler : TyElabHandler :=
  fun _recur k T => do
    match T with
    | `(stlcTy| $id:ident) => do
        match classifyIdent? id with
        | some (.object, name) =>
          return mkApp (mkConst ``Ty.base) (mkStrLit name)
        | _ => k T
    | _ => k T

def tyHandlers : TyElabHandler :=
  subTyHandler.orElse
    ((commonTyHandler language).orElse baseTyHandler)

partial def elabTy : TyElab :=
  tyHandlers elabTy <| unsupportedTy language

def subTmHandler : TmElabHandler :=
  fun recur k Γ free t => do
    match t with
    | `(stlcTm| true) =>
        return (mkConst ``Tm.tru, free)
    | `(stlcTm| false) =>
        return (mkConst ``Tm.fls, free)
    | `(stlcTm| Bool) =>
        throwError "`Bool` is not a valid term."
    | `(stlcTm| Unit) =>
        throwError "`Unit` is not a valid term."
    | `(stlcTm| if $c:stlcTm then $t:stlcTm else $e:stlcTm) => do
        let (c, free) ← recur Γ free c
        let (t, free) ← recur Γ free t
        let (e, free) ← recur Γ free e
        return (mkApp3 (mkConst ``Tm.ite) c t e, free)
    | `(stlcTm| unit) =>
        return (mkConst ``Tm.unit, free)
    | `(stlcTm| ($t₁:stlcTm, $t₂:stlcTm)) => do
        let (t₁, free) ← recur Γ free t₁
        let (t₂, free) ← recur Γ free t₂
        return (mkApp2 (mkConst ``Tm.pair) t₁ t₂, free)
    | `(stlcTm| fst $t:stlcTm) => do
        let (t, free) ← recur Γ free t
        return (mkApp (mkConst ``Tm.fst) t, free)
    | `(stlcTm| snd $t:stlcTm) => do
        let (t, free) ← recur Γ free t
        return (mkApp (mkConst ``Tm.snd) t, free)
    | _ => k Γ free t

def tmHandlers : TmElabHandler :=
  subTmHandler.orElse (commonTmHandler language elabTy)

partial def elabTm : TmElab := tmHandlers elabTm unsupportedTm

def elabCtx : CtxElab :=
  elabCtxCommon language elabTy

@[scoped term_elab StlcCommon.bracket]
def elabBracket : TermElab :=
  fun stx expectedType? => do
    let `(<{ $q:stlcQuoted }>) := stx
      | throwUnsupportedSyntax
    elabQuoted language elabTy elabTm elabCtx q expectedType?

end Elab

open scoped Elab

namespace Delab

open StlcCommon Elab Delab
open Lean PrettyPrinter Delaborator

@[app_unexpander Ty.top]
private def Ty.unexpandTop : Unexpander
  | _ => `(<{ ⊤ }>)

@[app_unexpander Ty.bool]
private def Ty.unexpandBool : Unexpander
  | stx => do
      let Bool := mkObjectIdentFrom stx "Bool"
      let T ← `(stlcTy| $Bool:ident)
      `(<{ $T:stlcTy }>)

@[app_unexpander Ty.unit]
private def Ty.unexpandUnit : Unexpander
  | stx => do
      let Unit := mkObjectIdentFrom stx "Unit"
      let T ← `(stlcTy| $Unit:ident)
      `(<{ $T:stlcTy }>)

@[app_unexpander Ty.arrow]
private def Ty.unexpandArrow : Unexpander := Delab.unexpandArrow

@[app_unexpander Ty.prod]
private def Ty.unexpandProd : Unexpander
  | `($_ $T₁ $T₂) => do
      let T₁' := getTy T₁
      let T₂' := getTy T₂
      `(<{ $T₁':stlcTy × $T₂':stlcTy }>)
  | _ => throw ()

private def reservedTyNames : String → Bool
  | "Bool" | "Unit" => true
  | _ => false

@[app_unexpander Ty.base]
private def Ty.unexpandBase : Unexpander
  | stx@`($_ $s:str) => do
      let name := s.getString
      let id := mkObjectIdentFrom stx name
      match classifyIdent? id, reservedTyNames name with
      | some (.object, _), false =>
          let T ← `(stlcTy| $id:ident)
          `(<{ $T:stlcTy }>)
      | _, _ => throw ()
  | _ => throw ()

private def reservedTmNames : String → Bool
  | "true" | "false" | "Bool"
  | "Unit" | "unit" | "fst"
  | "snd" => true
  | _ => false

@[app_unexpander Tm.var]
private def Tm.unexpandVar : Unexpander :=
  Delab.unexpandVar reservedTmNames ``Tm.var

@[app_delab Tm.var]
private def Tm.delabVar : Delab := Delab.delabVar ``Tm.var

@[app_unexpander Tm.app]
private def Tm.unexpandApp : Unexpander := Delab.unexpandApp

@[app_unexpander Tm.abs]
private def Tm.unexpandAbs : Unexpander := Delab.unexpandAbs

@[app_unexpander Tm.tru]
private def Tm.unexpandTru : Unexpander
  | stx => do
      let tru := mkObjectIdentFrom stx "true"
      let t ← `(stlcTm| $tru:ident)
      `(<{ $t:stlcTm }>)

@[app_unexpander Tm.fls]
private def Tm.unexpandFls : Unexpander
  | stx => do
      let fls := mkObjectIdentFrom stx "false"
      let t ← `(stlcTm| $fls:ident)
      `(<{ $t:stlcTm }>)

@[app_unexpander Tm.ite]
private def Tm.unexpandIte : Unexpander
  | `($_ $c $t $e) => do
      let c' := getTm c
      let t' := getTm t
      let e' := getTm e
      `(<{if $c':stlcTm then $t':stlcTm else $e':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.unit]
private def Tm.unexpandUnit : Unexpander
  | stx => do
      let unit := mkObjectIdentFrom stx "unit"
      let t ← `(stlcTm| $unit:ident)
      `(<{ $t:stlcTm }>)

@[app_unexpander Tm.pair]
private def Tm.unexpandPair : Unexpander
  | `($_ $t₁ $t₂) => do
      let t₁' := getTm t₁
      let t₂' := getTm t₂
      `(<{ ($t₁':stlcTm, $t₂':stlcTm) }>)
  | _ => throw ()

@[app_unexpander Tm.fst]
private def Tm.unexpandFst : Unexpander
  | stx@`($_ $t) => do
      let fst := mkObjectIdentFrom stx "fst"
      let t' := getTm t
      `(<{ $fst:ident $t':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.snd]
private def Tm.unexpandSnd : Unexpander
  | stx@`($_ $t) => do
      let snd := mkObjectIdentFrom stx "snd"
      let t' := getTm t
      `(<{ $snd:ident $t':stlcTm }>)
  | _ => throw ()

end Delab

/-!
#### 치환

치환의 정의는 순수 STLC에서와 정확히 같다. 쌍과 사영에 관한 세 경우는 `sorry`로 남겨 두었으며
`products` 연습문제에서 완성한다.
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
  -- 단위 타입
  | .unit => <{ unit }>
  -- 불리언
  | .tru => <{ true }>
  | .fls => <{ false }>
  | .ite t₁ t₂ t₃ =>
      <{ if [x := s] t₁ then [x := s] t₂ else [x := s] t₃ }>

  -- `products` 연습문제를 풀 때 다음 경우들을 완성하자.
  | .pair t₁ t₂ =>
      sorry
  | .fst t =>
      sorry
  | .snd t =>
      sorry

/-!
다음 선언은 이 표기를 어떻게 출력할지만 정한다. 건너뛰어도 된다.
-/

open Lean PrettyPrinter in
@[app_unexpander subst]
def unexpandSubst : Unexpander := StlcCommon.Delab.unexpandSubst

/-!
#### 축약

`IsValue`와 `Step`의 정의도 마찬가지다.
-/

inductive Tm.IsValue : Tm → Prop where
  | abs (x : String) (τ₂ : Ty) (t₁ : Tm) :
      IsValue <{λ x : τ₂ . t₁}>
  | tru :
      IsValue <{true}>
  | fls :
      IsValue <{false}>
  | unit :
      IsValue <{unit}>

-- `products` 연습문제를 풀 때 규칙을 더 추가하자.

attribute [StlcSubEval] Tm.IsValue.abs Tm.IsValue.tru Tm.IsValue.fls
    Tm.IsValue.unit

section
set_option hygiene false in
local notation:40 t:41 " ⟶ " t':41 => Step t t'

inductive Step : Tm → Tm → Prop where
  -- 순수 STLC
  | appAbs (x : String) (τ₂ : Ty) (t₁ v₂ : Tm) :
      v₂.IsValue →
       <{(λ x : τ₂ . t₁) v₂}> ⟶ <{ [x := v₂] t₁ }>
  | app₁ (t₁ t₁' t₂ : Tm) :
      t₁ ⟶ t₁' →
      <{t₁ t₂}> ⟶ <{t₁' t₂}>
  | app₂ (v₁ t₂ t₂' : Tm) :
      v₁.IsValue →
      t₂ ⟶ t₂' →
      <{v₁ t₂}> ⟶ <{v₁ t₂'}>
  -- 불리언
  | ifStep (t₁ t₁' t₂ t₃ : Tm) (h : t₁ ⟶ t₁') :
      <{ if t₁ then t₂ else t₃ }> ⟶ <{ if t₁' then t₂ else t₃ }>
  | ifTrue (t₂ t₃ : Tm) :
      <{ if true then t₂ else t₃ }> ⟶ t₂
  | ifFalse (t₂ t₃ : Tm) :
      <{ if false then t₂ else t₃ }> ⟶ t₃

  -- 나중에 `products` 연습문제를 풀 때 규칙을 더 추가하자.
end

scoped notation:40 t:41 " ⟶ " t':41 => Step t t'
scoped notation:40 t:41 " ⟶* " t':41 => Multi Step t t'

-- 쌍에 대해 추가한 생성자들을 이 목록에 넣자.
attribute [StlcSubEval] Step.appAbs Step.app₁ Step.app₂
    Step.ifStep Step.ifTrue Step.ifFalse

/-!
### 부분타입

이제 부분타입 관계를 정의하고 증명에 필요한 주요 성질들을 살펴보자.

부분타입의 정의는 앞서 예제를 통해 설명한 그대로다.
-/

section
set_option hygiene false in
local notation:40 τ:41 " <: " τ':41 => Subtype τ τ'

inductive Subtype : Ty → Ty → Prop where
  | refl {τ : Ty} :
      τ <: τ
  | trans {σ υ τ: Ty}
      (h₁ : σ <: υ)
      (h₂ : υ <: τ) :
      σ <: τ
  | top {σ : Ty} :
      σ <: <{ ⊤ }>
  | arrow { σ₁ σ₂ τ₁ τ₂ : Ty}
      (h₁ : τ₁ <: σ₁)
      (h₂ : σ₂ <: τ₂) :
      <{ σ₁ → σ₂ }> <: <{ τ₁ → τ₂ }>

-- `products` 연습문제를 풀 때 규칙을 더 추가하자.
end

scoped notation:40 τ:41 " <: " τ':41 => Subtype τ τ'

attribute [StlcSubTyping] Subtype.refl Subtype.trans Subtype.top
    Subtype.arrow

/-!
기본 타입(`Ty.bool`과 `Ty.base n`)에는 특별한 규칙이 필요 없다. `refl`에 따라 자기 자신의
부분타입이고 `top`에 따라 `⊤`의 부분타입인데, 이것으로 충분하다.
-/

namespace Examples

/-!
위에서 쓴 `StlcSubTyping` 속성은 자동 탐색에 쓸 규칙을 모은다. `solve_by_elim using StlcSubTyping`은
이 규칙들을 조합한 증명을 찾는다.
-/

example : <{ C → Bool }> <: <{ C → ⊤ }> := by
  solve_by_elim using StlcSubTyping

/-!
`Subtype` 규칙은 구문만으로 적용할 규칙이 정해지지 않는다. 예를 들어 목표가 `⊤ <: ⊤`이면 `top`,
`refl`, `trans`를 모두 적용할 수 있다. 따라서 여기서는 `apply_rules` 대신 `solve_by_elim`을
사용한다. 둘의 차이는 되추적(backtracking)이다. `solve_by_elim`은 막다른 선택을 버리고 다른 규칙을
시도하지만 `apply_rules`는 한 번 적용한 규칙을 되돌리지 않는다. 위 예제에
`apply_rules using StlcSubTyping`을 쓰면 반복 한도에 이를 때까지 `trans`만 적용하고 목표를 풀지 못한
채 끝난다.
-/

/-!
#### 연습문제: 별 2개, 표준, 선택 (subtyping_judgements)

적어도 파일의 이 지점까지는 `products` 연습문제에 따라 언어에 곱 타입을 추가한 뒤 이 문제를 풀자.
그때까지는 `sorry`를 그대로 둔다.

MoreStlc 장의 선택 절 ‘레코드 인코딩’에서는 레코드를 쌍으로 표현하는 방법을 다뤘다. 이 인코딩으로
다음 레코드 타입에 해당하는 쌍 타입들을 정의하자.

    Person   := { name : String }
    Student  := { name : String ; gpa : Float }
    Employee := { name : String ; ssn : Integer }
-/

def person : Ty := sorry
def student : Ty := sorry
def employee : Ty := sorry

/-!
이제 부분타입 관계의 정의를 사용해 다음을 증명하자.
-/

example : student <: person := by
  sorry

example : employee <: person := by
  sorry

/-!
다음 성질은 대부분 Lean으로 쉽게 증명할 수 있다. 연습의 효과를 충분히 얻으려면 종이 위에서도 증명할
수 있는지 확인하자.
-/

/-!
#### 연습문제: 별 1개, 표준, 선택 (subtyping_example_1)
-/

example : <{ ⊤ → student }> <:  <{ (C → C) → person }> := by
  sorry

/-!
#### 연습문제: 별 1개, 표준, 선택 (subtyping_example_2)
-/

example : <{ ⊤ → person }> <: <{ person → ⊤ }> := by
  sorry

end Examples

/-!
### 타입 부여

타입 부여 관계에서 달라진 것은 포섭 규칙 `sub`가 추가된 것뿐이다.
-/

abbrev Context := PartialMap String Ty

inductive HasType : Context → Tm → Ty → Prop where
  -- 순수 STLC
  | var (Γ : Context) (x : String) (τ₁ : Ty) (h : Γ[x] = some τ₁) :
      <{ Γ ⊢ ~(Tm.var x) ⦂ τ₁ }>
  | abs (Γ : Context) (x : String) (τ₁ τ₂ : Ty) (t₁ : Tm)
      (h : <{ x ↦ τ₂ ; Γ ⊢ t₁ ⦂ τ₁ }>) :
      <{ Γ ⊢ λ x : τ₂ . t₁ ⦂ τ₂ → τ₁ }>
  | app (Γ : Context) (τ₁ τ₂ : Ty) (t₁ t₂ : Tm)
      (h₁ : <{ Γ ⊢ t₁ ⦂ τ₂ → τ₁ }>) (h₂ : <{ Γ ⊢ t₂ ⦂ τ₂ }>) :
      <{ Γ ⊢ t₁ t₂ ⦂ τ₁ }>
  -- 불리언
  | tru (Γ : Context) :
      <{ Γ ⊢ true ⦂ Bool }>
  | fls (Γ : Context) :
      <{ Γ ⊢ false ⦂ Bool }>
  | ite (Γ : Context) (t₁ t₂ t₃ : Tm) (τ : Ty)
      (h₁ : <{ Γ ⊢ t₁ ⦂ Bool }>) (h₂ : <{ Γ ⊢ t₂ ⦂ τ }>)
      (h₃ : <{ Γ ⊢ t₃ ⦂ τ }>) :
      <{ Γ ⊢ if t₁ then t₂ else t₃ ⦂ τ }>
  -- 단위 타입
  | unit (Γ : Context) :
      <{ Γ ⊢ unit ⦂ Unit }>
  -- 포섭
  | sub (Γ : Context) (t₁ : Tm) (τ₁ τ₂ : Ty)
      (ht : <{ Γ ⊢ t₁ ⦂ τ₁ }>)
      (hs : τ₁ <: τ₂) :
      <{ Γ ⊢ t₁ ⦂ τ₂ }>

  -- 나중에 `products` 연습문제를 풀 때 규칙을 더 추가하자.

-- 여기에도 새로 정의한 생성자를 추가해야 한다.
attribute [StlcSubTyping] HasType.var HasType.abs HasType.app
    HasType.ite HasType.tru HasType.fls HasType.unit

/-!
다음 선언은 이 표기를 어떻게 출력할지만 정한다. 건너뛰어도 된다.
-/

open Lean PrettyPrinter in
@[app_unexpander HasType]
def HasType.unexpand : Unexpander := StlcCommon.Delab.unexpandHasType

/-!
`StlcSubTyping`에 등록하는 생성자에서는 의도적으로 `HasType.sub`를 제외한다. 앞의 `Subtype`
규칙들처럼 `HasType.sub`도 항 `t₁`의 모양과 상관없이 적용할 수 있고 중간 타입 `τ₁`을 새로 찾아야
한다. 이 규칙을 목록에 넣으면 `apply_rules`가 반복 한도에 이를 때까지 같은 규칙만 거듭 적용하게
된다. `apply_rules using StlcSubTyping`은 포섭 규칙을 쓰지 않고 유도를 찾는다. 유도에 그 규칙이
필요하면 직접 적용하자.
-/

namespace Examples

/-!
언어에 곱 타입을 추가한 뒤 다음 문제를 풀자. 각 비형식적 타입 판단을 Lean의 형식 명제로 옮겨
증명하자.
-/

/-!
#### 연습문제: 별 1개, 표준, 선택 (typing_example_0)

    ∅ ⊢ ((λZ:A. Z), (λZ:B. Z)) ⦂ (A→A × B→B)
-/

/-!
#### 연습문제: 별 2개, 표준, 선택 (typing_example_1)

    ∅ ⊢ (λX:(⊤ × B→B). snd X) ((λZ:A. Z), (λZ:B. Z)) ⦂ B→B
-/

/-!
#### 연습문제: 별 2개, 표준, 선택 (typing_example_2)

    ∅ ⊢ (λZ:(C→C)→(⊤ × B→B). snd (Z (λX:C. X))) (λZ:C→C. ((λZ:A. Z), (λZ:B. Z))) ⦂ B→B
-/

end Examples

/-!
## 성질

확인할 기본 성질은 언제나처럼 진행성과 보존성이다. STLC에 참조를 추가할 때(References 장)와 달리
부분타입을 고려하기 위해 두 성질의 명제까지 바꿀 필요는 없다. 다만 증명은 조금 더 복잡해진다.
-/

/-!
### 부분타입에 대한 역전 보조정리

타입 부여 관계의 성질을 다루기 전에 부분타입 관계의 중요한 구조적 성질 두 가지를 증명하자.

  - `Bool`의 유일한 부분타입은 `Bool`이다.
  - 함수 타입의 모든 부분타입은 그 자체가 함수 타입이다.

이들을 역전 보조정리라고 하는 까닭은 증명에서 `CustomTactics`의 `inversion` 전술이나 Lean에 내장된
`cases`와 비슷한 역할을 하기 때문이다. 어떤 부분타입 판단 `σ <: τ`의 유도가 존재하고 `σ` 또는 `τ`의
모양에 제약이 있다면, 역전 보조정리는 가능한 유도의 형태를 따져 `σ`와 `τ`의 구조나 각 부분 사이의
부분타입 관계에 관한 정보를 더 얻어 준다.

여기서는 `cases`를 한 번 쓰는 것만으로 부족하다. `trans`의 경우에 알 수 없는 중간 타입이 남으므로
유도에 귀납법을 적용해야 한다. 그런데 `induction h`는 `h`의 타입에 나오는 인덱스가 변수여야 하므로
`h : τ <: <{ Bool }>`에는 바로 쓸 수 없다. 먼저 `generalize heq : Ty.bool = υ at h`처럼 모양이
정해진 타입에 이름을 붙이자. `sub_inversion_arrow`에서는 귀납 가설이 모든 `τ₁`, `τ₂`에 대해
성립하도록 `induction h generalizing τ₁ τ₂`를 쓴다.
-/

/-!
#### 연습문제: 별 2개, 표준, 선택 (sub_inversion_bool)
-/

theorem sub_inversion_bool (τ : Ty)
    (h : τ <: <{ Bool }>) : τ = Ty.bool := by
  sorry

/-!
#### 연습문제: 별 3개, 표준 (sub_inversion_arrow)
-/

theorem sub_inversion_arrow {σ τ₁ τ₂ : Ty} (h : σ <: <{ τ₁ → τ₂ }>) :
    ∃ σ₁ σ₂, σ = <{ σ₁ → σ₂ }> ∧ τ₁ <: σ₁ ∧ σ₂ <: τ₂ := by
  sorry

/-!
다른 타입에 대해서도 역전 보조정리가 있다.

  - `Unit`의 유일한 부분타입은 `Unit`이다.
  - `Ty.base n`의 유일한 부분타입은 `Ty.base n`이다.
  - `⊤`의 유일한 상위타입은 `⊤`이다.
-/

/-!
#### 연습문제: 별 2개, 표준, 선택 (sub_inversion_unit)
-/

theorem sub_inversion_unit {τ : Ty}
    (h : τ <: <{ Unit }>) : τ = Ty.unit := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (sub_inversion_base)
-/

theorem sub_inversion_base {τ : Ty} {s : String}
    (h : τ <: Ty.base s) : τ = Ty.base s := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (sub_inversion_top)
-/

theorem sub_inversion_top {τ : Ty}
    (h : Ty.top <: τ) : τ = Ty.top := by
  sorry

/-!
`products` 연습문제를 풀 때 곱에 대한 역전 보조정리를 여기에 추가하자.
-/

/-!
### 표준형

타입이 올바르고 아직 값이 아닌 항은 항상 한 단계 진행할 수 있다는 진행성 정리의 증명에는 작은 수정
하나가 필요하다. 적용 `t₁ t₂`에서 `t₁`과 `t₂`가 모두 값이라면 `appAbs` 축약 규칙을 적용하기 위해
`t₁`이 람다 추상 형태임을 알아야 한다. 보통의 STLC에서는 자명하다. `t₁`의 타입은 `τ₁₁→τ₁₂`이고 값에
함수 타입을 부여하는 유일한 규칙은 `abs`다. 이 규칙의 결론을 보면 `t₁`은 추상일 수밖에 없다.

부분타입을 갖춘 STLC에서는 값이 함수 타입임을 보이는 다른 규칙, 곧 포섭이 있어서 같은 논증을 곧바로
쓸 수 없다. 그래도 큰 차이는 없다. `Γ ⊢ t₁ ⦂ τ₁₁→τ₁₂`를 유도한 마지막 규칙이 포섭이라면 같은 `t₁`에
관한 하위 유도가 있다. 귀납적으로 이 유도를 거슬러 올라가면 결국 `abs`에 도달한다.

이 논증을 다음 보조정리로 묶는다. 함수 타입의 값이 어떤 표준형을 취할 수 있는지를 말해 주는 정리다.
-/

/-!
#### 연습문제: 별 3개, 표준, 선택 (canonical_forms_of_arrow_types)
-/

theorem canonical_forms_of_arrow_types {Γ : Context} {t : Tm}
    {τ₁ τ₂ : Ty} (ht : <{ Γ ⊢ t ⦂ τ₁ → τ₂ }>) (hv : t.IsValue) :
    ∃ x σ₁ t₂, t = <{λ x : σ₁ . t₂}> := by
  sorry

/-!
마찬가지로 `Bool` 타입의 표준형은 상수 `true`와 `false`다.
-/

theorem canonical_forms_of_bool {Γ : Context} {t : Tm}
    (ht : <{ Γ ⊢ t ⦂ Bool }>) (hv : t.IsValue) :
    t = <{ true }> ∨ t = <{ false }> := by
  generalize heq : Ty.bool = τ at ht
  induction ht with (subst_vars; first | trivial | try lia)
  | sub Γ t₁ τ₁ τ₂ ht hs ih =>
    apply sub_inversion_bool at hs; subst_vars
    apply ih hv
    rfl

/-!
`products` 연습문제를 풀 때 곱의 표준형 보조정리를 여기에 추가하자.
-/

/-!
### 진행성

이제 몇 군데에서 표준형 보조정리를 사용하는 것만 빼면 순수 STLC와 같은 방식으로 진행성을 증명할 수
있다.

**정리**(진행성). 임의의 항 `t`와 타입 `τ`에 대해 `∅ ⊢ t ⦂ τ`이면 `t`는 값이거나 어떤 항 `t'`에 대해
`t ⟶ t'`이다.

**증명.** `∅ ⊢ t ⦂ τ`인 `t`와 `τ`가 주어졌다고 하자. 타입 부여 유도에 귀납법을 적용한다.

추상과 `unit`, `true`, `false`는 이미 값이므로 `abs`, `unit`, `tru`, `fls`인 경우는 바로 성립한다.
빈 문맥에서는 변수에 타입을 부여할 수 없어 `var`인 경우도 없다. 나머지 경우를 살펴보자.

  - 마지막 규칙이 `app`이면 항 `t₁`, `t₂`와 타입 `τ₁`, `τ₂`가 존재해 `t = t₁ t₂`, `τ = τ₂`,
    `∅ ⊢ t₁ ⦂ τ₁ → τ₂`, `∅ ⊢ t₂ ⦂ τ₁`이 성립한다. 귀납 가설에 따라 `t₁`과 `t₂`는 각각 값이거나 한
    단계 진행할 수 있다. 세 경우로 나뉜다.
    - 첫째, 어떤 항 `t₁'`에 대해 `t₁ ⟶ t₁'`라고 하자. 그러면 `app₁`에 의해 `t₁ t₂ ⟶ t₁' t₂`이다.
    - 둘째, `t₁`이 값이고 어떤 항 `t₂'`에 대해 `t₂ ⟶ t₂'`라고 하자. `t₁`이 값이므로 `app₂`에 의해
      `t₁ t₂ ⟶ t₁ t₂'`이다.
    - 셋째, `t₁`과 `t₂`가 모두 값이라고 하자. 함수 타입의 표준형 보조정리에 따라 어떤 `x`, `σ₁`,
      `s₂`가 있어 `t₁`은 `λ x : σ₁ . s₂` 형태다. `t₂`가 값이므로 `appAbs`에 의해
      `(λ x : σ₁ . s₂) t₂ ⟶ [x := t₂] s₂`이다.
  - 마지막 규칙이 `ite`이면 어떤 항 `t₁`, `t₂`, `t₃`에 대해 `t = if t₁ then t₂ else t₃`이고
    `∅ ⊢ t₁ ⦂ Bool`, `∅ ⊢ t₂ ⦂ τ`, `∅ ⊢ t₃ ⦂ τ`이다. 귀납 가설에 따라 `t₁`은 값이거나 한 단계 진행할
    수 있다.
    - `t₁`이 값이면 불리언의 표준형 보조정리에 따라 `t₁ = true` 또는 `t₁ = false`이다. 어느 쪽이든
      `ifTrue` 또는 `ifFalse` 규칙에 의해 `t`가 한 단계 진행한다.
    - `t₁`이 한 단계 진행할 수 있으면 `ifStep` 규칙에 따라 `t`도 진행할 수 있다.
  - 마지막 규칙이 `sub`이면 어떤 타입 `τ₂`에 대해 `τ₁ <: τ₂`이고 `∅ ⊢ t₁ ⦂ τ₁`이다. 증명할 결론은
    타입 부여 하위 유도의 귀납 가설과 정확히 일치한다.

형식적으로 적으면 다음과 같다.
-/

theorem progress (t : Tm) (τ : Ty) (h : <{ ∅ ⊢ t ⦂ τ }>) :
    t.IsValue ∨ ∃ t', t ⟶ t' := by
  generalize heq : (∅ : Context) = Γ at h
  induction h with (subst_vars; first
    | contradiction
    -- `t`가 값임이 자명한 경우를 해결한다.
    | try (left; constructor; done)
  )
  | app Γ τ₁ τ₂ t₁ t₂ h₁ h₂ ih₁ ih₂ =>
      right; cases ih₁ (by rfl) with
      -- t₁이 값인 경우
      | inl ht₁ =>
        cases ih₂ (by rfl) with
        -- t₂가 값인 경우
        | inl ht₂ =>
          apply canonical_forms_of_arrow_types at h₁
          let ⟨x, σ, v, hv⟩ := h₁ ht₁
          exists <{ [x := t₂] v }>; simp [hv]
          apply_rules using StlcSubEval
        -- t₂가 값이 아닌 경우
        | inr ht₂ =>
          obtain ⟨t₂', ht₂⟩ := ht₂
          exists <{t₁ t₂'}>; apply_rules using StlcSubEval
      -- t₁이 값이 아닌 경우
      | inr ht₁ =>
        obtain ⟨t₁', ht₁⟩ := ht₁
        exists <{t₁' t₂}>; apply_rules using StlcSubEval
  | ite Γ t₁ t₂ t₃ τ h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
    right; cases ih₁ (by rfl) with
    -- t₁이 값인 경우
    | inl ht₁ =>
      apply canonical_forms_of_bool at h₁
      obtain h₁ | h₁ := h₁ ht₁ <;> subst_vars
      · exists t₂; apply_rules using StlcSubEval
      · exists t₃; apply_rules using StlcSubEval
    -- t₁이 값이 아닌 경우
    | inr ht₁ =>
      obtain ⟨t₁', ht₁⟩ := ht₁
      exists <{if t₁' then t₂ else t₃}>; apply_rules using StlcSubEval
  | sub Γ t₁ τ₁ τ₂ ht hs ih => apply ih; rfl
-- `products` 연습문제를 풀 때 곱에 대한 경우를 여기에 추가하자.

/-!
### 타입 부여에 대한 역전 보조정리

부분타입이 있으면 보존성 정리의 증명도 조금 복잡해진다. 앞에서 본 부분타입의 역전 보조정리와 이유가
같다. 순수 STLC에서는 정의로부터, 형식적으로는 `inversion` 전술만으로 타입 부여 관계의 여러 성질을
곧바로 얻었다. 이제는 같은 `HasType` 판단을 여러 방법으로 유도할 수 있어 이 성질들을 별도로 증명해야
한다.

다음 역전 보조정리는 추상에 대한 타입 판단 `Γ ⊢ λ x : σ₁ . t₂ ⦂ τ`의 유도가 있으면 그 본문 `t₂`에
타입을 부여하는 하위 유도도 존재한다고 말한다.

**보조정리.** `Γ ⊢ λ x : σ₁ . t₂ ⦂ τ`이면 `x ↦ σ₁ ; Γ ⊢ t₂ ⦂ σ₂`와 `σ₁ → σ₂ <: τ`를 만족하는 타입
`σ₂`가 존재한다.

이 보조정리는 “`τ` 자체가 함수 타입이다”라고 말하지 않는다. 그럴듯하지만 거짓이다. 왜 그런지 생각해
보자.

**증명.** 조건에 맞는 `Γ`, `x`, `σ₁`, `t₂`, `τ`가 주어졌다고 하자. `Γ ⊢ λ x : σ₁ . t₂ ⦂ τ`의 유도에
귀납법을 적용한다. 구문상 추상인 항에 `var`나 `app`로 타입을 부여할 수 없으므로 이 두 경우는
발생하지 않는다.

  - 마지막 규칙이 `abs`이면 어떤 `τ₁₂`가 있어서 `τ = σ₁ → τ₁₂`이고 `x ↦ σ₁; Γ ⊢ t₂ ⦂ τ₁₂`이다.
    `refl`에 의해 `σ₁ → τ₁₂ <: σ₁ → τ₁₂`이므로 `σ₂`로 `τ₁₂`를 택하면 된다.
  - 마지막 규칙이 `sub`이면 어떤 타입 `σ`에 대해 `σ <: τ`이고 `Γ ⊢ λx : σ₁. t₂ ⦂ σ`이다. 타입 부여
    하위 유도의 귀납 가설에 따라 `σ₁ → σ₂ <: σ`와 `x↦σ₁; Γ ⊢ t₂ ⦂ σ₂`를 만족하는 `σ₂`가 있다.
    `trans`에 의해 `σ₁ → σ₂ <: τ`이므로 이 `σ₂`를 택하면 된다.

형식적으로 적으면 다음과 같다.
-/

theorem typing_inversion_abs {Γ : Context} {x : String} {σ₁ : Ty}
  {t₂ : Tm} {τ : Ty}
  (h : <{ Γ ⊢ λ x : σ₁ . t₂ ⦂ τ }>) :
    ∃ σ₂, <{ σ₁ → σ₂ }> <: τ ∧ <{ x ↦ σ₁ ; Γ ⊢ t₂ ⦂ σ₂ }> := by
  generalize heq : <{ λ x : σ₁ . t₂ }> = t at h
  induction h with (subst_vars; try contradiction)
  | abs Γ x τ₁ τ₂ t₁ h i =>
      inversion heq; exists τ₁; solve_by_elim using StlcSubTyping
  | sub Γ t₁ τ₁ τ₂ ht hs ih =>
      obtain ⟨σ₂, hs', ht'⟩ := ih (by rfl)
      exists σ₂; solve_by_elim using StlcSubTyping

/-!
#### 연습문제: 별 3개, 표준, 선택 (typing_inversion_var)
-/

theorem typing_inversion_var {Γ : Context} {x : String} {τ : Ty}
  (h : <{ Γ ⊢ ~(.var x) ⦂ τ }>) :
  ∃ σ, Γ[x] = some σ ∧ σ <: τ := by
  sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (typing_inversion_app)
-/

theorem typing_inversion_app {Γ : Context} {t₁ t₂ : Tm} {τ₂ : Ty}
  (h : <{ Γ ⊢ t₁ t₂ ⦂ τ₂ }>) :
  ∃ τ₁, <{ Γ ⊢ t₁ ⦂ τ₁ → τ₂ }> ∧ <{ Γ ⊢ t₂ ⦂ τ₁ }> := by
  sorry

theorem typing_inversion_unit (Γ : Context) (τ : Ty)
  (h : <{ Γ ⊢ unit ⦂ τ }>) :
  <{ Unit }> <: τ := by
  generalize heq : Tm.unit = t at h
  induction h with (subst_vars; try contradiction)
  | unit => inversion heq; solve_by_elim using StlcSubTyping
  | sub Γ t₁ τ₁ τ₂ ht hs ih =>
      specialize ih (by rfl)
      solve_by_elim using StlcSubTyping

/-!
`products` 연습문제를 풀 때 곱에 관한 보조정리를 여기에 추가하자.

타입 부여의 역전 보조정리와 함수 타입 사이의 부분타입에 관한 역전 보조정리를 합치면 뒤에서 필요한
성질을 정확하게 표현하는 하나의 보조정리를 얻는다.
-/

theorem abs_arrow {x : String} {t₂ : Tm} {σ₁ τ₁ τ₂ : Ty}
  (h : <{ ∅ ⊢ λ x : σ₁ . t₂ ⦂ τ₁ → τ₂ }> ) :
  τ₁ <: σ₁ ∧ <{ x ↦ σ₁ ; ∅ ⊢ t₂ ⦂ τ₂ }> := by
    obtain ⟨σ₂, hs, ht⟩ := typing_inversion_abs h; clear h
    obtain ⟨_, _, heq, hs₁, hs₂⟩ := sub_inversion_arrow hs; clear hs
    inversion heq; constructor
    · solve_by_elim using StlcSubTyping
    · apply HasType.sub <;> solve_by_elim using StlcSubTyping

/-!
### 약화

약화 보조정리의 증명은 순수 STLC에서와 같다. 단, `sub`인 경우에는 `sub` 규칙을 직접 사용해야 한다.
-/

theorem weakening {Γ Γ' : Context} {t : Tm} {τ: Ty}
    (hi : Γ ⊆ Γ')
    (ht : <{ Γ ⊢ t ⦂ τ }>) :
     <{ Γ' ⊢ t ⦂ τ }> := by
  induction ht generalizing Γ' with
    (try apply_rules [PartialMap.update_subset] using StlcSubTyping)
  | sub Γ t₁ τ₁ τ₂ ht hs ih =>
    apply HasType.sub <;> solve_by_elim using StlcSubTyping

theorem weakening_empty {Γ : Context} {t : Tm} {τ: Ty}
    (ht :<{ ∅ ⊢ t ⦂ τ }>) :
    <{ Γ ⊢ t ⦂ τ }> := by
  apply weakening (Γ := ∅)
  · intros x b contra
    contradiction
  · assumption

/-!
### 치환

부분타입이 있으면 항 자체보다 타입 부여 유도에 귀납법을 적용하는 편이 대체로 쉽다. 치환 보조정리는
순수 STLC와 비슷하게 증명하되 이번에는 타입 부여 유도에 대해 귀납한다(StlcProp의
`substitution_preserves_typing_from_typing_ind` 연습문제 참고).
-/

theorem substitution_preserves_typing {Γ : Context} {x : String}
    {τ₁ : Ty} {t v : Tm} {τ : Ty}
    (ht : <{ x ↦ τ₁ ; Γ ⊢ t ⦂ τ }>)
    (hv : <{ ∅ ⊢ v ⦂ τ₁ }>) :
    <{ Γ ⊢ [x := v] t ⦂ τ }> := by
  generalize heq : x →ₚ τ₁ ; Γ = Γ' at ht
  induction ht generalizing x Γ with (
    subst_vars; try rw [subst];
    try (apply_rules using StlcSubTyping; done))
  | var Γ y σ h =>
      by_cases h₁ : x = y
      · subst h₁; simp at h; subst h;
        apply weakening_empty at hv
        simp; assumption
      · rw [PartialMap.update_neq] at h <;> simp_all
        apply_rules using StlcSubTyping
  | abs _ y _ _ _ h ih =>
      by_cases h₁ : x = y
      · simp_all [PartialMap.update_shadow]
        apply_rules using StlcSubTyping
      · simp_all; constructor; apply ih
        rw [PartialMap.update_permute]; lia
  | sub Γ t₁ τ₁ τ₂ ht hs ih =>
      apply HasType.sub <;> solve_by_elim using StlcSubTyping

/-!
### 보존성

보존성도 앞선 장과 거의 같은 방식으로 증명한다. 적절한 곳에서 치환 보조정리를 사용하고, 앞의 역전
보조정리로 타입 부여 가설에서 항의 구조에 대한 정보를 얻는다.

**정리**(보존성). 항 `t`, `t'`와 타입 `τ`에 대해 `∅ ⊢ t ⦂ τ`이고 `t ⟶ t'`이면 `∅ ⊢ t' ⦂ τ`이다.

**증명.** `∅ ⊢ t ⦂ τ`인 `t`와 `τ`가 주어졌다고 하자. 이 타입 부여 유도의 구조에 귀납법을 적용한다.
추상과 상수는 한 단계 진행하지 않으므로 `abs`, `unit`, `tru`, `fls`인 경우는 발생하지 않는다. 문맥이
비어 있으므로 `var`인 경우도 없다.

    마지막 규칙이 `app`이면 항 `t₁`, `t₂`와 타입 `τ₁`, `τ₂`가 존재하여 `t = t₁ t₂`, `τ = τ₂`,
    `∅ ⊢ t₁ ⦂ τ₁ → τ₂`, `∅ ⊢ t₂ ⦂ τ₁`이다.

    한 단계 진행 관계의 정의에 따라 `t₁ t₂`가 진행하는 방법은 세 가지다. `app₁`와 `app₂`인 경우는
    타입 부여 하위 유도의 귀납 가설과 `app` 한 번으로 해결한다.

    이번에는 `t₁ t₂`가 `appAbs`로 진행한다고 하자. 어떤 타입 `σ`와 항 `t₁₂`에 대해
    `t₁ = λ x:σ . t₁₂`이며 `t' = [x:=t₂] t₁₂`이다.

    `abs_arrow`에 의해 `τ₁ <: σ`이고 `x ↦ σ ; ∅ ⊢ t₁₂ ⦂ τ₂`이다. `sub`에 의해 인자 `t₂`의 타입을
    `σ`로도 볼 수 있다. 이제 치환 보조정리 `substitution_preserves_typing`을 적용하면 원하는
    `∅ ⊢ [x:=t₂] t₁₂ ⦂ τ₂`를 얻는다.

  - 마지막 규칙이 `ite`이면 항 `t₁`, `t₂`, `t₃`가 존재하여 `t = if t₁ then t₂ else t₃`이고
    `∅ ⊢ t₁ ⦂ Bool`, `∅ ⊢ t₂ ⦂ τ`, `∅ ⊢ t₃ ⦂ τ`이다. 귀납 가설에 따라 `t₁`이 `t₁'`로 진행하면
    `∅ ⊢ t₁' ⦂ Bool`이다. `t ⟶ t'` 유도에 쓴 규칙에 따라 세 경우를 살펴본다.
    - `ifStep` 규칙으로 `t ⟶ t'`이면 `t' = if t₁' then t₂ else t₃`이고 `t₁ ⟶ t₁'`이다. 귀납 가설에
      따라 `∅ ⊢ t₁' ⦂ Bool`이므로 `ite`에 의해 `∅ ⊢ t' ⦂ τ`이다.
    - `ifTrue` 또는 `ifFalse`로 `t ⟶ t'`이면 `t' = t₂`이거나 `t' = t₃`이다. 두 경우 모두 가설로부터
      `∅ ⊢ t' ⦂ τ`를 얻는다.
  - 마지막 규칙이 `sub`이면 어떤 타입 `σ`에 대해 `σ <: τ`이고 `∅ ⊢ t ⦂ σ`이다. 타입 부여 하위 유도의
    귀납 가설에 `sub`를 적용하면 된다.

아래 Lean 증명에서 `apply_rules`와 `solve_by_elim`에 맡긴 목표가 이 논증의 쉬운 경우들이다. 별도의
논증이 필요한 것은 `appAbs`인 경우뿐이다.
-/

theorem preservation {t t' : Tm} {τ : Ty}
  (ht : <{ ∅ ⊢ t ⦂ τ }>)
  (hs : t ⟶ t') :
  <{ ∅ ⊢ t' ⦂ τ }> := by
  generalize heq : (∅ : Context) = Γ at ht
  induction ht generalizing t' with (subst_vars; first
    -- `t`가 한 단계 진행하지 않는 경우의 목표를 해결한다.
    | inversion hs <;> constructor <;> simp_all; done
    | try (inversion hs; apply_rules using StlcSubTyping; done))
  | app Γ τ₁' τ₂' t₁' t₂ h₁ h₂ ih₁ ih₂ =>
    inversion hs with (try (constructor <;> apply_rules; done))
    | appAbs _ τ₂ t₁ h =>
        obtain ⟨h₁, h₂⟩ := abs_arrow h₁
        apply substitution_preserves_typing (τ₁:=τ₂)
        · assumption
        · apply HasType.sub <;> apply_rules using StlcSubTyping
  | ite Γ t₁ t₂ t₃ τ h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
    inversion hs with
      (try (constructor <;> solve_by_elim using StlcSubEval))
  | sub Γ t₁ τ₁ τ₂ ht hs ih =>
      apply HasType.sub <;> solve_by_elim using StlcSubTyping

/-!
### 곱과 최상위 타입으로 표현하는 레코드

지금까지 STLC에 부분타입을 추가하며 간결성을 위해 레코드 타입은 생략했다. 레코드를 본격적으로
다루려면 두 방법 중 하나를 택할 수 있다.

첫째, 레코드를 핵심 언어의 일부로 보고 별도의 구문과 타입 부여 규칙, 부분타입 규칙을 작성할 수 있다.
RecordSub 장에서 이 확장을 다룬다.

둘째, 레코드를 파서가 풀어 쓰는 파생 형식으로 취급하면 새 규칙이 필요하지 않다. 인코딩을 통해 곱
타입과 `Unit` 타입의 기존 규칙으로 합리적인 레코드 부분타입 관계가 유도되는지 확인하면 된다. 앞의
튜플 인코딩에서 기저 사례로 쓴 `Unit`과 레코드 인코딩에서 관심 없는 자리를 채운 `Unit`을 `⊤`로
바꾸기만 하면 된다. 예를 들면 다음과 같다.

    {a:Nat, b:Nat}  ⟹  {Nat,Nat}      i.e., (Nat,(Nat,⊤))
    {c:Nat, a:Nat}  ⟹  {Nat,⊤,Nat}    i.e., (Nat,(⊤,(Nat,⊤)))

레코드 값의 인코딩은 바뀌지 않는다. 이 인코딩에서 앞의 부분타입 규칙들이 성립하는지 직접 확인해 보면
어렵지 않으면서 좋은 연습이 된다.
-/

/-!
### 연습문제

#### 연습문제: 별 2개, 표준 (variations)

각 항목은 Unit과 부분타입을 갖춘 STLC의 정의를 바꾸는 한 가지 방법이다. 변경은 누적하지 않고 매번
원래 언어에서 시작한다. 각 경우에 진행성과 보존성 중 어느 것이 깨지는지(하나, 둘 모두 또는 둘 다
아님) 적자. 성질이 깨진다면 반례를 제시하자.

    다음 타입 부여 규칙을 추가한다고 하자.

        Γ ⊢ t ⦂ σ₁→σ₂
           σ₁ <: τ₁
           τ₁ <: σ₁
           σ₂ <: τ₂
        -------------  (funny₁)
        Γ ⊢ t ⦂ τ₁→τ₂

    다음 축약 규칙을 추가한다고 하자.

        ----------------  (funny₂)
        unit ⟶ (λX:⊤. X)

    다음 부분타입 규칙을 추가한다고 하자.

        -----------  (funny₃)
        Unit <: ⊤→⊤

    다음 부분타입 규칙을 추가한다고 하자.

        -----------  (funny₄)
        ⊤→⊤ <: Unit

    다음 축약 규칙을 추가한다고 하자.

        -------------------  (funny₅)
        (unit t) ⟶ (t unit)

    같은 축약 규칙에 다음 타입 부여 규칙까지 함께 추가한다고 하자.

        -------------------  (funny₅)
        (unit t) ⟶ (t unit)

          --------------     (funny₆)
          ∅ ⊢ unit ⦂ ⊤→⊤

    함수 타입의 부분타입 규칙을 다음과 같이 변경한다고 하자.

           σ₁ <: τ₁
           σ₂ <: τ₂
        --------------  (arrow')
        σ₁→σ₂ <: τ₁→τ₂
-/

/-!
### 연습문제: 곱 추가하기

#### 연습문제: 별 5개, 표준 (products)

지금까지 정의한 체계에 쌍, 사영, 곱 타입을 추가하는 일은 비교적 간단하다. 위의 정의와 증명을 다음과
같이 수정해 확장하자.

    `Ty`와 `Tm` 정의에는 이미 쌍, 첫 번째·두 번째 사영, 곱 타입의 생성자가 들어 있다. `subst`
    정의에서 아직 `sorry`로 남아 있는 해당 경우들을 완성하자.

    MoreStlc 장을 참고해 값 관계, 연산 의미론, 타입 부여 관계의 정의를 알맞게 확장하자.

    부분타입 관계에 다음 규칙을 추가한다.

             σ₁ <: τ₁
             σ₂ <: τ₂
        ------------------  (prod)
        σ₁ × σ₂ <: τ₁ × τ₂

    진행성과 보존성의 증명 및 그 보조정리들을 확장해 새 구문을 다룬다. 새 보조정리도 두어 개
    필요하다. 새 생성자는 `StlcSubEval`과 `StlcSubTyping` 속성 목록에도 넣어야 한다.
-/

/-!
### 사고 실험 형식화하기

다음은 앞에서 비형식적으로 다룬 사고 실험을 바탕으로 한 형식적 연습문제다. 각 문제는 `p`가 참이거나
거짓이라는 뜻의 `tf p`로 적혀 있다. 어느 쪽인지 판단한 뒤 `left`나 `right`로 그쪽을 골라 증명하자.
Lean에서는 `Classical.em _`만으로도 판단 없이 모든 목표가 닫히지만, 이는 풀이로 볼 수 없다. 곱
타입이 나오는 명제도 있다. `products`를 풀기 전에는 `Subtype`에 곱 규칙이 없으므로 그런 문제는
`products`를 푼 뒤에 다루자.
-/

namespace FormalThoughtExercises
open Examples

abbrev tf p := p ∨ ¬p

/-!
#### 연습문제: 별 1개, 표준, 선택 (formal_subtype_instances_tf_1a)
-/

theorem formal_subtype_instances_tf_1a:
  tf (∀ σ τ υ δ, σ <: τ → υ <: δ → <{ τ → σ }> <: <{ τ → σ }>) := by
  sorry

/-!
#### 연습문제: 별 1개, 표준, 선택 (formal_subtype_instances_tf_1b)
-/

theorem formal_subtype_instances_tf_1b:
  tf (∀ σ τ υ δ, σ <: τ → υ <: δ → <{ ⊤ → υ }> <: <{ σ → ⊤ }>) := by
  sorry

/-!
#### 연습문제: 별 1개, 표준, 선택 (formal_subtype_instances_tf_1c)
-/

theorem formal_subtype_instances_tf_1c:
  tf (∀ σ τ υ δ, σ <: τ → υ <: δ →
         <{ (C → C)→(A × B) }> <: <{ (C → C)→(⊤ × B) }>) := by
  sorry

/-!
#### 연습문제: 별 1개, 표준, 선택 (formal_subtype_instances_tf_1d)
-/

theorem formal_subtype_instances_tf_1d:
  tf (∀ σ τ υ δ, σ <: τ → υ <: δ →
    <{ τ → (τ → υ) }> <: <{ σ → (σ → δ) }>) := by
  sorry

/-!
#### 연습문제: 별 1개, 표준, 선택 (formal_subtype_instances_tf_1e)
-/

theorem formal_subtype_instances_tf_1e:
  tf (∀ σ τ υ δ, σ <: τ → υ <: δ →
    <{ (τ → τ) → υ }> <: <{ (σ → σ)→ δ }>) := by
  sorry

/-!
#### 연습문제: 별 1개, 표준, 선택 (formal_subtype_instances_tf_1f)
-/

theorem formal_subtype_instances_tf_1f:
  tf (∀ σ τ υ δ, σ <: τ → υ <: δ →
    <{ ((τ → σ) → τ)→ υ }> <: <{ ((σ → τ)→ σ) → δ }>) := by
  sorry

/-!
#### 연습문제: 별 1개, 표준, 선택 (formal_subtype_instances_tf_1g)
-/

theorem formal_subtype_instances_tf_1g:
  tf (∀ σ τ υ δ, σ <: τ → υ <: δ → <{ σ × δ }> <: <{ τ × υ }>) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (formal_subtype_instances_tf_2a)
-/

theorem formal_subtype_instances_tf_2a:
  tf (∀ σ τ, σ <: τ →  <{ σ → σ }> <: <{ τ → τ }>) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (formal_subtype_instances_tf_2b)
-/

theorem formal_subtype_instances_tf_2b {A : Ty}:
  tf (∀ σ, σ <: <{ A → A }> → ∃ τ, σ = <{ τ → τ }> ∧ τ <: A) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (formal_subtype_instances_tf_2d)

힌트: 증명할 명제를 일반화해 따로 주장한 다음 부분타입 유도 대신 타입에 귀납법을 적용하자.
-/

theorem formal_subtype_instances_tf_2d:
  tf (∃ σ, σ <: <{ σ → σ }>) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (formal_subtype_instances_tf_2e)
-/

theorem formal_subtype_instances_tf_2e:
  tf (∃ σ, <{ σ → σ }> <: σ) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (formal_subtype_concepts_tfa)
-/

theorem formal_subtype_concepts_tfa: tf (∃ τ, ∀ σ, σ <: τ) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (formal_subtype_concepts_tfb)
-/

theorem formal_subtype_concepts_tfb: tf (∃ τ, ∀ σ, τ <: σ) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (formal_subtype_concepts_tfc)
-/

theorem formal_subtype_concepts_tfc:
  tf (∃ τ₁ τ₂, ∀ σ₁ σ₂, <{ σ₁ ×  σ₂ }> <: <{ τ₁ × τ₂ }>) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (formal_subtype_concepts_tfd)
-/

theorem formal_subtype_concepts_tfd:
  tf (∃ τ₁ τ₂, ∀ σ₁ σ₂, <{ τ₁ × τ₂ }> <: <{ σ₁ × σ₂ }>) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (formal_subtype_concepts_tfe)
-/

theorem formal_subtype_concepts_tfe:
  tf (∃ τ₁ τ₂, ∀ σ₁ σ₂, <{ σ₁ → σ₂ }> <: <{ τ₁→ τ₂ }>) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (formal_subtype_concepts_tff)
-/

theorem formal_subtype_concepts_tff :
  tf (∃ τ₁ τ₂, ∀ σ₁ σ₂, <{ τ₁ → τ₂ }> <: <{ σ₁ → σ₂ }>) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (formal_subtype_concepts_tfg)
-/

theorem formal_subtype_concepts_tfg:
  tf (∃ f : Nat → Ty,
         (∀ i j, i ≠ j → f i ≠ f j) ∧
         (∀ i, f (i + 1) <: f i)) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (formal_subtype_concepts_tfh)
-/

theorem formal_subtype_concepts_tfh:
  tf (∃ f : Nat → Ty, (∀ i j, i ≠ j → f i ≠ f j) ∧
    (∀ i, f i <: f (i + 1))) := by
  sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (formal_proper_subtypes)
-/

theorem formal_proper_subtypes:
  tf (∀ τ,
         ¬(τ = Ty.bool ∨ (∃ n, τ = Ty.base n) ∨ τ = Ty.unit) →
         ∃ σ, σ <: τ ∧ σ ≠ τ) := by
  sorry

end FormalThoughtExercises

end StlcSub
