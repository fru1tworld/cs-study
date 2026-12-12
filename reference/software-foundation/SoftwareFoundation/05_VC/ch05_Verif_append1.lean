import SoftwareFoundation.«05_VC».ch02_Verif_reverse

-- https://softwarefoundations.cis.upenn.edu/vc-current/Verif_append1.html

-- (** * Verif_append1: List segments *)
-- * Verif_append1: 리스트 구간
-- 
-- (** Here is a little C program, [append.c]
-- 짧은 C 프로그램 [append.c]를 살펴보자.
-- 
--     #include <stddef.h>
-- 
--     struct list {int head; struct list *tail;};
-- 
--     struct list *append (struct list *x, struct list *y) {
--       struct list *t, *u;
--       if (x==NULL)
--         return y;
--       else {
--         t = x;
--         u = t->tail;
--         while (u!=NULL) {
--           t = u;
--           u = t->tail;
--         }
--         t->tail = y;
--         return x;
--       }
--     }
-- 
-- In this chapter, we will learn to verify this in-place linked-list-append
-- operation. That is, two original lists will be destructed and a new list,
-- the concatenation of them, will be constructed in this program.
-- As we did in previous chapters, we import VST and the C program's AST. *)
-- 이 장에서는 기존 노드를 그대로 사용해 두 연결 리스트를 이어 붙이는 연산을 검증한다. 프로그램이
-- 기존 두 리스트의 연결 구조를 바꾸면 두 리스트의 원소를 차례로 잇는 새 리스트가 된다. 앞선
-- 장에서처럼 먼저 VST와 C 프로그램의 추상 구문 트리(AST)를 가져온다.
-- 
-- Require VC.Preface. (* Check for the right version of VST *)
-- VST 버전이 맞는지 확인한다.
-- 
-- Require Import VST.floyd.proofauto.
-- Require Import VC.append.
-- #[export] Instance CompSpecs : compspecs. make_compspecs prog. Defined.
-- Definition Vprog : varspecs. mk_varspecs prog. Defined.
-- 
-- (* ================================================================= *)
-- (** ** Specification of the [append] function. *)
-- ** [append] 함수의 명세
-- 
-- (** Here we just copy what we have defined in [Verif_reverse] *)
-- 여기서는 [Verif_reverse]에서 작성한 정의를 그대로 가져온다.
-- 
-- Definition t_list := Tstruct _list noattr.
-- 
-- Fixpoint listrep (sigma: list val) (p: val) : mpred :=
--  match sigma with
--  | h::hs =>
--     EX y:val,
--       data_at Tsh t_list (h,y) p  *  listrep hs y
--  | nil =>
--     !! (p = nullval) && emp
--  end.
-- 
-- Arguments listrep sigma p : simpl never.
-- 
-- (** Then we can easily describe the functionality of this [append]. *)
-- 이 정의를 사용하면 [append]가 어떤 일을 해야 하는지 간단히 명세할 수 있다.
-- 
-- Definition append_spec :=
--  DECLARE _append
--   WITH x: val, y: val, s1: list val, s2: list val
--   PRE [ tptr t_list , tptr t_list]
--      PROP()
--      PARAMS (x; y)
--      SEP (listrep s1 x; listrep s2 y)
--   POST [ tptr t_list ]
--     EX r: val,
--      PROP()
--      RETURN(r)
--      SEP (listrep (s1++s2) r).
-- 
-- Definition Gprog : funspecs := [ append_spec ].
-- 
-- (* ================================================================= *)
-- (** ** List segments. *)
-- ** 리스트 구간
-- 
-- (** When verifying this program, a critical step is to figure out
-- a correct loop invariant. If we try to simulate this program,
-- especially the loop in it, we may want a loop invariant which
-- can be illustrated by the following diagram.
-- (The following diagram is best demonstrated with a monospaced font. )
-- 이 프로그램을 검증하려면 적절한 루프 불변식을 찾아야 한다. 특히 루프가 실행되는 과정을 따라가
-- 보면, 각 반복에서 유지해야 할 상태를 다음 그림처럼 나타낼 수 있다. 그림은 고정폭 글꼴로 보면
-- 정렬이 맞는다.
-- 
--         +---+---+            +---+---+   +---+---+   +---+---+
--   x ==> |   |  ===> ... ===> |   | t ==> | b | u ==> |   |  ===> ...
--         +---+---+            +---+---+   +---+---+   +---+---+
-- 
--       | <========= s1a =========> |       (b)       | <==== s1c ====> |
--       | <============================= s1 ==========================> |
-- 
--         +---+---+   +---+---+   +---+---+
--   y ==> |   |  ===> |   |   ==> |   |  ===> ...
--         +---+---+   +---+---+   +---+---+
-- 
--       | <================ s2 =================> |
-- *)
-- 
-- (** To describe this loop invariant, we need a separation logic predicate to
-- describe the partial linked list from address [x] to address [t] with contents
-- [s1a]. This must be a new predicate different from [listrep] because [listrep]
-- describes linked lists ending with [NULL] which is not the case here. We call
-- this new predicate [lseg], pronounced "list-segment". *)
-- 이 불변식을 표현하려면 주소 [x]에서 주소 [t]까지 이어지고 내용이 [s1a]인 연결 리스트 구간을
-- 나타내는 분리 논리 술어가 필요하다. [listrep]는 [NULL]로 끝나는 연결 리스트를 나타내지만, 이
-- 구간은 [t]에서 끝난다. 그래서 리스트 구간(list segment)을 나타내는 새 술어 [lseg]를 정의한다.
-- 
-- Fixpoint lseg (contents: list val) (x z: val) : mpred :=
--   match contents with
--   | nil => !! (x = z) && emp
--   | h::hs => EX y:val, data_at Tsh t_list (h, y) x * lseg hs y z
--   end.
-- 
-- Arguments lseg contents x z : simpl never.
-- 
-- (** Now, we can prove some useful properties about [lseg]. *)
-- 이제 [lseg]의 성질 몇 가지를 증명해 보자.
-- 
-- (** **** Exercise: 1 star, standard (singleton_lseg) *)
-- **** 연습문제: 별 1개, 표준 (singleton_lseg)
-- Lemma singleton_lseg: forall (a: val) (x y: val),
--   data_at Tsh t_list (a, y) x |-- lseg [a] x y.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** It is critical to observe that a partial linked list defined by
--  [lseg s x y] may have a loop. For example, the following diagram does
--  satisfy [lseg [a; b] x y].
-- (The following diagram is best demonstrated with a monospaced font. )
-- [lseg s x y]가 나타내는 연결 리스트 구간에는 순환이 있을 수 있다는 점에 주목하자. 예를 들어 아래
-- 그림의 구조도 [lseg [a; b] x y]를 만족한다. 고정폭 글꼴로 보면 그림의 정렬이 맞는다.
-- 
--         +---+---+   +---+---+
--   x ==> | a | y ==> | b | y ====+
--         +---+---+   +- -+---+   |
--                       ^         |
--                       |         |
--                       +=========+
-- 
-- We can prove this formally. *)
-- 이를 형식적으로도 증명할 수 있다.
-- 
-- Lemma lseg_maybe_loop: forall (a b x y: val),
--   data_at Tsh t_list (a, y) x * data_at Tsh t_list (b, y) y
--   |-- lseg [a; b] x y.
-- Proof.
--   intros.
--   unfold lseg.
--   Exists y.
--   Exists y.
--   entailer!.
-- Qed.
-- 
-- (** Is our definition of [lseg] wrong? The answer is no because a loopy [lseg]
-- cannot connect to a nonempty linked list. For instance, we can prove that
-- 그렇다면 [lseg]의 정의가 잘못된 것일까? 그렇지 않다. 순환하는 [lseg]의 끝에는 비어 있지 않은
-- 연결 리스트를 이어 붙일 수 없기 때문이다. 예를 들어 다음 단언을 가정해 보자.
-- 
--   data_at Tsh t_list (a, y) x * data_at Tsh t_list (b, y) y * listrep [c] y
-- 
-- will lead to a contradication. Here, the first two separating conjuncts build
-- a loopy [lseg] and the third separating conjunct is a nonempty [listrep]. *)
-- 이 가정에서는 모순이 도출된다. 분리 논리곱의 처음 두 항은 순환하는 [lseg]를 구성하고, 세 번째
-- 항은 비어 있지 않은 [listrep]를 나타낸다.
-- 
-- Lemma loopy_lseg_not_bad: forall (a b c x y: val),
--   data_at Tsh t_list (a, y) x * data_at Tsh t_list (b, y) y * listrep [c] y
--     |-- FF.
-- Proof.
--   intros.
--   unfold listrep.
--   Intros u.
--   subst.
-- Check (data_at_conflict Tsh t_list (c, nullval)).
--   sep_apply (data_at_conflict Tsh t_list (c, nullval)).
--   + auto.
--   + entailer!.
-- Qed.
-- 
-- (** Important note!  The proof above demonstrates the use of the [sep_apply]
--  tactic.  Step through that part of the proof to see what [sep_apply] does. *)
-- 위 증명에는 [sep_apply] 전술을 사용하는 부분이 있다. 그 부분을 한 단계씩 실행해 [sep_apply]가
-- 증명 상태를 어떻게 바꾸는지 확인하라.
-- 
-- (** Now we can prove the following theorems about partial linked
--  lists and complete linked lists. *)
-- 이제 연결 리스트 구간과 완전한 연결 리스트의 관계를 나타내는 다음 정리들을 증명할 수 있다.
-- 
-- (** **** Exercise: 1 star, standard (lseg_lseg) *)
-- **** 연습문제: 별 1개, 표준 (lseg_lseg)
-- Lemma lseg_lseg: forall (s1 s2: list val) (x y z: val),
--   lseg s1 x y * lseg s2 y z |-- lseg (s1 ++ s2) x z.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (lseg_list) *)
-- **** 연습문제: 별 1개, 표준 (lseg_list)
-- Lemma lseg_list: forall (s1 s2: list val) (x y: val),
--   lseg s1 x y * listrep s2 y |-- listrep (s1 ++ s2) x.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Is it possible to define [lseg] in a different way so that loopy
--    situations can be banned?  Yes.  We discuss this near the end of
--    the chapter. *)
-- 순환이 생기지 않도록 [lseg]를 다르게 정의할 수도 있을까? 가능하다. 이 장 끝부분에서 그 정의를
-- 살펴본다.
-- 
-- (* ================================================================= *)
-- (** ** Proof of the [append] function *)
-- ** [append] 함수의 정확성 증명
-- 
-- (** Before verifying the functional correctness of [append], we still need
-- to add lemmas to hint databases for separation logic predicates. Readers
-- may copy proofs from [Verif_reverse] or just skip down to "End of the
-- material". *)
-- [append]의 기능적 정확성을 검증하기 전에 분리 논리 술어에 관한 보조정리들을 힌트 데이터베이스에
-- 추가해야 한다. [Verif_reverse]에서 증명을 복사하거나, 아래에서 그 장의 내용이 끝난다는 표시가
-- 나올 때까지 건너뛰어도 된다.
-- 
-- Lemma listrep_local_facts:
--   forall sigma p,
--    listrep sigma p |--
--    !! (is_pointer_or_null p /\ (p=nullval <-> sigma=nil)).
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- #[export] Hint Resolve listrep_local_facts : saturate_local.
-- 
-- Lemma listrep_valid_pointer:
--   forall sigma p,
--    listrep sigma p |-- valid_pointer p.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- #[export] Hint Resolve listrep_valid_pointer : valid_pointer.
-- 
-- (** (End of the material repeated from Verif_reverse.v) *)
-- (여기까지가 Verif_reverse.v에서 가져온 내용이다.)
-- 
-- (** In C programs, we test whether the head pointer of a linked list is null
--  to determine whether that list is empty or not. Thus, from a separating
--  conjunct [listrep contents x], it is useful to prove [contents = nil] (or
--  [contents <> nil]) when knowing that [x = nullval] (or [x <> nullval]). The
--  following two lemmas state such correlation. They will be used several
--  times in the C function [append]'s correctness proof. *)
-- C에서는 연결 리스트의 머리 포인터가 null인지 검사해 리스트가 비었는지 알아낸다. 따라서 분리
-- 논리곱에 [listrep contents x]가 있을 때, [x = nullval]이면 [contents = nil]을, [x <> nullval]이면
-- [contents <> nil]을 알아낼 수 있으면 편리하다. 다음 두 보조정리가 이 관계를 나타내며, C 함수
-- [append]의 정확성을 증명할 때 여러 번 쓰인다.
-- 
-- (** **** Exercise: 1 star, standard (listrep_null) *)
-- **** 연습문제: 별 1개, 표준 (listrep_null)
-- Lemma listrep_null: forall contents x,
--   x = nullval ->
--   listrep contents x = !! (contents=nil) && emp.
-- Proof.
-- (** Hint: One way to prove [P=Q], where P and Q are [mpred]s,
--   is to apply [pred_ext] and then prove [P|--Q] and [Q|--P]. *)
-- 힌트: P와 Q가 [mpred]일 때 [P=Q]를 증명하는 한 가지 방법은 [pred_ext]를 적용한 뒤 [P|--Q]와
-- [Q|--P]를 각각 증명하는 것이다.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (listrep_nonnull) *)
-- **** 연습문제: 별 1개, 표준 (listrep_nonnull)
-- Lemma listrep_nonnull: forall contents x,
--   x <> nullval ->
--   listrep contents x =
--     EX h: val, EX hs: list val, EX y:val,
--       !! (contents = h :: hs) && data_at Tsh t_list (h, y) x * listrep hs y.
-- Proof.
-- (** Again, [pred_ext] will be useful here. *)
-- 여기서도 [pred_ext]를 활용할 수 있다.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Now, let's prove this [append] function correct. *)
-- 이제 [append] 함수의 정확성을 증명해 보자.
-- 
-- (** **** Exercise: 3 stars, standard (body_append) *)
-- **** 연습문제: 별 3개, 표준 (body_append)
-- Lemma body_append: semax_body Vprog Gprog f_append append_spec.
-- Proof.
-- start_function.
-- forward_if. (* if (x == NULL) *)
-- - (* If-then *)
-- if 문의 참 분기
--   (** This if-then branch handles the cases in which [x] is null. In other
--    words, [s1] should be [nil]. We can easily derive this by [listrep_null].
--    The rest of the proof in this branch is left as an exercise. *)
-- 참 분기에서는 [x]가 null이므로 [s1]은 [nil]이어야 한다. [listrep_null]을 적용하면 이를 바로 알
-- 수 있다. 나머지 증명은 연습문제로 남긴다.
--   rewrite (listrep_null _ x) by auto.
--   (* FILL IN HERE *) admit.
-- - (* If-else *)
-- if 문의 거짓 분기
--   (** This time, we know that [x] is not null; thus [s1] should
--     be nonempty. *)
-- 이번에는 [x]가 null이 아니므로 [s1]이 비어 있지 않다.
--   rewrite (listrep_nonnull _ x) by auto.
--   Intros h r u.
--   forward. (* t = x; *)
--   forward. (* u = t -> tail; *)
-- 
--   (** After symbolically executing two assignment commands, we arrive
--      at the while loop. As mentioned above, we can verify it using
--      the following loop invariant. *)
-- 두 대입문을 기호 실행하면 while 루프에 도달한다. 앞에서 살펴본 대로 다음 불변식을 사용해 루프를
-- 검증할 수 있다.
--   forward_while
--       ( EX s1a: list val, EX b: val, EX s1c: list val, EX t: val, EX u: val,
--         PROP (s1 = s1a ++ b :: s1c)
--         LOCAL (temp _x x; temp _t t; temp _u u; temp _y y)
--         SEP (lseg s1a x t;
--              data_at Tsh t_list (b, u) t;
--              listrep s1c u;
--              listrep s2 y))%assert.
--  + (* current assertion implies loop invariant *)
-- 현재 단언에서 루프 불변식이 따라온다.
--       Exists (@nil val) h r x u.
--       subst s1. entailer!. unfold lseg; entailer!.
--  + (* loop test is safe to execute *)
-- 루프 조건을 안전하게 평가할 수 있다.
--       entailer!.
--  +  (* loop body preserves invariant *)
-- 루프 본문을 실행해도 불변식이 유지된다.
--     (** We know [u] is not null from the fact that the loop condition
--        is true. Thus we can represent [s1c] in the form of [(c :: s1d)]. *)
-- 루프 조건이 참이므로 [u]는 null이 아니다. 따라서 [s1c]를 [(c :: s1d)] 꼴로 나타낼 수 있다.
--     clear h r u H0; rename u0 into u.
--     rewrite (listrep_nonnull _ u) by auto.
--     Intros c s1d z.
--     forward. (* t = u; *)
--     forward. (* u = t -> tail; *)
-- 
--     (** In the end of the loop body, we need to re-establish the
--       loop invariant. At this point, the memory layout can be
--       illustrated by the following diagram.
-- 루프 본문이 끝날 때는 불변식이 다시 성립함을 보여야 한다. 이 시점의 메모리 배치는 다음 그림과
-- 같다.
-- 
--       (The following diagram is best demonstrated with a monospaced font. )
-- (다음 그림은 고정폭 글꼴로 보면 정렬이 맞는다.)
-- 
--                                  new t       new u
-- 새 t    새 u
--                                    |           |
--                                    |           |
--                  +---+---+   +---+---+   +---+---+   +---+---+
--   x ==> ... ===> |   | t ==> | b | u ==> | c | z ==> |   |  ===> ...
--                  +---+---+   +---+---+   +---+---+   +---+---+
-- 
--       | <===== s1a =====> |   (b)         (c)      | <==== s1d ====> |
--       | <========== new s1a ========> |  (new b)   | <== new s1c ==> |
-- 
--         +---+---+   +---+---+   +---+---+
--   y ==> |   |  ===> |   |   ==> |   |  ===> ...
--         +---+---+   +---+---+   +---+---+
--       | <================ s2 =================> |
-- 
--  Clearly, [s1a ++ b :: nil] should be the new value of [s1a];  [c] should be
--  the new value of [b]; [s1d] should be the new value of [s1c]; [u] should be
--  the new value of [t]; and [z] should be the new value of [u]. The next
--  command instantiates the existentially quantified variables in our loop
--  invariant accordingly. *)
-- 다음 반복에서 [s1a]의 값은 [s1a ++ b :: nil]이고, [b]의 값은 [c], [s1c]의 값은 [s1d]가 된다.
-- 포인터 [t]는 [u]로, [u]는 [z]로 바뀐다. 다음 명령은 루프 불변식에서 존재 기호로 묶인 변수들에 이
-- 값들을 대입한다.
-- 
--    Exists ((s1a ++ b :: nil),c,s1d,u,z). unfold fst, snd.
-- 
--   (** As usual, we try [entailer!] to solve this proof goal. This time,
--  [entailer!] does not solve it directly. Instead, two simplified proof goals
--  are left. Their proofs are left for the reader, using [app_assoc],
--  [singleton_lseg] and [lseg_lseg]. *)
-- 평소처럼 [entailer!]를 적용해 보자. 이번에는 목표를 바로 해결하지 못하고 더 간단한 목표 두 개를
-- 남긴다. [app_assoc], [singleton_lseg], [lseg_lseg]를 사용해 직접 증명해 보라.
--     entailer!.
--     * (* FILL IN HERE *) admit.
--     * (* FILL IN HERE *) admit.
--  + (* after the loop *)
-- 루프를 빠져나온 뒤
--    (** After exiting the loop, the loop condition must be false, i.e.
--     [u] is the null pointer. Thus [s1c = nil] and [s1 = s1a ++ [b]]. *)
-- 루프를 빠져나왔으므로 루프 조건은 거짓이다. 즉, [u]는 null 포인터다. 따라서 [s1c = nil]이고
-- [s1 = s1a ++ [b]]이다.
--   clear h r u H0; rename u0 into u.
--   rewrite (listrep_null s1c) by auto.
--   Intros.
--   subst s1c.
-- 
--   (** The rest of the proof is standard. Hint, [singleton_lseg],
--     [lseg_lseg] and/or [lseg_list] may be useful. *)
-- 나머지는 익숙한 방식으로 증명할 수 있다. 힌트: [singleton_lseg], [lseg_lseg], [lseg_list] 가운데
-- 필요한 보조정리를 골라 사용하라.
--   (* FILL IN HERE *) admit.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Additional exercises: more proofs about list segments *)
-- ** 추가 연습문제: 리스트 구간의 성질 증명하기
-- 
-- (** For verifying the C function [append], it is enough to have only three
--  separation logic proof rules about [lseg]: [singleton_lseg], [lseg_lseg]
--  and [lseg_list]. The following exercises are other important properties
--  of [lseg]. *)
-- C 함수 [append]를 검증하는 데는 [lseg]에 관한 분리 논리의 추론 규칙 [singleton_lseg],
-- [lseg_lseg], [lseg_list] 세 개면 충분하다. 다음 연습문제에서는 [lseg]의 다른 중요한 성질을
-- 증명한다.
-- 
-- (** **** Exercise: 1 star, standard: (lseg2listrep) *)
-- **** 연습문제: 별 1개, 표준 (lseg2listrep)
-- Lemma lseg2listrep: forall s x,
--   lseg s x nullval |-- listrep s x.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard: (listrep2lseg) *)
-- **** 연습문제: 별 1개, 표준 (listrep2lseg)
-- Lemma listrep2lseg: forall s x,
--   listrep s x |-- lseg s x nullval.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- Corollary lseg_listrep_equiv: forall s x,
--   lseg s x nullval = listrep s x.
-- Proof.
--   intros.
--   apply pred_ext.
--   + apply lseg2listrep.
--   + apply listrep2lseg.
-- Qed.
-- 
-- (** **** Exercise: 2 stars, standard: (lseg_lseg_inv) *)
-- **** 연습문제: 별 2개, 표준 (lseg_lseg_inv)
-- Lemma lseg_lseg_inv: forall s1 s2 x z,
--   lseg (s1 ++ s2) x z |-- EX y: val, lseg s1 x y * lseg s2 y z.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard: (loopy_lseg_no_connection) *)
-- **** 연습문제: 별 2개, 표준 (loopy_lseg_no_connection)
-- Lemma loopy_lseg_no_connection: forall s1 s2 x y z,
--   s1 <> nil ->
--   s2 <> nil ->
--   x = y ->
--   lseg s1 x y * lseg s2 y z |-- FF.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Additional exercises: loop-free list segments *)
-- ** 추가 연습문제: 순환이 없는 리스트 구간
-- 
-- (** In the following exercise, try to redo the proof above
--   using a different partial-linked-list predicate.
-- 다음 연습문제에서는 연결 리스트 구간을 나타내는 다른 술어를 사용해 앞의 증명을 다시 작성해 보자.
-- 
--  We have mentioned that the [lseg] predicate allows a loopy structure,
--  which is quite counterintuitive. Here is an alternate definition that
--  prohibits loops: *)
-- 앞에서 본 것처럼 [lseg] 술어는 순환 구조도 허용한다. 리스트 구간에 대한 직관과 다소 어긋나는
-- 부분이다. 다음과 같이 정의하면 순환을 허용하지 않을 수 있다.
-- 
-- Fixpoint nt_lseg (contents: list val) (x z: val) : mpred :=
--   match contents with
--   | nil => !! (x = z) && emp
--   | h::hs => EX y:val, !! (x <> z)
--                    && data_at Tsh t_list (h, y) x * nt_lseg hs y z
--   end.
-- 
-- Arguments nt_lseg contents x z : simpl never.
-- 
-- (** Here, "nt" means no-touch. *)
-- 여기서 nt는 ‘닿지 않는다(no-touch)’는 뜻이다.
-- 
-- (** The difference between [nt_lseg] and [lseg] is the extra proposition
--   [x <> z] in the nonempty situation. This extra clause in [nt_lseg]
--   prevents loop structures.
-- [nt_lseg]와 [lseg]의 차이는 구간이 비어 있지 않을 때 [x <> z]라는 조건을 하나 더 요구한다는
-- 점이다. [nt_lseg]에서는 이 조건이 순환을 막는다.
-- 
--   The proof theories of [nt_lseg] and [lseg] are a bit different as
--   well. The following diagram shows that the counterpart of [lseg_lseg]
--   is not valid!
-- [nt_lseg]와 [lseg]에는 각각 다른 추론 규칙이 적용된다. 다음 그림을 보면 [lseg_lseg]에 대응하는
-- 규칙이 [nt_lseg]에서는 성립하지 않는다는 것을 알 수 있다.
-- 
--         +---+---+   +---+---+   +---+---+   +---+---+
--   x ==> | a | u ==> | b | y ==> | c | v ==> | d | u ===+
--         +---+---+   +- -+---+   +---+---+   +---+---+  |
--                       ^                                |
--                       |                                |
--                       +================================+
-- 
--   In this example, both [ [a; b] ] and [ [c; d] ] are stored in loop-free
--   partial linked lists but it is not true for their concatenation. In
--   general, if [(nt_lseg s1 x y)] and [(nt_lseg s2 y z)] describe two
--   loop-free partial linked lists, the assertion
-- 이 예에서는 [ [a; b] ]와 [ [c; d] ]가 각각 순환 없는 연결 리스트 구간에 저장되어 있지만, 둘을
-- 잇고 나면 순환이 생긴다. 일반적으로 [(nt_lseg s1 x y)]와 [(nt_lseg s2 y z)]가 각각 순환 없는
-- 구간을 나타내더라도 다음 단언만으로는
-- 
--     (nt_lseg s1 x y * nt_lseg s2 y z)
-- 
--   cannot ensure that the structure is loop free. Specifically, the address
--   [z] may be used in [(nt_lseg s1 x y)]. In other words,
-- 전체 구조에 순환이 없다고 보장할 수 없다. 주소 [z]가 이미 [(nt_lseg s1 x y)] 안에서 쓰이고 있을
-- 수 있기 때문이다. 이를 식으로 쓰면 다음과 같다.
-- 
--    nt_lseg s1 x y * nt_lseg s2 y z |-/- nt_lseg (s1 ++ s2) x z
-- *)
-- 
-- (** For [nt_lseg], the following proof rules are useful. *)
-- [nt_lseg]를 다룰 때는 다음 추론 규칙들이 유용하다.
-- 
-- (** **** Exercise: 2 stars, standard, optional (nt_lseg) *)
-- **** 연습문제: 별 2개, 표준, 선택 (nt_lseg)
-- Lemma singleton_nt_lseg: forall (contents: list val) (a x y: val),
--   data_at Tsh t_list (a, y) x * listrep contents y |--
--   nt_lseg [a] x y * listrep contents y.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (singleton_nt_lseg') *)
-- **** 연습문제: 별 2개, 표준, 선택 (singleton_nt_lseg')
-- Lemma singleton_nt_lseg': forall (a b x y z: val),
--   data_at Tsh t_list (a, y) x * data_at Tsh t_list (b, z) y |--
--   nt_lseg [a] x y * data_at Tsh t_list (b, z) y.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (nt_lseg_nt_lseg) *)
-- **** 연습문제: 별 2개, 표준, 선택 (nt_lseg_nt_lseg)
-- Lemma nt_lseg_nt_lseg: forall (s1 s2: list val) (a x y z u: val),
--   nt_lseg s1 x y * nt_lseg s2 y z * data_at Tsh t_list (a, u) z |--
--   nt_lseg (s1 ++ s2) x z * data_at Tsh t_list (a, u) z.
-- Proof.
-- (** Hint:  This lemma illustrates the most classic case where aggressive
--  [cancel] can turn a provable goal into an unprovable goal.  For that reason,
--   you may need to use [entailer] rather than [entailer!] at one point. *)
-- 힌트: 이 보조정리는 [cancel]을 너무 적극적으로 적용하면 증명할 수 있던 목표조차 증명할 수 없게
-- 되는 대표적인 예다. 증명 도중 한 곳에서는 [entailer!] 대신 [entailer]를 써야 할 수 있다.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (nt_lseg_list) *)
-- **** 연습문제: 별 2개, 표준, 선택 (nt_lseg_list)
-- Lemma nt_lseg_list: forall (s1 s2: list val) (x y: val),
--   nt_lseg s1 x y * listrep s2 y |-- listrep (s1 ++ s2) x.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Now, we will use [nt_lseg] instead of [lseg] in the loop invariant to
-- prove [body_append]. *)
-- 이제 루프 불변식에서 [lseg]를 [nt_lseg]로 바꾸어 [body_append]를 증명해 보자.
-- 
-- (** **** Exercise: 3 stars, standard, optional (body_append_alter1) *)
-- **** 연습문제: 별 3개, 표준, 선택 (body_append_alter1)
-- Lemma body_append_alter1: semax_body Vprog Gprog f_append append_spec.
-- Proof.
-- start_function.
-- forward_if. (* if (x == NULL) *)
-- - (* If-then *)
-- if 문의 참 분기
--  rewrite (listrep_null _ x) by auto.
--  (* FILL IN HERE *) admit.
-- - (* If-else *)
-- if 문의 거짓 분기
--  rewrite (listrep_nonnull _ x) by auto.
--  Intros h r u.
--  forward. (* t = x; *)
--  forward. (* u = t -> tail; *)
--  (** Now use [forward_while] to verify this while loop.  Remember,
--   [forward_while] will generate four proof goals: current precondition
--   implies loop invariant; loop test is safe to execute; loop body preserves
--   invariant; and the correctness of after-loop commands. *)
-- [forward_while]을 사용해 이 while 루프를 검증하라. [forward_while]은 네 가지 목표를 만든다. 현재
-- 사전조건에서 불변식이 따라오는지, 루프 조건을 안전하게 평가할 수 있는지, 본문을 실행해도
-- 불변식이 유지되는지, 루프 뒤의 명령들이 올바른지 각각 증명해야 한다.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* 2026-08-24 10:27 *)

