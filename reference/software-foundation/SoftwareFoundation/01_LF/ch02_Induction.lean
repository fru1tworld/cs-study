import SoftwareFoundation.«01_LF».ch01_Basics

/-!
# 귀납법으로 증명하기

이 장에서는 `simp`, `omega` 같은 자동화 대신 `induction`, `rw`, `rfl`로 직접 증명해 보는 것을 권장한다.
-/

namespace LF.Induction

open LF.Basics (even eqb leb Bin incr binToNat)

/-!
## 모듈과 분리 컴파일

이 장에서는 앞 장에서 작성한 정의를 사용한다. 파일 맨 위의 다음 줄이 그 정의를 불러온다.

```
import SoftwareFoundation.«01_LF».ch01_Basics
```

Lean 파일 하나가 모듈 하나이고, 모듈의 이름은 파일의 경로를 따른다. `lakefile.toml`이 있는 디렉터리를
기준으로 `SoftwareFoundation/01_LF/ch01_Basics.lean` 파일이 모듈
`SoftwareFoundation.«01_LF».ch01_Basics`가 된다. `01_LF`는 숫자로 시작하는 이름이라 `«`와 `»`로 감싸야 하며, 각각
`\f<<`와 `\f>>`로 입력한다. `import`는 모두 파일의 맨 앞, 다른 선언보다 먼저 와야
한다. 불러온 내용은 그다음 파일로도 이어진다. 이 장을 불러오는 파일에서는 앞 장의 정의도 보인다.

모듈을 불러와도 이름 공간까지 열리지는 않는다. `import`한 뒤에도 앞 장의 `even`은 `LF.Basics.even`이라고
불러야 한다. 위의 `open LF.Basics (even eqb leb Bin incr binToNat)`는 필요한 정의만 골라 짧은 이름으로 쓸
수 있게 한다.
-/

#check (LF.Basics.even : Nat → Bool)
#check (even : Nat → Bool)

/-!
`import`가 동작하려면 불러올 모듈을 컴파일한 결과가 있어야 한다. 그 결과물인 `ch01_Basics.olean`은 `.java`
소스를 컴파일한 `.class` 파일이나 `.c` 파일을 컴파일한 `.o` 파일에 해당한다. Lean의 빌드 도구인 Lake가
이 파일을 `.lake/build/lib/lean` 아래에 만든다.

빌드하는 방법은 여러 가지다.

  - VS Code에서는 파일 하나가 아니라 `lakefile.toml`이 있는 디렉터리를 연다. 장에서 불러오는 모듈을 아직
    빌드하지 않았거나 그 뒤에 고쳤다면 “Imports are out of date and must be rebuilt”라는 메시지가 나온다.
    “Lean 4: Server: Restart File” 명령을 실행하면 필요한 모듈을 빌드한다.

  - 명령줄에서는 같은 디렉터리에서 다음을 실행한다. 첫 명령은 모듈 하나를 그 모듈이 의존하는 것들과 함께
    빌드하고, 둘째 명령은 프로젝트 전체를 빌드한다.

```
lake build SoftwareFoundation/01_LF/ch02_Induction.lean
lake build
```

Lake는 `import` 줄을 보고 소스 파일 사이의 의존 관계를 계산해 올바른 순서로 컴파일하며, 이미 최신 상태인
파일은 건너뛴다.

내부에서 Lake는 Lean 컴파일러인 `lean`을 실행한다. 파일 하나에 직접 실행할 수도 있다.

```
lake env lean SoftwareFoundation/01_LF/ch02_Induction.lean
```

한 장의 메시지만 볼 때 편리하다. 다만 이 명령은 파일을 검사하기만 한다. `.olean`을 만들지 않고, 파일이
불러오는 모듈을 다시 빌드하지도 않는다.

