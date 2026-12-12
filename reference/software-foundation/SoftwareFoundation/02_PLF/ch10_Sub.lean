-- Software Foundations in Lean, student edition (Apache-2.0).
-- Project-local imports adapted from the Penn distribution.
-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
import SoftwareFoundation.«02_PLF».ch07_Stlc
import SoftwareFoundation.«02_PLF».Support.LF.CustomTactics
import SoftwareFoundation.«02_PLF».Support.LF.Typeclasses

import SoftwareFoundation.«02_PLF».Support.SFLCompat

--  # Sub: Subtyping
-- # Sub: 부분타입

--  ## Concepts
-- ## 기본 개념

--  We now turn to *subtyping*, a key feature of — in particular —
--  object-oriented programming languages.
-- 이제 여러 언어, 특히 객체 지향 프로그래밍 언어의 주요 특징인 부분타입을 살펴보자.

--  ### A Motivating Example
-- ### 부분타입이 필요한 예

--  Suppose we are writing a program involving two record types defined as
--  follows:
-- 다음 두 레코드 타입을 사용하는 프로그램을 작성한다고 하자.
--
--      Person  = {name:String, age:Nat}
--      Student = {name:String, age:Nat, gpa:Nat}
--
--  In the simply typed lambda-calculus with records, the term
-- 레코드를 갖춘 단순 타입 람다 계산에서 다음 항을 보자.
--
--      (λ R:Person. (R.age)+1) {name="Pat", age=21, gpa=1}
--
--  is not typable, since it applies a function that wants a two-field
--  record to an argument that actually provides three fields, while the
--  `app` rule demands that the domain type of the function being applied
--  must match the type of the argument precisely.
-- 이 항에는 타입을 부여할 수 없다. 필드 두 개짜리 레코드를 요구하는 함수에 필드 세 개짜리 레코드를
-- 넘겼기 때문이다. `app` 규칙에서는 함수의 정의역 타입과 인자의 타입이 정확히 일치해야 한다.
--
--  But this is silly: we're passing the function a *better* argument than
--  it needs! The only thing the body of the function can possibly do with
--  its record argument `R` is project the field `age` from it: nothing
--  else is allowed by the type, and the presence or absence of an extra
--  `gpa` field makes no difference at all. So, intuitively, it seems that
--  this function should be applicable to any record value that has at
--  least an `age` field.
-- 그런데 함수가 요구한 것보다 더 많은 정보를 주었는데 왜 거부해야 할까? 함수 본문이 레코드 인자
-- `R`에 대해 실제로 하는 일은 `age` 필드를 읽는 것뿐이다. 타입이 허용하는 범위를 벗어난 연산은 할
-- 수 없으므로 `gpa` 필드가 더 있든 없든 이 연산에는 영향이 없다. 직관적으로는 적어도 `age` 필드를
-- 가진 모든 레코드 값에 이 함수를 적용할 수 있어야 한다.
--
--  More generally, a record with more fields is "at least as good in any
--  context" as one with just a subset of these fields, in the sense that
--  any value belonging to the longer record type can be used *safely* in
--  any context expecting the shorter record type. If the context expects
--  something with the shorter type but we actually give it something with
--  the longer type, nothing bad will happen (formally, the program will
--  not get stuck).
-- 더 일반적으로 필드가 많은 레코드는 그중 일부만 가진 레코드 자리에 안전하게 넣을 수 있다는
-- 의미에서 어느 문맥에서나 적어도 그만큼 쓸모가 있다. 필드가 적은 타입을 기대하는 문맥에 필드가 더
-- 많은 타입의 값을 주어도 문제가 생기지 않는다. 형식적으로 말하면 프로그램의 실행이 막히지 않는다.
--
--  The principle at work here is called *subtyping*. We say that "`σ` is a
--  subtype of `τ`", written `σ <: τ`, if a value of type `σ` can safely be
--  used in any context where a value of type `τ` is expected. The idea of
--  subtyping applies not only to records, but to all of the type
--  constructors in the language — functions, pairs, etc.
-- 여기에 쓰인 원리가 부분타입이다. 타입 `τ`의 값을 기대하는 모든 문맥에 타입 `σ`의 값을 안전하게
-- 쓸 수 있으면 “`σ`는 `τ`의 부분타입이다”라고 하며 `σ <: τ`라고 쓴다. 부분타입은 레코드뿐 아니라
-- 함수, 쌍 등 언어의 모든 타입 생성자에 적용할 수 있다.
--
--  Safe substitution principle:
-- 안전한 대체 원리
--  - `σ` is a subtype of `τ`, written `σ <: τ`, if a value of type `σ` can
--    safely be used in any context where a value of type `τ` is expected.
-- - 타입 `τ`의 값을 기대하는 모든 문맥에 타입 `σ`의 값을 안전하게 쓸 수 있으면 `σ`는 `τ`의
-- 부분타입이며 `σ <: τ`라고 쓴다.

--  ### Subtyping and Object-Oriented Languages
-- ### 부분타입과 객체 지향 언어

--  Subtyping plays a fundamental role in many programming languages — in
--  particular, it is central to the design of object-oriented languages
--  and their libraries.
-- 부분타입은 여러 언어에서 중요한 역할을 한다. 특히 객체 지향 언어와 그 라이브러리의 설계에서
-- 핵심이 된다.
--
--  An *object* in Java, C#, etc. can be thought of as a record, some of
--  whose fields are functions ("methods") and some of whose fields are
--  data values ("fields" or "instance variables"). Invoking a method `m`
--  of an object `o` on some arguments `a₁..an` roughly consists of
--  projecting out the `m` field of `o` and applying it to `a₁..an`.
-- Java나 C# 등의 객체는 레코드로 볼 수 있다. 어떤 필드에는 함수(메서드)가, 어떤 필드에는 데이터
-- 값(필드 또는 인스턴스 변수)이 들어 있다. 객체 `o`의 메서드 `m`을 인자 `a₁..an`으로 호출하는 것은
-- 대략 `o`에서 `m` 필드를 꺼내 `a₁..an`에 적용하는 일이다.
--
--  The type of an object is called a *class* — or, in some languages, an
--  *interface*. It describes which methods and which data fields the
--  object offers. Classes and interfaces are related by the *subclass* and
--  *subinterface* relations. An object belonging to a subclass (or
--  subinterface) is required to provide all the methods and fields of one
--  belonging to a superclass (or superinterface), plus possibly some more.
-- 객체의 타입을 클래스라고 하며, 언어에 따라 인터페이스라고도 한다. 이 타입에는 객체가 제공하는
-- 메서드와 데이터 필드가 나타난다. 클래스 사이에는 하위 클래스 관계가, 인터페이스 사이에는 하위
-- 인터페이스 관계가 있다. 하위 클래스나 하위 인터페이스의 객체는 상위 클래스나 상위 인터페이스의
-- 객체가 제공하는 메서드와 필드를 모두 제공해야 하며, 그 밖의 멤버를 추가로 가질 수도 있다.
--
--  The fact that an object from a subclass can be used in place of one
--  from a superclass provides a degree of flexibility that is extremely
--  handy for organizing complex libraries. For example, a GUI toolkit like
--  Java's Swing framework might define an abstract interface `Component`
--  that collects together the common fields and methods of all objects
--  having a graphical representation that can be displayed on the screen
--  and interact with the user, such as the buttons, checkboxes, and
--  scrollbars of a typical GUI. A method that relies only on this common
--  interface can now be applied to any of these objects.
-- 상위 클래스 객체 자리에 하위 클래스 객체를 넣을 수 있다는 점은 복잡한 라이브러리를 구성할 때
-- 특히 유용하다. 예를 들어 Java의 Swing 같은 GUI 도구 모음은 `Component`라는 추상 인터페이스를
-- 정의할 수 있다. 버튼, 체크박스, 스크롤바처럼 화면에 표시되고 사용자와 상호작용하는 객체들의 공통
-- 필드와 메서드를 이 인터페이스에 모은다. 공통 인터페이스만 사용하는 메서드는 이런 객체를 어느
-- 것이든 받을 수 있다.
--
--  Of course, real object-oriented languages include many other features
--  besides these. For example, fields can be updated. Fields and methods
--  can be declared "private". Classes can give *initializers* that are
--  used when constructing objects. Code in subclasses can cooperate with
--  code in superclasses via *inheritance*. Classes can have static methods
--  and fields. Etc., etc.
-- 실제 객체 지향 언어에는 다른 기능도 많다. 필드를 갱신하거나 필드와 메서드를 비공개로 선언할 수
-- 있다. 클래스는 객체를 생성할 때 쓰는 초기화 코드를 제공할 수 있고, 하위 클래스의 코드는 상속을
-- 통해 상위 클래스의 코드와 협력할 수 있다. 정적 메서드와 정적 필드를 두기도 한다.
--
--  To keep things simple here, we won't deal with any of these issues — in
--  fact, we won't even talk any more about objects or classes. (There is a
--  lot of discussion in Pierce (2002), if you are interested.) Instead,
--  we'll study the core concepts behind the subclass / subinterface
--  relation in the simplified setting of the STLC.
-- 여기서는 논의를 단순하게 유지하기 위해 이런 기능들은 다루지 않는다. 이제부터는 객체나 클래스
-- 자체도 더 언급하지 않는다. 관심이 있다면 Pierce(2002)에 자세한 설명이 있다. 대신 STLC라는 단순한
-- 환경에서 하위 클래스·하위 인터페이스 관계의 핵심 개념을 살펴보자.

--  ### The Subsumption Rule
-- ### 포섭 규칙

--  Our goal for this chapter is to add subtyping to the simply typed
--  lambda-calculus (with some basic extensions). This involves two steps:
-- 이 장의 목표는 몇 가지 기본 기능을 갖춘 단순 타입 람다 계산에 부분타입을 추가하는 것이다. 두
-- 단계가 필요하다.
--  - Defining a binary *subtype relation* between types.
-- - 타입 사이의 이항 관계인 부분타입 관계를 정의한다.
--  - Enriching the typing relation to take subtyping into account.
-- - 타입 부여 관계를 확장해 부분타입을 고려하게 한다.
--
--  The second step is actually very simple. We add just a single rule to
--  the typing relation: the so-called *rule of subsumption*:
-- 두 번째 단계는 간단하다. 타입 부여 관계에 포섭(subsumption) 규칙 하나만 추가한다.
--
--      Γ ⊢ t₁ ⦂ τ₁
--       τ₁ <: τ₂
--      -----------  (sub)
--      Γ ⊢ t₁ ⦂ τ₂
--
--  This rule says, intuitively, that it is OK to "forget" some of what we
--  know about a term.
-- 직관적으로는 어떤 항에 대해 알고 있는 정보의 일부를 잊어도 된다는 규칙이다.
--
--  For example, we may know that `t₁` is a record with two fields (e.g.,
--  `τ₁ = {x:α→α, y:β→β}`, but choose to forget about one of the fields
--  (`τ₂ = {y:β→β}`) so that we can pass `t₁` to a function that requires
--  just a single-field record.
-- 예를 들어 `t₁`이 필드 두 개를 가진 레코드(`τ₁ = {x:α→α, y:β→β}`)임을 알더라도 한 필드에 대한
-- 정보를 잊어 `τ₂ = {y:β→β}`로 볼 수 있다. 그러면 필드 하나짜리 레코드를 요구하는 함수에도 `t₁`을
-- 넘길 수 있다.

--  ### The Subtype Relation
-- ### 부분타입 관계

--  The first step — the definition of the relation `σ <: τ` — is where all
--  the action is. Let's look at each of the clauses of its definition.
-- 핵심은 첫 번째 단계인 `σ <: τ`의 정의다. 정의의 각 규칙을 차례로 살펴보자.

--  #### Structural Rules
-- #### 구조 규칙

--  To start off, we impose two "structural rules" that are independent of
--  any particular type constructor: a rule of *transitivity*, which says
--  intuitively that, if `σ` is better (richer, safer) than `υ` and `υ` is
--  better than `τ`, then `σ` is better than `τ`...
-- 먼저 개별 타입 생성자와 무관한 두 가지 구조 규칙을 둔다. 첫 번째는 추이성이다. `σ`가 `υ`보다 더
-- 풍부하거나 안전하고 `υ`가 `τ`보다 그렇다면 `σ`도 `τ`보다 그렇다는 뜻이다.
--
--      σ <: υ
--      υ <: τ
--      ------  (trans)
--      σ <: τ
--
--  ... and a rule of *reflexivity*, since certainly any type `τ` is as
--  good as itself:
-- 두 번째는 반사성이다. 당연히 어떤 타입 `τ`든 자기 자신을 대신할 수 있다.
--
--      ------  (refl)
--      τ <: τ

--  #### Products
-- #### 곱 타입

--  Now we consider the individual type constructors, one by one, beginning
--  with product types. We consider one pair to be a subtype of another if
--  each of its components is.
-- 이제 개별 타입 생성자를 살펴보자. 첫 번째는 곱 타입이다. 각 성분이 각각 대응하는 성분의
-- 부분타입이면 쌍 전체도 부분타입 관계에 있다.
--
--           σ₁ <: τ₁
--           σ₂ <: τ₂
--      ------------------  (prod)
--      σ₁ × σ₂ <: τ₁ × τ₂

--  #### Arrows
-- #### 함수 타입

--  The subtyping rule for arrows is a little less intuitive. Suppose we
--  have functions `F` and `G` with these types:
-- 화살표로 나타내는 함수 타입의 부분타입 규칙은 조금 덜 직관적이다. 함수 `F`와 `G`의 타입이 다음과
-- 같다고 하자.
--
--      F : C → Student
--      G : (C→Person) → D
--
--  That is, `F` is a function that yields a record of type `Student`, and
--  `G` is a (higher-order) function that expects its argument to be a
--  function yielding a record of type `Person`. Also suppose that
--  `Student` is a subtype of `Person`. Then the application `G F` is safe
--  even though their types do not match up precisely, because the only
--  thing `G` can do with `F` is to apply it to some argument (of type
--  `C`); the result will actually be a `Student`, while `G` will be
--  expecting a `Person`, but this is safe because the only thing `G` can
--  then do is to project out the two fields that it knows about (`name`
--  and `age`), and these will certainly be among the fields that are
--  present.
-- `F`는 타입이 `Student`인 레코드를 반환하고, 고차 함수 `G`는 타입이 `Person`인 레코드를 반환하는
-- 함수를 인자로 받는다. `Student`가 `Person`의 부분타입이라고 하자. 타입이 정확히 일치하지 않아도
-- `G F`는 안전하다. `G`는 `F`를 타입 `C`의 인자에 적용할 수 있을 뿐이다. 결과가 실제로는 `Student`이고
-- `G`는 `Person`을 기대하지만, `G`가 읽을 수 있는 `name`과 `age` 필드는 결과에 반드시 들어 있다.
--
--  This example suggests that the subtyping rule for arrow types should
--  say that two arrow types are in the subtype relation if their results
--  are:
-- 이 예에 따르면 결과 타입이 부분타입 관계에 있을 때 두 함수 타입도 부분타입 관계에 놓을 수 있다.
--
--           σ₂ <: τ₂
--      ------------------  (arrow_co)
--      σ₁ → σ₂ <: σ₁ → τ₂
--
--  We can generalize this to allow the arguments of the two arrow types to
--  be in the subtype relation as well:
-- 두 함수 타입의 인자 타입까지 부분타입 관계에 있도록 일반화할 수도 있다.
--
--           τ₁ <: σ₁
--           σ₂ <: τ₂
--      ------------------  (arrow)
--      σ₁ → σ₂ <: τ₁ → τ₂
--
--  But notice that the argument types are subtypes "the other way round":
--  in order to conclude that `σ₁→σ₂` to be a subtype of `τ₁→τ₂`, it must
--  be the case that `τ₁` is a subtype of `σ₁`. The arrow constructor is
--  said to be *contravariant* in its first argument and *covariant* in its
--  second.
-- 다만 인자 타입의 관계는 방향이 반대다. `σ₁→σ₂`가 `τ₁→τ₂`의 부분타입이 되려면 `τ₁`이 `σ₁`의
-- 부분타입이어야 한다. 화살표 생성자는 첫 번째 인자에 대해 반공변이고 두 번째 인자에 대해
-- 공변이라고 한다.
--
--  Here is an example that illustrates this:
-- 다음 예에서 이 차이를 살펴보자.
--
--      F : Person → C
--      G : (Student → C) → D
--
--  The application `G F` is safe, because the only thing the body of `G`
--  can do with `F` is to apply it to some argument of type `Student`.
--  Since `F` requires records having (at least) the fields of a `Person`,
--  this will always work. So `Person → C` is a subtype of `Student → C`
--  since `Student` is a subtype of `Person`.
-- `G F`는 안전하다. `G`의 본문은 `F`를 타입 `Student`인 인자에 적용할 수 있을 뿐이다. `F`가
-- 요구하는 것은 적어도 `Person`의 필드를 갖춘 레코드이므로 이 적용은 항상 성공한다. 그래서
-- `Student`가 `Person`의 부분타입이면 `Person → C`가 `Student → C`의 부분타입이다.
--
--  The intuition is that, if we have a function `f` of type `σ₁→σ₂`, then
--  we know that `f` accepts elements of type `σ₁`; clearly, `f` will also
--  accept elements of any subtype `τ₁` of `σ₁`. The type of `f` also tells
--  us that it returns elements of type `σ₂`; we can also view these
--  results belonging to any supertype `τ₂` of `σ₂`. That is, any function
--  `f` of type `σ₁→σ₂` can also be viewed as having type `τ₁→τ₂`.
-- 타입이 `σ₁→σ₂`인 함수 `f`는 `σ₁`의 값을 받을 수 있으므로 `σ₁`의 부분타입 `τ₁`에 속하는 값도 받을
-- 수 있다. 또 `f`가 반환하는 `σ₂`의 값은 `σ₂`의 상위타입 `τ₂`의 값으로도 볼 수 있다. 따라서 타입
-- `σ₁→σ₂`인 모든 함수 `f`를 타입 `τ₁→τ₂`인 함수로 볼 수 있다.

--   ----------------------------------------

--  _Quiz:_

--  Suppose we have `σ <: τ` and `υ <: δ`. Which of the following subtyping
--  assertions is *false*?
-- `σ <: τ`이고 `υ <: δ`라고 하자. 다음 부분타입 명제 중 거짓인 것은 무엇인가?
--
--  (A) `σ×υ <: τ×δ`
--
--  (B) `τ→υ <: σ→υ`
--
--  (C) `(σ→υ) → (σ×δ)  <:  (σ→υ) → (τ×υ)`
--
--  (D) `(τ×υ) → δ  <:  (σ×υ) → δ`
--
--  (E) `σ→υ <: σ→δ`

--   ----------------------------------------

--  _Quiz:_

--  Suppose again that we have `σ <: τ` and `υ <: δ`. Which of the
--  following is incorrect?
-- 다시 `σ <: τ`이고 `υ <: δ`라고 하자. 다음 중 틀린 것은 무엇인가?
--
--  (A) `(τ→τ)×υ  <: (σ→τ)×δ`
--
--  (B) `τ→υ <: σ→δ`
--
--  (C) `(σ→υ) → (σ→δ)  <:  (τ→υ) → (τ→δ)`
--
--  (D) `(σ→δ) → δ  <:  (τ→υ) → δ`
--
--  (E) `σ → (δ→υ) <: σ → (υ→υ)`

--   ----------------------------------------

--  #### Records
-- #### 레코드

--  What about subtyping for record types?
-- 레코드 타입 사이의 부분타입 관계는 어떻게 정의할까?
--
--  The basic intuition is that it is always safe to use a "bigger" record
--  in place of a "smaller" one. That is, given a record type, adding extra
--  fields will always result in a subtype. If some code is expecting a
--  record with fields `x` and `y`, it is perfectly safe for it to receive
--  a record with fields `x`, `y`, and `z`; the `z` field will simply be
--  ignored. For example,
-- 기본 생각은 필드가 적은 레코드 자리에 더 많은 필드를 가진 레코드를 써도 안전하다는 것이다.
-- 주어진 레코드 타입에 필드를 추가하면 항상 부분타입이 된다. `x`와 `y` 필드를 기대하는 코드는 `x`,
-- `y`, `z` 필드를 가진 레코드를 받아도 상관없다. `z`가 쓰이지 않을 뿐이다. 예를 들면 다음과 같다.
--
--      {name:String, age:Nat, gpa:Nat} <: {name:String, age:Nat}
--               {name:String, age:Nat} <: {name:String}
--                        {name:String} <: {}
--
--  This is known as "width subtyping" for records.
-- 이를 레코드의 너비 부분타입(width subtyping)이라 한다.
--
--  We can also create a subtype of a record type by replacing the type of
--  one of its fields with a subtype. If some code is expecting a record
--  with a field `x` of type `τ`, it will be happy with a record having a
--  field `x` of type `σ` as long as `σ` is a subtype of `τ`. For example,
-- 레코드의 한 필드 타입을 그 부분타입으로 바꾸어도 레코드의 부분타입이 된다. `τ` 타입의 `x` 필드를
-- 기대하는 코드는 `σ`가 `τ`의 부분타입이기만 하면 `x`의 타입이 `σ`인 레코드도 받을 수 있다. 예를
-- 들면 다음과 같다.
--
--      {x:Student} <: {x:Person}
--
--  This is known as "depth subtyping".
-- 이를 깊이 부분타입(depth subtyping)이라 한다.
--
--  Finally, although the fields of a record type are written in a
--  particular order, the order does not really matter. For example,
-- 마지막으로 레코드 타입의 필드는 어떤 순서로든 적어야 하지만 실제로 그 순서에 의미는 없다. 다음
-- 예를 보자.
--
--      {name:String,age:Nat} <: {age:Nat,name:String}
--
--  This is known as "permutation subtyping".
-- 이를 순열 부분타입(permutation subtyping)이라 한다.
--
--  We *could* formalize these requirements in a single subtyping rule for
--  records as follows:
-- 이 요건을 다음과 같이 레코드의 부분타입 규칙 하나로 형식화할 수도 있다.
--
--               ∀ jₖ in j₁..jₙ,
--          ∃ iₚ in i₁..iₘ, such that
--              jₖ=iₚ and σₚ <: τₖ
--      ----------------------------------  (rcd)
--      {i₁:σ₁...iₘ:σₘ} <: {j₁:τ₁...jₙ:τₙ}
--
--  That is, the record on the left should have all the field labels of the
--  one on the right (and possibly more), while the types of the common
--  fields should be in the subtype relation.
-- 왼쪽 레코드는 오른쪽 레코드의 필드 이름을 모두 가져야 하고 다른 필드를 더 가질 수 있다. 이름이
-- 같은 필드끼리는 타입이 부분타입 관계에 있어야 한다.
--
--  However, this rule is rather heavy and hard to read, so it is often
--  decomposed into three simpler rules, which can be combined using
--  `trans` to achieve all the same effects.
-- 하지만 이 규칙은 복잡하고 읽기 어려워 보통 더 단순한 세 규칙으로 나눈다. 세 규칙을 `trans`로
-- 조합하면 같은 관계를 모두 유도할 수 있다.
--
--  First, adding fields to the end of a record type gives a subtype:
-- 첫째, 레코드 타입의 끝에 필드를 추가하면 부분타입이 된다.
--
--                    n > m
--      ----------------------------------  (rcdWidth)
--      {i₁:τ₁...iₙ:τₙ} <: {i₁:τ₁...iₘ:τₘ}
--
--  We can use `rcdWidth` to drop later fields of a multi-field record
--  while keeping earlier fields, showing for example that
--  `{age:Nat,name:String} <: {age:Nat}`.
-- `rcdWidth`를 쓰면 앞쪽 필드를 유지하고 뒤쪽 필드를 버릴 수 있다. 예를 들면
-- `{age:Nat,name:String} <: {age:Nat}`이다.
--
--  Second, subtyping can be applied inside the components of a compound
--  record type:
-- 둘째, 복합 레코드 타입을 구성하는 각 성분 안에도 부분타입을 적용할 수 있다.
--
--           σ₁ <: τ₁  ...  σₙ <: τₙ
--      ----------------------------------  (rcdDepth)
--      {i₁:σ₁...iₙ:σₙ} <: {i₁:τ₁...iₙ:τₙ}
--
--  For example, we can use `rcdDepth` and `rcdWidth` together to show that
--  `{y:Student, x:Nat} <: {y:Person}`.
-- 예를 들어 `rcdDepth`와 `rcdWidth`를 함께 써서 `{y:Student, x:Nat} <: {y:Person}`을 보일 수 있다.
--
--  Third, subtyping can reorder fields. For example, we want
--  `{name:String, gpa:Nat, age:Nat} <: Person`, but we haven't quite
--  achieved this yet: using just `rcdDepth` and `rcdWidth` we can only
--  drop fields from the *end* of a record type. So we add:
-- 셋째, 부분타입 관계에서 필드의 순서를 바꿀 수 있다. 예를 들어
-- `{name:String, gpa:Nat, age:Nat} <: Person`을 유도하고 싶지만, `rcdDepth`와 `rcdWidth`만으로는
-- 맨 끝의 필드밖에 버리지 못한다. 그래서 다음 규칙을 추가한다.
--
--      {i₁:σ₁...iₙ:σₙ} is a permutation of {j₁:τ₁...jₙ:τₙ}
--      ---------------------------------------------------  (rcdPerm)
--              {i₁:σ₁...iₙ:σₙ} <: {j₁:τ₁...jₙ:τₙ}
--
--  It is worth noting that full-blown language designs may choose not to
--  adopt all of these subtyping rules. For example, in Java:
-- 실제 언어를 설계할 때는 이 규칙들 중 일부만 채택하기도 한다. Java의 예를 보자.
--  - Each class member (field or method) can be assigned a single index,
--    adding new indices "on the right" as more members are added in
--    subclasses (i.e., no permutation for classes).
-- - 각 클래스 멤버(필드 또는 메서드)에 인덱스를 하나씩 할당하고 하위 클래스에 멤버가 늘어나면
-- 오른쪽으로 새 인덱스를 추가할 수 있다. 즉 클래스에서는 순열을 허용하지 않는다.
--  - A class may implement multiple interfaces — so-called "multiple
--    inheritance" of interfaces (i.e., permutation is allowed for
--    interfaces).
-- - 한 클래스가 여러 인터페이스를 구현할 수 있다. 이른바 인터페이스의 다중 상속이다. 즉
-- 인터페이스에서는 순열을 허용한다.
--  - In early versions of Java, a subclass could not change the argument
--    or result types of a method of its superclass (i.e., no depth
--    subtyping or no arrow subtyping, depending how you look at it).
-- - 초기 Java에서는 하위 클래스가 상위 클래스 메서드의 인자 타입이나 반환 타입을 바꿀 수 없었다.
-- 관점에 따라 깊이 부분타입 또는 함수 부분타입이 없다고 볼 수 있다.

--  ### Exercise (2 stars): arrow_sub_wrong (Manually graded) ⭐⭐
-- ### 연습문제(별 2개): arrow_sub_wrong (수동 채점) ⭐⭐

--  Suppose we had incorrectly defined subtyping as covariant on both the
--  right and the left of arrow types:
-- 함수 타입의 왼쪽과 오른쪽을 모두 공변으로 잘못 정의했다고 하자.
--
--           σ₁ <: τ₁
--           σ₂ <: τ₂
--      ------------------  (arrowWrong)
--      σ₁ → σ₂ <: τ₁ → τ₂
--
--  Give a concrete example of functions `F` and `G` with the following
--  types...
-- 다음 타입을 갖는 함수 `F`와 `G`의 구체적인 예를 제시하자.
--
--      F : Student → Nat
--      G : (Person → Nat) → Nat
--
--  ... such that the application `G F` will get stuck during execution.
--  (Use informal syntax. No need to prove formally that the application
--  gets stuck.)
-- `G F`의 실행이 도중에 막히도록 하자. 비형식적인 문법을 써도 되며 실행이 막힘을 형식적으로 증명할
-- 필요는 없다.

--  #### ⊤

--  Finally, it is convenient to give the subtype relation a maximum
--  element — a type that lies above every other type and is inhabited by
--  all (well-typed) values. We do this by adding to the language one new
--  type constant, called `⊤` (pronounced "top" and written ⊤), together
--  with a subtyping rule that places it above every other type in the
--  subtype relation:
-- 끝으로 부분타입 관계에 최댓원소를 두면 편리하다. 다른 모든 타입보다 위에 있고 타입이 올바른 모든
-- 값을 포함하는 타입이다. 이를 위해 `⊤`(‘톱’이라고 읽고 ⊤로 표기한다)이라는 새 타입 상수와 모든
-- 타입을 그 아래에 놓는 부분타입 규칙을 추가한다.
--
--      ------  (⊤)
--      σ <: ⊤
--
--  The `⊤` type is an analog of the `Object` type in Java and C#.
-- `⊤` 타입은 Java와 C#의 `Object` 타입에 대응한다.

--  #### Summary
-- #### 정리

