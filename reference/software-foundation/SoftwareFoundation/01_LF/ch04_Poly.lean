/-
# 04. Poly: Polymorphism and Higher-Order Functions

# 04. Poly: 다형성과 고차 함수

원문: https://softwarefoundations.cis.upenn.edu/lf-current/Poly.html
처음에는 다형 리스트 `MyList`를 직접 정의해 보고, 이후에는 Lean 내장 `List`를 쓰되
`app`, `rev` 같은 함수는 직접 정의한 것을 쓴다.
-/
import SoftwareFoundation.«01_LF».ch01_Basics

namespace LF.Poly



open LF.Basics (even odd eqb leb)

-- (** * Poly: Polymorphism and Higher-Order Functions *)
-- * Poly: 다형성과 고차 함수
--
-- (* Final reminder: Please do not put solutions to the exercises in
--    publicly accessible places.  Thank you!! *)
-- 마지막으로 부탁한다. 연습문제 풀이는 누구나 접근할 수 있는 곳에 올리지 말아 달라. 고맙다!
--
-- (* Suppress some annoying warnings from Rocq: *)
-- Rocq가 내는 몇 가지 번거로운 경고를 숨긴다.
-- Set Warnings "-notation-overridden".
-- From LF Require Export Lists.
--
-- (* ################################################################# *)
-- (** * Polymorphism *)
-- * 다형성
--
-- (** In this chapter we continue our development of basic
--     concepts of functional programming.  The critical new ideas are
--     _polymorphism_ (abstracting functions over the types of the data
--     they manipulate) and _higher-order functions_ (treating functions
--     as data).  We begin with polymorphism. *)
-- 이 장에서는 함수형 프로그래밍의 기본 개념을 더 살펴본다. 새로 배울 두 가지는 _다형성_, 즉 함수가
-- 다루는 데이터의 타입을 추상화하는 방법과 _고차 함수_, 즉 함수를 데이터처럼 다루는 방법이다.
-- 다형성부터 시작하자.
--
-- (* ================================================================= *)
-- (** ** Polymorphic Lists *)
-- ** 다형 리스트
--
-- (** In the last chapter, we worked with lists containing just
--     numbers.  Obviously, interesting programs also need to be able to
--     manipulate lists with elements from other types -- lists of
--     booleans, lists of lists, etc.  We _could_ just define a new
--     inductive datatype for each of these, for example... *)
-- 지난 장에서는 수만 담은 리스트를 다뤘다. 실제 프로그램에서는 불 값의 리스트, 리스트의 리스트처럼
-- 다른 타입의 원소도 다룰 수 있어야 한다. 종류마다 새로운 귀납적 데이터 타입을 정의할 수도 있다.
-- 예를 들면 다음과 같다.
--
inductive BoolList where
  | nil
  | cons (head : Bool) (tail : BoolList)

-- Inductive boollist : Type :=
--   | bool_nil
--   | bool_cons (b : bool) (l : boollist).
--
-- (** ... but this would quickly become tedious: not only would we
--     have to make up different constructor names for each datatype, but --
--     even worse -- we would also need to define new versions of all
--     the list manipulating functions ([length], [app], [rev], etc.) and all
--     their properties ([rev_length], [app_assoc], etc.) for each
--     new definition. *)
-- 하지만 금방 일이 번거로워진다. 데이터 타입마다 생성자 이름을 새로 지어야 하고, 더구나 리스트를
-- 다루는 함수([length], [app], [rev] 등)와 그 성질([rev_length], [app_assoc] 등)도 새 타입마다
-- 다시 정의해야 한다.
--
-- (** To avoid all this repetition, Rocq supports _polymorphic_
--     inductive type definitions.  For example, here is a _polymorphic
--     list_ datatype. *)
-- 이런 반복을 피하려고 Rocq는 _다형적인_ 귀납적 타입 정의를 지원한다. 다음은 _다형 리스트_
-- 타입이다.
--

/-! ## 다형 리스트 -/

inductive MyList (α : Type) where
  | nil
  | cons (x : α) (l : MyList α)
  deriving Repr

-- Inductive list (X:Type) : Type :=
--   | nil
--   | cons (x : X) (l : list X).
--
-- (** This is exactly like the definition of [natlist] from the
--     previous chapter, except that the [nat] argument to the [cons]
--     constructor has been replaced by an arbitrary type [X], a binding
--     for [X] has been added to the function header on the first line,
--     and the occurrences of [natlist] in the types of the constructors
--     have been replaced by [list X].  We can now write [list nat] instead
--     of [natlist].
-- 지난 장의 [natlist] 정의와 거의 같다. [cons]가 받던 [nat]를 임의의 타입 [X]로 바꾸고 첫 줄의
-- 선언부에 [X]를 매개변수로 추가했다. 생성자의 타입에 있던 [natlist]도 [list X]로 바꿨다. 이제
-- [natlist] 대신 [list nat]라고 쓸 수 있다.
--
--     What sort of thing is [list] itself?  A good way to think about it
--     is that the definition of [list] is a _function_ from [Type]s to
--     [Inductive] definitions; or, to put it more concisely, [list] is a
--     function from [Type]s to [Type]s.  For any particular type [X],
--     the type [list X] is the [Inductive]ly defined set of lists whose
--     elements are of type [X]. *)
-- 그렇다면 [list] 자체는 무엇일까? [list] 정의는 [Type]을 받아 [Inductive] 정의를 돌려주는
-- _함수_로 볼 수 있다. 간단히 말하면 [list]는 [Type]에서 [Type]으로 가는 함수다. 특정 타입 [X]에
-- 대해 [list X]는 원소의 타입이 [X]인 리스트들을 귀납적으로 정의한 집합이다.
--
--
#check MyList

-- Check list : Type -> Type.
--
-- (** The [X] in the definition of [list] automatically becomes a
--     parameter to the constructors [nil] and [cons] -- that is, [nil]
--     and [cons] are now polymorphic constructors; when we use them, we
--     must provide, as a first argument, the type of the list they are
--     building. For example, [nil nat] is the empty list of type [nat]. *)
-- [list] 정의의 [X]는 자동으로 생성자 [nil]과 [cons]의 매개변수가 된다. 이제 두 생성자에도
-- 다형성이 있다. 사용할 때는 만들 리스트의 원소 타입을 첫 인수로 준다. 예를 들어 [nil nat]는 [nat]를
-- 원소 타입으로 하는 빈 리스트다.
--
#check (@MyList.nil Nat : MyList Nat)

-- Check (nil nat) : list nat.
--
-- (** Similarly, [cons nat] adds an element of type [nat] to a list of
--     type [list nat]. Here is an example of forming a list containing
--     just the natural number 3. *)
-- 마찬가지로 [cons nat]는 [list nat] 타입의 리스트에 [nat] 타입의 원소 하나를 추가한다. 자연수 3만
-- 담은 리스트를 만드는 예를 보자.
--
#check (@MyList.cons Nat 3 (@MyList.nil Nat) : MyList Nat)

-- Check (cons nat 3 (nil nat)) : list nat.
--
-- (** What might the type of [nil] be? We can read off the type
--     [list X] from the definition, but this omits the binding for [X]
--     which is the parameter to [list]. [Type -> list X] does not
--     explain the meaning of [X]. [(X : Type) -> list X] comes
--     closer. Rocq's notation for this situation is [forall X : Type,
--     list X]. *)
-- [nil]의 타입은 무엇일까? 정의에는 [list X]라고 적혀 있지만 이것만으로는 [list]의 매개변수 [X]를
-- 어디서 가져오는지 알 수 없다. [Type -> list X] 역시 [X]가 무엇인지 설명하지 못한다.
-- [(X : Type) -> list X]가 더 가깝다. Rocq에서는 이 타입을 [forall X : Type, list X]로 쓴다.
--
#check @MyList.nil

-- Check nil : forall X : Type, list X.
--
-- (** Similarly, the type of [cons] from the definition looks like
--     [X -> list X -> list X], but using this convention to explain the
--     meaning of [X] results in the type [forall X, X -> list X -> list
--     X]. *)
-- 마찬가지로 정의에 적힌 [cons]의 타입은 [X -> list X -> list X]처럼 보이지만, [X]가 매개변수임을
-- 드러내면 [forall X, X -> list X -> list X]이다.
--
#check @MyList.cons

-- Check cons : forall X : Type, X -> list X -> list X.
--
-- (** (A side note on notations: In .v files, the "forall"
--     quantifier is spelled out in letters.  In the corresponding HTML
--     files (and in the way some IDEs show .v files, depending on the
--     settings of their display controls), [forall] is usually typeset
--     as the standard mathematical "upside down A," though you'll still
--     see the spelled-out "forall" in a few places.  This is just a
--     quirk of typesetting -- there is no difference in meaning.) *)
-- 표기에 관해 덧붙이자. .v 파일에서는 전칭 기호를 “forall”이라고 풀어 쓴다. 해당 HTML 파일과 일부
-- IDE의 .v 파일 화면에서는 표시 설정에 따라 보통 수학 기호인 뒤집힌 A(∀)로 표시한다. 간혹
-- “forall”이 그대로 보이는 곳도 있지만 뜻은 같다.
--
-- (** Having to supply a type argument for every single use of a
--     list constructor would be rather burdensome; we will soon see ways
--     of reducing this annotation burden. *)
-- 리스트 생성자를 쓸 때마다 타입 인수를 적으면 번거롭다. 잠시 뒤 이 부담을 줄이는 방법을 살펴본다.
--
#check MyList.cons 2 (MyList.cons 1 MyList.nil)

-- Check (cons nat 2 (cons nat 1 (nil nat)))
--       : list nat.
--
-- (** We can now go back and make polymorphic versions of all the
--     list-processing functions that we wrote before.  Here is [repeat],
--     for example: *)
-- 앞에서 작성한 리스트 처리 함수도 이제 다형 함수로 다시 만들 수 있다. [repeat]를 예로 들어 보자.
--

def MyList.repeat' {α : Type} (x : α) : Nat → MyList α
  | 0 => .nil
  | count + 1 => .cons x (MyList.repeat' x count)

example : MyList.repeat' 4 2 = .cons 4 (.cons 4 .nil) := rfl

-- Fixpoint repeat (X : Type) (x : X) (count : nat) : list X :=
--   match count with
--   | 0 => nil X
--   | S count' => cons X x (repeat X x count')
--   end.
--
-- (** As with [nil] and [cons], we can use [repeat] by applying it
--     first to a type and then to an element of this type (and a number): *)
-- [nil], [cons]와 마찬가지로 [repeat]에도 먼저 타입을 주고 이어서 그 타입의 원소와 수 하나를 준다.
--
-- Example test_repeat1 :
--   repeat nat 4 2 = cons nat 4 (cons nat 4 (nil nat)).
-- Proof. reflexivity. Qed.
--
-- (** To use [repeat] to build other kinds of lists, we simply
--     instantiate it with an appropriate type parameter: *)
-- [repeat]로 다른 종류의 리스트를 만들려면 원하는 원소 타입을 타입 매개변수에 넣으면 된다.
--
example : MyList.repeat' false 1 = .cons false .nil := rfl

