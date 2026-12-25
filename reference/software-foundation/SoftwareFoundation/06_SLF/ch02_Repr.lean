import SoftwareFoundation.«06_SLF».ch13_Records
import SoftwareFoundation.«06_SLF».ch01_Basic

/-!
# Repr: 표현 술어
-/

namespace SLF.Repr

open scoped SLF.Arrays

/-!
## 기본 내용

앞 장(`Basic`)에서는 개별 가변 셀을 조작하는 간단한 프로그램을 다루었다. 이 장에서는 리스트와 트리 같은
가변 자료구조를 조작하는 프로그램의 명세와 검증을 살펴본다. 분리 논리에서는 이런 자료구조를 _표현
술어_로 기술한다.

표현 술어는 가변 자료구조를 기술하는 힙 술어다. 예를 들어 `MList xs p`는 첫 셀이 위치 `p`에 있고,
원소들은 Lean 리스트 `xs`로 나타내는 가변 연결 리스트를 뜻한다. 이 장에서는 `MList`를 정의한 다음 이
술어로 가변 연결 리스트를 다루는 함수들을 명세하고 검증한다. 가변 트리의 표현 술어와 내부 상태를 가진
카운터 함수의 표현 술어도 살펴본다.

`Preface`에서 설명했듯이 이 장과 이후의 모든 장은 세 부분으로 구성된다.

  - _기본 내용_에서는 가장 중요한 아이디어만 소개한다.
  - _더 알아보기_에서는 핵심 결과의 의미와 그로부터 따라오는 성질을 더 깊이 설명한다. 일반적인 학습
    과정에서는 이 부분도 결국 모두 읽게 된다.
  - _선택 학습_에서는 이 주제에 시간을 더 들일 수 있는 독자를 위해 심화 내용을 다룬다.

증명을 따라가면서 앞 장의 도구 외에 몇 가지를 더 사용한다. 처음 세 가지는 `ch12_Arrays`에 있고, 나머지는
아래에서 처음 필요할 때 정의한다.

  - `slf_beta`는 인자의 개수와 관계없이 함수 호출의 본문으로 들어간다.
  - `eval_let_result`는 순수 연산의 결과를 묶는 `let`을 처리한다. `eval_let_pure`에 해당한다.
  - `eval_let_read`는 읽기 연산의 결과를 묶는 `let`을 처리하면서 상태의 기술을 유지한다.
  - `hstar_perm h`는 가정 `h`와 `hstar`의 피연산자 순서나 묶는 방식만 다른 목표를 증명한다.
  - `MList_unfold_frame`과 `MList_fold_frame`은 리스트의 첫 셀을 드러내거나 다시 감춘다.

### 리스트의 표현 술어

가변 리스트와 트리를 구현할 때는 레코드를 사용한다. 여기서는 간단히 필드 이름을 자연수로 나타낸다. 예를
들어 head 필드와 tail 필드가 있는 리스트 셀을 표현할 때 `head`는 상수 0으로, `tail`은 상수 1로 정의한다.
-/

open SLF.Hprop SLF.Triples SLF.Records

def head : Field := 0

def tail : Field := 1

/-!
힙 술어 `hrecord [(head, x), (tail, .loc q)] p`는 위치 `p`에 할당된 레코드의 head 필드에 `x`가, tail
필드에 포인터 `q`가 저장되어 있음을 나타낸다. 첫 번째 인자는 필드 이름과 값을 짝지은 리스트다. 레코드의
형식화는 `Records` 장에서 더 자세히 다룬다.

가변 리스트는 셀들이 사슬처럼 이어진 구조다. 각 셀은 다음 셀의 위치를 tail 포인터에 저장한다. 마지막
셀의 tail 필드에는 널 포인터가 들어 있다. 널 포인터는 위치 `0`, 즉 값 `Val.loc 0`으로 나타낸다.

힙 술어 `MList xs p`는 첫 셀이 위치 `p`에 있고 원소들은 리스트 `xs`로 기술되는 리스트를 나타낸다. `xs`의
구조에 따라 재귀적으로 정의한다.

  - `xs`가 비어 있으면 `p`는 널 포인터다.
  - `xs`가 `x :: xs'` 꼴이면 `p`의 head 필드에는 `x`가 들어 있다. `p`의 tail 필드에는 포인터 `q`가 들어
    있고 `MList xs' q`가 리스트의 꼬리를 나타낸다.
-/

def MList : List Val → Nat → HProp Val
  | [], p => hpure (p = 0)
  | x :: xs, p => hexists fun q : Nat =>
    hstar (hrecord [(head, x), (tail, .loc q)] p) (MList xs q)

/-!
### `MList`를 표현하는 다른 방법

증명에서는 `MList`의 정의를 등식으로 따로 적어 두고 필요한 방향으로 다시 쓰는 편이 편리하다. 빈 리스트와
비어 있지 않은 리스트에 대해 등식을 하나씩 둔다. 둘 다 정의에 따라 성립하므로 `rfl`로 증명된다.
-/

theorem MList_nil (p : Nat) : MList [] p = hpure (p = 0) := rfl

theorem MList_cons (x : Val) (xs : List Val) (p : Nat) : MList (x :: xs) p =
    hexists (fun q => hstar (hrecord [(head, x), (tail, .loc q)] p) (MList xs q)) := rfl

/-!
증명에서는 포인터 `p`가 널인지에 따라 `MList xs p`의 정의를 두 경우로 나누어 쓰는 것도 유용하다. 이는
프로그램에서 `if p == null then ... else ...`로 분기하는 방식과 맞아떨어진다. 이렇게 표현한 `MList xs p`는
다음을 말해야 한다.

  - `p`가 널이면 `xs`는 비어 있다.
  - 그렇지 않으면 `xs`는 `x :: xs'`로 분해된다. `p`의 head 필드에는 `x`가, tail 필드에는 포인터 `q`가
    들어 있으며 `MList xs' q`가 리스트의 꼬리를 나타낸다.

첫 번째 항목은 널 주소에 레코드가 저장되는 일이 없어야만 옳다. 다음 명제는 이 성질을 나타내고, 보조정리
`MList_if`는 이로부터 위의 경우 나누기를 유도한다. Lean의 `if p = 0 then ... else ...`는 명제에 따라
분기한다. 자연수의 등식은 참인지 거짓인지 판정할 수 있으므로 여기에 쓸 수 있다.
-/

/-- “모든 레코드의 주소는 널이 아니다.” 이 책의 힙에서는 거짓이다. 아래의
`not_recordNotNull`을 참고하라. -/
def RecordNotNull := ∀ (fs : Fields) (p : Nat) (h : State), hrecord fs p h → p ≠ 0

theorem MList_if (nonnull : RecordNotNull) (p : Nat) (xs : List Val) :
    SLF.Himpl.himpl (MList xs p) (if p = 0 then hpure (xs = []) else
      hexists (fun x : Val => hexists (fun q : Nat => hexists (fun tailXs : List Val =>
        hstar (hpure (xs = x :: tailXs))
          (hstar (hrecord [(head, x), (tail, .loc q)] p) (MList tailXs q)))))) := by
  intro h hm
  cases xs with
  | nil =>
    obtain ⟨he, hp⟩ := hm
    rw [ite_eq_left hp]
    exact ⟨he, rfl⟩
  | cons x xs =>
    obtain ⟨q, hq⟩ := hm
    have hn : p ≠ 0 := by
      obtain ⟨a, _, ha, _, _, _⟩ := hq
      exact nonnull _ p a ha
    rw [ite_eq_right hn]
    exact ⟨x, q, xs, (hstar_hpure_l _ _ _).mpr ⟨rfl, hq⟩⟩

private def invoke (f : Val) (args : List Val) : Term := callArgs (.val f) (args.map Term.val)

private def atLocation (R : Nat → HProp Val) : Post := fun r h => ∃ p, r = .loc p ∧ R p h

/-!
위의 두 줄임 정의는 이 장의 명세에서 사용한다. `invoke f [v₁, v₂]`는 값 `v₁`과 `v₂`에 대한 `f` 호출이다.
사후조건 `atLocation (fun p => H)`는 결과가 어떤 위치 `p`이고 최종 상태가 `H`를 만족한다는 뜻으로, 앞 장의
`locPost`와 같은 역할을 한다.

### 널 주소

`MList_if`의 가정은 자세히 살펴볼 필요가 있다. `ch03_Hprop`에서 정의한 힙은 자연수에서 값으로 가는 유한
맵이고, 주소 `0`에 셀이 있는 힙도 배제하지 않는다. 레코드를 할당하는 연산은 주소 `0`을 반환하지 않지만,
`MList xs p` 같은 사전조건은 우리 프로그램이 만든 힙만이 아니라 임의의 힙에 관해 말한다. 따라서 명제
`RecordNotNull`은 거짓이다. 주소 `0`에 저장된 빈 레코드가 반례다.
-/

theorem not_recordNotNull : ¬ RecordNotNull := by
  intro all
  refine all [] 0 (Heap.single 0 (.int 0)) ⟨0, _, _, rfl, ⟨_, _, rfl, ⟨rfl, rfl⟩, ?_, rfl⟩, ?_, ?_⟩ rfl
  · intro i
    exact .inl rfl
  · intro i
    exact .inr rfl
  · apply Heap.ext_lookup
    intro i
    simp [Heap.union, Heap.empty]

/-!
따라서 `MList_if`는 결코 적용할 수 없고, `MList xs p`만으로는 경우 나누기를 정당화할 수 없다. `p`가 널인지
검사하는 프로그램은 주소 `0`에 저장된 원소 하나짜리 리스트를 빈 리스트로 착각한다. 이런 프로그램의
명세에서는 이 상황을 배제해야 한다. 이를 위해 힙 술어에 대한 연산자를 하나 도입한다. `NonNull H`는 `H`를
만족하면서 널 주소에 셀이 없는 상태를 나타낸다.
-/

def NonNull (H : HProp Val) : HProp Val := fun h => H h ∧ h.lookup 0 = none

/-!
이 연산자는 분리 논리의 연결사와 자리를 바꿀 수 있고, 레코드에 적용하면 조건 `p ≠ 0`과 같아진다.
-/

theorem nonNull_hpure (P : Prop) : NonNull (hpure P) = hpure P :=
  hprop_eq fun _ => ⟨And.left, fun hp => ⟨hp, by rw [hp.1]; rfl⟩⟩

theorem nonNull_hexists {A : Type} (J : A → HProp Val) :
    NonNull (hexists J) = hexists (fun x => NonNull (J x)) :=
  hprop_eq fun _ => ⟨fun ⟨⟨x, hx⟩, z⟩ => ⟨x, hx, z⟩, fun ⟨x, hx, z⟩ => ⟨⟨x, hx⟩, z⟩⟩

theorem nonNull_hstar (P Q : HProp Val) :
    NonNull (hstar P Q) = hstar (NonNull P) (NonNull Q) := by
  apply hprop_eq
  intro h
  constructor
  · rintro ⟨⟨a, b, ha, hb, d, rfl⟩, zero⟩
    have both : a.lookup 0 = none ∧ b.lookup 0 = none := by
      cases ea : a.lookup 0 <;> simp_all [Heap.union]
    exact ⟨a, b, ⟨ha, both.1⟩, ⟨hb, both.2⟩, d, rfl⟩
  · rintro ⟨a, b, ⟨ha, na⟩, ⟨hb, nb⟩, d, rfl⟩
    exact ⟨⟨a, b, ha, hb, d, rfl⟩, by simp [Heap.union, na, nb]⟩

private theorem hfields_lookup_zero (fs : Fields) (p : Nat) (h : State)
    (hf : hfields fs p h) : h.lookup 0 = none := by
  induction fs generalizing h with
  | nil =>
    change h = Heap.empty at hf
    subst h
    rfl
  | cons f fs ih =>
    obtain ⟨a, b, ha, hb, _, rfl⟩ := hf
    change a = Heap.single (p + 1 + f.1) f.2 at ha
    subst a
    have ne : ¬ 0 = p + 1 + f.1 := by omega
    simp [Heap.union, Heap.single, Heap.write, Heap.empty, ne, ih b hb]

