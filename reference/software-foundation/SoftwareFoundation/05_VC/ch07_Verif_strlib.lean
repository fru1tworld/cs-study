import SoftwareFoundation.«05_VC».ch08_Hashfun

/-!
# 문자열 함수

이번 장에서는 널 문자로 끝나는 문자열을 사용하는 C 프로그램을 추론하는 방법을 살펴본다. 원래 장은 C 문자열
라이브러리의 함수 세 개를 VST로 검증한다. 이 판에서는 명세를 Lean으로 서술하고, 함수를 본뜬 Lean 모델에
대해 증명하거나 연습문제로 남긴다. C 코드 자체를 검증하는 것은 아니다.
-/

/-!
## C 프로그램

`strlib.c`에 있는 C 표준 라이브러리 함수 몇 가지를 보자.

```c
#include <stddef.h>

size_t strlen(const char *str) {
  size_t i;
  for (i=0; ; i++)
    if (str[i]==0) return i;
}

char *strcpy(char *dest, const char *src) {
  size_t i;
  for(i = 0;; i++){
    char d = src[i];
    dest[i] = d;
    if(d == 0) return dest;
  }
}

int strcmp(const char *str1, const char *str2) {
  size_t i;
  for(i = 0;; i++){
    char d1 = str1[i];
    char d2 = str2[i];
    if(d1 == 0 && d2 == 0) return 0;
    else if(d1 < d2) return -1;
    else if(d1 > d2) return 1;
  }
}
```
-/

namespace VC.Verif_strlib

/-!
## 널 문자로 끝나는 문자열의 표현

C는 문자 하나를 한 바이트, 즉 부호가 있거나 없는 8비트 정수로 표현한다. Lean에서는 `UInt8` 타입으로
8비트 정수를 표현한다. 이 타입의 산술은 256을 법으로 한다.
-/

#eval (255 : UInt8) + 1
-- ==> 0

abbrev Bytes := List UInt8

/-!
Lean의 `String`은 유니코드 문자의 열이며 UTF-8 인코딩으로 저장된다. 이를 바이트 리스트로 변환할 수 있다.
ASCII 문자는 한 바이트가 되고 다른 문자는 여러 바이트를 차지한다.
-/

def string_to_list_byte (s : String) : Bytes := s.toUTF8.data.toList
def Hello := "Hello"
def Hello' := string_to_list_byte Hello

#eval Hello'
-- ==> [72, 101, 108, 108, 111]

#eval string_to_list_byte "가"
-- ==> [234, 176, 128]

/-!
`char`에 부호가 있는지는 C 구현이 정한다. 원래 장에서는 부호가 있다고 보며 여기서도 이를 따른다.
`ch08_Hashfun.lean`의 `signedByte`는 바이트를 부호 있는 문자로 읽은 값이다. ASCII 문자의 바이트는 어느 쪽으로
읽어도 값이 같다.
-/

example : VC.Hashfun.signedByte 72 = 72 := rfl

#eval VC.Hashfun.signedByte 200
-- ==> -56

/-!
분리 논리에서 메모리의 한 바이트는 `byte 72 p` 같은 단언으로 기술한다. 주소 `p`에 정수 72를 표현하는
바이트가 있고 그곳에 접근할 권한이 있다는 뜻이다. 단언에 지분(share)을 붙여 읽기 권한과 쓰기 권한을
구별하기도 한다. 바이트 배열은 원소들의 분리 논리곱이다.

우리 모델에서 배열 하나의 메모리는 바이트 리스트이고 배열 안의 주소는 인덱스다. 모델에는 지분이 없다.
대신 아래 함수들은 원본 문자열을 입력으로 받기만 하고 바꿀 수 없다.

C에서 길이 `k`인 문자열은 널이 아닌 문자(바이트) `k`개가 이어지고 널 문자 하나로 끝나는 배열이다. 표현
술어 `cstring s buffer`는 `buffer`가 문자열 `s`를 이렇게 표현한다는 뜻이다.
-/