-- Example test_repeat2 :
--   repeat bool false 1 = cons bool false (nil bool).
-- Proof. reflexivity. Qed.
--
-- (** **** Exercise: 2 stars, standard, optional (mumble_grumble)
-- **** 연습문제: 별 2개, 표준, 선택 (mumble_grumble)
--
--     Consider the following two inductively defined types. *)
-- 다음 두 귀납적 타입 정의를 살펴보라.
--

/-! ### Exercise: 2 stars, standard (mumble_grumble)

### 연습문제: 별 2개, 표준 (mumble_grumble)
아래 중 well-typed인 것은? `#check`로 확인해 본다. -/

namespace MumbleGrumble

-- Module MumbleGrumble.
--

inductive Mumble where
  | a
  | b (x : Mumble) (y : Nat)
  | c

-- Inductive mumble : Type :=
--   | a
--   | b (x : mumble) (y : nat)
--   | c.
--

inductive Grumble (X : Type) where
  | d (m : Mumble)
  | e (x : X)

-- #check (Grumble.d (Mumble.b Mumble.a 5))
-- #check (Grumble.d (X := Mumble) (Mumble.b Mumble.a 5))
-- #check (Grumble.d (X := Bool) (Mumble.b Mumble.a 5))
-- #check (Grumble.e (X := Bool) true)
-- #check (Grumble.e (X := Mumble) (Mumble.b Mumble.c 0))
-- #check (Grumble.e (X := Bool) (Mumble.b Mumble.c 0))
-- #check Mumble.c

end MumbleGrumble

-- Inductive grumble (X:Type) : Type :=
--   | d (m : mumble)
--   | e (x : X).
--
-- (** Which of the following are well-typed elements of [grumble X] for
--     some type [X]?  (Add YES or NO to each line.)
-- 다음 중 어떤 식이 적당한 타입 [X]에 대해 [grumble X]의 올바른 원소가 되는가? 각 줄에 YES 또는
-- NO를 적어라.
--       - [d (b a 5)]
--       - [d mumble (b a 5)]
--       - [d bool (b a 5)]
--       - [e bool true]
--       - [e mumble (b c 0)]
--       - [e bool (b c 0)]
--       - [c]  *)
-- (* FILL IN HERE *)
-- End MumbleGrumble.
-- (** [] *)
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Type Annotation Inference *)
-- *** 타입 표기 추론
--
-- (** Let's write the definition of [repeat] again, but this time we
--     won't specify the types of any of the arguments.  Will Rocq still
--     accept it? *)
-- [repeat]의 정의를 다시 적어 보자. 이번에는 인수의 타입을 하나도 적지 않는다. Rocq가 이 정의를
-- 받아들일까?
--
def repeatExplicit (α : Type) (x : α) : Nat → MyList α
  | 0 => @MyList.nil α
  | n + 1 => @MyList.cons α x (repeatExplicit α x n)

-- Fixpoint repeat' X x count : list X :=
--   match count with
--   | 0        => nil X
--   | S count' => cons X x (repeat' X x count')
--   end.
--
-- (** Indeed it will.  Let's see what type Rocq has assigned to [repeat']... *)
-- 그렇다. Rocq가 [repeat']에 어떤 타입을 부여했는지 보자.
--
#check repeatExplicit
#check @MyList.repeat'

-- Check repeat'
--   : forall X : Type, X -> nat -> list X.
-- Check repeat
--   : forall X : Type, X -> nat -> list X.
--
-- (** It has exactly the same type as [repeat].  Rocq was able to
--     use _type inference_ to deduce what the types of [X], [x], and
--     [count] must be, based on how they are used.  For example, since
--     [X] is used as an argument to [cons], it must be a [Type], since
--     [cons] expects a [Type] as its first argument; matching [count]
--     with [0] and [S] means it must be a [nat]; and so on.
-- [repeat]와 타입이 정확히 같다. Rocq는 [X], [x], [count]가 어디에 쓰였는지 보고 _타입 추론_으로
-- 각각의 타입을 알아냈다. 예를 들어 [cons]의 첫 인수는 [Type]이어야 하므로 그 자리에 쓴 [X]는
-- [Type]이다. [count]는 [0], [S]와 패턴 매칭하므로 [nat]여야 한다. 나머지도 같은 방식이다.
--
--     This powerful facility means we don't always have to write
--     explicit type annotations everywhere, although explicit type
--     annotations can still be quite useful as documentation and sanity
--     checks, so we will continue to use them much of the time. *)
-- 덕분에 모든 곳에 타입을 명시하지 않아도 된다. 다만 타입을 적어 두면 정의를 읽는 사람에게 정보가
-- 되고, 의도한 타입과 일치하는지 점검할 수도 있으므로 이 책에서는 앞으로도 자주 명시한다.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Type Argument Synthesis *)
-- *** 타입 인수 추론
--
-- (** To use a polymorphic function, we need to pass it one or
--     more types in addition to its other arguments.  For example, the
--     recursive call in the body of the [repeat] function above must
--     pass along the type [X].  But since the second argument to
--     [repeat] is an element of [X], it seems entirely obvious that the
--     first argument can only be [X] -- why should we have to write it
--     explicitly?
-- 다형 함수를 쓰려면 보통 인수와 함께 타입도 하나 이상 넘겨야 한다. 예를 들어 위 [repeat]의
-- 본문에서 재귀 호출을 할 때 타입 [X]도 넘겨야 한다. 하지만 둘째 인수가 [X]의 원소라면 첫 인수는
-- 당연히 [X]다. 굳이 다시 적어야 할까?
--
--     Fortunately, Rocq permits us to avoid this kind of redundancy.  In
--     place of any type argument we can write a "hole" [_], which can be
--     read as "Please try to figure out for yourself what belongs here."
--     More precisely, when Rocq encounters a [_], it will attempt to
--     _unify_ all locally available information -- the type of the
--     function being applied, the types of the other arguments, and the
--     type expected by the context in which the application appears --
--     to determine what concrete type should replace the [_].
-- Rocq에서는 타입 인수 자리에 구멍 [_]을 써서 중복을 피할 수 있다. “여기에 무엇이 들어갈지 알아내
-- 달라”는 뜻이다. 정확히 말해 Rocq는 [_]를 만나면 함수의 타입, 다른 인수들의 타입, 함수를 적용한
-- 자리에 문맥이 요구하는 타입을 모아 _통일_(unification)한다. 그 결과로 [_]를 채울 구체적인 타입을
-- 알아낸다.
--
--     This may sound similar to type annotation inference -- and, indeed,
--     the two procedures rely on the same underlying mechanisms.  Instead
--     of simply omitting the types of some arguments to a function, like
-- 타입 표기를 추론하는 방식과 비슷하게 들릴 것이다. 실제로 두 절차는 같은 원리를 쓴다. 다음처럼
-- 함수의 일부 인수 타입을 통째로 생략할 수도 있고,
--
--       repeat' X x count : list X :=
--
--     we can also replace the types with holes
-- 다음처럼 타입 자리에 구멍을 써도 된다.
--
--       repeat' (X : _) (x : _) (count : _) : list X :=
--
--     to tell Rocq to attempt to infer the missing information.
-- 두 방법 모두 빠진 정보를 추론하도록 Rocq에 맡긴다.
--
--     Using holes, the [repeat] function can be written like this: *)
-- 구멍을 사용하면 [repeat]를 다음처럼 쓸 수 있다.
--
def repeatInferred (α : Type) (x : α) : Nat → MyList α
  | 0 => @MyList.nil _
  | n + 1 => @MyList.cons _ x (repeatInferred _ x n)

-- Fixpoint repeat'' X x count : list X :=
--   match count with
--   | 0        => nil _
--   | S count' => cons _ x (repeat'' _ x count')
--   end.
--
-- (** In this instance, we don't save much by writing [_] instead of
--     [X].  But in many cases the difference in both keystrokes and
--     readability is nontrivial.  For example, suppose we want to write
--     down a list containing the numbers [1], [2], and [3].  Instead of
--     this... *)
-- 이번에는 [X] 대신 [_]를 적어도 별 차이가 없다. 하지만 입력할 양이나 가독성이 크게 달라지는
-- 경우도 많다. 수 [1], [2], [3]을 담은 리스트를 적는다고 하자. 다음처럼 적는 대신,
--
/- @는 생성자의 암시적 타입 인수까지 직접 적을 수 있게 한다. -/
def list123 := @MyList.cons Nat 1 (@MyList.cons Nat 2 (@MyList.cons Nat 3 (@MyList.nil Nat)))

-- Definition list123 :=
--   cons nat 1 (cons nat 2 (cons nat 3 (nil nat))).
--
-- (** ...we can use holes to write this: *)
-- 구멍을 써서 이렇게 적을 수 있다.
--
def list123' : MyList Nat := @MyList.cons _ 1 (@MyList.cons _ 2 (@MyList.cons _ 3 (@MyList.nil _)))

