-- =============================================================================
-- check_oracle_incompatible_sql.sql
-- 目的: Oracle 11g → Oracle 21c/23c の移行で非互換となるSQLパターンを検出する
--
-- 使い方（Oracle 21c/23c の新環境で実行）:
--   sqlplus system/password@new_db @scripts/check_oracle_incompatible_sql.sql
--
-- または SQLcl / SQL Developer での実行も可
-- =============================================================================

SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON SIZE UNLIMITED
SPOOL target/migration-reports/oracle_incompatible_check.log

PROMPT ============================================================
PROMPT  Oracle 11g → 21c/23c 非互換SQL検出レポート
PROMPT  実行日時: &&_DATE
PROMPT ============================================================

-- =============================================================================
-- [1] 廃止予定の機能使用状況の確認
--     DBA_FEATURE_USAGE_STATISTICS で旧機能の使用を確認
-- =============================================================================
PROMPT
PROMPT [1] 廃止予定機能の使用状況
PROMPT ---------------------------------------------------------------

SELECT
    NAME,
    VERSION,
    DETECTED_USAGES,
    CURRENTLY_USED,
    LAST_USAGE_DATE
FROM DBA_FEATURE_USAGE_STATISTICS
WHERE DETECTED_USAGES > 0
  AND NAME IN (
      'Oracle Multimedia',            -- Oracle 21c で削除
      'Oracle XML DB',                -- 設定要確認
      'Label Security',               -- 確認必要
      'Database Vault'                -- バージョン確認
  )
ORDER BY NAME;

-- =============================================================================
-- [2] (+) 外部結合記法の使用箇所を検出
--     Oracle独自の (+) 外部結合 → ANSI JOIN への変換が必要
-- =============================================================================
PROMPT
PROMPT [2] Oracle独自の (+) 外部結合記法の使用箇所
PROMPT ---------------------------------------------------------------

SELECT
    OWNER,
    NAME AS OBJECT_NAME,
    TYPE,
    LINE,
    TRIM(TEXT) AS SQL_TEXT
FROM DBA_SOURCE
WHERE REGEXP_LIKE(TEXT, '\(\+\)')
  AND OWNER = 'MYAPP'
ORDER BY NAME, LINE;

-- =============================================================================
-- [3] ROWNUMによるページング処理の検出
--     Oracle 12c以降はFETCH FIRST/OFFSET FETCHを使用推奨
--     ※廃止はされていないが移行推奨
-- =============================================================================
PROMPT
PROMPT [3] ROWNUM を使用したページング処理
PROMPT ---------------------------------------------------------------

SELECT
    OWNER,
    NAME AS OBJECT_NAME,
    TYPE,
    LINE,
    TRIM(TEXT) AS SQL_TEXT
FROM DBA_SOURCE
WHERE REGEXP_LIKE(TEXT, 'ROWNUM\s*(<=|<|=)', 'i')
  AND OWNER = 'MYAPP'
ORDER BY NAME, LINE;

-- =============================================================================
-- [4] 廃止されたデータ型・関数の使用確認
-- =============================================================================
PROMPT
PROMPT [4] 廃止・変更されたデータ型・関数の使用
PROMPT ---------------------------------------------------------------

SELECT
    OWNER,
    NAME AS OBJECT_NAME,
    TYPE,
    LINE,
    TRIM(TEXT) AS SQL_TEXT
FROM DBA_SOURCE
WHERE (
    -- LONG型（古いデータ型、CLOBへ移行推奨）
    REGEXP_LIKE(TEXT, '\bLONG\b', 'i')
    -- NLS_DATE_FORMAT への暗黙的依存
    OR REGEXP_LIKE(TEXT, 'TO_DATE\s*\(', 'i')
)
  AND OWNER = 'MYAPP'
ORDER BY NAME, LINE;

-- =============================================================================
-- [5] 使用中のLONG型カラムの確認（CLOBへ移行推奨）
-- =============================================================================
PROMPT
PROMPT [5] LONG型カラムを持つテーブル（CLOB移行推奨）
PROMPT ---------------------------------------------------------------

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE
FROM DBA_TAB_COLUMNS
WHERE DATA_TYPE IN ('LONG', 'LONG RAW')
  AND OWNER = 'MYAPP'
