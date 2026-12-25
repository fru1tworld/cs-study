import SoftwareFoundation.«06_SLF».ch09_WPgen

/-!
# 최약 사전 조건 생성기의 건전성
-/

namespace SLF.WPsound

open SLF.LibSepReference SLF.WPsem SLF.WPgen

/-!
## 더 알아보기

    himpl (wpgen [] t Q) (wp t Q)

이 장에서는 `wpgen`의 건전성을 증명한다. 핵심 정리는 임의의 항과 사후 조건에 대해 빈 치환 문맥에서 `wpgen`이 생성한
공식이 `wp`를 함의한다는 것이다. 형식적으로 쓰면 위와 같다. 이 절에서 이 정리를 증명한다. 선택 절에서는 반복 치환에 관한
기술적인 보조정리의 증명을 자세히 다룬다. 이 장은 건너뛰어도 된다.

앞 장들과 마찬가지로 `H ⊢ₕ H'`는 `himpl H H'`를, `⋆`는 `hstar`를, `-⋆ₚ`는 `qwand`를 나타내는 지역 표기다.
-/

local infixr:65 " ⋆ " => hstar
local infix:60 " -⋆ₚ " => SLF.Wand.qwand
local infix:50 " ⊢ₕ " => himpl

/-!
### 술어 `formulaSound`의 정의

    wpgen e t Q ⊢ₕ wp (isubst e t) Q

증명하려는 `wpgen`의 건전성 정리는 모든 `e`, `t`, `Q`에 대해 위 함의가 성립한다는 것이다.

증명에 들어가기 전에, 증명할 명제와 귀납 가정을 읽기 쉽게 건전성 정리를 다시 표현하자. 이를 위해 `formulaSound t F`라는
술어를 도입하고 "`F`는 `t`에 대해 건전한 공식이다"라고 읽는다. 이는 `F`가 `wp t`를 함의하는 최약 사전 조건 방식의
공식이라는 뜻이다.
-/

def formulaSound (t : Trm) (F : Formula) := ∀ Q, himpl (F Q) (wp t Q)

/-!
    theorem wpgen_sound_induct (e : Ctx) (t : Trm) : formulaSound (isubst e t) (wpgen e t)

`formulaSound`를 사용하면 `wpgen`의 건전성 정리를 위와 같이 쓸 수 있다.

이 정리는 `t`에 대한 귀납법으로 증명한다. 증명의 각 경우는 항을 만드는 구문 하나에 대응하며, 구문마다 두 보조정리가
필요하다. 첫째, 모든 구문에서 공통으로 쓰는 `mkstruct_sound`는 `wpgen`의 정의에 `mkstruct`를 넣어도 건전하다는 것을 보여
준다. 둘째 보조정리는 구문에 따라 달라진다. 예를 들어 `wpgen_seq_sound`는 `formulaSound (.seq t u) (wpgenSeq F G)`
꼴의 성질을 증명한다. 먼저 `wpgen_seq_sound`의 명제를 어떻게 세우고 증명하는지 살펴본 뒤, 귀납 증명을 마치는 데 필요한
나머지 보조정리를 소개한다.

### 순차 실행의 건전성

    formulaSound (isubst e (.seq t u)) (wpgen e (.seq t u))

건전성 정리에서 항이 `.seq t u` 꼴인 경우만 보면 명제는 위와 같다.

이 항에 대해 두 함수를 계산한 결과는 다음과 같다.
-/

example (e : Ctx) (t u : Trm) :
    isubst e (.seq t u) = .seq (isubst e t) (isubst e u) := rfl

example (e : Ctx) (t u : Trm) :
    wpgen e (.seq t u) = mkstruct (wpgenSeq (wpgen e t) (wpgen e u)) := rfl

/-!
    formulaSound (.seq (isubst e t) (isubst e u)) (wpgenSeq (wpgen e t) (wpgen e u))

잠시 `mkstruct`를 제쳐 두고 `wpgen`을 `mkstruct` 없이 정의했다고 하자. 그러면 증명할 건전성 명제는 위와 같다.

    formulaSound (isubst e t) (wpgen e t) →
    formulaSound (isubst e u) (wpgen e u) →
    formulaSound (.seq (isubst e t) (isubst e u)) (wpgenSeq (wpgen e t) (wpgen e u))

