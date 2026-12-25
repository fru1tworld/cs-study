import SoftwareFoundation.«06_SLF».ch12_Arrays

/-!
# 레코드에 대한 추론
-/

namespace SLF.Records

open scoped SLF.Arrays
open SLF.Hprop SLF.Triples SLF.Arrays

/-!
## 기본 내용

이 장에서는 분리 논리로 ML식 레코드의 연산을 명세하는 방법을 살펴본다. ML 계열 언어에서 레코드는 메모리에
할당된 객체이며, 헤더 필드에는 레코드의 필드 수가 저장된다. 각 필드는 헤더에서 정해진 오프셋만큼 떨어진
위치에 놓인다. 예를 들어 위치 `p`에 할당된 가변 리스트 셀의 메모리 배치는 다음과 같다.

  - 위치 `p`의 헤더에는 필드 수인 `2`가 저장된다.
  - 위치 `p+1`의 셀에는 head 필드의 내용이 저장된다.
  - 위치 `p+2`의 셀에는 tail 필드의 내용이 저장된다.

길이가 2인 배열과 배치가 같다. 차이는 프로그램이 셀을 가리키는 방법에 있다. 필드는 프로그램을 작성할 때 정해지는
이름으로 고르고, 배열 인덱스는 프로그램을 실행하면서 계산한다.

따라서 저수준에서는 이 레코드를 힙 술어 `hheader 2 p ⋆ hsingle (p+1) x ⋆ hsingle (p+2) q`로 나타낼 수 있다.
사용자가 직접 포인터 산술을 다루지 않아도 되도록 `hfield p k v`라는 술어를 도입하고 `p ▹ k ↦ v`로 표기한다. 이
술어는 위치 `p`에 있는 레코드에서 이름이 `k`인 필드의 내용을 나타낸다.

먼저 개별 필드의 표현 술어 `hfield`와 모든 필드를 한꺼번에 기술하는 상위 수준 술어 `hrecord`를 소개한다. 이어서
필드를 읽고 쓰는 연산을 구현하고 명세를 살펴본다. 선택 학습에서는 `Arrays` 장의 블록 할당을 이용해 레코드 할당을
구현하고 검증한다.

### 개별 레코드 필드의 표현

각 필드 이름에는 음이 아닌 오프셋 하나가 대응한다고 가정하자. 필드 이름의 타입을 `Field`라 하고 `Nat`의 별칭으로
정의한다.
-/

abbrev Field := Nat

/-!
술어 `hfield p k v`는 레코드 `p`의 필드 `k`에 값 `v`가 저장되어 있음을 나타낸다. 배열과 마찬가지로 주소
`p + 1 + k`의 셀이다. `k`가 자연수이므로 `hcell`의 정의에 있던 조건 `0 ≤ i`는 필요 없다. 사용자는 이 술어를 추상
술어로 여기면 된다. 레코드를 사용하는 프로그램은 이 정의를 펼치지 않고 검증한다.
-/

def hfield (p : Nat) (k : Field) (v : Val) : HProp Val := hsingle (p + 1 + k) v

/-!
리스트 셀 레코드를 매번 `hheader 2 p ⋆ p ▹ head ↦ x ⋆ p ▹ tail ↦ q`로 기술하면 식이 길고 다루기 번거롭다. 레코드
전반에 쓰는 표현 술어를 도입하면 같은 리스트 셀을 `p ~~~> [(head, x), (tail, q)]`처럼 간결하게 나타낼 수 있다.

이제 이를 위해 힙 술어 `hfields`와 `hrecord`를 도입한다. 두 술어로 레코드 연산에 꼭 필요한 메모리만 다루는 명세와
더 넓은 메모리 영역을 다루는 명세를 모두 작성할 수 있다.

### 여러 필드의 표현

레코드 필드 하나는 필드 이름과 그 필드에 저장된 값을 짝지어 나타낸다. 레코드는 이런 쌍의 리스트로 나타낸다.
-/

abbrev Fields := List (Field × Val)

/-!
힙 술어 `hfields kvs p`는 위치 `p`에 리스트 `kvs`가 기술하는 필드들이 놓여 있음을 나타낸다. `hfields kvs p`는 `kvs`에
대한 재귀로 정의한다. `kvs`가 비어 있으면 빈 힙을 나타낸다. 비어 있지 않으면 리스트는 첫 원소 `(k, v)`와 꼬리로
나뉜다. `hfield p k v`는 오프셋 `k`에 값 `v`가 저장된 필드를 나타내고, 나머지 필드는 재귀 호출이 나타낸다. 모든
필드의 위치를 같은 `p`에서부터 계산하므로 `hseg`와 달리 재귀 호출에서 시작점이 밀리지 않는다.
-/

def hfields : Fields → Nat → HProp Val
  | [], _ => hempty
  | (k, v) :: kvs, p => hstar (hfield p k v) (hfields kvs p)

/-!
head 필드의 값이 `x`이고 tail 필드의 값이 `q`인 리스트 셀은 리스트 `[(head, x), (tail, q)]`로 나타낸다. Lean의
리스트와 쌍 문법만으로도 충분히 간결하므로 별도의 표기는 만들지 않는다.

### 레코드의 표현

