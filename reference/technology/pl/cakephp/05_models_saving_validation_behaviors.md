# CakePHP 2.x 모델: 저장, 검증, 콜백, 비헤이비어

## 데이터 저장 (Saving Your Data)

> 원문: https://book.cakephp.org/2/en/models/saving-your-data.html

### 기본 형식

- 저장할 데이터는 모델의 `save()`에 다음 형식으로 전달함

```text
Array
(
    [ModelName] => Array
    (
        [fieldname1] => 'value'
        [fieldname2] => 'value'
    )
)
```

- `FormHelper`와 모델 find 메서드가 모두 이 형식으로 데이터를 만들어 주므로 대부분 직접 신경 쓸 필요 없음
- `FormHelper`를 쓰면 데이터가 `$this->request->data`에 바로 들어옴

```php
public function edit($id) {
    // Has any form data been POSTed?
    if ($this->request->is('post')) {
        // If the form data can be validated and saved...
        if ($this->Recipe->save($this->request->data)) {
            // Set a session flash message and redirect.
            $this->Session->setFlash('Recipe Saved!');
            return $this->redirect('/recipes');
        }
    }

    // If no form data, find the recipe to be edited
    // and hand it to the view.
    $this->set('recipe', $this->Recipe->findById($id));
}
```

- `save()` 호출 시 첫 번째 인자의 데이터가 먼저 검증됨
- 저장이 안 되면 검증 규칙 위반부터 의심 → `Model::$validationErrors` 출력으로 디버깅

```php
if ($this->Recipe->save($this->request->data)) {
    // handle the success.
}
debug($this->Recipe->validationErrors);
```

### Model::set($one, $two = null)

- 모델 내부 data 배열에 하나 또는 여러 필드를 설정함 → ActiveRecord 방식 사용 시 유용

```php
$this->Post->read(null, 1);
$this->Post->set('title', 'New title for the article');
$this->Post->save();
```

- 배열을 넘겨 여러 필드를 한 번에 설정 가능

```php
$this->Post->read(null, 1);
$this->Post->set(array(
    'title' => 'New title',
    'published' => false
));
$this->Post->save();
```

### Model::clear()

- 모델 상태를 초기화하고 저장되지 않은 데이터와 검증 오류를 지움
- (2.4+에서 추가) → 2.5.2에서 사용 가능

### Model::save(array $data = null, boolean $validate = true, array $fieldList = array())

- 두 번째 인자: 검증 생략 여부, 세 번째 인자: 저장할 필드 목록
- `fieldList` 사용 시 기본 키는 자동 포함됨
- 참고: `$fieldList` 없이(그리고 `SecurityComponent` 없이) 저장하면 악의적 사용자가 폼 데이터에 필드를 추가해 의도하지 않은 필드를 바꿀 수 있음

#### 대체 문법과 옵션

```php
save(array $data = null, array $params = array())
```

- `validate`: true/false로 검증 활성/비활성
- `fieldList`: 저장 허용 필드 배열
- `callbacks`: false면 콜백 비활성, `'before'`/`'after'`면 해당 콜백만 활성
- `counterCache`: counter cache 갱신 여부 (2.4+에서 추가)
- `atomic`: 트랜잭션 안에서 저장할지 여부 (2.6+에서 추가, 2.5.2에서는 사용 불가)
- 팁: `modified` 자동 갱신을 막으려면 `$data`에 `'modified' => false` 추가

#### 저장 후 ID, 생성/갱신 구분

- 저장 후 새 레코드 ID는 모델의 `$id` 속성에 있음

```php
$this->Ingredient->save($newData);
$newIngredientId = $this->Ingredient->id;
```

- `$Model->id`가 설정되어 있으면 갱신, 아니면 생성

```php
// Create: id isn't set or is null
$this->Recipe->create();
$this->Recipe->save($this->request->data);

// Update: id is set to a numerical value
$this->Recipe->id = 2;
$this->Recipe->save($this->request->data);
```

- 팁: 루프 안에서 save를 호출할 때는 `clear()`를 잊지 말 것
- data 배열에 기본 키를 넣어도 갱신이 됨

```php
$data = array('id' => 10, 'title' => 'My new title');
// This will update Recipe with id 10
$this->Recipe->save($data);
```

### Model::create(array $data = array())

- 새 정보 저장을 위해 모델 상태를 초기화함 → DB에 레코드를 만들지는 않음
- `Model::$id`를 비우고 `Model::$data`를 DB 필드 기본값으로 설정 (기본값이 없으면 빈 배열)
- `$data`를 넘기면 DB 기본값과 병합되어 `$this->data`에 들어감
- `false`/`null`을 넘기면 `Model::$data`는 빈 배열
- 팁: 새 행을 넣으려면 항상 `create()`를 먼저 호출할 것 → 콜백 등에서 일어난 이전 save와의 충돌 방지

### Model::saveField(string $fieldName, string $fieldValue, $validate = false)

- 필드 하나만 저장함. 호출 직전에 `$this->ModelName->id = $id` 설정
- `$fieldName`에는 모델명 없이 필드명만 넣음

```php
$this->Post->saveField('title', 'A New Title for a New Day');
```

- 경고: 이 메서드로는 `modified` 갱신을 막을 수 없음 → save() 사용
- 대체 문법 `saveField(string $fieldName, string $fieldValue, array $params = array())`
  - `$params`: `validate`, `callbacks`, `counterCache`(2.4+)

### Model::updateAll(array $fields, mixed $conditions)

- 여러 레코드를 한 번의 호출로 갱신함
- `$conditions`를 생략하거나 `true`면 전체 레코드 갱신

```php
$thisYear = date('Y-m-d H:i:s', strtotime('-1 year'));

$this->Baker->updateAll(
    array('Baker.approved' => true),
    array('Baker.created <=' => $thisYear)
);
```

- `$fields`는 SQL 표현식을 받음 → 리터럴은 `DboSource::value()`로 직접 quote 처리

```php
$db = $this->getDataSource();
$value = $db->value($value, 'string');
$this->updateAll(
    array('Baker.status' => $value),
    array('Baker.status' => 'old')
);
```

```php
$this->Ticket->updateAll(
    array('Ticket.status' => "'closed'"),
    array('Ticket.customer_id' => 453)
);
```

- 참고: modified 필드가 있어도 자동 갱신되지 않음 → 필요하면 배열에 직접 추가
- join을 지원하는 DB에서는 belongsTo 연관을 자동 join함 → 막으려면 일시적으로 unbind

### Model::saveMany(array $data = null, array $options = array())

- 같은 모델의 여러 행을 한 번에 저장함
- 옵션
  - `validate`: false(비활성) / true(레코드별 저장 전 검증) / `'first'`(저장 전에 *모든* 레코드 검증, 기본값)
  - `atomic`: true(기본값)면 단일 트랜잭션으로 저장 시도. 트랜잭션 미지원 DB/테이블이면 false
  - `fieldList`: `Model::save()`의 `$fieldList`와 동일
  - `deep`: true면 연관 데이터도 저장 (2.1+에서 추가)
  - `callbacks`, `counterCache`(2.4+)
- 데이터는 모델 키 없이 숫자 인덱스 배열로 전달 (모델 키를 포함한 형식도 허용)

```php
$data = array(
    array('title' => 'title 1'),
    array('title' => 'title 2'),
);
```

```php
$data = array(
    array('Article' => array('title' => 'title 1')),
    array('Article' => array('title' => 'title 2')),
);
```

- `deep` 사용 예

```php
$data = array(
    array(
        'Article' => array('title' => 'title 1'),
        'Assoc' => array('field' => 'value')
    ),
    array('Article' => array('title' => 'title 2')),
);
$Model->saveMany($data, array('deep' => true));
```

- 행에 기본 키를 넣으면 해당 행은 갱신됨

```php
$data = array(
    array(
        // This creates a new row
        'Article' => array('title' => 'New article')),
    array(
        // This updates an existing row
        'Article' => array('id' => 2, 'title' => 'title 2')),
);
```

### Model::saveAssociated(array $data = null, array $options = array())

- 여러 모델 연관을 한 번에 저장함
- 옵션: `validate`, `atomic`, `fieldList`, `counterCache`(2.4+)는 saveMany와 같음
  - `deep`: true면 직접 연관뿐 아니라 더 깊은 중첩 연관도 저장. 기본 false (2.1+에서 추가)
- hasOne / belongsTo 형식

```php
$data = array(
    'User' => array('username' => 'billy'),
    'Profile' => array('sex' => 'Male', 'occupation' => 'Programmer'),
);
```

- hasMany 형식

```php
$data = array(
    'Article' => array('title' => 'My first article'),
    'Comment' => array(
        array('body' => 'Comment 1', 'user_id' => 1),
        array('body' => 'Comment 2', 'user_id' => 12),
        array('body' => 'Comment 3', 'user_id' => 40),
    ),
);
```

- 2단계 이상 깊은 hasMany 형식

```php
$data = array(
    'User' => array('email' => 'john-doe@cakephp.org'),
    'Cart' => array(
        array(
            'payment_status_id' => 2,
            'total_cost' => 250,
            'CartItem' => array(
                array(
                    'cart_product_id' => 3,
                    'quantity' => 1,
                    'cost' => 100,
                ),
                array(
                    'cart_product_id' => 5,
                    'quantity' => 1,
                    'cost' => 150,
                )
            )
        )
    )
);
```

- 참고: 성공 시 메인 모델의 외래 키가 연관 모델의 id 필드(`$this->RelatedModel->id`)에 저장됨
- hasMany + 더 깊은 belongsTo(Comment belongsTo User)는 `deep` 필요

```php
$data = array(
    'Article' => array('title' => 'My first article'),
    'Comment' => array(
        array('body' => 'Comment 1', 'user_id' => 1),
        array(
            'body' => 'Save a new user as well',
            'User' => array('first' => 'mad', 'last' => 'coder')
        ),
    ),
);
```