def cstring (s buffer : Bytes) : Prop := 0 ∉ s ∧ buffer = s ++ [0]

/-!
다음 예는 버퍼에 “Hello”를 담은 널 종료 문자열이 들어 있다는 뜻이다. 리스트 `Hello'`의 어떤 원소도 `0`과
같지 않다. 버퍼는 6바이트이고 그 내용은 `Hello'`의 끝에 `0`을 덧붙인 값이다.
-/

def stringlit_1_contents := Hello' ++ [0]

example : cstring Hello' stringlit_1_contents := ⟨by decide, rfl⟩
example : cstring Hello' [72, 101, 108, 108, 111, 0] := ⟨by decide, rfl⟩

/-!
길이 `n`인 배열 안에 널 종료 문자열이 들어 있다고 아는 경우도 있다. 널이 아닌 문자 `k`개(`k<n`), 이어서 널
문자 하나가 오고, 뒤의 `n-(k+1)`개 문자는 초기화되지 않았거나 값이 무엇이든 상관없다. 이런 배열을 기술하기
위해 먼저 그 내용을 `ByteImage`로 나타낸다. 원소가 `some b`이면 그 자리의 바이트가 `b`여야 하고, `none`이면
바이트에 아무 조건도 없다.
-/

abbrev ByteImage := List (Option UInt8)

/-- none은 아직 초기화되지 않은 바이트로, 저장된 값에 제약을 두지 않는다. -/
def byteImageRep : ByteImage → Bytes → Prop
  | [], [] => True
  | none :: rest, _ :: buffer => byteImageRep rest buffer
  | some b :: rest, c :: buffer => b = c ∧ byteImageRep rest buffer
  | _, _ => False

/-!
이제 `cstringn s n buffer`는 `buffer`가 널 종료 문자열 `s`로 시작하는 길이 `n`의 배열이라는 뜻이다.
-/

def cstringn (s : Bytes) (n : Nat) (buffer : Bytes) : Prop :=
  0 ∉ s ∧ byteImageRep ((s ++ [0]).map some ++ List.replicate (n - (s.length + 1)) none) buffer

example : cstringn Hello' 10 [72, 101, 108, 108, 111, 0, 7, 7, 7, 7] :=
  ⟨by decide, rfl, rfl, rfl, rfl, rfl, rfl, trivial⟩

/-!
## C 문자열의 내용 추론하기

널 종료 문자열을 담은 문자 배열은 세 부분으로 나눌 수 있다.

  - 문자열의 실제 내용이다. 어느 문자도 널 문자가 아니다.
  - 문자열의 끝을 표시하는 널 문자로, 값은 `0`이다.
  - 널 문자 뒤에 남은 배열의 나머지 값이다.

루프로 문자열을 처리할 때는 다음 세 종류의 가정을 유지하자.

  - `0 ∉ s`: 문자열 내용에 널 문자가 없다.
  - 현재 문자 `(s ++ [0])[i]`에 대해 루프 조건이 알려 준 사실: 널 문자인가, 아닌가?
  - `i ≤ s.length`: 보통 루프 불변식에서 얻는다. 루프 변수 `i`는 문자열 내용 바로 다음에 있는 널 문자까지는
    갈 수 있지만 그 뒤로는 넘어가지 않아야 한다.

현재 문자가 널이 아니라는 사실과 세 번째 가정에서 `i < s.length`를 얻는다. 따라서 다음 인덱스도 배열
안에 있다.
-/

theorem demonstrate_cstring1 (s : Bytes) (i : Nat) (_hz : 0 ∉ s) (bound : i ≤ s.length)
    (stillReading : (s ++ [0])[i]? ≠ some 0) : i + 1 < (s ++ [0]).length := by
  have hne : i ≠ s.length := by
    intro same
    subst i
    exact stillReading List.getElem?_concat_length
  simp only [List.length_append, List.length_cons, List.length_nil]
  omega

