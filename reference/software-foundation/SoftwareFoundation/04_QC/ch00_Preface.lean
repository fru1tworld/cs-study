import Std

/-!
# 서문

_Software Foundations_ 4권에서는 속성 기반 무작위 테스트를 소개한다. 프로그램이 어떤 성질을 만족한다고 증명하거나 손으로
고른 몇 가지 입력으로 확인하는 대신, 컴퓨터가 무작위 입력을 많이 만들어 반례를 찾게 한다. 반례가 나오면 이해하기 쉽도록
더 작은 반례로 축소한다.

지금 읽고 있는 것은 원서 그대로가 아니라 Lean 4에 맞게 고쳐 쓴 판이다. 원서는 다른 증명 보조기용으로 만들어진 도구
QuickChick을 가르치며, 이 도구의 Lean 판은 없다. 이 판에서는 생성기와 축소기, 검사기, 그리고 이들을 잇는 타입클래스라는
핵심 아이디어를 작은 Lean 라이브러리로 다시 만들고 설명과 연습문제도 거기에 맞췄다. 이렇게 달라진 부분의 책임은 원서의
저자들이 아니라 이 판에 있다.

테스트 통과가 곧 증명은 아니라는 점을 기억하자. 무작위 테스트는 오류가 있음을 보일 수는 있어도 오류가 없음을 보일 수는
없다. 증명에 공을 들이기 전에 많은 실수를 빠르게 찾아 준다는 데 가치가 있다.

## 준비

Lean 외에 따로 설치할 것은 없다. 라이브러리는 이 책의 `ch06_QuickChickInterface` 장에 들어 있고, 필요한 장에서 이를
가져다 쓴다. 이 프로젝트는 Lean과 그 표준 라이브러리만 사용한다.

`ch06_QuickChickInterface` 장은 필요한 기능을 찾아볼 수 있는 참조 설명서다. 나머지 장에서는 예제를 따라가며 기능을
차근차근 익힌다.

## 학습 안내

### 권장 인용 형식

이 책을 인용할 때는 다음 형식으로 원서를 표기한다.

```
@book            {Lampropoulos:SF4,
author       =   {Leonidas Lampropoulos and Benjamin C. Pierce},
editor       =   {Benjamin C. Pierce},
title        =   "QuickChick: Property-Based Testing in Rocq",
series       =   "Software Foundations",
volume       =   "4",
year         =   "2026",
publisher    =   "Electronic textbook",
note         =   {Version 2.1, \URL{http://softwarefoundations.cis.upenn.edu} },
}
```

## 감사의 말

_Software Foundations_ 시리즈 개발은 미국 국립과학재단(NSF)의 Expeditions 연구비 1521523호 _The Science of Deep
Specification_의 지원을 일부 받았다. 이 책의 집필에는 NSF 연구비 1421243호 _Random Testing for Language Design_의 지원도
받았다.
-/

namespace SoftwareFoundation.QC.Preface

end SoftwareFoundation.QC.Preface
