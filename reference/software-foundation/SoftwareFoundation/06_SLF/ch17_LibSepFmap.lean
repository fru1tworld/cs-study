import Std

/-!
# 유한 맵

이 파일에서는 프로그램의 메모리 상태를 나타내는 데 쓰는 유한 맵을 정의한다. `LibSepReference`와
`LibSepMinimal`의 언어는 모두 힙을 `Fmap Loc Val`로 정의한다.

  - 원소가 하나인 맵의 생성, 두 맵의 합집합, 값의 읽기와 갱신과 삭제 같은 기본 연산을 구현한다.
  - 두 맵의 정의역이 겹치지 않는다는 술어 `disjoint`와, 정의역이 겹치는 곳에서는 값이 같다는 술어
    `agree`를 제공한다.
  - 프레임 규칙의 건전성 증명에 필요한 등식과 서로소 성질을 증명한다.
  - 새 키가 존재함을 증명한다. 자연수를 키로 쓰는 유한 맵이라면 그 정의역에 속하지 않는 자연수가
    반드시 있다.
-/

namespace SLF.LibSepFmap

/-!
## 부분 함수로 표현한 맵

두 단계로 나누어 정의한다. 먼저 정의역이 무한할 수도 있는 맵을 부분 함수로 표현하고, 그다음
이 함수와 정의역이 유한하다는 증명을 하나로 묶는다.

`α`에서 `β`로 가는 부분 함수는 `α`에서 `Option β`로 가는 전함수다. 바인딩이 없는 키에는 `none`을
반환한다.
-/

abbrev Map (α β : Type) := α → Option β

/-!
### 연산

두 부분 함수의 합집합은 첫 번째 맵에서 먼저 키를 찾고, 거기에 바인딩이 없을 때만 두 번째 맵을
본다. 따라서 두 맵이 겹쳐도 합집합은 정의되며, 이때는 첫 번째 맵의 값이 우선한다.
-/

def mapUnion (f g : Map α β) : Map α β :=
  fun x => match f x with
    | some y => some y
    | none => g x

/-!
키를 삭제하려면 키를 서로 비교해야 하므로 `DecidableEq α` 인수가 필요하다.
-/

def mapRemove [DecidableEq α] (f : Map α β) (k : α) : Map α β :=
  fun x => if x = k then none else f x

/-!
조건식을 만족하는 바인딩만 남기거나 맵의 모든 값에 함수를 적용할 수도 있다.
-/

def mapFilter (p : α → β → Bool) (f : Map α β) : Map α β :=
  fun x => (f x).bind fun y => if p x y then some y else none

def mapMap (k : α → β → γ) (f : Map α β) : Map α γ :=
  fun x => (f x).map (k x)

/-!
### 술어

맵의 정의역은 술어로 나타낸다. `mapIndom f x`는 `f`에 키 `x`의 바인딩이 있다는 뜻이다. 바인딩된 키를
빠짐없이 담은 리스트가 있으면 정의역이 유한하다. 이 리스트에는 다른 키가 섞여 있어도 된다.
-/

def mapIndom (f : Map α β) (x : α) := f x ≠ none

def mapFinite (f : Map α β) := ∃ keys : List α, ∀ x, f x ≠ none → x ∈ keys

/-!
두 맵에 모두 바인딩된 키가 하나도 없으면 두 맵은 서로소다. 두 맵에 모두 바인딩된 키마다 값이 같으면
두 맵은 서로 일치한다. 일치 술어는 두 힙 조각이 셀을 공유할 수 있는, 읽기 전용 권한을 갖춘 분리
논리에서만 쓸모가 있다.
-/

def mapDisjoint (f g : Map α β) := ∀ x, f x = none ∨ g x = none

def mapAgree (f g : Map α β) := ∀ x y z, f x = some y → g x = some z → y = z

/-!
### 성질

서로소 관계는 대칭적이다.
-/

theorem mapDisjoint_symm {f g : Map α β} (h : mapDisjoint f g) : mapDisjoint g f :=
  fun x => (h x).symm