/-!
(이 증명에는 첫 번째 가정이 필요 없어서 이름 `_hz`를 밑줄로 시작했다.)

또 다른 예를 보자. 문자열을 순회하는 루프가 널 문자를 만났다면, 세 가정을 모두 사용해 끝에 도달했음을, 즉
`i = s.length`임을 알 수 있다.
-/

theorem demonstrate_cstring2 (s : Bytes) (i : Nat) (hz : 0 ∉ s) (bound : i ≤ s.length)
    (atEnd : (s ++ [0])[i]? = some 0) : i = s.length := by
  apply Classical.byContradiction
  intro h
  have hi : i < s.length := by omega
  have inside : s[i] = 0 := by simpa [List.getElem?_append, hi] using atEnd
  exact hz (List.mem_of_getElem inside)

/-!
## 명세

`strlen(s)`는 문자열 `s`의 길이를 반환한다.

  - 사전조건: `cstring s str`
  - 사후조건: `s.length`를 반환하고 `cstring s str`이 그대로 성립

`strcpy(dest,src)`는 문자열 `src`를 배열 `dest`에 복사한다. `dest`의 `n`바이트는 초기화되지 않았어도 된다.

  - 사전조건: `s.length < n`, `dest`는 쓸 수 있는 `n`바이트 배열, `cstring s src`
  - 사후조건: `dest`를 반환, `cstringn s n dest`와 `cstring s src`

`strcmp(s1,s2)`는 문자열 s1과 s2의 사전식 순서를 비교한다. 여기서의 명세는 실제 동작 가운데 두 문자열이
같은지 판별하는 성질만 기술한다.

  - 사전조건: `cstring s1 str1`과 `cstring s2 str2`
  - 사후조건: `i = 0`일 필요충분조건이 `s1 = s2`인 어떤 `i`를 반환하며, 두 문자열은
    그대로다

첫 번째와 세 번째 명세에서는 문자열이 사후조건에 다시 나온다. 함수가 메모리를 바꾸지 않고 돌려준다는
것을 호출자에게 알려 주는 것이다.
-/

/-!
### 보충 설명: size_t

32비트와 64비트 환경에서 모두 동작하는 C 프로그램을 작성할 때는 `size_t`를 사용한다. 이 typedef는 보통
포인터와 크기가 같은 부호 없는 정수 타입을 나타낸다. Lean에도 비슷한 타입 `USize`가 있다. 비트 수는
`System.Platform.numBits`이고, 이 값에 대해 Lean이 아는 것은 다음이 전부다.
-/

#check (System.Platform.numBits_eq : System.Platform.numBits = 32 ∨ System.Platform.numBits = 64)

/-!
따라서 `size_t`를 쓴 C 프로그램을 양쪽 환경에 이식할 수 있듯이, `USize`에 관한 정리도 두 종류의 기계에서
모두 성립한다. 예를 들어 범위 안에 들어가는 길이는 정확히 표현된다.
-/

theorem strlen_fits (s : Bytes) (fits : s.length < USize.size) :
    (USize.ofNat s.length).toNat = s.length := USize.toNat_ofNat_of_lt' fits

/-!
아래 모델은 `Nat`을 반환하므로 길이가 범위를 넘는 경우에 관해서는 아무것도 말하지 않는다. C에서 배열은 주소
공간보다 클 수 없다.
-/

/-!
## `strlen` 함수

### Lean 모델

첫 번째 `strlen` 모델은 바이트 리스트를 따라 내려간다. 널 문자를 만나지 못한 채 배열 끝을 넘어가면 `none`을
반환한다.
-/

def strlen : Bytes → Option Nat
  | [] => none
  | b :: tail => if b = 0 then some 0 else (strlen tail).map Nat.succ

/-!
### 모델의 정확성
-/

