# 뷰와 이터레이터

## 뷰 (Views)

> 원문: <https://docs.scala-lang.org/overviews/collections-2.13/views.html>

컬렉션의 `map`, `filter`, `++`처럼 컬렉션을 받아 새로운 컬렉션을 만드는 메서드를 변환자(transformer)라고 부른다. 변환자는 결과를 언제 계산하느냐에 따라 두 방식으로 구현할 수 있다.

- 엄격한(strict) 방식: 변환자의 결과로 모든 요소를 갖춘 새 컬렉션을 즉시 생성
- 비엄격(non-strict), 지연(lazy) 방식: 결과 컬렉션에 대한 프록시(proxy)만 만들고, 실제 요소는 요청될 때 비로소 생성

- 비엄격 변환자의 예: 지연 map 연산 구현

```scala
// Scala 2
def lazyMap[T, U](iter: Iterable[T], f: T => U) = new Iterable[U] {
  def iterator = iter.iterator.map(f)
}
```

```scala
// Scala 3
def lazyMap[T, U](iter: Iterable[T], f: T => U) = new Iterable[U]:
  def iterator = iter.iterator.map(f)
```

`lazyMap`은 `iter`의 모든 요소를 순회하지 않고 새 `Iterable`을 만든다. 함수 `f`는 그 `Iterable`의 `iterator`에서 요소를 요청할 때 적용된다. 이처럼 계산을 실제로 필요한 순간까지 미루는 실행 전략을 지연 평가(lazy evaluation)라고 한다.

- 스칼라 컬렉션은 기본적으로 모든 변환자가 엄격하게 동작
- 유일한 예외는 모든 변환자 메서드를 지연 방식으로 구현하는 `LazyList`
- 컬렉션 뷰(view)를 이용하면 어떤 컬렉션이든 지연 컬렉션으로 바꾸고 다시 되돌릴 수 있음
- 뷰는 어떤 기반 컬렉션(base collection)을 대표하되 모든 변환자를 지연 방식으로 구현하는 특별한 컬렉션

- 컬렉션에서 그 뷰로 전환하려면 `view` 메서드 사용
  - `xs`가 컬렉션이면 `xs.view`는 같은 컬렉션이되 모든 변환자가 지연 방식으로 구현된 것
- 뷰에서 엄격한 컬렉션으로 되돌아가려면 엄격한 컬렉션 팩토리(factory)를 인자로 하는 `to` 변환 연산 사용(예: `xs.view.to(List)`)

- Int의 벡터에 두 함수를 연달아 map 하는 예

```scala
// Scala 2
scala> val v = Vector(1 to 10: _*)
val v: scala.collection.immutable.Vector[Int] =
  Vector(1, 2, 3, 4, 5, 6, 7, 8, 9, 10)

scala> v.map(_ + 1).map(_ * 2)
val res5: scala.collection.immutable.Vector[Int] =
  Vector(4, 6, 8, 10, 12, 14, 16, 18, 20, 22)
```

```scala
// Scala 3
scala> val v = Vector((1 to 10)*)
val v: scala.collection.immutable.Vector[Int] =
  Vector(1, 2, 3, 4, 5, 6, 7, 8, 9, 10)

scala> v.map(_ + 1).map(_ * 2)
val res5: scala.collection.immutable.Vector[Int] =
  Vector(4, 6, 8, 10, 12, 14, 16, 18, 20, 22)
```

`v map (_ + 1)`은 새 벡터를 만들고, 두 번째 `map (_ * 2)`는 그 벡터에서 다시 최종 벡터를 만든다. 두 함수를 합성해 `map`을 한 번만 수행하면 중간 벡터를 만들지 않아 더 빠른 경우가 많다. 하지만 각 변환이 서로 다른 프로그램 모듈에 있다면 이를 합치기 위해 모듈성(modularity)을 해쳐야 할 수 있다.

뷰를 사용하면 변환을 나눠 둔 채로 중간 결과의 생성을 피할 수 있다. 먼저 벡터를 뷰로 바꾸고 변환을 적용한 뒤, 마지막에 벡터로 강제(force)한다.

```scala
scala> val w = v.view.map(_ + 1).map(_ * 2).to(Vector)
val w: scala.collection.immutable.Vector[Int] =
  Vector(4, 6, 8, 10, 12, 14, 16, 18, 20, 22)
```

- 이 연산을 단계별로 나누면 다음과 같음

```scala
scala> val vv = v.view
val vv: scala.collection.IndexedSeqView[Int] = IndexedSeqView(<not computed>)
```

- `v.view`를 적용하면 `IndexedSeqView[Int]`, 즉 지연 평가되는 `IndexedSeq[Int]`를 얻음
- `LazyList`와 마찬가지로 뷰의 `toString` 연산은 뷰의 요소를 강제하지 않으므로, `vv`의 내용이 `IndexedSeqView(<not computed>)`로 표시됨