#### 문제가 생겼을 때

  - `unknown module prefix 'SoftwareFoundation'`이나 `object file ... does not exist`가 나오면 불러올 모듈을
    아직 빌드하지 않았거나 이름을 잘못 쓴 것이다. `lakefile.toml`이 있는 디렉터리인지 확인하고
    `lake build`로 빌드한다.
  - 앞 장의 정의를 두고 `Unknown identifier`가 나오면 대개 `import`나 `open`이 빠진 것이다. 먼저
    `LF.Basics.even`처럼 전체 이름을 써 본다.
  - 앞 장을 고쳤는데도 뒤 장이 고치기 전처럼 동작하면 불러온 모듈이 오래된 것이다. `lake build`를
    실행하거나 VS Code에서 파일을 다시 시작한다.
  - 앞 장을 고친 뒤 멀쩡하던 장에서 오류가 나면, 그 장의 어떤 증명이 이전 정의가 계산되는 방식에 기대고
    있었을 가능성이 크다. 오류 메시지에서 어느 증명인지 알 수 있다.
  - 이 프로젝트에서 쓰는 Lean 버전은 `lean-toolchain` 파일로 정해져 있다. 이 디렉터리 밖에서는 `lean`이
    다른 버전일 수 있으므로 명령은 디렉터리 안에서 실행한다.
-/

/-!
## 귀납법으로 증명하기

`0`이 `+`의 오른쪽 항등원이라는 사실은 `rfl` 하나로 증명할 수 있다. `Nat`의 덧셈이 두 번째 인수로
재귀하기 때문이다.
-/

theorem add_0_r (n : Nat) : n + 0 = n := by
  rfl

/-!
하지만 왼쪽 항등원이라는 사실은 같은 방식으로 증명할 수 없다. `0 + n`의 `n`이 값이 정해지지 않은 임의의
수라서 `+` 정의의 어느 절도 적용할 수 없기 때문이다. 따라서 `rfl`만으로는 증명이 끝나지 않는다. 앞
장에서는 라이브러리 보조정리 `Nat.zero_add`를 가져다 썼다. 이를 직접 증명하려면 어떻게 해야 할까?

`cases n`으로 경우를 나누어도 크게 나아지지 않는다. `n = 0`인 분기는 해결되지만 어떤 `n'`에 대해
`n = n' + 1`인 분기에서는 앞과 같은 이유로 막힌다. 앞 장에서처럼 `fail_if_success rfl`은 그 자리에서
`rfl`이 실패한다는 것을 확인한다.
-/

example (n : Nat) : 0 + n = n := by
  fail_if_success rfl       -- 막힌다
  cases n with
  | zero => rfl             -- 여기까지는 잘된다
  | succ n' =>
    fail_if_success rfl     -- 여기서 다시 막힌다
    exact Nat.zero_add _    -- 다시 라이브러리 보조정리)

/-!
`cases n'`으로 한 걸음 더 갈 수는 있다. 그러나 `n`에는 크기 제한이 없으므로 이 방법을 반복해서는 끝까지
도달할 수 없다.

수나 리스트처럼 귀납적으로 정의한 집합의 성질을 증명하려면 귀납법이라는 더 강한 추론 원리가 필요한 경우가
많다.

이산수학에서 배웠을 법한 자연수 귀납법의 원리를 떠올려 보자. `P n`이 자연수 `n`에 관한 명제라고 하자. 모든
자연수 `n`에 대해 `P`가 성립함을 보이려면 다음과 같이 추론한다.

  - `P 0`이 성립함을 보인다.
  - 임의의 `n'`에 대해 `P n'`이 성립한다고 가정하고 `P (n' + 1)`도 성립함을 보인다.
  - 그러면 모든 `n`에 대해 `P n`이 성립한다고 결론지을 수 있다.

Lean에서도 절차는 같지만 보통 역순으로 만난다. 모든 `n`에 대해 `P n`을 증명하는 목표에서 시작해
`induction`으로 나누면 하위 목표가 둘 생긴다. 하나는 `P 0`이고 다른 하나는 `P n' → P (n' + 1)`이다. 다음
증명에서 그 과정을 살펴보자.
-/

theorem zero_add' (n : Nat) : 0 + n = n := by
  induction n with
  | zero => rfl
  | succ n ih => rw [Nat.add_succ, ih]

