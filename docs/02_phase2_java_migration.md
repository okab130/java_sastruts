# フェーズ2: Java 7 → Java 21 移行手順

## 主な変更点サマリー

| Java バージョン | 主要変更 |
|--------------|--------|
| Java 8 | Stream API, Optional, LocalDate/Time, lambda 式 |
| Java 9 | モジュールシステム (JPMS) |
| Java 10 | `var` 型推論（ローカル変数） |
| Java 11 | HTTP Client API, `String.isBlank()` 等 |
| Java 17 | Sealed Classes, Pattern Matching (switch) |
| **Java 21** | Virtual Threads (Project Loom), Record Patterns |

---

## 2-1. 開発環境の更新

```bash
# JDK 21 のインストール確認
java -version
# openjdk version "21.0.x" ...

# JAVA_HOME を JDK 21 に設定
export JAVA_HOME=/usr/lib/jvm/java-21-openjdk
export PATH=$JAVA_HOME/bin:$PATH

# Maven 3.9.x の使用を確認
mvn -version
# Apache Maven 3.9.x
```

---

## 2-2. ビルド設定の更新

`pom.xml` の Java バージョンを 21 に変更（本プロジェクトでは設定済み）：

```xml
<properties>
    <java.version>21</java.version>
    <maven.compiler.source>21</maven.compiler.source>
    <maven.compiler.target>21</maven.compiler.target>
</properties>
```

---

## 2-3. コードの修正

### (a) java.time パッケージへの移行

```java
// ■ 旧コード（Java 7）
import java.util.Date;
import java.util.Calendar;
import java.text.SimpleDateFormat;

Date now = new Date();
Calendar cal = Calendar.getInstance();
String formatted = new SimpleDateFormat("yyyy-MM-dd").format(now);

// ■ 新コード（Java 21 推奨）
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

LocalDateTime now = LocalDateTime.now();
String formatted = now.format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss"));

// DB の java.sql.Date との相互変換
LocalDate localDate = sqlDate.toLocalDate();
java.sql.Date sqlDate = java.sql.Date.valueOf(localDate);
```

### (b) Switch 式の活用（Java 14+）

```java
// ■ 旧コード（Java 7）
String message;
switch (status) {
    case 1: message = "有効"; break;
    case 2: message = "無効"; break;
    default: message = "不明"; break;
}

// ■ 新コード（Java 21）
String message = switch (status) {
    case 1 -> "有効";
    case 2 -> "無効";
    default -> "不明";
};
```

### (c) テキストブロック（Java 15+）

```java
// ■ 旧コード（Java 7）
String sql = "SELECT u.USER_ID, u.USER_NAME\n" +
             "FROM MYAPP.USERS u\n" +
             "WHERE u.ENABLED = 1\n" +
             "ORDER BY u.USER_NAME";

// ■ 新コード（Java 21）
String sql = """
        SELECT u.USER_ID, u.USER_NAME
        FROM MYAPP.USERS u
        WHERE u.ENABLED = 1
        ORDER BY u.USER_NAME
        """;
```

### (d) Record クラスによるDTO簡略化（Java 16+）

```java
// ■ 旧コード（Java 7 DTO）
public class UserDto {
    private Long userId;
    private String userName;
    // getter/setter/equals/hashCode/toString を手書き...
}

// ■ 新コード（Java 21 Record）
public record UserDto(Long userId, String userName, String email) {}
// getter, equals, hashCode, toString が自動生成される
```

### (e) Virtual Threads（Java 21 - 高スループット処理）

```java
// ■ 旧コード（スレッドプール）
ExecutorService executor = Executors.newFixedThreadPool(100);

// ■ 新コード（Java 21 Virtual Threads）
// 軽量なVirtualThreadsでスループットを大幅向上
try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
    executor.submit(() -> processRequest());
}
```

---

## 2-4. モジュールシステム (JPMS) 対応

Java 9 以降のモジュールシステムにより、一部のリフレクション操作が制限される。
移行期間中は以下の JVM オプションで回避できる：

```bash
# JVM 起動オプション（application.properties または起動スクリプトに追加）
java \
  --add-opens java.base/java.lang=ALL-UNNAMED \
  --add-opens java.base/java.util=ALL-UNNAMED \
  --add-opens java.base/java.io=ALL-UNNAMED \
  --add-opens java.base/java.lang.reflect=ALL-UNNAMED \
  -jar myapp.jar
```

Spring Boot の場合は `application.properties` または `JAVA_TOOL_OPTIONS` 環境変数で設定：

```bash
export JAVA_TOOL_OPTIONS="--add-opens java.base/java.lang=ALL-UNNAMED"
```

---

## 2-5. GC 設定の最適化

Java 21 では G1GC がデフォルト。ZGC（低レイテンシ）も選択可能：

```bash
# G1GC（デフォルト、バランス型）
java -XX:+UseG1GC -Xms512m -Xmx2g -jar myapp.jar

# ZGC（低レイテンシ、Java 21 で production-ready）
java -XX:+UseZGC -Xms512m -Xmx2g -jar myapp.jar
```

---

## 2-6. 確認コマンド

```bash
# コンパイルエラーがないか確認
mvn clean compile

# OpenRewrite で自動修正
mvn rewrite:run

# 非推奨警告を表示してコンパイル
mvn clean compile -Xlint:deprecation

# テストを実行して動作確認
mvn test
```
