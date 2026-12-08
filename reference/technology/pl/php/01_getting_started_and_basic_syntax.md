# PHP 시작하기와 기본 문법

- 기준 버전: PHP 5.6 / 7.0
- 현재 매뉴얼은 8.x 기준이므로 5.6/7.0에 없는 기능은 "7.1+", "8.x" 처럼 표시만 함

## Getting Started

> 원문: https://www.php.net/manual/en/getting-started.php

- Getting Started 챕터 구성
  - Introduction: PHP란 무엇이고 무엇을 할 수 있는가
  - A simple tutorial
    - Your first PHP-enabled page
    - Something Useful
    - Dealing with Forms
    - What's next?
- 예전 매뉴얼의 `intro-whatis.php`, `intro-whatcando.php` 두 페이지는 현재 `introduction.php` 한 페이지로 합쳐져 있음

## PHP란 무엇이고 무엇을 할 수 있는가

> 원문: https://www.php.net/manual/en/introduction.php

### PHP란 무엇인가

- PHP: "PHP: Hypertext Preprocessor"의 재귀 약어
- 널리 쓰이는 오픈 소스 범용 스크립트 언어
- 웹 개발에 특히 적합하고 HTML 안에 삽입(embed)할 수 있음
- 예시

```php
<!DOCTYPE html>
<html>
    <head>
        <title>Example</title>
    </head>
    <body>

        <?php
            echo "Hi, I'm a PHP script!";
        ?>

    </body>
</html>
```

- C나 Perl처럼 HTML을 출력하는 명령을 잔뜩 쓰는 대신, PHP 페이지는 HTML 안에 무언가를 하는 코드가 들어 있는 형태임
  - 이 예시에서는 `Hi, I'm a PHP script!`를 출력함
- PHP 코드는 특별한 시작/종료 처리 명령(processing instruction)인 `<?php`와 `?>`로 감쌈
  - 이 태그로 PHP 모드에 들어갔다 나왔다 할 수 있음
- 클라이언트 측 JavaScript와 다른 점
  - 코드가 서버에서 실행되고, 그 결과로 생성된 HTML이 클라이언트로 전송됨
  - 클라이언트는 스크립트 실행 결과만 받으며 원래 코드가 무엇이었는지 알 수 없음
  - 웹 서버가 모든 HTML 파일을 PHP로 처리하도록 설정할 수도 있음 → 이 경우 사용자는 PHP가 쓰이는지조차 알 수 없음
- 초보자에게는 매우 단순하고, 전문 프로그래머에게는 고급 기능을 많이 제공함
- 개발 초점은 서버 측 스크립팅이지만 그 외에도 많은 일을 할 수 있음

### PHP로 무엇을 할 수 있는가

- 무엇이든 가능함
- 주로 서버 측 스크립팅에 초점 → 다른 CGI 프로그램이 할 수 있는 일은 모두 가능
  - 폼 데이터 수집, 동적 페이지 콘텐츠 생성, 쿠키 송수신 등
- PHP 스크립트가 쓰이는 두 가지 주요 영역
  - 서버 측 스크립팅
    - 가장 널리 쓰이는 주요 영역
    - 필요한 것 세 가지: PHP 파서(CGI 또는 서버 모듈), 웹 서버, 웹 브라우저
    - 세 가지 모두 로컬 머신에서 실행해 PHP 프로그래밍을 실험해 볼 수 있음
  - 커맨드 라인 스크립팅
    - 서버나 브라우저 없이 PHP 파서만으로 스크립트를 실행
    - cron(Unix, macOS)이나 작업 스케줄러(Windows)로 정기 실행하는 스크립트에 적합
    - 간단한 텍스트 처리 작업에도 쓸 수 있음
- 지원 운영체제
  - Linux, 여러 Unix 계열(HP-UX, Solaris, OpenBSD 포함), Microsoft Windows, macOS, RISC OS 등
- 지원 웹 서버
  - Apache, IIS 등 대부분의 웹 서버
  - FastCGI PHP 바이너리를 쓸 수 있는 lighttpd, nginx 같은 웹 서버도 포함
  - PHP는 모듈로도, CGI 프로세서로도 동작함
- 운영체제와 웹 서버를 자유롭게 고를 수 있음
- 절차적 프로그래밍, 객체 지향 프로그래밍(OOP), 또는 둘을 섞어서 쓸 수 있음
- HTML 출력에 한정되지 않음
  - 이미지, PDF 같은 파일 출력, 데이터 암호화, 이메일 전송 가능
  - JSON, XML 같은 텍스트도 쉽게 출력
  - 이런 파일을 출력하는 대신 파일시스템에 저장해 동적 콘텐츠의 서버 측 캐시로 활용 가능
- 데이터베이스 지원이 가장 강력하고 중요한 특징 중 하나
  - 데이터베이스별 확장(예: MySQL)
  - PDO 같은 추상화 계층
  - ODBC 확장으로 Open Database Connection 표준을 지원하는 모든 DB에 연결
  - CouchDB 같은 DB는 cURL이나 소켓으로 사용
- 다른 서비스와 통신하는 프로토콜 지원
  - LDAP, IMAP, SNMP, NNTP, POP3, HTTP, COM(Windows) 등
  - 원시 네트워크 소켓을 열어 다른 어떤 프로토콜과도 통신 가능
- 텍스트 처리 기능
  - Perl 호환 정규 표현식(PCRE)
  - XML 문서를 파싱하고 접근하는 여러 확장과 도구
  - 모든 XML 확장을 libxml2 기반으로 표준화하고, SimpleXML, XMLReader, XMLWriter로 기능 확장
- 그 밖에 알파벳순/카테고리별로 분류된 다양한 확장이 있음
- 매뉴얼에 문서화되지 않을 수도 있는 PECL 확장도 있음(예: XDebug)

## 간단한 튜토리얼

> 원문: https://www.php.net/manual/en/tutorial.php

- PHP의 기초를 짧고 간단한 튜토리얼로 보여주는 장
- 동적 웹 페이지 생성만 다룸
  - PHP는 웹 페이지 생성 외에도 많은 일을 할 수 있음 → "PHP로 무엇을 할 수 있는가" 참고
- PHP가 활성화된 웹 페이지는 일반 HTML 페이지와 똑같이 취급됨
  - 일반 HTML 페이지를 만들고 편집하는 방식 그대로 만들고 편집할 수 있음
- 예전 매뉴얼에 있던 "What do I need?"(`tutorial.requirements.php`) 페이지는 현재 매뉴얼에서 제거됨

## 첫 번째 PHP 페이지

> 원문: https://www.php.net/manual/en/tutorial.firstpage.php

### hello.php 만들기

- PHP가 이미 설치되어 있다고 가정함
  - 설치 방법은 다운로드 페이지 참고
- `hello.php` 파일을 만들고 다음 내용 작성

```php
<?php
echo "Hello World!";
?>
```

- 터미널에서 이 파일이 있는 디렉터리로 이동한 뒤 개발 서버 실행

```bash
php -S localhost:8000
```

- 참고: 내장 웹 서버(`php -S`)는 PHP 5.4.0에서 추가됨 → 5.6, 7.0 모두 사용 가능
- 브라우저에서 웹 서버 URL 끝에 `/hello.php`를 붙여 접속
  - 위 명령 기준 URL은 `http://localhost:8000/hello.php`
- 설정이 올바르면 PHP가 파일을 파싱하고, 브라우저에 "Hello World!"가 출력됨

### HTML 안에 PHP 삽입

- PHP는 일반 HTML 웹 페이지 안에 삽입할 수 있음
- HTML 문서 안에 PHP 문장을 작성하는 예시

```php
<!DOCTYPE html>
<html>
    <head>
        <title>PHP Test</title>
    </head>
    <body>
        <?php echo '<p>Hello World</p>'; ?>
    </body>
</html>
```

- 출력 결과

```html
<!DOCTYPE html>
<html>
    <head>
        <title>PHP Test</title>
    </head>
    <body>
        <p>Hello World</p>
    </body>
</html>
```

- 매우 단순한 프로그램이라 사실 이런 페이지를 만드는 데 PHP가 필요하지는 않음
  - PHP의 `echo` 문으로 `Hello World`를 출력할 뿐임
- 파일이 실행 가능하거나 특별할 필요는 없음
  - ".php" 확장자를 썼고, 서버가 이 확장자를 PHP로 넘기도록 설정되어 있으므로 서버가 이 파일을 PHP로 해석해야 함을 알게 됨
  - 특별한 태그 몇 가지를 쓸 수 있는 일반 HTML 파일이라고 생각하면 됨
- 이 예시의 요점은 PHP 태그 형식을 보여주는 것임
  - `<?php`로 PHP 태그 시작을 표시
  - PHP 문장을 넣고 닫는 태그 `?>`로 PHP 모드를 빠져나옴
  - HTML 파일 안 어디서든 이렇게 PHP 모드에 들어갔다 나올 수 있음
  - 자세한 내용은 기본 문법 섹션 참고

### 참고 사항

- 줄바꿈(Line Feed)에 대한 참고
  - HTML에서 줄바꿈은 큰 의미가 없지만, HTML을 깔끔하게 보이도록 줄바꿈을 넣는 것은 여전히 좋은 습관임
  - 닫는 `?>` 바로 뒤의 줄바꿈 하나는 PHP가 제거함
  - PHP 블록이 많거나, 아무것도 출력하지 않아야 하는 PHP 파일을 include할 때 매우 유용함
  - 동시에 혼란스러울 수도 있음
  - 공백과 줄바꿈을 강제로 출력하려면 `?>` 뒤에 공백을 하나 넣거나, PHP 블록 안의 마지막 echo/print에서 명시적으로 줄바꿈을 출력하면 됨
- 텍스트 에디터에 대한 참고
  - PHP 파일을 만들고 편집·관리하는 텍스트 에디터와 IDE는 많음
  - 일부 목록은 PHP Editors List에서 관리됨
  - 문법 강조(syntax highlighting)가 있는 에디터가 도움이 됨
- 워드 프로세서에 대한 참고
  - StarOffice Writer, Microsoft Word, AbiWord 같은 워드 프로세서는 PHP 파일 편집에 적합하지 않음
  - 쓰려면 반드시 일반 텍스트(plain text)로 저장해야 함 → 그렇지 않으면 PHP가 스크립트를 읽고 실행할 수 없음

### phpinfo()

- 동작하는 PHP 스크립트를 만들었으니 가장 유명한 PHP 스크립트를 만들어 볼 차례
- `phpinfo()` 함수를 호출하면 시스템과 설정에 대한 유용한 정보가 많이 나옴
  - 사용 가능한 미리 정의된 변수
  - 로드된 PHP 모듈
  - 설정값
- 시간을 들여 이 정보를 살펴볼 것

