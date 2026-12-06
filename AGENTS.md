# freeRtr-containerlab 作業ガイド

- このリポジトリは freeRtr のイメージ生成と Containerlab のラボ例を管理する。ルートの Dockerfile と install/start/hwdet スクリプト、`.github/workflows/`、`lab/` が主な構成。
- `origin` は Public Fork の `botisle/freeRtr-containerlab`。`upstream` は本家 `rare-freertr/freeRtr-containerlab`。調査ブランチは `investigation/build-and-startup`。
- Fork の GitHub Actions は意図的に無効化されている。設定を維持し、有効化や実行を行わない。
- 作業開始時に [SPEC.md](SPEC.md)、[STATUS.md](STATUS.md)、該当する [検証計画](docs/investigation/VALIDATION_PLAN.md) を読み、ブランチ・SHA・差分とユーザーが承認した範囲を確認する。
- 確認済みの事実、静的分析、未検証の仮説を記録上区別する。実行していない障害を再現済みと扱わない。
- ビルド・実行検証はユーザー管理下の隔離環境で行う。raw evidence は Public Fork の作業ツリー外に置き、公開可能な要約と upstream 向けのコード差分を分ける。
- 認証情報、秘密鍵、環境固有の情報、非公開ログ・設定を公開しない。既存ラボ成果物を将来の公開差分へ取り込まないようパス単位で確認する。
- 次 Phase への移行、commit、push、PR作成、Issue作成、外部投稿にはユーザー承認が必要。
- PR #17 の既存修正を尊重し、同じ変更を重複提案しない。

| Phase | 作業範囲 |
|---|---|
| 0 | 読み取り調査。完了承認済み |
| 1A | 調査記録、暫定仕様、検証計画、環境準備 |
| 1B | 同一 baseline の現行インストーラーと PR #17 のビルド比較 |
| 1C | Docker 直接起動の比較 |
| 1D | Containerlab rare kind の互換性確認 |
| 1E | 根本原因の確定と仕様の更新 |
| 2 | 承認済みの修正実装 |
| 3 | 統合検証 |
| 4 | 回帰検証と文書整備 |
| 5 | 承認を得た upstream contribution |
