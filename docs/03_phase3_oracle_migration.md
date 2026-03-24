# フェーズ3: Oracle 11g → Oracle 21c/23c 移行手順

## Oracle バージョン比較

| 機能 | Oracle 11g | Oracle 21c | Oracle 23c |
|------|-----------|-----------|-----------|
| JSON ネイティブ型 | なし | あり | あり（強化）|
| FETCH FIRST（ページング）| なし | あり | あり |
| Invisible Columns | なし | あり | あり |
| Blockchain Tables | なし | あり | あり |
| SQL Domains | なし | なし | **あり（新機能）**|
| True Cache | なし | なし | **あり（新機能）**|

---

## 3-1. 非互換チェックの実行

```bash
# Oracle 非互換SQL 検出スクリプトを実行（新環境のOracle 21c/23c で実行）
sqlplus system/password@new_db @scripts/check_oracle_incompatible_sql.sql

# レポート確認
cat target/migration-reports/oracle_incompatible_check.log
```

---

## 3-2. JDBCドライバの更新

```xml
<!-- pom.xml: ojdbc6（11g用）→ ojdbc11（21c/23c用）-->
<!-- 変更前 -->
<dependency>
    <groupId>com.oracle</groupId>
    <artifactId>ojdbc6</artifactId>
    <version>11.2.0.3</version>
</dependency>

<!-- 変更後 -->
<dependency>
    <groupId>com.oracle.database.jdbc</groupId>
    <artifactId>ojdbc11</artifactId>
    <version>23.4.0.24.05</version>
</dependency>
```

---

## 3-3. 非互換SQL の修正

### (a) (+) 外部結合 → ANSI LEFT/RIGHT JOIN

```sql
-- ■ 変換前（Oracle 11g 独自記法）
SELECT a.ORDER_ID, b.CUSTOMER_NAME
FROM ORDERS a, CUSTOMERS b
WHERE a.CUSTOMER_ID = b.CUSTOMER_ID(+);

-- ■ 変換後（ANSI 標準・Oracle 21c 推奨）
SELECT a.ORDER_ID, b.CUSTOMER_NAME
FROM ORDERS a
LEFT OUTER JOIN CUSTOMERS b ON a.CUSTOMER_ID = b.CUSTOMER_ID;
```

### (b) ROWNUM ページング → FETCH FIRST

```sql
-- ■ 変換前（Oracle 11g のページング）
SELECT * FROM (
    SELECT ROWNUM AS RN, T.*
    FROM (
        SELECT * FROM ORDERS ORDER BY ORDER_DATE
    ) T
    WHERE ROWNUM <= 20
)
WHERE RN > 10;

-- ■ 変換後（Oracle 12c以降、21c 推奨）
SELECT *
FROM ORDERS
ORDER BY ORDER_DATE
OFFSET 10 ROWS FETCH FIRST 10 ROWS ONLY;
```

### (c) LONG 型 → CLOB への移行

```sql
-- LONG 型カラムを CLOB に変換
ALTER TABLE MYAPP.BIG_TEXT_TABLE ADD NOTES_CLOB CLOB;
UPDATE MYAPP.BIG_TEXT_TABLE SET NOTES_CLOB = TO_LOB(NOTES);
ALTER TABLE MYAPP.BIG_TEXT_TABLE DROP COLUMN NOTES;
ALTER TABLE MYAPP.BIG_TEXT_TABLE RENAME COLUMN NOTES_CLOB TO NOTES;
```

---

## 3-4. 文字コードの対応

Oracle 11g で JA16SJIS を使用している場合：

```sql
-- 現在の文字コードを確認
SELECT VALUE FROM NLS_DATABASE_PARAMETERS WHERE PARAMETER = 'NLS_CHARACTERSET';

-- AL32UTF8 への変換は Database Migration Assistant を使用
-- または: 新規DBを AL32UTF8 で作成してデータ移行
```

```bash
# Data Pump を使った文字コード変換を含む移行
./scripts/db_export_import.sh export
./scripts/db_export_import.sh import
```

---

## 3-5. 接続文字列の更新

```properties
# ■ 変更前（Oracle 11g / SID 接続）
jdbc.url=jdbc:oracle:thin:@old-host:1521:ORCL

# ■ 変更後（Oracle 21c/23c / サービス名接続 ※推奨）
spring.datasource.url=jdbc:oracle:thin:@//new-host:1521/XEPDB1

# ■ TNS 名を使う場合
spring.datasource.url=jdbc:oracle:thin:@(DESCRIPTION=(ADDRESS=(PROTOCOL=TCP)(HOST=new-host)(PORT=1521))(CONNECT_DATA=(SERVICE_NAME=XEPDB1)))
```

---

## 3-6. Oracle 21c/23c の新機能活用（任意）

### JSON ネイティブ型（Oracle 21c+）

```sql
-- JSON 型カラムの追加
ALTER TABLE MYAPP.PRODUCTS ADD ATTRIBUTES JSON;

-- JSON 操作
UPDATE MYAPP.PRODUCTS
SET ATTRIBUTES = '{"color": "red", "size": "M"}'
WHERE PRODUCT_ID = 1;

SELECT p.PRODUCT_ID, p.ATTRIBUTES.color
FROM MYAPP.PRODUCTS p
WHERE p.ATTRIBUTES.size = 'M';
```

### True Cache（Oracle 23c - 読み取り専用キャッシュ）

```
True Cache は本番環境への Read-only キャッシュを提供。
DB 側の設定のみで有効化でき、アプリ変更不要。
参照系の多いシステムに効果的。
```

---

## 3-7. 移行後の確認

```sql
-- テーブル件数確認
SELECT TABLE_NAME, NUM_ROWS
FROM USER_TABLES
ORDER BY TABLE_NAME;

-- シーケンス確認
SELECT SEQUENCE_NAME, LAST_NUMBER
FROM USER_SEQUENCES
ORDER BY SEQUENCE_NAME;

-- インデックス確認
SELECT INDEX_NAME, TABLE_NAME, STATUS
FROM USER_INDEXES
WHERE STATUS != 'VALID'
ORDER BY TABLE_NAME, INDEX_NAME;

-- 無効なオブジェクトの確認
SELECT OBJECT_NAME, OBJECT_TYPE, STATUS
FROM USER_OBJECTS
WHERE STATUS = 'INVALID'
ORDER BY OBJECT_TYPE, OBJECT_NAME;
```