- 뷰에 첫 번째 `map`을 적용

```scala
scala> vv.map(_ + 1)
val res13: scala.collection.IndexedSeqView[Int] = IndexedSeqView(<not computed>)
```

- `map`의 결과는 또 다른 `IndexedSeqView[Int]` 값
- 이 값은 벡터 `v`에 함수 `(_ + 1)`로 `map`을 적용해야 한다는 사실을 기록해 두는 래퍼(wrapper)이며, 뷰가 강제되기 전까지는 그 map을 실제로 적용하지 않음

- 마지막 결과에 두 번째 `map`을 적용

```scala
scala> res13.map(_ * 2)
val res14: scala.collection.IndexedSeqView[Int] = IndexedSeqView(<not computed>)
```

이 결과를 강제하면 다음과 같다.

```scala
scala> res14.to(Vector)
val res15: scala.collection.immutable.Vector[Int] =
    Vector(4, 6, 8, 10, 12, 14, 16, 18, 20, 22)
```

기록해 둔 두 함수는 `to`가 실행될 때 함께 적용되므로 중간 벡터 없이 최종 벡터만 생성한다. 요소가 수백만 개인 컬렉션에 변환을 세 번 연결한다면, 엄격한 평가에서는 수백만 개짜리 임시 컬렉션 두 개를 만들고 버려야 한다. 뷰는 변환을 기록해 두었다가 한 번의 순회로 처리하므로, 코드를 모듈별로 나눠도 함수를 합성해 `map`을 한 번 수행하는 것과 같은 효율을 얻는다.

- 일반적으로 뷰에 적용된 변환 연산은 결코 새 자료 구조를 만들지 않음
- 뷰의 요소에 접근할 때는 기저 자료 구조(underlying data structure)의 요소를 사실상 가능한 한 최소한으로만 순회
- 따라서 뷰는 다음 성질을 가짐
  - 변환자는 `O(1)` 복잡도를 가짐
  - 요소 접근 연산은 기저 자료 구조와 같은 복잡도를 가짐(예: `IndexedSeqView`에서 인덱스 접근은 상수 시간, 그 외에는 선형 시간)

- 이 규칙에도 예외는 있다. 예를 들어 `sorted`는 두 성질을 동시에 만족할 수 없다.
  - 최솟값 요소를 찾으려면 기저 컬렉션 전체를 순회해야 함
  - 그 순회가 `sorted` 호출 시점에 일어나면 첫 번째 성질이 깨짐(`sorted`가 뷰에서 지연 동작하지 않게 됨)
  - 반대로 결과 뷰의 요소에 접근하는 시점에 일어나면 두 번째 성질이 깨짐
- 이런 연산은 첫 번째 성질을 포기하며, "항상 컬렉션 요소를 강제한다(always forcing the collection elements)"라고 문서화됨

- 뷰를 사용하는 주된 이유는 성능이다. 중간 결과 생성을 피할 수 있어 절약 효과가 상당히 클 수 있다.
- 또 다른 예: 단어 목록에서 첫 번째 회문(palindrome, 거꾸로 읽어도 같은 단어)을 찾는 문제

```scala
def isPalindrome(x: String) = x == x.reverse
def findPalindrome(s: Seq[String]) = s.find(isPalindrome)
```

- 아주 긴 단어 시퀀스 `words`에서 처음 백만 개 단어 안에서 회문을 찾고자 함
- `findPalindrome` 정의를 재사용하는 방법

```scala
val palindromes = findPalindrome(words.take(1000000))
```

- 이 코드는 "시퀀스의 처음 백만 개 단어를 취한다"와 "그 안에서 회문을 찾는다"라는 두 관심사를 분리
- 단점: 시퀀스의 첫 단어가 이미 회문이라 해도, 항상 백만 개 단어로 이루어진 중간 시퀀스를 생성. 최악의 경우 이후에 전혀 확인하지 않을 999,999개의 단어까지 중간 결과로 복사될 수 있음
- 많은 프로그래머가 이런 경우 특화 버전을 따로 작성하지만, 뷰가 있으면 불필요

```scala
val palindromes = findPalindrome(words.view.take(1000000))
```

- 이 코드는 앞서와 똑같이 관심사를 분리하면서도, 백만 개 요소짜리 시퀀스 대신 가벼운 뷰 객체 하나만 생성

- 뷰가 있어도 엄격한 컬렉션이 필요한 이유
  - 이유 1: 지연 컬렉션의 성능이 엄격한 컬렉션보다 항상 유리한 것은 아님. 컬렉션 크기가 작을 때는 뷰에서 클로저(closure)를 만들고 적용하는 데 드는 추가 오버헤드가 중간 자료 구조를 피해서 얻는 이득보다 큰 경우가 많음
  - 이유 2(더 중요): 지연된 연산에 부수 효과(side effect)가 있으면 뷰의 평가가 매우 혼란스러워질 수 있음

