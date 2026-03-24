#!/usr/bin/env bash
# =============================================================================
# db_export_import.sh
# 目的: Oracle Data Pump を使用して Oracle 11g から Oracle 21c/23c へ
#       データを移行する手順スクリプト
#
# 使い方:
#   chmod +x scripts/db_export_import.sh
#   # エクスポート（旧環境: Oracle 11g で実行）
#   ./scripts/db_export_import.sh export
#
#   # インポート（新環境: Oracle 21c/23c で実行）
#   ./scripts/db_export_import.sh import
#
# 注意: 実行前に下記の環境変数を設定してください
# =============================================================================

set -euo pipefail

# ============================================================
# 設定（環境に合わせて変更してください）
# ============================================================
OLD_DB_HOST="${OLD_DB_HOST:-old-oracle-host}"
OLD_DB_PORT="${OLD_DB_PORT:-1521}"
OLD_DB_SERVICE="${OLD_DB_SERVICE:-ORCL}"
OLD_DB_USER="${OLD_DB_USER:-system}"
OLD_DB_PASS="${OLD_DB_PASS:-password}"
APP_SCHEMA="${APP_SCHEMA:-MYAPP}"

NEW_DB_HOST="${NEW_DB_HOST:-new-oracle-host}"
NEW_DB_PORT="${NEW_DB_PORT:-1521}"
NEW_DB_SERVICE="${NEW_DB_SERVICE:-XEPDB1}"
NEW_DB_USER="${NEW_DB_USER:-system}"
NEW_DB_PASS="${NEW_DB_PASS:-password}"

DUMP_FILE="myapp_export_$(date +%Y%m%d_%H%M%S).dmp"
LOG_DIR="target/db-migration-logs"
mkdir -p "${LOG_DIR}"

COMMAND="${1:-help}"

# ============================================================
# エクスポート（旧環境 Oracle 11g で実行）
# ============================================================
do_export() {
    echo "============================================================"
    echo " Oracle Data Pump エクスポート（11g → ダンプファイル）"
    echo " 接続先: ${OLD_DB_USER}@${OLD_DB_HOST}:${OLD_DB_PORT}/${OLD_DB_SERVICE}"
    echo " スキーマ: ${APP_SCHEMA}"
    echo " ダンプファイル: ${DUMP_FILE}"
    echo "============================================================"
    echo ""

    # Data Pump ディレクトリの確認
    echo "STEP 1: Data Pump ディレクトリの設定確認..."
    sqlplus -S "${OLD_DB_USER}/${OLD_DB_PASS}@${OLD_DB_HOST}:${OLD_DB_PORT}/${OLD_DB_SERVICE}" << EOF
-- Data Pump ディレクトリを確認・作成
SELECT DIRECTORY_NAME, DIRECTORY_PATH FROM DBA_DIRECTORIES WHERE DIRECTORY_NAME = 'DATA_PUMP_DIR';

-- 存在しない場合はコメントを外して実行
-- CREATE OR REPLACE DIRECTORY DATA_PUMP_DIR AS '/opt/oracle/datapump';
-- GRANT READ, WRITE ON DIRECTORY DATA_PUMP_DIR TO ${APP_SCHEMA};
EXIT;
EOF

    # エクスポート実行
    echo ""
    echo "STEP 2: エクスポート実行中..."
    expdp "${OLD_DB_USER}/${OLD_DB_PASS}@${OLD_DB_HOST}:${OLD_DB_PORT}/${OLD_DB_SERVICE}" \
        SCHEMAS="${APP_SCHEMA}" \
        DIRECTORY=DATA_PUMP_DIR \
        DUMPFILE="${DUMP_FILE}" \
        LOGFILE="${LOG_DIR}/export_$(date +%Y%m%d_%H%M%S).log" \
        COMPRESSION=ALL \
        EXCLUDE=STATISTICS

    echo ""
    echo "エクスポート完了: ${DUMP_FILE}"
    echo ""
    echo "次のステップ:"
    echo "  1. ダンプファイルを新環境へ転送:"
    echo "     scp \$(sqlplus -S ... SELECT DIRECTORY_PATH ...) ${DUMP_FILE} new-host:/opt/oracle/datapump/"
    echo "  2. 新環境で ./scripts/db_export_import.sh import を実行"
}

