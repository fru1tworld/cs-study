import SoftwareFoundation.«05_VC».ch03_Verif_stack
import SoftwareFoundation.«05_VC».ch01_Verif_sumarray

-- https://softwarefoundations.cis.upenn.edu/vc-current/Verif_triang.html

-- (** * Verif_triang: A client of the stack functions *)
-- * Verif_triang: 스택 함수를 사용하는 프로그램
-- 
-- Require VC.Preface. (* Check for the right version of VST *)
-- VST 버전이 맞는지 확인한다.
-- Require Import VST.floyd.proofauto.
-- Require Import VST.floyd.library.
-- Require Import VC.stack.
-- #[export] Instance CompSpecs : compspecs. make_compspecs prog. Defined.
-- Definition Vprog : varspecs.  mk_varspecs prog. Defined.
-- 
-- (** Here are some functions (in [stack.c]) that are clients of the stack ADT.  First, push the numbers 1,2,...,n onto a stack, then pop the numbers off the stack and add them up.  This computes the nth triangular number, 1+2+...+n = n(n+1)/2.
-- 다음은 스택 추상 자료형을 사용하는 [stack.c]의 함수들이다. 먼저 1, 2, ..., n을 순서대로 스택에
-- 넣고, 다시 하나씩 꺼내면서 모두 더한다. 이렇게 구한 합은 n번째 삼각수 1+2+...+n = n(n+1)/2이다.
-- 
-- void push_increasing (struct stack *st, int n) {
--   int i;
--   i=0;
--   while (i<n) {
--      i++;
--      push(st,i);
--   }
-- }
-- 
-- int pop_and_add (struct stack *st, int n) {
--   int i=0;
--   int t, s=0;
--   while (i<n) {
--     t=pop(st);
--     s += t;
--     i++;
--   }
--   return s;
-- }
-- 
-- int main (void) {
--   struct stack *st;
--   int i,t,s;
--   st = newstack();
--   push_increasing(st, 10);
--   s = pop_and_add(st, 10);
--   return s;
-- }
-- 
-- Let's verify this program! *)
-- 이 프로그램을 검증해 보자.
-- 
-- (* ================================================================= *)
-- (** ** Proofs with integers *)
-- ** 정수에 관한 증명
-- 
-- (** The natural numbers have arithmetic axioms that are not very nice.
--    For example, you might expect that [a-b+b=a], but that's not true: *)
-- 자연수의 산술에서는 익숙한 법칙이 항상 성립하지 않는다. 예를 들어 [a-b+b=a]가 성립할 것 같지만
-- 그렇지 않다.
-- Lemma nat_sub_add_yuck:
--   ~ (forall a b: nat, a-b+b=a)%nat.
-- Proof.
-- intros.
-- intro.
-- specialize (H 0 1)%nat.
-- simpl in H. inversion H.
-- Qed.
-- 
-- (** This just shows that if the negative numbers did not exist, it would be
--   necessary to construct them!  In reasoning about programs, as in many other
--   kinds of mathematics, we should use the integers.  In Rocq the type is called [Z]. *)
-- 음수가 없다면 만들어서라도 써야 할 이유가 바로 여기에 있다. 다른 수학 분야에서처럼 프로그램의
-- 성질을 추론할 때도 정수를 사용하는 편이 좋다. Rocq에서 정수 타입의 이름은 [Z]다.
-- Lemma Z_sub_add_ok:
--   forall a b : Z, a-b+b=a.
-- Proof. intros. lia. Qed.
-- 
-- (** The Z type does have an inductive definition . . . *)
-- Z 타입에도 귀납적 정의가 있기는 하다.
-- Print Z.
-- (* Inductive Z : Set := Z0 : Z | Zpos : positive -> Z | Zneg : positive -> Z
-- 
--     but we generally prefer to reason _abstractly_ about Z, using the lemmas
--  in the Rocq library (that the Rocq developers proved from the inductive
--  definition).  The induction principle on Z, that's automatically derived
--  from this Inductive definition, is not the one we usually want to use! *)
-- 하지만 보통은 Rocq 개발자들이 그 귀납적 정의로부터 증명해 둔 라이브러리의 보조정리를 사용해 Z의
-- 성질을 _추상적으로_ 다룬다. 이 정의에서 자동으로 나오는 Z의 귀납 원리는 우리가 흔히 쓰고 싶은
-- 형태와 다르기 때문이다.
-- 
-- (** Let's consider a recursive function on Z, the function that turns
--    [5] into the list [5::4::3::2::1::nil].  In the natural numbers,
--    that's easy to define: *)
-- Z에서 [5]를 리스트 [5::4::3::2::1::nil]로 바꾸는 재귀 함수를 생각해 보자. 자연수에서는 쉽게
-- 정의할 수 있다.
-- 
-- Fixpoint decreasing_nat (n: nat) : list nat :=
--  match n with S n' => n :: decreasing_nat n' | O => nil end.
-- 
-- (** But in the integers [Z], we cannot simply pattern-match on successor ... *)
-- 반면 정수 [Z]에서는 후속자에 곧바로 패턴 매칭할 수 없다.
-- Fail Fixpoint decreasing_Z (n: Z) : list Z :=
--  match n with Z.succ n' => n :: decreasing_Z n' | 0 => nil end.
-- (** ... because Z.succ is a function, not a constructor. *)
-- Z.succ는 생성자가 아니라 함수이기 때문이다.
-- 
-- (** There are two ways we might define a function to produce a decreasing
--   list of Z.  First, we might use [Z.of_nat] and [Z.to_nat]: *)
-- Z 값이 감소하는 리스트를 만드는 함수는 두 가지 방법으로 정의할 수 있다. 첫 번째 방법은
-- [Z.of_nat]와 [Z.to_nat]를 사용하는 것이다.
-- 
-- Fixpoint decreasing_Z1_aux (n: nat) : list Z :=
--   match n with
--   | S n' => Z.of_nat n :: decreasing_Z1_aux n'
--   | O => nil
--   end.
-- Definition decreasing_Z1 (n: Z) : list Z :=
--      decreasing_Z1_aux (Z.to_nat n).
-- 
-- (** This will work, but in doing proofs the frequent conversion
--    between Z and nat will be awkward.  If possible, we'd like to stay
--    in the integers as much as possible.  So here's another way: *)
-- 이 방법도 동작하지만 증명할 때마다 Z와 nat 사이를 자주 변환해야 해서 번거롭다. 가능하다면 정수
-- 안에서 추론을 이어 가고 싶으므로 다음과 같은 방법을 쓸 수 있다.
-- 
-- Check Z_gt_dec. (*   : forall x y : Z, {x > y} + {~ x > y} *)
-- 
-- Function decreasing (n: Z) {measure Z.to_nat n}:=
--  if Z_gt_dec n 0 then n :: decreasing (n-1) else nil.
-- Proof.
-- (** When you define a Function, you must provide a [measure], that is,
--     a function from your argument-type (in this case Z) to the natural
--     numbers, and then you must prove that each recursive call within
--     the function body decreases the measure.  In this case, there's
--     only one recursive call, so there's just one proof obligation:
--     show that if [n>0] then  [Z.to_nat (n-1) < Z.to_nat n].  *)
-- Function을 정의할 때는 인수 타입(여기서는 Z)에서 자연수로 가는 함수 [measure]를 제시하고, 본문의
-- 모든 재귀 호출에서 이 척도가 감소함을 증명해야 한다. 여기서는 재귀 호출이 하나이므로 증명할
-- 조건도 하나다. [n>0]이면 [Z.to_nat (n-1) < Z.to_nat n]임을 보이면 된다.
-- lia.
-- Defined.  (* Terminate your [Function] declarations with [Defined] instead
--  of [Qed], so that Rocq will be able to use your function in computations. *)
-- Rocq가 함수를 계산에 사용할 수 있도록 [Function] 선언은 [Qed] 대신 [Defined]로 마쳐라.
-- 
-- (** **** Exercise: 2 stars, standard (Zinduction)
-- **** 연습문제: 별 2개, 표준 (Zinduction)
-- 
--     Rocq's standard induction principle for Z is not the one we usually
--    want, so let us define a more natural induction scheme: *)
-- Rocq의 Z 표준 귀납 원리는 우리가 보통 원하는 형태가 아니므로 더 자연스러운 귀납 원리를 정의해
-- 보자.
-- Lemma Zinduction: forall  (P: Z -> Prop),
--   P 0 ->
--   (forall i, 0 < i -> P (i-1) -> P i) ->
--   forall n, 0 <= n -> P n.
-- Proof.
-- intros.
-- rewrite <- (Z2Nat.id n) in * by lia.
-- set (j := Z.to_nat n) in *. clearbody j.
-- Check inj_S.  (* Hint!  this may be useful *)
-- 힌트: 이 보조정리를 활용할 수 있다.
-- Print Z.succ.  (* Hint!  [Z.succ(x)] unfolds to [x+1] *)
-- 힌트: [Z.succ(x)]를 펼치면 [x+1]이 된다.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** A theorem about the nth triangular number *)
-- *** n번째 삼각수에 관한 정리
-- 
-- Definition add_list: list Z -> Z := fold_right Z.add 0.
-- 
-- (** **** Exercise: 2 stars, standard (add_list_decreasing) *)
-- **** 연습문제: 별 2개, 표준 (add_list_decreasing)
-- 
-- (** Theorem:  the sum of the list  [(n)::(n-1):: ... :: 2::1] is [n*(n+1)/2]. *)
-- 정리: 리스트 [(n)::(n-1):: ... :: 2::1]의 합은 [n*(n+1)/2]이다.
-- 
-- Lemma add_list_decreasing_eq_alt: forall n,
--   0 <= n ->
--   (2 * (add_list (decreasing n)))%Z = (n * (n+1))%Z.
-- Proof.
--   intros.
--   pattern n; apply Zinduction.
--   - reflexivity.
--   - intros.
-- (** WARNING!  When using functions defined by [Function], don't unfold them!
--    Temporarily remove the (* comment *) brackets from the next line to see
-- 주의: [Function]으로 정의한 함수는 사용할 때 정의를 펼치지 말자. 다음 줄을 둘러싼
-- 주석
--    what happens! *)
-- 기호를 잠시 지워 보면 어떤 일이 일어나는지 알 수 있다.
-- (*  unfold decreasing. *)
-- 
-- (** Instead of unfolding [decreasing] we use the equation that Rocq automagically
--    defines for the Function.  Try the command [Search decreasing.] to see all
--    the reasoning principles that Rocq  defined for the new [Function].  We will
--    use this one: *)
-- [decreasing]을 펼치는 대신 Rocq가 Function에 대해 자동으로 만들어 준 등식을 사용한다.
-- [Search decreasing.]을 실행해 새 [Function]에 대해 Rocq가 어떤 추론 원리를 정의했는지 살펴보자.
-- 여기서는 다음 원리를 쓴다.
-- Check decreasing_equation.
-- 
--     rewrite decreasing_equation.
-- 
-- (** during the proof of this lemma, you may
-- find the [ring_simplify] tactic useful.  Read
-- about it in the Rocq reference manual.  Basically,
-- it takes formulas with multiplication and addition,
-- and simplifies them.  But you can do this without
-- [ring_simplify], using just ordinary rewriting
-- with lemmas about Z.add and Z.mul.  *)
-- 이 보조정리를 증명할 때 [ring_simplify] 전술이 유용할 수 있다. 이 전술은 덧셈과 곱셈이 있는 식을
-- 단순화한다. 자세한 내용은 Rocq 참고 설명서를 보라. [ring_simplify] 없이도 Z.add와 Z.mul의
-- 보조정리로 식을 다시 써서 증명할 수 있다.
-- (* FILL IN HERE *) Admitted.
-- 
-- Lemma add_list_decreasing_eq: forall n,
--   0 <= n ->
--   add_list (decreasing n) = n * (n+1) / 2.
-- Proof.
--   intros.
--   apply Z.div_unique_exact.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Definitions copied from Verif_stack.v
-- *** Verif_stack.v에서 가져온 정의
-- 
--     We repeat here some material from Verif_stack.v.  Normally we
--    would break the .c file into separate modules, and do our
--    Verifiable C proofs in separate modules; but for this example we
--    leave out the modules. Just skip down to "End of the material
--    repeated from Verif_stack.v". *)
-- 여기서는 Verif_stack.v의 내용을 일부 다시 사용한다. 보통은 .c 파일을 모듈로 나누고 Verifiable C
-- 증명도 모듈별로 작성하지만 이 예에서는 모듈 구분을 생략한다. Verif_stack.v에서 가져온 부분이
-- 끝났다는 표시까지 건너뛰어도 된다.
-- 
-- (**  Specification of linked lists in separation logic *)
-- 분리 논리로 작성한 연결 리스트의 명세
-- 
-- Fixpoint listrep (il: list Z) (p: val) : mpred :=
--  match il with
--  | i::il' => EX y: val,
--         malloc_token Ews (Tstruct _cons noattr) p *
--         data_at Ews (Tstruct _cons noattr) (Vint (Int.repr i),y) p *
--         listrep il' y
--  | nil => !! (p = nullval) && emp
--  end.
-- 
-- Lemma listrep_local_prop: forall il p, listrep il p |--
--         !! (is_pointer_or_null p  /\ (p=nullval <-> il=nil)).
-- Proof.
-- induction il; intro; simpl.
-- entailer!. intuition.
-- Intros y.
-- entailer!.
-- split; intros. subst.
-- eapply field_compatible_nullval; eauto.
-- inversion H3.
-- Qed.
-- #[export] Hint Resolve listrep_local_prop : saturate_local.
-- 
-- Lemma listrep_valid_pointer:
--   forall il p,
--    listrep il p |-- valid_pointer p.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- #[export] Hint Resolve listrep_valid_pointer : valid_pointer.
-- 
-- (** Specification of stack data structure *)
-- 스택 자료구조의 명세
-- 
-- Definition stack (il: list Z) (p: val) :=
--  EX q: val,
--   malloc_token Ews (Tstruct _stack noattr) p *
--   data_at Ews (Tstruct _stack noattr) q p * listrep il q.
-- 
-- Lemma stack_local_prop: forall il p, stack il p |--  !! (isptr p).
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- #[export] Hint Resolve stack_local_prop : saturate_local.
-- 
-- Lemma stack_valid_pointer:
--   forall il p,
--    stack il p |-- valid_pointer p.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- #[export] Hint Resolve stack_valid_pointer : valid_pointer.
-- 
-- Definition newstack_spec : ident * funspec :=
--  DECLARE _newstack
--  WITH gv: globals
--  PRE [ ]
--     PROP () PARAMS() GLOBALS(gv) SEP (mem_mgr gv)
--  POST [ tptr (Tstruct _stack noattr) ]
--     EX p: val, PROP ( ) RETURN (p) SEP (stack nil p; mem_mgr gv).
-- 
-- Definition push_spec : ident * funspec :=
--  DECLARE _push
--  WITH p: val, i: Z, il: list Z, gv: globals
--  PRE [ tptr (Tstruct _stack noattr), tint ]
--     PROP (Int.min_signed <= i <= Int.max_signed)
--     PARAMS (p; Vint (Int.repr i)) GLOBALS(gv)
--     SEP (stack il p; mem_mgr gv)
--  POST [ tvoid ]
--     PROP ( ) RETURN() SEP (stack (i::il) p; mem_mgr gv).
-- 
-- Definition pop_spec : ident * funspec :=
--  DECLARE _pop
--  WITH p: val, i: Z, il: list Z, gv: globals
--  PRE [ tptr (Tstruct _stack noattr) ]
--     PROP ()
--     PARAMS (p) GLOBALS(gv)
--     SEP (stack (i::il) p; mem_mgr gv)
--  POST [ tint ]
--     PROP ( ) RETURN (Vint (Int.repr i)) SEP (stack il p; mem_mgr gv).
-- 
-- (** (End of the material repeated from Verif_stack.v) *)
-- (여기까지가 Verif_stack.v에서 가져온 내용이다.)
-- 
-- (* ================================================================= *)
-- (** ** Specification of the stack-client functions *)
-- ** 스택을 사용하는 함수들의 명세
-- 
-- (** Spend a few minutes studying these funspecs, and compare to the
--  implementations in stack.c, until you understand why these might be
--  appropriate specifications.  *)
-- 함수 명세들을 잠시 살펴보고 stack.c의 구현과 비교해 보자. 각 명세가 해당 함수에 왜 적합한지
-- 설명할 수 있을 정도로 읽어 보라.
-- 
-- Definition push_increasing_spec :=
--  DECLARE _push_increasing
--  WITH st: val, n: Z, gv: globals
--  PRE [ tptr (Tstruct _stack noattr), tint ]
--    PROP (0 <= n <= Int.max_signed)
--    PARAMS (st; Vint (Int.repr n)) GLOBALS(gv)
--    SEP (stack nil st; mem_mgr gv)
--  POST [ tvoid ]
--    PROP() RETURN() SEP (stack (decreasing n) st; mem_mgr gv).
-- 
-- Definition pop_and_add_spec :=
--  DECLARE _pop_and_add
--  WITH st: val, il: list Z, gv: globals
--  PRE [ tptr (Tstruct _stack noattr), tint ]
--    PROP (Zlength il <= Int.max_signed;
--          Forall (Z.le 0) il;
--          add_list il <= Int.max_signed)
--    PARAMS (st; Vint (Int.repr (Zlength il))) GLOBALS(gv)
--    SEP (stack il st; mem_mgr gv)
--  POST [ tint ]
--    PROP()
--    RETURN (Vint (Int.repr (add_list il)))
--    SEP (stack nil st; mem_mgr gv).
-- 
-- Definition main_spec :=
--  DECLARE _main
--  WITH gv: globals
--  PRE [ ] main_pre prog tt gv
--  POST [ tint ]
--    PROP( ) RETURN (Vint (Int.repr 55)) SEP( TT ).
-- 
-- (** Putting all the funspecs together *)
-- 지금까지 작성한 함수 명세를 한데 모은다.
-- 
-- Definition Gprog : funspecs :=
--         ltac:(with_library prog [
--                    newstack_spec; push_spec; pop_spec;
--                    push_increasing_spec; pop_and_add_spec; main_spec
--  ]).
-- 
-- (* ================================================================= *)
-- (** ** Proofs of the stack-client function-bodies *)
-- ** 스택을 사용하는 함수 본문의 증명
-- 
-- (** **** Exercise: 3 stars, standard (body_push_increasing) *)
-- **** 연습문제: 별 3개, 표준 (body_push_increasing)
-- Lemma body_push_increasing: semax_body Vprog Gprog
--                          f_push_increasing push_increasing_spec.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (add_list_lemmas) *)
-- **** 연습문제: 별 2개, 표준 (add_list_lemmas)
-- Lemma add_list_app:
--   forall al bl, add_list (al++bl) = add_list al + add_list bl.
-- (* FILL IN HERE *) Admitted.
-- 
-- Lemma add_list_nonneg:
--  forall il,
--   Forall (Z.le 0) il ->
--   0 <= add_list il.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (add_list_sublist_bounds) *)
-- **** 연습문제: 별 2개, 표준 (add_list_sublist_bounds)
-- Lemma add_list_sublist_bounds:
--  forall lo hi K il,
--   0 <= lo <= hi ->
--   hi <= Zlength il ->
--   Forall (Z.le 0) il ->
--   0 <= add_list il <= K ->
--   0 <= add_list (sublist lo hi il) <= K.
-- Proof.
-- (** Hint: you don't need induction.  Useful lemmas are, [sublist_same,
--   sublist_split, add_list_nonneg, add_list_app, Forall_sublist],  and use
--   the [hint] tactic to learn when the [list_solve] tactic will be useful. *)
-- 힌트: 귀납법은 필요 없다.
-- [sublist_same, sublist_split, add_list_nonneg, add_list_app, Forall_sublist]를 활용하라.
-- [list_solve]를 언제 적용하면 좋을지 모르겠다면 [hint] 전술을 사용해 보자.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (add_another)
-- **** 연습문제: 별 3개, 표준 (add_another)
-- 
--     Suppose we have a list [il] of integers, [il = [5;4;3;2;1]],
--    with [Znth 0 il = 5], [Znth 4 il = 1], and [Zlength il = 5],
--    and we want to add them all up,  5+4+3+2+1=15.
--   Suppose we've already added up the first [i] of them  (let [i=2] for example),
--   that is, 5+4=9, and we want to add the next one, that is, the [ith] one.
--   That is, we want to add [9+3].  How do we know that won't overflow
--   the range of C-language signed integer arithmetic?
-- 정수 리스트 [il]이 [il = [5;4;3;2;1]]이라고 하자. 그러면 [Znth 0 il = 5], [Znth 4 il = 1],
-- [Zlength il = 5]이고 전체 합은 5+4+3+2+1=15이다. 처음 [i]개를 이미 더한 시점에 다음 원소, 즉
-- 인덱스 [ith]의 원소를 더하려 한다. 예를 들어 [i=2]라면 지금까지의 합은 5+4=9이고 다음 덧셈은
-- [9+3]이다. 이 연산이 C의 부호 있는 정수 범위를 넘지 않는다는 것을 어떻게 알 수 있을까?
-- 
--   The proof goes:  Every element of the list is nonnegative; the whole list
--   adds up to a number <= Int.max_signed; and any sublist of an all-nonnegative
--   list adds up to less-or-equal to the total of the whole list. *)
-- 증명의 근거는 다음과 같다. 모든 원소가 음이 아니며 전체 합은 Int.max_signed 이하이다. 원소가
-- 모두 음이 아니므로 어떤 부분 리스트의 합도 전체 합보다 클 수 없다.
-- 
-- Lemma add_another:
--  forall il,
--    Forall (Z.le 0) il ->
--    add_list il <= Int.max_signed ->
--   forall i : Z,
--   0 <= i < Zlength il ->
--   Int.min_signed <= Int.signed (Int.repr (add_list (sublist 0 i il))) +
--            Int.signed (Int.repr (Znth i il)) <= Int.max_signed.
-- Proof.
-- intros.
-- assert (0 <= add_list il). {
--   (* FILL IN HERE *) admit.
-- }
--  assert (0 <= add_list (sublist 0 i il) <= Int.max_signed). {
--   (* FILL IN HERE *) admit.
--  }
--  assert (H4: 0 <= add_list (sublist 0 (i+1) il) <= Int.max_signed). {
--   (* FILL IN HERE *) admit.
--  }
--  assert (0 <= Znth i il <= Int.max_signed). {
--   replace (Znth i il) with (add_list (sublist i (i+1) il)).
--   -
--    (* FILL IN HERE *) admit.
--   -
--    (* FILL IN HERE *) admit.
-- }
-- 
-- (**   Next: [Int.signed (Int.repr (add_list (sublist 0 i il)))
--       = add_list (sublist 0 i il)].
--    To prove that, we'll use [Int.signed_repr]: *)
-- 다음으로 [Int.signed (Int.repr (add_list (sublist 0 i il))) = add_list (sublist 0 i il)]를
-- 보이자. 여기에는 [Int.signed_repr]를 사용한다.
-- Check Int.signed_repr.
-- (*   :   forall z : Z,   Int.min_signed <= z <= Int.max_signed ->
--                      Int.signed (Int.repr z) = z. *)
-- rewrite Int.signed_repr by rep_lia.
-- (** [rep_lia] is just like [lia], but it also knows the numeric values of
--     representation-related constants such as Int.min_signed. *)
-- [rep_lia]는 [lia]처럼 작동하면서 Int.min_signed 등 정수 표현과 관련된 상수의 구체적인 값도
-- 활용한다.
-- rewrite Int.signed_repr by rep_lia.
-- 
-- rewrite (sublist_split 0 i (i+1)) in H4 by list_solve.
-- rewrite add_list_app in H4.
-- rewrite sublist_len_1 in H4 by list_solve.
-- simpl in H4.
-- rep_lia.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (body_pop_and_add) *)
-- **** 연습문제: 별 3개, 표준 (body_pop_and_add)
-- Lemma body_pop_and_add: semax_body Vprog Gprog f_pop_and_add pop_and_add_spec.
-- Proof.
-- start_function.
-- forward.
-- forward.
-- forward_while (EX i:Z,
--    PROP(0 <= i <= Zlength il)
--    LOCAL (temp _st st;
--           temp _i (Vint (Int.repr i));
--           temp _n (Vint (Int.repr (Zlength il)));
--          gvars gv)
--    SEP (stack (sublist i (Zlength il) il) st; mem_mgr gv)).
-- + (* Prove that the precondition implies the loop invariant *)
-- 사전조건에서 루프 불변식이 따라옴을 증명한다.
-- (* FILL IN HERE *) admit.
-- + (* "type-check the expression": prove the loop test evaluates *)
-- ‘식의 타입을 검사한다’. 즉, 루프 조건식을 평가할 수 있음을 증명한다.
-- entailer!.
-- + (* Prove the loop body preserves the loop invariant *)
-- 루프 본문이 불변식을 보존함을 증명한다.
-- forward_call (st, Znth i il, sublist (i+1) (Zlength il) il, gv).
--  (** This [forward_call] couldn't quite figure out the "Frame" for the
--    function call. That is, it couldn't match up
--    [stack (sublist i (Zlength il) il) st] with
-- 이 [forward_call]은 함수 호출의 프레임을 알아내지 못했다. 구체적으로
-- [stack (sublist i (Zlength il) il) st]를 다음 식과 대응시키지 못했다.
-- 
--     stack (Znth i il :: sublist (i + 1) (Zlength il) il) st.
-- 
--    You have to help, by doing some rewrites with
--    [sublist_split, sublist_len_1] that prove
-- [sublist_split, sublist_len_1]로 식을 다시 써서 다음 등식을 증명하면 된다.
-- 
--   sublist i (Zlength il) il = Znth i il :: sublist (i+1) (Zlength il) il.
-- 
--    When you've rewritten the goal into,
-- 목표를 다음과 같이 바꾼 뒤에는
-- 
--    stack (Znth i il :: sublist (i + 1) (Zlength il) il) st
--    |-- stack (Znth i il :: sublist (i + 1) (Zlength il) il) st * fold_right_sepcon Frame
-- 
--    then just do [cancel].  *)
-- [cancel]을 실행하면 된다.
-- (* FILL IN HERE *) admit.
-- (** And now we are ready to go forward through the C statement [ _s = _s + _t; ] *)
-- 이제 C 문장 [ _s = _s + _t; ]를 순방향으로 실행할 차례다.
-- Fail forward.
-- (** oops!  we can't go [forward] through [ _s = _s + _t; ]
--     because we forgot to mention [temp _s] in the loop invariant!
--     Time to start over.
-- 그런데 [ _s = _s + _t; ]에 [forward]를 적용할 수 없다. 루프 불변식에 [temp _s]를 넣지 않았기
-- 때문이다. 불변식을 고쳐 처음부터 다시 진행하자.
-- 
--     By the way, this statement [ _s = _s + _t ] is exactly where [forward]
--     will ask you to prove a subgoal in which you can use lemma [add_another]. *)
-- 참고로 [ _s = _s + _t ]가 바로 [forward]가 [add_another] 보조정리를 활용할 수 있는 하위 목표를
-- 생성하는 문장이다.
-- Abort.
-- 
-- (** Into this lemma, paste in the failed proof just above,
--    but adjust the loop invariant: add a LOCAL assertion for [_s]. *)
-- 바로 위에서 실패한 증명을 이 보조정리에 붙여 넣되, 루프 불변식에 [_s]에 대한 LOCAL 단언을
-- 추가하라.
-- Lemma body_pop_and_add: semax_body Vprog Gprog f_pop_and_add pop_and_add_spec.
-- Proof.
-- (** Hint: choose the loop invariant for [temp _s ???] in such a way
--     that you can make use of Lemma add_another. *)
-- 힌트: [temp _s ???]에 대응하는 루프 불변식을 정할 때 add_another 보조정리를 적용할 수 있는
-- 형태를 골라라.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (body_main) *)
-- **** 연습문제: 별 3개, 표준 (body_main)
-- Lemma body_main: semax_body Vprog Gprog f_main main_spec.
-- Proof.
-- start_function.
-- (** We assume that [triang.c] is linked with an implementation of
--     malloc/free.  That assumption is expressed by the [create_mem_mgr]
--     axiom, which we can [sep_apply] here.  On the other hand, if we want
--     a complete verified system including libraries, then instead of
--     importing [floyd.library] we would actually link with a malloc/free
--     implementation, but that's beyond the scope of this chapter. *)
-- 여기서는 [triang.c]가 malloc/free 구현과 링크된다고 가정한다. 이 가정을 나타내는 공리
-- [create_mem_mgr]를 여기서 [sep_apply]로 적용할 수 있다. 라이브러리까지 포함한 시스템 전체를
-- 검증하려면 [floyd.library]를 가져오는 대신 실제 malloc/free 구현과 링크해야 하지만, 그 작업은 이
-- 장의 범위를 벗어난다.
-- sep_apply (create_mem_mgr gv).
-- (** You can see that this has produced the SEP conjunct [mem_mgr gv],
--     which is useful to satisfy the precondition of [newstack],
--     [push], [pop], etc. Now you can finish this proof.  *)
-- 이제 SEP 절에 [mem_mgr gv]가 생겼다. 이 항을 사용해 [newstack], [push], [pop] 등의 사전조건을
-- 충족할 수 있다. 남은 증명을 마쳐 보라.
-- 
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* 2026-08-24 10:27 *)