```php
$Article->saveAssociated($data, array('deep' => true));
```

- 경고: `atomic`을 false로 두면 boolean이 아니라 배열을 반환함
- 여러 모델에 fieldList 지정 → 모델 alias를 키로, 필드 배열을 값으로 (데이터처럼 중첩하지 않음)

```php
$this->SomeModel->saveAll($data, array(
    'fieldList' => array(
        'SomeModel' => array('field_1'),
        'AssociatedModel' => array('field_2', 'field_3')
    )
));
```

- (2.1에서 변경) saveAll 계열이 여러 모델용 fieldList와 `deep` 옵션을 지원함

### Model::saveAll(array $data = null, array $options = array())

- `saveMany`와 `saveAssociated`의 래퍼
  - 숫자 인덱스 배열이면 `saveMany`, 그 외에는 `saveAssociated` 호출
- 하위 호환용 성격 → 상황에 맞게 `saveMany`/`saveAssociated`를 직접 쓰는 것을 권장

### 연관 모델 데이터 저장 (hasOne, hasMany, belongsTo)

- 연관 데이터는 항상 해당 모델로 저장함 (Post와 Comment를 저장하면 두 모델 모두 사용)
- 두 레코드가 모두 없으면 부모 모델부터 저장

```php
public function add() {
    if (!empty($this->request->data)) {
        // We can save the User data:
        // it should be in $this->request->data['User']

        $user = $this->User->save($this->request->data);

        // If the user was saved, Now we add this information to the data
        // and save the Profile.

        if (!empty($user)) {
            // The ID of the newly created user has been set
            // as $this->User->id.
            $this->request->data['Profile']['user_id'] = $this->User->id;

            // Because our User hasOne Profile, we can access
            // the Profile model through the User model:
            $this->User->Profile->save($this->request->data);
        }
    }
}
```

- 핵심은 키 처리 → 한 모델의 키를 다른 모델의 외래 키 필드에 넣음
  - `save()` 후 `$id` 속성을 쓰거나, POST된 폼의 hidden input에서 ID를 받음
- `saveAssociated()`는 여러 모델을 한 번에 검증·저장하고 트랜잭션을 지원함 → 하나라도 실패하면 나머지도 저장 안 됨
- 참고: MySQL 트랜잭션은 InnoDB 필요. MyISAM은 미지원

#### 예: Company hasMany Account

```php
echo $this->Form->create('Company', array('action' => 'add'));
echo $this->Form->input('Company.name', array('label' => 'Company name'));
echo $this->Form->input('Company.description');
echo $this->Form->input('Company.location');

echo $this->Form->input('Account.0.name', array('label' => 'Account name'));
echo $this->Form->input('Account.0.username');
echo $this->Form->input('Account.0.email');

echo $this->Form->end('Add');
```

- hasMany는 `Account.0.fieldName` 형식이 필요함, hasOne은 `ModelName.fieldName`

```php
public function add() {
    if (!empty($this->request->data)) {
        // Use the following to avoid validation errors:
        unset($this->Company->Account->validate['company_id']);
        $this->Company->saveAssociated($this->request->data);
    }
}
```

### hasMany through 데이터 저장

- 조인 테이블은 각 모델과 hasMany 관계로 연관됨
- 예: 학생(Student)의 강좌(Course) 출석 일수와 성적을 CourseMembership에 기록

```php
// Controller/CourseMembershipController.php
class CourseMembershipsController extends AppController {
    public $uses = array('CourseMembership');

    public function index() {
        $this->set(
             'courseMembershipsList',
             $this->CourseMembership->find('all')
         );
    }

    public function add() {
        if ($this->request->is('post')) {
            if ($this->CourseMembership->saveAssociated($this->request->data)) {
                return $this->redirect(array('action' => 'index'));
            }
        }
    }
}

// View/CourseMemberships/add.ctp

<?php echo $this->Form->create('CourseMembership'); ?>
    <?php echo $this->Form->input('Student.first_name'); ?>
    <?php echo $this->Form->input('Student.last_name'); ?>
    <?php echo $this->Form->input('Course.name'); ?>
    <?php echo $this->Form->input('CourseMembership.days_attended'); ?>
    <?php echo $this->Form->input('CourseMembership.grade'); ?>
    <button type="submit">Save</button>
<?php echo  $this->Form->end(); ?>
```

- 제출 데이터는 `Student`, `Course`, `CourseMembership` 키를 갖는 배열이 됨
- saveAssociated 한 번으로 셋 다 저장되고 Student, Course의 외래 키가 CourseMembership에 할당됨
- 기존 Student/Course를 나중에 연결하는 경우 → 폼에서 `Student.id`, `Course.id`를 입력받으면 saveAssociated가 해당 id를 CourseMembership에 넣어 줌

### 연관 모델 데이터 저장 (HABTM)

- Tag 모델의 `save()`에 넘기는 형식

```text
Array
(
    [Recipe] => Array
        (
            [id] => 42
        )
    [Tag] => Array
        (
            [name] => Italian
        )
)
```

- 같은 구조를 숫자 인덱스로 여러 개 묶어 `saveAll()`에 넘기면 각 tag가 생성되고 해당 recipe와 연결됨
- Post 하나에 기존 Tag 여러 개를 연결할 때는 id만 넘기되 한 번 더 중첩함 (원문 예에서 발췌, 실제로는 이런 원소 여러 개를 숫자 인덱스로 묶음)

```text
Array
(
    [0] => Array
        (
            [Post] => Array
                (
                    [title] => 'Saving HABTM arrays'
                )
            [Tag] => Array
                (
                    [Tag] => Array(1, 2, 5, 9)
                )
        )
)
```

- 위 배열을 `saveAll($data, array('deep' => true))`에 넘기면 posts_tags 조인 테이블이 채워짐

#### 폼으로 새 tag를 만들고 recipe에 연결

```php
<?php echo $this->Form->create('Tag'); ?>
    <?php echo $this->Form->input(
        'Recipe.id',
        array('type' => 'hidden', 'value' => $recipe_id)
    ); ?>
    <?php echo $this->Form->input('Tag.name'); ?>
<?php echo $this->Form->end('Add Tag'); ?>
```

```php
public function add() {
    // Save the association
    if ($this->Tag->save($this->request->data)) {
        // do something on success
    }
}
```

#### select로 연관 데이터 표시

- `find('list')` 결과를 뷰 변수로 넘기면 같은 이름 input이 `<select>`로 구성됨
- HABTM 다중 선택은 input 이름을 `ModelName` 규칙으로 지정

```php
// in the controller:
$this->set('tags', $this->Recipe->Tag->find('list'));

// in the view:
$this->Form->input('Tag');
```

#### Self HABTM

- `Project` HABTM `Project`를 그냥 추가하면 저장 시 문제 발생 → `className`은 모델명, 키는 alias로 지정

```php
class Project extends AppModel {
    public $hasAndBelongsToMany = array(
        'RelatedProject' => array(
            'className'              => 'Project',
            'foreignKey'             => 'projects_a_id',
            'associationForeignKey'  => 'projects_b_id',
        ),
    );
}
```

```php
$this->set('relatedProjects', $this->Project->find('list'));
$this->Form->input('RelatedProject');
```

#### HABTM이 복잡해질 때

- 기본적으로 HABTM 저장 시 조인 테이블의 기존 행을 모두 삭제한 뒤 새로 저장함
  - 예: Club에 Children 10명이 연결된 상태에서 2명으로 갱신하면 12명이 아니라 2명만 남음
- HABTM은 hasMany + belongsTo로 엮인 세 모델의 축약형임

```text
Child hasAndBelongsToMany Club
```

```text
Child hasMany Membership
Membership belongsTo Child, Club
Club hasMany Membership.
```

- 두 방식은 필드 수, 모델 수가 같고, 조인 모델 쪽이 동작을 예측하기 쉬움
- 팁: 조인 테이블에 외래 키 외 추가 필드가 있으면 `'unique' => 'keepExisting'`으로 추가 필드 값 유실 방지 (bake로 만들면 자동 설정)
- 대부분 조인 테이블용 모델 + hasMany/belongsTo 구성이 더 쉬움

### 데이터 테이블과 created/modified

- 테이블명 규칙: 소문자, 복수형, 단어는 밑줄 구분 (`Ingredient` → `ingredients`, `EventRegistration` → `event_registrations`)
- 필드명 규칙: 소문자, 밑줄 구분
- 테이블을 검사해 필드 타입을 파악하고 폼 필드 출력 등에 활용함
- `created`, `modified`를 datetime(default null)으로 정의하면 자동으로 채워짐
  - 생성 시 둘 다 현재 일시, 기존 레코드 저장 시 modified 갱신
  - 저장 데이터나 `$this->data`(Model::read, Model::set 등)에 이미 값이 있으면 그 값을 사용하고 자동 갱신하지 않음
  - 항상 자동 갱신하려면 unset 하거나 save를 오버라이드

```php
class AppModel extends Model {

    public function save($data = null, $validate = true, $fieldList = array()) {
        // Clear modified field value before each save
        $this->set($data);
        if (isset($this->data[$this->alias]['modified'])) {
            unset($this->data[$this->alias]['modified']);
        }
        return parent::save($this->data, $validate, $fieldList);
    }

}
```

- `fieldList`에 created/modified가 없으면 계속 자동 할당되고, 포함하면 일반 필드처럼 동작함

## 데이터 삭제 (Deleting Data)

> 원문: https://book.cakephp.org/2/en/models/deleting-data.html

### delete

```php
delete(integer $id = null, boolean $cascade = true);
```