```php
<?php
phpinfo();
?>
```

## 쓸모 있는 무언가

> 원문: https://www.php.net/manual/en/tutorial.useful.php

### 변수 출력

- 방문자가 어떤 브라우저를 쓰는지 확인하는 예제
- 브라우저가 HTTP 요청의 일부로 보내는 user agent 문자열을 확인함
- 이 정보는 변수에 저장되어 있음
  - PHP에서 변수는 항상 달러 기호(`$`)로 시작함
  - 여기서 관심 있는 변수는 `$_SERVER['HTTP_USER_AGENT']`
- 참고: `$_SERVER`
  - 웹 서버 정보를 모두 담고 있는 특별한 예약 변수
  - 슈퍼글로벌(superglobal)이라고 부름

```php
<?php
echo $_SERVER['HTTP_USER_AGENT'];
?>
```

- 출력 예시

```text
Mozilla/5.0 (Linux) Firefox/112.0
```

- PHP에는 여러 타입의 변수가 있음
  - 위 예시는 배열(Array) 변수의 원소를 출력한 것
  - 배열은 매우 유용함
- `$_SERVER`는 PHP가 자동으로 제공하는 변수 중 하나일 뿐임
  - 전체 목록은 매뉴얼의 Reserved Variables 섹션이나 `phpinfo()` 출력에서 확인 가능

### 제어 구조와 함수

- PHP 태그 하나 안에 여러 문장을 넣어 echo 하나보다 많은 일을 하는 코드 블록을 만들 수 있음
- Firefox인지 확인하는 예제

```php
<?php
if (str_contains($_SERVER['HTTP_USER_AGENT'], 'Firefox')) {
    echo 'You are using Firefox.';
}
?>
```

- 출력 예시

```text
You are using Firefox.
```

- 주의(5.6/7.0): `str_contains()`는 PHP 8.0에서 추가된 함수임
  - 5.6/7.0에서는 `strpos($haystack, $needle) !== false` 형태로 대체해야 함
  - 예전 매뉴얼의 같은 예제는 `strpos()`를 사용했음
- 새로 등장한 개념
  - `if` 문
    - C 언어의 기본 문법에 익숙하다면 자연스럽게 보일 것
    - 그렇지 않다면 입문서의 앞부분이나 매뉴얼의 Language Reference를 읽을 것
  - `str_contains()` 함수 호출
    - 주어진 문자열이 다른 문자열을 포함하는지 판단하는 내장 함수
    - `$_SERVER['HTTP_USER_AGENT']`(haystack, 건초 더미) 안에서 `'Firefox'`(needle, 바늘)를 찾음
    - 찾으면 `true`, 못 찾으면 `false` 반환
    - `true`를 반환하면 `if` 식이 참이 되어 중괄호 `{}` 안의 코드가 실행됨
- `if`, `else`, `strtoupper()`, `strlen()` 같은 함수로 비슷한 예제를 직접 만들어 볼 것
- 함수 사용법이 불확실하면 "함수 정의 읽는 법" 페이지와 PHP 함수 섹션을 읽을 것

### HTML 모드와 PHP 모드 섞기

- PHP 블록 중간에서도 PHP 모드에 들어갔다 나올 수 있음

```php
<?php
if (str_contains($_SERVER['HTTP_USER_AGENT'], 'Firefox')) {
?>
<h3>str_contains() returned true</h3>
<p>You are using Firefox</p>
<?php
} else {
?>
<h3>str_contains() returned false</h3>
<p>You are not using Firefox</p>
<?php
}
?>
```

- 출력 예시

```html
<h3>str_contains() returned true</h3>
<p>You are using Firefox</p>
```

- PHP `echo` 문으로 출력하는 대신 PHP 모드를 빠져나와 HTML을 그대로 보냄
- 중요한 점: 스크립트의 논리 흐름은 그대로 유지됨
  - `str_contains()` 결과에 따라 두 HTML 블록 중 하나만 사용자에게 전송됨
  - 즉 문자열 `Firefox`를 찾았는지 여부에 달려 있음

## 폼 다루기

> 원문: https://www.php.net/manual/en/tutorial.forms.php

- PHP의 가장 강력한 기능 중 하나는 HTML 폼 처리 방식임
- 핵심 개념: 모든 폼 요소는 PHP 스크립트에서 자동으로 사용할 수 있음
  - 자세한 내용과 예제는 "외부 소스에서 오는 변수" 섹션 참고
- 간단한 HTML 폼 예제

```html
<form action="action.php" method="post">
    <label for="name">Your name:</label>
    <input name="name" id="name" type="text">

    <label for="age">Your age:</label>
    <input name="age" id="age" type="number">

    <button type="submit">Submit</button>
</form>
```

- 특별한 태그가 없는 평범한 HTML 폼임
- 사용자가 폼을 채우고 제출 버튼을 누르면 `action.php` 페이지가 호출됨
- `action.php`에는 다음과 같이 작성

```php
Hi <?php echo htmlspecialchars($_POST['name']); ?>.
You are <?php echo (int) $_POST['age']; ?> years old.
```

- 출력 예시

```text
Hi Joe. You are 22 years old.
```

- `htmlspecialchars()`
  - HTML에서 특별한 의미를 갖는 문자를 올바르게 인코딩함
  - 다른 사람이 페이지에 HTML 태그나 JavaScript를 주입하지 못하게 함
- `(int)`
  - age 필드는 숫자임을 알고 있으므로 int로 변환함
  - 변환 과정에서 불필요한 문자가 자동으로 제거됨
  - filter 확장을 쓰면 PHP가 이 작업을 자동으로 해줄 수도 있음
- `$_POST['name']`, `$_POST['age']`는 PHP가 자동으로 설정해 줌
  - 앞에서는 `$_SERVER` 슈퍼글로벌을 썼고, 여기서는 모든 POST 데이터를 담는 `$_POST` 슈퍼글로벌을 사용
  - 폼의 method가 POST이기 때문임
  - method를 GET으로 했다면 폼 정보는 `$_GET` 슈퍼글로벌에 들어감
- 요청 데이터의 출처를 신경 쓰지 않는다면 `$_REQUEST` 슈퍼글로벌을 써도 됨
  - GET, POST, COOKIE 데이터를 합친 정보가 들어 있음

## 다음 단계

> 원문: https://www.php.net/manual/en/tutorial.whatsnext.php

- 지금까지의 지식으로 매뉴얼 대부분을 이해할 수 있을 것
- 특히 다음 기능을 살펴볼 만함
  - 파일시스템 함수로 파일 읽고 쓰기
  - 파일 업로드 처리
  - Curl로 원격 페이지와 파일 가져오기
  - PDO로 데이터베이스에 데이터 저장·분석(SQLite는 DB 서버 없이 사용 가능)
  - 세션으로 요청 간 데이터 유지
- Packagist 저장소에 다양한 라이브러리와 프레임워크가 있으며 모두 Composer 패키지 매니저로 설치 가능
- 커뮤니티 도움과 조언은 Help 페이지, 팟캐스트·발표·영상은 커뮤니티 PeerTube 참고
- "awesome list"(엄선된 링크 디렉터리), "developer roadmap"(관련 주제 목록) 같은 커뮤니티 자료도 도움이 됨
- 어디서부터 시작할지 막막하면 프로젝트나 문제를 작은 단위로 쪼갤 것
  - 이미 할 줄 아는 것과 배워야 할 것을 쉽게 구분할 수 있음
  - 블로그 만들기를 쪼갠 예
    - 페이지 목록과 조회
      - DB에서 레코드(페이지) 읽기
    - 페이지 작성
      - 폼 제출 처리
      - DB에 레코드(페이지) 쓰기
    - 관리자 로그인
      - DB에서 레코드(사용자) 읽기
      - 비밀번호 처리
      - 요청/페이지 간 데이터(로그인 상태) 유지(세션)
- 특별히 만들고 싶은 것이 없다면 카타(kata), 챌린지, "코드 골프" 같은 코딩 연습 문제를 찾아볼 것
  - PHP 전용이 아니더라도 대부분 PHP로 풀 수 있고 지식과 사고력을 시험해 줌

## 설치와 설정

> 원문: https://www.php.net/manual/en/install.php

- Installation and Configuration 챕터 구성(요약)
  - General Installation Considerations
  - Installation on Unix systems
    - Debian 계열, DNF 계열, Alpine, Arch 패키지 설치
    - OpenBSD 패키지/포트
    - Unix·macOS에서 소스로 설치
    - CGI 및 커맨드 라인 설정
    - Apache httpd 2.x, Nginx 1.4.x, Lighttpd 1.4, LiteSpeed/OpenLiteSpeed
    - Solaris 관련 팁
  - Installation on macOS
  - Installation on Windows systems
  - Installation on Cloud Computing platforms (Azure App Services, Amazon EC2, DigitalOcean)
  - FastCGI Process Manager (FPM)
  - Installation of PECL extensions
  - Introduction to Composer
  - Introduction to PIE
  - Runtime Configuration
    - The configuration file
    - .user.ini files
    - Where a configuration setting may be set
    - How to change configuration settings

## 일반적인 설치 고려 사항

> 원문: https://www.php.net/manual/en/install.general.php

- 설치 전에 PHP를 무엇에 쓸지부터 알아야 함
- PHP를 쓰는 두 가지 주요 분야
  - 웹사이트와 웹 애플리케이션(서버 측 스크립팅)
  - 커맨드 라인 스크립팅
- 첫 번째(가장 일반적인 형태)에 필요한 세 가지
  - PHP 자체
  - 웹 서버
  - 웹 브라우저
- 웹 브라우저는 이미 있을 것이고, 운영체제 설정에 따라 웹 서버도 있을 수 있음
  - 예: Linux·macOS의 Apache, Windows의 IIS
- 회사에서 웹 공간을 임대할 수도 있음
  - 이 경우 직접 설정할 필요 없이 PHP 스크립트를 작성해 업로드하고 브라우저로 결과를 보면 됨
- 서버와 PHP를 직접 설정하는 경우 PHP를 서버에 연결하는 방법은 두 가지
  - 서버 모듈 인터페이스(SAPI)
    - 많은 서버에 대해 PHP는 직접 모듈 인터페이스를 가짐
    - Apache, Microsoft IIS, Netscape, iPlanet 서버 등
  - CGI 또는 FastCGI 프로세서
    - 웹 서버에 대한 모듈 지원이 없으면 언제든 CGI/FastCGI 프로세서로 사용 가능
    - 서버가 모든 PHP 파일 요청을 PHP의 CGI 실행 파일로 처리하도록 설정함
- 커맨드 라인 스크립팅에도 관심이 있다면 커맨드 라인 실행 파일이 항상 필요함
  - 예: 오프라인에서 이미지를 자동 생성하는 스크립트, 인자에 따라 텍스트 파일을 처리하는 스크립트
  - 이 경우 서버도 브라우저도 필요 없음
