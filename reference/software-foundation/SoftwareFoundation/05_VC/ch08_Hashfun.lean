/-!
# 해시 테이블의 함수형 모델

이 장과 다음 장에서는 문자열의 등장 횟수를 세는 해시 테이블 C 프로그램 하나를 다룬다. 여기서는 그 프로그램을
모델링하는 함수형 프로그램을 Lean으로 작성하고, 모델이 카운터 테이블로서 올바르게 동작함을 증명한다. 이 장의
내용은 모두 평범한 Lean 코드이며 메모리나 포인터는 나오지 않는다. 이 모델과 메모리에 놓인 자료구조의 관계는
다음 장 `ch09_Verif_hash`에서 다룬다.

## C 프로그램

C 프로그램 `hash.c`는 같은 버킷에 속하는 항목을 연결 리스트로 묶는 외부 체이닝 방식으로 해시 테이블을
구현한다. 해시 테이블의 기초는 https://www.cs.princeton.edu/~appel/HashTables.pdf 에서 살펴볼 수 있다.

```c
/* First, access a few standard-library functions */
/* 먼저 표준 라이브러리 함수 몇 가지를 사용할 수 있도록 선언한다. */
#include <stddef.h>
extern void * malloc (size_t n);
extern void exit(int n);
extern size_t strlen(const char *str);
extern char *strcpy(char *dest, const char *src);
extern int strcmp(const char *str1, const char *str2);

/* A function to turn a character-string into an integer */
/* 문자열을 정수로 변환하는 해시 함수다. */
unsigned int hash (char *s) {
  unsigned int n=0;
  unsigned int i=0;
  int c=s[i];
  while (c) {
    n = n*65599u+(unsigned)c;
    i++;
    c=s[i];
  }
  return n;
}

/* Each "bucket" is a linked list of these cells: */
/* 각 버킷은 다음 셀들로 이루어진 연결 리스트다. */
struct cell {
  char *key;
  unsigned int count;
  struct cell *next;
};

/* How many buckets in the hash table */
/* 해시 테이블의 버킷 수다. */
enum {N = 109};

/* A hash table is an array of buckets */
/* 해시 테이블은 버킷의 배열이다. */
struct hashtable {
  struct cell *buckets[N];
};

/* first malloc space for a new copy of a string, then copy it. */
/* 문자열 복사본을 담을 공간을 먼저 malloc으로 할당한 뒤 내용을 복사한다. */
char *copy_string (char *s) {
  int i,n = strlen(s)+1;
  char *p = malloc(n);
  if (!p) exit(1);
  strcpy(p,s);
  return p;
}

/* create an empty table */
/* 빈 테이블을 만든다. */
struct hashtable *new_table (void) {
  int i;
  struct hashtable *p = (struct hashtable *)malloc(sizeof(struct hashtable));
  if (!p) exit(1);
  for (i=0; i<N; i++) p->buckets[i]=NULL;
  return p;
}

/* allocate and initialize a new linked-list cell */
/* 새 연결 리스트 셀을 할당하고 초기화한다. */
struct cell *new_cell (char *key, int count, struct cell *next) {
  struct cell *p = (struct cell *)malloc(sizeof(struct cell));
  if (!p) exit(1);
  p->key = copy_string(key);
  p->count = count;
  p->next = next;
  return p;
}

/* look up a string in the hash table, getting its occurrence count */
/* 해시 테이블에서 문자열을 찾아 등장 횟수를 반환한다. */
unsigned int get (struct hashtable *table, char *s) {
  unsigned int h = hash(s);
  unsigned int b = h % N;
  struct cell *p = table->buckets[b];
  while (p) {
    if (strcmp(p->key, s)==0)
      return p->count;
    p=p->next;
  }
  return 0;
}

/* increment the occurrence count of the string s in bucket *r0 */
/* 버킷 *r0에서 문자열 s의 등장 횟수를 하나 늘린다. */
void incr_list (struct cell **r0, char *s) {
  struct cell *p, **r;
  for(r=r0; ; r=&p->next) {
    p = *r;
    if (!p) {
      *r = new_cell(s,1,NULL);
      return;
    }
    if (strcmp(p->key, s)==0) {
      p->count++;
      return;
    }
  }
}

/* increment the occurrence count of the string s in the whole hash table */
/* 해시 테이블 전체에서 문자열 s의 등장 횟수를 하나 늘린다. */
void incr (struct hashtable *table, char *s) {
  unsigned int h = hash(s);
  unsigned int b = h % N;
  incr_list (& table->buckets[b], s);
}
```
-/