- `$id` 레코드를 삭제하며 기본적으로 의존 레코드도 함께 삭제함
- 예: User hasMany/hasAndBelongsToMany Recipe
  - `$cascade` true: 연관의 dependent가 true이면 Recipe도 삭제
  - `$cascade` false: Recipe 유지
- DB의 외래 키 cascade delete가 대체로 더 효율적임
  - `Model::delete()` cascade의 장점은 비헤이비어와 모델 콜백을 활용할 수 있다는 점

```php
$this->Comment->delete($this->request->data('Comment.id'));
```

- `beforeDelete`/`afterDelete` 콜백으로 삭제 과정에 로직 추가 가능
- 참고: 의존 레코드의 `beforeDelete`가 `false`를 반환해도 이후 전파가 멈추지 않고 최초 `delete`의 반환값도 바뀌지 않음

### deleteAll

```php
deleteAll(mixed $conditions, $cascade = true, $callbacks = false)
```

- 조건에 맞는 레코드를 모두 삭제함. `$conditions`는 SQL 조각 또는 배열
- 반환: 성공 시 true, 실패 시 false

```php
// Delete with array conditions similar to find()
$this->Comment->deleteAll(array('Comment.spam' => true), false);
```

- callbacks나 cascade를 켜면 행을 먼저 조회한 뒤 삭제 → 쿼리 수 증가
- 삭제 전에 연관이 리셋됨 → bindModel()/unbindModel()을 썼다면 **reset**을 `false`로 설정
- 참고: 삭제된 레코드가 없어도 true 반환 (조건이 성공했고 매칭 레코드가 남지 않았으므로)

## 데이터 검증 (Data Validation)

> 원문: https://book.cakephp.org/2/en/models/data-validation.html

### 개요

- 모델 데이터가 비즈니스 규칙(비밀번호 최소 8자, username 유일성 등)에 맞는지 확인함
- 이 절은 모델 측면, 즉 save() 호출 시 일어나는 일을 다룸. 오류 표시는 FormHelper 문서 참고
- 모델의 `$validate` 배열에 규칙을 정의함

```php
class User extends AppModel {
    public $validate = array(
        'login' => 'alphaNumeric',
        'email' => 'email',
        'born' => 'date'
    );
}
```

- 규칙을 정의하면 위반 시 폼에 오류 메시지가 자동 표시됨

```php
class User extends AppModel {
    public $validate = array(
        'login' => array(
            'alphaNumeric' => array(
                'rule' => 'alphaNumeric',
                'required' => true,
                'message' => 'Letters and numbers only'
            ),
            'between' => array(
                'rule' => array('lengthBetween', 5, 15),
                'message' => 'Between 5 to 15 characters'
            )
        ),
        'password' => array(
            'rule' => array('minLength', '8'),
            'message' => 'Minimum 8 characters long'
        ),
        'email' => 'email',
        'born' => array(
            'rule' => 'date',
            'message' => 'Enter a valid date',
            'allowEmpty' => true
        )
    );
}
```

- 2.5.2 주의: `lengthBetween`은 2.6에서 도입됨 (2.6 마이그레이션 가이드: `Validation::between` deprecated → `lengthBetween`). 2.5.2에서는 `array('between', 5, 15)` 사용
- 정의 방식은 세 가지: 단순 규칙, 필드당 규칙 하나, 필드당 규칙 여러 개

### 단순 규칙

```php
public $validate = array('fieldName' => 'ruleName');
```

- `'ruleName'`은 `'alphaNumeric'`, `'email'`, `'isUnique'` 같은 미리 정의된 규칙명

### 필드당 규칙 하나

```php
public $validate = array(
    'fieldName1' => array(
        // or: array('ruleName', 'param1', 'param2' ...)
        'rule' => 'ruleName',
        'required' => true,
        'allowEmpty' => false,
        // or: 'update'
        'on' => 'create',
        'message' => 'Your Error Message'
    )
);
```

- `'rule'` 키는 필수 → `required`만 지정하면 폼 검증이 제대로 동작하지 않음 (`required`는 규칙이 아님)

#### rule

- 모델 메서드명, 코어 Validation 메서드명, 정규식 중 하나
- 파라미터가 없으면 단일 값, 있으면 배열

```php
public $validate = array(
    'password' => array(
        'rule' => array('minLength', 8)
    )
);
```

#### required

- boolean 또는 `create`/`update` (2.1에서 변경: create/update 지원 추가)
- true로 평가되면 해당 필드 키가 data 배열에 반드시 존재해야 함. 기본값 false
- `required => true`는 `notBlank()`와 다름
  - 배열 *키* 존재만 요구하고 값은 요구하지 않음 → 빈 값('')은 규칙에 따라 통과할 수 있음

#### allowEmpty

- `false`면 값이 **nonempty**여야 함 → `!empty($value) || is_numeric($value)` (0을 올바르게 처리하기 위한 numeric 검사)
- 차이 정리
  - `'required' => true`: `$this->data`에 필드 *키*가 있어야 함(`isset` 검사)
  - `'allowEmpty' => false`: 필드 *값*이 비어 있지 않아야 함

#### on

- `'create'`면 생성 시에만, `'update'`면 갱신 시에만 적용
- 기본값 null → 둘 다 적용

#### message

- 규칙별 커스텀 오류 메시지
- 참고: 메시지가 없으면 규칙과 관계없이 "This field cannot be left blank."가 기본 메시지

### 필드당 규칙 여러 개

```php
public $validate = array(
    'login' => array(
        'loginRule-1' => array(
            'rule' => 'alphaNumeric',
            'message' => 'Only alphabets and numbers allowed',
         ),
        'loginRule-2' => array(
            'rule' => array('minLength', 8),
            'message' => 'Minimum length of 8 characters'
        )
    )
);
```

- 규칙 이름은 임의 지정
- `required`, `allowEmpty`는 첫 번째 규칙에 한 번만 지정

#### last

- 기본적으로 한 규칙이 실패하면 그 메시지를 반환하고 해당 필드의 이후 규칙은 처리하지 않음
- 실패해도 계속하려면 그 규칙에 `'last' => false` → 둘 다 실패하면 메시지 두 개 모두 반환

```php
public $validate = array(
    'login' => array(
        'rule1' => array(
            'rule' => 'alphaNumeric',
            'message' => 'Only alphabets and numbers allowed',
            'last' => false
         ),
        'rule2' => array(
            'rule' => array('minLength', 8),
            'message' => 'Minimum length of 8 characters'
        )
    )
);
```

- `message`를 생략하면 규칙의 배열 키가 오류 메시지로 쓰임

```php
public $validate = array(
    'login' => array(
        'Only alphabets and numbers allowed' => array(
            'rule' => 'alphaNumeric',
         ),
    )
);
```

### 커스텀 검증 규칙

#### 정규식

```php
public $validate = array(
    'login' => array(
        'rule' => '/^[a-z0-9]{3,}$/i',
        'message' => 'Only letters and integers, min 3 characters'
    )
);
```

- 정규식은 슬래시로 감싸고, 끝의 `i`는 대소문자 무시

#### 자체 검증 메서드

```php
class User extends AppModel {

    public $validate = array(
        'promotion_code' => array(
            'rule' => array('limitDuplicates', 25),
            'message' => 'This code has been used too many times.'
        )
    );

    public function limitDuplicates($check, $limit) {
        // $check will have value: array('promotion_code' => 'some-value')
        // $limit will have value: 25
        $existingPromoCount = $this->find('count', array(
            'conditions' => $check,
            'recursive' => -1
        ));
        return $existingPromoCount < $limit;
    }
}
```

- 첫 번째 인자는 `필드명 => 값` 연관 배열, 추가 파라미터는 `'rule'` 배열 요소로 전달
- 모델 또는 attach된 비헤이비어(mapped method 포함)에 둘 수 있음
- 모델/비헤이비어 메서드가 `Validation` 클래스보다 먼저 검색됨 → `AppModel` 등에서 `alphaNumeric()` 같은 기존 규칙 오버라이드 가능
- 여러 필드에서 재사용하려면 `$check`에서 값을 추출해야 함. 검증 중인 전체 레코드는 `$this->data`

```php
public function alphaNumericDashUnderscore($check) {
    // $data array is passed using the form field name as the key
    // have to extract the value to make the function generic
    $value = array_values($check);
    $value = $value[0];

    return preg_match('|^[0-9a-zA-Z_-]*$|', $value);
}
```

- 참고: 검증 메서드는 `public`이어야 함 (`protected`, `private` 미지원)
- 반환값: `true` 유효, `false` 실패, 문자열이면 실패로 간주되고 그 문자열이 오류 메시지로 표시됨

### 검증 규칙 동적 변경 (ModelValidator)

- 모든 규칙은 필드별 규칙 세트를 가진 `ModelValidator` 객체에 저장됨
- 추가·수정·제거 모두 (2.2+에서 추가) → 2.5.2에서 사용 가능

#### 추가

```php
// Inside a model class
$this->validator()
    ->add('password', 'required', array(
        'rule' => 'notBlank',
        'required' => 'create'
    ))
    ->add('password', 'size', array(
        'rule' => array('lengthBetween', 8, 20),
        'message' => 'Password should be at least 8 chars long'
    ));
```

- `add('password', array('required' => array(...), 'size' => array(...)))`처럼 한 필드에 여러 규칙을 한 번에 추가 가능
- 배열 인터페이스도 지원

```php
$validator = $this->validator();
$validator['username'] = array(
    'unique' => array(
        'rule' => 'isUnique',
        'required' => 'create'
    ),
    'alphanumeric' => array(
        'rule' => 'alphanumeric'
    )
);
```

- 2.5.2 주의: 원문 예제의 `notBlank`(2.7+), `lengthBetween`(2.6+)은 2.5.2에 없음 → `notEmpty`, `between`으로 대체

#### 수정