/-!
합집합의 결합법칙은 언제나 성립하지만 교환법칙은 서로소인 맵에서만 성립한다. 맵이 겹치면 인수의
순서에 따라 어느 값이 남는지가 달라지기 때문이다.
-/

theorem mapUnion_comm {f g : Map α β} (h : mapDisjoint f g) :
    mapUnion f g = mapUnion g f := by
  funext x
  rcases h x with e | e
  · cases hg : g x <;> simp [mapUnion, e, hg]
  · cases hf : f x <;> simp [mapUnion, e, hf]

theorem mapUnion_assoc (a b c : Map α β) :
    mapUnion (mapUnion a b) c = mapUnion a (mapUnion b c) := by
  funext x
  cases ha : a x <;> simp [mapUnion, ha]

/-!
연산을 적용해도 유한성은 유지된다. 합집합에서는 두 키 리스트를 이어 붙인다. 키를 삭제하거나 값만
바꿀 때는 새로운 키가 생기지 않으므로 원래 리스트를 그대로 쓰면 된다.
-/

theorem mapUnion_finite {f g : Map α β} (hf : mapFinite f) (hg : mapFinite g) :
    mapFinite (mapUnion f g) := by
  obtain ⟨l, hl⟩ := hf
  obtain ⟨r, hr⟩ := hg
  refine ⟨l ++ r, ?_⟩
  intro x hx
  cases e : f x with
  | none => exact List.mem_append.mpr (.inr (hr x (by simpa [mapUnion, e] using hx)))
  | some y => exact List.mem_append.mpr (.inl (hl x (by simp [e])))

theorem mapRemove_finite [DecidableEq α] {f : Map α β} (hf : mapFinite f) (x : α) :
    mapFinite (mapRemove f x) := by
  obtain ⟨keys, bound⟩ := hf
  refine ⟨keys, ?_⟩
  intro k hk
  by_cases e : k = x
  · simp [mapRemove, e] at hk
  · exact bound k (by simpa [mapRemove, e] using hk)

theorem mapMap_finite {f : Map α β} (hf : mapFinite f) (k : α → β → γ) :
    mapFinite (mapMap k f) := by
  obtain ⟨keys, bound⟩ := hf
  refine ⟨keys, ?_⟩
  intro x hx
  apply bound x
  intro he
  simp [mapMap, he] at hx

/-!
## 유한 맵

유한 맵은 부분 함수와 그 정의역이 유한하다는 증명을 묶은 것이다.
-/

structure Fmap (α β : Type) where
  get : Map α β
  finite : mapFinite get

/-!
Lean은 같은 명제의 두 증명을 정의상 같은 것으로 취급한다. 이를 증명 무관성이라고 한다. 따라서 바탕이
되는 함수가 같은 두 유한 맵은 유한성 증명이 서로 다르더라도 같다.
-/

example (f : Map Nat Nat) (p q : mapFinite f) : (⟨f, p⟩ : Fmap Nat Nat) = ⟨f, q⟩ := rfl

/-!
여기에 함수 외연성을 더하면 유한 맵의 외연성이 나온다. 모든 키에서 읽은 결과가 같으면 두 맵은 같다.
`@[ext]` 속성을 붙였으므로 `ext` 전술이 이 정리를 쓸 수 있다.
-/

@[ext] theorem Fmap.ext {f g : Fmap α β} (h : ∀ x, f.get x = g.get x) : f = g := by
  cases f
  cases g
  congr 1
  exact funext h

/-!
### 연산

빈 맵, 원소가 하나인 맵, 합집합을 정의한다. 각 정의에서 유한성을 보여 주는 키 리스트도 함께 제시한다.
-/

def empty : Fmap α β :=
  ⟨fun _ => none, ⟨[], fun _ h => False.elim (h rfl)⟩⟩

def single [DecidableEq α] (x : α) (v : β) : Fmap α β := by
  refine ⟨fun k => if k = x then some v else none, ⟨[x], ?_⟩⟩
  intro k hk
  by_cases e : k = x
  · simp [e]
  · simp [e] at hk

def union (f g : Fmap α β) : Fmap α β :=
  ⟨mapUnion f.get g.get, mapUnion_finite f.finite g.finite⟩

