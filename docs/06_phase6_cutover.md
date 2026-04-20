# フェーズ6: カットオーバー手順

## 移行戦略: ブルーグリーンデプロイメント

```
              ロードバランサー
                    │
        ┌───────────┴───────────┐
        │                       │
   ┌────▼────┐           ┌──────▼──────┐
   │ Blue 環境│           │ Green 環境  │
   │（現行）  │           │（新環境）   │
   │Java 7   │           │Java 21      │
   │SAStruts │           │Spring Boot  │
   │Oracle11g│           │Oracle 21c   │
   └─────────┘           └─────────────┘

移行: Blue → Green へトラフィックを段階的に移動
```

---

## 6-1. 事前準備チェックリスト

### 新環境の確認

```
□ Java 21 動作確認（java -version）
□ Oracle 21c/23c 起動確認
□ アプリケーションデプロイ完了
□ 接続設定の確認（DB接続、外部システム）
□ ログ出力の確認
□ Actuator ヘルスチェック確認（SecurityConfig でアクセス許可済み）
   curl http://new-server:8080/myapp/actuator/health
□ 主要画面の表示確認（スモークテスト）
□ ロールバック手順の確認
□ 関係者への移行スケジュール通知
```

### ロールバック計画

```
問題発生時は即座に Blue（旧環境）へ切り戻す
切り戻し目標時間: 10分以内

切り戻し手順:
1. ロードバランサーのトラフィックを Blue に戻す
2. Green 環境を停止
3. 原因調査・修正
4. 再度 Green にデプロイして確認後、移行を再試行
```

---

## 6-2. データベース移行

```bash
# Step 1: 旧DBからエクスポート（Oracle 11g環境で実行）
./scripts/db_export_import.sh export

# Step 2: ダンプファイルを新DB環境へ転送
scp myapp_export_YYYYMMDD_HHMMSS.dmp new-oracle-host:/opt/oracle/datapump/

# Step 3: 新DBへインポート（Oracle 21c/23c環境で実行）
./scripts/db_export_import.sh import myapp_export_YYYYMMDD_HHMMSS.dmp

# Step 4: データ件数を照合
sqlplus system/password@old_db @scripts/verify_data_counts.sql > target/old_counts.txt
sqlplus system/password@new_db @scripts/verify_data_counts.sql > target/new_counts.txt
diff target/old_counts.txt target/new_counts.txt
```

---

## 6-3. カットオーバー当日の手順

```
【カットオーバー当日タイムライン例】

00:00 - システム停止通知（ユーザーへのメンテナンス告知）
00:30 - 旧システム停止（書き込み停止）
00:35 - 最終データ増分移行
         → 移行対象テーブルの差分データを移行
01:00 - データ件数照合
01:15 - スモークテスト実施（新環境）
         □ ログイン確認
         □ 主要画面の表示確認
         □ 登録・更新・削除動作確認
01:45 - ロードバランサーの切り替え（Blue → Green）
02:00 - 動作確認（本番トラフィックで確認）
02:30 - カットオーバー完了宣言
04:00 - 翌朝のバッチ処理動作確認
```

---

## 6-4. 移行後の監視項目

```bash
# Actuator エンドポイントで監視
curl http://new-server:8080/myapp/actuator/health
curl http://new-server:8080/myapp/actuator/metrics/jvm.memory.used
curl http://new-server:8080/myapp/actuator/metrics/hikaricp.connections.active

# ログ監視（エラーがないか確認）
tail -f /var/log/myapp/application.log | grep -E "ERROR|WARN"

# GCログの確認（メモリ問題がないか）
java \
  -Xlog:gc*:file=/var/log/myapp/gc.log:time,uptime:filecount=5,filesize=20m \
  -jar myapp.jar
```

### 監視すべき指標

| 指標 | 旧環境値 | 目標値 |
|------|---------|--------|
| レスポンスタイム（平均） | - ms | ≤ 旧環境 × 1.2 |
| エラー率 | 0% | ≤ 0.1% |
| ヒープ使用量 | - MB | < Xmx の 80% |
| DB コネクション数 | - | Hikari max の 70% 以下 |
| GC 停止時間 | - ms | ≤ 100ms（G1GC）|

---

## 6-5. 旧環境の停止スケジュール

```
カットオーバー後 1週間:  Blue（旧環境）をスタンバイ状態で維持
カットオーバー後 1ヶ月:  問題がなければ Blue 環境のリソースを解放
                        旧DBのバックアップを長期保管（3ヶ月以上推奨）
```

---

## 6-6. 完了報告チェックリスト

```
□ 全画面の表示確認完了
□ CRUD 操作の動作確認完了
□ バッチ処理の正常動作確認
□ 外部システム連携の動作確認
□ 性能基準値の達成確認
□ セキュリティスキャン（OWASP ZAP）実施完了
□ ドキュメントの更新（環境構成図、運用手順書）
□ 監視アラートの設定完了
□ 関係者への完了報告
```
