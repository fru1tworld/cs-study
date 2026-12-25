import Std

/-!
# 맺음말

## 앞으로의 과제

원서의 저자들은 앞으로 해 보고 싶은 일로 다음을 꼽는다.

  - 귀납적 관계를 만족하는 데이터의 생성기와 축소기 자동 유도
  - Vellum2 테스트
  - DeepSpec 웹 서버
  - _Software Foundations_에서 테스트만 다루는 판은 어떨까?

첫 번째 과제는 이 책의 Lean 라이브러리에도 남아 있다. `deriveQC` 명령은 단순한 귀납 타입만 처리한다. 귀납적 관계를
만족해야 하는 데이터의 생성기는 여전히 직접 작성해야 한다.

## 추천 자료

이 짧은 과정에서는 속성 기반 무작위 테스트의 기초를 다뤘다. 더 살펴보고 싶은 독자를 위해 다음 자료를 소개한다.

  - Koen Claessen과 John Hughes가 ICFP 2000에서 발표한 최초의 QuickCheck 논문.

  - 생성기의 정확성을 증명하는 방법에 초점을 맞춘 최초의 QuickChick 논문.

  - 정보 흐름을 제어하는 추상 기계의 비간섭성을 QuickCheck로 검사한 사례 연구.

  - 이 연구의 코드는 GitHub의 QuickChick 조직에서 볼 수 있으며 Haskell 판(“Testing Noninterference”)도 있다.

  - 폭넓은 종류의 귀납적 관계에 대해 QuickChick 생성기를 유도하는 방법을 다룬 논문.

  - Leo의 박사 학위 논문.

다른 Lean 프로젝트에서 성질을 테스트하고 싶다면 Lean 커뮤니티가 관리하는 속성 테스트 라이브러리 Plausible이 있다. 이
책에서는 쓰지 않는다. https://github.com/leanprover-community/plausible
-/

namespace SoftwareFoundation.QC.Postscript

end SoftwareFoundation.QC.Postscript
