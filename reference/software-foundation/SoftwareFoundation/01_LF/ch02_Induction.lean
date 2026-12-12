/-
# 02. Induction: Proof by Induction

# 02. Induction: 귀납법으로 증명하기

원문: https://softwarefoundations.cis.upenn.edu/lf-current/Induction.html
`simp`, `omega` 같은 자동화 대신 `induction`, `rw`, `rfl`로 직접 증명해 보는 것을 권장한다.
-/
import SoftwareFoundation.«01_LF».ch01_Basics

namespace LF.Induction



open LF.Basics (even eqb leb Bin incr binToNat)

-- (** * Induction: Proof by Induction *)
-- * Induction: 귀납법으로 증명하기
--
-- (* ################################################################# *)
-- (** * Separate Compilation *)
-- * 분리 컴파일
--
-- (** Before getting started on this chapter, we need to import
--     all of our definitions from the previous chapter: *)
-- 이 장을 시작하기 전에 앞 장에서 작성한 정의를 모두 불러온다.
--
-- From LF Require Export Basics.
--
-- (** For this [Require] command to work, Rocq needs to be able to
--     find a compiled version of the previous chapter ([Basics.v]).
--     This compiled version, called [Basics.vo], is analogous to the
--     [.class] files compiled from [.java] source files and the [.o]
--     files compiled from [.c] files.
-- [Require]가 동작하려면 Rocq가 이전 장의 파일 [Basics.v]를 컴파일한 결과를 찾을 수 있어야 한다.
-- 그 결과물인 [Basics.vo]는 [.java] 소스를 컴파일한 [.class] 파일이나 [.c] 파일을 컴파일한 [.o]
-- 파일에 해당한다.
--
--     To compile [Basics.v] and obtain [Basics.vo], first make sure that
--     the files [Basics.v], [Induction.v], and [_CoqProject] are in
--     the current directory.
-- [Basics.v]를 컴파일해 [Basics.vo]를 얻으려면 먼저 현재 디렉터리에 [Basics.v], [Induction.v],
-- [_CoqProject]가 있는지 확인한다.
--
--     The [_CoqProject] file should contain just the following line:
-- [_CoqProject]에는 다음 한 줄만 들어 있어야 한다.
--
--       -Q . LF
--
--     This maps the current directory ("[.]", which contains [Basics.v],
--     [Induction.v], etc.) to the prefix (or "logical directory")
--     "[LF]". Proof General, CoqIDE, and VSCoq read [_CoqProject]
--     automatically, to find out to where to look for the file
--     [Basics.vo] corresponding to the library [LF.Basics].
-- 이 설정은 [Basics.v], [Induction.v] 등이 있는 현재 디렉터리 [.]를 접두사, 즉 논리 디렉터리인
-- [LF]에 대응시킨다. Proof General, CoqIDE, VSCoq는 [_CoqProject]를 자동으로 읽고, 라이브러리
-- [LF.Basics]에 대응하는 [Basics.vo] 파일을 어디서 찾을지 알아낸다.
--
--     Once the files are in place, there are various ways to build
--     [Basics.vo] from an IDE, or you can build it from the command
--     line.  From an IDE...
-- 파일이 제자리에 있으면 IDE나 명령줄에서 [Basics.vo]를 빌드할 수 있다. IDE에서는 다음과 같이
-- 한다.
--
--      - In Proof General: The compilation can be made to happen
--        automatically when you submit the [Require] line above to PG, by
--        setting the emacs variable [coq-compile-before-require] to [t].
--        This can also be found in the menu: "Coq" > "Auto Compilation" >
--        "Compile Before Require".
-- - Proof General에서는 Emacs 변수 [coq-compile-before-require]를 [t]로 설정한다. 그러면 위의
-- [Require] 줄을 Proof General에 전달할 때 자동으로 컴파일한다. 메뉴에서는 “Coq” > “Auto
-- Compilation” > “Compile Before Require”에 해당한다.
--
--      - In CoqIDE: One thing you can do on all platforms is open
--        [Basics.v]; then, in the "Compile" menu, click on "Compile Buffer".
-- - CoqIDE에서는 운영체제에 관계없이 [Basics.v]를 연 다음 “Compile” 메뉴의 “Compile Buffer”를
-- 누르면 된다.
--
--      - For VSCode users, open the terminal pane at the bottom and then
--        follow the command line instructions below.  (If you downloaded
--        the project setup .tgz file, just doing `make` should build all
--        the code.)
-- - VSCode에서는 아래쪽 터미널 창을 열고 이어지는 명령줄 안내를 따른다. 프로젝트 설정 .tgz 파일을
-- 내려받았다면 `make`만 실행해도 전체 코드가 빌드된다.
--
--     To compile [Basics.v] from the command line...
-- 명령줄에서 [Basics.v]를 컴파일하는 방법은 다음과 같다.
--
--      - First, generate a [Makefile] using the [rocq makefile] utility,
--        which comes installed with Rocq. (If you obtained the whole volume as
--        a single archive, a [Makefile] should already exist and you can
--        skip this step.)
-- - 먼저 Rocq와 함께 설치되는 [rocq makefile]로 [Makefile]을 생성한다. 한 권 전체를 압축 파일로
-- 받았다면 [Makefile]이 이미 있으므로 이 단계는 생략한다.
--
--          rocq makefile -f _CoqProject *.v -o Makefile
--
--        You should rerun that command whenever you add or remove
--        Rocq files in this directory.
-- 이 디렉터리에 Rocq 파일을 추가하거나 삭제할 때마다 명령을 다시 실행한다.
--
--      - Now you can compile [Basics.v] by running [make] with the
--        corresponding [.vo] file as a target:
-- - 이제 [make]에 해당 [.vo] 파일을 대상으로 지정하면 [Basics.v]를 컴파일할 수 있다.
--
--          make Basics.vo
--
--        All files in the directory can be compiled by giving no
--        arguments:
-- 인수를 생략하면 디렉터리의 파일을 전부 컴파일한다.
--
--          make
--
--      - Under the hood, [make] uses the Rocq compiler, [rocq compile].  You can
--        also run [rocq compile] directly:
-- - 내부에서 [make]는 Rocq 컴파일러인 [rocq compile]을 사용한다. [rocq compile]을 직접 실행해도
-- 된다.
--
--          rocq compile -Q . LF Basics.v
--
--      - Since [make] also calculates dependencies between source files
--        to compile them in the right order, [make] should generally be
--        preferred over running [rocq compile] explicitly.  But as a last (but
--        not terrible) resort, you can simply compile each file manually
--        as you go.  For example, before starting work on the present
--        chapter, you would need to run the following command:
-- - 보통은 [rocq compile]을 직접 실행하기보다 [make]를 쓰는 편이 좋다. [make]가 소스 파일 사이의
-- 의존 관계를 계산해 올바른 순서로 컴파일하기 때문이다. 여의치 않다면 필요한 파일을 그때그때 직접
-- 컴파일해도 괜찮다. 예를 들어 이 장을 시작하기 전에는 다음 명령을 실행한다.
--
--         rocq compile -Q . LF Basics.v
--
--        Then, once you've finished this chapter, you'd do
-- 이 장을 마친 뒤에는 다음을 실행한다.
--
--         rocq compile -Q . LF Induction.v
--
--        to get ready to work on the next one.  If you ever remove the
--        .vo files, you'd need to give both commands again (in that
--        order).
-- 이렇게 하면 다음 장을 시작할 준비가 된다. .vo 파일을 삭제했다면 두 명령을 앞의 순서대로 다시
-- 실행해야 한다.
--
--     Troubleshooting:
-- 문제가 생겼을 때
--
--      - For many of the alternatives above you need to make sure that
--        the [rocq] executable is in your [PATH].
-- - 위 방법 중 상당수는 [PATH]에서 [rocq] 실행 파일을 찾을 수 있어야 한다.
--
--      - If you get complaints about missing identifiers, it may be
--        because the "load path" for Rocq is not set up correctly.  The
--        [Print LoadPath.] command may be helpful in sorting out such
--        issues.
-- - 식별자를 찾지 못한다는 오류가 나오면 Rocq의 로드 경로 설정을 확인한다. [Print LoadPath.]
-- 명령이 원인을 찾는 데 도움이 된다.
--
--      - When trying to compile a later chapter, if you see a message like
-- - 뒤의 장을 컴파일할 때 다음과 같은 메시지가 나올 수 있다.
--
--         Compiled library Induction makes inconsistent assumptions over
--         library Basics
--
--        a common reason is that the library [Basics] was modified and
--        recompiled without also recompiling [Induction] which depends
--        on it.  Recompile [Induction], or everything if too many files
--        are affected (for instance by running [make] and if even this
--        doesn't work then [make clean; make]).
-- 흔한 원인은 [Basics]를 수정해 다시 컴파일했지만 여기에 의존하는 [Induction]을 다시 컴파일하지
-- 않은 것이다. [Induction]을 다시 컴파일하거나 영향받는 파일이 많다면 전체를 다시 컴파일한다. 예를
-- 들어 [make]를 실행하고 그래도 해결되지 않으면 [make clean; make]를 실행한다.
--
--      - If you get complaints about missing identifiers later in this
--        file it may be because the "load path" for Rocq is not set up
--        correctly.  The [Print LoadPath.] command may be helpful in
--        sorting out such issues.
-- - 이 파일의 뒷부분에서 식별자를 찾지 못한다는 오류가 나오면 Rocq의 로드 경로 설정을 확인한다.
-- [Print LoadPath.] 명령이 원인을 찾는 데 도움이 된다.
--
--        In particular, if you see a message like
-- 특히 다음과 같은 메시지가 나온다면
--
--            Compiled library Foo makes inconsistent assumptions over
--            library Bar
--
--        check whether you have multiple installations of Rocq on your
--        machine.  It may be that commands (like [rocq compile]) that you execute
--        in a terminal window are getting a different version of Rocq than
--        commands executed by Proof General or CoqIDE.
-- 컴퓨터에 Rocq가 여러 버전 설치되어 있는지 확인한다. 터미널에서 [rocq compile] 같은 명령을 실행할
-- 때 쓰는 버전이 Proof General이나 CoqIDE가 실행하는 버전과 다를 수 있다.
--
--      - One more tip for CoqIDE users: If you see messages like [Error:
--        Unable to locate library Basics], a likely reason is
--        inconsistencies between compiling things _within CoqIDE_ vs _using
--        [rocq] from the command line_.  This typically happens when there
--        are two incompatible versions of Rocq installed on your
--        system (one associated with CoqIDE, and one associated with [rocq]
--        from the terminal).  The workaround for this situation is
--        compiling using CoqIDE only (i.e. choosing "make" from the menu),
--        and avoiding using [rocq] directly at all. *)
-- - CoqIDE에서 [Error: Unable to locate library Basics] 같은 메시지가 나온다면 CoqIDE 안에서
-- 컴파일한 결과와 명령줄에서 [rocq]로 컴파일한 결과가 서로 맞지 않을 가능성이 크다. 보통 CoqIDE가
-- 쓰는 버전과 터미널의 [rocq]가 쓰는 버전이 호환되지 않을 때 생긴다. 이 경우에는 [rocq]를 직접
-- 실행하지 말고 CoqIDE 메뉴에서 “make”를 선택해 컴파일한다.
--
-- (* ################################################################# *)
-- (** * Proof by Induction *)
-- * 귀납법으로 증명하기
--
-- (** We can prove that [0] is a neutral element for [+] on the _left_
--     using just [reflexivity].  But the proof that it is also a neutral
--     element on the _right_ ... *)
-- [0]이 [+]의 왼쪽 항등원이라는 사실은 [reflexivity] 하나로 증명할 수 있었다. 그렇다면 오른쪽
-- 항등원이라는 사실은 어떨까?
--
/- Lean의 Nat.add는 오른쪽 인수를 검사한다. 그래서 n + 0 = n은 rfl로 끝나지만,
0 + n = n을 정의만으로 보이려면 n에 대해 귀납해야 한다. -/
example (n : Nat) : n + 0 = n := rfl

-- Theorem add_0_r_firsttry : forall n:nat,
--   n + 0 = n.
--
-- (** ... can't be done in the same simple way.  Just applying
--   [reflexivity] doesn't work, since the [n] in [n + 0] is an arbitrary
--   unknown number, so the [match] in the definition of [+] can't be
--   simplified.  *)
-- 같은 방식은 통하지 않는다. [n + 0]의 [n]이 값이 정해지지 않은 임의의 수라서 [+] 정의 속의
-- [match]를 단순화할 수 없기 때문이다. 따라서 [reflexivity]만 적용해서는 증명이 끝나지 않는다.
--
-- Proof.
--   intros n.
--   simpl. (* Does nothing! *)
-- 아무 변화가 없다!
-- Abort.
--
-- (** And reasoning by cases using [destruct n] doesn't get us much
--     further: the branch of the case analysis where we assume [n = 0]
--     goes through just fine, but in the branch where [n = S n'] for
--     some [n'] we get stuck in exactly the same way. *)
-- [destruct n]으로 경우를 나누어도 크게 나아지지 않는다. [n = 0]인 분기는 해결되지만 어떤 [n']에
-- 대해 [n = S n']인 분기에서는 앞과 같은 이유로 막힌다.
--
example (n : Nat) : n + 0 = n := by
  cases n <;> rfl

-- Theorem add_0_r_secondtry : forall n:nat,
--   n + 0 = n.
-- Proof.
--   intros n. destruct n as [| n'] eqn:E.
--   - (* n = 0 *)
--     reflexivity. (* so far so good... *)
-- 여기까지는 잘된다.
--   - (* n = S n' *)
--     simpl.       (* ...but here we are stuck again *)
-- 그런데 여기서 다시 막힌다.
-- Abort.
--
-- (** We could use [destruct n'] to get a bit further, but,
--     since [n] can be arbitrarily large, we'll never get all the way
--     there if we just go on like this. *)
-- [destruct n']로 한 걸음 더 갈 수는 있다. 그러나 [n]에는 크기 제한이 없으므로 이 방법을
-- 반복해서는 끝까지 도달할 수 없다.
--
-- (** To prove interesting facts about numbers, lists, and other
--     inductively defined sets, we often need a more powerful reasoning
--     principle: _induction_.
-- 수나 리스트처럼 귀납적으로 정의한 집합의 성질을 증명하려면 귀납법이라는 더 강한 추론 원리가
-- 필요한 경우가 많다.
--
--     Recall (from a discrete math course, probably) the _principle of
--     induction over natural numbers_: If [P(n)] is some proposition
--     involving a natural number [n] and we want to show that [P] holds for
--     all numbers [n], we can reason like this:
-- 이산수학에서 배웠을 법한 자연수 귀납법의 원리를 떠올려 보자. [P(n)]이 자연수 [n]에 관한 명제라고
-- 하자. 모든 자연수 [n]에 대해 [P]가 성립함을 보이려면 다음과 같이 추론한다.
--          - show that [P(O)] holds;
-- - [P(O)]가 성립함을 보인다.
--          - show that, for any [n'], if [P(n')] holds, then so does
--            [P(S n')];
-- - 임의의 [n']에 대해 [P(n')]이 성립한다고 가정하고 [P(S n')]도 성립함을 보인다.
--          - conclude that [P(n)] holds for all [n].
-- - 그러면 모든 [n]에 대해 [P(n)]이 성립한다고 결론지을 수 있다.
--
--     In Rocq, the steps are the same, except we typically encounter them
--     in reverse order: we begin with the goal of proving [P(n)] for all
--     [n] and apply the [induction] tactic to break it down into two
--     separate subgoals: one where we must show [P(O)] and another where
--     we must show [P(n') -> P(S n')].  Here's how this works for the
-- Rocq에서도 절차는 같지만 보통 역순으로 만난다. 모든 [n]에 대해 [P(n)]을 증명하는 목표에서 시작해
-- [induction]으로 나누면 하위 목표가 둘 생긴다. 하나는 [P(O)]이고 다른 하나는 [P(n') -> P(S n')]이다.
-- 다음 증명에서 그 과정을 살펴보자.
--     theorem at hand... *)
--

/-! ## 귀납법 -/

theorem add_0_r (n : Nat) : n + 0 = n := by
  rfl

theorem zero_add' (n : Nat) : 0 + n = n := by
  induction n with
  | zero => rfl
  | succ n ih => rw [Nat.add_succ, ih]

-- Theorem add_0_r : forall n:nat, n + 0 = n.
-- Proof.
--   intros n. induction n as [| n' IHn'].
--   - (* n = 0 *)    reflexivity.
--   - (* n = S n' *) simpl. rewrite -> IHn'. reflexivity.  Qed.
--
-- (** Like [destruct], the [induction] tactic takes an [as...]
--     clause that specifies the names of the variables to be introduced
--     in the subgoals.  Since there are two subgoals, the [as...] clause
--     has two parts, separated by a vertical bar, [|].  (Strictly
--     speaking, we can omit the [as...] clause and Rocq will choose names
--     for us.  In practice, this is a bad practice, as Rocq's automatic
--     choices tend to be confusing.)
-- [destruct]처럼 [induction]도 [as...] 절에서 각 하위 목표에 도입할 변수의 이름을 정한다. 하위
-- 목표가 둘이므로 [as...] 안의 두 부분을 세로줄 [|]로 구분한다. 이 절을 생략하면 Rocq가 이름을
-- 정하지만, 자동으로 선택한 이름은 헷갈리는 경우가 많아 직접 적는 편이 낫다.
--
--     In the first subgoal, [n] is replaced by [0].  No new variables
--     are introduced (so the first part of the [as...] is empty), and
--     the goal becomes [0 = 0 + 0], which follows easily by simplification.
-- 첫 번째 하위 목표에서는 [n]을 [0]으로 바꾼다. 새로 도입할 변수가 없어 [as...]의 첫 부분은 비워
-- 둔다. 목표는 [0 = 0 + 0]이 되므로 단순화하면 쉽게 끝난다.
--
--     In the second subgoal, [n] is replaced by [S n'], and the
--     assumption [n' + 0 = n'] is added to the context with the name
--     [IHn'] (i.e., the Induction Hypothesis for [n']).  These two names
--     are specified in the second part of the [as...] clause.  The goal
--     in this case becomes [S n' = (S n') + 0], which simplifies to
--     [S n' = S (n' + 0)], which in turn follows from [IHn']. *)
-- 두 번째 하위 목표에서는 [n]을 [S n']로 바꾸고 [n' + 0 = n']을 [IHn']이라는 이름으로 문맥에
-- 추가한다. 이는 [n']에 대한 귀납 가설이다. 이 두 이름을 [as...]의 두 번째 부분에서 지정한다. 새
-- 목표 [S n' = (S n') + 0]을 단순화하면 [S n' = S (n' + 0)]이 되고, 이는 [IHn']에서 따른다.
--

theorem minus_n_n (n : Nat) : n - n = 0 := Nat.sub_self n

-- Theorem minus_n_n : forall n,
--   minus n n = 0.
-- Proof.
--   (* WORKED IN CLASS *)
--   intros n. induction n as [| n' IHn'].
--   - (* n = 0 *)
--     simpl. reflexivity.
--   - (* n = S n' *)
--     simpl. rewrite -> IHn'. reflexivity.  Qed.
--
-- (** (The use of the [intros] tactic in these proofs is actually
--     redundant.  When applied to a goal that contains quantified
--     variables, the [induction] tactic will automatically move them
--     into the context as needed.) *)
-- 이 증명들에서는 사실 [intros]를 생략해도 된다. 양화된 변수가 있는 목표에 [induction]을 적용하면
-- 필요한 변수를 자동으로 문맥으로 옮긴다.
--
-- (** **** Exercise: 2 stars, standard, especially useful (basic_induction)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (basic_induction)
--
--     Prove the following using induction. You might need previously
--     proven results. *)
-- 귀납법으로 다음 명제를 증명한다. 앞에서 증명한 결과가 필요할 수 있다.
--

/-! ### Exercise: 2 stars, standard (basic_induction) -/
-- ### 연습문제: 별 2개, 표준 (basic_induction)

theorem mul_0_r (n : Nat) : n * 0 = 0 := by
  sorry

-- Theorem mul_0_r : forall n:nat,
--   n * 0 = 0.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

theorem plus_n_Sm (n m : Nat) : (n + m) + 1 = n + (m + 1) := by
  sorry

-- Theorem plus_n_Sm : forall n m : nat,
--   S (n + m) = n + (S m).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

theorem add_comm (n m : Nat) : n + m = m + n := by
  sorry

-- Theorem add_comm : forall n m : nat,
--   n + m = m + n.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

theorem add_assoc (n m p : Nat) : n + (m + p) = (n + m) + p := by
  sorry

-- Theorem add_assoc : forall n m p : nat,
--   n + (m + p) = (n + m) + p.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard (double_plus)
-- **** 연습문제: 별 2개, 표준 (double_plus)
--
--     Consider the following function, which doubles its argument: *)
-- 인수를 두 배로 만드는 다음 함수를 보자.
--

/-! ### Exercise: 2 stars, standard (double_plus) -/
-- ### 연습문제: 별 2개, 표준 (double_plus)

def double : Nat → Nat
  | 0 => 0
  | n + 1 => double n + 2

-- Fixpoint double (n:nat) :=
--   match n with
--   | O => O
--   | S n' => S (S (double n'))
--   end.
--
-- (** Use induction to prove this simple fact about [double]: *)
-- 귀납법으로 [double]에 관한 다음 사실을 증명한다.
--

theorem double_plus (n : Nat) : double n = n + n := by
  sorry

-- Lemma double_plus : forall n, double n = n + n .
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard (eqb_refl)
-- **** 연습문제: 별 2개, 표준 (eqb_refl)
--
--     The following theorem relates the computational equality [=?] on
--     [nat] with the definitional equality [=] on [bool]. *)
-- 다음 정리는 [nat]의 값을 계산으로 비교하는 [=?]와 [bool] 값에 대한 정의적 등식 [=]의 관계를
-- 나타낸다.
--

/-! ### Exercise: 2 stars, standard (eqb_refl) -/
-- ### 연습문제: 별 2개, 표준 (eqb_refl)

theorem eqb_refl (n : Nat) : eqb n n = true := by
  sorry

-- Theorem eqb_refl : forall n : nat,
--   (n =? n) = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, optional (even_S)
-- **** 연습문제: 별 2개, 표준, 선택 (even_S)
--
--     One inconvenient aspect of our definition of [even n] is the
--     recursive call on [n - 2]. This makes proofs about [even n]
--     harder when done by induction on [n], since we may need an
--     induction hypothesis about [n - 2]. The following lemma gives an
--     alternative characterization of [even (S n)] that works better
--     with induction: *)
-- [even n]의 정의에서 불편한 점은 [n - 2]에 대해 재귀 호출한다는 것이다. [n]에 대해 귀납해
-- [even n]의 성질을 증명하려 하면 [n - 2]에 대한 귀납 가설이 필요할 수 있다. 다음 보조정리는
-- [even (S n)]을 귀납법에 더 잘 맞는 방식으로 표현한다.
--

/-! ### Exercise: 2 stars, standard, optional (even_S) -/
-- ### 연습문제: 별 2개, 표준, 선택 (even_S)

theorem even_S (n : Nat) : even (n + 1) = !(even n) := by
  sorry

-- Theorem even_S : forall n : nat,
--   even (S n) = negb (even n).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Proofs Within Proofs *)
-- * 증명 안의 증명
--
-- (** In Rocq, as in informal mathematics, large proofs are often
--     broken into a sequence of theorems, with later proofs referring to
--     earlier theorems.  But sometimes a proof will involve some
--     miscellaneous fact that is too trivial and of too little general
--     interest to bother giving it its own top-level name.  In such
--     cases, it is convenient to be able to simply use the required fact
--     "in place" and then prove it as a separate step.  The [replace]
--     tactic allows us to do this. *)
-- 말로 하는 수학 증명처럼 Rocq에서도 긴 증명은 여러 정리로 나누고 뒤의 증명이 앞의 정리를 참조하는
-- 경우가 많다. 하지만 증명 중 잠깐 쓰는 사실이 너무 단순하거나 특수해 최상위에서 별도의 이름을
-- 붙일 필요가 없을 때도 있다. 이럴 때는 필요한 사실을 그 자리에서 사용하고 이를 별도 단계에서
-- 증명할 수 있다. [replace] 전술이 이 역할을 한다.
--

/-! ## 증명 안의 증명: `have` -/

theorem mult_0_plus' (n m : Nat) : (n + 0 + 0) * m = n * m := by
  have h : n + 0 + 0 = n := rfl
  rw [h]

-- Theorem mult_0_plus' : forall n m : nat,
--   (n + 0 + 0) * m = n * m.
-- Proof.
--   intros n m.
--   replace (n + 0 + 0) with n.
--   - reflexivity.
--   - rewrite add_comm. simpl. rewrite add_comm. reflexivity.
-- Qed.
--
-- (** The tactic [replace e1 with e2] tactic introduces two subgoals.
-- [replace e1 with e2]를 적용하면 하위 목표가 둘 생긴다.
--
--     The first subgoal is the same as the one at the point where we
--     invoke [replace], except that [e1] is replaced by [e2].  The
--     second subgoal is the equality [e1 = e2] itself.  *)
-- 첫 번째 목표는 [replace]를 적용한 시점의 목표에서 [e1]을 [e2]로 바꾼 것이다. 두 번째 목표는 바로
-- 그 등식 [e1 = e2]이다.
--
-- (** As another example, suppose we want to prove that [(n + m)
-- 다른 예로 [(n + m)
--     + (p + q) = (m + n) + (p + q)]. The only difference between the
--     two sides of the [=] is that the arguments [m] and [n] to the
--     first inner [+] are swapped, so it seems we should be able to use
--     the commutativity of addition ([add_comm]) to rewrite one into the
--     other.  However, the [rewrite] tactic is not very smart about
--     _where_ it applies the rewrite.  There are three uses of [+] here,
--     and it turns out that doing [rewrite -> add_comm] will affect only
--     the _outer_ one... *)
-- [=] 양변에서 다른 곳은 첫 번째 안쪽 [+]의 두 인수 [m]과 [n]의 순서뿐이다. 따라서 덧셈의 교환법칙
-- [add_comm]으로 한쪽을 다른 쪽으로 바꿀 수 있을 것 같다. 하지만 [rewrite]는 어느 위치를 바꿀지
-- 알아서 골라 주지 않는다. 여기에는 [+]가 세 번 나오는데 [rewrite -> add_comm]을 실행하면 맨 바깥
-- 덧셈만 바뀐다.
--
/- rw [Nat.add_comm]은 가장 바깥의 덧셈에도 적용될 수 있다. 두 피연산자를 명시하면
바꾸려던 부분식 (n + m)에 정확히 일치한다. -/
example (n m p q : Nat) : (n + m) + (p + q) = (m + n) + (p + q) := by
  rw [Nat.add_comm n m]

-- Theorem plus_rearrange_firsttry : forall n m p q : nat,
--   (n + m) + (p + q) = (m + n) + (p + q).
-- Proof.
--   intros n m p q.
--   (* We just need to swap (n + m) for (m + n)... seems
--     like add_comm should do the trick! *)
-- (n + m)을 (m + n)으로 바꾸기만 하면 되니 add_comm이면 될 듯하다.
--   rewrite add_comm.
--   (* Doesn't work... Rocq rewrites the wrong plus! :-( *)
-- 하지만 Rocq는 원한 것과 다른 덧셈을 바꾼다.
-- Abort.
--
-- (** To use [add_comm] at the point where we need it, we can rewrite
--     [n + m] to [m + n] using [replace] and then prove [n + m = m + n]
--     using [add_comm]. *)
-- 원하는 곳에 [add_comm]을 적용하려면 [replace]로 [n + m]을 [m + n]으로 바꾼 뒤 [n + m = m + n]을
-- [add_comm]으로 증명한다.
--

theorem plus_rearrange (n m p q : Nat) : (n + m) + (p + q) = (m + n) + (p + q) := by
  rw [Nat.add_comm n m]

-- Theorem plus_rearrange : forall n m p q : nat,
--   (n + m) + (p + q) = (m + n) + (p + q).
-- Proof.
--   intros n m p q.
--   replace (n + m) with (m + n).
--   - reflexivity.
--   - rewrite add_comm. reflexivity.
-- Qed.
--
-- (* ################################################################# *)
-- (** * Formal vs. Informal Proof *)
-- * 형식 증명과 비형식 증명
--
-- (** "Informal proofs are algorithms; formal proofs are code." *)
-- “비형식 증명은 알고리즘이고 형식 증명은 코드다.”
--
-- (** What constitutes a successful proof of a mathematical claim?
-- 어떤 증명을 두고 수학적 주장을 성공적으로 증명했다고 할 수 있을까?
--
--     The question has challenged philosophers for millennia, but a
--     rough and ready answer could be this: A proof of a mathematical
--     proposition [P] is a written (or spoken) text that instills in the
--     reader or hearer the certainty that [P] is true -- an unassailable
--     argument for the truth of [P].  That is, a proof is an act of
--     communication.
-- 수천 년에 걸쳐 철학자들이 씨름한 물음이지만, 우선 이렇게 답할 수 있다. 수학 명제 [P]의 증명이란
-- 읽거나 듣는 사람이 [P]가 참임을 확신하게 하는 글이나 말이다. 즉 [P]가 참이라는 반박할 수 없는
-- 논증이다. 그런 의미에서 증명은 의사소통이다.
--
--     Acts of communication may involve different sorts of readers.  On
--     one hand, the "reader" can be a program like Rocq, in which case
--     the "belief" that is instilled is that [P] can be mechanically
--     derived from a certain set of formal logical rules, and the proof
--     is a recipe that guides the program in checking this fact.  Such
--     recipes are _formal_ proofs.
-- 의사소통의 상대는 여러 가지다. Rocq 같은 프로그램이 ‘독자’라면, 전달할 ‘확신’은 [P]를 정해진
-- 형식 논리 규칙들로부터 기계적으로 도출할 수 있다는 것이다. 이때 증명은 프로그램이 그 사실을
-- 확인하도록 안내하는 절차다. 이런 절차를 형식 증명이라고 한다.
--
--     Alternatively, the reader can be a human being, in which case the
--     proof will probably be written in English or some other natural
--     language and will thus necessarily be _informal_.  Here, the
--     criteria for success are less clearly specified.  A "valid" proof
--     is one that makes the reader believe [P].  But the same proof may
--     be read by many different readers, some of whom may be convinced
--     by a particular way of phrasing the argument, while others may not
--     be. Some readers may be particularly pedantic, inexperienced, or
--     just plain thick-headed; the only way to convince them will be to
--     make the argument in painstaking detail.  Other readers, more
--     familiar in the area, may find all this detail so overwhelming
--     that they lose the overall thread; all they want is to be told the
--     main ideas, since it is easier for them to fill in the details for
--     themselves than to wade through a written presentation of them.
--     Ultimately, there is no universal standard, because there is no
--     single way of writing an informal proof that will convince every
--     conceivable reader.
-- 반면 독자가 사람이라면 증명은 보통 영어 같은 자연어로 쓰므로 비형식 증명이 된다. 이때 성공의
-- 기준은 덜 분명하다. ‘타당한’ 증명은 독자가 [P]를 믿게 하는 증명이지만, 같은 글을 읽어도 어떤
-- 논증 방식에 납득하는 독자가 있는가 하면 그렇지 않은 독자도 있다. 아주 꼼꼼하거나 경험이 적거나
-- 좀처럼 이해하지 못하는 독자를 설득하려면 빠짐없이 자세하게 논증해야 할 수도 있다. 반대로 그
-- 분야에 익숙한 사람은 지나치게 많은 세부 사항 때문에 전체 흐름을 놓치기도 한다. 이들은 세부
-- 설명을 모두 따라 읽기보다 핵심 발상만 듣고 나머지를 직접 채우는 편이 쉽다. 가능한 모든 독자를
-- 설득할 단 하나의 비형식 증명 작성법은 없으므로 보편적인 기준도 없다.
--
--     In practice, however, mathematicians have developed a rich set of
--     conventions and idioms for writing about complex mathematical
--     objects that -- at least within a certain community -- make
--     communication fairly reliable.  The conventions of this stylized
--     form of communication give a reasonably clear standard for judging
--     proofs good or bad.
-- 실제로 수학자들은 복잡한 수학적 대상을 설명하는 여러 관례와 표현을 발전시켜 왔다. 적어도 같은
-- 공동체 안에서는 이 관례들 덕분에 상당히 안정적으로 뜻을 주고받을 수 있다. 이처럼 일정한 양식이
-- 있으므로 증명의 좋고 나쁨을 판단할 기준도 어느 정도 분명해진다.
--
--     Because we are using Rocq in this course, we will be working
--     heavily with formal proofs.  But this doesn't mean we can
--     completely forget about informal ones!  Formal proofs are useful
--     in many ways, but they are _not_ very efficient ways of
--     communicating ideas between human beings. *)
-- 이 과정에서는 Rocq를 쓰므로 주로 형식 증명을 다룬다. 그렇다고 비형식 증명을 완전히 잊어서는 안
-- 된다. 형식 증명은 여러모로 유용하지만 사람 사이에 발상을 전달하는 데 그다지 효율적이지는 않다.
--
-- (** For example, here is a proof that addition is associative: *)
-- 예를 들어 다음은 덧셈의 결합법칙을 증명한 것이다.
--
theorem add_assoc' (n m p : Nat) : n + (m + p) = (n + m) + p := (Nat.add_assoc n m p).symm

-- Theorem add_assoc' : forall n m p : nat,
--   n + (m + p) = (n + m) + p.
-- Proof. intros n m p. induction n as [| n' IHn']. reflexivity.
--   simpl. rewrite IHn'. reflexivity.  Qed.
--
-- (** Rocq is perfectly happy with this.  For a human, however, it
--     is difficult to make much sense of it.  We can use comments and
--     bullets to show the structure a little more clearly... *)
-- Rocq에는 이 증명으로 충분하다. 하지만 사람이 읽고 뜻을 파악하기는 어렵다. 주석과 불릿으로 구조를
-- 조금 더 드러낼 수 있다.
--
theorem add_assoc'' (n m p : Nat) : n + (m + p) = (n + m) + p := (Nat.add_assoc n m p).symm

-- Theorem add_assoc'' : forall n m p : nat,
--   n + (m + p) = (n + m) + p.
-- Proof.
--   intros n m p. induction n as [| n' IHn'].
--   - (* n = 0 *)
--     reflexivity.
--   - (* n = S n' *)
--     simpl. rewrite IHn'. reflexivity.   Qed.
--
-- (** ... and if you're used to Rocq you might be able to step
--     through the tactics one after the other in your mind and imagine
--     the state of the context and goal stack at each point, but if the
--     proof were even a little bit more complicated this would be next
--     to impossible.
-- Rocq에 익숙하면 머릿속으로 전술을 하나씩 실행하면서 각 지점의 문맥과 남은 목표들의 상태를 떠올릴
-- 수 있을지도 모른다. 하지만 증명이 조금만 복잡해져도 사실상 불가능해진다.
--
--     A (pedantic) mathematician might write the proof something like
--     this: *)
-- 꼼꼼한 수학자라면 같은 증명을 다음처럼 쓸 것이다.
--
-- (** - _Theorem_: For any [n], [m] and [p],
-- - 정리. 임의의 [n], [m], [p]에 대해 다음이 성립한다.
--
--       n + (m + p) = (n + m) + p.
--
--     _Proof_: By induction on [n].
-- _증명_: [n]에 대한 귀납법을 사용한다.
--
--     - First, suppose [n = 0].  We must show that
-- - 먼저 [n = 0]이라고 하자. 보일 것은 다음 등식이다.
--
--         0 + (m + p) = (0 + m) + p.
--
--       This follows directly from the definition of [+].
-- 이는 [+]의 정의에서 바로 따른다.
--
--     - Next, suppose [n = S n'], where
-- - 다음으로 [n = S n']이라고 하고 다음을 가정하자.
--
--         n' + (m + p) = (n' + m) + p.
--
--       We must now show that
-- 이제 다음 등식을 보여야 한다.
--
--         (S n') + (m + p) = ((S n') + m) + p.
--
--       By the definition of [+], this follows from
-- [+]의 정의에 따라 아래 등식만 보이면 된다.
--
--         S (n' + (m + p)) = S ((n' + m) + p),
--
--       which is immediate from the induction hypothesis.  _Qed_. *)
-- 이 등식은 귀납 가설에서 바로 따른다. 증명 끝.
--
-- (** The overall form of the proof is basically similar, and of
--     course this is no accident: Rocq has been designed so that its
--     [induction] tactic generates the same sub-goals, in the same
--     order, as the bullet points that a mathematician would usually
--     write.  But there are significant differences of detail: the
--     formal proof is much more explicit in some ways (e.g., the use of
--     [reflexivity]) but much less explicit in others (in particular,
--     the "proof state" at any given point in the Rocq proof is
--     completely implicit, whereas the informal proof reminds the reader
--     several times where things stand). *)
-- 두 증명의 전체적인 모양이 비슷한 것은 우연이 아니다. Rocq의 [induction]은 수학자가 보통 항목을
-- 나누는 순서와 똑같은 순서로 같은 하위 목표를 생성하게 설계되었다. 그러나 세부 표현에는 차이가
-- 크다. 형식 증명은 [reflexivity]의 사용처럼 더 명시적인 부분이 있는 반면, 어떤 부분은 훨씬
-- 암묵적이다. 특히 Rocq 증명에서는 각 지점의 증명 상태를 글로 드러내지 않지만, 비형식 증명은 현재
-- 어디까지 왔는지 독자에게 여러 번 상기시킨다.
--
/- 서술형 연습. 위 add_comm의 귀납 변수, 기저 사례, 귀납 단계에서 사용하는 등식을
수식과 문장으로 적는다. 서술할 때는 rw가 바꾸는 양변도 표시한다. -/

-- (** **** Exercise: 2 stars, advanced, optional (add_comm_informal)
-- **** 연습문제: 별 2개, 심화, 선택 (add_comm_informal)
--
--     Translate your solution for [add_comm] into an informal proof:
-- 앞에서 작성한 [add_comm]의 풀이를 비형식 증명으로 옮긴다.
--
--     Theorem: Addition is commutative.
-- 정리. 덧셈에는 교환법칙이 성립한다.
--
--     Proof: (* FILL IN HERE *)
-- 증명.
-- *)
--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_add_comm_informal : option (nat*string) := None.
-- (** [] *)
--
/- eqb_refl의 귀납 단계에서는 eqb (n + 1) (n + 1)이 어떤 식으로 계산되는지를
먼저 적고, 그 결과에 귀납 가설을 적용하는 이유를 설명한다. -/

-- (** **** Exercise: 2 stars, standard, optional (eqb_refl_informal)
-- **** 연습문제: 별 2개, 표준, 선택 (eqb_refl_informal)
--
--     Write an informal proof of the following theorem, using the
--     informal proof of [add_assoc] as a model.  Don't just
--     paraphrase the Rocq tactics into English!
-- [add_assoc]의 비형식 증명을 본보기로 삼아 다음 정리를 말로 증명한다. Rocq의 전술을 하나씩 영어
-- 문장으로 바꾸는 데 그치지 않는다.
--
--     Theorem: [(n =? n) = true] for any [n].
--
--     Proof: (* FILL IN HERE *)
-- 증명.
-- *)
--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_eqb_refl_informal : option (nat*string) := None.
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * More Exercises *)
-- * 추가 연습문제
--
-- (** **** Exercise: 3 stars, standard, especially useful (mul_comm)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (mul_comm)
--
--     Use [replace] to help prove [add_shuffle3].  You don't need to
--     use induction yet. *)
-- [replace]를 이용해 [add_shuffle3]을 증명한다. 이 단계에서는 귀납법이 필요하지 않다.
--

/-! ## 추가 연습 -/

/-! ### Exercise: 3 stars, standard (mul_comm) -/
-- ### 연습문제: 별 3개, 표준 (mul_comm)

theorem add_shuffle3 (n m p : Nat) : n + (m + p) = m + (n + p) := by
  sorry

-- Theorem add_shuffle3 : forall n m p : nat,
--   n + (m + p) = m + (n + p).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** Now prove commutativity of multiplication.  You will probably want
--     to look for (or define and prove) a "helper" theorem to be used in
--     the proof of this one. Hint: what is [n * (1 + k)]? *)
-- 이제 곱셈의 교환법칙을 증명한다. 증명에 도움이 되는 보조정리를 찾아보거나 직접 서술해 증명할
-- 필요가 있을 것이다. 힌트: [n * (1 + k)]는 무엇인가?
--

theorem mul_comm (m n : Nat) : m * n = n * m := by
  sorry

-- Theorem mul_comm : forall m n : nat,
--   m * n = n * m.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard, optional (more_exercises)
-- **** 연습문제: 별 3개, 표준, 선택 (more_exercises)
--
--     Take a piece of paper.  For each of the following theorems, first
--     _think_ about whether (a) it can be proved using only
--     simplification and rewriting, (b) it also requires case
--     analysis ([destruct]), or (c) it also requires induction.  Write
--     down your prediction.  Then fill in the proof.  (There is no need
--     to turn in your piece of paper; this is just to encourage you to
--     reflect before you hack!) *)
-- 종이 한 장을 준비한다. 다음 각 정리에 대해 (a) 단순화와 다시 쓰기만으로 되는지, (b) 경우 분석([destruct])도
-- 필요한지, (c) 귀납법까지 필요한지 먼저 생각해 예상한 답을 적는다. 그 뒤에 증명을 작성한다.
-- 종이는 제출하지 않아도 된다. 코드를 작성하기 전에 잠깐 생각하는 습관을 들이기 위한 과정이다.
--

/-! ### Exercise: 3 stars, standard, optional (more_exercises) -/
-- ### 연습문제: 별 3개, 표준, 선택 (more_exercises)

theorem leb_refl (n : Nat) : leb n n = true := by
  sorry

-- Theorem leb_refl : forall n:nat,
--   (n <=? n) = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

theorem zero_neqb_S (n : Nat) : eqb 0 (n + 1) = false := by
  sorry

-- Theorem zero_neqb_S : forall n:nat,
--   0 =? (S n) = false.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

theorem andb_false_r (b : Bool) : (b && false) = false := by
  sorry

-- Theorem andb_false_r : forall b : bool,
--   andb b false = false.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

theorem S_neqb_0 (n : Nat) : eqb (n + 1) 0 = false := by
  sorry

-- Theorem S_neqb_0 : forall n:nat,
--   (S n) =? 0 = false.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

theorem mult_1_l (n : Nat) : 1 * n = n := by
  sorry

-- Theorem mult_1_l : forall n:nat, 1 * n = n.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

theorem all3_spec (b c : Bool) : ((b && c) || ((!b) || (!c))) = true := by
  sorry

-- Theorem all3_spec : forall b c : bool,
--   orb
--     (andb b c)
--     (orb (negb b)
--          (negb c))
--   = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

theorem mult_plus_distr_r (n m p : Nat) : (n + m) * p = n * p + m * p := by
  sorry

-- Theorem mult_plus_distr_r : forall n m p : nat,
--   (n + m) * p = (n * p) + (m * p).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

theorem mult_assoc (n m p : Nat) : n * (m * p) = (n * m) * p := by
  sorry

-- Theorem mult_assoc : forall n m p : nat,
--   n * (m * p) = (n * m) * p.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Nat to Bin and Back to Nat *)
-- * nat에서 bin으로, 다시 nat로
--
-- (** Recall the [bin] type we defined in [Basics]: *)
-- [Basics]에서 정의한 [bin] 타입을 떠올려 보자.
--
-- Inductive bin : Type :=
--   | Z
--   | B0 (n : bin)
--   | B1 (n : bin)
-- .
-- (** Before you start working on the next exercise, replace the stub
--     definitions of [incr] and [bin_to_nat], below, with your solution
--     from [Basics].  That will make it possible for this file to
--     be graded on its own. *)
-- 다음 문제를 풀기 전에 아래 [incr]와 [bin_to_nat]의 빈 정의를 [Basics]에서 작성한 풀이로 바꾼다.
-- 그래야 이 파일만 따로 채점할 수 있다.
--
-- Fixpoint incr (m:bin) : bin
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Fixpoint bin_to_nat (m:bin) : nat
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- (** In [Basics], we did some unit testing of [bin_to_nat], but we
--     didn't prove its correctness. Now we'll do so. *)
-- [Basics]에서는 [bin_to_nat]에 단위 테스트를 몇 가지 적용했지만 정확성을 증명하지는 않았다. 이제
-- 이를 증명한다.
--
-- (** **** Exercise: 3 stars, standard, especially useful (binary_commute)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (binary_commute)
--
--     Prove that the following diagram commutes:
-- 다음 그림에서 두 경로의 결과가 같음을 증명한다.
--
--                             incr
--               bin ----------------------> bin
--                |                           |
--     bin_to_nat |                           |  bin_to_nat
--                |                           |
--                v                           v
--               nat ----------------------> nat
--                              S
--
--     That is, incrementing a binary number and then converting it to
--     a (unary) natural number yields the same result as first converting
--     it to a natural number and then incrementing.
-- 즉 이진수를 먼저 증가시킨 뒤 단항 자연수로 바꾼 결과는, 자연수로 바꾼 뒤 증가시킨 결과와 같다.
--
--     If you want to change your previous definitions of [incr] or [bin_to_nat]
--     to make the property easier to prove, feel free to do so! *)
-- 이 성질을 증명하기 쉽도록 이전에 작성한 [incr]나 [bin_to_nat]를 바꾸어도 좋다.
--

/-! ### Exercise: 3 stars, standard (binary_commute) -/
-- ### 연습문제: 별 3개, 표준 (binary_commute)

theorem bin_to_nat_pres_incr (b : Bin) : binToNat (incr b) = 1 + binToNat b := by
  sorry

-- Theorem bin_to_nat_pres_incr : forall b : bin,
--   bin_to_nat (incr b) = 1 + bin_to_nat b.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard (nat_bin_nat) *)
-- **** 연습문제: 별 3개, 표준 (nat_bin_nat)
--
-- (** Write a function to convert natural numbers to binary numbers. *)
-- 자연수를 이진수로 바꾸는 함수를 작성한다.
--

/-! ### Exercise: 3 stars, standard (nat_bin_nat) -/
-- ### 연습문제: 별 3개, 표준 (nat_bin_nat)

def natToBin (n : Nat) : Bin := sorry

-- Fixpoint nat_to_bin (n:nat) : bin
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- (** Prove that, if we start with any [nat], convert it to [bin], and
--     convert it back, we get the same [nat] which we started with.
-- 임의의 [nat]를 [bin]으로 바꾼 뒤 되돌리면 처음의 [nat]와 같음을 증명한다.
--
--     Hint: This proof should go through smoothly using the previous
--     exercise about [incr] as a lemma. If not, revisit your definitions
--     of the functions involved and consider whether they are more
--     complicated than necessary: the shape of a proof by induction will
--     match the recursive structure of the program being verified, so
--     make the recursions as simple as possible. *)
-- 힌트: 앞 문제에서 증명한 [incr]의 성질을 보조정리로 쓰면 순조롭게 증명할 수 있어야 한다.
-- 어렵다면 함수 정의가 필요 이상으로 복잡한지 다시 살펴본다. 귀납 증명의 모양은 검증할 프로그램의
-- 재귀 구조를 따르므로 재귀를 최대한 단순하게 작성한다.
--

theorem nat_bin_nat (n : Nat) : binToNat (natToBin n) = n := by
  sorry

-- Theorem nat_bin_nat : forall n, bin_to_nat (nat_to_bin n) = n.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Bin to Nat and Back to Bin (Advanced) *)
-- * bin에서 nat로, 다시 bin으로 (심화)
--
-- (** The opposite direction -- starting with a [bin], converting to [nat],
--     then converting back to [bin] -- turns out to be problematic. That
--     is, the following theorem does not hold. *)
-- 반대 방향, 즉 [bin]에서 시작해 [nat]로 바꾸고 다시 [bin]으로 되돌리는 경우에는 문제가 생긴다.
-- 다음 정리는 성립하지 않는다.
--
/- 아래 Abort는 명제를 등록하지 않는다. Lean에서도 #check로 왕복 명제의 타입만
확인한다. 정규화가 필요한 이유는 Z와 B0 Z가 서로 다른 생성자로 만들어지기 때문이다. -/
#check (∀ b : Bin, natToBin (binToNat b) = b)
example : Bin.Z ≠ Bin.B0 Bin.Z := by intro h; cases h

-- Theorem bin_nat_bin_fails : forall b, nat_to_bin (bin_to_nat b) = b.
-- Abort.
--
-- (** Let's explore why that theorem fails, and how to prove a modified
--     version of it. We'll start with some lemmas that might seem
--     unrelated, but will turn out to be relevant. *)
-- 정리가 성립하지 않는 이유와 정리를 수정해 증명하는 방법을 살펴보자. 처음에는 관계없어 보이지만
-- 뒤에서 필요해지는 보조정리 몇 개부터 시작한다.
--
-- (** **** Exercise: 2 stars, advanced (double_bin) *)
-- **** 연습문제: 별 2개, 심화 (double_bin)
--
-- (** Prove this lemma about [double], which we defined earlier in the
--     chapter. *)
-- 이 장 앞에서 정의한 [double]에 관한 다음 보조정리를 증명한다.
--

theorem double_incr (n : Nat) : double (n+1) = (double n + 1) + 1 := by sorry

-- Lemma double_incr : forall n : nat, double (S n) = S (S (double n)).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** Now define a similar doubling function for [bin]. *)
-- 이제 [bin]에 대해서도 비슷하게 값을 두 배로 만드는 함수를 정의한다.
--

def doubleBin (b : Bin) : Bin := sorry

example : doubleBin .Z = .Z := by sorry

-- Definition double_bin (b:bin) : bin
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- (** Check that your function correctly doubles zero. *)
-- 새 함수가 0을 두 배로 만들었을 때 올바른 결과를 내는지 확인한다.
--
-- Example double_bin_zero : double_bin Z = Z.
-- (* FILL IN HERE *) Admitted.
--
-- (** Prove this lemma, which corresponds to [double_incr]. *)
-- [double_incr]에 대응하는 다음 보조정리를 증명한다.
--

theorem double_incr_bin (b : Bin) : doubleBin (incr b) = incr (incr (doubleBin b)) := by sorry

-- Lemma double_incr_bin : forall b,
--     double_bin (incr b) = incr (incr (double_bin b)).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** Let's return to our desired theorem: *)
-- 이제 처음 보이려던 정리로 돌아가 보자.
--
-- Theorem bin_nat_bin_fails : forall b, nat_to_bin (bin_to_nat b) = b.
-- Abort.
--
-- (** The theorem fails because there are some [bin] such that we won't
--     necessarily get back to the _original_ [bin], but instead to an
--     "equivalent" [bin].  (We deliberately leave that notion undefined
--     here for you to think about.)
-- 어떤 [bin]은 변환했다 되돌리면 원래 [bin]이 아니라 그와 ‘동등한’ [bin]이 될 수 있다. 여기서는
-- 동등하다는 말의 의미를 독자가 생각해 보도록 일부러 정의하지 않는다.
--
--     Explain in a comment, below, why this failure occurs. Your
--     explanation will not be graded, but it's important that you get it
--     clear in your mind before going on to the next part. If you're
--     stuck on this, think about alternative implementations of
--     [double_bin] that might have failed to satisfy [double_bin_zero]
--     yet otherwise seem correct. *)
-- 실패하는 이유를 아래 주석에 설명한다. 채점에는 들어가지 않아도 다음 부분으로 넘어가기 전에
-- 스스로 납득해야 한다. 막힌다면 다른 면에서는 맞아 보이지만 [double_bin_zero]를 만족하지 못하는
-- [double_bin] 구현을 생각해 본다.
--
-- (* FILL IN HERE *)
--
-- (** To solve that problem, we can introduce a _normalization_ function
--     that selects the simplest [bin] out of all the equivalent
--     [bin]. Then we can prove that the conversion from [bin] to [nat] and
--     back again produces that normalized, simplest [bin]. *)
-- 이 문제를 해결하려면 동등한 여러 [bin] 중 가장 단순한 것을 선택하는 정규화 함수를 도입한다.
-- 그러면 [bin]을 [nat]로 바꿨다가 되돌린 결과가 바로 그 정규화된 가장 단순한 [bin]임을 증명할 수
-- 있다.
--
-- (** **** Exercise: 4 stars, advanced (bin_nat_bin) *)
-- **** 연습문제: 별 4개, 심화 (bin_nat_bin)
--
-- (** Define [normalize]. You will need to keep its definition as simple
--     as possible for later proofs to go smoothly. Do not use
--     [bin_to_nat] or [nat_to_bin], but do use [double_bin].
-- [normalize]를 정의한다. 뒤의 증명을 쉽게 하려면 정의가 최대한 단순해야 한다. [bin_to_nat]와
-- [nat_to_bin]은 사용하지 않고 [double_bin]을 사용한다.
--
--     Hint: Structure the recursion such that it _always_ reaches the
--     end of the [bin] and _only_ processes each bit only once. Do not
--     try to "look ahead" at future bits. *)
-- 힌트: 재귀가 항상 [bin]의 끝까지 도달하되 각 비트를 한 번씩만 처리하도록 구성한다. 뒤에 나올
-- 비트를 미리 들여다보지 않는다.
--

def normalize (b : Bin) : Bin := sorry

-- Fixpoint normalize (b:bin) : bin
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- (** It would be wise to do some [Example] proofs to check that your definition of
--     [normalize] works the way you intend before you proceed. They won't be graded,
--     but fill them in below. *)
-- 더 진행하기 전에 [Example] 몇 개를 증명해서 [normalize]가 의도대로 동작하는지 확인해 두자.
-- 채점에는 들어가지 않지만 아래에 작성한다.
--
-- (* FILL IN HERE *)
--
-- (** Finally, prove the main theorem. The inductive cases could be a
--     bit tricky.
-- 마지막으로 본 정리를 증명한다. 귀납 단계가 다소 까다로울 수 있다.
--
--     Hint: Start by trying to prove the main statement, see where you
--     get stuck, and see if you can find a lemma -- perhaps requiring
--     its own inductive proof -- that will allow the main proof to make
--     progress. We have one lemma for the [B0] case (which also makes
--     use of [double_incr_bin]) and another for the [B1] case. *)
-- 힌트: 먼저 본 명제의 증명을 시도해 어디서 막히는지 본다. 그곳에서 증명을 진전시킬 보조정리를
-- 찾아본다. 보조정리 자체에도 귀납 증명이 필요할 수 있다. 책의 풀이에서는 [B0]인 경우에 쓰는
-- 보조정리 하나(여기에는 [double_incr_bin]도 쓰인다)와 [B1]인 경우에 쓰는 보조정리 하나를
-- 사용했다.
--

theorem bin_nat_bin (b : Bin) : natToBin (binToNat b) = normalize b := by sorry

-- Theorem bin_nat_bin : forall b, nat_to_bin (bin_to_nat b) = normalize b.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (* 2026-08-24 09:55 *)

end LF.Induction
