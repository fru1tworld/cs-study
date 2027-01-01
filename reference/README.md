# reference 목차

<details>
<summary><h2>article</h2></summary>

- [jOOQ 블로그 번역 목록](./article/index.md)
- [모던 프로그래밍 리딩 리스트](./article/modern-programming-reading-list.md)
- [왜 async Rust인가? (Why async Rust?)](./article/why-async-rust.md)
- <details><summary><b>confluent</b></summary>

  - <details><summary><b>apache_kafka</b></summary>

    - [Apache Kafka에서 클러스터 리밸런싱의 숨겨진 비용](./article/confluent/apache_kafka/1_cost_and_efficiency.md#apache-kafka에서-클러스터-리밸런싱의-숨겨진-비용)
    - [Apache Kafka 마이그레이션의 진정한 비용](./article/confluent/apache_kafka/1_cost_and_efficiency.md#apache-kafka-마이그레이션의-진정한-비용)
    - [Apache Kafka 모니터링은 당신이 생각하는 것보다 더 많은 비용을 초래하고 있다](./article/confluent/apache_kafka/1_cost_and_efficiency.md#apache-kafka-모니터링은-당신이-생각하는-것보다-더-많은-비용을-초래하고-있다)
    - [Apache Kafka 스키마 관리가 생각보다 더 많은 비용을 초래하는 이유](./article/confluent/apache_kafka/1_cost_and_efficiency.md#apache-kafka-스키마-관리가-생각보다-더-많은-비용을-초래하는-이유)
    - [실시간 데이터 스트리밍의 진정한 비용](./article/confluent/apache_kafka/1_cost_and_efficiency.md#실시간-데이터-스트리밍의-진정한-비용)
    - [커스텀 Kafka Connector를 구축하는 방법](./article/confluent/apache_kafka/2_clients_and_connectors.md#커스텀-kafka-connector를-구축하는-방법)
    - [단순 파이프에서 스마트 데이터 플레인으로: Apache Kafka 헤더에 스키마 ID 도입](./article/confluent/apache_kafka/3_queue_semantics_and_governance.md#단순-파이프에서-스마트-데이터-플레인으로-apache-kafka-헤더에-스키마-id-도입)
    - [Apache Kafka 재해 복구 및 고가용성 검증을 위한 모범 사례](./article/confluent/apache_kafka/4_operations_and_reliability.md#apache-kafka-재해-복구-및-고가용성-검증을-위한-모범-사례)
    - [Tier-1 투자은행의 초저지연 트레이딩 시스템을 Apache Kafka로 설계하기](./article/confluent/apache_kafka/4_operations_and_reliability.md#tier-1-투자은행의-초저지연-트레이딩-시스템을-apache-kafka로-설계하기)
    - [실시간 금융 사기 탐지와 대응](./article/confluent/apache_kafka/5_platform_and_ai.md#실시간-금융-사기-탐지와-대응)

    </details>

  </details>
- [TLA+ 멘탈 모델 (TLA+ mental models)](./article/formal-methods/tla-mental-models.md)
- <details><summary><b>fp</b></summary>

  - [함수형 프로그래밍 / 타입 주도 설계 (fp)](./article/fp/README.md)
  - [람다 대수 입문 (A Tutorial Introduction to the Lambda Calculus)](./article/fp/a-tutorial-introduction-to-the-lambda-calculus.md)
  - [불가능한 상태를 표현 불가능하게 만들어라 (Make Illegal States Unrepresentable)](./article/fp/make-illegal-states-unrepresentable.md)
  - [검증하지 말고 파싱하라 (Parse, don't validate)](./article/fp/parse-dont-validate.md)
  - [Rust의 타입스테이트 패턴 (The Typestate Pattern in Rust)](./article/fp/the-typestate-pattern-in-rust.md)

  </details>
- <details><summary><b>jepsen</b></summary>

  - [Jepsen 분산 시스템 분석 모음](./article/jepsen/README.md)
  - <details><summary><b>analyses</b></summary>

    - [Aerospike 3.99.0.3 Jepsen 분석](./article/jepsen/analyses/aerospike-bufstream.md#aerospike-39903-jepsen-분석)
    - [Amazon RDS for PostgreSQL 17.4 Jepsen 분석](./article/jepsen/analyses/aerospike-bufstream.md#amazon-rds-for-postgresql-174-jepsen-분석)
    - [Jepsen 분석: Bufstream 0.1.0](./article/jepsen/analyses/aerospike-bufstream.md#jepsen-분석-bufstream-010)
    - [Jepsen 분석: Capela dda5892](./article/jepsen/analyses/capela-datomic.md#jepsen-분석-capela-dda5892)
    - [CockroachDB beta-20160829 Jepsen 분석](./article/jepsen/analyses/capela-datomic.md#cockroachdb-beta-20160829-jepsen-분석)
    - [Jepsen 분석: Datomic Pro 1.0.7075](./article/jepsen/analyses/capela-datomic.md#jepsen-분석-datomic-pro-107075)
    - [Dgraph 1.1.1 Jepsen 분석](./article/jepsen/analyses/dgraph-faunadb.md#dgraph-111-jepsen-분석)
    - [etcd 3.4.3 Jepsen 분석](./article/jepsen/analyses/dgraph-faunadb.md#etcd-343-jepsen-분석)
    - [FaunaDB 2.5.4 Jepsen 분석](./article/jepsen/analyses/dgraph-faunadb.md#faunadb-254-jepsen-분석)
    - [Hazelcast 3.8.3 Jepsen 분석](./article/jepsen/analyses/hazelcast-mongodb.md#hazelcast-383-jepsen-분석)
    - [jetcd 0.8.2 Jepsen 분석](./article/jepsen/analyses/hazelcast-mongodb.md#jetcd-082-jepsen-분석)
    - [MongoDB 3.4.0-rc3 Jepsen 분석](./article/jepsen/analyses/hazelcast-mongodb.md#mongodb-340-rc3-jepsen-분석)
    - [MongoDB 3.6.4 Jepsen 분석](./article/jepsen/analyses/mongodb-mysql.md#mongodb-364-jepsen-분석)
    - [MongoDB 4.2.6 Jepsen 분석](./article/jepsen/analyses/mongodb-mysql.md#mongodb-426-jepsen-분석)
    - [MySQL 8.0.34 Jepsen 분석](./article/jepsen/analyses/mongodb-mysql.md#mysql-8034-jepsen-분석)
    - [NATS 2.12.1 Jepsen 분석](./article/jepsen/analyses/nats-radix.md#nats-2121-jepsen-분석)
    - [PostgreSQL 12.3 Jepsen 분석](./article/jepsen/analyses/nats-radix.md#postgresql-123-jepsen-분석)
    - [Radix DLT 1.0-beta.35.1 Jepsen 분석](./article/jepsen/analyses/nats-radix.md#radix-dlt-10-beta351-jepsen-분석)
    - [RavenDB 6.0.2 Jepsen 분석](./article/jepsen/analyses/ravendb-redpanda.md#ravendb-602-jepsen-분석)
    - [Redis-Raft 1b3fbf6 Jepsen 분석](./article/jepsen/analyses/ravendb-redpanda.md#redis-raft-1b3fbf6-jepsen-분석)
    - [Redpanda 21.10.1 Jepsen 분석](./article/jepsen/analyses/ravendb-redpanda.md#redpanda-21101-jepsen-분석)
    - [Scylla 4.2-rc3 Jepsen 분석](./article/jepsen/analyses/scylla-tidb.md#scylla-42-rc3-jepsen-분석)
    - [Tendermint 0.10.2 Jepsen 분석](./article/jepsen/analyses/scylla-tidb.md#tendermint-0102-jepsen-분석)
    - [TiDB 2.1.7 Jepsen 분석](./article/jepsen/analyses/scylla-tidb.md#tidb-217-jepsen-분석)
    - [Jepsen 분석: TigerBeetle 0.16.11](./article/jepsen/analyses/tigerbeetle-yugabyte.md#jepsen-분석-tigerbeetle-01611)
    - [VoltDB 6.3 Jepsen 분석](./article/jepsen/analyses/tigerbeetle-yugabyte.md#voltdb-63-jepsen-분석)
    - [YugaByte DB 1.3.1 Jepsen 분석](./article/jepsen/analyses/tigerbeetle-yugabyte.md#yugabyte-db-131-jepsen-분석)

    </details>
  - <details><summary><b>blog</b></summary>

    - [ElasticSearch 발산 문제](./article/jepsen/blog/2016-2018.md#elasticsearch-발산-문제)
    - [MongoDB 3.4.0-rc3](./article/jepsen/blog/2016-2018.md#mongodb-340-rc3)
    - [CockroachDB beta-20160829](./article/jepsen/blog/2016-2018.md#cockroachdb-beta-20160829)
    - [Tendermint 0.10.2](./article/jepsen/blog/2016-2018.md#tendermint-0102)
    - [Hazelcast 3.8.3](./article/jepsen/blog/2016-2018.md#hazelcast-383)
    - [Aerospike 3.99.0.3](./article/jepsen/blog/2016-2018.md#aerospike-39903)
    - [Dgraph 1.0.2](./article/jepsen/blog/2016-2018.md#dgraph-102)
    - [MongoDB 3.6.4](./article/jepsen/blog/2016-2018.md#mongodb-364)
    - [FaunaDB 2.5.4](./article/jepsen/blog/2019-2020.md#faunadb-254)
    - [YugaByte DB 1.1.9](./article/jepsen/blog/2019-2020.md#yugabyte-db-119)
    - [TiDB 2.1.7](./article/jepsen/blog/2019-2020.md#tidb-217)
    - [YugaByte DB 1.3.1](./article/jepsen/blog/2019-2020.md#yugabyte-db-131)
    - [etcd 3.4.3](./article/jepsen/blog/2019-2020.md#etcd-343)
    - [Dgraph 1.1.1](./article/jepsen/blog/2019-2020.md#dgraph-111)
    - [MongoDB 4.2.6](./article/jepsen/blog/2019-2020.md#mongodb-426)
    - [PostgreSQL 12.3](./article/jepsen/blog/2019-2020.md#postgresql-123)
    - [Redis-Raft 1b3fbf6](./article/jepsen/blog/2019-2020.md#redis-raft-1b3fbf6)
    - [Scylla 4.2-rc3](./article/jepsen/blog/2019-2020.md#scylla-42-rc3)
    - [Radix DLT 1.0-beta.35.1](./article/jepsen/blog/2022-2023.md#radix-dlt-10-beta351)
    - [Redpanda 21.10.1](./article/jepsen/blog/2022-2023.md#redpanda-21101)
    - [MySQL 8.0.34](./article/jepsen/blog/2022-2023.md#mysql-8034)
    - [RavenDB 6.0.2](./article/jepsen/blog/2024.md#ravendb-602)
    - [Datomic Pro 1.0.7075](./article/jepsen/blog/2024.md#datomic-pro-107075)
    - [jetcd 0.8.2](./article/jepsen/blog/2024.md#jetcd-082)
    - [MariaDB 스냅샷 격리](./article/jepsen/blog/2024.md#mariadb-스냅샷-격리)
    - [Bufstream 0.1.0](./article/jepsen/blog/2024.md#bufstream-010)
    - [Amazon RDS for PostgreSQL 17.4](./article/jepsen/blog/2025.md#amazon-rds-for-postgresql-174)
    - [TigerBeetle 0.16.11](./article/jepsen/blog/2025.md#tigerbeetle-01611)
    - [Capela dda5892](./article/jepsen/blog/2025.md#capela-dda5892)
    - [NATS 2.12.1](./article/jepsen/blog/2025.md#nats-2121)

    </details>
  - <details><summary><b>consistency</b></summary>

    - [의존성 (Dependencies)](./article/jepsen/consistency/consistency-dependencies.md)
    - [일관성 모델(Consistency Models)](./article/jepsen/consistency/consistency-models.md)
    - [현상(Phenomena)](./article/jepsen/consistency/consistency-phenomena.md)
    - [일관성 (Consistency)](./article/jepsen/consistency/consistency.md)

    </details>

  </details>
- <details><summary><b>modern-programming</b></summary>

  - [파싱하라, 검증하지 말라](./article/modern-programming/001-009.md#파싱하라-검증하지-말라)
  - [이름은 타입 안전성이 아니다](./article/modern-programming/001-009.md#이름은-타입-안전성이-아니다)
  - [아니요, 동적 타입 시스템이 본질적으로 더 개방적인 것은 아니다](./article/modern-programming/001-009.md#아니요-동적-타입-시스템이-본질적으로-더-개방적인-것은-아니다)
  - [불리언 실명](./article/modern-programming/001-009.md#불리언-실명)
  - [철도 지향 프로그래밍 (Railway Oriented Programming)](./article/modern-programming/001-009.md#철도-지향-프로그래밍-railway-oriented-programming)
  - [타입으로 설계하기 (Designing with Types) 시리즈 정리](./article/modern-programming/001-009.md#타입으로-설계하기-designing-with-types-시리즈-정리)
  - [프로퍼티 기반 테스팅 입문](./article/modern-programming/001-009.md#프로퍼티-기반-테스팅-입문)
  - [거북이를 바라보는 열세 가지 방법](./article/modern-programming/001-009.md#거북이를-바라보는-열세-가지-방법)
  - [Effective ML 다시 보기](./article/modern-programming/001-009.md#effective-ml-다시-보기)
  - [배중률의 저주](./article/modern-programming/010-014.md#배중률의-저주)
  - [함수형 프로그래밍이 중요한 이유](./article/modern-programming/010-014.md#함수형-프로그래밍이-중요한-이유)
  - [타르 웅덩이에서 벗어나기 (Out of the Tar Pit)](./article/modern-programming/010-014.md#타르-웅덩이에서-벗어나기-out-of-the-tar-pit)
  - [타르 웅덩이에서 벗어나기 (Out of the Tar Pit) — Part 2](./article/modern-programming/010-014.md#타르-웅덩이에서-벗어나기-out-of-the-tar-pit--part-2)
  - [타르 웅덩이에서 벗어나기 (Out of the Tar Pit) — Part 3](./article/modern-programming/010-014.md#타르-웅덩이에서-벗어나기-out-of-the-tar-pit--part-3)
  - [타르 웅덩이에서 벗어나기 (Out of the Tar Pit) — Part 4](./article/modern-programming/010-014.md#타르-웅덩이에서-벗어나기-out-of-the-tar-pit--part-4)
  - [함수형 프로그래밍을 위한 모나드](./article/modern-programming/010-014.md#함수형-프로그래밍을-위한-모나드)
  - [Typeclassopedia (1/3): Functor, Applicative, Monad](./article/modern-programming/010-014.md#typeclassopedia-13-functor-applicative-monad)
  - [Typeclassopedia (2/3): MonadFail부터 Traversable까지](./article/modern-programming/010-014.md#typeclassopedia-23-monadfail부터-traversable까지)
  - [Typeclassopedia (3/3): Bifunctor, Category, Arrow, Comonad](./article/modern-programming/014-022.md#typeclassopedia-33-bifunctor-category-arrow-comonad)
  - [전략적 Scala 스타일: 최소 권한의 원칙](./article/modern-programming/014-022.md#전략적-scala-스타일-최소-권한의-원칙)
  - [전략적 Scala 스타일: 실용적 타입 안전성](./article/modern-programming/014-022.md#전략적-scala-스타일-실용적-타입-안전성)
  - [전략적 Scala 스타일: 데이터 타입 설계](./article/modern-programming/014-022.md#전략적-scala-스타일-데이터-타입-설계)
  - [Cats Effect: 개념](./article/modern-programming/014-022.md#cats-effect-개념)
  - [구조적 동시성 (정리 노트)](./article/modern-programming/014-022.md#구조적-동시성-정리-노트)
  - [스레드 블로킹과 코루틴 일시 중단 (정리 노트)](./article/modern-programming/014-022.md#스레드-블로킹과-코루틴-일시-중단-정리-노트)
  - [명시적 동시성 (정리 노트)](./article/modern-programming/014-022.md#명시적-동시성-정리-노트)
  - [Kotlin 코루틴 (KEEP 설계 문서)](./article/modern-programming/014-022.md#kotlin-코루틴-keep-설계-문서)
  - [Kotlin 코루틴 (KEEP 설계 문서) — Part 2](./article/modern-programming/022-030.md#kotlin-코루틴-keep-설계-문서--part-2)
  - [Kotlin 관용구(Idioms)](./article/modern-programming/022-030.md#kotlin-관용구idioms)
  - [Kotlin 코딩 컨벤션](./article/modern-programming/022-030.md#kotlin-코딩-컨벤션)
  - [구조적 동시성에 관한 노트, 혹은: go 문의 해로움](./article/modern-programming/022-030.md#구조적-동시성에-관한-노트-혹은-go-문의-해로움)
  - [당신의 함수는 무슨 색인가?](./article/modern-programming/022-030.md#당신의-함수는-무슨-색인가)
  - [스레드는 없다](./article/modern-programming/022-030.md#스레드는-없다)
  - [스레드의 문제점](./article/modern-programming/022-030.md#스레드의-문제점)
  - [JSR-133 (Java 메모리 모델) FAQ](./article/modern-programming/022-030.md#jsr-133-java-메모리-모델-faq)
  - [락프리 프로그래밍 입문](./article/modern-programming/022-030.md#락프리-프로그래밍-입문)
  - [메모리 배리어는 소스 컨트롤 작업과 같다](./article/modern-programming/031-037.md#메모리-배리어는-소스-컨트롤-작업과-같다)
  - [젊은 피를 위한 분산 시스템 노트](./article/modern-programming/031-037.md#젊은-피를-위한-분산-시스템-노트)
  - [로그: 모든 소프트웨어 엔지니어가 알아야 할 실시간 데이터의 통합 추상화 (part 1)](./article/modern-programming/031-037.md#로그-모든-소프트웨어-엔지니어가-알아야-할-실시간-데이터의-통합-추상화-part-1)
  - [로그: 모든 소프트웨어 엔지니어가 알아야 할 실시간 데이터의 통합 추상화 (part 2)](./article/modern-programming/031-037.md#로그-모든-소프트웨어-엔지니어가-알아야-할-실시간-데이터의-통합-추상화-part-2)
  - [로그: 모든 소프트웨어 엔지니어가 알아야 할 실시간 데이터의 통합 추상화 (part 3)](./article/modern-programming/031-037.md#로그-모든-소프트웨어-엔지니어가-알아야-할-실시간-데이터의-통합-추상화-part-3)
  - [로그: 모든 소프트웨어 엔지니어가 알아야 할 실시간 데이터의 통합 추상화 (part 4)](./article/modern-programming/031-037.md#로그-모든-소프트웨어-엔지니어가-알아야-할-실시간-데이터의-통합-추상화-part-4)
  - [분산 트랜잭션 너머의 삶](./article/modern-programming/031-037.md#분산-트랜잭션-너머의-삶)
  - [파티션 감내는 희생할 수 없다](./article/modern-programming/031-037.md#파티션-감내는-희생할-수-없다)
  - [Jepsen: 일관성 모델](./article/modern-programming/031-037.md#jepsen-일관성-모델)
  - [일관성 모델 (Consistency Models)](./article/modern-programming/031-037.md#일관성-모델-consistency-models)
  - [분산 시스템 입문 (Jepsen 강의 노트 정리)](./article/modern-programming/038-047.md#분산-시스템-입문-jepsen-강의-노트-정리)
  - [이해 가능한 합의 알고리즘을 찾아서 (확장판)](./article/modern-programming/038-047.md#이해-가능한-합의-알고리즘을-찾아서-확장판)
  - [이해 가능한 합의 알고리즘을 찾아서 (확장판) — Part 2](./article/modern-programming/038-047.md#이해-가능한-합의-알고리즘을-찾아서-확장판--part-2)
  - [분산 컴퓨팅의 오류들](./article/modern-programming/038-047.md#분산-컴퓨팅의-오류들)
  - [타임아웃, 재시도, 그리고 지터를 더한 백오프](./article/modern-programming/038-047.md#타임아웃-재시도-그리고-지터를-더한-백오프)
  - [분산 시스템에서 폴백 피하기](./article/modern-programming/038-047.md#분산-시스템에서-폴백-피하기)
  - [지수 백오프와 지터](./article/modern-programming/038-047.md#지수-백오프와-지터)
  - [OCC 소개](./article/modern-programming/038-047.md#occ-소개)
  - [백오프 추가하기](./article/modern-programming/038-047.md#백오프-추가하기)
  - [지터 추가하기](./article/modern-programming/038-047.md#지터-추가하기)
  - [잘못된 추상화](./article/modern-programming/038-047.md#잘못된-추상화)
  - [확장하기 쉬운 코드가 아니라 삭제하기 쉬운 코드를 쓰라](./article/modern-programming/038-047.md#확장하기-쉬운-코드가-아니라-삭제하기-쉬운-코드를-쓰라)
  - [클린 코드여, 안녕](./article/modern-programming/048-055.md#클린-코드여-안녕)
  - [새는 추상화의 법칙](./article/modern-programming/048-055.md#새는-추상화의-법칙)
  - [절대 해서는 안 되는 일, 1부](./article/modern-programming/048-055.md#절대-해서는-안-되는-일-1부)
  - [빅 볼 오브 머드 (Big Ball of Mud)](./article/modern-programming/048-055.md#빅-볼-오브-머드-big-ball-of-mud)
  - [빅 볼 오브 머드 (Big Ball of Mud) — 2부](./article/modern-programming/048-055.md#빅-볼-오브-머드-big-ball-of-mud--2부)
  - [Worse is Better의 부상](./article/modern-programming/048-055.md#worse-is-better의-부상)
  - [이론 구축으로서의 프로그래밍](./article/modern-programming/048-055.md#이론-구축으로서의-프로그래밍)
  - [시스템을 모듈로 분해할 때 사용할 기준](./article/modern-programming/048-055.md#시스템을-모듈로-분해할-때-사용할-기준)
  - [시맨틱 압축 (Semantic Compression)](./article/modern-programming/048-055.md#시맨틱-압축-semantic-compression)
  - [존 카맥의 인라인 코드론 (John Carmack on Inlined Code)](./article/modern-programming/056-062.md#존-카맥의-인라인-코드론-john-carmack-on-inlined-code)
  - [하이럼의 법칙](./article/modern-programming/056-062.md#하이럼의-법칙)
  - [인지 부하가 진짜 중요하다 (Cognitive Load is what matters)](./article/modern-programming/056-062.md#인지-부하가-진짜-중요하다-cognitive-load-is-what-matters)
  - [시스템 설계가 세상을 설명한다: 1권](./article/modern-programming/056-062.md#시스템-설계가-세상을-설명한다-1권)
  - [모든 프로그래머가 알아야 할 지연 시간 수치](./article/modern-programming/056-062.md#모든-프로그래머가-알아야-할-지연-시간-수치)
  - [모든 프로그래머가 메모리에 대해 알아야 할 것 — Part 1: 서론과 하드웨어 구조 (1~2장)](./article/modern-programming/056-062.md#모든-프로그래머가-메모리에-대해-알아야-할-것--part-1-서론과-하드웨어-구조-12장)
  - [모든 프로그래머가 메모리에 대해 알아야 할 것 — Part 2: CPU 캐시 (3장)](./article/modern-programming/056-062.md#모든-프로그래머가-메모리에-대해-알아야-할-것--part-2-cpu-캐시-3장)
  - [모든 프로그래머가 메모리에 대해 알아야 할 것 — Part 3: 가상 메모리와 NUMA (4~5장)](./article/modern-programming/056-062.md#모든-프로그래머가-메모리에-대해-알아야-할-것--part-3-가상-메모리와-numa-45장)
  - [모든 프로그래머가 메모리에 대해 알아야 할 것 — Part 4: 프로그래머가 할 수 있는 일 (6장)](./article/modern-programming/056-062.md#모든-프로그래머가-메모리에-대해-알아야-할-것--part-4-프로그래머가-할-수-있는-일-6장)
  - [모든 프로그래머가 메모리에 대해 알아야 할 것 — Part 5: 성능 도구, 미래 기술, 부록 개요 (7~8장 + 부록)](./article/modern-programming/062-065.md#모든-프로그래머가-메모리에-대해-알아야-할-것--part-5-성능-도구-미래-기술-부록-개요-78장--부록)
  - [USE 메서드](./article/modern-programming/062-065.md#use-메서드)
  - [플레임 그래프(Flame Graphs)](./article/modern-programming/062-065.md#플레임-그래프flame-graphs)
  - [Napkin Math](./article/modern-programming/062-065.md#napkin-math)

  </details>
- <details><summary><b>rockthejvm-scala3</b></summary>

  - [Rock the JVM - Scala 3 Articles](./article/rockthejvm-scala3/README.md)
  - [Scala 3의 enum](./article/rockthejvm-scala3/01-03.md#scala-3의-enum)
  - [Scala 3: Given과 Using 절](./article/rockthejvm-scala3/01-03.md#scala-3-given과-using-절)
  - [Scala 3: Extension Methods 빠르게 알아보기](./article/rockthejvm-scala3/01-03.md#scala-3-extension-methods-빠르게-알아보기)
  - [Scala 3: Given과 Implicit의 상호 운용](./article/rockthejvm-scala3/04-06.md#scala-3-given과-implicit의-상호-운용)
  - [Scala 3: Given vs Implicit 빠르게 비교하기](./article/rockthejvm-scala3/04-06.md#scala-3-given-vs-implicit-빠르게-비교하기)
  - [Scala 3: 들여쓰기 빠르게 살펴보기](./article/rockthejvm-scala3/04-06.md#scala-3-들여쓰기-빠르게-살펴보기)
  - [Scala 3: Trait 빠르게 알아보기](./article/rockthejvm-scala3/07-09.md#scala-3-trait-빠르게-알아보기)
  - [Scala 3: 새로운 타입](./article/rockthejvm-scala3/07-09.md#scala-3-새로운-타입)
  - [Scala 3: Opaque Type 빠르게 알아보기](./article/rockthejvm-scala3/07-09.md#scala-3-opaque-type-빠르게-알아보기)
  - [Scala 3: Match Types 빠르게 알아보기](./article/rockthejvm-scala3/10-12.md#scala-3-match-types-빠르게-알아보기)
  - [Scala 3의 Type Lambda](./article/rockthejvm-scala3/10-12.md#scala-3의-type-lambda)
  - [Scala 3: Anti-Given 빠르게 알아보기](./article/rockthejvm-scala3/10-12.md#scala-3-anti-given-빠르게-알아보기)
  - [Scala 3 Inline 해설](./article/rockthejvm-scala3/13-15.md#scala-3-inline-해설)
  - [Scala 3: 타입 레벨 프로그래밍](./article/rockthejvm-scala3/13-15.md#scala-3-타입-레벨-프로그래밍)
  - [Scala 3: 일반 타입 프로젝션](./article/rockthejvm-scala3/13-15.md#scala-3-일반-타입-프로젝션)
  - [Scala 3: 경로 의존 타입과 타입 프로젝션 완벽 정리](./article/rockthejvm-scala3/16-18.md#scala-3-경로-의존-타입과-타입-프로젝션-완벽-정리)
  - [Scala 3: 컴파일 타임 데이터 계약](./article/rockthejvm-scala3/16-18.md#scala-3-컴파일-타임-데이터-계약)
  - [Scala 3 매크로 가이드](./article/rockthejvm-scala3/16-18.md#scala-3-매크로-가이드)
  - [Scala 3의 컴파일 타임 데이터 계약](./article/rockthejvm-scala3/19-21.md#scala-3의-컴파일-타임-데이터-계약)
  - [Typelevel 스택으로 풀스택 Scala 3 애플리케이션 만들기](./article/rockthejvm-scala3/19-21.md#typelevel-스택으로-풀스택-scala-3-애플리케이션-만들기)
  - [Scala 3의 타입 레벨 프로그래밍: Part 1 - 타입 비교](./article/rockthejvm-scala3/19-21.md#scala-3의-타입-레벨-프로그래밍-part-1---타입-비교)
  - [Scala 3 타입 수준 프로그래밍: Part 2 - 타입으로 구현하는 퀵소트](./article/rockthejvm-scala3/22-22.md#scala-3-타입-수준-프로그래밍-part-2---타입으로-구현하는-퀵소트)

  </details>
- <details><summary><b>tailscale</b></summary>

  - [Aperture의 신원 기반 API 키 관리와 도구 호출 권한 평가](./article/tailscale/001-010.md#aperture의-신원-기반-api-키-관리와-도구-호출-권한-평가)
  - [Tailscale로 10Gb/s 돌파: Linux에서의 성능 향상](./article/tailscale/001-010.md#tailscale로-10gbs-돌파-linux에서의-성능-향상)
  - [모듈, 모놀리스, 마이크로서비스: 시스템 설계 관점](./article/tailscale/001-010.md#모듈-모놀리스-마이크로서비스-시스템-설계-관점)
  - [미래에 살기, 숫자로 보다](./article/tailscale/001-010.md#미래에-살기-숫자로-보다)
  - [Tailscale과 Mullvad의 역할 분리와 출구 노드의 트래픽 경로](./article/tailscale/011-020.md#tailscale과-mullvad의-역할-분리와-출구-노드의-트래픽-경로)
  - [추적과 프로파일링을 피하기 위한 자체 메타검색 엔진 호스팅](./article/tailscale/011-020.md#추적과-프로파일링을-피하기-위한-자체-메타검색-엔진-호스팅)
  - [Caddy를 사용하여 Tailscale HTTPS 인증서 관리하기](./article/tailscale/011-020.md#caddy를-사용하여-tailscale-https-인증서-관리하기)
  - [Terraform으로 Tailscale 리소스 관리하기](./article/tailscale/011-020.md#terraform으로-tailscale-리소스-관리하기)
  - [Tailscale과 Indent를 활용한 프로덕션 환경의 고객 데이터 보안](./article/tailscale/011-020.md#tailscale과-indent를-활용한-프로덕션-환경의-고객-데이터-보안)
  - [DevOps를 위한 Tailscale: Sym을 통한 Tailscale 리소스 온디맨드 접근](./article/tailscale/021-030.md#devops를-위한-tailscale-sym을-통한-tailscale-리소스-온디맨드-접근)
  - [새로운 인터넷(The New Internet)](./article/tailscale/021-030.md#새로운-인터넷the-new-internet)
  - [서브넷 라우터: 어떻게 작동하나요?](./article/tailscale/031-040.md#서브넷-라우터-어떻게-작동하나요)
  - [RBAC의 본래 의도대로](./article/tailscale/031-040.md#rbac의-본래-의도대로)
  - [Kubernetes, 직접 연결, 그리고 당신](./article/tailscale/031-040.md#kubernetes-직접-연결-그리고-당신)
  - [다크 모드의 심장부: 완료되었지만, 여전히 진행 중](./article/tailscale/041-050.md#다크-모드의-심장부-완료되었지만-여전히-진행-중)
  - [읽기 전용 SteamOS에서 systemd로 네트워크 서비스 실행하기](./article/tailscale/051-060.md#읽기-전용-steamos에서-systemd로-네트워크-서비스-실행하기)
  - [Tailscale 없이 Tailscale 사용하기](./article/tailscale/051-060.md#tailscale-없이-tailscale-사용하기)
  - [사설망으로 서버에 연결할 때와 HTTPS로 외부에 공개할 때의 차이](./article/tailscale/061-070.md#사설망으로-서버에-연결할-때와-https로-외부에-공개할-때의-차이)
  - [잦은 재인증은 보안을 강화하지 않습니다](./article/tailscale/061-070.md#잦은-재인증은-보안을-강화하지-않습니다)
  - [영원히 하위 호환되는 소프트웨어](./article/tailscale/071-080.md#영원히-하위-호환되는-소프트웨어)

  </details>

</details>

<details>
<summary><h2>math</h2></summary>

- <details><summary><b>basic-math</b></summary>

  - [Software Foundations 수학 사전 지식 로드맵](./math/basic-math/1_learning_roadmap.md)
  - [명제와 수학 표기](./math/basic-math/2_propositions_and_notation.md)
  - [기본 증명 기법](./math/basic-math/3_proof_techniques.md)
  - [집합, 함수, 관계](./math/basic-math/4_sets_functions_and_relations.md)
  - [귀납적 정의와 재귀](./math/basic-math/5_induction_and_recursion.md)
  - [구성적 논리](./math/basic-math/6_constructive_logic.md)
  - [프로그래밍 언어 의미론과 추론 규칙](./math/basic-math/7_semantics_and_inference_rules.md)
  - [람다 계산법과 타입](./math/basic-math/8_lambda_calculus_and_types.md)
  - [프로그램 논리와 불변식](./math/basic-math/9_program_logic_and_invariants.md)

  </details>
- <details><summary><b>napkin</b></summary>

  - [무한히 큰 냅킨](./math/napkin/README.md)
  - [전체 목차](./math/napkin/contents.html)
  - [독자에게 드리는 조언](./math/napkin/advice-for-the-reader.html)
  - [0장 각 부의 매력](./math/napkin/sales-pitches.html)
  - [1장 군](./math/napkin/groups.html)
  - [2장 거리 공간](./math/napkin/metric-spaces.html)

  </details>

</details>

<details>
<summary><h2>software-foundation</h2></summary>

- [Logical Foundations](./software-foundation/SoftwareFoundation/01_LF.lean)
- [Programming Language Foundations](./software-foundation/SoftwareFoundation/02_PLF.lean)
- [Verified Functional Algorithms](./software-foundation/SoftwareFoundation/03_VFA.lean)
- [QuickChick](./software-foundation/SoftwareFoundation/04_QC.lean)
- [Verifiable C](./software-foundation/SoftwareFoundation/05_VC.lean)
- [Separation Logic Foundations](./software-foundation/SoftwareFoundation/06_SLF.lean)
- [Security Foundations](./software-foundation/SoftwareFoundation/07_SECF.lean)

</details>

<details>
<summary><h2>standard</h2></summary>

- <details><summary><b>ansi-sql</b></summary>

  - [ANSI SQL-86과 SQL-89](./standard/ansi-sql/1_sql_86_89.md)
  - [SQL-92 (SQL2)](./standard/ansi-sql/2_sql_92.md)
  - [SQL:1999 (SQL3)](./standard/ansi-sql/3_sql_1999.md)
  - [SQL:2003과 SQL:2006](./standard/ansi-sql/4_sql_2003_2006.md)
  - [SQL:2008과 SQL:2011](./standard/ansi-sql/5_sql_2008_2011.md)
  - [SQL:2016과 SQL:2023](./standard/ansi-sql/6_sql_2016_2023.md)

  </details>
- [AsyncAPI Specification 상세 정리](./standard/asyncapi-specification/README.md)
- [GraphQL Spec 상세 정리](./standard/graphql-spec/README.md)
- [gRPC / Protocol Buffers](./standard/grpc-protocol-buffers/README.md)
- [ISO 8601 - 날짜와 시간의 국제 표준 표기법](./standard/iso-8601/README.md)
- [JSON:API Specification 상세 정리](./standard/json-api-specification/README.md)
- [Model Context Protocol (MCP) Specification 개요](./standard/mcp/specification.md)
- [OCI (Open Container Initiative)](./standard/oci/README.md)
- [OpenAPI Specification (OAS) 상세 정리](./standard/openapi-specification/README.md)
- <details><summary><b>owasp</b></summary>

  - [OWASP LLM01: Prompt Injection](./standard/owasp/llm01-prompt-injection.md)
  - [OWASP LLM02: Sensitive Information Disclosure](./standard/owasp/llm02-sensitive-information-disclosure.md)

  </details>
- [PCI DSS v4.0.1 발행 공지](./standard/pci-dss/v4.0.1-announcement.md)
- [POSIX (Portable Operating System Interface)](./standard/posix/README.md)
- <details><summary><b>RFC</b></summary>

  - [RFC 한국어 번역](./standard/RFC/README.md)
  - <details><summary><b>Auth</b></summary>

    - [OAuth 2.0 코어와 Bearer 토큰](./standard/RFC/Auth/1_oauth2_core.md)
    - [OAuth 2.0 보안: 위협 모델, PKCE, 최선의 관행](./standard/RFC/Auth/2_oauth2_security.md)
    - [OAuth 2.0 Device Authorization Grant](./standard/RFC/Auth/3_oauth2_device_grant.md)
    - [JWT와 JWT 모범 사례](./standard/RFC/Auth/4_jwt.md)
    - [HOTP와 TOTP](./standard/RFC/Auth/5_otp.md)
    - [OAuth 2.0 Mutual-TLS Client Authentication and Certificate-Bound Access Tokens](./standard/RFC/Auth/6_oauth2_mtls.md)
    - [RFC 7517 - JSON Web Key (JWK)](./standard/RFC/Auth/7_jwk.md)

    </details>
  - <details><summary><b>Common</b></summary>

    - [RFC 1122: Requirements for Internet Hosts - Communication Layers](./standard/RFC/Common/RFC1122-Internet-Host-Requirements.md)
    - [RFC 2119: RFC에서 요구 수준을 나타내기 위해 사용하는 핵심 단어](./standard/RFC/Common/RFC2119-Key-Words.md)

    </details>
  - <details><summary><b>Crypto</b></summary>

    - [RFC 5116 - 인증 암호화를 위한 인터페이스 및 알고리즘](./standard/RFC/Crypto/RFC5116-AEAD.md)
    - [RFC 7468 - PKIX, PKCS, CMS 구조의 텍스트 인코딩](./standard/RFC/Crypto/RFC7468-PEM-Textual-Encodings.md)
    - [RFC 8439 - IETF 프로토콜을 위한 ChaCha20 및 Poly1305](./standard/RFC/Crypto/RFC8439-ChaCha20-Poly1305.md)
    - [RFC 9106 - 패스워드 해싱 및 작업 증명 애플리케이션을 위한 Argon2 메모리 하드 함수](./standard/RFC/Crypto/RFC9106-Argon2.md)

    </details>
  - <details><summary><b>Format</b></summary>

    - [인터넷에서의 날짜와 시간: 타임스탬프](./standard/RFC/Format/RFC3339-DateTime-Format.md)
    - [RFC 3986: Uniform Resource Identifier (URI) - 일반 구문](./standard/RFC/Format/RFC3986-URI.md)
    - [RFC 4122 - 범용 고유 식별자(UUID) URN 네임스페이스](./standard/RFC/Format/RFC4122-UUID.md)
    - [RFC 4180 - 쉼표로 구분된 값(CSV) 파일의 공통 형식 및 MIME 타입](./standard/RFC/Format/RFC4180-CSV.md)
    - [RFC 4648 - Base16, Base32, Base64 데이터 인코딩](./standard/RFC/Format/RFC4648-Base-Encodings.md)
    - [RFC 6570 - URI Template](./standard/RFC/Format/RFC6570-URI-Template.md)
    - [RFC 6902 - JavaScript Object Notation (JSON) Patch](./standard/RFC/Format/RFC6902-JSON-Patch.md)
    - [JSON Merge Patch](./standard/RFC/Format/RFC7396-JSON-Merge-Patch.md)
    - [RFC 8259 - JavaScript Object Notation (JSON) 데이터 교환 형식](./standard/RFC/Format/RFC8259-JSON.md)

    </details>
  - <details><summary><b>Network</b></summary>

    - <details><summary><b>Application</b></summary>

      - [RFC 2131: Dynamic Host Configuration Protocol (DHCP)](./standard/RFC/Network/Application/RFC2131-DHCP.md)
      - [RFC 5321: Simple Mail Transfer Protocol (SMTP)](./standard/RFC/Network/Application/RFC5321-SMTP.md)
      - <details><summary><b>DNS</b></summary>

        - [RFC 1034 - Domain Names: Concepts and Facilities](./standard/RFC/Network/Application/DNS/RFC1034-DNS-Concepts.md)
        - [RFC 1035: Domain Names - Implementation and Specification](./standard/RFC/Network/Application/DNS/RFC1035-DNS-Implementation.md)
        - [RFC 8484 - HTTPS를 통한 DNS 쿼리 (DoH)](./standard/RFC/Network/Application/DNS/RFC8484-DoH.md)
        - [RFC 9250 - DNS over Dedicated QUIC Connections (DoQ)](./standard/RFC/Network/Application/DNS/RFC9250-DoQ.md)

        </details>
      - <details><summary><b>HTTP</b></summary>

        - [HTTP 시맨틱과 HTTP/1.1](./standard/RFC/Network/Application/HTTP/1_http_semantics_and_http1.md)
        - [HTTP/2와 HTTP/3](./standard/RFC/Network/Application/HTTP/2_http2_and_http3.md)
        - [HTTP 캐싱](./standard/RFC/Network/Application/HTTP/3_caching.md)
        - [HTTP 쿠키](./standard/RFC/Network/Application/HTTP/4_cookies.md)
        - [Web Origin과 HSTS](./standard/RFC/Network/Application/HTTP/5_origin_and_hsts.md)
        - [WebSocket 프로토콜](./standard/RFC/Network/Application/HTTP/6_websocket.md)
        - [HTTP 메서드와 상태 코드](./standard/RFC/Network/Application/HTTP/7_methods_and_status_codes.md)
        - [HTTP 헤더: 구조화 필드와 Forwarded](./standard/RFC/Network/Application/HTTP/8_headers.md)
        - [HTTP Live Streaming](./standard/RFC/Network/Application/HTTP/9_hls.md)

        </details>
      - <details><summary><b>IMAP</b></summary>

        - [RFC 2177 - IMAP4 IDLE command](./standard/RFC/Network/Application/IMAP/RFC2177-IMAP-IDLE.md)
        - [RFC 3501 - IMAP4rev1 (Obsolete)](./standard/RFC/Network/Application/IMAP/RFC3501-IMAP-Obsolete.md)
        - [RFC 9051 - IMAP4rev2 (Internet Message Access Protocol)](./standard/RFC/Network/Application/IMAP/RFC9051-IMAP4rev2.md)

        </details>

      </details>
    - <details><summary><b>Internet</b></summary>

      - [IPv4: 프로토콜, 사설 주소, CIDR](./standard/RFC/Network/Internet/1_ipv4.md)
      - [IPv6: 프로토콜, 주소 체계, 표기법](./standard/RFC/Network/Internet/2_ipv6.md)
      - [ICMP](./standard/RFC/Network/Internet/3_icmp.md)
      - [NAT](./standard/RFC/Network/Internet/4_nat.md)
      - [VRRP](./standard/RFC/Network/Internet/5_vrrp.md)

      </details>
    - <details><summary><b>Link</b></summary>

      - [RFC 826 - Address Resolution Protocol (ARP)](./standard/RFC/Network/Link/RFC826-ARP.md)
      - [RFC 894 - 이더넷 네트워크에서의 IP 데이터그램 전송 표준](./standard/RFC/Network/Link/RFC894-IP-over-Ethernet.md)
      - [RFC 1042 - IEEE 802 네트워크에서의 IP 데이터그램 전송 표준](./standard/RFC/Network/Link/RFC1042-IP-over-IEEE802.md)
      - [IPv4 주소 충돌 감지](./standard/RFC/Network/Link/RFC5227-IPv4-Address-Conflict-Detection.md)
      - [RFC 5494 - 주소 해석 프로토콜(ARP)에 대한 IANA 할당 지침](./standard/RFC/Network/Link/RFC5494-IANA-ARP-Allocation-Guidelines.md)
      - [VXLAN: 가상화된 L2 네트워크를 L3 네트워크 위에 오버레이하기 위한 프레임워크](./standard/RFC/Network/Link/RFC7348-VXLAN.md)

      </details>
    - <details><summary><b>Transport</b></summary>

      - [RFC 768 - 사용자 데이터그램 프로토콜(UDP)](./standard/RFC/Network/Transport/RFC768-UDP.md)
      - [RFC 793: Transmission Control Protocol (TCP)](./standard/RFC/Network/Transport/RFC793-TCP.md)
      - [RFC 8446 - The Transport Layer Security (TLS) Protocol Version 1.3](./standard/RFC/Network/Transport/RFC8446-TLS1.3.md)

      </details>

    </details>

  </details>
- <details><summary><b>w3c</b></summary>

  - [W3C (World Wide Web Consortium)](./standard/w3c/README.md)
  - [Core Accessibility API Mappings (Core-AAM) 1.2](./standard/w3c/core-aam.md)
  - [Content Security Policy Level 3 (CSP3)](./standard/w3c/csp3.md)
  - [WAI-ARIA 1.2 (Accessible Rich Internet Applications)](./standard/w3c/wai-aria.md)
  - [WebMCP Explainer (WICG Draft)](./standard/w3c/webmcp.md)

  </details>
- <details><summary><b>whatwg</b></summary>

  - [WHATWG (Web Hypertext Application Technology Working Group) 완벽 가이드](./standard/whatwg/README.md)
  - [WHATWG Infra, Compatibility, Quirks Mode](./standard/whatwg/1_infra_and_compatibility.md)
  - [WHATWG DOM Living Standard](./standard/whatwg/2_dom.md)
  - [WHATWG HTML Living Standard](./standard/whatwg/3_html.md)
  - [WHATWG URL과 Fetch](./standard/whatwg/4_url_and_fetch.md)
  - [WHATWG XMLHttpRequest와 Streams](./standard/whatwg/5_xhr_and_streams.md)
  - [WHATWG Encoding과 MIME Sniffing](./standard/whatwg/6_encoding_and_mime.md)
  - [WHATWG Storage와 Console](./standard/whatwg/7_storage_and_console.md)
  - [WHATWG Notifications와 Fullscreen](./standard/whatwg/8_notifications_and_fullscreen.md)

  </details>

</details>

<details>
<summary><h2>technology</h2></summary>

- <details><summary><b>ai</b></summary>

  - [AI 벤더 공식 문서 정리](./technology/ai/README.md)
  - <details><summary><b>anthropic</b></summary>

    - [Anthropic: Computer Use (Claude)](./technology/ai/anthropic/01_computer-use.md)
    - [Anthropic: Tool Use (Claude)](./technology/ai/anthropic/02_tool-use.md)
    - [Anthropic: Models Overview](./technology/ai/anthropic/03_models-overview.md)

    </details>
  - [Google Gemini: Computer Use](./technology/ai/gemini/01_computer-use.md)
  - [OpenAI: computer-use-preview 모델](./technology/ai/openai/01_computer-use-preview.md)

  </details>
- <details><summary><b>build</b></summary>

  - <details><summary><b>gradle</b></summary>

    - [Gradle 기초: 핵심 개념과 구성 파일](./technology/build/gradle/01_gradle_basics.md)
    - [Gradle 기초: 의존성, CLI, 래퍼, 성능](./technology/build/gradle/02_gradle_dependencies_cli_performance.md)
    - [빌드 로직 작성: 라이프사이클, 스크립트, 태스크](./technology/build/gradle/03_gradle_build_logic.md)
    - [플러그인 사용과 빌드 구조화](./technology/build/gradle/04_gradle_plugins_and_structure.md)
    - [플러그인 개발: 바이너리 플러그인 전체 흐름](./technology/build/gradle/05_gradle_developing_plugins.md)
    - [Gradle 모범 사례](./technology/build/gradle/06_gradle_best_practices.md)
    - [튜토리얼: 입문 (Beginner)](./technology/build/gradle/07_gradle_tutorial_beginner.md)
    - [튜토리얼: 중급 (Intermediate)](./technology/build/gradle/08_gradle_tutorial_intermediate.md)
    - [튜토리얼: 고급 (Advanced)](./technology/build/gradle/09_gradle_tutorial_advanced.md)

    </details>
  - <details><summary><b>sbt</b></summary>

    - [sbt 시작하기: 설치, 실행, 빌드 정의](./technology/build/sbt/01_getting_started_setup_and_run.md)
    - [sbt 태스크 그래프, 스코프, 의존성, 플러그인](./technology/build/sbt/02_getting_started_tasks_deps_plugins.md)
    - [sbt 활용: CLI, 크로스 빌드, Triggered Execution, Server](./technology/build/sbt/03_using_sbt.md)
    - [sbt 설정: Classpath, 컴파일러, 전역 설정, 병렬 실행](./technology/build/sbt/04_configuration_classpaths_and_scala.md)
    - [sbt 설정: 실행, 테스트, 클래스로더, Glob, 원격 캐시](./technology/build/sbt/05_configuration_running_testing_caching.md)
    - [sbt 의존성 관리와 Task, Command, State](./technology/build/sbt/06_dependency_management_and_tasks.md)
    - [sbt 플러그인과 베스트 프랙티스](./technology/build/sbt/07_plugins_best_practices.md)
    - [sbt How-to: 클래스패스, 대화형 모드, 명령어, 패키징](./technology/build/sbt/08_howto_classpaths_interactive_commands.md)
    - [sbt How-to: 파일 추적, 실행 순서 제어, 빌드 예제](./technology/build/sbt/09_howto_tracking_sequencing_examples.md)

    </details>

  </details>
- <details><summary><b>db</b></summary>

  - <details><summary><b>bigquery</b></summary>

    - [BigQuery 시작하기와 실행 구조](./technology/db/bigquery/01_getting_started_and_architecture.md)
    - [BigQuery 데이터 적재와 갱신](./technology/db/bigquery/02_loading_and_updating_data.md)
    - [GoogleSQL로 주문 데이터 분석하기](./technology/db/bigquery/03_googlesql_and_analytics.md)
    - [BigQuery 파티셔닝과 클러스터링](./technology/db/bigquery/04_partitioning_and_clustering.md)
    - [BigQuery 실행 계획과 쿼리 비용](./technology/db/bigquery/05_performance_and_costs.md)
    - [BigQuery 접근 권한과 작업 이력](./technology/db/bigquery/06_access_control_and_operations.md)

    </details>
  - <details><summary><b>cassandra</b></summary>

    - [Cassandra 시작하기, 아키텍처, 데이터 모델링](./technology/db/cassandra/01_getting_started_architecture_modeling.md)
    - [CQL 정의, 데이터 타입, DDL](./technology/db/cassandra/02_cql_definitions_and_ddl.md)
    - [CQL 데이터 조작, 보조 인덱스, 구체화된 뷰](./technology/db/cassandra/03_cql_dml_indexes_views.md)
    - [CQL 함수와 집계, JSON, 트리거, 보안](./technology/db/cassandra/04_cql_functions_json_triggers.md)
    - [Cassandra 설정](./technology/db/cassandra/05_configuration.md)
    - [Cassandra 운영, 컴팩션, 압축](./technology/db/cassandra/06_operating_and_compaction.md)
    - [Cassandra 백업, 벌크 로딩, CDC](./technology/db/cassandra/07_backups_bulkloading_cdc.md)
    - [Cassandra 보안, 메트릭, 모니터링](./technology/db/cassandra/08_security_and_monitoring.md)
    - [Cassandra 도구와 트러블슈팅](./technology/db/cassandra/09_tools_and_troubleshooting.md)

    </details>
  - <details><summary><b>druid</b></summary>

    - [Druid 시작하기, 아키텍처, 프로세스와 서비스](./technology/db/druid/01_getting_started_and_architecture.md)
    - [Druid 인제스천 개요와 스트리밍 인제스천](./technology/db/druid/02_ingestion_overview_and_streaming.md)
    - [Druid 배치, SQL 기반 인제스천과 데이터 관리](./technology/db/druid/03_batch_ingestion_and_data_management.md)
    - [Druid 쿼리: SQL과 네이티브 쿼리](./technology/db/druid/04_querying.md)
    - [Druid 설정과 운영](./technology/db/druid/05_configuration_and_operations.md)
    - [Druid 보안과 API 레퍼런스](./technology/db/druid/06_security_and_api_reference.md)

    </details>
  - <details><summary><b>duckdb</b></summary>

    - [DuckDB 시작하기와 실행 구조](./technology/db/duckdb/01_getting_started_and_architecture.md)
    - [DuckDB 파일 읽기와 내보내기](./technology/db/duckdb/02_file_import_and_export.md)
    - [DuckDB SQL과 주문 데이터 분석](./technology/db/duckdb/03_sql_and_analytics.md)
    - [DuckDB 저장, 트랜잭션과 동시성](./technology/db/duckdb/04_storage_and_concurrency.md)
    - [DuckDB 클라이언트와 확장](./technology/db/duckdb/05_clients_and_extensions.md)
    - [DuckDB 실행 계획과 성능 진단](./technology/db/duckdb/06_performance_and_profiling.md)
    - [DuckDB 내부 구조](./technology/db/duckdb/07_internals.md)

    </details>
  - <details><summary><b>elasticsearch</b></summary>

    - [Elasticsearch 시작하기와 설정](./technology/db/elasticsearch/01_getting_started_and_setup.md)
    - [Elasticsearch 인덱스 모듈과 인덱스 템플릿](./technology/db/elasticsearch/02_index_modules_and_templates.md)
    - [Elasticsearch 매핑](./technology/db/elasticsearch/03_mapping.md)
    - [Elasticsearch 텍스트 분석](./technology/db/elasticsearch/04_text_analysis.md)
    - [Elasticsearch Query DSL과 집계](./technology/db/elasticsearch/05_query_dsl_and_aggregations.md)
    - [Elasticsearch 데이터 검색](./technology/db/elasticsearch/06_search.md)
    - [Elasticsearch 스크립팅과 ES|QL](./technology/db/elasticsearch/07_scripting_and_esql.md)
    - [Elasticsearch 벡터 검색과 SQL](./technology/db/elasticsearch/08_vector_search_and_sql.md)
    - [Elasticsearch Ingest 파이프라인과 데이터 스트림](./technology/db/elasticsearch/09_ingest_and_data_streams.md)

    </details>
  - <details><summary><b>parquet</b></summary>

    - [Parquet의 열 지향 저장 구조](./technology/db/parquet/01_columnar_storage.md)
    - [파일 레이아웃과 메타데이터](./technology/db/parquet/02_file_layout.md)
    - [타입과 중첩 데이터](./technology/db/parquet/03_types_and_nested_data.md)
    - [인코딩, 압축과 선택적 읽기](./technology/db/parquet/04_encoding_and_selective_reads.md)

    </details>
  - <details><summary><b>postgresql</b></summary>

    - [PostgreSQL 튜토리얼과 SQL 언어](./technology/db/postgresql/01_tutorial_and_sql_language.md)
    - [PostgreSQL 인덱스, 전문 검색, 동시성, 성능](./technology/db/postgresql/02_indexes_concurrency_performance.md)
    - [PostgreSQL 서버 관리](./technology/db/postgresql/03_server_administration.md)
    - [PostgreSQL 클라이언트 인터페이스](./technology/db/postgresql/04_client_interfaces.md)
    - [PostgreSQL 서버 프로그래밍: 확장, 트리거, 절차적 언어](./technology/db/postgresql/05_server_programming_extending_and_languages.md)
    - [PostgreSQL 서버 프로그래밍: SPI, 백그라운드 워커, 논리적 디코딩](./technology/db/postgresql/06_server_programming_spi_and_replication_hooks.md)
    - [PostgreSQL 내부: 확장 인터페이스와 인덱스 접근 메서드](./technology/db/postgresql/07_internals_extension_interfaces_and_index_am.md)
    - [PostgreSQL 내부: 저장소, 카탈로그, 프로토콜, 플래너](./technology/db/postgresql/08_internals_storage_catalogs_protocol_planner.md)
    - [PostgreSQL 레퍼런스와 부록](./technology/db/postgresql/09_reference_and_appendix.md)

    </details>

  </details>
- <details><summary><b>devops</b></summary>

  - <details><summary><b>kubernetes</b></summary>

    - <details><summary><b>argo-workflows</b></summary>

      - [Argo Workflows 개요와 아키텍처](./technology/devops/kubernetes/argo-workflows/01_overview_and_architecture.md)
      - [Workflow 사양과 템플릿](./technology/devops/kubernetes/argo-workflows/02_workflow_spec_and_templates.md)
      - [Steps와 DAG](./technology/devops/kubernetes/argo-workflows/03_steps_and_dag.md)
      - [파라미터, 변수와 제어 흐름](./technology/devops/kubernetes/argo-workflows/04_parameters_variables_and_control_flow.md)
      - [아티팩트와 데이터 흐름](./technology/devops/kubernetes/argo-workflows/05_artifacts_and_data_flow.md)
      - [재시도, 수명 주기 훅과 동기화](./technology/devops/kubernetes/argo-workflows/06_retries_lifecycle_hooks_and_synchronization.md)
      - [WorkflowTemplate과 실행 관리](./technology/devops/kubernetes/argo-workflows/07_workflow_templates_and_operations.md)
      - [CronWorkflow 일정과 실행 정책](./technology/devops/kubernetes/argo-workflows/08_cronworkflow_scheduling_and_policies.md)
      - [필드 레퍼런스와 운영 지침](./technology/devops/kubernetes/argo-workflows/09_field_reference_and_operational_practices.md)

      </details>

    </details>
  - <details><summary><b>linux</b></summary>

    - <details><summary><b>directory</b></summary>

      - [Linux 특수 디렉터리 & 커널 인터페이스](./technology/devops/linux/directory/README.md)
      - [`/dev`: 디바이스 파일](./technology/devops/linux/directory/01_dev.md)
      - [`/proc`: procfs (프로세스 & 커널 상태)](./technology/devops/linux/directory/02_proc.md)
      - [`/sys`: sysfs (커널 객체 모델)](./technology/devops/linux/directory/03_sys.md)
      - [`/run`: 런타임 상태 (tmpfs)](./technology/devops/linux/directory/04_run.md)
      - [`/tmp` vs `/var/tmp` vs `/dev/shm`](./technology/devops/linux/directory/05_tmp.md)
      - [cgroups (Control Groups): `/sys/fs/cgroup`](./technology/devops/linux/directory/06_cgroups.md)
      - [Namespaces: `/proc/<pid>/ns/`](./technology/devops/linux/directory/07_namespaces.md)

      </details>
    - <details><summary><b>ebpf</b></summary>

      - [BPF 아키텍처, Verifier, Program Types](./technology/devops/linux/ebpf/01_architecture_and_program_types.md)
      - [BPF Maps와 Helper 함수](./technology/devops/linux/ebpf/02_maps_and_helpers.md)
      - [libbpf와 bpftool](./technology/devops/linux/ebpf/03_libbpf_and_bpftool.md)
      - [bcc와 bpftrace](./technology/devops/linux/ebpf/04_bcc_and_bpftrace.md)
      - [Tracing, Observability와 Networking (XDP, TC)](./technology/devops/linux/ebpf/05_tracing_and_networking.md)

      </details>
    - <details><summary><b>journald</b></summary>

      - [journald 개요](./technology/devops/linux/journald/01_overview.md)
      - [journalctl 사용법](./technology/devops/linux/journald/02_journalctl.md)
      - [journald.conf 설정](./technology/devops/linux/journald/03_journald_conf.md)
      - [Journal Fields 레퍼런스](./technology/devops/linux/journald/04_journal_fields.md)
      - [필터링과 쿼리 패턴](./technology/devops/linux/journald/05_filtering_queries.md)
      - [영구 저장과 로테이션](./technology/devops/linux/journald/06_persistent_storage_rotation.md)
      - [Forwarding과 Remote 전송](./technology/devops/linux/journald/07_forwarding_remote.md)
      - [Journal Namespace와 보안](./technology/devops/linux/journald/08_namespaces_security.md)

      </details>
    - <details><summary><b>systemd</b></summary>

      - [systemd 소개와 Unit 파일](./technology/devops/linux/systemd/01_introduction_and_unit_files.md)
      - [Service Unit, 실행 환경과 샌드박스, 리소스 제어](./technology/devops/linux/systemd/02_service_units_and_sandboxing.md)
      - [Timer, Socket, Path Unit](./technology/devops/linux/systemd/03_timer_socket_path_units.md)
      - [Mount, Automount Unit, Target Unit과 부팅 시퀀스](./technology/devops/linux/systemd/04_mount_targets_and_boot.md)
      - [systemctl과 systemd-analyze](./technology/devops/linux/systemd/05_systemctl_and_analyze.md)
      - [사용자 Unit과 세션, Generators와 Drop-in](./technology/devops/linux/systemd/06_user_units_generators_dropins.md)
      - [systemd-networkd와 systemd-resolved](./technology/devops/linux/systemd/07_networkd_and_resolved.md)

      </details>

    </details>
  - <details><summary><b>observability</b></summary>

    - <details><summary><b>grafana</b></summary>

      - <details><summary><b>grafana_alloy</b></summary>

        - [Grafana Alloy 개요와 핵심 개념](./technology/devops/observability/grafana/grafana_alloy/01_overview_and_concepts.md)
        - [Alloy 설치와 실행](./technology/devops/observability/grafana/grafana_alloy/02_install_and_run.md)
        - [Alloy 구성 문법과 구성 블록 레퍼런스](./technology/devops/observability/grafana/grafana_alloy/03_configuration.md)
        - [Alloy 데이터 수집: OpenTelemetry, Prometheus, Loki, Pyroscope](./technology/devops/observability/grafana/grafana_alloy/04_collect_data.md)
        - [Alloy 컴포넌트 레퍼런스와 표준 라이브러리](./technology/devops/observability/grafana/grafana_alloy/05_components_and_stdlib.md)
        - [Alloy 클러스터링, 모듈과 마이그레이션](./technology/devops/observability/grafana/grafana_alloy/06_clustering_and_migration.md)
        - [Alloy CLI 레퍼런스와 HTTP 엔드포인트](./technology/devops/observability/grafana/grafana_alloy/07_cli_and_http_endpoints.md)

        </details>
      - <details><summary><b>grafana_loki</b></summary>

        - [Grafana Loki 개요, 컴포넌트, 배포 모드](./technology/devops/observability/grafana/grafana_loki/01_overview_components_deployment.md)
        - [LogQL 쿼리 언어](./technology/devops/observability/grafana/grafana_loki/02_logql.md)
        - [Loki 설치, 구성, 로그 전송](./technology/devops/observability/grafana/grafana_loki/03_install_configure_send_logs.md)
        - [Loki 운영 관리와 알림](./technology/devops/observability/grafana/grafana_loki/04_manage_and_alerting.md)
        - [Loki Canary, 고급 운영, 모범 사례](./technology/devops/observability/grafana/grafana_loki/05_canary_advanced_best_practices.md)
        - [Loki HTTP API 레퍼런스](./technology/devops/observability/grafana/grafana_loki/06_http_api.md)
        - [Loki 스토리지 마이그레이션과 시각화](./technology/devops/observability/grafana/grafana_loki/07_migration_and_visualization.md)

        </details>
      - <details><summary><b>grafana_mimir</b></summary>

        - [Grafana Mimir 개요, 아키텍처, 시작 가이드](./technology/devops/observability/grafana/grafana_mimir/01_overview_architecture_get_started.md)
        - [Mimir 메트릭 전송과 PromQL 쿼리](./technology/devops/observability/grafana/grafana_mimir/02_send_metrics_and_promql.md)
        - [Mimir Alertmanager](./technology/devops/observability/grafana/grafana_mimir/03_alertmanager.md)
        - [Mimir 운영 관리와 고급 구성](./technology/devops/observability/grafana/grafana_mimir/04_manage_and_configure.md)
        - [Mimir Tools와 시각화](./technology/devops/observability/grafana/grafana_mimir/05_tools_and_visualization.md)
        - [Mimir 보안과 프로덕션 운영](./technology/devops/observability/grafana/grafana_mimir/06_secure_and_production.md)
        - [Mimir HTTP API 레퍼런스](./technology/devops/observability/grafana/grafana_mimir/07_http_api.md)

        </details>
      - <details><summary><b>grafana_pyroscope</b></summary>

        - [Grafana Pyroscope 개요, 아키텍처, 배포 모드](./technology/devops/observability/grafana/grafana_pyroscope/01_overview_architecture_deployment.md)
        - [프로파일 타입과 Flame Graph 분석](./technology/devops/observability/grafana/grafana_pyroscope/02_profile_types_and_flamegraphs.md)
        - [애플리케이션 계측](./technology/devops/observability/grafana/grafana_pyroscope/03_instrumentation.md)
        - [Pyroscope 운영, 관리, 사용 사례, 설정](./technology/devops/observability/grafana/grafana_pyroscope/04_manage_use_cases_configuration.md)
        - [Pyroscope CLI, HTTP API, 시각화](./technology/devops/observability/grafana/grafana_pyroscope/05_cli_api_visualization.md)

        </details>
      - <details><summary><b>grafana_tempo</b></summary>

        - [Grafana Tempo 아키텍처와 배포](./technology/devops/observability/grafana/grafana_tempo/01_architecture_and_deployment.md)
        - [TraceQL 쿼리 언어와 Metrics Generator](./technology/devops/observability/grafana/grafana_tempo/02_traceql_and_metrics_generator.md)
        - [Tempo 애플리케이션 계측](./technology/devops/observability/grafana/grafana_tempo/03_instrumentation.md)
        - [Tempo 운영 관리와 활용 사례](./technology/devops/observability/grafana/grafana_tempo/04_manage_and_use_cases.md)
        - [Tempo 구성 레퍼런스](./technology/devops/observability/grafana/grafana_tempo/05_configuration.md)
        - [Tempo CLI, HTTP API, 시각화](./technology/devops/observability/grafana/grafana_tempo/06_cli_api_visualization.md)

        </details>

      </details>
    - <details><summary><b>opentelemetry</b></summary>

      - [OpenTelemetry 소개](./technology/devops/observability/opentelemetry/01_introduction.md)
      - [Signals: Traces, Metrics, Logs](./technology/devops/observability/opentelemetry/02_signals.md)
      - [Traces: 분산 트레이싱](./technology/devops/observability/opentelemetry/03_traces.md)
      - [Metrics](./technology/devops/observability/opentelemetry/04_metrics.md)
      - [OpenTelemetry Collector](./technology/devops/observability/opentelemetry/05_collector.md)
      - [OTLP: OpenTelemetry Protocol](./technology/devops/observability/opentelemetry/06_otlp.md)

      </details>
    - <details><summary><b>vector</b></summary>

      - [Vector 시작하기와 설치](./technology/devops/observability/vector/01_getting_started_and_installation.md)
      - [Vector 설정](./technology/devops/observability/vector/02_configuration.md)
      - [Vector Sources](./technology/devops/observability/vector/03_sources.md)
      - [Vector Transforms와 Sinks](./technology/devops/observability/vector/04_transforms_and_sinks.md)
      - [VRL (Vector Remap Language)](./technology/devops/observability/vector/05_vrl.md)
      - [Vector 관리, 배포, 프로덕션 전환](./technology/devops/observability/vector/06_administration_deployment_production.md)
      - [Vector 아키텍처와 데이터 모델](./technology/devops/observability/vector/07_architecture_and_data_model.md)

      </details>

    </details>

  </details>
- <details><summary><b>frontend</b></summary>

  - <details><summary><b>biome</b></summary>

    - [Biome 가이드: 설정과 통합](./technology/frontend/biome/01_guide.md)
    - [Biome 포매터와 린터](./technology/frontend/biome/02_formatter_linter.md)
    - [Biome CLI 레퍼런스와 내부 구조](./technology/frontend/biome/03_cli_internals.md)

    </details>
  - <details><summary><b>browser</b></summary>

    - <details><summary><b>automation-internals</b></summary>

      - [브라우저 자동화 내부 동작 정리](./technology/frontend/browser/automation-internals/README.md)
      - [chrome.debugger와 Service Worker Keepalive](./technology/frontend/browser/automation-internals/01_chrome-debugger-and-keepalive.md)
      - [Chrome 확장 프로그램: 권한(Permissions) 목록 개요](./technology/frontend/browser/automation-internals/02_chrome-permissions-list.md)
      - [Blink 좌표 공간(Coordinate Spaces) 개요](./technology/frontend/browser/automation-internals/03_blink-coordinate-spaces.md)
      - [OOPIF와 Site Isolation](./technology/frontend/browser/automation-internals/04_oopif-site-isolation.md)
      - [User Activation](./technology/frontend/browser/automation-internals/05_user-activation.md)
      - [chrome-devtools-mcp 개요](./technology/frontend/browser/automation-internals/06_chrome-devtools-mcp.md)
      - [MDN 입력 이벤트 레퍼런스 정리](./technology/frontend/browser/automation-internals/07_mdn-input-events-reference.md)
      - [Trusted Input 구현 비교: Chromium / Puppeteer / Playwright / React](./technology/frontend/browser/automation-internals/08_trusted-input-implementations.md)

      </details>
    - <details><summary><b>cdp</b></summary>

      - [Chrome DevTools Protocol (CDP) 정리](./technology/frontend/browser/cdp/README.md)
      - [Getting Started with CDP: Flat Mode](./technology/frontend/browser/cdp/01_getting-started-flat-mode.md)
      - [CDP: Target 도메인](./technology/frontend/browser/cdp/02_target.md)
      - [CDP: Page 도메인](./technology/frontend/browser/cdp/03_page.md)
      - [CDP: DOM 도메인](./technology/frontend/browser/cdp/04_dom.md)
      - [CDP: Input 도메인](./technology/frontend/browser/cdp/05_input.md)
      - [CDP: Accessibility 도메인](./technology/frontend/browser/cdp/06_accessibility.md)

      </details>
    - <details><summary><b>chrome-extension</b></summary>

      - [Chrome 확장 프로그램 (Manifest V3) 공식 문서 정리](./technology/frontend/browser/chrome-extension/README.md)
      - [Chrome 확장 프로그램: Content Scripts, scripting API, Service Worker](./technology/frontend/browser/chrome-extension/01_scripting_and_service_worker.md)
      - [Chrome 확장 프로그램: debugger API와 네트워크 요청](./technology/frontend/browser/chrome-extension/02_debugger_and_network.md)
      - [Chrome 확장 프로그램: sidePanel API와 WebMCP Origin Trial](./technology/frontend/browser/chrome-extension/03_side_panel_and_webmcp.md)
      - [Chrome 확장 프로그램: 보안 강화(CSP)와 설치 정책](./technology/frontend/browser/chrome-extension/04_security_and_policy.md)

      </details>

    </details>
  - <details><summary><b>jotai</b></summary>

    - [Jotai 소개, Core API, 유틸리티](./technology/frontend/jotai/01_introduction_core_and_utilities.md)
    - [Jotai 확장과 도구](./technology/frontend/jotai/02_extensions_and_tools.md)
    - [Jotai 가이드와 레시피](./technology/frontend/jotai/03_guides_and_recipes.md)

    </details>
  - <details><summary><b>lingui</b></summary>

    - [Lingui 소개, 설치, 튜토리얼](./technology/frontend/lingui/01_introduction_and_tutorials.md)
    - [Lingui 가이드](./technology/frontend/lingui/02_guides.md)
    - [Lingui 매크로와 런타임 API](./technology/frontend/lingui/03_macro_and_runtime_reference.md)
    - [Lingui CLI, 설정, 도구](./technology/frontend/lingui/04_cli_config_and_tooling.md)
    - [Lingui v6 마이그레이션과 다른 라이브러리 비교](./technology/frontend/lingui/05_migration_and_comparison.md)

    </details>
  - <details><summary><b>react</b></summary>

    - [React UI 정의하기 (Describing the UI)](./technology/frontend/react/01_describing_the_ui.md)
    - [상호작용 추가하기 (Adding Interactivity)](./technology/frontend/react/02_adding_interactivity.md)
    - [상태 관리 (Managing State)](./technology/frontend/react/03_managing_state.md)
    - [탈출구 (Escape Hatches)](./technology/frontend/react/04_escape_hatches.md)
    - [React Hooks 레퍼런스](./technology/frontend/react/05_hooks_reference.md)
    - [컴포넌트와 API (Components and APIs)](./technology/frontend/react/06_components_and_apis.md)
    - [React DOM APIs](./technology/frontend/react/07_react_dom_apis.md)
    - [React Server Components, Rules, Compiler, Legacy APIs](./technology/frontend/react/08_server_components_rules_legacy.md)

    </details>
  - <details><summary><b>tanstack-query</b></summary>

    - [TanStack Query (React) 시작하기와 기본 개념](./technology/frontend/tanstack-query/01_getting_started_and_basics.md)
    - [TanStack Query (React) 가이드와 개념](./technology/frontend/tanstack-query/02_guides_and_concepts.md)
    - [TanStack Query (React) API 레퍼런스](./technology/frontend/tanstack-query/03_api_reference.md)

    </details>
  - <details><summary><b>vite</b></summary>

    - [Vite 가이드: 핵심 개념과 기능](./technology/frontend/vite/01_guide.md)
    - [Vite APIs](./technology/frontend/vite/02_apis.md)
    - [Vite 설정](./technology/frontend/vite/03_config.md)

    </details>
  - <details><summary><b>vite-plus</b></summary>

    - [Vite+ 가이드: 설치, 프로젝트 설정, 환경 관리](./technology/frontend/vite-plus/01_guide.md)
    - [Vite+ 툴체인: check, test, dev, build, pack, run과 캐싱](./technology/frontend/vite-plus/02_toolchain.md)
    - [Vite+ 설정과 패키지 관리](./technology/frontend/vite-plus/03_config_package_management.md)

    </details>
  - <details><summary><b>vue3</b></summary>

    - [Vue 3 공식 기술 문서 한국어판](./technology/frontend/vue3/README.md)
    - [Vue 3 시작하기와 튜토리얼](./technology/frontend/vue3/01_getting_started_and_tutorial.md)
    - [Vue 3 템플릿과 반응성 기초](./technology/frontend/vue3/02_essentials.md)
    - [Vue 3 컴포넌트와 로직 재사용](./technology/frontend/vue3/03_components_and_reusability.md)
    - [Vue 3 내장 컴포넌트와 애니메이션](./technology/frontend/vue3/04_built_ins_and_animation.md)
    - [Vue 3 애플리케이션 확장과 운영](./technology/frontend/vue3/05_scaling_typescript_and_best_practices.md)
    - [Vue 3 반응성과 렌더링 심화](./technology/frontend/vue3/06_reactivity_and_rendering_in_depth.md)
    - [Vue 3 애플리케이션, 컴포지션 및 반응성 API](./technology/frontend/vue3/07_composition_and_reactivity_apis.md)
    - [Vue 3 컴포넌트와 고급 API](./technology/frontend/vue3/08_component_and_advanced_apis.md)
    - [Vue 3 스타일 가이드, 예제와 참고 자료](./technology/frontend/vue3/09_style_guide_examples_and_reference.md)

    </details>

  </details>
- <details><summary><b>graphql</b></summary>

  - [GraphQL 스키마와 타입](./technology/graphql/01_schema_and_types.md)
  - [쿼리, 뮤테이션과 구독](./technology/graphql/02_operations.md)
  - [검증, 실행과 응답](./technology/graphql/03_validation_execution_response.md)
  - [GraphQL API 설계와 운영](./technology/graphql/04_api_design_and_operations.md)

  </details>
- <details><summary><b>grpc</b></summary>

  - <details><summary><b>buf</b></summary>

    - [buf 개요와 설치](./technology/grpc/buf/01_overview_install.md)
    - [모듈과 워크스페이스 (buf.yaml)](./technology/grpc/buf/02_modules_workspaces.md)
    - [코드 생성 (buf generate / buf.gen.yaml)](./technology/grpc/buf/03_generate.md)
    - [린팅 (buf lint)](./technology/grpc/buf/04_lint.md)
    - [호환성 깨짐 검출 (buf breaking)](./technology/grpc/buf/05_breaking.md)
    - [Buf Schema Registry (BSR)](./technology/grpc/buf/06_bsr.md)
    - [CLI 레퍼런스](./technology/grpc/buf/07_cli_reference.md)

    </details>
  - <details><summary><b>grpc</b></summary>

    - [gRPC 개요와 핵심 개념](./technology/grpc/grpc/01_overview_and_core_concepts.md)
    - [gRPC Go 빠른 시작과 서버, 클라이언트 구현](./technology/grpc/grpc/02_go_quickstart_server_client.md)
    - [gRPC 스트리밍, 메타데이터, 인터셉터](./technology/grpc/grpc/03_streaming_metadata_interceptors.md)
    - [gRPC 인증, 보안, 에러 처리, 데드라인](./technology/grpc/grpc/04_auth_errors_deadlines.md)

    </details>
  - [grpcurl](./technology/grpc/grpcurl/01_grpcurl.md)
  - <details><summary><b>protobuf</b></summary>

    - [Protocol Buffers 개요](./technology/grpc/protobuf/01_overview.md)
    - [proto3 언어 가이드: 기본 문법](./technology/grpc/protobuf/02_proto3_language.md)
    - [proto3 언어 가이드: 고급 메시지 구성](./technology/grpc/protobuf/03_messages_advanced.md)
    - [Protobuf Editions](./technology/grpc/protobuf/04_editions.md)
    - [인코딩 (Wire Format)](./technology/grpc/protobuf/05_encoding.md)
    - [Go 생성 코드 (protoc-gen-go)](./technology/grpc/protobuf/06_go_generated_code.md)
    - [스타일 가이드 & Do's and Don'ts](./technology/grpc/protobuf/07_style_best_practices.md)

    </details>

  </details>
- <details><summary><b>kafka</b></summary>

  - [Kafka 소개, 빠른 시작, 사용 사례, API](./technology/kafka/01_introduction_and_apis.md)
  - [Kafka 브로커와 토픽 설정](./technology/kafka/02_broker_and_topic_configs.md)
  - [Kafka 프로듀서와 컨슈머 설정](./technology/kafka/03_producer_and_consumer_configs.md)
  - [Kafka Connect, Streams, Admin Client 설정](./technology/kafka/04_connect_streams_admin_configs.md)
  - [Kafka 설계와 구현](./technology/kafka/05_design_and_implementation.md)
  - [Kafka 운영, 업그레이드, KRaft, Docker](./technology/kafka/06_operations_upgrade_kraft_docker.md)
  - [Kafka 보안](./technology/kafka/07_security.md)
  - [Kafka Connect와 Kafka Streams](./technology/kafka/08_connect_and_streams.md)

  </details>
- <details><summary><b>pl</b></summary>

  - <details><summary><b>cakephp</b></summary>

    - [CakePHP 2.x 설치와 개요](./technology/pl/cakephp/01_installation_and_overview.md)
    - [CakePHP 2.x 컨트롤러와 컴포넌트](./technology/pl/cakephp/02_controllers_and_components.md)
    - [CakePHP 2.x 뷰와 헬퍼](./technology/pl/cakephp/03_views_and_helpers.md)
    - [CakePHP 2.x 모델: 조회와 연관관계](./technology/pl/cakephp/04_models_find_and_associations.md)
    - [CakePHP 2.x 모델: 저장, 검증, 콜백, 비헤이비어](./technology/pl/cakephp/05_models_saving_validation_behaviors.md)
    - [CakePHP 2.x 코어 유틸리티](./technology/pl/cakephp/06_core_utilities.md)
    - [CakePHP 2.x 설정, 라우팅, 플러그인](./technology/pl/cakephp/07_configuration_routing_plugins.md)
    - [CakePHP 2.x 캐싱, 로깅, 에러 처리, 이벤트](./technology/pl/cakephp/08_caching_logging_errors_events.md)
    - [CakePHP 2.x 콘솔, 테스트, 배포](./technology/pl/cakephp/09_console_testing_deployment.md)
    - [CakePHP 2.x 마이그레이션 가이드 (2.5 → 2.10)](./technology/pl/cakephp/10_migration_2_6_to_2_10.md)

    </details>
  - <details><summary><b>coq</b></summary>

    - <details><summary><b>coq-language</b></summary>

      - [Rocq 소개 및 기본 구문](./technology/pl/coq/coq-language/01_introduction_and_syntax.md)
      - [Rocq 핵심 타입 체계](./technology/pl/coq/coq-language/02_core_type_system.md)
      - [Rocq 귀납 타입과 재귀](./technology/pl/coq/coq-language/03_inductive_types_and_recursion.md)
      - [Rocq module, universe, SProp, rewrite rule](./technology/pl/coq/coq-language/04_modules_universes_and_rewrite_rules.md)
      - [Rocq 언어 확장과 elaboration](./technology/pl/coq/coq-language/05_language_extensions.md)
      - [Rocq proof mode와 기본 tactic](./technology/pl/coq/coq-language/06_proof_mode_and_tactics.md)
      - [Rocq 자동화와 tactic 언어](./technology/pl/coq/coq-language/07_automation_and_tactic_languages.md)
      - [Rocq library, plugin, extraction](./technology/pl/coq/coq-language/08_libraries_plugins_and_extraction.md)
      - [Rocq 도구, 빌드, 변경 사항](./technology/pl/coq/coq-language/09_tooling_build_and_changes.md)

      </details>

    </details>
  - <details><summary><b>go</b></summary>

    - <details><summary><b>go-language</b></summary>

      - [Go 설치와 튜토리얼](./technology/pl/go/go-language/01_setup_and_tutorials.md)
      - [Go 데이터베이스 접근과 모듈](./technology/pl/go/go-language/02_database_access_and_modules.md)
      - [Go 진단, 성능, 메모리 모델, FAQ](./technology/pl/go/go-language/03_diagnostics_memory_model_faq.md)
      - [Go 문자열 처리, 포맷 입출력, 정규표현식](./technology/pl/go/go-language/04_strings_formatting_regexp.md)
      - [Go 시간, 컨텍스트, 동시성 기본 도구](./technology/pl/go/go-language/05_time_context_concurrency.md)
      - [Go 네트워킹과 데이터 인코딩](./technology/pl/go/go-language/06_networking_and_encoding.md)
      - [Go 정렬, 제네릭 컬렉션, 수학 연산, 컨테이너 자료구조](./technology/pl/go/go-language/07_collections_math_containers.md)
      - [Go 입출력 스트림과 파일시스템](./technology/pl/go/go-language/08_io_and_filesystem.md)
      - [Go 에러 처리, 로깅, 리플렉션, 테스트, 암호화](./technology/pl/go/go-language/09_errors_reflect_testing_crypto.md)

      </details>

    </details>
  - <details><summary><b>java</b></summary>

    - <details><summary><b>netty</b></summary>

      - [Netty 소개, 요구사항, 개발 환경](./technology/pl/java/netty/01_introduction_and_setup.md)
      - [Netty 4.x 사용자 가이드](./technology/pl/java/netty/02_user_guide_4x.md)
      - [Netty 스레드 모델, 참조 카운트, 메모리 할당자](./technology/pl/java/netty/03_thread_model_and_memory.md)
      - [Netty 네이티브 전송과 TLS](./technology/pl/java/netty/04_native_transports_and_tls.md)
      - [Netty 벤치마크, 라이브러리 활용, Unsafe, 위협 모델, 인시던트 대응](./technology/pl/java/netty/05_benchmarks_library_usage_security.md)
      - [Netty 4.x 릴리스 노트와 마이그레이션](./technology/pl/java/netty/06_release_notes_4x.md)
      - [Netty 5](./technology/pl/java/netty/07_netty_5.md)
      - [Netty 관련 글과 프로젝트](./technology/pl/java/netty/08_related_articles_and_projects.md)

      </details>

    </details>
  - <details><summary><b>kotlin</b></summary>

    - <details><summary><b>arrow</b></summary>

      - [Arrow 소개와 설치](./technology/pl/kotlin/arrow/01_introduction_and_setup.md)
      - [타입으로 표현하는 오류와 Raise](./technology/pl/kotlin/arrow/02_typed_errors.md)
      - [검증과 오류 래퍼 타입](./technology/pl/kotlin/arrow/03_validation_and_wrapper_types.md)
      - [코루틴과 동시성](./technology/pl/kotlin/arrow/04_coroutines_and_concurrency.md)
      - [리소스 관리와 SuspendApp](./technology/pl/kotlin/arrow/05_resources_and_suspendapp.md)
      - [재시도와 장애 복구](./technology/pl/kotlin/arrow/06_resilience.md)
      - [불변 데이터와 Optics](./technology/pl/kotlin/arrow/07_immutable_data_and_optics.md)
      - [컬렉션과 함수](./technology/pl/kotlin/arrow/08_collections_and_functions.md)
      - [설계, 통합과 마이그레이션](./technology/pl/kotlin/arrow/09_design_integrations_and_migration.md)

      </details>
    - [gRPC Kotlin 클라이언트 (grpc-kotlin, 코루틴)](./technology/pl/kotlin/grpc-kotlin/01_client.md)
    - <details><summary><b>hoplite</b></summary>

      - [Hoplite 소개와 시작하기](./technology/pl/kotlin/hoplite/01_introduction_and_getting_started.md)
      - [프로퍼티 소스와 계단식 설정](./technology/pl/kotlin/hoplite/02_property_sources_and_cascading.md)
      - [디코더와 지원 타입](./technology/pl/kotlin/hoplite/03_decoders_and_types.md)
      - [sealed class](./technology/pl/kotlin/hoplite/04_sealed_classes.md)
      - [프리프로세서, strict 모드와 리포트, 리로드](./technology/pl/kotlin/hoplite/05_preprocessors_strict_and_reload.md)

      </details>
    - <details><summary><b>jooq</b></summary>

      - [jOOQ 소개와 시작하기](./technology/pl/kotlin/jooq/01_introduction_and_getting_started.md)
      - [코드 생성과 Kotlin 설정](./technology/pl/kotlin/jooq/02_code_generation_and_kotlin_configuration.md)
      - [DSLContext와 쿼리 구성](./technology/pl/kotlin/jooq/03_dsl_context_and_query_building.md)
      - [SELECT와 조인, 페이지네이션](./technology/pl/kotlin/jooq/04_select_joins_and_pagination.md)
      - [SQL 표현식과 집계, MULTISET](./technology/pl/kotlin/jooq/05_expressions_aggregates_and_multiset.md)
      - [데이터 변경과 배치 실행](./technology/pl/kotlin/jooq/06_data_modification_and_batch.md)
      - [결과 조회와 매핑](./technology/pl/kotlin/jooq/07_fetching_and_mapping.md)
      - [CRUD와 트랜잭션, 예외 처리](./technology/pl/kotlin/jooq/08_crud_transactions_and_exceptions.md)
      - [Kotlin 연동과 실행 설정](./technology/pl/kotlin/jooq/09_kotlin_integration_and_execution.md)

      </details>
    - <details><summary><b>koin</b></summary>

      - [Koin 소개와 설치](./technology/pl/kotlin/koin/01_introduction_and_setup.md)
      - [정의와 모듈](./technology/pl/kotlin/koin/02_definitions_and_modules.md)
      - [한정자, 주입 파라미터, 인스턴스 조회](./technology/pl/kotlin/koin/03_qualifiers_parameters_and_injection.md)
      - [Koin 시작, 프로퍼티, 격리 컨텍스트, 스코프](./technology/pl/kotlin/koin/04_starting_koin_properties_and_scopes.md)
      - [Ktor 연동](./technology/pl/kotlin/koin/05_ktor_integration.md)
      - [테스트와 설정 검증](./technology/pl/kotlin/koin/06_testing_and_verification.md)
      - [Koin Annotations와 컴파일 타임 안전성](./technology/pl/kotlin/koin/07_annotations_and_compile_safety.md)

      </details>
    - <details><summary><b>kotlin-language</b></summary>

      - [코틀린 시작하기 및 투어](./technology/pl/kotlin/kotlin-language/01_get_started_and_tour.md)
      - [코틀린 기본 타입, 제어 흐름, 예외 처리](./technology/pl/kotlin/kotlin-language/02_basic_types_and_control_flow.md)
      - [코틀린 클래스와 객체](./technology/pl/kotlin/kotlin-language/03_classes_and_objects.md)
      - [코틀린 함수, 람다, DSL, 널 안전성](./technology/pl/kotlin/kotlin-language/04_functions_lambdas_null_safety.md)
      - [코틀린 컬렉션](./technology/pl/kotlin/kotlin-language/05_collections.md)
      - [코틀린 코루틴과 동시성](./technology/pl/kotlin/kotlin-language/06_coroutines_and_concurrency.md)
      - [코틀린 자바 상호운용, JS, Native, 멀티플랫폼](./technology/pl/kotlin/kotlin-language/07_multiplatform_and_interop.md)
      - [코틀린 표준 라이브러리: 문자열과 정규표현식](./technology/pl/kotlin/kotlin-language/08_stdlib_text_and_regex.md)
      - [코틀린 표준 라이브러리: 수학, 시간, 난수, 입출력](./technology/pl/kotlin/kotlin-language/09_stdlib_math_time_random_io.md)

      </details>
    - <details><summary><b>ktor</b></summary>

      - [Ktor 소개와 프로젝트 생성](./technology/pl/kotlin/ktor/01_introduction_and_project.md)
      - [Ktor 엔진, 설정 파일, Application 모듈](./technology/pl/kotlin/ktor/02_engines_configuration_modules.md)
      - [Ktor 라우팅, 요청과 응답](./technology/pl/kotlin/ktor/03_routing_requests_responses.md)
      - [Ktor 플러그인과 Content Negotiation](./technology/pl/kotlin/ktor/04_plugins_and_content_negotiation.md)
      - [Ktor 인증과 세션](./technology/pl/kotlin/ktor/05_authentication_and_sessions.md)
      - [Ktor WebSocket과 정적 콘텐츠](./technology/pl/kotlin/ktor/06_websockets_and_static_content.md)
      - [Ktor StatusPages, 테스트, 배포](./technology/pl/kotlin/ktor/07_status_pages_testing_deployment.md)

      </details>

    </details>
  - <details><summary><b>lean</b></summary>

    - <details><summary><b>lean-language</b></summary>

      - [Lean 4 소개, elaboration, 상호작용](./technology/pl/lean/lean-language/01_introduction_elaboration_and_interaction.md)
      - [Lean 4 타입 체계, module, namespace](./technology/pl/lean/lean-language/02_type_system_modules_and_namespaces.md)
      - [Lean 4 definition, axiom, attribute, typeclass, coercion](./technology/pl/lean/lean-language/03_definitions_typeclasses_and_coercions.md)
      - [Lean 4 term과 runtime](./technology/pl/lean/lean-language/04_terms_and_runtime.md)
      - [Lean 4 proof tactic과 자동화](./technology/pl/lean/lean-language/05_proofs_tactics_and_automation.md)
      - [Lean 4 functor, monad, proposition](./technology/pl/lean/lean-language/06_monads_and_propositions.md)
      - [Lean 4 기본 타입과 컬렉션](./technology/pl/lean/lean-language/07_basic_types_and_collections.md)
      - [Lean 4 IO와 iterator](./technology/pl/lean/lean-language/08_io_and_iterators.md)
      - [Lean 4 macro, build, tooling](./technology/pl/lean/lean-language/09_macros_build_and_tooling.md)

      </details>

    </details>
  - <details><summary><b>php</b></summary>

    - [PHP 시작하기와 기본 문법](./technology/pl/php/01_getting_started_and_basic_syntax.md)
    - [PHP 타입](./technology/pl/php/02_types.md)
    - [PHP 변수와 상수](./technology/pl/php/03_variables_and_constants.md)
    - [PHP 표현식, 연산자, 제어 구조](./technology/pl/php/04_expressions_operators_control_structures.md)
    - [PHP 함수와 참조](./technology/pl/php/05_functions_and_references.md)
    - [클래스와 객체 기초](./technology/pl/php/06_classes_and_objects_basics.md)
    - [PHP 클래스와 객체 (2) - 트레이트, 익명 클래스, 매직 메서드, 직렬화](./technology/pl/php/07_classes_and_objects_advanced.md)
    - [PHP 네임스페이스, 에러 처리, 예외, 제너레이터](./technology/pl/php/08_namespaces_errors_exceptions_generators.md)
    - [PHP 사전 정의 변수와 주요 기능 (Predefined Variables, Features)](./technology/pl/php/09_predefined_variables_and_features.md)
    - [PHP 문자열 함수](./technology/pl/php/10_string_functions.md)
    - [PHP 배열 함수와 PDO](./technology/pl/php/11_array_functions_and_pdo.md)
    - [PHP 5.6에서 7.0으로 이전](./technology/pl/php/12_migration_5_6_to_7_0.md)

    </details>
  - <details><summary><b>rust</b></summary>

    - <details><summary><b>rust-language</b></summary>

      - [러스트 시작하기와 숫자 맞추기 게임](./technology/pl/rust/rust-language/01_getting_started.md)
      - [러스트 일반적인 프로그래밍 개념과 소유권](./technology/pl/rust/rust-language/02_concepts_and_ownership.md)
      - [러스트 구조체, 열거형, 패턴 매칭](./technology/pl/rust/rust-language/03_structs_enums_pattern_matching.md)
      - [러스트 패키지, 크레이트, 모듈과 컬렉션](./technology/pl/rust/rust-language/04_modules_and_collections.md)
      - [러스트 오류 처리, 제네릭, 트레이트, 라이프타임](./technology/pl/rust/rust-language/05_error_handling_generics_traits.md)
      - [러스트 테스트 작성과 I/O 프로젝트](./technology/pl/rust/rust-language/06_testing_and_io_project.md)
      - [러스트 함수형 언어의 특징과 Cargo](./technology/pl/rust/rust-language/07_functional_features_and_cargo.md)
      - [러스트 스마트 포인터, 동시성, Async/Await](./technology/pl/rust/rust-language/08_smart_pointers_concurrency_async.md)
      - [러스트 객체 지향, 패턴과 매칭, unsafe](./technology/pl/rust/rust-language/09_oop_patterns_unsafe.md)
      - [모듈성과 에러 처리 개선을 위한 리팩토링](./technology/pl/rust/rust-language/book/01_ch12-03-improving-error-handling-and-modularity.md)

      </details>

    </details>
  - <details><summary><b>scala</b></summary>

    - <details><summary><b>akka</b></summary>

      - [Akka 시작하기와 튜토리얼](./technology/pl/scala/akka/01_getting_started_and_tutorial.md)
      - [Akka Typed Actors](./technology/pl/scala/akka/02_actors.md)
      - [Akka 클러스터](./technology/pl/scala/akka/03_cluster.md)
      - [Akka 원격 통신과 직렬화](./technology/pl/scala/akka/04_remoting_and_serialization.md)
      - [Akka 영속성](./technology/pl/scala/akka/05_persistence.md)
      - [Akka Streams](./technology/pl/scala/akka/06_streams.md)
      - [Akka 디스커버리와 유틸리티](./technology/pl/scala/akka/07_discovery_and_utilities.md)
      - [Akka 패키징, 배포, 운영과 프로젝트 정보](./technology/pl/scala/akka/08_packaging_deploy_project_info.md)

      </details>
    - <details><summary><b>caliban</b></summary>

      - [Caliban 소개와 첫 GraphQL 서버](./technology/pl/scala/caliban/01_getting_started.md)
      - [스키마 유도와 서버 코드 생성](./technology/pl/scala/caliban/02_schema_and_codegen.md)
      - [HTTP 연동과 쿼리 실행](./technology/pl/scala/caliban/03_http_and_query_execution.md)
      - [페더레이션, 페이지네이션과 스키마 보고](./technology/pl/scala/caliban/04_federation_and_relay.md)
      - [게이트웨이와 분산 쿼리 실행](./technology/pl/scala/caliban/05_gateway.md)
      - [타입 안전한 GraphQL 클라이언트](./technology/pl/scala/caliban/06_client.md)
      - [스키마 도구와 변경 비교](./technology/pl/scala/caliban/07_tools.md)

      </details>
    - <details><summary><b>scala-language</b></summary>

      - [Scala 타입 계층과 컬렉션 아키텍처](./technology/pl/scala/scala-language/01_type_hierarchy_and_collections_overview.md)
      - [Scala 시퀀스, Set, Map](./technology/pl/scala/scala-language/02_sequences_sets_maps.md)
      - [Scala 컬렉션 변환, 집계, 정렬 연산](./technology/pl/scala/scala-language/03_collection_operations.md)
      - [Scala 이터레이터, 뷰, LazyList와 동등성, 성능](./technology/pl/scala/scala-language/04_iterators_views_equality.md)
      - [Scala 문자열과 정규 표현식](./technology/pl/scala/scala-language/05_strings_and_regex.md)
      - [Scala 패턴 매칭, 함수형 에러 처리, Future와 Promise](./technology/pl/scala/scala-language/06_pattern_matching_and_error_handling.md)
      - [Java 컬렉션 변환과 커스텀 컬렉션 구현](./technology/pl/scala/scala-language/07_java_interop_and_custom_collections.md)
      - <details><summary><b>collection</b></summary>

        - [Scala 컬렉션 가이드 (scala.collection)](./technology/pl/scala/scala-language/collection/README.md)
        - [Scala 컬렉션 서론과 가변, 불변 컬렉션](./technology/pl/scala/scala-language/collection/01_introduction_and_mutability.md)
        - [Iterable 트레이트와 시퀀스 트레이트](./technology/pl/scala/scala-language/collection/02_iterable_and_sequences.md)
        - [집합과 맵](./technology/pl/scala/scala-language/collection/03_sets_and_maps.md)
        - [구체적인 불변, 가변 컬렉션 클래스](./technology/pl/scala/scala-language/collection/04_concrete_collection_classes.md)
        - [배열과 문자열](./technology/pl/scala/scala-language/collection/05_arrays_and_strings.md)
        - [성능 특성과 동등성](./technology/pl/scala/scala-language/collection/06_performance_and_equality.md)
        - [뷰와 이터레이터](./technology/pl/scala/scala-language/collection/07_views_and_iterators.md)
        - [컬렉션 처음부터 만들기와 Java 컬렉션 변환](./technology/pl/scala/scala-language/collection/08_creating_and_converting.md)

        </details>
      - <details><summary><b>syntax</b></summary>

        - [Scala 핵심 개념 선행 학습과 Scala 3 개요](./technology/pl/scala/scala-language/syntax/01_prerequisites_and_overview.md)
        - [Scala 3 컨텍스트 추상화: given/using, 확장 메서드, 타입 클래스](./technology/pl/scala/scala-language/syntax/02_contextual_abstractions.md)
        - [Scala 3 새로운 타입, 열거형, 대수적 데이터 타입](./technology/pl/scala/scala-language/syntax/03_new_types_enums_adts.md)
        - [Scala 3 기타 새 기능: 모델링과 문법](./technology/pl/scala/scala-language/syntax/04_other_new_features.md)
        - [Scala 3 메타프로그래밍: inline과 매크로](./technology/pl/scala/scala-language/syntax/05_metaprogramming.md)
        - [Scala 3 변경, 삭제된 기능](./technology/pl/scala/scala-language/syntax/06_changed_and_dropped_features.md)
        - [Scala 2에서 Scala 3로 마이그레이션](./technology/pl/scala/scala-language/syntax/07_migration.md)

        </details>

      </details>
    - [gRPC Scala 클라이언트 (ScalaPB + ZIO gRPC)](./technology/pl/scala/scalapb/01_client.md)
    - <details><summary><b>shardcake</b></summary>

      - [Shardcake 시작하기](./technology/pl/scala/shardcake/01_getting_started.md)
      - [Shardcake 아키텍처](./technology/pl/scala/shardcake/02_architecture.md)
      - [Shardcake 설정](./technology/pl/scala/shardcake/03_configuration.md)
      - [Shardcake 커스터마이징](./technology/pl/scala/shardcake/04_customization.md)
      - [Shardcake 메트릭](./technology/pl/scala/shardcake/05_metrics.md)
      - [Shardcake FAQ](./technology/pl/scala/shardcake/06_faq.md)

      </details>
    - <details><summary><b>zio</b></summary>

      - [ZIO 소개와 Effect 기본](./technology/pl/scala/zio/01_introduction_and_effects.md)
      - [ZIO 에러 관리와 리소스 관리](./technology/pl/scala/zio/02_error_and_resource_management.md)
      - [ZIO 핵심 데이터 타입](./technology/pl/scala/zio/03_core_data_types.md)
      - [ZIO 의존성 주입: ZEnvironment와 ZLayer](./technology/pl/scala/zio/04_dependency_injection.md)
      - [ZIO 상태 관리](./technology/pl/scala/zio/05_state_management.md)
      - [ZIO 동시성: 파이버와 프리미티브](./technology/pl/scala/zio/06_concurrency.md)
      - [ZIO STM과 스케줄링, 재시도](./technology/pl/scala/zio/07_stm_and_scheduling.md)
      - [ZIO 스트리밍](./technology/pl/scala/zio/08_streaming.md)
      - [ZIO 테스팅과 메트릭, 관찰 가능성](./technology/pl/scala/zio/09_testing_and_metrics.md)

      </details>

    </details>
  - <details><summary><b>typescript</b></summary>

    - [gRPC JavaScript / TypeScript 클라이언트 (@grpc/grpc-js)](./technology/pl/typescript/grpc-js/01_client.md)
    - <details><summary><b>typescript-language</b></summary>

      - [TypeScript 시작하기](./technology/pl/typescript/typescript-language/01_get_started.md)
      - [TypeScript 기본 사항, 일상적인 타입, 내로잉](./technology/pl/typescript/typescript-language/02_basics_everyday_types_narrowing.md)
      - [TypeScript 함수, 객체 타입, 클래스](./technology/pl/typescript/typescript-language/03_functions_objects_classes.md)
      - [TypeScript 타입 조작과 모듈](./technology/pl/typescript/typescript-language/04_type_manipulation_and_modules.md)
      - [TypeScript 선언 파일과 타입 시스템 레퍼런스](./technology/pl/typescript/typescript-language/05_declaration_files_and_type_system.md)
      - [TypeScript 언어 레퍼런스](./technology/pl/typescript/typescript-language/06_language_reference.md)
      - [TypeScript JSX, 데코레이터, 믹스인과 JavaScript 연동](./technology/pl/typescript/typescript-language/07_jsx_decorators_and_javascript.md)
      - [TypeScript 표준 라이브러리, Promise, 컬렉션, 이터레이터 타입](./technology/pl/typescript/typescript-language/08_stdlib_types_async_collections.md)
      - [TypeScript 배열, 튜플, 문자열, 숫자, JSON, 정규식, DOM 타입](./technology/pl/typescript/typescript-language/09_stdlib_types_array_string_dom.md)

      </details>
    - <details><summary><b>zod</b></summary>

      - [Zod 소개와 기본 사용법](./technology/pl/typescript/zod/01_intro_and_basics.md)
      - [Zod 스키마 정의 1: 원시 타입과 문자열](./technology/pl/typescript/zod/02_schemas_primitives.md)
      - [Zod 스키마 정의 2: 객체와 컬렉션](./technology/pl/typescript/zod/03_schemas_objects_collections.md)
      - [Zod 스키마 정의 3: 정제, 변환, 코덱](./technology/pl/typescript/zod/04_refinements_transforms_codecs.md)
      - [Zod 에러 커스터마이징과 포맷팅](./technology/pl/typescript/zod/05_errors.md)
      - [Zod 메타데이터와 JSON Schema](./technology/pl/typescript/zod/06_metadata_and_json_schema.md)
      - [Zod 패키지 구성, 컴파일, 생태계](./technology/pl/typescript/zod/07_packages_and_compile.md)
      - [Zod 4 릴리스와 마이그레이션](./technology/pl/typescript/zod/08_zod4_migration.md)

      </details>

    </details>

  </details>
- <details><summary><b>security</b></summary>

  - <details><summary><b>encryption</b></summary>

    - [AEAD (Authenticated Encryption with Associated Data)](./technology/security/encryption/00_aead.md)
    - [갈루아/카운터 모드 (Galois/Counter Mode, GCM)](./technology/security/encryption/01_galois_counter_mode.md)
    - [ChaCha20-Poly1305](./technology/security/encryption/02_chacha20_poly1305.md)
    - [ML-KEM (Module-Lattice-Based Key-Encapsulation Mechanism)](./technology/security/encryption/03_ml_kem.md)

    </details>

  </details>

</details>