--  In summary, we form the STLC with subtyping by starting with the pure
--  STLC (over some set of base types) and then...
-- 기본 타입들의 집합 위에 정의된 순수 STLC에서 시작해 다음 요소를 추가하면 부분타입을 가진 STLC가
-- 된다.
--  - adding a base type `⊤`,
-- - 기본 타입 `⊤`를 추가한다.
--  - adding the rule of subsumption
-- - 포섭 규칙을 추가한다.
--
--      Γ ⊢ t₁ ⦂ τ₁
--       τ₁ <: τ₂
--      -----------  (sub)
--      Γ ⊢ t₁ ⦂ τ₂
--
--  to the typing relation, and
-- 이 규칙은 타입 부여 관계에 들어간다.
--  - defining a subtype relation as follows:
-- - 다음과 같이 부분타입 관계를 정의한다.
--
--                            σ <: υ
--                            υ <: τ
--                            ------                         (trans)
--                            σ <: τ
--
--                            ------                         (refl)
--                            τ <: τ
--
--                            ------                         (⊤)
--                            σ <: ⊤
--
--                           σ₁ <: τ₁
--                           σ₂ <: τ₂
--                      ------------------                   (prod)
--                      σ₁ × σ₂ <: τ₁ × τ₂
--
--                           τ₁ <: σ₁
--                           σ₂ <: τ₂
--                      ------------------                   (arrow)
--                      σ₁ → σ₂ <: τ₁ → τ₂
--
--                            n > m
--              ----------------------------------           (rcdWidth)
--              {i₁:τ₁...iₙ:τₙ} <: {i₁:τ₁...iₘ:τₘ}
--
--                   σ₁ <: τ₁  ...  σₙ <: τₙ
--              ----------------------------------           (rcdDepth)
--              {i₁:σ₁...iₙ:σₙ} <: {i₁:τ₁...iₙ:τₙ}
--
--      {i₁:σ₁...iₙ:σₙ} is a permutation of {j₁:τ₁...jₙ:τₙ}
--      ---------------------------------------------------  (rcdPerm)
--              {i₁:σ₁...iₙ:σₙ} <: {j₁:τ₁...jₙ:τₙ}

--   ----------------------------------------

--  _Quiz:_

--  Suppose we have `σ <: τ` and `υ <: δ`. Which of the following subtyping
--  assertions is false?
-- `σ <: τ`이고 `υ <: δ`라고 하자. 다음 부분타입 명제 중 거짓인 것은 무엇인가?
--
--  (A) `σ×υ <: ⊤`
--
--  (B) `{i₁:σ,i₂:τ}→υ <: {i₁:σ,i₂:τ,i₃:δ}→υ`
--
--  (C) `(σ→τ) → (⊤ → ⊤)  <:  (σ→τ) → ⊤`
--
--  (D) `(⊤ → ⊤) → δ  <:  ⊤ → δ`
--
--  (E) `σ → {i₁:υ,i₂:δ} <: σ → {i₂:δ,i₁:υ}`

--   ----------------------------------------

--  _Quiz:_

--  How about these?
-- 다음 보기들은 어떨까?
--
--  (A) `{i₁:⊤} <: ⊤`
--
--  (B) `⊤ → (⊤ → ⊤)  <:  ⊤ → ⊤`
--
--  (C) `{i₁:τ} → {i₁:τ}  <:  {i₁:τ,i₂:σ} → ⊤`
--
--  (D) `{i₁:τ,i₂:δ,i₃:δ} <: {i₁:σ,i₂:υ} × {i₃:δ}`
--
--  (E) `⊤ → {i₁:υ,i₂:δ} <: {i₁:σ} → {i₂:δ,i₁:δ}`

--   ----------------------------------------

--  ### Exercises
-- ### 연습문제

--  The following "thought exercises" are repeated later as formal
--  exercises.
-- 다음 사고 실험은 뒤에서 형식적인 연습문제로 다시 만난다.

--  ### Exercise (1 star): subtype_instances_tf_1 (Optional) ⭐
-- ### 연습문제(별 1개): subtype_instances_tf_1 (선택) ⭐

--  Suppose we have types `σ`, `τ`, `υ`, and `δ` with `σ <: τ` and
--  `υ <: δ`. Which of the following subtyping assertions are then true?
--  Write *true* or *false* after each one. (`A`, `B`, and `C` here are
--  base types like `Bool`, `Nat`, etc.
-- 타입 `σ`, `τ`, `υ`, `δ`가 `σ <: τ`와 `υ <: δ`를 만족한다고 하자. 다음 각 부분타입 명제 뒤에
-- 참이면 true, 거짓이면 false를 적자. 여기서 `A`, `B`, `C`는 `Bool`, `Nat` 같은 기본 타입이다.
--  - `τ→σ <: τ→σ`
--
--  - `⊤→υ <: σ→⊤`
--
--  - `(C→C) → (A*B)  <:  (C→C) → (⊤*B)`
--
--  - `τ→τ→υ <: σ→σ→δ`
--
--  - `(τ→τ)→υ <: (σ→σ)→δ`
--
--  - `((τ→σ)→τ)→υ <: ((σ→τ)→σ)→δ`
--
--  - `σ*δ <: τ*υ`

--  ### Exercise (2 stars): subtype_order (Manually graded) ⭐⭐
-- ### 연습문제(별 2개): subtype_order (수동 채점) ⭐⭐

--  The following types happen to form a linear order with respect to
--  subtyping:
-- 다음 타입들은 부분타입 관계에서 선형 순서를 이룬다.
--  - `⊤`
--  - `⊤ → Student`
--  - `Student → Person`
--  - `Student → ⊤`
--  - `Person → Student`
--
--  Write these types in order from the most specific to the most general.
-- 이 타입들을 가장 구체적인 것부터 가장 일반적인 것까지 순서대로 적자.
--
--  Where does the type `⊤→⊤→Student` fit into this order? That is, state
--  how `⊤ → (⊤ → Student)` compares with each of the five types above. It
--  may be unrelated to some of them.
-- 이 순서에서 `⊤→⊤→Student`는 어디에 놓일까? `⊤ → (⊤ → Student)`와 위의 다섯 타입을 각각 비교하자.
-- 일부와는 아무런 관계가 없을 수도 있다.

--  ### Exercise (1 star): subtype_instances_tf_2 (Manually graded) ⭐
-- ### 연습문제(별 1개): subtype_instances_tf_2 (수동 채점) ⭐

--  Which of the following statements are true? Write *true* or *false*
--  after each one. ∀
-- 다음 명제 각각에 참이면 true, 거짓이면 false를 적자. ∀
--
--      ∀ σ τ,
--          σ <: τ  →
--          σ→σ   <:  τ→τ
--
--      ∀ σ,
--           σ <: υ→υ →
--           ∃ τ,
--              σ = τ→τ  ∧  τ <: υ
--
--      ∀ σ τ₁ τ₂,
--           (σ <: τ₁ → τ₂) →
--           ∃ σ₁ σ₂,
--              σ = σ₁ → σ₂  ∧  τ₁ <: σ₁  ∧  σ₂ <: τ₂
--
--      ∃ σ, σ <: σ → σ
--
--      ∃ σ, σ→σ <: σ
--
--      ∀ σ τ₁ τ₂,
--           σ <: τ₁×τ₂ →
--           ∃ σ₁ σ₂,
--              σ = σ₁×σ₂  ∧  σ₁ <: τ₁  ∧  σ₂ <: τ₂

--  ### Exercise (1 star): subtype_concepts_tf (Manually graded) ⭐
-- ### 연습문제(별 1개): subtype_concepts_tf (수동 채점) ⭐

--  Which of the following statements are true, and which are false?
-- 다음 명제 가운데 참인 것과 거짓인 것을 가려내자.
--  - There exists a type that is a supertype of every other type.
-- - 다른 모든 타입의 상위타입인 타입이 존재한다.
--
--  - There exists a type that is a subtype of every other type.
-- - 다른 모든 타입의 부분타입인 타입이 존재한다.
--
--  - There exists a pair type that is a supertype of every other pair
--    type.
-- - 다른 모든 쌍 타입의 상위타입인 쌍 타입이 존재한다.
--
--  - There exists a pair type that is a subtype of every other pair type.
-- - 다른 모든 쌍 타입의 부분타입인 쌍 타입이 존재한다.
--
--  - There exists an arrow type that is a supertype of every other arrow
--    type.
-- - 다른 모든 함수 타입의 상위타입인 함수 타입이 존재한다.
--
--  - There exists an arrow type that is a subtype of every other arrow
--    type.
-- - 다른 모든 함수 타입의 부분타입인 함수 타입이 존재한다.
--
--  - There is an infinite descending chain of distinct types in the
--    subtype relation — that is, an infinite sequence of types `σ₀`, `σ₁`,
--    etc., such that all the `σi`'s are different and each `σ(i+1)` is a
--    subtype of `σi`.
-- - 부분타입 관계에 서로 다른 타입들의 무한 하강 사슬이 존재한다. 즉 무한 타입열 `σ₀`, `σ₁`, …에서
-- 모든 `σi`가 서로 다르고 각 `σ(i+1)`은 `σi`의 부분타입이다.
--
--  - There is an infinite *ascending* chain of distinct types in the
--    subtype relation — that is, an infinite sequence of types `σ₀`, `σ₁`,
--    etc., such that all the `σi`'s are different and each `σ(i+1)` is a
--    supertype of `σi`.
-- - 부분타입 관계에 서로 다른 타입들의 무한 상승 사슬이 존재한다. 즉 무한 타입열 `σ₀`, `σ₁`, …에서
-- 모든 `σi`가 서로 다르고 각 `σ(i+1)`은 `σi`의 상위타입이다.

--  ### Exercise (2 stars): proper_subtypes (Manually graded) ⭐⭐
-- ### 연습문제(별 2개): proper_subtypes (수동 채점) ⭐⭐

--  Is the following statement true or false? Briefly explain your answer.
--  (`A` here and below represents an arbitrary base type.)
-- 다음 명제가 참인지 거짓인지 판단하고 이유를 간단히 설명하자. 여기서부터 `A`는 임의의 기본 타입을
-- 가리킨다.
--
--      ∀ τ,
--           ¬(τ = Bool ∨ τ = A) →
--           ∃ σ,
--              σ <: τ  ∧  σ ≠ τ

--  ### Exercise (2 stars): small_large_1 (Manually graded) ⭐⭐
-- ### 연습문제(별 2개): small_large_1 (수동 채점) ⭐⭐

--  - What is the *smallest* type `τ` ("smallest" in the subtype relation)
--    that makes the following assertion true? (Assume we have `Unit` among
--    the base types and `unit` as a constant of this type. )
-- - 다음 명제를 참으로 만드는 가장 작은 타입 `τ`는 무엇인가? 크기는 부분타입 관계를 기준으로 한다.
-- 기본 타입에 `Unit`이 있고 `unit`은 그 타입의 상수라고 가정하자.
--
--      ∅ ⊢ (λP:τ×⊤. P.fst) ((λZ:A. Z), unit) ⦂ A→A
--
--  - What is the *largest* type `τ` that makes the same assertion true?
-- - 같은 명제를 참으로 만드는 가장 큰 타입 `τ`는 무엇인가?

--  ### Exercise (2 stars): small_large_2 (Manually graded) ⭐⭐
-- ### 연습문제(별 2개): small_large_2 (수동 채점) ⭐⭐

--  - What is the *smallest* type `τ` that makes the following assertion
--    true?
-- - 다음 명제를 참으로 만드는 가장 작은 타입 `τ`는 무엇인가?
--
--      ∅ ⊢ (λP:(A→A × B→B). P) ((λZ:A. Z), (λZ:B. Z)) ⦂ τ
--
--  - What is the *largest* type `τ` that makes the same assertion true?
-- - 같은 명제를 참으로 만드는 가장 큰 타입 `τ`는 무엇인가?

--  ### Exercise (2 stars): small_large_3 (Optional) ⭐⭐
-- ### 연습문제(별 2개): small_large_3 (선택) ⭐⭐

--  - What is the *smallest* type `τ` that makes the following assertion
--    true?
-- - 다음 명제를 참으로 만드는 가장 작은 타입 `τ`는 무엇인가?
--
--      X:A ⊢ (λP:(A×τ). (P.snd) (P.fst)) (X, λZ:A. Z) ⦂ A
--
--  - What is the *largest* type `τ` that makes the same assertion true?
-- - 같은 명제를 참으로 만드는 가장 큰 타입 `τ`는 무엇인가?

--  (End of exercise)
-- (연습문제 끝)

--   ----------------------------------------

--  _Quiz:_

--  What is the *smallest* type `τ` that makes the following assertion
--  true?
-- 다음 명제를 참으로 만드는 가장 작은 타입 `τ`는 무엇인가?
--
--      X:A ⊢ (λP:(A×τ). (P.snd) (P.fst)) (X, λZ:A. Z) ⦂ A
--
--  (A) `⊤`
--
--  (B) `A`
--
--  (C) `⊤→⊤`
--
--  (D) `⊤→A`
--
--  (E) `A→A`
--
--  (F) `A→⊤`

--   ----------------------------------------

--  _Quiz:_

--  What is the *largest* type `τ` that makes the following assertion true?
-- 다음 명제를 참으로 만드는 가장 큰 타입 `τ`는 무엇인가?
--
--      X:A ⊢ (λP:(A×τ). (P.snd) (P.fst)) (X, λZ:A. Z) ⦂ A
--
--  (A) `⊤`
--
--  (B) `A`
--
--  (C) `⊤→⊤`
--
--  (D) `⊤→A`
--
--  (E) `A→A`
--
--  (F) `A→⊤`

--   ----------------------------------------

--  _Quiz:_

--  "The type `Bool` has no proper subtypes." (I.e., the only type smaller
--  than `Bool` is `Bool` itself.)
-- “`Bool`에는 자기 자신과 다른 부분타입이 없다.” 즉 `Bool` 이하인 타입은 `Bool` 자신뿐이다.
--
--  (A) True
-- (A) 참
--
--  (B) False
-- (B) 거짓

--   ----------------------------------------

--  _Quiz:_

--  "Suppose `σ`, `τ₁`, and `τ₂` are types with `σ <: τ₁ → τ₂`. Then `σ`
--  itself is an arrow type — i.e., `σ = σ₁ → σ₂` for some `σ₁` and `σ₂` —
--  with `τ₁` <: `σ₁` and `σ₂ <: τ₂`."
-- “타입 `σ`, `τ₁`, `τ₂`에 대해 `σ <: τ₁ → τ₂`라고 하자. 그러면 `σ` 자체도 함수 타입이다. 즉 어떤
-- `σ₁`과 `σ₂`에 대해 `σ = σ₁ → σ₂`이며 `τ₁` <: `σ₁`이고 `σ₂ <: τ₂`이다.”
--
--  (A) True
-- (A) 참
--
--  (B) False
-- (B) 거짓

--   ----------------------------------------

--  ### Exercise (2 stars): small_large_4 (Manually graded) ⭐⭐
-- ### 연습문제(별 2개): small_large_4 (수동 채점) ⭐⭐

--  - What is the *smallest* type `τ` (if one exists) that makes the
--    following assertion true?
-- - 다음 명제를 참으로 만드는 가장 작은 타입 `τ`가 있다면 무엇인가?
--
--      ∃ σ,
--        ∅ ⊢ (λP:(A×τ). (P.snd) (P.fst)) ⦂ σ
--
--  - What is the *largest* type `τ` that makes the same assertion true?
-- - 같은 명제를 참으로 만드는 가장 큰 타입 `τ`는 무엇인가?

--  ### Exercise (2 stars): smallest_1 (Manually graded) ⭐⭐
-- ### 연습문제(별 2개): smallest_1 (수동 채점) ⭐⭐

--  What is the *smallest* type `τ` (if one exists) that makes the
--  following assertion true?
-- 다음 명제를 참으로 만드는 가장 작은 타입 `τ`가 있다면 무엇인가?
--
--      ∃ σ t,
--        ∅ ⊢ (λX:τ. X X) t ⦂ σ

--  ### Exercise (2 stars): smallest_2 (Manually graded) ⭐⭐
-- ### 연습문제(별 2개): smallest_2 (수동 채점) ⭐⭐

--  What is the *smallest* type `τ` that makes the following assertion
--  true?
-- 다음 명제를 참으로 만드는 가장 작은 타입 `τ`는 무엇인가?
--
--      ∅ ⊢ (λX:⊤. X) ((λZ:A. Z), (λZ:B. Z)) ⦂ τ

--  ### Exercise (3 stars): count_supertypes (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): count_supertypes (선택) ⭐⭐⭐

--  How many supertypes does the record type `{x:A, y:C→C}` have? That is,
--  how many different types `τ` are there such that `{x:A, y:C→C} <: τ`?
--  (We consider two types to be different if they are written differently,
--  even if each is a subtype of the other. For example, `{x:A,y:B}` and
--  `{y:B,x:A}` are different.)
-- 레코드 타입 `{x:A, y:C→C}`의 상위타입은 몇 개인가? 즉 `{x:A, y:C→C} <: τ`인 서로 다른 타입 `τ`의
-- 개수를 구하자. 서로가 서로의 부분타입이더라도 표기가 다르면 다른 타입으로 센다. 예를 들어
-- `{x:A,y:B}`와 `{y:B,x:A}`는 다르다.

--  ### Exercise (2 stars): pair_permutation (Manually graded) ⭐⭐
-- ### 연습문제(별 2개): pair_permutation (수동 채점) ⭐⭐

--  The subtyping rule for product types
-- 곱 타입의 부분타입 규칙은
--
--         σ₁ <: τ₁
--         σ₂ <: τ₂
--      --------------  (prod)
--      σ₁*σ₂ <: τ₁*τ₂
--
--  intuitively corresponds to the "depth" subtyping rule for records.
--  Extending the analogy, we might consider adding a "permutation" rule
-- 직관적으로 레코드의 깊이 부분타입 규칙에 대응한다. 이 비유를 확장해 다음과 같은 순열 규칙을
--
--      --------------
--      τ₁*τ₂ <: τ₂*τ₁
--
--  for products. Is this a good idea? Briefly explain why or why not.
-- 곱 타입에도 추가하는 것을 생각해 볼 수 있다. 좋은 생각일까? 그 이유를 간단히 설명하자.

--  ## Formal Definitions
-- ## 형식적 정의

namespace StlcSub

open scoped MyGetElem

--  Most of the definitions needed to formalize what we've discussed above
--  — in particular, the syntax and operational semantics of the language —
--  are identical to what we saw in the last chapter. We just need to
--  extend the typing relation with the subsumption rule and add a new
--  `inductive` definition for the subtyping relation. Let's first do the
--  identical bits.
-- 앞에서 설명한 내용을 형식화하는 데 필요한 정의는 대부분 지난 장과 같다. 특히 언어의 구문과 연산
-- 의미론은 그대로다. 타입 부여 관계에 포섭 규칙을 추가하고 부분타입 관계를 `inductive`로 새로
-- 정의하면 된다. 먼저 달라지지 않은 부분부터 살펴보자.
--
--  We include products in the syntax of types and terms, but not, for the
--  moment, anywhere else; the `products` exercise below will ask you to
--  extend the definitions of the value relation, operational semantics,
--  subtyping relation, and typing relation and to extend the proofs of
--  progress and preservation to fully support products.
-- 지금은 곱을 타입과 항의 구문에만 넣고 나머지 정의에서는 제외한다. 아래의 `products` 연습문제에서
-- 값 관계, 연산 의미론, 부분타입 관계, 타입 부여 관계와 진행성·보존성 증명까지 확장하여 곱을
-- 온전히 지원하게 된다.

--  ### Core Definitions
-- ### 핵심 정의

--  #### Syntax
-- #### 구문

--  In the rest of the chapter, we formalize just base types, booleans,
--  arrow types, `Unit`, and `⊤`, omitting record types and leaving product
--  types as an exercise. For the sake of more interesting examples, we'll
--  add an arbitrary set of base types like `String`, `Float`, etc. (Since
--  they are just for examples, we won't bother adding any operations over
--  these base types, but we could easily do so.)
-- 이 장의 나머지 부분에서는 기본 타입, 불리언, 함수 타입, `Unit`, `⊤`만 형식화한다. 레코드는
-- 생략하고 곱 타입은 연습문제로 남긴다. 예제를 다양하게 만들기 위해 `String`, `Float` 같은 기본
-- 타입의 집합도 임의로 추가한다. 예제용이므로 이 타입에 대한 연산을 별도로 정의하지 않지만
-- 원한다면 쉽게 추가할 수 있다.

inductive Ty : Type where
  | top   : Ty
  | bool  : Ty
  | base  : String → Ty
  | arrow : Ty → Ty → Ty
  | unit  : Ty
  | prod : Ty → Ty → Ty

inductive Tm : Type where
  | var : String → Tm
  | app : Tm → Tm → Tm
  | abs : String → Ty → Tm → Tm
  | tru : Tm
  | fls : Tm
  | ite : Tm → Tm → Tm → Tm
  | unit : Tm
  | pair : Tm → Tm → Tm
  | fst : Tm → Tm
  | snd : Tm → Tm

--  This language uses the shared `<{ ... }>` notation from Stlc. Capital
--  Latin identifiers in term positions are `Tm` variables. In type
--  positions, `Bool` and `Unit` name the distinguished types above, while
--  other capital Latin identifiers, such as `A`, `Int`, or `String`, name
--  base types in `Ty`. Lowercase and Greek identifiers refer directly to
--  in-scope Lean variables, while arbitrary Lean expressions require `~`
--  antiquotation.
-- 이 언어에서는 Stlc와 같은 `<{ ... }>` 표기를 쓴다. 항의 위치에 오는 라틴 대문자 식별자는 `Tm`
-- 변수다. 타입 위치에서는 `Bool`과 `Unit`이 앞서 정의한 지정 타입이고, `A`, `Int`, `String`처럼
-- 다른 라틴 대문자 식별자는 `Ty`의 기본 타입이다. 소문자와 그리스 문자 식별자는 현재 범위의 Lean
-- 변수를 직접 가리킨다. 임의의 Lean 식을 넣을 때는 `~`로 역인용해야 한다.

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation)
-- 다음 표기법의 세부 구현은 건너뛰어도 된다.
scoped syntax:50 stlcTy:51 " × " stlcTy:50 : stlcTy
scoped syntax:max " ⊤ " : stlcTy
scoped syntax:50 "if " stlcTm:51 " then " stlcTm:50
  " else " stlcTm:50 : stlcTm
scoped syntax:max " ( " stlcTm:60 " , " stlcTm:60 " ) " : stlcTm

namespace Elab

open StlcCommon
open Lean Meta Elab Term

def language : Language where
  tyType := ``Ty
  tmType := ``Tm
  arrowCtor := ``Ty.arrow
  varCtor := ``Tm.var
  appCtor := ``Tm.app
  absCtor := ``Tm.abs
  -- defined later
-- 뒤에서 정의한다.
  subst := `StlcSub.subst
  hasType := `StlcSub.HasType

def subTyHandler : TyElabHandler :=
  fun recur k T => do
    match T with
    | `(stlcTy| ⊤) => do
        return mkConst ``Ty.top
    | `(stlcTy| Bool) => do
        return mkConst ``Ty.bool
    | `(stlcTy| Unit) => do
        return mkConst ``Ty.unit
    | `(stlcTy| $T₁:stlcTy × $T₂:stlcTy) => do
        let T₁ ← recur T₁
        let T₂ ← recur T₂
        return mkApp2 (mkConst ``Ty.prod) T₁ T₂
    | _ => k T

/--
Make unresolved type identifiers "base types".
This must run after `commonTyHandler`
so a Lean variable `τ : Ty` is implicitly antiquoted first.

해석되지 않은 타입 식별자는 기본 타입으로 처리한다. 범위 안의 Lean 변수 `τ : Ty`에 암묵적
역인용이 먼저 적용되어야 하므로 이 처리는 `commonTyHandler` 다음에 실행한다.
-/

def baseTyHandler : TyElabHandler :=
  fun _recur k T => do
    match T with
    | `(stlcTy| $id:ident) => do
        match classifyIdent? id with
        | some (.object, name) =>
          return mkApp (mkConst ``Ty.base) (mkStrLit name)
        | _ => k T
    | _ => k T

def tyHandlers : TyElabHandler :=
  subTyHandler.orElse
    ((commonTyHandler language).orElse baseTyHandler)

partial def elabTy : TyElab :=
  tyHandlers elabTy <| unsupportedTy language

def subTmHandler : TmElabHandler :=
  fun recur k Γ free t => do
    match t with
    | `(stlcTm| true) =>
        return (mkConst ``Tm.tru, free)
    | `(stlcTm| false) =>
        return (mkConst ``Tm.fls, free)
    | `(stlcTm| Bool) =>
        throwError "`Bool` is not a valid term."
    | `(stlcTm| Unit) =>
        throwError "`Unit` is not a valid term."
    | `(stlcTm| if $c:stlcTm then $t:stlcTm else $e:stlcTm) => do
        let (c, free) ← recur Γ free c
        let (t, free) ← recur Γ free t
        let (e, free) ← recur Γ free e
        return (mkApp3 (mkConst ``Tm.ite) c t e, free)
    | `(stlcTm| unit) =>
        return (mkConst ``Tm.unit, free)
    | `(stlcTm| ($t₁:stlcTm, $t₂:stlcTm)) => do
        let (t₁, free) ← recur Γ free t₁
        let (t₂, free) ← recur Γ free t₂
        return (mkApp2 (mkConst ``Tm.pair) t₁ t₂, free)
    | `(stlcTm| fst $t:stlcTm) => do
        let (t, free) ← recur Γ free t
        return (mkApp (mkConst ``Tm.fst) t, free)
    | `(stlcTm| snd $t:stlcTm) => do
        let (t, free) ← recur Γ free t
        return (mkApp (mkConst ``Tm.snd) t, free)
    | _ => k Γ free t

def tmHandlers : TmElabHandler :=
  subTmHandler.orElse (commonTmHandler language elabTy)

partial def elabTm : TmElab := tmHandlers elabTm unsupportedTm

def elabCtx : CtxElab :=
  elabCtxCommon language elabTy

@[scoped term_elab StlcCommon.bracket]
def elabBracket : TermElab :=
  fun stx expectedType? => do
    let `(<{ $q:stlcQuoted }>) := stx
      | throwUnsupportedSyntax
    elabQuoted language elabTy elabTm elabCtx q expectedType?

end Elab

open scoped Elab

namespace Delab

open StlcCommon Elab Delab
open Lean PrettyPrinter Delaborator

@[app_unexpander Ty.top]
private def Ty.unexpandTop : Unexpander
  | _ => `(<{ ⊤ }>)

@[app_unexpander Ty.bool]
private def Ty.unexpandBool : Unexpander
  | stx => do
      let Bool := mkObjectIdentFrom stx "Bool"
      let T ← `(stlcTy| $Bool:ident)
      `(<{ $T:stlcTy }>)

@[app_unexpander Ty.unit]
private def Ty.unexpandUnit : Unexpander
  | stx => do
      let Unit := mkObjectIdentFrom stx "Unit"
      let T ← `(stlcTy| $Unit:ident)
      `(<{ $T:stlcTy }>)

@[app_unexpander Ty.arrow]
private def Ty.unexpandArrow : Unexpander := Delab.unexpandArrow

@[app_unexpander Ty.prod]
private def Ty.unexpandProd : Unexpander
  | `($_ $T₁ $T₂) => do
      let T₁' := getTy T₁
      let T₂' := getTy T₂
      `(<{ $T₁':stlcTy × $T₂':stlcTy }>)
  | _ => throw ()

private def reservedTyNames : String → Bool
  | "Bool" | "Unit" => true
  | _ => false

