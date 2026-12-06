# freeRtr-containerlab 状況

Phase 0〜1EとPhase 2A／2A.1はユーザー承認済み。**Workstream Bの製品commitは `f38b5544e1d2357d6cdfee8071144fa5a0c33ef8`**。Phase 2Bは未承認・未着手。 [引き継ぎ](docs/investigation/HANDOFF.md)

## 確認済み

- Phase 0 完了をユーザーが承認。証拠とソース参照は [Phase 0報告](docs/investigation/PHASE_0_REPORT.md)。
- A-1 は現行公開ワークフローが `disabled_inactivity`。最終成功は2026-06-27の Docker #201。Fork 側はユーザーが意図的に無効化。
- A-2 は旧 x86_64 アーカイブが HTTP 404、PR #17 の分割5本は HTTP 200。Phase 1Bで同じ応答をビルド内で観測し、PR #17で必須成果物の生成を確認。
- A-3 は `latest` が2023年、`main` / `nightly` が2026-06-27のイメージ。搭載版をPhase 1Cの稼働CLIで確認し、main / nightlyは v26.6.27-cur、latestは v23.10.11-cur。
- A-4 は、取得・展開・配置失敗後もビルドが終了0となり必須成果物を欠いた件。Phase 1Bで観測し、PR #17の取得先変更から独立した修正候補として登録した。
- Baseline は `249034c5f47b5de5dbb2b3ca3d27fe2e2b2740f2`。Phase 1A 開始時にローカル HEAD、追跡参照、リモート main が一致。
- PR #17 は Open・未マージ。Head `4563fc12237b71a0f3f4e1e694e50d4f8a8990d2`。
- OCI index `main` / `nightly` は `sha256:9b12917ae3ab61ab6f52c1c358793042abe39764e903711b34fee9cca1b53a2f`、`latest` は `sha256:856254eb8dfb0e4c1d5fa0011d9a98b6e151eb0338c238bcad6663602cf8b492`。

## 潜在的問題と未検証事項

- B-1 はリンク待機、TTY、権限、ネイティブヘルパー、初期化エラーの伝播。
- B-2 は endpoint 数と NIC 表記、管理 IP・固定 prefix、個別ファイル bind 上の設定置換。
- B-3a **Graceful shutdown — observed failure**。Phase 1Cの6試行とPhase 1D-2の2試行で停止猶予10秒を使い切り、Docker終了コード137。PID 1とシグナル伝播の因果関係は未実証。
- B-3b **Restart behavior — basic validation passed**。Phase 1Cの1a・1b・3は、同じDockerコンテナを再起動した後に管理CLIが応答した。
- B-3c **Configuration persistence — partially validated**。Phase 1CでHW/SWの基本構成の保持を確認した。Phase 1D-2ではCandidate 3のCLIで変更し、ホスト保存とゼロリンク再起動後の保持を確認した。1リンクのDocker再起動ではリンクとCLIの復帰に失敗し、保存済み設定は保持。
- B-3d **Initialization recovery — not tested**。失敗した初期化からの復旧は未検証。
- PR #17単独の起動への効果、過去の失敗ジョブ詳細、repo/org全体のActionsポリシーは未確認。

## Phase 1A の環境記録

Ubuntu 24.04.5 LTS、x86_64、CPU 4、RAM 15 GiB（計測時13 GiB利用可能）。Docker client/server 29.9.2-2、Buildx v0.38.1。Dockerの保存先と作業ツリーの空きは各表示18 GiB（同じファイルシステム）。`docker system df` はイメージ、コンテナ、ローカルボリューム、キャッシュ各0件。OpenJDK 25.0.5.0.2。

既定 Buildx 設定先は読み取り専用マウントにあり、`BUILDX_CONFIG` を書き込み可能な一時ディレクトリに指定すると既定 `docker` driver が running、BuildKit v0.34.0、linux/amd64 と確認できた。実ビルドは未実施。Containerlab v0.83.0（commit `fb20edd45`）は公式 linux/amd64 tarball の SHA-256 を確認し、一時領域へユーザー権限で配置。バージョン確認のみ実施。環境固有の配置先はセッションの実行記録を参照。

## Phase 1B の結果

両候補とも終了0。共通配布物4点のSHA-256、APT索引と206パッケージの版が一致した。Candidate 2は旧取得404・展開失敗・コピー失敗を経て必須ネイティブファイルを欠いた。Candidate 3は必須ヘルパー、関連共有ライブラリを収録し、対象の静的検査を通過。一部の任意ツールの依存は未解決。両イメージを保持し、runtimeは未試験。 [ビルド比較報告](docs/investigation/PHASE_1B_BUILD_COMPARISON.md)

