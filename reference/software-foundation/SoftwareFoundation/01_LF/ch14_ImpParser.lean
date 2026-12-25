import SoftwareFoundation.«01_LF».ch13_Imp

/-!
# Lean으로 어휘 분석하고 파싱하기

`ch13_Imp.lean`에서 Imp를 정의할 때는 구체 구문을 전혀 다루지 않았다. 프로그래머가 작성하는 문자열을 `AExp`,
`BExp`, `Com` 타입의 추상 구문 트리로 어떻게 바꿀지는 남겨 두었다. 이 장에서는 Lean의 함수형
프로그래밍 기능으로 간단한 어휘 분석기와 파서를 만들어 그 빈자리를 채운다.

여기의 세부 사항을 모두 이해할 필요는 없다. 그래서 설명은 짧고 연습문제도 없다. 목표는 이런 구현이
가능함을 보여 주는 것이다. 코드를 직접 살펴봐도 좋다. 대부분 복잡하지 않지만, 파서에서 사용하는 몇몇
‘모나드식’ 프로그래밍 패턴은 이해하는 데 시간이 좀 걸릴 수 있다. 결과가 궁금한 독자라면 마지막 예제
절까지 가볍게 훑어봐도 충분하다.
-/

namespace LF.ImpParser

open LF.Imp

/-!
## 내부 구현

### 어휘 분석

첫 단계에서는 입력 문자열을 토큰으로 자른다. 이를 위해 문자를 네 종류로 나눈다. 공백(스페이스, 탭,
줄 바꿈, 캐리지 리턴), 글자, 숫자, 그 밖의 문자다.
-/

def isWhite (c : Char) : Bool := [' ', '\t', '\n', '\r'].contains c
def isLowerAlpha (c : Char) : Bool := decide ('a' ≤ c ∧ c ≤ 'z')
def isAlpha (c : Char) : Bool := isLowerAlpha c || decide ('A' ≤ c ∧ c ≤ 'Z')
def isDigit (c : Char) : Bool := decide ('0' ≤ c ∧ c ≤ '9')

inductive CharType where
  | white | alpha | digit | other
  deriving DecidableEq

def classifyChar (c : Char) : CharType :=
  if isWhite c then .white else if isAlpha c then .alpha else if isDigit c then .digit else .other

/-!
`String`은 귀납적으로 정의된 리스트가 아니다. 그래서 재귀할 수 있는 `List Char`로 바꾸었다가 다시
문자열로 되돌린다. 이 일을 하는 라이브러리 함수가 `String.toList`와 `String.ofList`다.
-/

abbrev listOfString := String.toList
abbrev stringOfList := String.ofList

/-!
보조 함수는 문자를 하나씩 훑는다. `cls`는 지금 읽고 있는 토큰의 종류이고, `acc`에는 지금까지 읽은 문자가
거꾸로 쌓인다. 괄호는 언제나 그 자체로 토큰이고, 공백을 만나면 토큰이 끝난다. 그 밖에는 문자의 종류가
같은 동안 토큰이 이어진다.
-/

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

example : tokenize "abc12=3  223*(3+(a+c))" =
    ["abc","12","=","3","223","*","(","3","+","(","a","+","c",")",")"] := rfl

/-!
이 어휘 분석기는 아주 단순하다. 연산자 두 개를 붙여 쓰면 한 토큰으로 합쳐지므로 사이를 띄어야 한다.
-/

#eval tokenize "x=~y"
-- ==> ["x", "=~", "y"]

/-!
### 파싱

#### 오류를 담는 옵션 타입

오류 메시지를 담을 수 있는 옵션 타입이다. 라이브러리 타입 `Except String α`의 생성자는 두 개다. `.ok x`는
결과 `x : α`를, `.error s`는 오류 메시지 `s : String`을 담는다.
-/

abbrev OptionE := Except String

/-!
`OptionE`에 대한 중첩 `match` 식은 Lean의 `do` 표기로 더 편하게 작성할 수 있다. `do` 블록에서 `let p ← e₁`
다음에 `e₂`를 쓰면 아래와 같은 뜻이다.