/-!
갱신은 원소가 하나인 맵을 첫 번째 인수로 하는 합집합이다. 합집합은 첫 번째 인수부터 읽으므로 새 값이
이전 값을 가린다.
-/

def update [DecidableEq α] (f : Fmap α β) (x : α) (v : β) :=
  union (single x v) f

/-!
이어서 키를 삭제하는 연산과, 바인딩이 없는 키에 기본값을 반환하는 읽기 연산을 정의한다. 우리가 다루는
언어의 평가 규칙에서는 `read` 대신 키가 바인딩되어 있는지 분명히 드러나는 `get`을 쓴다.
-/

def remove [DecidableEq α] (f : Fmap α β) (x : α) : Fmap α β := by
  refine ⟨mapRemove f.get x, ?_⟩
  obtain ⟨keys, bound⟩ := f.finite
  refine ⟨keys, ?_⟩
  intro k hk
  by_cases e : k = x
  · simp [mapRemove, e] at hk
  · exact bound k (by simpa [mapRemove, e] using hk)

def read [Inhabited β] (s : Fmap α β) (x : α) : β := (s.get x).getD default

/-!
유한 맵은 평범한 데이터이므로 이 연산들을 실제로 실행할 수 있다.
-/

#eval (update (update empty 3 'x') 3 'y').get 3
-- ==> some 'y'

#eval (remove (single 3 'x') 3).get 3
-- ==> none

#eval read (single 3 7) 4
-- ==> 0

/-!
### 술어

유한 맵에 대한 술어는 바탕이 되는 함수에 대한 술어를 그대로 쓴다. 세 맵이 쌍마다 서로소라는 술어에도
이름을 붙인다.
-/

def disjoint (f g : Fmap α β) := mapDisjoint f.get g.get

def agree (f g : Fmap α β) := mapAgree f.get g.get

def indom (f : Fmap α β) := mapIndom f.get

def disjoint₃ (a b c : Fmap α β) := disjoint a b ∧ disjoint a c ∧ disjoint b c

/-!
`disjoint f g`를 펼치면 바탕이 되는 함수에 관한 명제가 된다. 그래서 `mapDisjoint_symm`을 유한 맵에도
그대로 쓸 수 있다. `h : disjoint f g`이면 `mapDisjoint_symm h`가 `disjoint g f`를 증명한다.
-/

example {f g : Fmap α β} (h : disjoint f g) : disjoint g f := mapDisjoint_symm h

/-!
## 읽기와 정의역

다음 등식들은 각 연산을 한 뒤 값을 읽은 결과를 기술한다. 뒤에 나오는 증명 상당수는 구조가 같다.
외연성을 적용하고, 읽는 키가 방금 바꾼 키인지에 따라 경우를 나눈 다음, `simp`로 마무리한다.
-/

@[simp] theorem single_get [DecidableEq α] (x : α) (v : β) (k : α) :
    (single x v).get k = if k = x then some v else none := rfl

theorem get_union (a b : Fmap α β) (x : α) : (union a b).get x = (a.get x).or (b.get x) := by
  cases h : a.get x <;> simp [union, mapUnion, h]

theorem get_union_of_some {s f : Fmap α β} {x : α} {v : β}
    (h : s.get x = some v) : (union s f).get x = some v := by
  simp [union, mapUnion, h]

theorem union_get_none {a b : Fmap α β} {x : α} :
    (union a b).get x = none ↔ a.get x = none ∧ b.get x = none := by
  cases e : a.get x <;> simp [union, mapUnion, e]

theorem get_update [DecidableEq α] (s : Fmap α β) (p : α) (v : β) (x : α) :
    (update s p v).get x = if x = p then some v else s.get x := by
  by_cases h : x = p <;> simp [update, single, union, mapUnion, h]

theorem get_remove [DecidableEq α] (s : Fmap α β) (p x : α) :
    (remove s p).get x = if x = p then none else s.get x := rfl

theorem read_single [DecidableEq α] [Inhabited β] (p : α) (v : β) :
    read (single p v) p = v := by simp [read]

/-!
각 연산을 한 뒤의 정의역도 같은 방식으로 기술한다.
-/

