import SoftwareFoundation.«05_VC».ch08_Hashfun

-- https://softwarefoundations.cis.upenn.edu/vc-current/Verif_strlib.html

-- (** * Verif_strlib: String functions *)
-- * Verif_strlib: 문자열 함수
-- 
-- (**  In this chapter we show how to prove the correctness of C programs
--  that use null-terminated character strings.
-- 이번 장에서는 널 문자로 끝나는 문자열을 사용하는 C 프로그램의 정확성을 증명하는 방법을 살펴본다.
-- 
--  Here are some functions from the C standard library, [strlib.c]
-- [strlib.c]에 있는 C 표준 라이브러리 함수 몇 가지를 보자.
-- 
--     #include <stddef.h>
-- 
--     size_t strlen(const char *str) {
--       size_t i;
--       for (i=0; ; i++)
--         if (str[i]==0) return i;
--     }
-- 
--     char *strcpy(char *dest, const char *src) {
--       size_t i;
--       for(i = 0;; i++){
--         char d = src[i];
--         dest[i] = d;
--         if(d == 0) return dest;
--       }
--     }
-- 
--     int strcmp(const char *str1, const char *str2) {
--       size_t i;
--       for(i = 0;; i++){
--         char d1 = str1[i];
--         char d2 = str2[i];
--         if(d1 == 0 && d2 == 0) return 0;
--         else if(d1 < d2) return -1;
--         else if(d1 > d2) return 1;
--       }
--     }
-- *)
-- 
-- (* ################################################################# *)
-- (** * Standard boilerplate *)
-- * 기본 설정
-- 
-- Require VC.Preface. (* Check for the right version of VST *)
-- VST 버전이 맞는지 확인한다.
-- Require Import VST.floyd.proofauto.
-- Require Import VC.strlib.
-- #[export] Instance CompSpecs : compspecs. make_compspecs prog. Defined.
-- Definition Vprog : varspecs. mk_varspecs prog. Defined.
-- Require Import VC.hints.  (* Import special hints for this tutorial. *)
-- 이 교재에서 사용하는 힌트를 가져온다.
-- Require Import Stdlib.Strings.Ascii.
-- 
-- (* ################################################################# *)
-- (** * Representation of null-terminated strings. *)
-- * 널 문자로 끝나는 문자열의 표현
-- 
-- (** Rocq represents a string as a list-like Inductive of Ascii
--     characters: *)
-- Rocq에서는 Ascii 문자로 이루어진 리스트와 비슷한 귀납적 타입으로 문자열을 표현한다.
-- Locate string.  (* Coq.Strings.String.string *)
-- Print string.
-- (* Inductive string : Set :=
--     EmptyString : string | String : Ascii.ascii -> string -> string *)
-- 
-- (** The C programming language represents a _character_ as
--    a byte, that is, an 8-bit signed or unsigned integer.
--    In Rocq represent the 8-bit integers using the [byte] type. *)
-- C는 문자 하나를 한 바이트, 즉 부호가 있거나 없는 8비트 정수로 표현한다. Rocq에서는 [byte]
-- 타입으로 8비트 정수를 표현한다.
-- Print byte.  (* Notation byte := Byte.int
-- 
--     CompCert's [Byte] module is an 8-bit instantiation of
--    the n-bit integers, just as the [Int] module is a 32-bit
--    instantiation.
-- CompCert의 [Int] 모듈이 n비트 정수를 32비트로 구체화하듯이 [Byte] 모듈은 8비트로 구체화한다.
-- 
--    Here, we can ask what [Byte] knows about the theory of 8-bit
--    modular integers: *)
-- [Byte]에 8비트 모듈러 정수에 관한 어떤 정리들이 있는지 조회해 보자.
-- 
-- Search byte. (* Too long a list of theorems to reproduce here! *)
-- 정리가 너무 많아서 여기에 전부 싣지는 않는다!
-- 
-- (** We can convert a Rocq string to a list of bytes: *)
-- Rocq 문자열을 바이트 리스트로 변환할 수 있다.
-- 
-- Fixpoint string_to_list_byte (s: string) : list byte :=
--   match s with
--   | EmptyString => nil
--   | String a s' => Byte.repr (Z.of_N (Ascii.N_of_ascii a))
--                                       :: string_to_list_byte s'
--   end.
-- 
-- Definition Hello := "Hello"%string.
-- Definition Hello' := string_to_list_byte Hello.
-- 
-- Eval simpl in string_to_list_byte Hello.
--  (* = [Byte.repr 72; Byte.repr 101; Byte.repr 108;
--       Byte.repr 108; Byte.repr 111]   :   list byte *)
-- 
-- Section StringDemo.
-- 
--   Variable p : val.  (* Suppose we have an address in memory *)
-- 메모리 주소 하나가 있다고 하자.
-- 
-- (** To describe a single byte in memory, we can use [data_at]
--    with the signed-character type: *)
-- 메모리의 한 바이트를 기술하려면 부호 있는 문자 타입과 함께 [data_at]을 쓰면 된다.
-- Print tschar.  (* = Tint I8 Signed noattr : type *)
-- Check (data_at Tsh tschar (Vint (Int.repr 72)) p).  (* : mpred *)
-- 
-- (** This [data_at Tsh tschar (Vint (Int.repr 72)) p] is an [mpred], that is,
--  a memory predicate in separation logic.  It says, at address [p] in memory
--  there is a sequence of bytes whose length is appropriate for type [tschar];
--  that is, one byte.  The contents of this sequence of bytes (one byte) is a
--  representation of the integer 72. The ownership share (access permission)
--  of memory at address [p] is the "top share" [Tsh] *)
-- [data_at Tsh tschar (Vint (Int.repr 72)) p]는 [mpred], 즉 분리 논리의 메모리 술어다. 메모리 주소
-- [p]에 [tschar] 타입에 맞는 길이의 바이트열이 있다는 뜻이다. 길이는 한 바이트이고, 그 바이트는
-- 정수 72를 표현한다. 주소 [p]의 메모리에 대한 소유 지분(접근 권한)은 최상위 지분인 [Tsh]다.
-- 
-- Check (data_at Tsh tschar (Vbyte (Byte.repr 72))).
-- (** We can express the same thing using [Vbyte (Byte.repr 72)]. In fact,
--  [Vbyte] is not a primitive CompCert value, it is a definition: *)
-- [Vbyte (Byte.repr 72)]로도 같은 사실을 표현할 수 있다. [Vbyte]는 CompCert 값의 기본 생성자가
-- 아니라 다음과 같이 정의한 함수다.
-- Print Vbyte. (* = fun c : byte => Vint (Int.repr (Byte.signed c))
--      : byte -> val *)
-- 
-- Goal Vbyte (Byte.repr 72) = Vint (Int.repr 72).
-- Proof. reflexivity. Qed.
-- 
-- Goal Vbyte (Byte.repr 72) = Vint (Int.repr 72).
-- Proof.
--   unfold Vbyte.
--   rewrite Byte.signed_repr.
--   auto.
--   rep_lia.
-- Qed.
-- 
-- (** The C programming language represents a string of length [k] as an array
--    of nonnull characters (bytes), terminated by a null character.  We represent
--    this in separation logic using the [cstring] memory-predicate: *)
-- C에서 길이 [k]인 문자열은 널이 아닌 문자(바이트)가 이어지고 널 문자 하나로 끝나는 배열이다. 분리
-- 논리에서는 메모리 술어 [cstring]으로 이를 표현한다.
-- 
-- Locate cstring. (* VST.floyd.entailer.cstring *)
-- Print cstring. (* =
--   fun {CS : compspecs} (sh : Share.t) (s : list byte) (p : val) =>
--   !! (~ In Byte.zero s) &&
--   data_at sh (tarray tschar (Zlength s + 1)) (map Vbyte (s++[Byte.zero])) p *)
-- 
-- (** Here is an example of a [cstring] predicate that says, At address
--    [p] there is a null-terminated string representing "Hello".  *)
-- 다음 [cstring] 술어는 주소 [p]에 “Hello”를 담은 널 종료 문자열이 있다는 뜻이다.
-- 
-- Check (cstring Tsh Hello' p). (* : mpred *)
-- 
-- (** By unfolding the definition of [cstring] this is equivalent to, *)
-- [cstring]의 정의를 펼치면 다음과 동치다.
-- 
-- Check (
--   !! (~ In Byte.zero Hello') &&
--   data_at Tsh (tarray tschar (5 + 1)) (map Vbyte (Hello'++[Byte.zero])) p ).
-- 
-- (** This says, no element of the list [Hello'] is equal to [Byte.zero].
--  In memory at address [p] there is an array of 6 bytes, whose contents are
--  the contents of [Hello'] with a [Byte.zero] appended at the end.
-- 리스트 [Hello']의 어떤 원소도 [Byte.zero]와 같지 않다. 메모리 주소 [p]에는 6바이트 배열이 있고,
-- 그 내용은 [Hello']의 끝에 [Byte.zero]를 덧붙인 값이다.
-- 
--  Sometimes we know that there is a null-terminated string inside an  array of
--  length [n].  That is, there are [k] nonnull characters (where [k<n]),
--  followed by a null character, followed by [n-(k+1)] uninitialized (or
--  don't-care) characters.  We represent this with the [cstringn] predicate. *)
-- 길이 [n]인 배열 안에 널 종료 문자열이 들어 있다고 아는 경우도 있다. 널이 아닌 문자 [k]개([k<n]),
-- 이어서 널 문자 하나가 오고, 뒤의 [n-(k+1)]개 문자는 초기화되지 않았거나 값이 무엇이든 상관없다.
-- 이런 상태를 [cstringn] 술어로 표현한다.
-- Print cstringn. (* =
--  fun {CS : compspecs} (sh : Share.t) (s : list byte) (n : Z) (p : val) =>
--  !! (~ In Byte.zero s) &&
--  data_at sh (tarray tschar n)
--   (map Vbyte (s ++ [Byte.zero]) ++
--    Zrepeat Vundef (n - (Zlength s + 1))) p *)
-- 
-- Check (cstringn Tsh Hello' 10 p). (* : mpred *)
-- 
-- End StringDemo.
-- 
-- (* ################################################################# *)
-- (** * Reasoning about the contents of C strings *)
-- * C 문자열의 내용 추론하기
-- 
-- (** In separation logic proofs about C strings, we often find
--   proof goals similar to the one exemplified by this lemma: *)
-- C 문자열에 대한 분리 논리 증명에서는 종종 아래 보조정리와 비슷한 목표를 만난다.
-- Lemma demonstrate_cstring1:
--  forall i contents
--    (H:  ~ In Byte.zero contents)
--    (H0: Znth i (contents ++ [Byte.zero]) <> Byte.zero)
--    (H1: 0 <= i <= Zlength contents),
--    0 <= i + 1 < Zlength (contents ++ [Byte.zero]).
-- Proof.
-- intros.
-- (**
--    A null-terminated string is an array of characters with three parts:
-- 널 종료 문자열을 담은 문자 배열은 세 부분으로 나눌 수 있다.
--    - The contents of the string, none of which is the '\0' character;
-- - 문자열의 실제 내용이다. 어느 문자도 '\0'이 아니다.
--    - The null termination character, equal to Byte.zero;
-- - 문자열의 끝을 표시하는 널 문자로, 값은 Byte.zero다.
--    - the remaining garbage in the array, after the null.
--    When processing a string, you should maintain three kinds of
--    assumptions above the line:
-- - 널 문자 뒤에 남은 배열의 나머지 값이다. 문자열을 처리할 때는 구분선 위에 다음 세 종류의 가정을
-- 유지하자.
--   - Hypothesis [H] above the line says that none of the
--   contents is the null character;
-- - 가정 [H]는 문자열 내용에 널 문자가 없다는 뜻이다.
--   - Hypothesis [H0] typically comes from a loop test, [s[i]!=0]
--   - [H1] typically comes from a loop invariant:  suppose a
--   a loop iteration variable [_i] (with value [i])
--   is traversing the array.  We expect that loop to go up to but
--   no farther than the null character, that is, one past the contents.
-- - [H1]은 보통 루프 불변식에서 얻는다. 값이 [i]인 루프 변수 [_i]가 배열을 순회한다고 하자. 이
-- 변수는 문자열 내용 바로 다음에 있는 널 문자까지는 갈 수 있지만 그 뒤로는 넘어가지 않아야 한다.
-- 
--   The [cstring] tactic processes all three of these hypotheses to conclude
--   that [i < Zlength contents]. *)
-- [cstring] 전술은 이 세 가정을 처리해 [i < Zlength contents]라는 결론을 얻는다.
-- assert (H7: i < Zlength contents) by cstring.
-- 
-- (** But actually, [cstring] tactic will prove any rep_lia consequence
--    of that fact.  For example: *)
-- [cstring] 전술이 증명할 수 있는 것은 이 부등식만이 아니다. 이 부등식으로부터 rep_lia가 유도할 수
-- 있는 결과도 증명한다. 예를 보자.
-- clear H7.
-- autorewrite with sublist.
-- cstring.
-- Qed.
-- 
-- (** Here is another demonstration.  When your loop on the string
--    contents reaches the end, the loop test [s[i]!=0] is false, so
--    therefore [s[i]=0]. *)
-- 또 다른 예를 보자. 문자열을 순회하는 루프가 끝에 도달하면 검사 조건 [s[i]!=0]이 거짓이므로
-- [s[i]=0]이다.
-- Lemma demonstrate_cstring2:
--  forall i contents
--    (H: ~ In Byte.zero contents)
--    (H0: Znth i (contents ++ [Byte.zero]) = Byte.zero)
--    (H1: 0 <= i <= Zlength contents),
--    i = Zlength contents.
-- Proof.
-- intros.
-- (** Hypothesis [H0] expresses that the loop test determined [s[i]=0].
--    The [cstring] can then prove that [i = Zlength contents].  *)
-- cstring.
-- Qed.
-- 
-- (* ################################################################# *)
-- (** * Function specs *)
-- * 함수 명세
-- 
-- (** [strlen(s)] returns the length of the string [s]. *)
-- [strlen(s)]는 문자열 [s]의 길이를 반환한다.
-- Definition strlen_spec :=
--  DECLARE _strlen
--   WITH sh: share, s : list byte, str: val
--   PRE [ tptr tschar ]
--     PROP (readable_share sh)
--     PARAMS (str)
--     SEP (cstring sh s str)
--   POST [ size_t ]
--     PROP ()
--     RETURN (Vptrofs (Ptrofs.repr (Zlength s)))
--     SEP (cstring sh s str).
-- 
-- (* ================================================================= *)
-- (** ** A digression about size_t
-- ** 보충 설명: size_t
-- 
--     Vptrofs?  Ptrofs.repr?  What's that?
-- Vptrofs? Ptrofs.repr? 이 이름들은 무엇을 뜻할까?
-- 
--   Programmers use [size_t] when writing C programs that are
--   portable to 64-bit and 32-bit installations; this typedef stands for
--   whatever size of unsigned (long) integer is the same size as a pointer.
--   In Verifiable C, size_t is the corresponding C unsigned type: *)
-- 32비트와 64비트 환경에서 모두 동작하는 C 프로그램을 작성할 때는 [size_t]를 사용한다. 이
-- typedef는 포인터와 크기가 같은 부호 없는 정수 타입을 나타내며, 환경에 따라 unsigned int나
-- unsigned long이 된다. Verifiable C에서도 size_t는 그에 대응하는 C의 부호 없는 타입이다.
-- Print size_t.
-- (*   = if Archi.ptr64
--          then Tlong Unsigned noattr
--          else Tint I32 Unsigned noattr
-- 
--     Then, in the RETURN clause, instead of returning the value
--     [Vlong (Int64.repr (Zlength s))] or  [Vint (Int.repr (Zlength s))],
--    which would not be portable, we use Vptrofs, which stands
--    for either Vlong or Vint, depending: *)
-- RETURN 절에서 [Vlong (Int64.repr (Zlength s))]나 [Vint (Int.repr (Zlength s))]를 직접 반환하면
-- 이식성이 없다. 그 대신 환경에 따라 Vlong 또는 Vint가 되는 Vptrofs를 쓴다.
-- Print Vptrofs.
-- (*  =  fun n : ptrofs =>
--           if Archi.ptr64
--           then Vlong (Ptrofs.to_int64 n)
--           else Vint (Ptrofs.to_int n)
-- 
--     The unpronounceable "ptrofs" stands for "pointer offset".
--     It's a CompCert thing.  Don't ask.
--     The argument of Vptrofs is a [ptrofs], that is [Ptrofs.int].
--     The module Ptrofs is isomorphic to Int64 in a 64-bit configuration,
--     and isomorphic to Int in a 32-bit configuration.  Isomorphic,
--     but not identical; there are lemmas relating them: *)
-- 읽기도 어려운 ptrofs는 pointer offset, 즉 포인터 오프셋의 약자다. CompCert에서 쓰는 이름이니
-- 깊이 따지지는 말자. Vptrofs의 인자는 [ptrofs], 곧 [Ptrofs.int]다. Ptrofs 모듈은 64비트
-- 설정에서는 Int64와, 32비트 설정에서는 Int와 동형이다. 동형이지만 같은 모듈은 아니므로 둘을
-- 연결하는 보조정리들이 있다.
-- Search Ptrofs.int Int64.int.
-- Search Ptrofs.int Int.int.
-- (**  VST-Floyd has proof automation tactics that try to help you
--       by applying these lemmas where appropriate.  For example,
--       in the proofs in this chapter, you don't have to do much
--       special to deal with the Vptrofs.  *)
-- VST-Floyd의 증명 자동화 전술은 적절할 때 이런 보조정리들을 적용해 준다. 예를 들어 이번 장의
-- 증명에서는 Vptrofs를 처리하기 위해 별도로 할 일이 많지 않다.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** End of digression about size_t *)
-- *** size_t에 대한 보충 설명 끝
-- 
-- (** [strcpy(dest,src)] copies the string [src] to the array [dest]. *)
-- [strcpy(dest,src)]는 문자열 [src]를 배열 [dest]에 복사한다.
-- Definition strcpy_spec :=
--  DECLARE _strcpy
--   WITH wsh: share, rsh: share, dest : val, n : Z, src : val, s : list byte
--   PRE [ tptr tschar, tptr tschar ]
--     PROP (writable_share wsh; readable_share rsh; Zlength s < n)
--     PARAMS (dest; src)
--     SEP (data_at_ wsh (tarray tschar n) dest; cstring rsh s src)
--   POST [ tptr tschar ]
--     PROP ()
--     RETURN (dest)
--     SEP (cstringn wsh s n dest; cstring rsh s src).
-- 
-- (** [strcmp(s1,s2)] compares strings s1 and s2 for lexicographic
--   order.  This funspec is an underspecification of the actual
--   behavior, in that it specifies equality testing only. *)
-- [strcmp(s1,s2)]는 문자열 s1과 s2의 사전식 순서를 비교한다. 여기서의 함수 명세는 실제 동작 가운데
-- 두 문자열이 같은지 판별하는 성질만 기술한다.
-- Definition strcmp_spec :=
--  DECLARE _strcmp
--   WITH sh1: share, sh2: share, str1 : val, s1 : list byte, str2 : val,
--        s2 : list byte
--   PRE [ tptr tschar, tptr tschar ]
--     PROP (readable_share sh1; readable_share sh2)
--     PARAMS (str1; str2)
--     SEP (cstring sh1 s1 str1; cstring sh2 s2 str2)
--   POST [ tint ]
--    EX i : int,
--     PROP (if Int.eq_dec i Int.zero then s1 = s2 else s1 <> s2)
--     RETURN (Vint i)
--     SEP (cstring sh1 s1 str1; cstring sh2 s2 str2).
-- 
-- Definition Gprog : funspecs := [ strlen_spec; strcpy_spec; strcmp_spec ].
-- 
-- (* ################################################################# *)
-- (** * Proof of the [strlen] function *)
-- * [strlen] 함수의 증명
-- 
-- (** **** Exercise: 2 stars, standard (body_strlen) *)
-- **** 연습문제: 별 2개, 표준 (body_strlen)
-- Lemma body_strlen: semax_body Vprog Gprog f_strlen strlen_spec.
-- Proof.
-- start_function.
-- (** Look at the proof goal below the line.  We have the assertion,
-- 구분선 아래의 증명 목표를 보자. 다음과 같은 단언이 있다.
-- 
--   PROP ( )  LOCAL (temp _str str)  SEP (cstring sh s str))
-- 
--  When proving things about a string-manipulating function, the
--   first decision is:  Does this function treat the string _abstractly_
--   or does it subscript the array and look at the individual characters?
-- 문자열을 다루는 함수에 대해 증명할 때는 먼저 이 함수가 문자열을 추상적으로 다루는지, 배열을
-- 인덱싱해 개별 문자를 살펴보는지 판단해야 한다.
--   - If abstract, then we should _not_ unfold the definition [cstring].
-- - 문자열을 추상적으로 다룬다면 [cstring]의 정의를 펼치지 않는다.
--   - If we subscript the array directly, we _must_ unfold [cstring].
--   Since this [strlen] function does access the array contents, we
--   start by unfolding [cstring].*)
-- - 배열을 직접 인덱싱한다면 [cstring]을 펼쳐야 한다. 이 [strlen] 함수는 배열 원소에 접근하므로
-- [cstring]을 펼치는 것부터 시작한다.
-- unfold cstring in *.
-- (** Now, we have a [Prop]osition  [~ In Byte.zero s] in the [SEP]
--     clause of our assertion; we can move it above the line by [Intros]. *)
-- 이제 단언의 [SEP] 절에 [Prop]에 속하는 명제 [~ In Byte.zero s]가 있다. [Intros]를 써서 이 명제를
-- 구분선 위로 옮길 수 있다.
-- Intros.
-- forward. (* i=0; *)
-- 
-- (** Now we are at a for-loop.  Unlike a simple while-loop, a for-loop may:
-- 이제 for 루프에 도달했다. 단순한 while 루프와 달리 for 루프에서는 다음 명령이 등장할 수 있다.
--  - [break;] (prematurely terminate the loop)
-- - [break;]는 루프를 중간에 끝낸다.
--  - [continue;] (prematurely terminate the body, skipping to the increment)
--  So therefore the simple Hoare-logic _while_ rule is not always applicable.
--  The general form of Verifiable C's loop tactic is:
-- - [continue;]는 현재 반복의 본문을 중간에 끝내고 증감식으로 건너뛴다. 그러므로 간단한 호어
-- 논리의 while 규칙을 항상 적용할 수 있는 것은 아니다. Verifiable C가 제공하는 루프 전술의
-- 일반형은 다음과 같다.
-- 
--   forward_loop Inv1  continue: Inv2 break: Inv3
-- 
--  where [Inv1] is the invariant that holds right before the loop test,
--  [Inv2] is the invariant that holds right before the increment, and
--  [Inv3] is the postcondition of the loop.
-- [Inv1]은 루프 조건 검사 직전에 성립하는 불변식이고, [Inv2]는 증감식 실행 직전에 성립하는
-- 불변식이다. [Inv3]은 루프의 사후조건이다.
-- 
--  Providing  [continue: Inv2] is optional, as is [break: Inv3].
--  In many cases the [forward_loop] tactic can figure out that the [continue:]
--  invariant is not needed (if the loop doesn't contain a [continue] statement),
--  or the [break:] postcondition is not needed (if there's no [break]
--  statement, or if there are no commands after the loop).
-- [continue: Inv2]와 [break: Inv3]는 모두 생략할 수 있다. 루프 안에 [continue] 문이 없으면
-- [forward_loop]가 [continue:] 불변식이 필요 없다고 알아내는 경우가 많다. [break] 문이 없거나 루프
-- 다음에 실행할 명령이 없을 때도 [break:] 사후조건을 생략할 수 있다고 판단할 수 있다.
-- 
--   So let's try this loop with only a single loop invariant: *)
-- 이 루프에서는 불변식 하나만으로 시도해 보자.
-- forward_loop  (EX i : Z,
--   PROP (0 <= i < Zlength s + 1)
--   LOCAL (temp _str str; temp _i (Vptrofs (Ptrofs.repr i)))
--   SEP (data_at sh (tarray tschar (Zlength s + 1))
--           (map Vbyte (s ++ [Byte.zero])) str)).
-- (** Look at the [LOCAL] clause that binds [temp _i] to the value
--    [Vptrofs (Ptrofs.repr i)].  What is that?  The answer is,
--    in reasoning about C programs, we need:
-- [LOCAL] 절이 [temp _i]를 [Vptrofs (Ptrofs.repr i)] 값에 대응시키는 부분을 보자. 이 값은
-- 무엇일까? C 프로그램을 추론하려면 다음 타입들이 필요하다.
--   - 8-bit integers, [Byte.int] or simply [byte]
-- - 8비트 정수인 [Byte.int], 또는 줄여서 [byte]
--   - 32-bit integers, [Int.int] or simply [int]
-- - 32비트 정수인 [Int.int], 또는 줄여서 [int]
--   - 64-bit integers, [Int64.int]
--   But there is also the concept expressed in C as [size_t], that is,
--   _The integer type with the same number of bits as a pointer_.
--   In this might be the same as 32-bit int, or it might be the same
--   as 64-bit int.
-- - 64비트 정수인 [Int64.int]. 이 밖에 C에는 포인터와 비트 수가 같은 정수 타입 [size_t]가 있다.
-- 환경에 따라 32비트 정수일 수도, 64비트 정수일 수도 있다.
-- 
--   So, just as CompCert has the [Int] module for reasoning about 32-bit
--   integers and the Int64 module for 64-bit integers, it has also
--   the [Ptrofs] module for reasoning about _pointer offsets_.  [Ptrofs]
--   is isomorphic to (but not identical to) either [Int64] or [Int],
--   depending on the boolean value [Archi.ptr64]. *)
-- 그래서 CompCert에는 32비트 정수용 [Int] 모듈과 64비트 정수용 Int64 모듈처럼 포인터 오프셋용
-- [Ptrofs] 모듈도 있다. [Ptrofs]는 불리언 값 [Archi.ptr64]에 따라 [Int64] 또는 [Int]와 동형이지만,
-- 이들과 동일한 모듈은 아니다.
-- 
-- Compute Archi.ptr64. (* = false : bool *)
-- 
-- (** If this computes [false], then this installation of Verifiable C is
--  configured for 32-bit pointers; if [true], then this Verifiable C is
--  configured for 64-bit.  But either way, to turn a [Ptrofs.int] value into a
--  CompCert [val], we have [Vptrofs]. And -- just as we can write C programs
--  that are portable to 32-bit or 64-bit pointers using [size_t], we can write
--  proofs scripts portable by using [Ptrofs].  *)
-- 이 값이 [false]이면 현재 Verifiable C는 32비트 포인터용으로 설정되어 있고, [true]이면
-- 64비트용이다. 어느 쪽이든 [Ptrofs.int] 값을 CompCert의 [val]로 바꾸려면 [Vptrofs]를 사용한다.
-- [size_t]로 32비트와 64비트 포인터 모두에 이식 가능한 C 코드를 작성하듯이, [Ptrofs]를 쓰면 증명
-- 스크립트도 이식할 수 있다.
-- Print Vptrofs. (* =
--  fun n : ptrofs =>
--    if Archi.ptr64 then Vlong (Ptrofs.to_int64 n)
--                   else Vint (Ptrofs.to_int n)
--      : ptrofs -> val
-- 
--     And therefore, [_i] is a C variable of type [size_t],
--   [i] is a Rocq variable of type [Z], and and [Vptrofs (Ptrofs.repr i)]
--   is a CompCert [val] that _represents_ [i] as a [val]. *)
-- 따라서 [_i]는 [size_t] 타입의 C 변수이고 [i]는 [Z] 타입의 Rocq 변수다. [Vptrofs (Ptrofs.repr i)]는
-- [i]를 CompCert의 [val]로 표현한 값이다.
-- 
-- assert (Example: Archi.ptr64=false ->
--           forall n, Vptrofs (Ptrofs.repr n) = Vint (Int.repr n)). {
--  intro Hx; try discriminate Hx. (* in case Archi.ptr64 = true *)
--   (* In a 32-bit C system: *)
-- 32비트 C 시스템에서는 다음과 같다.
-- all:  intros.
-- all:  hint.
-- all:  autorewrite with norm.
-- all:  auto.
-- } clear Example.
-- 
-- (** Now it's time to prove all the subgoals of [forward_loop]. *)
-- 이제 [forward_loop]가 남긴 하위 목표를 모두 증명하자.
-- * (* Prove the precondition entails the loop invariant *)
-- 사전조건에서 루프 불변식이 따라옴을 증명한다.
-- (* FILL IN HERE *) admit.
-- * (* Prove the loop body preserves the invariant *)
-- 루프 본문이 불변식을 보존함을 증명한다.
-- (* FILL IN HERE *) admit.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Proof of the [strcpy] function *)
-- * [strcpy] 함수의 증명
-- 
-- (** **** Exercise: 2 stars, standard (strcpy_then_clause)
-- **** 연습문제: 별 2개, 표준 (strcpy_then_clause)
-- 
--     The next lemma, or some variation of it, will be useful in the proof of
--  the [strcpy] function (in the _then_ clause of the _if_ statement). *)
-- 다음 보조정리 또는 조금 변형한 정리는 [strcpy] 함수를 증명할 때 if 문의 then 분기에서 유용하다.
-- Lemma strcpy_then_clause:
--   forall (wsh: share) (dest: val) (n: Z) (s: list byte),
--   Zlength s < n ->
--   ~ In Byte.zero s ->
--     data_at wsh (tarray tschar n)
--       (map Vbyte (sublist 0 (Zlength s) s) ++
--        upd_Znth 0 (Zrepeat Vundef (n - Zlength s))
--          (Vint (Int.repr (Byte.signed (Znth (Zlength s) (s ++ [Byte.zero]))))))
--       dest
--   |-- data_at wsh (tarray tschar n)
--         (map Vbyte (s ++ [Byte.zero]) ++
--              Zrepeat Vundef (n - (Zlength s + 1)))
--         dest.
-- Proof.
-- intros.
-- apply derives_refl'.
-- f_equal.
-- Check Zrepeat_app.  (* Hint: this lemma will be useful. *)
-- 힌트: 이 보조정리가 도움이 된다.
-- Check upd_Znth_app1.     (* Hint: this lemma will be useful. *)
-- 힌트: 이 보조정리가 도움이 된다.
-- Check app_Znth2.         (* Hint: this lemma will be useful. *)
-- 힌트: 이 보조정리가 도움이 된다.
-- Check Znth_0_cons.       (* Hint: this lemma will be useful. *)
-- 힌트: 이 보조정리가 도움이 된다.
-- (* Other useful lemmas will be map_app, app_assoc *)
-- map_app과 app_assoc도 유용하다.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (strcpy_else_clause) *)
-- **** 연습문제: 별 2개, 표준 (strcpy_else_clause)
-- Lemma strcpy_else_clause: forall wsh dest n s i,
--   Zlength s < n ->
--   ~ In Byte.zero s ->
--   0 <= i < Zlength s + 1 ->
--   Znth i (s ++ [Byte.zero]) <> Byte.zero ->
--      data_at wsh (tarray tschar n)
--       (upd_Znth i (map Vbyte (sublist 0 i s)
--                        ++ Zrepeat Vundef (n - i))
--              (Vint (Int.repr (Byte.signed (Znth i (s ++ [Byte.zero])))))) dest
--   |-- data_at wsh (tarray tschar n)
--       (map Vbyte (sublist 0 (i + 1) s)
--            ++ Zrepeat Vundef (n - (i + 1))) dest.
-- Proof.
-- intros.
-- apply derives_refl'.
-- f_equal.
-- (** Useful lemmas here will be: upd_Znth_app2, sublist_split,
-- repeat_app', app_Znth1, map_app, app_assoc, sublist_len_1. *)
-- 여기서 유용한 보조정리는 upd_Znth_app2, sublist_split, repeat_app', app_Znth1, map_app,
-- app_assoc, sublist_len_1이다.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** data_at is not injective!
-- ** data_at은 단사 함수가 아니다!
-- 
--     The [Vundef] value means _uninitialized_ or _undefined_ or
--    _defined but don't care_.  Consider this lemma: *)
-- [Vundef]는 초기화되지 않았거나 정의되지 않은 값, 또는 정의되어 있어도 구체적인 값은 상관없는
-- 경우를 나타낸다. 다음 보조정리를 보자.
-- Lemma data_at_Vundef_example:
--   forall i n sh p,
--     0 <= i < n ->
--   data_at sh (tarray tschar n)
--           (Zrepeat (Vbyte Byte.zero) (i+1)
--              ++ Zrepeat Vundef (n-(i+1))) p
--  |--
--   data_at sh (tarray tschar n)
--           (Zrepeat (Vbyte Byte.zero) i
--              ++ Zrepeat Vundef (n-i)) p.
-- Proof.
-- intros.
-- 
-- (** The proof goal means: If cells [0 <= j < i+1] are zero and cells
--    [i+1 <= j < n] are don't care, that implies the weaker statement that
--    cells [0 <= j < i] are zero and cells [i <= j < n] are don't-care.
-- 목표의 뜻은 이렇다. [0 <= j < i+1]인 셀은 0이고 [i+1 <= j < n]인 셀은 값이 무엇이든 상관없다면,
-- 더 약한 명제도 성립한다. 즉, [0 <= j < i]인 셀은 0이고 [i <= j < n]인 셀은 값이 무엇이든
-- 상관없다.
-- 
--    Now, let's try to prove it using the same technique as in
--    [strcpy_then_clause]: *)
-- [strcpy_then_clause]에서 사용한 방법으로 이를 증명해 보자.
-- apply derives_refl'.
-- f_equal.
-- rewrite <- Zrepeat_app by lia.
-- replace (n-i) with (1 + (n-(i+1))) by lia.
-- rewrite <- Zrepeat_app by lia.
-- rewrite !app_assoc.
-- f_equal.
-- f_equal.
-- (** Oops!  The current proof goal is False!  The problem was
-- that we should not have applied [derives_refl']. *)
-- 그런데 현재 증명 목표가 False다! [derives_refl']를 적용한 것이 문제였다.
-- Abort.
-- 
-- Lemma data_at_Vundef_example:
--   forall i n sh p,
--     0 <= i < n ->
--   data_at sh (tarray tschar n)
--           (Zrepeat (Vbyte Byte.zero) (i+1)
--              ++ Zrepeat Vundef (n-(i+1))) p
--  |--
--   data_at sh (tarray tschar n)
--           (Zrepeat (Vbyte Byte.zero) i
--              ++ Zrepeat Vundef (n-i) ) p.
-- Proof.
-- intros.
-- rewrite <- Zrepeat_app by lia.
-- replace (n-i) with (1 + (n-(i+1))) by lia.
-- rewrite <- Zrepeat_app by lia.
-- rewrite <- !app_assoc.
-- Check split2_data_at_Tarray_app.
-- (*  forall (cs : compspecs) (mid n : Z) (sh : Share.t)
--     (t : type) (v1 v2 : list (reptype t)) (p : val),
--   Zlength v1 = mid ->
--   Zlength v2 = n - mid ->
--   data_at sh (tarray t n) (v1 ++ v2) p =
--   data_at sh (tarray t mid) v1 p *
--   data_at sh (tarray t (n - mid)) v2
--     (field_address0 (tarray t n) [ArraySubsc mid] p)
-- *)
-- rewrite (split2_data_at_Tarray_app i) by list_solve.
-- rewrite (split2_data_at_Tarray_app 1) by list_solve.
-- rewrite (split2_data_at_Tarray_app i) by list_solve.
-- rewrite (split2_data_at_Tarray_app 1) by list_solve.
-- cancel.
-- Qed.
-- 
-- (** Why did that work?  Let's look at a simpler example. *)
-- 이번 방법은 왜 통했을까? 좀 더 간단한 예를 보자.
-- 
-- Lemma cancel_example:
--  forall sh i j p q,
--    data_at sh tint (Vint i) p * data_at sh tint (Vint j) q
--  |-- data_at sh tint (Vint i) p * data_at sh tint (Vundef) q.
-- Proof.
-- intros.
-- (** Uncomment the following line, and notice that it solves the goal. *)
-- 다음 줄의 주석을 풀어 실제로 목표가 해결되는지 확인하자.
-- (* cancel.
-- 
--     [cancel] breaks this into two subgoals: *)
-- [cancel]은 이 목표를 두 개의 하위 목표로 나눈다.
-- apply sepcon_derives.
-- -
-- (** In the first subgoal, we use the fact that |-- is reflexive *)
-- 첫 번째 목표에서는 |--의 반사성을 사용한다.
-- apply derives_refl.
-- -
-- (** In the second subgoal, we use the fact that _any_ value
--   implies a Vundef, or more generally, _any_ value implies
--   [default_val t] for any CompCert type t. *)
-- 두 번째 목표에서는 어떤 값에서든 Vundef가 따라온다는 성질을 이용한다. 일반화하면 CompCert의 어떤
-- 타입 t에 대해서도 모든 값에서 [default_val t]가 따라온다.
-- apply stronger_default_val.
-- Qed.
-- 
-- (** The moral of the story is:  When proving
-- 따라서 다음과 같은 함의를 증명할 때는
-- 
--    data_at sh t a p |-- data_at sh t b p
-- 
--    if (a=b) you can simplify the goal using
-- (a=b)인 경우 다음 방법으로 목표를 단순화할 수 있다.
-- 
--    apply derives_refl'; f_equal.
-- 
--    but if a is strictly more defined than b, then derives_refl' is not appropriate. *)
-- 하지만 a가 b보다 엄밀히 더 많은 값 정보를 담고 있다면 derives_refl'를 적용하는 것은 적절하지
-- 않다.
-- 
-- (** **** Exercise: 3 stars, standard (body_strcpy) *)
-- **** 연습문제: 별 3개, 표준 (body_strcpy)
-- Lemma body_strcpy: semax_body Vprog Gprog f_strcpy strcpy_spec.
-- Proof.
-- start_function.
-- (** Because this function subscripts the strings, it does _not_
--   treat the strings abstractly, we must unfold [cstring] and [cstringn]. *)
-- 이 함수는 문자열을 추상적으로 다루지 않고 인덱스로 원소에 접근하므로 [cstring]과 [cstringn]을
-- 펼쳐야 한다.
-- unfold cstring,cstringn in *.
-- forward.
-- Intros.
-- forward_loop (EX i : Z,
--   PROP (0 <= i < Zlength s + 1)
--   LOCAL (temp _i (Vptrofs (Ptrofs.repr i)); temp _dest dest; temp _src src)
--   SEP (data_at wsh (tarray tschar n)
--         (map Vbyte (sublist 0 i s) ++ Zrepeat Vundef (n - i)) dest;
--        data_at rsh (tarray tschar (Zlength s + 1)) (map Vbyte (s ++ [Byte.zero])) src)).
-- + (* Prove the precondition implies the loop invariant *)
-- 사전조건에서 루프 불변식이 따라옴을 증명한다.
-- (* FILL IN HERE *) admit.
-- + (* Prove the loop body
-- 루프 본문을 증명한다.
-- 
--     In the [then] clause of this proof, you may reach a proof goal similar to
--  Lemma strcpy_then_clause, but not identical.  In that case you may want to
--  use the same proof techniques you used in that exercise.  Ditto for the else
--  clause, and strcpy_else_clause. *)
-- 이 증명의 [then] 분기에서는 보조정리 strcpy_then_clause와 비슷하지만 완전히 같지는 않은 목표가
-- 나올 수 있다. 그런 경우 해당 연습문제에서 사용한 증명 기법을 적용해 보자. else 분기에서도
-- strcpy_else_clause의 증명 방법을 활용할 수 있다.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (example_call_strcpy)
-- **** 연습문제: 별 3개, 표준 (example_call_strcpy)
-- 
--     Prove the correctness of a function that calls [strcpy].
-- [strcpy]를 호출하는 함수의 정확성을 증명하자.
-- 
--   int example_call_strcpy(void) {
--     char buf[10];
--     strcpy(buf,"Hello");
--     return buf[0];
--   }
-- *)
-- 
-- Definition stringlit_1_contents := Hello' ++ [Byte.zero].
-- 
-- Definition example_call_strcpy_spec :=
--  DECLARE _example_call_strcpy
--   WITH gv: globals
--   PRE [  ]
--     PROP ()
--     PARAMS() GLOBALS (gv)
--     SEP (cstring Ews Hello' (gv ___stringlit_1))
--   POST [ tint ]
--     PROP ()
--     RETURN (Vint (Int.repr (Z.of_N (Ascii.N_of_ascii "H"%char))))
--     SEP (cstring Ews Hello' (gv ___stringlit_1)).
-- 
-- Lemma body_example_call_strcpy: semax_body Vprog Gprog
--          f_example_call_strcpy example_call_strcpy_spec.
-- Proof.
-- start_function.
-- (** This proof is fairly straightforward.  First, figure out what WITH
--  witness to give for forward_call.  Hint: look at the SEP clause of the
--  precondition of strcpy_spec, and see how the [data_at] and [cstring]
--  conjuncts must match your current assertion.
-- 이 증명은 비교적 단순하다. 먼저 forward_call의 WITH 증거로 어떤 값을 넘겨야 할지 찾아보자.
-- strcpy_spec의 사전조건에서 SEP 절을 보고, [data_at]과 [cstring] 항이 현재 단언의 어느 부분과
-- 일치해야 하는지 살피면 된다.
-- 
--  Second, after the forward_call, don't forget to unfold [cstringn]; this is
--  necessary because after the call we subscript the [_buf] array directly. *)
-- 다음으로 forward_call 뒤에는 [cstringn]을 펼쳐야 한다. 호출 뒤에 [_buf] 배열을 직접 인덱싱하기
-- 때문이다.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 4 stars, standard, optional (body_strcmp) *)
-- **** 연습문제: 별 4개, 표준, 선택 (body_strcmp)
-- Lemma body_strcmp: semax_body Vprog Gprog f_strcmp strcmp_spec.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* 2026-08-24 10:27 *)

namespace VC.Verif_strlib

abbrev Bytes := List UInt8

def string_to_list_byte (s : String) : Bytes := s.toUTF8.data.toList
def Hello := "Hello"
def Hello' := string_to_list_byte Hello

def cstring (s buffer : Bytes) : Prop := 0 ∉ s ∧ buffer = s ++ [0]

def strlen : Bytes → Option Nat
  | [] => none
  | b :: tail => if b = 0 then some 0 else (strlen tail).map Nat.succ

theorem strlen_spec (s : Bytes) (valid : 0 ∉ s) : strlen (s ++ [0]) = some s.length := by
  induction s with
  | nil => rfl
  | cons x xs ih =>
    have hx : x ≠ 0 := fun eq => valid (by simp [eq])
    have ht : 0 ∉ xs := fun hm => valid (List.mem_cons_of_mem _ hm)
    simp [strlen, hx, ih ht]

def strcpy : Bytes → Bytes → Option Bytes
  | [], _ | _, [] => none
  | b :: src, _ :: dst =>
    if b = 0 then some (0 :: dst) else (strcpy src dst).map (b :: ·)

def strcmp : Bytes → Bytes → Option Int
  | a :: xs, b :: ys =>
    if a = b then (if a = 0 then some 0 else strcmp xs ys)
    else if VC.Hashfun.signedByte a < VC.Hashfun.signedByte b then some (-1) else some 1
  | _, _ => none

theorem strcmp_refl (s : Bytes) : strcmp (s ++ [0]) (s ++ [0]) = some 0 := by
  induction s with
  | nil => rfl
  | cons b bs ih => by_cases h : b = 0 <;> simp [strcmp, h, ih]

def stringlit_1_contents := Hello' ++ [0]

end VC.Verif_strlib


namespace VC.Verif_strlib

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

end VC.Verif_strlib


namespace VC.Verif_strlib

/-- 반환값이 0인지 검사하면 두 문자열이 같은지 판정할 수 있다.
    유효한 C 문자열에서는 서로 다른 버퍼라도 같은 내용을 가질 수 있다. -/
theorem body_strcmp (s₁ s₂ src₁ src₂ : Bytes)
    (h₁ : cstring s₁ src₁) (h₂ : cstring s₂ src₂) :
    ∃ result : Int, strcmp src₁ src₂ = some result ∧ (result = 0 ↔ s₁ = s₂) := by sorry

theorem body_example_call_strcpy :
    ((strcpy stringlit_1_contents (List.replicate 10 0)).bind List.head?) = some 72 := by decide

end VC.Verif_strlib

namespace VC.Verif_strlib

abbrev ByteImage := List (Option UInt8)

/-- none은 아직 초기화되지 않은 바이트로, 저장된 값에 제약을 두지 않는다. -/
def byteImageRep : ByteImage → Bytes → Prop
  | [], [] => True
  | none :: rest, _ :: buffer => byteImageRep rest buffer
  | some b :: rest, c :: buffer => b = c ∧ byteImageRep rest buffer
  | _, _ => False

def copiedPrefix (s : Bytes) (i n : Nat) : ByteImage :=
  (s.take i).map some ++ List.replicate (n-i) none

theorem strcpy_then_clause (n : Nat) (s : Bytes) (capacity : s.length < n)
    (noZero : 0 ∉ s) :
    (copiedPrefix s s.length n).set s.length (some 0) =
      (s ++ [0]).map some ++ List.replicate (n - (s.length+1)) none := by sorry

theorem strcpy_else_clause (n : Nat) (s : Bytes) (i : Nat) (capacity : s.length < n)
    (noZero : 0 ∉ s) (inBounds : i < (s ++ [0]).length) (more : (s ++ [0])[i] ≠ 0) :
    (copiedPrefix s i n).set i (some (s ++ [0])[i]) = copiedPrefix s (i+1) n := by sorry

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

theorem data_at_Vundef_example (i n : Nat) (buf : Bytes) (hi : i < n) :
    byteImageRep (List.replicate (i+1) (some 0) ++ List.replicate (n-(i+1)) none) buf →
    byteImageRep (List.replicate i (some 0) ++ List.replicate (n-i) none) buf := by
  have hlen : n - i = (n-(i+1)) + 1 := by omega
  rw [hlen, List.replicate_succ (n := n - (i + 1))]
  simpa only [List.replicate_succ', List.append_assoc, List.singleton_append] using
    byteImageRep_forget (List.replicate i (some 0)) (List.replicate (n-(i+1)) none) 0 buf

end VC.Verif_strlib

namespace VC.Verif_strlib

theorem demonstrate_cstring1 (s : Bytes) (i : Nat) (_hz : 0 ∉ s) (bound : i ≤ s.length)
    (stillReading : (s ++ [0])[i]? ≠ some 0) : i + 1 < (s ++ [0]).length := by
  have hne : i ≠ s.length := by
    intro same
    subst i
    exact stillReading List.getElem?_concat_length
  simp only [List.length_append, List.length_cons, List.length_nil]
  omega

theorem demonstrate_cstring2 (s : Bytes) (i : Nat) (hz : 0 ∉ s) (bound : i ≤ s.length)
    (atEnd : (s ++ [0])[i]? = some 0) : i = s.length := by
  apply Classical.byContradiction
  intro h
  have hi : i < s.length := by omega
  have inside : s[i] = 0 := by simpa [List.getElem?_append, hi] using atEnd
  exact hz (List.mem_of_getElem inside)

end VC.Verif_strlib
