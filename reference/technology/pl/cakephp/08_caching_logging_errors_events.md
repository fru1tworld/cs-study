# CakePHP 2.x 캐싱, 로깅, 에러 처리, 이벤트

## 캐싱 (Caching)

> 원문: https://book.cakephp.org/2/en/core-libraries/caching.html

### 개요

- 캐싱은 다른 리소스를 생성하거나 읽는 시간을 줄이는 데 사용됨
- 비용이 큰 쿼리 결과, 자주 바뀌지 않는 원격 웹서비스 응답 등을 캐시에 저장함
- 한 번 캐시에 들어가면 원격 리소스 접근보다 캐시 재조회 비용이 훨씬 저렴함
- CakePHP 캐싱의 중심은 `Cache` 클래스임
  - 정적 메서드 집합으로 모든 캐시 구현체를 같은 API로 다루게 해 줌
  - 내장 캐시 엔진 몇 가지를 제공하고, 직접 캐시 엔진을 구현하는 구조도 제공함

### 내장 캐시 엔진

- `FileCache`
  - 로컬 파일을 사용하는 단순한 캐시
  - 가장 느린 엔진이며 원자적(atomic) 연산 기능이 적음
  - 디스크가 저렴하므로 큰 객체나 자주 쓰이지 않는 요소를 저장하기에 적합함
  - 2.3+ 기본 캐시 엔진
