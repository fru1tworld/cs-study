# CakePHP 2.x 설정, 라우팅, 플러그인

## 설정 (Configuration)

> 원문: https://book.cakephp.org/2/en/development/configuration.html

### 개요

- CakePHP 설치 후 기본 웹 애플리케이션을 만드는 데 필요한 설정은 데이터베이스 설정뿐임
- 그 밖의 설정은 선택 사항
  - 코어에서 상속받은 기능 확장
  - 추가/다른 URL 매핑(라우트) 설정
  - 추가/다른 inflection(단복수 변환 규칙) 정의

### 데이터베이스 설정

- 데이터베이스 설정 파일 위치: `app/Config/database.php`
- 예제 파일: `app/Config/database.php.default`
- 완성된 설정 예

```php
class DATABASE_CONFIG {
    public $default = array(
        'datasource'  => 'Database/Mysql',
        'persistent'  => false,
        'host'        => 'localhost',
        'login'       => 'cakephpuser',
        'password'    => 'c4k3roxx!',
        'database'    => 'my_cakephp_project',
        'prefix'      => ''
    );
}
```

- 모델의 `$useDbConfig` 속성으로 다른 연결을 지정하지 않으면 `$default` 연결 배열을 사용함
- 예: 기본 DB 외에 레거시 DB가 따로 있다면
  - `$default`와 비슷한 `$legacy` 연결 배열을 만듦
  - 해당 모델에 `public $useDbConfig = 'legacy';` 설정

#### 설정 키

- `datasource`
  - 이 설정 배열이 사용할 데이터소스 이름
  - 예: `Database/Mysql`, `Database/Sqlserver`, `Database/Postgres`, `Database/Sqlite`
  - 플러그인 문법(`plugin syntax`)으로 플러그인의 데이터소스 지정 가능
- `persistent`
  - DB 영구 연결(persistent connection) 사용 여부
  - SQLServer에서는 영구 연결을 켜면 안 됨 → 구버전에서는 원인 파악이 어려운 크래시 발생, 2.10.2부터는 예외 발생
- `host`: DB 서버 호스트명(또는 IP 주소)
- `login`: 계정 사용자명
- `password`: 계정 비밀번호
- `database`: 이 연결이 사용할 DB 이름
- `prefix` (선택)
  - DB의 모든 테이블 이름 앞에 붙는 문자열
  - 테이블에 접두사가 없으면 빈 문자열로 설정
- `port` (선택): 서버 연결에 쓰는 TCP 포트 또는 Unix 소켓
- `encoding`
  - 서버에 SQL 문을 보낼 때 사용할 문자 집합
  - DB2를 제외한 모든 DB에서 기본값은 DB의 기본 인코딩
  - mysql/mysqli 연결에서 UTF-8을 쓰려면 하이픈 없이 `'utf8'`로 지정해야 함
- `schema`: PostgreSQL에서 사용할 스키마 지정
- `unix_socket`
  - 지원하는 드라이버에서 unix 소켓 파일로 연결할 때 사용
  - PostgreSQL에서 unix 소켓을 쓰려면 `host` 키를 비워 둠
- `ssl_key`: SSL 키 파일 경로 (MySQL만 지원, PHP 5.3.7+ 필요)
- `ssl_cert`: SSL 인증서 파일 경로 (MySQL만 지원, PHP 5.3.7+ 필요)
- `ssl_ca`: SSL 인증 기관(CA) 파일 경로 (MySQL만 지원, PHP 5.3.7+ 필요)
- `settings`
  - 연결 생성 시 DB 서버에 `SET` 명령으로 보낼 키/값 배열
  - 현재 Mysql, Postgres, Sqlserver 데이터소스만 지원
- 2.4에서 변경: `settings`, `ssl_key`, `ssl_cert`, `ssl_ca` 키가 2.4에서 추가됨

#### prefix 주의 사항

- prefix 설정은 모델이 아니라 테이블에 적용됨
- 예: Apple, Flavor 모델의 조인 테이블 이름
  - `prefix_apples_flavors` (O)
  - `prefix_apples_prefix_flavors` (X)
  - prefix 설정값은 `'prefix_'`

#### 컨벤션과의 관계

- 테이블 이름을 컨벤션대로 지으면(그리고 몇 가지 컬럼을 추가하면) 별도 설정 없이 기능을 얻을 수 있음
- 예: 테이블 `big_boxes`, 모델 `BigBox`, 컨트롤러 `BigBoxesController` → 자동으로 연결되어 동작함
- 컨벤션상 DB 테이블 이름은 밑줄, 소문자, 복수형 사용
  - 예: `bakers`, `pastry_stores`, `savory_cakes`

### 추가 클래스 경로

- 같은 시스템의 여러 애플리케이션 간에 MVC 클래스를 공유해야 할 때 유용함
- `bootstrap.php`에서 `App::build()`로 CakePHP가 클래스를 찾을 추가 경로를 정의함

```php
App::build(array(
    'Model' => array(
        '/path/to/models',
        '/next/path/to/models'
    ),
    'Model/Behavior' => array(
        '/path/to/behaviors',
        '/next/path/to/behaviors'
    ),
    'Model/Datasource' => array(
        '/path/to/datasources',
        '/next/path/to/datasources'
    ),
    'Model/Datasource/Database' => array(
        '/path/to/databases',
        '/next/path/to/database'
    ),
    'Model/Datasource/Session' => array(
        '/path/to/sessions',
        '/next/path/to/sessions'
    ),
    'Controller' => array(
        '/path/to/controllers',
        '/next/path/to/controllers'
    ),
    'Controller/Component' => array(
        '/path/to/components',
        '/next/path/to/components'
    ),
    'Controller/Component/Auth' => array(
        '/path/to/auths',
        '/next/path/to/auths'
    ),
    'Controller/Component/Acl' => array(
        '/path/to/acls',
        '/next/path/to/acls'
    ),
    'View' => array(
        '/path/to/views',
        '/next/path/to/views'
    ),
    'View/Helper' => array(
        '/path/to/helpers',
        '/next/path/to/helpers'
    ),
    'Console' => array(
        '/path/to/consoles',
        '/next/path/to/consoles'
    ),
    'Console/Command' => array(
        '/path/to/commands',
        '/next/path/to/commands'
    ),
    'Console/Command/Task' => array(
        '/path/to/tasks',
        '/next/path/to/tasks'
    ),
    'Lib' => array(
        '/path/to/libs',
        '/next/path/to/libs'
    ),
    'Locale' => array(
        '/path/to/locales',
        '/next/path/to/locales'
    ),
    'Vendor' => array(
        '/path/to/vendors',
        '/next/path/to/vendors'
    ),
    'Plugin' => array(
        '/path/to/plugins',
        '/next/path/to/plugins'
    ),
));
```

- 참고: 추가 경로 설정은 모두 애플리케이션 `bootstrap.php` 맨 위에서 해야 함 → 나머지 애플리케이션 코드에서 해당 경로를 쓸 수 있게 보장됨

### 코어 설정 (core.php)

- 모든 CakePHP 애플리케이션에는 내부 동작을 결정하는 `app/Config/core.php`가 있음
- 이 파일은 Configure 클래스 변수 정의와 상수 정의의 모음임
- 각 변수를 보기 전에 CakePHP의 설정 레지스트리 클래스인 `Configure`를 알아야 함

#### CakePHP 코어 설정 변수

- `Configure` 클래스는 CakePHP 코어 설정 변수 집합을 관리함
- 변수들은 `app/Config/core.php`에 있음

##### debug

- CakePHP 디버깅 출력 수준을 바꿈
  - `0` = 프로덕션 모드. 출력 없음
  - `1` = 에러와 경고 표시
  - `2` = 에러, 경고, SQL 표시
    - SQL 로그는 뷰나 레이아웃에 `$this->element('sql_dump')`를 추가했을 때만 표시됨

##### Error

- 애플리케이션 에러를 처리할 에러 핸들러 설정
- 기본값은 `ErrorHandler::handleError()`
  - debug > 0이면 `Debugger`로 에러를 표시함
  - debug = 0이면 `CakeLog`로 에러를 로그에 남김
- 하위 키
  - `handler` - callback - 에러를 처리할 콜백. 익명 함수를 포함한 모든 콜백 타입 가능
  - `level` - int - 잡아낼 에러 수준
  - `trace` - boolean - 로그 파일에 에러 스택 트레이스 포함 여부

##### Exception

- 잡히지 않은 예외(uncaught exception)를 처리할 예외 핸들러 설정
- 기본값은 `ErrorHandler::handleException()`
  - 예외에 대한 HTML 페이지를 표시함
  - debug > 0이면 Missing Controller 같은 프레임워크 에러가 그대로 표시됨
  - debug = 0이면 프레임워크 에러가 일반 HTTP 에러로 변환됨
- 자세한 내용은 Exceptions 섹션 참고

##### App.baseUrl

- mod_rewrite(또는 호환 모듈)를 쓸 수 없거나 쓰지 않으려면 CakePHP 내장 pretty URL을 사용해야 함
- `/app/Config/core.php`에서 다음 줄의 주석을 해제함

```php
Configure::write('App.baseUrl', env('SCRIPT_NAME'));
```

- 다음 .htaccess 파일들도 삭제함

```
/.htaccess
/app/.htaccess
/app/webroot/.htaccess
```

- URL 형태가 다음처럼 바뀜
  - 적용 후: `www.example.com/index.php/controllername/actionname/param`
  - 적용 전: `www.example.com/controllername/actionname/param`
- Apache 외 웹서버의 URL rewriting 설정은 URL Rewriting 섹션 참고

##### App.fullBaseUrl

- 애플리케이션 루트의 정규화된 도메인 이름(프로토콜 포함)
- 애플리케이션 내부 URL 생성에 특정 도메인 URL을 쓰도록 설정함
- full base URL 자동 감지를 덮어씀 → CLI에서 링크를 만들 때(예: 이메일 발송) 유용함
- 애플리케이션이 하위 폴더에서 실행되면 `App.base`도 함께 설정해야 함

##### App.base

- 애플리케이션이 위치한 기본 디렉터리
- 애플리케이션이 하위 폴더에서 실행되고 `App.fullBaseUrl`을 설정한 경우 사용

##### App.encoding

- 애플리케이션이 사용하는 인코딩 정의
- 레이아웃의 charset 생성과 엔티티 인코딩에 사용됨
- DB에 지정한 인코딩 값과 일치해야 함

##### Routing.prefixes

- `admin` 같은 prefix 라우트를 쓰려면 이 정의의 주석을 해제함
- 사용할 라우트 prefix 이름의 배열로 설정함 (뒤의 Prefix 라우팅 참고)

##### Cache.disable

- true면 사이트 전체에서 영속 캐싱이 비활성화됨
- `Cache`에 대한 모든 읽기/쓰기가 실패하게 됨

##### Cache.check

- true면 뷰 캐싱이 활성화됨
- 컨트롤러에서도 별도로 활성화해야 하지만, 이 변수가 있어야 그 설정을 감지함

##### Session

- 세션 설정에 쓰는 설정 배열
- `defaults` 키로 기본 프리셋을 지정하고, 여기에 선언한 설정이 기본 설정을 덮어씀
- 하위 키
  - `name` - 사용할 쿠키 이름. 기본값 `'CAKEPHP'`
  - `timeout` - 세션 유지 시간(분). CakePHP가 처리함
  - `cookieTimeout` - 세션 쿠키 유지 시간(분)
  - `checkAgent` - 세션 시작 시 user agent 확인 여부
    - 구버전 IE, Chrome Frame, 일부 웹 브라우징 기기, AJAX를 다룰 때는 false로 두는 것이 나을 수 있음
  - `defaults` - 세션의 기반이 될 기본 설정 세트. 내장된 것은 `php`, `cake`, `cache`, `database` 네 가지
  - `handler` - 커스텀 세션 핸들러 활성화
    - `session_save_handler`에 쓸 수 있는 callable 배열을 기대함
    - 이 옵션을 쓰면 ini 배열에 `session.save_handler`가 자동으로 추가됨
  - `autoRegenerate` - 세션 자동 갱신과 잦은 세션 ID 변경을 켬. `CakeSession::$requestCountdown` 참고
  - `ini` - 추가로 설정할 ini 값의 연관 배열