-- Definition list123' :=
--   cons _ 1 (cons _ 2 (cons _ 3 (nil _))).
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Implicit Arguments *)
-- *** 암시적 인수
--
-- (** In fact, we can go further and even avoid writing [_]'s in most
--     cases by telling Rocq _always_ to infer the type argument(s) of a
--     given function.
-- 한 걸음 더 나아가 특정 함수의 타입 인수를 _항상_ 추론하도록 Rocq에 알려 주면 대부분 [_]조차 쓸
-- 필요가 없다.
--
--     The [Arguments] directive specifies the name of the function (or
--     constructor) and then lists the (leading) argument names to be
--     treated as implicit, each surrounded by curly braces. *)
-- [Arguments] 지시문에는 함수나 생성자의 이름을 쓰고, 그 뒤에 앞쪽 인수 가운데 암시적으로 처리할
-- 인수의 이름을 각각 중괄호로 감싸 나열한다.
--
-- Arguments nil {X}.
-- Arguments cons {X}.
-- Arguments repeat {X}.
--
-- (** Now we don't have to supply any type arguments at all in the example: *)
-- 이제 이 예에서는 타입 인수를 하나도 적을 필요가 없다.
--
def list123'' : MyList Nat := .cons 1 (.cons 2 (.cons 3 .nil))

-- Definition list123'' := cons 1 (cons 2 (cons 3 nil)).
--
-- (** Alternatively, we can declare an argument to be implicit
--     when defining the function itself, by surrounding it in curly
--     braces instead of parens.  For example: *)
-- 함수를 정의할 때 매개변수를 소괄호 대신 중괄호로 감싸 곧바로 암시적 인수로 선언할 수도 있다.
-- 예를 들어 다음과 같다.
--
-- Fixpoint repeat''' {X : Type} (x : X) (count : nat) : list X :=
--   match count with
--   | 0        => nil
--   | S count' => cons x (repeat''' x count')
--   end.
--
-- (** (Note that we didn't even have to provide a type argument to the
--     recursive call to [repeat'''].  Indeed, it would be invalid to
--     provide one, because Rocq is not expecting it.) *)
-- [repeat''']를 재귀 호출할 때도 타입 인수를 줄 필요가 없다. 오히려 Rocq가 이 자리에서 타입 인수를
-- 받지 않으므로 명시하면 오류가 난다.
--
-- (** We will use the latter style whenever possible, but we will
--     continue to use explicit [Argument] declarations for [Inductive]
--     constructors.  The reason for this is that marking the parameter
--     of an inductive type as implicit causes it to become implicit for
--     the type itself, not just for its constructors.  For instance,
--     consider the following alternative definition of the [list]
--     type: *)
-- 가능하면 두 번째 방식을 쓰되 [Inductive] 생성자에는 계속 별도 [Argument] 선언을 사용한다. 귀납적
-- 타입의 매개변수를 암시적으로 표시하면 생성자에서뿐 아니라 타입 자체에서도 암시적이 되기
-- 때문이다. 다음과 같이 [list]를 정의한 경우를 보자.
--
inductive ImplicitList {α : Type} where
  | nil
  | cons (head : α) (tail : ImplicitList (α := α))

#check @ImplicitList.cons

-- Inductive list' {X:Type} : Type :=
--   | nil'
--   | cons' (x : X) (l : list').
--
-- (** Because [X] is declared as implicit for the _entire_ inductive
--     definition including [list'] itself, we now have to write just
--     [list'] whether we are talking about lists of numbers or booleans
--     or anything else, rather than [list' nat] or [list' bool] or
--     whatever; this is a step too far. *)
-- [list'] 자체를 포함한 귀납적 정의 _전체_에서 [X]를 암시적으로 선언했다. 그러면 수의 리스트인지
-- 불 값의 리스트인지에 상관없이 [list' nat]이나 [list' bool]처럼 쓰지 못하고 그저 [list']라고
-- 적어야 한다. 여기까지 생략하는 것은 바람직하지 않다.
--
-- (** Let's finish by re-implementing a few other standard list
--     functions on our new polymorphic lists... *)
-- 이제 새 다형 리스트 위에 표준 리스트 함수 몇 개를 다시 구현해 보자.
--

/-! ## 여기부터 내장 `List` 사용 -/

def app {α : Type} : List α → List α → List α
  | [], l2 => l2
  | h :: t, l2 => h :: app t l2

-- Fixpoint app {X : Type} (l1 l2 : list X) : list X :=
--   match l1 with
--   | nil      => l2
--   | cons h t => cons h (app t l2)
--   end.
--

def rev {α : Type} : List α → List α
  | [] => []
  | h :: t => app (rev t) [h]

-- Fixpoint rev {X:Type} (l:list X) : list X :=
--   match l with
--   | nil      => nil
--   | cons h t => app (rev t) (cons h nil)
--   end.
--

def length {α : Type} : List α → Nat
  | [] => 0
  | _ :: t => length t + 1

-- Fixpoint length {X : Type} (l : list X) : nat :=
--   match l with
--   | nil => 0
--   | cons _ l' => S (length l')
--   end.
--
example : rev [1, 2] = [2, 1] := rfl

-- Example test_rev1 :
--   rev (cons 1 (cons 2 nil)) = (cons 2 (cons 1 nil)).
-- Proof. reflexivity. Qed.
--
example : rev [true] = [true] := rfl

-- Example test_rev2:
--   rev (cons true nil) = cons true nil.
-- Proof. reflexivity. Qed.
--
example : length [1, 2, 3] = 3 := rfl

-- Example test_length1: length (cons 1 (cons 2 (cons 3 nil))) = 3.
-- Proof. reflexivity. Qed.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Supplying Type Arguments Explicitly *)
-- *** 타입 인수 명시하기
--
-- (** One small problem with declaring arguments to be implicit is
--     that, once in a while, Rocq does not have enough local information
--     to determine a type argument; in such cases, we need to tell Rocq
--     that we want to give the argument explicitly just this time.  For
--     example, suppose we write this: *)
-- 인수를 암시적으로 선언하면 간혹 Rocq가 주변 정보만으로 타입 인수를 결정하지 못한다. 이럴 때는
-- 이번만 인수를 명시하겠다고 알려 줘야 한다. 다음처럼 적었다고 하자.
--
/- 빈 리스트에는 원소가 없어 Lean이 타입을 추론할 단서가 없다. 아래처럼 결과 타입이나 @List.nil의 타입 인수를 적는다. -/

-- Fail Definition mynil := nil.
--
-- (** (The [Fail] qualifier that appears before [Definition] can be
--     used with _any_ command, and is used to ensure that that command
--     indeed fails when executed. If the command does fail, Rocq prints
--     the corresponding error message, but continues processing the rest
--     of the file.)
-- [Definition] 앞의 [Fail]은 _어떤_ 명령에도 붙일 수 있다. 그 명령을 실행했을 때 실제로 실패하는지
-- 확인한다. 예상대로 실패하면 Rocq는 오류 메시지를 출력하고 파일의 나머지 부분을 계속 처리한다.
--
--     Here, Rocq gives us an error because it doesn't know what type
--     argument to supply to [nil].  We can help it by providing an
--     explicit type declaration (so that Rocq has more information
--     available when it gets to the "application" of [nil]): *)
-- 여기서는 Rocq가 [nil]에 어떤 타입 인수를 줄지 몰라 오류가 난다. 타입을 명시해 주면 Rocq가 [nil]의
-- 적용을 처리할 때 참고할 정보가 늘어난다.
--
def mynil : List Nat := []

-- Definition mynil : list nat := nil.
--
-- (** Alternatively, we can disable the implicit argument to [nil] by
--     prefixing the function name with [@]. This allows us to apply [@nil]
--     _explicitly_ to an appropriate type. *)
-- 또는 함수 이름 앞에 [@]를 붙여 [nil]의 암시적 인수 처리를 끌 수 있다. 그러면 원하는 타입에
-- [@nil]을 _명시적으로_ 적용할 수 있다.
--
#check @List.nil

-- Check @nil : forall X : Type, list X.
--
def mynil' := @List.nil Nat

-- Definition mynil' := @nil nat.
--
-- (** (Note that we cannot just write [nil nat] here, without the
--     [@]: the [Implicit Arguments] declaration above means that [nil
--     nat] is now interpreted by Rocq as [@nil ?X nat], where [?X] is
--     some unknown type that should be filled in by implicit argument
--     synthesis.) *)
-- 여기서 [@] 없이 [nil nat]라고만 쓸 수는 없다. 앞의 [Implicit Arguments] 선언에 따라 Rocq는
-- [nil nat]를 [@nil ?X nat]로 해석한다. [?X]는 암시적 인수 합성으로 채워야 할 미지의 타입이다.
-- Fail Check (nil nat).
--
-- (** Using argument synthesis and implicit arguments, we can
--     define convenient notation for lists, as before.  Since we have
--     made the constructor type arguments implicit, Rocq will know to
--     automatically infer these when we use the notations. *)
-- 인수 합성과 암시적 인수를 이용하면 앞에서처럼 리스트를 쓰기 편한 표기를 정의할 수 있다. 생성자의
-- 타입 인수를 암시적으로 만들었으므로 이 표기를 쓸 때마다 Rocq가 알아서 타입을 추론한다.
--
-- Notation "x :: y" := (cons x y)
--                      (at level 60, right associativity).
-- Notation "[ ]" := nil.
-- Notation "[ x ; .. ; y ]" := (cons x .. (cons y []) ..).
-- Notation "x ++ y" := (app x y)
--                      (at level 60, right associativity).
--
-- (** Now lists can be written just the way we'd hope: *)
-- 이제 리스트를 기대한 모양 그대로 쓸 수 있다.
--
def list123''' : List Nat := [1, 2, 3]

-- Definition list123''' := [1; 2; 3].
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Exercises *)
-- *** 연습문제
--
-- (** **** Exercise: 2 stars, standard (poly_exercises)
-- **** 연습문제: 별 2개, 표준 (poly_exercises)
--
--     Here are a few simple exercises, just like ones in the [Lists]
--     chapter, for practice with polymorphism.  Complete the proofs
--     below. *)
-- [Lists] 장에서 본 것과 비슷한 간단한 문제로 다형성을 연습해 보자. 아래 증명을 완성하라.
--

/-! ### Exercise: 2 stars, standard (poly_exercises) -/
-- ### 연습문제: 별 2개, 표준 (poly_exercises)

theorem app_nil_r {α : Type} (l : List α) : app l [] = l := by
  sorry

-- Theorem app_nil_r : forall (X : Type), forall l : list X,
--   l ++ [] = l.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

theorem app_assoc {α : Type} (l m n : List α) : app l (app m n) = app (app l m) n := by
  sorry

-- Theorem app_assoc : forall A (l m n : list A),
--   l ++ m ++ n = (l ++ m) ++ n.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

theorem app_length {α : Type} (l1 l2 : List α) :
    length (app l1 l2) = length l1 + length l2 := by
  sorry

-- Lemma app_length : forall (X : Type) (l1 l2 : list X),
--   length (l1 ++ l2) = length l1 + length l2.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard (more_poly_exercises)
-- **** 연습문제: 별 2개, 표준 (more_poly_exercises)
--
--     Here are some slightly more interesting ones... *)
-- 이번에는 조금 더 흥미로운 문제를 풀어 보자.
--

/-! ### Exercise: 2 stars, standard (more_poly_exercises) -/
-- ### 연습문제: 별 2개, 표준 (more_poly_exercises)

theorem rev_app_distr {α : Type} (l1 l2 : List α) :
    rev (app l1 l2) = app (rev l2) (rev l1) := by
  sorry

-- Theorem rev_app_distr: forall X (l1 l2 : list X),
--   rev (l1 ++ l2) = rev l2 ++ rev l1.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

theorem rev_involutive {α : Type} (l : List α) : rev (rev l) = l := by
  sorry

-- Theorem rev_involutive : forall X : Type, forall l : list X,
--   rev (rev l) = l.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)
-- (** ** Polymorphic Pairs *)
-- ** 다형 순서쌍
--
-- (** Following the same pattern, the definition for pairs of
--     numbers that we gave in the last chapter can be generalized to
--     _polymorphic pairs_, often called _products_: *)
-- 같은 방식으로 지난 장에서 정의했던 수의 쌍을 _다형 쌍_으로 일반화할 수 있다. 이를 흔히
-- _곱_이라고 부른다.
--
inductive Product (α β : Type) where
  | pair (first : α) (second : β)

-- Inductive prod (X Y : Type) : Type :=
-- | pair (x : X) (y : Y).
--
-- Arguments pair {X} {Y}.
--
-- (** As with lists, we make the type arguments implicit and define the
--     familiar concrete notation. *)
-- 리스트에서처럼 타입 인수를 암시적으로 만들고 익숙한 표기를 정의한다.
--
-- Notation "( x , y )" := (pair x y).
--
-- (** We can also use the [Notation] mechanism to define the standard
--     notation for _product types_ (i.e., the types of pairs): *)
-- [Notation]을 이용하면 _곱 타입_, 즉 쌍의 타입에 대해서도 표준 표기를 정의할 수 있다.
--
-- Notation "X * Y" := (prod X Y) : type_scope.
--
-- (** (The annotation [: type_scope] tells Rocq that this abbreviation
--     should only be used when parsing types, not when parsing
--     expressions.  This avoids a clash with the multiplication
--     symbol.) *)
-- [: type_scope]는 이 약식을 타입을 읽을 때만 사용하라고 Rocq에 알려 준다. 일반 식을 읽을 때는
-- 적용하지 않으므로 곱셈 기호와 충돌하지 않는다.
--
-- (** It is easy at first to get [(x,y)] and [X*Y] confused.
--     Remember that [(x,y)] is a _value_ built from two other values,
--     while [X*Y] is a _type_ built from two other types.  If [x] has
--     type [X] and [y] has type [Y], then [(x,y)] has type [X*Y]. *)
-- 처음에는 [(x,y)]와 [X*Y]가 헷갈리기 쉽다. [(x,y)]는 두 값으로 만든 _값_이고 [X*Y]는 두 타입으로
-- 만든 _타입_이다. [x]의 타입이 [X]이고 [y]의 타입이 [Y]이면 [(x,y)]의 타입은 [X*Y]다.
--
-- (** The first and second projection functions now look pretty
--     much as they would in any functional programming language. *)
-- 이제 첫째 성분과 둘째 성분을 꺼내는 사영 함수도 다른 함수형 언어에서 쓰는 모양과 거의 같다.
--
def Product.fst {α β : Type} : Product α β → α
  | .pair x _ => x

-- Definition fst {X Y : Type} (p : X * Y) : X :=
--   match p with
--   | (x, y) => x
--   end.
--
def Product.snd {α β : Type} : Product α β → β
  | .pair _ y => y

-- Definition snd {X Y : Type} (p : X * Y) : Y :=
--   match p with
--   | (x, y) => y
--   end.
--
-- (** The following function takes two lists and combines them
--     into a list of pairs.  In other functional languages, it is often
--     called [zip]; we call it [combine] for consistency with Rocq's
--     standard library. *)
-- 다음 함수는 두 리스트를 받아 쌍의 리스트 하나로 합친다. 다른 함수형 언어에서는 흔히 [zip]이라
-- 부르지만 여기서는 Rocq 표준 라이브러리를 따라 [combine]이라 부른다.
--

/-! ## 다형 쌍 -/

/-! ### Exercise: 2 stars, standard, especially useful (split) -/
-- ### 연습문제: 별 2개, 표준, 특히 유용 (split)

def combine {α β : Type} : List α → List β → List (α × β)
  | [], _ => []
  | _, [] => []
  | x :: tx, y :: ty => (x, y) :: combine tx ty

-- Fixpoint combine {X Y : Type} (lx : list X) (ly : list Y)
--            : list (X*Y) :=
--   match lx, ly with
--   | [], _ => []
--   | _, [] => []
--   | x :: tx, y :: ty => (x, y) :: (combine tx ty)
--   end.
--
/- @combine은 두 원소 타입을 드러낸다. 두 입력의 길이가 다르면 짧은 쪽에서 짝짓기가 끝난다. -/
#check @combine
#eval combine [1, 2] [false, false, true, true]

-- (** **** Exercise: 1 star, standard, optional (combine_checks)
-- **** 연습문제: 별 1개, 표준, 선택 (combine_checks)
--
--     Try answering the following questions on paper and
--     checking your answers in Rocq:
-- 다음 질문의 답을 종이에 적어 보고 Rocq에서 확인하라.
--     - What is the type of [combine] (i.e., what does [Check
--       @combine] print?)
-- - [combine]의 타입은 무엇인가? 즉 [Check @combine]은 무엇을 출력하는가?
--     - What does
-- - 다음 명령을 실행하면
--
--         Compute (combine [1;2] [false;false;true;true]).
--
--       print?
-- 무엇이 출력되는가?
--
--     [] *)
--
-- (** **** Exercise: 2 stars, standard, especially useful (split)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (split)
--
--     The function [split] is the right inverse of [combine]: it takes a
--     list of pairs and returns a pair of lists.  In many functional
--     languages, it is called [unzip].
-- [split]은 [combine]의 오른쪽 역함수다. 쌍의 리스트를 받아 리스트의 쌍을 반환한다. 많은 함수형
-- 언어에서는 [unzip]이라고 부른다.
--
--     Fill in the definition of [split] below.  Make sure it passes the
--     given unit test. *)
-- 아래 [split]의 정의를 완성하고 주어진 단위 테스트를 통과하는지 확인하라.
--

def split {α β : Type} (l : List (α × β)) : List α × List β := sorry

example : split [(1, false), (2, false)] = ([1, 2], [false, false]) := by sorry

-- Fixpoint split {X Y : Type} (l : list (X*Y)) : (list X) * (list Y)
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_split:
--   split [(1,false);(2,false)] = ([1;2],[false;false]).
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)
-- (** ** Polymorphic Options *)
-- ** 다형 옵션
--
-- (** Our last polymorphic type for now is _polymorphic options_,
--     which generalize [natoption] from the previous chapter.  (We put
--     the definition inside a module because the standard library
--     already defines [option] and it's this one that we want to use
--     below.) *)
-- 이번에 살펴볼 마지막 다형 타입은 지난 장의 [natoption]을 일반화한 _다형 옵션_이다. 표준
-- 라이브러리에 이미 [option]이 있고 아래에서는 표준 라이브러리의 정의를 쓸 것이므로 여기서 만드는
-- 정의는 모듈 안에 둔다.
--
-- Module OptionPlayground.
--
inductive MyOption (α : Type) where
  | some (value : α)
  | none

#check @MyOption.some

-- Inductive option (X:Type) : Type :=
--   | Some (x : X)
--   | None.
--
-- Arguments Some {X}.
-- Arguments None {X}.
--
-- End OptionPlayground.
--
-- (** We can now rewrite the [nth_error] function so that it works
--     with any type of lists. *)
-- 이제 [nth_error]가 어떤 원소 타입의 리스트에도 동작하도록 다시 쓸 수 있다.
--

/-! ## 다형 option -/

def nthError {α : Type} : List α → Nat → Option α
  | [], _ => none
  | a :: _, 0 => some a
  | _ :: l', n + 1 => nthError l' n

-- Fixpoint nth_error {X : Type} (l : list X) (n : nat)
--                    : option X :=
--   match l with
--   | nil => None
--   | a :: l' => match n with
--                | O => Some a
--                | S n' => nth_error l' n'
--                end
--   end.
--
example : nthError [4,5,6,7] 0 = some 4 := rfl

-- Example test_nth_error1 : nth_error [4;5;6;7] 0 = Some 4.
-- Proof. reflexivity. Qed.
example : nthError [[1],[2]] 1 = some [2] := rfl

-- Example test_nth_error2 : nth_error [[1];[2]] 1 = Some [2].
-- Proof. reflexivity. Qed.
example : nthError [true] 2 = none := rfl

-- Example test_nth_error3 : nth_error [true] 2 = None.
-- Proof. reflexivity. Qed.
--
-- (** **** Exercise: 1 star, standard, optional (hd_error_poly)
-- **** 연습문제: 별 1개, 표준, 선택 (hd_error_poly)
--
--     Complete the definition of a polymorphic version of the
--     [hd_error] function from the last chapter. Be sure that it
--     passes the unit tests below. *)
-- 지난 장에서 작성한 [hd_error] 함수의 다형 버전을 완성하라. 아래 단위 테스트를 통과해야 한다.
--

/-! ### Exercise: 1 star, standard, optional (hd_error_poly) -/
-- ### 연습문제: 별 1개, 표준, 선택 (hd_error_poly)

def hdError {α : Type} (l : List α) : Option α := sorry

example : hdError [1, 2] = some 1 := by sorry
example : hdError [[1], [2]] = some [1] := by sorry

-- Definition hd_error {X : Type} (l : list X) : option X
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- (** Once again, to force the implicit arguments to be explicit,
--     we can use [@] before the name of the function. *)
-- 앞에서처럼 암시적 인수를 명시적으로 넘기려면 함수 이름 앞에 [@]를 붙이면 된다.
--
#check @hdError

-- Check @hd_error : forall X : Type, list X -> option X.
--
-- Example test_hd_error1 : hd_error [1;2] = Some 1.
--  (* FILL IN HERE *) Admitted.
-- Example test_hd_error2 : hd_error  [[1];[2]]  = Some [1].
--  (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Functions as Data *)
-- * 데이터로서의 함수
--
-- (** Like most modern programming languages -- especially other
--     "functional" languages, including OCaml, Haskell, Racket, Scala,
--     Clojure, etc. -- Rocq treats functions as first-class citizens,
--     allowing them to be passed as arguments to other functions,
--     returned as results, stored in data structures, etc. *)
-- Rocq는 대부분의 현대 프로그래밍 언어, 특히 OCaml, Haskell, Racket, Scala, Clojure 같은 함수형
-- 언어처럼 함수를 일급 값으로 다룬다. 함수를 다른 함수에 인수로 넘기거나 결과로 반환할 수 있고
-- 자료구조에 저장할 수도 있다.
--
-- (* ================================================================= *)
-- (** ** Higher-Order Functions *)
-- ** 고차 함수
--
-- (** Functions that manipulate other functions are often called
--     _higher-order_ functions.  Here's a simple one: *)
-- 다른 함수를 다루는 함수를 보통 _고차 함수_라고 한다. 간단한 예를 보자.
--

/-! ## 고차 함수 -/

def doit3times {α : Type} (f : α → α) (x : α) : α := f (f (f x))

example : doit3times (fun n : Nat => n - 2) 9 = 3 := rfl
example : doit3times Bool.not true = false := rfl

-- Definition doit3times {X : Type} (f : X -> X) (n : X) : X :=
--   f (f (f n)).
--
-- (** The argument [f] here is itself a function (from [X] to
--     [X]); the body of [doit3times] applies [f] three times to some
--     value [n]. *)
-- 여기서 인수 [f]는 [X]에서 [X]로 가는 함수다. [doit3times]의 본문은 어떤 값 [n]에 [f]를 세 번
-- 적용한다.
--
#check @doit3times

-- Check @doit3times : forall X : Type, (X -> X) -> X -> X.
--
-- Example test_doit3times: doit3times minustwo 9 = 3.
-- Proof. reflexivity. Qed.
--
-- Example test_doit3times': doit3times negb true = false.
-- Proof. reflexivity. Qed.
--
-- (* ================================================================= *)
-- (** ** Filter *)
-- ** 조건에 맞는 원소 걸러내기
--
-- (** Here is a more useful higher-order function, taking a list
--     of [X]s and a _predicate_ on [X] (a function from [X] to [bool])
--     and "filtering" the list to yield a new list containing just
--     those elements for which the predicate returns [true]. *)
-- 좀 더 쓸모 있는 고차 함수를 보자. [X]의 리스트와 [X]에 대한 _술어_([X]에서 [bool]로 가는 함수)를
-- 받아, 술어가 [true]를 반환하는 원소만 골라 새 리스트로 반환한다.
--

def filter {α : Type} (test : α → Bool) : List α → List α
  | [] => []
  | h :: t => if test h then h :: filter test t else filter test t

-- Fixpoint filter {X : Type} (test : X->bool) (l : list X) : list X :=
--   match l with
--   | [] => []
--   | h :: t =>
--     if test h then h :: (filter test t)
--     else filter test t
--   end.
--
-- (** For example, if we apply [filter] to the predicate [even]
--     and a list of numbers [l], it returns a list containing just the
--     even members of [l]. *)
-- 예를 들어 술어 [even]과 수의 리스트 [l]에 [filter]를 적용하면 [l]에서 짝수만 골라 낸 리스트를
-- 얻는다.
--
example : filter even [1,2,3,4] = [2,4] := rfl

-- Example test_filter1: filter even [1;2;3;4] = [2;4].
-- Proof. reflexivity. Qed.
--

def lengthIs1 {α : Type} (l : List α) : Bool := eqb (length l) 1

-- Definition length_is_1 {X : Type} (l : list X) : bool :=
--   (length l) =? 1.
--
example : filter lengthIs1 [[1,2],[3],[4],[5,6,7],[],[8]] = [[3],[4],[8]] := rfl

-- Example test_filter2:
--     filter length_is_1
--            [ [1; 2]; [3]; [4]; [5;6;7]; []; [8] ]
--   = [ [3]; [4]; [8] ].
-- Proof. reflexivity. Qed.
--
-- (** We can use [filter] to give a concise version of the
--     [countoddmembers] function from the [Lists] chapter. *)
-- [filter]를 쓰면 [Lists] 장의 [countoddmembers] 함수를 간결하게 정의할 수 있다.
--

def countoddmembers' (l : List Nat) : Nat := length (filter odd l)

example : countoddmembers' [1, 0, 3, 1, 4, 5] = 4 := rfl
example : countoddmembers' [0, 2, 4] = 0 := rfl
example : countoddmembers' [] = 0 := rfl

-- Definition countoddmembers' (l : list nat) : nat :=
--   length (filter odd l).
--
-- Example test_countoddmembers'1:   countoddmembers' [1;0;3;1;4;5] = 4.
-- Proof. reflexivity. Qed.
-- Example test_countoddmembers'2:   countoddmembers' [0;2;4] = 0.
-- Proof. reflexivity. Qed.
-- Example test_countoddmembers'3:   countoddmembers' nil = 0.
-- Proof. reflexivity. Qed.
--
-- (* ================================================================= *)
-- (** ** Anonymous Functions *)
-- ** 익명 함수
--
-- (** It is arguably a little sad, in the example just above, to
--     be forced to define the function [length_is_1] and give it a name
--     just to be able to pass it as an argument to [filter], since we
--     will probably never use it again.  Indeed, when using higher-order
--     functions, we _often_ want to pass as arguments "one-off"
--     functions that we will never use again; having to give each of
--     these functions a name would be tedious.
-- 위 예에서는 [filter]에 한 번 넘기려고 굳이 [length_is_1] 함수를 정의하고 이름까지 지어야 했다.
-- 다시 쓸 일도 거의 없는데 말이다. 고차 함수를 사용하다 보면 이렇게 한 번만 쓸 함수를 인수로
-- 넘기는 경우가 _자주_ 있다. 매번 이름을 붙이려면 번거롭다.
--
--     Fortunately, there is a better way.  We can construct a function
--     "on the fly" without declaring it at the top level or giving it a
--     name. *)
-- 다행히 더 좋은 방법이 있다. 최상위에 선언하거나 이름을 붙이지 않고 필요한 자리에서 바로 함수를
-- 만들 수 있다.
--
example : doit3times (fun n : Nat => n * n) 2 = 256 := rfl

-- Example test_anon_fun':
--   doit3times (fun n => n * n) 2 = 256.
-- Proof. reflexivity. Qed.
--
-- (** The expression [(fun n => n * n)] can be read as "the function
--     that, given a number [n], yields [n * n]." *)
-- [(fun n => n * n)]은 “수 [n]을 받아 [n * n]을 돌려주는 함수”라고 읽는다.
--
-- (** Here is the [filter] example, rewritten to use an anonymous
--     function. *)
-- 익명 함수를 사용해 [filter] 예제를 다시 써 보자.
--
example : filter (fun l => eqb (length l) 1) [[1,2],[3],[4],[5,6,7],[],[8]] = [[3],[4],[8]] := rfl

-- Example test_filter2':
--     filter (fun l => (length l) =? 1)
--            [ [1; 2]; [3]; [4]; [5;6;7]; []; [8] ]
--   = [ [3]; [4]; [8] ].
-- Proof. reflexivity. Qed.
--
-- (** **** Exercise: 2 stars, standard (filter_even_gt7)
-- **** 연습문제: 별 2개, 표준 (filter_even_gt7)
--
--     Use [filter] (instead of [Fixpoint]) to write a Rocq function
--     [filter_even_gt7] that takes a list of natural numbers as input
--     and returns a list of just those that are even and greater than
--     7. *)
-- [Fixpoint] 대신 [filter]를 써서 Rocq 함수 [filter_even_gt7]을 작성하라. 자연수 리스트를 입력받아
-- 짝수이면서 7보다 큰 수만 담은 리스트를 반환해야 한다.
--

/-! ### Exercise: 2 stars, standard (filter_even_gt7) -/
-- ### 연습문제: 별 2개, 표준 (filter_even_gt7)

def filterEvenGt7 (l : List Nat) : List Nat := sorry

example : filterEvenGt7 [1, 2, 6, 9, 10, 3, 12, 8] = [10, 12, 8] := by sorry
example : filterEvenGt7 [5, 2, 6, 19, 129] = [] := by sorry

-- Definition filter_even_gt7 (l : list nat) : list nat
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_filter_even_gt7_1 :
--   filter_even_gt7 [1;2;6;9;10;3;12;8] = [10;12;8].
--  (* FILL IN HERE *) Admitted.
--
-- Example test_filter_even_gt7_2 :
--   filter_even_gt7 [5;2;6;19;129] = [].
--  (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard (partition)
-- **** 연습문제: 별 3개, 표준 (partition)
--
--     Use [filter] to write a Rocq function [partition] that,
--    given a set [X], a predicate of type [X -> bool] and a [list X],
--    should return a pair of lists.  The first member of the pair is
--    the sublist of the original list containing the elements
--    that satisfy the test, and the second is the sublist containing
--    those that fail the test.  The order of elements in the two
--    sublists should be the same as their order in the original list. *)
-- [filter]로 Rocq 함수 [partition]을 작성하라. 집합 [X], 타입이 [X -> bool]인 술어, [list X]를
-- 받아 두 리스트의 쌍을 반환해야 한다. 첫 리스트에는 검사를 통과한 원소를, 둘째 리스트에는
-- 통과하지 못한 원소를 담는다. 두 리스트 모두 원소가 원래 리스트에 나타난 순서를 유지해야 한다.
--

/-! ### Exercise: 3 stars, standard (partition) -/
-- ### 연습문제: 별 3개, 표준 (partition)

def partition {α : Type} (test : α → Bool) (l : List α) : List α × List α := sorry

example : partition odd [1, 2, 3, 4, 5] = ([1, 3, 5], [2, 4]) := by sorry
example : partition (fun _ => false) [5, 9, 0] = ([], [5, 9, 0]) := by sorry

-- Definition partition {X : Type}
--                      (test : X -> bool)
--                      (l : list X)
--                    : list X * list X
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_partition1: partition odd [1;2;3;4;5] = ([1;3;5], [2;4]).
-- (* FILL IN HERE *) Admitted.
-- Example test_partition2: partition (fun x => false) [5;9;0] = ([], [5;9;0]).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)
-- (** ** Map *)
-- ** 리스트의 각 원소에 함수 적용하기
--
-- (** Another handy higher-order function is called [map]. *)
-- 자주 쓰이는 또 다른 고차 함수로 [map]이 있다.
--

def map {α β : Type} (f : α → β) : List α → List β
  | [] => []
  | h :: t => f h :: map f t

-- Fixpoint map {X Y : Type} (f : X->Y) (l : list X) : list Y :=
--   match l with
--   | []     => []
--   | h :: t => (f h) :: (map f t)
--   end.
--
-- (** It takes a function [f] and a list [ l = [n1, n2, n3, ...] ]
--     and returns the list [ [f n1, f n2, f n3,...] ], where [f] has
--     been applied to each element of [l] in turn.  For example: *)
-- 함수 [f]와 리스트 [ l = [n1, n2, n3, ...] ]를 받아 [l]의 각 원소에 차례로 [f]를 적용한 리스트
-- [ [f n1, f n2, f n3,...] ]를 반환한다. 예를 들어 다음과 같다.
--
example : map (fun x => 3 + x) [2,0,2] = [5,3,5] := rfl

-- Example test_map1: map (fun x => plus 3 x) [2;0;2] = [5;3;5].
-- Proof. reflexivity. Qed.
--
-- (** The element types of the input and output lists need not be
--     the same, since [map] takes _two_ type arguments, [X] and [Y]; it
--     can thus be applied to a list of numbers and a function from
--     numbers to booleans to yield a list of booleans: *)
-- [map]은 타입 인수 [X]와 [Y] _두 개_를 받으므로 입력 리스트와 출력 리스트의 원소 타입이 달라도
-- 된다. 수의 리스트와 수를 불 값으로 바꾸는 함수를 넘기면 불 값의 리스트를 얻는다.
--
example : map odd [2,1,2,5] = [false,true,false,true] := rfl

-- Example test_map2:
--   map odd [2;1;2;5] = [false;true;false;true].
-- Proof. reflexivity. Qed.
--
-- (** It can even be applied to a list of numbers and
--     a function from numbers to _lists_ of booleans to
--     yield a _list of lists_ of booleans: *)
-- 수의 리스트와 수를 불 값의 _리스트_로 바꾸는 함수를 넘기면 불 값 리스트들의 _리스트_까지 만들 수
-- 있다.
--
example : map (fun n => [even n,odd n]) [2,1,2,5] =
    [[true,false],[false,true],[true,false],[false,true]] := rfl

-- Example test_map3:
--     map (fun n => [even n;odd n]) [2;1;2;5]
--   = [[true;false];[false;true];[true;false];[false;true]].
-- Proof. reflexivity. Qed.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Exercises *)
-- *** 연습문제
--
-- (** **** Exercise: 3 stars, standard (map_rev)
-- **** 연습문제: 별 3개, 표준 (map_rev)
--
--     Show that [map] and [rev] commute.  (Hint: You may need to define an
--     auxiliary lemma.) *)
-- [map]과 [rev]의 적용 순서를 바꿔도 결과가 같음을 보여라. 힌트. 보조정리를 따로 정의해야 할 수도
-- 있다.
--

/-! ### Exercise: 3 stars, standard (map_rev) -/
-- ### 연습문제: 별 3개, 표준 (map_rev)

theorem map_rev {α β : Type} (f : α → β) (l : List α) : map f (rev l) = rev (map f l) := by
  sorry

-- Theorem map_rev : forall (X Y : Type) (f : X -> Y) (l : list X),
--   map f (rev l) = rev (map f l).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, especially useful (flat_map)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (flat_map)
--
--     The function [map] maps a [list X] to a [list Y] using a function
--     of type [X -> Y].  We can define a similar function, [flat_map],
--     which maps a [list X] to a [list Y] using a function [f] of type
--     [X -> list Y].  Your definition should work by 'flattening' the
--     results of [f], like so:
-- [map]은 [X -> Y] 타입의 함수로 [list X]를 [list Y]로 바꾼다. 이와 비슷하게 [X -> list Y] 타입의
-- 함수 [f]로 [list X]를 [list Y]로 바꾸는 [flat_map]을 정의할 수 있다. 다음처럼 [f]가 반환한
-- 리스트들을 하나로 이어 붙이도록 정의하라.
--
--         flat_map (fun n => [n;n+1;n+2]) [1;5;10]
--       = [1; 2; 3; 5; 6; 7; 10; 11; 12].
-- *)
--

