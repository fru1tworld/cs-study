import Std

/-!
# 커리-하워드 대응의 형식화
-/

namespace LF.CurryHoward

/-!
ProofObjects 장에서는 Lean의 전술이 증명 객체를 만든다는 사실을 배웠다. 증명 객체는 증거를 다루는 항이며,
평범한 Lean 프로그램과 같은 언어로 작성된다. 전술을 한 단계 적용할 때마다 프로그램의 한 부분이 만들어진다.
증명이 끝나면 하나의 항이 완성되며, 그 항의 타입이 바로 증명한 명제다. 이런 의미에서 정리를 증명하는 일은
논리적으로 추론하는 일이면서 동시에 프로그램을 작성하는 일이기도 하다.
-/

theorem imp_self' (P : Prop) : P → P := by
  intro h
  exact h

#print imp_self'
-- ==> theorem LF.CurryHoward.imp_self' : ∀ (P : Prop), P → P :=
--     fun P h => h

/-!
여기서 한 걸음 더 나아가 보자. 어떤 명제의 증명은 가정의 증거를 받아 결론의 증거로 바꾸는 프로그램으로 이해할
수 있다. 함수가 입력을 받아 출력으로 바꾸는 것과 같다. 이렇게 보면 프로그램은 증명에, 프로그램의 타입은 명제에
해당한다. 프로그램과 증명, 타입과 명제 사이의 이런 관계가 커리-하워드 대응의 핵심이다.

이 장에서는 그 대응을 정확히 기술한다. 이를 위해 Lean 안에 논리를 위한 증명 체계와 프로그램을 위한 타입 체계를
직접 정의한다. 이렇게 하면 Lean에 내장된 논리와 타입 체계에 기대지 않고 두 체계의 관계를 살펴볼 수 있다. 먼저
프로그램에 타입을 부여할 수 있으면 그 타입을 명제로 옮길 수 있고, 옮긴 명제를 대응하는 증명 체계에서 증명할 수
있음을 보인다. 다시 말해 타입을 유도하는 과정을 일정한 절차에 따라 논리 증명으로 바꿀 수 있다. 반대 방향도
보인다. 명제를 증명할 수 있으면 그 명제에 대응하는 타입을 갖는 프로그램이 존재한다. 프로그램과 증명이 양방향으로
대응하는 것이다. Lean에서처럼 프로그램 자체가 증명 객체가 되며, 여기서는 그 관계를 명시적으로 형식화한다.

이 대응이 흥미로운 이유는 무엇일까? 논리와 프로그래밍이 닮아 보이는 데에는 근본적인 이유가 있다. 같은 구조를 서로
다른 두 관점에서 보고 있기 때문이다. 논리 연결자는 프로그램을 구성하는 구문에 대응하고, 증명은 실행할 수 있는
프로그램에 대응한다. 따라서 올바른 프로그램을 작성하는 것은 정리를 증명하는 한 방법이고, 정리를 증명하는 것은
프로그램을 만드는 한 방법이다. 둘을 연결하면 Lean 같은 시스템이 왜 그렇게 작동하는지 이해할 수 있다. 프로그래밍
언어와 정형 검증의 여러 현대적 아이디어도 이 연결에 바탕을 둔다.

다만 Lean은 둘 사이에 선을 하나 긋는다. 명제는 `Prop`에, 데이터의 타입은 `Type`에 속하며, 프로그램을 컴파일할 때
증명은 지워진다. 이 점은 장의 끝 무렵에 다시 살펴본다.

이 대응을 처음 발견한 사람은 1930년대에 조합 논리를 연구하던 Haskell B. Curry였다. 1969년 William A. Howard는
이를 다른 논리 체계인 시퀀트 계산에 적용하고, 계산이 증명의 단순화에 대응한다는 점까지 보였다. 1970년대에 Per
Martin-Löf는 이러한 연결을 바탕으로 구성적 타입 이론을 발전시켰다. Lean이 기반하는 타입 이론도 이 이론의 흐름을
잇는다. 이 장은 [Sørensen and Urzyczyn 2006]의 설명을 따른다(Bib 장 참고).

먼저 함의를 중심으로 이 대응을 살펴보고, 뒤에서 논리곱과 논리합을 추가한다.
-/

namespace Implicational

/-!
## 논리

지금까지는 Lean을 써서 논리를 다뤘다. 논리곱과 논리합 같은 연결자는 Lean이 정의한 대로 사용했고, 증명을 구성할
때도 Lean의 규칙을 따랐다. 이제 대응을 정확히 기술하려면 논리를 Lean 안에 정의해야 한다. 명제의 구문은 귀납
타입으로 정의하고, 증명 규칙은 귀납적으로 정의한 명제로 나타낸다.

여기서 형식화할 논리는 구성적 명제 논리다. 한정자가 없으므로 명제 논리이고, Logic 장에서 살펴본 것처럼 배중률이나
그와 동치인 공리를 포함하지 않으므로 구성적이다. Lean 자체에서는 공리 `Classical.choice`에서 이끌어 낸 정리
`Classical.em`으로 배중률을 쓸 수 있지만, 여기서 정의하는 논리에는 그런 규칙이 없다.

### 명제

먼저 명제를 모델링한다. Lean의 `Prop`과 헷갈리지 않게 타입의 이름은 `Formula`로 한다.

  - 원자는 Lean에서 익숙하게 보았던 `P : Prop`의 `P`와 같은 원자 명제다. 원자 명제의 이름은 Lean의 `String`으로
    나타낸다.
  - 함의 `implies p q`는 익숙한 `P → Q`다.
  - 모순을 나타내는 명제에는 `bot`이라는 이름을 붙인다. 바닥(bottom)에서 온 이름이다.
-/

inductive Formula where
  | atom (name : String)
  | implies (p q : Formula)
  | bot
  deriving DecidableEq

/-!
이제 앞서 정의한 명제를 이용해 부정과 참을 정의할 수 있다.
-/

def neg (p : Formula) := p.implies .bot
def truth : Formula := .implies .bot .bot

/-!
다음은 명제의 몇 가지 예다. 각각 `P → P`, `P → Q → P`, `(P → Q → R) → (P → Q) → P → R`을 나타낸다.
-/

open Formula
def ex_P := implies (atom "P") (atom "P")
def ex_PQ := implies (atom "P") (implies (atom "Q") (atom "P"))
def ex_PQR := implies (implies (atom "P") (implies (atom "Q") (atom "R")))
    (implies (implies (atom "P") (atom "Q")) (implies (atom "P") (atom "R")))

/-!
### 증명

증명이란 무엇이며, 어떤 기준으로 증명의 옳고 그름을 가릴까? 형식 논리에서 증명 체계는 올바른 증명을 구성하는
방법을 정한 공리와 추론 규칙의 모음이다. 여기서는 자연 연역이라는 증명 체계를 사용한다. 이 체계의 바탕이 되는
증명 가능성 관계는 주어진 가정들로부터 어떤 명제를 증명할 수 있는지를 나타낸다.