```
match e₁ with
| .ok p => e₂
| .error err => .error err
```

`return x`는 `.ok x`를 뜻한다. 따라서 오류가 하나라도 나면 블록 전체가 거기서 멈춘다.
-/

example : (do let x ← (.ok 2 : OptionE Nat); return x + 1) = .ok 3 := rfl
example : (do let x ← (.error "oops" : OptionE Nat); return x + 1) = .error "oops" := rfl

/-!
#### 파서를 구성하는 일반 조합자

`α`의 파서는 토큰 리스트를 받아, 실패하거나 `α` 타입의 값과 쓰지 않고 남은 토큰을 함께 반환한다.
-/

abbrev Parser (α : Type) := List Token → OptionE (α × List Token)

/-!
`p`가 0번 이상 나오는 것을 인식하는 단계 인덱스 기반 파서다. Lean은 재귀가 끝난다는 것을 확인해야 하는데,
`p`가 항상 토큰을 소비한다는 보장이 없다. 그래서 최대 단계 수를 나타내는 수를 하나 더 받아 그 수에 대해
재귀한다.
-/

def manyHelper (p : Parser α) (acc : List α) : Nat → Parser (List α)
  | 0, _ => .error "Too many recursive calls"
  | n+1, xs =>
    match p xs with
    | .error _ => .ok (acc.reverse, xs)
    | .ok (x, rest) => manyHelper p (x :: acc) n rest

def many (p : Parser α) := manyHelper p []

/-!
지정한 토큰 뒤에 `p`가 나오는 것을 인식하는 파서다.
-/

def firstExpect (t : Token) (p : Parser α) : Parser α
  | x :: xs => if x = t then p xs else .error ("expected '" ++ t ++ "'.")
  | [] => .error ("expected '" ++ t ++ "'.")

/-!
지정한 토큰 하나를 인식하는 파서다.
-/

def expect (t : Token) : Parser Unit := firstExpect t (fun xs => .ok ((),xs))

/-!
`p`를 시도하고, 실패하면 같은 입력에 `q`를 실행하는 파서다.
-/

private def alternative (p q : Parser α) : Parser α := fun xs =>
  match p xs with
  | .ok answer => .ok answer
  | .error _ => q xs

/-!
`p`를 실행하고 그 결과에 `f`를 적용하는 파서다.
-/

private def mapParser (f : α → β) (p : Parser α) : Parser β := fun xs => do
  let (a, rest) ← p xs
  return (f a, rest)

/-!
#### Imp의 재귀 하강 파서

식별자:
-/

def parseIdentifier : Parser String
  | [] => .error "Expected identifier"
  | x :: xs =>
    if x.toList.all isLowerAlpha then .ok (x,xs) else .error ("Illegal identifier:'" ++ x ++ "'")

/-!
수:
-/

def parseNumber : Parser Nat
  | [] => .error "Expected number"
  | x :: xs =>
    if x.toList.all isDigit then
      .ok (x.toList.foldl (fun n d => 10*n + (d.toNat - '0'.toNat)) 0, xs)
    else .error "Expected number"

/-!
산술식을 파싱한다. 우선순위 단계마다 함수가 하나씩 있다. `*`가 `+`와 `-`보다 더 단단히 묶인다. 함수들이
서로를 호출하므로 `mutual` 블록에서 함께 정의하고, 호출할 때마다 단계 수를 하나 줄여 넘긴다.
-/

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

/-!
불리언 식을 파싱한다.
-/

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

#check (parseConjunctionExp : Nat → Parser BExp)

/-!
이 파서들을 문자열에 시험해 보려면 먼저 문자열을 토큰으로 나누고 단계 수로 100을 준다.
-/

def testParsing (p : Nat → Parser α) (s : String) := p 100 (tokenize s)

#eval testParsing parseSumExp "1 + 2 * 3"
-- ==> Except.ok (LF.Imp.AExp.plus (LF.Imp.AExp.num 1)
--       (LF.Imp.AExp.mult (LF.Imp.AExp.num 2) (LF.Imp.AExp.num 3)), [])