- 내장 기본값
  - `'php'` - php.ini에 정의된 설정 사용
  - `'cake'` - CakePHP의 /tmp 디렉터리에 세션 파일 저장
  - `'database'` - CakePHP 데이터베이스 세션 사용
  - `'cache'` - Cache 클래스로 세션 저장
- 커스텀 세션 핸들러 정의
  - `app/Model/Datasource/Session/<name>.php`에 저장
  - 클래스가 `CakeSessionHandlerInterface`를 구현해야 함
  - `Session.handler`를 `<name>`으로 설정
- DB 세션을 쓰려면 cake shell로 `app/Config/Schema/sessions.php` 스키마 실행: `cake schema create Sessions`

##### Security.salt

- 보안 해싱에 쓰이는 무작위 문자열

##### Security.cipherSeed

- 문자열 암호화/복호화에 쓰이는 무작위 숫자 문자열(숫자만)

##### Asset.timestamp

- 적절한 헬퍼를 사용할 때 애셋 파일(CSS, JavaScript, Image) URL 끝에 해당 파일의 최종 수정 시각 타임스탬프를 붙임
- 유효한 값
  - `(boolean) false` - 아무것도 하지 않음 (기본값)
  - `(boolean) true` - debug > 0일 때 타임스탬프 추가
  - `(string) 'force'` - debug >= 0일 때 타임스탬프 추가

##### Acl.classname, Acl.database

- CakePHP 접근 제어 목록(ACL) 기능에 쓰이는 상수. Access Control Lists 장 참고

#### 기타

- 캐시 설정도 core.php에 있음 (Caching 장에서 다룸)
- `Configure` 클래스로 코어 설정을 실행 중에 읽고 쓸 수 있음
  - 예: 애플리케이션의 특정 로직 구간에서만 debug 설정을 켜는 용도

#### 설정 상수

- 대부분의 설정은 Configure가 처리하지만, 런타임에 쓰는 상수도 몇 가지 있음
- `LOG_ERROR`
  - 에러 상수. 에러 로깅과 디버깅을 구분하는 데 사용
  - 현재 PHP는 `LOG_DEBUG`를 지원함

#### 코어 캐시 설정

- CakePHP는 내부적으로 두 개의 캐시 설정을 사용함
  - `_cake_core_`: 파일 경로, 객체 위치 저장
  - `_cake_model_`: 스키마 정보, 데이터소스의 소스 목록 저장
- 매 요청마다 읽히므로 APC나 Memcached 같은 빠른 캐시 저장소 사용 권장
- debug > 0이면 두 설정 모두 기본적으로 10초마다 만료됨
- `Cache`에 저장된 다른 데이터와 마찬가지로 `Cache::clear()`로 삭제 가능

### Configure 클래스

- CakePHP에서 설정할 것은 많지 않지만, 애플리케이션 고유의 설정 규칙이 필요할 때가 있음
- 과거에는 파일에 변수나 상수를 정의하는 방식을 썼음 → 값을 쓸 때마다 그 설정 파일을 include해야 했음
- `Configure` 클래스로 애플리케이션 또는 런타임 고유 값을 저장/조회할 수 있음
- 주의
  - 아무 값이나 저장하고 코드 어디서든 꺼내 쓸 수 있어 MVC 패턴을 깨기 쉬움
  - 주목적은 여러 객체가 공유하는 변수를 중앙에서 관리하는 것
  - "설정보다 컨벤션(convention over configuration)" 원칙을 지킬 것
- 애플리케이션 어디서든 정적 컨텍스트로 호출 가능

```php
Configure::read('debug');
```

#### Configure::write($key, $value)

- `$key`: 쓸 키. `dot notation` 값 사용 가능
- `$value`: 저장할 값
- 애플리케이션 설정에 데이터를 저장함

```php
Configure::write('Company.name','Pizza, Inc.');
Configure::write('Company.slogan','Pizza for your body and soul');
```

- `$key`의 dot notation으로 설정을 논리적 그룹으로 정리할 수 있음
- 위 예제는 한 번의 호출로도 작성 가능

```php
Configure::write(
    'Company',
    array(
        'name' => 'Pizza, Inc.',
        'slogan' => 'Pizza for your body and soul'
    )
);
```

- `Configure::write('debug', $int)`로 실행 중 디버그/프로덕션 모드 전환 가능
  - 디버그 정보가 파싱 문제를 일으키는 AMF, SOAP 통신에서 특히 유용함

#### Configure::read($key = null)

- `$key`: 읽을 키. dot notation 사용 가능
- 애플리케이션 설정 데이터를 읽음. 키를 주지 않으면 기본적으로 debug 값을 반환함

```php
Configure::read('Company.name');    //yields: 'Pizza, Inc.'
Configure::read('Company.slogan');  //yields: 'Pizza for your body
                                    //and soul'

Configure::read('Company');

//yields:
array('name' => 'Pizza, Inc.', 'slogan' => 'Pizza for your body and soul');
```

- `$key`가 null이면 Configure의 모든 값을 반환함
- 지정한 `$key`에 해당하는 값이 없으면 null 반환

#### Configure::consume($key)

- Configure에서 키를 읽고 삭제함
- 읽기와 삭제를 한 번에 하고 싶을 때 유용함

#### Configure::check($key)

- 키/경로가 존재하고 null이 아닌 값을 갖는지 확인
- 2.3에서 추가

#### Configure::delete($key)

- 애플리케이션 설정에서 정보를 삭제함

```php
Configure::delete('Company.name');
```

#### Configure::version()

- 현재 애플리케이션의 CakePHP 버전 반환

#### Configure::config($name, $reader)

- `$name`: 연결할 reader 이름
- `$reader`: 연결할 `ConfigReaderInterface` 인스턴스
- Configure에 설정 reader를 연결함 → 연결된 reader로 설정 파일 로드 가능

#### Configure::configured($name = null)

- 해당 이름의 reader가 연결되어 있는지 확인
- `$name`이 null이면 연결된 모든 reader 목록 반환

#### Configure::drop($name)

- 연결된 reader 객체를 제거함

### 설정 파일 읽기와 쓰기

- 두 가지 내장 설정 파일 reader 제공
  - `PhpReader`: 기존 Configure가 읽던 형식의 PHP 설정 파일을 읽음
  - `IniReader`: ini 설정 파일을 읽음 (ini 형식은 PHP 문서의 `parse_ini_file` 참고)
- 코어 reader를 쓰려면 `Configure::config()`로 연결해야 함

```php
App::uses('PhpReader', 'Configure');
// Read config files from app/Config
Configure::config('default', new PhpReader());

// Read config files from another path.
Configure::config('default', new PhpReader('/path/to/your/config/files/'));
```

- 여러 reader를 동시에 연결 가능 → 각각 다른 종류의 파일이나 다른 소스를 읽음
- 연결된 reader 별칭 확인

```php
// Get the array of aliases for attached readers.
Configure::configured();

// Check if a specific reader is attached
Configure::configured('default');
```

- `Configure::drop('default')`로 default reader 별칭 제거 → 이후 해당 reader로 설정 파일을 로드하면 실패함

#### 설정 파일 로드: Configure::load($key, $config = 'default', $merge = true)

- `$key`: 로드할 설정 파일 식별자
- `$config`: 설정한 reader의 별칭
- `$merge`: 읽은 파일 내용을 병합할지, 기존 값을 덮어쓸지 여부

```php
// Load my_file.php using the 'default' reader object.
Configure::load('my_file', 'default');
```

- 로드된 설정 파일은 Configure의 기존 런타임 설정과 병합됨 → 기존 값 덮어쓰기와 새 값 추가 가능
- `$merge`를 false로 하면 기존 설정 값을 절대 덮어쓰지 않음

#### 설정 파일 생성/수정: Configure::dump($key, $config = 'default', $keys = array())

- `$key`: 생성할 파일/저장 설정 이름
- `$config`: 데이터를 저장할 reader 이름
- `$keys`: 저장할 최상위 키 목록. 기본값은 모든 키
- Configure 데이터의 전부 또는 일부를 reader가 지원하는 파일/저장소에 덤프함
- 직렬화 형식은 `$config`로 연결된 reader가 결정함
  - 예: 'default'가 `PhpReader`면 `PhpReader`로 로드 가능한 PHP 설정 파일이 생성됨
- Configure의 모든 데이터를 `my_config.php`에 저장

```php
Configure::dump('my_config.php', 'default');
```

- 에러 처리 설정만 저장

```php
Configure::dump('error.php', 'default', array('Error', 'Exception'));
```

- `Configure::load()`로 읽을 수 있는 설정 파일을 수정하거나 덮어쓰는 데 사용 가능
- 2.2에서 추가

#### 런타임 설정 저장: Configure::store($name, $cacheConfig = 'default', $data = null)

- `$name`: 캐시 파일의 저장 키
- `$cacheConfig`: 설정 데이터를 저장할 캐시 설정 이름
- `$data`: 저장할 데이터. null이면 Configure의 모든 데이터 저장
- Configure는 현재 요청 동안의 값만 기억함 → 다음 요청에서 쓰려면 수정한 설정을 저장해야 함

```php
// Store the current configuration in the 'user_1234' key in the 'default' cache.
Configure::store('user_1234', 'default');
```

- 저장된 설정 데이터는 `Cache` 클래스에 보관됨 → `Cache`가 지원하는 모든 저장 엔진 사용 가능

#### 런타임 설정 복원: Configure::restore($name, $cacheConfig = 'default')

- `$name`: 로드할 저장 키
- `$cacheConfig`: 데이터를 읽어 올 캐시 설정

```php
// restore runtime configuration from the cache.
Configure::restore('user_1234', 'default');
```

- 저장할 때와 같은 키, 같은 캐시 설정으로 복원해야 함
- 복원된 정보는 기존 런타임 설정 위에 병합됨

### 커스텀 설정 reader 만들기

- 설정 reader는 확장 가능한 부분 → 애플리케이션이나 플러그인에서 직접 만들 수 있음
- `ConfigReaderInterface`를 구현해야 함
  - 필수 메서드는 `read` 하나 (2.3부터 `dump`도 필요)
- XML 설정 reader 예

```php
// in app/Lib/Configure/MyXmlReader.php
App::uses('Xml', 'Utility');
class MyXmlReader implements ConfigReaderInterface {
    public function __construct($path = null) {
        if (!$path) {
            $path = APP . 'Config' . DS;
        }
        $this->_path = $path;
    }

    public function read($key) {
        $xml = Xml::build($this->_path . $key . '.xml');
        return Xml::toArray($xml);
    }

    // As of 2.3 a dump() method is also required
    public function dump($key, $data) {
        // code to dump data to file
    }
}
```

- `app/Config/bootstrap.php`에서 연결 후 사용

```php
App::uses('MyXmlReader', 'Configure');
Configure::config('xml', new MyXmlReader());
...

Configure::load('my_xml');
```

- 경고: 커스텀 클래스 이름을 `XmlReader`로 짓지 말 것 → PHP 내장 클래스 `XMLReader`와 충돌함
- reader의 `read()`는 `$key`라는 리소스에 담긴 설정 정보를 배열로 반환해야 함

#### ConfigReaderInterface

- 설정 데이터를 읽어 `Configure`에 저장하는 클래스들이 쓰는 인터페이스
- 메서드
  - `read($key)`
  - `dump($key, $data)` - 2.3에서 추가
- `ConfigureException`: 설정 데이터 로드/저장/복원 중 에러가 나면 발생. `ConfigReaderInterface` 구현체는 에러 시 이 예외를 던져야 함

#### 내장 설정 reader

- `PhpReader`
- `IniReader`

### Inflection 설정

- CakePHP 명명 컨벤션 예: 테이블 `big_boxes`, 모델 `BigBox`, 컨트롤러 `BigBoxesController` → 자동 연결
- 단어를 단수형/복수형으로 *inflecting* 하여 연결 관계를 파악함
- 영어 외 언어 사용자 등은 `Inflector`(복수화, 단수화, camelCase, under_score 변환 담당)가 원하는 대로 동작하지 않을 수 있음
  - 예: Foci, Fish 같은 단어를 인식하지 못하는 경우 → 특수 케이스를 직접 알려 줄 수 있음

#### 커스텀 inflection 로드

