-- https://softwarefoundations.cis.upenn.edu/vc-current/Hashfun.html

-- (** * Hashfun: Functional model of hash tables *)
-- * Hashfun: 해시 테이블의 함수형 모델
-- 
-- (** This C program, [hash.c], implements a hash table with
--    external chaining.  See {https://www.cs.princeton.edu/~appel/HashTables.pdf}
--    for an introduction to hash tables.
-- C 프로그램 [hash.c]는 같은 버킷에 속하는 항목을 연결 리스트로 묶는 외부 체이닝 방식으로 해시
-- 테이블을 구현한다. 해시 테이블의 기초는 {https://www.cs.princeton.edu/~appel/HashTables.pdf}에서
-- 살펴볼 수 있다.
-- 
--     /* First, access a few standard-library functions */
-- 먼저 표준 라이브러리 함수 몇 가지를 사용할 수 있도록 선언한다.
--     #include <stddef.h>
--     extern void * malloc (size_t n);
--     extern void exit(int n);
--     extern size_t strlen(const char *str);
--     extern char *strcpy(char *dest, const char *src);
--     extern int strcmp(const char *str1, const char *str2);
-- 
--     /* A function to turn a character-string into an integer */
-- 문자열을 정수로 변환하는 해시 함수다.
--     unsigned int hash (char *s) {
--       unsigned int n=0;
--       unsigned int i=0;
--       int c=s[i];
--       while (c) {
--         n = n*65599u+(unsigned)c;
--         i++;
--         c=s[i];
--       }
--       return n;
--     }
-- 
--     /* Each "bucket" is a linked list of these cells: */
-- 각 버킷은 다음 셀들로 이루어진 연결 리스트다.
--     struct cell {
--       char *key;
--       unsigned int count;
--       struct cell *next;
--     };
-- 
--     /* How many buckets in the hash table */
-- 해시 테이블의 버킷 수다.
--     enum {N = 109};
-- 
--     /* A hash table is an array of buckets */
-- 해시 테이블은 버킷의 배열이다.
--     struct hashtable {
--       struct cell *buckets[N];
--     };
-- 
--     /* first malloc space for a new copy of a string, then copy it. */
-- 문자열 복사본을 담을 공간을 먼저 malloc으로 할당한 뒤 내용을 복사한다.
--     char *copy_string (char *s) {
--       int i,n = strlen(s)+1;
--       char *p = malloc(n);
--       if (!p) exit(1);
--       strcpy(p,s);
--       return p;
--     }
-- 
--     /* create an empty table */
-- 빈 테이블을 만든다.
--     struct hashtable *new_table (void) {
--       int i;
--       struct hashtable *p =
--            (struct hashtable * )malloc(sizeof(struct hashtable));
--       if (!p) exit(1);
--       for (i=0; i<N; i++) p->buckets[i]=NULL;
--       return p;
--     }
-- 
--     /* allocate and initialize a new linked-list cell */
-- 새 연결 리스트 셀을 할당하고 초기화한다.
--     struct cell *new_cell (char *key, int count, struct cell *next) {
--       struct cell *p = (struct cell * )malloc(sizeof(struct cell));
--       if (!p) exit(1);
--       p->key = copy_string(key);
--       p->count = count;
--       p->next = next;
--       return p;
--     }
-- 
--     /* lookup up a string in the hash table, getting its occurrence count */
-- 해시 테이블에서 문자열을 찾아 등장 횟수를 반환한다.
--     unsigned int get (struct hashtable *table, char *s) {
--       unsigned int h = hash(s);
--       unsigned int b = h % N;
--       struct cell *p = table->buckets[b];
--       while (p) {
--         if (strcmp(p->key, s)==0)
--           return p->count;
--         p=p->next;
--       }
--       return 0;
--     }
-- 
--     /* increment to the occurrence count of the string s in bucket *r0 */
-- 버킷 *r0에서 문자열 s의 등장 횟수를 하나 늘린다.
--     void incr_list (struct cell **r0, char *s) {
--       struct cell *p, **r;
--       for(r=r0; ; r=&p->next) {
--         p = *r;
--         if (!p) {
--           *r = new_cell(s,1,NULL);
--           return;
--         }
--         if (strcmp(p->key, s)==0) {
--           p->count++;
--           return;
--         }
--       }
--     }
-- 
--     /* increment to the occurrence count of the string s the whole hash table */
-- 해시 테이블에서 문자열 s의 등장 횟수를 하나 늘린다.
--     void incr (struct hashtable *table, char *s) {
--       unsigned int h = hash(s);
--       unsigned int b = h % N;
--       incr_list (& table->buckets[b], s);
--     }
-- *)
-- 
-- (* ================================================================= *)
-- (** ** A functional model *)
-- ** 함수형 모델
-- 
-- (** Before we prove the C program correct, we write a functional
--  program that models its behavior as closely as possible.
--  The functional program won't be (average) constant time per access,
--  like the C program, because it takes linear time to get the nth
--  element of a list, while the C program can subscript an array in
--  constant time.  But we are not worried about the execution time
--  of the functional program; only that it serve as a model
--  for specifying the C program. *)
-- C 프로그램의 정확성을 증명하기에 앞서, 그 동작을 최대한 충실하게 재현하는 함수형 프로그램을
-- 작성한다. C에서는 배열 원소를 인덱스로 찾는 데 상수 시간이 걸리지만, 이 함수형 프로그램은
-- 리스트에서 n번째 원소를 찾는 데 선형 시간이 걸린다. 따라서 한 번 접근할 때 걸리는 시간도 C
-- 프로그램처럼 평균 상수 시간이 되지는 않는다. 여기서 함수형 프로그램은 C 프로그램의 동작을
-- 명세하기 위한 모델이므로 실행 시간은 중요하지 않다.
-- 
-- Require Import VST.floyd.functional_base.
-- 
-- #[export] Instance EqDec_string: EqDec (list byte) := list_eq_dec Byte.eq_dec.
-- 
-- Fixpoint hashfun_aux (h: Z) (s: list byte) : Z :=
--  match s with
--  | nil => h
--  | c :: s' =>
--       hashfun_aux ((h * 65599 + Byte.signed c) mod Int.modulus) s'
-- end.
-- 
-- Definition hashfun (s: list byte) := hashfun_aux 0 s.
-- 
-- Definition hashtable_contents := list (list (list byte * Z)).
-- 
-- Definition N := 109.
-- Lemma N_eq : N = 109.
-- Proof. reflexivity. Qed.
-- #[export] Hint Rewrite N_eq : rep_lia.
-- Global Opaque N.
-- 
-- Definition empty_table : hashtable_contents :=
--   Zrepeat nil N.
-- 
-- Fixpoint list_get (s: list byte) (al: list (list byte * Z)) : Z :=
--   match al with
--  | (k,i) :: al' => if eq_dec s k then i else list_get s al'
--  | nil => 0
--  end.
-- 
-- Fixpoint list_incr (s: list byte) (al: list (list byte * Z))
--               :  list (list byte * Z) :=
--   match al with
--  | (k,i) :: al' => if eq_dec s k
--                       then (k, i +1)::al'
--                       else (k,i)::list_incr s al'
--  | nil => (s, 1)::nil
--  end.
-- 
-- Definition hashtable_get  (s: list byte) (contents: hashtable_contents) : Z :=
--   list_get s (Znth (hashfun s mod (Zlength contents)) contents).
-- 
-- Definition hashtable_incr (s: list byte) (contents: hashtable_contents)
--                       : hashtable_contents :=
--   let h := hashfun s mod (Zlength contents)
--   in let al := Znth h contents
--   in upd_Znth h contents (list_incr s al).
-- 

namespace VC.Hashfun

abbrev Key := List UInt8
abbrev Bucket := List (Key × Int)
abbrev Contents := List Bucket

def signedByte (b : UInt8) : Int :=
  if b.toNat < 128 then ↑b.toNat else (b.toNat : Int) - 256

def modulus : Int := 2 ^ 32

def hashfun_aux (h : Int) : Key → Int
  | [] => h
  | c :: cs => hashfun_aux ((h * 65599 + signedByte c) % modulus) cs

def hashfun := hashfun_aux 0

def N : Nat := 109
theorem N_eq : N = 109 := rfl
def empty_table : Contents := List.replicate N []

def list_get (s : Key) : Bucket → Int
  | [] => 0
  | (k, i) :: tail => if s = k then i else list_get s tail

def list_incr (s : Key) : Bucket → Bucket
  | [] => [(s, 1)]
  | (k, i) :: tail =>
    if s = k then (k, i + 1) :: tail else (k, i) :: list_incr s tail

def bucketIndex (s : Key) (n : Nat) : Nat := (hashfun s).toNat % n

def hashtable_get (s : Key) (contents : Contents) : Int :=
  list_get s (contents[bucketIndex s contents.length]?.getD [])

def hashtable_incr (s : Key) (contents : Contents) : Contents :=
  let i := bucketIndex s contents.length
  contents.set i (list_incr s (contents[i]?.getD []))

end VC.Hashfun

-- (** **** Exercise: 2 stars, standard (hashfun_inrange) *)
-- **** 연습문제: 별 2개, 표준 (hashfun_inrange)
-- Lemma hashfun_inrange: forall s, 0 <= hashfun s <= Int.max_unsigned.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (hashfun_get_unfold) *)
-- **** 연습문제: 별 1개, 표준 (hashfun_get_unfold)
-- Lemma hashtable_get_unfold:
--  forall sigma (cts: list (list (list byte * Z) * val)),
--  hashtable_get sigma (map fst cts) =
--   list_get sigma (Znth (hashfun sigma mod (Zlength cts)) (map fst cts)).
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (Zlength_hashtable_incr) *)
-- **** 연습문제: 별 2개, 표준 (Zlength_hashtable_incr)
-- Lemma Zlength_hashtable_incr:
--  forall sigma cts,
--       0 < Zlength cts ->
--       Zlength (hashtable_incr sigma cts) = Zlength cts.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- #[export] Hint Rewrite Zlength_hashtable_incr using list_solve : sublist.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (hashfun_snoc) *)
-- **** 연습문제: 별 3개, 표준 (hashfun_snoc)
-- 
-- Lemma Int_repr_eq_mod:
--    forall a,  Int.repr (a mod Int.modulus) = Int.repr a.
-- Proof.
-- Print Int.eqm.  (* This is a hint about how to prove the lemma *)
-- 이 보조정리를 증명할 단서를 여기서 찾을 수 있다.
-- Search Int.eqm. (* This is a hint about how to prove the lemma *)
-- 이 보조정리를 증명할 단서를 여기서 찾을 수 있다.
-- (* FILL IN HERE *) Admitted.
-- 
-- (** Use [Int_repr_eq_mod] in the proof of [hashfun_aux_snoc]. *)
-- [hashfun_aux_snoc]을 증명할 때 [Int_repr_eq_mod]를 사용하라.
-- 
-- Lemma hashfun_aux_snoc:
--   forall sigma h lo i,
--     0 <= lo ->
--     lo <= i < Zlength sigma ->
--   Int.repr (hashfun_aux h (sublist lo (i + 1) sigma)) =
--   Int.repr (hashfun_aux h (sublist lo i sigma) * 65599
--                                   + Byte.signed (Znth i sigma)).
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- 
-- Lemma hashfun_snoc:
--   forall sigma i,
--     0 <= i < Zlength sigma ->
--   Int.repr (hashfun (sublist 0 (i + 1) sigma)) =
--   Int.repr (hashfun (sublist 0 i sigma) * 65599 + Byte.signed (Znth i sigma)).
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Functional model satisfies the high-level specification *)
-- ** 함수형 모델이 상위 수준 명세를 만족함을 보이기
-- 
-- (** The purpose of a hash table is to implement a finite mapping,
--   (a finite function) from keys to values.  We claim that the
--   functional model ([empty_table, hashtable_get, hashtable_incr])
--   correctly implements the appropriate operations on the abstract
--   data type of finite functions.
-- 해시 테이블은 유한한 수의 키를 값에 대응시키는 유한 사상을 구현한다. 함수형 모델의 연산
-- [empty_table, hashtable_get, hashtable_incr]가 유한 함수라는 추상 자료형의 연산을 올바르게
-- 구현한다는 것이 우리가 보이려는 바다.
-- 
--   We formalize that statement by defining a Module Type: *)
-- 이를 엄밀하게 표현하기 위해 다음과 같이 모듈 타입을 정의한다.
-- 