/-!
## Lean 모델: 함수형 모델

C 프로그램에 관해 추론하기에 앞서, 그 동작을 최대한 충실하게 재현하는 함수형 프로그램을 작성한다. C에서는 배열
원소를 인덱스로 찾는 데 상수 시간이 걸리지만, 이 함수형 프로그램은 리스트에서 n번째 원소를 찾는 데 선형 시간이
걸린다. 따라서 한 번 접근할 때 걸리는 시간도 C 프로그램처럼 평균 상수 시간이 되지는 않는다. 여기서 함수형
프로그램은 C 프로그램의 동작을 명세하기 위한 모델이므로 실행 시간은 중요하지 않다.
-/

namespace VC.Hashfun

/-!
키는 바이트 리스트이고, 버킷은 키를 횟수에 대응시키는 연관 리스트이며, 테이블의 내용은 버킷의 리스트다. 타입
`Key`에는 0 바이트도 들어갈 수 있지만 C 문자열의 내용에는 0 바이트가 없다. C 문자열을 다루는 다음 장에서 그
조건을 따로 붙인다. 횟수는 수학적 정수이므로 이 모델에서는 오버플로가 일어나지 않는다.
-/

abbrev Key := List UInt8
abbrev Bucket := List (Key × Int)
abbrev Contents := List Bucket

/-!
C 프로그램은 각 문자를 `int`에 읽어 들인다. `char`에 부호가 있는지는 C 구현이 정한다. 여기서는 부호가 있는 흔한
경우를 모델링하므로 128 이상의 바이트는 음수를 나타낸다. 해시는 `unsigned int`로, 즉 2^32를 법으로 계산하므로
`hashfun_aux`는 단계마다 `modulus`로 나눈 나머지를 구한다.
-/

def signedByte (b : UInt8) : Int :=
  if b.toNat < 128 then ↑b.toNat else (b.toNat : Int) - 256

def modulus : Int := 2 ^ 32

def hashfun_aux (h : Int) : Key → Int
  | [] => h
  | c :: cs => hashfun_aux ((h * 65599 + signedByte c) % modulus) cs

def hashfun := hashfun_aux 0

#eval hashfun "the".toUTF8.data.toList
-- ==> 965156977

/-!
버킷 수는 리터럴이 아니라 정의로 둔다. `omega`는 `N`을 펼치지 않으므로, `N_eq`로 다시 쓰기 전까지는 `N`을
알 수 없는 수로 취급한다. 증명은 대부분 N의 구체적인 값에 의존하지 않으므로, 이렇게 하면 어느 정도 추상화를
유지할 수 있다.
-/

def N : Nat := 109
theorem N_eq : N = 109 := rfl

example (i : Nat) (h : i < N) : i < 109 := by
  rw [N_eq] at h
  omega

/-!
빈 테이블에는 빈 버킷이 `N`개 있다. `list_get`과 `list_incr`는 버킷 하나를 다룬다. `list_get`은 키가 없으면 0을
반환하고, `list_incr`는 C의 `incr_list`처럼 횟수가 1인 새 항목을 끝에 덧붙인다.
-/

def empty_table : Contents := List.replicate N []

def list_get (s : Key) : Bucket → Int
  | [] => 0
  | (k, i) :: tail => if s = k then i else list_get s tail

def list_incr (s : Key) : Bucket → Bucket
  | [] => [(s, 1)]
  | (k, i) :: tail =>
    if s = k then (k, i + 1) :: tail else (k, i) :: list_incr s tail

/-!
테이블 전체에 대한 연산은 해시로 버킷을 고른다. 인덱스는 인수로 받은 리스트의 길이를 기준으로 계산하는데,
우리가 만드는 테이블에서는 그 길이가 항상 `N`이다. 식 `contents[i]?.getD []`는 `i`번째 버킷을 반환하며, `i`가
범위를 벗어나면 빈 버킷을 반환한다.
-/

def bucketIndex (s : Key) (n : Nat) : Nat := (hashfun s).toNat % n

def hashtable_get (s : Key) (contents : Contents) : Int :=
  list_get s (contents[bucketIndex s contents.length]?.getD [])

def hashtable_incr (s : Key) (contents : Contents) : Contents :=
  let i := bucketIndex s contents.length
  contents.set i (list_incr s (contents[i]?.getD []))

#eval bucketIndex "the".toUTF8.data.toList N
-- ==> 18

/-!
### 기계 정수