namespace VC.Verif_triang

theorem nat_sub_add_yuck : ¬ ∀ a b : Nat, a - b + b = a := by
  intro h
  exact Nat.noConfusion (h 0 1)

theorem Z_sub_add_ok (a b : Int) : a - b + b = a := by omega

def decreasing_nat : Nat → List Nat
  | 0 => []
  | n + 1 => (n + 1) :: decreasing_nat n

def decreasing (n : Int) : List Int := (decreasing_nat n.toNat).map Int.ofNat

def add_list := VC.Verif_sumarray.sum_Z

theorem add_list_app (xs ys : List Int) : add_list (xs ++ ys) = add_list xs + add_list ys :=
  VC.Verif_sumarray.sum_Z_app xs ys

private theorem twice_sum (n : Nat) :
    2 * add_list ((decreasing_nat n).map Int.ofNat) = (n : Int) * (n + 1) := by
  induction n with
  | zero => rfl
  | succ n ih =>
    change 2 * (((n : Int) + 1) + add_list ((decreasing_nat n).map Int.ofNat)) =
      ((n : Int) + 1) * (((n : Int) + 1) + 1)
    rw [Int.mul_add, ih]
    simp only [Int.add_mul, Int.mul_add, Int.one_mul, Int.mul_one]
    omega

