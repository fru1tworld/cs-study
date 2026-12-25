import SoftwareFoundation.«02_PLF».ch02_Hoare

/-!
# HoareAsLogic: 하나의 논리 체계로 본 호어 논리
-/

namespace PLF.HoareAsLogic

/-!
`Hoare` 장에서 호어 논리를 설명한 방식은 ‘모형론적’이라고 할 수 있다. 각 명령 생성자에 대응하는 증명
규칙을 프로그램의 실행 동작에 관한 _정리_로 제시했고, Lean에서 그 정리들을 직접 조합해 프로그램의
정확성, 즉 호어 삼중항의 타당성을 증명했다.

호어 논리를 설명하는 또 다른 방법은 명령과 호어 삼중항을 다루는 공리와 추론 규칙으로 별도의 증명
체계를 만드는 것이다. 이때 호어 삼중항의 증명이란 _그 논리 체계 안에서_ 규칙에 맞게 구성한 유도를
뜻한다. 새 체계에서 어떤 것이 _올바른 유도_인지 귀납적으로 정의하면 이 방법을 형식화할 수 있다.

이 장은 선택 사항이다. 읽기 전에 _Software Foundations_ 1권인 _Logical Foundations_의 `ProofObjects`
장을 먼저 읽어 두면 좋다.

## 호어 논리와 모형론

`Hoare`에서 소개한 호어 삼중항은 사전조건, 명령, 사후조건으로 이루어진다. 앞에서 도입한 표기법을 잠시
쓰지 않고 예를 들어 보자.

```
Pre:  X = 0
Com:  X := X + 1
Post: X = 1
```

위 예가 호어 삼중항인 것처럼 아래 예도 호어 삼중항이다.

```
Pre:  X = 0
Com:  skip
Post: X = 1
```

두 삼중항 사이에는 중요한 차이가 있다. 첫 번째는 Imp 프로그램의 실행에 관해 참인 사실을 표현하지만 두
번째는 그렇지 않다.

앞에서는 이 차이를 나타내기 위해 삼중항이 언제 참인 사실을 표현하는지 `ValidHoareTriple`로 정의했다.
`ValidHoareTriple P c Q`는 모든 상태 `st`와 `st'`에 대해 `st =[ c ]=> st'`이고 `P st`이면 `Q st'`이라는
뜻이다. 여기서는 이 정의에 `Valid`라는 짧은 이름을 붙이자.
-/

abbrev Valid := ValidHoareTriple

/-!
이렇게 정의한 _타당성_은 Imp 프로그램이 어떻게 실행되는지를 나타내는 모형을 기준으로 한다. 그 모형의
바탕은 상태다. 이를테면 위의 첫 번째 삼중항은 _타당하다_. `X`가 `0`인 어느 상태에서 시작하든
`X := X + 1`을 실행하면 `X`가 `1`인 상태에 도달하기 때문이다.
-/

section
open scoped Com MyGetElem Assertion

example : Valid ({{ X = 0 }}) (imp { X := X + 1 }) ({{ X = 1 }}) := by
  apply hoare_consequence_pre
  · exact hoare_asgn
  · assertion_auto

/-!
반면 두 번째 삼중항은 _타당하지 않다_. `X`가 `0`인 어떤 상태에서 시작해도 명령 실행 후의 상태는
그대로이므로 `X`가 `1`이 될 수 없다. 모든 변수의 값이 `0`인 빈 상태 `∅`가 한 가지 반례다.
-/

example : ¬ Valid ({{ X = 0 }}) (imp { skip }) ({{ X = 1 }}) := by
  intro h
  have hX := validHoareTriple_def.mp h (st := ∅) Com.EvalR.skip (by simp)
  simp at hX

end

/-!
지금까지는 `{{P}} c {{Q}}`라는 호어 삼중항의 구문과 `Valid`가 표현하는 그 삼중항의 타당성을 따로
구분하지 않고 썼다. 사실상 `Valid`가 돌려주는 명제가 그 구문의 의미라고 정한 셈이다. 구문에 이런
방식으로 의미를 부여하는 일은 수리논리학의 한 분야인 _모형론_에 속한다.

호어 논리를 모형론적으로 접근했기 때문에 증명 규칙도 상태에 기반한 같은 모형으로 표현했고 프로그램의
정확성도 그 안에서 증명했다. 호어 논리를 다루는 방법 중에는 이보다 더 흔하다고 할 만한 접근법도 있다.
이제 그 방법을 살펴보자.

## 호어 논리와 증명론

