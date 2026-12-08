# CakePHP 2.x 콘솔, 테스트, 배포

## 셸, 태스크, 콘솔 도구

> 원문: https://book.cakephp.org/2/en/console-and-shells.html

### 개요

- CakePHP는 웹 프레임워크뿐 아니라 콘솔 애플리케이션을 만드는 콘솔 프레임워크도 제공함
- 콘솔 애플리케이션 용도
  - 유지보수 같은 백그라운드 작업
  - 요청-응답 사이클 밖에서 처리해야 하는 작업
- 애플리케이션 클래스(모델 등)를 커맨드 라인에서 재사용할 수 있음
- 기본 내장 콘솔 애플리케이션이 여럿 있음
  - ACL, i18n 같은 다른 기능과 함께 쓰는 것
  - 개발 속도를 높이는 범용 도구

### CakePHP 콘솔

- cron job이나 커맨드 라인 스크립트에서 CakePHP MVC 클래스에 접근할 때 사용함
- 콘솔은 dispatcher 방식으로 셸 또는 태스크를 로드하고 파라미터를 전달함
- 참고: 콘솔을 쓰려면 시스템에 PHP CLI 빌드가 있어야 함
- Windows에서도 동작함 (예제는 bash 기준)
- 애플리케이션의 `Console` 디렉터리에 셸과 태스크, 실행 파일이 들어 있음

```bash
$ cd /path/to/cakephp/app
$ Console/cake
```

- core의 cake 실행 파일을 시스템 PATH에 추가해 두면 어디서나 `cake` 명령 사용 가능 → 새 프로젝트 생성 시 편리함
- 인자 없이 실행하면 다음 도움말 출력 (일부)

```
Welcome to CakePHP v2.0.0 Console
---------------------------------------------------------------
App : app
Path: /path/to/cakephp/app/
---------------------------------------------------------------
Current Paths:

 -app: app
 -working: /path/to/cakephp/app
 -root: /path/to/cakephp/
 -core: /path/to/cakephp/core
...
Available Shells:

 acl [CORE]                              i18n [CORE]
 api [CORE]                              import [app]
 bake [CORE]                             schema [CORE]
 command_list [CORE]                     testsuite [CORE]
 console [CORE]                          upgrade [CORE]

To run a command, type 'cake shell_name [args]'
To get help on a specific command, type 'cake shell_name help'
```

- 첫 부분은 경로 정보임
  - 파일 시스템의 여러 위치에서 콘솔을 실행할 때 유용함
  - working, root, app, core 경로를 출력해 콘솔이 어디를 변경할지 확인할 수 있음
- 작업할 app 폴더를 바꾸려면 `-app`으로 경로 지정 (상대 경로, 절대 경로 모두 가능)

```bash
$ cake -app /path/to/cakephp/app
```

#### cake를 시스템 PATH에 추가하기

- \*nix 계열(Linux, MacOSX)
  - 1\. CakePHP 설치 위치와 cake 실행 파일 위치 확인 (예: `/Users/mark/cakephp/lib/Cake/Console/cake`)
  - 2\. 홈 디렉터리의 `.bashrc` 또는 `.bash_profile`에 다음 추가

    ```
    export PATH="$PATH:/Users/mark/cakephp/lib/Cake/Console"
    ```
  - 3\. bash 설정을 다시 읽거나 새 터미널을 열면 어디서나 `cake` 사용 가능

- Windows Vista / 7
  - 시스템 속성 → 고급 시스템 설정 → 환경 변수 → 시스템 변수의 Path 편집
  - cake 설치 경로를 세미콜론과 함께 추가

    ```php
    %SystemRoot%\system32;%SystemRoot%;C:\xampp\htdocs\cakephp\lib\Cake\Console;
    ```

### 셸 만들기

- 애플리케이션의 `Console/Command` 디렉터리에 `HelloShell.php` 생성

```php
class HelloShell extends AppShell {
    public function main() {
        $this->out('Hello world.');
    }
}
```

- 셸 클래스 컨벤션
  - 클래스명은 파일명과 일치해야 하고 `Shell` 접미사를 붙임
- `main()` 메서드
  - 추가 커맨드 없이 셸을 호출하면 실행되는 특수 메서드
- 애플리케이션 디렉터리에서 실행

```
Console/cake hello
```

- 출력 결과

```
Welcome to CakePHP v2.0.0 Console
---------------------------------------------------------------
App : app
Path: /Users/markstory/Sites/cake_dev/app/
---------------------------------------------------------------
Hello world.
```

- `AppShell`
  - App Controller처럼 공통 함수, 로직을 두는 기반 클래스
  - `app/Console/Command/AppShell.php`에 정의함
  - 정의하지 않으면 CakePHP 내장 AppShell을 사용함
- 커맨드 추가 예

```php
class HelloShell extends AppShell {
    public function main() {
        $this->out('Hello world.');
    }

    public function hey_there() {
        $this->out('Hey there ' . $this->args[0]);
    }
}
```

- `Console/cake hello hey_there your-name` 실행 시 이름이 출력됨
- `_`로 시작하지 않는 모든 public 메서드는 커맨드 라인에서 호출 가능함
- `$this->args`: 커맨드에 전달된 위치 인자(positional argument) 배열
- 스위치/옵션은 `$this->params`와 `param()` 메서드로 접근함
- 주의: `main()` 메서드에서는 위치 인자나 파라미터를 쓸 수 없음
  - 첫 번째 위치 인자 또는 옵션이 커맨드 이름으로 해석되기 때문임
  - 인자와 옵션을 쓰려면 `main` 이외의 메서드명을 사용해야 함

#### 셸에서 모델 사용

- `$uses` 프로퍼티로 접근할 모델 배열 정의
- 컨트롤러와 마찬가지로 정의한 모델이 셸의 프로퍼티로 로드됨

```php
class UserShell extends AppShell {
    public $uses = array('User');

    public function show() {
        $user = $this->User->findByUsername($this->args[0]);
        $this->out(print_r($user, true));
    }
}
```

- username으로 사용자를 조회해 DB에 저장된 정보를 출력함

### 셸 태스크

- 여러 셸에서 공유할 재사용 가능한 기능을 클래스로 분리한 것
- `bake`는 거의 전부 태스크로 구성됨
- `$tasks` 프로퍼티로 셸이 사용할 태스크 정의

```php
class UserShell extends AppShell {
    public $tasks = array('Template');
}
```

- 플러그인 태스크는 표준 plugin syntax로 사용 가능
- 태스크 저장 위치: `Console/Command/Task/`, 파일명은 클래스명
  - 예: 'FileGenerator' 태스크 → `Console/Command/Task/FileGeneratorTask.php`
- 각 태스크는 최소한 `execute()` 메서드를 구현해야 함
  - 태스크 호출 시 ShellDispatcher가 이 메서드를 호출함

```php
class FileGeneratorTask extends Shell {
    public $uses = array('User');
    public function execute() {

    }
}
```

- 셸은 태스크를 프로퍼티로 접근 가능함 → Components처럼 재사용 단위로 쓰기 좋음

```php
// found in Console/Command/SeaShell.php
class SeaShell extends AppShell {
    public $tasks = array('Sound'); // found in Console/Command/Task/SoundTask.php
    public function main() {
        $this->Sound->execute();
    }
}
```

- 커맨드 라인에서 태스크 직접 호출 가능

```bash
$ cake sea sound
```

- 참고
  - 커맨드 라인에서 태스크에 직접 접근하려면 해당 태스크가 셸 클래스의 `$tasks`에 **반드시** 포함되어야 함
  - SeaShell에 "sound"라는 메서드가 있으면 `$tasks`의 Sound 태스크 접근을 덮어씀

#### TaskCollection으로 태스크 동적 로드

- `$tasks`에 선언하지 않은 태스크도 Task collection 객체로 로드 가능

```php
$Project = $this->Tasks->load('Project');
```

- ProjectTask 인스턴스를 로드해 반환함
- 플러그인 태스크 로드

```php
$ProgressBar = $this->Tasks->load('ProgressBar.ProgressBar');
```

### 셸에서 다른 셸 호출

- 셸에서 더 이상 `$this->Dispatch`로 ShellDispatcher에 직접 접근할 수 없음
- `Shell::dispatchShell()`로 하위 셸의 `argv`를 넘겨 다른 셸 호출
- 인자와 옵션은 가변 인자 또는 문자열로 전달 가능

```php
// As a string
$this->dispatchShell('schema create Blog --plugin Blog');

// As an array
$this->dispatchShell('schema', 'create', 'Blog', '--plugin', 'Blog');
```

- 위 예는 플러그인 셸 안에서 schema 셸을 호출해 플러그인 스키마를 생성하는 방식임

### 콘솔 출력 레벨

- cron job으로 실행할 때는 대부분의 출력이 불필요함
- 출력 레벨로 메시지를 구분하고, 셸 사용자가 플래그로 출력 상세도를 선택함
- `Shell::out()`은 기본으로 3가지 레벨 지원
  - QUIET: 꼭 필요한 정보만 표시
  - NORMAL: 기본 레벨, 일반 사용
  - VERBOSE: 평소엔 너무 많지만 디버깅에 유용한 메시지

```php
// would appear at all levels.
$this->out('Quiet message', 1, Shell::QUIET);

// would not appear when quiet output is toggled
$this->out('normal message', 1, Shell::NORMAL);
$this->out('loud message', 1, Shell::VERBOSE);

// would only appear when verbose output is enabled.
$this->out('extra message', 1, Shell::VERBOSE);
```

- `--quiet`, `--verbose` 옵션으로 출력 레벨 제어
  - 이 옵션들은 기본으로 추가되어 있음

### 출력 스타일링

- HTML처럼 태그를 출력에 포함해 스타일 적용
- ConsoleOutput이 태그를 ANSI 코드 시퀀스로 치환함
  - ANSI 미지원 콘솔에서는 태그를 제거함
- 내장 스타일
  - `error`: 에러 메시지, 빨간 밑줄 텍스트
  - `warning`: 경고 메시지, 노란 텍스트
  - `info`: 정보 메시지, 청록(cyan) 텍스트
  - `comment`: 부가 텍스트, 파란 텍스트
  - `question`: 질문 텍스트, 셸이 자동으로 추가함
- `$this->stdout->styles()`로 스타일 추가

```php
$this->stdout->styles('flashy', array('text' => 'magenta', 'blink' => true));
```

- 이후 `<flashy>` 태그 사용 가능
  - ANSI 색상이 켜져 있으면 `$this->out('<flashy>Whoooa</flashy> Something went wrong');`가 깜빡이는 자홍색 텍스트로 렌더링됨
- `text`, `background` 색상: black, red, green, yellow, blue, magenta, cyan, white
- boolean 스위치 옵션(truthy면 활성화): bold, underline, blink, reverse
- 스타일을 추가하면 모든 ConsoleOutput 인스턴스에서 사용 가능함 → stdout, stderr에 각각 선언할 필요 없음

#### 색상 끄기

```php
$this->stdout->outputAs(ConsoleOutput::RAW);
```

- 출력 모드 3가지
  - `ConsoleOutput::RAW`: 스타일링, 포맷팅을 전혀 하지 않음. XML 출력 시나 스타일이 왜 안 먹는지 디버깅할 때 적합함
  - `ConsoleOutput::PLAIN`: 일반 텍스트 출력, 알려진 스타일 태그는 제거됨
  - `ConsoleOutput::COLOR`: 색상 이스케이프 코드를 포함해 출력
