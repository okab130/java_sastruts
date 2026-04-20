# SAStruts / Java7 / Oracle11g → Java21 / Oracle最新版 移行ガイド

## 概要

本リポジトリは、SAStruts + Java 7 + Oracle 11g で構築された Web アプリケーションを  
**Java 21 + Oracle 21c/23c + Spring Boot 3.x** へ移行するためのガイドおよびサンプルコードを提供します。

---

## 移行の全体方針

```
┌─────────────────────────────────────────────────────┐
│ 現行環境                                              │
│  Java 7 / SAStruts(Seasar2) / Oracle 11g / Tomcat 7 │
└───────────────────────┬─────────────────────────────┘
                        │
         段階的に移行（リスク分散）
                        │
    ┌───────────────────┼───────────────────┐
    │ Step 1            │ Step 2            │ Step 3
    ▼                   ▼                   ▼
Oracle移行          Java移行           FW移行
11g→21c/23c       Java7→Java21     SAStruts→Spring Boot
                        │
                        ▼
┌─────────────────────────────────────────────────────┐
│ 目標環境                                              │
│  Java 21 / Spring Boot 3.x / Oracle 21c or 23c      │
│  / Tomcat 10.x or 組み込みTomcat                     │
└─────────────────────────────────────────────────────┘
```

> **SAStruts / Seasar2 は 2016年にEOL（End of Life）** のため、  
> セキュリティパッチが提供されず、Java 21 での動作保証もありません。  
> Spring Boot 3.x への移行を強く推奨します。

---

## ディレクトリ構成

```
.
├── README.md                    # 本ファイル（移行ガイド）
├── pom.xml                      # Maven ビルド定義（Spring Boot 3.x / Java 21対応）
├── docs/
│   ├── 01_phase1_investigation.md   # フェーズ1: 事前調査手順
│   ├── 02_phase2_java_migration.md  # フェーズ2: Java 7→21 移行手順
│   ├── 03_phase3_oracle_migration.md# フェーズ3: Oracle 11g→21c 移行手順
│   ├── 04_phase4_fw_migration.md    # フェーズ4: SAStruts→Spring Boot 移行手順
│   ├── 05_phase5_testing.md         # フェーズ5: テスト・品質保証
│   ├── 06_phase6_cutover.md         # フェーズ6: カットオーバー手順
│   └── mapping_table.md             # SAStruts⇔Spring Boot 対応表
├── scripts/
│   ├── check_deprecated_api.sh      # 非推奨API検出スクリプト
│   ├── replace_javax_to_jakarta.sh  # javax→jakarta 一括置換スクリプト
│   ├── check_oracle_incompatible_sql.sql  # Oracle非互換SQL検出
│   └── db_export_import.sh          # Oracle Data Pump エクスポート/インポート
└── src/
    ├── main/
    │   ├── java/com/example/app/
    │   │   ├── config/          # Spring設定クラス
    │   │   ├── web/             # Controller（旧Actionクラス）
    │   │   ├── service/         # サービス層
    │   │   ├── repository/      # リポジトリ層（旧DAO）
    │   │   ├── entity/          # エンティティ（旧Entity）
    │   │   └── dto/             # フォーム・DTOクラス
    │   └── resources/
    │       ├── application.properties   # アプリ設定
    │       ├── logback-spring.xml       # ログ設定
    │       ├── templates/               # Thymeleafテンプレート
    │       └── mybatis/mapper/          # MyBatis SQLマッパー
    └── test/
        └── java/com/example/app/       # テストコード（JUnit 5）
```

---

## 移行フェーズ一覧

| フェーズ | 内容 | 詳細ドキュメント |
|---------|------|----------------|
| **Phase 1** | 事前調査・依存関係棚卸し | [docs/01_phase1_investigation.md](docs/01_phase1_investigation.md) |
| **Phase 2** | Java 7 → Java 21 移行 | [docs/02_phase2_java_migration.md](docs/02_phase2_java_migration.md) |
| **Phase 3** | Oracle 11g → Oracle 21c/23c 移行 | [docs/03_phase3_oracle_migration.md](docs/03_phase3_oracle_migration.md) |
| **Phase 4** | SAStruts → Spring Boot 3.x 移行 | [docs/04_phase4_fw_migration.md](docs/04_phase4_fw_migration.md) |
| **Phase 5** | テスト・品質保証 | [docs/05_phase5_testing.md](docs/05_phase5_testing.md) |
| **Phase 6** | カットオーバー | [docs/06_phase6_cutover.md](docs/06_phase6_cutover.md) |

### 変換仕様・対応表

| ドキュメント | 内容 |
|------------|------|
| [docs/java_conversion_spec.md](docs/java_conversion_spec.md) | **Java ソース変換仕様書**（import・クラス・アノテーション・DAO・Entity等の変換ルール全網羅）|
| [docs/mapping_table.md](docs/mapping_table.md) | SAStruts ⇔ Spring Boot アノテーション/クラス/設定ファイル対応表 |

---

## クイックスタート（新環境での動作確認）

```bash
# 1. JDK 21 のインストール確認
java -version   # openjdk 21.x.x を確認

# 2. ビルド
mvn clean package -DskipTests

# 3. 起動
mvn spring-boot:run
# または（WAR パッケージングのため -SNAPSHOT 付き）
java -jar target/myapp-1.0.0-SNAPSHOT.war

# 4. ブラウザで確認
# http://localhost:8080
```

---

## 主要な技術スタック（移行後）

> ※ 以下は検証済みの推奨バージョンです。実際の移行時点での最新安定版を確認してください。

| 分類 | 旧（移行前） | 新（移行後） |
|------|------------|------------|
| Java | 7 | **21 (LTS)** |
| フレームワーク | SAStruts 1.0.x | **Spring Boot 3.3.x** |
| DI コンテナ | Seasar2 (S2Container) | **Spring Framework 6.x** |
| データアクセス | S2Dao / S2JDBC | **MyBatis 3.x / Spring Data JPA** |
| バリデーション | SAStruts Validator | **Jakarta Bean Validation 3.x** |
| テンプレートエンジン | JSP + JSTL | **Thymeleaf 3.x**（または JSP継続） |
| ビルドツール | Ant / Maven | **Maven 3.9.x** |
| アプリサーバ | Tomcat 7 | **Tomcat 10.x（組み込み）** |
| DB | Oracle 11g | **Oracle 21c / 23c** |
| JDBC ドライバ | ojdbc6 | **ojdbc11** |
| ログ | Log4j 1.x | **Logback + SLF4J** |
| テスト | JUnit 4 | **JUnit 5 (Jupiter)** |
| Java EE | javax.* | **jakarta.*** |