# ============================================================
# インポート（新環境 Oracle 21c/23c で実行）
# ============================================================
do_import() {
    IMPORT_DUMP="${2:-${DUMP_FILE}}"
    
    echo "============================================================"
    echo " Oracle Data Pump インポート（ダンプファイル → 21c/23c）"
    echo " 接続先: ${NEW_DB_USER}@${NEW_DB_HOST}:${NEW_DB_PORT}/${NEW_DB_SERVICE}"
    echo " スキーマ: ${APP_SCHEMA}"
    echo " ダンプファイル: ${IMPORT_DUMP}"
    echo "============================================================"
    echo ""

    # 新スキーマの作成（存在しない場合）
    echo "STEP 1: ターゲットスキーマの作成..."
    sqlplus -S "${NEW_DB_USER}/${NEW_DB_PASS}@${NEW_DB_HOST}:${NEW_DB_PORT}/${NEW_DB_SERVICE}" << EOF
-- スキーマ（ユーザー）の作成
-- ※ 既に存在する場合はスキップされる
DECLARE
    v_count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_count FROM DBA_USERS WHERE USERNAME = UPPER('${APP_SCHEMA}');
    IF v_count = 0 THEN
        EXECUTE IMMEDIATE 'CREATE USER ${APP_SCHEMA} IDENTIFIED BY "ChangeMe!2024"
                           DEFAULT TABLESPACE USERS
                           TEMPORARY TABLESPACE TEMP
                           QUOTA UNLIMITED ON USERS';
        EXECUTE IMMEDIATE 'GRANT CONNECT, RESOURCE TO ${APP_SCHEMA}';
        DBMS_OUTPUT.PUT_LINE('ユーザー ${APP_SCHEMA} を作成しました');
    ELSE
        DBMS_OUTPUT.PUT_LINE('ユーザー ${APP_SCHEMA} は既に存在します');
    END IF;
END;
/
EXIT;
EOF

    # インポート実行
    echo ""
    echo "STEP 2: インポート実行中..."
    impdp "${NEW_DB_USER}/${NEW_DB_PASS}@${NEW_DB_HOST}:${NEW_DB_PORT}/${NEW_DB_SERVICE}" \
        SCHEMAS="${APP_SCHEMA}" \
        DIRECTORY=DATA_PUMP_DIR \
        DUMPFILE="${IMPORT_DUMP}" \
        LOGFILE="${LOG_DIR}/import_$(date +%Y%m%d_%H%M%S).log" \
        REMAP_SCHEMA="${APP_SCHEMA}:${APP_SCHEMA}" \
        TABLE_EXISTS_ACTION=REPLACE

    # インポート後の統計情報収集
    echo ""
    echo "STEP 3: 統計情報を収集中..."
    sqlplus -S "${NEW_DB_USER}/${NEW_DB_PASS}@${NEW_DB_HOST}:${NEW_DB_PORT}/${NEW_DB_SERVICE}" << EOF
-- テーブル統計の収集（パフォーマンス最適化）
BEGIN
    DBMS_STATS.GATHER_SCHEMA_STATS(
        ownname => '${APP_SCHEMA}',
        options => 'GATHER AUTO',
        degree  => DBMS_STATS.AUTO_DEGREE
    );
END;
/
EXIT;
EOF

    echo ""
    echo "============================================================"
    echo " インポート完了！"
    echo ""
    echo " 確認コマンド:"
    echo "   sqlplus ${APP_SCHEMA}/password@${NEW_DB_HOST}:${NEW_DB_PORT}/${NEW_DB_SERVICE}"
    echo "   SELECT TABLE_NAME, NUM_ROWS FROM USER_TABLES ORDER BY TABLE_NAME;"
    echo "============================================================"
}

# ============================================================
# メイン処理
# ============================================================
case "${COMMAND}" in
    export) do_export "$@" ;;
    import) do_import "$@" ;;
    *)
        echo "使い方: $0 {export|import} [ダンプファイル名]"
        echo ""
        echo "  export  : Oracle 11g からエクスポート（旧環境で実行）"
        echo "  import  : Oracle 21c/23c へインポート（新環境で実行）"
        exit 1
        ;;
esac
