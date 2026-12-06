# Phase 2 実装計画案

ユーザーのSPEC承認後に着手する。以下のブランチ名は作業単位の候補。現段階の基準と判定は [SPEC](../../SPEC.md)、原因と個別処理の内訳は [Phase 1E](PHASE_1E_ROOT_CAUSE_AND_DESIGN.md)。

| Workstream | 問題・原因確度 | 対象候補 | 設計・依存 |
|---|---|---|---|
| A `fix/image-publication` | A-1 非活動停止、高。A-3 defaultタグの陳腐化、高 | `.github/workflows/rare-freer-containerlab-docker-publish.yml`、`README.md`、必要に応じ公開運用文書と手書きtopology例 | 現行GHCRで検証→digest署名→タグ昇格、手動復旧。Bの成果物ゲートと合格した実行スモークに依存。PR #17はBを介した依存 |
| B `fix/installer-error-handling` | A-4 必須工程の終了値を伝播しない、高 | `install-rtr.sh`、必要なら `Dockerfile` の最終検査呼び出しと検査スクリプト | PR #17の分割取得を前提に、工程別の非ゼロ、checksum、最終成果物ゲートを追加。取得先の差分は既存PRに帰属 |
| C `fix/config-bind-compatibility` | B-2a 個別ファイルbindのrenameがEBUSY、高 | `functions.sh`、`hwdet-init.sh`、`hwdet-mgmt.sh`、`hwdet-dataplane.sh`、`start-rtr.sh` の初期化失敗伝播 | ステージングと保存先別反映、バックアップと中断時復元。コード上PR #17から独立。p4emuを含む実験基準は取得修正済みのイメージ |
| D `fix/container-lifecycle` | B-3a 正常停止失敗は高、TERM伝播との内部因果は未実証 | `Dockerfile`、`start-rtr.sh`、必要な `functions.sh`、`README.md` のB-2b運用説明 | exec形式の起動ラッパー、転送・wait・起動中断、Java終了値の即時取得、reload維持。Cの呼び出し契約に依存する統合順序。PR #17のコード差分からは独立 |

## 受け入れと提出単位

| 単位 | 受け入れ・回帰 | リスクと対象外 | 提出方法 |
|---|---|---|---|
| B | R01–03。正常分割入力、404、転送途絶、壊れたtar、途中コピー、checksum不一致、必須欠落を個別に再現。正常系成果物にR04・R06 | 任意成果物を誤って必須化すること、正常終了する既存処理の意味変更。配布構成変更、非amd64は範囲外 | #17マージ後の独立PR。先行レビュー時は明示的な依存差分 |
| C | R04–09、R12–13。両bind、両dataplane、成功と部分失敗、設定・所有者・mode・write保持 | 個別bindの途中I/O、並行更新、バックアップ枯渇、監督側の初期化競合。freeRtrのCLI本体変更は範囲外 | C単独PR。元のパスを維持する互換性を示し、Dが初期化成功／失敗契約を利用 |
| D | R04–07、R10–13。実装前に固定ビルドでCLI reloadと後続Javaを採取し、実装後は通常運転中・初期化中にTERM、ネイティブ子の終了と設定復帰を観測 | reload取り違え、初期化中停止、TTY復旧、子の残留。リンク自動生成・待機タイムアウト・Containerlab変更は範囲外 | Cの後に別PR。重複する初期化コードの統合時のみ依存を明示。B-2bは運用文書と公式restart試験 |
| A | R01–05、R14。文書で宣言したタグ選択、manifestと署名、失敗・並行ケースをローカルで検証。実公開はmaintainerが承認環境で確認 | 可変タグ利用者への更新、署名後の部分タグ更新、過去成果物の巻き戻し。GHCR認証変更や旧workflow復活は範囲外 | 検証済みBと実行ゲートの後に公開運用PR。workflow再有効化・dispatchはmaintainerの別作業 |

優先順は **B → C → D → A**。CとDのレビュー境界は別だが起動経路が重なるため、統合実行は直列とする。Aの手順レビューは先行可能。既存タグの昇格は必要な正常系・失敗系の証拠がそろってから行う。製品修正、開発ブランチ作成、外部投稿、実公開は本Phaseで実施しない。