힙 술어 `hrecord kvs p`는 레코드의 모든 필드와 헤더를 함께 기술한다. 필드 셀은 `hfields kvs p`로, 헤더는
`hheader n p`로 나타낸다. 여기서 `n`은 리스트 `kvs`의 키가 모두 `0` 이상 `n` 미만이 되게 하는 값이어야 한다.

`hrecord kvs p`를 더 유연하게 정의하면 리스트 `kvs` 안의 필드를 임의로 재배열할 수 있다. 이 강의에서는 순열로 인해
증명이 복잡해지는 것을 피하려고 필드를 언제나 오프셋 순서대로 나열한다고 가정한다.

보조 술어 `maps_all_fields n kvs`는 연관 리스트 `kvs`의 키들이 처음 `n`개의 자연수를 순서대로 나열한 수열, 즉
`[0, 1, ..., n-1]`과 정확히 일치한다는 뜻이다. 이 수열이 `List.range n`이다.
-/

def maps_all_fields (n : Nat) (kvs : Fields) := kvs.map Prod.fst = List.range n

/-!
`hrecord kvs p`는 `maps_all_fields n kvs`를 이용해 헤더에 저장된 값 `n`과 필드의 내용을 기술하는 연관 리스트 `kvs`를
연결한다.
-/

def hrecord (kvs : Fields) (p : Nat) : HProp Val := hexists fun n : Nat =>
  hstar (hheader n p) (hstar (hfields kvs p) (hpure (maps_all_fields n kvs)))

/-!
`hrecord kvs p`는 `p ~~~> kvs`로, `hfield p k v`는 `p ▹ k ↦ v`로, `hstar`는 `⋆`로 쓰는 표기를 도입한다. 이 표기들은 이
파일 안에서만 유효하다. 뒤에 나오는 장에서 쓰는 정리들은 원래 이름으로 적는다.
-/

local infixr:65 " ⋆ " => hstar
local notation:67 p:68 " ▹ " k:68 " ↦ " v:68 => hfield p k v
local notation:67 p:68 " ~~~> " kvs:68 => hrecord kvs p

/-!
`hrecord`의 정의에서 필드 수는 존재 양화사 안에 숨어 있다. 키의 리스트가 `List.range n`이므로 필드 수는 리스트의
길이와 같다. 다음 두 보조정리가 이 사실을 드러낸다. 두 번째 보조정리로 `hrecord` 술어를 `hheader` 하나와 여러
`hfield` 술어의 분리 논리곱으로 바꿀 수 있다.
-/

private theorem record_shape (fs : Fields) (p : Nat) :
    hrecord fs p = hstar (hpure (maps_all_fields fs.length fs))
      (hstar (hheader fs.length p) (hfields fs p)) := by
  apply hprop_eq
  intro h
  rw [hstar_hpure_l]
  constructor
  · rintro ⟨n, hn⟩
    rw [hstar_comm (hfields fs p), hstar_comm_assoc, hstar_hpure_l] at hn
    obtain ⟨keys, shape⟩ := hn
    have lengthEq := congrArg List.length keys
    have e : fs.length = n := by simpa [maps_all_fields] using lengthEq
    subst n
    exact ⟨keys, shape⟩
  · rintro ⟨keys, shape⟩
    refine ⟨fs.length, ?_⟩
    change hstar (hheader fs.length p) (hstar (hfields fs p) (hpure (maps_all_fields fs.length fs))) h
    rw [hstar_comm (hfields fs p), hstar_comm_assoc, hstar_hpure_l]
    exact ⟨keys, shape⟩

theorem hrecord_elim (p : Nat) (fs : Fields) : SLF.Himpl.himpl (hrecord fs p)
    (hstar (hheader fs.length p) (hfields fs p)) := by
  intro h hr
  rw [record_shape, hstar_hpure_l] at hr
  exact hr.2

/-!
예를 들어 리스트 셀의 필드 이름을 정의하고, `p ~~~> [(head, x), (tail, q)]`가 `hheader 2 p`, `p ▹ head ↦ x`,
`p ▹ tail ↦ q`의 분리 논리곱과 같음을 보이자. 왼쪽에서 오른쪽으로 갈 때는 `hrecord_elim`을 적용한다. 구체적인
리스트의 길이는 Lean이 계산하므로 `change`로 `2`라고 바꿔 쓸 수 있다. 반대 방향에서는 존재 양화사에 `2`를 넣고,
`maps_all_fields 2 [(head, x), (tail, q)]`는 `rfl`로 계산해 증명한다.
-/

def head : Field := 0

def tail : Field := 1

theorem demo_hrecord_intro_elim (p : Nat) (x q : Val) :
    p ~~~> [(head, x), (tail, q)] = hheader 2 p ⋆ p ▹ head ↦ x ⋆ p ▹ tail ↦ q := by
  apply hprop_eq
  intro h
  constructor
  · intro record
    have parts := hrecord_elim p _ h record
    change (hheader 2 p ⋆ hfields [(head, x), (tail, q)] p) h at parts
    simpa only [hfields, hstar_hempty_r] using parts
  · intro parts
    refine ⟨2, ?_⟩
    change (hheader 2 p ⋆ hfields [(head, x), (tail, q)] p ⋆ hpure _) h
    rw [← hstar_assoc, hstar_comm, hstar_hpure_l]
    exact ⟨rfl, by simpa only [hfields, hstar_hempty_r] using parts⟩