@[app_unexpander Ty.base]
private def Ty.unexpandBase : Unexpander
  | stx@`($_ $s:str) => do
      let name := s.getString
      let id := mkObjectIdentFrom stx name
      match classifyIdent? id, reservedTyNames name with
      | some (.object, _), false =>
          let T ← `(stlcTy| $id:ident)
          `(<{ $T:stlcTy }>)
      | _, _ => throw ()
  | _ => throw ()

private def reservedTmNames : String → Bool
  | "true" | "false" | "Bool"
  | "Unit" | "unit" | "fst"
  | "snd" => true
  | _ => false

@[app_unexpander Tm.var]
private def Tm.unexpandVar : Unexpander :=
  Delab.unexpandVar reservedTmNames ``Tm.var

@[app_delab Tm.var]
private def Tm.delabVar : Delab := Delab.delabVar ``Tm.var

@[app_unexpander Tm.app]
private def Tm.unexpandApp : Unexpander := Delab.unexpandApp

@[app_unexpander Tm.abs]
private def Tm.unexpandAbs : Unexpander := Delab.unexpandAbs

@[app_unexpander Tm.tru]
private def Tm.unexpandTru : Unexpander
  | stx => do
      let tru := mkObjectIdentFrom stx "true"
      let t ← `(stlcTm| $tru:ident)
      `(<{ $t:stlcTm }>)

@[app_unexpander Tm.fls]
private def Tm.unexpandFls : Unexpander
  | stx => do
      let fls := mkObjectIdentFrom stx "false"
      let t ← `(stlcTm| $fls:ident)
      `(<{ $t:stlcTm }>)

@[app_unexpander Tm.ite]
private def Tm.unexpandIte : Unexpander
  | `($_ $c $t $e) => do
      let c' := getTm c
      let t' := getTm t
      let e' := getTm e
      `(<{if $c':stlcTm then $t':stlcTm else $e':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.unit]
private def Tm.unexpandUnit : Unexpander
  | stx => do
      let unit := mkObjectIdentFrom stx "unit"
      let t ← `(stlcTm| $unit:ident)
      `(<{ $t:stlcTm }>)

@[app_unexpander Tm.pair]
private def Tm.unexpandPair : Unexpander
  | `($_ $t₁ $t₂) => do
      let t₁' := getTm t₁
      let t₂' := getTm t₂
      `(<{ ($t₁':stlcTm, $t₂':stlcTm) }>)
  | _ => throw ()

@[app_unexpander Tm.fst]
private def Tm.unexpandFst : Unexpander
  | stx@`($_ $t) => do
      let fst := mkObjectIdentFrom stx "fst"
      let t' := getTm t
      `(<{ $fst:ident $t':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.snd]
private def Tm.unexpandSnd : Unexpander
  | stx@`($_ $t) => do
      let snd := mkObjectIdentFrom stx "snd"
      let t' := getTm t
      `(<{ $snd:ident $t':stlcTm }>)
  | _ => throw ()

end Delab
--  END DETAILS
-- 세부 설명 끝

--  #### Substitution
-- #### 치환

--  The definition of substitution remains exactly the same as for the pure
--  STLC.
-- 치환의 정의는 순수 STLC에서와 정확히 같다.

def subst (x : String) (s : Tm) (t : Tm) : Tm :=
  match t with
  -- pure STLC
-- 순수 STLC
  | .var y =>
      if x = y then s else t
  | .abs y τ t₁ =>
      if x = y then t else <{ λ y : τ . [x := s] t₁ }>
  | .app t₁ t₂ =>
      <{ ([x := s] t₁) ([x := s] t₂) }>
  -- unit
-- 단위 타입
  | .unit => <{ unit }>
  -- bools
-- 불리언
  | .tru => <{ true }>
  | .fls => <{ false }>
  | .ite t₁ t₂ t₃ =>
      <{ if [x := s] t₁ then [x := s] t₂ else [x := s] t₃ }>

  -- Complete the following cases when you do the `products` exercise
-- `products` 연습문제를 풀 때 다음 경우들을 완성하자.
  | .pair t₁ t₂ =>
      sorry
  | .fst t =>
      sorry
  | .snd t =>
      sorry

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding)
-- 다음 표기법의 내부 구현은 건너뛰어도 된다.
open Lean PrettyPrinter in
@[app_unexpander subst]
def unexpandSubst : Unexpander := StlcCommon.Delab.unexpandSubst
--  END DETAILS
-- 세부 설명 끝

--  #### Reduction
-- #### 축약

--  Likewise the definitions of `IsValue` and `Step`.
-- `IsValue`와 `Step`의 정의도 마찬가지다.

inductive Tm.IsValue : Tm → Prop where
  | abs (x : String) (τ₂ : Ty) (t₁ : Tm) :
      IsValue <{λ x : τ₂ . t₁}>
  | tru :
      IsValue <{true}>
  | fls :
      IsValue <{false}>
  | unit :
      IsValue <{unit}>

-- Fill in more rules when you do the `products` exercise
-- `products` 연습문제를 풀 때 규칙을 더 추가하자.
--  FILL IN HERE

attribute [StlcSubEval] Tm.IsValue.abs Tm.IsValue.tru Tm.IsValue.fls
    Tm.IsValue.unit

section
set_option hygiene false in
local notation:40 t:41 " ⟶ " t':41 => Step t t'

inductive Step : Tm → Tm → Prop where
  -- pure STLC
-- 순수 STLC
  | appAbs (x : String) (τ₂ : Ty) (t₁ v₂ : Tm) :
      v₂.IsValue →
       <{(λ x : τ₂ . t₁) v₂}> ⟶ <{ [x := v₂] t₁ }>
  | app₁ (t₁ t₁' t₂ : Tm) :
      t₁ ⟶ t₁' →
      <{t₁ t₂}> ⟶ <{t₁' t₂}>
  | app₂ (v₁ t₂ t₂' : Tm) :
      v₁.IsValue →
      t₂ ⟶ t₂' →
      <{v₁ t₂}> ⟶ <{v₁ t₂'}>
  -- booleans
-- 불리언
  | ifStep (t₁ t₁' t₂ t₃ : Tm) (h : t₁ ⟶ t₁') :
      <{ if t₁ then t₂ else t₃ }> ⟶ <{ if t₁' then t₂ else t₃ }>
  | ifTrue (t₂ t₃ : Tm) :
      <{ if true then t₂ else t₃ }> ⟶ t₂
  | ifFalse (t₂ t₃ : Tm) :
      <{ if false then t₂ else t₃ }> ⟶ t₃

  -- Fill in more rules when you do the `products` exercise later
-- 나중에 `products` 연습문제를 풀 때 규칙을 더 추가하자.
  --  FILL IN HERE
end

scoped notation:40 t:41 " ⟶ " t':41 => Step t t'
scoped notation:40 t:41 " ⟶* " t':41 => Multi Step t t'

-- Be sure to add your constructors for pairs to this list
-- 쌍에 대해 추가한 생성자들을 이 목록에 넣자.
attribute [StlcSubEval] Step.appAbs Step.app₁ Step.app₂
    Step.ifStep Step.ifTrue Step.ifFalse
--  FILL IN HERE

--  ### Subtyping
-- ### 부분타입

--  Now we come to the interesting part. We begin by defining the subtyping
--  relation and developing some of its important technical properties.
-- 이제 부분타입 관계를 정의하고 증명에 필요한 주요 성질들을 살펴보자.
--
--  The definition of subtyping is just what we sketched in the motivating
--  discussion.
-- 부분타입의 정의는 앞서 예제를 통해 설명한 그대로다.

section
set_option hygiene false in
local notation:40 τ:41 " <: " τ':41 => Subtype τ τ'

inductive Subtype : Ty → Ty → Prop where
  | refl {τ : Ty} :
      τ <: τ
  | trans {σ υ τ: Ty}
      (h₁ : σ <: υ)
      (h₂ : υ <: τ) :
      σ <: τ
  | top {σ : Ty} :
      σ <: <{ ⊤ }>
  | arrow { σ₁ σ₂ τ₁ τ₂ : Ty}
      (h₁ : τ₁ <: σ₁)
      (h₂ : σ₂ <: τ₂) :
      <{ σ₁ → σ₂ }> <: <{ τ₁ → τ₂ }>

-- Fill in more rules when you do the `products` exercise
-- `products` 연습문제를 풀 때 규칙을 더 추가하자.
--  FILL IN HERE
end

scoped notation:40 τ:41 " <: " τ':41 => Subtype τ τ'

attribute [StlcSubTyping] Subtype.refl Subtype.trans Subtype.top
    Subtype.arrow
--  FILL IN HERE

--  Note that we don't need any special rules for base types (`Bool` and
--  `Base`): they are automatically subtypes of themselves (by `refl`) and
--  `⊤` (by `top`), and that's all we want.
-- 기본 타입(`Bool`과 `Base`)에는 특별한 규칙이 필요 없다. `refl`에 따라 자기 자신의 부분타입이고
-- `top`에 따라 `⊤`의 부분타입인데, 이것으로 충분하다.

namespace Examples

example : <{ C → Bool }> <: <{ C → ⊤ }> := by
  solve_by_elim using StlcSubTyping

--  Note that, because the `Subtype` rules are not "syntax directed" (e.g.,
--  given a goal of the form `⊤ <: ⊤`, you could apply the `top` rule, the
--  `refl` rule, the `trans` rule), we have to use `solve_by_elim` here
--  instead of `apply_rules`.
-- `Subtype` 규칙은 구문만으로 적용할 규칙이 정해지지 않는다. 예를 들어 목표가 `⊤ <: ⊤`이면 `top`,
-- `refl`, `trans`를 모두 적용할 수 있다. 따라서 여기서는 `apply_rules` 대신 `solve_by_elim`을
-- 사용한다.

--  ### Exercise (2 stars): subtyping_judgements (Optional) ⭐⭐
-- ### 연습문제(별 2개): subtyping_judgements (선택) ⭐⭐

--  Leave this exercise until after you have finished adding product types
--  to the language — see exercise `products` — at least up to this point
--  in the file.
-- 적어도 파일의 이 지점까지는 `products` 연습문제에 따라 언어에 곱 타입을 추가한 뒤 이 문제를
-- 풀자.
--
--  Recall that, in chapter MoreStlc, the optional section "Encoding
--  Records" describes how records can be encoded as pairs. Using this
--  encoding, define pair types representing the following record types:
-- MoreStlc 장의 선택 절 ‘레코드 인코딩’에서는 레코드를 쌍으로 표현하는 방법을 다뤘다. 이
-- 인코딩으로 다음 레코드 타입에 해당하는 쌍 타입들을 정의하자.
--
--      Person := { name : String }
--      Student := { name : String ; gpa : Float }
--      Employee := { name : String ; ssn : Integer }

def person : Ty := sorry
def student : Ty := sorry
def employee : Ty := sorry

--  Now use the definition of the subtype relation to prove the following:
-- 이제 부분타입 관계의 정의를 사용해 다음을 증명하자.

example : student <: person := by
  sorry

example : employee <: person := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  The following facts are mostly easy to prove in Lean. To get full
--  benefit from the exercises, make sure you also understand how to prove
--  them on paper!
-- 다음 성질은 대부분 Lean으로 쉽게 증명할 수 있다. 연습의 효과를 충분히 얻으려면 종이 위에서도
-- 증명할 수 있는지 확인하자.

--  ### Exercise (1 star): subtyping_example_1 (Optional) ⭐
-- ### 연습문제(별 1개): subtyping_example_1 (선택) ⭐

example : <{ ⊤ → student }> <:  <{ (C → C) → person }> := by
  sorry

--  ### Exercise (1 star): subtyping_example_2 (Optional) ⭐
-- ### 연습문제(별 1개): subtyping_example_2 (선택) ⭐

example : <{ ⊤ → person }> <: <{ person → ⊤ }> := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

end Examples

--  ### Typing
-- ### 타입 부여

--  The only change to the typing relation is the addition of the rule of
--  subsumption, `sub`.
-- 타입 부여 관계에서 달라진 것은 포섭 규칙 `sub`가 추가된 것뿐이다.

abbrev Context := PartialMap String Ty

inductive HasType : Context → Tm → Ty → Prop where
  -- pure STLC
-- 순수 STLC
  | var (Γ : Context) (x : String) (τ₁ : Ty) (h : Γ[x] = some τ₁) :
      <{ Γ ⊢ ~(Tm.var x) ⦂ τ₁ }>
  | abs (Γ : Context) (x : String) (τ₁ τ₂ : Ty) (t₁ : Tm)
      (h : <{ x ↦ τ₂ ; Γ ⊢ t₁ ⦂ τ₁ }>) :
      <{ Γ ⊢ λ x : τ₂ . t₁ ⦂ τ₂ → τ₁ }>
  | app (Γ : Context) (τ₁ τ₂ : Ty) (t₁ t₂ : Tm)
      (h₁ : <{ Γ ⊢ t₁ ⦂ τ₂ → τ₁ }>) (h₂ : <{ Γ ⊢ t₂ ⦂ τ₂ }>) :
      <{ Γ ⊢ t₁ t₂ ⦂ τ₁ }>
  -- booleans
-- 불리언
  | tru (Γ : Context) :
      <{ Γ ⊢ true ⦂ Bool }>
  | fls (Γ : Context) :
      <{ Γ ⊢ false ⦂ Bool }>
  | ite (Γ : Context) (t₁ t₂ t₃ : Tm) (τ : Ty)
      (h₁ : <{ Γ ⊢ t₁ ⦂ Bool }>) (h₂ : <{ Γ ⊢ t₂ ⦂ τ }>)
      (h₃ : <{ Γ ⊢ t₃ ⦂ τ }>) :
      <{ Γ ⊢ if t₁ then t₂ else t₃ ⦂ τ }>
  -- unit
-- 단위 타입
  | unit (Γ : Context) :
      <{ Γ ⊢ unit ⦂ Unit }>
  -- subsumption
-- 포섭
  | sub (Γ : Context) (t₁ : Tm) (τ₁ τ₂ : Ty)
      (ht : <{ Γ ⊢ t₁ ⦂ τ₁ }>)
      (hs : τ₁ <: τ₂) :
      <{ Γ ⊢ t₁ ⦂ τ₂ }>

  -- Fill in more rules when you do the `products` exercise later
-- 나중에 `products` 연습문제를 풀 때 규칙을 더 추가하자.
  --  FILL IN HERE

-- Make sure to add your constructors here
-- 여기에도 새로 정의한 생성자를 추가해야 한다.
attribute [StlcSubTyping] HasType.var HasType.abs HasType.app
    HasType.ite HasType.tru HasType.fls HasType.unit
--  FILL IN HERE

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding)
-- 다음 표기법의 내부 구현은 건너뛰어도 된다.
open Lean PrettyPrinter in
@[app_unexpander HasType]
def HasType.unexpand : Unexpander := StlcCommon.Delab.unexpandHasType
--  END DETAILS
-- 세부 설명 끝

--  We deliberately exclude `HasType.sub` from the list of constructors
--  with the `StlcSubTyping`. Like the `Subtype` rules above, `HasType.sub`
--  is not syntax-directed — it applies to a term `t₁` regardless of that
--  term's shape, and asks us to invent an intermediate type `τ₁` — so
--  including it would make `apply_rules`'s search loop.
--  `apply_rules using StlcSubTyping` will search for derivations without
--  using the subtyping rule; if you want to make use of it in a derivation
--  you will need to do so yourself.
-- `StlcSubTyping`의 생성자 목록에서는 의도적으로 `HasType.sub`를 제외한다. 앞의 `Subtype`
-- 규칙들처럼 `HasType.sub`도 항 `t₁`의 모양과 상관없이 적용할 수 있고 중간 타입 `τ₁`을 새로 찾아야
-- 하므로 목록에 넣으면 `apply_rules`의 탐색이 무한히 반복될 수 있다.
-- `apply_rules using StlcSubTyping`은 부분타입 규칙을 쓰지 않고 유도를 찾는다. 유도에 그 규칙이
-- 필요하면 직접 적용하자.

namespace Examples

--  Do the following exercises after you have added product types to the
--  language. For each informal typing judgement, write it as a formal
--  statement in Lean and prove it.
-- 언어에 곱 타입을 추가한 뒤 다음 문제를 풀자. 각 비형식적 타입 판단을 Lean의 형식 명제로 옮겨
-- 증명하자.

--  ### Exercise (1 star): typing_example_0 (Optional) ⭐
-- ### 연습문제(별 1개): typing_example_0 (선택) ⭐

--      ∅ ⊢ ((λZ:A. Z), (λZ:B. Z)) ⦂ (A→A × B→B)

--  ### Exercise (2 stars): typing_example_1 (Optional) ⭐⭐
-- ### 연습문제(별 2개): typing_example_1 (선택) ⭐⭐

--      ∅ ⊢ (λX:(⊤ × B→B). snd X) ((λZ:A. Z), (λZ:B. Z)) ⦂ B→B

--  ### Exercise (2 stars): typing_example_2 (Optional) ⭐⭐
-- ### 연습문제(별 2개): typing_example_2 (선택) ⭐⭐

--      ∅ ⊢ (λZ:(C→C)→(⊤ × B→B). snd (Z (λX:C. X))) (λZ:C→C. ((λZ:A. Z), (λZ:B. Z))) ⦂ B→B

--  (End of exercise)
-- (연습문제 끝)

end Examples

--  ## Properties
-- ## 성질

--  The fundamental properties of the system that we want to check are the
--  same as always: progress and preservation. However, their proofs do
--  become a little bit more involved.
-- 확인할 기본 성질은 언제나처럼 진행성과 보존성이다. 다만 증명은 조금 더 복잡해진다.

--  ### Inversion Lemmas for Subtyping
-- ### 부분타입에 대한 역전 보조정리

--  Before we look at the properties of the typing relation, we need to
--  establish a couple of critical structural properties of the subtype
--  relation:
-- 타입 부여 관계의 성질을 다루기 전에 부분타입 관계의 중요한 구조적 성질 두 가지를 증명하자.
--  - `Bool` is the only subtype of `Bool`, and
-- - `Bool`의 유일한 부분타입은 `Bool`이다.
--  - every subtype of an arrow type is itself an arrow type.
-- - 함수 타입의 모든 부분타입은 그 자체가 함수 타입이다.
--
--  These are called *inversion lemmas* because they play a similar role in
--  proofs as the `inversion` tactic: given a hypothesis that there exists
--  a derivation of some subtyping statement `σ <: τ` and some constraints
--  on the shape of `σ` and/or `τ`, each inversion lemma reasons about what
--  this derivation must look like to tell us something further about the
--  shapes of `σ` and `τ` and the existence of subtype relations between
--  their parts.
-- 이들을 역전 보조정리라고 하는 까닭은 증명에서 `inversion` 전술과 비슷한 역할을 하기 때문이다.
-- 어떤 부분타입 판단 `σ <: τ`의 유도가 존재하고 `σ` 또는 `τ`의 모양에 제약이 있다면, 역전
-- 보조정리는 가능한 유도의 형태를 따져 `σ`와 `τ`의 구조나 각 부분 사이의 부분타입 관계에 관한
-- 정보를 더 얻어 준다.

--  ### Exercise (2 stars): sub_inversion_bool (Optional) ⭐⭐
-- ### 연습문제(별 2개): sub_inversion_bool (선택) ⭐⭐

theorem sub_inversion_bool (τ : Ty)
    (h : τ <: <{ Bool }>) : τ = Ty.bool := by
  sorry

--  ### Exercise (3 stars): sub_inversion_arrow ⭐⭐⭐
-- ### 연습문제(별 3개): sub_inversion_arrow ⭐⭐⭐

theorem sub_inversion_arrow {σ τ₁ τ₂ : Ty} (h : σ <: <{ τ₁ → τ₂ }>) :
    ∃ σ₁ σ₂, σ = <{ σ₁ → σ₂ }> ∧ τ₁ <: σ₁ ∧ σ₂ <: τ₂ := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  There are additional *inversion lemmas* for the other types:
-- 다른 타입에 대해서도 역전 보조정리가 있다.
--  - `Unit` is the only subtype of `Unit`, and
-- - `Unit`의 유일한 부분타입은 `Unit`이다.
--  - `Base n` is the only subtype of `Base n`, and
-- - `Base n`의 유일한 부분타입은 `Base n`이다.
--  - `⊤` is the only supertype of `⊤`.
-- - `⊤`의 유일한 상위타입은 `⊤`이다.

--  ### Exercise (2 stars): sub_inversion_unit (Optional) ⭐⭐
-- ### 연습문제(별 2개): sub_inversion_unit (선택) ⭐⭐

theorem sub_inversion_unit {τ : Ty}
    (h : τ <: <{ Unit }>) : τ = Ty.unit := by
  sorry

--  ### Exercise (2 stars): sub_inversion_base (Optional) ⭐⭐
-- ### 연습문제(별 2개): sub_inversion_base (선택) ⭐⭐

theorem sub_inversion_base {τ : Ty} {s : String}
    (h : τ <: Ty.base s) : τ = Ty.base s := by
  sorry

--  ### Exercise (2 stars): sub_inversion_top (Optional) ⭐⭐
-- ### 연습문제(별 2개): sub_inversion_top (선택) ⭐⭐

theorem sub_inversion_top {τ : Ty}
    (h : Ty.top <: τ) : τ = Ty.top := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  When you do the `products` exercise, add your inversion lemma for
--  products here:
-- `products` 연습문제를 풀 때 곱에 대한 역전 보조정리를 여기에 추가하자.

--  FILL IN HERE

--  ### Canonical Forms
-- ### 표준형

--  The proof of the progress theorem — that a well-typed non-value can
--  always take a step — doesn't need to change too much: we just need one
--  small refinement. When we're considering the case where the term in
--  question is an application `t₁ t₂` where both `t₁` and `t₂` are values,
--  we need to know that `t₁` has the *form* of a lambda-abstraction, so
--  that we can apply the `abs` reduction rule. In the ordinary STLC, this
--  is obvious: we know that `t₁` has a function type `τ₁₁→τ₁₂`, and there
--  is only one rule that can be used to give a function type to a value —
--  rule `abs` — and the form of the conclusion of this rule forces `t₁` to
--  be an abstraction.
-- 타입이 올바르고 아직 값이 아닌 항은 항상 한 단계 진행할 수 있다는 진행성 정리의 증명에는 작은
-- 수정 하나가 필요하다. 적용 `t₁ t₂`에서 `t₁`과 `t₂`가 모두 값이라면 `abs` 축약 규칙을 적용하기
-- 위해 `t₁`이 람다 추상 형태임을 알아야 한다. 보통의 STLC에서는 자명하다. `t₁`의 타입은 `τ₁₁→τ₁₂`이고
-- 값에 함수 타입을 부여하는 유일한 규칙은 `abs`다. 이 규칙의 결론을 보면 `t₁`은 추상일 수밖에
-- 없다.
--
--  In the STLC with subtyping, this reasoning doesn't quite work because
--  there's another rule that can be used to show that a value has a
--  function type: subsumption. Fortunately, this possibility doesn't
--  change things much: if the last rule used to show `Γ ⊢ t₁ ⦂ τ₁₁→τ₁₂` is
--  subsumption, then there is some *sub*-derivation whose subject is also
--  `t₁`, and we can reason by induction until we finally bottom out at a
--  use of `abs`.
-- 부분타입을 갖춘 STLC에서는 값이 함수 타입임을 보이는 다른 규칙, 곧 포섭이 있어서 같은 논증을
-- 곧바로 쓸 수 없다. 그래도 큰 차이는 없다. `Γ ⊢ t₁ ⦂ τ₁₁→τ₁₂`를 유도한 마지막 규칙이 포섭이라면
-- 같은 `t₁`에 관한 하위 유도가 있다. 귀납적으로 이 유도를 거슬러 올라가면 결국 `abs`에 도달한다.
--
--  This bit of reasoning is packaged up in the following lemma, which
--  tells us the possible "canonical forms" (i.e., values) of function
--  type.
-- 이 논증을 다음 보조정리로 묶는다. 함수 타입의 값이 어떤 표준형을 취할 수 있는지를 말해 주는
-- 정리다.

--  ### Exercise (3 stars): canonical_forms_of_arrow_types (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): canonical_forms_of_arrow_types (선택) ⭐⭐⭐

theorem canonical_forms_of_arrow_types {Γ : Context} {t : Tm}
    {τ₁ τ₂ : Ty} (ht : <{ Γ ⊢ t ⦂ τ₁ → τ₂ }>) (hv : t.IsValue) :
    ∃ x σ₁ t₂, t = <{λ x : σ₁ . t₂}> := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  Similarly, the canonical forms of type `Bool` are the constants `tru`
--  and `fls`
-- 마찬가지로 `Bool` 타입의 표준형은 상수 `tru`와 `fls`다.

theorem canonical_forms_of_bool {Γ : Context} {t : Tm}
    (ht : <{ Γ ⊢ t ⦂ Bool }>) (hv : t.IsValue) :
    t = <{ true }> ∨ t = <{ false }> := by

  generalize heq : Ty.bool = τ at ht
  induction ht with (subst_vars; first | trivial | try lia)
  | sub Γ t₁ τ₁ τ₂ ht hs ih =>
    apply sub_inversion_bool at hs; subst_vars
    apply ih hv
    rfl

--  When you do the `products` exercise, add your canonical forms lemma for
--  products here:
-- `products` 연습문제를 풀 때 곱의 표준형 보조정리를 여기에 추가하자.

--  FILL IN HERE

--  ### Progress
-- ### 진행성

--  The proof of progress now proceeds just like the one for the pure STLC,
--  except that in several places we invoke canonical forms lemmas...
-- 이제 몇 군데에서 표준형 보조정리를 사용하는 것만 빼면 순수 STLC와 같은 방식으로 진행성을 증명할
-- 수 있다.
--
--  *Theorem* (Progress): For any term `t` and type `τ`, if `∅ ⊢ t ⦂ τ`
--  then `t` is a value or `t ⟶ t'` for some term `t'`.
-- 정리(진행성). 임의의 항 `t`와 타입 `τ`에 대해 `∅ ⊢ t ⦂ τ`이면 `t`는 값이거나 어떤 항 `t'`에 대해
-- `t ⟶ t'`이다.
--
--  *Proof*: Let `t` and `τ` be given, with `∅ ⊢ t ⦂ τ`. Proceed by
--  induction on the typing derivation.
-- 증명. `∅ ⊢ t ⦂ τ`인 `t`와 `τ`가 주어졌다고 하자. 타입 부여 유도에 귀납법을 적용한다.
--
--  The cases for `abs`, `unit`, `tru` and `fls` are immediate because
--  abstractions, `unit`, `true`, and `false` are already values. The `var`
--  case is vacuous because variables cannot be typed in the empty context.
--  The remaining cases are more interesting:
-- 추상과 `unit`, `true`, `false`는 이미 값이므로 `abs`, `unit`, `tru`, `fls`인 경우는 바로
-- 성립한다. 빈 문맥에서는 변수에 타입을 부여할 수 없어 `var`인 경우도 없다. 나머지 경우를
-- 살펴보자.
--  - If the last step in the typing derivation uses rule `app`, then there
--    are terms `t₁` `t₂` and types `τ₁` and `τ₂` such that `t = t₁ t₂`,
--    `τ = τ₂`, `∅ ⊢ t₁ ⦂ τ₁ → τ₂`, and `∅ ⊢ t₂ ⦂ τ₁`. Moreover, by the
--    induction hypothesis, either `t₁` is a value or it steps, and either
--    `t₂` is a value or it steps. There are three possibilities to
--    consider:
-- - 마지막 규칙이 `app`이면 항 `t₁`, `t₂`와 타입 `τ₁`, `τ₂`가 존재해 `t = t₁ t₂`, `τ = τ₂`,
-- `∅ ⊢ t₁ ⦂ τ₁ → τ₂`, `∅ ⊢ t₂ ⦂ τ₁`이 성립한다. 귀납 가설에 따라 `t₁`과 `t₂`는 각각 값이거나 한
-- 단계 진행할 수 있다. 세 경우로 나뉜다.
--    - First, suppose `t₁ ⟶ t₁'` for some term `t₁'`. Then
--      `t₁ t₂ ⟶ t₁' t₂` by `app₁'`.
-- - 첫째, 어떤 항 `t₁'`에 대해 `t₁ ⟶ t₁'`라고 하자. 그러면 `app₁'`에 의해 `t₁ t₂ ⟶ t₁' t₂`이다.
--    - Second, suppose `t₁` is a value and `t₂ ⟶ t₂'` for some term `t₂'`.
--      Then `t₁ t₂ ⟶ t₁ t₂'` by rule `app₂` because `t₁` is a value.
-- - 둘째, `t₁`이 값이고 어떤 항 `t₂'`에 대해 `t₂ ⟶ t₂'`라고 하자. `t₁`이 값이므로 `app₂`에 의해
-- `t₁ t₂ ⟶ t₁ t₂'`이다.
--    - Third, suppose `t₁` and `t₂` are both values. By the canonical
--      forms lemma for arrow types, we know that `t₁` has the form
--      `λ x : σ₁ . s₂` for some `x`, `σ₁`, and `s₂`. But then
--      `(λ x : σ₁ . s₂) t₂ ⟶ [x := t₂] s₂` by `appAbs`, since `t₂` is a
--      value.
-- - 셋째, `t₁`과 `t₂`가 모두 값이라고 하자. 함수 타입의 표준형 보조정리에 따라 어떤 `x`, `σ₁`,
-- `s₂`가 있어 `t₁`은 `λ x : σ₁ . s₂` 형태다. `t₂`가 값이므로 `appAbs`에 의해
-- `(λ x : σ₁ . s₂) t₂ ⟶ [x := t₂] s₂`이다.
--  - If the final step of the derivation uses rule `if`, then there are
--    terms `t₁`, `t₂`, and `t₃` such that `t = if t₁ then t₂ else t₃`,
--    with `∅ ⊢ t₁ ⦂ Bool` and with `∅ ⊢ t₂ ⦂ τ` and `∅ ⊢ t₃ ⦂ τ`.
--    Moreover, by the induction hypothesis, either `t₁` is a value or it
--    steps.
-- - 마지막 규칙이 `if`이면 어떤 항 `t₁`, `t₂`, `t₃`에 대해 `t = if t₁ then t₂ else t₃`이고
-- `∅ ⊢ t₁ ⦂ Bool`, `∅ ⊢ t₂ ⦂ τ`, `∅ ⊢ t₃ ⦂ τ`이다. 귀납 가설에 따라 `t₁`은 값이거나 한 단계 진행할
-- 수 있다.
--    - If `t₁` is a value, then by the canonical forms lemma for booleans,
--      either `t₁ = true` or `t₁ = false`. In either case, `t` can step,
--      using rule `ifTrue` or `ifFalse`.
-- - `t₁`이 값이면 불리언의 표준형 보조정리에 따라 `t₁ = true` 또는 `t₁ = false`이다. 어느 쪽이든
-- `ifTrue` 또는 `ifFalse` 규칙에 의해 `t`가 한 단계 진행한다.
--    - If `t₁` can step, then so can `t`, by rule `if`.
-- - `t₁`이 한 단계 진행할 수 있으면 `if` 규칙에 따라 `t`도 진행할 수 있다.
--  - If the final step of the derivation is by `sub`, then there is a type
--    `τ₂` such that `τ₁ <: τ₂` and `∅ ⊢ t₁ ⦂ τ₁`. The desired result is
--    exactly the induction hypothesis for the typing subderivation.
-- - 마지막 규칙이 `sub`이면 어떤 타입 `τ₂`에 대해 `τ₁ <: τ₂`이고 `∅ ⊢ t₁ ⦂ τ₁`이다. 증명할 결론은
-- 타입 부여 하위 유도의 귀납 가설과 정확히 일치한다.
--
--  Formally:
-- 형식적으로 적으면 다음과 같다.

