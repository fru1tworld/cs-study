import Std

namespace LF.ProofObjects

-- (** * ProofObjects: The Curry-Howard Correspondence *)
-- * ProofObjects: 커리-하워드 대응
--
-- Set Warnings "-notation-overridden,-notation-incompatible-prefix".
-- From LF Require Export IndProp.
--
-- (** "Algorithms are the computational content of proofs."
--     (Robert Harper) *)
-- “알고리즘은 증명에 담긴 계산적 내용이다.” (Robert Harper)
--
-- (** We have seen that Rocq has mechanisms both for _programming_,
--     using inductive data types like [nat] or [list] and functions over
--     these types, and for _proving_ properties of these programs, using
--     inductive propositions (like [ev]), implication, universal
--     quantification, and the like.  So far, we have mostly treated
--     these mechanisms as if they were quite separate, and for many
--     purposes this is a good way to think.  But we have also seen hints
--     that Rocq's programming and proving facilities are closely related.
--     For example, the keyword [Inductive] is used to declare both data
--     types and propositions, and [->] is used both to describe the type
--     of functions on data and logical implication.  This is not just a
--     syntactic accident!  In fact, programs and proofs in Rocq are
--     almost the same thing.  In this chapter we will study this connection
--     in more detail.
-- Rocq에서는 [nat]나 [list] 같은 귀납적 자료형과 그 위의 함수를 정의해 _프로그래밍_을 할 수 있다.
-- 또 [ev] 같은 귀납적 명제, 함의, 전칭 양화 등을 사용해 프로그램의 성질을 _증명_할 수 있다.
-- 지금까지는 이 두 작업이 별개인 것처럼 다뤘고, 많은 경우 그렇게 생각해도 좋다. 하지만 둘 사이에
-- 밀접한 관계가 있다는 단서도 이미 보았다. 자료형과 명제를 선언할 때 모두 [Inductive]를 쓰고,
-- 데이터를 다루는 함수의 타입과 논리적 함의를 나타낼 때 모두 [->]를 쓴다. 단순히 같은 기호를
-- 우연히 공유하는 것이 아니다. 실제로 Rocq에서 프로그램과 증명은 거의 같은 것이다. 이 장에서는 그
-- 관계를 자세히 살펴본다.
--
--     We have already seen the fundamental idea: provability in Rocq is
--     always witnessed by _evidence_.  When we construct the proof of a
--     basic proposition, we are actually building a tree of evidence,
--     which can be thought of as a concrete data structure.
-- 기본 생각은 이미 보았다. Rocq에서 어떤 명제가 증명 가능하다는 것은 항상 그 명제를 뒷받침하는
-- _근거_가 있다는 뜻이다. 기본 명제를 증명할 때 실제로 만드는 것은 근거들을 쌓아 올린 트리다. 이
-- 트리는 구체적인 자료구조로 볼 수 있다.
--
--     If the proposition is an implication like [A -> B], then its proof
--     is an evidence _transformer_: a recipe for converting evidence for
--     A into evidence for B.  So at a fundamental level, proofs are
--     simply programs that manipulate evidence. *)
-- [A -> B]와 같은 함의의 증명은 근거를 _변환하는 것_이다. A의 근거를 받으면 B의 근거를 만드는
-- 방법을 알려 준다. 이런 관점에서 증명은 근거를 다루는 프로그램이다.
--
-- (** Question: If evidence is data, what are propositions themselves?
-- 질문: 근거가 데이터라면 명제 자체는 무엇일까?
--
--     Answer: They are types! *)
-- 답: 타입이다!
--
-- (** Look again at the formal definition of the [ev] property.  *)
-- [ev]의 형식적 정의를 다시 살펴보자.
--
-- Inductive ev : nat -> Prop :=
--   | ev_0                       : ev 0
--   | ev_SS (n : nat) (H : ev n) : ev (S (S n)).
--

inductive Ev : Nat → Prop where
  | zero : Ev 0
  | step : Ev n → Ev (n + 2)

-- (** We can pronounce the ":" here as either "has type" or "is a proof
--     of."  For example, the second line in the definition of [ev]
--     declares that [ev_0 : ev 0].  Instead of "[ev_0] has type [ev 0],"
--     we can say that "[ev_0] is a proof of [ev 0]." *)
-- 여기서 :은 ‘다음 타입을 갖는다’로도, ‘다음 명제의 증명이다’로도 읽을 수 있다. 예를 들어 [ev]
-- 정의의 둘째 줄은 [ev_0 : ev 0]을 선언한다. “[ev_0]의 타입은 [ev 0]이다”라고 해도 되고, “[ev_0]은
-- [ev 0]의 증명이다”라고 해도 된다.
--
-- (** This pun between types and propositions -- between [:] as "has type"
--     and [:] as "is a proof of" or "is evidence for" -- is called the
--     _Curry-Howard correspondence_.  It proposes a deep connection
--     between the world of logic and the world of computation:
-- 타입과 명제의 이중 해석, 곧 [:]을 ‘이 타입을 갖는다’와 ‘이 명제의 증명 또는 근거다’로 읽을 수
-- 있다는 대응을 _커리-하워드 대응_이라 한다. 논리와 계산은 다음과 같이 깊이 연결되어 있다.
--
--                  propositions  ~  types
--                  proofs        ~  programs
--
--     See [Wadler 2015] (in Bib.v) for a brief history and modern exposition. *)
-- 이 대응의 간략한 역사와 현대적 설명은 [Wadler 2015](Bib.v 참조)에서 볼 수 있다.
--
-- (** Many useful insights follow from this connection.  To begin with,
--     it gives us a natural interpretation of the type of the [ev_SS]
--     constructor: *)
-- 이 연결을 이해하면 여러 성질이 자연스럽게 드러난다. 먼저 생성자 [ev_SS]의 타입을 다음과 같이
-- 읽을 수 있다.
--
-- Check ev_SS
--   : forall n,
--       ev n ->
--       ev (S (S n)).
--

#check (@Ev.step : ∀ {n}, Ev n → Ev (n+2))