theorem indom_single_eq [DecidableEq α] (x y : α) (v : β) : indom (single x v) y ↔ y = x := by
  by_cases eq : y = x <;> simp [indom, mapIndom, eq]

theorem indom_union_eq (a b : Fmap α β) (x : α) : indom (union a b) x ↔ indom a x ∨ indom b x := by
  classical
  change ¬ (union a b).get x = none ↔ ¬ a.get x = none ∨ ¬ b.get x = none
  rw [union_get_none]
  by_cases ha : a.get x = none <;> simp [ha]

theorem indom_union_left {s f : Fmap α β} {x : α} (h : indom s x) :
    indom (union s f) x := fun hnone => h (union_get_none.mp hnone).1

theorem indom_update_eq [DecidableEq α] (a : Fmap α β) (p x : α) (v : β) :
    indom (update a p v) x ↔ x = p ∨ indom a x := by
  by_cases h : x = p <;> simp [indom, mapIndom, get_update, h]

theorem indom_remove_eq [DecidableEq α] (a : Fmap α β) (p x : α) :
    indom (remove a p) x ↔ x ≠ p ∧ indom a x := by
  by_cases h : x = p <;> simp [indom, mapIndom, get_remove, h]

/-!
## 서로소성

빈 맵은 모든 맵과 서로소다.
-/

theorem empty_disjoint (f : Fmap α β) : disjoint empty f := fun _ => .inl rfl

theorem disjoint_empty (f : Fmap α β) : disjoint f empty := fun _ => .inr rfl

/-!
다음 정리는 서로소성과 정의역의 관계를 보여 준다. 두 정의역에 모두 속하는 키가 없다는 것이 두 맵이
서로소라는 것과 같다.
-/

theorem disjoint_iff {a b : Fmap α β} :
    disjoint a b ↔ ∀ x, indom a x → indom b x → False := by
  simp only [disjoint, mapDisjoint, indom, mapIndom]
  grind

/-!
서로소성은 합집합에 대해 분배된다. 가장 자주 쓰는 것이 이 두 동치다. 여러 조각을 합친 힙에 관한 명제를
각 조각에 관한 명제로 바꾸어 준다.
-/

theorem disjoint_union_l {a b c : Fmap α β} :
    disjoint (union a b) c ↔ disjoint a c ∧ disjoint b c := by
  constructor
  · intro d
    constructor
    · intro x
      exact (d x).imp (fun hx => (union_get_none.mp hx).1) id
    · intro x
      exact (d x).imp (fun hx => (union_get_none.mp hx).2) id
  · rintro ⟨da, db⟩ x
    rcases da x with ha | hc
    · exact (db x).imp (fun hb => union_get_none.mpr ⟨ha, hb⟩) id
    · exact .inr hc

theorem disjoint_union_r {a b c : Fmap α β} :
    disjoint a (union b c) ↔ disjoint a b ∧ disjoint a c := by
  constructor
  · intro h
    obtain ⟨ba, ca⟩ := disjoint_union_l.mp (mapDisjoint_symm h)
    exact ⟨mapDisjoint_symm ba, mapDisjoint_symm ca⟩
  · rintro ⟨ab, ac⟩
    exact mapDisjoint_symm (disjoint_union_l.mpr ⟨mapDisjoint_symm ab, mapDisjoint_symm ac⟩)

/-!
원소가 하나인 맵은 그 키가 바인딩되지 않은 모든 맵과 서로소다. 특히 원소가 하나인 두 맵은 키가 다를 때,
그리고 그때만 서로소다. 분리 논리에서 힙 술어 `hstar (hsingle p v) (hsingle q w)`로부터 `p`와 `q`가 서로
다른 위치임을 알 수 있는 까닭이 여기에 있다.
-/

theorem disjoint_single_of_not_indom [DecidableEq α] {s : Fmap α β} {p : α} (v : β)
    (free : ¬ indom s p) : disjoint (single p v) s := by
  intro x
  by_cases e : x = p
  · subst x
    exact .inr (Classical.byContradiction free)
  · exact .inl (by simp [e])

