# Phase 1B以降の検証計画

検証はユーザーが管理する隔離環境で、承認済みのPhaseだけ実施する。Phase 1Aでは候補固定と計画まで。

| Candidate | 固定参照 | 目的 |
|---|---|---|
| 1a Published main / nightly | `ghcr.io/rare-freertr/freertr-containerlab@sha256:9b12917ae3ab61ab6f52c1c358793042abe39764e903711b34fee9cca1b53a2f` | 2026-06-27公開物 |
| 1b Published latest | `ghcr.io/rare-freertr/freertr-containerlab@sha256:856254eb8dfb0e4c1d5fa0011d9a98b6e151eb0338c238bcad6663602cf8b492` | サンプルが参照する2023年公開物 |
| 2 Unmodified upstream main | `249034c5f47b5de5dbb2b3ca3d27fe2e2b2740f2` | 現行インストーラー |
| 3 Same baseline + PR #17 | `4563fc12237b71a0f3f4e1e694e50d4f8a8990d2` | 分割アーカイブを取得する既存差分 |
| 4 Future proposed fixes | 未作成 | 原因確定後、変更を一つずつ評価 |

OCI参照はindex digest。Phase 0の記録と照合済み。Candidate 2/3のsource SHAは Phase 1A のリモート main と PR API で再確認済み。Phase 1Bでは 2/3 のみをビルドし、1a/1bの比較は後続の実行段階で使う。

## Phase 1B — ビルド比較

実施済み・ユーザー承認済み。 [ビルド比較報告](PHASE_1B_BUILD_COMPARISON.md) に実測と保持イメージの固定参照を記録した。Candidate 2は終了0で必須成果物欠落、Candidate 3は対象成果物の静的検査を通過。A-4として、必須成果物の失敗伝播と受け入れ検査をPR #17の取得先変更から独立して管理する。以下は比較の再実施条件。

1. 承認後、独立した detached Git worktree または同等のクリーンなビルドコンテキストを隔離環境に2つ確保。候補ごとにSHA、clean status、共通baseline、差分がPR #17の `install-rtr.sh` のみであることを確認する。調査ブランチの文書や作業ファイルをコンテキストへ持ち込まない。SHAや差分が一致しなければ開始しない。
2. OS、Docker、BuildKit、対象 `linux/amd64`、ネットワーク経路、ビルド引数を固定。debian:sid の同じ amd64 manifest digest を使用する。必要なら、作業ツリー外で生成した同一の検証用 Dockerfile で FROM だけをdigest固定し、その共通差分を記録する。両候補を同じbuilderで直列実行し、どちらもキャッシュなし。共有の Buildx client state は書き込み可能な `BUILDX_CONFIG` で指定する。
3. 共通入力の URL、最終URL、HTTP status、取得時刻 UTC、`rtr.ver` の版、バイト数と SHA-256 を記録。旧セットおよび分割セットの入力をその版の記録に対応づける。APTの索引・解決済みパッケージ版も記録する。可能なら隔離した読み取り専用の配布物スナップショットを両候補で共有し、同じ内容と失敗応答を再現する。ライブ経路を使う場合は短い時間窓で実施し、前後のバージョン情報と取得実体を照合する。
4. timestamp 付きの非対話ビルドログと実際のビルド終了コードを候補ごとに保存する。ログをパイプに通す場合もビルドプロセスの終了コードを失わない。最初の HTTP・展開・コピー・APT エラーと、その時点の処理を記録。片方が候補固有のエラーで失敗しても、安全条件が満たされる限り他方を比較のため実施する。
5. ビルド終了コードに加え、イメージを起動せずローカル保存形式またはOCI出力の最終ファイルシステムを検査する。 `/rtr/rtr.jar`、`rtr.ver`、`pcapInt.bin`、p4emu用ヘルパー、対象アーキテクチャの必要 `.bin` / `.so`、動的依存・実行権限を確認する。必須一覧は当該版のアーカイブと起動経路から事前に確定する。ゼロバイト、欠落、壊れたJAR、必要ライブラリの不整合、来歴未確認を記録。終了0でも必須成果物が欠ける場合は **FAIL（不完全なイメージ）**、入力の変動と効果が分離できない場合は **比較保留**。
6. 共有入力のhashやAPT解決が異なれば、PR差分だけが原因とは結論しない。差のある入力と影響し得る工程を記録し、入力を固定して再試験するまで限定的な観測として扱う。旧URLの404と新URLの200は比較対象そのものとして保存する。
7. 開始前・候補間・終了時にファイルシステム空きと `docker system df` を記録。イメージ／一時展開／ログの予算を見積もり、運用上の作業余裕を確保する（初期目安6 GiB、見積もりに応じて引き上げ）。余裕不足、daemon障害、共通取得基盤障害、ログ保存不能で停止。後続候補は条件が回復するまで保留し、計測値と失敗点を保存する。共有daemonへのpruneや既存成果物の削除で空きを作らない。