- `ApcCache`
  - [APC](https://www.php.net/manual/book.apcu) 또는 [APCu](https://www.php.net/apcu) 확장을 사용함
  - 웹 서버의 공유 메모리에 객체를 저장 → 매우 빠르고 원자적 읽기/쓰기를 지원함
  - 2.0~2.2에서는 사용 가능하면 기본으로 이 엔진을 사용했음
- `Wincache`
  - [Wincache](https://www.php.net/wincache) 확장 사용
  - 기능과 성능은 APC와 비슷하나 Windows, Microsoft IIS에 최적화됨
- `XcacheEngine`
  - [Xcache](https://en.wikipedia.org/wiki/List_of_PHP_accelerators#XCache) PHP 확장 사용, APC와 비슷한 기능
- `MemcacheEngine`
  - [Memcache](https://www.php.net/memcache) 확장 사용
  - 여러 서버에 분산 가능한 매우 빠른 캐시, 원자적 연산 지원
- `MemcachedEngine`
  - [Memcached](https://www.php.net/memcached) 확장 사용
  - memcache 서버와 통신하되 성능이 더 좋음
- `RedisEngine`
  - [phpredis](https://github.com/phpredis/phpredis) 확장(최소 2.2.3) 사용
  - memcached와 비슷한 빠르고 영속적인 캐시, 원자적 연산 지원

- 버전별 변경
  - 2.3 변경: FileEngine이 항상 기본 캐시 엔진이 됨. CLI와 웹 양쪽에서 APC를 올바르게 설정/배포하는 데 어려움을 겪는 사례가 많았기 때문
  - 2.5 변경: Memcached 엔진 추가, Memcache 엔진은 deprecated
- 어떤 CacheEngine을 쓰든 애플리케이션은 `Cache`와 같은 방식으로 상호작용함 → 애플리케이션이 커지면서 엔진을 쉽게 교체 가능
- `Cache` 클래스 외에 [CacheHelper](https://book.cakephp.org/2/en/core-libraries/helpers/cache.html)로 전체 페이지 캐싱도 가능함

### Cache 클래스 설정

- 어디서든 설정 가능하나 보통 `app/Config/bootstrap.php`에서 설정함
- 원하는 만큼 캐시 설정을 만들 수 있고, 여러 엔진을 섞어 쓸 수 있음
- CakePHP는 내부적으로 두 개의 캐시 설정을 사용하며, `app/Config/core.php`에서 설정함
  - APC나 Memcache를 쓰는 경우 코어 캐시에 고유한 키(prefix)를 설정해야 함 → 여러 애플리케이션이 서로의 캐시 데이터를 덮어쓰는 것을 방지
- 여러 설정을 쓰면 `Cache::set()` 호출 횟수를 줄이고 캐시 설정을 한곳에 모을 수 있음
- 설정을 나눠 두면 저장소를 점진적으로 바꾸기도 쉬움

- 참고: 사용할 엔진(`engine`)은 반드시 지정해야 함. File이 기본값으로 쓰이지 **않음**

```php
// Cache configuration for data that can be cached for a short time only.
Cache::config('short', array(
    'engine' => 'File',
    'duration' => '+1 hours',
    'path' => CACHE,
    'prefix' => 'cake_short_'
));

// Cache configuration for data that can be cached for a long time.
Cache::config('long', array(
    'engine' => 'File',
    'duration' => '+1 week',
    'probability' => 100,
    'path' => CACHE . 'long' . DS,
));
```

- 위 코드를 `app/Config/bootstrap.php`에 두면 캐시 설정 두 개가 추가됨
- 설정 이름 `'short'`, `'long'`은 `Cache::write()`, `Cache::read()`의 `$config` 인자로 사용됨
  - 예: `Cache::read('my_data', 'short')`
- 참고: FileEngine 사용 시 캐시 파일 권한을 맞추려면 `mask` 옵션이 필요할 수 있음
- 2.4+: debug 모드에서는 FileEngine 사용 시 없는 디렉터리를 자동 생성함 → 불필요한 에러 방지

### 캐시 스토리지 엔진 직접 만들기

- 커스텀 `Cache` 어댑터는 `app/Lib` 또는 플러그인의 `$plugin/Lib`에 둠
- 앱/플러그인 캐시 엔진으로 코어 엔진을 덮어쓸 수도 있음
- 캐시 어댑터는 반드시 cache 디렉터리에 있어야 함
  - `MyCustomCacheEngine`이라면
    - 앱: `app/Lib/Cache/Engine/MyCustomCacheEngine.php`
    - 플러그인: `$plugin/Lib/Cache/Engine/MyCustomCacheEngine.php`
- 플러그인의 캐시 설정은 플러그인 점(dot) 문법을 사용함

```php
Cache::config('custom', array(
    'engine' => 'CachePack.MyCustomCache',
    // ...
));
```

- 참고: 앱/플러그인 캐시 엔진은 `app/Config/bootstrap.php`에서 설정해야 함. core.php에서 설정하면 제대로 동작하지 않음
- 커스텀 캐시 엔진은 `CacheEngine`을 상속해야 함
  - `CacheEngine`은 여러 추상 메서드와 초기화 메서드를 정의함
- CacheEngine 필수 API

```text
class CacheEngine

CacheEngine::write($key, $value, $config = 'default')
CacheEngine::read($key, $config = 'default')
CacheEngine::delete($key, $config = 'default')
CacheEngine::clear($check)
CacheEngine::clearGroup($group)
CacheEngine::decrement($key, $offset = 1)
CacheEngine::increment($key, $offset = 1)
CacheEngine::gc()
CacheEngine::add($key, $value)
```

### 자주 쓰는 쿼리 결과 캐싱

- 자주 바뀌지 않거나 읽기가 많은 결과를 캐시에 넣으면 성능이 크게 향상됨
- 대표적인 예가 `Model::find()` 결과

```php
class Post extends AppModel {

    public function newest() {
        $result = Cache::read('newest_posts', 'long');
        if (!$result) {
            $result = $this->find('all', array('order' => 'Post.updated DESC', 'limit' => 10));
            Cache::write('newest_posts', $result, 'long');
        }
        return $result;
    }
}
```

- 캐시를 읽거나 모델 메서드를 실행하는 로직을 behavior로 옮겨 개선할 수도 있음(원문에서는 연습 과제로 남김)
- 2.5부터 `Cache::remember()`로 더 간단하게 작성 가능(PHP 5.3+ 클로저 필요)

```php
class Post extends AppModel {

    public function newest() {
        $model = $this;
        return Cache::remember('newest_posts', function () use ($model){
            return $model->find('all', array(
                'order' => 'Post.updated DESC',
                'limit' => 10
            ));
        }, 'long');
    }
}
```

- 참고: PHP 5.3의 클로저에서는 `$this`를 바로 쓸 수 없어 `$model = $this` 후 `use ($model)`로 넘기는 패턴을 사용함

### 카운터 저장

- 각종 카운터를 캐시에 쉽게 저장 가능
  - 예: 이벤트 응모의 남은 '슬롯' 카운트다운
- `Cache`는 카운터 값을 원자적으로 증가/감소시키는 방법을 제공함
  - 원자적 연산은 두 사용자가 동시에 값을 1씩 줄여 잘못된 값이 되는 경합(contention) 위험을 줄임
- 정수 값을 쓴 뒤 `Cache::increment()`, `Cache::decrement()`로 조작함

```php
Cache::write('initial_count', 10);

// Later on
Cache::decrement('initial_count');

// or
Cache::increment('initial_count');
```

- 참고: increment/decrement는 FileEngine에서 동작하지 않음 → APC, Redis, Memcached 사용

### 그룹 사용

- 2.2+에서 추가
- 여러 캐시 항목을 특정 그룹(네임스페이스)에 속하도록 표시할 때 사용함
  - 같은 그룹의 항목이 공유하는 정보가 바뀔 때마다 키를 한꺼번에 무효화하는 용도
- 캐시 설정에서 그룹을 선언함

```php
Cache::config('site_home', array(
    'engine' => 'Redis',
    'duration' => '+999 days',
    'groups' => array('comment', 'post')
));
```

- 예: 홈페이지 HTML을 캐시하되 댓글이나 글이 추가될 때마다 자동 무효화하고 싶은 경우
  - `comment`, `post` 그룹을 추가하면 이 설정으로 저장되는 모든 키에 두 그룹 이름이 태깅됨
- 새 글이 추가될 때 `post` 그룹 항목 전체 삭제

```php
// Model/Post.php

public function afterSave($created, $options = array()) {
    if ($created) {
        Cache::clearGroup('post', 'site_home');
    }
}
```

- 2.4+에서 추가: `Cache::groupConfigs()`
  - 그룹과 설정 사이의 매핑(같은 그룹을 가진 설정 목록)을 조회함

```php
// Model/Post.php

/**
 * A variation of previous example that clears all Cache configurations
 * having the same group
 */
public function afterSave($created, $options = array()) {
    if ($created) {
        $configs = Cache::groupConfigs('post');
        foreach ($configs['post'] as $config) {
            Cache::clearGroup('post', $config);
        }
    }
}
```

- 그룹은 같은 엔진, 같은 prefix를 쓰는 모든 캐시 설정에서 공유됨
  - 그룹 삭제 기능을 활용하려면 모든 설정에 공통 prefix를 지정해야 함

### Cache API

#### `Cache::config($name = null, $settings = array())`

- 추가 캐시 설정을 생성함
- 추가 설정은 기본 설정과 다른 duration, engine, path, prefix를 가질 수 있음

#### `Cache::read($key, $config = 'default')`

- `$config`에서 `$key`로 저장된 캐시 값을 읽음
  - `$config`가 null이면 기본 설정 사용
- 유효한 캐시면 값을 반환하고, 만료되었거나 없으면 `false` 반환
- 캐시 내용 자체가 false로 평가될 수 있으므로 반드시 엄격 비교(`===`, `!==`)를 사용함

```php
$cloud = Cache::read('cloud');

if ($cloud !== false) {
    return $cloud;
}

// generate cloud data
// ...

// store data in cache
Cache::write('cloud', $cloud);
return $cloud;
```

#### `Cache::write($key, $value, $config = 'default')`

- `$value`를 캐시에 기록함. 이후 `$key`로 읽거나 삭제 가능
- 저장할 설정을 선택적으로 지정 가능, 없으면 default 사용
- 모든 타입의 객체를 저장할 수 있어 모델 find 결과 저장에 적합함

```php
if (($posts = Cache::read('posts')) === false) {
    $posts = $this->Post->find('all');
    Cache::write('posts', $posts);
}
```

- `Cache::write()`와 `Cache::read()`로 글 조회를 위한 DB 왕복 횟수를 줄이는 예

#### `Cache::delete($key, $config = 'default')`

- 캐시 저장소에서 캐시 객체를 완전히 제거함

#### `Cache::set($settings = array(), $value = null, $config = 'default')`

- 한 번의 작업(보통 read나 write)에 한해 캐시 설정을 임시로 덮어씀
- write에서 `Cache::set()`으로 설정을 바꿨다면, 읽을 때도 `Cache::set()`을 다시 호출해야 함
  - 그렇지 않으면 키를 읽을 때 기본 설정이 사용됨

```php
Cache::set(array('duration' => '+30 days'));
Cache::write('results', $data);

// Later on

Cache::set(array('duration' => '+30 days'));
$results = Cache::read('results');
```

- `Cache::set()`을 반복적으로 호출하고 있다면 새 `Cache::config()`를 만드는 편이 나음

#### `Cache::increment($key, $offset = 1, $config = 'default')`

- 캐시 엔진에 저장된 값을 원자적으로 증가시킴
- 카운터나 세마포어 성격의 값 수정에 적합함

#### `Cache::decrement($key, $offset = 1, $config = 'default')`

- 캐시 엔진에 저장된 값을 원자적으로 감소시킴

#### `Cache::add($key, $value, $config = 'default')`

- 키가 아직 없을 때만 데이터를 추가함
- 이미 데이터가 있으면 false 반환
- 가능한 경우 확인과 저장을 원자적으로 수행함
- 2.8+에서 추가 → 2.5.2에서는 사용 불가

#### `Cache::clear($check, $config = 'default')`

- 하나의 캐시 설정에 속한 모든 캐시 값을 삭제함
- Apc, Memcache, Wincache 같은 엔진에서는 캐시 설정의 prefix로 삭제 대상을 찾음
  - 캐시 설정마다 서로 다른 prefix를 지정해야 함

#### `Cache::clearGroup($group, $config = 'default')`

- 지정한 그룹에 속한 캐시 항목 전체를 삭제함

#### `Cache::gc($config)`

- 캐시 설정의 항목을 가비지 컬렉션함
- 주로 FileEngine에서 사용됨
- 캐시 데이터를 수동으로 제거해야 하는 엔진이라면 구현해야 함

#### `Cache::groupConfigs($group = null)`

- 반환값: 그룹과 그에 해당하는 설정 이름들의 배열
- 그룹 이름 → 설정 매핑을 조회함

#### `Cache::remember($key, $callable, $config = 'default')`

- read-through 캐싱을 간단하게 해 줌
- 캐시 키가 있으면 그 값을 반환함
- 키가 없으면 callable을 호출하고, 결과를 해당 키로 캐시에 저장함
- 쿼리 결과 캐싱 예(PHP 5.3+)

```php
class Articles extends AppModel {
    function all() {
        $model = $this;
        return Cache::remember('all_articles', function () use ($model){
            return $model->find('all');
        });
    }
}
```

- 2.5+에서 추가 → 2.5.2에서 사용 가능

## 로깅 (Logging)

> 원문: https://book.cakephp.org/2/en/core-libraries/logging.html

### 개요

- Configure 클래스의 코어 설정으로 내부 동작을 어느 정도 볼 수 있으나, 상황 파악을 위해 디스크에 로그를 남겨야 할 때가 있음
  - SOAP, AJAX 같은 기술에 의존할수록 디버깅이 어려워짐
- 로깅은 시간에 따른 애플리케이션 동작을 파악하는 수단이기도 함
  - 어떤 검색어가 쓰이는지, 사용자에게 어떤 에러가 보이는지, 특정 쿼리가 얼마나 자주 실행되는지 등
- `log()` 함수는 거의 모든 CakePHP 클래스의 공통 조상인 `Object` 클래스에 정의되어 있음
  - Model, Controller, Component 등 CakePHP 클래스 컨텍스트라면 어디서든 로그 기록 가능
- `CakeLog::write()`를 직접 사용할 수도 있음

### 로그 스트림 생성과 설정

- 로그 스트림 핸들러는 애플리케이션 또는 플러그인에 둘 수 있음
  - 애플리케이션의 `DatabaseLog`: `app/Lib/Log/Engine/DatabaseLog.php`
  - 플러그인의 경우: `app/Plugin/LoggingPack/Lib/Log/Engine/DatabaseLog.php`
- 로그 스트림 설정은 `CakeLog::config()` 호출로 수행함

```php
// for app/Lib
CakeLog::config('otherFile', array(
    'engine' => 'Database',
    'model' => 'LogEntry',
    // ...
));

// for plugin called LoggingPack
CakeLog::config('otherFile', array(
    'engine' => 'LoggingPack.Database',
    'model' => 'LogEntry',
    // ...
));
```

- `engine` 파라미터로 로그 핸들러를 찾아 로드함
- 나머지 설정 속성은 배열로 로그 스트림 생성자에 전달됨

```php
App::uses('BaseLog', 'Log/Engine');

class DatabaseLog extends BaseLog {
    public function __construct($options = array()) {
        parent::__construct($options);
        // ...
    }

    public function write($type, $message) {
        // write to the database.
    }
}
```

- 로그 스트림의 요구 사항은 `write` 메서드 구현뿐이나, `BaseLog`를 상속하면 이점이 있음
  - scope와 type 인자 캐스팅을 자동 처리함
  - scoped 로깅에 필요한 `config()` 메서드를 구현해 둠
- 각 로거의 write 메서드는 `$type, $message` 두 파라미터를 이 순서로 받아야 함
  - `$type`: 로그 메시지 타입 문자열. 코어 값은 `error`, `warning`, `info`, `debug`
  - `CakeLog::write` 호출 시 사용하는 것만으로 커스텀 타입 정의 가능

#### FileLog 옵션 (2.4+)

- `size`
  - 기본적인 로그 파일 로테이션 구현용
  - 로그 파일이 지정 크기에 도달하면 기존 파일 이름 뒤에 타임스탬프를 붙여 바꾸고 새 파일을 생성함
  - 정수 바이트 값 또는 `'10MB'`, `'100KB'` 같은 문자열. 기본값 10MB
  - false로 지정하면 아래 `rotate` 옵션도 비활성화됨
- `rotate`
  - 삭제 전까지 로그 파일을 몇 번 로테이션할지 지정
  - 0이면 로테이션 없이 이전 버전을 삭제함. 기본값 10
- `mask`
  - 생성되는 파일의 권한. 비우면 기본 권한 사용

- 경고: 2.4 이전에는 설정에 `Log` 접미사를 포함해야 했음(`LoggingPack.DatabaseLog`). 지금은 필요 없음
  - `DatabaseLogger`처럼 `Log` 접미사 규칙을 따르지 않는 엔진을 써 왔다면 클래스 이름을 `DatabaseLog`로 바꿔야 함
  - `SomeLogLog`처럼 접미사가 두 번 붙는 클래스 이름은 피해야 함
- 참고: 로거는 항상 `app/Config/bootstrap.php`에서 설정함
  - core.php에서 애플리케이션/플러그인 로거를 쓰려 하면 애플리케이션 경로가 아직 설정되지 않아 문제가 생김
  - 2.4+: debug 모드에서 없는 디렉터리를 자동 생성함

### 에러와 예외 로깅

- core.php의 해당 값을 설정하면 에러와 예외도 로그로 남길 수 있음
- 에러는 debug > 0이면 화면에 표시되고, debug == 0이면 로그로 기록됨
- 처리되지 않은 예외를 로그로 남기려면 `Exception.log`를 true로 설정함
- 자세한 내용은 [Configuration](https://book.cakephp.org/2/en/development/configuration.html) 참고

### 로그 스트림 다루기

- `CakeLog::configured()`: 현재 설정된 스트림 전체를 배열로 반환함
- `CakeLog::drop()`: 스트림 제거. 제거된 스트림은 더 이상 메시지를 받지 않음

### 기본 FileLog 클래스 사용

- CakeLog는 사용자 설정 로깅 어댑터 여러 개에 기록할 수 있고, 기본 로깅 설정도 함께 제공함
- 기본 로깅 설정은 다른 로깅 어댑터가 *하나도* 설정되지 않았을 때 사용됨
  - 로깅 어댑터를 하나라도 설정하면, 파일 로깅을 계속하려면 FileLog도 직접 설정해야 함
- FileLog는 로그 메시지를 파일에 기록함
  - 메시지 타입이 저장될 파일 이름을 결정함
  - 타입을 지정하지 않으면 LOG_ERROR가 쓰여 error 로그에 기록됨
  - 기본 위치: `app/tmp/logs/$type.log`

```php
// Executing this inside a CakePHP class
$this->log("Something didn't work!");

// Results in this being appended to app/tmp/logs/error.log
// 2007-11-02 10:22:02 Error: Something didn't work!
```

- 첫 번째 파라미터로 커스텀 로그 이름 지정 가능
  - 기본 FileLog는 이 로그 이름을 기록할 파일 이름으로 취급함

```php
// called statically
CakeLog::write('activity', 'A special message for activity logging');

// Results in this being appended to app/tmp/logs/activity.log (rather than error.log)
// 2007-11-02 10:22:02 Activity: A special message for activity logging
```

- 설정된 디렉터리는 웹 서버 사용자가 쓸 수 있어야 함
- `CakeLog::config()`로 추가/대체 FileLog 위치 설정 가능
  - FileLog는 커스텀 경로용 `path` 옵션을 받음

```php
CakeLog::config('custom_path', array(
    'engine' => 'File',
    'path' => '/path/to/custom/place/'
));
```

### Syslog로 로깅

- 2.4+에서 추가
- 운영 환경에서는 파일 로거 대신 syslog 사용을 강력히 권장함
  - 쓰기가 (거의) 논블로킹으로 수행되어 성능이 훨씬 좋음
  - OS 로거에서 파일 로테이션, 쓰기 전처리, 완전히 다른 저장소 사용 등을 별도로 설정 가능
- 사용법은 기본 FileLog와 거의 같고 엔진만 `Syslog`로 지정함
- 기본 로거를 syslog로 교체하는 설정(bootstrap.php에 작성)

```php
CakeLog::config('default', array(
    'engine' => 'Syslog'
));
```

- Syslog 엔진 설정 키
  - `format`: 플레이스홀더 2개를 가진 sprintf 템플릿 문자열. 첫 번째는 에러 타입, 두 번째는 메시지
    - 서버나 프로세스 정보를 메시지에 덧붙일 때 유용함
    - 예: `%s - Web Server 1 - %s` → `error - Web Server 1 - An error occurred in this request`
  - `prefix`: 모든 로그 메시지 앞에 붙는 문자열
  - `flag`: 로거 연결을 열 때 사용할 정수 플래그. 기본값 `LOG_ODELAY`. 자세한 옵션은 `openlog` 문서 참고
  - `facility`: syslog에서 사용할 로깅 슬롯. 기본값 `LOG_USER`. 자세한 옵션은 `syslog` 문서 참고

### 로그 기록

- 두 가지 방법이 있음
- 1\. 정적 메서드 `CakeLog::write()`

```php
CakeLog::write('debug', 'Something did not work');
```

- 2\. `Object`를 상속한 모든 클래스에서 쓸 수 있는 `log()` 단축 함수
  - 내부적으로 `CakeLog::write()`를 호출함

```php
// Executing this inside a CakePHP class:
$this->log("Something did not work!", 'debug');
```

- `CakeLog::write()`가 호출될 때마다 설정된 모든 로그 스트림에 순차적으로 기록됨

- 2.5 변경: CakeLog가 더 이상 자동 설정(auto-configure)되지 않음
  - 수신 중인 스트림이 없으면 로그 파일이 자동 생성되지 않음
  - 모든 타입과 레벨을 받으려면 최소한 `default` 스트림 하나를 설정해야 함
  - 보통 코어 `FileLog`로 `app/tmp/logs/`에 기록하도록 설정함

```php
CakeLog::config('default', array(
    'engine' => 'File'
));
```

- 참고: 2.5.2 기준으로는 위 2.5 변경이 적용된 상태이므로 bootstrap.php에 default 스트림 설정이 있는지 확인이 필요함

### 로깅 스코프 (Logging Scopes)

- 2.2+에서 추가
- 애플리케이션의 서브시스템이나 영역별로 로깅 동작을 다르게 하고 싶을 때 사용함
  - 예: 쇼핑몰에서 주문, 결제 로그는 덜 중요한 로그와 다르게 처리
- 로그 메시지를 쓸 때 스코프 이름을 함께 지정함
  - 해당 스코프로 설정된 로거가 있으면 그 로거로 전달됨
  - 알 수 없는 스코프로 기록하면 해당 레벨을 처리하는 로거들이 기록함

```php
// Configure tmp/logs/shop.log to receive the two configured types (log levels), but only
// those with `orders` and `payments` as scope
CakeLog::config('shop', array(
    'engine' => 'FileLog',
    'types' => array('warning', 'error'),
    'scopes' => array('orders', 'payments'),
    'file' => 'shop.log',
));

// Configure tmp/logs/payments.log to receive the two configured types, but only
// those with `payments` as scope
CakeLog::config('payments', array(
    'engine' => 'SyslogLog',
    'types' => array('info', 'error', 'warning'),
    'scopes' => array('payments')
));

CakeLog::warning('This gets written only to shops stream', 'orders');
CakeLog::warning('This gets written to both shops and payments streams', 'payments');
CakeLog::warning('This gets written to both shops and payments streams', 'unknown');
```

- 스코프가 동작하려면 **반드시** 필요한 것
  - 1\. 스코프를 쓰는 로거에 허용할 `types`를 정의함
  - 2\. 스코프를 쓰는 로거는 `config()` 메서드를 구현해야 함 → `BaseLog` 상속이 가장 쉬운 방법

### CakeLog API

#### `CakeLog::config($name, $config)`

- `$name`: 연결할 로거 이름. 나중에 로거를 제거(drop)할 때 사용함
- `$config`: 로거의 설정 정보와 생성자 인자 배열
- CakeLog에 새 로거를 연결함. 연결된 로거는 로그 메시지가 기록될 때마다 모든 메시지를 받음

#### `CakeLog::configured()`

- 설정된 로거 이름 배열을 반환함

#### `CakeLog::drop($name)`

- `$name`: 더 이상 메시지를 받지 않게 할 로거 이름

#### `CakeLog::write($level, $message, $scope = array())`

- 설정된 모든 로거에 메시지를 기록함
- `$level`: 생성할 로그 메시지의 레벨
- `$message`: 기록할 로그 항목 메시지
- 2.2 변경: `$scope` 추가
- 2.2+에서 추가: 로그 레벨과 스코프

#### `CakeLog::levels()`

- 인자 없이 `CakeLog::levels()`를 호출하면 현재 레벨 설정을 얻음
- 기본 로그 레벨에 'user0', 'user1' 추가

```php
CakeLog::levels(array('user0', 'user1'));
// or
CakeLog::levels(array('user0', 'user1'), true);
```

- 이후 `CakeLog::levels()` 결과

```text
array(
    0 => 'emergency',
    1 => 'alert',
    // ...
    8 => 'user0',
    9 => 'user1',
);
```

- 기존 설정을 교체하려면 두 번째 인자를 false로 전달함

```php
CakeLog::levels(array('user0', 'user1'), false);
```

- 이후 `CakeLog::levels()` 결과

```text
array(
    0 => 'user0',
    1 => 'user1',
);
```

#### `CakeLog::defaultLevels()`

- 로그 레벨을 원래 값으로 재설정하고, 기본 레벨 배열을 반환함

```text
array(
    'emergency' => LOG_EMERG,
    'alert'     => LOG_ALERT,
    'critical'  => LOG_CRIT,
    'error'     => LOG_ERR,
    'warning'   => LOG_WARNING,
    'notice'    => LOG_NOTICE,
    'info'      => LOG_INFO,
    'debug'     => LOG_DEBUG,
);
```

#### 스트림 활성화 관련

- `CakeLog::enabled($streamName)`: `$streamName`이 활성화되어 있는지 boolean 반환
- `CakeLog::enable($streamName)`: 스트림 활성화(void)
- `CakeLog::disable($streamName)`: 스트림 비활성화(void)
- `CakeLog::stream($streamName)`: 활성 스트림에서 `$streamName`을 가져옴. `BaseLog` 인스턴스 또는 없으면 `false`

#### 편의 메서드

- 2.2+에서 추가
- 해당 로그 레벨로 `$message`를 기록하는 메서드

```text
CakeLog::emergency($message, $scope = array())
CakeLog::alert($message, $scope = array())
CakeLog::critical($message, $scope = array())
CakeLog::error($message, $scope = array())
CakeLog::warning($message, $scope = array())
CakeLog::notice($message, $scope = array())
CakeLog::info($message, $scope = array())
CakeLog::debug($message, $scope = array())
```

## 에러 처리 (Error Handling)

> 원문: https://book.cakephp.org/2/en/development/errors.html

### 개요

- 2.0에서 `Object::cakeError()`가 제거되고 여러 예외(exception)로 대체됨
- 이전에 cakeError를 호출하던 코어 클래스는 모두 예외를 던짐
  - 애플리케이션 코드에서 직접 처리하거나, 내장 예외 처리에 맡기는 것 중 선택 가능
- 기본 에러 핸들러와 예외 핸들러로 쓸 메서드를 Configure로 지정 가능

### 에러 설정

- `app/Config/core.php`에서 설정함
- PHP 에러가 발생할 때마다 호출될 콜백을 정의할 수 있음
  - 익명 함수를 포함한 모든 PHP callable 가능
  - [예외](https://book.cakephp.org/2/en/development/exceptions.html)는 별도로 처리됨
- 기본 에러 처리 설정

```php
Configure::write('Error', array(
    'handler' => 'ErrorHandler::handleError',
    'level' => E_ALL & ~E_DEPRECATED,
    'trace' => true
));
```

- 에러 핸들러 설정 옵션
  - `handler` - callback - 에러를 처리할 콜백. 익명 함수를 포함한 모든 callable 타입 가능
  - `level` - int - 잡아낼 에러 레벨. PHP 내장 에러 상수와 비트마스크로 지정함
  - `trace` - boolean - 로그 파일에 에러의 스택 트레이스를 포함함
    - 각 에러 뒤에 스택 트레이스가 기록되어 에러가 어디서/언제 발생했는지 찾는 데 유용함
  - `consoleHandler` - callback - 콘솔 실행 시 에러를 처리할 콜백. 미정의 시 CakePHP 기본 핸들러 사용
- ErrorHandler 기본 동작
  - `debug` > 0이면 에러를 표시하고, debug = 0이면 에러를 로그로 기록함
  - 두 경우 모두 잡는 에러 종류는 `Error.level`로 제어됨
  - fatal 에러 핸들러는 `debug` 레벨이나 `Error.level`과 무관하게 호출되지만, 결과는 `debug` 레벨에 따라 다름
- 참고: 커스텀 에러 핸들러를 쓰면 에러 처리 함수에서 직접 참조하지 않는 한 `trace` 설정은 효과가 없음
- 2.2+에서 추가: `Error.consoleHandler` 옵션
- 2.2 변경: `Error.handler`, `Error.consoleHandler`가 fatal 에러 코드도 받음
  - 기본 동작: `debug` 비활성 시 내부 서버 에러 페이지, `debug` 활성 시 메시지/파일/라인을 보여주는 페이지

### 에러 핸들러 직접 만들기

- 어떤 콜백 타입으로든 에러 핸들러를 만들 수 있음
- 예: `AppError` 클래스로 에러 처리

```php
//in app/Config/core.php
Configure::write('Error.handler', 'AppError::handleError');

//in app/Config/bootstrap.php
App::uses('AppError', 'Lib');

//in app/Lib/AppError.php
class AppError {
    public static function handleError($code, $description, $file = null,
        $line = null, $context = null) {
        echo 'There has been an error!';
    }
}
```

- 에러가 날 때마다 'There has been an error!'를 출력함
- PHP 5.3 이상이면 익명 함수도 사용 가능

```php
Configure::write('Error.handler', function($code, $description, $file = null,
    $line = null, $context = null) {
    echo 'Oh no something bad happened';
});
```

- 설정한 에러 핸들러가 잡는 것은 PHP 에러임
  - 커스텀 에러 처리가 필요하면 [예외](https://book.cakephp.org/2/en/development/exceptions.html) 처리도 함께 설정하는 것이 좋음

### fatal 에러 동작 변경

- 2.2부터 `Error.handler`가 fatal 에러 코드도 받음
- CakePHP 에러 페이지를 보여주고 싶지 않다면 다음처럼 오버라이드함

```php
//in app/Config/core.php
Configure::write('Error.handler', 'AppError::handleError');

//in app/Config/bootstrap.php
App::uses('AppError', 'Lib');

//in app/Lib/AppError.php
class AppError {
    public static function handleError($code, $description, $file = null,
        $line = null, $context = null) {
        list(, $level) = ErrorHandler::mapErrorCode($code);
        if ($level === LOG_ERR) {
            // Ignore fatal error. It will keep the PHP error message only
            return false;
        }
        return ErrorHandler::handleError(
            $code,
            $description,
            $file,
            $line,
            $context
        );
    }
}
```

- 기본 fatal 에러 동작을 유지하려면 커스텀 핸들러에서 `ErrorHandler::handleFatalError()`를 호출함

## 예외 (Exceptions)

> 원문: https://book.cakephp.org/2/en/development/exceptions.html

### 개요

- 예외는 애플리케이션에서 다양한 용도로 사용 가능
- CakePHP는 내부적으로 로직 에러나 잘못된 사용을 알리는 데 예외를 사용함
- CakePHP가 던지는 모든 예외는 `CakeException`을 상속함
  - 클래스/태스크별 예외가 이 기본 클래스를 상속함
- HTTP 에러용 예외 클래스도 여럿 제공함

### 예외 설정

```php
Configure::write('Exception', array(
    'handler' => 'ErrorHandler::handleException',
    'renderer' => 'ExceptionRenderer',
    'log' => true
));
```

- `handler` - callback - 예외를 처리할 콜백. 익명 함수 포함 모든 콜백 타입 가능
- `renderer` - string - 처리되지 않은 예외를 렌더링할 클래스
  - 커스텀 클래스를 쓰면 파일을 `app/Lib/Error`에 둠
  - `render()` 메서드를 구현해야 함
- `log` - boolean - true면 예외와 스택 트레이스를 CakeLog에 기록함
- `consoleHandler` - callback - 콘솔 컨텍스트에서 예외를 처리할 콜백. 미정의 시 기본 핸들러 사용
- 기본 예외 렌더링은 HTML 페이지를 표시함
  - handler 변경: 예외 처리 과정 전체를 직접 제어
  - renderer 변경: 출력 타입/내용 변경이나 애플리케이션별 예외 처리 추가를 쉽게 할 수 있음
- 2.2+에서 추가: `Exception.consoleHandler` 옵션

### 예외 클래스

- 각 예외는 과거의 `cakeError()` 에러 메시지를 대체함
- 예외는 확장 가능하고 로직을 담을 수 있어 더 유연함
- 내장 예외 처리는 처리되지 않은 모든 예외를 잡아 유용한 페이지를 렌더링함
- 400번대 코드를 명시적으로 쓰지 않는 예외는 Internal Server Error로 취급됨

### 내장 예외

#### HTTP 예외

- 내부 프레임워크 예외 외에 HTTP 관련 예외가 있음

| 예외 | 용도 |
| --- | --- |
| `BadRequestException` | 400 Bad Request |
| `UnauthorizedException` | 401 Unauthorized |
| `ForbiddenException` | 403 Forbidden |
| `NotFoundException` | 404 Not found |
| `MethodNotAllowedException` | 405 Method Not Allowed |
| `InternalErrorException` | 500 Internal Server Error |
| `NotImplementedException` | 501 Not Implemented |

- 참고: 현재 렌더링되는 원문 페이지에서는 예외 클래스 이름이 누락되어 있어, 마크다운 변환 이전의 공식 RST 원본(cakephp/docs 2.x)에서 이름을 확인함
- 컨트롤러에서 실패 상태나 HTTP 에러를 나타낼 때 던짐
- 예: 항목이 없을 때 404 페이지 렌더링

```php
public function view($id) {
    $post = $this->Post->findById($id);
    if (!$post) {
        throw new NotFoundException('Could not find that post');
    }
    $this->set('post', $post);
}
```

- HTTP 에러에 예외를 쓰면 코드를 깔끔하게 유지하면서 클라이언트에 RESTful 응답을 줄 수 있음

#### 프레임워크 계층 예외

- `CakeException`
  - CakePHP의 기본 예외 클래스. CakePHP가 던지는 모든 프레임워크 계층 예외가 이 클래스를 상속함
  - CakeException을 상속해 자신만의 '프레임워크' 에러를 만들 수 있음
- `CakeBaseException` (2.3+에서 추가)
  - CakePHP의 기본 예외 클래스. 위의 모든 CakeException과 HttpException이 이 클래스를 상속함
- `responseHeader($header = null, $value = null)`
  - 모든 Http/CakePHP 예외는 CakeBaseException을 상속하며, 응답에 헤더를 추가하는 이 메서드를 가짐
  - `CakeResponse::header()` 참고
  - 예: 405 MethodNotAllowedException을 던질 때 RFC 2616은 "응답에 요청 리소스에 유효한 메서드 목록을 담은 Allow 헤더를 반드시 포함해야 한다(MUST)"고 규정함
- 코어 컴포넌트 여러 곳에서 던지는 프레임워크 예외

| 예외 | 의미 |
| --- | --- |
| `MissingViewException` | 선택한 뷰 파일을 찾을 수 없음 |
| `MissingLayoutException` | 선택한 레이아웃을 찾을 수 없음 |
| `MissingHelperException` | 헬퍼를 찾을 수 없음 |
| `MissingBehaviorException` | 설정한 behavior를 찾을 수 없음 |
| `MissingComponentException` | 설정한 컴포넌트를 찾을 수 없음 |
| `MissingTaskException` | 설정한 태스크를 찾을 수 없음 |
| `MissingShellException` | 셸 클래스를 찾을 수 없음 |
| `MissingShellMethodException` | 선택한 셸 클래스에 해당 이름의 메서드가 없음 |
| `MissingDatabaseException` | 설정한 데이터베이스가 없음 |
| `MissingConnectionException` | 모델의 커넥션이 없음 |
| `MissingTableException` | 모델의 테이블이 CakePHP 캐시나 데이터소스에 없음 |
| `MissingActionException` | 요청한 컨트롤러 액션을 찾을 수 없음 |
| `MissingControllerException` | 요청한 컨트롤러를 찾을 수 없음 |
| `PrivateActionException` | private 액션 접근 |

- `MissingTableException` 참고
  - 데이터소스에 새 테이블을 추가하면 모델 캐시(기본 `tmp/cache/models`)를 지워야 함
- `PrivateActionException` 참고
  - private/protected/`_` 접두사 액션에 접근하거나, prefix 라우트에 잘못 접근한 경우

### 컨트롤러에서 HTTP 예외 사용

- 컨트롤러 액션에서 HTTP 관련 예외를 던져 실패 상태를 나타냄

```php
public function view($id) {
    $post = $this->Post->findById($id);
    if (!$post) {
        throw new NotFoundException();
    }
    $this->set(compact('post'));
}
```

- 설정된 `Exception.handler`가 `NotFoundException`을 잡아 처리함
- 기본적으로 에러 페이지를 생성하고 예외를 로그로 기록함

### ExceptionRenderer

- `class ExceptionRenderer(Exception $exception)`
- `CakeErrorController`의 도움을 받아 애플리케이션에서 던진 모든 예외의 에러 페이지를 렌더링함
- 에러 페이지 뷰 위치: `app/View/Errors/`
  - 4xx 에러: `error400.ctp`
  - 5xx 에러: `error500.ctp`
  - 필요에 맞게 수정 가능
- 에러 페이지도 기본적으로 `app/Layouts/default.ctp`를 사용함
  - 다른 레이아웃(`app/Layouts/my_error.ctp`)을 쓰려면 `error400.ctp`, `error500.ctp`에 `$this->layout = 'my_error';`를 추가함
- 프레임워크 계층 예외마다 코어 템플릿에 전용 뷰 파일이 있음
  - 개발 중에만 쓰이므로 커스터마이즈할 필요는 거의 없음
  - debug를 끄면 모든 프레임워크 계층 예외는 `InternalErrorException`으로 변환됨

### 애플리케이션 예외 만들기

- 내장 [SPL 예외](https://www.php.net/manual/en/spl.exceptions.php), `Exception`, `CakeException` 중 무엇이든 상속 가능
- `Exception`이나 SPL 예외를 상속한 애플리케이션 예외는 운영 모드에서 500 에러로 취급됨
- `CakeException`은 특별함
  - 사용하는 코드에 따라 500 또는 404 에러로 강제 변환됨
  - 개발 모드에서는 클래스 이름에 맞는 새 템플릿만 있으면 유용한 정보를 보여줌

```php
class MissingWidgetException extends CakeException {};
```

- `app/View/Errors/missing_widget.ctp`를 만들면 보기 좋은 개발용 에러 페이지 제공 가능
- 운영 모드에서는 위 에러가 500 에러로 처리됨
- `CakeException` 생성자는 데이터 해시(배열)를 받도록 확장되어 있음
  - 해시가 messageTemplate에 보간되고, 개발 모드 에러 뷰에도 전달됨
  - 에러에 더 많은 컨텍스트를 담은 예외를 만들 수 있음
  - 메시지 템플릿을 주면 네이티브 `__toString()`도 정상 동작함

```php
class MissingWidgetException extends CakeException {
    protected $_messageTemplate = 'Seems that %s is missing.';
}

throw new MissingWidgetException(array('widget' => 'Pointy'));
```

- 내장 예외 핸들러가 잡으면 에러 뷰 템플릿에서 `$widget` 변수를 쓸 수 있음
- 예외를 문자열로 캐스팅하거나 `getMessage()`를 호출하면 `Seems that Pointy is missing.`을 얻음

#### 커스텀 상태 코드

- 예외 생성 시 코드를 바꿔 커스텀 HTTP 상태 코드를 만들 수 있음

```text
throw new MissingWidgetHelperException('Its not here', 501);
```

- `501` 응답 코드가 생성됨. 원하는 HTTP 상태 코드 무엇이든 사용 가능
- 개발 모드에서 예외 전용 템플릿이 없을 때
  - 코드가 `500` 이상이면 `error500` 템플릿
  - 그 외 코드는 `error400` 템플릿
- 커스텀 예외용 에러 템플릿을 정의했다면 개발 모드에서는 그 템플릿이 사용됨
- 운영에서도 자체 예외 처리 로직이 필요하면 다음 절 참고

### 예외 핸들러 확장 및 구현

- 애플리케이션별 예외 처리 방법 세 가지. 각각 제어 범위가 다름
  - `Configure::write('Exception.handler', 'YourClass::yourMethod');` 설정
  - `AppController::appError();` 구현
  - `Configure::write('Exception.renderer', 'YourClass');` 설정

#### `Exception.handler`로 예외 핸들러 직접 만들기

- 예외 처리 과정 전체를 완전히 제어함
- 사용할 클래스는 예외를 처리할 수 있도록 `app/Config/bootstrap.php`에서 로드해야 함
- 어떤 콜백 타입이든 가능
- `Exception.handler`를 설정하면 CakePHP는 다른 Exception 설정을 모두 무시함

```php
// in app/Config/core.php
Configure::write('Exception.handler', 'AppExceptionHandler::handle');

// in app/Config/bootstrap.php
App::uses('AppExceptionHandler', 'Lib');

// in app/Lib/AppExceptionHandler.php
class AppExceptionHandler {
    public static function handle($error) {
        echo 'Oh noes! ' . $error->getMessage();
        // ...
    }
    // ...
}
```

- 핸들러 안에서는 원하는 코드를 무엇이든 실행 가능
- 위 코드는 'Oh noes! ' + 예외 메시지를 출력함
- PHP 5.3이면 익명 함수도 가능

```php
Configure::write('Exception.handler', function ($error) {
    echo 'Ruh roh ' . $error->getMessage();
});
```

- 커스텀 핸들러에서 애플리케이션 예외별 처리를 분기할 수 있음

```php
// in app/Lib/AppErrorHandler.php
class AppErrorHandler {
    public static function handleException($error) {
        if ($error instanceof MissingWidgetException) {
            return self::handleMissingWidget($error);
        }
        // do other stuff.
    }
}
```

#### `AppController::appError()` 사용

- 커스텀 예외 핸들러 구현의 대안
- 주로 하위 호환성을 위해 제공됨 → 새 애플리케이션에는 권장하지 않음
- 기본 예외 렌더링 대신 이 컨트롤러 메서드가 호출됨
- 던져진 예외를 유일한 인자로 받음

```php
class AppController extends Controller {
    public function appError($error) {
        // custom logic goes here.
    }
}
```

#### `Exception.renderer`로 커스텀 렌더러 사용

- 예외 처리 자체는 맡기고 렌더링 방식만 바꾸고 싶을 때 사용
- `Configure::write('Exception.renderer', 'AppExceptionRenderer');`로 예외 페이지를 렌더링할 클래스를 지정함
  - 기본값은 `ExceptionRenderer`
- 커스텀 렌더러 클래스는 `app/Lib/Error` 또는 부트스트랩된 Lib 경로의 `Error` 디렉터리에 둠
- 애플리케이션 예외별 특화 처리 가능

```php
// in app/Lib/Error/AppExceptionRenderer.php
App::uses('ExceptionRenderer', 'Error');

class AppExceptionRenderer extends ExceptionRenderer {
    public function missingWidget($error) {
        echo 'Oops that widget is missing!';
    }
}
```

- `MissingWidgetException` 타입 예외를 처리하며, 해당 애플리케이션 예외의 표시/처리 로직을 정의함
- 예외 처리 메서드는 처리 중인 예외를 인자로 받음
- 참고: 커스텀 렌더러는 생성자에서 예외를 받고 render 메서드를 구현해야 함. 그렇지 않으면 추가 에러가 발생함
- 참고: 커스텀 `Exception.handler`를 쓰는 경우, 구현 안에서 참조하지 않는 한 이 설정은 효과가 없음

#### 예외 처리용 커스텀 컨트롤러

- ExceptionRenderer 서브클래스에서 `_getController` 메서드로 에러 처리용 커스텀 컨트롤러를 반환 가능
- 기본값은 `CakeErrorController`
  - 에러가 항상 표시되도록 일반 콜백 일부를 생략함
- 더 커스텀한 에러 처리 컨트롤러가 필요하면 `AppExceptionRenderer`에서 `_getController`를 구현함

```php
class AppExceptionRenderer extends ExceptionRenderer {
    protected function _getController($exception) {
        App::uses('SuperCustomErrorController', 'Controller');
        return new SuperCustomErrorController();
    }
}
```

- 또는 `app/Controller`에 CakeErrorController를 두어 코어 것을 덮어쓸 수도 있음
- 커스텀 컨트롤러를 쓸 경우 필요한 설정은 생성자나 render 메서드에서 모두 해야 함
  - 내장 `ErrorHandler` 클래스가 직접 호출하는 메서드는 이 둘뿐임

#### 예외 로깅

- 내장 예외 처리를 쓰면 core.php에서 `Exception.log`를 true로 설정해 ErrorHandler가 처리하는 모든 예외를 로그로 남길 수 있음
- 모든 예외가 `CakeLog`와 설정된 로거에 기록됨
- 참고: 커스텀 `Exception.handler`를 쓰는 경우, 구현 안에서 참조하지 않는 한 이 설정은 효과가 없음

## 디버깅 (Debugging)

> 원문: https://book.cakephp.org/2/en/development/debugging.html

### 개요

- 디버깅은 모든 개발 주기에서 피할 수 없는 필수 과정임
- CakePHP는 IDE/에디터와 직접 연결되는 도구는 없지만, 디버깅과 내부 동작 확인을 돕는 도구를 제공함

### 기본 디버깅: `debug()`

```text
debug(mixed $var, boolean $showHtml = null, $showFrom = true)
```

- `$var`: 출력할 내용. 배열과 객체에 잘 맞음
- `$showHtml`: true면 이스케이프 활성화. 2.0에서는 웹 요청 시 기본으로 이스케이프됨
- `$showFrom`: debug()가 호출된 파일과 라인을 표시함
- 전역 함수이며 PHP의 `print_r()`과 비슷하게 동작함
- 출력은 코어 debug 변수가 0보다 클 때만 보임
- 2.1 변경: 출력이 `var_dump()`와 더 비슷해졌고 내부적으로 `Debugger`를 사용함

### Debugger 클래스

- CakePHP 1.2에서 도입, 더 많은 디버깅 정보를 얻는 옵션 제공
- 덤프, 로깅, 에러 처리용 정적 함수를 가짐
- PHP 기본 에러 처리를 더 유용한 에러 리포트로 대체함
  - CakePHP에서 기본으로 Debugger의 에러 처리를 사용함
  - 다른 디버깅 기능처럼 `Configure::debug`가 0보다 커야 함
- 에러 발생 시 페이지에 정보를 출력하고 error.log에도 기록함
  - 에러 리포트에 스택 트레이스와 에러 발생 위치 코드 일부가 포함됨
  - "Error" 링크 → 스택 트레이스, "Code" 링크 → 에러를 일으킨 라인 표시

### Debugger 사용

- 먼저 `Configure::read('debug')`가 0보다 큰지 확인함

#### `Debugger::dump($var, $depth = 3)`

- 변수 내용을 출력함. 객체라면 모든 속성과 메서드를 출력함

```php
$foo = array(1,2,3);

Debugger::dump($foo);

// outputs
array(
    1,
    2,
    3
)

// simple object
$car = new Car();

Debugger::dump($car);

// outputs
Car
Car::colour = 'red'
Car::make = 'Toyota'
Car::model = 'Camry'
Car::mileage = '15000'
Car::accelerate()
Car::decelerate()
Car::stop()
```

- 2.1 변경: 가독성을 위해 출력 형식이 바뀜(`Debugger::exportVar()` 참고)
- 2.5.0 변경: `depth` 파라미터 추가

#### `Debugger::log($var, $level = 7, $depth = 3)`

- 호출 시점의 상세 스택 트레이스 로그를 생성함
- `Debugger::dump()`와 비슷한 데이터를 출력 버퍼 대신 debug.log에 기록함
- `app/tmp` 디렉터리(및 하위 내용)가 웹 서버에서 쓰기 가능해야 함
- 2.5.0 변경: `depth` 파라미터 추가

#### `Debugger::trace($options)`

- 현재 스택 트레이스를 반환함
- 각 줄에 호출한 메서드와 호출이 발생한 파일, 라인이 포함됨

```text
//In PostsController::index()
pr(Debugger::trace());

//outputs
PostsController::index() - APP/Controller/DownloadsController.php, line 48
Dispatcher::_invoke() - CORE/lib/Cake/Routing/Dispatcher.php, line 265
Dispatcher::dispatch() - CORE/lib/Cake/Routing/Dispatcher.php, line 237
[main] - APP/webroot/index.php, line 84
```

- 아래에서 위로 읽으면 현재 실행 중인 함수(스택 프레임)의 순서를 알 수 있음
  - index.php → `Dispatcher::dispatch()` → `Dispatcher::_invoke()` → `PostsController::index()`
- 재귀 연산이나 깊은 스택 작업에서 trace() 시점에 실행 중인 함수를 파악하는 데 유용함

#### `Debugger::excerpt($file, $line, $context)`

- 절대 경로 `$path` 파일에서 `$line` 라인을 강조하고 주변 `$context` 줄을 함께 가져옴

```php
pr(Debugger::excerpt(ROOT . DS . LIBS . 'debugger.php', 321, 2));

//will output the following.
Array
(
    [0] => <code><span style="color: #000000"> * @access public</span></code>
    [1] => <code><span style="color: #000000"> */</span></code>
    [2] => <code><span style="color: #000000">    function excerpt($file, $line, $context = 2) {</span></code>

    [3] => <span class="code-highlight"><code><span style="color: #000000">        $data = $lines = array();</span></code></span>
    [4] => <code><span style="color: #000000">        $data = @explode("\n", file_get_contents($file));</span></code>
)
```

- 내부용이지만 자체 에러 메시지나 로그 항목을 만들 때 유용함

#### `Debugger::exportVar($var, $recursion = 0)`

- 모든 타입의 변수를 디버그 출력용 문자열로 변환함
- Debugger 내부 변수 변환 대부분에 쓰이며, 직접 만든 Debugger에서도 사용 가능
- 2.1 변경: 2.1부터 출력이 달라짐

#### 기타

- `Debugger::invoke($debugger)`: CakePHP Debugger를 새 인스턴스로 교체함
- `Debugger::getType($var)`: 변수 타입 반환. 객체는 클래스 이름 반환 (2.1+에서 추가)

### 로깅을 이용한 디버깅

- 로그 메시지는 애플리케이션 디버깅의 또 다른 좋은 방법이며 `CakeLog`를 사용함
- `Object`를 상속한 모든 객체는 인스턴스 메서드 `log()`를 가짐

```php
$this->log('Got here', 'debug');
```

- 위 코드는 debug 로그에 `Got here`를 기록함
- 리다이렉트나 복잡한 루프가 얽힌 메서드 디버깅에 유용함
- CakeLog가 로드된 곳이라면 어디서든 `CakeLog::write()`를 정적으로 호출 가능

```php
// In app/Config/bootstrap.php
App::uses('CakeLog', 'Log');

// Anywhere in your application
CakeLog::write('debug', 'Got here');
```

### Debug Kit

- 여러 디버깅 도구를 제공하는 플러그인
- 렌더링된 HTML에 툴바를 띄워 애플리케이션과 현재 요청에 대한 많은 정보를 보여줌
- [DebugKit](https://github.com/cakephp/debug_kit/tree/2.2)에서 다운로드(2.x용은 2.2 브랜치)

### Xdebug

- 환경에 Xdebug PHP 확장이 있으면 fatal 에러에 Xdebug 스택 트레이스 상세가 추가로 표시됨
- 자세한 내용은 [Xdebug](https://xdebug.org) 참고

## 이벤트 시스템 (Events System)

> 원문: https://book.cakephp.org/2/en/core-libraries/events.html

### 개요

- 2.1+에서 추가
- 좋은 코드의 핵심은 객체를 느슨하게 결합(loosely coupled)하면서 강하게 응집(strongly cohesive)시키는 것임
  - 응집도: 클래스의 모든 메서드와 속성이 클래스 자체와 강하게 연관되어 있고, 다른 객체가 할 일을 하지 않는 정도
  - 결합도: 클래스가 외부 객체와 얼마나 "엮여" 있고 의존하는지의 정도
- 의존성을 하드코딩하지 않고 애플리케이션의 다른 부분과 깔끔하게 통신해야 할 때가 있음
  - 하드코딩하면 응집도가 떨어지고 결합도가 높아짐
- Observer 패턴: 객체가 다른 객체와 익명 리스너에게 변경을 알리는 패턴 → 이 목표 달성에 유용함
  - 리스너는 이벤트를 구독하고 관련 있을 때 동작함
- CakePHP는 jQuery 같은 JavaScript 라이브러리의 이벤트 발생/관리 방식을 여러 면에서 모방함
  - 이벤트 객체가 모든 리스너에 디스패치됨
  - 이벤트 객체는 이벤트 정보를 담고, 언제든 전파를 중단할 수 있게 함
  - 리스너는 스스로 등록하거나 등록을 다른 객체에 위임할 수 있음
  - 리스너는 나머지 콜백을 위해 상태와 이벤트 자체를 변경할 수 있음
- 이벤트 서브시스템은 Model, Behavior, Controller, View, Helper 콜백의 핵심임

### 이벤트 사용 예

- Cart 플러그인을 만들며 주문 로직에만 집중하고 싶은 상황
  - 배송 로직, 사용자 이메일 발송, 재고 차감은 넣고 싶지 않지만 플러그인 사용자에게는 중요한 작업임
- 이벤트 없이 하려면 모델에 behavior를 붙이거나 컨트롤러에 컴포넌트를 추가해야 함
  - behavior를 외부에서 로드하거나 플러그인 컨트롤러에 hook을 붙이는 코드가 필요해 대부분 어려움
- 이벤트를 쓰면 관심사를 깔끔히 분리하고, 다른 관심사가 이벤트로 플러그인에 hook할 수 있음
- Order 모델에서 주문 생성을 알리는 예

```php
// Cart/Model/Order.php
App::uses('CakeEvent', 'Event');
class Order extends AppModel {

    public function place($order) {
        if ($this->save($order)) {
            $this->Cart->remove($order);
            $event = new CakeEvent('Model.Order.afterPlace', $this, array(
                'order' => $order
            ));
            $this->getEventManager()->dispatch($event);
            return true;
        }
        return false;
    }
}
```

- 이메일 알림, 재고 갱신, 통계 로깅 등을 각 관심사에 집중하는 별도 객체에서 처리 가능

### 이벤트 매니저 접근

- 이벤트는 이벤트 매니저에 대해 발생함
- 모든 Model, View, Controller에서 `getEventManager()`로 접근 가능

```php
$events = $this->getEventManager();
```

- 모델은 각자 별도의 이벤트 매니저를 가짐
- View와 Controller는 이벤트 매니저 하나를 공유함
  - 모델 이벤트는 독립적으로 유지됨
  - 컴포넌트나 컨트롤러가 뷰에서 생성된 이벤트에 반응할 수 있음

#### 전역 이벤트 매니저

- 인스턴스 레벨 매니저 외에, 애플리케이션에서 발생하는 모든 이벤트를 수신하는 전역 이벤트 매니저를 제공함
  - 특정 인스턴스에 리스너를 붙이기 번거롭거나 어려울 때 유용함
- `CakeEventManager`의 싱글턴 인스턴스임
- 이벤트가 디스패치되면 전역 리스너와 인스턴스 레벨 리스너 모두에게 우선순위 순으로 전달됨
- 정적 메서드로 접근함

```php
// In any configuration file or piece of code that executes before the event
App::uses('CakeEventManager', 'Event');
CakeEventManager::instance()->attach(
    $aCallback,
    'Model.Order.afterPlace'
);
```

- 같은 이름이지만 subject가 다른 이벤트가 발생할 수 있음
  - 전역으로 붙인 함수에서는 버그 방지를 위해 보통 이벤트 객체의 subject를 확인해야 함
  - 전역 매니저의 유연함에는 추가 복잡도가 따름
- 2.5 변경
  - 2.5 이전: 전역 매니저 리스너는 별도 목록에 보관되며 인스턴스 리스너보다 **먼저** 실행됨
  - 2.5 이후: 전역/인스턴스 리스너가 우선순위 순서로 실행됨

### 이벤트 디스패치

- 이벤트 매니저 인스턴스를 얻은 뒤 `CakeEventManager::dispatch()`로 이벤트를 디스패치함
- 이 메서드는 `CakeEvent` 인스턴스를 받음

```php
// Create a new event and dispatch it.
$event = new CakeEvent('Model.Order.afterPlace', $this, array(
    'order' => $order
));
$this->getEventManager()->dispatch($event);
```

- `CakeEvent` 생성자 인자 3개
  - 1\. 이벤트 이름
    - 읽기 쉬우면서 최대한 고유하게 지음
    - 권장 규칙
      - 레이어 수준의 일반 이벤트: `Layer.eventName` (예: `Controller.startup`, `View.beforeRender`)
      - 레이어 내 특정 클래스의 이벤트: `Layer.Class.eventName` (예: `Model.User.afterRegister`, `Controller.Courses.invalidAccess`)
  - 2\. `subject`: 이벤트와 연관된 객체
    - 보통 자기 자신에 대한 이벤트를 발생시키므로 `$this`가 가장 흔함
    - `Component`가 컨트롤러 이벤트를 발생시킬 수도 있음
    - 리스너가 subject 객체 속성에 즉시 접근해 검사하거나 변경할 수 있어 중요함
  - 3\. 추가 이벤트 데이터
    - 리스너가 활용할 수 있는 어떤 데이터든 가능. 연관 배열 권장
- `CakeEventManager::dispatch()`는 이벤트 객체를 받아 구독 중인 모든 리스너에게 알림

### 리스너 등록

- 이벤트 콜백 등록에는 리스너가 권장 방식임
- 콜백을 등록할 클래스에 `CakeEventListener` 인터페이스를 구현함
  - `implementedEvents()` 메서드를 제공해야 함
  - 클래스가 처리할 모든 이벤트 이름을 담은 연관 배열을 반환함
- 예: 사용자 구매 이력을 계산해 사이트 전체 통계로 모으는 `UserStatistic` 리스너

```php
// In app/Lib/Event/UserStatistic.php
App::uses('CakeEventListener', 'Event');

class UserStatistic implements CakeEventListener {

    public function implementedEvents() {
        return array(
            'Model.Order.afterPlace' => 'updateBuyStatistic',
        );
    }

    public function updateBuyStatistic($event) {
        // Code to update statistics
    }
}

// In a controller or somewhere else where $this->Order is accessible
// Attach the UserStatistic object to the Order's event manager
$statistics = new UserStatistic();
$this->Order->getEventManager()->attach($statistics);
```

- `attach`는 `CakeEventListener` 인스턴스를 받음
- 내부적으로 이벤트 매니저가 `implementedEvents`를 이용해 올바른 콜백을 연결함

#### 전역 리스너 등록

- 관례적으로 이벤트 리스너는 `app/Lib/Event`에 둠 → 리스너 클래스를 찾기 쉬움
- 전역 리스너는 애플리케이션 부트스트랩 과정에서 붙이는 것을 권장함

```text
// In app/Config/bootstrap.php

// Load the global event listeners.
require_once APP . 'Config' . DS . 'events.php'
```

- cart 애플리케이션용 events 부트스트랩 파일 예

```php
// In app/Config/events.php

// Load event listeners
App::uses('UserStatistic', 'Lib/Event');
App::uses('ProductStatistic', 'Lib/Event');
App::uses('CakeEventManager', 'Event');

// Attach listeners.
CakeEventManager::instance()->attach(new UserStatistic());
CakeEventManager::instance()->attach(new ProductStatistic());
```

#### 익명 리스너 등록

- 리스너 객체가 일반적으로 더 나은 방식이지만, 어떤 `callable`이든 이벤트 리스너로 바인딩 가능
- 예: 주문을 로그 파일에 기록하는 익명 함수

```php
// Anonymous functions require PHP 5.3+
$this->Order->getEventManager()->attach(function($event) {
    CakeLog::write(
        'info',
        'A new order was placed with id: ' . $event->subject()->id
    );
}, 'Model.Order.afterPlace');
```

- 익명 함수 외에 PHP가 지원하는 다른 callable 타입도 사용 가능

```php
$events = array(
    'email-sending' => 'EmailSender::sendBuyEmail',
    'inventory' => array($this->InventoryManager, 'decrement'),
);
foreach ($events as $callable) {
    $eventManager->attach($callable, 'Model.Order.afterPlace');
}
```

### 우선순위 지정

- 리스너 호출 순서를 제어하고 싶을 때 사용함
  - 예: 사용자 통계 리스너는 스택 마지막에 호출되는 것이 이상적임
  - 마지막에 호출하면 이벤트가 취소되지 않았고 다른 리스너가 예외를 던지지 않았음을 보장할 수 있음
  - 다른 리스너가 subject나 이벤트 객체를 수정한 경우 최종 상태를 얻을 수 있음
- 우선순위는 리스너 추가 시 정수로 지정함
  - 숫자가 클수록 나중에 실행됨
  - 모든 리스너의 기본 우선순위는 `10`
  - 먼저 실행하려면 10보다 작은 값, 나중에 실행하려면 10보다 큰 값
- 우선순위가 같으면 붙인 순서대로 실행됨
- 콜백은 `attach` 메서드로, 리스너는 `implementedEvents`에서 우선순위를 지정함

```php
// Setting priority for a callback
$callback = array($this, 'doSomething');
$this->getEventManager()->attach(
    $callback,
    'Model.Order.afterPlace',
    array('priority' => 2)
);

// Setting priority for a listener
class UserStatistic implements CakeEventListener {
    public function implementedEvents() {
        return array(
            'Model.Order.afterPlace' => array(
                'callable' => 'updateBuyStatistic',
                'priority' => 100
            ),
        );
    }
}
```

- `CakeEventListener` 객체는 호출할 메서드와 우선순위를 배열로 지정해야 함
  - `callable` 키: 매니저가 클래스의 어떤 함수를 호출할지 읽는 특별한 배열 항목

### 이벤트 데이터를 함수 파라미터로 받기

- 기본적으로 리스너는 이벤트 객체를 유일한 파라미터로 받음
- 이벤트 객체가 필요 없는 이벤트라면 이벤트 데이터를 함수 파라미터로 받을 수 있음
  - CakePHP가 발생시키는 콜백이 하위 호환성 유지를 위해 이 기능을 사용함
- `attach` 세 번째 인자에 `passParams` 옵션을 주거나, `implementedEvents` 반환 배열에 선언함

```php
// Enabling passed parameters mode for an anonymous listener
$callback = array($this, 'doSomething');
$this->getEventManager()->attach(
    $callback,
    'Model.Order.afterPlace',
    array('passParams' => true)
);

// Enabling passed parameters mode for a listener
class UserStatistic implements CakeEventListener {
    public function implementedEvents() {
        return array(
            'Model.Order.afterPlace' => array(
                'callable' => 'updateBuyStatistic',
                'passParams' => true
            ),
        );
    }

    public function updateBuyStatistic($orderData) {
        // ...
    }
}
```

- `doSomething` 함수와 `updateBuyStatistic` 메서드는 `$event` 객체 대신 `$orderData`를 받음
  - 앞의 예제에서 `Model.Order.afterPlace` 이벤트를 데이터와 함께 발생시켰기 때문

```php
$event = new CakeEvent('Model.Order.afterPlace', $this, array(
    'order' => $order
));
$this->getEventManager()->dispatch($event);
```

- 참고: 이벤트 데이터가 배열일 때만 함수 인자로 전달 가능함
  - 다른 데이터 타입은 함수 파라미터로 변환할 수 없으므로, 이 옵션을 쓰지 않는 편이 대체로 적절함

### 이벤트 중단

- DOM 이벤트처럼 이벤트를 중단해 이후 리스너가 알림을 받지 못하게 할 수 있음
  - 모델 콜백(예: beforeSave)에서 더 진행할 수 없다고 판단되면 저장 작업을 중단하는 데서 볼 수 있음
- 콜백에서 `false`를 반환하거나 이벤트 객체의 `stopPropagation`을 호출함

```php
public function doSomething($event) {
    // ...
    return false; // stops the event
}

public function updateBuyStatistic($event) {
    // ...
    $event->stopPropagation();
}
```

- 이벤트를 중단하면 이후 콜백이 호출되지 않음
- 이벤트를 발생시킨 코드는 중단 여부에 따라 다르게 동작할 수 있음
  - 'after' 이벤트를 중단하는 것은 보통 의미가 없음
  - 'before' 이벤트 중단은 작업 전체를 막는 데 자주 쓰임
- 중단 여부는 이벤트 객체의 `isStopped()`로 확인함

```php
public function place($order) {
    $event = new CakeEvent(
        'Model.Order.beforePlace',
        $this, array('order' => $order)
    );
    $this->getEventManager()->dispatch($event);
    if ($event->isStopped()) {
        return false;
    }
    if ($this->Order->save($order)) {
        // ...
    }
    // ...
}
```

- `beforePlace` 처리 중 이벤트가 중단되면 주문이 저장되지 않음

### 이벤트 결과 받기

- 콜백이 값을 반환할 때마다 이벤트 객체의 `$result` 속성에 저장됨
  - 콜백이 이벤트 실행을 변경하도록 허용할 때 유용함
- 이벤트 결과는 result 속성을 직접 바꾸거나 콜백에서 값을 반환해 변경함

```php
// A listener callback
public function doSomething($event) {
    // ...
    $alteredData = $event->data['order'] + $moreData;
    return $alteredData;
}

// Another listener callback
public function doSomethingElse($event) {
    // ...
    $event->result['order'] = $alteredData;
}

// Using the event result
public function place($order) {
    $event = new CakeEvent(
        'Model.Order.beforePlace',
        $this, array('order' => $order)
    );
    $this->getEventManager()->dispatch($event);
    if (!empty($event->result['order'])) {
        $order = $event->result['order'];
    }
    if ($this->Order->save($order)) {
        // ...
    }
    // ...
}
```

- 이벤트 객체의 어떤 속성이든 변경해 다음 콜백에 전달 가능
- 대부분의 경우 이벤트 데이터나 결과로 객체를 넘기고 그 객체를 직접 변경하는 것이 가장 좋음
  - 참조가 유지되어 모든 콜백 호출에서 변경 사항이 공유됨

### 콜백과 리스너 제거

- `CakeEventManager::detach()`에 attach할 때 쓴 첫 두 인자를 넘겨 제거함

```php
// Attaching a function
$this->getEventManager()->attach(array($this, 'doSomething'), 'My.event');

// Detaching the function
$this->getEventManager()->detach(array($this, 'doSomething'), 'My.event');

// Attaching an anonymous function (PHP 5.3+ only);
$myFunction = function($event) { ... };
$this->getEventManager()->attach($myFunction, 'My.event');

// Detaching the anonymous function
$this->getEventManager()->detach($myFunction, 'My.event');

// Attaching a CakeEventListener
$listener = new MyEventListener();
$this->getEventManager()->attach($listener);

// Detaching a single event key from a listener
$this->getEventManager()->detach($listener, 'My.event');

// Detaching all callbacks implemented by a listener
$this->getEventManager()->detach($listener);
```

### 정리

- 이벤트는 애플리케이션의 관심사를 분리하고 클래스를 응집도 높고 서로 분리된 상태로 만드는 수단임
- 애플리케이션 코드의 결합을 끊고 확장 가능한 플러그인을 만드는 데 활용 가능
- 이벤트를 너무 많이 쓰면 디버깅이 어려워지고 추가 통합 테스트가 필요해짐

### 추가 자료

- [Collections](https://book.cakephp.org/2/en/core-libraries/collections.html)
- [Behaviors](https://book.cakephp.org/2/en/models/behaviors.html)
- [Components](https://book.cakephp.org/2/en/controllers/components.html)
- [Helpers](https://book.cakephp.org/2/en/views/helpers.html)

## 컬렉션 (Collections)

> 원문: https://book.cakephp.org/2/en/core-libraries/collections.html

### 개요

- Component, Helper, Behavior, Task는 비슷한 구조와 동작을 공유함
- 2.0에서 비슷한 객체들의 컬렉션을 다루는 통합 API가 도입됨
- 아래 예제는 Component 기준이지만 Helper, Behavior, Task도 동일하게 동작함

### 객체 로드와 언로드

- 모든 컬렉션에서 `load()`로 객체를 로드함

```php
$this->Prg = $this->Components->load('Prg');
$this->Prg->process();
```

- 컬렉션에 아직 로드되지 않았으면 새 인스턴스를 생성하고, 이미 로드되었으면 새로 만들지 않음
- 로드 시 추가 설정을 전달할 수 있음

```php
$this->Cookie = $this->Components->load('Cookie', array('name' => 'sweet'));
```

- 전달한 키/값은 컴포넌트 생성자로 넘어감
- 예외는 `className`
  - 컬렉션 안의 객체에 별칭(alias)을 붙이는 특수 키
  - 컴포넌트 이름과 실제 클래스 이름을 다르게 할 수 있어 코어 컴포넌트 확장 시 유용함

```php
$this->Auth = $this->Components->load(
    'Auth',
    array('className' => 'MyCustomAuth')
);
$this->Auth->user(); // Actually using MyCustomAuth::user();
```

- 언로드된 객체는 메모리에서 제거되고 이후 콜백이 호출되지 않음

```php
$this->Components->unload('Cookie');
$this->Cookie->read(); // Fatal error.
```

### 콜백 실행

- 컬렉션에서 콜백을 실행하면 활성화된 모든 객체의 해당 메서드가 호출됨
- 콜백 루프에 파라미터 전달 가능

```php
$this->Behaviors->trigger('afterFind', array($this, $results, $primary));
```

- `$this`는 모든 behavior의 afterFind 메서드에 첫 번째 인자로 전달됨
- 콜백 실행 제어 옵션
  - `breakOn`: 콜백 전파를 멈출 값(스칼라 또는 배열). 기본값 `false`
  - `break`: true면 중단 기능 활성화. 중단되면 마지막 반환값이 반환됨. `collectReturn`과 함께 쓰면 수집된 결과를 반환함. 기본값 `false`
  - `collectReturn`: true면 각 객체의 반환값을 배열로 모아 `trigger()`가 반환함. 기본값 `false`
  - `triggerDisabled`: 비활성화된 객체를 포함한 컬렉션의 모든 객체에서 콜백 실행. 기본값 false
  - `modParams`: 각 객체가 다음 객체로 넘어갈 파라미터를 수정할 수 있게 함
    - 정수 값이면 해당 인덱스의 파라미터를 수정 가능
    - null이 아닌 반환값이 지정한 인덱스의 파라미터를 수정함
    - 기본값 false

#### 콜백 루프 취소

- `break`, `breakOn` 옵션으로 JavaScript의 이벤트 전파 중단처럼 루프를 중간에 취소함

```php
$this->Behaviors->trigger(
    'beforeFind',
    array($this, $query),
    array('break' => true, 'breakOn' => false)
);
```

- 어떤 behavior든 beforeFind에서 `false`를 반환하면 이후 콜백은 호출되지 않고 `trigger()`도 false를 반환함

### 객체 활성화와 비활성화

- 컬렉션에 로드된 객체를 비활성화하면 `triggerDisabled` 옵션을 쓰지 않는 한 이후 콜백이 실행되지 않음

```php
// Disable the HtmlHelper
$this->Helpers->disable('Html');

// Re-enable the helper later on
$this->Helpers->enable('Html');
```

- 비활성화된 객체도 일반 메서드와 속성은 사용 가능함
  - 활성/비활성 객체의 주된 차이는 콜백 여부뿐임
- `enabled()`로 활성 객체 목록 조회 또는 특정 객체 활성 여부 확인

```php
// Check whether or not a specific helper is enabled.
$this->Helpers->enabled('Html');

// $enabled will contain an array of helper currently enabled.
$enabled = $this->Helpers->enabled();
```

### 객체 콜백 우선순위

- 이벤트 콜백처럼 객체 콜백 실행 순서에 우선순위를 줄 수 있음
  - 우선순위 값 처리와 실행 순서는 이벤트 시스템의 [우선순위 지정](https://book.cakephp.org/2/en/core-libraries/events.html#event-priorities)과 같음
- 선언 시 우선순위 지정

```php
class SomeController {
    public $components = array(
        'Foo', //Foo gets default priority 10
        // Bar's callbacks are triggered before Foo's
        'Bar' => array('priority' => 9)
    );

    public $helpers = array(
        // Cache's callbacks will be triggered last
        'Cache' => array('priority' => 12),
        'Asset',
        'Utility' //Utility has priority 10 same as Asset and its callbacks
                  //are triggered after Asset's
    );
}


class Post {
    public $actsAs = array(
        'DoFirst' => array('priority' => 1),
        'Media'
    );
}
```

- 동적으로 로드할 때 우선순위 지정

```php
$this->MyComponent = $this->Components->load(
    'MyComponent',
    array('priority' => 9)
);
```

- 런타임에 `ObjectCollection::setPriority()`로 우선순위 변경

```php
//For a single object
$this->Components->setPriority('Foo', 2);

//For multiple objects
$this->Behaviors->setPriority(array('Object1' => 8, 'Object2' => 9));
```