/-!
### 레코드 필드 읽기에 대한 추론

읽기 연산은 `.app (.val (val_get_field k)) (.val (.loc p))` 꼴의 항으로 나타낸다. 여기서 `k`는 필드 이름이고 `p`는
레코드의 위치다. 설명에서는 이를 `p.k`로 쓴다.

여기서 `k`는 타입 `Val`인 프로그램 값이 _아니라_, 자연수를 가리키는 이름이다. `val_get_field`의 타입은
`Field → Val`이다. 필드 `k`를 주면 프로그램 값을 만들어 내는 Lean 함수이고, 프로그램 안에서는 이 값을 포인터 `p`에
적용할 수 있다. 이 프로그램은 주소 `p + 1 + k`를 두 단계로 계산한 뒤 그 셀을 읽는다. 오프셋 `k`는 코드 안에 정수
상수 `.int k`로 들어간다.
-/

def val_get_field (k : Field) : Val := .fn "p" <|
  .letE "p1" (binary .ptrAdd (.var "p") (.val (.int 1))) <|
  .letE "q" (binary .ptrAdd (.var "p1") (.val (.int k))) <|
  unary .get (.var "q")

/-!
읽기 연산은 세 가지 수준에서 명세할 수 있다. 첫 번째 명세는 `p ▹ k ↦ v`로 나타낸 단일 필드만 다루므로 필요한 메모리
영역이 작다. `Prim.get`의 명세와 매우 비슷하며 반환값은 정확히 `v`다. 증명은 `triple_array_get_hcell`과 같은 순서로
진행한다.
-/

theorem triple_get_field (p : Nat) (k : Field) (v : Val) :
    triple (.app (.val (val_get_field k)) (.val (.loc p))) (hfield p k v)
      (fun r => hstar (hpure (r = v)) (hfield p k v)) := by
  intro h hf
  change h = Heap.single (p + 1 + k) v at hf
  subst h
  apply Eval.appFn
  apply eval_let_ptr_add p 1 (by decide)
  apply eval_let_ptr_add (p + 1) (k : Int) (by omega)
  exact Eval.get (by simp [Heap.single, Heap.write]) ((hstar_hpure_l _ _ _).mpr ⟨rfl, rfl⟩)

/-!
둘째, `hfields kvs p` 형태로 기술한 필드 리스트를 기준으로 읽기 연산을 명세할 수 있다. 이를 위해 레코드의 필드
리스트 `kvs`에서 필드 `k`에 대응하는 값 `v`를 찾는 함수 `hfields_lookup`을 도입한다. `k`가 `kvs`에 들어 있다고 단정할
수 없으므로 `hfields_lookup k kvs`의 반환 타입은 `Option Val`이다.
-/

def hfields_lookup (k : Field) : Fields → Option Val
  | [] => none
  | (j, v) :: kvs => if k = j then some v else hfields_lookup k kvs

/-!
구체적인 필드 리스트가 주어지면 필드에 저장된 값이 변수일 때도 Lean이 결과를 계산한다. 덕분에 아래 명세들을
편하게 쓸 수 있다. 전제를 `rfl`로 증명하면 되기 때문이다.
-/

example (x q : Val) : hfields_lookup tail [(head, x), (tail, q)] = some q := rfl
example (x q : Val) : hfields_lookup 5 [(head, x), (tail, q)] = none := rfl

/-!
`hfields_lookup k kvs`가 `some v`를 반환한다는 전제 아래, 읽기 연산은 `v`를 반환한다고 명세한다. 보조정리
`lookup_focus`는 필드 `k`를 다른 필드들이 담긴 프레임 `F`에서 떼어 낼 수 있다고 말한다.
-/

private theorem lookup_focus (p : Nat) (k : Field) (v : Val) (fs : Fields)
    (ok : hfields_lookup k fs = some v) :
    ∃ F, hfields fs p = hstar (hfield p k v) F := by
  induction fs with
  | nil => simp [hfields_lookup] at ok
  | cons f fs ih =>
    obtain ⟨j, w⟩ := f
    by_cases e : k = j
    · subst j
      simp [hfields_lookup] at ok
      subst w
      exact ⟨hfields fs p, rfl⟩
    · simp [hfields_lookup, e] at ok
      obtain ⟨F, hF⟩ := ih ok
      exact ⟨hstar (hfield p j w) F, by rw [hfields, hF, hstar_comm_assoc]⟩

theorem triple_get_field_hfields (fs : Fields) (p : Nat) (k : Field) (v : Val)
    (ok : hfields_lookup k fs = some v) :
    triple (.app (.val (val_get_field k)) (.val (.loc p))) (hfields fs p)
      (fun r => hstar (hpure (r = v)) (hfields fs p)) := by
  obtain ⟨F, eq⟩ := lookup_focus p k v fs ok
  rw [eq]
  exact triple_conseq (triple_frame F (triple_get_field p k v)) (SLF.Himpl.himpl_refl _)
    (fun r h hh => (hstar_assoc _ _ _ ▸ hh))

/-!
셋째, 헤더를 포함한 레코드 전체를 기술하는 술어 `hrecord kvs p`를 기준으로 읽기 연산을 명세할 수 있다. 명세의 구조는
비슷하며, 증명에서는 헤더를 프레임으로 떼어 둔다.
-/

