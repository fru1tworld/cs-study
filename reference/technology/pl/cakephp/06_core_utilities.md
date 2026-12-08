# CakePHP 2.x 코어 유틸리티

## 유틸리티 목록

> 원문: https://book.cakephp.org/2/en/core-libraries/toc-utilities.html

- 원문 목차의 Utilities 항목: Caching, Email, File Folder, Hash, HttpSocket, Inflector, Internationalization And Localization, Logging, Number, Router, Sanitize, Security, Set, String, Time, Xml
- 이 문서에서 다루는 범위
  - App (클래스 로딩), Hash, Set, Inflector, CakeText(String), CakeTime, CakeNumber, CakeEmail, HttpSocket, Security, Xml, Folder & File, Sanitize, 전역 상수/함수
- Caching, Logging은 별도 파일에서 정리
- Router 유틸리티 페이지는 라우팅 문서로 안내만 하는 짧은 페이지임
  - URL을 controller, action, 파라미터 인덱스를 가진 배열로 파싱하고, 반대로 URL 배열(예: `array('controller' => 'posts', 'action' => 'index')`)을 문자열 URL로 변환함
  - 설정 방법은 라우팅 문서 참고

## App 클래스

> 원문: https://book.cakephp.org/2/en/core-utility-libraries/app.html

### 개요

- 경로 관리, 클래스 위치 탐색, 클래스 로딩을 담당하는 클래스
- 파일명/클래스명 컨벤션을 반드시 따라야 함

### 패키지(Packages)

- CakePHP는 패키지 개념으로 구성됨 → 각 클래스는 다른 클래스들이 있는 패키지(폴더)에 속함
- `App::build('APackage/SubPackage', $paths)`로 각 패키지의 위치를 지정할 수 있음
- 프레임워크의 거의 모든 클래스는 호환되는 직접 구현으로 교체 가능
  - 프레임워크가 기대하는 디렉터리 위치를 흉내 내서 libs 폴더에 클래스를 두면 됨
  - 예: 직접 만든 HttpSocket 클래스는 `app/Lib/Network/Http/HttpSocket.php`에 둠 → App이 CakePHP 내부 파일 대신 이 파일을 로드함

### App::uses() - 클래스 로딩

`static` App::**uses**(string $class, string $package)

- CakePHP의 클래스는 지연 로딩(lazy loading)됨
- 오토로더가 클래스를 찾으려면 먼저 어떤 패키지에 있는지 App에 알려줘야 함 → 클래스가 처음 사용될 때 파일을 찾아 로드
- 두 번째 인자는 코어 또는 app 안에서 클래스 파일이 있는 폴더 경로와 일치하면 됨

```php
App::uses('AppShell', 'Console/Command');           // Console Commands
App::uses('BakeTask', 'Console/Command/Task');      // Console Tasks
App::uses('PostsController', 'Controller');         // Controllers
App::uses('AuthComponent', 'Controller/Component'); // Components
App::uses('MyModel', 'Model');                      // Models
App::uses('TreeBehavior', 'Model/Behavior');        // Behaviors
App::uses('ThemeView', 'View');                     // Views
App::uses('HtmlHelper', 'View/Helper');             // Helpers
App::uses('PaymentProcessor', 'Lib');               // Libs
App::uses('Textile', 'Vendor');                     // Vendors
App::uses('CakeText', 'Utility');                   // Utilities
```

- 참고: vendor 로딩은 보통 컨벤션을 따르지 않는 패키지를 로딩하는 것이므로 대부분 `App::import()` 사용 권장
- 플러그인 클래스는 플러그인명을 명시

```php
// Load the class Comment in app/Plugin/PluginName/Model/Comment.php
App::uses('Comment', 'PluginName.Model');

// Load the class CommentComponent in
// app/Plugin/PluginName/Controller/Component/CommentComponent.php
App::uses('CommentComponent', 'PluginName.Controller/Component');
```

### 경로 조회

- `App::path(string $package, string $plugin = null)`: 패키지 경로 배열 반환

```php
// return the model paths in your application
App::path('Model');

// return the component paths in DebugKit
App::path('Component', 'DebugKit');
```

- `App::paths()`: App이 알고 있는 현재 로드된 모든 경로 반환. 특정 패키지만 필요하면 `App::path()` 사용
- `App::core(string $package)`: CakePHP 내부 패키지 경로. 예: `App::core('Cache/Engine');`
- `App::location(string $className)`: 클래스가 위치하도록 정의된 패키지 이름 반환
- `App::pluginPath(string $plugin)`: 플러그인 전체 경로. 예: `App::pluginPath('DebugKit');`
- `App::themePath(string $theme)`: 테마 전체 경로. 예: `App::themePath('purple');`

### App::build() - 검색 경로 추가

`static` App::**build**(array $paths = array(), mixed $mode = App::PREPEND)

- 파일 시스템 상의 각 패키지 위치를 설정
- 패키지별로 여러 검색 경로를 지정할 수 있으며, 지정한 순서대로 한 폴더씩 파일을 찾음
- 모든 경로는 디렉터리 구분자로 끝나야 함
- 예: 컨트롤러 경로를 추가하면 애플리케이션을 파일 시스템 여러 곳에 나눠 둘 수 있음

```php
//will setup a new search path for the Model package
App::build(array('Model' => array('/a/full/path/to/models/')));

//will setup the path as the only valid path for searching models
App::build(array('Model' => array('/path/to/models/')), App::RESET);

//will setup multiple search paths for helpers
App::build(array(
    'View/Helper' => array('/path/to/helpers/', '/another/path/')
));
```

- reset을 true로 설정하면 로드된 모든 플러그인이 잊혀지므로 다시 로드해야 함
- 1.x 스타일 키는 2.x 패키지명으로 바뀜: `'controllers'` → `'Controller'`, `'helpers'` → `'View/Helper'`
- 2.0에서 변경: app 경로와 core 경로를 더 이상 병합하지 않음
- 새 패키지 등록 (2.1에서 추가)

```php
App::build(array(
    'Service' => array('%s' . 'Service' . DS)
), App::REGISTER);
```

- `%s`는 `APP` 경로로 치환됨. 끝에 `/` 포함 필수
- 등록 후에는 다른 패키지와 동일하게 append/prepend/reset 가능

### App::objects() - 알려진 객체 조회

`static` App::**objects**(string $type, mixed $path = null, boolean $cache = true)

```php
//returns array('DebugKit', 'Blog', 'User');
App::objects('plugin');

//returns array('PagesController', 'BlogController');
App::objects('Controller');

// returns array('MyPluginPost', 'MyPluginComment');
App::objects('MyPlugin.Model');
```

- 2.0에서 변경된 점
  - 빈 결과나 잘못된 타입이면 false 대신 `array()` 반환
  - 코어 객체를 더 이상 반환하지 않음. `App::objects('core')`는 `array()` 반환
  - 완전한 클래스 이름을 반환

### App::import() - 파일 포함

`static` App::**import**(mixed $type = null, string $name = null, mixed $parent = true, array $search = array(), string $file = null, boolean $return = false)

- 대부분 인자 2개만 필요함
- 파일을 `require`하는 것과 동일 → 클래스는 이후 직접 초기화해야 함

```php
// The same as require('Controller/UsersController.php');
App::import('Controller', 'Users');

// We need to load the class
$Users = new UsersController();

// If we want the model associations, components, etc to be loaded
$Users->constructClasses();
```

- 과거 `App::import('Core', $class)`로 로드하던 클래스는 모두 `App::uses()`로 로드해야 함 → 이 변경으로 성능이 크게 향상됨
- 2.0에서 변경된 점
  - 클래스를 재귀적으로 찾지 않고 `App::build()`에 정의된 경로만 사용
  - `App::import('Component', 'Component')` 불가 → `App::uses('Component', 'Controller');`
  - `App::import('Lib', 'CoreClass')`, `App::import('Core', 'CoreClass')`로 코어 클래스 로딩 불가
  - 존재하지 않는 파일, 잘못된 타입/패키지명, `$name`과 `$file`이 null이면 false 반환
  - Vendor 파일 로딩 시 재귀 탐색하지 않으며, 파일명을 underscore로 변환하지도 않음

### 코어 클래스 오버라이드

- `App`, `Configure`를 제외한 거의 모든 프레임워크 클래스를 오버라이드 가능
- 프레임워크 내부 구조를 흉내 내서 `app/Lib`에 클래스 추가
  - `Dispatcher`: `app/Lib/Routing/Dispatcher.php`
  - `CakeRoute`: `app/Lib/Routing/Route/CakeRoute.php`
  - `Model`: `app/Lib/Model/Model.php`

### Vendor 파일 로딩

- 컨벤션을 따르는 vendor 클래스는 `App::uses()`로 로드. 하위 디렉터리는 `App::build()`로 경로 추가

```php
// Load the class Geshi in app/Vendor/Geshi.php
App::uses('Geshi', 'Vendor');

// Load the class ClassInSomePackage in
// app/Vendor/SomePackage/ClassInSomePackage.php
App::build(array('Vendor' => array(APP . 'Vendor' . DS . 'SomePackage' . DS)));
App::uses('ClassInSomePackage', 'Vendor');
```

- 파일명과 클래스명이 다르거나 클래스가 없는 vendor 파일은 `App::import()` 사용
- `/vendors` 디렉터리에 있어도 자동으로 찾음

```php
// app/Vendor/geshi.php (파일명은 소문자여야 함)
App::import('Vendor', 'geshi');

// app/Vendor/flickr/flickr.php
App::import('Vendor', 'flickr', array('file' => 'flickr/flickr.php'));

// app/Vendor/some.name.php
App::import('Vendor', 'SomeName', array('file' => 'some.name.php'));

// app/Vendor/services/well.named.php
App::import(
    'Vendor',
    'WellNamed',
    array('file' => 'services' . DS . 'well.named.php')
);

// app/Plugin/Awesome/Vendor/services/well.named.php
App::import(
    'Vendor',
    'Awesome.WellNamed',
    array('file' => 'services' . DS . 'well.named.php')
);

// vendors/vendorName/libFile.php
App::import(
    'Vendor',
    'aUniqueIdentifier',
    array('file' => 'vendorName' . DS . 'libFile.php')
);
```

### init / load / shutdown

- `App::init()`: App 캐시 초기화, shutdown 함수 등록
- `App::load(string $className)`: 자동 클래스 로딩 처리. `App::uses()`로 정의한 패키지를 전체 경로로 변환해 로드. 파일명은 클래스명을 따라야 함 (예: `MyCustomClass` → `MyCustomClass.php`)
- `App::shutdown()`: 객체 소멸자. `$_map`에 변경이 있으면 캐시 파일 기록

## Hash

> 원문: https://book.cakephp.org/2/en/core-utility-libraries/hash.html

### 개요

- 2.2에서 추가됨 (2.5.2에서 사용 가능)
- 배열 관리를 위한 정적 유틸리티 모음
- Inflector처럼 모델이나 컨트롤러 어디서든 호출 가능. 예: `Hash::combine()`

### Hash 경로 문법

- `Hash`의 모든 메서드가 사용하는 경로 문법. 단, 모든 메서드가 문법의 모든 부분을 지원하지는 않음
- 경로 표현식은 여러 토큰으로 구성되며 토큰은 두 그룹으로 나뉨
  - Expression: 배열 데이터를 순회하는 데 사용
  - Matcher: 요소를 한정(필터)하는 데 사용. expression 요소에 붙여 씀

#### Expression 종류

| Expression | 정의 |
|----|----|
| `{n}` | 숫자 키. 모든 문자열 또는 숫자 키와 매치됨 |
| `{s}` | 문자열. 숫자 문자열을 포함한 모든 문자열 값과 매치됨 |
| `{*}` | 타입과 무관하게 모든 값 |
| `Foo` | 정확히 같은 값의 키와 매치 |

- 모든 expression 요소는 모든 메서드에서 지원됨
- attribute matching은 `extract()`, `combine()`, `format()`, `check()`, `map()`, `reduce()`, `apply()`, `sort()`, `insert()`, `remove()`, `nest()`에서만 사용 가능

#### Attribute Matching 종류

| Matcher | 정의 |
|----|----|
| `[id]` | 주어진 배열 키를 가진 요소와 매치 |
| `[id=2]` | id가 2인 요소 |
| `[id!=2]` | id가 2가 아닌 요소 |
| `[id>2]` | id가 2보다 큰 요소 |
| `[id>=2]` | id가 2 이상인 요소 |
| `[id<2]` | id가 2보다 작은 요소 |
| `[id<=2]` | id가 2 이하인 요소 |
| `[text=/.../]` | `...` 안의 정규식과 매치되는 값을 가진 요소 |

- matcher는 매치하고 싶은 expression 요소(`{n}`, `{s}` 등) 뒤에 붙여 사용
- `name`이 매치되는 요소의 `id`만 반환하는 예

```php
$users = Array(
     Array('id' => 123, 'name'=> 'fred', 'surname' => 'bloggs'),
     Array('id' => 245, 'name' => 'fred', 'surname' => 'smith'),
     Array('id' => 356, 'name' => 'joe', 'surname' => 'smith')
   );
$ids = Hash::extract($users, '{n}[name=fred].id');
// $ids will be array (123, 245)
```