- 기본값: \*nix는 컬러 출력, Windows는 평문 출력(`ANSICON` 환경 변수가 있으면 컬러)

### 옵션 설정과 도움말 생성

- `class` **ConsoleOptionParser**
- 2.0의 `ConsoleOptionParser`는 일반적인 커맨드 라인 옵션/인자 파서를 제공함
- 목적: 옵션/인자 정의로 기본 입력 검증을 코드와 분리하고, 동시에 도움말 생성용 문서를 제공함
- 콘솔 프레임워크는 `$this->getOptionParser()`를 호출해 셸의 옵션 파서를 가져옴
  - 이 메서드를 오버라이드해 셸의 입력 형식에 맞게 설정함
  - 서브커맨드와 태스크별로 다른 옵션 파서 설정 가능
- fluent interface 구현

```php
public function getOptionParser() {
    $parser = parent::getOptionParser();
    //configure parser
    return $parser;
}
```

#### fluent interface로 옵션 파서 설정

- 설정 메서드는 모두 체이닝 가능

```php
public function getOptionParser() {
    $parser = parent::getOptionParser();
    $parser->addArgument('type', array(
        'help' => 'Either a full path or type of class.'
    ))->addArgument('className', array(
        'help' => 'A CakePHP core class name (e.g: Component, HtmlHelper).'
    ))->addOption('method', array(
        'short' => 'm',
        'help' => __('The specific method you want help on.')
    ))->description(__('Lookup doc block comments for classes in CakePHP.'));
    return $parser;
}
```

- 체이닝 가능한 메서드: description(), epilog(), command(), addArgument(), addArguments(), addOption(), addOptions(), addSubcommand(), addSubcommands()

- `ConsoleOptionParser::description($text = null)`, `ConsoleOptionParser::epilog($text = null)`
  - description: 인자/옵션 정보 위에 표시되는 설명을 가져오거나 설정함
  - epilog: 인자/옵션 정보 뒤에 표시되는 텍스트를 가져오거나 설정함
  - 배열 또는 문자열 전달, 인자 없이 호출하면 현재 값 반환

```php
// Set multiple lines at once
$parser->description(array('line one', 'line two'));

// read the current value
$parser->description();
```

#### 인자 추가

- `ConsoleOptionParser::addArgument($name, $params = array())`
- 위치 인자를 정의하고 필수 여부를 지정할 수 있음
- 하나씩 `addArgument()`, 여러 개는 `addArguments()`

```php
$parser->addArgument('model', array('help' => 'The model to bake'));
```

- 인자 옵션
  - `help`: 이 인자의 도움말 텍스트
  - `required`: 필수 여부
  - `index`: 인자의 인덱스. 미지정 시 인자 목록 끝에 추가됨. 같은 인덱스를 두 번 정의하면 첫 번째가 덮어써짐
  - `choices`: 허용 값 배열. 비우면 모든 값 허용. `parse()`가 잘못된 값을 만나면 예외 발생
- required로 표시된 인자가 빠지면 파싱 시 예외 발생 → 셸에서 따로 처리할 필요 없음

- `ConsoleOptionParser::addArguments(array $args)`

```php
$parser->addArguments(array(
    'node' => array('help' => 'The node to create', 'required' => true),
    'parent' => array('help' => 'The parent node', 'required' => true)
));
```

#### 인자 검증

- `required` 플래그로 필수 인자 지정
- `choices`로 허용 값 목록 강제

```php
$parser->addArgument('type', array(
    'help' => 'The type of node to interact with.',
    'required' => true,
    'choices' => array('aro', 'aco')
));
```

- 인자가 없거나 값이 잘못되면 예외가 발생하고 셸이 중단됨

#### 옵션 추가

- `ConsoleOptionParser::addOption($name, $options = array())`
- 긴 이름과 짧은 별칭, 기본값, boolean 스위치 지원

```php
$parser->addOption('connection', array(
    'short' => 'c',
    'help' => 'connection',
    'default' => 'default',
));
```

- `cake myshell --connection=other`, `cake myshell --connection other`, `cake myshell -c other` 모두 가능
- boolean 스위치: 값을 소비하지 않고 존재 여부로만 활성화됨

```php
$parser->addOption('no-commit', array('boolean' => true));
```

- `cake myshell --no-commit something` 호출 시 no-commit 파라미터는 true, 'something'은 위치 인자로 처리됨
- 내장 `--help`, `--verbose`, `--quiet` 옵션이 이 방식을 사용함
- 옵션 정의에 쓰는 키
  - `short`: 한 글자 별칭. 미지정 시 없음
  - `help`: 도움말 생성 시 쓰는 텍스트
  - `default`: 기본값. 미지정 시 true
  - `boolean`: 값을 받지 않는 boolean 스위치 여부. 기본값 false
  - `choices`: 허용 값 배열. 비우면 모든 값 허용. `parse()`가 잘못된 값을 만나면 예외 발생

- `ConsoleOptionParser::addOptions(array $options)`

```php
$parser->addOptions(array(
    'node' => array('short' => 'n', 'help' => 'The node to create'),
    'parent' => array('short' => 'p', 'help' => 'The parent node')
));
```

#### 옵션 검증

- choices를 정의하면 그 값만 유효함
- 그 외 값은 `InvalidArgumentException` 발생

```php
$parser->addOption('accept', array(
    'help' => 'What version to accept.',
    'choices' => array('working', 'theirs', 'mine')
));
```

#### boolean 옵션 사용

- 플래그 옵션 생성에 유용함
- 기본값이 있는 옵션처럼 boolean 옵션은 항상 파싱 결과 파라미터에 포함됨
  - 플래그가 있으면 true, 없으면 false

```php
$parser->addOption('verbose', array(
    'help' => 'Enable verbose output.',
    'boolean' => true
));
```

- `$this->params['verbose']`가 항상 존재하므로 `empty()`, `isset()` 검사를 생략 가능함

```php
if ($this->params['verbose']) {
    // do something
}

// as of 2.7
if ($this->param('verbose')) {
    // do something
}
```

- `$this->param()` 메서드는 2.7+에서 추가 (2.5.2에서는 `$this->params[...]` 배열 접근 사용)

#### 서브커맨드 추가

- `ConsoleOptionParser::addSubcommand($name, $options = array())`
- 서브커맨드마다 별도 옵션 파싱과 도움말이 필요한 경우 사용함 (대표 예: `bake`)

```php
$parser->addSubcommand('model', array(
    'help' => 'Bake a model',
    'parser' => $this->Model->getOptionParser()
));
```

- 태스크의 `getOptionParser()`를 호출해 옵션 파서 생성 코드 중복을 피함
- 장점
  - 생성된 도움말에 서브커맨드가 문서화됨
  - 서브커맨드 도움말에 쉽게 접근 가능
  - `cake myshell --help`로 서브커맨드 목록, `cake myshell model --help`로 model 태스크 도움말 확인
- 서브커맨드 옵션
  - `help`: 서브커맨드 도움말 텍스트
  - `parser`: 서브커맨드용 ConsoleOptionParser. 메서드별 옵션 파서 생성 가능. `ConsoleOptionParser::buildFromArray()` 호환 배열로도 지정 가능

#### 배열로 ConsoleOptionParser 만들기

- `ConsoleOptionParser::buildFromArray($spec)`

```php
$parser->addSubcommand('check', array(
    'help' => __('Check the permissions between an ACO and ARO.'),
    'parser' => array(
        'description' => array(
            __("Use this command to grant ACL permissions. Once executed, the "),
            __("ARO specified (and its children, if any) will have ALLOW access "),
            __("to the specified ACO action (and the ACO's children, if any).")
        ),
        'arguments' => array(
            'aro' => array('help' => __('ARO to check.'), 'required' => true),
            'aco' => array('help' => __('ACO to check.'), 'required' => true),
            'action' => array('help' => __('Action to check'))
        )
    )
));
```

- parser spec에 정의 가능한 키: `arguments`, `options`, `description`, `epilog`
  - 배열 방식 빌더에서는 `subcommands` 정의 불가
- arguments, options 값은 `addArguments()`, `addOptions()` 형식을 따름
- buildFromArray 단독 사용도 가능

```php
public function getOptionParser() {
    return ConsoleOptionParser::buildFromArray(array(
        'description' => array(/* 위와 동일 */),
        'arguments' => array(
            'aro' => array('help' => __('ARO to check.'), 'required' => true),
            'aco' => array('help' => __('ACO to check.'), 'required' => true),
            'action' => array('help' => __('Action to check'))
        )
    ));
}
```

#### 셸 도움말 보기

- `--help` 또는 `-h`로 core 셸과 ConsoleOptionParser를 구현한 모든 셸의 도움말 확인

```
cake bake --help
cake bake -h
```

- 서브커맨드 도움말

```
cake bake model --help
cake bake model -h
```

#### XML 형식 도움말

- 자동화 도구, 개발 도구에서 기계가 파싱할 수 있는 형식이 필요할 때 사용

```
cake bake --help xml
cake bake -h xml
```

- 선택한 셸의 도움말, 옵션, 인자, 서브커맨드를 담은 XML 문서 반환
- 구조: `<shell>` 아래 `<command>`, `<description>`, `<epilog>`, `<subcommands>`, `<options>`(각 `<option name short boolean>`에 `<default>`, `<choices>`), `<arguments>`(각 `<argument name help required>`)

```xml
<?xml version="1.0"?>
<shell>
    <command>bake fixture</command>
    <description>Generate fixtures for use with the test suite. You can use
        `bake fixture all` to bake all fixtures.</description>
    <subcommands/>
    <options>
        <option name="--count" short="-n" boolean="">
            <default>10</default>
            <choices/>
        </option>
        <!-- --help, --verbose, --quiet, --connection, --plugin, --records 등 (원문 생략) -->
    </options>
    <arguments>
        <argument name="name" help="Name of the fixture to bake.
            Can use Plugin.name to bake plugin fixtures." required="">
            <choices/>
        </argument>
    </arguments>
</shell>
```

### 셸/CLI에서의 라우팅

- CLI(셸, 태스크)에서는 `env('HTTP_HOST')` 등 웹 브라우저 관련 환경 변수가 설정되지 않음
- `Router::url()`을 쓰는 리포트 생성, 메일 발송 시 기본 호스트 `http://localhost/`가 들어가 잘못된 URL이 됨
  - 도메인을 직접 지정해야 함
  - bootstrap이나 config에서 Configure 값 `App.fullBaseUrl` 설정
- 메일 발송 시에는 CakeEmail에 호스트 지정

```php
$Email = new CakeEmail();
$Email->domain('www.example.org');
```

- 생성되는 message ID가 유효하고 발송 도메인과 일치하게 됨

### Shell API

- `class` **AppShell**
  - 모든 셸의 기반 클래스로 사용 가능함
  - `Shell`을 상속하고 `Console/Command/AppShell.php`에 위치해야 함
- `class` **Shell**($stdout = null, $stderr = null, $stdin = null)
  - 모든 셸의 기반 클래스
  - 사용자 입력 처리, 텍스트 출력, 에러 생성 기능을 제공함