theorem progress (t : Tm) (τ : Ty) (h : <{ ∅ ⊢ t ⦂ τ }>) :
    t.IsValue ∨ ∃ t', t ⟶ t' := by
  generalize heq : (∅ : Context) = Γ at h
  induction h with (subst_vars; first
    | contradiction
    -- discharge cases where `t` is obviously a value
-- `t`가 값임이 자명한 경우를 해결한다.
    | try (left; constructor; done)
  )
  | app Γ τ₁ τ₂ t₁ t₂ h₁ h₂ ih₁ ih₂ =>
      right; cases ih₁ (by rfl) with
      -- t₁ is a value
-- t₁이 값인 경우
      | inl ht₁ =>
        cases ih₂ (by rfl) with
        -- t₂ is a value
-- t₂가 값인 경우
        | inl ht₂ =>
          apply canonical_forms_of_arrow_types at h₁
          let ⟨x, σ, v, hv⟩ := h₁ ht₁
          exists <{ [x := t₂] v }>; simp [hv]
          apply_rules using StlcSubEval
        -- t₂ is not a value
-- t₂가 값이 아닌 경우
        | inr ht₂ =>
          obtain ⟨t₂', ht₂⟩ := ht₂
          exists <{t₁ t₂'}>; apply_rules using StlcSubEval
      -- t₁ is not a value
-- t₁이 값이 아닌 경우
      | inr ht₁ =>
        obtain ⟨t₁', ht₁⟩ := ht₁
        exists <{t₁' t₂}>; apply_rules using StlcSubEval
  | ite Γ t₁ t₂ t₃ τ h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
    right; cases ih₁ (by rfl) with
    -- t₁ is a value
-- t₁이 값인 경우
    | inl ht₁ =>
      apply canonical_forms_of_bool at h₁
      obtain h₁ | h₁ := h₁ ht₁ <;> subst_vars
      · exists t₂; apply_rules using StlcSubEval
      · exists t₃; apply_rules using StlcSubEval
    -- t₁ is not a value
-- t₁이 값이 아닌 경우
    | inr ht₁ =>
      obtain ⟨t₁', ht₁⟩ := ht₁
      exists <{if t₁' then t₂ else t₃}>; apply_rules using StlcSubEval
  | sub Γ t₁ τ₁ τ₂ ht hs ih => apply ih; rfl
-- Fill in products here later
-- 나중에 곱에 대한 경우를 여기에 추가하자.
--  FILL IN HERE

--  ### Inversion Lemmas for Typing
-- ### 타입 부여에 대한 역전 보조정리

--  The proof of the preservation theorem also becomes a little more
--  complex with the addition of subtyping. The reason is that, as with the
--  "inversion lemmas for subtyping" above, there are a number of facts
--  about the typing relation that are immediate from the definition in the
--  pure STLC (formally: that can be obtained directly from the `inversion`
--  tactic) but that require real proofs in the presence of subtyping
--  because there are multiple ways to derive the same `HasType` statement.
-- 부분타입이 있으면 보존성 정리의 증명도 조금 복잡해진다. 앞에서 본 부분타입의 역전 보조정리와
-- 이유가 같다. 순수 STLC에서는 정의로부터, 형식적으로는 `inversion` 전술만으로 타입 부여 관계의
-- 여러 성질을 곧바로 얻었다. 이제는 같은 `HasType` 판단을 여러 방법으로 유도할 수 있어 이 성질들을
-- 별도로 증명해야 한다.
--
--  The following inversion lemma tells us that, if we have a derivation of
--  some typing statement `Γ ⊢ λ x : σ₁ . t₂ ⦂ τ` whose subject is an
--  abstraction, then there must be some subderivation giving a type to the
--  body `t₂`.
-- 다음 역전 보조정리는 추상에 대한 타입 판단 `Γ ⊢ λ x : σ₁ . t₂ ⦂ τ`의 유도가 있으면 그 본문 `t₂`에
-- 타입을 부여하는 하위 유도도 존재한다고 말한다.
--
--  *Lemma*: If `Γ ⊢ λ x : σ₁ . t₂ ⦂ τ`, then there is a type `σ₂` such
--  that `x ↦ σ₁ ;  Γ ⊢ t₂ ⦂ σ₂` and `σ₁ → σ₂ <: τ`.
-- 보조정리. `Γ ⊢ λ x : σ₁ . t₂ ⦂ τ`이면 `x ↦ σ₁ ; Γ ⊢ t₂ ⦂ σ₂`와 `σ₁ → σ₂ <: τ`를 만족하는 타입
-- `σ₂`가 존재한다.
--
--  Notice that the lemma does *not* say, "then `τ` itself is an arrow
--  type" — this is tempting, but false! (Why?)
-- 이 보조정리는 “`τ` 자체가 함수 타입이다”라고 말하지 않는다. 그럴듯하지만 거짓이다. 왜 그런지
-- 생각해 보자.
--
--  *Proof*: Let `Γ`, `x`, `σ₁`, `t₂` and `τ` be given as described.
--  Proceed by induction on the derivation of `Γ ⊢ λ x : σ₁ . t₂ ⦂ τ`. The
--  cases for `var` and `app` are vacuous as those rules cannot be used to
--  give a type to a syntactic abstraction.
-- 증명. 조건에 맞는 `Γ`, `x`, `σ₁`, `t₂`, `τ`가 주어졌다고 하자. `Γ ⊢ λ x : σ₁ . t₂ ⦂ τ`의 유도에
-- 귀납법을 적용한다. 구문상 추상인 항에 `var`나 `app`로 타입을 부여할 수 없으므로 이 두 경우는
-- 발생하지 않는다.
--  - If the last step of the derivation is a use of `abs` then there is a
--    type `τ₁₂` such that `τ = σ₁ → τ₁₂` and `x ↦ σ₁; Γ ⊢ t₂ ⦂ τ₁₂`.
--    Picking `τ₁₂` for `σ₂` gives us what we need, since
--    `σ₁ → τ₁₂ <: σ₁ → τ₁₂` follows from `rfl`.
-- - 마지막 규칙이 `abs`이면 어떤 `τ₁₂`가 있어서 `τ = σ₁ → τ₁₂`이고 `x ↦ σ₁; Γ ⊢ t₂ ⦂ τ₁₂`이다.
-- `rfl`에 의해 `σ₁ → τ₁₂ <: σ₁ → τ₁₂`이므로 `σ₂`로 `τ₁₂`를 택하면 된다.
--  - If the last step of the derivation is a use of `sub` then there is a
--    type `σ` such that `σ <: τ` and `Γ ⊢ λx : σ₁. t₂ ⦂ σ`. The IH for the
--    typing subderivation tells us that there is some type `σ₂` with
--    `σ₁ → σ₂ <: σ` and `x↦σ₁; Γ ⊢ t₂ ⦂ σ₂`. Picking type `σ₂` gives us
--    what we need, since `σ₁ → σ₂ <: τ` then follows by `trans`.
-- - 마지막 규칙이 `sub`이면 어떤 타입 `σ`에 대해 `σ <: τ`이고 `Γ ⊢ λx : σ₁. t₂ ⦂ σ`이다. 타입 부여
-- 하위 유도의 귀납 가설에 따라 `σ₁ → σ₂ <: σ`와 `x↦σ₁; Γ ⊢ t₂ ⦂ σ₂`를 만족하는 `σ₂`가 있다.
-- `trans`에 의해 `σ₁ → σ₂ <: τ`이므로 이 `σ₂`를 택하면 된다.
--
--  Formally:
-- 형식적으로 적으면 다음과 같다.

theorem typing_inversion_abs {Γ : Context} {x : String} {σ₁ : Ty}
  {t₂ : Tm} {τ : Ty}
  (h : <{ Γ ⊢ λ x : σ₁ . t₂ ⦂ τ }>) :
    ∃ σ₂, <{ σ₁ → σ₂ }> <: τ ∧ <{ x ↦ σ₁ ; Γ ⊢ t₂ ⦂ σ₂ }> := by

  generalize heq : <{ λ x : σ₁ . t₂ }> = t at h
  induction h with (subst_vars; try contradiction)
  | abs Γ x τ₁ τ₂ t₁ h i =>
      inversion heq; exists τ₁; solve_by_elim using StlcSubTyping
  | sub Γ t₁ τ₁ τ₂ ht hs ih =>
      obtain ⟨σ₂, hs', ht'⟩ := ih (by rfl)
      exists σ₂; solve_by_elim using StlcSubTyping

--  ### Exercise (3 stars): typing_inversion_var (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): typing_inversion_var (선택) ⭐⭐⭐

theorem typing_inversion_var {Γ : Context} {x : String} {τ : Ty}
  (h : <{ Γ ⊢ ~(.var x) ⦂ τ }>) :
  ∃ σ, Γ[x] = some σ ∧ σ <: τ := by

  sorry

--  ### Exercise (3 stars): typing_inversion_app (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): typing_inversion_app (선택) ⭐⭐⭐

theorem typing_inversion_app {Γ : Context} {t₁ t₂ : Tm} {τ₂ : Ty}
  (h : <{ Γ ⊢ t₁ t₂ ⦂ τ₂ }>) :
  ∃ τ₁, <{ Γ ⊢ t₁ ⦂ τ₁ → τ₂ }> ∧ <{ Γ ⊢ t₂ ⦂ τ₁ }> := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

theorem typing_inversion_unit (Γ : Context) (τ : Ty)
  (h : <{ Γ ⊢ unit ⦂ τ }>) :
  <{ Unit }> <: τ := by

  generalize heq : Tm.unit = t at h
  induction h with (subst_vars; try contradiction)
  | unit => inversion heq; solve_by_elim using StlcSubTyping
  | sub Γ t₁ τ₁ τ₂ ht hs ih =>
      specialize ih (by rfl)
      solve_by_elim using StlcSubTyping

--  -- Add your lemmas for products here when you get to that exercise
-- -- 곱 연습문제를 풀 때 그 보조정리들을 여기에 추가하자.

--  FILL IN HERE

--  The inversion lemmas for typing and for subtyping between arrow types
--  can be packaged up as a useful "combination lemma" telling us exactly
--  what we'll actually require below.
-- 타입 부여의 역전 보조정리와 함수 타입 사이의 부분타입에 관한 역전 보조정리를 합치면 뒤에서
-- 필요한 성질을 정확하게 표현하는 하나의 보조정리를 얻는다.

theorem abs_arrow {x : String} {t₂ : Tm} {σ₁ τ₁ τ₂ : Ty}
  (h : <{ ∅ ⊢ λ x : σ₁ . t₂ ⦂ τ₁ → τ₂ }> ) :
  τ₁ <: σ₁ ∧ <{ x ↦ σ₁ ; ∅ ⊢ t₂ ⦂ τ₂ }> := by
    obtain ⟨σ₂, hs, ht⟩ := typing_inversion_abs h; clear h
    obtain ⟨_, _, heq, hs₁, hs₂⟩ := sub_inversion_arrow hs; clear hs
    inversion heq; constructor
    · solve_by_elim using StlcSubTyping
    · apply HasType.sub <;> solve_by_elim using StlcSubTyping

--  ### Weakening
-- ### 약화

--  The weakening lemma is proved as in pure STLC, with the exception of
--  the `sub` case, which requires a manual use of the `sub` rule.
-- 약화 보조정리의 증명은 순수 STLC에서와 같다. 단, `sub`인 경우에는 `sub` 규칙을 직접 사용해야
-- 한다.

theorem weakening {Γ Γ' : Context} {t : Tm} {τ: Ty}
    (hi : Γ ⊆ Γ')
    (ht : <{ Γ ⊢ t ⦂ τ }>) :
     <{ Γ' ⊢ t ⦂ τ }> := by
  induction ht generalizing Γ' with
    (try apply_rules [PartialMap.update_subset] using StlcSubTyping)
  | sub Γ t₁ τ₁ τ₂ ht hs ih =>
    apply HasType.sub <;> solve_by_elim using StlcSubTyping

theorem weakening_empty {Γ : Context} {t : Tm} {τ: Ty}
    (ht :<{ ∅ ⊢ t ⦂ τ }>) :
    <{ Γ ⊢ t ⦂ τ }> := by
  apply weakening (Γ := ∅)
  · intros x b contra
    contradiction
  · assumption

--  ### Substitution
-- ### 치환

--  When subtyping is involved proofs are generally easier when done by
--  induction on typing derivations, rather than on terms. The
--  *substitution lemma* is proved as for pure STLC, but using induction on
--  the typing derivation this time (see Exercise
--  `substitution_preserves_typing_from_typing_ind` in StlcProp).
-- 부분타입이 있으면 항 자체보다 타입 부여 유도에 귀납법을 적용하는 편이 대체로 쉽다. 치환
-- 보조정리는 순수 STLC와 비슷하게 증명하되 이번에는 타입 부여 유도에 대해 귀납한다(StlcProp의
-- `substitution_preserves_typing_from_typing_ind` 연습문제 참고).

theorem substitution_preserves_typing {Γ : Context} {x : String}
    {τ₁ : Ty} {t v : Tm} {τ : Ty}
    (ht : <{ x ↦ τ₁ ; Γ ⊢ t ⦂ τ }>)
    (hv : <{ ∅ ⊢ v ⦂ τ₁ }>) :
    <{ Γ ⊢ [x := v] t ⦂ τ }> := by

  generalize heq : x →ₚ τ₁ ; Γ = Γ' at ht
  induction ht generalizing x Γ with (
    subst_vars; try rw [subst];
    try (apply_rules using StlcSubTyping; done))
  | var Γ y σ h =>
      by_cases h₁ : x = y
      · subst h₁; simp at h; subst h;
        apply weakening_empty at hv
        simp; assumption
      · rw [PartialMap.update_neq] at h <;> simp_all
        apply_rules using StlcSubTyping
  | abs _ y _ _ _ h ih =>
      by_cases h₁ : x = y
      · simp_all [PartialMap.update_shadow]
        apply_rules using StlcSubTyping
      · simp_all; constructor; apply ih
        rw [PartialMap.update_permute]; lia
  | sub Γ t₁ τ₁ τ₂ ht hs ih =>
      apply HasType.sub <;> solve_by_elim using StlcSubTyping

--  ### Preservation
-- ### 보존성

--  The proof of preservation now proceeds pretty much as in earlier
--  chapters, using the substitution lemma at the appropriate point and the
--  inversion lemma from above to extract structural information from
--  typing assumptions.
-- 보존성도 앞선 장과 거의 같은 방식으로 증명한다. 적절한 곳에서 치환 보조정리를 사용하고, 앞의
-- 역전 보조정리로 타입 부여 가설에서 항의 구조에 대한 정보를 얻는다.
--
--  *Theorem* (Preservation): If `t`, `t'` are terms and `τ` is a type such
--  that `∅ ⊢ t ⦂ τ` and `t ⟶ t'`, then `∅ ⊢ t' ⦂ τ`.
-- 정리(보존성). 항 `t`, `t'`와 타입 `τ`에 대해 `∅ ⊢ t ⦂ τ`이고 `t ⟶ t'`이면 `∅ ⊢ t' ⦂ τ`이다.
--
--  *Proof*: Let `t` and `τ` be given such that `∅ ⊢ t ⦂ τ`. We proceed by
--  induction on the structure of this typing derivation. The `abs`,
--  `unit`, `tru`, and `fls` cases are vacuous because abstractions and
--  constants don't step. Case `var` is vacuous as well, since the context
--  is empty.
-- 증명. `∅ ⊢ t ⦂ τ`인 `t`와 `τ`가 주어졌다고 하자. 이 타입 부여 유도의 구조에 귀납법을 적용한다.
-- 추상과 상수는 한 단계 진행하지 않으므로 `abs`, `unit`, `tru`, `fls`인 경우는 발생하지 않는다.
-- 문맥이 비어 있으므로 `var`인 경우도 없다.
--  - If the final step of the derivation is by `app`, then there are terms
--    `t₁` and `t₂` and types `τ₁` and `τ₂` such that `t = t₁ t₂`,
--    `τ = τ₂`, `∅ ⊢ t₁ ⦂ τ₁ → τ₂`, and `∅ ⊢ t₂ ⦂ τ₁`.
-- - 마지막 규칙이 `app`이면 항 `t₁`, `t₂`와 타입 `τ₁`, `τ₂`가 존재하여 `t = t₁ t₂`, `τ = τ₂`,
-- `∅ ⊢ t₁ ⦂ τ₁ → τ₂`, `∅ ⊢ t₂ ⦂ τ₁`이다.
--
--    By the definition of the step relation, there are three ways `t₁ t₂`
--    can step. Cases `app₁'` and `app₂` follow immediately by the
--    induction hypotheses for the typing subderivations and a use of
--    `app`.
-- 한 단계 진행 관계의 정의에 따라 `t₁ t₂`가 진행하는 방법은 세 가지다. `app₁'`와 `app₂`인 경우는
-- 타입 부여 하위 유도의 귀납 가설과 `app` 한 번으로 해결한다.
--
--    Suppose instead `t₁ t₂` steps by `appAbs`. Then `t₁ = λ x:σ . t₁₂`
--    for some type `σ` and term `t₁₂`, and `t' = [x:=t₂] t₁₂`.
-- 이번에는 `t₁ t₂`가 `appAbs`로 진행한다고 하자. 어떤 타입 `σ`와 항 `t₁₂`에 대해
-- `t₁ = λ x:σ . t₁₂`이며 `t' = [x:=t₂] t₁₂`이다.
--
--    By lemma `abs_arrow`, we have `τ₁ <: σ` and `x ↦ σ ; ∅ ⊢ t₁₂ ⦂ τ₂`.
--    It then follows by the substitution lemma
--    (`substitution_preserves_typing`) that `∅ ⊢ [x:=t₂] t₁₂ ⦂ τ₂` as
--    desired.
-- `abs_arrow`에 의해 `τ₁ <: σ`이고 `x ↦ σ ; ∅ ⊢ t₁₂ ⦂ τ₂`이다. 이제 치환 보조정리
-- `substitution_preserves_typing`을 적용하면 원하는 `∅ ⊢ [x:=t₂] t₁₂ ⦂ τ₂`를 얻는다.
--
--  - If the final step of the derivation uses rule `if`, then there are
--    terms `t₁`, `t₂`, and `t₃` such that `t = if t₁ then t₂ else t₃`,
--    with `∅ ⊢ t₁ ⦂ Bool` and with `∅ ⊢ t₂ ⦂ τ` and `∅ ⊢ t₃ ⦂ τ`.
--    Moreover, by the induction hypothesis, if `t₁` steps to `t₁'` then
--    `∅ ⊢ t₁' : Bool`. There are three cases to consider, depending on
--    which rule was used to show `t ⟶ t'`.
-- - 마지막 규칙이 `if`이면 항 `t₁`, `t₂`, `t₃`가 존재하여 `t = if t₁ then t₂ else t₃`이고
-- `∅ ⊢ t₁ ⦂ Bool`, `∅ ⊢ t₂ ⦂ τ`, `∅ ⊢ t₃ ⦂ τ`이다. 귀납 가설에 따라 `t₁`이 `t₁'`로 진행하면
-- `∅ ⊢ t₁' : Bool`이다. `t ⟶ t'` 유도에 쓴 규칙에 따라 세 경우를 살펴본다.
--    - If `t ⟶ t'` by rule `if`, then `t' = if t₁' then t₂ else t₃` with
--      `t₁ ⟶ t₁'`. By the induction hypothesis, `∅ ⊢ t₁' ⦂ Bool`, and so
--      `∅ ⊢ t' ⦂ τ` by `if`.
-- - `if` 규칙으로 `t ⟶ t'`이면 `t' = if t₁' then t₂ else t₃`이고 `t₁ ⟶ t₁'`이다. 귀납 가설에 따라
-- `∅ ⊢ t₁' ⦂ Bool`이므로 `if`에 의해 `∅ ⊢ t' ⦂ τ`이다.
--    - If `t ⟶ t'` by rule `ifTrue` or `ifFalse`, then either `t' = t₂` or
--      `t' = t₃`, and `∅ ⊢ t' ⦂ τ` follows by assumption.
-- - `ifTrue` 또는 `ifFalse`로 `t ⟶ t'`이면 `t' = t₂`이거나 `t' = t₃`이다. 두 경우 모두 가설로부터
-- `∅ ⊢ t' ⦂ τ`를 얻는다.
--
--  - If the final step of the derivation is by `sub`, then there is a type
--    `σ` such that `σ <: τ` and `∅ ⊢ t ⦂ σ`. The result is immediate by
--    the induction hypothesis for the typing subderivation and an
--    application of `sub`.
-- - 마지막 규칙이 `sub`이면 어떤 타입 `σ`에 대해 `σ <: τ`이고 `∅ ⊢ t ⦂ σ`이다. 타입 부여 하위
-- 유도의 귀납 가설에 `sub`를 적용하면 된다.
--
--  Qed.

theorem preservation {t t' : Tm} {τ : Ty}
  (ht : <{ ∅ ⊢ t ⦂ τ }>)
  (hs : t ⟶ t') :
  <{ ∅ ⊢ t' ⦂ τ }> := by

  generalize heq : (∅ : Context) = Γ at ht
  induction ht generalizing t' with (subst_vars; first
    -- discharge the goals where `t` doesn't step
-- `t`가 한 단계 진행하지 않는 경우의 목표를 해결한다.
    | inversion hs <;> constructor <;> simp_all; done
    | try (inversion hs; apply_rules using StlcSubTyping; done))
  | app Γ τ₁' τ₂' t₁' t₂ h₁ h₂ ih₁ ih₂ =>
    inversion hs with (try (constructor <;> apply_rules; done))
    | appAbs _ τ₂ t₁ h =>
        obtain ⟨h₁, h₂⟩ := abs_arrow h₁
        apply substitution_preserves_typing (τ₁:=τ₂)
        · assumption
        · apply HasType.sub <;> apply_rules using StlcSubTyping
  | ite Γ t₁ t₂ t₃ τ h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
    inversion hs with
      (try (constructor <;> solve_by_elim using StlcSubEval))
  | sub Γ t₁ τ₁ τ₂ ht hs ih =>
      apply HasType.sub <;> solve_by_elim using StlcSubTyping
--  FILL IN HERE

--  ### Records, via Products and Top
-- ### 곱과 최상위 타입으로 표현하는 레코드

--  This formalization of the STLC with subtyping omits record types for
--  brevity. If we want to deal with them more seriously, we have two
--  choices.
-- 지금까지 STLC에 부분타입을 추가하며 간결성을 위해 레코드 타입은 생략했다. 레코드를 본격적으로
-- 다루려면 두 방법 중 하나를 택할 수 있다.
--
--  First, we can treat them as part of the core language, writing down
--  proper syntax, typing, and subtyping rules for them.
-- 첫째, 레코드를 핵심 언어의 일부로 보고 별도의 구문과 타입 부여 규칙, 부분타입 규칙을 작성할 수
-- 있다.
--
--  On the other hand, if we are treating them as a derived form that is
--  desugared in the parser, then we shouldn't need any new rules: we
--  should just check that the existing rules for subtyping product and
--  `Unit` types give rise to reasonable rules for record subtyping via
--  this encoding. To do this, we just need to make one small change to the
--  encoding described earlier: instead of using `Unit` as the base case in
--  the encoding of tuples and the "don't care" placeholder in the encoding
--  of records, we use `⊤`. So:
-- 둘째, 레코드를 파서가 풀어 쓰는 파생 형식으로 취급하면 새 규칙이 필요하지 않다. 인코딩을 통해 곱
-- 타입과 `Unit` 타입의 기존 규칙으로 합리적인 레코드 부분타입 관계가 유도되는지 확인하면 된다.
-- 앞의 튜플 인코딩에서 기저 사례로 쓴 `Unit`과 레코드 인코딩에서 관심 없는 자리를 채운 `Unit`을
-- `⊤`로 바꾸기만 하면 된다. 예를 들면 다음과 같다.
--
--      {a:Nat, b:Nat} --⟶ {Nat,Nat}       i.e., (Nat,(Nat,⊤))
--      {c:Nat, a:Nat} --⟶ {Nat,⊤,Nat}   i.e., (Nat,(⊤,(Nat,⊤)))
--
--  The encoding of record values doesn't change at all. It is easy (and
--  instructive) to check that the subtyping rules above are validated by
--  the encoding.
-- 레코드 값의 인코딩은 바뀌지 않는다. 이 인코딩에서 앞의 부분타입 규칙들이 성립하는지 직접 확인해
-- 보면 어렵지 않으면서 좋은 연습이 된다.

--  ### Exercises
-- ### 연습문제

--  ### Exercise (2 stars): variations (Manually graded) ⭐⭐
-- ### 연습문제(별 2개): variations (수동 채점) ⭐⭐

--  Each part of this problem suggests a different way of changing the
--  definition of the STLC with Unit and subtyping. (These changes are not
--  cumulative: each part starts from the original language.) In each part,
--  list which properties (Progress, Preservation, both, or neither) become
--  false. If a property becomes false, give a counterexample.
-- 각 항목은 Unit과 부분타입을 갖춘 STLC의 정의를 바꾸는 한 가지 방법이다. 변경은 누적하지 않고
-- 매번 원래 언어에서 시작한다. 각 경우에 진행성과 보존성 중 어느 것이 깨지는지(하나, 둘 모두 또는
-- 둘 다 아님) 적자. 성질이 깨진다면 반례를 제시하자.
--  - Suppose we add the following typing rule:
-- - 다음 타입 부여 규칙을 추가한다고 하자.
--
--      Γ ⊢ t ⦂ σ₁→σ₂
--         σ₁ <: τ₁
--         τ₁ <: σ₁
--         σ₂ <: τ₂
--      -------------  (funny₁)
--      Γ ⊢ t ⦂ τ₁→τ₂
--
--  - Suppose we add the following reduction rule:
-- - 다음 축약 규칙을 추가한다고 하자.
--
--      ----------------  (funny₂)
--      unit ⟶ (λX:⊤. X)
--
--  - Suppose we add the following subtyping rule:
-- - 다음 부분타입 규칙을 추가한다고 하자.
--
--      -----------  (funny₃)
--      Unit <: ⊤→⊤
--
--  - Suppose we add the following subtyping rule:
-- - 다음 부분타입 규칙을 추가한다고 하자.
--
--      -----------  (funny₄)
--      ⊤→⊤ <: Unit
--
--  - Suppose we add the following reduction rule:
-- - 다음 축약 규칙을 추가한다고 하자.
--
--      -------------------  (funny₅)
--      (unit t) ⟶ (t unit)
--
--  - Suppose we add the same reduction rule *and* a new typing rule:
-- - 같은 축약 규칙에 다음 타입 부여 규칙까지 함께 추가한다고 하자.
--
--      -------------------  (funny₅)
--      (unit t) ⟶ (t unit)
--
--        --------------     (funny₆)
--        ∅ ⊢ unit ⦂ ⊤→⊤
--
--  - Suppose we *change* the arrow subtyping rule to:
-- - 함수 타입의 부분타입 규칙을 다음과 같이 변경한다고 하자.
--
--         σ₁ <: τ₁
--         σ₂ <: τ₂
--      --------------  (arrow')
--      σ₁→σ₂ <: τ₁→τ₂

--  #### Exercise: Adding Products
-- #### 연습문제: 곱 추가하기

--  ### Exercise (5 stars): products (Manually graded) ⭐⭐⭐⭐⭐
-- ### 연습문제(별 5개): products (수동 채점) ⭐⭐⭐⭐⭐

--  Adding pairs, projections, and product types to the system we have
--  defined is a relatively straightforward matter. Carry out this
--  extension by modifying the definitions and proofs above:
-- 지금까지 정의한 체계에 쌍, 사영, 곱 타입을 추가하는 일은 비교적 간단하다. 위의 정의와 증명을
-- 다음과 같이 수정해 확장하자.
--  - Constructors for pairs, first and second projections, and product
--    types have already been added to the definitions of `Ty` and `Tm`.
--    Also, the definition of substitution has been extended.
-- - `Ty`와 `Tm` 정의에는 이미 쌍, 첫 번째·두 번째 사영, 곱 타입의 생성자가 들어 있다. 치환 정의도
-- 확장해 두었다.
--  - Extend the surrounding definitions accordingly (refer to chapter
--    MoreStlc):
-- - MoreStlc 장을 참고해 관련 정의를 알맞게 확장하자.
--  - value relation
-- - 값 관계
--  - operational semantics
-- - 연산 의미론
--  - typing relation
-- - 타입 부여 관계
--  - Extend the subtyping relation with this rule:
-- - 부분타입 관계에 다음 규칙을 추가한다.
--
--           σ₁ <: τ₁
--           σ₂ <: τ₂
--      ------------------  (prod)
--      σ₁ × σ₂ <: τ₁ × τ₂
--
--  - Extend the proofs of progress, preservation, and all their supporting
--    lemmas to deal with the new constructs. (You'll also need to add a
--    couple of completely new lemmas.)
-- - 진행성과 보존성의 증명 및 그 보조정리들을 확장해 새 구문을 다룬다. 새 보조정리도 두어 개
-- 필요하다.

--  ### Formalized "Thought Exercises"
-- ### 사고 실험 형식화하기

--  The following are formal exercises based on the previous "thought
--  exercises."
-- 다음은 앞에서 비형식적으로 다룬 사고 실험을 바탕으로 한 형식적 연습문제다.

namespace FormalThoughtExercises
open Examples

abbrev tf p := p ∨ ¬p

--  ### Exercise (1 star): formal_subtype_instances_tf_1a (Optional) ⭐
-- ### 연습문제(별 1개): formal_subtype_instances_tf_1a (선택) ⭐

theorem formal_subtype_instances_tf_1a:
  tf (∀ σ τ υ δ, σ <: τ → υ <: δ → <{ τ → σ }> <: <{ τ → σ }>) := by
  sorry

--  ### Exercise (1 star): formal_subtype_instances_tf_1b (Optional) ⭐
-- ### 연습문제(별 1개): formal_subtype_instances_tf_1b (선택) ⭐

theorem formal_subtype_instances_tf_1b:
  tf (∀ σ τ υ δ, σ <: τ → υ <: δ → <{ ⊤ → υ }> <: <{ σ → ⊤ }>) := by
  sorry

--  ### Exercise (1 star): formal_subtype_instances_tf_1c (Optional) ⭐
-- ### 연습문제(별 1개): formal_subtype_instances_tf_1c (선택) ⭐

theorem formal_subtype_instances_tf_1c:
  tf (∀ σ τ υ δ, σ <: τ → υ <: δ →
         <{ (C → C)→(A × B) }> <: <{ (C → C)→(⊤ × B) }>) := by
  sorry

--  ### Exercise (1 star): formal_subtype_instances_tf_1d (Optional) ⭐
-- ### 연습문제(별 1개): formal_subtype_instances_tf_1d (선택) ⭐

theorem formal_subtype_instances_tf_1d:
  tf (∀ σ τ υ δ, σ <: τ → υ <: δ →
    <{ τ → (τ → υ) }> <: <{ σ → (σ → δ) }>) := by
  sorry

--  ### Exercise (1 star): formal_subtype_instances_tf_1e (Optional) ⭐
-- ### 연습문제(별 1개): formal_subtype_instances_tf_1e (선택) ⭐

theorem formal_subtype_instances_tf_1e:
  tf (∀ σ τ υ δ, σ <: τ → υ <: δ →
    <{ (τ → τ) → υ }> <: <{ (σ → σ)→ δ }>) := by
  sorry

--  ### Exercise (1 star): formal_subtype_instances_tf_1f (Optional) ⭐
-- ### 연습문제(별 1개): formal_subtype_instances_tf_1f (선택) ⭐

theorem formal_subtype_instances_tf_1f:
  tf (∀ σ τ υ δ, σ <: τ → υ <: δ →
    <{ ((τ → σ) → τ)→ υ }> <: <{ ((σ → τ)→ σ) → δ }>) := by
  sorry

--  ### Exercise (1 star): formal_subtype_instances_tf_1g (Optional) ⭐
-- ### 연습문제(별 1개): formal_subtype_instances_tf_1g (선택) ⭐

theorem formal_subtype_instances_tf_1g:
  tf (∀ σ τ υ δ, σ <: τ → υ <: δ → <{ σ × δ }> <: <{ τ × υ }>) := by

  sorry

--  ### Exercise (2 stars): formal_subtype_instances_tf_2a (Optional) ⭐⭐
-- ### 연습문제(별 2개): formal_subtype_instances_tf_2a (선택) ⭐⭐

theorem formal_subtype_instances_tf_2a:
  tf (∀ σ τ, σ <: τ →  <{ σ → σ }> <: <{ τ → τ }>) := by

  sorry

--  ### Exercise (2 stars): formal_subtype_instances_tf_2b (Optional) ⭐⭐
-- ### 연습문제(별 2개): formal_subtype_instances_tf_2b (선택) ⭐⭐

theorem formal_subtype_instances_tf_2b {A : Ty}:
  tf (∀ σ, σ <: <{ A → A }> → ∃ τ, σ = <{ τ → τ }> ∧ τ <: A) := by

  sorry

--  ### Exercise (2 stars): formal_subtype_instances_tf_2d (Optional) ⭐⭐
-- ### 연습문제(별 2개): formal_subtype_instances_tf_2d (선택) ⭐⭐

--  Hint: Assert a generalization of the statement to be proved and use
--  induction on a type (rather than on a subtyping derviation).
-- 힌트: 증명할 명제를 일반화해 따로 주장한 다음 부분타입 유도 대신 타입에 귀납법을 적용하자.

theorem formal_subtype_instances_tf_2d:
  tf (∃ σ, σ <: <{ σ → σ }>) := by

  sorry

--  ### Exercise (2 stars): formal_subtype_instances_tf_2e (Optional) ⭐⭐
-- ### 연습문제(별 2개): formal_subtype_instances_tf_2e (선택) ⭐⭐

theorem formal_subtype_instances_tf_2e:
  tf (∃ σ, <{ σ → σ }> <: σ) := by
  sorry

--  ### Exercise (2 stars): formal_subtype_concepts_tfa (Optional) ⭐⭐
-- ### 연습문제(별 2개): formal_subtype_concepts_tfa (선택) ⭐⭐

theorem formal_subtype_concepts_tfa: tf (∃ τ, ∀ σ, σ <: τ) := by
  sorry

--  ### Exercise (2 stars): formal_subtype_concepts_tfb (Optional) ⭐⭐
-- ### 연습문제(별 2개): formal_subtype_concepts_tfb (선택) ⭐⭐

theorem formal_subtype_concepts_tfb: tf (∃ τ, ∀ σ, τ <: σ) := by
  sorry

--  ### Exercise (2 stars): formal_subtype_concepts_tfc (Optional) ⭐⭐
-- ### 연습문제(별 2개): formal_subtype_concepts_tfc (선택) ⭐⭐

theorem formal_subtype_concepts_tfc:
  tf (∃ τ₁ τ₂, ∀ σ₁ σ₂, <{ σ₁ ×  σ₂ }> <: <{ τ₁ × τ₂ }>) := by
  sorry

--  ### Exercise (2 stars): formal_subtype_concepts_tfd (Optional) ⭐⭐
-- ### 연습문제(별 2개): formal_subtype_concepts_tfd (선택) ⭐⭐

theorem formal_subtype_concepts_tfd:
  tf (∃ τ₁ τ₂, ∀ σ₁ σ₂, <{ τ₁ × τ₂ }> <: <{ σ₁ × σ₂ }>) := by
  sorry

--  ### Exercise (2 stars): formal_subtype_concepts_tfe (Optional) ⭐⭐
-- ### 연습문제(별 2개): formal_subtype_concepts_tfe (선택) ⭐⭐

theorem formal_subtype_concepts_tfe:
  tf (∃ τ₁ τ₂, ∀ σ₁ σ₂, <{ σ₁ → σ₂ }> <: <{ τ₁→ τ₂ }>) := by

  sorry

--  ### Exercise (2 stars): formal_subtype_concepts_tff (Optional) ⭐⭐
-- ### 연습문제(별 2개): formal_subtype_concepts_tff (선택) ⭐⭐

theorem formal_subtype_concepts_tff :
  tf (∃ τ₁ τ₂, ∀ σ₁ σ₂, <{ τ₁ → τ₂ }> <: <{ σ₁ → σ₂ }>) := by

  sorry

--  ### Exercise (2 stars): formal_subtype_concepts_tfg (Optional) ⭐⭐
-- ### 연습문제(별 2개): formal_subtype_concepts_tfg (선택) ⭐⭐

theorem formal_subtype_concepts_tfg:
  tf (∃ f : Nat → Ty,
         (∀ i j, i ≠ j → f i ≠ f j) ∧
         (∀ i, f (i + 1) <: f i)) := by
  sorry

--  ### Exercise (2 stars): formal_subtype_concepts_tfh (Optional) ⭐⭐
-- ### 연습문제(별 2개): formal_subtype_concepts_tfh (선택) ⭐⭐

theorem formal_subtype_concepts_tfh:
  tf (∃ f : Nat → Ty, (∀ i j, i ≠ j → f i ≠ f j) ∧
    (∀ i, f i <: f (i + 1))) := by
  sorry

--  ### Exercise (3 stars): formal_proper_subtypes (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): formal_proper_subtypes (선택) ⭐⭐⭐

theorem formal_proper_subtypes:
  tf (∀ τ,
         ¬(τ = Ty.bool ∨ (∃ n, τ = Ty.base n) ∨ τ = Ty.unit) →
         ∃ σ, σ <: τ ∧ σ ≠ τ) := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

end FormalThoughtExercises

end StlcSub

-- Source revision: 57ee1a8, committed 2026-12-03 15:09 UTC
-- 원본 리비전: 57ee1a8, 커밋 시각: 2026-12-03 15:09 UTC

-- Rocq 원문 (Sub.v)
-- (** * Sub: Subtyping *)
-- * Sub: 부분타입
-- 
-- Set Warnings "-notation-overridden,-parsing,-deprecated-hint-without-locality".
-- From Stdlib Require Import Strings.String.
-- From PLF Require Import Maps.
-- From PLF Require Import Types.
-- From PLF Require Import Smallstep.
-- Set Default Goal Selector "!".
-- 
-- (* ################################################################# *)
-- (** * Concepts *)
-- * 기본 개념
-- 
-- (** We now turn to _subtyping_, a key feature of -- in
--     particular -- object-oriented programming languages. *)
-- 이제 여러 언어, 특히 객체 지향 프로그래밍 언어의 주요 특징인 부분타입을 살펴보자.
-- 
-- (* ================================================================= *)
-- (** ** A Motivating Example *)
-- ** 부분타입이 필요한 예
-- 
-- (** Suppose we are writing a program involving two record types
--     defined as follows:
-- 다음 두 레코드 타입을 사용하는 프로그램을 작성한다고 하자.
-- 
--       Person  = {name:String, age:Nat}
--       Student = {name:String, age:Nat, gpa:Nat}
-- *)
-- 
-- (** In the simply typed lamdba-calculus with records, the term
-- 레코드를 갖춘 단순 타입 람다 계산에서 다음 항을 보자.
-- 
--       (\r:Person, (r.age)+1) {name="Pat",age=21,gpa=1}
-- 
--    is not typable, since it applies a function that wants a two-field
--    record to an argument that actually provides three fields, while the
--    [T_App] rule demands that the domain type of the function being
--    applied must match the type of the argument precisely.
-- 이 항은 두 필드를 요구하는 함수에 필드 세 개짜리 레코드를 넘긴다. [T_App]는 함수의 정의역 타입과
-- 인자의 타입이 정확히 일치해야 한다고 요구하므로 타입을 부여할 수 없다.
-- 
--    But this is silly: we're passing the function a _better_ argument
--    than it needs!  The only thing the body of the function can
--    possibly do with its record argument [r] is project the field [age]
--    from it: nothing else is allowed by the type, and the presence or
--    absence of an extra [gpa] field makes no difference at all.  So,
--    intuitively, it seems that this function should be applicable to
--    any record value that has at least an [age] field.
-- 그런데 함수가 요구한 것보다 더 풍부한 정보를 주었는데 왜 거부해야 할까? 함수 본문이 레코드 인자
-- [r]로 실제로 하는 일은 [age] 필드를 읽는 것뿐이다. 타입이 허용하는 범위를 벗어난 연산은 할 수
-- 없으므로 [gpa] 필드가 더 있든 없든 아무 차이가 없다. 적어도 [age] 필드를 가진 모든 레코드 값에
-- 이 함수를 적용할 수 있어야 자연스럽다.
-- 
--    More generally, a record with more fields is "at least as good in
--    any context" as one with just a subset of these fields, in the
--    sense that any value belonging to the longer record type can be
--    used _safely_ in any context expecting the shorter record type.  If
--    the context expects something with the shorter type but we actually
--    give it something with the longer type, nothing bad will
--    happen (formally, the program will not get stuck).
-- 더 일반적으로 필드가 많은 레코드는 그 일부만 가진 레코드 자리에 안전하게 쓸 수 있다는 의미에서
-- 어느 문맥에서나 적어도 그만큼 쓸모가 있다. 필드가 적은 타입을 기대하는 문맥에 필드가 더 많은
-- 타입의 값을 주어도 실행이 막히지 않는다.
-- 
--    The principle at work here is called _subtyping_.  We say that "[S]
--    is a subtype of [T]", written [S <: T], if a value of type [S] can
--    safely be used in any context where a value of type [T] is
--    expected.  The idea of subtyping applies not only to records, but
--    to all of the type constructors in the language -- functions,
--    pairs, etc. *)
-- 이 원리가 부분타입이다. [T] 타입의 값을 기대하는 모든 문맥에서 [S] 타입의 값을 안전하게 사용할
-- 수 있으면 “[S]는 [T]의 부분타입이다”라고 하며 [S <: T]로 쓴다. 부분타입은 레코드뿐 아니라 함수,
-- 쌍을 비롯한 모든 타입 생성자에 적용할 수 있다.
-- 
-- (** Safe substitution principle:
-- 안전한 대체 원리
-- 
--        - [S] is a subtype of [T], written [S <: T], if a value of type
--          [S] can safely be used in any context where a value of type
--          [T] is expected.
-- - [T] 타입의 값을 기대하는 모든 문맥에 [S] 타입의 값을 안전하게 쓸 수 있으면 [S]는 [T]의
-- 부분타입이며 [S <: T]라고 쓴다.
-- *)
-- 
-- (* ================================================================= *)
-- (** ** Subtyping and Object-Oriented Languages *)
-- ** 부분타입과 객체 지향 언어
-- 
-- (** Subtyping plays a fundamental role in many programming
--     languages -- in particular, it is central to the design of
--     object-oriented languages and their libraries.
-- 부분타입은 여러 프로그래밍 언어에서 중요하며, 특히 객체 지향 언어와 그 라이브러리를 설계하는 데
-- 핵심이 된다.
-- 
--     An _object_ in Java, C[#], etc. can be thought of as a record,
--     some of whose fields are functions ("methods") and some of whose
--     fields are data values ("fields" or "instance variables").
--     Invoking a method [m] of an object [o] on some arguments [a1..an]
--     roughly consists of projecting out the [m] field of [o] and
--     applying it to [a1..an].
-- Java나 C[#] 등의 객체는 레코드로 볼 수 있다. 어떤 필드에는 함수(메서드)가, 어떤 필드에는 데이터
-- 값(필드 또는 인스턴스 변수)이 들어 있다. 객체 [o]의 메서드 [m]을 인자 [a1..an]으로 호출하는 것은
-- 대략 [o]에서 [m] 필드를 꺼내 [a1..an]에 적용하는 일이다.
-- 
--     The type of an object is called a _class_ -- or, in some
--     languages, an _interface_.  It describes which methods and which
--     data fields the object offers.  Classes and interfaces are related
--     by the _subclass_ and _subinterface_ relations.  An object
--     belonging to a subclass (or subinterface) is required to provide
--     all the methods and fields of one belonging to a superclass (or
--     superinterface), plus possibly some more.
-- 객체의 타입을 클래스라고 하며 언어에 따라 인터페이스라고도 한다. 이 타입이 객체가 제공하는
-- 메서드와 데이터 필드를 기술한다. 클래스 사이에는 하위 클래스 관계가, 인터페이스 사이에는 하위
-- 인터페이스 관계가 있다. 하위 클래스나 하위 인터페이스의 객체는 상위 클래스나 상위 인터페이스의
-- 객체가 제공하는 메서드와 필드를 모두 제공하고, 추가 멤버를 가질 수도 있다.
-- 
--     The fact that an object from a subclass can be used in place of
--     one from a superclass provides a degree of flexibility that is
--     extremely handy for organizing complex libraries.  For example, a
--     GUI toolkit like Java's Swing framework might define an abstract
--     interface [Component] that collects together the common fields and
--     methods of all objects having a graphical representation that can
--     be displayed on the screen and interact with the user, such as the
--     buttons, checkboxes, and scrollbars of a typical GUI.  A method
--     that relies only on this common interface can now be applied to
--     any of these objects.
-- 상위 클래스 객체 자리에 하위 클래스 객체를 쓸 수 있다는 점은 복잡한 라이브러리를 구성할 때 특히
-- 유용하다. 예를 들어 Java의 Swing 같은 GUI 도구 모음은 [Component]라는 추상 인터페이스에 화면에
-- 표시되고 사용자와 상호작용하는 객체들의 공통 필드와 메서드를 모을 수 있다. 버튼, 체크박스,
-- 스크롤바가 그런 객체다. 공통 인터페이스만 사용하는 메서드는 이를 구현하는 어느 객체든 받을 수
-- 있다.
-- 
--     Of course, real object-oriented languages include many other
--     features besides these.  For example, fields can be updated.
--     Fields and methods can be declared "private".  Classes can give
--     _initializers_ that are used when constructing objects.  Code in
--     subclasses can cooperate with code in superclasses via
--     _inheritance_.  Classes can have static methods and fields.  Etc.,
--     etc.
-- 실제 객체 지향 언어에는 여러 기능이 더 있다. 필드를 갱신하거나 필드와 메서드를 비공개로 선언할
-- 수 있다. 클래스는 객체를 만드는 초기화 코드를 제공할 수 있고, 하위 클래스의 코드가 상속을 통해
-- 상위 클래스의 코드와 협력할 수도 있다. 정적 메서드와 정적 필드도 있다.
-- 
--     To keep things simple here, we won't deal with any of these
--     issues -- in fact, we won't even talk any more about objects or
--     classes.  (There is a lot of discussion in [Pierce 2002] (in Bib.v), if
--     you are interested.)  Instead, we'll study the core concepts
--     behind the subclass / subinterface relation in the simplified
--     setting of the STLC. *)
-- 여기서는 단순하게 논의하기 위해 이런 내용은 다루지 않으며 객체나 클래스 자체도 더 언급하지
-- 않는다. 궁금하다면 Bib.v의 [Pierce 2002]를 참고하자. 대신 STLC라는 단순한 환경에서 하위
-- 클래스·하위 인터페이스 관계의 핵심 개념을 살펴본다.
-- 
-- (* ================================================================= *)
-- (** ** The Subsumption Rule *)
-- ** 포섭 규칙
-- 
-- (** Our goal for this chapter is to add subtyping to the simply typed
--     lambda-calculus (with some of the basic extensions from [MoreStlc]).
--     This involves two steps:
-- 이 장의 목표는 [MoreStlc]에서 본 몇 가지 기본 기능을 갖춘 단순 타입 람다 계산에 부분타입을
-- 추가하는 것이다. 두 단계가 필요하다.
-- 
--       - Defining a binary _subtype relation_ between types.
-- - 타입 사이의 이항 관계인 부분타입 관계를 정의한다.
-- 
--       - Enriching the typing relation to take subtyping into account.
-- - 타입 부여 관계를 확장해 부분타입을 고려하게 한다.
-- 
--     The second step is actually very simple.  We add just a single rule
--     to the typing relation: the so-called _rule of subsumption_:
-- 두 번째 단계는 간단하다. 타입 부여 관계에 포섭 규칙 하나만 추가하면 된다.
-- 
--                          Gamma |-- t1 \in T1     T1 <: T2
--                          --------------------------------           (T_Sub)
--                                Gamma |-- t1 \in T2
-- 
--     This rule says, intuitively, that it is OK to "forget" some of
--     what we know about a term. *)
-- 직관적으로는 어떤 항에 대해 알고 있는 정보의 일부를 잊어도 된다는 규칙이다.
-- 
-- (** For example, we may know that [t1] is a record with two
--     fields (e.g., [T1 = {x:A->A, y:B->B}]), but choose to forget about
--     one of the fields ([T2 = {y:B->B}]) so that we can pass [t1] to a
--     function that requires just a single-field record. *)
-- 예를 들어 [t1]이 필드 두 개짜리 레코드([T1 = {x:A->A, y:B->B}])임을 알아도 한 필드에 관한 정보를
-- 잊어 [T2 = {y:B->B}]로 볼 수 있다. 그러면 필드를 하나만 요구하는 함수에 [t1]을 넘길 수 있다.
-- 
-- (* ================================================================= *)
-- (** ** The Subtype Relation *)
-- ** 부분타입 관계
-- 
-- (** The first step -- the definition of the relation [S <: T] -- is
--     where all the action is.  Let's look at each of the clauses of its
--     definition.  *)
-- 핵심은 첫 번째 단계인 [S <: T]의 정의다. 그 규칙들을 차례로 살펴보자.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Structural Rules *)
-- *** 구조 규칙
-- 
-- (** To start off, we impose two "structural rules" that are
--     independent of any particular type constructor: a rule of
--     _transitivity_, which says intuitively that, if [S] is
--     better (richer, safer) than [U] and [U] is better than [T],
--     then [S] is better than [T]...
-- 먼저 개별 타입 생성자와 무관한 두 가지 구조 규칙을 둔다. 첫째는 추이성이다. [S]가 [U]보다 더
-- 풍부하거나 안전하고 [U]도 [T]에 비해 그렇다면 [S]도 [T]보다 그렇다는 뜻이다.
-- 
--                               S <: U    U <: T
--                               ----------------                        (S_Trans)
--                                    S <: T
-- 
--     ... and a rule of _reflexivity_, since certainly any type [T] is
--     as good as itself:
-- 둘째는 반사성이다. 모든 타입 [T]는 자기 자신을 대신할 수 있다.
-- 
--                                    ------                              (S_Refl)
--                                    T <: T
-- *)
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Products *)
-- *** 곱 타입
-- 
-- (** Now we consider the individual type constructors, one by one,
--     beginning with product types.  We consider one pair to be a subtype
--     of another if each of its components is.
-- 이제 개별 타입 생성자를 살펴보자. 첫 번째는 곱 타입이다. 각 성분이 각각 대응하는 성분의
-- 부분타입이면 쌍 전체도 부분타입 관계에 있다.
-- 
--                             S1 <: T1    S2 <: T2
--                             --------------------                        (S_Prod)
--                              S1 * S2 <: T1 * T2
-- *)
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Arrows *)
-- *** 함수 타입
-- 
-- (** The subtyping rule for arrows is a little less intuitive.
--     Suppose we have functions [f] and [g] with these types:
-- 함수 타입의 부분타입 규칙은 조금 덜 직관적이다. 함수 [f]와 [g]의 타입이 다음과 같다고 하자.
-- 
--        f : C -> Student
--        g : (C->Person) -> D
-- 
--     That is, [f] is a function that yields a record of type [Student],
--     and [g] is a (higher-order) function that expects its argument to be
--     a function yielding a record of type [Person].  Also suppose that
--     [Student] is a subtype of [Person].  Then the application [g f] is
--     safe even though their types do not match up precisely, because
--     the only thing [g] can do with [f] is to apply it to some
--     argument (of type [C]); the result will actually be a [Student],
--     while [g] will be expecting a [Person], but this is safe because
--     the only thing [g] can then do is to project out the two fields
--     that it knows about ([name] and [age]), and these will certainly
--     be among the fields that are present.
-- [f]는 [Student] 레코드를 반환하고, 고차 함수 [g]는 [Person] 레코드를 반환하는 함수를 기대한다.
-- [Student]가 [Person]의 부분타입이라고 하자. 타입이 정확히 일치하지 않아도 [g f]는 안전하다. [g]는
-- [f]를 [C] 타입의 인자에 적용할 수 있을 뿐이다. 결과가 실제로는 [Student]이고 [g]는 [Person]을
-- 기대하지만, [g]가 읽을 수 있는 [name]과 [age] 필드는 결과에 반드시 들어 있다.
-- 
--     This example suggests that the subtyping rule for arrow types
--     should say that two arrow types are in the subtype relation if
--     their results are:
-- 이 예에 따르면 결과 타입이 부분타입 관계에 있을 때 두 함수 타입도 부분타입 관계에 놓을 수 있다.
-- 
--                                   S2 <: T2
--                               ----------------                     (S_Arrow_Co)
--                             S1 -> S2 <: S1 -> T2
-- 
--     We can generalize this to allow the arguments of the two arrow
--     types to be in the subtype relation as well:
-- 두 함수 타입의 인자 타입까지 부분타입 관계에 있도록 일반화할 수도 있다.
-- 
--                             T1 <: S1    S2 <: T2
--                             --------------------                      (S_Arrow)
--                             S1 -> S2 <: T1 -> T2
-- 
--     But notice that the argument types are subtypes "the other way round":
--     in order to conclude that [S1->S2] to be a subtype of [T1->T2], it
--     must be the case that [T1] is a subtype of [S1].  The arrow
--     constructor is said to be _contravariant_ in its first argument
--     and _covariant_ in its second.
-- 다만 인자 쪽의 부분타입 관계는 방향이 반대다. [S1->S2]가 [T1->T2]의 부분타입이려면 [T1]이 [S1]의
-- 부분타입이어야 한다. 화살표 생성자는 첫 번째 인자에 대해 반공변이고 두 번째 인자에 대해
-- 공변이라고 한다.
-- 
--     Here is an example that illustrates this:
-- 다음 예에서 이 차이를 살펴보자.
-- 
--        f : Person -> C
--        g : (Student -> C) -> D
-- 
--     The application [g f] is safe, because the only thing the body of
--     [g] can do with [f] is to apply it to some argument of type
--     [Student].  Since [f] requires records having (at least) the
--     fields of a [Person], this will always work. So [Person -> C] is a
--     subtype of [Student -> C] since [Student] is a subtype of
--     [Person].
-- [g f]는 안전하다. [g]의 본문은 [f]를 [Student] 타입의 인자에 적용할 수 있을 뿐이다. [f]는 적어도
-- [Person]의 필드를 갖춘 레코드를 요구하므로 이 적용은 항상 성공한다. [Student]가 [Person]의
-- 부분타입인 덕분에 [Person -> C]는 [Student -> C]의 부분타입이 된다.
-- 
--     The intuition is that, if we have a function [f] of type [S1->S2],
--     then we know that [f] accepts elements of type [S1]; clearly, [f]
--     will also accept elements of any subtype [T1] of [S1]. The type of
--     [f] also tells us that it returns elements of type [S2]; we can
--     also view these results belonging to any supertype [T2] of
--     [S2]. That is, any function [f] of type [S1->S2] can also be
--     viewed as having type [T1->T2]. *)
-- [S1->S2] 타입의 함수 [f]는 [S1] 값을 받을 수 있으므로 [S1]의 부분타입 [T1]의 값도 받을 수 있다.
-- [f]가 반환하는 [S2]의 값은 [S2]의 상위타입 [T2]의 값으로도 볼 수 있다. 따라서 [S1->S2] 타입의
-- 모든 [f]를 [T1->T2] 타입의 함수로 볼 수 있다.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Records *)
-- *** 레코드
-- 
-- (** What about subtyping for record types? *)
-- 레코드 타입 사이의 부분타입 관계는 어떻게 정의할까?
-- 
-- (** The basic intuition is that it is always safe to use a "bigger"
--     record in place of a "smaller" one.  That is, given a record type,
--     adding extra fields will always result in a subtype.  If some code
--     is expecting a record with fields [x] and [y], it is perfectly safe
--     for it to receive a record with fields [x], [y], and [z]; the [z]
--     field will simply be ignored.  For example,
-- 필드가 적은 레코드 자리에 더 많은 필드를 가진 레코드를 쓰는 것은 항상 안전하다. 즉 주어진 레코드
-- 타입에 필드를 추가하면 부분타입이 된다. 필드 [x], [y]를 기대하는 코드에 [x], [y], [z]를 가진
-- 레코드를 주면 [z]가 쓰이지 않을 뿐이다. 다음 예를 보자.
-- 
--     {name:String, age:Nat, gpa:Nat} <: {name:String, age:Nat}
--     {name:String, age:Nat} <: {name:String}
--     {name:String} <: {}
-- 
--     This is known as "width subtyping" for records. *)
-- 이를 레코드의 너비 부분타입(width subtyping)이라 한다.
-- 
-- (** We can also create a subtype of a record type by replacing the type
--     of one of its fields with a subtype.  If some code is expecting a
--     record with a field [x] of type [T], it will be happy with a record
--     having a field [x] of type [S] as long as [S] is a subtype of
--     [T]. For example,
-- 한 필드의 타입을 그 부분타입으로 바꾸어도 레코드의 부분타입이 된다. [T] 타입의 필드 [x]를
-- 기대하는 코드는 [S]가 [T]의 부분타입이기만 하면 [S] 타입의 필드 [x]를 가진 레코드를 받아도 된다.
-- 예를 들면 다음과 같다.
-- 
--     {x:Student} <: {x:Person}
-- 
--     This is known as "depth subtyping". *)
-- 이를 깊이 부분타입(depth subtyping)이라 한다.
-- 
-- (** Finally, although the fields of a record type are written in a
--     particular order, the order does not really matter. For example,
-- 마지막으로 레코드 타입의 필드는 어떤 순서로든 적어야 하지만 실제로 그 순서에 의미는 없다. 다음
-- 예를 보자.
-- 
--     {name:String,age:Nat} <: {age:Nat,name:String}
-- 
--     This is known as "permutation subtyping". *)
-- 이를 순열 부분타입(permutation subtyping)이라 한다.
-- 
-- (** We _could_ formalize these requirements in a single subtyping rule
--     for records as follows:
-- 이 요건을 다음과 같이 레코드의 부분타입 규칙 하나로 형식화할 수 있다.
-- 
--                         forall jk in j1..jn,
--                     exists ip in i1..im, such that
--                           jk=ip and Sp <: Tk
--                   ----------------------------------                    (S_Rcd)
--                   {i1:S1...im:Sm} <: {j1:T1...jn:Tn}
-- 
--     That is, the record on the left should have all the field labels of
--     the one on the right (and possibly more), while the types of the
--     common fields should be in the subtype relation.
-- 왼쪽 레코드는 오른쪽 레코드의 필드 이름을 모두 가져야 하고 다른 필드를 더 가질 수 있다. 이름이
-- 같은 필드끼리는 타입이 부분타입 관계에 있어야 한다.
-- 
--     However, this rule is rather heavy and hard to read, so it is often
--     decomposed into three simpler rules, which can be combined using
--     [S_Trans] to achieve all the same effects. *)
-- 하지만 이 규칙은 복잡하고 읽기 어려워 보통 더 단순한 세 규칙으로 나눈다. 이들을 [S_Trans]로
-- 조합하면 같은 결과를 모두 유도할 수 있다.
-- 
-- (** First, adding fields to the end of a record type gives a subtype:
-- 첫째, 레코드 타입의 끝에 필드를 추가하면 부분타입이 된다.
-- 
--                                n > m
--                  ---------------------------------                 (S_RcdWidth)
--                  {i1:T1...in:Tn} <: {i1:T1...im:Tm}
-- 
--     We can use [S_RcdWidth] to drop later fields of a multi-field
--     record while keeping earlier fields, showing for example that
--     [{age:Nat,name:String} <: {age:Nat}]. *)
-- [S_RcdWidth]를 사용하면 앞쪽 필드는 유지하고 뒤쪽 필드를 버릴 수 있다. 예를 들어
-- [{age:Nat,name:String} <: {age:Nat}]을 보일 수 있다.
-- 
-- (** Second, subtyping can be applied inside the components of a compound
--     record type:
-- 둘째, 복합 레코드 타입을 구성하는 각 성분 안에도 부분타입을 적용할 수 있다.
-- 
--                        S1 <: T1  ...  Sn <: Tn
--                   ----------------------------------               (S_RcdDepth)
--                   {i1:S1...in:Sn} <: {i1:T1...in:Tn}
-- 
--     For example, we can use [S_RcdDepth] and [S_RcdWidth] together to
--     show that [{y:Student, x:Nat} <: {y:Person}]. *)
-- 예를 들어 [S_RcdDepth]와 [S_RcdWidth]를 함께 사용해 [{y:Student, x:Nat} <: {y:Person}]을 보일 수
-- 있다.
-- 
-- (** Third, subtyping can reorder fields.  For example, we
--     want [{name:String, gpa:Nat, age:Nat} <: Person], but we
--     haven't quite achieved this yet: using just [S_RcdDepth] and
--     [S_RcdWidth] we can only drop fields from the _end_ of a record
--     type.  So we add:
-- 셋째, 부분타입 관계에서는 필드의 순서를 바꿀 수 있다. 예를 들어
-- [{name:String, gpa:Nat, age:Nat} <: Person]을 유도하고 싶지만, [S_RcdDepth]와 [S_RcdWidth]만으로는
-- 레코드 끝에 있는 필드만 버릴 수 있다. 그래서 다음 규칙을 추가한다.
-- 
--          {i1:S1...in:Sn} is a permutation of {j1:T1...jn:Tn}
--          ---------------------------------------------------        (S_RcdPerm)
--                   {i1:S1...in:Sn} <: {j1:T1...jn:Tn}
-- *)
-- 
-- (** It is worth noting that full-blown language designs may choose not
--     to adopt all of these subtyping rules. For example, in Java:
-- 실제 언어를 설계할 때는 이 규칙들 중 일부만 채택하기도 한다. Java의 예를 보자.
-- 
--     - Each class member (field or method) can be assigned a single
--       index, adding new indices "on the right" as more members are
--       added in subclasses (i.e., no permutation for classes).
-- - 각 클래스 멤버(필드 또는 메서드)에 인덱스를 하나씩 할당하고 하위 클래스에 멤버가 늘어나면
-- 오른쪽으로 새 인덱스를 추가할 수 있다. 즉 클래스에서는 순열을 허용하지 않는다.
-- 
--     - A class may implement multiple interfaces -- so-called "multiple
--       inheritance" of interfaces (i.e., permutation is allowed for
--       interfaces).
-- - 클래스 하나가 여러 인터페이스를 구현할 수 있다. 이른바 인터페이스의 다중 상속이다. 즉
-- 인터페이스에서는 순열을 허용한다.
-- 
--     - In early versions of Java, a subclass could not change the
--       argument or result types of a method of its superclass (i.e., no
--       depth subtyping or no arrow subtyping, depending how you look at
--       it). *)
-- - 초기 Java에서는 하위 클래스가 상위 클래스 메서드의 인자 타입이나 반환 타입을 바꿀 수 없었다.
-- 관점에 따라 깊이 부분타입 또는 함수 부분타입이 없다고 볼 수 있다.
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (arrow_sub_wrong)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (arrow_sub_wrong)
-- 
--     Suppose we had incorrectly defined subtyping as covariant on both
--     the right and the left of arrow types:
-- 함수 타입의 왼쪽과 오른쪽을 모두 공변으로 잘못 정의했다고 하자.
-- 
--                             S1 <: T1    S2 <: T2
--                             --------------------                (S_Arrow_wrong)
--                             S1 -> S2 <: T1 -> T2
-- 
--     Give a concrete example of functions [f] and [g] with the following
--     types...
-- 다음 타입을 갖는 함수 [f]와 [g]의 구체적인 예를 제시하자.
-- 
--        f : Student -> Nat
--        g : (Person -> Nat) -> Nat
-- 
--     ... such that the application [g f] will get stuck during
--     execution.  (Use informal syntax.  No need to prove formally that
--     the application gets stuck.)
-- [g f]의 실행이 도중에 막히도록 하자. 비형식적인 문법을 써도 되고 실행이 막힘을 형식적으로 증명할
-- 필요는 없다.
-- 
-- *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_arrow_sub_wrong : option (nat*string) := None.
-- (** [] *)
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Top *)
-- *** 최상위 타입
-- 
-- (** Finally, it is convenient to give the subtype relation a maximum
--     element -- a type that lies above every other type and is
--     inhabited by all (well-typed) values.  We do this by adding to the
--     language one new type constant, called [Top], together with a
--     subtyping rule that places it above every other type in the
--     subtype relation:
-- 마지막으로 부분타입 관계에 최댓원소를 두면 편리하다. 다른 모든 타입의 위에 있으면서 타입이
-- 올바른 모든 값을 포함하는 타입이다. 언어에 [Top]이라는 타입 상수 하나와 모든 타입을 그 아래에
-- 놓는 부분타입 규칙을 추가해 이를 구현한다.
-- 
--                                    --------                             (S_Top)
--                                    S <: Top
-- 
--     The [Top] type is an analog of the [Object] type in Java and C#. *)
-- [Top] 타입은 Java와 C#의 [Object] 타입에 대응한다.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Summary *)
-- *** 정리
-- 
-- (** In summary, we form the STLC with subtyping by starting with the
--     pure STLC (over some set of base types) and then...
-- 기본 타입들의 집합 위에 정의된 순수 STLC에서 시작해 다음 요소를 추가하면 부분타입을 가진 STLC가
-- 된다.
-- 
--     - adding a base type [Top],
-- - 기본 타입 [Top]을 추가한다.
-- 
--     - adding the rule of subsumption
-- - 포섭 규칙을 추가한다.
-- 
--                          Gamma |-- t1 \in T1     T1 <: T2
--                          --------------------------------            (T_Sub)
--                                Gamma |-- t1 \in T2
-- 
--       to the typing relation, and
-- 이 규칙은 타입 부여 관계에 들어간다.
-- 
--     - defining a subtype relation as follows:
-- - 다음과 같이 부분타입 관계를 정의한다.
-- 
--                               S <: U    U <: T
--                               ----------------                        (S_Trans)
--                                    S <: T
-- 
--                                    ------                              (S_Refl)
--                                    T <: T
-- 
--                                    --------                             (S_Top)
--                                    S <: Top
-- 
--                             S1 <: T1    S2 <: T2
--                             --------------------                       (S_Prod)
--                              S1 * S2 <: T1 * T2
-- 
--                             T1 <: S1    S2 <: T2
--                             --------------------                      (S_Arrow)
--                             S1 -> S2 <: T1 -> T2
-- 
--                                n > m
--                  ---------------------------------                 (S_RcdWidth)
--                  {i1:T1...in:Tn} <: {i1:T1...im:Tm}
-- 
--                        S1 <: T1  ...  Sn <: Tn
--                   ----------------------------------               (S_RcdDepth)
--                   {i1:S1...in:Sn} <: {i1:T1...in:Tn}
-- 
--          {i1:S1...in:Sn} is a permutation of {j1:T1...jn:Tn}
--          ---------------------------------------------------        (S_RcdPerm)
--                   {i1:S1...in:Sn} <: {j1:T1...jn:Tn}
-- *)
-- 
-- (* ================================================================= *)
-- (** ** Exercises *)
-- ** 연습문제
-- 
-- (** The following "thought exercises" are repeated later as formal
--     exercises. *)
-- 다음 사고 실험은 뒤에서 형식적인 연습문제로 다시 만난다.
-- 
-- (** **** Exercise: 1 star, standard, optional (subtype_instances_tf_1)
-- **** 연습문제: 별 1개, 표준, 선택 (subtype_instances_tf_1)
-- 
--     Suppose we have types [S], [T], [U], and [V] with [S <: T]
--     and [U <: V].  Which of the following subtyping assertions
--     are then true?  Write _true_ or _false_ after each one.
--     ([A], [B], and [C] here are base types like [Bool], [Nat], etc.)
-- [S <: T]와 [U <: V]를 만족하는 타입 [S], [T], [U], [V]가 주어졌다고 하자. 다음 각 부분타입 명제
-- 뒤에 참이면 true, 거짓이면 false를 적자. [A], [B], [C]는 [Bool], [Nat] 같은 기본 타입이다.
-- 
--     - [T->S <: T->S]
-- 
--     - [Top->U <: S->Top]
-- 
--     - [(C->C) -> (A*B)  <:  (C->C) -> (Top*B)]
-- 
--     - [T->T->U <: S->S->V]
-- 
--     - [(T->T)->U <: (S->S)->V]
-- 
--     - [((T->S)->T)->U <: ((S->T)->S)->V]
-- 
--     - [S*V <: T*U]
-- 
--     [] *)
-- 
-- (** **** Exercise: 2 stars, standard (subtype_order)
-- **** 연습문제: 별 2개, 표준 (subtype_order)
-- 
--     The following types happen to form a linear order with respect to subtyping:
-- 다음 타입들은 부분타입 관계에서 선형 순서를 이룬다.
--     - [Top]
--     - [Top -> Student]
--     - [Student -> Person]
--     - [Student -> Top]
--     - [Person -> Student]
-- 
-- Write these types in order from the most specific to the most general.
-- 이 타입들을 가장 구체적인 것부터 가장 일반적인 것까지 순서대로 적자.
-- 
-- Where does the type [Top->Top->Student] fit into this order?
-- That is, state how [Top -> (Top -> Student)] compares with each
-- of the five types above. It may be unrelated to some of them.
-- 이 순서에서 [Top->Top->Student]는 어디에 놓일까? [Top -> (Top -> Student)]와 위의 다섯 타입을
-- 각각 비교하자. 일부와는 관계가 없을 수도 있다.
-- *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_subtype_order : option (nat*string) := None.
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (subtype_instances_tf_2)
-- **** 연습문제: 별 1개, 표준 (subtype_instances_tf_2)
-- 
--     Which of the following statements are true?  Write _true_ or
--     _false_ after each one.
-- 다음 명제 중 참인 것은 무엇인가? 각각에 true 또는 false를 적자.
-- 
--       forall S T,
--           S <: T  ->
--           S->S   <:  T->T
-- 
--       forall S,
--            S <: A->A ->
--            exists T,
--               S = T->T  /\  T <: A
-- 
--       forall S T1 T2,
--            (S <: T1 -> T2) ->
--            exists S1 S2,
--               S = S1 -> S2  /\  T1 <: S1  /\  S2 <: T2
-- 
--       exists S,
--            S <: S->S
-- 
--       exists S,
--            S->S <: S
-- 
--       forall S T1 T2,
--            S <: T1*T2 ->
--            exists S1 S2,
--               S = S1*S2  /\  S1 <: T1  /\  S2 <: T2
-- *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_subtype_instances_tf_2 : option (nat*string) := None.
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (subtype_concepts_tf)
-- **** 연습문제: 별 1개, 표준 (subtype_concepts_tf)
-- 
--     Which of the following statements are true, and which are false?
-- 다음 명제 가운데 참인 것과 거짓인 것을 가려내자.
--     - There exists a type that is a supertype of every other type.
-- - 다른 모든 타입의 상위타입인 타입이 존재한다.
-- 
--     - There exists a type that is a subtype of every other type.
-- - 다른 모든 타입의 부분타입인 타입이 존재한다.
-- 
--     - There exists a pair type that is a supertype of every other
--       pair type.
-- - 다른 모든 쌍 타입의 상위타입인 쌍 타입이 존재한다.
-- 
--     - There exists a pair type that is a subtype of every other
--       pair type.
-- - 다른 모든 쌍 타입의 부분타입인 쌍 타입이 존재한다.
-- 
--     - There exists an arrow type that is a supertype of every other
--       arrow type.
-- - 다른 모든 함수 타입의 상위타입인 함수 타입이 존재한다.
-- 
--     - There exists an arrow type that is a subtype of every other
--       arrow type.
-- - 다른 모든 함수 타입의 부분타입인 함수 타입이 존재한다.
-- 
--     - There is an infinite descending chain of distinct types in the
--       subtype relation---that is, an infinite sequence of types
--       [S0], [S1], etc., such that all the [Si]'s are different and
--       each [S(i+1)] is a subtype of [Si].
-- - 부분타입 관계에서 서로 다른 타입들의 무한 하강 사슬이 존재한다. 즉 무한 타입열 [S0], [S1],
-- …에서 모든 [Si]는 서로 다르고 각 [S(i+1)]은 [Si]의 부분타입이다.
-- 
--     - There is an infinite _ascending_ chain of distinct types in
--       the subtype relation---that is, an infinite sequence of types
--       [S0], [S1], etc., such that all the [Si]'s are different and
--       each [S(i+1)] is a supertype of [Si].
-- - 부분타입 관계에서 서로 다른 타입들의 무한 상승 사슬이 존재한다. 즉 무한 타입열 [S0], [S1],
-- …에서 모든 [Si]는 서로 다르고 각 [S(i+1)]은 [Si]의 상위타입이다.
-- 
-- *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_subtype_concepts_tf : option (nat*string) := None.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (proper_subtypes)
-- **** 연습문제: 별 2개, 표준 (proper_subtypes)
-- 
--     Is the following statement true or false?  Briefly explain your
--     answer.  (Here [Base n] stands for a base type, where [n] is
--     a string standing for the name of the base type.  See the
--     Syntax section below.)
-- 다음 명제가 참인지 거짓인지 판단하고 이유를 간단히 설명하자. [Base n]은 기본 타입을 나타내고
-- 문자열 [n]은 그 이름이다. 아래의 구문 절을 참고하자.
-- 
--     forall T,
--          ~(T = Bool \/ exists n, T = Base n) ->
--          exists S,
--             S <: T  /\  S <> T
-- *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_proper_subtypes : option (nat*string) := None.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (small_large_1)
-- **** 연습문제: 별 2개, 표준 (small_large_1)
--    - What is the _smallest_ type [T] ("smallest" in the subtype
--      relation) that makes the following assertion true?  (Assume we
--      have [Unit] among the base types and [unit] as a constant of this
--      type.)
-- - 다음 명제를 참으로 만드는 가장 작은 타입 [T]는 무엇인가? 크기는 부분타입 관계를 기준으로 한다.
-- 기본 타입에 [Unit]이 있고 [unit]은 그 타입의 상수라고 가정하자.
-- 
--        empty |-- (\p:T*Top, p.fst) ((\z:A,z), unit) \in A->A
-- 
--    - What is the _largest_ type [T] that makes the same assertion true?
-- - 같은 명제를 참으로 만드는 가장 큰 타입 [T]는 무엇인가?
-- 
-- *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_small_large_1 : option (nat*string) := None.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (small_large_2)
-- **** 연습문제: 별 2개, 표준 (small_large_2)
--    - What is the _smallest_ type [T] that makes the following
--      assertion true?
-- - 다음 명제를 참으로 만드는 가장 작은 타입 [T]는 무엇인가?
-- 
--        empty |-- (\p:(A->A * B->B), p) ((\z:A,z), (\z:B,z)) \in T
-- 
--    - What is the _largest_ type [T] that makes the same assertion true?
-- - 같은 명제를 참으로 만드는 가장 큰 타입 [T]는 무엇인가?
-- 
-- *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_small_large_2 : option (nat*string) := None.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (small_large_3)
-- **** 연습문제: 별 2개, 표준, 선택 (small_large_3)
--    - What is the _smallest_ type [T] that makes the following
--      assertion true?
-- - 다음 명제를 참으로 만드는 가장 작은 타입 [T]는 무엇인가?
-- 
--        a:A |-- (\p:(A*T), (p.snd) (p.fst)) (a, \z:A,z) \in A
-- 
--    - What is the _largest_ type [T] that makes the same assertion true?
-- - 같은 명제를 참으로 만드는 가장 큰 타입 [T]는 무엇인가?
-- 
--     [] *)
-- 
-- 
-- 
-- (** **** Exercise: 2 stars, standard (small_large_4)
-- **** 연습문제: 별 2개, 표준 (small_large_4)
--    - What is the _smallest_ type [T] (if one exists) that makes the
--      following assertion true?
-- - 다음 명제를 참으로 만드는 가장 작은 타입 [T]가 있다면 무엇인가?
-- 
--        exists S,
--          empty |-- (\p:(A*T), (p.snd) (p.fst)) \in S
-- 
--    - What is the _largest_ type [T] that makes the same
--      assertion true?
-- - 같은 명제를 참으로 만드는 가장 큰 타입 [T]는 무엇인가?
-- 
-- *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_small_large_4 : option (nat*string) := None.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (smallest_1)
-- **** 연습문제: 별 2개, 표준 (smallest_1)
-- 
--     What is the _smallest_ type [T] (if one exists) that makes
--     the following assertion true?
-- 다음 명제를 참으로 만드는 가장 작은 타입 [T]가 있다면 무엇인가?
-- 
--       exists S t,
--         empty |-- (\x:T, x x) t \in S
-- *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_smallest_1 : option (nat*string) := None.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (smallest_2)
-- **** 연습문제: 별 2개, 표준 (smallest_2)
-- 
--     What is the _smallest_ type [T] that makes the following
--     assertion true?
-- 다음 명제를 참으로 만드는 가장 작은 타입 [T]는 무엇인가?
-- 
--       empty |-- (\x:Top, x) ((\z:A,z) , (\z:B,z)) \in T
-- *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_smallest_2 : option (nat*string) := None.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, optional (count_supertypes)
-- **** 연습문제: 별 3개, 표준, 선택 (count_supertypes)
-- 
--     How many supertypes does the record type [{x:A, y:C->C}] have?  That is,
--     how many different types [T] are there such that [{x:A, y:C->C} <:
--     T]?  (We consider two types to be different if they are written
--     differently, even if each is a subtype of the other.  For example,
--     [{x:A,y:B}] and [{y:B,x:A}] are different.)
-- 레코드 타입 [{x:A, y:C->C}]의 상위타입은 몇 개인가? 즉 [{x:A, y:C->C} <: T]인 서로 다른 타입 [T]의
-- 개수를 구하자. 서로가 서로의 부분타입이더라도 표기가 다르면 다르게 센다. 예를 들어 [{x:A,y:B}]와
-- [{y:B,x:A}]는 다르다.
-- 
--     [] *)
-- 
-- (** **** Exercise: 2 stars, standard (pair_permutation)
-- **** 연습문제: 별 2개, 표준 (pair_permutation)
-- 
--     The subtyping rule for product types
-- 곱 타입의 부분타입 규칙은
-- 
--                             S1 <: T1    S2 <: T2
--                             --------------------                        (S_Prod)
--                                S1*S2 <: T1*T2
-- 
--     intuitively corresponds to the "depth" subtyping rule for records.
--     Extending the analogy, we might consider adding a "permutation" rule
-- 직관적으로 레코드의 깊이 부분타입 규칙에 대응한다. 이 비유를 확장해 다음과 같은 순열 규칙을
-- 
--                                    --------------
--                                    T1*T2 <: T2*T1
-- 
--     for products.  Is this a good idea? Briefly explain why or why not.
-- 곱 타입에도 추가하는 것을 생각해 볼 수 있다. 좋은 생각일까? 그 이유를 간단히 설명하자.
-- 
-- *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_pair_permutation : option (nat*string) := None.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Formal Definitions *)
-- * 형식적 정의
-- 
-- Module STLCSub.
-- 
-- (** Most of the definitions needed to formalize what we've discussed
--     above -- in particular, the syntax and operational semantics of
--     the language -- are identical to what we saw in the last chapter.
--     We just need to extend the typing relation with the subsumption
--     rule and add a new [Inductive] definition for the subtyping
--     relation.  Let's first do the identical bits. *)
-- 지금까지의 설명을 형식화하는 데 필요한 정의는 대부분 지난 장과 같다. 특히 구문과 연산 의미론은
-- 그대로다. 타입 부여 관계에 포섭 규칙을 넣고 부분타입 관계의 [Inductive] 정의를 추가하면 된다.
-- 먼저 기존과 같은 부분부터 살펴보자.
-- 
-- (** We include products in the syntax of types and terms, but not,
--     for the moment, anywhere else; the [products] exercise below will
--     ask you to extend the definitions of the value relation, operational
--     semantics, subtyping relation, and typing relation and to extend
--     the proofs of progress and preservation to fully support products. *)
-- 우선 곱은 타입과 항의 구문에만 포함한다. 아래 [products] 연습문제에서는 값 관계, 연산 의미론,
-- 부분타입 관계와 타입 부여 관계를 확장하고 진행성과 보존성 증명까지 확장해 곱을 온전히 지원하게
-- 된다.
-- 
-- (* ================================================================= *)
-- (** ** Core Definitions *)
-- ** 핵심 정의
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Syntax *)
-- *** 구문
-- 
-- (** In the rest of the chapter, we formalize just base types,
--     booleans, arrow types, [Unit], and [Top], omitting record types
--     and leaving product types as an exercise.  For the sake of more
--     interesting examples, we'll add an arbitrary set of base types
--     like [String], [Float], etc.  (Since they are just for examples,
--     we won't bother adding any operations over these base types, but
--     we could easily do so.) *)
-- 이 장의 나머지 부분에서는 기본 타입, 불리언, 함수 타입, [Unit], [Top]만 형식화한다. 레코드
-- 타입은 생략하고 곱 타입은 연습문제로 남긴다. 예제를 다양하게 만들기 위해 [String], [Float] 같은
-- 기본 타입들의 집합을 임의로 추가한다. 예제용이므로 이 타입의 연산을 추가하지는 않지만 필요하면
-- 어렵지 않게 추가할 수 있다.
-- 
-- Inductive ty : Type :=
--   | Ty_Top   : ty
--   | Ty_Bool  : ty
--   | Ty_Base  : string -> ty
--   | Ty_Arrow : ty -> ty -> ty
--   | Ty_Unit  : ty
--   | Ty_Prod : ty -> ty -> ty
-- .
-- 
-- Inductive tm : Type :=
--   | tm_var : string -> tm
--   | tm_app : tm -> tm -> tm
--   | tm_abs : string -> ty -> tm -> tm
--   | tm_true : tm
--   | tm_false : tm
--   | tm_if : tm -> tm -> tm -> tm
--   | tm_unit : tm
--   | tm_pair : tm -> tm -> tm
--   | tm_fst : tm -> tm
--   | tm_snd : tm -> tm
-- .
-- 
-- Declare Custom Entry stlc_ty.
-- Declare Custom Entry stlc_tm.
-- Declare Scope stlc_scope.
-- Open Scope stlc_scope.
-- 
-- Notation "x" := x (in custom stlc_ty at level 0, x global) : stlc_scope.
-- 
-- Notation "<{{ x }}>" := x (x custom stlc_ty).
-- 
-- Notation "( t )" := t (in custom stlc_ty at level 0, t custom stlc_ty) : stlc_scope.
-- Notation "S -> T" := (Ty_Arrow S T) (in custom stlc_ty at level 99, right associativity) : stlc_scope.
-- 
-- Notation "$( t )" := t (in custom stlc_ty at level 0, t constr) : stlc_scope.
-- 
-- Notation "$( x )" := x (in custom stlc_tm at level 0, x constr, only parsing) : stlc_scope.
-- Notation "x" := x (in custom stlc_tm at level 0, x constr at level 0) : stlc_scope.
-- Notation "<{ e }>" := e (e custom stlc_tm at level 200) : stlc_scope.
-- Notation "( x )" := x (in custom stlc_tm at level 0, x custom stlc_tm) : stlc_scope.
-- 
-- Notation "x y" := (tm_app x y) (in custom stlc_tm at level 10, left associativity) : stlc_scope.
-- Notation "\ x : t , y" :=
--   (tm_abs x t y) (in custom stlc_tm at level 200, x global,
--                      t custom stlc_ty,
--                      y custom stlc_tm at level 200,
--                      left associativity).
-- Coercion tm_var : string >-> tm.
-- Arguments tm_var _%_string.
-- 
-- Notation "'Bool'" := Ty_Bool (in custom stlc_ty at level 0) : stlc_scope.
-- Notation "'if' x 'then' y 'else' z" :=
--   (tm_if x y z) (in custom stlc_tm at level 200,
--                     x custom stlc_tm,
--                     y custom stlc_tm,
--                     z custom stlc_tm at level 200,
--                     left associativity).
-- Notation "'true'"  := true (at level 1).
-- Notation "'true'"  := tm_true (in custom stlc_tm at level 0).
-- Notation "'false'"  := false (at level 1).
-- Notation "'false'"  := tm_false (in custom stlc_tm at level 0).
-- 
-- Notation "'Base' x" := (Ty_Base x) (in custom stlc_ty at level 0, x constr at level 0) : stlc_scope.
-- 
-- Notation "'Unit'" :=
--   (Ty_Unit) (in custom stlc_ty at level 0) : stlc_scope.
-- Notation "'unit'" := tm_unit (in custom stlc_tm at level 0) : stlc_scope.
-- 
-- Notation "X * Y" :=
--   (Ty_Prod X Y) (in custom stlc_ty at level 2, X custom stlc_ty, Y custom stlc_ty at level 0).
-- 
-- Notation "( x ',' y )" := (tm_pair x y) (in custom stlc_tm at level 0,
--                                                 x custom stlc_tm,
--                                                 y custom stlc_tm) : stlc_scope.
-- Notation "t '.fst'" := (tm_fst t) (in custom stlc_tm at level 1) : stlc_scope.
-- Notation "t '.snd'" := (tm_snd t) (in custom stlc_tm at level 1) : stlc_scope.
-- 
-- Notation "'Top'" := (Ty_Top) (in custom stlc_ty at level 0) : stlc_scope.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Substitution *)
-- *** 치환
-- 
-- (** The definition of substitution remains exactly the same as for the
--     pure STLC. *)
-- 치환의 정의는 순수 STLC에서와 정확히 같다.
-- 
-- Reserved Notation "'[' x ':=' s ']' t" (in custom stlc_tm at level 5, x global, s custom stlc_tm,
--       t custom stlc_tm at next level, right associativity).
-- 
-- Fixpoint subst (x : string) (s : tm) (t : tm) : tm :=
--   match t with
--   | tm_var y =>
--       if String.eqb x y then s else t
--   | <{\y:T, t1}> =>
--       if String.eqb x y then t else <{\y:T, [x:=s] t1}>
--   | <{t1 t2}> =>
--       <{([x:=s] t1) ([x:=s] t2)}>
--   | <{true}> =>
--       <{true}>
--   | <{false}> =>
--       <{false}>
--   | <{if t1 then t2 else t3}> =>
--       <{if ([x:=s] t1) then ([x:=s] t2) else ([x:=s] t3)}>
--   | <{unit}> =>
--       <{unit}>
--   | <{ (t1, t2) }> =>
--       <{( [x:=s] t1, [x:=s] t2 )}>
--   | <{t0.fst}> =>
--       <{ ([x:=s] t0).fst}>
--   | <{t0.snd}> =>
--       <{ ([x:=s] t0).snd}>
--   end
-- where "'[' x ':=' s ']' t" := (subst x s t) (in custom stlc_tm) : stlc_scope.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Reduction *)
-- *** 환원
-- 
-- (** Likewise the definitions of [value] and [step]. *)
-- [value]와 [step]의 정의도 마찬가지다.
-- 
-- Inductive value : tm -> Prop :=
--   | v_abs : forall x T2 t1,
--       value <{\x:T2, t1}>
--   | v_true :
--       value <{true}>
--   | v_false :
--       value <{false}>
--   | v_unit :
--       value <{unit}>
-- .
-- 
-- Hint Constructors value : core.
-- 
-- Reserved Notation "t '-->' t'" (at level 40).
-- 
-- Inductive step : tm -> tm -> Prop :=
--   | ST_AppAbs : forall x T2 t1 v2,
--          value v2 ->
--          <{(\x:T2, t1) v2}> --> <{ [x:=v2]t1 }>
--   | ST_App1 : forall t1 t1' t2,
--          t1 --> t1' ->
--          <{t1 t2}> --> <{t1' t2}>
--   | ST_App2 : forall v1 t2 t2',
--          value v1 ->
--          t2 --> t2' ->
--          <{v1 t2}> --> <{v1  t2'}>
--   | ST_IfTrue : forall t1 t2,
--       <{if true then t1 else t2}> --> t1
--   | ST_IfFalse : forall t1 t2,
--       <{if false then t1 else t2}> --> t2
--   | ST_If : forall t1 t1' t2 t3,
--       t1 --> t1' ->
--       <{if t1 then t2 else t3}> --> <{if t1' then t2 else t3}>
-- where "t '-->' t'" := (step t t').
-- 
-- Hint Constructors step : core.
-- 
-- (* ================================================================= *)
-- (** ** Subtyping *)
-- ** 부분 타입
-- 
-- (** Now we come to the interesting part.  We begin by defining
--     the subtyping relation and developing some of its important
--     technical properties. *)
-- 이제 부분타입 관계를 정의하고 증명에 필요한 주요 성질들을 살펴보자.
-- 
-- (** The definition of subtyping is just what we sketched in the
--     motivating discussion. *)
-- 부분타입의 정의는 앞서 예제를 통해 설명한 그대로다.
-- 
-- Reserved Notation "T '<:' U" (at level 40).
-- 
-- Inductive subtype : ty -> ty -> Prop :=
--   | S_Refl : forall T,
--       T <: T
--   | S_Trans : forall S U T,
--       S <: U ->
--       U <: T ->
--       S <: T
--   | S_Top : forall S,
--       S <: <{{ Top }}>
--   | S_Arrow : forall S1 S2 T1 T2,
--       T1 <: S1 ->
--       S2 <: T2 ->
--       <{{ S1->S2 }}> <: <{{ T1->T2 }}>
-- where "T '<:' U" := (subtype T U).
-- 
-- (** Note that we don't need any special rules for base types ([Bool]
--     and [Base]): they are automatically subtypes of themselves (by
--     [S_Refl]) and [Top] (by [S_Top]), and that's all we want. *)
-- 기본 타입([Bool], [Base])에는 특별한 규칙이 필요 없다. [S_Refl]에 의해 자기 자신의 부분타입이고
-- [S_Top]에 의해 [Top]의 부분타입이 되므로 이 정도면 충분하다.
-- 
-- Hint Constructors subtype : core.
-- 
-- Module Examples.
-- 
-- Open Scope string_scope.
-- Notation x := "x".
-- Notation y := "y".
-- Notation z := "z".
-- 
-- Notation A := <{{ Base "A" }}>.
-- Notation B := <{{ Base "B" }}>.
-- Notation C := <{{ Base "C" }}>.
-- 
-- Notation String := <{{ Base "String" }}>.
-- Notation Float := <{{ Base "Float" }}>.
-- Notation Integer := <{{ Base "Integer" }}>.
-- 
-- Example subtyping_example_0 :
--   <{{ C->Bool }}> <: <{{ C->Top }}>.
-- Proof. auto. Qed.
-- 
-- (** **** Exercise: 2 stars, standard, optional (subtyping_judgements)
-- **** 연습문제: 별 2개, 표준, 선택 (subtyping_judgements)
-- 
--     (Leave this exercise [Admitted] until after you have finished adding product
--     types to the language -- see exercise [products] -- at least up to
--     this point in the file).
-- 적어도 파일의 이 지점까지는 [products] 연습문제에 따라 곱 타입을 추가할 때까지 이 문제를
-- [Admitted]로 남겨 두자.
-- 
--     Recall that, in chapter [MoreStlc], the optional section
--     "Encoding Records" describes how records can be encoded as pairs.
--     Using this encoding, define pair types representing the following
--     record types:
-- [MoreStlc] 장의 선택 절 ‘레코드 인코딩’에서는 레코드를 쌍으로 나타내는 방법을 다뤘다. 이
-- 인코딩을 사용해 다음 레코드 타입들을 나타내는 쌍 타입을 정의하자.
-- 
--     Person := { name : String }
--     Student := { name : String ; gpa : Float }
--     Employee := { name : String ; ssn : Integer }
-- *)
-- Definition Person : ty
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- Definition Student : ty
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- Definition Employee : ty
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
-- (** Now use the definition of the subtype relation to prove the following: *)
-- 이제 부분타입 관계의 정의를 사용해 다음을 증명하자.
-- 
-- Example sub_student_person :
--   Student <: Person.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- 
-- Example sub_employee_person :
--   Employee <: Person.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** The following facts are mostly easy to prove in Rocq.  To get
--     full benefit from the exercises, make sure you also
--     understand how to prove them on paper! *)
-- 다음 성질 대부분은 Rocq에서 쉽게 증명할 수 있다. 연습의 효과를 충분히 얻으려면 종이 위에서도
-- 증명할 수 있는지 확인하자.
-- 
-- (** **** Exercise: 1 star, standard, optional (subtyping_example_1) *)
-- **** 연습문제: 별 1개, 표준, 선택 (subtyping_example_1)
-- Example subtyping_example_1 :
--   <{{ Top->Student }}> <:  <{{ (C->C)->Person }}>.
-- Proof with eauto.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard, optional (subtyping_example_2) *)
-- **** 연습문제: 별 1개, 표준, 선택 (subtyping_example_2)
-- Example subtyping_example_2 :
--   <{{ Top->Person }}> <: <{{ Person->Top }}>.
-- Proof with eauto.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- End Examples.
-- 
-- (* ================================================================= *)
-- (** ** Typing *)
-- ** 타입 규칙
-- 
-- (** The only change to the typing relation is the addition of the rule
--     of subsumption, [T_Sub]. *)
-- 타입 부여 관계에 생긴 유일한 변화는 포섭 규칙 [T_Sub]의 추가다.
-- 
-- Definition context := partial_map ty.
-- 
-- Notation "x '|->' v ';' m " := (update m x v)
--   (in custom stlc_tm at level 0, x constr at level 0, v  custom stlc_ty, right associativity) : stlc_scope.
-- 
-- Notation "x '|->' v " := (update empty x v)
--   (in custom stlc_tm at level 0, x constr at level 0, v custom stlc_ty) : stlc_scope.
-- 
-- Notation "'empty'" := empty (in custom stlc_tm) : stlc_scope.
-- 
-- Reserved Notation "<{ Gamma '|--' t '\in' T }>"
--             (at level 0, Gamma custom stlc_tm at level 200, t custom stlc_tm, T custom stlc_ty).
-- 
-- Inductive has_type : context -> tm -> ty -> Prop :=
--   (* Pure STLC, same as before: *)
-- 앞에서 본 것과 같은 순수 STLC 규칙
--   | T_Var : forall Gamma x T1,
--       Gamma x = Some T1 ->
--       <{ Gamma |-- x \in T1 }>
--   | T_Abs : forall Gamma x T1 T2 t1,
--       <{ x |-> T2 ; Gamma |-- t1 \in T1 }> ->
--       <{ Gamma |-- \x:T2, t1 \in T2 -> T1 }>
--   | T_App : forall T1 T2 Gamma t1 t2,
--       <{ Gamma |-- t1 \in T2 -> T1 }> ->
--       <{ Gamma |-- t2 \in T2 }> ->
--       <{ Gamma |-- t1 t2 \in T1 }>
--   | T_True : forall Gamma,
--        <{ Gamma |-- true \in Bool }>
--   | T_False : forall Gamma,
--        <{ Gamma |-- false \in Bool }>
--   | T_If : forall t1 t2 t3 T1 Gamma,
--        <{ Gamma |-- t1 \in Bool }> ->
--        <{ Gamma |-- t2 \in T1 }> ->
--        <{ Gamma |-- t3 \in T1 }> ->
--        <{ Gamma |-- if t1 then t2 else t3 \in T1 }>
--   | T_Unit : forall Gamma,
--       <{ Gamma |-- unit \in Unit }>
--   (* New rule of subsumption: *)
-- 새 포섭 규칙
--   | T_Sub : forall Gamma t1 T1 T2,
--       <{ Gamma |-- t1 \in T1 }> ->
--       T1 <: T2 ->
--       <{ Gamma |-- t1 \in T2 }>
-- 
-- where "<{ Gamma '|--' t '\in' T }>" := (has_type Gamma t T) : stlc_scope.
-- 
-- Hint Constructors has_type : core.
-- 
-- Module Examples2.
-- Import Examples.
-- 
-- (** Do the following exercises after you have added product types to
--     the language.  For each informal typing judgement, write it as a
--     formal statement in Rocq and prove it. *)
-- 언어에 곱 타입을 추가한 뒤 다음 문제를 풀자. 비형식적으로 적은 각 타입 판단을 Rocq의 형식 명제로
-- 옮겨 증명하자.
-- 
-- (** **** Exercise: 1 star, standard, optional (typing_example_0) *)
-- **** 연습문제: 별 1개, 표준, 선택 (typing_example_0)
-- (* empty |-- ((\z:A,z), (\z:B,z)) \in (A->A * B->B) *)
-- (* FILL IN HERE
-- 
--     [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (typing_example_1) *)
-- **** 연습문제: 별 2개, 표준, 선택 (typing_example_1)
-- (* empty |-- (\x:(Top * B->B), x.snd) ((\z:A,z), (\z:B,z))
--          \in B->B *)
-- (* FILL IN HERE
-- 
--     [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (typing_example_2) *)
-- **** 연습문제: 별 2개, 표준, 선택 (typing_example_2)
-- (* empty |-- (\z:(C->C)->(Top * B->B), (z (\x:C,x)).snd)
--               (\z:C->C, ((\z:A,z), (\z:B,z)))
--          \in B->B *)
-- (* FILL IN HERE
-- 
--     [] *)
-- 
-- End Examples2.
-- 
-- (* ################################################################# *)
-- (** * Properties *)
-- * 성질
-- 
-- (** The fundamental properties of the system that we want to
--     check are the same as always: progress and preservation.  Unlike
--     the extension of the STLC with references (chapter [References]),
--     we don't need to change the _statements_ of these properties to
--     take subtyping into account.  However, their proofs do become a
--     little bit more involved. *)
-- 확인할 기본 성질은 언제나처럼 진행성과 보존성이다. 참조를 추가한 STLC([References] 장)와 달리
-- 부분타입을 추가해도 명제 자체는 바꿀 필요가 없다. 다만 증명은 조금 더 복잡해진다.
-- 
-- (* ================================================================= *)
-- (** ** Inversion Lemmas for Subtyping *)
-- ** 부분타입에 대한 역전 보조정리
-- 
-- (** Before we look at the properties of the typing relation, we need
--     to establish a couple of critical structural properties of the
--     subtype relation:
-- 타입 부여 관계의 성질을 다루기 전에 부분타입 관계의 중요한 구조적 성질 두 가지를 증명하자.
--        - [Bool] is the only subtype of [Bool], and
-- - [Bool]의 유일한 부분타입은 [Bool]이다.
--        - every subtype of an arrow type is itself an arrow type. *)
-- - 함수 타입의 모든 부분타입은 그 자체가 함수 타입이다.
-- 
-- (** These are called _inversion lemmas_ because they play a
--     similar role in proofs as the built-in [inversion] tactic: given a
--     hypothesis that there exists a derivation of some subtyping
--     statement [S <: T] and some constraints on the shape of [S] and/or
--     [T], each inversion lemma reasons about what this derivation must
--     look like to tell us something further about the shapes of [S] and
--     [T] and the existence of subtype relations between their parts. *)
-- 이들을 역전 보조정리라고 하는 이유는 증명에서 내장 [inversion] 전술과 비슷한 역할을 하기
-- 때문이다. [S <: T]의 유도가 존재하고 [S] 또는 [T]의 모양에 제약이 있으면, 역전 보조정리는 그
-- 유도가 가능한 형태를 따져 [S]와 [T]의 모양 및 각 부분 사이의 부분타입 관계에 관한 정보를 더 얻어
-- 준다.
-- 
-- (** **** Exercise: 2 stars, standard, optional (sub_inversion_Bool) *)
-- **** 연습문제: 별 2개, 표준, 선택 (sub_inversion_Bool)
-- Lemma sub_inversion_Bool : forall U,
--      U <: <{{ Bool }}> ->
--      U = <{{ Bool }}>.
-- Proof with auto.
--   intros U Hs.
--   remember <{{ Bool }}> as V.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (sub_inversion_arrow) *)
-- **** 연습문제: 별 3개, 표준 (sub_inversion_arrow)
-- Lemma sub_inversion_arrow : forall U V1 V2,
--      U <: <{{ V1->V2 }}> ->
--      exists U1 U2,
--      U = <{{ U1->U2 }}> /\ V1 <: U1 /\ U2 <: V2.
-- Proof with eauto.
--   intros U V1 V2 Hs.
--   remember <{{ V1->V2 }}> as V.
--   generalize dependent V2. generalize dependent V1.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** There are additional _inversion lemmas_ for the other types:
-- 다른 타입에 대해서도 역전 보조정리가 있다.
--        - [Unit] is the only subtype of [Unit], and
-- - [Unit]의 유일한 부분타입은 [Unit]이다.
--        - [Base n] is the only subtype of [Base n], and
-- - [Base n]의 유일한 부분타입은 [Base n]이다.
--        - [Top] is the only supertype of [Top]. *)
-- - [Top]의 유일한 상위타입은 [Top]이다.
-- 
-- (** **** Exercise: 2 stars, standard, optional (sub_inversion_Unit) *)
-- **** 연습문제: 별 2개, 표준, 선택 (sub_inversion_Unit)
-- Lemma sub_inversion_Unit : forall U,
--      U <: <{{ Unit }}> ->
--      U = <{{ Unit }}>.
-- Proof with auto.
--   intros U Hs.
--   remember <{{ Unit }}> as V.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (sub_inversion_Base) *)
-- **** 연습문제: 별 2개, 표준, 선택 (sub_inversion_Base)
-- Lemma sub_inversion_Base : forall U s,
--      U <: <{{ Base s }}> ->
--      U = <{{ Base s }}>.
-- Proof with auto.
--   intros U s Hs.
--   remember <{{ Base s }}> as V.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (sub_inversion_Top) *)
-- **** 연습문제: 별 2개, 표준, 선택 (sub_inversion_Top)
-- Lemma sub_inversion_Top : forall U,
--      <{{ Top }}> <: U ->
--      U = <{{ Top }}>.
-- Proof with auto.
--   intros U Hs.
--   remember <{{ Top }}> as V.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Canonical Forms *)
-- ** 표준형
-- 
-- (** The proof of the progress theorem -- that a well-typed
--     non-value can always take a step -- doesn't need to change too
--     much: we just need one small refinement.  When we're considering
--     the case where the term in question is an application [t1 t2]
--     where both [t1] and [t2] are values, we need to know that [t1] has
--     the _form_ of a lambda-abstraction, so that we can apply the
--     [ST_AppAbs] reduction rule.  In the ordinary STLC, this is
--     obvious: we know that [t1] has a function type [T11->T12], and
--     there is only one rule that can be used to give a function type to
--     a value -- rule [T_Abs] -- and the form of the conclusion of this
--     rule forces [t1] to be an abstraction.
-- 타입이 올바르고 아직 값이 아닌 항은 항상 한 단계 진행할 수 있다는 진행성 정리의 증명에는 작은
-- 수정 하나가 필요하다. 적용 [t1 t2]의 두 항 [t1]과 [t2]가 모두 값이라면 [ST_AppAbs] 축약 규칙을
-- 적용하기 위해 [t1]이 람다 추상 형태임을 알아야 한다. 보통의 STLC에서는 자명하다. [t1]의 타입은
-- [T11->T12]이고, 값에 함수 타입을 부여할 수 있는 유일한 규칙이 [T_Abs]다. 이 규칙의 결론을 보면
-- [t1]은 추상일 수밖에 없다.
-- 
--     In the STLC with subtyping, this reasoning doesn't quite work
--     because there's another rule that can be used to show that a value
--     has a function type: subsumption.  Fortunately, this possibility
--     doesn't change things much: if the last rule used to show [Gamma
--     |-- t1 \in T11->T12] is subsumption, then there is some
--     _sub_-derivation whose subject is also [t1], and we can reason by
--     induction until we finally bottom out at a use of [T_Abs].
-- 부분타입이 있는 STLC에서는 포섭으로도 값에 함수 타입을 부여할 수 있어 같은 논증을 곧바로 쓸 수
-- 없다. 그래도 [Gamma |-- t1 \in T11->T12]를 유도한 마지막 규칙이 포섭이라면 같은 [t1]에 대한 하위
-- 유도가 있다. 귀납적으로 따라가면 결국 [T_Abs]에 도달한다.
-- 
--     This bit of reasoning is packaged up in the following lemma, which
--     tells us the possible "canonical forms" (i.e., values) of function
--     type. *)
-- 이 논증을 다음 보조정리로 묶는다. 함수 타입의 값이 어떤 표준형을 취할 수 있는지를 말해 주는
-- 정리다.
-- 
-- (** **** Exercise: 3 stars, standard, optional (canonical_forms_of_arrow_types) *)
-- **** 연습문제: 별 3개, 표준, 선택 (canonical_forms_of_arrow_types)
-- Lemma canonical_forms_of_arrow_types : forall Gamma s T1 T2,
--   <{ Gamma |-- s \in T1->T2 }> ->
--   value s ->
--   exists x S1 s2,
--      s = <{\x:S1,s2}>.
-- Proof with eauto.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Similarly, the canonical forms of type [Bool] are the constants
--     [tm_true] and [tm_false]. *)
-- 마찬가지로 [Bool] 타입의 표준형은 [tm_true]와 [tm_false] 두 상수다.
-- 
-- Lemma canonical_forms_of_Bool : forall Gamma s,
--   <{ Gamma |-- s \in Bool }> ->
--   value s ->
--   s = tm_true \/ s = tm_false.
-- Proof with eauto.
--   intros Gamma s Hty Hv.
--   remember <{{ Bool }}> as T.
--   induction Hty; try solve_by_invert...
--   - (* T_Sub *)
--     subst. apply sub_inversion_Bool in H. subst...
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Progress *)
-- ** 진행성
-- 
-- (** The proof of progress now proceeds just like the one for the
--     pure STLC, except that in several places we invoke canonical forms
--     lemmas...
-- 이제 몇 군데에서 표준형 보조정리를 사용하는 것만 빼면 순수 STLC와 같은 방식으로 진행성을 증명할
-- 수 있다.
-- 
--     _Theorem_ (Progress): For any term [t] and type [T], if [empty |--
--     t \in T] then [t] is a value or [t --> t'] for some term [t'].
-- 정리(진행성). 임의의 항 [t]와 타입 [T]에 대해 [empty |-- t \in T]이면 [t]는 값이거나 어떤 항
-- [t']에 대해 [t --> t']이다.
-- 
--     _Proof_: Let [t] and [T] be given, with [empty |-- t \in T].
--     Proceed by induction on the typing derivation.
-- 증명. [empty |-- t \in T]인 [t]와 [T]가 주어졌다고 하자. 타입 부여 유도에 귀납법을 적용한다.
-- 
--     The cases for [T_Abs], [T_Unit], [T_True] and [T_False] are
--     immediate because abstractions, [unit], [true], and
--     [false] are already values.  The [T_Var] case is vacuous
--     because variables cannot be typed in the empty context.  The
--     remaining cases are more interesting:
-- 추상과 [unit], [true], [false]는 이미 값이므로 [T_Abs], [T_Unit], [T_True], [T_False]는 바로
-- 성립한다. 빈 문맥에서는 변수에 타입을 부여할 수 없어 [T_Var]인 경우는 발생하지 않는다. 나머지
-- 경우를 살펴보자.
-- 
--     - If the last step in the typing derivation uses rule [T_App],
--       then there are terms [t1] [t2] and types [T1] and [T2] such that
--       [t = t1 t2], [T = T2], [empty |-- t1 \in T1 -> T2], and [empty
--       |-- t2 \in T1].  Moreover, by the induction hypothesis, either
--       [t1] is a value or it steps, and either [t2] is a value or it
--       steps.  There are three possibilities to consider:
-- - 마지막 규칙이 [T_App]이면 항 [t1], [t2]와 타입 [T1], [T2]가 존재해 [t = t1 t2], [T = T2],
-- [empty |-- t1 \in T1 -> T2], [empty |-- t2 \in T1]이다. 귀납 가설에 따라 [t1]과 [t2]는 각각
-- 값이거나 한 단계 진행할 수 있다. 세 경우로 나뉜다.
-- 
--       - First, suppose [t1 --> t1'] for some term [t1'].  Then [t1
--         t2 --> t1' t2] by [ST_App1].
-- - 첫째, 어떤 항 [t1']에 대해 [t1 --> t1']라고 하자. 그러면 [ST_App1]에 의해 [t1 t2 --> t1' t2]이다.
-- 
--       - Second, suppose [t1] is a value and [t2 --> t2'] for some term
--         [t2'].  Then [t1 t2 --> t1 t2'] by rule [ST_App2] because [t1]
--         is a value.
-- - 둘째, [t1]이 값이고 어떤 항 [t2']에 대해 [t2 --> t2']라고 하자. [t1]이 값이므로 [ST_App2]에
-- 따라 [t1 t2 --> t1 t2']이다.
-- 
--       - Third, suppose [t1] and [t2] are both values.  By the
--         canonical forms lemma for arrow types, we know that [t1] has
--         the form [\x:S1,s2] for some [x], [S1], and [s2].  But then
--         [(\x:S1,s2) t2 --> [x:=t2]s2] by [ST_AppAbs], since [t2] is a
--         value.
-- - 셋째, [t1]과 [t2]가 모두 값이라고 하자. 함수 타입의 표준형 보조정리에 따라 어떤 [x], [S1],
-- [s2]가 있어 [t1]은 [\x:S1,s2] 형태다. [t2]가 값이므로 [ST_AppAbs]에 의해
-- [(\x:S1,s2) t2 --> [x:=t2]s2]이다.
-- 
--     - If the final step of the derivation uses rule [T_If], then
--       there are terms [t1], [t2], and [t3] such that [t = if t1
--       then t2 else t3], with [empty |-- t1 \in Bool] and with [empty
--       |-- t2 \in T] and [empty |-- t3 \in T].  Moreover, by the
--       induction hypothesis, either [t1] is a value or it steps.
-- - 마지막 규칙이 [T_If]이면 항 [t1], [t2], [t3]가 존재해 [t = if t1 then t2 else t3]이고
-- [empty |-- t1 \in Bool], [empty |-- t2 \in T], [empty |-- t3 \in T]이다. 귀납 가설에 따라 [t1]은
-- 값이거나 한 단계 진행할 수 있다.
-- 
--        - If [t1] is a value, then by the canonical forms lemma for
--          booleans, either [t1 = true] or [t1 = false].  In
--          either case, [t] can step, using rule [ST_IfTrue] or
--          [ST_IfFalse].
-- - [t1]이 값이면 불리언의 표준형 보조정리에 따라 [t1 = true]이거나 [t1 = false]이다. 어느 쪽이든
-- [ST_IfTrue]나 [ST_IfFalse] 규칙에 따라 [t]가 한 단계 진행할 수 있다.
-- 
--        - If [t1] can step, then so can [t], by rule [ST_If].
-- - [t1]이 한 단계 진행할 수 있으면 [ST_If]에 따라 [t]도 진행할 수 있다.
-- 
--     - If the final step of the derivation is by [T_Sub], then there is
--       a type [T2] such that [T1 <: T2] and [empty |-- t1 \in T1].  The
--       desired result is exactly the induction hypothesis for the
--       typing subderivation. *)
-- - 마지막 규칙이 [T_Sub]이면 어떤 타입 [T2]에 대해 [T1 <: T2]이고 [empty |-- t1 \in T1]이다.
-- 원하는 결론은 타입 부여 하위 유도에 대한 귀납 가설과 정확히 일치한다.
-- 
-- (** Formally: *)
-- 형식적으로 적으면 다음과 같다.
-- 
-- Theorem progress : forall t T,
--      <{ empty |-- t \in T }> ->
--      value t \/ exists t', t --> t'.
-- Proof with eauto.
--   intros t T Ht.
--   remember empty as Gamma.
--   induction Ht; subst Gamma; auto.
--   - (* T_Var *)
--     discriminate.
--   - (* T_App *)
--     right.
--     destruct IHHt1; subst...
--     + (* t1 is a value *)
-- t1은 값이다.
--       destruct IHHt2; subst...
--       * (* t2 is a value *)
-- t2가 값이다.
--         eapply canonical_forms_of_arrow_types in Ht1; [|assumption].
--         destruct Ht1 as [x [S1 [s2 H1]]]. subst.
--         exists (<{ [x:=t2]s2 }>)...
--       * (* t2 steps *)
-- t2가 한 단계 환원되는 경우
--         destruct H0 as [t2' Hstp]. exists <{ t1 t2' }>...
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       destruct H as [t1' Hstp]. exists <{ t1' t2 }>...
--   - (* T_If *)
--     right.
--     destruct IHHt1.
--     + (* t1 is a value *) eauto.
-- t1은 값이다.
--     + apply canonical_forms_of_Bool in Ht1; [|assumption].
--       destruct Ht1; subst...
--     + destruct H. rename x into t1'. eauto.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Inversion Lemmas for Typing *)
-- ** 타입 부여에 대한 역전 보조정리
-- 
-- (** The proof of the preservation theorem also becomes a little more
--     complex with the addition of subtyping.  The reason is that, as
--     with the "inversion lemmas for subtyping" above, there are a
--     number of facts about the typing relation that are immediate from
--     the definition in the pure STLC (formally: that can be obtained
--     directly from the [inversion] tactic) but that require real proofs
--     in the presence of subtyping because there are multiple ways to
--     derive the same [has_type] statement.
-- 부분타입이 추가되면 보존성의 증명도 조금 더 복잡해진다. 위에서 본 부분타입 역전 보조정리와
-- 비슷한 이유다. 순수 STLC에서는 타입 부여 관계의 여러 성질을 정의만 보고, 형식적으로는
-- [inversion] 전술만으로 곧바로 얻었다. 이제는 같은 [has_type] 판단을 여러 경로로 유도할 수 있어
-- 이런 성질에도 별도의 증명이 필요하다.
-- 
--     The following inversion lemma tells us that, if we have a
--     derivation of some typing statement [Gamma |-- \x:S1,t2 \in T] whose
--     subject is an abstraction, then there must be some subderivation
--     giving a type to the body [t2]. *)
-- 다음 역전 보조정리는 추상에 관한 타입 판단 [Gamma |-- \x:S1,t2 \in T]의 유도가 있으면 그 본문
-- [t2]에 타입을 부여하는 하위 유도도 존재한다는 내용이다.
-- 
-- (** _Lemma_: If [Gamma |-- \x:S1,t2 \in T], then there is a type [S2]
--     such that [x|->S1; Gamma |-- t2 \in S2] and [S1 -> S2 <: T].
-- 보조정리. [Gamma |-- \x:S1,t2 \in T]이면 [x|->S1; Gamma |-- t2 \in S2]이고 [S1 -> S2 <: T]인
-- 타입 [S2]가 존재한다.
-- 
--     Notice that the lemma does _not_ say, "then [T] itself is an arrow
--     type" -- this is tempting, but false!  (Why?) *)
-- 결론은 “[T] 자체가 함수 타입이다”가 아니다. 그럴듯하지만 거짓이다. 왜 그런지 생각해 보자.
-- 
-- (** _Proof_: Let [Gamma], [x], [S1], [t2] and [T] be given as
--      described.  Proceed by induction on the derivation of [Gamma |--
--      \x:S1,t2 \in T].  The cases for [T_Var] and [T_App] are vacuous
--      as those rules cannot be used to give a type to a syntactic
--      abstraction.
-- 증명. 조건에 맞는 [Gamma], [x], [S1], [t2], [T]가 주어졌다고 하자. [Gamma |-- \x:S1,t2 \in T]의
-- 유도에 귀납법을 적용한다. 구문상 추상인 항에 [T_Var]나 [T_App]로 타입을 부여할 수 없으므로 이 두
-- 경우는 발생하지 않는다.
-- 
--      - If the last step of the derivation is a use of [T_Abs] then
--        there is a type [T12] such that [T = S1 -> T12] and [x:S1;
--        Gamma |-- t2 \in T12].  Picking [T12] for [S2] gives us what we
--        need, since [S1 -> T12 <: S1 -> T12] follows from [S_Refl].
-- - 마지막 규칙이 [T_Abs]이면 어떤 타입 [T12]에 대해 [T = S1 -> T12]이고
-- [x:S1; Gamma |-- t2 \in T12]이다. [S_Refl]에 따라 [S1 -> T12 <: S1 -> T12]이므로 [S2]로 [T12]를
-- 택하면 된다.
-- 
--      - If the last step of the derivation is a use of [T_Sub] then
--        there is a type [S] such that [S <: T] and [Gamma |-- \x:S1,t2
--        \in S].  The IH for the typing subderivation tells us that there
--        is some type [S2] with [S1 -> S2 <: S] and [x:S1; Gamma |-- t2
--        \in S2].  Picking type [S2] gives us what we need, since [S1 ->
--        S2 <: T] then follows by [S_Trans]. *)
-- - 마지막 규칙이 [T_Sub]이면 어떤 타입 [S]에 대해 [S <: T]이고 [Gamma |-- \x:S1,t2 \in S]이다.
-- 타입 부여 하위 유도의 귀납 가설에서 [S1 -> S2 <: S]와 [x:S1; Gamma |-- t2 \in S2]를 만족하는
-- 타입 [S2]를 얻는다. [S_Trans]에 의해 [S1 -> S2 <: T]이므로 이 [S2]를 택하면 된다.
-- 
-- (** Formally: *)
-- 형식적으로 적으면 다음과 같다.
-- 
-- Lemma typing_inversion_abs : forall Gamma x S1 t2 T,
--      <{ Gamma |-- \x:S1,t2 \in T }> ->
--      exists S2,
--        <{{ S1->S2 }}> <: T
--        /\ <{ x |-> S1 ; Gamma |-- t2 \in S2 }>.
-- Proof with eauto.
--   intros Gamma x S1 t2 T H.
--   remember <{\x:S1,t2}> as t.
--   induction H;
--     inversion Heqt; subst; intros; try solve_by_invert.
--   - (* T_Abs *)
--     exists T1...
--   - (* T_Sub *)
--     destruct IHhas_type as [S2 [Hsub Hty]]...
--   Qed.
-- 
-- (** **** Exercise: 3 stars, standard, optional (typing_inversion_var) *)
-- **** 연습문제: 별 3개, 표준, 선택 (typing_inversion_var)
-- Lemma typing_inversion_var : forall Gamma (x:string) T,
--   <{ Gamma |-- x \in T }> ->
--   exists S,
--     Gamma x = Some S /\ S <: T.
-- Proof with eauto.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, optional (typing_inversion_app) *)
-- **** 연습문제: 별 3개, 표준, 선택 (typing_inversion_app)
-- Lemma typing_inversion_app : forall Gamma t1 t2 T2,
--   <{ Gamma |-- t1 t2 \in T2 }> ->
--   exists T1,
--     <{ Gamma |-- t1 \in T1->T2 }> /\
--     <{ Gamma |-- t2 \in T1 }>.
-- Proof with eauto.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- Lemma typing_inversion_unit : forall Gamma T,
--   <{ Gamma |-- unit \in T }> ->
--   <{{ Unit }}> <: T.
-- Proof with eauto.
--   intros Gamma T Htyp. remember <{ unit }> as tu.
--   induction Htyp;
--     inversion Heqtu; subst; intros...
-- Qed.
-- 
-- (** The inversion lemmas for typing and for subtyping between arrow
--     types can be packaged up as a useful "combination lemma" telling
--     us exactly what we'll actually require below. *)
-- 타입 부여의 역전 보조정리와 함수 타입 사이의 부분타입에 관한 역전 보조정리를 합치면 뒤에서
-- 필요한 성질을 정확하게 표현하는 하나의 보조정리를 얻는다.
-- 
-- Lemma abs_arrow : forall x S1 s2 T1 T2,
--   <{ empty |-- \x:S1,s2 \in T1->T2 }> ->
--   T1 <: S1
--   /\ <{ x |-> S1 |-- s2 \in T2 }>.
-- Proof with eauto.
--   intros x S1 s2 T1 T2 Hty.
--   apply typing_inversion_abs in Hty.
--   destruct Hty as [S2 [Hsub Hty1]].
--   apply sub_inversion_arrow in Hsub.
--   destruct Hsub as [U1 [U2 [Heq [Hsub1 Hsub2]]]].
--   injection Heq as Heq; subst...  Qed.
-- 
-- (* ================================================================= *)
-- (** ** Weakening *)
-- ** 약화
-- 
-- (** The weakening lemma is proved as in pure STLC. *)
-- 약화 보조정리는 순수 STLC에서와 같은 방법으로 증명한다.
-- 
-- Lemma weakening : forall Gamma Gamma' t T,
--      includedin Gamma Gamma' ->
--      <{ Gamma  |-- t \in T }> ->
--      <{ Gamma' |-- t \in T }>.
-- Proof.
--   intros Gamma Gamma' t T H Ht.
--   generalize dependent Gamma'.
--   induction Ht; eauto using includedin_update.
-- Qed.
-- 
-- Corollary weakening_empty : forall Gamma t T,
--      <{ empty |-- t \in T }> ->
--      <{ Gamma |-- t \in T }>.
-- Proof.
--   intros Gamma t T.
--   eapply weakening.
--   discriminate.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Substitution *)
-- ** 치환
-- 
-- (** When subtyping is involved proofs are generally easier
--     when done by induction on typing derivations, rather than on terms.
--     The _substitution lemma_ is proved as for pure STLC, but using
--     induction on the typing derivation this time (see Exercise
--     substitution_preserves_typing_from_typing_ind in StlcProp.v). *)
-- 부분타입이 있을 때는 항보다 타입 부여 유도에 귀납법을 적용하는 편이 대개 쉽다. 치환 보조정리는
-- 순수 STLC와 비슷하게 증명하되 이번에는 타입 부여 유도에 귀납한다(StlcProp.v의
-- substitution_preserves_typing_from_typing_ind 연습문제 참고).
-- 
-- Lemma substitution_preserves_typing : forall Gamma x U t v T,
--    <{ x |-> U ; Gamma |-- t \in T }> ->
--    <{ empty |-- v \in U }>  ->
--    <{ Gamma |-- [x:=v]t \in T }>.
-- Proof.
--   intros Gamma x U t v T Ht Hv.
--   remember (x |-> U; Gamma) as Gamma'.
--   generalize dependent Gamma.
--   induction Ht; intros Gamma' G; simpl; eauto.
--  (* FILL IN HERE *) Admitted.
-- 
-- (* ================================================================= *)
-- (** ** Preservation *)
-- ** 보존성
-- 
-- (** The proof of preservation now proceeds pretty much as in earlier
--     chapters, using the substitution lemma at the appropriate point
--     and the inversion lemma from above to extract structural
--     information from typing assumptions. *)
-- 보존성도 앞선 장과 거의 같은 방식으로 증명한다. 적절한 곳에서 치환 보조정리를 사용하고, 앞의
-- 역전 보조정리로 타입 부여 가설에서 항의 구조에 대한 정보를 얻는다.
-- 
-- (** _Theorem_ (Preservation): If [t], [t'] are terms and [T] is a type
--     such that [empty |-- t \in T] and [t --> t'], then [empty |-- t'
--     \in T].
-- 정리(보존성). 항 [t], [t']와 타입 [T]에 대해 [empty |-- t \in T]이고 [t --> t']이면
-- [empty |-- t' \in T]이다.
-- 
--     _Proof_: Let [t] and [T] be given such that [empty |-- t \in T].
--     We proceed by induction on the structure of this typing
--     derivation. The [T_Abs], [T_Unit], [T_True], and [T_False] cases
--     are vacuous because abstractions and constants don't step.  Case
--     [T_Var] is vacuous as well, since the context is empty.
-- 증명. [empty |-- t \in T]인 [t]와 [T]가 주어졌다고 하자. 이 타입 부여 유도의 구조에 귀납법을
-- 적용한다. 추상과 상수는 한 단계 진행하지 않으므로 [T_Abs], [T_Unit], [T_True], [T_False]인
-- 경우는 발생하지 않는다. 문맥이 비어 있으므로 [T_Var]인 경우도 없다.
-- 
--      - If the final step of the derivation is by [T_App], then there
--        are terms [t1] and [t2] and types [T1] and [T2] such that [t =
--        t1 t2], [T = T2], [empty |-- t1 \in T1 -> T2], and [empty |--
--        t2 \in T1].
-- - 마지막 규칙이 [T_App]이면 항 [t1], [t2]와 타입 [T1], [T2]가 존재하여 [t = t1 t2], [T = T2],
-- [empty |-- t1 \in T1 -> T2], [empty |-- t2 \in T1]이다.
-- 
--        By the definition of the step relation, there are three ways
--        [t1 t2] can step.  Cases [ST_App1] and [ST_App2] follow
--        immediately by the induction hypotheses for the typing
--        subderivations and a use of [T_App].
-- 한 단계 진행 관계의 정의에 따라 [t1 t2]가 진행하는 방법은 세 가지다. [ST_App1]과 [ST_App2]의
-- 경우는 타입 부여 하위 유도의 귀납 가설과 [T_App] 한 번으로 해결한다.
-- 
--        Suppose instead [t1 t2] steps by [ST_AppAbs].  Then [t1 =
--        \x:S,t12] for some type [S] and term [t12], and [t' =
--        [x:=t2]t12].
-- 이번에는 [ST_AppAbs]에 따라 [t1 t2]가 축약된다고 하자. 그러면 어떤 타입 [S]와 항 [t12]에 대해
-- [t1 = \x:S,t12]이고 [t' = [x:=t2]t12]이다.
-- 
--        By lemma [abs_arrow], we have [T1 <: S] and [x:S1 |-- s2 \in
--        T2].  It then follows by the substitution
--        lemma ([substitution_preserves_typing]) that [empty |-- [x:=t2]
--        t12 \in T2] as desired.
-- [abs_arrow]에 의해 [T1 <: S]이고 [x:S1 |-- s2 \in T2]이다. 치환 보조정리
-- [substitution_preserves_typing]을 적용하면 원하는 [empty |-- [x:=t2] t12 \in T2]를 얻는다.
-- 
--      - If the final step of the derivation uses rule [T_If], then
--        there are terms [t1], [t2], and [t3] such that [t = if t1 then
--        t2 else t3], with [empty |-- t1 \in Bool] and with [empty |--
--        t2 \in T] and [empty |-- t3 \in T].  Moreover, by the induction
--        hypothesis, if [t1] steps to [t1'] then [empty |-- t1' : Bool].
--        There are three cases to consider, depending on which rule was
--        used to show [t --> t'].
-- - 마지막 규칙이 [T_If]이면 항 [t1], [t2], [t3]가 존재하여 [t = if t1 then t2 else t3]이고
-- [empty |-- t1 \in Bool], [empty |-- t2 \in T], [empty |-- t3 \in T]이다. 귀납 가설에 따라 [t1]이
-- [t1']로 진행하면 [empty |-- t1' : Bool]이다. [t --> t']에 사용한 규칙에 따라 세 경우를 살펴본다.
-- 
--           - If [t --> t'] by rule [ST_If], then [t' = if t1' then t2
--             else t3] with [t1 --> t1'].  By the induction hypothesis,
--             [empty |-- t1' \in Bool], and so [empty |-- t' \in T] by
--             [T_If].
-- - [ST_If] 규칙으로 [t --> t']이면 [t' = if t1' then t2 else t3]이고 [t1 --> t1']이다. 귀납
-- 가설에 따라 [empty |-- t1' \in Bool]이므로 [T_If]에 의해 [empty |-- t' \in T]이다.
-- 
--           - If [t --> t'] by rule [ST_IfTrue] or [ST_IfFalse], then
--             either [t' = t2] or [t' = t3], and [empty |-- t' \in T]
--             follows by assumption.
-- - [ST_IfTrue] 또는 [ST_IfFalse]로 [t --> t']이면 [t' = t2]이거나 [t' = t3]이다. 어느 경우든
-- 가설에 의해 [empty |-- t' \in T]이다.
-- 
--      - If the final step of the derivation is by [T_Sub], then there
--        is a type [S] such that [S <: T] and [empty |-- t \in S].  The
--        result is immediate by the induction hypothesis for the typing
--        subderivation and an application of [T_Sub].  [] *)
-- - 마지막 규칙이 [T_Sub]이면 어떤 타입 [S]에 대해 [S <: T]이고 [empty |-- t \in S]이다. 타입 부여
-- 하위 유도의 귀납 가설에 [T_Sub]를 적용하면 결론을 얻는다. []
-- 
-- Theorem preservation : forall t t' T,
--      <{ empty |-- t \in T }> ->
--      t --> t'  ->
--      <{ empty |-- t' \in T }>.
-- Proof with eauto.
--   intros t t' T HT. generalize dependent t'.
--   remember empty as Gamma.
--   induction HT;
--        intros t' HE; subst;
--        try solve [inversion HE; subst; eauto].
--   - (* T_App *)
--     inversion HE; subst...
--     (* Most of the cases are immediate by induction,
--        and [eauto] takes care of them *)
-- 대부분의 경우는 귀납 가설에서 곧바로 따라오므로 [eauto]가 처리한다.
--     + (* ST_AppAbs *)
--       destruct (abs_arrow _ _ _ _ _ HT1) as [HA1 HA2].
--       apply substitution_preserves_typing with T0...
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Records, via Products and Top *)
-- ** 곱과 최상위 타입으로 표현하는 레코드
-- 
-- (** This formalization of the STLC with subtyping omits record
--     types for brevity.  If we want to deal with them more seriously,
--     we have two choices.
-- 지금까지 STLC에 부분타입을 추가하며 간결성을 위해 레코드 타입은 생략했다. 레코드를 본격적으로
-- 다루려면 두 방법 중 하나를 택할 수 있다.
-- 
--     First, we can treat them as part of the core language, writing
--     down proper syntax, typing, and subtyping rules for them.  Chapter
--     [RecordSub] shows how this extension works.
-- 첫째, 레코드를 핵심 언어의 일부로 취급하고 별도의 구문, 타입 부여 규칙, 부분타입 규칙을 작성할
-- 수 있다. [RecordSub] 장에서 이 확장을 다룬다.
-- 
--     On the other hand, if we are treating them as a derived form that
--     is desugared in the parser, then we shouldn't need any new rules:
--     we should just check that the existing rules for subtyping product
--     and [Unit] types give rise to reasonable rules for record
--     subtyping via this encoding. To do this, we just need to make one
--     small change to the encoding described earlier: instead of using
--     [Unit] as the base case in the encoding of tuples and the "don't
--     care" placeholder in the encoding of records, we use [Top].  So:
-- 둘째, 레코드를 파서가 풀어 쓰는 파생 형식으로 취급하면 새 규칙이 필요하지 않다. 기존 곱 타입과
-- [Unit] 타입의 부분타입 규칙에서 이 인코딩을 통해 합리적인 레코드 부분타입 규칙이 유도되는지
-- 확인하면 된다. 이를 위해 앞서 튜플 인코딩의 기저 사례와 레코드 인코딩에서 관심 없는 자리를
-- 채우는 데 쓴 [Unit]을 [Top]으로 바꾼다. 예를 들면 다음과 같다.
-- 
--     {a:Nat, b:Nat} ----> {Nat,Nat}       i.e., (Nat,(Nat,Top))
--     {c:Nat, a:Nat} ----> {Nat,Top,Nat}   i.e., (Nat,(Top,(Nat,Top)))
-- 
--     The encoding of record values doesn't change at all.  It is
--     easy (and instructive) to check that the subtyping rules above are
--     validated by the encoding. *)
-- 레코드 값의 인코딩은 바뀌지 않는다. 이 인코딩에서 앞의 부분타입 규칙들이 성립하는지 직접 확인해
-- 보면 어렵지 않으면서 좋은 연습이 된다.
-- 
-- (* ================================================================= *)
-- (** ** Exercises *)
-- ** 연습문제
-- 
-- (** **** Exercise: 2 stars, standard (variations)
-- **** 연습문제: 별 2개, 표준 (variations)
-- 
--     Each part of this problem suggests a different way of changing the
--     definition of the STLC with Unit and subtyping.  (These changes
--     are not cumulative: each part starts from the original language.)
--     In each part, list which properties (Progress, Preservation, both,
--     or neither) become false.  If a property becomes false, give a
--     counterexample.
-- 각 항목은 Unit과 부분타입을 갖춘 STLC의 정의를 바꾸는 한 가지 방법이다. 변경은 누적하지 않고
-- 매번 원래 언어에서 시작한다. 각 경우에 진행성과 보존성 중 어느 것이 깨지는지(하나, 둘 모두 또는
-- 둘 다 아님) 적자. 성질이 깨진다면 반례를 제시하자.
-- 
--     - Suppose we add the following typing rule:
-- - 다음 타입 부여 규칙을 추가한다고 하자.
-- 
--                            <{ Gamma |-- t \in S1->S2
--                     S1 <: T1     T1 <: S1      S2 <: T2
--                     -----------------------------------     (T_Funny1)
--                            <{ Gamma |-- t \in T1->T2
-- 
--     - Suppose we add the following reduction rule:
-- - 다음 축약 규칙을 추가한다고 하자.
-- 
--                              --------------------          (ST_Funny2)
--                              unit --> (\x:Top. x)
-- 
--     - Suppose we add the following subtyping rule:
-- - 다음 부분타입 규칙을 추가한다고 하자.
-- 
--                                ----------------            (S_Funny3)
--                                Unit <: Top->Top
-- 
--     - Suppose we add the following subtyping rule:
-- - 다음 부분타입 규칙을 추가한다고 하자.
-- 
--                                ----------------            (S_Funny4)
--                                Top->Top <: Unit
-- 
--     - Suppose we add the following reduction rule:
-- - 다음 축약 규칙을 추가한다고 하자.
-- 
--                              ---------------------        (ST_Funny5)
--                              (unit t) --> (t unit)
-- 
--     - Suppose we add the same reduction rule _and_ a new typing rule:
-- - 같은 축약 규칙에 다음 타입 부여 규칙까지 함께 추가한다고 하자.
-- 
--                              ---------------------        (ST_Funny5)
--                              (unit t) --> (t unit)
-- 
--                            ---------------------------     (T_Funny6)
--                            empty |-- unit \in Top->Top
-- 
--     - Suppose we _change_ the arrow subtyping rule to:
-- - 함수 타입의 부분타입 규칙을 다음처럼 변경한다고 하자.
-- 
--                           S1 <: T1   S2 <: T2
--                           -------------------              (S_Arrow')
--                           S1->S2 <: T1->T2
-- 
-- *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_variations : option (nat*string) := None.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Exercise: Adding Products *)
-- * 연습문제: 곱 추가하기
-- 
-- (** **** Exercise: 5 stars, standard (products)
-- **** 연습문제: 별 5개, 표준 (products)
-- 
--     Adding pairs, projections, and product types to the system we have
--     defined is a relatively straightforward matter.  Carry out this
--     extension by modifying the definitions and proofs above:
-- 지금까지 정의한 체계에 쌍, 사영, 곱 타입을 추가하는 일은 비교적 간단하다. 위의 정의와 증명을
-- 다음과 같이 수정해 확장하자.
-- 
--     - Constructors for pairs, first and second projections, and
--       product types have already been added to the definitions of
--       [ty] and [tm].  Also, the definition of substitution has been
--       extended.
-- - [ty]와 [tm] 정의에는 쌍, 첫 번째·두 번째 사영, 곱 타입의 생성자가 이미 들어 있다. 치환 정의도
-- 확장해 두었다.
-- 
--     - Extend the surrounding definitions accordingly (refer to chapter
--       [MoreSTLC]):
-- - [MoreSTLC] 장을 참고해 관련 정의를 알맞게 확장하자.
-- 
--         - value relation
-- - 값 관계
--         - operational semantics
-- - 연산 의미론
--         - typing relation
-- - 타입 부여 관계
-- 
--     - Extend the subtyping relation with this rule:
-- - 부분타입 관계에 다음 규칙을 추가한다.
-- 
--                         S1 <: T1    S2 <: T2
--                         --------------------   (S_Prod)
--                          S1 * S2 <: T1 * T2
-- 
--     - Extend the proofs of progress, preservation, and all their
--       supporting lemmas to deal with the new constructs.  (You'll also
--       need to add a couple of completely new lemmas.) *)
-- - 진행성과 보존성의 증명 및 그 보조정리들을 확장해 새 구문을 다룬다. 새 보조정리도 두어 개
-- 필요하다.
-- 
-- (* FILL IN HERE *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_products_value_step : option (nat*string) := None.
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_products_subtype_has_type : option (nat*string) := None.
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_products_progress : option (nat*string) := None.
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_products_preservation : option (nat*string) := None.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Formalized "Thought Exercises" *)
-- ** 사고 실험 형식화하기
-- 
-- (** The following are formal exercises based on the previous "thought
--     exercises." *)
-- 다음은 앞에서 비형식적으로 다룬 사고 실험을 바탕으로 한 형식적 연습문제다.
-- 
-- Module FormalThoughtExercises.
-- Import Examples.
-- Notation p := "p".
-- Notation a := "a".
-- 
-- Definition TF P := P \/ ~P.
-- 
-- (** **** Exercise: 1 star, standard, optional (formal_subtype_instances_tf_1a) *)
-- **** 연습문제: 별 1개, 표준, 선택 (formal_subtype_instances_tf_1a)
-- Theorem formal_subtype_instances_tf_1a:
--   TF (forall S T U V, S <: T -> U <: V ->
--          <{{ T->S }}> <: <{{ T->S }}>).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard, optional (formal_subtype_instances_tf_1b) *)
-- **** 연습문제: 별 1개, 표준, 선택 (formal_subtype_instances_tf_1b)
-- Theorem formal_subtype_instances_tf_1b:
--   TF (forall S T U V, S <: T -> U <: V ->
--          <{{ Top->U }}> <: <{{ S->Top }}>).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard, optional (formal_subtype_instances_tf_1c) *)
-- **** 연습문제: 별 1개, 표준, 선택 (formal_subtype_instances_tf_1c)
-- Theorem formal_subtype_instances_tf_1c:
--   TF (forall S T U V, S <: T -> U <: V ->
--          <{{ (C->C)->(A*B) }}> <: <{{ (C->C)->(Top*B) }}>).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard, optional (formal_subtype_instances_tf_1d) *)
-- **** 연습문제: 별 1개, 표준, 선택 (formal_subtype_instances_tf_1d)
-- Theorem formal_subtype_instances_tf_1d:
--   TF (forall S T U V, S <: T -> U <: V ->
--          <{{ T->(T->U) }}> <: <{{ S->(S->V) }}>).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard, optional (formal_subtype_instances_tf_1e) *)
-- **** 연습문제: 별 1개, 표준, 선택 (formal_subtype_instances_tf_1e)
-- Theorem formal_subtype_instances_tf_1e:
--   TF (forall S T U V, S <: T -> U <: V ->
--          <{{ (T->T)->U }}> <: <{{ (S->S)->V }}>).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard, optional (formal_subtype_instances_tf_1f) *)
-- **** 연습문제: 별 1개, 표준, 선택 (formal_subtype_instances_tf_1f)
-- Theorem formal_subtype_instances_tf_1f:
--   TF (forall S T U V, S <: T -> U <: V ->
--          <{{ ((T->S)->T)->U }}> <: <{{ ((S->T)->S)->V }}>).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard, optional (formal_subtype_instances_tf_1g) *)
-- **** 연습문제: 별 1개, 표준, 선택 (formal_subtype_instances_tf_1g)
-- Theorem formal_subtype_instances_tf_1g:
--   TF (forall S T U V, S <: T -> U <: V ->
--          <{{ S*V }}> <: <{{ T*U }}>).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (formal_subtype_instances_tf_2a) *)
-- **** 연습문제: 별 2개, 표준, 선택 (formal_subtype_instances_tf_2a)
-- Theorem formal_subtype_instances_tf_2a:
--   TF (forall S T,
--          S <: T ->
--          <{{ S->S }}> <: <{{ T->T }}>).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (formal_subtype_instances_tf_2b) *)
-- **** 연습문제: 별 2개, 표준, 선택 (formal_subtype_instances_tf_2b)
-- Theorem formal_subtype_instances_tf_2b:
--   TF (forall S,
--          S <: <{{ A->A }}> ->
--          exists T,
--            S = <{{ T->T }}> /\ T <: A).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (formal_subtype_instances_tf_2d)
-- **** 연습문제: 별 2개, 표준, 선택 (formal_subtype_instances_tf_2d)
-- 
--     Hint: Assert a generalization of the statement to be proved and
--     use induction on a type (rather than on a subtyping
--     derviation). *)
-- 힌트: 증명할 명제를 일반화해 따로 주장한 다음 부분타입 유도 대신 타입에 귀납법을 적용하자.
-- Theorem formal_subtype_instances_tf_2d:
--   TF (exists S,
--          S <: <{{ S->S }}>).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (formal_subtype_instances_tf_2e) *)
-- **** 연습문제: 별 2개, 표준, 선택 (formal_subtype_instances_tf_2e)
-- Theorem formal_subtype_instances_tf_2e:
--   TF (exists S,
--          <{{ S->S }}> <: S).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (formal_subtype_concepts_tfa) *)
-- **** 연습문제: 별 2개, 표준, 선택 (formal_subtype_concepts_tfa)
-- Theorem formal_subtype_concepts_tfa:
--   TF (exists T, forall S, S <: T).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (formal_subtype_concepts_tfb) *)
-- **** 연습문제: 별 2개, 표준, 선택 (formal_subtype_concepts_tfb)
-- Theorem formal_subtype_concepts_tfb:
--   TF (exists T, forall S, T <: S).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (formal_subtype_concepts_tfc) *)
-- **** 연습문제: 별 2개, 표준, 선택 (formal_subtype_concepts_tfc)
-- Theorem formal_subtype_concepts_tfc:
--   TF (exists T1 T2, forall S1 S2, <{{ S1*S2 }}> <: <{{ T1*T2 }}>).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (formal_subtype_concepts_tfd) *)
-- **** 연습문제: 별 2개, 표준, 선택 (formal_subtype_concepts_tfd)
-- Theorem formal_subtype_concepts_tfd:
--   TF (exists T1 T2, forall S1 S2, <{{ T1*T2 }}> <: <{{ S1*S2 }}>).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (formal_subtype_concepts_tfe) *)
-- **** 연습문제: 별 2개, 표준, 선택 (formal_subtype_concepts_tfe)
-- Theorem formal_subtype_concepts_tfe:
--   TF (exists T1 T2, forall S1 S2, <{{ S1->S2 }}> <: <{{ T1->T2 }}>).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (formal_subtype_concepts_tff) *)
-- **** 연습문제: 별 2개, 표준, 선택 (formal_subtype_concepts_tff)
-- Theorem formal_subtype_concepts_tff:
--   TF (exists T1 T2, forall S1 S2, <{{ T1->T2 }}> <: <{{ S1->S2 }}>).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (formal_subtype_concepts_tfg) *)
-- **** 연습문제: 별 2개, 표준, 선택 (formal_subtype_concepts_tfg)
-- 
-- Theorem formal_subtype_concepts_tfg:
--   TF (exists f : nat -> ty,
--          (forall i j, i <> j -> f i <> f j) /\
--          (forall i, f (S i) <: f i)).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (formal_subtype_concepts_tfh) *)
-- **** 연습문제: 별 2개, 표준, 선택 (formal_subtype_concepts_tfh)
-- Theorem formal_subtype_concepts_tfh:
--   TF (exists f : nat -> ty,
--          (forall i j, i <> j -> f i <> f j) /\
--          (forall i, f i <: f (S i))).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, optional (formal_proper_subtypes) *)
-- **** 연습문제: 별 3개, 표준, 선택 (formal_proper_subtypes)
-- Theorem formal_proper_subtypes:
--   TF (forall T,
--          ~(T = <{{ Bool }}> \/ (exists n, T = <{{ Base n }}>) \/ T = <{{ Unit }}>) ->
--          exists S,
--            S <: T /\ S <> T).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- 
-- End FormalThoughtExercises.
-- 
-- End STLCSub.
-- 
-- (* 2026-08-24 09:57 *)