theorem disjoint_single_single [DecidableEq α] (p q : α) (v w : β) :
    disjoint (single p v) (single q w) ↔ p ≠ q := by
  constructor
  · rintro d rfl
    simpa using d p
  · intro ne
    apply disjoint_single_of_not_indom
    exact fun h => ne ((indom_single_eq _ _ _).mp h)

/-!
한 맵에서 키를 갱신하거나 삭제해도 다른 맵과 서로소인 관계는 유지된다. 다만 갱신할 때는 다른 맵에 그
키가 없어야 한다.
-/

theorem disjoint_update [DecidableEq α] {s f : Fmap α β} {p : α} (v : β)
    (d : disjoint s f) (free : f.get p = none) : disjoint (update s p v) f := by
  intro x
  by_cases e : x = p
  · exact .inr (e ▸ free)
  · rcases d x with hs | hf
    · exact .inl (by simp [get_update, e, hs])
    · exact .inr hf

theorem disjoint_remove [DecidableEq α] {s f : Fmap α β} (p : α)
    (d : disjoint s f) : disjoint (remove s p) f := by
  intro x
  by_cases e : x = p
  · exact .inl (by simp [get_remove, e])
  · rcases d x with hs | hf
    · exact .inl (by simp [get_remove, e, hs])
    · exact .inr hf

/-!
## 합집합

유한 맵은 `union`과 `empty`에 대해 모노이드 법칙을 만족한다. `empty`가 나오는 등식에는 `@[simp]`를 붙여
두었으므로 `simp`가 빈 맵을 알아서 없앤다.
-/

@[simp] theorem union_empty_l (f : Fmap α β) : union empty f = f :=
  Fmap.ext fun _ => rfl

@[simp] theorem union_empty_r (f : Fmap α β) : union f empty = f := by
  apply Fmap.ext
  intro x
  cases h : f.get x <;> simp [union, empty, mapUnion, h]

theorem union_assoc (a b c : Fmap α β) : union (union a b) c = union a (union b c) :=
  Fmap.ext (congrFun (mapUnion_assoc a.get b.get c.get))

theorem union_self (a : Fmap α β) : union a a = a := by
  apply Fmap.ext
  intro x
  cases e : a.get x <;> simp [union, mapUnion, e]

/-!
교환법칙에는 부가 조건이 필요하다. 두 맵이 서로소이면 충분하다.
-/

theorem union_comm {f g : Fmap α β} (h : disjoint f g) : union f g = union g f := by
  cases f with
  | mk f hf =>
    cases g with
    | mk g hg =>
      unfold union
      congr 1
      exact mapUnion_comm h

/-!
아무 조건도 없으면 교환법칙은 거짓이다. 아래의 두 합집합에서는 키 `1`에 서로 다른 값이 남는다.
-/

example : union (single 1 'a') (single 1 'b') ≠ union (single 1 'b') (single 1 'a') := by
  intro h
  have atOne := congrArg (fun m => m.get 1) h
  simp [get_union] at atOne

/-!
교환법칙과 결합법칙을 함께 쓰면 더 긴 합집합에서 맨 앞의 두 맵을 맞바꿀 수 있다.
-/

theorem union_left_comm {a b : Fmap α β} (c : Fmap α β) (h : disjoint a b) :
    union a (union b c) = union b (union a c) := by
  rw [← union_assoc, union_comm h, union_assoc]

/-!
### 일치

모든 맵은 자기 자신과 일치하고, 일치 관계는 대칭적이며, 서로소인 맵은 서로 일치한다. 서로소와 달리
일치는 겹치는 부분을 허용하지만, 합집합의 교환법칙은 일치만으로도 성립한다.
-/

theorem agree_refl (a : Fmap α β) : agree a a := by
  intro k x y hx hy
  exact Option.some.inj (hx.symm.trans hy)

theorem agree_sym {a b : Fmap α β} (h : agree a b) : agree b a :=
  fun k x y hx hy => (h k y x hy hx).symm

theorem agree_of_disjoint {a b : Fmap α β} (h : disjoint a b) : agree a b := by
  intro k x y hx hy
  rcases h k with e | e <;> simp_all