증명 가능성 관계는 `A ⊢ p`로 쓴다. `p`는 명제이고, `A`는 가정으로 삼은 명제들의 집합이다. 턴스타일 기호 `⊢`를 넣은
식 전체는 “가정 `A`로부터 `p`를 증명할 수 있다”라고 읽는다. Lean의 Infoview에서도 같은 기호로 문맥과 목표를
구분한다. 이 관계는 다음 추론 규칙으로 정의한다. 규칙에서 `A, p`는 `A`와 `{p}`의 합집합을 뜻한다.

```
        -------------------- (hyp)
              A, p ⊢ p

              A, p ⊢ q
        -------------------- (intro)
             A ⊢ p → q

        A ⊢ p → q     A ⊢ p
        -------------------- (elim)
              A ⊢ q

              A ⊢ bot
        -------------------- (absurd)
               A ⊢ p
```

각 규칙은 다음과 같이 해석할 수 있다.

  - `hyp`(공리). 가정에 `p`가 들어 있으면 `p`를 증명할 수 있다. 흔히 “`p`는 가정에 의해 성립한다”라고 하는 경우다.
  - `intro`(함의 도입). 가정 `A, p`로부터 `q`를 증명할 수 있으면 가정 `A`로부터 `p → q`를 증명할 수 있다. 곧
    `p → q`의 증명은 `p`라는 가정을 `q`의 증명으로 바꾸는 방법이다. ‘도입’이라는 이름은 전제에 없던 함의 연결자
    `→`가 결론에 도입된다는 데서 왔다.
  - `elim`(함의 제거). `A`로부터 `p → q`와 `p`를 각각 증명할 수 있으면 `A`로부터 `q`를 증명할 수 있다. `p`라는 가정을
    `q`의 증명으로 바꾸는 방법도 있고 `p`의 증명도 있으니, 둘을 결합해 `q`의 증명을 얻는다. ‘제거’라는 이름은 전제에
    있던 `→`가 결론에서 제거된다는 데서 왔다. 이 규칙은 흔히 전건 긍정법(modus ponens)이라고 부른다.
  - `absurd`(거짓 제거). `A`로부터 `bot`을 증명할 수 있으면 가정 집합 `A`에는 모순이 있다. 따라서 임의의 명제 `p`를
    비롯해 어떤 명제든 `A`로부터 증명할 수 있다. 이것이 폭발 원리(ex falso quodlibet)다. 거짓을 도입하는 추론 규칙이
    없다는 점에도 주목하자. 일관된 가정 집합에서는 `bot`을 증명할 수 없어야 하기 때문이다.

이 자연 연역의 추론 규칙은 Lean에서 어렵지 않게 형식화할 수 있다. 가정들의 집합은 지금까지 자주 다뤄 익숙한 리스트로
표현하면 편리하다. 아래에 나오는 변수 `p`, `q`, `a`는 따로 선언하지 않았다. Lean이 각 생성자에 암시적 인수로 알아서
추가한다.
-/

inductive Provable : List Formula → Formula → Prop where
  | hyp : p ∈ a → Provable a p
  | intro : Provable (p::a) q → Provable a (.implies p q)
  | elim : Provable a (.implies p q) → Provable a p → Provable a q
  | absurd : Provable a .bot → Provable a p

/-!
다음 예제에서 이 증명 체계를 사용해 보자. 종이에 쓰면 유도 과정은 다음과 같다.

```
         ------------- (hyp)              ------------------ (hyp)
             P ⊢ P                             P, Q ⊢ P
         ------------- (intro)            ------------------ (intro)
           ⊢ P → P                            P ⊢ Q → P
                                          ------------------ (intro)
                                            ⊢ P → Q → P
```

아래의 증명 항은 유도 과정을 밑에서부터 읽은 모양과 똑같다. 남은 일은 명제가 가정 리스트에 들어 있음을 보이는 것이다.
`Formula`에 `DecidableEq`를 유도해 두었으므로, 구체적인 리스트에 들어 있는지는 Lean이 계산으로 판정할 수 있다.
`by decide`가 그 일을 한다.
-/

theorem ex_P_provable : Provable [] ex_P := .intro (.hyp (by decide))
theorem ex_PQ_provable : Provable [] ex_PQ := .intro (.intro (.hyp (by decide)))

/-!
다음은 `elim`을 사용하는 예다.

```
    ------------------ (hyp)      -------------- (hyp)
    P → Q, P ⊢ P → Q              P → Q, P ⊢ P
    -------------------------------------------- (elim)
                   P → Q, P ⊢ Q
```

이번에는 이름 `p`와 `q`가 변수지만 리스트에서의 위치는 알고 있다. 그래서 원소가 들어 있다는 증거를 직접 줄 수 있다.
`List.Mem.head _`는 그 원소가 맨 앞에 있다는 증거이고, `List.Mem.tail _ h`는 `h`가 보이듯 나머지 리스트에 들어 있다는
증거다.
-/

theorem ex_mp (p q : String) :
    Provable [implies (atom p) (atom q), atom p] (atom q) :=
  .elim (.hyp (List.Mem.head _)) (.hyp (.tail _ (.head _)))

/-!
`hyp` 규칙을 적용할 때마다 원소가 들어 있음을 증명하는 일은 금세 번거로워진다. 다음과 같이 간단한 사용자 정의 전술을
작성하면 이 과정을 자동화할 수 있다. `Provable.hyp`를 적용하고 원소가 들어 있다는 증명은 `simp`에 맡기는 매크로다. 전술을
직접 정의하는 방법은 Auto 장 또는 AltAuto 장에서 설명한다.
-/