## Phase 1C の結果

固定digestの1a・1bとPhase 1Bから保持した3で、隔離Dockerの初回起動と同一コンテナ再起動後に管理CLIを確認した。3の稼働版は v26.12.6-cur。全候補で10秒の停止猶予後に終了コード137となり、正常停止はFAIL。2は必須成果物欠落の対照とした。管理データ経路、IPv6、シグナル伝播の根本原因は未検証。 [起動比較報告](docs/investigation/PHASE_1C_STARTUP_COMPARISON.md)

## Phase 1D-1 の結果

v0.83.0 rareで1a・1b・3のゼロリンクと2ノード・1リンクを検証した。全候補のローカルCLI、HW/SW生成、eth1の対応、双方向IPv4応答、destroyはPASS。隔離管理ブリッジ経由のCLIは1a・3でPASS、1bはARP解決後にログインプロンプトを得られずFAIL。destroy後に空で残った事前作成の専用ブリッジを削除し、既存リソースを保持した。 [基本互換性報告](docs/investigation/PHASE_1D1_CONTAINERLAB_BASIC.md)

## Phase 1D-2 の結果

Candidate 3で管理IPv6、pcapIntとp4emuの双方向IPv4/IPv6、ゼロリンクでの設定保存・再起動を確認した。個別ファイルbindはHW/SWの起動時renameでFAIL、CLI writeのホスト反映はPASS。「1 errors found」は成功したwriteの出力を数えたものと対応し、管理ヘルパーのメッセージは初回プロセス生成前にも出る。1bの管理IPv4は既存証跡の範囲で扱った。 [追加互換性報告](docs/investigation/PHASE_1D2_CONTAINERLAB_EXTENDED.md)

## Phase 1E の結果

2026-12-06 UTCの読み取り確認でupstream mainとPR #17 headは調査基準に一致し、PRはOpen・未マージ。現行公開workflowは `disabled_inactivity`、最新runはDocker #201。選定はA-1/A-3公開運用、A-4 installer、B-2a個別bind、B-3a graceful shutdownの4単位。B-2bはContainerlab管理のリンクとして運用手順と公式restartの回帰へ反映。停止の内部因果は未実証。追加runtime試験は実施していない。 [原因評価](docs/investigation/PHASE_1E_ROOT_CAUSE_AND_DESIGN.md) · [実装計画](docs/investigation/IMPLEMENTATION_PLAN.md) · [SPEC](SPEC.md)

## Phase 2A の結果

PR #17を基準に、必須配布物の失敗伝播とcleanup後の成果物ゲートを実装した。凍結入力のControlとTreatmentはビルド終了0で107成果物が一致。失敗系9件はDocker build終了1、任意成果物欠落は0。Dockerとrareゼロリンクで認証済みCLIと設定生成を確認した。製品差分は独立worktreeのレビュー待ち。 [Installer実装報告](docs/investigation/PHASE_2A_INSTALLER_IMPLEMENTATION.md)

## Phase 2A.1 の結果

P1のamd64固定ゲートとP2のJAR・checksum・既存成果物混入を修正した。小型fixture 25件、凍結入力でのR01–R04、既存異常系9件と追加staleケースを確認した。独立再レビューのsymlink・manifest改行指摘も反映済み。修正・再検証後にユーザーがレビュー結果と製品commitを承認した。 [再レビュー・修正報告](docs/investigation/PHASE_2A_REVIEW_CORRECTIONS.md)

## 次の作業と完了条件

| Phase | 完了条件 |
|---|---|
| 0 | 状態・証拠・制限・次段階を報告し、承認済み |
| 1A | 5文書、候補固定、Docker/Buildx・Containerlabの確認、既存ファイル無変更 |
| 1B | 2/3それぞれのビルドと必須成果物を評価し、入力差と最初の失敗を記録 |
| 1C | 起動可能な候補のDocker直接起動、管理準備、停止・再起動の比較結果を記録 |
| 1D | 同一digestで rare、設定、両dataplane、IPv4/IPv6、保存・cleanupを評価 |
| 1E | 原因と観測の対応、未確定事項、暫定SPEC更新をレビュー |
| 2 | 承認された修正と関連する確認を完了 |
| 3 | ビルドから運用まで統合検証を完了 |
| 4 | 基準ケースの回帰検証と利用文書を整備 |
| 5 | 承認された公開差分と証拠要約をupstreamへ提出 |

作業手順とエビデンスの置き場所は [VALIDATION_PLAN.md](docs/investigation/VALIDATION_PLAN.md)。
