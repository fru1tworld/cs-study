import SoftwareFoundation.«06_SLF».ch06_Rules

namespace SLF.Arrays

-- (** * Arrays: Reasoning about Arrays *)
-- * Arrays: 배열을 다루는 프로그램의 추론
-- 
-- Set Implicit Arguments.
-- From SLF Require Import LibSepReference LibSepTLCbuffer.
-- #[global] Hint Rewrite conseq_cons' : rew_listx.
-- Open Scope wp_scope.
-- 
-- Implicit Types P : Prop.
-- Implicit Types H : hprop.
-- Implicit Types Q : val->hprop.
-- Implicit Type p q : loc.
-- Implicit Type k : nat.
-- Implicit Type i n : int.
-- Implicit Type v : val.
-- Implicit Types z : nat.
-- 
-- (* ################################################################# *)
-- (** * First Pass *)
-- * 기본 내용
-- 
-- (** This chapter explains how to specify operations on ML-style arrays in
--     Separation Logic. In ML-like languages, an array of size [n] is an allocated
--     block of size [n+1] with a header field that stores the length of the array.
--     To perform a [get] or a [set] operation on an array, the programmer provides
--     the pointer to the array object -- that is, the address of the header cell
--     -- as well as the index on which to operate.
-- 이 장에서는 분리 논리로 ML 방식의 배열 연산을 명세하는 방법을 살펴본다. ML 계열 언어에서 크기가
-- [n]인 배열은 크기가 [n+1]인 메모리 블록을 차지한다. 헤더 필드 하나에 배열의 길이를 저장하기
-- 때문이다. 배열에 [get]이나 [set] 연산을 수행하려면 배열 객체를 가리키는 포인터, 즉 헤더 셀의
-- 주소와 연산을 수행할 인덱스를 함께 넘긴다.
-- 
--     The chapter starts with a presentation of _large-footprint_ operations for
--     arrays, expressed with respect to a representation predicate of the form
--     [harray L p]. Then it presents _small-footprint_ specifications for the same
--     operations, involving a representation predicate of the form [hcell v p i]
--     for representing each cell, as well as a predicate, written [hheader p n]
--     for representing the header field. Interestingly, the header cell predicate
--     alone suffices for reading the length of an array.
-- 먼저 [harray L p] 형태의 표현 술어로 배열 전체를 다루는 명세(_large-footprint_)를 살펴본다.
-- 이어서 같은 연산을 필요한 셀만으로 기술하는 명세(_small-footprint_)를 소개한다. 이때 각 셀은
-- [hcell v p i]로, 헤더 필드는 [hheader p n]으로 나타낸다. 배열의 길이를 읽을 때는 헤더 셀 술어
-- 하나면 충분하다.
-- 
--     We will illustrate the benefits of small-footprint specifications for
--     reasoning about the recursive function [quicksort], which operates on array
--     segments. Segments are described using the heap predicate [harray_seg L p i]
--     . Array segments allow "framing" the parts of arrays that are not involved
--     in a recursive call.
-- 배열 구간을 다루는 재귀 함수 [quicksort]를 예로 들어, 필요한 셀만 명세하면 추론이 어떻게
-- 쉬워지는지 살펴본다. 구간은 힙 술어 [harray_seg L p i]로 나타낸다. 이렇게 구간을 나누면 재귀
-- 호출이 다루지 않는 부분을 프레임으로 떼어 둘 수 있다.
-- 
--     The "More Details" part of the chapter explains how to define the predicates
--     [hheader], [hcell], [hseg], and [harray] with respect to the representation
--     of heaps as a finite map from locations to values. The "optional material"
--     part of the chapter shows how to implement and verify [make], [length],
--     [get], and [set] in terms of block allocation and pointer arithmetic. *)
-- 이 장의 ‘더 자세히’에서는 힙을 주소에서 값으로 가는 유한 맵으로 표현하고, 이를 바탕으로
-- [hheader], [hcell], [hseg], [harray]를 정의한다. ‘선택 학습’에서는 블록 할당과 포인터 연산으로
-- [make], [length], [get], [set]을 구현하고 검증한다.
-- 
-- (* ================================================================= *)
-- (** ** Large-Footprint Specifications for Array Operations *)
-- ** 배열 전체를 다루는 연산 명세
-- 
-- (** The heap predicate [harray L p] asserts that an array is allocated at
--     address [p] and that its elements are described by the list [L]. At this
--     stage, let us axiomatize this predicate. *)
-- 힙 술어 [harray L p]는 주소 [p]에 배열이 할당되어 있고 그 원소들이 리스트 [L]에 담긴 값과
-- 일치한다는 뜻이다. 여기서는 우선 이 술어를 공리로 도입하자.
-- 
-- Parameter harray : forall (L:list val) (p:loc), hprop.

open SLF.Hprop SLF.Triples

def hheader (n : Int) (p : Nat) : HProp Val := hsingle p (.int n)
def hcell (v : Val) (p : Nat) (i : Int) : HProp Val :=
  hstar (hsingle (p + 1 + i.natAbs) v) (hpure (0 ≤ i))
def hseg : List Val → Nat → Int → HProp Val
  | [], _, _ => hempty
  | x :: xs, p, j => hstar (hcell x p j) (hseg xs p (j + 1))
def harray (xs : List Val) (p : Nat) : HProp Val :=
  hstar (hheader xs.length p) (hseg xs p 0)

-- 
-- (** The primitive operation [val_array_make n v] allocates a fresh array of
--     length [n], with each of its cells containing the value [v]. *)
-- 기본 연산 [val_array_make n v]는 길이가 [n]인 배열을 새로 할당하고 모든 셀에 값 [v]를 넣는다.
-- 
-- Parameter val_array_make : val.
-- 
-- (** The specification of [val_array_make] requires the length [n] to be
--     nonnegative. The output array is described as a list made of [n] copies of
--     the value [v]. This list is built by the utility function
--     [LibList.make (abs n) v], where [abs] converts the integer [n] into a
--     natural number. *)
-- [val_array_make]의 명세에서는 길이 [n]이 0 이상이어야 한다. 결과 배열은 값 [v]를 [n]번 나열한
-- 리스트로 나타낸다. 이 리스트를 만드는 보조 함수가 [LibList.make (abs n) v]다. 여기서 [abs]는
-- 정수 [n]을 자연수로 바꾼다.
-- 
-- Parameter triple_array_make : forall n v,
--   n >= 0 ->
--   triple (val_array_make n v)
--     \[]
--     (funloc p => harray (LibList.make (abs n) v) p).
-- 
-- (** Alternatively, the array produced by [make n v] can be described
--     extensionally, as a list [L] of length [n] such that all its elements are
--     equal to [v]. *)
-- [make n v]가 만든 배열을 외연적으로 기술할 수도 있다. 길이가 [n]이고 모든 원소가 [v]인 리스트
-- [L]이라고 명세하면 된다.
-- 
-- Parameter triple_array_make' : forall n v,
--   n >= 0 ->
--   triple (val_array_make n v)
--     \[]
--     (funloc p => \exists L, harray L p
--                  \* \[n = length L]
--                  \* \[forall i, 0 <= i < n -> LibList.nth (abs i) L = v]).
-- 
-- (** We'll come back shortly afterwards on the benefits of using the first
--     presentation, expressed using [LibList.make]. *)
-- 첫 번째 방식처럼 [LibList.make]를 쓰면 어떤 이점이 있는지는 잠시 뒤에 살펴본다.
-- 
-- (** The operation [val_array_length p] returns the length of the array allocated
--     at location [p]. *)
-- [val_array_length p]는 주소 [p]에 할당된 배열의 길이를 반환한다.
-- 
-- Parameter val_array_length : val.
-- 
-- (** The specification for [val_array_length] expects a heap predicate of the
--     form [harray L p] and asserts that the return value is the length of the
--     logical list [L]. The postcondition repeats [harray L p] to capture the fact
--     that the array is not modified during the operation. *)
-- [val_array_length]의 명세는 [harray L p] 형태의 힙 술어를 요구하며, 반환값이 명세에 쓰인 리스트
-- [L]의 길이와 같다고 보장한다. 사후조건에 [harray L p]를 다시 적는 이유는 이 연산이 배열을 바꾸지
-- 않는다는 것을 나타내기 위해서다.
-- 
-- Parameter triple_array_length : forall L p,
--   triple (val_array_length p)
--     (harray L p)
--     (fun r => \[r = length L] \* harray L p).
-- 
-- (** The operation [val_array_get p i] returns the contents of the [i]-th cell of
--     the array at location [p]. *)
-- [val_array_get p i]는 주소 [p]에 있는 배열에서 [i]번째 셀에 저장된 값을 반환한다.
-- 
-- Parameter val_array_get : val.
-- 
-- (** The specification of [val_array_get] is as follows. The precondition
--     describes the array in the form [harray L p], with a premise that requires
--     the index [i] to be in the valid range, that is, between zero (inclusive)
--     and the length of [L] (exclusive). The postcondition asserts that the result
--     value is the [i]-th element of the list [L], written [nth (abs i) L]. The
--     postcondition again repeats [harray L p] because the array is unchanged. *)
-- [val_array_get]의 사전조건은 배열을 [harray L p]로 나타내고 [i]가 유효한 인덱스여야 한다고
-- 요구한다. 즉, [i]는 0 이상이고 [L]의 길이보다 작아야 한다. 사후조건은 반환값이 리스트 [L]의 [i]번째
-- 원소인 [nth (abs i) L]이라고 명시한다. 배열의 내용이 그대로이므로 사후조건에도 [harray L p]가
-- 들어간다.
-- 
-- Parameter triple_array_get : forall L p i,
--   0 <= i < length L ->
--   triple (val_array_get p i)
--     (harray L p)
--     (fun r => \[r = LibList.nth (abs i) L] \* harray L p).
-- 
-- (** The operation [val_array_set p i v] updates the contents of the [i]-th cell
--     of the array at location [p]. *)
-- [val_array_set p i v]는 주소 [p]에 있는 배열의 [i]번째 셀을 [v]로 갱신한다.
-- 
-- Parameter val_array_set : val.
-- 
-- (** The specification of [val_array_set] admits the same precondition as
--     [val_array_get], with [harray L p] and the constraint [0 <= i < length L].
--     Its postcondition describes the updated array using a predicate of the form
--     [harray L' p], where [L'] corresponds to the update of the [i]-th item of
--     the list [L] with the value [v], written [update (abs i) v L]. *)
-- [val_array_set]의 사전조건은 [val_array_get]과 같다. [harray L p]와 [0 <= i < length L]이
-- 필요하다. 사후조건에서는 갱신한 배열을 [harray L' p]로 나타낸다. 여기서 [L']는 리스트 [L]의 [i]번째
-- 원소를 [v]로 바꾼 결과인 [update (abs i) v L]이다.
-- 
-- Parameter triple_array_set : forall L p i v,
--   0 <= i < length L ->
--   triple (val_array_set p i v)
--     (harray L p)
--     (fun _ => harray (LibList.update (abs i) v L) p).
-- 
-- #[global] Hint Resolve triple_array_get triple_array_set
--                        triple_array_make triple_array_length : triple.
-- 
-- (** Above, we saw two ways of stating the postcondition of the [array_make]
--     operation: either describing the result using a corresponding logical
--     operation, like in [triple_array_make]; or describing the result
--     extensionally by specifying the value of each cell, as in
--     [triple_array_make']. A question of this kind appears not only here for
--     [array_make], but for numerous other operations involving arrays. There is
--     no definite rule, but the following considerations motivate our preference
--     for the first style.
-- 앞서 [array_make] 연산의 사후조건을 두 가지 방식으로 나타냈다. [triple_array_make]처럼 프로그램
-- 연산에 대응하는 논리 연산으로 결과를 기술할 수도 있고, [triple_array_make']처럼 셀마다 어떤 값이
-- 들어가는지 명시해 외연적으로 기술할 수도 있다. [array_make] 외에도 많은 배열 연산에서 같은
-- 선택을 하게 된다. 정해진 규칙은 없지만, 이 책에서 첫 번째 방식을 주로 쓰는 데에는 다음과 같은
-- 이유가 있다.
-- 
--     A first aspect to take into account is that expressing the postcondition in
--     terms of a logical operation like in [triple_array_make] leads to a more
--     concise specification.
-- 첫째, [triple_array_make]처럼 논리 연산으로 사후조건을 쓰면 명세가 짧아진다.
-- 
--     A second aspect to consider is how to reason about a sequence of operations
--     involving arrays. For example, consider the following program fragment.
-- 둘째, 배열 연산을 여러 번 이어서 수행할 때 어떻게 추론할지를 생각해 보자. 다음 프로그램 조각을
-- 예로 들 수 있다.
-- 
-- OCaml:
-- 
--     let t = Array.make n v in
--     t.(i) <- w;
--     t.(j)
-- 
--     When using logical operations, the resulting array may be described as
--     [nth (abs j) (update (abs i) w (make n v))]. If [i <> j], this expression
--     can be simplified by rewriting into [v]. In other words, all the reasoning
--     is carried out by in-place rewriting without involving any hypothesis.
-- 논리 연산을 쓰면 마지막에 배열에서 읽은 값을 [nth (abs j) (update (abs i) w (make n v))]로
-- 나타낼 수 있다. [i <> j]이면 이 식은 다시 쓰기를 통해 [v]로 단순화된다. 별도로 가설을 가져다 쓸
-- 필요 없이 식 자체를 바꿔 쓰는 것만으로 추론이 끝난다.
-- 
--     When using extensional characterization, the operation [Array.make n v] is
--     described as an array [L] such that [nth (abs k) L = v] holds for any valid
--     index [k]. In that same style, the operation [Array.set t i w] would be
--     described as returning an array [L'] such that [nth (abs i) L' = w] and
--     [nth (abs k) L' = nth (abs k) L] for any valid index [k] such that [k <> i].
--     Then, the final value is described as [nth (abs j) L']. To prove this value
--     equal to [v] under the assumption [i <> j], we would need to perform two
--     rewriting steps using each of the two hypotheses: [nth (abs j) L'] is equal
--     to [nth (abs j) L], hence equal to [v].
-- 외연적으로 기술하면 [Array.make n v]의 결과는 모든 유효한 인덱스 [k]에 대해 [nth (abs k) L = v]를
-- 만족하는 배열 [L]이다. 같은 방식으로 [Array.set t i w]의 결과는 [nth (abs i) L' = w]이고,
-- [k <> i]인 모든 유효한 인덱스 [k]에 대해 [nth (abs k) L' = nth (abs k) L]인 배열 [L']이다.
-- 마지막에 읽은 값은 [nth (abs j) L']가 된다. [i <> j]라는 가정 아래 이 값이 [v]임을 보이려면 두
-- 가설을 한 번씩 써야 한다. 먼저 [nth (abs j) L']를 [nth (abs j) L]로 바꿔 쓰고, 다시 [v]로 바꿔
-- 쓴다.
-- 
--     In summary, both approach work. But when a logical function corresponding to
--     the program function can be used, hypotheses are more concise and tend to be
--     better suited for automated simplification by rewriting. Of course, there
--     might be overheads to defining this logical function, but if it already
--     exists in the library of our theorem prover, then the overhead is null. *)
-- 두 방식 모두 쓸 수 있다. 다만 프로그램 함수에 대응하는 논리 함수를 쓰면 가설이 짧아지고 다시
-- 쓰기로 식을 자동 단순화하기도 쉬워진다. 물론 논리 함수를 정의하는 데는 수고가 들 수 있다. 쓰려는
-- 함수가 증명기 라이브러리에 이미 있다면 그 수고도 들지 않는다.
-- 
-- (* ================================================================= *)
-- (** ** Small-Footprint Specifications for Array Operations *)
-- ** 필요한 셀만 다루는 배열 연산 명세
-- 
-- (** The large-footprint specifications presented above are sufficently
--     expressive for verifying sequential programs manipulating arrays, but they
--     are too limited for verifying a parallel program that concurrently updates
--     two independent segments of an array. Indeed, even the verification of
--     certain sequential programs can benefit from the use of smaller-footprint
--     specifications, which require the ownership not of the whole array but only
--     of a specific subset of the array cells.
-- 배열 전체를 다루는 명세만으로도 배열을 조작하는 순차 프로그램을 검증할 수 있다. 하지만 한 배열의
-- 독립된 두 구간을 동시에 갱신하는 병렬 프로그램을 검증하기에는 한계가 있다. 배열 전체가 아니라
-- 특정 셀들에 대한 소유권만 요구하면, 순차 프로그램 중에도 검증이 더 쉬워지는 경우가 있다.
-- 
--     For example, the divide-and-conquer [quicksort] function sorts the elements
--     in a given range of cells. Even though [quicksort] is not a concurrent
--     function, using a small-footprint specification avoids the need to
--     explicitly state the fact that cells of the array outside of the segment
--     targeted by a recursive call remain unmodified.
-- 예를 들어 분할 정복 함수 [quicksort]는 주어진 범위 안의 원소들을 정렬한다. [quicksort]는 순차
-- 함수지만, 해당 구간만 명세하면 재귀 호출이 구간 밖의 셀을 바꾸지 않는다는 사실을 일일이 적을
-- 필요가 없다.
-- 
--     In what follows, we present small-footprint specifications for operating on
--     individual cells and for operating on array segments, then present the proof
--     of quicksort. *)
-- 이제 개별 셀을 다루는 연산과 배열 구간을 다루는 연산에 대해 필요한 메모리만 담은 명세를
-- 살펴보고, 이어서 퀵소트를 증명한다.
-- 
-- (** Small-footprint specifications are expressed using heap predicates for
--     individual array and header cells.
-- 필요한 셀만 다루는 명세에서는 배열의 각 원소 셀과 헤더 셀을 각각 힙 술어로 나타낸다.
-- 
--     The heap predicate [hcell v p i] asserts that the cell at index [i] in the
--     array [p] stores the value [v].
-- 힙 술어 [hcell v p i]는 배열 [p]에서 인덱스 [i]인 셀에 값 [v]가 들어 있다는 뜻이다.
-- 
--     Internally, as explained below, [hcell v p i] can be defined as
--     [(p+1+i) ~~> v], with the [+1] corresponding to the header cell. *)
-- 아래에서 설명하겠지만, [hcell v p i]는 내부적으로 [(p+1+i) ~~> v]로 정의할 수 있다. 주소
-- 계산에서 [+1]은 헤더 셀 한 칸에 해당한다.
-- 
-- Parameter hcell : forall (v:val) (p:loc) (i:int), hprop.
-- 
-- (** The heap predicate [hheader n p] asserts that the header cell of the array
--     at address [p] stores the length [n]. Internally, [hheader n p] can be
--     defined as [p ~~> n]. *)
-- 힙 술어 [hheader n p]는 주소 [p]에 있는 배열의 헤더 셀에 길이 [n]이 들어 있다는 뜻이다.
-- 내부적으로 [hheader n p]를 [p ~~> n]으로 정의할 수 있다.
-- 
-- Parameter hheader : forall (n:int) (p:loc), hprop.
-- 
-- (** To read the length of an array, it is sufficient to provide the heap
--     predicate associated with the header field of that array. In other words,
--     there is no need to have the ownership of any cell of an array for reading
--     its length. *)
-- 배열의 길이를 읽을 때는 헤더 필드의 힙 술어만 있으면 된다. 길이를 알아내기 위해 배열 원소가 들어
-- 있는 셀까지 소유할 필요는 없다.
-- 
-- Parameter triple_array_length_hheader : forall n p,
--   triple (val_array_length p)
--     (hheader n p)
--     (fun r => \[r = (n:int)] \* hheader n p).
-- 
-- (** To read or write in a given array cell, it is sufficient to provide the
--     [hcell] predicate associated with that cell. There is no need to own the
--     header cell or other cells of the array. *)
-- 배열의 특정 셀을 읽거나 쓰려면 그 셀에 해당하는 [hcell] 술어만 있으면 된다. 헤더 셀이나 배열의
-- 다른 셀까지 소유할 필요는 없다.
-- 
-- Parameter triple_array_get_hcell : forall p i v,
--   triple (val_array_get p i)
--     (hcell v p i)
--     (fun r => \[r = v] \* hcell v p i).
-- 
-- Parameter triple_array_set_hcell : forall p i v w,
--   triple (val_array_set p i v)
--     (hcell w p i)
--     (fun _ => hcell v p i).
-- 
-- (** Note: technically, an ML runtime performs bound checks on [get] and [set]
--     operations, to ensure that the indices provided fall within the array. These
--     bound-checks operations do involve a read to the header field. Thus, it may
--     appear that the header cell ought to be involved in the specification of
--     [get] and [set]. However, providing the [hheader] predicate is not actually
--     required for verifying the correctness a program. If one wanted to formally
--     verify a _runtime system_, on the other hand, one would argue instead that
--     headers are read-only cells, and that the access permissions over such cells
--     can be "divided" among the client code and the runtime system. The
--     realization of this "division" mechanism is based on the use of "fractional
--     permissions", a Separation Logic concept that is just beyond the scope of
--     the present course. *)
-- 엄밀히 말하면 ML 런타임은 [get]과 [set]을 실행할 때 주어진 인덱스가 배열 범위 안에 있는지
-- 검사한다. 이때 헤더 필드를 읽으므로 [get]과 [set]의 명세에도 헤더 셀이 필요해 보일 수 있다.
-- 하지만 프로그램의 정확성을 검증할 때는 [hheader] 술어를 제공할 필요가 없다. _런타임 시스템
-- 자체_를 형식적으로 검증한다면 헤더를 읽기 전용 셀로 보고, 클라이언트 코드와 런타임이 이 셀에
-- 대한 접근 권한을 나누어 가진다고 설명할 수 있다. 이렇게 권한을 나누는 데에는 분리 논리의 ‘분수
-- 권한(fractional permissions)’이라는 개념을 쓴다. 이 개념은 이 강의의 범위를 조금 벗어난다.
-- 
-- (* ================================================================= *)
-- (** ** Heap Predicate for Array Segments *)
-- ** 배열 구간을 나타내는 힙 술어
-- 
-- (** So far, we have presented small-footprint specifications expressed in terms
--     of [hheader] and [hcell]. But the creation of an array via
--     [val_array_make n v] produces a heap predicate of the form [harray L p].
--     Thus, it remains to explain how to convert an [harray] predicate into the
--     separating conjunction of an [hheader] predicate and a set of [hcell]
--     predicates. *)
-- 지금까지는 [hheader]와 [hcell]로 각 연산에 필요한 최소 메모리 영역을 명세했다. 그런데
-- [val_array_make n v]로 배열을 생성하면 [harray L p] 형태의 힙 술어를 얻는다. 따라서 [harray]를
-- [hheader] 하나와 여러 [hcell]을 분리 논리곱으로 연결한 형태로 바꾸는 방법을 살펴볼 필요가 있다.
-- 
-- (** The auxiliary predicate [hseg L p j] describes an "array segment": it
--     describes the iterated separating conjunction of the predicate [hcell] over
--     a set of consecutive cells starting at index [j], with elements described by
--     the list [L]. For example, [hseg (x0::x1::x2::nil) p j] corresponds to
--     [hcell x0 p (j+0) \* hcell x1 p (j+1) \* hcell x2 p (j+2)]. Internally, this
--     corresponds to the cells at address [p+1+j], [p+2+j], and [p+3+j], skipping
--     the header cell located at address [p+j]. *)
-- 보조 술어 [hseg L p j]는 ‘배열 구간’을 나타낸다. 인덱스 [j]부터 연속한 각 셀에 [hcell]을
-- 적용하고 이를 분리 논리곱으로 연결한 것이다. 셀에 담긴 원소는 리스트 [L]이 나타낸다. 예를 들어
-- [hseg (x0::x1::x2::nil) p j]는 [hcell x0 p (j+0) \* hcell x1 p (j+1) \* hcell x2 p (j+2)]에
-- 해당한다. 내부적으로는 주소 [p+j]에 있는 헤더 셀을 건너뛴 뒤 주소 [p+1+j], [p+2+j], [p+3+j]의
-- 셀을 가리킨다.
-- 
-- Fixpoint hseg (L:list val) (p:loc) (j:int) : hprop :=
--   match L with
--   | nil => \[]
--   | x::L' => (hcell x p j) \* (hseg L' p (j+1))
--   end.
-- 
-- (** If the list [L] is empty, then [hseg nil p j] is equivalent to the empty
--     heap predicate. In particular, it does not assert that [j] is a valid index
--     in the array. (The proofs of this lemma and the following one appear further
--     in the file.) *)
-- 리스트 [L]이 비어 있으면 [hseg nil p j]는 빈 힙 술어와 동치다. 이 술어만으로는 [j]가 배열에서
-- 유효한 인덱스라고 할 수 없다. 이 보조정리와 다음 보조정리의 증명은 파일 뒷부분에 나온다.
-- 
-- Parameter hseg_nil : forall p j,
--   hseg nil p j = \[].
-- 
-- (** If the list [L] is a singleton, then [hseg (v::nil) p j] is equivalent to
--     [hcell v p j]. *)
-- 리스트 [L]의 원소가 하나뿐이면 [hseg (v::nil) p j]는 [hcell v p j]와 동치다.
-- 
-- Parameter hseg_one : forall v p j,
--   hseg (v::nil) p j = hcell v p j.
-- 
-- (** A key result captures how a range of consecutive cells may be split in two
--     parts. Concretely, a heap predicate describing a segment with elements
--     [(L1++L2)] can be split into a predicate describing a first segment with
--     elements [L1] and another predicate describing a second segment with
--     elements [L2]. The two parts can be merged back into the original form at
--     any time, as captured by the equality symbol in the statement below. *)
-- 연속한 셀 구간을 두 부분으로 나누는 방법을 보여 주는 정리가 있다. 원소가 [(L1++L2)]인 구간의 힙
-- 술어를 앞쪽 [L1] 구간의 술어와 뒤쪽 [L2] 구간의 술어로 나눌 수 있다. 아래 명제에 등호를 쓴 것은
-- 언제든 두 부분을 원래 형태로 합칠 수도 있다는 뜻이다.
-- 
-- Parameter hseg_app : forall p j L1 L2,
--     hseg (L1 ++ L2) p j
--   = hseg L1 p j \* hseg L2 p (j + length L1).
-- 
-- (** For verifying programs, two corollaries are convenient. The lemma
--     [hseg_cons] isolates the first cell of a segment, whereas the lemma
--     [hseg_last] isolates the last cell of a segment. *)
-- 프로그램을 검증할 때는 여기서 나오는 두 따름정리가 유용하다. [hseg_cons]는 구간의 첫 번째 셀을,
-- [hseg_last]는 마지막 셀을 분리한다.
-- 
-- Lemma hseg_cons : forall v p j L,
--   hseg (v::L) p j = hcell v p j \* hseg L p (j+1).
-- Proof using. auto. Qed.

theorem hseg_cons (x : Val) (xs : List Val) (p : Nat) (j : Int) :
    hseg (x :: xs) p j = hstar (hcell x p j) (hseg xs p (j + 1)) := rfl

-- 
-- Lemma hseg_last : forall v p j L,
--   hseg (L&v) p j = hseg L p j \* hcell v p (j+length L).
-- Proof using. intros. rewrite hseg_app. rewrite hseg_cons, hseg_nil. xsimpl. Qed.

theorem hseg_app (xs ys : List Val) (p : Nat) (j : Int) :
    hseg (xs ++ ys) p j = hstar (hseg xs p j) (hseg ys p (j + xs.length)) := by
  induction xs generalizing j with
  | nil => simp [hseg, hstar_hempty_l]
  | cons x xs ih =>
    have shift : j + 1 + (xs.length : Int) = j + ((x :: xs).length : Int) := by
      simp only [List.length_cons]
      omega
    simp only [List.cons_append, hseg, hstar_assoc, ih, shift]

theorem hseg_last (v : Val) (p : Nat) (j : Int) (xs : List Val) :
    hseg (xs ++ [v]) p j = hstar (hseg xs p j) (hcell v p (j + xs.length)) := by
  rw [hseg_app]
  simp [hseg, hstar_hempty_r]

-- 
-- (** These two corollaries themselves admit additional reformulations that help
--     merge back the isolated head and tail cells. *)
-- 이 두 따름정리를 조금 바꾸어 쓰면 따로 떼어 낸 첫 셀이나 끝 셀을 나머지 구간에 다시 합치기 쉽다.
-- 
-- (** Their statements do not constraint the offsets to be syntactically of the
--     form [j + 1] or [j + length L1], but instead introduce arithmetic equalities
--     that the tactic [math] can generally handle. *)
-- 이렇게 바꾼 명제에서는 오프셋이 문법적으로 정확히 [j + 1]이나 [j + length L1] 꼴일 필요가 없다.
-- 그 대신 오프셋이 그 식과 같다는 산술 등식을 전제로 둔다. 대개 [math] 전술로 이 등식을 증명할 수
-- 있다.
-- 
-- Lemma hseg_cons_r : forall L v p j1 j2,
--   j2 = j1 + 1 ->
--   hcell v p j1 \* hseg L p j2 ==> hseg (v::L) p j1.
-- Proof using. intros. subst. rewrite* hseg_cons. Qed.

theorem hseg_cons_r (xs : List Val) (v : Val) (p : Nat) (j₁ j₂ : Int) (e : j₂ = j₁ + 1) :
    SLF.Himpl.himpl (hstar (hcell v p j₁) (hseg xs p j₂)) (hseg (v :: xs) p j₁) := by
  subst j₂
  exact SLF.Himpl.himpl_refl _

-- 
-- Lemma hseg_app_r : forall p L1 L2 j1 j2,
--   j2 = j1 + length L1 ->
--   hseg L1 p j1 \* hseg L2 p j2 ==> hseg (L1 ++ L2) p j1.
-- Proof using. intros. subst. rewrite* hseg_app. Qed.

theorem hseg_app_r (p : Nat) (xs ys : List Val) (j₁ j₂ : Int) (e : j₂ = j₁ + xs.length) :
    SLF.Himpl.himpl (hstar (hseg xs p j₁) (hseg ys p j₂)) (hseg (xs ++ ys) p j₁) := by
  rw [e, hseg_app]
  exact SLF.Himpl.himpl_refl _

-- 
-- Lemma hseg_last_r : forall v p j L j',
--   j' = (j+length L) ->
--   hseg L p j \* hcell v p j' ==> hseg (L&v) p j.
-- Proof using. intros. subst. rewrite* hseg_last. Qed.

theorem hseg_last_r (v : Val) (p : Nat) (j : Int) (xs : List Val) (j' : Int) (e : j' = j + xs.length) :
    SLF.Himpl.himpl (hstar (hseg xs p j) (hcell v p j')) (hseg (xs ++ [v]) p j) := by
  rw [e, hseg_last]
  exact SLF.Himpl.himpl_refl _

-- 
-- (* ================================================================= *)
-- (** ** Derived Segment-Based Specifications for Array Operations *)
-- ** 구간 술어에서 유도한 배열 연산 명세
-- 
-- (** For reasoning about programs that operate over array segments, such as
--     [quicksort], it is convenient to specify the functions [make], [length],
--     [get] and [set] exclusively in terms of [hheader] and [hseg]. The lemma
--     [triple_array_length_header], already stated earlier, specifies [length] in
--     terms of [hheader]. For the other operations, we consider the following
--     derived specifications. *)
-- [quicksort]처럼 배열 구간을 다루는 프로그램을 추론할 때는 [make], [length], [get], [set]을
-- [hheader]와 [hseg]만으로 명세하면 편리하다. 앞서 제시한 [triple_array_length_header]는 [hheader]로
-- [length]를 명세한다. 나머지 연산에는 아래와 같이 유도한 명세를 사용한다.
-- 
--  Parameter triple_array_make_hseg : forall n v,
--   n >= 0 ->
--   triple (val_array_make n v)
--     \[]
--     (funloc p => hheader (abs n) p \* hseg (LibList.make (abs n) v) p 0).
-- 
-- Parameter triple_array_get_hseg : forall L p i j,
--   0 <= i - j < length L ->
--   triple (val_array_get p i)
--     (hseg L p j)
--     (fun r => \[r = LibList.nth (abs (i-j)) L] \* hseg L p j).
-- 
-- Parameter triple_array_set_hseg : forall L p i j v,
--   0 <= i - j < length L ->
--   triple (val_array_set p i v)
--     (hseg L p j)
--     (fun _ => hseg (LibList.update (abs (i-j)) v L) p j).
-- 
-- (* ================================================================= *)
-- (** ** Verification of the Safety of QuickSort *)
-- ** 퀵 정렬의 안전성 검증
-- 
-- Module QuickSort.
-- Export NotationForVariables.
-- 
-- (** Let us illustrate the benefits of these segment-based specifications by
--     reasoning about the divide-and-conquer [quicksort] function. For simplicity,
--     let us consider an array that stores integer values. The implementation of
--     quicksort is standard, using an auxiliary [pivot] function. The operation
--     [pivot p i n] processes the segment of array [p] that starts at index [i]
--     and is made of [n] elements. It first chooses an arbitrary element from that
--     segment as pivot. It then reorders the elements from the segment, separating
--     the values less than or equal to the pivot value from the values greater
--     than the pivot value. It returns the index at which the pivot value ends up
--     being stored in the segment.
-- 분할 정복 방식의 [quicksort] 함수를 검증하면서 구간 명세가 어떻게 쓰이는지 살펴보자. 간단히 하기
-- 위해 배열에는 정수만 저장한다고 하자. 퀵 정렬은 표준적인 방식으로 구현하며, 보조 함수 [pivot]을
-- 사용한다. [pivot p i n]은 배열 [p]에서 인덱스 [i]부터 원소 [n]개로 이루어진 구간을 처리한다.
-- 먼저 구간 안에서 임의의 원소를 피벗으로 고른다. 이어서 피벗 이하인 값과 피벗보다 큰 값이
-- 나뉘도록 구간의 원소를 재배열한 뒤, 피벗이 최종적으로 저장된 인덱스를 반환한다.
-- 
--     OCaml:
-- 
--   let pivot p i n = ...
-- 여기서 let pivot p i n = ...는 pivot의 구현을 생략하고 인자 p, i, n만 표시한 것이다.
--     (* [pivot] modifies an array [p], and returns the index [j] of a pivot
--        value [x], with [j] in the range [i <= j < i+n], such that elements
--        in the range [i .. j-1] are smaller than or equal to [x], and elements
--        in the range [j+1 .. i+n-1] are greater than [x]. *)
-- [pivot]은 배열 [p]를 수정하고 피벗 값 [x]가 놓인 인덱스 [j]를 반환한다. 이때 [i <= j < i+n]이며,
-- [i .. j-1]의 원소는 모두 [x] 이하이고 [j+1 .. i+n-1]의 원소는 모두 [x]보다 크다.
-- 
--   (* [quicksort] sorts an array [p] on the range of indices [i .. i+n-1]. *)
-- [quicksort]는 배열 [p]에서 인덱스 [i .. i+n-1]에 해당하는 구간을 정렬한다.
--   let rec quicksort p i n =
--     if n > 1 then begin
--       let j = pivot p i n in
--       let n1 = j - i in
--       quicksort p i n1;
--       quicksort p (j+1) (n-n1-1)
--     end
-- 재귀 함수 quicksort p i n은 n > 1일 때만 구간을 나눈다. pivot p i n이 반환한 위치를 j라 하고 n1
-- = j - i로 놓은 뒤, quicksort p i n1과 quicksort p (j+1) (n-n1-1)을 차례로 호출한다.
-- *)
-- 
-- (** As a warm-up before establishing the full functional correctness of
--     [quicksort], we begin by establishing its safety and termination. The core
--     of this argument is proving that every array access is valid, through the
--     use of array-segment specifications. The safety proof captures the essence
--     of the ownership reasoning at play, including the framing process over
--     recursive calls. In the "More Details" section, we generalize the proof to
--     show that [quicksort] also correctly sorts its input array. *)
-- [quicksort]의 기능적 정확성 전체를 증명하기에 앞서 안전성과 종료성을 먼저 증명하자. 핵심은 배열
-- 구간 명세를 이용해 모든 배열 접근이 유효함을 보이는 것이다. 이 안전성 증명을 따라가면 각 재귀
-- 호출에서 건드리지 않는 부분을 프레임 규칙으로 처리하는 과정 등 소유권 추론의 요점을 볼 수 있다.
-- ‘자세히 살펴보기’ 절에서는 이 증명을 확장해 [quicksort]가 입력 배열을 올바르게 정렬한다는 것까지
-- 보인다.
-- 
-- (** First, [pivot].
-- 먼저 [pivot]을 살펴보자.
-- 
--     Its safety specification asserts that [pivot p i n] operates on a range of
--     size [n], starting at index [i] of the array [p]. This range is described in
--     the precondition by a list [L], and in the postcondition by a list [L'].
--     This list [L'] decomposes as [L1 ++ x :: L2], where [x] denotes the pivot
--     value. *)
-- 안전성 명세에 따르면 [pivot p i n]은 배열 [p]에서 인덱스 [i]부터 크기가 [n]인 구간을 다룬다. 이
-- 구간의 내용은 사전조건에서 리스트 [L]로, 사후조건에서 리스트 [L']로 나타낸다. [L']는
-- [L1 ++ x :: L2]로 분해할 수 있으며, 여기서 [x]가 피벗 값이다.
-- 
-- (** In the full correctness proof, we will further assert that [L1] contains
--     only values smaller than [x] and [L2] only values at least as large as [x],
--     but for establishing safety these assertions are not needed. *)
-- 전체 정확성을 증명할 때는 [L1]에는 [x]보다 작은 값만 있고 [L2]에는 [x] 이상인 값만 있다는 조건도
-- 둔다. 안전성을 증명하는 데에는 이 조건들이 필요하지 않다.
-- 
-- Parameter val_pivot : val.
-- 
-- Parameter triple_pivot_safety : forall p i n L,
--   n = length L ->
--   n >= 1 ->
--   triple (val_pivot p i n)
--     (hseg L p i)
--     (fun r => \exists (j:int), \[r = val_int j] \*
--               \exists (x:int) (L' L1 L2:list val), hseg L' p i \* \[
--                   length L' = length L
--                /\ L' = L1 ++ val_int x :: L2
--                /\ j - i = length L1 ]).
-- 
-- (** Now, the recursive function [quicksort p i n] sorts an segment of length
--     [n], starting at index [i], in the array [p]. *)
-- 이제 재귀 함수 [quicksort p i n]은 배열 [p]에서 인덱스 [i]부터 길이 [n]인 구간을 정렬한다.
-- 
-- Definition val_quicksort : val :=
--   <{ fix 'f 'p 'i 'n =>
--        let 'b = 'n > 1 in
--        if 'b then
--          let 'j = val_pivot 'p 'i 'n in
--          let 'n1 = 'j - 'i in
--          'f 'p 'i 'n1;
--          let 'i2 = 'j + 1 in
--          let 'n3 = 'n - 'n1 in
--          let 'n2 = 'n3 - 1 in
--          'f 'p 'i2 'n2
--        end }>.

def val_quicksort (pivot : Val) : Val :=
  (.fix "f" "p"
    (.fn "i"
      (.fn "n"
        (.letE "b" (binary .gt (.var "n") (.val (.int 1)))
          (.ite (.var "b")
            (.letE "j" (callArgs (.val pivot) [(.var "p"), (.var "i"), (.var "n")])
              (.letE "n1" (binary .sub (.var "j") (.var "i"))
                (.seq (callArgs (.var "f") [(.var "p"), (.var "i"), (.var "n1")])
                  (.letE "i2" (binary .add (.var "j") (.val (.int 1)))
                    (.letE "n3" (binary .sub (.var "n") (.var "n1"))
                      (.letE "n2" (binary .sub (.var "n3") (.val (.int 1)))
                        (callArgs (.var "f") [(.var "p"), (.var "i2"), (.var "n2")])))))))
            (.val .unit))))))

-- 
-- (** **** Exercise: 4 stars, standard, especially useful (triple_quicksort_safety)
-- **** 연습문제: 별 4개, 표준, 특히 유용 (triple_quicksort_safety)
-- 
--     Prove that [quicksort] operates on the targeted array segment without
--     interfering with the other cells of the array. This property is captured by
--     the specification shown below. Hint: use [xapp triple_pivot_safety] to
--     reason about the call to [pivot]. *)
-- [quicksort]가 배열의 지정된 구간에서만 동작하고 다른 셀에는 영향을 주지 않음을 증명하라. 이
-- 성질은 아래 명세에 표현되어 있다. [pivot] 호출을 추론할 때 [xapp triple_pivot_safety]를 사용하면
-- 된다.
-- 
-- Lemma triple_quicksort_safety : forall p i n L,
--   n = length L ->
--   i >= 0 ->
--   triple (val_quicksort p i n)
--     (hseg L p i)
--     (fun _ => \exists L', \[length L' = length L] \* hseg L' p i).
-- Proof using.
--   introv Hn Hi. gen i L. induction_wf IH: (downto 0) n. intros.
--  (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * More Details *)
-- * 더 알아보기
-- 
-- (* ================================================================= *)
-- (** ** Formalization of Sorted Lists *)
-- ** 정렬된 리스트의 형식화
-- 
-- Section SortedLists.
-- 
-- (** To refine the above safety proof into a functional correctness proof, we
--     first need to formalize the notations of permutation and sortedness.
-- 앞의 안전성 증명을 기능적 정확성 증명으로 확장하려면 먼저 순열과 정렬의 개념을 형식화해야 한다.
-- 
--     The predicate [permut L L'] asserts that [L'] is a permutation of [L]. *)
-- 술어 [permut L L']는 [L']가 [L]의 순열이라는 뜻이다.
-- 
-- Inductive permut (A:Type) : list A -> list A -> Prop :=
--   | permut_mid : forall L1 L2 L3 L4,
--       permut (L1 ++ L2 ++ L3 ++ L4) (L1 ++ L3 ++ L2 ++ L4)
--   | permut_trans : forall L3 L1 L2,
--       permut L1 L2 ->
--       permut L2 L3 ->
--       permut L1 L3.

inductive Permut {α : Type} : List α → List α → Prop where
  | mid (a b c d : List α) : Permut (a ++ b ++ c ++ d) (a ++ c ++ b ++ d)
  | trans {a b c} : Permut a b → Permut b c → Permut a c

-- 
-- (** The predicate [permut] is reflexive and symmetric. *)
-- 술어 [permut]는 반사성과 대칭성을 만족한다.
-- 
-- Lemma permut_refl : forall A (L:list A),
--   permut L L.
-- Proof using. intros. applys permut_mid (@nil A) (@nil A) (@nil A) L. Qed.

theorem permut_refl (xs : List α) : Permut xs xs := by
  simpa using (Permut.mid ([] : List α) [] [] xs)

-- 
-- Lemma permut_sym : forall A (L1 L2: list A),
--   permut L1 L2 ->
--   permut L2 L1.
-- Proof using.
--   introv M. induction M.
--   { applys* permut_mid. }
--   { applys* permut_trans IHM2. }
-- Qed.

theorem permut_sym {xs ys : List α} (h : Permut xs ys) : Permut ys xs := by
  induction h with
  | mid a b c d => exact Permut.mid a c b d
  | trans _ _ ih₁ ih₂ => exact Permut.trans ih₂ ih₁

-- 
-- #[local] Hint Resolve permut_refl.
-- 
-- (** If [L'] is a permutation of [L], then it has the same length as [L]. *)
-- [L']가 [L]의 순열이면 [L']와 [L]의 길이는 같다.
-- 
-- Lemma permut_length : forall A (L L':list A),
--   permut L L' ->
--   length L = length L'.
-- Proof using. introv M. induction M; rew_list in *; try math. Qed.

theorem permut_length {xs ys : List α} (h : Permut xs ys) : xs.length = ys.length := by
  induction h with
  | mid a b c d => simp only [List.length_append]; omega
  | trans _ _ ih₁ ih₂ => exact ih₁.trans ih₂

-- 
-- (** If [L1'] is a permutation of [L1] and [L2'] is a permutation of [L2], then
--     [L1' ++ L2'] is a permutation of [L1 ++ L2]. *)
-- [L1']가 [L1]의 순열이고 [L2']가 [L2]의 순열이면 [L1' ++ L2']는 [L1 ++ L2]의 순열이다.
-- 
-- Lemma permut_app : forall A (L1 L2 L1' L2':list A),
--   permut L1 L1' ->
--   permut L2 L2' ->
--   permut (L1 ++ L2) (L1' ++ L2').
-- Proof using.
--   introv M1 M2. applys permut_trans (L1' ++ L2).
--   { clear M2. induction M1.
--     { rew_list. applys permut_mid. }
--     { applys* permut_trans IHM1_2. } }
--   { clear M1. induction M2.
--     { repeat rewrite <- (app_assoc L1'). applys permut_mid. }
--     { applys* permut_trans IHM2_2. } }
-- Qed.

private theorem permut_append_left (as : List α) {xs ys : List α} (h : Permut xs ys) :
    Permut (as ++ xs) (as ++ ys) := by
  induction h with
  | mid a b c d => simpa only [List.append_assoc] using Permut.mid (as ++ a) b c d
  | trans _ _ ih₁ ih₂ => exact .trans ih₁ ih₂

private theorem permut_append_right (as : List α) {xs ys : List α} (h : Permut xs ys) :
    Permut (xs ++ as) (ys ++ as) := by
  induction h with
  | mid a b c d => simpa only [List.append_assoc] using Permut.mid a b c (d ++ as)
  | trans _ _ ih₁ ih₂ => exact .trans ih₁ ih₂

theorem permut_app {xs xs' ys ys' : List α} (hx : Permut xs xs') (hy : Permut ys ys') :
    Permut (xs ++ ys) (xs' ++ ys') := .trans (permut_append_right ys hx) (permut_append_left xs' hy)

-- 
-- (** Useful corollaries for [cons] and [last]: *)
-- [cons]와 [last]에 대해서도 다음 따름정리를 얻을 수 있다.
-- 
-- Lemma permut_cons : forall A (x:A) L1 L1',
--   permut L1 L1' ->
--   permut (x :: L1) (x :: L1').
-- Proof using. intros. applys* permut_app (x::nil) L1 (x::nil) L1'. Qed.

theorem permut_cons (x : α) {xs ys : List α} (h : Permut xs ys) : Permut (x :: xs) (x :: ys) :=
  permut_append_left [x] h

-- 
-- Lemma permut_last : forall A (x:A) L1 L1',
--   permut L1 L1' ->
--   permut (L1 & x) (L1' & x).
-- Proof using. intros. applys* permut_app L1 (x::nil) L1' (x::nil). Qed.

theorem permut_last (x : α) {xs ys : List α} (h : Permut xs ys) :
    Permut (xs ++ [x]) (ys ++ [x]) := permut_append_right [x] h

-- 
-- (** Swapping of consecutive elements or moving the first element to the last
--     position yield valid permutations. *)
-- 이웃한 두 원소를 맞바꾸거나 첫 번째 원소를 맨 뒤로 옮겨도 원래 리스트의 순열이 된다.
-- 
-- Lemma permut_swap_first_two : forall A (x y : A) (L:list A),
--   permut (x :: y :: L) (y :: x :: L).
-- Proof using.
--   intros. applys permut_mid (@nil A) (x::nil) (y::nil) L.
-- Qed.

theorem permut_swap_first_two (x y : α) (xs : List α) : Permut (x :: y :: xs) (y :: x :: xs) :=
  Permut.mid [] [x] [y] xs

-- 
-- Lemma permut_swap_first_last : forall A (x : A) (L:list A),
--   permut (x::L) (L&x).
-- Proof using.
--   intros. applys_eq (>> permut_mid (@nil A) (x::nil) L (@nil A)). rew_list*.
-- Qed.

theorem permut_swap_first_last (x : α) (xs : List α) : Permut (x :: xs) (xs ++ [x]) := by
  simpa using Permut.mid [] [x] xs []

-- 
-- (** If a property [P] holds for all elements of a list [L], it also holds for
--     all the elements of any permutation of [L]. *)
-- 리스트 [L]의 모든 원소에서 성질 [P]가 성립하면 [L]의 어떤 순열을 택하더라도 모든 원소에서 같은
-- 성질이 성립한다.
-- 
-- Lemma permut_Forall : forall A (P:A->Prop) L L',
--   Forall P L ->
--   permut L L' ->
--   Forall P L'.
-- Proof using.
--   introv N M. gen N. induction M; intros; auto.
--   { repeat rewrite Forall_app_eq in *. autos*. }
-- Qed.

theorem permut_Forall (P : α → Prop) {xs ys : List α} (hx : ∀ x ∈ xs, P x) (h : Permut xs ys) :
    ∀ x ∈ ys, P x := by
  induction h with
  | mid a b c d =>
    intro x hmem
    apply hx x
    simp only [List.mem_append] at hmem ⊢
    grind
  | trans _ _ ih₁ ih₂ => exact ih₂ (ih₁ hx)

-- 
-- (** The predicate [sorted L] asserts that [L] is a sorted list of integers. *)
-- 술어 [sorted L]은 [L]이 정렬된 정수 리스트라는 뜻이다.
-- 
-- Inductive sorted : list int -> Prop :=
--   | sorted_nil :
--      sorted nil
--   | sorted_one : forall x,
--      sorted (x :: nil)
--   | sorted_cons : forall x y L,
--      x <= y ->
--      sorted (y :: L) ->
--      sorted (x :: y :: L).

inductive Sorted : List Int → Prop where
  | nil : Sorted []
  | one (x) : Sorted [x]
  | cons {x y xs} : x ≤ y → Sorted (y :: xs) → Sorted (x :: y :: xs)

-- 
-- (** The proposition [list_of_gt x L] asserts that all elements in [L] are
--     greater than [x]. Symmetrically, the proposition [list_of_le x L] asserts
--     that all elements in [L] is no greater than [x]. *)
-- 명제 [list_of_gt x L]은 [L]의 모든 원소가 [x]보다 크다는 뜻이다. 이와 짝을 이루는
-- [list_of_le x L]은 [L]의 모든 원소가 [x] 이하라는 뜻이다.
-- 
-- Definition list_of_gt (x:int) (L:list int) : Prop :=
--   Forall (fun y => y > x) L.

def list_of_gt (x : Int) (xs : List Int) := ∀ y ∈ xs, y > x

-- 
-- Definition list_of_le (x:int) (L:list int) : Prop :=
--   Forall (fun y => y <= x) L.

def list_of_le (x : Int) (xs : List Int) := ∀ y ∈ xs, y ≤ x

-- 
-- (** Two key lemmas for verifying sorting algorithms are stated below.
-- 정렬 알고리즘을 검증할 때 중요한 두 보조정리를 아래에 제시한다.
-- 
--     First, if [L] is sorted, then adding an element [x] no greater than elements
--     in [L] to the front of [L] yields a sorted list. *)
-- 첫째, [L]이 정렬되어 있고 [x]가 [L]의 모든 원소 이하라면 [L] 맨 앞에 [x]를 붙여도 정렬된
-- 리스트가 된다.
-- 
-- Lemma sorted_cons_gt : forall x L,
--   list_of_gt x L ->
--   sorted L ->
--   sorted (x :: L).
-- Proof using.
--   introv N M. destruct L as [|].
--   { applys sorted_one. }
--   { lets (Hv&_): Forall_cons_inv N. applys* sorted_cons. math. }
-- Qed.

theorem sorted_cons_gt (x : Int) (xs : List Int) (gt : list_of_gt x xs) (hs : Sorted xs) :
    Sorted (x :: xs) := by
  cases xs with
  | nil => exact .one x
  | cons y ys => exact .cons (Int.le_of_lt (gt y (by simp))) hs

-- 
-- (** Second, if [L1] is a sorted list, [x] is no less than the elements in [L1],
--     and [x::L2] is a sorted list, then [L1 ++ x :: L2] is sorted. *)
-- 둘째, [L1]이 정렬된 리스트이고 [x]가 [L1]의 모든 원소 이상이며 [x::L2]가 정렬되어 있다면
-- [L1 ++ x :: L2]도 정렬되어 있다.
-- 
-- Lemma sorted_app_le : forall x L1 L2,
--   list_of_le x L1 ->
--   sorted L1 ->
--   sorted (x :: L2) ->
--   sorted (L1 ++ x :: L2).
-- Proof using.
--   introv N M1 M2. induction M1; rew_list in *. { auto. }
--   { lets (Hv&_): Forall_cons_inv N. applys* sorted_cons. }
--   { lets (_&N'): Forall_cons_inv N. applys* sorted_cons. }
-- Qed.

theorem sorted_app_le (x : Int) (xs ys : List Int) (hle : list_of_le x xs) (hs : Sorted xs)
    (ht : Sorted (x :: ys)) : Sorted (xs ++ x :: ys) := by
  induction hs with
  | nil => exact ht
  | one a => exact .cons (hle a (by simp)) ht
  | @cons a b bs hab _ ih =>
    exact .cons hab (ih (fun y hy => hle y (List.mem_cons_of_mem _ hy)))

-- 
-- End SortedLists.
-- 
-- (* ================================================================= *)
-- (** ** Formalization of Arrays of Integer Values *)
-- ** 정수 값을 담은 배열의 형식화
-- 
-- (** To specify [quicksort] and other functions manipulating lists of integers,
--     it is useful to introduce a conversion function [vals_int], which converts a
--     list of integers (type [list int]) into a list of values (type [list val]).
-- [quicksort]처럼 정수 리스트를 다루는 함수의 명세를 작성할 때는 변환 함수 [vals_int]가 유용하다.
-- 이 함수는 정수 리스트([list int] 타입)를 값 리스트([list val] 타입)로 바꾼다.
-- 
--     In particular, [hseg (vals_int L) p i] describes an array segment containing
--     integer values. *)
-- 특히 [hseg (vals_int L) p i]는 정수 값을 담은 배열 구간을 나타낸다.
-- 
-- Definition vals_int (L:list int) : list val :=
--   LibList.map val_int L.

def vals_int (xs : List Int) := xs.map Val.int

-- 
-- (** To ease the reasoning about [vals_int], we add the rewriting rules, stated
--     below, to the tactics [rew_list] and [rew_listx]. These tactics perform
--     normalization by means of Rocq's [autorewrite] tactic. In an ideal world, we
--     would use a single tactic [rew_list] to handle all rewriting rules related
--     to lists. Unfortunately, [autorewrite] is undesirably slow when handling a
--     large the data base of rewriting rules. The TLC library therefore relies on
--     a 2-layer design: the tactic [rew_list] covers only the most frequently used
--     rewriting rules, whereas the tactic [rew_listx] is slower but covers all
--     rewriting rules. *)
-- [vals_int]를 다루기 쉽도록 아래 재작성 규칙을 [rew_list]와 [rew_listx] 전술에 추가한다. 두 전술
-- 모두 Rocq의 [autorewrite]로 식을 정규화한다. 이상적으로는 리스트에 관한 모든 재작성 규칙을
-- [rew_list] 하나로 처리하고 싶지만, 규칙 데이터베이스가 커지면 [autorewrite]가 지나치게 느려진다.
-- 그래서 TLC 라이브러리는 두 단계로 나눈다. [rew_list]는 가장 자주 쓰는 규칙만 적용하고,
-- [rew_listx]는 더 느리지만 모든 규칙을 적용한다.
-- 
-- Lemma vals_int_nil :
--   vals_int nil = nil.
-- Proof using. intros. unfold vals_int. rew_listx*. Qed.

theorem vals_int_nil : vals_int [] = [] := rfl

-- 
-- Lemma vals_int_cons : forall x L,
--   vals_int (x :: L) = val_int x :: vals_int L.
-- Proof using. intros. unfold vals_int. rew_listx*. Qed.

theorem vals_int_cons (x : Int) (xs) : vals_int (x :: xs) = Val.int x :: vals_int xs := rfl

-- 
-- Lemma vals_int_app : forall L1 L2,
--   vals_int (L1 ++ L2) = vals_int L1 ++ vals_int L2.
-- Proof using. intros. unfold vals_int. rew_listx*. Qed.

theorem vals_int_app (xs ys : List Int) : vals_int (xs ++ ys) = vals_int xs ++ vals_int ys := by simp [vals_int]

-- 
-- Lemma vals_int_last : forall x L,
--   vals_int (L & x) = vals_int L & val_int x.
-- Proof using. intros. unfold vals_int. rew_listx*. Qed.

theorem vals_int_last (x : Int) (xs : List Int) : vals_int (xs ++ [x]) = vals_int xs ++ [.int x] :=
  vals_int_app xs [x]

-- 
-- Lemma length_vals_int : forall L,
--   length (vals_int L) = length L.
-- Proof using. intros. unfold vals_int. rew_listx*. Qed.

theorem length_vals_int (xs : List Int) : (vals_int xs).length = xs.length := by simp [vals_int]

-- 
-- #[export] Hint Rewrite vals_int_nil vals_int_cons vals_int_app
--     vals_int_last length_vals_int : rew_list.
-- #[export] Hint Rewrite vals_int_nil vals_int_cons vals_int_app
--     vals_int_last length_vals_int : rew_listx.
-- 
-- (* ================================================================= *)
-- (** ** Functional Correctness of Quicksort *)
-- ** 퀵 정렬의 기능적 정확성
-- 
-- (** In order to verify [quicksort], we need to refine the specification of the
--     [pivot] function to include functional correctness properties.
-- [quicksort]를 검증하려면 [pivot] 함수의 명세를 보강해 기능적 정확성에 관한 성질도 포함해야 한다.
-- 
--     The postcondition of the pivot operation describes the elements in the
--     segment as the list [L']. This list decomposes as [L1 ++ x :: L2], where [x]
--     corresponds to the pivot. This time, the assertions [list_of_le x L1] and
--     [list_of_gt x L2] are included. *)
-- 피벗 연산의 사후조건은 구간의 원소를 리스트 [L']로 나타낸다. 이 리스트는 [L1 ++ x :: L2]로
-- 분해되며 [x]가 피벗에 해당한다. 이번에는 [list_of_le x L1]과 [list_of_gt x L2]도 사후조건에
-- 포함한다.
-- 
-- Parameter triple_pivot : forall n p i L,
--   n = length L ->
--   n >= 1 ->
--   triple (val_pivot p i n)
--     (hseg (vals_int L) p i)
--     (fun r => \exists j, \[r = val_int j] \*
--               \exists x L' L1 L2, hseg (vals_int L') p i \* \[
--                   permut L L'
--                /\ L' = L1 ++ x :: L2
--                /\ j - i = length L1
--                /\ list_of_le x L1
--                /\ list_of_gt x L2 ]).
-- 
-- (** **** Exercise: 5 stars, standard, optional (triple_quicksort)
-- **** 연습문제: 별 5개, 표준, 선택 (triple_quicksort)
-- 
--     Prove that [quicksort] sorts the array segment targeted by its arguments.
--     Hint: use [xapp triple_pivot]. *)
-- [quicksort]가 인자로 지정한 배열 구간을 정렬한다는 것을 증명하라. [xapp triple_pivot]을 사용하면
-- 된다.
-- 
-- Lemma triple_quicksort : forall p i n L,
--   n = length L ->
--   i >= 0 ->
--   triple (val_quicksort p i n)
--     (hseg (vals_int L) p i)
--     (fun _ => \exists L', \[permut L L' /\ sorted L']
--                           \* hseg (vals_int L') p i).
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** The function [quicksort_full p] sorts all the elements stored in the array
--     at address [p]. *)
-- 함수 [quicksort_full p]는 주소 [p]에 있는 배열의 모든 원소를 정렬한다.
-- 
-- Definition val_quicksort_full : val :=
--   <{ fun 'p =>
--        let 'n = val_array_length 'p in
--        val_quicksort 'p 0 'n }>.

def val_quicksort_full (pivot lengthFn : Val) : Val :=
  (.fn "p"
    (.letE "n" (callArgs (.val lengthFn) [(.var "p")])
      (callArgs (.val (val_quicksort pivot)) [(.var "p"), (.val (.int 0)), (.var "n")])))

-- 
-- (** The predicate [harray L p] is defined as the conjunction of
--     [hheader (length L) p], which captures the fact that the header stores the
--     length of the list [L], and of [hseg L p 0], which describes "full" array
--     segment, ranging from the first to the last cell of the array. *)
-- 술어 [harray L p]는 두 술어의 분리 논리곱으로 정의한다. [hheader (length L) p]는 헤더에 리스트
-- [L]의 길이가 저장되어 있음을 나타내고, [hseg L p 0]은 배열의 첫 셀부터 마지막 셀까지 전체 구간을
-- 나타낸다.
-- 
-- Parameter harray_eq : forall p L,
--   harray L p = \exists n, \[n = length L] \* hheader n p \* hseg L p 0.
-- 
-- (** **** Exercise: 2 stars, standard, optional (triple_quicksort_full)
-- **** 연습문제: 별 2개, 표준, 선택 (triple_quicksort_full)
-- 
--     Prove that [val_quicksort_full] sorts an array. Hint: use [xchange] and
--     [xchange <-] on [harray_eq] to convert between [harray] and [hseg]. *)
-- [val_quicksort_full]이 배열을 정렬함을 증명하라. [harray_eq]에 [xchange]와 [xchange <-]를
-- 적용하면 [harray]와 [hseg] 사이를 오갈 수 있다.
-- 
-- Lemma triple_quicksort_full : forall p L,
--   triple (val_quicksort_full p)
--     (harray (vals_int L) p)
--     (fun _ => \exists L', \[permut L L' /\ sorted L']
--               \* harray (vals_int L') p).
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- End QuickSort.
-- 
-- (* ================================================================= *)
-- (** ** Realization of [hheader] and [hcell] *)
-- ** [hheader]와 [hcell]의 구체적인 정의
-- 
-- Module Realization.
-- 
-- (** So far, the predicates [hheader] and [hcell] were axiomatized. Let us show
--     how they can be realized with respect to the concrete representation of the
--     memory state, of type [heap]. The predicates [hseg] and [harray] can then be
--     defined on top of [hheader] and [hcell].
-- 지금까지는 [hheader]와 [hcell]의 성질을 공리로 두었다. 이제 메모리 상태를 나타내는 구체적인 타입
-- [heap]으로 두 술어를 정의해 보자. 그러면 [hseg]와 [harray]도 [hheader]와 [hcell]을 바탕으로
-- 정의할 수 있다.
-- 
--     Following the standard memory layout of allocated blocks in ML programs, we
--     represent ML-style array of size [n] as a memory block of size [n+1]. The
--     first cell, called the "header cell", stores the length of the array. The
--     remaining cells store the elements from the array.
-- ML 프로그램에서 블록을 할당할 때 쓰는 표준 메모리 배치에 따라, 길이가 [n]인 ML식 배열을 크기가
-- [n+1]인 메모리 블록으로 나타낸다. 첫 번째 셀인 ‘헤더 셀’에는 배열 길이를 저장하고 나머지 셀에는
-- 배열 원소를 저장한다.
-- 
--     The heap predicate [hheader n p] describes a cell at location [p] with
--     contents [n]. Recall that the definition of [hheader] is opaque when
--     reasoning about array-using programs, so there is no risk that the
--     programmer attempts to reason about code that modifies header fields. *)
-- 힙 술어 [hheader n p]는 위치 [p]의 셀에 [n]이 들어 있음을 나타낸다. 배열을 사용하는 프로그램을
-- 추론할 때는 [hheader]의 정의가 불투명하다는 것을 기억하자. 따라서 프로그래머가 이 정의를 펼쳐
-- 헤더 필드를 수정하는 코드까지 정당화하려 들 위험은 없다.
-- 
-- Definition hheader (n:int) (p:loc) : hprop :=
--   p ~~> (val_int n).
-- 
-- (** Because Rocq's [fold] operation rarely applys as the user expects, we state a
--     lemma that reformulates the definition of [hheader] as an equality.
--     Performing a [rewrite] using this lemma corresponds either to an [unfold] or
--     to a [fold] operation, depending on the direction. More generally,
--     reformulating a definition as an equality is strongly recommended for every
--     representation predicate. *)
-- Rocq의 [fold]는 사용자가 예상한 대로 적용되는 경우가 드물다. 그래서 [hheader]의 정의를 등식으로
-- 다시 쓴 보조정리를 둔다. 이 정리로 [rewrite]하면 방향에 따라 [unfold]나 [fold]와 같은 효과를
-- 얻는다. 일반적으로 메모리 표현을 기술하는 술어마다 정의를 등식으로도 제시해 두기를 적극 권한다.
-- 
-- Lemma hheader_eq : forall p n,
--   (hheader n p) = (p ~~> (val_int n)).
-- Proof using. auto. Qed.

theorem hheader_eq (p : Nat) (n : Int) : hheader n p = hsingle p (.int n) := rfl

-- 
-- (** The predicate [hcell v p i] asserts that the cell at index [i] from the
--     array at address [p] stores the value [p]. We defined this predicate
--     informally by asserting that the cell in memory at address [p+1+i] stores
--     the value [v]. Thus, as first approximation, the predicate [hcell v p i]
--     could be defined as [(p + 1 + abs i) ~~> v]. The actual definition also
--     embeds the assertion [i >= 0] to guarantee that [i] refers to a valid index
--     and [p + 1 + abs i] computes the expected offset. *)
-- 술어 [hcell v p i]는 주소 [p]에 있는 배열의 인덱스 [i]에 값 [p]가 저장되어 있음을 나타낸다.
-- 앞에서는 주소 [p+1+i]의 메모리 셀에 값 [v]가 저장되어 있다는 뜻으로 이 술어를 설명했다. 따라서
-- 우선 [hcell v p i]를 [(p + 1 + abs i) ~~> v]로 정의할 수 있다. 실제 정의에는 [i >= 0]도
-- 포함한다. 그래야 [i]가 유효한 인덱스를 가리키고 [p + 1 + abs i]가 의도한 오프셋을 계산한다.
-- 
-- Definition hcell (v:val) (p:loc) (i:int) : hprop :=
--   ((p + 1 + abs i)%nat ~~> v) \* \[i >= 0].
-- 
-- (** The following lemma is useful for folding or unfolding the definition. *)
-- 다음 보조정리는 정의를 접거나 펼칠 때 유용하다.
-- 
-- Lemma hcell_eq : forall v p i,
--   (hcell v p i) = ((p + 1 + abs i)%nat ~~> v) \* \[i >= 0].
-- Proof using. auto. Qed.

theorem hcell_eq (v : Val) (p : Nat) (i : Int) :
    hcell v p i = hstar (hsingle (p + 1 + i.natAbs) v) (hpure (0 ≤ i)) := rfl

-- 
-- (** This one extracts the property [i >= 0] from [hcell v p i] . *)
-- 이 보조정리를 쓰면 [hcell v p i]에서 [i >= 0]이라는 성질을 꺼낼 수 있다.
-- 
-- Lemma hcell_nonneg : forall v p i,
--   hcell v p i ==> hcell v p i \* \[i >= 0].
-- Proof using. unfold hcell. xsimpl*. Qed.

theorem hcell_nonneg (v : Val) (p : Nat) (i : Int) (h : State) (hc : hcell v p i h) :
    hstar (hcell v p i) (hpure (0 ≤ i)) h := by
  have keep := hc
  obtain ⟨_, _, _, hi, _, _⟩ := keep
  rw [hstar_comm]
  exact (hstar_hpure_l _ _ _).mpr ⟨hi.2, hc⟩

-- 
-- (* ================================================================= *)
-- (** ** Realization of [hseg] and [harray] *)
-- ** [hseg]와 [harray]의 구체적인 정의
-- 
-- (** The heap predicate [hseg] for array segments can be defined in terms of
--     [hcell] as suggested earlier. *)
-- 앞에서 살펴본 대로, 배열 구간을 나타내는 힙 술어 [hseg]는 [hcell]로 정의할 수 있다.
-- 
-- Fixpoint hseg (L:list val) (p:loc) (j:int) : hprop :=
--   match L with
--   | nil => \[]
--   | x::L' => (hcell x p j) \* (hseg L' p (j+1))
--   end.
-- 
-- (** The predicate for full arrays, [harray], can be defined as the pair of an
--     [hheader] predicate describing the header cell and a [hseg] covering the
--     full contents of the array. *)
-- 배열 전체를 나타내는 [harray]는 헤더 셀을 기술하는 [hheader]와 배열의 모든 원소를 포괄하는
-- [hseg]를 짝지어 정의할 수 있다.
-- 
-- Definition harray (L:list val) (p:loc) : hprop :=
--   hheader (length L) p \* hseg L p 0.
-- 
-- (** The lemma [harray_eq] can be used for folding or unfolding [harray]. *)
-- [harray_eq]를 사용하면 [harray]의 정의를 접거나 펼칠 수 있다.
-- 
-- Lemma harray_eq : forall p L,
--   harray L p = \exists n, \[n = length L] \* hheader n p \* hseg L p 0.
-- Proof using. unfold harray. xsimpl*. { intros; subst*. } Qed.

theorem harray_eq (p : Nat) (xs : List Val) : harray xs p =
    hexists (fun n : Int => hstar (hpure (n = xs.length)) (hstar (hheader n p) (hseg xs p 0))) := by
  apply hprop_eq
  intro h
  constructor
  · intro ha
    exact ⟨xs.length, (hstar_hpure_l _ _ _).mpr ⟨rfl, ha⟩⟩
  · rintro ⟨n, hn⟩
    obtain ⟨rfl, ha⟩ := (hstar_hpure_l _ _ _).mp hn
    exact ha

-- 
-- (** When proving properties about [hseg L p j], one frequently faces a mismatch
--     between [hseg L p j1] and [hseg L p j2], where [j1] and [j2] are provably
--     equal yet do not unify. To avoid cluttering proofs, the following lemma and
--     associated hint are very useful. *)
-- [hseg L p j]의 성질을 증명하다 보면 [hseg L p j1]과 [hseg L p j2]가 일치하지 않는 상황을 자주
-- 만난다. [j1]과 [j2]가 같음을 증명할 수 있어도 두 식이 단일화되지 않을 수 있기 때문이다. 다음
-- 보조정리와 그에 대응하는 힌트를 쓰면 이런 차이를 처리하는 세부 단계로 증명이 복잡해지는 것을
-- 피할 수 있다.
-- 
-- Lemma hseg_start_eq : forall L p j1 j2,
--   j1 = j2 ->
--   hseg L p j1 ==> hseg L p j2.
-- Proof using. intros. subst*. Qed.

theorem hseg_start_eq (xs : List Val) (p : Nat) {j₁ j₂ : Int} (e : j₁ = j₂) :
    SLF.Himpl.himpl (hseg xs p j₁) (hseg xs p j₂) := by
  subst j₂
  exact SLF.Himpl.himpl_refl _

-- 
-- #[local] Hint Extern 1 (hseg ?L ?p ?j1 ==> hseg ?L ?p ?j2) =>
--   apply hseg_start_eq; math.
-- 
-- (** We now prove the lemmas [hseg_nil] and [hseg_one] and [hseg_cons], which we
--     presented and used earlier in the chapter. *)
-- 이제 이 장의 앞부분에서 제시하고 사용한 [hseg_nil], [hseg_one], [hseg_cons]를 증명한다.
-- 
-- Lemma hseg_nil : forall p j,
--   hseg nil p j = \[].
-- Proof using. auto. Qed.

theorem hseg_nil (p : Nat) (j : Int) : hseg [] p j = hempty := rfl

-- 
-- Lemma hseg_one : forall v p j,
--   hseg (v::nil) p j = hcell v p j.
-- Proof using. intros. simpl. xsimpl*. Qed.

theorem hseg_one (v : Val) (p : Nat) (j : Int) : hseg [v] p j = hcell v p j :=
  hstar_hempty_r _

-- 
-- Lemma hseg_cons : forall v p j L,
--   hseg (v::L) p j = hcell v p j \* hseg L p (j+1).
-- Proof using. intros. simpl. xsimpl*. Qed.
-- 
-- (** **** Exercise: 3 stars, standard, especially useful (hseg_app)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (hseg_app)
-- 
--     Prove the splitting lemma for array segments. Hint: [rew_list] is helpful
--     for simplifying list operations. Recall that [xsimpl] helps proving
--     equalities on [hprop]. *)
-- 배열 구간의 분할 보조정리를 증명하라. 리스트 연산은 [rew_list]로 단순화할 수 있고, [hprop]
-- 사이의 등식을 증명할 때는 [xsimpl]이 유용하다는 점을 떠올려 보라.
-- 
-- Lemma hseg_app : forall L1 L2 p j,
--     hseg (L1 ++ L2) p j
--   = hseg L1 p j \* hseg L2 p (j + length L1).
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Focus Lemmas for Array Segments *)
-- ** 배열 구간의 특정 셀에 초점을 맞추는 보조정리
-- 
-- (** With a predicate [harray L p] at hand, it may be useful to isolate the cell
--     at an index [i], that is, to extract the predicate [hcell v p i], where
--     [0 <= i < length L] and [v = LibList.nth (abs i) L]. By "giving back" the
--     predicate [hcell v p i], we can get back to the original predicate
--     [harray L p]. *)
-- [harray L p]가 주어졌을 때 인덱스 [i]에 있는 셀만 따로 다루고 싶을 수 있다. 이때
-- [0 <= i < length L]이고 [v = LibList.nth (abs i) L]이라면 술어 [hcell v p i]를 꺼낼 수 있다.
-- 나중에 [hcell v p i]를 ‘돌려주면’ 원래 술어 [harray L p]를 다시 얻는다.
-- 
-- Parameter harray_focus_read' : forall i L p,
--   0 <= i < length L ->
--       harray L p
--   ==> let v := LibList.nth (abs i) L in
--       (hcell v p i) \* (hcell v p i \-* harray L p).
-- 
-- (** The lemma above, called a "focus" lemma or "borrowing" lemma in Rust's
--     terminology, only supports reading into the "focused" cell at index [i]; it
--     does not allow modifying the contents of the cell. Indeed, if [hcell v p i]
--     is updated to [hcell w p i], then the magic wand
--     [hcell v p i \-* harray L p] can no longer be exploited.
-- 위 보조정리를 ‘포커스(focus)’ 보조정리라고 하며, Rust 용어를 빌리면 ‘대여(borrowing)’
-- 보조정리라고도 할 수 있다. 이 정리로 인덱스 [i]의 셀에 초점을 맞추면 그 셀의 내용을 읽을 수
-- 있지만 수정할 수는 없다. [hcell v p i]를 [hcell w p i]로 갱신하는 순간 매직 완드
-- [hcell v p i \-* harray L p]의 전제를 충족하지 못하기 때문이다.
-- 
--     Fortunately, it is straightforward to generalize the focus lemma into a form
--     that supports updates. The general focus lemma shown below makes use of a
--     universal quantification over the value [w] that the cell [i] may contain
--     after potential update operations. *)
-- 이 보조정리를 쓰기까지 지원하도록 일반화하기는 어렵지 않다. 아래의 일반적인 포커스 보조정리는
-- 인덱스 [i]의 셀을 수정한 뒤 그 자리에 들어갈 수 있는 모든 값 [w]에 대해 성립한다.
-- 
-- Parameter harray_focus' : forall i L p,
--   0 <= i < length L ->
--       harray L p
--   ==> let v := LibList.nth (abs i) L in
--          (hcell v p i)
--       \* (\forall w, hcell w p i \-* harray (LibList.update (abs i) w L) p).
-- 
-- (** The focus lemmas are critically useful. Without them, we would need to
--     repeat a number of tedious splitting and merging steps. *)
-- 포커스 보조정리가 유용한 이유는 따로 떼어 내고 다시 합치는 번거로운 단계를 매번 반복할 필요가
-- 없기 때문이다.
-- 
-- (** **** Exercise: 4 stars, standard, especially useful (hseg_focus)
-- **** 연습문제: 별 4개, 표준, 특히 유용 (hseg_focus)
-- 
--     Prove the following focus lemma for array _segments_. Hint: although a proof
--     by induction is possible, a simpler proof can be achieved by exploiting
--     [LibList.list_middle_inv], [LibList.nth_middle] and [LibList.update_middle].
--     Also, recall that lemma [Inhab_val] proves [Inhab val]. *)
-- 배열 _구간_에 대한 다음 포커스 보조정리를 증명하라. 귀납법을 써도 되지만
-- [LibList.list_middle_inv], [LibList.nth_middle], [LibList.update_middle]을 이용하면 더 간단히
-- 증명할 수 있다. [Inhab_val]이 [Inhab val]의 증명이라는 점도 기억하라.
-- 
-- Lemma hseg_focus_relative : forall (k:nat) L p j,
--   0 <= k < length L ->
--       hseg L p j
--   ==> let v := LibList.nth k L in
--          hcell v p (j+k)
--       \* (\forall w, hcell w p (j+k) \-* hseg (LibList.update k w L) p j).
-- Proof using. (* FILL IN HERE *) Admitted.

def cellAt (xs : List Val) (k : Nat) : Val := xs[k]?.getD .uninit

/-- The frame contains precisely the cells outside index k. -/
-- 프레임에는 인덱스 k에 있는 셀을 제외한 모든 셀이 들어 있다.
private theorem split_cell (xs : List Val) (k p : Nat) (j : Int) (hk : k < xs.length) :
    ∃ F : HProp Val,
      hseg xs p j = hstar (hcell (cellAt xs k) p (j + k)) F ∧
      ∀ w, hseg (xs.set k w) p j = hstar (hcell w p (j + k)) F := by
  induction xs generalizing k j with
  | nil => simp at hk
  | cons x xs ih =>
    cases k with
    | zero =>
      refine ⟨hseg xs p (j + 1), ?_, ?_⟩
      · simp [cellAt, hseg]
      · intro w
        simp [List.set, hseg]
    | succ k =>
      obtain ⟨F, before, after⟩ := ih k (j + 1) (by simpa using hk)
      have idx : j + 1 + (k : Int) = j + (k.succ : Int) := by omega
      refine ⟨hstar (hcell x p j) F, ?_, ?_⟩
      · rw [hseg, before, hstar_comm_assoc, idx]
        rfl
      · intro w
        simp only [List.set, hseg, after w, idx, hstar_comm_assoc (hcell x p j) (hcell w p _) F]

def wand (P Q : HProp Val) : HProp Val := fun frame =>
  ∀ owned, P owned → owned.disjoint frame → Q (owned.union frame)

theorem hseg_focus_relative (k : Nat) (xs : List Val) (p : Nat) (j : Int) (hk : k < xs.length) :
    SLF.Himpl.himpl (hseg xs p j)
      (hstar (hcell (cellAt xs k) p (j + k)) (fun h =>
        ∀ w, wand (hcell w p (j + k)) (hseg (xs.set k w) p j) h)) := by
  obtain ⟨F, before, after⟩ := split_cell xs k p j hk
  rw [before]
  rintro _ ⟨a, b, cell, frame, disj, rfl⟩
  refine ⟨a, b, cell, ?_, disj, rfl⟩
  intro w h wh hd
  rw [after]
  exact ⟨h, b, wh, frame, hd, rfl⟩

-- 
-- (** [] *)
-- 
-- Arguments hseg_focus_relative : clear implicits.
-- 
-- (** In the statement above, [k] is an index relative to the start of the
--     segment. The focus lemma can also be expressed in terms of absolute indices.
--     Below, [i] denotes a valid array index within the targeted segment. *)
-- 위 명제에서 [k]는 구간의 시작점을 기준으로 한 상대 인덱스다. 포커스 보조정리를 절대 인덱스로도
-- 표현할 수 있다. 아래에서 [i]는 대상 구간 안에 있는 유효한 배열 인덱스를 뜻한다.
-- 
-- Lemma hseg_focus : forall i L p j,
--   0 <= i-j < length L ->
--       hseg L p j
--   ==> let v := LibList.nth (abs (i-j)) L in
--          hcell v p i
--       \* (\forall w, hcell w p i \-* hseg (LibList.update (abs (i-j)) w L) p j).
-- Proof using.
--   introv Hk. xchange (hseg_focus_relative (abs (i-j))). { math. }
--   math_rewrite (j + abs (i - j) = i). xsimpl.
-- Qed.

theorem hseg_focus (i : Int) (xs : List Val) (p : Nat) (j : Int)
    (hk : 0 ≤ i - j ∧ i - j < xs.length) :
    SLF.Himpl.himpl (hseg xs p j)
      (hstar (hcell (cellAt xs (i-j).natAbs) p i) (fun h =>
        ∀ w, wand (hcell w p i) (hseg (xs.set (i-j).natAbs w) p j) h)) := by
  have pos := Int.natAbs_of_nonneg hk.1
  have idx : j + ((i-j).natAbs : Int) = i := by omega
  simpa only [idx] using hseg_focus_relative (i-j).natAbs xs p j (by omega)

-- 
-- Arguments hseg_focus : clear implicits.
-- 
-- (** We can derive the final focus lemma for [harray] from the one for [hseg]. *)
-- [hseg]의 포커스 보조정리에서 [harray]에 대한 최종 포커스 보조정리를 유도할 수 있다.
-- 
-- Lemma harray_focus : forall i L p,
--   0 <= i < length L ->
--       harray L p
--   ==> let v := LibList.nth (abs i) L in
--          hcell v p i
--       \* (\forall w, hcell w p i \-* harray (LibList.update (abs i) w L) p).
-- Proof using.
--   introv Hi. unfold harray. xchange (hseg_focus i). { math. }
--   math_rewrite (i - 0 = i). xsimpl. intros w.
--   xchange (hforall_specialize w). xsimpl.
--   rewrite* LibList.length_update.
-- Qed.

private theorem array_split_cell (xs : List Val) (k p : Nat) (hk : k < xs.length) :
    ∃ F : HProp Val, harray xs p = hstar (hcell (cellAt xs k) p k) F ∧
      ∀ w, harray (xs.set k w) p = hstar (hcell w p k) F := by
  obtain ⟨F, he, replace⟩ := split_cell xs k p 0 hk
  refine ⟨hstar (hheader xs.length p) F, ?_, ?_⟩
  · simp only [harray, he, Int.zero_add, hstar_comm_assoc (hheader xs.length p) _ F]
  · intro w
    simp only [harray, List.length_set, replace w, Int.zero_add, hstar_comm_assoc (hheader xs.length p) _ F]

theorem harray_focus (i : Int) (xs : List Val) (p : Nat) (hi : 0 ≤ i ∧ i < xs.length) :
    SLF.Himpl.himpl (harray xs p)
      (hstar (hcell (cellAt xs i.natAbs) p i) (fun h =>
        ∀ w, wand (hcell w p i) (harray (xs.set i.natAbs w) p) h)) := by
  have idx := Int.natAbs_of_nonneg hi.1
  obtain ⟨F, he, replace⟩ := array_split_cell xs i.natAbs p (by omega)
  rw [idx] at he
  rw [he]
  rintro _ ⟨a, b, cell, frame, disj, rfl⟩
  refine ⟨a, b, cell, ?_, disj, rfl⟩
  intro w h hw hd
  rw [replace, idx]
  exact ⟨h, b, hw, frame, hd, rfl⟩

-- 
-- Arguments harray_focus : clear implicits.
-- 
-- (** **** Exercise: 3 stars, standard, optional (harray_focus_read)
-- **** 연습문제: 별 3개, 표준, 선택 (harray_focus_read)
-- 
--     Prove that the "focus-read" lemma is a direct consequence of the general
--     version of the focus lemma [harray_focus]. Hint: use
--     [LibList.update_nth_same]. *)
-- 읽기 전용 포커스 보조정리가 일반적인 포커스 보조정리 [harray_focus]에서 곧바로 따라 나온다는
-- 것을 증명하라. [LibList.update_nth_same]을 사용하라.
-- 
-- Lemma harray_focus_read : forall i L p,
--   0 <= i < length L ->
--       harray L p
--   ==> let v := LibList.nth (abs i) L in
--       hcell v p i \* (hcell v p i \-* harray L p).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem harray_focus_read (i : Int) (xs : List Val) (p : Nat) (hi : 0 ≤ i ∧ i < xs.length) :
    SLF.Himpl.himpl (harray xs p) (hstar (hcell (cellAt xs i.natAbs) p i)
      (wand (hcell (cellAt xs i.natAbs) p i) (harray xs p))) := by
  have idx := Int.natAbs_of_nonneg hi.1
  obtain ⟨F, he, _⟩ := array_split_cell xs i.natAbs p (by omega)
  rw [idx] at he
  rw [he]
  rintro _ ⟨a, b, cell, frame, disj, rfl⟩
  exact ⟨a, b, cell, (fun owned ho hd => ⟨owned, b, ho, frame, hd, rfl⟩), disj, rfl⟩

-- 
-- (** [] *)
-- 
-- Arguments harray_focus_read : clear implicits.
-- 
-- (* ################################################################# *)
-- (** * Optional Material *)
-- * 선택 학습
-- 
-- (** In this section, we show how to implement array operations in terms of
--     lower-level primitive operations such as block allocation and pointer
--     arithmetic. *)
-- 이 절에서는 블록 할당과 포인터 산술 같은 저수준 기본 연산으로 배열 연산을 구현하는 방법을
-- 살펴본다.
-- 
-- (* ================================================================= *)
-- (** ** Semantics of Pointer Arithmetic *)
-- ** 포인터 산술의 의미론
-- 
-- (** The operation [val_ptr_add p n] applies to a pointer [p] and an integer [n],
--     and returns the address [p+n]. In other words, it computes the address of
--     the [n]-th cell past the cell at location [p]. We assume [val_ptr_add] to be
--     a primitive of the language. *)
-- 연산 [val_ptr_add p n]은 포인터 [p]와 정수 [n]을 받아 주소 [p+n]을 반환한다. 즉, 위치 [p]에 있는
-- 셀에서 [n]칸 떨어진 셀의 주소를 계산한다. 여기서는 [val_ptr_add]를 언어의 기본 연산으로
-- 가정한다.
-- 
-- Parameter val_ptr_add : prim.
-- 
-- (** The evaluation rule and the general specification for pointer addition are
--     shown below. They both require [p+n] to be a nonnegative integer. *)
-- 아래는 포인터 덧셈의 평가 규칙과 일반적인 명세다. 둘 다 [p+n]이 음이 아닌 정수여야 한다.
-- 
-- Parameter eval_ptr_add : forall p n s Q,
--   p + n >= 0 ->
--   Q (val_loc (abs (p + n))) s ->
--   eval s (val_ptr_add (val_loc p) (val_int n)) Q.
-- 
-- Lemma triple_ptr_add : forall (p:loc) (n:int),
--   p + n >= 0 ->
--   triple (val_ptr_add p n)
--     \[]
--     (fun r => \[r = val_loc (abs (p + n))]).
-- Proof using.
--   introv R Hs. applys* eval_ptr_add. lets ->: hempty_inv Hs.
--   applys hpure_intro. auto.
-- Qed.

theorem triple_ptr_add (p : Nat) (n : Int) (hn : 0 ≤ (p : Int) + n) :
    triple (binary .ptrAdd (.val (.loc p)) (.val (.int n))) hempty
      (fun r => hpure (r = .loc ((p : Int) + n).natAbs)) :=
  fun _ hs => Eval.ptrAdd hn ⟨hs, rfl⟩

-- 
-- (** For the [math] tactic provided by the TLC library to behave well on goals
--     involving expressions of the form [p+n] involved in calls to [val_ptr_add],
--     we need a small tweak. We instantiate a hook of the [math] tactic to
--     registier [loc] as transparent type for this tactic. *)
-- TLC 라이브러리의 [math] 전술이 [val_ptr_add] 호출에 나타나는 [p+n] 꼴의 식을 잘 처리하려면 작은
-- 설정 하나가 필요하다. [math]가 제공하는 확장 지점을 이용해 [loc]를 이 전술이 정의를 펼쳐 볼 수
-- 있는 투명한 타입으로 등록한다.
-- 
-- Ltac is_additional_arith_type T ::=
--   match T with
--   | loc => constr:(true)
--   end.
-- 
-- (** For the purpose of this course, we only need to shift pointers by a
--     nonnegative number of cells. We show below a simplified specification
--     featuring the premise [n >= 0] instead of [p+n >= 0]. *)
-- 이 강의에서는 포인터를 음이 아닌 칸 수만큼만 이동하면 된다. 따라서 아래에서는 [p+n >= 0] 대신
-- [n >= 0]을 전제로 한 단순한 명세를 사용한다.
-- 
-- Lemma triple_ptr_add_nonneg : forall (p:loc) (n:int),
--   n >= 0 ->
--   triple (val_ptr_add p n)
--     \[]
--     (fun r => \[r = val_loc (p + abs n)%nat]).
-- Proof using.
--   introv Hn. applys triple_conseq triple_ptr_add.
--   { math. } { xsimpl. } { xsimpl. intros ? ->. fequal. math. }
-- Qed.

private theorem ptr_add_natAbs (p : Nat) (n : Int) (hn : 0 ≤ n) :
    ((p : Int) + n).natAbs = p + n.natAbs := by
  have h₁ := Int.natAbs_of_nonneg hn
  have h₂ := Int.natAbs_of_nonneg (show 0 ≤ (p : Int) + n by omega)
  omega

theorem triple_ptr_add_nonneg (p : Nat) (n : Int) (hn : 0 ≤ n) :
    triple (binary .ptrAdd (.val (.loc p)) (.val (.int n))) hempty
      (fun r => hpure (r = .loc (p + n.natAbs))) := by
  simpa only [ptr_add_natAbs p n hn] using triple_ptr_add p n (by omega)

-- 
-- #[export]Hint Resolve triple_ptr_add_nonneg : triple.
-- 
-- (* ================================================================= *)
-- (** ** Semantics of Low-Level Block Allocation *)
-- ** 저수준 블록 할당의 의미론
-- 
-- (** The operation [val_alloc n] allocates a block of [n] consecutive cells.
--     Starting from a state [sa], it produces a state described as the union of
--     [sb] and [sa], where [sb] consists of consecutive of [n] consecutive cells.
--     In the evaluation rule shown below, [Fmap.conseq ... p] builds a state with
--     a range of cells starting a location [p] and with contents described by the
--     list [L]. Each of these cells is specified as having the special value
--     [val_uninit] as contents. *)
-- [val_alloc n]은 연속한 [n]개 셀을 한 블록으로 할당한다. 시작 상태를 [sa], 새로 할당한 연속 셀
-- [n]개로 이루어진 상태를 [sb]라 하면, 결과 상태는 [sb]와 [sa]의 합집합이다. 아래 평가 규칙에서
-- [Fmap.conseq ... p]는 위치 [p]부터 시작하고 리스트 [L]의 원소를 내용으로 갖는 연속 셀 구간을
-- 만든다. 할당 직후에는 각 셀에 특별한 값 [val_uninit]이 들어 있다고 명세한다.
-- 
-- Parameter val_alloc : val.
-- 
-- Parameter eval_alloc : forall n sa Q,
--   n >= 0 ->
--   (forall p sb,
--     sb = Fmap.conseq (LibList.make (abs n) val_uninit) p ->
--     p <> null ->
--     Fmap.disjoint sa sb ->
--     Q (val_loc p) (sb \u sa)) ->
--   eval sa (val_alloc (val_int n)) Q.
-- 
-- (** The specification of [val_alloc] is expressed using the heap predicate
--     [hrange L p] to describe a range of consecutive cells -- a heap produced by
--     [Fmap.conseq L p]. The structure of the recursive definition of [hrange]
--     resembles that of [hseg]. *)
-- [val_alloc]의 명세에는 힙 술어 [hrange L p]를 사용한다. 이 술어는 [Fmap.conseq L p]로 만든 힙,
-- 곧 연속한 셀 구간을 나타낸다. [hrange]의 재귀 정의는 [hseg]와 구조가 비슷하다.
-- 
-- Fixpoint hrange (L:list val) (p:loc) : hprop :=
--   match L with
--   | nil => \[]
--   | x::L' => (p ~~> x) \* (hrange L' (p+1)%nat)
--   end.

def hrange : List Val → Nat → HProp Val
  | [], _ => hempty
  | x :: xs, p => hstar (hsingle p x) (hrange xs (p + 1))

-- 
-- Lemma hrange_intro : forall L p,
--   (hrange L p) (Fmap.conseq L p).
-- Proof using.
--   intros L. induction L as [|L']; intros; rew_listx.
--   { applys hempty_intro. }
--   { simpl. applys hstar_intro.
--     { applys* hsingle_intro. }
--     { applys IHL. }
--     { applys Fmap.disjoint_single_conseq. left. math. } }
-- Qed.

private theorem cells_lookup_before (xs : List Val) (p i : Nat) (hi : i < p) :
    (cells p xs).lookup i = none := by
  induction xs generalizing p with
  | nil => rfl
  | cons v xs ih =>
    have hn : i ≠ p := by omega
    simp [cells, Heap.union, Heap.single, Heap.write, Heap.empty, hn, ih (p + 1) (by omega)]

theorem hrange_intro (xs : List Val) (p : Nat) : hrange xs p (cells p xs) := by
  induction xs generalizing p with
  | nil => rfl
  | cons x xs ih =>
    refine ⟨Heap.single p x, cells (p + 1) xs, rfl, ih (p + 1), ?_, rfl⟩
    intro i
    by_cases e : i = p
    · exact Or.inr (cells_lookup_before _ _ i (by omega))
    · exact Or.inl (by simp [Heap.single, Heap.write, Heap.empty, e])

-- 
-- (** The allocation operation [val_alloc] is then specified as producing a heap
--     described using [hrange] for a list of uninitialized values. Note: in ML,
--     uninitialized values are never exposed to the programmer; [val_alloc] is
--     only meant to be invoked internally by the runtime system. *)
-- 이제 할당 연산 [val_alloc]의 결과를 초기화되지 않은 값의 리스트에 [hrange]를 적용한 힙으로
-- 명세할 수 있다. ML에서는 프로그래머에게 초기화되지 않은 값을 노출하지 않는다. [val_alloc]은
-- 런타임 시스템 안에서만 호출하는 연산이다.
-- 
-- Lemma triple_alloc : forall n,
--   n >= 0 ->
--   triple (val_alloc n)
--     \[]
--     (funloc p => hrange (LibList.make (abs n) val_uninit) p \* \[p <> null]).
-- Proof using.
--   introv Hn Hsa. applys* eval_alloc. intros p sb Esb Hp D.
--   lets ->: hempty_inv Hsa. applys hexists_intro p.
--   rewrite hstar_hpure_l. split*. rewrite Fmap.union_empty_r.
--   rewrite hstar_hpure_r. split*. subst sb. applys* hrange_intro.
-- Qed.

theorem triple_alloc (n : Int) (hn : 0 ≤ n) :
    triple (unary .allocBlock (.val (.int n))) hempty (fun r h =>
      ∃ p, r = .loc p ∧ hstar (hrange (List.replicate n.natAbs .uninit) p) (hpure (p ≠ 0)) h) := by
  intro s hs
  change s = Heap.empty at hs
  subst s
  apply Eval.allocBlock hn
  intro p hp _
  have he (h : State) : h.union Heap.empty = h := by
    apply Heap.ext_lookup
    intro i
    cases e : h.lookup i <;> simp [Heap.union, Heap.empty, e]
  rw [he]
  refine ⟨p, rfl, ?_⟩
  rw [hstar_comm]
  apply (hstar_hpure_l _ _ _).mpr
  have eq : n.toNat = n.natAbs := by
    have := Int.natAbs_of_nonneg hn
    omega
  rw [eq]
  exact ⟨hp, hrange_intro _ _⟩

-- 
-- #[export]Hint Resolve triple_alloc : triple.
-- 
-- (* ================================================================= *)
-- (** ** Low-Level Implementation of Arrays *)
-- ** 배열의 저수준 구현
-- 
-- (** We are now ready to explain how a runtime system could implement the
--     operations [length], [get], [set], and [make] on arrays, in terms of
--     [val_alloc] and [val_ptr_add] for allocating memory blocks and computing
--     pointer offsets, as well as [val_get] and [val_set] for reading and writing
--     into individual memory cells. *)
-- 이제 런타임이 배열의 [length], [get], [set], [make]를 어떻게 구현할 수 있는지 살펴보자. 메모리
-- 블록을 할당하고 포인터 오프셋을 계산할 때는 [val_alloc]과 [val_ptr_add]를, 개별 메모리 셀을 읽고
-- 쓸 때는 [val_get]과 [val_set]을 사용한다.
-- 
-- Import NotationForVariables.
-- 
-- (** The operation that obtains the [length] of an array is implemented by
--     reading the integer stored into the header field of that array. *)
-- 배열의 [length]를 구하는 연산은 그 배열의 헤더 필드에 저장된 정수를 읽는 방식으로 구현한다.
-- 
-- Definition val_array_length : val :=
--   <{ fun 'p => val_get 'p }>.

def val_array_length : Val :=
  (.fn "p"
    (callArgs (.val (.prim .get)) [(.var "p")]))

-- 
-- (** The operation that reads into an array cell, written [val_array_get p i], is
--     implemented as a read at the location [p + 1 + abs i]. *)
-- 배열 셀을 읽는 연산 [val_array_get p i]는 위치 [p + 1 + abs i]에서 값을 읽도록 구현한다.
-- 
-- Definition val_array_get : val :=
--   <{ fun 'p 'i =>
--        let 'p1 = val_ptr_add 'p 1 in
--        let 'q = val_ptr_add 'p1 'i in
--        val_get 'q }>.

def val_array_get : Val :=
  (.fn "p"
    (.fn "i"
      (.letE "p1" (callArgs (.val (.prim .ptrAdd)) [(.var "p"), (.val (.int 1))])
        (.letE "q" (callArgs (.val (.prim .ptrAdd)) [(.var "p1"), (.var "i")])
          (callArgs (.val (.prim .get)) [(.var "q")])))))

-- 
-- (** The operation that reads into an array cell, written [val_array_set p i v],
--     is implemented as a write of [v] at the location [p + 1 + abs i]. *)
-- 배열 셀 연산 [val_array_set p i v]는 위치 [p + 1 + abs i]에 값 [v]를 쓰도록 구현한다.
-- 
-- Definition val_array_set : val :=
--   <{ fun 'p 'i 'v =>
--        let 'p1 = val_ptr_add 'p 1 in
--        let 'q = val_ptr_add 'p1 'i in
--        val_set 'q 'v }>.

def val_array_set : Val :=
  (.fn "p"
    (.fn "i"
      (.fn "v"
        (.letE "p1" (callArgs (.val (.prim .ptrAdd)) [(.var "p"), (.val (.int 1))])
          (.letE "q" (callArgs (.val (.prim .ptrAdd)) [(.var "p1"), (.var "i")])
            (callArgs (.val (.prim .set)) [(.var "q"), (.var "v")]))))))

-- 
-- (** The auxiliary function [fill] is used to implement [make]. The operation
--     [fill p i n v] fills the range of the array [p], starting at index [i], with
--     [n] copies of the value [v]. The code below provides a naive recursive
--     implementation of [fill]. *)
-- [make]를 구현할 때 보조 함수 [fill]을 사용한다. [fill p i n v]는 배열 [p]에서 인덱스 [i]부터 [n]개
-- 셀을 값 [v]로 채운다. 아래는 [fill]을 단순한 재귀로 구현한 코드다.
-- 
-- Definition val_array_fill : val :=
--   <{ fix 'f 'p 'i 'n 'v =>
--        let 'b = 'n > 0 in
--        if 'b then
--          val_array_set 'p 'i 'v;
--          let 'm = 'n - 1 in
--          let 'j = 'i + 1 in
--          'f 'p 'j 'm 'v
--        end }>.

def val_array_fill : Val :=
  (.fix "f" "p"
    (.fn "i"
      (.fn "n"
        (.fn "v"
          (.letE "b" (binary .gt (.var "n") (.val (.int 0)))
            (.ite (.var "b")
              (.seq (callArgs (.val val_array_set) [(.var "p"), (.var "i"), (.var "v")])
                (.letE "m" (binary .sub (.var "n") (.val (.int 1)))
                  (.letE "j" (binary .add (.var "i") (.val (.int 1)))
                    (callArgs (.var "f") [(.var "p"), (.var "j"), (.var "m"), (.var "v")]))))
              (.val .unit)))))))

-- 
-- (** The operation [val_array_make n v] creates an array of length [n] filled
--     with copies of the value [v]. It is implemented as the allocation of a block
--     of length [n+1] at a fresh address [p], followed by the write of the value
--     [n] in the header, and with a call to [fill p 0 n v] for filling the [n]
--     cells of the array [p] with copies of the value [v]. *)
-- [val_array_make n v]는 값 [v]로 채운 길이 [n]의 배열을 만든다. 먼저 새 주소 [p]에 길이 [n+1]의
-- 블록을 할당하고 헤더에 [n]을 쓴다. 그런 다음 [fill p 0 n v]를 호출해 배열 [p]의 셀 [n]개를 값
-- [v]로 채운다.
-- 
-- Definition val_array_make : val :=
--   <{ fun 'n 'v =>
--        let 'm = 'n + 1 in
--        let 'p = val_alloc 'm in
--        val_set 'p 'n;
--        val_array_fill 'p 0 'n 'v;
--        'p }>.

def val_array_make : Val :=
  (.fn "n"
    (.fn "v"
      (.letE "m" (binary .add (.var "n") (.val (.int 1)))
        (.letE "p" (callArgs (.val (.prim .allocBlock)) [(.var "m")])
          (.seq (callArgs (.val (.prim .set)) [(.var "p"), (.var "n")])
            (.seq (callArgs (.val val_array_fill) [(.var "p"), (.val (.int 0)), (.var "n"), (.var "v")])
              (.var "p")))))))

-- 
-- (* ================================================================= *)
-- (** ** Verification of Low-Level Operations for Arrays *)
-- ** 저수준 배열 연산의 검증
-- 
-- (** Now we can prove that the implementations presented above for [length],
--     [get], [set], and [make] indeed satisfy the specifications axiomatized for
--     them earlier in this chapter. For these proofs, we need to set the
--     definition of [hheader] as transparent. *)
-- 이제 위에서 구현한 [length], [get], [set], [make]가 이 장의 앞부분에서 공리로 제시한 명세를
-- 실제로 만족함을 증명할 수 있다. 이 증명들에서는 [hheader]의 정의를 펼칠 수 있도록 투명하게
-- 설정해야 한다.
-- 
-- Global Transparent hheader.
-- 
-- (** We also add a hint for [xapp], to automatically handle the arithmetic
--     preconditions arising from calls to [val_ptr_add] and [val_alloc]. *)
-- 또한 [xapp]에 힌트를 추가해 [val_ptr_add]와 [val_alloc] 호출에서 생기는 산술 사전조건을 자동으로
-- 처리한다.
-- 
-- #[local] Hint Extern 1 (_ >= _) => math : triple.
-- 
-- (** Moreover, we customize the behavior of the "*" suffix that appears in next
--     to Rocq tactics, for this symbol to trigger not a call to [eauto] but instead
--     a call to [eauto with maths]. *)
-- Rocq 전술 뒤에 붙는 "*" 접미사의 동작도 바꾼다. 이제 이 기호를 붙이면 [eauto] 대신
-- [eauto with maths]를 호출한다.
-- 
-- Local Ltac auto_star ::= eauto with maths.
-- 
-- (** Here are the proofs for the small-footprint specifications. *)
-- 먼저 각 연산에 필요한 최소 메모리 영역만 명시한 명세를 증명한다.
-- 
-- Lemma triple_array_length_hheader : forall n p,
--   triple (val_array_length p)
--     (hheader n p)
--     (fun r => \[r = n] \* hheader n p).
-- Proof using. xwp. unfold hheader. xapp. xsimpl*. Qed.

theorem triple_array_length_hheader (n : Int) (p : Nat) :
    triple (.app (.val val_array_length) (.val (.loc p))) (hheader n p)
      (fun r => hstar (hpure (r = .int n)) (hheader n p)) := by
  intro h hh
  change h = Heap.single p (.int n) at hh
  subst h
  apply Eval.appFn
  exact Eval.get (by simp [Heap.single, Heap.write]) ((hstar_hpure_l _ _ _).mpr ⟨rfl, rfl⟩)

-- 
-- Lemma triple_array_get_hcell : forall v p i,
--   triple (val_array_get p i)
--     (hcell v p i)
--     (fun r => \[r = v] \* hcell v p i).
-- Proof using.
--   xwp. unfold hcell. xpull. intros Hi. xapp. xapp. xapp. xsimpl*.
-- Qed.

/-- One application reduces a function body by substitution. The step constructor
    covers partially applied curried functions whose body is another function. -/
-- 함수를 한 번 적용하면 치환을 통해 함수 본문이 축약된다. step 생성자는 본문이 또 다른 함수인 커리
-- 함수의 부분 적용을 다룬다.
inductive CallBody : Term → Val → Term → Prop where
  | fn {x body a} : CallBody (.val (.fn x body)) a (subst x a body)
  | fix {f x body a} : CallBody (.val (.fix f x body)) a (subst x a (subst f (.fix f x body) body))
  | more {f a x body b} : CallBody f a (.fn x body) →
      CallBody (.app f (.val a)) b (subst x b body)

theorem eval_call_body {f a body} (call : CallBody f a body) {s Q} (next : Eval s body Q) :
    Eval s (.app f (.val a)) Q := by
  induction call generalizing Q with
  | fn => exact Eval.appFn next
  | fix => exact Eval.appFix next
  | @more f a x body b _ ih =>
    apply Eval.appLeft (R := fun v h => v = .fn x body ∧ h = s)
    · intro v eq
      cases eq
    · exact ih (Eval.fn ⟨rfl, rfl⟩)
    · rintro v h ⟨rfl, rfl⟩
      exact Eval.appFn next

/-- Compute the body of a curried application without evaluating its effects. -/
-- 커리 함수의 적용이 일으키는 효과는 실행하지 않고 적용 결과의 본문을 계산한다.
def callBody? : Term → Val → Option Term
  | .val (.fn x t), a => some (subst x a t)
  | .val (.fix f x t), a => some (subst x a (subst f (.fix f x t) t))
  | .app f (.val v), a =>
    match callBody? f v with
    | some (.fn x t) => some (subst x a t)
    | _ => none
  | _, _ => none

theorem callBody?_sound (f : Term) (a : Val) (t : Term) (eq : callBody? f a = some t) :
    CallBody f a t := by
  cases f with
  | val v =>
    cases v <;> simp [callBody?] at eq
    all_goals subst t
    · exact .fn
    · exact .fix
  | app f arg =>
    cases arg <;> try simp [callBody?] at eq
    rename_i v
    cases partialBody : callBody? f v with
    | none => simp [partialBody] at eq
    | some u =>
      cases u <;> simp [partialBody] at eq
      subst t
      exact .more (callBody?_sound f _ _ partialBody)
  | var | fn | fix | seq | letE | ite => simp [callBody?] at eq
termination_by structural f

/-- Reduce a curried call, leaving the substituted program body as the goal. -/
-- 커리 함수 호출을 축약하고 치환을 마친 프로그램 본문을 증명 목표로 남긴다.
scoped macro "slf_beta" : tactic => `(tactic| refine eval_call_body (callBody?_sound _ _ _ rfl) ?_)

theorem eval_apply_two {s : State} {x y : String} {body : Term} {a b : Val} {Q : Post}
    (hne : y ≠ x) (next : Eval s (subst y b (subst x a body)) Q) :
    Eval s (callArgs (.val (.fn x (.fn y body))) [.val a, .val b]) Q := by
  apply Eval.appLeft (R := fun v h => v = .fn y (subst x a body) ∧ h = s)
  · intro v eq
    cases eq
  · apply Eval.appFn
    simp only [subst, if_neg hne]
    exact Eval.fn ⟨rfl, rfl⟩
  · rintro v h ⟨rfl, rfl⟩
    exact Eval.appFn next

theorem eval_apply_three {s : State} {x y z : String} {body : Term} {a b c : Val} {Q : Post}
    (hyx : y ≠ x) (hzx : z ≠ x) (hzy : z ≠ y)
    (next : Eval s (subst z c (subst y b (subst x a body))) Q) :
    Eval s (callArgs (.val (.fn x (.fn y (.fn z body)))) [.val a, .val b, .val c]) Q := by
  apply Eval.appLeft (R := fun v h => v = .fn z (subst y b (subst x a body)) ∧ h = s)
  · intro v eq
    cases eq
  · apply eval_apply_two hyx
    simp only [subst, if_neg hzx, if_neg hzy]
    exact Eval.fn ⟨rfl, rfl⟩
  · rintro v h ⟨rfl, rfl⟩
    exact Eval.appFn next

theorem eval_let_ptr_add {s : State} {x : String} {t : Term} {Q : Post}
    (p : Nat) (n : Int) (hn : 0 ≤ n)
    (next : Eval s (subst x (.loc (p + n.natAbs)) t) Q) :
    Eval s (.letE x (binary .ptrAdd (.val (.loc p)) (.val (.int n))) t) Q := by
  apply Eval.letE (R := fun v h => v = .loc (p + n.natAbs) ∧ h = s)
  · exact Eval.ptrAdd (Int.add_nonneg (Int.ofNat_zero_le p) hn) ⟨congrArg Val.loc (ptr_add_natAbs p n hn), rfl⟩
  · rintro v h ⟨rfl, rfl⟩
    exact next

theorem triple_array_get_hcell (v : Val) (p : Nat) (i : Int) :
    triple (callArgs (.val val_array_get) [.val (.loc p), .val (.int i)]) (hcell v p i)
      (fun r => hstar (hpure (r = v)) (hcell v p i)) := by
  intro h hc
  have hc' := hc
  rw [hcell, hstar_comm] at hc'
  obtain ⟨hi, hs⟩ := (hstar_hpure_l _ _ _).mp hc'
  change h = Heap.single (p + 1 + i.natAbs) v at hs
  subst h
  apply eval_apply_two (by decide)
  apply eval_let_ptr_add p 1 (by decide)
  apply eval_let_ptr_add (p + 1) i hi
  exact Eval.get (by simp [Heap.single, Heap.write]) ((hstar_hpure_l _ _ _).mpr ⟨rfl, hc⟩)

-- 
-- Lemma triple_array_set_hcell : forall p i v w,
--   triple (val_array_set p i v)
--     (hcell w p i)
--     (fun _ => hcell v p i).
-- Proof using.
--   xwp. unfold hcell. xpull. intros Hi. xapp. xapp. xapp. xsimpl*.
-- Qed.

theorem triple_array_set_hcell (p : Nat) (i : Int) (v w : Val) :
    triple (callArgs (.val val_array_set) [.val (.loc p), .val (.int i), .val v]) (hcell w p i)
      (fun _ => hcell v p i) := by
  intro h hc
  rw [hcell, hstar_comm] at hc
  obtain ⟨hi, hs⟩ := (hstar_hpure_l _ _ _).mp hc
  change h = Heap.single (p + 1 + i.natAbs) w at hs
  subst h
  apply eval_apply_three (by decide) (by decide) (by decide)
  apply eval_let_ptr_add p 1 (by decide)
  apply eval_let_ptr_add (p + 1) i hi
  apply Eval.set (old := w)
  · simp [Heap.single, Heap.write]
  · rw [hcell, hstar_comm]
    apply (hstar_hpure_l _ _ _).mpr
    refine ⟨hi, Heap.ext_lookup ?_⟩
    intro j
    by_cases ej : j = p + 1 + i.natAbs <;> simp [Heap.single, Heap.write, ej]

-- 
-- (** Then, the proofs of specifications operating on array segments ([hseg]). *)
-- 이어서 배열 구간([hseg])을 대상으로 하는 명세를 증명한다.
-- 
-- Lemma triple_array_get_hseg : forall L p i j,
--   0 <= i - j < length L ->
--   triple (val_array_get p i)
--     (hseg L p j)
--     (fun r => \[r = LibList.nth (abs (i-j)) L] \* hseg L p j).
-- Proof using.
--   introv M. xtriple. xchange* (hseg_focus i).
--   xapp triple_array_get_hcell.
--   xchange (hforall_specialize (nth (abs (i - j)) L)).
--   rewrite* update_nth_same. { xsimpl*. }
-- Qed.

theorem triple_array_get_hseg (xs : List Val) (p : Nat) (i j : Int)
    (ok : 0 ≤ i - j ∧ i - j < xs.length) :
    triple (callArgs (.val val_array_get) [.val (.loc p), .val (.int i)]) (hseg xs p j)
      (fun r => hstar (hpure (r = cellAt xs (i-j).natAbs)) (hseg xs p j)) := by
  have pos := Int.natAbs_of_nonneg ok.1
  have idx : j + ((i-j).natAbs : Int) = i := by omega
  obtain ⟨F, he, _⟩ := split_cell xs (i-j).natAbs p j (by omega)
  rw [idx] at he
  rw [he]
  exact triple_conseq (triple_frame F (triple_array_get_hcell _ p i)) (SLF.Himpl.himpl_refl _)
    (fun _ _ hh => hstar_assoc _ _ _ ▸ hh)

-- 
-- Lemma triple_array_set_hseg : forall L p i j v,
--   0 <= i - j < length L ->
--   triple (val_array_set p i v)
--     (hseg L p j)
--     (fun _ => hseg (LibList.update (abs (i-j)) v L) p j).
-- Proof using.
--   introv M. xtriple. xchange* (hseg_focus i).
--   xapp triple_array_set_hcell. xchange (hforall_specialize v).
-- Qed.

theorem triple_array_set_hseg (xs : List Val) (p : Nat) (i j : Int) (v : Val)
    (ok : 0 ≤ i - j ∧ i - j < xs.length) :
    triple (callArgs (.val val_array_set) [.val (.loc p), .val (.int i), .val v]) (hseg xs p j)
      (fun _ => hseg (xs.set (i-j).natAbs v) p j) := by
  have pos := Int.natAbs_of_nonneg ok.1
  have idx : j + ((i-j).natAbs : Int) = i := by omega
  obtain ⟨F, he, replace⟩ := split_cell xs (i-j).natAbs p j (by omega)
  rw [he, replace, idx]
  exact triple_frame F (triple_array_set_hcell p i v _)

-- 
-- Lemma hseg_eq_hrange : forall L p,
--   hseg L p 0 = hrange L (p+1)%nat.
-- Proof using.
--   asserts M: (forall L (k:nat) p, hseg L p k = hrange L (p+1+k)%nat).
--   { intros L. induction L; intros; simpl.
--     { auto. }
--     { math_rewrite (p + 1 + k + 1 = p + 1 + (k + 1))%nat.
--       rewrite <- IHL. unfold hcell. xsimpl.
--       { intros _. applys himpl_of_eq; fequals_rec; math. }
--       { math. }
--       { applys himpl_of_eq; fequals_rec; math. } } }
--   intros. rewrite (M L 0%nat). fequals. math.
-- Qed.

private theorem hcell_nat (v : Val) (p i : Nat) :
    hcell v p (i : Int) = hsingle (p + 1 + i) v := by
  apply hprop_eq
  intro h
  rw [hcell, hstar_comm, hstar_hpure_l]
  simp

private theorem hseg_eq_hrange_from (xs : List Val) (p i : Nat) :
    hseg xs p (i : Int) = hrange xs (p + 1 + i) := by
  induction xs generalizing i with
  | nil => rfl
  | cons x xs ih =>
    change hstar (hcell x p (i : Int)) (hseg xs p ((i + 1 : Nat) : Int)) =
      hstar (hsingle (p + 1 + i) x) (hrange xs (p + 1 + i + 1))
    rw [hcell_nat, ih]
    have e : p + 1 + (i + 1) = p + 1 + i + 1 := by omega
    rw [e]

theorem hseg_eq_hrange (xs : List Val) (p : Nat) : hseg xs p 0 = hrange xs (p + 1) := by
  simpa using hseg_eq_hrange_from xs p 0

-- 
-- Lemma triple_array_fill : forall n L p i v,
--   n = length L ->
--   triple (val_array_fill p i n v)
--     (hseg L p i)
--     (fun _ => hseg (LibList.make (abs n) v) p i).
-- Proof using.
--   intros n. induction_wf IH: (downto 0) n.
--   introv Hn. xwp. xapp. xif; intros C.
--   { xapp triple_array_set_hseg. { math. }
--     math_rewrite (abs (i - i) = 0%nat).
--    destruct L as [|x L']; rew_list in *. { false. math. }
--    rew_listx. xchange hseg_cons. xapp. xapp.
--     xapp; try math. xchange <- hseg_cons.
--     rewrites* (>> LibList.make_pos (abs n) v).
--     math_rewrite* (abs (n-1) = abs n - 1)%nat. }
--   { xval. math_rewrite (n = 0) in *.
--     destruct L; rew_listx in *; tryfalse. auto. }
-- Qed.

/-- A pure intermediate result fixes both the value substituted in the body and the state. -/
-- 중간 결과가 순수하면 본문에 대입할 값과 상태가 모두 정해진다.
theorem eval_let_result {s : State} {x : String} {t body : Term} {Q : Post} (v : Val)
    (first : Eval s t (fun w h => w = v ∧ h = s)) (next : Eval s (subst x v body) Q) :
    Eval s (.letE x t body) Q := by
  exact Eval.letE first (fun _ _ ⟨rfl, rfl⟩ => next)

/-- Use a read specification while retaining the resources in its postcondition. -/
-- 읽기 명세를 적용하면서 그 사후조건에 있는 자원을 보존한다.
theorem eval_let_read {s : State} {x : String} {t body : Term} {Q : Post}
    (v : Val) (P : HProp Val) (first : Eval s t (fun w => hstar (hpure (w = v)) P))
    (next : ∀ h, P h → Eval h (subst x v body) Q) : Eval s (.letE x t body) Q := by
  refine Eval.letE first ?_
  intro w h hp
  obtain ⟨rfl, hh⟩ := (hstar_hpure_l _ _ _).mp hp
  exact next h hh

theorem triple_array_fill (n : Int) (xs : List Val) (p : Nat) (i : Int) (v : Val)
    (count : n = xs.length) :
    triple (callArgs (.val val_array_fill) [.val (.loc p), .val (.int i), .val (.int n), .val v])
      (hseg xs p i) (fun _ => hseg (List.replicate n.natAbs v) p i) := by
  subst n
  induction xs generalizing i with
  | nil =>
    intro h hh
    slf_beta
    apply eval_let_result (.bool false)
    · exact Eval.gt ⟨rfl, rfl⟩
    · exact Eval.ite (Eval.val hh)
  | cons a xs ih =>
    intro h hh
    slf_beta
    apply eval_let_result (.bool true)
    · apply Eval.gt
      exact ⟨congrArg Val.bool (by simp), rfl⟩
    · apply Eval.ite
      apply Eval.seq (R := fun _ => hstar (hcell v p i) (hseg xs p (i + 1)))
      · exact (triple_frame _ (triple_array_set_hcell p i v a)) h hh
      · intro _ s hs
        apply eval_let_result (.int xs.length)
        · apply Eval.sub
          exact ⟨congrArg Val.int (by simp), rfl⟩
        · apply eval_let_result (.int (i + 1))
          · exact Eval.add ⟨rfl, rfl⟩
          · rw [hstar_comm] at hs
            refine eval_conseq ((triple_frame (hcell v p i) (ih (i + 1))) s hs) ?_
            intro _ h' hh'
            change hseg (List.replicate (xs.length + 1) v) p i h'
            rw [List.replicate_succ, hseg, hstar_comm]
            exact hh' 

-- 
-- Lemma triple_array_make_hseg : forall n v,
--   n >= 0 ->
--   triple (val_array_make n v)
--     \[]
--     (funloc p => hheader (abs n) p \* hseg (LibList.make (abs n) v) p 0).
-- Proof using.
--   introv Hn. xwp. xapp. xapp. intros q Hq.
--   math_rewrite (abs (n+1) = S (abs n)). rew_listx. simpl.
--   xapp. xchange* <- (hheader_eq q). xchange <- hseg_eq_hrange.
--   xapp triple_array_fill. rew_listx*. xval. xsimpl*.
--   applys himpl_of_eq; fequals_rec; math.
-- Qed.

theorem triple_array_make_hseg (n : Int) (v : Val) (hn : 0 ≤ n) :
    triple (callArgs (.val val_array_make) [.val (.int n), .val v]) hempty (fun r h =>
      ∃ p, r = .loc p ∧ hstar (hheader n.natAbs p) (hseg (List.replicate n.natAbs v) p 0) h) := by
  intro h hh
  slf_beta
  apply eval_let_result (.int (n + 1))
  · exact Eval.add ⟨rfl, rfl⟩
  · refine Eval.letE (triple_alloc (n + 1) (by omega) h hh) ?_
    rintro _ h' ⟨p, rfl, heap⟩
    rw [hstar_comm, hstar_hpure_l] at heap
    have ncast := Int.natAbs_of_nonneg hn
    have mcast := Int.natAbs_of_nonneg (show 0 ≤ n + 1 by omega)
    have count : (n + 1).natAbs = n.natAbs + 1 := by omega
    obtain ⟨_, heap⟩ := heap
    rw [count, List.replicate_succ] at heap
    change hstar (hsingle p .uninit) (hrange (List.replicate n.natAbs .uninit) (p + 1)) h' at heap
    rw [← hseg_eq_hrange] at heap
    let tail := hseg (List.replicate n.natAbs .uninit) p 0
    apply Eval.seq (R := fun _ => hstar (hsingle p (.int n)) tail)
    · exact (triple_frame tail (SLF.Rules.triple_set p .uninit (.int n))) h' heap
    · intro _ h₁ h₁ok
      rw [hstar_comm] at h₁ok
      have fill := triple_array_fill n (List.replicate n.natAbs .uninit) p 0 v
        (by simpa only [List.length_replicate] using ncast.symm)
      refine Eval.seq ((triple_frame (hsingle p (.int n)) fill) h₁ h₁ok) ?_
      intro _ h₂ h₂ok
      rw [hstar_comm] at h₂ok
      exact Eval.val ⟨p, rfl, by simpa only [hheader, ncast] using h₂ok⟩

-- 
-- (** Finally, the proofs of specifications expressed in terms of [harray]. *)
-- 마지막으로 [harray]로 표현한 명세를 증명한다.
-- 
-- Lemma triple_array_get : forall L p i,
--   0 <= i < length L ->
--   triple (val_array_get p i)
--     (harray L p)
--     (fun r => \[r = LibList.nth (abs i) L] \* harray L p).
-- Proof using.
--   introv M. xtriple. unfold harray. xapp triple_array_get_hseg. { math. }
--   math_rewrite (i - 0 = i). xsimpl*.
-- Qed.

theorem triple_array_get (xs : List Val) (p : Nat) (i : Int) (hi : 0 ≤ i ∧ i < xs.length) :
    triple (callArgs (.val val_array_get) [.val (.loc p), .val (.int i)]) (harray xs p)
      (fun r => hstar (hpure (r = cellAt xs i.natAbs)) (harray xs p)) := by
  have pos := Int.natAbs_of_nonneg hi.1
  obtain ⟨F, he, _⟩ := array_split_cell xs i.natAbs p (by omega)
  rw [he, pos]
  exact triple_conseq (triple_frame F (triple_array_get_hcell _ p i)) (SLF.Himpl.himpl_refl _)
    (fun _ _ hh => hstar_assoc _ _ _ ▸ hh)

-- 
-- Lemma triple_array_set : forall L p i v,
--   0 <= i < length L ->
--   triple (val_array_set p i v)
--     (harray L p)
--     (fun _ => harray (LibList.update (abs i) v L) p).
-- Proof using.
--   introv M. xtriple. unfold harray. xapp triple_array_set_hseg. { math. }
--   math_rewrite (i - 0 = i). rew_listx. xsimpl*.
-- Qed.

theorem triple_array_set (xs : List Val) (p : Nat) (i : Int) (v : Val) (hi : 0 ≤ i ∧ i < xs.length) :
    triple (callArgs (.val val_array_set) [.val (.loc p), .val (.int i), .val v]) (harray xs p)
      (fun _ => harray (xs.set i.natAbs v) p) := by
  have pos := Int.natAbs_of_nonneg hi.1
  obtain ⟨F, he, replace⟩ := array_split_cell xs i.natAbs p (by omega)
  rw [he, replace, pos]
  exact triple_frame F (triple_array_set_hcell p i v _)

-- 
-- Lemma triple_array_length : forall L p,
--   triple (val_array_length p)
--     (harray L p)
--     (fun r => \[r = length L] \* harray L p).
-- Proof using.
--   intros. xtriple. unfold harray. xapp triple_array_length_hheader. xsimpl*.
-- Qed.

theorem triple_array_length (xs : List Val) (p : Nat) :
    triple (.app (.val val_array_length) (.val (.loc p))) (harray xs p)
      (fun r => hstar (hpure (r = .int xs.length)) (harray xs p)) :=
  triple_conseq (triple_frame (hseg xs p 0) (triple_array_length_hheader xs.length p))
    (SLF.Himpl.himpl_refl _) (fun _ _ hh => hstar_assoc _ _ _ ▸ hh)

-- 
-- Lemma triple_array_make : forall n v,
--   n >= 0 ->
--   triple (val_array_make n v)
--     \[]
--     (funloc p => harray (LibList.make (abs n) v) p).
-- Proof using.
--   intros. xtriple. unfold harray. xapp triple_array_make_hseg. { math. }
--   rew_listx. xsimpl*.
-- Qed.

theorem triple_array_make (n : Int) (v : Val) (hn : 0 ≤ n) :
    triple (callArgs (.val val_array_make) [.val (.int n), .val v]) hempty (fun r h =>
      ∃ p, r = .loc p ∧ harray (List.replicate n.natAbs v) p h) := by
  simpa only [harray, List.length_replicate] using triple_array_make_hseg n v hn

-- 
-- End Realization.
-- 
-- (* ################################################################# *)
-- (** * Appendix *)
-- * 부록
-- 
-- (* ================================================================= *)
-- (** ** Verification of the Pivot Function *)
-- ** 피벗 함수의 검증
-- 
-- Module Pivot.
-- Import QuickSort.
-- Local Ltac auto_star ::= eauto with maths.
-- 
-- (** For completeness, we include the formal verification of the [pivot]
--     function. The proof is unfortunately rather cluttered with reasoning about
--     the [vals_int] conversion function. The need for it stems from the fact that
--     we are reasoning on untyped code. The actual CFML tool provides reasoning
--     rule for well-typed code, and is thereby avoids all this kind of clutter.
-- 빠짐없이 살펴보기 위해 [pivot] 함수의 형식 검증도 싣는다. 아쉽게도 증명에는 변환 함수 [vals_int]를
-- 다루는 세부 단계가 많이 들어간다. 타입이 없는 코드를 대상으로 추론하기 때문이다. 실제 CFML
-- 도구는 타입이 올바른 코드에 맞는 추론 규칙을 제공하므로 이런 번거로움을 피할 수 있다.
-- 
--     We consider a simple, unoptimized implementation of the [pivot] function.
--     This implementation is recursive and performs a series of [swap] operations.
-- 여기서는 [pivot]의 단순한 구현을 살펴본다. 별도의 최적화 없이 재귀적으로 동작하며 [swap] 연산을
-- 여러 차례 수행한다.
-- 
-- OCaml:
-- 
--    let swap =
--     fun p j1 j2 ->
--       let x1 = p.(j1) in
--       let x2 = p.(j2) in
--       p.(j1) <- x2;
--       p.(j2) <- x1
-- 
--   let pivot p i n =
--     if n < 2 then i else begin
--       let j = i+1 in
--       let x = p.(i) in
--       let y = p.(j) in
--       if y <= x then begin
--         swap p i j;
--         pivot p j (n-1);
--       end else begin
--         swap p j k;
--         pivot p i (n-1)
--       end
-- pivot p i n은 n < 2이면 i를 반환한다. 그 밖에는 j = i+1로 놓고 p.(i)와 p.(j)를 각각 x와 y에
-- 읽는다. y <= x이면 swap p i j로 두 값을 맞바꾸고 pivot p j (n-1)을 호출한다. 그렇지 않으면 swap
-- p j k를 실행하고 pivot p i (n-1)을 호출한다.
-- *)
-- 
-- Definition val_array_swap : val :=
--   <{ fun 'p 'j1 'j2 =>
--       let 'x1 = val_array_get 'p 'j1 in
--       let 'x2 = val_array_get 'p 'j2 in
--       val_array_set 'p 'j1 'x2;
--       val_array_set 'p 'j2 'x1 }>.

def val_array_swap : Val :=
  (.fn "p"
    (.fn "j1"
      (.fn "j2"
        (.letE "x1" (callArgs (.val val_array_get) [(.var "p"), (.var "j1")])
          (.letE "x2" (callArgs (.val val_array_get) [(.var "p"), (.var "j2")])
            (.seq (callArgs (.val val_array_set) [(.var "p"), (.var "j1"), (.var "x2")])
              (callArgs (.val val_array_set) [(.var "p"), (.var "j2"), (.var "x1")])))))))

-- 
-- Definition val_pivot : val :=
--   <{ fix 'f 'p 'i 'n =>
--        let 'b = 'n < 2 in
--        if 'b then
--          'i
--        else
--          let 'x = val_array_get 'p 'i in
--          let 'j = 'i + 1 in
--          let 'y = val_array_get 'p 'j in
--          let 'm = 'n - 1 in
--          let 'c = 'y <= 'x in
--          if 'c then
--            val_array_swap 'p 'i 'j;
--            'f 'p 'j 'm
--          else
--            let 'k = 'i + 'm in
--            val_array_swap 'p 'j 'k;
--            'f 'p 'i 'm }>.

def val_pivot : Val :=
  (.fix "f" "p"
    (.fn "i"
      (.fn "n"
        (.letE "b" (binary .lt (.var "n") (.val (.int 2)))
          (.ite (.var "b")
            (.var "i")
            (.letE "x" (callArgs (.val val_array_get) [(.var "p"), (.var "i")])
              (.letE "j" (binary .add (.var "i") (.val (.int 1)))
                (.letE "y" (callArgs (.val val_array_get) [(.var "p"), (.var "j")])
                  (.letE "m" (binary .sub (.var "n") (.val (.int 1)))
                    (.letE "c" (binary .le (.var "y") (.var "x"))
                      (.ite (.var "c")
                        (.seq (callArgs (.val val_array_swap) [(.var "p"), (.var "i"), (.var "j")])
                          (callArgs (.var "f") [(.var "p"), (.var "j"), (.var "m")]))
                        (.letE "k" (binary .add (.var "i") (.var "m"))
                          (.seq (callArgs (.val val_array_swap) [(.var "p"), (.var "j"), (.var "k")])
                            (callArgs (.var "f") [(.var "p"), (.var "i"), (.var "m")]))))))))))))))

-- 
-- (** We first state a specialized version of [array_get] for array segments
--     storing integer values. *)
-- 먼저 정수 값을 저장한 배열 구간에 맞추어 [array_get]의 명세를 제시한다.
-- 
-- Lemma triple_array_get_hseg_vals_int : forall (L:list int) p i j,
--   0 <= i - j < length L ->
--   triple (val_array_get p i)
--     (hseg (vals_int L) p j)
--     (fun r => \[r = LibList.nth (abs (i-j)) L] \* hseg (vals_int L) p j).
-- Proof using.
--   introv M. xtriple. xapp triple_array_get_hseg. { rew_list. math. }
--   xsimpl. unfolds vals_int. rewrite nth_map.   fequals. math.
-- Qed.

theorem triple_array_get_hseg_vals_int (xs : List Int) (p : Nat) (i j : Int)
    (ok : 0 ≤ i - j ∧ i - j < xs.length) :
    triple (callArgs (.val val_array_get) [.val (.loc p), .val (.int i)]) (hseg (vals_int xs) p j)
      (fun r => hstar (hpure (r = .int (xs[(i-j).natAbs]?.getD 0))) (hseg (vals_int xs) p j)) := by
  have pos := Int.natAbs_of_nonneg ok.1
  have hlen : (i-j).natAbs < xs.length := by omega
  have item : cellAt (vals_int xs) (i-j).natAbs = .int (xs[(i-j).natAbs]?.getD 0) := by
    simp [cellAt, vals_int, List.getElem?_eq_getElem hlen, hlen]
  rw [← item]
  exact triple_array_get_hseg _ p i j (by simpa [vals_int] using ok)

-- 
-- (** Next, we verify the [swap] function, which permutes elements at two indices
--     inside a given array segment. *)
-- 다음으로 주어진 배열 구간에서 두 인덱스의 원소를 맞바꾸는 [swap] 함수를 검증한다.
-- 
-- Lemma triple_array_swap_seg : forall p i j1 j2 (L:list val),
--   0 <= j1-i < length L ->
--   0 <= j2-i < length L ->
--   triple (val_array_swap p j1 j2)
--     (hseg L p i)
--     (fun _ =>
--       hseg (LibList.update (abs (j2-i)) (LibList.nth (abs (j1-i)) L)
--            (LibList.update (abs (j1-i)) (LibList.nth (abs (j2-i)) L) L)) p i).
-- Proof using.
--   introv Hj1 Hj2. xwp.
--   xapp triple_array_get_hseg. { math. }
--   xapp triple_array_get_hseg. { math. }
--   xapp triple_array_set_hseg. { math. }
--   xapp triple_array_set_hseg. { rew_listx. math. } xsimpl.
-- Qed.

theorem triple_array_swap_seg (p : Nat) (i j₁ j₂ : Int) (xs : List Val)
    (h₁ : 0 ≤ j₁ - i ∧ j₁ - i < xs.length) (h₂ : 0 ≤ j₂ - i ∧ j₂ - i < xs.length) :
    triple (callArgs (.val val_array_swap) [.val (.loc p), .val (.int j₁), .val (.int j₂)]) (hseg xs p i)
      (fun _ => hseg ((xs.set (j₁-i).natAbs (cellAt xs (j₂-i).natAbs)).set
        (j₂-i).natAbs (cellAt xs (j₁-i).natAbs)) p i) := by
  intro h hh
  slf_beta
  refine eval_let_read _ _ (triple_array_get_hseg xs p j₁ i h₁ h hh) ?_
  intro s hs
  refine eval_let_read _ _ (triple_array_get_hseg xs p j₂ i h₂ s hs) ?_
  intro h' h'ok
  refine Eval.seq (triple_array_set_hseg xs p j₁ i _ h₁ h' h'ok) ?_
  intro _ s' s'ok
  exact triple_array_set_hseg _ p j₂ i _ (by simpa using h₂) s' s'ok

-- 
-- (** We derive a specification for [swap] specialized for the case where the
--     elements appear in array segments. *)
-- 맞바꿀 원소가 배열 구간 안에서 어디에 놓이는지에 맞추어 [swap] 명세를 유도한다.
-- 
-- Lemma triple_array_swap_seg_lists : forall L1 L2 L3 x y p i j1 j2,
--   j1 = i + length L1 ->
--   j2 = i + length L1 + 1 + length L2 ->
--   triple (val_array_swap p j1 j2)
--     (hseg (L1 ++ x :: L2 ++ y :: L3) p i)
--     (fun _ => hseg (L1 ++ y :: L2 ++ x :: L3) p i).
-- Proof using.
--   hint Inhab_val. introv H1 H2. xapp triple_array_swap_seg; rew_list*.
--   applys himpl_of_eq. fequal.
--   math_rewrite (abs (j1 - i) = length L1).
--   math_rewrite (abs (j2 - i) = (length L1 + 1 + length L2)%nat).
--   rewrite nth_middle; [|rew_list*].
--   asserts_rewrite (L1 ++ x :: L2 ++ y :: L3 = (L1 ++ x :: L2) ++ y :: L3).
--   { rew_list*. }
--   rewrite nth_middle; [|rew_list*]. rew_list.
--   rewrite* update_middle.
--   asserts_rewrite (L1 & y ++ L2 ++ y :: L3 = (L1 & y ++ L2) ++ y :: L3).
--   { rew_list*. }
--   rewrite* update_middle; rew_list*.
-- Qed.
-- 
-- (** We also derive a specification for [swap] specialized for the case where it
--     permutes an element with itself. *)
-- 같은 원소를 자기 자신과 맞바꾸는 경우에 대한 [swap] 명세도 유도한다.
-- 
-- Lemma triple_array_swap_seg_self : forall L p i j1 j2,
--   0 <= j1 - i < length L ->
--   j2 = j1 ->
--   triple (val_array_swap p j1 j2)
--     (hseg L p i)
--     (fun _ => hseg L p i).
-- Proof using.
--   introv H1 ->. xapp* triple_array_swap_seg.
--   do 2 rewrite* LibList.update_nth_same.
-- Qed.

theorem triple_array_swap_seg_self (xs : List Val) (p : Nat) (i j₁ j₂ : Int)
    (h₁ : 0 ≤ j₁ - i ∧ j₁ - i < xs.length) (same : j₂ = j₁) :
    triple (callArgs (.val val_array_swap) [.val (.loc p), .val (.int j₁), .val (.int j₂)]) (hseg xs p i)
      (fun _ => hseg xs p i) := by
  subst j₂
  have pos := Int.natAbs_of_nonneg h₁.1
  have hk : (j₁-i).natAbs < xs.length := by omega
  have reset : xs.set (j₁-i).natAbs (cellAt xs (j₁-i).natAbs) = xs := by
    simp [cellAt, List.getElem?_eq_getElem hk]
  simpa only [reset] using triple_array_swap_seg p i j₁ j₁ xs h₁ h₁

-- 
-- (** We are now ready to prove the [pivot] function. For the recursion, we need
--     to furthermore assert in the postcondition that the pivot value [x] is, at
--     each recursive call, located at the head of the segment on which the
--     recursive call is performed. This property is captured by the additional
--     assertion [x = LibList.nth 0%nat L]. This assertion was not needed for the
--     verification of [quicksort]. *)
-- 이제 [pivot] 함수를 증명할 준비가 되었다. 재귀 호출을 다루려면 호출할 때마다 피벗 값 [x]가 그
-- 호출이 처리하는 구간의 맨 앞에 있다는 사실을 사후조건에 추가해야 한다. 이를 나타내는 조건이
-- [x = LibList.nth 0%nat L]이다. 앞서 [quicksort]를 검증할 때는 이 조건까지 필요하지 않았다.
-- 
-- Lemma triple_pivot' : forall n p i L,
--   n = length L ->
--   n >= 1 ->
--   triple (val_pivot p i n)
--     (hseg (vals_int L) p i)
--     (fun r => \exists j, \[r = val_int j] \*
--               \exists x L' L1 L2, hseg (vals_int L') p i \* \[
--                   permut L L'
--                /\ x = LibList.nth 0%nat L
--                /\ L' = L1 ++ x :: L2
--                /\ j - i = length L1
--                /\ list_of_le x L1
--                /\ list_of_gt x L2 ]).
-- Proof using.
--   intros n. induction_wf IH: (downto 0) n; introv HL Hn. xwp.
--   xapp. xif; intros C.
--   { xval. xsimpl (>> i (LibList.nth 0%nat L) L (@nil int) (@nil int)).
--     { auto. }
--     { destruct L as [|x [|]]; rew_list in *; try (false; math). splits.
--       { applys permut_refl. }
--       { rew_listx*. }
--       { rew_listx*. }
--       { math. }
--       { applys Forall_nil. }
--       { applys Forall_nil. } } }
--   { xapp* triple_array_get_hseg_vals_int.
--     xapp. xapp* triple_array_get_hseg_vals_int.
--     xapp. xapp.
--     math_rewrite (abs (i - i) = 0%nat).
--     math_rewrite (abs (i + 1 - i) = 1%nat).
--     lets* (x&L'&->): length_pos_inv_cons L. rew_list in *.
--     lets* (y&L''&->): length_pos_inv_cons L'. rew_listx.
--     xif; intros C'.
--     { xapp (>> triple_array_swap_seg_lists
--              (@nil val) (@nil val) (vals_int L'')); rew_list*.
--       xchange hseg_cons. rew_list in *. xapp (>> IH (x::L'')); rew_list*.
--       intros j' x' L' L1' L2' (HP&Hx&HE&Hji&Hle&Hgt). rew_listx in Hx. subst x'.
--       xchange <- hseg_cons. xsimpl* (>> j' x (y::L') (y::L1') L2'). splits.
--       { subst L'. applys permut_trans. applys permut_swap_first_two.
--         applys* permut_cons. }
--       { subst L'. rew_list*. }
--       { subst L'. rew_list*. }
--       { rew_list*. }
--       { applys* Forall_cons. }
--       { auto. } }
--     { xapp. tests Cend: (L'' = nil).
--       { rew_listx in *. xapp triple_array_swap_seg_self; rew_list*.
--         change (val_int x::val_int y::nil) with ((val_int x::nil) & val_int y).
--         xchange hseg_last. xapp (>> IH (x::nil)); rew_list*.
--         intros j' L' x' L1' L2' (HP&Hx&HE&Hji&Hle&Hgt).
--         lets HEQ: permut_length HP. subst L'. subst x'. rew_list in *.
--         asserts ->: (L1' = nil). applys* length_zero_inv.
--         asserts ->: (L2' = nil). applys* length_zero_inv.
--         xchange hseg_last_r. { rew_listx. math. } rew_listx.
--         xsimpl* (>> j' x (x::y::nil) (@nil int) (y::nil)); rew_listx. splits*.
--         { applys permut_refl. }
--         { applys* Forall_cons. } }
--       { lets* (z&L'''&->): list_neq_nil_inv_last L''. rew_listx in *.
--          xapp (>> triple_array_swap_seg_lists (val_int x :: nil)
--           (vals_int L''') (@nil val) y z); rew_list*.
--          replace (val_int x :: val_int z :: vals_int L''' & val_int y)
--            with ((val_int x :: val_int z :: vals_int L''') & val_int y);
--            [|rew_list*].
--          xchange hseg_last.
--          xapp (>> IH (x::z::L''')); rew_list*.
--          intros j' x' L' L1' L2' (HP&Hx&HE&Hji&Hle&Hgt).
--          lets HEQ: permut_length HP. rew_listx in *. subst x'.
--          xchange hseg_last_r. { rew_list*. }
--          xsimpl* (>> j' x (L1' ++ x :: L2' & y) L1' (L2'&y)). splits*.
--          { subst L'. applys permut_trans. applys permut_swap_first_two.
--            applys permut_trans. applys permut_swap_first_last.
--            asserts_rewrite (L1' ++ x :: L2' & y = (L1' ++ x :: L2') & y).
--            { rew_list*. }
--            applys permut_last. applys permut_trans HP. applys permut_cons.
--            applys permut_sym. applys permut_swap_first_last. }
--          { subst L'. applys* Forall_last. }
--          { subst L'. rew_listx*. } } } }
-- Qed.
-- 
-- (** As mentioned earlier, the proof is longer than we would like it to be. (It
--     would be much simpler in the CFML tool, where invariants need not mention
--     the [vals_int] conversion function.) *)
-- 앞서 말했듯이 이 증명은 기대보다 길다. CFML 도구에서는 불변식에 변환 함수 [vals_int]를 언급할
-- 필요가 없어 훨씬 간단해진다.
-- 
-- End Pivot.
-- 
-- (* 2026-08-24 10:09 *)



/-- The pivot and length operations are instantiated by the implementations above. -/
-- 피벗 연산과 길이를 구하는 연산에는 위에서 작성한 구현을 사용한다.
theorem triple_quicksort_safety (p : Nat) (i n : Int) (xs : List Val)
    (count : n = xs.length) (start : 0 ≤ i) :
    triple (callArgs (.val (val_quicksort val_pivot)) [.val (.loc p), .val (.int i), .val (.int n)])
      (hseg xs p i) (fun _ => hexists (fun ys : List Val =>
        hstar (hpure (ys.length = xs.length)) (hseg ys p i))) := by
  sorry

theorem triple_quicksort (p : Nat) (i n : Int) (xs : List Int)
    (count : n = xs.length) (start : 0 ≤ i) :
    triple (callArgs (.val (val_quicksort val_pivot)) [.val (.loc p), .val (.int i), .val (.int n)])
      (hseg (vals_int xs) p i) (fun _ => hexists (fun ys : List Int =>
        hstar (hpure (Permut xs ys ∧ Sorted ys)) (hseg (vals_int ys) p i))) := by
  sorry

theorem triple_quicksort_full (p : Nat) (xs : List Int) :
    triple (.app (.val (val_quicksort_full val_pivot val_array_length)) (.val (.loc p)))
      (harray (vals_int xs) p) (fun _ => hexists (fun ys : List Int =>
        hstar (hpure (Permut xs ys ∧ Sorted ys)) (harray (vals_int ys) p))) := by
  sorry
end SLF.Arrays
