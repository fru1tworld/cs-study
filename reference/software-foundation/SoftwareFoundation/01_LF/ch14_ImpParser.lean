import SoftwareFoundation.«01_LF».ch13_Imp

namespace LF.ImpParser

-- (** * ImpParser: Lexing and Parsing in Rocq *)
-- * ImpParser: Rocq로 어휘 분석하고 파싱하기
--
-- (** The development of the Imp language in [Imp.v] completely ignores
--     issues of concrete syntax -- how an ascii string that a programmer
--     might write gets translated into abstract syntax trees defined by
--     the datatypes [aexp], [bexp], and [com].  In this chapter, we
--     illustrate how the rest of the story can be filled in by building
--     a simple lexical analyzer and parser using Rocq's functional
--     programming facilities. *)
-- [Imp.v]에서 Imp를 정의할 때는 구체 구문을 전혀 다루지 않았다. 프로그래머가 작성하는 ASCII
-- 문자열을 [aexp], [bexp], [com] 타입의 추상 구문 트리로 어떻게 바꿀지는 남겨 두었다. 이 장에서는
-- Rocq의 함수형 프로그래밍 기능으로 간단한 어휘 분석기와 파서를 만들어 그 빈자리를 채운다.
--
-- (** It is not important to understand all the details here (and
--     accordingly, the explanations are fairly terse and there are no
--     exercises).  The main point is simply to demonstrate that it can
--     be done.  You are invited to look through the code -- most of it
--     is not very complicated, though the parser relies on some
--     "monadic" programming idioms that may require a little work to
--     make out -- but most readers will probably want to just skim down
--     to the Examples section at the very end to get the punchline. *)
-- 여기의 세부 사항을 모두 이해할 필요는 없다. 그래서 설명은 짧고 연습문제도 없다. 목표는 Rocq로
-- 이런 구현이 가능함을 보여 주는 것이다. 코드를 직접 살펴봐도 좋다. 대부분 복잡하지 않지만,
-- 파서에서 사용하는 몇몇 ‘모나드식’ 프로그래밍 패턴은 이해하는 데 시간이 좀 걸릴 수 있다. 결과가
-- 궁금한 독자라면 마지막 예제 절까지 가볍게 훑어봐도 충분하다.
--
-- Set Warnings "-notation-overridden,-notation-incompatible-prefix".
-- From Stdlib Require Import Strings.String.
-- From Stdlib Require Import Strings.Ascii.
-- From Stdlib Require Import Arith.
-- From Stdlib Require Import Init.Nat.
-- From Stdlib Require Import EqNat.
-- From Stdlib Require Import List. Import ListNotations.
-- From LF Require Import Maps Imp.
-- Local Open Scope com_scope.
--
-- (* ################################################################# *)
-- (** * Internals *)
-- * 내부 구현
--

open LF.Imp

-- (* ================================================================= *)
-- (** ** Lexical Analysis *)
-- ** 어휘 분석
--
-- Definition isWhite (c : ascii) : bool :=
--   let n := nat_of_ascii c in
--   orb (orb (n =? 32)   (* space *)
-- 공백
--            (n =? 9))   (* tab *)
-- 탭
--       (orb (n =? 10)   (* linefeed *)
-- 줄 바꿈(LF)
--            (n =? 13)). (* Carriage return. *)
-- 캐리지 리턴(CR)
--
-- Notation "x '<=?' y" := (x <=? y)
--   (at level 70, no associativity) : nat_scope.
--
-- Definition isLowerAlpha (c : ascii) : bool :=
--   let n := nat_of_ascii c in
--     andb (97 <=? n) (n <=? 122).
--
-- Definition isAlpha (c : ascii) : bool :=
--   let n := nat_of_ascii c in
--     orb (andb (65 <=? n) (n <=? 90))
--         (andb (97 <=? n) (n <=? 122)).
--
-- Definition isDigit (c : ascii) : bool :=
--   let n := nat_of_ascii c in
--      andb (48 <=? n) (n <=? 57).
--
-- Inductive chartype := white | alpha | digit | other.

def isWhite (c : Char) : Bool := [' ', '\t', '\n', '\r'].contains c
def isLowerAlpha (c : Char) : Bool := decide ('a' ≤ c ∧ c ≤ 'z')
def isAlpha (c : Char) : Bool := isLowerAlpha c || decide ('A' ≤ c ∧ c ≤ 'Z')
def isDigit (c : Char) : Bool := decide ('0' ≤ c ∧ c ≤ '9')

inductive CharType where
  | white | alpha | digit | other
  deriving DecidableEq

--
-- Definition classifyChar (c : ascii) : chartype :=
--   if isWhite c then
--     white
--   else if isAlpha c then
--     alpha
--   else if isDigit c then
--     digit
--   else

def classifyChar (c : Char) : CharType :=
  if isWhite c then .white else if isAlpha c then .alpha else if isDigit c then .digit else .other

--     other.
--
-- Fixpoint list_of_string (s : string) : list ascii :=
--   match s with
--   | EmptyString => []
--   | String c s => c :: (list_of_string s)
--   end.
--
-- Definition string_of_list (xs : list ascii) : string :=

abbrev listOfString := String.toList
abbrev stringOfList := String.ofList

--   fold_right String EmptyString xs.
--
-- Definition token := string.
--
-- Fixpoint tokenize_helper (cls : chartype) (acc xs : list ascii)
--                        : list (list ascii) :=
--   let tk := match acc with [] => [] | _::_ => [rev acc] end in
--   match xs with
--   | [] => tk
--   | (x::xs') =>
--     match cls, classifyChar x, x with
--     | _, _, "("      =>
--       tk ++ ["("]::(tokenize_helper other [] xs')
--     | _, _, ")"      =>
--       tk ++ [")"]::(tokenize_helper other [] xs')
--     | _, white, _    =>
--       tk ++ (tokenize_helper white [] xs')
--     | alpha,alpha,x  =>
--       tokenize_helper alpha (x::acc) xs'
--     | digit,digit,x  =>
--       tokenize_helper digit (x::acc) xs'
--     | other,other,x  =>
--       tokenize_helper other (x::acc) xs'
--     | _,tp,x         =>
--       tk ++ (tokenize_helper tp [x] xs')
--     end
--   end %char.
--
-- Definition tokenize (s : string) : list string :=
--   map string_of_list (tokenize_helper white [] (list_of_string s)).
--

abbrev Token := String

def tokenizeHelper (cls : CharType) (acc : List Char) : List Char → List Token
  | [] => if acc.isEmpty then [] else [String.ofList acc.reverse]
  | c :: cs =>
    let tk := if acc.isEmpty then [] else [String.ofList acc.reverse]
    let kind := classifyChar c
    if c == '(' || c == ')' then tk ++ [String.singleton c] ++ tokenizeHelper .other [] cs
    else if kind = .white then tk ++ tokenizeHelper .white [] cs
    else if kind = cls then tokenizeHelper kind (c :: acc) cs
    else tk ++ tokenizeHelper kind [c] cs

def tokenize (s : String) := tokenizeHelper .white [] s.toList

-- Example tokenize_ex1 :
--     tokenize "abc12=3  223*(3+(a+c))" %string
--   = ["abc"; "12"; "="; "3"; "223";
--        "*"; "("; "3"; "+"; "(";
--        "a"; "+"; "c"; ")"; ")"]%string.
-- Proof. reflexivity. Qed.
--
-- (* ================================================================= *)
-- (** ** Parsing *)
-- ** 파싱
--

example : tokenize "abc12=3  223*(3+(a+c))" =
    ["abc","12","=","3","223","*","(","3","+","(","a","+","c",")",")"] := rfl

-- (* ----------------------------------------------------------------- *)
-- (** *** Options With Errors *)
-- *** 오류를 담는 옵션 타입
--
-- (** An [option] type with error messages: *)
-- 오류 메시지를 담을 수 있는 [option] 타입이다.
--
-- Inductive optionE (X:Type) : Type :=
--   | SomeE (x : X)
--   | NoneE (s : string).
--
/- 성공 값과 오류 문자열은 Lean 표준형 `Except String`의 두 생성자에 해당한다. -/
abbrev OptionE := Except String

-- Arguments SomeE {X}.
-- Arguments NoneE {X}.
--
-- (** Some syntactic sugar to make writing nested match-expressions on
--     optionE more convenient. *)
-- optionE에 대한 중첩 match 식을 더 편하게 작성할 수 있는 보조 표기다.
--
-- Notation "' p <- e1 ;; e2"
--    := (match e1 with
--        | SomeE p => e2
--        | NoneE err => NoneE err
--        end)
--    (right associativity, p pattern, at level 60, e1 at next level).
--
-- Notation "'TRY' e1 'OR' e2"
--    := (
--     let result := e1 in
--     match result with
--        | SomeE _  => result
--        | NoneE _ => e2
--        end)
--    (right associativity,
--     at level 60, e1 at next level, e2 at next level).
--
-- (* ----------------------------------------------------------------- *)
/- `do` 안의 `let (x, rest) ← parser tokens`는 Rocq의 쌍 패턴 바인딩을
   표현한다. 실패하면 오류 문자열이 그대로 전파된다. 두 후보를 같은 입력에서
   차례로 시도할 때는 아래의 `alternative`를 쓴다. -/

-- (** *** Generic Combinators for Building Parsers *)
-- *** 파서를 구성하는 일반 조합자
--
-- Open Scope string_scope.
--
-- Definition parser (T : Type) :=
--   list token -> optionE (T * list token).
--

abbrev Parser (α : Type) := List Token → OptionE (α × List Token)

-- Fixpoint many_helper {T} (p : parser T) acc steps xs :=
--   match steps, p xs with
--   | 0, _ =>
--       NoneE "Too many recursive calls"
--   | _, NoneE _ =>
--       SomeE ((rev acc), xs)
--   | S steps', SomeE (t, xs') =>
--       many_helper p (t :: acc) steps' xs'
--   end.
--
-- (** A (step-indexed) parser that expects zero or more [p]s: *)
-- [p]가 0번 이상 나오는 것을 인식하는 단계 인덱스 기반 파서다.
--
-- Definition many {T} (p : parser T) (steps : nat) : parser (list T) :=
--   many_helper p [] steps.
--
-- (** A parser that expects a given token, followed by [p]: *)
-- 지정한 토큰 뒤에 [p]가 나오는 것을 인식하는 파서다.

def manyHelper (p : Parser α) (acc : List α) : Nat → Parser (List α)
  | 0, _ => .error "Too many recursive calls"
  | n+1, xs =>
    match p xs with
    | .error _ => .ok (acc.reverse, xs)
    | .ok (x, rest) => manyHelper p (x :: acc) n rest

def many (p : Parser α) := manyHelper p []

--
-- Definition firstExpect {T} (t : token) (p : parser T)
--                      : parser T :=
--   fun xs => match xs with
--             | x::xs' =>
--               if string_dec x t
--               then p xs'
--               else NoneE ("expected '" ++ t ++ "'.")
--             | [] =>
--               NoneE ("expected '" ++ t ++ "'.")
--             end.
--
-- (** A parser that expects a particular token: *)
-- 지정한 토큰 하나를 인식하는 파서다.
--
-- Definition expect (t : token) : parser unit :=
--   firstExpect t (fun xs => SomeE (tt, xs)).
--
-- (* ----------------------------------------------------------------- *)
-- (** *** A Recursive-Descent Parser for Imp *)
-- *** Imp의 재귀 하강 파서

def firstExpect (t : Token) (p : Parser α) : Parser α
  | x :: xs => if x = t then p xs else .error ("expected '" ++ t ++ "'.")
  | [] => .error ("expected '" ++ t ++ "'.")

def expect (t : Token) : Parser Unit := firstExpect t (fun xs => .ok ((),xs))

private def alternative (p q : Parser α) : Parser α := fun xs =>
  match p xs with
  | .ok answer => .ok answer
  | .error _ => q xs

private def mapParser (f : α → β) (p : Parser α) : Parser β := fun xs => do
  let (a, rest) ← p xs
  return (f a, rest)

--
-- (** Identifiers: *)
-- 식별자
--
-- Definition parseIdentifier (xs : list token)
--                          : optionE (string * list token) :=
-- match xs with
-- | [] => NoneE "Expected identifier"
-- | x::xs' =>
--     if forallb isLowerAlpha (list_of_string x) then
--       SomeE (x, xs')
--     else
--       NoneE ("Illegal identifier:'" ++ x ++ "'")
-- end.
--
-- (** Numbers: *)
-- 수
--
-- Definition parseNumber (xs : list token)
--                      : optionE (nat * list token) :=
-- match xs with
-- | [] => NoneE "Expected number"
-- | x::xs' =>
--     if forallb isDigit (list_of_string x) then
--       SomeE (fold_left
--                (fun n d =>
--                   10 * n + (nat_of_ascii d -
--                             nat_of_ascii "0"%char))
--                (list_of_string x)
--                0,
--              xs')
--     else
--       NoneE "Expected number"
-- end.

def parseIdentifier : Parser String
  | [] => .error "Expected identifier"
  | x :: xs =>
    if x.toList.all isLowerAlpha then .ok (x,xs) else .error ("Illegal identifier:'" ++ x ++ "'")

def parseNumber : Parser Nat
  | [] => .error "Expected number"
  | x :: xs =>
    if x.toList.all isDigit then
      .ok (x.toList.foldl (fun n d => 10*n + (d.toNat - '0'.toNat)) 0, xs)
    else .error "Expected number"

--
-- (** Parse arithmetic expressions *)
-- 산술식 파싱
--
-- Fixpoint parsePrimaryExp (steps:nat)
--                          (xs : list token)
--                        : optionE (aexp * list token) :=
--   match steps with
--   | 0 => NoneE "Too many recursive calls"
--   | S steps' =>
--       TRY ' (i, rest) <- parseIdentifier xs ;;
--           SomeE (AId i, rest)
--       OR
--       TRY ' (n, rest) <- parseNumber xs ;;
--           SomeE (ANum n, rest)
--       OR
--       ' (e, rest) <- firstExpect "(" (parseSumExp steps') xs ;;
--       ' (u, rest') <- expect ")" rest ;;
--       SomeE (e,rest')
--   end
--
-- with parseProductExp (steps:nat)
--                      (xs : list token) :=
--   match steps with
--   | 0 => NoneE "Too many recursive calls"
--   | S steps' =>
--     ' (e, rest) <- parsePrimaryExp steps' xs ;;
--     ' (es, rest') <- many (firstExpect "*" (parsePrimaryExp steps'))
--                           steps' rest ;;
--     SomeE (fold_left AMult es e, rest')
--   end
--
-- with parseSumExp (steps:nat) (xs : list token)  :=
--   match steps with
--   | 0 => NoneE "Too many recursive calls"
--   | S steps' =>
--     ' (e, rest) <- parseProductExp steps' xs ;;
--     ' (es, rest') <-
--         many (fun xs =>
--                 TRY ' (e,rest') <-
--                     firstExpect "+"
--                                 (parseProductExp steps') xs ;;
--                     SomeE ( (true, e), rest')
--                 OR
--                 ' (e, rest') <-
--                     firstExpect "-"
--                                 (parseProductExp steps') xs ;;
--                 SomeE ( (false, e), rest'))
--         steps' rest ;;
--       SomeE (fold_left (fun e0 term =>
--                           match term with
--                           | (true,  e) => APlus e0 e
--                           | (false, e) => AMinus e0 e
--                           end)
--                        es e,
--              rest')
--   end.
--
-- Definition parseAExp := parseSumExp.

mutual
  def parsePrimaryExp : Nat → Parser AExp
    | 0, _ => .error "Too many recursive calls"
    | n+1, xs =>
      alternative (mapParser AExp.id parseIdentifier)
        (alternative (mapParser AExp.num parseNumber) (fun input => do
          let (e, rest) ← firstExpect "(" (parseSumExp n) input
          let (_, rest) ← expect ")" rest
          return (e, rest))) xs

  def parseProductExp : Nat → Parser AExp
    | 0, _ => .error "Too many recursive calls"
    | n+1, xs => do
      let (e, rest) ← parsePrimaryExp n xs
      let (es, rest) ← many (firstExpect "*" (parsePrimaryExp n)) n rest
      return (es.foldl AExp.mult e, rest)

  def parseSumExp : Nat → Parser AExp
    | 0, _ => .error "Too many recursive calls"
    | n+1, xs => do
      let (e, rest) ← parseProductExp n xs
      let term := alternative
        (mapParser (fun a => (true, a)) (firstExpect "+" (parseProductExp n)))
        (mapParser (fun a => (false, a)) (firstExpect "-" (parseProductExp n)))
      let (es, rest) ← many term n rest
      return (es.foldl (fun a t => if t.1 then AExp.plus a t.2 else AExp.minus a t.2) e, rest)
end

abbrev parseAExp := parseSumExp

--
-- (** Parsing boolean expressions: *)
-- 불리언 식 파싱
--
-- Fixpoint parseAtomicExp (steps:nat)
--                         (xs : list token)  :=
-- match steps with
--   | 0 => NoneE "Too many recursive calls"
--   | S steps' =>
--      TRY ' (u,rest) <- expect "true" xs ;;
--          SomeE (BTrue,rest)
--      OR
--      TRY ' (u,rest) <- expect "false" xs ;;
--          SomeE (BFalse,rest)
--      OR
--      TRY ' (e,rest) <- firstExpect "~"
--                                    (parseAtomicExp steps')
--                                    xs ;;
--          SomeE (BNot e, rest)
--      OR
--      TRY ' (e,rest) <- firstExpect "("
--                                    (parseConjunctionExp steps')
--                                    xs ;;
--          ' (u,rest') <- expect ")" rest ;;
--          SomeE (e, rest')
--      OR
--      ' (e, rest) <- parseProductExp steps' xs ;;
--      TRY ' (e', rest') <- firstExpect "="
--                                   (parseAExp steps') rest ;;
--          SomeE (BEq e e', rest')
--      OR
--      TRY ' (e', rest') <- firstExpect "<="
--                                       (parseAExp steps') rest ;;
--          SomeE (BLe e e', rest')
--      OR
--      NoneE "Expected '=' or '<=' after arithmetic expression"
-- end
--
-- with parseConjunctionExp (steps:nat)
--                          (xs : list token) :=
--   match steps with
--   | 0 => NoneE "Too many recursive calls"
--   | S steps' =>
--     ' (e, rest) <- parseAtomicExp steps' xs ;;
--     ' (es, rest') <- many (firstExpect "&&"
--                (parseAtomicExp steps'))
--             steps' rest ;;
--     SomeE (fold_left BAnd es e, rest')
--   end.
--
-- Definition parseBExp := parseConjunctionExp.

mutual
  def parseAtomicExp : Nat → Parser BExp
    | 0, _ => .error "Too many recursive calls"
    | n+1, xs =>
      let parenthesized : Parser BExp := fun input => do
        let (b, rest) ← firstExpect "(" (parseConjunctionExp n) input
        let (_, rest) ← expect ")" rest
        return (b, rest)
      let comparison : Parser BExp := fun input => do
        let (a, rest) ← parseProductExp n input
        alternative (mapParser (BExp.eq a) (firstExpect "=" (parseAExp n)))
          (alternative (mapParser (BExp.le a) (firstExpect "<=" (parseAExp n)))
            (fun _ => .error "Expected '=' or '<=' after arithmetic expression")) rest
      alternative (mapParser (fun _ => BExp.tru) (expect "true"))
        (alternative (mapParser (fun _ => BExp.fls) (expect "false"))
          (alternative (mapParser BExp.not (firstExpect "~" (parseAtomicExp n)))
            (alternative parenthesized comparison))) xs

  def parseConjunctionExp : Nat → Parser BExp
    | 0, _ => .error "Too many recursive calls"
    | n+1, xs => do
      let (b, rest) ← parseAtomicExp n xs
      let (bs, rest) ← many (firstExpect "&&" (parseAtomicExp n)) n rest
      return (bs.foldl BExp.and b, rest)
end

abbrev parseBExp := parseConjunctionExp

#check parseConjunctionExp

--
-- Check parseConjunctionExp.
--
-- Definition testParsing {X : Type}
--            (p : nat ->
--                 list token ->
--                 optionE (X * list token))
--            (s : string) :=
--   let t := tokenize s in
--   p 100 t.

def testParsing (p : Nat → Parser α) (s : String) := p 100 (tokenize s)

--
-- (*
-- Eval compute in
--   testParsing parseProductExp "x.y.(x.x).x".
--
-- Eval compute in
--   testParsing parseConjunctionExp "~(x=x&&x*x<=(x*x)*x)&&x=x".
-- *)
--
-- 원문의 `Eval compute`에 대응한다. 파싱한 구문과 남은 토큰을 함께 볼 수 있다.
#eval testParsing parseProductExp "x.y.(x.x).x"
#eval testParsing parseConjunctionExp "~(x=x&&x*x<=(x*x)*x)&&x=x"

-- (** Parsing commands: *)
-- 명령 파싱
--
-- Fixpoint parseSimpleCommand (steps:nat)
--                             (xs : list token) :=
--   match steps with
--   | 0 => NoneE "Too many recursive calls"
--   | S steps' =>
--     TRY ' (u, rest) <- expect "skip" xs ;;
--         SomeE (<{skip}>, rest)
--     OR
--     TRY ' (e,rest) <-
--             firstExpect "if"
--                         (parseBExp steps') xs ;;
--         ' (c,rest') <-
--             firstExpect "then"
--                         (parseSequencedCommand steps') rest ;;
--         ' (c',rest'') <-
--             firstExpect "else"
--                         (parseSequencedCommand steps') rest' ;;
--         ' (tt,rest''') <-
--             expect "end" rest'' ;;
--        SomeE(<{if e then c else c' end}>, rest''')
--     OR
--     TRY ' (e,rest) <-
--             firstExpect "while"
--                         (parseBExp steps') xs ;;
--         ' (c,rest') <-
--             firstExpect "do"
--                         (parseSequencedCommand steps') rest ;;
--         ' (u,rest'') <-
--             expect "end" rest' ;;
--         SomeE(<{while e do c end}>, rest'')
--     OR
--     TRY ' (i, rest) <- parseIdentifier xs ;;
--         ' (e, rest') <- firstExpect ":=" (parseAExp steps') rest ;;
--         SomeE (<{i := e}>, rest')
--     OR
--         NoneE "Expecting a command"
-- end
--
-- with parseSequencedCommand (steps:nat)
--                            (xs : list token) :=
--   match steps with
--   | 0 => NoneE "Too many recursive calls"
--   | S steps' =>
--     ' (c, rest) <- parseSimpleCommand steps' xs ;;
--     TRY ' (c', rest') <-
--             firstExpect ";"
--                         (parseSequencedCommand steps') rest ;;
--         SomeE (<{c ; c'}>, rest')
--     OR
--     SomeE (c, rest)
--   end.

mutual
  def parseSimpleCommand : Nat → Parser Com
    | 0, _ => .error "Too many recursive calls"
    | n+1, xs =>
      let branch : Parser Com := fun input => do
        let (b, rest) ← firstExpect "if" (parseBExp n) input
        let (p, rest) ← firstExpect "then" (parseSequencedCommand n) rest
        let (q, rest) ← firstExpect "else" (parseSequencedCommand n) rest
        let (_, rest) ← expect "end" rest
        return (.ite b p q, rest)
      let loopCommand : Parser Com := fun input => do
        let (b, rest) ← firstExpect "while" (parseBExp n) input
        let (p, rest) ← firstExpect "do" (parseSequencedCommand n) rest
        let (_, rest) ← expect "end" rest
        return (.whileDo b p, rest)
      let assignment : Parser Com := fun input => do
        let (x, rest) ← parseIdentifier input
        let (a, rest) ← firstExpect ":=" (parseAExp n) rest
        return (.assign x a, rest)
      alternative (mapParser (fun _ => Com.skip) (expect "skip"))
        (alternative branch (alternative loopCommand
          (alternative assignment (fun _ => .error "Expecting a command")))) xs

  def parseSequencedCommand : Nat → Parser Com
    | 0, _ => .error "Too many recursive calls"
    | n+1, xs => do
      let (p, rest) ← parseSimpleCommand n xs
      alternative (mapParser (Com.seq p) (firstExpect ";" (parseSequencedCommand n)))
        (fun ts => .ok (p, ts)) rest
end

--
-- Definition bignumber := 1000.
--
-- Definition parse (str : string) : optionE com :=
--   let tokens := tokenize str in
--   match parseSequencedCommand bignumber tokens with
--   | SomeE (c, []) => SomeE c
--   | SomeE (_, t::_) => NoneE ("Trailing tokens remaining: " ++ t)
--   | NoneE err => NoneE err
--   end.
--

def bignumber := 1000

def parse (str : String) : OptionE Com := do
  let (c, rest) ← parseSequencedCommand bignumber (tokenize str)
  match rest with
  | [] => return c
  | t :: _ => .error ("Trailing tokens remaining: " ++ t)

-- (* ################################################################# *)
-- (** * Examples *)
-- * 예제
--
-- Example eg1 : parse "
--   if x = y + 1 + 2 - y * 6 + 3 then
--     x := x * 1;
--     y := 0
--   else
--     skip
--   end  "
-- =
--   SomeE <{
--       if ("x" = ("y" + 1 + 2 - "y" * 6 + 3)) then
--         "x" := "x" * 1;
--         "y" := 0
--       else
--         skip
--       end }>.
-- Proof. cbv. reflexivity. Qed.

private theorem eq_ok_of_toOption {result : Except String Com} {cmd : Com}
    (h : result.toOption = some cmd) : result = .ok cmd := by
  cases result <;> simp_all [Except.toOption]

example : parse "if x = y + 1 + 2 - y * 6 + 3 then x := x * 1; y := 0 else skip end" =
    .ok (.ite (.eq (.id "x") (.plus
      (.minus (.plus (.plus (.id "y") (.num 1)) (.num 2)) (.mult (.id "y") (.num 6))) (.num 3)))
      (.seq (.assign "x" (.mult (.id "x") (.num 1))) (.assign "y" (.num 0))) .skip) := by
  apply eq_ok_of_toOption
  native_decide

--
-- Example eg2 : parse "
--   skip;
--   z:=x*y*(x*x);
--   while x=x do
--     if (z <= z*z) && ~(x = 2) then
--       x := z;
--       y := z
--     else
--       skip
--     end;
--     skip
--   end;
--   x:=z  "
-- =
--   SomeE <{
--       skip;
--       "z" := "x" * "y" * ("x" * "x");
--       while ("x" = "x") do
--         if ("z" <= "z" * "z") && ~("x" = 2) then
--           "x" := "z";
--           "y" := "z"
--         else
--           skip
--         end;
--         skip
--       end;
--       "x" := "z" }>.
-- Proof. cbv. reflexivity. Qed.

example : parse "skip; z:=x*y*(x*x); while x=x do if (z <= z*z) && ~(x = 2) then x := z; y := z else skip end; skip end; x:=z" =
    .ok (.seq .skip (.seq (.assign "z" (.mult (.mult (.id "x") (.id "y")) (.mult (.id "x") (.id "x"))))
      (.seq (.whileDo (.eq (.id "x") (.id "x"))
        (.seq (.ite (.and (.le (.id "z") (.mult (.id "z") (.id "z"))) (.not (.eq (.id "x") (.num 2))))
          (.seq (.assign "x" (.id "z")) (.assign "y" (.id "z"))) .skip) .skip))
        (.assign "x" (.id "z"))))) := by
  apply eq_ok_of_toOption
  native_decide

--
-- (* 2026-08-24 09:55 *)

end LF.ImpParser
