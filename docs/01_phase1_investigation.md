# フェーズ1: 事前調査・依存関係の棚卸し

## 目的

移行前に現行システムの全体像を把握し、移行リスクを特定する。

---

## 1-1. アプリケーション構成の確認

### チェックリスト

```
□ デプロイ形式（WAR / EAR）
□ モジュール数（サブプロジェクトの数）
□ 画面（Action）数
□ バッチ処理の有無・件数
□ 外部システム連携（Web API / Web サービス / ファイル連携）
□ スケジューラー（Quartz 等）の有無
□ 帳票出力（JasperReports / iText 等）の有無
□ 認証方式（フォーム認証 / LDAP / SAML 等）
```

### ライブラリ一覧の取得

```bash
# WEB-INF/lib の jar ファイルを一覧化
find WEB-INF/lib -name "*.jar" | sort > target/lib_list.txt

# Maven 依存関係ツリーを出力
mvn dependency:tree -Doutput=target/dependency_tree.txt

# 各 jar のバージョンを確認
find WEB-INF/lib -name "*.jar" -exec sh -c \
    'echo "$1: $(unzip -p "$1" META-INF/MANIFEST.MF 2>/dev/null | grep -E "Implementation-Version|Bundle-Version" | head -1)"' \
    _ {} \; > target/jar_versions.txt
```

---

## 1-2. SAStruts / Seasar2 依存ライブラリの確認

移行対象となる主要ライブラリと移行先：

| 旧ライブラリ | バージョン | 移行先 |
|------------|---------|--------|
| `sastruts-*.jar` | 1.0.x | Spring MVC |
| `s2-tiger-*.jar` | 2.4.x | Spring Framework |
| `s2jdbc-gen-*.jar` | - | Spring Data JPA / Flyway |
| `s2dao-*.jar` | - | MyBatis |
| `doma-*.jar` | - | Doma 2.x（継続可）|
| `ognl-*.jar` | - | Spring EL |
| `struts-*.jar` | 1.2.x | Spring MVC |
| `commons-validator-*.jar` | - | Jakarta Bean Validation |

---

## 1-3. 調査ツールの実行

### (a) 非推奨API・削除済みAPI の検出

```bash
# スクリプトを実行
chmod +x scripts/check_deprecated_api.sh
./scripts/check_deprecated_api.sh target/myapp.jar src/main/java
```

### (b) OpenRewrite による事前分析

```bash
# 変更なしでレポートだけ出力（DRY RUN）
mvn rewrite:dryRun

# 対象レシピを指定して実行
mvn rewrite:run \
    -Drewrite.activeRecipes=org.openrewrite.java.migrate.UpgradeToJava21
```

### (c) OWASP 依存チェック（脆弱性スキャン）

```bash
# 旧ライブラリの脆弱性を確認
mvn org.owasp:dependency-check-maven:check
# レポート: target/dependency-check-report.html
```

---

## 1-4. 移行難易度の評価

各コンポーネントの移行難易度を評価して優先順位を決める：

| コンポーネント | 移行難易度 | 移行方針 |
|-------------|---------|--------|
| 単純な画面（一覧・詳細） | 低 | Action → Controller へ変換 |
| 検索画面（動的SQL） | 中 | MyBatis で SQL 移植 |
| ファイルアップロード | 低 | Spring の MultipartFile 使用 |
| PDF帳票出力 | 中 | JasperReports は継続可 |
| バッチ処理 | 高 | Spring Batch への移行を検討 |
| 外部WebサービスIF | 中 | Spring RestTemplate / WebClient |
| 認証・認可 | 高 | Spring Security へ移行 |

---

## 1-5. 作業量見積もり

```
移行ボリューム例:
  - 画面（Action クラス）数 × 2〜4時間 = Controller 移行工数
  - DAOクラス数 × 1〜3時間 = Repository 移行工数
  - dicon ファイル数 × 0.5〜2時間 = 設定移行工数
  - JSP ページ数 × 1〜3時間 = Thymeleaf 移行工数
  - テストクラス数 × 1〜2時間 = JUnit 5 移行工数
```