이번에는 상태와 평가 대신 `Hoare`의 증명 규칙을 추론의 출발점으로 삼자. 이 규칙들이 제시하는 공리와
추론 규칙만으로도 하나의 논리 체계가 된다. 그 규칙들을 다시 적으면 다음과 같다.

```
             ----------------  (hoare_skip)
             {{P}} skip {{P}}

        ---------------------------  (hoare_asgn)
        {{Q [X ↦ a]}} X := a {{Q}}

               {{P}} c₁ {{Q}}
               {{Q}} c₂ {{R}}
              -------------------  (hoare_seq)
              {{P}} c₁; c₂ {{R}}

              {{P ∧   b}} c₁ {{Q}}
              {{P ∧ ¬ b}} c₂ {{Q}}
      --------------------------------------  (hoare_if)
      {{P}} if (b) { c₁ } else { c₂ } {{Q}}

               {{P ∧ b}} c {{P}}
      -----------------------------------  (hoare_while)
      {{P}} while (b) { c } {{P ∧ ¬ b}}

                {{P'}} c {{Q'}}
                   P ↠ P'
                   Q' ↠ Q
         -----------------------------  (hoare_consequence)
                {{P}} c {{Q}}
```

이 규칙에 등장하는 호어 삼중항을 읽을 때는 규칙이 부여한 의미만 생각하자. 상태와 평가는 잠시 잊어도
좋다. 여기서 삼중항은 구문일 뿐이고, 그 구문을 어떻게 다룰 수 있는지는 규칙이 정한다.

이런 관점에서 삼중항 `{{X = 0}} X := X + 1 {{X = 1}}`은 _유도할 수 있다_. 규칙을 적용해 다음과 같은
증명 트리를 만들 수 있기 때문이다.

```
                    ---------------------------  (hoare_asgn)
   X=0 ↠ X+1=1      {{X+1=1}} X := X+1 {{X=1}}
   ----------------------------------------------  (hoare_consequence)
             {{X=0}} X := X+1 {{X=1}}
```

각 단계에서는 규칙을 하나 적용하거나 호어 삼중항이 들어 있지 않은 단언에 관해 추론했다. 위에서는
`hoare_consequence`의 자명한 전제인 `X=1 ↠ X=1`을 생략했다. 이유는 지면의 폭뿐이다. 이만큼의 글자를 한
줄에 넣으면 읽기 어렵다. 원한다면 `hoare_consequence_pre`를 사용한 것으로 생각해도 된다.

반면 `{{X = 0}} skip {{X = 1}}`은 _유도할 수 없다_. 규칙들을 어떻게 적용해도 이 삼중항을 루트에 둔 증명
트리를 만들 수 없기 때문이다.

이 접근법은 모형을 참조하지 않고, 삼중항으로 어떤 증명 트리를 만들 수 있는지를 통해 삼중항에 의미를
부여한다. 구문에 의미를 부여하는 또 한 가지 방법으로, 수리논리학의 한 분야인 _증명론_에 속한다.

이 장의 나머지 부분에서는 호어 논리를 증명론적으로 형식화하고, 그렇게 얻은 형식화가 모형론적 형식화와
일치한다는 것을 증명한다.

## 유도 가능성

호어 삼중항의 유도 가능성을 형식화하기 위해 귀납적 타입 `Derivable`을 도입한다. 이 타입은 호어 논리의
규칙으로 구성할 수 있는 올바른 증명 트리를 나타내며, 생성자 하나가 규칙 하나에 해당한다.
`Derivable P c Q`는 `Prop`이 아니라 `Type`이다. 그 원소는 증명 트리 자체, 즉 보통의 데이터다. 이
정의에서는 `Com`의 생성자를 직접 쓰고, 상태 `s`에서 조건 `b`가 참이라는 사실은 `b.eval s = true`로 쓴다.
-/

inductive Derivable : Assertion → Com → Assertion → Type where
  | skip (P : Assertion) : Derivable P .skip P
  | asgn (Q : Assertion) (x : Ident) (a : Aexp) :
      Derivable (Assertion.subst x a Q) (.asgn x a) Q
  | seq {P Q R : Assertion} {c d : Com} :
      Derivable Q d R → Derivable P c Q → Derivable P (.seq c d) R
  | cond {P Q : Assertion} {b : Bexp} {c d : Com} :
      Derivable (fun s => P s ∧ b.eval s = true) c Q →
      Derivable (fun s => P s ∧ ¬ b.eval s = true) d Q → Derivable P (.cond b c d) Q
  | loop {P : Assertion} {b : Bexp} {c : Com} :
      Derivable (fun s => P s ∧ b.eval s = true) c P →
      Derivable P (.whileDo b c) (fun s => P s ∧ ¬ b.eval s = true)
  | consequence {P Q P' Q' : Assertion} {c : Com} :
      Derivable P' c Q' → AssertImplies P P' → AssertImplies Q' Q → Derivable P c Q

