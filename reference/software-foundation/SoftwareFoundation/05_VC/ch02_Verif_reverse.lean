-- https://softwarefoundations.cis.upenn.edu/vc-current/Verif_reverse.html

-- (** * Verif_reverse: Linked lists in Verifiable C *)
-- * Verif_reverse: Verifiable C에서 연결 리스트 다루기
-- 
-- (** This chapter demonstrates some more features of Verifiable C.
--   There are no exercises in this chapter. *)
-- 이 장에서는 Verifiable C의 몇 가지 기능을 더 살펴본다. 별도의 연습문제는 없다.
-- 
-- (* ================================================================= *)
-- (** ** Running Example *)
-- ** 이 장에서 사용할 예제
-- 
-- (** Here is a little C program, [reverse.c]:
-- 짧은 C 프로그램 [reverse.c]를 보자.
-- 
--     #include <stddef.h>
-- 
--     struct list {unsigned head; struct list *tail;};
-- 
--     struct list *reverse (struct list *p) {
--       struct list *w, *t, *v;
--       w = NULL;
--       v = p;
--       while (v) {
--         t = v->tail;
--         v->tail = w;
--         w = v;
--         v = t;
--       }
--       return w;
--     }
-- 
-- This program reverses the linked list [p], by updating all the [tail]
-- pointers without touching any of the [head] values.  You can "see it run"
-- by flipping through the slides of Reverse-Slides.pdf, distributed with
-- this chapter.    Let's prove this program correct!
-- 이 프로그램은 [head] 값들은 그대로 두고 [tail] 포인터를 모두 갱신해 연결 리스트 [p]의 순서를
-- 뒤집는다. 이 장과 함께 제공되는 Reverse-Slides.pdf를 한 장씩 넘기면 실행 과정을 눈으로 볼 수
-- 있다. 이제 이 프로그램의 정확성을 증명하자.
-- *)
-- 
-- (** SEE ALSO VC.pdf Chapter 50 (_Proof of the reverse program_) *)
-- VC.pdf의 50장 「Proof of the reverse program」도 참고하자.
-- 
-- (** As usual, we import the Verifiable C system [VST.floyd.proofauto],
--     then the program to be verified, in this case [reverse].  Then we
--     give the standard boilerplate definitions of [CompSpecs] and [Vprog]. *)
-- 평소처럼 Verifiable C 시스템 [VST.floyd.proofauto]를 가져온 뒤 검증할 프로그램 [reverse]를
-- 가져온다. 이어서 [CompSpecs]와 [Vprog]의 표준 정의를 작성한다.
-- 
-- Require VC.Preface. (* Check for the right version of VST *)
-- VST 버전이 맞는지 확인한다.
-- Require Import VST.floyd.proofauto.
-- Require Import VC.reverse.
-- #[export] Instance CompSpecs : compspecs. make_compspecs prog. Defined.
-- Definition Vprog : varspecs. mk_varspecs prog. Defined.
-- 
-- (* ================================================================= *)
-- (** ** Inductive definition of linked lists *)
-- ** 연결 리스트의 귀납적 정의
-- 
-- (** [Tstruct _list noattr] is the AST (abstract syntax tree) description
--  of the C-language type [struct list].  We will be using this a lot,
--  so we make an abbreviation for it, t_list: *)
-- [Tstruct _list noattr]는 C 타입 [struct list]를 추상 구문 트리(AST)로 나타낸 것이다. 자주 쓸
-- 표현이므로 t_list라는 약칭을 정의한다.
-- 
-- Definition t_list := Tstruct _list noattr.
-- 
-- (** We will define a separation-logic predicate, [listrep sigma p],
--  to describe the concept that the address [p] in memory is a linked
--  list that represents the mathematical sequence [sigma].
--  Here, [sigma] is a list of [val],  which is C's "value" type:
--  integers, pointers, floats, etc. *)
-- 메모리 주소 [p]에 수학적 수열 [sigma]를 표현하는 연결 리스트가 있다는 사실을 분리 논리 술어
-- [listrep sigma p]로 정의하자. [sigma]의 타입은 [val]의 리스트다. [val]은 정수, 포인터,
-- 부동소수점 수 등 C의 값을 나타내는 타입이다.
-- 
-- Fixpoint listrep (sigma: list val) (p: val) : mpred :=
--  match sigma with
--  | h::hs =>
--     EX y:val, data_at Tsh t_list (h,y) p  *  listrep hs y
--  | nil =>
--     !! (p = nullval) && emp
--  end.
-- 
-- (** This says, if [sigma] has head [h] and tail [hs], then
--   there is a cons cell at address [p] with components [(h,y)].
--   This cons cell is described by [data_at Tsh t_list (h,y) p].
--   Separate from that, at address [y], there is the representation
--   of the rest of the list, [listrep hs y].  The memory footprint
--   for [listrep (h::hs) p] contains the first cons cell at address [p],
--   and the rest of the cons cells in the list starting at address [y].
-- [sigma]의 머리가 [h]이고 꼬리가 [hs]이면 주소 [p]에 [(h,y)]를 담은 cons 셀이 있다.
-- [data_at Tsh t_list (h,y) p]가 이 셀을 기술한다. 셀과 분리된 주소 [y]에는 나머지 리스트의 표현
-- [listrep hs y]가 있다. 따라서 [listrep (h::hs) p]가 차지하는 메모리 영역에는 주소 [p]의 첫 cons
-- 셀과 주소 [y]에서 시작하는 나머지 cons 셀이 들어간다.
-- 
--   But if [sigma] is [nil], then [p] is the null pointer, and the
--   memory footprint is empty ([emp]).  The fact [p=nullval] is a pure
--   proposition (Rocq [Prop]); we inject this into the assertion language
--   (Rocq [mpred]) using the [!!] operator.
-- 반대로 [sigma]가 [nil]이면 [p]는 널 포인터이고 차지하는 메모리 영역은 비어 있다([emp]).
-- [p=nullval]은 순수 명제(Rocq의 [Prop])이다. [!!] 연산자는 이를 단언 언어(Rocq의 [mpred])에
-- 포함시킨다.
-- 
--   Because [!!P] (for a proposition [P]) does not specify any footprint
--   (whether empty or otherwise), we do not use the separating conjunction
--   [*] to combine it with [emp];  [!!P] has no _spatial_ specification
--   to separate from.  Instead, we use the ordinary conjunction [&&].
-- 명제 [P]에 대한 [!!P]는 메모리 영역을 전혀 지정하지 않는다. 비어 있는 영역을 지정하는 것도
-- 아니다. 따라서 [emp]와 결합할 때 분리 논리곱 [*]을 사용하지 않는다. [!!P]에는 분리할 공간 명세가
-- 없으므로 일반 논리곱 [&&]를 쓴다.
-- 
--  Now, we want to prevent the [simpl] tactic from automatically
--  unfolding [listrep].  This is a design choice that you might make
--  differently, in which case, leave out the [Arguments] command. *)
-- 여기서는 [simpl] 전술이 [listrep]의 정의를 자동으로 펼치지 못하게 하자. 이는 설계상의 선택이므로
-- 다른 동작을 원한다면 [Arguments] 명령을 생략하면 된다.
-- 
-- Arguments listrep sigma p : simpl never.
-- 
-- (* ================================================================= *)
-- (** ** Hint databases for spatial operators *)
-- ** 공간 연산자를 위한 힌트 데이터베이스
-- 
-- (** Whenever you define a new spatial operator--a definition of type
--   [mpred] such as [listrep]--it's useful to populate two hint  databases.
-- [listrep]처럼 [mpred] 타입의 정의인 공간 연산자를 새로 도입할 때는 두 힌트 데이터베이스에
-- 보조정리를 등록해 두면 편리하다.
--   - The [saturate_local] hint is a lemma that extracts
--      pure propositional facts from a spatial fact.
-- - [saturate_local] 힌트는 공간에 관한 사실에서 순수 명제를 끌어내는 보조정리다.
--   - The [valid_pointer] hint is a lemma that extracts a
--      valid-pointer fact from a spatial lemma.
-- - [valid_pointer] 힌트는 공간에 관한 보조정리로부터 포인터가 유효하다는 사실을 끌어낸다.
-- 
--    Consider this proof goal: *)
-- 다음 증명 목표를 보자.
-- 
-- Lemma data_at_isptr_example1:
--   forall (h y p : val) ,
--    data_at Tsh t_list (h,y) p |-- !! isptr p.
-- Proof.
-- intros.
--  (** [isptr p] means [p] is a non-null pointer, not NULL or Vundef
--       or a floating-point number: *)
-- [isptr p]는 [p]가 널이 아닌 포인터임을 뜻한다. NULL이나 Vundef, 부동소수점 수 등은 여기에
-- 해당하지 않는다.
-- Print isptr.
--   (* = fun v : val => match v with Vptr _ _ => True | _ => False end
-- 
--     The goal solves automatically, using [entailer!] *)
-- 이 목표는 [entailer!]로 자동으로 증명할 수 있다.
-- entailer!.
-- Qed.
-- 
-- Lemma data_at_isptr_example2:
--   forall (h y p : val) ,
--    data_at Tsh t_list (h,y) p |-- !! isptr p.
-- Proof.
-- intros.
-- (** Let's look more closely at how [entailer!] solves this goal.
--     First, it finds all the pure propositions [Prop] that it can deduce from
--     the [mpred] conjuncts on the left-hand side, and puts them above the line. *)
-- [entailer!]가 목표를 어떻게 푸는지 조금 더 자세히 보자. 먼저 왼쪽에 논리곱으로 연결된 [mpred]들로부터
-- 얻을 수 있는 순수 명제 [Prop]를 모두 찾아 증명 상태의 구분선 위, 즉 가정에 추가한다.
-- saturate_local.
-- (** The [saturate_local] tactic uses a Hint database (also called
--    [saturate_local]) to look up the individual conjuncts on the left-hand side
--    (this particular entailment has just one conjunct). *)
-- [saturate_local] 전술은 같은 이름의 힌트 데이터베이스 [saturate_local]에서 왼쪽의 각 논리곱 항에
-- 맞는 힌트를 찾는다. 이 예의 함의에서는 항이 하나뿐이다.
-- Print HintDb saturate_local.
-- (** In this case, the new propositions above the line are labeled [H] and [H0].
-- 이 경우 구분선 위에 추가된 두 명제의 이름은 [H]와 [H0]이다.
-- 
--     Next, if the proof goal has just a proposition [!!P] on the right,
--     [entailer!] throws away the left-hand-side and tries to prove [P].
--     (This is rather aggressive, and can sometimes lose information, that is,
--      sometimes [entailer!] will turn a provable goal into an unprovable goal.) *)
-- 다음으로 목표의 오른쪽에 [!!P]만 남으면 [entailer!]는 왼쪽을 버리고 [P]를 증명하려 한다. 이
-- 방식은 상당히 적극적이라 때로는 필요한 정보도 잃는다. 즉, [entailer!] 때문에 증명할 수 있던
-- 목표를 증명할 수 없게 될 수도 있다.
-- 
-- apply prop_right.
-- 
-- (** It happens that [field_compatible _ _ p] implies [isptr p], *)
-- 이때 [field_compatible _ _ p]에서 [isptr p]가 따라온다.
-- Check field_compatible_isptr.
--    (* : forall (t : type) (path : list gfield) (p : val),
--        field_compatible t path p -> isptr p *)
-- 
-- (** So therefore, [field_compatible_isptr] solves the goal. *)
-- 따라서 [field_compatible_isptr]를 적용하면 목표가 풀린다.
-- eapply field_compatible_isptr; eauto.
-- (** Now you have some insight into how [entailer!] works. *)
-- 이제 [entailer!]가 어떻게 동작하는지 조금 알게 되었다.
-- Qed.
-- 
-- (** But when you define a new spatial predicate [mpred] such as [listrep],
--    the [saturate_local] tactic does not know how to deduce [Prop] facts
--    from the [listrep] conjunct: *)
-- 그런데 [listrep]과 같은 공간 술어 [mpred]를 새로 정의하면, [saturate_local]은 [listrep] 항에서
-- 어떤 [Prop]를 이끌어 낼 수 있는지 아직 모른다.
-- 
-- Lemma listrep_facts_example:
--  forall sigma p,
--    listrep sigma p |-- !! (isptr p \/ p=nullval).
-- Proof.
-- intros.
-- entailer!.
-- (** Here, [entailer!] threw away the left-hand-side and left an unprovable goal.
--    Let's see why. *)
-- 이 예에서 [entailer!]는 왼쪽을 버려 증명할 수 없는 목표만 남겼다. 왜 그런지 살펴보자.
-- Abort.
-- 
-- Lemma listrep_facts_example:
--  forall sigma p,
--    listrep sigma p |-- !! (isptr p \/ p=nullval).
-- Proof.
-- intros.
-- (** First [entailer!] would use [saturate_local] to see (from the Hint database)
--    what can be deduced from [listrep sigma p]. *)
-- [entailer!]는 먼저 [saturate_local]로 힌트 데이터베이스를 조회해 [listrep sigma p]로부터 얻을 수
-- 있는 성질을 찾는다.
-- saturate_local.
-- (** But [saturate_local] did not add anything above the line.  That's because
--    there's no Hint in the Hint database for [listrep].
--    Therefore we must add one.   The conventional name for such a lemma
--    is  [f_local_facts], if your new predicate is named [f]. *)
-- 하지만 [saturate_local]은 구분선 위에 아무것도 추가하지 않았다. [listrep]에 대한 힌트가
-- 데이터베이스에 없기 때문이다. 힌트를 등록하자. 새 술어 이름이 [f]이면 이런 보조정리에는 관례상
-- [f_local_facts]라는 이름을 붙인다.
-- Abort.
-- 
-- Lemma listrep_local_facts:
--   forall sigma p,
--    listrep sigma p |--
--    !! (is_pointer_or_null p /\ (p=nullval <-> sigma=nil)).
-- 
-- (** For each spatial predicate [Definition f(_): mpred],
--   there should be _one_ "local fact", a lemma of the form
--   [f(_) |-- !! _].  On the right hand side, put all the propositions
--   you can derive from [f(_)].  In this case, we know:
-- 각 공간 술어 [Definition f(_): mpred]에는 [f(_) |-- !! _] 형태의 지역 사실(local fact)
-- 보조정리를 하나 둔다. 오른쪽에는 [f(_)]로부터 끌어낼 수 있는 명제들을 모두 적는다. 여기서 알 수
-- 있는 사실은 다음과 같다.
--   - [p] is either a pointer or null (it's never [Vundef], or [Vfloat],
--      or a nonzero [Vint]).
-- - [p]는 포인터이거나 널이다. [Vundef], [Vfloat], 0이 아닌 [Vint]일 수 없다.
--   - [p] is null, if and only if [sigma] is nil. *)
-- - [p]가 널인 것과 [sigma]가 nil인 것은 동치다.
-- Proof.
-- intros.
-- (** We will prove this entailment by induction on sigma *)
-- sigma에 대한 귀납법으로 이 함의를 증명하자.
-- revert p; induction sigma; intros p.
-- - (** In the base case, [sigma] is nil.  We can unfold the definition
--    of [listrep] to see what that means. *)
-- 기초 단계에서 [sigma]는 nil이다. 이것이 무엇을 뜻하는지 [listrep]의 정의를 펼쳐 보자.
--  unfold listrep.
--  (** Now we have an entailment with a proposition [p=nullval] on the left.
--  To move that proposition above the line, we could do [Intros], but
--  it's easier just to call on [entailer!] to see how it can simplify (and perhaps
--  partially solve) this entailment goal: *)
-- 이제 함의의 왼쪽에 명제 [p=nullval]이 있다. [Intros]로 이 명제를 구분선 위로 옮겨도 된다. 좀 더
-- 간편하게는 [entailer!]를 호출해 목표가 어떻게 단순해지는지 살펴보자. 일부를 바로 증명할 수도
-- 있다.
--   entailer!.
--  (* The [entailer!] has left an ordinary proposition, which is easy to solve. *)
-- [entailer!]를 적용하고 나면 쉽게 증명할 수 있는 일반 명제가 남는다.
--   split; auto.
-- - (** In the inductive case, we can again unfold the definition
--    of [listrep (a::sigma)]; but then it's good to fold [listrep sigma].
--    Replace the semicolon [;] with a period in the next line, to see why. *)
-- 귀납 단계에서도 [listrep (a::sigma)]의 정의를 펼칠 수 있다. 그 뒤에는 [listrep sigma]를 다시
-- 접어 두는 편이 좋다. 다음 줄의 세미콜론 [;]을 마침표로 바꿔 보면 그 이유를 알 수 있다.
--  unfold listrep; fold listrep.
-- 
--  (** Warning!  Sometimes [entailer!] is too aggressive.  If we use it
--   here, it will throw away the left-hand side because it doesn't
--   understand how to look inside an EXistential quantitier.  The
--   exclamation point [!] is a warning that [entailer!] can turn a
--   provable goal into an unprovable goal.  Uncomment the next line
--   and see what happens.  Then put the comment marks back. *)
-- 주의하자. [entailer!]가 지나치게 적극적일 때가 있다. 여기서 적용하면 존재 양화사 EX 안을
-- 들여다보지 못한 채 왼쪽을 버린다. [!]는 증명 가능한 목표도 더는 증명할 수 없는 형태로 바뀔 수
-- 있다는 경고다. 다음 줄의 주석을 풀어 결과를 확인한 뒤 다시 주석 처리하자.
--  (* entailer!. *)
-- 
--  (** The preferred way to handle [EX y:t] on the left-hand-side of an
--  entailment is to use [Intros y.]  Uncomment this to try it out, then
--  put the comment marks back. *)
-- 함의의 왼쪽에 있는 [EX y:t]는 [Intros y.]로 처리하는 것이 좋다. 다음 줄의 주석을 풀어 실험한 뒤
-- 다시 주석 처리하자.
--  (* Intros y. *)
-- 
--  (** A less agressive entailment-reducer is [entailer] without the
--     exclamation point. This one never turns a provable goal into an
--     unprovable goal.  Here it will Intro the EX-bound variable y. *)
-- 느낌표가 없는 [entailer]는 함의 목표를 좀 더 보수적으로 줄여 주는 전술이다. 증명할 수 있는
-- 목표를 증명할 수 없게 만들지 않는다. 여기서는 EX에 묶인 변수 y를 가정에 도입한다.
--  entailer.
-- 
--  (** Should you use [entailer!] or [entailer] in ordinary proofs?
--   Usually [entailer!] is best: it's faster, and it does more work for you.
--   Only if you  find that [entailer!] has gone into a dead end, should
--   you use [entailer] instead. *)
-- 평소에는 [entailer!]와 [entailer] 중 어느 쪽을 써야 할까? 대개는 더 빠르고 더 많은 일을 해 주는
-- [entailer!]가 좋다. [entailer!] 때문에 증명이 막혔을 때만 [entailer]로 바꾸면 된다.
-- 
--  (** Here it is safe to use [entailer!] *)
-- 여기서는 [entailer!]를 사용해도 안전하다.
--  entailer!.
--  (** Notice that entailer! has put several facts above the line:
--   [field_compatible t_list [] p] and [value_fits t_list (a,y)] come from the
--   [saturate_local] hint database, from the [data_at] conjunct;  and
--   [is_pointer_or_null y] and [y=nullval <-> sigma=[]] come from the
--   the [listrep] conjunct, using the induction hypothesis [IHsigma].
-- entailer!가 구분선 위에 몇 가지 사실을 추가했다. [field_compatible t_list [] p]와
-- [value_fits t_list (a,y)]는 [saturate_local] 힌트 데이터베이스를 이용해 [data_at] 항에서 얻었다.
-- [is_pointer_or_null y]와 [y=nullval <-> sigma=[]]는 귀납 가정 [IHsigma]를 이용해 [listrep]
-- 항에서 얻었다.
-- 
--   Now, let's split the goal and take the two cases separately. *)
-- 이제 목표를 분할해 두 경우를 따로 다루자.
--  split; intro.
--  +
--   clear - H H2.
--   subst p.
--   (** It happens that [field_compatible _ _ p] implies [isptr p], *)
-- 이때 [field_compatible _ _ p]에서 [isptr p]가 따라온다.
-- Check field_compatible_isptr.
--    (* : forall (t : type) (path : list gfield) (p : val),
--        field_compatible t path p -> isptr p *)
--    (**  The predicate isptr excludes the null pointer, *)
-- 술어 isptr는 널 포인터를 제외한다.
-- Print isptr.
--   (* = fun v : val => match v with Vptr _ _ => True | _ => False end *)
-- Print nullval.
--   (* = if Archi.ptr64 then Vlong Int64.zero else Vint Int.zero *)
--   (** Therefore [H] is a contradiction.  We can proceed with, *)
-- 따라서 [H]에서는 모순이 생긴다. 다음과 같이 진행할 수 있다.
-- Check field_compatible_nullval.
--   (* = forall (CS : compspecs) (t : type) (f : list gfield) (P : Type),
--        field_compatible t f nullval -> P *)
--   eapply field_compatible_nullval; eauto.
--  + (*The case  [a::sigma=[] -> p=nullval] is easy, by inversion: *)
-- [a::sigma=[] -> p=nullval]인 경우는 inversion으로 쉽게 증명한다.
--    inversion H2.
-- Qed.
-- 
-- (** Now we add this lemma to the Hint database called [saturate_local] *)
-- 이제 이 보조정리를 [saturate_local] 힌트 데이터베이스에 등록한다.
-- #[export] Hint Resolve listrep_local_facts : saturate_local.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Valid pointers, and the [valid_pointer] Hint database *)
-- *** 유효한 포인터와 [valid_pointer] 힌트 데이터베이스
-- 
-- (** In the C language, you can do a pointer comparison such as [p!=NULL] or
--     [p==q] only if [p] is a _valid pointer_, that is, either NULL or actually
--     pointing within an allocated object.  One way to prove that [p] is
--     valid is if, for example,   [data_at Tsh t_list (h,y) p], meaning that [p]
--     is pointing at a list cell.  There is a hint database [valid_pointer] from
--     which the predicate [valid_pointer p] can be proved automatically.
--     For example: *)
-- C에서 [p!=NULL]이나 [p==q]처럼 포인터를 비교하려면 [p]가 유효한 포인터여야 한다. 즉, NULL이거나
-- 실제로 할당된 객체 안을 가리켜야 한다. 예를 들어 [data_at Tsh t_list (h,y) p]가 성립하면 [p]가
-- 리스트 셀을 가리키므로 유효성을 보일 수 있다. [valid_pointer] 힌트 데이터베이스를 쓰면
-- [valid_pointer p]를 자동으로 증명할 수 있다. 예를 보자.
-- 
-- Lemma struct_list_valid_pointer_example:
--   forall h y p,
--    data_at Tsh t_list (h,y) p |-- valid_pointer p.
-- Proof.
--   intros.
--   auto with valid_pointer.
-- Qed.
-- 
-- (** However, the hint database does not know about user-defined
--     separation-logic predicates ([mpred]) such as [listrep]; for example: *)
-- 다만 힌트 데이터베이스는 사용자가 정의한 분리 논리 술어([mpred]), 이를테면 [listrep]을 알지
-- 못한다. 다음 예를 보자.
-- 
-- Lemma listrep_valid_pointer_example:
--  forall sigma p,
--    listrep sigma p |-- valid_pointer p.
-- Proof.
--  intros.
--  auto with valid_pointer.
--  (** Notice that [auto with...] did not solve the proof goal *)
-- [auto with...]로는 목표가 풀리지 않았다는 점에 주목하자.
-- Abort.
-- 
-- (** Therefore, we should prove the appropriate lemma, and add it to the
--    Hint database.  *)
-- 따라서 알맞은 보조정리를 증명해 힌트 데이터베이스에 추가해야 한다.
-- 
-- Lemma listrep_valid_pointer:
--   forall sigma p,
--    listrep sigma p |-- valid_pointer p.
-- Proof.
--  intros.
--  (** The main point is to unfold listrep. *)
-- 핵심은 listrep의 정의를 펼치는 것이다.
--  unfold listrep.
--  (** Now we can prove it by case analysis on sigma; we don't even need
-- 이제 sigma에 대해 경우를 나누면 증명할 수 있다. 굳이 다음 기법을 쓸 필요도 없다.
--    induction. *)
--  destruct sigma; simpl.
-- - (** The  nil case is easy: *)
-- nil인 경우는 간단하다.
--   hint.
--   entailer!.
-- - (**  The cons case *)
-- cons인 경우를 보자.
--   Intros y.
--   (** Now this solves using the Hint database [valid_pointer], because the
--      [data_at Tsh t_list (v,y) p] on the left is enough to prove the goal. *)
-- 이제 [valid_pointer] 힌트 데이터베이스로 목표가 풀린다. 왼쪽의 [data_at Tsh t_list (v,y) p]만으로도
-- 목표를 증명할 수 있기 때문이다.
--   auto with valid_pointer.
-- Qed.
-- 
-- (** Now we add this lemma to the Hint database *)
-- 이제 이 보조정리를 힌트 데이터베이스에 등록한다.
-- #[export] Hint Resolve listrep_valid_pointer : valid_pointer.
-- 
-- (* ================================================================= *)
-- (** ** Specification of the [reverse] function.
-- ** [reverse] 함수의 명세
-- 
--     A [funspec] characterizes the precondition required for calling the function
--   and the postcondition guaranteed by the function. *)
-- [funspec]은 함수를 호출하는 데 필요한 사전조건과 함수가 보장하는 사후조건을 기술한다.
-- Definition reverse_spec : ident * funspec :=
--  DECLARE _reverse
--   WITH sigma : list val, p: val
--   PRE  [ tptr t_list ]
--      PROP ()  PARAMS (p)  SEP (listrep sigma p)
--   POST [ (tptr t_list) ]
--     EX q:val,
--      PROP ()  RETURN (q)  SEP (listrep(rev sigma) q).
-- 
-- (**
--   - The WITH clause says, there is a value [sigma: list val]
--       and a value [p: val], visible in both the precondition and
--       the postcondition.
-- - WITH 절은 사전조건과 사후조건 양쪽에서 참조할 수 있는 값 [sigma: list val]과 [p: val]이 있음을
-- 선언한다.
--   - The PREcondition says,
-- - 사전조건 PRE는 다음을 뜻한다.
--      - There is one function-parameter, whose C type is
--          "pointer to struct list"
-- - 함수 매개변수는 하나이고 C 타입은 struct list에 대한 포인터다.
--      - PARAMS:  The parameter contains the Rocq value [p];
-- - PARAMS: 매개변수에는 Rocq 값 [p]가 들어 있다.
--      - SEP: in memory at address [p] there is a linked list
--           representing [sigma].
-- - SEP: 메모리 주소 [p]에 [sigma]를 표현하는 연결 리스트가 있다.
--   - The POSTcondition says,
-- - 사후조건 POST는 다음을 뜻한다.
--      - the function returns a value whose C type is
--            "pointer to struct list"; and
-- - 함수가 반환하는 값의 C 타입은 struct list에 대한 포인터다.
--      - there exists a value [q: val], such that
-- - 다음 조건들을 만족하는 값 [q: val]이 존재한다.
--      - RETURN: the function's return value is [q]
-- - RETURN: 함수의 반환값은 [q]다.
--      - SEP: in memory at address [q] there is a linked list representing
--            [rev sigma].
-- - SEP: 메모리 주소 [q]에 [rev sigma]를 표현하는 연결 리스트가 있다.
-- 
--   The global function spec characterizes the preconditions/postconditions of
--   all the functions that your proved-correct program will call. Normally you
--   include all the functions here, but in this tutorial example we include
--   only one. *)
-- 전역 함수 명세는 정확성을 증명할 프로그램이 호출할 모든 함수의 사전조건과 사후조건을 기술한다.
-- 보통은 모든 함수를 넣지만 이 예제에서는 하나만 넣는다.
-- Definition Gprog : funspecs := [ reverse_spec ].
-- 
-- (* ================================================================= *)
-- (** ** Proof of the [reverse] function *)
-- ** [reverse] 함수의 증명
-- 
-- (** For each function definition in the C program, prove that the
--  function-body (in this case, f_reverse) satisfies its specification
--   (in this case, reverse_spec).  *)
-- C 프로그램에 정의된 각 함수에 대해 함수 본문(여기서는 f_reverse)이 그 함수의 명세(여기서는
-- reverse_spec)를 만족함을 증명한다.
-- Lemma body_reverse: semax_body Vprog Gprog f_reverse reverse_spec.
-- Proof.
-- 
-- (** The start_function tactic "opens up" a semax_body
--     proof goal into a Hoare triple. *)
-- start_function 전술은 semax_body 증명 목표를 펼쳐 호어 삼중항으로 바꾼다.
-- 
-- start_function.
-- 
-- (**  As usual, the current assertion (precondition) is derived from the PRE
--   clause of the function specification, [reverse_spec], and the current command
--   [ w=0; ...more... ] is the function body of [f_reverse].
-- 평소처럼 현재 단언(사전조건)은 함수 명세 [reverse_spec]의 PRE 절에서 얻고, 현재 명령
-- [ w=0; ...more... ]은 [f_reverse]의 함수 본문에서 가져온다.
-- 
--   The first statement (command) in the function-body is the assignment
--   statement  [w=NULL;], where [NULL] is a C [#define] that exands to
--   "cast 0 to void-pointer", [(void * )0], here ugly-printed as
--   [(tptr tvoid)(0)].  To apply the separation-logic assignment rule to
--   this command, simply use the tactic [forward] : *)
-- 함수 본문의 첫 명령은 대입문 [w=NULL;]이다. [NULL]은 C의 [#define]으로 정의한 매크로로, 0을 void
-- 포인터로 캐스팅한 [(void * )0]으로 확장된다. 여기서는 다소 읽기 불편한 [(tptr tvoid)(0)]으로
-- 표시된다. 이 명령에 분리 논리의 대입 규칙을 적용하려면 [forward] 전술을 사용하면 된다.
-- 
-- forward.  (* w = NULL; *)
-- 
-- (** The new [semax] judgment is for the rest of the function body _after_
--   the command [w=NULL].  The precondition of this [semax] is actually the
--   postcondition of the [w=NULL] statement.  It's much like the precondition
--   of [w=NULL], but contains the additional LOCAL fact,
--   [temp _w (Vint (Int.repr 0))], that is, the variable [_w] contains [nullval].
-- 새 [semax] 판단은 [w=NULL] 뒤에 남은 함수 본문을 대상으로 한다. 이 [semax]의 사전조건은 곧
-- [w=NULL]의 사후조건이다. [w=NULL]의 사전조건과 거의 같지만 LOCAL에 [temp _w (Vint (Int.repr 0))]이
-- 추가되었다. 즉, 변수 [_w]에는 [nullval]이 들어 있다.
-- 
--   We can view the Hoare-logic proof of this program as a "symbolic execution",
--   where the symbolic states are assertions.  We can symbolically execute
--   the next command by saying [forward] again. *)
-- 이 프로그램의 호어 논리 증명은 단언을 기호 상태로 삼아 프로그램을 기호 실행하는 과정으로 볼 수
-- 있다. 다시 [forward]를 실행하면 다음 명령으로 진행한다.
-- 
-- forward.  (* v = p; *)
-- 
-- (** Examine the precondition, and notice that now we have the additional
--     fact, [temp _v p]. *)
-- 사전조건을 살펴보자. 이제 [temp _v p]라는 사실이 추가되었다.
-- 
-- (** We cannot take the next step using [forward] ... *)
-- 다음 단계는 [forward]로 진행할 수 없다.
-- 
-- Fail forward.
-- 
-- (** ... because the next command is a [while] loop. *)
-- 다음 명령이 [while] 루프이기 때문이다.
-- 
-- (* ================================================================= *)
-- (** ** The loop invariant *)
-- ** 루프 불변식
-- 
-- (** To prove a while-loop, you must supply a loop invariant,
--     such as
-- while 루프를 증명하려면 다음과 같은 루프 불변식을 제시해야 한다.
-- 
--      (EX s1 ... PROP(...)LOCAL(...)SEP(...).
-- *)
-- 
-- forward_while
--    (EX s1: list val, EX s2 : list val,
--     EX w: val, EX v: val,
--      PROP (sigma = rev s1 ++ s2)
--      LOCAL (temp _w w; temp _v v)
--      SEP (listrep s1 w; listrep s2 v)).
-- 
-- (** The forward_while tactic leaves four subgoals,
--   which we mark with - (the Rocq "bullet") *)
-- forward_while 전술은 하위 목표 네 개를 남긴다. 아래에서는 Rocq의 글머리표 -로 각각을 표시한다.
-- - (* Prove that (current) precondition implies the loop invariant *)
-- 현재 사전조건에서 루프 불변식이 따라옴을 증명한다.
-- hint.
-- 
-- (** On the left-hand side of this entailment is the precondition
--   (that we had already established by forward symbolic execution to this
--   point) for the entire while-loop.  On the right-hand side is the loop
--   invariant, that we just gave to the [forward_while] tactic.  Because
--   the right-hand side has four existentials, a good proof strategy is to
--   choose values for them, using the [Exists] tactic. *)
-- 이 함의의 왼쪽은 앞 단계까지 전방 기호 실행으로 확보한 while 루프 전체의 사전조건이다. 오른쪽은
-- 방금 [forward_while]에 넘겨준 루프 불변식이다. 오른쪽에 존재 양화사가 네 개 있으므로 [Exists]
-- 전술로 각 변수의 값을 지정하는 것이 좋다.
-- 
-- Exists (@nil val) sigma nullval p.
-- 
-- (** Now we have a quantifier-free proof goal; let us see whether [entailer!]
--     can solve some parts of it. *)
-- 이제 양화사가 없는 증명 목표가 남았다. [entailer!]로 일부를 풀 수 있는지 보자.
-- 
-- entailer!.
-- 
-- (** Indeed, the [entailer!] did a fine job.  What's left is a property of our
--     user-defined [listrep] predicate:  [emp |-- listrep [] nullval]. *)
-- [entailer!]가 상당 부분을 처리했다. 남은 목표는 사용자가 정의한 [listrep] 술어의 성질
-- [emp |-- listrep [] nullval]이다.
-- 
-- unfold listrep.
-- 
-- (** Now that the user-defined predicate is unfolded, [entailer!] can solve
--      the residual entailment. *)
-- 사용자 정의 술어의 정의를 펼치고 나면 [entailer!]로 나머지 함의를 증명할 수 있다.
-- 
-- entailer!.
-- 
-- - (* Prove that loop invariant implies typechecking of loop condition *)
-- 루프 불변식에서 루프 조건의 타입 검사 조건이 따라옴을 증명한다.
-- hint.
-- 
-- (** The second subgoal of [forward_while] is to prove that the loop-test
--      condition can execute without crashing.   Consider, for example,
--      the C-language while loop,  [while (a[i]>0) ...], where the value of [i]
--      might exceed the bounds of the array.  Then this would be a
--      "buffer overrun", and is "undefined behavior" ("stuck") in the C semantics.
--      We must prove that, given the current precondition (in this case,
--      the loop invariant), the loop test is not "undefined behavior."
--      This proof goal takes the form, [current-precondition |-- tc_expr Delta e],
--      where [e] is the loop-test expression.  You can pronounce [tc_expr] as
--      "type-check expression", since the Verifiable C type-checker ensures
--      that such expressions are safe (sometimes with a subgoal for you to prove).
-- [forward_while]의 두 번째 하위 목표는 루프 조건을 안전하게 실행할 수 있음을 증명하는 것이다.
-- 예를 들어 C의 [while (a[i]>0) ...]에서 [i]가 배열 범위를 벗어날 수 있다면 버퍼 범위 밖 접근이
-- 일어난다. 이는 C의 의미론에서 정의되지 않은 동작으로, 실행이 막힌다(stuck). 현재 사전조건,
-- 여기서는 루프 불변식 아래에서 조건식의 평가에 이런 일이 없음을 증명해야 한다. 목표는
-- [current-precondition |-- tc_expr Delta e] 꼴이며, [e]는 루프 조건식이다. [tc_expr]는 ‘식의 타입
-- 검사’라고 읽으면 된다. Verifiable C의 타입 검사기가 이런 식의 안전성을 보장하고, 필요한 경우
-- 사용자가 증명할 하위 목표를 남긴다.
-- 
--      Fortunately, in most cases the [entailer!] solves [tc_expr] goals
--      completely automatically:  *)
-- 다행히 [tc_expr] 목표는 대부분 [entailer!]로 완전히 자동으로 증명할 수 있다.
-- 
-- entailer!.
-- 
-- - (* Prove that loop body preserves invariant *)
-- 루프 본문이 불변식을 보존함을 증명한다.
-- hint.
-- 
-- (** As usual in any Hoare logic (including Separation Logic), we need to prove
--    that the loop body preserves the loop invariant, more precisely,
-- 분리 논리를 비롯한 여느 호어 논리에서처럼 루프 본문이 불변식을 보존함을 보여야 한다. 엄밀하게
-- 쓰면 다음과 같다.
--    - {Inv /\ Test} body {Inv}
--    where Test is the loop-test condition.  Here, the loop-test condition
--    in the original C code is [(v)], and its manifestation above the line is
--    the hypothesis [HRE: isptr v], meaning that [v] is a (non-null) pointer.
-- - {Inv /\ Test} body {Inv}에서 Test는 루프 조건식이다. 원래 C 코드의 조건식은 [(v)]이고, 증명
-- 상태의 구분선 위에는 가정 [HRE: isptr v]로 나타난다. 이는 [v]가 널이 아닌 포인터라는 뜻이다.
-- 
--    The loop invariant was [EX s1:_, EX s2:_, EX w:_, EX v:_, ...], and here
--    all the existentially quantified variables on the left side of the entailment
--    have been moved above the line:  [s1, s2: val] and [w,v: val].
-- 루프 불변식은 [EX s1:_, EX s2:_, EX w:_, EX v:_, ...]였다. 여기서는 함의 왼쪽에서 존재 양화사로
-- 묶였던 변수들이 모두 구분선 위로 이동해 [s1, s2: val]과 [w,v: val]로 나타난다.
-- 
--    The PROP part of the loop invariant was [sigma = rev s1 ++ s2], and
--    it has also been moved above the line, as hypothesis [H].
-- 불변식의 PROP 부분은 [sigma = rev s1 ++ s2]였고, 이 역시 가정 [H]로 구분선 위에 올라왔다.
-- 
--    So now we would like to do forward-symbolic execution through
--    the four assignment statements in the loop body. *)
-- 이제 루프 본문에 있는 네 대입문을 차례로 전방 기호 실행하려 한다.
-- 
-- Fail forward.
-- 
-- (** But we cannot go forward through [t=v->tail;] because that would
--    require a SEP conjunct in the precondition of the form
--    [data_at sh t_list (_,_) v], and there is no such conjunct.  Actually,
--    there is such a conjunct, but it is hiding inside [listrep s2 v].
--    That is, there is such a conjunct as long as [s2] is not [nil].
--    Let's do case analysis on s2: *)
-- 하지만 아직 [t=v->tail;]을 실행할 수 없다. 사전조건의 SEP 절에 [data_at sh t_list (_,_) v]
-- 형태의 항이 필요하기 때문이다. 겉으로는 보이지 않지만 [s2]가 [nil]이 아니라면 [listrep s2 v]
-- 안에 그 항이 들어 있다. s2를 경우별로 나누어 보자.
-- 
-- destruct s2 as [ | h r].
--  + (* s2=nil *)
-- 
--    (** Suppose [s2=nil].  If we unfold [listrep] . . . *)
-- [s2=nil]이라고 하자. [listrep]의 정의를 펼치면
--    unfold listrep at 2.
--    (** then we learn that [v=nullval].  To move this fact (or any proposition)
--     from the precondition to above-the-line, we use [Intros]: *)
-- [v=nullval]임을 알 수 있다. 이 사실처럼 사전조건에 있는 명제를 구분선 위로 옮길 때는 [Intros]를
-- 쓴다.
-- 
--    Intros.
-- 
--    (** Now, above the line, we have [v=nullval] and [isptr v];
--        this is a contradiction. *)
-- 이제 가정에 [v=nullval]과 [isptr v]가 함께 있다. 둘은 모순이다.
-- 
--    subst. contradiction.
-- 
--  + (* s2=h::r *)
-- 
--    (** Suppose [s2=h::r].  We can unfold/fold the [listrep] conjunct for [h::r];
--     if you don't remember why we do [unfold/fold], then replace the semicolon
--     (between the fold and the unfold) with a period and see what happens. *)
-- 이번에는 [s2=h::r]라고 하자. [h::r]에 대한 [listrep] 항을 펼쳤다가 접을 수 있다. [unfold/fold]를
-- 쓰는 이유가 떠오르지 않는다면 unfold와 fold 사이의 세미콜론을 마침표로 바꿔 결과를 확인해 보자.
-- 
--    unfold listrep at 2; fold listrep.
-- 
--    (** By the definition of [listrep], at address [v] there must exist a value [y]
--      and a list cell containing (h,y).  So let us move [y] above the line: *)
-- [listrep]의 정의에 따라 주소 [v]에는 어떤 값 [y]와 (h,y)를 담은 리스트 셀이 있어야 한다. [y]를
-- 구분선 위로 옮기자.
-- 
--    Intros y.
-- 
--    (** Now we have the appropriate SEP conjuncts to be able to go [forward]
--    through the loop body *)
-- 이제 루프 본문을 [forward]로 진행하는 데 필요한 SEP 항이 모두 갖추어졌다.
-- 
--    forward. (* t = v->tail *)
--    forward. (* v->tail = w; *)
--    forward. (* w = v; *)
--    forward. (* v = t; *)
-- 
--    (** At the end of loop body; we must reestablish the loop invariant.
--    The left-hand-side of this entailment is the current assertion (after
--    the loop body); the right-hand side is simply our loop invariant.
--    (Unfortunately, the [forward_while] tactic has "uncurried" the existentials
--    into a single EX that binds a 4-tuple.)
--    Since the proof goal is a complicated-looking entailment, let's see
--    if [entailer!] can simplify it a bit: *)
-- 루프 본문의 끝에서는 루프 불변식을 다시 보여야 한다. 함의의 왼쪽은 루프 본문 실행 후의 현재
-- 단언이고 오른쪽은 루프 불변식이다. 조금 불편하게도 [forward_while]이 네 존재 양화사를 4-튜플
-- 하나를 묶는 EX로 합쳐 놓았다. 복잡해 보이는 함의이니 [entailer!]가 어느 정도 단순화할 수 있는지
-- 보자.
-- 
--    entailer!.
-- 
--    (** Now, we can provide new values for [s1,s2,w,v] to instantiate the
--    four existentials; these are, respectively, [h::s1,r,v,y]. *)
-- 이제 네 존재 양화사를 구체화할 [s1,s2,w,v]의 새 값을 선택할 수 있다. 순서대로 [h::s1,r,v,y]다.
-- 
--    Exists (h::s1,r,v,y).
-- 
--    (** Again, we have a complicated-looking entailment; we ask [entailer!]
--    to reduce it some more. *)
-- 또 복잡해 보이는 함의가 남았다. [entailer!]로 조금 더 줄이자.
-- 
--    entailer!.
--    * simpl. rewrite app_ass. auto.
--    * unfold listrep at 3; fold listrep.
--      Exists w. entailer!.
-- 
-- - (* after the loop *)
-- 루프를 빠져나온 뒤
--   (** As usual in any Hoare logic (including Separation Logic), the
--     postcondition of a while-loop is {Inv /\ not Test}, where Inv is the
--     loop invariant and Test is the loop test.  Here, all the EXistentials
--     and PROPs of the loop invariant have been moved above the line as
--     [s1,s2,w,v,HRE,H].
-- 분리 논리를 비롯한 여느 호어 논리에서처럼 while 루프의 사후조건은 {Inv /\ not Test}다. Inv는
-- 루프 불변식이고 Test는 루프의 검사 조건이다. 여기서는 불변식에 들어 있던 EX 변수와 PROP 명제가
-- 모두 구분선 위로 이동해 [s1,s2,w,v,HRE,H]가 되었다.
-- 
--     We can always go [forward] through a [return] statement: *)
-- [return] 문은 언제든 [forward]로 진행할 수 있다.
-- forward.  (* return w;
-- 
--     Now we must prove that the current assertion (after the while-loop)
--   entails the function postcondition.  The left-hand side of this entailment
--   is what we had just before [forward] through the [return];
--   the right-hand side is the postcondition of [reverse_spec],
--   after the local variables (etc.) have been simplified away.  We must
--   demonstrate a pointer [q] (here it's called [x]) that satisfies the various
--   conditions.  Here it's easy to find [x], since it's constrained to be
--   equal to [w]: *)
-- 이제 루프를 빠져나온 뒤의 현재 단언에서 함수의 사후조건이 따라옴을 보여야 한다. 함의의 왼쪽은
-- [return]에 [forward]를 적용하기 직전의 단언이고, 오른쪽은 지역 변수 등을 정리한 [reverse_spec]의
-- 사후조건이다. 여러 조건을 만족하는 포인터 [q](여기서는 [x])를 제시해야 한다. [x]가 [w]와 같아야
-- 한다는 제약이 있으므로 선택은 간단하다.
-- 
-- Exists w; entailer!.
-- rewrite (proj1 H1) by auto.
-- unfold listrep at 2; fold listrep.
-- entailer!.
-- rewrite app_nil_r, rev_involutive.
-- auto.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Why separation logic? *)
-- ** 왜 분리 논리가 필요할까?
-- 
-- (** If we review our functional correctness proof for [reverse.c], it may
--   not be obvious why we need separation logic at all. Let's take a close look.
-- [reverse.c]의 기능적 정확성 증명을 돌아보면 굳이 분리 논리가 필요했는지 분명하지 않을 수 있다.
-- 자세히 살펴보자.
-- 
-- First, we build "separation" into the definition of [listrep]. The following is
-- our definition:
-- 우선 [listrep]의 정의 자체에 ‘분리’가 들어 있다. 정의를 다시 보자.
-- 
--   Fixpoint listrep (sigma: list val) (p: val) : mpred :=
--    match sigma with
--    | h::hs => EX y:val, data_at Tsh t_list (h,y) p  *  listrep hs y
--    | nil =>  !! (p = nullval) && emp
--    end.
-- 
-- In the nonempty list case, the head element is described by
-- 비어 있지 않은 리스트에서는 첫 원소를 다음과 같이 기술한다.
-- 
--    data_at Tsh t_list (h,y) p
-- 
-- which is separated (by the separating conjunction * ) from the rest of the list
-- 분리 논리곱 *은 이 원소를 아래의 나머지 리스트와 분리한다.
-- 
--    listrep hs y.
-- 
-- This separation ensures that no address could be used more than once in a
-- linked list. For example, considering a linked list of length at least 2,
-- 이 분리 덕분에 한 연결 리스트에서 같은 주소를 두 번 사용할 수 없다. 예를 들어 길이가 2 이상인
-- 연결 리스트를 보자.
-- 
--    listrep (a :: b :: l) x.
-- 
-- We know that there must be two addresses [y] and [z] such that
-- 다음 조건을 만족하는 두 주소 [y]와 [z]가 있어야 한다.
-- 
--       data_at Tsh t_list (a,y) x *
--       data_at Tsh t_list (b,z) y *
--       listrep l z.
-- 
-- The "separating conjunction" [*] tells us that [x] and [y] must be different!
-- Formally, we can prove the following two lemmas: *)
-- 분리 논리곱 [*]은 [x]와 [y]가 서로 달라야 함을 알려 준다. 이를 형식화하면 다음 두 보조정리를
-- 증명할 수 있다.
-- 
-- Lemma listrep_len_ge2_fact: forall (a b x: val) (l: list val),
--   listrep (a :: b :: l) x |--
--   EX y: val, EX z: val,
--       data_at Tsh t_list (a,y) x *
--       data_at Tsh t_list (b,z) y *
--       listrep l z.
-- Proof.
--   intros.
--   unfold listrep; fold listrep.
--   Intros y z.
--   Exists y z.
--   cancel.
-- Qed.
-- 
-- Lemma listrep_len_ge2_address_different: forall (a b x y z: val) (l: list val),
--   data_at Tsh t_list (a,y) x *
--   data_at Tsh t_list (b,z) y *
--   listrep l z |--
--   !! (x <> y).
-- Proof.
--   intros.
--   (** To prove that the addresses are different, we do case analysis first.
--     If [x = y], we use the following theorem: *)
-- 주소가 서로 다르다는 것을 보이려면 먼저 경우를 나눈다. [x = y]라고 가정한 경우에는 다음 정리를
-- 사용한다.
--   Check data_at_conflict.
--     (* : forall (sh : Share.t) (t : type) (v v' : reptype t) (p : val),
--          sepalg.nonidentity sh -> 0 < sizeof t ->
--          data_at sh t v p * data_at sh t v' p |-- FF *)
--   (** It says that we can derives address anti-aliasing from the "separation"
--     defined by [*]. *)
-- 이 정리는 [*]로 표현한 분리로부터 두 주소가 같은 메모리를 가리키지 않는다는 사실을 이끌어 낼 수
-- 있다는 뜻이다.
--   (** If [x <> y], the right side is already proved. *)
-- [x <> y]인 경우에는 오른쪽이 이미 성립한다.
--   destruct (Val.eq x y); [| apply prop_right; auto].
--   subst x.
--   sep_apply (data_at_conflict Tsh t_list (a, y)).
--   + auto.
--   + entailer!.
-- Qed.
-- 
-- (** Actually, even the property [x<>y] is not strong enough!  We need to
--   know that [x] does not overlap with _any field_ of record [y],
--   for example (in C notation)  [x != &(y->tail)] and [&(x->tail) != y].
--   Otherwise, when storing into [y->tail], we couldn't know that [x->head]
--   is not altered.
-- 사실 [x<>y]만으로도 충분하지 않다. [x]가 레코드 [y]의 어떤 필드와도 겹치지 않는다는 것을 알아야
-- 한다. 예를 들어 C 표기로 [x != &(y->tail)]이고 [&(x->tail) != y]여야 한다. 그렇지 않으면
-- [y->tail]에 값을 저장할 때 [x->head]가 바뀌지 않는다고 보장할 수 없다.
-- 
--  Without separation logic, we could still define [listrep'] using extra
--  clauses for address anti-aliasing. For example, a length-3 linked list
--  [listrep (a :: b :: c :: nil) x] can be: exists [y] and [z], such that [(a, y)]
--  is stored at [x], [(b, z)] is stored at [y], [(c, nullval)] is stored at [z] and
--  [x], [y] and [z] are different from each other. In general, that assertion will
--  be quadratically long (as a function of the length of the linked list).
--  Then, to make sure [x->head] is not at the same address as [y->tail], we'd need
--  even more assertions.
-- 분리 논리 없이도 주소가 서로 겹치지 않는다는 절을 추가해 [listrep']을 정의할 수 있다. 길이가 3인
-- 리스트 [listrep (a :: b :: c :: nil) x]라면, 어떤 [y]와 [z]가 있어서 [x]에 [(a, y)], [y]에
-- [(b, z)], [z]에 [(c, nullval)]가 저장되어 있고 [x], [y], [z]가 모두 다르다고 적으면 된다.
-- 일반적으로 이런 단언의 길이는 리스트 길이의 제곱에 비례한다. 게다가 [x->head]와 [y->tail]의
-- 주소까지 다르다고 보장하려면 단언을 더 추가해야 한다.
-- 
--  In our program correctness proof, we do (implicitly) use the fact that
--  different [SEP] clauses describe disjoint heaplets. Here is an
--  intermediate step in the proof of [body_reverse].
-- 이 프로그램의 정확성 증명도 서로 다른 [SEP] 항이 서로소인 힙 조각을 나타낸다는 사실을 암묵적으로
-- 사용한다. [body_reverse] 증명의 중간 단계를 보자.
-- 
--  (We rarely state intermediate proof goals such as this one.
--   We do it here to illustrate a point about separating conjunction.)  *)
-- 보통은 이렇게 중간 증명 목표를 명시하지 않는다. 여기서는 분리 논리곱의 역할을 보여 주기 위해
-- 적었다.
-- 
-- Lemma body_reverse_step: forall
--   {Espec : OracleKind}
--   (sigma : list val)
--   (s1 : list val)
--   (h : val)
--   (r : list val)
--   (w v : val)
--   (HRE : isptr v)
--   (H : sigma = rev s1 ++ h :: r)
--   (y : val),
--   semax (func_tycontext f_reverse Vprog Gprog nil)
--     (PROP ( )
--      LOCAL (temp _t y; temp _w w; temp _v v)
--      SEP (listrep s1 w; data_at Tsh t_list (h, y) v; listrep r y))
--     (Ssequence
--        (Sassign
--           (Efield
--              (Ederef (Etempvar _v (tptr (Tstruct _list noattr)))
--                      (Tstruct _list noattr))
--              _tail (tptr (Tstruct _list noattr)))
--           (Etempvar _w (tptr (Tstruct _list noattr))))
--        (Ssequence (Sset _w (Etempvar _v (tptr (Tstruct _list noattr))))
--                   (Sset _v (Etempvar _t (tptr (Tstruct _list noattr))))))
--     (normal_ret_assert
--        (PROP ( )
--         LOCAL (temp _v y; temp _w v; temp _t y)
--         SEP (listrep s1 w; data_at Tsh t_list (h, w) v; listrep r y))).
-- Proof.
--   intros.
--   abbreviate_semax.
-- (** Now, our proof goal is:
-- 현재 증명 목표는 다음과 같다.
-- 
--   semax Delta
--     (PROP ( )
--      LOCAL (temp _t y; temp _w w; temp _v v)
--      SEP (listrep s1 w; data_at Tsh t_list (h, y) v; listrep r y))
--     ((_v -> _tail) = _w; MORE_COMMANDS)
--     POSTCONDITION.
-- 
-- The next [forward] tactic will do symbolic execution of [v->tail = w]. *)
-- 다음 [forward] 전술은 [v->tail = w]를 기호 실행한다.
--    forward. (* v->tail = w;
-- 
--     It turns the precondition into:
-- 그 결과 사전조건은 다음과 같이 바뀐다.
-- 
--      PROP ( )
--      LOCAL (temp _t y; temp _w w; temp _v v)
--      SEP (listrep s1 w; data_at Tsh t_list (h, w) v; listrep r y).
-- 
-- It is no problem that the separating conjunct [data_at Tsh t_list (h, y) v] is
-- turned into [data_at Tsh t_list (h, w) v]. But why weren't the other separating
-- conjuncts like [listrep s1 w] affected?
-- 분리 논리곱의 항 [data_at Tsh t_list (h, y) v]가 [data_at Tsh t_list (h, w) v]로 바뀌는 것은
-- 자연스럽다. 그런데 [listrep s1 w] 같은 다른 항은 왜 영향을 받지 않을까?
-- 
-- Because they are separated! The separation ensures that address [v] is not used
-- in the linked list described by [listrep s1 w]. *)
-- 각 항이 분리되어 있기 때문이다. 이 분리 덕분에 [listrep s1 w]가 나타내는 연결 리스트에서는 주소
-- [v]를 쓰지 않는다고 보장할 수 있다.
-- Abort.
-- 
-- (** When C programs manipulate pointer data structures (or slices of arrays),
--   address anti-aliasing plays an important role in their  correctness proofs.
--   Separation logic is essential for reasoning about updates to these structures.
--   Verifiable C's SEP clause ensures separation between all its conjuncts. *)
-- C 프로그램이 포인터 자료구조나 배열의 일부분을 조작할 때, 주소들이 서로 겹치지 않는다는 사실은
-- 정확성 증명에 중요하다. 분리 논리는 이런 구조의 갱신을 추론하는 데 필수적이다. Verifiable C의
-- SEP 절은 그 안의 모든 항이 서로 분리됨을 보장한다.
-- 
-- (* 2026-08-24 10:27 *)

namespace VC.Verif_reverse

/-- Owned nodes in traversal order. Address zero represents the null pointer. -/
-- 소유한 노드를 순회 순서로 나열한다. 주소 0은 널 포인터를 나타낸다.
structure Node (α : Type) where
  address : Nat
  value : α
  next : Nat

abbrev Heap (α : Type) := List (Node α)

def listrep {α : Type} : List α → Nat → Heap α → Prop
  | [], p, h => p = 0 ∧ h = []
  | _ :: _, _, [] => False
  | x :: xs, p, n :: ns =>
    p ≠ 0 ∧ n.address = p ∧ n.value = x ∧
    p ∉ ns.map Node.address ∧ listrep xs n.next ns

theorem listrep_null (p : Nat) (h : Heap α) : listrep [] p h ↔ p = 0 ∧ h = [] := Iff.rfl

def reverseNodes (doneHead : Nat) (doneHeap : Heap α) : Heap α → Nat × Heap α
  | [] => (doneHead, doneHeap)
  | n :: tail => reverseNodes n.address ({ n with next := doneHead } :: doneHeap) tail

theorem reverse_values (source doneHeap : Heap α) (doneHead : Nat) :
    ((reverseNodes doneHead doneHeap source).2.map Node.value) =
      (source.map Node.value).reverse ++ doneHeap.map Node.value := by
  induction source generalizing doneHead doneHeap with
  | nil => simp [reverseNodes]
  | cons n ns ih => simp [reverseNodes, ih, List.append_assoc]

end VC.Verif_reverse


namespace VC.Verif_reverse

theorem reverse_spec (xs ys : List α) (p q : Nat) (source doneHeap : Heap α)
    (hs : listrep xs p source) (hd : listrep ys q doneHeap)
    (apart : ∀ a ∈ source.map Node.address, a ∉ doneHeap.map Node.address) :
    let result := reverseNodes q doneHeap source
    listrep (xs.reverse ++ ys) result.1 result.2 := by
  induction xs generalizing p q source doneHeap ys with
  | nil =>
    rcases hs with ⟨rfl, rfl⟩
    simpa [reverseNodes] using hd
  | cons x xs ih =>
    cases source with
    | nil => exact False.elim hs
    | cons n ns =>
      rcases hs with ⟨hp, addr, valEq, fresh, tailRep⟩
      let changed := { n with next := q }
      have newRep : listrep (x :: ys) n.address (changed :: doneHeap) :=
        ⟨by simpa [addr] using hp, rfl, valEq, apart n.address (by simp), hd⟩
      have separated : ∀ a ∈ ns.map Node.address, a ∉ (changed :: doneHeap).map Node.address := by
        intro a hm
        simp only [List.map_cons, List.mem_cons, not_or]
        constructor
        · intro eq
          apply fresh
          simpa [eq, changed, addr] using hm
        · exact apart a (List.mem_cons_of_mem _ hm)
      simpa [reverseNodes, changed, List.append_assoc] using
        ih (x :: ys) n.next n.address ns (changed :: doneHeap) tailRep newRep separated

end VC.Verif_reverse


namespace VC.Verif_reverse

/-- null 포인터는 유효하다. 나머지 포인터는 소유한 노드의 주소여야 한다. -/
def validPointer (p : Nat) (h : Heap α) : Prop := p = 0 ∨ p ∈ h.map Node.address

theorem listrep_local_facts (xs : List α) (p : Nat) (h : Heap α) (hr : listrep xs p h) :
    p = 0 ↔ xs = [] := by
  cases xs with
  | nil => exact ⟨fun _ => rfl, fun _ => hr.1⟩
  | cons a as =>
    cases h with
    | nil => exact False.elim hr
    | cons n ns => simp [hr.1]

theorem listrep_valid_pointer (xs : List α) (p : Nat) (h : Heap α) (hr : listrep xs p h) :
    validPointer p h := by
  cases xs with
  | nil => exact Or.inl hr.1
  | cons a as =>
    cases h with
    | nil => exact False.elim hr
    | cons n ns => exact Or.inr (by simp [hr.2.1])

theorem listrep_len_ge2_fact (a b : α) (xs : List α) (x : Nat) (h : Heap α)
    (hr : listrep (a :: b :: xs) x h) :
    ∃ y z ns, h = ⟨x,a,y⟩ :: ⟨y,b,z⟩ :: ns ∧ listrep xs z ns := by
  cases h with
  | nil => exact False.elim hr
  | cons first ns =>
    rcases hr with ⟨_, ha, va, _, hr⟩
    cases ns with
    | nil => exact False.elim hr
    | cons second ns =>
      rcases hr with ⟨_, hb, vb, _, tailRep⟩
      refine ⟨first.next, second.next, ns, ?_, tailRep⟩
      cases first
      cases second
      simp_all

theorem listrep_len_ge2_address_different (a b : α) (xs : List α) (x y z : Nat) (tailHeap : Heap α)
    (hr : listrep (a :: b :: xs) x (⟨x,a,y⟩ :: ⟨y,b,z⟩ :: tailHeap)) : x ≠ y := by
  intro eq
  exact hr.2.2.2.1 (by simp [eq])

end VC.Verif_reverse

namespace VC.Verif_reverse

def dataAtNode (v : α) (next p : Nat) (h : Heap α) : Prop :=
  p ≠ 0 ∧ h = [⟨p,v,next⟩]

theorem data_at_isptr_example1 (v : α) (next p : Nat) (h : Heap α)
    (cell : dataAtNode v next p h) : p ≠ 0 := cell.1

theorem struct_list_valid_pointer_example (v : α) (next p : Nat) (h : Heap α)
    (cell : dataAtNode v next p h) : validPointer p h := by
  rcases cell with ⟨_,rfl⟩
  exact Or.inr (by simp)

theorem body_reverse (xs : List α) (p : Nat) (h : Heap α) (rep : listrep xs p h) :
    let result := reverseNodes 0 [] h
    listrep xs.reverse result.1 result.2 := by
  simpa using reverse_spec xs [] p 0 h [] rep ⟨rfl,rfl⟩ (by simp)

end VC.Verif_reverse

namespace VC.Verif_reverse

/-- 루프 본문에서 v의 첫 노드를 w 앞으로 옮겨도 나머지를 포함한 원래 값 목록은 보존된다. -/
theorem body_reverse_step (sigma s1 : List α) (v : α) (rest : List α) (w p : Nat)
    (doneHeap : Heap α) (node : Node α) (tailHeap : Heap α)
    (inv : sigma = s1.reverse ++ v :: rest)
    (doneRep : listrep s1 w doneHeap) (pending : listrep (v :: rest) p (node :: tailHeap))
    (apart : ∀ addr ∈ (node :: tailHeap).map Node.address, addr ∉ doneHeap.map Node.address) :
    sigma = (v :: s1).reverse ++ rest ∧
    listrep (v :: s1) p ({node with next := w} :: doneHeap) ∧
    listrep rest node.next tailHeap := by
  rcases pending with ⟨hp, ha, hv, _, tailRep⟩
  exact ⟨by simpa [List.append_assoc] using inv,
    ⟨hp, ha, hv, apart p (by simp [ha]), doneRep⟩, tailRep⟩

end VC.Verif_reverse