namespace VC.Verif_append1

open VC.Verif_reverse (Heap Node listrep)

/-- A segment owns its nodes, and its final pointer may alias one of them. -/
-- 구간은 그 안의 노드들을 소유한다. 마지막 포인터는 이 노드들 가운데 하나를 가리킬 수 있다.
def lseg {α : Type} : List α → Nat → Nat → Heap α → Prop
  | [], x, z, h => x = z ∧ h = []
  | _ :: _, _, _, [] => False
  | a :: as, x, z, n :: ns =>
    x ≠ 0 ∧ n.address = x ∧ n.value = a ∧ x ∉ ns.map Node.address ∧ lseg as n.next z ns

def disjoint (left right : Heap α) : Prop :=
  ∀ x ∈ left.map Node.address, x ∉ right.map Node.address

theorem singleton_lseg (a : α) (x y : Nat) (hx : x ≠ 0) :
    lseg [a] x y [⟨x, a, y⟩] := by simp [lseg, hx]

theorem lseg_listrep_equiv (xs : List α) (x : Nat) (h : Heap α) :
    lseg xs x 0 h ↔ listrep xs x h := by
  induction xs generalizing x h with
  | nil => rfl
  | cons v vs ih =>
    cases h with
    | nil => rfl
    | cons n ns => simp only [lseg, listrep, ih]