- `app/Config/bootstrap.php`에서 `Inflector::rules()` 사용

```php
Inflector::rules('singular', array(
    'rules' => array(
        '/^(bil)er$/i' => '\1',
        '/^(inflec|contribu)tors$/i' => '\1ta'
    ),
    'uninflected' => array('singulars'),
    'irregular' => array('spins' => 'spinor')
));
```

- 또는

```php
Inflector::rules('plural', array('irregular' => array('phylum' => 'phyla')));
```

- 지정한 규칙은 `lib/Cake/Utility/Inflector.php`에 정의된 inflection 세트에 병합됨
- 추가한 규칙이 코어 규칙보다 우선함

### CakePHP 부트스트래핑

- 추가 설정이 필요하면 `app/Config/bootstrap.php` 사용
- CakePHP 코어 부트스트래핑 직후에 실행됨
- 적합한 작업
  - 편의 함수 정의
  - 전역 상수 등록
  - 추가 모델, 뷰, 컨트롤러 경로 정의
  - 캐시 설정 생성
  - inflection 설정
  - 설정 파일 로드
- 주의
  - bootstrap 파일에 코드를 추가할 때 MVC 설계 패턴을 유지할 것
  - 컨트롤러에서 쓰려고 포매팅 함수를 여기에 두고 싶어지더라도 참을 것
- 대안: `AppController` 클래스
  - 애플리케이션 모든 컨트롤러의 부모 클래스
  - 컨트롤러 콜백 사용, 모든 컨트롤러가 쓸 메서드 정의에 적합함

## 라우팅 (Routing)

> 원문: https://book.cakephp.org/2/en/development/routing.html

### 개요

- 라우팅: URL을 컨트롤러 액션에 매핑하는 기능
- pretty URL을 더 유연하게 설정하기 위해 추가됨
- 라우트 사용에 Apache mod_rewrite가 필수는 아니지만, 쓰면 주소창이 훨씬 깔끔해짐
- 역방향 라우팅(reverse routing) 개념도 포함
  - 파라미터 배열을 문자열 URL로 역변환함
  - 코드 전체를 고치지 않고 애플리케이션 URL 구조를 리팩터링할 수 있음

### 라우트 설정

- 라우트는 `app/Config/routes.php`에서 설정함
- 이 파일은 라우트를 처리할 때 `Dispatcher`가 include함
- 선언된 라우트는 요청 매칭 시 위에서 아래로 처리됨
  - 라우트 순서가 파싱 결과에 영향을 줌
  - 자주 방문하는 라우트를 가능한 한 위에 두면 매 요청마다 매칭되지 않을 라우트를 검사하는 비용을 줄일 수 있음
- 비슷한 라우트 두 개를 정의하면 먼저 정의한 쪽이 우선함
- 라우트 연결 후 `Router::promote()`로 순서 조정 가능
- 시작용 기본 라우트가 포함되어 있으며, 필요 없으면 비활성화 가능 (기본 라우트 비활성화 참고)

### 기본 라우팅

- 기본 라우트만으로도 상당 부분 커버 가능함
- 요청 URL에 액션 이름을 넣어 직접 접근하고, URL로 액션에 파라미터 전달 가능

```text
// URL pattern default routes:
http://example.com/controller/action/param1/param2/param3
```

- `/posts/view` → `PostsController`의 `view()` 액션
- `/products/view_clearance` → `ProductsController`의 `view_clearance()` 액션
- URL에 액션이 없으면 `index()` 메서드로 간주함
- `/posts/view/25` → `PostsController`의 `view(25)` 호출과 같음
- 플러그인 라우트, prefix 라우트(사용 시)도 기본 제공됨
- 내장 라우트 위치: `Cake/Config/routes.php`
  - 애플리케이션 `routes.php`에서 이를 제거하면 기본 라우팅 비활성화

### 라우트 연결

- `app/Config/routes.php`에서 `Router::connect()`로 직접 라우트 정의
- `connect()`는 최대 3개의 인자를 받음
  - 매칭할 URL
  - 라우트 요소의 기본값
  - URL 요소 매칭을 돕는 정규식 규칙
- 기본 형식

```php
Router::connect(
    'URL',
    array('default' => 'defaultValue'),
    array('option' => 'matchingRegex')
);
```

- 첫 번째 인자: 제어할 URL 형태
  - 슬래시로 구분된 일반 문자열이지만 와일드카드(`*`)나 라우트 요소를 포함할 수 있음
  - 와일드카드를 쓰면 추가 인자를 모두 받겠다는 의미
  - `*`가 없는 라우트는 지정한 템플릿 패턴과 정확히 일치할 때만 매칭됨
- 두 번째 인자: 연관 배열
  - 키는 URL의 라우트 요소 이름 또는 기본 요소(`:controller`, `:action`, `:plugin`)
  - 값은 해당 키의 기본값

```php
Router::connect(
    '/pages/*',
    array('controller' => 'pages', 'action' => 'display')
);
```

- CakePHP 배포판 routes.php에 들어 있는 라우트
- `/pages/`로 시작하는 모든 URL을 `PagesController`의 `display()` 액션으로 넘김
- `/pages/products` 요청 → `PagesController->display('products')`

#### trailing double star (`/**`)

- greedy star `/*` 외에 `/**` 문법도 있음
- URL의 나머지 전체를 하나의 passed argument로 캡처함 → `/`가 포함된 인자를 쓸 때 유용함

```php
Router::connect(
    '/pages/**',
    array('controller' => 'pages', 'action' => 'show')
);
```

- `/pages/the-example-/-and-proof` 요청 → 단일 passed argument `the-example-/-and-proof`
- 2.1에서 추가

#### 기본값으로 라우팅 파라미터 제공

```php
Router::connect(
    '/government',
    array('controller' => 'pages', 'action' => 'display', 5)
);
```

- 두 번째 인자로 기본 파라미터를 정의하는 예
- `/pages/display/5` 대신 `/government`로 링크 가능
- 참고: 대체 라우트를 연결해도 기본 라우트는 계속 동작함 → 같은 콘텐츠에 2개 URL로 접근 가능. 정의한 URL만 쓰려면 기본 라우트를 비활성화해야 함

#### 컨트롤러 별칭

- `/users/some_action/5` 대신 `/cooks/some_action/5`로 접근하고 싶을 때

```php
Router::connect(
    '/cooks/:action/*', array('controller' => 'users')
);
```

- `/cooks/`로 시작하는 URL을 users 컨트롤러로 보냄
- 호출할 액션은 `:action` 파라미터 값으로 결정됨
- greedy star → 추가 위치 인자를 모두 받아 Passed Arguments 배열로 제공함
- URL 생성에도 라우트가 사용됨
  - `array('controller' => 'users', 'action' => 'some_action', 5)` → 위 라우트가 첫 매칭이면 `/cooks/some_action/5` 출력
- greedy 템플릿에 매칭된 URL에서는 기본적으로 모든 named/passed 인자가 추출됨
  - 어떤 named 인자를 파싱할지는 `Router::connectNamed()`로 설정 가능

### 라우트 요소 (Route Elements)

- 직접 라우트 요소를 지정해 컨트롤러 액션 파라미터가 URL의 어디에 위치할지 정의 가능
- 요청 시 라우트 요소 값은 컨트롤러의 `$this->request->params`에 들어감
- named 파라미터와의 차이
  - named 파라미터(`/controller/action/name:value`) → `$this->request->params['named']`
  - 커스텀 라우트 요소 → `$this->request->params`
- 커스텀 라우트 요소에 정규식을 지정할 수 있음 → URL 형식이 올바른지 판단
- 정규식을 지정하지 않으면 `/`가 아닌 모든 문자가 파라미터의 일부로 취급됨

```php
Router::connect(
    '/:controller/:id',
    array('action' => 'view'),
    array('id' => '[0-9]+')
);
```

- `/controllername/:id` 형태로 아무 컨트롤러의 모델을 조회하는 라우트
- `:controller`는 기본 라우트 요소 → 라우터가 컨트롤러 이름 매칭 방법을 앎
- `:id`는 커스텀 라우트 요소 → 세 번째 인자로 매칭 정규식을 지정해야 함
- 참고: 라우트 요소 패턴에 캡처 그룹이 있으면 안 됨 → Router가 정상 동작하지 않음
- `/apples/5` 요청 = `/apples/view/5` 요청 → `ApplesController::view()` 호출
  - view()에서는 `$this->request->params['id']`로 ID 접근

#### 컨트롤러 이름 없이 액션 매핑

- 애플리케이션에 컨트롤러가 하나뿐이고 URL에 컨트롤러 이름을 노출하지 않으려는 경우
  - 예: `/home/demo` 대신 `/demo`

```php
Router::connect('/:action', array('controller' => 'home'));
```

#### 대소문자 무시

- 정규식 인라인 수정자 사용

```php
Router::connect(
    '/:userShortcut',
    array('controller' => 'teachers', 'action' => 'profile', 1),
    array('userShortcut' => '(?i:principal)')
);
```

#### 날짜 형태 라우트

```php
Router::connect(
    '/:controller/:year/:month/:day',
    array('action' => 'index'),
    array(
        'year' => '[12][0-9]{3}',
        'month' => '0[1-9]|1[012]',
        'day' => '0[1-9]|[12][0-9]|3[01]'
    )
);
```

- 라우트 요소 4개 사용, 첫 번째는 기본 요소 `:controller`
- 기본값: 컨트롤러와 상관없이 `index()` 액션 호출
- 숫자 형태의 년, 월, 일에 매칭되는 정규식 지정
- 정규식에서 괄호(그룹)는 지원하지 않음 → 위처럼 대안(`|`)은 가능하지만 괄호로 묶을 수는 없음
- `/articles/2007/02/01`, `/posts/2004/11/16` 등에 매칭 → 각 컨트롤러의 index()로 전달, 날짜 파라미터는 `$this->request->params`에 들어감

#### 특별한 의미를 가진 라우트 요소

- 해당 의미가 필요할 때만 사용할 것
  - `controller` - 라우트의 컨트롤러 이름
  - `action` - 라우트의 컨트롤러 액션 이름
  - `plugin` - 컨트롤러가 위치한 플러그인 이름
  - `prefix` - Prefix 라우팅에 사용
  - `ext` - 파일 확장자 라우팅에 사용

### 액션에 파라미터 전달

- 라우트 요소를 passed argument로도 넘기고 싶을 때 `Router::connect()` 세 번째 인자의 `pass` 사용

```php
// SomeController.php
public function view($articleId = null, $slug = null) {
    // some code here...
}

// routes.php
Router::connect(
    '/blog/:id-:slug', // E.g. /blog/3-CakePHP_Rocks
    array('controller' => 'blog', 'action' => 'view'),
    array(
        // order matters since this will simply map ":id" to
        // $articleId in your action
        'pass' => array('id', 'slug'),
        'id' => '[0-9]+'
    )
);
```

- `pass` 순서가 중요함 → `:id`가 그대로 `$articleId`에 매핑됨
- 역방향 라우팅으로 URL 배열을 넘기면 라우트 정의대로 URL이 만들어짐

```php
// view.ctp
// this will return a link to /blog/3-CakePHP_Rocks
echo $this->Html->link('CakePHP Rocks', array(
    'controller' => 'blog',
    'action' => 'view',
    'id' => 3,
    'slug' => 'CakePHP_Rocks'
));
```

### 라우트별 Named 파라미터

- 전역 제어는 `Router::connectNamed()`, 라우트 단위 제어는 `Router::connect()` 세 번째 인자의 `named` 키 사용

```php
Router::connect(
    '/:controller/:action/*',
    array(),
    array(
        'named' => array(
            'wibble',
            'fish' => array('action' => 'index'),
            'fizz' => array('controller' => array('comments', 'other')),
            'buzz' => 'val-[\d]+'
        )
    )
);
```

- 규칙별 의미
  - `'wibble'`: 추가 정보 없음 → 이 라우트에 매칭되는 URL에서 발견되면 항상 파싱됨
  - `'fish'`: `action` 조건 배열 → 액션이 index일 때만 named 파라미터로 파싱됨
  - `'fizz'`: 컨트롤러 2개를 담은 조건 배열 → 컨트롤러가 배열 중 하나와 일치할 때만 파싱됨
  - `'buzz'`: 문자열 조건 → 정규식 조각으로 취급, 패턴에 맞는 값만 파싱됨