#### 프로퍼티

- `Shell::$tasks`: 이 셸/태스크에 로드할 태스크 배열
- `Shell::$uses`: 이 셸/태스크에 로드할 모델 배열

#### 출력/입력

- `Shell::out($message = null, $newlines = 1, $level = Shell::NORMAL)`
  - 사용자에게 출력하는 기본 메서드
  - `$newlines`: 메시지 뒤에 붙일 줄바꿈 수
  - `$level`: 이 메시지를 표시할 가장 높은 출력 레벨 → 레벨로 셸의 출력 상세도를 제한함
  - 색상 포맷 태그 사용 가능 (지원하는 시스템에서 컬러 출력)
    - `error`, `warning`, `info`, `comment`, `question`(사용자 프롬프트용 자홍색 텍스트)

    ```php
    $this->out(
        '<warning>This will remove data from the filesystems.</warning>'
    );
    ```
  - \*nix는 기본 컬러 출력, Windows는 `ANSICON` 환경 변수가 없으면 평문 출력
- `Shell::err($message = null, $newlines = 1)`
  - 메시지를 `stderr`로 출력함, 동작은 `out()`과 비슷함
- `Shell::overwrite($message = null, $newlines = 1, $size = null)`
  - `$size`: 덮어쓸 바이트 수
  - 진행 바를 만들거나 출력 줄 수를 줄일 때 유용함
  - 경고: 줄바꿈이 포함된 텍스트는 덮어쓸 수 없음
  - (2.6+에서 추가, 2.5.2에서는 사용 불가)
- `Shell::in($prompt, $options = null, $default = null)`
  - 사용자와 상호작용하는 대화형 셸을 만들 때 사용, 프롬프트에 대한 사용자 응답을 반환함
  - `$options`: 선택 가능한 값 배열. 잘못된 값을 고르면 다시 선택하게 함
  - `$default`: 기본 선택값

    ```php
    $selection = $this->in('Red or Green?', array('R', 'G'), 'R');
    ```
  - 선택값 검증은 대소문자를 구분하지 않음
- `Shell::hr($newlines = 0, $width = 63)`
  - 가로줄을 그림, 앞뒤에 `$newlines`만큼 줄바꿈을 붙임
  - `$width`: 줄 너비
- `Shell::nl($multiplier = 1)`
  - 줄바꿈 시퀀스를 `$multiplier`번 반복한 문자열을 반환함
- `Shell::clear()`
  - 현재 표시 중인 출력을 지움
- `Shell::wrapText($text, $options = array())`
  - 텍스트 블록을 줄바꿈하고 너비, 들여쓰기를 지정함
  - `width`: 줄바꿈 너비. 기본값 72
  - `wordWrap`: 단어 경계(공백)에서만 줄바꿈. 기본값 true
  - `indent`: 들여쓰기 문자열. 기본값 null

#### 파일, 에러

- `Shell::createFile($path, $contents)`
  - `$path`(절대 경로)에 `$contents`로 파일을 생성함
  - 대화형 셸이면 파일이 이미 있을 때 경고하고 덮어쓸지 물어봄
  - 셸의 interactive 프로퍼티가 false면 묻지 않고 덮어씀
- `Shell::error($title, $message = null)`
  - 포맷된 에러 메시지를 표시하고 상태 코드 1로 애플리케이션을 종료함
- `Shell::shortPath($file)`
  - 절대 파일 경로를 읽기 쉽게 줄여 줌

#### 실행 흐름

- `Shell::initialize()`
  - 셸 초기화, 하위 클래스의 생성자 역할
  - 셸 실행 전에 태스크 설정을 할 수 있음
- `Shell::startup()`
  - 셸을 시작하고 환영 메시지를 표시함
  - 커맨드나 main 실행 전에 확인, 설정 작업을 할 수 있음
  - 환영 메시지를 없애거나 커맨드 실행 전 흐름을 바꾸려면 오버라이드함
- `Shell::loadTasks()`
  - public `Shell::$tasks`에 정의된 태스크를 로드함
- `Shell::getOptionParser()`
  - 셸의 하위 파서를 포함한 `ConsoleOptionParser` 객체를 반환해야 함
- `Shell::runCommand($command, $argv)`
  - 주어진 argv로 셸을 실행함
  - 태스크로 호출을 위임하고 클래스 내부 메서드를 찾음
  - 커맨드 탐색 순서
    - 1\. 셸의 메서드
    - 2\. 이름이 일치하는 태스크
    - 3\. main() 메서드
  - main()을 구현한 셸은 없는 메서드 호출이 모두 main()으로 전달되고, 원래 메서드명은 argv에 들어감
- `Shell::dispatchShell()`
  - 다른 셸로 커맨드를 dispatch 함
  - `Controller::requestAction()`과 비슷하지만 셸에서 다른 셸을 실행하는 용도
  - 위 "셸에서 다른 셸 호출" 참고
- `Shell::hasMethod($name)`: 해당 이름의 호출 가능한 메서드가 있는지 확인
- `Shell::hasTask($task)`: 해당 이름의 태스크가 있는지 확인
- `Shell::param($name)`
  - 옵션/파라미터 값을 가져옴, 없으면 null 반환
  - (2.7+에서 추가, 2.5.2에서는 `$this->params['name']` 사용)

## 셸 헬퍼

> 원문: https://book.cakephp.org/2/en/console-and-shells/helpers.html

- (2.8+에서 추가, 2.5.2에서는 사용 불가)
- 복잡한 출력 생성 코드를 묶어 두는 기능
- 모든 셸, 태스크에서 접근 가능함

```php
// Output some data as a table.
$this->helper('table')->output($data);

// Get a helper from a plugin.
$this->helper('Plugin.HelperName')->output($data);
```

- 헬퍼 인스턴스를 받아 public 메서드 호출도 가능

```php
// Get and use the Progress Helper.
$progress = $this->helper('Progress');
$progress->increment(10);
$progress->draw();
```

### 헬퍼 만들기

- 애플리케이션이나 플러그인에 직접 헬퍼를 만들 수 있음
- 예: 장식된 제목을 출력하는 헬퍼 `app/Console/Helper/HeadingHelper.php`

```php
<?php
App::uses("BaseShellHelper", "Console/Helper");

class HeadingHelper extends BaseShellHelper
{
    public function output($args)
    {
        $args += array('', '#', 3);
        $marker = str_repeat($args[1], $args[2]);
        $this->_consoleOutput->out($marker . ' ' . $args[0] . ' ' . $marker);
    }
}
```

- 셸 커맨드에서 사용

```php
// With ### on either side
$this->helper('heading')->output('It works!');

// With ~~~~ on either side
$this->helper('heading')->output('It works!', '~', 4);
```

### 내장 헬퍼

#### Table Helper

- 잘 정렬된 ASCII 테이블 생성

```php
$data = array(
    array('Header 1', 'Header', 'Long Header'),
    array('short', 'Longish thing', 'short'),
    array('Longer thing', 'short', 'Longest Value'),
);
$this->helper('table')->output($data);

// Outputs
+--------------+---------------+---------------+
| Header 1     | Header        | Long Header   |
+--------------+---------------+---------------+
| short        | Longish thing | short         |
| Longer thing | short         | Longest Value |
+--------------+---------------+---------------+
```

#### Progress Helper

- 두 가지 사용 방식
- 단순 모드: 진행이 완료될 때까지 반복 호출되는 콜백 제공

```php
$this->helper('progress')->output(function ($progress) {
    // Do work here.
    $progress->increment(20);
});
```

- 추가 옵션
  - `total`: 진행 바 전체 항목 수. 기본값 100
  - `width`: 진행 바 너비. 기본값 80
  - `callback`: 루프에서 호출되어 진행 바를 전진시키는 콜백

```php
$this->helper('progress')->output(array(
    'total' => 10,
    'width' => 20,
    'callback' => function ($progress) {
        $progress->increment(2);
    }
));
```

- 수동 모드: 필요할 때마다 증가시키고 다시 그림

```php
$progress = $this->helper('Progress');
$progress->init(array(
    'total' => 10,
    'width' => 20,
));

$progress->increment(4);
$progress->draw();
```

## 셸을 cron job으로 실행

> 원문: https://book.cakephp.org/2/en/console-and-shells/cron-jobs.html

- DB 주기적 정리, 뉴스레터 발송 등에 셸을 cron job으로 많이 사용함
- 설정 예

```text
*/5  *    *    *    *  cd /full/path/to/app && Console/cake myshell myparam
# *    *    *    *    *  command to execute
# │    │    │    │    │
# │    │    │    │    │
# │    │    │    │    \───── day of week (0 - 6) (0 to 6 are Sunday to Saturday,
# |    |    |    |           or use names)
# │    │    │    \────────── month (1 - 12)
# │    │    \─────────────── day of month (1 - 31)
# │    \──────────────────── hour (0 - 23)
# \───────────────────────── min (0 - 59)
```

- 필드 순서: 분(0-59), 시(0-23), 일(1-31), 월(1-12), 요일(0-6, 일요일~토요일 또는 이름)
- 참고: https://en.wikipedia.org/wiki/Cron

## Bake로 코드 생성

> 원문: https://book.cakephp.org/2/en/console-and-shells/code-generation-with-bake.html

### 개요

- Bake 콘솔은 CakePHP의 기본 구성 요소(모델, 뷰, 컨트롤러)를 생성함
- 단순한 뼈대 클래스가 아니라 몇 분 안에 동작하는 애플리케이션을 만들 수 있음
- scaffolding 다음 단계로 자연스럽게 사용하는 도구
- 실행 관련 주의
  - 설정에 따라 cake bash 스크립트에 실행 권한을 주거나 `./Console/cake bake`로 호출해야 할 수 있음
  - PHP CLI로 실행됨 → PHP CLI가 설치되어 있고 필요한 모듈(예: MySQL)이 활성화되어 있는지 확인
  - DB host가 'localhost'일 때 문제가 생기면 '127.0.0.1'로 시도 (PHP CLI 관련 이슈)
- 처음 실행 시 DB 설정 파일이 없으면 생성하라는 프롬프트가 뜸
- DB 설정 파일 생성 후 Bake 실행 화면

```text
---------------------------------------------------------------
App : app
Path: /path-to/project/app
---------------------------------------------------------------
Interactive Bake Shell
---------------------------------------------------------------
[D]atabase Configuration
[M]odel
[V]iew
[C]ontroller
[P]roject
[F]ixture
[T]est case
[Q]uit
What would you like to Bake? (D/M/V/C/P/F/T/Q)
>
```

- 커맨드 라인에서 직접 실행도 가능

```bash
$ cake bake db_config
$ cake bake model
$ cake bake view
$ cake bake controller
$ cake bake project
$ cake bake fixture
$ cake bake test
$ cake bake plugin plugin_name
$ cake bake all
```

- (2.5에서 변경) `bake test`로 생성한 테스트 파일에 PHPUnit `markTestIncomplete()` 호출이 포함됨
  - 빈 테스트 메서드를 눈에 띄게 하기 위함
  - 2.5 이전에는 빈 테스트가 조용히 통과했음

### bake 템플릿의 기본 HTML 수정

#### 커스텀 뷰 bake