-- (** This can be read "[ev_SS] is a constructor that takes two
--     arguments -- a number [n] and evidence for the proposition [ev
--     n] -- and yields evidence for the proposition [ev (S (S n))]." *)
-- “[ev_SS]는 수 [n]과 명제 [ev n]의 근거라는 두 인수를 받아, 명제 [ev (S (S n))]의 근거를 만드는
-- 생성자다.”
--
-- (** Now let's look again at an earlier proof involving [ev]. *)
-- 앞에서 [ev]를 사용해 작성한 증명을 다시 보자.
--
-- Theorem ev_4 : ev 4.
-- Proof.
--   apply ev_SS. apply ev_SS. apply ev_0. Qed.
--

theorem ev_4 : Ev 4 := by
  apply Ev.step
  apply Ev.step
  exact Ev.zero

-- (** Just as with ordinary data values and functions, we can use the
--     [Print] command to see the _proof object_ that results from this
--     proof script. *)
-- 일반적인 데이터 값이나 함수와 마찬가지로 [Print] 명령을 사용하면 이 증명 스크립트가 만들어 낸
-- _증명 객체_를 볼 수 있다.
--
-- Print ev_4.
-- (* ===> ev_4 = ev_SS 2 (ev_SS 0 ev_0)
--       : ev 4  *)
--

#print ev_4

-- (** Indeed, we can also write down this proof object directly,
--     with no need for a proof script at all: *)
-- 증명 스크립트 없이도 다음처럼 증명 객체를 직접 작성할 수 있다.
--
-- Check (ev_SS 2 (ev_SS 0 ev_0))
--   : ev 4.
--

#check (Ev.step (Ev.step Ev.zero) : Ev 4)

-- (** The expression [ev_SS 2 (ev_SS 0 ev_0)] instantiates the
--     parameterized constructor [ev_SS] with the specific arguments [2]
--     and [0] plus the corresponding proof objects for its premises [ev
--     2] and [ev 0].  Alternatively, we can think of [ev_SS] as a
--     primitive "evidence constructor" that, when applied to a
--     particular number, wants to be further applied to evidence that
--     this number is even; its type,
-- 식 [ev_SS 2 (ev_SS 0 ev_0)]는 매개변수가 있는 생성자 [ev_SS]에 구체적인 수 [2]와 [0], 그리고 각
-- 전제 [ev 2]와 [ev 0]의 증명 객체를 적용한다. [ev_SS]를 기본 ‘근거 생성자’로 보아도 된다. 특정한
-- 수를 적용하면 다음 인수로 그 수가 짝수라는 근거를 받는다. 바로 그 동작을 다음 타입이 나타낸다.
--
--       forall n, ev n -> ev (S (S n)),
--
--     expresses this functionality, in the same way that the polymorphic
--     type [forall X, list X] expresses the fact that the constructor
--     [nil] can be thought of as a function from types to empty lists
--     with elements of that type. *)
-- 이는 다형적 타입 [forall X, list X]가 생성자 [nil]의 동작을 나타내는 방식과 같다. [nil]도 타입을
-- 인수로 받아 그 타입의 원소를 담는 빈 리스트를 돌려주는 함수로 볼 수 있다.
--
-- (** We saw in the [Logic] chapter that we can use function
--     application syntax to instantiate universally quantified variables
--     in lemmas, as well as to supply evidence for assumptions that
--     these lemmas impose.  For instance: *)
-- [Logic] 장에서는 함수 적용 문법으로 보조정리의 전칭 변수에 값을 대입하거나 그 보조정리가
-- 요구하는 가정의 근거를 전달할 수 있다는 것을 배웠다. 예를 보자.
--
-- Theorem ev_4': ev 4.
-- Proof.
--   apply (ev_SS 2 (ev_SS 0 ev_0)).
-- Qed.
--
-- (* ################################################################# *)
-- (** * Proof Scripts *)
-- * 증명 스크립트
--

theorem ev_4' : Ev 4 := Ev.step (Ev.step Ev.zero)

-- (** The _proof objects_ we've been discussing lie at the core of how
--     Rocq operates.  When Rocq is following a proof script, what is
--     happening internally is that it is gradually constructing a proof
--     object -- a term whose type is the proposition being proved.  The
--     tactics between [Proof] and [Qed] tell it how to build up a term
--     of the required type.  To see this process in action, let's use
--     the [Show Proof] command to display the current state of the proof
--     tree at various points in the following tactic proof. *)
-- 지금까지 살펴본 _증명 객체_는 Rocq의 작동 원리에서 핵심을 차지한다. Rocq가 증명 스크립트를
-- 실행할 때는 내부에서 증명 객체, 즉 증명 중인 명제를 타입으로 갖는 항을 조금씩 만든다. [Proof]와
-- [Qed] 사이에 적는 전술은 해당 타입의 항을 만드는 방법을 지시한다. 다음 전술 증명의 여러 지점에서
-- [Show Proof]로 증명 트리의 상태를 살펴보자.
--
-- Theorem ev_4'' : ev 4.
-- Proof.
--   Show Proof.
--   apply ev_SS.
--   Show Proof.
--   apply ev_SS.
--   Show Proof.
--   apply ev_0.
--   Show Proof.
-- Qed.
--
-- (** At any given moment, Rocq has constructed a term with a
--     "hole" (indicated by [?Goal] here, and so on), and it knows what
--     type of evidence is needed to fill this hole.
-- 각 단계에서 Rocq가 만든 항에는 아직 채우지 않은 자리가 남아 있다. 여기서는 [?Goal] 등으로
-- 표시한다. Rocq는 그 자리를 채우는 데 어떤 타입의 근거가 필요한지 알고 있다.
--
--     Each hole corresponds to a subgoal, and the proof is
--     finished when there are no more subgoals.  At this point, the
--     evidence we've built is stored in the global context under the name
--     given in the [Theorem] command. *)
-- 빈자리 하나가 하위 목표 하나에 대응한다. 남은 하위 목표가 없으면 증명이 끝난다. 이때 완성한
-- 근거는 [Theorem] 명령에서 지정한 이름으로 전역 문맥에 저장된다.

-- show_term은 전술이 작성한 증명 항을 보여 준다.
theorem ev_4'' : Ev 4 := by
  show_term
    apply Ev.step
    apply Ev.step
    exact Ev.zero

--
-- (** Tactic proofs are convenient, but they are not essential in Rocq:
--     in principle, we can always just construct the required evidence
--     by hand. Then we can use [Definition] (rather than [Theorem]) to
--     introduce a global name for this evidence. *)
-- 전술 증명은 편리하지만 Rocq에서 꼭 필요한 것은 아니다. 원칙적으로는 언제나 필요한 근거를 직접
-- 만들 수 있다. 이 경우 [Theorem] 대신 [Definition]으로 근거에 전역 이름을 붙여도 된다.
--
-- Definition ev_4''' : ev 4 :=
--   ev_SS 2 (ev_SS 0 ev_0).

def ev_4''' : Ev 4 := .step (.step .zero)

--
-- (** All these different ways of building the proof lead to exactly the
--     same evidence being saved in the global environment. *)
-- 어떤 방법으로 증명을 작성하든 전역 환경에 저장되는 근거는 정확히 같다.
--
-- Print ev_4.
-- (* ===> ev_4    =   ev_SS 2 (ev_SS 0 ev_0) : ev 4 *)
-- Print ev_4'.
-- (* ===> ev_4'   =   ev_SS 2 (ev_SS 0 ev_0) : ev 4 *)
-- Print ev_4''.
-- (* ===> ev_4''  =   ev_SS 2 (ev_SS 0 ev_0) : ev 4 *)
-- Print ev_4'''.
-- (* ===> ev_4''' =   ev_SS 2 (ev_SS 0 ev_0) : ev 4 *)
--

#print ev_4
#print ev_4'
#print ev_4''
#print ev_4'''

-- (** **** Exercise: 2 stars, standard (eight_is_even)
-- **** 연습문제: 별 2개, 표준 (eight_is_even)
--
--     Give a tactic proof and a proof object showing that [ev 8]. *)
-- [ev 8]임을 보이는 전술 증명과 증명 객체를 각각 작성하라.
--
-- Theorem ev_8 : ev 8.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Definition ev_8' : ev 8
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- (** [] *)
--
-- (* ################################################################# *)

theorem ev_8 : Ev 8 := by sorry
def ev_8' : Ev 8 := by sorry

-- (** * Quantifiers, Implications, Functions *)
-- * 양화사, 함의, 함수
--
-- (** In Rocq's computational universe (where data structures and
--     programs live), there are two sorts of values that have arrows in
--     their types: _constructors_ introduced by [Inductive]ly defined
--     data types, and _functions_.
-- 자료구조와 프로그램을 다루는 Rocq의 계산 세계에는 타입에 화살표가 들어가는 값이 두 종류 있다.
-- [Inductive]로 정의한 자료형의 _생성자_와 _함수_다.
--
--     Similarly, in Rocq's logical universe (where we carry out proofs),
--     there are two ways of giving evidence for an implication:
--     constructors introduced by [Inductive]ly defined propositions,
--     and... functions! *)
-- 증명을 수행하는 Rocq의 논리 세계에서도 함의의 근거를 제시하는 방법이 두 가지다. [Inductive]로
-- 정의한 명제의 생성자를 써도 되고, 여기서도 함수를 써도 된다!
--
-- (** For example, consider this statement: *)
-- 예를 들어 다음 명제를 보자.
--
-- Theorem ev_plus4 : forall n, ev n -> ev (4 + n).
-- Proof.
--   intros n H. simpl.
--   apply ev_SS.
--   apply ev_SS.
--   apply H.
-- Qed.
--
-- (** What is the proof object corresponding to [ev_plus4]? *)
-- [ev_plus4]에 대응하는 증명 객체는 무엇일까?
--
-- (** We're looking for an expression whose _type_ is [forall n, ev n ->
--     ev (4 + n)] -- that is, a _function_ that takes two arguments (one
--     number and a piece of evidence) and returns a piece of evidence!
-- 찾으려는 식의 _타입_은 [forall n, ev n -> ev (4 + n)]이다. 즉, 수 하나와 근거 하나를 받아 다른
-- 근거를 반환하는 _함수_를 찾으면 된다.
--
--     Here it is: *)
-- 다음이 그 함수다.
--
-- Definition ev_plus4' : forall n, ev n -> ev (4 + n) :=
--   fun (n : nat) => fun (H : ev n) =>
--     ev_SS (S (S n)) (ev_SS n H).
--
-- (** Recall that [fun n => blah] means "the function that, given [n],
--     yields [blah]," and that Rocq treats [4 + n] and [S (S (S (S n)))]
--     as synonyms. Another equivalent way to write this definition is: *)
-- [fun n => blah]는 “[n]을 받으면 [blah]를 돌려주는 함수”라는 뜻이다. 또 Rocq는 [4 + n]과
-- [S (S (S (S n)))]을 같은 것으로 취급한다. 따라서 이 정의를 다음과 같이 써도 동치다.
--
-- Definition ev_plus4'' (n : nat) (H : ev n)
--                     : ev (4 + n) :=
--   ev_SS (S (S n)) (ev_SS n H).

theorem ev_plus4 (n : Nat) (h : Ev n) : Ev (4 + n) := by
  rw [Nat.add_comm 4 n]
  exact Ev.step (Ev.step h)
def ev_plus4' : ∀ n, Ev n → Ev (4+n) :=
  fun n h => Nat.add_comm n 4 ▸ Ev.step (Ev.step h)
def ev_plus4'' (n : Nat) (h : Ev n) : Ev (4+n) :=
  Nat.add_comm n 4 ▸ Ev.step (Ev.step h)

--

#check (ev_plus4'' : ∀ n, Ev n → Ev (4+n))

-- Check ev_plus4'' : forall n : nat, ev n -> ev (4 + n).
--
-- (** When we view the proposition being proved by [ev_plus4] as a
--     function type, one interesting point becomes apparent: The second
--     argument's type, [ev n], mentions the _value_ of the first
--     argument, [n].
-- [ev_plus4]가 증명하는 명제를 함수 타입으로 보면 흥미로운 점이 하나 드러난다. 두 번째 인수의 타입
-- [ev n] 안에 첫 번째 인수의 _값_인 [n]이 등장한다.
--
--     While such _dependent types_ are not found in most mainstream
--     programming languages, they can be quite useful in programming
--     too, as the flurry of activity in the functional programming
--     community over the past couple of decades demonstrates. *)
-- 이런 _의존 타입_은 대부분의 주류 프로그래밍 언어에는 없지만 프로그래밍에도 유용하다. 지난 수십
-- 년간 함수형 프로그래밍 분야에서 의존 타입을 활발히 연구해 온 데서도 이를 알 수 있다.
--
-- (** Notice that both implication ([->]) and quantification ([forall])
--     correspond to functions on evidence.  In fact, they are really the
--     same thing: [->] is just a shorthand for a degenerate use of
--     [forall] where there is no dependency, i.e., no need to give a
--     name to the type on the left-hand side of the arrow:
-- 함의([->])와 전칭 양화([forall])는 모두 근거를 다루는 함수에 대응한다. 사실 둘은 같은 원리다.
-- 뒤쪽 타입이 앞쪽 인수에 의존하지 않아 화살표 왼쪽 타입의 인수에 이름을 붙일 필요가 없는 경우,
-- [forall]을 줄여 쓴 표기가 [->]다.
--
--            forall (x:nat), nat
--         =  forall (_:nat), nat
--         =  nat          -> nat
-- *)
--
-- (** For example, consider this proposition: *)
-- 예를 들어 다음 명제를 보자.
--
-- Definition ev_plus2 : Prop :=
--   forall n, forall (E : ev n), ev (n + 2).
--
-- (** A proof term inhabiting this proposition would be a function
--     with two arguments: a number [n] and some evidence [E] that [n] is
--     even.  But the name [E] for this evidence is not used in the rest
--     of the statement of [ev_plus2], so it's a bit silly to bother
--     making up a name for it.  We could write it like this instead,
--     using the dummy identifier [_] in place of a real name: *)
-- 이 명제를 타입으로 갖는 증명 항은 두 인수를 받는 함수다. 하나는 수 [n]이고 다른 하나는 [n]이
-- 짝수라는 근거 [E]다. 그런데 [ev_plus2] 명제의 나머지 부분에는 [E]가 등장하지 않으므로 굳이
-- 이름을 지을 필요가 없다. 실제 이름 자리에 익명 식별자 [_]를 써서 다음처럼 적을 수 있다.
--
-- Definition ev_plus2' : Prop :=
--   forall n, forall (_ : ev n), ev (n + 2).
--
-- (** Or, equivalently, we can write it in a more familiar way: *)
-- 같은 내용을 더 익숙한 표기로 쓰면 다음과 같다.
--
-- Definition ev_plus2'' : Prop :=
--   forall n, ev n -> ev (n + 2).
--
-- (** In general, "[P -> Q]" is just syntactic sugar for
--     "[forall (_:P), Q]". *)
-- 일반적으로 [P -> Q]는 [forall (_:P), Q]를 간단히 적은 표기다.

def ev_plus2 : Prop := ∀ n, Ev n → Ev (n + 2)
def ev_plus2' : Prop := (n : Nat) → Ev n → Ev (n + 2)
def ev_plus2'' : Prop := ∀ n, ∀ (_ : Ev n), Ev (n + 2)

--
-- (* ################################################################# *)
-- (** * Programming with Tactics *)
-- * 전술로 프로그래밍하기
--
-- (** If we can build proofs by giving explicit terms rather than
--     executing tactic scripts, you may wonder whether we can build
--     _programs_ using tactics rather than by writing down explicit
--     terms.
-- 전술 스크립트를 실행하지 않고 항을 직접 제시해 증명을 만들 수 있다면, 반대로 항을 직접 쓰지 않고
-- 전술로 _프로그램_을 만들 수도 있을까?
--
--     Naturally, the answer is yes! *)
-- 물론 가능하다!
--
-- Definition add2 : nat -> nat.
-- intros n.
-- Show Proof.
-- apply S.
-- Show Proof.
-- apply S.
-- Show Proof.
-- apply n. Defined.
--
-- Print add2.

def add2 : Nat → Nat := by
  show_term
    intro n
    apply Nat.succ
    apply Nat.succ
    exact n

#print add2

-- (* ==>
--     add2 = fun n : nat => S (S n)
--           : nat -> nat
-- *)
--
-- Compute add2 2.

#eval add2 2

-- (* ==> 4 : nat *)
--
-- (** Notice that we terminated the [Definition] with a [.] rather than
--     with [:=] followed by a term.  This tells Rocq to enter _proof
--     scripting mode_ to build an object of type [nat -> nat].  Also, we
--     terminate the proof with [Defined] rather than [Qed]; this makes
--     the definition _transparent_ so that it can be used in computation
--     like a normally-defined function.  ([Qed]-defined objects are
--     opaque during computation.)
-- [Definition] 끝에 [:=]와 항을 적지 않고 [.]을 붙였다는 점을 보자. 이렇게 하면 Rocq는 _증명
-- 스크립트 모드_로 들어가 [nat -> nat] 타입의 객체를 만든다. 증명을 마칠 때도 [Qed] 대신 [Defined]를
-- 사용한다. 그러면 정의가 _투명_해져서 보통 함수처럼 계산에 사용할 수 있다. [Qed]로 정의한 객체는
-- 계산할 때 불투명하다.
--
--     This feature is mainly useful for writing functions with dependent
--     types, which we won't explore much further in this book.  But it
--     does illustrate the uniformity and orthogonality of the basic
--     ideas in Rocq. *)
-- 이 기능은 주로 의존 타입을 가진 함수를 작성할 때 유용하다. 이 책에서는 그런 함수를 더 깊이
-- 다루지는 않지만, 이 예만으로도 Rocq의 기본 원리가 서로 독립적으로, 또 일관되게 적용된다는 점을
-- 볼 수 있다.
--
-- (* ################################################################# *)
-- (** * Logical Connectives as Inductive Types *)
-- * 귀납적 타입으로 정의하는 논리 연결사
--
-- (** Inductive definitions are powerful enough to express most of the
--     logical connectives we have seen so far.  Indeed, only universal
--     quantification (with implication as a special case) is built into
--     Rocq; all the others are defined inductively.
-- 지금까지 본 논리 연결사는 대부분 귀납적 정의로 표현할 수 있다. 실제로 Rocq에 내장된 것은 전칭
-- 양화뿐이며, 함의는 그 특수한 경우다. 나머지 연결사는 모두 귀납적으로 정의한다.
--
--     Let's see how. *)
-- 어떻게 정의하는지 살펴보자.
--
-- Module Props.
--
-- (* ================================================================= *)
-- (** ** Conjunction *)
-- ** 논리곱
--
-- (** To prove that [P /\ Q] holds, we must present evidence for both
--     [P] and [Q].  Thus, it makes sense to define a proof object for
--     [P /\ Q] to consist of a pair of two proofs: one for [P] and
--     another one for [Q]. This leads to the following definition. *)
-- [P /\ Q]를 증명하려면 [P]의 근거와 [Q]의 근거를 모두 제시해야 한다. 따라서 [P /\ Q]의 증명
-- 객체를 [P]의 증명 하나와 [Q]의 증명 하나로 이루어진 순서쌍으로 정의하는 것이 자연스럽다. 이를
-- 정의하면 다음과 같다.
--
-- Module And.
--
-- Inductive and (P Q : Prop) : Prop :=
--   | conj : P -> Q -> and P Q.
--
-- Arguments conj [P] [Q].

inductive Conj (P Q : Prop) : Prop where
  | intro : P → Q → Conj P Q

--
-- Notation "P /\ Q" := (and P Q) : type_scope.
--
-- (** Notice the similarity with the definition of the [prod] type,
--     given in chapter [Poly]; the only difference is that [prod] takes
--     [Type] arguments, whereas [and] takes [Prop] arguments. *)
-- [Poly] 장의 [prod] 타입 정의와 비교해 보자. 유일한 차이는 [prod]가 [Type]에 속하는 인수를 받는
-- 데 비해 [and]는 [Prop]에 속하는 인수를 받는다는 점이다.
--

#print Prod

-- Print prod.
-- (* ===>
--    Inductive prod (X Y : Type) : Type :=
--    | pair : X -> Y -> X * Y. *)
--
-- (** This similarity should clarify why [destruct] and [intros]
--     patterns can be used on a conjunctive hypothesis.  Case analysis
--     allows us to consider all possible ways in which [P /\ Q] was
--     proved -- here just one (the [conj] constructor). *)
-- 이 유사성을 알면 논리곱 가정에 [destruct]와 [intros] 패턴을 적용할 수 있는 이유도 분명해진다.
-- 경우 분석은 [P /\ Q]의 증명이 만들어질 수 있는 모든 경우를 살피는데, 여기서는 [conj] 생성자를
-- 사용한 경우 하나뿐이다.
--
-- Theorem proj1' : forall P Q,
--   P /\ Q -> P.
-- Proof.
--   intros P Q HPQ. destruct HPQ as [HP HQ]. apply HP.
--   Show Proof.
-- Qed.
--
-- (** Similarly, the [split] tactic actually works for any inductively
--     defined proposition with exactly one constructor.  In particular,
--     it works for [and]: *)
-- 마찬가지로 [split] 전술은 생성자가 정확히 하나인 귀납적 명제라면 무엇에든 적용할 수 있다. 따라서
-- [and]에도 적용할 수 있다.
--
-- Lemma and_comm : forall P Q : Prop, P /\ Q <-> Q /\ P.
-- Proof.
--   intros P Q. split.
--   - intros [HP HQ]. split.
--     + apply HQ.
--     + apply HP.
--   - intros [HQ HP]. split.
--     + apply HP.
--     + apply HQ.
-- Qed.
--
-- End And.

theorem proj1' (h : Conj P Q) : P := by
  show_term
    cases h with | intro p _ => exact p
theorem and_comm (P Q : Prop) : Conj P Q ↔ Conj Q P := by
  constructor <;> intro h <;> cases h with | intro a b => exact .intro b a

--
-- (** This shows why the inductive definition of [and] can be
--     manipulated by tactics as we've been doing.  We can also use it to
--     build proofs directly, using pattern-matching.  For instance: *)
-- 지금까지 전술로 [and]를 다룰 수 있었던 이유가 이 귀납적 정의에 있다. 패턴 매칭으로 증명을 직접
-- 만들 수도 있다. 예를 보자.
--
-- Definition proj1'' P Q (HPQ : P /\ Q) : P :=
--   match HPQ with
--   | conj HP HQ => HP
--   end.
--
-- Definition and_comm'_aux P Q (H : P /\ Q) : Q /\ P :=
--   match H with
--   | conj HP HQ => conj HQ HP
--   end.
--
-- Definition and_comm' P Q : P /\ Q <-> Q /\ P :=
--   conj (and_comm'_aux P Q) (and_comm'_aux Q P).
--
-- (** **** Exercise: 2 stars, standard (conj_fact)
-- **** 연습문제: 별 2개, 표준 (conj_fact)
--
--     Construct a proof object for the following proposition. *)
-- 다음 명제의 증명 객체를 작성하라.
--
-- Definition conj_fact : forall P Q R, P /\ Q -> Q /\ R -> P /\ R
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.

def proj1'' (h : P ∧ Q) := h.left
def and_comm'_aux (h : P ∧ Q) : Q ∧ P := ⟨h.right, h.left⟩
def and_comm' (P Q : Prop) : P ∧ Q ↔ Q ∧ P := ⟨and_comm'_aux, and_comm'_aux⟩
def conj_fact (P Q R : Prop) : P ∧ Q → Q ∧ R → P ∧ R := by sorry

-- (** [] *)
--
-- (* ================================================================= *)
-- (** ** Disjunction *)
-- ** 논리합
--
-- (** The inductive definition of disjunction uses two constructors, one
--     for each side of the disjunction: *)
-- 논리합은 두 생성자로 귀납적으로 정의한다. 논리합의 왼쪽을 증명한 경우와 오른쪽을 증명한 경우가
-- 각각 한 생성자에 대응한다.
--
-- Module Or.
--
-- Inductive or (P Q : Prop) : Prop :=
--   | or_introl : P -> or P Q
--   | or_intror : Q -> or P Q.
--

inductive Disj (P Q : Prop) : Prop where
  | left : P → Disj P Q
  | right : Q → Disj P Q

-- Arguments or_introl [P] [Q].
-- Arguments or_intror [P] [Q].
--
-- Notation "P \/ Q" := (or P Q) : type_scope.
--
-- (** This declaration explains the behavior of the [destruct] tactic on
--     a disjunctive hypothesis, since the generated subgoals match the
--     shape of the [or_introl] and [or_intror] constructors. *)
-- 이 선언을 보면 논리합 가정에 [destruct]를 적용했을 때 하위 목표가 왜 그렇게 생기는지 알 수 있다.
-- 두 목표의 형태가 [or_introl]과 [or_intror] 생성자의 형태에 각각 대응하기 때문이다.
--
-- (** Once again, we can also directly write proof objects for theorems
--     involving [or], without resorting to tactics. *)
-- 여기서도 전술 없이 [or]가 등장하는 정리의 증명 객체를 직접 작성할 수 있다.
--
-- Definition inj_l : forall (P Q : Prop), P -> P \/ Q :=
--   fun P Q HP => or_introl HP.
--
-- Theorem inj_l' : forall (P Q : Prop), P -> P \/ Q.
-- Proof.
--   intros P Q HP. left. apply HP.
--   Show Proof.
-- Qed.
--
-- Definition or_elim : forall (P Q R : Prop), (P \/ Q) -> (P -> R) -> (Q -> R) -> R :=
--   fun P Q R HPQ HPR HQR =>
--     match HPQ with
--     | or_introl HP => HPR HP
--     | or_intror HQ => HQR HQ
--     end.
--
-- Theorem or_elim' : forall (P Q R : Prop), (P \/ Q) -> (P -> R) -> (Q -> R) -> R.
-- Proof.
--   intros P Q R HPQ HPR HQR.
--   destruct HPQ as [HP | HQ].
--   - apply HPR. apply HP.
--   - apply HQR. apply HQ.
-- Qed.
--
-- End Or.

def inj_l : P → Disj P Q := Disj.left
theorem inj_l' (p : P) : Disj P Q := by
  show_term
    apply Disj.left
    exact p
def or_elim {P Q R : Prop} (h : Disj P Q) (f : P → R) (g : Q → R) : R :=
  match h with
  | .left p => f p
  | .right q => g q
theorem or_elim' (P Q R : Prop) (h : Disj P Q) (hp : P → R) (hq : Q → R) : R := by
  cases h with
  | left p => exact hp p
  | right q => exact hq q

--
-- (** **** Exercise: 2 stars, standard (or_commut')
-- **** 연습문제: 별 2개, 표준 (or_commut')
--
--     Construct a proof object for the following proposition. *)
-- 다음 명제의 증명 객체를 작성하라.
--
-- Definition or_commut' : forall P Q, P \/ Q -> Q \/ P
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- (** [] *)

def or_commut' (P Q : Prop) : P ∨ Q → Q ∨ P := by sorry

--
-- (* ================================================================= *)
-- (** ** Existential Quantification *)
-- ** 존재 양화
--
-- (** To give evidence for an existential quantifier, we package a
--     witness [x] together with a proof that [x] satisfies the property
--     [P]: *)
-- 존재 명제의 근거를 제시하려면 증인 [x]와 그 [x]가 성질 [P]를 만족한다는 증명을 한데 묶는다.
--
-- Module Ex.
--
-- Inductive ex {A : Type} (P : A -> Prop) : Prop :=
--   | ex_intro : forall x : A, P x -> ex P.
--
-- Notation "'exists' x , p" :=
--   (ex (fun x => p))
--     (at level 200, right associativity) : type_scope.
--
-- End Ex.

inductive Ex {α : Type} (P : α → Prop) : Prop where
  | intro (a : α) : P a → Ex P

--
-- (** This probably needs a little unpacking.  The core definition is
--     for a type former [ex] that can be used to build propositions of
--     the form [ex P], where [P] itself is a _function_ from witness
--     values in the type [A] to propositions.  The [ex_intro]
--     constructor then offers a way of constructing evidence for [ex P],
--     given a witness [x] and a proof of [P x].
-- 정의를 조금 더 자세히 보자. 핵심은 [ex P] 꼴의 명제를 만드는 타입 형성자 [ex]다. 여기서 [P]
-- 자체는 [A] 타입의 증인 값을 명제로 보내는 _함수_다. 생성자 [ex_intro]는 증인 [x]와 [P x]의
-- 증명을 받아 [ex P]의 근거를 만든다.
--
--     The notation in the standard library is a slight extension of
--     the above, enabling syntactic forms such as [exists x y, P x y]. *)
-- 표준 라이브러리는 위 표기를 조금 확장해 [exists x y, P x y] 같은 형태로도 쓸 수 있게 한다.
--
-- (** The more familiar form [exists x, ev x] desugars to an expression
--     involving [ex]: *)
-- 익숙한 표기 [exists x, ev x]를 풀어 쓰면 [ex]가 들어간 다음 식이 된다.
--

#check (Ex (fun n => Ev n) : Prop)

-- Check ex (fun n => ev n) : Prop.
--
-- (** Here's how to define an explicit proof object involving [ex]: *)
-- [ex]를 사용해 증명 객체를 직접 정의하면 다음과 같다.
--
-- Definition some_nat_is_even : exists n, ev n :=
--   ex_intro ev 4 (ev_SS 2 (ev_SS 0 ev_0)).
--

def some_nat_is_even : ∃ n, Ev n := ⟨4, ev_4⟩

-- (** **** Exercise: 2 stars, standard (ex_ev_Sn)
-- **** 연습문제: 별 2개, 표준 (ex_ev_Sn)
--
--     Construct a proof object for the following proposition. *)
-- 다음 명제의 증명 객체를 작성하라.
--
-- Definition ex_ev_Sn : ex (fun n => ev (S n))
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- (** [] *)
--
-- (** To destruct existentials in a proof term we simply use match: *)
-- 증명 항 안에서 존재 명제의 근거를 분해할 때는 다음처럼 match를 쓰면 된다.
-- Definition dist_exists_or_term (X:Type) (P Q : X -> Prop) :
--   (exists x, P x \/ Q x) -> (exists x, P x) \/ (exists x, Q x) :=
--   fun H => match H with
--            | ex_intro _ x Hx =>
--                match Hx with
--                | or_introl HPx => or_introl (ex_intro _ x HPx)
--                | or_intror HQx => or_intror (ex_intro _ x HQx)
--                end
--            end.

def ex_ev_Sn : ∃ n, Ev (n+1) := by sorry
def dist_exists_or_term {α : Type} (P Q : α → Prop) :
    (∃ x, P x ∨ Q x) → (∃ x, P x) ∨ (∃ x, Q x)
  | ⟨x, .inl p⟩ => .inl ⟨x, p⟩
  | ⟨x, .inr q⟩ => .inr ⟨x, q⟩

--
-- (** **** Exercise: 2 stars, standard (ex_match)
-- **** 연습문제: 별 2개, 표준 (ex_match)
--
--     Construct a proof object for the following proposition: *)
-- 다음 명제의 증명 객체를 작성하라.
-- Definition ex_match : forall (A : Type) (P Q : A -> Prop),
--   (forall x, P x -> Q x) ->
--   (exists x, P x) -> (exists x, Q x)
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- (** [] *)
--
-- (* ================================================================= *)
-- (** ** [True] and [False] *)
-- ** [True]와 [False]
--
-- (** The inductive definition of the [True] proposition is simple: *)
-- 명제 [True]의 귀납적 정의는 간단하다.

def ex_match {α : Type} (P Q : α → Prop) :
    (∀ x, P x → Q x) → (∃ x, P x) → (∃ x, Q x) := by sorry

--
-- Inductive True : Prop :=
--   | I : True.
--
-- (** It has one constructor (so every proof of [True] is the same, so
--     being given a proof of [True] is not informative.) *)
-- 생성자는 하나뿐이다. 따라서 [True]의 증명은 모두 같고, 그 증명을 받아도 새로운 정보를 얻지는
-- 못한다.
--
-- (** **** Exercise: 1 star, standard (p_implies_true)
-- **** 연습문제: 별 1개, 표준 (p_implies_true)
--
--     Construct a proof object for the following proposition. *)
-- 다음 명제의 증명 객체를 작성하라.
--
-- Definition p_implies_true : forall P, P -> True
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- (** [] *)

inductive Truth : Prop where | intro
def p_implies_true (P : Prop) : P → Truth := by sorry

--
-- (** [False] is equally simple -- indeed, so simple it may look
--     syntactically wrong at first glance! *)
-- [False]의 정의도 간단하다. 얼핏 보면 문법이 잘못된 것처럼 보일 만큼 간단하다!
--
-- Inductive False : Prop := .
--
-- (** That is, [False] is an inductive type with _no_ constructors --
--     i.e., no way to build evidence for it. For example, there is
--     no way to complete the following definition such that it
--     succeeds. *)
-- [False]는 생성자가 _하나도 없는_ 귀납적 타입이다. 따라서 그 근거를 만들 방법도 없다. 예를 들어
-- 다음 정의는 어떤 식으로 채워도 성공하게 만들 수 없다.
--
-- Fail
--   Definition contra : False :=
--   42.
--

#check_failure (show False from (42 : Nat))

-- (** But it is possible to destruct [False] by pattern matching. There can
--     be no patterns that match it, since it has no constructors.  So
--     the pattern match also is so simple it may look syntactically
--     wrong at first glance. *)
-- 그렇지만 패턴 매칭으로 [False]를 분해할 수는 있다. 생성자가 없으므로 일치할 패턴도 없다. 이 패턴
-- 매칭 역시 처음 보면 문법이 잘못된 것처럼 보일 만큼 간단하다.
--
-- Definition false_implies_zero_eq_one : False -> 0 = 1 :=
--   fun contra => match contra with end.
--
-- (** Since there are no branches to evaluate, the [match] expression
--     can be considered to have any type we want, including [0 = 1].
--     Fortunately, it's impossible to ever cause the [match] to be
--     evaluated, because we can never construct a value of type [False]
--     to pass to the function. *)
-- 평가할 분기가 하나도 없으므로 [match] 식에는 [0 = 1]을 포함해 원하는 타입을 줄 수 있다. 다행히
-- 함수에 전달할 [False] 타입의 값을 만들 수 없으므로 이 [match]가 실제로 평가될 일은 결코 없다.
--
-- (** **** Exercise: 1 star, standard (ex_falso_quodlibet')
-- **** 연습문제: 별 1개, 표준 (ex_falso_quodlibet')
--
--     Construct a proof object for the following proposition. *)
-- 다음 명제의 증명 객체를 작성하라.
--
-- Definition ex_falso_quodlibet' : forall P, False -> P
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- (** [] *)
--
-- End Props.

inductive Falsity : Prop
def false_implies_zero_eq_one (h : Falsity) : 0 = 1 := nomatch h
def ex_falso_quodlibet' (P : Prop) : Falsity → P := by sorry

--
-- (* ################################################################# *)
-- (** * Equality *)
-- * 동등성
--
-- (** Even Rocq's equality relation is not built in.  We can define
--     it ourselves: *)
-- Rocq의 동등성 관계조차 내장된 것이 아니다. 다음처럼 직접 정의할 수 있다.
--
-- Module EqualityPlayground.
--
-- Inductive eq {X:Type} : X -> X -> Prop :=
--   | eq_refl : forall x, eq x x.
--
-- Notation "x == y" := (eq x y)
--                        (at level 70, no associativity)
--                      : type_scope.

inductive Equal {α : Type} : α → α → Prop where
  | refl (x : α) : Equal x x

--
-- (** The way to think about this definition (which is just a slight
--     variant of the standard library's) is that, given a set [X], it
--     defines a _family_ of propositions "[x] is equal to [y]," indexed
--     by pairs of values ([x] and [y]) from [X].  There is just one way
--     of constructing evidence for members of this family: applying the
--     constructor [eq_refl] to a type [X] and a single value [x : X],
--     which yields evidence that [x] is equal to [x].
-- 이 정의는 표준 라이브러리 정의를 조금 바꾼 것이다. 집합 [X]가 주어지면 “[x]와 [y]가 같다”라는
-- 명제들의 _족_을 정의하며, [X]에서 고른 값의 쌍([x]와 [y])이 각 명제를 가리키는 인덱스가 된다. 이
-- 명제족에서 근거를 만드는 방법은 하나뿐이다. 생성자 [eq_refl]에 타입 [X]와 값 하나 [x : X]를
-- 적용하면 [x]가 [x]와 같다는 근거를 얻는다.
--
--     Other types of the form [eq x y] where [x] and [y] are not the
--     same are thus uninhabited. *)
-- 따라서 [eq x y] 꼴이라도 [x]와 [y]가 같지 않으면 그 타입에는 값이 없다.
--
-- (** We can use [eq_refl] to construct evidence that, for example, [2 =
--     2].  Can we also use it to construct evidence that [1 + 1 = 2]?
--     Yes, we can.  Indeed, it is the very same piece of evidence!
-- [eq_refl]로 [2 = 2]의 근거를 만들 수 있다. 그렇다면 [1 + 1 = 2]의 근거도 만들 수 있을까? 그렇다.
-- 심지어 같은 근거를 그대로 쓰면 된다!
--
--     The reason is that Rocq treats as "the same" any two terms that are
--     _convertible_ according to a simple set of computation rules.
-- Rocq가 간단한 계산 규칙에 따라 서로 _변환 가능한_ 두 항을 ‘같다’고 취급하기 때문이다.
--
--     These rules, which are similar to those used by [Compute], include
--     evaluation of function application, inlining of definitions, and
--     simplification of [match]es.  *)
-- 이 규칙들은 [Compute]가 사용하는 규칙과 비슷하다. 함수 적용을 평가하고, 이름을 그 정의로 펼치고,
-- [match] 식을 단순화하는 규칙 등이 있다.
--
-- Lemma four: 2 + 2 == 1 + 3.
-- Proof.
--   apply eq_refl.
-- Qed.
--
-- (** The [reflexivity] tactic that we have used to prove
--     equalities up to now is essentially just shorthand for [apply
--     eq_refl].
-- 지금까지 등식을 증명할 때 사용한 [reflexivity] 전술은 본질적으로 [apply eq_refl]을 줄여 쓴
-- 것이다.
--
--     In tactic-based proofs of equality, the conversion rules are
--     normally hidden in uses of [simpl] (either explicit or implicit in
--     other tactics such as [reflexivity]).
-- 전술로 등식을 증명할 때는 변환 규칙이 보통 [simpl] 안에 숨어 있다. [simpl]을 직접 호출하기도
-- 하고 [reflexivity] 같은 다른 전술이 암묵적으로 호출하기도 한다.
--
--     But you can see them directly at work in the following explicit
--     proof objects: *)
-- 다음처럼 증명 객체를 직접 작성하면 변환 규칙이 작동하는 모습을 바로 확인할 수 있다.
--
-- Definition four' : 2 + 2 == 1 + 3 :=
--   eq_refl 4.
--
-- Definition singleton : forall (X:Type) (x:X), []++[x] == x::[]  :=
--   fun (X:Type) (x:X) => eq_refl [x].

theorem four : Equal (2+2) (1+3) := .refl 4
def four' : Equal (2+2) (1+3) := .refl 4
def singleton (x : α) : Equal ([] ++ [x]) (x :: []) := .refl [x]

--
-- (** We can also pattern-match on an equality proof: *)
-- 동등성의 증명에 패턴 매칭을 적용할 수도 있다.
-- Definition eq_add : forall (n1 n2 : nat), n1 == n2 -> (S n1) == (S n2) :=
--   fun n1 n2 Heq =>
--     match Heq with
--     | eq_refl n => eq_refl (S n)
--     end.
--
-- (** By pattern-matching against [n1 == n2], we obtain a term [n]
--     that replaces [n1] and [n2] in the type we have to produce, so
--     instead of [(S n1) == (S n2)], we now have to produce something
--     of type [(S n) == (S n)], which we establish by [eq_refl (S n)]. *)
-- [n1 == n2]에 패턴 매칭하면 증명해야 하는 타입에서 [n1]과 [n2]를 모두 대신하는 항 [n]을 얻는다.
-- 따라서 원래 목표 [(S n1) == (S n2)]가 [(S n) == (S n)] 꼴의 항을 만드는 문제로 바뀐다. 이 항은
-- [eq_refl (S n)]이다.
--
-- (** A tactic-based proof runs into some difficulties if we try to use
--     our usual repertoire of tactics, such as [rewrite] and
--     [reflexivity]. Those work with *setoid* relations that Rocq knows
--     about, such as [=], but not our [==]. We could prove to Rocq that
--     [==] is a setoid, but a simpler way is to use [destruct] and
--     [apply] instead. *)
-- 전술 증명에서는 익숙한 [rewrite]와 [reflexivity]를 쓰려고 하면 어려움이 생긴다. 이들은 [=]처럼
-- Rocq가 알고 있는 *세토이드(setoid)* 관계에는 작동하지만 직접 정의한 [==]에는 그대로 적용되지
-- 않는다. [==]가 세토이드임을 Rocq에 증명해도 되지만, 여기서는 [destruct]와 [apply]를 쓰는 편이
-- 간단하다.
--
-- Theorem eq_add' : forall (n1 n2 : nat), n1 == n2 -> (S n1) == (S n2).
-- Proof.
--   intros n1 n2 Heq.
--   Fail rewrite Heq. (* doesn't work for _our_ == relation *)
-- _우리가 정의한_ == 관계에는 작동하지 않는다.
--   destruct Heq as [n]. (* n1 and n2 replaced by n in the goal! *)
-- 목표에서 n1과 n2가 모두 n으로 바뀌었다!
--   Fail reflexivity. (* doesn't work for _our_ == relation *)
-- _우리가 정의한_ == 관계에는 작동하지 않는다.
--   apply eq_refl.
-- Qed.
--

def eq_add {a b : Nat} (h : Equal a b) : Equal (a+1) (b+1) := by
  cases h
  exact Equal.refl _

theorem eq_add' {a b : Nat} (h : Equal a b) : Equal (a+1) (b+1) := by
  fail_if_success rw [h]
  cases h
  fail_if_success exact Eq.refl _
  exact Equal.refl _

-- (** **** Exercise: 2 stars, standard (eq_cons)
-- **** 연습문제: 별 2개, 표준 (eq_cons)
--
--     Construct the proof object for the following theorem. Use pattern
--     matching on the equality hypotheses. *)
-- 다음 정리의 증명 객체를 작성하라. 동등성을 나타내는 가정에 패턴 매칭을 사용하라.
--
-- Definition eq_cons : forall (X : Type) (h1 h2 : X) (t1 t2 : list X),
--     h1 == h2 -> t1 == t2 -> h1 :: t1 == h2 :: t2
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.

def eq_cons {x y : α} {xs ys : List α} : Equal x y → Equal xs ys → Equal (x::xs) (y::ys) := by sorry

-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard (equality__leibniz_equality)
-- **** 연습문제: 별 2개, 표준 (equality__leibniz_equality)
--
--     The inductive definition of equality implies _Leibniz equality_:
--     what we mean when we say "[x] and [y] are equal" is that every
--     property on [P] that is true of [x] is also true of [y]. Prove
--     that. *)
-- 동등성의 귀납적 정의에서 _라이프니츠 동등성_이 따라온다. 즉, “[x]와 [y]가 같다”면 [x]에 대해
-- 참인 모든 성질 [P]가 [y]에 대해서도 참이다. 이를 증명하라.
--
-- Lemma equality__leibniz_equality : forall (X : Type) (x y: X),
--   x == y -> forall (P : X -> Prop), P x -> P y.
-- Proof.
--   (* FILL IN HERE *) Admitted.

theorem equality__leibniz_equality {x y : α} :
    Equal x y → ∀ P : α → Prop, P x → P y := by sorry

-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard (equality__leibniz_equality_term)
-- **** 연습문제: 별 2개, 표준 (equality__leibniz_equality_term)
--
--     Construct the proof object for the previous exercise.  All it
--     requires is anonymous functions and pattern-matching; the large
--     proof term constructed by tactics in the previous exercise is
--     needessly complicated. Hint: pattern-match as soon as possible. *)
-- 앞 연습문제의 증명 객체를 작성하라. 익명 함수와 패턴 매칭만 있으면 된다. 앞 문제의 전술이 만들어
-- 낸 큰 증명 항은 필요 이상으로 복잡하다. 힌트: 가능한 한 일찍 패턴 매칭을 적용하라.
-- Definition equality__leibniz_equality_term : forall (X : Type) (x y: X),
--     x == y -> forall P : (X -> Prop), P x -> P y
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.

def equality__leibniz_equality_term {x y : α} :
    Equal x y → ∀ P : α → Prop, P x → P y := by sorry

-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard, optional (leibniz_equality__equality)
-- **** 연습문제: 별 3개, 표준, 선택 (leibniz_equality__equality)
--
--     Show that, in fact, the inductive definition of equality is
--     _equivalent_ to Leibniz equality.  Hint: the proof is quite short;
--     about all you need to do is to invent a clever property [P] to
--     instantiate the antecedent.*)
-- 동등성의 귀납적 정의가 실제로 라이프니츠 동등성과 _동치_임을 보여라. 힌트: 증명은 아주 짧다.
-- 전건에 대입할 성질 [P]를 잘 고르는 것이 거의 전부다.
--
-- Lemma leibniz_equality__equality : forall (X : Type) (x y: X),
--   (forall P:X->Prop, P x -> P y) -> x == y.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)

theorem leibniz_equality__equality {x y : α} :
    (∀ P : α → Prop, P x → P y) → Equal x y := by sorry

--
-- End EqualityPlayground.
--
-- (* ================================================================= *)
-- (** ** Inversion, Again *)
-- ** inversion 다시 살펴보기
--
-- (** We've seen [inversion] used with both equality hypotheses and
--     hypotheses about inductively defined propositions.  Now that we've
--     seen that these are actually the same thing, we're in a position
--     to take a closer look at how [inversion] behaves.
-- 지금까지 등식 가정에도, 귀납적으로 정의한 명제의 가정에도 [inversion]을 사용했다. 이제 등식
-- 자체도 귀납적으로 정의한 명제라는 사실을 알았으니 [inversion]의 작동 방식을 더 자세히 살펴볼 수
-- 있다.
--
--     In general, the [inversion] tactic...
-- 일반적으로 [inversion] 전술은 다음과 같이 작동한다.
--
--     - takes a hypothesis [H] whose type [P] is inductively defined,
--       and
-- - 귀납적으로 정의된 타입 [P]에 속하는 가정 [H]를 받는다.
--
--     - for each constructor [C] in [P]'s definition,
-- - [P]의 정의에 등장하는 각 생성자 [C]마다 다음 작업을 한다.
--
--       - generates a new subgoal in which we assume [H] was
--         built with [C],
-- - [H]가 [C]로 만들어졌다고 가정하는 새 하위 목표를 만든다.
--
--       - adds the arguments (premises) of [C] to the context of
--         the subgoal as extra hypotheses,
-- - [C]의 인수(전제)들을 하위 목표의 문맥에 추가 가정으로 넣는다.
--
--       - matches the conclusion (result type) of [C] against the
--         current goal and calculates a set of equalities that must
--         hold in order for [C] to be applicable,
-- - [C]의 결론(결과 타입)을 현재 목표와 맞추어 보고, [C]를 적용할 수 있으려면 어떤 등식들이
-- 성립해야 하는지 구한다.
--
--       - adds these equalities to the context (and, for convenience,
--         rewrites them in the goal), and
-- - 그 등식들을 문맥에 추가하고, 편의를 위해 목표에도 적용해 다시 쓴다.
--
--       - if the equalities are not satisfiable (e.g., they involve
--         things like [S n = O]), immediately solves the subgoal. *)
-- - [S n = O] 같은 등식이 나와 등식들을 만족시킬 수 없다면 해당 하위 목표를 즉시 해결한다.
--
-- (** _Example_: If we invert a hypothesis built with [or], there are
--     two constructors, so two subgoals get generated.  The
--     conclusion (result type) of the constructor ([P \/ Q]) doesn't
--     place any restrictions on the form of [P] or [Q], so we don't get
--     any extra equalities in the context of the subgoal. *)
-- _예_: [or]로 만든 가정에 inversion을 적용하면 생성자가 두 개이므로 하위 목표도 두 개 생긴다. 두
-- 생성자의 결론(결과 타입)인 [P \/ Q]는 [P]나 [Q]의 형태를 제한하지 않으므로 하위 목표의 문맥에
-- 별도 등식은 추가되지 않는다.
--
-- (** _Example_: If we invert a hypothesis built with [and], there is
--     only one constructor, so only one subgoal gets generated.  Again,
--     the conclusion (result type) of the constructor ([P /\ Q]) doesn't
--     place any restrictions on the form of [P] or [Q], so we don't get
--     any extra equalities in the context of the subgoal.  The
--     constructor does have two arguments, though, and these can be seen
--     in the context in the subgoal. *)
-- _예_: [and]로 만든 가정은 생성자가 하나뿐이므로 하위 목표도 하나만 생긴다. 이번에도 생성자의
-- 결론(결과 타입)인 [P /\ Q]가 [P]나 [Q]의 형태를 제한하지 않으므로 별도 등식은 추가되지 않는다.
-- 다만 생성자에 인수가 두 개 있으므로 하위 목표의 문맥에서 이 두 인수를 볼 수 있다.
--
-- (** _Example_: If we invert a hypothesis built with [eq], there is
--     again only one constructor, so only one subgoal gets generated.
--     Now, though, the form of the [eq_refl] constructor does give us
--     some extra information: it tells us that the two arguments to [eq]
--     must be the same!  The [inversion] tactic adds this fact to the
--     context. *)
-- _예_: [eq]로 만든 가정도 생성자가 하나여서 하위 목표가 하나만 생긴다. 그러나 이번에는 [eq_refl]의
-- 형태에서 새로운 정보를 얻는다. [eq]의 두 인수가 같아야 한다는 것이다! [inversion]은 이 사실을
-- 문맥에 추가한다.
--
-- (* ################################################################# *)
-- (** * Rocq's Trusted Computing Base *)
-- * Rocq에서 신뢰해야 하는 기반
--
-- (** One question that arises with any automated proof assistant
--     is "why should we trust it?" -- i.e., what if there is a bug in
--     the implementation that renders all its reasoning suspect?
-- 자동화된 증명 보조기를 사용할 때면 “이 도구를 왜 믿어도 될까?”라는 질문이 생긴다. 구현에 버그가
-- 있어 도구가 내놓는 모든 추론을 의심해야 한다면 어떻게 할까?
--
--     While it is impossible to allay such concerns completely, the fact
--     that Rocq is based on the Curry-Howard correspondence gives it a
--     strong foundation. Because propositions are just types and proofs
--     are just terms, checking that an alleged proof of a proposition is
--     valid just amounts to _type-checking_ the term.  Type checkers are
--     relatively small and straightforward programs, so the "trusted
--     computing base" for Rocq -- the part of the code that we have to
--     believe is operating correctly -- is small too.
-- 이런 우려를 완전히 없앨 수는 없지만 Rocq에는 커리-하워드 대응이라는 든든한 토대가 있다. 명제는
-- 타입이고 증명은 항이므로, 어떤 항이 특정 명제의 올바른 증명인지 확인하는 일은 그 항의 _타입
-- 검사_로 귀결된다. 타입 검사기는 비교적 작고 구조가 단순한 프로그램이다. 따라서 Rocq가 올바르게
-- 작동한다고 믿기 위해 신뢰해야 하는 코드, 즉 ‘신뢰 컴퓨팅 기반(trusted computing base)’도 작다.
--
--     What must a typechecker do?  Its primary job is to make sure that
--     in each function application the expected and actual argument
--     types match, that the arms of a [match] expression are constructor
--     patterns belonging to the inductive type being matched over and
--     all arms of the [match] return the same type, and so on. *)
-- 타입 검사기는 무슨 일을 할까? 기본적으로 함수 적용마다 인수가 기대한 타입과 실제로 일치하는지
-- 확인한다. [match] 식의 각 분기가 분석 대상인 귀납적 타입의 생성자 패턴을 사용하는지, [match]의
-- 모든 분기가 같은 타입을 반환하는지도 검사한다.
--
-- (** There are a few additional wrinkles:
-- 여기에 고려할 사항이 몇 가지 더 있다.
--
--     First, since Rocq types can themselves be expressions, the checker
--     must normalize these (by using the computation rules) before
--     comparing them.
-- 첫째, Rocq에서는 타입 자체가 식일 수 있다. 따라서 검사기는 계산 규칙으로 타입을 정규화한 다음
-- 비교해야 한다.
--
--     Second, the checker must make sure that [match] expressions are
--     _exhaustive_.  That is, there must be an arm for every possible
--     constructor.  To see why, consider the following alleged proof
--     object: *)
-- 둘째, [match] 식이 _모든 경우를 다루는지_ 확인해야 한다. 가능한 생성자마다 분기가 있어야 한다는
-- 뜻이다. 왜 그런지 다음 증명 객체 후보를 보자.
--
-- Fail Definition or_bogus : forall P Q, P \/ Q -> P :=
--   fun (P Q : Prop) (A : P \/ Q) =>
--     match A with
--     | or_introl H => H
--     end.
--

-- 두 번째 생성자가 빠져서 패턴 매칭이 거절된다.
#check_failure (fun (P Q : Prop) (h : P ∨ Q) =>
  match h with
  | .inl p => p)

-- (** All the types here match correctly, but the [match] only
--     considers one of the possible constructors for [or].  Rocq's
--     exhaustiveness check will reject this definition.
-- 여기서는 모든 타입이 올바르게 맞아떨어지지만 [match]가 [or]의 생성자 중 하나만 고려한다. Rocq는
-- 모든 경우를 다루었는지 검사하는 단계에서 이 정의를 거부한다.
--
--     Third, the checker must make sure that each recursive function
--     terminates.  It does this using a syntactic check to make sure
--     that each recursive call is on a subexpression of the original
--     argument.  To see why this is essential, consider this alleged
--     proof: *)
-- 셋째, 각 재귀 함수가 종료하는지 확인해야 한다. 이를 위해 재귀 호출 때마다 원래 인수의 부분식에
-- 대해 호출하는지를 구문적으로 검사한다. 이 검사가 왜 꼭 필요한지 다음 증명 후보를 보자.
--
-- Fail Fixpoint infinite_loop {X : Type} (n : nat) {struct n} : X :=
--   infinite_loop n.
--
-- Fail Definition falso : False := infinite_loop 0.
--

-- 자기 자신을 동일한 인자로 호출하면 종료성을 증명할 수 없다.
/-- fail to show termination -/
#guard_msgs (substring := true) in
example : False :=
  let rec infiniteLoop (n : Nat) : False := infiniteLoop n
  infiniteLoop 0
#check_failure (show False from infiniteLoop 0)

-- (** Recursive function [infinite_loop] purports to return a
--     value of any type [X] that you would like.  (The [struct]
--     annotation on the function tells Rocq that it recurses on argument
--     [n], not [X].)  Were Rocq to allow [infinite_loop], then [falso]
--     would be definable, thus giving evidence for [False].  So Rocq rejects
--     [infinite_loop]. *)
-- 재귀 함수 [infinite_loop]는 원하는 어떤 타입 [X]에 대해서든 값을 반환한다고 주장한다. 함수의
-- [struct] 표기는 [X]가 아니라 인수 [n]에 대해 재귀 호출한다는 뜻이다. 만약 Rocq가 [infinite_loop]를
-- 허용하면 [falso]를 정의해 [False]의 근거를 만들 수 있다. 그래서 Rocq는 [infinite_loop]를
-- 거부한다.
--
-- (** Note that the soundness of Rocq depends only on the
--     correctness of this typechecking engine, not on the tactic
--     machinery.  If there is a bug in a tactic implementation (which
--     does happen occasionally), that tactic might construct an invalid
--     proof term.  But when you type [Qed], Rocq checks the term for
--     validity from scratch.  Only theorems whose proofs pass the
--     type-checker can be used in further proof developments.  *)
-- Rocq의 건전성은 전술을 구현한 코드가 아니라 이 타입 검사 엔진의 정확성에 달려 있다. 전술 구현에
-- 버그가 있으면(실제로 가끔 있다) 잘못된 증명 항을 만들 수 있다. 하지만 [Qed]를 입력하는 순간
-- Rocq는 그 항이 올바른지 처음부터 다시 검사한다. 타입 검사를 통과한 증명을 갖는 정리만 후속
-- 증명에 사용할 수 있다.
--
-- (* ################################################################# *)
-- (** * More Exercises *)
-- * 추가 연습문제
--
-- (** Most of the following theorems were already proved with tactics in
--     [Logic].  Now construct the proof objects for them
--     directly. *)
-- 다음 정리들은 대부분 [Logic] 장에서 전술로 증명했다. 이번에는 각각의 증명 객체를 직접 작성하라.
--
-- (** **** Exercise: 2 stars, standard (and_assoc) *)
-- **** 연습문제: 별 2개, 표준 (and_assoc)
-- Definition and_assoc : forall P Q R : Prop,
--     P /\ (Q /\ R) -> (P /\ Q) /\ R
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.

def and_assoc (P Q R : Prop) : P ∧ (Q ∧ R) → (P ∧ Q) ∧ R := by sorry

-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard (or_distributes_over_and) *)
-- **** 연습문제: 별 3개, 표준 (or_distributes_over_and)
-- Definition or_distributes_over_and : forall P Q R : Prop,
--     P \/ (Q /\ R) <-> (P \/ Q) /\ (P \/ R)
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.

def or_distributes_over_and (P Q R : Prop) : P ∨ (Q ∧ R) ↔ (P ∨ Q) ∧ (P ∨ R) := by sorry

-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard (negations) *)
-- **** 연습문제: 별 3개, 표준 (negations)
-- Definition double_neg : forall P : Prop,
--     P -> ~~P
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.

def double_neg (P : Prop) : P → ¬¬P := by sorry

--
-- Definition contradiction_implies_anything : forall P Q : Prop,
--     (P /\ ~P) -> Q
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.

def contradiction_implies_anything (P Q : Prop) : (P ∧ ¬P) → Q := by sorry

--
-- Definition de_morgan_not_or : forall P Q : Prop,
--     ~ (P \/ Q) -> ~P /\ ~Q
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.

def de_morgan_not_or (P Q : Prop) : ¬(P ∨ Q) → ¬P ∧ ¬Q := by sorry

-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard (currying) *)
-- **** 연습문제: 별 2개, 표준 (currying)
-- Definition curry : forall P Q R : Prop,
--     ((P /\ Q) -> R) -> (P -> (Q -> R))
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.

def curry (P Q R : Prop) : ((P ∧ Q) → R) → P → Q → R := by sorry

--
-- Definition uncurry : forall P Q R : Prop,
--     (P -> (Q -> R)) -> ((P /\ Q) -> R)
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.

def uncurry (P Q R : Prop) : (P → Q → R) → P ∧ Q → R := by sorry

-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Proof Irrelevance (Advanced) *)
-- * 증명 무관성(심화)
--
-- (** In [Logic] we saw that functional extensionality could be
--     added to Rocq. A similar notion about propositions can also
--     be defined (and added as an axiom, if desired): *)
-- [Logic] 장에서는 함수 외연성을 Rocq에 추가할 수 있다는 것을 보았다. 명제에 대해서도 비슷한
-- 개념을 정의할 수 있으며, 원한다면 공리로 추가할 수 있다.
--
-- Definition propositional_extensionality : Prop :=
--   forall (P Q : Prop), (P <-> Q) -> P = Q.

def propositional_extensionality : Prop := ∀ P Q : Prop, (P ↔ Q) → P = Q

--
-- (** Propositional extensionality asserts that if two propositions are
--     equivalent -- i.e., each implies the other -- then they are in
--     fact equal. The _proof objects_ for the propositions might be
--     syntactically different terms. But propositional extensionality
--     overlooks that, just as functional extensionality overlooks the
--     syntactic differences between functions. *)
-- 명제 외연성이란 두 명제가 동치, 즉 서로를 함의한다면 실제로 두 명제가 같다는 주장이다. 두 명제의
-- _증명 객체_는 구문적으로 다른 항일 수 있다. 그렇더라도 명제 외연성은 이 차이를 따지지 않는다.
-- 함수 외연성이 함수 사이의 구문적 차이를 따지지 않는 것과 같다.
--
-- (** **** Exercise: 1 star, advanced (pe_implies_or_eq)
-- **** 연습문제: 별 1개, 심화 (pe_implies_or_eq)
--
--     Prove the following consequence of propositional extensionality. *)
-- 명제 외연성에서 다음 결론이 따라옴을 증명하라.
--
-- Theorem pe_implies_or_eq :
--   propositional_extensionality ->
--   forall (P Q : Prop), (P \/ Q) = (Q \/ P).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)

theorem pe_implies_or_eq : propositional_extensionality → ∀ P Q : Prop, (P ∨ Q) = (Q ∨ P) := by sorry

--
-- (** **** Exercise: 1 star, advanced (pe_implies_true_eq)
-- **** 연습문제: 별 1개, 심화 (pe_implies_true_eq)
--
--     Prove that if a proposition [P] is provable, then it is equal to
--     [True] -- as a consequence of propositional extensionality. *)
-- 명제 외연성을 가정할 때, 명제 [P]를 증명할 수 있으면 [P]가 [True]와 같음을 증명하라.
--
-- Lemma pe_implies_true_eq :
--   propositional_extensionality ->
--   forall (P : Prop), P -> True = P.
-- Proof. (* FILL IN HERE *) Admitted.

theorem pe_implies_true_eq : propositional_extensionality → ∀ P : Prop, P → True = P := by sorry

-- (** [] *)
--
-- (** **** Exercise: 3 stars, advanced (pe_implies_pi)
-- **** 연습문제: 별 3개, 심화 (pe_implies_pi)
--
--     (Acknowledgment: this theorem and its proof technique are inspired
--     by Gert Smolka's manuscript Modeling and Proving in Computational
--     Type Theory Using the Coq Proof Assistant, 2021. *)
-- (출처: 이 정리와 증명 기법은 Gert Smolka의 2021년 원고 『Modeling and Proving in Computational
-- Type Theory Using the Coq Proof Assistant』에서 아이디어를 얻었다.)
--
-- (** Another, perhaps surprising, consequence of propositional
--     extensionality is that it implies _proof irrelevance_, which
--     asserts that all proof objects for a proposition are equal.*)
-- 명제 외연성에서 따라오는 또 하나의, 다소 뜻밖일 수 있는 결과는 _증명 무관성_이다. 하나의 명제에
-- 대한 모든 증명 객체가 서로 같다는 뜻이다.
--
-- Definition proof_irrelevance : Prop :=
--   forall (P : Prop) (pf1 pf2 : P), pf1 = pf2.

def proof_irrelevance : Prop := ∀ (P : Prop) (a b : P), a = b

--
-- (** Prove that fact. Use [pe_implies_true_eq] to establish that the
--     proposition [P] in [proof_irrelevance] is equal to [True]. Leverage
--     that equality to establish that both proof objects [pf1] and
--     [pf2] must be just [I]. *)
-- 이를 증명하라. [pe_implies_true_eq]로 [proof_irrelevance]의 명제 [P]가 [True]와 같음을 보인 뒤,
-- 그 등식을 이용해 두 증명 객체 [pf1]과 [pf2]가 모두 [I]일 수밖에 없음을 보여라.
--
-- Theorem pe_implies_pi :
--   propositional_extensionality -> proof_irrelevance.
-- Proof. (* FILL IN HERE *) Admitted.

theorem pe_implies_pi : propositional_extensionality → proof_irrelevance := by sorry

-- (** [] *)
--
-- (* 2026-08-24 09:55 *)

end LF.ProofObjects