- 이후 섹션은 Unix와 Windows에서 서버 모듈 인터페이스, CGI 실행 파일로 PHP를 설정하는 방법을 다룸
- Windows용 PHP 소스 코드와 바이너리 배포판은 https://www.php.net/downloads.php 에서 받을 수 있음

## Unix 시스템에 설치

> 원문: https://www.php.net/manual/en/install.unix.php

- 대부분의 Unix(및 Linux) 운영체제와 배포판은 패키지 시스템을 통해 PHP와 확장의 패키지 버전을 제공함
  - 각 패키지 시스템으로 설치하는 기본 정보는 하위 섹션에 있음
- 일부 배포판에는 더 다양한 버전과 확장을 제공하는 서드파티 저장소도 있음
- 일부 서드파티 애플리케이션 서버의 구성 요소로 PHP를 설치할 수도 있음
- 소스 배포판으로 언제든 설치 가능
  - 활성화할 기능, 확장, 서버 API를 가장 자유롭게 선택할 수 있음
- 서버 API별로 PHP를 컴파일하고 설정하는 방법은 하위 섹션에 있음
  - CGI 및 커맨드 라인, Apache httpd 2.x, Nginx, Lighttpd, LiteSpeed 등

## 런타임 설정

> 원문: https://www.php.net/manual/en/configuration.php

- 하위 페이지
  - 설정 파일(The configuration file)
  - .user.ini 파일
  - 설정을 어디서 할 수 있는가(Where a configuration setting may be set)
  - 설정을 바꾸는 방법(How to change configuration settings)

## 설정 파일

> 원문: https://www.php.net/manual/en/configuration.file.php

### php.ini를 읽는 시점

- 주 설정 파일(`php.ini`)은 PHP가 시작될 때 읽힘
- 서버 모듈 버전의 PHP: 웹 서버가 시작될 때 한 번만 읽음
- CGI, CLI 버전: 호출될 때마다 읽음

### php.ini 탐색 순서

- 활성 SAPI가 php.ini 경로를 직접 지정하면 그것을 사용함
  - 예: Apache 2의 `PHPIniDir` 지시자, CGI/CLI의 `-c` 커맨드 라인 옵션
- 그렇지 않으면 다음 위치들로 검색 경로를 구성함
  - `PHPRC` 환경 변수
  - Windows에서는 레지스트리에 설정된 경로(`IniFilePath`)
  - 현재 작업 디렉터리(CLI처럼 이를 비활성화한 SAPI는 제외)
    - 참고: Apache 웹 서버는 시작 시 디렉터리를 루트로 바꾸므로, 루트 파일시스템에 php.ini가 있으면 그것을 읽으려 함
  - PHP 실행 파일 또는 SAPI 모듈의 디렉터리
  - 컴파일 시 `--with-config-file-path` 옵션으로 지정한 디렉터리, Windows에서는 Windows 디렉터리(`C:\windows` 또는 `C:\winnt`)
- 이 검색 경로에서 먼저 `php-SAPI.ini`를 찾고, 없으면 `php.ini`를 찾음
  - SAPI 이름은 `php_sapi_name()`으로 확인 가능
- 주 설정 파일 처리 후 추가로 `.ini` 파일을 스캔할 수 있음
  - `PHP_INI_SCAN_DIR` 환경 변수에 지정된 경로
  - 환경 변수가 없으면 컴파일 시 `--with-config-file-scan-dir` 옵션으로 지정된 경로

### Windows 레지스트리 위치

- Windows에서는 레지스트리의 `IniFilePath` 값으로 주 설정 파일 위치를 얻을 수 있음
- 확인하는 레지스트리 키는 PHP 버전과 PHP/Windows의 32비트·64비트 여부에 따라 다름
- 32비트 PHP + 32비트 OS, 또는 64비트 PHP + 64비트 OS: 다음 순서로 확인
  - `[HKEY_LOCAL_MACHINE\SOFTWARE\PHP\x.y.z]`
  - `[HKEY_LOCAL_MACHINE\SOFTWARE\PHP\x.y]`
  - `[HKEY_LOCAL_MACHINE\SOFTWARE\PHP\x]`
  - `[HKEY_LOCAL_MACHINE\SOFTWARE\PHP]`
  - x, y, z는 PHP의 major, minor, release 버전
  - `IniFilePath` 값이 있는 첫 번째 키를 사용
- 32비트 PHP + 64비트 OS: 다음 순서로 확인
  - `[HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\PHP\x.y.z]`
  - `[HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\PHP\x.y]`
  - `[HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\PHP\x]`
  - `[HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\PHP]`

### 설정 파일 문법

- php.ini의 설정값 안에서 환경 변수를 참조할 수 있음
- 기본값(fallback) 지정 문법 `${VAR:-default}`는 PHP 8.3.0부터 지원 → 5.6/7.0에서는 `${VAR}` 형태만 사용

```ini
; PHP_MEMORY_LIMIT is taken from environment
memory_limit = ${PHP_MEMORY_LIMIT}
; If PHP_MAX_EXECUTION_TIME is not defined, it will fall back to 30
max_execution_time = ${PHP_MAX_EXECUTION_TIME:-30}
```

- 확장이 처리하는 php.ini 지시자는 각 확장 문서 페이지에 있음
- 코어 지시자 목록은 부록(ini.list)에 있음
- 매뉴얼에 모든 지시자가 문서화되어 있지는 않음
  - 사용하는 PHP 버전의 전체 지시자 목록은 주석이 잘 달린 `php.ini` 파일을 읽을 것
  - Git의 최신 php.ini도 참고 가능

```ini
; any text on a line after an unquoted semicolon (;) is ignored
[php] ; section markers (text within square brackets) are also ignored
; Boolean values can be set to either:
;    true, on, yes
; or false, off, no, none
register_globals = off
track_errors = yes

; you can enclose strings in double-quotes
include_path = ".:/usr/local/lib/php"

; backslashes are treated the same as any other character
include_path = ".;c:\php\lib"
```

- 문법 요약
  - 따옴표로 감싸지 않은 세미콜론(`;`) 뒤의 텍스트는 무시됨(주석)
  - 섹션 표시(대괄호 안의 텍스트)도 무시됨
  - boolean 값: `true`, `on`, `yes` / `false`, `off`, `no`, `none`
  - 문자열은 큰따옴표로 감쌀 수 있음
  - 백슬래시는 다른 문자와 똑같이 취급됨
- 주의(7.0): INI 파일에서 `#`로 시작하는 주석 지원이 제거됨 (migration70.incompatible 기준)
  - 5.6: `#` 주석이 deprecated 상태로 동작
  - 7.0: `;`만 주석으로 인정, php.ini와 `parse_ini_file()`, `parse_ini_string()`이 처리하는 파일 모두 해당
- 참고: 예시에 나오는 `register_globals`는 PHP 5.4.0에서 제거됨, `track_errors`는 7.2.0에서 deprecated, 8.0.0에서 제거됨
- .ini 파일 안에서 기존 .ini 변수를 참조할 수 있음
  - 예: `open_basedir = ${open_basedir} ":/new/dir"`

### 스캔 디렉터리

- php.ini를 읽은 뒤 디렉터리에서 `.ini` 파일을 스캔하도록 설정할 수 있음
  - 컴파일 시 `--with-config-file-scan-dir` 옵션으로 설정
  - 런타임에 `PHP_INI_SCAN_DIR` 환경 변수로 덮어쓸 수 있음
- 여러 디렉터리는 플랫폼별 경로 구분자로 구분
  - Windows, NetWare, RISC OS: `;`
  - 그 외 플랫폼: `:`
  - PHP가 쓰는 값은 `PATH_SEPARATOR` 상수로 확인 가능
- `PHP_INI_SCAN_DIR`에 빈 디렉터리를 주면 컴파일 시 지정한 `--with-config-file-scan-dir` 디렉터리도 스캔함
- 각 디렉터리에서 `.ini`로 끝나는 파일을 알파벳 순서로 스캔함
- 로드된 파일 목록과 순서는 `php_ini_scanned_files()` 호출이나 `php --ini` 실행으로 확인 가능

```text
Assuming PHP is configured with --with-config-file-scan-dir=/etc/php.d,
and that the path separator is :...

$ php
  PHP will load all files in /etc/php.d/*.ini as configuration files.

$ PHP_INI_SCAN_DIR=/usr/local/etc/php.d php
  PHP will load all files in /usr/local/etc/php.d/*.ini as
  configuration files.

$ PHP_INI_SCAN_DIR=:/usr/local/etc/php.d php
  PHP will load all files in /etc/php.d/*.ini, then
  /usr/local/etc/php.d/*.ini as configuration files.

$ PHP_INI_SCAN_DIR=/usr/local/etc/php.d: php
  PHP will load all files in /usr/local/etc/php.d/*.ini, then
  /etc/php.d/*.ini as configuration files.
```

- 해석
  - 기본: `/etc/php.d/*.ini` 로드
  - `PHP_INI_SCAN_DIR=/usr/local/etc/php.d`: 해당 디렉터리만 로드
  - 앞에 `:`를 붙이면(빈 항목이 앞): 컴파일 시 디렉터리 → 지정 디렉터리 순으로 로드
  - 뒤에 `:`를 붙이면(빈 항목이 뒤): 지정 디렉터리 → 컴파일 시 디렉터리 순으로 로드

## .user.ini 파일

> 원문: https://www.php.net/manual/en/configuration.file.per-user.php

- 디렉터리 단위 INI 설정 파일 지원
  - CGI/FastCGI SAPI에서만 처리됨
  - PECL htscanner 확장을 대체하는 기능
  - Apache 모듈로 PHP를 실행 중이라면 같은 효과를 위해 `.htaccess` 파일을 사용
- 동작 방식
  - 주 php.ini 외에, 요청된 PHP 파일의 디렉터리부터 현재 document root(`$_SERVER['DOCUMENT_ROOT']`)까지 거슬러 올라가며 각 디렉터리의 INI 파일을 스캔함
  - PHP 파일이 document root 밖에 있으면 그 파일의 디렉터리만 스캔함
- `.user.ini`에서 인식되는 설정
  - 모드가 `INI_ALL`, `INI_PERDIR`, `INI_USER`인 INI 설정만 인식됨
- 관련 INI 지시자
  - `user_ini.filename`
    - 각 디렉터리에서 찾을 파일 이름
    - 빈 문자열이면 스캔하지 않음
    - 기본값 `.user.ini`
  - `user_ini.cache_ttl`
    - 사용자 INI 파일을 다시 읽는 주기
    - 기본값 300초(5분)