- named 파라미터가 조건에 맞지 않으면 named 파라미터 대신 passed argument로 취급됨

### Prefix 라우팅

- 관리자용 섹션이 필요한 경우가 많음 → `/admin/users/edit/5` 같은 특별한 URL
- 코어 설정 파일에서 `Routing.prefixes`로 prefix 설정
  - 라우터 관련 기능이지만 설정 위치는 `app/Config/core.php`

```php
Configure::write('Routing.prefixes', array('admin'));
```

- 컨트롤러에서 `admin_` 접두사가 붙은 액션이 호출됨
  - `/admin/users/edit/5` → `UsersController::admin_edit(5)`
  - 뷰 파일: `app/View/Users/admin_edit.ctp`
- `/admin` URL을 pages 컨트롤러의 `admin_index` 액션에 매핑

```php
Router::connect(
    '/admin',
    array('controller' => 'pages', 'action' => 'index', 'admin' => true)
);
```

- 여러 prefix 사용 가능

```php
Configure::write('Routing.prefixes', array('admin', 'manager'));
```

- 설정된 각 prefix마다 다음 라우트가 자동 생성됨

```php
Router::connect(
    "/{$prefix}/:plugin/:controller",
    array('action' => 'index', 'prefix' => $prefix, $prefix => true)
);
Router::connect(
    "/{$prefix}/:plugin/:controller/:action/*",
    array('prefix' => $prefix, $prefix => true)
);
Router::connect(
    "/{$prefix}/:controller",
    array('action' => 'index', 'prefix' => $prefix, $prefix => true)
);
Router::connect(
    "/{$prefix}/:controller/:action/*",
    array('prefix' => $prefix, $prefix => true)
);
```

- admin과 마찬가지로 모든 prefix 액션은 prefix 이름을 접두사로 가짐
  - `/manager/posts/add` → `PostsController::manager_add()`
- 현재 prefix는 컨트롤러에서 `$this->request->prefix`로 확인 가능
- HTML 헬퍼로 링크를 만들면 prefix 호출 유지에 도움이 됨

```php
// Go into a prefixed route.
echo $this->Html->link(
    'Manage posts',
    array('manager' => true, 'controller' => 'posts', 'action' => 'add')
);

// leave a prefix
echo $this->Html->link(
    'View Post',
    array('manager' => false, 'controller' => 'posts', 'action' => 'view', 5)
);
```

### 플러그인 라우팅

- **plugin** 키 사용. URL 배열에 plugin 키를 넣어 플러그인으로 향하는 링크 생성

```php
echo $this->Html->link(
    'New todo',
    array('plugin' => 'todo', 'controller' => 'todo_items', 'action' => 'create')
);
```

- 현재 요청이 플러그인 요청인데 플러그인이 없는 링크를 만들려면

```php
echo $this->Html->link(
    'New todo',
    array('plugin' => null, 'controller' => 'users', 'action' => 'profile')
);
```

- `plugin => null` → 플러그인에 속하지 않는 링크를 만든다는 의미

### 파일 확장자

- 라우트에서 여러 파일 확장자를 처리하려면 routes 설정에 한 줄 추가

```php
Router::parseExtensions('html', 'rss');
```

- 매칭되는 파일 확장자를 제거한 뒤 나머지를 파싱함
- `/page/title-of-page.html` 같은 URL을 만들려면

```php
Router::connect(
    '/page/:title',
    array('controller' => 'pages', 'action' => 'view'),
    array(
        'pass' => array('title')
    )
);
```

- 이 라우트로 되돌아가는 링크 생성

```php
$this->Html->link(
    'Link title',
    array(
        'controller' => 'pages',
        'action' => 'view',
        'title' => 'super-article',
        'ext' => 'html'
    )
);
```

- 파일 확장자는 `RequestHandlerComponent`가 콘텐츠 타입 기반 자동 뷰 전환에 사용함

### 라우트 매칭 시 추가 조건

- 특정 요청/환경 설정에 따라 URL을 제한하고 싶을 때 사용 (예: REST 라우팅)
- `Router::connect()`의 `$defaults` 인자에 추가 조건 지정
- 기본 제공 환경 조건 3가지 (커스텀 라우트 클래스로 추가 가능)
  - `[type]` - 특정 콘텐츠 타입 요청만 매칭
  - `[method]` - 특정 HTTP 메서드 요청만 매칭
  - `[server]` - `$_SERVER['SERVER_NAME']`이 주어진 값과 같을 때만 매칭

```php
Router::connect(
    "/:controller/:id",
    array("action" => "edit", "[method]" => "PUT"),
    array("id" => "[0-9]+")
);
```

- 위 라우트는 `PUT` 요청에만 매칭됨

### Passed Arguments

- 요청 시 사용되는 추가 인자 또는 경로 세그먼트. 주로 컨트롤러 메서드에 파라미터 전달용

```
http://localhost/calendars/view/recent/mark
```

- `recent`, `mark` 모두 `CalendarsController::view()`의 passed argument
- 컨트롤러에 전달되는 3가지 방식
  - 호출되는 액션 메서드의 인자
  - `$this->request->params['pass']` (숫자 인덱스 배열)
  - `$this->passedArgs` (두 번째와 동일)
- 커스텀 라우트에서는 특정 파라미터를 강제로 passed argument로 보낼 수도 있음

```text
CalendarsController extends AppController {
    public function view($arg1, $arg2) {
        debug(func_get_args());
    }
}
```

- 출력

```text
Array
(
    [0] => recent
    [1] => mark
)
```

- 같은 데이터를 컨트롤러, 뷰, 헬퍼에서 `$this->request->params['pass']`와 `$this->passedArgs`로 접근 가능
- 인덱스는 URL에 나타난 순서 기준

```php
debug($this->request->params['pass']);
debug($this->passedArgs);
```

- 참고: `$this->passedArgs`에는 named 파라미터가 passed argument와 섞여 들어 있을 수 있음
- routing array로 URL 생성 시, 문자열 키 없는 값으로 passed argument 추가

```text
array('controller' => 'posts', 'action' => 'view', 5)
```

- `5`는 숫자 키이므로 passed argument로 취급됨

### Named 파라미터

- URL로 이름 붙은 파라미터와 값 전송 가능
- `/posts/view/title:first/category:general` → PostsController의 view() 호출
  - title, category 값은 `$this->params['named']`에 있음
  - `$this->passedArgs`에도 있음
  - 둘 다 이름을 인덱스로 접근. 생략된 named 파라미터는 설정되지 않음
- 참고: 무엇이 named 파라미터로 파싱될지는 `Router::connectNamed()`가 제어함 → 역방향 라우팅이나 파싱이 제대로 안 되면 `Router`에 알려 줘야 함
- 기본 라우트 기준 예시

```php
URL to controller action mapping using default routes:

URL: /monkeys/jump
Mapping: MonkeysController->jump();

URL: /products
Mapping: ProductsController->index();

URL: /tasks/view/45
Mapping: TasksController->view(45);

URL: /donations/view/recent/2001
Mapping: DonationsController->view('recent', '2001');

URL: /contents/view/chapter:models/section:associations
Mapping: ContentsController->view();
$this->passedArgs['chapter'] = 'models';
$this->passedArgs['section'] = 'associations';
$this->params['named']['chapter'] = 'models';
$this->params['named']['section'] = 'associations';
```

- 커스텀 라우트에서 흔한 함정: named 파라미터를 쓰면 커스텀 라우트가 깨짐
  - Router는 named 파라미터인지 라우트 파라미터인지 구분할 수 없어 기본적으로 라우트 파라미터로 가정함
  - 해결: 어떤 파라미터가 named 파라미터인지 Router에 알림

```php
Router::connectNamed(array('chapter', 'section'));
```

- chapter, section 파라미터의 역방향 라우팅이 올바르게 동작함
- routing array로 URL 생성 시 이름과 일치하는 문자열 키로 named 파라미터 추가

```text
array('controller' => 'posts', 'action' => 'view', 'chapter' => 'association')
```

- 'chapter'는 정의된 라우트 요소와 일치하지 않으므로 named 파라미터로 취급됨
- 참고: named 파라미터와 라우트 요소는 같은 키 공간을 공유함 → 같은 키를 양쪽에 재사용하지 말 것

#### 배열 형태 named 파라미터

- GET 파라미터의 배열 문법과 비슷하게 생성/파싱 가능

```php
$url = Router::url(array(
    'controller' => 'posts',
    'action' => 'index',
    'filter' => array(
        'published' => 1,
        'frontpage' => 1
    )
));
```

- 생성 URL: `/posts/index/filter[published]:1/filter[frontpage]:1`
- 파싱 후 컨트롤러 passedArgs에 배열로 저장됨

```php
$this->passedArgs['filter'] = array(
    'published' => 1,
    'frontpage' => 1
);
```

- 깊게 중첩된 배열도 가능

```php
$url = Router::url(array(
    'controller' => 'posts',
    'action' => 'search',
    'models' => array(
        'post' => array(
            'order' => 'asc',
            'filter' => array(
                'published' => 1
            )
        ),
        'comment' => array(
            'order' => 'desc',
            'filter' => array(
                'spam' => 0
            )
        ),
    ),
    'users' => array(1, 2, 3)
));
```

- 생성되는 긴 URL (가독성을 위해 줄바꿈)

```
posts/search
  /models[post][order]:asc/models[post][filter][published]:1
  /models[comment][order]:desc/models[comment][filter][spam]:0
  /users[]:1/users[]:2/users[]:3
```

- 컨트롤러에 전달되는 배열은 라우터에 넘긴 배열과 일치함

```php
$this->passedArgs['models'] = array(
    'post' => array(
        'order' => 'asc',
        'filter' => array(
            'published' => 1
        )
    ),
    'comment' => array(
        'order' => 'desc',
        'filter' => array(
            'spam' => 0
        )
    ),
);
```

#### Named 파라미터 제어

- 라우트 단위 또는 전역(`Router::connectNamed()`)으로 제어
- named 파라미터를 전혀 파싱하지 않음

```php
Router::connectNamed(false);
```

- CakePHP 페이지네이션용 기본 파라미터만 파싱

```php
Router::connectNamed(false, array('default' => true));
```

- page 파라미터 값이 숫자일 때만 파싱

```php
Router::connectNamed(
    array('page' => '[\d]+'),
    array('default' => false, 'greedy' => false)
);
```

- page 파라미터는 항상 파싱

```php
Router::connectNamed(
    array('page'),
    array('default' => false, 'greedy' => false)
);
```

- 현재 액션이 'index'일 때만 page 파라미터 파싱

```php
Router::connectNamed(
    array('page' => array('action' => 'index')),
    array('default' => false, 'greedy' => false)
);
```

- 현재 액션이 'index'이고 컨트롤러가 'pages'일 때만 page 파라미터 파싱

```php
Router::connectNamed(
    array('page' => array('action' => 'index', 'controller' => 'pages')),
    array('default' => false, 'greedy' => false)
);
```

- `connectNamed()` 옵션
  - `greedy` - true면 모든 named 파라미터를 파싱, false면 연결된 named 파라미터만 파싱
  - `default` - true면 기본 named 파라미터 세트를 병합
  - `reset` - true면 기존 규칙을 지우고 새로 시작
  - `separator` - named 파라미터의 키와 값 구분 문자열 변경. 기본값 `:`

### 역방향 라우팅 (Reverse Routing)

- 코드 전체를 수정하지 않고 URL 구조를 쉽게 바꾸기 위한 기능
- routing array로 URL을 정의해 두면 나중에 라우트만 설정해도 생성 URL이 자동으로 바뀜
- 문자열로 URL을 만드는 경우

```php
$this->Html->link('View', '/posts/view/' . $id);
```

- 나중에 `/posts`를 'articles'로 바꾸려면 애플리케이션 전체에서 URL을 바꿔야 함
- 배열로 정의한 경우

```php
$this->Html->link(
    'View',
    array('controller' => 'posts', 'action' => 'view', $id)
);
```

- URL을 바꿀 때 라우트만 정의하면 들어오는 URL 매핑과 생성되는 URL이 함께 바뀜
- 배열 URL에서 특수 키로 쿼리 스트링과 fragment 지정 가능