theorem lseg_lseg (xs ys : List α) (x y z : Nat) (left right : Heap α)
    (separate : disjoint left right) (ha : lseg xs x y left) (hb : lseg ys y z right) :
    lseg (xs ++ ys) x z (left ++ right) := by
  induction xs generalizing x left with
  | nil =>
    rcases ha with ⟨rfl, rfl⟩
    exact hb
  | cons a xs ih =>
    cases left with
    | nil => exact False.elim ha
    | cons n ns =>
      rcases ha with ⟨hx, address, value, fresh, rest⟩
      have rightFresh : x ∉ right.map Node.address :=
        separate x (by simp [address])
      have tailSeparate : disjoint ns right :=
        fun v hv => separate v (List.mem_cons_of_mem _ hv)
      exact ⟨hx, address, value, by simpa using And.intro fresh rightFresh,
        ih n.next ns tailSeparate rest⟩

theorem lseg_list (xs ys : List α) (x y : Nat) (left right : Heap α)
    (hd : disjoint left right) (ha : lseg xs x y left) (hb : listrep ys y right) :
    listrep (xs ++ ys) x (left ++ right) :=
  (lseg_listrep_equiv _ _ _).mp
    (lseg_lseg xs ys x y 0 left right hd ha ((lseg_listrep_equiv _ _ _).mpr hb))

