import SoftwareFoundation.«06_SLF».ch04_Himpl

namespace SLF.Triples

-- (** * Triples: Structural Reasoning Rules *)
-- * Triples: 구조적 추론 규칙
-- 
-- Set Implicit Arguments.
-- 
-- (** The file [LibSepReference.v] contains definitions that are essentially the
--     same as those from [Hprop.v] and [Himpl.v], but with one key difference:
--     [LibSepReference] makes the definition of Separation Logic operators opaque.
--     This chapter and the following ones import [LibSepReference.v] instead of
--     [Hprop.v] and [Himpl.v].
-- [LibSepReference.v]에는 [Hprop.v], [Himpl.v]와 본질적으로 같은 정의가 들어 있다. 중요한 차이
-- 하나는 [LibSepReference]에서 분리 논리 연산자의 정의를 불투명하게 만들었다는 점이다. 이 장부터는
-- [Hprop.v]와 [Himpl.v] 대신 [LibSepReference.v]를 불러온다.
-- 
--     As a result, we cannot unfold the definition of [hstar], [hpure], etc. any
--     more. To reason, we must instead use the introduction and elimination
--     lemmas, such as [hstar_intro] and [hstar_elim]. These lemmas enforce
--     abstraction, ensuring that the proofs do not depend on the particular choice
--     of the definitions used for constructing Separation Logic. For example, we
--     should not depend on whether [\[P]] is internally implemented as
--     [fun h => h = empty /\ P] or as [\exists (p:P), \[]]. *)
-- 이제는 [hstar]와 [hpure] 등의 정의를 펼칠 수 없다. 추론할 때는 [hstar_intro], [hstar_elim] 같은
-- 도입·제거 보조 정리를 사용해야 한다. 이처럼 추상화의 경계를 지키면 분리 논리를 구성할 때 어떤
-- 정의를 택했는지에 증명이 의존하지 않는다. 예를 들어 [\[P]]를 내부에서 [fun h => h = empty /\ P]로
-- 구현하든 [\exists (p:P), \[]]로 구현하든 증명은 달라지지 않아야 한다.
-- 
-- From SLF Require Export LibSepReference.
-- From SLF Require Basic.
-- 
-- (* ################################################################# *)
-- (** * First Pass *)
-- * 기본 내용
-- 
-- (** In chapter [Hprop], we formalized heap predicates, of type [hprop], and
--     several operators on them: [\[]], [\[P]], [p ~~> v], [H1 \* H2],
--     [Q1 \*+ H2], and [\exists x, H]. In chapter [Himpl], we formalized the
--     heap entailment relations [H1 ==> H2] and [Q1 ===> Q2]. The goal of the
--     present chapter and the next one is to formalize the definition of triples,
--     written [triple t H Q], and the reasoning rules of Separation Logic.
-- [Hprop] 장에서는 [hprop] 타입의 힙 술어와 그 연산자들 [\[]], [\[P]], [p ~~> v], [H1 \* H2],
-- [Q1 \*+ H2], [\exists x, H]를 형식화했다. [Himpl] 장에서는 힙 술어와 사후조건 사이의 함의 관계
-- [H1 ==> H2]와 [Q1 ===> Q2]를 형식화했다. 이 장과 다음 장에서는 [triple t H Q]로 적는 트리플의
-- 정의와 분리 논리의 추론 규칙을 형식화한다.
-- 
--     More precisely, the present chapter focuses on the definition of triples and
--     the proofs of the "structural rules", which are essential in particular for
--     implementing the tactics [xpull] and [xapp]. The structural rules include
--     the "frame rule", which lies at the heart of Separation Logic, as well as
--     the "consequence rule" and two "extraction rules", which admit similar
--     statements as in Hoare Logic. The reasoning rules concerned with term
--     constructs are discussed in the next chapter ([Rules]).
-- 이 장에서는 특히 트리플의 정의와 ‘구조 규칙’의 증명에 집중한다. 이 규칙들은 [xpull]과 [xapp]
-- 전술을 구현하는 데 꼭 필요하다. 그중에는 분리 논리의 핵심인 ‘프레임 규칙’, 그리고 호어 논리와
-- 비슷한 형태로 기술하는 ‘귀결 규칙’과 두 ‘추출 규칙’이 있다. 개별 항의 구문에 따른 추론 규칙은
-- 다음 장([Rules])에서 다룬다.
-- 
--     This chapter starts with a formalization of the syntax and the semantics of
--     the programming language we are using for examples. The semantics is
--     axiomatized using a variant of big-step semantics called "omni-big-step
--     semantics". This presentation is well suited for capturing safety and
--     termination in nondeterministic programming languages. Near the end of the
--     chapter, we explain how an omni-big-step semantics can be formally related
--     to a standard small-step semantics. *)
-- 먼저 예제에 사용할 프로그래밍 언어의 구문과 의미론을 형식화한다. 의미론은 큰걸음 의미론의 변형인
-- ‘옴니 큰걸음 의미론(omni-big-step semantics)’을 사용해 공리화한다. 이 방식은 비결정적 언어의
-- 안전성과 종료성을 나타내기에 적합하다. 이 장 끝에서는 옴니 큰걸음 의미론과 표준 작은걸음
-- 의미론이 어떻게 연결되는지 형식적으로 설명한다.
-- 
-- (** This chapter exploits a few additional TLC tactics to enable concise proofs.
--     Recall from chapter [Himpl] that [applys] is an enhanced version of
--     [eapply], which takes as argument a lemma or hypothesis, followed by a
--     variable number of arguments, which are fed to the lemma on a first-match
--     basis. For example, [applys L x y] is equivalent to
--     [eapply (L _ _ .. _ x _ _ .. _ _ y _ _ ..)] for an appropriate number of
--     underscore symbols.
-- 이 장에서는 증명을 간결하게 쓰기 위해 TLC 전술을 몇 가지 더 사용한다. [Himpl] 장에서 보았듯이
-- [applys]는 [eapply]를 확장한 전술이다. 보조 정리나 가설을 받고, 그 뒤로 필요한 수만큼 인자를
-- 받아 처음으로 들어맞는 자리부터 채운다. 예를 들어 [applys L x y]는 밑줄을 적절히 넣은
-- [eapply (L _ _ .. _ x _ _ .. _ _ y _ _ ..)]와 같다.
-- 
--     Likewise, the tactics [lets], [forwards], and [specializes] can be used to
--     instantiate a lemma or an existing hypothesis:
-- 비슷하게 [lets], [forwards], [specializes]로 보조 정리나 기존 가설의 인자에 값을 넣을 수 있다.
-- 
--     - [lets H: L x y] introduces an hypothesis named [H], whose statement
--       is the specialization of the lemma [L] on the arguments [x] and [y].
--       It is equivalent to [generalize (L _ _ .. _ x _ _ .. _ _ y); intros H],
--       for the appropriate number of underscore symbols.
-- - [lets H: L x y]는 보조 정리 [L]에 [x]와 [y]를 대입해 얻은 명제를 [H]라는 가설로 도입한다.
-- 밑줄을 적당한 개수만큼 넣은 [generalize (L _ _ .. _ x _ _ .. _ _ y); intros H]와 같다.
--     - [forwards H: L x y] is very similar to [lets], except that it attempts
--       to instantiate all arguments of [L]. It is equivalent to
--       [generalize (L _ _ .. _ x _ _ .. _ _ y _ _ .. _ _); intros H].
-- - [forwards H: L x y]는 [lets]와 비슷하지만 [L]의 모든 인자를 채우려고 한다.
-- [generalize (L _ _ .. _ x _ _ .. _ _ y _ _ .. _ _); intros H]와 같다.
--     - [specializes H x y] specializes an existing hypothesis [H] in place.
--       It is equivalent to [lets H2: H x y; clear H; rename H2 into H].
-- - [specializes H x y]는 기존 가설 [H]에 인자를 대입해 그 자리에서 바꾼다.
-- [lets H2: H x y; clear H; rename H2 into H]와 같다.
-- 
--     The reader will find many occurrences of these tactics in proofs and
--     solutions. However, exploiting these tactics is never required for solving
--     exercises. *)
-- 앞으로 증명과 풀이에서 이 전술들이 자주 등장한다. 하지만 연습문제를 풀 때 꼭 사용해야 하는 것은
-- 아니다.
-- 
-- (* ================================================================= *)
-- (** ** Formalized Syntax of the Programming Language *)
-- ** 프로그래밍 언어의 구문 형식화
-- 
-- (** In what follows, we present the formalization of the syntax of the
--     programming language. This material corresponds to a large subset of the
--     material from the file [LibSepReference]. Further on in this file, we will
--     want to refer to the definitions from [LibSepReference], to avoid having to
--     copy-paste all the construction of Separation Logic operators, which depend
--     on the type [heap] and therefore depend on the type [val] associated with
--     program values. Hence, we wrap the definitions of syntax presented below
--     inside a module. *)
-- 아래에서는 프로그래밍 언어 구문의 형식화를 살펴본다. [LibSepReference] 파일에 있는 내용의 상당
-- 부분과 겹친다. 이 파일의 뒷부분에서는 [LibSepReference]에 있는 정의를 사용할 예정이다. 분리 논리
-- 연산자는 [heap] 타입에 의존하고, [heap]은 다시 프로그램 값의 타입 [val]에 의존한다. 이 모든
-- 연산자의 구성을 복사하지 않아도 되도록 아래의 구문 정의는 별도 모듈 안에 둔다.
-- 
-- Module Syntax.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Values and Terms *)
-- *** 값과 항
-- 
-- (** The syntax of our example programming language is described using an
--     _abstract syntax tree_. Its presentation distiguishes between closed values
--     (i.e., values with no free variables inside) and terms. This presentation
--     simplifies the definition and evaluation of the substitution function.
--     Indeed, since values are always closed, the substitution function never
--     needs to traverse through values.
-- 예제 언어의 구문은 _추상 구문 트리_로 표현한다. 이때 닫힌 값, 즉 안에 자유 변수가 없는 값과 항을
-- 구별한다. 이렇게 하면 치환 함수의 정의와 계산이 간단해진다. 값은 언제나 닫혀 있으므로 치환할 때
-- 그 안을 순회할 필요가 없기 때문이다.
-- 
--     The grammar for values includes the unit value, booleans, integers,
--     locations, functions, recursive functions, and primitive operations. For
--     example, [val_int 3] denotes the integer value [3], while [val_fun x t]
--     denotes the function [fun x => t], and [val_fix f x t] denotes the function
--     [fix f x => t], which is written [let rec f x = t in f] in OCaml syntax.
-- 값의 문법에는 유닛값, 불리언, 정수, 주소, 함수, 재귀 함수, 기본 연산이 들어간다. 예를 들어
-- [val_int 3]은 정숫값 [3]을, [val_fun x t]는 함수 [fun x => t]를 나타낸다. [val_fix f x t]는
-- [fix f x => t]를 나타내며, OCaml 구문으로는 [let rec f x = t in f]에 해당한다.
-- 
--     For conciseness, we include just a few primitive operations: [val_ref],
--     [val_get], [val_set], and [val_free] for manipulating the mutable state,
--     [val_add] to illustrate a simple arithmetic operation, [val_div] to
--     illustrate a partial operation, and [val_rand] to illustrate nondeterminism.
-- 간결하게 설명하기 위해 기본 연산은 몇 개만 둔다. 가변 상태를 다루는 [val_ref], [val_get],
-- [val_set], [val_free], 간단한 산술 연산의 예인 [val_add], 일부 입력에만 정의되는 연산의 예인
-- [val_div], 비결정성의 예인 [val_rand]다.
--     *)
-- 
-- Inductive val : Type :=
--   | val_unit : val
--   | val_bool : bool -> val
--   | val_int : int -> val
--   | val_loc : loc -> val
--   | val_fun : var -> trm -> val
--   | val_fix : var -> var -> trm -> val
--   | val_ref : val
--   | val_get : val
--   | val_set : val
--   | val_free : val
--   | val_add : val
--   | val_div : val
--   | val_rand : val

open SLF.Hprop SLF.Himpl

inductive Prim where
  | alloc | get | set | free | add | div | rand
  | sub | mul | lt | le | gt | ptrAdd | allocBlock | deleteBlock | eqLoc | neLoc

mutual
  inductive Val where
    | unit | uninit | bool (b : Bool) | int (n : Int) | loc (p : Nat)
    | fn (x : String) (body : Term)
    | fix (f x : String) (body : Term)
    | prim (op : Prim)
  inductive Term where
    | val (v : Val) | var (x : String)
    | fn (x : String) (body : Term) | fix (f x : String) (body : Term)
    | app (f arg : Term) | seq (first next : Term)
    | letE (x : String) (rhs body : Term) | ite (cond yes no : Term)
end

abbrev State := Heap Val
abbrev Post := Val → HProp Val

-- 
-- (** The grammar for terms includes values, variables, function definitions,
--     recursive function definitions, function applications, sequences,
--     let-bindings, and conditionals. *)
-- 항의 문법에는 값, 변수, 함수 정의, 재귀 함수 정의, 함수 적용, 순차 실행, let 바인딩, 조건문이
-- 있다.
-- 
-- with trm : Type :=
--   | trm_val : val -> trm
--   | trm_var : var -> trm
--   | trm_fun : var -> trm -> trm
--   | trm_fix : var -> var -> trm -> trm
--   | trm_app : trm -> trm -> trm
--   | trm_seq : trm -> trm -> trm
--   | trm_let : var -> trm -> trm -> trm
--   | trm_if : trm -> trm -> trm -> trm.
-- 
-- (** Note that [trm_fun] and [trm_fix] denote functions that may feature free
--     variables, unlike [val_fun] and [val_fix], which denote closed values. More
--     concretely, in the term [trm_fun x t], the term [t] may refer to the
--     variable [x] or to other free variables. In contrast, in the term
--     [val_fun x t], the only free variable that [t] may have is [x].
-- [trm_fun]과 [trm_fix]는 자유 변수를 포함할 수 있는 함수를 나타내고, [val_fun]과 [val_fix]는 닫힌
-- 값을 나타낸다. 구체적으로 [trm_fun x t]의 본문 [t]는 [x] 외의 자유 변수를 참조할 수 있다. 반면
-- [val_fun x t]에서 [t]에 자유롭게 나타날 수 있는 변수는 [x]뿐이다.
-- 
--     We will see, below, evaluation rules asserting that [trm_fun x t] reduces,
--     in the empty context, to [val_fun x t]. Likewise, [trm_fix f x t] reduces,
--     in the empty context, to [val_fix f x t].
-- 아래의 평가 규칙에서 보겠지만, 빈 문맥에서 [trm_fun x t]는 [val_fun x t]로 축약된다. 마찬가지로
-- [trm_fix f x t]는 빈 문맥에서 [val_fix f x t]로 축약된다.
-- 
--     At a high level, the term [val_fun x t] may be thought of as the term
--     [trm_fun x t] augmented with a proof that this term [trm_fun x t] is a
--     closed term. The syntax that we consider therefore embeds "proofs that
--     values are closed". Thanks to this presentation, the substitution function
--     [subst], which will be presented shortly afterwards, need not recurse
--     through values. Moreover, we never need to manipulate proofs that specific
--     terms are closed. *)
-- [val_fun x t]는 [trm_fun x t]에 ‘이 [trm_fun x t]가 닫힌 항이다’라는 증거를 덧붙인 것으로 이해할
-- 수 있다. 즉, 이 구문에는 ‘값이 닫혀 있다는 증거’가 녹아 있다. 덕분에 곧 살펴볼 치환 함수 [subst]는
-- 값 안으로 들어가 재귀 호출할 필요가 없다. 특정 항이 닫혔다는 증거를 따로 조작할 필요도 없다.
-- 
-- (** Functions of several arguments are encoded as nested functions (curried
--     functions). For example, the syntax [fun x1 x2 x3 => t] used to define a
--     top-level function in the chapters [Basic] and [Repr] is encoded as
--     [val_fun x1 (trm_fun x2 (trm_fun x3 t))]. Observe how the outer constructor
--     asserts that the whole function is a closed value, whereas the inner
--     functions are terms. In particular [t] may refer to [x1] and [x2], which are
--     free variables for the term [trm_fun x3 t].
-- 인자가 여러 개인 함수는 함수를 중첩해 표현한다(커링). 예를 들어 [Basic]과 [Repr]에서 최상위
-- 함수를 정의할 때 쓴 [fun x1 x2 x3 => t]는 [val_fun x1 (trm_fun x2 (trm_fun x3 t))]로 나타낸다.
-- 바깥쪽 생성자는 함수 전체가 닫힌 값임을 나타내지만, 안쪽 함수들은 항이다. 특히 [t]는 [x1]과 [x2]를
-- 참조할 수 있으며, 이 둘은 [trm_fun x3 t] 안에서는 자유 변수다.
-- 
--     Likewise, a closed recursive function [fix f x1 x2 x3 => t] is encoded as
--     [val_fix f x1 (trm_fun x2 (trm_fun x3 t))]. Here only the outermost function
--     is recursive (and closed).
-- 마찬가지로 닫힌 재귀 함수 [fix f x1 x2 x3 => t]는 [val_fix f x1 (trm_fun x2 (trm_fun x3 t))]로
-- 표현한다. 가장 바깥 함수만 재귀 함수이자 닫힌 값이다.
-- 
--     In the rest of the course, we will focus on functions with a single
--     argument. The treatment of n-ary functions is the topic of a
--     yet-to-be-released chapter. *)
-- 이후 내용은 인자가 하나인 함수에 집중한다. 인자가 n개인 함수는 앞으로 공개할 장에서 다룰
-- 예정이다.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** State *)
-- *** 상태
-- 
-- (** The language we consider is imperative, with primitive functions for
--     manipulating the state. Thus, the statements of the evaluation rules involve
--     memory states. *)
-- 우리가 다루는 언어는 상태를 조작하는 기본 함수를 갖춘 명령형 언어다. 따라서 평가 규칙에도 메모리
-- 상태가 등장한다.
-- 
-- (** Recall from chapter [Hprop] that a state is represented as a finite map
--     from location to values. Finite maps are presented using the type [fmap].
--     Details of the construction of finite maps may be found in the file
--     [LibSepFmap.v]. (The construction is beyond the scope of this course,
--     because it leverages dependent pairs to realize the type of finite maps.) *)
-- [Hprop] 장에서 상태를 주소에서 값으로 가는 유한 맵으로 나타냈다. 유한 맵의 타입은 [fmap]이다.
-- [LibSepFmap.v]에서 구성의 세부 사항을 볼 수 있다. 유한 맵 타입을 구현할 때 의존쌍을 사용하므로
-- 그 구성은 이 강의의 범위를 벗어난다.
-- 
-- Definition heap : Type := fmap loc val.
-- 
-- (** For technical reasons related to the internal representation of finite maps,
--     to enable reading in a state, we need to justify that the grammar of values
--     is inhabited. This property is captured by the following command, whose
--     details are not relevant for understanding the rest of the chapter. *)
-- 유한 맵의 내부 표현과 관련된 기술적인 이유로, 상태에서 값을 읽으려면 값의 문법에 적어도 한
-- 원소가 있음을 보여야 한다. 다음 명령이 이를 나타낸다. 명령의 세부 사항을 몰라도 이 장의 나머지를
-- 이해하는 데 지장이 없다.
-- 
-- Global Instance Inhab_val : Inhab val.
-- Proof using. apply (Inhab_of_val val_unit). Qed.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Substitution *)
-- *** 치환
-- 
-- (** The semantics of the evaluation of a program function is described by means
--     of a substitution function, written [subst y w t], which replaces all
--     occurrences of a variable [y] with a value [w] inside a term [t].
-- 프로그램 함수를 평가하는 의미론은 치환 함수 [subst y w t]를 사용해 기술한다. 이 함수는 항 [t]
-- 안에서 변수 [y]가 나타나는 곳을 값 [w]로 바꾼다.
-- 
--     The substitution function is always the identity on values, because our
--     language only considers closed values. In other words, we define
--     [subst y w (trm_val v) = (trm_val v)].
-- 이 언어에서는 닫힌 값만 쓰므로 치환 함수가 값에 적용되면 항상 원래 값을 그대로 돌려준다. 즉,
-- [subst y w (trm_val v) = (trm_val v)]로 정의한다.
-- 
--     When it reaches a variable, substitution performs a comparison between two
--     variables. To that end, it exploits the comparison function [var_eq x y],
--     which produces a boolean value indicating whether [x] and [y] denote the
--     same variable. *)
-- 변수를 만나면 두 변수가 같은지 비교한다. 비교 함수 [var_eq x y]는 [x]와 [y]가 같은 변수인지
-- 불리언값으로 알려 준다.
-- 
-- (** The remainder of this subsection describes the implementation of the
--     substitution function [subst]. This operation traverses all other language
--     constructs in a structural manner. It takes care of avoiding "variable
--     capture" when traversing binders: [subst y w t] does not recurse below the
--     scope of binders whose bound name is equal to [y]. For example, the result
--     of [subst y w (trm_let x t1 t2)] is
--     [trm_let x (subst y w t1) (if var_eq x y then t2 else (subst y w t2))].
-- 이 절의 나머지에서는 [subst]의 구현을 살펴본다. 이 함수는 나머지 구문을 구조에 따라 순회한다.
-- 변수를 묶는 구문에서는 ‘변수 포획’을 피해야 한다. [subst y w t]는 묶인 이름이 [y]와 같으면 그
-- 범위 안으로 재귀 호출하지 않는다. 예를 들어 [subst y w (trm_let x t1 t2)]의 결과는
-- [trm_let x (subst y w t1) (if var_eq x y then t2 else (subst y w t2))]다.
-- 
--     The auxiliary function [if_y_eq], which appears in the definition of
--     [subst], helps factorizing the comparisons required to prevent variable
--     capture. *)
-- [subst]의 정의에 등장하는 보조 함수 [if_y_eq]는 변수 포획을 막기 위해 필요한 비교를 한곳에 모아
-- 준다.
-- 
-- Fixpoint subst (y:var) (w:val) (t:trm) : trm :=
--   let aux t := subst y w t in
--   let if_y_eq x t1 t2 := if var_eq x y then t1 else t2 in
--   match t with
--   | trm_val v => trm_val v
--   | trm_var x => if_y_eq x (trm_val w) t
--   | trm_fun x t1 => trm_fun x (if_y_eq x t1 (aux t1))
--   | trm_fix f x t1 => trm_fix f x (if_y_eq f t1 (if_y_eq x t1 (aux t1)))
--   | trm_app t1 t2 => trm_app (aux t1) (aux t2)
--   | trm_seq t1 t2 => trm_seq  (aux t1) (aux t2)
--   | trm_let x t1 t2 => trm_let x (aux t1) (if_y_eq x t2 (aux t2))
--   | trm_if t0 t1 t2 => trm_if (aux t0) (aux t1) (aux t2)
--   end.