theorem add_list_decreasing_eq_alt (n : Int) (hn : 0 ≤ n) :
    2 * add_list (decreasing n) = n * (n + 1) := by
  simpa [decreasing, Int.toNat_of_nonneg hn] using twice_sum n.toNat

theorem add_list_decreasing_eq (n : Int) (hn : 0 ≤ n) :
    add_list (decreasing n) = n * (n + 1) / 2 := by sorry

def pushIncreasing (n : Nat) (stack : List Int) : List Int :=
  ((decreasing_nat n).map Int.ofNat) ++ stack

def popAndAdd : Nat → List Int → Option (Int × List Int)
  | 0, stack => some (0, stack)
  | _ + 1, [] => none
  | n + 1, x :: xs => (popAndAdd n xs).map fun (sum, rest) => (x + sum, rest)

theorem popAndAdd_prefix (xs tail : List Int) :
    popAndAdd xs.length (xs ++ tail) = some (add_list xs, tail) := by
  induction xs with
  | nil => rfl
  | cons x xs ih => simp [popAndAdd, ih, add_list, VC.Verif_sumarray.sum_Z]

example : popAndAdd 10 (pushIncreasing 10 []) = some (55, []) := by decide

end VC.Verif_triang


namespace VC.Verif_triang

theorem add_list_nonneg (xs : List Int) (hn : ∀ x ∈ xs, 0 ≤ x) : 0 ≤ add_list xs := by sorry