- 실무 메모: PHP-FPM 환경에서 디렉터리별로 `upload_max_filesize` 등을 조정할 때 주로 사용됨. 변경 즉시 반영되지 않고 `user_ini.cache_ttl` 주기에 따라 반영됨

## 설정을 어디서 할 수 있는가

> 원문: https://www.php.net/manual/en/configuration.changes.modes.php

- 각 지시자를 언제, 어디서 설정할 수 있는지 결정하는 모드
  - 매뉴얼의 각 지시자는 이 모드 중 하나를 명시함
- 예
  - 어떤 설정은 PHP 스크립트 안에서 `ini_set()`으로 설정 가능
  - 어떤 설정은 `php.ini`나 `httpd.conf`가 필요함
  - `output_buffering`은 `INI_PERDIR`이므로 `ini_set()`으로 설정할 수 없음
  - `display_errors`는 `INI_ALL`이므로 `ini_set()` 포함 어디서든 설정 가능

| 모드 상수 | 설정 가능한 위치 |
| --- | --- |
| `INI_USER` | 사용자 스크립트(`ini_set()` 등), Windows 레지스트리, `.user.ini` |
| `INI_PERDIR` | `php.ini`, `.htaccess`, `httpd.conf`, `.user.ini` |
| `INI_SYSTEM` | `php.ini`, `httpd.conf` |
| `INI_ALL` | 어디서든 |

## 설정을 바꾸는 방법

> 원문: https://www.php.net/manual/en/configuration.changes.php

### Apache 모듈로 PHP를 실행하는 경우

- Apache 설정 파일(`httpd.conf` 등)과 `.htaccess` 파일의 지시자로 설정 변경 가능
  - `.htaccess`에서 바꾸려면 "AllowOverride Options" 또는 "AllowOverride All" 권한이 필요함
- 어떤 지시자가 `INI_ALL`, `INI_PERDIR`, `INI_SYSTEM`인지는 부록의 php.ini 지시자 목록 참고
- Apache 지시자
  - `php_value name value`
    - 지정한 지시자의 값을 설정
    - `INI_ALL`, `INI_PERDIR` 타입 지시자에만 사용 가능
    - 이전에 설정한 값을 지우려면 값으로 `none` 사용
    - 참고: boolean 값을 설정할 때는 `php_value`를 쓰지 말고 `php_flag`를 쓸 것
  - `php_flag name on|off`
    - boolean 설정 지시자를 설정
    - `INI_ALL`, `INI_PERDIR` 타입 지시자에만 사용 가능
  - `php_admin_value name value`
    - 지정한 지시자의 값을 설정
    - `.htaccess`에서는 사용 불가
    - `php_admin_value`로 설정한 지시자는 `.htaccess`나 `ini_set()`으로 덮어쓸 수 없음
    - 이전 값을 지우려면 `none` 사용
  - `php_admin_flag name on|off`
    - boolean 설정 지시자를 설정
    - `.htaccess`에서는 사용 불가
    - `.htaccess`나 `ini_set()`으로 덮어쓸 수 없음

```apache
<IfModule mod_php5.c>
  php_value include_path ".:/usr/local/lib/php"
  php_admin_flag engine on
</IfModule>
<IfModule mod_php4.c>
  php_value include_path ".:/usr/local/lib/php"
  php_admin_flag engine on
</IfModule>
```

- 참고: PHP 7.0의 Apache 모듈 이름은 `mod_php7.c`이므로 7.0으로 이전할 때 `<IfModule mod_php5.c>` 블록이 적용되지 않는지 확인 필요
- 주의
  - PHP 상수는 PHP 밖에서는 존재하지 않음
  - 예: `httpd.conf`에서 `error_reporting` 지시자에 `E_ALL`, `E_NOTICE` 같은 상수를 쓸 수 없음 → 의미가 없어 0으로 평가됨
  - 대신 해당 비트마스크 값을 사용해야 함
  - 이 상수들은 `php.ini`에서는 사용 가능

### Windows 레지스트리로 설정 변경

- Windows에서 PHP를 실행할 때 레지스트리로 디렉터리별 설정값을 바꿀 수 있음
- 설정값은 `HKLM\SOFTWARE\PHP\Per Directory Values` 키 아래, 경로 이름에 해당하는 하위 키에 저장됨
  - 예: `c:\inetpub\wwwroot` 디렉터리의 설정은 `HKLM\SOFTWARE\PHP\Per Directory Values\c\inetpub\wwwroot` 키에 저장
- 해당 디렉터리와 하위 디렉터리에서 실행되는 모든 스크립트에 적용됨
- 키 아래 값의 이름은 PHP 설정 지시자 이름, 값은 문자열
- 값 안의 PHP 상수는 파싱되지 않음
- `INI_USER`로 변경 가능한 설정값만 이 방식으로 설정 가능
  - `INI_PERDIR` 값은 요청마다 다시 읽히므로 설정할 수 없음

### 그 밖의 인터페이스

- PHP를 어떤 방식으로 실행하든 `ini_set()`으로 스크립트 실행 중 일부 값을 바꿀 수 있음
- 시스템의 전체 설정과 현재 값은 `phpinfo()` 결과 페이지로 확인 가능
- 개별 설정 지시자의 값은 런타임에 `ini_get()` 또는 `get_cfg_var()`로 확인 가능

## 코어 php.ini 지시자

> 원문: https://www.php.net/manual/en/ini.core.php

- 코어 php.ini 지시자 목록
  - 확장이 처리하는 지시자는 각 확장 문서 페이지에 있음(예: 세션 지시자는 세션 페이지)
- 참고: 여기 표시된 기본값은 php.ini가 로드되지 않았을 때 쓰이는 값임
  - production용, development용 php.ini의 값은 다를 수 있음
- 아래는 실무에서 자주 다루는 지시자 위주로 정리함

### 언어 옵션

| 이름 | 기본값 | 변경 가능 범위 | 변경 이력 |
| --- | --- | --- | --- |
| `short_open_tag` | "1" | `INI_PERDIR` | |
| `precision` | "14" | `INI_ALL` | |
| `serialize_precision` | "-1" | `INI_ALL` | 7.1.0 이전 기본값은 17 |
| `disable_functions` | "" | `INI_SYSTEM` only | |
| `disable_classes` | "" | php.ini only | 8.5.0에서 제거 |
| `expose_php` | "1" | php.ini only | |
| `zend.multibyte` | "0" | `INI_ALL` | |
| `zend.script_encoding` | NULL | `INI_ALL` | |
| `zend.detect_unicode` | NULL | `INI_ALL` | |
| `zend.signal_check` | "0" | `INI_SYSTEM` | |
| `zend.assertions` | "1" | `INI_ALL`(제한 있음) | |
| `exit_on_timeout` | "" | `INI_ALL` | |

- 5.6/7.0 기준 참고
  - `hard_timeout`(7.1+), `zend.exception_ignore_args`(7.4+), `zend.exception_string_param_max_len`(8.0+)는 없음
  - `zend.assertions`는 PHP 7.0.0에서 추가됨(5.6에는 없음)
- `short_open_tag` (bool)
  - 짧은 형태의 여는 태그(`<? ?>`) 허용 여부
  - PHP를 XML과 함께 쓰려면 이 옵션을 꺼서 `<?xml ?>`을 인라인으로 쓸 수 있음
  - 끄지 않으려면 PHP로 출력하면 됨: `<?php echo '<?xml version="1.0"?>'; ?>`
  - 끄면 반드시 긴 형태의 여는 태그(`<?php ?>`)를 써야 함
  - 참고: 이 지시자는 단축 echo 태그 `<?=`에 영향을 주지 않음 → `<?=`는 항상 사용 가능(5.4.0부터)
- `precision` (int)
  - 부동소수점 수를 출력할 때 표시하는 유효 숫자 개수
  - `-1`이면 향상된 반올림 알고리즘 사용
- `serialize_precision` (int)
  - 부동소수점 수를 직렬화할 때 저장하는 유효 숫자 개수
  - `-1`이면 향상된 반올림 알고리즘 사용
  - 5.6/7.0: 기본값이 17 → `json_encode(0.1)`이 `0.10000000000000001`처럼 나오는 원인. 7.1부터 -1
- `expose_php` (bool)
  - 서버에 PHP가 설치되어 있다는 사실을 외부에 노출
  - HTTP 헤더에 PHP 버전 포함(예: `X-Powered-By: PHP/5.3.7`)
  - 운영 환경에서는 보통 끔
- `disable_functions` (string)
  - 특정 함수를 비활성화
  - 쉼표로 구분한 함수 이름 목록
  - 8.0.0부터는 함수 정의 자체를 제거해 사용자 영역에서 재정의 가능
  - 8.0.0 이전(5.6/7.0)에는 함수 호출만 막음
  - 내부 함수만 비활성화 가능, 사용자 정의 함수는 영향 없음
  - php.ini에서만 설정 가능, httpd.conf에서는 설정 불가
  - 경고: 우회될 수 있으므로 공유 호스팅 환경의 충분한 보안 수단으로 여기면 안 됨
- `disable_classes` (string)
  - 특정 클래스를 비활성화(인스턴스 생성만 막음)
  - 쉼표로 구분한 클래스 이름 목록
  - 내부 클래스만 비활성화 가능
  - php.ini에서만 설정 가능
  - 경고: 우회 가능하므로 충분한 보안 수단이 아님
  - 8.5.0에서 제거됨
- `zend.assertions` (int)
  - `1`: assertion 코드를 생성하고 실행(개발 모드)
  - `0`: assertion 코드를 생성하지만 런타임에 건너뜀
  - `-1`: assertion 코드를 생성하지 않음 → 비용 0(운영 모드)
  - 참고: 운영 모드로 시작한 프로세스는 런타임에 `zend.assertions`를 바꿀 수 없음(코드가 생성되지 않았으므로)
  - 참고: 개발 모드로 시작한 프로세스는 런타임에 `-1`로 바꿀 수 없음
- `zend.multibyte` (bool)
  - 멀티바이트 인코딩 소스 파일 파싱 활성화
  - SJIS, BIG5처럼 멀티바이트 문자열 데이터에 특수 문자가 들어가는 인코딩을 쓰려면 필요
  - UTF-8, EUC 같은 ISO-8859-1 호환 인코딩은 필요 없음
  - mbstring 확장이 필요함
- `zend.script_encoding` (string)
  - 스크립트 상단에 `declare(encoding=...)` 지시자가 없으면 이 값을 사용
  - ISO-8859-1과 호환되지 않는 인코딩을 쓰려면 `zend.multibyte`와 `zend.script_encoding`을 모두 설정해야 함
  - 리터럴 문자열은 `mb_convert_encoding()`을 호출한 것처럼 `zend.script_encoding`에서 `mbstring.internal_encoding`으로 변환됨
