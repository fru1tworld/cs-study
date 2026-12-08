# CakePHP 2.x 모델: 조회와 연관관계

## 모델 (Models)

> 원문: https://book.cakephp.org/2/en/models.html

### 개요

- 모델은 애플리케이션의 비즈니스 계층을 구성하는 클래스임
- 데이터와 관련된 거의 모든 것을 담당함
  - 데이터 유효성, 상호작용, 도메인 내 정보 흐름의 변화
- 보통 데이터 접근에 사용되며 일반적으로 하나의 DB 테이블을 표현함
  - DB 외에도 파일, 외부 웹 서비스, iCal 이벤트 등 데이터를 다루는 모든 대상에 접근하는 데 사용 가능함
- 모델은 다른 모델과 연관될 수 있음
  - 예: Recipe는 Author, Ingredient와 연관됨
- 이 섹션에서 다루는 내용
  - 모델에서 자동화되는 기능과 그 기능을 오버라이드하는 방법
  - 모델이 가질 수 있는 메서드와 프로퍼티
  - 데이터 연관관계를 구성하는 여러 방법
  - 데이터 조회, 저장, 삭제
  - Datasource

### 모델 이해하기

- 모델은 데이터 모델을 표현함
  - 객체지향에서 데이터 모델은 자동차, 사람, 집 같은 "무언가"를 표현하는 객체임
  - 예: 블로그는 여러 글(post)을 갖고, 각 글은 여러 댓글(comment)을 가짐 → Blog, Post, Comment 모두 서로 연관된 모델임
- 간단한 모델 정의 예

```php
App::uses('AppModel', 'Model');
class Ingredient extends AppModel {
    public $name = 'Ingredient';
}
```

- 이 선언만으로 Ingredient 모델은 쿼리 생성, 저장, 삭제에 필요한 기능을 모두 갖춤
  - 상속 구조: `Ingredient` → `AppModel` → CakePHP 내부 `Model` 클래스
  - 기능은 코어 `Model` 클래스가 제공함
  - `App::uses('AppModel', 'Model')`은 필요할 때 모델이 로드되도록 보장함