귀납 가정에 따라 `wpgen e t`가 `isubst e t`에 대해 건전한 공식이고 `wpgen e u`가 `isubst e u`에 대해 건전한 공식이라고
가정할 수 있다. 따라서 귀납 단계에서 실제로 증명할 내용은 위와 같다.

위 명제에서 `isubst e t`는 `t`로, `wpgen e t`는 `F`로 나타내자. 마찬가지로 `isubst e u`는 `u`로, `wpgen e u`는 `G`로
나타낸다. 이렇게 얻은 명제가 `wpgenSeq`의 정의가 올바르다는 뜻을 담고 있다.

이제 증명해 보자. 사후 조건 `Q`를 도입하고 `wpgenSeq F G`의 정의를 펼친다. 그런 다음 함의의 추이성을 사용해 순차 실행에
대한 `wp` 추론 규칙 `wp_seq`를 적용한다. 이제 `F (fun _ => G Q)`에서 `wp t (fun _ => wp u Q)`로 가는 일이 남는다. `F`에
대한 가설로 `F`를 `wp t`로 바꾸고, 귀결 규칙 `wp_conseq`를 써서 사후 조건 안에서 `G`에 대한 가설을 이용한다.
-/

theorem wpgen_seq_sound {t u : Trm} {F G : Formula} (ht : formulaSound t F)
    (hu : formulaSound u G) : formulaSound (.seq t u) (wpgenSeq F G) := by
  intro Q
  change F (fun _ => G Q) ⊢ₕ wp (.seq t u) Q
  refine himpl_trans ?_ (wp_seq t u Q)
  refine himpl_trans (ht _) ?_
  apply wp_conseq
  intro v
  exact hu Q

/-!
### 나머지 항 구문의 건전성

다른 각 구문에 대해서도 같은 방식으로 `formulaSound`에 관한 보조정리를 기술하고 증명한다. 세부 증명은 건너뛰어도 된다. 각
명제가 따르는 공통 형태에 주목하자. 값과 let 바인딩부터 시작한다. let 바인딩에서 본문에 대한 공식은 `x`에 묶이는 값
`v`를 받는 함수 `G`다.
-/

theorem wpgen_val_sound (v : Val) : formulaSound (.val v) (wpgenVal v) := wp_val v

theorem wpgen_let_sound {x : String} {t u : Trm} {F : Formula} {G : Val → Formula}
    (ht : formulaSound t F) (hu : ∀ v, formulaSound (subst x v u) (G v)) :
    formulaSound (.letIn x t u) (wpgenLet F G) := by
  intro Q
  refine himpl_trans ?_ (wp_let x t u Q)
  refine himpl_trans (ht _) ?_
  apply wp_conseq
  intro v
  exact hu v Q

/-!
조건문의 공식은 조건이 어떤 불리언 값 `b`이고 그에 해당하는 분기의 공식이 성립한다는 뜻이다. 함수 적용의 공식은 그 적용에
대한 유효한 트리플이 있고 현재 힙이 그 사전 조건 `H`를 만족한다는 뜻이다. `wpgenFail`은 자유 변수에 대해 만들어지는
공식이다. 만족할 수 없는 공식이므로 모든 항에 대해 건전하다.
-/

theorem wpgen_if_sound {c t u : Trm} {F G : Formula} (ht : formulaSound t F)
    (hu : formulaSound u G) : formulaSound (.ite c t u) (wpgenIf c F G) := by
  rintro Q h ⟨b, hb⟩
  obtain ⟨rfl, hbranch⟩ := (hstar_pure_l _ _ _).mp hb
  apply Eval.ite b
  cases b with
  | false => exact hu Q h hbranch
  | true => exact ht Q h hbranch

theorem wpgen_app_sound (t : Trm) : formulaSound t (wpgenApp t) := by
  rintro Q h ⟨H, hh⟩
  obtain ⟨ht, hp⟩ := (hstar_pure_r _ _ _).mp hh
  exact ht h hp

theorem wpgen_fail_sound (t : Trm) : formulaSound t wpgenFail :=
  fun _ _ hh => False.elim hh.1

open SLF.Wand SLF.LibSepFmap

