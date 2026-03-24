#!/usr/bin/env bash
# =============================================================================
# check_deprecated_api.sh
# 目的: Java 7 ソースコードの非推奨API・削除済みAPIを検出する
# 使い方:
#   chmod +x scripts/check_deprecated_api.sh
#   ./scripts/check_deprecated_api.sh /path/to/old-project/target/myapp.jar
# =============================================================================

set -euo pipefail

JAR_FILE="${1:-target/myapp.jar}"
REPORT_DIR="target/migration-reports"
mkdir -p "${REPORT_DIR}"

echo "============================================================"
echo " Java 非推奨API / 削除済みAPI 検出レポート"
echo " 対象: ${JAR_FILE}"
echo "============================================================"
echo ""

# -----------------------------------------------------------------------------
# 1. jdeprscan: Java 21 で削除・非推奨になったAPIの使用箇所を検出
#    ※ JDK 9 以降に同梱されているツール
# -----------------------------------------------------------------------------
echo "[1/4] jdeprscan を実行中..."
if command -v jdeprscan &> /dev/null; then
    jdeprscan --release 21 --class-path "${JAR_FILE}" "${JAR_FILE}" \
        > "${REPORT_DIR}/jdeprscan_result.txt" 2>&1 || true
    echo "  → 結果: ${REPORT_DIR}/jdeprscan_result.txt"
    # 検出件数を表示
    COUNT=$(grep -c "^" "${REPORT_DIR}/jdeprscan_result.txt" 2>/dev/null || echo 0)
    echo "  → 検出行数: ${COUNT}"
else
    echo "  [SKIP] jdeprscan が見つかりません。JDK 9以降をインストールしてください。"
fi

# -----------------------------------------------------------------------------
# 2. javax.* パッケージの使用箇所を検出
#    Java EE → Jakarta EE の名前空間変更（javax.* → jakarta.*）
# -----------------------------------------------------------------------------
echo ""
echo "[2/4] javax.* パッケージ使用箇所を検出中..."
SOURCE_DIR="${2:-src/main/java}"
if [ -d "${SOURCE_DIR}" ]; then
    grep -rn "import javax\." "${SOURCE_DIR}" \
        --include="*.java" \
        > "${REPORT_DIR}/javax_imports.txt" 2>/dev/null || true
    COUNT=$(wc -l < "${REPORT_DIR}/javax_imports.txt" 2>/dev/null || echo 0)
    echo "  → 検出件数: ${COUNT} 箇所"
    echo "  → 結果: ${REPORT_DIR}/javax_imports.txt"
    
    # 主要な javax パッケージの件数を集計
    echo ""
    echo "  【javax パッケージ別件数】"
    grep -oP "import javax\.\K[a-z]+" "${REPORT_DIR}/javax_imports.txt" 2>/dev/null \
        | sort | uniq -c | sort -rn | head -20 \
        || echo "  (検出なし)"
else
    echo "  [SKIP] ソースディレクトリが見つかりません: ${SOURCE_DIR}"
fi

# -----------------------------------------------------------------------------
# 3. sun.* / com.sun.* パッケージ使用箇所の検出
#    Java 9 以降でアクセス制限される内部API
# -----------------------------------------------------------------------------
echo ""
echo "[3/4] sun.* / com.sun.* 内部API使用箇所を検出中..."
if [ -d "${SOURCE_DIR}" ]; then
    grep -rn "import \(sun\|com\.sun\)\." "${SOURCE_DIR}" \
        --include="*.java" \
        > "${REPORT_DIR}/internal_api.txt" 2>/dev/null || true
    COUNT=$(wc -l < "${REPORT_DIR}/internal_api.txt" 2>/dev/null || echo 0)
    echo "  → 検出件数: ${COUNT} 箇所"
    echo "  → 結果: ${REPORT_DIR}/internal_api.txt"
fi

# -----------------------------------------------------------------------------
# 4. 削除されたAPI / 問題のあるパターンの検出
# -----------------------------------------------------------------------------
echo ""
echo "[4/4] 削除済みAPI・問題パターンを検出中..."
if [ -d "${SOURCE_DIR}" ]; then
    {
        echo "=== SecurityManager の使用 (Java 21で削除) ==="
        grep -rn "SecurityManager\|System\.setSecurityManager\|System\.getSecurityManager" \
            "${SOURCE_DIR}" --include="*.java" 2>/dev/null || echo "(検出なし)"
        
        echo ""
        echo "=== Thread.stop() / Thread.suspend() / Thread.resume() (非推奨) ==="
        grep -rn "\.stop()\|\.suspend()\|\.resume()" \
            "${SOURCE_DIR}" --include="*.java" 2>/dev/null || echo "(検出なし)"
        
        echo ""
        echo "=== java.util.Date / Calendar の使用（java.time への移行推奨）==="
        grep -rn "import java\.util\.Date\|import java\.util\.Calendar\|new Date()\|Calendar\.getInstance" \
            "${SOURCE_DIR}" --include="*.java" 2>/dev/null || echo "(検出なし)"
        
        echo ""
        echo "=== Finalize メソッドの使用（Java 18で非推奨）==="
        grep -rn "void finalize()" \
            "${SOURCE_DIR}" --include="*.java" 2>/dev/null || echo "(検出なし)"
        
        echo ""
        echo "=== リフレクション（モジュールシステムで制限される可能性）==="
        grep -rn "\.getDeclaredField\|\.getDeclaredMethod\|\.setAccessible(true)" \
            "${SOURCE_DIR}" --include="*.java" 2>/dev/null | head -20 || echo "(検出なし)"
            
    } > "${REPORT_DIR}/problem_patterns.txt"
    echo "  → 結果: ${REPORT_DIR}/problem_patterns.txt"
fi

echo ""
echo "============================================================"
echo " 検出完了。結果は ${REPORT_DIR}/ を確認してください。"
echo ""
echo " 次のステップ:"
echo "  1. javax_imports.txt の内容を jakarta に変換 → replace_javax_to_jakarta.sh を実行"
echo "  2. internal_api.txt の内容を標準APIに置換"
echo "  3. problem_patterns.txt の問題を修正"
echo "  4. OpenRewrite による自動変換: mvn rewrite:run"
echo "============================================================"