- 2.5에서 변경: `insert()`, `remove()`에 matcher 지원 추가 (2.5.2에서 사용 가능)

### get / extract

- `Hash::get(array $data, $path, $default = null)`
  - `extract()`의 단순화 버전. 직접 경로 표현식만 지원 (`{n}`, `{s}`, matcher 미지원)
  - 배열에서 값 하나만 정확히 꺼낼 때 사용
  - `$default`: 경로를 찾지 못했을 때 반환할 기본값 (2.5에서 추가)
- `Hash::extract(array $data, $path)`
  - 모든 expression, matcher 지원
  - 루프 없이 경로 표현식으로 원하는 요소를 추출

```php
// Common Usage:
$users = $this->User->find("all");
$results = Hash::extract($users, '{n}.User.id');
// $results equals:
// array(1,2,3,4,5,...);
```

### insert / remove

- `Hash::insert(array $data, $path, $values = null)`: `$path` 위치에 데이터 삽입
- `Hash::remove(array $data, $path)`: `$path`와 매치되는 모든 요소 제거
- 둘 다 `{n}`, `{s}`로 여러 지점을 한 번에 처리 가능. 2.5.0부터 attribute matching 표현식 사용 가능

```php
$a = array(
    'pages' => array('name' => 'page')
);
$result = Hash::insert($a, 'files', array('name' => 'files'));
// array('pages' => array('name' => 'page'), 'files' => array('name' => 'files'))

$users = $this->User->find('all');
$users = Hash::insert($users, '{n}.User.new', 'value');

$result = Hash::remove($result, 'files');
// array('pages' => array('name' => 'page'))
```

### combine

`static` Hash::**combine**(array $data, $keyPath, $valuePath = null, $groupPath = null)

- `$keyPath`를 키 경로로, 선택적으로 `$valuePath`를 값 경로로 사용해 연관 배열 생성
- `$valuePath` 미지정 또는 매치 실패 시 값은 null
- `$groupPath`를 지정하면 그 경로로 얻은 값으로 그룹화

```php
$a = array(
    array('User' => array('id' => 2, 'group_id' => 1,
        'Data' => array('user' => 'mariano.iglesias', 'name' => 'Mariano Iglesias'))),
    array('User' => array('id' => 14, 'group_id' => 2,
        'Data' => array('user' => 'phpnut', 'name' => 'Larry E. Masters'))),
);

$result = Hash::combine($a, '{n}.User.id');
// array(2 => null, 14 => null)

$result = Hash::combine($a, '{n}.User.id', '{n}.User.Data.name');
// array(2 => 'Mariano Iglesias', 14 => 'Larry E. Masters')

$result = Hash::combine($a, '{n}.User.id', '{n}.User.Data.name', '{n}.User.group_id');
// array(1 => array(2 => 'Mariano Iglesias'), 2 => array(14 => 'Larry E. Masters'))
```

- `$keyPath`, `$valuePath` 모두 배열로 줄 수 있음 → 첫 번째 값은 포맷 문자열, 나머지 경로 값이 포맷에 들어감

```php
$result = Hash::combine(
    $a,
    '{n}.User.id',
    array('%s: %s', '{n}.User.Data.user', '{n}.User.Data.name'),
    '{n}.User.group_id'
);
// array(1 => array(2 => 'mariano.iglesias: Mariano Iglesias'),
//       2 => array(14 => 'phpnut: Larry E. Masters'))

$result = Hash::combine(
    $a,
    array('%s: %s', '{n}.User.Data.user', '{n}.User.Data.name'),
    '{n}.User.id'
);
// array('mariano.iglesias: Mariano Iglesias' => 2, 'phpnut: Larry E. Masters' => 14)
```

### format

`static` Hash::**format**(array $data, array $paths, $format)

- 여러 경로로 추출한 값을 `sprintf` 포맷 문자열로 포맷한 결과 목록 반환

```php
// $data는 Person(first_name, something) 레코드 3건
// something 값: '42', '{0}', '{1}'
$res = Hash::format($data, array('{n}.Person.first_name', '{n}.Person.something'), '%2$d, %1$s');
// array('42, Nate', '0, Larry', '0, Garrett')

$res = Hash::format($data, array('{n}.Person.first_name', '{n}.Person.something'), '%1$s, %2$d');
// array('Nate, 42', 'Larry, 0', 'Garrett, 0')
```

### contains / check

- `Hash::contains(array $data, array $needle)`: 한 배열이 다른 배열의 키와 값을 정확히 포함하는지 판별

```php
$a = array(array('name' => 'main'), array('name' => 'about'));
$b = array(array('name' => 'main'), array('name' => 'about'),
    array('name' => 'contact'), 'a' => 'b');

$result = Hash::contains($a, $a);
// true
$result = Hash::contains($a, $b);
// false
$result = Hash::contains($b, $a);
// true
```

- `Hash::check(array $data, string $path = null)`: 특정 경로가 배열에 설정되어 있는지 확인

```php
$set = array(
    'My Index 1' => array('First' => 'The first item')
);
$result = Hash::check($set, 'My Index 1.First');
// $result == True

$result = Hash::check($set, 'My Index 1');
// $result == True
```

### filter

`static` Hash::**filter**(array $data, $callback = array('Hash', 'filter'))

- 배열에서 빈 요소를 걸러냄. 단 `'0'`은 유지
- 커스텀 `$callback` 지정 가능. 콜백이 `false`를 반환하면 결과에서 제거

```php
$data = array(
    '0',
    false,
    true,
    0,
    array('one thing', 'I can tell you', 'is you got to be', false)
);
$res = Hash::filter($data);
// [0] => 0, [2] => true, [3] => 0,
// [4] => array('one thing', 'I can tell you', 'is you got to be')
```

### flatten / expand

- `Hash::flatten(array $data, string $separator = '.')`: 다차원 배열을 1차원으로 펼침
- `Hash::expand(array $data, string $separator = '.')`: `flatten()`으로 펼친 배열을 다시 확장

```php
$arr = array(
    array('Post' => array('id' => '1', 'title' => 'First Post'),
          'Author' => array('id' => '1', 'user' => 'Kyle')),
    array('Post' => array('id' => '2', 'title' => 'Second Post'),
          'Author' => array('id' => '3', 'user' => 'Crystal')),
);
$res = Hash::flatten($arr);
// array('0.Post.id' => 1, '0.Post.title' => 'First Post',
//       '0.Author.id' => 1, '0.Author.user' => 'Kyle',
//       '1.Post.id' => 2, ... '1.Author.user' => 'Crystal')
// Hash::expand($res)는 원래 $arr 구조를 반환
```

### merge

`static` Hash::**merge**(array $data, array $merge[, array $n])

- PHP `array_merge`와 `array_merge_recursive`의 혼합형
  - 키가 배열을 담고 있으면 재귀적으로 동작 (`array_merge`와 다름)
  - 키가 문자열을 담고 있으면 재귀적으로 합치지 않음 (`array_merge_recursive`와 다름)
- 인자 개수 제한 없음. 배열이 아닌 인자는 배열로 캐스팅

```php
$arrayB = 4;
$arrayC = array(0 => "test array", "cats" => "dogs", "people" => 1267);
$arrayD = array("cats" => "felines", "dog" => "angry");
$res = Hash::merge($array, $arrayB, $arrayC, $arrayD);
// $array의 [0], [1] 뒤에 [2] => 4, [3] => test array,
// [cats] => felines, [people] => 1267, [dog] => angry 가 붙음
```

### numeric / dimensions / maxDimensions

- `Hash::numeric(array $data)`: 배열의 모든 값이 숫자인지 확인

```php
$data = array('one');
$res = Hash::numeric(array_keys($data));
// $res is true

$data = array(1 => 'one');
$res = Hash::numeric($data);
// $res is false
```

- `Hash::dimensions(array $data)`: 배열 차원 수. 첫 번째 요소의 차원만 고려
- `Hash::maxDimensions(array $data)`: 모든 요소 중 가장 깊은 차원 수

```php
$data = array('1' => '1.1', '2', '3' => array('3.1' => '3.1.1'));
$result = Hash::dimensions($data);
// $result == 1
$result = Hash::maxDimensions($data);
// $result == 2

$data = array('1' => array('1.1' => '1.1.1'), '2', '3' => array('3.1' => array('3.1.1' => '3.1.1.1')));
$result = Hash::dimensions($data);
// $result == 2
$result = Hash::maxDimensions($data);
// $result == 3
```

### map / reduce / apply

- `Hash::map(array $data, $path, $function)`: `$path`로 추출한 결과에 `$function`을 매핑해 새 배열 생성
- `Hash::reduce(array $data, $path, $function)`: 추출 결과를 `$function`으로 축약해 단일 값 생성
- `Hash::apply(array $data, $path, $function)`: 추출한 값 집합에 콜백 적용. 콜백은 추출 값들을 첫 번째 인자로 받음
- 세 메서드 모두 expression과 matcher 사용 가능

```php
// Call the noop function $this->noop() on every element of $data
$result = Hash::map($data, "{n}", array($this, 'noop'));

function noop($array) {
 // Do stuff to array and return the result
 return $array;
}
```

### sort

`static` Hash::**sort**(array $data, $path, $dir, $type = 'regular')

- 경로로 지정한 값 기준으로 배열 정렬. expression 요소만 지원

```php
$a = array(
    0 => array('Person' => array('name' => 'Jeff')),
    1 => array('Shirt' => array('color' => 'black'))
);
$result = Hash::sort($a, '{n}.Person.name', 'asc');
// [0] => Shirt(black), [1] => Person(Jeff)
```

- `$dir`: `asc` 또는 `desc`
- `$type`
  - `regular`: 일반 정렬
  - `numeric`: 숫자 값으로 정렬
  - `string`: 문자열 값으로 정렬
  - `natural`: 사람이 읽기 편한 순서. 예: `foo10`이 `foo2` 뒤에 옴. PHP 5.4 이상 필요
- 2.8+에서 추가: `$type`에 배열 지정 가능, `ignoreCase` 옵션으로 대소문자 무시 정렬 (2.5.2에서는 사용 불가)

### diff / mergeDiff

- `Hash::diff(array $data, array $compare)`: 두 배열의 차이 계산

```php
$a = array(array('name' => 'main'), array('name' => 'about'));
$b = array(array('name' => 'main'), array('name' => 'about'), array('name' => 'contact'));

$result = Hash::diff($a, $b);
// array(2 => array('name' => 'contact'))
```

- `Hash::mergeDiff(array $data, array $compare)`: 두 배열을 병합하면서 차이 나는 데이터를 결과 끝에 붙임

```php
$array1 = array('ModelOne' => array('id' => 1001, 'field_one' => 'a1.m1.f1', 'field_two' => 'a1.m1.f2'));
$array2 = array('ModelOne' => array('id' => 1003, 'field_one' => 'a3.m1.f1', 'field_two' => 'a3.m1.f2', 'field_three' => 'a3.m1.f3'));
$res = Hash::mergeDiff($array1, $array2);
// ModelOne => id 1001, field_one a1.m1.f1, field_two a1.m1.f2, field_three a3.m1.f3
```

### normalize

`static` Hash::**normalize**(array $data, $assoc = true)

- `$assoc`가 true이면 연관 배열로 정규화. 값이 있는 숫자 키 → 그 값이 문자열 키가 되고 값은 null
- 정규화된 배열은 `Hash::merge()`와 함께 쓰기 쉬움

```php
$b = array(
    'Cacheable' => array('enabled' => false),
    'Limit',
    'Bindable',
    'Validator',
    'Transactional'
);
$result = Hash::normalize($b);
// array('Cacheable' => array('enabled' => false), 'Limit' => null,
//       'Bindable' => null, 'Validator' => null, 'Transactional' => null)
```

### nest

`static` Hash::**nest**(array $data, array $options = array())

- 평평한 배열을 중첩(threaded) 구조로 변환. `Model::find('threaded')` 등이 사용
- 옵션
  - `children`: 자식에 사용할 키 이름. 기본값 `'children'`
  - `idPath`: 각 항목 식별 키 경로. `Hash::extract()` 호환. 기본값 `{n}.$alias.id`
  - `parentPath`: 부모 식별 키 경로. 기본값 `{n}.$alias.parent_id`
  - `root`: 최상위로 삼을 결과의 id

```php
$data = array(
    array('ModelName' => array('id' => 1, 'parent_id' => null)),
    array('ModelName' => array('id' => 2, 'parent_id' => 1)),
    array('ModelName' => array('id' => 3, 'parent_id' => 1)),
    array('ModelName' => array('id' => 4, 'parent_id' => 1)),
    array('ModelName' => array('id' => 5, 'parent_id' => 1)),
    array('ModelName' => array('id' => 6, 'parent_id' => null)),
    array('ModelName' => array('id' => 7, 'parent_id' => 6)),
    array('ModelName' => array('id' => 8, 'parent_id' => 6)),
    array('ModelName' => array('id' => 9, 'parent_id' => 6)),
    array('ModelName' => array('id' => 10, 'parent_id' => 6))
);

$result = Hash::nest($data, array('root' => 6));
// id 6 항목 하나가 최상위가 되고, 'children'에 id 7~10 항목이 들어감
// (각 자식의 'children'은 array())
```