```php
// In a model class
$this->validator()->getField('password')->setRule('required', array(
    'rule' => 'required',
    'required' => true
));

// In a model class
$this->validator()->getField('password')->setRules(array(
    'required' => array(...),
    'otherRule' => array(...)
));

// In a model class
$this->validator()->getField('password')
    ->getRule('required')->message = 'This field cannot be left blank';
```

- `setRule()`: 규칙 하나 교체, `setRules()`: 필드의 규칙 전체 교체
- `CakeValidationRule` 객체 속성명은 규칙 정의 배열 키(`message`, `allowEmpty` 등)와 같음

```php
$validator = $this->validator();
$validator['username']['unique'] = array(
    'rule' => 'isUnique',
    'required' => 'create'
);

$validator['username']['unique']->last = true;
$validator['username']['unique']->message = 'Name already taken';
```

#### 제거

```php
// Completely remove all rules for a field
$this->validator()->remove('username');

// Remove 'required' rule from password
$this->validator()->remove('password', 'required');
```

- 배열 인터페이스로는 `unset($validator['username'])`, `unset($validator['password']['required'])`

### 코어 검증 규칙 (Validation 클래스)

#### 문자열/형식

- `alphaNumeric(mixed $check)`: 문자와 숫자만
- `lengthBetween(string $check, integer $min, integer $max)`: 길이 범위. 바이트가 아니라 문자 수 기준 (2.6+ 이름, 2.5.2에서는 `between`)
- `blank(mixed $check)`: 비어 있거나 공백 문자(스페이스, 탭, CR, LF)만 있음
- `boolean(string $check)`: true/false, 0/1, '0'/'1'
- `custom(mixed $check, string $regex = null)`: 커스텀 정규식
- `email(string $check, boolean $deep = false, string $regex = null)`: 이메일 형식. `$deep` true면 호스트 유효성도 확인
- `equalTo(mixed $check, mixed $compareTo)`: 값과 타입이 모두 같음
- `inList(string $check, array $list, boolean $caseInsensitive = false)`: 목록 중 하나. 기본 대소문자 구분
- `ip(string $check, string $type = 'both')`: `'both'`(기본), `'IPv4'`, `'IPv6'`
- `Model::isUnique()`: 유일성 (모델 메서드)
- `maxLength(string $check, integer $max)` / `minLength(string $check, integer $min)`: 문자 수 기준
- `maxLengthBytes(string $check, integer $max)` / `minLengthBytes(string $check, integer $min)`: 바이트 기준. 원문에 버전 표기 없음 → 2.5.2 포함 여부는 코어 소스로 확인 필요
- `notEmpty(mixed $check)`: (2.7에서 deprecated) → 2.5.2에서는 이 규칙 사용
- `notBlank(mixed $check)`: (2.7+에서 추가, 2.5.2에서는 사용 불가) 비어 있지 않음
  - 다중 선택 input에 쓰면 오류 → `multiple` 사용
  - 2.7 마이그레이션 가이드: PHP `empty()`와의 혼동을 피하고 `0`을 유효 입력으로 받는다는 점을 드러내기 위한 이름 변경
- `time(string $check)`: 24시간제(HH:MM) 또는 am/pm. 초는 검증하지 않음
- `url(string $check, boolean $strict = false)`: http(s), ftp(s), file, news, gopher. strict면 프로토콜 필수. Windows Apache2 + mod_php에서 정규식 문제 가능
- `userDefined(mixed $check, object $object, string $method, array $args = null)`: 사용자 정의 검증 실행
- `uuid(string $check)`: RFC 4122 UUID

```php
public $validate = array(
    'title' => array(
        'rule' => 'notBlank',
        'message' => 'This field cannot be left blank'
    )
);
```

#### 숫자/비교

- `comparison(mixed $check1, string $operator = null, integer $check2 = null)`: "is greater", "is less", "greater or equal", "less or equal", "equal to", "not equal" 또는 기호 연산자

```php
public $validate = array(
    'age' => array(
        'rule' => array('comparison', '>=', 18),
        'message' => 'Must be at least 18 years old to qualify.'
    )
);
```

- `decimal(string $check, integer $places = null, string $regex = null)`: 소수. 자릿수 미지정 시 과학적 표기 float로 검증 → 소수점 이하 숫자가 없으면 실패
- `money(string $check, string $symbolPosition = 'left')`: 금액. 통화 기호 위치 left/right
- `numeric(string $check)`: 숫자
- `naturalNumber(mixed $check, boolean $allowZero = false)`: 자연수, `$allowZero`면 0 허용 (2.2+에서 추가)
- `range(string $check, integer $lower = null, integer $upper = null)`: 범위. 범위 미지정 시 유한수인지 검사
  - 참고: 경계값 미포함 → `array('range', -1, 11)`은 -0.99 ~ 10.99 허용
- `luhn(string|array $check, boolean $deep = false)`: Luhn 체크섬

#### 날짜/시간

- `date(string $check, mixed $format = 'ymd', string $regex = null)`
  - 형식: `dmy`(27-12-2006), `mdy`(12-27-2006), `ymd`(2006-12-27), `dMy`(27 December 2006), `Mdy`(December 27, 2006), `My`(December 2006), `my`(12/2006), `ym`(2006/12), `y`(2006)
  - 구분자는 공백, 마침표, 대시, 슬래시
  - 기본값 `ymd`, 배열로 여러 형식 지정 가능
  - (2.4에서 변경) `ym`, `y` 추가
  - 사용자에게 형식을 강요하기보다 여러 형식을 받아 변환하는 편을 권장함

```php
public $validate = array(
    'born' => array(
        'rule' => array('date', 'ymd'),
        'message' => 'Enter a valid date in YY-MM-DD format.',
        'allowEmpty' => true
    )
);
```

- `datetime(array $check, mixed $dateFormat = 'ymd', string $regex = null)`: 날짜와 시간 모두 검증. 형식 값은 date와 동일(`ym`, `y` 제외). 정규식을 주면 그 검증만 수행

#### 카드/식별 번호/지역

- `cc(mixed $check, mixed $type = 'fast', boolean $deep = false, string $regex = null)`: 신용카드
  - type: `'fast'`(주요 카드), `'all'`, 또는 amex, bankcard, diners, disc, electron, enroute, jcb, maestro, mc, solo, switch, visa, voyager 중 하나/배열
  - `$deep` true면 Luhn 검사

```php
public $validate = array(
    'ccnumber' => array(
        'rule' => array('cc', array('visa', 'maestro'), false, null),
        'message' => 'The credit card number you supplied was invalid.'
    )
);
```

- `phone(mixed $check, string $regex = null, string $country = 'all')`: 미국 전화번호. 다른 국가는 정규식 제공
- `postal(mixed $check, string $regex = null, string $country = 'us')`: us, ca, uk, it, de, be 우편번호
- `ssn(mixed $check, string $regex = null, string $country = null)`: us, dk, nl 사회보장번호 (2.6에서 deprecated)

#### 파일 업로드

- `extension(mixed $check, array $extensions = array('gif', 'jpeg', 'png', 'jpg'))`: 확장자
- `fileSize($check, $operator = null, $size = null)`: 파일 크기. `comparison()` 연산자 지원, `$_FILES` 배열이면 `tmp_name`에서 읽음 (2.3+에서 추가)
- `mimeType(mixed $check, array|string $mimeTypes)`: MIME 타입, 대소문자 구분 (2.2+에서 추가). (2.5에서 변경) 정규식 문자열 허용
- `uploadError(mixed $check)`: 업로드 오류 여부 (2.2+에서 추가)
- `multiple(mixed $check, mixed $options = array(), boolean $caseInsensitive = false)`: 다중 선택. `in`, `max`, `min`

```php
public $validate = array(
    'image' => array(
        'rule' => array('fileSize', '<=', '1MB'),
        'message' => 'Image must be less than 1MB'
    ),
    'logo' => array(
        'rule' => array('mimeType', '#image/.+#'),
        'message' => 'Invalid mime type.'
    ),
);
```

```php
public $validate = array(
    'multiple' => array(
        'rule' => array('multiple', array(
            'in'  => array('do', 're', 'mi', 'fa', 'sol', 'la', 'ti'),
            'min' => 1,
            'max' => 3
        )),
        'message' => 'Please select one, two or three options'
    )
);
```

### 지역화된 검증

- `phone()`, `postal()`은 처리할 수 없는 국가 코드를 해당 이름의 클래스로 위임함

```php
class NlValidation {
    public static function phone($check) {
        // ...
    }
    public static function postal($check) {
        // ...
    }
}
```

- 위치: `APP/Validation/` 또는 `App/PluginName/Validation/`, 사용 전 `App::uses()`로 import

```php
public $validate = array(
    'phone_no' => array('rule' => array('phone', null, 'nl')),
    'postal_code' => array('rule' => array('postal', null, 'nl')),
);
```

