# Phase 1E — 根本原因評価と修正範囲

2026-12-06 UTCに読み取り確認。upstream mainは `249034c5f47b5de5dbb2b3ca3d27fe2e2b2740f2`。PR #17はOpen・未マージ、baseは同じSHA、headは `4563fc12237b71a0f3f4e1e694e50d4f8a8990d2`。現行workflowは `disabled_inactivity`、旧3本は `disabled_manually`、最新runは成功したDocker #201（2026-06-27）。ForkのActions無効はユーザー方針。実験基準点は維持した。 [PR #17](https://github.com/rare-freertr/freeRtr-containerlab/pull/17) · [Workflow API](https://api.github.com/repos/rare-freertr/freeRtr-containerlab/actions/workflows) · [Docker #201](https://github.com/rare-freertr/freeRtr-containerlab/actions/runs/28302436201)

## 証拠分類と原因の確度

| 分類 | 所見 | 原因の確度と判断 |
|---|---|---|
| Confirmed defect | A-2 旧x86_64アーカイブ404、必須ネイティブ成果物欠落 | 高。旧URLで取得失敗、分割配布先で成功。PR #17で扱う |
| Confirmed defect | A-4 取得→展開→コピー失敗後もDocker build終了0 | 高。必須処理を個別に検査せず、正常な後続処理がRUN全体の成功を返した |
| Confirmed defect | A-3 公式の利用例が指す `latest` の陳腐化 | 高。観測時点で2023年の `latest` に対し2026年6月の `main` / `nightly`。現行workflowのmetadata設定にそれらをlatestへ昇格する規則がない。旧タグ作成時の運用意図は不明 |
| Confirmed defect | B-2a 個別bindで起動時のHW/SW編集が失敗 | 高。HWの `perl -i.bak` のrenameが最初のEBUSY。後続の `sed -i` もEBUSY。設定読み込みとCLI writeは成功 |
| Confirmed defect | B-3a Docker停止に10秒を消費、計8試行で137 | 症状は高、内部因果は未実証。猶予満了の強制終了と整合。Javaやヘルパーのシグナル受信・shutdown完了は未取得 |
| Confirmed environmental or orchestration limitation | A-1 GitHubの非活動による公開workflow停止 | 高。API stateとGitHub公開仕様が一致。停止時刻と過去失敗runの詳細は不明 |
| Confirmed environmental or orchestration limitation | B-2b Dockerだけの停止・起動後に `eth1` 欠落、`CLAB_INTFS=1` 待機、CLI不応答 | 症状は高、責任分界はv0.83.0のソースで確認。rareの公式restart経路は実測未実施 |
| Confirmed environmental or orchestration limitation | 予備試行のbind権限不足、旧生成スクリプトのsysctl・ulimitエラー | 各試験条件に限定。最終比較は書き込み可能な環境を使用。旧版の内部原因の追加切り分けは対象外 |
| Expected behavior | 3のDocker/rare起動、OOB IPv4/IPv6、pcapInt/p4emuの双方向通信、write、ゼロリンク再起動・保持、destroy | 実測。destroyは対象リソースの削除を示す。実行時管理MACの更新に伴いHWの内容・hashが変わり得る |
| Expected behavior | Docker/rareのreadinessに時間差、HW検出用Javaが終了して常駐Javaへ移行 | 3のゼロリンクでローカル約7.46秒、管理IPv4約10.83秒。観測条件に依存する初回成功時刻 |
| Diagnostic ambiguity | 3の `1 errors found` と `restarting process` | 採取した3の対応ソースはコマンド出力で件数を加算し、プロセス生成前に再起動文言を出す。実測では `do write` 成功表示と集計件数1が対応し、その後CLI応答。1aへの一般化や直前の子の異常終了は未実証 |
| Diagnostic ambiguity | 予備試行の旧版CLI判定・p4emu判定 | 認証・伏字・ページ送りや `sdn255` の判定をプローブ側で修正し再測定済み |
| Static hypothesis | shell PID 1からのTERM伝播・wait不足、Java終了コード誤取得、初期化中断後のマーカー再利用 | ソース上の構造を確認。停止との因果、reloadコードの実際の契約、失敗後のマーカーの影響は未実証 |
| Static hypothesis | 多ポート・欠番、固定管理prefix、特殊NIC、任意ヘルパー | 基本構成の合格から一般化しない。一部の任意ELFの依存欠落は静的検査で確認済み |
| Unverified observation | 初回IPv4/IPv6パケット損失の直接原因 | 初回損失は実測。IPv4はARP空→学習→両方向3/3。IPv6・p4emuも再試行後に両方向3/3。個々の損失原因と長期安定性は未検証 |
| Unverified observation | 1bの管理IPv4不応答の内部原因 | 管理IP設定、ARP解決、ローカルCLI成功、ブリッジからログインプロンプト未到達を観測。TCP成立とアプリケーション失敗の境界は不明 |