/-! ### Exercise: 2 stars, standard, especially useful (flat_map) -/
-- ### 연습문제: 별 2개, 표준, 특히 유용 (flat_map)

def flatMap {α β : Type} (f : α → List β) (l : List α) : List β := sorry

example : flatMap (fun n => [n, n, n]) [1, 5, 4] = [1, 1, 1, 5, 5, 5, 4, 4, 4] := by sorry

-- Fixpoint flat_map {X Y: Type} (f: X -> list Y) (l: list X)
--                    : list Y
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_flat_map1:
--   flat_map (fun n => [n;n;n]) [1;5;4]
--   = [1; 1; 1; 5; 5; 5; 4; 4; 4].
--  (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** Lists are not the only inductive type for which [map] makes sense.
--     Here is a [map] for the [option] type: *)
-- [map]을 정의할 수 있는 귀납적 타입은 리스트만이 아니다. [option] 타입의 [map]은 다음과 같다.
--

def optionMap {α β : Type} (f : α → β) : Option α → Option β
  | some x => some (f x)
  | none => none

-- Definition option_map {X Y : Type} (f : X -> Y) (xo : option X)
--                       : option Y :=
--   match xo with
--   | None => None
--   | Some x => Some (f x)
--   end.
--
/- Lean 실습. #check @filter와 #check @map으로 숨은 인수의 위치를 확인하고,
아래 두 식을 같은 의미의 @ 없는 식으로 바꿔 본다. -/
#check @filter Nat even
#check @map Nat Bool odd

