# SAStruts ⇔ Spring Boot 3.x 対応表

## アノテーション対応表

| SAStruts / Seasar2 | Spring Boot 3.x | 説明 |
|-------------------|-----------------|------|
| `@Component` (Action) | `@Controller` | コントローラーとしてBean登録 |
| `@Execute(validator=false)` | `@GetMapping` / `@PostMapping` | HTTPメソッドとパスのマッピング |
| `@Execute(validator=true, input="xxx.jsp")` | `@PostMapping` + `@Valid` + `BindingResult` | バリデーション付きPOST処理 |
| `@Resource` (Seasar2) | `@Autowired` または `@Inject` | 依存性注入 |
| `@Component` (Service) | `@Service` | サービス層のBean登録 |
| `@Required` (バリデーション) | `@NotNull` / `@NotBlank` | 必須チェック |
| `@MaxLength(n)` | `@Size(max=n)` | 最大文字数チェック |
| `@MinLength(n)` | `@Size(min=n)` | 最小文字数チェック |
| `@IntRange(min=m, max=n)` | `@Min(m)` `@Max(n)` | 数値範囲チェック |
| `@Email` (SAStruts) | `@Email` (Jakarta) | メールアドレス形式チェック |
| `@Digit` | `@Digits` | 数字チェック |

## クラス種別対応表

| SAStruts 種別 | Spring Boot 種別 | ファイル |
|-------------|----------------|--------|
| `XxxAction` | `XxxController` | `web/xxx/XxxController.java` |
| `XxxForm` (`ActionForm`) | `XxxForm` (POJO) | `dto/XxxForm.java` |
| `XxxService` / `XxxServiceImpl` | 同じ | `service/XxxService*.java` |
| `XxxDao` (S2Dao) | `XxxRepository` (JPA) | `repository/XxxRepository.java` |
| `XxxDao` (S2Dao) | `XxxMapper` (MyBatis) | `repository/XxxMapper.java` |
| `XxxEntity` | `XxxEntity` (`@Entity`) | `entity/XxxEntity.java` |

## 設定ファイル対応表

| SAStruts ファイル | Spring Boot 相当 | 説明 |
|-----------------|----------------|------|
| `app.dicon` | `application.properties` | アプリ設定 |
| `jdbc.dicon` | `application.properties` (datasource.*) | DB接続設定 |
| `customizer.dicon` | `SecurityConfig.java` | セキュリティ設定 |
| `interceptor.dicon` | `@Aspect` クラス | AOP/インターセプター |
| `convention.dicon` | `@SpringBootApplication` | 自動設定（Convention over Configuration） |
| `web.xml` | （不要）Spring Boot が自動設定 | サーブレット設定 |
| `struts-config.xml` | `@RequestMapping` アノテーション | URL マッピング |
| `validator.xml` | Bean Validation アノテーション | バリデーション設定 |
| `log4j.properties` | `logback-spring.xml` | ログ設定 |

## ビュー対応表

| SAStruts / JSP | Thymeleaf | 説明 |
|---------------|-----------|------|
| `<c:forEach var="x" items="${list}">` | `th:each="x : ${list}"` | 繰り返し |
| `${fn:escapeXml(x.name)}` | `th:text="${x.name}"` | テキスト出力（自動エスケープ） |
| `<c:if test="${condition}">` | `th:if="${condition}"` | 条件分岐 |
| `<c:choose>` / `<c:when>` | `th:switch` / `th:case` | 複数条件分岐 |
| `<s:url value="/user/"/>` | `th:href="@{/user}"` | URLリンク |
| `<html:text property="name"/>` | `th:field="*{name}"` | フォーム入力フィールド |
| `<html:errors property="name"/>` | `th:errors="*{name}"` | バリデーションエラー |
| `<s:form action="create">` | `th:action="@{/user}" method="post"` | フォームタグ |
| `<fmt:message key="label.xxx"/>` | `th:text="#{label.xxx}"` | メッセージ国際化 |

## URL マッピング対応表

| SAStruts 規約 | Spring Boot 設定 |
|-------------|----------------|
| `/user/` → `UserAction#index()` | `@GetMapping` on `@RequestMapping("/user")` |
| `/user/create` → `UserAction#create()` | `@PostMapping` |
| `/user/detail` → `UserAction#detail()` | `@GetMapping("/{id}")` または `@GetMapping("/detail")` |
| `/user/edit` → `UserAction#edit()` | `@GetMapping("/{id}/edit")` |
| `redirect:/user/` | `return "redirect:/user"` |

## リダイレクト / フォワード 対応表

| SAStruts | Spring Boot |
|---------|-------------|
| `return "redirect:/user/"` | `return "redirect:/user"` |
| `return "user/index.jsp"` | `return "user/index"` (Thymeleaf) |
| `addMessage("success")` | `redirectAttributes.addFlashAttribute("successMessage", "...")` |
| `ActionMessages` | `BindingResult` / `RedirectAttributes` |