/-!
`cases`처럼 `induction`도 `with` 뒤에 생성자마다 분기를 하나씩 두고, 각 하위 목표에 도입할 변수의 이름을
정한다. `with`를 생략하고 하위 목표를 불릿으로 처리할 수도 있지만, 그러면 새 이름에 `n✝`처럼 칼표가 붙고
증명에서 그 이름을 쓸 수 없다.

첫 번째 하위 목표에서는 `n`을 `0`으로 바꾼다. 새로 도입할 변수가 없어 `zero` 뒤에는 아무것도 적지 않는다.
목표는 `0 + 0 = 0`이 되므로 계산만으로 끝난다.

두 번째 하위 목표에서는 `n`을 `n + 1`로 바꾸고(더 작은 수에 `n`이라는 이름을 다시 썼다) `0 + n = n`을
`ih`라는 이름으로 문맥에 추가한다. 이는 `n`에 대한 귀납 가설(induction hypothesis)이다. 이 두 이름을
`succ` 뒤에 적는다. 새 목표는 `0 + (n + 1) = n + 1`이다. 라이브러리 보조정리
`Nat.add_succ : n + m.succ = (n + m).succ`는 덧셈 정의의 둘째 절을 등식으로 적은 것이다. 이것으로 다시
쓰면 목표가 `(0 + n).succ = n + 1`이 되고, 이는 `ih`에서 따른다. `n.succ`는 `Nat.succ n`, 곧 `n + 1`을
달리 쓴 것이다.

여기서 `rw`에 관해 한 가지 알아 두면 좋다. `rw`가 마지막에 시도하는 `rfl`은 덧셈 같은 정의를 펼치지 않는
조심스러운 `rfl`이다. 그래서 다 끝난 듯한 `m + 0 = m` 같은 목표가 남을 때가 있다. 그럴 때는 다음 줄에
`rfl`을 적으면 된다.
-/

example (n m : Nat) (h : n = m) : n + 0 = m := by
  rw [h]
  -- 이제 목표는 `m + 0 = m`이다
  rfl

/-!
예제를 하나 더 보자. 뺄셈도 두 번째 인수로 한 단계씩 재귀하므로 `n`을 모르는 동안에는 `n - n`을 계산할 수
없다. 보조정리 `Nat.succ_sub_succ`는 `n.succ - m.succ = n - m`이라는 등식이다.
-/

theorem minus_n_n (n : Nat) : n - n = 0 := by
  induction n with
  | zero => rfl
  | succ n' ih => rw [Nat.succ_sub_succ, ih]

/-!
이 정리들에서는 `n`이 콜론 왼쪽의 매개변수이므로 증명을 시작할 때부터 문맥에 있다. 명제가
`∀ n : Nat, ...`으로 시작한다면 아직 `n`을 쓸 수 없으므로, `intro n`으로 문맥에 옮긴 다음에
`induction n`을 쓴다.
-/

example : ∀ n : Nat, 0 + n = n := by
  intro n
  induction n with
  | zero => rfl
  | succ n' ih => rw [Nat.add_succ, ih]

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (basic_induction)

다음 명제를 증명한다. 앞에서 증명한 결과가 필요할 수 있다. 귀납법을 쓰기 전에 계산만으로 성립하는지 먼저
확인한다. `+`와 `*`는 모두 두 번째 인수로 재귀한다는 점을 떠올리자.

힌트: `add_comm`에는 `plus_n_Sm`의 좌우를 뒤집은 보조정리가 필요할 것이다. `(n + 1) + m`은 무엇과 같은가?
-/

theorem mul_0_r (n : Nat) : n * 0 = 0 := by
  sorry

theorem plus_n_Sm (n m : Nat) : (n + m) + 1 = n + (m + 1) := by
  sorry

theorem add_comm (n m : Nat) : n + m = m + n := by
  sorry

theorem add_assoc (n m p : Nat) : n + (m + p) = (n + m) + p := by
  sorry

/-!
#### 연습문제: 별 2개, 표준 (double_plus)