theorem nonNull_hrecord (fs : Fields) (p : Nat) :
    NonNull (hrecord fs p) = hstar (hpure (p ≠ 0)) (hrecord fs p) := by
  apply hprop_eq
  intro h
  rw [hstar_hpure_l]
  constructor
  · rintro ⟨hr, zero⟩
    refine ⟨?_, hr⟩
    rintro rfl
    obtain ⟨a, b, ha, _, _, rfl⟩ := hrecord_elim 0 fs h hr
    change a = Heap.single 0 _ at ha
    subst a
    simp [Heap.union, Heap.single, Heap.write] at zero
  · rintro ⟨ne, hr⟩
    refine ⟨hr, ?_⟩
    obtain ⟨a, b, ha, hb, _, rfl⟩ := hrecord_elim p fs h hr
    change a = Heap.single p _ at ha
    subst a
    have ne' : ¬ 0 = p := fun e => ne e.symm
    simp [Heap.union, Heap.single, Heap.write, Heap.empty, ne', hfields_lookup_zero fs p b hb]

/-!
이제 리스트에 대해 원하던 두 등식을 얻는다. 여기에는 셀의 주소가 널이 아니라는 정보도 들어 있다. 널
포인터인 경우도 정리할 수 있다. 이때 리스트는 비어 있다.
-/

theorem nonNull_MList_nil (p : Nat) : NonNull (MList [] p) = hpure (p = 0) := nonNull_hpure _

theorem nonNull_MList_cons (x : Val) (xs : List Val) (p : Nat) : NonNull (MList (x :: xs) p) =
    hexists fun q : Nat => hstar (hpure (p ≠ 0))
      (hstar (hrecord [(head, x), (tail, .loc q)] p) (NonNull (MList xs q))) := by
  simp only [MList_cons, nonNull_hexists, nonNull_hstar, nonNull_hrecord, hstar_assoc]

theorem nonNull_MList_null (xs : List Val) : NonNull (MList xs 0) = hpure (xs = []) := by
  apply hprop_eq
  intro h
  cases xs with
  | nil => simp [nonNull_MList_nil, hpure]
  | cons x xs =>
    rw [nonNull_MList_cons]
    constructor
    · rintro ⟨q, hq⟩
      exact absurd rfl ((hstar_hpure_l _ _ _).mp hq).1
    · rintro ⟨_, no⟩
      cases no

theorem MList_if_nonNull (p : Nat) (xs : List Val) :
    SLF.Himpl.himpl (NonNull (MList xs p)) (if p = 0 then hpure (xs = []) else
      hexists (fun x : Val => hexists (fun q : Nat => hexists (fun tailXs : List Val =>
        hstar (hpure (xs = x :: tailXs))
          (hstar (hrecord [(head, x), (tail, .loc q)] p) (NonNull (MList tailXs q))))))) := by
  intro h hm
  by_cases null : p = 0
  · subst p
    rw [nonNull_MList_null] at hm
    exact hm
  · rw [ite_eq_right null]
    cases xs with
    | nil =>
      rw [nonNull_MList_nil] at hm
      exact absurd hm.2 null
    | cons x xs =>
      rw [nonNull_MList_cons] at hm
      obtain ⟨q, hq⟩ := hm
      exact ⟨x, q, xs, (hstar_hpure_l _ _ _).mpr ⟨rfl, ((hstar_hpure_l _ _ _).mp hq).2⟩⟩

/-!
`MList_if_nonNull`에 제시한 함의는 역방향도 참이다. 다만 여기서는 역방향을 사용하지 않으므로 증명하지
않는다.

### 리스트 증명에 쓰는 도구

증명에서 리스트는 대개 술어 `F`로 나타낸 나머지 상태와 함께 기술된다. 다음 두 보조정리는 이런 상황에서 첫
셀을 드러내거나 다시 감춘다. 프로그램이 첫 셀에 도달하는 증명의 앞부분과, 리스트를 다시 하나로 기술해야
하는 끝부분에서 사용한다.
-/

theorem MList_unfold_frame {x : Val} {xs : List Val} {p : Nat} {F : HProp Val} {s : State}
    (hs : hstar (NonNull (MList (x :: xs) p)) F s) :
    p ≠ 0 ∧ ∃ q : Nat, hstar (hrecord [(head, x), (tail, .loc q)] p)
      (hstar (NonNull (MList xs q)) F) s := by
  rw [nonNull_MList_cons, hstar_hexists] at hs
  obtain ⟨q, hs⟩ := hs
  simp only [hstar_assoc, hstar_hpure_l] at hs
  exact ⟨hs.1, q, hs.2⟩

theorem MList_fold_frame {x : Val} {xs : List Val} {p q : Nat} {F : HProp Val} {s : State}
    (hp : p ≠ 0)
    (hs : hstar (hrecord [(head, x), (tail, .loc q)] p) (hstar (NonNull (MList xs q)) F) s) :
    hstar (NonNull (MList (x :: xs) p)) F s := by
  rw [nonNull_MList_cons, hstar_hexists]
  refine ⟨q, ?_⟩
  simp only [hstar_assoc, hstar_hpure_l]
  exact ⟨hp, hs⟩

/-!
프레임 규칙은 사용할 상태가 왼쪽에 있기를 기대하므로, 이 규칙을 적용할 때는 `hstar`의 피연산자 순서가
중요하다. 아래 매크로는 순서를 바꾸어 준다. 양쪽이 같은 정규형이 될 때까지 `hstar`의 결합 법칙과 교환
법칙으로 다시 쓴다.
-/

/-- 주어진 가정에서 `hstar`의 피연산자를 재배열한 목표를 증명한다. -/
scoped macro "hstar_perm " h:term : tactic =>
  `(tactic| simpa only [hstar_assoc, hstar_comm, hstar_comm_assoc] using $h)

/-!
마지막으로, 이 장의 거의 모든 프로그램에 나오는 `let`을 처리하는 규칙이 세 개 있다. 포인터를 널과
비교하는 두 가지 검사와 레코드 필드 읽기다. 필드 읽기의 명세 `triple_get_field_hrecord`는
`ch13_Records`에 있다. 전제 `hfields_lookup k fs = some v`는 레코드의 기술 `fs`에서 필드 `k`의 값이 `v`라는
뜻이며, 구체적인 기술이 주어지면 `rfl`로 증명된다.
-/

theorem eval_let_isNull {s : State} {x : String} {t : Term} {Q : Post} (p : Nat)
    (next : Eval s (subst x (.bool (decide (p = 0))) t) Q) :
    Eval s (.letE x (binary .eqLoc (.val (.loc p)) (.val (.loc 0))) t) Q :=
  SLF.Arrays.eval_let_result _ (Eval.eqLoc ⟨rfl, rfl⟩) next

theorem eval_let_notNull {s : State} {x : String} {t : Term} {Q : Post} (p : Nat)
    (next : Eval s (subst x (.bool (decide (p ≠ 0))) t) Q) :
    Eval s (.letE x (binary .neLoc (.val (.loc p)) (.val (.loc 0))) t) Q :=
  SLF.Arrays.eval_let_result _ (Eval.neLoc ⟨rfl, rfl⟩) next

theorem eval_let_get_field {s : State} {x : String} {t : Term} {Q : Post} (fs : Fields)
    (p : Nat) (k : Field) (v : Val) (F : HProp Val) (ok : hfields_lookup k fs = some v)
    (hs : hstar (hrecord fs p) F s)
    (next : ∀ h, hstar (hrecord fs p) F h → Eval h (subst x v t) Q) :
    Eval s (.letE x (.app (.val (val_get_field k)) (.val (.loc p))) t) Q := by
  apply SLF.Arrays.eval_let_read v (hstar (hrecord fs p) F) _ next
  simpa only [hstar_assoc] using triple_frame F (triple_get_field_hrecord fs p k v ok) s hs

/-!
### 두 가변 리스트를 제자리에서 이어 붙이기

`append`는 인자를 두 개 받는다. `p1`은 비어 있지 않은 리스트의 포인터이고, `p2`는 비어 있을 수도 있는 다른
리스트의 포인터다. 함수는 첫 번째 리스트의 마지막 셀을 수정해 그 tail이 `p2`의 첫 셀을 가리키도록 한다.
연산이 끝나면 `p1`은 두 입력 리스트를 이어 붙인 리스트를 가리킨다.

```ocaml
let rec append p1 p2 =
  if p1.tail == null
    then p1.tail <- p2
    else append p1.tail p2
```

앞 장에서처럼 Lean 코드는 `Term`과 `Val`의 생성자로 작성한다. 값 `val_get_field k`와 `val_set_field k`는
레코드의 필드 `k`를 읽고 쓰는 함수이고, `Prim.eqLoc`과 `Prim.neLoc`은 두 위치를 비교하며,
`callArgs f args`는 `f`를 인자 리스트에 적용한다.
-/

def append : Val :=
  (.fix "f" "p1"
    (.fn "p2"
      (.letE "q1" (.app (.val (val_get_field tail)) (.var "p1"))
        (.letE "b" (binary .eqLoc (.var "q1") (.val (.loc 0)))
          (.ite (.var "b")
            (callArgs (.val (val_set_field tail)) [(.var "p1"), (.var "p2")])
            (callArgs (.var "f") [(.var "q1"), (.var "p2")]))))))

/-!
`append` 함수의 명세와 증명은 아래와 같다. 많은 리스트 조작 함수의 증명이 이와 비슷한 구조를 따르므로
시간을 들여 각 단계를 직접 실행해 보는 것이 중요하다. 이후 여러 연습문제에서도 거의 같은 방식으로
증명하게 된다.

증명은 첫 번째 인자를 기술하는 리스트 `xs`에 대한 귀납법으로 진행한다. 포인터 `p₁`은 재귀 호출마다
달라지므로 일반화해야 한다. 가정 `p₁ ≠ 0`은 빈 리스트를 배제한다.
-/

theorem triple_append (xs ys : List Val) (p₁ p₂ : Nat) (hp : p₁ ≠ 0) :
    triple (invoke append [.loc p₁, .loc p₂])
      (hstar (NonNull (MList xs p₁)) (NonNull (MList ys p₂)))
      (fun _ => NonNull (MList (xs ++ ys) p₁)) := by
  induction xs generalizing p₁ with
  | nil =>
    rw [nonNull_MList_nil]
    exact triple_hpure fun null => absurd null hp
  | cons x xs ih =>
    intro s hs
    -- `p₁`이 가리키는 첫 셀을 드러낸다. `q`는 그 tail 포인터다.
    obtain ⟨_, q, hs⟩ := MList_unfold_frame hs
    slf_beta
    -- tail 필드를 읽고 그 값이 널인지 검사한다.
    apply eval_let_get_field _ p₁ tail (.loc q) _ rfl hs
    intro h hh
    apply eval_let_isNull
    apply Eval.ite
    by_cases null : q = 0
    · -- `q`가 널이면 `xs`는 비어 있다.
      subst q
      rw [nonNull_MList_null, hstar_comm_assoc, hstar_hpure_l] at hh
      obtain ⟨rfl, hh⟩ := hh
      -- 대입을 처리한 뒤 첫 셀을 다시 리스트 표현으로 접는다.
      refine eval_conseq (triple_frame _ (triple_set_field_hrecord _
        [(head, x), (tail, .loc p₂)] p₁ tail (.loc p₂) rfl) h hh) ?_
      intro _ k hk
      rw [← hstar_hempty_r (NonNull _)]
      apply MList_fold_frame hp
      rw [hstar_hempty_r]
      exact hk
    · -- 그렇지 않으면 첫 셀을 프레임으로 두고 재귀 호출에 귀납 가설을 사용한다.
      simp only [null, decide_false, Bool.false_eq_true, ite_false]
      rw [hstar_comm] at hh
      refine eval_conseq (triple_frame _ (ih q null) h hh) ?_
      intro _ k hk
      rw [← hstar_hempty_r (NonNull _)]
      apply MList_fold_frame hp
      rw [hstar_hempty_r, hstar_comm]
      exact hk

/-!
`MList_fold_frame` 앞뒤의 몇 줄은 리스트가 상태 전체인 경우를 다룬다. 이 보조정리는 프레임을 요구하므로 먼저
`← hstar_hempty_r`로 `hempty`를 프레임으로 덧붙이고, 나중에 다시 없앤다.

### 연결 리스트의 스마트 생성자

연결 리스트를 만드는 두 스마트 생성자 `mnil`과 `mcons`를 도입한다. `mnil`은 빈 리스트를 만든다. 구현은 널
포인터를 반환할 뿐이지만, 명세는 `MList [] p`를 만족하는 포인터 `p`가 반환된다고 기술한다.
-/

def mnil : Val :=
  (.fn "u"
    (.val (.loc 0)))

/-!
이론적으로는 `mnil`을 유닛 인자를 받는 함수 대신 상수로 제시해도 된다. 다만 다른 예제 프로그램처럼 함수로
다루면 프레임워크의 구성을 단순하게 유지할 수 있다.

증명에서는 빈 상태에서 값 `.loc 0`이 사후조건 `atLocation (MList [])`를 만족한다는 것을 보여야 한다.
위치로 `0`을 대입하고, 추가 자원 없이 `MList [] 0`을 얻을 수 있음을 보이면 된다. `MList [] 0`은 정의에 따라
빈 상태를 나타내는 `hpure (0 = 0)`이므로 실제로 가능하다.
-/

theorem triple_mnil : triple (invoke mnil [.unit]) hempty (atLocation (MList [])) := by
  intro s hs
  slf_beta
  apply Eval.val
  refine ⟨0, rfl, ?_⟩
  rw [MList_nil]
  exact ⟨hs, rfl⟩

/-!
각 단계가 생성자를 적용하는 것이므로 같은 증명을 항 하나로 쓸 수도 있다.
-/

theorem triple_mnil' : triple (invoke mnil [.unit]) hempty (atLocation (MList [])) :=
  fun _ hs => Eval.appFn (Eval.val ⟨0, rfl, hs, rfl⟩)

/-!
`triple_mnil` 명세 어디에도 널 포인터가 나오지 않는다. 따라서 이 명세를 사용하는 쪽에서는 가변 리스트가
내부적으로 어떻게 표현되는지 알 필요가 없다.

`mcons`는 head 필드에 `x`, tail 필드에 `q`를 담은 새 리스트 셀을 만든다. 구현은 `ch13_Records`의 함수
`val_new_hrecord_2`를 호출해 필드가 두 개인 레코드를 새로 할당하고 초기화한다. 레코드를 만드는 구체적인
방법은 `Records` 장에서 다루며 지금은 그 세부 사항까지 이해할 필요가 없다.
-/

def mcons : Val :=
  (.fn "x"
    (.fn "q"
      (callArgs (.val (val_new_hrecord_2 head tail)) [(.var "x"), (.var "q")])))

/-!
`mcons`에는 두 가지 명세가 있다. 첫 번째 명세에 따르면 이 연산은 레코드 힙 술어로 기술되는 레코드를
만든다. 이는 명세 `triple_new_hrecord_2`에서 바로 나온다.
-/

theorem triple_mcons (x q : Val) :
    triple (invoke mcons [x, q]) hempty
      (atLocation (hrecord [(head, x), (tail, q)])) := by
  intro s hs
  slf_beta
  exact SLF.Records.triple_new_hrecord_2 head tail x q rfl rfl s hs

/-!
두 번째 명세는 `mcons`로 가변 리스트를 확장할 수 있다는 것이다. 인자 `q`에 `MList xs q` 꼴의 리스트 표현이
주어지면, 함수 `mcons`가 표현 술어 `MList (x :: xs) p`를 만들어 낸다고 명시한다. 이 명세는 첫 번째 명세에서
유도할 수 있다. 프레임 규칙으로 술어 `MList xs q`를 덧붙이고, 결과 규칙으로 새 레코드와 이 리스트를 더 긴
리스트로 접으면 된다.
-/

theorem triple_mcons' (xs : List Val) (x : Val) (q : Nat) :
    triple (invoke mcons [x, .loc q]) (MList xs q) (atLocation (MList (x :: xs))) := by
  refine triple_conseq (triple_frame (MList xs q) (triple_mcons x (.loc q))) ?_ ?_
  · rw [hstar_hempty_l]
    exact SLF.Himpl.himpl_refl _
  · rintro _ _ ⟨a, b, ⟨p, rfl, record⟩, tailList, disj, rfl⟩
    exact ⟨p, rfl, q, a, b, record, tailList, disj, rfl⟩

/-!
실제로는 두 번째 명세가 더 자주 쓰인다. 첫 번째 명세가 필요할 때는 여전히 `triple_mcons`를 사용할 수
있다.

널 포인터를 검사하는 함수로 새 리스트를 순회하려면 새 셀이 널 주소에 있지 않다는 사실도 필요하다. 명세
`triple_new_hrecord_2`는 이를 말해 주지 않지만, 그 바탕이 되는 블록 할당의 명세에는 이 정보가 있다. 다음 세
보조정리는 이 정보를 되살린다. 증명은 레코드를 할당하는 과정 안쪽을 들여다보므로 처음 읽을 때는 건너뛰어도
된다.
-/

private theorem triple_alloc_cell_nonNull :
    triple (.app (.val (val_alloc_hrecord [head, tail])) (.val .unit)) hempty
      (atLocation (fun p => NonNull (hrecord [(head, .uninit), (tail, .uninit)] p))) := by
  intro s hs
  apply Eval.appFn
  apply SLF.Arrays.eval_let_result (.int 3) (Eval.add ⟨rfl, rfl⟩)
  refine Eval.letE (SLF.Arrays.triple_alloc 3 (by decide) s hs) ?_
  rintro _ h ⟨p, rfl, mem⟩
  rw [hstar_comm, hstar_hpure_l] at mem
  obtain ⟨ne, mem⟩ := mem
  refine Eval.seq (triple_frame _ (SLF.Rules.triple_set p .uninit (.int 2)) h mem) ?_
  intro _ k hk
  refine Eval.val ⟨p, rfl, ?_⟩
  dsimp only
  rw [nonNull_hrecord, hstar_hpure_l]
  refine ⟨ne, 2, ?_⟩
  change hstar (SLF.Arrays.hheader 2 p) (hstar (hfields [(head, .uninit), (tail, .uninit)] p)
    (hpure (maps_all_fields 2 [(head, .uninit), (tail, .uninit)]))) k
  rw [hstar_comm (hfields _ _), hstar_comm_assoc, hstar_hpure_l]
  exact ⟨rfl, hk⟩

theorem triple_mcons_nonNull (x q : Val) :
    triple (invoke mcons [x, q]) hempty
      (atLocation (fun p => NonNull (hrecord [(head, x), (tail, q)] p))) := by
  intro s hs
  slf_beta
  slf_beta
  refine Eval.letE (triple_alloc_cell_nonNull s hs) ?_
  rintro _ h ⟨p, rfl, hp⟩
  rw [nonNull_hrecord, hstar_hpure_l] at hp
  obtain ⟨ne, hp⟩ := hp
  refine Eval.seq (triple_set_field_hrecord _ [(head, x), (tail, .uninit)] p head x rfl h hp) ?_
  intro _ h' hp'
  refine Eval.seq (triple_set_field_hrecord _ [(head, x), (tail, q)] p tail q rfl h' hp') ?_
  intro _ _ hf
  refine Eval.val ⟨p, rfl, ?_⟩
  dsimp only
  rw [nonNull_hrecord, hstar_hpure_l]
  exact ⟨ne, hf⟩

theorem triple_mcons_nonNull' (xs : List Val) (x : Val) (q : Nat) :
    triple (invoke mcons [x, .loc q]) (NonNull (MList xs q))
      (atLocation (fun p => NonNull (MList (x :: xs) p))) := by
  refine triple_conseq (triple_frame (NonNull (MList xs q)) (triple_mcons_nonNull x (.loc q))) ?_ ?_
  · rw [hstar_hempty_l]
    exact SLF.Himpl.himpl_refl _
  · rintro _ _ ⟨a, b, ⟨p, rfl, record⟩, list, disj, rfl⟩
    rw [nonNull_hrecord, hstar_hpure_l] at record
    refine ⟨p, rfl, ?_⟩
    dsimp only
    rw [nonNull_MList_cons]
    exact ⟨q, (hstar_hpure_l _ _ _).mpr ⟨record.1, a, b, record.2, list, disj, rfl⟩⟩

/-!
이어서 가변 리스트의 대표적인 연산들을 살펴본다. 각 연산을 통해 자주 쓰이는 증명 방식을 하나씩 볼 수
있다. 모두 포인터가 널인지 검사하므로 명세에는 `NonNull (MList xs p)`를 사용한다. `MList xs p`만으로 쓴 명세는
성립하지 않는다. 널 주소에 관한 절에서 설명했듯이, 비어 있지 않은 리스트가 주소 `0`에 저장되어 있으면
프로그램이 이를 빈 리스트로 취급하기 때문이다.

### 리스트 복사 함수

`mcopy`는 가변 연결 리스트를 받아 `mnil`과 `mcons`를 사용해 원본과 독립적인 복사본을 만든다.

```ocaml
let rec mcopy p =
  if p == null
    then mnil ()
    else mcons (p.head) (mcopy p.tail)
```
-/

def mcopy : Val :=
  (.fix "f" "p"
    (.letE "b" (binary .eqLoc (.var "p") (.val (.loc 0)))
      (.ite (.var "b")
        (callArgs (.val mnil) [(.val .unit)])
        (.letE "x" (.app (.val (val_get_field head)) (.var "p"))
          (.letE "q" (.app (.val (val_get_field tail)) (.var "p"))
            (.letE "q2" (callArgs (.var "f") [(.var "q")])
              (callArgs (.val mcons) [(.var "x"), (.var "q2")])))))))

/-!
`mcopy`의 사전조건은 `MList xs p`로 나타낸 연결 리스트를 요구한다. 사후조건에 따르면 원래의 리스트
`MList xs p`가 그대로 있고, 함수가 반환한 포인터 `p'`에는 `MList xs p'`로 나타낸 리스트가 있다. 두 리스트의
메모리가 완전히 분리되어 서로 독립적이라는 점이 분리 논리곱에 나타난다.

증명 구조는 앞의 예와 비슷하다. 증명을 따라가면서 다음 지점을 찾아보라.

  - `mnil`이 빈 리스트를 만드는 곳
  - 재귀 호출이 위치 `q'`에 꼬리의 복사본을 만드는 곳
  - `mcons`가 위치 `p'`에 리스트 전체의 복사본을 만드는 곳
-/

theorem triple_mcopy (xs : List Val) (p : Nat) :
    triple (invoke mcopy [.loc p]) (NonNull (MList xs p))
      (atLocation (fun p' => hstar (NonNull (MList xs p)) (NonNull (MList xs p')))) := by
  induction xs generalizing p with
  | nil =>
    intro s hs
    rw [nonNull_MList_nil] at hs
    obtain ⟨empty, rfl⟩ := hs
    slf_beta
    apply eval_let_isNull
    apply Eval.ite
    refine eval_conseq (triple_mnil s empty) ?_
    rintro _ h ⟨p', rfl, hp'⟩
    refine ⟨p', rfl, ?_⟩
    dsimp only
    rw [nonNull_MList_nil, nonNull_MList_nil, hstar_hpure_l]
    exact ⟨rfl, hp'⟩
  | cons x xs ih =>
    intro s hs
    rw [← hstar_hempty_r (NonNull _)] at hs
    obtain ⟨hp, q, hs⟩ := MList_unfold_frame hs
    rw [hstar_hempty_r] at hs
    slf_beta
    apply eval_let_isNull
    apply Eval.ite
    simp only [hp, decide_false, Bool.false_eq_true, ite_false]
    apply eval_let_get_field _ p head x _ rfl hs
    intro h hh
    apply eval_let_get_field _ p tail (.loc q) _ rfl hh
    intro h hh
    -- 재귀 호출이 꼬리를 복사한다. 첫 셀은 프레임이다.
    rw [hstar_comm] at hh
    refine Eval.letE (triple_frame _ (ih q) h hh) ?_
    rintro _ _ ⟨a, b, ⟨q', rfl, lists⟩, cell, d, rfl⟩
    have hk : hstar (hstar (NonNull (MList xs q)) (NonNull (MList xs q')))
        (hrecord [(head, x), (tail, .loc q)] p) (a.union b) := ⟨a, b, lists, cell, d, rfl⟩
    -- `mcons` 호출이 복사본을 확장한다. 원래 리스트는 프레임이다.
    have hk : hstar (NonNull (MList xs q')) (hstar (hrecord [(head, x), (tail, .loc q)] p)
        (NonNull (MList xs q))) (a.union b) := by hstar_perm hk
    refine eval_conseq (triple_frame _ (triple_mcons_nonNull' xs x q') _ hk) ?_
    rintro _ _ ⟨a, b, ⟨p', rfl, copy⟩, original, d, rfl⟩
    refine ⟨p', rfl, ?_⟩
    apply MList_fold_frame (q := q) hp
    have done : hstar (NonNull (MList (x :: xs) p')) (hstar (hrecord [(head, x), (tail, .loc q)] p)
        (NonNull (MList xs q))) (a.union b) := ⟨a, b, copy, original, d, rfl⟩
    hstar_perm done

/-!
### 리스트 길이 함수

`mlength`는 가변 연결 리스트의 길이를 계산한다.

```ocaml
let rec mlength p =
  if p == null
    then 0
    else 1 + mlength p.tail
```
-/

def mlength : Val :=
  (.fix "f" "p"
    (.letE "b" (binary .eqLoc (.var "p") (.val (.loc 0)))
      (.ite (.var "b")
        (.val (.int 0))
        (.letE "q" (.app (.val (val_get_field tail)) (.var "p"))
          (.letE "n" (callArgs (.var "f") [(.var "q")])
            (binary .add (.var "n") (.val (.int 1))))))))

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (triple_mlength)

`mlength`의 정확성을 증명하라. 힌트: 마지막에 나오는, 정수로 본 `xs.length + 1`과 `x :: xs`의 길이 사이의
등식은 `simp`로 증명된다.
-/

theorem triple_mlength (xs : List Val) (p : Nat) :
    triple (invoke mlength [.loc p]) (NonNull (MList xs p))
      (fun r => hstar (hpure (r = .int xs.length)) (NonNull (MList xs p))) := by
  sorry

/-!
### 리스트 길이를 구하는 다른 방법

이번에는 지금까지 방문한 셀 수를 보조 참조 셀에 기록하는 방식으로 `mlength`를 구현한다. 리스트를
재귀적으로 순회하면서 셀을 하나 방문할 때마다 참조 셀의 값을 1씩 늘린다.

```ocaml
let rec acclength c p =
  if p == null
    then ()
    else (incr c; acclength c p.tail)

let mlength' p =
  let c = ref 0 in
  acclength c p;
  !c
```

우리가 작성한 `mlength'`는 마지막에 `Basic` 장에서 정의한 `get_and_free`를 호출해 카운터를 읽고 해제한다.
-/

def acclength : Val :=
  (.fix "f" "c"
    (.fn "p"
      (.letE "b" (binary .neLoc (.var "p") (.val (.loc 0)))
        (.ite (.var "b")
          (.seq (callArgs (.val SLF.Basic.incr) [(.var "c")])
            (.letE "q" (.app (.val (val_get_field tail)) (.var "p"))
              (callArgs (.var "f") [(.var "c"), (.var "q")])))
          (.val .unit)))))

def mlength' : Val :=
  (.fn "p"
    (.letE "c" (callArgs (.val (.prim .alloc)) [(.val (.int 0))])
      (.seq (callArgs (.val acclength) [(.var "c"), (.var "p")])
        (callArgs (.val SLF.Basic.get_and_free) [(.var "c")]))))

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (triple_mlength')

`mlength'`의 정확성을 증명하라. 힌트: 먼저 재귀 함수 `acclength`의 명세를 나타내는 보조정리
`triple_acclength`를 작성하라. 귀납법을 쓸 때 어떤 변수를 일반화해야 하는지 확인하라. 그런 다음 보조 함수
호출에는 `triple_acclength`를, 할당에는 `SLF.Rules.triple_ref`를, 마지막 호출에는
`SLF.Basic.triple_get_and_free`를 사용해 증명을 완성하라. `(n + 1) + m = n + (m + 1)` 같은 산술 등식은
`omega`로 증명된다.
-/

theorem triple_mlength' (xs : List Val) (p : Nat) :
    triple (invoke mlength' [.loc p]) (NonNull (MList xs p))
      (fun r => hstar (hpure (r = .int xs.length)) (NonNull (MList xs p))) := by
  sorry

/-!
### 리스트 메모리 해제 함수

`mfree`는 주어진 리스트의 모든 셀을 해제한다. 각 셀은 레코드이므로 기본 연산 `Prim.deleteBlock`으로 해제할
수 있으며, 아래에서는 이를 `delete`로 적는다. 리스트를 재귀적으로 순회하면서 각 셀의 tail 포인터를 먼저
읽은 뒤 그 셀에 `delete`를 호출한다.

```ocaml
let rec mfree p =
  if p != null then begin
    let q = p.tail in
    delete p;
    mfree q
  end
```
-/

def mfree : Val :=
  (.fix "f" "p"
    (.letE "b" (binary .neLoc (.var "p") (.val (.loc 0)))
      (.ite (.var "b")
        (.letE "q" (.app (.val (val_get_field tail)) (.var "p"))
          (.seq (callArgs (.val (.prim .deleteBlock)) [(.var "p")])
            (callArgs (.var "f") [(.var "q")])))
        (.val .unit))))

/-!
이 함수에 관해 추론하려면 레코드 해제의 명세가 필요하다. 이 연산은 레코드 전체를 소비하고 빈 상태를 남긴다.
의미론에서 `deleteBlock`은 해제할 셀의 개수를 필드 앞에 저장된 헤더 셀에서 찾는다. 따라서 증명에서는
레코드가 자신의 길이로 시작하는 연속된 블록임을 보인다. 처음 읽을 때는 증명을 건너뛰어도 된다.
연습문제에는 명제만 필요하다.
-/

private theorem hrange_eq_cells (xs : List Val) (p : Nat) (h : State)
    (hh : SLF.Arrays.hrange xs p h) : h = cells p xs := by
  induction xs generalizing p h with
  | nil => exact hh
  | cons x xs ih =>
    obtain ⟨a, b, ha, hb, _, rfl⟩ := hh
    rw [ih (p + 1) b hb]
    exact congrArg (Heap.union · _) ha

theorem triple_delete_hrecord (fs : Fields) (p : Nat) :
    triple (unary .deleteBlock (.val (.loc p))) (hrecord fs p) (fun _ => hempty) := by
  rintro s ⟨n, a, b, ha, ⟨c, e, hc, ⟨he, keys⟩, _, rfl⟩, d, rfl⟩
  have len : n = fs.length := by
    simpa [maps_all_fields] using (congrArg List.length keys).symm
  subst n
  subst e
  rw [hfields_eq_hrange fs.length (fs.map Prod.snd) p fs keys (by simp) rfl] at hc
  have hc := hrange_eq_cells _ _ _ hc
  have shape : a.union (c.union Heap.empty) =
      (cells p (.int (fs.map Prod.snd).length :: fs.map Prod.snd)).union Heap.empty := by
    apply Heap.ext_lookup
    intro i
    rw [show a = Heap.single p (.int fs.length) from ha, hc]
    simp only [cells, List.length_map, Heap.union, Heap.empty]
    cases (Heap.single p (Val.int fs.length)).lookup i <;> simp
  rw [shape]
  exact Eval.deleteBlock (fun _ => .inr rfl) rfl

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (triple_mfree)

함수 `mfree`를 검증하라. 사전조건은 리스트 전체를 요구한다. 사후조건은 빈 힙이다. 리스트가 통째로
해제되었기 때문이다.
-/

theorem triple_mfree (xs : List Val) (p : Nat) :
    triple (invoke mfree [.loc p]) (NonNull (MList xs p)) (fun _ => hempty) := by
  sorry

/-!
### 제자리에서 리스트를 뒤집는 함수

`mrev`는 가변 리스트를 가리키는 포인터를 받아 원소 순서를 뒤집은 리스트의 포인터를 반환한다. 출력
리스트를 만들 때 입력 리스트의 셀을 그대로 재사용하기 때문에 이를 ‘제자리(in-place)’ 연산이라고 한다.

```ocaml
let rec mrev_aux p1 p2 =
  if p2 == null
    then p1
    else (let p3 = p2.tail in
          p2.tail <- p1;
          mrev_aux p2 p3)

let mrev p =
  mrev_aux null p
```
-/

def mrev_aux : Val :=
  (.fix "f" "p1"
    (.fn "p2"
      (.letE "b" (binary .eqLoc (.var "p2") (.val (.loc 0)))
        (.ite (.var "b")
          (.var "p1")
          (.letE "p3" (.app (.val (val_get_field tail)) (.var "p2"))
            (.seq (callArgs (.val (val_set_field tail)) [(.var "p2"), (.var "p1")])
              (callArgs (.var "f") [(.var "p2"), (.var "p3")])))))))

def mrev : Val :=
  (.fn "p"
    (callArgs (.val mrev_aux) [(.val (.loc 0)), (.var "p")]))

/-!
#### 연습문제: 별 4개, 표준, 선택 (triple_mrev)

`mrev_aux`와 `mrev`의 정확성을 증명하라. 이번에도 먼저 재귀 함수 `mrev_aux`의 명세를 나타내는 보조정리
`triple_mrev_aux`를 작성하라. 귀납법을 쓸 때는 적절한 변수들을 일반화해야 한다.

이어서 `triple_mrev_aux`를 사용해 `mrev`에 대한 증명을 완성하라. 힌트: 등식 `nonNull_MList_nil 0`과
`hstar_hpure_l`로 추가 자원 없이 빈 리스트를 만들어야 한다. `reverse`와 `++`가 나오는 리스트 등식은
`simp`로 증명된다. 목표에 남은 프로그램이 계산되지 않은 치환과 함께 표시되면
`change`로 이를 실제 호출의 형태로 바꿀 수 있다. 예를 들어
`change Eval _ (invoke mrev_aux [.loc 0, .loc p]) _`처럼 쓰며, 인자는 직접 적어야 한다.
-/

theorem triple_mrev (xs : List Val) (p : Nat) :
    triple (invoke mrev [.loc p]) (NonNull (MList xs p))
      (atLocation (fun q => NonNull (MList xs.reverse q))) := by
  sorry

/-!
## 더 알아보기

이 장의 나머지 부분에서는 더 복잡한 자료구조와 알고리즘을 형식적으로 검증한다. 이후의 장에서는 지금까지
사용한 프로그램 검증 프레임워크를 어떻게 구성하는지 설명한다.

두 주제는 서로 독립적이다. 시간이 있고 프로그램 검증의 실제 활용에 관심이 있다면 이 장을 끝까지 읽고
다음 장으로 넘어가면 된다. 분리 논리 자체의 구성 방법이 더 궁금하다면 먼저 다음 장을 읽고 나중에 이
부분으로 돌아와도 무방하다.

### 리스트와 크기로 표현한 스택

이번 절에서는 스택의 크기를 상수 시간에 읽을 수 있는 가변 스택을 구현한다. 스택은 필드가 두 개인
레코드다. 한 필드는 가변 연결 리스트의 포인터를, 다른 필드는 그 리스트의 길이를 정수로 저장한다. 구현에는
빈 스택을 할당하는 `create`, 크기를 읽는 `sizeof`, 스택의 맨 위 원소를 조작하는 `push`, `top`, `pop`이
있다.

```ocaml
type 'a stack = {
  data : 'a list;
  size : int }

let create () =
  { data = null;
    size = 0 }

let sizeof s =
  s.size

let push s x =
  s.data <- mcons x s.data;
  s.size <- s.size + 1

let top s =
  let p = s.data in
  p.head

let pop s =
  let p = s.data in
  let x = p.head in
  let q = p.tail in
  delete p;
  s.data <- q;
  s.size <- s.size - 1;
  x
```

상수 `data`와 `size`는 스택의 레코드 필드를 가리키는 식별자다.
-/

def data : Field := 0

def size : Field := 1

/-!
스택의 표현 술어는 `Stack xs s` 꼴이다. `s`는 스택을 나타내는 레코드의 위치이고 `xs`는 스택에 저장된
원소들의 리스트다. 내부의 가변 리스트는 `MList xs p`로 나타낸다. 이때 `p`는 레코드의 첫 번째 필드에 저장된
위치다.
-/

def Stack (xs : List Val) (s : Nat) : HProp Val := hexists fun p : Nat =>
  hstar (hrecord [(data, .loc p), (size, .int xs.length)] s) (MList xs p)

/-!
`Stack`의 정의에서는 가변 리스트의 위치를 존재 한정자로 묶기 때문에 술어 밖으로 그 위치가 드러나지 않는다.
스택의 크기도 `xs.length`에서 구할 수 있으므로 따로 노출하지 않는다. 스택 연산은 포인터가 널인지 검사하지
않으므로 이 절에서는 `NonNull`이 필요 없다. 먼저 `create`와 `sizeof`의 명세와 검증을 살펴보자.
-/

def create : Val :=
  (.fn "u"
    (callArgs (.val (val_new_hrecord_2 data size)) [(.val (.loc 0)), (.val (.int 0))]))

/-!
증명에서는 레코드 할당의 명세를 사용한 뒤, `hempty`와 같은 빈 리스트 `MList [] 0`을 덧붙인다.
-/

theorem triple_create : triple (invoke create [.unit]) hempty (atLocation (Stack [])) := by
  intro h hh
  slf_beta
  refine eval_conseq (SLF.Records.triple_new_hrecord_2 data size (.loc 0) (.int 0) rfl rfl h hh) ?_
  rintro _ s ⟨p, rfl, hp⟩
  refine ⟨p, rfl, 0, ?_⟩
  have emp : MList [] 0 = hempty := hprop_eq fun _ => ⟨And.left, fun e => ⟨e, rfl⟩⟩
  change hstar _ (MList [] 0) s
  rw [emp, hstar_hempty_r]
  exact hp

/-!
`sizeof`는 스택의 `size` 필드에 저장된 값을 반환한다. 증명의 첫 줄에서는 `Stack xs s`에 존재 한정된 포인터
`p`를 꺼내고, 마지막 줄에서 다시 감춘다.
-/

def sizeof : Val :=
  (.fn "p"
    (.app (.val (val_get_field size)) (.var "p")))

theorem triple_sizeof (xs : List Val) (s : Nat) :
    triple (invoke sizeof [.loc s]) (Stack xs s) (fun r => hstar (hpure (r = .int xs.length)) (Stack xs s)) := by
  rintro h ⟨p, hs⟩
  slf_beta
  let fs : Fields := [(data, .loc p), (size, .int xs.length)]
  have lookup : hfields_lookup size fs = some (.int xs.length) := rfl
  refine eval_conseq (triple_frame (MList xs p) (triple_get_field_hrecord fs s size _ lookup) h hs) ?_
  intro r h' hr
  rw [hstar_assoc, hstar_hpure_l] at hr
  exact (hstar_hpure_l _ _ _).mpr ⟨hr.1, p, hr.2⟩

/-!
`push`는 리스트의 맨 앞에 원소를 추가하고 크기 필드의 값을 1 늘린다.
-/

def push : Val :=
  (.fn "s"
    (.fn "x"
      (.letE "p" (.app (.val (val_get_field data)) (.var "s"))
        (.letE "p2" (callArgs (.val mcons) [(.var "x"), (.var "p")])
          (.seq (callArgs (.val (val_set_field data)) [(.var "s"), (.var "p2")])
            (.letE "n" (.app (.val (val_get_field size)) (.var "s"))
              (.letE "n2" (binary .add (.var "n") (.val (.int 1)))
                (callArgs (.val (val_set_field size)) [(.var "s"), (.var "n2")]))))))))

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (triple_push)

`push` 연산의 다음 명세를 증명하라.
-/

theorem triple_push (xs : List Val) (s : Nat) (x : Val) :
    triple (invoke push [.loc s, x]) (Stack xs s) (fun _ => Stack (x :: xs) s) := by
  sorry

/-!
`pop`은 리스트의 첫 원소를 꺼내고 `data` 필드가 리스트의 꼬리를 가리키도록 바꾼 뒤 크기 필드의 값을 1
줄인다.
-/

def pop : Val :=
  (.fn "s"
    (.letE "p" (.app (.val (val_get_field data)) (.var "s"))
      (.letE "x" (.app (.val (val_get_field head)) (.var "p"))
        (.letE "p2" (.app (.val (val_get_field tail)) (.var "p"))
          (.seq (callArgs (.val (.prim .deleteBlock)) [(.var "p")])
            (.seq (callArgs (.val (val_set_field data)) [(.var "s"), (.var "p2")])
              (.letE "n" (.app (.val (val_get_field size)) (.var "s"))
                (.letE "n2" (binary .sub (.var "n") (.val (.int 1)))
                  (.seq (callArgs (.val (val_set_field size)) [(.var "s"), (.var "n2")])
                    (.var "x"))))))))))

/-!
#### 연습문제: 별 4개, 표준, 특히 유용 (triple_pop)

`pop` 연산의 다음 명세를 증명하라. 앞의 증명처럼 `Stack`의 정의를 열어야 하며, 증명 도중에 `xs`의 형태에
따라 경우를 나누면 된다.
-/

theorem triple_pop (xs : List Val) (s : Nat) (nonempty : xs ≠ []) :
    triple (invoke pop [.loc s]) (Stack xs s)
      (fun x => hexists (fun ys : List Val => hstar (hpure (xs = x :: ys)) (Stack ys s))) := by
  sorry

/-!
`top`은 리스트의 첫 원소를 제거하지 않고 읽어 반환한다.
-/

def top : Val :=
  (.fn "s"
    (.letE "p" (.app (.val (val_get_field data)) (.var "s"))
      (.app (.val (val_get_field head)) (.var "p"))))

/-!
#### 연습문제: 별 2개, 표준, 선택 (triple_top)

`top` 연산의 다음 명세를 증명하라.
-/

theorem triple_top (xs : List Val) (s : Nat) (nonempty : xs ≠ []) :
    triple (invoke top [.loc s]) (Stack xs s)
      (fun x => hexists (fun ys : List Val => hstar (hpure (xs = x :: ys)) (Stack xs s))) := by
  sorry

/-!
### 트리 표현 술어 `MTree`의 형식화

이 절에서는 연결 리스트에 적용한 방법을 각 노드에 정수를 저장하는 이진 트리로 확장한다. 가변 리스트를
Lean의 순수 함수형 리스트로 명세했듯이, 가변 이진 트리는 트리를 나타내는 귀납 타입으로 명세한다.

다음은 `Tree` 타입의 귀납적 정의다. 잎은 생성자 `Tree.leaf`로 나타내고, 노드는 `Tree.node n l r`로
나타낸다. 여기서 `n`은 정수이고 `l`과 `r`은 두 부분 트리다.
-/

inductive Tree where
  | leaf
  | node (n : Int) (left right : Tree)

/-!
가변 트리를 조작하는 프로그램에서는 빈 트리를 널 포인터로, 노드를 메모리에 있는 세 필드짜리 레코드로
나타낸다. 첫 필드 "item"에는 정수를 저장한다. 나머지 두 필드 "left"와 "right"에는 각각 왼쪽과 오른쪽
부분 트리의 포인터를 저장한다.
-/

def item : Field := 0

def left : Field := 1

def right : Field := 2

/-!
힙 술어 `hrecord [(item, .int n), (left, .loc p₁), (right, .loc p₂)] p`는 위치 `p`에 할당되어 정수 `n`과 두
포인터 `p₁`, `p₂`를 저장하는 레코드를 나타낸다.

타입이 `HProp Val`인 표현 술어 `MTree t p`는 위치 `p`를 루트로 하는 가변 트리 구조가 논리적 트리 `t`를
나타낸다는 뜻이다. 이 술어는 `t`의 구조에 따라 재귀적으로 정의한다.

  - `t`가 잎이면 `p`는 널 포인터다.
  - `t`가 노드 `.node n l r`이면 위치 `p`에는 `n`, `p₁`, `p₂`를 필드 값으로 가지는 레코드가 있고
    `MTree l p₁`과 `MTree r p₂`가 두 부분 트리를 나타낸다.
-/

def MTree : Tree → Nat → HProp Val
  | .leaf, p => hpure (p = 0)
  | .node n l r, p => hexists fun p₁ : Nat => hexists fun p₂ : Nat =>
    hstar (hrecord [(item, .int n), (left, .loc p₁), (right, .loc p₂)] p)
      (hstar (MTree l p₁) (MTree r p₂))

/-!
### `MTree`를 표현하는 다른 방법

`MList`의 경우처럼 `MTree`의 정의를 다시 쓴 보조정리를 마련해 두면 증명에 유용하다. 처음 두 정리는 잎과
노드에서 정의를 접거나 펼치는 규칙에 해당한다.
-/

theorem MTree_leaf (p : Nat) : MTree .leaf p = hpure (p = 0) := rfl

theorem MTree_Node (p : Nat) (n : Int) (l r : Tree) : MTree (.node n l r) p =
    hexists (fun p₁ : Nat => hexists (fun p₂ : Nat =>
      hstar (hrecord [(item, .int n), (left, .loc p₁), (right, .loc p₂)] p)
        (hstar (MTree l p₁) (MTree r p₂)))) := rfl

/-!
세 번째 정리는 `p`가 널 포인터인지에 따라 경우를 나누어 `MTree t p`를 표현한다. 이 형태는 트리를 다루는
함수의 코드에서 일반적으로 사용하는 분기와 일치한다. `MList_if`와 마찬가지로 우리 모델에서는 거짓인 가정
`RecordNotNull`에 기대고 있다.
-/

theorem MTree_if (nonnull : RecordNotNull) (p : Nat) (t : Tree) :
    SLF.Himpl.himpl (MTree t p) (if p = 0 then hpure (t = .leaf) else
      hexists (fun n : Int => hexists (fun p₁ : Nat => hexists (fun p₂ : Nat =>
        hexists (fun l : Tree => hexists (fun r : Tree => hstar (hpure (t = .node n l r))
          (hstar (hrecord [(item, .int n), (left, .loc p₁), (right, .loc p₂)] p)
            (hstar (MTree l p₁) (MTree r p₂))))))))) := by
  intro h ht
  cases t with
  | leaf =>
    obtain ⟨he, hp⟩ := ht
    rw [ite_eq_left hp]
    exact ⟨he, rfl⟩
  | node n l r =>
    obtain ⟨p₁, p₂, hnode⟩ := ht
    have hn : p ≠ 0 := by
      obtain ⟨a, _, ha, _, _, _⟩ := hnode
      exact nonnull _ p a ha
    rw [ite_eq_right hn]
    exact ⟨n, p₁, p₂, l, r, (hstar_hpure_l _ _ _).mpr ⟨rfl, hnode⟩⟩

/-!
실제로 사용할 수 있는 형태에는 리스트에서처럼 `NonNull`을 붙인다. 먼저 두 등식을 쓰고, 이어서 프레임 `F`가
있을 때 루트 노드를 드러내거나 다시 감추는 두 보조정리를 쓴다. 이후의 증명에서는 이 정리들만 사용하고
`MTree`의 정의는 펼치지 않는다.
-/

theorem nonNull_MTree_leaf (p : Nat) : NonNull (MTree .leaf p) = hpure (p = 0) := nonNull_hpure _

theorem nonNull_MTree_node (p : Nat) (n : Int) (l r : Tree) : NonNull (MTree (.node n l r) p) =
    hexists fun p₁ : Nat => hexists fun p₂ : Nat => hstar (hpure (p ≠ 0))
      (hstar (hrecord [(item, .int n), (left, .loc p₁), (right, .loc p₂)] p)
        (hstar (NonNull (MTree l p₁)) (NonNull (MTree r p₂)))) := by
  simp only [MTree_Node, nonNull_hexists, nonNull_hstar, nonNull_hrecord, hstar_assoc]

theorem MTree_unfold_frame {n : Int} {l r : Tree} {p : Nat} {F : HProp Val} {s : State}
    (hs : hstar (NonNull (MTree (.node n l r) p)) F s) :
    p ≠ 0 ∧ ∃ p₁ p₂ : Nat, hstar (hrecord [(item, .int n), (left, .loc p₁), (right, .loc p₂)] p)
      (hstar (NonNull (MTree l p₁)) (hstar (NonNull (MTree r p₂)) F)) s := by
  rw [nonNull_MTree_node, hstar_hexists] at hs
  obtain ⟨p₁, hs⟩ := hs
  rw [hstar_hexists] at hs
  obtain ⟨p₂, hs⟩ := hs
  simp only [hstar_assoc, hstar_hpure_l] at hs
  exact ⟨hs.1, p₁, p₂, hs.2⟩

theorem MTree_fold_frame {n : Int} {l r : Tree} {p p₁ p₂ : Nat} {F : HProp Val} {s : State}
    (hp : p ≠ 0)
    (hs : hstar (hrecord [(item, .int n), (left, .loc p₁), (right, .loc p₂)] p)
      (hstar (NonNull (MTree l p₁)) (hstar (NonNull (MTree r p₂)) F)) s) :
    hstar (NonNull (MTree (.node n l r) p)) F s := by
  rw [nonNull_MTree_node, hstar_hexists]
  refine ⟨p₁, ?_⟩
  dsimp only
  rw [hstar_hexists]
  refine ⟨p₂, ?_⟩
  simp only [hstar_assoc, hstar_hpure_l]
  exact ⟨hp, hs⟩

/-!
### `MTree`의 추론을 돕는 도구

트리에 대한 재귀 함수를 추론할 때는 부분 트리에 대해 명세를 가정할 수 있는 귀납 원리가 필요하다.
`induction t` 전술이 두 부분 트리 각각에 대한 가설과 함께 이 원리를 제공한다. 같은 원리를 정초 순서로
표현할 수도 있다. `TreeSub l t`는 `l`이 `t`의 왼쪽 또는 오른쪽 부분 트리라는 뜻이고, `tree_sub_wf`는 이
관계가 정초임을 증명한다. 재귀가 트리의 모양을 그대로 따르지 않을 때는 이 형태를 `termination_by`나
`WellFounded.induction`과 함께 쓰면 편리하다.
-/

inductive TreeSub : Tree → Tree → Prop where
  | leftChild (n l r) : TreeSub l (.node n l r)
  | rightChild (n l r) : TreeSub r (.node n l r)

theorem tree_sub_wf : WellFounded TreeSub := by
  constructor
  intro t
  induction t with
  | leaf => exact .intro _ (fun _ h => by cases h)
  | node n l r il ir =>
    exact .intro _ (fun _ h => by cases h <;> assumption)

/-!
필드가 세 개인 레코드로 새 트리 노드를 할당하기 위해 원소와 두 포인터를 받는 `mnode` 연산을 도입한다. 첫
번째 명세는 레코드의 할당을 기술한다. 증명은 코드를 따라간다. 초기화되지 않은 필드를 가진 레코드를
할당하고, 세 필드를 차례로 쓴 뒤 포인터를 반환한다.
-/

def mnode : Val := .fn "x" <| .fn "l" <| .fn "r" <|
  .letE "p" (.app (.val (val_alloc_hrecord [item, left, right])) (.val .unit)) <|
  .seq (callArgs (.val (val_set_field item)) [.var "p", .var "x"]) <|
  .seq (callArgs (.val (val_set_field left)) [.var "p", .var "l"]) <|
  .seq (callArgs (.val (val_set_field right)) [.var "p", .var "r"]) (.var "p")

theorem triple_mnode (n : Int) (p₁ p₂ : Nat) :
    triple (invoke mnode [.int n, .loc p₁, .loc p₂]) hempty
      (atLocation (hrecord [(item, .int n), (left, .loc p₁), (right, .loc p₂)])) := by
  intro h hh
  slf_beta
  refine Eval.letE (triple_alloc_hrecord [item, left, right] rfl h hh) ?_
  rintro _ s ⟨p, rfl, hs⟩
  refine Eval.seq (triple_set_field_hrecord [(0, .uninit), (1, .uninit), (2, .uninit)]
    [(0, .int n), (1, .uninit), (2, .uninit)] p 0 (.int n) rfl s hs) ?_
  intro _ s' hs'
  refine Eval.seq (triple_set_field_hrecord [(0, .int n), (1, .uninit), (2, .uninit)]
    [(0, .int n), (1, .loc p₁), (2, .uninit)] p 1 (.loc p₁) rfl s' hs') ?_
  intro _ s'' hs''
  refine Eval.seq (triple_set_field_hrecord [(0, .int n), (1, .loc p₁), (2, .uninit)]
    [(0, .int n), (1, .loc p₁), (2, .loc p₂)] p 2 (.loc p₂) rfl s'' hs'') ?_
  intro _ _ hf
  exact Eval.val ⟨p, rfl, hf⟩

/-!
첫 번째 명세에서 유도한 두 번째 명세는 다음과 같다. 위치 `p₁`과 `p₂`에 두 부분 트리 `l`과 `r`이 주어지면
`mnode`는 새 위치 `p`에 `MTree (.node n l r) p`로 나타낸 트리를 만든다. 첫 번째 명세와 비교해 두 번째
명세는 두 부분 트리의 ‘소유권을 이전한다’고 말한다.

#### 연습문제: 별 2개, 표준, 선택 (triple_mnode')

노드 할당의 명세 `triple_mnode'`를 증명하라. 이 명세는 앞의 `triple_mnode`를 더 구체화한 것이므로
`triple_mcons'`와 같은 방식으로 `triple_mnode`에서 유도하면 된다.
-/

theorem triple_mnode' (l r : Tree) (n : Int) (p₁ p₂ : Nat) :
    triple (invoke mnode [.int n, .loc p₁, .loc p₂]) (hstar (MTree l p₁) (MTree r p₂))
      (atLocation (MTree (.node n l r))) := by
  sorry

/-!
`mnil`에서 했던 것처럼 널 포인터를 반환하는 `mleaf` 함수를 구현하고 `MTree`를 이용해 그 명세를 유도할 수도
있다. 다음 예제들에서는 대신 트리를 다루는 코드에 나타난 널 포인터를 등식 `MTree_leaf 0`으로 직접 처리하는
방법을 살펴본다.

### 트리의 깊은 복사

`tree_copy`는 가변 트리의 포인터 `p`를 받아 그 트리의 새 복사본을 반환한다. 리스트에 대한 `mcopy`와
비슷하게 정의한다.

```ocaml
let rec tree_copy p =
  if p = null
    then null
    else mnode p.item (tree_copy p.left) (tree_copy p.right)
```
-/

def tree_copy : Val :=
  (.fix "f" "p"
    (.letE "b" (binary .eqLoc (.var "p") (.val (.loc 0)))
      (.ite (.var "b")
        (.val (.loc 0))
        (.letE "n" (.app (.val (val_get_field item)) (.var "p"))
          (.letE "p1" (.app (.val (val_get_field left)) (.var "p"))
            (.letE "p2" (.app (.val (val_get_field right)) (.var "p"))
              (.letE "q1" (callArgs (.var "f") [(.var "p1")])
                (.letE "q2" (callArgs (.var "f") [(.var "p2")])
                  (callArgs (.val mnode) [(.var "n"), (.var "q1"), (.var "q2")])))))))))

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (triple_tree_copy)

`tree_copy`의 명세를 증명하라. 힌트: 잎인 경우에는 등식 `MTree_leaf`로 빈 복사본을 만든다. `triple_mnode'`는
새 노드의 주소가 널이 아니라고 말해 주지 않으므로 복사본은 `MTree`만으로 기술한다.
-/

theorem triple_tree_copy (p : Nat) (t : Tree) :
    triple (invoke tree_copy [.loc p]) (NonNull (MTree t p))
      (atLocation (fun q => hstar (NonNull (MTree t p)) (MTree t q))) := by
  sorry

/-!
### 트리 원소의 합 계산하기

`mtreesum`은 가변 트리의 위치 `p`를 받아 노드들에 저장된 모든 정수의 합을 반환한다. 트리를 순회하는 동안
보조 참조 셀에 지금까지 방문한 원소들의 합을 누적한다.

```ocaml
let rec treeacc c p =
  if p <> null then (
    c := !c + p.item;
    treeacc c p.left;
    treeacc c p.right)

let mtreesum p =
  let c = ref 0 in
  treeacc c p;
  !c
```
-/

def treeacc : Val :=
  (.fix "f" "c"
    (.fn "p"
      (.letE "b" (binary .neLoc (.var "p") (.val (.loc 0)))
        (.ite (.var "b")
          (.letE "m" (callArgs (.val (.prim .get)) [(.var "c")])
            (.letE "x" (.app (.val (val_get_field item)) (.var "p"))
              (.letE "m2" (binary .add (.var "m") (.var "x"))
                (.seq (binary .set (.var "c") (.var "m2"))
                  (.letE "p1" (.app (.val (val_get_field left)) (.var "p"))
                    (.seq (callArgs (.var "f") [(.var "c"), (.var "p1")])
                      (.letE "p2" (.app (.val (val_get_field right)) (.var "p"))
                        (callArgs (.var "f") [(.var "c"), (.var "p2")]))))))))
          (.val .unit)))))

def mtreesum : Val :=
  (.fn "p"
    (.letE "c" (callArgs (.val (.prim .alloc)) [(.val (.int 0))])
      (.seq (callArgs (.val treeacc) [(.var "c"), (.var "p")])
        (callArgs (.val SLF.Basic.get_and_free) [(.var "c")]))))

/-!
`mtreesum`의 명세에는 논리적 트리의 노드에 저장된 원소의 합을 구하는 Lean 함수 `treesum`을 사용한다. 이
함수는 트리 구조에 대한 재귀로 정의한다.
-/

def treesum : Tree → Int
  | .leaf => 0
  | .node n l r => n + treesum l + treesum r

/-!
#### 연습문제: 별 4개, 표준, 선택 (triple_mtreesum)

`mtreesum`의 정확성을 증명하라. 먼저 `triple_treeacc`의 명세를 보조정리로 작성하고 증명하라.
-/

theorem triple_mtreesum (t : Tree) (p : Nat) :
    triple (invoke mtreesum [.loc p]) (NonNull (MTree t p))
      (fun r => hstar (hpure (r = .int (treesum t))) (NonNull (MTree t p))) := by
  sorry

/-!
### 지역 상태를 가진 카운터 함수의 검증

이 절에서는 내부에 가변 상태를 가진 카운터 함수를 검증한다. 카운터 함수 `f`는 호출될 때마다 다음 정수를
반환한다. 구체적으로 `f()`의 첫 번째 호출은 `1`, 두 번째 호출은 `2`, 세 번째 호출은 `3`을 반환하고 이후에도
같은 방식으로 증가한다.

카운터 함수는 마지막으로 반환한 정수를 참조 셀 `p`에 저장하는 방식으로 구현할 수 있다. 처음에 셀의 값은
0이다. 카운터 함수를 호출할 때마다 저장된 값을 1 늘리고 새 값을 호출자에게 반환한다.

`create_counter`는 새 카운터 함수를 만든다. `create_counter()`가 반환하는 카운터 함수 `f`는 이전부터
존재하던 다른 모든 카운터 함수와 독립적이다.

```ocaml
let create_counter () =
   let p = ref 0 in
   (fun () -> (incr p; !p))
```
-/

def create_counter : Val :=
  (.fn "u"
    (.letE "p" (callArgs (.val (.prim .alloc)) [(.val (.int 0))])
      (.fn "u"
        (.seq (callArgs (.val SLF.Basic.incr) [(.var "p")])
          (callArgs (.val (.prim .get)) [(.var "p")])))))

/-!
여기서는 카운터 함수에 대해 두 가지 명세를 제시한다. 첫 번째 명세는 가장 직접적이지만 참조 셀의 존재, 즉
구현 세부 사항을 드러낸다. 두 번째 명세는 추상 표현 술어를 사용해 카운터의 내부 표현을 클라이언트에게
숨긴다.

먼저 직접적인 명세부터 살펴보자. `CounterSpec f p`는 `f`가 위치 `p`의 참조 셀에 내부 상태를 저장하는 카운터
함수라는 뜻이다. 따라서 상태 `hsingle p (.int m)`에서 `f`를 호출하면 상태는 `hsingle p (.int (m + 1))`로
바뀌고 반환값은 `m + 1`이 된다.
-/

def CounterSpec (f : Val) (p : Nat) : Prop :=
  ∀ m : Int, triple (.app (.val f) (.val .unit)) (hsingle p (.int m))
    (fun r => hstar (hpure (r = .int (m + 1))) (hsingle p (.int (m + 1))))

/-!
`create_counter`는 새 카운터를 만든다. 사전조건은 빈 힙이다. 사후조건은 어떤 위치 `p`가 존재해서 반환된
함수 `f`가 `CounterSpec f p`를 만족하고 결과 상태에는 셀 `hsingle p (.int 0)`이 있음을 나타낸다.

이 트리플의 사후조건은 `CounterSpec`을 사용하고, `CounterSpec` 자체에도 트리플이 들어 있다. 즉, 한 트리플
안에 다른 트리플이 중첩되어 있다. 트리플은 모든 상태에 대해 양화하지만 평범한 Lean 명제이므로 이것이
가능하다. 엄밀히 말하면 `Prop`이 ‘비서술적(impredicative)’이기 때문이며, 그래서 연산자 `hpure`로 어떤
트리플이든 힙 술어에 넣을 수 있다.

이 프로그램은 지역 함수를 반환하고, 생성자 `Eval.fn`은 이 함수를 값으로 만든다. 함수의 코드를 알고 있으므로
최상위 함수를 다룰 때와 똑같이 `CounterSpec`을 증명하면 된다. 임의의 `m`과 상태를 도입하고, 함수 본문으로
들어가 `incr` 호출과 읽기를 처리한다.
-/

theorem triple_create_counter : triple (invoke create_counter [.unit]) hempty
    (fun f => hexists (fun p : Nat => hstar (hsingle p (.int 0)) (hpure (CounterSpec f p)))) := by
  intro h hh
  slf_beta
  refine Eval.letE (SLF.Rules.triple_ref (.int 0) h hh) ?_
  rintro _ s ⟨p, rfl, hp⟩
  apply Eval.fn
  refine ⟨p, ?_⟩
  change hstar (hsingle p (.int 0)) (hpure (CounterSpec _ p)) s
  rw [hstar_comm, hstar_hpure_l]
  refine ⟨?_, hp⟩
  -- 지역 함수를 검증한다.
  intro m h₁ h₁ok
  apply Eval.appFn
  refine Eval.seq (SLF.Basic.triple_incr p m h₁ h₁ok) ?_
  intro _ h₂ h₂ok
  exact eval_conseq (SLF.Rules.triple_get p (.int (m+1)) h₂ h₂ok)
    (fun _ _ got => (hstar_hpure_l _ _ _).mpr got)

/-!
이제 더 추상적인 명세를 살펴보자. 목적은 카운터 함수의 내부 상태를 참조 셀로 나타낸다는 사실을
클라이언트에게 숨기는 것이다. 힙 술어 `IsCounter f n`은 함수 `f`와 현재 값 `n`, 그리고 구현에 사용되는
메모리 조각 사이의 관계를 기술한다. 이 메모리 조각은 `CounterSpec f p`를 만족하는 어떤 위치 `p`에 대해
`hsingle p (.int n)` 꼴이다.
-/

def IsCounter (f : Val) (n : Int) : HProp Val :=
  hexists fun p : Nat => hstar (hsingle p (.int n)) (hpure (CounterSpec f p))

/-!
`IsCounter`를 사용하면 `create_counter`가 반환한 함수 `f`를 힙 술어 `IsCounter f 0`으로 기술하는 사후조건을
작성할 수 있다. 사후조건에 참조 셀 `p`를 명시하지 않는다는 점을 제외하면 `triple_create_counter`와 같은
명제다. 다시 말해 카운터가 내부적으로 사용하는 참조 셀의 주소가 사용자에게 드러나지 않는다.
-/

theorem triple_create_counter_abstract : triple (invoke create_counter [.unit]) hempty
    (fun f => IsCounter f 0) := triple_create_counter

/-!
카운터 함수 호출의 명세도 다시 써 보자. `IsCounter f n`을 만족하는 상태에서 `f()`를 호출하면 결과 상태는
`IsCounter f (n + 1)`을 만족하고 반환값은 `n + 1`이다.

#### 연습문제: 별 4개, 표준, 특히 유용 (triple_apply_counter_abstract)

카운터 함수의 추상 명세를 증명하라. 여기서는 `f`의 코드를 알 수 없으므로 본문으로 들어갈 수 없다. 대신
`hstar_comm`과 `hstar_hpure_l`을 사용해 사전조건에서 위치 `p`와 사실 `CounterSpec f p`를 꺼내는 것으로
증명을 시작하라.
-/

theorem triple_apply_counter_abstract (f : Val) (n : Int) :
    triple (invoke f [.unit]) (IsCounter f n)
      (fun r => hstar (hpure (r = .int (n + 1))) (IsCounter f (n + 1))) := by
  sorry

/-!
이제 클라이언트에게는 두 추상 명세만 있으면 되고 `IsCounter`의 정의를 더 펼칠 필요가 없다. 클라이언트가
카운터 함수를 어떻게 사용하는지 예를 살펴보자.

```ocaml
let test_counter () =
   let c1 = create_counter () in
   let c2 = create_counter () in
   let n1 = c1() in
   let n2 = c2() in
   let n3 = c1() in
   n2 + n3
```
-/

def test_counter : Val :=
  (.fn "u"
    (.letE "c1" (callArgs (.val create_counter) [(.val .unit)])
      (.letE "c2" (callArgs (.val create_counter) [(.val .unit)])
        (.letE "n1" (callArgs (.var "c1") [(.val .unit)])
          (.letE "n2" (callArgs (.var "c2") [(.val .unit)])
            (.letE "n3" (callArgs (.var "c1") [(.val .unit)])
              (binary .add (.var "n2") (.var "n3"))))))))

/-!
#### 연습문제: 별 2개, 표준, 선택 (triple_test_counter)

추상 카운터를 사용하는 위 예제 함수의 명세를 증명하라. 아래 명세에서 힙 술어
`hexists fun H : HProp Val => H`는 두 카운터에 해당한다. 지금까지 배운 방법으로는 이 카운터들을 해제할 수
없다. 이 술어는 모든 상태에서 성립한다. 가비지 컬렉션에 필요한 장치는 뒤의 `Affine` 장에서 소개한다.

힌트: `triple_create_counter_abstract`와 `triple_apply_counter_abstract`를 적절한 프레임과 함께 사용하라.
-/

theorem triple_test_counter :
    triple (invoke test_counter [.unit]) hempty
      (fun r => hstar (hpure (r = .int 3)) (hexists (fun H : HProp Val => H))) := by
  sorry

/-!
## 선택 학습

분리 논리가 등장하기 전에는 고차 함수 자체와 고차 함수가 가변 상태와 상호작용하는 방식을 검증하기가 무척
어려웠다. 이 장의 나머지 부분에서는 명령형 고차 프로그램을 추론하는 방법을 예로 살펴본다.

### 고차 반복 연산자의 명세

고차 반복자 `repeat`를 살펴보자. `repeat f n`은 `f()` 호출을 `n`번 실행한다. (Lean에서 `repeat`는
키워드이므로 정의의 이름은 `«repeat»`로 쓴다.)

```ocaml
let rec repeat f n =
  if n > 0 then (f(); repeat f (n-1))
```
-/

def «repeat» : Val :=
  (.fix "g" "f"
    (.fn "n"
      (.letE "b" (binary .gt (.var "n") (.val (.int 0)))
        (.ite (.var "b")
          (.seq (callArgs (.var "f") [(.val .unit)])
            (.letE "n2" (binary .sub (.var "n") (.val (.int 1)))
              (callArgs (.var "g") [(.var "f"), (.var "n2")])))
          (.val .unit)))))

/-!
간단히 하기 위해 `n ≥ 0`을 가정하자. `repeat f n`의 명세는 `f` 호출 사이의 상태를 나타내는 불변식 `I`로
표현할 수 있다. 초기 상태는 `I 0`을 만족한다고 하자. 또한 `0` 이상 `n` 미만인 모든 인덱스 `i`에 대해,
`I i`를 만족하는 상태에서 `f()`를 호출하면 `I (i + 1)`을 만족하는 상태에 도달한다고 가정하자. 아래 명제는
이 두 가정 아래 `f()`를 `n`번 호출한 최종 상태가 `I n`을 만족한다고 말한다.

이 명세를 증명하기 위해 남은 반복 횟수가 `m`인 경우까지 일반화한 뒤 귀납법을 적용한다. `m`은 `0` 이상 `n`
이하인 임의의 값이다. 일반화한 명세에 따르면 `repeat f m`을 호출하면 `I (n - m)`을 만족하는 상태에서
`I n`을 만족하는 상태로 간다. `have` 전술로 이 일반화를 제시하며, 원래 명제는 `m = n`인 경우다. 실행이
진행될 때마다 `m`의 값이 한 단계씩 줄어 결국 `0`에 도달하므로, `m`과 같은 자연수 `k`에 대해 귀납법을 쓴다.
-/

theorem triple_repeat (I : Int → HProp Val) (f : Val) (n : Int) (hn : 0 ≤ n)
    (step : ∀ i, 0 ≤ i → i < n → triple (invoke f [.unit]) (I i) (fun _ => I (i + 1))) :
    triple (invoke «repeat» [f, .int n]) (I 0) (fun _ => I n) := by
  have general : ∀ (k : Nat) (m : Int), m = k → m ≤ n →
      triple (invoke «repeat» [f, .int m]) (I (n - m)) (fun _ => I n) := by
    intro k
    induction k with
    | zero =>
      -- 남은 반복이 없다. `I n`을 얻는지 확인한다.
      rintro m rfl _ s hs
      slf_beta
      apply SLF.Arrays.eval_let_result _ (Eval.gt ⟨rfl, rfl⟩)
      apply Eval.ite
      apply Eval.val
      simpa using hs
    | succ k ih =>
      intro m hm le s hs
      have pos : m > 0 := by omega
      slf_beta
      apply SLF.Arrays.eval_let_result _ (Eval.gt ⟨rfl, rfl⟩)
      apply Eval.ite
      simp only [pos, decide_true, ite_true]
      -- 인덱스 `n - m`에서 `f`를 호출한다.
      refine Eval.seq (step (n - m) (by omega) (by omega) s hs) ?_
      intro _ h hh
      apply SLF.Arrays.eval_let_result _ (Eval.sub ⟨rfl, rfl⟩)
      -- 재귀 호출. 산술 등식으로 불변식의 형태를 맞춘다.
      have next : n - m + 1 = n - (m - 1) := by omega
      rw [next] at hh
      exact ih (m - 1) (by omega) (by omega) h hh
  have start : n - n = 0 := by omega
  simpa only [start] using general n.toNat n (by omega) (Int.le_refl n)

/-!
### 가변 리스트 반복자의 명세

`miter`는 함수 `f`와 가변 리스트의 포인터 `p`를 인자로 받아 리스트에 저장된 각 원소에 `f`를 적용한다.

```ocaml
let rec miter f p =
  if p <> null then (f p.head; miter f p.tail)
```
-/

def miter : Val :=
  (.fix "g" "f"
    (.fn "p"
      (.letE "b" (binary .neLoc (.var "p") (.val (.loc 0)))
        (.ite (.var "b")
          (.letE "x" (.app (.val (val_get_field head)) (.var "p"))
            (.seq (callArgs (.var "f") [(.var "x")])
              (.letE "q" (.app (.val (val_get_field tail)) (.var "p"))
                (callArgs (.var "g") [(.var "f"), (.var "q")]))))
          (.val .unit)))))

/-!
`miter`의 명세는 앞 절의 `repeat` 명세와 같은 구조를 따르되 두 가지가 다르다. 첫째, 불변식을 `0`부터
`n`까지 변하는 인덱스 `i` 대신 지금까지 순회한 리스트 `xs`의 접두 부분으로 표현한다. 그 부분은 처음에는
`[]`이고 마지막에는 리스트 `xs` 전체다. 둘째, `miter f p`의 사전조건에는 `I []` 외에 가변 리스트의 기술도
필요하다. 이 술어는 사후조건에서 그대로 돌아온다. 순회가 리스트의 내용을 바꾸지 않았다는 뜻이다.

#### 연습문제: 별 5개, 표준, 특히 유용 (triple_miter)

`miter`의 정확성을 증명하라.
-/

theorem triple_miter (I : List Val → HProp Val) (xs : List Val) (f : Val) (p : Nat)
    (step : ∀ x before after, xs = before ++ x :: after →
      triple (invoke f [x]) (I before) (fun _ => I (before ++ [x]))) :
    triple (invoke miter [f, .loc p]) (hstar (NonNull (MList xs p)) (I []))
      (fun _ => hstar (NonNull (MList xs p)) (I xs)) := by
  sorry

/-!
이 명세로 `miter` 호출을 처리하려면 타입이 `List Val → HProp Val`인 불변식 `I`, 즉 `fun K : List Val => ...`
형태의 함수를 제공해야 한다. 보통 자동으로 추론할 수 없는 이 불변식은 리스트 `xs`의 접두 부분 `K`까지
순회한 시점의 상태를 나타내야 한다. 실제로는 `triple_miter (fun K => ...)`처럼 써서 `miter` 호출을
처리한다. 다음 예에서 이 방법을 사용한다.

### 반복자로 가변 리스트의 길이 구하기

`mlength_using_miter`는 원소 하나마다 참조 셀의 값을 1씩 올리는 함수를 리스트 전체에 적용해 가변 리스트의
길이를 계산한다.

```ocaml
let mlength_using_miter p =
  let c = ref 0 in
  miter (fun x -> incr c) p;
  !c
```
-/

def mlength_using_miter : Val :=
  (.fn "p"
    (.letE "c" (callArgs (.val (.prim .alloc)) [(.val (.int 0))])
      (.letE "f" (.fn "x"
          (callArgs (.val SLF.Basic.incr) [(.var "c")]))
        (.seq (callArgs (.val miter) [(.var "f"), (.var "p")])
          (callArgs (.val SLF.Basic.get_and_free) [(.var "c")])))))

/-!
#### 연습문제: 별 4개, 표준, 특히 유용 (triple_mlength_using_miter)

`mlength_using_miter`의 정확성을 증명하라. 힌트: 지역 함수 정의는 묶는 항이 이미 함수인 `let`이므로
`Eval.fn ⟨rfl, rfl⟩`과 함께 `eval_let_result`를 적용할 수 있다. `miter`의 명세가 이 함수에 대한 트리플을
요구하면 `slf_beta`로 본문에 들어가라.
-/

theorem triple_mlength_using_miter (p : Nat) (xs : List Val) :
    triple (invoke mlength_using_miter [.loc p]) (NonNull (MList xs p))
      (fun r => hstar (hpure (r = .int xs.length)) (NonNull (MList xs p))) := by
  sorry

/-!
### 연속 전달 방식의 팩토리얼 함수

이번 절과 다음 절에서는 ‘연속(continuation)’을 사용하는 함수들을 살펴본다. 먼저 가변 상태를 사용하지 않는
함수로 시작하자.

`cps_facto_aux n k`는 값 `facto n`을 인자로 함수 `k`를 호출한다. `cps_facto n`은 `cps_facto_aux`에 항등
함수를 넘겨 `facto n`의 값을 계산한다.

```ocaml
let rec cps_facto_aux n k =
  if n <= 1
    then k 1
    else cps_facto_aux (n-1) (fun r -> k (n * r))

let cps_facto n =
  cps_facto_aux n (fun r -> r)
```
-/

def cps_facto_aux : Val :=
  (.fix "f" "n"
    (.fn "k"
      (.letE "b" (binary .le (.var "n") (.val (.int 1)))
        (.ite (.var "b")
          (callArgs (.var "k") [(.val (.int 1))])
          (.letE "k2" (.fn "r"
              (.letE "r2" (binary .mul (.var "n") (.var "r"))
                (callArgs (.var "k") [(.var "r2")])))
            (.letE "n2" (binary .sub (.var "n") (.val (.int 1)))
              (callArgs (.var "f") [(.var "n2"), (.var "k2")])))))))

def cps_facto : Val :=
  (.fn "n"
    (.letE "k" (.fn "r"
        (.var "r"))
      (callArgs (.val cps_facto_aux) [(.var "n"), (.var "k")])))

/-!
#### 연습문제: 별 4개, 표준, 선택 (triple_cps_facto_aux)

`cps_facto_aux`를 검증하라. 가정 `cont`는 연속 `k`의 동작을 정수에 대한 Lean 함수 `F`로 기술한다. 힌트:
`factorec`에서처럼 `termination_by n.toNat`과 함께 정리 자신을 사용하라. 지역 함수 정의는 `Eval.fn`으로
처리한다. 재귀 호출에서는 변수 `F`에 `fun a => ..` 꼴의 구체적인 함수를 명시적으로 넘겨야 한다. 이 함수는
코드의 연속 `k2`가 어떻게 동작하는지 나타내야 한다. 산술 추론은 `factorec`의 증명과 같은 방식으로
`SLF.Basic.facto_init`과 `SLF.Basic.facto_step n`을 이용해 다시 쓴다.
-/

theorem triple_cps_facto_aux (n : Int) (k : Val) (F : Int → Int) (hn : 0 ≤ n)
    (cont : ∀ a : Int, triple (invoke k [.int a]) hempty (fun r => hpure (r = .int (F a)))) :
    triple (invoke cps_facto_aux [.int n, k]) hempty
      (fun r => hpure (r = .int (F (SLF.Basic.facto n)))) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (triple_cps_facto)

`cps_facto`를 검증하라. 힌트: 항등 연속의 동작을 기술하는 함수 `F`를 명시해 `triple_cps_facto_aux`를
적용하라.
-/

theorem triple_cps_facto (n : Int) (hn : 0 ≤ n) : triple (invoke cps_facto [.int n]) hempty
    (fun r => hpure (r = .int (SLF.Basic.facto n))) := by
  sorry

/-!
### 연속 전달 방식으로 두 리스트를 제자리에서 이어 붙이기

이번 절에서는 연속을 사용하는 함수를 검증한다. `cps_append`는 앞에서 본 `append`와 마찬가지로 두 리스트를
제자리에서 이어 붙인다. 가장 큰 차이는 보조 재귀 함수를 ‘연속 전달 방식(continuation-passing style,
CPS)’으로 구현했다는 점이다.

`cps_append p1 p2`가 결과를 전달하는 방식도 조금 다르다. 이 연산은 두 리스트를 이어 붙인 결과의 첫 셀을
가리키는 포인터 `p3`를 반환한다. 보통 `p3`는 `p1`과 같지만, `p1`이 널 포인터여서 첫 번째 리스트가 비어
있으면 `p3`는 `p2`와 같다.

`cps_append`에서 사용하는 보조 함수 `cps_append_aux p1 p2 k`는 위치 `p1`과 `p2`의 리스트를 이어 붙인 결과에
연속 함수 `k`를 적용한다. tail 포인터에 값을 쓰는 일이 연속 안에서 이루어지므로 코드를 처음 보면 다소
난해하다. 그림을 그려 놓고 적어도 몇 분은 따라가야 함수의 동작 방식을 파악할 수 있다.

```ocaml
let rec cps_append_aux p1 p2 k =
  if p1 == null
    then k p2
    else cps_append_aux p1.tail p2 (fun r -> (p1.tail <- r); k p1)

let cps_append p1 p2 =
  cps_append_aux p1 p2 (fun r -> r)
```
-/

def cps_append_aux : Val :=
  (.fix "f" "p1"
    (.fn "p2"
      (.fn "k"
        (.letE "b" (binary .eqLoc (.var "p1") (.val (.loc 0)))
          (.ite (.var "b")
            (callArgs (.var "k") [(.var "p2")])
            (.letE "q1" (.app (.val (val_get_field tail)) (.var "p1"))
              (.letE "k2" (.fn "r"
                  (.seq (callArgs (.val (val_set_field tail)) [(.var "p1"), (.var "r")])
                    (callArgs (.var "k") [(.var "p1")])))
                (callArgs (.var "f") [(.var "q1"), (.var "p2"), (.var "k2")]))))))))

def cps_append : Val :=
  (.fn "p1"
    (.fn "p2"
      (.letE "f" (.fn "r"
          (.var "r"))
        (callArgs (.val cps_append_aux) [(.var "p1"), (.var "p2"), (.var "f")]))))

/-!
목표는 두 리스트 `xs`와 `ys`에 대해 `cps_append`를 호출하면 리스트 `xs ++ ys`의 위치가 반환됨을 증명하는
것이다. 명제는 이 절 끝에 있는 정리 `triple_cps_append`이다. 별 6개짜리 문제에 도전하고 싶다면
여기서 읽기를 멈추고 이를 직접 증명해 보라. 별 5개짜리 문제를 원한다면 계속 읽으면 된다.

#### 연습문제: 별 5개, 표준, 선택 (triple_cps_append_aux)

`cps_append_aux`의 명세에는 연속 `k`의 동작을 기술하는 가정이 들어 있다. 이 함수뿐 아니라 CPS 형태의 코드
전반에서는 프레임 성질을 곧바로 적용하기 어렵다. 따라서 ‘나머지 상태’를 나타내는 힙 술어 `H`를 명시적으로
한정해야 한다. 이 명세를 증명하라. 힌트: `xs`에 대한 귀납법에서 `p₁`, `k`와 함께 `H`도 일반화하면 귀납
가설을 특정 힙 술어에 적용할 수 있다.
-/

theorem triple_cps_append_aux (H : HProp Val) (Q : Post) (xs ys : List Val)
    (p₁ p₂ : Nat) (k : Val)
    (cont : ∀ p₃, triple (invoke k [.loc p₃]) (hstar (NonNull (MList (xs ++ ys) p₃)) H) Q) :
    triple (invoke cps_append_aux [.loc p₁, .loc p₂, k])
      (hstar (NonNull (MList xs p₁)) (hstar (NonNull (MList ys p₂)) H)) Q := by
  sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (triple_cps_append)

`cps_append`를 검증하라. 힌트: `triple_cps_append_aux H Q`를 적용하면 보조 함수의 명세에 원하는
사전조건과 사후조건을 지정할 수 있다.
-/

theorem triple_cps_append (xs ys : List Val) (p₁ p₂ : Nat) :
    triple (invoke cps_append [.loc p₁, .loc p₂])
      (hstar (NonNull (MList xs p₁)) (NonNull (MList ys p₂)))
      (atLocation (fun p₃ => NonNull (MList (xs ++ ys) p₃))) := by
  sorry

/-!
### 역사적 배경

리스트의 표현 술어는 분리 논리의 초기 주요 문헌에 등장한다. Reynolds가 1999년 여름에 작성해 이듬해 여름에
갱신한 노트 [Reynolds 2000]와 [O'Hearn, Reynolds, and Yang 2001]의 논문이 그 예다. Reynolds는 논문에서
`cps_append`의 검증을 미해결 과제로 제안했다. 이후 Zhaozhong Ni와 Zhong Shao는 메모리에 저장된 코드
포인터를 처음으로 추론할 수 있게 한 프레임워크 XCAP을 발표했다[Ni, Shao 2006]. 이들은 어셈블리 23줄로
작성한 프로그램을 검증하는 데 1,500줄이 넘는 증명 스크립트를 사용했다. 이후 Charguéraud는 고수준 언어로
구현한 `cps_append`에 대해 간결한 증명을 제시했다[Charguéraud 2011]. 참고문헌은 `Bib` 장에 있다.

고차 반복자를 명세하려면 고차 분리 논리가 필요하다. 여기서 사용하는 분리 논리는 Lean의 고차 논리 안에
내장되어 있으므로 그 자체로 고차 논리다. 힙 술어 안에서 함수나 명제, 다른 힙 술어에 대해서도 양화할 수
있다. 고차 프로그램을 위한 고차 분리 논리의 역사는 `Preface`에 링크된 동반 강의 노트에서 더 자세히 살펴볼
수 있다.
-/

end SLF.Repr
