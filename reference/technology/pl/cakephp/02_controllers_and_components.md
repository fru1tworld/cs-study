# CakePHP 2.x 컨트롤러와 컴포넌트

## 컨트롤러 (Controllers)

> 원문: https://book.cakephp.org/2/en/controllers.html

### 개요

- 컨트롤러는 MVC의 'C'에 해당함
- 라우팅이 적용되어 올바른 컨트롤러를 찾은 뒤 컨트롤러의 액션이 호출됨
- 컨트롤러의 역할
  - 요청 데이터 해석
  - 올바른 모델 호출 보장
  - 올바른 응답 또는 뷰 렌더링
- 모델과 뷰 사이의 중개자 역할
- 컨트롤러는 얇게(thin), 모델은 두껍게(fat) 유지하는 것이 권장됨 → 코드 재사용과 테스트가 쉬워짐
- 보통 하나의 컨트롤러는 하나의 모델 주변 로직을 관리함
  - 예: 온라인 베이커리라면 레시피를 관리하는 `RecipesController`, 재료를 관리하는 `IngredientsController`
  - 하나 이상의 모델을 다루는 것도 가능함
- CakePHP에서 컨트롤러 이름은 주로 다루는 모델 이름을 따름
- 애플리케이션 컨트롤러는 `AppController`를 상속하고, `AppController`는 코어 `Controller` 클래스를 상속함
  - `AppController`는 `/app/Controller/AppController.php`에 정의
  - 모든 컨트롤러가 공유하는 메서드를 둠
- 요청을 처리하는 메서드를 액션(action)이라 부름
  - 기본적으로 컨트롤러의 모든 public 메서드는 액션이며 URL로 접근 가능함
  - 액션은 요청을 해석하고 응답을 생성하는 책임을 짐
  - 응답은 보통 렌더링된 뷰 형태지만 다른 방식도 가능함

### App Controller

- `AppController`는 애플리케이션 모든 컨트롤러의 부모 클래스임
- `AppController` 자체는 CakePHP 코어 라이브러리의 `Controller`를 상속함
- `/app/Controller/AppController.php`에 다음과 같이 정의됨

```php
class AppController extends Controller {
}
```

- `AppController`에 만든 속성과 메서드는 모든 컨트롤러에서 사용 가능함
- 여러(전부는 아닌) 컨트롤러에서 쓰는 코드는 컴포넌트로 만드는 것이 적합함
- 일반적인 객체 지향 상속 규칙이 적용되지만, 특수 컨트롤러 속성은 추가 처리가 있음
  - 컨트롤러가 사용하는 컴포넌트와 헬퍼는 특별 취급됨
  - `AppController`의 배열 값이 자식 컨트롤러의 배열과 병합됨
  - 자식 클래스 값이 항상 `AppController` 값을 덮어씀
- 참고: `AppController`에서 자식 컨트롤러로 병합되는 변수
  - `Controller::$components`
  - `Controller::$helpers`
  - `Controller::$uses`
- `AppController`에서 `$helpers`를 정의하면 기본 Html, Form 헬퍼를 직접 추가해야 함
- 자식 컨트롤러 콜백 안에서 `AppController`의 콜백을 호출하는 것이 좋음

```php
public function beforeFilter() {
    parent::beforeFilter();
}
```

### 요청 파라미터

- 요청이 들어오면 `Router`와 `Dispatcher`가 라우트 설정을 이용해 올바른 컨트롤러를 찾고 생성함
- 요청 데이터는 request 객체로 캡슐화됨
- 중요한 요청 정보는 모두 `$this->request` 속성에 담김
- 자세한 내용은 아래 CakeRequest 절 참고

### 컨트롤러 액션

- 액션은 요청 파라미터를 브라우저/사용자에게 보낼 응답으로 변환하는 역할임
- CakePHP는 컨벤션으로 이 과정을 자동화해 보일러플레이트를 줄임
- 컨벤션상 액션 이름을 변형(inflect)한 뷰를 렌더링함
- 예: `RecipesController`에 `view()`, `share()`, `search()` 액션이 있는 경우

```php
# /app/Controller/RecipesController.php

class RecipesController extends AppController {
    public function view($id) {
        //action logic goes here..
    }

    public function share($customerId, $recipeId) {
        //action logic goes here..
    }

    public function search($query) {
        //action logic goes here..
    }
}
```

- 이 액션들의 뷰 파일
  - `app/View/Recipes/view.ctp`
  - `app/View/Recipes/share.ctp`
  - `app/View/Recipes/search.ctp`
- 뷰 파일 이름 컨벤션: 액션 이름을 소문자 + 언더스코어로 바꾼 형태
- 액션은 보통 `Controller::set()`으로 `View`가 렌더링에 쓸 컨텍스트를 만듦
- 액션이 끝나면 CakePHP가 뷰 렌더링과 전달을 자동 처리함 → 수동으로 뷰를 만들고 렌더링할 필요 없음
- 기본 렌더링을 건너뛰는 방법
  - 액션에서 문자열(또는 문자열로 변환 가능한 객체)을 반환 → 응답 본문으로 사용됨
  - 완성된 `CakeResponse` 객체를 반환
- `requestAction()`과 일반 웹 요청 모두에 쓰이는 메서드라면 반환 전에 요청 종류를 확인해야 함

```php
class RecipesController extends AppController {
    public function popular() {
        $popular = $this->Recipe->popular();
        if (!empty($this->request->params['requested'])) {
            return $popular;
        }
        $this->set('popular', $popular);
    }
}
```

- requestAction이 아닌 일반 요청에 배열 데이터를 반환하면 에러가 발생하므로 피해야 함

### 요청 생명주기 콜백

- 컨트롤러는 요청 생명주기 주변에 로직을 끼워 넣을 수 있는 콜백을 제공함

#### `Controller::beforeFilter()`

- 컨트롤러의 모든 액션 실행 전에 호출됨
- 활성 세션 확인, 사용자 권한 검사 등에 적합함
- 참고: 존재하지 않는 액션(missing action)과 스캐폴딩 액션에서도 호출됨

#### `Controller::beforeRender()`

- 액션 로직 실행 후, 뷰 렌더링 전에 호출됨
- 자주 쓰이지 않지만, 액션 끝나기 전에 `render()`를 수동 호출하는 경우 필요할 수 있음

#### `Controller::afterFilter()`

- 모든 액션 실행과 렌더링 완료 후 호출됨
- 컨트롤러에서 마지막으로 실행되는 메서드임

- 컴포넌트도 비슷한 콜백 세트를 제공함 (아래 컴포넌트 절 참고)

### 컨트롤러 메서드

