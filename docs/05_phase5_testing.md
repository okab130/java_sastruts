# フェーズ5: テスト・品質保証

## テスト戦略

```
┌─────────────────────────────────────────────────────┐
│ E2E テスト（Selenium / Playwright）                   │
│  実際のブラウザで画面全体を確認                          │
├─────────────────────────────────────────────────────┤
│ 統合テスト（@SpringBootTest）                          │
│  Spring コンテキスト全体を起動してテスト                  │
├─────────────────────────────────────────────────────┤
│ スライステスト（@WebMvcTest / @DataJpaTest）           │
│  コントローラー・リポジトリ層を個別にテスト                │
├─────────────────────────────────────────────────────┤
│ 単体テスト（JUnit 5 + Mockito）                        │
│  サービス層等の個別クラスをモックでテスト                  │
└─────────────────────────────────────────────────────┘
```

---

## 5-1. JUnit 4 → JUnit 5 の変更点

| JUnit 4 | JUnit 5 | 説明 |
|--------|--------|------|
| `@RunWith(...)` | `@ExtendWith(...)` | ランナー指定 |
| `@Before` | `@BeforeEach` | 各テスト前処理 |
| `@After` | `@AfterEach` | 各テスト後処理 |
| `@BeforeClass` | `@BeforeAll` + `static` | クラス前処理 |
| `@AfterClass` | `@AfterAll` + `static` | クラス後処理 |
| `@Ignore` | `@Disabled` | テスト無効化 |
| `@Test(expected=X.class)` | `assertThrows(X.class, ...)` | 例外テスト |
| `@Test(timeout=1000)` | `@Timeout(1)` | タイムアウト |
| `Assert.assertEquals` | `Assertions.assertEquals` | アサーション |

---

## 5-2. テスト実行

```bash
# 全テスト実行
mvn test

# 特定のテストクラスのみ実行
mvn test -Dtest=UserControllerTest

# 特定のメソッドのみ実行
mvn test -Dtest=UserControllerTest#index_returnsUserListView

# カバレッジレポートの生成（JaCoCo）
# ※ pom.xml に jacoco-maven-plugin の設定が必要
# <plugin>
#   <groupId>org.jacoco</groupId>
#   <artifactId>jacoco-maven-plugin</artifactId>
#   <version>0.8.12</version>
# </plugin>
mvn org.jacoco:jacoco-maven-plugin:prepare-agent test org.jacoco:jacoco-maven-plugin:report
# レポート: target/site/jacoco/index.html
```

---

## 5-3. テストコード例

### コントローラーテスト（@WebMvcTest）

→ `src/test/java/com/example/app/web/user/UserControllerTest.java` 参照

### サービステスト（JUnit 5 + Mockito）

→ `src/test/java/com/example/app/service/UserServiceImplTest.java` 参照

### リポジトリテスト（@DataJpaTest）

```java
@DataJpaTest
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
@DisplayName("UserRepository テスト")
class UserRepositoryTest {

    @Autowired
    private UserRepository userRepository;

    @Test
    @DisplayName("findByEmail - 存在するEmailでユーザーが取得できる")
    @Transactional
    void findByEmail_returnsUser() {
        // given
        User user = new User("テストユーザー", "test@example.com", "hashed");
        userRepository.save(user);

        // when
        Optional<User> found = userRepository.findByEmail("test@example.com");

        // then
        assertThat(found).isPresent();
        assertThat(found.get().getUserName()).isEqualTo("テストユーザー");
    }
}
```

### 統合テスト（@SpringBootTest）

```java
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@DisplayName("ユーザー画面 統合テスト")
class UserIntegrationTest {

    @Autowired
    private TestRestTemplate restTemplate;

    @Test
    @DisplayName("ログイン画面が200を返す")
    void loginPage_returns200() {
        ResponseEntity<String> response = restTemplate
                .getForEntity("/login", String.class);
        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);
    }

    @Test
    @DisplayName("認証なしでユーザー一覧にアクセスするとログインにリダイレクトされる")
    void userListPage_redirectsToLogin_whenUnauthenticated() {
        ResponseEntity<String> response = restTemplate
                .getForEntity("/user", String.class);
        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.FOUND);
    }
}
```

---

## 5-4. 性能テスト

```bash
# JMeter による負荷テスト
# テストシナリオ: ユーザー一覧画面に同時100ユーザーでアクセス
jmeter -n -t test/jmeter/user_list.jmx \
       -l target/jmeter/results.jtl \
       -e -o target/jmeter/report

# 旧環境（Java 7 / SAStruts）との比較
# 目標: レスポンスタイム ≤ 旧環境の 1.2倍以内
#      スループット ≥ 旧環境の 0.9倍以上
```

---

## 5-5. セキュリティテスト

```bash
# OWASP ZAP による脆弱性スキャン
docker run -t owasp/zap2docker-stable zap-baseline.py \
    -t http://localhost:8080/myapp \
    -r target/zap-report.html

# 依存ライブラリの脆弱性チェック
mvn org.owasp:dependency-check-maven:check
# レポート: target/dependency-check-report.html
```

---

## 5-6. リグレッションテストの観点

移行後に必ず確認する機能一覧：

```
□ ログイン / ログアウト
□ セッションタイムアウト
□ CSRF 対策が機能している
□ 各画面の表示（文字化けがないか）
□ 登録 / 更新 / 削除の動作
□ バリデーションエラーの表示
□ ファイルアップロード / ダウンロード
□ 帳票（PDF）出力
□ 検索機能（特に日本語）
□ ページング
□ ソート
□ 外部システム連携
□ バッチ処理の実行結果
□ ログの出力内容
□ エラー画面（404, 500）の表示
```