local macro "by_assumption" : tactic => `(tactic| exact Provable.hyp (by simp))

theorem in_assumptions : Provable [atom "P"] (atom "P") := by by_assumption

/-!
명제가 가정에 없으면 전술은 실패한다. 예를 들어 다음은 받아들여지지 않는다. `simp`가 원소가 들어 있다는 주장을 `False`로
줄이고, Lean은 풀리지 않은 목표 `⊢ False`를 보고한다.
-/

#check_failure (show Provable [atom "Q"] (atom "P") from by by_assumption)

/-!
이 전술을 쓰면 첫 번째 예를 다음처럼 다시 증명할 수 있다.
-/

theorem ex_P_provable' : Provable [] ex_P := by
  apply Provable.intro
  by_assumption

/-!
#### 연습문제: 별 2개, 표준 (ex_PQR_provable)

앞서 세 번째 예로 든 명제를 증명할 수 있음을 보인다. 먼저 준비 단계로 그에 해당하는 명제를 Lean 자체의 논리에서 증명해
보자.
-/

theorem ex_PQR_provable_lean (P Q R : Prop) : (P → Q → R) → (P → Q) → P → R := by sorry

/-!
이어서 자연 연역으로 같은 명제를 증명한다.

먼저 종이에 추론 규칙을 적용해 유도 과정을 그려 보자. 관건은 `Provable.elim`을 적용할 때마다 어떤 명제를 대입해야 하는지
찾는 것이다. 전제 `p`는 규칙의 결론에 나타나지 않으므로 `apply Provable.elim (p := atom "P")`처럼 이름으로 지정하는 편이
좋다.
-/

theorem ex_PQR_provable_nd : Provable [] ex_PQR := by sorry

/-!
#### 연습문제: 별 3개, 표준 (more_provable_propositions)

다음 명제들을 각각 증명한다. 마지막 명제의 `neg`는 정의이고 `simp`가 스스로 펼치지 않는다. `by_assumption`을 쓰려면
`unfold neg`로 시작한다.
-/

theorem implies_trans (p q r : String) : Provable []
    (implies (implies (atom p) (atom q)) (implies (implies (atom q) (atom r)) (implies (atom p) (atom r)))) := by sorry
theorem exfalso_quodlibet (p : String) : Provable [] (implies bot (atom p)) := by sorry
theorem contrapositive (p q : String) : Provable []
    (implies (implies (atom p) (atom q)) (implies (neg (atom q)) (neg (atom p)))) := by sorry

/-!
## 프로그램

앞에서 Lean 안에 논리를 정의했듯이, 이번에는 Lean 안에 프로그래밍 언어를 정의한다. 프로그램의 구문은 귀납 타입으로
모델링하고, 타입 검사는 귀납적으로 정의한 명제로 표현한다.

여기서 형식화할 언어는 단순 타입 순수 람다 계산이다. 프로그램은 변수, 함수, 함수 적용만으로 구성되지만, 이 작은
언어로도 함수형 프로그래밍의 핵심을 표현할 수 있다. 이 정도로 단순한 언어를 사용하면 프로그램과 증명의 대응을 명료하게
서술하고 엄밀하게 증명할 수 있다. 이 계산은 타입이 있는 함수형 언어의 기본 구조를 이미 담고 있으므로, 여기서 얻는 결과는
훨씬 넓은 범위에 적용된다.

### 구문

먼저 프로그램의 타입을 모델링한다. Lean의 `Type`과 헷갈리지 않도록 `Ty`라고 부른다.

  - 타입 변수는 아직 정해지지 않은 타입을 나타낸다. Lean에서 다형 리스트를 정의할 때 사용한 `α : Type`의 `α`가 그
    예다. 여기서도 식별자로 Lean의 `String`을 쓴다.
  - 화살표는 Lean의 `α → β`와 같은 함수 타입을 나타낸다.
-/

inductive Ty where
  | tvar (name : String)
  | arrow (dom cod : Ty)
  deriving DecidableEq

/-!
이어서 프로그램의 식, 곧 항을 모델링한다.

  - 보통의 프로그래밍 언어처럼 변수가 있다.
  - 함수, 곧 추상화는 Lean의 `fun (x : t) => e`와 같다. 변수 하나를 바인딩하면서 그 타입을 명시하고, 식 하나를 본문으로
    삼는다.
  - 적용은 Lean의 `f e`처럼 함수를 인자에 적용하는 식이다.
-/

inductive Expr where
  | var (name : String)
  | abs (name : String) (ty : Ty) (body : Expr)
  | app (f arg : Expr)

/-!
다음은 이 언어로 작성한 프로그램들이다. Lean 표기로 쓰면 다음과 같다.

```
e_I    fun (x : T) => x
e_K    fun (x : T) (y : U) => x
e_S    fun (x : T → U → V) (y : T → U) (z : T) => x z (y z)
```
-/

open Expr Ty
def e_I : Expr := abs "x" (tvar "T") (var "x")
def e_K : Expr := abs "x" (tvar "T") (abs "y" (tvar "U") (var "x"))
def e_S : Expr :=
  abs "x" (arrow (tvar "T") (arrow (tvar "U") (tvar "V")))
    (abs "y" (arrow (tvar "T") (tvar "U"))
      (abs "z" (tvar "T") (app (app (var "x") (var "z")) (app (var "y") (var "z")))))

/-!
### 타입 검사

타입 체계는 프로그램에 올바른 타입을 부여할 수 있는지 판단하는 공리와 추론 규칙의 모음이다. 이 작은 언어에서는 `abs`
구문에 바인딩할 변수의 타입을 명시하므로 타입 체계를 만들기가 비교적 쉽다. 특히 타입을 추론할 필요가 없다.

타입 체계의 기초는 `E ⊢ e : t`로 쓰는 타입 부여 관계다. `e`는 식, `t`는 타입이고, `E`는 변수의 타입을 기록하는 타입
환경이다. 콜론은 평소처럼 “타입이 …이다”라고 읽는다.

타입 환경은 식별자와 타입을 연결하는 부분 맵으로 볼 수 있다. `E, x:t`는 `E`에 있던 모든 바인딩과 `x`를 `t`에 연결하는
바인딩을 함께 담은 맵을 뜻한다. 이 표기에서는 `x`가 `E`에 이미 바인딩되어 있지 않다고 가정한다. 필요하면 변수 이름을
바꿀 수 있으므로 일반성을 잃지 않는다.

타입 부여 관계를 다음 추론 규칙으로 정의한다.

```
        --------------------------------- (var)
                E, x : t ⊢ x : t

               E, x : t ⊢ e : u
        --------------------------------- (abs)
         E ⊢ fun (x : t) => e : t → u

          E ⊢ f : t → u      E ⊢ e : t
        --------------------------------- (app)
                  E ⊢ f e : u
```

각 규칙은 다음과 같이 해석할 수 있다.

  - `var`. 타입 환경이 `x`를 `t`에 연결한다면 그 환경에서 `x`의 타입은 `t`다.
  - `abs`. `x`를 `t`에 연결한 타입 환경에서 `e`의 타입이 `u`라면, `x`를 추상화해 만든 함수 `fun (x : t) => e`의 타입은
    `t → u`다.
  - `app`. `f`가 타입 `t → u`의 함수이고 `e`의 타입이 `t`라면, `f`를 입력 `e`에 적용한 결과의 타입은 `u`다.

부분 맵은 간단히 연관 리스트로 표현한다. 연관 리스트는 쌍들의 리스트이며, 각 쌍의 첫 번째 원소는 키, 두 번째 원소는 그
키에 연결된 값이다. 여기서는 간결성을 위해 중복 키를 막는 검사를 생략한다.
-/

abbrev TEnv := List (String × Ty)

/-!
이 타입 체계의 추론 규칙은 Lean에서 다음과 같이 형식화할 수 있다. `TEnv`를 정의할 때 쓴 `abbrev`는 Lean이 자유롭게
펼치는 정의다. 그래서 리스트 연산과 전술을 `TEnv`에도 보통 리스트처럼 쓸 수 있다.
-/

inductive HasType : TEnv → Expr → Ty → Prop where
  | var : (x,t) ∈ env → HasType env (.var x) t
  | abs : HasType ((x,t)::env) e u → HasType env (.abs x t e) (.arrow t u)
  | app : HasType env f (.arrow t u) → HasType env e t → HasType env (.app f e) u

/-!
앞에서 예로 든 프로그램에는 모두 타입을 부여할 수 있다. 처음 둘의 유도 과정은 다음과 같다.

```
        ------------------------------- (var)
                 x : T ⊢ x : T
        ------------------------------- (abs)
          ⊢ fun (x : T) => x : T → T

        ------------------------------------------------ (var)
                      x : T, y : U ⊢ x : T
        ------------------------------------------------ (abs)
               x : T ⊢ fun (y : U) => x : U → T
        ------------------------------------------------ (abs)
         ⊢ fun (x : T) => fun (y : U) => x : T → U → T