根拠は [Phase 0](PHASE_0_REPORT.md)、[1B](PHASE_1B_BUILD_COMPARISON.md)、[1C](PHASE_1C_STARTUP_COMPARISON.md)、[1D-1](PHASE_1D1_CONTAINERLAB_BASIC.md)、[1D-2](PHASE_1D2_CONTAINERLAB_EXTENDED.md)。既存証跡の実装抜粋、プロセスと停止記録を照合した。追加runtime試験は実施していない。

## A-1 / A-3 — 公開経路

現行workflowはschedule、main push、`v*.*.*` push、PRを受け、metadata-actionでタグ・ラベルを組み立て、非PRでGHCRへpushしcosignでdigestを署名する。PR経路は公開しない。現行runの復旧はmaintainerがActions UIまたはAPI/CLIで該当workflowだけを再有効化し、default branch上に `workflow_dispatch` を追加・承認した後、手動検証を起動する。署名とタグ解決を確認してscheduleを監視する。GitHubの60日非活動ポリシーは運用前提。旧3本の実行状態は維持し、撤去判断は別途。ダミー更新による停止回避は見送る。 [GitHubの停止・復旧仕様](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/disable-and-enable-workflows) · [workflow_dispatch](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#workflow_dispatch)

| タグ | 決定 |
|---|---|
| `latest` | 互換性のため維持。検証済みdefault branch成果物への明示昇格。既存参照は同じタグを使い続けられる |
| `main` | 検証済みmainビルドの可変参照として維持 |
| `nightly` | 定期ビルドの可変参照として維持し、検証成功時だけ更新 |
| freeRtr version tag | 今回追加しない。同じfreeRtr版でも依存やソースが異なり得る。由来は版・ラベル・digestで記録 |
| source commit SHA tag | 今回追加しない。可変配布物を使った同一SHA再ビルドは別digestになり得る。OCI revisionとdigestで追跡 |
| 既存のsemver release | 既存経路を維持し、同じゲートを適用する。releaseタグからのlatest自動更新は設けない |

runner内でamd64の候補OCIイメージを一度ビルドし、成果物・必要な起動スモークを同じ実行manifestで検証する。検証済み候補のみを現行GHCR認証で一意の候補参照に転送し、実行manifestの一致を照合。昇格対象となるregistry indexまたはmanifest digestを確定して署名・検証し、そのdigestへ可変タグを割り当てる。schedule成功はmain/nightlyを更新でき、latestは承認された既定ブランチの手動昇格だけで更新する。公開操作を直列化し、途中失敗時に比較する直前のタグ割当と回復手順を記録する。複数タグの更新に原子性は仮定しない。

## A-2 / A-4 — installer

両候補で共通入力4点、APT索引と206パッケージが一致。2は旧取得404・展開/コピー失敗、`.bin/.so` は0/0、Docker buildは0。3は分割5本の取得とハッシュ照合、92/13と対象ELF依存を確認し、実行版v26.12.6-curで1C〜1D-2の稼働実績を得た。個数は実験の観測値として保持し、将来ビルドの固定閾値には使わない。

取得・展開・配置を独立工程として一時領域でチェックし、失敗した工程とアーカイブ名または成果物を報告して非ゼロで停止する。既存ファイルがない削除は許容し、その他のI/Oエラーは明示する。ハッシュは提供元メタデータで対象ファイルが対応づけ可能な場合に照合し、不一致・欠落した期待値を成功扱いしない。真正性の保証と転送破損の検出は別の性質を持つ。最終イメージでJAR、版、両dataplaneで必要なヘルパー／共有ライブラリ、x86-64、権限・インタプリタ・依存を検査する。失敗シナリオで成功文言や公開工程が起きないことを確認する。PR #17の取得先履歴を保ち、エラー処理は同PRの上の独立差分とする。

## B-2a — 置換箇所と設計

| 順序・経路 | 対象と操作 |
|---|---|
| `start-rtr.sh` の起動前 | `first_boot` がマーカーを作成し、`.DATAPLANE_TYPE` を更新。HW/SW偏差を診断する状態記録として確認対象 |
| `hwdet-init.sh` | HW/SWがない場合に既定ファイルをコピー。生成済み `hwdet-all.sh`・`hwdet-main.sh` はmvでバックアップ。HW検出Javaが生成領域へ出力し、`fix_interfaces` の `perl -i.bak` がHWを置換。再起動・モード変更ではSWの論理名変換・MAC変更・p4 stanza削除の `sed -i` も通る |
| `hwdet-mgmt.sh` | `configure_hw_file` / `configure_mgmt_eth255` がHW/SWへ `sed -i` で管理設定を挿入し、`initialize_rtr` がSWにwrite/reloadを追記してJavaを呼ぶ。管理IP flushは管理設定が成立した後に限定する |
| `hwdet-dataplane.sh` | `create_vrf_core` の `ed` 保存、`add_vrf_forwarding_to_interfaces` の一時ファイル→SWへのmv、HW/SWのcpバックアップ、p4時のJava `test hwext` 生成、`remove_p4_telnet` のHW `sed -i` とSW `perl -i`、SW追記とJava write/reload |
| 常駐Javaの終了後 | 起動ループが `remove_p4_telnet` を再度呼ぶ。CLI writeはフリーRtr自身の保存経路で、試験では個別SW bindのホストファイルへ反映した |

ディレクトリbind内の通常ファイルは同一ディレクトリのrenameで置換できる。個別ファイルbindのパスはmountpointで、同じrenameがEBUSYとなる。既存inodeへの内容書き込みは別の操作であり、実験でCLI writeが成功した。

単純な直接上書きは中断・容量不足時に元の内容を失い得る。個別入力を一切編集せず実行用コピーだけを使う方式は、従来のCLI writeとホストファイルの対応を変える。**選定案は起動時生成・変換を専用の書き込み可能な作業領域で完結させ、検証済みの変更のみを保存先の種類別に反映する方式**。Javaのhwdet/hwext経路も実効パスを確認し、個別bindを直接置換させない。通常ファイルは同一FSで原子的置換し、個別bindは既存inodeを維持する。比較・バックアップ・失敗処理の契約は [SPEC](../../SPEC.md) に定義。任意の構成全体を書き直さず、管理・dataplaneが所有する行だけを更新する。

## B-2b — リンクの責任分界

| 操作 | v0.83.0の根拠と扱い |
|---|---|
| `docker restart` | Dockerのノードコンテナ停止・起動。Containerlabの退避処理を通らない。実測したDocker stop＋startではデータvethとCLIが戻らず、設定は保持 |
| `containerlab stop` / `start` | サポート済み。stopは稼働時にvethをparking namespaceへ退避してから停止。startはノード起動後に退避済みendpointを復元する。外部で停止して退避できなかったendpointはstartだけでは復元されない |
| `containerlab restart` | サポート済み。同じノードにContainerlabのStop→Startを行う。単一コンテナのveth構成など公式制限に従う。rareでの本コマンド実測は未実施 |
| `containerlab redeploy` | サポート済み。トポロジーからdestroy/deployしコンテナとリンクを作り直す。設定バックアップと `--cleanup` によるディレクトリ削除の扱いを確認して使う |

[公式restart](https://containerlab.dev/cmd/restart/) · [公式redeploy](https://containerlab.dev/cmd/redeploy/) · [v0.83.0 start](https://github.com/srl-labs/containerlab/blob/v0.83.0/core/start.go) · [stop](https://github.com/srl-labs/containerlab/blob/v0.83.0/core/stop.go) · [restart](https://github.com/srl-labs/containerlab/blob/v0.83.0/core/restart.go) · [DefaultNodeの退避・復元](https://github.com/srl-labs/containerlab/blob/v0.83.0/nodes/default_node.go#L1207-L1336) · [redeploy登録](https://github.com/srl-labs/containerlab/blob/v0.83.0/cmd/redeploy.go)

Containerlabが管理リンクを接続し、freeRtrの起動処理は渡されたNICの期待数を待つ。選定はREADMEの運用説明と、Phase 2での公式restartの回帰試験。新規のリンク生成と待機タイムアウト変更は見送る。待機の上限や明示診断は、既存の遅延デプロイや意図的なwaitを壊さない契約を決めてから扱う。

## B-3a — プロセス設計

Dockerfileのshell形式CMDは `/bin/sh -c` を起点にする。既存証跡ではshell PID 1、起動用bash、Javaとネイティブ子を採取した。起動用bashにはTERM/INTのtrap、Javaへの明示転送、子の待機方針がない。常駐Java終了直後に `remove_p4_telnet` を実行し、その後の `$?` を4と比較するため、比較対象はJavaの終了コードからずれる。後続はTTY復元・sleep・Java再起動。起動時 `do reload force` を使う別の初期化Javaも存在する。停止137と直接結び付けるシグナル証跡はなく、reloadの終了コード・再起動範囲も実装前に固定ビルドで採取する。

`exec java` は直接配送を簡単にするが、既存の初期化前後処理と意図したreloadを別途担う必要がある。小さなinit単体は子回収に有用だが、停止とreloadの判別・Java終了コードの扱いを実装する必要がある。**選定はexec形式CMDから既存起動ラッパーを起動し、明示の監督を行う方式**。シグナル受信後は再起動抑止を先に設定し、稼働Javaに転送、管理対象の子を待機・回収する。Javaの状態を他処理の前に保存し、reload契約を検証したうえでVoluntary reload・通常終了・異常終了・外部停止を区別する。必要な場合のみ最小initを追加し、パッケージ増加は回帰結果で判断する。誤ったステータスによる強制rebootを避け、ネイティブヘルパーのPID・寿命とTTYを追跡する。