-- (** **** Exercise: 2 stars, standard, optional (implicit_args)
-- **** 연습문제: 별 2개, 표준, 선택 (implicit_args)
--
--     The definitions and uses of [filter] and [map] use implicit
--     arguments in many places.  Replace the curly braces around the
--     implicit arguments with parentheses, and then fill in explicit
--     type parameters where necessary and use Rocq to check that you've
--     done so correctly.  (This exercise is not to be turned in; it is
--     probably easiest to do it on a _copy_ of this file that you can
--     throw away afterwards.)
-- [filter]와 [map]은 정의하거나 호출하는 곳마다 암시적 인수를 많이 쓴다. 암시적 인수를 감싼
-- 중괄호를 소괄호로 바꾸고 필요한 자리에 타입 매개변수를 명시한 다음 Rocq로 올바르게 썼는지
-- 확인하라. 제출할 필요는 없다. 이 파일의 _사본_에서 연습하고 나중에 사본을 버리는 방법이 편하다.
-- *)
-- (** [] *)
--
-- (* ================================================================= *)
-- (** ** Fold *)
-- ** 리스트 접기
--
-- (** An even more powerful higher-order function is called
--     [fold].  This function is the inspiration for the "[reduce]"
--     operation that lies at the heart of Google's map/reduce
--     distributed programming framework. *)
-- 한층 더 강력한 고차 함수로 [fold]가 있다. 구글의 분산 프로그래밍 프레임워크 map/reduce에서 핵심
-- 역할을 하는 [reduce] 연산도 이 함수에서 아이디어를 얻었다.
--