theorem triple_get_field_hrecord (fs : Fields) (p : Nat) (k : Field) (v : Val)
    (ok : hfields_lookup k fs = some v) :
    triple (.app (.val (val_get_field k)) (.val (.loc p))) (hrecord fs p)
      (fun r => hstar (hpure (r = v)) (hrecord fs p)) := by
  intro h hr
  rw [record_shape, hstar_hpure_l] at hr
  obtain ⟨keys, hf⟩ := hr
  rw [hstar_comm] at hf
  refine eval_conseq ((triple_frame _ (triple_get_field_hfields fs p k v ok)) h hf) ?_
  intro r h' hh
  rw [hstar_assoc, hstar_hpure_l] at hh
  rw [hstar_hpure_l, record_shape, hstar_hpure_l]
  exact ⟨hh.1, keys, (hstar_comm _ _ ▸ hh.2)⟩

/-!
### 레코드 필드 쓰기에 대한 추론

쓰기 연산은 `callArgs (.val (val_set_field k)) [.val (.loc p), .val v]` 꼴의 항으로 나타낸다. `k`는 필드 이름, `p`는
레코드의 위치, `v`는 필드에 새로 쓸 값이다. 설명에서는 이를 `p.k := v`로 쓴다. 구현에서는 `val_get_field`와 같은
주소를 계산한다.
-/

def val_set_field (k : Field) : Val := .fn "p" <| .fn "v" <|
  .letE "p1" (binary .ptrAdd (.var "p") (.val (.int 1))) <|
  .letE "q" (binary .ptrAdd (.var "p1") (.val (.int k))) <|
  binary .set (.var "q") (.var "v")

/-!
읽기와 마찬가지로 쓰기도 세 가지 수준에서 명세할 수 있다. 먼저 필드 하나를 기준으로 명세한다.
-/

theorem triple_set_field (p : Nat) (k : Field) (old v : Val) :
    triple (callArgs (.val (val_set_field k)) [.val (.loc p), .val v])
      (hfield p k old) (fun _ => hfield p k v) := by
  intro h hf
  change h = Heap.single (p + 1 + k) old at hf
  subst h
  apply eval_apply_two (by decide)
  apply eval_let_ptr_add p 1 (by decide)
  apply eval_let_ptr_add (p + 1) (k : Int) (by omega)
  apply Eval.set (old := old)
  · simp [Heap.single, Heap.write]
  · apply Heap.ext_lookup
    intro j
    by_cases e : j = p + 1 + k <;> simp [Heap.single, Heap.write, e]

/-!
또는 `hfields_update`라는 보조 함수를 사용해 `hfields`나 `hrecord`를 기준으로 명세할 수 있다. 이 함수는 쓰기 연산의
결과를 반영한 새 필드 리스트를 계산한다. 구체적으로 `hfields_update k w kvs`는 이름이 `k`인 필드의 내용을 값 `w`로
바꾼다. 갱신할 필드 `k`가 리스트 `kvs`에 실제로 있으면 `some kvs'`를 반환하며, `kvs'`는 바뀐 레코드 필드들을
나타낸다. 필드가 없으면 `none`을 반환한다.
-/

def hfields_update (k : Field) (x : Val) : Fields → Option Fields
  | [] => none
  | (j, v) :: kvs =>
    if k = j then some ((k, x) :: kvs) else
      (hfields_update k x kvs).map ((j, v) :: ·)

example (x q w : Val) :
    hfields_update tail w [(head, x), (tail, q)] = some [(head, x), (tail, w)] := rfl

/-!
`hfields`를 사용한 명세에서는 보조정리 `update_focus`가 제공하는 프레임이 갱신 전과 후에 같다는 점을 이용한다.
-/

