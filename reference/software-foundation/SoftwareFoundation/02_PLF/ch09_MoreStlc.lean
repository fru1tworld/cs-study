-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본(원본 리비전 57ee1a8)의
-- import 경로를 이 프로젝트에 맞게 조정했다.
import SoftwareFoundation.«02_PLF».ch08_StlcProp
import SoftwareFoundation.«02_PLF».Support.LF.CustomTactics
import SoftwareFoundation.«02_PLF».Support.SFLCompat

/-!
# 단순 타입 람다 계산의 확장

## STLC에 기본 기능 추가하기

단순 타입 람다 계산은 이론적 성질을 살펴보기에 충분히 풍부한 구조를 갖췄지만, 프로그래밍 언어로
쓰기에는 기능이 빈약하다.

이 장에서는 실제 언어에서 익숙하게 쓰는 기능 가운데 타입 규칙을 비교적 간단하게 정의할 수 있는
것부터 추가한다.

### 수

StlcProp 장 끝의 `StlcArith` 연습문제에서 보았듯이, 자연수 타입과 상수, 기본 연산을 추가하려면
Types 장과 Stlc 장에서 다룬 내용을 결합하면 된다. 기계 정수나 부동소수점 수처럼 실제 언어에서 쓰는
수 타입도 비슷하게 추가할 수 있다. 다만 기본 연산의 동작을 명세할 때는 더 많은 세부 사항을 다뤄야
한다.

### let 바인딩

복잡한 식을 쓸 때 부분식에 이름을 붙이면 같은 식을 반복하지 않아도 되고 코드를 읽기도 쉽다. 대부분의
언어가 이를 지원한다. 예를 들어 OCaml에서 쓰는 `let x = t₁ in t₂`는 “식 `t₁`을 값으로
환원하고, `t₂`를 환원하는 동안 이름 `x`를 그 값에 바인딩한다”는 뜻을 나타낼 수 있다.

여기서 `let`은 OCaml처럼 *값에 의한 호출* 순서로 평가한다. 바인딩할 항을 값까지 환원한 다음에야
본문을 환원하기 시작한다. 타입 규칙 `let`도 비슷한 순서로 읽을 수 있다. 먼저 바인딩할 항의 타입을
구하고, 그 타입을 갖는 바인딩을 문맥에 추가한다. 이 문맥에서 구한 본문의 타입이 `let` 식 전체의
타입이다.

여기까지 읽었다면 긴 설명보다 새 기능을 정의하는 규칙을 직접 보는 편이 더 쉬울 것이다.

구문:

    t ::= ...
        | let x = t in t    (let-binding)

환원:

                  t₁ ⟶ t₁'
    ------------------------------------  (let₁)
    let x = t₁ in t₂ ⟶ let x = t₁' in t₂

               v₁.IsValue
    -------------------------------       (letValue)
    let x = v₁ in t₂ ⟶ [x := v₁] t₂

타입 규칙:

           Γ ⊢ t₁ ⦂ τ₁
      x ↦ τ₁ ; Γ ⊢ t₂ ⦂ τ₂
    -------------------------  (let)
    Γ ⊢ let x = t₁ in t₂ ⦂ τ₂

### 쌍

지금까지 살펴본 Lean 함수형 프로그래밍 예제에서는 두 값을 묶은 *쌍*을 자주 사용했다. 이런 쌍의
타입을 *곱 타입*이라고 한다.

쌍을 형식화하는 방법은 간단하다. 앞으로도 반복해서 쓸 정의 방식을 익히기 위해 각 부분을 살펴보자.

Lean에서는 *패턴 매칭*이나 사영 함수 `Prod.fst`, `Prod.snd`로 쌍의 각 성분을 꺼낼 수 있다. 사영은
보통 `p.1`, `p.2`로 쓴다. 여기서 정의하는 대상 언어에서는 사영 쪽을 택해 `fst`와 `snd`를 기본
연산으로 둔다. 예를 들어 두 수의 쌍을 받아 그 합과 차를 쌍으로 반환하는 함수는 다음처럼 쓴다.

    λX : Nat × Nat.
       let Sum = fst X + snd X in
       let Diff = fst X - snd X in
       (Sum, Diff)

단순 타입 람다 계산에 쌍을 도입하려면 새 항 형식 두 가지가 필요하다. `(t₁,t₂)`는 두 항을 쌍으로
묶고, 사영 `fst t`와 `snd t`는 각각 `t`의 첫째와 둘째 성분을 꺼낸다. 새 타입 생성자 `τ₁ × τ₂`는
`τ₁`과 `τ₂`의 *곱*이라고 한다.

아래 문법에는 항 `t`와 타입 `τ`에 추가한 형식이 들어 있다. *값*의 정의에서 달라진 부분은 메타변수
`v`의 문법으로 나타냈다. `v`는 항 `t`와 구별되는 별도의 구문 범주라기보다, 규칙을 직관적으로 읽도록
`IsValue`를 문법으로 표현한 것이다. 이 표기 관례는 아래에서 다시 살펴본다.

구문:

    t ::= ...
        | ( t , t )    (pair)
        | fst t        (first projection)
        | snd t        (second projection)
    v ::= ...
        | ( v , v )    (pair value)
    τ ::= ...
        | τ × τ        (product type)

