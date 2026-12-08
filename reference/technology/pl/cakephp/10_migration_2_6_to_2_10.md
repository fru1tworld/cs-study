# CakePHP 2.x 마이그레이션 가이드 (2.5 → 2.10)

## 부록(Appendices) 개요

> 원문: https://book.cakephp.org/2/en/appendices.html

- 2.x에서 새로 도입된 기능, 1.3 → 2.0 마이그레이션 경로에 관한 정보를 담은 부록
- 버전별 마이그레이션 가이드 목록
  - 2.10, 2.9, 2.8, 2.7, 2.6, 2.5, 2.4, 2.3, 2.2 Migration Guide
  - 2.1 Migration Guide, New Features in CakePHP 2.1
  - 2.0 Migration Guide, New Features in CakePHP 2.0, PHPUnit Migration Hints
  - Migrating from CakePHP 1.2 to 1.3, New features in CakePHP 1.3
- 일반 정보: Glossary
- 이 문서는 2.5(기준선)부터 2.10까지의 가이드만 다룸

## 2.5 마이그레이션 가이드 (기준선: 2.5에 이미 포함된 내용)

> 원문: https://book.cakephp.org/2/en/appendices/2-5-migration-guide.html

- 2.4에서 API 완전 호환 업그레이드
- 2.5.2 기준 서비스에서 이미 사용 가능한 변경 사항임

### Cache

- `Memcached` 어댑터 추가
  - ext/memcache 대신 ext/memcached 사용
  - 성능 향상, 공유 영구 연결(shared persistent connection) 지원
- `Memcache` 어댑터는 `Memcached`로 대체되어 deprecated
- `Cache::remember()` 추가
- `RedisEngine` 사용 시 `Cache::config()`에 `database` 키 지정 가능 → 기본이 아닌 DB 번호 사용

### Console

#### SchemaShell

- `create`, `update` 서브커맨드에 `yes` 옵션 추가 → 대화형 질문을 건너뛰고 yes로 응답 강제

#### CompletionShell