theorem strlen_spec (s : Bytes) (valid : 0 ∉ s) : strlen (s ++ [0]) = some s.length := by
  induction s with
  | nil => rfl
  | cons x xs ih =>
    have hx : x ≠ 0 := fun eq => valid (by simp [eq])
    have ht : 0 ∉ xs := fun hm => valid (List.mem_cons_of_mem _ hm)
    simp [strlen, hx, ih ht]

/-!
C 함수는 인덱스를 사용한다. 두 번째 모델도 그렇게 한다. `strlenLoop buffer i`는 값 `i`에서 시작한 `for`
루프다. `i`에서 버퍼 끝까지의 거리가 줄어들므로 재귀가 끝난다.
-/

def strlenLoop (buffer : Bytes) (i : Nat) : Option Nat :=
  if h : i < buffer.length then
    if buffer[i] = 0 then some i else strlenLoop buffer (i + 1)
  else none
termination_by buffer.length - i

#eval strlenLoop stringlit_1_contents 0
-- ==> some 5

#eval strlenLoop Hello' 0   -- 널 문자가 없다
-- ==> none

/-!
#### 연습문제: 별 2개, 표준 (body_strlen)

문자열을 다루는 함수에 대해 증명할 때는 먼저 이 함수가 문자열을 추상적으로 다루는지, 배열을 인덱싱해
개별 문자를 살펴보는지 판단해야 한다.

  - 문자열을 추상적으로 다룬다면 `cstring`의 정의를 펼치지 않는다.
  - 배열을 직접 인덱싱한다면 `cstring`을 펼쳐야 한다.

`strlen`은 배열 원소에 접근하므로 가정 `h : cstring s buffer`를 분해하는 것부터 시작한다. 예를 들어
`obtain ⟨hz, rfl⟩ := h`를 쓰면 된다.

이제 for 루프에 도달했다. 단순한 while 루프와 달리 for 루프에는 다음 명령이 등장할 수 있다.

  - `break;`는 루프를 중간에 끝낸다.
  - `continue;`는 현재 반복의 본문을 중간에 끝내고 증감식으로 건너뛴다.

그러므로 간단한 호어 논리의 while 규칙을 항상 적용할 수 있는 것은 아니다. 일반적으로는 단언이 세 개까지
필요하다. 루프 조건 검사 직전에 성립하는 불변식, 증감식 실행 직전에 성립하는 불변식, 그리고 루프의
사후조건이다. 루프 안에 `continue` 문이 없으면 두 번째는 필요 없다. `break` 문이 없거나 루프 다음에 실행할
명령이 없으면 세 번째도 필요 없다.

이 루프에서는 불변식 하나로 충분하다. 문자열은 바뀌지 않으며 `0 ≤ i < s.length + 1`이다. Lean에서는 이런
모든 `i`에 대해 `strlenLoop (s ++ [0]) i`에 관한 보조정리로 서술하라. 사전조건에서 `i = 0`일 때의 불변식이
따라온다는 것과 루프 본문이 불변식을 보존한다는 것을 증명하면 된다. 여기에는 `strlenLoop`의 귀납 원리가 잘
맞는다. `fun_induction strlenLoop (s ++ [0]) i`로 적용하고, 각 경우에서 `demonstrate_cstring1`과
`demonstrate_cstring2`를 활용할 수 있다.
-/

theorem body_strlen (s buffer : Bytes) (h : cstring s buffer) :
    strlenLoop buffer 0 = some s.length := by sorry

/-!
## `strcpy` 함수

### Lean 모델

`strcpy` 모델은 원본과 목적지 배열의 이전 내용을 받아 목적지 배열의 새 내용을 반환한다. 둘 중 한 배열이 너무
일찍 끝나면 `none`을 반환한다.
-/

def strcpy : Bytes → Bytes → Option Bytes
  | [], _ | _, [] => none
  | b :: src, _ :: dst =>
    if b = 0 then some (0 :: dst) else (strcpy src dst).map (b :: ·)