/-!
함수 정의에 대한 공식 `wpgenFun F Q`는 모든 값 `f`에 대해 `f`의 호출이 `F`가 준 공식을 만족하면 `Q f`가 성립한다는
뜻이다. 건전성 증명에서는 `f`로 그 함수 자신을 고른다. 가설 `body`와 규칙 `wp_app_fun`으로, 호출에 관한 가정이 이 함수에
대해 성립함을 보인다. 아래에서 `call`이라고 이름 붙인 것이 그 가정이다. 이 가정은 분리 함의 왼쪽에 있는 순수 술어이므로 빈
힙에서 제시하면 된다.
-/

theorem wpgen_fun_sound (x : String) (t : Trm) (F : Val → Formula)
    (body : ∀ v, formulaSound (subst x v t) (F v)) : formulaSound (.fn x t) (wpgenFun F) := by
  intro Q h hh
  apply Eval.fn
  have call : ∀ v R, himpl (F v R) (wp (.app (.val (.fn x t)) (.val v)) R) :=
    fun v R => himpl_trans (body v R) (wp_app_fun x v t R)
  simpa only [union_empty_l] using (hh (.fn x t) empty (empty_disjoint h) ⟨call, rfl⟩)

theorem wpgen_fix_sound (f x : String) (t : Trm) (F : Val → Val → Formula)
    (body : ∀ vf v, formulaSound (subst x v (subst f vf t)) (F vf v)) :
    formulaSound (.fixpoint f x t) (wpgenFix F) := by
  intro Q h hh
  apply Eval.fixpoint
  have call : ∀ v R, himpl (F (.fixpoint f x t) v R)
      (wp (.app (.val (.fixpoint f x t)) (.val v)) R) :=
    fun v R => himpl_trans (body (.fixpoint f x t) v R) (wp_app_fix f x v t R)
  simpa only [union_empty_l] using (hh (.fixpoint f x t) empty (empty_disjoint h) ⟨call, rfl⟩)

/-!
다음은 지역 함수 정의 안으로 재귀 호출하지 않는 `wpgen`의 변형이 건전함을 보이는 데 쓰는 보조정리들이다.
-/

theorem wpgen_fun_val_sound (x : String) (t : Trm) :
    formulaSound (.fn x t) (wpgenVal (.fn x t)) := wp_fun x t

theorem wpgen_fix_val_sound (f x : String) (t : Trm) :
    formulaSound (.fixpoint f x t) (wpgenVal (.fixpoint f x t)) := wp_fix f x t

/-!
### 술어 변환기 `mkstruct`의 건전성

앞에서는 `wpgen`이 생성한 공식의 맨 앞에 붙는 `mkstruct`를 고려하지 않았다. 정의를 떠올려 보자.
-/

example (F : Formula) : mkstruct F = fun Q => hexists fun R => F R ⋆ (R -⋆ₚ Q) := rfl

/-!
이제 공식에 `mkstruct`를 넣어도 건전성이 보존됨을 보인다. 즉 `F`가 `t`에 대해 건전한 공식이면 `mkstruct F`도 그렇다.

이를 증명하기 위해 우선 술어 변환기 `mkstruct`가 `wp t` 꼴인 공식의 의미를 바꾸지 않음을 보인다. `mkstruct`는 분리 논리의
구조 규칙을 적용할 수 있게 하지만 `wp t`는 본래 모든 구조 규칙을 만족한다. 따라서 `wp t`를 `mkstruct`로 감싸도 표현력은
그대로다. 증명에서 `R`을 꺼내고 나면 첫 번째 함의는 바로 분기 프레임 규칙 `wp_ramified`다.
-/

theorem mkstruct_wp (t : Trm) : mkstruct (wp t) = wp t := by
  funext Q
  apply himpl_antisymm
  · apply himpl_hexists_l
    intro R
    exact wp_ramified t R Q
  · exact mkstruct_erase (wp t) Q

/-!
이제 원하는 결과 `mkstruct_sound`를 증명할 수 있다. `wp t`를 `mkstruct (wp t)`로 다시 쓴 뒤 `mkstruct`가 단조롭다는
사실을 이용한다.
-/

theorem mkstruct_sound {t : Trm} {F : Formula} (sound : formulaSound t F) :
    formulaSound t (mkstruct F) := by
  intro Q
  rw [← mkstruct_wp t]
  exact mkstruct_monotone sound Q