- 1\. `lib/Cake/Console/Templates/default/views`로 이동
- 2\. 4개 파일 확인
- 3\. `app/Console/Templates/[themename]/views`로 복사
- 4\. HTML 출력을 수정해 bake가 뷰를 만드는 방식 제어
- `[themename]`은 만들 bake 테마 이름
  - 테마 이름은 고유해야 하므로 'default' 사용 금지

#### 커스텀 프로젝트 bake

- 1\. `lib/Cake/Console/Templates/skel`로 이동
- 2\. 기본 애플리케이션 파일 확인
- 3\. `app/Console/Templates/skel`로 복사
- 4\. HTML 출력 수정
- 5\. project 태스크에 skeleton 경로 파라미터 전달

```
cake bake project --skel Console/Templates/skel
```

- 참고
  - 경로 파라미터를 전달하려면 `cake bake project` 태스크를 직접 실행해야 함
  - 템플릿 경로는 CLI의 현재 경로 기준 상대 경로임
  - skeleton 전체 경로를 직접 입력하므로 템플릿이 있는 어느 디렉터리든 지정 가능함 (여러 템플릿 사용 가능)

## 스키마 관리와 마이그레이션

> 원문: https://book.cakephp.org/2/en/console-and-shells/schema-management-and-migrations.html

- SchemaShell 기능
  - 스키마 객체 생성
  - 스키마 SQL 덤프 생성
  - DB 스냅샷 생성 및 복원

### 스키마 파일 생성과 사용

- 생성된 스키마 파일로 DB 독립적인 스키마를 쉽게 옮길 수 있음

```bash
$ Console/cake schema generate
```

- `app/Config/Schema` 디렉터리에 schema.php 생성
- 참고: 모델이 정의된 테이블만 처리함. 모든 테이블을 처리하려면 `-f` 옵션 추가
- schema.php로 DB 스키마 재구성

```bash
$ Console/cake schema create
```

- schema.php 내용 기준으로 테이블을 drop 후 create 함
- `CREATE TABLE` 문을 담은 SQL 덤프 생성

```bash
$ Console/cake schema dump --write filename.sql
```

- filename.sql 생략 시 파일에 쓰지 않고 콘솔에 출력함

### CakeSchema 콜백

- 스키마 생성 후 초기 데이터 삽입에 사용함
- 모든 스키마 파일은 `before($event = array())`, `after($event = array())` 메서드와 함께 생성됨
- `$event` 파라미터는 두 키를 가진 배열
  - 테이블이 drop 중인지 create 중인지
  - errors

```text
array('drop' => 'posts', 'errors' => null)
array('create' => 'posts', 'errors' => null)
```

- posts 테이블에 데이터 추가 예

```php
App::uses('Post', 'Model');
public function after($event = array()) {
    if (isset($event['create'])) {
        switch ($event['create']) {
            case 'posts':
                App::uses('ClassRegistry', 'Utility');
                $post = ClassRegistry::init('Post');
                $post->create();
                $post->save(
                    array('Post' =>
                        array('title' => 'CakePHP Schema Files')
                    )
                );
                break;
        }
    }
}
```

- `before()`, `after()` 콜백은 현재 스키마의 테이블이 생성/삭제될 때마다 실행됨
- 여러 테이블에 데이터를 넣을 때는 각 테이블 생성 후 DB 캐시를 비워야 함
  - before()에서 `$db->cacheSources = false`로 캐시 비활성화

```php
public $connection = 'default';

public function before($event = array()) {
    $db = ConnectionManager::getDataSource($this->connection);
    $db->cacheSources = false;
    return true;
}
```

- 콜백에서 모델을 쓰면 올바른 datasource로 초기화해야 함 → 그렇지 않으면 기본 datasource로 fallback됨

```php
public function before($event = array()) {
    $articles = ClassRegistry::init('Articles', array(
        'ds' => $this->connection
    ));
    // Do things with articles.
}
```

### CakePHP 스키마 직접 작성

- CakeSchema: 모든 DB 스키마의 기반 클래스
  - 각 스키마 클래스는 테이블 세트를 생성할 수 있음
- `lib/Cake/Console/Command`의 `SchemaShell`이 커맨드 라인을 해석함
  - 기반 스키마 클래스는 DB에서 읽거나 DB 테이블을 생성함
- CakeSchema는 플러그인의 스키마 파일도 찾고 읽고 쓸 수 있음 (SchemaShell도 지원)
- `tableParameters` 지원
  - collation, charset, comment, 테이블 엔진 타입 등 컬럼과 무관한 테이블 정보
  - 각 Dbo가 지원하는 tableParameters를 구현함

#### 예제 (acl 클래스, 일부)

```php
/**
 * ACO - Access Control Object - Something that is wanted
 */
    public $acos = array(
        'id' => array(
            'type' => 'integer',
            'null' => false,
            'default' => null,
            'length' => 10,
            'key' => 'primary'
        ),
        'parent_id' => array(
            'type' => 'integer',
            'null' => true,
            'default' => null,
            'length' => 10
        ),
        'model' => array('type' => 'string', 'null' => true),
        // ... foreign_key, alias, lft, rght 컬럼 (원문 생략)
        'indexes' => array('PRIMARY' => array('column' => 'id', 'unique' => 1))
    );
```

#### 컬럼

- 각 컬럼은 key-value 연관 배열로 표현됨 (키: 필드명, 값: 속성 배열, 위 `'id'` 예 참고)
- 속성
  - `key`: `primary`면 기본 키 인덱스
  - `null`: nullable 여부
  - `default`: 기본값
  - `limit`: 필드 타입의 제한
  - `length`: 필드 길이
  - `type`: 다음 중 하나
    - integer, smallinteger, tinyinteger, biginteger
    - date, time, datetime, timestamp
    - boolean, float, string, text, binary
- `smallinteger`, `tinyinteger` 타입은 2.10.0+에서 추가 (2.5.2에서는 사용 불가)

#### 테이블 키 `indexes`

- 필드명 대신 `indexes` 키를 테이블 배열에 둠
- `column`: 단일 컬럼명 또는 컬럼 배열

```text
'indexes' => array(
    'PRIMARY' => array('column' => 'id', 'unique' => 1),
    'AB_KEY' => array('column' => array('a_id', 'b_id'), 'unique' => 1)
)
```

- 원문은 단일/복수 컬럼 예제를 따로 제시함, 여기서는 한 배열로 합침
- `unique`: 유니크 인덱스면 1, 아니면 0

#### 테이블 키 `tableParameters`

- MySQL에서만 지원함
- 설정 항목
  - `engine`: 스토리지 엔진
  - `charset`: 테이블 문자셋
  - `encoding`: 테이블 인코딩
- MySQL dbo는 컬럼별 설정용 `fieldParameters`도 구현함
  - `charset`: 컬럼 문자셋
  - `encoding`: 컬럼 인코딩

```php
var $comments => array(
    'id' => array(
        'type' => 'integer',
        'null' => false,
        'default' => 0,
        'key' => 'primary'
    ),
    'post_id' => array('type' => 'integer', 'null' => false, 'default' => 0),
    'comment' => array('type' => 'text'),
    'indexes' => array(
        'PRIMARY' => array('column' => 'id', 'unique' => true),
        'post_id' => array('column' => 'post_id'),
    ),
    'tableParameters' => array(
        'engine' => 'InnoDB',
        'charset' => 'latin1',
        'collate' => 'latin1_general_ci'
    )
);
```

- DB가 구현하지 않은 옵션이 스키마 파일에 있으면 무시됨

### schema 셸로 마이그레이션

- 마이그레이션: DB 스키마를 버전 관리해 DB 변경 사항을 DB 독립적으로 배포하는 방법
- SCM으로 관리하는 스키마 파일 또는 스키마 스냅샷으로 구현함
- 스키마 파일이 이미 있을 때 generate 실행

```bash
$ Console/cake schema generate
```

```text
Generating Schema...
Schema file exists.
 [O]verwrite
 [S]napshot
 [Q]uit
Would you like to do? (o/s/q)
```

- \[s\] (snapshot) 선택 시 번호가 증가하는 schema 파일 생성 (schema.php → schema_2.php ...)
- 특정 스냅샷으로 복원

```bash
$ cake schema update -s 2
```

- 2는 실행할 스냅샷 번호
- 현재 DB와 실행 중인 스키마 파일의 차이를 나타내는 `ALTER` 문 실행 여부를 확인함
- `--dry`로 dry run 가능
- 참고: 2.x의 스키마 생성은 외래 키 제약 조건을 처리하지 않음

### 워크플로 예시

#### 스키마 생성 후 커밋

- 1\. DB 테이블 생성 또는 수정
- 2\. cake schema로 DB 전체 설명을 내보냄
- 3\. 생성/수정된 schema.php 커밋

```bash
$ # once your database has been updated
$ Console/cake schema generate
$ git commit -a
```

- 참고: 버전 관리를 하지 않는 프로젝트는 스냅샷으로 스키마 관리

#### 최신 변경 사항 받기

- 저장소에서 변경을 받았는데 DB 구조가 바뀐 경우 (테이블 없음 에러 등)

```bash
$ git pull
$ Console/cake schema create
$ Console/cake schema update
```

- 모두 `--dry` 옵션으로 dry run 가능

#### 롤백

- update 이전 상태로 되돌리는 기능은 cake schema에서 지원하지 않음
- 생성된 테이블을 자동으로 drop할 수 없음
- 반대로 `update`는 스키마 파일과 다른 필드를 drop함

```bash
$ git revert HEAD
$ Console/cake schema update
```

```text
The following statements will run.
ALTER TABLE `roles`
DROP `position`;
Are you sure you want to alter the tables? (y/n)
[n] >
```

## Test 셸

> 원문: https://book.cakephp.org/2/en/console-and-shells/testsuite-shell.html

- 테스트를 작성한 뒤 test 셸로 실행함
- 기본 사용법은 아래 "커맨드 라인에서 테스트 실행" 참고
- (2.1에서 변경) `test` 셸은 2.1에서 추가됨. 2.0의 `testsuite` 셸도 여전히 쓸 수 있지만 새 문법을 권장함

## Upgrade 셸

> 원문: https://book.cakephp.org/2/en/console-and-shells/upgrade-shell.html

- CakePHP 1.3 애플리케이션을 2.0으로 업그레이드하는 작업 대부분을 수행함
- 전체 업그레이드 단계 실행

```
./Console/cake upgrade all
```

- 파일 수정 없이 결과만 확인하려면 dry run

```
./Console/cake upgrade all --dry-run
```

- 플러그인 업그레이드

```
./Console/cake upgrade all --plugin YourPluginName
```

- 단계별 실행 가능, 단계 목록 확인

```
./Console/cake upgrade --help
```

### 앱 업그레이드 절차

- 1.3 앱 구조: `mywebsite/` 아래 `app/`(앱), `cake/`(1.3 CakePHP), `plugins/`, `vendors/`, `.htaccess`, `index.php`
- 1\. 새 CakePHP를 `mywebsite` 밖의 다른 폴더(예: `cakephp`)에 다운로드 또는 `git clone`
  - 다운로드한 `app` 폴더가 기존 app을 덮어쓰지 않게 하기 위함
  - 이 시점에 app 백업 권장 (`cp -R app app-backup`)
