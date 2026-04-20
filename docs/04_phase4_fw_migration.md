# フェーズ4: SAStruts → Spring Boot 3.x 移行手順

## 移行方針

SAStruts の「Convention over Configuration（規約によるURL自動マッピング）」を
Spring Boot の明示的な `@RequestMapping` / `@GetMapping` / `@PostMapping` で置き換える。

> 詳細な対応表は [mapping_table.md](mapping_table.md) を参照。

---

## 4-1. Spring Boot プロジェクトの作成

```bash
# Spring Initializr からプロジェクト生成
# または https://start.spring.io/ でGUI操作
curl https://start.spring.io/starter.zip \
  -d dependencies=web,data-jpa,thymeleaf,validation,security,actuator,mybatis \
  -d type=maven-project \
  -d language=java \
  -d bootVersion=3.3.4 \
  -d javaVersion=21 \
  -d groupId=com.example \
  -d artifactId=myapp \
  -d packaging=war \
  -o myapp.zip

unzip myapp.zip -d myapp
```

---

## 4-2. dicon ファイルの移行

### app.dicon → application.properties / @Configuration

```java
// ■ 旧: app.dicon
// <component class="com.example.UserServiceImpl"/>

// ■ 新: @Service で自動登録（ComponentScan）
@Service
public class UserServiceImpl implements UserService { ... }

// ■ 手動登録が必要な場合 → @Configuration + @Bean
@Configuration
public class AppConfig {
    @Bean
    public SomeUtility someUtility() {
        return new SomeUtility("設定値");
    }
}
```

### interceptor.dicon → @Aspect

```java
// ■ 旧: interceptor.dicon
// <component class="com.example.LogInterceptor"/>

// ■ 新: Spring AOP
@Aspect
@Component
public class LogAspect {

    private static final Logger log = LoggerFactory.getLogger(LogAspect.class);

    @Around("execution(* com.example.app.web..*Controller.*(..))")
    public Object logAround(ProceedingJoinPoint joinPoint) throws Throwable {
        log.info("開始: {}", joinPoint.getSignature());
        long start = System.currentTimeMillis();
        try {
            Object result = joinPoint.proceed();
            log.info("完了: {} ({}ms)", joinPoint.getSignature(),
                     System.currentTimeMillis() - start);
            return result;
        } catch (Exception e) {
            log.error("エラー: {}", joinPoint.getSignature(), e);
            throw e;
        }
    }
}
```

---

## 4-3. Action クラスの移行手順

### 手順

1. `XxxAction.java` → `XxxController.java` にリネーム
2. クラスアノテーションを変更:
   - `@Component` → `@Controller`
   - `@RequestMapping("/xxx")` を追加
3. `@Resource` → `@Autowired`（または `@RequiredArgsConstructor` + `final` フィールド）
4. メソッドを変換:
   - `@Execute(validator=false)` → `@GetMapping` / `@PostMapping`
   - `@Execute(validator=true, input="xxx.jsp")` → `@PostMapping` + `@Valid` + `BindingResult`
5. フォームオブジェクトをメソッド引数として受け取る形式に変更
6. 戻り値文字列をThymeleafテンプレート名に変更
7. `redirect:` プレフィックスはそのまま使用可能

### 変換例

```java
// ■ 旧: SAStruts Action
@Component
public class ProductAction {
    public ProductForm productForm;
    
    @Resource
    private ProductService productService;
    
    @Execute(validator = false)
    public String index() {
        productForm.products = productService.findAll();
        return "product/index.jsp";
    }
    
    @Execute(validator = true, input = "index.jsp")
    public String create() {
        productService.create(productForm);
        return "redirect:/product/";
    }
}

// ■ 新: Spring Boot Controller
@Controller
@RequestMapping("/product")
@RequiredArgsConstructor
public class ProductController {
    
    private final ProductService productService;
    
    @GetMapping
    public String index(Model model) {
        model.addAttribute("products", productService.findAll());
        model.addAttribute("productForm", new ProductForm());
        return "product/index";           // templates/product/index.html
    }
    
    @PostMapping
    public String create(@Valid @ModelAttribute ProductForm productForm,
                         BindingResult result,
                         RedirectAttributes redirectAttributes) {
        if (result.hasErrors()) {
            return "product/index";
        }
        productService.create(productForm);
        redirectAttributes.addFlashAttribute("successMessage", "登録しました");
        return "redirect:/product";
    }
}
```

---

## 4-4. S2Dao → MyBatis / Spring Data JPA の移行

### S2Dao の SQL ファイル → MyBatis XML マッパー

S2Dao のSQLファイル（`XxxDao_findXxx.sql`）は MyBatis の XML マッパーに変換する。

```
src/main/java/com/example/dao/UserDao_findByName.sql
↓ 変換
src/main/resources/mybatis/mapper/UserMapper.xml
```

**S2Dao と MyBatis の記法対応：**

| S2Dao 記法 | MyBatis 記法 |
|-----------|------------|
| `/*paramName*/0` | `#{paramName}` |
| `/*%starts(paramName)*/''` | `LIKE #{paramName} \|\| '%'` |
| `-- IF paramName != null` / `-- END` | `<if test="paramName != null">` / `</if>` |
| `-- BEGIN` | `<where>` タグ |

---

## 4-5. JSP → Thymeleaf の移行

JSP を継続利用する場合は追加の依存ライブラリが必要（Spring Boot 3.x / Jakarta EE 対応）：

```xml
<!-- pom.xml に追加（JSP を継続利用する場合のみ）-->
<dependency>
    <groupId>org.apache.tomcat.embed</groupId>
    <artifactId>tomcat-embed-jasper</artifactId>
    <scope>provided</scope>
</dependency>
<dependency>
    <groupId>org.glassfish.web</groupId>
    <artifactId>jakarta.servlet.jsp.jstl</artifactId>
</dependency>
```

> ⚠️ 実行可能 JAR では JSP に制限があるため、WAR パッケージング + 外部 Tomcat 10.x を推奨。

長期的には Thymeleaf への移行を推奨。

```bash
# JSP → Thymeleaf の一括変換ヒント
# 1. ファイル拡張子変換
find src/main/webapp/WEB-INF/view -name "*.jsp" | \
    while IFS= read -r jsp; do
        html="${jsp/WEB-INF\/view/resources\/templates}"
        html="${html/.jsp/.html}"
        cp "$jsp" "$html"
    done

# 2. 変換が必要な主な記法
# c:forEach → th:each
# c:if      → th:if  
# ${fn:escapeXml(x)} → th:text="${x}"
# <s:url>   → th:href="@{...}"
```

---

## 4-6. 段階的移行アプローチ

大規模システムの場合、一括移行ではなく画面単位で段階的に移行する：

```
Phase 4-A: 認証/認可 (Spring Security 設定)
Phase 4-B: 参照系画面（一覧・詳細）の移行
Phase 4-C: 更新系画面（登録・編集・削除）の移行
Phase 4-D: 検索画面・複雑なクエリの移行
Phase 4-E: バッチ処理の移行（Spring Batch 検討）
Phase 4-F: 外部システム連携の移行
```