#eval strcpy stringlit_1_contents (List.replicate 10 7)
-- ==> some [72, 101, 108, 108, 111, 0, 7, 7, 7, 7]

#eval strcpy stringlit_1_contents (List.replicate 5 7)   -- 대상 버퍼가 너무 작다
-- ==> none

/-!
### 모델의 정확성

첫 번째 정리는 결과를 정확히 기술한다. 목적지에서 `old` 부분은 덮어쓰이고, 나머지 `tail`은 프레임이므로
그대로 돌아온다.
-/

theorem strcpy_spec (s old tail : Bytes) (hz : 0 ∉ s) (cap : old.length = s.length + 1) :
    strcpy (s ++ [0]) (old ++ tail) = some (s ++ 0 :: tail) := by
  induction s generalizing old with
  | nil =>
    cases old with
    | nil => simp at cap
    | cons b bs =>
      have hempty : bs = [] := List.length_eq_zero_iff.mp (by simpa using cap)
      subst bs
      rfl
  | cons x xs ih =>
    cases old with
    | nil => simp at cap
    | cons b bs =>
      have hx : x ≠ 0 := fun eq => hz (by simp [eq])
      have ht : 0 ∉ xs := fun h => hz (List.mem_cons_of_mem _ h)
      have len : bs.length = xs.length + 1 := by simpa using cap
      simp [strcpy, hx, ih bs ht len]

/-!
이제 C 함수의 루프를 생각해 보자. 루프 불변식은 문자 `i`개를 복사한 뒤의 목적지 배열을 기술한다.
`0 ≤ i < s.length + 1`이고, 처음 `i`바이트는 `s`의 내용과 같으며, 나머지 `n - i`바이트는 값이 무엇이든
상관없다. 이를 `ByteImage`로 쓰면 다음과 같다.
-/

def copiedPrefix (s : Bytes) (i n : Nat) : ByteImage :=
  (s.take i).map some ++ List.replicate (n-i) none

/-!
#### 연습문제: 별 2개, 표준 (strcpy_then_clause)

반복마다 프로그램은 한 바이트를 저장한다. 이미지에서는 `List.set`에 해당한다. 다음 정리는 if 문의 then
분기에서 필요하다. 방금 저장한 바이트가 널 문자이고 함수가 반환하는 경우다.

힌트: `List.set_append_right`와 `List.take_length`가 도움이 된다. 값이 상관없는 바이트들에서 첫 번째를 떼어
낼 때는 `omega`로 길이를 후속자 꼴로 바꾼 다음 `List.replicate_succ`를 쓴다. `List.map_append`와
`List.append_assoc`도 유용하다.
-/

theorem strcpy_then_clause (n : Nat) (s : Bytes) (capacity : s.length < n)
    (noZero : 0 ∉ s) :
    (copiedPrefix s s.length n).set s.length (some 0) =
      (s ++ [0]).map some ++ List.replicate (n - (s.length+1)) none := by sorry

/-!
#### 연습문제: 별 2개, 표준 (strcpy_else_clause)

이 정리는 루프를 계속하는 else 분기에서 쓴다. 여기서 유용한 보조정리는 `List.set_append_right`,
`List.replicate_succ`, `List.getElem_append_left`, `List.take_append_getElem`, `List.map_append`,
`List.append_assoc`이다. 먼저 `i < s.length`임을 보이자.
-/

theorem strcpy_else_clause (n : Nat) (s : Bytes) (i : Nat) (capacity : s.length < n)
    (noZero : 0 ∉ s) (inBounds : i < (s ++ [0]).length) (more : (s ++ [0])[i] ≠ 0) :
    (copiedPrefix s i n).set i (some (s ++ [0])[i]) = copiedPrefix s (i+1) n := by sorry

/-!
### `byteImageRep`는 단사 함수가 아니다!