def nt_lseg (xs : List α) (x y : Nat) (h : Heap α) : Prop :=
  lseg xs x y h ∧ y ∉ h.map Node.address

end VC.Verif_append1

namespace VC.Verif_append1

open VC.Verif_reverse (Heap Node listrep)

/-- Update the next pointer of the last node in a nonempty traversal. -/
-- 비어 있지 않은 순회 경로에서 마지막 노드의 next 포인터를 갱신한다.
def linkLast (y : Nat) : Heap α → Heap α
  | [] => []
  | [n] => [{ n with next := y }]
  | n :: m :: ns => n :: linkLast y (m :: ns)

theorem linkLast_addresses (y : Nat) (h : Heap α) :
    (linkLast y h).map Node.address = h.map Node.address := by
  induction h with
  | nil => rfl
  | cons n ns ih =>
    cases ns with
    | nil => rfl
    | cons m ms => exact congrArg (n.address :: ·) ih

theorem linkLast_segment (a : α) (xs : List α) (x y : Nat) (h : Heap α)
    (rep : listrep (a :: xs) x h) : lseg (a :: xs) x y (linkLast y h) := by
  induction xs generalizing a x h with
  | nil =>
    cases h with
    | nil => exact False.elim rep
    | cons n ns =>
      rcases rep with ⟨hn, ha, hv, _, _, rfl⟩
      exact ⟨hn, ha, hv, by simp, rfl, rfl⟩
  | cons b bs ih =>
    cases h with
    | nil => exact False.elim rep
    | cons n ns =>
      rcases rep with ⟨hn, ha, hv, hf, ht⟩
      cases ns with
      | nil => exact False.elim ht
      | cons m ms =>
        exact ⟨hn, ha, hv, by simpa only [linkLast_addresses] using hf, ih b n.next (m :: ms) ht⟩