theorem union_comm_of_agree {a b : Fmap α β} (h : agree a b) : union a b = union b a := by
  apply Fmap.ext
  intro x
  cases ha : a.get x with
  | none => cases hb : b.get x <;> simp [union, mapUnion, ha, hb]
  | some v =>
    cases hb : b.get x with
    | none => simp [union, mapUnion, ha, hb]
    | some w => simp [union, mapUnion, ha, hb, h x v w ha hb]

/-!
## 갱신과 삭제

다음 등식들은 원소가 하나인 맵을 갱신하거나 키를 삭제한 결과를 계산한다. 참조를 다루는 기본 연산의
명세를 증명할 때 쓴다.
-/

theorem update_empty [DecidableEq α] (p : α) (v : β) : update empty p v = single p v :=
  union_empty_r _

theorem update_single [DecidableEq α] (p : α) (v w : β) :
    update (single p w) p v = single p v := by
  apply Fmap.ext
  intro x
  by_cases e : x = p <;> simp [get_update, e]

theorem remove_single [DecidableEq α] (p : α) (v : β) : remove (single p v) p = empty := by
  apply Fmap.ext
  intro x
  by_cases e : x = p <;> simp [get_remove, empty, e]

/-!
다음 두 등식은 프레임 규칙에서 핵심 역할을 한다. 힙이 프로그램이 소유한 부분 `s`와 프레임 `f`의
합집합이라면, 전체 힙에서 한 갱신이나 삭제는 `s`에서만 같은 연산을 한 것과 같다. 삭제에서는 프레임에 그
키가 없어야 한다. 있다면 `s`에서 `p`를 지웠을 때 `f`에 있던 `p`의 바인딩이 드러나기 때문이다.
-/

theorem update_union [DecidableEq α] (s f : Fmap α β) (p : α) (v : β) :
    update (union s f) p v = union (update s p v) f := (union_assoc _ _ _).symm

theorem remove_union [DecidableEq α] (s f : Fmap α β) (p : α) (free : f.get p = none) :
    remove (union s f) p = union (remove s p) f := by
  apply Fmap.ext
  intro x
  by_cases e : x = p
  · subst x
    simp [get_remove, union, mapUnion, remove, mapRemove, free]
  · simp [union, mapUnion, remove, mapRemove, e]

/-!
## 서로소성과 등식 증명하기

이 파일에는 유한 맵 전용 전술이 따로 없다. 실제로 나오는 목표는 두 가지 방법으로 처리할 수 있다.

서로소 관계를 끌어낼 때는 먼저 `disjoint₃`를 펼치고 `disjoint_union_l`과 `disjoint_union_r`로 합집합을
모두 쪼갠다. 그러면 개별 맵에 관한 사실들의 논리곱만 남으며, 대칭성만 맞추어 주면 된다.
-/

theorem disjoint_demo {a b c d e : Fmap α β} (split : a = union b c) (bc : disjoint b c)
    (ade : disjoint₃ a d e) : disjoint₃ c b e ∧ disjoint d e := by
  subst split
  simp only [disjoint₃, disjoint_union_l] at *
  obtain ⟨_, ⟨be, ce⟩, de⟩ := ade
  exact ⟨⟨mapDisjoint_symm bc, ce, be⟩, de⟩

/-!
같은 맵들의 합집합 두 개가 같음을 보일 때는 결합법칙과 교환법칙으로 식을 다시 쓰면서 서로소라는 사실을
직접 넘겨줄 수 있다.
-/

theorem fmap_eq_demo {a b c d e : Fmap α β} (split : a = union b c)
    (ade : disjoint₃ a d e) :
    union d (union a e) = union b (union e (union d c)) := by
  subst split
  simp only [disjoint₃, disjoint_union_l] at ade
  obtain ⟨⟨bd, _⟩, ⟨_, ce⟩, de⟩ := ade
  rw [union_assoc, union_left_comm _ (mapDisjoint_symm bd), union_comm ce,
    union_left_comm _ de]

/-!
두 변을 키마다 비교하는 방법도 있다. `ext x`를 적용하고 나면 목표와 가정에는 `b.get x`, `c.get x` 같은
옵션 값만 남으므로 `grind`가 모든 경우를 확인할 수 있다. 이 증명은 맵이 놓인 순서에 영향을 받지 않는다.
-/