원소 `none`은 초기화되지 않았거나, 정의되어 있어도 구체적인 값은 상관없다는 뜻이다. 그래서 같은 버퍼가 서로
다른 두 이미지를 만족할 수 있고, 두 이미지 사이에 함의가 성립한다고 해서 둘이 같은 것은 아니다. 다음
주장을 보자. `0 ≤ j < i+1`인 셀은 0이고 `i+1 ≤ j < n`인 셀은 값이 무엇이든 상관없다면, 더 약한 명제도
성립한다. 즉, `0 ≤ j < i`인 셀은 0이고 `i ≤ j < n`인 셀은 값이 무엇이든 상관없다.

위의 두 연습문제에서는 등식의 양변이 같은 이미지였다. 여기서 같은 방법을 써서 주장을 두 이미지의 등식으로
바꾸면 막히고 만다. 그 등식이 거짓이기 때문이다. `i = 0`, `n = 2`일 때 벌써 그렇다.
-/

example : ([some 0, none] : ByteImage) ≠ [none, none] := by decide

/-!
필요한 것은 어떤 값에서든 ‘상관없음’ 원소가 따라온다는 사실이다. 다음 보조정리는 이미지 중간의 바이트
하나에 관한 정보를 버리고 나머지는 그대로 둔다.
-/

theorem byteImageRep_forget (xs ys : ByteImage) (b : UInt8) (buf : Bytes) :
    byteImageRep (xs ++ some b :: ys) buf → byteImageRep (xs ++ none :: ys) buf := by
  induction xs generalizing buf with
  | nil =>
    cases buf with
    | nil => exact False.elim
    | cons a bs => exact fun h => h.2
  | cons x xs ih =>
    cases buf with
    | nil => cases x <;> exact False.elim
    | cons a bs =>
      cases x with
      | none => exact ih bs
      | some v => exact fun h => ⟨h.1, ih bs h.2⟩

/-!
간단한 사용 예를 보자. 셀 하나는 그대로 두고 다른 하나의 값은 버린다.
-/

example (b c : UInt8) (buf : Bytes) :
    byteImageRep [some b, some c] buf → byteImageRep [some b, none] buf :=
  byteImageRep_forget [some b] [] c buf

/-!
위의 주장을 증명하려면 두 이미지를 이 꼴로 다시 쓰기만 하면 된다.
-/