```
-/

theorem e_I_typable : HasType [] e_I (.arrow (.tvar "T") (.tvar "T")) := .abs (.var (by decide))
theorem e_K_typable : HasType [] e_K (.arrow (.tvar "T") (.arrow (.tvar "U") (.tvar "T"))) :=
  .abs (.abs (.var (by decide)))

/-!
앞서 정의한 `by_assumption` 전술이 타입 환경에서도 동작하도록 확장할 수 있다. 전술 매크로는 전개 방법을 여러 개 가질 수
있고, Lean은 하나가 성공할 때까지 차례로 시도한다. `macro_rules` 명령으로 새 전개를 추가한다.
-/

local macro_rules
  | `(tactic| by_assumption) => `(tactic| exact HasType.var (by simp))

example : HasType [] e_K (.arrow (.tvar "T") (.arrow (.tvar "U") (.tvar "T"))) := by
  apply HasType.abs
  apply HasType.abs
  by_assumption

/-!
#### 연습문제: 별 2개, 표준 (e_S_typable)

앞에서 세 번째로 제시한 프로그램에 타입을 부여할 수 있음을 보인다. 먼저 종이에 증명 트리를 그려 보면 도움이 된다.
`Provable.elim`에서처럼, 적용 규칙을 쓸 때는 `apply HasType.app (t := tvar "T")`와 같이 인자의 타입을 지정하면 편하다.
-/

theorem e_S_typable :
    HasType [] e_S (arrow (arrow (tvar "T") (arrow (tvar "U") (tvar "V")))
      (arrow (arrow (tvar "T") (tvar "U")) (arrow (tvar "T") (tvar "V")))) := by sorry

/-!
#### 연습문제: 별 3개, 표준 (more_typable_programs)

처음 두 정리에서는 주어진 프로그램의 타입을 찾아야 하고, 마지막 정리에서는 주어진 타입을 갖는 프로그램을 찾아야 한다.
종이에 답을 구한 다음 `exists`로 제시한다.
-/

def prog_B : Expr :=
  abs "g" (arrow (tvar "Y") (tvar "Z")) (abs "f" (arrow (tvar "X") (tvar "Y"))
    (abs "x" (tvar "X") (app (var "g") (app (var "f") (var "x")))))
theorem prog_B_typable : ∃ t, HasType [] prog_B t := by sorry
def prog_C : Expr :=
  abs "f" (arrow (tvar "X") (arrow (tvar "Y") (tvar "Z"))) (abs "y" (tvar "Y")
    (abs "x" (tvar "X") (app (app (var "f") (var "x")) (var "y"))))
theorem prog_C_typable : ∃ t, HasType [] prog_C t := by sorry
def prog_W_type := arrow (arrow (tvar "X") (arrow (tvar "X") (tvar "Y"))) (arrow (tvar "X") (tvar "Y"))
theorem prog_W_typable : ∃ e, HasType [] e prog_W_type := by sorry

/-!
## 대응

증명 가능성과 타입 부여 가능성을 형식화했으니 이제 커리-하워드 대응을 정확하게 기술할 수 있다. 두 개념이 어떻게
닮았는지 비유하는 데서 나아가 증명 체계와 타입 체계의 추론 규칙을 직접 비교해 보자.

각 논리 규칙에는 그에 대응하는 타입 규칙이 있다. 타입을 유도하는 과정은 증명을 유도하는 과정에 계산에 관한 정보가
더해진 것으로 볼 수 있다. 두 체계의 규칙을 나란히 놓고, 같은 구조가 어떻게 나타나는지 살펴보자.

### 화살표 제거

먼저 함수 타입의 화살표와 함의의 화살표를 제거하는 규칙을 살펴보자.

```
        E ⊢ f : t → u         E ⊢ e : t
        ------------------------------- (app)
                 E ⊢ f e : u

            A ⊢ p → q         A ⊢ p
        ------------------------------- (elim)
                    A ⊢ q
```

`app`의 각 판단에서 턴스타일 `⊢` 바로 뒤부터 콜론까지 지워 보자. 턴스타일은 남기고 콜론은 지운다.

```
            E ⊢ t → u         E ⊢ t
        ------------------------------- (app, erased)
                    E ⊢ u

            A ⊢ p → q         A ⊢ p
        ------------------------------- (elim)
                    A ⊢ q
```

지우고 난 규칙은 더 이상 올바른 타입 규칙의 형태를 갖추지 않더라도 `elim`과 정확히 같은 모양이다. 우연히 닮은 것이
아니다.

함의를 변환으로 볼 수 있다는 점을 떠올려 보자. 함의는 `p`의 증명을 받아 `q`의 증명으로 바꾼다. 화살표 타입도
마찬가지다. 타입 `t`의 입력을 받아 타입 `u`의 출력으로 바꾼다.

따라서 타입 규칙 `app`은 증명 규칙 `elim`과 같은 원리를 표현한다. 여기에 실제로 변환을 수행하는 코드 `f`가 추가되어
있다.

### 화살표 도입

두 번째로 화살표를 도입하는 규칙을 살펴보자.

```
               E, x : t ⊢ e : u
        ------------------------------- (abs)
         E ⊢ fun (x : t) => e : t → u

                   A, p ⊢ q
        ------------------------------- (intro)
                  A ⊢ p → q
```

앞에서처럼 `abs`에서 프로그램 부분을 지우면 `intro`와 모양이 같은 규칙이 남는다.

```
                   E, t ⊢ u
        ------------------------------- (abs, erased)
                  E ⊢ t → u

                   A, p ⊢ q
        ------------------------------- (intro)
                  A ⊢ p → q
```

여기에도 같은 이유가 있다. 두 규칙 모두 변환을 만드는 방법을 설명한다. 한쪽에서는 함의를 만들고 다른 쪽에서는 함수를
만든다. 타입 규칙 `abs`에서는 그 변환을 구현하는 코드 `fun (x : t) => e`까지 명시한다.

### 가정

세 번째이자 마지막으로, 가정을 사용하는 규칙과 타입 규칙에서 프로그램을 지운 결과를 살펴보자.

```
        ----------------- (var)
        E, x : t ⊢ x : t

        ----------------- (var, erased)
            E, t ⊢ t

        ----------------- (hyp)
            A, p ⊢ p
```

여기서도 프로그램을 지운 `var`는 그에 대응하는 논리 규칙 `hyp`와 모양이 정확히 같다. 둘 다 가정을 근거로 추론한다는
같은 원리를 표현한다.

### 대응의 증명

앞에서 타입 규칙의 프로그램 부분을 지우면 사실상 증명 규칙이 남는다는 점을 확인했다. 따라서 어떤 프로그램의 타입을
유도하는 과정은 그에 대응하는 명제를 증명하는 과정도 제공한다.

예를 들어 다음은 한 프로그램에 타입 `X → (Y → X)`를 부여하는 유도 과정이다.

```
        --------------------------------------------------- (var)
                       x : X, y : Y ⊢ x : X
        --------------------------------------------------- (abs)
                 x : X ⊢ fun (y : Y) => x : Y → X
        --------------------------------------------------- (abs)
        ⊢ fun (x : X) => (fun (y : Y) => x) : X → (Y → X)