인수를 두 배로 만드는 다음 함수를 보자.
-/

def double : Nat → Nat
  | 0 => 0
  | n + 1 => double n + 2

/-!
귀납법으로 `double`에 관한 다음 사실을 증명한다. `rw [double]`은 정의의 절을 등식으로 삼아 다시 쓴다. 예를
들어 `double (n + 1)`을 `double n + 2`로 바꾼다.
-/

theorem double_plus (n : Nat) : double n = n + n := by
  sorry

/-!
#### 연습문제: 별 2개, 표준 (eqb_refl)

다음 정리는 `Nat`의 값을 계산으로 비교하는 `eqb`와 `Bool` 값에 대한 논리적 등식 `=`의 관계를 나타낸다.
-/

theorem eqb_refl (n : Nat) : eqb n n = true := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (even_S)

`even n`의 정의에서 불편한 점은 `n - 2`에 대해 재귀 호출한다는 것이다. `n`에 대해 귀납해 `even n`의 성질을
증명하려 하면 `n - 2`에 대한 귀납 가설이 필요할 수 있다. 다음 보조정리는 `even (n + 1)`을 귀납법에 더 잘
맞는 방식으로 표현한다.
-/

theorem even_S (n : Nat) : even (n + 1) = !(even n) := by
  sorry

/-!
## 증명 안의 증명

말로 하는 수학 증명처럼 Lean에서도 긴 증명은 여러 정리로 나누고 뒤의 증명이 앞의 정리를 참조하는 경우가
많다. 하지만 증명 중 잠깐 쓰는 사실이 너무 단순하거나 특수해 최상위에서 별도의 이름을 붙일 필요가 없을 때도
있다. 이럴 때는 필요한 사실을 그 자리에서 서술하고 증명한 뒤 바로 사용할 수 있다. `have` 전술이 이 역할을
한다.
-/

theorem mult_0_plus' (n m : Nat) : (n + 0 + 0) * m = n * m := by
  have h : n + 0 + 0 = n := rfl
  rw [h]

/-!
`have h : e := 증명`은 사실 `e`를 `h`라는 이름으로 문맥에 추가한다. `:=` 뒤에는 여기의 `rfl`처럼 항을
적어도 되고, `by`로 시작하는 전술 증명을 적어도 된다. 이 부분은 `e`를 목표로 하는 별도의 작은 증명이며 본래
목표는 바뀌지 않는다. 여기서 `h`는 등식이므로 `rw`에 사용해 본래 목표의 `n + 0 + 0`을 `n`으로 바꿀 수 있다.

다른 예로 `(n + m) + (p + q) = (m + n) + (p + q)`를 증명하려 한다고 하자. `=` 양변에서 다른 곳은 첫 번째
안쪽 `+`의 두 인수 `m`과 `n`의 순서뿐이다. 따라서 덧셈의 교환법칙으로 한쪽을 다른 쪽으로 바꿀 수 있을 것
같다. 하지만 `rw`는 어느 위치를 바꿀지 알아서 골라 주지 않는다. 왼쪽에는 `+`가 세 번 나오는데
`rw [Nat.add_comm]`을 실행하면 맨 바깥 덧셈만 바뀐다.

`Nat.add_comm`은 위에 나온 `add_comm`과 같은 내용의 라이브러리 정리다. 어느 쪽을 써도 된다.
-/

example (n m p q : Nat) : (n + m) + (p + q) = (m + n) + (p + q) := by
  -- `n + m`을 `m + n`으로 바꾸기만 하면 되니 `Nat.add_comm`이면 될 듯하다.
  rw [Nat.add_comm]
  -- 하지만 Lean은 원한 것과 다른 덧셈을 바꾼다. 이제 목표는 다음과 같다.
  --   p + q + (n + m) = m + n + (p + q)
  rw [Nat.add_comm (p + q)]  -- 되돌린다
  rw [Nat.add_comm n m]

/-!
원하는 곳에 교환법칙을 적용하려면 `have`로 필요한 경우인 `n + m = m + n`을 따로 서술한 뒤 이 등식으로 다시
쓴다.
-/

