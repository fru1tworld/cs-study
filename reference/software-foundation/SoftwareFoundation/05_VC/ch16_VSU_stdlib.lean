import SoftwareFoundation.«05_VC».ch13_Spec_stdlib

namespace VC.VSU_stdlib

/-
(** * VSU_stdlib: Axiomatization of malloc/free/exit *)

* VSU_stdlib: malloc/free/exit 공리화

Require Import VST.floyd.proofauto.
Require Import VST.floyd.VSU.
Require Import VC.stdlib.
Require Import VC.Spec_stdlib.

#[export] Instance CompSpecs : compspecs. make_compspecs prog. Defined.

(** The VSU for external axiomatized functions is much like any
 other VSU, except that we use [Axiom]s instead of [Definition]s
 and [Lemma]s.

외부 함수를 공리화하는 VSU도 다른 VSU와 구성이 비슷하다. 다만 [Definition]과 [Lemma]를 쓰던
자리에 [Axiom]을 쓴다.

 Because this VSU does not import any APDs, we don't need a [Section].

이 VSU는 APD를 가져오지 않으므로 [Section]이 필요 없다.

 Normally at this point, we would construct an [M] showing how the
 [mem_mgr] predicate is implemented.  But here we just axiomatize: *)

보통 이 단계에서는 [mem_mgr] 술어의 구현을 보여 주는 [M]을 구성한다. 여기서는 다음과 같이 공리로
둔다.


-/

open VC.Spec_stdlib

/-- Partial correctness quantifies over returning transitions of an external call. -/
-- 부분 정확성은 외부 호출이 실제로 반환하는 모든 전이에 대해 성립해야 한다.
def Satisfies {H R : Type} (exec : H → R → H → Prop) (spec : Contract H R) : Prop :=
  ∀ before r after, spec.pre before → exec before r after → spec.post r after

structure ExternalLibrary {H : Type} (m : Memory H) where
  M : MallocFreeAPD m
  «initialize» : Entails m.emp M.memMgr
  malloc : Int → H → Nat → H → Prop
  free : Nat → H → Unit → H → Prop
  exit : Int → H → Unit → H → Prop
  bodyMalloc : ∀ n, Satisfies (malloc n) (mallocSpec M n)
  bodyFree : ∀ n p, Satisfies (free p) (freeSpec M n p)
  bodyExit : ∀ n, Satisfies (exit n) (exitSpec m n)

/-
Axiom M: MallocFreeAPD.

Axiom make_mem_mgr: forall gv, emp |-- mem_mgr M gv.

(** Normally at this point, we would prove a [semax_body] lemma for each
  function that the module exports.  But here, we use [body_lemma_of_funspec]
  for external functions; and we write this as an axiom: *)

또 보통은 모듈이 공개하는 함수마다 [semax_body] 보조정리를 증명한다. 여기서는 외부 함수를
다루므로 [body_lemma_of_funspec]을 사용하고 이를 공리로 선언한다.

Axiom body_malloc:
 forall {Espec: OracleKind} {cs: compspecs} ,
   VST.floyd.library.body_lemma_of_funspec EF_malloc (snd (malloc_spec_sz M)).

Axiom body_free:
 forall {Espec: OracleKind} {cs: compspecs} ,
   VST.floyd.library.body_lemma_of_funspec EF_free (snd (free_spec_sz M)).

Axiom body_exit:
 forall {Espec: OracleKind},
  VST.floyd.library.body_lemma_of_funspec
    (EF_external "exit" (mksignature (Xint :: nil) Xvoid cc_default))
    (snd (exit_spec)).

(* ================================================================= *)
(** ** Internal functions *)

** 내부 함수

(** There is one internal (nonexported) function, so as usual we must write
  a funspec for it.  That is, the [placeholder], which is a useless function
  whose only purpose was to force [clightgen] to keep the external declarations
  for [malloc], [free], [exit].  Because nobody will call [placeholder()], we
 can give it a trivial funspec whose precondition is [False]. *)

공개하지 않는 내부 함수가 하나 있으므로 여느 때처럼 그 함수의 명세도 작성해야 한다. 이
[placeholder] 함수의 유일한 목적은 [clightgen]이 [malloc], [free], [exit]의 외부 선언을 유지하게
하는 것이다. 실제로 [placeholder()]를 호출하는 곳은 없으므로 사전조건이 [False]인 자명한 함수
명세를 줄 수 있다.