`hashfun`은 정수와 명시적인 나머지 연산을 쓰지만 C 함수는 32비트 워드를 쓴다. Lean의 `UInt32` 산술은 `unsigned int`
처럼 2^32를 넘으면 처음으로 돌아간다. 그래서 같은 루프를 `UInt32`로 작성하고 두 결과가 일치하는지 확인할 수 있다.
`signedWord`는 문자를 먼저 부호 확장하는 변환 `(unsigned)c`를 모델링한다.
-/

def signedWord (b : UInt8) : UInt32 := b.toInt8.toInt32.toUInt32

def hashWord (h : UInt32) : Key → UInt32
  | [] => h
  | c :: cs => hashWord (h * 65599 + signedWord c) cs

theorem signedWord_value (b : UInt8) :
    ((signedWord b).toNat : Int) = signedByte b % modulus := by
  have all : ∀ v : BitVec 8, ((signedWord ⟨v⟩).toNat : Int) = signedByte ⟨v⟩ % modulus := by
    decide
  exact all b.toBitVec

theorem hashWord_eq (s : Key) (h : UInt32) :
    ((hashWord h s).toNat : Int) = hashfun_aux h.toNat s := by
  induction s generalizing h with
  | nil => rfl
  | cons c cs ih =>
    have step : ((h * 65599 + signedWord c).toNat : Int) =
        (h.toNat * 65599 + signedByte c) % modulus := by
      have hc := signedWord_value c
      have multiplier : (65599 : UInt32).toNat = 65599 := rfl
      simp only [UInt32.toNat_add, UInt32.toNat_mul, multiplier, modulus] at hc ⊢
      omega
    simp only [hashWord, hashfun_aux, ih, step]

/-!
### 해시 함수의 성질

#### 연습문제: 별 2개, 표준 (hashfun_inrange)

해시값은 `unsigned int`의 범위 안에 있다.
-/

theorem hashfun_inrange (s : Key) : 0 ≤ hashfun s ∧ hashfun s < modulus := by sorry

/-!
#### 연습문제: 별 1개, 표준 (hashfun_get_unfold)

다음 장에서는 버킷마다 첫 셀을 가리키는 포인터 같은 다른 값이 짝지어 나온다. 이 보조정리는 테이블의 내용이 그런
쌍의 리스트에서 첫 성분만 모은 것일 때 `hashtable_get`을 펼쳐 준다.
-/

theorem hashtable_get_unfold (s : Key) (cts : List (Bucket × α)) :
    hashtable_get s (cts.map Prod.fst) =
      list_get s ((cts.map Prod.fst)[bucketIndex s cts.length]?.getD []) := by sorry

/-!
#### 연습문제: 별 2개, 표준 (Zlength_hashtable_incr)
-/

theorem Zlength_hashtable_incr (s : Key) (cts : Contents) (_h : 0 < cts.length) :
    (hashtable_incr s cts).length = cts.length := by sorry

/-!
#### 연습문제: 별 3개, 표준 (hashfun_snoc)

C의 루프는 문자열을 왼쪽부터 읽으므로 `i`번 반복한 뒤에는 앞의 문자 `i`개를 해시한 상태다. 아래 보조정리들은 문자를
하나 더 읽을 때 해시가 어떻게 바뀌는지를 나타낸다. 두 값은 `modulus`를 법으로 비교한다. 정수를 32비트 워드에
저장하고 나면 바로 이런 의미로 비교하게 된다.

첫 보조정리를 증명할 단서: Lean 라이브러리에는 나머지의 나머지에 관한 정리들이 있으며, 이름은 `Int.emod_emod`로
시작한다.
-/

theorem Int_repr_eq_mod (a : Int) : a % modulus % modulus = a % modulus := by sorry

/-!
`hashfun_aux_snoc`을 증명할 때 `Int_repr_eq_mod`를 사용하라. 식 `(s.drop lo).take (i - lo)`는 `s`에서 인덱스
`lo`부터 `i` 직전까지의 부분이다.
-/

theorem hashfun_aux_snoc (s : Key) (h : Int) (lo i : Nat) (_le : lo ≤ i) (hi : i < s.length) :
    hashfun_aux h ((s.drop lo).take (i + 1 - lo)) % modulus =
      (hashfun_aux h ((s.drop lo).take (i - lo)) * 65599 + signedByte s[i]) % modulus := by sorry

theorem hashfun_snoc (s : Key) (i : Nat) (hi : i < s.length) :
    hashfun (s.take (i+1)) % modulus =
      (hashfun (s.take i) * 65599 + signedByte s[i]) % modulus := by sorry