namespace VC.Hashfun

theorem hashfun_inrange (s : Key) : 0 ≤ hashfun s ∧ hashfun s < modulus := by sorry

theorem hashtable_get_unfold (s : Key) (cts : List (Bucket × α)) :
    hashtable_get s (cts.map Prod.fst) =
      list_get s ((cts.map Prod.fst)[bucketIndex s cts.length]?.getD []) := by sorry

theorem Zlength_hashtable_incr (s : Key) (cts : Contents) (_h : 0 < cts.length) :
    (hashtable_incr s cts).length = cts.length := by sorry

theorem Int_repr_eq_mod (a : Int) : a % modulus % modulus = a % modulus := by sorry

theorem hashfun_aux_snoc (s : Key) (h : Int) (lo i : Nat) (_le : lo ≤ i) (hi : i < s.length) :
    hashfun_aux h ((s.drop lo).take (i + 1 - lo)) % modulus =
      (hashfun_aux h ((s.drop lo).take (i - lo)) * 65599 + signedByte s[i]) % modulus := by sorry

theorem hashfun_snoc (s : Key) (i : Nat) (hi : i < s.length) :
    hashfun (s.take (i+1)) % modulus =
      (hashfun (s.take i) * 65599 + signedByte s[i]) % modulus := by sorry