def subst (y : String) (w : Val) : Term → Term
  | .val v => .val v
  | .var x => if x = y then .val w else .var x
  | .fn x t => .fn x (if x = y then t else subst y w t)
  | .fix f x t => .fix f x (if f = y ∨ x = y then t else subst y w t)
  | .app f a => .app (subst y w f) (subst y w a)
  | .seq a b => .seq (subst y w a) (subst y w b)
  | .letE x a b => .letE x (subst y w a) (if x = y then b else subst y w b)
  | .ite c a b => .ite (subst y w c) (subst y w a) (subst y w b)

def unary (op : Prim) (x : Term) := Term.app (.val (.prim op)) x
def binary (op : Prim) (x y : Term) := Term.app (unary op x) y

def callArgs (f : Term) (args : List Term) := args.foldl Term.app f

-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Implicit Types and Coercions *)
-- *** 암시적 타입과 자동 형변환
-- 
-- (** To improve the readability of the evaluation rules below, we take advantage
--     of Rocq's _implicit types_ and _coercions_.
-- 아래 평가 규칙을 읽기 쉽도록 Rocq의 _암시적 타입_과 _자동 형변환(coercion)_을 활용한다.
-- 
--     First off, we give several Implicit Types declarations. For example, the
--     first command indicates that variables whose name begins with the letter 'b'
--     are, by default, of type [bool]. *)
-- 먼저 Implicit Types 선언을 몇 개 둔다. 예를 들어 첫 명령은 이름이 ‘b’로 시작하는 변수의 기본
-- 타입을 [bool]로 지정한다.
-- 
-- Implicit Types b : bool.
-- Implicit Types v r : val.
-- Implicit Types t : trm.
-- 
-- (** Next, we give a collection of coercions. Coercions correspond to implicit
--     function calls, which aim to make statements more concise. For example,
--     [val_loc] is declared as a coercion, so that a location [p] of type [loc]
--     can be viewed as the value [val_loc p] where an expression of type [val] is
--     expected. Likewise, a boolean [b] may be viewed as the value [val_bool b],
--     and an integer [n] may be viewed as the value [val_int n]. *)
-- 다음으로 자동 형변환을 선언한다. 자동 형변환은 암시적으로 함수를 호출해 식을 간결하게 쓰는
-- 장치다. 예를 들어 [val_loc]를 자동 형변환으로 선언하면, 타입 [val]의 식이 필요한 곳에 타입 [loc]의
-- 주소 [p]를 써도 [val_loc p]로 해석한다. 마찬가지로 불리언 [b]는 [val_bool b]로, 정수 [n]은
-- [val_int n]으로 해석할 수 있다.
-- 
-- Coercion val_loc : loc >-> val.
-- Coercion val_bool : bool >-> val.
-- Coercion val_int : Z >-> val.
-- 
-- (** The constructor [trm_val] is also declared as a coercion. Thus, instead of
--     writing [trm_val v] at a place where a term is expected, we can write just
--     [v]. *)
-- [trm_val] 생성자도 자동 형변환으로 선언한다. 따라서 항이 필요한 자리에 [trm_val v] 대신 [v]만
-- 써도 된다.
-- 
-- Coercion trm_val : val >-> trm.
-- 
-- (** The constructor [trm_app] is declared as a "Funclass" coercion. This bit of
--     magic enables us to write [t1 t2] as a shorthand for [trm_app t1 t2]. The
--     idea of associating [trm_app] as the "Funclass" coercion for the type [trm]
--     is that if a term [t1] of type [trm] is applied like a function to an
--     argument, then [t1] should be interpreted as [trm_app t1]. *)
-- [trm_app] 생성자는 ‘Funclass’ 자동 형변환으로 선언한다. 이 기능 덕분에 [trm_app t1 t2]를 [t1 t2]로
-- 줄여 쓸 수 있다. 타입 [trm]에 대해 [trm_app]을 ‘Funclass’ 변환으로 지정한다는 것은 [trm] 타입의
-- 항 [t1]을 함수처럼 인자에 적용했을 때 [t1]을 [trm_app t1]로 해석하라는 뜻이다.
-- 
-- Coercion trm_app : trm >-> Funclass.
-- 
-- (** The "Funclass" coercion for [trm_app] can be iterated. The expression
--     [t1 t2 t3] is parsed by Rocq as [(t1 t2) t3]. The first application [t1 t2]
--     is interpreted as [trm_app t1 t2]. This expression, which itself has type
--     [trm], is applied to [t3]. Hence, [t1 t2 t3] is interpreted as
--     [trm_app (trm_app t1 t2) t3]. *)
-- [trm_app]의 ‘Funclass’ 변환은 거듭 적용할 수 있다. Rocq는 [t1 t2 t3]를 [(t1 t2) t3]로 해석한다.
-- 첫 적용인 [t1 t2]를 [trm_app t1 t2]로 해석하면 그 결과 역시 타입이 [trm]이므로 [t3]에 적용할 수
-- 있다. 결국 [t1 t2 t3]는 [trm_app (trm_app t1 t2) t3]가 된다.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Loading Definitions from LibSepReference *)
-- *** LibSepReference의 정의 불러오기
-- 
-- (** As announced earlier, we will carry out proofs not with respect to the above
--     definitions, but with respect to the definitions from [LibSepReference.v].
-- 앞서 말했듯, 실제 증명은 위에서 살펴본 정의 대신 [LibSepReference.v]의 정의를 바탕으로 진행한다.
-- 
--     Concretely, we close the scope of the module [Syntax], and re-enter the
--     scope of the definitions from [LibSepReference]. *)
-- 이를 위해 [Syntax] 모듈의 범위를 닫고 [LibSepReference] 정의들의 범위로 돌아간다.
-- 
-- End Syntax.
-- 
-- Implicit Types f : var.
-- Implicit Types b : bool.
-- Implicit Types p : loc.
-- Implicit Types n : int.
-- Implicit Types v w r : val.
-- Implicit Types t : trm.
-- Implicit Types h s : heap.
-- Implicit Types H : hprop.
-- 
-- (* ================================================================= *)
-- (** ** Formalized Semantics of the Programming Language *)
-- ** 프로그래밍 언어의 의미론 형식화
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Standard Big-Step Semantics *)
-- *** 표준 큰걸음 의미론
-- 
-- (** We are now ready to present a formal semantics for the language. To begin
--     with, we present a big-step evaluation judgment, written [big s t s' v].
--     This judgment asserts that, starting from state [s], the evaluation of the
--     term [t] terminates in a state [s'], and produces an output value [v].
-- 이제 이 언어의 형식 의미론을 제시할 준비가 되었다. 먼저 큰걸음 평가 판단 [big s t s' v]를
-- 살펴보자. 이는 상태 [s]에서 항 [t]를 평가하면 상태 [s']에서 종료하며 결과값 [v]를 낸다는 뜻이다.
-- 
--     For simplicity, we assume terms to be in "A-normal form": the arguments of
--     applications and of conditionals are restricted to variables and values.
--     Such a requirement does not limit expressiveness, but it simplifies the
--     statement of the evaluation rules.
-- 간단히 하기 위해 항은 ‘A-정규형’이라고 가정한다. 함수 적용의 인자나 조건식에는 변수와 값만 쓸 수
-- 있다. 표현력을 잃지 않으면서 평가 규칙을 단순하게 쓸 수 있는 조건이다.
-- 
--     For example, if a source program includes a conditional [trm_if t0 t1 t2],
--     then it is required that [t0] be either a variable or a value. This is not a
--     real restriction, because [trm_if t0 t1 t2] can always be encoded as
--     [let x = t0 in if x then t1 else t2].
-- 예를 들어 원본 프로그램에 조건문 [trm_if t0 t1 t2]가 있으면 [t0]는 변수이거나 값이어야 한다.
-- [trm_if t0 t1 t2]를 언제든 [let x = t0 in if x then t1 else t2]로 바꿔 쓸 수 있으므로 실질적인
-- 제약은 아니다.
-- 
--     The big-step judgment is inductively defined as follows. By convention, we
--     let [s] range over entire memory states, and let [h] range over pieces of
--     states thay may correspond to a subset of the entire state. *)
-- 큰걸음 판단을 다음과 같이 귀납적으로 정의한다. 관례에 따라 [s]는 메모리 상태 전체를, [h]는 그중
-- 일부일 수도 있는 상태 조각을 나타낸다.
-- 
-- Inductive big : heap -> trm -> heap -> val -> Prop :=

def cells (p : Nat) : List Val → State
  | [] => Heap.empty
  | x :: xs => (Heap.single p x).union (cells (p + 1) xs)

inductive PrimitiveStep : State → Term → State → Val → Prop where
  | add {s a b} : PrimitiveStep s (binary .add (.val (.int a)) (.val (.int b))) s (.int (a + b))
  | div {s a b} : b ≠ 0 → PrimitiveStep s (binary .div (.val (.int a)) (.val (.int b))) s (.int (a.tdiv b))
  | rand {s n x} : 0 ≤ x → x < n → PrimitiveStep s (unary .rand (.val (.int n))) s (.int x)
  | alloc {s : State} {p v} : s.lookup p = none →
      PrimitiveStep s (unary .alloc (.val v)) (s.write p (some v)) (.loc p)
  | get {s : State} {p v} : s.lookup p = some v → PrimitiveStep s (unary .get (.val (.loc p))) s v
  | set {s : State} {p old v} : s.lookup p = some old →
      PrimitiveStep s (binary .set (.val (.loc p)) (.val v)) (s.write p (some v)) .unit
  | free {s : State} {p old} : s.lookup p = some old →
      PrimitiveStep s (unary .free (.val (.loc p))) (s.write p none) .unit
  | sub {s a b} : PrimitiveStep s (binary .sub (.val (.int a)) (.val (.int b))) s (.int (a - b))
  | mul {s a b} : PrimitiveStep s (binary .mul (.val (.int a)) (.val (.int b))) s (.int (a * b))
  | lt {s a b} : PrimitiveStep s (binary .lt (.val (.int a)) (.val (.int b))) s (.bool (decide (a < b)))
  | le {s a b} : PrimitiveStep s (binary .le (.val (.int a)) (.val (.int b))) s (.bool (decide (a ≤ b)))
  | gt {s a b} : PrimitiveStep s (binary .gt (.val (.int a)) (.val (.int b))) s (.bool (decide (a > b)))


  | ptrAdd {s p n} : (0 : Int) ≤ Int.ofNat p + n →
      PrimitiveStep s (binary .ptrAdd (.val (.loc p)) (.val (.int n))) s (.loc (Int.ofNat p + n).natAbs)
  | allocBlock {s : State} {n : Int} {p} : 0 ≤ n → p ≠ 0 →
      s.disjoint (cells p (List.replicate n.toNat .uninit)) →
      PrimitiveStep s (unary .allocBlock (.val (.int n))) ((cells p (List.replicate n.toNat .uninit)).union s) (.loc p)
  | deleteBlock {s : State} {p} {xs : List Val} : (cells p (.int xs.length :: xs)).disjoint s →
      PrimitiveStep ((cells p (.int xs.length :: xs)).union s) (unary .deleteBlock (.val (.loc p))) s .unit
  | eqLoc {s p q} : PrimitiveStep s (binary .eqLoc (.val (.loc p)) (.val (.loc q))) s (.bool (decide (p = q)))
  | neLoc {s p q} : PrimitiveStep s (binary .neLoc (.val (.loc p)) (.val (.loc q))) s (.bool (decide (p ≠ q)))

inductive Big : State → Term → State → Val → Prop where
  | val {s v} : Big s (.val v) s v
  | fn {s x t} : Big s (.fn x t) s (.fn x t)
  | fix {s f x t} : Big s (.fix f x t) s (.fix f x t)
  | appFn {s x t w h v} : Big s (subst x w t) h v →
      Big s (.app (.val (.fn x t)) (.val w)) h v
  | appFix {s f x t w h v} : Big s (subst x w (subst f (.fix f x t) t)) h v →
      Big s (.app (.val (.fix f x t)) (.val w)) h v
  | seq {s a mid w b h v} : Big s a mid w → Big mid b h v → Big s (.seq a b) h v
  | letE {s x a mid w b h v} : Big s a mid w → Big mid (subst x w b) h v → Big s (.letE x a b) h v
  | ite {s} {b : Bool} {t e h v} : Big s (if b then t else e) h v → Big s (.ite (.val (.bool b)) t e) h v
  | prim {s t h v} : PrimitiveStep s t h v → Big s t h v


  | appLeft {s f x h v h' w} : (∀ z, f ≠ .val z) → Big s f h v →
      Big h (.app (.val v) x) h' w → Big s (.app f x) h' w

-- 
-- (** 1. [big] for values and function definitions.
-- 1. 값과 함수 정의에 대한 [big].
-- 
--       A value evaluates to itself. A term function evaluates to a value
--       function. Likewise for a recursive function. *)
-- 값을 평가하면 그 값이 그대로 나온다. 함수 항은 함수 값으로 평가되며 재귀 함수도 마찬가지다.
-- 
--   | big_val : forall s v,
--       big s (trm_val v) s v
--   | big_fun : forall s x t1,
--       big s (trm_fun x t1) s (val_fun x t1)
--   | big_fix : forall s f x t1,
--       big s (trm_fix f x t1) s (val_fix f x t1)
-- 
-- (** 2. [big] for function applications.
-- 2. 함수 적용에 대한 [big].
-- 
--      The beta-reduction rule asserts that [(val_fun x t1) v2] evaluates to the
--      same result as [subst x v2 t1]. Likewise, [(val_fix f x t1) v2] evaluates
--      to [subst x v2 (subst f v1 t1)], where [v1] denotes the recursive function
--      itself, that is, [val_fix f x t1]. *)
-- 베타 축약 규칙에 따르면 [(val_fun x t1) v2]의 평가 결과는 [subst x v2 t1]의 결과와 같다.
-- 마찬가지로 [(val_fix f x t1) v2]의 결과는 [subst x v2 (subst f v1 t1)]의 결과와 같으며, 여기서
-- [v1]은 재귀 함수 자체인 [val_fix f x t1]이다.
-- 
--   | big_app_fun : forall s1 s2 v1 v2 x t1 v,
--       v1 = val_fun x t1 ->
--       big s1 (subst x v2 t1) s2 v ->
--       big s1 (trm_app v1 v2) s2 v
--   | big_app_fix : forall s1 s2 v1 v2 f x t1 v,
--       v1 = val_fix f x t1 ->
--       big s1 (subst x v2 (subst f v1 t1)) s2 v ->
--       big s1 (trm_app v1 v2) s2 v
-- 
-- (** 3. [big] for structural constructs.
-- 3. 구조적 구문에 대한 [big].
-- 
--       A sequence [trm_seq t1 t2] first evaluates [t1], taking the state from
--       [s1] to [s2], then drops the result of [t1] and evaluates [t2], taking the
--       state from [s2] to [s3].
-- 순차 실행 [trm_seq t1 t2]는 먼저 [t1]을 평가해 상태를 [s1]에서 [s2]로 바꾼다. 그다음 [t1]의
-- 결과를 버리고 [t2]를 평가해 상태를 [s2]에서 [s3]로 바꾼다.
-- 
--       The let-binding [trm_let x t1 t2] is similar, except that the variable [x]
--       gets substituted with the result of [t1] inside [t2]. *)
-- let 바인딩 [trm_let x t1 t2]도 비슷하다. 다만 [t2] 안에서 변수 [x]를 [t1]의 결과로 치환한다.
-- 
--   | big_seq : forall s1 s2 s3 t1 t2 v1 v,
--       big s1 t1 s2 v1 ->
--       big s2 t2 s3 v ->
--       big s1 (trm_seq t1 t2) s3 v
--   | big_let : forall s1 s2 s3 x t1 t2 v1 r,
--       big s1 t1 s2 v1 ->
--       big s2 (subst x v1 t2) s3 r ->
--       big s1 (trm_let x t1 t2) s3 r
-- 
-- (** 4. [big] for conditionals.
-- 4. 조건문에 대한 [big].
-- 
--       A conditional in a source program is assumed to be of the form
--       [if t0 then t1 else t2], where [t0] is either a variable or a value. If
--       [t0] is a variable, then, by the time it reaches an evaluation position,
--       the variable must have been substituted by a value. Thus, the evaluation
--       rule only considers the form [if v0 then t1 else t2]. The value [v0] must
--       be a boolean value, otherwise evaluation gets stuck.
-- 원본 프로그램의 조건문은 [if t0 then t1 else t2] 형태이고 [t0]는 변수 또는 값이라고 가정한다.
-- [t0]가 변수였다면 그 자리를 평가할 때쯤에는 이미 값으로 치환되어 있어야 한다. 따라서 평가
-- 규칙에서는 [if v0 then t1 else t2]만 고려한다. [v0]는 불리언값이어야 하며, 그렇지 않으면 평가가
-- 막힌다.
-- 
--       The term [trm_if (val_bool true) t1 t2] behaves like [t1], whereas the
--       term [trm_if (val_bool false) t1 t2] behaves like [t2]. This behavior is
--       described by a single rule, leveraging Rocq's "if" constructor to factor
--       out the two cases. *)
-- 항 [trm_if (val_bool true) t1 t2]는 [t1]처럼, [trm_if (val_bool false) t1 t2]는 [t2]처럼
-- 동작한다. Rocq의 ‘if’ 구문을 이용해 두 경우를 하나의 규칙으로 나타낸다.
-- 
--   | big_if : forall s1 s2 b v t1 t2,
--       big s1 (if b then t1 else t2) s2 v ->
--       big s1 (trm_if (val_bool b) t1 t2) s2 v
-- 
-- (** 5. [big] for primitive stateless operations.
-- 5. 상태를 사용하지 않는 기본 연산에 대한 [big].
-- 
--       For similar reasons, the behavior of applied primitive functions only
--       needs to be described for the case of value arguments.
-- 앞과 같은 이유로 기본 함수를 적용할 때에도 인자가 값인 경우만 기술하면 된다.
-- 
--       An arithmetic operation expects integer arguments. The addition of
--       [val_int n1] and [val_int n2] produces [val_int (n1 + n2)].
-- 산술 연산은 정수 인자를 받는다. [val_int n1]과 [val_int n2]를 더하면 [val_int (n1 + n2)]가
-- 나온다.
-- 
--       The division operation, on the same arguments, produces the quotient
--       [n1 / n2], under the assumption that the divisor [n2] is non-zero. In
--       other words, if a program performs a division by zero, then it cannot
--       satisfy the [big] judgment.
-- 같은 두 인자를 나누면 제수 [n2]가 0이 아닐 때 몫 [n1 / n2]가 나온다. 즉 0으로 나누기를 수행하는
-- 프로그램에 대해서는 [big] 판단을 유도할 수 없다.
-- 
--       The random number generator [val_rand n] produces an integer [n1] in the
--       range from [0] (inclusive) to [n] (exclusive). *)
-- 난수 생성기 [val_rand n]은 [0] 이상 [n] 미만 범위에서 정수 [n1]을 하나 낸다.
-- 
--   | big_add : forall s n1 n2,
--       big s (val_add (val_int n1) (val_int n2)) s (val_int (n1 + n2))
--   | big_div : forall s n1 n2,
--       n2 <> 0 ->
--       big s (val_div (val_int n1) (val_int n2)) s (val_int (Z.quot n1 n2))
--   | big_rand : forall s n n1,
--       0 <= n1 < n ->
--       big s (val_rand (val_int n)) s (val_int n1)
-- 
-- (** 6. [big] for primitive operations on memory.
-- 6. 메모리 기본 연산에 대한 [big].
-- 
--       The term [val_ref v] allocates a fresh cell with contents [v] and returns
--       the location, [p], of the new cell. This location must not be previously
--       in the domain of the store [s].
-- 항 [val_ref v]는 값 [v]가 들어 있는 셀을 새로 할당하고 그 셀의 주소 [p]를 반환한다. 이 주소는
-- 할당 전 저장소 [s]의 정의역에 없어야 한다.
-- 
--       The term [val_get (val_loc p)] reads the value in the store [s] at
--       location [p]. The location must be bound to a value in the store,
--       otherwise evaluation is stuck.
-- 항 [val_get (val_loc p)]는 저장소 [s]에서 주소 [p]의 값을 읽는다. 저장소에서 이 주소에 연결된
-- 값이 없으면 평가가 막힌다.
-- 
--       The term [val_set (val_loc p) v] updates the store at a location [p]
--       assumed to be bound in the store [s]. The operation modifies the store and
--       returns the unit value.
-- 항 [val_set (val_loc p) v]는 저장소 [s]에서 이미 값이 연결되어 있다고 가정한 주소 [p]를
-- 갱신한다. 이 연산은 저장소를 변경하고 유닛값을 반환한다.
-- 
--       The term [val_free (val_loc p)] deallocates the cell at location [p]. *)
-- 항 [val_free (val_loc p)]는 주소 [p]에 있는 셀의 할당을 해제한다.
-- 
--   | big_ref : forall s v p,
--       ~ Fmap.indom s p ->
--       big s (val_ref v) (Fmap.update s p v) (val_loc p)
--   | big_get : forall s p,
--       Fmap.indom s p ->
--       big s (val_get (val_loc p)) s (Fmap.read s p)
--   | big_set : forall s p v,
--       Fmap.indom s p ->
--       big s (val_set (val_loc p) v) (Fmap.update s p v) val_unit
--   | big_free : forall s p,
--       Fmap.indom s p ->
--       big s (val_free (val_loc p)) (Fmap.remove s p) val_unit.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Omni-Big-Step Semantics *)
-- *** 옴니 큰걸음 의미론
-- 
-- (** A triple of the form [triple t H Q] aims to capture the property that, for
--     any input state [s] satisfying the precondition [H], any possible execution
--     of the program starting from the initial configuration [(s,t)] will
--     terminate and reach a final configuration satisfying the postcondition [Q].
-- 트리플 [triple t H Q]로 나타내고 싶은 성질은 다음과 같다. 사전조건 [H]를 만족하는 어떤 입력 상태
-- [s]를 택하더라도, 초기 구성 [(s,t)]에서 출발하는 프로그램의 모든 실행은 종료하고 사후조건 [Q]를
-- 만족하는 최종 구성에 도달한다.
-- 
--     However, the standard big-step judgment, [big s t s' v], only describes
--     _one_ possible execution. Using this judgment, we can capture the property
--     that "if a particular execution terminates, then it reaches a final
--     configuration satisfying [Q]". But we do not capture the property that "all
--     possible executions terminate".
-- 그런데 표준 큰걸음 판단 [big s t s' v]는 가능한 실행 _하나_만 기술한다. 이 판단으로 ‘특정 실행이
-- 종료하면 [Q]를 만족하는 최종 구성에 도달한다’는 말은 표현할 수 있지만, ‘가능한 모든 실행이
-- 종료한다’는 말까지 담을 수는 없다.
-- 
--     The omni-big-step judgment is a generalization of the standard big-step
--     judgment that allows capturing properties of all possible executions. The
--     judgment takes the form [eval s t Q], where [Q] denotes a set of final
--     configurations. It captures the fact that all possible executions starting
--     on the configuration [(s,t)] terminate safely and reach a final
--     configuration in the set [Q]. We can think of [Q] as a set of pairs made of
--     values and a state. Equivalently, we can think of [Q] as a postcondition, of
--     type [val->heap->Prop]. *)
-- 옴니 큰걸음 판단은 표준 큰걸음 판단을 일반화해 가능한 모든 실행의 성질을 나타낸다. [eval s t Q]에서
-- [Q]는 최종 구성들의 집합이다. [(s,t)]에서 출발하는 모든 실행이 안전하게 종료하고 [Q]에 속하는
-- 최종 구성에 도달한다는 뜻이다. [Q]는 값과 상태로 이루어진 쌍들의 집합이며, 동등하게
-- [val->heap->Prop] 타입의 사후조건으로 보아도 된다.
-- 
-- Implicit Types Q : val->heap->Prop.
-- 
-- (** The inductive definition below defines the omni-big-step judgment, which has
--     the form [eval s t Q], where [Q] is a postcondition. The generalization from
--     standard-big-step to omni-big-step follows a regular pattern, which should
--     become apparent while stepping through the rules. *)
-- 다음 귀납적 정의는 사후조건 [Q]를 받는 옴니 큰걸음 판단 [eval s t Q]를 정의한다. 표준 큰걸음에서
-- 옴니 큰걸음으로 확장하는 방식에는 일정한 패턴이 있다. 각 규칙을 따라가며 확인해 보자.
-- Inductive eval : heap -> trm -> (val->heap->Prop) -> Prop :=

inductive Eval : State → Term → Post → Prop where
  | val {s v} {Q : Post} : Q v s → Eval s (.val v) Q
  | fn {s x t} {Q : Post} : Q (.fn x t) s → Eval s (.fn x t) Q
  | fix {s f x t} {Q : Post} : Q (.fix f x t) s → Eval s (.fix f x t) Q
  | appFn {s x t v Q} : Eval s (subst x v t) Q →
      Eval s (.app (.val (.fn x t)) (.val v)) Q
  | appFix {s f x t v Q} : Eval s (subst x v (subst f (.fix f x t) t)) Q →
      Eval s (.app (.val (.fix f x t)) (.val v)) Q
  | seq {s a b Q} {R : Post} : Eval s a R → (∀ v h, R v h → Eval h b Q) →
      Eval s (.seq a b) Q
  | letE {s x a b Q} {R : Post} : Eval s a R → (∀ v h, R v h → Eval h (subst x v b) Q) →
      Eval s (.letE x a b) Q
  | ite {s} {b : Bool} {t e Q} : Eval s (if b then t else e) Q →
      Eval s (.ite (.val (.bool b)) t e) Q
  | add {s a b} {Q : Post} : Q (.int (a + b)) s →
      Eval s (binary .add (.val (.int a)) (.val (.int b))) Q
  | div {s a b} {Q : Post} : b ≠ 0 → Q (.int (Int.tdiv a b)) s →
      Eval s (binary .div (.val (.int a)) (.val (.int b))) Q
  | rand {s n} {Q : Post} : 0 < n → (∀ x, 0 ≤ x → x < n → Q (.int x) s) →
      Eval s (unary .rand (.val (.int n))) Q
  | alloc {s : State} {v} {Q : Post} : (∀ p, s.lookup p = none → Q (.loc p) (s.write p (some v))) →
      Eval s (unary .alloc (.val v)) Q
  | get {s : State} {p v} {Q : Post} : s.lookup p = some v → Q v s →
      Eval s (unary .get (.val (.loc p))) Q
  | set {s : State} {p old v} {Q : Post} : s.lookup p = some old → Q .unit (s.write p (some v)) →
      Eval s (binary .set (.val (.loc p)) (.val v)) Q
  | free {s : State} {p old} {Q : Post} : s.lookup p = some old → Q .unit (s.write p none) →
      Eval s (unary .free (.val (.loc p))) Q
  | sub {s a b} {Q : Post} : Q (.int (a - b)) s →
      Eval s (binary .sub (.val (.int a)) (.val (.int b))) Q
  | mul {s a b} {Q : Post} : Q (.int (a * b)) s →
      Eval s (binary .mul (.val (.int a)) (.val (.int b))) Q
  | lt {s a b} {Q : Post} : Q (.bool (decide (a < b))) s →
      Eval s (binary .lt (.val (.int a)) (.val (.int b))) Q
  | le {s a b} {Q : Post} : Q (.bool (decide (a ≤ b))) s →
      Eval s (binary .le (.val (.int a)) (.val (.int b))) Q
  | gt {s a b} {Q : Post} : Q (.bool (decide (a > b))) s →
      Eval s (binary .gt (.val (.int a)) (.val (.int b))) Q


  | ptrAdd {s p n} {Q : Post} : (0 : Int) ≤ Int.ofNat p + n → Q (.loc (Int.ofNat p + n).natAbs) s →
      Eval s (binary .ptrAdd (.val (.loc p)) (.val (.int n))) Q
  | allocBlock {s : State} {n : Int} {Q : Post} : 0 ≤ n →
      (∀ p, p ≠ 0 → s.disjoint (cells p (List.replicate n.toNat .uninit)) →
        Q (.loc p) ((cells p (List.replicate n.toNat .uninit)).union s)) →
      Eval s (unary .allocBlock (.val (.int n))) Q
  | deleteBlock {s : State} {p} {xs : List Val} {Q : Post} :
      (cells p (.int xs.length :: xs)).disjoint s → Q .unit s →
      Eval ((cells p (.int xs.length :: xs)).union s) (unary .deleteBlock (.val (.loc p))) Q
  | eqLoc {s p q} {Q : Post} : Q (.bool (decide (p = q))) s →
      Eval s (binary .eqLoc (.val (.loc p)) (.val (.loc q))) Q
  | neLoc {s p q} {Q : Post} : Q (.bool (decide (p ≠ q))) s →
      Eval s (binary .neLoc (.val (.loc p)) (.val (.loc q))) Q
  | appLeft {s f x} {R Q : Post} : (∀ v, f ≠ .val v) → Eval s f R →
      (∀ v h, R v h → Eval h (.app (.val v) x) Q) → Eval s (.app f x) Q

-- 
-- (** 1. [eval] for values and function definitions.
-- 1. 값과 함수 정의에 대한 [eval].
-- 
--       The judgment [eval s v Q] asserts that the value [v] in the state [s]
--       satisfies the postcondition [Q]. The premise for deriving that judgment is
--       thus that [Q v s] must hold. *)
-- 판단 [eval s v Q]는 상태 [s]에서 값 [v]가 사후조건 [Q]를 만족한다는 뜻이다. 따라서 이 판단을
-- 유도하려면 [Q v s]가 성립해야 한다.
-- 
--   | eval_val : forall s v Q,
--       Q v s ->
--       eval s (trm_val v) Q
--   | eval_fun : forall s x t1 Q,
--       Q (val_fun x t1) s ->
--       eval s (trm_fun x t1) Q
--   | eval_fix : forall s f x t1 Q,
--       Q (val_fix f x t1) s ->
--       eval s (trm_fix f x t1) Q
-- 
-- (** 2. [eval] for function applications.
-- 2. 함수 적용에 대한 [eval].
-- 
--      Consider a function [v1] of the form [val_fun x t1]. The term
--      [trm_app v1 v2] terminates with postcondition [Q] provided that the
--      substituted term [subst x v2 t1] terminates with postcondition [Q]. Hence,
--      to prove [eval s1 (trm_app v1 v2) Q], we must establish
--      [eval s1 (subst x v2 t1) Q]. *)
-- 함수 [v1]이 [val_fun x t1] 형태라고 하자. 치환한 항 [subst x v2 t1]이 사후조건 [Q]를 만족하며
-- 종료하면 [trm_app v1 v2]도 [Q]를 만족하며 종료한다. 따라서 [eval s1 (trm_app v1 v2) Q]를
-- 보이려면 [eval s1 (subst x v2 t1) Q]를 증명해야 한다.
-- 
--   | eval_app_fun : forall s1 v1 v2 x t1 Q,
--       v1 = val_fun x t1 ->
--       eval s1 (subst x v2 t1) Q ->
--       eval s1 (trm_app v1 v2) Q
--   | eval_app_fix : forall s v1 v2 f x t1 Q,
--       v1 = val_fix f x t1 ->
--       eval s (subst x v2 (subst f v1 t1)) Q ->
--       eval s (trm_app v1 v2) Q
-- 
-- (** 3. [eval] for sequencing.
-- 3. 순차 실행에 대한 [eval].
-- 
--       Consider a sequence [trm_seq t1 t2] in a state [s]. What is the
--       requirement for this configuration to terminate with postcondition [Q]?
--       First, we need the evaluation of [t1] in [s] to terminate. Let [Q1] be (an
--       overapproximation of) the set of possible results for the execution of
--       [(s,t1)]. Then, to prove that the sequence [trm_seq t1 t2] terminates in
--       [Q], we need to show that, for any intermediate state [s2] satisfying
--       [Q1], the evaluation of [t2] terminates with postcondition [Q].
-- 상태 [s]에서 순차 실행 [trm_seq t1 t2]가 사후조건 [Q]를 만족하며 종료하려면 무엇이 필요할까?
-- 먼저 [s]에서 [t1]의 평가가 종료해야 한다. [(s,t1)]을 실행해 얻을 수 있는 결과들의 집합(또는 이를
-- 포함하는 과대 근사 집합)을 [Q1]이라 하자. 그러면 [trm_seq t1 t2]가 [Q] 안에서 종료함을 보이려면
-- [Q1]을 만족하는 어떤 중간 상태 [s2]에서든 [t2]의 평가가 [Q]를 만족하며 종료함을 보여야 한다.
-- 
--       The case of let-bindings is similar, only with an additional substitution.
-- let 바인딩도 마찬가지이며 치환이 한 번 더 필요하다.
--       *)
-- 
--   | eval_seq : forall Q1 s t1 t2 Q,
--       eval s t1 Q1 ->
--       (forall v1 s2, Q1 v1 s2 -> eval s2 t2 Q) ->
--       eval s (trm_seq t1 t2) Q
--   | eval_let : forall Q1 s x t1 t2 Q,
--       eval s t1 Q1 ->
--       (forall v1 s2, Q1 v1 s2 -> eval s2 (subst x v1 t2) Q) ->
--       eval s (trm_let x t1 t2) Q
-- 
-- (** 4. [eval] for conditionals.
-- 4. 조건문에 대한 [eval].
-- 
--       The term [(trm_if (val_bool b) t1 t2)] has the same behaviors as the term
--       [t1] when [b] is [true], and as the term [t2] when [b] is false. *)
-- 항 [(trm_if (val_bool b) t1 t2)]는 [b]가 [true]일 때 [t1]과, [b]가 거짓일 때 [t2]와 같은 동작을
-- 한다.
-- 
--   | eval_if : forall s (b:bool) t1 t2 Q,
--       eval s (if b then t1 else t2) Q ->
--       eval s (trm_if (val_bool b) t1 t2) Q
-- 
-- (** 5. [eval] for primitive stateless operations.
-- 5. 상태를 사용하지 않는 기본 연산에 대한 [eval].
-- 
--     The judgment [eval s (val_add n1 n2) Q] asserts that the pair of the state
--     [s] and the value [n1+n2] produced by the addition operation satisfies the
--     postcondition [Q]. Hence, the premise is [Q (val_int (n1 + n2)) s].
-- 판단 [eval s (val_add n1 n2) Q]는 상태 [s]와 덧셈 결과 [n1+n2]가 이루는 쌍이 사후조건 [Q]를
-- 만족한다는 뜻이다. 따라서 전제는 [Q (val_int (n1 + n2)) s]다.
-- 
--     Nondeterministic constructs are more interesting. The rule [eval_rand] gives
--     the condition under which the term [val_rand n], evaluated in a state [s],
--     produces an output satisfying [Q]. The first premise of the rule requires
--     [n > 0]. The second premise requires that, for any value [n1] that
--     [val_rand n] may evaluate to -- that is, such that [0 <= n1 < n] -- the
--     configuration made of [n1] and [s] satisfies the postcondition [Q].
--     Formally: [forall n1, (0 <= n1 < n) -> (Q n1 s)]. *)
-- 비결정적 구문은 조금 더 흥미롭다. [eval_rand] 규칙은 상태 [s]에서 [val_rand n]을 평가할 때
-- 결과가 [Q]를 만족하려면 어떤 조건이 필요한지 말해 준다. 첫 전제는 [n > 0]이다. 두 번째 전제는
-- [val_rand n]의 결과가 될 수 있는 모든 [n1], 즉 [0 <= n1 < n]을 만족하는 모든 [n1]에 대해 [n1]과
-- [s]가 이루는 구성이 [Q]를 만족해야 한다는 것이다. 형식적으로는
-- [forall n1, (0 <= n1 < n) -> (Q n1 s)]이다.
-- 
--   | eval_add : forall s n1 n2 Q,
--       Q (val_int (n1 + n2)) s ->
--       eval s (val_add (val_int n1) (val_int n2)) Q
--   | eval_div : forall s n1 n2 Q,
--       n2 <> 0 ->
--       Q (val_int (Z.quot n1 n2)) s ->
--       eval s (val_div (val_int n1) (val_int n2)) Q
--   | eval_rand : forall s n Q,
--       n > 0 ->
--       (forall n1, 0 <= n1 < n -> Q n1 s) ->
--       eval s (val_rand (val_int n)) Q
-- 
-- (** 6. [eval] for primitive operations on memory.
-- 6. 메모리 기본 연산에 대한 [eval].
-- 
--     The most interesting case here is that of allocation, which is
--     nondeterministic. For [val_ref v], evaluated in a state [s], to produce a
--     configuration in [Q], we require that, for any location [p] that is "fresh"
--     for the state [s], the pair made of [p] and "[s] extended with a binding
--     from [p] to [v]" satisfies [Q]. *)
-- 여기서 가장 흥미로운 경우는 비결정적 연산인 할당이다. 상태 [s]에서 [val_ref v]를 평가해 [Q] 안의
-- 구성을 얻으려면, [s]에서 아직 쓰지 않은 임의의 주소 [p]에 대해 [p]와 ‘[s]에 [p]에서 [v]로 가는
-- 바인딩을 추가한 상태’의 쌍이 [Q]를 만족해야 한다.
-- 
--   | eval_ref : forall s v Q,
--       (forall p, ~ Fmap.indom s p ->
--           Q (val_loc p) (Fmap.update s p v)) ->
--       eval s (val_ref v) Q
--   | eval_get : forall s p Q,
--       Fmap.indom s p ->
--       Q (Fmap.read s p) s ->
--       eval s (val_get (val_loc p)) Q
--   | eval_set : forall s p v Q,
--       Fmap.indom s p ->
--       Q val_unit (Fmap.update s p v) ->
--       eval s (val_set (val_loc p) v) Q
--   | eval_free : forall s p Q,
--       Fmap.indom s p ->
--       Q val_unit (Fmap.remove s p) ->
--       eval s (val_free (val_loc p)) Q.
-- 
-- (** Note that, given [eval s t Q], it is *not* necessarily the case that [Q] is
--     the exact set of configurations that are reachable from [(s,t)]; it may
--     rather be an _overapproximation_ of that set. Trying to set up an inductive
--     definition that relates [(s,t)] with _exactly_ its set of reachable
--     configurations would introduce unnecessary complications.
-- [eval s t Q]가 성립한다고 해서 [Q]가 [(s,t)]에서 도달할 수 있는 구성들의 집합과 꼭 같지는 않다.
-- [Q]는 그 집합의 _과대 근사_여도 된다. [(s,t)]와 거기서 도달할 수 있는 구성의 _정확한_ 집합을
-- 연결하는 귀납적 정의를 만들려 하면 불필요하게 복잡해진다.
-- 
--     Note, also, that [eval s t Q] will not hold if there exist one or more
--     executions of [(s,t)] that run into an error, i.e., that reach a
--     configuration that is stuck. To see why, consider a program of the form
--     [let n = rand 10 in (f n)]. When applying the rule [eval_let] to this
--     program, the postcondition [Q1] associated with [rand 10] must include all
--     integers in the range [0..9]. The second premise of the rule [eval_let] is
--     of the form [forall v1 s2, Q1 v1 s2 -> eval s2 (subst x v1 t2) Q]. In our
--     specific example, this premise asserts that for any result in [Q1], which
--     includes all integers [n] in the range [0..9], it is the case that the term
--     [f n] terminates. *)
-- 또 [(s,t)]에서 출발하는 실행 중 하나라도 오류를 만나 더 진행할 수 없는 구성에 도달하면
-- [eval s t Q]는 성립하지 않는다. [let n = rand 10 in (f n)]을 예로 보자. [eval_let] 규칙을
-- 적용하면 [rand 10]의 사후조건 [Q1]은 [0..9]의 모든 정수를 포함해야 한다. [eval_let]의 두 번째
-- 전제는 [forall v1 s2, Q1 v1 s2 -> eval s2 (subst x v1 t2) Q] 형태다. 이 예에서는 [Q1]에 속하는
-- 모든 결과, 따라서 [0..9]의 모든 정수 [n]에 대해 [f n]이 종료해야 한다는 뜻이다.
-- 
-- (* ================================================================= *)
-- (** ** Definition of Triples *)
-- ** 트리플의 정의
-- 
-- (** Now we come to the most important definition of the whole course! *)
-- 이제 이 강의에서 가장 중요한 정의를 만날 차례다!
-- 
-- (** A triple [triple t H Q] asserts that, for any input state [s] satisfying the
--     precondition [H], any possible execution of [(s,t)] terminates and reaches a
--     final configuration satisfying the postcondition [Q]. This statement is
--     captured in terms of the omni-big-step semantics as follows. *)
-- [triple t H Q]는 사전조건 [H]를 만족하는 임의의 입력 상태 [s]에서 [(s,t)]의 모든 가능한 실행이
-- 종료하고 사후조건 [Q]를 만족하는 최종 구성에 도달한다는 뜻이다. 옴니 큰걸음 의미론으로는 이를
-- 다음과 같이 나타낸다.
-- 
-- Definition triple (t:trm) (H:hprop) (Q:val->hprop) : Prop :=
--   forall s, H s -> eval s t Q.

def triple (t : Term) (H : HProp Val) (Q : Post) := ∀ s, H s → Eval s t Q

-- 
-- (** Because the predicate [eval s t Q] captures termination, the predicate
--     [triple t H Q] that we build on top of it also captures termination. It
--     therefore yields a "total correctness" triple. If we had defined the
--     predicate [eval] as [CoInductive] instead of [Inductive], we would have
--     allowed for infinite executions.
-- 술어 [eval s t Q]가 종료성을 포함하므로 이를 바탕으로 정의한 [triple t H Q]도 종료성을 포함한다.
-- 따라서 이는 ‘전체 정확성’ 트리플이다. [eval]을 [Inductive] 대신 [CoInductive]로 정의했다면 무한
-- 실행도 허용했을 것이다.
-- 
--     With such a coinductive definition of [eval], we would have obtained a
--     "partial correctness" triple instead. Such a partial correctness triple
--     would still capture the property that none of the possible executions can
--     get stuck -- each possible execution either terminates safely with a result
--     satisfying the postcondition, or else diverges. *)
-- [eval]을 그렇게 공귀납적으로 정의하면 ‘부분 정확성’ 트리플을 얻는다. 그래도 어떤 실행도 도중에
-- 막히지 않는다는 성질은 여전히 담긴다. 가능한 각 실행은 사후조건을 만족하는 결과와 함께 안전하게
-- 종료하거나, 아니면 무한히 진행한다.
-- 
-- (** Throughout the development of program logics, most research has concentrated
--     on "partial correctness" logics. Depending on the set up, capturing "total
--     correctness" is often much more challenging. In particular, when considering
--     nondeterministic small-step semantics, and in particular when targeting
--     concurrent programs, it can be nonobvious how to account for termination.
--     But as long as we are concerned with sequential programs (i.e., without
--     concurrency), omni-big-step semantics simplify reasoning about
--     nondeterministic termination. *)
-- 프로그램 논리가 발전하는 동안 대부분의 연구는 ‘부분 정확성’ 논리에 집중했다. 설정에 따라 ‘전체
-- 정확성’을 표현하는 일은 훨씬 까다롭다. 비결정적 작은걸음 의미론을 쓰거나 특히 동시 프로그램을
-- 다룰 때는 종료성을 어떻게 나타낼지 자명하지 않다. 다만 동시성이 없는 순차 프로그램을 다루는 한,
-- 옴니 큰걸음 의미론을 사용하면 비결정적 실행의 종료성을 더 쉽게 추론할 수 있다.
-- 
-- (* ================================================================= *)
-- (** ** Structural Rules *)
-- ** 구조 규칙
-- 
-- (** Now that triples are defined, we can state and prove reasoning rules of
--     Separation Logic. This chapter focuses on structural rules; the other rules
--     will be presented in the next chapter. We begin with the statements of the
--     rules and present their proofs afterwards. *)
-- 트리플을 정의했으므로 이제 분리 논리의 추론 규칙을 기술하고 증명할 수 있다. 이 장에서는 구조
-- 규칙에 집중하고 나머지 규칙은 다음 장에서 살펴본다. 먼저 규칙을 제시한 뒤 증명한다.
-- 
-- Module StructuralRules.
-- 
-- (** The frame rule asserts that an arbitrary heap predicate may be added to both
--     the precondition and the postcondition of any triple. *)
-- 프레임 규칙은 임의의 트리플에서 사전조건과 사후조건 양쪽에 임의의 힙 술어를 덧붙일 수 있다고
-- 말한다.
-- 
-- Parameter triple_frame : forall t H Q H',
--   triple t H Q ->
--   triple t (H \* H') (Q \*+ H').
-- 
-- (** The consequence rule asserts, as in Hoare Logic, that the validity of a
--     triple is preserved if we strengthen its precondition or weaken its
--     postcondition. *)
-- 귀결 규칙은 호어 논리에서와 마찬가지로 사전조건을 강화하거나 사후조건을 약화해도 트리플이 여전히
-- 유효하다고 말한다.
-- 
-- Parameter triple_conseq : forall t H' Q' H Q,
--   triple t H' Q' ->
--   H ==> H' ->
--   Q' ===> Q ->
--   triple t H Q.
-- 
-- (** The "extraction rule for pure facts" asserts that a judgment of the form
--     [triple t (\[P] \* H) Q] is derivable from [P -> triple t H Q]. This
--     structural rule captures the extraction of the pure facts out of the
--     precondition of a triple, like [himpl_hstar_hpure_l] for entailments. *)
-- ‘순수 명제 추출 규칙’에 따르면 [P -> triple t H Q]로부터 [triple t (\[P] \* H) Q]를 유도할 수
-- 있다. 함의에 대한 [himpl_hstar_hpure_l]처럼 트리플의 사전조건에서 순수 명제를 꺼내는 구조
-- 규칙이다.
-- 
-- Parameter triple_hpure : forall t (P:Prop) H Q,
--   (P -> triple t H Q) ->
--   triple t (\[P] \* H) Q.
-- 
-- (** The "extraction rule for existentials" asserts that a judgment of the form
--     [triple t (\exists x, J x) Q] is derivable from
--     [forall x, triple t (J x) Q]. Again, this rule is the counterpart of the
--     corresponding rule on entailments, [himpl_hexists_l]. *)
-- ‘존재 변수 추출 규칙’에 따르면 [forall x, triple t (J x) Q]로부터 [triple t (\exists x, J x) Q]를
-- 유도할 수 있다. 함의에 대한 [himpl_hexists_l]에 대응하는 규칙이다.
-- 
-- Parameter triple_hexists : forall t (A:Type) (J:A->hprop) Q,
--   (forall x, triple t (J x) Q) ->
--   triple t (\exists x, J x) Q.
-- 
-- (* ================================================================= *)
-- (** ** Derived Structural Rules *)
-- ** 구조 규칙에서 유도한 규칙
-- 
-- (** Given a triple to be established, is is very unlikely for the frame rule to
--     be applicable directly, because the precondition must be exactly of the form
--     [H \* H'] and the postcondition exactly of the form [Q \*+ H'] for some
--     [H']. For example, the frame rule would not apply to a proof obligation of
--     the form [triple t (H' \* H) (Q \*+ H')] because [H' \* H] does not match
--     [H \* H'].
-- 트리플을 증명할 때 프레임 규칙을 그대로 적용할 수 있는 경우는 드물다. 어떤 [H']에 대해
-- 사전조건이 정확히 [H \* H'] 형태이고 사후조건이 정확히 [Q \*+ H'] 형태여야 하기 때문이다. 예를
-- 들어 [triple t (H' \* H) (Q \*+ H')]라는 목표에서는 [H' \* H]가 [H \* H']와 구문상 일치하지
-- 않으므로 프레임 규칙을 바로 쓸 수 없다.
-- 
--     This limitation rule can be addressed by combining the frame rule and the
--     rule of consequence into a single rule, called the "consequence-frame rule".
--     This rule, shown below, enables deriving a triple from another triple,
--     without syntactic restrictions on the shape of the precondition and
--     postcondition of the two triples involved. *)
-- 프레임 규칙과 귀결 규칙을 하나의 ‘귀결-프레임 규칙’으로 결합하면 이 제약을 없앨 수 있다. 아래
-- 규칙을 사용하면 두 트리플의 사전조건과 사후조건이 어떤 구문 형태인지에 구애받지 않고, 한
-- 트리플로부터 다른 트리플을 유도할 수 있다.
-- 
-- Lemma triple_conseq_frame : forall H2 H1 Q1 t H Q,
--   triple t H1 Q1 ->
--   H ==> H1 \* H2 ->
--   Q1 \*+ H2 ===> Q ->
--   triple t H Q.
-- 
-- (** **** Exercise: 1 star, standard, especially useful (triple_conseq_frame)
-- **** 연습문제: 별 1개, 표준, 특히 유용 (triple_conseq_frame)
-- 
--     Prove the combined consequence-frame rule. *)
-- 귀결 규칙과 프레임 규칙을 결합한 규칙을 증명하라.
-- 
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** The extraction rule [triple_hpure] assumes a precondition of the form
--     [\[P] \* H]. The variant rule [triple_hpure'], stated below, assumes instead
--     a precondition with only the pure part, i.e., of the form [\[P]]. *)
-- 추출 규칙 [triple_hpure]는 [\[P] \* H] 형태의 사전조건을 가정한다. 아래의 변형 [triple_hpure']에서는
-- 순수 부분만 있는 사전조건 [\[P]]를 가정한다.
-- 
-- (** **** Exercise: 1 star, standard, optional (triple_hpure')
-- **** 연습문제: 별 1개, 표준, 선택 (triple_hpure')
-- 
--     Prove that [triple_hpure'] is indeed a corollary of [triple_hpure]. *)
-- [triple_hpure']가 실제로 [triple_hpure]의 따름정리임을 증명하라.
-- 
-- Lemma triple_hpure' : forall t (P:Prop) Q,
--   (P -> triple t \[] Q) ->
--   triple t \[P] Q.
-- Proof using. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- End StructuralRules.
-- 
-- (* ################################################################# *)
-- (** * More Details *)
-- * 더 알아보기
-- 
-- (* ================================================================= *)
-- (** ** Proof of the Consequence Rule *)
-- ** 귀결 규칙의 증명
-- 
-- (** The proof of the consequence rule relies on establishing that the
--     omni-big-step judgment is preserved under weakening its postcondition.
--     Recall that in [eval s t Q1], the postcondition [Q1] is an overapproximation
--     of the set of configurations reachable from [(s,t)]. Thus, if [Q1] is
--     included in a larger set [Q2], then [Q2] is also an overapproximation of the
--     configurations reachable from [(s,t)]. The formalization is a
--     straightforward induction. *)
-- 귀결 규칙을 증명하려면 사후조건을 약화해도 옴니 큰걸음 판단이 보존됨을 보이면 된다.
-- [eval s t Q1]에서 사후조건 [Q1]은 [(s,t)]로부터 도달할 수 있는 구성 집합의 과대 근사다. 따라서
-- [Q1]이 더 큰 집합 [Q2]에 포함되면 [Q2] 역시 [(s,t)]에서 도달할 수 있는 구성들의 과대 근사다.
-- 귀납법으로 이를 곧바로 형식화할 수 있다.
-- 
-- Lemma eval_conseq : forall s t Q1 Q2,
--   eval s t Q1 ->
--   Q1 ===> Q2 ->
--   eval s t Q2.
-- Proof using.
--   introv M W.
--   asserts W': (forall v h, Q1 v h -> Q2 v h). { auto. } clear W.
--   induction M; try solve [ constructors* ].
-- Qed.

theorem eval_conseq {s t Q} (e : Eval s t Q) {Q' : Post}
    (inc : qimpl Q Q') : Eval s t Q' := by
  induction e generalizing Q' with
  | val hp => exact .val (inc _ _ hp)
  | fn hp => exact .fn (inc _ _ hp)
  | fix hp => exact .fix (inc _ _ hp)
  | add hp => exact .add (inc _ _ hp)
  | sub hp => exact .sub (inc _ _ hp)
  | mul hp => exact .mul (inc _ _ hp)
  | lt hp => exact .lt (inc _ _ hp)
  | le hp => exact .le (inc _ _ hp)
  | gt hp => exact .gt (inc _ _ hp)
  | eqLoc hp => exact .eqLoc (inc _ _ hp)
  | neLoc hp => exact .neLoc (inc _ _ hp)
  | appFn _ ih => exact .appFn (ih inc)
  | appFix _ ih => exact .appFix (ih inc)
  | ite _ ih => exact .ite (ih inc)
  | seq first _ _ ih => exact .seq first (fun v h hv => ih v h hv inc)
  | letE first _ _ ih => exact .letE first (fun v h hv => ih v h hv inc)
  | appLeft nv first _ _ ih => exact .appLeft nv first (fun v h hv => ih v h hv inc)
  | div hn hp => exact .div hn (inc _ _ hp)
  | rand hn hp => exact .rand hn (fun x lo hi => inc _ _ (hp x lo hi))
  | alloc hp => exact .alloc (fun p fresh => inc _ _ (hp p fresh))
  | get e hp => exact .get e (inc _ _ hp)
  | set e hp => exact .set e (inc _ _ hp)
  | free e hp => exact .free e (inc _ _ hp)
  | ptrAdd hn hp => exact .ptrAdd hn (inc _ _ hp)
  | allocBlock hn hp => exact .allocBlock hn (fun p nz d => inc _ _ (hp p nz d))
  | deleteBlock d hp => exact .deleteBlock d (inc _ _ hp)

-- 
-- (** From there, it is straightforward to derive the consequence rule. *)
-- 여기서 귀결 규칙을 유도하는 것은 간단하다.
-- 
-- Lemma triple_conseq : forall t H' Q' H Q,
--   triple t H' Q' ->
--   H ==> H' ->
--   Q' ===> Q ->
--   triple t H Q.
-- Proof using. unfolds triple. introv M MH MQ HF. applys* eval_conseq. Qed.

theorem triple_conseq {t P' Q' P Q} (ht : triple t P' Q') (pre : himpl P P')
    (post : qimpl Q' Q) : triple t P Q := fun s hs => eval_conseq (ht s (pre s hs)) post

-- 
-- (* ================================================================= *)
-- (** ** Proof of the Frame Rule *)
-- ** 프레임 규칙의 증명
-- 
-- (** The second key property that we wish to establish is the "frame rule". The
--     frame rule asserts that if a specification [triple H t Q] holds, then one
--     may derive [triple (H \* H') t (Q \*+ H')] for any [H']. Recall from chapter
--     [Hprop] that the operator [Q \*+ H'] is a notation for
--     [fun x => (Q x \* H')].
-- 두 번째로 증명할 핵심 성질은 ‘프레임 규칙’이다. 명세 [triple H t Q]가 성립하면 임의의 [H']에
-- 대해 [triple (H \* H') t (Q \*+ H')]를 유도할 수 있다는 규칙이다. [Hprop] 장에서 보았듯
-- [Q \*+ H']는 [fun x => (Q x \* H')]의 약기다.
-- 
--     Intuitively, if the term [t] executes safely in a heap [H], then this this
--     term should behave similarly in any extension of [H] with a disjoint part
--     [H']. Moreover, its evaluation should leave this piece of state [H']
--     unmodified throughout the execution of [t]. *)
-- 직관적으로 항 [t]가 힙 [H]에서 안전하게 실행된다면, [H]에 겹치지 않는 부분 [H']를 덧붙인 어떤
-- 힙에서도 같은 방식으로 동작해야 한다. 또한 [t]를 평가하는 동안 추가한 상태 [H']는 그대로여야
-- 한다.
-- 
-- (** The crux of the proof of the frame rule is to argue that [eval] is stable
--     under extension with a disjoint piece of heap. *)
-- 프레임 규칙 증명의 핵심은 서로소인 힙 조각을 덧붙여도 [eval]이 보존된다는 점이다.
-- 
-- Lemma eval_frame : forall h1 h2 t Q,
--   eval h1 t Q ->
--   Fmap.disjoint h1 h2 ->
--   eval (h1 \u h2) t (Q \*+ (= h2)).

private def withFrame (Q : Post) (b : State) : Post :=
  fun v h => ∃ a, Q v a ∧ a.disjoint b ∧ h = a.union b

private theorem in_frame {s b : State} {v} {Q : Post} (q : Q v s) (d : s.disjoint b) :
    withFrame Q b v (s.union b) := ⟨s, q, d, rfl⟩

private theorem lookup_union_some {s b : State} {p v} (e : s.lookup p = some v) :
    (s.union b).lookup p = some v := by simp [Heap.union, e]

private theorem frame_absent {s b : State} {p v} (d : s.disjoint b) (e : s.lookup p = some v) :
    b.lookup p = none := (d p).resolve_left (by simp [e])

private theorem frame_write {s b : State} {p v} (d : s.disjoint b) (absent : b.lookup p = none) :
    (s.write p v).disjoint b ∧ (s.union b).write p v = (s.write p v).union b := by
  constructor
  · intro i
    by_cases e : i = p
    · exact Or.inr (e.symm ▸ absent)
    · simpa [Heap.write, e] using d i
  · apply Heap.ext_lookup
    intro i
    by_cases e : i = p
    · subst i
      cases v <;> simp [Heap.write, Heap.union, absent]
    · simp [Heap.write, Heap.union, e]

private theorem eval_with_frame {s t Q} (e : Eval s t Q) (b : State) (d : s.disjoint b) :
    Eval (s.union b) t (withFrame Q b) := by
  induction e with
  | val hp => exact .val (in_frame hp d)
  | fn hp => exact .fn (in_frame hp d)
  | fix hp => exact .fix (in_frame hp d)
  | add hp => exact .add (in_frame hp d)
  | sub hp => exact .sub (in_frame hp d)
  | mul hp => exact .mul (in_frame hp d)
  | lt hp => exact .lt (in_frame hp d)
  | le hp => exact .le (in_frame hp d)
  | gt hp => exact .gt (in_frame hp d)
  | eqLoc hp => exact .eqLoc (in_frame hp d)
  | neLoc hp => exact .neLoc (in_frame hp d)
  | appFn _ ih => exact .appFn (ih d)
  | appFix _ ih => exact .appFix (ih d)
  | ite _ ih => exact .ite (ih d)
  | seq _ _ ih₁ ih₂ =>
    exact .seq (ih₁ d) (fun v _ ⟨h, hv, dh, eq⟩ => eq.symm ▸ ih₂ v h hv dh)
  | letE _ _ ih₁ ih₂ =>
    exact .letE (ih₁ d) (fun v _ ⟨h, hv, dh, eq⟩ => eq.symm ▸ ih₂ v h hv dh)
  | appLeft nv _ _ ih₁ ih₂ =>
    exact .appLeft nv (ih₁ d) (fun v _ ⟨h, hv, dh, eq⟩ => eq.symm ▸ ih₂ v h hv dh)
  | div nz hp => exact .div nz (in_frame hp d)
  | rand lo hp => exact .rand lo (fun x hx hx' => in_frame (hp x hx hx') d)
  | get read hp => exact .get (lookup_union_some read) (in_frame hp d)
  | set read hp =>
    exact .set (lookup_union_some read) ⟨_, hp, (frame_write d (frame_absent d read)).1,
      (frame_write d (frame_absent d read)).2⟩
  | free read hp =>
    obtain ⟨dh, eq⟩ := frame_write (v := none) d (frame_absent d read)
    exact .free (lookup_union_some read) ⟨_, hp, dh, eq⟩
  | alloc hp =>
    apply Eval.alloc
    intro p fresh
    obtain ⟨a₀, b₀⟩ := none_union.mp fresh
    exact ⟨_, hp p a₀, (frame_write d b₀).1, (frame_write d b₀).2⟩
  | ptrAdd lo hp => exact .ptrAdd lo (in_frame hp d)
  | allocBlock hn hp =>
    apply Eval.allocBlock hn
    intro p nz hd
    obtain ⟨a₀, b₀⟩ := disjoint_union_left.mp hd
    exact ⟨_, hp p nz a₀, disjoint_union_left.mpr ⟨fun i => (b₀ i).symm, d⟩,
      (union_assoc _ _ _).symm⟩
  | deleteBlock d₀ hp =>
    obtain ⟨cb, sb⟩ := disjoint_union_left.mp d
    rw [union_assoc]
    exact .deleteBlock (disjoint_union_right.mpr ⟨d₀, cb⟩) (in_frame hp sb)

theorem eval_frame {s t Q} (e : Eval s t Q) (b : State) (d : s.disjoint b) :
    Eval (s.union b) t (fun v => hstar (Q v) (fun h => h = b)) :=
  eval_conseq (eval_with_frame e b d) (fun _ _ ⟨h, hp, dh, eq⟩ => ⟨h, b, hp, rfl, dh, eq⟩)

-- 
-- (** This proof goes by induction. The most interesting step is for allocation.
--     In a derivation built using [eval_ref], we are given as assumption a
--     property that holds for any location [p] fresh from [h1], and we are
--     requested to prove a property that holds for any location [p] fresh from
--     [h1 \u h2]. We are thus restricting the set of [p] that can be considered
--     for allocation, and so the result holds. *)
-- 증명은 귀납법으로 진행하며, 가장 흥미로운 경우는 할당이다. [eval_ref]를 사용한 유도에서 주어진
-- 가정은 [h1]에서 아직 쓰지 않은 모든 주소 [p]에 대해 성립한다. 보일 것은 [h1 \u h2]에서 아직 쓰지
-- 않은 모든 주소 [p]에 대한 성질이다. 할당 후보 [p]의 집합을 더 좁히는 것이므로 결론이 성립한다.
-- 
-- Proof using.
--   introv M HD. gen h2. induction M; intros;
--     try solve [ hint hstar_intro; constructors* ].
--     { rename M into M1, H into M2, IHM into IH1, H0 into IH2.
--     specializes IH1 HD. applys eval_seq IH1. introv HK.
--     lets (h1'&h2'&K1'&K2'&KD&KU): hstar_inv HK. subst. applys* IH2. }
--   { rename M into M1, H into M2, IHM into IH1, H0 into IH2.
--     specializes IH1 HD. applys eval_let IH1. introv HK.
--     lets (h1'&h2'&K1'&K2'&KD&KU): hstar_inv HK. subst. applys* IH2. }
--   { (* Here is the interesting case about allocation. *)
-- 바로 다음이 할당을 다루는 경우다.
--     rename H into M. applys eval_ref. intros p Hp.
--     rewrite Fmap.indom_union_eq in Hp. rew_logic in Hp.
--     destruct Hp as [Hp1 Hp2].
--     rewrite* Fmap.update_union_not_r. applys hstar_intro.
--     { applys* M. } { auto. } { applys* Fmap.disjoint_update_not_r. } }
--   { applys eval_get. { rewrite* Fmap.indom_union_eq. }
--     { rewrite* Fmap.read_union_l. applys* hstar_intro. } }
--   { applys eval_set. { rewrite* Fmap.indom_union_eq. }
--     { rewrite* Fmap.update_union_l. applys hstar_intro.
--       { auto. } { auto. } { applys* Fmap.disjoint_update_l. } } }
--   { applys eval_free. { rewrite* Fmap.indom_union_eq. }
--     { rewrite* Fmap.remove_disjoint_union_l. applys hstar_intro.
--       { auto. } { auto. } { applys* Fmap.disjoint_remove_l. } } }
-- Qed.
-- 
-- (** The frame rule is derived from [eval_frame] and [eval_conseq]. *)
-- [eval_frame]과 [eval_conseq]로부터 프레임 규칙을 유도한다.
-- 
-- Lemma triple_frame : forall t H Q H',
--   triple t H Q ->
--   triple t (H \* H') (Q \*+ H').
-- Proof.
--   introv M. intros h HF. lets (h1&h2&M1&M2&MD&MU): hstar_inv (rm HF).
--   subst. specializes M M1. applys eval_conseq.
--   { applys eval_frame M MD. } { xsimpl. intros h' ->. applys M2. }
-- Qed.

theorem triple_frame {t P Q} (F : HProp Val) (ht : triple t P Q) :
    triple t (hstar P F) (fun v => hstar (Q v) F) := by
  rintro _ ⟨s, b, hp, fb, d, rfl⟩
  exact eval_conseq (eval_with_frame (ht s hp) b d)
    (fun _ _ ⟨h, hp', dh, eq⟩ => ⟨h, b, hp', fb, dh, eq⟩)

theorem triple_conseq_frame {t P P₁ P₂ Q₁ Q} (ht : triple t P₁ Q₁)
    (pre : himpl P (hstar P₁ P₂)) (post : qimpl (fun v => hstar (Q₁ v) P₂) Q) :
    triple t P Q := triple_conseq (triple_frame P₂ ht) pre post

-- 
-- (* ================================================================= *)
-- (** ** Proof of the Extraction Rules *)
-- ** 추출 규칙의 증명
-- 
-- (** The extraction rules are proved by unfolding the definition of [triple] and
--     inverting the hypothesis capturing the fact that the input state satisfies
--     the precondition. *)
-- [triple]의 정의를 펼친 뒤 입력 상태가 사전조건을 만족한다는 가설을 역전하면 추출 규칙을 증명할
-- 수 있다.
-- 
-- Lemma triple_hpure : forall t (P:Prop) H Q,
--   (P -> triple t H Q) ->
--   triple t (\[P] \* H) Q.
-- Proof using.
--   introv M. intros h (h1&h2&M1&M2&D&U). destruct M1 as (M1&HP).
--   lets E: hempty_inv HP. subst. rewrite Fmap.union_empty_l. applys~ M.
-- Qed.

theorem triple_hpure {p : Prop} {t P Q} (ht : p → triple t P Q) :
    triple t (hstar (hpure p) P) Q := by
  intro h pre
  obtain ⟨hp, ph⟩ := (hstar_hpure_l p P h).mp pre
  exact ht hp h ph

theorem triple_hpure' {p : Prop} {t Q} (ht : p → triple t hempty Q) :
    triple t (hpure p) Q := fun h ⟨eq, hp⟩ => ht hp h eq

-- 
-- (** **** Exercise: 1 star, standard, especially useful (triple_hexists)
-- **** 연습문제: 별 1개, 표준, 특히 유용 (triple_hexists)
-- 
--     Prove [triple_hexists]. *)
-- [triple_hexists]를 증명하라.
-- 
-- Lemma triple_hexists : forall t (A:Type) (J:A->hprop) Q,
--   (forall (x:A), triple t (J x) Q) ->
--   triple t (hexists J) Q.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_hexists {J : α → HProp Val} {t Q} (hs : ∀ x, triple t (J x) Q) :
    triple t (hexists J) Q := fun h ⟨x, hx⟩ => hs x h hx

-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Rule for Naming Heaps *)
-- ** 힙에 이름을 붙이는 규칙
-- 
-- (** To prove [triple t H Q], it suffices to show that, for any heap [h]
--     satisfying [H], the triple [triple t (= h) Q] holds. In other words, even
--     though the predicate [triple] abstracts away from the input heap, it remains
--     technically possible to introduce an entity, namely [h], that refers to the
--     specific heap at hand during the evaluation of [t]. (An example use case
--     will appear in a later chapter ([WPsem], lemma [wp_equiv_2]). *)
-- [triple t H Q]를 증명하려면 [H]를 만족하는 모든 힙 [h]에 대해 [triple t (= h) Q]가 성립함을
-- 보이면 된다. 즉, [triple]이 입력 힙을 추상화하더라도, [t]를 평가하는 동안 다루는 구체적인 힙에
-- [h]라는 이름을 붙여 참조할 수 있다. 사용 예는 뒤의 [WPsem] 장에 있는 보조 정리 [wp_equiv_2]에서
-- 만난다.
-- 
-- (** **** Exercise: 1 star, standard, optional (triple_named_heap)
-- **** 연습문제: 별 1개, 표준, 선택 (triple_named_heap)
-- 
--     Prove the reasoning rule [hoare_named_heap]. *)
-- 추론 규칙 [hoare_named_heap]을 증명하라.
-- 
-- Lemma triple_named_heap : forall t H Q,
--   (forall h, H h -> triple t (= h) Q) ->
--   triple t H Q.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_named_heap {t P Q} (ht : ∀ h, P h → triple t (fun s => s = h) Q) :
    triple t P Q := fun h hp => ht h hp h rfl

-- 
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Optional Material *)
-- * 선택 학습
-- 
-- (* ================================================================= *)
-- (** ** An Alternative Structural Rule for Existentials *)
-- ** 존재 양화사에 대한 또 다른 구조 규칙
-- 
-- Module AlternativeExistentialRule.
-- 
-- (** Traditional papers on Separation Logic do not include [triple_hexists], but
--     instead include a rule called here [triple_hexists2], which features an
--     existential quantifier both in the precondition and in the postcondition. As
--     we show next, in the presence of the consequence rule, the two rules are
--     equivalent. *)
-- 초기의 분리 논리 논문에서는 [triple_hexists] 대신 여기서 [triple_hexists2]라고 부르는 규칙을
-- 사용한다. 사전조건과 사후조건 모두에 존재 양화사가 등장하는 규칙이다. 다음에서 보듯 귀결 규칙이
-- 있으면 두 규칙은 동치다.
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (triple_hexists2)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (triple_hexists2)
-- 
--     Using [triple_hexists] and [triple_conseq], as well as the tactic [xsimpl],
--     prove that [triple_hexists2] is derivable. *)
-- [triple_hexists]와 [triple_conseq], 그리고 [xsimpl] 전술을 사용해 [triple_hexists2]를 유도할 수
-- 있음을 증명하라.
-- 
-- Lemma triple_hexists2 : forall A (Hof:A->hprop) (Qof:A->val->hprop) t,
--   (forall x, triple t (Hof x) (Qof x)) ->
--   triple t (\exists x, Hof x) (fun v => \exists x, Qof x v).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_hexists2 {t} {P : α → HProp Val} {Q : α → Post}
    (ht : ∀ x, triple t (P x) (Q x)) : triple t (hexists P) (fun v => hexists fun x => Q x v) :=
  fun s ⟨x, hp⟩ => eval_conseq (ht x s hp) (fun _ _ h => ⟨x, h⟩)

-- 
-- (* [] *)
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (triple_hexists_of_triple_hexists2)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (triple_hexists_of_triple_hexists2)
-- 
--     Reciprocally, using [triple_hexists2] and [triple_conseq], as well as the
--     tactic [xsimpl], prove that [triple_hexists] is derivable. Of course, you
--     may not use [triple_hexists] in this proof.) *)
-- 반대로 [triple_hexists2]와 [triple_conseq], 그리고 [xsimpl] 전술을 사용해 [triple_hexists]를
-- 유도할 수 있음을 증명하라. 물론 이 증명에서는 [triple_hexists]를 사용할 수 없다.
-- 
-- Lemma triple_hexists_of_triple_hexists2 : forall t (A:Type) (Hof:A->hprop) Q,
--   (forall x, triple t (Hof x) Q) ->
--   triple t (\exists x, Hof x) Q.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_hexists_of_triple_hexists2 {t} {P : α → HProp Val} {Q : Post}
    (ht : ∀ x, triple t (P x) Q) : triple t (hexists P) Q := triple_hexists ht

-- 
-- (* [] *)
-- 
-- (** Compared with [triple_hexists2], the formulation of [triple_hexists] is more
--     concise, and is easier to exploit in practice. *)
-- [triple_hexists]는 [triple_hexists2]보다 간결해 실제 증명에서 쓰기 쉽다.
-- 
-- End AlternativeExistentialRule.
-- 
-- (* ================================================================= *)
-- (** ** Small-Step Semantics *)
-- ** 작은걸음 의미론
-- 
-- (** Suppose we have a language with a formal semantics written not in big-step
--     stype but in small-step style. What are the options for formalizing total
--     correctness triples? We discuss two approaches. The first one consists of
--     formally relating the small-step judgment with the omni-big-step judgment.
--     The second consists of directly defining triples in terms of the small-step
--     judgment. Before explaining the two approaches, let us present the
--     formalization of the small-step semantics. *)
-- 언어의 형식 의미론이 큰걸음 방식 대신 작은걸음 방식으로 주어졌다고 하자. 이때 전체 정확성
-- 트리플을 어떻게 형식화할 수 있을까? 두 가지 방법을 살펴본다. 첫째는 작은걸음 판단과 옴니 큰걸음
-- 판단 사이의 관계를 형식적으로 보이는 방법이다. 둘째는 작은걸음 판단으로 트리플을 직접 정의하는
-- 방법이다. 두 방법을 설명하기 전에 작은걸음 의미론의 형식화부터 살펴보자.
-- 
-- (** The judgment [step s t s' t'] describes the small-step reduction relation:
--     it asserts that the program configuration [(s,t)] can take one reduction
--     step to reach the program configuration [(s',t')]. Its definition is
--     standard. *)
-- 판단 [step s t s' t']는 작은걸음 축약 관계를 나타낸다. 프로그램 구성 [(s,t)]가 한 번의 축약으로
-- [(s',t')]에 도달할 수 있다는 뜻이다. 정의는 표준적인 형태다.
-- 
-- Inductive step : heap -> trm -> heap -> trm -> Prop :=

inductive Step : State → Term → State → Term → Prop where
  | seqCtx {s t h t' b} : Step s t h t' → Step s (.seq t b) h (.seq t' b)
  | letCtx {s t h t' x b} : Step s t h t' → Step s (.letE x t b) h (.letE x t' b)
  | fn {s x t} : Step s (.fn x t) s (.val (.fn x t))
  | fix {s f x t} : Step s (.fix f x t) s (.val (.fix f x t))
  | appFn {s x t w} : Step s (.app (.val (.fn x t)) (.val w)) s (subst x w t)
  | appFix {s f x t w} : Step s (.app (.val (.fix f x t)) (.val w)) s (subst x w (subst f (.fix f x t) t))
  | ite {s} {b : Bool} {t e} : Step s (.ite (.val (.bool b)) t e) s (if b then t else e)
  | seq {s v t} : Step s (.seq (.val v) t) s t
  | letE {s x v t} : Step s (.letE x (.val v) t) s (subst x v t)
  | prim {s t h v} : PrimitiveStep s t h v → Step s t h (.val v)

  | appLeft {s f x h f'} : Step s f h f' → Step s (.app f x) h (.app f' x)

-- 
-- (* Context rules *)
-- 문맥 규칙
-- | step_seq_ctx : forall s1 s2 t1 t1' t2,
--     step s1 t1 s2 t1' ->
--     step s1 (trm_seq t1 t2) s2 (trm_seq t1' t2)
-- | step_let_ctx : forall s1 s2 x t1 t1' t2,
--     step s1 t1 s2 t1' ->
--     step s1 (trm_let x t1 t2) s2 (trm_let x t1' t2)
-- 
-- (* Reductions *)
-- 축약
-- | step_fun : forall s x t1,
--     step s (trm_fun x t1) s (val_fun x t1)
-- | step_fix : forall s f x t1,
--     step s (trm_fix f x t1) s (val_fix f x t1)
-- | step_app_fun : forall s v1 v2 x t1,
--     v1 = val_fun x t1 ->
--     step s (trm_app v1 v2) s (subst x v2 t1)
-- | step_app_fix : forall s v1 v2 f x t1,
--     v1 = val_fix f x t1 ->
--     step s (trm_app v1 v2) s (subst x v2 (subst f v1 t1))
-- | step_if : forall s b t1 t2,
--     step s (trm_if (val_bool b) t1 t2) s (if b then t1 else t2)
-- | step_seq : forall s t2 v1,
--     step s (trm_seq v1 t2) s t2
-- | step_let : forall s x t2 v1,
--     step s (trm_let x v1 t2) s (subst x v1 t2)
-- 
-- (* Primitive operations *)
-- 기본 연산
-- | step_add : forall s n1 n2,
--     step s (val_add (val_int n1) (val_int n2)) s (val_int (n1 + n2))
-- | step_div : forall s n1 n2,
--     n2 <> 0 ->
--     step s (val_div (val_int n1) (val_int n2)) s (Z.quot n1 n2)
-- | step_rand : forall s n n1,
--     0 <= n1 < n ->
--     step s (val_rand (val_int n)) s (val_int n1)
-- | step_ref : forall s v p,
--     ~ Fmap.indom s p ->
--     step s (val_ref v) (Fmap.update s p v) (val_loc p)
-- | step_get : forall s p,
--     Fmap.indom s p ->
--     step s (val_get (val_loc p)) s (Fmap.read s p)
-- | step_set : forall s p v,
--     Fmap.indom s p ->
--     step s (val_set (val_loc p) v) (Fmap.update s p v) val_unit
-- | step_free : forall s p,
--     Fmap.indom s p ->
--     step s (val_free (val_loc p)) (Fmap.remove s p) val_unit.
-- 
-- (** The judgment [steps s t s' t'] corresponds to the reflexive and transitive
--     closure of [step]. Concretely, it asserts that the configuration [(s,t)] can
--     reduce in zero, one, or several steps to [(s',t')]. *)
-- 판단 [steps s t s' t']는 [step]의 반사·추이 폐포다. 즉, 구성 [(s,t)]가 0번, 1번 또는 그 이상의
-- 축약을 거쳐 [(s',t')]에 도달할 수 있다는 뜻이다.
-- 
-- Inductive steps : heap -> trm -> heap -> trm -> Prop :=
--   | steps_refl : forall s t,
--       steps s t s t
--   | steps_step : forall s1 s2 s3 t1 t2 t3,
--       step s1 t1 s2 t2 ->
--       steps s2 t2 s3 t3 ->
--       steps s1 t1 s3 t3.

inductive Steps : State → Term → State → Term → Prop where
  | refl {s t} : Steps s t s t
  | more {s t h u k v} : Step s t h u → Steps h u k v → Steps s t k v

-- 
-- Lemma steps_of_step : forall s1 s2 t1 t2,
--   step s1 t1 s2 t2 ->
--   steps s1 t1 s2 t2.
-- Proof using. introv M. applys steps_step M. applys steps_refl. Qed.

theorem steps_of_step {s t h u} (one : Step s t h u) : Steps s t h u := .more one .refl

-- 
-- Lemma steps_trans : forall s1 s2 s3 t1 t2 t3,
--   steps s1 t1 s2 t2 ->
--   steps s2 t2 s3 t3 ->
--   steps s1 t1 s3 t3.
-- Proof using.
--   introv M1. induction M1; introv M2. { auto. } { constructors*. }
-- Qed.

theorem steps_trans {s t h u k v} (a : Steps s t h u) (b : Steps h u k v) : Steps s t k v := by
  induction a with
  | refl => exact b
  | more one _ ih => exact .more one (ih b)

-- 
-- (** The predicate [trm_is_val t] asserts that [t] is a value. *)
-- 술어 [trm_is_val t]는 [t]가 값이라는 뜻이다.
-- 
-- Definition trm_is_val (t:trm) : Prop :=
--   match t with trm_val v => True | _ => False end.

def trm_is_val : Term → Prop
  | .val _ => True
  | _ => False

-- 
-- (** Consider a configuration [(s,t)], where [t] is not a value. If this
--     configuration cannot take any reduction step, it is said to be _stuck_.
--     Conversely, a configuration [(s,t)] that can take a step is said to be
--     _reducible_. *)
-- [t]가 값이 아닌 구성 [(s,t)]를 생각하자. 한 단계도 축약할 수 없다면 그 구성이 _막혔다(stuck)_고
-- 한다. 반대로 [(s,t)]에서 한 단계 진행할 수 있으면 _축약 가능하다(reducible)_고 한다.
-- 
-- Definition reducible (s:heap) (t:trm) : Prop :=
--   exists s' t', step s t s' t'.

def reducible (s : State) (t : Term) := ∃ h u, Step s t h u

-- 
-- (** Values are not reducible. *)
-- 값은 축약할 수 없다.
-- 
-- Lemma reducible_val_inv : forall s v,
--   ~ reducible s v.
-- Proof using. introv (s'&t'&M). inverts M. Qed.

theorem reducible_val_inv (s : State) (v : Val) : ¬ reducible s (.val v) := by
  rintro ⟨_, _, st⟩
  cases st with
  | prim hp => cases hp

-- 
-- (** The predicate [notstuck s t] asserts that either [t] is a value or [t] is
--     reducible. *)
-- 술어 [notstuck s t]는 [t]가 값이거나 [t]가 축약 가능하다는 뜻이다.
-- 
-- Definition notstuck (s:heap) (t:trm) : Prop :=
--   trm_is_val t \/ reducible s t.

def notstuck (s : State) (t : Term) := trm_is_val t ∨ reducible s t

-- 
-- (* ================================================================= *)
-- (** ** Equivalence Between Small-Step and Omni-Big-Step *)
-- ** 작은걸음 의미론과 옴니 큰걸음 의미론의 동치
-- 
-- (** If we consider the omni-big-step semantics to be the starting point of a
--     development, then the definition of [triple] is obviously sound with respect
--     to that semantics, as it concludes [eval s t Q]. If, however, we consider
--     the small-step semantics to be the starting point, then to establish
--     soundness it is required to prove that [triple t H Q] ensures that all
--     possible evaluations of [t] in a heap satisfying [H] are: (1) terminating,
--     and (2) guaranteed to reach a value; moreover, (3) this value and the final
--     state obtained must satisfy the postconditon [Q]. We begin by formalizing
--     each of these properties. *)
-- 옴니 큰걸음 의미론을 출발점으로 삼으면 [triple]의 정의는 곧바로 이 의미론에 대해 건전하다. 결론
-- 자체가 [eval s t Q]이기 때문이다. 작은걸음 의미론에서 출발할 때는 [triple t H Q]가 다음을
-- 보장함을 증명해야 한다. [H]를 만족하는 힙에서 [t]를 평가하는 모든 경우에 (1) 실행이 종료하고,
-- (2) 반드시 어떤 값에 도달하며, (3) 그 값과 최종 상태가 사후조건 [Q]를 만족해야 한다. 먼저 각
-- 성질을 형식화한다.
-- 
-- (** The judgment [terminates s t] is defined inductively. The execution starting
--     from [(s,t)] terminates if any possible step leads to a configuration that
--     terminates. Note that a configuration that has reached a value cannot take a
--     step, hence is considered terminating. *)
-- 판단 [terminates s t]는 귀납적으로 정의한다. [(s,t)]에서 가능한 모든 한 걸음이 종료하는 구성으로
-- 이어지면 [(s,t)]에서 시작한 실행도 종료한다. 이미 값에 도달한 구성에서는 한 걸음도 진행할 수
-- 없으므로 종료하는 것으로 간주한다.
-- 
-- Inductive terminates : heap->trm->Prop :=
--   | terminates_step : forall s t,
--       (forall s' t', step s t s' t' -> terminates s' t') ->
--       terminates s t.

inductive Terminates : State → Term → Prop where
  | step {s t} : (∀ h u, Step s t h u → Terminates h u) → Terminates s t

-- 
-- (** The judgment [safe s t] asserts that no execution may reach a stuck term. In
--     other words, for any configuration [(s',t')] reachable from [(s,t)], it is
--     the case that the configuration [(s',t')] is either a value or is reducible.
-- 판단 [safe s t]는 어떤 실행도 막힌 항에 도달할 수 없다는 뜻이다. 다시 말해 [(s,t)]에서 도달할 수
-- 있는 모든 구성 [(s',t')]에서 이미 값에 도달했거나 [(s',t')]를 더 축약할 수 있다.
--     *)
-- 
-- Definition safe (s:heap) (t:trm) : Prop :=
--   forall s' t', steps s t s' t' -> notstuck s' t'.

def safe (s : State) (t : Term) := ∀ h u, Steps s t h u → notstuck h u

-- 
-- (** The judgment [correct s t Q] asserts that if the execution of [(s,t)]
--     reaches a final configuration, then this final configuration satisfies [Q].
-- 판단 [correct s t Q]는 [(s,t)]에서 시작한 실행이 최종 구성에 도달하면 그 구성이 [Q]를 만족한다는
-- 뜻이다.
--     *)
-- 
-- Definition correct (s:heap) (t:trm) (Q:val->hprop) : Prop :=
--   forall s' v, steps s t s' v -> Q v s'.

def correct (s : State) (t : Term) (Q : Post) := ∀ h v, Steps s t h (.val v) → Q v h

-- 
-- (** The conjunction of [safe] and [correct] corresponds to "partial
--     correctness". The conjunction of [safe], [correct] and [terminates]
--     corresponds to "total correctness". The soundness theorem that we aim for
--     establishes that [triple t H Q] entails total correctness.
-- [safe]와 [correct]를 함께 요구하면 ‘부분 정확성’이고, [safe], [correct], [terminates]를 모두
-- 요구하면 ‘전체 정확성’이다. 우리가 보일 건전성 정리는 [triple t H Q]가 전체 정확성을 함의한다는
-- 것이다.
-- 
--     triple t H Q ->
--     forall s, H s -> terminates s t /\ safe s t /\ correct s t Q.
-- 
--     To prove soundness, we introduce an inductively predicate, named [seval],
--     which captures total correctness in small-step style. On the one hand, we
--     prove that [seval] entails [safe], [correct], and [terminates]. On the other
--     hand, we prove that [seval] is related to the omni-big-step judgment,
--     [eval].
-- 건전성을 증명하기 위해 작은걸음 방식으로 전체 정확성을 표현하는 귀납적 술어 [seval]을 도입한다.
-- 먼저 [seval]이 [safe], [correct], [terminates]를 모두 함의함을 증명하고, 이어서 [seval]이 옴니
-- 큰걸음 판단 [eval]과 어떻게 연결되는지 증명한다.
-- 
--     The judgment [seval s t Q] asserts that any execution of [(s,t)] terminates
--     and reaches a configuration satisfying [Q]. In the "base" case,
--     [seval s v Q] holds if the terminal configuration [(s,v)] satisfies [Q]. In
--     the "step" case, [seval s t Q] holds if (1) the configuration [(s,t)] is
--     reducible, and (2) if for any step that [(s,t)] may take to [(s',t')], the
--     predicate [seval s' t' Q] holds. *)
-- 판단 [seval s t Q]는 [(s,t)]에서 시작하는 모든 실행이 종료하며 [Q]를 만족하는 구성에 도달한다는
-- 뜻이다. ‘기초’ 경우에는 최종 구성 [(s,v)]가 [Q]를 만족하면 [seval s v Q]가 성립한다. ‘단계’
-- 경우에는 두 조건이 갖추어지면 [seval s t Q]가 성립한다. 첫째, 구성 [(s,t)]를 축약할 수 있어야
-- 한다. 둘째, [(s,t)]에서 한 걸음에 도달할 수 있는 모든 [(s',t')]에 대해 [seval s' t' Q]가
-- 성립해야 한다.
-- 
-- Inductive seval : heap->trm->(val->hprop)->Prop :=
--   | seval_val : forall s v Q,
--       Q v s ->
--       seval s v Q
--   | seval_step : forall s t Q,
--       reducible s t -> (* (exists s' t', step s t s' t') *)
--       (forall s' t', step s t s' t' -> seval s' t' Q) ->
--       seval s t Q.

inductive SEval : State → Term → Post → Prop where
  | val {s v} {Q : Post} : Q v s → SEval s (.val v) Q
  | step {s t Q} : reducible s t → (∀ h u, Step s t h u → SEval h u Q) → SEval s t Q

-- 
-- (** **** Exercise: 2 stars, standard, optional (seval_val_inv)
-- **** 연습문제: 별 2개, 표준, 선택 (seval_val_inv)
-- 
--     As a warm-up to get some familiary with [seval], prove the following
--     inversion lemma, which asserts that, given a value [v], the property
--     [seval s v Q] implies [Q s v]. *)
-- [seval]에 익숙해지기 위한 준비로 다음 역전 보조정리를 증명하라. 값 [v]에 대해 [seval s v Q]가
-- 성립하면 [Q s v]가 성립한다는 명제다.
-- 
-- Lemma seval_val_inv : forall s v Q,
--   seval s v Q ->
--   Q v s.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem seval_val_inv {s v Q} (e : SEval s (.val v) Q) : Q v s := by
  cases e with
  | val post => exact post
  | step red _ => exact False.elim (reducible_val_inv _ _ red)

-- 
-- (** [] *)
-- 
-- (** We begin with the three key properties of [seval]: termination, safety, and
--     correctness. *)
-- 먼저 [seval]의 세 가지 핵심 성질인 종료성, 안전성, 정확성을 살펴보자.
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (seval_terminates)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (seval_terminates)
-- 
--     Prove that [seval] captures termination. *)
-- [seval]이 종료성을 보장함을 증명하라.
-- 
-- Lemma seval_terminates : forall s t Q,
--   seval s t Q ->
--   terminates s t.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem seval_terminates {s t Q} (e : SEval s t Q) : Terminates s t := by
  sorry

-- 
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, especially useful (seval_safe)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (seval_safe)
-- 
--     Prove that [seval] captures safety. *)
-- [seval]이 안전성을 보장함을 증명하라.
-- 
-- Lemma seval_safe : forall s t Q,
--   seval s t Q ->
--   safe s t.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem seval_safe {s t Q} (e : SEval s t Q) : safe s t := by
  sorry

-- 
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, especially useful (seval_correct)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (seval_correct)
-- 
--     Prove that [seval] captures correctness. *)
-- [seval]이 정확성을 보장함을 증명하라.
-- 
-- Lemma seval_correct : forall s t Q,
--   seval s t Q ->
--   correct s t Q.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem seval_correct {s t Q} (e : SEval s t Q) : correct s t Q := by
  sorry

-- 
-- (** [] *)
-- 
-- (** We can group the three results into a soundness theorem for [seval]. *)
-- 세 결과를 묶으면 [seval]의 건전성 정리를 얻는다.
-- 
-- Lemma seval_sound : forall s t Q,
--   seval s t Q ->
--   terminates s t /\ safe s t /\ correct s t Q.
-- Proof using.
--   introv M. splits.
--   { applys* seval_terminates. }
--   { applys* seval_safe. }
--   { applys* seval_correct. }
-- Qed.

theorem seval_sound {s t Q} (e : SEval s t Q) : Terminates s t ∧ safe s t ∧ correct s t Q :=
  ⟨seval_terminates e, seval_safe e, seval_correct e⟩

-- 
-- (** We now establish that the omni-big-step evaluation judgment entails the
--     small-step-based [seval] judgment. The proof is carried out by induction on
--     the omni-big-step relation. It relies on a number of auxiliary results
--     establishing that, for each term construct, the [seval] judgment admits an
--     evaluation rule that mimics the omni-big-step evaluation rule. We begin with
--     the statements of the auxiliary lemmas. *)
-- 이제 옴니 큰걸음 평가 판단이 작은걸음에 기반한 [seval] 판단을 함의함을 보인다. 옴니 큰걸음
-- 관계에 대한 귀납법으로 증명한다. 여기에는 항의 각 구문에 대해 옴니 큰걸음 평가 규칙에 대응하는
-- [seval]의 평가 규칙이 성립한다는 보조정리들이 필요하다. 먼저 이 보조정리들의 명제를 살펴보자.
-- 
-- Lemma seval_fun : forall s x t1 Q,
--   Q (val_fun x t1) s ->
--   seval s (trm_fun x t1) Q.
-- Proof using.
--   introv M. applys seval_step.
--   { do 2 esplit. constructor. }
--   { introv R. inverts R. { applys seval_val. applys M. } }
-- Qed.

private theorem seval_single {s t h u Q} (can : Step s t h u)
    (only : ∀ h' u', Step s t h' u' → h' = h ∧ u' = u) (e : SEval h u Q) :
    SEval s t Q := by
  refine .step ⟨h, u, can⟩ ?_
  intro h' u' st
  obtain ⟨rfl, rfl⟩ := only h' u' st
  exact e

theorem seval_fun {s x t} {Q : Post} (hp : Q (.fn x t) s) :
    SEval s (.fn x t) Q := by
  refine seval_single Step.fn ?_ (SEval.val hp)
  intro _ _ st
  cases st with
  | fn => exact ⟨rfl, rfl⟩
  | prim prim => cases prim

-- 
-- Lemma seval_fix : forall s f x t1 Q,
--   Q (val_fix f x t1) s ->
--   seval s (trm_fix f x t1) Q.
-- Proof using.
--   introv M. applys seval_step.
--   { do 2 esplit. constructor. }
--   { introv R. inverts R. { applys seval_val. applys M. } }
-- Qed.

theorem seval_fix {s f x t} {Q : Post} (hp : Q (.fix f x t) s) :
    SEval s (.fix f x t) Q := by
  refine seval_single Step.fix ?_ (SEval.val hp)
  intro _ _ st
  cases st with
  | fix => exact ⟨rfl, rfl⟩
  | prim prim => cases prim

-- 
-- Lemma seval_app_fun : forall s x v1 v2 t1 Q,
--   v1 = val_fun x t1 ->
--   seval s (subst x v2 t1) Q ->
--   seval s (trm_app v1 v2) Q.
-- Proof using.
--   introv E M. applys seval_step.
--   { do 2 esplit. applys* step_app_fun. }
--   { introv R. invert R; try solve [intros; false].     introv -> -> -> -> -> R. inverts E. applys M. }
-- Qed.

theorem seval_app_fun {s x t v Q} (e : SEval s (subst x v t) Q) :
    SEval s (.app (.val (.fn x t)) (.val v)) Q := by
  refine seval_single Step.appFn ?_ e
  intro _ _ st
  cases st with
  | appFn => exact ⟨rfl, rfl⟩
  | prim prim => cases prim
  | appLeft inner => exact False.elim (reducible_val_inv _ _ ⟨_, _, inner⟩)

-- 
-- Lemma seval_app_fix : forall s f x v1 v2 t1 Q,
--   v1 = val_fix f x t1 ->
--   seval s (subst x v2 (subst f v1 t1)) Q ->
--   seval s (trm_app v1 v2) Q.
-- Proof using.
--   introv E M. applys seval_step.
--   { do 2 esplit. applys* step_app_fix. }
--   { introv R. invert R; try solve [intros; false].     introv -> -> -> -> -> R. inverts E. applys M. }
-- Qed.

theorem seval_app_fix {s f x t v Q} (e : SEval s (subst x v (subst f (.fix f x t) t)) Q) :
    SEval s (.app (.val (.fix f x t)) (.val v)) Q := by
  refine seval_single Step.appFix ?_ e
  intro _ _ st
  cases st with
  | appFix => exact ⟨rfl, rfl⟩
  | prim prim => cases prim
  | appLeft inner => exact False.elim (reducible_val_inv _ _ ⟨_, _, inner⟩)

-- 
-- (** **** Exercise: 5 stars, standard, especially useful (seval_seq)
-- **** 연습문제: 별 5개, 표준, 특히 유용 (seval_seq)
-- 
--     Prove the big-step reasoning rule for sequence for [seval]. *)
-- [seval]에서 순차 실행에 대한 큰걸음 추론 규칙을 증명하라.
-- 
-- Lemma seval_seq : forall s t1 t2 Q1 Q,
--   seval s t1 Q1 ->
--   (forall s1 v1, Q1 v1 s1 -> seval s1 t2 Q) ->
--   seval s (trm_seq t1 t2) Q.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem seval_seq {s t₁ t₂ Q Q₁} (first : SEval s t₁ Q₁)
    (next : ∀ h v, Q₁ v h → SEval h t₂ Q) : SEval s (.seq t₁ t₂) Q := by
  induction first with
  | val hp =>
    refine seval_single Step.seq ?_ (next _ _ hp)
    intro _ _ st
    cases st with
    | seq => exact ⟨rfl, rfl⟩
    | seqCtx inner => exact False.elim (reducible_val_inv _ _ ⟨_, _, inner⟩)
    | prim prim => cases prim
  | step red _ ih =>
    obtain ⟨h, t, head⟩ := red
    refine SEval.step ⟨_, _, Step.seqCtx head⟩ ?_
    intro _ _ st
    cases st with
    | seqCtx inner => exact ih _ _ inner next
    | seq => exact False.elim (reducible_val_inv _ _ ⟨_, _, head⟩)
    | prim prim => cases prim

-- 
-- (** [] *)
-- 
-- (** **** Exercise: 5 stars, standard, optional (seval_let)
-- **** 연습문제: 별 5개, 표준, 선택 (seval_let)
-- 
--     The proof of [seval_let] is the same as that of [seval_seq]. We also present
--     it as an exercise to avoid giving away the solution. *)
-- [seval_let]의 증명은 [seval_seq]의 증명과 같다. 앞 문제의 풀이가 드러나지 않도록 이것도
-- 연습문제로 둔다.
-- 
-- Lemma seval_let : forall s x t1 t2 Q1 Q,
--   seval s t1 Q1 ->
--   (forall s1 v1, Q1 v1 s1 -> seval s1 (subst x v1 t2) Q) ->
--   seval s (trm_let x t1 t2) Q.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem seval_let {s x t₁ t₂ Q Q₁} (first : SEval s t₁ Q₁)
    (next : ∀ h v, Q₁ v h → SEval h (subst x v t₂) Q) : SEval s (.letE x t₁ t₂) Q := by
  induction first with
  | val hp =>
    refine seval_single Step.letE ?_ (next _ _ hp)
    intro _ _ st
    cases st with
    | letE => exact ⟨rfl, rfl⟩
    | letCtx inner => exact False.elim (reducible_val_inv _ _ ⟨_, _, inner⟩)
    | prim prim => cases prim
  | step red _ ih =>
    obtain ⟨h, t, head⟩ := red
    refine SEval.step ⟨_, _, Step.letCtx head⟩ ?_
    intro _ _ st
    cases st with
    | letCtx inner => exact ih _ _ inner next
    | letE => exact False.elim (reducible_val_inv _ _ ⟨_, _, head⟩)
    | prim prim => cases prim

-- 
-- (** [] *)
-- 
-- Lemma seval_if : forall s b t1 t2 Q,
--   seval s (if b then t1 else t2) Q ->
--   seval s (trm_if b t1 t2) Q.
-- Proof using.
--   introv M. applys seval_step.
--   { do 2 esplit. constructors*. }
--   { introv R. inverts R; tryfalse. { applys M. } }
-- Qed.

theorem seval_if {s t₁ t₂ Q} {b : Bool} (e : SEval s (if b then t₁ else t₂) Q) :
    SEval s (.ite (.val (.bool b)) t₁ t₂) Q := by
  refine seval_single Step.ite ?_ e
  intro _ _ st
  cases st with
  | ite => exact ⟨rfl, rfl⟩
  | prim prim => cases prim

-- 
-- (** We are now ready to prove by induction that the omni-big-step judgment
--     entails the small-step-based judgment [seval]. Note that the reciprocal
--     entailment also holds, however it is not needed for establishing soundness.
-- 이제 옴니 큰걸음 판단이 작은걸음 기반 판단 [seval]을 함의함을 귀납법으로 증명할 준비가 되었다.
-- 역방향 함의도 성립하지만 건전성을 증명하는 데 필요하지는 않다.
--     *)
-- 
-- Lemma seval_of_eval : forall s t Q,
--   eval s t Q ->
--   seval s t Q.
-- Proof using.
--   introv M. induction M.
--   { applys* seval_val. }
--   { applys* seval_fun. }
--   { applys* seval_fix. }
--   { applys* seval_app_fun. }
--   { applys* seval_app_fix. }
--   { applys* seval_seq. }
--   { applys* seval_let. }
--   { applys* seval_if. }
--   { applys seval_step.
--     { do 2 esplit. applys* step_add. }
--     { introv K. inverts K. applys* seval_val. } }
--   { applys seval_step.
--     { do 2 esplit. applys* step_div. }
--     { introv K. inverts K. applys* seval_val. } }
--   { applys seval_step.
--     { do 2 esplit. applys* step_rand 0. math. }
--     { introv K. inverts K; tryfalse. applys* seval_val. } }
--   { applys seval_step.
--     { forwards~ (p&D&N): (exists_fresh null s).
--       do 2 esplit. applys* step_ref. }
--     { introv K. inverts K; tryfalse. applys* seval_val. } }
--   { applys seval_step.
--     { do 2 esplit. applys* step_get. }
--     { introv K. inverts K; tryfalse. applys* seval_val. } }
--   { applys seval_step.
--     { do 2 esplit. applys* step_set. }
--     { introv K. inverts K; tryfalse. applys* seval_val. } }
--   { applys seval_step.
--     { do 2 esplit. applys* step_free. }
--     { introv K. inverts K; tryfalse. applys* seval_val. } }
-- Qed.

private theorem cell_at_base (p : Nat) (v : Val) (xs : List Val) :
    (cells p (v :: xs)).lookup p = some v := by
  simp [cells, Heap.union, Heap.single, Heap.write]

private theorem cells_outside (p i : Nat) (xs : List Val)
    (out : i < p ∨ p + xs.length ≤ i) : (cells p xs).lookup i = none := by
  induction xs generalizing p with
  | nil => rfl
  | cons v xs ih =>
    simp only [List.length_cons] at out
    have ne : i ≠ p := by omega
    have tail := ih (p + 1) (by omega)
    simp [cells, Heap.single, Heap.write, Heap.empty, Heap.union, ne, tail]

private theorem cells_inside (p i : Nat) (xs : List Val) (lo : p ≤ i)
    (hi : i < p + xs.length) : ∃ v, (cells p xs).lookup i = some v := by
  induction xs generalizing p with
  | nil => simp at hi; omega
  | cons x xs ih =>
    by_cases atBase : i = p
    · subst i; exact ⟨x, cell_at_base p x xs⟩
    · obtain ⟨v, hv⟩ := ih (p + 1) (by omega) (by simp at hi; omega)
      exact ⟨v, by simp [cells, Heap.single, Heap.write, Heap.empty, Heap.union, atBase, hv]⟩

private theorem delete_result_unique {p : Nat} {xs ys : List Val} {s h : State}
    (same : (cells p (.int xs.length :: xs)).union s = (cells p (.int ys.length :: ys)).union h)
    (ds : (cells p (.int xs.length :: xs)).disjoint s)
    (dh : (cells p (.int ys.length :: ys)).disjoint h) : s = h := by
  have valEq := congrArg (fun m : State => m.lookup p) same
  simp only [Heap.union, cell_at_base, Option.orElse_some] at valEq
  have len : xs.length = ys.length := by injection valEq with v; injection v with n; omega
  apply Heap.ext_lookup
  intro i
  by_cases inside : p ≤ i ∧ i < p + xs.length + 1
  · obtain ⟨v, hv⟩ := cells_inside p i (.int xs.length :: xs) inside.1 (by simp; omega)
    obtain ⟨w, hw⟩ := cells_inside p i (.int ys.length :: ys) inside.1 (by simp; omega)
    rw [frame_absent ds hv, frame_absent dh hw]
  · have ho := cells_outside p i (.int xs.length :: xs) (by simp; omega)
    have ho' := cells_outside p i (.int ys.length :: ys) (by simp; omega)
    have eq := congrArg (fun m : State => m.lookup i) same
    simpa [Heap.union, ho, ho'] using eq

private theorem fresh_cells (s : State) (xs : List Val) : ∃ p, p ≠ 0 ∧ s.disjoint (cells p xs) := by
  obtain ⟨n, bound⟩ := s.bounded
  refine ⟨n + 1, Nat.succ_ne_zero _, ?_⟩
  intro i
  by_cases small : i < n + 1
  · exact Or.inr (cells_outside _ _ _ (Or.inl small))
  · exact Or.inl (bound i (by omega))

private theorem primitive_head_stuck {s f x h v} (pr : PrimitiveStep s (.app f x) h v) :
    ∀ s', ¬ reducible s' f := by
  cases pr <;> rintro s' ⟨k, u, st⟩ <;> cases st <;>
    first
    | (rename_i inner; exact reducible_val_inv _ _ ⟨_, _, inner⟩)
    | (rename_i pr; cases pr)

private theorem primitive_step_only {s s' t h v k u} (pr : PrimitiveStep s t h v)
    (st : Step s' t k u) : ∃ w, u = .val w ∧ PrimitiveStep s' t k w := by
  cases st with
  | prim hp => exact ⟨_, rfl, hp⟩
  | appLeft inner => exact False.elim (primitive_head_stuck pr _ ⟨_, _, inner⟩)
  | _ => cases pr

private theorem seval_primitive {s t Q} {h v} (pr : PrimitiveStep s t h v)
    (post : ∀ k w, PrimitiveStep s t k w → Q w k) : SEval s t Q := by
  refine .step ⟨h, .val v, .prim pr⟩ ?_
  intro k u st
  obtain ⟨w, rfl, eval⟩ := primitive_step_only pr st
  exact .val (post k w eval)

private theorem seval_app_left {s f x R Q} (first : SEval s f R)
    (next : ∀ v h, R v h → SEval h (.app (.val v) x) Q) : SEval s (.app f x) Q := by
  induction first with
  | val hp => exact next _ _ hp
  | step red _ ih =>
    obtain ⟨h, u, head⟩ := red
    refine .step ⟨_, _, .appLeft head⟩ ?_
    intro _ _ st
    cases st with
    | appLeft inner => exact ih _ _ inner next
    | prim pr => exact False.elim (primitive_head_stuck pr _ ⟨_, _, head⟩)
    | appFn => exact False.elim (reducible_val_inv _ _ ⟨_, _, head⟩)
    | appFix => exact False.elim (reducible_val_inv _ _ ⟨_, _, head⟩)

theorem seval_of_eval {s t Q} (e : Eval s t Q) : SEval s t Q := by
  induction e with
  | val hp => exact .val hp
  | fn hp => exact seval_fun hp
  | fix hp => exact seval_fix hp
  | appFn _ ih => exact seval_app_fun ih
  | appFix _ ih => exact seval_app_fix ih
  | seq _ _ ih₁ ih₂ => exact seval_seq ih₁ (fun h v hv => ih₂ v h hv)
  | letE _ _ ih₁ ih₂ => exact seval_let ih₁ (fun h v hv => ih₂ v h hv)
  | ite _ ih => exact seval_if ih
  | appLeft _ _ _ ih₁ ih₂ => exact seval_app_left ih₁ ih₂
  | add hp => exact seval_primitive .add (fun _ _ pr => by cases pr; exact hp)
  | sub hp => exact seval_primitive .sub (fun _ _ pr => by cases pr; exact hp)
  | mul hp => exact seval_primitive .mul (fun _ _ pr => by cases pr; exact hp)
  | lt hp => exact seval_primitive .lt (fun _ _ pr => by cases pr; exact hp)
  | le hp => exact seval_primitive .le (fun _ _ pr => by cases pr; exact hp)
  | gt hp => exact seval_primitive .gt (fun _ _ pr => by cases pr; exact hp)
  | eqLoc hp => exact seval_primitive .eqLoc (fun _ _ pr => by cases pr; exact hp)
  | neLoc hp => exact seval_primitive .neLoc (fun _ _ pr => by cases pr; exact hp)
  | div nz hp => exact seval_primitive (.div nz) (fun _ _ pr => by cases pr; exact hp)
  | ptrAdd lo hp => exact seval_primitive (.ptrAdd lo) (fun _ _ pr => by cases pr; exact hp)
  | rand hn hp =>
    exact seval_primitive (.rand (x := 0) (by decide) hn)
      (fun _ _ pr => by cases pr with | rand lo hi => exact hp _ lo hi)
  | @alloc s v Q hp =>
    obtain ⟨n, bound⟩ := s.bounded
    exact seval_primitive (.alloc (v := v) (bound n (Nat.le_refl _)))
      (fun _ _ pr => by cases pr with | alloc fresh => exact hp _ fresh)
  | get read hp =>
    refine seval_primitive (.get read) ?_
    intro _ _ pr
    cases pr with
    | get read' => rw [read] at read'; cases read'; exact hp
  | set read hp => exact seval_primitive (.set read) (fun _ _ pr => by cases pr; exact hp)
  | free read hp => exact seval_primitive (.free read) (fun _ _ pr => by cases pr; exact hp)
  | @allocBlock s n Q hn hp =>
    obtain ⟨p, nz, d⟩ := fresh_cells s (List.replicate n.toNat .uninit)
    refine seval_primitive (.allocBlock hn nz d) ?_
    intro _ _ pr
    cases pr with
    | allocBlock _ nz' d' => exact hp _ nz' d'
  | @deleteBlock s p xs Q d hp =>
    apply seval_primitive (PrimitiveStep.deleteBlock d)
    intro k w pr
    generalize he : (cells p (.int xs.length :: xs)).union s = whole at pr
    cases pr with
    | deleteBlock d' =>
      have eq := delete_result_unique he d d'
      exact eq ▸ hp

-- 
-- (** Putting it all together, we conclude on the soundness of Separation Logic
--     with respect to the small-step semantics defined by the relation [step]. *)
-- 이 결과들을 종합하면 관계 [step]으로 정의한 작은걸음 의미론에 대해 분리 논리가 건전하다는 결론을
-- 얻는다.
-- 
-- Lemma soundness_small_step : forall t H Q,
--   triple t H Q ->
--   forall s, H s -> terminates s t /\ safe s t /\ correct s t Q.
-- Proof using.
--   unfold triple. introv M Hs. specializes M Hs.
--   lets R: seval_of_eval M. applys seval_sound R.
-- Qed.

theorem soundness_small_step {t H Q} (ht : triple t H Q) {s} (hp : H s) :
    Terminates s t ∧ safe s t ∧ correct s t Q := seval_sound (seval_of_eval (ht s hp))

-- 
-- (* ================================================================= *)
-- (** ** Small-Step-Based Triples *)
-- ** 작은걸음에 기반한 트리플
-- 
-- (** A second possible approach to setting up a Separation Logic starting from a
--     small-step semantics consists of defining [triple] directly in terms of
--     [seval], without introducing the omni-big-step judgment [eval].
-- 작은걸음 의미론에서 출발해 분리 논리를 구성하는 두 번째 방법은 옴니 큰걸음 판단 [eval]을
-- 도입하지 않고 [seval]로 [triple]을 직접 정의하는 것이다.
-- 
--     Let [striple] denote triples built from [seval]. *)
-- [seval]로 구성한 트리플을 [striple]로 나타내자.
-- 
-- Definition striple (t:trm) (H:hprop) (Q:val->hprop) : Prop :=
--   forall (s:heap), H s -> seval s t Q.

def striple (t : Term) (H : HProp Val) (Q : Post) := ∀ s, H s → SEval s t Q

-- 
-- (** The first step is to check that this new definition of triple is sound. This
--     property has been essentially been established in the previous section via
--     the lemma [seval_sound]. *)
-- 먼저 새로 정의한 트리플의 건전성을 확인한다. 이 성질은 앞 절의 보조정리 [seval_sound]에서 사실상
-- 이미 증명했다.
-- 
-- Lemma striple_sound : forall t H Q,
--   striple t H Q ->
--   forall s, H s -> terminates s t /\ safe s t /\ correct s t Q.
-- Proof using. introv M Hs. specializes M Hs. applys seval_sound M. Qed.

theorem striple_sound {t H Q} (h : striple t H Q) (s : State) (pre : H s) :
    Terminates s t ∧ safe s t ∧ correct s t Q := seval_sound (h s pre)

-- 
-- (** The second step is to establish reasoning rules for [striple]. Let us begin
--     with the consequence rule and the frame rule. For those, we need to
--     establish the consequence and the frame property directly for [seval]. The
--     proofs differ from the corresponding proofs on [eval]. *)
-- 다음으로 [striple]의 추론 규칙을 증명한다. 귀결 규칙과 프레임 규칙부터 시작하자. 이를 위해서는
-- [seval]에 대해 귀결 성질과 프레임 성질을 직접 증명해야 한다. 이 증명들은 [eval]에 대한 증명과
-- 방식이 다르다.
-- 
-- (** The consequence rule for [seval] is established by induction. *)
-- [seval]의 귀결 규칙은 귀납법으로 증명한다.
-- 
-- Lemma seval_conseq : forall s t Q Q',
--   seval s t Q' ->
--   Q' ===> Q ->
--   seval s t Q.
-- Proof using.
--   introv M WQ. induction M.
--   { applys seval_val. applys* WQ. }
--   { rename H1 into IH.
--     applys seval_step.
--     { auto. }
--     { introv HR. applys* IH. } }
-- Qed.

theorem seval_conseq {s t Q} (e : SEval s t Q) {Q' : Post}
    (inc : qimpl Q Q') : SEval s t Q' := by
  induction e with
  | val hp => exact .val (inc _ _ hp)
  | step red _ ih => exact .step red (fun h u st => ih h u st inc)

-- 
-- (** The consequence rule follows directly. *)
-- 여기서 트리플의 귀결 규칙이 곧바로 따라온다.
-- 
-- Lemma striple_conseq : forall t H' Q' H Q,
--   striple t H' Q' ->
--   H ==> H' ->
--   Q' ===> Q ->
--   striple t H Q.
-- Proof using.
--   introv M MH MQ HF. applys seval_conseq M MQ. applys* MH.
-- Qed.

theorem striple_conseq {t P' Q' P Q} (ht : striple t P' Q') (pre : himpl P P')
    (post : qimpl Q' Q) : striple t P Q := fun s hs => seval_conseq (ht s (pre s hs)) post

-- 
-- (** The frame property for [seval] is also established by induction, however the
--     proof is more involved. *)
-- [seval]의 프레임 성질도 귀납법으로 증명하지만 과정은 좀 더 복잡하다.
-- 
-- Section stepsFrame.
-- Hint Constructors step.
-- 
-- Lemma seval_frame : forall h1 h2 t Q,
--   seval h1 t Q ->
--   Fmap.disjoint h1 h2 ->
--   seval (h1 \u h2) t (Q \*+ (= h2)).
-- Proof using.
--   introv M HD. gen h2. induction M; intros.
--   { applys seval_val. applys* hstar_intro. }
--   { rename H into M1, H0 into M2, H1 into IH2.
--     applys seval_step.
--     { unfolds reducible. clear M2 IH2. destruct M1 as (s'&t'&R).
--       induction R; tryfalse; try solve [ do 2 esplit; constructors* ].
--       { forwards* (s'&t'&R'): IHR. }
--       { forwards* (s'&t'&R'): IHR. }
--       { lets (p'&F&_): exists_fresh null (Fmap.union s h2). do 2 esplit.
--         applys step_ref v p'. eauto. }
--       { do 2 esplit. applys step_get. applys* Fmap.indom_union_l. }
--       { do 2 esplit. applys step_set. applys* Fmap.indom_union_l. }
--       { do 2 esplit. applys step_free. applys* Fmap.indom_union_l. } }
--     { introv R. cuts (s1'&E'&D'&R'):
--         (exists s1', s' = s1' \u h2 /\ Fmap.disjoint s1' h2 /\ step s t s1' t').
--       { subst. applys* IH2. }
--       clear M2 IH2.
--       gen_eq su: (s \u h2). gen s.
--       unfolds reducible. induction R; intros; subst; eauto.
--       { destruct M1 as (s0&t0&R0).
--         rename R into R1. forwards* (s1'&E&D&R1'): IHR s.
--         { inverts R0. { eauto. } { inverts R1. } } }
--       { destruct M1 as (s0&t0&R0).
--         rename R into R1. forwards* (s1'&E&D&R1'): IHR s.
--         { inverts R0. { eauto. } { inverts R1. } } }
--       { rename H into D. rewrite Fmap.indom_union_eq in D. rew_logic in D.
--         destruct D as (D1&D2). esplit. splits.
--         { rewrite* Fmap.update_union_not_r. }
--         { applys* Fmap.disjoint_update_not_r. }
--         { eauto. } }
--       { destruct M1 as (se&te&Re). inverts Re; tryfalse.
--         rewrite* Fmap.read_union_l. }
--       { destruct M1 as (se&te&Re). inverts Re; tryfalse. esplit. splits.
--         { rewrite* Fmap.update_union_l. }
--         { applys* Fmap.disjoint_update_l. }
--         { eauto. } }
--       { destruct M1 as (se&te&Re). inverts Re; tryfalse. esplit. splits.
--         { rewrite* remove_disjoint_union_l. }
--         { applys* Fmap.disjoint_remove_l. }
--         { eauto. } } } }
-- Qed.

private theorem primitive_eval_graph {s t h v} (pr : PrimitiveStep s t h v) :
    Eval s t (fun w k => PrimitiveStep s t k w) := by
  cases pr with
  | add => exact .add .add
  | sub => exact .sub .sub
  | mul => exact .mul .mul
  | lt => exact .lt .lt
  | le => exact .le .le
  | gt => exact .gt .gt
  | eqLoc => exact .eqLoc .eqLoc
  | neLoc => exact .neLoc .neLoc
  | div nz => exact .div nz (.div nz)
  | rand lo hi => exact .rand (by omega) (fun _ low high => .rand low high)
  | alloc _ => exact .alloc (fun _ hf => .alloc hf)
  | get read => exact .get read (.get read)
  | set read => exact .set read (.set read)
  | free read => exact .free read (.free read)
  | ptrAdd hl => exact .ptrAdd hl (.ptrAdd hl)
  | allocBlock hn _ _ => exact .allocBlock hn (fun _ nz d => .allocBlock hn nz d)
  | deleteBlock d => exact .deleteBlock d (.deleteBlock d)

private def FrameStep (s : State) (t : Term) (b : State) : Prop :=
  reducible (s.union b) t ∧ ∀ k u, Step (s.union b) t k u →
    ∃ h, h.disjoint b ∧ k = h.union b ∧ Step s t h u

private theorem primitive_frame_step {s t h v} (pr : PrimitiveStep s t h v) {b} (d : s.disjoint b) :
    FrameStep s t b := by
  have e := seval_of_eval (eval_with_frame (primitive_eval_graph pr) b d)
  cases e with
  | val _ => cases pr
  | step can allNext =>
    refine ⟨can, ?_⟩
    intro k u st
    obtain ⟨w, rfl, _⟩ := primitive_step_only pr st
    obtain ⟨h', small, dh, eq⟩ := seval_val_inv (allNext k _ st)
    exact ⟨h', dh, eq, .prim small⟩

private theorem step_frame_step {s t h u} (small : Step s t h u) {b} (d : s.disjoint b) :
    FrameStep s t b := by
  induction small with
  | prim pr => exact primitive_frame_step pr d
  | seqCtx head ih =>
    obtain ⟨⟨_, _, next⟩, pull⟩ := ih
    refine ⟨⟨_, _, .seqCtx next⟩, ?_⟩
    intro _ _ st
    cases st with
    | seqCtx inner =>
      obtain ⟨h, dh, eq, small⟩ := pull _ _ inner
      exact ⟨h, dh, eq, .seqCtx small⟩
    | seq => exact False.elim (reducible_val_inv _ _ ⟨_, _, head⟩)
    | prim pr => generalize Heap.union _ _ = whole at pr; cases pr
  | letCtx head ih =>
    obtain ⟨⟨_, _, next⟩, pull⟩ := ih
    refine ⟨⟨_, _, .letCtx next⟩, ?_⟩
    intro _ _ st
    cases st with
    | letCtx inner =>
      obtain ⟨h, dh, eq, small⟩ := pull _ _ inner
      exact ⟨h, dh, eq, .letCtx small⟩
    | letE => exact False.elim (reducible_val_inv _ _ ⟨_, _, head⟩)
    | prim pr => generalize Heap.union _ _ = whole at pr; cases pr
  | fn =>
    refine ⟨⟨_, _, .fn⟩, ?_⟩
    intro _ _ st
    cases st with
    | fn => exact ⟨_, d, rfl, .fn⟩
    | prim pr => generalize Heap.union _ _ = whole at pr; cases pr
  | fix =>
    refine ⟨⟨_, _, .fix⟩, ?_⟩
    intro _ _ st
    cases st with
    | fix => exact ⟨_, d, rfl, .fix⟩
    | prim pr => generalize Heap.union _ _ = whole at pr; cases pr
  | appFn =>
    refine ⟨⟨_, _, .appFn⟩, ?_⟩
    intro _ _ st
    cases st with
    | appFn => exact ⟨_, d, rfl, .appFn⟩
    | prim pr => generalize Heap.union _ _ = whole at pr; cases pr
    | appLeft inner => exact False.elim (reducible_val_inv _ _ ⟨_, _, inner⟩)
  | appFix =>
    refine ⟨⟨_, _, .appFix⟩, ?_⟩
    intro _ _ st
    cases st with
    | appFix => exact ⟨_, d, rfl, .appFix⟩
    | prim pr => generalize Heap.union _ _ = whole at pr; cases pr
    | appLeft inner => exact False.elim (reducible_val_inv _ _ ⟨_, _, inner⟩)
  | ite =>
    refine ⟨⟨_, _, .ite⟩, ?_⟩
    intro _ _ st
    cases st with
    | ite => exact ⟨_, d, rfl, .ite⟩
    | prim pr => generalize Heap.union _ _ = whole at pr; cases pr
  | seq =>
    refine ⟨⟨_, _, .seq⟩, ?_⟩
    intro _ _ st
    cases st with
    | seq => exact ⟨_, d, rfl, .seq⟩
    | prim pr => generalize Heap.union _ _ = whole at pr; cases pr
    | seqCtx inner => exact False.elim (reducible_val_inv _ _ ⟨_, _, inner⟩)
  | letE =>
    refine ⟨⟨_, _, .letE⟩, ?_⟩
    intro _ _ st
    cases st with
    | letE => exact ⟨_, d, rfl, .letE⟩
    | prim pr => generalize Heap.union _ _ = whole at pr; cases pr
    | letCtx inner => exact False.elim (reducible_val_inv _ _ ⟨_, _, inner⟩)
  | appLeft head ih =>
    obtain ⟨⟨_, _, next⟩, pull⟩ := ih
    refine ⟨⟨_, _, .appLeft next⟩, ?_⟩
    intro _ _ st
    cases st with
    | appLeft inner =>
      obtain ⟨h, dh, eq, small⟩ := pull _ _ inner
      exact ⟨h, dh, eq, .appLeft small⟩
    | appFn => exact False.elim (reducible_val_inv _ _ ⟨_, _, head⟩)
    | appFix => exact False.elim (reducible_val_inv _ _ ⟨_, _, head⟩)
    | prim pr => exact False.elim (primitive_head_stuck pr _ ⟨_, _, head⟩)

private theorem seval_with_frame {s t Q} (e : SEval s t Q) (b : State) (d : s.disjoint b) :
    SEval (s.union b) t (withFrame Q b) := by
  induction e with
  | val hp => exact .val (in_frame hp d)
  | step red _ ih =>
    obtain ⟨_, _, st⟩ := red
    obtain ⟨can, pull⟩ := step_frame_step st d
    refine .step can ?_
    intro k u next
    obtain ⟨h, dh, eq, small⟩ := pull k u next
    exact eq.symm ▸ ih h u small dh

theorem seval_frame {s t Q} (e : SEval s t Q) (b : State) (d : s.disjoint b) :
    SEval (s.union b) t (fun v => hstar (Q v) (fun h => h = b)) :=
  seval_conseq (seval_with_frame e b d) (fun _ _ ⟨h, hp, dh, eq⟩ => ⟨h, b, hp, rfl, dh, eq⟩)

-- 
-- End stepsFrame.
-- 
-- (** The frame rule for [striple] then follows from the frame and the consequence
--     properties for [seval]. *)
-- 그러면 [seval]의 프레임 성질과 귀결 성질에서 [striple]의 프레임 규칙을 얻는다.
-- 
-- Lemma striple_frame : forall t H Q H',
--   striple t H Q ->
--   striple t (H \* H') (Q \*+ H').
-- Proof.
--   introv M. intros h HF. lets (h1&h2&M1&M2&MD&MU): hstar_inv (rm HF).
--   subst. specializes M M1. applys seval_conseq.
--   { applys seval_frame M MD. } { xsimpl. intros h' ->. applys M2. }
-- Qed.

theorem striple_frame {t P Q} (F : HProp Val) (ht : striple t P Q) :
    striple t (hstar P F) (fun v => hstar (Q v) F) := by
  rintro _ ⟨s, b, hp, fb, d, rfl⟩
  exact seval_conseq (seval_with_frame (ht s hp) b d)
    (fun _ _ ⟨h, hp', dh, eq⟩ => ⟨h, b, hp', fb, dh, eq⟩)

-- 
-- (** To establish other reasoning rules for [striple], one need to prove
--     big-step-style evaluation rules for [seval], such as the lemma [seval_let]
--     stated earlier. *)
-- [striple]의 나머지 추론 규칙을 얻으려면 앞서 제시한 보조정리 [seval_let]처럼 [seval]에 대한
-- 큰걸음 방식의 평가 규칙을 증명해야 한다.
-- 
-- (** In summary, it is possible to set up a Separation Logic directly based on
--     the small-step-based judgment [seval], without going through a definition of
--     the omni-big-step judgment [eval]. However, most of the proof effort
--     remains, as one needs to establish the frame property and to derive
--     big-step-style evaluation rules such as [seval_let]. *)
-- 요컨대 옴니 큰걸음 판단 [eval]을 정의하는 단계를 거치지 않고 작은걸음 기반 판단 [seval]만으로
-- 분리 논리를 직접 구성할 수 있다. 그래도 프레임 성질을 증명하고 [seval_let]과 같은 큰걸음 방식의
-- 평가 규칙을 유도해야 하므로 증명에 드는 수고는 대부분 그대로다.
-- 
-- (* ================================================================= *)
-- (** ** Separation Logic Triples for Quasi-Deterministic Semantics *)
-- ** 준결정적 의미론을 위한 분리 논리 트리플
-- 
-- Module BakedInFrame.
-- 
-- (** Consider a programming language that is deterministic except for the
--     allocation operation, which may pick any fresh location. For such languages,
--     it is possible to define Separation Logic triples in terms of the standard
--     big-step semantics, using a technique known as the "baked-in frame rule".
--     Let [beval] denote the standard big-step judgment: [beval s t s' v] asserts
--     that the evaluation of [t] in a state [s] produces the value [v] in a state
--     [s'].
-- 새 위치를 임의로 선택할 수 있는 할당 연산을 제외하면 모든 연산이 결정적인 언어를 생각해 보자.
-- 이런 언어에서는 ‘프레임 규칙을 정의에 내장하는’ 기법으로 표준 큰걸음 의미론에서 분리 논리
-- 트리플을 정의할 수 있다. 표준 큰걸음 판단을 [beval]이라고 하자. [beval s t s' v]는 상태 [s]에서
-- [t]를 평가하면 상태 [s']에서 값 [v]를 얻는다는 뜻이다.
-- *)
-- 
-- Parameter beval : heap -> trm -> heap -> val -> Prop.
-- 
-- (** First, we define a (total correctness) Hoare triple, written [hoare t H Q].
--     This judgment asserts that, starting from a state [s] satisfying the
--     precondition [H], the term [t] evaluates to a value [v] and to a state [s']
--     that, together, satisfy the postcondition [Q]. Formally: *)
-- 먼저 전체 정확성을 나타내는 호어 트리플을 [hoare t H Q]로 정의한다. 사전조건 [H]를 만족하는 상태
-- [s]에서 시작하면 항 [t]를 평가해 값 [v]와 상태 [s']를 얻고, 이 둘이 함께 사후조건 [Q]를
-- 만족한다는 판단이다. 형식적으로 쓰면 다음과 같다.
-- 
-- Definition hoare (t:trm) (H:hprop) (Q:val->hprop) : Prop :=
--   forall (s:heap), H s ->
--   exists (s':heap) (v:val), beval s t s' v /\ Q v s'.

abbrev BigStep := State → Term → State → Val → Prop
def hoare (beval : BigStep) (t : Term) (H : HProp Val) (Q : Post) :=
  ∀ s, H s → ∃ h v, beval s t h v ∧ Q v h

-- 
-- (** **** Exercise: 2 stars, standard, especially useful (hoare_conseq)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (hoare_conseq)
-- 
--     To gain familiarity with the [hoare] judgment, prove the consequence rule
--     for Hoare triples. *)
-- [hoare] 판단에 익숙해지기 위해 호어 트리플의 귀결 규칙을 증명하라.
-- 
-- Lemma hoare_conseq : forall t H Q H' Q',
--   hoare t H' Q' ->
--   H ==> H' ->
--   Q' ===> Q ->
--   hoare t H Q.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem hoare_conseq {beval t P P' Q Q'} (pre : himpl P P') (body : hoare beval t P' Q')
    (post : qimpl Q' Q) : hoare beval t P Q := by
  intro s hs
  obtain ⟨h, v, step, hv⟩ := body s (pre s hs)
  exact ⟨h, v, step, post v h hv⟩

-- 
-- (** [] *)
-- 
-- (** The judgment [hoare t H Q] satisfies the consequence rule, yet it does not
--     satisfy the frame property. Can you figure out a counter-example? *)
-- 판단 [hoare t H Q]는 귀결 규칙을 만족하지만 프레임 성질은 만족하지 않는다. 반례를 찾아볼 수
-- 있는가?
-- 
-- (** It is nevertheless possible to define [triple] on top of [hoare] by "baking
--     in" the frame rule. The relevant definition is as follows. *)
-- 그래도 프레임 규칙을 정의 안에 넣으면 [hoare]를 바탕으로 [triple]을 정의할 수 있다. 그 정의는
-- 다음과 같다.
-- 
-- Definition btriple (t:trm) (H:hprop) (Q:val->hprop) : Prop :=
--   forall (H':hprop), hoare t (H \* H') (Q \*+ H').

def btriple (beval : BigStep) (t : Term) (P : HProp Val) (Q : Post) :=
  ∀ F, hoare beval t (hstar P F) (fun v => hstar (Q v) F)

-- 
-- (** This definition inherently satisfies the frame rule, as we show below. The
--     proof essentially exploits the associativity of the star operator. *)
-- 이 정의는 그 자체로 프레임 규칙을 만족한다. 아래 증명에서 핵심이 되는 성질은 별표 연산자의
-- 결합법칙이다.
-- 
-- (** **** Exercise: 3 stars, standard, especially useful (btriple_frame)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (btriple_frame)
-- 
--     Prove that [btriple t H Q] is a judgment satisfying the frame rule. *)
-- 판단 [btriple t H Q]가 프레임 규칙을 만족함을 증명하라.
-- 
-- Lemma btriple_frame : forall t H Q H',
--   btriple t H Q ->
--   btriple t (H \* H') (Q \*+ H').
-- Proof using. (* FILL IN HERE *) Admitted.

theorem btriple_frame {beval t P Q} (ht : btriple beval t P Q) (F : HProp Val) :
    btriple beval t (hstar P F) (fun v => hstar (Q v) F) := by
  intro F'
  apply hoare_conseq (P' := hstar P (hstar F F')) (Q' := fun v => hstar (Q v) (hstar F F'))
  · rw [hstar_assoc]
    exact himpl_refl _
  · exact ht (hstar F F')
  · intro v
    change himpl (hstar (Q v) (hstar F F')) (hstar (hstar (Q v) F) F')
    rw [hstar_assoc]
    exact himpl_refl _

-- 
-- (** [] *)
-- 
-- (** We have previously defined [btriple] on top of [hoare], with the help of the
--     separating conjunction operator, in the form:
--     [forall (H':hprop), hoare (H \* H') t (Q \*+ H')]. In what follows, we give
--     an equivalent characterization, expressed directly in terms of heaps and
--     heap unions.
-- 앞에서는 분리 논리곱 연산자로 [hoare] 위에 [btriple]을
-- [forall (H':hprop), hoare (H \* H') t (Q \*+ H')] 형태로 정의했다. 이제 힙과 힙 합집합만으로
-- 같은 성질을 직접 표현해 보자.
-- 
--     The alternative definition of [triple t H Q] asserts that if [h1] satisfies
--     the precondition [H] and [h2] describes the rest of the state, then the
--     evaluation of [t] produces a value [v] in a final state made that can be
--     decomposed between a part [h1'] and [h2] unchanged, in such a way that [v]
--     and [h1'] together satisfy the postcondition [Q]. Formally: *)
-- [triple t H Q]의 다른 정의는 다음과 같다. [h1]이 사전조건 [H]를 만족하고 [h2]가 상태의 나머지
-- 부분을 나타낸다고 하자. 그러면 [t]의 평가 결과는 값 [v]이고, 최종 상태는 [h1']과 바뀌지 않은
-- [h2]로 분해할 수 있으며, [v]와 [h1']이 함께 사후조건 [Q]를 만족한다. 형식적으로 쓰면 다음과
-- 같다.
-- 
-- Definition btriple_lowlevel (t:trm) (H:hprop) (Q:val->hprop) : Prop :=
--   forall h1 h2,
--   Fmap.disjoint h1 h2 ->
--   H h1 ->
--   exists h1' v,
--        Fmap.disjoint h1' h2
--     /\ beval (h1 \u h2) t (h1' \u h2) v
--     /\ Q v h1'.

def btriple_lowlevel (beval : BigStep) (t : Term) (P : HProp Val) (Q : Post) :=
  ∀ a b : State, a.disjoint b → P a →
    ∃ c v, c.disjoint b ∧ beval (a.union b) t (c.union b) v ∧ Q v c

-- 
-- (** Let us establish the equivalence between this alternative definition of
--     [triple] and the original one. *)
-- 이렇게 정의한 [triple]과 원래 정의가 동치임을 증명하자.
-- 
-- Lemma btriple_iff_btriple_lowlevel : forall t H Q,
--   btriple t H Q <-> btriple_lowlevel t H Q.
-- Proof using.
--   unfold triple, btriple_lowlevel, hoare. iff M.
--   { introv D P1.
--     forwards (h'&v&HR&HQ): M (=h2) (h1 \u h2). { applys* hstar_intro. }
--     destruct HQ as (h1'&h2'&N0&N1&N2&N3). subst.
--     exists h1' v. auto. }
--   { intros H' h. introv (h1&h2&N1&N2&D&U).
--     forwards (h1'&v&D'&HR&HQ): M h1 h2; auto. subst.
--     exists (h1' \u h2) v. split. { eauto. } { applys* hstar_intro. } }
-- Qed.

theorem btriple_iff_btriple_lowlevel {beval t P Q} :
    btriple beval t P Q ↔ btriple_lowlevel beval t P Q := by
  constructor
  · intro ht a b dab pa
    obtain ⟨h, v, run, c, d, qc, rfl, disj, rfl⟩ :=
      ht (fun h => h = b) (a.union b) ⟨a, b, pa, rfl, dab, rfl⟩
    exact ⟨c, v, disj, run, qc⟩
  · rintro ht F _ ⟨a, b, pa, fb, dab, rfl⟩
    obtain ⟨c, v, disj, run, qc⟩ := ht a b dab pa
    exact ⟨c.union b, v, run, c, b, qc, fb, disj, rfl⟩

-- 
-- (** The low-level definition of triple leveraging the baked-in frame rule may be
--     convenient for formalizing certain extensions of Separation Logic. *)
-- 프레임 규칙을 내장한 트리플의 저수준 정의는 분리 논리의 일부 확장을 형식화할 때 편리하다.
-- 
-- (** Finally, let us investigate how to derive a reasoning rule for triples
--     defined using the baked-in frame rule, with respect to a standard big-step
--     semantics. Consider [beval_let], the big-step evaluation rule for a
--     let-binding. *)
-- 마지막으로 표준 큰걸음 의미론에서 프레임 규칙을 정의에 내장한 트리플의 추론 규칙을 어떻게
-- 유도하는지 살펴보자. let 바인딩의 큰걸음 평가 규칙 [beval_let]을 예로 든다.
-- 
-- Parameter beval_let : forall s1 s2 s3 v1 v2 x t1 t2,
--   beval s1 t1 s2 v1 ->
--   beval s2 (subst x v1 t2) s3 v2 ->
--   beval s1 (trm_let x t1 t2) s3 v2.

def HasLetRule (beval : BigStep) :=
  ∀ {s₁ s₂ s₃ v w x t₁ t₂}, beval s₁ t₁ s₂ v → beval s₂ (subst x v t₂) s₃ w →
    beval s₁ (.letE x t₁ t₂) s₃ w

theorem beval_let : HasLetRule Big := fun ht₁ ht₂ => Big.letE ht₁ ht₂

-- 
-- (** **** Exercise: 3 stars, standard, especially useful (hoare_let)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (hoare_let)
-- 
--     Prove the reasoning rule for let-bindings w.r.t. Hoare triples. *)
-- 호어 트리플에서 let 바인딩의 추론 규칙을 증명하라.
-- 
-- Lemma hoare_let : forall x t1 t2 H Q Q1,
--   hoare t1 H Q1 ->
--   (forall v, hoare (subst x v t2) (Q1 v) Q) ->
--   hoare (trm_let x t1 t2) H Q.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem hoare_let {beval : BigStep} (rule : HasLetRule beval) {x t₁ t₂ P Q Q₁}
    (first : hoare beval t₁ P Q₁) (next : ∀ v, hoare beval (subst x v t₂) (Q₁ v) Q) :
    hoare beval (.letE x t₁ t₂) P Q := by
  intro s hs
  obtain ⟨h, v, run₁, hv⟩ := first s hs
  obtain ⟨k, w, run₂, hw⟩ := next v h hv
  exact ⟨k, w, rule run₁ run₂, hw⟩

-- 
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, especially useful (btriple_let)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (btriple_let)
-- 
--     Prove the reasoning rule for let-bindings w.r.t. Separation Logic triples
--     defined using the baked-in frame rule. *)
-- 프레임 규칙을 정의에 내장한 분리 논리 트리플에서 let 바인딩의 추론 규칙을 증명하라.
-- 
-- Lemma btriple_let : forall x t1 t2 Q1 H Q,
--   btriple t1 H Q1 ->
--   (forall v1, btriple (subst x v1 t2) (Q1 v1) Q) ->
--   btriple (trm_let x t1 t2) H Q.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem btriple_let {beval : BigStep} (rule : HasLetRule beval) {x t₁ t₂ P Q Q₁}
    (first : btriple beval t₁ P Q₁) (next : ∀ v, btriple beval (subst x v t₂) (Q₁ v) Q) :
    btriple beval (.letE x t₁ t₂) P Q :=
  fun F => hoare_let rule (first F) (fun v => next v F)

-- 
-- (** [] *)
-- 
-- End BakedInFrame.
-- 
-- (* ================================================================= *)
-- (** ** Historical Notes *)
-- ** 역사적 배경
-- 
-- (** The definition of Separation Logic triples based on the use of an
--     omni-big-step semantics is a contribution of [Charguéraud et al 2023] (in Bib.v).
--     Omni-big-step semantics was introduced by [Schäfer et al 2016] (in Bib.v), with
--     applications to a Hoare logic. The technique of the "baked-in frame rule"
--     presented near the end of this chapter was introduced by
--     [Birkedal, Torp-Smith and Yang 2006] (in Bib.v), who developed the first
--     Separation Logic for a higher-order programming language. Since then, this
--     technique has been employed successfully in numerous formalizations of
--     Separation Logic. *)
-- 옴니 큰걸음 의미론을 이용해 분리 논리 트리플을 정의하는 방법은 [Charguéraud et al 2023] (Bib.v
-- 참고)의 연구 성과다. 옴니 큰걸음 의미론 자체는 [Schäfer et al 2016] (Bib.v 참고)에서 도입해 호어
-- 논리에 적용했다. 이 장 끝부분의 ‘프레임 규칙을 정의에 내장하는’ 기법은 고차 프로그래밍 언어를
-- 위한 최초의 분리 논리를 개발한 [Birkedal, Torp-Smith and Yang 2006] (Bib.v 참고)에서 도입했다.
-- 이후 여러 분리 논리 형식화에서 이 기법을 성공적으로 사용했다.
-- 
-- (* 2026-08-24 10:09 *)

end SLF.Triples