private theorem update_focus (p : Nat) (k : Field) (v : Val) (fs fs' : Fields)
    (ok : hfields_update k v fs = some fs') :
    ∃ old F, hfields fs p = hstar (hfield p k old) F ∧ hfields fs' p = hstar (hfield p k v) F := by
  induction fs generalizing fs' with
  | nil => simp [hfields_update] at ok
  | cons f fs ih =>
    obtain ⟨j, w⟩ := f
    by_cases e : k = j
    · subst j
      simp [hfields_update] at ok
      subst fs'
      exact ⟨w, hfields fs p, rfl, rfl⟩
    · cases tailEq : hfields_update k v fs with
      | none => simp [hfields_update, e, tailEq] at ok
      | some tail =>
        simp [hfields_update, e, tailEq] at ok
        subst fs'
        obtain ⟨old, F, before, after⟩ := ih tail tailEq
        refine ⟨old, hstar (hfield p j w) F, ?_, ?_⟩
        · rw [hfields, before, hstar_comm_assoc]
        · rw [hfields, after, hstar_comm_assoc]

theorem triple_set_field_hfields (fs fs' : Fields) (p : Nat) (k : Field) (v : Val)
    (ok : hfields_update k v fs = some fs') :
    triple (callArgs (.val (val_set_field k)) [.val (.loc p), .val v]) (hfields fs p)
      (fun _ => hfields fs' p) := by
  obtain ⟨old, F, before, after⟩ := update_focus p k v fs fs' ok
  rw [before, after]
  exact triple_frame F (triple_set_field p k old v)

/-!
`hrecord`를 사용한 명세도 비슷한 구조를 따른다. 증명에는 한 가지 사실이 더 필요하다. 값을 갱신해도 필드 이름이
보존되고, 따라서 `maps_all_fields`도 보존된다는 사실이다. 그렇지 않으면 헤더가 리스트와 어긋날 수 있다. 이를 두
단계에 걸쳐 증명한다.
-/

theorem hfields_update_preserves_fields (fs fs' : Fields) (k : Field) (v : Val)
    (ok : hfields_update k v fs = some fs') : fs'.map Prod.fst = fs.map Prod.fst := by
  induction fs generalizing fs' with
  | nil => simp [hfields_update] at ok
  | cons f fs ih =>
    obtain ⟨j, w⟩ := f
    by_cases e : k = j
    · subst j
      simp [hfields_update] at ok
      subst fs'
      rfl
    · cases eq : hfields_update k v fs with
      | none => simp [hfields_update, e, eq] at ok
      | some tail =>
        simp [hfields_update, e, eq] at ok
        subst fs'
        simp [ih tail eq]

theorem hfields_update_preserves_maps_all_fields (fs fs' : Fields) (n : Nat) (k : Field) (v : Val)
    (ok : hfields_update k v fs = some fs') : maps_all_fields n fs = maps_all_fields n fs' := by
  simp only [maps_all_fields, hfields_update_preserves_fields fs fs' k v ok]

/-!
이제 명세를 유도할 수 있다.
-/

theorem triple_set_field_hrecord (fs fs' : Fields) (p : Nat) (k : Field) (v : Val)
    (ok : hfields_update k v fs = some fs') :
    triple (callArgs (.val (val_set_field k)) [.val (.loc p), .val v]) (hrecord fs p)
      (fun _ => hrecord fs' p) := by
  intro h hr
  rw [record_shape, hstar_hpure_l] at hr
  obtain ⟨keys, hf⟩ := hr
  rw [hstar_comm] at hf
  refine eval_conseq ((triple_frame _ (triple_set_field_hfields fs fs' p k v ok)) h hf) ?_
  intro _ h' hh
  have same := hfields_update_preserves_fields fs fs' k v ok
  have lengths : fs'.length = fs.length := by simpa using congrArg List.length same
  rw [record_shape, lengths, hstar_hpure_l]
  exact ⟨(hfields_update_preserves_maps_all_fields fs fs' _ k v ok) ▸ keys, hstar_comm _ _ ▸ hh⟩

/-!
### 레코드에 접근하는 프로그램의 검증

`hrecord`를 기준으로 한 명세를 사용해, 리스트 셀의 head 필드에 저장된 정수를 1만큼 늘리고 그 값을 반환하는 함수를
검증해 보자. 접근할 때마다 되풀이되는 단계는 매크로 두 개로 줄여 쓴다. 전술 `get_field hs`는 읽은 결과를 바인딩하는
`let`을, `set_field hs`는 뒤에 다른 명령이 이어지는 쓰기를 처리한다. `hs`는 현재 상태를 기술하는 가설이다. 두 전술
모두 `rfl`로 필드 리스트에서 `hfields_lookup`이나 `hfields_update`를 계산한다.
-/

local macro "get_field " hs:term : tactic =>
  `(tactic| refine eval_let_read _ _ (triple_get_field_hrecord _ _ _ _ rfl _ $hs) ?_)

local macro "set_field " hs:term : tactic =>
  `(tactic| refine Eval.seq (triple_set_field_hrecord _ _ _ _ _ rfl _ $hs) ?_)

/-- `fun p => let x = p.head in let y = x + 1 in p.head := y; y` -/
def val_incr_head : Val := .fn "p" <|
  .letE "x" (.app (.val (val_get_field head)) (.var "p")) <|
  .letE "y" (binary .add (.var "x") (.val (.int 1))) <|
  .seq (callArgs (.val (val_set_field head)) [.var "p", .var "y"]) (.var "y")

theorem triple_incr_head (p : Nat) (n : Int) (q : Val) :
    triple (.app (.val val_incr_head) (.val (.loc p))) (p ~~~> [(head, .int n), (tail, q)])
      (fun r => hpure (r = .int (n + 1)) ⋆ p ~~~> [(head, .int (n + 1)), (tail, q)]) := by
  intro s hs
  slf_beta
  get_field hs
  intro s₁ hs₁
  apply eval_let_result (.int (n + 1)) (Eval.add ⟨rfl, rfl⟩)
  set_field hs₁
  intro _ s₂ hs₂
  exact Eval.val ((hstar_hpure_l _ _ _).mpr ⟨rfl, hs₂⟩)

/-!
`Repr` 장에서는 같은 명세를 연결 리스트, 스택, 트리에 적용한다. 이로써 레코드 접근에 대해 추론하는 방법을 모두
살펴보았다.
-/


/-!
## 선택 학습

ML에서 레코드를 할당하려면 모든 필드의 초기값을 제공해야 한다. 이 절에서는 앞의 배열 장과 같은 방식으로 블록
할당과 포인터 산술을 이용해 이 할당을 구현한다.

### 초기화하지 않고 레코드를 할당하는 연산의 구현

필드가 `n`개인 레코드는 크기가 `n+1`인 메모리 블록으로 나타낸다는 점을 떠올려 보자. 블록의 첫 셀이 헤더에
해당하며 필드 수인 `n`을 저장한다. 나머지 `n`개 셀은 각 필드의 값을 저장한다.

새 레코드를 할당하고 지정한 값들로 초기화하는 연산은 두 단계로 구현할 수 있다. 첫 번째 함수
`val_alloc_hrecord`는 필드 이름 `n`개의 리스트를 받아 필드 `n`개짜리 레코드를 할당한다. 이때 각 필드의 내용은
'초기화되지 않음'으로 명세한다. 두 번째 함수는 필드 이름 `n`개와 값 `n`개를 받는다. 먼저 첫 번째 함수를 호출해
레코드를 할당한 다음, 필드마다 한 번씩 쓰기 연산을 수행해 해당 메모리 셀에 주어진 값을 저장한다.

이 절에서는 첫 단계인 초기화 없는 할당을 다룬다. 값 `val_alloc_hrecord ks`는 필드 이름을 담은 Lean 리스트에 따라
정해진다. 이 값은 유닛 인자에 적용하면 `ks.length`개의 필드를 가진 레코드를 할당하는 함수다. 이 연산의 명세는
`ks`가 `[0, 1, 2, ..., n-1]` 꼴인 경우에만 주어진다.

이 연산은 새 위치 `p`에 크기가 `n+1`인 블록을 할당한 뒤 헤더 셀에 값 `n`을 쓰고 주소 `p`를 반환한다. 아래 정의에서
`ks.length`는 프로그램의 일부가 아니라 Lean 식이다. 그 값이 코드에 정수 상수로 들어간다.
-/

def val_alloc_hrecord (ks : List Field) : Val := .fn "u" <|
  .letE "m" (binary .add (.val (.int ks.length)) (.val (.int 1))) <|
  .letE "p" (unary .allocBlock (.var "m")) <|
  .seq (binary .set (.var "p") (.val (.int ks.length))) (.var "p")

/-!
핵심 보조정리는 다음과 같다. 키-값 쌍의 리스트 `kvs`에서 키가 연속된 필드 이름이라면, `hfields kvs p`로 나타낸 필드
리스트는 `hrange (kvs.map Prod.snd) (p+1)`로 나타낸 연속 셀 구간과 일치한다. 여기서 `hrange`의 정의는 `Arrays` 장에서
가져온다. 귀납법은 더 일반적인 명제에 적용한다. 이 명제에서는 키가 임의의 수 `base`에서 시작해 리스트
`List.range' base kvs.length`를 이룬다.
-/

private theorem hfields_eq_range_from (fs : Fields) (base p : Nat)
    (keys : fs.map Prod.fst = List.range' base fs.length) :
    hfields fs p = hrange (fs.map Prod.snd) (p + 1 + base) := by
  induction fs generalizing base with
  | nil => rfl
  | cons f fs ih =>
    obtain ⟨k, v⟩ := f
    simp only [List.map_cons, List.length_cons, List.range'_succ, List.cons.injEq] at keys
    obtain ⟨rfl, rest⟩ := keys
    simp only [hfields, hfield, List.map_cons, hrange, ih _ rest, Nat.add_assoc]

theorem hfields_eq_hrange (z : Nat) (xs : List Val) (p : Nat) (fs : Fields)
    (keys : maps_all_fields z fs) (size : z = xs.length) (vals : xs = fs.map Prod.snd) :
    hfields fs p = hrange xs (p + 1) := by
  subst xs
  have lengthEq : z = fs.length := by simpa using size
  subst z
  simpa using hfields_eq_range_from fs 0 p (by simpa [maps_all_fields, List.range_eq_range'] using keys)

/-!
`val_alloc_hrecord ks`의 사전조건은 빈 힙이고, 사후조건은 `hrecord kvs p` 꼴이다. 여기서 리스트 `kvs`는 `ks`의 각 필드
이름을 값 `.uninit`에 대응시킨다. 전제 `ks = List.range ks.length`는 리스트 `ks`에 0부터 시작하는 연속된 오프셋이
담겼는지 확인한다.
-/

theorem triple_alloc_hrecord (ks : List Field) (numbered : ks = List.range ks.length) :
    triple (.app (.val (val_alloc_hrecord ks)) (.val .unit)) hempty (fun r h =>
      ∃ p, r = .loc p ∧ hrecord (ks.map (fun k => (k, .uninit))) p h) := by
  intro h hh
  apply Eval.appFn
  apply eval_let_result (.int ((ks.length : Int) + 1))
  · exact Eval.add ⟨rfl, rfl⟩
  · refine Eval.letE (triple_alloc ((ks.length : Int) + 1) (by omega) h hh) ?_
    rintro _ h' ⟨p, rfl, mem⟩
    rw [hstar_comm, hstar_hpure_l] at mem
    obtain ⟨_, mem⟩ := mem
    have count : ((ks.length : Int) + 1).natAbs = ks.length + 1 := rfl
    rw [count, List.replicate_succ] at mem
    change hstar (hsingle p .uninit) (hrange (List.replicate ks.length .uninit) (p + 1)) h' at mem
    refine Eval.seq ((triple_frame _ (SLF.Rules.triple_set p .uninit (.int ks.length))) h' mem) ?_
    intro _ s hs
    apply Eval.val
    refine ⟨p, rfl, ?_⟩
    let fs : Fields := ks.map (fun k => (k, .uninit))
    have keys : maps_all_fields ks.length fs := by
      simpa [fs, maps_all_fields, Function.comp_def] using numbered
    have vals : List.replicate ks.length Val.uninit = fs.map Prod.snd := by
      simp [fs, List.map_map, Function.comp_def, List.map_const']
    have eq := hfields_eq_hrange ks.length _ p fs keys (by simp) vals
    refine ⟨ks.length, ?_⟩
    change hstar (hheader ks.length p) (hstar (hfields fs p) (hpure (maps_all_fields ks.length fs))) s
    rw [hstar_comm (hfields fs p), hstar_comm_assoc, hstar_hpure_l, eq]
    exact ⟨keys, hs⟩

/-!
이름 리스트가 구체적이면 Lean이 `length`, `range`, `map`을 계산해, 필드 이름을 인덱스로 쓰는 리스트까지 기대한 형태
그대로 얻는다. 예를 들어 리스트 셀 할당은 다음과 같이 명세할 수 있다. 전제는 `rfl`로 증명한다. 사후조건은
`triple_alloc_hrecord`의 것과 다르게 적었지만 계산하면 같다.
-/

theorem triple_alloc_mcons :
    triple (.app (.val (val_alloc_hrecord [head, tail])) (.val .unit)) hempty (fun r h =>
      ∃ p, r = .loc p ∧ hrecord [(head, .uninit), (tail, .uninit)] p h) :=
  triple_alloc_hrecord [head, tail] rfl

/-!
### 초기화를 포함한 레코드 할당의 구현

필드 수에 관계없이 동작하는 할당 연산을 정의할 수도 있지만, 여기서는 기술적인 세부 사항을 줄이기 위해 필드가
정확히 두 개인 경우만 다룬다. `val_new_hrecord_2`는 이름 두 개를 인자로 받아 값을 만드는 Lean 함수다. 예를 들어
`val_new_hrecord_2 head tail`은 프로그램 문법 안에서 두 인자 `x1`과 `x2`에 적용할 수 있는 값이다.
-/

def val_new_hrecord_2 (k₁ k₂ : Field) : Val := .fn "x1" <| .fn "x2" <|
  .letE "p" (.app (.val (val_alloc_hrecord [k₁, k₂])) (.val .unit)) <|
  .seq (callArgs (.val (val_set_field k₁)) [.var "p", .var "x1"]) <|
  .seq (callArgs (.val (val_set_field k₂)) [.var "p", .var "x2"]) (.var "p")

/-!
이 연산의 명세는 다음과 같다. 전제 `k₁ = 0`과 `k₂ = 1`은 0부터 오름차순으로 필드 이름을 주도록 한다. 사후조건은 주소
`p`에 있는 레코드를 술어 `hrecord [(k₁, v₁), (k₂, v₂)] p`로 기술한다.
-/

theorem triple_new_hrecord_2 (k₁ k₂ : Field) (v₁ v₂ : Val) (h₁ : k₁ = 0) (h₂ : k₂ = 1) :
    triple (callArgs (.val (val_new_hrecord_2 k₁ k₂)) [.val v₁, .val v₂]) hempty (fun r h =>
      ∃ p, r = .loc p ∧ hrecord [(k₁, v₁), (k₂, v₂)] p h) := by
  subst k₁
  subst k₂
  intro h hh
  slf_beta
  refine Eval.letE (triple_alloc_mcons h hh) ?_
  rintro _ s ⟨p, rfl, hs⟩
  refine Eval.seq (triple_set_field_hrecord [(0, .uninit), (1, .uninit)] [(0, v₁), (1, .uninit)]
    p 0 v₁ rfl s hs) ?_
  intro _ s' hs'
  refine Eval.seq (triple_set_field_hrecord [(0, v₁), (1, .uninit)] [(0, v₁), (1, v₂)]
    p 1 v₂ rfl s' hs') ?_
  intro _ _ hf
  exact Eval.val ⟨p, rfl, hf⟩

/-!
예를 들어 `mcons x q`는 head 값이 `x`이고 tail 포인터가 `q`인 리스트 셀을 할당한다.
-/

def mcons := val_new_hrecord_2 head tail

theorem triple_mcons (x q : Val) :
    triple (callArgs (.val mcons) [.val x, .val q]) hempty (fun r h =>
      ∃ p, r = .loc p ∧ hrecord [(head, x), (tail, q)] p h) :=
  triple_new_hrecord_2 head tail x q rfl rfl

/-!
이로써 블록 할당과 포인터 산술로 구현한 레코드 연산의 검증을 마쳤다. `val_new_hrecord_2`를 임의 개수의 필드에
적용하도록 일반화하려면 더 복잡한 메타프로그래밍이 필요하다. 이는 이 강의의 범위를 벗어난다. 필드가 더 많은
레코드는 `val_alloc_hrecord`를 한 번 호출한 뒤 필드마다 한 번씩 쓰는 코드를 직접 작성해 만들 수도 있다.

### 접근 명세의 최약 사전조건 형태

분리 논리 증명을 자동화하는 도구는 호출마다 명세를 찾아 무엇을 더 증명해야 하는지 계산한다. 레코드 접근에서도 그렇게
하려면 `val_get_field`와 `val_set_field`의 명세를 현재 힙 술어 `H`와 원하는 사후조건 `Q`에서 출발하는 형태로 바꾸어야
한다. 이 절에서는 그런 자동화의 바탕이 되는 보조정리 두 개를 증명한다. 자동화 자체는 정의하지 않는다. 이 장에서
제공하는 전술은 앞의 매크로 `get_field`와 `set_field`뿐이다.

힙 술어 `wpgen_app t Q`는 어떤 `H`가 그 힙에서 성립하고 `triple t H Q`가 참일 때 그 힙에서 성립한다. 술어 `postWand P Q`는
두 사후조건 사이의 매직 완드다. 모든 결과 `r`에 대해 `P r`을 `Q r`로 바꾸어 주는 힙을 나타낸다.
-/

def wpgen_app (t : Term) (Q : Post) : HProp Val :=
  hexists (fun H : HProp Val => hstar H (hpure (triple t H Q)))

def postWand (P Q : Post) : HProp Val := fun h => ∀ r, wand (P r) (Q r) h

/-!
트리플과의 관계는 단순하다. `triple t H Q`를 증명하려면 `H`가 `wpgen_app t Q`를 함의함을 보이면 된다.
-/

theorem triple_of_wpgen_app {t : Term} {H : HProp Val} {Q : Post}
    (pre : SLF.Himpl.himpl H (wpgen_app t Q)) : triple t H Q := by
  intro s hs
  obtain ⟨H', hH'⟩ := pre s hs
  change (H' ⋆ hpure (triple t H' Q)) s at hH'
  rw [hstar_comm, hstar_hpure_l] at hH'
  exact hH'.1 s hH'.2

/-!
반대로 명세 `triple t P R`이 있으면, `P`와 함께 `R`을 `Q`로 바꾸어 주는 자원을 소유할 때 `wpgen_app t Q`를 얻는다.
증명에서는 이 자원을 호출의 프레임으로 둔다.
-/

private theorem apply_record_spec {t : Term} {P : HProp Val} {R Q : Post} (spec : triple t P R) :
    SLF.Himpl.himpl (hstar P (postWand R Q)) (wpgen_app t Q) := by
  intro s hs
  refine ⟨hstar P (postWand R Q), ?_⟩
  change hstar (hstar P (postWand R Q)) (hpure (triple t (hstar P (postWand R Q)) Q)) s
  rw [hstar_comm (hstar P (postWand R Q)), hstar_hpure_l]
  refine ⟨triple_conseq (triple_frame _ spec) (SLF.Himpl.himpl_refl _) ?_, hs⟩
  rintro r _ ⟨a, b, ha, hb, hd, rfl⟩
  exact hb r a ha hd

/-!
`xapp_get_field_lemma`는 `triple_get_field_hrecord` 명세를 이 형태로 바꾸어 쓴 보조정리다. 전제에 따르면 `H`는
`∃ fs, hrecord fs p ⋆ (match hfields_lookup k fs with ...)`를 함의한다. 이때 `match` 식은 조건
`hfields_lookup k fs = some v`를 반영한다. 필드가 없으면 `False`를 증명해야 한다.
-/

theorem xapp_get_field_lemma (H : HProp Val) (k : Field) (p : Nat) (Q : Post)
    (pre : SLF.Himpl.himpl H (hexists (fun fs : Fields => hstar (hrecord fs p)
      (match hfields_lookup k fs with
       | none => hpure False
       | some v => postWand (fun r => hstar (hpure (r = v)) (hrecord fs p)) Q)))) :
    SLF.Himpl.himpl H (wpgen_app (.app (.val (val_get_field k)) (.val (.loc p))) Q) := by
  intro s hs
  obtain ⟨fs, hf⟩ := pre s hs
  cases eq : hfields_lookup k fs with
  | none =>
    rw [eq, hstar_comm, hstar_hpure_l] at hf
    exact False.elim hf.1
  | some v =>
    rw [eq] at hf
    exact apply_record_spec (triple_get_field_hrecord fs p k v eq) s hf

/-!
마찬가지로 `xapp_set_field_lemma`는 `triple_set_field_hrecord` 명세를 다시 쓴 보조정리다. 여기서도 패턴 매칭으로 가정
`hfields_update k v fs = some fs'`를 나타낸다.
-/

theorem xapp_set_field_lemma (H : HProp Val) (k : Field) (p : Nat) (v : Val) (Q : Post)
    (pre : SLF.Himpl.himpl H (hexists (fun fs : Fields => hstar (hrecord fs p)
      (match hfields_update k v fs with
       | none => hpure False
       | some fs' => postWand (fun _ => hrecord fs' p) Q)))) :
    SLF.Himpl.himpl H (wpgen_app (callArgs (.val (val_set_field k)) [.val (.loc p), .val v]) Q) := by
  intro s hs
  obtain ⟨fs, hf⟩ := pre s hs
  cases eq : hfields_update k v fs with
  | none =>
    rw [eq, hstar_comm, hstar_hpure_l] at hf
    exact False.elim hf.1
  | some fs' =>
    rw [eq] at hf
    exact apply_record_spec (triple_set_field_hrecord fs fs' p k v eq) s hf

end SLF.Records