/-!
## 명세: 카운터 테이블

해시 테이블은 유한한 수의 키를 값에 대응시키는 유한 사상을 구현한다. 함수형 모델의 연산 `empty_table`,
`hashtable_get`, `hashtable_incr`가 유한 함수라는 추상 자료형의 연산을 올바르게 구현한다는 것이 우리가 보이려는
바다.

이를 엄밀하게 표현하기 위해 다음과 같이 구조체를 정의한다. 앞의 세 필드는 연산이고 뒤의 세 필드는 그 연산이
만족해야 하는 법칙이다.

  - `gempty`: 빈 테이블에서는 어떤 키를 조회해도 0이 나온다.
  - `gss`: 방금 늘린 키를 조회하면 이전보다 1만큼 큰 값이 나온다.
  - `gso`: 다른 키를 조회하면 이전과 같은 횟수가 나온다.
-/

structure CountTable (Key Table : Type) where
  empty : Table
  get : Key → Table → Int
  incr : Key → Table → Table
  gempty : ∀ k, get k empty = 0
  gss : ∀ k t, get k (incr k t) = 1 + get k t
  gso : ∀ j k t, j ≠ k → get j (incr k t) = get j t

/-!
즉 `CountTable Key Table` 타입의 값에는 타입 `Table` 위의 연산 `empty`, `get`, `incr`와 함께 이들이 `gempty`, `gss`,
`gso`를 만족한다는 증명이 들어 있다. 증명을 주지 않으면 Lean은 그런 값을 받아들이지 않는다. 이 여섯 필드만
사용하는 코드는 어느 구현과도 함께 쓸 수 있다.

### CountTable의 참조 구현

#### 연습문제: 별 2개, 표준 (FunTable)

함수를 사용하면 속도는 느려도 `CountTable`을 쉽게 구현할 수 있다. 테이블은 키를 횟수에 대응시키는 함수이고,
`incr`는 키 하나에서만 값이 달라진 새 함수를 반환한다.
-/

def funTable : CountTable Nat (Nat → Int) where
  empty := fun _ => 0
  get k t := t k
  incr k t := fun j => if j = k then 1 + t j else t j
  gempty := by sorry
  gss := by sorry
  gso := by sorry

/-!
## 모델의 정확성: 해시 테이블은 CountTable을 구현한다

#### 연습문제: 별 3개, 표준 (IntHashTable)

이번에는 해시 테이블로 '빠른' 구현을 만든다. 따옴표를 붙인 이유는 `i`번째 버킷을 찾는 비용에 있다. 명령형 구현은
버킷에 상수 시간에 접근하지만, 순수 함수형 구현의 `contents[i]?`에는 `i`에 비례하는 시간이 걸린다. 실제로 사용할
구현은 C로 작성한 해시 테이블이고, `hashtable_get`과 `hashtable_incr`는 그 동작을 명세하는 _함수형 모델_이므로
여기서는 문제가 되지 않는다.

버킷의 리스트라고 해서 모두 해시 테이블인 것은 아니다. 다음 불변식은 버킷이 `N`개이고, 한 버킷에 같은 키가 두 번
나오지 않으며, 모든 키가 해시로 정해지는 버킷에 들어 있음을 뜻한다.
-/

def hashtable_invariant (cts : Contents) : Prop :=
  cts.length = N ∧ ∀ (i : Nat) (hi : i < cts.length),
    (cts[i].map Prod.fst).Nodup ∧ ∀ k ∈ cts[i].map Prod.fst, bucketIndex k N = i

theorem empty_invariant : hashtable_invariant empty_table := by sorry
theorem incr_invariant (s : Key) (cts : Contents) (h : hashtable_invariant cts) :
    hashtable_invariant (hashtable_incr s cts) := by sorry

/-!
테이블의 타입은 부분 타입 `{cts : Contents // hashtable_invariant cts}`다. 그 원소는 내용 `t.val`과 불변식이
성립한다는 증명 `t.property`의 쌍이다. 그래서 `incr`는 새 내용과 함께 `incr_invariant`로 얻은 증명을 반환해야 한다.
-/

def intHashTable : CountTable Key {cts : Contents // hashtable_invariant cts} where
  empty := ⟨empty_table, empty_invariant⟩
  get k t := hashtable_get k t.val
  incr k t := ⟨hashtable_incr k t.val, incr_invariant k t.val t.property⟩
  gempty := by sorry
  gss := by sorry
  gso := by sorry

end VC.Hashfun