theorem plus_rearrange (n m p q : Nat) : (n + m) + (p + q) = (m + n) + (p + q) := by
  have h : n + m = m + n := by
    rw [Nat.add_comm]
  rw [h]

/-!
바로 앞 예제의 마지막 줄처럼 정리의 인수를 직접 적어 주는 방법도 있다. `Nat.add_comm n m`이 바로 등식
`n + m = m + n`이므로 `rw [Nat.add_comm n m]` 한 번으로도 이 정리가 증명된다.
-/

/-!
## 형식 증명과 비형식 증명

“비형식 증명은 알고리즘이고 형식 증명은 코드다.”

어떤 증명을 두고 수학적 주장을 성공적으로 증명했다고 할 수 있을까?

수천 년에 걸쳐 철학자들이 씨름한 물음이지만, 우선 이렇게 답할 수 있다. 수학 명제 `P`의 증명이란 읽거나 듣는
사람이 `P`가 참임을 확신하게 하는 글이나 말이다. 즉 `P`가 참이라는 반박할 수 없는 논증이다. 그런 의미에서
증명은 의사소통이다.

의사소통의 상대는 여러 가지다. Lean 같은 프로그램이 ‘독자’라면, 전달할 ‘확신’은 `P`를 정해진 형식 논리
규칙들로부터 기계적으로 도출할 수 있다는 것이다. 이때 증명은 프로그램이 그 사실을 확인하도록 안내하는
절차다. 이런 절차를 형식 증명이라고 한다.

반면 독자가 사람이라면 증명은 보통 영어 같은 자연어로 쓰므로 비형식 증명이 된다. 이때 성공의 기준은 덜
분명하다. ‘타당한’ 증명은 독자가 `P`를 믿게 하는 증명이지만, 같은 글을 읽어도 어떤 논증 방식에 납득하는
독자가 있는가 하면 그렇지 않은 독자도 있다. 아주 꼼꼼하거나 경험이 적거나 좀처럼 이해하지 못하는 독자를
설득하려면 빠짐없이 자세하게 논증해야 할 수도 있다. 반대로 그 분야에 익숙한 사람은 지나치게 많은 세부 사항
때문에 전체 흐름을 놓치기도 한다. 이들은 세부 설명을 모두 따라 읽기보다 핵심 발상만 듣고 나머지를 직접
채우는 편이 쉽다. 가능한 모든 독자를 설득할 단 하나의 비형식 증명 작성법은 없으므로 보편적인 기준도 없다.

실제로 수학자들은 복잡한 수학적 대상을 설명하는 여러 관례와 표현을 발전시켜 왔다. 적어도 같은 공동체
안에서는 이 관례들 덕분에 상당히 안정적으로 뜻을 주고받을 수 있다. 이처럼 일정한 양식이 있으므로 증명의
좋고 나쁨을 판단할 기준도 어느 정도 분명해진다.

이 과정에서는 Lean을 쓰므로 주로 형식 증명을 다룬다. 그렇다고 비형식 증명을 완전히 잊어서는 안 된다. 형식
증명은 여러모로 유용하지만 사람 사이에 발상을 전달하는 데 그다지 효율적이지는 않다.

예를 들어 다음은 덧셈의 결합법칙을 증명한 것이다.
-/

theorem add_assoc' (n m p : Nat) : n + (m + p) = (n + m) + p := by
  induction p with | zero => rfl | succ p' ih => rw [Nat.add_succ, Nat.add_succ, Nat.add_succ, ih]

/-!
Lean에는 이 증명으로 충분하다. 하지만 사람이 읽고 뜻을 파악하기는 어렵다. 주석을 달고 분기마다 줄을 나누면
구조를 조금 더 드러낼 수 있다. 전술 `show`도 도움이 된다. `show`는 목표를 다른 형태로 고쳐 적으며, Lean은
새 형태가 계산으로 원래 목표와 같아지는지 확인한다.
-/