def fold {α β : Type} (f : α → β → β) : List α → β → β
  | [], b => b
  | h :: t, b => f h (fold f t b)

-- Fixpoint fold {X Y: Type} (f : X -> Y -> Y) (l : list X) (b : Y)
--                          : Y :=
--   match l with
--   | nil => b
--   | h :: t => f h (fold f t b)
--   end.
--
-- (** Intuitively, the behavior of the [fold] operation is to
--     insert a given binary operator [f] between every pair of elements
--     in a given list.  For example, [ fold plus [1;2;3;4] ] intuitively
--     means [1+2+3+4].  To make this precise, we also need a "starting
--     element" that serves as the initial second input to [f].  So, for
--     example,
-- [fold]의 동작은 직관적으로 보면 리스트의 원소들 사이사이에 주어진 이항 연산자 [f]를 넣는 것이다.
-- 예를 들어 [ fold plus [1;2;3;4] ]는 대략 [1+2+3+4]를 뜻한다. 엄밀하게 정의하려면 [f]의 최초 두
-- 번째 인수가 될 “시작 원소”도 필요하다. 예를 들어 다음과 같다.
--
--        fold plus [1;2;3;4] 0
--
--     yields
-- 의 결과는 다음과 같다.
--
--        1 + (2 + (3 + (4 + 0))).
-- *)
--
example : fold (· && ·) [true,true,false,true] true = false := rfl

-- Example fold_example1 :
--   fold andb [true;true;false;true] true = false.
-- Proof. reflexivity. Qed.
--
example : fold Nat.mul [1,2,3,4] 1 = 24 := rfl

-- Example fold_example2 :
--   fold mult [1;2;3;4] 1 = 24.
-- Proof. reflexivity. Qed.
--
example : fold app [[1],[],[2,3],[4]] [] = [1,2,3,4] := rfl

-- Example fold_example3 :
--   fold app  [[1];[];[2;3];[4]] [] = [1;2;3;4].
-- Proof. reflexivity. Qed.
--
example : fold (fun l n => length l + n) [[1],[],[2,3,2],[4]] 0 = 5 := rfl

-- Example foldexample4 :
--   fold (fun l n => length l + n) [[1];[];[2;3;2];[4]] 0 = 5.
-- Proof. reflexivity. Qed.
--
-- (** **** Exercise: 1 star, standard, optional (fold_types_different)
-- **** 연습문제: 별 1개, 표준, 선택 (fold_types_different)
--
--     Observe that the type of [fold] is parameterized by _two_ type
--     variables, [X] and [Y], and the parameter [f] is a binary operator
--     that takes an [X] and a [Y] and returns a [Y].  Example
--     [foldexample4] above shows one instance where it is useful for [X]
--     and [Y] to be different. Can you think of any others? *)
-- [fold]의 타입에는 타입 변수 [X]와 [Y] _둘_이 있다. 매개변수 [f]는 [X] 하나와 [Y] 하나를 받아 [Y]를
-- 반환하는 이항 연산자다. 위의 [foldexample4]에서는 [X]와 [Y]를 다르게 두는 것이 유용했다. 다른
-- 예도 떠올릴 수 있는가?
--
-- (* FILL IN HERE
--
--     [] *)
--
-- (* ================================================================= *)
-- (** ** Functions That Construct Functions *)
-- ** 함수를 만드는 함수
--
-- (** Most of the higher-order functions we have talked about so
--     far take functions as arguments.  Let's look at some examples that
--     involve _returning_ functions as the results of other functions.
--     To begin, here is a function that takes a value [x] (drawn from
--     some type [X]) and returns a function from [nat] to [X] that
--     yields [x] whenever it is called, ignoring its [nat] argument. *)
-- 지금까지 본 고차 함수는 대부분 함수를 인수로 받았다. 이번에는 함수를 결과로 _반환하는_ 예를
-- 살펴보자. 다음 함수는 타입 [X]의 값 [x]를 받아 [nat]에서 [X]로 가는 함수를 반환한다. 반환된
-- 함수는 호출될 때마다 [nat] 인수를 무시하고 [x]를 돌려준다.
--

/-! ### Exercise: 1 star, advanced (fold_types_different)

### 연습문제: 별 1개, 심화 (fold_types_different)
`α`와 `β`가 서로 다른 타입일 때 `fold`가 유용한 예를 생각해 본다. -/

def constfun {α : Type} (x : α) : Nat → α := fun _ => x

-- Definition constfun {X : Type} (x : X) : nat -> X :=
--   fun (k:nat) => x.
--

/-! ### Exercise: 2 stars, standard (fold_length) -/
-- ### 연습문제: 별 2개, 표준 (fold_length)

def ftrue := constfun true

example : ftrue 0 = true := rfl
example : constfun 5 99 = 5 := rfl

-- Definition ftrue := constfun true.
--
-- Example constfun_example1 : ftrue 0 = true.
-- Proof. reflexivity. Qed.
--
-- Example constfun_example2 : (constfun 5) 99 = 5.
-- Proof. reflexivity. Qed.
--
-- (** In fact, the multiple-argument functions we have already
--     seen are also examples of passing functions as data.  To see why,
--     recall the type of [plus]. *)
-- 사실 앞서 본 인수가 여러 개인 함수도 함수를 데이터처럼 주고받는 예다. 이유를 알아보려면 [plus]의
-- 타입을 떠올려 보자.
--
#check Nat.add

-- Check plus : nat -> nat -> nat.
--

def plus3 : Nat → Nat := Nat.add 3

example : plus3 4 = 7 := rfl
example : doit3times plus3 0 = 9 := rfl

-- Definition plus3 := plus 3.
#check plus3

-- Check plus3 : nat -> nat.
--
-- Example test_plus3 :    plus3 4 = 7.
-- Proof. reflexivity. Qed.
-- Example test_plus3' :   doit3times plus3 0 = 9.
-- Proof. reflexivity. Qed.
example : doit3times (Nat.add 3) 0 = 9 := rfl

-- Example test_plus3'' :  doit3times (plus 3) 0 = 9.
-- Proof. reflexivity. Qed.
--
-- (** Similarly, we can write: *)
-- 마찬가지로 다음처럼 쓸 수 있다.

def foldPlus : List Nat → Nat → Nat := fold Nat.add

-- Definition fold_plus :=
--   fold plus.
--
#check foldPlus

