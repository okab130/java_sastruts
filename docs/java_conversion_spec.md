# Java ソース変換仕様書

SAStruts / Java 7 → Spring Boot 3.x / Java 21 の変換ルールを定義する。

---

## 目次

1. [パッケージ・import の変換](#1-パッケージimport-の変換)
2. [クラスアノテーションの変換](#2-クラスアノテーションの変換)
3. [Action クラスの変換](#3-action-クラスの変換)
4. [ActionForm の変換](#4-actionform-の変換)
5. [バリデーションアノテーションの変換](#5-バリデーションアノテーションの変換)
6. [DI（依存性注入）の変換](#6-di依存性注入の変換)
7. [DAO / S2Dao の変換](#7-dao--s2dao-の変換)
8. [Service クラスの変換](#8-service-クラスの変換)
9. [Entity クラスの変換](#9-entity-クラスの変換)
10. [例外処理の変換](#10-例外処理の変換)
11. [Java 言語仕様の変換](#11-java-言語仕様の変換)
12. [設定ファイルの変換](#12-設定ファイルの変換)
13. [自動変換ツールの適用ルール](#13-自動変換ツールの適用ルール)

---

## 1. パッケージ・import の変換

### 1-1. javax → jakarta への変換（必須）

Java EE から Jakarta EE への名前空間変更。`replace_javax_to_jakarta.sh` で一括対応可能。

| 変換前（javax） | 変換後（jakarta） |
|--------------|----------------|
| `import javax.servlet.*` | `import jakarta.servlet.*` |
| `import javax.servlet.http.*` | `import jakarta.servlet.http.*` |
| `import javax.persistence.*` | `import jakarta.persistence.*` |
| `import javax.validation.*` | `import jakarta.validation.*` |
| `import javax.validation.constraints.*` | `import jakarta.validation.constraints.*` |
| `import javax.annotation.*` | `import jakarta.annotation.*` |
| `import javax.inject.*` | `import jakarta.inject.*` |
| `import javax.transaction.*` | `import jakarta.transaction.*` |
| `import javax.xml.bind.*` | `import jakarta.xml.bind.*` |
| `import javax.ws.rs.*` | `import jakarta.ws.rs.*` |

> ⚠️ **変換してはいけない javax パッケージ（Java SE に属する）**
> `javax.swing.*` / `javax.sound.*` / `javax.imageio.*` / `javax.xml.parsers.*` など

### 1-2. Seasar2 / SAStruts パッケージの削除・置換

| 変換前 | 変換後 | 備考 |
|--------|--------|------|
| `import org.seasar.struts.annotation.*` | 削除 | アノテーションを Spring のものに置換 |
| `import org.seasar.struts.config.*` | 削除 | SAStruts 固有。不要 |
| `import org.seasar.framework.container.annotation.tiger.*` | 削除 | `@Resource` など Spring のものに置換 |
| `import org.seasar.framework.beans.util.*` | `import org.springframework.beans.BeanUtils` | BeanUtils の使用 |
| `import org.seasar.extension.jdbc.*` | MyBatis または Spring Data JPA | DAOを再設計 |
| `import org.seasar.dao.annotation.tiger.*` | MyBatis または Spring Data JPA | S2Dao アノテーションの置換 |

---

## 2. クラスアノテーションの変換

| 変換前（SAStruts） | 変換後（Spring Boot） | 付与位置 |
|-----------------|---------------------|---------|
| `@Component`（Action クラス） | `@Controller` | クラス |
| `@Component`（Service クラス） | `@Service` | クラス |
| `@Component`（DAO クラス） | `@Repository` | クラス |
| （なし：規約で自動登録） | `@RequestMapping("/xxx")` | クラスまたはメソッド |

---

## 3. Action クラスの変換

### 3-1. クラス定義

```java
// ■ 変換前（SAStruts）
@Component
public class UserAction {
    // フォームオブジェクト（public フィールドで宣言）
    public UserForm userForm;
    // ...
}

// ■ 変換後（Spring Boot）
@Controller
@RequestMapping("/user")   // ← URL パスを明示
public class UserController {
    // フォームはメソッド引数で受け取る（フィールド宣言不要）
    // ...
}
```

### 3-2. メソッドアノテーション変換ルール

| 変換前（SAStruts @Execute） | 変換後（Spring MVC） | 条件 |
|--------------------------|-------------------|------|
| `@Execute(validator=false)` | `@GetMapping` | GET リクエスト、バリデーションなし |
| `@Execute(validator=false)` | `@PostMapping` | POST リクエスト、バリデーションなし |
| `@Execute(validator=true, input="xxx.jsp")` | `@PostMapping` + `@Valid` + `BindingResult` | バリデーションあり |
| `@Execute(validator=false, urlPattern="@[0-9]+"` | `@GetMapping("/{id}")` | パス変数あり |

### 3-3. メソッドシグネチャ変換

```java
// ■ 変換前パターン 1: バリデーションなし（GET）
@Execute(validator = false)
public String index() {
    userForm.items = userService.findAll();
    return "user/index.jsp";
}

// ■ 変換後
@GetMapping
public String index(Model model) {
    model.addAttribute("items", userService.findAll());
    model.addAttribute("userForm", new UserForm());
    return "user/index";   // テンプレート名（.html は不要）
}
```

```java
// ■ 変換前パターン 2: バリデーションあり（POST）
@Execute(validator = true, input = "index.jsp")
public String create() {
    userService.create(userForm);
    return "redirect:/user/";
}

// ■ 変換後
@PostMapping
public String create(
        @Valid @ModelAttribute UserForm userForm,
        BindingResult result,
        RedirectAttributes redirectAttributes) {
    if (result.hasErrors()) {
        return "user/index";   // input="index.jsp" に相当
    }
    userService.create(userForm);
    redirectAttributes.addFlashAttribute("successMessage", "登録しました");
    return "redirect:/user";
}
```

```java
// ■ 変換前パターン 3: パスパラメーター取得
@Execute(validator = false, urlPattern = "@[0-9]+")
public String detail() {
    Long id = Long.parseLong(actionContext.getParameter("userId"));
    userForm.user = userService.findById(id);
    return "user/detail.jsp";
}

// ■ 変換後
@GetMapping("/{userId}")
public String detail(@PathVariable Long userId, Model model) {
    model.addAttribute("user", userService.findById(userId));
    return "user/detail";
}
```

```java
// ■ 変換前パターン 4: リダイレクト
return "redirect:/user/";

// ■ 変換後（末尾スラッシュを除去推奨）
return "redirect:/user";
```

### 3-4. フラッシュメッセージの変換

```java
// ■ 変換前（SAStruts / ActionMessages）
import org.apache.struts.action.ActionMessage;
import org.apache.struts.action.ActionMessages;

ActionMessages messages = new ActionMessages();
messages.add(ActionMessages.GLOBAL_MESSAGE,
             new ActionMessage("msg.create.success"));
addMessages(request, messages);

// ■ 変換後（Spring / RedirectAttributes）
redirectAttributes.addFlashAttribute("successMessage", "登録しました");
// ※ メッセージプロパティを使う場合は MessageSource を注入して利用
```

---

## 4. ActionForm の変換

### 4-1. クラス定義

```java
// ■ 変換前（SAStruts ActionForm）
public class UserForm extends ActionForm {
    // フィールドは public
    @Required
    @MaxLength(100)
    public String userName;

    @Required
    public String email;

    // getter/setter は任意（SAStruts は public フィールドを直接使用）
}

// ■ 変換後（Spring Boot DTO）
public class UserForm {
    // フィールドは private（Lombok @Getter @Setter 推奨）
    @NotBlank(message = "{validation.required}")
    @Size(max = 100)
    private String userName;

    @NotBlank
    @Email
    private String email;

    // getter/setter（Lombokなら @Getter @Setter アノテーションで代替）
    public String getUserName() { return userName; }
    public void setUserName(String userName) { this.userName = userName; }
    // ...
}
```

### 4-2. アノテーション変換（詳細は第5章参照）

| 変換前（SAStruts） | 変換後（Jakarta Validation） |
|-----------------|--------------------------|
| `@Required` | `@NotNull`（オブジェクト型）/ `@NotBlank`（文字列） |
| `@MaxLength(n)` | `@Size(max = n)` |
| `@MinLength(n)` | `@Size(min = n)` |
| `@Mask("正規表現")` | `@Pattern(regexp = "正規表現")` |
| `@IntRange(min=m, max=n)` | `@Min(m)` + `@Max(n)` |
| `@FloatRange(min=m, max=n)` | `@DecimalMin("m")` + `@DecimalMax("n")` |
| `@Email` | `@Email`（Jakarta の同名アノテーション） |
| `@Digit` | `@Digits(integer=n, fraction=0)` |
| `@DateType(datePatterns={"yyyy/MM/dd"})` | カスタムバリデーター or `@DateTimeFormat(pattern="yyyy/MM/dd")` |

---

## 5. バリデーションアノテーションの変換

### 5-1. 基本バリデーション

```java
// ■ 変換前
import org.seasar.struts.annotation.Required;
import org.seasar.struts.annotation.MaxLength;
import org.seasar.struts.annotation.Mask;

@Required
@MaxLength(50)
public String productName;

// ■ 変換後
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

@NotBlank(message = "商品名を入力してください")
@Size(max = 50, message = "商品名は50文字以内で入力してください")
private String productName;
```

### 5-2. 数値バリデーション

```java
// ■ 変換前
@Required
@IntRange(min = 0, max = 9999)
public String price;  // SAStruts では文字列型が多い

// ■ 変換後（文字列として受け取る場合）
@NotBlank
@Pattern(regexp = "\\d{1,4}", message = "0〜9999の数値を入力してください")
private String price;

// ■ 変換後（数値型に変更する場合）
@NotNull
@Min(value = 0, message = "0以上の値を入力してください")
@Max(value = 9999, message = "9999以下の値を入力してください")
private Integer price;
```

### 5-3. グループバリデーション

```java
// ■ 変換後（Spring Boot）: グループバリデーション
// バリデーショングループ定義
public interface CreateGroup {}
public interface UpdateGroup {}

// フォームクラス
public class ProductForm {
    @NotNull(groups = UpdateGroup.class)
    private Long id;

    @NotBlank(groups = {CreateGroup.class, UpdateGroup.class})
    @Size(max = 100)
    private String productName;
}

// コントローラー
@PostMapping
public String create(
        @Validated(CreateGroup.class) @ModelAttribute ProductForm form,
        BindingResult result) { ... }

@PostMapping("/{id}/edit")
public String update(
        @Validated(UpdateGroup.class) @ModelAttribute ProductForm form,
        BindingResult result) { ... }
```

### 5-4. カスタムバリデーター

```java
// ■ SAStruts のカスタムバリデーター → Jakarta Bean Validation へ変換

// アノテーション定義
@Target({ElementType.FIELD, ElementType.METHOD})
@Retention(RetentionPolicy.RUNTIME)
@Constraint(validatedBy = JapaneseDateValidator.class)
public @interface JapaneseDate {
    String message() default "日付の形式が正しくありません（例: 2024/01/31）";
    Class<?>[] groups() default {};
    Class<? extends Payload>[] payload() default {};
    String pattern() default "yyyy/MM/dd";
}

// バリデーター実装
public class JapaneseDateValidator
        implements ConstraintValidator<JapaneseDate, String> {

    private String pattern;

    @Override
    public void initialize(JapaneseDate annotation) {
        this.pattern = annotation.pattern();
    }

    @Override
    public boolean isValid(String value, ConstraintValidatorContext context) {
        if (value == null || value.isBlank()) return true;  // @NotBlank と組み合わせる
        try {
            DateTimeFormatter.ofPattern(pattern).parse(value);
            return true;
        } catch (DateTimeParseException e) {
            return false;
        }
    }
}
```

---

## 6. DI（依存性注入）の変換

### 6-1. フィールドインジェクション

```java
// ■ 変換前（Seasar2 @Resource）
import javax.annotation.Resource;

@Component
public class UserAction {
    @Resource
    private UserService userService;

    @Resource
    private CodeMasterService codeMasterService;
}

// ■ 変換後パターン A: @Autowired（フィールドインジェクション）
import org.springframework.beans.factory.annotation.Autowired;

@Controller
public class UserController {
    @Autowired
    private UserService userService;
}

// ■ 変換後パターン B: コンストラクターインジェクション（推奨）
// Lombok の @RequiredArgsConstructor を使用
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Controller;

@Controller
@RequestMapping("/user")
@RequiredArgsConstructor   // final フィールドのコンストラクターを自動生成
public class UserController {
    private final UserService userService;
    private final CodeMasterService codeMasterService;
    // コンストラクターは Lombok が自動生成するため不要
}
```

### 6-2. 条件付き DI / 環境ごとの切り替え

```java
// ■ 変換後（プロファイルによる切り替え）
// 本番用 Bean
@Service
@Profile("prod")
public class UserServiceImpl implements UserService { ... }

// テスト用 Bean
@Service
@Profile("test")
public class UserServiceMock implements UserService { ... }
```

---

## 7. DAO / S2Dao の変換

### 7-1. S2Dao インターフェース → MyBatis Mapper

```java
// ■ 変換前（S2Dao）
import org.seasar.dao.annotation.tiger.Bean;
import org.seasar.dao.annotation.tiger.Sql;

@Bean(table = "USERS")
public interface UserDao {
    // S2Dao は自動で SELECT * FROM USERS を生成
    List<User> findAll();

    // SQL 注釈で直接SQL を記述
    @Sql("SELECT * FROM USERS WHERE USER_ID = /*userId*/0")
    User findById(Long userId);

    // SQL ファイルを使う場合（UserDao_findByDepartment.sql）
    List<User> findByDepartment(String department);

    int insert(User user);
    int update(User user);
    int delete(User user);
}

// ■ 変換後（MyBatis Mapper インターフェース）
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface UserMapper {
    List<User> findAll();
    User findById(@Param("userId") Long userId);
    List<User> findByDepartment(@Param("department") String department);
    int insert(User user);
    int update(User user);
    int deleteById(@Param("userId") Long userId);
}
// SQL は src/main/resources/mybatis/mapper/UserMapper.xml に記述
// （UserMapper.xml の例は src/main/resources/mybatis/mapper/UserMapper.xml 参照）
```

### 7-2. S2Dao の動的WHERE句 → MyBatis の `<if>` / `<where>`

```sql
-- ■ 変換前（S2Dao の IF コメント構文）
-- UserDao_search.sql
SELECT * FROM USERS WHERE ENABLED = 1
/*BEGIN*/
  AND
  /*IF userName != null*/
  USER_NAME LIKE /*userName*/'' ESCAPE '\'
  /*END*/
  /*IF department != null*/
  AND DEPARTMENT = /*department*/''
  /*END*/
/*END*/

-- ■ 変換後（MyBatis の XML マッパー）
<!-- UserMapper.xml -->
<select id="search" resultMap="UserResultMap">
  SELECT * FROM USERS WHERE ENABLED = 1
  <if test="userName != null and userName != ''">
    AND USER_NAME LIKE #{userName} ESCAPE '\'
  </if>
  <if test="department != null and department != ''">
    AND DEPARTMENT = #{department}
  </if>
</select>
```

### 7-3. S2Dao のページング → MyBatis + Oracle 21c FETCH FIRST

```sql
-- ■ 変換前（Oracle 11g ROWNUM を使ったページング）
-- UserDao_findWithPaging.sql
SELECT * FROM (
  SELECT ROWNUM AS RN, T.*
  FROM (
    SELECT * FROM USERS WHERE ENABLED = 1 ORDER BY USER_NAME
  ) T
  WHERE ROWNUM <= /*endRow*/0
)
WHERE RN > /*startRow*/0

-- ■ 変換後（Oracle 21c: OFFSET/FETCH FIRST 構文）
<select id="findWithPaging" resultMap="UserResultMap">
  SELECT USER_ID, USER_NAME, EMAIL, DEPARTMENT
  FROM USERS
  WHERE ENABLED = 1
  ORDER BY USER_NAME
  OFFSET #{offset} ROWS FETCH FIRST #{limit} ROWS ONLY
</select>
```

### 7-4. S2Dao の自動 CRUD → Spring Data JPA Repository

```java
// ■ 変換前（S2Dao は insert/update/delete を自動生成）
@Bean(table = "USERS")
public interface UserDao {
    int insert(User user);   // 自動生成SQL
    int update(User user);   // 自動生成SQL
    int delete(User user);   // 自動生成SQL
}

// ■ 変換後（Spring Data JPA）
@Repository
public interface UserRepository extends JpaRepository<User, Long> {
    // save(), findById(), findAll(), deleteById() 等は自動提供
    // カスタムクエリのみ定義する
    Optional<User> findByEmail(String email);

    @Modifying
    @Query("UPDATE User u SET u.enabled = false WHERE u.userId = :id")
    int disableUser(@Param("id") Long id);
}
```

---

## 8. Service クラスの変換

### 8-1. クラスアノテーション

```java
// ■ 変換前
@Component
public class UserServiceImpl implements UserService {
    @Resource
    private UserDao userDao;
    // トランザクションは Seasar2 が自動管理
}

// ■ 変換後
@Service
@Transactional(readOnly = true)   // クラスレベルで readOnly を設定
public class UserServiceImpl implements UserService {
    private final UserRepository userRepository;  // コンストラクタ注入

    public UserServiceImpl(UserRepository userRepository) {
        this.userRepository = userRepository;
    }

    @Override
    @Transactional   // 更新系は readOnly = false（デフォルト）
    public void create(UserForm form) { ... }

    @Override
    // readOnly = true はクラスレベルを継承
    public List<User> findAll() { ... }
}
```

### 8-2. トランザクション管理

| 変換前（Seasar2） | 変換後（Spring） |
|----------------|---------------|
| 自動トランザクション（RequiredTx） | `@Transactional`（クラスまたはメソッドに付与） |
| 自動コミット | `@Transactional`（デフォルトで例外時ロールバック） |
| ロールバック指定なし | `@Transactional(rollbackFor = Exception.class)` |
| 読み取り専用 | `@Transactional(readOnly = true)` |

---

## 9. Entity クラスの変換

### 9-1. import の変換

```java
// ■ 変換前
import javax.persistence.Entity;
import javax.persistence.Table;
import javax.persistence.Column;
import javax.persistence.Id;
import javax.persistence.GeneratedValue;
import javax.persistence.GenerationType;
import javax.persistence.SequenceGenerator;

// ■ 変換後（jakarta に変更）
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import jakarta.persistence.Column;
import jakarta.persistence.Id;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.SequenceGenerator;
```

### 9-2. 日付型の変換

```java
// ■ 変換前（java.util.Date を使用）
import java.util.Date;
import javax.persistence.Temporal;
import javax.persistence.TemporalType;

@Temporal(TemporalType.TIMESTAMP)
@Column(name = "CREATED_AT")
private Date createdAt;

// ■ 変換後（java.time を使用 / @Temporal 不要）
import java.time.LocalDateTime;
// @Temporal アノテーションは不要

@Column(name = "CREATED_AT")
private LocalDateTime createdAt;
```

### 9-3. Oracle シーケンスの変換

```java
// ■ 変換前（Oracle 11g シーケンス）
@Id
@GeneratedValue(strategy = GenerationType.SEQUENCE,
                generator = "USER_SEQ")
@SequenceGenerator(name = "USER_SEQ",
                   sequenceName = "USER_SEQ",
                   allocationSize = 1)
@Column(name = "USER_ID")
private Long userId;

// ■ 変換後（Oracle 21c / 変更点はスキーマ名の明示）
@Id
@GeneratedValue(strategy = GenerationType.SEQUENCE,
                generator = "users_seq")
@SequenceGenerator(name = "users_seq",
                   sequenceName = "MYAPP.USERS_SEQ",   // スキーマ名を明示
                   allocationSize = 1)
@Column(name = "USER_ID")
private Long userId;
```

---

## 10. 例外処理の変換

### 10-1. グローバル例外ハンドラーの作成

```java
// ■ 変換前（SAStruts: web.xml の error-page または ActionForm の自動エラー処理）

// ■ 変換後（Spring Boot: @ControllerAdvice でグローバルに処理）
@ControllerAdvice
public class GlobalExceptionHandler {

    private static final Logger log = LoggerFactory.getLogger(GlobalExceptionHandler.class);

    /** 業務例外（バリデーションエラー等）*/
    @ExceptionHandler(BusinessException.class)
    public String handleBusinessException(BusinessException ex,
                                          RedirectAttributes redirectAttributes) {
        redirectAttributes.addFlashAttribute("errorMessage", ex.getMessage());
        return "redirect:/error";
    }

    /** リソース未発見（404相当）*/
    @ExceptionHandler(EntityNotFoundException.class)
    @ResponseStatus(HttpStatus.NOT_FOUND)
    public String handleNotFound(EntityNotFoundException ex, Model model) {
        model.addAttribute("message", ex.getMessage());
        return "error/404";
    }

    /** 予期しない例外（500相当）*/
    @ExceptionHandler(Exception.class)
    @ResponseStatus(HttpStatus.INTERNAL_SERVER_ERROR)
    public String handleException(Exception ex, Model model) {
        log.error("予期しないエラーが発生しました", ex);
        model.addAttribute("message", "システムエラーが発生しました");
        return "error/500";
    }
}
```

---

## 11. Java 言語仕様の変換

### 11-1. 型推論 (`var`) の活用（Java 10+）

```java
// ■ 変換前（Java 7）
List<String> list = new ArrayList<String>();
Map<String, List<User>> map = new HashMap<String, List<User>>();
Iterator<User> iterator = users.iterator();

// ■ 変換後（Java 21 推奨）
var list = new ArrayList<String>();
var map = new HashMap<String, List<User>>();
var iterator = users.iterator();
// メソッド引数・フィールドには使用不可（ローカル変数のみ）
```

### 11-2. Stream API の活用（Java 8+）

```java
// ■ 変換前（Java 7）
List<String> names = new ArrayList<>();
for (User user : users) {
    if (user.isEnabled()) {
        names.add(user.getUserName().toUpperCase());
    }
}
Collections.sort(names);

// ■ 変換後（Java 21）
List<String> names = users.stream()
        .filter(User::isEnabled)
        .map(user -> user.getUserName().toUpperCase())
        .sorted()
        .collect(Collectors.toList());  // または .toList()（Java 16+）
```

### 11-3. Optional の活用（Java 8+）

```java
// ■ 変換前（null チェック）
User user = userDao.findById(userId);
if (user == null) {
    throw new RuntimeException("ユーザーが見つかりません");
}
String name = user.getUserName();

// ■ 変換後
User user = userRepository.findById(userId)
        .orElseThrow(() -> new EntityNotFoundException("ユーザーが見つかりません: " + userId));
String name = user.getUserName();
```

### 11-4. テキストブロック（Java 15+）

```java
// ■ 変換前（文字列連結による SQL / JSON）
String sql = "SELECT u.USER_ID, u.USER_NAME\n" +
             "  FROM MYAPP.USERS u\n" +
             " WHERE u.ENABLED = 1\n" +
             " ORDER BY u.USER_NAME";

// ■ 変換後（テキストブロック）
String sql = """
        SELECT u.USER_ID, u.USER_NAME
          FROM MYAPP.USERS u
         WHERE u.ENABLED = 1
         ORDER BY u.USER_NAME
        """;
```

### 11-5. Switch 式（Java 14+）

```java
// ■ 変換前
String label;
switch (type) {
    case "A": label = "管理者"; break;
    case "U": label = "一般ユーザー"; break;
    default:  label = "不明"; break;
}

// ■ 変換後
String label = switch (type) {
    case "A" -> "管理者";
    case "U" -> "一般ユーザー";
    default  -> "不明";
};
```

### 11-6. Records（Java 16+）—DTO の簡略化

```java
// ■ 変換前（Java 7 DTO）
public class UserSummaryDto {
    private final Long userId;
    private final String userName;
    public UserSummaryDto(Long userId, String userName) {
        this.userId = userId;
        this.userName = userName;
    }
    public Long getUserId() { return userId; }
    public String getUserName() { return userName; }
    @Override public boolean equals(Object o) { /* ... */ }
    @Override public int hashCode() { /* ... */ }
    @Override public String toString() { /* ... */ }
}

// ■ 変換後（Java 21 Record）
// equals, hashCode, toString, getter(userId(), userName()) が自動生成される
public record UserSummaryDto(Long userId, String userName) {}
```

### 11-7. Pattern Matching instanceof（Java 16+）

```java
// ■ 変換前
if (obj instanceof String) {
    String s = (String) obj;
    System.out.println(s.toUpperCase());
}

// ■ 変換後
if (obj instanceof String s) {
    System.out.println(s.toUpperCase());
}
```

---

## 12. 設定ファイルの変換

### 12-1. dicon ファイル → application.properties / @Configuration

```xml
<!-- ■ 変換前（app.dicon）-->
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE components PUBLIC "-//SEASAR//DTD S2Container 2.4//EN"
    "http://www.seasar.org/dtd/components24.dtd">
<components>
    <include path="convention.dicon"/>
    <include path="jta.dicon"/>
    <include path="jdbc.dicon"/>
    <component class="org.seasar.extension.jdbc.manager.JdbcManagerImpl">
        <property name="maxRows">0</property>
        <property name="fetchSize">0</property>
        <property name="queryTimeout">0</property>
    </component>
</components>
```

```properties
# ■ 変換後（application.properties）
spring.datasource.url=jdbc:oracle:thin:@//localhost:1521/XEPDB1
spring.datasource.username=myapp_user
spring.datasource.password=password
spring.datasource.hikari.maximum-pool-size=20
mybatis.configuration.default-fetch-size=0
mybatis.configuration.default-statement-timeout=0
```

### 12-2. web.xml → Spring Boot 自動設定

| web.xml 設定 | Spring Boot 相当 |
|-------------|----------------|
| `<servlet>` DispatcherServlet | 自動設定（不要）|
| `<filter>` CharacterEncodingFilter | `server.servlet.encoding.*` |
| `<session-config>` | `server.servlet.session.timeout` |
| `<error-page>` | `@ControllerAdvice` / `ErrorController` |
| `<security-constraint>` | `SecurityConfig.java` |
| `<context-param>` | `application.properties` |

---

## 13. 自動変換ツールの適用ルール

### 13-1. OpenRewrite による自動変換

以下のレシピを `pom.xml` に設定済み（`mvn rewrite:run` で実行）:

| レシピ | 変換内容 |
|--------|---------|
| `UpgradeToJava21` | Java 7→21 の言語仕様変換（型推論、Stream API等）|
| `JavaxMigrationToJakarta` | javax.* → jakarta.* の一括変換 |

```bash
# 自動変換の実行
mvn rewrite:run

# 変更内容の確認
git diff src/

# コンパイルエラーがないか確認
mvn clean compile
```

### 13-2. 手動対応が必要な項目

OpenRewrite では自動変換できないため手動対応が必要なもの：

| 項目 | 理由 | 対応方法 |
|------|------|---------|
| `@Execute` → `@GetMapping` / `@PostMapping` | SAStruts 固有の意味論 | 画面設計に基づいて手動変換 |
| S2Dao の SQL ファイル | MyBatis XML への変換は意味論が変わる | SQLを確認しながら手動変換 |
| `ActionForm` → DTO | フィールドの public/private 変更 | 手動で変換 |
| `ActionMessages` → `RedirectAttributes` | 設計判断が必要 | 手動で変換 |
| dicon ファイル | Bean 定義の意図を解釈する必要がある | 手動で `@Configuration` に変換 |
| カスタムバリデーター | SAStruts 固有の API | Jakarta Validation で再実装 |

### 13-3. 変換作業の推奨順序

```
Step 1: mvn rewrite:run  （自動変換：Java21移行 + javax→jakarta）
Step 2: mvn clean compile  （コンパイルエラー確認）
Step 3: 手動変換（Action→Controller, Form, DAO など）
Step 4: mvn test  （テスト実行・確認）
```

> ⚠️ OpenRewrite の `JavaxMigrationToJakarta` レシピが javax→jakarta 変換を行うため、
> `replace_javax_to_jakarta.sh` は OpenRewrite で変換しきれなかった箇所の
> 補完用として使用してください。両方を同時に実行する必要はありません。

> ⚠️ **変換してはいけない javax パッケージ（Java SE に属する）:**
> `javax.sql.*` / `javax.naming.*` / `javax.net.*` / `javax.swing.*` /
> `javax.sound.*` / `javax.imageio.*` / `javax.xml.parsers.*` /
> `javax.xml.transform.*` / `javax.crypto.*` / `javax.security.auth.*`