- 중간 클래스 `AppModel`은 비어 있음
  - 직접 만들지 않으면 CakePHP 코어 폴더의 것을 사용함
  - `AppModel`을 오버라이드하면 애플리케이션의 모든 모델에서 쓸 기능을 정의할 수 있음
  - 다른 모델과 마찬가지로 `Model` 폴더에 `AppModel.php` 파일을 만들면 됨
  - [Bake](https://book.cakephp.org/2/en/console-and-shells/code-generation-with-bake.html)로 프로젝트를 만들면 자동 생성됨
- 여러 모델에 비슷한 로직을 적용하려면 [Behaviors](https://book.cakephp.org/2/en/models/behaviors.html) 참고
- 모델 파일 위치와 이름
  - `/app/Model/` 디렉터리에 PHP 파일로 생성함
  - 컨벤션상 클래스명과 같은 이름 사용 → `Ingredient.php`

- 참고: 모델 파일을 찾지 못한 경우
  - `/app/Model`에서 대응하는 파일을 찾지 못하면 CakePHP가 모델 객체를 동적으로 생성함
  - 파일명이 틀린 경우(예: `ingredient.php`, `Ingredients.php`) 해당 모델 파일 대신 `AppModel` 인스턴스를 사용함
  - 모델에 정의한 메서드나 붙인 behavior를 호출했는데 그 메서드 이름이 담긴 SQL 에러가 나면 → CakePHP가 모델을 찾지 못한 것임
  - 파일명, 애플리케이션 캐시, 또는 둘 다 확인해야 함
- 참고: 모델 이름으로 쓸 수 없는 클래스명이 있음
  - 예: `File`은 CakePHP 코어에 이미 존재하는 클래스이므로 사용 불가

### 컨트롤러에서 모델 사용

- 모델 이름이 컨트롤러 이름과 맞으면 컨트롤러에서 자동으로 모델을 사용할 수 있음
  - 예: `IngredientsController`는 Ingredient 모델을 자동 초기화하여 `$this->Ingredient`로 붙임

```php
class IngredientsController extends AppController {
    public function index() {
        //grab all ingredients and pass it to the view:
        $ingredients = $this->Ingredient->find('all');
        $this->set('ingredients', $ingredients);
    }
}
```

- 연관된 모델은 메인 모델을 통해 접근 가능함
  - 아래 예에서 Recipe는 Ingredient 모델과 연관됨

```php
class Recipe extends AppModel {

    public function steakRecipes() {
        $ingredient = $this->Ingredient->findByName('Steak');
        return $this->findAllByMainIngredient($ingredient['Ingredient']['id']);
    }
}
```

- 연관관계 정의 방법은 아래 "연관관계" 섹션 참고

## 모델 속성 (Model Attributes)

> 원문: https://book.cakephp.org/2/en/models/model-attributes.html

- 모델 속성으로 모델의 기본 동작을 오버라이드할 수 있음
- 전체 목록은 [CakePHP API](https://api.cakephp.org/2.x/class-Model.html) 참고

### useDbConfig

- 모델 클래스를 관련 DB 테이블에 연결할 때 사용할 DB 연결 이름(문자열)
- `/app/Config/database.php`에 정의된 연결 중 하나로 지정 가능함
- 기본값: `'default'`

```php
class Example extends AppModel {
    public $useDbConfig = 'alternate';
}
```

### useTable

- DB 테이블 이름 지정
- 기본값: 모델 클래스명의 소문자 복수형
- 다른 테이블 이름을 지정하거나, 테이블을 쓰지 않으려면 `false`로 설정함

```php
class Example extends AppModel {
    public $useTable = false; // This model does not use a database table
}
```

```php
class Example extends AppModel {
    public $useTable = 'exmp'; // This model uses a database table 'exmp'
}
```

### tablePrefix

- 모델에 사용할 테이블 접두사
- 처음에는 `/app/Config/database.php`의 DB 연결 설정에서 지정됨
- 기본값: 접두사 없음
- 모델에서 `tablePrefix` 속성으로 오버라이드 가능함

```php
class Example extends AppModel {
    public $tablePrefix = 'alternate_'; // will look for 'alternate_examples'
}
```

### primaryKey

- 테이블의 기본 키는 보통 `id`임
- 모델이 기본 키로 사용할 필드명을 바꿀 수 있음
  - 기존 DB 테이블을 CakePHP에 맞춰 쓸 때 흔히 사용함

```php
class Example extends AppModel {
    // example_id is the field name in the database
    public $primaryKey = 'example_id';
}
```

### displayField

- 레코드의 라벨로 사용할 DB 필드 지정
- 라벨은 scaffolding과 `find('list')` 호출에 사용됨
- 기본값: `name` 또는 `title`

```php
class User extends AppModel {
    public $displayField = 'username';
}
```

- 여러 필드를 하나의 display field로 합칠 수 없음
  - 예: `array('first_name', 'last_name')` 지정 불가
  - 대신 모델 속성 `virtualFields`로 가상 필드를 만들어 사용함

### recursive

- `find()`, `read()`로 연관 모델 데이터를 얼마나 깊이 가져올지 정의함
- 예시 구조: Group은 Domain에 belongsTo, User를 hasMany, User는 Article을 hasMany
  - `$this->Group->find()` 호출 시 `$recursive` 값에 따른 결과
    - `-1`: Group 데이터만 가져옴, join 없음
    - `0`: Group과 Domain
    - `1`: Group, Domain, 연관된 User
    - `2`: Group, Domain, 연관된 User, 그리고 User의 Article
- 필요 이상으로 높게 설정하지 말 것
  - 쓰지 않을 데이터를 가져오면 애플리케이션이 불필요하게 느려짐
- 기본 recursive 레벨은 `1`임

- 참고: `$recursive`와 `fields` 옵션을 함께 쓸 때
  - 필요한 외래 키 컬럼을 `fields` 배열에 직접 추가해야 함
  - 위 예에서는 `domain_id` 추가가 필요함

- 권장 recursive 레벨은 `-1`임
  - 불필요하거나 원치 않는 연관 데이터 조회를 피함
  - 대부분의 `find()` 호출에 해당함
  - 필요할 때만 올리거나 Containable behavior 사용
- AppModel에 추가하는 방법

```php
public $recursive = -1;
```

- 이벤트를 사용하는 시스템에서 recursive를 `-1`로 두면 연관 모델의 이벤트 트리거가 모두 비활성화됨
  - `-1`이면 관계 자체가 만들어지지 않기 때문임

### order

- 모든 find 연산의 기본 정렬
- 가능한 값

```php
$order = "field"
$order = "Model.field";
$order = "Model.field asc";
$order = "Model.field ASC";
$order = "Model.field DESC";
$order = array("Model.field" => "asc", "Model.field2" => "DESC");
```

### data

- 모델이 가져온 데이터를 담는 컨테이너
- 보통은 `find()`의 반환값을 그대로 쓰지만, 모델 콜백 안에서는 `$data`에 저장된 정보에 접근해야 할 때가 있음

### \_schema

- 모델의 DB 테이블 필드를 설명하는 메타데이터
- 각 필드는 다음으로 기술됨
  - name
  - type
  - null
  - default value
  - length
- CakePHP가 지원하는 type
  - `string`: 보통 CHAR, VARCHAR 컬럼. SQL Server에서는 NCHAR, NVARCHAR 사용
  - `text`: TEXT, MONEY 타입에 매핑
  - `uuid`: DB가 UUID 타입을 제공하면 그것을, 아니면 CHAR(36) 필드 생성
  - `tinyinteger`: TINYINT 또는 SMALLINT에 매핑 (2.10+에서 추가, 2.5.2에서는 사용 불가)
  - `smallinteger`: SMALLINT에 매핑 (2.10+에서 추가, 2.5.2에서는 사용 불가)
  - `integer`: INTEGER 타입에 매핑
  - `biginteger`: BIGINT에 매핑
  - `decimal`: DECIMAL 또는 NUMERIC에 매핑
  - `float`: REAL, DOUBLE PRECISION에 매핑
  - `boolean`: BOOLEAN에 매핑. MySQL에서는 TINYINT(1) 사용
  - `binary`: BLOB 또는 BYTEA에 매핑
  - `date`: 타임존 정보 없는 DATE 컬럼에 매핑
  - `datetime`: 타임존 정보 없는 DATETIME 컬럼에 매핑. PostgreSQL, SQL Server에서는 TIMESTAMP 또는 TIMESTAMPTZ
  - `timestamp`: TIMESTAMP에 매핑
  - `time`: 모든 DB에서 TIME 타입에 매핑

```php
protected $_schema = array(
    'first_name' => array(
        'type' => 'string',
        'length' => 30
    ),
    'last_name' => array(
        'type' => 'string',
        'length' => 30
    ),
    'email' => array(
        'type' => 'string',
        'length' => 30
    ),
    'message' => array('type' => 'text')
);
```

### validate

- 저장 전에 모델이 데이터 유효성을 판단할 규칙을 담는 속성
- 필드명을 키로 하여 정규식 등 매칭 규칙을 지정함
- 참고: `save()`가 저장 전에 자동으로 검증하므로 `save()` 전에 `validate()`를 따로 호출할 필요 없음
- 자세한 내용은 Data Validation 문서 참고

### virtualFields

- 모델이 가진 가상 필드 배열
- 가상 필드는 별칭이 붙은 SQL 표현식임
  - 다른 필드처럼 읽히지만 저장은 불가능함
- 예: `'name' => "CONCAT(User.first_name, ' ', User.last_name)"` → find 결과의 User에 `name` 키가 포함됨
- DB 컬럼과 같은 이름의 가상 필드는 SQL 에러를 일으킬 수 있으므로 권장하지 않음
- 자세한 내용은 아래 "가상 필드" 섹션 참고

### name

- 모델 이름
- 모델 파일에 지정하지 않으면 생성자가 클래스명으로 설정함

```php
class Example extends AppModel {
    public $name = 'Example';
}
```

### cacheQueries

- `true`면 한 요청 동안 모델이 가져온 데이터를 캐시함
- 메모리 내 캐시이며 요청이 끝나면 사라짐
- 같은 데이터에 대한 중복 요청은 캐시가 처리함

## 추가 메서드와 프로퍼티 (Additional Methods and Properties)

> 원문: https://book.cakephp.org/2/en/models/additional-methods-and-properties.html

### 개요

- 모델 클래스도 결국 클래스이므로 자체 메서드와 프로퍼티를 정의할 수 있음
- 데이터 저장과 조회를 다루는 연산은 모델 클래스에 두는 것이 가장 좋음
  - 이를 흔히 fat model이라고 부름

```php
class Example extends AppModel {
    public function getRecent() {
        $conditions = array(
            'created BETWEEN (curdate() - interval 7 day)' .
            ' and (curdate() - interval 0 day))'
        );
        return $this->find('all', compact('conditions'));
    }
}
```

- 컨트롤러에서 사용

```php
$recent = $this->Example->getRecent();
```

### `Model::associations()`

- 연관관계 타입 목록 반환

```php
$result = $this->Example->associations();
// $result equals array('belongsTo', 'hasOne', 'hasMany', 'hasAndBelongsToMany')
```

### `Model::buildQuery(string $type = 'first', array $query = array())`

- 데이터소스가 조회 쿼리를 만들 때 사용하는 쿼리 배열을 생성함

### `Model::deconstruct(string $field, mixed $data)`

- 복합 데이터 타입(배열 또는 객체)을 단일 필드 값으로 분해함

### `Model::escapeField(string $field = null, string $alias = null)`

- 필드명을 이스케이프하고 모델명을 앞에 붙임
- 이스케이프는 현재 DB 드라이버 규칙을 따름

### `Model::exists($id)`

- 해당 ID의 레코드가 있으면 `true` 반환
- ID를 주지 않으면 `Model::getID()`로 현재 레코드 ID를 얻은 뒤, 설정된 데이터소스에 `Model::find('count')`를 수행해 영속 저장소에 존재하는지 확인함
- `$id` 파라미터는 2.1에서 추가됨. 그 이전에는 파라미터 없음

```php
$this->Example->id = 9;
if ($this->Example->exists()) {
    // ...
}

$exists = $this->Foo->exists(2);
```

### 기타 메서드

- `Model::getAffectedRows()`: 마지막 쿼리로 영향받은 행 수 반환
- `Model::getAssociated(string $type = null)`: 이 모델과 연관된 모든 모델 반환
- `Model::getColumnType(string $column)`: 모델 컬럼의 타입 반환
- `Model::getColumnTypes()`: 필드명과 컬럼 타입의 연관 배열 반환
- `Model::getID(integer $list = 0)`: 현재 레코드의 ID 반환
- `Model::getInsertID()`: 이 모델이 마지막으로 삽입한 레코드의 ID 반환
- `Model::getLastInsertID()`: `getInsertID()`의 별칭

## 데이터 조회 (Retrieving Your Data)

> 원문: https://book.cakephp.org/2/en/models/retrieving-your-data.html

- 모델 계층의 역할 중 하나는 여러 종류의 저장소에서 데이터를 가져오는 것임
- Model 클래스는 데이터 검색, 정렬, 페이지네이션, 필터링 함수를 제공함
- 가장 많이 쓰는 함수는 `Model::find()`임

### find

`find(string $type = 'first', array $params = array())`

- 모든 데이터 조회 함수의 중심이 되는 다목적 메서드
- `$type`: `'all'`, `'first'`, `'count'`, `'list'`, `'neighbors'`, `'threaded'` 또는 직접 정의한 커스텀 finder
  - 대소문자를 구분함 → `All`처럼 대문자를 쓰면 기대한 결과가 나오지 않음
- `$params`: 각 find 타입에 넘기는 파라미터. 기본으로 다음 키를 가지며 모두 선택 사항임

```text
array(
    'conditions' => array('Model.field' => $thisValue), // array of conditions
    'recursive' => 1, // int
    // array of field names
    'fields' => array('Model.field1', 'DISTINCT Model.field2'),
    // string or array defining order
    'order' => array('Model.created', 'Model.field3 DESC'),
    'group' => array('Model.field'), // fields to GROUP BY
    'limit' => n, // int
    'page' => n, // int
    'offset' => n, // int
    'callbacks' => true, // other possible values are false, 'before', 'after'
    'having' => array('COUNT(Model.field) >' => 1), // array of HAVING conditions
    'lock' => true, // Enable FOR UPDATE locking
)
```

- 다른 파라미터도 추가해서 사용할 수 있음
  - 일부 find 타입, behavior, 직접 작성한 모델 메서드가 이를 활용함
- 일치하는 레코드가 없으면 빈 배열 반환
- `having`, `lock` 옵션은 2.10+에서 추가됨 (2.5.2에서는 사용 불가)

### find('first')

- 결과를 하나만 반환함
- 결과가 하나일 것으로 예상되는 모든 경우에 사용함

```php
public function some_function() {
    // ...
    $semiRandomArticle = $this->Article->find('first');
    $lastCreated = $this->Article->find('first', array(
        'order' => array('Article.created' => 'desc')
    ));
    $specificallyThisOne = $this->Article->find('first', array(
        'conditions' => array('Article.id' => 1)
    ));
    // ...
}
```

- 첫 번째 예는 파라미터가 없으므로 조건, 정렬이 적용되지 않음
- 반환 형식: `[ModelName] => array(필드...)`, `[AssociatedModelName] => array(필드...)` 형태의 단일 연관 배열

### find('count')

- 정수 값을 반환함

```php
public function some_function() {
    // ...
    $total = $this->Article->find('count');
    $pending = $this->Article->find('count', array(
        'conditions' => array('Article.status' => 'pending')
    ));
    $authors = $this->Article->User->find('count');
    $publishedAuthors = $this->Article->find('count', array(
       'fields' => 'DISTINCT Article.user_id',
       'conditions' => array('Article.status !=' => 'pending')
    ));
    // ...
}
```

- 참고: `find('count')`에 `fields`를 배열로 넘기지 말 것
  - `fields`는 DISTINCT count에만 필요함
  - 그 외에는 count가 조건에 의해서만 결정되므로 항상 같음

### find('all')

- 여러 결과가 담길 수 있는 배열을 반환함
- 실제로 모든 `find()` 변형과 `paginate`가 내부적으로 사용하는 메커니즘임

```php
public function some_function() {
    // ...
    $allArticles = $this->Article->find('all');
    $pending = $this->Article->find('all', array(
        'conditions' => array('Article.status' => 'pending')
    ));
    $allAuthors = $this->Article->User->find('all');
    $allPublishedAuthors = $this->Article->User->find('all', array(
        'conditions' => array('Article.status !=' => 'pending')
    ));
    // ...
}
```

- 참고: 위 예에서 `$allAuthors`는 조건이 없으므로 users 테이블의 모든 사용자를 담음
- 반환 형식: `find('first')` 결과와 같은 구조의 배열이 숫자 인덱스(`[0]`, `[1]`, ...)로 나열된 배열

### find('list')

- 인덱스 배열을 반환함
- select 박스 채우기처럼 목록이 필요한 곳에 유용함

```php
public function some_function() {
    // ...
    $allArticles = $this->Article->find('list');
    $pending = $this->Article->find('list', array(
        'conditions' => array('Article.status' => 'pending')
    ));
    $allAuthors = $this->Article->User->find('list');
    $allPublishedAuthors = $this->Article->find('list', array(
        'fields' => array('User.id', 'User.name'),
        'conditions' => array('Article.status !=' => 'pending'),
        'recursive' => 0
    ));
    // ...
}
```

- 반환 형식: `[id] => 'displayValue'` 형태의 1차원 배열 (예: `[1] => 'displayValue1', [2] => 'displayValue2', ...`)

- `fields`로 배열의 키, 값, 그리고 선택적으로 그룹 기준을 결정함
  - 기본: 키는 모델의 기본 키, 값은 display field(모델 속성 `displayField`로 설정)
  - 필드 1개: 키는 id, 값은 해당 필드
  - 필드 2개: 첫 번째가 키, 두 번째가 값
  - 필드 3개: 세 번째 필드로 그룹화

```php
public function some_function() {
    // ...
    $justusernames = $this->Article->User->find('list', array(
        'fields' => array('User.username')
    ));
    $usernameMap = $this->Article->User->find('list', array(
        'fields' => array('User.username', 'User.first_name')
    ));
    $usernameGroups = $this->Article->User->find('list', array(
        'fields' => array('User.username', 'User.first_name', 'User.group')
    ));
    // ...
}
```

- 결과
  - `$justusernames`: `[213] => 'AD7six', [25] => '_psychic_', ...` → `id => username`
  - `$usernameMap`: `['AD7six'] => 'Andy', ['_psychic_'] => 'John', ...` → `username => first_name`
  - `$usernameGroups`: `['User'] => array('PHPNut' => 'Larry', 'gwoo' => 'Gwoo')`, `['Admin'] => array('_psychic_' => 'John', ...)` → `group => array(username => first_name)`

### find('threaded')

- 중첩 배열을 반환함
- 모델 데이터의 `parent_id` 필드로 중첩 결과를 만들 때 적합함

```php
public function some_function() {
    // ...
    $allCategories = $this->Category->find('threaded');
    $comments = $this->Comment->find('threaded', array(
        'conditions' => array('article_id' => 50)
    ));
    // ...
}
```

- 팁: 중첩 데이터는 [Tree](https://book.cakephp.org/2/en/core-libraries/behaviors/tree.html) behavior로 다루는 것이 더 나음
- `$allCategories`는 전체 카테고리 구조를 표현하는 중첩 배열을 담음
- 반환 형식
  - 각 원소는 `[ModelName]`, `[AssociatedModelName]`, `[children]` 키를 가짐
  - `[children]`에는 `parent_id`가 해당 레코드의 id인 자식 레코드들이 같은 구조로 재귀적으로 들어감
  - 자식이 없으면 `[children] => Array()`

- 결과 순서는 처리 순서에 영향을 받으므로 바꿀 수 있음
  - 예: `'order' => 'name ASC'`를 넘기면 name 순으로 나옴
  - 최상위 결과가 먼저 반환되어야 한다는 내장 요구사항은 없음
- 경고: `fields`를 지정할 경우 `id`와 `parent_id`(또는 현재 별칭)를 반드시 포함해야 함
  - 포함하지 않으면 위와 같은 중첩 구조가 나오지 않음

```php
public function some_function() {
    $categories = $this->Category->find('threaded', array(
        'fields' => array('id', 'name', 'parent_id')
    ));
}
```

### find('neighbors')

- 'first'와 비슷하게 조회하되, 요청한 행의 앞 행과 뒤 행을 반환함

```php
public function some_function() {
    $neighbors = $this->Article->find(
        'neighbors',
        array('field' => 'id', 'value' => 3)
    );
}
```

- `$params`의 필수 요소: `field`, `value`
- 다른 요소도 일반 find처럼 허용됨
  - 예: 모델이 Containable이면 `contain` 지정 가능
- 반환 형식
  - `[prev]`, `[next]` 두 키를 가짐
  - 각각 `[ModelName]`, `[AssociatedModelName]`을 담은 `find('first')` 형태의 배열임

- 참고
  - 결과의 루트 요소는 항상 `prev`, `next` 두 개뿐임
  - 모델의 기본 recursive 값을 따르지 않음 → 매 호출마다 파라미터로 recursive를 넘겨야 함

### 커스텀 find 타입 만들기

- `find`는 커스텀 finder를 받을 수 있음
  - 모델 변수에 타입을 선언하고, 모델 클래스에 특별한 함수를 구현하는 방식임
- find 타입은 `find()` 옵션의 단축 표현임
  - 예: 아래 두 find는 동일함

```php
$this->User->find('first');
$this->User->find('all', array('limit' => 1));
```

- 코어 find 타입
  - `first`
  - `all`
  - `count`
  - `list`
  - `threaded`
  - `neighbors`

#### 1단계: findMethods에 타입 등록

- 예: 공개된 글만 찾는 finder
- `Model::$findMethods`에 타입 추가
  - `find`의 첫 번째 인자로 `available`을 받아들이도록 CakePHP에 알리는 것임

```php
class Article extends AppModel {
    public $findMethods = array('available' =>  true);
}
```

#### 2단계: `_find[Type]` 메서드 구현

- 컨벤션상 `_findAvailable` 메서드를 구현함
  - `myFancySearch` finder라면 `_findMyFancySearch`

```php
class Article extends AppModel {
    public $findMethods = array('available' =>  true);

    protected function _findAvailable($state, $query, $results = array()) {
        if ($state === 'before') {
            $query['conditions']['Article.published'] = true;
            return $query;
        }
        return $results;
    }
}
```

- 컨트롤러에서 사용

```php
class ArticlesController extends AppController {

    // Will find all published articles and order them by the created column
    public function index() {
        $articles = $this->Article->find('available', array(
            'order' => array('created' => 'desc')
        ));
    }

}
```

#### `_find[Type]` 메서드의 인자와 상태

- 세 개의 인자를 받음: `$state`, `$query`, `$results`
- `$state`: 쿼리 실행 상태로 `before` 또는 `after`
  - 쿼리 실행 전에 쿼리를 수정하거나, 실행 후 결과를 수정할 수 있는 일종의 콜백 함수이기 때문임
- `before` 상태
  - 쿼리 수정, 새 연관관계 바인딩, behavior 추가 적용, `find` 두 번째 인자로 넘어온 특수 키 해석
  - `$query`를 반환해야 함 (수정 여부와 무관)
- `after` 상태
  - 결과 검사, 새 데이터 주입, 다른 형식으로 가공 등 가져온 데이터를 자유롭게 처리
  - `$results` 배열을 반환해야 함 (수정 여부와 무관)
- 커스텀 finder는 원하는 만큼 만들 수 있으며 모델 간 코드 재사용에 유용함

#### 커스텀 find 타입으로 페이지네이션

- `findType` 옵션 사용

```php
class ArticlesController extends AppController {

    // Will paginate all published articles
    public function index() {
        $this->paginate = array('findType' => 'available');
        $articles = $this->paginate();
        $this->set(compact('articles'));
    }

}
```

- 컨트롤러의 `$this->paginate`를 위처럼 설정하면 find의 `type`이 `available`이 되고, find 결과를 계속 수정할 수 있음

#### 커스텀 find 타입의 count

- 평소처럼 `count`를 호출하되 두 번째 인자 배열에 find 타입을 넘김

```php
class ArticlesController extends AppController {

    // Will find the count of all published articles (using the available find defined above)
    public function index() {
        $count = $this->Article->find('count', array(
            'type' => 'available'
        ));
    }
}
```

- 페이지네이션의 페이지 수가 틀어지는 경우, 2.2 이전에는 `AppModel`에서 `_findCount()`를 오버라이드해 커스텀 finder의 `before` 상태를 적용하고 배열 `fields` 키를 제거하는 우회 코드를 썼음
  - 2.5.2에서는 아래 2.2 변경 사항 덕분에 필요 없음

- 2.2에서 변경됨 (2.5.2에 적용됨)
  - 잘못된 count 결과를 고치기 위해 `_findCount`를 오버라이드할 필요가 없어짐
  - 커스텀 finder의 `'before'` 상태가 `$query['operation'] = 'count'`로 다시 호출됨
  - 반환된 `$query`가 `_findCount()`에서 사용됨
  - 필요하면 `'operation'` 키를 확인해 다른 `$query`를 반환할 수 있음

```php
protected function _findAvailable($state, $query, $results = array()) {
    if ($state === 'before') {
        $query['conditions']['Article.published'] = true;
        if (!empty($query['operation']) && $query['operation'] === 'count') {
            return $query;
        }
        $query['joins'] = array(
            //array of required joins
        );
        return $query;
    }
    return $results;
}
```

### 매직 find 타입 (Magic Find Types)

- 특정 필드로 테이블을 검색하는 단축 매직 함수
- 함수 이름 끝에 필드명(CamelCase)을 붙이고, 첫 번째 파라미터로 그 필드의 조건값을 넘김
- `findAllBy()`는 `find('all')` 형식, `findBy()`는 `find('first')` 형식으로 반환함

#### findAllBy

`findAllBy<fieldName>(string $value, array $fields, array $order, int $limit, int $page, int $recursive)`

| findAllBy\<x\> 예 | 대응하는 SQL 조각 |
|----|----|
| `$this->Product->findAllByOrderStatus('3');` | `Product.order_status = 3` |
| `$this->Recipe->findAllByType('Cookie');` | `Recipe.type = 'Cookie'` |
| `$this->User->findAllByLastName('Anderson');` | `User.last_name = 'Anderson'` |
| `$this->Cake->findAllById(7);` | `Cake.id = 7` |
| `$this->User->findAllByEmailOrUsername('jhon', 'jhon');` | `User.email = 'jhon' OR User.username = 'jhon';` |
| `$this->User->findAllByUsernameAndPassword('jhon', '123');` | `User.username = 'jhon' AND User.password = '123';` |
| `$this->User->findAllByLastName('psychic', array(), array('User.user_name => 'asc'));` | `User.last_name = 'psychic' ORDER BY User.user_name ASC` |

- 반환 결과는 `find('all')`과 같은 형식의 배열임

#### 커스텀 매직 finder (2.8+에서 추가, 2.5.2에서는 사용 불가)

- 2.8부터 커스텀 finder 메서드를 매직 메서드 인터페이스로 사용할 수 있음
- 예: 모델에 `published` finder가 구현되어 있으면 매직 `findBy`와 함께 사용 가능함

```php
$results = $this->Article->findPublishedByAuthorId(5);

// Is equivalent to
$this->Article->find('published', array(
    'conditions' => array('Article.author_id' => 5)
));
```

- 2.5.2에서는 위의 두 번째 형태(`find('published', ...)`)로 직접 호출해야 함

#### findBy

`findBy<fieldName>(string $value);`

- 선택 파라미터도 받음

`findBy<fieldName>(string $value[, mixed $fields[, mixed $order]]);`

| findBy\<x\> 예 | 대응하는 SQL 조각 |
|----|----|
| `$this->Product->findByOrderStatus('3');` | `Product.order_status = 3` |
| `$this->Recipe->findByType('Cookie');` | `Recipe.type = 'Cookie'` |
| `$this->User->findByLastName('Anderson');` | `User.last_name = 'Anderson';` |
| `$this->User->findByEmailOrUsername('jhon', 'jhon');` | `User.email = 'jhon' OR User.username = 'jhon';` |
| `$this->User->findByUsernameAndPassword('jhon', '123');` | `User.username = 'jhon' AND User.password = '123';` |
| `$this->Cake->findById(7);` | `Cake.id = 7` |

- `findBy()`는 `find('first')`처럼 결과를 반환함

### `Model::query()`

`query(string $query)`

- 다른 모델 메서드로 할 수 없거나 하기 싫은 SQL 호출에 사용함
  - 실제로 필요한 경우는 드물어야 함
- 사용 시 DB 드라이버의 `value()` 메서드로 모든 파라미터를 적절히 이스케이프해야 함
  - 이스케이프하지 않으면 SQL 인젝션 취약점이 생김
- 참고: `query()`는 `$Model->cacheQueries`를 따르지 않음
  - 호출한 모델과 기능적으로 분리되어 있기 때문임
  - query 호출 캐싱을 피하려면 두 번째 인자로 `false`를 넘김: `query($query, $cachequeries = false)`
- 반환 데이터의 배열 키로 모델명이 아니라 쿼리의 테이블명을 사용함

```php
$this->Picture->query("SELECT * FROM pictures LIMIT 2;");
```

- 반환 예: `[0] => array('pictures' => array('id' => 1304, 'user_id' => 759))`처럼 테이블명 `pictures`가 키가 됨

- 모델명을 배열 키로 써서 find 메서드와 일관된 결과를 얻으려면 테이블 별칭을 모델명으로 지정함

```php
$this->Picture->query("SELECT * FROM pictures AS Picture LIMIT 2;");
```

- 결과의 키가 `pictures` 대신 `Picture`가 됨

- 참고: 이 문법과 배열 구조는 MySQL에서만 유효함
  - 수동 쿼리 실행 시 CakePHP는 데이터 추상화를 제공하지 않으므로 결과는 DB마다 다름

### `Model::field()`

`field(string $name, array $conditions = null, string $order = null)`

- `$conditions`에 일치하는 첫 번째 레코드(`$order` 기준)에서 `$name` 필드 하나의 값을 반환함
- 조건이 없고 모델 id가 설정되어 있으면 현재 모델 결과의 필드 값을 반환함
- 일치하는 레코드가 없으면 `false` 반환

```php
$this->Post->id = 22;
echo $this->Post->field('name'); // echo the name for row id 22

// echo the name of the last created instance
echo $this->Post->field(
    'name',
    array('created <' => date('Y-m-d H:i:s')),
    'created DESC'
);
```

### `Model::read()`

`read($fields, $id)`

- 현재 모델 데이터(`Model::$data`)를 설정하는 메서드
  - 편집 시 주로 쓰이지만 DB에서 단일 레코드를 가져오는 용도로도 사용 가능함
- `$fields`: 필드명 하나(문자열) 또는 필드명 배열. 비우면 모든 필드를 가져옴
- `$id`: 읽을 레코드의 ID
  - 기본값은 `Model::$id`로 지정된 현재 레코드
  - 다른 값을 넘기면 그 레코드가 선택됨
- 필드 하나만 요청해도 항상 배열을 반환함
  - 단일 필드 값은 `field` 사용
- 경고
  - `read`는 모델의 `data`와 `id` 프로퍼티에 저장된 정보를 덮어씀
  - 특히 `beforeValidate`, `beforeSave` 같은 모델 콜백 안에서 사용할 때 매우 주의해야 함
  - 일반적으로 `find`가 더 견고하고 다루기 쉬운 API임

### 복잡한 find 조건 (Complex Find Conditions)

- 대부분의 find 호출은 어떤 형태로든 조건을 넘김
- CakePHP는 WHERE 절 이후 조건을 배열로 표현하는 것을 선호함
- 배열 사용의 장점
  - 명확하고 읽기 쉬우며 쿼리 구성이 쉬움
  - 필드, 값, 연산자 등 쿼리 요소를 개별적으로 다룰 수 있는 부분으로 분리함
  - CakePHP가 가장 효율적인 쿼리를 생성하고, 올바른 SQL 문법을 보장하며, 각 부분을 적절히 이스케이프할 수 있음
  - 연관 배열 문법으로 SQL 인젝션 공격을 막을 수 있음
- 경고
  - CakePHP는 연관 배열의 **값**만 이스케이프함
  - 사용자 데이터를 **키**에 넣거나 숫자 인덱스 배열에 넣으면 절대 안 됨 → SQL 인젝션에 취약해짐

#### 기본 형태

```php
$conditions = array("Post.title" => "This is a post", "Post.author_id" => 1);
// Example usage with a model:
$this->Post->find('first', array('conditions' => $conditions));
```

- title이 "This is a post"이고 author id가 1인 글을 찾음
- 필드명에 "title"만 써도 되지만 항상 모델명을 붙이는 것이 좋음
  - 코드 명확성이 올라가고, 스키마 변경 시 충돌을 예방함

#### 비교 연산자

- 필드명 뒤에 연산자를 붙임

```text
array("Post.title !=" => "This is a post")
```

- 필드명과 연산자 사이에 공백만 두면 `LIKE`, `BETWEEN`, `REGEX`를 포함한 모든 유효한 SQL 비교 연산자를 파싱함

#### IN / NOT IN

- 예외는 `IN (...)` 매칭 → 값 배열을 넘김

```text
array(
    "Post.title" => array("First post", "Second post", "Third post")
)
```

- `NOT IN (...)` 매칭

```text
array(
    "NOT" => array(
        "Post.title" => array("First post", "Second post", "Third post")
    )
)
```

#### 조건 추가

- 키/값 쌍을 추가하면 필터가 추가됨

```text
array (
    "Post.title" => array("First post", "Second post", "Third post"),
    "Post.created >" => date('Y-m-d', strtotime("-2 weeks"))
)
```

#### 두 필드 비교

```text
array("Post.created = Post.modified")
```

- created와 modified가 같은 글, 즉 한 번도 수정되지 않은 글을 반환함

#### 문자열 조건

- 배열 방식으로 WHERE 절을 만들 수 없을 때(예: 비트 연산) 문자열로 지정 가능함

```text
array(
    'Model.field & 8 = 1',
    // other conditions as usual
)
```

#### OR, NOT 등 논리 연산

- 기본적으로 여러 조건은 `AND`로 결합됨
- 둘 중 하나라도 만족하는 글을 찾으려면 `OR` 사용

```text
array("OR" => array(
    "Post.title" => array("First post", "Second post", "Third post"),
    "Post.created >" => date('Y-m-d', strtotime("-2 weeks"))
))
```

- `AND`, `OR`, `NOT`, `XOR` 등 모든 유효한 SQL 불리언 연산을 지원함
  - 대소문자 무관
  - 무한히 중첩 가능함
- 예: Post belongsTo Author 관계에서, Bob이 쓴 글 중 "magic" 키워드를 포함하거나 최근 2주 내에 작성된 글

```text
array(
    "Author.name" => "Bob",
    "OR" => array(
        "Post.title LIKE" => "%magic%",
        "Post.created >" => date('Y-m-d', strtotime("-2 weeks"))
    )
)
```

#### 같은 필드에 여러 조건

- 여러 단어로 `LIKE` 검색하는 경우처럼 같은 필드에 여러 조건이 필요하면 각 조건을 배열로 감쌈

```text
array('OR' => array(
    array('Post.title LIKE' => '%one%'),
    array('Post.title LIKE' => '%two%')
))
```

- 와일드카드 연산자 `ILIKE`, `RLIKE`도 사용 가능함
  - `RLIKE`는 2.6+에서 추가 (2.5.2에서는 사용 불가)

#### NULL 검사

- post title이 null이 아닌 레코드

```text
array("NOT" => array(
        "Post.title" => null
    )
)
```

#### BETWEEN

```text
array('Post.read_count BETWEEN ? AND ?' => array(1, 10))
```

- 참고: CakePHP는 DB의 필드 타입에 따라 숫자 값을 인용(quote)함

#### GROUP BY

```text
array(
    'fields' => array(
        'Product.type',
        'MIN(Product.price) as price'
    ),
    'group' => 'Product.type'
)
```

- 반환 형식
  - 집계 컬럼은 모델 키가 아닌 `[0]` 키 아래에 위치함

```text
Array
(
    [0] => Array
    (
        [Product] => Array
        (
            [type] => Clothing
        )
        [0] => Array
        (
            [price] => 32
        )
    )
    [1] => Array
    ...
```

#### DISTINCT

- `MIN()`, `MAX()` 등 다른 연산자도 같은 방식으로 사용 가능함

```text
array(
    'fields' => array('DISTINCT (User.name) AS my_column_name'),
    'order' =>array('User.id DESC')
)
```

#### 중첩 조건

```text
array(
    'OR' => array(
        array('Company.name' => 'Future Holdings'),
        array('Company.city' => 'CA')
    ),
    'AND' => array(
        array(
            'OR' => array(
                array('Company.status' => 'active'),
                'NOT' => array(
                    array('Company.status' => array('inactive', 'suspended'))
                )
            )
        )
    )
)
```

- 생성되는 SQL

```sql
SELECT `Company`.`id`, `Company`.`name`,
`Company`.`description`, `Company`.`location`,
`Company`.`created`, `Company`.`status`, `Company`.`size`

FROM
   `companies` AS `Company`
WHERE
   ((`Company`.`name` = 'Future Holdings')
   OR
   (`Company`.`city` = 'CA'))
AND
   ((`Company`.`status` = 'active')
   OR (NOT (`Company`.`status` IN ('inactive', 'suspended'))))
```

### 서브쿼리 (Sub-queries)

- 예: "users" 테이블에 "id", "name", "status"가 있고 status는 "A", "B", "C" 중 하나
  - 서브쿼리로 status가 "B"가 아닌 사용자를 조회하려 함
- 방법
  - 모델의 데이터소스를 얻음
  - `find()`를 호출하듯 쿼리를 만들되 SQL 문장만 반환받음 (`buildStatement`)
  - 그 결과로 expression을 만들어 conditions 배열에 추가함

```php
$conditionsSubQuery['User2.status'] = 'B';

$db = $this->User->getDataSource();
$subQuery = $db->buildStatement(
    array(
        'fields'     => array('User2.id'),
        'table'      => $db->fullTableName($this->User),
        'alias'      => 'User2',
        'limit'      => null,
        'offset'     => null,
        'joins'      => array(),
        'conditions' => $conditionsSubQuery,
        'order'      => null,
        'group'      => null
    ),
    $this->User
);
$subQuery = 'User.id NOT IN (' . $subQuery . ') ';
$subQueryExpression = $db->expression($subQuery);

$conditions[] = $subQueryExpression;

$this->User->find('all', compact('conditions'));
```

- 생성되는 SQL

```sql
SELECT
    User.id AS "User__id",
    User.name AS "User__name",
    User.status AS "User__status"
FROM
    users AS User
WHERE
    User.id NOT IN (
        SELECT
            User2.id
        FROM
            users AS User2
        WHERE
            "User2.status" = 'B'
    )
```

- 쿼리 일부만 raw SQL로 넘겨야 할 때, 데이터소스 **expression**은 find 쿼리의 어느 부분에서든 동작함

### Prepared Statements

- 쿼리를 더 세밀하게 제어해야 하면 prepared statement 사용
- DB 드라이버와 직접 통신해 원하는 커스텀 쿼리를 보낼 수 있음
  - `?` 위치 파라미터와 `:name` 이름 파라미터 모두 지원함

```php
$db = $this->getDataSource();
$db->fetchAll(
    'SELECT * from users where username = ? AND password = ?',
    array('jhon', '12345')
);
$db->fetchAll(
    'SELECT * from users where username = :username AND password = :password',
    array('username' => 'jhon','password' => '12345')
);
```

## 가상 필드 (Virtual fields)

> 원문: https://book.cakephp.org/2/en/models/virtual-fields.html

- 임의의 SQL 표현식을 모델의 필드로 지정하는 기능
- 저장은 불가능하지만 읽기 작업에서는 다른 모델 필드처럼 취급됨
- 결과에서 다른 모델 필드와 함께 모델 키 아래에 인덱싱됨

### 가상 필드 만들기

- 각 모델에 `필드 => 표현식` 배열인 `$virtualFields` 프로퍼티를 정의함
- MySQL 예

```php
public $virtualFields = array(
    'name' => 'CONCAT(User.first_name, " ", User.last_name)'
);
```

- PostgreSQL 예

```php
public $virtualFields = array(
    'name' => "User.first_name || \' \' || User.last_name"
);
```

- 이후 find 결과의 User에 연결 결과가 담긴 `name` 키가 포함됨
- DB 컬럼과 같은 이름의 가상 필드는 SQL 에러를 일으킬 수 있으므로 권장하지 않음
- **User.first_name**처럼 완전히 한정(qualify)하는 것이 항상 좋은 것은 아님
  - 컨벤션을 따르지 않는 경우(예: 다른 테이블과 여러 관계가 있는 경우) 에러가 날 수 있음
  - 이 경우 모델명 없이 `first_name || \' \' || last_name`처럼 쓰는 것이 나음

### 가상 필드 사용하기

#### Model::hasField()

- 첫 번째 파라미터로 받은 실제(concrete) 필드가 모델에 있으면 `true` 반환
- 두 번째 파라미터를 `true`로 주면 virtualFields도 함께 확인함

```php
// Will return false, as there is no concrete field called name
$this->User->hasField('name');
// Will return true as there is a virtual field called name
$this->User->hasField('name', true);
```

#### Model::isVirtualField()

- 필드/컬럼이 가상 필드인지 실제 필드인지 확인함
- 가상이면 `true` 반환

```php
$this->User->isVirtualField('name'); //true
$this->User->isVirtualField('first_name'); //false
```

#### Model::getVirtualField()

- 가상 필드를 구성하는 SQL 표현식에 접근함
- 인자가 없으면 모델의 모든 가상 필드를 반환함

```php
//returns 'CONCAT(User.first_name, ' ', User.last_name)'
$this->User->getVirtualField('name');
```

#### Model::find()와 가상 필드

- `Model::find()`는 가상 필드를 다른 필드와 거의 같게 취급함
- 가상 필드 값은 결과셋에서 모델 키 아래에 위치함

```php
$results = $this->User->find('first');

// results contains the following
array(
    'User' => array(
        'first_name' => 'Mark',
        'last_name' => 'Story',
        'name' => 'Mark Story',
        //more fields.
    )
);
```

#### 페이지네이션과 가상 필드

- find 시 가상 필드가 일반 필드처럼 동작하므로 `Controller::paginate()`에서도 가상 필드로 정렬할 수 있음

### 가상 필드와 모델 별칭

- 이름과 다른 별칭으로 모델을 사용할 때 문제가 생길 수 있음
  - virtualFields는 바인딩된 별칭을 반영하도록 갱신되지 않기 때문임
- 여러 별칭을 갖는 모델에서 virtualFields를 쓸 때는 모델 생성자에서 정의하는 것이 좋음

```php
public function __construct($id = false, $table = null, $ds = null) {
    parent::__construct($id, $table, $ds);
    $this->virtualFields['name'] = sprintf(
        'CONCAT(%s.first_name, " ", %s.last_name)', $this->alias, $this->alias
    );
}
```

- 이렇게 하면 모델에 어떤 별칭을 주든 virtualFields가 동작함

### JOIN을 사용한 컨트롤러 페이지네이션과 가상 필드

- hasMany 연관의 카운터를 가상 필드로 만들어 정렬에 사용하는 예
- 템플릿의 정렬 링크

```php
// Create a sort link for a virtual field
$this->Paginator->sort('ProductsItems.Total','Items Total');
```

- 컨트롤러의 페이지네이션 설정

```php
$this->Products->recursive = -1;

// Products hasMany associations ProductsItems
$this->Products->ProductsItems->virtualFields['Total'] = 'count(ProductsItems.products_id)';

// Where ORM
$where = array(
    'fields' => array(
        'Products.*',
        'count(ProductsItems.products_id) AS ProductsItems__Total',
    ),
    'joins' => array(
        array(
            'table' => 'products_items',
            'alias' => 'ProductsItems',
            'type' => 'LEFT',
            'conditions' => array(
                'ProductsItems.products_id = Products.id',
            )
        )
    ),
    'group' => 'ProductsItems.products_id'
);

// Set conditions Paginator
$this->paginate = $where;

// Get data
$data = $this->Paginator->paginate();
```

- 반환 예: 각 원소가 `[Products] => array(id, description, ...)`와 `[ProductsItems] => array('Total' => 25)`를 가짐

### SQL 쿼리에서의 가상 필드

- 직접 SQL 쿼리에서 함수를 쓰면 결과가 모델 데이터와 같은 배열에 담기지 않음

```php
$this->Timelog->query(
    "SELECT
        project_id, SUM(id) as TotalHours
    FROM
        timelogs
    AS
        Timelog
    GROUP BY
        project_id;"
);
```

- 결과: `[Timelog] => array('project_id' => 1234)`와 별도의 `[0] => array('TotalHours' => 25.5)`로 나뉘어 반환됨

- TotalHours를 Timelog 배열에 묶으려면 집계 컬럼용 가상 필드를 지정함
  - 모델에 영구 선언하지 않고 실행 중에 추가 가능함
  - 다른 쿼리가 이 가상 필드를 사용할 경우를 대비해 기본값 `0`을 줌 → 그 경우 TotalHours 컬럼에 `0`이 반환됨

```php
$this->Timelog->virtualFields['TotalHours'] = 0;
```

- 가상 필드 추가와 함께 컬럼 별칭을 `MyModel__MyField` 형식으로 지정해야 함

```php
$this->Timelog->query(
    "SELECT
        project_id, SUM(id) as Timelog__TotalHours
    FROM
        timelogs
    AS
        Timelog
    GROUP BY
        project_id;"
);
```

- 다시 실행하면 `[Timelog] => array('project_id' => 1234, 'TotalHours' => 25.5)`로 묶여 반환됨

### virtualFields의 제약

- 연관 모델의 `virtualFields`는 conditions, order, fields 배열에서 사용할 수 없음
  - 대체로 SQL 에러가 발생함 → ORM이 해당 필드를 치환하지 않기 때문임
  - 연관 모델이 어느 깊이에 있을지 추정하기 어렵기 때문임
- 일반적인 우회 방법: 필요할 때 실행 중에 한 모델의 `virtualFields`를 다른 모델로 복사함

```php
$this->virtualFields['name'] = $this->Author->virtualFields['name'];
```

```php
$this->virtualFields += $this->Author->virtualFields;
```

## 연관관계: 모델 연결하기 (Associations: Linking Models Together)

> 원문: https://book.cakephp.org/2/en/models/associations-linking-models-together.html

### 개요

- 모델이 제공하는 관계형 매핑을 연결하는 기능으로, CakePHP의 가장 강력한 기능 중 하나임
- 모델 간 연결은 association(연관관계)으로 처리함
- 예: 레시피 DB에서 레시피는 여러 리뷰를 갖고, 리뷰는 한 명의 작성자를 갖고, 작성자는 여러 레시피를 가짐
- 데이터는 여러 소스에서 올 수 있지만 웹 애플리케이션에서 가장 흔한 저장소는 관계형 DB이므로 이 섹션은 주로 그 맥락에서 설명함
- 플러그인 모델과의 연관관계는 [Plugin Models](https://book.cakephp.org/2/en/plugins/how-to-create-plugins.html#plugin-models) 참고

### 관계 타입

- 네 가지 연관관계 타입: hasOne, hasMany, belongsTo, hasAndBelongsToMany(HABTM)

| 관계 | 연관관계 타입 | 예 |
|----|----|----|
| 1:1 | hasOne | 사용자는 하나의 프로필을 가짐 |
| 1:N | hasMany | 사용자는 여러 레시피를 가질 수 있음 |
| N:1 | belongsTo | 여러 레시피가 한 사용자에 속함 |
| N:M | hasAndBelongsToMany | 레시피는 여러 재료를 갖고, 재료도 여러 레시피에 속함 |

- 방향 구분 규칙
  - 모델의 테이블에 외래 키(`other_model_id`)가 있으면 그 모델의 관계 타입은 **항상** Model **belongsTo** OtherModel임

### 연관관계 정의 방식

- 연관관계 이름과 같은 클래스 변수를 만들어 정의함
- 값은 단순한 문자열일 수도, 상세 설정을 담은 다차원 배열일 수도 있음

```php
class User extends AppModel {
    public $hasOne = 'Profile';
    public $hasMany = array(
        'Recipe' => array(
            'className' => 'Recipe',
            'conditions' => array('Recipe.approved' => '1'),
            'order' => 'Recipe.created DESC'
        )
    );
}
```

### 별칭 (Alias)

- 위 예에서 첫 번째 'Recipe'는 별칭(Alias)임
  - 관계의 식별자이며 원하는 이름으로 지정 가능함
  - 보통 참조하는 클래스와 같은 이름을 씀
- **모델별 별칭은 앱 전체에서 고유해야 함**
- 올바른 예

```php
class User extends AppModel {
    public $hasMany = array(
        'MyRecipe' => array(
            'className' => 'Recipe',
        )
    );
    public $hasAndBelongsToMany = array(
        'MemberOf' => array(
            'className' => 'Group',
        )
    );
}

class Group extends AppModel {
    public $hasMany = array(
        'MyRecipe' => array(
            'className' => 'Recipe',
        )
    );
    public $hasAndBelongsToMany = array(
        'Member' => array(
            'className' => 'User',
        )
    );
}
```

- 모든 상황에서 잘 동작하지는 않는 예
  - 위 코드에서 User의 HABTM 별칭을 `'MemberOf'` 대신 `'Member'`(className `Group`)로 지정한 경우

- 이유: HABTM에서 별칭 'Member'가 User(Group 안)와 Group(User 안)을 모두 가리킴
  - 모델 간 고유하지 않은 별칭은 예상치 못한 동작을 일으킬 수 있음

### 연관 모델 접근

- CakePHP가 연관 모델 객체 간 링크를 자동 생성함
- `User` 모델 안에서 `Recipe` 모델 접근

```php
$this->Recipe->someFunction();
```

- 컨트롤러에서는 연관관계를 따라 접근

```php
$this->User->Recipe->someFunction();
```

- 참고: 연관관계는 "단방향"으로 정의됨
  - User hasMany Recipe를 정의해도 Recipe 모델에는 영향이 없음
  - Recipe 모델에서 User에 접근하려면 Recipe belongsTo User를 따로 정의해야 함

### hasOne

- 예: User 모델이 Profile 모델과 hasOne 관계
- 한 테이블이 다른 테이블의 레코드를 가리키는 외래 키를 가져야 함
  - 여기서는 profiles 테이블에 `user_id` 필드가 있음
- **hasOne: *다른* 모델이 외래 키를 가짐**

| 관계 | 스키마 |
|----------------------|-------------------|
| Apple hasOne Banana  | bananas.apple_id  |
| User hasOne Profile  | profiles.user_id  |
| Doctor hasOne Mentor | mentors.doctor_id |

- 참고: CakePHP 컨벤션을 반드시 따를 필요는 없음
  - 연관관계 정의에서 foreignKey를 쉽게 오버라이드할 수 있음
  - 그래도 컨벤션을 따르면 반복이 줄고 읽기, 유지보수가 쉬워짐

- User 모델 파일은 `/app/Model/User.php`
  - `$hasOne` 프로퍼티를 추가함
  - `/app/Model/Profile.php`에 Profile 모델이 있어야 연관관계가 동작함

```php
class User extends AppModel {
    public $hasOne = 'Profile';
}
```

- 정의 방법은 두 가지
  - 가장 간단한 방법: 연관 모델 클래스명을 문자열로 지정 (위 예)
  - 더 세밀한 제어: 배열 문법 (예: 특정 레코드로 제한)

```php
class User extends AppModel {
    public $hasOne = array(
        'Profile' => array(
            'className' => 'Profile',
            'conditions' => array('Profile.published' => '1'),
            'dependent' => true
        )
    );
}
```

#### hasOne 배열 키

- **className**: 현재 모델과 연관되는 모델의 클래스명
  - 'User hasOne Profile'이면 `'Profile'`
- **foreignKey**: 다른 모델에 있는 외래 키 이름
  - 여러 hasOne 관계를 정의할 때 특히 유용함
  - 기본값: 현재 모델명의 단수형 underscore + `_id` → 위 예에서는 `user_id`
  - 다른 모델이 기본 키로 `id`가 아닌 이름을 쓰면 그 모델 클래스(위 예에서는 Profile)의 `$primaryKey` 프로퍼티로 지정해야 함 → 아니면 cascade 삭제가 동작하지 않음
- **conditions**: find() 호환 조건 배열 또는 SQL 문자열
  - 예: `array('Profile.approved' => true)`
- **fields**: 연관 모델 데이터를 가져올 때 조회할 필드 목록. 기본은 전체 필드
- **order**: find() 호환 order 절 배열 또는 SQL 문자열
  - 예: `array('Profile.last_name' => 'ASC')`
- **dependent**: `true`이고 모델의 `delete()`가 cascade 파라미터 `true`로 호출되면 연관 모델 레코드도 삭제됨
  - 위 예에서는 User를 삭제하면 연관된 Profile도 삭제됨

- 정의 후 User 모델의 find는 관련 Profile 레코드가 있으면 함께 가져옴
  - 결과: `[User] => array(id, name, created)`, `[Profile] => array(id, user_id, skill, created)`

### belongsTo

- Profile 모델에 belongsTo를 정의해 관련 User 데이터에 접근함
- hasOne, hasMany를 반대 방향에서 보는 자연스러운 보완 관계임
- **belongsTo: *현재* 모델이 외래 키를 가짐**

| 관계 | 스키마 |
|-------------------------|-------------------|
| Banana belongsTo Apple  | bananas.apple_id  |
| Profile belongsTo User  | profiles.user_id  |
| Mentor belongsTo Doctor | mentors.doctor_id |

- 팁: 모델(테이블)이 외래 키를 가지면 그 모델은 다른 모델에 belongsTo임

- 문자열 문법 (`/app/Model/Profile.php`)

```php
class Profile extends AppModel {
    public $belongsTo = 'User';
}
```

- 배열 문법

```php
class Profile extends AppModel {
    public $belongsTo = array(
        'User' => array(
            'className' => 'User',
            'foreignKey' => 'user_id'
        )
    );
}
```

#### belongsTo 배열 키

- **className**: 연관 모델의 클래스명
  - 'Profile belongsTo User'이면 `'User'`
- **foreignKey**: 현재 모델에 있는 외래 키 이름
  - 여러 belongsTo 관계를 정의할 때 유용함
  - 기본값: 다른 모델명의 단수형 underscore + `_id`
- **conditions**: find() 호환 조건 배열 또는 SQL 문자열
  - 예: `array('User.active' => true)`
- **type**: SQL 쿼리에서 사용할 join 타입
  - 기본값 `'LEFT'` → 모든 상황에 맞지는 않음
  - 메인 모델과 연관 모델이 모두 있거나 아예 없는 결과를 원할 때(조건과 함께) `'INNER'`가 유용함
- **fields**: 조회할 필드 목록. 기본은 전체 필드
- **order**: find() 호환 order 절 배열 또는 SQL 문자열
  - 예: `array('User.username' => 'ASC')`
- **counterCache**: `true`면 `save()`, `delete()` 시 연관 모델의 외부 테이블에 있는 `[singular_model_name]_count` 필드를 자동 증감함
  - 문자열이면 사용할 필드명
  - 카운터 필드 값은 관련 행의 개수를 나타냄
  - 배열로 여러 counter cache 지정 가능 → 아래 "Multiple counterCache" 참고
- **counterScope**: counter cache 필드 갱신에 사용할 선택 조건 배열

- 정의 후 Profile 모델의 find는 관련 User 레코드가 있으면 함께 가져옴
  - 결과: `[Profile] => array(id, user_id, skill, created)`, `[User] => array(id, name, created)`

#### counterCache - count() 캐싱

- 관련 데이터의 개수를 캐시하는 기능
- `find('count')`로 직접 세는 대신, 모델이 연관된 `$hasMany` 모델의 추가/삭제를 추적해 부모 모델 테이블의 정수 필드를 증감함
- 필드 이름: 단수형 모델명 + 밑줄 + "count"

```text
my_model_count
```

- 예: `ImageComment` 모델과 `Image` 모델이 있으면 `images` 테이블에 INT 필드 `image_comment_count` 추가

| 모델 | 연관 모델 | 예 |
|-----------|------------------|---------------------------------------|
| User      | Image            | users.image_count                     |
| Image     | ImageComment     | images.image_comment_count            |
| BlogEntry | BlogEntryComment | blog_entries.blog_entry_comment_count |

- 카운터 필드를 추가한 뒤 연관관계에 `counterCache` 키를 `true`로 설정해 활성화함

```php
class ImageComment extends AppModel {
    public $belongsTo = array(
        'Image' => array(
            'counterCache' => true,
        )
    );
}
```

- 이후 `Image`에 연관된 `ImageComment`를 추가/삭제할 때마다 `image_comment_count`가 자동 조정됨

#### counterScope

- 카운터 값을 언제 갱신할지(또는 하지 않을지) 알려주는 간단한 조건 지정

```php
class ImageComment extends AppModel {
    public $belongsTo = array(
        'Image' => array(
            'counterCache' => 'active_comment_count', //custom field name
            // only count if "ImageComment" is active = 1
            'counterScope' => array(
              'ImageComment.active' => 1
            )
        )
    );
}
```

#### Multiple counterCache

- 2.0부터 하나의 모델 관계에 여러 `counterCache`를 지원함
- 각 `counterCache`마다 `counterScope`를 정의할 수 있음
- 예: `User`와 `Message` 모델에서 사용자별 읽은/안 읽은 메시지 수를 세는 경우

| 모델 | 필드 | 설명 |
|---------|-----------------------|-------------------------------------------|
| User    | users.messages_read   | 읽은 `Message` 수                          |
| User    | users.messages_unread | 안 읽은 `Message` 수                       |
| Message | messages.is_read      | `Message`를 읽었는지 여부                  |

```php
class Message extends AppModel {
    public $belongsTo = array(
        'User' => array(
            'counterCache' => array(
                'messages_read' => array('Message.is_read' => 1),
                'messages_unread' => array('Message.is_read' => 0)
            )
        )
    );
}
```

### hasMany

- "User hasMany Comment" 연관 정의
  - User 레코드를 가져올 때 사용자의 댓글도 가져옴
- **hasMany: *다른* 모델이 외래 키를 가짐**

| 관계 | 스키마 |
|------------------------|-------------------|
| User hasMany Comment   | Comment.user_id   |
| Cake hasMany Virtue    | Virtue.cake_id    |
| Product hasMany Option | Option.product_id |

- 문자열 문법 (`/app/Model/User.php`)

```php
class User extends AppModel {
    public $hasMany = 'Comment';
}
```

- 배열 문법

```php
class User extends AppModel {
    public $hasMany = array(
        'Comment' => array(
            'className' => 'Comment',
            'foreignKey' => 'user_id',
            'conditions' => array('Comment.status' => '1'),
            'order' => 'Comment.created DESC',
            'limit' => '5',
            'dependent' => true
        )
    );
}
```

#### hasMany 배열 키

- **className**: 연관 모델의 클래스명
  - 'User hasMany Comment'이면 `'Comment'`
- **foreignKey**: 다른 모델에 있는 외래 키 이름
  - 여러 hasMany 관계를 정의할 때 유용함
  - 기본값: 현재 모델명의 단수형 underscore + `_id`
- **conditions**: find() 호환 조건 배열 또는 SQL 문자열
  - 예: `array('Comment.visible' => true)`
- **order**: find() 호환 order 절 배열 또는 SQL 문자열
  - 예: `array('Profile.last_name' => 'ASC')`
- **limit**: 반환할 연관 행의 최대 개수
- **offset**: 가져와 연결하기 전에 건너뛸 연관 행 수 (현재 조건과 정렬 기준)
- **dependent**: `true`면 재귀적 모델 삭제가 가능함
  - 이 예에서는 User 레코드가 삭제되면 연관 Comment 레코드도 삭제됨
- **exclusive**: `true`면 재귀 삭제 시 각 엔티티를 따로 삭제하지 않고 `deleteAll()` 한 번으로 삭제함
  - 성능이 크게 향상되지만 모든 상황에 적합하지는 않음
- **finderQuery**: 연관 모델 레코드를 가져올 때 쓸 완전한 SQL 쿼리
  - 고도로 커스터마이즈된 결과가 필요할 때 사용함
  - 연관 모델 ID 참조가 필요하면 특수 마커 `{$__cakeID__$}` 사용
  - 예: Apple hasMany Orange이면 `SELECT Orange.* from oranges as Orange WHERE Orange.apple_id = {$__cakeID__$};`

- 정의 후 User 모델의 find는 관련 Comment 레코드가 있으면 함께 가져옴
  - 결과: `[User] => array(...)`, `[Comment] => array([0] => array(id, user_id, title, body, created), [1] => ...)`
  - hasMany 연관 데이터는 숫자 인덱스 배열로 담김

- 양방향으로 데이터를 가져오려면 Comment belongsTo User도 정의해야 함
  - 위 설정은 User에서 Comment 데이터를 가져오는 것만 가능하게 함
  - Comment 모델에 belongsTo User를 추가해야 Comment에서 User 데이터를 가져올 수 있음

### hasAndBelongsToMany (HABTM)

- 두 모델을 여러 방식으로 반복해서 여러 번 연결해야 할 때 사용함
- hasMany와의 핵심 차이: HABTM의 모델 간 링크는 배타적이지 않음
  - 예: Recipe와 Ingredient를 HABTM으로 연결
    - 할머니의 스파게티 레시피에 토마토를 써도 재료가 "소진"되지 않음 → 샐러드 레시피에도 사용 가능함
  - hasMany는 배타적임
    - User hasMany Comments이면 하나의 댓글은 특정 사용자 한 명에게만 연결됨

#### 조인 테이블

- HABTM을 처리할 별도 테이블이 DB에 필요함
- 테이블 이름 규칙
  - 관련된 두 모델의 이름을 알파벳 순으로, 밑줄(`_`)로 구분해 포함함
- 내용
  - 관련 모델의 기본 키를 가리키는 외래 키 필드 두 개(정수형)
  - 문제를 피하려면 두 필드로 복합 기본 키를 정의하지 말 것
  - 고유 인덱스가 필요하면 별도로 정의 가능함
  - 테이블에 추가 정보를 넣거나 'with' 모델을 쓸 계획이면 별도 기본 키 필드(컨벤션상 `id`)를 추가해야 함
- **HABTM은 두 *모델* 이름을 모두 포함하는 별도 조인 테이블이 필요함**

| 관계 | HABTM 테이블 필드 |
|----|----|
| Recipe HABTM Ingredient | **ingredients_recipes**.id, **ingredients_recipes**.ingredient_id, **ingredients_recipes**.recipe_id |
| Cake HABTM Fan | **cakes_fans**.id, **cakes_fans**.cake_id, **cakes_fans**.fan_id |
| Foo HABTM Bar | **bars_foos**.id, **bars_foos**.foo_id, **bars_foos**.bar_id |

- 참고: 테이블 이름은 컨벤션상 알파벳 순이며, 연관관계 정의에서 커스텀 테이블명 지정 가능함
- **cakes**, **recipes** 테이블의 기본 키는 컨벤션대로 "id" 필드여야 함
  - 다르면 모델의 `primaryKey` 속성으로 변경해야 함

#### HABTM 정의

```php
class Recipe extends AppModel {
    public $hasAndBelongsToMany = array(
        'Ingredient' =>
            array(
                'className' => 'Ingredient',
                'joinTable' => 'ingredients_recipes',
                'foreignKey' => 'recipe_id',
                'associationForeignKey' => 'ingredient_id',
                'unique' => true,
                'conditions' => '',
                'fields' => '',
                'order' => '',
                'limit' => '',
                'offset' => '',
                'finderQuery' => '',
                'with' => ''
            )
    );
}
```

#### HABTM 배열 키

- **className**: 연관 모델의 클래스명
  - 'Recipe HABTM Ingredient'이면 `'Ingredient'`
- **joinTable**: 이 연관에 쓰이는 조인 테이블 이름
  - 현재 테이블이 HABTM 조인 테이블 명명 규칙을 따르지 않을 때 지정함
- **with**: 조인 테이블의 모델 이름
  - 기본적으로 CakePHP가 모델을 자동 생성함 → 위 예에서는 `IngredientsRecipe`
  - 이 키로 기본 이름을 오버라이드할 수 있음
  - 조인 테이블 모델은 일반 모델처럼 조인 테이블에 직접 접근하는 데 사용 가능함
  - 해당 이름의 모델 클래스와 파일을 만들면 조인 테이블 검색에 커스텀 동작(추가 정보/컬럼 등)을 넣을 수 있음
- **foreignKey**: 현재 모델에 있는 외래 키 이름
  - 여러 HABTM 관계를 정의할 때 유용함
  - 기본값: 현재 모델명의 단수형 underscore + `_id`
- **associationForeignKey**: 다른 모델의 외래 키 이름
  - 여러 HABTM 관계를 정의할 때 유용함
  - 기본값: 다른 모델명의 단수형 underscore + `_id`
- **unique**: boolean 또는 문자열 `keepExisting`
  - `true`(기본값): 새 관계 레코드를 넣기 전에 외래 키 테이블의 기존 관계 레코드를 먼저 삭제함
    - 업데이트 시 기존 연관도 다시 넘겨야 함
  - `false`: 지정한 새 관계 레코드를 삽입하고 기존 레코드는 그대로 둠
    - 중복 관계 레코드가 생길 수 있음
  - `keepExisting`: `true`와 비슷하지만, 추가할 레코드 중 기존 관계 레코드와 중복되는 것이 있으면 기존 레코드를 삭제하지 않고 중복은 무시함
    - 조인 테이블에 유지해야 할 추가 데이터가 있을 때 유용함
    - 2.1에서 추가됨 (2.5.2에서 사용 가능)
- **conditions**: find() 호환 조건 배열 또는 SQL 문자열
  - 연관 테이블에 조건이 있으면 'with' 모델을 사용하고 그 모델에 필요한 belongsTo 연관을 정의해야 함
- **fields**: 조회할 필드 목록. 기본은 전체 필드
- **order**: find() 호환 order 절 배열 또는 SQL 문자열
- **limit**: 반환할 연관 행의 최대 개수
- **offset**: 가져와 연결하기 전에 건너뛸 연관 행 수
- **finderQuery**: 연관 모델 레코드를 가져올 때 쓸 완전한 SQL 쿼리
  - 고도로 커스터마이즈된 결과가 필요할 때 사용함

- 정의 후 Recipe 모델의 find는 관련 Ingredient 레코드가 있으면 함께 가져옴
  - 결과: `[Recipe] => array(id, name, created, user_id)`, `[Ingredient] => array([0] => array(id, name), [1] => ..., [2] => ...)`

- Ingredient 모델에서 Recipe 데이터를 가져오려면 Ingredient 모델에도 HABTM 연관을 정의해야 함
- 참고: HABTM 데이터는 완전한 집합으로 취급됨
  - 새 연관 데이터를 추가할 때마다 DB의 연관 행 전체가 삭제되고 다시 생성됨
  - 저장 시 항상 전체 데이터 집합을 넘겨야 함
  - HABTM 대안은 아래 "hasMany through" 참고
- 팁: HABTM 객체 저장은 [Saving HABTM](https://book.cakephp.org/2/en/models/saving-your-data.html#saving-habtm) 참고

### hasMany through (조인 모델)

- 다대다 연관에 추가 데이터를 저장하고 싶을 때가 있음
- 예

```text
Student hasAndBelongsToMany Course
Course hasAndBelongsToMany Student
```

- 학생은 여러 과목을 듣고, 과목은 여러 학생이 들음 → 단순 다대다 연관이며 다음 테이블이 필요함

```text
id | student_id | course_id
```

- 학생의 출석 일수와 최종 성적도 저장하려면 다음 테이블이 필요함

```text
id | student_id | course_id | days_attended | grade
```

- 문제: hasAndBelongsToMany는 저장 시 연관을 먼저 삭제하므로 이 시나리오를 지원하지 않음
  - 새 insert에서 다시 채워지지 않는 추가 컬럼 데이터가 사라짐
- 2.1에서 변경됨
  - `unique`를 `keepExisting`으로 설정하면 저장 시 추가 데이터 손실을 피할 수 있음
- 해결 방법: **join model**, 즉 **hasMany through** 연관 사용
  - 연관 자체를 하나의 모델로 만듦 → 예: CourseMembership 모델

```php
// Student.php
class Student extends AppModel {
    public $hasMany = array(
        'CourseMembership'
    );
}

// Course.php

class Course extends AppModel {
    public $hasMany = array(
        'CourseMembership'
    );
}

// CourseMembership.php

class CourseMembership extends AppModel {
    public $belongsTo = array(
        'Student', 'Course'
    );
}
```

- CourseMembership 조인 모델은 특정 학생의 과목 참여를 고유하게 식별하며 추가 메타 정보도 가짐
- CakePHP는 내장 hasMany, belongsTo 연관과 saveAll 기능으로 조인 모델을 쉽게 쓸 수 있게 함

### 실행 중에 연관관계 생성/제거하기

- 모델 연관관계를 동적으로 만들고 없애야 하는 경우가 있음
  - 모든 연관이 첫 번째 recursion 레벨에 있지만 가져오는 연관 데이터 양을 줄이고 싶을 때
  - 연관 데이터를 정렬/필터링하기 위해 연관 정의 방식을 바꾸고 싶을 때
- `bindModel()`, `unbindModel()` 메서드로 처리함
  - 매우 유용한 "Containable" behavior도 있음 → 내장 behavior 문서 참고
- 예제 모델

```php
class Leader extends AppModel {
    public $hasMany = array(
        'Follower' => array(
            'className' => 'Follower',
            'order' => 'Follower.rank'
        )
    );
}

class Follower extends AppModel {
    public $name = 'Follower';
}
```

#### unbindModel()

- LeadersController에서 Leader hasMany Follower 연관을 제거하는 예

```php
public function some_action() {
    // This fetches Leaders, and their associated Followers
    $this->Leader->find('all');

    // Let's remove the hasMany...
    $this->Leader->unbindModel(
        array('hasMany' => array('Follower'))
    );

    // Now using a find function will return
    // Leaders, with no Followers
    $this->Leader->find('all');

    // NOTE: unbindModel only affects the very next
    // find function. An additional find call will use
    // the configured association information.

    // We've already used find('all') after unbindModel(),
    // so this will fetch Leaders with associated
    // Followers once again...
    $this->Leader->find('all');
}
```

- 참고
  - bindModel()/unbindModel()로 추가/제거한 연관은 *다음* find 연산에만 적용됨
  - 두 번째 파라미터를 `false`로 주면 요청이 끝날 때까지 유지됨
- 기본 사용 패턴

```php
$this->Model->unbindModel(
    array('associationType' => array('associatedModelClassName'))
);
```

#### bindModel()

- Leader에 Principle 연관을 실행 중에 추가하는 예
  - Principle 모델 파일에는 `public $name`만 있음
  - 다음 find 연산에만 적용됨

```php
public function another_action() {
    // There is no Leader hasMany Principles in
    // the leader.php model file, so a find here
    // only fetches Leaders.
    $this->Leader->find('all');

    // Let's use bindModel() to add a new association
    // to the Leader model:
    $this->Leader->bindModel(
        array('hasMany' => array(
                'Principle' => array(
                    'className' => 'Principle'
                )
            )
        )
    );

    // If we need keep this association after model reset
    // we will pass a second boolean parameter like this:
    $this->Leader->bindModel(
        array('hasMany' => array(
                'Principle' => array(
                    'className' => 'Principle'
                )
            )
        ),
        false
    );

    // Now that we're associated correctly,
    // we can use a single find function to fetch
    // Leaders with their associated principles:
    $this->Leader->find('all');
}
```

- 기본 사용법: 일반 연관 배열을, 만들려는 연관 타입 이름을 키로 하는 배열로 감쌈

```php
$this->Model->bindModel(
    array('associationName' => array(
            'associatedModelClassName' => array(
                // normal association keys go here...
            )
        )
    )
);
```

- 새로 바인딩되는 모델은 모델 파일에 연관 정의가 필요 없지만, 새 연관이 제대로 동작하려면 테이블 키가 올바르게 구성되어 있어야 함

### 같은 모델에 대한 여러 관계

- 한 모델이 다른 모델과 둘 이상의 관계를 갖는 경우
  - 예: Message 모델이 User 모델과 두 관계를 가짐 → 보낸 사람, 받는 사람
  - messages 테이블에 `user_id`와 `recipient_id` 필드가 있음

```php
class Message extends AppModel {
    public $belongsTo = array(
        'Sender' => array(
            'className' => 'User',
            'foreignKey' => 'user_id'
        ),
        'Recipient' => array(
            'className' => 'User',
            'foreignKey' => 'recipient_id'
        )
    );
}
```

- Recipient는 User 모델의 별칭임
- User 모델 쪽

```php
class User extends AppModel {
    public $hasMany = array(
        'MessageSent' => array(
            'className' => 'Message',
            'foreignKey' => 'user_id'
        ),
        'MessageReceived' => array(
            'className' => 'Message',
            'foreignKey' => 'recipient_id'
        )
    );
}
```

- 자기 참조(self association)도 가능함

```php
class Post extends AppModel {

    public $belongsTo = array(
        'Parent' => array(
            'className' => 'Post',
            'foreignKey' => 'parent_id'
        )
    );

    public $hasMany = array(
        'Children' => array(
            'className' => 'Post',
            'foreignKey' => 'parent_id'
        )
    );
}
```

- **연관 레코드의 중첩 배열 가져오기**
  - 테이블에 `parent_id` 필드가 있으면 연관 설정 없이 `find('threaded')`로 단일 쿼리에 중첩 배열을 가져올 수 있음

### 테이블 조인 (Joining tables)

- SQL에서는 JOIN 문으로 관련 테이블을 결합함
  - 여러 테이블에 걸친 복잡한 검색이 가능함 (예: 여러 태그로 글 검색)
- CakePHP에서 belongsTo, hasOne 연관은 자동으로 join을 수행함
  - 관련 모델 데이터를 기준으로 조회하는 쿼리를 바로 작성할 수 있음
- hasMany, hasAndBelongsToMany는 그렇지 않음
  - 이때 강제 join 사용 → 필요한 join만 정의해 원하는 결과를 얻음
- 참고: 동작하려면 recursion을 -1로 설정해야 함
  - `$this->Channel->recursive = -1;`
- `Model::find()`의 `$options` 배열에 `'joins'` 키를 추가함

```php
$options['joins'] = array(
    array('table' => 'channels',
        'alias' => 'Channel',
        'type' => 'LEFT',
        'conditions' => array(
            'Channel.id = Item.channel_id',
        )
    )
);

$Item->find('all', $options);
```

- 참고: 'joins' 배열은 키가 없는(숫자 인덱스) 배열임
- 위 예에서 Item 모델이 channels 테이블과 LEFT JOIN됨
  - 테이블 별칭을 모델명으로 지정하면 결과가 CakePHP 데이터 구조를 따름
- join 정의 키
  - **table**: join할 테이블
  - **alias**: 테이블 별칭. 테이블과 연관된 모델명이 가장 좋음
  - **type**: join 타입 → inner, left, right
  - **conditions**: join 조건

#### 관련 모델 필드로 조건 추가

```php
$options['joins'] = array(
    array('table' => 'channels',
        'alias' => 'Channel',
        'type' => 'LEFT',
        'conditions' => array(
            'Channel.id = Item.channel_id',
        )
    )
);

$options['conditions'] = array(
    'Channel.private' => 1
);

$privateItems = $Item->find('all', $options);
```

#### HABTM에서 여러 join

- 예: Book hasAndBelongsToMany Tag, 조인 테이블은 books_tags
  - books → books_tags → tags 순으로 join

```php
$options['joins'] = array(
    array('table' => 'books_tags',
        'alias' => 'BooksTag',
        'type' => 'inner',
        'conditions' => array(
            'Book.id = BooksTag.book_id'
        )
    ),
    array('table' => 'tags',
        'alias' => 'Tag',
        'type' => 'inner',
        'conditions' => array(
            'BooksTag.tag_id = Tag.id'
        )
    )
);

$options['conditions'] = array(
    'Tag.tag' => 'Novel'
);

$books = $Book->find('all', $options);
```

- joins는 CakePHP가 연관을 처리하고 데이터를 가져오는 방식에 최대한의 유연성을 줌
- 대부분의 경우 다른 도구로 같은 결과를 얻을 수 있음
  - 연관관계를 올바르게 정의하기
  - 실행 중에 모델 바인딩하기
  - Containable behavior 사용하기
- 앞서 설명한 연관 기법들과 함께 쓰면 일부 경우 잘못된 SQL이 생성될 수 있으므로 주의해서 사용해야 함