## Phase 1C〜1E — 起動・互換性・根本原因

Phase 1Cは1a・1b・3を直接Dockerで直列比較し、2を静的不合格対照とする。公開物は固定OCI index、ローカル物はPhase 1Bの保持タグとイメージIDを照合し、amd64 manifestを別途記録する。ゼロデータリンク、明示した `CLAB_INTFS=0`、pcapInt、TTY・stdin有効、候補別の空の書き込み可能な `/rtr/run`、既定CMDを使う。専用内部ブリッジを使用し、管理CLIはコンテナ内ループバックから読み取り専用で確認する。CLIが応答した候補で同一コンテナの停止・再起動・設定保持を検証し、今回作成したDockerリソースだけを削除する。故意の初期化失敗、個別bind、複数リンクと特殊NICは後続の候補とする。

| 検証項目 | 方法と受け入れ条件 |
|---|---|
| 搭載版・image versioning | 1a/1b/2/3と後の4で OCI digest、source SHA、rtr.ver、JAR報告版、ネイティブhashを照合 |
| Docker startup | 同じdigestでTTY・権限・NIC数を記録。上限時間内に初期化、Java、OOB CLI。起動失敗の最初の箇所を記録 |
| Containerlab deployment / management | v0.83.0のrareで直接Dockerと比較。CLAB_INTFS、管理eth0→eth255、OOB IPv4/IPv6、ローカル管理経路を確認 |
| Startup configuration / save | 既定設定、既存run/conf、公式の個別bindを個別評価。CLI writeがホストへ反映され、再起動で保持される |
| Interface mapping | pcapIntとp4emuを分け、1ポート、多ポート、eth9/eth10、欠番、追加変更を確認。Linux NIC/MAC と freeRtr 名を照合 |
| Basic IPv4 / IPv6 | 2ノード同一VRFの双方向疎通と期待ポート。OOBと転送の結果は個別記録 |
| Stop / restart / cleanup | Java停止、コンテナ停止、再起動、destroyを個別に追跡。停止猶予、残存プロセス、設定、リンク、namespace、ラボ領域を確認 |
| Build reproducibility | 固定入力の反復で対象版・ファイルhash・パッケージ版を比較。digest差は作成時刻やattestationの差を確認 |

Phase 1Cの結果を [起動比較報告](PHASE_1C_STARTUP_COMPARISON.md) に記録した。3候補とも内部CLIと再起動はPASS、10秒猶予での通常停止はFAIL。Phase 1Dはレビューと明示承認を得てから、同じ固定参照でゼロデータリンクを先に比較する。管理IPv4/IPv6、1リンク、個別bind、保存とdestroyを独立ケースとして追加する。

Docker/rare両方で生じた症状と rare のみの症状を比較し、原因が分離できてから暫定SPECを更新する。候補のビルド失敗で下流を実施できない場合は依存関係を記録する。公開復旧・タグ・取得方針の検証は別途承認後に実施。

### Phase 1D-1 — rareの基本互換性

Phase 1Cの完了承認後、保持した1a・1b・3をv0.83.0のrare kindで使う。候補ごとに内部管理ブリッジと独立した設定ディレクトリを使用し、pull policyをNeverとする。ゼロリンクはローカル管理CLI、`CLAB_INTFS`、HW/SW生成、実行manifest、Javaを確認する。CLIが応答した候補は3から順に同一イメージの2ノードを `eth1` で接続し、Linux NICとfreeRtrの対応、稼働状態、同一リンクの双方向IPv4疎通を確認する。管理IPv4は隔離ブリッジ上の別コンテナから試し、ローカルCLIと判定を分ける。各ラボのdestroy前後で、コンテナ、namespace、プロセス、専用ネットワーク、ラボディレクトリを照合する。