- 주의: 뷰는 요소에 접근할 때마다 저장해 둔 함수들을 다시 적용하므로, 같은 뷰를 여러 번 순회하면 변환 계산도 그만큼 반복됨
  - 중간 컬렉션 생성 비용이 클 때(큰 컬렉션, 긴 변환 체인, 일부 요소만 소비)는 뷰가 유리하지만, 작은 컬렉션이나 결과를 여러 번 재사용하는 경우에는 엄격한 컬렉션이 오히려 나음

- 2.8 이전 버전의 스칼라 사용자들이 실제로 혼란을 겪은 사례가 있다. 당시에는 `Range`가 지연 방식이어서 사실상 뷰처럼 동작했다.
- 사람들은 이런 식으로 여러 개의 액터(actor)를 만들려 했음

```scala
// Scala 2
val actors = for (i <- 1 to 10) yield actor { ... }
```

```scala
// Scala 3
val actors = for i <- 1 to 10 yield actor { ... }
```

- `actor` 메서드는 뒤따르는 중괄호 안의 코드로 액터를 만들고 시작해야 했지만, 이후에 어느 액터도 실행되지 않았다.
- 위 for 표현식은 다음과 같은 map 적용과 동등

```scala
val actors = (1 to 10).map(i => actor { ... })
```

- 이전 버전에서는 `(1 to 10)`이 만드는 범위(range)가 뷰처럼 동작했으므로 map의 결과 역시 뷰
- 어떤 요소도 계산되지 않았고, 그 결과 어떤 액터도 만들어지지 않음
- 표현식 전체의 범위를 강제했다면 액터가 만들어졌겠으나, 액터를 실행하기 위해 그렇게 해야 한다는 것은 직관적이지 않음

- 이런 뜻밖의 상황을 피하기 위해, 현재의 스칼라 컬렉션 라이브러리는 더 일관된 규칙을 따름
- 지연 리스트(lazy list)와 뷰를 제외한 모든 컬렉션은 엄격
- 엄격한 컬렉션에서 지연 컬렉션으로 가는 유일한 방법은 `view` 메서드, 되돌아오는 유일한 방법은 `to`
- 따라서 위 `actors` 정의는 이제 기대한 대로 액터 10개를 만들고 시작
- 예전처럼 동작하게 하려면 명시적으로 `view` 메서드 호출을 추가해야 함

```scala
// Scala 2
val actors = for (i <- (1 to 10).view) yield actor { ... }
```

```scala
// Scala 3
val actors = for i <- (1 to 10).view yield actor { ... }
```

이 예제처럼 부수 효과를 만드는 연산을 뷰에 넣으면, 효과가 발생하는 시점도 요소를 소비하는 시점에 따라 달라진다. 이런 혼란을 피하려면 뷰의 컬렉션 변환에는 부수 효과가 없는 순수 함수형(purely functional) 코드를 사용하는 편이 좋다.

## 이터레이터 (Iterators)

> 원문: <https://docs.scala-lang.org/overviews/collections-2.13/iterators.html>

