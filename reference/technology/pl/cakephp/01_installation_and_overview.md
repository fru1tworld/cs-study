# CakePHP 2.x 설치와 개요

## Cookbook 소개

> 원문: https://book.cakephp.org/2/en/index.html

- CakePHP 2.x는 지원 종료(unsupported) 버전임 → 최신 안정 버전 문서는 https://book.cakephp.org/ 참고
- Cookbook은 공개적으로 개발되고 커뮤니티가 편집하는 문서 프로젝트임
  - 각 페이지 우측 상단 "Improve this Doc" 버튼 → 해당 페이지의 GitHub 온라인 편집기로 이동
- PDF, EPUB 형태로도 제공됨
  - 원본 소스: https://github.com/cakephp/docs (2.x 브랜치)

### 시작하기 안내

- Build a Blog: [블로그 튜토리얼](https://book.cakephp.org/2/en/tutorials-and-examples/blog/blog.html)로 기본기를 익히며 간단한 블로그 제작
- Conventions: 전형적인 CakePHP 요청 흐름과 CakePHP를 움직이는 컨벤션 학습
- Controllers: 요청을 처리하고, 클라이언트에 보낼 응답을 조율·준비함
- Views: 프레젠테이션 계층. 모델에서 가져온 데이터를 클라이언트가 요청한 출력 형식으로 변환함
- Models: 애플리케이션의 핵심. 데이터의 검증(validation), 저장, 조회를 담당함

## 설치

> 원문: https://book.cakephp.org/2/en/installation.html

- CakePHP 설치는 빠르고 간단함 → 최소 요건은 웹 서버와 CakePHP 사본뿐임
- 문서는 주로 Apache 기준으로 설명함(가장 널리 쓰이므로)
  - lighttpd, Microsoft IIS 등 다양한 웹 서버에서도 구성 가능

### 요구 사항

- HTTP 서버. 예: Apache
  - mod_rewrite를 권장하지만 필수는 아님
- PHP 5.3.0 이상
  - CakePHP 2.6 이하는 PHP 5.2.8 이상 지원
  - CakePHP 2.8.0 이상에서 PHP 7 지원 → 2.5.2는 PHP 7 미지원
  - PHP 7.1 초과 버전을 쓰려면 PECL로 mcrypt를 설치해야 할 수 있음 → [Security](https://book.cakephp.org/2/en/core-utility-libraries/security.html) 참고
- 데이터베이스 엔진은 기술적으로 필수는 아니지만 대부분의 애플리케이션에서 사용함
- 지원 데이터베이스 엔진
  - MySQL (4 이상)
  - PostgreSQL
  - Microsoft SQL Server
  - SQLite

- 참고: 모든 내장 드라이버는 PDO가 필요함 → 해당 PDO 확장이 설치되어 있는지 확인해야 함

- 경고
  - CakePHP 2.x는 EOL(지원 종료) 상태이며 유지보수 모드임(치명적 버그 수정만 진행)
  - 따라서 PHP 7.1+에서 추가된 기능은 잘 지원되지 않음
  - deprecation 경고를 꺼야 할 가능성이 높음: `E_ALL & ~E_DEPRECATED & ~E_USER_DEPRECATED`
  - PHP 5.6 이상 사용을 권장함 → 그보다 이전 PHP 버전은 EOL이며 보안 위험이 큼

### 라이선스

- MIT 라이선스
  - 저작권 고지를 유지하는 조건으로 소스 코드를 자유롭게 수정·배포·재게시 가능
  - 상업용 또는 비공개(closed source) 애플리케이션에 포함해도 됨

### CakePHP 다운로드

- 새 CakePHP 사본을 얻는 방법은 크게 두 가지
  - 메인 웹사이트에서 압축 파일(zip/tar.gz/tar.bz2) 다운로드
  - git 저장소에서 체크아웃
- 최신 메이저 릴리스: https://cakephp.org 의 "Download" 링크
- 모든 릴리스는 [GitHub](https://github.com/cakephp/cakephp)에 호스팅됨
  - 릴리스 목록: [GitHub tags](https://github.com/cakephp/cakephp/tags)
- 버그 수정과 최신 개선 사항이 반영된 코드를 원하면 저장소를 클론함

```
git clone -b 2.x git://github.com/cakephp/cakephp.git
```

### 권한

- CakePHP는 `app/tmp` 디렉터리를 여러 작업에 사용함
  - 예: 모델 description(스키마 캐시), 캐시된 뷰, 세션 정보
- `app/tmp`와 모든 하위 디렉터리를 웹 서버 사용자가 쓸 수 있어야 함
- 흔한 문제: `app/tmp`는 웹 서버 사용자와 커맨드라인 사용자 양쪽 모두 쓸 수 있어야 함
  - UNIX에서 웹 서버 사용자와 CLI 사용자가 다르면 프로젝트에서 아래 명령을 한 번 실행해 권한을 맞춤

```text
HTTPDUSER=`ps aux | grep -E '[a]pache|[h]ttpd|[_]www|[w]ww-data|[n]ginx' | grep -v root | head -1 | cut -d\  -f1`
setfacl -R -m u:${HTTPDUSER}:rwx app/tmp
setfacl -R -d -m u:${HTTPDUSER}:rwx app/tmp
```

### 설정(Setup) 유형

- 웹 서버의 document root에 그냥 넣는 단순한 방식부터 유연하고 복잡한 방식까지 가능함
- 세 가지 주요 설치 유형
  - Development: 시작이 쉬움. URL에 CakePHP 설치 디렉터리 이름이 포함됨. 보안이 약함
  - Production: 웹 서버의 document root를 설정할 수 있어야 함. 깔끔한 URL, 높은 보안
  - Advanced: 약간의 설정으로 CakePHP 핵심 디렉터리를 파일시스템의 다른 위치에 둘 수 있음. 하나의 CakePHP 코어 라이브러리 폴더를 여러 애플리케이션이 공유하는 것도 가능

### Development 설치

- 가장 빠르게 CakePHP를 설정하는 방법
- 예시: `http://www.example.com/cake_2_0/` 에서 접근 가능하게 설치, document root는 `/var/www/html`로 가정
- 절차
  - CakePHP 압축 파일을 `/var/www/html`에 풂
  - 다운로드한 릴리스 이름의 폴더(예: `cake_2.0.0`)가 생김 → `cake_2_0`으로 이름 변경
- 파일시스템 구성

```
/var/www/html/
    cake_2_0/
        app/
        lib/
        plugins/
        vendors/
        .htaccess
        index.php
        README
```

- 웹 서버가 올바르게 설정되어 있다면 `http://www.example.com/cake_2_0/` 에서 애플리케이션에 접근 가능함

#### 하나의 CakePHP 체크아웃을 여러 애플리케이션에서 사용

- 여러 애플리케이션을 개발할 때 같은 CakePHP 코어 체크아웃을 공유하는 것이 합리적인 경우가 많음
- 가장 쉬운 방법은 PHP의 `include_path` 사용
- 1\. CakePHP를 디렉터리에 클론 (예: `/home/mark/projects`)

```
git clone -b 2.x git://github.com/cakephp/cakephp.git /home/mark/projects/cakephp
```

- git을 쓰지 않으려면 zipball을 받아도 되고 이후 단계는 동일함
- 2\. `php.ini` 위치를 찾아 수정
  - \*nix에서는 보통 `/etc/php.ini`
  - `php -i` 실행 후 'Loaded Configuration File' 항목으로 실제 위치 확인 가능
  - `include_path`에 `/home/mark/projects/cakephp/lib` 추가

```text
include_path = .:/home/mark/projects/cakephp/lib:/usr/local/php/lib/php
```

- 3\. 웹 서버 재시작 후 `phpinfo()`에 변경 사항이 반영되었는지 확인
- 참고: Windows에서는 include path 구분자로 `:` 대신 `;`를 사용함
- `include_path` 설정을 마치면 애플리케이션이 CakePHP를 자동으로 찾을 수 있음

### Production 설치

- 더 유연한 설정 방식 → 도메인 전체가 하나의 CakePHP 애플리케이션으로 동작함
- 예시: 파일시스템 어디든 설치하고 `http://www.example.com` 에서 접근 가능하게 함
- Apache에서는 `DocumentRoot`를 변경할 권한이 필요할 수 있음
- CakePHP 압축 파일을 원하는 디렉터리(예: `/cake_install`)에 풂

```text
/cake_install/
    app/
        webroot/ (this directory is set as the ``DocumentRoot``
         directive)
    lib/
    plugins/
    vendors/
    .htaccess
    index.php
    README
```

- Apache 사용 시 해당 도메인의 `DocumentRoot`를 다음과 같이 설정함

```
DocumentRoot /cake_install/app/webroot
```

- 웹 서버가 올바르게 설정되어 있다면 `http://www.example.com` 에서 애플리케이션에 접근 가능함

### 실행해 보기 (Fire It Up)

- 설치 방식에 따라 브라우저에서 `http://example.com/` 또는 `http://www.example.com/cake_2_0/` 접속
- CakePHP 기본 홈 화면과 현재 데이터베이스 연결 상태 메시지가 표시됨
- PHP에서 timezone 관련 에러가 나면 `app/Config/core.php`에서 다음 줄의 주석을 해제함

```text
/**
 * Uncomment this line and correct your server timezone to fix
 * any date & time related errors.
 */
    date_default_timezone_set('UTC');
```

## 고급 설치

> 원문: https://book.cakephp.org/2/en/installation/advanced-installation.html

### PEAR 인스톨러로 설치

- CakePHP는 PEAR 패키지를 배포함 → PEAR 인스톨러로 설치 가능
- PEAR로 설치하면 여러 애플리케이션 간 CakePHP 라이브러리 공유가 쉬워짐

```
pear channel-discover pear.cakephp.org
pear install cakephp/CakePHP
```

- 참고: 일부 시스템에서는 PEAR로 라이브러리를 설치할 때 `sudo`가 필요함
- PEAR가 올바르게 설정되어 있다면 설치 후 `cake` 명령으로 새 애플리케이션 생성 가능
- CakePHP가 PHP의 `include_path`에 위치하므로 추가 변경은 필요 없음

### Composer로 설치

- 시작 전 PHP 버전 확인

```bash
php -v
```

- 최소 PHP 5.3.0(CLI) 이상 필요
- 웹 서버의 PHP 버전도 5.3.0 이상이어야 하며, CLI PHP 버전과 같은 것이 가장 좋음

#### Composer 설치

- Composer는 PHP 5.3+용 의존성 관리 도구
  - PEAR 인스톨러의 여러 문제를 해결하고, 여러 버전의 라이브러리 관리를 단순화함
- [Packagist](https://packagist.org/)는 Composer로 설치 가능한 패키지의 주 저장소
  - CakePHP도 Packagist에 릴리스를 배포함 → [Composer](https://getcomposer.org)로 설치 가능
- Linux, Mac OS X
  - 1\. [Composer 공식 문서](https://getcomposer.org/download/)의 설치 스크립트를 실행하고 안내를 따름
  - 2\. `composer.phar`를 PATH에 포함된 디렉터리로 이동

    ```
    mv composer.phar /usr/local/bin/composer
    ```

- Windows
  - Composer의 Windows 인스톨러를 [여기](https://github.com/composer/windows-setup/releases/)서 다운로드
  - 추가 안내는 [README](https://github.com/composer/windows-setup) 참고

#### CakePHP 프로젝트 생성

- CakePHP 설치 전에 `composer.json` 파일을 준비함

```json
{
    "name": "example-app",
    "require": {
        "cakephp/cakephp": "2.10.*"
    },
    "config": {
        "vendor-dir": "Vendor/"
    }
}
```

- 이 JSON을 프로젝트의 APP 디렉터리에 `composer.json`으로 저장함
  - 레거시 서비스처럼 2.5.2에 고정하려면 `"cakephp/cakephp"` 버전 제약을 해당 버전에 맞게 지정해야 함
- `composer.phar`를 프로젝트로 다운로드한 뒤, `composer.json`이 있는 디렉터리에서 실행

```bash
$ php composer.phar install
```

- Composer 실행이 끝나면 다음과 같은 구조가 됨

```
example-app/
    composer.phar
    composer.json
    Vendor/
        bin/
        autoload.php
        composer/
        cakephp/
```

- 나머지 애플리케이션 골격(skeleton) 생성

```bash
$ Vendor/bin/cake bake project <path to project>
```

- 기본적으로 `bake`는 `CAKE_CORE_INCLUDE_PATH`를 하드코딩함
  - 이식성을 높이려면 `webroot/index.php`에서 `CAKE_CORE_INCLUDE_PATH`를 상대 경로로 바꿈

```text
define(
    'CAKE_CORE_INCLUDE_PATH',
    ROOT . DS . APP_DIR . DS . 'Vendor' . DS . 'cakephp' . DS . 'cakephp' . DS . 'lib'
);
```

- 참고: 단위 테스트를 작성할 계획이면 `webroot/test.php`에도 같은 변경이 필요함
- Composer로 다른 라이브러리도 설치한다면 autoloader 설정이 필요하고, Composer autoloader의 문제를 우회해야 함
  - `Config/bootstrap.php`에 다음 코드를 추가

```text
// Load Composer autoload.
require APP . 'Vendor/autoload.php';

// Remove and re-prepend CakePHP's autoloader as Composer thinks it is the
// most important.
// See: http://goo.gl/kKVJO7
spl_autoload_unregister(array('App', 'load'));
spl_autoload_register(array('App', 'load'), true, true);
```

- 이후 Composer로 설치된 CakePHP 애플리케이션이 동작함
- `composer.json`과 `composer.lock` 파일은 다른 소스 코드와 함께 보관해야 함

### 여러 애플리케이션에서 CakePHP 라이브러리 공유

- CakePHP 디렉터리를 파일시스템의 서로 다른 위치에 두고 싶은 경우가 있음
  - 공유 호스팅 제약, 또는 여러 앱이 같은 CakePHP 라이브러리를 공유하려는 경우
- CakePHP 애플리케이션의 세 가지 주요 부분
  - 1\. CakePHP 코어 라이브러리: `/lib/Cake`
  - 2\. 애플리케이션 코드: `/app`
  - 3\. 애플리케이션 webroot: 보통 `/app/webroot`
- 각 디렉터리는 파일시스템 어디에나 둘 수 있음
  - 단, webroot는 웹 서버가 접근할 수 있어야 함
  - webroot 폴더를 app 폴더 밖으로 옮기는 것도 가능함(위치를 CakePHP에 알려주면 됨)
- 수정해야 하는 파일
  - `/app/webroot/index.php`
  - `/app/webroot/test.php` ([Testing](https://book.cakephp.org/2/en/development/testing.html) 기능 사용 시)
- 수정해야 하는 상수 세 가지
  - `ROOT`: app 폴더를 포함하는 디렉터리의 경로
  - `APP_DIR`: app 폴더의 (base)name
  - `CAKE_CORE_INCLUDE_PATH`: CakePHP 라이브러리 폴더의 경로

#### 예시

- 구성 목표
  - CakePHP 코어 라이브러리: `/usr/lib/cake`
  - 애플리케이션 webroot: `/var/www/mysite/`
  - 애플리케이션 app 디렉터리: `/home/me/myapp`
- 이 경우 `webroot/index.php`(이 예시에서는 `/var/www/mysite/index.php`)를 다음과 같이 수정함

```text
// /app/webroot/index.php (partial, comments removed)

if (!defined('ROOT')) {
    define('ROOT', DS . 'home' . DS . 'me');
}

if (!defined('APP_DIR')) {
    define ('APP_DIR', 'myapp');
}

if (!defined('CAKE_CORE_INCLUDE_PATH')) {
    define('CAKE_CORE_INCLUDE_PATH', DS . 'usr' . DS . 'lib');
}
```

- 파일 경로 구분자로 슬래시 대신 `DS` 상수 사용을 권장함
  - 잘못된 구분자로 인한 파일 누락 에러를 막고 코드 이식성을 높임

### Apache와 mod_rewrite (.htaccess)

- 이 섹션은 [URL Rewriting](https://book.cakephp.org/2/en/installation/url-rewriting.html)으로 이동됨 → 아래 "URL Rewriting" 참고

## URL Rewriting

> 원문: https://book.cakephp.org/2/en/installation/url-rewriting.html

### Apache와 mod_rewrite (.htaccess)

- CakePHP는 기본적으로 mod_rewrite와 함께 동작하도록 만들어졌고 대개 잘 동작함
- 그래도 일부 사용자가 설정에 어려움을 겪으므로 시도해 볼 사항을 정리함
- 먼저 `httpd.conf` 확인
  - 사용자/사이트별 httpd.conf가 아니라 시스템 httpd.conf를 수정하고 있는지 확인
  - 배포판과 Apache 버전에 따라 파일이 다를 수 있음 → https://wiki.apache.org/httpd/DistrosDefaultLayout 참고

#### 1. .htaccess override 허용

- 올바른 DocumentRoot에 대해 `AllowOverride`가 `All`로 설정되어 있어야 함

```text
# Each directory to which Apache has access can be configured with respect
# to which services and features are allowed and/or disabled in that
# directory (and its subdirectories).
#
# First, we configure the "default" to be a very restrictive set of
# features.
#
<Directory />
    Options FollowSymLinks
    AllowOverride All
#    Order deny,allow
#    Deny from all
</Directory>
```

- Apache 2.4 이상에서는 `httpd.conf` 또는 가상 호스트 설정을 다음처럼 수정해야 함

```html
<Directory /var/www/>
     Options FollowSymLinks
     AllowOverride All
     Require all granted
</Directory>
```

#### 2. mod_rewrite 로딩 확인

```
LoadModule rewrite_module libexec/apache2/mod_rewrite.so
```

- 많은 시스템에서 기본적으로 주석 처리되어 있음 → 앞의 `#`만 지우면 됨
- 변경 후 Apache를 재시작해 설정을 적용함
- `.htaccess` 파일이 올바른 디렉터리에 실제로 있는지 확인
  - 일부 OS는 `.`으로 시작하는 파일을 숨김 파일로 취급해 복사하지 않음

#### 3. .htaccess 파일 확인

- CakePHP 사본이 사이트의 다운로드 섹션이나 Git 저장소에서 온 것이고 올바르게 압축 해제되었는지 `.htaccess` 파일로 확인함
- CakePHP 루트 디렉터리 (document로 복사되어야 하며, 모든 요청을 CakePHP 앱으로 리다이렉트함)

```html
<IfModule mod_rewrite.c>
   RewriteEngine on
   RewriteRule    ^$ app/webroot/    [L]
   RewriteRule    (.*) app/webroot/$1 [L]
</IfModule>
```

- CakePHP app 디렉터리 (bake가 애플리케이션 최상위 디렉터리로 복사함)

```html
<IfModule mod_rewrite.c>
   RewriteEngine on
   RewriteRule    ^$    webroot/    [L]
   RewriteRule    (.*) webroot/$1    [L]
</IfModule>
```

- CakePHP webroot 디렉터리 (bake가 애플리케이션 web root로 복사함)

```html
<IfModule mod_rewrite.c>
    RewriteEngine On
    RewriteCond %{REQUEST_FILENAME} !-d
    RewriteCond %{REQUEST_FILENAME} !-f
    RewriteRule ^(.*)$ index.php [QSA,L]
</IfModule>
```

- 여전히 mod_rewrite 문제가 있으면 Virtual Host 설정 수정을 시도함
  - Ubuntu: `/etc/apache2/sites-available/default` 수정(위치는 배포판마다 다름)
  - `AllowOverride None`을 `AllowOverride All`로 변경

```html
<Directory />
    Options FollowSymLinks
    AllowOverride All
</Directory>
<Directory /var/www>
    Options Indexes FollowSymLinks MultiViews
    AllowOverride All
    Order Allow,Deny
    Allow from all
</Directory>
```

- Mac OSX에서는 [virtualhostx](https://clickontyler.com/virtualhostx/) 도구로 폴더를 가리키는 Virtual Host를 만드는 방법도 있음
- 많은 호스팅 서비스(GoDaddy, 1and1)는 이미 mod_rewrite를 사용하는 사용자 디렉터리에서 웹 서버를 서비스함
  - 사용자 디렉터리(`http://example.com/~username/cakephp/`)나 이미 mod_rewrite를 쓰는 URL 구조에 설치하는 경우
  - CakePHP가 사용하는 `.htaccess` 파일들(`/.htaccess`, `/app/.htaccess`, `/app/webroot/.htaccess`)에 `RewriteBase` 구문을 추가해야 함
  - `RewriteEngine` 지시자와 같은 섹션에 추가함. webroot `.htaccess` 예시

```html
<IfModule mod_rewrite.c>
    RewriteEngine On
    RewriteBase /path/to/cake/app
    RewriteCond %{REQUEST_FILENAME} !-d
    RewriteCond %{REQUEST_FILENAME} !-f
    RewriteRule ^(.*)$ index.php [QSA,L]
</IfModule>
```

- 세부 변경 사항은 환경에 따라 다르며 CakePHP와 무관한 항목이 포함될 수 있음 → Apache 온라인 문서 참고

#### 4. (선택) 잘못된 asset 요청 차단

- 운영 환경 개선을 위해 잘못된 asset 요청이 CakePHP에서 파싱되지 않도록 webroot `.htaccess`를 수정함

```html
<IfModule mod_rewrite.c>
    RewriteEngine On
    RewriteBase /path/to/cake/app
    RewriteCond %{REQUEST_FILENAME} !-d
    RewriteCond %{REQUEST_FILENAME} !-f
    RewriteCond %{REQUEST_URI} !^/(app/webroot/)?(img|css|js)/(.*)$
    RewriteRule ^(.*)$ index.php [QSA,L]
</IfModule>
```

- 잘못된 asset 요청이 index.php로 가지 않고 웹 서버의 404 페이지가 표시됨
- 대응하는 HTML 404 페이지를 만들거나, `ErrorDocument` 지시자로 CakePHP 기본 404를 사용할 수 있음

```
ErrorDocument 404 /404-not-found
```

### nginx에서 Pretty URL

- nginx는 Apache처럼 `.htaccess`를 사용하지 않음 → site-available 설정에 rewrite 규칙을 작성해야 함
- 환경에 따라 수정이 필요하지만 최소한 PHP가 FastCGI 인스턴스로 실행되고 있어야 함

```php
server {
    listen   80;
    server_name www.example.com;
    rewrite ^(.*) http://example.com$1 permanent;
}

server {
    listen   80;
    server_name example.com;

    # root directive should be global
    root   /var/www/example.com/public/app/webroot/;
    index  index.php;

    access_log /var/www/example.com/log/access.log;
    error_log /var/www/example.com/log/error.log;

    location / {
        try_files $uri $uri/ /index.php?$args;
    }

    location ~ \.php$ {
        try_files $uri =404;
        include /etc/nginx/fastcgi_params;
        fastcgi_pass    127.0.0.1:9000;
        fastcgi_index   index.php;
        fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
    }
}
```

- root 디렉터리를 바꿀 수 없어 `example.com/subfolder/` 같은 하위 폴더에서 실행해야 한다면 각 요청에 "/webroot"를 끼워 넣어야 함

```text
location ~ ^/(subfolder)/(.*)? {
   index  index.php;

   set $new_uri /$1/webroot/$2;
   try_files $new_uri $new_uri/ /$1/index.php?$args;

   ... php handling ...
}
```

- 참고: 최근 PHP-FPM 설정은 127.0.0.1의 TCP 9000 포트 대신 php-fpm 소켓을 listen함
  - 위 설정에서 502 bad gateway 에러가 나면 `fastcgi_pass`를 소켓 경로로 바꿔봄(예: `fastcgi_pass unix:/var/run/php5-fpm.sock;`)

### IIS7에서 URL Rewrite (Windows 호스트)

- IIS7은 `.htaccess`를 기본 지원하지 않음
  - 지원을 추가하는 애드온도 있지만, htaccess 규칙을 IIS로 import해 CakePHP의 rewrite를 사용할 수도 있음
- 절차
  - 1\. [Microsoft Web Platform Installer](https://www.microsoft.com/web/downloads/platform.aspx)로 [URL Rewrite Module 2.0](https://www.iis.net/downloads/microsoft/url-rewrite)을 설치하거나 직접 다운로드([32-bit](https://www.microsoft.com/en-us/download/details.aspx?id=5747) / [64-bit](https://www.microsoft.com/en-us/download/details.aspx?id=7435))
  - 2\. CakePHP 루트 폴더에 `web.config` 파일 생성
  - 3\. 메모장 등 XML을 안전하게 다룰 수 있는 편집기로 아래 코드를 복사

```xml
<?xml version="1.0" encoding="UTF-8"?>
<configuration>
    <system.webServer>
        <rewrite>
            <rules>
                <rule name="Rewrite requests to test.php"
                  stopProcessing="true">
                    <match url="^test.php(.*)$" ignoreCase="false" />
                    <action type="Rewrite" url="app/webroot/test.php{R:1}" />
                </rule>
                <rule name="Exclude direct access to app/webroot/*"
                  stopProcessing="true">
                    <match url="^app/webroot/(.*)$" ignoreCase="false" />
                    <action type="None" />
                </rule>
                <rule name="Rewrite routed access to assets(img, css, files, js, favicon)"
                  stopProcessing="true">
                    <match url="^(img|css|files|js|favicon.ico)(.*)$" />
                    <action type="Rewrite" url="app/webroot/{R:1}{R:2}"
                      appendQueryString="false" />
                </rule>
                <rule name="Rewrite requested file/folder to index.php"
                  stopProcessing="true">
                    <match url="^(.*)$" ignoreCase="false" />
                    <action type="Rewrite" url="index.php"
                      appendQueryString="true" />
                </rule>
            </rules>
        </rewrite>
    </system.webServer>
</configuration>
```

- IIS 친화적인 rewrite 규칙으로 `web.config`를 만들면 CakePHP의 링크, CSS, JavaScript, 라우팅이 올바르게 동작함

### lighttpd에서 URL Rewriting

- lighttpd는 `.htaccess` 기능을 지원하지 않음 → `.htaccess` 파일을 모두 제거해도 됨
- lighttpd 설정에서 "mod_rewrite"를 활성화하고 다음 줄을 추가함

```text
url.rewrite-if-not-file =(
    "^([^\?]*)(\?(.+))?$" => "/index.php?url=$1&$3"
)
```

### Hiawatha용 URL rewrite 규칙

- Hiawatha에서 CakePHP를 쓰기 위해 필요한 UrlToolkit 규칙

```css
UrlToolkit {
   ToolkitID = cakephp
   RequestURI exists Return
   Match .* Rewrite /index.php
}
```

### URL rewriting을 사용하지 않거나 못 하는 경우

- [core configuration의 App.baseUrl](https://book.cakephp.org/2/en/development/configuration.html#core-configuration-baseurl) 참고

## CakePHP란 무엇이고 왜 쓰는가

> 원문: https://book.cakephp.org/2/en/cakephp-overview/what-is-cakephp-why-use-it.html

- [CakePHP](https://cakephp.org/)는 PHP용 무료·오픈 소스·RAD(rapid application development) 프레임워크임
  - 프로그래머가 웹 애플리케이션을 만들기 위한 기반 구조
  - 주요 목표: 유연성을 잃지 않으면서 구조적이고 빠르게 작업할 수 있게 하는 것
- 웹 개발의 단조로운 반복을 덜어줌
  - 시작에 필요한 도구를 모두 제공 → 개발자는 애플리케이션 고유 로직에 집중
  - 새 프로젝트마다 바퀴를 다시 발명하는 대신 CakePHP를 가져와 바로 애플리케이션 로직 작성
- 활발한 [개발 팀](https://github.com/cakephp?tab=members)과 커뮤니티 보유
  - 애플리케이션의 코어가 잘 테스트되어 있고 지속적으로 개선됨

### 주요 기능

- 활발하고 친절한 [CakePHP 공식 커뮤니티](https://book.cakephp.org/2/en/cakephp-overview/where-to-get-help.html#cakephp-official-communities)
- 유연한 [라이선스](https://en.wikipedia.org/wiki/MIT_License)
- PHP 5.2.8 이상 버전과 호환
- 데이터베이스 상호작용을 위한 통합 [CRUD](https://en.wikipedia.org/wiki/Create,_read,_update_and_delete)
- 애플리케이션 [scaffolding](https://en.wikipedia.org/wiki/Scaffold_(programming))
- 코드 생성
- [MVC](https://en.wikipedia.org/wiki/Model-view-controller) 아키텍처
- 깔끔한 사용자 정의 URL과 route를 지원하는 요청 디스패처
- 내장 [validation](https://en.wikipedia.org/wiki/Data_validation)
- 빠르고 유연한 [템플릿](https://en.wikipedia.org/wiki/Web_template_system) (PHP 문법, helper 사용)
- AJAX, JavaScript, HTML form 등을 위한 View helper
- Email, cookie, security, session, request handling Component
- 유연한 [ACL](https://en.wikipedia.org/wiki/Access_control_list)
- 데이터 sanitization
- 유연한 [캐싱](https://en.wikipedia.org/wiki/Web_cache)
- Localization
- 웹사이트의 어느 디렉터리에서든 동작하며, [Apache](https://httpd.apache.org/) 설정이 거의 또는 전혀 필요 없음

## Model-View-Controller 이해하기

> 원문: https://book.cakephp.org/2/en/cakephp-overview/understanding-model-view-controller.html

- CakePHP는 [MVC](https://en.wikipedia.org/wiki/Model-view-controller) 소프트웨어 설계 패턴을 따름
- MVC 프로그래밍은 애플리케이션을 세 가지 주요 부분으로 분리함

### Model 계층

- 애플리케이션에서 비즈니스 로직을 구현하는 부분
- 데이터를 조회하고, 애플리케이션에 의미 있는 개념으로 변환하는 책임을 짐
  - 처리, 검증, 연관(association) 등 데이터 처리와 관련된 작업 포함
- 언뜻 보면 Model 객체는 애플리케이션이 사용하는 데이터베이스와 상호작용하는 첫 번째 계층으로 볼 수 있음
  - 일반적으로는 애플리케이션을 구현하는 중심 개념을 나타냄
- 예: 소셜 네트워크
  - Model 계층이 사용자 데이터 저장, 친구 관계 저장, 사용자 사진 저장·조회, 새 친구 추천 등을 담당
  - 모델 객체: "Friend", "User", "Comment", "Photo"

### View 계층

- 모델링된 데이터의 표현(presentation)을 렌더링함
- Model 객체와 분리되어 있으며, 가진 정보를 사용해 애플리케이션에 필요한 프레젠테이션 인터페이스를 만드는 책임을 짐
- 예: Model 계층이 데이터 집합을 반환하면, view는 이를 담은 HTML 페이지나 다른 시스템이 소비할 XML 결과를 렌더링함
- HTML이나 텍스트 표현에 한정되지 않음
  - 비디오, 음악, 문서 등 필요에 따라 다양한 형식을 전달할 수 있음

### Controller 계층

- 사용자의 요청을 처리함
- Model과 View 계층의 도움을 받아 응답을 렌더링하는 책임을 짐
- 작업 완료에 필요한 모든 자원이 올바른 작업자에게 위임되도록 하는 관리자(manager)로 볼 수 있음
  - 클라이언트의 요청을 기다림
  - 인증(authentication) 또는 인가(authorization) 규칙에 따라 유효성 확인
  - 데이터 조회나 처리를 모델에 위임
  - 클라이언트가 받아들이는 프레젠테이션 데이터 타입 선택
  - 최종적으로 렌더링 과정을 View 계층에 위임

### CakePHP 요청 사이클

- 그림 1: CakePHP의 전형적인 MVC 요청 (원문 이미지 `basic_mvc.png`)
- 흐름
  - 사용자가 애플리케이션의 페이지나 리소스를 요청하며 시작됨
  - 요청은 먼저 dispatcher가 처리 → 요청을 처리할 올바른 controller 객체 선택
  - 요청이 controller에 도착하면 필요한 데이터 조회·저장 작업을 위해 Model 계층과 통신함
  - 통신이 끝나면 controller는 모델이 제공한 데이터로 출력을 생성하는 작업을 적절한 view 객체에 위임함
  - 출력이 생성되면 즉시 사용자에게 렌더링됨
- 애플리케이션의 거의 모든 요청이 이 기본 패턴을 따름

### 장점

- MVC는 검증된(tried and true) 설계 패턴 → 애플리케이션을 유지보수 가능하고 모듈화되었으며 빠르게 개발되는 패키지로 만듦
- 작업을 model, view, controller로 분리하면 애플리케이션이 가벼워짐
  - 새 기능 추가가 쉽고, 기존 기능의 외형 변경도 간단함
- 모듈화·분리된 설계 덕분에 개발자와 디자이너가 동시에 작업 가능
  - 빠른 [prototype](https://en.wikipedia.org/wiki/Software_prototyping) 제작 가능
- 분리 덕분에 애플리케이션의 한 부분을 바꿔도 다른 부분에 영향을 주지 않음
- 이런 방식으로 처음 만들어 보는 경우 익숙해지는 데 시간이 걸림

## 시작하기 (Getting Started)

> 원문: https://book.cakephp.org/2/en/getting-started.html

- CakePHP 프레임워크는 애플리케이션을 위한 견고한 기반을 제공함
  - 사용자의 최초 요청부터 웹 페이지의 최종 렌더링까지 모든 측면을 처리할 수 있음
  - MVC 원칙을 따르므로 애플리케이션 대부분의 측면을 쉽게 커스터마이즈·확장 가능
- 파일명부터 데이터베이스 테이블명까지 기본적인 조직 구조를 제공함 → 애플리케이션 전체가 일관되고 논리적으로 유지됨
  - 컨벤션을 따르면 무엇이 어디에, 어떻게 구성되어 있는지 항상 알 수 있음
- CakePHP를 익히는 가장 좋은 방법은 직접 무언가를 만들어 보는 것 → 간단한 블로그 애플리케이션 제작 (아래 "블로그 튜토리얼" 참고)
- 추가 읽을거리
  - A Typical CakePHP Request
  - CakePHP Conventions
  - CakePHP Folder Structure
  - CakePHP Structure

## CakePHP 폴더 구조

> 원문: https://book.cakephp.org/2/en/getting-started/cakephp-folder-structure.html

- CakePHP를 다운로드해 압축을 풀면 다음 파일·폴더가 보임
  - app
  - lib
  - vendors
  - plugins
  - .htaccess
  - index.php
  - README
- 세 가지 주요 폴더
  - *app*: 애플리케이션 파일이 위치하는 곳. 개발자가 작업하는 공간
  - *lib*: CakePHP 코어가 위치하는 곳
    - 이 폴더의 파일을 **수정하지 않도록** 주의 → 코어를 수정했다면 지원받을 수 없음
    - 대신 [Application Extensions](https://book.cakephp.org/2/en/getting-started/cakephp-structure.html#application-extensions) 수정을 고려할 것
  - *vendors*: CakePHP 애플리케이션에서 사용할 서드파티 PHP 라이브러리를 두는 곳

### App 폴더

- 애플리케이션 개발 대부분이 이루어지는 곳
- `Config`
  - CakePHP가 사용하는 (몇 안 되는) 설정 파일 보관
  - 데이터베이스 연결 정보, bootstrap, 코어 설정 파일 등
- `Console`
  - 애플리케이션의 콘솔 명령과 콘솔 task 보관
  - bake 출력을 커스터마이즈하는 `Templates` 디렉터리도 포함 가능 → [Shells, Tasks & Console Tools](https://book.cakephp.org/2/en/console-and-shells.html) 참고
- `Controller`
  - 애플리케이션의 controller와 component 보관
- `Lib`
  - 서드파티나 외부 vendor에서 오지 않은 라이브러리 보관
  - 조직 내부 라이브러리를 vendor 라이브러리와 분리할 수 있음
- `Locale`
  - 국제화(i18n)용 문자열 파일 보관
- `Model`
  - 애플리케이션의 model, behavior, datasource 보관
- `Plugin`
  - plugin 패키지 보관
- `Test`
  - 애플리케이션의 모든 test case와 test fixture 보관
  - `Test/Case` 디렉터리는 애플리케이션 구조를 그대로 반영해야 하며, 애플리케이션의 클래스당 하나 이상의 test case를 포함함
  - [Testing](https://book.cakephp.org/2/en/development/testing.html) 문서 참고
- `tmp`
  - CakePHP가 임시 데이터를 저장하는 곳
  - 저장 내용은 설정에 따라 다르지만 보통 모델 description, 로그, 때로는 세션 정보를 저장함
  - 이 폴더가 존재하고 쓰기 가능해야 함 → 그렇지 않으면 성능이 크게 저하됨
  - debug 모드에서는 폴더가 없거나 쓰기 불가하면 CakePHP가 경고함
- `Vendor`
  - 서드파티 클래스나 라이브러리를 두는 곳
  - `App::import('vendor', 'name')` 함수로 쉽게 접근 가능
  - 최상위의 *vendors* 폴더와 중복처럼 보이지만, 차이는 여러 애플리케이션 관리와 복잡한 시스템 구성에서 다룸
- `View`
  - 프레젠테이션 파일 보관: element, 에러 페이지, helper, layout, view 파일
- `webroot`
  - 운영 환경에서는 이 폴더가 애플리케이션의 document root가 되어야 함
  - CSS 스타일시트, 이미지, JavaScript 파일을 담는 폴더도 여기에 위치함

## CakePHP 구조

> 원문: https://book.cakephp.org/2/en/getting-started/cakephp-structure.html

- CakePHP에는 Controller, Model, View 클래스 외에도 MVC 개발을 더 빠르고 편하게 해주는 추가 클래스·객체가 있음
- Component, Behavior, Helper
  - 기본 MVC 클래스에 기능을 빠르게 추가할 수 있도록 확장성과 재사용성을 제공하는 클래스

### Application Extensions

- Controller, Helper, Model은 각각 애플리케이션 전역 변경을 정의할 수 있는 부모 클래스를 가짐
  - `AppController`: `/app/Controller/AppController.php`
  - `AppHelper`: `/app/View/Helper/AppHelper.php`
  - `AppModel`: `/app/Model/AppModel.php`
  - 모든 controller, helper, model이 공유할 메서드를 두기 좋은 위치임
- Route
  - 클래스나 파일은 아니지만 CakePHP 요청에서 역할을 함
  - route 정의는 URL을 controller action에 매핑하는 방법을 CakePHP에 알려줌
  - 기본 동작: URL `/controller/action/var1/var2` → `Controller::action($var1, $var2)`
  - route로 URL과 그 해석 방식을 커스터마이즈 가능
- Plugin
  - 애플리케이션의 일부 기능은 하나의 패키지로 묶을 가치가 있음
  - plugin은 특정 목적을 수행하는 model, controller, view의 패키지이며 여러 애플리케이션에 걸쳐 쓸 수 있음
  - 예: 사용자 관리 시스템, 간단한 블로그

### Controller 확장 ("Components")

- Component는 controller 로직을 돕는 클래스
- controller 간(또는 애플리케이션 간) 공유할 로직이 있으면 component가 적합함
  - 예: 코어 EmailComponent 클래스는 이메일 생성·전송을 쉽게 해줌
  - 한 controller의 메서드에 로직을 작성하는 대신 로직을 패키징해 공유 가능
- Controller에는 callback도 있음 → CakePHP 코어 동작 사이에 로직을 끼워 넣을 수 있음
  - `Controller::beforeFilter()`: 모든 controller action 로직 이전에 실행됨
  - `Controller::afterFilter()`: view 렌더링을 포함한 모든 controller 로직 이후에 실행됨
  - `Controller::beforeRender()`: controller 로직 이후, view 렌더링 이전에 실행됨

### Model 확장 ("Behaviors")

- Behavior는 model 간 공통 기능을 추가하는 수단
  - 예: 사용자 데이터를 트리 구조로 저장한다면 User 모델이 tree처럼 동작하도록(behaving like a tree) 지정 → 노드 삭제·추가·이동 기능을 공짜로 얻음
- Model은 DataSource라는 또 다른 클래스의 지원을 받음
  - DataSource는 모델이 서로 다른 종류의 데이터를 일관되게 다룰 수 있게 하는 추상화임
  - CakePHP 애플리케이션의 주 데이터 소스는 대개 데이터베이스지만, RSS 피드, CSV 파일, LDAP 엔트리, iCal 이벤트를 표현하는 DataSource를 추가로 작성할 수 있음
  - 서로 다른 소스의 레코드를 연관 지을 수 있음 → SQL join에 국한되지 않고, 예를 들어 LDAP 모델이 여러 iCal 이벤트와 연관되어 있다고 지정 가능
- Model callback
  - `beforeFind()`
  - `afterFind()`
  - `beforeValidate()`
  - `afterValidate()`
  - `beforeSave()`
  - `afterSave()`
  - `beforeDelete()`
  - `afterDelete()`
  - 이름만으로 역할을 알 수 있으며, 상세 내용은 models 장에서 다룸

### View 확장 ("Helpers")

- Helper는 view 로직을 돕는 클래스
  - controller 간에 쓰는 component처럼, helper는 view 간 프레젠테이션 로직을 공유할 수 있게 함
  - 예: 코어 helper인 JsHelper는 view에서 AJAX 요청을 쉽게 해주며 jQuery(기본), Prototype, Mootools를 지원함
- 대부분의 애플리케이션에는 반복적으로 쓰이는 view 코드가 있음 → layout과 element로 재사용
  - 기본적으로 controller가 렌더링하는 모든 view는 layout 안에 배치됨
  - element는 작은 콘텐츠 조각을 여러 view에서 재사용할 때 사용함

## 전형적인 CakePHP 요청

> 원문: https://book.cakephp.org/2/en/getting-started/a-typical-cakephp-request.html

- 기본 요청을 완료하기 위해 객체들이 어떻게 협력하는지 설명함
- 예: Ricardo가 CakePHP 애플리케이션 랜딩 페이지에서 "Buy A Custom Cake Now!" 링크를 클릭함
- 그림 2: 전형적인 CakePHP 요청 (원문 이미지 `typical-cake-request.png`)
  - 검정 = 필수 요소, 회색 = 선택 요소, 파랑 = callback

### 요청 처리 단계

- 1\. Ricardo가 `http://www.example.com/cakes/buy` 링크를 클릭 → 브라우저가 웹 서버에 요청을 보냄
- 2\. Router가 URL을 파싱해 요청 파라미터를 추출함
  - controller, action, 그리고 이번 요청의 비즈니스 로직에 영향을 줄 기타 인자
- 3\. route를 사용해 요청 URL이 controller action(특정 controller 클래스의 메서드)에 매핑됨
  - 이 예시에서는 `CakesController`의 `buy()` 메서드
  - controller action 로직이 실행되기 전에 controller의 `beforeFilter()` callback이 호출됨
- 4\. controller는 애플리케이션 데이터에 접근하기 위해 model을 사용할 수 있음
  - 예시에서는 model로 Ricardo의 최근 구매 내역을 데이터베이스에서 조회함
  - 이 과정에서 해당하는 model callback, behavior, DataSource가 적용될 수 있음
  - model 사용이 필수는 아니지만, 모든 CakePHP controller는 처음에 최소 하나의 model을 필요로 함
- 5\. model이 데이터를 조회한 뒤 controller에 반환함
  - model callback이 적용될 수 있음
- 6\. controller는 component를 사용해 데이터를 더 다듬거나 다른 작업을 수행할 수 있음
  - 예: 세션 조작, 인증, 이메일 전송
- 7\. controller가 model과 component로 데이터를 충분히 준비하면 `set()` 메서드로 view에 데이터를 넘김
  - 데이터가 넘어가기 전에 controller callback이 적용될 수 있음
  - view 로직이 수행되며 element나 helper를 사용할 수 있음
  - 기본적으로 view는 layout 안에서 렌더링됨
- 8\. 추가 controller callback(예: `Controller::afterFilter`)이 적용될 수 있음
  - 렌더링이 완료된 view 코드가 Ricardo의 브라우저로 전송됨

## CakePHP 컨벤션

> 원문: https://book.cakephp.org/2/en/getting-started/cakephp-conventions.html

- CakePHP는 설정보다 컨벤션(convention over configuration)을 중시함
  - 컨벤션을 익히는 데 시간이 들지만 장기적으로 시간을 절약함
  - 컨벤션을 따르면 기능을 공짜로 얻고, 설정 파일 추적이라는 유지보수 부담에서 벗어남
  - 시스템 개발이 균일해져 다른 개발자가 합류해 돕기 쉬움
- 컨벤션은 수년간의 웹 개발 경험과 모범 사례에서 정제됨
  - 대부분의 원칙은 쉽게 재정의(override)할 수 있음 → 레거시 시스템 작업 시 특히 유용함

### Controller 컨벤션

- Controller 클래스명은 복수형, CamelCase, `Controller`로 끝남
  - 예: `PeopleController`, `LatestArticlesController`
- 처음 작성하는 메서드는 보통 `index()`
  - 요청에 controller만 있고 action이 없으면 기본적으로 해당 controller의 `index()` 메서드 실행
  - 예: `http://www.example.com/apples/` → `ApplesController::index()`
  - 예: `http://www.example.com/apples/view/` → `ApplesController::view()`
- 메서드명 앞에 밑줄(`_`)을 붙여 controller 메서드의 가시성을 바꿀 수 있음
  - 밑줄로 시작하는 메서드는 웹에서 직접 접근할 수 없고 내부용으로만 사용 가능

```php
class NewsController extends AppController {

    public function latest() {
        $this->_findNewArticles();
    }

    protected function _findNewArticles() {
        // Logic to find latest news articles
    }
}
```

- `http://www.example.com/news/latest/` 는 정상 접근 가능
- `http://www.example.com/news/_findNewArticles/` 로 접근하면 에러 발생 (메서드가 밑줄로 시작하므로)
- PHP 가시성 키워드로도 URL 접근 가능 여부를 지정할 수 있음 → public이 아닌 메서드는 접근 불가

#### Controller 이름과 URL

- 한 단어 controller는 단순한 소문자 URL 경로로 매핑됨
  - 예: `ApplesController`('ApplesController.php' 파일에 정의) → `http://example.com/apples`
- 여러 단어 controller는 controller 이름과 같아지는 어떤 'inflected' 형태로도 접근 가능
  - `/redApples`
  - `/RedApples`
  - `/Red_apples`
  - `/red_apples`
  - 모두 RedApples controller의 index로 해석됨
- 단, 컨벤션은 URL을 소문자 + 밑줄로 쓰는 것
  - 따라서 `RedApplesController::go_pick` action은 `/red_apples/go_pick`이 올바른 형태
- CakePHP URL과 파라미터 처리는 [Routes Configuration](https://book.cakephp.org/2/en/development/routing.html#routes-configuration) 참고
- `/webroot` 디렉터리에 route/controller와 이름이 같은 파일·디렉터리가 있으면 controller가 아니라 해당 파일·디렉터리로 연결됨

### 파일명과 클래스명 컨벤션

- 일반적으로 파일명은 CamelCase인 클래스명과 일치함
  - 클래스 **MyNiftyClass** → 파일 **MyNiftyClass.php**
- 클래스 종류별 예시
  - Controller 클래스 **KissesAndHugsController** → **KissesAndHugsController.php**
  - Component 클래스 **MyHandyComponent** → **MyHandyComponent.php**
  - Model 클래스 **OptionValue** → **OptionValue.php**
  - Behavior 클래스 **EspeciallyFunkableBehavior** → **EspeciallyFunkableBehavior.php**
  - View 클래스 **SuperSimpleView** → **SuperSimpleView.php**
  - Helper 클래스 **BestEverHelper** → **BestEverHelper.php**
- 각 파일은 app 폴더 내 적절한 폴더에 위치함

### Model과 데이터베이스 컨벤션

- Model 클래스명은 단수형, CamelCase
  - 예: `Person`, `BigPerson`, `ReallyBigPerson`
- 모델에 대응하는 테이블명은 복수형, 밑줄 표기
  - 위 모델의 테이블: `people`, `big_people`, `really_big_people`
- 단어의 단수/복수형은 유틸리티 라이브러리 `Inflector`로 확인 가능 → [Inflector](https://book.cakephp.org/2/en/core-utility-libraries/inflector.html) 참고
- 두 단어 이상인 필드명은 밑줄 표기: `first_name`
- 외래 키
  - hasMany, belongsTo, hasOne 관계의 외래 키는 기본적으로 연관 테이블의 (단수형) 이름 + `_id`로 인식됨
  - 예: Baker hasMany Cake → `cakes` 테이블은 `baker_id` 외래 키로 `bakers` 테이블을 참조함
  - 여러 단어로 된 `category_types` 같은 테이블의 외래 키는 `category_type_id`
- 조인 테이블 (hasAndBelongsToMany, HABTM)
  - 조인하는 두 모델의 테이블 이름으로 명명해야 함
  - 예: users HABTM groups → `groups_users`
  - 알파벳 순서로 배치해야 함 → `zoos_apes`보다 `apes_zoos`가 맞음
- 기본 키
  - 조인 테이블을 제외하고 CakePHP 모델이 다루는 모든 테이블은 각 행을 고유하게 식별하는 단일 기본 키가 필요함
  - 단일 필드 기본 키가 없는 테이블을 모델링하려면 단일 필드 기본 키를 추가하는 것이 CakePHP의 컨벤션임
  - 해당 테이블의 모델을 쓰려면 반드시 단일 필드 기본 키를 추가해야 함
  - 기본 키 이름이 `id`가 아니면 `Model.primaryKey` 속성을 설정해야 함
- 복합 기본 키(composite primary key)는 지원하지 않음
  - 조인 테이블 데이터를 직접 조작하려면 [query](https://book.cakephp.org/2/en/models/retrieving-your-data.html#model-query)를 직접 호출하거나, 기본 키를 추가해 일반 모델로 다룸

```sql
CREATE TABLE posts_tags (
    id INT(10) NOT NULL AUTO_INCREMENT,
    post_id INT(10) NOT NULL,
    tag_id INT(10) NOT NULL,
    PRIMARY KEY(id)
);
```

- auto-increment 대신 `char(36)`을 기본 키로 사용할 수도 있음
  - 이 경우 `Model::save`로 새 레코드를 저장할 때 CakePHP가 36자 UUID(`String::uuid`)를 사용함
  - 2.7+에서 `String` 클래스는 `CakeText`로 이름이 변경됨(PHP 7 호환) → 2.5.2에서는 `String::uuid` 사용

### View 컨벤션

- View 템플릿 파일명은 해당 controller 함수명을 밑줄 표기로 바꾼 것
  - `PeopleController`의 `getReady()` 함수 → `/app/View/People/get_ready.ctp`
- 기본 패턴: `/app/View/Controller/underscored_function_name.ctp`

### 컨벤션 종합 예시

- 데이터베이스 테이블: "people"
- Model 클래스: "Person", 위치 `/app/Model/Person.php`
- Controller 클래스: "PeopleController", 위치 `/app/Controller/PeopleController.php`
- View 템플릿: `/app/View/People/index.ctp`
- 이 컨벤션 덕분에 CakePHP는 다음을 자동으로 앎
  - `http://example.com/people/` 요청 → `PeopleController`의 `index()` 호출
  - Person 모델이 자동으로 사용 가능하며 데이터베이스의 'people' 테이블과 자동 연결됨
  - 결과를 파일로 렌더링함
- 이 관계들은 어차피 만들어야 하는 클래스와 파일을 만드는 것 외에 어떤 설정도 하지 않았음

## 블로그 튜토리얼 (요약)

> 원문: https://book.cakephp.org/2/en/tutorials-and-examples/blog/blog.html

- 간단한 블로그 애플리케이션 제작 과정
  - CakePHP 다운로드·설치, 데이터베이스 생성·설정, 게시글 목록/추가/수정/삭제 로직 작성
- 준비물
  - 실행 중인 웹 서버(Apache 가정). PHP 5.2.8 이상
  - 데이터베이스 서버(MySQL 사용). PHP에서 `pdo_mysql` 활성화 필요
  - 기본 PHP 지식(객체 지향 경험이 있으면 좋음)
  - MVC 패턴의 기본 지식

### CakePHP 받기와 tmp 권한

```
git clone -b 2.x git://github.com/cakephp/cakephp.git
```

- 코드를 DocumentRoot에 배치

```
/path_to_document_root
    /app
    /lib
    /plugins
    /vendors
    .htaccess
    index.php
    README
```

- `app/tmp` 디렉터리를 웹 서버가 쓸 수 있게 함
  - 웹 서버 실행 사용자는 PHP 파일에서 `<?php echo exec('whoami'); ?>`로 확인 가능

```bash
$ chown -R www-data app/tmp
```

- 쓰기 불가하면 캐시 데이터를 쓸 수 없다는 경고와 uncaught exception이 발생함

### 블로그 데이터베이스 생성

```text
/* First, create our posts table: */
CREATE TABLE posts (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(50),
    body TEXT,
    created DATETIME DEFAULT NULL,
    modified DATETIME DEFAULT NULL
);

/* Then insert some posts for testing: */
INSERT INTO posts (title, body, created)
    VALUES ('The title', 'This is the post body.', NOW());
INSERT INTO posts (title, body, created)
    VALUES ('A title once again', 'And the post body follows.', NOW());
INSERT INTO posts (title, body, created)
    VALUES ('Title strikes back', 'This is really exciting! Not.', NOW());
```

- 테이블·컬럼명은 임의가 아님
  - 테이블명 'posts' → Post 모델에 자동 연결됨
  - 'modified', 'created' 필드 → CakePHP가 자동 관리함

### 데이터베이스 설정

- `/app/Config/database.php.default`를 같은 디렉터리에 `database.php`로 복사 후 `$default` 배열 수정

```php
public $default = array(
    'datasource' => 'Database/Mysql',
    'persistent' => false,
    'host' => 'localhost',
    'port' => '',
    'login' => 'cakeBlog',
    'password' => 'c4k3-rUl3Z',
    'database' => 'cake_blog_tutorial',
    'schema' => '',
    'prefix' => '',
    'encoding' => 'utf8'
);
```

- 저장 후 브라우저에서 CakePHP 환영 페이지에 DB 연결 성공 메시지가 표시되어야 함
- 참고: php.ini에서 PDO와 pdo_mysql이 활성화되어 있어야 함

### 선택 설정

- `/app/Config/core.php`의 `Security.salt`: 보안 해시 생성용 문자열 → 길고 추측하기 어렵고 최대한 무작위로

```php
/**
 * A random string used in security hashing methods.
 */
Configure::write('Security.salt', 'pl345e-P45s_7h3*S@l7!');
```

- `Security.cipherSeed`: 문자열 암호화/복호화용 → 큰 무작위 정수

```php
/**
 * A random numeric string (digits only) used to encrypt/decrypt strings.
 */
Configure::write('Security.cipherSeed', '7485712659625147843639846751');
```

- 환영 페이지에 이미지나 CSS가 적용되지 않으면 mod_rewrite가 동작하지 않는 것 → 위 "URL Rewriting" 참고

## 블로그 튜토리얼 - 계층 추가 (요약)

> 원문: https://book.cakephp.org/2/en/tutorials-and-examples/blog/part-two.html

### Post 모델 생성

- 파일: `/app/Model/Post.php`

```php
class Post extends AppModel {
}
```

- 모델명이 Post이므로 PostsController에서 사용되고 `posts` 테이블에 연결된다고 자동 추론됨
- 참고: `/app/Model`에서 대응 파일을 찾지 못하면 CakePHP가 모델 객체를 동적으로 생성함
  - 파일명을 잘못 지으면(예: `post.php`, `posts.php`) 설정이 인식되지 않고 기본값이 사용됨

### Posts 컨트롤러와 index/view action

- 파일: `/app/Controller/PostsController.php`

```php
// File: /app/Controller/PostsController.php
class PostsController extends AppController {
    public $helpers = array('Html', 'Form');

    public function index() {
         $this->set('posts', $this->Post->find('all'));
    }

    public function view($id = null) {
        if (!$id) {
            throw new NotFoundException(__('Invalid post'));
        }

        $post = $this->Post->findById($id);
        if (!$post) {
            throw new NotFoundException(__('Invalid post'));
        }
        $this->set('post', $post);
    }
}
```

- `index()` 정의 → `www.example.com/posts/index`(= `www.example.com/posts/`)로 접근 가능
- `set()`: controller에서 view로 데이터 전달
- 컨벤션을 따랐으므로 Post 모델이 `$this->Post`로 자동 사용 가능
- `view($id)`의 파라미터는 URL에서 전달됨 → `/posts/view/3` 요청 시 `$id`는 '3'
- id가 없거나 레코드가 없으면 `NotFoundException`을 던져 ErrorHandler에 처리를 맡김
- 경고: 특정 URL을 얻으려고 controller/action 이름을 억지로 짓지 말 것 → 컨벤션을 따르고 URL 매핑은 route로 처리

### Post 뷰

- view 파일은 `/app/View` 아래 controller 이름의 폴더(여기서는 `Posts`)에 위치함
- `find('all')` 결과(`$posts`)는 `[0]['Post']['id']` 형태의 중첩 배열임

```php
<!-- File: /app/View/Posts/index.ctp -->

<h1>Blog posts</h1>
<table>
    <tr>
        <th>Id</th>
        <th>Title</th>
        <th>Created</th>
    </tr>

    <!-- Here is where we loop through our $posts array, printing out post info -->

    <?php foreach ($posts as $post): ?>
    <tr>
        <td><?php echo $post['Post']['id']; ?></td>
        <td>
            <?php echo $this->Html->link($post['Post']['title'],
array('controller' => 'posts', 'action' => 'view', $post['Post']['id'])); ?>
        </td>
        <td><?php echo $post['Post']['created']; ?></td>
    </tr>
    <?php endforeach; ?>
    <?php unset($post); ?>
</table>
```

- `$this->Html`은 `HtmlHelper` 인스턴스 → `link()`는 제목(첫 번째 인자)과 URL(두 번째 인자)로 링크 생성
- URL은 배열 형식 권장 → reverse routing 활용 가능

```php
<!-- File: /app/View/Posts/view.ctp -->

<h1><?php echo h($post['Post']['title']); ?></h1>

<p><small>Created: <?php echo $post['Post']['created']; ?></small></p>

<p><?php echo h($post['Post']['body']); ?></p>
```

### 게시글 추가와 검증

```php
class PostsController extends AppController {
    public $helpers = array('Html', 'Form', 'Flash');
    public $components = array('Flash');

    // ... index(), view() 생략

    public function add() {
        if ($this->request->is('post')) {
            $this->Post->create();
            if ($this->Post->save($this->request->data)) {
                $this->Flash->success(__('Your post has been saved.'));
                return $this->redirect(array('action' => 'index'));
            }
            $this->Flash->error(__('Unable to add your post.'));
        }
    }
}
```

- 버전 주의: `FlashComponent`/`FlashHelper`는 2.7+에서 추가됨 → 2.5.2에서는 사용 불가
  - 2.5.2에서는 `SessionComponent::setFlash()`와 `SessionHelper::flash()`를 사용함(2.7+에서 deprecated)
- `$this->request->is()`는 요청 METHOD(`get`, `put`, `post`, `delete`)나 요청 식별자(`ajax`)를 인자로 받음
  - 특정 POST 데이터 존재 여부를 확인하는 용도가 아님 → `$this->request->is('book')`은 book 데이터가 POST되어도 true가 아님
- 모든 요청에는 `$this->request`로 접근 가능한 `CakeRequest` 객체가 포함됨
- form으로 POST한 데이터는 `$this->request->data`에 담김 → `pr()`, `debug()`로 출력해 확인 가능
- `Controller::redirect`의 `array('action' => 'index')`는 URL `/posts`로 변환됨
- `save()`는 validation 에러를 확인하고 에러가 있으면 저장을 중단함
- `create()`를 먼저 호출해 새 데이터 저장을 위해 모델 상태를 초기화함
  - DB에 레코드를 실제로 생성하지는 않음 → `Model::$id`를 비우고 `Model::$data`를 DB 필드 기본값으로 설정함

```php
<!-- File: /app/View/Posts/add.ctp -->

<h1>Add Post</h1>
<?php
echo $this->Form->create('Post');
echo $this->Form->input('title');
echo $this->Form->input('body', array('rows' => '3'));
echo $this->Form->end('Save Post');
?>
```

- `$this->Form->create()`는 `<form id="PostAddForm" method="post" action="/posts/add">`를 생성함
  - 인자 없이 호출하면 현재 controller의 `add()`(form 데이터에 `id`가 있으면 `edit()`)로 POST하는 form으로 간주함
- `input()`은 지정한 모델 필드에 따라 다른 form 요소를 출력함
- `end()`에 문자열을 주면 그 이름의 submit 버튼과 form 닫는 태그를 출력함
- validation 규칙은 모델에 정의함

```php
class Post extends AppModel {
    public $validate = array(
        'title' => array(
            'rule' => 'notBlank'
        ),
        'body' => array(
            'rule' => 'notBlank'
        )
    );
}
```

- 버전 주의: `notBlank` 규칙은 2.7+에서 `notEmpty`가 이름 변경된 것 → 2.5.2에서는 `'rule' => 'notEmpty'` 사용
- `FormHelper::input()`으로 form 요소를 만들었으므로 validation 에러 메시지가 자동 표시됨

### 게시글 수정

```php
public function edit($id = null) {
    if (!$id) {
        throw new NotFoundException(__('Invalid post'));
    }

    $post = $this->Post->findById($id);
    if (!$post) {
        throw new NotFoundException(__('Invalid post'));
    }

    if ($this->request->is(array('post', 'put'))) {
        $this->Post->id = $id;
        if ($this->Post->save($this->request->data)) {
            $this->Flash->success(__('Your post has been updated.'));
            return $this->redirect(array('action' => 'index'));
        }
        $this->Flash->error(__('Unable to update your post.'));
    }

    if (!$this->request->data) {
        $this->request->data = $post;
    }
}
```

- POST/PUT 요청이면 데이터로 레코드를 갱신하거나 validation 에러를 보여줌
- `$this->request->data`가 비어 있으면 조회한 post로 채움 → form에 기존 값이 표시됨

```php
<!-- File: /app/View/Posts/edit.ctp -->

<h1>Edit Post</h1>
<?php
echo $this->Form->create('Post');
echo $this->Form->input('title');
echo $this->Form->input('body', array('rows' => '3'));
echo $this->Form->input('id', array('type' => 'hidden'));
echo $this->Form->end('Save Post');
?>
```

- 데이터 배열에 'id' 필드가 있으면 `save()` 시 수정으로, 없으면 신규 삽입으로 간주함

### 게시글 삭제

```php
public function delete($id) {
    if ($this->request->is('get')) {
        throw new MethodNotAllowedException();
    }

    if ($this->Post->delete($id)) {
        $this->Flash->success(
            __('The post with id: %s has been deleted.', h($id))
        );
    } else {
        $this->Flash->error(
            __('The post with id: %s could not be deleted.', h($id))
        );
    }

    return $this->redirect(array('action' => 'index'));
}
```

- GET 요청으로 삭제를 시도하면 예외를 던짐 → 처리되지 않은 예외는 CakePHP exception handler가 잡아 에러 페이지 표시
- 로직 실행 후 리다이렉트만 하므로 이 action에는 view가 없음
- index view에서 삭제 링크는 `FormHelper::postLink()`로 생성함

```php
<?php
    echo $this->Form->postLink(
        'Delete',
        array('action' => 'delete', $post['Post']['id']),
        array('confirm' => 'Are you sure?')
    );
?>
```

- `postLink()`는 JavaScript로 POST 요청을 보내는 링크를 생성함
  - GET 요청으로 삭제를 허용하면 웹 크롤러가 실수로 모든 콘텐츠를 삭제할 수 있어 위험함
  - `confirm` 옵션으로 삭제 전 JavaScript 확인 대화상자를 띄움

### Routes

- 기본적으로 사이트 루트(`http://www.example.com`) 요청은 PagesController가 "home" view를 렌더링함
- `/app/Config/routes.php`에서 기본 루트 route를 주석 처리하거나 제거함

```php
Router::connect(
    '/',
    array('controller' => 'pages', 'action' => 'display', 'home')
);
```

- PostsController로 연결하도록 교체함

```php
Router::connect('/', array('controller' => 'posts', 'action' => 'index'));
```

- 참고: CakePHP는 reverse routing도 사용함
  - 위 route가 정의된 상태에서 배열을 받는 함수에 `array('controller' => 'posts', 'action' => 'index')`를 넘기면 결과 URL은 '/'가 됨
  - URL을 항상 배열로 지정하면 route가 URL의 목적지를 정의하고 링크가 같은 곳을 가리키도록 보장됨

### 후속 학습 추천

- [View Layouts](https://book.cakephp.org/2/en/views.html#view-layouts): 웹사이트 layout 커스터마이즈
- [View Elements](https://book.cakephp.org/2/en/views.html#view-elements): view 조각 포함·재사용
- [Scaffolding](https://book.cakephp.org/2/en/controllers/scaffolding.html): 코드 작성 전 프로토타이핑
- [Code Generation with Bake](https://book.cakephp.org/2/en/console-and-shells/code-generation-with-bake.html): 기본 CRUD 코드 생성
- [Simple Authentication and Authorization Application](https://book.cakephp.org/2/en/tutorials-and-examples/blog-auth-example/auth.html): 사용자 인증·인가 튜토리얼