def append (x y : Nat) (left right : Heap α) : Nat × Heap α :=
  if x = 0 then (y, right) else (x, linkLast y left ++ right)

theorem append_spec (xs ys : List α) (x y : Nat) (left right : Heap α)
    (hl : listrep xs x left) (hr : listrep ys y right) (hd : disjoint left right) :
    let result := append x y left right
    listrep (xs ++ ys) result.1 result.2 := by
  cases xs with
  | nil =>
    rcases hl with ⟨rfl, rfl⟩
    simpa [append] using hr
  | cons a xs =>
    have hn : x ≠ 0 := by
      cases left with
      | nil => exact False.elim hl
      | cons n ns => exact hl.1
    have hs : disjoint (linkLast y left) right := by
      simpa only [disjoint, linkLast_addresses] using hd
    simpa [append, hn] using
      lseg_list (a :: xs) ys x y (linkLast y left) right hs (linkLast_segment a xs x y left hl) hr

end VC.Verif_append1

namespace VC.Verif_append1

open VC.Verif_reverse (Heap Node listrep)

theorem lseg_maybe_loop (a b : α) (x y : Nat) (hx : x ≠ 0) (hy : y ≠ 0) (hne : x ≠ y) :
    lseg [a,b] x y [⟨x,a,y⟩, ⟨y,b,y⟩] := by simp [lseg, hx, hy, hne]

