import SoftwareFoundation.«06_SLF».ch03_Hprop

namespace SLF.Himpl

-- (** * Himpl: Heap Entailment *)
-- * Himpl: 힙 술어 사이의 함의
-- 
-- Set Implicit Arguments.
-- From SLF Require LibSepReference.
-- From SLF Require Export Hprop.
-- 
-- (* ################################################################# *)
-- (** * First Pass *)
-- * 기본 내용
-- 
-- (** In the previous chapter, we introduced the type [hprop] and the key
--     operators over this type: [\[]], [\[P]], [p ~~> v], [H1 \* H2], [Q1 \*+ H2],
--     and [\exists x, H].
-- 앞 장에서는 [hprop] 타입과 그 위에 정의되는 주요 연산자 [\[]], [\[P]], [p ~~> v], [H1 \* H2],
-- [Q1 \*+ H2], [\exists x, H]를 소개했다.
-- 
--     In order to state the reasoning rules of Separation Logic, we need to
--     introduce the "entailment relation" on heap predicates. This relation,
--     written [H1 ==> H2], asserts that any heap that satisfies [H1] also
--     satisfies [H2]. We also need to extend the entailment relation to
--     postconditions. We write [Q1 ===> Q2] to asserts that, for any result value
--     [v], the entailment [Q1 v ==> Q2 v] holds.
-- 분리 논리의 추론 규칙을 기술하려면 힙 술어 사이의 ‘함의 관계’가 필요하다. [H1 ==> H2]는 [H1]을
-- 만족하는 모든 힙이 [H2]도 만족한다는 뜻이다. 이 관계를 사후조건으로도 확장한다. [Q1 ===> Q2]라고
-- 쓰면 임의의 결과값 [v]에 대해 [Q1 v ==> Q2 v]가 성립한다는 뜻이다.
-- 
--     Both entailment relations [==>] and [===>] appear in the statement of the
--     "consequence-frame rule", exploited by the tactic [xapp] for reasoning about
--     every function call. This rule explains how to derive a triple of the form
--     [triple t H Q], knowing that the term [t] admits the specification
--     [triple t H1 Q1]. There are two requirements: First, the precondition [H]
--     must decompose into [H1], which denotes the precondition expected by the
--     specification, and some remaining part, [H2]. Second, the targeted
--     postcondition [Q] must be a consequence of the conjunction of [Q1], which
--     denotes the postcondition asserted by the specification, and [H2], which
--     again denotes the remaining part, which should not have been affected during
--     the evaluation of the term [t].
-- [xapp] 전술은 함수 호출을 추론할 때마다 ‘귀결-프레임 규칙’을 사용한다. 이 규칙에는 두 함의 관계
-- [==>]와 [===>]가 모두 등장한다. 항 [t]의 명세 [triple t H1 Q1]을 알 때 [triple t H Q]를
-- 유도하려면 두 조건을 만족해야 한다. 첫째, 사전조건 [H]를 명세가 요구하는 [H1]과 나머지 [H2]로
-- 분해할 수 있어야 한다. 둘째, 명세가 보장하는 사후조건 [Q1]과 나머지 [H2]를 결합해서 원하는
-- 사후조건 [Q]를 얻을 수 있어야 한다. [H2]가 나타내는 부분은 [t]를 평가하는 동안 바뀌지 않아야
-- 한다.
-- 
--     The formal statement of the frame rule is as follows.
-- 프레임 규칙을 형식적으로 쓰면 다음과 같다.
-- 
--     Lemma triple_conseq_frame : forall H2 H1 Q1 t H Q,
--       triple t H1 Q1 ->
--       H ==> (H1 \* H2) ->
--       (Q1 \*+ H2) ===> Q ->
--       triple t H Q.
-- 
--     This chapter presents:
-- 이 장에서는 다음을 살펴본다.
-- 
--     - the formal definition of the entailment relations for heap predicates
--       and for postconditions,
-- - 힙 술어 사이의 함의와 사후조건 사이의 함의에 대한 형식적 정의
--     - the lemmas capturing the interaction of entailment with the star operator,
--       and
-- - 함의와 분리곱 연산자의 관계를 나타내는 보조 정리
--     - the features of the tactics [xsimpl] and [xchange], which are critically
--       useful for manipulating entailments in practice.
-- - 실제 증명에서 함의를 다루는 데 특히 유용한 [xsimpl]과 [xchange] 전술의 기능
-- 
--     The tactics [xsimpl] and [xchange] were already used in the first two
--     chapters. The implementation of these tactics (from [LibSepSimpl.v]) is out
--     of scope for the present course, but in this chapter we explore their
--     features in more depth through examples.
-- 첫 두 장에서 [xsimpl]과 [xchange]를 이미 사용했다. [LibSepSimpl.v]에 있는 두 전술의 구현은 강의
-- 범위를 벗어나지만, 이 장에서는 예제를 통해 그 기능을 더 깊이 살펴본다.
-- 
--     This chapter exploits one additional TLC tactic for improving scripts:
--     [applys] is an enhanced version of [eapply]. This tactic takes as argument a
--     lemma or hypothesis, plus (optionally) a variable number of arguments, which
--     are fed to the lemma on a first-match basis. In other words, [applys L x y]
--     is equivalent to [eapply (L _ _ .. _ x _ _ .. _ _ y _ _ ..)] for an
--     appropriate number of underscore symbols. *)
-- 여기서 증명 스크립트를 다듬는 데 사용할 TLC 전술이 하나 더 있다. [applys]는 [eapply]를 확장한
-- 전술로, 보조 정리나 가설을 인자로 받는다. 뒤에 인자를 몇 개 더 주면 각각 처음으로 들어맞는
-- 자리에 넣는다. 다시 말해 [applys L x y]는 밑줄을 적당한 개수만큼 넣은
-- [eapply (L _ _ .. _ x _ _ .. _ _ y _ _ ..)]와 같다.
-- 
-- (* ================================================================= *)
-- (** ** Definition of Entailment *)
-- ** 함의의 정의
-- 
-- (** The _entailment relationship_ [H1 ==> H2] asserts that any heap [h] that
--     satisfies the heap predicate [H1] also satisfies [H2]. *)
-- _함의 관계_ [H1 ==> H2]는 힙 술어 [H1]을 만족하는 모든 힙 [h]가 [H2]도 만족한다는 뜻이다.
-- 
-- Definition himpl (H1 H2:hprop) : Prop :=
--   forall (h:heap), H1 h -> H2 h.

open SLF.Hprop
def himpl (P Q : HProp α) := ∀ h, P h → Q h

-- 
-- Notation "H1 ==> H2" := (himpl H1 H2) (at level 55).
-- 
-- (** Entailment is reflexive, transitive, and antisymmetric. It thus forms an
--     order relation on heap predicates. *)
-- 함의에는 반사성, 추이성, 반대칭성이 있다. 따라서 힙 술어 위의 순서 관계를 이룬다.
-- 
-- Lemma himpl_refl : forall H,
--   H ==> H.
-- Proof using. intros h. hnf. auto. Qed.

theorem himpl_refl (P : HProp α) : himpl P P := fun _ hp => hp

-- 
-- Lemma himpl_trans : forall H2 H1 H3,
--   (H1 ==> H2) ->
--   (H2 ==> H3) ->
--   (H1 ==> H3).
-- Proof using. introv M1 M2. intros h H1h. eauto. Qed.

theorem himpl_trans {P Q R : HProp α} (pq : himpl P Q) (qr : himpl Q R) : himpl P R := fun h hp => qr h (pq h hp)

-- 
-- (** **** Exercise: 1 star, standard, optional (himpl_antisym)
-- **** 연습문제: 별 1개, 표준, 선택 (himpl_antisym)
-- 
--     Prove the antisymmetry of entailment result shown below. Hint: use
--     [predicate_extensionality]. *)
-- 아래에 제시한 함의의 반대칭성을 증명하라. 힌트: [predicate_extensionality]를 사용하라.
-- 
-- Lemma himpl_antisym : forall H1 H2,
--   (H1 ==> H2) ->
--   (H2 ==> H1) ->
--   H1 = H2.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem himpl_antisym {P Q : HProp α} (pq : himpl P Q) (qp : himpl Q P) : P = Q := hprop_eq fun h => ⟨pq h, qp h⟩

-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Entailment for Postconditions *)
-- ** 사후조건 사이의 함의
-- 
-- (** The entailment relation on postconditions, written [Q1 ===> Q2], asserts
--     that the heap predicate [Q1 v] entails [Q2 v] for any value [v]. *)
-- 사후조건 사이의 함의를 [Q1 ===> Q2]로 적는다. 이는 모든 값 [v]에 대해 힙 술어 [Q1 v]가 [Q2 v]를
-- 함의한다는 뜻이다.
-- 
-- Definition qimpl (Q1 Q2:val->hprop) : Prop :=
--   forall (v:val), Q1 v ==> Q2 v.

def qimpl (P Q : β → HProp α) := ∀ x, himpl (P x) (Q x)

-- 
-- Notation "Q1 ===> Q2" := (qimpl Q1 Q2) (at level 55).
-- 
-- (** In other words, [Q1 ===> Q2] holds if and only if, for any value [v] and any
--     heap [h], the proposition [Q1 v h] implies [Q2 v h]. *)
-- 다시 말해 [Q1 ===> Q2]가 성립할 필요충분조건은 모든 값 [v]와 모든 힙 [h]에 대해 명제 [Q1 v h]가
-- [Q2 v h]를 함의하는 것이다.
-- 
-- (** Entailment on postconditions also forms an order relation: *)
-- 사후조건 사이의 함의도 순서 관계를 이룬다.
-- 
-- Lemma qimpl_refl : forall Q,
--   Q ===> Q.
-- Proof using. intros Q v. apply himpl_refl. Qed.