/-!
같은 결과를 더 직접 증명하려면 `mkstruct`의 정의를 펼친다. 정의에서 한정한 사후 조건 `R`을 꺼내고, 이 `R`에 대해 `F`가
건전하다는 가정을 이용한 뒤, `wp`의 분기 프레임 규칙으로 마무리한다.
-/

theorem mkstruct_sound' {t : Trm} {F : Formula} (sound : formulaSound t F) :
    formulaSound t (mkstruct F) := by
  intro Q
  apply himpl_hexists_l
  intro R
  exact himpl_trans (himpl_frame_l (R -⋆ₚ Q) (sound R)) (wp_ramified t R Q)

/-!
`mkstruct`의 또 다른 성질은 멱등성, 즉 `mkstruct (mkstruct F) = mkstruct F`이다. 멱등성은 `mkstruct`를 여러 번 적용해도 한
번 적용했을 때와 표현력이 같다는 뜻이다.

귀결 규칙을 두 번 연이어 적용해도 함의의 추이성 덕분에 한 번의 적용으로 합칠 수 있다. 프레임 규칙도 마찬가지다. `H1`을
프레임으로 추가한 뒤 `H2`를 더하는 것은 `H1 ⋆ H2`를 한 번에 추가하는 것과 같다. 멱등성은 이런 사실을 반영한다.

#### 연습문제: 별 3개, 표준, 특히 유용 (mkstruct_idempotent)

`mkstruct`의 멱등성을 증명하라. 힌트: `funext Q`와 `himpl_antisymm`으로 시작하라. 한정된 사후 조건을 꺼내거나 제시할 때는
`himpl_hexists_l`, `hstar_hexists`, `himpl_hexists_r`을 이용하라.
-/

theorem mkstruct_idempotent (F : Formula) : mkstruct (mkstruct F) = mkstruct F := by
  sorry

/-!
### 반복 치환의 성질에 관한 보조정리

`wpgen`의 건전성 증명에는 반복 치환 함수 `isubst`의 기본 성질 두 가지가 필요하다. 둘 다 `WPgen` 장에서 증명했다. 첫째, 빈
문맥에 대한 치환은 항등 함수다. 이 성질을 사용하면 최종 건전성 정리를 간결하게 쓸 수 있다.
-/

example (t : Trm) : isubst [] t = t := isubst_nil t

/-!
둘째, 문맥 `(x, v) :: e`에 대한 치환은 `rem x e`에 대해 치환한 뒤 `x`를 `v`로 치환하는 것과 같다. let 바인딩과 함수의
경우를 다룰 때 이 성질이 필요하다. 재귀 함수에는 바인딩이 두 개인 변형을 쓴다.
-/

example (x : String) (v : Val) (e : Ctx) (t : Trm) :
    isubst ((x, v) :: e) t = subst x v (isubst (rem x e) t) := isubst_rem x v e t

example (f x : String) (vf vx : Val) (e : Ctx) (t : Trm) :
    isubst ((f, vf) :: (x, vx) :: e) t = subst x vx (subst f vf (isubst (rem x (rem f e)) t)) :=
  isubst_rem_2 f x vf vx e t

/-!
이 보조정리들의 증명에는 이 수업의 주제와 거리가 있는 기술적인 내용이 많다. 증명은 장 끝의 선택 절에서 살펴본다.

### `wpgen`의 건전성 증명을 위한 귀납법

이제 `wpgen e t`의 건전성을 증명할 수 있다. 앞서 예고한 대로 `t`에 대한 구조적 귀납법을 사용한다. 각 구문의 증명은 두
단계로 이루어진다.

  - 먼저 `wpgen`이 생성한 맨 앞의 `mkstruct`가 건전함을 보조정리 `mkstruct_sound`로 정당화한다.
  - 이어서 그 구문에 해당하는 건전성 보조정리를 사용한다. 예를 들어 순차 실행에는 `wpgen_seq_sound`를 쓴다.

Lean에서 특별히 챙길 점이 두 가지 있다. `Trm`과 `Val` 타입은 `mutual` 블록에서 함께 정의했는데, `induction t` 전술은 이런
타입을 받지 않고 `Trm`이 상호 귀납 타입이어서 지원하지 않는다는 오류를 낸다. 그래서 `WPgen` 장의 귀납 원리
`term_induction`을 사용한다. 항 구문마다 경우가 하나씩 있으며 값은 잎으로 다룬다. 또한 바인더 안으로 들어가면 문맥이
늘어나므로 귀납 가정이 모든 문맥에 대해 성립해야 한다. `generalizing e`가 이 역할을 한다.
-/