```

이 유도 과정에서 코드를 지우면 `X → (Y → X)`가 증명 가능함을 보이는 유도 과정이 남는다.

```
        ---------------- (hyp)
            X, Y ⊢ X
        ---------------- (intro)
           X ⊢ Y → X
        ---------------- (intro)
         ⊢ X → (Y → X)
```

따라서 논리의 증명 규칙과 타입 규칙은 다음과 같이 대응한다.

| `Provable` | `HasType` |
| --- | --- |
| `hyp` | `var` |
| `intro` | `abs` |
| `elim` | `app` |

여기에서 논리 연결자와 프로그래밍 언어 기능 사이의 대응도 얻는다.

  - 가정은 프로그램 변수에 대응한다.
  - 명제 변수는 타입 변수에 대응한다.
  - 함의는 함수와 함수 적용에 대응한다.

다만 타입과 명제를 나타내는 자료 구조에는 약간의 차이가 있다. 다음 함수를 사용하면 타입을 명제로 바꿀 수 있다.
-/

def proposition_of_type : Ty → Formula
  | .tvar s => .atom s
  | .arrow a b => .implies (proposition_of_type a) (proposition_of_type b)

example : proposition_of_type (arrow (tvar "X") (arrow (tvar "Y") (tvar "X"))) =
    implies (atom "X") (implies (atom "Y") (atom "X")) := rfl

/-!
이 함수를 이용해 타입 환경도 가정의 리스트로 바꿀 수 있다.
-/

def assumptions_of_tenv (env : TEnv) := env.map (fun v => proposition_of_type v.2)

example : assumptions_of_tenv [("x", tvar "X"), ("y", tvar "Y")] = [atom "X", atom "Y"] := rfl

/-!
#### 연습문제: 별 2개, 표준 (in_snd)

다음 보조정리는 아래의 주정리를 증명할 때 쓰인다. 힌트: `l`에 대한 귀납법을 사용한다.
-/

theorem in_snd {x : α} {y : β} (f : β → γ) (l : List (α × β)) :
    (x,y) ∈ l → f y ∈ (l.map Prod.snd).map f := by sorry

/-!
#### 연습문제: 별 3개, 표준 (curry_howard)

이제 커리-하워드 대응에 관한 두 주요 정리 중 첫 번째를 서술할 수 있다. `E ⊢ e : t`가 성립하면 `E`와 `t`에 각각 적절한
변환 함수를 적용한 뒤 `E ⊢ t`가 성립한다. 즉 프로그램에 타입을 부여하는 유도 과정으로부터 명제의 증명을 얻을 수 있다.
두 번째 주요 정리는 이 장의 끝에서 다룬다.

힌트: `HasType`의 증거에 대한 귀납법을 사용한다. `var`인 경우에 `in_snd`에는 `map`이 두 번 겹쳐 나오지만
`assumptions_of_tenv`는 `map`을 한 번만 쓴다. `simp [assumptions_of_tenv]`를 쓰면 둘을 같은 모양으로 맞출 수 있다.
-/

theorem curry_howard : HasType env e t → Provable (assumptions_of_tenv env) (proposition_of_type t) := by sorry
end Implicational

/-!
## 더 큰 체계로 대응 확장하기
-/

namespace Propositional

/-!
### 논리에 논리곱과 논리합 추가하기

이제 논리곱과 논리합을 포함하는 온전한 명제 논리로 확장한다.
-/

inductive Formula where
  | atom (name : String)
  | implies (p q : Formula)
  | conj (p q : Formula)
  | disj (p q : Formula)
  | bot
  deriving DecidableEq
open Formula
def neg (p : Formula) := implies p bot
def truth := implies bot bot
def equiv (p q : Formula) := conj (implies p q) (implies q p)

/-!
새 증명 체계의 규칙은 다음과 같다.

```
        A ⊢ p     A ⊢ q
        --------------- (andI)
           A ⊢ p ∧ q

        A ⊢ p ∧ q                    A ⊢ p ∧ q
        --------- (andL)             --------- (andR)
          A ⊢ p                        A ⊢ q

          A ⊢ p                        A ⊢ q
        --------- (orL)              --------- (orR)
        A ⊢ p ∨ q                    A ⊢ p ∨ q

        A, p ⊢ r     A, q ⊢ r     A ⊢ p ∨ q
        ----------------------------------- (orE)
                      A ⊢ r
```

새 규칙은 다음과 같이 해석할 수 있다.

  - `andI`(논리곱 도입). `A`로부터 `p`와 `q`를 모두 증명할 수 있다면 `A`로부터 `p ∧ q`를 증명할 수 있다. 곧 논리곱의
    증명은 각 성분의 증명으로 이루어진다.
  - `andL`(논리곱 제거, 왼쪽). `A`로부터 `p ∧ q`를 증명할 수 있다면 `A`로부터 `p`를 증명할 수 있다. 즉 논리곱의 증명에서
    첫 번째 성분을 꺼낼 수 있다.
  - `andR`(논리곱 제거, 오른쪽). `A`로부터 `p ∧ q`를 증명할 수 있다면 `A`로부터 `q`를 증명할 수 있다.
  - `orL`(논리합 도입, 왼쪽). `A`로부터 `p`를 증명할 수 있다면 `A`로부터 `p ∨ q`를 증명할 수 있다. 곧 논리합을 증명할
    때는 한쪽 성분을 증명하고, 왼쪽과 오른쪽 중 어느 쪽 규칙을 적용했는지로 그 성분을 표시하면 충분하다.
  - `orR`(논리합 도입, 오른쪽). `A`로부터 `q`를 증명할 수 있다면 `A`로부터 `p ∨ q`를 증명할 수 있다.
  - `orE`(논리합 제거). `A, p`에서 `r`을 증명할 수 있고 `A, q`에서도 `r`을 증명할 수 있으며 `A`에서 `p ∨ q`의 증명을
    얻었다면, `A`로부터 `r`을 증명할 수 있다. 논리합의 증명을 사용할 때는 `p`를 가정한 경우와 `q`를 가정한 경우를 모두
    살펴서 각 경우에 같은 결론 `r`이 나온다는 것을 보여야 한다.

이 규칙들을 다음과 같이 형식화한다. 처음 네 규칙은 앞에서 정의했고, 다음 여섯 규칙은 새로 도입한다.
-/

inductive Provable : List Formula → Formula → Prop where
  | hyp : p ∈ a → Provable a p
  | intro : Provable (p::a) q → Provable a (.implies p q)
  | elim : Provable a (.implies p q) → Provable a p → Provable a q
  | absurd : Provable a .bot → Provable a p
  | andI : Provable a p → Provable a q → Provable a (.conj p q)
  | andL : Provable a (.conj p q) → Provable a p
  | andR : Provable a (.conj p q) → Provable a q
  | orL : Provable a p → Provable a (.disj p q)
  | orR : Provable a q → Provable a (.disj p q)
  | orE : Provable (p::a) r → Provable (q::a) r → Provable a (.disj p q) → Provable a r

/-!
여기의 `Provable`은 새로 정의한 관계이므로 `by_assumption`도 다시 정의한다.
-/

local macro "by_assumption" : tactic => `(tactic| exact Provable.hyp (by simp))