/-!
`hoare_consequence_pre`와 `hoare_consequence_post`에 해당하는 공리를 따로 넣을 필요는 없다. 둘 다
`Derivable.consequence`에서 쉽게 얻을 수 있다. 주어진 트리로 새 트리를 만드는 것이므로 정리가 아니라
정의다.
-/

def H_Consequence_pre {P P' Q : Assertion} {c : Com}
    (h : Derivable P' c Q) (pre : AssertImplies P P') : Derivable P c Q :=
  .consequence h pre (fun _ hq => hq)

def H_Consequence_post {P Q Q' : Assertion} {c : Com}
    (h : Derivable P c Q') (post : AssertImplies Q' Q) : Derivable P c Q :=
  .consequence h (fun _ hp => hp) post

/-!
위에서 그린 `{{X = 0}} X := X + 1 {{X = 1}}`의 증명 트리는 다음과 같이 쓸 수 있다.
-/

section
open scoped Com MyGetElem Assertion

example : Derivable ({{ X = 0 }}) (imp { X := X + 1 }) ({{ X = 1 }}) :=
  H_Consequence_pre (.asgn _ _ _) (by assertion_auto)

end

/-!
이번에는 다음 삼중항의 증명 트리를 만들어 보자.

```
  {{ (X = 3) [X ↦ X + 2] [X ↦ X + 1] }}
X := X + 1;
X := X + 2
  {{ X = 3 }}
```
-/

def sample_proof : Derivable
    (Assertion.subst X (.plus (.id X) (.num 1))
      (Assertion.subst X (.plus (.id X) (.num 2)) (fun st => st.get X = 3)))
    (.seq (.asgn X (.plus (.id X) (.num 1))) (.asgn X (.plus (.id X) (.num 2))))
    (fun st => st.get X = 3) :=
  .seq (.asgn _ _ _) (.asgn _ _ _)

/-!
항의 구조를 따라가면 증명 트리의 모양이 그대로 드러난다. 루트에는 순차 실행 규칙을, 잎에는 대입 규칙을
적용했다.

### 연습문제: 별 3개, 표준 (provable_true_post)

사후조건이 `True`인 호어 삼중항은 모두 유도할 수 있음을 보여라. `c`에 대한 귀납법을 사용하라.

결과가 증명 트리이므로 이것은 `def`이고, Lean은 이 정의를 컴파일하려고도 한다. `induction` 전술을 쓰면
코드 생성기가 재귀자 `Com.rec`을 지원하지 않는다는 오류가 난다. 그럴 때는 정의에 `noncomputable`을
붙이거나 `c`에 대한 패턴 매칭으로 재귀 정의를 작성하면 된다. 다음 연습문제도 마찬가지다.
-/

def provable_true_post (c : Com) (P : Assertion) : Derivable P c (fun _ => True) := by
  sorry

/-!
### 연습문제: 별 3개, 표준 (provable_false_pre)

사전조건이 `False`인 호어 삼중항은 모두 유도할 수 있음을 보여라. 이번에도 `c`에 대한 귀납법을 사용하라.
-/

def provable_false_pre (c : Com) (Q : Assertion) : Derivable (fun _ => False) c Q := by
  sorry

/-!
## 건전성과 완전성

이제 호어 논리를 형식화하는 두 가지 방법이 있다.

- 모형론적 접근에서는 상태에 기반한 모형에서 호어 삼중항이 언제 성립하는지를 `Valid`로 규정한다.
- 증명론적 접근에서는 호어 삼중항을 언제 증명 트리의 결론으로 유도할 수 있는지를 `Derivable`로 규정한다.

두 접근법은 일치할까? 다시 말해, 타당한 호어 삼중항은 모두 유도할 수 있고 유도할 수 있는 호어 삼중항은
모두 타당할까? 수리논리학에서 흔히 다루는 질문이다. 답은 두 부분으로 나뉜다.

- 유도할 수 있는 것이 모두 타당하면 그 논리는 _건전하다_.
- 타당한 것을 모두 유도할 수 있으면 그 논리는 _완전하다_.

호어 논리가 건전하고 완전하다는 것을 증명할 수 있다.

### 연습문제: 별 3개, 표준 (hoare_sound)

유도할 수 있는 호어 삼중항은 타당하다는 것을 증명하라. 필요한 작업은 대부분 `Hoare`에서 `hoare_skip`,
`hoare_asgn` 등의 정리로 이미 마쳤으니 그 증명들을 활용하라. 삼중항의 유도에 대한 귀납법을 사용하라.
-/

theorem hoare_sound {P Q : Assertion} {c : Com} (h : Derivable P c Q) : Valid P c Q := by
  sorry

/-!
완전성 증명은 더 까다롭다. 증명에 필요한 중간 단언을 찾기 위해 `Hoare2`에서도 다룬 _최약 사전조건_을
사용한다. 명령 `c`와 원하는 사후조건 `Q`가 주어졌을 때 최약 사전조건 `wp c Q`는 다음 두 성질을 만족하는
단언 `P`다. 먼저 `{{P}} c {{Q}}`가 성립한다. 또 다른 임의의 단언 `P'`에 대해 `{{P'}} c {{Q}}`가 성립하면
`P' ↠ P`도 성립한다.

같은 생각을 다르게 표현하면 `wp c Q`는 다음과 같은 단언이다.
-/

def wp (c : Com) (Q : Assertion) : Assertion :=
  fun s => ∀ t, Com.EvalR c s t → Q t

/-!
다음 두 정리는 `wp`를 바라보는 두 관점이 일치한다는 것을 보인다.
-/

theorem wp_is_precondition (c : Com) (Q : Assertion) : Valid (wp c Q) c Q := by
  apply validHoareTriple_def.mpr
  exact fun run w => w _ run

theorem wp_is_weakest {P Q : Assertion} {c : Com} (h : Valid P c Q) :
    AssertImplies P (wp c Q) := fun _ hp _ hr => validHoareTriple_def.mp h hr hp

/-!
최약 사전조건을 사용하면 달리 구하려면 묘안이 필요했을 단언을 찾아낼 수 있다. 다음 두 연습문제에서 그
예를 살펴보자.

### 연습문제: 별 1개, 표준 (wp_seq)

순차 명령 `c; d`에서 `c`와 `d` 사이에 무엇이 성립해야 하는지 나타내는 중간 단언을 모르면 어떻게 할까?
`wp d Q`가 그 역할을 하기에 충분하다는 것을 증명하라.
-/

def wp_seq {P Q : Assertion} {c d : Com} (h : Derivable P c (wp d Q))
    (k : Derivable (wp d Q) d Q) : Derivable P (.seq c d) Q := by
  sorry

/-!
### 연습문제: 별 2개, 표준 (wp_invariant)

while 루프는 있지만 불변식을 모르면 어떻게 할까? 임의의 `Q`에 대해 단언 `wp (.whileDo b c) Q`가
`while (b) { c }`의 루프 불변식임을 증명하라.
-/

theorem wp_invariant (b : Bexp) (c : Com) (Q : Assertion) :
    Valid (fun s => wp (.whileDo b c) Q s ∧ b.eval s = true) c (wp (.whileDo b c) Q) := by
  sorry

/-!
### 연습문제: 별 4개, 표준 (hoare_complete)

이제 호어 논리의 완전성을 증명할 준비가 되었다. 아래 증명을 완성하라. `P`와 `Q`를 일반화한 채 `c`에
대한 귀납법을 사용하라.

힌트: `whileDo`의 경우에는 `wp_invariant`에서 제시한 불변식을 사용하라.

이 증명에 사용한 접근법은 다음 문헌에서 영감을 받았다.

  https://www.ps.uni-saarland.de/courses/sem-ws11/script/Hoare.html
-/

noncomputable def hoare_complete {P Q : Assertion} {c : Com} (h : Valid P c Q) :
    Derivable P c Q := by
  sorry

/-!
## 후기: 결정 가능성

호어 논리가 _결정 가능_하기를 기대할 수도 있다. 즉, 주어진 호어 삼중항이 타당한지, 또는 유도할 수
있는지를 판정하고 항상 종료하는 알고리즘, 곧 _결정 절차_가 있기를 바랄 수도 있다. 아쉽지만 그런 절차는
존재할 수 없다.

삼중항 `{{True}} c {{False}}`를 생각해 보자. 이 삼중항이 타당할 필요충분조건은 `c`가 어느 상태에서
시작해도 종료하지 않는다는 것이다. 따라서 임의의 삼중항의 타당성을 판정하는 알고리즘이 있다면 정지
문제를 풀 수 있다.

마찬가지로 `{{True}} skip {{P}}`는 `∀ s, P s`가 성립할 때, 그리고 그때에만 타당하다. 여기서 `P`는 Lean
논리의 임의의 단언이다. 이 논리는 표현력이 매우 강해서 결정 가능하지 않다.
-/

end PLF.HoareAsLogic