## Set

> 원문: https://book.cakephp.org/2/en/core-utility-libraries/set.html

- 배열 관리용 정적 유틸리티. `Set::combine()`처럼 호출
- 2.2에서 deprecated → `Hash` 클래스 사용 권장 (더 일관된 인터페이스와 API 제공)
- 레거시 코드에서 자주 보이므로 경로 문법 차이만 정리함

### Set 호환 경로 문법

| Expression | 정의 |
|----|----|
| {n} | 숫자 키 |
| {s} | 문자열 |
| Foo | 중괄호 없는 문자열은 문자열 리터럴로 취급 |
| {\[a-z\]+} | {n}, {s} 외에 중괄호로 감싼 문자열은 정규식으로 해석 |

```php
$a = array(
    0 => array('Person' => array('name' => 'Jeff'), 'Friend' => array(array('name' => 'Nate'))),
    1 => array('Person' => array('name' => 'Tracy'),'Friend' => array(array('name' => 'Lindsay'))),
    2 => array('Person' => array('name' => 'Adam'),'Friend' => array(array('name' => 'Bob')))
);
$result = Set::sort($a, '{n}.Person.name', 'asc');
/* result now looks like
 array(
    0 => array('Person' => array('name' => 'Adam'),'Friend' => array(array('name' => 'Bob'))),
    1 => array('Person' => array('name' => 'Jeff'), 'Friend' => array(array('name' => 'Nate'))),
    2 => array('Person' => array('name' => 'Tracy'),'Friend' => array(array('name' => 'Lindsay')))
);
*/
```

### 메서드 목록

- 원문에 정의된 정적 메서드: `apply`, `check`, `classicExtract`, `combine`, `contains`, `countDim`, `diff`, `enum`, `extract`, `filter`, `flatten`, `format`, `insert`, `map`, `matches`, `merge`, `nest`, `normalize`, `numeric`, `pushDiff`, `remove`, `reverse`, `sort`
- 인자 순서가 Hash와 다른 경우가 있으므로 주의
  - 예: `Set::extract($path, $data = null, $options = array())` vs `Hash::extract(array $data, $path)`
  - 예: `Set::apply($path, $array, $callback, $options = array())` vs `Hash::apply(array $data, $path, $function)`

## Inflector

> 원문: https://book.cakephp.org/2/en/core-utility-libraries/inflector.html