Phase 1D-1の比較は記録済み。全候補でゼロリンクのローカルCLIと双方のデータIPv4応答を確認した。管理ブリッジ経由のTCP 23で1bが応答しない現象と、1a・3の起動時ヘルパー再起動を後続の切り分け対象とする。 [基本互換性報告](PHASE_1D1_CONTAINERLAB_BASIC.md)

Phase 1D-2以降に、個別ファイルbind、p4emu、多ポート、管理IPv6、設定保存、初期化復旧を独立したケースとして扱う。シグナル伝播の実証には、destroyの削除結果とは別の停止観測を用いる。

### Phase 1D-2 — rareの追加互換性

Phase 1D-1承認後、Candidate 3の起動時系列、管理IPv6、pcapIntとp4emuのIPv4/IPv6、通常のrunディレクトリの保存、公式ガイドの個別bindを確認した。Phase 1Eでは、個別bindの起動時rename、1リンク時のDocker再起動と再接続の契約、graceful shutdown、A-4をそれぞれ評価する。起動時の集計とログの表現から実際の障害状態を区別する。 [追加互換性報告](PHASE_1D2_CONTAINERLAB_EXTENDED.md)

## Phase 1E — 原因評価とPhase 2受け入れ試験

実施済み。証跡・固定ソースの照合で評価を収束し、追加runtime試験は不要と判断した。Phase 2では [SPECのR01〜R14](../../SPEC.md#受け入れ条件と回帰マトリクス) を受け入れ基準とし、Candidate 3のPhase 1C／1Dの正常動作を回帰基準にする。最初に変更前の観測点を確定し、Bの異常入力、Cのbindと書き込み障害、Dの停止・reloadを個別に評価。統合後にrareの管理IPv4/IPv6、両dataplane、設定、公式restart、destroyを再検証する。Aは署名済みdigestの昇格と失敗時の既存タグ保持を評価する。実レジストリでの確認は別途承認を要する。詳細は [原因評価](PHASE_1E_ROOT_CAUSE_AND_DESIGN.md) と [実装計画](IMPLEMENTATION_PLAN.md)。

## Phase 2A — Workstream Bの検証

R01–R03とR04のゼロリンク確認を実施した。ControlはPR #17 head、TreatmentはPR #17 + Installer差分。Phase 1Bの同一凍結配布物とamd64依存を用いたDocker試験、最終Dockerfileのライブビルド、隔離したゼロリンク回帰を分けた。失敗注入用fixtureとログは作業ツリー外に保管する。R05以降の統合回帰は後続Phaseの承認範囲で扱う。 [実装・検証報告](PHASE_2A_INSTALLER_IMPLEMENTATION.md)

## Phase 2A.1 — レビュー指摘の限定再検証

対象ABIのELF、JAR manifest、checksum形式、既存成果物と分離した新規検査を小型fixtureで確認。Phase 2Aの凍結入力で修正版を再ビルドし、R01の成果物一致、R02・R03の既存異常系9件とstaleケース、R04のDocker・rareゼロリンクを再確認した。非amd64の完全なビルドとruntimeは未検証。 [再検証報告](PHASE_2A_REVIEW_CORRECTIONS.md)

## Phase 2A 最終化と引き継ぎ

R01〜R04および異常系9件、2A.1の限定再検証と独立再レビューは承認済み。追加ビルド・runtime検証は実施せず、Phase 2Bは未承認・未着手。証跡・凍結入力の復元と次回の基準照合は [引き継ぎ](HANDOFF.md) を参照。

## Evidence

raw evidence は Public Fork の外に保存する。以下は後続の検証でも使う構成例。Phase 1Bの実績は比較報告を参照。

```text
<private-evidence-root>/
  <UTC>-<run-id>/
    run-metadata.json
    candidate-2/
      inputs.json
      artifact-hashes.sha256
      build.log
      image-inspection.json
      startup.log
      test-results.md
    candidate-3/
      ...
    limitations.md
```

メタデータに Run ID、実行 timestamp UTC、Candidate、source SHA、ベースdigest、ホスト・ツール版、freeRtr artifact version と取得時刻、終了コードを記録。後の実行Phaseでコンテナinspect・起動ログ・テスト結果を追加する。制限書に比較から除外した条件、入力差・原因未確定点を残す。保管場所はアクセス制限し、認証情報や環境情報の無用な収集を避ける。公開可能な要約のみ承認後に docs へ反映する。