theorem loopy_lseg_not_bad (a b c : α) (x y : Nat) (rest : Heap α)
    (tailRep : listrep [c] y rest) :
    ¬ disjoint [⟨x,a,y⟩, ⟨y,b,y⟩] rest := by
  intro hd
  cases rest with
  | nil => exact False.elim tailRep
  | cons n ns =>
    exact hd y (by simp) (by simp [tailRep.2.1])

/-- 세그먼트에서 중간 주소를 찾아 두 개의 독립적인 힙으로 나눈다. -/
theorem lseg_lseg_inv (s1 s2 : List α) (x z : Nat) (h : Heap α)
    (rep : lseg (s1 ++ s2) x z h) :
    ∃ y h1 h2, h = h1 ++ h2 ∧ disjoint h1 h2 ∧ lseg s1 x y h1 ∧ lseg s2 y z h2 := by sorry

theorem loopy_lseg_no_connection (s1 s2 : List α) (x z : Nat) (h1 h2 : Heap α)
    (nonempty1 : s1 ≠ []) (nonempty2 : s2 ≠ [])
    (loop : lseg s1 x x h1) (next : lseg s2 x z h2) : ¬ disjoint h1 h2 := by sorry

theorem singleton_nt_lseg (a : α) (x y : Nat) (hx : x ≠ 0) (contents : List α)
    (tailHeap : Heap α) (tailRep : listrep contents y tailHeap)
    (separated : disjoint [⟨x,a,y⟩] tailHeap) :
    nt_lseg [a] x y [⟨x,a,y⟩] ∧ listrep contents y tailHeap := by sorry

