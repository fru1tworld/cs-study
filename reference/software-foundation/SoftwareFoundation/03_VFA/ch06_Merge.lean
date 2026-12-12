import Std
import SoftwareFoundation.«03_VFA».ch02_Sort

namespace VFA.Merge

-- (** * Merge:  Merge Sort, With Specification and Proof of Correctness*)
-- * Merge: 병합 정렬의 명세와 정확성 증명
-- 
-- From VFA Require Import Perm.
-- From VFA Require Import Sort.
-- From Stdlib Require Import Recdef.  (* needed for [Function] feature *)
-- [Function] 기능을 사용하기 위해 필요하다.
-- 
-- (** Mergesort is a well-known sorting algorithm, normally presented
--     as an imperative algorithm on arrays, that has worst-case
--     O(n log n) execution time and requires O(n) auxiliary space.
-- 병합 정렬은 일반적으로 배열을 대상으로 한 명령형 알고리즘으로 소개된다. 최악의 경우에도 실행
-- 시간은 O(n log n)이고, 보조 공간은 O(n)이 필요하다.
-- 
--     The basic idea is simple: we divide the data to be sorted into two
--     halves, recursively sort each of them, and then
--     merge together the (sorted) results from each half:
-- 아이디어는 간단하다. 데이터를 반으로 나누고 각각 재귀적으로 정렬한 뒤, 정렬된 두 결과를 하나로
-- 병합한다.
-- 
--     [[
--     mergesort xs =
--       split xs into ys,zs;
--       ys' = mergesort ys;
--       zs' = mergesort zs;
--       return (merge ys' zs')
--     ]]
-- 
--     (As usual, if you are unfamiliar with mergesort see Wikipedia or
--     your favorite algorithms textbook.)
-- 병합 정렬이 낯설다면 위키백과나 익숙한 알고리즘 교재를 참고하자.
-- 
--     Mergesort on lists works essentially the same way: we split the
--     original list into two halves, recursively sort each sublist,
--     and then merge the two sublists together again.  The only
--     difference, compared to the imperative algorithm, is that splitting
--     the list takes O(n) rather than O(1) time; however, that
--     does not affect the asymptotic cost, since the merge step already
--     takes O(n) anyhow.
-- 리스트에서도 원리는 같다. 입력 리스트를 둘로 나누고 각 부분 리스트를 재귀적으로 정렬한 다음 두
-- 결과를 병합한다. 배열에서는 분할에 O(1) 시간이 들지만 리스트에서는 O(n)이 걸린다. 그래도 병합
-- 단계에 이미 O(n)이 필요하므로 전체의 점근적 비용은 달라지지 않는다.
-- *)
-- 
-- (* ================================================================= *)
-- (** ** Split and its properties *)
-- ** 리스트 분할과 그 성질
-- 
-- (** Let us try to write down the Gallina code for mergesort.
--     The first step is to write a splitting function. There are
--     several ways to do this, since the exact splitting method does
--     not matter as long as the results are (roughly) equal in size.
--     For example, if we know the length of the list, we could use that to split
--     at the half-way point. But here is an attractive alternative, which simply
--     alternates assigning the elements into left and right sublists:
-- Gallina로 병합 정렬을 작성해 보자. 우선 리스트를 둘로 나누는 함수가 필요하다. 분할 후 두
-- 리스트의 길이가 대략 같기만 하면 되므로 방법은 여러 가지다. 리스트 길이를 안다면 중간 지점에서
-- 나눌 수 있다. 여기서는 더 간단하게 원소를 왼쪽과 오른쪽 리스트에 번갈아 넣는다.
-- *)
-- 

def split : List α → List α × List α
  | [] => ([], [])
  | [x] => ([x], [])
  | x :: y :: xs =>
    let p := split xs
    (x :: p.1, y :: p.2)