- `zend.detect_unicode` (bool)
  - BOM(Byte Order Mark) 확인, 파일이 유효한 멀티바이트 문자를 포함하는지 확인
  - `__halt_compiler()` 처리 전에 수행됨
  - Zend Multibyte 모드에서만 사용 가능
- `zend.signal_check` (bool)
  - 종료 시 교체된 시그널 핸들러가 있는지 확인
- `exit_on_timeout` (bool)
  - Apache1 mod_php 전용
  - PHP 실행 타임아웃이 발생하면 Apache 자식 프로세스를 강제 종료
  - Apache1에서 타임아웃은 내부 `longjmp()` 호출을 일으켜 일부 확장을 불일치 상태로 남길 수 있음 → 프로세스를 종료해 잠금과 메모리를 정리함

### 리소스 제한

| 이름 | 기본값 | 변경 가능 범위 | 변경 이력 |
| --- | --- | --- | --- |
| `memory_limit` | "128M" | `INI_ALL` | |
| `max_memory_limit` | "-1" | `INI_SYSTEM` | 8.5.0+ |
| `memory_hard_limit_percent` | null | `INI_ALL` | 8.5.12, 8.4.27, 8.3.36, 8.2.35+ |

- `memory_limit` (int)
  - 스크립트가 할당할 수 있는 최대 메모리(바이트)
  - 잘못 작성된 스크립트가 서버의 메모리를 모두 써버리는 것을 방지
  - 메모리 제한을 없애려면 `-1`
  - int를 쓰면 바이트 단위, FAQ에 설명된 단축 표기(`128M` 등)도 사용 가능
  - 8.x 최신 패치 버전부터는 soft limit으로 동작(제한을 넘는 할당이 대부분 완료된 뒤 fatal error 발생) → 5.6/7.0과는 무관
- `max_memory_limit`, `memory_hard_limit_percent`: 8.x 전용 지시자로 5.6/7.0에는 없음
- 관련: `max_execution_time`

### 성능 튜닝

| 이름 | 기본값 | 변경 가능 범위 | 변경 이력 |
| --- | --- | --- | --- |
| `realpath_cache_size` | "4M" | `INI_SYSTEM` | 7.0.16, 7.1.2 이전 기본값은 "16K" |
| `realpath_cache_ttl` | "120" | `INI_SYSTEM` | |

- 참고: `open_basedir`를 쓰면 realpath 캐시가 비활성화됨
- `realpath_cache_size` (int)
  - PHP가 쓰는 realpath 캐시 크기
  - 많은 파일을 여는 시스템에서는 파일 작업량에 맞게 늘려야 함
  - 크기 = 저장된 경로 문자열의 총 바이트 수 + 캐시 항목 데이터 크기
    - 긴 경로를 캐시하려면 더 큰 캐시가 필요함
    - 캐시할 수 있는 서로 다른 경로 개수를 직접 제어하는 값이 아님
  - 캐시 항목 데이터 크기는 시스템에 따라 다름
  - 5.6/7.0.15 이하: 기본값 16K → 파일 수가 많은 프레임워크(CakePHP 등)에서는 늘려주는 것이 일반적
- `realpath_cache_ttl` (int)
  - 파일·디렉터리의 realpath 정보를 캐시하는 시간(초)
  - 파일이 거의 바뀌지 않는 시스템이라면 늘리는 것을 고려

### 데이터 처리

| 이름 | 기본값 | 변경 가능 범위 | 변경 이력 |
| --- | --- | --- | --- |
| `arg_separator.output` | "&" | `INI_ALL` | |
| `arg_separator.input` | "&" | `INI_PERDIR` | |
| `variables_order` | "EGPCS" | `INI_PERDIR` | |
| `request_order` | "" | `INI_PERDIR` | |
| `auto_globals_jit` | "1" | `INI_PERDIR` | |
| `register_argc_argv` | "1" | `INI_PERDIR` | 8.5.0에서 deprecated |
| `enable_post_data_reading` | "1" | `INI_PERDIR` | |
| `post_max_size` | "8M" | `INI_PERDIR` | |
| `auto_prepend_file` | NULL | `INI_PERDIR` | |
| `auto_append_file` | NULL | `INI_PERDIR` | |
| `default_mimetype` | "text/html" | `INI_ALL` | |
| `default_charset` | "UTF-8" | `INI_ALL` | |
| `input_encoding` | "" | `INI_ALL` | |
| `output_encoding` | "" | `INI_ALL` | |
| `internal_encoding` | "" | `INI_ALL` | |

- `arg_separator.output` (string)
  - PHP가 생성하는 URL에서 인자를 구분하는 구분자
- `arg_separator.input` (string)
  - 입력 URL을 변수로 파싱할 때 쓰는 구분자 목록
  - 참고: 이 지시자의 모든 문자가 각각 구분자로 취급됨
- `variables_order` (string)
  - EGPCS(Environment, Get, Post, Cookie, Server) 변수 파싱 순서
  - 예: `"SP"`로 설정하면 `$_SERVER`, `$_POST`만 만들고 `$_ENV`, `$_GET`, `$_COOKIE`는 만들지 않음
  - `""`이면 슈퍼글로벌을 하나도 설정하지 않음
  - 경고: CGI, FastCGI SAPI에서는 `$_SERVER`도 환경 변수 값으로 채워짐 → 다른 곳의 `E` 위치와 관계없이 `S`는 항상 `ES`와 같음
  - 참고: `$_REQUEST`의 내용과 순서도 이 지시자의 영향을 받음
- `request_order` (string)
  - GET, POST, Cookie 변수를 `_REQUEST` 배열에 등록하는 순서
  - 왼쪽에서 오른쪽으로 등록, 나중 값이 이전 값을 덮어씀
  - 설정하지 않으면 `variables_order`를 `$_REQUEST` 내용에 사용
  - 기본 배포 php.ini 파일에는 보안상 쿠키를 의미하는 `C`가 들어 있지 않음
- `auto_globals_jit` (bool)
  - 켜면 SERVER, REQUEST, ENV 변수를 스크립트 시작 시가 아니라 처음 사용할 때(Just In Time) 생성
  - 스크립트에서 쓰지 않으면 성능 이득
  - 경고: 사용 여부는 컴파일 시점에 확인하므로 가변 변수 등으로 접근하면 초기화되지 않음
- `register_argc_argv` (bool)
  - argv, argc 변수(GET 정보를 담음)를 선언할지 여부
- `enable_post_data_reading` (bool)
  - 끄면 `$_POST`, `$_FILES`가 채워지지 않음
  - 요청 본문은 소비되지 않은 채 `php://input`에 남아 직접 읽을 수 있음
  - 요청을 프록시하거나 POST 데이터를 메모리 효율적으로 처리할 때 유용
  - 문서에 언급된 `request_parse_body()`는 8.4+ 함수
- `post_max_size` (int)
  - 허용되는 POST 데이터 최대 크기
  - 파일 업로드에도 영향을 줌
    - 큰 파일을 업로드하려면 이 값이 `upload_max_filesize`보다 커야 함
  - 일반적으로 `memory_limit`는 `post_max_size`보다 커야 함
  - int면 바이트 단위, 단축 표기 사용 가능
  - POST 데이터가 `post_max_size`보다 크면 `$_POST`와 `$_FILES` 슈퍼글로벌이 비어 있게 됨
    - 추적 방법 예: `<form action="edit.php?processed=1">`처럼 `$_GET` 변수를 함께 넘기고, 처리 스크립트에서 `$_GET['processed']`가 설정되어 있는지 확인
  - 참고: K(킬로), M(메가), G(기가) 단축 표기 사용 가능
    - 32비트 버전이라면 32비트 부호 있는 정수 한계를 넘지 않도록 주의 → 넘으면 스크립트가 실패함
  - 변경 이력
    - 5.3.4: content type이 `application/x-www-form-urlencoded`이거나 PHP에 등록되지 않은 경우 `post_max_size = 0`이 제한을 해제하지 않음
    - 5.3.2, 5.2.12: `post_max_size`를 0으로 설정해 POST 크기 무제한 허용
- `auto_prepend_file` (string)
  - 메인 파일보다 먼저 자동으로 파싱할 파일 이름
  - `require`로 호출한 것처럼 포함되므로 `include_path`가 적용됨
  - 특수 값 `none`이면 비활성화
- `auto_append_file` (string)
  - 메인 파일 다음에 자동으로 파싱할 파일 이름
  - `require`처럼 포함, `include_path` 적용
  - 특수 값 `none`이면 비활성화
  - 참고: 스크립트가 `exit()`로 종료되면 auto-append가 일어나지 않음
- `default_mimetype` (string)
  - 기본적으로 PHP는 Content-Type 헤더로 미디어 타입을 출력함
  - 비우면 출력하지 않음
  - PHP 내장 기본 미디어 타입은 `text/html`
- `default_charset` (string)
  - 기본값 "UTF-8"(5.6.0부터 UTF-8이 기본값)
  - `htmlentities()`, `html_entity_decode()`, `htmlspecialchars()`에서 encoding 인자를 생략했을 때의 기본 인코딩
  - `iconv.input_encoding`, `iconv.output_encoding`, `iconv.internal_encoding`이 설정되지 않았으면 iconv 함수의 기본 문자셋으로도 사용
  - `mbstring.http_input`, `mbstring.http_output`, `mbstring.internal_encoding`이 설정되지 않았으면 mbstring 함수에도 사용
  - 모든 PHP 버전은 `header()`로 덮어쓰지 않는 한 기본 Content-Type 헤더의 charset으로 이 값을 사용
  - 빈 값으로 설정하는 것은 권장하지 않음
- `input_encoding`, `output_encoding`, `internal_encoding` (string)
  - mbstring, iconv 같은 멀티바이트 모듈에서 사용(5.6.0에서 추가)
  - 기본값은 빈 문자열
  - `internal_encoding`이 비어 있으면 `default_charset` 사용

### 경로와 디렉터리

| 이름 | 기본값 | 변경 가능 범위 |
| --- | --- | --- |
| `include_path` | ".;/path/to/php/pear" | `INI_ALL` |
| `open_basedir` | NULL | `INI_ALL` |
| `doc_root` | NULL | `INI_SYSTEM` |
| `user_dir` | NULL | `INI_SYSTEM` |
| `user_ini.cache_ttl` | "300" | `INI_SYSTEM` |
| `user_ini.filename` | ".user.ini" | `INI_SYSTEM` |
| `extension_dir` | "/path/to/php" | `INI_SYSTEM` |
| `extension` | NULL | php.ini only |
| `zend_extension` | NULL | php.ini only |
| `cgi.check_shebang_line` | "1" | `INI_SYSTEM` |
| `cgi.discard_path` | "0" | `INI_SYSTEM` |
| `cgi.fix_pathinfo` | "1" | `INI_SYSTEM` |
| `cgi.force_redirect` | "1" | `INI_SYSTEM` |
| `cgi.nph` | "0" | `INI_SYSTEM` |
| `cgi.redirect_status_env` | NULL | `INI_SYSTEM` |
| `cgi.rfc2616_headers` | "0" | `INI_ALL` |
| `fastcgi.impersonate` | "0" | `INI_SYSTEM` |
| `fastcgi.logging` | "1" | `INI_SYSTEM` |