theorem qimpl_refl (P : β → HProp α) : qimpl P P := fun x => himpl_refl (P x)

-- 
-- Lemma qimpl_trans : forall Q2 Q1 Q3,
--   (Q1 ===> Q2) ->
--   (Q2 ===> Q3) ->
--   (Q1 ===> Q3).
-- Proof using. introv M1 M2. intros v. eapply himpl_trans; eauto. Qed.

theorem qimpl_trans {P Q R : β → HProp α} (pq : qimpl P Q) (qr : qimpl Q R) : qimpl P R := fun x => himpl_trans (pq x) (qr x)

-- 
-- (** **** Exercise: 1 star, standard, optional (qimpl_antisym)
-- **** 연습문제: 별 1개, 표준, 선택 (qimpl_antisym)
-- 
--     Prove the antisymmetry of entailment on postconditions. Hint: exploit
--     [functional_extensionality]. *)
-- 사후조건 사이의 함의가 반대칭임을 증명하라. 힌트: [functional_extensionality]를 활용하라.
-- 
-- Lemma qimpl_antisym : forall Q1 Q2,
--   (Q1 ===> Q2) ->
--   (Q2 ===> Q1) ->
--   (Q1 = Q2).
-- Proof using.  (* FILL IN HERE *) Admitted.

theorem qimpl_antisym {P Q : β → HProp α} (pq : qimpl P Q) (qp : qimpl Q P) : P = Q := funext fun x => himpl_antisym (pq x) (qp x)

