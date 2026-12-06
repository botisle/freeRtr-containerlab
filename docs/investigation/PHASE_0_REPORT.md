# Phase 0 — 現状調査記録

調査日 2026-12-06。**PHASE 0 COMPLETE — READY FOR PHASE 1** を報告し、後続のユーザーレビューで承認済み。本書の「確認済み」は Git・公開 API・HTTP・ローカル環境の観測、「静的分析」はソースからの判断、「未検証」は実行確認を残した事項を指す。

## 1–4. Repository、baseline、構造、公開経路

- **確認済み**。開始時と終了時はクリーンな `investigation/build-and-startup`。HEAD、ローカル `upstream/main`、`git ls-remote --heads upstream main` は `249034c5f47b5de5dbb2b3ca3d27fe2e2b2740f2`（2026-04-19 17:14:51 UTC）。ローカル `main`、`origin/main` も同じ。両リモートの `PR-14` は `464e2b6`。Fetch不要。Origin `botisle/freeRtr-containerlab` は Public Fork、parent/source は `rare-freertr/freeRtr-containerlab`。Upstream も Public。 [基準コミット](https://github.com/rare-freertr/freeRtr-containerlab/commit/249034c5f47b5de5dbb2b3ca3d27fe2e2b2740f2) · [Fork API](https://api.github.com/repos/botisle/freeRtr-containerlab)
- **確認済み**。Phase 0時点の開発ガイドはルートREADMEとラボREADME 2件。適用される AGENTS.md、追跡済み CONTRIBUTING は見つからず。LICENSE は Apache 2.0。ルート `rtr000.clab.yml` は rare 2ノード、GHCR `:latest`、eth1接続、pcapInt と p4emu の混在。`lab/` には rtr000〜rtr005 の Hello World、SR Linux LLDP・相互接続・OSPF、RIFT、FoD と、設定・生成済みラボ成果物がある。 [README](../../README.md) · [LICENSE](../../LICENSE) · [topology](../../rtr000.clab.yml)

| ファイル | 時期と入出力 |
|---|---|
| `.github/workflows/*.yml` | Gitイベントを入力に runner 上で checkout、Buildx、GHCR push、cosign 署名 |
| `Dockerfile:1–26` | sid とインストーラー、起動スクリプト、default.cfg からイメージを構成 |
| `install-deps.sh:9–34` | sid の APT で JRE、ネットツール、ライブラリ導入 |
| `install-rtr.sh:3–54` | 配布サイトと CPU 名から成果物を取得し `/rtr` に配置 |
| `install-clean.sh:5–15` | APT の autoremove と clean。展開ディレクトリの削除はコメント |
| `start-rtr.sh:8–37` | 環境変数、NIC、TTY、hwdet スクリプトに依存。設定準備と Java 常駐 |
| `functions.sh`、`hwdet-init.sh`、`hwdet-mgmt.sh`、`hwdet-dataplane.sh` | 起動時に状態記録、HW/SW生成・更新、管理IP移管、dataplane初期化 |
| `default.cfg` | イメージ内の既定 SW 設定。OOB/CORE、管理サービス、ログ設定 |

## 5–6. Problem A-1 — Actions

| ワークフロー | ID | API state | Cron UTC |
|---|---:|---|---|
| rare-freer-containerlab-docker-publish.yml | 172837789 | disabled_inactivity | 28 20 * * * |
| docker-publish-2024.yml | 91947647 | disabled_manually | 35 14 * * * |
| docker-publish.yml | 49306811 | disabled_manually | 30 3 * * * |
| freertr-clab-docker-publish.yml | 75062399 | disabled_manually | 30 3 * * * |

- **確認済み**。現行公開ワークフローの停止理由は GitHub の `disabled_inactivity`。Public Repositoryの予定実行に適用される60日間非活動の仕様。旧3件は手動無効化。Forkはユーザー意図で無効、匿名API上は登録・実行とも0件。repo/org全体の設定、無効化発生時刻は未確認で匿名 permissions API は401。 [Workflow API](https://api.github.com/repos/rare-freertr/freeRtr-containerlab/actions/workflows) · [GitHub仕様](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/disable-and-enable-workflows)
- **確認済み**。最終実行・成功 #201 は2026-06-27 21:33:22 UTC、最終更新21:36:03、baseline SHA、schedule。ジョブでログイン・build/push・署名成功。最終失敗 #157 は2026-05-14 21:40:03 UTC作成、2026-12-04 09:48:52 UTC更新、ジョブstepなし。両ログ取得は匿名403。失敗段階は不明。 [#201](https://github.com/rare-freertr/freeRtr-containerlab/actions/runs/28302436201) · [#201 jobs](https://api.github.com/repos/rare-freertr/freeRtr-containerlab/actions/runs/28302436201/jobs) · [#157](https://github.com/rare-freertr/freeRtr-containerlab/actions/runs/25887251300)
- **静的分析**。4件とも schedule、main push、`v*.*.*` push、main向けPR。dispatchなし。現行公開YAML 28–98行は ubuntu-latest、checkout v4、cosign-installer v3.5.0 / cosign v2.2.4、Docker setup-buildx v3.0.0、login v3.0.0、metadata v5.0.0、build-push v5.0.0。非PRで actor/token、packages write、署名に id-token write。PRは認証・push・署名をスキップ。旧 `docker-publish.yml:45` に `uses:` 欠落。現行workflowの停止原因とは別。 [公開YAML](../../.github/workflows/rare-freer-containerlab-docker-publish.yml)

## 7–8. Problem A-2/A-3 — 公開イメージとビルド

| タグ | config作成 UTC / revision | OCI index / 実行manifest |
|---|---|---|
| main / nightly | 2026-06-27 21:35:19 / 249034c5f47b5de5dbb2b3ca3d27fe2e2b2740f2 | `sha256:9b12917ae3ab61ab6f52c1c358793042abe39764e903711b34fee9cca1b53a2f` / `sha256:cebfc7ea26c72fa629b5ce2837076535200e73d64c3e4c1a735f7ce8707b7638` |
| latest | 2023-10-12 03:36:18（OCI createdラベルは10-31）/ c5f17ee48710beee0ea4ea66362e5879c9050ef5 | `sha256:856254eb8dfb0e4c1d5fa0011d9a98b6e151eb0338c238bcad6663602cf8b492` / `sha256:e0f5721ae9e02170a51895b9c8a2c4486969766092c7ab865ef2628b9175e154` |

**確認済み**。GHCR `ghcr.io/rare-freertr/freertr-containerlab` の配布用タグは上記3つ。双方の実行対象は linux/amd64、unknown/unknown は attestation。署名用 .sig タグも存在。秒単位のレジストリ更新時刻、搭載 freeRtr の実版は未確認。READMEと公式例の latest は2023年版。metadata-actionの既定構成では定期実行の nightly と参照ブランチの main が更新され得るが latest を連動させる設定はない。 [GHCR](https://github.com/rare-freertr/freeRtr-containerlab/pkgs/container/freertr-containerlab) · [metadata-action](https://github.com/docker/metadata-action/blob/96383f45573cb7f253c731d3b3ab81c87ef81934/README.md#tags-input)

**静的分析**。`Dockerfile:1,15–26` は可変な debian:sid と APT dist-upgrade、default-jre-headless を使用。JDK/Java版は未固定。`install-deps.sh:14–29` は CA、iproute2、ethtool、socat、libpcap、OpenSSL/libbpf、診断・展開ツール等を導入し、削除ループで反復変数と異なる引数を使用。Workflowは明示的なplatform/QEMUなし。GHAキャッシュは現行YAML 82–83行で無効。ローカル永続ビルダーでは外部入力の更新がRUNのキャッシュキーに入らない。

**静的分析**。`install-rtr.sh:6–24,47–50` は www.freertr.org の `rtr.zip`、`install-sw.txt`、`rtr.ver`、`rtr.jar`、`rtr-$(uname -m).tgz` を取得。展開したソースの `src/d.sh` は作業領域を準備し、最終的に公開JARを収録。mc36/freeRtr の特定commitをcheckoutする工程や独立したRAREバイナリ取得はない。既定SWはこのリポジトリの default.cfg。入力URL・ベース・APTが可変で、rtr.verの成果物情報を照合せず、取得・展開・コピー失敗を明示的に伝播しない。cosign は完成イメージを署名する。 [インストーラー](../../install-rtr.sh) · [freeRtr](https://github.com/mc36/freeRtr) · [d.sh](https://github.com/mc36/freeRtr/blob/master/src/d.sh)

**確認済み**。HTTP HEAD は旧 `rtr-x86_64.tgz` が404、`fwd`、`ifc`、`ser`、`utl`、`snd` の分割 `*-x86_64.tgz` が200。rtr.zip、install-sw.txt、rtr.jar、rtr.verも200。公開 rtr.ver 先頭は `freeRouter v26.12.6-cur`。成果物本体・署名・相互整合は未検証。 [公開version](http://www.freertr.org/rtr.ver)

## 9. PR #17

**確認済み**。Takalele の `fixed broken install routine`。作成・更新ともに 2026-09-26 20:24:45 UTC。Open、未マージ、API mergeable clean。Base main は baseline と同じ。Head `Takalele:fix-install-routine`、`4563fc12237b71a0f3f4e1e694e50d4f8a8990d2`。1コミット、1ファイル。本文はタイトルと同文。レビュー・コメント・checks・commit status の記録なし。集約status pending、明示的関連Issueなし。 [PR](https://github.com/rare-freertr/freeRtr-containerlab/pull/17) · [diff](https://github.com/rare-freertr/freeRtr-containerlab/pull/17/files)

**静的分析**。`install-rtr.sh:20–24` の単一アーカイブの取得・展開を分割5本の取得・展開に変更。`binTmp` から `/rtr` へのコピーは共通。ビルド時の配布構造変更に対処し、欠落ネイティブ部品が起動不具合の原因だった場合に間接効果があり得る。Workflowの状態、タグ、起動スクリプト、Containerlab連携の差分はない。内容、重複、ABI、CPU別配布、失敗伝播の検証が残る。

## 10–11. Problem B — Docker起動と rare kind

- **静的分析**。`Dockerfile:26` の shell CMD は `/rtr/start-rtr.sh`。独自 entrypoint・init・healthcheck・stop signalなし。`start-rtr.sh:13–37` は初回確認、dataplane記録、hwdetの3段階、`java -jar /rtr/rtr.jar routerc /rtr/run/conf/rtr-` のループを実行。TTYに依存するstty、明示的signal転送なし、Java終了後に別コマンドを実行してから `$?` を読む。初期化チェーンが失敗しても常駐ループへ進み得る。`default.cfg:4–6` は設定ログを `/rtr/run/logs` に出す。 [起動](../../start-rtr.sh) · [既定設定](../../default.cfg)
- **静的分析**。`hwdet-init.sh:13–23` は eth1以降の `ethN@` と CLAB_INTFS の一致をタイムアウトなしで待つ。直接Dockerでは値・TTY・bind・権限を別途揃える。HW/SW は `/rtr/run/conf/rtr-hw.txt` と `rtr-sw.txt`。同スクリプト33–85行の `test hwdet` と `functions.sh:196` の `fix_interfaces()` が ethN とヘルパーを対応づける。 `hwdet-dataplane.sh:13–81` では pcapInt の ethernetN と p4emu の sdnN を扱い、後者で `test hwext` を使用。 `functions.sh:50–80` の veth、promisc、MTU、offload操作には NET_ADMIN、pcapには NET_RAW が必要と推定。TAPは既定の検出除外に含まれる。 [HW検出](../../hwdet-init.sh) · [共通関数](../../functions.sh) · [dataplane](../../hwdet-dataplane.sh)
- **静的分析**。`functions.sh:33–38,83–111` は eth0 のMAC・hostname -iのIPを利用し、pcapInt.bin、ループバックUDP 22551/22552、eth255、OOBを設定。IPv4 /24・IPv6 /64 固定。`hwdet-mgmt.sh:33–36` がLinux側アドレスをflush。 `hwdet-init.sh:58` はTCP 2323からOOB 23を指定。個別ファイル bind への sed -i / mv、IP取得タイミング、初回マーカーの先行作成、兄弟スクリプトに伝わらない NIC状態 export、dataplaneの重複条件（29/37行）、ログディレクトリの生成条件は要検証。 [管理初期化](../../hwdet-mgmt.sh) · [共通関数](../../functions.sh)
- **確認済みのソース**。最新安定版 v0.83.0 は2026-11-07公開。`rare.go:18–78` はkind名、eth%d、証明書・run準備、`<labDir>/run:/rtr/run` を定義。image、cmd、entrypoint はtopology/イメージから解決。共通 DefaultNode.Deploy（187–210行）は管理eth0を除いたendpoint数を CLAB_INTFS に設定して作成・起動。Docker runtimeはTTY、stdinを有効化。kind登録の既定privilegedはtrue。rare独自のcapability追加、post-deploy、save、destroyフックなし。共通saveはno-opで公式手順はfreeRtr CLIのwrite。startup-configの共通検証はあるが、rare は専用の適用処理を持たず、公式例はHW/SWの個別bind。destroyは共通のリンク・コンテナ削除と選択されたlab cleanup。 [rare.go](https://github.com/srl-labs/containerlab/blob/v0.83.0/nodes/rare/rare.go#L18-L78) · [DefaultNode](https://github.com/srl-labs/containerlab/blob/v0.83.0/nodes/default_node.go) · [Docker runtime](https://github.com/srl-labs/containerlab/blob/v0.83.0/runtime/docker/docker.go#L875-L1001) · [公式rareガイド](https://containerlab.dev/manual/kinds/rare-freertr/)
- **未検証**。通常vethの基本契約は整合する。endpoint数とNIC表記、管理prefixとIPv6のタイミング、設定の実際の保存、停止・再起動、v0.83.0固有の回帰、最小権限・namespaceとデバイス条件は実行比較が必要。現行ソースの問題候補をruntime実績として扱わない。

## 12–16. 問題の関係、過去の変更、制限

A-1 はワークフローstateで特定。A-2 の取得エラーと不完全なイメージは動作前提のネイティブ部品欠落を介して B に波及し得る。A-3 の latest は現行ソースとの比較を混同させるためdigestを固定する。#201の成功は当時の公開経路の成功であり、現在の入力や起動の結果は未検証。優先順は公開digestと入力固定、2/3のビルド比較、Docker直接、同じdigestのrare比較。

| 履歴 | Phase 1への関連 |
|---|---|
| [Issue #12](https://github.com/rare-freertr/freeRtr-containerlab/issues/12)、e792cd2、bf3fcc5 | GHCR更新再開、現行workflowの追加と変更。pcapIntの検出形式とシリアル検出に関する当時の議論 |
| [PR #9](https://github.com/rare-freertr/freeRtr-containerlab/pull/9) c13ea52、[PR #15](https://github.com/rare-freertr/freeRtr-containerlab/pull/15) 464e2b6 | インストール変更、DockerfileのOCIラベル化 |
| [PR #13](https://github.com/rare-freertr/freeRtr-containerlab/pull/13) 4360d1e、[PR #14](https://github.com/rare-freertr/freeRtr-containerlab/pull/14) 31e8371 / 0ed8a13 | p4emu、HW検出の ip link show 形式、シリアル検出抑制、hwext。 [freeRtr 804787a](https://github.com/mc36/freeRtr/commit/804787aac6092770fa9511416299542f7e6446ae) |
| [PR #16](https://github.com/rare-freertr/freeRtr-containerlab/pull/16) 1475d1e / 6bcfba0、[#8](https://github.com/rare-freertr/freeRtr-containerlab/pull/8)、[#3](https://github.com/rare-freertr/freeRtr-containerlab/issues/3) | 多ポートと並び順、認識正規表現 |
| [Issue #10](https://github.com/rare-freertr/freeRtr-containerlab/issues/10)、[PR #11](https://github.com/rare-freertr/freeRtr-containerlab/pull/11) 3356b1f | IPv6 OOBとIP抽出 |
| [PR #2](https://github.com/rare-freertr/freeRtr-containerlab/pull/2) 48eeb55、README 6712d65 / e29d991、249034c | CLAB_INTFS、dataplane文書、CORE既定設定 |

公開一覧では Open Issue 0、Open PR 1（#17）、Closed Issue 6、Closed PR 10。過去ログ、#157の原因、全体Actionsポリシー、GHCRの正確なタグ更新時刻、公開イメージの実版、アーカイブ本体およびarm64対応は未確認または未検証。

## 17–21. 環境、検証計画、終了状態

Phase 0 は Ubuntu 24.04.5 LTS、x86_64、4 CPU、RAM 15 GiB、空き18 GiB、Docker client/server 29.9.2-2、Buildx v0.38.1、OpenJDK 25.0.5.0.2、Git 2.56.0、GH CLI 2.103.3。Docker daemon照会成功。Buildx既定状態領域は読み取り専用で、ビルダー未確認。Containerlabは未導入。Phase 1A の再確認は [STATUS.md](../../STATUS.md)、更新された比較と証跡設計は [VALIDATION_PLAN.md](VALIDATION_PLAN.md) に記録。

Phase 0では build/pull・起動・テスト・PR適用・設定変更・外部投稿なし。終了時は開始時と同じブランチ・HEAD、ステージと作業ツリーはクリーン。公開関連と起動関連は原因確定後に upstream/main から目的別ブランチを切り出す案とし、既存PR #17を重複提案しない。公開修正と調査・raw evidence は分離する。