theorem data_at_Vundef_example (i n : Nat) (buf : Bytes) (hi : i < n) :
    byteImageRep (List.replicate (i+1) (some 0) ++ List.replicate (n-(i+1)) none) buf →
    byteImageRep (List.replicate i (some 0) ++ List.replicate (n-i) none) buf := by
  have hlen : n - i = (n-(i+1)) + 1 := by omega
  rw [hlen, List.replicate_succ (n := n - (i + 1))]
  simpa only [List.replicate_succ', List.append_assoc, List.singleton_append] using
    byteImageRep_forget (List.replicate i (some 0)) (List.replicate (n-(i+1)) none) 0 buf

/-!
따라서 `byteImageRep a buf → byteImageRep b buf`를 증명할 때 `a = b`라면 한 이미지를 다른 이미지로 다시 쓰면
된다. 하지만 `a`가 `b`보다 엄밀히 더 많은 값 정보를 담고 있다면 목표를 등식으로 바꾸는 것은 적절하지 않다.

#### 연습문제: 별 3개, 표준 (body_strcpy)

이제 앞에서 서술한 형태로 `strcpy`의 명세를 증명하라. 이 함수는 문자열을 추상적으로 다루지 않고 인덱스로
원소에 접근하므로 `cstring`과 `cstringn`을 펼쳐야 한다. `List.take_append_drop`으로 `dest`를 덮어쓰이는
부분과 나머지로 나누면 `strcpy_spec`을 쓸 수 있다. 그다음에는 결과 버퍼가 `cstringn`에 나오는 이미지를
만족함을 보여야 한다. `byteImageRep (l.map some ++ List.replicate k none) (l ++ t)`에 관한 보조정리를
귀납법으로 증명하면 된다.
-/

theorem body_strcpy (s src dest : Bytes) (source : cstring s src)
    (capacity : s.length < dest.length) :
    ∃ out, strcpy src dest = some out ∧ cstringn s dest.length out := by sorry

/-!
#### 연습문제: 별 3개, 표준 (example_call_strcpy)

`strcpy`를 호출하는 함수를 보자.

```c
int example_call_strcpy(void) {
  char buf[10];
  strcpy(buf,"Hello");
  return buf[0];
}
```

명세는 이 함수가 문자 `H`의 코드인 72를 반환하고 문자열 리터럴은 바뀌지 않는다는 것이다. `strcpy`의 명세만
가지고 증명하려면 `s := Hello'`, `n := 10`으로 놓는다. 호출자가 배열 `buf`를 직접 인덱싱하므로 호출 뒤에는
`cstringn`을 펼쳐야 한다. 이렇게 구체적인 호출은 0이 열 개 든 버퍼로 시작해 Lean이 모델을 실행하게 해도
된다.
-/

theorem body_example_call_strcpy :
    ((strcpy stringlit_1_contents (List.replicate 10 0)).bind List.head?) = some 72 := by decide

/-!
C 배열 `buf`는 초기화되지 않으므로 초기 버퍼 하나에 관한 증명으로 모든 실행을 다룰 수는 없다. 연습 삼아
`body_strcpy`를 사용해 길이가 10인 임의의 버퍼에 대해 같은 사실을 증명하라.
-/

theorem example_call_strcpy_any (buf : Bytes) (len : buf.length = 10) :
    ((strcpy stringlit_1_contents buf).bind List.head?) = some 72 := by sorry

/-!
## `strcmp` 함수

### Lean 모델

이 모델은 바이트를 하나씩 비교한다. C 코드는 두 문자가 모두 널인지 먼저 검사하고 모델은 두 바이트가 같은지
먼저 검사하지만 결과는 같다.
-/

def strcmp : Bytes → Bytes → Option Int
  | a :: xs, b :: ys =>
    if a = b then (if a = 0 then some 0 else strcmp xs ys)
    else if VC.Hashfun.signedByte a < VC.Hashfun.signedByte b then some (-1) else some 1
  | _, _ => none

#eval strcmp (string_to_list_byte "abc" ++ [0]) (string_to_list_byte "abd" ++ [0])
-- ==> some (-1)

/-!
### 모델의 정확성

문자열을 자기 자신과 비교하면 0이 나온다.
-/

theorem strcmp_refl (s : Bytes) : strcmp (s ++ [0]) (s ++ [0]) = some 0 := by
  induction s with
  | nil => rfl
  | cons b bs ih => by_cases h : b = 0 <;> simp [strcmp, h, ih]

/-!
#### 연습문제: 별 4개, 표준, 선택 (body_strcmp)
-/

/-- 반환값이 0인지 검사하면 두 문자열이 같은지 판정할 수 있다.
    유효한 C 문자열에서는 서로 다른 버퍼라도 같은 내용을 가질 수 있다. -/
theorem body_strcmp (s₁ s₂ src₁ src₂ : Bytes)
    (h₁ : cstring s₁ src₁) (h₂ : cstring s₂ src₂) :
    ∃ result : Int, strcmp src₁ src₂ = some result ∧ (result = 0 ↔ s₁ = s₂) := by sorry

/-!
### 이 장에서 보인 것

이 장의 정리들은 바이트 리스트를 다루는 Lean 함수 `strlen`, `strlenLoop`, `strcpy`, `strcmp`에 관한 것이다.
술어 `cstring`과 `cstringn`에 담긴 정보만으로 이 알고리즘들이 배열을 벗어나지 않고 올바른 결과를 반환한다는
것을 보여 준다. 포인터 산술, 접근 권한, `size_t`의 폭까지 포함해 C 함수가 모델처럼 동작한다는 것은 설명했을
뿐 증명하지 않았다.
-/

end VC.Verif_strlib