/-!
이어지는 연습문제에서도 앞에서처럼 규칙의 결론에 나타나지 않는 명제를 이름으로 지정한다. 예를 들어
`apply Provable.andL (q := q)`나 `apply Provable.orE (p := p) (q := q)`라고 쓴다. `equiv`는 논리곱이므로 증명을
`apply Provable.andI`로 시작할 수 있다.

#### 연습문제: 별 2개, 표준 (false_iff_inconsistency)

`bot`이 모순과 동치임을 증명한다. 앞에서처럼 `unfold neg`가 필요할 수 있다.
-/

theorem false_iff_inconsistency (p : Formula) : Provable [] (equiv bot (conj p (neg p))) := by sorry

/-!
#### 연습문제: 별 2개, 표준 (and_comm)

`conj`의 교환 법칙을 증명한다.
-/

theorem and_comm (p q : Formula) : Provable [] (equiv (conj p q) (conj q p)) := by sorry

/-!
#### 연습문제: 별 2개, 표준 (or_comm)

`disj`의 교환 법칙을 증명한다.
-/

theorem or_comm (p q : Formula) : Provable [] (equiv (disj p q) (disj q p)) := by sorry

/-!
#### 연습문제: 별 3개, 표준 (and_distr_or)

`conj`가 `disj`에 대해 분배됨을 증명한다.
-/

theorem and_distr_or (p q r : Formula) :
    Provable [] (equiv (conj p (disj q r)) (disj (conj p q) (conj p r))) := by sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (or_distr_and)

`disj`가 `conj`에 대해 분배됨을 증명한다.
-/

theorem or_distr_and (p q r : Formula) :
    Provable [] (equiv (disj p (conj q r)) (conj (disj p q) (disj p r))) := by sorry

/-!
### 프로그램에 곱 타입, 합 타입, 빈 타입 추가하기

이제 프로그래밍 언어에 쌍과 변형값을 추가한다.

쌍은 앞서 Lean에서 사용한 `(1, true)`처럼 두 원소를 묶은 값이다. 두 원소의 타입은 서로 달라도 된다. 쌍의 타입은 곱
타입 `Ty.prod`이며, 보통 `t × u`로 쓴다. 쌍에서 첫 번째 원소와 두 번째 원소를 꺼내는 사영 함수 `fst`와 `snd`도
도입한다.

변형값은 Lean의 `Sum` 타입과 비슷하다.

```
inductive Sum (α : Type u) (β : Type v) where
  | inl (val : α)
  | inr (val : β)
```

이 타입에는 `inl`과 `inr`이라는 두 생성자가 있다. 둘 다 값 하나를 받아 합 타입의 값으로 만드는 주입 함수다. 이름의
`l`과 `r`은 왼쪽과 오른쪽을 뜻한다. 왼쪽은 합의 왼편에 놓인 타입 `α`, 오른쪽은 오른편에 놓인 타입 `β`를 가리킨다. 합
타입의 값은 `α` 또는 `β`에 속하는 값에 어느 쪽에서 왔는지 알려 주는 태그, 곧 생성자를 붙인 것이다. 합 타입은 보통
`t + u`로 쓰고, Lean의 표기는 `α ⊕ β`다.

합 타입의 값을 사용할 수 있도록 경우를 나누는 식을 추가한다. 이 식은 조사할 값의 태그가 `inl`인지 `inr`인지에 따라 결과를
어떻게 계산할지 지정한다. 보통 다음과 같이 쓴다.

```
case e of (x : t) => l | (y : u) => r
```

이는 Lean의 다음 식과 매우 비슷하다.

```
match e with
| .inl x => l
| .inr y => r
```

이 구문의 이름도 “match”로 정할 수 있으면 좋겠지만, Lean에서 이미 예약한 단어다. 그래서 생성자의 이름은 `casesOnSum`으로
한다. 이 식에는 타입 표기를 반드시 넣는다. 그러면 타입 추론이나 타입 재구성까지 고려할 필요가 없다.

훗날 커리-하워드 대응의 두 번째 주요 정리를 완성하는 데 필요한 타입과 식도 이때 도입한다. 먼저 빈 타입 `empty`에는 값이
하나도 없다. 이 타입은 명제 `bot`에 대응한다.

이어서 프로그램 `magic`을 도입한다. `e : empty`이기만 하면 `magic t e`는 ‘마법처럼’ 타입 `t`의 식이 된다. 물론 `empty`
타입에는 값이 없으므로 그런 값을 얻을 수는 없다. `magic`은 얼핏 타입 캐스트와 닮았다. 다만 어떤 언어에서는 아무 근거 없이
임의의 캐스트를 허용하지만, `magic`의 근거는 빈 타입의 값이 있다는 불가능한 전제다. Lean에도 이 둘에 해당하는 타입
`Empty`와 함수 `Empty.elim`이 있다.
-/

#check @Empty.elim
-- ==> @Empty.elim : {C : Sort u_1} → Empty → C

inductive Ty where
  | tvar (name : String)
  | arrow (dom cod : Ty)
  | prod (a b : Ty)
  | sum (a b : Ty)
  | empty

inductive Expr where
  | var (name : String)
  | abs (name : String) (ty : Ty) (body : Expr)
  | app (f arg : Expr)
  | magic (t : Ty) (e : Expr)
  | pair (x y : Expr)
  | fst (e : Expr)
  | snd (e : Expr)
  | inl (e : Expr)
  | inr (e : Expr)
  | casesOnSum (e : Expr) (x : String) (t : Ty) (left : Expr) (y : String) (u : Ty) (right : Expr)

/-!
새 타입 규칙은 다음과 같다.

```
          E ⊢ e : empty
        ----------------- (magic)
        E ⊢ magic t e : t

         E ⊢ e : t     E ⊢ f : u
        ------------------------- (pair)
          E ⊢ pair e f : t × u

        E ⊢ e : t × u                E ⊢ e : t × u
        ------------- (fst)          ------------- (snd)
        E ⊢ fst e : t                E ⊢ snd e : u

            E ⊢ e : t                    E ⊢ e : u
        ----------------- (inl)      ----------------- (inr)
        E ⊢ inl e : t + u            E ⊢ inr e : t + u

        E ⊢ e : t + u     E, x : t ⊢ l : v     E, y : u ⊢ r : v
        ------------------------------------------------------- (caseSum)
             E ⊢ case e of (x : t) => l | (y : u) => r : v
```

새 규칙은 다음과 같이 해석할 수 있다.

  - `magic`. `e`의 타입이 `empty`라면 임의의 `t`에 대해 `magic t e`의 타입은 `t`다. 존재할 수 없는 값, 곧 `empty` 타입의
    값이 있다면 어떤 타입의 값이든 만들 수 있다는 뜻이다.
  - `pair`. `e`의 타입이 `t`이고 `f`의 타입이 `u`라면 쌍 `pair e f`의 타입은 `t × u`다. 쌍은 각 타입의 값을 하나씩 가져와
    묶는다.
  - `fst`. `e`의 타입이 `t × u`라면 `fst e`의 타입은 `t`다. 쌍에서 첫 번째 원소를 꺼내는 규칙이다.
  - `snd`. `e`의 타입이 `t × u`라면 `snd e`의 타입은 `u`다. 쌍에서 두 번째 원소를 꺼내는 규칙이다.
  - `inl`. `e`의 타입이 `t`라면 어떤 타입 `u`에 대해서도 `inl e`의 타입은 `t + u`다. 합 타입의 왼쪽에 값을 주입하는
    규칙이다.
  - `inr`. `e`의 타입이 `u`라면 어떤 타입 `t`에 대해서도 `inr e`의 타입은 `t + u`다. 합 타입의 오른쪽에 값을 주입하는
    규칙이다.
  - `caseSum`. `e`의 타입이 `t + u`라고 하자. `x : t`를 가정하면 `l`의 타입이 `v`임을 보일 수 있고, `y : u`를 가정하면
    `r`의 타입도 `v`임을 보일 수 있다면 식 전체의 타입은 `v`다. 합 타입의 값을 사용하려면 두 주입에 해당하는 경우를 모두
    다루고, 두 분기의 결과 타입이 같음을 확인해야 한다.