-- Check fold_plus : list nat -> nat -> nat.
--
-- (** What's happening here is called *partial application*. In
--     Rocq, the type constructor [->] is right-associative, meaning a
--     function type like [A -> B -> C] is parsed like [A -> (B -> C)],
--     or "a function from A to a function from B to C."
-- 이를 *부분 적용*이라 한다. Rocq에서 타입 생성자 [->]는 오른쪽으로 결합한다. 따라서 [A -> B -> C]는
-- [A -> (B -> C)], 즉 “A를 받아 B에서 C로 가는 함수를 돌려주는 함수”로 해석된다.
--
--     We can think of [fold] not as a three-argument function, but as a
--     one-argument function that:
-- [fold]를 다음처럼 인수 하나를 받는 함수로 볼 수 있다.
--
--     1. Takes an argument [f] of type [X -> Y -> Y]
-- 1. [X -> Y -> Y] 타입의 인수 [f]를 받는다.
--     2. Returns a function of type [list X -> Y -> Y] that "remembers"
--        [f]
-- 2. [f]를 기억하는 [list X -> Y -> Y] 타입의 함수를 반환한다.
--
--     When we write [fold plus], we're giving [fold] its first argument,
--     [plus], and getting back a specialized function that can sum up
--     the elements of any list of numbers. This new function still expects
--     two more arguments: a list and a starting value. *)
-- [fold plus]라고 쓰면 [fold]에 첫 인수 [plus]만 넘겨 임의의 수 리스트의 원소를 더할 수 있는 전용
-- 함수를 얻는다. 이 새 함수는 리스트와 시작값 두 인수를 더 기다린다.
--
-- (* ################################################################# *)
-- (** * Additional Exercises *)
-- * 추가 연습문제
--
-- Module Exercises.
--
-- (** **** Exercise: 2 stars, standard (fold_length)
-- **** 연습문제: 별 2개, 표준 (fold_length)
--
--     Many common functions on lists can be implemented in terms of
--     [fold].  For example, here is an alternative definition of [length]: *)
-- 리스트에서 흔히 쓰는 함수는 상당수가 [fold]로 구현된다. 예를 들어 [length]를 다음처럼 정의할 수
-- 있다.
--

def foldLength {α : Type} (l : List α) : Nat := fold (fun _ n => n + 1) l 0

-- Definition fold_length {X : Type} (l : list X) : nat :=
--   fold (fun _ n => S n) l 0.
--
example : foldLength [4,7,0] = 3 := rfl

-- Example test_fold_length1 : fold_length [4;7;0] = 3.
-- Proof. reflexivity. Qed.
--
-- (** Prove the correctness of [fold_length].
-- [fold_length]가 올바름을 증명하라.
--
--     Hint: You may end up in a situation where you feel like [simpl] should
--     be able to simplify [fold_length], but does not do anything. In such
--     cases, you can use the [unfold] tactic to inline the definition of a
--     function prior to simplification, e.g., [unfold fold_length. simpl.].
--     This tactic will be discussed further in the following chapter. *)
-- 힌트. [simpl]이 [fold_length]를 단순화할 것 같은데 아무 변화가 없을 수 있다. 그때는 [unfold]
-- 전술로 함수 이름을 그 정의로 펼친 뒤 단순화하라. 예를 들어 [unfold fold_length. simpl.]이라고
-- 쓴다. 다음 장에서 이 전술을 더 자세히 다룬다.
--

theorem fold_length_correct {α : Type} (l : List α) : foldLength l = length l := by
  sorry

-- Theorem fold_length_correct : forall X (l : list X),
--   fold_length l = length l.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard (fold_map)
-- **** 연습문제: 별 3개, 표준 (fold_map)
--
--     We can also define [map] in terms of [fold].  Finish [fold_map]
--     below. *)
-- [map]도 [fold]로 정의할 수 있다. 아래의 [fold_map]을 완성하라.
--

/-! ### Exercise: 3 stars, standard (fold_map) -/
-- ### 연습문제: 별 3개, 표준 (fold_map)

def foldMap {α β : Type} (f : α → β) (l : List α) : List β := sorry

theorem fold_map_correct {α β : Type} (f : α → β) (l : List α) : foldMap f l = map f l := by
  sorry

-- Definition fold_map {X Y: Type} (f: X -> Y) (l: list X) : list Y
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- (** Write down a theorem [fold_map_correct] stating that [fold_map] is
--     correct, and prove it in Rocq.  (Hint: again, remember that
--     [unfold]ing before [simpl]ifying may help.) *)
-- [fold_map]이 올바르다는 정리 [fold_map_correct]를 직접 쓰고 Rocq에서 증명하라. 힌트. 이번에도
-- [simpl]로 단순화하기 전에 [unfold]로 정의를 펼치면 도움이 될 수 있다.
--
-- (* FILL IN HERE *)
--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_fold_map : option (nat*string) := None.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, advanced (currying)
-- **** 연습문제: 별 2개, 심화 (currying)
--
--     The type [X -> Y -> Z] can be read as describing functions that
--     take two arguments, one of type [X] and another of type [Y], and
--     return an output of type [Z]. Recall from our discussion
--     of partial application that this type is written [X -> (Y -> Z)]
--     when fully parenthesized.  That is, if we have [f : X -> Y -> Z],
--     and we give [f] an input of type [X], it will give us as output
--     a function of type [Y -> Z].  If we then give that function an
--     input of type [Y], it will return an output of type [Z]. That
--     is, every function in Rocq takes only one input, but some
--     functions return a function as output. This is precisely
--     what enables partial application, as we saw above with [plus3].
-- [X -> Y -> Z]는 [X] 타입의 인수와 [Y] 타입의 인수를 받아 [Z] 타입의 결과를 반환하는 함수의
-- 타입으로 읽을 수 있다. 부분 적용을 다룰 때 보았듯 괄호를 전부 쓰면 [X -> (Y -> Z)]다.
-- [f : X -> Y -> Z]에 [X] 타입의 값을 주면 [Y -> Z] 타입의 함수가 나오고, 그 함수에 [Y] 타입의
-- 값을 주면 [Z] 타입의 결과를 얻는다. 이처럼 Rocq의 모든 함수는 입력을 하나만 받으며 그중 일부가
-- 함수를 출력으로 반환한다. 앞의 [plus3]처럼 부분 적용이 가능한 이유다.
--
--     By contrast, functions of type [X * Y -> Z] -- which when fully
--     parenthesized is written [(X * Y) -> Z] -- require their single
--     input to be a pair.  Both arguments must be given at once; there
--     is no possibility of partial application.
-- [X * Y -> Z]는 괄호를 모두 넣으면 [(X * Y) -> Z]다. 이 타입의 함수는 입력 하나가 쌍이어야 한다.
-- 두 값을 한꺼번에 넘겨야 하므로 이 두 값 가운데 하나만 부분 적용할 수 없다.
--
--     It is possible to convert a function between these two types.
--     Converting from [X * Y -> Z] to [X -> Y -> Z] is called
--     _currying_, in honor of the logician Haskell Curry.  Converting
--     from [X -> Y -> Z] to [X * Y -> Z] is called _uncurrying_.  *)
-- 함수를 이 두 타입 사이에서 변환할 수 있다. [X * Y -> Z]를 [X -> Y -> Z]로 바꾸는 것을 논리학자
-- 해스켈 커리(Haskell Curry)의 이름을 따서 _커링_이라 하고, [X -> Y -> Z]를 [X * Y -> Z]로 바꾸는
-- 것을 _언커링_이라 한다.
--
-- (** We can define currying as follows: *)
-- 커링은 다음과 같이 정의할 수 있다.
--

/-! ### Exercise: 2 stars, advanced (currying) -/
-- ### 연습문제: 별 2개, 심화 (currying)

def prodCurry {α β γ : Type} (f : α × β → γ) (x : α) (y : β) : γ := f (x, y)

-- Definition prod_curry {X Y Z : Type}
--   (f : X * Y -> Z) (x : X) (y : Y) : Z := f (x, y).
--
-- (** As an exercise, define its inverse, [prod_uncurry].  Then prove
--     the theorems below to show that the two are really inverses. *)
-- 연습으로 그 역함수 [prod_uncurry]를 정의하라. 이어서 아래 정리들을 증명해 두 함수가 실제로
-- 서로의 역함수임을 보여라.
--

def prodUncurry {α β γ : Type} (f : α → β → γ) (p : α × β) : γ := sorry

-- Definition prod_uncurry {X Y Z : Type}
--   (f : X -> Y -> Z) (p : X * Y) : Z
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- (** As a (trivial) example of the usefulness of currying, we can use it
--     to shorten one of the examples that we saw above: *)
-- 커링을 사용하는 간단한 예로 앞의 예제 하나를 더 짧게 써 보자.
--
example : map (Nat.add 3) [2,0,2] = [5,3,5] := rfl

-- Example test_map1': map (plus 3) [2;0;2] = [5;3;5].
-- Proof. reflexivity. Qed.
--
-- (** Thought exercise: before running the following commands, can you
--     calculate the types of [prod_curry] and [prod_uncurry]? *)
-- 생각해 볼 문제다. 다음 명령을 실행하기 전에 [prod_curry]와 [prod_uncurry]의 타입을 직접 구할 수
-- 있는가?
--
#check @prodCurry
#check @prodUncurry

-- Check @prod_curry.
-- Check @prod_uncurry.
--

theorem uncurry_curry {α β γ : Type} (f : α → β → γ) (x : α) (y : β) :
    prodCurry (prodUncurry f) x y = f x y := by
  sorry

-- Theorem uncurry_curry : forall (X Y Z : Type)
--                         (f : X -> Y -> Z)
--                         x y,
--   prod_curry (prod_uncurry f) x y = f x y.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

theorem curry_uncurry {α β γ : Type} (f : α × β → γ) (p : α × β) :
    prodUncurry (prodCurry f) p = f p := by
  sorry

-- Theorem curry_uncurry : forall (X Y Z : Type)
--                         (f : (X * Y) -> Z) (p : X * Y),
--   prod_uncurry (prod_curry f) p = f p.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, advanced, optional (nth_error_informal)
-- **** 연습문제: 별 2개, 심화, 선택 (nth_error_informal)
--
--     Recall the definition of the [nth_error] function:
-- [nth_error] 함수의 정의를 떠올려 보자.
--
--    Fixpoint nth_error {X : Type} (l : list X) (n : nat) : option X :=
--      match l with
--      | [] => None
--      | a :: l' => if n =? O then Some a else nth_error l' (pred n)
--      end.
--
--    Write a careful informal proof of the following theorem:
-- 다음 정리의 비형식적 증명을 단계마다 빠짐없이 작성하라.
--
--    forall X l n, length l = n -> @nth_error X l n = None
--
--    Make sure to state the induction hypothesis _explicitly_.
-- 귀납 가설이 무엇인지 반드시 _명시하라_.
-- *)
-- (* FILL IN HERE *)
--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_informal_proof : option (nat*string) := None.
-- (** [] *)
--
-- (* ================================================================= *)
-- (** ** Church Numerals (Advanced) *)
-- ** 처치 수 (심화)
--
-- (** The following exercises explore an alternative way of defining
--     natural numbers using the _Church numerals_, which are named after
--     their inventor, the mathematician Alonzo Church.  We can represent
--     a natural number [n] as a function that takes a function [f] as a
--     parameter and returns [f] iterated [n] times. *)
-- 다음 연습문제에서는 수학자 알론조 처치(Alonzo Church)가 고안한 _처치 수_로 자연수를 정의하는 또
-- 다른 방법을 살펴본다. 자연수 [n]은 함수 [f]를 인수로 받아 [f]를 [n]번 반복하는 함수를 반환하는
-- 함수로 나타낼 수 있다.
--

/-! ### Exercise: 4 stars, advanced (church_numerals) -/
-- ### 연습문제: 별 4개, 심화 (church_numerals)