- [CompletionShell](https://book.cakephp.org/2/en/console-and-shells/completion-shell.html) 추가
- bash, zsh 같은 셸 환경의 자동완성 라이브러리 작성을 돕기 위한 것
- CakePHP에 셸 스크립트 자체는 포함되지 않고, 기반 도구만 제공됨

### Controller

#### AuthComponent

- `loggedIn()` deprecated, 3.0에서 제거 예정
- `ajaxLogin` 사용 시 인증되지 않은 사용자에게 `200` 대신 `403` 상태 코드 반환

#### CookieComponent

- `Security`가 제공하는 새 AES-256 암호화 사용 가능
- `CookieComponent::type()`에 'aes'를 넘겨 활성화

#### RequestHandlerComponent

- `RequestHandlerComponent::renderAs()`가 더 이상 `Controller::$ext`를 설정하지 않음
  - 뷰에 기본이 아닌 확장자를 쓸 때 문제를 일으켰기 때문

#### AclComponent

- ACL 노드 조회 실패를 직접 로그로 남김, `trigger_error()` 호출은 제거됨

#### Scaffold

- 동적 Scaffold deprecated, 3.0에서 제거 예정

### Core

#### App

- `App::pluginPath()` deprecated → `CakePlugin::path()` 사용

#### CakePlugin

- `CakePlugin::loadAll()`이 기본값과 플러그인별 옵션을 직관적으로 기대하는 방식대로 병합함 (세부 사항은 테스트 케이스 참고)

### Event

#### EventManager

- 전역 매니저에 바인딩된 이벤트가 로컬 매니저에 바인딩된 이벤트와 함께 우선순위 순서로 실행됨
- 이전 릴리스와 리스너 실행 순서가 달라질 수 있음
  - 이전: 전역 리스너 전부 실행 후 인스턴스 리스너 실행
  - 현재: 두 리스너 집합을 우선순위 기준으로 하나의 목록으로 합쳐 한 번에 실행
- 같은 우선순위라면 전역 리스너가 인스턴스 리스너보다 먼저 실행됨

### I18n

- `I18n` 클래스에 새 상수 여러 개 추가
- 하드코딩된 정수 대신 읽기 쉬운 값 사용 가능, 예: `I18n::LC_MESSAGES`

### Model

- 데이터소스가 지원하는 경우(MySQL) unsigned 정수 지원
  - schema/fixture 파일에서 `unsigned` 옵션을 true로 설정해 사용
- 쿼리에 포함된 join이 연관(association)에서 생성된 join **뒤에** 추가됨
  - 생성된 연관에 의존하는 테이블을 join하기 쉬워짐

### Network

#### CakeEmail

- 이메일 주소를 기본적으로 `filter_var`로 검증함
  - 규칙이 완화되어 `root@localhost` 같은 내부 주소 허용
- 이메일 설정 배열에서 `template` 키 없이 `layout` 키만 지정 가능

#### CakeRequest

- `CakeRequest::addDetector()`가 `options` 지원
  - 파라미터 기반 디텍터 생성 시 유효한 옵션 배열을 받음
- `CakeRequest::onlyAllow()` deprecated
  - 동일 기능의 `CakeRequest::allowMethod()` 추가
  - 메서드가 하는 일을 더 직관적으로 드러내는 이름임

#### CakeSession

- 비어 있는 것으로 알려진 세션은 시작하지 않음
- 세션 쿠키가 없으면 쓰기 작업이 일어날 때까지 세션을 시작하지 않음

### Routing

#### Router

- `Router::mapResources()`의 `$options` 인자에 `connectOptions` 키 지원
- 자세한 내용은 [Custom Rest Routing](https://book.cakephp.org/2/en/development/rest.html#custom-rest-routing) 참고

### Utility

#### Debugger

- `Debugger::dump()`, `Debugger::log()`에 `$depth` 파라미터 지원 → 깊게 중첩된 객체 구조 출력이 쉬워짐

#### Hash

- `Hash::insert()`, `Hash::remove()`의 경로 셀렉터에서 matcher 표현식 지원

#### File

- `File::replaceText()` 추가 → `str_replace`로 파일 내 텍스트를 쉽게 치환

#### Folder

- `Folder::addPathElement()`의 `$element` 파라미터에 배열 허용

#### Security

- `Security::encrypt()`, `Security::decrypt()` 추가
  - AES-256 대칭 암호화를 다루는 아주 단순한 API
  - `cipher()`, `rijndael()` 대신 이것을 사용해야 함

#### Validation

- `Validation::inList()`, `Validation::multiple()`의 세 번째 파라미터가 `$strict`에서 `$caseInsensitive`로 변경
  - `$strict`는 잘못 동작했고 쉽게 역효과가 났기 때문에 제거됨
  - true로 설정하면 대소문자 구분 없이 비교, 기본값 false는 이전처럼 대소문자 구분 비교
- `Validation::mimeType()`의 `$mimeTypes` 파라미터에 정규식 문자열 허용
  - `$mimeTypes`가 배열이면 값을 소문자로 변환함

### Logging

#### FileLog

- CakeLog가 더 이상 자동 설정되지 않음
- 리스닝하는 스트림이 없으면 로그 파일도 자동 생성되지 않음
- 모든 타입과 레벨을 받으려면 최소 하나의 기본 엔진을 설정해야 함

### Error

#### ExceptionRenderer

- 에러 템플릿에 "code", "message", "url" 변수를 채워 넣음
- "name"은 deprecated이지만 여전히 사용 가능
- 모든 에러 템플릿의 변수가 통일됨

### Testing

- 픽스처 파일을 하위 디렉터리에 둘 수 있음
  - `.` 뒤에 디렉터리 이름을 포함해 사용
  - 예: `app.my_dir/article` → `App/Test/Fixture/my_dir/ArticleFixture` 로드
  - 픽스처 디렉터리 이름은 inflect나 변형 없이 그대로 사용됨
- 픽스처에서 `$canUseMemory`를 false로 설정하면 MySQL의 memory 스토리지 엔진 사용을 비활성화함

### View

#### View

- `$title_for_layout` deprecated
  - 대신 `$this->fetch('title');`, `$this->assign('title', 'your-page-title');` 사용
- `View::get()`에 기본값을 받는 두 번째 인자 추가

#### FormHelper

- `binary` 필드 타입에 대해 file input 생성
- `FormHelper::end()`에 두 번째 파라미터 추가
  - SecurityComponent와 함께 폼 보안용 필드에 추가 속성 전달
- `FormHelper::end()`, `FormHelper::secure()`에 추가 옵션 전달 가능
  - 생성되는 hidden input의 속성으로 변환됨
  - HTML5 `form` 속성을 쓸 때 유용함
- `FormHelper::postLink()`가 생성한 form 태그를 링크와 함께 반환하지 않고 버퍼링할 수 있음 → 중첩 form 태그 방지

#### PaginationHelper

- `PaginatorHelper::sort()`에 `lock` 옵션 추가 → 기본 방향으로만 정렬하는 링크 생성

#### ScaffoldView

- 동적 Scaffold deprecated, 3.0에서 제거 예정

## 2.6 마이그레이션 가이드

> 원문: https://book.cakephp.org/2/en/appendices/2-6-migration-guide.html

- 2.5에서 API 완전 호환 업그레이드
- 아래 항목은 모두 2.6+에서 추가·변경된 것으로 2.5.2에서는 사용 불가

### Basics.php

- `stackTrace()` 추가
  - `Debugger::trace()`의 편의 래퍼 함수
  - `debug()`처럼 바로 echo함, 단 debug 레벨이 켜져 있을 때만
- 새 i18n 함수 추가
  - 메시지 컨텍스트를 포함해 헷갈릴 수 있는 메시지 문자열을 구분할 수 있음
  - 예: 영어 'read'는 문맥에 따라 여러 의미를 가짐
  - `__x`, `__xn`, `__dx`, `__dxn`, `__dxc`, `__dxcn`, `__xc` 함수로 사용

### Cache

#### RedisEngine

- `RedisEngine`의 기본 prefix가 `Inflector::slug(APP_DIR)`로 설정됨

### Console

#### ConsoleOptionParser

- `ConsoleOptionParser::removeSubcommand()` 추가

#### Shell

- `overwrite()` 추가
  - 이미 화면에 출력된 텍스트를 교체함
  - 진행률 표시줄 생성이나 너무 많은 줄 출력 방지에 사용

### Controller

#### AuthComponent

- `userFields` 옵션 추가
- 사용자 식별 및 로그인 후 `Auth.afterIdentify` 이벤트 발생
  - 이벤트 데이터로 로그인한 사용자를 담음

### Behavior

#### AclBehavior

- `Model::parentNode()`가 첫 번째 인자로 타입(Aro, Aco)을 받음: `$model->parentNode($type)`

### Datasource

#### Mysql

- `RLIKE` 와일드카드 연산자 추가 → 정규식 패턴 조회 가능
- MySQL 스키마 마이그레이션에서 컬럼 추가 시 `after` 키 지원
  - 새 컬럼을 어느 컬럼 뒤에 추가할지 지정

### Model

#### Model

- `Model::save()`에 3.0의 `atomic` 옵션이 백포트됨
- `Model::afterFind()`가 항상 일관된 형식을 사용함
  - `$primary`가 false이면 결과는 항상 `$data[0]['ModelName']` 아래에 위치
  - 모델의 `useConsistentAfterFind` 속성을 false로 설정하면 원래 동작으로 복원

### Network

#### CakeRequest

- `CakeRequest::param()`이 `data()`처럼 [Hash 경로 문법](https://book.cakephp.org/2/en/core-utility-libraries/hash.html#hash-path-syntax)으로 값을 읽을 수 있음
- `CakeRequest:setInput()` 추가

#### HttpSocket

- `HttpSocket::head()` 추가
- `protocol` 옵션으로 요청에 사용할 프로토콜을 재정의할 수 있음

### I18n

- Configure 값 `I18n.preferApp`로 번역 우선순위 제어
  - true이면 플러그인 번역보다 앱 번역을 우선함

### Utility

#### CakeTime

- `CakeTime::timeAgoInWords()`가 `strftime()` 호환 절대 날짜 형식을 지원 → 형식화된 시간의 현지화가 쉬워짐

#### Hash

- `Hash::get()`이 path 인자가 유효하지 않으면 예외 발생
- `Hash::nest()`가 중첩 결과에 데이터가 없으면 예외 발생

#### Validation

- `Validation::between` deprecated → `Validation::lengthBetween` 사용
- `Validation::ssn` deprecated → 독립 구현/플러그인으로 제공 가능

### View

#### JsonView

- `_jsonOptions` 뷰 변수 지원 → JSON 생성 시 사용할 비트마스크 옵션 설정

#### XmlView

- `_xmlOptions` 뷰 변수 지원 → XML 생성 시 사용할 옵션 설정

### Helper

#### HtmlHelper

- `HtmlHelper::css()`에 `once` 옵션 추가
  - `HtmlHelper::script()`의 `once` 옵션과 동일하게 동작
  - 하위 호환을 위해 기본값은 `false`
- `HtmlHelper::link()`의 `$confirmMessage` 인자 deprecated
  - 대신 `$options`의 `confirm` 키로 메시지 지정

#### FormHelper

- `FormHelper::postLink()`의 `$confirmMessage` 인자 deprecated
  - 대신 `$options`의 `confirm` 키로 메시지 지정
- 대응하는 DB 필드가 varchar이면 HTML 스펙대로 textarea에도 `maxlength` 속성 적용

#### PaginatorHelper

- `PaginatorHelper::meta()` 추가 → 페이지네이션 결과에 대한 메타 링크(rel prev/next) 출력

## 2.7 마이그레이션 가이드

> 원문: https://book.cakephp.org/2/en/appendices/2-7-migration-guide.html

- 2.6에서 API 완전 호환 업그레이드
- 아래 항목은 2.7+에서 추가·변경됨

### 요구 사항

- CakePHP 2.7의 PHP 최소 요구 버전이 PHP 5.3.0으로 상향됨

### Console

- 플러그인과 이름이 같은 플러그인 셸은 플러그인 prefix 없이 호출 가능
  - 예: `Console/cake MyPlugin.my_plugin` → `Console/cake my_plugin`
- `Shell::param()`이 3.0에서 2.7로 백포트됨
  - notice 에러 없이 CLI 옵션을 읽는 방법 제공

### Core

#### Configure

- `Configure::consume()` 추가 → Configure에서 읽기와 삭제를 한 번에 수행

### Datasource

- 컬럼이 nullable이 아닐 때 행 생성·수정 시 SQL 데이터소스가 `''`와 `null`을 `''`로 캐스팅함

#### CakeSession

- `CakeSession::consume()` 추가 → 세션에서 읽기와 삭제를 한 번에 수행
- `CakeSession::clear()`에 `$renew` 인자 추가
  - 새 id 강제 및 세션 갱신 없이 세션을 비울 수 있음
  - 기본값 `true`

### Model

#### TreeBehavior

- 새 설정 `level` 추가 → 트리 노드의 깊이를 저장할 필드 이름 지정
- `TreeBehavior::getLevel()` 추가 → 노드의 깊이 조회
- `TreeBehavior::generateTreeList()`의 포매팅 로직이 별도 메서드 `TreeBehavior::formatTreeList()`로 분리됨

### Network

#### CakeEmail

- 설정 세트를 지정하지 않고 인스턴스를 만들면 'default' 설정 세트를 사용함
  - 예: `$email = new CakeEmail();`는 'default' 설정 세트를 사용

### Utility

#### CakeText

- `String` 클래스가 `CakeText`로 이름 변경됨
- HHVM 호환성, 그리고 PHP7+에서 생길 수 있는 충돌을 해결하기 위함
- 호환성을 위해 `String` 클래스도 함께 제공됨

#### Validation

- `Validation::notEmpty()`가 `Validation::notBlank()`로 이름 변경
  - PHP의 `notEmpty()` 함수와의 혼동, 그리고 이 검증 규칙이 `0`을 유효한 입력으로 받는다는 점에서 오는 혼동을 피하기 위함

### Controller

#### SessionComponent

- `SessionComponent::consume()` 추가 → 세션에서 읽기와 삭제를 한 번에 수행
- `SessionComponent::setFlash()` deprecated → `FlashComponent` 사용

#### RequestHandlerComponent

- `text/plain` Accept 헤더가 더 이상 `csv` 응답 타입으로 자동 매핑되지 않음 (3.0에서 백포트)

### View

#### SessionHelper

- `SessionHelper::consume()` 추가 → 세션에서 읽기와 삭제를 한 번에 수행
- `SessionHelper::flash()` deprecated → `FlashHelper` 사용

### TestSuite

#### ControllerTestCase

- `ControllerTestCase::testAction()`이 URL로 배열을 지원함

## 2.8 마이그레이션 가이드

> 원문: https://book.cakephp.org/2/en/appendices/2-8-migration-guide.html

- 2.7에서 API 완전 호환 업그레이드
- 아래 항목은 2.8+에서 추가·변경됨

### PHP7 호환성

- CakePHP 2.8은 PHP7과 호환되며 PHP7에서 테스트됨

### Deprecations

- `FormHelper::create()`의 `action` 옵션 deprecated (3.x에서 백포트)
  - 이에 따라 DOM ID 생성 시 배열 URL의 `action` 키가 일관되게 반영됨
  - deprecated된 키를 사용했다면 변경 전후로 생성된 form ID를 비교해 봐야 함

### Error Handling

- fatal error 처리 시 에러가 제대로 로그되도록 메모리 한도를 4MB 조정함
- `Config/core.php`에서 `Error.extraFatalErrorMemory`를 `0`으로 설정해 비활성화 가능

### Cache

- `Cache::add()` 추가
  - 키가 존재하지 않을 때만 캐시에 데이터 추가
  - Memcached, Memcache, APC, Redis에서는 원자적으로 동작
  - 다른 캐시 백엔드는 비원자적으로 동작

### CakeTime

- `CakeTime::listTimezones()`의 마지막 인자로 배열을 받도록 변경
  - `$options` 인자의 유효한 값: `group`, `abbr`, `before`, `after`

### Shell Helpers 추가

- 콘솔 애플리케이션에서 재사용 가능한 출력 로직 블록을 캡슐화하는 헬퍼 클래스 작성 가능
- 자세한 내용은 [Shell Helpers](https://book.cakephp.org/2/en/console-and-shells/helpers.html) 참고

### I18nShell

- 새 옵션 `no-locations` 추가 → 활성화 시 POT 파일에 위치 참조를 생성하지 않음

### Hash

- `Hash::sort()`가 `ignoreCase` 옵션으로 대소문자 무시 정렬 지원

### Model

- 매직 파인더가 커스텀 finder 타입 지원
  - 예: 모델이 `find('published')` finder를 구현하면 매직 메서드 인터페이스로 `findPublishedBy`, `findPublishedByAuthorId` 사용 가능
- find 조건에서 `IN`, `NOT IN` 연산자 사용 가능 → 3.x와의 전방 호환성 향상

### Validation

- `Validation::uploadedFile()`이 3.x에서 백포트됨

### CakeSession

- `Session.cacheLimiter` 설정 옵션 추가
  - 세션 쿠키에 사용할 cache control 헤더 정의
  - 기본값 `must-revalidate`

### View

#### FormHelper

- `FormHelper::create()`에 `'url' => false` 지원
  - HTML `action` 속성이 없는 form 태그 생성
  - 3.x에서 백포트

## 2.9 마이그레이션 가이드

> 원문: https://book.cakephp.org/2/en/appendices/2-9-migration-guide.html

- 2.8에서 API 완전 호환 업그레이드
- 아래 항목은 2.9+에서 추가·변경됨

### PHP7 호환성

- CakePHP 2.9는 PHP7과 호환되며 PHP7에서 테스트됨

### Deprecations

- `Object` 클래스 deprecated, `CakeObject`로 이름 변경
  - 이후 PHP7 마이너 버전 중 하나에서 `object`가 예약어가 되기 때문
  - 참고: [RFC](https://wiki.php.net/rfc/reserve_even_more_types_in_php_7)

### 새 기능

- `DboSource::flushQueryCache()` 추가 → 쿼리 결과 캐싱이 활성화된 경우 더 세밀한 제어 가능
- `ErrorHandler`가 생성하는 로그 메시지를 서브클래스에서 더 쉽게 커스터마이즈할 수 있음
- 'jsonapi', 'psd' mime 타입 추가
- Time, Datetime input이 'text' input 타입으로 렌더링될 때 `maxlength` 속성을 더 이상 설정하지 않음
- stateless 인증 어댑터 사용 시에도 `AuthComponent::user()`가 사용자 데이터를 제공함

## 2.10 마이그레이션 가이드

> 원문: https://book.cakephp.org/2/en/appendices/2-10-migration-guide.html

- 2.9에서 API 완전 호환 업그레이드
- 아래 항목은 2.10+에서 추가·변경됨

### Console

- 정의되지 않은 CLI 옵션을 사용하면 에러 발생 (3.x에서 백포트)

### Core

- `CONFIG` 상수 추가
  - 기본값 `app/Config`
  - 3.x와의 전방 호환성을 높이기 위함

### Model

- `smallinteger`, `tinyinteger` 내부 데이터 타입 추가
  - 기존 `SMALLINT`, `TINYINT` 컬럼이 이 새 내부 타입으로 반영됨
  - MySQL에서 `TINYINT(1)` 컬럼은 계속 boolean 컬럼으로 취급됨
- `Model::find()`가 `having`, `lock` 옵션 지원
  - find 작업에 `HAVING` 절과 `FOR UPDATE` 잠금 절 추가
- `TranslateBehavior`가 LEFT JOIN으로 번역 로딩 지원 → `joinType` 옵션 사용

### Components

- `SecurityComponent`가 debug 모드에서 폼 변조나 CSRF 보호 실패 시 더 자세한 에러 메시지 출력 (3.x에서 백포트)
- `SecurityComponent`가 요청 데이터가 없는 POST 요청을 blackhole 처리함
  - DB 기본값만으로 레코드를 생성하는 액션을 보호하기 위함
- `FlashComponent`가 같은 타입의 메시지를 쌓음(stack) (3.x에서 백포트)
  - 비활성화하려면 FlashComponent 설정에 `'clear' => true` 추가
- `PaginatorComponent`가 `queryScope` 옵션으로 여러 페이지네이터 지원
  - 이 옵션을 쓰면 루트 쿼리 스트링 대신 스코프가 지정된 쿼리 파라미터에서 읽음

### Helpers

- `HtmlHelper::image()`에 `base64` 옵션 지원 → 로컬 이미지 파일을 읽어 base64 data URI 생성
- `HtmlHelper::addCrumb()`에 `prepend` 옵션 추가 → breadcrumb을 목록 끝이 아닌 앞에 추가
- `FormHelper`가 `smallinteger`, `tinyinteger` 타입에 'numeric' input 생성

### Routing

- `Router::reverseToArray()` 추가

## PHP 7 대응 관련 항목

- 위 가이드 중 PHP 버전 요구 사항, PHP 7 호환성, 예약어 충돌과 관련된 항목만 모은 것
- 출처 가이드를 괄호로 표기

### PHP 버전 요구 사항

- (2.7) 최소 PHP 요구 버전이 PHP 5.3.0으로 상향됨
- (2.8) CakePHP 2.8은 PHP7과 호환되며 PHP7에서 테스트됨
- (2.9) CakePHP 2.9는 PHP7과 호환되며 PHP7에서 테스트됨

### 클래스 이름 변경 (예약어·충돌 회피)

- (2.7) `String` → `CakeText`
  - HHVM 호환성 및 PHP7+에서 생길 수 있는 충돌 해결 목적
  - 호환성을 위해 `String` 클래스도 계속 제공됨
- (2.9) `Object` → `CakeObject`
  - 이후 PHP7 마이너 버전에서 `object`가 예약어가 되기 때문
  - `Object`는 deprecated

### 2.5.2 기준 확인 사항

- PHP 7 호환·테스트가 명시된 버전은 2.8 이상임
- `CakeText`(2.7+), `CakeObject`(2.9+)는 2.5.2에 존재하지 않음
  - 2.5.2에서는 기존 이름 `String`, `Object`를 사용함 → 2.7+/2.9+로 올릴 때 이 이름 변경 항목 확인 필요