이 규칙들을 다음과 같이 형식화한다. 처음 세 규칙은 앞에서 정의했고, 다음 일곱 규칙은 새로 도입한다.
-/

abbrev TEnv := List (String × Ty)
inductive HasType : TEnv → Expr → Ty → Prop where
  | var : (x,t) ∈ env → HasType env (.var x) t
  | abs : HasType ((x,t)::env) e u → HasType env (.abs x t e) (.arrow t u)
  | app : HasType env f (.arrow t u) → HasType env e t → HasType env (.app f e) u
  | magic : HasType env e .empty → HasType env (.magic t e) t
  | pair : HasType env e t → HasType env f u → HasType env (.pair e f) (.prod t u)
  | fst : HasType env e (.prod t u) → HasType env (.fst e) t
  | snd : HasType env e (.prod t u) → HasType env (.snd e) u
  | inl : HasType env e t → HasType env (.inl e) (.sum t u)
  | inr : HasType env e u → HasType env (.inr e) (.sum t u)
  | caseSum : HasType env e (.sum t u) → HasType ((x,t)::env) l v → HasType ((y,u)::env) r v →
      HasType env (.casesOnSum e x t l y u r) v

local macro_rules
  | `(tactic| by_assumption) => `(tactic| exact HasType.var (by simp))

/-!
#### 연습문제: 별 2개, 표준 (swap_product)

곱의 두 성분을 서로 바꾸는 프로그램이 존재함을 보인다. `exists`로 프로그램을 제시한 다음 타입 유도를 만들면 된다.
-/

theorem swap_product (t u : Ty) : ∃ e, HasType [] e (.arrow (.prod t u) (.prod u t)) := by sorry

/-!
#### 연습문제: 별 2개, 표준 (swap_sum)

합의 왼쪽과 오른쪽을 서로 바꾸는 프로그램이 존재함을 보인다.
-/

theorem swap_sum (t u : Ty) : ∃ e, HasType [] e (.arrow (.sum t u) (.sum u t)) := by sorry

/-!
#### 연습문제: 별 3개, 표준 (product_of_sum__sum_of_product)

합에 대해 곱을 분배하는 프로그램이 존재함을 보인다.
-/

theorem product_of_sum__sum_of_product (t u v : Ty) :
    ∃ e, HasType [] e (.arrow (.prod t (.sum u v)) (.sum (.prod t u) (.prod t v))) := by sorry

/-!
### 확장된 대응 증명하기

새로 추가한 규칙들도 서로 대응한다.

| `Provable` | `HasType` |
| --- | --- |
| `absurd` | `magic` |
| `andI` | `pair` |
| `andL` | `fst` |
| `andR` | `snd` |
| `orL` | `inl` |
| `orR` | `inr` |
| `orE` | `caseSum` |

이에 따라 논리 연결자와 프로그래밍 언어 기능 사이의 대응도 확장된다.

  - (가정은 프로그램 변수에, 명제 변수는 타입 변수에 대응한다.)
  - (함의는 함수와 함수 적용에 대응한다.)
  - 거짓은 빈 타입에 대응한다.
  - 논리곱은 쌍에 대응한다.
  - 논리합은 변형값에 대응한다.

이제 확장된 논리와 프로그래밍 언어에 대해서도 커리-하워드 대응의 두 주요 정리 중 첫 번째를 다시 증명할 수 있다. 먼저 변환
함수를 확장해 곱을 논리곱으로, 합을 논리합으로 바꾼다.
-/

def proposition_of_type : Ty → Formula
  | .tvar s => .atom s
  | .arrow a b => .implies (proposition_of_type a) (proposition_of_type b)
  | .prod a b => .conj (proposition_of_type a) (proposition_of_type b)
  | .sum a b => .disj (proposition_of_type a) (proposition_of_type b)
  | .empty => .bot
def assumptions_of_tenv (env : TEnv) := env.map (fun v => proposition_of_type v.2)

/-!
#### 연습문제: 별 3개, 표준 (curry_howard_extended)

확장된 체계에서도 프로그램의 타입 유도로부터 그에 대응하는 명제의 증명을 얻을 수 있다.

힌트: 처음 세 경우는 앞서 작성한 증명을 조금만 고치면 된다. 앞의 보조정리는 여기서 `Implicational.in_snd`로 부른다. 새로
추가된 경우도 앞의 경우와 난이도가 비슷하다.
-/

theorem curry_howard_extended : HasType env e t → Provable (assumptions_of_tenv env) (proposition_of_type t) := by sorry

/-!
### Lean 안에서의 대응

두 번째 주요 정리로 넘어가기 전에, 우리가 만든 작은 체계를 Lean 자체와 비교해 보자. Lean은 대응의 양쪽에 한 언어를 쓴다.
그래서 논리 연결자마다 데이터 타입 쪽에 짝이 있다.

| in `Prop` | in `Type` | 도입 | 제거 |
| --- | --- | --- | --- |
| `P → Q` | `α → β` | `fun x => e` | `f e` |
| `P ∧ Q` | `α × β` | `⟨a, b⟩` | `.1`, `.2` |
| `P ∨ Q` | `α ⊕ β` | `.inl a`, `.inr b` | `match` |
| `False` | `Empty` | (없음) | `nomatch` |

그렇지만 짝을 이루는 둘은 서로 다르다. Lean이 명제를 두 가지 점에서 다르게 다루기 때문이다. 첫째는 증명 무관성(proof
irrelevance)이다. 같은 명제의 두 증명은 정의상 언제나 같다. 데이터라면 당연히 그렇지 않다. 아래 두 함수는 어느 인수를
돌려주는지가 다르다. 명제 사이의 함수일 때는 둘을 같은 증명으로 보지만, 수를 다룰 때는 서로 다른 함수다.
-/

example (P : Prop) (h₁ h₂ : P) : h₁ = h₂ := rfl

example (P : Prop) : (fun (x _ : P) => x) = (fun (_ y : P) => y) := rfl

example : (fun (x _ : Nat) => x) ≠ (fun (_ y : Nat) => y) := by
  intro h
  have h' := congrFun (congrFun h 0) 1
  contradiction

/-!
등식도 마찬가지다. Lean에서 `x = y`는 귀납적으로 정의한 명제이고, 생성자는 `Eq.refl : a = a` 하나뿐이다. 따라서 같은 등식의
두 증명은 언제나 같다.
-/

example (x y : Nat) (h₁ h₂ : x = y) : h₁ = h₂ := rfl