- 2\. `cakephp/lib`를 `mywebsite/lib`로 복사 (`cp -R ../cakephp/lib .`), 심볼릭 링크도 가능 (`ln -s /var/www/cakephp/lib`)
- 3\. 새 콘솔 스크립트를 위해 `cakephp/app/Console`을 `mywebsite/app`으로 복사 (`cp -R ../cakephp/app/Console ./app`)
- 결과 구조

```
mywebsite/
    app/              <- Your App
        Console/      <- Copied app/Console Folder
    app-backup/       <- Backup Copy of Your App
    cake/             <- 1.3 Version of CakePHP
    lib/              <- 2.x Version of CakePHP
        Cake/
    plugins/
    vendors/
    .htaccess
    index.php
```

- 4\. `app` 폴더로 이동해 업그레이드 셸 실행

```
./Console/cake upgrade all
```

- 업그레이드 작업의 **대부분**을 수행함
- 결과를 검토하고 문제가 없으면 `mywebsite/cake` 폴더 삭제

## 테스트

> 원문: https://book.cakephp.org/2/en/development/testing.html

### 개요

- CakePHP는 PHPUnit 통합을 내장함
- PHPUnit 기능에 더해 테스트를 쉽게 해 주는 확장 기능을 제공함

### PHPUnit 설치

#### Composer로 설치

- CakePHP 2.x는 오랫동안 PHPUnit 3.7.x만 지원했음
- composer.json이 있는 디렉터리에서 개발 의존성으로 설치

```
php composer.phar require --dev phpunit/phpunit:"3.7.38"
```

- CakePHP 2.10.0부터 PHPUnit 4.x, 5.x 기본 지원 추가 (2.5.2에서는 PHPUnit 3.7만 사용)

```
php composer.phar require --dev phpunit/phpunit:"4.* || 5.*" --update-with-dependencies
```

- 시스템 설정과 composer.json 구성에 따라 4.x 또는 5.x가 설치됨
- PHP 7에서 쓰려면 PHPUnit 5를 설치하고 autoloader를 설정해야 함
  - Composer autoloader 이슈 우회도 필요함
  - `Config/bootstrap.php`에 다음 추가

```text
// Load Composer autoload.
require APP . 'Vendor/autoload.php';

// Remove and re-prepend CakePHP's autoloader as Composer thinks it is the
// most important.
// See: http://goo.gl/kKVJO7
spl_autoload_unregister(array('App', 'load'));
spl_autoload_register(array('App', 'load'), true, true);
```

#### .phar 패키지로 설치

- https://phar.phpunit.de/ 에서 올바른 버전을 직접 다운로드
- php.ini의 include_path에 /usr/local/bin이 있어야 함

```
wget https://phar.phpunit.de/phpunit-3.7.38.phar -O phpunit.phar
chmod +x phpunit.phar
mv phpunit.phar /usr/local/bin/phpunit
```

- 참고
  - PHPUnit 4는 CakePHP 단위 테스트와 호환되지 않음 (2.10 이전 기준)
  - 시스템 설정에 따라 `sudo` 필요할 수 있음
  - CakePHP 2.5.7 이상에서는 phar를 vendors 또는 `App/Vendor` 디렉터리에 바로 둘 수 있음 (2.5.2에서는 불가)
- 팁: PHPUnit 3.6+는 모든 출력을 삼킴
  - CLI는 `--debug`, 웹 러너는 URL에 `&debug=1`을 붙여 출력 표시

### 테스트 데이터베이스 설정

- `app/Config/core.php`의 debug 레벨이 최소 1 이상이어야 함
  - debug가 0이면 웹 러너로 테스트에 접근 불가
- `$test` DB 설정 추가 필요 → 픽스처 테이블과 데이터에 사용됨

```php
public $test = array(
    'datasource' => 'Database/Mysql',
    'persistent' => false,
    'host'       => 'dbhost',
    'login'      => 'dblogin',
    'password'   => 'dbpassword',
    'database'   => 'test_database'
);
```

- 참고: 테스트 DB와 실제 DB는 다른 데이터베이스로 두는 것이 좋음

### 테스트 환경 확인

- PHPUnit 설치와 `$test` 설정 후 core 테스트 하나를 실행해 확인
- 내장 러너는 두 가지 (웹 러너, CLI)
- 웹 러너: http://localhost/your_app/test.php
  - core 테스트 케이스 목록 표시
  - 'AllConfigure' 테스트 클릭 → 녹색 바와 실행/통과 수 확인

### 테스트 케이스 컨벤션

- 1\. 테스트 PHP 파일은 `app/Test/Case/[Type]` 디렉터리에 둠
- 2\. 파일명은 `.php`가 아니라 `Test.php`로 끝남
- 3\. 테스트 클래스는 `CakeTestCase`, `ControllerTestCase`, `PHPUnit_Framework_TestCase` 중 하나를 상속함
- 4\. 클래스명은 파일명과 일치 (`RouterTest.php` → `class RouterTest extends CakeTestCase`)
- 5\. 테스트(assertion 포함) 메서드명은 `test`로 시작 (예: `testPublished()`)
  - `@test` 어노테이션으로 테스트 메서드 지정도 가능
- 실행 방법
  - 브라우저: `http://localhost/your_app/test.php` → App test cases → 해당 파일 링크
  - CLI: test 셸 사용

```
./Console/cake test app Model/Post
```

- Post 모델 테스트를 실행함

### 첫 테스트 케이스 작성

- 진행 바 HTML을 포맷하는 간단한 헬퍼 테스트 예

```php
class ProgressHelper extends AppHelper {
    public function bar($value) {
        $width = round($value / 100, 2) * 100;
        return sprintf(
            '<div class="progress-container">
                <div class="progress-bar" style="width: %s%%"></div>
            </div>', $width);
    }
}
```

- 테스트 파일 `app/Test/Case/View/Helper/ProgressHelperTest.php` 뼈대

```php
App::uses('Controller', 'Controller');
App::uses('View', 'View');
App::uses('ProgressHelper', 'View/Helper');

class ProgressHelperTest extends CakeTestCase {
    public function setUp() {

    }

    public function testBar() {

    }
}
```

- `setUp()`
  - 각 *테스트* 메서드 실행 전에 호출됨
  - 테스트에 필요한 객체 초기화와 설정을 수행함

```php
public function setUp() {
    parent::setUp();
    $Controller = new Controller();
    $View = new View($Controller);
    $this->Progress = new ProgressHelper($View);
}
```

- parent 메서드 호출이 중요함
  - `CakeTestCase::setUp()`이 `Configure` 값 백업, `App` 경로 저장 등을 수행함
- 테스트 메서드 작성

```php
public function testBar() {
    $result = $this->Progress->bar(90);
    $this->assertContains('width: 90%', $result);
    $this->assertContains('progress-bar', $result);

    $result = $this->Progress->bar(33.3333333);
    $this->assertContains('width: 33%', $result);
}
```

- `assertContains()`로 헬퍼가 기대한 내용을 포함한 문자열을 반환하는지 확인함
- 결과에 기대 내용이 없으면 테스트 실패 → 코드가 잘못되었음을 알 수 있음
- 테스트 케이스의 이점
  - 알려진 입력과 기대 출력의 관계를 쉽게 기술함
  - 코드이므로 변경할 때마다 쉽게 재실행 가능 → 새 버그 방지

### 테스트 실행

- 커밋 전에 테스트를 실행해 기존 기능이 깨지지 않았는지 확인하는 것이 좋음

#### 브라우저에서 실행

- `http://localhost/your_app/test.php`로 웹 러너 접근
  - test.php 위치는 설정에 따라 다르지만 `index.php`와 같은 레벨에 있음
- App, Core, Plugin 테스트 스위트를 탐색 가능
- 개별 테스트 케이스를 클릭하면 실행 후 결과 표시

##### 코드 커버리지 보기

