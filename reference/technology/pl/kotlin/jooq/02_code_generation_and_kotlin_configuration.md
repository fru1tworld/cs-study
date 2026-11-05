# 02. 코드 생성과 Kotlin 설정

- 기준 문서: jOOQ 3.21 공식 매뉴얼. 확인일: 2026-10-13.
- 수록 범위: 코드 생성의 목적, 설정 구조, Gradle 실행, KotlinGenerator, forced types 개요. 설정 예제는 Kotlin DSL 중심으로 발췌했으며 다른 언어의 중복 예제와 상세 옵션 목록은 생략했다.
- 원저작자: Data Geekery GmbH 및 jOOQ 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문과 이 번역의 라이선스: CC BY-SA 4.0. https://creativecommons.org/licenses/by-sa/4.0/

## 수록한 공식 문서

- https://www.jooq.org/doc/3.21/manual/code-generation/
- https://www.jooq.org/doc/3.21/manual/code-generation/codegen-configuration/
- https://www.jooq.org/doc/3.21/manual/code-generation/codegen-execution/codegen-gradle/
- https://www.jooq.org/doc/3.21/manual/code-generation/codegen-execution/codegen-gradle/codegen-gradle-compiler-dependency/
- https://www.jooq.org/doc/3.21/manual/code-generation/codegen-output-languages/kotlingenerator/
- https://www.jooq.org/doc/3.21/manual/code-generation/codegen-advanced/codegen-config-database/codegen-database-forced-types/

## 코드 생성이 제공하는 것

> 원문: https://www.jooq.org/doc/3.21/manual/code-generation/

코드 생성은 선택 사항이지만 jOOQ의 주요 기능 중 하나다. 생성기는 데이터베이스 스키마를 읽고 테이블, 레코드, 시퀀스, POJO, DAO, 저장 프로시저, 사용자 정의 타입 등을 코드로 만든다.

생성된 코드에는 스키마의 타입 정보가 들어 있다. IDE에서 데이터베이스 객체를 자동 완성할 수 있고, 스키마 변경으로 컬럼이 사라지면 그 컬럼을 참조하던 코드를 컴파일할 때 문제를 발견할 수 있다. 이 효과를 얻으려면 변경된 스키마를 기준으로 코드를 다시 생성해야 한다.

## 생성기와 런타임 라이브러리

> 원문: https://www.jooq.org/doc/3.21/manual/code-generation/codegen-configuration/

공식 설정 문서는 다음 세 라이브러리의 역할을 구분한다.

| 라이브러리 | 역할 |
| --- | --- |
| `jooq` | 애플리케이션에서 쿼리를 구성하고 실행하는 핵심 라이브러리 |
| `jooq-meta` | 데이터베이스 스키마를 탐색하는 빌드 도구. 스키마 크롤러로도 사용 가능 |
| `jooq-codegen` | 스키마 메타데이터를 바탕으로 코드를 생성하는 빌드 도구 |

조회 시점의 공식 예제 버전은 `3.21.9`다. 아래 버전은 그 예제에서 가져왔다.

생성기 설정은 데이터베이스 연결 정보인 `jdbc`, 생성 동작을 정하는 `generator`로 구성된다. `generator.database`는 메타데이터의 출처와 생성 대상을, `generator.target`은 출력 패키지와 디렉터리를 지정한다.

다음은 원문의 Oracle 설정에서 중복되는 주석과 선택 설정을 생략한 Kotlin DSL 발췌다. 대괄호로 표시한 값은 실제 환경에 맞게 채워야 한다.

```kotlin
configuration {
    jdbc {
        driver = "oracle.jdbc.OracleDriver"
        url = "jdbc:oracle:thin:@[your jdbc connection parameters]"
        user = "[your database user]"
        password = "[your database password]"
    }
    generator {
        database {
            name = "org.jooq.meta.oracle.OracleDatabase"
            includes = ".*"
            inputSchema = "[your database schema / owner / name]"
        }
        target {
            packageName = "org.jooq.your.packagename"
            directory = "/path/to/your/dir"
        }
    }
}
```

`database.name`은 jOOQ가 메타데이터를 읽는 구현체의 클래스 이름이다. JDBC 드라이버 클래스와는 역할이 다르다. 원문에는 PostgreSQL의 `org.jooq.meta.postgres.PostgresDatabase`, MySQL의 `org.jooq.meta.mysql.MySQLDatabase` 등 데이터베이스별 구현체가 제시되어 있다. SQL 파일을 읽는 `DDLDatabase`, XML을 읽는 `XMLDatabase` 등 다른 메타데이터 출처도 사용할 수 있다.

`includes`와 `excludes`는 Java 정규식이다. 두 규칙에 모두 해당하면 `excludes`가 우선한다. 이름의 대소문자를 구분하는지 주의하고, 대소문자를 무시해야 한다면 `(?i:expr)` 형태를 사용할 수 있다.

`inputSchema`는 메타데이터를 가져올 스키마다. `schemata` 설정과 동시에 사용할 수 없으며, 비워 두면 접근 가능한 모든 스키마를 생성 대상으로 삼는다. 여러 스키마를 생성하면 출력 패키지에 스키마 이름이 추가될 수 있다.

## Gradle에서 실행하기

> 원문: https://www.jooq.org/doc/3.21/manual/code-generation/codegen-execution/codegen-gradle/

jOOQ 3.19부터 공식 코드 생성용 Gradle 플러그인을 제공한다. 독립 실행 방식과 Gradle 방식은 같은 생성기 설정을 사용하고, Gradle 플러그인이 그 바깥에 빌드 설정을 추가한다.