```php
Router::url(array(
    'controller' => 'posts',
    'action' => 'index',
    '?' => array('page' => 1),
    '#' => 'top'
));

// will generate a URL like.
/posts/index?page=1#top
```

### 리다이렉트 라우팅

- 들어오는 라우트에 HTTP 30x 리다이렉트를 발생시켜 다른 URL로 보냄
- 리소스가 이동했음을 클라이언트에 알리고, 같은 콘텐츠에 URL 두 개를 노출하고 싶지 않을 때 유용함
- 일반 라우트와 달리 매칭되면 실제 헤더 리다이렉트를 수행함
- 목적지는 애플리케이션 내부 또는 외부 위치 모두 가능

```php
Router::redirect(
    '/home/*',
    array('controller' => 'posts', 'action' => 'view'),
    // or array('persist'=>array('id')) for default routing where the
    // view action expects $id as an argument
    array('persist' => true)
);
```

- `/home/*`를 `/posts/view`로 리다이렉트하고 파라미터도 넘김
- 배열 목적지를 쓰면 다른 라우트를 이용해 리다이렉트 대상 URL을 결정할 수 있음
- 외부 위치로는 문자열 URL 사용

```php
Router::redirect('/posts/*', 'https://google.com', array('status' => 302));
```

- `/posts/*`를 HTTP 302로 `https://google.com`에 리다이렉트

### 기본 라우트 비활성화

- 모든 라우트를 직접 정의했고 검색 엔진의 중복 콘텐츠 페널티를 피하려면 기본 라우트를 routes.php에서 삭제함
- 명시적으로 연결하지 않은 URL에 접근하면 에러를 반환하게 됨

### 커스텀 라우트 클래스

- 개별 라우트의 요청 파싱과 역방향 라우팅 처리 방식을 확장/변경
- `app/Routing/Route`에 만들고 `CakeRoute`를 상속함
- `match()`와 `parse()` 중 하나 또는 둘 다 구현
  - `parse()`: 요청 파싱
  - `match()`: 역방향 라우팅 처리
- 라우트 생성 시 `routeClass` 옵션으로 지정하고, 사용 전에 파일을 로드해야 함

```php
App::uses('SlugRoute', 'Routing/Route');

Router::connect(
     '/:slug',
     array('controller' => 'posts', 'action' => 'view'),
     array('routeClass' => 'SlugRoute')
);
```

- `SlugRoute` 인스턴스가 생성되어 커스텀 파라미터 처리를 구현할 수 있음

### Router API

#### Router::connect($route, $defaults = array(), $options = array())

- `$route`: 라우트 템플릿 문자열
- `$defaults`: 기본 라우트 파라미터 배열. 동적이지 않은 라우팅 파라미터 제공에도 사용
- `$options`: 라우트의 이름 붙은 요소와 매칭 정규식 배열
  - 어떤 라우트 파라미터를 passed argument로 옮길지, 커스텀 라우트 클래스 이름 등 추가 파라미터도 포함
- 라우트는 본질적으로 요청을 목적지에 매칭하는 정규식 집합임

```php
Router::connect('/:controller/:action/*');
```

- 첫 번째는 컨트롤러 이름, 두 번째는 액션 이름
- `/*`로 greedy 라우트가 됨 → `/posts/index`뿐 아니라 `/posts/edit/1/foo/bar`도 매칭

```php
Router::connect(
    '/home-page',
    array('controller' => 'pages', 'action' => 'display', 'home')
);
```

- 라우트 파라미터 기본값 사용, 정적 라우트에 라우팅 파라미터 제공

```php
Router::connect(
    '/:lang/:controller/:action/:id',
    array(),
    array('id' => '[0-9]+', 'lang' => '[a-z]{3}')
);
```

- 커스텀 라우트 파라미터 연결과 패턴 지정
- 패턴에 캡처 그룹은 필요 없음 → 라우트 파라미터마다 하나씩 자동 추가됨
- `$options`의 특수 키
  - `pass` - 라우트 파라미터 중 pass 배열로 옮길 것 정의. pass에 추가하면 일반 라우트 배열에서는 제거됨. 예: `'pass' => array('slug')`
  - `persist` - 새 URL 생성 시 자동으로 포함할 라우트 파라미터 정의. URL에서 재정의하거나 `false`로 설정해 제거 가능. 예: `'persist' => array('lang')`
  - `routeClass` - 커스텀 라우팅 클래스로 파싱/역방향 라우팅 확장. 예: `'routeClass' => 'SlugRoute'`
  - `named` - 라우트 단위 named 파라미터 설정. `Router::connectNamed()`와 같은 옵션 사용

#### Router::redirect($route, $url, $options = array())

- `$route`: 리다이렉트할 URL을 정하는 라우트 템플릿
- `$url`: 리다이렉트 목적지. routing array 또는 문자열 URL
- `$options`: 리다이렉트 옵션 배열
- 새 리다이렉트 Route를 연결함

#### Router::connectNamed($named, $options = array())

- `$named`: named 파라미터 목록. 값이 매칭 정규식 문자열 또는 배열인 키/값 쌍도 허용
- `$options`: `separator`, `greedy`, `reset`, `default` 설정 제어
- 들어오는 URL에서 파싱할 named 파라미터 지정. 기본적으로 모든 named 파라미터를 파싱함

#### Router::promote($which = null)

- `$which`: 이동할 라우트의 0부터 시작하는 인덱스. 라우트 3개가 추가되었으면 마지막은 2
- 라우트(기본값은 마지막으로 추가된 라우트)를 목록 맨 앞으로 올림

#### Router::url($url = null, $full = false)

- `$url`: "/products/edit/92", "/presidents/elect/4" 같은 Cake 상대 URL 또는 routing array
- `$full`
  - (boolean) true면 full base URL을 앞에 붙임
  - 배열이면 다음 키 허용
    - `escape` - HTML에 삽입할 URL 생성 시 쿼리 스트링의 `&`를 이스케이프
    - `full` - true면 full base URL을 앞에 붙임
- 지정한 액션의 URL을 생성함. `$url` 값에 따른 동작
  - 비어 있음 → 현재 컨트롤러/액션의 주소
  - `'/'` → 애플리케이션 base URL
  - 컨트롤러/액션 조합 → 해당 URL
- 최종 URL에 영향을 주는 특수 파라미터
  - `base` - false면 생성 URL에서 base 경로 제거. 애플리케이션이 루트 디렉터리에 있지 않을 때 'CakePHP 상대' URL 생성에 사용. requestAction 사용 시 필요함
  - `?` - 쿼리 스트링 파라미터 배열
  - `#` - URL hash fragment 설정
  - `full_base` - true면 `Router::fullBaseUrl()` 값을 앞에 붙임

#### Router::mapResources($controller, $options = array())

- 지정 컨트롤러에 REST 리소스 라우트를 생성함 (REST 섹션 참고)

#### Router::parseExtensions($types)

- routes.php에서 애플리케이션이 지원하는 파일 확장자 선언
- 인자 없이 호출하면 모든 확장자 지원

#### Router::setExtensions($extensions, $merge = true)

- 2.2에서 추가
- 유효 확장자 설정/추가. 확장자를 파싱하려면 여전히 `Router::parseExtensions()` 호출 필요

#### Router::defaultRouteClass($classname)

- 2.1에서 추가
- 이후 연결되는 라우트에 쓸 기본 라우트 클래스 설정

#### Router::fullBaseUrl($url = null)

- 2.4에서 추가
- URL 생성에 쓰는 base URL 조회/설정. 설정 시 프로토콜을 포함한 정규화 도메인 이름을 넣어야 함
- 이 메서드로 값을 설정하면 `Configure`의 `App.fullBaseUrl`도 갱신됨

#### CakeRoute

- `CakeRoute::parse($url)`
- `CakeRoute::match($url)`
- `CakeRoute::compile()`

## Dispatcher 필터

> 원문: https://book.cakephp.org/2/en/development/dispatch-filters.html

### 개요

- 2.2에서 추가
- 컨트롤러 코드 실행 전, 또는 응답을 클라이언트에 보내기 직전에 코드를 실행하고 싶은 경우가 있음
  - 응답 캐싱, 헤더 조정, 특수 인증
  - 전체 요청 디스패치 사이클보다 짧은 시간에 핵심 API 응답 제공
- 디스패치 사이클에 필터를 붙이는 확장 가능한 인터페이스 제공
  - 요청마다 쌓을 수 있는 서비스/루틴을 제공하는 미들웨어 계층과 유사함
  - 이를 Dispatcher Filters라고 부름

### 필터 설정

- 보통 `bootstrap.php`에서 설정하지만, 요청 디스패치 전이면 다른 설정 파일에서 로드해도 됨
- `Configure` 클래스의 특수 키 `Dispatcher.filters`로 추가/제거
- 기본으로 모든 요청에 활성화된 필터

```php
Configure::write('Dispatcher.filters', array(
    'AssetDispatcher',
    'CacheDispatcher'
));
```

- 배열의 각 값은 클래스 이름 → 인스턴스화되어 디스패처 레벨 이벤트의 리스너로 추가됨
- `AssetDispatcher`
  - 요청이 테마나 플러그인 애셋 파일(CSS, JavaScript, 이미지 등, 플러그인 webroot 또는 테마 webroot에 있는 파일)을 가리키는지 확인
  - 찾으면 파일을 서빙하고 나머지 디스패치 사이클을 중단함
- `CacheDispatcher`
  - `Cache.check` 설정이 켜져 있으면 비슷한 요청의 응답이 파일 시스템에 캐시되어 있는지 확인
  - 캐시가 있으면 즉시 서빙함
- 두 필터 모두 이후 코드 실행을 멈추고 바로 응답을 보내는 역할이지만, 필터의 역할이 이것에 한정되지는 않음
- 직접 만든 클래스 이름도 추가 가능, 정의 순서대로 실행됨

#### callable로 필터 지정

- `DispatcherFilter` 클래스를 쓰지 않는 방법

```php
Configure::write('Dispatcher.filters', array(
    'my-filter' => array(
        'callable' => array($classInstance, 'methodName'),
        'on' => 'after'
    )
));
```

- `call_user_func`로 실행할 수 있는 모든 PHP callback 타입 가능
- 예외: 문자열은 함수 이름이 아니라 클래스 이름으로 취급됨
- PHP 5.3 사용자는 익명 함수도 필터로 붙일 수 있음

```php
Configure::write('Dispatcher.filters', array(
   'my-filter' => array('callable' => function($event) {...}, 'on' => 'before'),
   //more filters here
));
```

- `on` 키: `before` 또는 `after`만 유효 → 컨트롤러 코드 실행 전/후 실행 여부

#### 우선순위

- `callable` 키로 정의할 때 `priority` 지정 가능, 지정하지 않으면 기본값 `10`
- 다른 필터보다 먼저 실행하려면 더 낮은 숫자 지정

```php
Configure::write('Dispatcher.filters', array(
   'my-filter' => array(
        'callable' => function($event) {...},
        'on' => 'before',
        'priority' => 5
    ),
    'other-filter' => array(
        'callable' => array($class, 'method'),
        'on' => 'after',
        'priority' => 1
    ),
   //more filters here
));
```

- 우선순위를 지정하면 선언 순서는 의미 없음 (같은 우선순위끼리만 선언 순서 적용)
- 클래스 이름으로 정의한 필터는 인라인으로 우선순위 지정 불가 (아래 필터 클래스 참고)

#### 플러그인 필터

- 플러그인 표기법으로 플러그인에 있는 필터 지정 가능

```php
Configure::write('Dispatcher.filters', array(
    'MyPlugin.MyFilter',
));
```

- 테마/플러그인 애셋을 더 고급스럽거나 빠른 방식으로 서빙하거나, 내장 전체 페이지 캐싱을 쓰지 않는다면 기본 필터를 제거해도 됨

#### 필터에 설정 전달

- 생성자 파라미터나 설정을 넘기려면 설정 배열 사용

```php
Configure::write('Dispatcher.filters', array(
    'MyAssetFilter' => array('service' => 'google.com')
));
```