theorem wpgen_sound_induct (e : Ctx) (t : Trm) : formulaSound (isubst e t) (wpgen e t) := by
  induction t using term_induction generalizing e with
  | valCase v => exact mkstruct_sound (wpgen_val_sound v)
  | varCase x =>
    cases h : lookup x e with
    | none => simpa [wpgen, isubst, wpgenVar, h] using mkstruct_sound (wpgen_fail_sound (.var x))
    | some v => simpa [wpgen, isubst, wpgenVar, h] using mkstruct_sound (wpgen_val_sound v)
  | funCase x t ih =>
    apply mkstruct_sound
    apply wpgen_fun_sound
    intro v
    rw [← isubst_rem]
    exact ih _
  | fixCase f x t ih =>
    apply mkstruct_sound
    apply wpgen_fix_sound
    intro vf v
    rw [← isubst_rem_2]
    exact ih _
  | appCase t u _ _ => exact mkstruct_sound (wpgen_app_sound _)
  | seqCase t u ih jh => exact mkstruct_sound (wpgen_seq_sound (ih e) (jh e))
  | letCase x t u ih jh =>
    apply mkstruct_sound
    apply wpgen_let_sound (ih e)
    intro v
    rw [← isubst_rem]
    exact jh _
  | ifCase c t u _ ih jh => exact mkstruct_sound (wpgen_if_sound (ih e) (jh e))

/-!
### 닫힌 항에 대한 `wpgen`의 건전성 명제

닫힌 항 `t`에서는 문맥 `e`를 `[]`로 놓는다. 이때 `isubst [] t`는 `t`로 단순화되어 `wpgen`의 핵심 건전성 명제를 얻는다.
(명제에 `t`가 닫힌 항이라는 가정은 필요 없다. 자유 변수에 대해서는 `mkstruct wpgenFail`이 생성되는데, 건전하기는 해도
쓸모가 없을 뿐이다.)
-/

theorem wpgen_sound (t : Trm) (Q : Post) : himpl (wpgen [] t Q) (wp t Q) := by
  simpa only [isubst_nil] using wpgen_sound_induct [] t Q

/-!
일반적으로 건전한 공식이 있으면 트리플을 증명할 수 있다. 정리 `triple_of_wpgen`은 트리플에 나오는 프로그램 `t`에 대해
`wpgen`이 계산한 공식에 이 생각을 적용한 것이다.
-/

theorem triple_of_sound_formula {t : Trm} {F : Formula} {Q : Post} {H : Hprop}
    (sound : formulaSound t F) (h : himpl H (F Q)) : triple t H Q :=
  fun s hs => sound Q s (h s hs)

theorem triple_of_wpgen {t : Trm} {H : Hprop} {Q : Post} (pre : himpl H (wpgen [] t Q)) :
    triple t H Q := himpl_trans pre (wpgen_sound t Q)

/-!
프로그램 `let x = 3 in x`에 적용해 보자. 정리를 적용하고 나면 힙 함의만 남아서 평가 규칙이 더는 필요하지 않다.
`mkstruct_erase`를 쓸 때마다 맨 앞의 `mkstruct`가 하나씩 없어진다. let 바인딩, 값 `3`, 그리고 `wpgen`이 `3`으로 바꾼 변수
`x`에 하나씩 있다.
-/

example : triple (.letIn "x" (.val (.int 3)) (.var "x")) hempty
    (fun r => hpure (r = .int 3)) := by
  apply triple_of_wpgen
  refine himpl_trans ?_ (mkstruct_erase _ _)
  refine himpl_trans ?_ (mkstruct_erase _ _)
  refine himpl_trans ?_ (mkstruct_erase _ _)
  exact fun h e => ⟨rfl, e⟩