theorem add_list_sublist_bounds (xs : List Int) (lo hi : Nat) (k : Int)
    (hlo : lo ≤ hi) (hhi : hi ≤ xs.length) (hn : ∀ x ∈ xs, 0 ≤ x)
    (bound : 0 ≤ add_list xs ∧ add_list xs ≤ k) :
    0 ≤ add_list ((xs.drop lo).take (hi-lo)) ∧ add_list ((xs.drop lo).take (hi-lo)) ≤ k := by sorry

/-- C의 32비트 부호 있는 정수로 해석한 값. -/
def signedRepr (x : Int) : Int := (x + 2^31) % (2^32) - 2^31

theorem add_another (xs : List Int) (hn : ∀ x ∈ xs, 0 ≤ x)
    (bound : add_list xs ≤ 2^31 - 1) (i : Nat) (hi : i < xs.length) :
    let s := signedRepr (add_list (xs.take i)) + signedRepr xs[i];
    -(2^31) ≤ s ∧ s ≤ 2^31 - 1 := by sorry

end VC.Verif_triang

namespace VC.Verif_triang

open VC.Verif_reverse (Node)
open VC.Verif_stack (Stack stack push pop)

/-- nextAddr는 malloc의 결과이며 할당 실패와 이미 소유 중인 주소를 구분해 거부한다. -/
def pushIncreasingC (nextAddr : Nat → Nat) : Nat → Stack → Option Stack
  | 0, s => some s
  | n+1, s => do
    let st ← pushIncreasingC nextAddr n s
    let address := nextAddr n
    if address = 0 ∨ address = st.address ∨ address ∈ st.nodes.map Node.address then none
    else some (push st address (n+1 : Nat))