- `nl`을 처리하지 못하면 `NlValidation::postal()`에 위임하고 그 반환값으로 통과/실패 결정
- 팁: 많은 규칙이 Localized 플러그인(https://github.com/cakephp/localized)에 준비되어 있음

## 컨트롤러에서 데이터 검증

> 원문: https://book.cakephp.org/2/en/models/data-validation/validating-data-from-the-controller.html

- 저장 없이 검증만 할 때 사용 (예: 저장 전 추가 정보를 사용자에게 보여줌)
- 데이터를 먼저 모델에 set한 뒤 `validates()` 호출

```php
$this->ModelName->set($this->request->data);

if ($this->ModelName->validates()) {
    // it validated logic
} else {
    // didn't validate logic
    $errors = $this->ModelName->validationErrors;
}
```

- `fieldList`로 일부 필드만 검증 (예: 로그인 시 email, password만)

```php
if ($this->User->validates(array('fieldList' => array('email', 'password')))) {
    // valid
} else {
    // invalid
}
```

- `validates()`는 내부적으로 `invalidFields()`를 호출해 `validationErrors`를 채움

```php
$errors = $this->ModelName->invalidFields(); // contains validationErrors array
```

- `invalidFields()`는 연속 호출 시 오류 목록이 비워지지 않음 → 루프에서는 `validates()` 후 `validationErrors` 사용
- save와 달리 데이터를 인자로 받지 않으므로 반드시 먼저 set 해야 함
- save는 자동 검증하므로 save 전에 validates를 부를 필요는 없음
- 여러 모델 검증만 수행 / 이미 검증한 데이터를 검증 없이 저장

```php
if ($this->ModelName->saveAll(
    $this->request->data, array('validate' => 'only')
)) {
  // validates
} else {
  // does not validate
}
```

```php
if ($this->ModelName->saveAll(
    $this->request->data, array('validate' => false)
)) {
    // saving without validation
}
```

## 콜백 메서드 (Callback Methods)

> 원문: https://book.cakephp.org/2/en/models/callback-methods.html

- 모델 작업 직전·직후에 로직을 넣을 때 사용. 모델 클래스(AppModel 포함)에 정의
- 각 콜백의 기대 반환값에 주의
- 비헤이비어 콜백이 모델 콜백보다 **먼저** 실행됨

### beforeFind(array $query)

- find 관련 작업 직전 호출. `$query`에 conditions, fields 등 쿼리 정보
- find를 막으려면 *false*, 아니면 (수정한) `$query` 반환
- 용도: 사용자 역할에 따른 find 제한, 부하에 따른 캐시 결정

### afterFind(array $results, boolean $primary = false)

- find 결과 수정 또는 후처리. 반환값은 (수정한) 결과

```php
$results = array(
    0 => array(
        'ModelName' => array(
            'field1' => 'value1',
            'field2' => 'value2',
        ),
    ),
);
```

- `$primary`: 현재 모델이 쿼리의 시작 모델인지, 연관으로 조회된 모델인지
- 연관으로 조회되면 `$results`가 다음처럼 다른 형식일 수 있음

```php
$results = array(
    'field_1' => 'value1',
    'field_2' => 'value2'
);
```

- 경고: `$primary`가 true라고 가정한 코드는 recursive find에서 "Cannot use string offset as an array" fatal error가 날 수 있음
- (2.6에서 변경, 2.6 마이그레이션 가이드) afterFind가 항상 일관된 형식(`$data[0]['ModelName']`)을 사용. `useConsistentAfterFind`를 false로 두면 이전 동작. 2.5.2에서는 위 형식 차이를 직접 처리해야 함

```php
public function afterFind($results, $primary = false) {
    foreach ($results as $key => $val) {
        if (isset($val['Event']['begindate'])) {
            $results[$key]['Event']['begindate'] = $this->dateFormatAfterFind(
                $val['Event']['begindate']
            );
        }
    }
    return $results;
}

public function dateFormatAfterFind($dateString) {
    return date('d-m-Y', strtotime($dateString));
}
```

### beforeValidate(array $options = array())

- 검증 전에 데이터나 검증 규칙을 수정
- 반드시 *true* 반환 → 아니면 save() 중단

### afterValidate()

- 오류 검사 후 호출. 데이터 정리·준비용

### beforeSave(array $options = array())

- 검증 성공 직후, 저장 직전에 실행. 계속하려면 true 반환
- 저장 전 데이터 가공에 유용 → `$this->data` 수정
- 예: 화면은 DD-MM-YYYY, DB는 YYYY-MM-DD

```php
public function beforeSave($options = array()) {
    if (!empty($this->data['Event']['begindate']) &&
        !empty($this->data['Event']['enddate'])
    ) {

        $this->data['Event']['begindate'] = $this->dateFormatBeforeSave(
            $this->data['Event']['begindate']
        );
        $this->data['Event']['enddate'] = $this->dateFormatBeforeSave(
            $this->data['Event']['enddate']
        );
    }
    return true;
}

public function dateFormatBeforeSave($dateString) {
    return date('Y-m-d', strtotime($dateString));
}
```

- 팁: true를 반환하지 않으면 save 실패

### afterSave(boolean $created, array $options = array())

- 모든 save 직후 실행. 저장된 데이터는 `$this->data`
- `$created`: 새 레코드 생성이면 true
- `$options`: `Model::save()`에 전달된 배열

### beforeDelete(boolean $cascade = true)

- 삭제 계속이면 true, 중단이면 false 반환
- `$cascade`: 의존 레코드도 삭제되면 true
- 팁: true를 반환하지 않으면 delete 실패

```php
// using app/Model/ProductCategory.php
// In the following example, do not let a product category be deleted if it
// still contains products.
// A call of $this->Product->delete($id) from ProductsController.php has set
// $this->id .
// Assuming 'ProductCategory hasMany Product', we can access $this->Product
// in the model.
public function beforeDelete($cascade = true) {
    $count = $this->Product->find("count", array(
        "conditions" => array("product_category_id" => $this->id)
    ));
    if ($count == 0) {
        return true;
    }
    return false;
}
```

### afterDelete()

- 모든 삭제 후 실행

```php
// perhaps after deleting a record from the database, you also want to delete
// an associated file
public function afterDelete() {
    $file = new File($this->data['SomeModel']['file_path']);
    $file->delete();
}
```

### onError()

- 문제가 발생하면 호출됨

## 비헤이비어 (Behaviors)

> 원문: https://book.cakephp.org/2/en/models/behaviors.html

### 개념

- 상속 없이 모델 기능 일부를 분리·재사용하는 방법 (예: 트리 구조)
- 트리 노드 추가·이동·삭제는 여러 레코드 갱신이 필요함 → 모델마다 구현하지 않고 `TreeBehavior`를 attach
- 코어 제공: 트리, 번역, ACL 등. 커뮤니티 비헤이비어는 CakePHP Bakery
- 본질적으로 콜백을 가진 Mixin임

### 사용

- `$actsAs`로 attach. 설정 전달과 여러 비헤이비어 attach 가능

```php
class Category extends AppModel {
    public $actsAs = array(
        'Tree' => array(
          'left'  => 'left_node',
          'right' => 'right_node'
        ),
        'Translate'
    );
}
```

- attach 후 비헤이비어 메서드를 모델 메서드처럼 사용

```php
// Set ID
$this->Category->id = 42;

// Use behavior method, children():
$kids = $this->Category->children();
```

#### 런타임 제어 (BehaviorCollection)

```php
// Detach a behavior from our model:
$this->Category->Behaviors->unload('Translate');

// Stop letting the behavior handle our model callbacks
$this->Category->Behaviors->disable('Translate');

// If our behavior is not handling model callbacks
if (!$this->Category->Behaviors->enabled('Translate')) {
    // Tell it to start doing so
    $this->Category->Behaviors->enable('Translate');
}

// If today is Dec 25
if (date('m/d') === '12/25') {
    // Our model needs to behave as a Christmas model
    $this->Category->Behaviors->load('Christmas');
}

// We will change one setting from our already attached behavior
$this->Category->Behaviors->load('Tree', array('left' => 'new_left_node'));

// The behavior will be available as 'MyTree'
$this->Category->Behaviors->load('MyTree', array('className' => 'Tree'));

// If the Translate behavior is not attached
if (!$this->Category->Behaviors->loaded('Translate')) {
    // Get the list of all behaviors the model has attached
    $behaviors = $this->Category->Behaviors->loaded();
}
```

- `unload()`: detach
- `disable()`/`enable()`/`enabled()`: 모델 콜백(find, save 등)에 반응할지 여부만 제어
- `load()`: 런타임 attach, 기존 설정 덮어쓰기, `className`으로 alias 로드(다른 설정으로 여러 번 로드 가능)
- `loaded()`: 이름을 주면 attach 여부, 생략하면 목록

### 비헤이비어 만들기

- 위치: `app/Model/Behavior`, 이름: CamelCase + `Behavior` (예: `NameBehavior.php`)
- 코어 비헤이비어(`lib/Cake/Model/Behavior/`)를 템플릿으로 삼으면 편함
- 모든 콜백과 메서드는 호출한 모델 참조를 첫 번째 인자로 받음
- 인스턴스는 사용하는 모든 모델이 공유함 → 설정을 alias별로 저장

```php
class Post extends AppModel {
    public $actsAs = array(
        'YourBehavior' => array(
            'option1_key' => 'option1_value'
        )
    );
}
```

```php
public function setup(Model $Model, $settings = array()) {
    if (!isset($this->settings[$Model->alias])) {
        $this->settings[$Model->alias] = array(
            'option1_key' => 'option1_default_value',
            'option2_key' => 'option2_default_value',
            'option3_key' => 'option3_default_value',
        );
    }
    $this->settings[$Model->alias] = array_merge(
        $this->settings[$Model->alias], (array)$settings);
}
```

#### 비헤이비어 메서드

- 모델 참조가 첫 번째 인자로 자동 전달되고 나머지 인자는 한 칸씩 밀림

```php
$this->Duck->fly('toronto', 'montreal');
```

```php
public function fly(Model $Model, $from, $to) {
    // Do some flying.
}
```

- 비헤이비어 내부에서 `$this->doIt()` 식으로 호출하면 $model 인자가 자동 추가되지 않음

#### Mapped methods

- 패턴 매칭으로 메서드 호출을 매핑 → `Model::findAllByXXX` 같은 메서드 구현
- `$mapMethods`에 선언, 시그니처는 (모델, 호출된 메서드명, 인자...)

```php
class MyBehavior extends ModelBehavior {
    public $mapMethods = array('/do(\w+)/' => 'doSomething');

    public function doSomething(Model $model, $method, $arg1, $arg2) {
        debug(func_get_args());
        //do something
    }
}
```

```php
$model->doReleaseTheHounds('karl', 'lenny');

// would output
'ReleaseTheHounds', 'karl', 'lenny'
```

### 비헤이비어 콜백 (ModelBehavior)

- 같은 이름의 모델 콜백보다 먼저 실행되며, 파라미터를 보강하거나 동작을 끼워 넣을 수 있음
- 시그니처와 동작
  - `setup(Model $Model, array $settings = array())`: 모델에 attach될 때 호출. 설정은 모델의 `$actsAs`에서 옴
  - `cleanup(Model $Model)`: 모델에서 detach될 때 호출. 기본 구현은 `$model->alias` 기준 설정을 제거함 → 오버라이드해 커스텀 정리 가능
  - `beforeFind(Model $Model, array $query)`: false 반환 시 find() 중단, 배열 반환 시 find 쿼리 파라미터를 보강함
  - `afterFind(Model $Model, mixed $results, boolean $primary = false)`: 결과 보강. 반환값이 체인의 다음 비헤이비어 또는 모델 afterFind에 결과로 전달됨
  - `beforeValidate(Model $Model, array $options = array())`: 모델의 validate 배열 수정 등 검증 전 로직. false 반환 시 검증이 중단되고 실패 처리됨
  - `afterValidate(Model $Model)`: 검증 후 데이터 정리·준비
  - `beforeSave(Model $Model, array $options = array())`: false 반환 시 save 중단, true면 계속
  - `afterSave(Model $Model, boolean $created, array $options = array())`: 비헤이비어 관련 정리 작업. `$created`는 생성이면 true, 갱신이면 false
  - `beforeDelete(Model $Model, boolean $cascade = true)`: false 반환 시 delete 중단, true면 계속
  - `afterDelete(Model $Model)`: 비헤이비어 관련 정리 작업

## 트랜잭션 (Transactions)

> 원문: https://book.cakephp.org/2/en/models/transactions.html

- 모델 테이블이 트랜잭션을 지원하는 datasource/타입이어야 함
- 모든 트랜잭션 메서드는 모델의 DataSource 객체에서 수행

```php
$dataSource = $this->getDataSource();
```

```php
$dataSource->begin();

// Perform some tasks

if (/*all's well*/) {
    $dataSource->commit();
} else {
    $dataSource->rollback();
}
```

### 중첩 트랜잭션

- `begin()`을 여러 번 호출 가능. `commit`/`rollback` 수가 `begin`과 맞아야 끝남

```php
$dataSource->begin();
// Perform some tasks
$dataSource->begin();
// More few tasks
if (/*latest task ok*/) {
    $dataSource->commit();
} else {
    $dataSource->rollback();
    // Change something in main task
}
$dataSource->commit();
```

- DB가 지원하고 datasource에서 활성화되어 있으면 실제 중첩 트랜잭션 수행
- 미지원/비활성이면 트랜잭션 모드에서 메서드가 항상 true 반환
- 실제 중첩 트랜잭션은 기본 비활성 → `$dataSource->useNestedTransactions = true;`
- `false`면 여러 begin을 써도 하나의 전역 트랜잭션만 사용
- 참고: `save()`의 `atomic` 옵션은 2.6+이므로, 2.5.2에서 단건 save를 트랜잭션으로 묶으려면 위처럼 datasource를 직접 사용 (saveMany/saveAssociated의 `atomic`은 2.5.2에서도 사용 가능)

## 데이터소스 (DataSources)

> 원문: https://book.cakephp.org/2/en/models/datasources.html

### 개요

- 모델과 데이터 원천 사이의 연결 고리
- 코어 DB datasource (`lib/Cake/Model/Datasource/Database`): Mysql, Postgres, Sqlite, Sqlserver
- `app/Config/database.php` 설정에 따라 해당 datasource가 투명하게 사용됨
- 모두 공통 RDB 로직을 모은 `DboSource`를 상속함 → RDBMS용을 만들려면 MySQL, SQLite 구현에서 시작
- 커뮤니티 datasource: https://github.com/cakephp/datasources/tree/2.0
- 대부분은 원격 REST API, LDAP 같은 외부 원천용 datasource를 작성하려는 경우임

### 기본 API

- `create`, `read`, `update`, `delete` 중 필요한 것만 구현 (읽기 전용이면 read만)
- 필수
  - `describe($model)`
  - `listSources($data = null)`
  - `calculate($model, $func, $params)`
  - 다음 중 최소 하나
    - `create(Model $model, $fields = null, $values = null)`
    - `read(Model $model, $queryData = array(), $recursive = null)`
    - `update(Model $model, $fields = null, $values = null, $conditions = null)`
    - `delete(Model $model, $id = null)`
- `$_schema`를 모델 대신 datasource에 정의할 수도 있음
- 모델에서 `find()/save()/delete()`를 평소처럼 호출하면 파라미터가 datasource로 전달됨 → `'conditions'` 파싱, `'limit'` 등 필요한 기능을 구현

### 예제: FarAwaySource

- 가상의 원격 JSON API용 datasource, 위치 `app/Model/Datasource/FarAwaySource.php`
- 아래는 원문 코드에서 일부 메서드와 docblock을 생략한 발췌

```php
App::uses('HttpSocket', 'Network/Http');

class FarAwaySource extends DataSource {

    public $description = 'A far away datasource';

    public $config = array(
        'apiKey' => '',
    );

    protected $_schema = array(
        'id' => array(
            'type' => 'integer',
            'null' => false,
            'key' => 'primary',
            'length' => 11,
        ),
        'name' => array(
            'type' => 'string',
            'null' => true,
            'length' => 255,
        ),
        'message' => array(
            'type' => 'text',
            'null' => true,
        ),
    );

    public function __construct($config) {
        parent::__construct($config);
        $this->Http = new HttpSocket();
    }

    public function listSources($data = null) {
        return null;
    }

    public function describe($model) {
        return $this->_schema;
    }

    public function calculate(Model $model, $func, $params = array()) {
        return 'COUNT';
    }

    public function read(Model $model, $queryData = array(),
        $recursive = null) {
        if ($queryData['fields'] === 'COUNT') {
            return array(array(array('count' => 1)));
        }
        $queryData['conditions']['apiKey'] = $this->config['apiKey'];
        $json = $this->Http->get(
            'http://example.com/api/list.json',
            $queryData['conditions']
        );
        $res = json_decode($json, true);
        if (is_null($res)) {
            $error = json_last_error();
            throw new CakeException($error);
        }
        return array($model->alias => $res);
    }

    public function update(Model $model, $fields = null, $values = null,
        $conditions = null) {
        return $this->create($model, $fields, $values);
    }

    // create(), delete() 생략: HttpSocket으로 set.json / remove.json 호출
}
```

- 메서드 역할 (원문 docblock 요약)
  - `$config`: 기본 설정. `database.php` 값과 `__construct()`에서 병합됨
  - `$_schema`: create/update에 필요한 필드 정의. CakeSchema와 같은 키 사용
  - `listSources()`: 캐싱용. 커스텀 datasource에서는 `null` 반환
  - `describe()`: `Model::save()`용 스키마 제공. 모델별로 다르면 모델의 `schema` 속성 반환
  - `calculate()`: `update()`, `delete()` 동작에 필요. `'COUNT'`를 반환하고 `read()`에서 `$data['fields'] === 'COUNT'`일 때 개수 반환
  - `read()`: `Model::find()` 호출이 도착
  - `create()`: `$model->id` 없는 `Model::save()`가 도착
  - `update()`: `$Model->id`가 있는 `Model::save()`가 도착
  - `delete()`: `Model::delete()`가 도착. id는 `$id[$model->alias . '.id']`

#### 설정과 사용

```php
public $faraway = array(
    'datasource' => 'FarAwaySource',
    'apiKey'     => '1234abcd',
);
```

```php
class MyModel extends AppModel {
    public $useDbConfig = 'faraway';
}
```

```php
// Get all messages from 'Some Person'
$messages = $this->MyModel->find('all', array(
    'conditions' => array('name' => 'Some Person'),
));
```

- 팁: `read` 결과가 숫자 인덱스 배열이 아니면 `'all'` 외 find 타입은 예상과 다를 수 있음
- `save()`, `$this->MyModel->id = 42; save()`, `delete(42)`도 평소처럼 동작

### 플러그인 DataSource

- `Plugin/[YourPlugin]/Model/Datasource/[YourSource].php`에 두고 플러그인 표기로 참조

```php
public $faraway = array(
    'datasource' => 'MyPlugin.FarAwaySource',
    'apiKey'     => 'abcd1234',
);
```

### SQL Server 연결

- Sqlserver datasource는 Microsoft PHP 확장 `pdo_sqlsrv`에 의존 → 별도 설치 필요, SQL Server Native Client도 필요
- 다음 오류가 나면 두 가지 설치 상태부터 확인

```text
Error: Database connection "Sqlserver" is missing, or could not be created.
```

## Containable 비헤이비어

> 원문: https://book.cakephp.org/2/en/core-libraries/behaviors/containable.html

### 개요

- `ContainableBehavior`: find 작업이 가져오는 연관 데이터를 필터링·제한함 → DB 부하 감소
- 지정한 containment로 `bindModel`/`unbindModel` 호출을 생성해 연관을 일시적/영구적으로 변경함
- 기존 관계만 수정하므로 먼 연관 조건으로 결과를 제한할 수는 없음 → Joining Tables 참고

```php
class Post extends AppModel {
    public $actsAs = array('Containable');
}
```

```php
$this->Post->Behaviors->load('Containable');
```

### 사용

- 예: Post hasMany Comment, Post hasAndBelongsToMany Tag
  - 일반 `find('all')`은 각 Post에 Comment 배열과 Tag 배열을 모두 붙여서 반환함
- Post 정보만 가져오기

```php
$this->Post->contain();
$this->Post->find('all');
```

```php
$this->Post->find('all', array('contain' => false));
```

- `$this->Post->recursive = -1;`로도 같은 효과
  - `$recursive`는 한 단계 전체를 잘라낼 때, Containable은 각 단계에서 남길 것을 고를 때 유용함
- `contain()` 첫 번째 인자: 유지할 모델명 또는 배열
- Tag만 포함 (Comment 제외)

```php
$this->Post->contain('Tag');
$this->Post->find('all');
```

```php
$this->Post->find('all', array('contain' => 'Tag'));
```

- Containable 없이는 `unbindModel()`을 여러 번 호출해야 함

### 더 깊은 연관 포함

- 연관 모델의 필드만 선택

```php
$this->Post->contain('Comment.author');
$this->Post->find('all');

// or..

$this->Post->find('all', array('contain' => 'Comment.author'));
```

- 결과의 Comment 배열에는 author와 결과 매핑에 필요한 post_id만 포함됨

```text
            [Comment] => Array
                (
                    [0] => Array
                        (
                            [author] => Daniel
                            [post_id] => 1
                        )
```

- 조건으로 연관 데이터 필터링

```php
$this->Post->contain('Comment.author = "Daniel"');
$this->Post->find('all');

//or...

$this->Post->find('all', array('contain' => 'Comment.author = "Daniel"'));
```

#### 깊은 연관 필터링 시 주의

- 포스트 3개 중 Daniel이 2개에 댓글을 달았어도 위 쿼리는 **포스트 3개 모두** 반환함
  - 각 포스트의 Comment에는 Daniel의 댓글만 들어가고, 댓글이 없는 포스트는 `Comment => array()`
- Daniel의 댓글이 있는 포스트만 원하면 Comment에서 조회하고 Post를 contain

```php
$this->Comment->find('all', array(
    'conditions' => 'Comment.author = "Daniel"',
    'contain' => 'Post'
));
```

#### 표준 find 옵션 사용

```php
$this->Post->find('all', array('contain' => array(
    'Comment' => array(
        'conditions' => array('Comment.author =' => "Daniel"),
        'order' => 'Comment.created DESC'
    )
)));
```

#### 깊고 복잡한 관계

```text
User->Profile
User->Account->AccountSummary
User->Post->PostAttachment->PostAttachmentHistory->HistoryNotes
User->Post->Tag
```

```php
$this->User->find('all', array(
    'contain' => array(
        'Profile',
        'Account' => array(
            'AccountSummary'
        ),
        'Post' => array(
            'PostAttachment' => array(
                'fields' => array('id', 'name'),
                'PostAttachmentHistory' => array(
                    'HistoryNotes' => array(
                        'fields' => array('id', 'note')
                    )
                )
            ),
            'Tag' => array(
                'conditions' => array('Tag.name LIKE' => '%happy%')
            )
        )
    )
));
```

- `contain` 키는 메인 모델에서 한 번만 사용
- 참고
  - 'fields'와 'contain'을 함께 쓰면 쿼리가 직간접적으로 필요로 하는 외래 키를 모두 포함할 것
  - containment에 쓰이는 모든 모델에 Containable이 붙어 있어야 하므로 AppModel에 attach하는 것을 고려

### 옵션

- **recursive** (boolean): 지정 모델에 필요한 recursive 수준을 자동 결정해 설정. 기본 `true`
- **notices** (boolean): 유효하지 않은 바인딩에 E_NOTICE 발생. 기본 `true`
- **autoFields** (boolean): 바인딩에 필요한 필드 자동 추가. 기본 `true`
- **order** (string): contain된 요소의 정렬 순서

```php
$this->User->find('all', array(
    'contain' => array(
        'Profile',
        'Post' => array(
            'order' => 'Post.updated DESC'
        )
    )
));
```

- 런타임 설정 변경은 비헤이비어를 다시 load
- 집계 함수/GROUP BY 쿼리나 다른 비헤이비어와 충돌해 SQL 오류가 나면 `autoFields` 비활성화

```php
$this->Post->Behaviors->load('Containable', array('autoFields' => false));
```

### 페이지네이션과 함께 사용

- `$paginate`에 'contain'을 넣으면 find('count')와 find('all') 모두에 적용됨

```php
$this->paginate['User'] = array(
    'contain' => array('Profile', 'Account'),
    'order' => 'User.username'
);

$users = $this->paginate('User');
```

- 참고: 모델에서 직접 contain하면 Containable의 recursive 옵션을 따르지 않음 → 다음은 동작하지 않음

```php
$this->User->recursive = -1;
$this->User->contain(array('Profile', 'Account'));

$users = $this->paginate('User');
```

## Tree 비헤이비어

> 원문: https://book.cakephp.org/2/en/core-libraries/behaviors/tree.html

### 개요

- 무제한 하위 카테고리, 다단계 메뉴, ACL 객체 같은 계층 데이터를 저장할 때 사용
- 얕은 계층은 parent_id만으로 충분하지만, `TreeBehavior`는 MPTT 로직을 세부 기법 없이 쓰게 해 줌

### 요구 사항

- 정수 필드 3개
  - parent: 기본 `parent_id`
  - left: 기본 `lft`
  - right: 기본 `rght`
- parent 필드가 있으면 직계 자식 찾기 등이 쉬워짐
- 참고: `parent` 필드는 NULL을 허용해야 함 → 최상위에 0을 넣으면 재정렬 등에서 실패함

### 기본 사용

```sql
CREATE TABLE categories (
    id INTEGER(10) UNSIGNED NOT NULL AUTO_INCREMENT,
    parent_id INTEGER(10) DEFAULT NULL,
    lft INTEGER(10) DEFAULT NULL,
    rght INTEGER(10) DEFAULT NULL,
    name VARCHAR(255) DEFAULT '',
    PRIMARY KEY  (id)
);
```

- 원문은 이어서 15개 행(My Categories > Fun/Work > Sport, Friends, Reports, Trips ...)을 INSERT함

```php
class CategoriesController extends AppController {

    public function index() {
        $data = $this->Category->generateTreeList(
          null,
          null,
          null,
          '&nbsp;&nbsp;&nbsp;'
        );
        debug($data); die;
    }
}
```

```php
// app/Model/Category.php
class Category extends AppModel {
    public $actsAs = array('Tree');
}
```

- `/categories` 접근 시 들여쓰기된 계층 목록이 출력됨

### 데이터 추가, 수정, 이동, 삭제

- 추가: 일반 save와 같고 parent_id만 설정하면 나머지는 비헤이비어가 처리. parent_id가 없으면 새 최상위 항목

```php
// pseudo controller code
$data['Category']['parent_id'] = 3;
$data['Category']['name'] = 'Skating';
$this->Category->save($data);
```

- 수정: parent_id를 바꾸지 않으면(같은 값이 포함되어도) 구조 불변

```php
// pseudo controller code
$this->Category->id = 5; // id of Extreme knitting
$this->Category->save(array('name' => 'Extreme fishing'));
```

- 이동: parent_id를 바꾸면 노드가 새 부모 아래로 이동

```php
// pseudo controller code
$this->Category->id = 5; // id of Extreme fishing
$newParentId = $this->Category->field(
  'id',
  array('name' => 'Other People\'s Categories')
);
$this->Category->save(array('parent_id' => $newParentId));
```

- 삭제: 일반 delete로 노드와 *모든 자식* 삭제

```php
// pseudo controller code
$this->Category->id = 10;
$this->Category->delete();
```

- 참고: 대부분의 트리 메서드는 `lft` 정렬을 전제로 함 → `find()`에서 `lft`로 정렬하지 않거나 다른 정렬을 넘기면 원치 않는 결과

### 조회 메서드

#### children($id = null, $direct = false, $fields = null, $order = null, $limit = null, $page = 1, $recursive = null)

- 행의 기본 키를 받아 자식들을 반환함 (기본은 트리에 나타나는 순서, 평면 배열)
- `$direct`: true면 직계 자식만
- `$fields`: 반환할 필드명 또는 배열, `$order`: ORDER BY SQL 문자열, `$limit`: LIMIT, `$page`: 페이지, `$recursive`: 연관 모델 조회 깊이

```php
$allChildren = $this->Category->children(1); // a flat array with 11 items
// -- or --
$this->Category->id = 1;
$allChildren = $this->Category->children(); // a flat array with 11 items

// Only return direct children
$directChildren = $this->Category->children(1, true); // a flat array with
                                                      // 2 items
```

- 참고: 재귀(중첩) 배열이 필요하면 `find('threaded')` 사용

#### childCount($id = null, $direct = false)

- 자식 수 반환. `$direct`가 true면 직계 자식만 셈

```php
$totalChildren = $this->Category->childCount(1); // will output 11
// -- or --
$this->Category->id = 1;
$directChildren = $this->Category->childCount(); // will output 11

// Only counts the direct descendants of this category
$numChildren = $this->Category->childCount(1, true); // will output 2
```

#### generateTreeList($conditions = null, $keyPath = null, $valuePath = null, $spacer = '_', $recursive = null)

- `find('list')`와 비슷하나 깊이를 `$spacer` 접두어로 표시한 목록 반환
- `$conditions`: find()와 같은 조건, `$keyPath`/`$valuePath`: 키/라벨 경로(예: `"{n}.Post.id"`, `"{n}.Post.title"`), `$recursive`: 연관 조회 깊이

```php
$treelist = $this->Category->generateTreeList();
```

```text
array(
    [1] =>  "My Categories",
    [2] =>  "_Fun",
    [3] =>  "__Sport",
    [4] =>  "___Surfing",
    [16] => "___Skating",
    [6] =>  "__Friends",
    [7] =>  "___Gerald",
    [8] =>  "___Gwendolyn",
    [9] =>  "_Work",
    [13] => "__Trips",
    [14] => "___National",
    [15] => "___International",
    [17] => "Other People's Categories",
    [5] =>  "_Extreme fishing"
)
```

#### formatTreeList($results, $options = array())

- (2.7+에서 추가, 2.5.2에서는 사용 불가)
- `find('all')` 결과를 generateTreeList와 같은 형식으로 변환
- 옵션: `keyPath`, `valuePath`, `spacer`(반복할 문자)

```php
$results = $this->Category->find('all');
$results = $this->Category->formatTreeList($results, array(
    'spacer' => '--'
));
```

#### getParentNode()

- 노드의 부모 노드 반환. 루트 노드면 *false*

```php
$parent = $this->Category->getParentNode(2); //<- id for fun
// $parent contains All categories
```

#### getPath($id = null, $fields = null, $recursive = null)

- 현재 노드에서 최상위까지의 경로, 즉 조상들을 최상위부터 차례로 반환 (자기 자신 포함)

```php
$parents = $this->Category->getPath(15);
```

```text
// contents of $parents
array(
    [0] =>  array(
      'Category' => array('id' => 1, 'name' => 'My Categories', ..)
    ),
    [1] =>  array(
      'Category' => array('id' => 9, 'name' => 'Work', ..)
    ),
    [2] =>  array(
      'Category' => array('id' => 13, 'name' => 'Trips', ..)
    ),
    [3] =>  array(
      'Category' => array('id' => 15, 'name' => 'International', ..)
    ),
)
```

### 고급 메서드

#### moveDown() / moveUp()

- 노드 하나를 지정 칸 수(양수)만큼 아래/위로 이동. 자식도 함께 이동

```php
public function movedown($id = null, $delta = null) {
    $this->Category->id = $id;
    if (!$this->Category->exists()) {
       throw new NotFoundException(__('Invalid category'));
    }

    if ($delta > 0) {
        $this->Category->moveDown($this->Category->id, abs($delta));
    } else {
        $this->Session->setFlash(
          'Please provide the number of positions the field should be' .
          'moved down.'
        );
    }

    return $this->redirect(array('action' => 'index'));
}
```

- 예: `/categories/movedown/3/1` → Sport 한 칸 아래
- moveUp도 같은 형태 (`$this->Category->moveUp($this->Category->id, abs($delta))`)
  - 예: `/categories/moveup/8/1` → Friends 하위 순서가 Gwendolyn, Gerald

#### removeFromTree($id = null, $delete = false)

- 노드를 이동 또는 삭제하되 하위 트리는 한 단계 위로 재부모화함 → 노드와 자식을 모두 지우는 delete보다 세밀
- 기본: 노드를 부모 없는 최상위로 옮기고 자식은 원래 부모에 붙임

```php
$this->Node->removeFromTree($id);
```

- `$delete = true`: 자식은 재부모화하고 노드는 삭제

```php
$this->Node->removeFromTree($id, true);
```

#### reorder($options = array())

- 지정 필드/방향으로 노드(및 자식)를 재정렬. 부모는 바꾸지 않음
- 옵션 기본값

```text
array(
    'id' => null,
    'field' => $model->displayField,
    'order' => 'ASC',
    'verify' => true
)
```

- `id`: 이 노드 아래만 재정렬 (기본 `$Model->id`)
- `field`: 정렬 기준 필드, `order`: `'ASC'`/`'DESC'`, `verify`: 재정렬 전 트리 검증
- 참고: 저장 등 다른 작업 후에는 `$model->id = null`로 둔 뒤 호출 → 아니면 현재 노드와 자식만 재정렬됨

### 데이터 무결성

#### recover($mode = 'parent', $missingParentAction = null)

- `mode`: 올바른 정보의 원천. 반대쪽 데이터를 그것으로 다시 채움
  - `'parent'`: `parent_id`로 `lft`, `rght` 재구성
  - `'tree'`: `lft`, `rght`로 `parent_id` 재구성
- `missingParentAction` (`'parent'` 모드, 존재하지 않는 부모 id 처리)
  - `null`: 무시하고 계속
  - `'return'`: 아무것도 안 하고 반환
  - `'delete'`: 노드 삭제
  - `int`: parent_id를 이 값으로 설정

```php
// Rebuild all the left and right fields based on the parent_id
$this->Category->recover();
// or
$this->Category->recover('parent');

// Rebuild all the parent_id's based on the lft and rght fields
$this->Category->recover('tree');
```

#### verify()

- 유효하면 `true`, 아니면 (type, id, message) 배열들의 배열 반환
  - type: `'index'` 또는 `'node'`

```text
Array
(
    [0] => Array
        (
            [0] => node
            [1] => 3
            [2] => left and right values identical
        )
    [1] => Array
        (
            [0] => node
            [1] => 2
            [2] => The parent node 999 doesn't exist
        )
)
```

### 노드 레벨(깊이)

- (2.7+에서 추가, 2.5.2에서는 사용 불가)
- `level` 옵션으로 각 노드 깊이를 저장할 필드 지정 → 특정 깊이까지만 조회(메뉴 생성 등)

```php
public $actsAs = array('Tree' => array(
    'level' => 'level', // Defaults to null, i.e. no level saving
));
```

- `getLevel($id)`: (2.7+) level을 캐싱하지 않을 때 특정 노드 깊이 조회
- 2.7 마이그레이션 가이드: `generateTreeList()`의 포맷 로직이 `formatTreeList()`로 분리됨 (2.7+)

## Translate 비헤이비어

> 원문: https://book.cakephp.org/2/en/core-libraries/behaviors/translate.html

- `TranslateBehavior`: 최소 구성으로 동작하는 번역 비헤이비어
- containable과 함께 쓰면 쿼리에 'fields'를 지정할 것 → 아니면 잘못된 SQL 생성 가능

### 설정

- i18n 테이블은 콘솔로 생성 권장 (레이아웃이 버전에 따라 바뀔 수 있음)

```bash
./cake i18n
```

- `[I]` 선택 → 기존 테이블 drop 여부, 생성 여부에 답함
- 모델에 attach하고 번역할 필드 지정

```php
class Post extends AppModel {
    public $actsAs = array(
        'Translate' => array(
            'title'
        )
    );
}
```

- 번역 대상 필드는 원 모델 스키마에서 제외할 것 → 남겨 두면 fallback 로케일 조회 시 문제
- 참고: 모든 필드가 번역 대상이면 `created`, `modified` 컬럼 추가 → 기본 키 외 필드가 하나 이상 있어야 저장 가능
- 이후 레코드 생성/갱신 시 "title" 값이 현재 로케일과 함께 번역 테이블(기본 i18n)에 복사됨

#### LEFT JOIN 로드

- (2.10+에서 추가, 2.5.2에서는 사용 불가) `'joinType' => 'left'`로 일부만 번역된 레코드도 로드

```php
class Post extends AppModel {
    public $actsAs = array(
        'Translate' => array(
            'title',
            'body',
            'joinType' => 'left'
        )
    );
}
```

### 번역 콘텐츠 읽기

- 현재 로케일은 `L10n`이 설정하는 `Configure::read('Config.language')`, `$Model->locale`로 변경 가능

```php
// Read the spanish locale data.
$this->Post->locale = 'es';
$results = $this->Post->find('first', array(
    'conditions' => array('Post.id' => $id)
));
// $results will contain the spanish translation.
```

- 필드의 모든 번역 레코드: `'필드' => '연관명'`으로 지정

```php
class Post extends AppModel {
    public $actsAs = array(
        'Translate' => array(
            'title' => 'titleTranslation'
        )
    );
}
```

- 결과의 `titleTranslation` 키에 로케일별 i18n 행(id, locale, model, foreign_key, field, content) 배열이 붙음
- 참고: 결과에 사용된 로케일을 나타내는 *가상* 필드 "locale"이 포함됨
- 직접 find하는 모델의 필드만 번역됨 → 연관 모델은 콜백 트리거 미지원으로 번역 안 됨
- `bindTranslation($fields, $reset)`: 필요할 때만 모든 번역을 붙임

```php
$this->Post->bindTranslation(array('title' => 'titleTranslation'));
// need at least recursive 1 for this to work.
$this->Post->find('all', array('recursive' => 1));
```

### 다른 언어로 저장

- save 전 `$locale`을 바꾸면 그 언어로 저장됨 (컨트롤러 또는 모델에서 지정)

```php
class PostsController extends AppController {

    public function add() {
        if (!empty($this->request->data)) {
            // we are going to save the German version
            $this->Post->locale = 'de_de';
            $this->Post->create();
            if ($this->Post->save($this->request->data)) {
                return $this->redirect(array('action' => 'index'));
            }
        }
    }
}
```

- 모델에서는 `public $locale = 'en_us';` 속성이나 `setLanguage($locale)` 같은 메서드로 지정

### 여러 번역 테이블

- 번역 테이블이 빠르게 커지면 `$translateModel`, `$translateTable`로 분리

```php
class Post extends AppModel {
    public $actsAs = array(
        'Translate' => array(
            'title'
        )
    );

    // Use a different model
    public $translateModel = 'PostI18n';

    // Use a different table for translateModel
    public $translateTable = 'post_translations';
}
```

- 번역 모델 파일을 직접 만들고 `$displayField`를 `'field'`로 설정해야 함

```php
class PostI18n extends AppModel {
    public $displayField = 'field'; // important
}
// filename: PostI18n.php
```

- 참고: 테이블명은 복수형(일반 모델 규칙), 스키마는 콘솔 생성본과 동일해야 함 → 콘솔로 빈 i18n 테이블을 만든 뒤 이름 변경 권장
- **`$translateTable`만 단독으로 쓸 수 없음** → 커스텀 `$translateModel` 없이 쓰면 기본 I18n 모델에서 "Missing Table" 오류
