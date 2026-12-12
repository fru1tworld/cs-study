import SoftwareFoundation.«06_SLF».ch12_Arrays

namespace SLF.Records

open scoped SLF.Arrays

-- (** * Records: Reasoning about Records *)
-- * Records: 레코드에 대한 추론
-- 
-- Set Implicit Arguments.
-- From SLF Require Import LibSepReference LibSepTLCbuffer.
-- From SLF Require Import Arrays. Import Realization.
-- 
-- Implicit Types P : Prop.
-- Implicit Types H : hprop.
-- Implicit Types Q : val->hprop.
-- Implicit Type p q : loc.
-- Implicit Type k : nat.
-- Implicit Type i : int.
-- Implicit Type n z : nat.
-- Implicit Type v : val.
-- Implicit Type L : list val.
-- 
-- (* ################################################################# *)
-- (** * First Pass *)
-- * 기본 내용
-- 
-- (** This chapter explains how to specify operations on ML-style records in
--     Separation Logic. In ML-like languages, a record is an allocated object
--     whose header field stores the number of fields of the record. Concretely,
--     each field is stored at a specific offset relative to the header. For
--     example, consider a mutable list cell allocated at location [p]. It is
--     represented in memory as:
-- 이 장에서는 분리 논리로 ML식 레코드의 연산을 명세하는 방법을 살펴본다. ML 계열 언어에서 레코드는
-- 메모리에 할당된 객체이며, 헤더 필드에는 레코드의 필드 수가 저장된다. 각 필드는 헤더에서 정해진
-- 오프셋만큼 떨어진 위치에 놓인다. 예를 들어 위치 [p]에 할당된 가변 리스트 셀의 메모리 배치는
-- 다음과 같다.
-- 
--     - a header at location [p], storing the number of fields, that is, the value
--       [2];
-- - 위치 [p]의 헤더에는 필드 수인 [2]가 저장된다.
--     - a cell at location [p+1], storing the contents of the head field,
-- - 위치 [p+1]의 셀에는 head 필드의 내용이 저장된다.
--     - a cell at location [p+2], storing the contents of the tail field.
-- - 위치 [p+2]의 셀에는 tail 필드의 내용이 저장된다.
-- 
--     Thus, at a low level, such a record can be represented by the heap
--     predicate: [(hheader 2 p) \* ((p+1) ~~> x) \* ((p+2) ~~> q)]. To avoid
--     exposing pointer arithmetic to the end user, we introduce the predicate
--     [hfield p k v], written [p`.k ~~> v], to describe the contents of the field
--     named [k] of the record at location [p].
-- 따라서 저수준에서는 이 레코드를 힙 술어 [(hheader 2 p) \* ((p+1) ~~> x) \* ((p+2) ~~> q)]로
-- 나타낼 수 있다. 사용자가 직접 포인터 산술을 다루지 않아도 되도록 [hfield p k v]라는 술어를
-- 도입하고 [p`.k ~~> v]로 표기한다. 이 술어는 위치 [p]에 있는 레코드에서 이름이 [k]인 필드의
-- 내용을 나타낸다.
-- 
--     The chapter starts by presenting the representation predicate [hfield], as
--     well as a higher-level predicate named [hrecord] for describing all fields
--     at once. The second part of the chapter presents the specification of access
--     and allocation operations. The last part explains how to implement and
--     verify these operations using block allocation and pointer arithmetic. *)
-- 먼저 개별 필드의 표현 술어 [hfield]와 모든 필드를 한꺼번에 기술하는 상위 수준 술어 [hrecord]를
-- 소개한다. 이어서 필드 접근과 레코드 할당 연산의 명세를 살펴본다. 마지막으로 블록 할당과 포인터
-- 산술을 이용해 이 연산들을 구현하고 검증한다.
-- 
-- (* ================================================================= *)
-- (** ** Representation of Individual Record Fields *)
-- ** 개별 레코드 필드의 표현
-- 
-- (** Let us assume that each field name corresponds to a nonnegative offset. Let
--     [field] denote the type of field names, an alias for [nat]. *)
-- 각 필드 이름에는 음이 아닌 오프셋 하나가 대응한다고 가정하자. 필드 이름의 타입을 [field]라 하고
-- [nat]의 별칭으로 정의한다.
-- 
-- Definition field : Type := nat.

open SLF.Hprop SLF.Triples SLF.Arrays
abbrev Field := Nat

-- 
-- (** The predicate [hfield p k v], written [p`.k ~~> v], asserts that the field
--     [k] of the record [p] stores the value [v]. This predicate is presented as
--     an abstract predicate to the end user. Internally, it may be defined using
--     pointer arithmetic. *)
-- 술어 [hfield p k v]는 [p`.k ~~> v]로 표기하며, 레코드 [p]의 필드 [k]에 값 [v]가 저장되어 있음을
-- 나타낸다. 사용자에게는 추상 술어로 제공하지만 내부적으로는 포인터 산술로 정의할 수 있다.
-- 
-- Definition hfield (p:loc) (k:field) (v:val) : hprop :=
--   (p+1+k)%nat ~~> v.

def hfield (p : Nat) (k : Field) (v : Val) : HProp Val := hsingle (p + 1 + k) v

-- 
-- Global Opaque hfield.
-- 
-- Notation "p `. k '~~>' v" := (hfield p k v)
--   (at level 32, k at level 0, no associativity,
--    format "p `. k  '~~>'  v").
-- 
-- (** Writing [(hheader 2 p) \* (p`.head ~~> x) \* (p`.tail ~~> q)] to describe a
--     list cell record is fairly verbose and cumbersome to manipulate. To improve
--     the situation, we introduce a generic representation predicate for records.
--     This predicate allows us to describe the same list cell much more concisely
--     as [p ~~~>`{ head := x; tail := q }].
-- 리스트 셀 레코드를 매번 [(hheader 2 p) \* (p`.head ~~> x) \* (p`.tail ~~> q)]로 기술하면 식이
-- 길고 다루기 번거롭다. 레코드 전반에 쓰는 표현 술어를 도입하면 같은 리스트 셀을
-- [p ~~~>`{ head := x; tail := q }]처럼 간결하게 나타낼 수 있다.
-- 
--     It what follows, we show how to implement this notation by introducing the
--     heap predicates [hfields] and [hrecords]. These predicates will be used for
--     stating both small-footprint and large-footprint specifications for record
--     operations. *)
-- 이제 힙 술어 [hfields]와 [hrecords]를 도입해 이 표기법을 구현한다. 두 술어로 레코드 연산에 꼭
-- 필요한 메모리만 다루는 명세와 더 넓은 메모리 영역을 다루는 명세를 모두 작성할 수 있다.
-- 
-- (* ================================================================= *)
-- (** ** Representation of Sets of Fields *)
-- ** 여러 필드의 표현
-- 
-- (** A record field is described as the pair of a field and a value stored in
--     this field. *)
-- 레코드 필드 하나는 필드 이름과 그 필드에 저장된 값을 짝지어 나타낸다.
-- 
-- Definition hrecord_field : Type := (field * val).
-- 
-- (** A record is described as a list of fields. *)
-- 레코드는 필드의 리스트로 나타낸다.
-- 
-- Definition hrecord_fields : Type := list hrecord_field.

abbrev Fields := List (Field × Val)

-- 
-- (** We let the meta-variable [kvs] range over such lists. *)
-- 이런 리스트를 가리키는 메타변수로 [kvs]를 사용한다.
-- 
-- Implicit Types kvs : hrecord_fields.
-- 
-- (** The heap predicate [hfields kvs p] asserts that, at location [p], one finds
--     the representation of the fields described by the list [kvs]. The predicate
--     [hfields kvs p] is defined recursively on the list [kvs]. If [kvs] is empty,
--     the predicate describes the empty heap predicate. Otherwise, [kvs]
--     decomposes as a head [(k,v)] and a tail [kvs']. The predicate [p`.k ~~> v]
--     describes the field at offset [k], with contents [v]. The predicate
--     [hfields kvs' p] describes the remaining fields. *)
-- 힙 술어 [hfields kvs p]는 위치 [p]에 리스트 [kvs]가 기술하는 필드들이 놓여 있음을 나타낸다.
-- [hfields kvs p]는 [kvs]에 대한 재귀로 정의한다. [kvs]가 비어 있으면 빈 힙 술어가 된다. 비어 있지
-- 않으면 [kvs]는 첫 원소 [(k,v)]와 꼬리 [kvs']로 나뉜다. [p`.k ~~> v]는 오프셋 [k]에 값 [v]가
-- 저장된 필드를, [hfields kvs' p]는 나머지 필드를 나타낸다.
-- 
-- Fixpoint hfields (kvs:hrecord_fields) (p:loc) : hprop :=
--   match kvs with
--   | nil => \[]
--   | (k,v)::kvs' => (p`.k ~~> v) \* (hfields kvs' p)
--   end.

def hfields : Fields → Nat → HProp Val
  | [], _ => hempty
  | (k, v) :: kvs, p => hstar (hfield p k v) (hfields kvs p)

-- 
-- (** A list cell with head field [x] and tail field [q] is represented by the
--     list [(head,x)::(tail,q)::nil]. To support the syntax
--     [`{ head := x; tail := q }], we introduce the following notation. For
--     technical reasons associated with coercions, we need to separately define
--     notation for parsing, where a cast to the type [val] is included, from
--     notation for printing, where such a cast is not included. *)
-- head 필드의 값이 [x]이고 tail 필드의 값이 [q]인 리스트 셀은 리스트 [(head,x)::(tail,q)::nil]로
-- 나타낸다. [`{ head := x; tail := q }]라는 문법을 쓸 수 있도록 아래 표기법을 도입한다. 타입 강제
-- 변환을 처리할 때 파싱용 표기와 출력용 표기를 구분해야 한다. 파싱할 때는 [val]로의 타입 변환을
-- 포함하고, 출력할 때는 이 변환을 생략한다.
-- 
-- Notation "`{ k1 := v1 }" :=
--   ((k1,(v1:val))::nil)
--   (at level 0, k1 at level 0, only parsing).
-- 
-- Notation "`{ k1 := v1 ; k2 := v2 }" :=
--   ((k1,(v1:val))::(k2,(v2:val))::nil)
--   (at level 0, k1, k2 at level 0, only parsing).
-- 
-- Notation "`{ k1 := v1 ; k2 := v2 ; k3 := v3 }" :=
--   ((k1,(v1:val))::(k2,(v2:val))::(k3,(v3:val))::nil)
--   (at level 0, k1, k2, k3 at level 0, only parsing).
-- 
-- Notation "`{ k1 := v1 }" :=
--   ((k1,v1)::nil)
--   (at level 0, k1 at level 0, only printing).
-- 
-- Notation "`{ k1 := v1 ; k2 := v2 }" :=
--   ((k1,v1)::(k2,v2)::nil)
--   (at level 0, k1, k2 at level 0, only printing).
-- 
-- Notation "`{ k1 := v1 ; k2 := v2 ; k3 := v3 }" :=
--   ((k1,v1)::(k2,v2)::(k3,v3)::nil)
--   (at level 0, k1, k2, k3 at level 0, only printing).
-- 
-- Open Scope val_scope.
-- 
-- (* ================================================================= *)
-- (** ** Representation of Records *)
-- ** 레코드의 표현
-- 
-- (** The heap predicate [hrecord kvs p] describes a record by covering not just
--     all the fields of the record but also the header. The cells are described by
--     [hfields kvs p], and the header is described by [hheader n p], where [n]
--     should be such that the keys in the list [kvs] are between [0] inclusive and
--     [n] exclusive.
-- 힙 술어 [hrecord kvs p]는 레코드의 모든 필드와 헤더를 함께 기술한다. 필드 셀은 [hfields kvs p]로,
-- 헤더는 [hheader n p]로 나타낸다. 여기서 [n]은 리스트 [kvs]의 키가 모두 [0] 이상 [n] 미만이 되게
-- 하는 값이어야 한다.
-- 
--     A permissive definition of [hrecord kvs p] would allow the fields from the
--     list [kvs] to be permuted arbitrarily. However, to avoid complications
--     related to permutations, we make in this course the simplifying assumptions
--     that fields are always listed in the order of their offsets.
-- [hrecord kvs p]를 더 유연하게 정의하면 리스트 [kvs] 안의 필드를 임의로 재배열할 수 있다. 이
-- 강의에서는 순열로 인해 증명이 복잡해지는 것을 피하려고 필드를 언제나 오프셋 순서대로 나열한다고
-- 가정한다.
-- 
--     The auxiliary predicate [maps_all_fields z kvs] asserts that the keys from
--     the association list [kvs] correspond exactly to the sequence made of the
--     first [n] natural numbers, that is, [0; 1; ...; n-1]. *)
-- 보조 술어 [maps_all_fields z kvs]는 연관 리스트 [kvs]의 키들이 처음 [n]개의 자연수를 순서대로
-- 나열한 수열, 즉 [0; 1; ...; n-1]과 정확히 일치한다는 뜻이다.
-- 
-- Definition maps_all_fields (n:nat) (kvs:hrecord_fields) : Prop :=
--   LibList.map fst kvs = nat_seq 0 n.

def maps_all_fields (n : Nat) (kvs : Fields) := kvs.map Prod.fst = List.range n

-- 
-- (** The predicate [hrecord kvs p] exploits [maps_all_fields n kvs] to relate the
--     value [n] stored in the header with the association list [kvs] that
--     describes the contents of the fields. *)
-- [hrecord kvs p]는 [maps_all_fields n kvs]를 이용해 헤더에 저장된 값 [n]과 필드의 내용을 기술하는
-- 연관 리스트 [kvs]를 연결한다.
-- 
-- Definition hrecord (kvs:hrecord_fields) (p:loc) : hprop :=
--   \exists n, hheader n p \* hfields kvs p \* \[maps_all_fields n kvs].

def hrecord (kvs : Fields) (p : Nat) : HProp Val := hexists fun n : Nat =>
  hstar (hheader n p) (hstar (hfields kvs p) (hpure (maps_all_fields n kvs)))

-- 
-- (** We introduce the notation [p ~~~> kvs] for [hrecord kvs p], allowing to
--     write, e.g., [p ~~~>`{ head := x; tail := q }]. *)
-- [hrecord kvs p]를 [p ~~~> kvs]로 쓰는 표기를 도입한다. 예를 들어
-- [p ~~~>`{ head := x; tail := q }]처럼 쓸 수 있다.
-- 
-- Notation "p '~~~>' kvs" := (hrecord kvs p)
--   (at level 32).
-- 
-- (** The following lemma may be used to convert a concrete [hrecord] predicate
--     into a [hheader] and a conjunction of [hfield] predicates. In the statement
--     below, [LibListExec.length] is a variant of [LibList.length] that computes
--     in Rocq using [simpl] or [reflexivity]. *)
-- 다음 보조정리로 구체적인 [hrecord] 술어를 [hheader] 하나와 여러 [hfield] 술어의 분리 논리곱으로
-- 바꿀 수 있다. 아래 명제의 [LibListExec.length]는 [LibList.length]의 변형으로, Rocq에서 [simpl]이나
-- [reflexivity]를 써서 계산할 수 있다.
-- 
-- Lemma hrecord_elim : forall p kvs,
--   hrecord kvs p ==> hheader (LibListExec.length kvs) p \* hfields kvs p.
-- Proof using.
--   intros. unfold hrecord. xpull. intros z Hz. xsimpl. xsimpl.
--   rewrite LibListExec.length_eq. applys himpl_of_eq. fequal. gen Hz.
--   unfold maps_all_fields. generalize 0%nat. gen z.
--   induction kvs; intros; destruct z as [|z']; rew_listx in *; tryfalse.
--   { math. } { inverts Hz. forwards*: IHkvs H1. math. }
-- Qed.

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

-- 
-- (** For example, let us show how to convert from
--     [p ~~~> `{ head := x ; tail := q }] to the conjunction of [hheader 2 p] and
--     [p`.head ~~> x] and [p`.tail ~~> q]. *)
-- 예를 들어 [p ~~~> `{ head := x ; tail := q }]를 [hheader 2 p], [p`.head ~~> x], [p`.tail ~~> q]의
-- 분리 논리곱으로 바꾸어 보자.
-- 
-- Definition head : field := 0%nat.
-- Definition tail : field := 1%nat.

def head : Field := 0

def tail : Field := 1

-- 
-- Lemma demo_hrecord_intro_elim : forall p x q,
--       p ~~~> `{ head := x ; tail := q } ==> \[].
-- Proof using. intros. xchange hrecord_elim; simpl. Abort.
-- 
-- (* ================================================================= *)
-- (** ** Reasoning about Reads from Record Fields *)
-- ** 레코드 필드 읽기에 대한 추론
-- 
-- Declare Scope trm_scope_ext.
-- 
-- (** The read operation is described by an expression of the form
--     [val_get_field k p], where [k] denotes a field name and [p] denotes the
--     location of a record.
-- 읽기 연산은 [val_get_field k p] 꼴의 식으로 나타낸다. 여기서 [k]는 필드 이름이고 [p]는 레코드의
-- 위치다.
-- 
--     Observe that [k] is _not_ a program value of type [val], but rather a name
--     for a natural number.
-- 여기서 [k]는 타입 [val]인 프로그램 값이 _아니라_, 자연수를 가리키는 이름이다.
-- 
--     The expression [val_get_field] has type [field -> val], and for a given
--     field [k] the expression [val_get_field k] is a value, which may be applied
--     in the program syntax to a pointer [p]. *)
-- [val_get_field]의 타입은 [field -> val]이다. 필드 [k]를 정하면 [val_get_field k]가 하나의 값이
-- 되고, 프로그램 안에서 이 값을 포인터 [p]에 적용할 수 있다.
-- 
-- Parameter val_get_field : field -> val.

def val_get_field (k : Field) : Val := .fn "p" <|
  .letE "p1" (binary .ptrAdd (.var "p") (.val (.int 1))) <|
  .letE "q" (binary .ptrAdd (.var "p1") (.val (.int k))) <|
  unary .get (.var "q")

-- 
-- (** The read operation [val_get_field k p] is written [p`.k]. *)
-- 읽기 연산 [val_get_field k p]는 [p`.k]로 쓴다.
-- 
-- Notation "t1 '`.' k" :=
--   (val_get_field k t1)
--   (in custom trm at level 56, k at level 0, format "t1 '`.' k" )
--   : trm_scope_ext.
-- 
-- (** The operation [val_get_field k p] can be specified at three levels.
-- [val_get_field k p]는 세 가지 수준에서 명세할 수 있다.
-- 
--     First, its small-footprint specification operates at the level of a single
--     field, described by [p`.k ~~> v]. The specification is very similar to that
--     of [val_get]. The return value is exactly [v]. *)
-- 첫 번째 명세는 [p`.k ~~> v]로 나타낸 단일 필드만 다루므로 필요한 메모리 영역이 작다. [val_get]의
-- 명세와 매우 비슷하며 반환값은 정확히 [v]다.
-- 
-- Parameter triple_get_field : forall p k v,
--   triple (val_get_field k p)
--     (p`.k ~~> v)
--     (fun r => \[r = v] \* (p`.k ~~> v)).
-- 
-- (** Second, the read operation [val_get_field] can be specified with respect to
--     a list of fields, described in the form [hfields kvs p]. To that end, we
--     introduce a function called [hfields_lookup] for extracting the value [v]
--     associated with a field [k] in a list of record fields [kvs]. Note that the
--     operation [hfields_lookup k kvs] returns an [option val], because we cannot
--     presume that the field [k] occurs in [kvs]. *)
-- 둘째, [hfields kvs p] 형태로 기술한 필드 리스트를 기준으로 읽기 연산 [val_get_field]를 명세할 수
-- 있다. 이를 위해 레코드의 필드 리스트 [kvs]에서 필드 [k]에 대응하는 값 [v]를 찾는 함수
-- [hfields_lookup]을 도입한다. [k]가 [kvs]에 들어 있다고 단정할 수 없으므로 [hfields_lookup k kvs]의
-- 반환 타입은 [option val]이다.
-- 
-- Fixpoint hfields_lookup (k:field) (kvs:hrecord_fields) : option val :=
--   match kvs with
--   | nil => None
--   | (ki,vi)::kvs' => if Nat.eq_dec k ki
--                        then Some vi
--                        else hfields_lookup k kvs'
--   end.

def hfields_lookup (k : Field) : Fields → Option Val
  | [] => none
  | (j, v) :: kvs => if k = j then some v else hfields_lookup k kvs

-- 
-- (** Under the assumption that [hfields_lookup k kvs] returns [Some v], the read
--     operation [val_get_field k p] is specified to return [v]. *)
-- [hfields_lookup k kvs]가 [Some v]를 반환한다는 전제 아래, 읽기 연산 [val_get_field k p]는 [v]를
-- 반환한다고 명세한다.
-- 
-- Parameter triple_get_field_hfields : forall kvs p k v,
--   hfields_lookup k kvs = Some v ->
--   triple (val_get_field k p)
--     (hfields kvs p)
--     (fun r => \[r = v] \* hfields kvs p).
-- 
-- (** Third, the read operation [val_get_field] can be specified with respect to
--     the predicate [hrecord kvs p], describing the full record, including its
--     header. The corresponding specification shown below follows a similar
--     pattern as the specification of [hfield]. *)
-- 셋째, 헤더를 포함한 레코드 전체를 기술하는 술어 [hrecord kvs p]를 기준으로 [val_get_field]를
-- 명세할 수 있다. 아래 명세는 [hfield]에 대한 명세와 비슷한 구조를 따른다.
-- 
-- Parameter triple_get_field_hrecord : forall kvs p k v,
--   hfields_lookup k kvs = Some v ->
--   triple (val_get_field k p)
--     (hrecord kvs p)
--     (fun r => \[r = v] \* hrecord kvs p).
-- 
-- (* ================================================================= *)
-- (** ** Reasoning about Writes To Record Fields *)
-- ** 레코드 필드 쓰기에 대한 추론
-- 
-- (** The write operation is described by an expression of the form
--     [val_set_field k p v], where [k] denotes a field name, and where [p] denotes
--     the location of a record, and where [v] is the new value for the field. *)
-- 쓰기 연산은 [val_set_field k p v] 꼴의 식으로 나타낸다. [k]는 필드 이름, [p]는 레코드의 위치,
-- [v]는 필드에 새로 쓸 값이다.
-- 
-- Parameter val_set_field : field -> val.

def val_set_field (k : Field) : Val := .fn "p" <| .fn "v" <|
  .letE "p1" (binary .ptrAdd (.var "p") (.val (.int 1))) <|
  .letE "q" (binary .ptrAdd (.var "p1") (.val (.int k))) <|
  binary .set (.var "q") (.var "v")

-- 
-- (** The operation [val_set_field k p v] is abbreviated [Set p`.k ':= v]. *)
-- [val_set_field k p v]는 [Set p`.k ':= v]로 줄여 쓴다.
-- 
-- Notation "t1 '`.' k ':=' t2" :=
--   (val_set_field k t1 t2)
--   (in custom trm at level 56, k at level 0, format "t1 '`.' k  ':=' t2")
--   : trm_scope_ext.
-- 
-- (** As for the read operation, the write operation can be specified at three
--     levels. First, it may be specified at the level of an individual field. *)
-- 읽기와 마찬가지로 쓰기도 세 가지 수준에서 명세할 수 있다. 먼저 필드 하나를 기준으로 명세한다.
-- 
-- Parameter triple_set_field : forall v p k v',
--   triple (val_set_field k p v)
--     (p`.k ~~> v')
--     (fun _ => p`.k ~~> v).
-- 
-- (** Alternatively, it may be specified in terms of [hfields] or [hrecord], using
--     an auxiliary function called [hrecord_update]. This function computes an
--     updated list of fields to reflect the action of a write operation.
-- 또는 [hrecord_update]라는 보조 함수를 사용해 [hfields]나 [hrecord]를 기준으로 명세할 수 있다. 이
-- 함수는 쓰기 연산의 결과를 반영한 새 필드 리스트를 계산한다.
-- 
--     Concretely, [hrecord_update k w kvs] replaces the contents of the field
--     named [k] with the value [w]. It returns a description [kvs'] of the record
--     fields, provided the update operation succeeded, i.e., provided that the
--     field [k] on which the update is to be performed actually occurs in the list
--     [kvs]. *)
-- 구체적으로 [hrecord_update k w kvs]는 이름이 [k]인 필드의 내용을 값 [w]로 바꾼다. 갱신할 필드
-- [k]가 리스트 [kvs]에 실제로 있어서 갱신에 성공하면, 바뀐 레코드 필드들을 나타내는 [kvs']를
-- 반환한다.
-- 
-- Fixpoint hfields_update (k:field) (v:val) (kvs:hrecord_fields)
--                         : option hrecord_fields :=
--   match kvs with
--   | nil => None
--   | (ki,vi)::kvs' => if Nat.eq_dec k ki
--                        then Some ((k,v)::kvs')
--                        else match hfields_update k v kvs' with
--                             | None => None
--                             | Some LR => Some ((ki,vi)::LR)
--                             end
--   end.

def hfields_update (k : Field) (x : Val) : Fields → Option Fields
  | [] => none
  | (j, v) :: kvs =>
    if k = j then some ((k, x) :: kvs) else
      (hfields_update k x kvs).map ((j, v) :: ·)

-- 
-- (** The specification in terms of [hfields] is as follows. *)
-- [hfields]를 사용한 명세는 다음과 같다.
-- 
-- Parameter triple_set_field_hfields : forall kvs kvs' k p v,
--   hfields_update k v kvs = Some kvs' ->
--   triple (val_set_field k p v)
--     (hfields kvs p)
--     (fun _ => hfields kvs' p).
-- 
-- (** The specification in terms of [hrecord] follows a similar pattern. *)
-- [hrecord]를 사용한 명세도 비슷한 구조를 따른다.
-- 
-- Parameter triple_set_field_hrecord : forall kvs kvs' k p v,
--   hfields_update k v kvs = Some kvs' ->
--   triple (val_set_field k p v)
--     (hrecord kvs p)
--     (fun _ => hrecord kvs' p).
-- 
-- (* ================================================================= *)
-- (** ** Reasoning about Record Allocation with Initializers *)
-- ** 필드 초기값을 지정하는 레코드 할당
-- 
-- (** In ML, records may only be allocated by providing values to initialize every
--     field. This allocation operation can be defined in an arity-generic way.
--     However, to avoid technicalities, we here present only its specialization
--     for arity 2. For example, the notation [`{ head := x; tail := q }] stands
--     for the term [(val_new_hrecord_2 head tail) x q].
-- ML에서 레코드를 할당하려면 모든 필드의 초기값을 제공해야 한다. 필드 수에 관계없이 동작하는 할당
-- 연산을 정의할 수도 있지만, 여기서는 기술적인 세부 사항을 줄이기 위해 필드가 두 개인 경우만
-- 다룬다. 예를 들어 [`{ head := x; tail := q }]는 항 [(val_new_hrecord_2 head tail) x q]를
-- 나타낸다.
-- 
--     Here, [val_new_hrecord_2] is a Rocq function that expects two names as
--     arguments and produces a value. For example, the expression
--     [val_new_hrecord_2 head tail] is a value that may be applied to two
--     arguments in the program syntax. *)
-- [val_new_hrecord_2]는 이름 두 개를 인자로 받아 값을 만드는 Rocq 함수다. 예를 들어
-- [val_new_hrecord_2 head tail]은 프로그램 문법 안에서 두 인자에 적용할 수 있는 값이다.
-- 
-- Parameter val_new_hrecord_2 : field -> field -> val.

def val_alloc_hrecord (ks : List Field) : Val := .fn "u" <|
  .letE "m" (binary .add (.val (.int ks.length)) (.val (.int 1))) <|
  .letE "p" (unary .allocBlock (.var "m")) <|
  .seq (binary .set (.var "p") (.val (.int ks.length))) (.var "p")

def val_new_hrecord_2 (k₁ k₂ : Field) : Val := .fn "x1" <| .fn "x2" <|
  .letE "p" (.app (.val (val_alloc_hrecord [k₁, k₂])) (.val .unit)) <|
  .seq (callArgs (.val (val_set_field k₁)) [.var "p", .var "x1"]) <|
  .seq (callArgs (.val (val_set_field k₂)) [.var "p", .var "x2"]) (.var "p")

-- 
-- Notation "`{ k1 := v1 ; k2 := v2 }" :=
--   (val_new_hrecord_2 k1 k2 v1 v2)
--   (in custom trm at level 65,
--    k1, k2 at level 0,
--    v1, v2 at level 65).
-- 
-- (** The record allocation operation [`{ k1 := v1 ; k2 := v2 }] is specified as
--     follows. The premises [k1 = 0] and [k2 = 1] enforce the field names to be
--     provided in increasing order, starting from zero. The postcondition
--     describes a record at address [p] using the predicate
--     [p ~~~> `{ k1 := v1 ; k2 := v2 }], i.e.,
--     [hrecord ((k1,v1)::(k2,v2)::nil) p]. *)
-- 레코드 할당 연산 [`{ k1 := v1 ; k2 := v2 }]를 다음과 같이 명세한다. 전제 [k1 = 0]과 [k2 = 1]은
-- 0부터 오름차순으로 필드 이름을 주도록 한다. 사후조건은 주소 [p]에 있는 레코드를 술어
-- [p ~~~> `{ k1 := v1 ; k2 := v2 }], 즉 [hrecord ((k1,v1)::(k2,v2)::nil) p]로 기술한다.
-- 
-- Parameter triple_new_hrecord_2 : forall (k1 k2:field) (v1 v2:val),
--   k1 = 0%nat ->
--   k2 = 1%nat ->
--   triple <{ `{ k1 := v1; k2 := v2 } }>
--     \[]
--     (funloc p => p ~~~> `{ k1 := v1 ; k2 := v2 }).
-- 
-- (** For example, the operation [mcons x q] allocates a list cell with head value
--     [x] and tail pointer [q]. *)
-- 예를 들어 [mcons x q]는 head 값이 [x]이고 tail 포인터가 [q]인 리스트 셀을 할당한다.
-- 
-- Definition mcons : val :=
--   val_new_hrecord_2 head tail.

def mcons := val_new_hrecord_2 head tail

-- 
-- Lemma triple_mcons : forall (x q:val),
--   triple (mcons x q)
--     \[]
--     (funloc p => p ~~~> `{ head := x ; tail := q }).
-- Proof using. intros. applys* triple_new_hrecord_2. Qed.
-- 
-- (** This completes the presentation of the formalization of the mechanisms for
--     reasoning about records. These mechanisms were illustrated throughout the
--     chapter [Repr]. *)
-- 이로써 레코드에 대해 추론하는 방법의 형식화를 살펴보았다. [Repr] 장 곳곳에서 이 방법을 적용한
-- 예를 볼 수 있다.
-- 
-- (* ################################################################# *)
-- (** * Optional Material *)
-- * 선택 학습
-- 
-- Module Realization.
-- Import ProgramSyntax.
-- Open Scope trm_scope_ext.
-- 
-- (** In this section, we explain how [val_get_field], [val_set_field], and
--     [val_new_hrecord_2] can be realized in terms of block allocation and pointer
--     arithmetic, following the same approach as in the previous chapter on
--     arrays. In particular, we use a similar proof set up. *)
-- 이 절에서는 앞의 배열 장과 같은 방식으로 블록 할당과 포인터 산술을 이용해 [val_get_field],
-- [val_set_field], [val_new_hrecord_2]를 구현한다. 특히 증명을 준비하는 과정도 비슷하다.
-- 
-- Global Transparent hfield.
-- 
-- #[local] Hint Extern 1 (_ >= _) => math : triple.
-- 
-- Ltac is_additional_arith_type T ::=
--   match T with
--   | loc => constr:(true)
--   | field => constr:(true)
--   end.
-- 
-- (* ================================================================= *)
-- (** ** Implementation of Record Accesses using Pointer Arithmetic *)
-- ** 포인터 산술을 이용한 레코드 접근 구현
-- 
-- (** The get operation on a field, written [p`.k], is encoded as
--     [val_get (p+1+k)]. In the definition shown below, the braces around
--     [nat_to_Z k] are used to embed the Rocq natural number [k] into the code, in
--     the form of an integer represented in the grammar of terms using the
--     implicit coercion [val_int]. *)
-- [p`.k]로 쓰는 필드 읽기 연산은 [val_get (p+1+k)]로 표현한다. 아래 정의에서 [nat_to_Z k] 주위의
-- 중괄호는 Rocq의 자연수 [k]를 프로그램 코드 안에 정수로 삽입한다. 항 문법에서 이 정수를 표현할 때
-- [val_int]로의 암시적 변환이 적용된다.
-- 
-- Definition val_get_field (k:field) : val :=
--   <{ fun 'p =>
--        let 'p1 = val_ptr_add 'p 1 in
--        let 'q = val_ptr_add 'p1 {nat_to_Z k} in
--        val_get 'q }>.
-- 
-- Notation "t1 '`.' f" :=
--   (val_get_field f t1)
--   (in custom trm at level 56, f at level 0, format "t1 '`.' f" ).
-- 
-- #[export]Hint Resolve triple_ptr_add_nonneg : triple.
-- 
-- Lemma triple_get_field : forall p k v,
--   triple ((val_get_field k) p)
--     (p`.k ~~> v)
--     (fun r => \[r = v] \* (p`.k ~~> v)).
-- Proof using.
--   unfold hfield. xwp. xapp. xapp. unfolds field.
--   math_rewrite (p + abs 1 + abs k = p+1+k)%nat. xapp. xsimpl*.
-- Qed.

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

-- 
-- (** The set operation on a field, written [Set p`.k := v], is encoded as
--     [val_set (p+1+k) v]. *)
-- [Set p`.k := v]로 쓰는 필드 쓰기 연산은 [val_set (p+1+k) v]로 표현한다.
-- 
-- Definition val_set_field (k:field) : val :=
--   <{ fun 'p 'v =>
--        let 'p1 = val_ptr_add 'p 1 in
--        let 'q = val_ptr_add 'p1 {nat_to_Z k} in
--        val_set 'q 'v }>.
-- 
-- Lemma triple_set_field : forall v1 p k v2,
--   triple ((val_set_field k) p v2)
--     (p`.k ~~> v1)
--     (fun _ => p`.k ~~> v2).
-- Proof using.
--   unfold hfield. intros. xwp. xapp. xapp.
--   math_rewrite (p + abs 1 + abs k = p+1+k)%nat. xapp. xsimpl.
-- Qed.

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

-- 
-- Notation "t1 '`.' f ':=' t2" :=
--   (val_set_field f t1 t2)
--   (in custom trm at level 56, f at level 0, format "t1 '`.' f  ':='  t2").
-- 
-- (* ================================================================= *)
-- (** ** Specification of Record Accesses w.r.t. [hfields] *)
-- ** [hfields]를 기준으로 한 레코드 접근 명세
-- 
-- (** The specifications [triple_get_field] and [triple_set_field] proved in the
--     previous section correspond to small-footprint specifications, with
--     preconditions mentioning a single field. Corollaries to these specifications
--     can be established with preconditions mentioning a list of fields, with
--     preconditions expressed using [hfields]. *)
-- 앞 절에서 증명한 [triple_get_field]와 [triple_set_field]는 사전조건에 필드 하나만 등장하는
-- 명세다. 이 명세들에서 사전조건에 필드 리스트 전체가 등장하는 따름정리를 유도할 수 있다. 이때
-- 사전조건을 [hfields]로 표현한다.
-- 
-- Lemma triple_get_field_hfields : forall kvs p k v,
--   hfields_lookup k kvs = Some v ->
--   triple (val_get_field k p)
--     (hfields kvs p)
--     (fun r => \[r = v] \* hfields kvs p).
-- Proof using.
--   intros L. induction L as [| [ki vi] L']; simpl; introv E.
--   { inverts E. }
--   { case_if.
--     { inverts E. subst ki. applys triple_conseq_frame.
--       { applys triple_get_field. } { xsimpl. } { xsimpl*. } }
--     { applys triple_conseq_frame.
--       { applys IHL' E. }
--       { xsimpl. }
--       { xsimpl*. } } }
-- Qed.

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

-- 
-- Lemma triple_set_field_hfields : forall kvs kvs' k p v,
--   hfields_update k v kvs = Some kvs' ->
--   triple (val_set_field k p v)
--     (hfields kvs p)
--     (fun _ => hfields kvs' p).
-- Proof using.
--   intros kvs. induction kvs as [| [ki vi] kvs']; simpl; introv E.
--   { inverts E. }
--   { case_if.
--     { inverts E. subst ki. applys triple_conseq_frame.
--       { applys triple_set_field. } { xsimpl. } { xsimpl*. } }
--     { cases (hfields_update k v kvs') as C2; tryfalse. inverts E.
--       applys triple_conseq_frame. { applys IHkvs' C2. }
--       { xsimpl. } { simpl. xsimpl*. } } }
-- Qed.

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

-- 
-- (* ================================================================= *)
-- (** ** Specification of Record Accesses w.r.t. [hrecord] *)
-- ** [hrecord]를 기준으로 한 레코드 접근 명세
-- 
-- (** This section further refines the specification for [val_get_field] and
--     [val_set_field], into specification expressed using [hrecord]. For
--     [val_get_field], the proof is straightforward. *)
-- 이 절에서는 [val_get_field]와 [val_set_field]의 명세를 한 단계 더 발전시켜 [hrecord]로 표현한다.
-- [val_get_field]의 증명은 간단하다.
-- 
-- Lemma triple_get_field_hrecord : forall kvs p k v,
--   hfields_lookup k kvs = Some v ->
--   triple (val_get_field k p)
--     (hrecord kvs p)
--     (fun r => \[r = v] \* hrecord kvs p).
-- Proof using.
--   introv M. unfold hrecord. xtriple. xpull. intros z Hz.
--   xapp (>> triple_get_field_hfields M). xsimpl*.
-- Qed.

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

-- 
-- (** For [val_set_field], however, we need an auxiliary lemma about
--     [hfields_update], showing that the update operation preserves the names of
--     the fields. This lemma is established in two steps. *)
-- [val_set_field]의 경우에는 [hfields_update]로 값을 바꾸어도 필드 이름이 보존된다는 보조정리가
-- 필요하다. 이를 두 단계에 걸쳐 증명한다.
-- 
-- Lemma hfields_update_preserves_fields : forall kvs kvs' k v,
--   hfields_update k v kvs = Some kvs' ->
--   LibList.map fst kvs' = LibList.map fst kvs.
-- Proof using.
--   intros kvs. induction kvs as [|[ki vi] kvs1]; simpl; introv E.
--   { introv _ H. inverts H. }
--   { case_if.
--     { inverts E. rew_listx*. subst. fequals. }
--     { cases (hfields_update k v kvs1).
--       { inverts E. rew_listx. fequals*. }
--       { inverts E. } } }
-- Qed.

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

-- 
-- Lemma hfields_update_preserves_maps_all_fields : forall kvs kvs' z k v,
--   hfields_update k v kvs = Some kvs' ->
--   maps_all_fields z kvs = maps_all_fields z kvs'.
-- Proof using.
--   introv M. unfold maps_all_fields. extens.
--   rewrites* (>> hfields_update_preserves_fields M).
-- Qed.

theorem hfields_update_preserves_maps_all_fields (fs fs' : Fields) (n : Nat) (k : Field) (v : Val)
    (ok : hfields_update k v fs = some fs') : maps_all_fields n fs = maps_all_fields n fs' := by
  simp only [maps_all_fields, hfields_update_preserves_fields fs fs' k v ok]

-- 
-- (** We are then ready to derive the specification for [val_set_field]. *)
-- 이제 [val_set_field]의 명세를 유도할 수 있다.
-- 
-- Lemma triple_set_field_hrecord : forall kvs kvs' k p v,
--   hfields_update k v kvs = Some kvs' ->
--   triple (val_set_field k p v)
--     (hrecord kvs p)
--     (fun _ => hrecord kvs' p).
-- Proof using.
--   introv M. unfold hrecord. xtriple. xpull. intros z Hz.
--   xapp (>> triple_set_field_hfields M). xsimpl.
--   rewrites* <- (>> hfields_update_preserves_maps_all_fields z M).
-- Qed.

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

-- 
-- (* ================================================================= *)
-- (** ** Implementation of Record Allocation without Initialization *)
-- ** 초기화하지 않고 레코드를 할당하는 연산의 구현
-- 
-- (** Recall that a record with [n] fields is represented as a memory block of
--     size [n+1]. The first memory cell in the block corresponds to the header,
--     and stores the number of fields, that is, the value [n]. The [n] other cells
--     store the value associated with each of the fields.
-- 필드가 [n]개인 레코드는 크기가 [n+1]인 메모리 블록으로 나타낸다는 점을 떠올려 보자. 블록의 첫
-- 셀이 헤더에 해당하며 필드 수인 [n]을 저장한다. 나머지 [n]개 셀은 각 필드의 값을 저장한다.
-- 
--     The operation that allocates and initializes a fresh record with specific
--     values can be implemented in two stages. The first function, named
--     [val_alloc_hrecord], takes a list of [n] field names, and allocates a record
--     with [n] fields, with contents specified as "uninitialized". The second
--     function, named [val_new_hrecord], takes [n] field names and [n] values. It
--     invokes the first function to allocate the record, then performs one write
--     per field to store the provided values into the corresponding memory cells.
-- 새 레코드를 할당하고 지정한 값들로 초기화하는 연산은 두 단계로 구현할 수 있다. 첫 번째 함수
-- [val_alloc_hrecord]는 필드 이름 [n]개의 리스트를 받아 필드 [n]개짜리 레코드를 할당한다. 이때 각
-- 필드의 내용은 ‘초기화되지 않음’으로 명세한다. 두 번째 함수 [val_new_hrecord]는 필드 이름 [n]개와
-- 값 [n]개를 받는다. 먼저 첫 번째 함수를 호출해 레코드를 할당한 다음, 필드마다 한 번씩 쓰기 연산을
-- 수행해 해당 메모리 셀에 주어진 값을 저장한다.
-- 
--     The present section focuses on the first part, namely the allocation without
--     initialization. The Rocq value [val_alloc_hrecord ks] depends on a list of
--     field names. This value corresponds to a function that, when applied to a
--     unit argument, allocates a record with [length ks] fields. The operation
--     [(val_alloc_hrecord ks) ()] is only specified when [ks] corresponds to a
--     list of names whose unfolding is of the form [0 :: 1 :: 2 :: ... (n-1)].
-- 이 절에서는 첫 단계인 초기화 없는 할당을 다룬다. Rocq 값 [val_alloc_hrecord ks]는 필드 이름
-- 리스트에 따라 정해진다. 이 값은 유닛 인자에 적용하면 [length ks]개의 필드를 가진 레코드를
-- 할당하는 함수에 해당한다. [(val_alloc_hrecord ks) ()]의 명세는 [ks]의 이름들을 펼치면
-- [0 :: 1 :: 2 :: ... (n-1)] 꼴이 되는 경우에만 주어진다.
-- 
--     The implementation of this operation allocates a block of size [n+1] at a
--     fresh location [p], then sets the header cell to the value [n], then returns
--     the address [p]. In the statement below, the expression
--     [{LibListExec.length ks}] in braces computes in Rocq the expression
--     [length ks], and inserts the result in the code as a constant integer --
--     that is, as a value of the form [val_int (LibListExec.length ks)]. *)
-- 이 연산은 새 위치 [p]에 크기가 [n+1]인 블록을 할당한 뒤 헤더 셀에 값 [n]을 쓰고 주소 [p]를
-- 반환한다. 아래 명제에서 중괄호로 감싼 [{LibListExec.length ks}]는 Rocq에서 [length ks]를 계산한
-- 뒤 그 결과를 코드에 정수 상수로 삽입한다. 즉, [val_int (LibListExec.length ks)] 꼴의 값이 코드에
-- 들어간다.
-- 
-- Definition val_alloc_hrecord (ks:list field) : val :=
--   <{ fun 'v =>
--        let 'm = {LibListExec.length ks} + 1 in
--        let 'p = val_alloc 'm in
--        val_set 'p {LibListExec.length ks};
--        'p }>.
-- 
-- (** A key auxiliary result asserts that, if [kvs] is a list of key-value pairs
--     such that the keys correspond to consecutive field names, then a list of
--     fields described as [hfields kvs p] corresponds to a range of consecutive
--     cells as described by [hrange (List.map snd kvs) (p+1)], for the definition
--     of [hrange] given in [Arrays]. *)
-- 핵심 보조정리는 다음과 같다. 키-값 쌍의 리스트 [kvs]에서 키가 연속된 필드 이름이라면,
-- [hfields kvs p]로 나타낸 필드 리스트는 [hrange (List.map snd kvs) (p+1)]로 나타낸 연속 셀 구간과
-- 일치한다. 여기서 [hrange]의 정의는 [Arrays] 장에서 가져온다.
-- 
-- Lemma hfields_eq_hrange : forall z L p kvs,
--   maps_all_fields z kvs ->
--   z = length L ->
--   L = LibList.map snd kvs ->
--   hfields kvs p = hrange L (p+1)%nat.
-- Proof using.
--   asserts Ind: (forall L p kvs o,
--     LibList.map fst kvs = nat_seq o (length L) ->
--     L = LibList.map snd kvs ->
--     hfields kvs p = hrange L (p+1+o)%nat).
--   { intros L. induction L as [|v L']; introv M E; rew_listx in *;
--     destruct kvs as [|[k v'] kvs']; tryfalse; rew_listx in *.
--     { auto. }
--     { simpls. inverts M as M'. inverts E as E'. rew_listx in *.
--       unfold hfield. fequals. math_rewrite (p+1+o+1=p+1+(o+1))%nat.
--       applys* IHL'. math_rewrite* (o+1=S o)%nat. } }
--   introv M HL E. subst z. rewrites (>> Ind M E). fequals. unfold loc. math.
-- Qed.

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
-- 
-- (** The specification of [val_alloc_hrecord ks] involves an empty precondition
--     and a postcondition of the form [hrecord kvs p], where the list [kvs] maps
--     the fields names from [ks] to the value [val_uninit]. The premise
--     [ks = nat_seq 0 (length ks)] checks that the list [ks] contains consecutive
--     offsets starting from zero.
-- [val_alloc_hrecord ks]의 사전조건은 빈 힙이고, 사후조건은 [hrecord kvs p] 꼴이다. 여기서 리스트
-- [kvs]는 [ks]의 각 필드 이름을 값 [val_uninit]에 대응시킨다. 전제 [ks = nat_seq 0 (length ks)]는
-- 리스트 [ks]에 0부터 시작하는 연속된 오프셋이 담겼는지 확인한다.
-- 
--     Recall that [LibListExec.length] is a variant of [LibList.length] that
--     computes in Rocq (using [simpl] or [reflexivity]). Likewise [LibListExec.map]
--     is a computable version of [LibList.map]. *)
-- [LibListExec.length]는 Rocq에서 [simpl]이나 [reflexivity]로 계산할 수 있는 [LibList.length]의
-- 변형이다. 마찬가지로 [LibListExec.map]은 [LibList.map]의 계산 가능한 버전이다.
-- 
-- Lemma triple_alloc_hrecord : forall ks,
--   ks = nat_seq 0 (LibListExec.length ks) ->
--   triple ((val_alloc_hrecord ks) ())
--     \[]
--     (funloc p => hrecord (LibListExec.map (fun k => (k,val_uninit)) ks) p).
-- Proof using.
--   introv Hks. xwp. xapp. xapp. intros p Hp. unfolds field.
--   rewrite LibListExec.length_eq in *. set (n := length ks) in *.
--   math_rewrite (abs (n + 1) = S n). rew_listx. simpl.
--   xapp. xval. xsimpl*. unfold hrecord. autorewrite with rew_list_exec.
--   asserts R: (maps_all_fields n (LibList.map (fun k => (k, val_uninit)) ks)).
--   { unfolds. rewrite Hks. clears ks p. generalize 0%nat as o.
--     induction n as [|n']; intros; simpl; rew_listx; fequals*. }
--   xsimpl* n. xchange* <- (@hfields_eq_hrange n). { rew_listx*. }
--   { unfold n. clears n p. induction ks as [|ks']; rew_listx; fequals*. }
-- Qed.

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
-- 
-- #[global] Hint Resolve triple_alloc_hrecord : triple.
-- 
-- (** The interest of using the computable counterparts of the function [length]
--     and [map] is that a call to [simpl] will yield exactly the expected result,
--     with lists indexed using field names. For example, the allocation of a list
--     cell is specified as follows. *)
-- [length]와 [map]의 계산 가능한 버전을 쓰면 [simpl] 한 번으로 필드 이름을 인덱스로 쓰는
-- 리스트까지 기대한 형태 그대로 얻는다. 예를 들어 리스트 셀 할당은 다음과 같이 명세할 수 있다.
-- 
-- Lemma triple_alloc_mcons :
--   triple (val_alloc_hrecord (head::tail::nil) ())
--     \[]
--     (funloc p => p ~~~> `{ head := val_uninit ; tail := val_uninit }).
-- Proof using.
--   dup.
--   { (* Detailed proof: *)
-- 각 단계를 풀어 쓴 증명은 다음과 같다.
--     applys triple_alloc_hrecord. simpl. rew_listx. reflexivity. }
--   { (* Short proof: *)
-- 같은 명제의 짧은 증명은 다음과 같다.
--     applys* triple_alloc_hrecord. }
-- Qed.

theorem triple_alloc_mcons :
    triple (.app (.val (val_alloc_hrecord [head, tail])) (.val .unit)) hempty (fun r h =>
      ∃ p, r = .loc p ∧ hrecord [(head, .uninit), (tail, .uninit)] p h) :=
  triple_alloc_hrecord [head, tail] rfl
-- 
-- (* ================================================================= *)
-- (** ** Implementation of Record Allocation with Initialization *)
-- ** 초기화를 포함한 레코드 할당의 구현
-- 
-- (** We now show the implementation of record initialization in the particular
--     case of records with exactly 2 fields. Recall that [val_new_hrecord_2 k1 k2]
--     denotes a Rocq value of type [val], which may be applied in the grammar of
--     terms to two arguments, [x1] and [x2]. The definition below shows an
--     implementation for [val_new_hrecord_2]. In this definition, the expression
--     in braces [val_alloc_hrecord (k1::k2::nil)] refers to a Rocq term, embedded
--     in the syntax of program terms. *)
-- 이번에는 필드가 정확히 두 개인 레코드를 초기화하는 방법을 구현한다. [val_new_hrecord_2 k1 k2]는
-- [val] 타입의 Rocq 값이며, 항 문법에서 두 인자 [x1]과 [x2]에 적용할 수 있다. 아래는
-- [val_new_hrecord_2]의 구현이다. 정의에서 중괄호로 감싼 [val_alloc_hrecord (k1::k2::nil)]는
-- 프로그램 항의 문법 안에 삽입한 Rocq 항을 가리킨다.
-- 
-- Definition val_new_hrecord_2 (k1:field) (k2:field) : val :=
--   <{ fun 'x1 'x2 =>
--        let 'p = {val_alloc_hrecord (k1::k2::nil)} () in
--        'p`.k1 := 'x1;
--        'p`.k2 := 'x2;
--        'p }>.
-- 
-- (** To improve readability, we introduce notation to allow writing, e.g.,
--     [`{ head := x; tail := q }] for the allocation and initialization of a list
--     cell. *)
-- 읽기 쉽게 리스트 셀의 할당과 초기화를 [`{ head := x; tail := q }]와 같이 쓸 수 있는 표기를
-- 도입한다.
-- 
-- Notation "`{ k1 := v1 ; k2 := v2 }" :=
--   (val_new_hrecord_2 k1 k2 v1 v2)
--   (in custom trm at level 65,
--    k1, k2 at level 0,
--    v1, v2 at level 65) : trm_scope_ext.
-- 
-- (** This operation is specified as follows. *)
-- 이 연산의 명세는 다음과 같다.
-- 
-- Lemma triple_new_hrecord_2 : forall k1 k2 v1 v2,
--   k1 = 0%nat ->
--   k2 = 1%nat ->
--   triple <{ `{ k1 := v1; k2 := v2 } }>
--     \[]
--     (funloc p => p ~~~> `{ k1 := v1 ; k2 := v2 }).
-- Proof using.
--   introv -> ->. xwp. xapp triple_alloc_hrecord. { reflexivity. }
--   intros p. simpl.
--   xapp triple_set_field_hrecord. { reflexivity. }
--   xapp triple_set_field_hrecord. { reflexivity. }
--   xval. xsimpl*.
-- Qed.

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

theorem triple_mcons (x q : Val) :
    triple (callArgs (.val mcons) [.val x, .val q]) hempty (fun r h =>
      ∃ p, r = .loc p ∧ hrecord [(head, x), (tail, q)] p h) :=
  triple_new_hrecord_2 head tail x q rfl rfl
-- 
-- End Realization.
-- 
-- (** This completes the verification of the implementation of record operations
--     in terms of block allocation and pointer arithmetic. The generalization of
--     [val_new_hrecord_2] to handle arbitrary arities involves more technical
--     meta-programming, beyond the scope of this course. *)
-- 이로써 블록 할당과 포인터 산술로 구현한 레코드 연산의 검증을 마쳤다. [val_new_hrecord_2]를 임의
-- 개수의 필드에 적용하도록 일반화하려면 더 복잡한 메타프로그래밍이 필요하다. 이는 이 강의의 범위를
-- 벗어난다.
-- 
-- (* ================================================================= *)
-- (** ** Extending [xapp] to Support Record Access Operations *)
-- ** 레코드 접근을 지원하도록 [xapp] 확장하기
-- 
-- (** This section generalizes the tactic [xapp] to enable it to automatically
--     reason about read and write on records specified using [hrecord]. The lemma
--     [xapp_get_field_lemma] reformulates the specification
--     [triple_get_field_hrecord] in weakest-precondition form. Its statement takes
--     the form:
--     [H ==> \exists kvs, (hrecord kvs p) \* (match ... with Some .. => ..)],
--     where the [match] construct reflects the preconditions
--     [hfields_lookup k kvs = Some v]. *)
-- [hrecord]로 명세한 레코드의 읽기와 쓰기를 자동으로 처리하도록 [xapp] 전술을 확장하자.
-- [xapp_get_field_lemma]는 [triple_get_field_hrecord] 명세를 최약 사전조건 형태로 바꾸어 쓴
-- 보조정리다. 명제의 형태는 [H ==> \exists kvs, (hrecord kvs p) \* (match ... with Some .. => ..)]다.
-- 이때 [match] 식은 사전조건 [hfields_lookup k kvs = Some v]를 반영한다.
-- 
-- Lemma xapp_get_field_lemma : forall H k p Q,
--   H ==> \exists kvs, (hrecord kvs p) \*
--      match hfields_lookup k kvs with
--      | None => \[False]
--      | Some v => ((fun r => \[r = v] \* hrecord kvs p) \--* protect Q) end ->
--   H ==> wpgen_app (val_get_field k p) Q.
-- Proof using.
--   introv N. xchange N. intros kvs. cases (hfields_lookup k kvs).
--   { unfold wpgen_app. xsimpl.
--     applys* triple_conseq_frame triple_get_field_hrecord.
--     { xsimpl. }
--     { xpull. intros r ->. xchange (qwand_specialize v).
--       rewrite* hwand_hpure_l. } }
--   { xpull. }
-- Qed.

def wpgen_app (t : Term) (Q : Post) : HProp Val :=
  hexists (fun H : HProp Val => hstar H (hpure (triple t H Q)))

def postWand (P Q : Post) : HProp Val := fun h => ∀ r, wand (P r) (Q r) h

private theorem apply_record_spec {t : Term} {P : HProp Val} {R Q : Post} (spec : triple t P R) :
    SLF.Himpl.himpl (hstar P (postWand R Q)) (wpgen_app t Q) := by
  intro s hs
  refine ⟨hstar P (postWand R Q), ?_⟩
  change hstar (hstar P (postWand R Q)) (hpure (triple t (hstar P (postWand R Q)) Q)) s
  rw [hstar_comm (hstar P (postWand R Q)), hstar_hpure_l]
  refine ⟨triple_conseq (triple_frame _ spec) (SLF.Himpl.himpl_refl _) ?_, hs⟩
  rintro r _ ⟨a, b, ha, hb, hd, rfl⟩
  exact hb r a ha hd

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
-- 
-- (** Likewise, the lemma [xapp_set_field_lemma] reformulates the specification
--     [triple_set_field_hrecord]. The assumption
--     [hfields_update k v kvs = Some ks'] is also captured by a pattern matching.
-- 마찬가지로 [xapp_set_field_lemma]는 [triple_set_field_hrecord] 명세를 다시 쓴 보조정리다.
-- 여기서도 패턴 매칭으로 가정 [hfields_update k v kvs = Some ks']를 나타낸다.
--     *)
-- 
-- Lemma xapp_set_field_lemma : forall H k p v Q,
--   H ==> \exists kvs, (hrecord kvs p) \*
--      match hfields_update k v kvs with
--      | None => \[False]
--      | Some kvs' => ((fun _ => hrecord kvs' p) \--* protect Q) end ->
--   H ==> wpgen_app (val_set_field k p v) Q.
-- Proof using.
--   introv N. xchange N. intros kvs. cases (hfields_update k v kvs).
--   { unfold wpgen_app. xsimpl.
--     applys* triple_conseq_frame triple_set_field_hrecord.
--     { xsimpl. }
--     { xpull. intros r. xchange (qwand_specialize r). } }
--   { xpull. }
-- Qed.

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
-- 
-- (** The hook [xapp_nosubst_for_records], invoked by [xapp], is then implemented
--     by exploiting the two lemmas above, in conjunction with [xsimpl]. *)
-- [xapp]이 호출하는 확장 지점 [xapp_nosubst_for_records]는 위의 두 보조정리와 [xsimpl]을 함께
-- 사용해 구현한다.
-- 
-- Ltac xapp_nosubst_for_records tt ::=
--   first [ applys xapp_set_field_lemma; xsimpl; simpl; xapp_simpl
--         | applys xapp_get_field_lemma; xsimpl; simpl; xapp_simpl ].
-- 
-- (** The above definition is the one used in [LibSepReference]. It was put to
--     practice in the chapters [Basic] and [Repr]. *)
-- [LibSepReference]에서 사용하는 정의가 바로 이것이다. [Basic]과 [Repr] 장에서 실제로 이 정의를
-- 사용했다.
-- 
-- (* 2026-08-24 10:09 *)

end SLF.Records