-- Fixpoint split {X:Type} (l:list X) : (list X * list X) :=
--   match l with
--   | [] => ([],[])
--   | [x] => ([x],[])
--   | x1::x2::l' =>
--     let (l1,l2) := split l' in
--     (x1::l1,x2::l2)
--   end.
-- 
-- (** Note: For generality, we made this function polymorphic, since the
--     type of the values in the list is irrelevant to the splitting process.
-- 분할 과정은 원소 타입과 무관하므로 여러 타입에 쓸 수 있도록 함수를 다형적으로 정의했다.
-- 
--     While this function is straightforward to define, it can be a bit challenging
--     to work with.  Let's try to prove the following lemma, which is obviously true:
-- 함수 정의는 간단하지만 성질을 증명하기는 조금 까다롭다. 보기에는 당연한 다음 보조정리를 증명해
-- 보자.
-- *)
-- 
-- Lemma split_len_first_try: forall {X} (l:list X) (l1 l2: list X),
--     split l = (l1,l2) ->
--     length l1 <= length l /\
--     length l2 <= length l.
-- Proof.
--   induction l; intros.
--   - inv H. simpl. lia.
--   - destruct l as [| x l'].
--     + inv H.
--       split; simpl; auto.
--     + inv H. destruct (split l') as [l1' l2'] eqn:E. inv H1.
--       (* We're stuck! The IH talks about [split (x::l')] but we
--          only know aobut [split (a::x::l')]. *)
-- 여기서 막힌다. 귀납 가설은 [split (x::l')]에 관한 것인데 우리가 아는 것은 [split (a::x::l')]에
-- 관한 사실뿐이다.
-- Abort.
-- 
-- (** The problem here is that the standard induction principle for lists
--     requires us to show that the property being proved follows for
--     any non-empty list if it holds for the tail of that list.
--     What we want here is a "two-step" induction principle, that instead requires
--     us to show that the property being proved follows for a list of
--     length at least two, if it holds for the tail of the tail of that list.
--     Formally:
-- 표준 리스트 귀납법에서는 비어 있지 않은 리스트의 꼬리에 성질이 성립한다고 가정하고 전체
-- 리스트에서도 성립함을 보여야 한다. 지금 필요한 것은 두 칸씩 진행하는 귀납법이다. 길이가 2 이상인
-- 리스트에서는 앞의 두 원소를 제거한 리스트에 성질이 성립한다고 가정해야 한다. 이를 형식화하면
-- 다음과 같다.
-- *)
-- 

def list_ind2_principle : Prop :=
  ∀ (A : Type) (P : List A → Prop), P [] → (∀ a, P [a]) →
    (∀ a b l, P l → P (a :: b :: l)) → ∀ l, P l

-- Definition list_ind2_principle:=
--     forall (A : Type) (P : list A -> Prop),
--       P [] ->
--       (forall (a:A), P [a]) ->
--       (forall (a b : A) (l : list A), P l -> P (a :: b :: l)) ->
--       forall l : list A, P l.
-- 
-- (** If we assume the correctness of this "non-standard" induction principle,
--     our [split_len] proof is easy, using a form of the [induction] tactic
--     that lets us specify the induction principle to use:
-- 이 비표준 귀납 원리가 옳다고 가정하면 [split_len]은 쉽게 증명할 수 있다. 사용할 귀납 원리를 직접
-- 지정하는 형태의 [induction] 전술을 쓰면 된다.
-- *)
-- 

theorem split_len' (ind : list_ind2_principle) {A : Type} (l l₁ l₂ : List A)
    (h : split l = (l₁,l₂)) : l₁.length ≤ l.length ∧ l₂.length ≤ l.length := by
  have bounds : ∀ s : List A, (split s).1.length ≤ s.length ∧ (split s).2.length ≤ s.length := by
    apply ind
    · simp [split]
    · intro a; simp [split]
    · intro a b s ih
      simp only [split, List.length_cons]
      omega
  simpa [h] using bounds l

-- Lemma split_len': list_ind2_principle ->
--     forall {X} (l:list X) (l1 l2: list X),
--     split l = (l1,l2) ->
--     length l1 <= length l /\
--     length l2 <= length l.
-- Proof.
--   unfold list_ind2_principle; intro IP.
--   induction l using IP; intros.
--   - inv H. lia.
--   - inv H. simpl; lia.
--   - inv H. destruct (split l) as [l1' l2']. inv H1.
--     simpl.
--     destruct (IHl l1' l2') as [P1 P2]; auto; lia.
-- Qed.
-- 
-- (** We still need to prove [list_ind2_principle].  There are several
--     ways to do this, but one direct way is to write an explicit proof
--     term, thus: *)
-- 아직 [list_ind2_principle] 자체를 증명해야 한다. 방법은 여러 가지지만 증명 항을 직접 작성하는
-- 방법이 간단하다.
-- 

theorem list_ind2 : list_ind2_principle := by
  intro A P nil one two
  let rec go : (l : List A) → P l
    | [] => nil
    | [x] => one x
    | a :: b :: l => two a b l (go l)
  exact go

-- Definition list_ind2 :
--   forall (A : Type) (P : list A -> Prop),
--       P [] ->
--       (forall (a:A), P [a]) ->
--       (forall (a b : A) (l : list A), P l -> P (a :: b :: l)) ->
--       forall l : list A, P l :=
--   fun (A : Type)
--       (P : list A -> Prop)
--       (H : P [])
--       (H0 : forall a : A, P [a])
--       (H1 : forall (a b : A) (l : list A), P l -> P (a :: b :: l))  =>
--     fix IH (l : list A) :  P l :=
--     match l with
--     | [] => H
--     | [x] => H0 x
--     | x::y::l' => H1 x y l' (IH l')
--     end.
-- 
-- (** Here, the [fix] keyword defines a local recursive function [IH]
--     of type [forall l:list A, P l], which is returned as the overall value of
--     [list_ind2]. As usual, this function must be obviously terminating
--     to Coq (which it is because the recursive call is on a sublist [l']
--     of the original argument [l]) and the [match] must be exhaustive over
--     all possible lists (which it evidently is).
-- 여기서 [fix]는 [forall l:list A, P l] 타입의 지역 재귀 함수 [IH]를 정의한다. [list_ind2]가
-- 반환하는 값이 바로 이 함수다. Coq가 종료를 확인할 수 있어야 하는데, 재귀 호출의 인자가 원래 [l]의
-- 부분 리스트 [l']이므로 조건을 충족한다. [match] 역시 가능한 모든 리스트의 형태를 빠짐없이
-- 다룬다.
-- *)
-- 
-- (** With our induction principle in hand, we can finally prove
--     [split_len] free and clear:
-- 이제 귀납 원리를 증명했으니 가정 없이 [split_len]을 증명할 수 있다.
-- *)
-- 

theorem split_len {A : Type} (l l₁ l₂ : List A) (h : split l = (l₁,l₂)) :
    l₁.length ≤ l.length ∧ l₂.length ≤ l.length := split_len' list_ind2 l l₁ l₂ h

-- Lemma split_len: forall {X} (l:list X) (l1 l2: list X),
--     split l = (l1,l2) ->
--     length l1 <= length l /\
--     length l2 <= length l.
-- Proof.
--  apply (@split_len' list_ind2).
-- Qed.
-- 
-- (** **** Exercise: 3 stars, standard (split_perm) *)
-- **** 연습문제: 별 3개, 표준 (split_perm)
-- 
-- (** Here's another fact about [split] that we will find useful later on.
-- [split]에 대해 나중에 유용하게 쓸 성질을 하나 더 증명하자.
-- *)
-- 

theorem split_perm (l l₁ l₂ : List α) : split l = (l₁,l₂) → l.Perm (l₁ ++ l₂) := by sorry

-- Lemma split_perm : forall {X:Type} (l l1 l2: list X),
--     split l = (l1,l2) -> Permutation l (l1 ++ l2).
-- Proof.
--   induction l as [| x | x1 x2 l1' IHl'] using list_ind2; intros.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Defining Merge *)
-- ** 병합 함수 정의하기
-- 
-- (** Next, we need a [merge] function, which takes two
--     sorted lists (of naturals) and returns their sorted result.
--     This would seem easy to write:
-- 다음으로 정렬된 두 자연수 리스트를 받아 정렬된 하나의 리스트를 반환하는 [merge]가 필요하다.
-- 다음처럼 쉽게 작성할 수 있을 듯하다.
-- 
--     [[
--     Fixpoint merge l1 l2 :=
--       match l1, l2 with
--       | [], _ => l2
--       | _, [] => l1
--       | a1::l1', a2::l2' =>
--           if a1 <=? a2 then a1 :: merge l1' l2 else a2 :: merge l1 l2'
--       end.
--     ]]
-- 
--     But Coq will reject this definition with the message:
-- 하지만 Coq는 다음 메시지와 함께 이 정의를 거부한다.
-- 
--     [[
--     Error: Cannot guess decreasing argument of fix.
--     ]]
-- 
--     Coq insists the every [Fixpoint] definition be structurally recursive
--     on some specified argument, meaning that at each recursive call the
--     callee is passed a value that is a sub-term of the caller's argument value.
--     This check guarantees that every [Fixpoint] is actually terminating.
-- Coq의 [Fixpoint]는 정해진 한 인자에 대해 구조 재귀해야 한다. 즉, 재귀 호출 때마다 그 자리에
-- 호출자가 받은 값의 부분 항을 넘겨야 한다. 이 검사로 모든 [Fixpoint]의 종료가 보장된다.
-- 
--     It is fairly obvious that this function is in fact terminating, because
--     at each call, either [l1] or [l2] is passed the tail of its original value.
--     But unfortunately, [Fixpoint] recursive calls must always decrease on
--     a _single fixed_ argument -- and neither [l1] nor [l2] will do. (That's
--     why Coq couldn't guess the one to use.)  We might reasonably wish
--     that Coq was a little smarter, but it isn't.
-- 실제로는 호출할 때마다 [l1] 또는 [l2]가 꼬리로 줄어들기 때문에 종료가 분명하다. 그러나
-- [Fixpoint]에서는 모든 호출에서 같은 인자가 줄어야 한다. [l1]도 [l2]도 항상 줄지는 않는다. 그래서
-- Coq가 어느 인자를 쓸지 알아내지 못한 것이다. Coq가 조금 더 영리하면 좋겠지만 여기까지다.
-- 
--     There are a number of ways to get around the problem of convincing
--     Coq that a function is actually terminating when the "natural" [Fixpoint]
--     doesn't work. In this case, a little creativity (or a peek at the Coq
--     library) might lead us to the following definition:
-- 자연스럽게 쓴 [Fixpoint]를 Coq가 받아들이지 않을 때 종료를 납득시키는 방법은 여러 가지다.
-- 이번에는 조금 다르게 생각하거나 Coq 라이브러리를 들여다보면 다음 정의를 떠올릴 수 있다.
-- *)
-- 

/-! 원문의 중첩 재귀에서는 바깥 함수가 첫 번째 리스트를, 안쪽 함수가
두 번째 리스트를 분해한다. 두 리스트 길이의 합으로 종료를 보이는 `merge`와
같은 선택을 하며, 어느 인자에서 구조 재귀하는지가 함수 모양에 드러난다. -/
private def consumeRight (x : Nat) (xs : List Nat) (mergeTail : List Nat → List Nat) :
    List Nat → List Nat
  | [] => x :: xs
  | y :: ys =>
    if x ≤ y then x :: mergeTail (y :: ys) else y :: consumeRight x xs mergeTail ys

def mergeStructural : List Nat → List Nat → List Nat
  | [] => fun ys => ys
  | x :: xs => consumeRight x xs (mergeStructural xs)

def merge : List Nat → List Nat → List Nat
  | [], ys => ys
  | x :: xs, [] => x :: xs
  | x :: xs, y :: ys =>
    if x ≤ y then x :: merge xs (y :: ys) else y :: merge (x :: xs) ys
termination_by xs ys => xs.length + ys.length
decreasing_by all_goals simp only [List.length_cons] <;> omega

-- Fixpoint merge l1 l2  {struct l1} :=
--   let fix merge_aux l2 :=
--   match l1, l2 with
--   | [], _ => l2
--   | _, [] => l1
--   | a1::l1', a2::l2' =>
--       if a1 <=? a2 then a1 :: merge l1' l2 else a2 :: merge_aux l2'
--   end
--   in merge_aux l2.
-- 
-- (** Coq accepts the outer definition because it is structurally
--     decreasing on [l1] (we specify that with the [{struct l1}] annotation,
--     although Coq would have guessed this even if we didn't write it),
--     and it accepts the inner definition because it is structurally recursive
--     on its (sole) argument. (Note that [let fix ... in ... end] is just a
--     mechanism for  defining a local recursive function.)
-- 바깥 정의는 [l1]에 대해 구조적으로 감소해서 Coq가 받아들인다. [{struct l1}]로 이를 명시했지만
-- 생략해도 추론할 수 있다. 안쪽 정의도 유일한 인자에 대해 구조 재귀한다. [let fix ... in ... end]는
-- 지역 재귀 함수를 정의하는 문법이다.
-- 
--     This definition will turn out to work pretty well; the only irritation
--     is that simplification will show the definition of [merge_aux], as
--     illustrated by the following examples.
-- 이 정의는 잘 동작한다. 다만 단순화할 때마다 [merge_aux]의 정의가 드러나 조금 번거롭다. 다음
-- 예에서 확인하자.
-- 
--     First, let's remind ourselves that Coq desugars a [match] over multiple
--     arguments into a nested sequence of matches:
-- 먼저 Coq가 여러 인자에 대한 [match]를 중첩된 패턴 매칭으로 풀어 쓴다는 점을 떠올리자.
-- *)
-- 
#print merge
#eval merge [1, 4] [2, 3]

-- Print merge.
-- 
-- (** ==> (after a little renaming for clarity)
-- 읽기 편하도록 이름을 조금 바꾼 결과는 다음과 같다.
-- 
--     [[
--     fix merge (l1 l2 : list nat) {struct l1} : list nat :=
--       let
--         fix merge_aux (l2 : list nat) : list nat :=
--           match l1 with
--           | [] => l2
--           | a1 :: l1' =>
--               match l2 with
--               | [] => l1
--               | a2 :: l2' =>
--                   if a1 <=? a2 then a1 :: merge l1' l2 else a2 :: merge_aux l2'
--               end
--           end in
--       merge_aux l2.
--     ]]
-- *)
-- 
-- (** Let's prove the following simple lemmas about [merge]:
-- [merge]에 대한 다음 간단한 보조정리를 증명해 보자.
-- *)
-- 

theorem merge2 (x y : Nat) (xs ys : List Nat) (h : x ≤ y) :
    merge (x :: xs) (y :: ys) = x :: merge xs (y :: ys) := by
  rw [merge, if_pos h]

-- Lemma merge2 : forall (x1 x2:nat) r1 r2,
--     x1 <= x2 ->
--     merge (x1::r1) (x2::r2) =
--     x1::merge r1 (x2::r2).
-- Proof.
--   intros.
--   simpl. (* This blows up in an unpleasant way, but we can
--       still make some sense of it.  Look at the
--       [(fix merge_aux ...)] term. It represents the
--       the local function [merge_aux] after the value of the
--       free variable [l1] has been substituted by [x1::r1],
--       the match over [l1] has been simplified to its
--       second arm (the non-empty case) and [x1] and [r1] have
--       been substituted for the pattern variables [a1] and [l1'].
--       The entire [fix] is applied to [r2], but Coq won't attempt
--       any further simplification until the structure of [r2]
--       is known. *)
-- 식이 복잡하게 펼쳐졌지만 [(fix merge_aux ...)] 항부터 살펴보면 이해할 수 있다. 이는 지역 함수
-- [merge_aux]에서 자유 변수 [l1]에 [x1::r1]을 대입한 것이다. [l1]에 대한 패턴 매칭은 비어 있지
-- 않은 두 번째 가지로 줄고, 패턴 변수 [a1]과 [l1']에는 각각 [x1]과 [r1]이 들어간다. 이 [fix]
-- 전체를 [r2]에 적용했지만 Coq는 [r2]의 구조가 드러날 때까지 더 단순화하지 않는다.
--   bdestruct (x1 <=? x2).
--   - auto.
--   - (* Since [H] and [H0] are contradictory, this case follows by [lia].
--        But (ignoring that for the moment), note that we can get further
--        simplification to occur if we give some structure to [l2]: *)
-- [H]와 [H0]가 모순이므로 이 경우는 [lia]로 끝낼 수 있다. 잠시 그 점을 제쳐 두고 보면, [l2]의
-- 구조를 드러내는 것만으로도 단순화가 한 단계 더 진행된다.
--     simpl. (* does nothing *)
-- 아무 변화가 없다.
--     destruct r2; simpl.  (* makes some progress *)
-- 단순화가 조금 진행된다.
--     + lia.
--     + lia.
-- Qed.
-- 

theorem merge_nil_l (l : List Nat) : merge [] l = l := by rw [merge]

-- Lemma merge_nil_l : forall l, merge [] l = l.
-- Proof.
--   intros. simpl.
--   (* Once again, we see a version of [merge_aux] specialized to
--   the value [l1 = nil]. Now we see only the first arm (the
--   empty case) of the [match] expression, which simply returns [l2];
--   in other words, here the [fix] is just the identity function.
--   And once again, the [fix] is applied to [l].  Irritatingly,
--   Coq _still_ refuses to perform the application unless [l]
--   is destructured first (even though the answer is always [l]). *)
-- 이번에도 [l1 = nil]인 경우로 특수화한 [merge_aux]가 보인다. 이번 [match]에는 빈 리스트에
-- 해당하는 첫 번째 가지밖에 남지 않고 그 가지는 [l2]를 그대로 반환한다. 즉 이 [fix]는 항등 함수다.
-- 그런데 또다시 [fix]가 [l]에 적용된 자리에서 멈춘다. 결과는 언제나 [l]인데도 Coq는 [l]을 경우별로
-- 분해해야 적용을 진행한다.
--   destruct l.
--   - auto.
--   - auto.
-- Qed.
-- 
-- (** Morals:
-- 여기서 기억할 점은 두 가지다.
-- 
--     (1) Even though the proof state involving local recursive
--         functions can can be hard to read, persevere!
-- (1) 지역 재귀 함수가 있는 증명 상태는 읽기 어려워도 차근차근 따라가자.
-- 
--     (2) If Coq won't simplify an "obvious" application, try destructing
--         the argument.
-- (2) 뻔해 보이는 함수 적용이 단순화되지 않으면 인자를 경우별로 분해해 보자.
-- 
--     We will defer stating and proving other properties of [merge] until later.
-- [merge]의 나머지 성질과 증명은 뒤에서 다룬다.
-- *)
-- 
-- (* ================================================================= *)
-- (** ** Defining Mergesort *)
-- ** 병합 정렬 정의하기
-- 
-- (** Finally, we need to define the main mergesort function itself.
--     Once again, we might hope to write something simple like this:
-- 이제 병합 정렬의 본체를 정의할 차례다. 이번에도 다음처럼 간결하게 쓰고 싶을 것이다.
-- 
--     [[
--     Fixpoint mergesort (l: list nat) :  list nat :=
--        let (l1,l2) := split l in
--        merge (mergesort l1) (mergesort l2).
--     ]]
-- 
--     Since this function has only one argument, Coq guesses that it is
--     intended to be structurally decreasing, but still
--     rejects the definition, this time with the complaint:
-- 인자가 하나뿐이므로 Coq는 이 인자에 대해 구조적으로 감소해야 한다고 추론한다. 하지만 이번에도
-- 다음 이유로 정의를 거부한다.
-- 
--     [[
--     Recursive call to mergesort has principal argument equal to
--     "l1" instead of a subterm of "l".
--     ]]
-- 
--     Again, the problem is that Coq has no way to know that [l1] and [l2]
--     are "smaller" than [l].  And this time, it is hard to complain that
--     Coq is being stupid, since the fact that [split] returns smaller
--     lists than it is passed is nontrivial.
-- 다시 말해 Coq는 [l1]과 [l2]가 [l]보다 작다는 사실을 알 수 없다. 이번에는 Coq 탓으로 돌리기도
-- 어렵다. [split]이 입력보다 작은 리스트를 돌려준다는 것은 자명한 사실이 아니다.
-- 
--     In fact, it isn't true! Consider the behavior of [split] on
--     empty or singleton lists...  This is case where Coq's totality
--     requirements can actually help us correct the definition of
--     our code.  What we really want to write is something more like:
-- 사실 항상 참인 것도 아니다. 빈 리스트나 원소 하나짜리 리스트에 [split]을 적용해 보자. 함수의
-- 전역성을 요구하는 Coq 덕분에 정의에서 빠진 부분을 발견한 셈이다. 실제로 작성하려던 코드는 다음에
-- 가깝다.
-- 
--     [[
--     Fixpoint mergesort (l: list nat) :  list nat :=
--         match l with
--         | [] => []
--         | [x] => [x]
--         | _ => let (l1,l2) := split l in merge (mergesort l1) (mergesort l2).
--     ]]
-- 
--     Now this function really is terminating!  But Coq still won't let us
--     write it with a [Fixpoint].  Instead, we need to use a mechanism
--     (there are several available) for defining functions that accommodates
--     an explicit way to show that the function only calls itself on smaller
--     arguments.   We will use the [Function] command:
-- 이제는 정말 종료하지만 여전히 [Fixpoint]로는 작성할 수 없다. 더 작은 인자에서만 재귀 호출한다는
-- 사실을 명시적으로 증명할 수 있는 정의 방식이 필요하다. 여러 방법 중 여기서는 [Function] 명령을
-- 사용한다.
-- *)
-- 

-- 원소가 하나면 첫 부분 리스트가 입력과 같다. 두 기저 사례를 따로 처리해야 한다.
example (x : Nat) : split [x] = ([x], []) := rfl
#eval split [1, 2, 3, 4, 5]

def mergesort : (l : List Nat) → List Nat
  | [] => []
  | [x] => [x]
  | x :: y :: xs =>
    merge (mergesort (x :: (split xs).1)) (mergesort (y :: (split xs).2))
termination_by l => l.length
decreasing_by
  all_goals
    have bounds := split_len xs (split xs).1 (split xs).2 rfl
    simp only [List.length_cons]
    omega

-- Function mergesort (l: list nat) {measure length l} :  list nat :=
--   match l with
--   | [] => []
--   | [x] => [x]
--   | _ => let (l1,l2) := split l in
--          merge (mergesort l1) (mergesort l2)
--   end.
-- 
-- (** [Function] is similar to [Fixpoint], but it lets us specify
--     an explicit _measure_ on the function arguments.
--     The annotation [{measure length l}] says that the function
--     [length] applied to argument [l] serves as a decreasing measure.
--     After processing this definition, Coq enters proof mode and demands
--     proofs that each recursive call is indeed on a shorter list.
--     Happily, we proved that fact already.
-- [Function]은 [Fixpoint]와 비슷하지만 함수 인자의 크기를 재는 척도를 명시할 수 있다.
-- [{measure length l}]는 인자 [l]에 [length]를 적용한 값이 감소 척도라는 뜻이다. 정의를 처리한
-- Coq는 증명 모드로 들어가 각 재귀 호출이 실제로 더 짧은 리스트를 받는지 증명하라고 한다. 이
-- 사실은 앞에서 이미 증명했다.
-- *)
-- 
-- Proof.
--   - (* recursive call on l1 *)
-- l1에 대한 재귀 호출
--     intros.
--     simpl in *. destruct (split l1) as [l1' l2'] eqn:E. inv teq1. simpl.
--     destruct (split_len _ _ _ E).
--     lia.
--   - (* recursive call on l2 *)
-- l2에 대한 재귀 호출
--     intros.
--     simpl in *. destruct (split l1) as [l1' l2'] eqn:E. inv teq1. simpl.
--     destruct (split_len _ _ _ E).
--     lia.
-- Defined.
-- 
-- (** Notice that the [Proof] must end with the keyword [Defined] rather
--     than [Qed]; if we don't do this, we won't be able to actually
--     compute with [mergesort].
-- [Proof]는 [Qed] 대신 [Defined]로 끝내야 한다. 그렇지 않으면 [mergesort]로 값을 계산할 수 없다.
-- 
--     Defining [mergesort] with [Function] rather than [Fixpoint] causes
--     the automatic generation of some useful auxiliary definitions that we
--     will need when working with it.
--     First, we get a lemma [mergesort_equation], which performs a one-level
--     unfolding of the function. *)
-- [mergesort]를 [Fixpoint] 대신 [Function]으로 정의하면 이후 증명에 필요한 보조 정의들이 자동
-- 생성된다. 첫 번째는 함수를 한 단계 펼치는 [mergesort_equation]이다.
-- 
-- `rw [mergesort]`은 입력 생성자에 해당하는 전개식을 선택한다.
example (x y : Nat) (xs : List Nat) : mergesort (x :: y :: xs) =
    merge (mergesort (x :: (split xs).1)) (mergesort (y :: (split xs).2)) := by
  rw [mergesort]

-- Check mergesort_equation.
-- 
-- (** ==>
-- 
--     [[
--     mergesort_equation
--      : forall l : list nat,
--        mergesort l =
--        match l with
--        | [] => []
--        | [x] => [x]
--        | x :: _ :: _ =>
--            let (l2, l3) := split l in merge (mergesort l2) (mergesort l3)
--        end
--     ]]
-- 
--     We should always use [apply mergesort_equation]
--     to simplify a call to [mergesort] rather than trying to [unfold] or [simpl]
--     it, which will lead to ugly or mysterious results.
-- [mergesort]의 호출을 단순화할 때는 [apply mergesort_equation]을 사용하자. [unfold]나 [simpl]을
-- 직접 사용하면 복잡하고 이해하기 어려운 결과가 나온다.
-- 
--     Second, we get an induction principle [mergesort_ind]; performing
--     induction using this principle can be much easier than trying to
--     use list induction over the argument [l].
-- 두 번째로 귀납 원리 [mergesort_ind]도 얻는다. 인자 [l]에 표준 리스트 귀납법을 적용하는 것보다 이
-- 원리를 쓰는 편이 훨씬 쉬울 수 있다.
-- *)
-- 
#check mergesort.induct

-- Check mergesort_ind.
-- 
-- (** ==>
--     [[
--     mergesort_ind
--      : forall P : list nat -> list nat -> Prop,
--        (forall l : list nat, l = [] -> P [] []) ->
--        (forall (l : list nat) (x : nat), l = [x] -> P [x] [x]) ->
--        (forall l _x : list nat,
--         l = _x ->
--         match _x with
--         | _ :: _ :: _ => True
--         | _ => False
--         end ->
--         forall l1 l2 : list nat,
--         split l = (l1, l2) ->
--         P l1 (mergesort l1) ->
--         P l2 (mergesort l2) -> P _x (merge (mergesort l1) (mergesort l2))) ->
--         forall l : list nat, P l (mergesort l)
--     ]]
-- *)
-- 
-- (* ================================================================= *)
-- (** ** Correctness: Sortedness *)
-- ** 정확성: 정렬 상태
-- 
-- (** As with insertion sort, our goal is to prove that mergesort produces
--     a sorted list that is a permutation of the original list, i.e. to prove
-- 삽입 정렬에서와 마찬가지로, 병합 정렬의 결과가 정렬되어 있고 원래 리스트의 순열임을 증명하는
-- 것이 목표다. 즉 다음을 증명한다.
-- 
--     [[
--     is_a_sorting_algorithm mergesort
--     ]]
-- 
--     We will start by showing that [mergesort] produces a sorted list.  The key
--     lemma is to show that [merge] of two sorted lists produces a sorted list.
--     It is perhaps easiest to break out a sub-lemma first:
-- 먼저 [mergesort]의 결과가 정렬되어 있음을 보이자. 핵심은 정렬된 두 리스트를 [merge]로 병합하면
-- 결과도 정렬되어 있다는 보조정리다. 다음 보조정리를 먼저 분리하면 증명이 한결 쉽다.
-- *)
-- 
-- (** **** Exercise: 2 stars, standard (sorted_merge1) *)
-- **** 연습문제: 별 2개, 표준 (sorted_merge1)

theorem sorted_merge1 (x a : Nat) (as' : List Nat) (b : Nat) (bs : List Nat) :
    x ≤ a → x ≤ b → VFA.Sort.Sorted (merge (a :: as') (b :: bs)) →
    VFA.Sort.Sorted (x :: merge (a :: as') (b :: bs)) := by sorry

-- Lemma sorted_merge1 : forall x x1 l1 x2 l2,
--     x <= x1 -> x <= x2 ->
--     sorted (merge (x1::l1) (x2::l2)) ->
--     sorted (x :: merge (x1::l1) (x2::l2)).
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 4 stars, standard (sorted_merge) *)
-- **** 연습문제: 별 4개, 표준 (sorted_merge)

theorem sorted_merge (l₁ : List Nat) : VFA.Sort.Sorted l₁ →
    ∀ l₂, VFA.Sort.Sorted l₂ → VFA.Sort.Sorted (merge l₁ l₂) := by sorry

-- Lemma sorted_merge : forall l1, sorted l1 ->
--                      forall l2, sorted l2 ->
--                      sorted (merge l1 l2).
-- Proof.
--   (* Hint: This is one unusual case where it is _much_ easier to do induction on
--      [l1] rather than on [sorted l1]. You will also need to do
--      nested inductions on [l2]. *)
-- 힌트: 이번에는 드물게 [sorted l1]보다 [l1] 자체에 귀납법을 적용하는 편이 훨씬 쉽다. 그 안에서
-- [l2]에 대해서도 다시 귀납법을 사용해야 한다.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (mergesort_sorts) *)
-- **** 연습문제: 별 2개, 표준 (mergesort_sorts)

theorem mergesort_sorts (l : List Nat) : VFA.Sort.Sorted (mergesort l) := by sorry

-- Lemma mergesort_sorts: forall l, sorted (mergesort l).
-- Proof.
--   apply mergesort_ind; intros. (* Note that we use the special induction principle. *)
-- 여기서는 앞서 구한 전용 귀납 원리를 사용한다.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Correctness: Permutation *)
-- ** 정확성: 순열
-- 
-- (** Finally, we must show that [mergesort] returns a permutation of its input.
-- 마지막으로 [mergesort]가 입력의 순열을 반환함을 보여야 한다.
-- 
--     As usual, the key lemma is for [merge].
-- 여기서도 핵심은 [merge]에 대한 보조정리다.
-- 
--     Incidentally, you are welcome to import the alternative characterizations
--     of permutations as multisets given in [Multiset] or [BagPerm]
--     and use that instead of [Permutation] if you think it will be easier.
--     (I'm not sure!)
-- 더 쉬울 것 같다면 [Multiset]이나 [BagPerm]에서 다룬 다중집합에 의한 순열의 특성화를 가져와
-- [Permutation] 대신 사용해도 좋다. (실제로 더 쉬운지는 나도 모르겠다!)
-- *)
-- 
-- (** **** Exercise: 3 stars, advanced (merge_perm) *)
-- **** 연습문제: 별 3개, 심화 (merge_perm)

theorem merge_perm (l₁ l₂ : List Nat) : (l₁ ++ l₂).Perm (merge l₁ l₂) := by sorry

-- Lemma merge_perm: forall (l1 l2: list nat),
--     Permutation (l1 ++ l2) (merge l1 l2).
-- Proof.
--   (* Hint: A nested induction on [l2] is required. *)
-- 힌트: 귀납법 안에서 [l2]에 다시 귀납법을 적용해야 한다.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, advanced (mergesort_perm) *)
-- **** 연습문제: 별 3개, 심화 (mergesort_perm)

theorem mergesort_perm (l : List Nat) : l.Perm (mergesort l) := by sorry

-- Lemma mergesort_perm: forall l, Permutation l (mergesort l).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Putting it all together: *)
-- 지금까지의 결과를 모아 보자.
-- 

theorem mergesort_correct : VFA.Sort.is_a_sorting_algorithm mergesort :=
  fun l => ⟨mergesort_perm l, mergesort_sorts l⟩

-- Theorem mergesort_correct:
--   is_a_sorting_algorithm mergesort.
-- Proof.
--   split.
--   apply mergesort_perm.
--   apply mergesort_sorts.
-- Qed.
-- 
-- (** $Date$ *)
-- 
-- (* 2026-08-24 09:43 *)

end VFA.Merge