namespace Church

-- Module Church.

def CNat := (α : Type) → (α → α) → α → α

-- Definition cnat := forall X : Type, (X -> X) -> X -> X.
--
-- (** Let's see how to write some numbers with this notation. Iterating
--     a function once should be the same as just applying it.  Thus: *)
-- 이 표기로 몇 가지 수를 써 보자. 함수를 한 번 반복한다는 것은 그 함수를 한 번 적용한다는 뜻이다.
-- 따라서 다음과 같다.
--
-- Definition one : cnat :=
--   fun (X : Type) (f : X -> X) (x : X) => f x.
--
-- (** Similarly, [two] should apply [f] twice to its argument: *)
-- 마찬가지로 [two]는 인수에 [f]를 두 번 적용해야 한다.
--
-- Definition two : cnat :=
--   fun (X : Type) (f : X -> X) (x : X) => f (f x).
--
-- (** Defining [zero] is somewhat trickier: how can we "apply a function
--     zero times"?  The answer is actually simple: just return the
--     argument untouched. *)
-- [zero]는 조금 더 생각해야 한다. “함수를 0번 적용”하려면 어떻게 할까? 답은 간단하다. 인수를
-- 그대로 돌려주면 된다.
--

def zero : CNat := fun _ _ x => x
def one : CNat := fun _ f x => f x
def two : CNat := fun _ f x => f (f x)
-- Definition zero : cnat :=
--   fun (X : Type) (f : X -> X) (x : X) => x.
--
-- (** More generally, a number [n] can be written as [fun X f x => f (f
--     ... (f x) ...)], with [n] occurrences of [f].  Let's informally
--     notate that as [fun X f x => f^n x], with the convention that [f^0 x]
--     is just [x]. Note how the [doit3times] function we've defined
--     previously is actually just the Church representation of [3]. *)
-- 일반적으로 수 [n]은 [f]가 [n]번 나오는 [fun X f x => f (f ... (f x) ...)]로 쓸 수 있다. 이를
-- 편의상 [fun X f x => f^n x]라고 쓰고 [f^0 x]는 [x] 자체로 정하자. 앞서 정의한 [doit3times]가
-- 바로 [3]의 처치 표현이다.
--

def three : CNat := fun _ f x => f (f (f x))

-- Definition three : cnat := @doit3times.
--
-- (** So [n X f x] represents "do it [n] times", where [n] is a Church
--     numerals and "it" means applying [f] starting with [x].
-- 따라서 [n X f x]는 “[n]번 하라”는 뜻이다. 여기서 [n]은 처치 수이고 반복할 일은 [x]에서 시작해
-- [f]를 적용하는 것이다.
--
--     Another way to think about the Church representation is that
--     function [f] represents the successor operation on [X], and value
--     [x] represents the zero element of [X].  We could even rewrite
--     with those names to make it clearer: *)
-- 처치 표현을 다르게 볼 수도 있다. 함수 [f]가 [X]에서 다음 원소를 구하는 연산을 나타내고 [x]는 [X]의
-- 영 원소를 나타낸다고 보자. 역할이 더 잘 드러나도록 이름을 바꾸면 다음과 같다.
--
def zero' : CNat := fun _ _ z => z

-- Definition zero' : cnat :=
--   fun (X : Type) (succ : X -> X) (zero : X) => zero.
def one' : CNat := fun _ succ z => succ z

-- Definition one' : cnat :=
--   fun (X : Type) (succ : X -> X) (zero : X) => succ zero.
def two' : CNat := fun _ succ z => succ (succ z)

-- Definition two' : cnat :=
--   fun (X : Type) (succ : X -> X) (zero : X) => succ (succ zero).
--
-- (** If we passed in [S] as [succ] and [O] as [zero], we'd even get the Peano
--     naturals as a result: *)
-- [succ]에 [S]를, [zero]에 [O]를 넘기면 결과로 페아노 자연수를 얻는다.
--
example : zero Nat Nat.succ 0 = 0 := rfl

-- Example zero_church_peano : zero nat S O = 0.
-- Proof. reflexivity. Qed.
--
example : one Nat Nat.succ 0 = 1 := rfl

-- Example one_church_peano : one nat S O = 1.
-- Proof. reflexivity. Qed.
--
example : two Nat Nat.succ 0 = 2 := rfl

-- Example two_church_peano : two nat S O = 2.
-- Proof. reflexivity. Qed.
--
-- (** One very interesting implication of the Church numerals is that we
--     don't strictly need the natural numbers to be built-in to a
--     functional programming language, or even to be definable with an
--     inductive data type. It's possible to represent them purely (if
--     not efficiently) with functions.
-- 처치 수에서 알 수 있는 흥미로운 사실이 있다. 함수형 프로그래밍 언어에 자연수가 내장되어 있을
-- 필요도, 자연수를 귀납적 데이터 타입으로 정의할 수 있어야 할 필요도 없다. 효율은 별개지만
-- 함수만으로도 자연수를 표현할 수 있다.
--
--     Of course, it's not enough just to "represent" numerals; we need
--     to be able to do arithmetic with the representation. Show that we
--     can by completing the definitions of the following functions. Make
--     sure that the corresponding unit tests pass by proving them with
--     [reflexivity]. *)
-- 물론 수를 표현하는 데서 끝나면 부족하다. 그 표현으로 산술 연산도 할 수 있어야 한다. 다음
-- 함수들의 정의를 완성해 이를 보이고, 각 단위 테스트를 [reflexivity]로 증명해 통과하는지 확인하라.
--
-- (** **** Exercise: 2 stars, advanced (church_scc) *)
-- **** 연습문제: 별 2개, 심화 (church_scc)
--
-- (** Define a function that computes the successor of a Church numeral.
--     Given a Church numeral [n], its successor [scc n] should iterate
--     its function argument once more than [n]. That is, given [fun X f x
--     => f^n x] as input, [scc] should produce [fun X f x => f^(n+1) x] as
--     output. In other words, do it [n] times, then do it once more. *)
-- 처치 수의 다음 수를 구하는 함수를 정의하라. 처치 수 [n]이 주어지면 [scc n]은 인수로 받은 함수를
-- [n]보다 한 번 더 적용해야 한다. 즉 [scc]는 [fun X f x => f^n x]를 받아 [fun X f x => f^(n+1) x]를
-- 반환해야 한다. [n]번 한 뒤 한 번 더 하면 된다.
--

def scc (n : CNat) : CNat := sorry
-- Definition scc (n : cnat) : cnat
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example scc_1 : scc zero = one.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- Example scc_2 : scc one = two.
-- Proof. (* FILL IN HERE *) Admitted.
--
example : scc two = three := by sorry

-- Example scc_3 : scc two = three.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** **** Exercise: 3 stars, advanced (church_plus) *)
-- **** 연습문제: 별 3개, 심화 (church_plus)
--
-- (** Define a function that computes the addition of two Church
--     numerals.  Given [fun X f x => f^n x] and [fun X f x => f^m x] as
--     input, [plus] should produce [fun X f x => f^(n + m) x] as output.
--     In other words, do it [n] times, then do it [m] more times.
-- 두 처치 수의 합을 계산하는 함수를 정의하라. [plus]는 [fun X f x => f^n x]와 [fun X f x => f^m x]를
-- 받아 [fun X f x => f^(n + m) x]를 반환해야 한다. [n]번 한 뒤 [m]번 더 하면 된다.
--
--     Hint: the "zero" argument to a Church numeral need not be just
--     [x]. *)
-- 힌트. 처치 수에 주는 “영” 인수는 꼭 [x]일 필요가 없다.
--

def plus (n m : CNat) : CNat := sorry
-- Definition plus (n m : cnat) : cnat
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example plus_1 : plus zero one = one.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- Example plus_2 : plus two three = plus three two.
-- Proof. (* FILL IN HERE *) Admitted.
--
example : plus (plus two two) three = plus one (plus three three) := by sorry

-- Example plus_3 :
--   plus (plus two two) three = plus one (plus three three).
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** **** Exercise: 3 stars, advanced (church_mult) *)
-- **** 연습문제: 별 3개, 심화 (church_mult)
--
-- (** Define a function that computes the multiplication of two Church
--     numerals.
-- 두 처치 수의 곱을 계산하는 함수를 정의하라.
--
--     Hint: the "successor" argument to a Church numeral need not be
--     just [f].
-- 힌트. 처치 수에 주는 “다음 수” 인수는 꼭 [f]일 필요가 없다.
--
--     Warning: Rocq will not let you pass [cnat] itself as the type [X]
--     argument to a Church numeral; you will get a "Universe
--     inconsistency" error. That is Rocq's way of preventing a paradox in
--     which a type contains itself. So leave the type argument
--     unchanged. *)
-- 주의. 처치 수의 타입 인수 [X]에 [cnat] 자체를 넘기면 Rocq에서 “Universe inconsistency” 오류가
-- 난다. 타입이 자기 자신을 포함할 때 생기는 역설을 막기 위한 제한이다. 그러므로 타입 인수는 그대로
-- 두어라.
--

def mult (n m : CNat) : CNat := sorry
-- Definition mult (n m : cnat) : cnat
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example mult_1 : mult one one = one.
-- Proof. (* FILL IN HERE *) Admitted.
--
example : mult zero (plus three three) = zero := by sorry

-- Example mult_2 : mult zero (plus three three) = zero.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- Example mult_3 : mult two three = plus three three.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** **** Exercise: 3 stars, advanced (church_exp) *)
-- **** 연습문제: 별 3개, 심화 (church_exp)
--
-- (** Exponentiation: *)
-- 거듭제곱
--
-- (** Define a function that computes the exponentiation of two Church
--     numerals.
-- 두 처치 수의 거듭제곱을 계산하는 함수를 정의하라.
--
--     Hint: the type argument to a Church numeral need not just be [X].
--     But again, you cannot pass [cnat] itself as the type argument.
--     Finding the right type can be tricky. *)
-- 힌트. 처치 수의 타입 인수는 꼭 [X]일 필요가 없다. 다만 이번에도 [cnat] 자체를 타입 인수로 넘길
-- 수 없다. 어떤 타입이 알맞을지 찾는 데 생각이 필요하다.
--

def exp (n m : CNat) : CNat := sorry

example : scc zero = one := by sorry
example : scc one = two := by sorry
example : plus zero one = one := by sorry
example : plus two three = plus three two := by sorry
example : mult one one = one := by sorry
example : mult two three = plus three three := by sorry
example : exp two two = plus two two := by sorry


-- Definition exp (n m : cnat) : cnat
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example exp_1 : exp two two = plus two two.
-- Proof. (* FILL IN HERE *) Admitted.
--
example : exp three zero = one := by sorry

-- Example exp_2 : exp three zero = one.
-- Proof. (* FILL IN HERE *) Admitted.
--
example : exp three two = plus (mult two (mult two two)) one := by sorry

-- Example exp_3 : exp three two = plus (mult two (mult two two)) one.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
end Church

-- End Church.
-- End Exercises.
--
-- (* 2026-08-24 10:03 *)

end LF.Poly
