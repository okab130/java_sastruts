#!/usr/bin/env bash
# =============================================================================
# replace_javax_to_jakarta.sh
# 目的: javax.* → jakarta.* の名前空間を一括置換する
#       Java EE (javax) → Jakarta EE (jakarta) の変更に対応
#
# 使い方:
#   chmod +x scripts/replace_javax_to_jakarta.sh
#   ./scripts/replace_javax_to_jakarta.sh [ソースディレクトリ] [--dry-run]
#
# オプション:
#   --dry-run  実際に変更せず、変更箇所をプレビューのみ表示
#
# 例:
#   ./scripts/replace_javax_to_jakarta.sh src/main/java
#   ./scripts/replace_javax_to_jakarta.sh src/main/java --dry-run
# =============================================================================

set -euo pipefail

SOURCE_DIR="${1:-src/main/java}"
DRY_RUN=false
if [[ "${2:-}" == "--dry-run" ]]; then
    DRY_RUN=true
fi

BACKUP_DIR="target/javax-backup-$(date +%Y%m%d_%H%M%S)"
REPORT_FILE="target/migration-reports/javax_replacement_report.txt"
mkdir -p "$(dirname "${REPORT_FILE}")"

echo "============================================================"
echo " javax.* → jakarta.* 名前空間 一括置換スクリプト"
echo " 対象ディレクトリ: ${SOURCE_DIR}"
if $DRY_RUN; then
    echo " モード: DRY RUN（変更は行いません）"
else
    echo " モード: 実行（バックアップ先: ${BACKUP_DIR}）"
fi
echo "============================================================"
echo ""

# バックアップ（dry-run でない場合のみ）
if ! $DRY_RUN; then
    echo "バックアップ中..."
    cp -r "${SOURCE_DIR}" "${BACKUP_DIR}"
    echo "バックアップ完了: ${BACKUP_DIR}"
    echo ""
fi

# 置換ルール定義（javax.XXX → jakarta.XXX）
# ※ javax.xml.bind などすべての javax を一律 jakarta に変換しないこと
#    javax.swing, javax.sound など JavaSE の javax は変換不要
declare -A REPLACEMENTS=(
    # Servlet API
    ["javax.servlet"]="jakarta.servlet"
    # JSP
    ["javax.servlet.jsp"]="jakarta.servlet.jsp"
    # JSTL
    ["javax.servlet.jsp.jstl"]="jakarta.servlet.jsp.jstl"
    # JPA / Persistence
    ["javax.persistence"]="jakarta.persistence"
    # Bean Validation
    ["javax.validation"]="jakarta.validation"
    # JAX-RS (REST API)
    ["javax.ws.rs"]="jakarta.ws.rs"
    # JAX-B (XML バインディング)
    ["javax.xml.bind"]="jakarta.xml.bind"
    # JAX-WS (Webサービス)
    ["javax.xml.ws"]="jakarta.xml.ws"
    # EJB
    ["javax.ejb"]="jakarta.ejb"
    # JMS
    ["javax.jms"]="jakarta.jms"
    # CDI
    ["javax.enterprise"]="jakarta.enterprise"
    # Inject
    ["javax.inject"]="jakarta.inject"
    # Annotation
    ["javax.annotation"]="jakarta.annotation"
    # Transaction
    ["javax.transaction"]="jakarta.transaction"
    # Mail
    ["javax.mail"]="jakarta.mail"
    # WebSocket
    ["javax.websocket"]="jakarta.websocket"
    # JSON-P / JSON-B
    ["javax.json"]="jakarta.json"
    # Security
    ["javax.security.enterprise"]="jakarta.security.enterprise"
    # Faces (JSF)
    ["javax.faces"]="jakarta.faces"
)

TOTAL_REPLACEMENTS=0

for JAVAX_PKG in "${!REPLACEMENTS[@]}"; do
    JAKARTA_PKG="${REPLACEMENTS[$JAVAX_PKG]}"
    
    # このパッケージを使用しているファイルを検索
    FILES=$(grep -rl "${JAVAX_PKG}" "${SOURCE_DIR}" --include="*.java" 2>/dev/null || true)
    
    if [ -z "${FILES}" ]; then
        continue
    fi
    
    FILE_COUNT=$(echo "${FILES}" | wc -l)
    echo "置換: ${JAVAX_PKG} → ${JAKARTA_PKG}（${FILE_COUNT} ファイル）"
    
    if ! $DRY_RUN; then
        # macOS/Linux 両対応の sed 置換
        echo "${FILES}" | while IFS= read -r FILE; do
            if [[ "$(uname)" == "Darwin" ]]; then
                sed -i '' "s|${JAVAX_PKG}|${JAKARTA_PKG}|g" "${FILE}"
            else
                sed -i "s|${JAVAX_PKG}|${JAKARTA_PKG}|g" "${FILE}"
            fi
        done
    else
        # dry-run: 変更予定箇所を表示
        echo "${FILES}" | while IFS= read -r FILE; do
            grep -n "${JAVAX_PKG}" "${FILE}" | head -5 | \
                awk -v file="${FILE}" '{print "  " file ":" $0}'
        done
    fi
    
    MATCH_COUNT=$(grep -rn "${JAVAX_PKG}" "${SOURCE_DIR}" --include="*.java" 2>/dev/null | wc -l || echo 0)
    TOTAL_REPLACEMENTS=$((TOTAL_REPLACEMENTS + MATCH_COUNT))
done

# XML/設定ファイルの置換
echo ""
echo "--- XML・設定ファイルの置換 ---"
XML_FILES=$(find "${SOURCE_DIR}" -name "*.xml" -o -name "*.tld" 2>/dev/null || true)
if [ -n "${XML_FILES}" ]; then
    for JAVAX_PKG in "${!REPLACEMENTS[@]}"; do
        JAKARTA_PKG="${REPLACEMENTS[$JAVAX_PKG]}"
        echo "${XML_FILES}" | while IFS= read -r FILE; do
            if grep -q "${JAVAX_PKG}" "${FILE}" 2>/dev/null; then
                echo "XML置換: ${FILE}: ${JAVAX_PKG} → ${JAKARTA_PKG}"
                if ! $DRY_RUN; then
                    if [[ "$(uname)" == "Darwin" ]]; then
                        sed -i '' "s|${JAVAX_PKG}|${JAKARTA_PKG}|g" "${FILE}"
                    else
                        sed -i "s|${JAVAX_PKG}|${JAKARTA_PKG}|g" "${FILE}"
                    fi
                fi
            fi
        done
    done
fi

echo ""
echo "============================================================"
if $DRY_RUN; then
    echo " DRY RUN 完了。実際に変換するには --dry-run を外して実行してください。"
else
    echo " 置換完了。"
    echo " バックアップ: ${BACKUP_DIR}"
    echo ""
    echo " 次のステップ:"
    echo "  1. git diff でソース変更を確認"
    echo "  2. mvn clean compile でコンパイルエラーがないか確認"
    echo "  3. 残った問題は手動で修正"
    echo "  4. OpenRewrite による追加変換: mvn rewrite:run"
fi
echo "============================================================"