쌍과 사영을 어떻게 환원할지 정하려면 몇 가지 규칙이 더 필요하다.

         t₁ ⟶ t₁'
    ------------------  (pair₁)
    (t₁,t₂) ⟶ (t₁',t₂)

         v₁.IsValue
         t₂ ⟶ t₂'
    ------------------  (pair₂)
    (v₁,t₂) ⟶ (v₁,t₂')

          t ⟶ t'
      --------------    (fst₁)
      fst t ⟶ fst t'

        v₁.IsValue
        v₂.IsValue
     ----------------   (fstPair)
     fst (v₁,v₂) ⟶ v₁

          t ⟶ t'
      --------------    (snd₁)
      snd t ⟶ snd t'

        v₁.IsValue
        v₂.IsValue
     ----------------   (sndPair)
     snd (v₁,v₂) ⟶ v₂

`fstPair`와 `sndPair` 규칙은 환원이 끝난 쌍에 사영을 적용하면 해당 성분이 나온다는 뜻이다. 합동 규칙
`fst₁`과 `snd₁`은 사영 대상이 아직 값이 아닐 때 그 항을 먼저 환원하도록 한다. 쌍 자체는 `pair₁`로
왼쪽 성분을 환원하고, 왼쪽이 값이 된 뒤에 `pair₂`로 오른쪽 성분을 환원한다. 규칙에서 메타변수 `v`와
`t`를 구별해 쓴 덕분에 평가 순서가 왼쪽에서 오른쪽으로 정해진다. 위의 값 정의에는 `(v₁,v₂)`도
값이라는 절을 추가했다. 쌍이 값이려면 두 성분이 모두 값이어야 하므로, 쌍을 함수의 인자로 넘기면 함수
본문을 실행하기 전에 두 성분의 환원이 끝난다.

값 `v`의 표기를 조금 더 살펴보자. 위에서는 `v`를 별도의 BNF 생성 규칙으로 적었지만, 추론 규칙에
등장하는 `v`는 `t.IsValue`가 성립하는 항 `t`를 가리킨다. 다른 교재나 논문에서는 이 관례에 따라 전제
`v.IsValue`를 생략하기도 한다. 여기서는 의미를 분명히 하려고 전제를 적는다. 예를 들어 `sndPair`의
결론인 `snd (v₁,v₂) ⟶ v₂`를 보자. `⟶`는 항 `t` 사이의 관계이므로 `v`를 별도의 구문 범주로 해석하면
이 결론을 이해하기 어렵다. 의미론을 처음 배우는 독자를 위해 `v`의 문법으로 값의 형태를 보여 주면서도
`v.IsValue`를 명시해 `v` 역시 항이라는 점을 드러냈다. 이렇게 하면 아래 Lean 형식화와 비형식적인
규칙을 대응시켜 읽기도 쉽다.

쌍과 사영의 타입 규칙은 간단하다.

         Γ ⊢ t₁ ⦂ τ₁
         Γ ⊢ t₂ ⦂ τ₂
    ----------------------  (pair)
    Γ ⊢ (t₁, t₂) ⦂ τ₁ × τ₂

       Γ ⊢ t ⦂ τ₁ × τ₂
       ---------------      (fst)
       Γ ⊢ fst t ⦂ τ₁

       Γ ⊢ t ⦂ τ₁ × τ₂
       ---------------      (snd)
       Γ ⊢ snd t ⦂ τ₂

`pair` 규칙에 따르면 `t₁`의 타입이 `τ₁`이고 `t₂`의 타입이 `τ₂`이면 `(t₁, t₂)`의 타입은 `τ₁ × τ₂`다.
반대로 `fst`와 `snd` 규칙은 `t`의 타입이 곱 타입 `τ₁ × τ₂`, 즉 `t`가 쌍으로 환원되는 경우 두 사영의
타입이 각각 `τ₁`, `τ₂`라고 말한다.

### 단위 타입

원소가 하나뿐인 `Unit`도 유용한 기본 타입이다.

`Unit`에는 소문자 `u`로 시작하는 항 상수 `unit` 하나만 값으로 들어 있다. 타입 규칙은 `unit`의 타입을
`Unit`으로 정한다. 값의 정의에도 `unit`을 추가한다. 타입이 `Unit`인 식을 끝까지 환원하면 얻을 수
있는 결과는 `unit`뿐이다.

구문:

    t ::= ...
        | unit    (unit)
    v ::= ...
        | unit    (unit value)
    τ ::= ...
        | Unit    (unit type)

타입 규칙:

    ---------------  (unit)
    Γ ⊢ unit ⦂ Unit

원소가 하나뿐인 타입을 굳이 정의하는 것이 이상해 보일 수도 있다. 그런 타입에서는 어떤 계산을 해도
결과가 뻔하지 않을까?

타당한 의문이다. STLC에서는 `Unit`의 비중이 크지 않다. 그래도 아래에서 쓰임새 두 가지를 살펴본다.
`Unit`이 특히 유용한 곳은 *부수 효과*가 있는 더 풍부한 언어다. 예를 들어 변수나 포인터가 가리키는
값을 바꾸는 대입문, 예외를 비롯해 실행 흐름을 다른 곳으로 옮기는 제어 구조가 있다. 이런 언어에서는
효과를 일으키려고 평가하는 식에도 형식적인 결과를 나타낼 타입이 있으면 편리하다.

*퀴즈*

타입이 `Unit`인 항은 `unit`뿐일까?

  - (A) 그렇다
  - (B) 아니다

정답은 ‘아니다’이다. 예를 들어 `(λX:Unit. X) unit`도 타입이 `Unit`인 *항*이다.

### 합 타입

많은 프로그램은 서로 다른 두 형태 가운데 하나를 취하는 값을 다룬다. 예를 들어 대학
데이터베이스에서는 학생을 *이름*이나 *학번*으로 식별할 수 있다. 검색 함수는 *조건에 맞는 값*이나
*오류 코드*를 반환할 수 있다.

이들은 모두 이항 *합 타입*의 예다. *분리합*이라고도 부르는 합 타입은 주어진 두 타입 중 하나에서
가져온 값들의 집합을 나타낸다. 예를 들어 다음과 같다.

    Nat + Bool

합 타입의 원소는 각 성분 타입의 원소에 *태그*를 붙여 만든다. 예를 들어 `n`의 타입이 `Nat`이면
`inl n`은 `Nat + Bool`의 원소이고, `b`의 타입이 `Bool`이면 `inr b`도 `Nat + Bool`의 원소다. `inl`과
`inr`이라는 이름은 두 태그를 다음과 같은 함수로 보는 데서 왔다.

    inl ⦂ Nat  → Nat + Bool
    inr ⦂ Bool → Nat + Bool

이 함수들은 `Nat`과 `Bool`의 원소를 각각 합 타입 `Nat + Bool`의 왼쪽과 오른쪽으로 ‘주입’한다. 다만
실제 형식화에서 `inl`, `inr`은 키워드다. `inl t`와 `inr t`는 함수 적용과 구별되는 기본 구문
형식이다.

일반적으로 타입 `τ₁ + τ₂`의 원소는 `τ₁`의 원소에 `inl`을 붙인 값과 `τ₂`의 원소에 `inr`을 붙인 값으로
이루어진다.

Lean으로 프로그래밍할 때 보았듯이 합 타입은 오류를 나타내는 데도 쓰인다.

    Div ⦂ Nat → Nat → (Nat + Unit)
    Div =
      λX:Nat. λY:Nat.
        if iszero Y then
          inr unit
        else
          inl ...

위의 `Nat + Unit`은 Lean의 `Option Nat`과 동형이다. 두 타입의 값을 서로 변환하고 원래 값으로
되돌리는 함수를 쉽게 작성할 수 있다.

합 타입의 원소를 *사용*하려면 `case` 구문으로 값을 분해한다. `case`는 Lean의 `match`를 아주 단순화한
형태다. 예를 들어 다음 프로시저는 `Nat + Bool` 값을 `Nat` 값으로 바꾼다.

    GetNat ⦂ Nat + Bool → Nat
    GetNat =
      λX:Nat + Bool.
        case X of
          inl N => N
        | inr B => if B then 1 else 0

이를 형식적으로 쓰면 다음과 같다.

구문:

    t ::= ...
        | inl τ t                              (tagging (left))
        | inr τ t                              (tagging (right))
        | case t of inl x => t | inr x => t    (case analysis)
    v ::= ...
        | inl τ v                              (tagged value (left))
        | inr τ v                              (tagged value (right))
    τ ::= ...
        | τ + τ                                (sum type)

환원:

                        t₁ ⟶ t₁'
                 ----------------------                (sumInl)
                 inl τ₂ t₁ ⟶ inl τ₂ t₁'

                        t₂ ⟶ t₂'
                 ----------------------                (sumInr)
                 inr τ₁ t₂ ⟶ inr τ₁ t₂'

                         t ⟶ t'
         ---------------------------------------       (sumCase)
         case t of inl x₁ => t₁ | inr x₂ => t₂ ⟶
         case t' of inl x₁ => t₁ | inr x₂ => t₂

                     v₁.IsValue
    -------------------------------------------------  (sumCaseInl)
    case (inl τ₂ v₁) of inl x₁ => t₁ | inr x₂ => t₂ ⟶
                      [x₁ := v₁]t₁

                     v₂.IsValue
    -------------------------------------------------  (sumCaseInr)
    case (inr τ₁ v₂) of inl x₁ => t₁ | inr x₂ => t₂ ⟶
                      [x₂ := v₂]t₂

타입 규칙:

                     Γ ⊢ t₁ ⦂ τ₁
               -----------------------              (sumInl)
               Γ ⊢ inl τ₂ t₁ ⦂ τ₁ + τ₂

                     Γ ⊢ t₂ ⦂ τ₂
               -----------------------              (sumInr)
               Γ ⊢ inr τ₁ t₂ ⦂ τ₁ + τ₂

                   Γ ⊢ t ⦂ τ₁ + τ₂
                 x₁ ↦ τ₁; Γ ⊢ t₁ ⦂ τ₃
                 x₂ ↦ τ₂; Γ ⊢ t₂ ⦂ τ₃
    ----------------------------------------------  (sumCase)
    Γ ⊢ case t of inl x₁ => t₁ | inr x₂ => t₂ ⦂ τ₃

함수에서와 마찬가지로 `inl`과 `inr`에 타입을 명시해 타이핑 관계가 결정적이게 한다. 즉, 한 항에
부여할 수 있는 타입은 많아야 하나다.

이 정보가 없으면 `sumInl` 규칙은 다음과 같아야 한다. `t₁`이 `τ₁`의 원소임을 보였다면 *어떤* 타입 `τ₂`를
골라도 `inl t₁`이 `τ₁ + τ₂`의 원소라고 유도할 수 있다. 예를 들어 `inl 5 : Nat + Nat`과
`inl 5 : Nat + Bool`을 모두 유도할 수 있고, 이 밖에도 가능한 타입이 무한히 많다. 이렇게 타입의
유일성이 깨지면 지금까지처럼 규칙을 아래에서 위로 읽는 것만으로는 타입 검사 알고리즘을 만들 수 없다.

이 문제를 해결하는 방법은 여러 가지다. 여기서는 주입할 때 프로그래머가 합 타입의 ‘반대쪽’ 타입을
명시하게 한다. 코드를 쓰는 사람에게는 번거로워서 실제 언어에서는 다른 해법을 쓰지만, 이해하고
형식화하기에는 간단하다.

*퀴즈*

다음 항을 한 단계 환원하면 무엇이 될까?

          let F = λX : Nat + Bool.
             case X of
               inl N => N + 3
             | inr B => 0 in
          F (inl Bool 4)

        (A)  (λX : Nat + Bool.
                case X of
                  inl N => N + 3
                | inr B => 0
             ) (inl Bool 4)

        (B) 7

        (C)  case inl Bool 4 of
               inl N => N + 3
             | inr B => 0

        (D) F (inl Bool 4)

*퀴즈*

다음 항은 어떨까?

      (λX : Nat + Bool.
         case X of
           inl N => N + 3
         | inr B => 0
      ) (inl Bool 4)

       (A)  7

       (B)  case inl Bool 4 of
              inl N => N + 3
            | inr B => 0

       (C)  4 + 3

*퀴즈*

다음 항은 어떨까?

           case inl Bool 4 of
               inl N => N + 3
             | inr B => 0

       (A)  4 + 3

       (B)  7

       (C)  0

### 리스트

지금까지 본 타입은 `Bool` 같은 *기본 타입*과 `→`, `×`처럼 기존 타입으로 새 타입을 만드는 *타입
생성자*로 분류할 수 있다. `List`도 유용한 타입 생성자다. 임의의 타입 `τ`에 대해 `List τ`는 각 원소가
`τ`에 속하고 길이가 유한한 리스트의 타입이다.

원칙적으로 쌍, 합, 단위 타입, *재귀 타입*을 조합해 리스트를 표현할 수도 있다. 하지만 재귀 타입에
의미를 부여하는 일은 간단하지 않으므로 여기서는 리스트만 따로 다룬다.

다음은 리스트의 구문, 의미론, 타입 규칙이다. `nil`에는 반드시 타입을 명시하고 `cons`에는 명시할 수
없다는 점을 제외하면 Lean에서 만들었던 리스트와 거의 같다. 리스트는 `case`로 분해한다. 그러면
`head`와 `tail` 연산자를 둘 때 생기는 ‘빈 리스트의 `head`는 무엇인가?’와 같은 문제를 피할 수 있다.

예를 들어 다음 함수는 수로 이루어진 리스트의 첫 두 원소를 더한다.

    λ X:List Nat.
    case X of
      nil   => 0
      | A :: Xs' => case Xs' of
                   nil    => A
                   | B :: Xs'' => A + B

구문:

    t ::= ...
        | nil τ                               (empty list)
        | t :: t                              (cons)
        | case t of nil => t | x :: x => t    (case analysis)
    v ::= ...
        | nil τ                               (nil value)
        | v :: v                              (cons value)
    τ ::= ...
        | List τ                              (list of τs)

환원:

                        t₁ ⟶ t₁'
                  --------------------                 (cons₁)
                  t₁ :: t₂ ⟶ t₁' :: t₂

                        v₁.IsValue
                        t₂ ⟶ t₂'
                  --------------------                 (cons₂)
                  v₁ :: t₂ ⟶ v₁ :: t₂'

                        t₁ ⟶ t₁'
        -----------------------------------------      (listCase₁)
        (case t₁ of nil => t₂ | xh :: xt => t₃) ⟶
        (case t₁' of nil => t₂ | xh :: xt => t₃)

    ------------------------------------------------   (listCaseNil)
    (case nil τ₁ of nil => t₂ | xh :: xt => t₃) ⟶ t₂

                      vh.IsValue
                      vt.IsValue
    -------------------------------------------------  (listCaseCons)
    (case (vh :: vt) of nil => t₂ | xh :: xt => t₃) ⟶
                   [xt:=vt][xh:=vh] t₃

타입 규칙:

                  --------------------                (listNil)
                  Γ ⊢ nil τ₁ ⦂ List τ₁

                      Γ ⊢ t₁ ⦂ τ₁
                    Γ ⊢ t₂ ⦂ List τ₁
                 ----------------------               (listCons)
                 Γ ⊢ t₁ :: t₂ ⦂ List τ₁

                    Γ ⊢ t₁ ⦂ List τ₁
                      Γ ⊢ t₂ ⦂ τ₂
          (xh ↦ τ₁; xt ↦ List τ₁; Γ) ⊢ t₃ ⦂ τ₂
    ------------------------------------------------  (listCase)
    Γ ⊢ (case t₁ of nil => t₂ | xh :: xt => t₃) ⦂ τ₂

아래 Lean 형식화에서는 타입 `List τ`를 `[τ]`로 쓴다. 리스트의 타입 규칙은 생성자 `HasType.listNil`,
`HasType.listCons`, `HasType.listCase`다.

### 일반 재귀

Lean을 비롯한 대부분의 프로그래밍 언어에서 재귀 함수를 정의할 수 있다. 예를 들어 팩토리얼 함수를
다음처럼 정의하고 사용하고 싶다고 하자.

    let Fact = λX:Nat.
                 if X=0 then 1 else X * (Fact (pred X)) in
    Fact 3

이 바인딩의 오른쪽에는 지금 바인딩하려는 변수 `Fact`가 등장한다. 앞에서 정의한 `let`으로는 이렇게 쓸
수 없다.

`let`에서 바인딩할 항은 `let` 식 자체와 같은 문맥에서 타입을 검사한다. 따라서 `var` 규칙으로 그 항
안에 재귀적으로 등장하는 `Fact`를 조회해도 그 문맥에는 `Fact`의 타입이 없다.

이런 재귀 정의를 처리하도록 `let` 규칙을 바꿀 수도 있다. 다만 `Step` 관계를 정의할 때 재귀 함수
정의를 담은 ‘환경’을 추가로 전달하는 등 작업이 더 필요하다. 여기서는 간단한 방법을 택한다.

조금 더 길게 쓰더라도 표현력은 같고 형식화는 훨씬 쉬운 방법이 있다. 재귀 정의를 직접 쓰는 대신
`fix`라는 *고정점 연산자*를 정의하고, 환원 과정에서 필요할 때 오른쪽의 재귀 정의를 한 번씩 펼치게
한다.

예를 들어 다음과 같이 쓰던 식을

    Fact = λX:Nat.
              if X=0 then 1 else X * (Fact (pred X))

다음처럼 쓴다.

    Fact =
        fix
          (λF:Nat → Nat.
             λX:Nat.
                if X=0 then 1 else X * (F (pred X)))

앞의 정의에서 뒤의 식을 얻는 과정은 다음과 같다.

  - `Fact` 정의의 오른쪽에서 `Fact`를 재귀적으로 참조하는 곳을 새 변수 `F`로 바꾼다.
  - 맨 앞에 `F`를 바인딩하는 추상을 추가하고 타입을 명시한다. `F`가 대신하는 `Fact`의 타입이
    `Nat→Nat`이므로 `F`에도 같은 타입을 부여한다. 새 추상의 타입은 `(Nat→Nat) → (Nat→Nat)`이다.
  - 이 추상에 `fix`를 적용한다. 그 결과의 타입은 `Nat→Nat`이다.
  - 이렇게 만든 식 전체를 일반 `let` 바인딩의 오른쪽에 두어 `Fact`를 정의한다.

수학적으로 보면 `fix`에 전달하는 고차 함수 `F`는 함수 `Fact`의 *생성자*다. 어떤 수 `n`까지 `Fact`의
동작을 ‘근사’하는 함수를 `F`에 전달한다고 하자. 이 함수는 `n` 이하인 입력에 대해서만 정확한 결과를
반환하면 되고, 그보다 큰 입력에서 어떻게 동작하는지는 상관없다. 그러면 `F`는 `n+1`까지 정확한 값을
내는, 한 단계 더 나은 근사를 반환한다. 이 생성자에 `fix`를 적용하면 모든 입력 `n`에서 원하는 동작을
하는 함수, 곧 생성자의 *고정점*을 얻는다.

여기서 ‘고정점’은 수학에서와 뜻이 같다. 함수 `f`의 고정점이란 `f(x) = x`인 입력 `x`다. 마찬가지로
타입이 `(Nat→Nat)→(Nat→Nat)`인 함수 `F`의 고정점은 `F f`가 `f`와 똑같이 동작하게 하는 `Nat→Nat`
타입의 함수 `f`다.

구문:

    t ::= ...
        | fix t    (fixed-point operator)

환원:

                 t₁ ⟶ t₁'
    -------------------------                   (fix₁)
             fix t₁ ⟶ fix t₁'

    ------------------------------------------  (fixAbs)
    fix (λxf:τ₁.t₁) ⟶ [xf:=fix (λxf:τ₁.t₁)] t₁

타입 규칙:

    Γ ⊢ t₁ ⦂ τ₁ → τ₁
    ----------------  (fix)
    Γ ⊢ fix t₁ ⦂ τ₁

`Fact 3 = fix F 3`을 환원하면서 `fixAbs`가 어떻게 동작하는지 살펴보자. 여기서 `F`는 다음과 같다.

    F = (λF. λX. if X=0 then 1 else X * (F (pred X)))

간결하게 쓰기 위해 타입 표기는 생략한다.

        fix F 3

    ⟶ fixAbs + app₁

        (λX. if X=0 then 1 else X * (fix F (pred X))) 3

    ⟶ appAbs

    ⟶ if0Nonzero

        3 * (fix F (pred 3))

    ⟶ fixAbs + mult₂ + app₁

        3 * ((λX. if X=0 then 1 else X * (fix F (pred X))) (pred 3))

    ⟶ predConst + mult₂ + app₂

        3 * ((λX. if X=0 then 1 else X * (fix F (pred X))) 2)

    ⟶ appAbs + mult₂

    ⟶ if0Nonzero + mult₂

        3 * (2 * (fix F (pred 2)))

    ⟶ fixAbs + 2 * mult₂ + app₁

        3 * (2 * ((λX. if X=0 then 1 else X * (fix F (pred X))) (pred 2)))

    ⟶ predConst + 2 * mult₂ + app₂

        3 * (2 * ((λX. if X=0 then 1 else X * (fix F (pred X))) 1))

    ⟶ appAbs + 2 * mult₂

    ⟶ if0Nonzero + 2 * mult₂

        3 * (2 * (1 * (fix F (pred 1))))

    ⟶ fixAbs + 3 * mult₂ + app₁

        3 * (2 * (1 * ((λX. if X=0 then 1 else X * (fix F (pred X))) (pred 1))))

    ⟶ predConst + 3 * mult₂ + app₂

        3 * (2 * (1 * ((λX. if X=0 then 1 else X * (fix F (pred X))) 0)))

    ⟶ appAbs + 3 * mult₂

    ⟶ if0Zero + 3 * mult₂

        3 * (2 * (1 * 1))

    ⟶ multConst + 2 * mult₂

        3 * (2 * 1)

    ⟶ multConst + mult₂

        3 * 2

    ⟶ multConst

        6

고정점을 갖춘 단순 타입 람다 계산은 오랫동안 폭넓게 연구된 체계다. ‘부분 계산 가능 함수(partial
computable functions)’를 표현하는 간단한 언어라는 뜻에서 흔히 *PCF*라고 부른다.

*퀴즈*

`fix`를 추가한 Stlc에서 다음 항에 타입을 부여할 수 있을까? 평가하면 어떻게 될까?

            fix (λF: Nat→Nat. λX:Nat. F X) 0

  - (A) 타입을 부여할 수 없다
  - (B) 타입을 부여할 수 있고, 평가는 발산한다
  - (C) 타입을 부여할 수 있고, 결과는 42다
  - (D) 타입을 부여할 수 있고, 결과는 0이다

*퀴즈*

고정점을 추가한 Stlc에서 다음 성질 중 무엇이 성립할지 생각해 보자.

  - (A) 결정성
  - (B) 진행성
  - (C) 타입 보존성
  - (D) 정규화(타입이 올바른 모든
    항이 정규형으로 환원된다)
-/

/-!
#### 연습문제: 별 1개, 표준, 선택 (halve_fix)

다음 비형식적 재귀 정의를 `fix`를 사용하는 정의로 바꿔 보자.

    Halve =
      λX:Nat.
         if X=0 then 0
         else if (pred X)=0 then 0
         else 1 + (Halve (pred (pred X)))
-/

/-!
#### 연습문제: 별 1개, 표준, 선택 (fact_steps)

항 `Fact 1`이 정규형에 이르기까지 어떤 환원 단계를 거치는지 적어 보자. 산술 연산에는 통상적인 환원
규칙을 적용한다.

임의의 `τ`에 대해 `τ→τ` 타입을 가진 함수의 고정점을 만들 수 있다는 데서 놀라운 결과가 따라온다. 특히
*모든* 타입에 그 타입을 갖는 항이 적어도 하나씩 존재한다. 임의의 타입 `τ`에 대해 다음 항을 정의할 수
있기 때문이다.

    fix (λx:τ. x)

`fix`와 `abs` 규칙에 따라 이 항의 타입은 `τ`다. `fixAbs` 규칙을 적용하면 계속해서 자기 자신으로
환원된다. 따라서 이 항은 `τ`에 속하면서 *발산하는 원소*다.

좀 더 실용적인 예로 `fix`를 써서 인자가 둘인 재귀 함수를 정의해 보자.

    Equal =
      fix
        (λEq:Nat→Nat→Bool.
           λM:Nat. λN:Nat.
             if M=0 then iszero N
             else if N=0 then false
             else Eq (pred M) (pred N))

마지막으로 `fix`로 재귀 함수의 *쌍*을 정의하는 예를 보자. 이 예에서 알 수 있듯이 `fix` 규칙의 타입
`τ₁`은 꼭 함수 타입일 필요가 없다.

    let EvenOdd =
         fix
           (λEo: ((Nat → Nat) × (Nat → Nat)).
              (λN:Nat. if0 N then 1 else (snd Eo (pred N)),
               λN:Nat. if0 N then 0 else (fst Eo (pred N)))) in
    let Even = fst EvenOdd in
    let Odd  = snd EvenOdd in
    (Even 3, Even 4)

## 레코드

STLC의 기본 확장을 다루는 마지막 예로 *레코드*와 레코드 타입의 정의를 간단히 살펴보자. 쌍을 두 가지
방향으로 일반화하면 레코드가 된다. 성분 수를 둘에서 임의의 개수로 늘리고, 각 필드를 위치 대신
*레이블*로 찾는다.

구문:

    t ::= ...
        | { i = t , ... , i = t }    (record)
        | t . i                      (projection)
    v ::= ...
        | { i = v , ... , i = v }    (record value)
    τ ::= ...
        | { i : τ , ... , i : τ }    (record type)

곱을 어떻게 일반화했는지는 쉽게 보일 것이다. 다만 방금 쓴 표기는 앞 절과 앞 장에서 쓰던 비형식
구문보다도 더 많은 부분을 생략했다. 여러 곳에서 `...`로 같은 형식이 몇 번이든 나올 수 있음을
나타냈고, 레코드의 레이블이 중복되어서는 안 된다는 통상적인 부가 조건도 적지 않았다.

환원:

                ti ⟶ ti'
    ---------------------------------  (rcd)
    {i₁=v₁, ..., im=vm, in=ti, ...} ⟶
    {i₁=v₁, ..., im=vm, in=ti', ...}

                 t ⟶ t'
               ----------              (proj₁)
               t.i ⟶ t'.i

         -----------------------       (projRcd)
         {..., i=vi, ...}.i ⟶ vi

이 규칙들 역시 일부 내용을 생략한 표현이다. 첫 규칙에서 `ti`는 아직 값이 아닌 필드 중 가장 왼쪽에
있는 필드다. `ti`가 `ti'`로 한 단계 환원되면 레코드 전체도 그 필드를 바꾼 레코드로 한 단계 환원된다.
마지막 규칙에서는 이름이 `i`인 필드가 하나뿐이고 다른 필드도 모두 값이라고 가정한다.

타입 규칙도 간단하다.

         Γ ⊢ t₁ ⦂ τ₁     ...     Γ ⊢ tₙ ⦂ τₙ
    ---------------------------------------------  (rcd)
    Γ ⊢ {i₁=t₁, ..., iₙ=tₙ} ⦂ {i₁:τ₁, ..., iₙ:τₙ}

              Γ ⊢ t ⦂ {..., i:τᵢ, ...}
              ------------------------             (proj)
                    Γ ⊢ t.i ⦂ τᵢ

위 정의를 형식화하는 데는 몇 가지 방법이 있다.

  - 위에서 쓴 형태에 가깝게 구문과 추론 규칙을 그대로 형식화할 수 있다. 개념적으로 단순하고, 실제
    컴파일러를 만든다면 이 방식이 적합할 것이다. 특히 프로그래머가 이해하기 쉬운 형태로 오류
    메시지를 출력할 수 있다. 하지만 `...`를 모두 명시적인 양화나 모음 구성식으로 바꿔야 하므로
    형식화한 규칙은 읽고 다루기가 까다롭다. 그래서 이 장 끝의 종합 연습문제에는 레코드를 넣지
    않았다. 그래도 여기서 레코드를 비형식적으로 살펴보는 까닭은 Sub 장에서 타입 시스템에 부분형을
    도입하는 이유를 이해하는 데 도움이 되기 때문이다.
  - 레코드를 더 다루기 쉽게 표현할 수도 있다. 예를 들어 레코드 전체를 한 번에 만드는 생성자 대신 빈
    레코드를 만드는 생성자와 기존 레코드에 필드 하나를 추가하는 이항 생성자를 둔다. 레코드를 포함한
    계산 체계의 메타이론을 연구하는 데 관심이 있다면, 이 방식으로 정의와 증명을 깔끔하게 구성할 수
    있다. Records 장에서 실제로 어떻게 하는지 살펴본다.
  - 레코드 표기를 쌍과 곱 타입을 조합한 더 복잡한 식의 약칭으로 정하면 레코드 자체를 따로 형식화할
    필요도 없다. 다음 절에서 이 방법의 개요를 살펴본다.

### 레코드 인코딩 (선택)

쌍과 `unit`만으로 레코드를 인코딩해 보자. 이 아이디어를 제안하고 부분형을 갖는 체계에도 적용할 수
있음을 알아낸 사람은 루카 카르델리(Luca Cardelli)다.

먼저 쌍을 중첩하고 끝에 값 `unit`을 놓으면 임의의 길이를 갖는 *튜플*을 표현할 수 있다. 쌍 표기
`(t₁,t₂)`와 혼동되지 않도록 튜플에는 레이블 없는 중괄호를 사용한다. `{}`는 빈 튜플, `{5}`는 원소가
하나인 튜플, `{5,6}`은 사실상 쌍과 같은 두 원소 튜플, `{5,6,7}`은 세 원소 튜플이다.

    {}                 ⟶  unit
    {t₁, t₂, ..., tn}  ⟶  (t₁, trest)
                              where {t₂, ..., tn} ⟶ trest

같은 방식으로 곱 타입을 중첩해 튜플 타입을 표현할 수 있다.

    {}                 ⟶  Unit
    {τ₁, τ₂, ..., τₙ}  ⟶  τ₁ × τrest
                              where {τ₂, ..., τₙ} ⟶ τrest

튜플의 특정 필드를 꺼내려면 둘째 성분을 필요한 만큼 차례로 꺼낸 다음 마지막에 첫째 성분을 꺼낸다.

    t.0        ⟶  fst t
    t.(n+1)    ⟶  (snd t).n

이제 레코드 레이블에 전순서가 주어져 각 레이블에 고유한 자연수를 대응시킬 수 있다고 하자. 이 수를
레이블의 *위치*라고 한다. 예를 들어 다음처럼 위치를 부여할 수 있다.

    LABEL   POSITION
    a       0
    b       1
    c       2
    ...     ...
    bar     1395
    ...     ...
    foo     4460
    ...     ...

필드를 위치순으로 정렬하면 레코드 값을 튜플, 즉 중첩된 쌍으로 인코딩할 수 있다. 예를 들어 다음과
같다.

    {a=5,b=6}       ⟶   {5,6}
    {a=5,c=7}       ⟶   {5,unit,7}
    {c=7,a=5}       ⟶   {5,unit,7}
    {c=5,b=3}       ⟶   {unit,3,5}
    {f=8,c=5,a=7}   ⟶   {7,unit,5,unit,unit,8}
    {f=8,c=5}       ⟶   {unit,unit,5,unit,unit,8}

각 필드는 자기 레이블에 해당하는 위치에 놓인다. 가장 큰 위치를 차지하는 레이블이 튜플의 길이를
결정하며, 사용하지 않는 위치는 `unit`으로 채운다.

레코드 타입도 똑같은 방법으로 인코딩한다.

    {a:Nat,b:Nat}       ⟶   {Nat,Nat}
    {c:Nat,a:Nat}       ⟶   {Nat,Unit,Nat}
    {f:Nat,c:Nat}       ⟶   {Unit,Unit,Nat,Unit,Unit,Nat}

마지막으로 레코드에서 필드를 꺼내는 사영은 튜플의 해당 위치를 꺼내는 사영으로 바꾼다.

    t.l ⟶ t.(position of l)

레코드를 직접 정의할 때 썼던 타입 규칙이 이 인코딩에서도 모두 성립하는지는 쉽게 확인할 수 있다. 환원
규칙은 거의 그대로 성립하지만, 인코딩 과정에서 필드 순서가 달라지므로 정확히 일치하지는 않는다.

물론 레이블 `foo`가 들어 있는 레코드를 쓴다면 이 인코딩은 매우 비효율적이다. 그래도 보기만큼 문제가
크지는 않다. 예를 들어 컴파일러가 프로그램 전체를 한꺼번에 볼 수 있다면 자주 쓰는 레이블에 작은 위치
번호가 돌아가도록 번호 체계를 *선택*할 수 있다. 실제로 이와 비슷한 방식을 쓰는 상용 컴파일러도 있다.

### 배리언트 (선택)

곱을 레코드로 일반화한 것처럼 합도 레이블이 달린 n항 타입인 *배리언트*로 일반화할 수 있다. `τ₁+τ₂`
대신 `<l₁:τ₁,l₂:τ₂,...lₙ:τₙ>`처럼 쓰고, 필드 레이블 `l₁`, `l₂`, …를 값을 만드는 데도, 패턴 분기의
이름으로도 사용한다.

이런 n항 배리언트만 있으면 리스트와 트리 같은 임의의 귀납적 자료형을 처음부터 만드는 데 필요한
요소가 거의 모두 갖춰진다. 남은 하나는 타입 정의에서 *재귀*를 허용하는 방법이다. 여기서는 다루지
않지만 『Types and Programming Languages』(Pierce, 2002) 등 여러 교재에서 자세히 설명한다.
-/

/-!
## 연습문제: 확장 기능 형식화하기

이 연습문제에서는 이 장에서 소개한 확장 기능 중 일부를 형식화한다. 항과 타입의 구문에는 필요한
형식을 미리 추가해 두었다. 작성한 정의가 예상대로 동작하는지 확인할 예제도 있다. 나머지 정의를
채우고 그에 맞게 모든 증명을 확장해 보자.

출발점으로 다음 기능은 이미 구현되어 있다.

  - 수
  - 합 타입
  - 리스트
  - 단위 타입

구현을 완성할 기능은 다음과 같다.

  - 쌍
  - 바인딩을 도입하는 `let`
  - 고정점 연산자 `fix`

세 가지를 한꺼번에 처리하기보다 쌍, `let`, `fix` 순서로 한 번에 하나씩 구현하는 편이 좋다. 각 정의나
증명에서 이미 작성된 부분부터 꼼꼼히 읽어 보자. 전체적인 아이디어는 Stlc 장에서, 세부 동작은 코드에
달린 주석에서 확인할 수 있다.

### 구문
-/

namespace StlcExtended

open scoped MyGetElem

inductive Ty : Type where
  | arrow : Ty → Ty → Ty
  | nat  : Ty
  | sum  : Ty → Ty → Ty
  | list : Ty → Ty
  | unit : Ty
  | prod : Ty → Ty → Ty

inductive Tm : Type where
  -- 순수 STLC
  | var : String → Tm
  | app : Tm → Tm → Tm
  | abs : String → Ty → Tm → Tm
  -- 수
  | const: Nat → Tm
  | succ : Tm → Tm
  | pred : Tm → Tm
  | mult : Tm → Tm → Tm
  | ite0  : Tm → Tm → Tm → Tm
  -- 합 타입
  | sumInl : Ty → Tm → Tm
  | sumInr : Ty → Tm → Tm
  | sumCase : Tm → String → Tm → String → Tm → Tm
          -- i.e., `case t of inl x₁ => t₁ | inr x₂ => t₂`
  -- 리스트
  | listNil : Ty → Tm
  | listCons : Tm → Tm → Tm
  | listCase : Tm → Tm → String → String → Tm → Tm
          -- i.e., `case t₁ of nil => t₂ | x :: y => t₃`
  -- 단위 타입
  | unit : Tm

  -- 다음 확장 기능은 직접 구현할 부분이다.

  -- 쌍
  | pair : Tm → Tm → Tm
  | fst : Tm → Tm
  | snd : Tm → Tm
  -- let 바인딩
  | letIn : String → Tm → Tm → Tm
         -- i.e., `let x = t₁ in t₂`
  -- 고정점 연산자 fix
  | fix  : Tm → Tm

/-!
간결하게 쓰기 위해 불리언을 생략하고, 영인지 검사하는 연산과 조건식을 하나로 합친 `if0`를 도입했다.
따라서 다음과 같이 쓰던 식을

아래처럼 쓴다.

Stlc에서처럼 항, 타입, 문맥, 타이핑 판단은 `<{ … }>` 안에 쓴다. 라틴 문자 대문자로 시작하는 식별자는
대상 언어의 이름이고, 소문자와 그리스 문자 식별자는 유효 범위 안에 있는 Lean 변수를 직접 가리킨다.
임의의 Lean 식을 넣을 때는 `~` 역인용을 써야 한다.
-/

/-!
#### 표기법 구현

`#check`로 시작하는 예제가 나올 때까지는 표기법의 내부 구현이므로 건너뛰어도 된다.
-/

scoped syntax:50 stlcTy:51 " × " stlcTy:50 : stlcTy
scoped syntax:50 stlcTy:51 " + " stlcTy:50 : stlcTy
scoped syntax:51 " [ " stlcTy:50  " ] " : stlcTy

scoped syntax:max num : stlcTm
scoped syntax:60 stlcTm:60 " * " stlcTm:61 : stlcTm
scoped syntax:50 "if0 " stlcTm:51 " then " stlcTm:50
  " else " stlcTm:50 : stlcTm

scoped syntax:60 " inr " stlcTy:60 ppSpace stlcTm:60 : stlcTm
scoped syntax:60 " inl " stlcTy:60 ppSpace stlcTm:60 : stlcTm
scoped syntax:50 "case " stlcTm:50 " of " "inl" stlcVar
  " => " stlcTm:50 " | " "inr" stlcVar " => " stlcTm:50 : stlcTm

scoped syntax:60 " nil " stlcTy:60 : stlcTm
scoped syntax:60 stlcTm:61 " :: " stlcTm:60 : stlcTm
scoped syntax:50 "case " stlcTm:50 " of " "nil" " => " stlcTm:50 " | "
  stlcVar " :: " stlcVar " => " stlcTm:50 : stlcTm

scoped syntax:max " ( " stlcTm:60 " , " stlcTm:60 " ) " : stlcTm

scoped syntax:50 "let " stlcVar " = " stlcTm:50
  " in " stlcTm:50 : stlcTm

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
  subst := `StlcExtended.subst
  hasType := `StlcExtended.HasType

def extendedTyHandler : TyElabHandler :=
  fun recur k T => do
    match T with
    | `(stlcTy| Nat) =>
        return mkConst ``Ty.nat
    | `(stlcTy| Unit) =>
        return mkConst ``Ty.unit
    | `(stlcTy| $T₁:stlcTy + $T₂:stlcTy) => do
        let T₁ ← recur T₁
        let T₂ ← recur T₂
        return mkApp2 (mkConst ``Ty.sum) T₁ T₂
    | `(stlcTy| [$T:stlcTy]) => do
        let T ← recur T
        return mkApp (mkConst ``Ty.list) T
    | `(stlcTy| $T₁:stlcTy × $T₂:stlcTy) => do
        let T₁ ← recur T₁
        let T₂ ← recur T₂
        return mkApp2 (mkConst ``Ty.prod) T₁ T₂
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

    | `(stlcTm| inl $T:stlcTy $t:stlcTm) => do
        let T ← elabTy T
        let (t, free) ← recur Γ free t
        return (mkApp2 (mkConst ``Tm.sumInl) T t, free)

    | `(stlcTm| inr $T:stlcTy $t:stlcTm) => do
        let T ← elabTy T
        let (t, free) ← recur Γ free t
        return (mkApp2 (mkConst ``Tm.sumInr) T t, free)

    | `(stlcTm|
        case $t:stlcTm of
          inl $x₁:stlcVar => $t₁:stlcTm |
          inr $x₂:stlcVar => $t₂:stlcTm) => do

        let (t, free) ← recur Γ free t

        -- 두 분기는 같은 어휘적 문맥 Γ에서 시작한다. 첫 번째 분기에서 두 번째 분기로 전달하는 것은 `free`뿐이다.
        let (x₁, Γ₁) ← elabStlcBinder language Γ x₁
        let (t₁, free) ← recur Γ₁ free t₁

        let (x₂, Γ₂) ← elabStlcBinder language Γ x₂
        let (t₂, free) ← recur Γ₂ free t₂

        return (mkAppN (mkConst ``Tm.sumCase)
          #[t, x₁, t₁, x₂, t₂], free)

    | `(stlcTm| nil $T:stlcTy) => do
        let T ← elabTy T
        return (mkApp (mkConst ``Tm.listNil) T, free)

    | `(stlcTm| $t₁:stlcTm :: $t₂:stlcTm) => do
        let (t₁, free) ← recur Γ free t₁
        let (t₂, free) ← recur Γ free t₂
        return (mkApp2 (mkConst ``Tm.listCons) t₁ t₂,  free)

    | `(stlcTm|
        case $t₁:stlcTm of
          nil => $t₂:stlcTm |
          $x:stlcVar :: $xs:stlcVar => $t₃:stlcTm) => do

        let (t₁, free) ← recur Γ free t₁

        -- nil 분기에는 바인더가 없다.
        let (t₂, free) ← recur Γ free t₂

        -- cons 분기에는 바인더가 두 개 있다.
        let (x, Γ) ← elabStlcBinder language Γ x
        let (xs, Γ) ← elabStlcBinder language Γ xs

        let (t₃, free) ← recur Γ free t₃

        return (mkAppN (mkConst ``Tm.listCase)
          #[t₁, t₂, x, xs, t₃], free)

    | `(stlcTm| Unit) => do
        throwError "`Unit` is not a valid term."

    | `(stlcTm| unit) => do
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

    | `(stlcTm|
        let $x:stlcVar = $t₁:stlcTm
        in $t₂:stlcTm) => do

        -- t₁에서는 x가 유효 범위에 들지 않는다.
        let (t₁, free) ← recur Γ free t₁

        -- t₂에서는 x가 유효 범위에 들어간다.
        let (x, Γ₂) ← elabStlcBinder language Γ x

        let (t₂, free) ← recur Γ₂ free t₂

        return (mkApp3 (mkConst ``Tm.letIn) x t₁ t₂, free)

    | `(stlcTm| fix $t:stlcTm) => do
        let (t, free) ← recur Γ free t
        return (mkApp (mkConst ``Tm.fix) t, free)

    | _ => k Γ free t

def tmHandlers : TmElabHandler :=
  extendedTmHandler.orElse (commonTmHandler language elabTy)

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

@[app_unexpander Ty.sum]
private def Ty.unexpandSum : Unexpander
  | `($_ $T₁ $T₂) => do
      let T₁' := getTy T₁
      let T₂' := getTy T₂
      `(<{ $T₁':stlcTy + $T₂':stlcTy }>)
  | _ => throw ()

@[app_unexpander Ty.list]
private def Ty.unexpandList : Unexpander
  | `($_ $T) => do
      let T' := getTy T
      `(<{ [$T':stlcTy] }>)
  | _ => throw ()

@[app_unexpander Ty.prod]
private def Ty.unexpandProd : Unexpander
  | `($_ $T₁ $T₂) => do
      let T₁' := getTy T₁
      let T₂' := getTy T₂
      `(<{ $T₁':stlcTy × $T₂':stlcTy }>)
  | _ => throw ()

private def reservedNames : String → Bool
  | "Nat" | "Unit" | "succ" | "pred"
  | "if0" | "inl" | "inr" | "nil"
  | "unit" | "fst" | "snd" | "let"
  | "fix" | "case" => true
  | _ => false

@[app_unexpander Tm.var]
private def Tm.unexpandVar : Unexpander :=
  Delab.unexpandVar reservedNames ``Tm.var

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

@[app_unexpander Tm.ite0]
private def Tm.unexpandIte0 : Unexpander
  | `($_ $c $t $e) => do
      let c' := getTm c
      let t' := getTm t
      let e' := getTm e
      `(<{ if0 $c':stlcTm then $t':stlcTm else $e':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.sumInl]
private def Tm.unexpandSumInl : Unexpander
  | `($_ $T $t) => do
      let T' := getTy T
      let t' := getTm t
      `(<{ inl $T':stlcTy $t':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.sumInr]
private def Tm.unexpandSumInr : Unexpander
  | `($_ $T $t) => do
      let T' := getTy T
      let t' := getTm t
      `(<{ inr $T':stlcTy $t':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.sumCase]
private def Tm.unexpandSumCase : Unexpander
  | `($_ $t $x₁ $t₁ $x₂ $t₂) => do
      let t' := getTm t
      let x₁' := getVar x₁
      let t₁' := getTm t₁
      let x₂' := getVar x₂
      let t₂' := getTm t₂

      `(<{
        case $t':stlcTm of
          inl $x₁':stlcVar => $t₁':stlcTm |
          inr $x₂':stlcVar => $t₂':stlcTm
      }>)
  | _ => throw ()

@[app_unexpander Tm.listNil]
private def Tm.unexpandListNil : Unexpander
  | `($_ $T) => do
      let T' := getTy T
      `(<{ nil $T':stlcTy }>)
  | _ => throw ()

@[app_unexpander Tm.listCons]
private def Tm.unexpandListCons : Unexpander
  | `($_ $t₁ $t₂) => do
      let t₁' := getTm t₁
      let t₂' := getTm t₂
      `(<{ $t₁':stlcTm :: $t₂':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.listCase]
private def Tm.unexpandListCase : Unexpander
  | `($_ $t₁ $t₂ $x $xs $t₃) => do
      let t₁' := getTm t₁
      let t₂' := getTm t₂
      let x' := getVar x
      let xs' := getVar xs
      let t₃' := getTm t₃
      `(<{
        case $t₁':stlcTm of
          nil => $t₂':stlcTm |
          $x':stlcVar :: $xs':stlcVar => $t₃':stlcTm
      }>)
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
  | _ =>
      throw ()

@[app_unexpander Tm.letIn]
private def Tm.unexpandLetIn : Unexpander
  | `($_ $x $t₁ $t₂) => do
      let x' := getVar x
      let t₁' := getTm t₁
      let t₂' := getTm t₂
      `(<{
        let $x':stlcVar =
          $t₁':stlcTm
        in
          $t₂':stlcTm
      }>)
  | _ => throw ()

@[app_unexpander Tm.fix]
private def Tm.unexpandFix : Unexpander
  | stx@`($_ $t) => do
      let fix := mkObjectIdentFrom stx "fix"
      let t' := getTm t
      `(<{ $fix:ident $t':stlcTm }>)
  | _ => throw ()

end Delab

/-!
이 표기법으로 쓴 항과 타입의 예를 몇 가지 보자.
-/

/-- info: <{ unit }> : Tm -/
#guard_msgs in
#check <{ unit }>

/-- info: <{ λ X : Nat . X }> : Tm -/
#guard_msgs in
#check <{ λ X : Nat . X }>

/-- info: <{ fix (λ X : Nat → Nat . X) }> : Tm -/
#guard_msgs in
#check <{ fix (λ X : Nat → Nat . X) }>

/-- info: <{ let X = 1 in ( X , unit ) }> : Tm -/
#guard_msgs in
#check <{ let X = 1 in (X, unit) }>

/-- info: <{ ( X , Y ) }> : Tm -/
#guard_msgs in
#check <{ (X , Y) }>

/-- info: <{ fst  ( X , Y ) }> : Tm -/
#guard_msgs in
#check <{ fst (X , Y) }>

/-- info: <{ inr Nat (λ X : Unit . X) }> : Tm -/
#guard_msgs in
#check <{ inr Nat (λ X : Unit . X) }>

/-- info: <{ nil Nat }> : Tm -/
#guard_msgs in
#check <{ nil Nat }>

/-- info: <{ 3 :: nil Nat }> : Tm -/
#guard_msgs in
#check <{ 3 :: nil Nat }>

/-- info: <{ ( [ Nat ] → Nat × Unit) → Nat + Unit }> : Ty -/
#guard_msgs in
#check <{ ([Nat] -> Nat × Unit) -> Nat + Unit }>

/-!
### 치환

#### 연습문제: 별 3개, 표준 (STLCExtended.subst)

치환하려는 변수를 다시 바인딩하는 곳에서는 치환을 멈춰야 한다. 이미 작성된 `abs`, `sumCase`,
`listCase`의 경우를 비교해 보자.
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
  -- 합 타입
  | .sumInl τ₂ t₁ =>
      <{ inl τ₂ ([x := s] t₁) }>
  | .sumInr τ₂ t₁ =>
      <{ inr τ₂ ([x := s] t₁) }>
  | .sumCase t x₁ t₁ x₂ t₂ =>
      let t₁ := if x = x₁ then t₁ else <{ [x := s] t₁ }>
      let t₂ := if x = x₂ then t₂ else <{ [x := s] t₂ }>
      <{
        case ([x := s] t) of
          inl x₁ => t₁ |
          inr x₂ => t₂
      }>
  -- 리스트
  | .listNil _ => t
  | .listCons t₁ t₂ => <{ ([x := s] t₁) :: ([x := s] t₂) }>
  | .listCase t₁ t₂ x₁ x₂ t₃ =>
      let t₃ := if x = x₁ || x = x₂ then t₃ else <{ [x := s] t₃ }>
      <{
        case ([x := s] t₁) of
          nil => [x := s] t₂ |
          x₁ :: x₂ => t₃
      }>
  -- 단위 타입
  | .unit => <{ unit }>

  -- 다음 경우의 정의를 완성해 보자.

  -- 쌍
  | .pair t₁ t₂ =>
      sorry
  | .fst t₁ =>
      sorry
  | .snd t₁ =>
      sorry
  -- let 바인딩
  | .letIn y t₁ t₂ => sorry
  -- 고정점 연산자 fix
  | .fix t₁ => sorry

-- 다음 표기법의 내부 구현은 건너뛰어도 된다.
open Lean PrettyPrinter in
@[app_unexpander subst]
def unexpandSubst : Unexpander := StlcCommon.Delab.unexpandSubst

/-!
정의를 완성한 뒤 다음 테스트를 모두 `rfl`로 증명할 수 있는지 확인해 보자.
-/

example : <{ [Z := 0] (let W = Z in Z) }> = <{ let W = 0 in 0 }> := by
  sorry

example : <{ [Z := 0] (let W = Z in W) }> = <{ let W = 0 in W }> := by
  sorry

example : <{ [Z := 0] (let Y = succ 0 in Z) }> =
    <{ let Y = succ 0 in 0 }> := by
  sorry

/-!
### 환원

다음으로 이 언어에서 어떤 항을 값으로 볼지 정의한다.
-/

inductive Tm.IsValue : Tm → Prop where
  -- 순수 STLC에서 함수 추상은 값이다.
  | abs (x : String) (τ₂ : Ty) (t₁ : Tm) : IsValue <{λ x : τ₂ . t₁}>
  -- 수는 값이다.
  | nat (n : Nat) : IsValue (.const n)
  -- 값에 태그를 붙인 항도 값이다.
  | sumInl (v : Tm) (τ₁ : Ty) :
      IsValue v →
      IsValue <{inl τ₁ v}>
  | sumInr  (v : Tm) (τ₁ : Ty) :
      IsValue v →
      IsValue <{inr τ₁ v}>
  -- 비어 있지 않은 리스트가 값일 필요충분조건은 머리와 꼬리가 모두 값인 것이다.
  | listNil (τ₁ : Ty) : IsValue <{nil τ₁}>
  | listCons (v₁ v₂ : Tm) :
      IsValue v₁ →
      IsValue v₂ →
      IsValue <{v₁ :: v₂}>
  -- 단위 값은 언제나 값이다.
  | unit : IsValue <{unit}>
  -- 쌍의 두 성분이 모두 값이면 그 쌍도 값이다.
  | pair (v₁ v₂ : Tm) :
      IsValue v₁ →
      IsValue v₂ →
      IsValue <{(v₁, v₂)}>

attribute [ExtStlcEval] Tm.IsValue.abs Tm.IsValue.nat Tm.IsValue.sumInl
    Tm.IsValue.sumInr Tm.IsValue.listNil Tm.IsValue.listCons
    Tm.IsValue.unit Tm.IsValue.pair

/-!
#### 연습문제: 별 3개, 표준 (STLCExtended.step)
-/

section
set_option hygiene false in
local notation:40 t:41 " ⟶ " t':41 => Step t t'

inductive Step : Tm → Tm → Prop where
  -- 순수 STLC
  | appAbs (x : String) (τ₂ : Ty) (t₁ v₂ : Tm) :
      v₂.IsValue →
      <{(λ x: τ₂ . t₁) v₂}> ⟶ <{ [x := v₂] t₁ }>
  | app₁ (t₁ t₁' t₂ : Tm) :
      t₁ ⟶ t₁' →
      <{t₁ t₂}> ⟶ <{t₁' t₂}>
  | app₂ (v₁ t₂ t₂' : Tm) :
      v₁.IsValue →
      t₂ ⟶ t₂' →
      <{v₁ t₂}> ⟶ <{v₁  t₂'}>
  -- 수
  | succ (t₁ t₁' : Tm) :
      t₁ ⟶ t₁' →
      <{succ t₁}> ⟶ <{succ t₁'}>
  | succNat (n : Nat) :
      <{ succ ~(Tm.const n) }> ⟶ Tm.const (n + 1)
  | pred (t₁ t₁' : Tm) (h : t₁ ⟶ t₁') :
      <{ pred t₁ }> ⟶ <{ pred t₁' }>
  | predConst (n : Nat) :
      <{ pred ~(Tm.const n) }> ⟶ Tm.const (n - 1)
  | multConst (n₁ n₂ : Nat) :
      <{ ~(Tm.const n₁) * ~(Tm.const n₂) }> ⟶ Tm.const (n₁ * n₂)
  | mult₁ (t₁ t₁' t₂ : Tm) (h : t₁ ⟶ t₁') :
      <{ t₁ * t₂ }> ⟶ <{ t₁' * t₂ }>
  | mult₂ (v₁ t₂ t₂' : Tm) (hv : v₁.IsValue) (h : t₂ ⟶ t₂') :
      <{ v₁ * t₂ }> ⟶ <{ v₁ * t₂' }>
  | if0Step (t₁ t₁' t₂ t₃ : Tm) (h : t₁ ⟶ t₁') :
      <{ if0 t₁ then t₂ else t₃ }> ⟶ <{ if0 t₁' then t₂ else t₃ }>
  | if0Zero (t₂ t₃ : Tm) :
      <{ if0 0 then t₂ else t₃ }> ⟶ t₂
  | if0Nonzero (n : Nat) (t₂ t₃ : Tm) :
      <{ if0 ~(Tm.const (n + 1)) then t₂ else t₃ }> ⟶ t₃
  -- 합 타입
  | sumInl (t₁ t₁' : Tm) (τ₂ : Ty) :
      t₁ ⟶ t₁' →
      <{inl τ₂ t₁}> ⟶ <{inl τ₂ t₁'}>
  | sumInr (t₂ t₂' : Tm) (τ₁ : Ty) :
      t₂ ⟶ t₂' →
      <{inr τ₁ t₂}> ⟶ <{inr τ₁ t₂'}>
  | sumCase (t t' : Tm) (x₁ : String) (t₁ : Tm) (x₂ : String)
      (t₂ : Tm) :
      t ⟶ t' →
      <{case t of inl x₁ => t₁ | inr x₂ => t₂}> ⟶
      <{case t' of inl x₁ => t₁ | inr x₂ => t₂}>
  | sumCaseInl (v : Tm) (x₁ : String) (t₁ : Tm) (x₂ : String)
      (t₂ : Tm) (τ₂ : Ty) :
      v.IsValue →
      <{case inl τ₂ v of inl x₁ => t₁ | inr x₂ => t₂}> ⟶
      <{ [x₁ := v] t₁ }>
  | sumCaseInr (v : Tm) (x₁ : String) (t₁ : Tm) (x₂ : String)
      (t₂ : Tm) (τ₁ : Ty) :
      v.IsValue →
      <{case inr τ₁ v of inl x₁ => t₁ | inr x₂ => t₂}> ⟶
      <{ [x₂ := v] t₂ }>
  -- 리스트
  | cons₁ (t₁ t₁' t₂ : Tm) :
      t₁ ⟶ t₁' →
      <{t₁ :: t₂}> ⟶ <{t₁' :: t₂}>
  | cons₂ (v₁ t₂ t₂' : Tm) :
      v₁.IsValue →
      t₂ ⟶ t₂' →
      <{v₁ :: t₂}> ⟶ <{v₁ :: t₂'}>
  | listCase₁ (t₁ t₁' t₂ : Tm) (x₁ x₂ : String) (t₃ : Tm) :
      t₁ ⟶ t₁' →
      <{case t₁ of nil => t₂ | x₁ :: x₂ => t₃}> ⟶
      <{case t₁' of nil => t₂ | x₁ :: x₂ => t₃}>
  | listCaseNil (τ₁ : Ty) (t₂ : Tm) (x₁ x₂ : String) (t₃ : Tm) :
      <{case nil τ₁ of nil => t₂ | x₁ :: x₂ => t₃}> ⟶ t₂
  | listCaseCons (v₁ vl t₂ : Tm) (x₁ x₂ : String) (t₃ : Tm) :
      v₁.IsValue →
      vl.IsValue →
      <{case v₁ :: vl of nil => t₂ | x₁ :: x₂ => t₃}>
         ⟶  <{ [x₂ := vl] ([x₁ := v₁] t₃) }>

  -- 다음 확장 기능의 규칙을 추가해 보자.

  -- 쌍
  -- FILL IN HERE
  -- let 바인딩
  -- FILL IN HERE
  -- 고정점 연산자 fix
  -- FILL IN HERE
end

scoped notation:40 t:41 " ⟶ " t':41 => Step t t'
scoped notation:40 t:41 " ⟶* " t':41 => Multi Step t t'

/-!
`apply_rules`와 `normalize` 전술은 속성이 붙은 규칙을 찾아 쓴다. 새로 만든 생성자도 이 목록에 추가해야
한다.
-/

attribute [ExtStlcEval] Step.appAbs Step.app₁ Step.app₂
    Step.succ Step.succNat Step.pred Step.predConst
    Step.multConst Step.mult₁ Step.mult₂
    Step.if0Step Step.if0Zero Step.if0Nonzero
    Step.sumInl Step.sumInr Step.sumCase Step.sumCaseInl
    Step.sumCaseInr
    Step.cons₁ Step.cons₂ Step.listCase₁ Step.listCaseNil
    Step.listCaseCons
-- FILL IN HERE

/-!
### 타입 규칙

이제 타입 규칙을 정의한다. 위의 추론 규칙을 거의 그대로 옮기면 된다.

#### 연습문제: 별 3개, 표준 (STLCExtended.HasType)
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
  -- 수
  | const (Γ : Context) (n : Nat) :
      <{ Γ ⊢ ~(Tm.const n) ⦂ Nat }>
  | succ (Γ : Context) (t₁ : Tm) (h : <{ Γ ⊢ t₁ ⦂ Nat }>) :
      <{ Γ ⊢ succ t₁ ⦂ Nat }>
  | pred (Γ : Context) (t₁ : Tm) (h : <{ Γ ⊢ t₁ ⦂ Nat }>) :
      <{ Γ ⊢ pred t₁ ⦂ Nat }>
  | mult (Γ : Context) (t₁ t₂ : Tm)
      (h₁ : <{ Γ ⊢ t₁ ⦂ Nat }>) (h₂ : <{ Γ ⊢ t₂ ⦂ Nat }>) :
      <{ Γ ⊢ t₁ * t₂ ⦂ Nat }>
  | ite0 (Γ : Context) (t₁ t₂ t₃ : Tm) (τ : Ty)
      (h₁ : <{ Γ ⊢ t₁ ⦂ Nat }>) (h₂ : <{ Γ ⊢ t₂ ⦂ τ }>)
      (h₃ : <{ Γ ⊢ t₃ ⦂ τ }>) :
      <{ Γ ⊢ if0 t₁ then t₂ else t₃ ⦂ τ }>
  -- 합 타입
  | sumInl (Γ : Context) (t₁ : Tm) (τ₁ τ₂ : Ty) :
      <{ Γ ⊢ t₁ ⦂ τ₁ }> →
      <{ Γ ⊢ (inl τ₂ t₁) ⦂ τ₁ + τ₂ }>
  | sumInr (Γ : Context) (t₂ : Tm) (τ₁ τ₂ : Ty) :
      <{ Γ ⊢ t₂ ⦂ τ₂ }> →
      <{ Γ ⊢ (inr τ₁ t₂) ⦂ τ₁ + τ₂ }>
  | sumCase (Γ : Context) (x₁ x₂ : String) (τ₁ τ₂ τ₃ : Ty)
      (t t₁ t₂ : Tm) :
      <{ Γ ⊢ t ⦂ τ₁ + τ₂ }> →
      <{ x₁ ↦ τ₁ ; Γ ⊢ t₁ ⦂ τ₃ }> →
      <{ x₂ ↦ τ₂ ; Γ ⊢ t₂ ⦂ τ₃ }> →
      <{ Γ ⊢ case t of inl x₁ => t₁ | inr x₂ => t₂ ⦂ τ₃ }>
  -- 리스트
  | listNil (Γ : Context) (τ₁ : Ty) :
      <{ Γ ⊢ nil τ₁ ⦂ [τ₁] }>
  | listCons (Γ : Context) (t₁ t₂ : Tm) (τ₁ : Ty) :
      <{ Γ ⊢ t₁ ⦂ τ₁ }> →
      <{ Γ ⊢ t₂ ⦂ [τ₁] }> →
      <{ Γ ⊢ t₁ :: t₂ ⦂ [τ₁] }>
  | listCase (Γ : Context) (t₁ t₂ t₃ : Tm) (x₁ x₂ : String)
      (τ₁ τ₂ : Ty) :
      <{ Γ ⊢ t₁ ⦂ [τ₁] }> →
      <{ Γ ⊢ t₂ ⦂ τ₂ }> →
      <{ x₁ ↦ τ₁ ; x₂ ↦ [τ₁] ; Γ ⊢ t₃ ⦂ τ₂ }> →
      <{ Γ ⊢ case t₁ of nil => t₂ | x₁ :: x₂ => t₃ ⦂ τ₂ }>
  -- 단위 타입
  | unit (Γ : Context) :
      <{ Γ ⊢ unit ⦂ Unit }>

  -- 다음 확장 기능의 규칙을 추가해 보자.

  -- 쌍
  -- FILL IN HERE
  -- let 바인딩
  -- FILL IN HERE
  -- 고정점 연산자 fix
  -- FILL IN HERE

/-!
여기에도 새로 정의한 생성자를 추가해야 한다.
-/

attribute [ExtStlcTyping] HasType.var HasType.abs HasType.app
    HasType.const HasType.succ HasType.pred HasType.mult
    HasType.ite0 HasType.sumInl HasType.sumInr HasType.sumCase
    HasType.listNil HasType.listCons HasType.listCase HasType.unit
-- FILL IN HERE

-- 다음 표기법의 내부 구현은 건너뛰어도 된다.
open Lean PrettyPrinter in
@[app_unexpander HasType]
def HasType.unexpand : Unexpander := StlcCommon.Delab.unexpandHasType

/-!
### 예제

#### 연습문제: 별 5개, 표준, 선택 (STLCExtended.examples)

이 절에서는 앞의 예제들을 형식화하고 몇 가지 예제를 더 살펴본다.

각 예제에 필요한 정의를 구현해 테스트를 통과할 수 있게 되면 `sorry`를 증명으로 바꿔 보자. `Step`과
`HasType`을 올바르게 정의했다면 `apply_rules using ExtStlcTyping` 또는
`normalize using ExtStlcEval`로 모두 증명할 수 있다. Lean이 새 생성자를 찾을 수 있도록 알맞은 속성도
지정해야 한다. 이 방법으로 풀리지 않으면 생성자를 직접 적용하며 어느 단계에서 막히는지 확인해 보자.

앞쪽 예제는 기능을 하나씩 다룬다. 파일 뒤쪽의 증명에 해당 기능의 경우를 추가하기 전에 이 예제로
정의가 의도대로 동작하는지 확인할 수 있다. 뒤쪽 예제에서는 모든 기능을 함께 쓰므로 정의를 전부 채운
뒤 돌아와야 한다.
-/

namespace Examples

/-! #### 수 -/

namespace Numbers

def tm_test := <{if0 (pred (succ (pred (2 * 0)))) then 5 else 6}>

theorem typechecks : <{ ∅ ⊢ tm_test ⦂ Nat }> := by
  sorry

theorem reduces : tm_test ⟶* (Tm.const 5) := by
  sorry

end Numbers

/-! #### 곱 타입 -/

namespace Prod

def tm_test := <{ snd (fst ((5, 6), 7)) }>

theorem typechecks : <{ ∅ ⊢ tm_test ⦂ Nat }> := by
  sorry

theorem reduces : tm_test ⟶* Tm.const 6 := by
  sorry

end Prod

/-! #### `let` -/

namespace Let

def tm_test := <{ let X = (pred 6) in (succ X) }>

theorem typechecks : <{ ∅ ⊢ tm_test ⦂ Nat }> := by
  sorry

theorem reduces :
  tm_test ⟶* Tm.const 6 := by
  sorry

end Let

namespace Let1

def tm_test :=
  <{ let Z = pred 6 in
     (succ Z) }>

theorem typechecks :
  <{ ∅ ⊢ tm_test ⦂ Nat }> := by
  sorry

theorem reduces :
  tm_test ⟶* Tm.const 6 := by
  sorry

end Let1

/-! #### 합 타입 -/

namespace Sums1

def tm_test :=
  <{ case (inl Nat 5) of
       inl X => X
     | inr Y => Y }>

theorem typechecks :
  <{ ∅ ⊢ tm_test ⦂ Nat }> := by
  sorry

theorem reduces :
  tm_test ⟶* Tm.const 5 := by
  sorry

end Sums1

namespace Sums2

def tm_test :=
  <{ let ProcessSum =
     (λ X : Nat + Nat .
       case X of
          inl N => N
        | inr N => (if0 N then 1 else 0)) in
     (ProcessSum (inl Nat 5), ProcessSum (inr Nat 5)) }>

theorem typechecks :
  <{ ∅ ⊢ tm_test ⦂ Nat × Nat }> := by
  sorry

theorem reduces :
  tm_test ⟶* <{ (5, ~(Tm.const 0)) }> := by
  sorry

end Sums2

/-! #### 리스트 -/

namespace Lists

def tm_test :=
  <{ let L = (5 :: 6 :: (nil Nat)) in
     case L of
       nil => 0
     | X :: Xs => (X * X) }>

theorem typechecks :
  <{ ∅ ⊢ tm_test ⦂ Nat }> := by
  sorry

theorem reduces :
  tm_test ⟶* Tm.const 25 := by
  sorry

end Lists

/-! #### `fix` -/

namespace Fix1

def fact :=
  <{ fix
      (λ F : Nat → Nat .
        λ A : Nat .
         if0 A then 1 else (A * (F (pred A)))) }>

/-!
주의할 점은 일부 규칙에 오류가 있어도 `fact`가 타입 검사를 통과할 수 있다는 것이다.
-/

theorem typechecks :
  <{ ∅ ⊢ fact ⦂ Nat → Nat }> := by
  sorry

theorem reduces :
  <{ fact 4 }> ⟶* Tm.const 24 := by
  sorry

end Fix1

namespace Fix2

def map :=
  <{ λ G : Nat → Nat .
       fix
         (λ F : [Nat] → [Nat] .
            λ L : [Nat] .
               case L of
                 nil => nil Nat
               | X :: Xs => ((G X) :: (F Xs))) }>

theorem typechecks :
  <{ ∅ ⊢ map ⦂
     (Nat → Nat) → [Nat] → [Nat] }> := by
  sorry

theorem reduces :
  <{ map (λ A : Nat . succ A) (1 :: 2 :: (nil Nat)) }>
  ⟶* <{ 2 :: 3 :: (nil Nat) }> := by
  sorry

end Fix2

namespace Fix3

def equal :=
  <{ fix
        (λ Eq : Nat → Nat → Nat .
           λ M : Nat . λ N : Nat .
             if0 M then (if0 N then 1 else 0)
             else (if0 N
                   then 0
                   else (Eq (pred M) (pred N)))) }>

theorem typechecks :
 <{ ∅ ⊢ equal ⦂ Nat → Nat → Nat }> := by
  sorry

theorem reduces :
  <{ equal 4 4 }> ⟶* Tm.const 1 := by
  sorry

theorem reduces2 :
  <{ equal 4 5 }> ⟶* Tm.const 0 := by
  sorry

end Fix3

namespace Fix4

def eotest :=
  <{ let EvenOdd =
           fix
           (λ Eo : (Nat → Nat) × (Nat → Nat) .
              ((λ N : Nat . if0 N then 1 else (snd Eo (pred N))),
               (λ N : Nat . if0 N then 0 else (fst Eo (pred N))))) in
     let Even = fst EvenOdd in
     let Odd  = snd EvenOdd in
     (Even 3, Even 4) }>

theorem typechecks :
  <{ ∅ ⊢ eotest ⦂ Nat × Nat }> := by
  sorry

theorem reduces :
  eotest ⟶* <{ (0, 1) }> := by
  sorry

end Fix4
end Examples

/-!
### 타이핑의 성질

확장한 체계의 진행성과 보존성 증명은 길어지긴 해도 순수 STLC에서와 본질적으로 같다.
-/

/-!
### 진행성

#### 연습문제: 별 3개, 표준 (STLCExtended.progress)

`progress`의 증명을 완성해 보자.

정리. `∅ ⊢ t ⦂ τ`라고 하자. 그러면 다음 둘 중 하나가 성립한다.

  1. `t`는 값이다.
  2. 어떤 `t'`에 대해 `t ⟶ t'`이다.

*증명*. 주어진 타이핑 유도에 대한 귀납법을 사용한다.

  - 마지막 규칙은 `HasType.var`일 수 없다. 문맥이 비어 있으므로 `∅ ⊢ x ⦂ τ`는 성립하지 않기 때문이다.
  - 마지막 규칙이 `HasType.abs`라면 `t = λx:τ₂. t₁`이고, 이 항은 값이다.
  - 마지막 규칙이 `HasType.app`이라면 `t = t₁ t₂`다. 규칙의 전제에서 `∅ ⊢ t₁ ⦂ τ₂ → τ₁`과 `∅ ⊢ t₂ ⦂ τ₂`를
    얻는다. 귀납 가설에 따라 `t₁`과 `t₂`는 각각 값이거나 한 단계 환원할 수 있다.
      - 둘 다 값이면 `t₁ = λx:τ₂. u`다. 함수 타입을 가질 수 있는 값은 추상뿐이기 때문이다. 이때
        `Step.appAbs`에 따라 `(λx:τ₂. u) t₂ ⟶ [x:=t₂]u`이다.
      - `t₁`이 값이고 `t₂ ⟶ t₂'`이면 `Step.app₂`에 따라 `t₁ t₂ ⟶ t₁ t₂'`이다.
      - 마지막으로 `t₁ ⟶ t₁'`이면 `Step.app₁`에 따라 `t₁ t₂ ⟶ t₁' t₂`이다.
  - 나머지 경우도 같은 방식으로 증명한다.

“함수 타입을 가질 수 있는 값은 추상뿐이다”라는 단계가 바로 정준형 보조정리다. 증명에 필요한 타입마다
이런 보조정리를 먼저 하나씩 준비한다.
-/

theorem canonical_forms_fun (t : Tm) (τ₁ τ₂ : Ty)
    (ht : <{ ∅ ⊢ t ⦂ τ₁ → τ₂ }>) (hv : t.IsValue) :
    ∃ x u, t = <{ λ x : τ₁ . u }> := by
  inversion ht with (inversion hv)
  | abs x t h => exists x, t

theorem canonical_forms_nat (t : Tm)
    (ht : <{ ∅ ⊢ t ⦂ Nat }>) (hv : t.IsValue) :
    ∃ n, t = Tm.const n := by
  inversion ht with (inversion hv)
  | nat n => exists n

theorem canonical_forms_sum {t : Tm} {τ₁ τ₂ : Ty}
    (ht : <{ ∅ ⊢ t ⦂ τ₁ + τ₂ }>) (hv : t.IsValue) :
    ∃ v, v.IsValue ∧ (t = <{inl τ₂ v}> ∨ t = <{inr τ₁ v}>) := by
  inversion ht with (inversion hv)
  | sumInl v ht hv =>
    exists v; constructor; assumption; left; rfl
  | sumInr v ht hv =>
    exists v; constructor; assumption; right; rfl

theorem canonical_forms_list {t : Tm} {τ : Ty}
    (ht : <{ ∅ ⊢ t ⦂ [τ] }>) (hv : t.IsValue) :
    t = <{ nil τ }> ∨
      ∃ v₁ v₂, (v₁.IsValue ∧ v₂.IsValue ∧ t = <{v₁ :: v₂}>) := by
  inversion ht with (inversion hv)
  | listNil _ => left; rfl
  | listCons v₁ v₂ _ _ _ _ => right; exists v₁, v₂

/-!
필요한 정준형 보조정리를 여기에 추가한다.
-/

-- FILL IN HERE

theorem progress (t : Tm) (τ : Ty) (ht : <{ ∅ ⊢ t ⦂ τ }>) :
    t.IsValue ∨ ∃ t', t ⟶ t' := by

    generalize heq : (∅ : Context) = Γ at ht
    induction ht with (subst_vars; first
      -- `t`가 값임이 자명한 경우를 해결한다.
      | try (left; constructor; done)
    )
    | var => contradiction
    | app Γ τ₁ τ₂ t₁ t₂ h₁ h₂ ih₁ ih₂ =>
      right; cases ih₁ (by rfl)
      -- t₁이 값인 경우
      case _ ht₁ =>
        cases ih₂ (by rfl)
        -- t₂가 값인 경우
        case _ ht₂ =>
          apply canonical_forms_fun at h₁
          let ⟨x, v, hv⟩ := h₁ ht₁
          exists <{ [x := t₂] v }>; simp [hv]
          apply_rules using ExtStlcEval
        -- t₂가 값이 아닌 경우
        case _ ht₂ =>
          obtain ⟨t₂', ht₂⟩ := ht₂
          exists <{t₁ t₂'}>; apply_rules using ExtStlcEval
      -- t₁이 값이 아닌 경우
      case _ ht₁ =>
        obtain ⟨t₁', ht₁⟩ := ht₁
        exists <{t₁' t₂}>; apply_rules using ExtStlcEval
    | succ Γ t₁ h ih =>
      right; cases ih (by rfl)
      -- t₁이 값인 경우
      case _ ht₁ =>
        apply canonical_forms_nat at h
        obtain ⟨n, h⟩ := h ht₁; rw [h]
        exists (Tm.const (n + 1)); apply_rules using ExtStlcEval
      -- t₁이 값이 아닌 경우
      case _ ht₁ =>
        obtain ⟨t₁', ht₁⟩ := ht₁
        exists <{succ t₁'}>; apply_rules using ExtStlcEval
    | pred Γ t₁ h ih =>
      right; cases ih (by rfl)
       -- t₁이 값인 경우
      case _ ht₁ =>
        apply canonical_forms_nat at h
        obtain ⟨n, h⟩ := h ht₁; rw [h]
        exists (Tm.const (n - 1)); apply_rules using ExtStlcEval
      case _ ht₁ =>
        obtain ⟨t₁', ht₁⟩ := ht₁
        exists <{pred t₁'}>; apply_rules using ExtStlcEval
    | mult Γ t₁ t₂ h₁ h₂ ih₁ ih₂ =>
      right; cases ih₁ (by rfl)
      -- t₁이 값인 경우
      case _ ht₁ =>
        cases ih₂ (by rfl)
        -- t₂가 값인 경우
        case _ ht₂ =>
          apply canonical_forms_nat at h₁
          apply canonical_forms_nat at h₂
          let ⟨n₁, h₁⟩ := h₁ ht₁
          let ⟨n₂, h₂⟩ := h₂ ht₂
          exists (Tm.const (n₁ * n₂)); simp [h₁, h₂]
          apply_rules using ExtStlcEval
        -- t₂가 값이 아닌 경우
        case _ ht₂ =>
          obtain ⟨t₂', ht₂⟩ := ht₂
          exists <{t₁ * t₂'}>; apply_rules using ExtStlcEval
      -- t₁이 값이 아닌 경우
      case _ ht₁ =>
        obtain ⟨t₁', ht₁⟩ := ht₁
        exists <{t₁' * t₂}>; apply_rules using ExtStlcEval
    | ite0 Γ t₁ t₂ t₃ τ h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
      right; cases ih₁ (by rfl)
      -- t₁이 값인 경우
      case _ ht₁ =>
        apply canonical_forms_nat at h₁
        let ⟨n₁, h₁⟩ := h₁ ht₁
        rw [h₁]; cases n₁
        · exists t₂; apply_rules using ExtStlcEval
        · exists t₃; apply_rules using ExtStlcEval
      -- t₁이 값이 아닌 경우
      case _ ht₁ =>
        obtain ⟨t₁', ht₁⟩ := ht₁
        exists <{if0 t₁' then t₂ else t₃}>
        apply_rules using ExtStlcEval
    | sumInl Γ t₁ τ₁ τ₂ h ih =>
      cases ih (by rfl)
      -- t₁이 값인 경우
      case _ ht₁ =>
        left; apply_rules using ExtStlcEval
      -- t₁이 값이 아닌 경우
      case _ ht₁ =>
        obtain ⟨t₁', ht₁⟩ := ht₁
        right; exists <{inl τ₂ t₁'}>; apply_rules using ExtStlcEval
    | sumInr Γ t₂ τ₁ τ₂ h ih =>
      cases ih (by rfl)
      -- t₁이 값인 경우
      case _ ht₁ =>
        left; apply_rules using ExtStlcEval
      -- t₁이 값이 아닌 경우
      case _ ht₁ =>
        obtain ⟨t₂', ht₁⟩ := ht₁
        right; exists <{inr τ₁ t₂'}>; apply_rules using ExtStlcEval
    | sumCase Γ x₁ x₂ τ₁ τ₂ τ₃ t t₁ t₂ h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
      right; cases ih₁ (by rfl)
      -- t₁이 값인 경우
      case _ ht =>
        apply canonical_forms_sum at h₁
        obtain ⟨v, hv, hl | hr⟩ := h₁ ht
        · rw [hl]; exists <{ [x₁ := v] t₁ }>
          apply_rules using ExtStlcEval
        · rw [hr]; exists <{ [x₂ := v] t₂ }>
          apply_rules using ExtStlcEval
      -- t₁이 값이 아닌 경우
      case _ ht =>
        obtain ⟨t', ht⟩ := ht
        exists <{case t' of inl x₁ => t₁ | inr x₂ => t₂}>
        apply_rules using ExtStlcEval
    | listCons Γ t₁ t₂ τ₁ h₁ h₂ ih₁ ih₂ =>
      cases ih₁ (by rfl)
      -- t₁이 값인 경우
      case _ ht₁ =>
        cases ih₂ (by rfl)
        -- t₂가 값인 경우
        case _ ht₂ =>
          left; apply_rules using ExtStlcEval
        -- t₂가 값이 아닌 경우
        case _ ht₂ =>
          obtain ⟨t₂', ht₂⟩ := ht₂
          right; exists <{t₁ :: t₂'}>; apply_rules using ExtStlcEval
      -- t₁이 값이 아닌 경우
      case _ ht₁ =>
        obtain ⟨t₁', ht₁⟩ := ht₁
        right; exists <{t₁' :: t₂}>; apply_rules using ExtStlcEval
    | listCase Γ t₁ t₂ t₃ x₁ x₂ τ₁ τ₂ h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
        right; cases ih₁ (by rfl)
        -- t₁이 값인 경우
        case _ ht =>
          apply canonical_forms_list at h₁
          obtain hnil | ⟨v₁, v₂, hv₁, hv₂, h⟩ := h₁ ht
          · rw [hnil]; exists t₂; apply_rules using ExtStlcEval
          · rw [h]; exists <{ [x₂ := v₂] [x₁ := v₁] t₃ }>; apply_rules using ExtStlcEval
        -- t₁이 값이 아닌 경우
        case _ ht =>
          obtain ⟨t', ht⟩ := ht
          exists <{case t' of nil => t₂ | x₁ :: x₂ => t₃}>; apply_rules using ExtStlcEval
    -- 증명을 완성한다.
    -- FILL IN HERE

/-!
### 약화

자동화 덕분에 약화 정리의 증명은 원래 STLC의 자동화된 증명 `weakening'`과 같다. `apply_rules`에 넘기는
규칙 집합만 `ExtStlcTyping`으로 바뀐다.
-/

theorem weakening {Γ Γ' : Context} {t : Tm} {τ : Ty}
    (hi : Γ ⊆ Γ')
    (ht : <{ Γ ⊢ t ⦂ τ }>) :
    <{ Γ' ⊢ t ⦂ τ }> := by
  induction ht generalizing Γ' with
    (apply_rules [PartialMap.update_subset] using ExtStlcTyping)

theorem weakening_empty {Γ : Context} {t : Tm} {τ : Ty}
    (ht : <{ ∅ ⊢ t ⦂ τ }>) :
    <{ Γ ⊢ t ⦂ τ }> := by
  apply weakening (Γ := ∅)
  · intros x b contra
    contradiction
  · assumption

/-!
### 치환 보조정리

#### 연습문제: 별 2개, 표준 (STLCExtended.substitution_preserves_typing)

`substitution_preserves_typing`의 증명을 완성한다.

*증명*. `Γ`와 `τ`를 일반화한 채 항 `t`에 대한 귀납법을 쓴다. 각 경우에 `ht`를 어떻게 유도했는지
살펴본다. 대부분의 경우는 귀납 가설에서 바로 따라온다. 예외는 `var`와, `abs`, `sumCase`,
`listCase`처럼 변수를 바인딩하는 형식이다. 이 경우에는 변수 사이의 관계를 따져야 해서 자동으로
풀리지 않는다. 바인딩되는 변수마다 `x`와 같은지에 따라 경우를 나누고 `PartialMap.update_shadow`나
`PartialMap.update_permute`로 문맥을 정리한다. `var`와 `abs`의 증명은 STLC에서와 비슷하다. 자세한
설명은 StlcProp 장을 참고하자.
-/

theorem substitution_preserves_typing (Γ : Context) (x : String)
    (τ₁ : Ty) (t v : Tm) (τ : Ty)
    (ht : <{ x ↦ τ₁ ; Γ ⊢ t ⦂ τ }>)
    (hv : <{ ∅ ⊢ v ⦂ τ₁ }>) :
    <{ Γ ⊢ [x := v] t ⦂ τ }> := by
  sorry

/-!
### 보존성

#### 연습문제: 별 3개, 표준 (STLCExtended.preservation)

`preservation`의 증명을 완성해 보자.

*증명*. 주어진 타이핑 유도에 대한 귀납법을 사용한다. `var`, `abs`를 비롯한 여러 경우에서는 모순이
나오거나 귀납 가설에서 결론이 따라오며, `with` 뒤의 전술이 이를 처리한다. 따로 살펴볼 만한 경우만
적었다. 환원 단계에서 치환이 일어나는 경우에는 `substitution_preserves_typing`이 필요하다. 자세한
설명은 StlcProp 장을 참고하자.
-/

theorem preservation (t t' : Tm) (τ : Ty)
    (ht : <{ ∅ ⊢ t ⦂ τ }>)
    (he : t ⟶ t') :
    <{ ∅ ⊢ t' ⦂ τ }> := by

    generalize heq : (∅ : Context) = Γ at ht
    induction ht generalizing t' with (subst_vars; first
      -- `t`가 한 단계 진행하지 않는 경우의 목표를 해결한다.
      | inversion he <;> constructor <;> simp_all; done
      | try (inversion he; apply_rules using ExtStlcTyping; done))
    | app Γ τ₁ τ₂ t₁ t₂ h₁ h₂ ih₁ ih₂ =>
      inversion he with (try (constructor <;> apply_rules; done))
      | appAbs _ h =>
          apply substitution_preserves_typing (τ₁:=τ₂)
          · inversion h₁; assumption
          · simp_all
    | ite0 Γ t₁ t₂ t₃ τ h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
      inversion he <;> first
      | constructor <;> simp_all
      | simp_all
    | sumCase Γ x₁ x₂ τ₁ τ₂ τ₃ t t₁ t₂ h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
      inversion he with
      | sumCase => constructor <;> apply_rules
      | sumCaseInl =>
        apply substitution_preserves_typing (τ₁:=τ₁)
        assumption
        inversion h₁; trivial
      | sumCaseInr =>
        apply substitution_preserves_typing (τ₁:=τ₂)
        assumption
        inversion h₁; trivial
    | listCase Γ t₁ t₂ t₃ x₁ x₂ τ₁ τ₂ h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
      inversion he with
      | listCase₁ => constructor <;> apply_rules
      | listCaseNil => trivial
      | listCaseCons =>
        apply substitution_preserves_typing (τ₁:= <{[ τ₁ ]}>)
        apply substitution_preserves_typing (τ₁:=τ₁)
        assumption
        inversion h₁; trivial
        inversion h₁; trivial
    -- 증명을 완성한다.
    -- FILL IN HERE

end StlcExtended