theorem singleton_nt_lseg' (a b : α) (x y z : Nat) (hx : x ≠ 0) (hy : y ≠ 0)
    (separated : disjoint [⟨x,a,y⟩] [⟨y,b,z⟩]) : nt_lseg [a] x y [⟨x,a,y⟩] := by sorry

theorem nt_lseg_nt_lseg (s1 s2 : List α) (a : α) (x y z u : Nat) (h1 h2 : Heap α)
    (hs1 : nt_lseg s1 x y h1) (hs2 : nt_lseg s2 y z h2)
    (separated : disjoint h1 h2) (hz : z ≠ 0)
    (lastCell : disjoint (h1 ++ h2) [⟨z,a,u⟩]) :
    nt_lseg (s1 ++ s2) x z (h1 ++ h2) := by sorry

theorem nt_lseg_list (s1 s2 : List α) (x y : Nat) (h1 h2 : Heap α)
    (hs1 : nt_lseg s1 x y h1) (hs2 : listrep s2 y h2) (separated : disjoint h1 h2) :
    listrep (s1 ++ s2) x (h1 ++ h2) := by sorry

end VC.Verif_append1

namespace VC.Verif_append1

open VC.Verif_reverse (Heap Node listrep validPointer)

theorem listrep_local_facts (contents : List α) (p : Nat) (h : Heap α) (hr : listrep contents p h) :
    p = 0 ↔ contents = [] := by sorry