- 필터 키가 유효한 클래스 이름이면 값 배열이 디스패치 필터에 전달됨
- 기본 클래스가 클래스의 기본값과 병합한 뒤 `$settings` 속성에 할당함
- 2.5에서 변경: 2.5부터 디스패치 필터에 생성자 설정 전달 가능

### 필터 클래스

- 설정에서 클래스 이름으로 정의한 필터는 CakePHP `Routing` 디렉터리의 `DispatcherFilter`를 상속해야 함
- 특정 URL에 'Hello World'로 응답하는 필터 예

```php
App::uses('DispatcherFilter', 'Routing');
class HelloWorldFilter extends DispatcherFilter {

    public $priority = 9;

    public function beforeDispatch(CakeEvent $event) {
        $request = $event->data['request'];
        $response = $event->data['response'];

        if ($request->url === 'hello-world') {
            $response->body('Hello World');
            $event->stopPropagation();
            return $response;
        }
    }
}
```

- 파일 위치: `app/Routing/Filter/HelloWorldFilter.php`, bootstrap에서 설정
- `$priority`
  - 필터 클래스는 `$priority` 속성으로만 실행 순서 지정 가능
  - 기본값 10 → Router가 요청을 파싱한 *후에* 실행됨
  - 위 예에서는 해당 URL에 응답할 컨트롤러가 없을 것이므로 9로 지정함
- 오버라이드 가능한 메서드
  - `beforeDispatch`: 컨트롤러 실행 전
  - `afterDispatch`: 컨트롤러 실행 후
- 두 메서드 모두 `CakeEvent` 객체를 받음
  - `data` 속성에 `request`, `response`(`CakeRequest`, `CakeResponse` 인스턴스)와 `additionalParams` 배열 포함
  - `additionalParams`는 `requestAction` 호출 시 내부 디스패치에 쓰이는 정보
- `$response` 객체를 반환 → Dispatcher가 컨트롤러를 인스턴스화하지 않고 바로 클라이언트에 응답함
- `$event->stopPropagation()` → 이후 필터 실행 방지

#### 응답 헤더 변경 필터

- `PagesController`가 서빙하는 공개 페이지의 응답 헤더 변경

```php
App::uses('DispatcherFilter', 'Routing');
class HttpCacheFilter extends DispatcherFilter {

    public function afterDispatch(CakeEvent $event) {
        $request = $event->data['request'];
        $response = $event->data['response'];

        if ($request->params['controller'] !== 'pages') {
            return;
        }
        if ($response->statusCode() === 200) {
            $response->sharable(true);
            $response->expires(strtotime('+1 day'));
        }
    }
}
```

- pages 컨트롤러의 모든 응답에 1일 뒤 만료 헤더를 보냄
- 컨트롤러에서도 할 수 있는 일이지만 필터 활용 예시임
- 응답을 바꾸는 대신 `Cache` 클래스로 캐시하고 `beforeDispatch`에서 서빙하는 방식도 가능

### 인라인 필터

- 익명 함수(PHP 5.3+)로 게시물 목록을 JSON으로 서빙하는 예
- 원래는 컨트롤러와 `JsonView` 사용을 권장하지만, 핵심 API 엔드포인트에서 몇 밀리초를 아껴야 하는 경우를 가정함

```php
$postsList = function($event) {
    if ($event->data['request']->url !== 'posts/recent.json') {
        return;
    }
    App::uses('ClassRegistry', 'Utility');
    $postModel = ClassRegistry::init('Post');
    $event->data['response']->body(json_encode($postModel->find('recent')));
    $event->stopPropagation();
    return $event->data['response'];
};

Configure::write('Dispatcher.filters', array(
    'AssetDispatcher',
    'CacheDispatcher',
    'recent-posts' => array(
        'callable' => $postsList,
        'priority' => 9,
        'on'=> 'before'
    )
));
```

- 우선순위 `9` → CakePHP 내부 라우팅 등 커스텀/코어 필터의 다른 로직을 건너뜀
- 주의
  - 남용하면 애플리케이션 유지보수가 매우 어려워짐
  - 모든 URL마다 응답 핸들러를 필터로 추가하는 것은 좋은 사용법이 아님
  - 요청 처리 코드는 보통 컨트롤러와 컴포넌트가 더 적합함

## 세션 (Sessions)

> 원문: https://book.cakephp.org/2/en/development/sessions.html

### 개요

- PHP 기본 `session` 확장 위에 래퍼와 유틸리티 기능 제공
- 세션으로 요청 간 고유 사용자를 식별하고 사용자별 영속 데이터를 저장함
- 쿠키와 달리 세션 데이터는 클라이언트 측에서 접근 불가
- CakePHP에서는 `$_SESSION` 직접 사용을 피하고 Session 클래스 사용을 권장함

### 세션 설정

- 세션 설정은 `Configure`의 최상위 `Session` 키에 저장됨
- 옵션
  - `Session.cookie` - 세션 쿠키 이름 변경
  - `Session.timeout` - CakePHP 세션 핸들러가 세션을 만료시키기까지의 시간(*분*)
    - `Session.autoRegenerate`에 영향을 주며 CakeSession이 처리함
  - `Session.cookieTimeout` - 세션 쿠키 만료까지의 시간(*분*)
    - 정의하지 않으면 `Session.timeout`과 같은 값 사용
    - 세션 쿠키에 영향을 주며 PHP 자체가 처리함
  - `Session.checkAgent` - 매 요청마다 user agent 확인 여부. 불일치하면 세션 파기
  - `Session.autoRegenerate` - 세션 자동 갱신과 잦은 세션 ID 변경 활성화
    - 세션의 `Config.countdown` 값으로 요청 수를 추적함
    - countdown이 0이 되면 세션 ID 재생성
    - 보안상 세션 ID를 자주 바꿔야 하는 애플리케이션에 적합함
    - 재생성까지 필요한 요청 수는 `CakeSession::$requestCountdown`으로 조정
  - `Session.defaults` - 내장 기본 세션 설정 중 하나를 기반으로 사용
  - `Session.handler` - 커스텀 세션 핸들러 정의
    - 코어의 database, cache 세션 핸들러가 이 방식을 씀
    - 이전 버전의 `Session.save`를 대체함
  - `Session.ini` - 추가 세션 ini 설정 지정
    - `Session.handler`와 함께 이전 버전의 커스텀 세션 처리 기능을 대체함
  - `Session.cacheLimiter` - 세션 쿠키에 쓰이는 cache control 헤더 정의. 기본값 `must-revalidate`
    - 2.8.0에서 추가 → 2.5.2에서는 사용 불가

#### SSL과 세션

- 애플리케이션이 SSL 프로토콜이면 기본적으로 `session.cookie_secure`를 true로 설정함
- SSL과 비SSL 양쪽에서 서빙하면 세션이 사라지는 문제가 생길 수 있음 → 양쪽에서 세션이 필요하면 비활성화

```php
Configure::write('Session', array(
    'defaults' => 'php',
    'ini' => array(
        'session.cookie_secure' => false
    )
));
```

#### 쿠키 경로

- 2.0에서 세션 쿠키 경로 기본값은 `/`
- 변경하려면 `session.cookie_path` ini 플래그를 애플리케이션 디렉터리 경로로 지정

```php
Configure::write('Session', array(
    'defaults' => 'php',
    'ini' => array(
        'session.cookie_path' => '/app/dir'
    )
));
```

#### gc_maxlifetime 주의

- PHP 기본 세션 설정을 쓰는 경우 `session.gc_maxlifetime`이 timeout 설정을 덮어쓸 수 있음
- 기본값은 24분 → 긴 세션을 쓰려면 ini 설정을 맞춰야 함

```php
Configure::write('Session', array(
    'defaults' => 'php',
    'timeout' => 2160, // 36 hours
    'ini' => array(
        'session.gc_maxlifetime' => 129600 // 36 hours
    )
));
```

### 내장 세션 핸들러와 설정

- 내장 세션 설정을 기반으로 쓰거나 완전히 커스텀 구현 가능
- `defaults` 키에 기본 설정 이름을 지정하고, 하위 설정을 선언해 덮어씀

```php
Configure::write('Session', array(
    'defaults' => 'php'
));
```

- 일부 또는 전체를 보강

```php
Configure::write('Session', array(
    'defaults' => 'php',
    'cookie' => 'my_app',
    'timeout' => 4320 //3 days
));
```

- 'php' 세션 설정의 timeout과 쿠키 이름을 덮어씀
- 내장 설정
  - `php` - php.ini의 표준 설정으로 세션 저장
  - `cake` - `app/tmp/sessions` 안에 파일로 저장. 홈 디렉터리 밖에 쓰기를 허용하지 않는 호스트에 적합함
  - `database` - 내장 DB 세션 사용
  - `cache` - 내장 캐시 세션 사용

#### 세션 핸들러

- 세션 설정 배열에 핸들러 정의 가능 → `session_save_handler` 값을 세션 저장용 클래스/객체에 매핑
- 'handler' 사용 방식 두 가지
- 방식 1: callable 배열을 제공 → `session_set_save_handler`에 적용됨

```php
Configure::write('Session', array(
    'userAgent' => false,
    'cookie' => 'my_cookie',
    'timeout' => 600,
    'handler' => array(
        array('Foo', 'open'),
        array('Foo', 'close'),
        array('Foo', 'read'),
        array('Foo', 'write'),
        array('Foo', 'destroy'),
        array('Foo', 'gc'),
    ),
    'ini' => array(
        'cookie_secure' => 1,
        'use_trans_sid' => 0
    )
));
```

- 방식 2: 'engine' 키 정의
  - `CakeSessionHandlerInterface`를 구현한 클래스 이름
  - 인터페이스를 구현하면 CakeSession이 핸들러 메서드를 자동 매핑함
  - 코어 Cache, Database 세션 핸들러가 이 방식을 사용함
  - 핸들러용 추가 설정은 handler 배열 안에 넣고, 핸들러 내부에서 읽음
- 플러그인의 세션 핸들러도 사용 가능
  - engine을 `MyPlugin.PluginSessionHandler`처럼 지정 → MyPlugin의 `PluginSessionHandler` 클래스 로드

#### CakeSessionHandlerInterface

- CakePHP의 모든 커스텀 세션 핸들러가 쓰는 인터페이스
- 클래스에서 구현하고 `Session.handler.engine`을 클래스 이름으로 설정
- 핸들러는 `app/Model/Datasource/Session/$classname.php`에서 로드함
  - 클래스 이름이 `AppSessionHandler`면 파일은 `app/Model/Datasource/Session/AppSessionHandler.php`

#### Database 세션

- 대부분 `Session.handler.model`과 database defaults만 설정하면 됨

```php
Configure::write('Session', array(
    'defaults' => 'database',
    'handler' => array(
        'model' => 'CustomSession'
    )
));
```

- 내장 'database' 기본값 사용, `CustomSession` 모델이 세션 정보를 DB에 저장하는 대리자가 됨
- 완전 커스텀 핸들러가 필요 없다면 더 간단하게 작성 가능

```php
Configure::write('Session', array(
    'defaults' => 'database'
));
```

- 최소한 다음 필드를 가진 테이블이 필요함

```sql
CREATE TABLE `cake_sessions` (
  `id` varchar(255) NOT NULL DEFAULT '',
  `data` text,
  `expires` int(11) DEFAULT NULL,
  PRIMARY KEY (`id`)
);
```

- 기본 앱 스켈레톤에 포함된 스키마 파일로 schema shell을 써서 생성 가능

```bash
$ Console/cake schema create sessions
```

#### Cache 세션

- Cache 클래스로 세션 저장 가능 → APC, memcache, Xcache 같은 캐시 사용
- 주의: 캐시 공간이 가득 차면 레코드가 축출되면서 세션이 만료되기 시작함

```php
Configure::write('Session', array(
    'defaults' => 'cache',
    'handler' => array(
        'config' => 'session'
    )
));
```

- `CacheSession` 클래스를 세션 저장 대리자로 사용
- 'config' 키로 사용할 캐시 설정 지정. 기본값은 `'default'`

### ini 지시어 설정

- 내장 기본값으로 공통 기반을 제공하지만, 특정 ini 플래그 조정이 필요할 수 있음
- 세션 설정의 `ini` 키로 개별 설정 값 지정 (예: `session.gc_divisor`)