#eval testParsing parseProductExp "x.y.(x.x).x"
-- ==> Except.ok (LF.Imp.AExp.id "x", [".", "y", ".", "(", "x", ".", "x", ")", ".", "x"])

#eval testParsing parseConjunctionExp "~(x=x&&x*x<=(x*x)*x)&&x=x"

/-!
두 번째 예에서 `.`은 Imp의 연산자가 아니다. 그래서 파서는 `x`까지만 읽고 나머지 토큰을 돌려준다.

명령을 파싱한다.
-/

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

/-!
마지막으로 `parse`가 모든 것을 하나로 묶는다. 단계 수로 1000을 주고, 토큰이 남으면 오류를 보고한다.
-/

def bignumber := 1000

def parse (str : String) : OptionE Com := do
  let (c, rest) ← parseSequencedCommand bignumber (tokenize str)
  match rest with
  | [] => return c
  | t :: _ => .error ("Trailing tokens remaining: " ++ t)

#eval parse "x := 1 )"
-- ==> Except.error "Trailing tokens remaining: )"

/-!
## 예제

`parse`가 기대한 트리를 반환한다는 것은 어떻게 증명할까? 아주 작은 프로그램이라면 `rfl`로 충분하다.
-/

example : parse "skip" = .ok .skip := rfl

/-!
하지만 `"x := 1"`만 되어도 단계 수 1000으로 증명 안에서 계산하기에는 너무 오래 걸려 `rfl`이 포기한다.
그래서 아래 예제에서는 `native_decide`를 쓴다. 명제가 참인지 판정하는 프로그램을 기계어로 컴파일해
실행하는 전술이다. 빠르지만 컴파일러까지 믿어야 하며, 이렇게 증명한 정리에 `#print axioms`를 쓰면 공리가
하나 더 나온다.

`native_decide`를 쓰려면 명제가 판정 가능해야 한다. `Option Com`의 상등은 Lean이 판정할 수 있지만
`Except String Com`에는 준비된 인스턴스가 없다. 그래서 작은 보조정리로 둘 사이를 잇는다.
-/

private theorem eq_ok_of_toOption {result : Except String Com} {cmd : Com}
    (h : result.toOption = some cmd) : result = .ok cmd := by
  cases result <;> simp_all [Except.toOption]

/-!
첫 번째 예제는 다음 프로그램을 파싱한다.

```
if x = y + 1 + 2 - y * 6 + 3 then
  x := x * 1;
  y := 0
else
  skip
end
```
-/

example : parse "if x = y + 1 + 2 - y * 6 + 3 then x := x * 1; y := 0 else skip end" =
    .ok (.ite (.eq (.id "x") (.plus
      (.minus (.plus (.plus (.id "y") (.num 1)) (.num 2)) (.mult (.id "y") (.num 6))) (.num 3)))
      (.seq (.assign "x" (.mult (.id "x") (.num 1))) (.assign "y" (.num 0))) .skip) := by
  apply eq_ok_of_toOption
  native_decide

/-!
두 번째 예제는 다음 프로그램을 파싱한다.

```
skip;
z := x * y * (x * x);
while x = x do
  if (z <= z * z) && ~(x = 2) then
    x := z;
    y := z
  else
    skip
  end;
  skip
end;
x := z
```
-/

example : parse "skip; z:=x*y*(x*x); while x=x do if (z <= z*z) && ~(x = 2) then x := z; y := z else skip end; skip end; x:=z" =
    .ok (.seq .skip (.seq (.assign "z" (.mult (.mult (.id "x") (.id "y")) (.mult (.id "x") (.id "x"))))
      (.seq (.whileDo (.eq (.id "x") (.id "x"))
        (.seq (.ite (.and (.le (.id "z") (.mult (.id "z") (.id "z"))) (.not (.eq (.id "x") (.num 2))))
          (.seq (.assign "x" (.id "z")) (.assign "y" (.id "z"))) .skip) .skip))
        (.assign "x" (.id "z"))))) := by
  apply eq_ok_of_toOption
  native_decide

end LF.ImpParser