-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Frame Rule for Entailment *)
-- ** 함의에 대한 프레임 규칙
-- 
-- (** A fundamental property is that the star operator is _monotone_ with respect
--     to entailment, meaning that if [H1 ==> H1'] then
--     [(H1 \* H2) ==> (H1' \* H2)]. In other words, an arbitrary heap predicate
--     [H2] can be "framed" on both sides of an entailment.
-- 분리곱 연산자의 기본 성질 하나는 함의에 대한 _단조성_이다. [H1 ==> H1']이면
-- [(H1 \* H2) ==> (H1' \* H2)]이다. 즉, 함의의 양변에 임의의 힙 술어 [H2]를 프레임으로 덧붙일 수
-- 있다.
-- 
--     Viewed the other way around, if we have to prove the entailment relation
--     [(H1 \* H2) ==> (H1' \* H2)], we can "cancel out" [H2] on both sides. In
--     this view, the monotonicity property is a sort of frame rule for the
--     entailment relation.
-- 반대로 [(H1 \* H2) ==> (H1' \* H2)]를 증명해야 할 때는 양변에서 [H2]를 소거할 수 있다. 이렇게
-- 보면 단조성은 함의 관계에 대한 일종의 프레임 규칙이다.
-- 
--     Due to commutativity of star, it suffices to state only the left version of
--     the monotonicity property. *)
-- 분리곱에는 교환법칙이 있으므로 단조성은 왼쪽 인자에 대해서만 기술해도 충분하다.
-- 
-- Parameter himpl_frame_l : forall H2 H1 H1',
--   H1 ==> H1' ->
--   (H1 \* H2) ==> (H1' \* H2).
-- 
-- (* ================================================================= *)
-- (** ** Rules for Proving Entailments *)
-- ** 함의를 증명하는 규칙
-- 
-- (** The rules for introducing and eliminating pure facts and existential
--     quantifiers in entailments are essential. They are presented next. *)
-- 함의를 증명하려면 순수 명제와 존재 양화사를 도입하고 제거하는 규칙이 필요하다. 이제 이 규칙들을
-- 살펴보자.
-- 
-- (** The first rule is captured by the lemma [himpl_hstar_hpure_r]. Consider an
--     entailment of the form [H ==> (\[P] \* H')]. To establish this entailment,
--     we must prove that [P] is true and that [H] entails [H']. *)
-- 첫 번째 규칙은 보조 정리 [himpl_hstar_hpure_r]로 나타낸다. [H ==> (\[P] \* H')] 형태의 함의를
-- 증명하려면 [P]가 참이고 [H]가 [H']을 함의한다는 것을 보여야 한다.
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (himpl_hstar_hpure_r).
-- **** 연습문제: 별 2개, 표준, 특히 유용 (himpl_hstar_hpure_r).
-- 
--     Prove the rule [himpl_hstar_hpure_r].
-- [himpl_hstar_hpure_r] 규칙을 증명하라.
-- 
--     Hint: recall from [Hprop] the lemma [hstar_hpure_l], which asserts the
--     equality [(\[P] \* H) h = (P /\ H h)]. *)
-- 힌트: [Hprop]에서 본 보조 정리 [hstar_hpure_l]는 등식 [(\[P] \* H) h = (P /\ H h)]를 나타낸다.
-- 
-- Lemma himpl_hstar_hpure_r : forall (P:Prop) H H',
--   P ->
--   (H ==> H') ->
--   H ==> (\[P] \* H').
-- Proof using. (* FILL IN HERE *) Admitted.

theorem himpl_hstar_hpure_r {p : Prop} {P Q : HProp α}
    (pq : himpl P Q) (hp : p) : himpl P (hstar (hpure p) Q) :=
  fun h ph => (hstar_hpure_l p Q h).mpr ⟨hp, pq h ph⟩

-- 
-- (** [] *)
-- 
-- (** Reciprocally, consider an entailment of the form [(\[P] \* H) ==> H']. To
--     establish this entailment, we must prove that [H] entails [H'] under the
--     assumption that [P] is true. The "extraction rule for pure facts in the left
--     of an entailment" captures the property that the pure fact [\[P]] can be
--     extracted into the Rocq context. It is stated as follows. *)
-- 이번에는 [(\[P] \* H) ==> H'] 형태의 함의를 생각해 보자. [P]가 참이라고 가정했을 때 [H]가 [H']을
-- 함의함을 보이면 된다. 다음은 ‘함의의 왼쪽에서 순수 명제를 꺼내는 규칙’이다. 이 규칙을 쓰면 순수
-- 명제 [\[P]]를 Rocq의 증명 문맥으로 꺼낼 수 있다.
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (himpl_hstar_hpure_l).
-- **** 연습문제: 별 2개, 표준, 특히 유용 (himpl_hstar_hpure_l).
-- 
--     Prove the rule [himpl_hstar_hpure_l]. *)
-- [himpl_hstar_hpure_l] 규칙을 증명하라.
-- 
-- Lemma himpl_hstar_hpure_l : forall (P:Prop) (H H':hprop),
--   (P -> H ==> H') ->
--   (\[P] \* H) ==> H'.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem himpl_hstar_hpure_l {p : Prop} {P Q : HProp α}
    (pq : p → himpl P Q) : himpl (hstar (hpure p) P) Q := by
  intro h ph
  obtain ⟨hp, ph⟩ := (hstar_hpure_l p P h).mp ph
  exact pq hp h ph

-- 
-- (** [] *)
-- 
-- (** Consider an entailment of the form [H ==> (\exists x, J x)], where [x] has
--     some type [A] and [J] has type [A->hprop]. To establish this entailment, we
--     must exhibit a value for [x] for which [H] entails [J x]. *)
-- [H ==> (\exists x, J x)]에서 [x]의 타입이 [A]이고 [J]의 타입이 [A->hprop]이라고 하자. 이 함의를
-- 보이려면 [H]가 [J x]를 함의하도록 하는 [x]의 값을 하나 제시해야 한다.
-- 
-- (** **** Exercise: 2 stars, standard, optional (himpl_hexists_r).
-- **** 연습문제: 별 2개, 표준, 선택 (himpl_hexists_r).
-- 
--     Prove the rule [himpl_hexists_r]. *)
-- [himpl_hexists_r] 규칙을 증명하라.
-- 
-- Lemma himpl_hexists_r : forall A (x:A) H J,
--   (H ==> J x) ->
--   H ==> (\exists x, J x).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem himpl_hexists_r {P : HProp α} {J : β → HProp α} (x : β) (hx : himpl P (J x)) : himpl P (hexists J) := fun h hp => ⟨x, hx h hp⟩

-- 
-- (** [] *)
-- 
-- (** Reciprocally, consider an entailment [(\exists x, (J x)) ==> H]. To
--     establish this entailment, one has to prove that, whatever the value of [x],
--     the predicate [J x] entails [H]. Indeed the former proposition asserts that
--     if a heap [h] satisfies [J x] for some [x], then [h] satisfies [H'], while
--     the latter asserts that if, for some [x], the predicate [h] satisfies [J x],
--     then [h] satisfies [H'].
-- 반대로 [(\exists x, (J x)) ==> H]를 보이려면 [x]가 어떤 값이든 [J x]가 [H]를 함의함을 증명해야
-- 한다. 앞의 표현은 힙 [h]가 어떤 [x]에 대해 [J x]를 만족하면 [h]가 [H']도 만족한다는 뜻이다. 뒤의
-- 표현은 임의의 [x]에 대해 [h]가 [J x]를 만족하면 [h]가 [H']도 만족한다는 뜻이다.
-- 
--     The "extraction rule for existentials in the left of an entailment" captures
--     the property that existentials can be extracted into the Rocq context. It is
--     stated as follows. (Observe how the existential quantifier on the left of
--     the entailment becomes a universal quantifier outside of the arrow.) *)
-- 함의의 왼쪽에 있는 존재 양화사를 Rocq 문맥으로 꺼내는 규칙은 다음과 같다. 함의 왼쪽에 있던 존재
-- 양화사가 화살표 바깥의 전칭 양화사로 바뀐다는 점에 주목하자.
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (himpl_hexists_l).
-- **** 연습문제: 별 2개, 표준, 특히 유용 (himpl_hexists_l).
-- 
--     Prove the rule [himpl_hexists_l]. *)
-- [himpl_hexists_l] 규칙을 증명하라.
-- 
-- Lemma himpl_hexists_l : forall (A:Type) (H:hprop) (J:A->hprop),
--   (forall x, J x ==> H) ->
--   (\exists x, J x) ==> H.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem himpl_hexists_l {P : HProp α} {J : β → HProp α} (all : ∀ x, himpl (J x) P) : himpl (hexists J) P := fun h ⟨x, hx⟩ => all x h hx

-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Extracting Information from Heap Predicates *)
-- ** 힙 술어에서 정보 꺼내기
-- 
-- (** We next present an example showing how entailments can be used to state
--     lemmas allowing that extract information from particular heap predicates.
--     Concretely, we show that, from a heap predicate of the form
--     [(p ~~> v1) \* (p ~~> v2)], describing two "disjoint" cells that are both
--     "at location [p]", one can extract a contradiction. Indeed, such a state
--     cannot exist. *)
-- 특정 힙 술어에서 어떤 정보를 꺼낼 수 있는지 보조 정리로 기술할 때에도 함의가 유용하다. 예를 들어
-- [(p ~~> v1) \* (p ~~> v2)]는 ‘서로 겹치지 않는’ 두 셀이 모두 ‘주소 [p]에 있다’고 말한다. 그런
-- 상태는 존재할 수 없으므로 이 술어에서 모순을 이끌어 낼 수 있다.
-- 
-- Lemma hstar_hsingle_same_loc : forall (p:loc) (v1 v2:val),
--   (p ~~> v1) \* (p ~~> v2) ==> \[False].

theorem hstar_hsingle_same_loc (p : Nat) (x y : α) :
    himpl (hstar (hsingle p x) (hsingle p y)) (hpure False) := by
  rintro h ⟨a, b, ha, hb, disj, _⟩
  change a = Heap.single p x at ha
  change b = Heap.single p y at hb
  subst a
  subst b
  have no := disj p
  simp [Heap.single, Heap.write] at no

-- 
-- (** The proof of this result exploits a result on finite maps. Essentially, the
--     domain of a single singleton map that binds a location [p] to some value is
--     the singleton set [\{p}], so such a singleton map cannot be disjoint from
--     another singleton map that binds the same location [p].
-- 이 증명에는 유한 맵에 대한 성질이 쓰인다. 주소 [p] 하나에만 값을 할당하는 맵의 정의역은 원소가
-- 하나뿐인 집합 [\{p}]이다. 따라서 같은 주소 [p]에 값을 할당하는 다른 단일 원소 맵과 정의역이 겹칠
-- 수밖에 없다.
-- 
--     Check disjoint_single_single_same_inv : forall (p:loc) (v1 v2:val),
--       Fmap.disjoint (Fmap.single p v1) (Fmap.single p v2) ->
--       False.
-- *)
-- 
-- (** Using this lemma, we can prove [hstar_hsingle_same_loc] by unfolding the
--     definition of [hstar] to reveal the contradiction on the disjointness
-- 이 보조 정리를 쓰면 [hstar]의 정의를 펼쳐 두 맵이 서로소라는 조건에서 모순을 찾아내고
-- [hstar_hsingle_same_loc]를 증명할 수 있다.
--     assumption. *)
-- 
-- Proof using.
--   intros. unfold hsingle. intros h (h1&h2&E1&E2&D&E). false.
--   subst. eapply Fmap.disjoint_single_single_same_inv. eapply D.
-- Qed.
-- 
-- (** More generally, a heap predicate of the form [H \* H] is usually suspicious
--     in Separation Logic. In the simple variant of Separation Logic that we
--     consider in this course, there are only three typical situations where
--     [H \* H] makes sense:
-- 일반적으로 분리 논리에서 [H \* H] 형태의 술어가 보이면 의미를 주의 깊게 살펴야 한다. 이 강의에서
-- 다루는 단순한 분리 논리에서 [H \* H]가 자연스럽게 쓰이는 경우는 보통 세 가지다.
-- 
--        - (1) if [H] is the empty heap predicate [\[]],
-- - (1) [H]가 빈 힙 술어 [\[]]인 경우
--        - (2) if [H] is a pure heap predicate of the form [\[P]], or
-- - (2) [H]가 [\[P]] 형태의 순수 힙 술어인 경우
--        - (3) if [H] has the form [\exists (H0:hprop), H0], which will be written
--              [\GC] in chapter [Affine]. *)
-- - (3) [H]가 [\exists (H0:hprop), H0] 형태인 경우. [Affine] 장에서는 이를 [\GC]로 적는다.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Rules for Naming Heaps *)
-- *** 힙에 이름을 붙이는 규칙
-- 
-- (** We write [= h] as a shorthand for [fun h' => h' = h], that is, the heap
--     predicate that only accepts heaps exactly equal to [h]. *)
-- [fun h' => h' = h]를 줄여서 [= h]로 적는다. 정확히 [h]와 같은 힙만 만족하는 힙 술어다.
-- 
-- (** **** Exercise: 3 stars, standard, optional (hexists_named_eq)
-- **** 연습문제: 별 3개, 표준, 선택 (hexists_named_eq)
-- 
--     Prove that a heap predicate [H] is equivalent to
--     [\exists h, \[H h] \* (= h))].
-- 힙 술어 [H]가 [\exists h, \[H h] \* (= h))]와 동치임을 증명하라.
-- 
--     Hint: In one direction, use [hexists_intro] and [hstar_hpure_l]. In the
--     other, use the extraction rules [himpl_hexists_l] and [himpl_hstar_hpure_l].
-- 힌트: 한 방향에서는 [hexists_intro]와 [hstar_hpure_l]를 쓰고, 반대 방향에서는 추출 규칙
-- [himpl_hexists_l]과 [himpl_hstar_hpure_l]를 쓰라.
--     *)
-- 
-- Lemma hexists_named_eq : forall H,
--   H = (\exists h, \[H h] \* (= h)).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem hexists_named_eq (P : HProp α) :
    P = hexists (fun h => hstar (hpure (P h)) (fun s => s = h)) := by
  apply hprop_eq
  intro s
  constructor
  · intro hp
    exact ⟨s, (hstar_hpure_l _ _ _).mpr ⟨hp, rfl⟩⟩
  · rintro ⟨h, hh⟩
    obtain ⟨hp, rfl⟩ := (hstar_hpure_l _ _ _).mp hh
    exact hp

local infixr:65 " ⋆ " => hstar
local infix:50 " ⊢ₕ " => himpl
local infix:70 " ↦ₕ " => hsingle

/-- 결합·교환법칙으로 양쪽 분리곱을 같은 순서로 정돈한다. -/
local macro "xsimpl" : tactic =>
  `(tactic| simp only [hstar_hempty_l, hstar_hempty_r, hstar_assoc, hstar_comm,
    hstar_comm_assoc, himpl_refl])

private theorem pull_pure_right {p : Prop} {P : HProp α} {h} (hp : (P ⋆ hpure p) h) : p ∧ P h := by
  rw [hstar_comm] at hp
  exact (hstar_hpure_l _ _ _).mp hp

private theorem ex_falso_frame (F : HProp α) {P : HProp α} : hpure False ⋆ F ⊢ₕ P :=
  fun h hh => False.elim ((hstar_hpure_l _ _ h).mp hh).1

-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** The [xsimpl] Tactic *)
-- ** [xsimpl] 전술
-- 
-- (** Simplifying entailments by hand is extremely tedious. Fortunately, it can be
--     automated using a specialized Rocq tactic. This tactic, called [xsimpl],
--     applies to an entailment and implements a 3-step process:
-- 함의를 손으로 단순화하는 작업은 꽤 번거롭다. Rocq에는 이를 자동으로 처리하는 [xsimpl] 전술이
-- 있다. 이 전술은 함의에 대해 다음 세 단계를 수행한다.
-- 
--     - extract pure facts and existential quantifiers from the LHS;
-- - 좌변에서 순수 명제와 존재 양화사를 꺼낸다.
--     - instantial existential quantifiers from the RHS, using either Rocq
--       unification variables or user-provided hints (details are explained
--       further on);
-- - 우변에서 존재 양화된 변수를 구체화한다. 이때 Rocq의 단일화 변수를 쓰거나 사용자가 힌트로 준
-- 값을 넣는다. 자세한 과정은 뒤에서 살펴본다.
--     - cancel out predicates that occur on both the LHS and RHS; certain
--       Rocq unification variables may be instantiated during that process.
-- - 좌변과 우변에 공통으로 나타나는 술어를 소거한다. 이 과정에서 Rocq의 단일화 변수의 값이
-- 정해지기도 한다.
-- 
--     These steps are detailed and illustrated in the subsections that follow. *)
-- 이어지는 절에서 각 단계를 예와 함께 살펴본다.
-- 
-- (** To make the [xsimpl] tactic available, we import the [LibSepReference], over
--     a scope delimited by the module named [XsimplTactic]. When doing so, the
--     Separation Logic operators and entailments refer to the definitions from
--     [LibSepReference]. These definitions are essentially the same as those
--     presented in [Hprop] and earlier in the present chapter. *)
-- 여기서는 [XsimplTactic] 모듈 안에서 [LibSepReference]를 불러와 [xsimpl]을 사용한다. 이 범위에서
-- 분리 논리의 연산자와 함의는 [LibSepReference]의 정의를 가리킨다. 그 정의는 [Hprop]과 이 장의
-- 앞부분에서 본 정의와 본질적으로 같다.
-- 
-- Module XsimplTactic.
-- Import LibSepReference.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** [xsimpl] Extracts Pure Facts and Quantifiers in LHS *)
-- *** [xsimpl]로 좌변의 순수 명제와 양화사 꺼내기
-- 
-- (** The first feature of [xsimpl] is its ability to extract the pure facts and
--     existential quantifiers from the left-hand side out into the Rocq context.
-- [xsimpl]의 첫 번째 기능은 좌변의 순수 명제와 존재 양화사를 Rocq 문맥으로 꺼내는 것이다.
-- 
--     In the example below, the pure fact [n > 0] appears in the LHS. After
--     calling [xsimpl], this pure fact is turned into a hypothesis, which may be
--     introduced with a name into the Rocq context. *)
-- 다음 예에서 좌변에는 순수 명제 [n > 0]이 있다. [xsimpl]을 호출하면 이 명제가 가설로 바뀌고,
-- 이름을 붙여 Rocq 문맥에 도입할 수 있다.
-- 
-- Lemma xsimpl_demo_lhs_hpure : forall H1 H2 H3 H4 (n:int),
--   H1 \* H2 \* \[n > 0] \* H3 ==> H4.
-- Proof using.
--   intros. xsimpl. intros Hn.
-- Abort.

def xsimpl_demo_lhs_hpure_goal (H₁ H₂ H₃ H₄ : HProp α) (n : Int) : Prop :=
  H₁ ⋆ H₂ ⋆ hpure (n > 0) ⋆ H₃ ⊢ₕ H₄

-- 
-- (** In case the LHS includes a contradiction, such as the pure fact [False], the
--     goal gets solved immediately by [xsimpl]. *)
-- 좌변에 순수 명제 [False] 같은 모순이 있으면 [xsimpl]이 곧바로 목표를 해결한다.
-- 
-- Lemma xsimpl_demo_lhs_hpure : forall H1 H2 H3 H4,
--   H1 \* H2 \* \[False] \* H3 ==> H4.
-- Proof using.
--   intros. xsimpl.
-- Qed.

theorem xsimpl_demo_lhs_hpure (H₁ H₂ H₃ H₄ : HProp α) :
    H₁ ⋆ H₂ ⋆ hpure False ⋆ H₃ ⊢ₕ H₄ := by
  rintro _ ⟨_, _, _, ⟨_, _, _, hh, _, _⟩, _, _⟩
  exact False.elim ((hstar_hpure_l _ _ _).mp hh).1

-- 
-- (** The [xsimpl] tactic also extracts existential quantifiers from the LHS. It
--     turns them into universally quantified variables outside of the entailment
--     relation. *)
-- [xsimpl]은 좌변의 존재 양화사도 꺼낸다. 그러면 존재 양화된 변수가 함의 바깥에서 전칭 양화된
-- 변수로 바뀐다.
-- 
-- Lemma xsimpl_demo_lhs_hexists : forall H1 H2 H3 H4 (p:loc),
--   H1 \* \exists (n:int), (p ~~> n \* H2) \* H3 ==> H4.
-- Proof using.
--   intros. xsimpl. intros n.
-- Abort.

def xsimpl_demo_lhs_hexists_goal (H₁ H₂ H₃ H₄ : HProp Int) (p : Nat) : Prop :=
  H₁ ⋆ hexists (fun n : Int => ((p ↦ₕ n) ⋆ H₂) ⋆ H₃) ⊢ₕ H₄

-- 
-- (** A single call to [xsimpl] extracts _all_ the pure facts and quantifiers from
--     the LHS. *)
-- [xsimpl]을 한 번 호출하면 좌변의 순수 명제와 양화사를 _모두_ 꺼낸다.
-- 
-- Lemma xsimpl_demo_lhs_several : forall H1 H2 H3 H4 (p q:loc),
--   H1 \* \exists (n:int), (p ~~> n \* \[n > 0] \* H2) \* \[p <> q] \* H3 ==> H4.
-- Proof using.
--   intros. xsimpl. intros n Hn Hp.
-- Abort.

def xsimpl_demo_lhs_several_goal (H₁ H₂ H₃ H₄ : HProp Int) (p q : Nat) : Prop :=
  H₁ ⋆ hexists (fun n : Int => ((p ↦ₕ n) ⋆ hpure (n > 0) ⋆ H₂) ⋆ hpure (p ≠ q) ⋆ H₃) ⊢ₕ H₄

-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** [xsimpl] Cancels Out Heap Predicates from LHS and RHS *)
-- *** [xsimpl]로 양변의 힙 술어 소거하기
-- 
-- (** The second feature of [xsimpl] is its ability to cancel out similar heap
--     predicates that occur on both sides of an entailment.
-- [xsimpl]의 두 번째 기능은 함의 양변에서 서로 일치하는 힙 술어를 찾아 소거하는 것이다.
-- 
--     In the example below, [H2] occurs on both sides, so it is canceled out by
--     [xsimpl]. *)
-- 다음 예에서는 [H2]가 양변에 있으므로 [xsimpl]이 이를 소거한다.
-- 
-- Lemma xsimpl_demo_cancel_one : forall H1 H2 H3 H4 H5 H6 H7,
--   H1 \* H2 \* H3 \* H4 ==> H5 \* H6 \* H2 \* H7.
-- Proof using.
--   intros. xsimpl.
-- Abort.

def xsimpl_demo_cancel_one_goal (H₁ H₂ H₃ H₄ H₅ H₆ H₇ : HProp α) : Prop :=
  H₁ ⋆ H₂ ⋆ H₃ ⋆ H₄ ⊢ₕ H₅ ⋆ H₆ ⋆ H₂ ⋆ H₇

-- 
-- (** [xsimpl] actually cancels out _all_ the heap predicates that it can spot
--     appearing on both sides. In the example below, [H2], [H3], and [H4] are
--     canceled out. *)
-- [xsimpl]은 양변에서 찾아낸 힙 술어를 _모두_ 소거한다. 다음 예에서는 [H2], [H3], [H4]가 소거된다.
-- 
-- Lemma xsimpl_demo_cancel_many : forall H1 H2 H3 H4 H5,
--   H1 \* H2 \* H3 \* H4 ==> H4 \* H3 \* H5 \* H2.
-- Proof using.
--   intros. xsimpl.
-- Abort.

def xsimpl_demo_cancel_many_goal (H₁ H₂ H₃ H₄ H₅ : HProp α) : Prop :=
  H₁ ⋆ H₂ ⋆ H₃ ⋆ H₄ ⊢ₕ H₄ ⋆ H₃ ⋆ H₅ ⋆ H₂

-- 
-- (** If all the pieces of heap predicate get canceled out, the remaining proof
--     obligation is [\[] ==> \[]]. In this case, [xsimpl] automatically solves the
--     goal by invoking the reflexivity of entailment. *)
-- 힙 술어의 모든 부분이 소거되면 증명할 것은 [\[] ==> \[]]뿐이다. 이때 [xsimpl]은 함의의 반사성을
-- 적용해 자동으로 목표를 해결한다.
-- 
-- Lemma xsimpl_demo_cancel_all : forall H1 H2 H3 H4,
--   H1 \* H2 \* H3 \* H4 ==> H4 \* H3 \* H1 \* H2.
-- Proof using.
--   intros. xsimpl.
-- Qed.

theorem xsimpl_demo_cancel_all (H₁ H₂ H₃ H₄ : HProp α) :
    H₁ ⋆ H₂ ⋆ H₃ ⋆ H₄ ⊢ₕ H₄ ⋆ H₃ ⋆ H₁ ⋆ H₂ := by xsimpl

-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** [xsimpl] Instantiates Pure Facts and Quantifiers in the RHS *)
-- *** [xsimpl]로 우변의 순수 명제와 양화사 다루기
-- 
-- (** The third feature of [xsimpl] is its ability to extract pure facts from the
--     RHS as separate subgoals and to instantiate existential quantifiers from the
--     RHS.
-- [xsimpl]의 세 번째 기능은 우변의 순수 명제를 별도의 하위 목표로 꺼내고, 우변의 존재 양화사에
-- 값을 넣는 것이다.
-- 
--     Let us first illustrate how it deals with pure facts. In the example below,
--     the fact [n > 0] gets spawned in a separated subgoal. *)
-- 먼저 순수 명제를 다루는 예를 보자. 다음 예에서는 [n > 0]이 별도의 하위 목표가 된다.
-- 
-- Lemma xsimpl_demo_rhs_hpure : forall H1 H2 H3 (n:int),
--   H1 ==> H2 \* \[n > 0] \* H3.
-- Proof using.
--   intros. xsimpl.
-- Abort.

def xsimpl_demo_rhs_hpure_goal (H₁ H₂ H₃ : HProp α) (n : Int) : Prop :=
  H₁ ⊢ₕ H₂ ⋆ hpure (n > 0) ⋆ H₃

-- 
-- (** When it encounters an existential quantifier in the RHS, the [xsimpl] tactic
--     introduces a unification variable denoted by a question mark, that is, an
--     "evar", in Rocq terminology. Here, [xsimpl] turns [\exists n, .. p ~~> n ..]
--     into [.. p ~~> ?Goal ..], where [?Goal] is the evar. *)
-- [xsimpl]은 우변에서 존재 양화사를 만나면 물음표로 표시한 단일화 변수를 도입한다. Rocq에서는 이를
-- ‘evar’라고 한다. 여기서는 [\exists n, .. p ~~> n ..]가 [.. p ~~> ?Goal ..]로 바뀌며, [?Goal]이
-- evar다.
-- 
-- Lemma xsimpl_demo_rhs_hexists : forall H1 H2 H3 H4 (p:loc),
--   H1 ==> H2 \* \exists (n:int), (p ~~> n \* H3) \* H4.
-- Proof using.
--   intros. xsimpl.
-- (** The output of the command [Show Existentials] shows [Existential 1], named
--     [?Goal], of type [int]. This "evar" corresponds to the value assigned to the
--     existentially quantified variable [n]. *)
-- [Show Existentials]를 실행하면 [Existential 1]의 이름이 [?Goal]이고 타입은 [int]임을 확인할 수
-- 있다. 이 evar가 존재 양화된 변수 [n]에 넣을 값을 나타낸다.
-- Abort.

def xsimpl_demo_rhs_hexists_goal (H₁ H₂ H₃ H₄ : HProp Int) (p : Nat) : Prop :=
  H₁ ⊢ₕ H₂ ⋆ hexists (fun n => ((p ↦ₕ n) ⋆ H₃) ⋆ H₄)

-- 
-- (** The "evar" often gets subsequently instantiated as a result of a
--     cancellation step. For example, in the example below, [xsimpl] instantiates
--     the existentially quantified variable [n] as [?Goal], then cancels out
--     [p ~~> ?Goal] from the LHS against [p ~~> 3] on the right-hand-side, thereby
--     unifying [?Goal] with [3]. As a result, the "evar" [?Goal] is never visible.
-- 이 변수의 값은 뒤이은 소거 단계에서 정해지는 경우가 많다. 다음 예에서 [xsimpl]은 존재 양화된 [n]에
-- [?Goal]을 넣고, 좌변의 [p ~~> ?Goal]을 우변의 [p ~~> 3]과 소거하면서 [?Goal]을 [3]과 통일한다.
-- 그래서 사용자는 evar [?Goal]을 직접 볼 일이 없다.
--     *)
-- 
-- Lemma xsimpl_demo_rhs_hexists_unify : forall H1 H2 H3 H4 (p:loc),
--   H1 \* (p ~~> 3) ==> H2 \* \exists (n:int), (p ~~> n \* H3) \* H4.
-- Proof using.
--   intros. xsimpl.
-- Abort.

def xsimpl_demo_rhs_hexists_unify_goal (H₁ H₂ H₃ H₄ : HProp Int) (p : Nat) : Prop :=
  H₁ ⋆ (p ↦ₕ 3) ⊢ₕ H₂ ⋆ hexists (fun n => ((p ↦ₕ n) ⋆ H₃) ⋆ H₄)

-- 
-- (** The instantiation of "evars" can only be observed if there is another
--     occurrence of the same variable in the entailment. In the next example,
--     which refines the previous one, observe how the assertion [n > 0] that
--     appears in the LHS gets turned into the proof obligation [3 > 0]. This
--     results from [n] being unified with [3] when [p ~~> n] is cancelled against
--     [p ~~> 3]. *)
-- 함의 안에서 같은 변수가 다른 곳에도 나타날 때만 evar에 값이 들어간 흔적을 볼 수 있다. 앞의 예를
-- 조금 바꾼 다음 예에서는 좌변의 단언 [n > 0]이 증명 목표 [3 > 0]으로 바뀐다. [p ~~> n]을
-- [p ~~> 3]과 소거하는 과정에서 [n]이 [3]과 통일되기 때문이다.
-- 
-- Lemma xsimpl_demo_rhs_hexists_unify_view : forall H1 H2 H4 (p:loc),
--   H1 \* (p ~~> 3) ==> H2 \* \exists (n:int), (p ~~> n \* \[n > 0]) \* H4.
-- Proof using.
--   intros. xsimpl.
-- Abort.

def xsimpl_demo_rhs_hexists_unify_view_goal (H₁ H₂ H₄ : HProp Int) (p : Nat) : Prop :=
  H₁ ⋆ (p ↦ₕ 3) ⊢ₕ H₂ ⋆ hexists (fun n => ((p ↦ₕ n) ⋆ hpure (n > 0)) ⋆ H₄)

-- 
-- (** In practice, in most cases, [xsimpl] would instantiate existentials on the
--     left-hand side, then discharge what remains of the entailment. Here are two
--     typical examples. *)
-- 실제로는 대부분 [xsimpl]이 좌변의 존재 변수에 값을 넣은 뒤 함의에서 남은 부분까지 해결한다.
-- 다음은 전형적인 예 두 가지다.
-- 
-- Lemma xsimpl_demo_rhs_exists_solved_1 : forall (p:loc),
--   p ~~> 3 ==>
--   \exists (n:int), p ~~> n.
-- Proof using. xsimpl. Qed.

theorem xsimpl_demo_rhs_exists_solved_1 (p : Nat) :
    p ↦ₕ (3 : Int) ⊢ₕ hexists (fun n => p ↦ₕ n) := fun _ hh => ⟨3, hh⟩

-- 
-- Lemma xsimpl_demo_rhs_exists_solved_2 : forall (p q:loc),
--   p ~~> 3 \* q ~~> 3 ==>
--   \exists (n:int), p ~~> n \* q ~~> n.
-- Proof using. xsimpl. Qed.

theorem xsimpl_demo_rhs_exists_solved_2 (p q : Nat) :
    (p ↦ₕ (3 : Int)) ⋆ (q ↦ₕ 3) ⊢ₕ hexists (fun n => (p ↦ₕ n) ⋆ (q ↦ₕ n)) :=
  fun _ hh => ⟨3, hh⟩

-- 
-- (** In certain situations, it may be desirable to provide an explicit value for
--     instantiating an existential quantifier that occurs in the RHS. The [xsimpl]
--     tactic accepts arguments, which will be used to instantiate the existentials
--     (on a first-match basis). The syntax is [xsimpl v1 .. vn]. *)
-- 우변의 존재 양화사에 넣을 값을 직접 지정하고 싶을 때도 있다. [xsimpl]은 인자를 받아 처음으로
-- 일치하는 존재 변수부터 값을 넣는다. 문법은 [xsimpl v1 .. vn]이다.
-- 
-- Lemma xsimpl_demo_rhs_hints : forall H1 (p q:loc),
--   H1 ==> \exists (n m:int), (p ~~> n \* q ~~> m).
-- Proof using.
--   intros. xsimpl 8 9.
-- Abort.

def xsimpl_demo_rhs_hints_goal (H : HProp Int) (p q : Nat) : Prop :=
  H ⊢ₕ hexists (fun n => hexists fun m => (p ↦ₕ n) ⋆ (q ↦ₕ m))

-- 
-- (** If two existential quantifiers quantify variables of the same type, it is
--     possible to provide a value for only the second quantifier by passing as
--     first argument to [xsimpl] the special value [__]. The following example
--     shows how, on LHS of the form [\exists n m, ...], the tactic [xsimpl __ 9]
--     instantiates [m] with [9] while leaving [n] as an unresolved evar. *)
-- 두 존재 변수가 같은 타입일 때 두 번째 변수의 값만 주려면 [xsimpl]의 첫 인자에 특수한 값 [__]를
-- 쓰면 된다. 다음 예에서는 좌변이 [\exists n m, ...] 형태일 때 [xsimpl __ 9]가 [m]에는 [9]를 넣고
-- [n]은 값이 정해지지 않은 evar로 남겨 둔다.
-- 
-- Lemma xsimpl_demo_rhs_hints_evar : forall H1 (p q:loc),
--   H1 ==> \exists (n m:int), (p ~~> n \* q ~~> m).
-- Proof using.
--   intros. xsimpl __ 9.
-- Abort.

def xsimpl_demo_rhs_hints_evar_goal := xsimpl_demo_rhs_hints_goal

-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** [xsimpl] on Entailments Between Postconditions *)
-- *** 사후조건 사이의 함의에 [xsimpl] 적용하기
-- 
-- (** The tactic [xsimpl] also applies on goals of the form [Q1 ===> Q2].
-- [xsimpl]은 [Q1 ===> Q2] 형태의 목표에도 쓸 수 있다.
-- 
--     For such goals, it unfolds the definition of [===>] to reveal an entailment
--     of the form [==>], then invokes the [xsimpl] tactic. *)
-- 이 경우 [===>]의 정의를 펼쳐 [==>] 형태의 함의를 얻은 뒤 [xsimpl]을 호출한다.
-- 
-- Lemma qimpl_example_1 : forall (Q1 Q2:val->hprop) (H2 H3:hprop),
--   Q1 \*+ H2 ===> Q2 \*+ H2 \*+ H3.
-- Proof using. intros. xsimpl. intros r. Abort.

def qimpl_example_1_goal (Q₁ Q₂ : β → HProp α) (H₂ H₃ : HProp α) : Prop :=
  qimpl (fun v => Q₁ v ⋆ H₂) (fun v => (Q₂ v ⋆ H₂) ⋆ H₃)

-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Example: Entailment Proofs using [xpull] and [xsimpl] *)
-- *** 예제: [xpull]과 [xsimpl]로 함의 증명하기
-- 
-- (** The [xpull] tactic is a restricted version of [xsimpl]: it operates on the
--     left-hand side of the entailment, but leaves the right-hand side untouched.
--     In other words, [xpull] performs only the first half of the work that
--     [xsimpl] would do. *)
-- [xpull]은 [xsimpl]의 일부 기능만 수행한다. 함의의 좌변만 다루고 우변은 그대로 둔다. 다시 말해
-- [xsimpl]이 하는 일 중 앞부분만 수행한다.
-- 
-- Lemma xpull_example_1 : forall (p:loc),
--   \exists (n:int), p ~~> n ==>
--   \exists (m:int), p ~~> (m + 1).
-- Proof using.
--   intros. xpull.
-- Abort.

def xpull_example_1_goal (p : Nat) : Prop :=
  hexists (fun n : Int => p ↦ₕ n) ⊢ₕ hexists (fun m : Int => p ↦ₕ (m + 1))

-- 
-- Lemma xpull_example_2 : forall (H:hprop),
--   \[False] ==> H.
-- Proof using. xpull. Qed.

theorem xpull_example_2 (P : HProp α) : hpure False ⊢ₕ P := fun _ h => h.2.elim

-- 
-- (** The next example illustrates an interesting situation where [xpull] is
--     required because a plain call to [xsimpl] leads to an awkward goal. This
--     examples involves a nontrivial instantiation of an existential quantifier on
--     the right-hand side of the entailment. However, we cannot provide an
--     explicit hint to [xsimpl] before extracting an existential quantifier that
--     appears on the left-hand side of the entailment. Here is the example. *)
-- 다음은 [xsimpl]을 바로 호출하면 목표가 다루기 어려운 형태가 되어 [xpull]이 필요한 예다. 함의
-- 우변의 존재 변수에 넣을 값이 단순하지 않은데, 좌변의 존재 양화사를 꺼내기 전에는 [xsimpl]에
-- 명시적인 힌트를 줄 수 없다.
-- 
-- Lemma xpull_example_3 : forall (p:loc),
--   (\exists (n:int), p ~~> n) ==>
--   (\exists (m:int), p ~~> (m + 1)).
-- Proof using.
--   intros.
--   (* xsimpl.

theorem xpull_example_3 (p : Nat) :
    hexists (fun n : Int => p ↦ₕ n) ⊢ₕ hexists (fun m : Int => p ↦ₕ (m + 1)) := by
  rintro s ⟨n, hn⟩
  refine ⟨n - 1, ?_⟩
  simpa using hn

-- 
--     Invoking [xsimpl] here leaves the goal [forall x, x = ?Goal + 1]. This
--     statement is technically provable, because [?Goal] can be instantiated with
--     [x - 1]. Yet, discharging such a proof obligation, which features a Rocq
--     meta-variable [?Goal] that depends on a bound variable [x] is rather awkward
--     and impractical.
-- 여기서 [xsimpl]을 호출하면 [forall x, x = ?Goal + 1]이 남는다. [?Goal]에 [x - 1]을 넣으면 되므로
-- 원리상 증명할 수는 있다. 하지만 이렇게 묶인 변수 [x]에 의존하는 Rocq 메타변수 [?Goal]이 목표
-- 안에 남으면 실제로 증명을 진행하기가 여간 까다롭지 않다.
-- 
--     The proper route to solving this kind of entailment is to first extract the
--     [\exists n] into the context, then use [xsimpl (n-1)] to provide as hint to
--     [xsimpl] that [m] should be instantiated with [n-1]. *)
-- 이런 함의에서는 먼저 [\exists n]을 문맥으로 꺼낸다. 그런 뒤 [xsimpl (n-1)]을 써서 [m]에 [n-1]을
-- 넣으라는 힌트를 [xsimpl]에 준다.
--   xpull. intros n. xsimpl (n-1). math.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** The [xchange] Tactic *)
-- ** [xchange] 전술
-- 
-- (** The tactic [xchange] is to entailment what [rewrite] is to equality.
-- 등식에서 [rewrite]가 하는 일을 함의에서는 [xchange]가 한다.
-- 
--     Assume an entailment goal of the form [H1 \* H2 \* H3 ==> H4]. Assume an
--     entailment assumption [M], say [H2 ==> H2']. Then [xchange M] turns the goal
--     into [H1 \* H2' \* H3 ==> H4], effectively replacing [H2] with [H2']. *)
-- 목표가 [H1 \* H2 \* H3 ==> H4]이고, 가설 [M]이 [H2 ==> H2']라고 하자. [xchange M]을 호출하면
-- 목표는 [H1 \* H2' \* H3 ==> H4]가 된다. 즉, [H2]를 [H2']으로 교체한다.
-- 
-- Lemma xchange_demo_base : forall H1 H2 H2' H3 H4,
--   H2 ==> H2' ->
--   H1 \* H2 \* H3 ==> H4.
-- Proof using.
--   introv M. xchange M.
--   (* Note that freshly produced items appear to the front *)
-- 새로 생긴 항목이 맨 앞에 나타난다는 점에 주목하자.
-- Abort.

def xchange_demo_base_goal (H₁ H₂ H₂' H₃ H₄ : HProp α) : Prop :=
  (H₂ ⊢ₕ H₂') → H₁ ⋆ H₂ ⋆ H₃ ⊢ₕ H₄

-- 
-- (** The [xchange] tactic can also take an equality as an argument; [xchange M]
--     exploits the left-to-right direction of an equality [M], whereas
--     [xchange <- M] exploits the right-to-left direction. *)
-- [xchange]의 인자로 등식을 줄 수도 있다. [xchange M]은 등식 [M]을 왼쪽에서 오른쪽으로 쓰고,
-- [xchange <- M]은 오른쪽에서 왼쪽으로 쓴다.
-- 
-- Lemma xchange_demo_eq : forall H1 H2 H3 H4 H5,
--   H1 \* H3 = H5 ->
--   H1 \* H2 \* H3 ==> H4.
-- Proof using.
--   introv M. xchange M.
--   xchange <- M.
-- Abort.

def xchange_demo_eq_goal (H₁ H₂ H₃ H₄ H₅ : HProp α) : Prop :=
  (H₁ ⋆ H₃ = H₅) → H₁ ⋆ H₂ ⋆ H₃ ⊢ₕ H₄

-- 
-- (** The tactic [xchange M] will accept a lemma or hypothesis [M] with universal
--     quantifiers, as long as its conclusion is an equality or an entailment. In
--     such case, [xchange M] instantiates [M] before attemting to perform a
--     replacement. *)
-- [xchange M]은 결론이 등식이나 함의라면 전칭 양화사가 있는 보조 정리나 가설 [M]도 받는다. 이때
-- [xchange M]은 먼저 [M]의 변수에 값을 넣은 뒤 치환을 시도한다.
-- 
-- Lemma xchange_demo_inst : forall H1 (J J':int->hprop) H3 H4,
--   (forall n, J n = J' (n+1)) ->
--   H1 \* J 3 \* H3 ==> H4.
-- Proof using.
--   introv M. xchange M.
-- Abort.

def xchange_demo_inst_goal (H₁ H₃ H₄ : HProp α) (J J' : Int → HProp α) : Prop :=
  (∀ n, J n = J' (n + 1)) → H₁ ⋆ J 3 ⋆ H₃ ⊢ₕ H₄

-- 
-- (* ================================================================= *)
-- (** ** Identifying True and False Entailments *)
-- ** 참인 함의와 거짓인 함의 구분하기
-- 
-- (** Quiz: For each entailment below, indicate (without a Rocq proof) whether it
--     is true or false. Solutions appear further on. *)
-- 퀴즈: 아래의 함의가 각각 참인지 거짓인지 Rocq로 증명하지 말고 판단해 보라. 정답은 뒤에 나온다.
-- 
-- Module EntailmentQuiz.
-- 
-- Implicit Types p q : loc.
-- Implicit Types n m : int.
-- 
-- Parameter case_study_1 : forall p q,
--       p ~~> 3 \* q ~~> 4
--   ==> q ~~> 4 \* p ~~> 3.

def quiz_1 (p q : Nat) : Prop :=
  (p ↦ₕ (3 : Int)) ⋆ (q ↦ₕ 4) ⊢ₕ (q ↦ₕ 4) ⋆ (p ↦ₕ 3)

-- 
-- Parameter case_study_2 : forall p q,
--       p ~~> 3
--   ==> q ~~> 4 \* p ~~> 3.

def quiz_2 (p q : Nat) : Prop :=
  (p ↦ₕ (3 : Int)) ⊢ₕ (q ↦ₕ 4) ⋆ (p ↦ₕ 3)

-- 
-- Parameter case_study_3 : forall p q,
--       q ~~> 4 \* p ~~> 3
--   ==> p ~~> 3.

def quiz_3 (p q : Nat) : Prop :=
  (q ↦ₕ (4 : Int)) ⋆ (p ↦ₕ 3) ⊢ₕ p ↦ₕ 3

-- 
-- Parameter case_study_4 : forall p q,
--       \[False] \* p ~~> 3
--   ==> p ~~> 4 \* q ~~> 4.

def quiz_4 (p q : Nat) : Prop :=
  hpure False ⋆ (p ↦ₕ (3 : Int)) ⊢ₕ (p ↦ₕ 4) ⋆ (q ↦ₕ 4)

-- 
-- Parameter case_study_5 : forall p q,
--       p ~~> 3 \* q ~~> 4
--   ==> \[False].

def quiz_5 (p q : Nat) : Prop :=
  (p ↦ₕ (3 : Int)) ⋆ (q ↦ₕ 4) ⊢ₕ hpure False

-- 
-- Parameter case_study_6 : forall p,
--       p ~~> 3 \* p ~~> 4
--   ==> \[False].

def quiz_6 (p : Nat) : Prop :=
  (p ↦ₕ (3 : Int)) ⋆ (p ↦ₕ 4) ⊢ₕ hpure False

-- 
-- Parameter case_study_7 : forall p,
--       p ~~> 3 \* p ~~> 3
--   ==> \[False].

def quiz_7 (p : Nat) : Prop :=
  (p ↦ₕ (3 : Int)) ⋆ (p ↦ₕ 3) ⊢ₕ hpure False

-- 
-- Parameter case_study_8 : forall p,
--       p ~~> 3
--   ==> \exists n, p ~~> n.

def quiz_8 (p : Nat) : Prop :=
  (p ↦ₕ (3 : Int)) ⊢ₕ hexists (fun n => p ↦ₕ n)

-- 
-- Parameter case_study_9 : forall p,
--       exists n, p ~~> n
--   ==> p ~~> 3.

def quiz_9 (p : Nat) : Prop :=
  hexists (fun n : Int => p ↦ₕ n) ⊢ₕ (p ↦ₕ 3)

theorem case_study_9_false (p : Nat) : ¬ quiz_9 p := by
  intro claim
  have eq := claim (Heap.single p 4) ⟨4, rfl⟩
  change Heap.single p (4 : Int) = Heap.single p 3 at eq
  have same := congrArg (fun h : Heap Int => h.lookup p) eq
  simp [Heap.single, Heap.write] at same

-- 
-- Parameter case_study_10 : forall p,
--       \exists n, p ~~> n \* \[n > 0]
--   ==> \exists n, \[n > 1] \* p ~~> (n-1).

def quiz_10 (p : Nat) : Prop :=
  hexists (fun n : Int => (p ↦ₕ n) ⋆ hpure (n > 0)) ⊢ₕ hexists (fun n : Int => hpure (n > 1) ⋆ (p ↦ₕ (n - 1)))

-- 
-- Parameter case_study_11 : forall p q,
--       p ~~> 3 \* q ~~> 3
--   ==> \exists n, p ~~> n \* q ~~> n.

def quiz_11 (p q : Nat) : Prop :=
  (p ↦ₕ (3 : Int)) ⋆ (q ↦ₕ 3) ⊢ₕ hexists (fun n => (p ↦ₕ n) ⋆ (q ↦ₕ n))

-- 
-- Parameter case_study_12 : forall p n,
--       p ~~> n \* \[n > 0] \* \[n < 0]
--   ==> p ~~> n \* p ~~> n.

def quiz_12 (p : Nat) (n : Int) : Prop :=
  (p ↦ₕ n) ⋆ hpure (n > 0) ⋆ hpure (n < 0) ⊢ₕ (p ↦ₕ n) ⋆ (p ↦ₕ n)

-- 
-- End EntailmentQuiz.
-- 
-- Module EntailmentQuizAnswers.
-- 
-- (** The answers to the quiz are as follows.
-- 퀴즈의 정답은 다음과 같다.
-- 
--     1. True, by commutativity.
-- 1. 참. 교환법칙이 성립한다.
-- 
--     2. False, because one cell does not entail two cells.
-- 2. 거짓. 셀 하나가 있다는 사실로부터 셀 두 개가 있다는 결론은 나오지 않는다.
-- 
--     3. False, because two cells do not entail one cell.
-- 3. 거짓. 정확히 두 셀로 이루어진 힙은 셀 하나로 이루어진 힙이 아니다.
-- 
--     4. True, because \[False] entails anything.
-- 4. 참. \[False]로부터는 무엇이든 따라온다.
-- 
--     5. False, because a satisfiable heap predicate does not entail \[False].
-- 5. 거짓. 만족 가능한 힙 술어는 \[False]를 함의하지 않는다.
-- 
--     6. True, because a cell cannot be starred with itself.
-- 6. 참. 한 셀과 그 셀 자체를 분리곱으로 결합할 수 없다.
-- 
--     7. True, because a cell cannot be starred with itself.
-- 7. 참. 같은 셀을 그 셀 자체와 분리곱으로 결합할 수 없다.
-- 
--     8. True, by instantiating [n] with [3].
-- 8. 참. [n]에 [3]을 넣으면 된다.
-- 
--     9. False, because [n] could be something else than [3].
-- 9. 거짓. [n]은 [3]이 아닌 값일 수도 있다.
-- 
--     10. True, by instantiating [n] in RHS with [n+1] for the [n] of the LHS.
-- 10. 참. 좌변의 [n]을 이용해 우변의 [n] 자리에 [n+1]을 넣으면 된다.
-- 
--     11. True, by instantiating [n] with [3].
-- 11. 참. [n]에 [3]을 넣으면 된다.
-- 
--     12. True, because it is equivalent to [\[False] ==> \[False]].
-- 12. 참. [\[False] ==> \[False]]와 동치다.
-- 
--     Proofs for the true results appear below, using the [xsimpl] tactic. *)
-- 아래에서는 [xsimpl] 전술로 참인 명제를 증명한다.
-- 
-- Implicit Types p q : loc.
-- Implicit Types n m : int.
-- 
-- Lemma case_study_1 : forall p q,
--       p ~~> 3 \* q ~~> 4
--   ==> q ~~> 4 \* p ~~> 3.
-- Proof using. xsimpl. Qed.

theorem case_study_1 (p q : Nat) :
    (p ↦ₕ (3 : Int)) ⋆ (q ↦ₕ 4) ⊢ₕ (q ↦ₕ 4) ⋆ (p ↦ₕ 3) := by xsimpl

-- 
-- Lemma case_study_4 : forall p q,
--       \[False] \* p ~~> 3
--   ==> p ~~> 4 \* q ~~> 4.
-- Proof using. xsimpl. Qed.

theorem case_study_4 (p q : Nat) :
    hpure False ⋆ (p ↦ₕ (3 : Int)) ⊢ₕ (p ↦ₕ 4) ⋆ (q ↦ₕ 4) := ex_falso_frame _

-- 
-- Lemma case_study_6 : forall p,
--       p ~~> 3 \* p ~~> 4
--   ==> \[False].
-- Proof using. intros. xchange (hstar_hsingle_same_loc p). Qed.

theorem case_study_6 (p : Nat) :
    (p ↦ₕ (3 : Int)) ⋆ (p ↦ₕ 4) ⊢ₕ hpure False := hstar_hsingle_same_loc _ _ _

-- 
-- Lemma case_study_7 : forall p,
--       p ~~> 3 \* p ~~> 3
--   ==> \[False].
-- Proof using. intros. xchange (hstar_hsingle_same_loc p). Qed.

theorem case_study_7 (p : Nat) :
    (p ↦ₕ (3 : Int)) ⋆ (p ↦ₕ 3) ⊢ₕ hpure False := hstar_hsingle_same_loc _ _ _

-- 
-- Lemma case_study_8 : forall p,
--       p ~~> 3
--   ==> \exists n, p ~~> n.
-- Proof using. xsimpl. Qed.

theorem case_study_8 (p : Nat) :
    (p ↦ₕ (3 : Int)) ⊢ₕ hexists (fun n => p ↦ₕ n) := xsimpl_demo_rhs_exists_solved_1 p

-- 
-- Lemma case_study_10 : forall p,
--       \exists n, p ~~> n \* \[n > 0]
--   ==> \exists n, \[n > 1] \* p ~~> (n-1).
-- Proof using.
--   intros. xpull. intros n Hn. xsimpl (n+1).
--   math. math.
-- Qed.

theorem case_study_10 (p : Nat) :
    hexists (fun n : Int => (p ↦ₕ n) ⋆ hpure (n > 0)) ⊢ₕ hexists (fun n : Int => hpure (n > 1) ⋆ (p ↦ₕ (n - 1))) := by
  rintro h ⟨n, hn⟩
  obtain ⟨gt, points⟩ := pull_pure_right hn
  refine ⟨n + 1, (hstar_hpure_l _ _ _).mpr ⟨by omega, ?_⟩⟩
  simpa using points

-- 
-- Lemma case_study_11 : forall p q,
--       p ~~> 3 \* q ~~> 3
--   ==> \exists n, p ~~> n \* q ~~> n.
-- Proof using. xsimpl. Qed.

theorem case_study_11 (p q : Nat) :
    (p ↦ₕ (3 : Int)) ⋆ (q ↦ₕ 3) ⊢ₕ hexists (fun n => (p ↦ₕ n) ⋆ (q ↦ₕ n)) := xsimpl_demo_rhs_exists_solved_2 p q

-- 
-- Lemma case_study_12 : forall p n,
--   p ~~> n \* \[n > 0] \* \[n < 0] ==> p ~~> n \* p ~~> n.
-- Proof using. intros. xsimpl. intros Hn1 Hn2. false. math. Qed.

theorem case_study_12 (p : Nat) (n : Int) :
    (p ↦ₕ n) ⋆ hpure (n > 0) ⋆ hpure (n < 0) ⊢ₕ (p ↦ₕ n) ⋆ (p ↦ₕ n) := by
  rintro h ⟨a, b, _, hh, _, _⟩
  obtain ⟨pos, _, neg⟩ := (hstar_hpure_l _ _ _).mp hh
  omega

-- 
-- End EntailmentQuizAnswers.
-- 
-- (* ################################################################# *)
-- (** * More Details *)
-- * 더 알아보기
-- 
-- (* ================================================================= *)
-- (** ** Proving Entailments by Hand *)
-- ** 함의를 손으로 증명하기
-- 
-- Module EntailmentProofs.
-- Implicit Types p : loc.
-- Implicit Types n : int.
-- 
-- (** Proving an entailment by hand is generally a tedious task. This is why most
--     frameworks based on Separation Logic include an automated tactic for
--     simplifying entailments. In this course, the relevant tactic is named
--     [xsimpl]. In order to fully appreciate what a simplification tactic provides
--     and better understand how it works internally, it is very useful to complete
--     a few entailment proofs by hand. *)
-- 함의를 손으로 증명하는 일은 대체로 번거롭다. 그래서 분리 논리에 기반을 둔 대부분의 프레임워크는
-- 함의를 단순화하는 자동 전술을 제공한다. 이 강의에서는 [xsimpl]이 그 역할을 한다. 이 전술이
-- 얼마나 일을 덜어 주는지 느끼고 내부 동작을 이해하려면 함의를 몇 개 직접 증명해 보는 것이 좋다.
-- 
-- (** **** Exercise: 3 stars, standard, optional (himpl_example_1)
-- **** 연습문제: 별 3개, 표준, 선택 (himpl_example_1)
-- 
--     Prove the example entailment below. Hint: exploit [hstar_comm],
--     [hstar_assoc], or [hstar_comm_assoc] which combines the two, and exploit
--     [himpl_frame_l] or [himpl_frame_r] to cancel out matching pieces. *)
-- 아래 함의를 증명하라. 힌트: [hstar_comm]과 [hstar_assoc], 또는 둘을 결합한 [hstar_comm_assoc]를
-- 활용하라. 서로 일치하는 부분은 [himpl_frame_l]이나 [himpl_frame_r]로 소거하라.
-- 
-- Lemma himpl_example_1 : forall p1 p2 p3 p4,
--       p1 ~~> 6 \* p2 ~~> 7 \* p3 ~~> 8 \* p4 ~~> 9
--   ==> p4 ~~> 9 \* p3 ~~> 8 \* p2 ~~> 7 \* p1 ~~> 6.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem himpl_example_1 (p₁ p₂ p₃ p₄ : Nat) :
    (p₁ ↦ₕ (6 : Int)) ⋆ (p₂ ↦ₕ 7) ⋆ (p₃ ↦ₕ 8) ⋆ (p₄ ↦ₕ 9) ⊢ₕ
    (p₄ ↦ₕ 9) ⋆ (p₃ ↦ₕ 8) ⋆ (p₂ ↦ₕ 7) ⋆ (p₁ ↦ₕ 6) := by xsimpl

-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (himpl_example_2)
-- **** 연습문제: 별 2개, 표준, 선택 (himpl_example_2)
-- 
--     Prove the example entailment below. Hint: use [himpl_hstar_hpure_l] to
--     extract pure facts, once they appear at the head of the left-hand side of
--     the entailment. For arithmetic inequalities, use the [math] tactic. *)
-- 아래 함의를 증명하라. 힌트: 순수 명제가 함의 좌변의 맨 앞에 오면 [himpl_hstar_hpure_l]로 꺼내라.
-- 산술 부등식에는 [math] 전술을 쓰라.
-- 
-- Lemma himpl_example_2 : forall p1 p2 p3 n,
--       p1 ~~> 6 \* \[n > 0] \* p2 ~~> 7 \* \[n < 0]
--   ==> p3 ~~> 8.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem himpl_example_2 (p₁ p₂ p₃ : Nat) (n : Int) :
    (p₁ ↦ₕ (6 : Int)) ⋆ hpure (n > 0) ⋆ (p₂ ↦ₕ 7) ⋆ hpure (n < 0) ⊢ₕ (p₃ ↦ₕ 8) := by
  rintro h ⟨a, b, _, hh, _, _⟩
  obtain ⟨pos, hh'⟩ := (hstar_hpure_l _ _ _).mp hh
  obtain ⟨neg, _⟩ := pull_pure_right hh'
  omega

-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (himpl_example_3)
-- **** 연습문제: 별 2개, 표준, 선택 (himpl_example_3)
-- 
--     Prove the example entailment below. Hint: use [himpl_hexists_r],
--     [himpl_hexists_l], [himpl_hstar_hpure_l] and/or [himpl_hstar_hpure_r] to
--     deal with pure facts and quantifiers. You may find the TLC tactic
--     [math_rewrite (n+1-1 = n)] helpful here. *)
-- 아래 함의를 증명하라. 힌트: 순수 명제와 양화사는 [himpl_hexists_r], [himpl_hexists_l],
-- [himpl_hstar_hpure_l], [himpl_hstar_hpure_r] 가운데 필요한 정리를 골라 처리하라. 여기서는 TLC
-- 전술 [math_rewrite (n+1-1 = n)]도 유용하다.
-- 
-- Lemma himpl_example_3 : forall p,
--       \exists n, p ~~> n \* \[n > 0]
--   ==> \exists n, \[n > 1] \* p ~~> (n-1).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem himpl_example_3 (p : Nat) : quiz_10 p := case_study_10 p

-- 
-- (** [] *)
-- 
-- End EntailmentProofs.
-- 
-- (* ================================================================= *)
-- (** ** Inside the [xchange] Tactic *)
-- ** [xchange] 전술의 내부 동작
-- 
-- (** How does the [xchange] tactic work? Consider a goal of the form [H ==> H']
--     and assume [xchange] is invoked with an hypothesis of type [H1 ==> H1'] as
--     argument. It attempts to decompose [H] as the star of [H1] and the rest of
--     [H], call it [H2]. If it succeeds, then the goal [H ==> H'] can be rewritten
--     as [H1 \* H2 ==> H']. To exploit the hypothesis [H1 ==> H1'], the tactic
--     should replace the goal with the entailment [H1' \* H2 ==> H']. The lemma
--     below mimics this piece of reasoning. *)
-- 목표가 [H ==> H']이고 [H1 ==> H1'] 타입의 가설을 [xchange]에 넘겼다고 하자. [xchange]는 [H]를
-- [H1]과 나머지 부분 [H2]의 분리곱으로 나누려고 한다. 나눌 수 있으면 목표 [H ==> H']를
-- [H1 \* H2 ==> H']로 쓸 수 있다. 이제 가설 [H1 ==> H1']을 활용해 목표를 [H1' \* H2 ==> H']로
-- 바꾼다. 다음 보조 정리가 이 추론 과정을 나타낸다.
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (xchange_lemma)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (xchange_lemma)
-- 
--     Prove the following lemma without using [xchange]. *)
-- [xchange]를 사용하지 말고 다음 보조 정리를 증명하라.
-- 
-- Lemma xchange_lemma : forall H1 H1' H H' H2,
--   H1 ==> H1' ->
--   H ==> H1 \* H2 ->
--   H1' \* H2 ==> H' ->
--   H ==> H'.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem xchange_lemma {H₁ H₁' H H' F : HProp α} (change : H₁ ⊢ₕ H₁')
    (split : H ⊢ₕ H₁ ⋆ F) (finish : H₁' ⋆ F ⊢ₕ H') : H ⊢ₕ H' := by
  intro h pre
  obtain ⟨a, b, ha, hb, d, e⟩ := split h pre
  exact finish h ⟨a, b, change a ha, hb, d, e⟩

-- 
-- (** [] *)
-- 
-- End XsimplTactic.
-- 
-- (* ################################################################# *)
-- (** * Optional Material *)
-- * 선택 학습
-- 
-- (* ================================================================= *)
-- (** ** Proofs of Rules for Entailment *)
-- ** 함의 규칙의 증명
-- 
-- (** We next show the details of the proofs establishing some of the fundamental
--     properties of Separation Logic operators. All these results must be proved
--     without help of [xsimpl], because the implementation of [xsimpl] itself
--     depends on these properties.
-- 이제 분리 논리 연산자의 몇 가지 기본 성질을 증명하는 과정을 자세히 살펴본다. [xsimpl]의 구현이
-- 이 성질들에 의존하므로, 여기서는 [xsimpl]의 도움 없이 증명해야 한다.
-- 
--     We begin with the frame property, which is the simplest to prove. *)
-- 먼저 증명이 가장 간단한 프레임 성질부터 살펴보자.
-- 
-- Module EntailmentRulesProofs.
-- 
-- (** **** Exercise: 1 star, standard, especially useful (himpl_frame_l)
-- **** 연습문제: 별 1개, 표준, 특히 유용 (himpl_frame_l)
-- 
--     Prove the frame property for entailment. Hint: unfold the definition of
--     [hstar]. *)
-- 함의의 프레임 성질을 증명하라. 힌트: [hstar]의 정의를 펼쳐라.
-- 
-- Lemma himpl_frame_l : forall H2 H1 H1',
--   H1 ==> H1' ->
--   (H1 \* H2) ==> (H1' \* H2).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem himpl_frame_l {P Q : HProp α} (F : HProp α) (pq : himpl P Q) : himpl (hstar P F) (hstar Q F) :=
  fun _ ⟨a, b, pa, fb, d, e⟩ => ⟨a, b, pq a pa, fb, d, e⟩

-- 
-- (** [] *)
-- 
-- (** The lemma [himpl_frame_l] admits two useful corollaries, presented next. *)
-- 다음 두 정리는 [himpl_frame_l]에서 따라오는 유용한 따름정리다.
-- 
-- (** **** Exercise: 1 star, standard, especially useful (himpl_frame_r)
-- **** 연습문제: 별 1개, 표준, 특히 유용 (himpl_frame_r)
-- 
--     Prove [himpl_frame_r], which is the symmetric of [himpl_frame_l]. *)
-- [himpl_frame_l]의 대칭형인 [himpl_frame_r]를 증명하라.
-- 
-- Lemma himpl_frame_r : forall H1 H2 H2',
--   H2 ==> H2' ->
--   (H1 \* H2) ==> (H1 \* H2').
-- Proof using. (* FILL IN HERE *) Admitted.

theorem himpl_frame_r {F G : HProp α} (P : HProp α) (fg : himpl F G) : himpl (hstar P F) (hstar P G) :=
  fun _ ⟨a, b, pa, fb, d, e⟩ => ⟨a, b, pa, fg b fb, d, e⟩

-- 
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard, especially useful (himpl_frame_lr)
-- **** 연습문제: 별 1개, 표준, 특히 유용 (himpl_frame_lr)
-- 
--     The monotonicity property of the star operator w.r.t. entailment can also be
--     stated in a symmetric fashion, as shown next. Prove this result. Hint:
--     exploit the transitivity of entailment ([himpl_trans]) and the asymmetric
--     monotonicity results from the two prior exercises. *)
-- 함의에 대한 분리곱 연산자의 단조성은 다음처럼 대칭적으로도 쓸 수 있다. 이를 증명하라. 힌트:
-- 함의의 추이성([himpl_trans])과 직전 두 문제에서 증명한 비대칭형 단조성 정리를 활용하라.
-- 
-- Lemma himpl_frame_lr : forall H1 H1' H2 H2',
--   H1 ==> H1' ->
--   H2 ==> H2' ->
--   (H1 \* H2) ==> (H1' \* H2').
-- Proof using. (* FILL IN HERE *) Admitted.

theorem himpl_frame_lr {P Q F G : HProp α} (pq : himpl P Q) (fg : himpl F G) : himpl (hstar P F) (hstar Q G) :=
  himpl_trans (himpl_frame_l F pq) (himpl_frame_r Q fg)

-- 
-- (** [] *)
-- 
-- End EntailmentRulesProofs.
-- 
-- (* ================================================================= *)
-- (** ** Historical Notes *)
-- ** 역사적 배경
-- 
-- (* 2026-08-24 10:09 *)

end SLF.Himpl