```php
Configure::write('Session', array(
    'defaults' => 'php',
    'ini' => array(
        'session.gc_divisor' => 1000,
        'session.cookie_httponly' => true
    )
));
```

### 커스텀 세션 핸들러 만들기

- 예: 세션을 Cache(apc)와 DB 양쪽에 저장하는 핸들러
  - apc의 빠른 IO를 쓰면서도 캐시가 가득 차 세션이 사라질 걱정이 없음
- `app/Model/Datasource/Session/ComboSession.php`에 생성

```php
App::uses('DatabaseSession', 'Model/Datasource/Session');

class ComboSession extends DatabaseSession implements CakeSessionHandlerInterface {
    public $cacheKey;

    public function __construct() {
        $this->cacheKey = Configure::read('Session.handler.cache');
        parent::__construct();
    }

    // read data from the session.
    public function read($id) {
        $result = Cache::read($id, $this->cacheKey);
        if ($result) {
            return $result;
        }
        return parent::read($id);
    }

    // write data into the session.
    public function write($id, $data) {
        Cache::write($id, $data, $this->cacheKey);
        return parent::write($id, $data);
    }

    // destroy a session.
    public function destroy($id) {
        Cache::delete($id, $this->cacheKey);
        return parent::destroy($id);
    }

    // removes expired sessions.
    public function gc($expires = null) {
        Cache::gc($this->cacheKey);
        return parent::gc($expires);
    }
}
```

- 내장 `DatabaseSession`을 상속해 로직 중복을 피하고, 각 연산을 `Cache` 연산으로 감쌈
- `core.php`의 세션 블록 설정

```php
Configure::write('Session', array(
    'defaults' => 'database',
    'handler' => array(
        'engine' => 'ComboSession',
        'model' => 'Session',
        'cache' => 'apc'
    )
));

// Make sure to add a apc cache config
Cache::config('apc', array('engine' => 'Apc'));
```

### 세션 데이터 읽기와 쓰기

- 컨텍스트별 세션 접근 클래스
  - 컨트롤러: `SessionComponent`
  - 뷰: `SessionHelper`
  - 애플리케이션 어디서든: `CakeSession`
- `CakeSession`도 간단한 CRUD 인터페이스 제공

#### CakeSession::read($key)

- `Set::classicExtract()` 호환 문법으로 값 읽기

```php
CakeSession::read('Config.language');
```

#### CakeSession::write($key, $value)

- `$key`는 `$value`를 쓸 점(.) 구분 경로

```php
CakeSession::write('Config.language', 'eng');
```

#### CakeSession::delete($key)

```php
CakeSession::delete('Config.language');
```

- 컨트롤러/뷰에서의 세션 접근은 Sessions 컴포넌트와 SessionHelper 문서 참고

## REST

> 원문: https://book.cakephp.org/2/en/development/rest.html

### 개요

- 핵심 기능을 외부에 API로 공개하면 플랫폼 확산, 매시업, 타 시스템 연동에 유리함
- REST는 애플리케이션 로직에 쉽게 접근하게 하는 방법
  - 단순하고 보통 XML 기반(SOAP 봉투 같은 복잡한 것이 아님)
  - HTTP 헤더로 방향을 결정함

### 간단한 설정

- `app/Config/routes.php`에 몇 줄 추가
- `Router::mapResources()`: 컨트롤러에 REST 접근용 기본 라우트 다수를 설정함
- `mapResources()`는 `require CAKE . 'Config' . DS . 'routes.php';` 및 이를 덮어쓸 다른 라우트보다 앞에 두어야 함

```php
//In app/Config/routes.php...

Router::mapResources('recipes');
Router::parseExtensions();
```

- 첫 줄: REST 접근용 기본 라우트 설정
- `parseExtensions()`: 원하는 결과 형식 지정(xml, json, rss 등)
- 이 라우트들은 HTTP 요청 메서드를 구분함

| HTTP format | URL format          | Controller action invoked      |
|-------------|---------------------|--------------------------------|
| GET         | /recipes.format     | RecipesController::index()     |
| GET         | /recipes/123.format | RecipesController::view(123)   |
| POST        | /recipes.format     | RecipesController::add()       |
| POST        | /recipes/123.format | RecipesController::edit(123)   |
| PUT         | /recipes/123.format | RecipesController::edit(123)   |
| DELETE      | /recipes/123.format | RecipesController::delete(123) |

- HTTP 메서드 감지 우선순위
  1. `_method` POST 변수
  2. `X_HTTP_METHOD_OVERRIDE`
  3. `REQUEST_METHOD` 헤더
- `_method` POST 변수는 브라우저를 REST 클라이언트로 쓸 때 유용함 → 흉내 낼 HTTP 메서드 이름을 값으로 지정

### 컨트롤러 예

```php
// Controller/RecipesController.php
class RecipesController extends AppController {

    public $components = array('RequestHandler');

    public function index() {
        $recipes = $this->Recipe->find('all');
        $this->set(array(
            'recipes' => $recipes,
            '_serialize' => array('recipes')
        ));
    }

    public function view($id) {
        $recipe = $this->Recipe->findById($id);
        $this->set(array(
            'recipe' => $recipe,
            '_serialize' => array('recipe')
        ));
    }

    public function add() {
        $this->Recipe->create();
        if ($this->Recipe->save($this->request->data)) {
            $message = 'Saved';
        } else {
            $message = 'Error';
        }
        $this->set(array(
            'message' => $message,
            '_serialize' => array('message')
        ));
    }

    public function edit($id) {
        $this->Recipe->id = $id;
        if ($this->Recipe->save($this->request->data)) {
            $message = 'Saved';
        } else {
            $message = 'Error';
        }
        $this->set(array(
            'message' => $message,
            '_serialize' => array('message')
        ));
    }

    public function delete($id) {
        if ($this->Recipe->delete($id)) {
            $message = 'Deleted';
        } else {
            $message = 'Error';
        }
        $this->set(array(
            'message' => $message,
            '_serialize' => array('message')
        ));
    }
}
```

- `Router::parseExtensions()` 호출로 요청 종류별로 다른 뷰를 서빙할 준비가 됨
- 내장 `XmlView`(또는 JSON 뷰)에서 `_serialize` 뷰 변수로 XML로 직렬화할 뷰 변수를 지정함
- XML 변환 전에 데이터를 가공하려면 `_serialize`를 정의하지 말고 뷰 파일 사용
  - RecipesController의 REST 뷰 위치: `app/View/recipes/xml`
  - `Xml` 클래스로 빠르게 XML 출력 가능

```php
// app/View/Recipes/xml/index.ctp
// Do some formatting and manipulation on
// the $recipes array.
$xml = Xml::fromArray(array('response' => $recipes));
echo $xml->asXML();
```

- parseExtensions()로 특정 콘텐츠 타입을 서빙하면 그 타입에 맞는 뷰 헬퍼를 자동으로 찾음
  - XML용 내장 헬퍼는 없지만, 만들면 해당 뷰에서 자동 로드됨
- 렌더링 결과 예

```html
<recipes>
    <recipe id="234" created="2008-06-13" modified="2008-06-14">
        <author id="23423" first_name="Billy" last_name="Bob"></author>
        <comment id="245" body="Yummy yummmy"></comment>
    </recipe>
    <recipe id="3247" created="2008-06-15" modified="2008-06-15">
        <author id="625" first_name="Nate" last_name="Johnson"></author>
        <comment id="654" body="This is a comment for this tasty dish."></comment>
    </recipe>
</recipes>
```

- edit 액션 입력 처리
  - POST/PUT 요청의 content-type이 XML이면 입력이 `Xml` 클래스를 거쳐 배열로 변환되어 `$this->request->data`에 할당됨
  - XML과 POST 데이터를 동일하게 처리 가능 → 컨트롤러/모델 코드 변경 불필요

### 다른 형식의 입력 받기

- `RequestHandlerComponent`가 기본적으로 POST/PUT 요청의 JSON/XML 입력을 디코딩해 `$this->request->data`에 배열로 제공함
- 다른 형식이 필요하면 `RequestHandler::addInputType()`으로 역직렬화기 추가

### 기본 REST 라우트 수정

- 2.1에서 추가
- `Router::resourceMap()`으로 `Router::mapResources()`가 만드는 기본 라우트 변경
- 사용할 기본값을 *전부* 지정해야 함

```php
Router::resourceMap(array(
    array('action' => 'index', 'method' => 'GET', 'id' => false),
    array('action' => 'view', 'method' => 'GET', 'id' => true),
    array('action' => 'add', 'method' => 'POST', 'id' => false),
    array('action' => 'edit', 'method' => 'PUT', 'id' => true),
    array('action' => 'delete', 'method' => 'DELETE', 'id' => true),
    array('action' => 'update', 'method' => 'POST', 'id' => true)
));
```

- 기본 resource map을 덮어쓰면 이후 `mapResources()` 호출은 새 값을 사용함

### 커스텀 REST 라우팅

- `Router::mapResources()`의 기본 라우트가 맞지 않으면 `Router::connect()`로 커스텀 REST 라우트 정의 (라우트 조건 섹션 참고)
- 2.5에서 추가: `Router::mapResources()`의 `$options`에 `connectOptions` 키로 `Router::connect()`에 쓸 설정 전달

```php
Router::mapResources('books', array(
    'connectOptions' => array(
        'routeClass' => 'ApiRoute',
    )
));
```

## 플러그인 (Plugins)

> 원문: https://book.cakephp.org/2/en/plugins.html

- 컨트롤러, 모델, 뷰 조합을 패키지화한 애플리케이션 플러그인으로 배포해 다른 CakePHP 애플리케이션에서 재사용 가능
  - 예: 사용자 관리 모듈, 간단한 블로그, 웹 서비스 모듈
- 플러그인과 설치된 애플리케이션의 주된 연결 고리는 애플리케이션 설정(DB 연결 등)
- 그 외에는 독립된 공간에서 하나의 애플리케이션처럼 동작함

## 플러그인 설치

> 원문: https://book.cakephp.org/2/en/plugins/how-to-install-plugins.html

- 설치 방법 4가지
  - Composer
  - 수동 설치
  - Git Submodule
  - Git Clone
- 설치 후 반드시 플러그인을 활성화해야 함

### 수동 설치

- 플러그인 폴더를 `app/Plugin/`에 넣음
- 예: 'ContactManager' 플러그인 → `app/Plugin/ContactManager` 폴더 아래에 View, Model, Controller, webroot 등의 디렉터리가 있어야 함

### Composer

- Composer를 모르면 Composer 문서 참고
- 가상의 'ContactManager' 플러그인을 `composer.json` 의존성으로 추가

```json
{
    "require": {
        "cakephp/contact-manager": "1.2.*"
    }
}
```

- 타입이 `cakephp-plugin`인 플러그인은 vendors 폴더가 아니라 /Plugin 디렉터리에 설치됨
- 참고: 개발 환경에서만 쓸 플러그인은 "require-dev" 사용 고려
- Composer CLI의 require로 설치도 가능

```
php composer.phar require cakephp/contact-manager:1.2.*
```

### Git Clone

- Git 저장소로 호스팅되는 플러그인은 `app/Plugin/` 폴더에서 clone

```
git clone git://github.com/cakephp/contact-manager.git ContactManager
```

### Git Submodule

- clone 대신 서브모듈로 통합. app 폴더에서 실행

```
git submodule add git://github.com/cakephp/contact-manager.git Plugin/ContactManager
git submodule init
git submodule update
```

### 플러그인 활성화

- `app/Config/bootstrap.php`에서 수동으로 로드해야 함
- 하나씩 또는 한 번에 전부 로드 가능

```php
CakePlugin::loadAll(); // Loads all plugins at once
CakePlugin::load('ContactManager'); // Loads a single plugin
```

- `loadAll()`: 사용 가능한 모든 플러그인 로드, 특정 플러그인에 개별 설정 지정 가능
- `load()`: 명시적으로 지정한 플러그인만 로드

## 플러그인 사용

> 원문: https://book.cakephp.org/2/en/plugins/how-to-use-plugins.html

- 사용 전에 설치와 활성화가 먼저 필요함

### 플러그인 설정

- `load`, `loadAll`로 플러그인 설정과 라우팅을 다양하게 지정 가능
- 모든 플러그인을 자동 로드하면서 특정 플러그인에 커스텀 routes/bootstrap 지정