end VC.Hashfun

-- Module Type COUNT_TABLE.
--  Parameter table: Type.
--  Parameter key : Type.
--  Parameter empty: table.
--  Parameter get: key -> table -> Z.
--  Parameter incr: key -> table -> table.
--  Axiom gempty: forall k,   (* get-empty *)
-- 빈 테이블에서 조회
--        get k empty = 0.
--  Axiom gss: forall k t,      (* get-set-same *)
-- 갱신한 키를 조회
--       get k (incr k t) = 1+(get k t).
--  Axiom gso: forall j k t,    (* get-set-other *)
-- 갱신한 키와 다른 키를 조회
--       j <> k -> get j (incr k t) = get j t.
-- End COUNT_TABLE.
-- 
-- (** This means:  in any [Module] that satisfies this [Module Type],
--    there's a type [table] of count-tables,
--    and operators [empty], [get], [set] that satisfy the axioms
--    [gempty], [gss], and [gso]. *)
-- 이 [Module Type]을 만족하는 모든 [Module]에는 횟수를 저장하는 테이블의 타입 [table]이 있다. 그
-- 위에서 연산 [empty], [get], [set]은 공리 [gempty], [gss], [gso]를 만족한다.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** A "reference" implementation of COUNT_TABLE *)
-- *** COUNT_TABLE의 참조 구현
-- 
-- (** **** Exercise: 2 stars, standard (FunTable)
-- **** 연습문제: 별 2개, 표준 (FunTable)
-- 
--      It's easy to make a slow implementation of [COUNT_TABLE],
--   using functions. *)
-- 함수를 사용하면 속도는 느려도 [COUNT_TABLE]을 쉽게 구현할 수 있다.
-- 
-- Module FunTable <: COUNT_TABLE.
--  Definition table: Type := nat -> Z.
--  Definition key : Type := nat.
--  Definition empty: table := fun k => 0.
--  Definition get (k: key) (t: table) : Z := t k.
--  Definition incr (k: key) (t: table) : table :=
--     fun k' => if Nat.eqb k' k then 1 + t k' else t k'.
--  Lemma gempty: forall k,  get k empty = 0.
-- (* FILL IN HERE *) Admitted.
--  Lemma gss: forall k t,  get k (incr k t) = 1+(get k t).
-- (* FILL IN HERE *) Admitted.
--  Lemma gso: forall j k t,  j <> k -> get j (incr k t) = get j t.
-- (* FILL IN HERE *) Admitted.
-- End FunTable.
-- (** [] *)
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Demonstration that hash tables implement COUNT_TABLE *)
-- *** 해시 테이블이 COUNT_TABLE을 구현함을 보이기
-- 
-- (** **** Exercise: 3 stars, standard (IntHashTable)
-- **** 연습문제: 별 3개, 표준 (IntHashTable)
-- 
--      Now we make a "fast" implementation using hash tables.  We
--   put "fast" in quotes because, unlike the imperative implementation,
--  the purely functional implementation takes linear time, not constant time,
--  to select the the i'th bucket.  That is, [Znth i al] takes time proportional
--  to [i]. But that is no problem, because we are not using [hashtable_get] and
--  [hashtable_incr] as our real implementation; they are serving as the
--  _functional model_ of the fast implementation in C.  *)
-- 이번에는 해시 테이블로 ‘빠른’ 구현을 만든다. 따옴표를 붙인 이유는 i번째 버킷을 찾는 비용에 있다.
-- 명령형 구현은 버킷에 상수 시간에 접근하지만, 순수 함수형 구현의 [Znth i al]에는 [i]에 비례하는
-- 시간이 걸린다. 실제로 사용할 구현은 C로 작성한 해시 테이블이고, [hashtable_get]과
-- [hashtable_incr]는 그 동작을 명세하는 _함수형 모델_이므로 여기서는 문제가 되지 않는다.
-- 
-- Module IntHashTable <: COUNT_TABLE.
--  Definition hashtable_invariant (cts: hashtable_contents) : Prop :=
--   Zlength cts = N /\
--   forall i, 0 <= i < N ->
--              list_norepet (map fst (Znth i cts))
--              /\ Forall (fun s => hashfun s mod N = i) (map fst (Znth i cts)).
--  Definition table := sig hashtable_invariant.
--  Definition key := list byte.
-- 
--  Lemma empty_invariant: hashtable_invariant empty_table.
--  Proof.
-- (* FILL IN HERE *) Admitted.
-- 
-- Lemma incr_invariant: forall k cts,
--       hashtable_invariant cts -> hashtable_invariant (hashtable_incr k cts).
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- 
--  Definition empty : table := exist _ _ empty_invariant.
--  Definition get : key -> table -> Z :=
--                   fun k tbl => hashtable_get k (proj1_sig tbl).
--  Definition incr : key -> table -> table :=
--        fun k tbl => exist _ _ (incr_invariant k _ (proj2_sig tbl)).
-- 
--  Theorem gempty: forall k, get k empty = 0.
--  Proof.
-- (* FILL IN HERE *) Admitted.
-- 
--  Theorem gss: forall k t,  get k (incr k t) =  1 + (get k t).
--  Proof.
-- (* FILL IN HERE *) Admitted.
-- 
--  Theorem gso: forall j k t,    (* get-set-other *)
-- 갱신한 키와 다른 키를 조회
--       j <> k -> get j (incr k t) = get j t.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- End IntHashTable.
-- 
-- (* 2026-08-24 10:27 *)

