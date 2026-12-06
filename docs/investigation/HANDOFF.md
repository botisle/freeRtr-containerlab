# 開発引き継ぎ

## 目的と基準

freeRtrのイメージ生成・公開の信頼性と、Docker／Containerlab rareの設定・ライフサイクル互換性を改善する。Phase 0〜1EとWorkstream B（Phase 2A、独立レビュー、2A.1）を完了。Phase 2B以降は未承認・未着手。

| 項目 | 固定値 |
|---|---|
| Upstream | https://github.com/rare-freertr/freeRtr-containerlab |
| Public Fork origin | https://github.com/botisle/freeRtr-containerlab |
| 元のupstream main | `249034c5f47b5de5dbb2b3ca3d27fe2e2b2740f2` |
| PR #17 | Open・未マージ（引き継ぎ時）、head `4563fc12237b71a0f3f4e1e694e50d4f8a8990d2` |
| 調査ブランチ | `investigation/build-and-startup` |
| 実装ブランチ | `fix/installer-error-handling` |
| Phase 2A製品commit | `f38b5544e1d2357d6cdfee8071144fa5a0c33ef8`。親はPR #17 head |
| 台帳 | [STATUS](../../STATUS.md) · [SPEC](../../SPEC.md) · [検証計画](VALIDATION_PLAN.md) |

PR #17のGitHubコメントとメーリングリストへのメールはユーザーが送信済み。ForkのActionsはユーザーの無効化方針を維持する。

## 完了結果と残課題

- A-2の旧アーカイブ404はPR #17の取得先で解消。Phase 2Aはその差分を維持し、A-4の必須工程失敗伝播、サイズ・SHA-512検査、今回取得分の事前検査、cleanup後の成果物検査を追加した。
- R01は凍結入力でPR #17 Controlと107成果物のhash一致。R02/R03は既存異常系9件と追加staleケースの非ゼロ伝播、任意ファイル欠落の成功。R04は修正済みamd64イメージでDockerとContainerlab v0.83.0 rareゼロリンク、認証済みCLI、HW/SW・bootmarkerを確認。
- 2A.1の小型fixture25件と独立再レビューを承認済み。非amd64は合成ELFの判定を確認した範囲で、実ビルド・実行・配布物一式の互換性は未検証。P3の検査スクリプト残留と一般的なcleanupは保留。同一配置先への並行実行は保証対象外。
- 他の確認済み問題は、公開workflowの非活動停止、旧 `latest`、個別HW/SW bindのrename失敗、Dockerの停止137、Dockerだけの再起動時にContainerlab管理リンクが復元されないこと。既存正常系・診断上の制限は個別報告に記録した。 [実装](PHASE_2A_INSTALLER_IMPLEMENTATION.md) · [再レビュー](PHASE_2A_REVIEW_CORRECTIONS.md) · [原因評価](PHASE_1E_ROOT_CAUSE_AND_DESIGN.md)

## 次の作業と再開手順

1. 新しいCodespaceでPublic Forkの調査ブランチを開き、`git ls-remote` とGitHubのPR APIでupstream main、PR #17のstate・head・merge commitを読み取り確認する。PR #17がマージ済みなら、マージ結果の `install-rtr.sh` と記録済みPR headの内容を比較する。squash/rebase mergeでも内容と追加差分を見て、再検証の範囲と新しい作業起点をレビューする。
2. originの両ブランチを取得し、実装ブランチの製品commit・親・3ファイルの差分を照合する。必要なら別のworktreeを作り、調査文書と製品差分を分離する。基準変更や統合はユーザー承認後に行う。
3. 非公開アーカイブをMacで受領・SHA-256照合後、新しい環境のPublic Fork外のアクセス制限付きディレクトリに展開する。トップレベルのアーカイブ内 `SHA256SUMS` と各Run内の `SHA256SUMS` を照合する。凍結入力、fixtureレシピとメタデータは `reproduction/`、既存Runは `freertr-containerlab-evidence/` にある。認証情報は新環境で用意する。
4. Containerlabが必要になった時点で、公式v0.83.0のlinux/amd64資産 `containerlab_0.83.0_linux_amd64.tar.gz` を取得し、SHA-256 `1ee43b8fd5979d8baa205e267480d69177f7461b2d1bf512df144800c08cfe2c` を確認してから独立ディレクトリに展開する。 `containerlab version` の版とcommit `fb20edd45` を照合する。 [公式リリース](https://github.com/srl-labs/containerlab/releases/tag/v0.83.0)
5. Phase 2Bの承認後、Workstream C（個別HW/SW bindの安全な編集、設定保全とCLI write）に進む。Phase 2CはWorkstream D（graceful shutdown・reload維持と公式restartの回帰）、Phase 2D以降はWorkstream A（公開ゲート・運用・タグ）と統合回帰を候補とし、各段階で範囲と承認を確認する。 [実装計画](IMPLEMENTATION_PLAN.md)

## イメージ再生成

公開1a・1bはタグでなく記録済みOCI digestから取得する。ローカル2・3とPhase 2A/2A.1イメージの正確なOCI digestは、元イメージを保持した場合にのみ確実に再利用できる。凍結入力にはfreeRtrのJAR・版・ZIP・分割アーカイブと試験レシピがある。Phase 2Aの派生fixtureのFROMに使ったCandidate 3の依存層とAPTバイナリの完全なスナップショットはアーカイブに含まれない。

同じ凍結配布物は成果物の比較に使える。実際の再ビルド時はベースmanifest、APT索引・解決済みパッケージ、BuildKitの版と入力hashを確認し、元のOCI digest再現とは区別する。ライブ配布は時点間で変化し得るため、比較用の固定入力として扱わない。Phase 1Bの旧404は保存済み記録または隔離fixtureを用い、実サイトへの障害注入を避ける。 [Phase 1B](PHASE_1B_BUILD_COMPARISON.md) · [Phase 2A.1](PHASE_2A_REVIEW_CORRECTIONS.md)