```php
CakePlugin::loadAll(array(
    'Blog' => array('routes' => true),
    'ContactManager' => array('bootstrap' => true),
    'WebmasterTools' => array('bootstrap' => true, 'routes' => true),
));
```

- 플러그인 설정/라우트 파일을 직접 include/require할 필요 없음 → 적절한 시점에 자동 처리됨
- 같은 파라미터를 `load()`에 주면 해당 세 플러그인만 로드함
- `loadAll`에 기본값 세트를 지정하면 개별 설정이 없는 모든 플러그인에 적용됨
- 모든 플러그인의 bootstrap 파일 로드 + Blog 플러그인의 routes 로드

```php
CakePlugin::loadAll(array(
    array('bootstrap' => true),
    'Blog' => array('routes' => true)
));
```

- 지정한 파일은 플러그인에 실제로 존재해야 함 → 없으면 파일마다 PHP 경고 발생
  - 모든 플러그인에 기본값을 지정할 때 특히 주의
- 2.3.0에서 `ignoreMissing` 옵션 추가 → 없는 routes, bootstrap 파일 무시

```php
// Loads all plugins including any possible routes and bootstrap files
CakePlugin::loadAll(array(
    array('routes' => true, 'bootstrap' => true, 'ignoreMissing' => true)
));
```

- DB 테이블 생성이 필요한 플러그인은 보통 스키마 파일을 포함하며 cake shell로 실행

```
user@host$ cake schema create --plugin ContactManager
```

- 설정과 DB 셋업 절차는 대부분 각 플러그인 문서에 안내되어 있음

### 고급 부트스트래핑

- 플러그인에 bootstrap 파일을 여러 개 로드하려면 bootstrap 키에 파일 배열 지정

```php
CakePlugin::loadAll(array(
    'Blog' => array(
        'bootstrap' => array(
            'config1',
            'config2'
        )
    )
));
```

- 플러그인 로드 시 호출할 callable 함수 지정 가능

```php
function aCallableFunction($pluginName, $config) {

}

CakePlugin::loadAll(array(
    'Blog' => array(
        'bootstrap' => 'aCallableFunction'
    )
));
```

### 플러그인 사용하기

- 클래스 이름 앞에 플러그인 이름을 붙여 플러그인의 컨트롤러, 모델, 컴포넌트, 비헤이비어, 헬퍼를 참조함
- 예: ContactManager 플러그인의 ContactInfoHelper 사용

```php
public $helpers = array('ContactManager.ContactInfo');
```

- 이후 뷰에서 다른 헬퍼처럼 접근

```php
echo $this->ContactInfo->address($contact);
```

## 플러그인 만들기

> 원문: https://book.cakephp.org/2/en/plugins/how-to-create-plugins.html

### 디렉터리 구조

- ContactManager 플러그인 예의 기본 구조

```
/app
    /Plugin
        /ContactManager
            /Controller
                /Component
            /Model
                /Behavior
            /View
                /Helper
                /Layouts
```

- 플러그인 폴더 이름(**ContactManager**)이 플러그인 이름과 같아야 함
- 구조는 CakePHP 애플리케이션과 거의 같음
  - 쓰지 않는 폴더는 생략 가능 (예: 컴포넌트와 비헤이비어만 있으면 View 디렉터리 생략)
  - Config, Console, Lib, webroot 등 애플리케이션이 가질 수 있는 다른 디렉터리도 포함 가능

### 플러그인 AppController/AppModel

- URL로 플러그인에 접근하려면 플러그인용 AppController와 AppModel 정의가 필요함
  - 플러그인 이름을 따서 이름 짓고, 부모 애플리케이션의 AppController/AppModel을 상속함

```php
// In /app/Plugin/ContactManager/Controller/ContactManagerAppController.php

class ContactManagerAppController extends AppController {
}
```

```php
// In /app/Plugin/ContactManager/Model/ContactManagerAppModel.php

class ContactManagerAppModel extends AppModel {
}
```

- 이 클래스들을 정의하지 않으면 "Missing Controller" 에러가 발생함

### bake로 플러그인 생성

- Cake shell로 플러그인 생성 과정을 크게 단순화할 수 있음

```
user@host$ cake bake plugin ContactManager
```

- 이후 애플리케이션과 같은 컨벤션으로 bake 가능 (예: 컨트롤러)

```
user@host$ cake bake controller Contacts --plugin ContactManager
```

- 커맨드라인 사용 문제는 Code Generation with Bake 장 참고
- 경고: 플러그인은 코드를 분리하는 네임스페이스 역할을 하지 않음
  - 구버전 PHP에 네임스페이스가 없었기 때문에, 서로 다른 플러그인이라도 같은 클래스나 같은 파일 이름을 가질 수 없음
  - 클래스와 파일 이름을 고유하게 지을 것 → 플러그인 이름을 접두사로 붙이는 방법 등

### 플러그인 컨트롤러

- 위치: `/app/Plugin/ContactManager/Controller/`

```php
// In app/Plugin/ContactManager/Controller/ContactsController.php

class ContactsController extends ContactManagerAppController {
    public $uses = array('ContactManager.Contact');

    public function index() {
        // ...
    }
}
```

- 부모 애플리케이션의 AppController가 아니라 플러그인의 AppController(`ContactManagerAppController`)를 상속함
- 모델 이름 앞에 플러그인 이름을 붙임 → 플러그인 모델과 메인 애플리케이션 모델을 구분하기 위해 필요함
  - 이 경우 `ContactManager.Contact`가 기본 모델이므로 `$uses`는 사실 불필요하지만, 플러그인 이름 접두 방법을 보이기 위해 포함함
- `/contact_manager/contacts` 접속 시 Contact 모델이 아직 없으므로 "Missing Model" 에러 발생

### 플러그인 모델

- 위치: `/app/Plugin/ContactManager/Model`

```php
// In /app/Plugin/ContactManager/Model/Contact.php

class Contact extends ContactManagerAppModel {
}
```

- `contacts` 테이블이 있다면 `/contact_manager/contacts` 접속 시 "Missing View" 에러 발생
- 플러그인 내 모델을 참조할 때는 플러그인 이름과 모델 이름을 점으로 연결해야 함

```php
// In /app/Plugin/ContactManager/Model/Contact.php

class Contact extends ContactManagerAppModel {
    public $hasMany = array('ContactManager.AltName');
}
```

- 연관 배열 키에 플러그인 접두사를 붙이지 않으려면 대체 문법 사용

```php
// In /app/Plugin/ContactManager/Model/Contact.php

class Contact extends ContactManagerAppModel {
    public $hasMany = array(
        'AltName' => array(
            'className' => 'ContactManager.AltName'
        )
    );
}
```

### 플러그인 뷰

- 일반 애플리케이션과 똑같이 동작함
- `/app/Plugin/[PluginName]/View/` 아래 올바른 폴더에 둠

```text
<!-- /app/Plugin/ContactManager/View/Contacts/index.ctp: -->
<h1>Contacts</h1>
<p>Following is a sortable list of your contacts</p>
<!-- A sortable list of contacts would go here....-->
```

- 플러그인의 element 사용법은 View Elements 참고

#### 애플리케이션에서 플러그인 뷰 덮어쓰기

- 특수 경로로 플러그인 뷰를 애플리케이션 전용 로직으로 덮어쓸 수 있음
- 템플릿: `app/View/Plugin/[Plugin]/[Controller]/[view].ctp`
- Contacts 컨트롤러 예

```
/app/View/Plugin/ContactManager/Contacts/index.ctp
```

- 이 파일이 `/app/Plugin/ContactManager/View/Contacts/index.ctp`를 덮어씀

### 플러그인 애셋

- 플러그인의 웹 애셋(PHP 파일 제외)은 플러그인의 'webroot' 디렉터리로 서빙 가능

```
app/Plugin/ContactManager/webroot/
                                    css/
                                    js/
                                    img/
                                    flash/
                                    pdf/
```

- 일반 webroot처럼 어떤 디렉터리에 어떤 파일이든 둘 수 있음
- 주의: 플러그인의 정적 애셋(이미지, JavaScript, CSS)을 Dispatcher로 처리하는 것은 매우 비효율적
  - 프로덕션에서는 심볼릭 링크 사용을 강력히 권장함

```
ln -s app/Plugin/YourPlugin/webroot/css/yourplugin.css app/webroot/css/yourplugin.css
```

#### 플러그인 애셋 링크

- 요청 경로 앞에 `/plugin_name/`을 붙이면 애플리케이션 webroot에 있는 것처럼 동작함
  - `/contact_manager/js/some_file.js` → `app/Plugin/ContactManager/webroot/js/some_file.js` 서빙
- 핵심은 애셋 경로 앞의 **/your_plugin/** 접두사
- 2.1에서 변경: 애셋 요청에 `plugin syntax` 사용 (예: 뷰에서 `Plugin.file` 형식)

### 컴포넌트, 헬퍼, 비헤이비어

- 플러그인도 일반 애플리케이션처럼 컴포넌트, 헬퍼, 비헤이비어를 가질 수 있음
- 이것들만으로 구성된 플러그인도 가능 → 어느 프로젝트에나 넣을 수 있는 재사용 컴포넌트를 만드는 좋은 방법
- 만드는 방법은 일반 애플리케이션과 동일, 특별한 명명 규칙 없음
- 플러그인 내외부에서 참조할 때 컴포넌트 이름 앞에 플러그인 이름을 붙임

```php
// Component defined in 'ContactManager' plugin

class ExampleComponent extends Component {
}

// Within your controllers:

public $components = array('ContactManager.Example');
```

- 헬퍼와 비헤이비어도 같은 방식
- 참고: 헬퍼를 만들 때 AppHelper가 자동으로 사용 가능하지 않을 수 있음 → Uses로 필요한 리소스 선언

```php
// Declare use of AppHelper for your Plugin's Helper

App::uses('AppHelper', 'View/Helper');
```

### 플러그인 확장

- 애플리케이션에서 할 수 있는 일은 대부분 플러그인 안에서도 가능함
- 'Vendor'에 서드파티 라이브러리 포함, cake 콘솔에 새 shell 추가, 테스트 케이스 작성 등
- ContactManager 예라면 ContactsController에 add/remove/edit/delete 액션, Contact 모델 검증 등을 구현할 수 있음

### 플러그인 팁

- `/app/Plugin/`에 설치하면 `/plugin_name/controller_name/action` URL로 접근 가능
  - ContactManager 예: `/contact_manager/contacts`
- 팁
  - `[Plugin]AppController`와 `[Plugin]AppModel`이 없으면 플러그인 컨트롤러 접근 시 missing Controller 에러 발생
  - 플러그인 전용 레이아웃은 `app/Plugin/[Plugin]/View/Layouts`에 정의 가능. 없으면 기본적으로 `/app/View/Layouts`의 레이아웃 사용
  - 컨트롤러에서 `$this->requestAction('/plugin_name/controller_name/action');`으로 플러그인 간 통신 가능
  - requestAction을 쓸 때는 컨트롤러/모델 이름을 최대한 고유하게 → 그렇지 않으면 PHP "redefined class ..." 에러 발생 가능
  - 플러그인에 확장자 라우트를 추가할 때는 `Router::setExtensions()` 사용 → 애플리케이션 라우팅을 덮어쓰지 않음

### 플러그인 배포

- [plugins.cakephp.org](https://plugins.cakephp.org)에 등록하거나 [awesome-cakephp 목록](https://github.com/FriendsOfCake/awesome-cakephp)에 제안 가능
- composer.json을 만들어 [packagist.org](https://packagist.org/)에 배포하면 Composer로 쉽게 사용 가능
- 패키지 이름 규칙
  - 의미 있는 이름 사용, 이상적으로는 의존 대상(프레임워크 "cakephp")을 접두사로 붙임
  - vendor 이름은 보통 GitHub 사용자명
  - CakePHP 네임스페이스(cakephp)는 CakePHP 소유 플러그인 전용이므로 사용 금지
  - 소문자와 대시를 구분자로 사용
- 예: GitHub 계정 "FooBar"로 만든 "Logging" 플러그인 → `foo-bar/cakephp-logging`
  - CakePHP 소유 "Localized" 플러그인 → `cakephp/localized`