Notation placeholder_spec :=
  (* This is Notation instead of Definition to work around VST bug #814 *)

VST 버그 #814를 우회하려고 Definition 대신 Notation을 사용한다.
    (_placeholder, vacuous_funspec (Internal f_placeholder)).

(* ================================================================= *)
(** ** Definining the pieces of a VSU

** VSU의 구성 요소 정의하기

    And now, in the usual way, we can put totether the pieces: *)

이제 앞에서와 같은 방식으로 구성 요소를 조립할 수 있다.

  Definition MF_ASI: funspecs := MallocFreeASI M.
  Definition MF_imported_specs:funspecs :=  nil.
  Definition MF_internal_specs: funspecs := placeholder_spec::MF_ASI.
  Definition MF_globals: globals -> mpred:= Spec_stdlib.mem_mgr M.
  Definition MFVprog : varspecs. mk_varspecs prog. Defined.
  Definition MFGprog: funspecs := MF_imported_specs ++ MF_internal_specs.

(* ################################################################# *)
(** * Constructing the Component and the VSU *)

* 컴포넌트와 VSU 구성하기

(** This lemma is required for the [solve_SF_external (body_malloc)] below.
     The basic purpose is to ensure that the postcondition of the external
     function ensures a return value that's strictly compatible with the calling
     conventions specified by the C-language return-type of the function.
     The particular form of the lemma is derived from the proof goal
     of solve_SF_external below.

아래에서 [solve_SF_external (body_malloc)]을 적용하려면 이 보조정리가 필요하다. 외부 함수의
사후조건이 보장하는 반환값이 C 함수의 반환 타입에서 정한 호출 규약과 정확히 호환됨을 보이려는
것이다. 보조정리의 구체적인 형태는 아래 solve_SF_external의 증명 목표에서 얻었다.
 *)

Lemma semax_func_cons_malloc_aux {cs: compspecs} (gv: globals)
         (gx : genviron) (ret : option val) n:
 (EX x : val,
  (PROP ( )
   RETURN (x) SEP (mem_mgr M gv;
             if eq_dec x nullval
             then emp
             else malloc_token_sz M Ews n x * memory_block Ews n x))
    (make_ext_rval gx (rettype_of_type (tptr tvoid)) ret)) &&
  !! Builtins0.val_opt_has_rettype ret
     (rettype_of_type (tptr tvoid))
 |-- !! tc_option_val (tptr tvoid) ret.
Proof.
 intros.
 Intros p.
 rewrite <- insert_local.
 rewrite lower_andp.
 apply derives_extract_prop; intro.
 red in H0; unfold_lift in H0; destruct H0.
 destruct ret; try contradiction.
 unfold eval_id in H0; simpl in H0. subst v.
 if_tac. rewrite H0; entailer!.
 renormalize. entailer!.
 simpl. auto.
Qed.

  Definition MF_E : funspecs := MF_ASI.

(**  Each VSU may have private global variables that constitute its
  "local state".  This [VSU_initializer] lemma calculates how to
  reason about their initial values.   But the module stdlib.c does
  not have any global variables, so this [initialize] lemma is
  rather trivial here.  See [VSU_stdlib2.v], lemma [initialize],
  for a more interesting example. *)

VSU마다 비공개 전역 변수로 자신의 지역 상태를 구성할 수 있다. [VSU_initializer] 보조정리는 이
변수들의 초깃값을 어떻게 다룰지 계산한다. stdlib.c 모듈에는 전역 변수가 없어서 여기서의
[initialize]는 간단하다. 좀 더 흥미로운 예는 [VSU_stdlib2.v]의 [initialize]를 보자.


-/

theorem exitCannotReturn {H : Type} {m : Memory H} (lib : ExternalLibrary m)
    (n : Int) (h h' : H) (he : m.emp h) : ¬ lib.exit n h () h' :=
  fun step => lib.bodyExit n h () h' he step

/-
Lemma initialize: VSU_initializer prog MF_globals.
Proof.
InitGPred_tac.
apply make_mem_mgr.
Qed.

(** Now that all the subcomponents are ready, we can bundle up the VSU: *)

이제 구성 요소가 모두 준비되었으므로 하나의 VSU로 묶을 수 있다.

Definition MallocFreeVSU: @VSU NullExtension.Espec
         MF_E MF_imported_specs ltac:(QPprog prog) MF_ASI MF_globals.
  Proof.
  mkVSU prog MF_internal_specs.
    - solve_SF_external (@body_malloc NullExtension.Espec CompSpecs).
       apply (semax_func_cons_malloc_aux gv gx ret n).
    - solve_SF_external (@body_free NullExtension.Espec CompSpecs).
    - solve_SF_external (@body_exit NullExtension.Espec).
    - apply initialize.
Qed.

(* ================================================================= *)
(** ** Next Chapter: [VSU_main] *)

** 다음 장: [VSU_main]

(* 2026-08-24 10:27 *)

-/

def placeholderSpec {H : Type} : Contract H Int where
  pre := fun _ => False
  post := fun _ _ => True

theorem placeholderCorrect {H : Type} (body : Returns H Int) : CorrectReturn body placeholderSpec :=
  fun _ _ _ h _ => False.elim h

structure LibraryCalls (H : Type) where
  malloc : Int → Returns H Nat
  free : Nat → Returns H Unit
  exit : Int → Returns H Unit

structure Implements {H : Type} (calls : LibraryCalls H) (api : MallocFreeASI H) : Prop where
  malloc : ∀ n, CorrectReturn (calls.malloc n) (api.malloc n)
  free : ∀ n p, CorrectReturn (calls.free p) (api.free n p)
  exit : ∀ n, CorrectReturn (calls.exit n) (api.exit n)

def calls {H : Type} {m : Memory H} (library : ExternalLibrary m) : LibraryCalls H :=
  ⟨library.malloc, library.free, library.exit⟩

theorem mallocFreeVSU {H : Type} {m : Memory H} (library : ExternalLibrary m) :
    Implements (calls library) (mallocFreeASI library.M) :=
  ⟨library.bodyMalloc, library.bodyFree, library.bodyExit⟩

end VC.VSU_stdlib