namespace VC.Hashfun

structure CountTable (Key Table : Type) where
  empty : Table
  get : Key → Table → Int
  incr : Key → Table → Table
  gempty : ∀ k, get k empty = 0
  gss : ∀ k t, get k (incr k t) = 1 + get k t
  gso : ∀ j k t, j ≠ k → get j (incr k t) = get j t

def funTable : CountTable Nat (Nat → Int) where
  empty := fun _ => 0
  get k t := t k
  incr k t := fun j => if j = k then 1 + t j else t j
  gempty := by sorry
  gss := by sorry
  gso := by sorry

def hashtable_invariant (cts : Contents) : Prop :=
  cts.length = N ∧ ∀ (i : Nat) (hi : i < cts.length),
    (cts[i].map Prod.fst).Nodup ∧ ∀ k ∈ cts[i].map Prod.fst, bucketIndex k N = i

theorem empty_invariant : hashtable_invariant empty_table := by sorry
theorem incr_invariant (s : Key) (cts : Contents) (h : hashtable_invariant cts) :
    hashtable_invariant (hashtable_incr s cts) := by sorry

def intHashTable : CountTable Key {cts : Contents // hashtable_invariant cts} where
  empty := ⟨empty_table, empty_invariant⟩
  get k t := hashtable_get k t.val
  incr k t := ⟨hashtable_incr k t.val, incr_invariant k t.val t.property⟩
  gempty := by sorry
  gss := by sorry
  gso := by sorry

end VC.Hashfun