/-!
정리 `triple_app_fun_from_wpgen`은 `triple_of_wpgen`을 함수 적용의 트리플에 맞춰 특수화한 것이다. 매개변수를 인자에 묶은
문맥에서 함수 본문에 대한 `wpgen` 공식을 얻으면 호출에 대한 트리플이 따라온다는 뜻이다. 함수를 검증할 때는 보통 여기에서
출발한다. 이 방식에 기반한 도구들은 대개 이 정리를 전술로 감싸 두지만, 여기서는 정리를 직접 적용한다.
-/

theorem triple_app_fun_from_wpgen {x : String} {v : Val} {t : Trm} {H : Hprop} {Q : Post}
    (pre : himpl H (wpgen [(x,v)] t Q)) : triple (.app (.val (.fn x t)) (.val v)) H Q := by
  intro h hp
  apply Eval.appFn
  rw [subst_eq_isubst_one]
  exact wpgen_sound_induct _ t Q h (pre h hp)

/-!
`triple_app_fix_from_wpgen`도 비슷한 역할을 하며 재귀 함수를 다룬다.
-/

theorem triple_app_fix_from_wpgen {f x : String} {v : Val} {t : Trm} {H : Hprop} {Q : Post}
    (pre : himpl H (wpgen [(f,.fixpoint f x t),(x,v)] t Q)) :
    triple (.app (.val (.fixpoint f x t)) (.val v)) H Q := by
  intro h hp
  apply Eval.appFix
  have run := wpgen_sound_induct [(f, .fixpoint f x t), (x,v)] t Q h (pre h hp)
  simpa only [wp, isubst_rem_2, rem, isubst_nil] using run

/-!
예로 함수 `fun x => x + 1`을 보자. 본문이 함수 적용이므로 그 공식은 덧셈에 대한 트리플을 요구한다. 이 트리플은 의미론에서
직접 증명한다.
-/

example (n : Int) :
    triple (.app (.val (.fn "x"
        (.app (.app (.val (.prim .add)) (.var "x")) (.val (.int 1))))) (.val (.int n)))
      hempty (fun r => hpure (r = .int (n + 1))) := by
  apply triple_app_fun_from_wpgen
  refine himpl_trans ?_ (mkstruct_erase _ _)
  refine himpl_hexists_r hempty fun h e => (hstar_pure_r _ _ _).mpr ⟨?_, e⟩
  rintro s rfl
  exact Eval.binop (.add n 1) fun _ hr => ⟨hr, rfl⟩

/-!
## 선택 학습

### 반복 치환의 성질 증명

    isubst [] t = t
    isubst ((x, v) :: e) t = subst x v (isubst (rem x e) t)

`isubst e t`는 연관 리스트 `e`의 모든 바인딩을 항 `t`에 다중 치환한 것이다. 건전성 증명에는 반복 치환의 성질 가운데 위의
두 가지가 필요하다.

Lean 증명은 `WPgen` 장에 있다. 이 절에서는 보조정리를 다시 적어 가며 증명의 구성을 설명한다. 첫 번째 성질 `isubst_nil`은
`term_induction`으로 쉽게 증명된다.

두 번째 성질 `isubst_rem`은 더 복잡하다. 두 문맥 `e`와 `f`의 '동치'를 정의하고, 동치인 문맥으로 치환하면 결과가 같음을
보인다. 또한 이어 붙인 문맥 `e ++ f`로 치환하는 것은 `e`로 치환한 뒤 `f`로 치환하는 것과 같음을 보인다. 증명에서는 변수
이름을 계속 비교한다. `by_cases h : y = x`처럼 `by_cases`로 경우를 나누고 조건식 계산은 `simp`에 맡긴다.

`subst`와 `isubst`의 관계를 나타내는 핵심 보조정리다.
-/

example (x : String) (v : Val) (t : Trm) : subst x v t = isubst [(x, v)] t :=
  subst_eq_isubst_one x v t

/-!
다음 두 보조정리는 바인딩을 삭제한 문맥에서의 조회와, 두 문맥을 이은 뒤 바인딩을 삭제하는 연산을 다룬다.
-/

example (x y : String) (e : Ctx) :
    lookup x (rem y e) = if x = y then none else lookup x e := lookup_rem x y e

example (x : String) (e f : Ctx) : rem x (e ++ f) = rem x e ++ rem x f := rem_app x e f

/-!
두 문맥에서 어떤 변수를 조회해도 결과가 같으면 두 문맥은 동치다. 바인딩을 삭제해도 동치는 보존되고, 동치인 문맥으로
치환하면 결과가 같다.
-/