example {a b c d e : Fmap α β} (split : a = union b c) (ade : disjoint₃ a d e) :
    union d (union a e) = union b (union e (union d c)) := by
  ext1 x
  grind [get_union, disjoint₃, disjoint, mapDisjoint]

/-!
## 새 위치의 존재

메모리를 할당하려면 아직 쓰지 않은 위치가 필요하다. 힙은 유한하므로 그런 위치는 언제나 있다. 먼저 자연수
리스트로부터 그 안의 모든 원소보다 큰 수를 계산한다. 원소를 모두 더한 값에 1을 더하면 된다.
-/

def locFreshGen (keys : List Nat) := 1 + keys.sum

#eval locFreshGen [0, 3, 5]
-- ==> 9

theorem loc_fresh_ind {p : Nat} {keys : List Nat} (m : p ∈ keys) : p < locFreshGen keys := by
  unfold locFreshGen
  induction keys with
  | nil => simp at m
  | cons x xs ih =>
    simp only [List.mem_cons] at m
    simp only [List.sum_cons]
    rcases m with rfl | hm
    · omega
    · have := ih hm
      omega

/-!
할당되지 않았고 널 위치와도 다른 위치를 새 위치라고 한다.
-/

def fresh (null : Nat) (s : Fmap Nat β) (p : Nat) := ¬ indom s p ∧ p ≠ null

/-!
모든 힙에는 새 위치가 존재한다. 힙의 키 리스트에 `null`도 넣고 계산하므로 결과로 나온 수는 `null`보다도
크다.
-/

theorem exists_fresh (null : Nat) (s : Fmap Nat β) : ∃ p, fresh null s p := by
  obtain ⟨keys, bound⟩ := s.finite
  let p := locFreshGen (null :: keys)
  have beyond : ∀ k ∈ null :: keys, k < p := fun _ m => loc_fresh_ind m
  refine ⟨p, ?_, ?_⟩
  · intro allocated
    exact (Nat.lt_irrefl p) (beyond p (List.mem_cons_of_mem _ (bound p allocated)))
  · intro same
    have lt := beyond null (List.mem_cons_self ..)
    omega

/-!
따라서 임의의 힙 `s`와 값 `v`에 대해 널이 아닌 위치 `p`를 골라, `p`를 `v`에 대응시키는 원소 하나짜리 맵이
`s`와 서로소가 되게 할 수 있다.
-/

theorem single_fresh (null : Nat) (s : Fmap Nat β) (v : β) :
    ∃ p, disjoint (single p v) s ∧ p ≠ null := by
  obtain ⟨p, free, ne⟩ := exists_fresh null s
  exact ⟨p, disjoint_single_of_not_indom v free, ne⟩

/-!
### 가장 작은 새 위치

새 위치 가운데 언제나 가장 작은 것을 고르기로 하면 결정적 의미론을 정의할 때 유용하다.
-/

def smallestFresh (null : Nat) (s : Fmap Nat β) (p : Nat) :=
  fresh null s p ∧ ∀ k, k < p → ¬ fresh null s k

/-!
이런 위치가 있다는 사실은 강한 귀납법으로 증명한다. 아무 새 위치에서나 출발했을 때 그것이 가장 작은
위치이거나, 아니면 더 작은 새 위치가 있어 귀납 가정을 적용할 수 있다.
-/

theorem exists_smallest_fresh (null : Nat) (s : Fmap Nat β) : ∃ p, smallestFresh null s p := by
  obtain ⟨start, isFresh⟩ := exists_fresh null s
  induction start using Nat.strongRecOn with
  | ind p ih =>
    by_cases smaller : ∃ k, k < p ∧ fresh null s k
    · obtain ⟨k, lt, freshK⟩ := smaller
      exact ih k lt freshK
    · exact ⟨p, isFresh, fun k lt freshK => smaller ⟨k, lt, freshK⟩⟩

/-!
연속된 키 여러 개로 이루어진 맵은 이 파일에서 정의하지 않는다. 연속된 셀은 `Arrays`에서 그 장의 언어에
맞추어 다룬다.
-/

end SLF.LibSepFmap