- `include_path` (string)
  - `require`, `include`, `fopen()`, `file()`, `readfile()`, `file_get_contents()` 함수가 파일을 찾는 디렉터리 목록
  - 형식은 시스템의 `PATH` 환경 변수와 같음
    - Unix: 콜론으로 구분
    - Windows: 세미콜론으로 구분
  - 포함할 파일을 찾을 때 각 항목을 차례로 확인함
    - 첫 경로에 없으면 다음 경로 확인
    - 끝까지 못 찾으면 `E_WARNING` 또는 `E_ERROR`
  - 런타임에 `set_include_path()`로 수정 가능

```ini
include_path=".:/php/includes"
```

```ini
include_path=".;c:\php\includes"
```

- `include_path` 계속
  - `.`을 넣으면 현재 디렉터리를 의미하므로 상대 경로 include가 가능해짐
  - 다만 매 include마다 현재 디렉터리를 확인하게 하는 것보다 `include './file'`처럼 명시하는 편이 효율적
  - 참고: .ini 파일에서 환경 변수에 접근 가능 → `${LOGIN}`, `${USER}`로 홈 디렉터리 참조 가능
    - 환경 변수는 Server API마다 다를 수 있음

```ini
include_path = ".:${USER}/pear/php"
```

- `open_basedir` (string)
  - PHP가 접근할 수 있는 파일을 지정한 디렉터리 트리(파일 자신 포함)로 제한
  - `include`, `fopen()` 등으로 파일시스템에 접근하면 파일 위치를 검사함
  - 지정한 트리 밖이면 접근을 거부함
  - 모든 심볼릭 링크를 해석하므로 심볼릭 링크로 우회할 수 없음
    - 파일이 없으면 심볼릭 링크를 해석할 수 없으므로 파일 이름을 (해석된) open_basedir와 비교
  - 파일시스템 함수 외에도 영향을 줄 수 있음
    - 예: MySQL이 mysqlnd 드라이버를 쓰면 `LOAD DATA INFILE`도 open_basedir의 영향을 받음
  - 특수 값 `.`: 스크립트의 작업 디렉터리를 기준 디렉터리로 사용
    - `chdir()`로 작업 디렉터리를 쉽게 바꿀 수 있으므로 다소 위험함
  - `httpd.conf`에서 `php_admin_value open_basedir none`으로 끌 수 있음(가상 호스트별 등)
  - Windows는 세미콜론, 그 외 시스템은 콜론으로 디렉터리 구분
  - Apache 모듈에서는 상위 디렉터리의 open_basedir 경로가 자동 상속됨
  - 제한은 접두사(prefix)가 아니라 디렉터리 이름 기준
  - 기본값은 모든 파일 열기를 허용
  - 참고: 런타임에 더 좁힐 수 있음
    - 예: php.ini에서 `/www/`로 설정했다면 스크립트에서 `ini_set()`으로 `/www/tmp/`로 좁힐 수 있음
    - 여러 디렉터리를 나열할 때는 OS와 무관하게 `PATH_SEPARATOR` 상수 사용 가능
    - 8.3.0부터는 런타임에 `..`이 포함된 경로를 받지 않음
  - 참고: open_basedir를 쓰면 `realpath_cache_size`가 0이 되어 realpath 캐시가 비활성화됨
  - 경고: Unix 도메인 소켓 접근은 제한하지 않음
    - `stream_socket_client()`, `fsockopen()`으로 `unix:///var/run/docker.sock` 같은 경로에 연결 가능
  - 주의: open_basedir는 추가 안전망일 뿐 포괄적이지 않으므로 보안이 필요할 때 의존하면 안 됨
- `doc_root` (string)
  - 서버에서 PHP의 "루트 디렉터리"
  - 비어 있지 않을 때만 사용
  - PHP가 FORCE_REDIRECT 없이 컴파일되었다면 IIS 외의 웹 서버에서 CGI로 실행할 때 `doc_root`를 설정해야 함
  - 대안은 `cgi.force_redirect`
- `user_dir` (string)
  - 사용자 홈 디렉터리에서 PHP 파일에 쓰는 디렉터리의 기본 이름(예: `public_html`)
- `extension_dir` (string)
  - 동적으로 로드할 확장을 찾을 디렉터리
  - 절대 경로 지정을 권장
- `extension` (string)
  - PHP 시작 시 로드할 동적 확장
- `zend_extension` (string)
  - PHP 시작 시 로드할 Zend 확장 이름(예: XDebug)
  - OPcache도 `zend_extension`으로 로드함
- `cgi.check_shebang_line` (bool)
  - CGI PHP가 스크립트 맨 위의 `#!`(shebang)로 시작하는 줄을 확인할지 여부
  - 스크립트를 독립 실행과 PHP CGI 양쪽으로 실행해야 할 때 필요할 수 있음
  - 켜져 있으면 CGI 모드의 PHP는 이 줄을 건너뛰고 내용을 무시함
- `cgi.discard_path` (bool)
  - 켜면 PHP CGI 바이너리를 웹 트리 밖에 안전하게 둘 수 있고, 사용자가 .htaccess 보안을 우회할 수 없음
- `cgi.fix_pathinfo` (bool)
  - CGI에 실제 `PATH_INFO`/`PATH_TRANSLATED` 지원 제공
  - 이전 동작: `PATH_TRANSLATED`를 `SCRIPT_FILENAME`으로 설정하고 `PATH_INFO`를 이해하지 못했음
  - 1이면 CGI 스펙에 맞게 경로를 고침, 0이면 이전처럼 동작
  - 기본값은 켜짐
  - 스크립트는 `PATH_TRANSLATED` 대신 `SCRIPT_FILENAME`을 쓰도록 고쳐야 함
  - 실무 메모: nginx + PHP-FPM 환경에서 업로드 파일 실행 취약점과 관련해 자주 거론되는 설정임
- `cgi.force_redirect` (bool)
  - 대부분의 웹 서버에서 PHP를 CGI로 실행할 때 보안을 위해 필요함
  - 정의하지 않으면 기본으로 켜짐
  - 끄는 것은 본인 책임
  - 참고: Windows에서 IIS를 쓸 때는 반드시 꺼야 함(OmniHTTPD, Xitami도 동일)
- `cgi.nph` (bool)
  - 켜면 CGI가 모든 요청에 대해 항상 `Status: 200`을 보냄
- `cgi.redirect_status_env` (string)
  - `cgi.force_redirect`가 켜져 있고 Apache나 Netscape(iPlanet) 웹 서버가 아닌 경우, 실행을 계속해도 되는지 판단할 환경 변수 이름을 설정해야 할 수 있음
  - 참고: 보안 문제를 일으킬 수 있으므로 무엇을 하는지 알고 설정할 것
- `cgi.rfc2616_headers` (bool)
  - HTTP 응답 코드를 보낼 때 어떤 형식의 헤더를 쓸지 지정
  - 끄면 Apache 등이 지원하는 RFC 3875 "Status:" 헤더를 보냄
  - 켜면 RFC 2616 호환 헤더를 보냄
  - 켠 상태에서 CGI 환경(예: PHP-FPM)이라면 RFC 2616 스타일 대신 RFC 3875 형식을 써야 함
    - 예: `header("HTTP/1.0 404 Not found");` 대신 `header("Status: 404 Not Found");`
  - 무엇을 하는지 모른다면 끈 채로 둘 것
- `fastcgi.impersonate` (bool)
  - IIS(WINNT 계열 OS)의 FastCGI는 호출한 클라이언트의 보안 토큰을 가장(impersonate)하는 기능을 지원
  - IIS에서 실행한다면 켤 것, 기본값은 꺼짐
- `fastcgi.logging` (bool)
  - FastCGI 사용 시 SAPI 로깅 활성화, 기본값은 켜짐

### 파일 업로드

| 이름 | 기본값 | 변경 가능 범위 |
| --- | --- | --- |
| `file_uploads` | "1" | `INI_SYSTEM` |
| `upload_tmp_dir` | NULL | `INI_SYSTEM` |
| `max_input_nesting_level` | 64 | `INI_PERDIR` |
| `max_input_vars` | 1000 | `INI_PERDIR` |
| `upload_max_filesize` | "2M" | `INI_PERDIR` |
| `max_file_uploads` | 20 | `INI_PERDIR` |

- `file_uploads` (bool)
  - HTTP 파일 업로드 허용 여부
  - 관련: `upload_max_filesize`, `upload_tmp_dir`, `post_max_size`
- `upload_tmp_dir` (string)
  - 파일 업로드 시 파일을 저장하는 임시 디렉터리
  - PHP가 실행되는 사용자가 쓸 수 있어야 함
  - 지정하지 않으면 시스템 기본값 사용
  - 지정한 디렉터리에 쓸 수 없으면 시스템 기본 임시 디렉터리로 대체
  - open_basedir가 켜져 있으면 업로드가 성공하려면 시스템 기본 디렉터리가 허용되어야 함
- `upload_max_filesize` (int)
  - 업로드 파일 하나의 최대 크기
  - `post_max_size`가 이 값보다 커야 함
  - int면 바이트 단위, 단축 표기 사용 가능
- `max_file_uploads` (int)
  - 동시에 업로드할 수 있는 최대 파일 수
  - 비어 있는 업로드 필드는 계산하지 않음
- 실무 메모: 크기 관계는 `memory_limit` > `post_max_size` > `upload_max_filesize` 순으로 맞추는 것이 일반적

### 일반 SQL

| 이름 | 기본값 | 변경 가능 범위 | 변경 이력 |
| --- | --- | --- | --- |
| `sql.safe_mode` | "0" | `INI_SYSTEM` | 7.2.0에서 제거 |

- `sql.safe_mode` (bool)
  - 켜면 기본값을 지정하는 DB 연결 함수들이 사용자 인자 대신 그 기본값을 사용함
  - 5.6/7.0에는 존재, 7.2.0에서 제거됨

### Windows 전용

- `windows.show_crt_warning` (bool, 기본값 "0", `INI_ALL`)
  - 켜면 Windows CRT 경고를 표시

## 에러와 로깅 설정

> 원문: https://www.php.net/manual/en/errorfunc.configuration.php

- `error_reporting`, `display_errors`, `log_errors` 등은 ini.core가 아니라 Error Handling 확장의 런타임 설정 페이지에 있음