example (e f : Ctx) : ctxEquiv e f = ∀ x, lookup x e = lookup x f := rfl

example (x : String) (e f : Ctx) (eq : ctxEquiv e f) : ctxEquiv (rem x e) (rem x f) :=
  ctx_equiv_rem x eq

example (t : Trm) (e f : Ctx) (eq : ctxEquiv e f) : isubst e t = isubst f t :=
  isubst_ctx_equiv t eq

/-!
이어 붙인 문맥 `e ++ f`에서 조회하는 것은 먼저 `e`에서 조회하고, 실패하면 `f`에서 조회하는 것과 같다. 이 사실을 이용한
귀납법으로 이어 붙인 문맥에서 `isubst`가 어떻게 동작하는지 증명한다.
-/

example (x : String) (e f : Ctx) :
    lookup x (e ++ f) = (lookup x e).orElse (fun _ => lookup x f) := lookup_app x e f

example (t : Trm) (e f : Ctx) : isubst (e ++ f) t = isubst f (isubst e t) := isubst_app t e f

/-!
이제 `subst x v (isubst (rem x e) t)`는 `isubst (rem x e ++ [(x, v)]) t`와 같다. 남은 일은 두 문맥 `rem x e ++ [(x, v)]`와
`(x, v) :: e`를 비교하는 것이다. `WPgen`의 증명은 조회 결과를 비교해 둘이 동치임을 바로 보인다. 두 문맥의 정의역이
서로소이면 이어 붙이는 순서가 상관없다는 사실을 이용할 수도 있다. 이 성질은 그 자체로 흥미로우므로 여기서는 두 번째
논증을 소개한다.
-/

namespace IsubstProp

def ctxDisjoint (e f : Ctx) : Prop :=
  ∀ x v w, lookup x e = some v → lookup x f = some w → False

/-!
바인딩을 삭제해도 서로소 관계는 보존된다.
-/

theorem ctx_disjoint_rem (x : String) {e f : Ctx} (d : ctxDisjoint e f) :
    ctxDisjoint (rem x e) (rem x f) := by
  intro y v w hv hw
  rw [lookup_rem] at hv hw
  by_cases h : y = x
  · simp [h] at hv
  · simp only [h, ite_false] at hv hw
    exact d y v w hv hw

/-!
정의역이 서로소이면 두 조회 중 많아야 하나만 성공하므로 어느 순서로 이어 붙여도 결과가 같다. 따라서 치환할 때 어느 쪽을
먼저 이어 붙여도 상관없다.
-/

theorem ctx_disjoint_equiv_app {e f : Ctx} (d : ctxDisjoint e f) :
    ctxEquiv (e ++ f) (f ++ e) := by
  intro x
  rw [lookup_app, lookup_app]
  cases he : lookup x e with
  | none => cases hf : lookup x f <;> rfl
  | some v =>
    cases hf : lookup x f with
    | none => rfl
    | some w => exact (d x v w he hf).elim

theorem isubst_app_swap (t : Trm) {e f : Ctx} (d : ctxDisjoint e f) :
    isubst (e ++ f) t = isubst (f ++ e) t :=
  isubst_ctx_equiv t (ctx_disjoint_equiv_app d)

/-!
이제 원하는 `isubst`의 성질을 얻는다. 문맥 `rem x e`와 `[(x, v)]`는 서로소이므로 순서를 바꿀 수 있다. 그다음
`[(x, v)] ++ rem x e`와 `(x, v) :: e`를 비교하면 된다. `e`에 `x`의 바인딩이 있더라도 어차피 맨 앞의 바인딩에 가려진다.
-/

example (x : String) (v : Val) (e : Ctx) (t : Trm) :
    isubst ((x, v) :: e) t = subst x v (isubst (rem x e) t) := by
  have d : ctxDisjoint (rem x e) [(x, v)] := by
    intro y a b ha hb
    rw [lookup_rem] at ha
    by_cases h : y = x <;> simp [lookup, h] at ha hb
  rw [subst_eq_isubst_one, ← isubst_app, isubst_app_swap t d]
  apply isubst_ctx_equiv
  intro y
  by_cases h : y = x <;> simp [lookup, lookup_rem, h]

end IsubstProp

end SLF.WPsound