- [Xdebug](https://xdebug.org) 설치 시 코드 커버리지 확인 가능
- 테스트가 도달하지 않는 코드를 알려 줌 → 테스트 추가 위치 판단, 진척도 측정에 활용
- 인라인 코드 커버리지 표시
  - 녹색: 실행된 줄. 마우스를 올리면 해당 줄을 커버한 테스트가 툴팁으로 표시됨
  - 빨간색: 실행되지 않은 줄
  - 회색: Xdebug가 실행 불가능한 코드로 판단한 줄

#### 커맨드 라인에서 실행

- `test` 셸로 app, core, plugin 테스트를 실행함
- 일반 PHPUnit 커맨드 라인 도구의 인자를 모두 받음

```text
# Run a model tests in the app
./Console/cake test app Model/Article

# Run a component test in a plugin
./Console/cake test DebugKit Controller/Component/ToolbarComponent

# Run the configure class test in CakePHP
./Console/cake test core Core/Configure
```

- 참고: 세션과 상호작용하는 테스트는 `--stderr` 옵션 사용 권장
  - headers_sent 경고로 테스트가 실패하는 문제 해결
- (2.1에서 변경) `test` 셸은 2.1에서 추가됨. 2.0의 `testsuite` 셸도 쓸 수 있지만 새 문법 권장
- 프로젝트 루트에서도 `test` 셸 실행 가능
  - 현재 존재하는 테스트 전체 목록을 보여 주고 실행할 테스트 선택 가능

```text
# Run test in project root directory for application folder called app
lib/Cake/Console/cake test app

# Run test in project root directory for an application in ./myapp
lib/Cake/Console/cake test --app myapp app
```

##### 테스트 케이스 필터링

- 큰 테스트 케이스에서 일부 메서드만 실행

```
./Console/cake test core Console/ConsoleOutput --filter testWriteArray
```

- filter 파라미터는 대소문자를 구분하는 정규식으로 사용됨

##### 코드 커버리지 생성

- PHPUnit 내장 커버리지 도구로 정적 HTML 파일 생성

```
./Console/cake test app Model/Article --coverage-html webroot/coverage
```

- 애플리케이션 webroot에 결과가 생성됨 → `http://localhost/your_app/coverage`에서 확인

##### 세션을 쓰는 테스트 실행

- CLI에서 세션을 쓰는 테스트는 `--stderr` 플래그 필수
  - 없으면 세션이 동작하지 않음
- 이유
  - PHPUnit은 기본으로 진행 상황을 stdout에 출력함
  - PHP가 헤더가 이미 전송되었다고 판단해 세션 시작을 막음
  - 출력을 stderr로 바꾸면 이 문제가 사라짐

### 테스트 케이스 생명주기 콜백

- `setUp`: 각 테스트 메서드 전에 호출, 테스트 대상 객체 생성과 데이터 초기화. 항상 `parent::setUp()` 호출
- `tearDown`: 각 테스트 메서드 후에 호출, 정리 작업. 항상 `parent::tearDown()` 호출
- `setupBeforeClass`: 케이스의 테스트 메서드 시작 전 한 번 호출, *static* 메서드여야 함
- `tearDownAfterClass`: 케이스의 테스트 메서드 종료 후 한 번 호출, *static* 메서드여야 함

### 픽스처

- 모델과 DB에 의존하는 코드를 테스트할 때 샘플 데이터가 담긴 임시 테이블을 생성하는 방법
- 장점
  - 실제 애플리케이션 데이터를 훼손할 일이 없음
  - 실제 콘텐츠 개발 전에도 테스트 가능
- `app/Config/database.php`의 `$test` 연결을 사용함
  - 이 연결을 쓸 수 없으면 예외가 발생하고 DB 픽스처 사용 불가
- 픽스처 기반 테스트의 진행 순서: 픽스처별 테이블 생성 → 데이터가 있으면 채움 → 테스트 메서드 실행 → 픽스처 테이블 비움 → 픽스처 테이블 제거

#### 픽스처 만들기

- 정의 대상 두 가지
  - 테이블 생성 방식 (어떤 필드로 구성되는지)
  - 초기 레코드
- `app/Test/Fixture/ArticleFixture.php`

```php
class ArticleFixture extends CakeTestFixture {

      // Optional.
      // Set this property to load fixtures to a different test datasource
      public $useDbConfig = 'test';
      public $fields = array(
          'id' => array('type' => 'integer', 'key' => 'primary'),
          'title' => array(
            'type' => 'string',
            'length' => 255,
            'null' => false
          ),
          'body' => 'text',
          'published' => array(
            'type' => 'integer',
            'default' => '0',
            'null' => false
          ),
          'created' => 'datetime',
          'updated' => 'datetime'
      );
      public $records = array(
          array(
            'id' => 1,
            'title' => 'First Article',
            'body' => 'First Article Body',
            'published' => '1',
            'created' => '2007-03-18 10:39:23',
            'updated' => '2007-03-18 10:41:31'
          ),
          // id 2 'Second Article', id 3 'Third Article' 레코드도 같은 형식 (원문 생략)
      );
 }
```

- `$useDbConfig`
  - 픽스처가 사용할 datasource 지정
  - 여러 datasource를 쓰는 경우 모델의 datasource에 `test_` 접두사를 붙여 맞춤
    - 예: 모델이 `mydb` → 픽스처는 `test_mydb`
    - `test_mydb` 연결이 없으면 기본 `test` datasource 사용
  - 픽스처 datasource는 반드시 `test` 접두사를 가져야 함 → 테스트 실행 중 실제 데이터를 실수로 truncate하는 위험을 줄임
- `$fields`
  - 테이블 필드와 정의 지정, 형식은 `CakeSchema`와 동일
  - `type`: CakePHP 내부 데이터 타입
    - `string` → `VARCHAR`
    - `text` → `TEXT`
    - `biginteger` → `BIGINT`
    - `smallinteger` → `SMALLINT`
    - `tinyinteger` → DB 플랫폼에 따라 `TINYINT` 또는 `SMALLINT`
    - `integer` → `INT`
    - `float` → `FLOAT`
    - `decimal` → `DECIMAL`
    - `datetime` → `DATETIME`
    - `timestamp` → `TIMESTAMP`
    - `time` → `TIME`
    - `date` → `DATE`
    - `binary` → `BLOB`
    - `boolean` → `BOOLEAN` (MySQL은 `TINYINT(1)`)
    - `smallinteger`, `tinyinteger`는 2.10.0+에서 추가 (스키마 섹션 참고, 2.5.2에서는 사용 불가)
  - `key`: `primary`로 지정하면 AUTO_INCREMENT + PRIMARY KEY
  - `length`: 필드 길이
  - `null`: `true`(NULL 허용) 또는 `false`(NULL 불허)
  - `default`: 기본값
- `$records`
  - 픽스처 테이블 생성 후 채울 레코드 배열
  - 각 항목은 한 행이며 컬럼-값 연관 배열임
  - 각 레코드는 `$fields`에 정의한 **모든** 필드의 키를 가져야 함
  - null 값이 필요하면 해당 키 값을 `null`로 지정

#### 동적 데이터와 픽스처

- `$records`는 클래스 프로퍼티라 함수나 동적 데이터를 쓰기 어려움
- 픽스처의 `init()`에서 `$records`를 정의해 해결

```php
class ArticleFixture extends CakeTestFixture {

    public $fields = array(/* 앞의 예제와 동일 */);

    public function init() {
        $this->records = array(
            array(
                'id' => 1,
                'title' => 'First Article',
                'body' => 'First Article Body',
                'published' => '1',
                'created' => date('Y-m-d H:i:s'),
                'updated' => date('Y-m-d H:i:s'),
            ),
        );
        parent::init();
    }
}
```

- `init()`을 오버라이드할 때는 항상 `parent::init()` 호출
- 참고: 2.x 픽스처는 외래 키 제약 조건을 처리하지 않음

#### 테이블 정보와 레코드 가져오기 (import)

- 이미 동작하는 모델과 실제 데이터가 있으면 테이블 정의, 레코드를 중복 정의하지 않고 기존 모델/테이블에서 가져올 수 있음
- `$import` 지정 방식 (각각 별도 픽스처 클래스의 프로퍼티)

```php
class ArticleFixture extends CakeTestFixture {
    public $import = 'Article';
}
```

```php
// 각 줄은 원문의 개별 예제임
public $import = array('model' => 'Article', 'records' => true);
public $import = array('table' => 'articles');
public $import = array('table' => 'articles', 'connection' => 'other');
public $import = array('table' => 'articles', 'records' => true);
```

- `'Article'`: Article 모델에 연결된 테이블의 스키마만 가져옴, 레코드는 가져오지 않음
- `'model' => 'Article', 'records' => true`: 스키마와 레코드를 함께 가져옴
- `'table' => 'articles'`: 모델 없이 테이블에서 정의를 가져옴, 'default' 연결 사용
- `'connection' => 'other'`: 다른 연결 사용
- `'records' => true`: 테이블의 레코드까지 가져옴
- CakePHP DB 연결을 쓰므로 테이블 prefix가 선언되어 있으면 자동 적용됨

- 테이블 정의는 가져오고 레코드는 픽스처에 직접 정의하는 조합도 가능

```php
class ArticleFixture extends CakeTestFixture {
    public $import = 'Article';
    public $records = array(
        array(
          'id' => 1,
          'title' => 'First Article',
          'body' => 'First Article Body',
          'published' => '1',
          'created' => '2007-03-18 10:39:23',
          'updated' => '2007-03-18 10:41:31'
        ),
        // ... (원문은 앞의 ArticleFixture와 같은 레코드 3건)
    );
}
```

#### 테스트 케이스에서 픽스처 로드

- 쿼리가 실행되는 모든 모델에 대해 픽스처를 로드해야 함
- `$fixtures` 프로퍼티로 정의

```php
class ArticleTest extends CakeTestCase {
    public $fixtures = array('app.article', 'app.comment');
}
```

- 애플리케이션 Fixture 디렉터리에서 Article, Comment 픽스처 로드
- core, 플러그인 픽스처 로드

```php
class ArticleTest extends CakeTestCase {
    public $fixtures = array('plugin.debug_kit.article', 'core.comment');
}
```

- `core` 접두사: CakePHP core 픽스처
- 플러그인 이름 접두사: 해당 플러그인의 픽스처
- 로드 시점 제어
  - `CakeTestCase::$autoFixtures`를 `false`로 설정
  - 이후 `CakeTestCase::loadFixtures()`로 로드

```php
class ArticleTest extends CakeTestCase {
    public $fixtures = array('app.article', 'app.comment');
    public $autoFixtures = false;

    public function testMyFunction() {
        $this->loadFixtures('Article', 'Comment');
    }
}
```

- 하위 디렉터리의 픽스처 로드 (2.5.0+에서 추가, 2.5.2에서 사용 가능)
  - 큰 애플리케이션에서 픽스처를 정리하기 쉬움
  - 픽스처 이름에 하위 디렉터리명 포함

```php
class ArticleTest extends CakeTestCase {
    public $fixtures = array('app.blog/article', 'app.blog/comment');
}
```

- 두 픽스처 모두 `App/Test/Fixture/blog/`에서 로드됨

### 모델 테스트

- `app/Model/Article.php`

```php
class Article extends AppModel {
    public function published($fields = null) {
        $params = array(
            'conditions' => array(
                $this->name . '.published' => 1
            ),
            'fields' => $fields
        );

        return $this->find('all', $params);
    }
}
```

- 테스트 스위트는 테스트 격리를 위해 최소한의 파일만 로드함 → 모델을 직접 로드해야 함
- `app/Test/Case/Model/ArticleTest.php`

```php
App::uses('Article', 'Model');

class ArticleTest extends CakeTestCase {
    public $fixtures = array('app.article');
}
```

- `$fixtures`에 쿼리가 실행되는 모든 픽스처를 포함해야 함
- 참고: `$useDbConfig` 프로퍼티로 테스트 모델 DB를 바꿀 수 있음
  - 관련 픽스처도 같은 값을 써야 올바른 DB에 테이블이 생성됨

#### 테스트 메서드 작성

```php
App::uses('Article', 'Model');

class ArticleTest extends CakeTestCase {
    public $fixtures = array('app.article');

    public function setUp() {
        parent::setUp();
        $this->Article = ClassRegistry::init('Article');
    }

    public function testPublished() {
        $result = $this->Article->published(array('id', 'title'));
        $expected = array(
            array('Article' => array('id' => 1, 'title' => 'First Article')),
            array('Article' => array('id' => 2, 'title' => 'Second Article')),
            array('Article' => array('id' => 3, 'title' => 'Third Article'))
        );

        $this->assertEquals($expected, $result);
    }
}
```

- Article 모델 인스턴스 생성 후 `published()` 실행
- `$expected`에 기대 결과(픽스처 초기 레코드 기준)를 두고 `assertEquals`로 비교함
- 참고: 테스트용 모델은 반드시 `ClassRegistry::init('YourModelName');`으로 생성
  - 테스트 DB 연결을 사용하도록 처리됨

#### 모델 메서드 mock

- 모델 메서드를 mock 할 때는 `getMockForModel` 사용
  - 일반 mock에서 생기는 reflected property 문제를 피함

```php
public function testSendingEmails() {
    $model = $this->getMockForModel('EmailVerification', array('send'));
    $model->expects($this->once())
        ->method('send')
        ->will($this->returnValue(true));

    $model->verifyEmail('test@example.com');
}
```

- `CakeTestCase::getMockForModel()`은 2.3+에서 추가 (2.5.2에서 사용 가능)

### 컨트롤러 테스트

- 헬퍼, 모델, 컴포넌트처럼 테스트할 수도 있지만 전용 `ControllerTestCase` 클래스를 제공함
- `ControllerTestCase`를 기반 클래스로 쓰면
  - `testAction()`으로 간단히 테스트 가능
  - 컴포넌트, 모델을 쉽게 mock 할 수 있음
  - `Controller::redirect()`처럼 테스트하기 어려운 메서드 처리 가능
- 예제 컨트롤러

```php
App::uses('AppController', 'Controller');

class ArticlesController extends AppController {
    public $helpers = array('Form', 'Html');

    public function index($short = null) {
        if (!empty($this->request->data)) {
            $this->Article->save($this->request->data);
        }
        if (!empty($short)) {
            $result = $this->Article->find('all', array('id', 'title'));
        } else {
            $result = $this->Article->find('all');
        }

        if (isset($this->params['requested'])) {
            return $result;
        }

        $this->set('title', 'Articles');
        $this->set('articles', $result);
    }
}
```

- `app/Test/Case/Controller/ArticlesControllerTest.php`

```php
class ArticlesControllerTest extends ControllerTestCase {
    public $fixtures = array('app.article');

    public function testIndex() {
        $result = $this->testAction('/articles/index');
        debug($result);
    }

    public function testIndexShortGetRenderedHtml() {
        $result = $this->testAction(
           '/articles/index/short',
            array('return' => 'contents')
        );
        debug($result);
    }
    // 원문에는 testIndexShort()('/articles/index/short'),
    // testIndexShortGetViewVars()(array('return' => 'vars'))도 있음

    public function testIndexPostData() {
        $data = array(
            'Article' => array(
                'user_id' => 1,
                'published' => 1,
                'slug' => 'new-article',
                'title' => 'New Article',
                'body' => 'New Body'
            )
        );
        $result = $this->testAction(
            '/articles/index',
            array('data' => $data, 'method' => 'post')
        );
        debug($result);
    }
}
```

- `testAction`의 첫 번째 인자는 항상 테스트할 URL
  - CakePHP가 요청을 만들어 컨트롤러와 액션을 dispatch 함
- `redirect()` 뒤에 코드가 있는 액션은 redirect 시 return 하는 것이 좋음
  - 테스트에서 `redirect()`는 mock 되어 exit 하지 않음
  - redirect 이후 코드가 계속 실행됨

```php
App::uses('AppController', 'Controller');

class ArticlesController extends AppController {
    public function add() {
        if ($this->request->is('post')) {
            if ($this->Article->save($this->request->data)) {
                $this->redirect(array('action' => 'index'));
            }
        }
        // more code
    }
}
```

- 위 코드는 redirect에 도달해도 `// more code`가 실행됨 → 다음처럼 작성

```php
App::uses('AppController', 'Controller');

class ArticlesController extends AppController {
    public function add() {
        if ($this->request->is('post')) {
            if ($this->Article->save($this->request->data)) {
                return $this->redirect(array('action' => 'index'));
            }
        }
        // more code
    }
}
```

#### GET 요청 시뮬레이션

- `data` 키를 주면 POST 요청이 됨
- 기본적으로 모든 요청은 POST임
- `method` 키로 GET 요청 시뮬레이션

```php
public function testAdding() {
    $data = array(
        'Post' => array(
            'title' => 'New post',
            'body' => 'Secret sauce'
        )
    );
    $this->testAction('/posts/add', array('data' => $data, 'method' => 'get'));
    // some assertions.
}
```

- GET 시뮬레이션에서는 data 키가 query string 파라미터로 쓰임

#### 반환 타입 선택

- `vars`: set된 뷰 변수
- `view`: 레이아웃 없이 렌더링된 뷰
- `contents`: 레이아웃을 포함해 렌더링된 뷰
- `result`: 컨트롤러 액션의 반환값. requestAction 메서드 테스트에 유용함
- 기본값은 `result`
- 반환 타입이 `result`가 아니면 다른 반환 타입도 테스트 케이스의 프로퍼티로 접근 가능

```php
public function testIndex() {
    $this->testAction('/posts/index');
    $this->assertInternalType('array', $this->vars['posts']);
}
```

#### testAction에서 mock 사용

- 컴포넌트나 모델을 부분 mock 또는 전체 mock으로 교체할 때 `ControllerTestCase::generate()` 사용
- 컨트롤러를 생성하면서 모델과 컴포넌트의 mock도 함께 생성

```php
$Posts = $this->generate('Posts', array(
    'methods' => array(
        'isAuthorized'
    ),
    'models' => array(
        'Post' => array('save')
    ),
    'components' => array(
        'RequestHandler' => array('isPut'),
        'Email' => array('send'),
        'Session'
    )
));
```

- mock된 `PostsController` 생성, `isAuthorized` 메서드 stub
- Post 모델은 `save()` stub, 컴포넌트는 각각의 메서드 stub
- 메서드를 전달하지 않으면 클래스 전체를 stub (위의 Session)
- 생성된 컨트롤러는 자동으로 테스트 대상 컨트롤러로 사용됨
  - 자동 생성을 쓰려면 테스트 케이스의 `autoMock`을 true로 설정
  - `autoMock`이 false면 원래 컨트롤러가 사용됨
- 생성된 컨트롤러의 response 객체는 항상 헤더를 보내지 않는 mock으로 교체됨
- `generate()` 또는 `testAction()` 이후 `$this->controller`로 컨트롤러 객체 접근 가능

#### 좀 더 복잡한 예제

- `testAction()`은 테스트 컨트롤러(또는 자동 생성된 컨트롤러)에서 `PostsController::index()`를 mock된 모델, 컴포넌트와 함께 실행함
- 결과는 `vars`, `contents`, `view`, `return` 프로퍼티에 저장됨
- `headers` 프로퍼티로 전송될 헤더에 접근 가능 → redirect 확인

```php
public function testAdd() {
    $Posts = $this->generate('Posts', array(
        'components' => array(
            'Session',
            'Email' => array('send')
        )
    ));
    $Posts->Session
        ->expects($this->once())
        ->method('setFlash');
    $Posts->Email
        ->expects($this->once())
        ->method('send')
        ->will($this->returnValue(true));

    $this->testAction('/posts/add', array(
        'data' => array(
            'Post' => array('title' => 'New Post')
        )
    ));
    $this->assertContains('/posts', $this->headers['Location']);
}

public function testAddGet() {
    $this->testAction('/posts/add', array(
        'method' => 'GET',
        'return' => 'contents'
    ));
    $this->assertRegExp('/<html/', $this->contents);
    $this->assertRegExp('/<form/', $this->view);
}
```

- 테스트 컨트롤러를 생성하고 `SessionComponent`를 mock 함 → mock에 기대값 설정 가능
- `PostsController::add()`가 index로 redirect, 메일 발송, flash 메시지 설정을 하면 통과함
- 두 번째 테스트는 add 폼을 가져올 때의 기본 점검
  - 렌더링 전체 내용으로 레이아웃 로드 확인
  - 뷰에서 form 태그 확인
- static 메서드 mock은 다른 방식으로 기대값 등록
  - 예: `AuthComponent::user()` mock

```php
public function testAdd() {
    $Posts = $this->generate('Posts', array(
        'components' => array(
            'Session',
            'Auth' => array('user')
        )
    ));
    $Posts->Auth->staticExpects($this->any())
        ->method('user')
        ->with('id')
        ->will($this->returnValue(2));
}
```

- `staticExpects`로 컴포넌트와 모델의 static 메서드를 mock 할 수 있음
- 경고: PHPUnit 4, 5에서는 `staticExpects()`가 없음
  - 대신 액션 호출 전에 `CakeSession::write('Auth.User', $user)`로 세션에 필요한 데이터를 넣음

#### JSON 응답 컨트롤러 테스트

```php
class MarkersController extends AppController {
    public $autoRender = false;
    public function index() {
        $data = $this->Marker->find('first');
        $this->response->body(json_encode($data));
    }
}
```

- `app/Test/Case/Controller/MarkersControllerTest.php`

```php
class MarkersControllerTest extends ControllerTestCase {
    public function testIndex() {
        $result = $this->testAction('/markers/index.json');
        $result = json_decode($result, true);
        $expected = array(
            'Marker' => array('id' => 1, 'lng' => 66, 'lat' => 45),
        );
        $this->assertEquals($expected, $result);
    }
}
```

### 뷰 테스트

- 대부분의 애플리케이션은 HTML 코드를 직접 테스트하지 않음
  - 깨지기 쉽고 유지보수가 어려운 테스트가 되기 쉬움
- `ControllerTestCase`에서 `return` 옵션을 'view'로 설정하면 렌더링된 뷰 내용 확인 가능
- 더 견고한 통합/뷰 테스트는 [Selenium webdriver](https://www.selenium.dev/) 같은 도구 권장

### 컴포넌트 테스트

- 예: 컨트롤러들의 페이지네이션 limit 값을 설정하는 PagematronComponent
- `app/Controller/Component/PagematronComponent.php`

```php
class PagematronComponent extends Component {
    public $Controller = null;

    public function startup(Controller $controller) {
        parent::startup($controller);
        $this->Controller = $controller;
        // Make sure the controller is using pagination
        if (!isset($this->Controller->paginate)) {
            $this->Controller->paginate = array();
        }
    }

    public function adjust($length = 'short') {
        switch ($length) {
            case 'long':
                $this->Controller->paginate['limit'] = 100;
            break;
            case 'medium':
                $this->Controller->paginate['limit'] = 50;
            break;
            default:
                $this->Controller->paginate['limit'] = 20;
            break;
        }
    }
}
```

- `adjust`가 limit 파라미터를 올바르게 설정하는지 테스트
- `app/Test/Case/Controller/Component/PagematronComponentTest.php`

```php
App::uses('Controller', 'Controller');
App::uses('CakeRequest', 'Network');
App::uses('CakeResponse', 'Network');
App::uses('ComponentCollection', 'Controller');
App::uses('PagematronComponent', 'Controller/Component');

// A fake controller to test against
class PagematronControllerTest extends Controller {
    public $paginate = null;
}

class PagematronComponentTest extends CakeTestCase {
    public $PagematronComponent = null;
    public $Controller = null;

    public function setUp() {
        parent::setUp();
        // Setup our component and fake test controller
        $Collection = new ComponentCollection();
        $this->PagematronComponent = new PagematronComponent($Collection);
        $CakeRequest = new CakeRequest();
        $CakeResponse = new CakeResponse();
        $this->Controller = new PagematronControllerTest($CakeRequest, $CakeResponse);
        $this->PagematronComponent->startup($this->Controller);
    }

    public function testAdjust() {
        // Test our adjust method with different parameter settings
        $this->PagematronComponent->adjust();
        $this->assertEquals(20, $this->Controller->paginate['limit']);

        $this->PagematronComponent->adjust('medium');
        $this->assertEquals(50, $this->Controller->paginate['limit']);

        $this->PagematronComponent->adjust('long');
        $this->assertEquals(100, $this->Controller->paginate['limit']);
    }

    public function tearDown() {
        parent::tearDown();
        // Clean up after we're done
        unset($this->PagematronComponent);
        unset($this->Controller);
    }
}
```

- 가짜 컨트롤러를 만들어 컴포넌트의 `startup()`에 전달하는 방식임

### 헬퍼 테스트

- 헬퍼 클래스에 로직이 상당히 들어가므로 테스트 커버리지가 중요함
- 예제 헬퍼: 통화 표시용 `CurrencyRendererHelper`, `usd()` 메서드 하나

```php
// app/View/Helper/CurrencyRendererHelper.php
class CurrencyRendererHelper extends AppHelper {
    public function usd($amount) {
        return 'USD ' . number_format($amount, 2, '.', ',');
    }
}
```

- 소수점 2자리, 소수 구분자 점, 천 단위 구분자 쉼표, 앞에 'USD' 접두사
- 테스트

```php
// app/Test/Case/View/Helper/CurrencyRendererHelperTest.php

App::uses('Controller', 'Controller');
App::uses('View', 'View');
App::uses('CurrencyRendererHelper', 'View/Helper');

class CurrencyRendererHelperTest extends CakeTestCase {
    public $CurrencyRenderer = null;

    // Here we instantiate our helper
    public function setUp() {
        parent::setUp();
        $Controller = new Controller();
        $View = new View($Controller);
        $this->CurrencyRenderer = new CurrencyRendererHelper($View);
    }

    // Testing the usd() function
    public function testUsd() {
        $this->assertEquals('USD 5.30', $this->CurrencyRenderer->usd(5.30));

        // We should always have 2 decimal digits
        $this->assertEquals('USD 1.00', $this->CurrencyRenderer->usd(1));
        $this->assertEquals('USD 2.05', $this->CurrencyRenderer->usd(2.05));

        // Testing the thousands separator
        $this->assertEquals(
          'USD 12,000.70',
          $this->CurrencyRenderer->usd(12000.70)
        );
    }
}
```

- 실행하면 1 pass, 4 assertions로 녹색 바가 표시됨

### 테스트 스위트 만들기

- 여러 테스트를 한 번에 실행할 때 사용, 여러 테스트 케이스로 구성됨
- `CakeTestSuite`는 파일 시스템 기반으로 스위트를 쉽게 만드는 메서드를 제공함
- 모든 모델 테스트 스위트: `app/Test/Case/AllModelTest.php`

```php
class AllModelTest extends CakeTestSuite {
    public static function suite() {
        $suite = new CakeTestSuite('All model tests');
        $suite->addTestDirectory(TESTS . 'Case/Model');
        return $suite;
    }
}
```

- `/app/Test/Case/Model/` 폴더의 모든 테스트 케이스를 묶음
- 개별 파일 추가: `$suite->addTestFile($filename);`
- 디렉터리 재귀 추가

```php
$suite->addTestDirectoryRecursive(TESTS . 'Case/Model');
```

- 애플리케이션 전체 테스트 스위트

```php
class AllTestsTest extends CakeTestSuite {
    public static function suite() {
        $suite = new CakeTestSuite('All tests');
        $suite->addTestDirectoryRecursive(TESTS . 'Case');
        return $suite;
    }
}
```

```bash
$ Console/cake test app AllTests
```

### 플러그인 테스트 작성

- 플러그인 폴더 안의 별도 디렉터리에 생성

```
/app
    /Plugin
        /Blog
            /Test
                /Case
                /Fixture
```

- 일반 테스트와 같지만 클래스 import 시 플러그인 명명 규칙을 따라야 함
  - 'Blog.BlogPost'로 import
  - 플러그인 픽스처는 `plugin.blog.blog_post` 접두사 사용

```php
App::uses('BlogPost', 'Blog.Model');

class BlogPostTest extends CakeTestCase {

    // Plugin fixtures located in /app/Plugin/Blog/Test/Fixture/
    public $fixtures = array('plugin.blog.blog_post');
    public $BlogPost;

    public function testSomething() {
        // ClassRegistry makes the model use the test database connection
        $this->BlogPost = ClassRegistry::init('Blog.BlogPost');

        // do some useful test here
        $this->assertTrue(is_object($this->BlogPost));
    }
}
```

- 앱 테스트에서 플러그인 픽스처를 쓰려면 `$fixtures`에 `plugin.pluginName.fixtureName` 형식으로 지정

### Jenkins 연동

- [Jenkins](https://jenkins-ci.org): 테스트 실행을 자동화하는 CI 서버
- 절차
  - 1\. 애플리케이션용 job을 만들고 저장소 연결
  - 2\. Jenkins 전용 테스트 DB 생성 후 *shell script step*에서 `app/Config/database.php`를 생성함 (`$test` 설정을 heredoc으로 작성)
  - 3\. 빌드마다 DB를 drop 후 재생성 → 한 빌드 실패가 다른 빌드로 번지는 연쇄 실패 방지

    ```text
    mysql -u jenkins -pcakephp_jenkins -e 'DROP DATABASE IF EXISTS jenkins_test; CREATE DATABASE jenkins_test';
    ```
  - 4\. 테스트 실행 step 추가, junit 로그와 clover 커버리지를 생성하면 결과를 그래프로 확인 가능

    ```
    app/Console/cake test app AllTests \
    --stderr \
    --log-junit junit.xml \
    --coverage-clover clover.xml
    ```
  - 5\. clover/junit 결과를 쓰면 Jenkins에도 해당 설정 필요
  - 6\. 빌드 실행 후 콘솔 출력을 보며 통과할 때까지 수정

## PHPUnit 마이그레이션 힌트

> 원문: https://book.cakephp.org/2/en/appendices/phpunit-migration-hints.html

- 1.x의 SimpleTest 기반 테스트를 2.x의 PHPUnit 3.7로 옮길 때의 차이점

### SimpleTest와의 차이

- `startCase()`, `endCase()`
  - 더 이상 지원하지 않음
  - PHPUnit static 메서드 `setupBeforeClass`, `tearDownAfterClass` 사용
- `start()`, `end()`, `before()`, `after()`
  - SimpleTest 테스트 케이스 초기화 메서드
  - `start()`, `end()`는 대체 수단 없음
  - `before()`, `after()`는 `setUp()`, `tearDown()`으로 대체
- `setUp()`, `tearDown()`
  - 과거에는 `setUp`, `tearDown`, `startTest`, `endTest`가 모두 지원되어 혼란스러웠음
  - 새 테스트 스위트에서는 `setUp`, `tearDown`만 쓰는 것을 권장
  - `startTest`, `endTest`는 아직 지원되지만 deprecated
- `getTests`
  - 더 이상 지원하지 않음, 대신 필터 사용
  - 웹 러너는 실행할 메서드를 제한하는 정규식 query string 파라미터를 받음 (예: `filter=myMethod`)
  - cake test 셸은 `--filter` 옵션 지원

### assertion 메서드

- PHPUnit과 SimpleTest의 assertion 메서드 이름이 조금씩 다름
- `CakeTestCase`가 SimpleTest 이름 호환 래퍼를 제공했으나 2.1.0에서 제거됨
  - `assertEqual` → `assertEquals`
  - `assertNotEqual` → `assertNotEquals`
  - `assertPattern` → `assertRegExp`
  - `assertIdentical` → `assertSame`
  - `assertNotIdentical` → `assertNotSame`
  - `assertNoPattern` → `assertNotRegExp`
  - `assertNoErrors` → 대체 없음
  - `expectError` → `setExpectedException`
  - `expectException` → `setExpectedException`
  - `assertReference` → `assertSame`
  - `assertIsA` → `assertType`
- 일부 메서드는 인자 순서가 다르므로 변환 시 확인 필요

### mock 기대값

- PHPUnit과 SimpleTest의 mock 객체는 크게 다르고 호환 래퍼가 없음
- [PHPUnit Mock object](https://www.phpunit.de/manual/current/en/test-doubles.html#test-doubles.mock-objects) 문서 숙지 권장
- 단순한 mock 기대값을 바꾸는 정규식 (각 쌍의 첫 줄: 찾기, 둘째 줄: 바꾸기)

```php
// expectOnce() no params
expectOnce\(([^\)]+)\);
expects(\$this->once())->method($1);

// expectOnce() with params
expectOnce\(([^,]+), array\((.+)\)\);
expects(\$this->once())->method($1)->with($2);

// expectAt()
expectAt\((\d+), (.+), array\((.+)\)\);
expects(\$this->at($1))->method($2)->with($3);

// expectNever
expectNever\(([^\)]+)\);
expects(\$this->never())->method($1);

// setReturnValue
setReturnValue\(([^,]+), (.+)\);
expects(\$this->once())->method($1)->will($this->returnValue($2));

// setReturnValueAt
setReturnValueAt((\d+), ([^,]+), (.+));
expects(\$this->at($1))->method($2)->will($this->returnValue($3));
```

### 그룹 테스트

- 그룹 테스트 제거됨
  - PHPUnit은 개별 테스트 케이스와 테스트 스위트를 조합 가능한 단위로 다룸
- 그룹 테스트는 cases 디렉터리에 두고 `PHPUnit_Framework_TestSuite`를 기반 클래스로 사용

```php
class AllJavascriptHelpersTest extends PHPUnit_Framework_TestSuite {

/**
 * Suite define the tests for this suite
 *
 * @return void
 */
    public static function suite() {
        $suite = new PHPUnit_Framework_TestSuite('JsHelper and all Engine Helpers');

        $helperTestPath = CORE_TEST_CASES . DS . 'View' . DS . 'Helper' . DS;
        $suite->addTestFile($helperTestPath . 'JsHelperTest.php');
        $suite->addTestFile($helperTestPath . 'JqueryEngineHelperTest.php');
        $suite->addTestFile($helperTestPath . 'MootoolsEngineHelperTest.php');
        $suite->addTestFile($helperTestPath . 'PrototypeEngineHelperTest.php');
        return $suite;
    }
}
```

- `TestManger`에도 그룹 테스트에 테스트를 추가하는 메서드가 없음 → PHPUnit 메서드 사용 권장

## 배포

> 원문: https://book.cakephp.org/2/en/deployment.html

- 애플리케이션 완성 후(또는 그 전에도) 배포할 때 해야 할 작업

### 보안 점검

- 외부에 공개하기 전에 누수가 없는지 확인
- Security 컴포넌트로 CSRF 공격, 폼 필드 변조 등 방어
- 데이터 검증(Data Validation), 데이터 정화(Data Sanitization)로 DB 보호 및 XSS 방어
- `webroot` 디렉터리만 공개되어 있는지 확인
- app salt, security key 같은 secret이 비공개이고 고유한지 확인

### document root 설정

- document root를 올바르게 설정하는 것은 코드 보안의 중요한 단계임
- CakePHP 애플리케이션의 document root는 `app/webroot`로 설정
  - 애플리케이션 파일과 설정 파일에 URL로 접근할 수 없게 됨
- 웹 서버별 설정은 URL Rewriting 문서 참고
- 어떤 경우든 virtual host/domain의 document root를 `app/webroot/`로 지정
  - webroot 밖의 파일이 실행될 가능성을 제거함

### core.php 수정

- 특히 `debug` 값 수정이 매우 중요함
- debug = 0으로 두면 인터넷에 노출되면 안 되는 여러 개발 기능이 꺼짐
  - `pr()`, `debug()`로 만든 디버그 메시지 비활성화
  - core CakePHP 캐시가 개발 시 10초가 아니라 기본 999일마다 flush됨
  - 에러 뷰가 덜 상세해지고 일반적인 에러 메시지를 표시함
  - 에러가 표시되지 않음
  - 예외 스택 트레이스 비활성화
- 많은 플러그인과 확장도 `debug` 값으로 동작을 바꿈
- 환경 변수로 debug 레벨을 동적으로 설정 가능
  - debug > 0 상태로 배포하는 실수 방지
  - 운영 배포 때마다 debug 레벨을 바꿀 필요가 없음
- Apache 설정에 환경 변수 지정

```
SetEnv CAKEPHP_DEBUG 2
```

- `core.php`에서 동적으로 debug 레벨 설정

```php
if (getenv('CAKEPHP_DEBUG')) {
    Configure::write('debug', 2);
} else {
    Configure::write('debug', 0);
}
```

### 애플리케이션 성능 개선

- 플러그인의 이미지, JavaScript, CSS 같은 정적 자원을 Dispatcher로 처리하는 것은 매우 비효율적임
- 운영 환경에서는 심볼릭 링크로 연결하는 것을 강력히 권장함

```
ln -s app/Plugin/YourPlugin/webroot/css/yourplugin.css app/webroot/css/yourplugin.css
```