| 이름 | 기본값 | 변경 가능 범위 | 변경 이력 |
| --- | --- | --- | --- |
| `error_reporting` | NULL | `INI_ALL` | |
| `display_errors` | "1" | `INI_ALL` | |
| `display_startup_errors` | "1" | `INI_ALL` | 8.0.0 이전 기본값은 "0" |
| `log_errors` | "0" | `INI_ALL` | |
| `log_errors_max_len` | "1024" | `INI_ALL` | 8.0.0부터 효과 없음, 8.1.0에서 제거 |
| `ignore_repeated_errors` | "0" | `INI_ALL` | |
| `ignore_repeated_source` | "0" | `INI_ALL` | |
| `report_memleaks` | "1" | `INI_ALL` | 8.5.0에서 deprecated |
| `track_errors` | "0" | `INI_ALL` | 7.2.0에서 deprecated, 8.0.0에서 제거 |
| `html_errors` | "1" | `INI_ALL` | |
| `xmlrpc_errors` | "0" | `INI_SYSTEM` | |
| `xmlrpc_error_number` | "0" | `INI_ALL` | |
| `docref_root` | "" | `INI_ALL` | |
| `docref_ext` | "" | `INI_ALL` | |
| `error_prepend_string` | NULL | `INI_ALL` | |
| `error_append_string` | NULL | `INI_ALL` | |
| `error_log` | NULL | `INI_ALL` | |

- 5.6/7.0에 없는 지시자: `fatal_error_backtraces`(8.5+), `error_log_mode`(8.2+), `syslog.facility`·`syslog.filter`·`syslog.ident`(7.3+)
- `error_reporting` (int)
  - 에러 보고 수준 설정
  - 비트 필드를 나타내는 정수 또는 이름 있는 상수
  - 런타임에는 `error_reporting()` 함수로 설정
  - 기본값
    - 8.0.0부터: `E_ALL`
    - 8.0.0 이전(5.6/7.0): `E_ALL & ~E_NOTICE & ~E_STRICT & ~E_DEPRECATED` → `E_NOTICE`, `E_STRICT`, `E_DEPRECATED` 수준은 표시되지 않음
  - 참고: PHP 밖(예: `httpd.conf`)에서는 상수가 의미가 없으므로 int 값을 써야 함
    - 에러 수준이 계속 추가되어 `E_ALL`의 최대값도 바뀔 수 있음
    - `E_ALL` 대신 `2147483647` 같은 큰 숫자를 쓰면 앞으로 추가될 모든 비트 필드까지 포함 가능
  - 주의(7.0): 7.0에서 모든 `E_STRICT` 경고가 다른 수준(`E_DEPRECATED`, `E_NOTICE`, `E_WARNING` 등)으로 재분류됨 → 5.6에서 보이지 않던 경고가 새로 보일 수 있음
- `display_errors` (string)
  - 에러를 출력의 일부로 화면에 표시할지, 사용자에게 숨길지 결정
  - `Off`: 에러를 표시하지 않음
  - `On` 또는 `stdout`: stdout으로 표시(기본값)
  - `stderr`: stderr로 표시(CLI, phpdbg, CGI SAPI에서만 유효)
  - 번들된 `php.ini-development`는 `On`, `php.ini-production`은 `Off`
  - 참고: 개발 지원용 기능이며 운영 시스템(인터넷에 연결된 시스템 등)에서는 절대 쓰면 안 됨
  - 참고: 런타임에 `ini_set()`으로 설정할 수는 있지만 스크립트에 fatal error가 있으면 효과가 없음 → 원하는 런타임 동작이 실행되지 않기 때문
- `display_startup_errors` (bool)
  - `display_errors`가 켜져 있어도 PHP 시작 과정에서 발생한 에러는 표시되지 않음
  - 디버깅 외에는 끄는 것을 강력히 권장
- `log_errors` (bool)
  - 스크립트 에러 메시지를 서버 에러 로그 또는 `error_log`에 기록할지 여부
  - 서버마다 동작이 다름
  - 참고: 운영 웹사이트에서는 에러 표시 대신 에러 로깅을 강력히 권장
- `log_errors_max_len` (int)
  - `log_errors`의 최대 길이(바이트)
  - `error_log`에는 소스 정보가 추가됨
  - 기본값 1024, 0이면 최대 길이 제한 없음
  - 기록되는 에러, 표시되는 에러, `$php_errormsg`에 적용되며 `error_log()` 같은 명시적 함수 호출에는 적용되지 않음
  - 5.6/7.0에서는 유효함
- `ignore_repeated_errors` (bool)
  - 반복되는 메시지를 기록하지 않음
  - `ignore_repeated_source`가 true가 아니면 같은 파일, 같은 줄에서 반복되어야 함
- `ignore_repeated_source` (bool)
  - 반복 메시지를 무시할 때 소스를 고려하지 않음
  - 켜면 다른 파일이나 줄에서 나온 같은 메시지도 기록하지 않음
- `report_memleaks` (bool)
  - 켜면(기본값) Zend 메모리 매니저가 감지한 메모리 누수 보고서를 표시
  - 디버그 빌드이고 `error_reporting`에 `E_WARNING`이 포함될 때만 효과가 있음
- `track_errors` (bool)
  - 켜면 마지막 에러 메시지가 항상 `$php_errormsg` 변수에 들어 있음
  - 5.6/7.0에서는 사용 가능, 7.2에서 deprecated → 대신 `error_get_last()` 사용 권장
- `html_errors` (bool)
  - 켜면 에러 메시지에 HTML 태그 포함
  - 에러나 함수를 설명하는 페이지로 이동하는 클릭 가능한 메시지 생성(`docref_root`, `docref_ext` 영향)
  - 끄면 일반 텍스트
- `xmlrpc_errors` (bool)
  - 켜면 일반 에러 보고를 끄고 XML-RPC 에러 메시지 형식으로 출력
- `xmlrpc_error_number` (int)
  - XML-RPC faultCode 요소의 값
- `docref_root` (string)
  - 에러 메시지에 포함되는 레퍼런스 페이지의 기준 URL
  - 로컬 매뉴얼 사본이 `/manual/`에 있다면 `docref_root=/manual/`, 확장자는 `docref_ext=.html`
  - 대부분 슬래시(`/`)로 끝나는 값을 씀
  - 참고: 개발 지원용 기능이며 운영 시스템에서는 쓰면 안 됨
- `docref_ext` (string)
  - `docref_root` 참고
  - 값은 반드시 점(`.`)으로 시작해야 함
- `error_prepend_string` (string)
  - 에러 메시지 앞에 출력할 문자열
  - 화면에 표시할 때만 사용, 주 용도는 HTML 마크업 추가
- `error_append_string` (string)
  - 에러 메시지 뒤에 출력할 문자열
- `error_log` (string)
  - 스크립트 에러를 기록할 파일 이름
  - 웹 서버 사용자가 쓸 수 있어야 함
  - 특수 값 `syslog`이면 시스템 로거로 보냄
    - Unix: syslog(3), Windows: 이벤트 로그
  - 설정하지 않으면 SAPI 에러 로거로 보냄
    - 예: Apache의 에러 로그, CLI의 stderr

### 운영/개발 설정 예시

- 매뉴얼 설명을 바탕으로 한 일반적인 조합

```ini
; 개발
error_reporting = E_ALL
display_errors = On
display_startup_errors = On
log_errors = On

; 운영
error_reporting = E_ALL & ~E_DEPRECATED & ~E_STRICT
display_errors = Off
display_startup_errors = Off
log_errors = On
error_log = /var/log/php/error.log
```

## PHP 옵션/정보 설정

> 원문: https://www.php.net/manual/en/info.configuration.php

- `max_execution_time` 등은 PHP Options/Info 확장 페이지에 있음

| 이름 | 기본값 | 변경 가능 범위 | 변경 이력 |
| --- | --- | --- | --- |
| `assert.active` | "1" | `INI_ALL` | 8.3.0에서 deprecated |
| `assert.bail` | "0" | `INI_ALL` | 8.3.0에서 deprecated |
| `assert.warning` | "1" | `INI_ALL` | 8.3.0에서 deprecated |
| `assert.callback` | NULL | `INI_ALL` | 8.3.0에서 deprecated |
| `assert.quiet_eval` | "0" | `INI_ALL` | 8.0.0에서 제거 |
| `assert.exception` | "1" | `INI_ALL` | 8.0.0 이전 기본값 "0" |
| `enable_dl` | "1" | `INI_SYSTEM` | deprecated |
| `max_execution_time` | "30" | `INI_ALL` | |
| `max_input_time` | "-1" | `INI_PERDIR` | |
| `max_input_nesting_level` | "64" | `INI_PERDIR` | |
| `max_input_vars` | 1000 | `INI_PERDIR` | |
| `zend.enable_gc` | "1" | `INI_ALL` | |

- 참고: `assert.exception`은 PHP 7.0.0에서 추가됨(5.6에는 없음)
- `max_execution_time` (int)
  - 스크립트가 파서에 의해 종료되기 전까지 실행할 수 있는 최대 시간(초)
  - 잘못 작성된 스크립트가 서버를 붙잡아 두는 것을 방지
  - 기본값 30
  - 커맨드 라인에서 실행하면 기본값 0(무제한)
  - Windows가 아닌 시스템에서는 시스템 호출, 스트림 작업 등의 시간이 포함되지 않음 → 자세한 내용은 `set_time_limit()` 참고
  - 기본 `setitimer(ITIMER_PROF)` 기반 추적은 CPU 시간을 측정함
    - `--enable-zend-max-execution-timers`(8.x ZTS 빌드 기본)로 컴파일하면 경과 시간 기준
  - 웹 서버 자체의 타임아웃 설정도 PHP 실행을 중단시킬 수 있음
    - Apache의 `Timeout` 지시자, IIS의 CGI timeout 함수 등(둘 다 기본 300초)
- `max_input_time` (int)
  - POST, GET 같은 입력 데이터를 파싱하는 데 허용되는 최대 시간(초)
  - PHP가 서버에서 호출된 시점부터 실행이 시작될 때까지
  - 기본값 -1이면 `max_execution_time`을 사용
  - 0이면 무제한
- `max_input_nesting_level` (int)
  - 입력 변수(`$_GET`, `$_POST` 등)의 최대 중첩 깊이
- `max_input_vars` (int)
  - 받을 수 있는 입력 변수 개수(`$_GET`, `$_POST`, `$_COOKIE`에 각각 따로 적용)
  - 해시 충돌을 이용한 서비스 거부 공격 가능성을 줄여줌
  - 초과하면 `E_WARNING`이 발생하고 나머지 입력 변수는 잘려 나감
