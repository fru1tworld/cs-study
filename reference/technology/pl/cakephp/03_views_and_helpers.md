# CakePHP 2.x 뷰와 헬퍼

## Views

> 원문: https://book.cakephp.org/2/en/views.html

### 개요

- View는 MVC의 **V**에 해당함. 요청에 필요한 출력을 생성함
- 출력 형태는 보통 HTML, XML, JSON이지만 파일 스트리밍, 다운로드용 PDF 생성도 View 레이어가 맡음
- 기본 제공 View 클래스
  - XML/JSON 웹서비스: [JSON and XML views](#json-and-xml-views)
  - 보호된 파일이나 동적으로 생성한 파일 제공: `CakeResponse::file()` (Request & Response 문서 참고)
  - 여러 테마의 뷰: [Themes](#themes)

### View Templates

- 기본적으로 뷰 파일은 순수 PHP로 작성하며 확장자는 `.ctp`(CakePHP Template)임
- 컨트롤러로부터 받은 데이터를 대상 포맷으로 만드는 표현 로직을 담음
- Twig, Smarty 같은 템플릿 언어를 쓰고 싶으면 View 서브클래스로 연결함
- 위치: `/app/View/` 아래 컨트롤러 이름의 하위 폴더, 파일명은 액션 이름
  - 예: Products 컨트롤러의 `view()` 액션 → `/app/View/Products/view.ctp`
- View 레이어 구성 요소
  - **views**: 실행 중인 액션에 고유한 부분. 응답의 본체
  - **elements**: 작고 재사용 가능한 뷰 코드 조각. 보통 뷰 안에서 렌더링됨
  - **layouts**: 애플리케이션의 여러 화면을 감싸는 표현 코드. 대부분의 뷰는 레이아웃 안에서 렌더링됨
  - **helpers**: 뷰 레이어 여러 곳에서 필요한 뷰 로직을 캡슐화한 클래스. 폼 생성, AJAX, 페이지네이션, RSS 피드 등을 도움

<a id="extending-views"></a>

### Extending Views (2.1+에서 추가)

- 한 뷰를 다른 뷰로 감싸는 기능. [view blocks](#view-blocks)와 함께 쓰면 뷰를 `DRY`하게 유지할 수 있음
- 예: 뷰마다 바뀌는 사이드바를 공통 뷰 파일로 빼고 바뀌는 부분만 정의함

```php
// app/View/Common/view.ctp
<h1><?php echo $this->fetch('title'); ?></h1>
<?php echo $this->fetch('content'); ?>

<div class="actions">
    <h3>Related actions</h3>
    <ul>
    <?php echo $this->fetch('sidebar'); ?>
    </ul>
</div>
```

- 위 파일은 부모 뷰로 사용됨. 자식 뷰가 `sidebar`, `title` 블록을 정의한다고 가정함
- `content` 블록은 CakePHP가 만드는 특수 블록임. 자식 뷰에서 블록으로 캡처되지 않은 모든 내용이 담김

```php
<?php
// app/View/Posts/view.ctp
$this->extend('/Common/view');

$this->assign('title', $post);

$this->start('sidebar');
?>
<li>
<?php
echo $this->Html->link('edit', array(
    'action' => 'edit',
    $post['Post']['id']
)); ?>
</li>
<?php $this->end(); ?>

// The remaining content will be available as the 'content' block
// in the parent view.
<?php echo h($post['Post']['body']);
```

- `extend()` 호출이 있어도 현재 뷰 파일은 끝까지 실행되고, 그 뒤에 확장 대상 뷰가 렌더링됨
- 한 뷰 파일에서 `extend()`를 여러 번 호출하면 마지막 호출이 부모 뷰를 덮어씀

```php
$this->extend('/Common/view');
$this->extend('/Common/index');
```

- 위 결과로 `/Common/index.ctp`가 부모 뷰로 렌더링됨
- 확장은 필요한 만큼 중첩 가능함. 각 부모 뷰는 이전 뷰의 내용을 `content` 블록으로 받음
- 참고: 애플리케이션에서 `content`를 블록 이름으로 쓰지 말 것. 확장 뷰에서 캡처되지 않은 내용용으로 CakePHP가 사용함

<a id="view-blocks"></a>

### Using view blocks (2.1+에서 추가)

- `$scripts_for_layout`을 대체함. 뷰/레이아웃에 슬롯(블록)을 정의하고 다른 곳에서 내용을 채우는 API
- 사이드바, 레이아웃 상단/하단 에셋 로딩 영역 같은 용도에 적합함
- 정의 방식 두 가지: 캡처 블록, 직접 할당
- `start()`, `append()`, `end()`로 캡처 블록 작업

```php
// Create the sidebar block.
$this->start('sidebar');
echo $this->element('sidebar/recent_topics');
echo $this->element('sidebar/recent_comments');
$this->end();

// Append into the sidebar later on.
$this->append('sidebar');
echo $this->element('sidebar/popular_topics');
$this->end();
```

- `start()`를 여러 번 호출해도 내용이 이어 붙음
- `assign()`으로 언제든 블록을 비우거나 덮어쓸 수 있음

```php
// Clear the previous content from the sidebar block.
$this->assign('sidebar', '');
```

- `prepend()` (2.3+에서 추가): 기존 블록 앞에 내용 추가

```php
// Prepend to sidebar
$this->prepend('sidebar', 'this content goes on top of sidebar');
```

- `startIfEmpty()` (2.3+에서 추가): 블록이 비어 있거나 정의되지 않은 경우에만 블록 시작. 이미 있으면 캡처한 내용은 버려짐
  - 블록의 기본 내용을 조건부로 정의할 때 유용함

```php
// In a view file.
// Create a navbar block
$this->startIfEmpty('navbar');
echo $this->element('navbar');
echo $this->element('notifications');
$this->end();

// In a parent view/layout
<?php $this->startIfEmpty('navbar'); ?>
<p>If the block is not defined by now - show this instead</p>
<?php $this->end(); ?>

// Somewhere later in the parent view/layout
echo $this->fetch('navbar');
```

- 위 예에서 `navbar` 블록은 자식 뷰에서 이미 정의되었으므로 `<p>` 기본 내용은 버려짐
- 참고: `content`는 확장 뷰와 레이아웃의 뷰 내용에 내부적으로 쓰이므로 블록 이름으로 피할 것

#### Displaying blocks (2.1+에서 추가)

- `fetch()`로 블록 출력. 블록이 없으면 `''` 반환하므로 안전함

```php
echo $this->fetch('sidebar');
```

- 블록 존재 여부에 따라 감싸는 마크업을 조건부로 출력하는 데에도 사용함

```php
// In app/View/Layouts/default.ctp
<?php if ($this->fetch('menu')): ?>
<div class="menu">
    <h3>Menu options</h3>
    <?php echo $this->fetch('menu'); ?>
</div>
<?php endif; ?>
```

- 2.3.0부터 두 번째 인자로 기본값 지정 가능 (`$default` 인자는 2.3에서 추가)

```php
<div class="shopping-cart">
    <h3>Your Cart</h3>
    <?php echo $this->fetch('cart', 'Your cart is empty'); ?>
</div>
```

#### Using blocks for script and CSS files (2.1+에서 추가)

- 블록이 deprecated된 레이아웃 변수 `$scripts_for_layout`을 대체함
- `HtmlHelper`의 `script()`, `css()`, `meta()`는 `inline = false` 옵션을 주면 같은 이름의 블록(`script`, `css`, `meta`)에 내용을 추가함

```php
<?php
// In your view file
$this->Html->script('carousel', array('inline' => false));
$this->Html->css('carousel', array('inline' => false));
?>

// In your layout file.
<!DOCTYPE html>
<html lang="en">
    <head>
    <title><?php echo $this->fetch('title'); ?></title>
    <?php echo $this->fetch('script'); ?>
    <?php echo $this->fetch('css'); ?>
    </head>
    // Rest of the layout follows
```

- `block` 옵션으로 스크립트/CSS가 들어갈 블록 지정 가능

```php
// In your view
$this->Html->script('carousel', array('block' => 'scriptBottom'));

// In your layout
echo $this->fetch('scriptBottom');
```

<a id="view-layouts"></a>

### Layouts

- 레이아웃은 뷰를 감싸는 표현 코드. 모든 뷰에 보여야 하는 것은 레이아웃에 둠
- 기본 레이아웃: `/app/View/Layouts/default.ctp`. 전체 모양을 바꾸려면 여기서 시작함
- 다른 레이아웃 파일도 `/app/View/Layouts`에 둠
- 레이아웃에는 뷰 출력 위치인 `$this->fetch('content')`가 있어야 함

```php
<!DOCTYPE html>
<html lang="en">
<head>
<title><?php echo $this->fetch('title'); ?></title>
<link rel="shortcut icon" href="favicon.ico" type="image/x-icon">
<!-- Include external files and scripts here (See HTML helper for more info.) -->
<?php
echo $this->fetch('meta');
echo $this->fetch('css');
echo $this->fetch('script');
?>
</head>
<body>

<!-- If you'd like some sort of menu to
show up on all of your views, include it here -->
<div id="header">
    <div id="menu">...</div>
</div>

<!-- Here's where I want my views to be displayed -->
<?php echo $this->fetch('content'); ?>

<!-- Add a footer to each displayed page -->
<div id="footer">...</div>

</body>
</html>
```

- 참고: 2.1 이전에는 `fetch()`가 없었음
  - `fetch('content')`는 `$content_for_layout`을 대체함
  - `fetch('meta')`, `fetch('css')`, `fetch('script')`의 내용은 2.0에서 `$scripts_for_layout` 변수에 들어 있었음
- `script`, `css`, `meta` 블록: 뷰에서 내장 HTML 헬퍼로 정의한 내용을 담음
  - 뷰 파일에서 `HtmlHelper::css()`나 `HtmlHelper::script()`를 쓸 때 `'inline' => false`를 지정하면 같은 이름의 블록에 들어감
- `content` 블록: 렌더링된 뷰의 내용
- `$title_for_layout`: 페이지 제목. 자동 생성되지만 컨트롤러/뷰에서 다른 뷰 변수처럼 덮어쓸 수 있음
  - 2.5부터 deprecated. 레이아웃에서 `$this->fetch('title')`, 뷰에서 `$this->assign('title', 'page title')` 사용
- 레이아웃은 원하는 만큼 만들 수 있고, 컨트롤러나 뷰의 `View::$layout` 속성으로 전환함

```php
// From a controller
public function admin_view() {
    // Stuff
    $this->layout = 'admin';
}

// From a view file
$this->layout = 'loggedin';
```

- 예: 작은 광고 배너용 레이아웃을 따로 두고 특정 액션에 지정

```php
class UsersController extends AppController {
    public function view_active() {
        $this->set('title_for_layout', 'View Active Users');
        $this->layout = 'default_small_ad';
    }

    public function view_image() {
        $this->layout = 'image';
        // Output user image
    }
}
```

- 코어 레이아웃 (default 외)
  - `ajax`: 빈 레이아웃. AJAX 응답 작성에 편리함 (대부분의 AJAX 호출은 일부 마크업만 필요함)
  - `flash`: `Controller::flash()` 메서드가 보여주는 메시지용
  - `xml`, `js`, `rss`: text/html이 아닌 콘텐츠를 빠르게 제공하기 위한 레이아웃

#### Using layouts from plugins (2.1+에서 추가)

- 플러그인의 레이아웃은 `plugin syntax` 사용

```php
class UsersController extends AppController {
    public function view_active() {
        $this->layout = 'Contacts.contact';
    }
}
```

<a id="view-elements"></a>

### Elements

- 여러 페이지에서 반복되는 작은 표현 코드 블록을 Element라고 함
  - 광고, 도움말 박스, 내비게이션, 추가 메뉴, 로그인 폼, 콜아웃 등
- 다른 뷰, 레이아웃, 다른 엘리먼트 안에 포함할 수 있는 미니 뷰임
- 위치: `/app/View/Elements/`, 확장자 `.ctp`
- 뷰의 `element()` 메서드로 출력

```php
echo $this->element('helpbox');
```

#### Passing Variables into an Element

- 두 번째 인자로 데이터 전달

```php
echo $this->element('helpbox', array(
    "helptext" => "Oh, this text is very helpful."
));
```

- 엘리먼트 파일 안에서는 전달된 배열의 키가 변수로 사용 가능함 (`Controller::set()`이 뷰에 동작하는 방식과 같음)

```text
// Inside app/View/Elements/helpbox.ctp
echo $helptext; // Outputs "Oh, this text is very helpful."
```

- `View::element()`의 세 번째 인자 옵션: `cache`, `callbacks`

```php
echo $this->element('helpbox', array(
        "helptext" => "This is passed to the element as $helptext",
        "foobar" => "This is passed to the element as $foobar",
    ),
    array(
        // Uses the "long_view" cache configuration
        "cache" => "long_view",
        // Set to true to have before/afterRender called for the element
        "callbacks" => true
    )
);
```

- 엘리먼트 캐시는 `Cache` 클래스를 사용함. 설정해 둔 아무 Cache 설정에나 저장 가능
- 같은 엘리먼트의 여러 버전을 캐시하려면 고유한 key 지정

```php
$this->element('helpbox', array(), array(
        "cache" => array('config' => 'short', 'key' => 'unique value')
    )
);
```

- `requestAction()`과 결합하면 컨트롤러 액션에서 뷰 변수를 받아 엘리먼트에 공급할 수 있음
  - 엘리먼트용 뷰 변수를 준비하는 컨트롤러 액션을 만들고, `element()`의 두 번째 인자에서 `requestAction()` 호출

```php
class PostsController extends AppController {
    // ...
    public function index() {
        $posts = $this->paginate();
        if ($this->request->is('requested')) {
            return $posts;
        }
        $this->set('posts', $posts);
    }
}
```

- 엘리먼트에서 최근 5개 글 출력 예

```php
<h2>Latest Posts</h2>
<?php
  $posts = $this->requestAction(
    'posts/index/sort:created/direction:desc/limit:5'
  );
?>
<ol>
<?php foreach ($posts as $post): ?>
      <li><?php echo $post['Post']['title']; ?></li>
<?php endforeach; ?>
</ol>
```

#### Caching Elements

- `cache` 파라미터를 주면 뷰 캐싱 사용 가능
  - `true`: `'default'` Cache 설정에 캐시
  - 문자열/배열: 사용할 캐시 설정 지정

- 한 뷰에서 같은 엘리먼트를 여러 번 캐시 렌더링한다면 매번 다른 `key`를 지정해야 이전 결과를 덮어쓰지 않음

```php
echo $this->element(
    'helpbox',
    array('var' => $var),
    array('cache' => array('key' => 'first_use', 'config' => 'view_long')
);

echo $this->element(
    'helpbox',
    array('var' => $differenVar),
    array('cache' => array('key' => 'second_use', 'config' => 'view_long')
);
```

- 모든 엘리먼트 캐시에 같은 설정을 쓰려면 `View::$elementCache`에 설정 이름 지정. 설정이 주어지지 않을 때 이 값을 사용함

#### Requesting Elements from a Plugin

- 2.0: `plugin` 옵션 사용 (1.x의 `data` 옵션에서 분리됨)

```php
echo $this->element('helpbox', array(), array('plugin' => 'Contacts'));
```

- 2.1: `plugin syntax` 사용
  - 플러그인 컨트롤러/액션의 뷰를 렌더링 중이면 다른 플러그인 이름이 없는 한 플러그인 이름이 자동으로 앞에 붙음
  - 플러그인에 엘리먼트가 없으면 메인 APP 폴더에서 찾음

```php
echo $this->element('Contacts.helpbox');
```

- 플러그인의 뷰 안이라면 플러그인 이름 생략 가능. Contacts 플러그인의 `ContactsController`에서 다음 두 줄은 동일함

```php
echo $this->element('helpbox');
// and
echo $this->element('Contacts.helpbox');
```

- 2.1에서 변경: `$options[plugin]` 옵션 deprecated, `Plugin.element` 지원 추가

### Creating your own view classes

- 새로운 데이터 뷰 타입이나 커스텀 렌더링 로직이 필요할 때 커스텀 View 클래스 작성
- 컨벤션
  - 파일 위치: `App/View`. 예: `App/View/PdfView.php`
  - 클래스명 접미사 `View`. 예: `PdfView`
  - 참조할 때는 `View` 접미사 생략. 예: `$this->viewClass = 'Pdf';`
- `View`를 상속해야 정상 동작함

```php
// In App/View/PdfView.php

App::uses('View', 'View');
class PdfView extends View {
    public function render($view = null, $layout = null) {
        // Custom logic here.
    }
}
```

- `render()`를 교체하면 콘텐츠 렌더링 방식을 완전히 제어할 수 있음

### View API

- View 메서드는 모든 뷰, 엘리먼트, 레이아웃 파일에서 `$this->method()`로 호출함

| 메서드 | 설명 |
| --- | --- |
| `set(string $var, mixed $value)` | Controller의 `set()`과 같음. 뷰에서 set한 변수는 이후 렌더링되는 레이아웃과 엘리먼트에서 사용 가능 |
| `get(string $var, $default = null)` | 뷰 변수 값 조회. `$default` 인자는 2.5에서 추가됨 |
| `getVar(string $var)` | 뷰 변수 조회. 2.3부터 deprecated, `get()` 사용 |
| `getVars()` | 현재 렌더링 스코프의 모든 뷰 변수 이름 배열 반환 |
| `element(string $elementPath, array $data, array $options = array())` | 엘리먼트(뷰 조각) 렌더링 |
| `uuid(string $object, mixed $url)` | 객체 타입과 URL 기반의 고유한(비랜덤) DOM ID 생성. JsHelper 등에서 사용 |
| `addScript(string $name, string $content)` | 내부 스크립트 버퍼에 추가(레이아웃의 `$scripts_for_layout`). 2.1부터 deprecated, view blocks 사용 |
| `blocks()` | 정의된 모든 블록 이름 배열 반환 |
| `start($name)` | 캡처 블록 시작 (2.1+) |
| `end()` | 가장 최근에 열린 캡처 블록 종료 (2.1+) |
| `append($name, $content)` | 블록 뒤에 추가 (2.1+) |
| `prepend($name, $content)` | 블록 앞에 추가 (2.3+) |
| `startIfEmpty($name)` | 블록이 비어 있을 때만 시작. 이미 정의되어 있으면 캡처 내용 폐기 (2.3+) |
| `assign($name, $content)` | 블록 값 할당. 기존 내용 덮어씀 (2.1+) |
| `fetch($name, $default = '')` | 블록 값 조회. 비었거나 없으면 `''` (2.1+) |
| `extend($name)` | 현재 뷰/엘리먼트/레이아웃을 지정한 것으로 확장 (2.1+) |

- 속성
  - `layout`: 현재 뷰를 감쌀 레이아웃
  - `elementCache`: 엘리먼트 캐시에 쓸 기본 캐시 설정. `element()`의 `cache` 옵션으로 개별 오버라이드 가능

- 뷰 파일에서 `set()` 예

```php
$this->set('activeMenuButton', 'posts');
```

- 이후 레이아웃에서 `$activeMenuButton` 변수가 `'posts'` 값으로 사용 가능함

- `uuid()` 예

```php
$uuid = $this->uuid(
  'form',
  array('controller' => 'posts', 'action' => 'index')
);
// $uuid contains 'form0425fe3bad'
```

<a id="themes"></a>

## Themes

> 원문: https://book.cakephp.org/2/en/views/themes.html

- 테마를 사용하면 페이지의 룩앤필을 쉽게 전환할 수 있음
- 컨트롤러에서 테마 이름 지정

```php
class ExampleController extends AppController {
    public $theme = 'Example';
}
```

- 2.1에서 변경: 2.1 이전에는 `$this->viewClass = 'Theme'` 설정이 필요했음. 2.1부터 일반 `View` 클래스가 테마를 지원함
- 액션이나 `beforeFilter`, `beforeRender` 콜백에서도 테마 변경 가능

```php
$this->theme = 'AnotherExample';
```

- 테마 뷰 파일 위치: `/app/View/Themed/` 아래 테마 이름 폴더
  - 예: `/app/View/Themed/AnotherExample`
  - 테마 이름은 CamelCase로 써야 함
- `/app/View/Themed/Example/` 내부 폴더 구조는 `/app/View/`와 동일함
  - Posts 컨트롤러 edit 액션 뷰: `/app/View/Themed/Example/Posts/edit.ctp`
  - 레이아웃: `/app/View/Themed/Example/Layouts/`
- 테마에서 뷰 파일을 찾지 못하면 `/app/View/`에서 찾음 → 마스터 뷰를 두고 테마에서 필요한 것만 오버라이드하는 방식 가능

### Theme assets

- 테마는 뷰 파일 외에 정적 에셋도 가질 수 있음. 테마의 webroot 디렉터리에 둠 → 패키징, 배포가 쉬움
- 개발 중에는 테마 에셋 요청을 `Dispatcher`가 처리함
- 프로덕션에서는 성능을 위해 테마 에셋을 애플리케이션 webroot로 심볼릭 링크하거나 복사하는 것을 권장함
- 테마 webroot 디렉터리 구조

```text
app/View/Themed/<themeName>/webroot<path_to_file>
```

- 내장 헬퍼는 모두 테마를 인식해 올바른 경로를 생성함. 테마 폴더에 파일이 없으면 메인 webroot를 사용함

```php
//When in a theme with the name of 'purple_cupcake'
$this->Html->css('main.css');

//creates a path like
/theme/purple_cupcake/css/main.css

//and links to
app/View/Themed/PurpleCupcake/webroot/css/main.css
```

### Increasing performance of plugin and theme assets

- PHP를 거쳐 에셋을 제공하는 것은 PHP 없이 제공하는 것보다 항상 느림
- 더 높은 성능이 필요하면 플러그인/테마 에셋을 CakePHP가 사용하는 경로와 일치하는 `app/webroot` 하위 디렉터리로 심볼릭 링크하거나 복사함
  - `app/Plugin/DebugKit/webroot/js/my_file.js` → `app/webroot/debug_kit/js/my_file.js`
  - `app/View/Themed/Navy/webroot/css/navy.css` → `app/webroot/theme/Navy/css/navy.css`

<a id="json-and-xml-views"></a>

## JSON and XML views

> 원문: https://book.cakephp.org/2/en/views/json-and-xml-views.html

- 2.1에서 추가된 두 View 클래스 `XmlView`, `JsonView`. XML/JSON 응답을 쉽게 만들고 `RequestHandlerComponent`와 통합됨
- `RequestHandlerComponent`를 활성화하고 `xml`/`json` 확장자 지원을 켜면 자동으로 새 뷰 클래스를 활용함
- 이하 둘을 데이터 뷰(data views)라고 부름
- 데이터 뷰 생성 방식 두 가지
  - `_serialize` 키 사용
  - 일반 뷰 파일 작성

### Enabling data views in your application

- 1\. `Router::parseExtensions()`로 json/xml 확장자 활성화 → Router가 여러 확장자를 처리함
- 2\. 컨트롤러 components에 `RequestHandlerComponent` 추가 → 콘텐츠 타입에 따라 뷰 클래스 자동 전환
  - `viewClassMap` 설정으로 타입을 커스텀 클래스에 매핑하거나 다른 데이터 타입을 매핑할 수 있음
  - `RequestHandlerComponent::viewClassMap()` 메서드는 2.3에서 추가됨. 이전 버전에서는 viewClassMap 설정이 동작하지 않음
- routes 파일에 `Router::parseExtensions('json');`를 추가하면 `.json` 확장자 요청이나 `Accept: application/json` 헤더 요청에서 뷰 클래스가 자동 전환됨

### Using data views with the serialize key

- `_serialize`는 데이터 뷰 사용 시 어떤 뷰 변수를 직렬화할지 지정하는 특수 뷰 변수임
- json/xml로 변환하기 전에 별도 포맷팅이 필요 없으면 뷰 파일 작성을 생략할 수 있음
- 포맷팅이나 가공이 필요하면 뷰 파일을 사용해야 함
- 값은 문자열 또는 뷰 변수 이름 배열

```php
class PostsController extends AppController {
    public $components = array('RequestHandler');

    public function index() {
        $this->set('posts', $this->Paginator->paginate());
        $this->set('_serialize', array('posts'));
    }
}
```

- 배열로 여러 뷰 변수를 결합할 수 있음

```php
class PostsController extends AppController {
    public $components = array('RequestHandler');

    public function index() {
        // some code that created $posts and $comments
        $this->set(compact('posts', 'comments'));
        $this->set('_serialize', array('posts', 'comments'));
    }
}
```

- 배열로 정의하면 `XmlView` 사용 시 최상위 `<response>` 요소가 자동으로 추가됨
- 문자열 값과 XmlView를 함께 쓸 때는 뷰 변수가 단일 최상위 요소를 가져야 함. 그렇지 않으면 Xml 생성 실패

### Using a data view with view files

- 최종 출력 전에 뷰 콘텐츠를 가공해야 할 때 뷰 파일 사용
- 예: 생성된 HTML 필드를 JSON 응답에서 제외

```php
// Controller code
class PostsController extends AppController {
    public function index() {
        $this->set(compact('posts', 'comments'));
    }
}

// View code - app/View/Posts/json/index.ctp
foreach ($posts as &$post) {
    unset($post['Post']['generated_html']);
}
echo json_encode(compact('posts', 'comments'));
```

- 더 복잡한 가공이나 헬퍼를 이용한 포맷팅도 가능함
- 참고: 데이터 뷰 클래스는 레이아웃을 지원하지 않음. 뷰 파일이 직렬화된 내용을 출력한다고 가정함

### JSONP response (2.4+에서 추가)

- `JsonView`에서 특수 뷰 변수 `_jsonp`로 JSONP 응답 활성화
- `true`: 쿼리스트링 파라미터 `callback`이 있으면 그 함수 이름으로 json 응답을 감쌈
- "callback" 대신 다른 파라미터 이름을 쓰려면 `_jsonp`에 그 이름을 지정함

## Media Views

> 원문: https://book.cakephp.org/2/en/views/media-view.html

- `MediaView` 클래스. 2.3부터 deprecated → `CakeResponse::file()` 사용
- 바이너리 파일을 사용자에게 전송하는 용도. webroot 밖 디렉터리 파일을 인증 후 전달하는 데 쓰임
- 컨트롤러에서 `viewClass`를 `Media`로 지정하고 파라미터를 set함

```php
class ExampleController extends AppController {
    public function download() {
        $this->viewClass = 'Media';
        // Download app/outside_webroot_dir/example.zip
        $params = array(
            'id'        => 'example.zip',
            'name'      => 'example',
            'download'  => true,
            'extension' => 'zip',
            'path'      => APP . 'outside_webroot_dir' . DS
        );
        $this->set($params);
    }
}
```

- 설정 가능한 파라미터
  - `id`: 파일 서버상의 확장자 포함 파일명
  - `name`: 사용자에게 보낼 대체 파일명(확장자 제외)
  - `download`: 다운로드 강제 헤더 설정 여부(boolean)
  - `extension`: 파일 확장자. 내부 허용 mime 타입 목록과 대조하며, 목록(또는 `mimeType`)에 없으면 다운로드되지 않음
  - `path`: 마지막 디렉터리 구분자를 포함한 폴더명. 절대 경로 권장이나 `app/webroot` 기준 상대 경로도 가능
  - `mimeType`: 내부 허용 mime 목록에 병합할 추가 mime 타입 배열
  - `cache`: boolean 또는 정수. `true`면 브라우저 캐시 허용(기본 false), 정수면 캐시 만료까지의 초

## Helpers

> 원문: https://book.cakephp.org/2/en/views/helpers.html

### 개요

- 헬퍼는 프레젠테이션 레이어용 컴포넌트 같은 클래스임. 여러 뷰, 엘리먼트, 레이아웃에서 공유하는 표현 로직을 담음
- 코어 헬퍼: 올바른 마크업(폼 포함) 생성, 텍스트/시간/숫자 포맷팅, AJAX 기능 등을 지원함

<a id="configuring-helpers"></a>

### Using and Configuring Helpers

- 컨트롤러의 `Controller::$helpers` 속성에 헬퍼 이름을 추가해 활성화함

```php
class BakeriesController extends AppController {
    public $helpers = array('Form', 'Html', 'Js', 'Time');
}
```

- 플러그인 헬퍼는 `plugin syntax` 사용

```php
class BakeriesController extends AppController {
    public $helpers = array('Blog.Comment');
}
```

- 액션 안에서 추가하면 해당 액션에서만 사용 가능 → 다른 액션의 처리 부담을 줄이고 컨트롤러를 정돈함

```php
class BakeriesController extends AppController {
    public function bake() {
        $this->helpers[] = 'Time';
    }
    public function mix() {
        // The Time helper is not loaded here and thus not available
    }
}
```

- 모든 컨트롤러에서 쓰려면 `/app/Controller/AppController.php`의 `$helpers`에 추가함. 기본 Html, Form 헬퍼 포함을 잊지 말 것

```php
class AppController extends Controller {
    public $helpers = array('Form', 'Html', 'Js', 'Time');
}
```

- 헬퍼에 옵션 전달 가능. 속성 값 설정이나 동작 변경에 사용함

```php
class AwesomeHelper extends AppHelper {
    public function __construct(View $view, $settings = array()) {
        parent::__construct($view, $settings);
        debug($settings);
    }
}

class AwesomeController extends AppController {
    public $helpers = array('Awesome' => array('option1' => 'value1'));
}
```

- 2.3부터 옵션은 헬퍼의 `Helper::$settings` 속성과 병합됨
- `className` 옵션: 별칭(alias) 헬퍼 생성. `$this->Html` 같은 공통 헬퍼 참조를 커스텀 구현으로 교체할 때 유용함

```php
// app/Controller/PostsController.php
class PostsController extends AppController {
    public $helpers = array(
        'Html' => array(
            'className' => 'MyHtml'
        )
    );
}

// app/View/Helper/MyHtmlHelper.php
App::uses('HtmlHelper', 'View/Helper');
class MyHtmlHelper extends HtmlHelper {
    // Add your code to override the core HtmlHelper
}
```

- 위 설정으로 뷰의 `$this->Html`이 `MyHtmlHelper`를 가리킴
- 참고: 별칭은 다른 헬퍼 내부를 포함해 해당 헬퍼가 쓰이는 모든 곳의 인스턴스를 교체함
- 클래스 선언에 넣을 수 없는 설정은 컨트롤러 `beforeRender` 콜백에서 지정

```php
class PostsController extends AppController {
    public function beforeRender() {
        parent::beforeRender();
        $this->helpers['CustomStuff'] = $this->_getCustomStuffSettings();
    }
}
```

### Using Helpers

- 설정한 헬퍼는 뷰의 public 속성으로 노출됨

```php
echo $this->Html->css('styles');
```

- 로드된 헬퍼는 `$this->{$helperName}`으로 접근함
- 뷰 안에서 동적으로 헬퍼를 로드하려면 뷰의 `HelperCollection` 사용

```php
$mediaHelper = $this->Helpers->load('Media', $mediaSettings);
```

- HelperCollection도 CakePHP의 다른 collection과 같은 collection API를 지원함

### Callback methods

- 헬퍼는 뷰 렌더링 과정을 확장하는 여러 콜백을 제공함. [Helper API](#helper-api)와 Collections 문서 참고

### Creating Helpers

- 예: 여러 곳에서 쓰는 특정 CSS 스타일 링크를 출력하는 LinkHelper를 `/app/View/Helper`에 작성

```php
/* /app/View/Helper/LinkHelper.php */
App::uses('AppHelper', 'View/Helper');

class LinkHelper extends AppHelper {
    public function makeEdit($title, $url) {
        // Logic to create specially formatted link goes here...
    }
}
```

- 참고: 헬퍼는 `AppHelper` 또는 `Helper`를 상속하거나 Helper API의 모든 콜백을 구현해야 함

#### Including other Helpers

- 다른 헬퍼 기능을 쓰려면 컨트롤러와 같은 형식의 `$helpers` 배열 지정

```php
/* /app/View/Helper/LinkHelper.php (using other helpers) */
App::uses('AppHelper', 'View/Helper');

class LinkHelper extends AppHelper {
    public $helpers = array('Html');

    public function makeEdit($title, $url) {
        // Use the HTML helper to output
        // formatted data:

        $link = $this->Html->link($title, $url, array('class' => 'edit'));

        return '<div class="editOuter">' . $link . '</div>';
    }
}
```

<a id="using-helpers"></a>

#### Using your Helper

- `/app/View/Helper/`에 만든 헬퍼를 컨트롤러 `$helpers`에 포함

```php
class PostsController extends AppController {
    public $helpers = array('Link');
}
```

- 뷰에서 헬퍼 이름의 객체로 사용

```php
<!-- make a link using the new helper -->
<?php echo $this->Link->makeEdit('Change this Recipe', '/recipes/edit/5'); ?>
```

### Creating Functionality for All Helpers

- 모든 헬퍼는 특수 클래스 AppHelper를 상속함 (모델이 AppModel, 컨트롤러가 AppController를 상속하는 것과 같음)
- 모든 헬퍼에 공통 기능을 주려면 `/app/View/Helper/AppHelper.php` 작성

```php
App::uses('Helper', 'View');

class AppHelper extends Helper {
    public function customMethod() {
    }
}
```

<a id="helper-api"></a>

### Helper API

- `Helper`: 헬퍼 기본 클래스. 유틸리티 메서드와 다른 헬퍼 로딩 기능을 제공함
- `webroot($file)`: 파일명을 애플리케이션 webroot 경로로 변환. 테마가 활성이고 테마 webroot에 파일이 있으면 테마 파일 경로 반환
- `url($url, $full = false)`: HTML 이스케이프된 URL 생성. `Router::url()`에 위임
- `value($options = array(), $field = null, $key = 'value')`: 주어진 input 이름의 값 조회
- `domId($options = null, $id = 'id')`: 현재 선택된 필드의 CamelCase id 값 생성. AppHelper에서 오버라이드하면 ID 속성 생성 방식 변경 가능

#### Callbacks

- `beforeRenderFile($viewFile)`: 각 뷰 파일 렌더링 전 호출. 엘리먼트, 뷰, 부모 뷰, 레이아웃 포함
- `afterRenderFile($viewFile, $content)`: 각 뷰 파일 렌더링 후 호출. `$content`를 수정해 반환하면 브라우저에 표시될 내용 변경 가능
- `beforeRender($viewFile)`: 컨트롤러 `beforeRender` 이후, 컨트롤러가 뷰와 레이아웃을 렌더링하기 전 호출. 렌더링할 파일을 인자로 받음
- `afterRender($viewFile)`: 뷰 렌더링 후, 레이아웃 렌더링 시작 전 호출
- `beforeLayout($layoutFile)`: 레이아웃 렌더링 시작 전 호출. 레이아웃 파일명을 인자로 받음
- `afterLayout($layoutFile)`: 레이아웃 렌더링 완료 후 호출

## FormHelper

> 원문: https://book.cakephp.org/2/en/core-libraries/helpers/form.html

### 개요

- `FormHelper(View $view, array $settings = array())`
- 폼 생성의 대부분을 담당함. 폼을 빠르게 만들고 유효성 검사, 값 재채움(re-population), 레이아웃 작업을 간소화함
- 컨벤션으로 거의 모든 것을 자동 처리하거나, 특정 메서드로 필요한 부분만 생성할 수 있음

### Creating Forms

#### `create(string $model = null, array $options = array())`

- 여는 form 태그를 출력함
- 모든 파라미터는 선택 사항임. 인자 없이 호출하면 현재 컨트롤러로, 현재 URL을 통해 제출하는 폼으로 간주함
- 기본 제출 메서드는 POST
- 폼 요소에 DOM ID가 붙음. 모델 이름 + 컨트롤러 액션 이름을 CamelCase로 생성함. UsersController 뷰에서 호출하면 다음과 같음

```html
<form id="UserAddForm" method="post" action="/users/add">
```

- 참고: `$model`에 `false`를 넘기면 폼 데이터가 `$this->request->data['Model']`이 아닌 `$this->request->data`에 바로 들어감. DB와 무관한 짧은 폼에 유용함
- 모델 이름을 지정하면 폼의 *context*가 됨
  - 모든 필드는 (따로 지정하지 않는 한) 이 모델에 속한다고 가정함
  - 참조하는 모든 모델은 이 모델과 연관되어 있다고 가정함
  - 모델을 지정하지 않으면 현재 컨트롤러의 기본 모델 사용

```php
// If you are on /recipes/add
echo $this->Form->create('Recipe');

<form id="RecipeAddForm" method="post" action="/recipes/add">
```

- add/edit 폼 자동 판별
  - `$this->request->data`에 폼 모델 이름의 요소가 있고 그 안에 비어 있지 않은 기본 키 값이 있으면 edit 폼을 생성함

```php
// Controller/RecipesController.php:
public function edit($id = null) {
    if (empty($this->request->data)) {
        $this->request->data = $this->Recipe->findById($id);
    } else {
        // Save logic goes here
    }
}

// View/Recipes/edit.ctp:
// Since $this->request->data['Recipe']['id'] = 5,
// we will get an edit form
<?php echo $this->Form->create('Recipe'); ?>
```

```html
<form id="RecipeEditForm" method="post" action="/recipes/edit/5">
<input type="hidden" name="_method" value="PUT" />
```

- edit 폼이므로 기본 HTTP 메서드를 오버라이드하는 hidden input이 생성됨
- 플러그인 모델의 폼은 반드시 `plugin syntax` 사용

```php
echo $this->Form->create('ContactManager.Contact');
```

- 2.0에서 변경: 모든 폼의 기본 URL은 passed, named, querystring 파라미터를 포함한 현재 URL임. `$options['url']`로 오버라이드 가능

#### Options for create()

- `$options['type']`: 생성할 폼 타입. `'post'`, `'get'`, `'file'`, `'put'`, `'delete'`
  - `post`/`get`: 제출 메서드를 해당 값으로 변경

```php
echo $this->Form->create('User', array('type' => 'get'));
```

```html
<form id="UserAddForm" method="get" action="/users/add">
```

  - `file`: 메서드를 post로 하고 `enctype="multipart/form-data"` 추가. 폼에 파일 요소가 있으면 필수이며, 없으면 파일 업로드가 동작하지 않음

```php
echo $this->Form->create('User', array('type' => 'file'));
```

  - `put`/`delete`: 기능상 post 폼이지만 제출 시 HTTP 메서드를 PUT/DELETE로 오버라이드함 → 브라우저에서 REST 흉내

- `$options['action']`: 현재 컨트롤러의 특정 액션으로 폼을 보냄

```php
echo $this->Form->create('User', array('action' => 'login'));
```

  - 2.8.0부터 deprecated. `$options['url']`과 `$options['id']` 사용 (2.5.2에서는 정상 사용 가능)

- `$options['url']`: 현재 컨트롤러 밖의 액션이면 URL 지정. 애플리케이션 상대 URL 가능

```php
echo $this->Form->create(false, array(
    'url' => array('controller' => 'recipes', 'action' => 'add'),
    'id' => 'RecipesAdd'
));
```

- 외부 도메인도 가능

```php
echo $this->Form->create(false, array(
    'url' => 'https://www.google.com/search',
    'type' => 'get'
));
```

  - 다양한 URL 형태는 `HtmlHelper::url()` 참고
  - 2.8.0에서 변경: form action에 URL을 출력하지 않으려면 `'url' => false` 사용 (2.5.2에서는 사용 불가)

- `$options['default']`: `false`면 submit 버튼을 눌러도 폼이 제출되지 않음. AJAX로 제출할 폼에서 기본 동작을 막고 데이터를 직접 보낼 때 사용
- `$options['inputDefaults']`: `input()`의 기본 옵션 집합 선언

```php
echo $this->Form->create('User', array(
    'inputDefaults' => array(
        'label' => false,
        'div' => false
    )
));
```

- 이후 생성되는 모든 input이 이 옵션을 상속함. `input()` 호출에서 옵션을 지정하면 오버라이드됨

```php
echo $this->Form->input('password'); // No div, no label
// has a label element
echo $this->Form->input(
    'username',
    array('label' => 'Username')
);
```

- HTML5 브라우저 검증 전체 비활성화: `create()`에 `'novalidate' => true`

### Closing the Form

#### `end($options = null, $secureAttributes = array())`

- 폼을 완성함. 보통 닫는 form 태그만 출력하지만, `SecurityComponent`가 요구하는 hidden 요소도 삽입함

```php
<?php echo $this->Form->create(); ?>

<!-- Form elements go here -->

<?php echo $this->Form->end(); ?>
```

- 첫 인자로 문자열을 주면 해당 이름의 submit 버튼과 닫는 태그 출력

```php
<?php echo $this->Form->end('Finish'); ?>
```

```html
<div class="submit">
    <input type="submit" value="Finish" />
</div>
</form>
```

- 배열로 세부 설정 가능

```php
$options = array(
    'label' => 'Update',
    'div' => array(
        'class' => 'glass-pill',
    )
);
echo $this->Form->end($options);
```

- 참고: `SecurityComponent`를 쓴다면 반드시 `end()`로 폼을 닫아야 함
- `$secureAttributes` 파라미터는 2.5에서 추가됨

<a id="automagic-form-elements"></a>

### Creating form elements

#### `input(string $fieldName, array $options = array())`

- 주어진 모델 필드를 검사해 적절한 input을 자동 생성함. 내부적으로 다른 FormHelper 메서드에 위임함
- 주어진 `Model.field`에 대해 생성하는 요소
  - 감싸는 div
  - label 요소
  - input 요소(들)
  - 해당 시 에러 메시지 요소
- 컬럼 데이터 타입별 생성 input

| 컬럼 타입 | 생성되는 폼 필드 |
| --- | --- |
| string (char, varchar 등) | text |
| boolean, tinyint(1) | checkbox |
| text | textarea |
| text, 이름이 password, passwd, psword | password |
| text, 이름이 email | email |
| text, 이름이 tel, telephone, phone | tel |
| date | day, month, year select |
| datetime, timestamp | day, month, year, hour, minute, meridian select |
| time | hour, minute, meridian select |
| binary | file (2.5+에서 추가) |

- 모델 필드의 검증 규칙에 `allowEmpty => true`가 없으면 감싸는 div에 `required` 클래스가 추가됨
  - 제약: 해당 모델이 이번 요청에서 로드되었거나 `create()`에 준 모델과 직접 연관되어 있어야 함
- 2.3부터 검증 규칙에 따라 HTML5 `required` 속성도 추가됨
  - 필드별로 옵션의 `required` 키로 명시적 오버라이드 가능
  - 폼 전체 브라우저 검증을 건너뛰려면 `submit()` 버튼에 `'formnovalidate' => true`, 또는 `create()`에 `'novalidate' => true`
- 예: User 모델에 username(varchar), password(varchar), approved(datetime), quote(text)가 있을 때

```php
echo $this->Form->create();

echo $this->Form->input('username');   //text
echo $this->Form->input('password');   //password
echo $this->Form->input('approved');   //day, month, year, hour, minute,
                                       //meridian
echo $this->Form->input('quote');      //textarea

echo $this->Form->end('Add');
```

- date 필드 옵션 예

```php
echo $this->Form->input('birth_dt', array(
    'label' => 'Date of birth',
    'dateFormat' => 'DMY',
    'minYear' => date('Y') - 70,
    'maxYear' => date('Y') - 18,
));
```

- `input()` 고유 옵션 외에 input 타입의 옵션과 아무 HTML 속성(예: onfocus)도 지정 가능함
- select 옵션 자동 연결
  - User hasAndBelongsToMany Group인 경우, 컨트롤러에서 camelCase 복수형 변수(group → groups, ExtraFunkyModel → extraFunkyModels)로 옵션을 set함

```php
$this->set('groups', $this->User->Group->find('list'));
```

- 뷰에서 multiple select 생성

```php
echo $this->Form->input('Group', array('multiple' => true));
```

- belongsTo/hasOne 관계(User belongsTo Group)라면 같은 방식으로 set한 뒤 외래 키 필드로 input 생성

```php
$this->set('groups', $this->User->Group->find('list'));

echo $this->Form->input('group_id');
```

- 모델 이름이 두 단어 이상(예: UserGroup)이면 복수형 camelCase로 set함

```php
$this->set('userGroups', $this->UserGroup->find('list'));
// or
$this->set(
    'reallyInappropriateModelNames',
    $this->ReallyInappropriateModelName->find('list')
);
```

- 참고: submit 버튼 생성에 `input()`을 쓰지 말고 `submit()`을 사용할 것

#### `inputs(mixed $fields = null, array $blacklist = null, $options = array())`

- `$fields`에 대한 input 집합 생성. `$fields`가 null이면 `$blacklist`에 있는 것을 제외한 현재 모델의 모든 필드 사용
- `fieldset`, `legend` 키로 fieldset/legend 렌더링 제어
  - `$this->Form->inputs(array('legend' => 'My legend'));` → 커스텀 legend
- `$fields`로 개별 input 커스터마이즈 가능

```php
echo $this->Form->inputs(array(
    'name' => array('label' => 'custom label')
));
```

- 추가 옵션
  - `fieldset`: `false`면 fieldset 비활성화. 문자열이면 fieldset 요소의 클래스명
  - `legend`: `false`면 legend 비활성화. 문자열이면 legend 텍스트

#### Field naming conventions

- 필드 이름을 지정하면 현재 모델 이름을 사용해 다음 형식의 input을 만듦

```html
<input type="text" id="ModelnameFieldname" name="data[Modelname][fieldname]">
```

- 폼의 모델이면 모델 이름 생략 가능. 연관 모델이나 임의 모델은 `Modelname.fieldname` 형식으로 지정

```php
echo $this->Form->input('Modelname.fieldname');
```

- `saveAll()`로 한 번에 저장할 배열을 만들려면 같은 필드명을 다음 컨벤션으로 여러 개 지정

```php
echo $this->Form->input('Modelname.0.fieldname');
echo $this->Form->input('Modelname.1.fieldname');
```

- FormHelper는 datetime input 생성에 필드 접미사(`year`, `month`, `day`, `hour`, `minute`, `meridian`)를 내부적으로 사용함
  - 이런 이름의 필드에서 input이 올바르게 나오지 않으면 `name` 속성으로 기본 동작을 오버라이드함

```php
echo $this->Form->input('Model.year', array(
    'type' => 'text',
    'name' => 'data[Model][year]'
));
```

#### input() 옵션

- `$options['type']`: 모델 introspection을 무시하고 input 타입 강제. 'file', 'password', HTML5가 지원하는 모든 타입 가능

```php
echo $this->Form->input('field', array('type' => 'file'));
echo $this->Form->input('email', array('type' => 'email'));
```

- `$options['div']`: 감싸는 div의 속성 설정
  - 문자열: div 클래스명
  - 배열: div 속성
  - `false`: div 출력 비활성화

- `$options['label']`: label 텍스트 지정. `false`면 label 출력 안 함. 배열이면 label 요소 속성 지정, `text` 키로 텍스트 지정

- `$options['error']`: 모델의 기본 에러 메시지 오버라이드(i18n 메시지 등). 감싸는 요소, 클래스명, HTML 이스케이프 여부를 하위 옵션으로 제어
  - 에러 메시지와 필드 클래스 모두 비활성화

```php
$this->Form->input('Model.field', array('error' => false));
```

- 에러 메시지만 비활성화하고 필드 클래스는 유지 (`errorMessage` 옵션은 2.3+에서 추가)

```php
$this->Form->input('Model.field', array('errorMessage' => false));
```

- 감싸는 요소 타입과 클래스 변경

```php
$this->Form->input('Model.field', array(
    'error' => array(
        'attributes' => array('wrap' => 'span', 'class' => 'bzzz')
    )
));
```

- 에러 메시지의 HTML 자동 이스케이프 방지

- 검증 규칙 이름을 키로 한 배열로 모델 에러 메시지 오버라이드

```php
$this->Form->input('Model.field', array(
    'error' => array('tooShort' => __('This is not long enough'))
));
```

- `$options['before']`, `$options['between']`, `$options['separator']`, `$options['after']`: `input()` 출력 내부에 마크업 삽입

```php
echo $this->Form->input('field', array(
    'before' => '--before--',
    'after' => '--after--',
    'between' => '--between---'
));
```

- radio input에서는 `separator`로 각 input/label 쌍 사이에 마크업 삽입

```php
echo $this->Form->input('field', array(
    'before' => '--before--',
    'after' => '--after--',
    'between' => '--between---',
    'separator' => '--separator--',
    'options' => array('1', '2'),
    'type' => 'radio'
));
```

  - `date`, `datetime` 타입에서는 `separator`가 select 요소 사이 문자열. 기본값 `'-'`

- `$options['format']`: 생성되는 HTML 순서 제어. 지원 키 `array('before', 'input', 'between', 'label', 'after','error')`
- `$options['inputDefaults']`: 반복되는 옵션을 `create()`에서 한 번에 지정. 나중에 바꾸려면 `FormHelper::inputDefaults()` 사용

```php
// No div, no label
echo $this->Form->input('password');

// has a label element
echo $this->Form->input('username', array('label' => 'Username'));
```

- `$options['maxlength']`: input의 `maxlength` 속성 지정
  - 생략 시, input 타입이 `text`, `textarea`, `email`, `tel`, `url`, `search`이고 필드 정의가 `decimal`, `time`, `datetime`이 아니면 DB 필드 length를 사용함

#### GET Form Inputs

- `GET` 폼에서는 input 이름이 사람이 읽기 쉬운 형태로 자동 축약됨

```php
// Makes <input name="email" type="text" />
echo $this->Form->input('User.email');

// Makes <select name="Tags" multiple="multiple">
echo $this->Form->input('Tags.Tags', array('multiple' => true));
```

- `name` 옵션으로 오버라이드

```php
// Makes the more typical <input name="data[User][email]" type="text" />
echo $this->Form->input('User.email', array('name' => 'data[User][email]'));
```

### Generating specific types of inputs

- 범용 `input()` 외에 타입별 메서드가 있음. input 위젯만 생성하므로 `label()`, `error()`와 조합해 완전히 커스텀한 폼 레이아웃 구성 가능

<a id="general-input-options"></a>

#### Common options

- 모든 input 메서드가 공유하며 `input()`도 지원하는 옵션
- `$options['class']`: input 클래스명

```php
echo $this->Form->input('title', array('class' => 'custom-class'));
```

- `$options['id']`: input의 DOM id 강제 지정
- `$options['default']`: 폼에 전달된 데이터에 해당 필드 값이 없을 때(또는 데이터가 전혀 없을 때) 사용할 기본값

```php
echo $this->Form->input('ingredient', array('default' => 'Sugar'));

$sizes = array('s' => 'Small', 'm' => 'Medium', 'l' => 'Large');
echo $this->Form->input(
    'size',
    array('options' => $sizes, 'default' => 'm')
);
```

  - 주의
    - `default`로 checkbox를 체크할 수 없음. 컨트롤러에서 `$this->request->data`에 값을 넣거나 `checked` 옵션을 true로 지정
    - date/datetime 필드 기본값은 `selected` 키로 지정
    - `false`로 기본값 지정 금지. false는 옵션 비활성화/제외에 쓰이므로 `'default' => false`는 아무 값도 설정하지 않음. `'default' => 0` 사용
- 위 옵션 외에 특수 옵션이 아닌 이름은 모두 HTML 속성으로 취급되어 input 요소에 적용됨

#### Options for select, checkbox and radio inputs

- `$options['selected']`: select 계열(select, date, time, datetime)에서 기본 선택 값 지정

```php
echo $this->Form->input('close_time', array(
    'type' => 'time',
    'selected' => '13:30:00'
));
```

  - date/datetime의 selected 키에는 UNIX 타임스탬프도 가능

- `$options['empty']`: `true`면 input을 비운 상태로 강제
  - select 목록에서는 빈 값의 option 생성. 문자열을 주면 그 텍스트를 표시

```php
echo $this->Form->input('field', array(
    'options' => array(1, 2, 3, 4, 5),
    'empty' => '(choose one)'
));
```

  - password 필드 기본값을 비우려면 `'value' => ''` 사용
  - date/datetime 필드에는 키-값 쌍 목록 지정 가능

```php
echo $this->Form->dateTime('Contact.date', 'DMY', '12',
    array(
        'empty' => array(
            'day' => 'DAY', 'month' => 'MONTH', 'year' => 'YEAR',
            'hour' => 'HOUR', 'minute' => 'MINUTE', 'meridian' => false
        )
    )
);
```

- `$options['hiddenField']`: checkbox, radio 등은 값이 없어도 `$this->request->data`에 키가 존재하도록 hidden input을 생성함

  - `$options['hiddenField'] = false`로 비활성화

```php
echo $this->Form->checkbox('published', array('hiddenField' => false));
```

  - 하나의 폼에 같은 이름의 input 그룹이 여러 개 있으면 첫 번째를 제외한 모든 그룹에 이 옵션을 지정해야 함
    - hidden input이 여러 곳에 있으면 마지막 그룹의 값만 저장됨 (앞 그룹 값이 hidden 값으로 덮어써짐)
  - hidden 값을 0 대신 다른 값(예: 'N')으로 지정 가능

```php
echo $this->Form->checkbox('published', array(
    'value' => 'Y',
    'hiddenField' => 'N',
));
```

#### Datetime options

- `$options['timeFormat']`: 시간 select 포맷. `12`, `24`, `null`
- `$options['dateFormat']`: 날짜 select 포맷. 'D', 'M', 'Y' 조합 또는 `null`. 지정 순서대로 input이 배치됨
- `$options['minYear']`, `$options['maxYear']`: 연도 select의 하한/상한
- `$options['orderYear']`: 연도 정렬 순서. `'asc'`, `'desc'`(기본값)
- `$options['interval']`: 분 select의 간격(분)

```php
echo $this->Form->input('Model.time', array(
    'type' => 'time',
    'interval' => 15
));
```

  - 위 예는 분 select에 15분 단위 4개 옵션 생성
- `$options['round']`: `up` 또는 `down`으로 반올림 방향 강제. 기본 null은 `interval` 기준 반올림(half up) (2.4+에서 추가)

### Form Element-Specific Methods

- 아래 예는 모두 `User` 모델 폼 기준이므로 생성 HTML이 User 모델을 참조함. 예: `name=data[User][username]`, `id=UserUsername`

#### `label(string $fieldName, string $text, array $options)`

- label 요소 생성. `$fieldName`으로 DOM id 생성, `$text`가 없으면 `$fieldName`을 inflect해 텍스트로 사용

```php
echo $this->Form->label('User.name');
echo $this->Form->label('User.name', 'Your username');
```

- `$options`는 HTML 속성 배열이거나 클래스명 문자열

```php
echo $this->Form->label('User.name', null, array('id' => 'user-label'));
echo $this->Form->label('User.name', 'Your username', 'highlight');
```

#### `text(string $name, array $options)`

- 이하 메서드는 특정 폼 요소 생성용. `$options`는 주로 HTML 태그 속성(value, DOM id 등) 지정에 쓰임

```php
echo $this->Form->text('username', array('class' => 'users'));
```

#### `password(string $fieldName, array $options)`

#### `hidden(string $fieldName, array $options)`

```php
echo $this->Form->hidden('id');
```

- edit 폼(`$this->request->data`에 User 데이터 존재)이면 값이 자동으로 채워짐. 예: data[User][id] = 10

- 2.0에서 변경: hidden 필드가 더 이상 class 속성을 제거하지 않음 → hidden 필드에 검증 에러가 있으면 error-field 클래스가 적용됨

#### `textarea(string $fieldName, array $options)`

```php
echo $this->Form->textarea('notes');
```

- edit 폼이면 값이 자동으로 채워짐
- `escape` 옵션: 내용 이스케이프 여부. 기본 `true`

```php
echo $this->Form->textarea('notes', array('escape' => false);
// OR....
echo $this->Form->input(
    'notes',
    array('type' => 'textarea', 'escape' => false)
);
```

- `$options['rows']`, `$options['cols']`: 행/열 수

```php
echo $this->Form->textarea(
    'textarea',
    array('rows' => '5', 'cols' => '5')
);
```

#### `checkbox(string $fieldName, array $options)`

- checkbox 요소 생성. 지정 필드의 데이터 제출을 강제하는 hidden input도 함께 생성함

```php
echo $this->Form->checkbox('done');
```

```html
<input type="hidden" name="data[User][done]" value="0" id="UserDone_" />
<input type="checkbox" name="data[User][done]" value="1" id="UserDone" />
```

- `value` 지정

- hidden input 미생성

#### `radio(string $fieldName, array $options, array $attributes)`

- radio 버튼 집합 생성
- 옵션
  - `$attributes['value']`: 기본 선택 값
  - `$attributes['separator']`: 버튼 사이 HTML (예: `<br />`)
  - `$attributes['between']`: legend와 첫 요소 사이 내용
  - `$attributes['disabled']`: `true` 또는 `'disabled'`면 모든 버튼 비활성화 (2.1에서 추가)
  - `$attributes['legend']`: 기본적으로 legend와 fieldset으로 감쌈. `false`면 제거
  - `$attributes['fieldset']`: legend가 false가 아닐 때 fieldset 클래스 지정 (2.8.5에서 추가, 2.5.2에서는 사용 불가)

```php
$options = array('M' => 'Male', 'F' => 'Female');
$attributes = array('legend' => false);
echo $this->Form->radio('gender', $options, $attributes);
```

- hidden input이 필요 없으면 `$attributes['value']`를 선택 값 또는 `false`로 지정

#### `select(string $fieldName, array $options, array $attributes)`

- `$options` 항목으로 채운 select 요소 생성. `$attributes['value']`가 기본 선택
- `$attributes`의 `empty`를 `false`로 하면 기본 빈 option 제거

```php
$options = array('M' => 'Male', 'F' => 'Female');
echo $this->Form->select('gender', $options);
```

- `escape` 속성: option 내용 HTML 엔티티 인코딩 여부. 기본 true

```php
$options = array('M' => 'Male', 'F' => 'Female');
echo $this->Form->select('gender', $options, array('escape' => false));
```

- `$attributes['options']`: select나 radio 그룹의 옵션을 수동 지정. type이 'radio'가 아니면 select로 간주

- 키-값 쌍으로도 지정 가능

- 계층 구조 데이터를 주면 optgroup 생성. 다중 checkbox, radio에서는 optgroup 대신 fieldset으로 감쌈

```php
$options = array(
   'Group 1' => array(
      'Value 1' => 'Label 1',
      'Value 2' => 'Label 2'
   ),
   'Group 2' => array(
      'Value 3' => 'Label 3'
   )
);
echo $this->Form->select('field', $options);
```

- `$attributes['multiple']`: `true`면 다중 선택 select. `'checkbox'`면 관련 checkbox 목록 출력

```php
echo $this->Form->select(
    'Model.field',
    $options,
    array('multiple' => true)
);

$options = array(
    'Value 1' => 'Label 1',
    'Value 2' => 'Label 2'
);
echo $this->Form->select('Model.field', $options, array(
    'multiple' => 'checkbox'
));
```

- `$attributes['disabled']`: checkbox 생성 시 전체(`true`) 또는 일부(값 배열) 비활성화. 배열 지원은 2.3에서 추가됨

```php
$options = array(
    'Value 1' => 'Label 1',
    'Value 2' => 'Label 2'
);
echo $this->Form->select('Model.field', $options, array(
    'multiple' => 'checkbox',
    'disabled' => array('Value 1')
));
```

- `$attributes['showParents']`: optgroup select에서 각 옵션 그룹의 부모 요소를 추가함

```php
$options = array(
    'First' => array('Label 1', 'Label 2'),
    'Second' => array('Second', 'Third'),
);
echo $this->Form->select('Model.field', $options, array(
    'showParents' => true
));
```

#### `file(string $fieldName, array $options)`

- 파일 업로드 필드를 넣으려면 먼저 폼 enctype이 `multipart/form-data`여야 함

```php
echo $this->Form->create('Document', array(
    'enctype' => 'multipart/form-data'
));
// OR
echo $this->Form->create('Document', array('type' => 'file'));

echo $this->Form->input('Document.submittedfile', array(
    'between' => '<br />',
    'type' => 'file'
));

// OR

echo $this->Form->file('Document.submittedfile');
```

- HTML 제약으로 file 타입 input에는 기본값을 넣을 수 없음. 폼을 표시할 때마다 비어 있음
- 제출 시 file 필드는 확장된 데이터 배열을 제공함 (Windows 서버 예, Unix에서는 `tmp_name` 경로가 다름)

```php
$this->request->data['Document']['submittedfile'] = array(
    'name' => 'conference_schedule.pdf',
    'type' => 'application/pdf',
    'tmp_name' => 'C:/WINDOWS/TEMP/php1EE.tmp',
    'error' => 0,
    'size' => 41737,
);
```

- 이 배열은 PHP 자체가 생성함. 자세한 내용은 PHP 매뉴얼의 파일 업로드 섹션 참고

#### Validating Uploads

- 파일 업로드 성공 여부를 검증하는 모델 메서드 예

```php
public function isUploadedFile($params) {
    $val = array_shift($params);
    if ((isset($val['error']) && $val['error'] == 0) ||
        (!empty( $val['tmp_name']) && $val['tmp_name'] != 'none')
    ) {
        return is_uploaded_file($val['tmp_name']);
    }
    return false;
}

echo $this->Form->create('User', array('type' => 'file'));
echo $this->Form->file('avatar');
```

- 참고: `$this->Form->file()`을 쓸 때 `create()`의 type 옵션을 'file'로 지정해 인코딩 타입을 설정할 것

### Creating buttons and submit elements

#### `submit(string $caption, array $options)`

- `$caption` 캡션의 submit 버튼 생성. `$caption`이 이미지 URL('.' 포함)이면 이미지 버튼으로 렌더링
- 기본적으로 `div`로 감쌈. `$options['div'] = false`로 해제

```php
echo $this->Form->submit();

echo $this->Form->submit('ok.png');
```

#### `button(string $title, array $options = array())`

- 지정 title의 HTML button 생성. `$options['type']`으로 타입 지정
  - `submit`: `$this->Form->submit`과 같음 (기본값)
  - `reset`: 폼 리셋 버튼
  - `button`: 일반 푸시 버튼

```php
echo $this->Form->button('A Button');
echo $this->Form->button('Another Button', array('type' => 'button'));
echo $this->Form->button('Reset the Form', array('type' => 'reset'));
echo $this->Form->button('Submit Form', array('type' => 'submit'));
```

- `escape` 옵션: `$title`의 HTML 엔티티 인코딩 여부. 기본 false

```php
echo $this->Form->button('Submit Form', array(
    'type' => 'submit',
    'escape' => true
));
```

#### `postButton(string $title, mixed $url, array $options = array ())`

- POST로 제출하는 `<form>`으로 감싼 `<button>` 태그 생성
- `<form>` 요소를 만들므로 열린 폼 안에서 쓰지 말 것. 열린 폼 안에서는 `submit()`이나 `button()` 사용

#### `postLink(string $title, mixed $url = null, array $options = array ())`

- POST 메서드로 URL에 접근하는 HTML 링크 생성. 브라우저 JavaScript 필요
- `<form>` 요소를 만들므로 기존 폼 안에서 쓰려면 `inline` 또는 `block` 옵션으로 새 폼을 기존 폼 밖에 렌더링해야 함
- 폼 제출 버튼만 필요하면 `submit()` 사용
- 버전 변경
  - 2.3: `method` 옵션 추가
  - 2.5: `inline`, `block` 옵션 추가. 생성된 form 태그를 링크와 함께 반환하지 않고 버퍼링해 중첩 form을 피함
    - `'inline' => false`면 `postLink` 콘텐츠 블록에 form 태그 추가. 다른 블록은 `block` 옵션으로 지정
  - 2.6: `$confirmMessage` 인자 deprecated, `$options`의 `confirm` 키 사용 (2.5.2에서는 `$confirmMessage` 인자 사용)

### Creating date and time inputs

#### `dateTime($fieldName, $dateFormat = 'DMY', $timeFormat = '12', $attributes = array())`

- 날짜와 시간 select input 집합 생성
- `$dateFormat`: 'DMY', 'MDY', 'YMD', 'NONE'
- `$timeFormat`: '12', '24', null
- attributes에 `array('empty' => false)`를 주면 빈 값을 표시하지 않고 현재 일시로 미리 선택됨

#### `year(string $fieldName, int $minYear, int $maxYear, array $attributes)`

- `$minYear`~`$maxYear` 연도로 채운 select 생성. `$attributes['empty']`가 false면 빈 option 없음

```php
echo $this->Form->year('purchased', 2000, date('Y'));
```

#### `month(string $fieldName, array $attributes)`

- 월 이름으로 채운 select 생성

- `monthNames` 속성으로 월 이름 배열 지정 가능. `false`면 숫자로 표시. 기본 월 이름은 국제화되어 번역 가능

```php
echo $this->Form->month('mob', array('monthNames' => false));
```

#### `day(string $fieldName, array $attributes)`

- 월의 일(숫자)로 채운 select 생성

#### `hour()`, `minute()`, `meridian()`

- `hour(string $fieldName, boolean $format24Hours, array $attributes)`: 시간 select
- `minute(string $fieldName, array $attributes)`: 분 select
- `meridian(string $fieldName, array $attributes)`: 'am', 'pm' select

### Displaying and checking errors

- `error(string $fieldName, mixed $text, array $options)`: 검증 에러가 있을 때 `$text`로 지정한 메시지 표시
  - `escape` (bool): 에러 내용 HTML 이스케이프 여부
  - `wrap` (mixed): div로 감쌀지 여부. 문자열이면 사용할 HTML 태그
  - `class` (string): 에러 메시지 클래스명
- `isFieldError(string $fieldName)`: 해당 필드에 검증 에러가 있으면 true

```php
if ($this->Form->isFieldError('gender')) {
    echo $this->Form->error('gender');
}
```

  - 참고: `input()`을 쓰면 에러는 기본으로 렌더링됨
- `tagIsInvalid()`: 현재 엔티티의 폼 필드에 에러가 없으면 false, 있으면 검증 메시지 반환

### Setting Defaults for all fields (2.2+에서 추가)

- `FormHelper::inputDefaults()`로 `input()`의 기본 옵션 선언

```php
$this->Form->inputDefaults(array(
        'label' => false,
        'div' => false,
        'class' => 'fancy'
    )
);
```

- 이후 생성되는 모든 input이 상속하며, `input()` 호출의 옵션으로 오버라이드 가능

```php
echo $this->Form->input('password'); // No div, no label with class 'fancy'
// has a label element same defaults
echo $this->Form->input(
    'username',
    array('label' => 'Username')
);
```

### Working with SecurityComponent

- `SecurityComponent`를 컨트롤러에 포함하기만 하면 CSRF, 폼 변조 방지 기능이 적용됨
- 이때 반드시 `FormHelper::end()`로 폼을 닫아야 특수 `_Token` input이 생성됨
- `unlockField($name)`: 필드를 `SecurityComponent` 필드 해싱에서 제외함. JavaScript로 필드를 조작할 수 있게 됨. `$name`은 input의 엔티티 이름

```php
$this->Form->unlockField('User.id');
```

- `secure(array $fields = array())`: 폼에 사용된 필드 기반 보안 해시 hidden 필드 생성

### 2.0 updates

- `$selected` 파라미터 제거
  - 여러 메서드에서 제거되고 `$attributes['value']` 키로 대체됨
  - 대상: `select()`, `dateTime()`, `year()`, `month()`, `day()`, `hour()`, `minute()`, `meridian()`
- 폼 기본 URL이 현재 액션
  - passed, named, querystring 파라미터를 포함한 현재 URL. `create()`의 `$options['url']`로 오버라이드
- `FormHelper::hidden()`
  - hidden 필드가 class 속성을 제거하지 않음 → 검증 에러 시 error-field 클래스 적용됨

## HtmlHelper

> 원문: https://book.cakephp.org/2/en/core-libraries/helpers/html.html

### 개요

- `HtmlHelper(View $view, array $settings = array())`
- HTML 관련 작업을 쉽고 빠르게 처리하는 헬퍼. 도메인 루트 기준으로 애플리케이션 위치가 바뀌어도 유연하게 대응함
- 많은 메서드가 `$options` 파라미터로 추가 속성을 받음

- 참고: 모든 뷰에서 기본으로 사용 가능함. 없다는 에러가 나면 보통 컨트롤러에서 수동 설정한 `$helpers`에 이름이 빠진 것임

### Inserting Well-Formatted elements

#### `charset($charset=null)`

- 문서 문자셋 meta 태그 생성. 기본 UTF-8, null이면 `App.encoding` 값 사용

```php
echo $this->Html->charset();
// <meta http-equiv="Content-Type" content="text/html; charset=utf-8" />

echo $this->Html->charset('ISO-8859-1');
```

#### `css(mixed $path, array $options = array())`

- CSS 스타일시트 링크 생성. `$path`는 파일 문자열 또는 여러 파일 배열
- `'inline' => false`면 `css` 블록에 추가됨. `block` 옵션으로 대상 블록 지정
- `'rel' => 'import'`면 import 방식
- 경로가 '/'로 시작하지 않으면 `/app/webroot/css` 기준

```php
echo $this->Html->css('forms');
// <link rel="stylesheet" type="text/css" href="/css/forms.css" />

echo $this->Html->css(array('forms', 'tables', 'menu'));
```

- 플러그인 CSS는 `plugin syntax` 사용 (`app/Plugin/DebugKit/webroot/css/toolbar.css`)

- 로드된 플러그인과 이름이 같은 파일(`app/webroot/css/Blog.common.css`)은 `'plugin' => false`

```php
echo $this->Html->css('Blog.common.css', array('plugin' => false));
```

- 2.1에서 `block` 옵션과 plugin syntax 지원 추가

#### `meta(string $type, string $url = null, array $options = array())`

- RSS/Atom 피드, favicon 같은 외부 리소스 링크에 유용함. `'inline' => false`면 `meta` 블록에 추가
- `type` 단축값: `html` → text/html, `rss` → application/rss+xml, `atom` → application/atom+xml, `icon` → image/x-icon

- meta keywords, description 추가

- 커스텀 meta 태그는 첫 인자를 배열로 지정

```php
echo $this->Html->meta(array('name' => 'robots', 'content' => 'noindex'));
```

#### `docType(string $type = 'xhtml-strict')`

- (X)HTML doctype 태그 반환
- type 값: `html4-strict`, `html4-trans`, `html4-frame`, `html5`, `xhtml-strict`, `xhtml-trans`, `xhtml-frame`, `xhtml11`
- 2.1부터 기본 doctype은 html5

```php
echo $this->Html->docType('html5');
// Outputs: <!DOCTYPE html>
```

#### `style(array $data, boolean $oneline = true)`

- 배열 키/값으로 CSS 스타일 정의 생성. 동적 CSS에 유용함

```php
echo $this->Html->style(array(
    'background' => '#633',
    'border-bottom' => '1px solid #000',
    'padding' => '10px'
));
// background:#633; border-bottom:1px solid #000; padding:10px;
```

#### `image(string $path, array $options = array())`

- img 태그 생성. 경로는 `/app/webroot/img/` 기준

```php
echo $this->Html->image('cake_logo.png', array('alt' => 'CakePHP'));
// <img src="/img/cake_logo.png" alt="CakePHP" />
```

- `url` 옵션으로 이미지 링크 생성

- `fullBase` 옵션: 이메일 등에서 절대 경로 필요 시 (2.1에서 추가)

- 플러그인 이미지는 `'DebugKit.icon.png'`, 플러그인 이름과 겹치는 파일은 `array('plugin' => false)`

#### `link(string $title, mixed $url = null, array $options = array())`

- 범용 HTML 링크 생성. `$options`로 속성과 `$title` 이스케이프 여부 지정

```php
echo $this->Html->link(
    'Enter',
    '/pages/home',
    array('class' => 'button', 'target' => '_blank')
);
// <a href="/pages/home" class="button" target="_blank">Enter</a>
```

- 절대 URL은 `'full_base' => true`

- `confirm` 키: JavaScript `confirm()` 대화상자 표시

```php
echo $this->Html->link(
    'Delete',
    array('controller' => 'recipes', 'action' => 'delete', 6),
    array('confirm' => 'Are you sure you wish to delete this recipe?')
);
```

- 쿼리스트링 생성

```php
echo $this->Html->link('View image', array(
    'controller' => 'images',
    'action' => 'view',
    1,
    '?' => array('height' => 400, 'width' => 500))
);
// <a href="/images/view/1?height=400&width=500">View image</a>
```

- named 파라미터는 배열 문법으로 모든 파라미터 이름을 지정해야 함. 문자열 문법(`"recipes/view/6/comments:false"`)은 콜론이 HTML 이스케이프되어 링크가 동작하지 않음

```php
<?php
echo $this->Html->link(
    $this->Html->image("recipes/6.jpg", array("alt" => "Brownies")),
    array(
        'controller' => 'recipes',
        'action' => 'view',
        'id' => 6,
        'comments' => false
    )
);
```

- `$title`의 HTML 특수문자는 엔티티로 변환됨. `'escape' => false`로 비활성화

```php
<?php
echo $this->Html->link(
    $this->Html->image("recipes/6.jpg", array("alt" => "Brownies")),
    "recipes/view/6",
    array('escape' => false)
);
```

- `escape => false`는 속성 이스케이프도 끔. 2.4부터 `escapeTitle` 옵션으로 title만 이스케이프 해제 가능

```php
<?php
echo $this->Html->link(
    $this->Html->image('recipes/6.jpg', array('alt' => 'Brownies')),
    'recipes/view/6',
    array('escapeTitle' => false, 'title' => 'hi "howdy"')
);
```

- 2.6에서 `$confirmMessage` 인자 deprecated, `$options`의 `confirm` 키 사용 (2.5.2에서는 네 번째 인자 `$confirmMessage`로 지정)

#### `media(string|array $path, array $options)` (2.1+에서 추가)

- audio/video 태그 생성. 경로는 `webroot/{$options['pathPrefix']}` 기준
- 옵션
  - `type`: "audio" 또는 "video". 없으면 mime 타입으로 추측
  - `text`: 태그 안에 넣을 텍스트
  - `pathPrefix`: 상대 URL 접두사. 기본 'files/'
  - `fullBase`: true면 도메인 포함 전체 주소

```php
<?php echo $this->Html->media('audio.mp3'); ?>

// Output
<audio src="/files/audio.mp3"></audio>

<?php echo $this->Html->media('video.mp4', array(
    'fullBase' => true,
    'text' => 'Fallback text'
)); ?>

// Output
<video src="http://www.somehost.com/files/video.mp4">Fallback text</video>
```

#### `tag()`, `div()`, `para()`

- `tag(string $tag, string $text, array $options)`: 지정 태그로 텍스트를 감쌈. 텍스트가 없으면 여는 태그만 반환
  - 텍스트는 기본 이스케이프되지 않음. `$options['escape'] = true`로 이스케이프 (이전 버전의 네 번째 인자 `$escape` 대체)

```php
<?php
echo $this->Html->tag('span', 'Hello World.', array('class' => 'welcome'));
?>

// Output
<span class="welcome">Hello World</span>
```

- `div(string $class, string $text, array $options)`: div로 감싼 마크업. 마지막 인자의 `escape`가 true면 이스케이프

```php
<?php
echo $this->Html->div('error', 'Please enter your credit card number.');
?>
```

- `para(string $class, string $text, array $options)`: CSS 클래스가 붙은 `<p>` 태그

#### `script(mixed $url, mixed $options)`

- 로컬 또는 원격 스크립트 파일 포함
- 기본은 inline 출력. `$options['inline'] = false`면 `script` 블록에 추가. `$options['block']`으로 블록 이름 변경
- `$options['once']`: 요청당 한 번만 포함할지 여부. 기본 true
- 경로는 `/app/webroot/js` 기준

```php
echo $this->Html->script('scripts');
echo $this->Html->script('/otherdir/script_file');
echo $this->Html->script('https://code.jquery.com/jquery.min.js');
echo $this->Html->script(array('jquery', 'wysiwyg', 'scripts'));
```

- 특정 블록에 추가하고 레이아웃에서 출력

```php
echo $this->Html->script('wysiwyg', array('block' => 'scriptBottom'));

echo $this->fetch('scriptBottom');
```

- 플러그인 스크립트 `'DebugKit.toolbar.js'`, 이름이 겹치면 `array('plugin' => false)`

#### `scriptBlock()`, `scriptStart()`, `scriptEnd()`

- `scriptBlock($code, $options = array())`: `$code`를 담은 script 블록 생성. `inline => false`면 `script` 뷰 블록으로. 나머지 옵션은 속성으로 추가
  - `$this->Html->scriptBlock('stuff', array('defer' => true));` → `defer="defer"` 속성
- `scriptStart($options = array())`: 버퍼링 코드 블록 시작. `scriptEnd()`까지의 출력을 캡처해 script 태그 생성
- `scriptEnd()`: 버퍼링 종료. 생성된 script 요소 반환, `inline = false`로 열었으면 null

```php
$this->Html->scriptStart(array('inline' => false));

echo $this->Js->alert('I am in the javascript');

$this->Html->scriptEnd();
```

#### `nestedList(array $list, array $options = array(), array $itemOptions = array(), string $tag = 'ul')`

- 연관 배열로 중첩 목록(UL/OL) 생성

```php
$list = array(
    'Languages' => array(
        'English' => array(
            'American',
            'Canadian',
            'British',
        ),
        'Spanish',
        'German',
    )
);
echo $this->Html->nestedList($list);
```

#### `tableHeaders()`, `tableCells()`

- `tableHeaders(array $names, array $trOptions = null, array $thOptions = null)`: table 헤더 행 생성

```php
echo $this->Html->tableHeaders(
    array('Date','Title','Active'),
    array('class' => 'status'),
    array('class' => 'product_table')
);
```

- 2.2부터 컬럼별 속성 지정 가능. `$thOptions` 기본값 대신 사용됨

```php
echo $this->Html->tableHeaders(array(
    'id',
    array('Name' => array('class' => 'highlight')),
    array('Date' => array('class' => 'sortable'))
));
```

- `tableCells(array $data, array $oddTrOptions = null, array $evenTrOptions = null, $useCount = false, $continueOddEven = true)`
  - 홀수/짝수 행에 다른 `<tr>` 속성을 주며 셀 생성
  - `$useCount`: "column-$i" 클래스 추가
  - `$continueOddEven`: false면 이번 호출에서 홀짝 카운트를 0부터 다시 시작
  - 특정 `<td>` 속성이 필요하면 셀을 `array(값, array(속성))`으로 감쌈

```php
echo $this->Html->tableCells(array(
    array(
        'Jul 7th, 2007',
        array(
            'Best Brownies',
            array('class' => 'highlight')
        ),
        'Yes'),
    array('Jun 21st, 2007', 'Smart Cookies', 'Yes'),
    array(
        'Aug 1st, 2006',
        'Anti-Java Cake',
        array('No', array('id' => 'special'))
    ),
));

echo $this->Html->tableCells(
    array(
        array('Red', 'Apple'),
        array('Orange', 'Orange'),
        array('Yellow', 'Banana'),
    ),
    array('class' => 'darker')
);
```

#### `url(mixed $url = NULL, boolean $full = false)`

- 컨트롤러/액션 조합의 URL 반환. `$url`이 비면 REQUEST_URI 반환. `$full`이 true면 전체 base URL 붙임
  - `$full`은 boolean 또는 `Router::url()` 옵션 배열

```php
echo $this->Html->url(array(
    "controller" => "posts",
    "action" => "view",
    "bar"
));
// /posts/view/bar
```

- named 파라미터

```php
echo $this->Html->url(array(
    "controller" => "posts",
    "action" => "view",
    "foo" => "bar"
));
// /posts/view/foo:bar
```

- 확장자

```php
echo $this->Html->url(array(
    "controller" => "posts",
    "action" => "list",
    "ext" => "rss"
));
// /posts/list.rss

echo $this->Html->url('/posts', true);
// http://somedomain.com/posts
```

- GET 파라미터와 앵커

```php
echo $this->Html->url(array(
    "controller" => "posts",
    "action" => "search",
    "?" => array("foo" => "bar"),
    "#" => "first"
));
// /posts/search?foo=bar#first
```

#### `useTag(string $tag)`

- 정의된 `$tag` 템플릿 블록을 포맷해 반환

```php
$this->Html->useTag(
    'form',
    'http://example.com',
    array('method' => 'post', 'class' => 'myform')
);
// <form action="http://example.com" method="post" class="myform">
```

### Changing the tags output by HtmlHelper

- `loadConfig(mixed $configFile, string $path = null)`
- 내장 태그 세트는 XHTML 호환임. HTML5용 태그가 필요하면 태그 설정 파일을 만들어 로드함
- `app/Config/html5_tags.php` 작성

```php
$config = array('tags' => array(
    'css' => '<link rel="%s" href="%s" %s>',
    'style' => '<style%s>%s</style>',
    'charset' => '<meta charset="%s">',
    'javascriptblock' => '<script%s>%s</script>',
    'javascriptstart' => '<script>',
    'javascriptlink' => '<script src="%s"%s></script>',
    // ...
));
```

- `$this->Html->loadConfig('html5_tags');`로 로드

### Creating breadcrumb trails with HtmlHelper

- `getCrumbs(string $separator = '&raquo;', string|array|bool $startText = false)`: 레이아웃에서 브레드크럼 출력

```php
echo $this->Html->getCrumbs(' > ', 'Home');
```

- `$startText`에 배열 지정 가능(2.1에서 변경). `text`, `url` 외 키는 `link()`의 `$options`로 전달됨

```php
echo $this->Html->getCrumbs(' > ', array(
    'text' => $this->Html->image('home.png'),
    'url' => array('controller' => 'pages', 'action' => 'display', 'home'),
    'escape' => false
));
```

- `addCrumb(string $name, string $link = null, mixed $options = null)`: 각 뷰에서 크럼 추가

```php
$this->Html->addCrumb('Users', '/users');
$this->Html->addCrumb('Add User', array('controller' => 'users', 'action' => 'add'));
```

  - 레이아웃의 getCrumbs 위치에 "Users > Add User" 출력됨
  - `prepend` 옵션으로 앞에 추가 (2.10+에서 추가, 2.5.2에서는 사용 불가)

```php
$this->Html->addCrumb('Add User', array('controller' => 'users', 'action' => 'add'));
$this->Html->addCrumb('Users', '/users', array('prepend' => true));
```

- `getCrumbList(array $options = array(), mixed $startText)`: 브레드크럼을 (x)html 목록으로 반환
  - `$options`: 감싸는 `<ul>`의 HTML 속성. `separator`, `firstClass`, `lastClass`, `escape` 옵션 포함 가능
  - `$startText`: ul 앞의 첫 크럼 텍스트/요소. `getCrumbs()`의 `$startText`와 동일하게 동작
  - 버전: 2.1 `$startText` 추가, 2.3 `separator`/`firstClass`/`lastClass` 추가, 2.5 `escape` 추가

## PaginatorHelper

> 원문: https://book.cakephp.org/2/en/core-libraries/helpers/paginator.html

### 개요

- `PaginatorHelper(View $view, array $settings = array())`
- 페이지 번호, 이전/다음 링크 등 페이지네이션 컨트롤 출력용 헬퍼. `PaginatorComponent`와 함께 동작함
- 페이지네이션된 데이터셋 생성과 쿼리는 Pagination 컴포넌트 문서 참고

### Creating sort links

#### `sort($key, $title = null, $options = array())`

- 정렬 링크 생성. 정렬과 방향을 named 또는 querystring 파라미터로 설정함
- 기본 asc 정렬. 첫 클릭 이후에는 방향 전환을 자동 처리함 (asc로 정렬된 상태면 desc 링크 생성)
- `$options` 키
  - `escape`: 내용 HTML 엔티티 인코딩 여부. 기본 true
  - `model`: 사용할 모델. 기본 `defaultModel()`
  - `direction`: 링크가 비활성일 때의 기본 방향
  - `lock`: 방향 고정. 기본 false (2.5에서 추가)

- 이미지 등 HTML을 쓰면 이스케이프 해제

```php
echo $this->Paginator->sort(
  'user_id',
  '<em>User account</em>',
  array('escape' => false)
);
```

- 기본 방향 지정, 방향 고정

```php
echo $this->Paginator->sort('user_id', null, array('direction' => 'desc'));
echo $this->Paginator->sort('user_id', null, array('direction' => 'asc', 'lock' => true));
```

- `sortDir(string $model = null, mixed $options = array())`: 현재 정렬 방향 조회
- `sortKey(string $model = null, mixed $options = array())`: 현재 정렬 키 조회

### Creating page number links

#### `numbers($options = array())`

- 페이지 번호 집합 반환. modulus로 현재 페이지 양쪽에 몇 개를 보일지 결정함
  - 기본은 양쪽을 합쳐 8개(한쪽 4개씩). 존재하지 않는 페이지는 링크 생성 안 함. 현재 페이지는 링크가 아님
- 옵션
  - `before`, `after`: 번호 앞/뒤에 넣을 내용
  - `model`: 기본 `defaultModel()`
  - `modulus`: 현재 페이지를 뺀 양쪽 번호의 합계 개수. 기본 8. 첫 페이지나 마지막 페이지에 가까우면 반대쪽에 더 많이 배분함
  - `separator`: 구분자. 기본 `|`
  - `tag`: 링크를 감쌀 태그. 기본 'span'
  - `first`: 첫 페이지 링크 생성 여부. 정수면 생성할 'first' 링크 개수, 문자열이면 그 값을 제목으로 첫 페이지 링크 생성. 기본 false
  - `last`: `first`와 같은 방식. 별도 `last()` 메서드도 있음
  - `ellipsis`: 생략 표시. 기본 '...'
  - `class`: 감싸는 태그 클래스명
  - `currentClass`: 현재 링크 클래스명. 기본 *current* (2.1에서 추가)
  - `currentTag`: 현재 페이지 번호용 태그. 기본 null. Twitter Bootstrap처럼 현재 번호를 'a'나 'span'으로 추가로 감쌀 때 사용 (2.3에서 추가)

```php
echo $this->Paginator->numbers();
echo $this->Paginator->numbers(array('first' => 'First page'));
echo $this->Paginator->numbers(array('first' => 2, 'last' => 2));
```

### Creating jump links

#### `prev($title = '<< Previous', $options = array(), $disabledTitle = null, $disabledOptions = array())`

- 이전 페이지 링크 생성
- `$disabledTitle`: 링크 비활성 시(첫 페이지 등) 제목. `$disabledOptions`: 비활성 링크 옵션
- `$options`, `$disabledOptions` 키
  - `tag`: 감싸는 태그. 기본 'span'. `false`면 비활성화
  - `escape`: 기본 true
  - `model`: 기본 `defaultModel()`
  - `disabledTag`: 이전 페이지가 없을 때 A 태그 대신 쓸 태그

```php
echo $this->Paginator->prev(
  '<< ' . __('previous'),
  array(),
  null,
  array('class' => 'prev disabled')
);
```

- 두 번째 페이지라면

```html
<span class="prev">
  <a rel="prev" href="/posts/index/page:1/sort:title/order:desc">
    &lt;&lt; previous
  </a>
</span>
```

- 이전 페이지가 없으면

```html
<span class="prev disabled">&lt;&lt; previous</span>
```

- 감싸는 태그 변경/제거

- 2.3에서 변경: `prev()`/`next()`에서 `tag => false`로 래퍼 비활성화 가능, `disabledTag` 옵션 추가. `$disabledOptions`를 비우면 `$options`가 사용됨

#### 기타 jump 메서드

- `next($title = 'Next >>', $options = array(), $disabledTitle = null, $disabledOptions = array())`: `prev()`와 같으나 다음 페이지를 가리키고 rel 값이 `next`
- `first($first = '<< first', $options = array())`
  - 문자열이면 해당 텍스트로 첫 페이지 링크 하나 생성. 첫 페이지에 있으면 출력 없음
  - 정수면 처음 N개 페이지 링크 생성. N번째 페이지 이상에 도달해야 출력됨
  - 옵션: `tag`(기본 'span'), `after`, `model`, `separator`(기본 ' | '), `ellipsis`(기본 '...')

```php
echo $this->Paginator->first('< first');
echo $this->Paginator->first(3);
```

- `last($last = 'last >>', $options = array())`: `first()`와 유사. 문자열이면 마지막 페이지에서 링크 미생성, 정수면 마지막 페이지 범위 안에서 미생성
- `current(string $model = null)`: 현재 페이지 번호

```php
// Our URL is: http://example.com/comments/view/page:3
echo $this->Paginator->current('Comment');
// Output is 3
```

- `hasNext(string $model = null)`: 마지막 페이지가 아니면 true
- `hasPrev(string $model = null)`: 첫 페이지가 아니면 true
- `hasPage(string $model = null, integer $page = 1)`: 해당 페이지 번호가 있으면 true

### Creating a page counter

#### `counter($options = array())`

- 현재 위치를 나타내는 카운터 문자열 반환
- `format`: 'range', 'pages', 커스텀. 기본 pages ('1 of 10' 형태). 커스텀 모드에서 쓸 수 있는 토큰
  - `{:page}`: 현재 페이지
  - `{:pages}`: 전체 페이지 수
  - `{:current}`: 현재 표시 중인 레코드 수
  - `{:count}`: 전체 레코드 수
  - `{:start}`: 표시 중인 첫 레코드 번호
  - `{:end}`: 표시 중인 마지막 레코드 번호
  - `{:model}`: 모델 이름의 복수형 사람 친화 형태. 'RecipePage' → 'recipe pages' (2.0에서 추가)

```php
echo $this->Paginator->counter(
    'Page {:page} of {:pages}, showing {:current} records out of
     {:count} total, starting on record {:start}, ending on {:end}'
);

echo $this->Paginator->counter(array(
    'format' => 'range'
));
// '1 - 3 of 13'
```

- `separator`: 현재 페이지와 전체 페이지 수 사이 구분자. 기본 ' of '. 'pages' 포맷과 함께 사용
- `model`: 기본 `defaultModel()`. 커스텀 포맷 문자열과 함께 사용

### Modifying the options PaginatorHelper uses

#### `options($options = array())`

- Paginator 헬퍼의 모든 옵션 설정
- `url`: 페이지네이션 액션 URL. 하위 옵션 `sort`, `direction`(기본 'ASC'), `page`
  - 특정 페이지/방향 강제, 모든 생성 URL에 추가 내용 부착 가능

```php
$this->Paginator->options(array(
    'url' => array(
        'sort' => 'email', 'direction' => 'desc', 'page' => 6,
        'lang' => 'en'
    )
));
```

  - 기본적으로 현재 pass, named 파라미터를 모두 병합하므로 뷰마다 지정할 필요 없음
- `escape`: 링크 title HTML 이스케이프 여부. 기본 true
- `update`: AJAX 페이지네이션 결과로 갱신할 요소의 CSS 선택자. 없으면 일반 링크

```php
$this->Paginator->options(array('update' => '#content'));
```

- `model`: 기본 `defaultModel()`

#### Using GET parameters for pagination

- 기본은 named 파라미터 사용. GET 파라미터로 바꾸는 주 설정은 `PaginatorComponent`에 있음
- 뷰에서 변환할 다른 named 파라미터 지정

```php
$this->Paginator->options(array(
  'convertKeys' => array('your', 'keys', 'here')
));
```

#### Configuring the PaginatorHelper to use a JavaScript helper

- 기본적으로 AJAX 기능에 `JsHelper` 사용. 커스텀 헬퍼를 쓰려면 `paginate()` 후 `$helpers` 변경

```php
// In your controller action.
$this->set('posts', $this->paginate());
$this->helpers['Paginator'] = array('ajax' => 'CustomJs');
```

- 'ajax' 키에는 `HtmlHelper::link()`처럼 동작하는 `link()` 메서드를 구현한 아무 헬퍼나 지정 가능

### Pagination in Views

- 테이블 헤더에 정렬 링크 통합

```php
// app/View/Posts/index.ctp
<table>
    <tr>
        <th><?php echo $this->Paginator->sort('id', 'ID'); ?></th>
        <th><?php echo $this->Paginator->sort('title', 'Title'); ?></th>
    </tr>
       <?php foreach ($data as $recipe): ?>
    <tr>
        <td><?php echo $recipe['Recipe']['id']; ?> </td>
        <td><?php echo h($recipe['Recipe']['title']); ?> </td>
    </tr>
    <?php endforeach; ?>
</table>
```

- 연관 모델 컬럼으로도 정렬 가능: `$this->Paginator->sort('Author.name', 'Author')`
- 페이지 내비게이션

```php
// Shows the page numbers
echo $this->Paginator->numbers();

// Shows the next and previous links
echo $this->Paginator->prev(
  '« Previous',
  null,
  null,
  array('class' => 'disabled')
);
echo $this->Paginator->next(
  'Next »',
  null,
  null,
  array('class' => 'disabled')
);

// prints X of Y, where X is current page and Y is number of pages
echo $this->Paginator->counter();
```

### Other Methods

- `link($title, $url = array(), $options = array())`: 페이지네이션 파라미터가 붙은 일반 또는 AJAX 링크 생성
  - `$options` 키: `update`(AJAX 링크), `escape`, `model`

```php
echo $this->Paginator->link('Sort by title on page 5',
        array('sort' => 'title', 'page' => 5, 'direction' => 'desc'));
```

  - `/posts/index` 뷰에서 '/posts/index/page:5/sort:title/direction:desc' 링크 생성
- `url($options = array(), $asArray = false, $model = null)`: 페이지네이션 URL 문자열 반환(JavaScript 등 비표준 맥락용). `$asArray`가 true면 배열
- `defaultModel()`: 페이지네이션 기본 모델. 초기화되지 않았으면 null
- `params(string $model = null)`: 현재 페이징 파라미터

```php
debug($this->Paginator->params());
/*
Array
(
    [page] => 2
    [current] => 2
    [count] => 43
    [prevPage] => 1
    [nextPage] => 3
    [pageCount] => 3
    [order] =>
    [limit] => 20
    [options] => Array
        (
            [page] => 2
            [conditions] => Array
                (
                )
        )
    [paramType] => named
)
*/
```

- `param(string $key, string $model = null)`: 특정 페이징 파라미터 조회 (2.4에서 추가)

```php
debug($this->Paginator->param('count'));
/*
(int)43
*/
```

- `meta(array $options = array())`: prev/next meta 링크 출력 (2.6+에서 추가, 2.5.2에서는 사용 불가)
  - `array('block' => true)`면 "meta" 블록에 추가

```php
echo $this->Paginator->meta(); // Example output for page 5
/*
<link href="/?page=4" rel="prev" /><link href="/?page=6" rel="next" />
*/
```

## SessionHelper

> 원문: https://book.cakephp.org/2/en/core-libraries/helpers/session.html

- `SessionHelper(View $view, array $settings = array())`
- Session 컴포넌트의 대응물로, 컴포넌트 기능 대부분을 뷰에서 사용할 수 있게 함
- 컴포넌트와의 주요 차이: 헬퍼는 세션에 **쓸 수 없음**
- `dot notation`으로 데이터 읽음. `array('User' => array('username' => 'super@example.com'))`는 `User.username`으로 접근
- 메서드
  - `read(string $key)`: 세션에서 읽음. 내용에 따라 문자열 또는 배열 반환
  - `consume($name)`: 읽고 삭제를 한 번에 수행 (2.6+에서 추가, 2.5.2에서는 사용 불가)
  - `check(string $key)`: 키 존재 여부(boolean)
  - `error()`: 세션에서 마지막으로 발생한 에러 반환
  - `valid()`: 뷰에서 세션이 유효한지 확인

### Displaying notifications or flash messages

- `flash(string $key = 'flash', array $params = array())`
  - 2.7.0부터 deprecated. FlashHelper 사용 (2.5.2에서는 이 메서드를 사용)
- `SessionComponent::setFlash()`로 만든 일회성 알림을 표시함. 한 번 표시되면 삭제됨

```php
echo $this->Session->flash();
```

- 메시지 표시에 쓸 엘리먼트 지정

```php
// in a controller
$this->Session->setFlash('The user could not be deleted.');

// in a layout.
echo $this->Session->flash('flash', array('element' => 'failure'));
```

- `View/Elements/failure.ctp`로 렌더링되며 메시지는 `$message` 변수로 사용 가능

```php
<div class="flash flash-failure">
    <?php echo h($message); ?>
</div>
```

- 추가 파라미터 전달

```php
// In the controller
$this->Session->setFlash('Thanks for your payment.');

// In the layout.
echo $this->Session->flash('flash', array(
    'params' => array('name' => $user['User']['name'])
    'element' => 'payment'
));

// View/Elements/payment.ctp
<div class="flash payment">
    <?php printf($message, h($name)); ?>
</div>
```

- 참고: 기본적으로 flash 메시지의 HTML은 이스케이프되지 않음. 요청/사용자 데이터를 쓴다면 `h()`로 이스케이프할 것

## FlashHelper

> 원문: https://book.cakephp.org/2/en/core-libraries/helpers/flash.html

- `FlashHelper(View $view, array $config = array())`
- 2.7.0에서 `SessionHelper::flash()` 대체로 추가됨 (2.5.2에서는 사용 불가)
- FlashComponent가 `$_SESSION`에 설정한 flash 메시지를 렌더링함
- FlashComponent와 FlashHelper는 주로 엘리먼트로 메시지를 렌더링함. 위치는 `app/View/Elements/Flash`
  - App 템플릿에 `success.ctp`, `error.ctp` 두 엘리먼트가 포함됨

### Rendering Flash Messages

```php
<?php echo $this->Flash->render() ?>
```

- 기본 세션 키는 "flash". FlashComponent에서 다른 키로 설정했다면 키 지정

```php
<?php echo $this->Flash->render('other') ?>
```

- FlashComponent에서 설정한 옵션 오버라이드

```php
// In your Controller
$this->Flash->set('The user has been saved.', array(
    'element' => 'success'
));

// In your View: Will use great_success.ctp instead of success.ctp
<?php echo $this->Flash->render('flash', array(
    'element' => 'great_success'
));
```

- 참고: 기본적으로 flash 메시지 HTML은 이스케이프되지 않으므로 `h()` 사용
- 2.10.0부터 FlashComponent가 메시지를 스택으로 쌓음. 여러 메시지를 설정하면 `render()` 시 설정 순서대로 각각의 엘리먼트로 렌더링됨

## NumberHelper

> 원문: https://book.cakephp.org/2/en/core-libraries/helpers/number.html

- `NumberHelper(View $view, array $settings = array())`
- 통화, 백분율, 데이터 크기, 정밀도 지정 등 숫자를 일반적인 형식으로 표시하는 메서드 제공
- 2.1에서 변경: 로직이 `CakeNumber` 클래스로 리팩터링되어 View 레이어 밖에서도 사용 가능. 뷰에서는 `$this->Number->method($args);`로 호출
- 메서드 상세는 CakeNumber 유틸리티 문서와 동일함. 주요 메서드
  - `currency(float $number, string $currency = 'USD', array $options = array())`: 통화 형식. EUR → €1.234,56, GBP → £1,234.56, USD → $1,234.56
    - 옵션: `before`, `after`, `zero`, `places`, `thousands`, `decimals`, `negative`, `escape`, `wholeSymbol`, `wholePosition`, `fractionSymbol`, `fractionPosition`, `fractionExponent`
  - `defaultCurrency(string $currency)` (2.3에서 추가)
  - `addFormat(string $formatName, array $options)`
  - `precision(mixed $number, int $precision = 3)`
  - `toPercentage(mixed $number, int $precision = 2, array $options = array())` (`$options`는 2.4에서 추가)
  - `fromReadableSize(string $size, $default)` (2.3에서 추가)
  - `toReadableSize(string $dataSize)`: 바이트를 KB, MB, GB, TB로
  - `format(mixed $number, mixed $options=false)`: 세밀한 숫자 포맷. 옵션 `places`, `before`, `escape`, `decimals`, `thousands`
  - `formatDelta(mixed $number, mixed $options=array())` (2.3에서 추가)

```php
echo $this->Number->currency($number, $currency);

echo $this->Number->toReadableSize(1024); // 1 KB
echo $this->Number->toReadableSize(1321205.76); // 1.26 MB

echo $this->Number->format('123456.7890', array(
    'places' => 2,
    'before' => '¥ ',
    'escape' => false,
    'decimals' => '.',
    'thousands' => ','
));
// output '¥ 123,456.79'
```

- 경고: 2.4부터 통화 기호가 UTF-8임. UTF-8이 아닌 앱은 마이그레이션 가이드 참고

## TextHelper

> 원문: https://book.cakephp.org/2/en/core-libraries/helpers/text.html

- `TextHelper(View $view, array $settings = array())`
- 링크 자동 생성, URL 포맷, 특정 단어 주변 발췌, 키워드 하이라이트, 긴 텍스트 자르기 등 뷰에서 텍스트를 다루는 메서드 제공
- 2.1에서 변경: 여러 메서드가 `String` 클래스(2.7+에서 `CakeText`로 이름 변경)로 이동. 뷰에서는 `$this->Text->method($args);`로 호출

### 헬퍼 고유 메서드

- `autoLinkEmails(string $text, array $options=array())`: 올바른 이메일 주소에 링크 추가. `$options`는 `HtmlHelper::link()` 속성

```php
$myText = 'For more information regarding our world-famous ' .
    'pastries and desserts, contact info@example.com';
$linkedText = $this->Text->autoLinkEmails($myText);
```

- `autoLinkUrls(string $text, array $options=array())`: https, http, ftp, nntp로 시작하는 문자열에 링크 추가
- `autoLink(string $text, array $options=array())`: 위 두 기능을 모두 수행
  - 위 세 메서드는 2.1부터 입력을 자동 이스케이프함. 필요 시 `escape` 옵션으로 비활성화
- `autoParagraph(string $text)`: 빈 줄(두 번 줄바꿈)은 `<p>`, 한 번 줄바꿈은 `<br>`로 변환 (2.4에서 추가)

```php
$myText = 'For more information
regarding our world-famous pastries and desserts.

contact info@example.com';
$formattedText = $this->Text->autoParagraph($myText);
```

### String/CakeText 공유 메서드

- `highlight(string $haystack, string $needle, array $options = array())`
- `stripLinks($text)`
- `truncate(string $text, int $length=100, array $options)`: `$length` 초과 시 자르고 `ellipsis` 접미사 추가
  - `exact`가 false면 잘릴 지점 앞의 마지막 공백에서 자름. `html`이 true면 HTML 태그를 자르지 않음
  - 2.3에서 `ending` 옵션이 `ellipsis`로 대체됨

```php
echo $this->Text->truncate(
    'The killer crept forward and tripped on the rug.',
    22,
    array(
        'ellipsis' => '...',
        'exact' => false
    )
);
// The killer crept...
```

- `tail(string $text, int $length=100, array $options)` (2.3에서 추가)
- `excerpt(string $haystack, string $needle, integer $radius=100, string $ellipsis="...")`
- `toList(array $list, $and='and')`

## TimeHelper

> 원문: https://book.cakephp.org/2/en/core-libraries/helpers/time.html

- `TimeHelper(View $view, array $settings = array())`
- 두 가지 주요 작업: 시간 문자열 포맷, 시간 검사
- 2.1에서 변경: `CakeTime` 클래스로 리팩터링되어 View 밖에서도 사용 가능. 뷰에서는 `$this->Time->method($args);`

### Using the Helper

- 사용자 시간대에 맞게 일시를 보정하는 것이 흔한 용도임
- 포럼 예: 모든 일시를 GMT+0(UTC)으로 저장. `app/Config/core.php`의 `date_default_timezone_set('UTC');` 주석 해제
- users 테이블에 time zone 필드를 추가하고, 로그인 사용자의 시간대로 표시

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

- 대부분 메서드가 `$timezone` 파라미터를 받음. 유효한 시간대 식별자 문자열 또는 `DateTimeZone` 인스턴스
- 주요 메서드 (상세는 CakeTime 유틸리티 문서)
  - 포맷: `format()`, `i18nFormat()`, `nice()`, `niceShort()`, `timeAgoInWords()`, `toAtom()`, `toRSS()`, `toUnix()`, `toServer()`, `toQuarter()`, `gmt()`, `convert()`, `convertSpecifiers()`, `dayAsSql()`, `daysAsSql()`, `fromString()`, `serverOffset()`, `timezone()`, `listTimezones()`
  - 검사: `isToday()`, `isThisWeek()`, `isThisMonth()`, `isThisYear()`, `wasYesterday()`, `isTomorrow()`, `isFuture()`(2.4), `isPast()`(2.4), `wasWithinLast()`

```php
echo $this->Time->nice('2011-08-22 11:53:00');
// Mon, Aug 22nd 2011, 11:53

echo $this->Time->timeAgoInWords(
    'Aug 22, 2011',
    array('format' => 'F jS, Y', 'end' => '+1 year')
);
// On Nov 10th, 2011 it would display: 2 months, 2 weeks, 6 days ago
```

- `timeAgoInWords()`의 `end` 옵션: 단어 표기를 그만두는 기준. 기본 '+1 month'. `accuracy` 옵션은 2.2에서 추가

## CacheHelper

> 원문: https://book.cakephp.org/2/en/core-libraries/helpers/cache.html

- 레이아웃과 뷰 전체를 캐시함. 파싱된 레이아웃/뷰를 단순 PHP + HTML 파일로 임시 저장함
- 다른 헬퍼와 달리 직접 호출하는 메서드가 없음. 뷰에 캐시 제외 블록을 태그로 표시하고, 헬퍼 콜백으로 캐시 파일을 생성함
- URL 요청 시 캐시가 있으면 나머지 디스패치 과정을 건너뛰고 nocache 블록만 처리해 제공함. 캐시가 없거나 만료되면 정상 처리

### Using the Helper

- 1\. `APP/Config/core.php`에서 `Cache.check`의 Configure write 주석 해제
- 2\. 컨트롤러 `$helpers`에 추가

```php
class PostsController extends AppController {
    public $helpers = array('Cache');
}
```

- 3\. bootstrap의 dispatcher filter에 CacheDispatcher 추가

```php
Configure::write('Dispatcher.filters', array(
    'CacheDispatcher'
));
```

- 2.3+: 다중 도메인/언어 환경에서는 `Configure::write('Cache.viewPrefix', 'YOURPREFIX');`로 접두사 지정

### Additional configuration options

- 컨트롤러의 `$cacheAction`으로 캐시할 액션과 기간(초 또는 `strtotime()` 형식) 지정

```php
public $cacheAction = array(
    'view' => 36000,
    'index' => 48000
);

public $cacheAction = "1 hour";
```

- 배열 형식으로 `callbacks => true`를 주면 캐시된 뷰에서도 컨트롤러의 컴포넌트/모델을 생성하고 component initialize, controller beforeFilter, component startup 콜백을 실행함
  - 캐싱의 목적을 일부 훼손하므로 기본 비활성화임

```php
public $cacheAction = array(
    'view' => array('callbacks' => true, 'duration' => 21600),
    'add' => array('callbacks' => true, 'duration' => 36000),
    'index' => array('callbacks' => true, 'duration' => 48000)
);
```

### Marking Non-Cached Content in Views

- 캐시하지 않을 블록은 `<!--nocache--> <!--/nocache-->`로 감쌈

```php
<!--nocache-->
<?php if ($this->Session->check('User.name')): ?>
    Welcome, <?php echo h($this->Session->read('User.name')); ?>.
<?php else: ?>
    <?php echo $this->Html->link('Login', 'users/login'); ?>
<?php endif; ?>
<!--/nocache-->
```

- 엘리먼트 안에서는 `nocache` 태그 사용 불가 (엘리먼트 주변에는 콜백이 없음)
- 액션이 캐시되면 컨트롤러 메서드는 호출되지 않음. 캐시 파일 생성 시 request 객체와 뷰 변수는 `serialize()`로 직렬화됨
  - SimpleXML 객체, 리소스 핸들, 클로저 등 직렬화 불가능한 뷰 변수가 있으면 뷰 캐싱을 쓸 수 없음

### Clearing the Cache

- 캐시된 뷰에서 사용한 모델이 수정되면(INSERT, UPDATE, DELETE) 해당 뷰 캐시가 지워지고 다음 요청에서 재생성됨
  - URL에 컨트롤러/모델 이름이 포함되어야 동작함. 라우팅으로 URL을 바꿨다면 동작하지 않음
- `Cache::clear()`는 뷰 캐시 파일을 제외한 **모든** 캐시 데이터를 지움. 뷰 캐시 파일은 `clearCache()`로 지움

## JsHelper

> 원문: https://book.cakephp.org/2/en/core-libraries/helpers/js.html

- deprecated이며 3.x에서 완전히 제거됨. 가능하면 일반 JavaScript로 라이브러리를 직접 다루는 것을 권장함
- 어댑터 기반 헬퍼. 코어에 Prototype/Scriptaculous, Mootools/Mootools-more, jQuery/jQuery UI 엔진 포함. 엔진을 지정하지 않으면 jQuery가 기본
- 라이브러리는 `app/webroot/js`에 두고 레이아웃에서 `$this->Html->script('jquery')`로 포함
- 생성된 스크립트는 기본 버퍼링되므로 `</body>` 직전에 `echo $this->Js->writeBuffer();`로 출력해야 동작함
- 엔진 지정: `public $helpers = array('Js' => array('Jquery'));`. 컨트롤러 `$helpers` 배열 맨 앞에 선언해야 함. 커스텀 헬퍼 안에서의 엔진 선언은 효과 없음
- 커스텀 엔진: 클래스명에 `Engine` 접미사(`DojoEngineHelper`), `JsBaseEngineHelper` 상속
- `$this->Js->get('#foo')->event('click', $eventCode);`처럼 메서드 체이닝 지원
- `writeBuffer($options)` 옵션: `inline`(기본 true), `cache`(파일로 캐시, 기본 false, `webroot/js` 쓰기 권한 필요), `clear`(기본 true), `onDomReady`(기본 true), `safe`(CDATA 감싸기, 기본 true)
- 기본 버퍼링되는 메서드: `event`, `sortable`, `drag`, `drop`, `slider`. 마지막 인자에 `true`/`false`로 버퍼링 강제/해제
- 주요 메서드: `request()`, `get()`, `event()`, `effect()`, `domReady()`, `each()`, `submit()`, `link()`, `serializeForm()`, `redirect()`, `alert()`, `confirm()`, `prompt()`, `object()`, `sortable()`, `drag()`, `drop()`, `slider()`
- `request($url, $options)`: AJAX 요청 스니펫 생성. 이벤트 옵션 `complete`, `success`, `before`, `error` / 옵션 `method`, `async`, `data`, `update`, `type`, `evalScripts`, `dataExpression`

```php
$this->Js->event(
    'click',
    $this->Js->request(
        array('action' => 'foo', 'param1'),
        array('async' => true, 'update' => '#element')
    )
);
```

<a id="ajax-pagination"></a>

### AJAX Pagination

- 컨트롤러에 `RequestHandler` 컴포넌트, `Js` 헬퍼 추가. 레이아웃에 jQuery 포함
- 뷰 상단에서 PaginatorHelper에 AJAX 링크 사용 지시. `update` 대상 요소가 존재해야 함
- Mootools, Prototype 어댑터는 `evalScripts` true 필요. `indicator` 옵션은 지원되지 않으므로 `before`/`complete`로 직접 구현
- 뷰 맨 아래에 `echo $this->Js->writeBuffer();`를 출력해야 AJAX 페이지네이션 링크가 이어서 동작함

```php
$this->Paginator->options(array(
    'update' => '#content',
    'evalScripts' => true,
    'before' => $this->Js->get('#busy-indicator')->effect(
        'fadeIn',
        array('buffer' => false)
    ),
    'complete' => $this->Js->get('#busy-indicator')->effect(
        'fadeOut',
        array('buffer' => false)
    ),
));
```
