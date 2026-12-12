# Software Foundations in Lean 4

Software Foundations 1~7권을 Lean 4로 공부하는 저장소다. 각 권의 진입 파일에는 공식 목차 순서대로 장을 나열했다. 서문, 후기, 참고문헌, 부록도 해당 권의 목차에 포함된 경우 함께 실었다.

| 권 | 책 | 판 | 목차 항목 | 진입 파일 |
| --- | --- | --- | ---: | --- |
| 1 | Logical Foundations | 7.1 | 21 | [01_LF.lean](SoftwareFoundation/01_LF.lean) |
| 2 | Programming Language Foundations | 7.1 | 22 | [02_PLF.lean](SoftwareFoundation/02_PLF.lean) |
| 3 | Verified Functional Algorithms | 2.1 | 17 | [03_VFA.lean](SoftwareFoundation/03_VFA.lean) |
| 4 | QuickChick | 2.1 | 9 | [04_QC.lean](SoftwareFoundation/04_QC.lean) |
| 5 | Verifiable C | 2.1 | 22 | [05_VC.lean](SoftwareFoundation/05_VC.lean) |
| 6 | Separation Logic Foundations | 3.1 | 21 | [06_SLF.lean](SoftwareFoundation/06_SLF.lean) |
| 7 | Security Foundations | 1.2 | 6 | [07_SECF.lean](SoftwareFoundation/07_SECF.lean) |

## 읽는 법

[1권 Basics](SoftwareFoundation/01_LF/ch01_Basics.lean)에서 시작한다. 각 장에서 영문 설명과 연습문제 지시문 바로 아래에 한국어 번역이 이어진다. 대조용 Rocq 코드는 원문 주석에서 읽을 수 있다. Lean으로 옮긴 정의와 정리는 에디터의 Lean Infoview에서 확인할 수 있다. 미풀이 문제는 해당 선언의 `sorry`를 채운다.

원문의 `Check`는 Lean의 `#check`로, 값을 계산하는 `Compute`는 `#eval`로 따라갈 수 있다. 예를 들어 원문의 `next_working_day`에 대응하는 정의는 [Basics](SoftwareFoundation/01_LF/ch01_Basics.lean)의 `LF.Basics.nextWorkingDay`다. 정의 아래의 `#eval nextWorkingDay friday`에 커서를 놓으면 다음 근무일을 볼 수 있다. 증명에서는 `Proof.`부터 `Qed.`까지의 Rocq 전술을 인접한 Lean 선언의 `by` 아래 전술과 대조한다.

- [부분평가](SoftwareFoundation/02_PLF/ch16_PE.lean)의 `pe_com_correct`는 원래 프로그램과 부분평가 결과의 실행을 연결한다. [레코드 부분형](SoftwareFoundation/02_PLF/ch14_RecordSub.lean)의 `preservation`은 실행 한 단계가 타입을 보존한다는 정리다.
- [레드블랙 트리](SoftwareFoundation/03_VFA/ch11_Redblack.lean)의 `balance_BST`는 회전 전후의 키 순서를 다룬다. [QuickChickTool](SoftwareFoundation/04_QC/ch05_QuickChickTool.lean)에서는 `runSection`으로 검사 대상을 고를 수 있고, `compileCorrect_sound`에서 스택 컴파일러의 정확성 증명을 읽을 수 있다. 이 디렉터리에서 빌드한 뒤 아래 명령으로 교재의 스택 머신 변이 실험을 실행한다.

  ```sh
  lake env lean --run SoftwareFoundation/04_QC/QuickChickCLI.lean -s stack
  ```

- [배열 합계의 Lean 모델](SoftwareFoundation/05_VC/SumarraySemantics.lean)에서 반복문이 배열 원소를 읽고 32비트 정수로 더하는 과정을 따라갈 수 있다. CompCert·VST의 전체 C 프로그램 및 기계어 안전성 증명은 Rocq 원문에 있다.
- [최약 전제조건 생성기 건전성](SoftwareFoundation/06_SLF/ch10_WPsound.lean)의 `wpgen_sound`는 생성한 전제조건이 프로그램의 의미론적 전제조건을 함의한다는 명제다.
- 7권에서는 비간섭성과 정보 흐름 검사기를 다룬다. SpecCT에서 추측 실행 취약성 재현에 해당하는 구간은 파일에 생략 위치를 표시했다.

Rocq 라이브러리의 내부 구현이나 전용 플러그인·외부 도구에 의존하는 일부 명령은 원문 주석에 남아 있다.

## 환경

macOS에서는 `brew install elan-init`으로 Lean 버전 관리자를 설치한다. VS Code의 `lean4` 확장으로 이 디렉터리를 열면 [lean-toolchain](lean-toolchain)에 지정한 버전을 사용한다.

```sh
lake build
lake build SoftwareFoundation.01_LF
lake env lean SoftwareFoundation/01_LF/ch01_Basics.lean
```

공식 교재와 권별 배포본은 https://softwarefoundations.cis.upenn.edu/ 에서 제공한다. 원문 이용 조건은 [배포본 라이선스](SoftwareFoundation/LICENSE)에 있다. Penn의 Lean 학생판에서 가져온 코드에는 [학생판 라이선스](SoftwareFoundation/02_PLF/Support/LICENSE)와 [저작자 고지](SoftwareFoundation/02_PLF/Support/NOTICE)가 적용된다.