- 전체 메서드 목록: [CakePHP API](https://api.cakephp.org/2.x/class-Controller.html)

#### 뷰와의 상호작용

- 컨트롤러가 뷰와 상호작용하는 방법
  - `set()`으로 뷰에 데이터 전달
  - 사용할 뷰 클래스, 렌더링할 뷰 파일 결정

##### `Controller::set(string $var, mixed $value)`

- 컨트롤러에서 뷰로 데이터를 보내는 주된 방법임
- `set()` 후 뷰에서 변수로 접근 가능함

```php
// First you pass data from the controller:

$this->set('color', 'pink');

// Then, in the view, you can utilize the data:
?>

You have selected <?php echo $color; ?> icing for the cake.
```

- 첫 번째 인자로 연관 배열을 받을 수도 있음 → 여러 값을 한 번에 할당

```php
$data = array(
    'color' => 'pink',
    'type' => 'sugar',
    'base_price' => 23.95
);

// make $color, $type, and $base_price
// available to the view:

$this->set($data);
```

- `$pageTitle` 속성은 더 이상 없음 → `set()`으로 제목 설정

```php
$this->set('title_for_layout', 'This is the page title');
```

- 2.5부터 `$title_for_layout`은 deprecated → 뷰 블록 사용 권장

##### `Controller::render(string $view, string $layout)`

- 요청된 액션 끝에서 자동 호출됨
- `set()`으로 넘긴 데이터를 사용해 뷰 로직을 수행하고, 뷰를 `View::$layout` 안에 넣어 사용자에게 제공함
- 기본 뷰 파일은 컨벤션으로 결정됨
  - `RecipesController`의 `search()` 액션이면 `/app/View/Recipes/search.ctp`

```php
class RecipesController extends AppController {
// ...
    public function search() {
        // Render the view in /View/Recipes/search.ctp
        $this->render();
    }
// ...
}
```

- `$this->autoRender`를 false로 하지 않는 한 모든 액션 후 자동 호출됨
- `$view`로 다른 뷰 파일 지정 가능
- `$view`가 '/'로 시작하면 `/app/View` 기준 상대 경로의 뷰 또는 엘리먼트로 간주됨 → 엘리먼트 직접 렌더링 가능, AJAX 호출에 유용함

```php
// Render the element in /View/Elements/ajaxreturn.ctp
$this->render('/Elements/ajaxreturn');
```

- `$layout` 파라미터로 뷰를 감쌀 레이아웃 지정 가능

##### 특정 뷰 렌더링

- 컨벤션과 다른 뷰를 렌더링하려면 `render()`를 직접 호출함
- `render()` 호출 후에는 CakePHP가 뷰를 다시 렌더링하지 않음

```php
class PostsController extends AppController {
    public function my_action() {
        $this->render('custom_file');
    }
}
```

- `app/View/Posts/my_action.ctp` 대신 `app/View/Posts/custom_file.ctp`를 렌더링함
- 플러그인 내부 뷰 렌더링: `$this->render('PluginName.PluginController/custom_file')`

```php
class PostsController extends AppController {
    public function my_action() {
        $this->render('Users.UserDetails/custom_file');
    }
}
```

- `app/Plugin/Users/View/UserDetails/custom_file.ctp`를 렌더링함

#### 흐름 제어

##### `Controller::redirect(mixed $url, integer $status, boolean $exit)`

- 가장 자주 쓰는 흐름 제어 메서드임
- 첫 번째 파라미터로 CakePHP 상대 URL을 받음

```php
public function place_order() {
    // Logic for finalizing order goes here
    if ($success) {
        return $this->redirect(
            array('controller' => 'orders', 'action' => 'thanks')
        );
    }
    return $this->redirect(
        array('controller' => 'orders', 'action' => 'confirm')
    );
}
```

- 상대 URL, 절대 URL도 사용 가능함

```php
$this->redirect('/orders/thanks');
$this->redirect('http://www.example.com');
```

- 액션에 데이터 전달

```php
$this->redirect(array('action' => 'edit', $id));
```

- 두 번째 파라미터: 리다이렉트와 함께 보낼 HTTP 상태 코드 (301, 303 등)
- 세 번째 파라미터를 `false`로 하지 않으면 리다이렉트 후 `exit()` 실행됨
- referer 페이지로 리다이렉트

```php
$this->redirect($this->referer());
```

- named 파라미터 지원
  - `http://www.example.com/orders/confirm/product:pizza/quantity:5` 형태

```php
$this->redirect(array(
    'controller' => 'orders',
    'action' => 'confirm',
    'product' => 'pizza',
    'quantity' => 5)
);
```

- 쿼리 스트링과 해시 사용

```php
$this->redirect(array(
    'controller' => 'orders',
    'action' => 'confirm',
    '?' => array(
        'product' => 'pizza',
        'quantity' => 5
    ),
    '#' => 'top')
);
```

- 생성되는 URL

```
http://www.example.com/orders/confirm?product=pizza&quantity=5#top
```

##### `Controller::flash(string $message, string|array $url, integer $pause, string $layout)`

- `redirect()`처럼 작업 후 사용자를 새 페이지로 보내는 용도임
- 차이점: 다른 URL로 넘기기 전에 메시지를 보여줌
- 첫 번째 파라미터: 표시할 메시지, 두 번째: CakePHP 상대 URL
- `$pause`초 동안 `$message`를 보여준 뒤 이동함
- `$layout`으로 사용할 레이아웃 지정 가능
- 페이지 내 플래시 메시지는 `SessionComponent::setFlash()` 참고 (2.7+는 FlashComponent)

#### 스캐폴딩 관련 콜백

- 생명주기 콜백 외에 스캐폴딩 관련 콜백도 지원함
- `beforeScaffold($method)`: `$method`는 호출된 메서드 이름 (index, edit 등)
- `afterScaffoldSave($method)`: `$method`는 edit 또는 update
- `afterScaffoldSaveError($method)`: `$method`는 edit 또는 update
- `scaffoldError($method)`: `$method`는 호출된 메서드 이름 (index, edit 등)

#### 기타 유용한 메서드

##### `Controller::constructClasses()`

- 컨트롤러에 필요한 모델을 로드함
- 보통 CakePHP가 자동으로 처리하지만, 커맨드라인 스크립트 등 외부에서 컨트롤러에 접근할 때 유용함

##### `Controller::referer(mixed $default = null, boolean $local = false)`

- 현재 요청의 referer URL 반환
- `$default`: HTTP_REFERER를 읽을 수 없을 때 사용할 기본 URL
- 다음 대신

```php
class UserController extends AppController {
    public function delete($id) {
        // delete code goes here, and then...
        if ($this->referer() != '/') {
            return $this->redirect($this->referer());
        }
        return $this->redirect(array('action' => 'index'));
    }
}
```

- 이렇게 작성 가능함

```php
class UserController extends AppController {
    public function delete($id) {
        // delete code goes here, and then...
        return $this->redirect(
            $this->referer(array('action' => 'index'))
        );
    }
}
```

- `$default` 미지정 시 도메인 루트 '/'가 기본값
- `$local`이 `true`면 referer를 로컬 서버로 제한함

##### `Controller::disableCache()`

- 사용자 **브라우저**에 현재 요청 결과를 캐시하지 말라고 알림
- 뷰 캐싱과는 다른 개념임
- 전송되는 헤더

```
Expires: Mon, 26 Jul 1997 05:00:00 GMT
Last-Modified: [current datetime] GMT
Cache-Control: no-store, no-cache, must-revalidate
Cache-Control: post-check=0, pre-check=0
Pragma: no-cache
```

##### `Controller::postConditions(array $data, mixed $op, string $bool, boolean $exclusive)`

- POST된 모델 데이터(HtmlHelper 호환 입력)를 모델 find 조건으로 변환함
- 검색 로직을 빠르게 만드는 지름길임

```php
public function index() {
    $conditions = $this->postConditions($this->request->data);
    $orders = $this->Order->find('all', compact('conditions'));
    $this->set('orders', $orders);
}
```

- `$this->request->data['Order']['destination']`이 "Old Towne Bakery"면 `array('Order.destination' => 'Old Towne Bakery')`로 변환됨
- 두 번째 파라미터로 항목별 SQL 연산자 지정 가능

```php
/*
Contents of $this->request->data
array(
    'Order' => array(
        'num_items' => '4',
        'referrer' => 'Ye Olde'
    )
)
*/

// Let's get orders that have at least 4 items and contain 'Ye Olde'
$conditions = $this->postConditions(
    $this->request->data,
    array(
        'num_items' => '>=',
        'referrer' => 'LIKE'
    )
);
$orders = $this->Order->find('all', compact('conditions'));
```

- 세 번째 파라미터: 조건 사이에 쓸 SQL 불리언 연산자 ('AND', 'OR', 'XOR')
- 마지막 파라미터가 true이고 `$op`가 배열이면, `$op`에 없는 필드는 결과 조건에서 제외됨

##### `Controller::paginate()`

- 모델에서 가져온 결과를 페이지네이션함
- 페이지 크기, find 조건 등 지정 가능 → 아래 Pagination 절 참고

##### `Controller::requestAction(string $url, array $options)`

- 어느 위치에서든 컨트롤러 액션을 호출하고 그 결과 데이터를 반환함
- `$url`: CakePHP 상대 URL (`/controllername/actionname/params`)
- 추가 데이터는 `$options` 배열로 전달
- 참고: `requestAction($url, array('return'))`로 완전히 렌더링된 뷰를 받을 수 있음
  - 컨트롤러 메서드에서 `return` 옵션을 쓰면 script, CSS 태그가 제대로 동작하지 않을 수 있음
- 경고: 캐싱 없이 쓰면 성능이 나빠질 수 있음, 컨트롤러나 모델에서 쓰는 것은 거의 적절하지 않음
- (캐시된) 엘리먼트와 함께 쓰는 것이 가장 적합함 → 렌더링 전에 엘리먼트용 데이터를 가져오는 방식
- 예: 레이아웃에 "최신 댓글" 엘리먼트 넣기

```php
// Controller/CommentsController.php
class CommentsController extends AppController {
    public function latest() {
        if (empty($this->request->params['requested'])) {
            throw new ForbiddenException();
        }
        return $this->Comment->find(
            'all',
            array('order' => 'Comment.created DESC', 'limit' => 10)
        );
    }
}
```

- 메서드가 실제로 `requestAction()`에서 호출되었는지 항상 확인해야 함 → 안 그러면 URL로 직접 접근 가능해짐

```php
// View/Elements/latest_comments.ctp

$comments = $this->requestAction('/comments/latest');
foreach ($comments as $comment) {
    echo $comment['Comment']['title'];
}
```

```php
echo $this->element('latest_comments');
```

- 엘리먼트 캐싱으로 불필요한 처리를 방지함

```php
echo $this->element('latest_comments', array(), array('cache' => true));
```

- 캐시된 엘리먼트 뷰 파일이 유효한 동안 `requestAction()` 호출은 일어나지 않음
- 배열 기반 URL도 받음 → `Router::url()`을 거치지 않아 성능 향상 가능

```php
echo $this->requestAction(
    array('controller' => 'articles', 'action' => 'featured'),
    array('return')
);
```

- 배열 URL 사용 시 named/passed 파라미터는 두 번째 배열에 올바른 키로 감싸 넣어야 함
  - `requestAction()`은 두 번째 파라미터 배열을 `Controller::params`와 병합하고, named 배열을 'named' 키에 명시적으로 넣지 않기 때문임

```php
echo $this->requestAction('/articles/featured/limit:3');
echo $this->requestAction('/articles/view/5');
```

- 배열로 쓰면 다음과 같음

```php
echo $this->requestAction(
    array('controller' => 'articles', 'action' => 'featured'),
    array('named' => array('limit' => 3))
);

echo $this->requestAction(
    array('controller' => 'articles', 'action' => 'view'),
    array('pass' => array(5))
);
```

- 참고: 다른 곳과 달리 `requestAction()`은 배열 URL과 문자열 URL을 다르게 취급함
- 배열 URL을 쓸 때는 요청 액션에 필요한 **모든** 파라미터(`$this->request->data` 포함)를 지정해야 함

##### `Controller::loadModel(string $modelClass, mixed $id)`

- 컨트롤러 기본 모델이나 연관 모델이 아닌 모델을 쓸 때 유용함

```php
$this->loadModel('Article');
$recentArticles = $this->Article->find(
    'all',
    array('limit' => 5, 'order' => 'Article.created DESC')
);

$this->loadModel('User', 2);
$user = $this->User->read();
```

### 컨트롤러 속성

- 전체 목록: [CakePHP API](https://api.cakephp.org/2.x/class-Controller.html)

#### `$name`

- 컨트롤러 이름을 지정함
- 보통 주 모델의 복수형임
- 생략 가능하지만 지정하면 CakePHP가 inflect하는 비용을 줄임

```php
// $name controller attribute usage example
class RecipesController extends AppController {
   public $name = 'Recipes';
}
```

#### `$components`, `$helpers`, `$uses`

- 현재 컨트롤러와 함께 쓸 헬퍼, 컴포넌트, 모델을 지정함
- `$components`, `$uses`로 지정한 클래스 → 컨트롤러의 클래스 변수로 사용 가능 (`$this->ModelName`)
- `$helpers`로 지정한 클래스 → 뷰에서 객체 참조 변수로 사용 가능 (`$this->{$helpername}`)
- 참고
  - 컨트롤러는 기본적으로 주 모델에 접근 가능함
    - `RecipesController` → `$this->Recipe`, `ProductsController` → `$this->Product`
  - `$uses`로 추가 모델을 지정할 때는 현재 컨트롤러의 모델 이름도 포함해야 함
  - 모델을 쓰지 않으려면 `public $uses = array()`
    - 대응 모델 파일 없이 컨트롤러 사용 가능
    - 단, `AppController`에 정의된 모델은 여전히 로드됨
  - `false`로 하면 `AppController`의 모델까지 포함해 아무 모델도 로드하지 않음
  - 2.1에서 변경: `$uses`의 기본값이 바뀌었고 `false` 처리 방식도 달라짐
- `HtmlHelper`, `FormHelper`, `SessionHelper`, `SessionComponent`는 기본으로 사용 가능함
  - `AppController`에서 `$helpers`를 직접 정의하면 `HtmlHelper`, `FormHelper`를 포함시켜야 기본 사용이 유지됨

```php
class RecipesController extends AppController {
    public $uses = array('Recipe', 'User');
    public $helpers = array('Js');
    public $components = array('RequestHandler');
}
```

- 각 변수는 상속된 값과 병합되므로 `AppController`에 선언된 것(예: `FormHelper`)을 다시 선언할 필요 없음
- `$components`에도 설정값 전달 가능 → 아래 "컴포넌트 설정" 참고

#### 기타 속성

- `$cacheAction`
  - 전체 페이지 캐싱의 기간 등 정보를 정의함
  - 자세한 내용은 `CacheHelper` 문서 참고
- `$paginate`
  - 하위 호환용 deprecated 속성임
  - 사용하면 `PaginatorComponent`를 로드하고 설정함
  - 일반 컴포넌트 설정 방식으로 바꾸는 것이 권장됨

```php
class ArticlesController extends AppController {
    public $components = array(
        'Paginator' => array(
            'Article' => array(
                'conditions' => array('published' => 1)
            )
        )
    );
}
```

## Pages 컨트롤러

> 원문: https://book.cakephp.org/2/en/controllers/pages-controller.html

- CakePHP는 기본 컨트롤러 `PagesController.php`를 제공함
- 정적 콘텐츠를 제공하는 단순하고 선택적인 컨트롤러임
- 설치 후 보이는 홈 페이지가 이 컨트롤러로 생성됨
- `app/View/Pages/about_us.ctp`를 만들면 `http://example.com/pages/about_us`로 접근 가능함
- 필요에 맞게 자유롭게 수정 가능함
- console 유틸리티로 앱을 bake하면 `app/Controller/`에 생성됨
  - `lib/Cake/Console/Templates/skel/Controller/PagesController.php`에서 복사할 수도 있음
- 2.1에서 변경: 2.0에서는 `lib/Cake`의 일부였으나 2.1부터 코어에서 빠지고 app 폴더에 포함됨
- 경고: 향후 코어 업데이트 문제를 피하려면 `lib/Cake` 아래 파일은 절대 직접 수정하지 말 것

## Request와 Response 객체

> 원문: https://book.cakephp.org/2/en/controllers/request-response.html

- 2.0에서 새로 도입된 객체임
- 이전 버전에서는 배열로 표현되었고 관련 메서드가 `RequestHandlerComponent`, `Router`, `Dispatcher`, `Controller`에 흩어져 있었음
- 요청 정보에 대한 권위 있는 단일 객체가 없었음 → 2.0부터 `CakeRequest`, `CakeResponse`가 이 역할을 함

### CakeRequest

- CakePHP의 기본 요청 객체임
- 요청 데이터를 조회하고 다루는 기능을 한곳에 모음
- 요청마다 하나의 `CakeRequest`가 생성되어 요청 데이터를 쓰는 여러 계층에 참조로 전달됨
- 기본적으로 `$this->request`에 할당되며 컨트롤러, 뷰, 헬퍼에서 사용 가능함
- 컴포넌트에서는 컨트롤러 참조를 통해 접근 가능함
- 주요 역할
  - GET, POST, FILES 배열을 익숙한 데이터 구조로 가공
  - 요청 관련 환경 정보 제공: 전송된 헤더, 클라이언트 IP, 서버의 서브도메인/도메인 정보 등
  - 요청 파라미터를 배열 인덱스와 객체 속성 모두로 접근 가능하게 함

#### 요청 파라미터 접근

- 세 가지 인터페이스 제공: 객체 속성, 배열 인덱스, `$this->request->params`

```php
$this->request->controller;
$this->request['controller'];
$this->request->params['controller'];
```

- 모두 같은 값에 접근함 → 기존 애플리케이션의 마이그레이션을 쉽게 하기 위해 여러 방식을 제공함
- 모든 라우트 엘리먼트(Route Elements)는 이 인터페이스로 접근함
- Passed Arguments와 Named Parameters도 request 객체에서 접근 가능함

```php
// Passed arguments
$this->request->pass;
$this->request['pass'];
$this->request->params['pass'];

// named parameters
$this->request->named;
$this->request['named'];
$this->request->params['named'];
```

- CakePHP가 내부적으로 사용하는 주요 파라미터
  - `plugin`: 요청을 처리하는 플러그인, 플러그인이 없으면 null
  - `controller`: 현재 요청을 처리하는 컨트롤러
  - `action`: 현재 요청을 처리하는 액션
  - `prefix`: 현재 액션의 prefix (Prefix Routing 참고)
  - `bare`: `requestAction()`에서 bare 옵션으로 요청했을 때 존재함, bare 요청은 레이아웃을 렌더링하지 않음
  - `requested`: 액션이 `requestAction()`에서 호출되었을 때 존재하며 true

#### 쿼리 스트링 파라미터 접근

- `CakeRequest::$query`로 읽음

```php
// URL is /posts/index?page=1&sort=title
$this->request->query['page'];

// You can also access it via an array
// Note: BC accessor, will be deprecated in future versions
$this->request['url']['page'];
```

- `CakeRequest::query()`를 쓰면 에러 없이 읽을 수 있음 → 없는 키는 `null` 반환

```php
$foo = $this->request->query('value_that_does_not_exist');
// $foo === null
```

#### POST 데이터 접근

- 모든 POST 데이터는 `CakeRequest::$data`로 접근함
- `data` 접두사가 붙은 폼 데이터는 접두사가 제거됨

```php
// An input with a name attribute equal to 'data[MyModel][title]'
// is accessible at
$this->request->data['MyModel']['title'];
```

- `CakeRequest::data()`로 에러 없이 읽기 가능 → 없는 키는 `null`

```php
$foo = $this->request->data('Value.that.does.not.exist');
// $foo == null
```

#### PUT, DELETE 데이터 접근 (2.2+)

- REST 서비스에서는 `PUT`, `DELETE` 요청으로 데이터를 받는 경우가 많음
- 2.2부터 `PUT`, `DELETE` 요청의 `application/x-www-form-urlencoded` 본문이 자동 파싱되어 `$this->data`에 설정됨
- JSON, XML은 아래 방식 사용

#### XML, JSON 데이터 접근

- REST 애플리케이션은 URL 인코딩되지 않은 본문을 주고받는 경우가 많음
- `CakeRequest::input()`으로 어떤 형식이든 읽을 수 있음
- 디코딩 함수를 넘기면 역직렬화된 결과를 받음

```php
// Get JSON encoded data submitted to a PUT/POST action
$data = $this->request->input('json_decode');
```

- 디코딩 함수에 추가 파라미터 전달 가능 (예: `json_decode`의 'as array', XML → DOMDocument)

```php
// Get Xml encoded data submitted to a PUT/POST action
$data = $this->request->input('Xml::build', array('return' => 'domdocument'));
```

#### 경로 정보 접근

- `CakeRequest::$base`, `CakeRequest::$webroot`
  - URL 생성에 유용함
  - 애플리케이션이 하위 디렉터리에 있는지 판단할 때 유용함

#### 요청 검사

- 과거에는 `RequestHandlerComponent`가 필요했던 요청 조건 검사가 `CakeRequest`로 옮겨짐

```php
$this->request->is('post');
$this->request->isPost(); // deprecated
```

- 두 호출 모두 같은 값을 반환함
- `RequestHandlerComponent`의 해당 메서드는 아직 남아 있지만 deprecated, 3.0.0에서 제거 예정
- `CakeRequest::addDetector()`로 새 detector 추가 가능
- detector 종류 4가지
  - 환경 값 비교: `env()`로 가져온 값과 지정 값의 일치 비교
  - 패턴 값 비교: `env()` 값을 정규식과 비교
  - 옵션 기반 비교: 옵션 목록으로 정규식을 만듦, 이미 정의된 옵션 detector를 다시 추가하면 옵션이 병합됨
  - 콜백 detector: 'callback' 타입으로 검사, 콜백은 request 객체를 유일한 파라미터로 받음

```php
// Add an environment detector.
$this->request->addDetector(
    'post',
    array('env' => 'REQUEST_METHOD', 'value' => 'POST')
);

// Add a pattern value detector.
$this->request->addDetector(
    'iphone',
    array('env' => 'HTTP_USER_AGENT', 'pattern' => '/iPhone/i')
);

// Add an option detector.
$this->request->addDetector('internalIp', array(
    'env' => 'CLIENT_IP',
    'options' => array('192.168.0.101', '192.168.0.100')
));

// Add a callback detector. Can either be an anonymous function
// or a regular callable.
$this->request->addDetector(
    'awesome',
    array('callback' => function ($request) {
        return isset($request->awesome);
    })
);
```

- 서브도메인 처리를 돕는 `domain()`, `subdomains()`, `host()` 메서드도 제공함
- 내장 detector
  - `is('get')`: GET 요청 여부
  - `is('put')`: PUT 요청 여부
  - `is('post')`: POST 요청 여부
  - `is('delete')`: DELETE 요청 여부
  - `is('head')`: HEAD 요청 여부
  - `is('options')`: OPTIONS 요청 여부
  - `is('ajax')`: X-Requested-With = XMLHttpRequest 여부
  - `is('ssl')`: SSL 요청 여부
  - `is('flash')`: User-Agent가 Flash인지 여부
  - `is('mobile')`: 일반적인 모바일 에이전트 목록에 해당하는지 여부

#### CakeRequest와 RequestHandlerComponent

- `CakeRequest`가 제공하는 기능 상당수가 원래 `RequestHandlerComponent` 영역이었음
- 2.0부터 `RequestHandlerComponent`는 `CakeRequest` 위에 편의 기능(sugar) 계층을 제공함
  - 예: 콘텐츠에 따른 레이아웃, 뷰 전환
- 유틸리티와 편의 기능을 분리해 원하는 것만 고를 수 있음

#### 요청의 기타 정보

- `$this->request->webroot`: webroot 디렉터리
- `$this->request->base`: base 경로
- `$this->request->here`: 현재 요청의 전체 주소
- `$this->request->query`: 쿼리 스트링 파라미터

#### CakeRequest API

- `domain($tldLength = 1)`: 애플리케이션이 실행 중인 도메인 이름 반환
- `subdomains($tldLength = 1)`: 서브도메인을 배열로 반환
- `host()`: 애플리케이션 호스트 반환
- `method()`: 요청 HTTP 메서드 반환
- `onlyAllow($methods)`
  - 허용 HTTP 메서드 지정, 불일치 시 `MethodNotAllowedException` 발생
  - 405 응답에 전달한 메서드로 `Allow` 헤더 포함
  - 2.3에서 추가, 2.5에서 deprecated → `allowMethod()` 사용
- `allowMethod($methods)`
  - `onlyAllow()`와 동일 동작
  - 2.5에서 추가 (2.5.2에서 사용 가능)
- `referer($local = false)`: 요청의 referer 주소 반환
- `clientIp($safe = true)`: 현재 방문자 IP 반환
- `header($name)`: 요청의 `HTTP_*` 헤더 접근

```php
$this->request->header('User-Agent');
```

- `input($callback, [$options])`: 요청 본문을 읽고 선택적으로 디코딩 함수에 통과시킴

```php
$this->request->input('json_decode');
```

- `data($name)`: dot 표기법으로 요청 데이터 읽기/수정, 체이닝 가능

```php
// Modify some request data, so you can prepopulate some form fields.
$this->request->data('Post.title', 'New post')
    ->data('Comment.1.author', 'Mark');

// You can also read out data.
$value = $this->request->data('Post.title');
```

- `query($name)`: dot 표기법으로 URL 쿼리 데이터 접근 (2.3에서 추가)

```php
// URL is /posts/index?page=1&sort=title
$value = $this->request->query('page');
```

- `is($type)`: 요청이 특정 조건에 맞는지 검사, 내장 규칙과 `addDetector()` 규칙 사용
- `addDetector($name, $options)`: `is()`에 쓸 detector 추가
- `accepts($type = null)`: 클라이언트가 받는 콘텐츠 타입 조회 또는 특정 타입 수용 여부 확인

```php
$this->request->accepts();
```

```php
$this->request->accepts('application/json');
```

- `static acceptLanguage($language = null)`: 클라이언트가 받는 언어 목록 조회 또는 특정 언어 수용 여부 확인

```php
CakeRequest::acceptLanguage();
```

```php
CakeRequest::acceptLanguage('es-es');
```

- `param($name)`: `$request->params` 값을 안전하게 읽음, `isset()`/`empty()` 호출 불필요 (2.4에서 추가)
- 속성
  - `data`: POST 데이터 배열, `data()`로 notice 없이 읽기 가능
  - `query`: 쿼리 스트링 파라미터 배열
  - `params`: 라우트 엘리먼트와 요청 파라미터 배열
  - `here`: 현재 요청 URI
  - `base`: 애플리케이션 base 경로, 하위 디렉터리가 아니면 보통 `/`
  - `webroot`: 현재 webroot

### CakeResponse

- CakePHP의 기본 응답 클래스임
- HTTP 응답 생성 기능을 캡슐화함
- mock/stub이 가능해 전송될 헤더를 검사할 수 있으므로 테스트에도 도움이 됨
- `Controller`, `RequestHandlerComponent`, `Dispatcher`에 있던 메서드를 통합함 → 이전 메서드는 deprecated
- 주요 역할
  - 리다이렉트 헤더 전송
  - Content-Type 헤더 전송
  - 임의 헤더 전송
  - 응답 본문 전송

#### 응답 클래스 교체

- 기본은 `CakeResponse`
- 애플리케이션 전용 클래스로 바꾸려면 `app/webroot/index.php`에서 `CakeResponse`를 교체함 → 모든 컨트롤러가 `CustomResponse` 사용
- 컨트롤러에서 `$this->response`를 설정해 인스턴스를 교체할 수도 있음
- 테스트 시 `header()`와 상호작용하는 메서드를 stub할 때 유용함

#### 콘텐츠 타입 다루기

- `CakeResponse::type()`으로 응답 Content-Type 제어
- 내장되지 않은 타입도 `type()`으로 매핑 가능

```php
// Add a vCard type
$this->response->type(array('vcf' => 'text/v-card'));

// Set the response Content-Type to vcard.
$this->response->type('vcf');
```

- 보통 컨트롤러 `beforeFilter()`에서 추가 타입을 매핑함 → `RequestHandlerComponent`의 자동 뷰 전환 기능 활용 가능

#### 파일 전송

- 2.3 이전에는 `MediaView` 사용
- 2.3부터 `MediaView`는 deprecated, `CakeResponse::file()` 사용

```php
public function sendFile($id) {
    $file = $this->Attachment->getFile($id);
    $this->response->file($file['path']);
    // Return response object to prevent controller from trying to render
    // a view
    return $this->response;
}
```

- 파일 경로를 전달해야 함
- `CakeResponse::$_mimeTypes`에 있는 알려진 타입이면 적절한 Content-Type 헤더를 보냄
- 새 타입은 `file()` 호출 전에 `type()`으로 추가 가능
- 브라우저 표시 대신 다운로드 강제

```php
$this->response->file(
    $file['path'],
    array('download' => true, 'name' => 'foo')
);
```

#### 문자열을 파일로 전송

- 디스크에 없는 파일(문자열로 즉석 생성한 pdf, ics 등)로 응답 가능

```php
public function sendIcs() {
    $icsString = $this->Calendar->generateIcs();
    $this->response->body($icsString);
    $this->response->type('ics');

    //Optionally force file download
    $this->response->download('filename_for_download.ics');

    // Return response object to prevent controller from trying to render
    // a view
    return $this->response;
}
```

#### 헤더 설정

- `CakeResponse::header()` 사용, 여러 파라미터 형태 지원

```php
// Set a single header
$this->response->header('Location', 'http://example.com');

// Set multiple headers
$this->response->header(array(
    'Location' => 'http://example.com',
    'X-Extra' => 'My header'
));

$this->response->header(array(
    'WWW-Authenticate: Negotiate',
    'Content-type: application/pdf'
));
```

- 같은 헤더를 여러 번 설정하면 이전 값을 덮어씀
- `header()` 호출 시점에 전송되지 않고 실제 응답 전송 시까지 버퍼링됨
- 2.4에서 추가: `CakeResponse::location()`으로 리다이렉트 location 헤더를 직접 설정/조회 가능

#### 브라우저 캐싱

- 캐시 금지: `CakeResponse::disableCache()`

```php
public function index() {
    // do something.
    $this->response->disableCache();
}
```

- 경고: SSL 도메인에서 IE로 파일 다운로드 시 `disableCache()`를 쓰면 에러가 날 수 있음
- 캐시 지시: `CakeResponse::cache()`

```php
public function index() {
    //do something
    $this->response->cache('-1 minute', '+5 days');
}
```

- 위 예는 클라이언트에 5일간 캐시하라고 지시함
- 첫 번째 인자 → `Last-Modified` 값
- 두 번째 인자 → `Expires` 헤더와 `max-age` 지시어
- Cache-Control의 `public` 지시어도 설정됨

#### HTTP 캐시 세부 조정

- HTTP 캐시는 애플리케이션 속도를 높이는 가장 쉬운 방법 중 하나임
- 수정 시간, 엔터티 태그 같은 헤더만 설정해 클라이언트가 캐시 사본 사용 여부를 판단하도록 도움
- 캐싱/무효화 로직을 직접 짜지 않고 HTTP의 두 모델(만료 expiration, 검증 validation)을 사용함
- `cache()` 외에도 여러 메서드로 브라우저나 리버스 프록시 캐싱용 헤더를 조정 가능함

##### Cache-Control 헤더 (2.1+)

- 만료 모델에서 사용, 브라우저/프록시의 캐시 사용 방식을 바꾸는 여러 지시어를 담음

```
Cache-Control: private, max-age=3600, must-revalidate
```

- `CakeResponse::sharable()`
  - 응답을 여러 사용자/클라이언트가 공유 가능한지 지정 → `public`/`private` 부분 제어
  - private: 응답의 전부 또는 일부가 단일 사용자용임
  - 공유 캐시를 활용하려면 public으로 설정해야 함
  - 두 번째 파라미터: `max-age` (초 단위, 이후 응답은 신선하지 않은 것으로 간주)

```php
public function view() {
    ...
    // set the Cache-Control as public for 3600 seconds
    $this->response->sharable(true, 3600);
}

public function my_data() {
    ...
    // set the Cache-Control as private for 3600 seconds
    $this->response->sharable(false, 3600);
}
```

- `Cache-Control`의 각 지시어를 설정하는 개별 메서드도 제공함

##### Expires 헤더 (2.1+)

- 응답이 더 이상 신선하지 않게 되는 일시 지정
- `CakeResponse::expires()` 사용

```php
public function view() {
    $this->response->expires('+5 days');
}
```

- `DateTime` 인스턴스나 `DateTime`이 파싱 가능한 문자열도 받음

##### Etag 헤더 (2.1+)

- 콘텐츠가 자주 바뀔 때 쓰는 캐시 검증 방식임
- 클라이언트는 캐시를 저장하되, 매번 리소스 변경 여부를 애플리케이션에 물어봄
- 이미지 등 정적 리소스에 흔히 사용됨
- `etag()`(entity tag)는 리소스를 고유하게 식별하는 문자열임 (파일 체크섬과 유사)
- 활용하려면 `checkNotModified()`를 직접 호출하거나 `RequestHandlerComponent`를 포함해야 함

```php
public function index() {
    $articles = $this->Article->find('all');
    $this->response->etag($this->Article->generateHash($articles));
    if ($this->response->checkNotModified($this->request)) {
        return $this->response;
    }
    ...
}
```

##### Last-Modified 헤더 (2.1+)

- 검증 모델에서 리소스가 마지막으로 수정된 일시를 알림
- 활용하려면 `checkNotModified()` 직접 호출 또는 `RequestHandlerComponent` 포함

```php
public function view() {
    $article = $this->Article->find('first');
    $this->response->modified($article['Article']['modified']);
    if ($this->response->checkNotModified($this->request)) {
        return $this->response;
    }
    ...
}
```

##### Vary 헤더

- 같은 URL로 다른 콘텐츠를 제공할 때 사용 (다국어 페이지, 브라우저별 HTML 등)

```php
$this->response->vary('User-Agent');
$this->response->vary('Accept-Encoding', 'User-Agent');
$this->response->vary('Accept-Language');
```

#### CakeResponse와 테스트

- 컨트롤러와 컴포넌트 테스트가 쉬워지는 것이 큰 장점임
- 컨트롤러/컴포넌트가 `CakeResponse`에 위임하므로 객체 하나만 mock하면 됨

```php
public function testSomething() {
    $this->controller->response = $this->getMock('CakeResponse');
    $this->controller->response->expects($this->once())->method('header');
    // ...
}
```

- CLI에서 헤더 설정 시 발생하는 'headers sent' 에러를 mock으로 피할 수 있음

#### CakeResponse API

- `header($header = null, $value = null)`: 응답과 함께 보낼 헤더를 하나 이상 직접 설정
- `location($url = null)`: 리다이렉트 location 헤더 설정/조회 (2.4에서 추가)

```php
// Set the redirect location
$this->response->location('http://example.com');

// Get the current redirect location header
$location = $this->response->location();
```

- `charset($charset = null)`: 응답 charset 설정
- `type($contentType = null)`: 응답 Content-Type 설정, 별칭 또는 전체 타입 이름 사용 가능
- `cache($since, $time = '+1 day')`: 캐싱 헤더 설정
- `disableCache()`: 클라이언트 캐싱 금지 헤더 설정
- `sharable($public = null, $time = null)`: `Cache-Control`을 public/private로, 선택적으로 `max-age` 설정 (2.1에서 추가)
- `expires($time = null)`: `Expires` 헤더 설정 (2.1에서 추가)
- `etag($tag = null, $weak = false)`: `Etag` 헤더 설정 (2.1에서 추가)
- `modified($time = null)`: `Last-Modified` 헤더를 올바른 형식으로 설정 (2.1에서 추가)
- `checkNotModified(CakeRequest $request)` (2.1에서 추가)
  - 요청과 응답의 캐시 헤더를 비교해 여전히 신선한지 판단
  - 신선하면 응답 본문을 지우고 `304 Not Modified` 전송
- `compress()`: gzip 압축 활성화
- `download($filename)`: 응답을 첨부 파일로 보내고 파일명 지정
- `statusCode($code = null)`: 응답 상태 코드 설정
- `body($content = null)`: 응답 본문 설정
- `send()`: 설정한 헤더와 본문 전송, 요청 끝에 `Dispatcher`가 자동 호출함
- `file($path, $options = array())`: 파일의 `Content-Disposition`을 표시용/다운로드용으로 설정 (2.3에서 추가)

## 컴포넌트 (Components)

> 원문: https://book.cakephp.org/2/en/controllers/components.html

- 컴포넌트는 컨트롤러 간에 공유되는 로직 패키지임
- 코어 컴포넌트를 쓰거나 직접 만들 수 있음
- 컨트롤러 사이에 코드를 복사하고 싶어진다면 컴포넌트로 만드는 것을 고려해야 함
- 컨트롤러 코드를 깔끔하게 유지하고 프로젝트 간 코드 재사용이 가능해짐

### 컴포넌트 설정

- 코어 컴포넌트 상당수는 설정이 필요함 (예: Authentication, Cookie)
- 설정은 보통 `$components` 배열 또는 컨트롤러 `beforeFilter()`에서 함

```php
class PostsController extends AppController {
    public $components = array(
        'Auth' => array(
            'authorize' => array('controller'),
            'loginAction' => array(
                'controller' => 'users',
                'action' => 'login'
            )
        ),
        'Cookie' => array('name' => 'CookieMonster')
    );
```

- 모든 코어 컴포넌트가 이 방식의 설정을 지원함
- `beforeFilter()` 설정은 함수 결과를 컴포넌트 속성에 할당할 때 유용함

```php
public function beforeFilter() {
    $this->Auth->authorize = array('controller');
    $this->Auth->loginAction = array(
        'controller' => 'users',
        'action' => 'login'
    );

    $this->Cookie->name = 'CookieMonster';
}
```

- 일부 컴포넌트는 컨트롤러 `beforeFilter()` 실행 전에 설정이 필요함 → `$components` 배열에서 설정

```php
public $components = array(
    'DebugKit.Toolbar' => array('panels' => array('history', 'session'))
);
```

- 흔히 쓰는 설정: `className` → 컴포넌트 별칭(alias) 지정
  - `$this->Auth` 등 공통 컴포넌트 참조를 커스텀 구현으로 교체할 때 유용함

```php
// app/Controller/PostsController.php
class PostsController extends AppController {
    public $components = array(
        'Auth' => array(
            'className' => 'MyAuth'
        )
    );
}

// app/Controller/Component/MyAuthComponent.php
App::uses('AuthComponent', 'Controller/Component');

class MyAuthComponent extends AuthComponent {
    // Add your code to override the core AuthComponent
}
```

- 위 설정으로 컨트롤러의 `$this->Auth`가 `MyAuthComponent`를 가리킴
- 참고: 별칭은 다른 컴포넌트 내부를 포함해 해당 컴포넌트가 쓰이는 모든 곳의 인스턴스를 교체함

### 컴포넌트 사용

- 포함한 컴포넌트는 컨트롤러 속성으로 노출됨

```php
class PostsController extends AppController {
    public $components = array('Session', 'Cookie');

    public function delete() {
        if ($this->Post->delete($this->request->data('Post.id'))) {
            $this->Session->setFlash('Post deleted.');
            return $this->redirect(array('action' => 'index'));
        }
    }
```

- 참고: 모델과 컴포넌트는 같은 '네임스페이스'(컨트롤러 속성)를 공유함 → 같은 이름을 쓰지 말 것

#### 실행 중 컴포넌트 로드

- 모든 액션에서 필요하지 않은 컴포넌트는 Component Collection으로 런타임에 로드 가능함

```php
$this->OneTimer = $this->Components->load('OneTimer');
$this->OneTimer->getTime();
```

- 참고: 실행 중 로드한 컴포넌트는 `initialize` 메서드가 호출되지 않음 → 필요하면 로드 후 직접 호출해야 함

### 컴포넌트 콜백

- 컴포넌트도 요청 생명주기 콜백을 제공함 → 아래 Component API 참고

### 컴포넌트 만들기

- 예: 여러 곳에서 복잡한 수학 연산이 필요한 경우
- `app/Controller/Component/MathComponent.php` 생성

```php
App::uses('Component', 'Controller');

class MathComponent extends Component {
    public function doComplexOperation($amount1, $amount2) {
        return $amount1 + $amount2;
    }
}
```

- 참고: 모든 컴포넌트는 `Component`를 상속해야 함, 아니면 예외 발생

#### 컨트롤러에 포함하기

- 컨트롤러 `$components` 배열에 "Component"를 뺀 이름을 넣음
- 컨트롤러에 컴포넌트 이름의 속성이 자동 생성됨

```php
/* Make the new component available at $this->Math,
as well as the standard $this->Session */
public $components = array('Math', 'Session');
```

- `AppController`에 선언한 컴포넌트는 다른 컨트롤러와 병합되므로 다시 선언할 필요 없음
- 컴포넌트 생성자에 넘길 파라미터 지정 가능

```php
public $components = array(
    'Math' => array(
        'precision' => 2,
        'randomGenerator' => 'srand'
    ),
    'Session', 'Auth'
);
```

- precision, randomGenerator 배열이 `MathComponent::__construct()`의 두 번째 인자로 전달됨
- 컨벤션상 배열 키가 컴포넌트 public 속성과 같으면 해당 속성에 값이 설정됨

#### 컴포넌트 안에서 다른 컴포넌트 사용

- 컨트롤러와 같은 방식으로 `$components` 변수 사용

```php
// app/Controller/Component/CustomComponent.php
App::uses('Component', 'Controller');

class CustomComponent extends Component {
    // the other component your component uses
    public $components = array('Existing');

    public function initialize(Controller $controller) {
        $this->Existing->foo();
    }

    public function bar() {
        // ...
   }
}

// app/Controller/Component/ExistingComponent.php
App::uses('Component', 'Controller');

class ExistingComponent extends Component {

    public function foo() {
        // ...
    }
}
```

- 참고: 컨트롤러에 포함된 컴포넌트와 달리, 컴포넌트의 컴포넌트에는 콜백이 호출되지 않음

### Component API

- 기본 `Component` 클래스
  - `ComponentCollection`을 통해 다른 컴포넌트를 지연 로딩하는 메서드 제공
  - 설정의 공통 처리 제공
  - 모든 컴포넌트 콜백의 프로토타입 제공
- `__construct(ComponentCollection $collection, $settings = array())`
  - 기본 생성자
  - `$settings` 중 public 속성과 이름이 같은 값은 해당 속성에 설정됨

#### 콜백

- `initialize(Controller $controller)`: 컨트롤러 `beforeFilter` 전에 호출
- `startup(Controller $controller)`: 컨트롤러 `beforeFilter` 후, 현재 액션 실행 전에 호출
- `beforeRender(Controller $controller)`: 액션 로직 실행 후, 뷰와 레이아웃 렌더링 전에 호출
- `shutdown(Controller $controller)`: 브라우저로 출력 전송 전에 호출
- `beforeRedirect(Controller $controller, $url, $status=null, $exit=true)`
  - 컨트롤러 `redirect()` 호출 시, 실제 동작 전에 호출
  - false 반환 시 리다이렉트를 진행하지 않음
  - `$url`, `$status`, `$exit`는 컨트롤러 메서드와 같은 의미임
  - 문자열을 반환하면 리다이렉트할 URL로 해석됨
  - 'url' 키(선택적으로 'status', 'exit')를 가진 연관 배열 반환도 가능함

## 인증 (AuthComponent)

> 원문: https://book.cakephp.org/2/en/core-libraries/components/authentication.html

- `AuthComponent(ComponentCollection $collection, array $settings = array())`
- 사용자 식별, 인증, 인가는 대부분의 웹 애플리케이션에 필요함
- AuthComponent는 이를 플러그인 방식으로 제공함
- 인증(authentication) 객체와 인가(authorization) 객체를 조합해 유연하게 구성 가능함

### 먼저 읽을 것

- 인증 설정에는 users 테이블 정의, 모델/컨트롤러/뷰 생성 등 여러 단계가 필요함
- 단계별 내용은 Blog Tutorial의 인증 예제에서 다룸

### 인증 (Authentication)

- 제공된 자격 증명으로 사용자를 식별하고 본인이 맞는지 확인하는 과정임
- 보통 사용자명과 비밀번호를 알려진 사용자 목록과 대조함
- 내장 인증 방식
  - `FormAuthenticate`: 폼 POST 데이터 기반 인증, 보통 로그인 폼
  - `BasicAuthenticate`: Basic HTTP 인증
  - `DigestAuthenticate`: Digest HTTP 인증
- 기본값은 `FormAuthenticate`

#### 인증 타입 선택

- 웹 브라우저 사용자에게는 폼 기반 인증이 가장 쉬움
- API, 웹 서비스라면 basic 또는 digest 인증 고려
- basic과 digest의 차이는 주로 비밀번호 처리 방식임
  - basic: 사용자명과 비밀번호를 평문으로 전송 → SSL 없는 애플리케이션에 부적합
  - digest: 사용자명, 비밀번호 등의 digest 해시 사용 → SSL 없는 환경에 더 적합
- openid 같은 인증 시스템도 사용 가능하지만 코어에는 포함되지 않음

#### 인증 핸들러 설정

- `$this->Auth->authenticate`로 설정
- 하나 이상의 핸들러 설정 가능 → 여러 로그인 방식 지원
- 선언 순서대로 검사, 하나가 사용자를 식별하면 나머지는 검사하지 않음
- 예외를 던져 인증 전체를 중단할 수 있음 → 던진 예외는 직접 잡아서 처리해야 함
- `beforeFilter` 또는 `$components` 배열에서 설정

```php
// Basic setup
$this->Auth->authenticate = array('Form');

// Pass settings in
$this->Auth->authenticate = array(
    'Basic' => array('userModel' => 'Member'),
    'Form' => array('userModel' => 'Member')
);
```

- 중복을 줄이려면 `all` 키 사용 (`AuthComponent::ALL`로도 노출됨)

```php
// Pass settings in using 'all'
$this->Auth->authenticate = array(
    AuthComponent::ALL => array('userModel' => 'Member'),
    'Basic',
    'Form'
);
```

- 특정 객체에 넘긴 설정은 `all`의 같은 키를 덮어씀
- 코어 인증 객체 공통 설정 키
  - `fields`: 사용자 식별에 쓸 필드
  - `userModel`: 사용자 모델 이름, 기본값 User
  - `scope`: 사용자 조회/인증 시 추가 조건, 예: `array('User.is_active' => 1)`
  - `recursive`: `find()`에 넘길 recursive 값, 기본값 `0`
  - `contain`: 사용자 레코드 로드 시 Containable 옵션, 모델에 containable behavior가 붙어 있어야 함 (2.2에서 추가)
  - `passwordHasher`: 비밀번호 hasher 클래스, 기본값 `Simple` (2.4에서 추가)
  - `userFields`: `userModel`에서 가져올 필드 목록, 컬럼이 많은 테이블에서 세션에 모든 컬럼이 필요 없을 때 유용함, 기본은 전체 필드 (2.6+에서 추가, 2.5.2에서는 사용 불가)
- `$components` 배열에서 필드 설정

```php
// Pass settings in $components array
public $components = array(
    'Auth' => array(
        'authenticate' => array(
            'Form' => array(
                'fields' => array('username' => 'email')
            )
        )
    )
);
```

- 다른 Auth 설정 키(authError, loginAction 등)를 authenticate나 Form 안에 넣으면 안 됨 → authenticate 키와 같은 레벨에 둬야 함

```php
// Pass settings in $components array
public $components = array(
    'Auth' => array(
        'loginAction' => array(
            'controller' => 'users',
            'action' => 'login',
            'plugin' => 'users'
        ),
        'authError' => 'Did you really think you are allowed to see that?',
        'authenticate' => array(
            'Form' => array(
                'fields' => array(
                  'username' => 'my_user_model_username_field', //Default is 'username' in the userModel
                  'password' => 'my_user_model_password_field'  //Default is 'password' in the userModel
                )
            )
        )
    )
);
```

- Basic 인증 추가 설정
  - `realm`: 인증 대상 realm, 기본값 `env('SERVER_NAME')`
- Digest 인증 추가 설정
  - `realm`: 기본값 서버 이름
  - `nonce`: 인증에 쓰는 nonce, 기본값 `uniqid()`
  - `qop`: 기본값 auth, 현재 다른 값은 미지원
  - `opaque`: 클라이언트가 그대로 돌려줘야 하는 문자열, 기본값 `md5($settings['realm'])`

#### 사용자 식별과 로그인

- 과거에는 AuthComponent가 자동으로 로그인시켜 혼란이 있었음
- 2.0부터는 `$this->Auth->login()`을 직접 호출해야 함
- 연결된 인증 객체를 순서대로 검사, 하나가 식별하면 나머지는 검사하지 않음

```php
public function login() {
    if ($this->request->is('post')) {
        // Important: Use login() without arguments! See warning below.
        if ($this->Auth->login()) {
            return $this->redirect($this->Auth->redirectUrl());
            // Prior to 2.3 use
            // `return $this->redirect($this->Auth->redirect());`
        }
        $this->Flash->error(
            __('Username or password is incorrect')
        );
        // Prior to 2.7 use
        // $this->Session->setFlash(__('Username or password is incorrect'));
    }
}
```

- 인자 없이 `login()` 호출 → POST 데이터로 로그인 시도
  - 성공 시 마지막 방문 페이지 또는 `AuthComponent::$loginRedirect`로 리다이렉트
  - 실패 시 플래시 메시지 설정
- 2.5.2 기준 참고: `$this->Flash`는 2.7+이므로 2.5.2에서는 주석의 `$this->Session->setFlash()` 사용
- 경고: 2.x에서 `$this->Auth->login($this->request->data)`는 POST된 데이터가 무엇이든 그대로 로그인시킴
  - 1.3의 `$this->Auth->login($this->data)`는 먼저 사용자를 식별한 뒤 성공 시에만 로그인했음

##### Digest, Basic 인증으로 로그인

- 초기 POST나 폼이 필요 없으므로 basic/digest만 쓰면 로그인 액션이 필요 없음
- `AuthComponent::$sessionKey`를 false로 하면 세션에서 사용자 정보를 읽지 않음
- stateless 인증은 요청마다 자격 증명을 재검증함
  - 약간의 오버헤드가 있지만 쿠키 없이 로그인 가능함
- 참고: 2.4 이전
  - basic/digest만 써도 미인증 사용자가 보호 페이지 접근 시 login으로 리다이렉트되므로 login 액션이 필요함
  - `$sessionKey`를 false로 하면 에러 발생

#### 커스텀 인증 객체 만들기

- 인증 객체는 플러그인 방식이므로 앱이나 플러그인에 직접 만들 수 있음
- 예: OpenID 인증 객체 `app/Controller/Component/Auth/OpenidAuthenticate.php`

```php
App::uses('BaseAuthenticate', 'Controller/Component/Auth');

class OpenidAuthenticate extends BaseAuthenticate {
    public function authenticate(CakeRequest $request, CakeResponse $response) {
        // Do things for OpenID here.
        // Return an array of user if they could authenticate the user,
        // return false if not
    }
}
```

- 식별 실패 시 `false`, 성공 시 사용자 정보 배열 반환
- `BaseAuthenticate` 상속은 필수가 아님, `authenticate()` 메서드만 구현하면 됨
- `BaseAuthenticate`는 공통 헬퍼 메서드 제공
- stateless/쿠키 없는 인증을 지원하려면 `getUser()`도 구현 가능

#### 커스텀 인증 객체 사용

```php
$this->Auth->authenticate = array(
    'Openid', // app authentication object.
    'AuthBag.Combo', // plugin authentication object.
);
```

#### Stateless 인증 시스템 만들기

- `getUser()`를 구현하면 쿠키에 의존하지 않는 로그인 시스템 지원 가능
- 요청/환경 정보를 보고 사용자 신원을 확인함
- 예: HTTP Basic은 `$_SERVER['PHP_AUTH_USER']`, `$_SERVER['PHP_AUTH_PW']` 사용
- 요청마다 이 값으로 사용자를 재식별함
- 성공 시 사용자 정보 배열, 실패 시 `false` 반환

```php
public function getUser($request) {
    $username = env('PHP_AUTH_USER');
    $pass = env('PHP_AUTH_PW');

    if (empty($username) || empty($pass)) {
        return false;
    }
    return $this->_findUser($username, $pass);
}
```

- `_findUser()`는 `BaseAuthenticate`의 메서드로, 사용자명과 비밀번호로 사용자를 식별함

#### 미인증 요청 처리

- 미인증 사용자가 보호 페이지 접근 시, 체인의 마지막 인증 객체의 `unauthenticated()`가 먼저 호출됨
- 인증 객체가 응답/리다이렉트를 처리하고 `true`를 반환하면 추가 처리 없음
  - 따라서 `AuthComponent::$authenticate`에 지정하는 순서가 중요함
- null 반환 시 AuthComponent가 로그인 액션으로 리다이렉트
  - AJAX 요청이고 `AuthComponent::$ajaxLogin`이 지정되어 있으면 그 엘리먼트를 렌더링
  - 아니면 403 상태 코드 반환
- 참고: 2.4 이전 인증 객체에는 `unauthenticated()`가 없음

#### 인증 관련 플래시 메시지 표시

- Auth가 생성하는 세션 에러 메시지를 표시하려면 레이아웃에 코드 추가
- `app/View/Layouts/default.ctp`의 body, 가능하면 content_for_layout 줄 앞에 추가

```php
// CakePHP 2.7+
echo $this->Flash->render();
echo $this->Flash->render('auth');

// Prior to 2.7
echo $this->Session->flash();
echo $this->Session->flash('auth');
```

- 2.5.2에서는 "Prior to 2.7" 방식 사용
- `$this->Auth->flash`로 플래시 메시지 파라미터 설정
  - `element`: 사용할 엘리먼트, 기본값 'default'
  - `key`: 사용할 키, 기본값 'auth'
  - `params`: 추가 파라미터 배열, 기본값 array()
- `authError`로 인가 실패 시 에러 메시지 설정

```php
$this->Auth->authError = "This error shows up with the user tries to access" .
                            "a part of the website that is protected.";
```

- 2.4에서 변경: 로그인한 사용자에게만 인가 에러를 보이고 싶으면 boolean false로 메시지 표시를 억제 가능

```php
if (!$this->Auth->loggedIn()) {
    $this->Auth->authError = false;
}
```

#### 비밀번호 해싱

- AuthComponent는 더 이상 모든 비밀번호를 자동 해싱하지 않음
  - 검증 등 흔한 작업을 어렵게 만들었기 때문임
- 평문 비밀번호는 **절대** 저장하지 말고 저장 전 항상 해싱해야 함
- 2.4부터 해시 생성/검사를 password hasher 클래스에 위임함
  - 인증 객체의 `passwordHasher` 설정으로 지정
  - 클래스 이름 문자열, 또는 `className` 키와 생성자 설정을 담은 배열
- 기본 hasher `Simple`: sha1, sha256, md5 지원, 기본적으로 Security 클래스의 해시 타입 사용

```php
public $components = array(
    'Auth' => array(
        'authenticate' => array(
            'Form' => array(
                'passwordHasher' => array(
                    'className' => 'Simple',
                    'hashType' => 'sha256'
                )
            )
        )
    )
);
```

- 새 사용자 레코드 생성 시 모델 `beforeSave`에서 해싱

```php
App::uses('SimplePasswordHasher', 'Controller/Component/Auth');

class User extends AppModel {
    public function beforeSave($options = array()) {
        if (!empty($this->data[$this->alias]['password'])) {
            $passwordHasher = new SimplePasswordHasher(array('hashType' => 'sha256'));
            $this->data[$this->alias]['password'] = $passwordHasher->hash(
                $this->data[$this->alias]['password']
            );
        }
        return true;
    }
}
```

- `$this->Auth->login()` 호출 전에 비밀번호를 해싱할 필요는 없음 → 인증 객체가 각자 해싱함

#### bcrypt 사용

- 2.3에서 bcrypt(Blowfish) 해싱용 `BlowfishAuthenticate` 도입
- bcrypt 해시는 sha1보다 무차별 대입이 훨씬 어려움
- `BlowfishAuthenticate`는 2.4에서 deprecated → `BlowfishPasswordHasher` 추가
- 어떤 인증 클래스와도 사용 가능, `passwordHasher`만 지정하면 됨

```php
public $components = array(
    'Auth' => array(
        'authenticate' => array(
            'Form' => array(
                'passwordHasher' => 'Blowfish'
            )
        )
    )
);
```

##### Digest 인증용 비밀번호 해싱

- Digest 인증은 RFC 형식의 해시가 필요함 → `DigestAuthenticate`의 전용 해싱 함수 사용
- 다른 인증 방식과 함께 쓴다면 digest 비밀번호를 일반 해시와 별도 컬럼에 저장하는 것이 권장됨

```php
App::uses('DigestAuthenticate', 'Controller/Component/Auth');

class User extends AppModel {
    public function beforeSave($options = array()) {
        // make a password for digest auth.
        $this->data[$this->alias]['digest_hash'] = DigestAuthenticate::password(
            $this->data[$this->alias]['username'],
            $this->data[$this->alias]['password'],
            env('SERVER_NAME')
        );
        return true;
    }
}
```

- 참고: `DigestAuthenticate::password()`의 세 번째 파라미터는 `AuthComponent::$authenticate`에 설정한 'realm' 값과 같아야 함
  - 기본값 `env('SERVER_NAME')`
  - 여러 환경에서 같은 해시를 원하면 고정 문자열 사용 고려

#### 커스텀 password hasher 클래스

- `AbstractPasswordHasher`를 상속하고 추상 메서드 `hash()`, `check()` 구현

```php
App::uses('AbstractPasswordHasher', 'Controller/Component/Auth');

class CustomPasswordHasher extends AbstractPasswordHasher {
    public function hash($password) {
        // stuff here
    }

    public function check($password, $hashedPassword) {
        // stuff here
    }
}
```

#### 수동 로그인

- 가입 직후 등 사용자를 수동으로 로그인시켜야 할 때 `login()`에 사용자 데이터 전달

```php
public function register() {
    if ($this->User->save($this->request->data)) {
        $id = $this->User->id;
        $this->request->data['User'] = array_merge(
            $this->request->data['User'],
            array('id' => $id)
        );
        unset($this->request->data['User']['password']);
        $this->Auth->login($this->request->data['User']);
        return $this->redirect('/users/home');
    }
}
```

- 경고: login에 넘기는 배열에 새 사용자 id를 직접 추가해야 함 → 안 하면 user id 사용 불가
- 경고: password 필드를 unset한 뒤 넘겨야 함 → 안 하면 해싱되지 않은 채 세션에 저장됨

#### 로그인 사용자 접근

- `AuthComponent::user()`로 현재 로그인 사용자 정보 조회
- static 메서드로, AuthComponent 로드 후 어디서든 사용 가능함
- 인스턴스 메서드로도 호출 가능함

```php
// Use anywhere
AuthComponent::user('id')

// From inside a controller
$this->Auth->user('id');
```

#### 로그아웃

```php
public function logout() {
    return $this->redirect($this->Auth->logout());
}
```

- Digest, Basic 인증 사용자의 로그아웃은 모든 클라이언트에서 처리하기 어려움
  - 대부분 브라우저는 열려 있는 동안 자격 증명을 유지함
  - 일부 클라이언트는 401 상태 코드로 로그아웃 강제 가능
  - 인증 realm 변경도 일부 클라이언트에서 통하는 방법임

### 인가 (Authorization)

- 식별/인증된 사용자가 요청한 리소스에 접근할 수 있는지 확인하는 과정임
- 활성화하면 AuthComponent가 인가 핸들러를 자동 검사함
- 내장 인가 핸들러
  - `ActionsAuthorize`: AclComponent로 액션 단위 권한 검사
  - `CrudAuthorize`: AclComponent와 액션 → CRUD 매핑으로 리소스 권한 검사
  - `ControllerAuthorize`: 활성 컨트롤러의 `isAuthorized()`를 호출해 그 반환값으로 인가, 가장 단순한 방식

#### 인가 핸들러 설정

- `$this->Auth->authorize`로 설정, 하나 이상 가능
- 선언 순서대로 호출됨
- 핸들러 반환값
  - 검사 불가 또는 실패: false
  - 성공: true
- 하나가 통과할 때까지 순서대로 호출, 모두 실패하면 사용자는 이전 페이지로 리다이렉트됨
- 예외를 던져 인가 전체를 중단 가능, 던진 예외는 직접 처리해야 함

```php
// Basic setup
$this->Auth->authorize = array('Controller');

// Pass settings in
$this->Auth->authorize = array(
    'Actions' => array('actionPath' => 'controllers/'),
    'Controller'
);
```

- `all` 키(`AuthComponent::ALL`)도 사용 가능

```php
// Pass settings in using 'all'
$this->Auth->authorize = array(
    AuthComponent::ALL => array('actionPath' => 'controllers/'),
    'Actions',
    'Controller'
);
```

- 코어 인가 객체 설정 키
  - `actionPath`: `ActionsAuthorize`가 ACO 트리에서 컨트롤러 액션 ACO를 찾을 때 사용
  - `actionMap`: 액션 → CRUD 매핑, `CrudAuthorize` 등에서 사용
  - `userModel`: 사용자 정보가 있는 ARO/모델 노드 이름, ActionsAuthorize에서 사용

#### 커스텀 인가 객체 만들기

- 예: LDAP 인가 객체 `app/Controller/Component/Auth/LdapAuthorize.php`

```php
App::uses('BaseAuthorize', 'Controller/Component/Auth');

class LdapAuthorize extends BaseAuthorize {
    public function authorize($user, CakeRequest $request) {
        // Do things for LDAP here.
    }
}
```

- 접근 거부 또는 검사 불가 시 `false`, 접근 허용 시 `true` 반환
- `BaseAuthorize` 상속은 필수가 아님, `authorize()` 메서드만 구현하면 됨

```php
$this->Auth->authorize = array(
    'Ldap', // app authorize object.
    'AuthBag.Combo', // plugin authorize object.
);
```

#### 인가 미사용

- `$this->Auth->authorize = false;`로 내장 인가 객체를 쓰지 않음
- 기본값이 `authorize = false`
- 인가 스킴을 쓰지 않는다면 `beforeFilter`나 다른 컴포넌트에서 직접 인가를 확인해야 함

#### 액션 공개

- AuthComponent는 비관적(pessimistic)이며 기본적으로 접근을 거부함
- `AuthComponent::allow()`로 공개 액션 지정 → 로그인 검사와 인가 객체 검사를 하지 않음

```php
// Allow all actions. CakePHP 2.0 (deprecated).
$this->Auth->allow('*');

// Allow all actions. CakePHP 2.1 and later.
$this->Auth->allow();

// Allow only the view and index actions.
$this->Auth->allow('view', 'index');

// Allow only the view and index actions.
$this->Auth->allow(array('view', 'index'));
```

- 경고: 스캐폴딩 사용 시 allow all은 스캐폴드 메서드를 인식하지 못함 → 액션 이름을 명시해야 함
- 액션 이름은 원하는 만큼 나열하거나 배열로 전달 가능

#### 액션에 인가 요구

- 기본적으로 모든 액션은 인가가 필요함
- 공개로 만든 액션을 되돌리려면 `AuthComponent::deny()` 사용

```php
// remove one action
$this->Auth->deny('add');

// remove all the actions.
$this->Auth->deny();

// remove a group of actions.
$this->Auth->deny('add', 'edit');
$this->Auth->deny(array('add', 'edit'));
```

#### ControllerAuthorize 사용

- 컨트롤러 콜백에서 인가 검사를 처리함
- 인가가 매우 단순하거나, 모델+컴포넌트 조합으로 인가하면서 커스텀 인가 객체를 만들고 싶지 않을 때 적합함
- 콜백 이름은 항상 `isAuthorized()`, 사용자 접근 허용 여부를 boolean으로 반환
- 활성 사용자가 인자로 전달됨

```php
class AppController extends Controller {
    public $components = array(
        'Auth' => array('authorize' => 'Controller'),
    );
    public function isAuthorized($user = null) {
        // Any registered user can access public functions
        if (empty($this->request->params['admin'])) {
            return true;
        }

        // Only admins can access admin functions
        if (isset($this->request->params['admin'])) {
            return (bool)($user['role'] === 'admin');
        }

        // Default deny
        return false;
    }
}
```

- role = admin인 사용자만 admin prefix 액션에 접근 가능한 단순 인가 시스템임

#### ActionsAuthorize 사용

- AclComponent와 통합되어 요청마다 액션 단위의 세밀한 ACL 검사를 제공함
- 보통 DbAcl과 함께 써서 관리자가 앱에서 편집 가능한 동적 권한 시스템을 구성함
- IniAcl이나 커스텀 Acl 백엔드와도 조합 가능함

#### CrudAuthorize 사용

- AclComponent와 통합되어 요청을 CRUD 작업에 매핑함
- 매핑 결과를 AclComponent에서 특정 권한으로 검사함
- 예: `/posts/index` 요청
  - `index`의 기본 매핑은 `read` 권한 검사
  - Acl 검사는 `posts` 컨트롤러에 대한 `read` 권한
- 방문한 특정 액션보다 리소스에 대해 무엇을 하는지에 초점을 둔 권한 시스템 구성 가능함

#### CrudAuthorize의 액션 매핑

- 추가 메서드 매핑이 필요하면 `mapActions()` 사용
- AuthComponent에서 호출하면 설정된 모든 인가 객체에 위임됨

```php
$this->Auth->mapActions(array(
    'create' => array('register'),
    'view' => array('show', 'display')
));
```

- 키: 설정할 CRUD 권한, 값: 해당 권한에 매핑할 액션 배열

### AuthComponent API

- CakePHP 내장 인가/인증 메커니즘의 주 인터페이스임

#### 속성

- `$ajaxLogin`: 세션이 유효하지 않거나 만료된 상태에서 AJAX 요청 시 렌더링할 뷰 엘리먼트 이름 (선택)
- `$allowedActions`: 사용자 검증이 필요 없는 컨트롤러 액션
- `$authenticate`: 로그인 시 사용할 인증 객체 배열
- `$authError`: 접근 권한 없는 객체/액션에 접근 시 표시할 에러
  - 2.4에서 변경: boolean false로 표시 억제 가능
- `$authorize`: 요청마다 사용자 인가에 쓸 인가 객체 배열
- `$components`: AuthComponent가 사용하는 다른 컴포넌트
- `$flash`: Auth가 `FlashComponent::set()`으로 플래시 메시지를 만들 때 쓰는 설정
  - `element`: 기본값 'default'
  - `key`: 기본값 'auth'
  - `params`: 기본값 array()
- `$loginAction`: 로그인 처리 액션 URL (문자열 또는 배열), 기본값 `/users/login`
- `$loginRedirect`: 로그인 후 리다이렉트할 URL, 세션에 `Auth.redirect` 값이 있으면 무시됨
- `$logoutRedirect`: 로그아웃 후 기본 리다이렉트 액션
  - AuthComponent가 로그아웃 후 리다이렉트를 직접 하지는 않지만 `logout()`이 이 URL을 반환함
  - 기본값 `AuthComponent::$loginAction`
- `$unauthorizedRedirect`: 인가되지 않은 접근 처리 방식
  - 기본은 referrer URL, `$loginRedirect`, 또는 '/'로 리다이렉트
  - false면 리다이렉트 대신 `ForbiddenException` 발생
- `$request`: Request 객체
- `$response`: Response 객체
- `$sessionKey`: 현재 사용자 레코드를 저장하는 세션 키 이름, 미지정 시 "Auth.User"

#### 메서드

- `allow($action, [$action, ...])`
  - 하나 이상의 액션을 공개 액션으로 지정 → 인가 검사를 하지 않음
  - `'*'`는 현재 컨트롤러의 모든 액션을 공개로 지정 (2.0 방식)
  - 컨트롤러 `beforeFilter`에서 쓰는 것이 가장 좋음
- `constructAuthenticate()`: 설정된 인증 객체 로드
- `constructAuthorize()`: 설정된 인가 객체 로드
- `deny($action, [$action, ...])`
  - 공개로 지정했던 액션을 다시 비공개로 전환 → 인가 필요
  - `beforeFilter`에서 쓰는 것이 가장 좋음
- `identify($request, $response)`
  - 현재 요청 정보로 사용자를 식별함
  - `$response`: 인증 실패 시 헤더 전송에 사용 가능
- `initialize($Controller)`: 컨트롤러에서 사용할 AuthComponent 초기화
- `isAuthorized($user = null, $request = null)`
  - 설정된 인가 어댑터로 사용자 인가 여부 검사
  - 어댑터를 순서대로 검사, 하나라도 true면 인가됨
- `loggedIn()`: 현재 클라이언트가 로그인 사용자면 true
- `login($user)`
  - `$user`: 로그인할 사용자 데이터 배열
  - 수동 로그인 허용, 세션 값을 전달한 정보로 채움
  - 사용자를 넘기지 않으면 현재 요청 정보로 `identify()` 시도
- `logout()`: 현재 사용자를 로그아웃시키고 리다이렉트할 URL 문자열 반환
- `mapActions($map = array())`
  - 액션 이름을 CRUD 작업에 매핑, 컨트롤러 기반 인증에 사용
  - 호출 전에 authorize 속성을 설정해야 함 → 연결된 모든 인가 객체에 위임하기 때문임
- `static password($pass)`: 2.4에서 deprecated
- `redirect($url = null)`: 2.3에서 deprecated
- `redirectUrl($url = null)` (2.3에서 추가)
  - 파라미터 없으면 인증 리다이렉트 URL 반환
  - URL을 넘기면 로그인 후 이동할 목적지 설정
  - 저장된 값이 없으면 `$loginRedirect`로 대체
- `shutdown($Controller)`, `startup($Controller)`: 컴포넌트 콜백
- `static user($key = null)`
  - `$key`: 가져올 사용자 데이터 키, null이면 전체 사용자 데이터 반환
  - 인스턴스 메서드로도 호출 가능

```php
$id = $this->Auth->user('id');
```

- 로그인하지 않았거나 키가 없으면 null 반환

## 세션 (SessionComponent)

> 원문: https://book.cakephp.org/2/en/core-libraries/components/sessions.html

- `SessionComponent(ComponentCollection $collection, array $settings = array())`
- 페이지 요청 간에 클라이언트 데이터를 유지하는 방법을 제공함
- `$_SESSION`의 래퍼 역할과 관련 함수의 편의 메서드를 제공함
- 세션 설정 방법은 Session configuration 문서 참고

### 세션 데이터 다루기

- 기본 CRUD 기능과 사용자 피드백 메시지 생성 기능 포함
- `dot notation`으로 세션에 배열 구조 생성 가능
  - `User.username`은 다음을 가리킴

```text
array('User' => array(
    'username' => 'clark-kent@dailyplanet.com'
));
```

- 점은 중첩 배열을 나타내며, 이름/키를 받는 모든 Session 컴포넌트 메서드에 적용됨

#### `write($name, $value)`

- `$value`를 `$name`에 저장, `$name`은 점으로 구분된 배열 경로 가능

```php
$this->Session->write('Person.eyeColor', 'Green');
```

- Person => eyeColor 아래에 'Green' 저장

#### `read($name)`

- `$name`의 값 반환, `$name`이 null이면 세션 전체 반환

```php
$green = $this->Session->read('Person.eyeColor');
```

- 없는 데이터를 읽으면 null 반환

#### `consume($name)`

- 세션 값을 읽고 삭제함 → 읽기와 삭제를 한 번에 처리할 때 유용함

#### `check($name)`

- 세션 변수 설정 여부 확인, 존재하면 true, 없으면 false

#### `delete($name)`

- `$name`의 세션 데이터 삭제

```php
$this->Session->delete('Person.eyeColor');
```

- 'Green'과 eyeColor 인덱스는 없어지지만 Person은 남아 있음
- Person 전체를 삭제하려면

```php
$this->Session->delete('Person');
```

#### `destroy()`

- 세션 쿠키와 임시 파일 시스템의 모든 세션 데이터를 삭제함
- PHP 세션을 파괴한 뒤 새 세션을 생성함

```php
$this->Session->destroy();
```

### 알림 메시지 생성

#### `setFlash(string $message, string $element = 'default', array $params = array(), string $key = 'flash')`

- 2.7.0에서 deprecated → FlashComponent 사용 권장, 3.0.0에서 제거 예정
- 2.5.2에서는 이 메서드가 플래시 메시지의 표준 방식임
- 폼 처리나 데이터 확인 후 사용자에게 한 번 보여줄 알림 메시지(flash message)를 설정함
- `SessionHelper::flash()`로 표시함

```php
// In the controller.
$this->Session->setFlash('Your stuff has been saved.');
```

```php
// In the view.
echo $this->Session->flash();

// The above will output.
<div id="flashMessage" class="message">
    Your stuff has been saved.
</div>
```

- `$key`로 여러 메시지를 저장하고 따로 출력 가능 → 에러/성공 메시지를 다르게 표시

```php
// set a bad message.
$this->Session->setFlash('Something bad.', 'default', array(), 'bad');

// set a good message.
$this->Session->setFlash('Something good.', 'default', array(), 'good');
```

```php
// in a view.
echo $this->Session->flash('good');
echo $this->Session->flash('bad');
```

- `$element`: 메시지를 렌더링할 엘리먼트(`/app/View/Elements`) 지정, 엘리먼트 안에서 `$message`로 접근

```php
$this->Session->setFlash('Something custom!', 'flash_custom');
```

- `app/View/Elements/flash_custom.ctp`

```php
<div id="myCustomFlash"><?php echo h($message); ?></div>
```

- `$params`: 렌더링되는 레이아웃에 추가 뷰 변수 전달
  - "class"를 넣으면 `$this->Session->flash()` 출력 div에 클래스가 적용됨

```php
$this->Session->setFlash(
    'Example message text',
    'default',
    array('class' => 'example_class')
);
```

```php
<div id="flashMessage" class="example_class">Example message text</div>
```

- 플러그인 엘리먼트 사용 시 `$params`에 plugin 지정

```php
// Will use /app/Plugin/Comment/View/Elements/flash_no_spam.ctp
$this->Session->setFlash(
    'Message!',
    'flash_no_spam',
    array('plugin' => 'Comment')
);
```

- 참고: 기본적으로 플래시 메시지의 HTML은 이스케이프되지 않음 → 요청/사용자 데이터를 쓰면 `h()`로 이스케이프해야 함

## 플래시 (FlashComponent)

> 원문: https://book.cakephp.org/2/en/core-libraries/components/flash.html

- 2.7+에서 추가, 2.5.2에서는 사용 불가 → 2.5.2에서는 `SessionComponent::setFlash()` 사용
- `FlashComponent(ComponentCollection $collection, array $config = array())`
- 폼 처리나 데이터 확인 후 표시할 일회성 알림 메시지(flash message)를 설정함
- 메시지를 `$_SESSION`에 기록하고, 뷰에서 FlashHelper로 렌더링함
- `SessionComponent`의 `setFlash()`를 대체하며 그 대신 사용해야 함

### 플래시 메시지 설정

- 두 가지 방법: `__call` 매직 메서드, `set()` 메서드
- 기본 핸들러는 `set()`

```php
$this->Flash->set('This is a message');
```

- 2.10.0에서 추가: 메시지가 쌓임(stack)
  - 같은 키로 `set()`/`__call()`을 연속 호출하면 `$_SESSION`에 메시지가 추가됨
  - 이전 동작(연속 호출해도 메시지 하나)을 원하면 `clear` 옵션을 true로 설정
- `__call`로 `app/View/Elements/Flash` 디렉터리의 엘리먼트에 매핑되는 메서드 이름 사용 가능
  - camelCase 메서드 이름 → 소문자+언더스코어 엘리먼트 이름

```php
// Uses app/View/Elements/Flash/success.ctp
$this->Flash->success('This was successful');

// Uses app/View/Elements/Flash/great_success.ctp
$this->Flash->greatSuccess('This was greatly successful');
```

- `__call`과 `set()`은 두 번째 파라미터로 옵션 배열을 받음
  - `key`: 기본값 'flash', 세션의 'Flash' 키 아래 배열 키
  - `element`: 기본값 null, `__call()` 사용 시 자동 설정됨, 렌더링할 엘리먼트 이름
  - `params`: 엘리먼트 안에서 변수로 쓸 키/값 배열
  - `clear`: true면 해당 키/엘리먼트의 기존 메시지 제거 (2.10.0에서 추가)

```php
// In your Controller
$this->Flash->success('The user has been saved', array(
    'key' => 'positive',
    'params' => array(
        'name' => $user['User']['name'],
        'email' => $user['User']['email']
    )
));

// In your View
<?php echo $this->Flash->render('positive') ?>

<!-- In app/View/Elements/Flash/success.ctp -->
<div id="flash-<?php echo h($key) ?>" class="message-info success">
    <?php echo h($message) ?>: <?php echo h($params['name']) ?>, <?php echo h($params['email']) ?>.
</div>
```

- `__call()` 사용 시 `element` 옵션은 항상 대체됨
- 플러그인 엘리먼트를 쓰려면 `plugin` 파라미터 지정

```php
// In your Controller
$this->Flash->warning('My message', array('plugin' => 'PluginName'));
```

- `plugins/PluginName/View/Elements/Flash` 아래 warning.ctp로 렌더링됨
- 참고: 기본적으로 플래시 메시지 HTML은 이스케이프되지 않음 → 요청/사용자 데이터는 `h`로 이스케이프
- 렌더링 방법은 FlashHelper 절 참고

## 보안 (SecurityComponent)

> 원문: https://book.cakephp.org/2/en/core-libraries/components/security-component.html

- `SecurityComponent(ComponentCollection $collection, array $settings = array())`
- 애플리케이션에 더 엄격한 보안을 쉽게 통합하는 컴포넌트임
- 제공 기능
  - 허용 HTTP 메서드 제한
  - CSRF 보호
  - 폼 변조 방지
  - SSL 사용 강제
  - 컨트롤러 간 통신 제한
- 다른 컴포넌트처럼 설정 파라미터로 구성함
  - 모든 속성은 직접 설정하거나 `beforeFilter`에서 같은 이름의 setter로 설정 가능
- 컴포넌트만 추가하면 CSRF와 폼 변조 보호가 자동 적용됨
  - 숨은 토큰 필드가 폼에 자동 삽입되고 Security 컴포넌트가 검사함
  - 일정 시간 비활성 후의 폼 제출은 거부됨 → `csrfExpires`로 제어
- 폼 보호 기능을 쓰면서 `startup()`에서 폼 데이터를 처리하는 다른 컴포넌트가 있다면 `$components`에서 Security를 그보다 앞에 둬야 함
- 참고
  - Security 컴포넌트 사용 시 폼은 **반드시** FormHelper로 만들어야 함
  - 필드의 "name" 속성을 덮어쓰면 **안 됨**
  - `FormHelper::create()`, `FormHelper::end()`가 만드는 표식을 검사하기 때문임
  - JavaScript로 POST 필드를 동적으로 변경(비활성화, 삭제, 생성)하면 요청이 black-hole될 가능성이 큼 → `$validatePost`, `$disabledFields` 설정 참고

### Blackhole 콜백 처리

- Security 컴포넌트가 제한한 액션은 잘못된 요청으로 black-hole 처리되어 기본적으로 400 에러가 됨
- `$this->Security->blackHoleCallback`에 컨트롤러 콜백 함수를 지정해 동작 변경 가능

#### `blackHole(object $controller, string $error)`

- 잘못된 요청을 400 에러 또는 커스텀 콜백으로 black-hole 처리
- 콜백이 없으면 요청 종료
- `SecurityComponent::blackHoleCallback`에 컨트롤러 콜백이 있으면 에러 정보와 함께 호출함

#### `$blackHoleCallback`

- black-hole된 요청을 처리할 컨트롤러 콜백, 컨트롤러의 아무 public 메서드나 가능
- 에러 타입을 나타내는 파라미터를 받아야 함

```php
public function beforeFilter() {
    $this->Security->blackHoleCallback = 'blackhole';
}

public function blackhole($type) {
    // handle errors.
}
```

- `$type` 값
  - 'auth': 폼 검증 에러, 또는 컨트롤러/액션 불일치 에러
  - 'secure': SSL 메서드 제한 실패
  - 'csrf': CSRF 토큰 누락/만료 (아래 CSRF 절 참고)

### HTTP 메서드 제한

- `requirePost()`: POST가 필요한 액션 지정, 인자 개수 제한 없음, 인자 없이 호출하면 모든 액션에 POST 강제
- `requireGet()`: GET이 필요한 액션 지정, 사용법 동일
- `requirePut()`: PUT이 필요한 액션 지정, 사용법 동일
- `requireDelete()`: DELETE가 필요한 액션 지정, 사용법 동일

### SSL 액션 제한

- `requireSecure()`: SSL 보안 요청이 필요한 액션 지정, 인자 없으면 모든 액션에 강제
- `requireAuth()`: Security 컴포넌트가 생성한 유효 토큰이 필요한 액션 지정, 인자 없으면 모든 액션에 강제

### 컨트롤러 간 통신 제한

- `$allowedControllers`: 이 컨트롤러로 요청을 보낼 수 있는 컨트롤러 목록
- `$allowedActions`: 이 컨트롤러 액션으로 요청을 보낼 수 있는 액션 목록
- 컨트롤러 간 요청 제어에 사용함

### 폼 변조 방지

- 기본적으로 다음 변조를 막음
  - 알 수 없는 필드를 폼에 추가할 수 없음
  - 필드를 폼에서 제거할 수 없음
  - hidden input 값을 수정할 수 없음
- 원리
  - FormHelper와 협력해 폼에 있는 필드를 추적함, hidden 필드 값도 추적함
  - 이 데이터를 합쳐 해시로 만듦
  - 제출 시 POST 데이터로 같은 구조를 만들어 해시를 비교함
- 참고: select 옵션, radio 옵션의 추가/변경은 막지 **않음**
- `$unlockedFields`
  - POST 검증에서 제외할 폼 필드 목록
  - 컴포넌트 또는 `FormHelper::unlockField()`로 지정 가능
  - unlock된 필드는 POST에 없어도 되며, hidden unlock 필드는 값 검사를 하지 않음
- `$validatePost`
  - `false`면 POST 요청 검증 전체를 건너뜀 → 폼 검증 사실상 비활성화

### CSRF 설정

- `$csrfCheck`: CSRF 보호 폼 사용 여부, `false`면 비활성화
- `$csrfExpires`
  - CSRF 토큰 생성 후 만료까지의 기간
  - 폼/페이지 요청마다 새 토큰이 생성되며, 만료 전 한 번만 제출 가능함
  - `strtotime()` 호환 값, 기본값 +30 minutes
- `$csrfUseOnce`
  - CSRF 토큰 일회용 여부
  - `false`면 요청마다 새 토큰을 만들지 않고 만료까지 하나를 재사용함
  - 토큰 소모로 인한 잘못된 요청 가능성을 줄이지만, 재사용 가능해져 CSRF 보안이 약해짐

### 사용법

- 보통 컨트롤러 `beforeFilter()`에서 제한을 지정하고, 컴포넌트가 startup에서 강제함

```php
class WidgetController extends AppController {

    public $components = array('Security');

    public function beforeFilter() {
        $this->Security->requirePost('delete');
    }
}
```

- delete 액션은 POST 요청일 때만 성공함

```php
class WidgetController extends AppController {

    public $components = array('Security');

    public function beforeFilter() {
        if (isset($this->request->params['admin'])) {
            $this->Security->requireSecure();
        }
    }
}
```

- admin 라우팅의 모든 액션에 SSL 요청 강제

```php
class WidgetController extends AppController {

    public $components = array('Security');

    public function beforeFilter() {
        if (isset($this->params['admin'])) {
            $this->Security->blackHoleCallback = 'forceSSL';
            $this->Security->requireSecure();
        }
    }

    public function forceSSL() {
        return $this->redirect('https://' . env('SERVER_NAME') . $this->here);
    }
}
```

- admin 라우팅 액션에 SSL 강제, black-hole 시 `forceSSL()` 콜백이 비보안 요청을 보안 요청으로 자동 리다이렉트함

### CSRF 보호

- CSRF(Cross Site Request Forgery)는 흔한 웹 취약점임
  - 공격자가 이전 요청을 가로채 재전송하거나, 다른 도메인의 이미지 태그/리소스로 요청을 제출함
- 이중 제출과 재전송 공격을 CSRF 기능으로 처리함
  - 폼 요청마다 특수 토큰 추가
  - 한 번 쓴 토큰은 재사용 불가
  - 만료된 토큰 재사용 시도 시 black-hole 처리

#### CSRF 보호 사용

- components 배열에 `SecurityComponent`만 추가하면 적용됨
- 기본적으로 토큰은 30분간 유효하고 사용 시 만료됨
- `csrfExpires`로 유효 기간 조정

```php
public $components = array(
    'Security' => array(
        'csrfExpires' => '+1 hour'
    )
);
```

```php
public function beforeFilter() {
    $this->Security->csrfExpires = '+1 hour';
    // ...
}
```

- `csrfExpires`는 [strtotime()](https://www.php.net/manual/en/function.strtotime.php) 호환 값
- 컴포넌트가 활성화되면 FormHelper가 모든 폼에 CSRF 토큰을 담은 `data[_Token][key]`를 추가함

#### 누락/만료 토큰 처리

- 다른 보안 위반과 비슷하게 처리됨
- `blackHoleCallback`이 'csrf' 파라미터와 함께 호출됨 → CSRF 실패를 다른 경고와 구분 가능

#### 일회용 대신 세션 단위 토큰 사용

- 기본은 요청마다 새 토큰 생성, 각 토큰은 한 번만 사용 가능, 두 번 쓰면 black-hole
- SPA 등에서 문제가 될 수 있음
- `csrfUseOnce`를 `false`로 하면 다회용 토큰 사용

```php
public $components = array(
    'Security' => array(
        'csrfUseOnce' => false
    )
);
```

- 토큰을 `csrfExpires`까지 재사용함
- 만료 토큰 문제가 있다면 보안과 편의성 사이의 적절한 절충임

#### CSRF 보호 비활성화

- `beforeFilter`에서 `$this->Security->csrfCheck = false;` 또는 components 배열에서 설정
- 기본값: CSRF 보호 활성화, 일회용 토큰 사용

### 특정 액션의 CSRF/POST 검증 비활성화 (2.3+)

- AJAX 요청 등 액션의 모든 보안 검사를 끄고 싶을 때
- `beforeFilter`에서 `$this->Security->unlockedActions`에 액션 나열
- `unlockedActions`는 `SecurityComponent`의 다른 기능에는 영향을 주지 **않음**

## 요청 처리 (RequestHandlerComponent)

> 원문: https://book.cakephp.org/2/en/core-libraries/components/request-handling.html

- `RequestHandlerComponent(ComponentCollection $collection, array $settings = array())`
- 애플리케이션으로 들어오는 HTTP 요청에 대한 추가 정보를 얻는 컴포넌트임
- 기능
  - 컨트롤러에 AJAX 요청 여부 알림
  - 클라이언트가 받는 콘텐츠 타입 파악
  - 파일 확장자가 활성화된 경우 적절한 레이아웃으로 자동 전환
- 기본적으로 많은 JS 라이브러리가 쓰는 HTTP-X-Requested-With 헤더로 AJAX 요청을 자동 감지함
- `Router::parseExtensions()`와 함께 쓰면 요청 타입에 맞는 레이아웃과 뷰 파일로 자동 전환함
- 요청 확장자와 같은 이름의 헬퍼가 있으면 컨트롤러 헬퍼 배열에 추가함
- XML/JSON 데이터가 POST되면 배열로 파싱해 `$this->request->data`에 할당 → 모델 데이터로 저장 가능
- 사용하려면 `$components`에 포함해야 함

```php
class WidgetController extends AppController {

    public $components = array('RequestHandler');

    // Rest of controller
}
```

### 요청 정보 얻기

#### `accepts($type = null)`

- `$type`: 문자열, 배열, null
  - 문자열: 클라이언트가 해당 타입을 받으면 true
  - 배열: 하나라도 받으면 true
  - null: 클라이언트가 받는 콘텐츠 타입 배열 반환

```php
class PostsController extends AppController {

    public $components = array('RequestHandler');

    public function beforeFilter() {
        if ($this->RequestHandler->accepts('html')) {
            // Execute code only if client accepts an HTML (text/html)
            // response
        } elseif ($this->RequestHandler->accepts('xml')) {
            // Execute XML-only code
        }
        if ($this->RequestHandler->accepts(array('xml', 'rss', 'atom'))) {
            // Executes if the client accepts any of the above: XML, RSS
            // or Atom
        }
    }
}
```

#### 기타 타입 감지 메서드

- `isXml()`: 현재 요청이 XML 응답을 받으면 true
- `isRss()`: RSS 응답을 받으면 true
- `isAtom()`: Atom 응답을 받으면 true, 아니면 false
- `isMobile()`: user agent가 모바일 브라우저와 일치하거나 WAP 콘텐츠를 받으면 true
  - 지원 모바일 User Agent: Android, AvantGo, BlackBerry, DoCoMo, Fennec, iPad, iPhone, iPod, J2ME, MIDP, NetFront, Nokia, Opera Mini, Opera Mobi, PalmOS, PalmSource, portalmmm, Plucker, ReqwirelessWeb, SonyEricsson, Symbian, UP.Browser, webOS, Windows CE, Windows Phone OS, Xiino
- `isWap()`: WAP 콘텐츠를 받으면 true
- 특정 콘텐츠 타입용 기능을 걸러내는 데 사용 가능
- 예: AJAX 요청에는 브라우저 캐싱을 끄고, 그 외에는 허용

```php
if ($this->request->is('ajax')) {
    $this->disableCache();
}
// Continue Controller action
```

### 추가 클라이언트 정보

- `getAjaxVersion()`: AJAX 호출이면 Prototype 버전, 아니면 빈 문자열 반환
  - Prototype 라이브러리가 특수 "Prototype version" HTTP 헤더를 설정함

### 요청 데이터 자동 디코딩

#### `addInputType($type, $handler)`

- `$type`: 디코더가 처리할 콘텐츠 타입 별칭 (예: 'json', 'xml')
- `$handler`: 해당 타입의 핸들러 정보 배열
- 요청 데이터 디코더 추가
  - 핸들러는 콜백과 콜백 추가 인자를 담음
  - 콜백은 요청 입력에 담긴 데이터 배열을 반환해야 함
- 예: `beforeFilter`에서 CSV 핸들러 추가

```php
$parser = function ($data) {
    $rows = str_getcsv($data, "\n");
    foreach ($rows as &$row) {
        $row = str_getcsv($row, ',');
    }
    return $rows;
};
$this->RequestHandler->addInputType('csv', array($parser));
```

- 위 예는 PHP 5.3 필요, 핸들러로는 어떤 callable이든 사용 가능
- 콜백에 추가 인자 전달 가능 → `json_decode` 같은 콜백에 유용함

```php
$this->RequestHandler->addInputType('json', array('json_decode', true));
```

- `$this->request->data`가 JSON 입력 데이터의 배열이 됨, `true` 없으면 `stdClass` 객체 집합이 됨

### 요청에 응답하기

- 출력과 콘텐츠 타입 매핑을 쉽게 바꾸는 기능 제공

#### `setContent($name, $type = null)`

- `$name`: Content-type의 이름 또는 파일 확장자 (html, css, json, xml 등)
- `$type`: 매핑할 mime-type
- 이름에 대한 Content-type을 추가/설정함 → 친숙한 별칭이나 확장자로 매핑
- RequestHandler가 startup에서 각 타입 요청에 자동 응답할 수 있게 함
- `Router::parseExtension` 사용 시 파일 확장자를 이름으로 써야 함
- `prefers()`, `accepts()`에서도 이 타입을 사용함
- 컨트롤러 `beforeFilter()`에서 쓰는 것이 가장 좋음
- 기본 매핑
  - **javascript** text/javascript
  - **js** text/javascript
  - **json** application/json
  - **css** text/css
  - **html** text/html, \*/\*
  - **text** text/plain
  - **txt** text/plain
  - **csv** application/vnd.ms-excel, text/plain
  - **form** application/x-www-form-urlencoded
  - **file** multipart/form-data
  - **xhtml** application/xhtml+xml, application/xhtml, text/xhtml
  - **xhtml-mobile** application/vnd.wap.xhtml+xml
  - **xml** application/xml, text/xml
  - **rss** application/rss+xml
  - **atom** application/atom+xml
  - **amf** application/x-amf
  - **wap** text/vnd.wap.wml, text/vnd.wap.wmlscript, image/vnd.wap.wbmp
  - **wml** text/vnd.wap.wml
  - **wmlscript** text/vnd.wap.wmlscript
  - **wbmp** image/vnd.wap.wbmp
  - **pdf** application/pdf
  - **zip** application/x-zip
  - **tar** application/x-tar

#### `prefers($type = null)`

- 클라이언트가 선호하는 콘텐츠 타입 판단
- 파라미터 없으면 가장 가능성 높은 타입 반환
- 배열이면 클라이언트가 받는 첫 타입 반환
- 우선순위: Router가 파싱한 파일 확장자 → HTTP_ACCEPT의 타입 목록

#### `renderAs($controller, $type)`

- `$controller`: 컨트롤러 참조
- `$type`: 렌더링할 친숙한 타입 이름 (xml, rss 등)
- 컨트롤러 렌더 모드를 지정 타입으로 변경
- 해당 헬퍼가 있고 배열에 없으면 컨트롤러 헬퍼 배열에 추가함

#### `respondAs($type, $options)`

- `$type`: 친숙한 타입 이름(xml, rss) 또는 전체 타입(application/x-shockwave 등)
- `$options`: 친숙한 이름에 여러 타입이 연관된 경우 `$index`로 선택
- 콘텐츠 타입 맵 이름 기반으로 응답 헤더 설정

#### `responseType()`

- 현재 응답 Content-type 헤더 반환, 아직 설정 안 됐으면 null

### HTTP 캐시 검증 활용 (2.1+)

- HTTP 캐시 검증 모델은 캐시 게이트웨이(리버스 프록시)가 저장된 응답 사본을 클라이언트에 줄 수 있는지 판단하는 과정 중 하나임
- 주로 대역폭을 절약하고, 올바르게 쓰면 CPU 처리도 줄여 응답 시간을 단축함
- 컨트롤러에 RequestHandlerComponent를 활성화하면 뷰 렌더링 전 검사가 자동 수행됨
  - 응답 객체를 원래 요청과 비교해 마지막 요청 이후 수정되지 않았는지 판단
- 수정되지 않았다면
  - 뷰 렌더링 중단 → 처리 시간, 대역폭 절약
  - 클라이언트에 콘텐츠 반환 없음
  - 상태 코드 `304 Not Modified`
- `checkHttpCache` 설정을 false로 해 자동 검사 비활성화 가능

```php
public $components = array(
    'RequestHandler' => array(
        'checkHttpCache' => false
));
```

### 커스텀 View 클래스 사용 (2.3+)

- JsonView/XmlView 사용 시 기본 직렬화를 커스텀 View 클래스로 덮어쓰거나 다른 타입용 View 클래스 추가 가능
- 기존/새 타입을 커스텀 클래스에 매핑함

#### `viewClassMap($type, $viewClass)`

- `$type`: 타입 문자열 또는 `array('json' => 'MyJson')` 형식 매핑 배열
- `$viewClass`: 해당 타입에 쓸 viewClass, `View` 접미사 제외
- `viewClassMap` 설정으로도 자동 지정 가능

```php
public $components = array(
    'RequestHandler' => array(
        'viewClassMap' => array(
            'json' => 'ApiKit.MyJson',
            'xml' => 'ApiKit.MyXml',
            'csv' => 'ApiKit.Csv'
        )
));
```

## 페이지네이션 (PaginatorComponent)

> 원문: https://book.cakephp.org/2/en/core-libraries/components/pagination.html

- `PaginatorComponent(ComponentCollection $collection, array $settings = array())`
- 수백, 수천 개 레코드를 적절한 수로 나눠 보여주는 것은 모든 애플리케이션의 핵심 과제임
- CakePHP는 데이터 페이지네이션을 빠르고 쉽게 제공함
- 컨트롤러: 컴포넌트가 페이지네이션 쿼리 구성을 쉽게 만듦
- 뷰: `PaginatorHelper`가 페이지 링크/버튼 생성을 쉽게 만듦

### 쿼리 설정

- 컨트롤러의 `$paginate` 변수에 기본 쿼리 조건 정의
- 이 조건이 페이지네이션 쿼리의 기반이 되고, URL로 전달되는 `sort`, `direction`, `limit`, `page` 파라미터로 보강됨
- `order` 키는 아래처럼 배열 구조로 정의해야 함

```php
class PostsController extends AppController {

    public $components = array('Paginator');

    public $paginate = array(
        'limit' => 25,
        'order' => array(
            'Post.title' => 'asc'
        )
    );
}
```

- `fields` 등 다른 `Model::find()` 옵션도 포함 가능

```php
class PostsController extends AppController {

    public $components = array('Paginator');

    public $paginate = array(
        'fields' => array('Post.id', 'Post.created'),
        'limit' => 25,
        'order' => array(
            'Post.title' => 'asc'
        )
    );
}
```

- 사용 가능한 키: `Model->find('all')` 파라미터와 유사함
  - `conditions`, `fields`, `order`, `limit`, `page`, `contain`, `joins`, `recursive`
- 그 외 추가 키도 모델 find 메서드에 그대로 전달됨 → `ContainableBehavior` 등과 쉽게 조합 가능

```php
class RecipesController extends AppController {

    public $components = array('Paginator');

    public $paginate = array(
        'limit' => 25,
        'contain' => array('Article')
    );
}
```

- 모델 이름을 키로 해 모델별 기본값 세트를 여러 개 정의 가능

```php
class PostsController extends AppController {

    public $paginate = array(
        'Post' => array (...),
        'Author' => array (...)
    );
}
```

- `Post`, `Author` 키 값에는 모델 키 없는 `$paginate` 배열의 모든 속성을 넣을 수 있음
- `$paginate` 정의 후 액션에서 `PaginatorComponent::paginate()` 사용
  - 모델의 `find()` 결과 반환
  - 추가 페이징 파라미터를 `$this->request->params['paging']`에 설정 → `PaginatorHelper`가 링크 생성에 사용
  - `PaginatorHelper`가 헬퍼 목록에 없으면 추가함

```php
public function list_recipes() {
    $this->Paginator->settings = $this->paginate;

    // similar to findAll(), but fetches paged results
    $data = $this->Paginator->paginate('Recipe');
    $this->set('data', $data);
}
```

- 두 번째 파라미터로 조건 전달하여 필터링 가능

```php
$data = $this->Paginator->paginate(
    'Recipe',
    array('Recipe.title LIKE' => 'a%')
);
```

- 액션 안에서 `conditions` 등 설정 배열 지정도 가능

```php
public function list_recipes() {
    $this->Paginator->settings = array(
        'conditions' => array('Recipe.title LIKE' => 'a%'),
        'limit' => 10
    );
    $data = $this->Paginator->paginate('Recipe');
    $this->set(compact('data'));
}
```

### 커스텀 쿼리 페이지네이션

- 표준 find 옵션으로 필요한 쿼리를 만들 수 없을 때의 선택지
  - 커스텀 find 타입 사용
  - 모델에 `paginate()`, `paginateCount()` 구현
  - 모델에 붙는 behavior에 구현
- behavior에서 구현할 때는 첫 파라미터로 `$model`을 추가한 시그니처 사용

```php
// paginate and paginateCount implemented on a behavior.
public function paginate(Model $model, $conditions, $fields, $order, $limit,
    $page = 1, $recursive = null, $extra = array()) {
    // method content
}

public function paginateCount(Model $model, $conditions = null, $recursive = 0,
    $extra = array()) {
    // method body
}
```

- `paginate()`, `paginateCount()` 직접 구현이 필요한 경우는 드묾 → 코어 모델 메서드나 커스텀 finder로 해결 가능한지 먼저 확인
- 커스텀 find 타입으로 페이지네이션하려면 `0`번째 요소 또는 (2.3부터) `findType` 키 지정

```php
public $paginate = array(
    'popular'
);
```

- 0번 인덱스는 관리하기 어려워서 2.3에 `findType` 옵션이 추가됨

```php
public $paginate = array(
    'findType' => 'popular'
);
```

- 모델에서 `paginate()`를 오버라이드하는 예

```php
/**
 * Overridden paginate method - group by week, away_team_id and home_team_id
 */
public function paginate($conditions, $fields, $order, $limit, $page = 1,
    $recursive = null, $extra = array()) {

    $recursive = -1;
    $group = $fields = array('week', 'away_team_id', 'home_team_id');
    return $this->find(
        'all',
        compact('conditions', 'fields', 'order', 'limit', 'page', 'recursive', 'group')
    );
}
```

- `paginateCount()`도 오버라이드 필요, `Model::find('count')`와 같은 인자를 받음
- 아래 예는 PostgreSQL 전용 기능을 사용하므로 DB에 맞게 조정해야 함

```php
/**
 * Overridden paginateCount method
 */
public function paginateCount($conditions = null, $recursive = 0,
                                $extra = array()) {
    $sql = "SELECT
        DISTINCT ON(
            week, home_team_id, away_team_id
        )
            week, home_team_id, away_team_id
        FROM
            games";
    $this->recursive = $recursive;
    $results = $this->query($sql);
    return count($results);
}
```

- 사실 위 paginate 메서드는 필요 없었음 → `$paginate`에 `group` 키만 추가하면 됨

```php
/**
 * Add GROUP BY clause
 */
public $paginate = array(
    'MyModel' => array(
        'limit' => 20,
        'order' => array('week' => 'desc'),
        'group' => array('week', 'home_team_id', 'away_team_id')
    )
);
/**
 * Or on-the-fly from within the action
 */
public function index() {
    $this->Paginator->settings = array(
        'MyModel' => array(
            'limit' => 20,
            'order' => array('week' => 'desc'),
            'group' => array('week', 'home_team_id', 'away_team_id')
        )
    );
}
```

- 2.0부터 group 절 사용 시 `paginateCount()` 구현 불필요 → 코어 `find('count')`가 전체 행 수를 올바르게 셈

### 정렬 가능한 필드 제한

- 기본적으로 모델의 모든 컬럼으로 정렬 가능함
  - 인덱스 없는 컬럼이나 계산 비용이 큰 가상 필드로 정렬될 수 있어 바람직하지 않을 수 있음
- `paginate()`의 세 번째 파라미터로 정렬 허용 컬럼 제한

```php
$this->Paginator->paginate('Post', array(), array('title', 'slug'));
```

- title, slug 컬럼으로만 정렬 가능, 그 외 sort 값은 무시됨

### 페이지당 최대 행 수 제한

- 페이지당 결과 수는 `limit` 파라미터로 사용자에게 노출됨
- 모든 행을 가져오게 허용하는 것은 바람직하지 않음
- `maxLimit` 옵션으로 외부에서 지나치게 큰 limit을 설정하지 못하게 함
- 기본 최대값은 100

```php
public $paginate = array(
    // other keys here.
    'maxLimit' => 10
);
```

- 요청의 limit이 이 값보다 크면 `maxLimit`으로 줄어듦

### GET 파라미터로 페이지네이션

- 이전 버전은 named 파라미터로만 페이지 링크를 생성했음 (GET으로 요청해도 동작은 했음)
- 2.0부터 querystring과 named 파라미터 중 선택 가능
  - 들어오는 요청은 선택한 타입만 받음
  - `PaginatorHelper`도 선택한 타입으로 링크 생성

```php
public $paginate = array(
    'paramType' => 'querystring'
);
```

- PaginatorComponent의 `$settings` 속성을 수정해도 됨

```php
$this->Paginator->settings['paramType'] = 'querystring';
```

- 기본적으로 일반적인 페이징 파라미터가 모두 GET 인자로 변환됨
- 참고: 존재하지 않는 속성에 값을 할당하면 에러가 날 수 있음

```bash
$this->paginate['limit'] = 10;
```

- "Notice: Indirect modification of overloaded property $paginate has no effect." 에러 발생
- 속성에 초기값을 할당하면 해결됨

```bash
$this->paginate = array();
$this->paginate['limit'] = 10;
//or
$this->paginate = array('limit' => 10);
```

- 또는 컨트롤러 클래스에 속성 선언

```php
class PostsController {
    public $paginate = array();
}
```

- 또는 `$this->Paginator->settings = array('limit' => 10);` 사용
- PaginatorComponent의 `$settings`를 수정하려면 `$components`에 Paginator를 추가해야 함

### 범위를 벗어난 페이지 요청

- 2.3부터 존재하지 않는 페이지(총 페이지 수보다 큰 페이지 번호) 접근 시 `NotFoundException` 발생
- 일반 에러 페이지를 렌더링하거나 try/catch로 처리 가능

```php
public function index() {
    try {
        $this->Paginator->paginate();
    } catch (NotFoundException $e) {
        //Do something here like redirecting to first or last page.
        //$this->request->params['paging'] will give you required info.
    }
}
```

### AJAX 페이지네이션

- `JsHelper`와 `RequestHandlerComponent`로 쉽게 AJAX 페이지네이션 추가 가능
- 자세한 내용은 JsHelper의 Ajax Pagination 참고

### 뷰에서의 페이지네이션

- 페이지 이동 링크 생성은 `PaginatorHelper` 문서 참고

## 쿠키 (CookieComponent)

> 원문: https://book.cakephp.org/2/en/core-libraries/components/cookie.html

- `CookieComponent(ComponentCollection $collection, array $settings = array())`
- PHP 기본 `setcookie` 메서드의 래퍼임
- 컨트롤러에서 쿠키를 편하게 다루는 여러 기능 포함
- 사용 전 컨트롤러 `$components` 배열에 'Cookie'를 넣어야 함

### 컨트롤러 설정

- 쿠키 생성/관리 방식을 설정하는 변수들이 있음
- 컨트롤러 `beforeFilter()`에서 정의함

| 쿠키 변수 | 기본값 | 설명 |
| --- | --- | --- |
| string $name | 'CakeCookie' | 쿠키 이름 |
| string $key | null | 쿠키에 기록하는 값을 암호화하는 문자열, 무작위로 추측하기 어려워야 함. rijndael 또는 aes 암호화 사용 시 32바이트보다 길어야 함 |
| string $domain | '' | 쿠키 접근을 허용할 도메인, 예: 모든 서브도메인 허용은 '.yourdomain.com' |
| int or string $time | '5 Days' | 쿠키 만료 시간. 정수는 초 단위, 0은 '세션 쿠키'(브라우저 종료 시 만료), 문자열은 strtotime()으로 해석. write()에서 직접 지정 가능 |
| string $path | '/' | 쿠키가 적용될 서버 경로. '/foo/'면 /foo/ 디렉터리와 /foo/bar 같은 하위 디렉터리에서만 사용 가능. 기본값은 도메인 전체. write()에서 직접 지정 가능 |
| boolean $secure | false | 보안 HTTPS 연결에서만 전송할지 여부. true면 보안 연결이 있을 때만 쿠키 설정. write()에서 직접 지정 가능 |
| boolean $httpOnly | false | true면 HTTP only 쿠키 생성, JavaScript에서 접근 불가 |

- 예: 'example.com' 도메인, 보안 연결 필요, 경로 '/bakers/preferences/', 1시간 후 만료, HTTP only인 'baker_id' 쿠키 설정

```php
public $components = array('Cookie');

public function beforeFilter() {
    parent::beforeFilter();
    $this->Cookie->name = 'baker_id';
    $this->Cookie->time = 3600;  // or '1 hour'
    $this->Cookie->path = '/bakers/preferences/';
    $this->Cookie->domain = 'example.com';
    $this->Cookie->secure = true;  // i.e. only sent if using secure HTTPS
    $this->Cookie->key = 'qSI232qs*&sXOw!adre@34SAv!@*(XSL#$%)asGb$@11~_+!@#HKis~#^';
    $this->Cookie->httpOnly = true;
    $this->Cookie->type('aes');
}
```

### 컴포넌트 사용

#### `write(mixed $key, mixed $value = null, boolean $encrypt = true, mixed $expires = null)`

- 쿠키 컴포넌트의 핵심 메서드임
- `$key`: 쿠키 변수 이름, `$value`: 저장할 정보

```php
$this->Cookie->write('name', 'Larry');
```

- dot 표기법으로 변수 그룹화 가능

```php
$this->Cookie->write('User.name', 'Larry');
$this->Cookie->write('User.role', 'Lead');
```

- 여러 값을 한 번에 쓰려면 배열 전달

```php
$this->Cookie->write('User',
    array('name' => 'Larry', 'role' => 'Lead')
);
```

- 기본적으로 모든 값이 암호화됨
- 평문 저장은 세 번째 파라미터를 false로
- 안전한 암호화를 위해 암호화 모드를 'aes'로 설정할 것을 권장함

```php
$this->Cookie->write('name', 'Larry', false);
```

- 마지막 파라미터 `$expires`: 만료까지의 초, strtotime()이 이해하는 문자열도 가능

```php
// Both cookies expire in one hour.
$this->Cookie->write('first_name', 'Larry', false, 3600);
$this->Cookie->write('last_name', 'Masters', false, '1 hour');
```

#### `read(mixed $key = null)`

- `$key` 이름의 쿠키 변수 값 읽기

```php
// Outputs "Larry"
echo $this->Cookie->read('name');

// You can also use the dot notation for read
echo $this->Cookie->read('User.name');

// To get the variables which you had grouped
// using the dot notation as an array use the following
$this->Cookie->read('User');

// this outputs something like array('name' => 'Larry', 'role' => 'Lead')
```

#### `check($key)`

- 키/경로가 존재하고 null이 아닌 값을 가지는지 확인
- 2.3에서 추가

#### `delete(mixed $key)`

- `$key` 이름의 쿠키 변수 삭제, dot 표기법 지원

```php
// Delete a variable
$this->Cookie->delete('bar');

// Delete the cookie variable bar, but not everything under foo
$this->Cookie->delete('foo.bar');
```

#### `destroy()`

- 현재 쿠키 파괴

#### `type($type)`

- 암호화 방식 변경
- 기본값은 하위 호환을 위한 'cipher' 방식
- 항상 'rijndael' 또는 'aes' 방식 사용이 권장됨
- 2.2에서 'rijndael' 추가
- 2.5에서 'aes' 추가 (2.5.2에서 사용 가능)