def popAndAddC : Nat → Int → Stack → Option (Int × Stack)
  | 0, acc, st => some (acc,st)
  | n+1, acc, st => do
    let (v, next) ← pop st
    let sum := acc + v
    if -(2^31) ≤ sum ∧ sum ≤ 2^31-1 then popAndAddC n sum next else none

/-- 부분 정확성에서는 malloc이 실패하여 exit한 실행이 반환하는 경우에서 제외된다. -/
theorem body_push_increasing (alloc : Nat → Nat) (n : Nat) (st finalState : Stack)
    (hn : n ≤ 2^31-1) (empty : stack [] st)
    (returns : pushIncreasingC alloc n st = some finalState) :
    stack (decreasing (Int.ofNat n)) finalState ∧ finalState.address = st.address := by sorry

theorem body_pop_and_add (xs : List Int) (st : Stack) (rep : stack xs st)
    (sizeBound : xs.length ≤ 2^31-1) (hn : ∀ x ∈ xs, 0 ≤ x)
    (bound : add_list xs ≤ 2^31-1) :
    ∃ finalState, popAndAddC xs.length 0 st = some (add_list xs, finalState) ∧
      stack [] finalState ∧ finalState.address = st.address := by sorry

end VC.Verif_triang

namespace VC.Verif_triang

def decreasing_Z1_aux : Nat → List Int
  | 0 => []
  | n+1 => Int.ofNat (n+1) :: decreasing_Z1_aux n

def decreasing_Z1 (n : Int) := decreasing_Z1_aux n.toNat

/-- 정수의 양수 부분에서 n을 1씩 줄이면 n.toNat도 엄격히 감소한다. -/
def decreasingByMeasure (n : Int) : List Int :=
  if h : 0 < n then n :: decreasingByMeasure (n-1) else []
termination_by n.toNat
decreasing_by omega

theorem Zinduction (P : Int → Prop) (base : P 0)
    (step : ∀ i, 0 < i → P (i-1) → P i) (n : Int) (nonneg : 0 ≤ n) : P n := by sorry

def mainC (alloc : Nat → Nat) (stackAddress : Nat) : Option Int := do
  if stackAddress = 0 then none
  else
    let s ← pushIncreasingC alloc 10 (VC.Verif_stack.newstack stackAddress)
    let (result, _) ← popAndAddC 10 0 s
    return result

theorem body_main (alloc : Nat → Nat) (stackAddress : Nat) (ret : Int)
    (returns : mainC alloc stackAddress = some ret) : ret = 55 := by sorry

end VC.Verif_triang