- `enable_dl` (bool)
  - `dl()`로 PHP 확장을 동적 로딩하는 기능을 켜고 끔
  - 끄는 주된 이유는 보안: 동적 로딩으로 open_basedir 제한을 모두 무시할 수 있음

## 날짜/시간 설정

> 원문: https://www.php.net/manual/en/datetime.configuration.php

| 이름 | 기본값 | 변경 가능 범위 | 변경 이력 |
| --- | --- | --- | --- |
| `date.default_latitude` | "31.7667" | `INI_ALL` | |
| `date.default_longitude` | "35.2333" | `INI_ALL` | |
| `date.sunrise_zenith` | "90.833333" | `INI_ALL` | 8.0.0 이전 기본값 "90.583333" |
| `date.sunset_zenith` | "90.833333" | `INI_ALL` | 8.0.0 이전 기본값 "90.583333" |
| `date.timezone` | "UTC" | `INI_ALL` | 8.2부터 잘못된 값이나 빈 문자열이면 경고 |

- `date.timezone` (string)
  - 모든 날짜/시간 함수가 쓰는 기본 시간대
  - 시간대를 명시하지 않았을 때 적용 우선순위(`date_default_timezone_get()` 페이지)
    - `date_default_timezone_set()`으로 설정한 시간대
    - `date.timezone` ini 옵션
    - 둘 다 없으면 UTC
  - 지원 시간대 목록은 List of Supported Timezones 참고(예: `Asia/Seoul`)
  - 5.6/7.0 차이(migration70.other-changes 기준)
    - 5.6: `date.timezone`을 설정하지 않고 날짜/시간 함수를 쓰면 경고 발생
    - 7.0: 이 경고가 제거됨(기본값은 여전히 UTC)
- 위도/경도/zenith 네 옵션은 `date_sunrise()`, `date_sunset()`에서만 사용됨

## php.ini 지시자 목록

> 원문: https://www.php.net/manual/en/ini.list.php

- 모든 php.ini 지시자를 이름, 기본값, 변경 가능 범위, 변경 이력과 함께 나열한 부록
- 각 지시자는 해당 확장/코어 문서로 연결됨
- 특정 지시자의 `INI_*` 모드를 확인할 때 참조용으로 사용

## 기본 문법

> 원문: https://www.php.net/manual/en/language.basic-syntax.php

- 하위 페이지
  - PHP 태그
  - HTML에서 빠져나오기(Escaping from HTML)
  - 명령 구분(Instruction separation)
  - 주석

## PHP 태그

> 원문: https://www.php.net/manual/en/language.basic-syntax.phptags.php

- PHP는 파일을 처리할 때 여는 태그 `<?php`와 닫는 태그 `?>`를 인식해 PHP 코드 실행 범위를 정함
- 태그 바깥 내용은 PHP 파서가 무시함 → 다양한 종류의 문서에 PHP를 자연스럽게 삽입할 수 있음
- `<?php` 뒤에는 공백 문자(스페이스, 탭, 줄바꿈)가 반드시 와야 함
  - 토큰을 올바르게 구분하기 위함
  - 생략하면 문법 에러
- 단축 echo 태그 `<?=`
  - `<?php echo`의 축약형

```php
1.  <?php echo 'if you want to serve PHP code in XHTML or XML documents,
                use these tags'; ?>

2.  You can use the short echo tag to <?= 'print this string' ?>.
    It's equivalent to <?php echo 'print this string' ?>.

3.  <? echo 'this code is within short tags, but will only work '.
            'if short_open_tag is enabled'; ?>
```

- 짧은 태그(위 예시의 세 번째 줄)
  - 기본으로 사용 가능
  - php.ini의 `short_open_tag` 지시자로 끌 수 있음
  - `--disable-short-tags` 설정으로 빌드하면 기본으로 비활성화됨
- 참고: 짧은 태그는 비활성화될 수 있으므로 호환성을 위해 일반 태그(`<?php ?>`, `<?= ?>`)만 쓰는 것을 권장
- 참고: `<?=`는 PHP 5.4.0부터 `short_open_tag` 설정과 관계없이 항상 사용 가능
- 파일이 PHP 코드로 끝나면 파일 끝의 닫는 태그를 생략하는 것이 좋음
  - 닫는 태그 뒤에 실수로 공백이나 줄바꿈이 추가되는 것을 방지
  - 그런 공백은 의도하지 않은 출력이 되어 원치 않는 효과(헤더 전송 이후 출력 등)를 일으킬 수 있음

```php
<?php
echo "Hello world\n";

// ... more code

echo "Last statement\n";

// the script ends here with no PHP closing tag
```

### 7.0에서 제거된 태그

> 원문: https://www.php.net/manual/en/migration70.incompatible.php

- 주의(7.0): ASP 태그와 script 태그 지원이 제거됨

| 여는 태그 | 닫는 태그 |
| --- | --- |
| `<%` | `%>` |
| `<%=` | `%>` |
| `<script language="php">` | `</script>` |

- 5.6: `asp_tags` ini 설정을 켜면 `<% %>` 사용 가능, `<script language="php">`는 항상 사용 가능
- 7.0: 둘 다 제거되어 일반 텍스트로 출력됨, `asp_tags` ini 지시자도 제거됨

## HTML에서 빠져나오기

> 원문: https://www.php.net/manual/en/language.basic-syntax.phpmode.php

- 여는 태그와 닫는 태그 쌍 바깥의 모든 것은 PHP 파서가 무시함
  - PHP 파일이 혼합된 콘텐츠를 가질 수 있음
  - HTML 문서에 PHP를 삽입해 템플릿 등을 만들 수 있음

```php
<p>This is going to be ignored by PHP and displayed by the browser.</p>
<?php echo 'While this is going to be parsed.'; ?>
<p>This will also be ignored by PHP and displayed by the browser.</p>
```

- 동작 방식
  - PHP 인터프리터가 닫는 태그 `?>`를 만나면 다음 여는 태그를 만날 때까지 발견한 내용을 그대로 출력함
    - 단, 바로 뒤따르는 줄바꿈 하나는 제외(명령 구분 섹션 참고)
  - 조건문 중간이라면 인터프리터가 조건 결과를 먼저 판단한 뒤 무엇을 건너뛸지 결정함

### 조건을 이용한 고급 escaping

```php
<?php if (true): ?>
  This will show if the expression is true.
<?php else: ?>
  Otherwise this will show.
<?php endif; ?>
```

- PHP는 조건을 만족하지 않는 블록을 건너뜀
  - PHP 여는/닫는 태그 바깥에 있어도 조건에 따라 건너뜀
  - 조건을 만족하지 않는 조건 블록 안의 내용은 인터프리터가 뛰어넘기 때문
- 큰 텍스트 블록을 출력할 때는 `echo`나 `print`로 텍스트 전체를 보내는 것보다 PHP 파싱 모드를 빠져나오는 편이 일반적으로 더 효율적임
- 참고: PHP를 XML이나 XHTML 안에 삽입할 때는 표준을 지키기 위해 일반 `<?php ?>` 태그를 써야 함

## 명령 구분

> 원문: https://www.php.net/manual/en/language.basic-syntax.instruction-separation.php

- C나 Perl처럼 PHP도 각 문장 끝에 세미콜론으로 명령을 종료해야 함
- PHP 코드 블록의 닫는 태그는 세미콜론을 자동으로 포함함
  - PHP 블록의 마지막 줄에는 세미콜론이 필요 없음
- 블록의 닫는 태그는 바로 뒤따르는 줄바꿈이 있으면 그것까지 포함함

```php
<?php echo "Some text"; ?>
No newline
<?= "But newline now" ?>
```

- 출력

```text
Some textNo newline
But newline now
```

- 해석
  - 첫 줄의 `?>` 뒤 줄바꿈이 닫는 태그에 흡수되어 "Some text"와 "No newline"이 붙어서 출력됨

### PHP 파서에 들어가고 나오는 예

```php
<?php
    echo "This is a test\n";
?>

<?php echo "This is a test\n" ?>

<?php echo "We omitted the last closing tag\n";
```

- 두 번째 블록: 닫는 태그가 세미콜론 역할을 하므로 세미콜론 생략 가능
- 세 번째 블록: 파일 끝이므로 닫는 태그 생략
- 참고: 파일 끝 PHP 블록의 닫는 태그는 선택 사항
  - `include`나 `require`를 쓸 때 생략하면 파일 끝에 원치 않는 공백이 생기지 않음
  - 나중에 응답 헤더를 추가할 수 있음
  - 출력 버퍼링을 쓸 때 include된 파일이 만든 부분 끝에 원치 않는 공백이 붙지 않음

## 주석

> 원문: https://www.php.net/manual/en/language.basic-syntax.comments.php

- PHP는 'C', 'C++', Unix 셸 스타일(Perl 스타일) 주석을 지원함

```php
<?php
    echo "This is a test\n"; // This is a one-line c++ style comment
    /* This is a multi line comment
       yet another line of comment */
    echo "This is yet another test\n";
    echo "One Final Test\n"; # This is a one-line shell-style comment
?>
```

| 스타일 | 문법 | 범위 |
| --- | --- | --- |
| C++ 스타일 | `// ...` | 줄 끝 또는 PHP 블록 끝까지 |
| 셸 스타일 | `# ...` | 줄 끝 또는 PHP 블록 끝까지 |
| C 스타일 | `/* ... */` | 처음 만나는 `*/`까지 |

### 한 줄 주석과 닫는 태그

- "한 줄" 주석은 줄 끝 또는 현재 PHP 코드 블록 끝 중 먼저 오는 곳까지만 주석 처리함
- 즉 `// ... ?>` 또는 `# ... ?>` 뒤의 HTML 코드는 출력됨
  - `?>`는 PHP 모드를 빠져나와 HTML 모드로 돌아가며, `//`나 `#`는 이에 영향을 줄 수 없음

```php
<h1>This is an <?php # echo 'simple';?> example</h1>
<p>The header above will say 'This is an  example'.</p>
```

### C 스타일 주석 중첩 금지

- 'C' 스타일 주석은 처음 만나는 `*/`에서 끝남
- 'C' 스타일 주석을 중첩하지 말 것
  - 큰 코드 블록을 주석 처리할 때 이런 실수를 하기 쉬움

```php
<?php
 /*
    echo 'This is a test'; /* This comment will cause a problem */
 */
?>
```

- 해석
  - 안쪽 `*/`에서 주석이 끝나므로 바깥 `*/`가 코드로 남아 문법 에러가 발생함

### 버전 메모

- 8.0+: `#[`로 시작하는 줄은 attribute 문법으로 해석됨
  - 5.6/7.0에서는 `#[...]`가 단순 셸 스타일 주석임
  - 반대로 7.x 코드에서 `#[`로 시작하는 주석을 써 두었다면 8.0 이전 시 문제가 될 수 있음