다음은 원문의 Open Source Edition 예제다. `jooqCodegen("...")`은 JDBC 드라이버나 코드 생성 확장 의존성을 넣을 자리를 나타낸다.

```kotlin
plugins {
    id("org.jooq.jooq-codegen-gradle") version "3.21.9"
}

dependencies {
    jooqCodegen("...")
}

jooq {
    configuration {
        // 생성기 설정
    }
}
```

이 구성은 코드 생성 실행 하나를 전제한다. 상용·평가판은 제품과 JDK 지원 범위에 따라 플러그인 ID나 의존성 그룹이 달라진다. Maven Central에는 Open Source Edition만 배포된다. 다른 에디션은 제공된 설치 스크립트나 저장소를 사용한다.

- 제품 저장소: https://repo.jooq.org
- JDK 지원 표: https://www.jooq.org/download/support-matrix-jdk

앞의 Oracle 연결 설정과 이 Open Source Edition 플러그인 예제는 각각의 원문에서 발췌했다. 둘을 그대로 합친 Oracle용 빌드 구성은 아니다.

### 컴파일 작업과 연결하기

> 원문: https://www.jooq.org/doc/3.21/manual/code-generation/codegen-execution/codegen-gradle/codegen-gradle-compiler-dependency/

`main` 소스 세트가 있으면 생성된 코드는 그 소스 세트에 들어간다. 컴파일 전에 생성 작업이 실행되도록 컴파일 작업의 의존성을 선언한다.

```kotlin
tasks.named("compileKotlin") {
    dependsOn(tasks.named("jooqCodegen"))
}
```

Java와 Scala에서는 각각 `compileJava`, `compileScala`에 같은 의존 관계를 설정한다.

## KotlinGenerator

> 원문: https://www.jooq.org/doc/3.21/manual/code-generation/codegen-output-languages/kotlingenerator/

jOOQ는 Java 대신 Kotlin 코드를 생성할 수 있다. 생성기 설정에서 다음 클래스를 지정한다.

```kotlin
configuration {
    generator {
        name = "org.jooq.codegen.KotlinGenerator"
    }
}
```

출력 언어와 무관한 생성기 설정은 그대로 사용한다. Kotlin에만 해당하는 옵션은 `generate` 아래에서 지정한다. 다음은 원문에 제시된 기본값이다.

```kotlin
configuration {
    generator {
        generate {
            isImplicitJoinPathsAsKotlinProperties = true
            isKotlinSetterJvmNameAnnotationsOnIsPrefix = true
            isPojosAsKotlinDataClasses = true

            isKotlinNotNullPojoAttributes = false
            isKotlinNotNullRecordAttributes = false
            isKotlinNotNullInterfaceAttributes = false

            isKotlinDefaultedNullablePojoAttributes = true
            isKotlinDefaultedNullableRecordAttributes = true
        }
    }
}
```

각 옵션의 의미는 다음과 같다.

| 옵션 | 의미 |
| --- | --- |
| `implicitJoinPathsAsKotlinProperties` | 암시적 조인 경로에 메서드뿐 아니라 Kotlin 프로퍼티도 생성 |
| `kotlinSetterJvmNameAnnotationsOnIsPrefix` | `isX` 가변 프로퍼티의 JVM setter 이름에 관한 Kotlin 동작을 보정 |
| `pojosAsKotlinDataClasses` | 생성할 POJO를 Kotlin data class로 작성 |
| `kotlinNotNullPojoAttributes` | NOT NULL 컬럼에 대응하는 POJO 속성을 null 비허용 타입으로 생성 |
| `kotlinNotNullRecordAttributes` | NOT NULL 컬럼에 대응하는 Record 속성을 null 비허용 타입으로 생성 |
| `kotlinNotNullInterfaceAttributes` | NOT NULL 컬럼에 대응하는 인터페이스 속성을 null 비허용 타입으로 생성 |
| `kotlinDefaultedNullablePojoAttributes` | null 허용 POJO 속성에 기본값 생성 |
| `kotlinDefaultedNullableRecordAttributes` | null 허용 Record 속성에 기본값 생성 |

POJO를 data class로 생성하는 방식과 POJO 자체를 생성할지 여부는 서로 다른 설정이다. 위 옵션은 KotlinGenerator의 출력 방식에 관한 것이다.

### NOT NULL과 Kotlin의 null 비허용 타입

테이블 정의의 `NOT NULL`만 보고 모든 사용 위치에서 값이 null이 아니라고 판단할 수는 없다. 예를 들어 `LEFT JOIN` 결과에서는 원래 NOT NULL이었던 컬럼도 null이 될 수 있다.

또한 `DEFAULT`나 `IDENTITY` 표현식이 있는 컬럼은 쓰기 시점에 값을 생략할 수 있다. 원문은 이를 쓰기 시 null을 허용하는 경우(nullable-on-write)로 설명한다. jOOQ는 이런 컬럼을 NOT NULL 제약이 있어도 null 허용 타입으로 생성한다.

## Forced types

> 원문: https://www.jooq.org/doc/3.21/manual/code-generation/codegen-advanced/codegen-config-database/codegen-database-forced-types/

생성기는 컬럼, 속성, 파라미터의 타입을 다음 세 방식으로 바꿀 수 있다.

1. 데이터 타입 다시 쓰기 기능으로 다른 데이터 타입을 사용한다.
2. `org.jooq.Converter`를 사용해 사용자 타입으로 변환한다.
3. `org.jooq.Binding`을 사용해 사용자 타입과 데이터베이스 사이의 바인딩을 정의한다.

이 설정을 묶어 forced types라고 부른다. 이 절은 목적과 선택지를 다루며, 매칭 규칙과 각 변환기의 상세 설정은 원문의 하위 절을 참고한다.