/-!
둘째는 제거의 제한이다. 증명을 분해해 다른 증명을 만드는 일은 자유롭지만, 일반적으로 데이터를 계산하는 데에는 쓸 수 없다.
아래 첫 번째 함수는 결과가 명제이므로 받아들여진다. 같은 `match`로 `Bool`을 만들려고 하면 거부된다.
-/

example (P Q : Prop) (h : P ∨ Q) : Q ∨ P :=
  match h with
  | .inl p => .inr p
  | .inr q => .inl q

/-!
```
def whichSide (P Q : Prop) (h : P ∨ Q) : Bool :=
  match h with
  | .inl _ => true
  | .inr _ => false
```

Lean은 재귀자 `Or.casesOn`이 "can only eliminate into `Prop`"이라고, 곧 `Prop`으로만 제거할 수 있다고 알려 준다. 두 제한은
서로 맞물려 있다. `P`와 `Q`가 모두 참이면 `P ∨ Q`에는 `.inl`로 만든 증명과 `.inr`로 만든 증명이 있다. 증명 무관성에 따라 둘은
같으므로, 둘을 구별하는 함수가 있다면 `true = false`가 나온다. 이 제한 덕분에 컴파일러는 프로그램에서 증명을 모두 지울 수도
있다. 데이터에는 이런 문제가 없다.
-/

example (α β : Type) (s : α ⊕ β) : Bool :=
  match s with
  | .inl _ => true
  | .inr _ => false

/-!
예외도 있다. 증명에 잃어버릴 정보가 없는 명제가 그렇다. `False`에는 증명이 아예 없으므로 `h : False`에서 어떤 타입의 데이터든
만들 수 있다. 바로 앞에서 정의한 `magic`이다. 등식 `n = m`의 증명은 많아야 하나이며, 이를 이용해 `n`이 들어간 타입의 데이터를
`m`이 들어간 같은 꼴의 타입으로 옮길 수 있다. `Fin n`은 `n`보다 작은 수의 타입이다.
-/

example (α : Type) (h : False) : α := nomatch h

example (n m : Nat) (h : n = m) (i : Fin n) : Fin m :=
  match h with
  | rfl => i

/-!
우리가 정의한 `Provable`과 `HasType`도 명제이므로 같은 규칙을 따른다. 반면 `Expr` 타입의 프로그램은 데이터다. 다음 절에서 이
점이 중요해진다.
-/

/-!
## 대응의 두 번째 주요 정리(심화)

지금까지 `E ⊢ e : t`가 성립하면 `E`와 `t`에 알맞은 변환 함수를 적용한 뒤 `E ⊢ t`가 성립함을 보였다. 즉 프로그램의 타입
유도로부터 명제의 증명을 얻었다.

반대 방향은 어떨까? 명제의 증명으로부터 프로그램의 타입 유도를 얻을 수 있을까? 가능하지만 할 일이 더 많다. 앞 방향에서는
유도 과정에서 정보, 곧 프로그램을 지우면 변환할 수 있었다. 반대 방향에서는 빠져 있는 프로그램을 합성해야 한다.

먼저 명제를 문자열 표현으로 바꾸는 함수를 정의한다.
-/

def string_of_proposition : Formula → String
  | .atom s => "(" ++ s ++ ")"
  | .implies p q => "(implies " ++ string_of_proposition p ++ " " ++ string_of_proposition q ++ ")"
  | .conj p q => "(and " ++ string_of_proposition p ++ " " ++ string_of_proposition q ++ ")"
  | .disj p q => "(or " ++ string_of_proposition p ++ " " ++ string_of_proposition q ++ ")"
  | .bot => "(false)"

/-!
다음으로 명제를 그에 대응하는 타입으로 바꾸는 함수를 정의한다.
-/

def type_of_proposition : Formula → Ty
  | .atom s => .tvar s
  | .implies p q => .arrow (type_of_proposition p) (type_of_proposition q)
  | .conj p q => .prod (type_of_proposition p) (type_of_proposition q)
  | .disj p q => .sum (type_of_proposition p) (type_of_proposition q)
  | .bot => .empty

/-!
세 번째로 가정들을 타입 환경으로 바꾸는 함수를 정의한다. 각 가정의 이름으로는 그 가정을 문자열로 바꾼 결과를 사용한다.
-/

def tenv_of_assumptions (a : List Formula) : TEnv := a.map (fun p => (string_of_proposition p, type_of_proposition p))

/-!
이제 커리-하워드 대응의 두 번째 주요 정리를 다룰 준비가 되었다.

명제의 형태에 주목하자. 프로그램이 존재한다고만 말한다. `Provable a p`는 명제이고 `Expr`은 데이터이므로, 증거에 패턴 매칭해서
`Provable a p → Expr` 타입의 함수를 정의할 수는 없다. 하지만 `∃ e, ...`는 다시 명제이므로 증명 안에서는 증거를 자유롭게 분해할
수 있다.

#### 연습문제: 별 4개, 심화 (curry_howard_converse)

어떤 명제가 증명 가능하면 그 명제에 대응하는 타입을 갖는 프로그램이 존재함을 증명한다.

힌트: `p`가 증명 가능하다는 증거에 귀납법을 적용한다. 귀납 단계가 여럿 나오는데, 각 단계에서 귀납 가설로부터 필요한 부분 식들의
존재를 이끌어 낸다. `obtain ⟨e, he⟩ := ih`라고 쓰면 식과 그 타입 유도를 얻는다. 그 식들을 조합해 원하는 타입의 식을 만들면
된다.
-/

theorem curry_howard_converse : Provable a p → ∃ e, HasType (tenv_of_assumptions a) e (type_of_proposition p) := by sorry
end Propositional

/-!
## 더 나아가기

커리-하워드 대응은 이 장에서 공부한 체계를 훨씬 넘어선다. 지금까지 살펴본 내용은 논리와 프로그래밍 사이에 놓인 훨씬 풍부한
연결의 시작이다.

이 밖에도 많은 논리 구성이 프로그래밍 언어 기능과 대응한다. 몇 가지 예를 들면 다음과 같다.

  - 고전 논리의 공리는 제어 흐름 연산자에 대응한다. 예외나 비지역 점프와 관련된 메커니즘이 그 예다.
  - 일차 전칭 한정은 타입이 값에 의존할 수 있는 의존 타입에 대응한다. Lean에서는 둘을 같은 함수 타입으로 쓴다.
    `∀ x : α, P x`가 곧 `(x : α) → P x`다.
  - 일차 존재 한정은 구현 세부 사항을 감추는 추상 타입에 대응한다.
  - 이차 명제 한정은 여러 타입에 공통으로 적용되는 프로그램을 작성할 수 있게 하는 다형성에 대응한다.

이런 대응은 현대 타입 체계와 증명 보조기, 신뢰할 수 있는 소프트웨어를 개발하는 기법의 토대다. 이 장에서 본 아이디어는
프로그래밍 언어 설계와 중요 시스템의 검증은 물론, 논리와 계산의 접점을 다루는 오늘날의 연구에서도 다시 만날 수 있다.

더 깊이 알고 싶다면 [Sørensen and Urzyczyn 2006]을 참고한다(Bib 장 참고).
-/

end LF.CurryHoward
