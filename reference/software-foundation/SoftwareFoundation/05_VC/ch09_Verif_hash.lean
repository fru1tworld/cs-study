import SoftwareFoundation.«05_VC».ch13_Spec_stdlib
import SoftwareFoundation.«05_VC».ch08_Hashfun
import SoftwareFoundation.«05_VC».ch07_Verif_strlib
import SoftwareFoundation.«05_VC».ch05_Verif_append1

-- https://softwarefoundations.cis.upenn.edu/vc-current/Verif_hash.html

-- (** * Verif_hash: Correctness proof of hash.c *)
-- * Verif_hash: hash.c의 정확성 증명
-- 
-- (** In this chapter we will prove that the C program, hash.c,
--   correctly implements the functional model in hashfun.v.
--   That proof, composed with the proof in hashfun.v that the
--   functional model behaves correctly as a key-value map with
--   string keys, demonstrates the correct behavior of hash.c. *)
-- 이 장에서는 C 프로그램 hash.c가 hashfun.v의 함수형 모델을 올바르게 구현한다는 것을 증명한다.
-- hashfun.v에서는 이 모델이 문자열을 키로 쓰는 키-값 맵으로서 올바르게 동작한다는 것을 증명했다.
-- 두 증명을 합치면 hash.c의 동작이 올바르다는 결론을 얻는다.
-- 
-- (** **** The usual boilerplate *)
-- **** 공통 초기 설정
-- Require VC.Preface. (* Check for the right version of VST *)
-- VST 버전이 맞는지 확인한다.
-- Require Import VST.floyd.proofauto.
-- Require Import VST.floyd.library.
-- Require Import  VC.hash.
-- #[export] Instance CompSpecs : compspecs. make_compspecs prog. Defined.
-- Definition Vprog : varspecs.  mk_varspecs prog. Defined.
-- Require Import VC.hints.  (* Import special hints for this tutorial. *)
-- 이 교재에서 사용하는 힌트를 가져온다.
-- 
-- (** Now we import some VST libraries that don't come standard with
--   VST.floyd.proofauto. *)
-- 다음으로 VST.floyd.proofauto를 가져올 때 기본으로 포함되지 않는 VST 라이브러리들을 불러온다.
-- 
-- Require Import VST.msl.wand_frame.
-- Require Import VST.msl.iter_sepcon.
-- Require Import VST.floyd.reassoc_seq.
-- Require Import VST.floyd.field_at_wand.
-- 
-- (** Now we import the functional model. *)
-- 이제 함수형 모델을 가져온다.
-- Require Import VC.Hashfun.
-- 
-- (* ################################################################# *)
-- (** * Function specifications *)
-- * 함수 명세
-- (* ----------------------------------------------------------------- *)
-- (** *** Imports from the C string library (see [Verif_strlib]) *)
-- *** C 문자열 라이브러리에서 가져오는 명세([Verif_strlib] 참조)
-- 
-- Definition strcmp_spec :=
--  DECLARE _strcmp
--   WITH str1 : val, s1 : list byte, str2 : val, s2 : list byte
--   PRE [ tptr tschar, tptr tschar ]
--     PROP ()
--     PARAMS (str1; str2)
--     SEP (cstring Ews s1 str1; cstring Ews s2 str2)
--   POST [ tint ]
--    EX i : int,
--     PROP (if Int.eq_dec i Int.zero then s1 = s2 else s1 <> s2)
--     RETURN (Vint i)
--     SEP (cstring Ews s1 str1; cstring Ews s2 str2).
-- 
-- Definition strcpy_spec :=
--  DECLARE _strcpy
--   WITH dest : val, n : Z, src : val, s : list byte
--   PRE [ tptr tschar, tptr tschar ]
--     PROP (Zlength s < n)
--     PARAMS (dest; src)
--     SEP (data_at_ Ews (tarray tschar n) dest; cstring Ews s src)
--   POST [ tptr tschar ]
--     PROP ()
--     RETURN (dest)
--     SEP (cstringn Ews s n dest; cstring Ews s src).
-- 
-- Definition strlen_spec :=
--  DECLARE _strlen
--   WITH s : list byte, str: val
--   PRE [ tptr tschar ]
--     PROP ( )
--     PARAMS (str)
--     SEP (cstring Ews s str)
--   POST [ size_t ]
--     PROP ()
--     RETURN (Vptrofs (Ptrofs.repr (Zlength s)))
--     SEP (cstring Ews s str).
-- 
-- (* ----------------------------------------------------------------- *)
-- (** ***  String functions:  copy, hash *)
-- *** 문자열 함수: 복사와 해시
-- 
-- Definition copy_string_spec : ident * funspec :=
--  DECLARE _copy_string
--  WITH s: val, sigma : list byte, gv: globals
--  PRE [ tptr tschar ]
--     PROP ()
--     PARAMS (s) GLOBALS(gv)
--     SEP (cstring Ews sigma s; mem_mgr gv)
--  POST [ tptr tschar ]
--     EX p: val,
--       PROP ( ) RETURN (p)
--       SEP (cstring Ews sigma s;
--            cstring Ews sigma p;
--            malloc_token Ews (tarray tschar (Zlength sigma + 1)) p;
--            mem_mgr gv).
-- 
-- Definition hash_spec : ident * funspec :=
--   DECLARE _hash
--   WITH s: val, contents : list byte
--   PRE [ tptr tschar ]
--           PROP  ()
--           PARAMS (s)
--           SEP   (cstring Ews contents s)
--   POST [ tuint ]
--         PROP ()
-- 	RETURN (Vint (Int.repr (hashfun contents)))
--         SEP (cstring Ews contents s).
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Data structures for hash table *)
-- *** 해시 테이블의 자료구조
-- 
-- (** Some abbreviations for C struct types that we use frequently *)
-- 자주 쓰는 C 구조체 타입의 약칭을 몇 가지 정의한다.
-- Definition tcell := Tstruct _cell noattr.
-- Definition thashtable := Tstruct _hashtable noattr.
-- 
-- (** A [list_cell] has four parts:
-- [list_cell]은 네 부분으로 이루어진다.
--  - a linked list _cons_ cell with a key-pointer [kp], integer [count], and
--    pointer to the [next] element of the linked list;
-- - 연결 리스트의 _cons_ 셀은 키를 가리키는 포인터 [kp], 정수 [count], 다음 원소를 가리키는 포인터
-- [next]를 담는다.
--  - the key-pointer points to a string (null-terminated array of char)
--    containing the key;
-- - 키 포인터는 키를 담은 문자열, 즉 널 문자로 끝나는 char 배열을 가리킨다.
--  - the cons cell was obtained by [malloc], and must be freeable by [free],
--    and so there's a [malloc_token] giving that capability;
-- - cons 셀은 [malloc]으로 할당했으므로 [free]로 해제할 수 있어야 한다. [malloc_token]은 그 셀을
-- 해제할 권한을 나타낸다.
--  - the key-string also has a [malloc-token] so that it can be freed *)
-- - 키 문자열에도 해제 권한을 나타내는 [malloc-token]이 있다.
-- 
-- Definition list_cell (key: list byte) (count: Z) (next: val) (p: val): mpred :=
--  EX kp: val, cstring Ews key kp
--              * malloc_token Ews (tarray tschar (Zlength key + 1)) kp
--              * data_at Ews tcell (kp,(Vint (Int.repr count), next)) p
--              * malloc_token Ews tcell p.
-- 
-- Definition list_cell_local_facts:
--   forall key count next p, list_cell key count next p |-- !! isptr p.
-- Proof. intros. unfold list_cell. Intros kp. entailer!. Qed.
-- #[export] Hint Resolve list_cell_local_facts: saturate_local.
-- 
-- Definition list_cell_valid_pointer:
--   forall key count next p, list_cell key count next p |-- valid_pointer p.
-- Proof. intros. unfold list_cell. Intros kp. entailer!. Qed.
-- #[export] Hint Resolve list_cell_valid_pointer: valid_pointer.
-- 
-- (** **** Exercise: 1 star, standard (listcell_fold) *)
-- **** 연습문제: 별 1개, 표준 (listcell_fold)
-- Lemma listcell_fold: forall key kp count p' p,
--     cstring Ews key kp
--     * malloc_token Ews (tarray tschar (Zlength key + 1)) kp
--     * data_at Ews tcell (kp, (Vint (Int.repr count), p')) p
--     * malloc_token Ews tcell p
--          |-- list_cell key count p' p.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- Fixpoint listrep (sigma: list (list byte * Z)) (x: val) : mpred :=
--  match sigma with
--  | (s,c)::hs => EX y: val, list_cell s c y x * listrep hs y
--  | nil =>
--     !! (x = nullval) && emp
--  end.
-- 
-- (** **** Exercise: 2 stars, standard (listrep_hints) *)
-- **** 연습문제: 별 2개, 표준 (listrep_hints)
-- Lemma listrep_local_prop: forall sigma p, listrep sigma p |--
--         !! (is_pointer_or_null p  /\ (p=nullval <-> sigma=nil)).
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- #[export] Hint Resolve listrep_local_prop : saturate_local.
-- 
-- Lemma listrep_valid_pointer:
--   forall sigma p,
--    listrep sigma p |-- valid_pointer p.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- #[export] Hint Resolve listrep_valid_pointer : valid_pointer.
-- (** [] *)
-- 
-- Lemma listrep_fold: forall key count p' p al,
--   list_cell key count p' p * listrep al p' |-- listrep ((key,count)::al) p.
-- Proof. intros. simpl. Exists p'. cancel. Qed.
-- 
-- (** A [listbox] is a pointer to a pointer to a cons cell. *)
-- [listbox]는 cons 셀을 가리키는 포인터의 주소다.
-- Definition listboxrep al r :=
--  EX p:val, data_at Ews (tptr tcell) p r * listrep al p.
-- 
-- Definition uncurry {A B C} (f: A -> B -> C) (xy: A*B) : C :=
--   f (fst xy) (snd xy).
-- 
-- Definition hashtable_rep (contents: hashtable_contents) (p: val) : mpred :=
--   EX bl: list (list (list byte * Z) * val),
--     !! (contents = map fst bl) &&
--     malloc_token Ews thashtable p *
--     data_at Ews thashtable (map snd bl) p
--     * iter_sepcon (uncurry listrep) bl.
-- 
-- (** **** Exercise: 2 stars, standard (hashtable_rep_hints) *)
-- **** 연습문제: 별 2개, 표준 (hashtable_rep_hints)
-- Lemma hashtable_rep_local_facts: forall contents p,
--  hashtable_rep contents p |-- !! (isptr p /\ Zlength contents = N).
-- (* FILL IN HERE *) Admitted.
-- #[export] Hint Resolve hashtable_rep_local_facts : saturate_local.
-- 
-- Lemma hashtable_rep_valid_pointer: forall contents p,
--  hashtable_rep contents p |-- valid_pointer p.
-- (* FILL IN HERE *) Admitted.
-- #[export] Hint Resolve hashtable_rep_valid_pointer : valid_pointer.
-- (** [] *)
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Function specifications for hash table *)
-- *** 해시 테이블의 함수 명세
-- 
-- Definition new_table_spec : ident * funspec :=
--  DECLARE _new_table
--  WITH gv: globals
--  PRE [ ]
--    PROP()
--    PARAMS() GLOBALS(gv)
--    SEP(mem_mgr gv)
--  POST [ tptr thashtable ]
--    EX p:val, PROP()
--       RETURN (p)
--       SEP(hashtable_rep empty_table p; mem_mgr gv).
-- 
-- Definition new_cell_spec : ident * funspec :=
--  DECLARE _new_cell
--  WITH s: val, key: list byte, count: Z, next: val, gv: globals
--  PRE [ tptr tschar, tint, tptr tcell ]
--    PROP()
--    PARAMS(s; Vint (Int.repr count); next) GLOBALS(gv)
--    SEP(cstring Ews key s; mem_mgr gv)
--  POST [ tptr tcell ]
--    EX p:val, PROP()
--       RETURN(p)
--       SEP(list_cell key count next p; cstring Ews key s;
--           mem_mgr gv).
-- 
-- Definition get_spec : ident * funspec :=
--  DECLARE _get
--  WITH p: val, contents: hashtable_contents, s: val, sigma : list byte
--  PRE [ tptr (Tstruct _hashtable noattr), tptr tschar ]
--     PROP ()
--     PARAMS (p; s)
--     SEP (hashtable_rep contents p; cstring Ews sigma s)
--  POST [ tuint ]
--     PROP ( )
--     RETURN (Vint (Int.repr (hashtable_get sigma contents)))
--     SEP (hashtable_rep contents p; cstring Ews sigma s).
-- 
-- Definition incr_list_spec : ident * funspec :=
--  DECLARE _incr_list
--  WITH r0: val, al: list (list byte * Z), s: val,
--       sigma : list byte, gv: globals
--  PRE [ tptr (tptr tcell), tptr tschar ]
--     PROP (list_get sigma al < Int.max_unsigned)
--     PARAMS (r0; s) GLOBALS(gv)
--     SEP (listboxrep al r0; cstring Ews sigma s; mem_mgr gv)
--  POST [ tvoid ]
--       PROP ( ) RETURN ()
--       SEP (listboxrep (list_incr sigma al) r0;
--            cstring Ews sigma s; mem_mgr gv).
-- 
-- Definition incr_spec : ident * funspec :=
--  DECLARE _incr
--  WITH p: val, contents: hashtable_contents, s: val,
--       sigma : list byte, gv: globals
--  PRE [ tptr (Tstruct _hashtable noattr), tptr tschar ]
--     PROP (hashtable_get sigma contents < Int.max_unsigned)
--     PARAMS (p; s) GLOBALS(gv)
--     SEP (hashtable_rep contents p; cstring Ews sigma s; mem_mgr gv)
--  POST [ tvoid ]
--       PROP ( ) RETURN ()
--       SEP (hashtable_rep (hashtable_incr sigma  contents) p;
--            cstring Ews sigma s; mem_mgr gv).
-- 
-- (**  Putting all the funspecs together *)
-- 지금까지 작성한 함수 명세를 한데 모은다.
-- 
-- Definition Gprog : funspecs :=
--         ltac:(with_library prog [
--                    strcmp_spec; strcpy_spec; strlen_spec; hash_spec;
--                    new_cell_spec; copy_string_spec; get_spec; incr_spec;
--                    incr_list_spec
--  ]).
-- 
-- (* ################################################################# *)
-- (** * Proofs of the functions [hash], [copy_string], [new_cell] *)
-- * [hash], [copy_string], [new_cell] 함수의 증명
-- 
-- (** Before attempting to prove [body_hash], do [Verif_strlib] at
--     least through [body_strlen]. *)
-- [body_hash]를 증명하기 전에 [Verif_strlib]에서 적어도 [body_strlen]까지는 직접 풀어 보라.
-- 
-- (** **** Exercise: 3 stars, standard (body_hash) *)
-- **** 연습문제: 별 3개, 표준 (body_hash)
-- Lemma body_hash: semax_body Vprog Gprog f_hash hash_spec.
-- Proof.
-- start_function.
-- unfold cstring in *.
-- (**
--   In the PROP part of your loop invariant, you'll want to maintain
--     [0 <= i <= Zlength contents].
--   In the LOCAL part of your loop invariant, try to use something like
-- 루프 불변식의 PROP 절에서는 [0 <= i <= Zlength contents]를 유지하라. LOCAL 절은 다음과 같은 꼴로
-- 작성하는 편이 좋다.
-- 
--     temp _c (Vbyte (Znth i (contents ++ [Byte.zero]))
-- 
--   instead of
-- 다음과 같은 꼴은 피하라.
-- 
--     temp _c (Znth i (map Vbyte (...)))
-- 
--   The reason is that [temp _c (Vint x)] or [temp _c (Vbyte y)] is much
--   easier for Floyd to handle than [temp _c X]
--   where X is a general formula of type [val].
-- Floyd는 [temp _c (Vint x)]나 [temp _c (Vbyte y)]처럼 값의 생성자가 드러난 식을 더 쉽게 처리한다.
-- [temp _c X]에서 X가 [val] 타입의 일반적인 식이면 다루기가 더 어렵다.
-- 
--   Late in the proof of the loop body, the lemma [hashfun_snoc] will
--   be useful. *)
-- 루프 본문의 증명이 거의 끝날 무렵 [hashfun_snoc] 보조정리를 활용할 수 있다.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (body_copy_string) *)
-- **** 연습문제: 별 3개, 표준 (body_copy_string)
-- Lemma body_copy_string: semax_body Vprog Gprog f_copy_string copy_string_spec.
-- Proof.
-- start_function.
-- assert_PROP (Zlength sigma + 1 <= Ptrofs.max_unsigned) by entailer!.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (body_new_cell) *)
-- **** 연습문제: 별 3개, 표준 (body_new_cell)
-- Lemma body_new_cell: semax_body Vprog Gprog f_new_cell new_cell_spec.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Proof of the [new_table] function *)
-- * [new_table] 함수의 증명
-- 
-- (* ================================================================= *)
-- (** ** Auxiliary lemmas about data-structure predicates *)
-- ** 자료구조 술어에 관한 보조정리
-- 
-- (** **** Exercise: 2 stars, standard (iter_sepcon_hints) *)
-- **** 연습문제: 별 2개, 표준 (iter_sepcon_hints)
-- Lemma iter_sepcon_listrep_local_facts:
--  forall bl, iter_sepcon (uncurry listrep) bl
--                     |-- !! Forall is_pointer_or_null (map snd bl).
-- Proof.
-- (* Hint: use [induction] and [sep_apply]. *)
-- 힌트: [induction]과 [sep_apply]를 사용하라.
-- (* FILL IN HERE *) Admitted.
-- 
-- #[export] Hint Resolve iter_sepcon_listrep_local_facts : saturate_local.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (iter_sepcon_split3) *)
-- **** 연습문제: 별 2개, 표준 (iter_sepcon_split3)
-- Lemma iter_sepcon_split3:
--   forall {A}{d: Inhabitant A} (i: Z) (al: list A) (f: A -> mpred),
--    0 <= i < Zlength al   ->
--   (iter_sepcon f al =
--    iter_sepcon f (sublist 0 i al) * f (Znth i al)
--     * iter_sepcon f (sublist (i+1) (Zlength al) al))%logic.
-- Proof.
-- intros.
-- rewrite <- (sublist_same 0 (Zlength al) al) at 1 by auto.
-- (* Hint: [rewrite (sublist_split LO MID HI) by lia], where you choose
--     values for LO MID HI.
--   Also useful:  [rewrite sublist_len_1]    and    [iter_sepcon_app].
--   Finally, you'll have to use the associativity-commutativity of the "*"
--   operator: lemmas [sepcon_emp, sepcon_assoc, sepcon_comm], etc. *)
-- 힌트: LO, MID, HI에 알맞은 값을 정해 [rewrite (sublist_split LO MID HI) by lia]를 실행하라.
-- [rewrite sublist_len_1]과 [iter_sepcon_app]도 유용하다. 마지막에는
-- [sepcon_emp, sepcon_assoc, sepcon_comm] 같은 보조정리를 사용해 * 연산자의 결합법칙과 교환법칙
-- 등을 적용해야 한다.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (body_new_table) *)
-- **** 연습문제: 별 2개, 표준 (body_new_table)
-- Lemma body_new_table_helper:
--  (* This lemma is useful as the very last thing to do in body_new_table *)
-- 이 보조정리는 body_new_table의 마지막 증명 단계에서 유용하다.
--  forall n,
--   emp
--   |-- iter_sepcon (uncurry listrep) (repeat ([], nullval) n).
-- (* FILL IN HERE *) Admitted.
-- 
-- Lemma body_new_table: semax_body Vprog Gprog f_new_table new_table_spec.
-- Proof.
-- (** The loop invariant in this function describes a partially
--   initialized array. The best way to do that is with something like,
-- 이 함수의 루프 불변식은 일부만 초기화된 배열을 나타낸다. 다음과 같은 형태로 표현하면 편리하다.
-- 
--   data_at Ews thashtable
--       (Zrepeat nullval i ++ Zrepeat Vundef (N-i))   p.
-- 
--   Then at some point you'll have to prove something about,
-- 증명을 진행하다 보면 다음 단언이 나오는 부분을 다뤄야 한다.
-- 
--    data_at Ews thashtable
--       (Zrepeat nullval (i + 1) ++ repeat Vundef (N - (i + 1)))   p
-- 
--   In particular, you'll have to split up
-- 특히 다음 식을 두 부분으로 나누어야 한다.
-- 
--    Zrepeat nullval (i + 1)
-- 
--    into
-- 나눈 결과는 다음과 같다.
-- 
--    Zrepeat nullval i ++ Zrepeat nullval 1.
-- 
--   The best way to do that is [rewrite <- Zrepeat_app]. *)
-- [rewrite <- Zrepeat_app]를 사용하면 한 번에 바꿀 수 있다.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Proof of the [get] function *)
-- * [get] 함수의 증명
-- 
-- (** **** Exercise: 2 stars, standard (listrep_traverse) *)
-- **** 연습문제: 별 2개, 표준 (listrep_traverse)
-- 
-- (** Consider this loop in the [get] function:
-- [get] 함수에 있는 다음 루프를 보자.
-- 
--   while (p) {
--     if (strcmp(p->key, s)==0)
--       return p->count;
--     p=p->next;
--   }
-- 
--    We will reason about linked-list traversal in separation logic
--    using "Magic Wand as Frame"
-- ‘매직 완드를 프레임으로 사용하는 방법’을 적용해 연결 리스트 순회를 분리 논리에서 분석한다.
--    https://www.cs.princeton.edu/~appel/papers/wand-frame.pdf
-- 
--   When the loop is partway down the linked list, we can view the
--   original list up to the current position as a "linked-list data
--   structure with a hole"; and the current position points to a
--   linked-list data structure that fills the hole.  The
--   "data-structure-with-a-hole" we reason about with separating
--   implication, called "magic wand": (hole -* data-structure) which says,
--   if you can conjoin this data-structure-with-a-hole with
--   something-to-fill-the-hole, then you get the original data structure:
-- 순회 도중에는 원래 리스트의 시작부터 현재 위치 직전까지를 ‘빈자리가 하나 있는 연결 리스트’로 볼
-- 수 있다. 현재 포인터가 가리키는 나머지 리스트가 바로 그 자리를 채운다. 빈자리가 있는 구조는 매직
-- 완드, 즉 분리 함의를 사용해 (빈자리를 채울 구조 -* 전체 자료구조)로 표현한다. 빈자리를 채울
-- 구조를 분리 논리곱으로 결합하면 원래 자료구조를 얻는다는 뜻이다.
-- 
--      hole * (hole -* data-structure) |-- data-structure
-- 
--  Before the loop, we have a precondition such as,
-- 루프에 들어가기 전의 사전조건은 다음과 같은 꼴이다.
-- 
--    (listrep b0 p0; other_stuff)
-- 
--  After a few loop iterations, we have a situation like,
-- 루프를 몇 번 돌고 나면 다음과 같은 상태가 된다.
-- 
--    (listrep b p; (listrep b p -* listrep b0 p0); other_stuff)
-- 
--  If the loop reaches [p==NULL], then we have,
-- 루프를 돌다가 [p==NULL]에 도달하면 다음 상태가 된다.
-- 
--    (listrep nil nullval; (listrep nil nullval -* listrep b0 p0); other_stuff)
-- 
--  The [listrep_traverse_*] lemmas in this exercise illustrate how
--  to start a traversal, how to perform one iteration of the traversal,
--  and how to finish a traversal. *)
-- 이 연습문제의 [listrep_traverse_*] 보조정리들은 순회를 시작하는 방법, 한 단계를 진행하는 방법,
-- 순회를 마치는 방법을 차례로 보여 준다.
-- 
-- Lemma listrep_traverse_start:
--   forall p al,
--     emp |-- listrep al p -* listrep al p.
-- (* FILL IN HERE *) Admitted.
-- 
-- Lemma listrep_traverse_step:
--   forall al key count p' p,
--   list_cell key count p' p |--
--      listrep al p' -* listrep ((key, count) :: al) p.
-- (* FILL IN HERE *) Admitted.
-- 
-- Lemma listrep_traverse_step_example:
--  forall kp key count al q p b0 p0,
--     cstring Ews key kp *
--     (listrep ((key, count) :: al) p -* listrep b0 p0) *
--     malloc_token Ews (tarray tschar (Zlength key + 1)) kp *
--     data_at Ews tcell (kp, (Vint (Int.repr count), q)) p *
--     malloc_token Ews tcell p *
--     listrep al q
--   |-- listrep b0 p0.
-- Proof.
-- intros.
-- (** Hint: use [sep_apply] with the lemmas [listcell_fold],
--   [listrep_traverse_step], [wand_frame_ver], [modus_ponens_wand]. *)
-- 힌트: [listcell_fold], [listrep_traverse_step], [wand_frame_ver], [modus_ponens_wand] 보조정리를
-- [sep_apply]로 적용하라.
-- (* FILL IN HERE *) Admitted.
-- 
-- Lemma listrep_traverse_finish:
--  forall al p,
--    listrep nil nullval  *  (listrep nil nullval -* listrep al p)
--   |-- listrep al p.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (body_get) *)
-- **** 연습문제: 별 3개, 표준 (body_get)
-- 
-- (** Use the [listrep_traverse_*] lemmas as appropriate. *)
-- 필요한 곳에서 [listrep_traverse_*] 보조정리를 사용하라.
-- Lemma body_get: semax_body Vprog Gprog f_get get_spec.
-- Proof.
-- start_function.
-- rename p into table.
-- pose proof (hashfun_inrange sigma).
-- 
-- unfold abbreviate in MORE_COMMANDS; subst MORE_COMMANDS.
-- 
-- (** This next command would not be part of an ordinary Verifiable C
--    proof, it is here only to guide you through the bigger proof. *)
-- 다음 명령은 일반적인 Verifiable C 증명에는 들어가지 않는다. 여기서는 긴 증명을 단계별로 따라갈
-- 수 있게 넣었다.
-- apply seq_assoc1; assert_after 1
--  (EX cts:list (list (list byte * Z) * val),
--   PROP (contents = map fst cts )
--   LOCAL (temp _h (Vint (Int.repr (hashfun sigma)));
--          temp _table table;  temp _s s)
--   SEP (cstring Ews sigma s; malloc_token Ews thashtable table;
--        data_at Ews thashtable (map snd cts) table;
--        iter_sepcon (uncurry listrep) cts))%assert.
-- {
--  (* FILL IN HERE *) admit.
-- }
-- Intros cts; subst contents.
-- forward.
-- deadvars!.
-- 
-- autorewrite with norm.
-- (** The previous line's [autorewrite] works only because
--   of hypothesis H. If you  [clear H; autorewrite with norm] you'll see
--   that the [Int.modu] is not eliminated. *)
-- 앞줄의 [autorewrite]가 작동하는 것은 가정 H가 있기 때문이다. [clear H; autorewrite with norm]을
-- 실행해 보면 [Int.modu]가 사라지지 않는다.
-- 
-- rewrite <- N_eq.
-- (** The purpose of this rewrite is to preserve a little
--   bit of abstraction in the proofs.   Because N_eq is in the rep_lia
--   Hint database, the [rep_lia] tactic "knows" that N=109. *)
-- 이렇게 다시 쓰면 증명에서 N의 구체적인 값을 매번 드러내지 않아도 된다. N_eq가 rep_lia 힌트
-- 데이터베이스에 있으므로 [rep_lia] 전술은 N=109라는 사실을 사용할 수 있다.
-- 
-- assert (0 <= hashfun sigma mod N < N).
--   (** It is useful to put facts like this above the line, to support
--       [rep_lia] in reasoning about conversions between Z and Int. *)
-- 이런 사실을 구분선 위의 가정에 추가하면 [rep_lia]가 Z와 Int 사이의 변환을 추론하는 데 도움이
-- 된다.
--   (* FILL IN HERE *) admit.
-- assert_PROP (Zlength cts = N) as H1.
--   (** Put equations like this above the line, to support [list_solve],
--       [rep_lia],  and other tactics such as [entailer!] that call them. *)
-- 이런 등식은 구분선 위의 가정에 두어라. [list_solve], [rep_lia], 그리고 이를 호출하는 [entailer!]
-- 같은 전술이 활용할 수 있다.
-- {
--  (* FILL IN HERE *) admit.
-- }
-- forward.
--    (** Where did this proof goal come from?  [denote_tc_assert] is a
--      "type-checking assertion", that is, "prove that a C expression
--      evaluates without crashing."  In this case, the expression was
--      [table->buckets[b]], and we have to prove here that [b] is in
--      bounds of the array, and that the b'th element of the array is,
--      in fact, initialized.
-- 이 목표는 왜 생겼을까? [denote_tc_assert]는 ‘타입 검사 단언’으로, C 식을 평가해도 실행 오류가
-- 발생하지 않는다는 것을 증명하라는 뜻이다. 여기서 평가하는 식은 [table->buckets[b]]다. [b]가 배열
-- 범위 안에 있고 배열의 b번째 원소가 초기화되어 있어야 한다.
-- 
--       The hypothesis H1 that you proved above is generally useful, and
--       particularly in this proof right here. *)
-- 위에서 증명한 가정 H1은 여러 상황에서 유용하며, 특히 바로 이 증명에 쓰인다.
--  {  (* FILL IN HERE *) admit.
--  }
-- set (h := hashfun sigma mod N) in *.
-- 
-- (** This next line would not be part of an ordinary Verifiable C
--    proof, it is here only to guide you through the bigger proof. *)
-- 다음 한 줄은 일반적인 Verifiable C 증명에는 필요하지 않다. 여기서는 긴 증명을 따라갈 수 있게
-- 넣었다.
-- eapply semax_pre; [ instantiate (1:=
--   PROP ( )   LOCAL (temp _p (snd (Znth h cts)); temp _s s)
--   SEP (cstring Ews sigma s; malloc_token Ews thashtable table;
--        data_at Ews thashtable (map snd cts) table;
--        iter_sepcon (uncurry listrep) (sublist 0 h cts);
--         listrep (fst (Znth h cts)) (snd (Znth h cts));
--        iter_sepcon (uncurry listrep) (sublist (h + 1) (Zlength cts) cts))) | ].
-- { (* FILL IN HERE *) admit.
-- }
-- 
-- destruct (Znth h cts) as [b0 p0] eqn:Hbp0.
-- simpl.
-- (** We have reached the while-loop that will walk down the linked list.
--     The pointer [p0] is the pointer to the beginning of a list that
--     represents the sequence [b0].  As the loop progresses, the loop
--     variable [p] will move down the links, pointing to smaller sequences [b].
-- 이제 연결 리스트를 따라가는 while 루프에 도달했다. 포인터 [p0]는 수열 [b0]를 나타내는 리스트의
-- 시작을 가리킨다. 루프가 진행되면 변수 [p]가 링크를 따라 이동하면서 점점 짧아지는 나머지 수열 [b]를
-- 가리킨다.
-- 
--     We represent the list segment from [p0] to [p] by a magic-wand
--     formula:  [listrep b p -* listrep b0 p0].  This means a heaplet
--     (portion of memory) that, if you join it with a heaplet representing
--     [listrep b p], would represent the entire [listrep b0 p0]. *)
-- [p0]에서 [p]까지의 리스트 구간을 매직 완드 식 [listrep b p -* listrep b0 p0]로 나타낸다. 이 힙
-- 조각에 [listrep b p]를 나타내는 힙 조각을 결합하면 전체 리스트 [listrep b0 p0]를 얻는다는
-- 뜻이다.
-- 
-- (** Several of our SEP conjuncts will not be needed until after the
--     loop is done.  We can hide them away in a single SEP-conjunct
--     [FRZL FR1] by doing this command: *)
-- SEP 절의 몇몇 항은 루프가 끝나야 다시 필요하다. 다음 명령을 실행하면 이 항들을 [FRZL FR1]이라는
-- 하나의 SEP 항 안에 잠시 숨겨 둘 수 있다.
-- freeze FR1 := (malloc_token _ _ table) (data_at _ _ _ table)
--        (iter_sepcon _ _) (iter_sepcon _ _).
-- (** The [freeze] tactic "frames out" several conjuncts for a while,
--   until later we [thaw FR1]. *)
-- [freeze] 전술은 여러 항을 잠시 프레임으로 떼어 둔다. 나중에 [thaw FR1]을 실행하면 다시 꺼낼 수
-- 있다.
-- 
-- forward_while
--  (EX b: list (list byte * Z), EX p: val,
--     PROP( (* FILL IN HERE the explanation of how [b] relates to [b0].
--           In particular, as you walk down the list past keys that
--           don't match sigma, the result you would obtain by
--           [list_get sigma] doesn't change. *)
-- 특히 리스트를 따라가며 sigma와 일치하지 않는 키를 지나쳐도 [list_get sigma]가 반환할 결과는
-- 달라지지 않는다.
-- 
--         )
--     LOCAL (temp _p p; temp _s s)
--     SEP (FRZL FR1; cstring Ews sigma s
--            (* FILL IN THE REST OF THE LOOP INVARIANT HERE!
--              One of the conjuncts should be a magic-wand expression
--              describing a data structure with a hole;  the other conjuct
--              describes what goes in the hole. *)
-- 여기에 루프 불변식의 나머지를 채워라. 한 항은 빈자리가 있는 자료구조를 나타내는 매직 완드
-- 식이어야 하고, 다른 항은 그 빈자리를 채우는 구조를 나타내야 한다.
-- 
--         )).
-- * (* Precondition implies loop invariant *)
-- 사전조건에서 루프 불변식이 따라온다.
-- (* FILL IN HERE *) admit.
-- * (* Loop test expression does not crash *)
-- 루프 조건식을 실행 오류 없이 평가할 수 있다.
-- (* FILL IN HERE *) admit.
-- * (* Loop body preserves loop invariant *)
-- 루프 본문이 불변식을 보존한다.
--  (** As usual in a linked-list traversal, we want to dereference
--   [p->key] but we don't have a [data_at] conjunct for [p], we have
--   only [listrep b p].  So we have to unfold the listrep; but this
--   is useful only if we know that [p<>nil].  Therefore, case analysis: *)
-- 연결 리스트 순회에서 흔히 그렇듯이 [p->key]를 역참조하려는데 [p]에 대한 [data_at] 항이 없고
-- [listrep b p]만 있다. listrep를 펼쳐야 하는데, [p<>nil]임을 아는 경우에만 도움이 된다. 따라서
-- 다음과 같이 경우를 나눈다.
-- destruct b as [ | [key count] al].
--  (** This case, where b=nil, is impossible, because (if you have the
--        right loop invariant) certain information in the SEP clause of
--        the precondition is inconsistent with [HRE: isptr p] above the
--        line.  To make use of propositional information in the SEP
--        clause, use assert_PROP: *)
-- b=nil인 경우는 불가능하다. 루프 불변식을 올바르게 작성했다면 사전조건의 SEP 절에 있는 정보가
-- 구분선 위의 [HRE: isptr p]와 모순되기 때문이다. SEP 절이 담고 있는 명제 정보를 꺼내려면
-- assert_PROP를 사용하라.
--  {
--    assert_PROP False. {
--    (* FILL IN HERE *) admit.
--    }
--    contradiction.
--  }
-- idtac.
-- (** The structure of the rest of this * bullet goes like this:
-- 현재 *로 표시된 증명 가지의 나머지 구조는 다음과 같다.
-- 
--  - Massage the precondition and get through the forward_call to
--     function [strcmp].
-- - 사전조건을 정리하고 [strcmp] 함수 호출에 forward_call을 적용하라.
--  - Do  [forward_if (vret<>Int.zero)].  The argument you pass to forward_if
--     can be a Prop, it does not need to be a full PROP/LOCAL/SEP, because:
-- - [forward_if (vret<>Int.zero)]를 실행하라. 여기서 forward_if에 넘기는 인수는 Prop이면 충분하다.
-- PROP/LOCAL/SEP 전체를 줄 필요가 없는 이유는 다음과 같다.
--    - One branch of the if never reaches the join point, it returns; and
-- - if 문의 한 분기에서는 값을 반환하므로 두 분기가 합류하는 지점에 도달하지 않는다.
--    - The other branch of the if does not modify any local variables or
--         memory, so the LOCAL and SEP parts of the assertion will be
--         unchanged.
--  -
-- - 다른 분기에서는 지역 변수도 메모리도 수정하지 않으므로 단언의 LOCAL과 SEP 부분은 그대로
-- 유지된다.
--    - Sub-bullet: then-clause.
--        At some point in this proof, you'll need to [thaw FR1].
--        You'll need to use [iter_sepcon_split3].
--        Near the end of the then-clause, you'll have a goal similar
--        (perhaps not identical) to [listrep_traverse_step_example].
-- - 하위 목표인 then 절: 증명 도중 [thaw FR1]과 [iter_sepcon_split3]를 사용해야 한다. then 절의 끝
-- 무렵에는 [listrep_traverse_step_example]과 비슷한 목표가 나타난다. 형태까지 완전히 같지는 않을
-- 수 있다.
--    - Sub-bullet: else-clause.  Fairly short and straightforward proof.
-- - 하위 목표인 else 절: 비교적 짧고 직접적인 증명이다.
--    - Sub-bullet: after the if; another proof goal similar
--      to [listrep_traverse_step_example]. *)
-- - if 문 뒤의 하위 목표: 여기서도 [listrep_traverse_step_example]과 비슷한 목표가 생긴다.
-- (* FILL IN HERE *) admit.
-- * (* After the loop *)
-- 루프가 끝난 뒤
--   (** Here, you still have a data structure with a hole, represented by
--       (A -* B), and the thing-in-the-hole, represented by A.  This
--       is similar to [listrep_traverse_finish]. *)
-- 여기에도 (A -* B)로 나타낸 빈자리가 있는 자료구조와 A로 나타낸 그 자리를 채울 구조가 남아 있다.
-- [listrep_traverse_finish]와 비슷한 상황이다.
--   (* FILL IN HERE *) admit.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Proof of the [incr_list] function *)
-- * [incr_list] 함수의 증명
-- 
-- (** Above, in the proof of the [get] function, we traverse a linked
--    list without modifying it.  The loop invariant looked like,
--     [listrep b p * (listrep b p -* listrep b0 p0)].
-- 앞에서 [get]을 증명할 때는 연결 리스트를 수정하지 않고 순회했다. 루프 불변식은
-- [listrep b p * (listrep b p -* listrep b0 p0)]와 같은 꼴이었다.
-- 
--   But the [incr_list] function modifies a linked list, perhaps
--   inserting a new element at the end.  Furthermore, the C program's
--   loop variable [struct cell **r] is a pointer to a pointer to a list
--   cell.  Our separation-logic description of this is [listboxrep].  *)
-- 반면 [incr_list]는 연결 리스트를 수정하며, 끝에 새 원소를 삽입할 수도 있다. C 프로그램의 루프
-- 변수 [struct cell **r]도 셀을 직접 가리키지 않고 리스트 셀 포인터가 저장된 위치를 가리킨다. 이를
-- 분리 논리에서는 [listboxrep]로 나타낸다.
-- Print listboxrep. (* = fun (al : list (list byte * Z)) (r : val) =>
--      EX p : val, data_at Ews (tptr tcell) p r * listrep al p   *)
-- 
-- (** That is, [r] is a single-word box containing pointer [p],
--    and [p] is a listrep.  Let's examine the loop that we want
--    to verify:
-- 즉, [r]은 포인터 [p]를 담는 한 워드짜리 박스의 주소이며 [p]가 가리키는 리스트는 listrep로
-- 표현한다. 검증하려는 루프를 살펴보자.
-- 
-- void incr_list (struct cell **r0, char *s) {
--   struct cell *p, **r;
--   for(r=r0; ; r=&p->next) {
--     p = *r;
--     if (!p) { *r = new_cell(s,1,NULL); return; }
--     if (strcmp(p->key, s)==0) {p->count++; return;}
-- } }
-- 
--   We will describe variable [r] something like this:
-- 변수 [r]의 상태는 다음과 같이 표현할 수 있다.
-- 
--   PROP() LOCAL(temp _r r) SEP(data_at Ews (tptr tcell) q r).
-- 
--   That is, pointer to a single word containing [q].  But when
--   we do [r = &(p->next)] we will have [r] pointing into the middle
--   of a [struct cell] record, at the [next] field.  To  describe that
--   single field all alone, we use [unfold_data_at] to split
-- 즉, [r]은 [q]를 담는 한 워드짜리 메모리 칸을 가리킨다. 그런데 [r = &(p->next)]를 실행하면 [r]이
-- [struct cell] 구조체 내부의 [next] 필드를 가리킨다. 이 필드 하나를 따로 나타내려면
-- [unfold_data_at]으로 다음 항을 펼친다.
-- 
--   data_at Ews tcell (x,y,q) p
-- 
--   into four separate conjuncts:
-- 그러면 네 항의 분리 논리곱을 얻는다.
-- 
--   field_at Ews tcell [StructField _key] x p *
--   field_at Ews tcell [StructField _count] y p *
--   spacer Ews (nested_field_offset tcell [StructField _count] + sizeof tuint)
--                        (nested_field_offset tcell [StructField _next]) p *
--   field_at Ews tcell [StructField _next] q p
-- 
--   and then we must rewrite the last conjunct into
-- 이어서 마지막 항을 다음과 같이 다시 써야 한다.
-- 
--   data_at Ews (tptr tcell) q (field_address tcell [StructField _next] p)
-- 
--   where the [(field_address _ _ _)] is an "address arithmetic" expression
--   that describes the offset, in bytes, from [p] to [&(p->next)].
-- 여기서 [(field_address _ _ _)]는 [p]에서 [&(p->next)]까지의 바이트 단위 오프셋을 반영한 주소
-- 계산식이다.
-- 
--   The "spacer" accounts for the padding between fields.  This particular
--   one, on a 32-bit-integer, 32-bit pointer configuration, simplifies
--    down to [emp].  But on a 32-bit-integer, 64-bit pointer configuration,
--    the spacer amounts to 4 bytes of Vundef-padding.
-- spacer는 필드 사이의 패딩을 나타낸다. 정수와 포인터가 모두 32비트인 환경에서는 이 위치의
-- spacer가 [emp]로 단순화된다. 정수가 32비트이고 포인터가 64비트인 환경에서는 값이 Vundef인
-- 4바이트 패딩이 된다.
-- 
--   The [listboxrep_traverse] lemma illustrates the situation at
--   the end of the loop body.  Look at the left-hand side of the [|--]
--   entailment.  Variable [r] points to a single word containing [p]
--   (it is perhaps the [_next] field of the previous list cell).
--   Variable [p] points to a split-up list cell, with fields
--   [_key] and [_count].  Where is the [_next] field of [p]?  We choose
--   not to describe it in this heaplet!
-- [listboxrep_traverse]는 루프 본문 끝의 상황을 나타낸다. 함의 [|--]의 왼쪽을 보자. [r]은 [p]를
-- 담는 한 워드짜리 칸을 가리킨다. 이 칸은 바로 앞 셀의 [_next] 필드일 수도 있다. [p]가 가리키는
-- 리스트 셀은 필드별로 나뉘어 [_key]와 [_count]가 보인다. [p]의 [_next] 필드는 어디 있을까? 이 힙
-- 조각에서는 의도적으로 그 필드를 기술하지 않았다.
-- 
--   The right-hand-side of this heaplet says, if you provide a heaplet
--   satisfying [listboxrep] at address [&p->next] representing the
--   sequence [dl], then the combined heaplet satisfies [listboxrep]
--   at address [r] representing the sequence [(key,count)::dl].
--   Furthermore, this is true for _any_ sequence [dl].  That provides
--   the freedom for the program to modify the contents of [p->next],
--   or of any [_next] field later in the sequence. *)
-- 오른쪽은 다음을 뜻한다. 주소 [&p->next]에서 [listboxrep]를 만족하며 수열 [dl]을 나타내는 힙
-- 조각을 주면 두 조각을 합친 힙은 주소 [r]에서 [listboxrep]를 만족하고 수열 [(key,count)::dl]을
-- 나타낸다. 이 명제는 _어떤_ 수열 [dl]에 대해서도 성립한다. 따라서 프로그램은 [p->next]뿐 아니라
-- 그 뒤에 나오는 어느 [_next] 필드의 내용이든 수정할 수 있다.
-- 
-- (** **** Exercise: 3 stars, standard (listboxrep_traverse) *)
-- **** 연습문제: 별 3개, 표준 (listboxrep_traverse)
-- Lemma listboxrep_traverse:
--   forall p kp key count r,
--      cstring Ews key kp *
--      malloc_token Ews (tarray tschar (Zlength key + 1)) kp *
--      field_at Ews tcell [StructField _key] kp p *
--      field_at Ews tcell [StructField _count] (Vint (Int.repr count)) p *
--      spacer Ews (nested_field_offset tcell [StructField _count] + sizeof tuint)
--                        (nested_field_offset tcell [StructField _next]) p *
--      malloc_token Ews tcell p *
--      data_at Ews (tptr tcell) p r
--    |--
--      ALL dl: list (list byte * Z),
--        listboxrep dl (field_address tcell [StructField _next] p)
--        -* listboxrep ((key, count) :: dl) r.
-- Proof.
--   intros.
--   simpl spacer.
--  apply allp_right; intro dl.
--  apply -> wand_sepcon_adjoint.
--    (** Sometime during the proof below, you will have
--        [data_at Ews tcell ... p]
--      that you want to expand into
-- 아래 증명을 진행하다 보면 [data_at Ews tcell ... p]를 다음과 같이 펼쳐야 할 때가 있다.
-- 
--        field_at Ews tcell [StructField _key] ... p
--      * field_at Ews tcell [StructField _count] ... p
--      * field_at Ews tcell [StructField _next] ... p].
-- 
--    You can do this with [unfold_data_at (pattern)] where [pattern] is
--    something like [(data_at _ _ _ p)] indicating which SEP conjunct
--    you want to expand.
-- [unfold_data_at (pattern)]을 사용하면 된다. 여기서 [pattern]에는 [(data_at _ _ _ p)]처럼
-- 펼치려는 SEP 항을 지정하는 패턴을 적는다.
-- 
--    After that, you will want to rewrite by [field_at_data_at] ... *)
-- 그다음 [field_at_data_at]으로 다시 쓴다.
-- 
-- Check (field_at_data_at Ews tcell [StructField _next]). (* =
--   forall v p,
--        field_at Ews tcell [StructField _next] v p =
--        data_at Ews (nested_field_type tcell [StructField _next]) v
--          (field_address tcell [StructField _next] p). *)
-- Eval simpl in (nested_field_type tcell [StructField _next]).
--   (* = tptr (Tstruct _cell noattr) *)
-- 
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (**  In a 32-bit configuration, where the spacer is equivalent to emp,
--     this specialized version of listboxrep_traverse is useful. *)
-- 32비트 환경에서는 spacer가 emp와 동치이므로, 이 환경에 맞게 특수화한 다음 listboxrep_traverse가
-- 유용하다.
-- Lemma listboxrep_traverse32:
--   forall p kp key count r,
--      Archi.ptr64 = false ->
--      cstring Ews key kp *
--      malloc_token Ews (tarray tschar (Zlength key + 1)) kp *
--      field_at Ews tcell [StructField _key] kp p *
--      field_at Ews tcell [StructField _count] (Vint (Int.repr count)) p *
--      malloc_token Ews tcell p *
--      data_at Ews (tptr tcell) p r
--    |--
--      ALL dl: list (list byte * Z),
--        listboxrep dl (field_address tcell [StructField _next] p)
--        -* listboxrep ((key, count) :: dl) r.
-- Proof.
-- intros.
-- inv H;  (* Solve the goal if we are in 64-bit mode *)
-- 64비트 모드라면 이 목표가 해결된다.
-- (* otherwise we are in 32-bit mode *)
-- 그렇지 않으면 32비트 모드다.
-- (eapply derives_trans; [ | apply (listboxrep_traverse p kp key count r)];
--  unfold spacer; simpl; cancel).
-- Qed.
-- 
-- (** **** Exercise: 4 stars, standard (body_incr_list) *)
-- **** 연습문제: 별 4개, 표준 (body_incr_list)
-- Lemma body_incr_list: semax_body Vprog Gprog f_incr_list incr_list_spec.
-- Proof.
-- (** This proof uses "magic wand as frame" to traverse _and update_ a
--    (linked list) data structure.  This pattern is a bit more complex
--    than the wand-as-frame pattern used in body_get, which did not
--    update the data structure.  You will still use
--    "data-structure-with-a-hole" and "what-is-in-the-hole"; but now the
--    "data-structure-with-a-hole" must be able to accept the _future_
--    hole-filler, not the one that is in the hole right now.
-- 이 증명에서는 매직 완드를 프레임으로 삼아 연결 리스트를 순회하면서 _갱신까지_ 한다. 자료구조를
-- 수정하지 않았던 body_get의 증명보다 조금 더 복잡하다. 여전히 ‘빈자리가 있는 자료구조’와 ‘그
-- 자리를 채울 구조’를 사용하지만, 이제 앞의 구조는 현재 그 자리에 있는 값뿐 아니라 _나중에_ 들어올
-- 값도 받아들일 수 있어야 한다.
-- 
--   The key lemmas to use are, [wand_refl_cancel_right],
--    [wand_frame_elim'], and [wand_frame_ver].  When using
--    [wand_frame_ver], you will find [listboxrep_traverse]
--   or [listboxrep_traverse32] to be useful. *)
-- 주로 사용할 보조정리는 [wand_refl_cancel_right], [wand_frame_elim'], [wand_frame_ver]다.
-- [wand_frame_ver]를 사용할 때는 [listboxrep_traverse] 또는 [listboxrep_traverse32]가 유용하다.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * field_compatible *)
-- 
-- (** Let's discuss how to address individual fields of structs, or
--    individual slots of arrays.
-- 구조체의 개별 필드나 배열의 개별 원소를 가리키는 주소를 어떻게 다루는지 살펴보자.
-- 
--   First, [data_at sh (Tstruct _ _)] is equivalent to the
--   conjunction of individual [field_at] predicates for each
--   of the fields.  (Something similar holds for arrays.) *)
-- 첫째, [data_at sh (Tstruct _ _)]는 각 필드의 [field_at] 술어를 분리 논리곱으로 결합한 것과
-- 동치다. 배열에도 이와 비슷한 성질이 있다.
-- Lemma example_split_struct:
--  forall p (x y z: val),
--       data_at Ews tcell (x,(y,z)) p
--    =   (field_at Ews tcell [StructField _key] x p
--      * field_at Ews tcell [StructField _count] y p
--      * spacer Ews (nested_field_offset tcell [StructField _count] + sizeof tuint)
--                        (nested_field_offset tcell [StructField _next]) p
--       * field_at Ews tcell [StructField _next] z p)%logic.
-- Proof.
-- intros.
-- unfold_data_at (data_at _ _ _ p).
-- unfold spacer; simpl; rewrite ?sepcon_emp. (* This line needed in 32-bit mode, harmless in 64-bit mode *)
-- 이 줄은 32비트 모드에서 필요하며 64비트 모드에서도 그대로 실행해도 된다.
-- rewrite !sepcon_assoc.
-- reflexivity.
-- Qed.
-- 
-- (** Second, [field_at sh t gfs z p] is equivalent to
--    [data_at sh (tptr t) z (field_address t gfs p)],
--   that is, [field_address] is a way to describe the offset (in bytes)
--   from the base of a struct to the address of a field of that struct
--   (or similarly to an element of an array). *)
-- 둘째, [field_at sh t gfs z p]는 [data_at sh (tptr t) z (field_address t gfs p)]와 동치다.
-- [field_address]를 사용하면 구조체의 시작 주소에서 개별 필드까지의 바이트 단위 오프셋을 반영한
-- 주소를 표현할 수 있다. 배열 원소의 주소도 마찬가지다.
-- 
-- Lemma example_field_at_data_at:
--  forall p (z: val),
--    field_at Ews tcell [StructField _next] z p =
--    data_at Ews (tptr tcell) z
--     (field_address tcell [StructField _next] p).
-- Proof.
-- intros.
--  rewrite field_at_data_at.
--  reflexivity.
-- Qed.
-- 
-- (** The [_next] field of [struct cell] is the  third field, after two integer
--   fields.  If there is no padding between those fields (which is the case here),
--   then the distance from the base of the struct to the base of the [_next]
--   field should be [2*sizeof(tint)]. *)
-- [struct cell]의 [_next]는 두 정수 필드 뒤에 오는 세 번째 필드다. 이 예처럼 필드 사이에 패딩이
-- 없다면 구조체의 시작부터 [_next] 필드의 시작까지 거리는 [2*sizeof(tint)]여야 한다.
-- 
-- Lemma example_field_at_data_at':
--  forall p (z: val),
--    field_at Ews tcell [StructField _next] z p |--
--    data_at Ews (tptr tcell) z
--     (offset_val (2 * sizeof size_t) p).
-- Proof.
-- intros.
--  rewrite field_at_data_at.
--  unfold field_address.
--  if_tac; simpl; auto.
--  cancel.
--  entailer!.
--  destruct H0 as [H0 _].
--  contradiction H0.
-- Qed.
-- 
-- (** But the converse does not hold: *)
-- 그러나 그 역은 성립하지 않는다.
-- Lemma example_field_at_data_at'':
--  forall p (z: val),
--    data_at Ews (tptr tcell) z
--     (offset_val (2 * sizeof size_t) p)
--  |-- field_at Ews tcell [StructField _next] z p.
-- Proof.
--  intros.
--  rewrite field_at_data_at.
--  simpl.
--  unfold field_address.
--  rewrite if_true.
--  simpl.
--  cancel.
--  (* Not provable! *)
-- 증명할 수 없다!
-- Abort.
-- 
-- (** If we assume an extra premise, we can prove this, however: *)
-- 다만 다음 전제를 하나 더 두면 증명할 수 있다.
-- Lemma example_field_at_data_at''':
--  forall p (z: val),
--   field_compatible tcell [StructField _next] p ->
--    data_at Ews (tptr tcell) z
--     (offset_val (2 * sizeof size_t) p)
--  |-- field_at Ews tcell [StructField _next] z p.
-- Proof.
--  intros.
--  rewrite field_at_data_at.
--  simpl.
--  unfold field_address.
--  rewrite if_true by assumption.
--  simpl.
--  cancel.
-- Qed.
-- 
-- (** Why is that?  The answer is in the definition of [field_address]: *)
-- 왜 그럴까? 답은 [field_address]의 정의에 있다.
-- Print field_address. (* =
--    fun {cs : compspecs} (t : type) (gfs : list gfield) (p : val) =>
--     if field_compatible_dec t gfs p
--     then offset_val (nested_field_offset t gfs) p
--     else Vundef
-- 
--     This says, if [field_compatible t gfs p] then the address
--    of the field is (for example) [offset_val (2 * sizeof tint) p],
--    but if [~ field_compatible t gfs p] then the address is [Vundef].
--    That is, [field_address t gfs p] is defined only if the address [p]
--    is compatible with [t] and [gfs].  What is [field_compatible] ?
-- [field_compatible t gfs p]가 성립하면 필드 주소는 예컨대 [offset_val (2 * sizeof tint) p]가
-- 된다. 반대로 [~ field_compatible t gfs p]라면 주소는 [Vundef]다. 즉, [field_address t gfs p]가
-- 주소로 정의되려면 [p]가 [t]와 [gfs]에 맞아야 한다. 그렇다면 [field_compatible]은 무엇을 뜻할까?
-- 
--    Let [p] be a address, and let [t] be a C-language type.
--    We might ask, is it legal to put an object of type [t]
--    at address [p]?  Not always!  We require all these conditions:
-- [p]가 주소이고 [t]가 C 타입이라고 하자. 주소 [p]에 [t] 타입 객체를 놓을 수 있을까? 항상 가능한
-- 것은 아니다. 다음 조건을 모두 만족해야 한다.
--    - [isptr p]:  [p] must be a pointer value (Vptr), not an
--         integer or undefined.
-- - [isptr p]: [p]는 포인터 값(Vptr)이어야 한다. 정수나 미정의 값은 허용하지 않는다.
--    - [complete_legal_cosu_type t = true]:
--        [t] must be complete, e.g., if [typedef struct foo *t]
--         then there must be a definition for [struct foo].
-- [t]는 완전한 타입이어야 한다. 예를 들어 [typedef struct foo *t]라면 [struct foo]의 정의가 있어야
-- 한다.
--    - [size_compatible t p]: there must be at least [sizeof t]
--        bytes before the maximum-possible address.
-- - [size_compatible t p]: 표현할 수 있는 최대 주소에 도달하기 전까지 적어도 [sizeof t]바이트의
-- 공간이 있어야 한다.
--    - [align_compatible t p]:  p must be an appropriate multiple
--        of 2, of 4, or of 8 as necessary, so that each subfield of
--        type [t] is appropriately aligned as required by the
--        data type of that subfield.
-- - [align_compatible t p]: [t]의 각 하위 필드가 자기 타입의 정렬 요건을 만족하도록 p는 필요에
-- 따라 2, 4, 8의 배수여야 한다.
--    - [legal_nested_field t gfs]:  If we ask, "is it legal to put
--        an object of type [t] with field-path [gfs] at address [p]?"
--        then we must also know that [gfs] is a possible field-path
--        in type [t].  For example, [StructField _count] is a possible field-path
--        for type [tcell], but [StructField _s] is not-- there's
--        no such field.
-- - [legal_nested_field t gfs]: 주소 [p]에 [t] 타입의 객체를 놓고 필드 경로 [gfs]를 따라가려면
-- 먼저 [gfs]가 [t]에 실제로 존재하는 필드 경로여야 한다. 예를 들어 [tcell]에 [StructField _count]는
-- 있지만 [StructField _s]라는 필드는 없다.
-- 
--     We encapsulate all these properties of [t, p, gfs] in
--     the predicate [field_compatible]: *)
-- [t, p, gfs]에 관한 이 성질들을 [field_compatible]로 묶는다.
-- 
-- Print field_compatible. (* =
--   fun {cs : compspecs} (t : type) (gfs : list gfield) (p : val) =>
--   isptr p /\
--   complete_legal_cosu_type t = true /\
--   size_compatible t p /\
--   align_compatible t p /\
--   legal_nested_field t gfs  *)
-- 
-- (** [_count] is a field of [struct cell] *)
-- [_count]는 [struct cell]의 필드다.
-- Goal (legal_nested_field tcell [StructField _count]).
-- compute; auto 10.
-- Qed.
-- 
-- (** [_s] is not a field of [struct cell] *)
-- [_s]는 [struct cell]의 필드가 아니다.
-- Goal (~ legal_nested_field tcell [StructField _s]).
-- compute. intuition congruence.
-- Qed.
-- 
-- (** 0 is a legal subscript of [struct cell *a[109]] *)
-- 0은 [struct cell *a[109]]에서 유효한 첨자다.
-- Goal (legal_nested_field (tarray (tptr tcell) 109) [ArraySubsc 0]).
-- compute. intuition congruence.
-- Qed.
-- 
-- (** 108 is a legal subscript of [struct cell *a[109]] *)
-- 108은 [struct cell *a[109]]에서 유효한 첨자다.
-- Goal (legal_nested_field (tarray (tptr tcell) 109) [ArraySubsc 108]).
-- compute. intuition congruence.
-- Qed.
-- 
-- (** 109 is not a legal subscript of [struct cell *a[109]] *)
-- 109는 [struct cell *a[109]]에서 유효한 첨자가 아니다.
-- Goal (~ legal_nested_field (tarray (tptr tcell) 109) [ArraySubsc 109]).
-- compute.  intuition congruence.
-- Qed.
-- 
-- (** Sometimes in the C language we want a pointer _just at
--     the end_ of an array.  That is, given [struct cell *a[109]]
--     we want the pointer value [ &a[109] ].  This is legal,
--     even though this slot of the array does not exist.
-- C에서는 배열의 _끝 바로 다음_을 가리키는 포인터가 필요할 때가 있다. 예를 들어
-- [struct cell *a[109]]에서 포인터 값 [ &a[109] ]를 구할 수 있다. 그 위치에 배열 원소는 없지만
-- 주소를 계산하는 것은 허용된다.
-- 
--     For this we want a variant of [legal_nested_field] that
--     permits "just at the end": *)
-- 이 경우를 다루려면 [legal_nested_field]를 변형해 배열의 끝 바로 다음 위치까지 허용해야 한다.
-- Check legal_nested_field0. (* : type -> list gfield -> Prop *)
-- 
-- (** 108 is an an addressible subscript of [struct cell *a[109]] *)
-- 108은 [struct cell *a[109]]에서 주소를 구할 수 있는 첨자다.
-- Goal (legal_nested_field0 (tarray (tptr tcell) 109) [ArraySubsc 108]).
-- compute. intuition congruence.
-- Qed.
-- 
-- (** 109 is an an addressible subscript of [struct cell *a[109]] *)
-- 109는 [struct cell *a[109]]에서 주소를 구할 수 있는 첨자다.
-- Goal (legal_nested_field0 (tarray (tptr tcell) 109) [ArraySubsc 109]).
-- compute. intuition congruence.
-- Qed.
-- 
-- (** 110 is not an addressible subscript of [struct cell *a[109]] *)
-- 110은 [struct cell *a[109]]에서 주소를 구할 수 있는 첨자가 아니다.
-- Goal (~ legal_nested_field (tarray (tptr tcell) 109) [ArraySubsc 110]).
-- compute.  intuition congruence.
-- Qed.
-- 
-- (** Based on these two notions,
-- 이 두 가지 개념에서 각각 다음 술어를 얻는다.
--   - [legal_nested_field] (loadable/storable field) and
-- - [legal_nested_field]는 읽거나 쓸 수 있는 필드에 해당한다.
--   - [legal_nested_field0] (addressible field),
--   we have, respectively [field_compatible] and [field_compatible0]. *)
-- - [legal_nested_field0]는 주소를 구할 수 있는 필드에 해당한다. 각각에 대응하는 주소 호환성
-- 술어가 [field_compatible]과 [field_compatible0]이다.
-- 
-- Print field_compatible0. (* =
--   fun {cs : compspecs} (t : type) (gfs : list gfield) (p : val) =>
--   isptr p /\
--   complete_legal_cosu_type t = true /\
--   size_compatible t p /\
--   align_compatible t p /\
--   legal_nested_field0 t gfs  *)
-- 
-- (* ================================================================= *)
-- (** ** Where does field_compatible come from? *)
-- ** field_compatible은 어디서 얻는가?
-- 
-- (** Let's look again at this lemma: *)
-- 다음 보조정리를 다시 살펴보자.
-- Check example_field_at_data_at'''. (* : forall p (z: val),
--   field_compatible tcell [StructField _next] p ->
--    data_at Ews (tptr tcell) z
--     (offset_val (2 * sizeof tint) p)
--  |-- field_at Ews tcell [StructField _next] z p. *)
-- 
-- (** We can apply this lemma if [field_compatible...] is above the line.
--   How can we get that hypothesis above the line?
--   Often the [entailer] or [entailer!] does this automatically,
--   deriving it from [data_at] or [field_at] facts in the SEP clause
--   of your left-hand side. *)
-- 구분선 위의 가정에 [field_compatible...]이 있으면 이 보조정리를 적용할 수 있다. 이 가정은 어떻게
-- 얻을까? 왼쪽 SEP 절의 [data_at]이나 [field_at]에서 따라오는 경우가 많으며, [entailer]나
-- [entailer!]가 이를 자동으로 찾아 가정에 추가해 준다.
-- 
-- (* ################################################################# *)
-- (** * Proof of the [incr] function *)
-- * [incr] 함수의 증명
-- 
-- (**
-- 
--   void incr_list (struct cell **r0, char *s);
-- 
--   void incr (struct hashtable *table, char *s) {
--     unsigned int h = hash(s);
--     unsigned int b = h % N;
--     incr_list (& table->buckets[b], s);
--   }
-- 
--   The difficult part here is the function-argument, [ & table->buckets[b] ].
--   The precondition of the [incr_list] function requires just a single
--   pointer-to-pointer-to-cell, but we have an entire array of 109
--   pointers-to-cell.
-- 여기서 어려운 부분은 함수 인수 [ & table->buckets[b] ]다. [incr_list]의 사전조건에는 셀 포인터를
-- 가리키는 포인터 하나만 필요하지만, 현재 가지고 있는 것은 셀 포인터 109개가 들어 있는 배열
-- 전체다.
-- 
--   We start with [table], a pointer to a struct containing one
--   field that's an array of 109 elements.  For calling [incr_list],
--   we need to split that into two separate data structures:
-- 출발점은 [table]이다. 이 포인터가 가리키는 구조체에는 필드가 하나 있고 그 필드가 원소 109개의
-- 배열이다. [incr_list]를 호출하려면 이 자료구조를 다음 두 부분으로 나누어야 한다.
--   - the single-element array at [table->buckets+b]
-- - [table->buckets+b]에서 시작하는 원소 한 개짜리 배열.
--   - all the rest of the data structure, including the other fields
--     of [struct hashtable] (if there were any) and the
--     elements [0..b-1] and [b+1..108] of the array.
-- - 나머지 자료구조 전체. 배열의 [0..b-1]과 [b+1..108] 구간이 여기에 해당하며, [struct hashtable]에
-- 다른 필드가 있었다면 그 필드들도 포함된다.
-- 
--   The [wand_slice_array] lemma can do this:  *)
-- [wand_slice_array] 보조정리를 사용하면 이렇게 나눌 수 있다.
-- 
-- Check wand_slice_array.
-- (*  : forall (lo hi n : Z) (t : type) (sh : Share.t)
--              (al : list (reptype t)) (p : val),
--        0 <= lo <= hi ->
--        hi <= n ->
--        Zlength al = n ->
--        data_at sh (tarray t n) al p =
--        !! field_compatible (tarray t n) [] p &&
--        data_at sh (tarray t (hi - lo)) (sublist lo hi al)
--          (field_address0 (tarray t n) [ArraySubsc lo] p) *
--        array_with_hole sh t lo hi n al p.
-- *)
-- (** Here (array_with_hole sh t lo hi n al p) means *)
-- 여기서 (array_with_hole sh t lo hi n al p)는 다음을 뜻한다.
-- Print array_with_hole.
-- (*  : !! field_compatible (tarray t n) [] p &&
--       (ALL cl : list (reptype t) ,
--          data_at sh (tarray t (hi - lo)) cl
--            (field_address0 (tarray t n) [ArraySubsc lo] p) -*
--          data_at sh (tarray t n)
--            (sublist 0 lo al' ++ cl ++ sublist hi n al') p)
-- *)
-- 
-- (** This says that [data_at sh (tarray t n) al p] can be split
--    up into two pieces:
-- 즉, [data_at sh (tarray t n) al p]는 다음 두 부분으로 나뉜다.
--    - 1. the slice from index [lo] to index [hi-1],
-- - 1. 인덱스 [lo]부터 [hi-1]까지의 구간.
--    - 2. everything else.   *)
-- - 2. 그 구간을 제외한 나머지 전체.
-- 
-- (** Later in the proof of [body_incr], you need to handle
--     the function-argument, [ & (table->buckets[b]) ],
--     where variable [_b] has the value [h].
--     CompCert will calculate this as [table + (sizeof int)*h],
--     which is to say,
-- [body_incr] 증명의 뒷부분에서는 변수 [_b]의 값이 [h]일 때 함수 인수 [ & (table->buckets[b]) ]를
-- 다뤄야 한다. CompCert가 이 주소를 계산하는 식은 [table + (sizeof int)*h]다. 즉, 다음과 같다.
-- 
--     offset_val (sizeof (tptr tcell) * h) table
-- 
--    But we want to express that as
-- 하지만 증명에서는 이를 다음과 같이 표현하려고 한다.
-- [[
--    field_address0 (tarray (tptr tcell) N) [ArraySubsc h]
--       (field_address thashtable [StructField _buckets] table).
-- 
--    As discussed above in the [field_compatible] section,
--    to prove a field_address one must know that the address [table]
--    is field-compatible with [thashtable], and that the address
--    [table->buckets] is field-compatible with the [ArraySubsc h]
--    field.  That's all proved in the following lemma: *)
-- 앞의 [field_compatible] 절에서 살펴본 것처럼, 필드 주소에 관한 등식을 증명하려면 두 사실을
-- 알아야 한다. 주소 [table]이 [thashtable]의 필드 배치와 호환되고, 주소 [table->buckets]가
-- [ArraySubsc h] 필드와 호환된다는 것이다. 다음 보조정리에서 이를 모두 증명한다.
-- 
-- Lemma body_incr_field_address_lemma:
--   forall (table: val) (h : Z),
--   0 <= h < N ->
--   field_compatible (tarray (tptr tcell) N) []
--     (field_address thashtable [StructField _buckets] table) ->
--   field_compatible (tptr tcell) []
--     (field_address0 (tarray (tptr tcell) N)
--        [ArraySubsc h]
--        (field_address thashtable [StructField _buckets] table)) ->
--   offset_val (sizeof (tptr tcell) * h) table =
--   field_address0 (tarray (tptr tcell) N) [ArraySubsc h]
--     (field_address thashtable [StructField _buckets] table).
-- Proof.
--   intros.
--  (** The Hint database allows [auto with field_compatible]
--    to make use of the [field_compatible] facts above the line. *)
-- 힌트 데이터베이스 덕분에 [auto with field_compatible]은 구분선 위의 가정에 있는
-- [field_compatible] 성질들을 사용할 수 있다.
--   rewrite field_address0_offset by auto with field_compatible.
--   rewrite field_address_offset by auto with field_compatible.
--   autorewrite with norm. auto.
-- Qed.
-- 
-- (** Hint:  Examine this lemma, and how it's proved, and think
--      about what it means. *)
-- 힌트: 이 보조정리의 명제와 증명을 살펴보고 무엇을 뜻하는지 생각해 보자.
-- Lemma data_at_thashtable_tarray:
--  forall al table,
--     data_at Ews thashtable al table
--     |-- data_at Ews (tarray (tptr tcell) N) al
--            (field_address thashtable [StructField _buckets] table).
-- Proof.
-- intros.
-- unfold_data_at (data_at _ _ _ table).
-- rewrite field_at_data_at.
-- simpl.
-- apply derives_refl.
-- Qed.
-- 
-- (** **** Exercise: 4 stars, standard (body_incr) *)
-- **** 연습문제: 별 4개, 표준 (body_incr)
-- Lemma body_incr: semax_body Vprog Gprog f_incr incr_spec.
-- Proof.
-- start_function.
-- rename p into table.
-- rename H into Hmax.
-- assert_PROP (isptr table) as Htable by entailer!.
-- 
-- (** The next two lines would not be part of an ordinary Verifiable C
--    proof; they are here only to guide you through the bigger proof. *)
-- 보통의 Verifiable C 증명에는 다음 두 줄이 들어가지 않는다. 여기서는 더 큰 증명을 단계별로 진행할
-- 수 있도록 길잡이로 넣었다.
-- subst MORE_COMMANDS; unfold abbreviate; match goal with |- semax _ _ (Ssequence ?c1 (Ssequence ?c2 ?c3)) _ => apply (semax_unfold_seq (Ssequence (Ssequence c1 c2) c3)); [ reflexivity | ] end.
-- pose (j := EX cts: list (list (list byte * Z) * val), PROP (contents = map fst cts; 0 <= hashfun sigma mod N < N; Zlength cts = N) LOCAL (temp _b (Vint (Int.repr (hashfun sigma mod N))); temp _h (Vint (Int.repr (hashfun sigma))); temp _table table; temp _s s; gvars gv) SEP (cstring Ews sigma s; malloc_token Ews thashtable table; data_at Ews (tarray (tptr tcell) N) (map snd cts) (field_address thashtable [StructField _buckets] table); iter_sepcon (uncurry listrep) cts; mem_mgr gv)); apply semax_seq' with j; subst j; abbreviate_semax.
-- {
--  (* FILL IN HERE *) admit.
--  }
-- 
-- Intros cts.
-- subst contents.
-- unfold hashtable_get in Hmax.
-- rewrite Zlength_map, H1 in Hmax.
-- set (h := hashfun sigma mod N) in *.
-- erewrite (wand_slice_array h (h+1) N _ (tptr tcell))
--   by first [rep_lia | list_solve ].
-- 
-- (** For the remainder of the proof, here are some useful lemmas:
--     [sublist_len_1], [sublist_same], [sublist_map],
--     [data_at_singleton_array_eq],
--     [iter_sepcon_split3],  [iter_sepcon_app], [sublist_split],
--     [field_at_data_at], [wand_slice_array_tptr_tcell] *)
-- 증명의 나머지 부분에서는 다음 보조정리들이 유용하다. [sublist_len_1], [sublist_same],
-- [sublist_map], [data_at_singleton_array_eq], [iter_sepcon_split3], [iter_sepcon_app],
-- [sublist_split], [field_at_data_at], [wand_slice_array_tptr_tcell].
-- 
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* 2026-08-24 10:27 *)

namespace VC.Verif_hash

open VC.Hashfun (Key Contents Bucket)
open VC.Verif_reverse (Heap Node listrep)

/-- The key bytes and machine counter held in a hash-table cell. -/
-- 해시 테이블의 셀에 저장되는 키 바이트열과 기계 정수 카운터.
abbrev Cell := Key × Int

def machineCell (kv : Cell) : Cell := (kv.1, kv.2 % VC.Hashfun.modulus)

/-- 셀의 카운터에는 원문 Int.repr에 따라 정수의 하위 32비트가 들어간다. -/
def cellrep (contents : Bucket) (p : Nat) (heap : Heap Cell) : Prop :=
  listrep (contents.map machineCell) p heap ∧ ∀ kv ∈ contents, (0 : UInt8) ∉ kv.1

structure BucketImage where
  first : Nat
  nodes : Heap Cell

def bucketsRep : Contents → List BucketImage → Prop
  | [], [] => True
  | entries :: rest, image :: images => cellrep entries image.first image.nodes ∧ bucketsRep rest images
  | _, _ => False

def hashtable_rep (contents : Contents) (table : List BucketImage) : Prop :=
  contents.length = VC.Hashfun.N ∧
  bucketsRep contents table ∧
  (table.flatMap fun image => image.nodes.map Node.address).Nodup

def copy_string (key : Key) : List UInt8 := key ++ [0]

theorem copy_string_spec (key : Key) (noZero : (0 : UInt8) ∉ key) :
    VC.Verif_strlib.cstring key (copy_string key) := ⟨noZero, rfl⟩

def get (key : Key) (table : Contents) : Int := VC.Hashfun.hashtable_get key table

def incr_list (key : Key) (bucket : Bucket) := VC.Hashfun.list_incr key bucket

def incr (key : Key) (table : Contents) := VC.Hashfun.hashtable_incr key table

theorem incr_list_get (key : Key) (bucket : Bucket) :
    VC.Hashfun.list_get key (incr_list key bucket) = VC.Hashfun.list_get key bucket + 1 := by
  induction bucket with
  | nil => simp [incr_list, VC.Hashfun.list_get, VC.Hashfun.list_incr]
  | cons kv tail ih =>
    obtain ⟨k, count⟩ := kv
    by_cases same : key = k <;>
      simp [incr_list, VC.Hashfun.list_get, VC.Hashfun.list_incr, same] at ih ⊢
    all_goals assumption

end VC.Verif_hash


namespace VC.Verif_hash

open VC.Hashfun (Key Contents Bucket)
open VC.Verif_reverse (Node Heap validPointer)
open VC.Verif_append1 (disjoint)

/-- 노드에 저장된 주소를 따라가면서 키를 비교한다. 유효하지 않은 next는 실패한다. -/
def scanBucket (key : Key) (p : Nat) : Heap Cell → Option Int
  | [] => if p = 0 then some 0 else none
  | n :: ns =>
    if p = 0 ∨ n.address ≠ p then none
    else if n.value.1 = key then some n.value.2 else scanBucket key n.next ns

def readTable (key : Key) (table : List BucketImage) : Option Int := do
  let img ← table[VC.Hashfun.bucketIndex key VC.Hashfun.N]?
  scanBucket key img.first img.nodes

def newTable : List BucketImage := List.replicate VC.Hashfun.N ⟨0,[]⟩

theorem body_new_table_helper (n : Nat) :
    bucketsRep (List.replicate n []) (List.replicate n ⟨0,[]⟩) := by sorry

theorem body_new_table : hashtable_rep VC.Hashfun.empty_table newTable := by sorry

theorem body_get (key : Key) (contents : Contents) (table : List BucketImage)
    (noZero : (0 : UInt8) ∉ key) (rep : hashtable_rep contents table) :
    readTable key table = some (VC.Hashfun.hashtable_get key contents % VC.Hashfun.modulus) := by sorry

def list_cell (key : Key) (count : Int) (next p : Nat) (h : Heap Cell) : Prop :=
  p ≠ 0 ∧ (0 : UInt8) ∉ key ∧ h = [⟨p,machineCell (key,count),next⟩]

theorem list_cell_local_facts (key : Key) (count : Int) (next p : Nat) (h : Heap Cell)
    (rep : list_cell key count next p h) : p ≠ 0 := rep.1

theorem list_cell_valid_pointer (key : Key) (count : Int) (next p : Nat) (h : Heap Cell)
    (rep : list_cell key count next p h) : validPointer p h := by
  rcases rep with ⟨_, _, rfl⟩
  exact Or.inr (by simp)

theorem listrep_local_prop (entries : Bucket) (p : Nat) (h : Heap Cell)
    (rep : cellrep entries p h) : p = 0 ↔ entries = [] := by sorry

theorem listrep_valid_pointer (entries : Bucket) (p : Nat) (h : Heap Cell)
    (rep : cellrep entries p h) : validPointer p h := by sorry

theorem listrep_fold (key : Key) (count : Int) (p next : Nat) (entries : Bucket)
    (hd tl : Heap Cell) (cell : list_cell key count next p hd)
    (tailRep : cellrep entries next tl) (apart : disjoint hd tl) :
    cellrep ((key,count) :: entries) p (hd ++ tl) := by sorry

def hashCString (h : Int) : Key → Option Int
  | [] => none
  | c :: cs =>
    if c = 0 then some h else
    hashCString ((h * 65599 + VC.Hashfun.signedByte c) % VC.Hashfun.modulus) cs

theorem body_hash (key buffer : Key) (s : VC.Verif_strlib.cstring key buffer) :
    hashCString 0 buffer = some (VC.Hashfun.hashfun key) := by
  rcases s with ⟨hz,rfl⟩
  suffices work : ∀ (xs : Key) (a : Int), (0 : UInt8) ∉ xs →
      hashCString a (xs ++ [0]) = some (VC.Hashfun.hashfun_aux a xs) by
    exact work key 0 hz
  intro xs
  induction xs with
  | nil => intro a _; rfl
  | cons x xs ih =>
    intro a h
    have hx : x ≠ 0 := fun e => h (by simp [e])
    have ht : (0 : UInt8) ∉ xs := fun hm => h (List.mem_cons_of_mem _ hm)
    simp [hashCString, hx, VC.Hashfun.hashfun_aux, ih _ ht]

end VC.Verif_hash

namespace VC.Verif_hash

open VC.Hashfun (Key Contents Bucket)
open VC.Verif_reverse (Node Heap)
open VC.Verif_append1 (disjoint)

/-- C의 이중 포인터가 가리키는 버킷의 첫 포인터와 노드 목록을 쌍으로 반환한다. -/
def incrBucket (key : Key) (fresh : Nat) (p : Nat) : Heap Cell → Option BucketImage
  | [] =>
    if p = 0 ∧ fresh ≠ 0 then some ⟨fresh,[⟨fresh,(key,1),0⟩]⟩ else none
  | n :: ns => do
    if p = 0 ∨ n.address ≠ p then none
    else if n.value.1 = key then
      let count := (n.value.2 + 1) % VC.Hashfun.modulus
      some ⟨p,{n with value := (key,count)} :: ns⟩
    else
      let updated ← incrBucket key fresh n.next ns
      some ⟨p,{n with next := updated.first} :: updated.nodes⟩

def incrTable (key : Key) (fresh : Nat) (tab : List BucketImage) : Option (List BucketImage) := do
  let i := VC.Hashfun.bucketIndex key VC.Hashfun.N
  let img ← tab[i]?
  let updated ← incrBucket key fresh img.first img.nodes
  return tab.set i updated

theorem body_incr_list (key : Key) (entries : Bucket) (img : BucketImage) (fresh : Nat)
    (rep : cellrep entries img.first img.nodes) (hz : (0 : UInt8) ∉ key)
    (hn : fresh ≠ 0) (unused : fresh ∉ img.nodes.map Node.address)
    (bound : VC.Hashfun.list_get key entries < (2^32 : Int)-1) :
    ∃ updated, incrBucket key fresh img.first img.nodes = some updated ∧
      cellrep (VC.Hashfun.list_incr key entries) updated.first updated.nodes := by sorry

theorem body_incr (key : Key) (contents : Contents) (tab : List BucketImage) (fresh : Nat)
    (rep : hashtable_rep contents tab) (hz : (0 : UInt8) ∉ key) (hn : fresh ≠ 0)
    (unused : fresh ∉ tab.flatMap (fun img => img.nodes.map Node.address))
    (bound : VC.Hashfun.hashtable_get key contents < (2^32 : Int)-1) :
    ∃ updated, incrTable key fresh tab = some updated ∧
      hashtable_rep (VC.Hashfun.hashtable_incr key contents) updated := by sorry

def cellWand (P Q : Heap Cell → Prop) (hd : Heap Cell) : Prop :=
  ∀ tl, disjoint hd tl → P tl → Q (hd ++ tl)

theorem listrep_traverse_start (p : Nat) (al : Bucket) :
    cellWand (cellrep al p) (cellrep al p) [] := by sorry

theorem listrep_traverse_step (al : Bucket) (key : Key) (count : Int) (p next : Nat)
    (hd : Heap Cell) (cell : list_cell key count next p hd) :
    cellWand (cellrep al next) (cellrep ((key,count) :: al) p) hd := by sorry

theorem listrep_traverse_finish (al : Bucket) (p : Nat) (hd tl : Heap Cell)
    (wandRep : cellWand (cellrep [] 0) (cellrep al p) hd)
    (emptyRep : cellrep [] 0 tl) (apart : disjoint hd tl) :
    cellrep al p (hd ++ tl) := by sorry

end VC.Verif_hash

namespace VC.Verif_hash.Spatial

open VC.Spec_stdlib
open VC.Hashfun (Key Bucket Contents)

/-- C의 구조체, 배열, 포인터에 대한 data_at 해석을 받는다.
    memMgr과 token은 stdlib 장의 동일한 메모리 자원을 사용한다. -/
structure Layouts (H : Type) where
  stringArray : Nat → Layout H
  cell : Layout H
  table : Layout H
  cstring : Key → Nat → Assertion H
  cellAt : Nat → Int → Nat → Nat → Assertion H
  tableAt : List Nat → Nat → Assertion H
  pointerAt : Nat → Nat → Assertion H

variable {H : Type} {m : Memory H} (M : MallocFreeAPD m) (L : Layouts H)

def listCell (key : Key) (count : Int) (next p : Nat) : Assertion H :=
  fun h => ∃ kp,
    sep m (L.cstring key kp) (sep m (mallocToken M (L.stringArray (key.length+1)) kp)
      (sep m (L.cellAt kp (count % VC.Hashfun.modulus) next p) (mallocToken M L.cell p))) h

def listRep : Bucket → Nat → Assertion H
  | [], p => fun h => p = 0 ∧ m.emp h
  | (key,count) :: rest, p =>
    fun h => ∃ next, sep m (listCell M L key count next p) (listRep rest next) h

def listboxrep (al : Bucket) (r : Nat) : Assertion H :=
  fun h => ∃ p, sep m (L.pointerAt p r) (listRep M L al p) h

def tableRep (contents : Contents) (p : Nat) : Assertion H :=
  fun h => ∃ buckets : List (Bucket × Nat),
    contents = buckets.map Prod.fst ∧
    sep m (mallocToken M L.table p)
      (sep m (L.tableAt (buckets.map Prod.snd) p)
        (buckets.foldr (fun b suffix => sep m (listRep M L b.1 b.2) suffix) m.emp)) h

theorem listcell_fold (key : Key) (kp : Nat) (count : Int) (next p : Nat) :
    Entails (sep m (L.cstring key kp)
      (sep m (mallocToken M (L.stringArray (key.length+1)) kp)
       (sep m (L.cellAt kp (count % VC.Hashfun.modulus) next p) (mallocToken M L.cell p))))
      (listCell M L key count next p) := by sorry

def hashSpec (key : Key) (s : Nat) : Contract H Int where
  pre := L.cstring key s
  post := fun result h => result = VC.Hashfun.hashfun key % VC.Hashfun.modulus ∧ L.cstring key s h

def copyStringSpec (key : Key) (s : Nat) : Contract H Nat where
  pre := sep m (L.cstring key s) M.memMgr
  post := fun p => sep m (L.cstring key s) (sep m (L.cstring key p)
    (sep m (mallocToken M (L.stringArray (key.length+1)) p) M.memMgr))

def newTableSpec : Contract H Nat where
  pre := M.memMgr
  post := fun p => sep m (tableRep M L VC.Hashfun.empty_table p) M.memMgr

def newCellSpec (key : Key) (s : Nat) (count : Int) (next : Nat) : Contract H Nat where
  pre := sep m (L.cstring key s) M.memMgr
  post := fun p => sep m (listCell M L key count next p) (sep m (L.cstring key s) M.memMgr)

def getSpec (p : Nat) (contents : Contents) (s : Nat) (key : Key) : Contract H Int where
  pre := sep m (tableRep M L contents p) (L.cstring key s)
  post := fun result h => result = VC.Hashfun.hashtable_get key contents % VC.Hashfun.modulus ∧
    sep m (tableRep M L contents p) (L.cstring key s) h

def incrListSpec (r : Nat) (al : Bucket) (s : Nat) (key : Key) : Contract H Unit where
  pre := fun h => VC.Hashfun.list_get key al < (2^32 : Int)-1 ∧
    sep m (listboxrep M L al r) (sep m (L.cstring key s) M.memMgr) h
  post := fun _ => sep m (listboxrep M L (VC.Hashfun.list_incr key al) r)
    (sep m (L.cstring key s) M.memMgr)

def incrSpec (p : Nat) (contents : Contents) (s : Nat) (key : Key) : Contract H Unit where
  pre := fun h => VC.Hashfun.hashtable_get key contents < (2^32 : Int)-1 ∧
    sep m (tableRep M L contents p) (sep m (L.cstring key s) M.memMgr) h
  post := fun _ => sep m (tableRep M L (VC.Hashfun.hashtable_incr key contents) p)
    (sep m (L.cstring key s) M.memMgr)

end VC.Verif_hash.Spatial

namespace VC.Verif_hash.Spatial

open VC.Spec_stdlib
open VC.Hashfun (Key Bucket Contents)

inductive PointerWidth where
  | bits32 | bits64
  deriving DecidableEq

def PointerWidth.bytes : PointerWidth → Nat
  | .bits32 => 4
  | .bits64 => 8

structure Fields (H : Type) where
  width : PointerWidth
  compatible : Nat → Prop
  ptrValue : Nat → Nat → Assertion H
  uintValue : Int → Nat → Assertion H
  padding : Nat → Nat → Assertion H

variable {H : Type} {m : Memory H} (F : Fields H)

def nextAddress (p : Nat) : Nat := p + 2 * F.width.bytes

def fieldAtNext (next p : Nat) : Assertion H :=
  fun h => F.compatible p ∧ F.ptrValue next (nextAddress F p) h

def splitCell (key : Nat) (count : Int) (next p : Nat) : Assertion H :=
  sep m (F.ptrValue key p) (sep m (F.uintValue count (p+F.width.bytes))
    (sep m (F.padding (p+F.width.bytes+4) (F.width.bytes-4)) (fieldAtNext F next p)))

theorem example_field_at_data_at (p z : Nat) :
    fieldAtNext F z p = fun h => F.compatible p ∧ F.ptrValue z (nextAddress F p) h := rfl

theorem example_field_at_data_at' (p z : Nat) :
    Entails (fieldAtNext F z p) (F.ptrValue z (p+2*F.width.bytes)) :=
  fun _ h => h.2

theorem example_field_at_data_at''' (p z : Nat) (hc : F.compatible p) :
    Entails (F.ptrValue z (p+2*F.width.bytes)) (fieldAtNext F z p) :=
  fun _ h => ⟨hc,h⟩

theorem body_incr_field_address_lemma (table : Nat) (i : Fin VC.Hashfun.N) :
    table + F.width.bytes * i.val = (table + 0) + i.val * F.width.bytes := by
  simp [Nat.mul_comm]

def iterSep (m : Memory H) (f : α → Assertion H) (xs : List α) : Assertion H :=
  xs.foldr (fun x P => sep m (f x) P) m.emp

theorem iter_sepcon_split3 (m : Memory H) (f : α → Assertion H) (xs : List α)
    (i : Nat) (hi : i < xs.length)
    (assoc : ∀ P Q R : Assertion H, sep m (sep m P Q) R = sep m P (sep m Q R))
    (unitLaw : ∀ P : Assertion H, sep m P m.emp = P ∧ sep m m.emp P = P) :
    iterSep m f xs =
      sep m (sep m (iterSep m f (xs.take i)) (f xs[i])) (iterSep m f (xs.drop (i+1))) := by sorry

end VC.Verif_hash.Spatial