ORDER BY TABLE_NAME, COLUMN_NAME;

-- =============================================================================
-- [6] 文字コードの確認
--     JA16SJIS → AL32UTF8（Unicode）への移行確認
-- =============================================================================
PROMPT
PROMPT [6] データベース文字コードの確認
PROMPT ---------------------------------------------------------------

SELECT
    'DB CHARACTER SET' AS ITEM,
    VALUE AS CURRENT_VALUE,
    CASE VALUE
        WHEN 'AL32UTF8' THEN '✓ 推奨設定（Unicode UTF-8）'
        WHEN 'JA16SJIS' THEN '▲ 要変換: AL32UTF8 への移行を検討してください'
        WHEN 'JA16EUC'  THEN '▲ 要変換: AL32UTF8 への移行を検討してください'
        ELSE '確認が必要: ' || VALUE
    END AS STATUS
FROM NLS_DATABASE_PARAMETERS
WHERE PARAMETER = 'NLS_CHARACTERSET'
UNION ALL
SELECT
    'NATIONAL CHARACTER SET',
    VALUE,
    CASE VALUE
        WHEN 'AL16UTF16' THEN '✓ 推奨設定'
        ELSE '確認が必要: ' || VALUE
    END
FROM NLS_DATABASE_PARAMETERS
WHERE PARAMETER = 'NLS_NCHAR_CHARACTERSET';

-- =============================================================================
-- [7] 統計情報の収集状況確認（パフォーマンス確認用）
-- =============================================================================
PROMPT
PROMPT [7] テーブル統計情報の収集状況（移行後に要実行）
PROMPT ---------------------------------------------------------------

SELECT
    TABLE_NAME,
    NUM_ROWS,
    LAST_ANALYZED,
    CASE
        WHEN LAST_ANALYZED IS NULL THEN '★ 統計未収集'
        WHEN LAST_ANALYZED < SYSDATE - 30 THEN '▲ 30日以上未収集'
        ELSE '✓ 収集済み'
    END AS STATUS
FROM DBA_TABLES
WHERE OWNER = 'MYAPP'
ORDER BY TABLE_NAME;

-- =============================================================================
-- [8] 非互換SQL変換サンプル
--     ※ 実際に変換する際の参考用（コメントアウト済み）
-- =============================================================================
PROMPT
PROMPT [8] SQL変換サンプル（参考）
PROMPT ---------------------------------------------------------------

PROMPT
PROMPT --- (+) 外部結合 → ANSI LEFT JOIN への変換例 ---
PROMPT
PROMPT 【変換前（Oracle 11g 旧記法）】
PROMPT   SELECT a.col1, b.col2
PROMPT   FROM table_a a, table_b b
PROMPT   WHERE a.id = b.id(+);
PROMPT
PROMPT 【変換後（ANSI 標準・Oracle 21c 推奨）】
PROMPT   SELECT a.col1, b.col2
PROMPT   FROM table_a a
PROMPT   LEFT OUTER JOIN table_b b ON a.id = b.id;
PROMPT

PROMPT --- ROWNUM ページング → FETCH FIRST への変換例 ---
PROMPT
PROMPT 【変換前（Oracle 11g）】
PROMPT   SELECT * FROM (
PROMPT     SELECT ROWNUM rn, t.*
PROMPT     FROM table_a t
PROMPT     WHERE ROWNUM <= 20
PROMPT   ) WHERE rn > 10;
PROMPT
PROMPT 【変換後（Oracle 12c以降・21c推奨）】
PROMPT   SELECT *
PROMPT   FROM table_a
PROMPT   ORDER BY id
PROMPT   OFFSET 10 ROWS FETCH FIRST 10 ROWS ONLY;
PROMPT

PROMPT ============================================================
PROMPT  チェック完了。SPOOL ファイルを確認してください。
PROMPT ============================================================

SPOOL OFF