theorem listrep_valid_pointer (contents : List α) (p : Nat) (h : Heap α) (hr : listrep contents p h) :
    validPointer p h := by sorry

theorem listrep_null (contents : List α) (h : Heap α) :
    listrep contents 0 h ↔ contents = [] ∧ h = [] := by sorry

theorem listrep_nonnull (contents : List α) (p : Nat) (h : Heap α) (hp : p ≠ 0) :
    listrep contents p h ↔ ∃ a tail next rest,
      contents = a :: tail ∧ h = ⟨p,a,next⟩ :: rest ∧
      p ∉ rest.map Node.address ∧ listrep tail next rest := by sorry

theorem lseg2listrep (xs : List α) (x : Nat) (h : Heap α) :
    lseg xs x 0 h → listrep xs x h := by sorry

theorem listrep2lseg (xs : List α) (x : Nat) (h : Heap α) :
    listrep xs x h → lseg xs x 0 h := by sorry

/-- 루프 불변식을 nt_lseg로 구성하는 두 번째 증명 연습. -/
theorem body_append_alter1 (xs ys : List α) (x y : Nat) (left right : Heap α)
    (hl : listrep xs x left) (hr : listrep ys y right) (hd : disjoint left right) :
    let result := append x y left right
    listrep (xs ++ ys) result.1 result.2 := by sorry

end VC.Verif_append1