- 이터레이터(iterator)는 컬렉션이 아니라, 컬렉션의 원소에 하나씩 접근하는 방법
- 이터레이터 `it`의 두 가지 기본 연산은 `next`와 `hasNext`
  - `it.next()`를 호출하면 이터레이터의 다음 원소를 반환하면서 이터레이터의 상태를 앞으로 전진
  - 같은 이터레이터에서 `next`를 다시 호출하면, 이전에 반환된 원소의 바로 다음 원소를 내어 줌
  - 더 이상 반환할 원소가 없으면 `next` 호출은 `NoSuchElementException`을 던짐
  - 반환할 원소가 더 남아 있는지는 [Iterator](https://www.scala-lang.org/api/2.13.18/scala/collection/Iterator.html)의 `hasNext` 메서드로 확인

- 참고: 이터레이터는 어디까지 읽었는지를 상태로 갖고 한 방향으로만 움직이는 읽기 커서
  - 한 번 지나간 원소로 되돌아갈 수 없고, 끝까지 읽은 이터레이터는 다시 쓸 수 없음

- 이터레이터 `it`이 반환하는 모든 원소를 차례로 순회하는 가장 직접적인 방법은 while 반복문

```scala
// Scala 2
while (it.hasNext)
  println(it.next())
```

```scala
// Scala 3
while it.hasNext do
  println(it.next())
```

- Scala의 이터레이터는 `Iterable`과 `Seq` 클래스에서 볼 수 있는 대부분의 메서드에 대응하는 메서드도 제공
- 예: 이터레이터가 반환하는 각 원소에 대해 주어진 프로시저를 실행하는 `foreach` 메서드를 쓰면 위 반복문을 다음처럼 줄일 수 있음

```scala
// Scala 2와 3
it.foreach(println)
```

- `foreach`, `map`, `withFilter`, `flatMap`이 들어간 표현식은 for 표현식(for-expression)이라는 대체 문법으로도 쓸 수 있음. 다음은 이터레이터가 반환하는 모든 원소를 출력하는 또 다른 방법

```scala
// Scala 2
for (elem <- it) println(elem)
```

```scala
// Scala 3
for elem <- it do println(elem)
```

- 이터레이터의 `foreach` 메서드는 이터러블(iterable) 컬렉션의 같은 메서드와 다르게 동작
  - 이터레이터에서 `foreach`를 호출하면, 실행이 끝났을 때 이터레이터가 끝 지점에 놓임. 같은 이터레이터에서 `next`를 다시 호출하면 `NoSuchElementException` 발생
  - 반면 컬렉션에서 `foreach`를 호출하면 컬렉션의 원소 개수는 그대로 유지됨(전달한 함수가 원소를 추가, 제거하는 경우는 예외지만, 뜻밖의 결과를 낳을 수 있어 권장하지 않음)

- `Iterator`가 `Iterable`과 공유하는 다른 연산도 같은 성질을 갖는다. 예를 들어 `map`은 새 이터레이터를 반환한다.

```scala
scala> val it = Iterator("a", "number", "of", "words")
val it: Iterator[java.lang.String] = <iterator>

scala> it.map(_.length)
val res1: Iterator[Int] = <iterator>

scala> it.hasNext
val res2: Boolean = true

scala> res1.foreach(println)
1
6
2
5

scala> it.hasNext
val res4: Boolean = false
```

- `it.map`을 호출한 직후에는 이터레이터 `it`이 끝까지 전진하지 않았지만, `res1.foreach` 호출로 결과 이터레이터를 순회하면 `it`도 함께 순회되어 끝까지 전진

- `dropWhile`도 특정 성질을 가진 첫 원소를 찾는 데 사용할 수 있다.
- 위 이터레이터에서 글자가 두 개 이상인 첫 번째 단어를 찾는 예

```scala
scala> val it = Iterator("a", "number", "of", "words")
val it: Iterator[java.lang.String] = <iterator>

scala> it.dropWhile(_.length < 2)
val res4: Iterator[java.lang.String] = <iterator>

scala> res4.next()
val res5: java.lang.String = number
```

- `dropWhile`을 호출하는 것만으로는 `it`이 전진하지 않지만, `res4`를 소비하면 `it`도 함께 전진한다. `res4.next()`가 "number"를 반환한 뒤에는 `it`도 "number"를 지나 "of"를 가리킨다.
- 이 시점부터 `res4`는 `it`에서 원소를 그대로 꺼내므로, 남은 원소는 둘 중 어느 쪽에서 꺼내든 양쪽 모두에서 소비됨

`map`이나 `dropWhile`이 새 이터레이터를 반환해도 원본을 보존하는 것은 아니다. 반환된 이터레이터는 대개 원본을 감싸고 있으므로 결과를 소비하면 원본도 함께 소비된다. 컬렉션의 `map`과 이 점이 다르기 때문에, 이터레이터에 메서드를 호출한 뒤에는 원본을 다시 사용하지 않는 편이 안전하다.

같은 원소를 두 번 사용해야 한다면 변환 전에 `duplicate`로 복제할 수 있다. 반환된 두 이터레이터는 각각 바탕 이터레이터 `it`과 같은 원소들을 내어 준다.

```scala
scala> val (words, ns) = Iterator("a", "number", "of", "words").duplicate
val words: Iterator[String] = <iterator>
val ns: Iterator[String] = <iterator>

scala> val shorts = words.filter(_.length < 3).toList
val shorts: List[String] = List(a, of)

scala> val count = ns.map(_.length).sum
val count: Int = 14
```

- 두 이터레이터는 독립적으로 동작하므로 한쪽을 전진시켜도 다른 쪽에는 영향을 주지 않는다. 따라서 각각에 임의의 메서드를 호출해 파괴적으로 변형해도 된다.
- 내부 버퍼링(buffering)을 통해 같은 원소를 두 번 순회하는 듯한 효과를 얻는다.
- 바탕 이터레이터 `it`은 직접 사용할 수 없으며 버려야 함

Scala 컬렉션 라이브러리는 이터레이터와 컬렉션이 모두 순회 가능한 대상이라는 점을 [IterableOnce](https://www.scala-lang.org/api/2.13.18/scala/collection/IterableOnce.html)라는 추상화로 나타낸다.

  - `IterableOnce`는 [Iterable](https://www.scala-lang.org/api/2.13.18/scala/collection/Iterable.html)과 [Iterator](https://www.scala-lang.org/api/2.13.18/scala/collection/Iterator.html)의 공통 상위 클래스
  - `IterableOnce[A]`에는 `iterator: Iterator[A]`와 `knownSize: Int`, 그리고 Java 스트림 변환 등에 쓰는 `stepper` 메서드만 있음
  - `IterableOnce` 객체가 실제로 `Iterator`라면 그 `iterator` 연산은 항상 현재 상태 그대로의 자기 자신을 반환, `Iterable`이라면 `iterator` 연산은 항상 새 `Iterator`를 반환
  - `IterableOnce`는 이터레이터와 컬렉션을 모두 받는 메서드의 인자 타입으로 흔히 쓰인다. 예를 들어 `Iterable`의 이어 붙이기 메서드 `concat`은 `IterableOnce`를 받으므로 이터레이터에서 오는 원소든 컬렉션에서 오는 원소든 이어 붙일 수 있다.

- 이 추상화가 없다면 `concat`을 컬렉션용과 이터레이터용으로 따로 만들어야 하므로 API가 중복된다.
- 이름의 Once는 둘 다 적어도 한 번의 순회를 보장한다는 뜻이다. `Iterator`는 딱 한 번, `Iterable`은 여러 번 순회할 수 있다.

#### Iterator 클래스의 연산 (Operations in class Iterator)

- 추상 메서드
  - `it.next()`: 이터레이터의 다음 원소를 반환하고 그 원소를 지나 전진
  - `it.hasNext`: `it`이 원소를 하나 더 반환할 수 있으면 `true`를 반환
- 변형
  - `it.buffered`: `it`의 모든 원소를 반환하는 버퍼 이터레이터(buffered iterator)
  - `it.grouped(size)`: `it`이 반환하는 원소들을 고정 크기 시퀀스 "덩어리(chunk)"로 내어 주는 이터레이터
  - `it.sliding(size)`: `it`이 반환하는 원소들을 고정 크기로 미끄러지는 창(sliding window)을 나타내는 시퀀스로 내어 주는 이터레이터
- 복제
  - `it.duplicate`: 각각 독립적으로 `it`의 모든 원소를 반환하는 이터레이터 한 쌍
- 덧붙이기
  - `it.concat(jt)` 또는 `it ++ jt`: 이터레이터 `it`이 반환하는 모든 원소에 이어서, 이터레이터 `jt`가 반환하는 모든 원소를 반환하는 이터레이터
  - `it.padTo(len, x)`: 먼저 `it`의 모든 원소를 반환하고, 그 뒤로 전체 길이가 `len`개가 될 때까지 `x`의 복사본을 이어서 반환하는 이터레이터
- 맵
  - `it.map(f)`: `it`이 반환하는 모든 원소에 함수 `f`를 적용하여 얻은 이터레이터
  - `it.flatMap(f)`: `it`의 모든 원소에 이터레이터를 반환하는 함수 `f`를 적용한 뒤 그 결과들을 이어 붙여 얻은 이터레이터
  - `it.collect(f)`: `it`의 원소 중 부분 함수(partial function) `f`가 정의된 원소마다 `f`를 적용하고 그 결과를 모아 얻은 이터레이터
- 변환
  - `it.toArray`: `it`이 반환하는 원소들을 배열(array)에 모음
  - `it.toList`: `it`이 반환하는 원소들을 리스트(list)에 모음
  - `it.toIterable`: `it`이 반환하는 원소들을 이터러블에 모음
  - `it.toSeq`: `it`이 반환하는 원소들을 시퀀스에 모음
  - `it.toIndexedSeq`: `it`이 반환하는 원소들을 인덱스 시퀀스(indexed sequence)에 모음
  - `it.toLazyList`: `it`이 반환하는 원소들을 지연 리스트(lazy list)에 모음
  - `it.toSet`: `it`이 반환하는 원소들을 집합(set)에 모음
  - `it.toMap`: `it`이 반환하는 키/값 쌍들을 맵(map)에 모음
- 복사
  - `it.copyToArray(arr, s, n)`: `it`이 반환하는 원소를 최대 `n`개까지 배열 `arr`의 인덱스 `s`부터 복사
    - 마지막 두 인자는 선택 사항
- 크기 정보
  - `it.isEmpty`: 이터레이터가 비어 있는지 검사(`hasNext`의 반대)
  - `it.nonEmpty`: 컬렉션에 원소가 있는지 검사(`hasNext`의 별칭)
  - `it.size`: `it`이 반환하는 원소의 개수
    - 주의: 이 연산 뒤에 `it`은 끝 지점에 놓임
  - `it.length`: `it.size`와 같음
  - `it.knownSize`: 이터레이터의 상태를 변경하지 않고도 알 수 있는 경우의 원소 개수, 그렇지 않으면 `-1`
- 원소 조회, 인덱스 검색
  - `it.find(p)`: `it`이 반환하는 원소 중 `p`를 만족하는 첫 번째 원소를 담은 옵션(option), 조건에 맞는 원소가 없으면 `None`. 주의: 이터레이터는 그 원소의 다음 위치로, 찾지 못한 경우에는 끝으로 전진
  - `it.indexOf(x)`: `it`이 반환하는 원소 중 `x`와 같은 첫 번째 원소의 인덱스
    - 주의: 이터레이터는 이 원소의 위치를 지나 전진
  - `it.indexWhere(p)`: `it`이 반환하는 원소 중 `p`를 만족하는 첫 번째 원소의 인덱스
    - 주의: 이터레이터는 이 원소의 위치를 지나 전진
- 부분 이터레이터
  - `it.take(n)`: `it`의 처음 `n`개 원소를 반환하는 이터레이터
    - 주의: `it`은 `n`번째 원소의 다음 위치로 전진하거나, 원소가 `n`개보다 적으면 끝으로 전진
  - `it.drop(n)`: `it`의 `(n+1)`번째 원소부터 시작하는 이터레이터
    - 주의: `it`도 같은 위치로 전진
  - `it.slice(m,n)`: `it`이 반환하는 원소 중 `m`번째 원소부터 시작해 `n`번째 원소 직전까지의 조각(slice)을 반환하는 이터레이터
  - `it.takeWhile(p)`: 조건 `p`가 참인 동안 `it`의 원소를 반환하는 이터레이터
  - `it.dropWhile(p)`: 조건 `p`가 `true`인 동안 `it`의 원소를 건너뛰고, 나머지를 반환하는 이터레이터
  - `it.filter(p)`: `it`의 원소 중 조건 `p`를 만족하는 모든 원소를 반환하는 이터레이터
  - `it.withFilter(p)`: `it` filter `p`와 같음
    - 이터레이터를 for 표현식에서 쓸 수 있게 하려고 필요
  - `it.filterNot(p)`: `it`의 원소 중 조건 `p`를 만족하지 않는 모든 원소를 반환하는 이터레이터
  - `it.distinct`: `it`의 원소를 중복 없이 반환하는 이터레이터
- 분할
  - `it.partition(p)`: `it`을 이터레이터 한 쌍으로 나눔
    - 하나는 술어(predicate) `p`를 만족하는 `it`의 모든 원소를 반환하고, 다른 하나는 만족하지 않는 모든 원소를 반환
  - `it.span(p)`: `it`을 이터레이터 한 쌍으로 나눔
    - 하나는 술어 `p`를 만족하는 `it`의 접두(prefix) 원소들을 반환하고, 다른 하나는 `it`의 나머지 원소를 모두 반환
- 원소 조건
  - `it.forall(p)`: `it`이 반환하는 모든 원소에 대해 술어 `p`가 성립하는지 나타내는 불리언(boolean)
  - `it.exists(p)`: `it`의 어떤 원소에 대해 술어 `p`가 성립하는지 나타내는 불리언
  - `it.count(p)`: `it`의 원소 중 술어 `p`를 만족하는 원소의 개수
- 폴드
  - `it.foldLeft(z)(op)`: `z`에서 시작해 왼쪽에서 오른쪽으로, `it`이 반환하는 연속한 원소들 사이에 이항 연산 `op`를 적용
  - `it.foldRight(z)(op)`: `z`에서 시작해 오른쪽에서 왼쪽으로, `it`이 반환하는 연속한 원소들 사이에 이항 연산 `op`를 적용
  - `it.reduceLeft(op)`: 비어 있지 않은 이터레이터 `it`이 반환하는 연속한 원소들 사이에, 왼쪽에서 오른쪽으로 이항 연산 `op`를 적용
  - `it.reduceRight(op)`: 비어 있지 않은 이터레이터 `it`이 반환하는 연속한 원소들 사이에, 오른쪽에서 왼쪽으로 이항 연산 `op`를 적용
- 특정 폴드
  - `it.sum`: 이터레이터 `it`이 반환하는 숫자 원소 값들의 합
  - `it.product`: 이터레이터 `it`이 반환하는 숫자 원소 값들의 곱
  - `it.min`: 이터레이터 `it`이 반환하는 순서 있는(ordered) 원소 값들의 최솟값
  - `it.max`: 이터레이터 `it`이 반환하는 순서 있는 원소 값들의 최댓값
- 집(zip)
  - `it.zip(jt)`: 이터레이터 `it`과 `jt`가 반환하는 서로 대응하는 원소들의 쌍으로 이루어진 이터레이터
  - `it.zipAll(jt, x, y)`: 이터레이터 `it`과 `jt`가 반환하는 서로 대응하는 원소들의 쌍으로 이루어진 이터레이터로, 더 짧은 이터레이터를 원소 `x` 또는 `y`를 덧붙여 긴 쪽의 길이에 맞춤
  - `it.zipWithIndex`: `it`이 반환하는 원소와 그 인덱스의 쌍으로 이루어진 이터레이터
- 갱신
  - `it.patch(i, jt, r)`: `it`에서 `i`번째부터 `r`개의 원소를 패치 이터레이터 `jt`로 교체하여 얻은 이터레이터
- 비교
  - `it.sameElements(jt)`: 이터레이터 `it`과 `jt`가 같은 원소들을 같은 순서로 반환하는지 검사
    - 주의: 이 연산 뒤에 이터레이터들을 사용하는 것은 정의되지 않은 동작이며 바뀔 수 있음
- 문자열
  - `it.addString(b, start, sep, end)`: `it`이 반환하는 모든 원소를 구분자 `sep`으로 나누고 문자열 `start`와 `end`로 감싼 문자열을 `StringBuilder` `b`에 추가
    - `start`, `sep`, `end`는 모두 선택 사항
  - `it.mkString(start, sep, end)`: 컬렉션을, `it`이 반환하는 모든 원소를 구분자 `sep`으로 나누고 문자열 `start`와 `end`로 감싼 문자열로 변환
    - `start`, `sep`, `end`는 모두 선택 사항

#### 지연성 (Laziness)

- `List` 같은 구체적인 컬렉션에 직접 적용하는 연산과 달리, `Iterator`의 연산은 지연(lazy) 방식
- 지연 연산은 결과 전체를 즉시 계산하지 않고, 각 결과가 개별적으로 요청될 때 계산

- 표현식 `(1 to 10).iterator.map(println)`은 화면에 아무것도 출력하지 않음
  - 이 경우 `map` 메서드는 인자로 받은 함수를 범위(range)의 값들에 바로 적용하지 않고, 각 값이 요청될 때마다 적용하는 새 `Iterator`를 반환
  - 이 표현식 끝에 `.toList`를 붙이면 그제야 실제로 원소들이 출력됨

- 따라서 `map`이나 `filter` 같은 메서드가 인자로 받은 함수를 입력 원소 전부에 적용한다는 보장이 없음
  - 예: 표현식 `(1 to 10).iterator.map(println).take(5).toList`는 `1`부터 `5`까지의 값만 출력. `map`이 반환한 `Iterator`에서 요청되는 것이 그 값들뿐이기 때문

- 이것이 `map`, `filter`, `fold` 및 그와 유사한 메서드에는 순수 함수(pure function)만 인자로 사용해야 하는 중요한 이유 중 하나
- 순수 함수는 부수 효과(side-effect)가 없으므로 보통은 `map` 안에서 `println`을 쓰지 않음
  - 여기서 `println`을 쓴 것은 지연성을 눈에 보이게 하기 위함(순수 함수만 쓰면 지연성은 평소에 드러나지 않음)

- 지연 평가를 사용하면 불필요한 계산을 피하고, 다음처럼 무한 시퀀스도 다룰 수 있음

```scala
def zipWithIndex[A](i: Iterator[A]): Iterator[(Int, A)] =
  Iterator.from(0).zip(i)
```

- `Iterator.from(0)`은 0, 1, 2, ...를 끝없이 내어 주는 무한 이터레이터
  - 연산이 즉시(엄격하게) 평가된다면 무한 시퀀스에 `zip`을 적용하는 순간 프로그램이 끝나지 않지만, 지연 평가에서는 요청받은 만큼만 숫자를 생성
  - 상대편 이터레이터 `i`가 끝나면 전체도 끝남
- 대용량 파일을 한 줄씩 읽으며 처리하는 것처럼, 전체를 메모리에 올리지 않고 스트림 방식으로 처리하는 코드가 모두 이 성질을 이용

#### 버퍼 이터레이터 (Buffered iterators)

- 다음 원소를 지나쳐 전진하지 않고 살펴봐야 할 때는 미리 내다볼 수 있는 이터레이터가 필요하다.
- 예: 문자열 시퀀스를 반환하는 이터레이터에서 앞쪽의 빈 문자열들을 건너뛰는 작업
  - 다음과 같이 작성하기 쉽지만 올바르게 동작하지 않음

```scala
// Scala 2
def skipEmptyWordsNOT(it: Iterator[String]) =
  while (it.next().isEmpty) {}
```

```scala
// Scala 3
def skipEmptyWordsNOT(it: Iterator[String]) =
  while it.next().isEmpty do ()
```

이 코드는 빈 문자열을 건너뛰다가 첫 번째 비어 있지 않은 문자열까지 소비한다. 조건을 검사하는 `next()` 자체가 이터레이터를 전진시키기 때문이다. 원소를 소비하지 않고 검사하려면 [Iterator](https://www.scala-lang.org/api/2.13.18/scala/collection/Iterator.html)의 하위 클래스인 [BufferedIterator](https://www.scala-lang.org/api/2.13.18/scala/collection/BufferedIterator.html)를 사용할 수 있다. 추가로 제공하는 `head`는 이터레이터를 전진시키지 않고 첫 원소를 반환하므로, 빈 문자열일 때만 `next()`로 넘어가도록 작성한다.

```scala
// Scala 2
def skipEmptyWords(it: BufferedIterator[String]) =
  while (it.head.isEmpty) { it.next() }
```

```scala
// Scala 3
def skipEmptyWords(it: BufferedIterator[String]) =
  while it.head.isEmpty do it.next()
```

- 모든 이터레이터는 `buffered` 메서드를 호출해 버퍼 이터레이터로 변환 가능

```scala
scala> val it = Iterator(1, 2, 3, 4)
val it: Iterator[Int] = <iterator>

scala> val bit = it.buffered
val bit: scala.collection.BufferedIterator[Int] = <iterator>

scala> bit.head
val res10: Int = 1

scala> bit.next()
val res11: Int = 1

scala> bit.next()
val res12: Int = 2

scala> bit.headOption
val res13: Option[Int] = Some(3)
```

- 버퍼 이터레이터 `bit`에서 `head`를 호출해도 `bit`은 전진하지 않으므로, 이어지는 `bit.next()` 호출은 `bit.head`와 같은 값을 반환
- 바탕이 되는 이터레이터를 직접 사용해서는 안 되며 버려야 함

- 참고: 버퍼(buffer)는 데이터를 잠시 담아 두는 임시 저장 공간
  - 버퍼 이터레이터의 `head`는 내부에서 `next()`를 한 번 호출해 꺼낸 원소를 버퍼에 담아 두고 반환
  - 나중에 버퍼 이터레이터의 `next()`가 호출되면 버퍼에 있던 그 원소를 내어 줌

- 버퍼 이터레이터는 `head`가 호출될 때 다음 원소 하나만 버퍼에 담음
- `duplicate`나 `partition`이 만드는 이터레이터처럼 다른 파생 이터레이터들은 바탕 이터레이터의 임의 길이 부분 시퀀스를 버퍼링할 수 있음
- 이터레이터들은 `++`로 이어 붙이는 방식으로 효율적으로 결합 가능

```scala
// Scala 2
scala> def collapse(it: Iterator[Int]) = if (!it.hasNext) Iterator.empty else {
      |  var head = it.next
      |  val rest = if (head == 0) it.dropWhile(_ == 0) else it
      |  Iterator.single(head) ++ rest
      |}
def collapse(it: Iterator[Int]): Iterator[Int]

scala> def collapse(it: Iterator[Int]) = {
      |  val (zeros, rest) = it.span(_ == 0)
      |  zeros.take(1) ++ rest
      |}
def collapse(it: Iterator[Int]): Iterator[Int]

scala> collapse(Iterator(0, 0, 0, 1, 2, 3, 4)).toList
val res14: List[Int] = List(0, 1, 2, 3, 4)
```

```scala
// Scala 3
scala> def collapse(it: Iterator[Int]) = if !it.hasNext then Iterator.empty else
      |  var head = it.next
      |  val rest = if head == 0 then it.dropWhile(_ == 0) else it
      |  Iterator.single(head) ++ rest
      |
def collapse(it: Iterator[Int]): Iterator[Int]

scala> def collapse(it: Iterator[Int]) =
      |  val (zeros, rest) = it.span(_ == 0)
      |  zeros.take(1) ++ rest
      |
def collapse(it: Iterator[Int]): Iterator[Int]

scala> collapse(Iterator(0, 0, 0, 1, 2, 3, 4)).toList
val res14: List[Int] = List(0, 1, 2, 3, 4)
```

- 두 `collapse`는 같은 결과를 내지만 메모리 특성이 다름
  - 두 번째 버전에서는 아직 소비되지 않은 0들이 내부적으로 버퍼링됨. `span`은 앞쪽의 0들을 담은 이터레이터(`zeros`)와 나머지(`rest`)를 한 쌍으로 돌려주는데, `rest`를 먼저 소비할 수도 있어야 하므로 라이브러리가 0들을 내부 버퍼에 쌓아 둠
  - 첫 번째 버전은 `dropWhile`로 앞쪽의 0들을 버리고 원소 하나만 기억하므로 버퍼링이 없음. 결과는 두 구성 이터레이터를 차례로 호출하기만 하는 연결(concatenated) 이터레이터로 구성
- 원소가 많은 이터레이터를 다룰 때는 이런 파생 연산(`duplicate`, `partition`, `span`)이 보이지 않는 버퍼를 만들 수 있다는 점에 주의