theorem add_assoc'' (n m p : Nat) : n + (m + p) = (n + m) + p := by
  induction p with
  | zero =>        -- p = 0
    rfl
  | succ p' ih =>  -- p = p' + 1
    show (n + (m + p')) + 1 = ((n + m) + p') + 1
    rw [ih]

/-!
Lean에 익숙하면 머릿속으로 전술을 하나씩 실행하면서 각 지점의 문맥과 남은 목표들의 상태를 떠올릴 수
있을지도 모른다. 하지만 증명이 조금만 복잡해져도 사실상 불가능해진다.

꼼꼼한 수학자라면 같은 증명을 다음처럼 쓸 것이다.

  - _정리_: 임의의 `n`, `m`, `p`에 대해 다음이 성립한다.

        n + (m + p) = (n + m) + p.

    _증명_: `p`에 대한 귀납법을 사용한다.

      - 먼저 `p = 0`이라고 하자. 보일 것은 다음 등식이다.

            n + (m + 0) = (n + m) + 0.

        이는 `+`의 정의에서 바로 따른다.

      - 다음으로 `p = p' + 1`이라고 하고 다음을 가정하자.

            n + (m + p') = (n + m) + p'.

        이제 다음 등식을 보여야 한다.

            n + (m + (p' + 1)) = (n + m) + (p' + 1).

        `+`의 정의에 따라 아래 등식만 보이면 된다.

            (n + (m + p')) + 1 = ((n + m) + p') + 1,

        이 등식은 귀납 가설에서 바로 따른다. 증명 끝.

마지막 인수 `p`에 대해 귀납한 것은 덧셈이 두 번째 인수로 재귀하기 때문이다. `p`의 형태만 알면 `+`의 정의를
바로 적용할 수 있다.

두 증명의 전체적인 모양이 비슷한 것은 우연이 아니다. Lean의 `induction`은 수학자가 보통 항목을 나누는 순서와
똑같은 순서로 같은 하위 목표를 생성한다. 그러나 세부 표현에는 차이가 크다. 형식 증명은 `rfl`의 사용처럼 더
명시적인 부분이 있는 반면, 어떤 부분은 훨씬 암묵적이다. 특히 Lean 증명에서는 `show`로 적어 주지 않는 한 각
지점의 증명 상태가 글로 드러나지 않지만, 비형식 증명은 현재 어디까지 왔는지 독자에게 여러 번 상기시킨다.

#### 연습문제: 별 2개, 심화, 선택 (add_comm_informal)

앞에서 작성한 `add_comm`의 풀이를 비형식 증명으로 옮긴다.

_정리_: 덧셈에는 교환법칙이 성립한다.

_증명_:
-/

-- 여기에 작성한다.

/-!
#### 연습문제: 별 2개, 표준, 선택 (eqb_refl_informal)

`add_assoc`의 비형식 증명을 본보기로 삼아 다음 정리를 말로 증명한다. Lean의 전술을 하나씩 문장으로 바꾸는 데
그치지 않는다.

_정리_: 임의의 `n`에 대해 `eqb n n = true`이다.

_증명_:
-/

-- 여기에 작성한다.

/-!
## 추가 연습문제

#### 연습문제: 별 3개, 표준, 특히 유용 (mul_comm)

`have`를 이용해 `add_shuffle3`을 증명한다. 이 단계에서는 귀납법이 필요하지 않다.
-/

theorem add_shuffle3 (n m p : Nat) : n + (m + p) = m + (n + p) := by
  sorry

/-!
이제 곱셈의 교환법칙을 증명한다. 증명에 도움이 되는 보조정리를 찾아보거나 직접 서술해 증명할 필요가 있을
것이다. 힌트: 곱셈은 두 번째 인수로 재귀하므로 `n * (k + 1)`은 정의에 따라 `n * k + n`이다. 그렇다면
`(k + 1) * n`은 무엇인가?
-/

theorem mul_comm (m n : Nat) : m * n = n * m := by
  sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (more_exercises)

종이 한 장을 준비한다. 다음 각 정리에 대해 (a) 계산과 다시 쓰기만으로 되는지, (b) 경우 분석(`cases`)도
필요한지, (c) 귀납법까지 필요한지 먼저 생각해 예상한 답을 적는다. 그 뒤에 증명을 작성한다. 코드를 작성하기
전에 잠깐 생각하는 습관을 들이기 위한 과정이다.
-/

theorem leb_refl (n : Nat) : leb n n = true := by
  sorry

theorem zero_neqb_S (n : Nat) : eqb 0 (n + 1) = false := by
  sorry

theorem andb_false_r (b : Bool) : (b && false) = false := by
  sorry

theorem S_neqb_0 (n : Nat) : eqb (n + 1) 0 = false := by
  sorry

theorem mult_1_l (n : Nat) : 1 * n = n := by
  sorry

theorem all3_spec (b c : Bool) : ((b && c) || ((!b) || (!c))) = true := by
  sorry

theorem mult_plus_distr_r (n m p : Nat) : (n + m) * p = n * p + m * p := by
  sorry

theorem mult_assoc (n m p : Nat) : n * (m * p) = (n * m) * p := by
  sorry

/-!
## Nat에서 Bin으로, 다시 Nat로

앞 장에서 정의한 `Bin` 타입을 떠올려 보자.

```
inductive Bin where
  | Z
  | B0 (n : Bin)
  | B1 (n : Bin)
```

다음 문제들에서는 앞 장의 함수 `incr`와 `binToNat`를 사용한다. 이 파일은 두 함수를 불러와 쓰므로, 문제를 풀기
전에 `ch01_Basics.lean`에서 두 정의의 `sorry`를 풀이로 바꾸고 다시 빌드한다. 정의가 `sorry`인 동안에는 두
함수가 어떻게 계산되는지에 관해 쓸모 있는 사실을 증명할 수 없다.

앞 장에서는 `binToNat`에 단위 테스트를 몇 가지 적용했지만 정확성을 증명하지는 않았다. 이제 이를 증명한다.

#### 연습문제: 별 3개, 표준, 특히 유용 (binary_commute)

다음 그림에서 두 경로의 결과가 같음을 증명한다.

```
                        incr
          Bin ----------------------> Bin
           |                           |
  binToNat |                           |  binToNat
           |                           |
           v                           v
          Nat ----------------------> Nat
                        1 +
```

즉 이진수를 먼저 증가시킨 뒤 단항 자연수로 바꾼 결과는, 자연수로 바꾼 뒤 증가시킨 결과와 같다.

이 성질을 증명하기 쉽도록 이전에 작성한 `incr`나 `binToNat`를 바꾸어도 좋다.

`Bin`에 대한 귀납법에서는 `with` 뒤에 `| Z`, `| B0 b ih`, `| B1 b ih` 세 분기를 적는다.
-/

theorem bin_to_nat_pres_incr (b : Bin) : binToNat (incr b) = 1 + binToNat b := by
  sorry

/-!
#### 연습문제: 별 3개, 표준 (nat_bin_nat)

자연수를 이진수로 바꾸는 함수를 작성한다.
-/

def natToBin (n : Nat) : Bin := sorry

/-!
임의의 `Nat`를 `Bin`으로 바꾼 뒤 되돌리면 처음의 `Nat`와 같음을 증명한다.

힌트: 앞 문제에서 증명한 `incr`의 성질을 보조정리로 쓰면 순조롭게 증명할 수 있어야 한다. 어렵다면 함수 정의가
필요 이상으로 복잡한지 다시 살펴본다. 귀납 증명의 모양은 검증할 프로그램의 재귀 구조를 따르므로 재귀를 최대한
단순하게 작성한다.
-/

theorem nat_bin_nat (n : Nat) : binToNat (natToBin n) = n := by
  sorry

/-!
## Bin에서 Nat로, 다시 Bin으로 (심화)

반대 방향, 즉 `Bin`에서 시작해 `Nat`로 바꾸고 다시 `Bin`으로 되돌리는 경우에는 문제가 생긴다. 다음 정리는
성립하지 않는다.

```
theorem bin_nat_bin_fails (b : Bin) : natToBin (binToNat b) = b
```

정리가 성립하지 않는 이유와 정리를 수정해 증명하는 방법을 살펴보자. 처음에는 관계없어 보이지만 뒤에서
필요해지는 보조정리 몇 개부터 시작한다.

#### 연습문제: 별 2개, 심화 (double_bin)

이 장 앞에서 정의한 `double`에 관한 다음 보조정리를 증명한다.
-/

theorem double_incr (n : Nat) : double (n+1) = (double n + 1) + 1 := by sorry

/-!
이제 `Bin`에 대해서도 비슷하게 값을 두 배로 만드는 함수를 정의한다.
-/

def doubleBin (b : Bin) : Bin := sorry

/-!
새 함수가 0을 두 배로 만들었을 때 올바른 결과를 내는지 확인한다.
-/

example : doubleBin .Z = .Z := by sorry

/-!
`double_incr`에 대응하는 다음 보조정리를 증명한다.
-/

theorem double_incr_bin (b : Bin) : doubleBin (incr b) = incr (incr (doubleBin b)) := by sorry

/-!
이제 처음 보이려던 정리로 돌아가 보자.

```
theorem bin_nat_bin_fails (b : Bin) : natToBin (binToNat b) = b
```
-/

-- `#check`는 명제의 형태가 올바른지만 확인한다.
#check (∀ b : Bin, natToBin (binToNat b) = b)

/-!
어떤 `Bin`은 변환했다 되돌리면 원래 `Bin`이 아니라 그와 ‘동등한’ `Bin`이 될 수 있다. 여기서는 동등하다는 말의
의미를 독자가 생각해 보도록 일부러 정의하지 않는다.

실패하는 이유를 아래 주석에 설명한다. 다음 부분으로 넘어가기 전에 스스로 납득해야 한다. 막힌다면 다른 면에서는
맞아 보이지만 위의 `.Z` 테스트를 통과하지 못하는 `doubleBin` 구현을 생각해 본다.
-/

-- 여기에 작성한다.

/-!
예를 들어 다음 두 `Bin` 값은 서로 다른 생성자로 만들었으므로 Lean에서는 다른 값이다.
-/

example : Bin.Z ≠ Bin.B0 Bin.Z := by
  intro h
  contradiction

/-!
이 문제를 해결하려면 동등한 여러 `Bin` 중 가장 단순한 것을 선택하는 정규화 함수를 도입한다. 그러면 `Bin`을
`Nat`로 바꿨다가 되돌린 결과가 바로 그 정규화된 가장 단순한 `Bin`임을 증명할 수 있다.

#### 연습문제: 별 4개, 심화 (bin_nat_bin)

`normalize`를 정의한다. 뒤의 증명을 쉽게 하려면 정의가 최대한 단순해야 한다. `binToNat`와 `natToBin`은 사용하지
않고 `doubleBin`을 사용한다.

힌트: 재귀가 항상 `Bin`의 끝까지 도달하되 각 비트를 한 번씩만 처리하도록 구성한다. 뒤에 나올 비트를 미리
들여다보지 않는다.
-/

def normalize (b : Bin) : Bin := sorry

/-!
더 진행하기 전에 `example` 몇 개를 증명해서 `normalize`가 의도대로 동작하는지 확인해 두자. 아래에 작성한다.
-/

-- 여기에 작성한다.

/-!
마지막으로 본 정리를 증명한다. 귀납 단계가 다소 까다로울 수 있다.

힌트: 먼저 본 명제의 증명을 시도해 어디서 막히는지 본다. 그곳에서 증명을 진전시킬 보조정리를 찾아본다. 보조정리
자체에도 귀납 증명이 필요할 수 있다. 책의 풀이에서는 `B0`인 경우에 쓰는 보조정리 하나(여기에는
`double_incr_bin`도 쓰인다)와 `B1`인 경우에 쓰는 보조정리 하나를 사용했다.
-/

theorem bin_nat_bin (b : Bin) : natToBin (binToNat b) = normalize b := by sorry

end LF.Induction