- 문자열을 받아 복수형 변환, camelize 등 단어 변형을 처리하는 클래스
- 보통 정적으로 호출. 예: `Inflector::pluralize('example')` → "examples"
- [inflector.cakephp.org](https://inflector.cakephp.org/)에서 온라인으로 확인 가능

| 메서드 | 입력 | 출력 |
|----|----|----|
| `pluralize($singular)` | Apple, Orange, Person, Man | Apples, Oranges, People, Men |
| `singularize($plural)` | Apples, Oranges, People, Men | Apple, Orange, Person, Man |
| `camelize($underscored)` | Apple_pie, some_thing, people_person | ApplePie, SomeThing, PeoplePerson |
| `underscore($camelCase)` | applePie, someThing | apple_pie, some_thing |
| `humanize($underscored)` | apple_pie, some_thing, people_person | Apple Pie, Some Thing, People Person |
| `tableize($camelCase)` | Apple, UserProfileSetting, Person | apples, user_profile_settings, people |
| `classify($underscored)` | apples, user_profile_settings, people | Apple, UserProfileSetting, Person |
| `variable($underscored)` | apples, user_result, people_people | apples, userResult, peoplePeople |
| `slug($word, $replacement = '_')` | apple purée | apple_puree |

- 주의 사항
  - `pluralize()`: 이미 복수형인 명사는 항상 올바르게 변환되지 않을 수 있음
  - `singularize()`: 이미 단수형인 명사는 항상 올바르게 변환되지 않을 수 있음
  - `underscore()`: camelCase 형식 단어만 변환함. 공백이 포함된 단어는 소문자가 되지만 underscore는 들어가지 않음
  - `slug()`: 특수 문자를 라틴 문자로 바꾸고, 매치되지 않는 문자와 공백은 underscore로 바꿈. UTF-8 인코딩을 전제로 함
- `Inflector::reset()`: Inflector를 초기 상태로 되돌림. 테스트에서 유용함
- `Inflector::rules($type, $rules, $reset = false)`: 새 inflection/transliteration 규칙 정의. 자세한 내용은 Configuration 문서의 Inflection Configuration 참고

## CakeText (String)

> 원문: https://book.cakephp.org/2/en/core-utility-libraries/string.html

### 개요

- 문자열 생성/조작용 편의 메서드 모음. 보통 정적으로 호출. 예: `CakeText::uuid()`
- 2.7에서 deprecated: `String` 클래스 → `CakeText` 클래스로 대체
  - 하위 호환을 위해 `String`도 계속 사용 가능
  - `CakeText`는 PHP 7과 HHVM 호환성을 제공하므로 사용 권장 (PHP 7에서 `String`이 예약어가 되기 때문)
  - `CakeText`는 2.7+에서 추가 → 2.5.2에서는 `String` 클래스를 사용해야 함
- View 밖에서 `TextHelper` 기능이 필요할 때 사용

```php
class UsersController extends AppController {

    public $components = array('Auth');

    public function afterLogin() {
        App::uses('CakeText', 'Utility');
        $message = $this->User->find('new_message');
        if (!empty($message)) {
            // notify user of new message
            $this->Session->setFlash(__('You have a new message: %s', CakeText::truncate($message['Message']['body'], 255, array('html' => true))));
        }
    }
}
```

- 2.5.2에서는 위 코드의 `App::uses('CakeText', 'Utility')`를 `App::uses('String', 'Utility')`로, `CakeText::`를 `String::`으로 씀
- 2.1에서 변경: `TextHelper`의 일부 메서드가 이 클래스로 이동

### CakeText::uuid()

- RFC 4122에 따른 고유 식별자 생성
- 형식: `485fc381-e790-47a3-9794-1337c0a8fe68` 같은 128비트 문자열

```php
CakeText::uuid(); // 485fc381-e790-47a3-9794-1337c0a8fe68
```

### CakeText::tokenize()

`static` CakeText::**tokenize**($data, $separator = ',', $leftBound = '(', $rightBound = ')')

- `$separator`로 문자열을 토큰화하되, `$leftBound`와 `$rightBound` 사이의 `$separator`는 무시
- 태그 목록처럼 규칙적인 형식의 데이터를 나눌 때 유용함

```php
$data = "cakephp 'great framework' php";
$result = CakeText::tokenize($data, ' ', "'", "'");
// result contains
array('cakephp', "'great framework'", 'php');
```

### CakeText::insert()

`static` CakeText::**insert**($string, $data, $options = array())

- 문자열 템플릿을 만들고 key/value 치환을 수행

```php
CakeText::insert('My name is :name and I am :age years old.', array('name' => 'Bob', 'age' => '65'));
// generates: "My name is Bob and I am 65 years old."
```

### CakeText::cleanInsert()

`static` CakeText::**cleanInsert**($string, $options = array())

- `CakeText::insert`로 포맷한 문자열을 `$options`의 'clean' 키에 따라 정리
- 기본 방식은 text, html도 사용 가능
- 치환되지 않은 placeholder 주변의 공백과 불필요한 마크업을 제거하는 것이 목적

```php
$options = array(
    'clean' => array(
        'method' => 'text', // or html
    ),
    'before' => '',
    'after' => ''
);
```

### CakeText::wrap()

`static` CakeText::**wrap**($text, $options = array())

- 텍스트 블록을 지정한 너비로 줄바꿈하고 들여쓰기도 가능
- 단어가 줄 사이에서 잘리지 않도록 지능적으로 줄바꿈 가능

```php
$text = 'This is the song that never ends.';
$result = CakeText::wrap($text, 22);

// returns
This is the song
that never ends.
```

- 옵션
  - `width`: 줄바꿈 너비. 기본값 72
  - `wordWrap`: 단어 단위로 줄바꿈할지 여부. 기본값 true
  - `indent`: 들여쓰기 문자. 기본값 ''
  - `indentAt`: 들여쓰기를 시작할 줄 번호. 기본값 0

### CakeText::highlight()

`method` CakeText::**highlight**(string $haystack, string $needle, array $options = array())

- `$haystack`에서 `$needle`을 `$options['format']` 문자열(또는 기본 문자열)로 강조
- 옵션
  - `'format'`: 문구를 강조할 HTML 조각
  - `'html'`: true이면 HTML 태그를 무시하고 올바른 텍스트만 강조

```php
// called as CakeText
App::uses('CakeText', 'Utility');
echo CakeText::highlight(
    $lastSentence,
    'using',
    array('format' => '<span class="highlight">\1</span>')
);
```

```
Highlights $needle in $haystack <span class="highlight">using</span>
the $options['format'] string specified  or a default string.
```

### CakeText::stripLinks()

- `$text`에서 모든 HTML 링크를 제거

### CakeText::truncate()

`method` CakeText::**truncate**(string $text, int $length=100, array $options)

- `$text`가 `$length`자보다 길면 `$length`에서 자르고 `'ellipsis'` 접미사를 붙임
- `'exact'`가 false이면 `$length`를 넘은 지점 이후의 첫 공백에서 자름
- `'html'`이 true이면 HTML 태그를 존중해 잘라내지 않음
- `$options` 기본값 (모두 선택 사항)

```php
array(
    'ellipsis' => '...',
    'exact' => true,
    'html' => false
)
```

```php
// called as CakeText
App::uses('CakeText', 'Utility');
echo CakeText::truncate(
    'The killer crept forward and tripped on the rug.',
    22,
    array(
        'ellipsis' => '...',
        'exact' => false
    )
);
// The killer crept...
```

- 2.3에서 변경: `ending`이 `ellipsis`로 대체됨. 2.2.1에서는 `ending` 사용

### CakeText::tail()

`method` CakeText::**tail**(string $text, int $length=100, array $options)

- `$text`가 `$length`자보다 길면 앞부분을 잘라내고 `'ellipsis'` 접두사를 붙임
- `'exact'`가 false이면 잘릴 지점 앞의 첫 공백에서 자름
- `$options` 기본값: `array('ellipsis' => '...', 'exact' => true)`
- 2.3에서 추가 (2.5.2에서 사용 가능)

```php
$sampleText = 'I packed my bag and in it I put a PSP, a PS3, a TV, ' .
    'a C# program that can divide by zero, death metal t-shirts'

// called as CakeText
App::uses('CakeText', 'Utility');
echo CakeText::tail(
    $sampleText,
    70,
    array(
        'ellipsis' => '...',
        'exact' => false
    )
);
// ...a TV, a C# program that can divide by zero, death metal t-shirts
```

### CakeText::excerpt()

`method` CakeText::**excerpt**(string $haystack, string $needle, integer $radius=100, string $ellipsis="...")

- 파라미터
  - `$haystack`: 검색할 문자열
  - `$needle`: 발췌 기준 문자열
  - `$radius`: `$needle` 양쪽으로 포함할 문자 수
  - `$ellipsis`: 결과 앞/뒤에 붙일 텍스트
- `$needle` 주변을 `$radius`만큼 발췌하고 `$ellipsis`를 앞뒤에 붙임. 검색 결과 표시에 유용함

```php
App::uses('CakeText', 'Utility');
echo CakeText::excerpt($lastParagraph, 'method', 50, '...');
// ... by $radius, and prefix/suffix with $ellipsis. This method is
// especially handy for search results. The query...
```

### CakeText::toList()

`method` CakeText::**toList**(array $list, $and='and')

- 콤마로 구분된 목록을 만들고 마지막 두 항목은 `$and`로 연결

```php
App::uses('CakeText', 'Utility');
echo CakeText::toList($colors);
// red, orange, yellow, green, blue, indigo and violet
```

- View에서는 `$this->Text->...`로 같은 메서드 호출. TextHelper 전용 메서드: `autoLinkEmails()`, `autoLinkUrls()`, `autoLink()`, `autoParagraph()`

## CakeTime

> 원문: https://book.cakephp.org/2/en/core-utility-libraries/time.html

### 개요

- View 밖에서 `TimeHelper` 기능이 필요할 때 사용하는 클래스
- 2.1에서 추가: `TimeHelper`에서 분리됨 (2.5.2에서 사용 가능)
- View 안에서는 `$this->Time->method($args);`처럼 TimeHelper로 같은 메서드 호출

```php
class UsersController extends AppController {

    public $components = array('Auth');

    public function afterLogin() {
        App::uses('CakeTime', 'Utility');
        if (CakeTime::isToday($this->Auth->user('date_of_birth']))) {
            // greet user with a happy birthday message
            $this->Session->setFlash(__('Happy birthday you...'));
        }
    }
}
```

### 타임존 활용 (TimeHelper 문서 내용)

> 원문: https://book.cakephp.org/2/en/core-libraries/helpers/time.html

- 흔한 용도: 날짜/시간을 사용자 타임존에 맞게 보정
- 권장 방식
  - 모든 날짜/시간을 GMT+0(UTC)로 저장
  - `app/Config/core.php`의 `date_default_timezone_set('UTC');` 주석 해제 → 앱 타임존을 GMT+0로 설정
  - users 테이블에 타임존 필드를 추가하고 사용자가 설정하게 함
  - 출력 시 사용자 타임존으로 보정

```php
echo $this->Time->format(
  'F jS, Y h:i A',
  $post['Post']['created'],
  null,
  $user['User']['time_zone']
);
// Will display August 22nd, 2011 11:53 PM for a user in GMT+0
// August 22nd, 2011 03:53 PM for a user in GMT-8
// and August 23rd, 2011 09:53 AM GMT+10
```

- 대부분의 메서드가 `$timezone` 파라미터를 가짐
  - 유효한 타임존 식별자 문자열 또는 `DateTimeZone` 인스턴스를 받음

### 포맷 메서드

- 모든 예제는 TimeHelper(`$this->Time->...`)와 CakeTime(`CakeTime::...`) 양쪽으로 호출 가능. 아래는 CakeTime 형태만 정리
- 2.2에서 대부분 메서드의 `$userOffset` 파라미터가 `$timezone`으로 대체되고, `$dateString`이 DateTime 객체도 받게 됨 (2.5.2에서 사용 가능)

#### convert($serverTime, $timezone = NULL)

- 반환: integer
- 서버 타임존 기준 시간을 사용자 타임존의 로컬 시간으로 변환

```php
App::uses('CakeTime', 'Utility');
echo CakeTime::convert(time(), new DateTimeZone('Asia/Jakarta'));
// 1321038036
```

#### convertSpecifiers($format, $time = NULL)

- 반환: string
- `strftime` 포맷 문자열을 Windows 안전 + i18n 대응 포맷으로 변환

#### dayAsSql($dateString, $field_name, $timezone = NULL) / daysAsSql($begin, $end, $fieldName, $timezone = NULL)

- 반환: string
- `daysAsSql`: `"($field_name >= '2008-01-21 00:00:00') AND ($field_name <= '2008-01-25 23:59:59')"` 형식 문자열 반환 → 두 날짜 사이(양끝 포함) 레코드 검색에 유용
- `dayAsSql`: 같은 형식이지만 날짜 하나만 받음

```php
echo CakeTime::dayAsSql('Aug 22, 2011', 'modified');
// (modified >= '2011-08-22 00:00:00') AND
// (modified <= '2011-08-22 23:59:59')

echo CakeTime::daysAsSql('Aug 22, 2011', 'Aug 25, 2011', 'created');
// (created >= '2011-08-22 00:00:00') AND
// (created <= '2011-08-25 23:59:59')
```

#### format($date, $format = NULL, $default = false, $timezone = NULL)

- 반환: string
- PHP `strftime()` 포맷 옵션으로 포맷한 문자열 반환

```php
echo CakeTime::format('2011-08-22 11:53:00', '%B %e, %Y %H:%M %p');
// August 22, 2011 11:53 AM
echo CakeTime::format('+2 days', '%c');
// 2 days from now formatted as Sun, 13 Nov 2011 03:36:10 AM EET
```

- 날짜를 첫 번째 인자로 줄 때는 `strftime` 호환 포맷 사용 → `date()` 호환 포맷으로는 불가능한 locale 인식 포맷 가능

```php
echo CakeTime::format('2011-08-22', '%d-%m-%Y');
```

- 2.2에서 변경: `$format`과 `$date` 인자 순서가 2.1 이하와 반대, `$default`가 `$invalid`를 대체

#### fromString($dateString, $timezone = NULL) / toUnix(...)

- `strtotime`으로 문자열을 날짜 정수(타임스탬프)로 변환
- `toUnix`는 `fromString`의 래퍼

```php
echo CakeTime::fromString('Aug 22, 2011');
// 1313971200
echo CakeTime::fromString('+1 days');
// 1321074066 (+1 day from current date)
```

#### gmt($dateString = NULL)

- 반환: integer. GMT 기준 정수 날짜

```php
echo CakeTime::gmt('Aug 22, 2011');
// 1313971200
```

#### i18nFormat($date, $format = NULL, $invalid = false, $timezone = NULL)

- UNIX 타임스탬프 또는 strtotime 문자열을 받아 포맷된 날짜 문자열 반환
- LC_TIME 파일을 쓰면 현재 언어의 기본 날짜 포맷을 반영

#### nice($dateString = NULL, $timezone = NULL, $format = null) / niceShort($dateString = NULL, $timezone = NULL)

- `nice`: "Tue, Jan 1st 2008, 19:25" 형식 또는 `$format` 형식으로 출력
- `niceShort`: "Jan 1st 2008, 19:25" 형식. 오늘이면 "Today, 19:25", 어제면 "Yesterday, 19:25"

```php
echo CakeTime::nice('2011-08-22 11:53:00');
// Mon, Aug 22nd 2011, 11:53
echo CakeTime::niceShort('2011-08-22 11:53:00');
// Aug 22nd, 11:53
```

#### serverOffset()

- 서버의 GMT 기준 오프셋(초) 반환

#### timeAgoInWords($dateString, $options = array())

- strtotime이나 MySQL datetime 형식으로 파싱 가능한 문자열을 "3 weeks, 3 days ago" 같은 친숙한 표현으로 변환

```php
echo CakeTime::timeAgoInWords('Aug 22, 2011');
// on 22/8/11
echo CakeTime::timeAgoInWords(
    'Aug 22, 2011',
    array('format' => 'F jS, Y')
);
// on August 22nd, 2011
```

- `end` 옵션: 이 시점을 넘으면 단어 표현 대신 날짜 사용. 기본값 `'+1 month'`

```php
echo CakeTime::timeAgoInWords(
    'Aug 22, 2011',
    array('format' => 'F jS, Y', 'end' => '+1 year')
);
// On Nov 10th, 2011 it would display: 2 months, 2 weeks, 6 days ago
```

- `accuracy` 옵션: 출력 정밀도 제한 (2.2에서 추가)

```php
// If $timestamp is 1 month, 1 week, 5 days and 6 hours ago
echo CakeTime::timeAgoInWords($timestamp, array(
    'accuracy' => array('month' => 'month'),
    'end' => '1 year'
));
// Outputs '1 month ago'
```

- 2.4에서 추가(원문에서는 toQuarter 아래에 기재): `relativeString`(기본 `%s ago`), `absoluteString`(기본 `on %s`) 옵션으로 출력 문자열 커스터마이즈

#### toAtom / toRSS

- `toAtom($dateString, $timezone = NULL)`: Atom 형식 "2008-01-12T00:00:00Z" 반환
- `toRSS($dateString, $timezone = NULL)`: RSS 형식 "Sat, 12 Jan 2008 00:00:00 -0500" 반환

#### toQuarter($dateString, $range = false)

- 날짜가 속한 분기 1~4 반환
- `$range`가 true이면 "2008-03-31" 형식의 시작일/종료일 2요소 배열 반환

```php
echo CakeTime::toQuarter('Aug 22, 2011');
// Would print 3
$arr = CakeTime::toQuarter('Aug 22, 2011', true);
/*
Array
(
    [0] => 2011-07-01
    [1] => 2011-09-30
)
*/
```

#### toServer / timezone / listTimezones (2.2에서 추가)

- `toServer($dateString, $timezone = NULL, $format = 'Y-m-d H:i:s')`: 서버 타임존 기준으로 포맷된 날짜 반환
- `timezone($timezone = NULL)`: 문자열 또는 사용자 타임존 객체로부터 `DateTimeZone` 반환. 인자 없으면 `'Config.timezone'` 설정값 사용
- `listTimezones($filter = null, $country = null, $options = array())`: 타임존 식별자 목록 반환
  - 2.8+에서 변경: `$options`에 `group`, `abbr`, `before`, `after` 키 지원. `abbr => true`이면 `<option>` 텍스트에 약어 추가 (2.5.2에서는 사용 불가)

### 시간 판별 메서드 (Testing Time)

```
CakeTime::isToday($dateString, $timezone = NULL)
CakeTime::isThisWeek($dateString, $timezone = NULL)
CakeTime::isThisMonth($dateString, $timezone = NULL)
CakeTime::isThisYear($dateString, $timezone = NULL)
CakeTime::wasYesterday($dateString, $timezone = NULL)
CakeTime::isTomorrow($dateString, $timezone = NULL)
CakeTime::isFuture($dateString, $timezone = NULL)
CakeTime::isPast($dateString, $timezone = NULL)
CakeTime::wasWithinLast($timeInterval, $dateString, $timezone = NULL)
```

- 모두 날짜 문자열을 받아 true/false 반환
- `isFuture`, `isPast`는 2.4에서 추가 (2.5.2에서 사용 가능)
- `wasWithinLast`는 `$timeInterval`을 추가로 받음
  - "3 months" 형식 문자열. seconds, minutes, hours, days, weeks, months, years (단수/복수 모두) 허용
  - 인식하지 못한 간격(오타 등)은 days로 처리

```php
App::uses('CakeTime', 'Utility');
CakeTime::wasWithinLast($timeInterval, $dateString);
```

## CakeNumber

> 원문: https://book.cakephp.org/2/en/core-utility-libraries/number.html

### 개요

- View 밖에서 `NumberHelper` 기능이 필요할 때 사용하는 클래스
- 2.1에서 추가: `NumberHelper`에서 분리됨 (2.5.2에서 사용 가능)
- View 안에서는 `$this->Number->method($args);`로 호출

```php
class UsersController extends AppController {

    public $components = array('Auth');

    public function afterLogin() {
        App::uses('CakeNumber', 'Utility');
        $storageUsed = $this->Auth->user('storage_used');
        if ($storageUsed > 5000000) {
            // notify users of quota
            $this->Session->setFlash(__('You are using %s storage', CakeNumber::toReadableSize($storageUsed)));
        }
    }
}
```

### 메서드

- 모든 메서드는 포맷된 숫자를 반환만 하고 view에 자동으로 echo하지 않음
- View에서는 `$this->Number->...`, 그 외에서는 `CakeNumber::...`로 호출

#### currency(float $number, string $currency = 'USD', array $options = array())

- 숫자를 일반 통화 형식(EUR, GBP, USD)으로 표시
- `$number`: 금액을 나타내는 부동소수점 수
- `$currency`: 미리 정의된 통화 포맷 선택

| $currency | 1234.56 포맷 결과 |
|----|----|
| EUR | €1.234,56 |
| GBP | £1,234.56 |
| USD | $1,234.56 |

- `$options`
  - `before`: 정수부 앞에 붙일 통화 기호. 예: '$'
  - `after`: 소수 금액 뒤에 붙일 기호. 예: 'c'. false면 소수 기호 미사용 (0.35 => $0.35)
  - `zero`: 0일 때 표시할 텍스트(문자열 또는 숫자). 예: 0, 'Free!'
  - `places`: 소수 자릿수. 예: 2
  - `thousands`: 천 단위 구분자. 예: ','
  - `decimals`: 소수 구분 기호. 예: '.'
  - `negative`: 음수 기호. '()'이면 괄호로 감쌈
  - `escape`: htmlentity 이스케이프 여부. 기본값 true
  - `wholeSymbol`: 정수부 문자열. 예: ' dollars'
  - `wholePosition`: wholeSymbol 위치. 'before' 또는 'after'
  - `fractionSymbol`: 소수부 문자열. 예: ' cents'
  - `fractionPosition`: fractionSymbol 위치. 'before' 또는 'after'
  - `fractionExponent`: 해당 통화의 소수 지수. 기본값 2 (2.4에서 추가)
- 알 수 없는 `$currency`를 주면 USD 포맷 숫자 앞에 그 값을 붙임

```php
App::uses('CakeNumber', 'Utility');
echo CakeNumber::currency('1234.56', 'FOO');
// FOO 1,234.56
```

#### defaultCurrency(string $currency)

- 기본 통화 setter/getter. `currency()`에 매번 통화를 넘기지 않아도 되고, 기본값 변경으로 모든 통화 출력을 바꿀 수 있음
- 2.3에서 추가 (2.5.2에서 사용 가능)

#### addFormat(string $formatName, array $options)

- 통화 포맷을 등록해 재사용. `$options` 키는 `currency()`와 동일

```php
App::uses('CakeNumber', 'Utility');
CakeNumber::addFormat('BRL', array('before' => 'R$', 'thousands' => '.', 'decimals' => ','));
echo CakeNumber::currency($value, 'BRL');
```

- 추가한 포맷은 다음 기본값과 병합됨

```php
array(
    'wholeSymbol'      => '',
    'wholePosition'    => 'before',
    'fractionSymbol'   => false,
    'fractionPosition' => 'after',
    'zero'             => 0,
    'places'           => 2,
    'thousands'        => ',',
    'decimals'         => '.',
    'negative'         => '()',
    'escape'           => true,
    'fractionExponent' => 2
)
```

#### precision(mixed $number, int $precision = 3)

- 지정한 소수 자릿수로 반올림해 표시

```php
echo CakeNumber::precision(456.91873645, 2);
// 456.92
```

#### toPercentage(mixed $number, int $precision = 2, array $options = array())

- `precision()`처럼 반올림 후 퍼센트 기호를 붙여 표시
- `multiply` 옵션: true면 값에 100을 곱함 (소수 비율용, 2.4에서 추가)

```php
// Called as CakeNumber. Output: 45.69%
App::uses('CakeNumber', 'Utility');
echo CakeNumber::toPercentage(45.691873645);

// Called with multiply. Output: 45.69%
echo CakeNumber::toPercentage(0.45691, 2, array(
    'multiply' => true
));
```

#### fromReadableSize(string $size, $default) / toReadableSize(string $dataSize)

- `fromReadableSize`: 사람이 읽기 쉬운 바이트 크기 문자열을 바이트 정수로 변환 (2.3에서 추가)
- `toReadableSize`: 바이트 수를 KB, MB, GB, TB로 변환. 크기에 따라 소수 두 자리로 표시

```php
echo CakeNumber::toReadableSize(0); // 0 Bytes
echo CakeNumber::toReadableSize(1024); // 1 KB
echo CakeNumber::toReadableSize(1321205.76); // 1.26 MB
echo CakeNumber::toReadableSize(5368709120); // 5.00 GB
```

#### format(mixed $number, mixed $options=false)

- 숫자 포맷을 세밀하게 제어하는 메서드. 다른 NumberHelper 메서드 대부분이 내부적으로 사용
- `$options` 없이 1236.334 → 1,236 (기본 정밀도는 소수 0자리)
- `$options`
  - 정수: 정밀도(자릿수)
  - 연관 배열: `places`(정밀도), `before`(앞에 붙일 문자열), `escape`(before 이스케이프 여부), `decimals`(소수 구분자), `thousands`(천 단위 구분자)

```php
App::uses('CakeNumber', 'Utility');
echo CakeNumber::format('123456.7890', array(
    'places' => 2,
    'before' => '¥ ',
    'escape' => false,
    'decimals' => '.',
    'thousands' => ','
));
// output '¥ 123,456.79'
```

#### formatDelta(mixed $number, mixed $options=array())

- 값의 차이를 부호 있는 숫자로 표시
- `$options` 키는 `format()`과 같음 (`places`, `before`, `after`, `decimals`, `thousands`)
- 2.3에서 추가 (2.5.2에서 사용 가능)

```php
App::uses('CakeNumber', 'Utility');
echo CakeNumber::formatDelta('123456.7890', array(
    'places' => 2,
    'decimals' => '.',
    'thousands' => ','
));
// output '+123,456.79'
```

- 경고(NumberHelper 문서): 2.4부터 통화 기호가 UTF-8로 바뀜. non-UTF-8 앱이면 마이그레이션 가이드 참고

## CakeEmail

> 원문: https://book.cakephp.org/2/en/core-utility-libraries/email.html

### 개요

`class` **CakeEmail**(mixed $config = null)

- 애플리케이션 어디서든 이메일을 보낼 수 있는 클래스
  - 컨트롤러의 EmailComponent 외에 Shell, Model에서도 발송 가능
- `EmailComponent`를 대체하며 더 유연함
  - 예: 기본 제공 SMTP, Mail 트랜스포트 대신 직접 만든 트랜스포트 사용 가능

### 기본 사용법

- 먼저 `App::uses()`로 클래스 로드

```php
App::uses('CakeEmail', 'Network/Email');
```

- `EmailComponent`와 비슷하지만 속성 대신 메서드를 사용
- 모든 setter는 인스턴스를 반환 → 메서드 체이닝 가능

```php
$Email = new CakeEmail();
$Email->from(array('me@example.com' => 'My Site'))
    ->to('you@example.com')
    ->subject('About')
    ->send('My message');
```

#### 발신자(Sender) 지정

- 다른 사람을 대신해 메일을 보낼 때는 `sender()`로 Sender 헤더에 원래 발신자를 지정하는 것이 좋음

```php
$Email = new CakeEmail();
$Email->sender('app@example.com', 'MyApp emailer');
```

- 참고: 대신 보낼 때는 envelope sender도 설정하는 것이 좋음 → 상대방이 전달 실패 메시지를 받지 않게 함

### 설정(Configuration)

- DB 설정처럼 이메일 설정도 클래스에 모아둘 수 있음
- `app/Config/email.php`에 `EmailConfig` 클래스를 생성. 예시는 `app/Config/email.php.default`
- `CakeEmail`이 `EmailConfig` 인스턴스를 만들어 설정에 접근
- 동적 데이터가 필요하면 생성자에서 처리

```php
class EmailConfig {
    public function __construct() {
        // Do conditional assignments here.
    }
}
```

- `app/Config/email.php`는 필수 아님. 메서드로 개별 설정하거나 설정 배열을 로드해도 됨
- `config()` 메서드 또는 생성자로 `EmailConfig`의 설정 로드

```php
$Email = new CakeEmail();
$Email->config('default');

//or in constructor::
$Email = new CakeEmail('default');

// Implicit 'default' config used as of 2.7
$Email = new CakeEmail();
```

- 인자 없이 생성 시 'default' 설정을 암묵적으로 사용하는 동작은 2.7+에서 추가 (2.5.2에서는 명시적으로 `'default'`를 지정해야 함)
- 설정 이름 대신 설정 배열을 직접 로드 가능

```php
$Email = new CakeEmail(array('from' => 'me@example.org', 'transport' => 'MyCustom'));
```

- 참고: `$Email->config(array('log' => true));`로 이메일 헤더와 본문 로깅 가능 → LOG_DEBUG 레벨 사용. `CakeLog::write()` 참고

#### SSL/TLS SMTP

- Gmail 같은 SSL SMTP 서버는 host에 `'ssl://'` 접두사를 붙이고 port를 맞춤 (예: `'host' => 'ssl://smtp.gmail.com'`, `'port' => 465`, `'transport' => 'Smtp'`)

- `tls://`로 연결 수준 TLS 암호화 사용 가능
- 경고: Gmail에서 쓰려면 Google 계정에서 보안 수준이 낮은 앱 접근을 허용해야 함
- 참고: ssl://, tls://를 쓰려면 PHP 설치에 SSL이 설정되어 있어야 함
- 2.3.0부터 `tls` 옵션으로 STARTTLS SMTP 확장 사용 가능

```php
class EmailConfig {
    public $gmail = array(
        'host' => 'smtp.gmail.com',
        'port' => 465,
        'username' => 'my@gmail.com',
        'password' => 'secret',
        'transport' => 'Smtp',
        'tls' => true
    );
}
```

#### 설정 키 목록

- `'from'`: 발신자 이메일 또는 배열. `CakeEmail::from()` 참고
- `'sender'`: 실제 발신자 이메일 또는 배열. `CakeEmail::sender()`
- `'to'`: 수신자. `CakeEmail::to()`
- `'cc'`: 참조. `CakeEmail::cc()`
- `'bcc'`: 숨은 참조. `CakeEmail::bcc()`
- `'replyTo'`: 회신 주소. `CakeEmail::replyTo()`
- `'readReceipt'`: 읽음 확인을 받을 주소. `CakeEmail::readReceipt()`
- `'returnPath'`: 오류 시 반송될 주소. `CakeEmail::returnPath()`
- `'messageId'`: 메시지 ID. `CakeEmail::messageId()`
- `'subject'`: 제목. `CakeEmail::subject()`
- `'message'`: 본문. 렌더링된 콘텐츠를 쓰는 경우 설정하지 않음
- `'headers'`: 포함할 헤더. `CakeEmail::setHeaders()`
- `'viewRender'`: 렌더링 콘텐츠 사용 시 view 클래스명. `CakeEmail::viewRender()`
- `'template'`: 렌더링 콘텐츠 사용 시 템플릿명. `CakeEmail::template()`
- `'theme'`: 템플릿 렌더링 시 사용할 테마. `CakeEmail::theme()`
- `'layout'`: 렌더링할 레이아웃. 레이아웃 없이 렌더링하려면 null. `CakeEmail::template()`
- `'viewVars'`: view에서 사용할 변수 배열. `CakeEmail::viewVars()`
- `'attachments'`: 첨부 파일 목록. `CakeEmail::attachments()`
- `'emailFormat'`: 이메일 포맷(html, text, both). `CakeEmail::emailFormat()`
- `'transport'`: 트랜스포트 이름. `CakeEmail::transport()`
- `'helpers'`: 이메일 템플릿에서 사용할 헬퍼 배열
- `'from'`을 제외한 모든 설정은 선택 사항
- 배열에 더 많은 설정을 넣으면 `CakeEmail::config()`에서 사용되고 트랜스포트 클래스의 `config()`로 전달됨
  - 예: SMTP 트랜스포트는 host, port 등을 전달해야 함
- 참고: from, to, cc 등 이메일/배열 값은 대응 메서드의 첫 번째 인자로 전달됨
  - `CakeEmail::from('my@example.com', 'My Site')` ↔ 설정에서는 `'from' => array('my@example.com' => 'My Site')`

#### 헤더 설정

- 원하는 헤더를 자유롭게 설정 가능
- CakeEmail로 마이그레이션할 때 커스텀 헤더에 `X-` 접두사를 붙이는 것을 잊지 말 것
- `CakeEmail::setHeaders()`, `CakeEmail::addHeaders()` 참고

### 템플릿 이메일 발송

- CakePHP의 view 레이어를 사용해 이메일 발송 가능
- 이메일 템플릿은 애플리케이션 `View` 디렉터리의 `Emails` 폴더에 위치
- 일반 view처럼 레이아웃과 엘리먼트 사용 가능

```php
$Email = new CakeEmail();
$Email->template('welcome', 'fancy')
    ->emailFormat('html')
    ->to('bob@example.com')
    ->from('app@domain.com')
    ->send();
```

- 위 코드는 view로 `app/View/Emails/html/welcome.ctp`, 레이아웃으로 `app/View/Layouts/Emails/html/fancy.ctp` 사용
- `->emailFormat('both')`로 바꾸면 멀티파트(text + html) 템플릿 이메일 발송. 사용되는 파일
  - `app/View/Emails/text/welcome.ctp`
  - `app/View/Layouts/Emails/text/fancy.ctp`
  - `app/View/Emails/html/welcome.ctp`
  - `app/View/Layouts/Emails/html/fancy.ctp`
- 포맷 옵션: `text`, `html`, `both`
- `CakeEmail::viewVars()`로 view 변수 설정

```php
$Email = new CakeEmail('templated');
$Email->viewVars(array('value' => 12345));
```

```html
<p>Here is your value: <b><?php echo $value; ?></b></p>
```

- 이메일에서도 헬퍼 사용 가능. 기본으로는 `HtmlHelper`만 로드됨
- `helpers()`로 추가 헬퍼 로드

```php
$Email->helpers(array('Html', 'Custom', 'Text'));
```

- 헬퍼를 설정할 때 'Html'을 포함해야 함 → 빠뜨리면 이메일 템플릿에서 제거됨
- 플러그인 템플릿은 plugin 문법으로 사용

```php
$Email = new CakeEmail();
$Email->template('Blog.new_comment', 'Blog.auto_message');
```

- 플러그인의 기본 템플릿을 덮어쓰려면 `CakeEmail::theme()`로 테마 지정

```php
$Email = new CakeEmail();
$Email->template('Blog.new_comment', 'Blog.auto_message');
$Email->theme('TestTheme');
```

- Blog 플러그인 수정 없이 테마에서 `new_comment` 템플릿을 오버라이드 가능
- 템플릿 파일 위치: `APP/View/Themed/TestTheme/Blog/Emails/text/new_comment.ctp`

### 첨부 파일

`method` CakeEmail::**attachments**($attachments = null)

- 파일 종류와 수신자 메일 클라이언트에 표시될 파일명에 따라 여러 형식 지원
  - 1\. 문자열: `$Email->attachments('/full/file/path/file.png')` → file.png라는 이름으로 첨부
  - 2\. 배열: `$Email->attachments(array('/full/file/path/file.png'))` → 문자열과 동일
  - 3\. 키가 있는 배열: `$Email->attachments(array('photo.png' => '/full/some_hash.png'))` → some_hash.png를 photo.png라는 이름으로 첨부. 수신자는 photo.png로 봄
  - 4\. 중첩 배열

```php
$Email->attachments(array(
    'photo.png' => array(
        'file' => '/full/some_hash.png',
        'mimetype' => 'image/png',
        'contentId' => 'my-unique-id'
    )
));
```

- 중첩 배열 형식 상세
  - 다른 mimetype과 커스텀 Content ID로 첨부. content ID를 지정하면 첨부가 inline으로 바뀜
  - mimetype, contentId는 선택 사항
  - 4.1 `contentId` 사용 시 HTML 본문에서 `<img src="cid:my-content-id">`처럼 파일 사용 가능
  - 4.2 `contentDisposition` 옵션으로 첨부의 `Content-Disposition` 헤더를 비활성화 가능 → Outlook 사용자에게 ical 초대를 보낼 때 유용함 (2.3에서 추가)
  - 4.3 `file` 대신 `data` 옵션으로 파일 내용을 문자열로 제공 가능 → 파일 경로 없이 첨부 가능 (2.4에서 추가)

### 트랜스포트 사용

- 트랜스포트: 특정 프로토콜이나 방식으로 이메일을 보내는 클래스
- 지원 트랜스포트: Mail(기본값), Debug, SMTP
- `CakeEmail::transport()` 메서드 또는 설정의 transport 키로 지정

#### 커스텀 트랜스포트 만들기

- SwiftMailer 같은 다른 이메일 시스템과 연동하는 트랜스포트 작성 가능
- `app/Lib/Network/Email/ExampleTransport.php` 생성 (Example은 트랜스포트 이름)

```php
App::uses('AbstractTransport', 'Network/Email');

class ExampleTransport extends AbstractTransport {

    public function send(CakeEmail $Email) {
        // magic inside!
    }

}
```

- `send(CakeEmail $Email)` 메서드에 커스텀 로직을 구현해야 함
- 선택적으로 `config($config)` 메서드 구현 가능
  - `send()` 전에 호출되어 사용자 설정을 받음
  - 기본적으로 protected 속성 `$_config`에 설정을 저장함
- send 전에 트랜스포트의 추가 메서드를 호출해야 하면 `CakeEmail::transportClass()`로 인스턴스를 얻음

```php
$yourInstance = $Email->transport('your')->transportClass();
$yourInstance->myCustomMethod();
$Email->send();
```

### 주소 검증 규칙 완화

`method` CakeEmail::**emailPattern**($pattern = null)

- 표준을 따르지 않는 주소로 보낼 때 검증 문제가 생기면 이메일 주소 검증 패턴을 완화할 수 있음
- 일부 일본 ISP를 다룰 때 필요한 경우가 있음
- 2.4에서 추가 (2.5.2에서 사용 가능)

```php
$email = new CakeEmail('default');

// Relax the email pattern, so you can send
// to non-conformant addresses.
$email->emailPattern($newPattern);
```

### 빠르게 메시지 보내기

- 사전 설정 없이 빠르게 이메일을 보낼 때 정적 메서드 `CakeEmail::deliver()` 사용
- `EmailConfig`에 설정을 두거나 필요한 옵션을 모두 담은 배열 사용

```php
CakeEmail::deliver('you@example.com', 'Subject', 'Message', array('from' => 'me@example.com'));
```

- 위 코드는 me@example.com에서 you@example.com으로 제목 Subject, 내용 Message인 메일을 발송
- 반환값: 모든 설정이 적용된 `CakeEmail` 인스턴스
- 즉시 보내지 않고 추가 설정 후 보내려면 5번째 인자로 false 전달
- 3번째 인자: 메시지 내용, 또는 렌더링 콘텐츠 사용 시 변수 배열
- 4번째 인자: 설정 배열, 또는 `EmailConfig`의 설정 이름 문자열
- to, subject, message를 null로 주고 4번째 인자에서 모두 설정하는 것도 가능

### CLI에서 이메일 발송

- 2.2에서 `domain()` 메서드 추가 (2.5.2에서 사용 가능)
- Shell, Task 등 CLI 스크립트에서는 CakeEmail이 사용할 도메인명을 직접 설정해야 함
  - 도메인명은 message id의 호스트명으로 사용됨 (CLI 환경에는 호스트명이 없음)

```php
$Email->domain('www.example.org');
// Results in message ids like ``<UUID@www.example.org>`` (valid)
// instead of `<UUID@>`` (invalid)
```

- 유효한 message id는 스팸 폴더로 분류되는 것을 막는 데 도움이 됨
- 이메일 본문에 링크를 생성한다면 `App.fullBaseUrl` configure 값도 설정해야 함

## HttpSocket

> 원문: https://book.cakephp.org/2/en/core-utility-libraries/httpsocket.html

### 개요

`class` **HttpSocket**(mixed $config = array())

- HTTP 요청을 쉽게 보낼 수 있는 클래스
- 외부 웹서비스나 원격 API와 통신할 때 유용함

### 요청 보내기

- 다양한 HTTP 메서드로 대부분의 HTTP 요청 생성 가능
- `get($uri, $query, $request)`: 단순 GET 요청. `$query`는 쿼리 문자열 또는 key/value 배열

```php
App::uses('HttpSocket', 'Network/Http');

$HttpSocket = new HttpSocket();

// string query
$results = $HttpSocket->get('https://www.google.com/search', 'q=cakephp');

// array query
$results = $HttpSocket->get('https://www.google.com/search', array('q' => 'cakephp'));
```

- `post($uri, $data, $request)`: 단순 POST 요청. `$data`는 문자열 또는 key/value 배열

```php
// string data
$results = $HttpSocket->post(
    'http://example.com/add',
    'name=test&type=user'
);

// array data
$data = array('name' => 'test', 'type' => 'user');
$results = $HttpSocket->post('http://example.com/add', $data);
```

- `put($uri, $data, $request)`: PUT 요청. 파라미터는 `post()`와 같음
- `delete($uri, $query, $request)`: DELETE 요청. 파라미터는 `get()`과 같음. `$query`는 문자열 또는 배열
- `patch($uri, $data, $request)`: PATCH 요청. 파라미터는 `post()`와 같음. 2.4에서 추가 (2.5.2에서 사용 가능)
- `request($request)`: 모든 래퍼(get, post, put, delete)가 호출하는 기본 메서드. `$request`는 옵션 키 배열이며 형식과 기본값은 다음과 같음

```php
public $request = array(
    'method' => 'GET',
    'uri' => array(
        'scheme' => 'http',
        'host' => null,
        'port' => 80,
        'user' => null,
        'pass' => null,
        'path' => null,
        'query' => null,
        'fragment' => null
    ),
    'auth' => array(
        'method' => 'Basic',
        'user' => null,
        'pass' => null
    ),
    'version' => '1.1',
    'body' => '',
    'line' => null,
    'header' => array(
        'Connection' => 'close',
        'User-Agent' => 'CakePHP'
    ),
    'raw' => null,
    'redirect' => false,
    'cookies' => array()
);
```

### 응답 처리

- 응답은 `HttpResponse` 인스턴스
- `ArrayAccess`와 `__toString()`을 구현함
  - `$http->response`를 배열처럼, 요청 메서드의 반환값을 문자열처럼 계속 사용 가능

```php
App::uses('HttpSocket', 'Network/Http');

$http = new HttpSocket();
$response = $http->get('https://cakephp.org');

// Check the body for the presence of a title tag.
$titlePos = strpos($response->body, '<title>');

// Get the status code for the response.
$code = $response->code;
```

- `HttpResponse` 속성
  - `body`: HTTP 응답 본문(보통 HTML)
  - `headers`: 헤더 배열
  - `cookies`: 새 쿠키 배열 (다른 요청의 쿠키는 저장되지 않음)
  - `httpVersion`: HTTP 버전 문자열 (응답 첫 줄 기준)
  - `code`: HTTP 상태 코드 정수
  - `reasonPhrase`: HTTP 상태 응답 문자열
  - `raw`: 서버가 보낸 가공되지 않은 응답
- `HttpResponse` 메서드
  - `body()`: 본문 반환
  - `isOk()`: 코드가 200인지 반환
  - `isRedirect()`: 코드가 301, 302, 303, 307이고 *Location* 헤더가 있는지 반환
  - `getHeader()`: 헤더 조회 (아래 참고)

#### 응답에서 헤더 가져오기

- HttpSocket은 헤더의 대소문자를 바꾸지 않음
  - RFC 2616상 헤더는 대소문자를 구분하지 않으며, HttpSocket은 원격 호스트가 보낸 값을 그대로 보존함

```
HTTP/1.1 200 OK
Date: Mon, 16 Apr 2007 04:14:16 GMT
server: CakeHttp Server
content-tyPe: text/html
```

- `$response->headers`(또는 `$response['header']`)에는 전송된 키가 정확히 그대로 들어 있음
- 헤더 필드에 안전하게 접근하려면 `getHeader()` 사용 → 대소문자 무관하게 조회 가능

```php
// $response is an instance of HttpResponse
// get the Content-Type header.
$response->getHeader('Content-Type');

// get the date
$response->getHeader('date');
```

#### 리다이렉트 응답 자동 처리

- 응답이 유효한 리다이렉트 상태 코드이면(`HttpResponse::isRedirect` 참고) *Location* 헤더에 따라 추가 요청을 자동 수행 가능

```php
<?php
App::uses('HttpSocket', 'Network/Http');

$HttpSocket = new HttpSocket();
$response = $HttpSocket->get('http://example.com/redirecting_url', array(), array('redirect' => true));
```

- *redirect* 옵션 값
  - **true**: 모든 리다이렉트 응답에 대해 새 요청 수행
  - **integer**: 허용할 최대 리다이렉트 횟수. 도달하면 **false**로 간주
  - **false**(기본값): 추가 요청 없음
- 반환되는 `$response`는 설정에 따른 최종 응답

#### SSL 인증서 처리

- SSL 서비스 요청 시 peer 검증으로 인증서를 검증함
- 인증서가 peer 검증에 실패하거나 호스트명이 맞지 않으면 연결 실패 + 예외 발생
- 기본적으로 Mozilla CA 파일로 SSL 인증서 검증
- 옵션
  - `ssl_verify_peer`: false로 하면 SSL 검증 비활성화. **권장하지 않음**
  - `ssl_verify_host`: false로 하면 인증서 검증 시 호스트명 불일치 오류 무시
  - `ssl_allow_self_signed`: true로 하면 자체 서명 인증서 허용. `ssl_verify_peer`가 켜져 있어야 함
  - `ssl_cafile`: 인증서 검증에 사용할 CA 파일의 절대 경로
- 생성자 인자로 전달

```php
$socket = new HttpSocket(array(
    'ssl_allow_self_signed' => true
));
```

- 위 예는 생성된 소켓의 모든 요청에서 자체 서명 인증서 허용
- SSL 인증서 검증은 2.3에서 추가 (2.5.2에서 사용 가능)

#### 커스텀 응답 클래스

- `app/Lib/Network/Http/YourResponse.php`에 작성

```php
App::uses('HttpResponse', 'Network/Http');

class YourResponse extends HttpResponse {

    public function parseResponse($message) {
        parent::parseResponse($message);
        // Make what you want
    }
}
```

- 요청 전에 `responseClass` 속성 변경

```php
App::uses('HttpSocket', 'Network/Http');

$http = new HttpSocket();
$http->responseClass = 'YourResponse';
```

- 2.3.0부터는 `HttpSocketResponse`를 상속해야 함 → HTTP PECL 확장과의 흔한 충돌 문제를 피함

#### 결과 다운로드

- `setContentResource()`로 리소스를 지정하면 응답 내용이 `fwrite()`로 그 리소스에 기록됨

```php
App::uses('HttpSocket', 'Network/Http');

$http = new HttpSocket();
$f = fopen(TMP . 'bakery.xml', 'w');
$http->setContentResource($f);
$http->get('https://bakery.cakephp.org/comments.rss');
fclose($f);
```

- 참고: 헤더는 파일에 포함되지 않고 본문만 기록됨
- 리소스 저장을 끄려면 `$http->setContentResource(false)`

### 인증 사용

- HTTP Basic, Digest 인증을 기본 지원
- OAuth 같은 프로토콜용 커스텀 인증 객체 작성 가능
- 인증을 쓰려면 `HttpSocket` 인스턴스에 설정

```php
App::uses('HttpSocket', 'Network/Http');

$http = new HttpSocket();
$http->configAuth('Basic', 'user', 'password');
```

#### 커스텀 인증 객체

- `app/Lib/Network/Http/YourMethodAuthentication.php`에 작성

```php
class YourMethodAuthentication {

/**
 * Authentication
 *
 * @param HttpSocket $http
 * @param array $authInfo
 * @return void
 */
    public static function authentication(HttpSocket $http, &$authInfo) {
        // Do something, for example set $http->request['header']['Authentication'] value
    }

}
```

- `configAuth()`로 사용 설정

```php
$http->configAuth('YourMethod', array('config1' => 'value1', 'config2' => 'value2'));
$http->get('http://secure.your-site.com');
```

- `authentication()` 메서드가 호출되어 요청 헤더를 추가함

#### 프록시 사용

- 인증 설정의 일부로 프록시 인증 설정 가능
- 같은 인증 클래스에 프록시 인증 메서드를 함께 작성

```php
class YourMethodAuthentication {

    // authentication() 은 위와 동일

/**
 * Proxy Authentication
 *
 * @param HttpSocket $http
 * @param array $proxyInfo
 * @return void
 */
    public static function proxyAuthentication(HttpSocket $http, &$proxyInfo) {
        // Do something, for example set $http->request['header']['Proxy-Authentication'] value
    }

}
```

- 참고: 프록시를 쓰려면 `HttpSocket::configAuth()`와 비슷하게 `HttpSocket::configProxy()`를 호출해야 함

## Security

> 원문: https://book.cakephp.org/2/en/core-utility-libraries/security.html

### 개요

- 해싱, 암호화 등 기본 보안 기능을 제공하는 라이브러리
- 참고: 기본적으로 암호화 기능은 deprecated된 `mcrypt` 확장에 의존함
  - `Security.useOpenSsl` 설정으로 변경 가능 (2.10.8+, 2.5.2에서는 사용 불가)
  - 기본 동작을 쓰면서 PHP 7.1 이상이면 PECL로 `mcrypt`를 설치해야 함

### Security::cipher()

`static` Security::**cipher**($text, $key)

- 주어진 키로 텍스트를 암호화/복호화

```php
// Encrypt your text with my_key
$secret = Security::cipher('hello world', 'my_key');

// Later decrypt your text
$nosecret = Security::cipher($secret, 'my_key');
```

- 경고: `cipher()`는 **약한** XOR 암호를 사용하므로 사용하면 **안 됨**. 하위 호환용으로만 남아 있음

### Security::rijndael()

`static` Security::**rijndael**($text, $key, $mode)

- 파라미터
  - `$text`: 암호화할 텍스트
  - `$key`: 암호화 키. 32바이트보다 길어야 함
  - `$mode`: 'encrypt' 또는 'decrypt'
- rijndael-256 암호로 암호화/복호화. mcrypt 확장 필요

```php
// Encrypt some data.
$encrypted = Security::rijndael('a secret', Configure::read('Security.key'), 'encrypt');

// Later decrypt it.
$decrypted = Security::rijndael($encrypted, Configure::read('Security.key'), 'decrypt');
```

- 쿠키 내용처럼 나중에 복호화해야 하는 데이터를 저장할 때 사용
- 비밀번호 저장에는 **절대** 사용 금지 → `Security::hash()`의 단방향 해시 사용
- 2.2에서 추가

### Security::encrypt() / decrypt()

`static` Security::**encrypt**($text, $key, $hmacSalt = null)

- 파라미터
  - `$plain`: 암호화할 값
  - `$key`: 256비트/32바이트 암호 키
  - `$hmacSalt`: HMAC 처리에 쓸 salt. null이면 Security.salt 사용
- AES-256으로 `$text` 암호화
- `$key`는 좋은 비밀번호처럼 데이터 변동성이 큰 값이어야 함
- 반환값: HMAC 체크섬이 포함된 암호화 값
- 비밀번호 저장에는 **절대** 사용 금지 → `Security::hash()` 사용

```php
// Assuming key is stored somewhere it can be re-used for
// decryption later.
$key = 'wt1U5MACWJFTXGenFoZoiLwQGrLgdbHA';
$result = Security::encrypt($value, $key);
```

- 2.5에서 추가 (2.5.2에서 사용 가능)
- 2.10.8+: `Security.useOpenSsl` 설정 시 mcrypt 대신 OpenSSL 사용

`static` Security::**decrypt**($cipher, $key, $hmacSalt = null)

- 파라미터
  - `$cipher`: 복호화할 암호문
  - `$key`: 256비트/32바이트 암호 키
  - `$hmacSalt`: HMAC salt. null이면 Security.salt 사용
- `$key`와 `$hmacSalt`는 암호화할 때 쓴 값과 같아야 함. 다르면 복호화 실패

```php
// Assuming key is stored somewhere it can be re-used for
// decryption later.
$key = 'wt1U5MACWJFTXGenFoZoiLwQGrLgdbHA';

$cipher = $user['User']['secrets'];
$result = Security::decrypt($cipher, $key);
```

- 키나 HMAC salt 변경으로 복호화할 수 없으면 `false` 반환
- 2.5에서 추가 (2.5.2에서 사용 가능)
- 2.10.8+: `Security.useOpenSsl` 설정 시 OpenSSL 사용

### Security::hash()

`static` Security::**hash**($string, $type = NULL, $salt = false)

- 지정한 방식으로 문자열 해시 생성. 지정 방식을 쓸 수 없으면 다음 사용 가능한 방식으로 대체
- `$salt`가 true이면 애플리케이션 salt 값 사용

```php
// Using the application's salt value
$sha1 = Security::hash('CakePHP Framework', 'sha1', true);

// Using a custom salt value
$md5 = Security::hash('CakePHP Framework', 'md5', 'my-salt');

// Using the default hash algorithm
$hash = Security::hash('CakePHP Framework');
```

- bcrypt 같은 보안 해시 알고리즘도 지원. 사용법이 약간 다름
- 최초 해시 생성은 다른 알고리즘과 동일

```php
// Create a hash using bcrypt
Security::setHash('blowfish');
$hash = Security::hash('CakePHP Framework');
```

- 평문과 해시값 비교는 다음처럼 함

```php
// $storedPassword, is a previously generated bcrypt hash.
$newHash = Security::hash($newPassword, 'blowfish', $storedPassword);
```

- bcrypt 비교 시 원래 해시를 `$salt` 파라미터로 전달
  - bcrypt가 같은 cost와 salt를 재사용 → 같은 입력이면 같은 해시가 생성됨
- bcrypt 지원은 2.3에서 추가 (2.5.2에서 사용 가능)

### Security::setHash()

`static` Security::**setHash**($hash)

- Security 객체의 기본 해시 방식 설정
- `Security::hash()`를 사용하는 모든 객체에 영향

## Xml

> 원문: https://book.cakephp.org/2/en/core-utility-libraries/xml.html

### 개요

- 2.0에서 전면 리팩터링됨. PHP 5의 SimpleXML, DOMDocument를 사용하므로 XML 파서를 재구현하지 않음
- 배열 ↔ SimpleXMLElement/DOMDocument 변환 담당
- 1.3의 `new Xml(...)` 생성자 방식 → 2.0에서는 `Xml::build()` 사용

### Xml::build()

- 문자열, 로컬 파일, 원격 URL(HttpSocket으로 가져옴), 배열로부터 객체 생성
- 반환 타입은 `return` 옵션으로 선택. 기본값 SimpleXMLElement

```php
// First Load the Utility Class
App::uses('Xml', 'Utility');

// New method using SimpleXML
$xml = Xml::build('https://bakery.cakephp.org/articles.rss');
// $xml now is a instance of SimpleXMLElement

// New method using DOMDocument
$xml = Xml::build('https://bakery.cakephp.org/articles.rss', array('return' => 'domdocument'));
// $xml now is a instance of DOMDocument

$xml = Xml::build('<example>text</example>');
$xml = Xml::build('/home/awesome/unicorns.xml');

$data = array(
    'post' => array(
        'id' => 1,
        'title' => 'Best post',
        'body' => ' ... '
    )
);
$xml = Xml::build($data);
```

- 입력이 유효하지 않으면 `XmlException` 발생

```php
$xmlString = 'What is XML?'
try {
    $xmlObject = Xml::build($xmlString); // Here will throw a Exception
} catch (XmlException $e) {
    throw new InternalErrorException();
}
```

- 참고: DOMDocument와 SimpleXML은 API가 다름 → 요청한 객체에 맞는 메서드를 사용해야 함

### XML ↔ 배열 변환

```php
// XML 문자열 → 배열
$xmlString = '<?xml version="1.0"?><root><child>value</child></root>';
$xmlArray = Xml::toArray(Xml::build($xmlString));

// 배열 → XML 문자열
$xmlArray = array('root' => array('child' => 'value'));
$xmlObject = Xml::fromArray($xmlArray, array('format' => 'tags')); // You can use Xml::build() too
$xmlString = $xmlObject->asXML();
```

- 배열 최상위에는 요소가 하나만 있어야 하며 숫자 키일 수 없음 → 최상위 숫자 키, 최상위 다중 키 모두 예외 발생
- 경고: 기본 format 옵션이 `attributes`에서 `tags`로 바뀜
  - 속성으로 만들 키에는 `@` 접두사, 텍스트 값은 `@` 키 사용

```php
$xmlArray = array(
    'project' => array(
        '@id' => 1,
        'name' => 'Name of project, as tag',
        '@' => 'Value of project'
    )
);
$xmlObject = Xml::fromArray($xmlArray);
$xmlString = $xmlObject->asXML();
// <?xml version="1.0"?>
// <project id="1">Value of project<name>Name of project, as tag</name></project>
```

- 배열 구조도 바뀜: 자식은 같은 트리가 아닌 하위 트리에 두어야 하며, 문자열은 `Inflector`로 변환되지 않음
  - 1.3: `'Projects' => array(array('Project' => ..., 'Industry' => ...))`
  - 2.0: `'projects' => array('project' => array(array('id' => 1, ..., 'industry' => array(...))))`
- 네임스페이스: 기본 네임스페이스는 `'xmlns:'` 키, 커스텀 네임스페이스는 `'xmlns:pref'`처럼 접두사 사용

### 자식 노드 생성

- 2.0의 Xml 클래스는 내용 조작을 제공하지 않음 → SimpleXMLElement나 DOMDocument로 처리

```php
// CakePHP 2.0 - Using SimpleXML
$myXmlOriginal = '<?xml version="1.0"?><root><child>value</child></root>';
$xml = Xml::build($myXmlOriginal);
$xml->root->addChild('young', 'new value');

// CakePHP 2.0 - Using DOMDocument
$myXmlOriginal = '<?xml version="1.0"?><root><child>value</child></root>';
$xml = Xml::build($myXmlOriginal, array('return' => 'domdocument'));
$child = $xml->createElement('young', 'new value');
$xml->firstChild->appendChild($child);
```

- 조작 후에도 `Xml::toArray()` 사용 가능

## Folder & File

> 원문: https://book.cakephp.org/2/en/core-utility-libraries/file-folder.html

### 기본 사용법

- 파일 읽기/쓰기/추가, 폴더 내 파일 목록 조회 등 디렉터리 관련 작업용 편의 클래스

```php
<?php
App::uses('Folder', 'Utility');
App::uses('File', 'Utility');
```

```php
<?php
$dir = new Folder('/path/to/folder');
```

- 정규식으로 폴더 내 *.ctp* 파일 검색

```php
<?php
$files = $dir->find('.*\.ctp');
```

```php
<?php
foreach ($files as $file) {
    $file = new File($dir->pwd() . DS . $file);
    $contents = $file->read();
    // $file->write('I am overwriting the contents of this file');
    // $file->append('I am adding to the bottom of this file.');
    // $file->delete(); // I am deleting this file
    $file->close(); // Be sure to close the file when you're done
}
```

### Folder API

`class` **Folder**(string $path = false, boolean $create = false, string|boolean $mode = false)

```php
<?php
// Create a new folder with 0755 permissions
$dir = new Folder('/path/to/folder', true, 0755);
```

- 속성
  - `path`: 현재 폴더 경로. `pwd()`도 같은 정보 반환
  - `sort`: 목록 결과를 이름순 정렬할지 여부
  - `mode`: 폴더 생성 시 mode. 기본값 `0755`. Windows에서는 무효
- `Folder::addPathElement($path, $element)` (정적): `$path`에 `$element`를 올바른 슬래시와 함께 붙여 반환. 2.5부터 `$element`에 배열 허용

```php
$path = Folder::addPathElement('/a/path/for', array('testing', 'another'));
// $path equals /a/path/for/testing/another
```

- `cd($path)`: `$path`로 디렉터리 변경. 실패 시 false

```php
<?php
$folder = new Folder('/foo');
echo $folder->path; // Prints /foo
$folder->cd('/bar');
echo $folder->path; // Prints /bar
$false = $folder->cd('/non-existent-folder');
```

- `chmod($path, $mode = false, $recursive = true, $exceptions = array())`: 디렉터리 구조의 mode를 재귀적으로 변경(파일 포함)

```php
<?php
$dir = new Folder();
$dir->chmod('/path/to/folder', 0755, true, array('skip_me.php'));
```

- `copy($options = array())`: 디렉터리 복사(기본 재귀). `$options`는 복사 대상 경로 또는 옵션 배열

```php
<?php
$folder1 = new Folder('/path/to/folder1');
$folder1->copy('/path/to/folder2');
// Will put folder1 and all its contents into folder2

$folder = new Folder('/path/to/folder');
$folder->copy(array(
    'to' => '/path/to/new/folder',
    'from' => '/path/to/copy/from', // will cause a cd() to occur
    'mode' => 0755,
    'skip' => array('skip-me.php', '.git'),
    'scheme' => Folder::SKIP, // Skip directories/files that already exist.
    'recursive' => true //set false to disable recursive copy
));
```

- `scheme` 3종 (2.3에서 추가)
  - `Folder::SKIP`: 대상 디렉터리에 이미 있는 파일/디렉터리는 복사/이동 생략
  - `Folder::MERGE`: 소스와 대상 디렉터리 병합. 소스 파일이 대상 파일을 대체, 디렉터리 내용은 병합
  - `Folder::OVERWRITE`: 대상의 기존 파일/디렉터리를 소스로 덮어씀. 같은 하위 디렉터리가 있으면 대상 내용을 지우고 소스로 대체
- `move($options)`: 디렉터리 이동(기본 재귀). `$options`는 `copy()`와 같음
- `create($pathname, $mode = false)`: 디렉터리 구조를 재귀적으로 생성. `/foo/bar/baz/shoe/horn` 같은 깊은 경로도 가능

```php
<?php
$folder = new Folder();
if ($folder->create('foo' . DS . 'bar' . DS . 'baz' . DS . 'shoe' . DS . 'horn')) {
    // Successfully created the nested folders
}
```

- `delete($path = null)`: 시스템이 허용하면 디렉터리를 재귀적으로 삭제

```php
<?php
$folder = new Folder('foo');
if ($folder->delete()) {
    // Successfully deleted foo and its nested folders
}
```

- `dirsize()`: 폴더와 내용의 크기(바이트)
- `errors()`: 마지막 메서드의 오류 배열
- `messages()`: 마지막 메서드의 메시지 배열
- `find($regexpPattern = '.*', $sort = false)`: 현재 디렉터리에서 매치되는 모든 파일 배열 반환

```php
<?php
// Find all .png in your app/webroot/img/ folder and sort the results
$dir = new Folder(WWW_ROOT . 'img');
$files = $dir->find('.*\.png', true);
// array('cake.icon.png', 'test-error-icon.png', ...)
```

- `findRecursive($pattern = '.*', $sort = false)`: 현재 디렉터리와 하위에서 매치되는 모든 파일 배열(전체 경로) 반환

```php
<?php
// Recursively find files beginning with test or index
$dir = new Folder(WWW_ROOT);
$files = $dir->findRecursive('(test|index).*');
```

- 참고: find, findRecursive는 파일만 찾음. 폴더와 파일을 모두 얻으려면 `read()`나 `tree()` 사용
- `inCakePath($path = '')`: 파일이 주어진 CakePath 안에 있으면 true
- `inPath($path = '', $reverse = false)`: 파일이 주어진 경로 안에 있으면 true

```php
<?php
$Folder = new Folder(WWW_ROOT);
$result = $Folder->inPath(APP);
// $result = true, /var/www/example/app/ is in /var/www/example/app/webroot/

$result = $Folder->inPath(WWW_ROOT . 'img' . DS, true);
// $result = true, /var/www/example/app/webroot/ is in /var/www/example/app/webroot/img/
```

- `pwd()`: 현재 경로 반환
- `read($sort = true, $exceptions = false, $fullPath = false)`: 현재 디렉터리 내용 반환. [디렉터리 배열, 파일 배열] 두 하위 배열로 구성
  - `$sort`: true면 정렬
  - `$exceptions`: 무시할 파일/폴더 이름 배열. true 또는 '.'이면 숨김(dot) 파일 무시
  - `$fullPath`: true면 절대 경로로 반환

```php
<?php
$dir = new Folder(WWW_ROOT);
$files = $dir->read(true, array('files', 'index.php'));
// array(
//     array('css', 'img', 'js'),                   // folders
//     array('.htaccess', 'favicon.ico', 'test.php') // files
// )
```

- `realpath($path)`: ".." 등을 반영한 실제 경로
- `tree($path = null, $exceptions = true, $type = null)`: 중첩 디렉터리와 각 디렉터리의 파일 배열 반환
- 정적 메서드
  - `correctSlashFor($path)`, `normalizePath($path)`: 경로에 맞는 슬래시 반환(Windows는 `\`, 그 외는 `/`)
  - `isAbsolute($path)`: 절대 경로이면 true
  - `isSlashTerm($path)`: 슬래시로 끝나면 true (예: `'/my/test/path/'` → true)
  - `isWindowsPath($path)`: Windows 경로이면 true
  - `slashTerm($path)`: 끝에 슬래시를 붙여 반환(OS에 맞게 보정)

### File API

`class` **File**(string $path, boolean $create = false, integer $mode = 755)

```php
<?php
// Create a new file with 0644 permissions
$file = new File('/path/to/file.php', true, 0644);
```

- 속성
  - `Folder`: 파일의 Folder 객체
  - `name`: 확장자 포함 파일명 (`name()` 메서드는 확장자 제외)
  - `info`: 파일 정보 배열. `info()` 사용 권장
  - `handle`: 파일이 열려 있으면 파일 핸들 리소스
  - `lock`: 읽기/쓰기 잠금 활성화 여부
  - `path`: 현재 파일 절대 경로
- 읽기/쓰기
  - `open($mode = 'r', $force = false)`: 주어진 mode로 파일 열기
  - `read($bytes = false, $mode = 'rb', $force = false)`: 파일 내용을 문자열로 반환. 실패 시 false
  - `write($data, $mode = 'w', $force = false)`: 데이터 쓰기
  - `append($data, $force = false)`: 데이터를 파일 끝에 추가
  - `offset($offset = false, $seek = 0)`: 열린 파일의 offset 설정/조회
  - `close()`: 열려 있으면 파일 닫기
  - `replaceText($search, $replace)`: 파일 안의 텍스트 치환. 성공 시 true (2.5에서 추가)
  - `File::prepare($data, $forceWindows = false)` (정적): ASCII 문자열을 쓰기 전에 줄바꿈을 플랫폼에 맞게 변환(Windows는 `\r\n`, 그 외 `\n`)
- 파일 조작
  - `create()`: 파일 생성
  - `delete()`: 파일 삭제
  - `copy($dest, $overwrite = true)`: `$dest`로 복사
  - `safe($name = null, $ext = null)`: 저장에 안전한 파일명 생성
- 정보 조회
  - `exists()`, `readable()`, `writable()`, `executable()`: 존재/읽기/쓰기/실행 가능 여부
  - `ext()`: 확장자, `name()`: 확장자 제외 파일명, `pwd()`: 파일 전체 경로, `Folder()`: 현재 폴더 객체
  - `info()`: 파일 정보 배열. 2.1부터 filesize, mimetype 포함
  - `size()`: 파일 크기, `perms()`: 권한("chmod") 문자열
  - `owner()`: 소유자, `group()`: 그룹(오류 시 false)
  - `lastAccess()`, `lastChange()`: 마지막 접근/수정 시각(오류 시 false)
  - `md5($maxsize = 5)`: 파일 크기를 먼저 확인한 뒤 MD5 체크섬 반환(오류 시 false)
  - `mime()`: mimetype 반환, 실패 시 false (2.1에서 추가)

## Sanitize

> 원문: https://book.cakephp.org/2/en/core-utility-libraries/sanitize.html

- `Sanitize` 클래스는 2.4에서 deprecated, 3.0에서 제거 예정 (2.5.2에서는 deprecated 상태로 존재)
- 대체 방법
  - 입력 필터링: 파괴적인 필터링 대신 더 철저한 Data Validation으로 잘못된 입력을 거부. 입력 변형이 필요하면 PHP filter 확장 사용
  - 사용자 제출 HTML 허용: HTML Purifier 같은 전용 라이브러리 사용
  - SQL 이스케이프: `Model::find()`, `Model::save()`에 연관 배열로 전달된 값은 CakePHP가 이스케이프함. 사용자 입력으로 SQL을 직접 만들어야 하면 Prepared Statements 사용

## 전역 상수와 함수

> 원문: https://book.cakephp.org/2/en/core-libraries/global-constants-and-functions.html

### 전역 함수

- 대부분 디버깅, 번역 등 다른 CakePHP 기능의 편의 래퍼

#### 번역 함수

- `__(string $string_id, [$formatArgs])`
  - 지역화 처리. `$string_id`가 번역 ID
  - 번역 문자열은 `sprintf()` 포맷 문자열로 취급 → 추가 인자로 placeholder 치환

```text
__('You have %s unread messages', h($number));
```

- `__c($msg, $category, $args = null)`: 카테고리 지정. 카테고리는 상수 이름이 아닌 I18n 클래스 상수로 지정
  - `I18n::LC_ALL`, `I18n::LC_COLLATE`, `I18n::LC_CTYPE`, `I18n::LC_MONETARY`, `I18n::LC_NUMERIC`, `I18n::LC_TIME`, `I18n::LC_MESSAGES`
- `__d($domain, $msg, $args = null)`: 메시지 하나에 대해 현재 도메인을 오버라이드. 플러그인 국제화에 유용
  - 예: `echo __d('plugin_name', 'This is my plugin');`
- `__dc($domain, $msg, $category, $args = null)`: 도메인 + 카테고리 지정
- `__dcn($domain, $singular, $plural, $count, $category, $args = null)`: 도메인 + 카테고리 지정 복수형
- `__dn($domain, $singular, $plural, $count, $args = null)`: 도메인 지정 복수형
- `__n($singular, $plural, $count, $args = null)`: `$count`에 맞는 복수형 반환. 언어에 따라 복수형이 여러 개일 수 있음
- context 계열: context는 같은 도메인 내에서 번역 문자열을 고유하게 만드는 식별자
  - `__x($context, $singular, $args = null)`
  - `__xn($context, $singular, $plural, $count, $args = null)`
  - `__dx($domain, $context, $msg, $args = null)`
  - `__dxn($domain, $context, $singular, $plural, $count, $args = null)`
  - `__dxc($domain, $context, $msg, $category, $args = null)`
  - `__xc($context, $msg, $count, $category, $args = null)`
  - `__dxcn($domain, $context, $singular, $plural, $count, $category, $args = null)`

#### 기타 함수

- `am(array $one, $two, $three...)`: 전달된 모든 배열을 병합해 반환
- `config()`: 앱 `config` 폴더의 파일을 include_once로 로드. 존재 여부 확인 후 boolean 반환. 예: `config('some_file', 'myconfig');`
- `convertSlash($string)`: 슬래시를 underscore로 바꾸고 앞뒤 underscore 제거
- `debug($var, $showHtml = null, $showFrom = true)`
  - DEBUG 레벨이 0이 아니면 `$var` 출력
  - `$showHTML`이 true 또는 null이면 브라우저 친화적으로 렌더링
  - `$showFrom`이 false가 아니면 호출한 줄 정보부터 출력
- `stackTrace(array $options = array())`: DEBUG 레벨이 0이 아니면 스택 트레이스 출력
- `env($key)`: 사용 가능한 소스에서 환경 변수 조회
  - `$_SERVER`나 `$_ENV`가 비활성화된 경우의 백업
  - 지원하지 않는 서버에서 PHP_SELF, DOCUMENT_ROOT 에뮬레이션
  - `$_SERVER`나 `getenv()` 대신 항상 `env()`를 쓰는 것이 좋음 (특히 배포할 코드)
- `fileExistsInPath($file)`: 파일이 현재 PHP include_path 안에 있는지 확인
- `h($text, $double = true, $charset = null)`: `htmlspecialchars()` 편의 래퍼
- `LogError($message)`: `Log::write()` 단축 함수
- `pluginSplit($name, $dotAppend = false, $plugin = null)`: dot 문법 플러그인명을 플러그인명과 클래스명으로 분리. dot이 없으면 index 0은 null
  - 예: `list($plugin, $name) = pluginSplit('Users.User');`
- `pr($var)`: `print_r()` 래퍼. 출력을 `<pre>` 태그로 감쌈
- `sortByKey(&$array, $sortby, $order = 'asc', $type = SORT_NUMERIC)`: `$array`를 키 `$sortby` 기준으로 정렬
- `stripslashes_deep($value)`: 재귀적으로 슬래시 제거

### 코어 정의 상수

- 대부분 애플리케이션 경로를 가리킴

| 상수 | 의미 |
|----|----|
| `APP` | 애플리케이션 디렉터리 절대 경로 (끝에 슬래시 포함) |
| `APP_DIR` | `app` 또는 애플리케이션 디렉터리 이름 |
| `APPLIBS` | 애플리케이션 Lib 디렉터리 경로 |
| `CACHE` | 캐시 파일 디렉터리 경로. 멀티 서버 환경에서 공유 가능 |
| `CAKE` | cake 디렉터리 경로 |
| `CAKE_CORE_INCLUDE_PATH` | 루트 lib 디렉터리 경로 |
| `CONFIG` | app/Config 디렉터리 경로 (2.10.0+에서 추가, 2.5.2에서는 사용 불가) |
| `CORE_PATH` | 루트 디렉터리 경로 (끝에 슬래시 포함) |
| `CSS` | 공개 CSS 디렉터리 경로 (2.4에서 deprecated) |
| `CSS_URL` | CSS 파일 디렉터리 웹 경로 (2.4에서 deprecated → `App.cssBaseUrl` 사용) |
| `DS` | PHP `DIRECTORY_SEPARATOR` 축약. Linux는 `/`, Windows는 `\` |
| `FULL_BASE_URL` | 전체 URL 접두사. 예: `https://example.com` (2.4에서 deprecated → `Router::fullBaseUrl()` 사용) |
| `IMAGES` | 공개 이미지 디렉터리 경로 (2.4에서 deprecated) |
| `IMAGES_URL` | 공개 이미지 디렉터리 웹 경로 (2.4에서 deprecated → `App.imageBaseUrl` 사용) |
| `JS` | 공개 JavaScript 디렉터리 경로 (2.4에서 deprecated) |
| `JS_URL` | js 파일 디렉터리 웹 경로 (2.4에서 deprecated → `App.jsBaseUrl` 사용) |
| `LOGS` | 로그 디렉터리 경로 |
| `ROOT` | 루트 디렉터리 경로 |
| `TESTS` | 테스트 디렉터리 경로 |
| `TMP` | 임시 파일 디렉터리 경로 |
| `VENDORS` | vendors 디렉터리 경로 |
| `WEBROOT_DIR` | `webroot` 또는 webroot 디렉터리 이름 |
| `WWW_ROOT` | webroot 전체 경로 |

### 시간 정의 상수

| 상수 | 값 |
|----|----|
| `TIME_START` | 애플리케이션 시작 시점의 Unix 타임스탬프(마이크로초, float) |
| `SECOND` | 1 |
| `MINUTE` | 60 |
| `HOUR` | 3600 |
| `DAY` | 86400 |
| `WEEK` | 604800 |
| `MONTH` | 2592000 |
| `YEAR` | 31536000 |
