# Phase 1D-1 — Containerlab rare基本互換性

**PHASE 1D-1 COMPLETE — BASIC CONTAINERLAB VALIDATION RECORDED**

Run ID `phase1d1-20261206t124842z-5majcezs`。2026-12-06 12:48:42–13:09:43 UTC。Phase 1Cはユーザー承認済み。開始・終了のブランチは `investigation/build-and-startup`、HEADは `249034c5f47b5de5dbb2b3ca3d27fe2e2b2740f2`。開始時に既存の未追跡文書7件を確認し、追跡ファイルに差分はなかった。終了時の変更対象は調査文書3件。

## 環境と候補

Ubuntu 24.04.5 LTS、x86_64、Docker client/server 29.9.2-2、overlayfs。daemonに疎通し、開始・終了ともイメージ4件、コンテナ0件、既定ネットワーク3件。指定された一時配置先にバイナリがなかったため、公式linux/amd64 tarballをrelease APIのSHA-256 `1ee43b8fd5979d8baa205e267480d69177f7461b2d1bf512df144800c08cfe2c` と照合して再配置。Containerlab **v0.83.0**、commit **fb20edd45**。 [公式リリース](https://github.com/srl-labs/containerlab/releases/tag/v0.83.0)

| 候補 | Docker image ID / OCI index（`sha256:` 省略） | 実行したlinux/amd64 manifest（同） | 取得した稼働版 |
|---|---|---|---|
| 1a main / nightly | `9b12917ae3ab61ab6f52c1c358793042abe39764e903711b34fee9cca1b53a2f` | `cebfc7ea26c72fa629b5ce2837076535200e73d64c3e4c1a735f7ce8707b7638` | freeRouter v26.6.27-cur |
| 1b latest | `856254eb8dfb0e4c1d5fa0011d9a98b6e151eb0338c238bcad6663602cf8b492` | `e0f5721ae9e02170a51895b9c8a2c4486969766092c7ab865ef2628b9175e154` | freeRouter-rare v23.10.11-cur |
| 3 PR #17 | `5b9bc0ed172445df06203bcdafcaefe2723acc3fe600cce5a52e45105ded8570` | `062946a66828c339e94031e9c8ee621bc20e7414c4c5a2c313f55c7d2ba0dcfe` | freeRouter v26.12.6-cur |

1a・1bは `ghcr.io/rare-freertr/freertr-containerlab` の固定参照、3は `freertr-phase1b:pr17-phase1b-20261206t094440z-hdhv5l`。全ケースでpull policy Neverを適用し、各実行コンテナのIDとmanifestをPhase 1Cの記録に照合した。2は成果物欠落のため起動対象外。

各ラボに専用Docker内部ブリッジと空の設定領域を使用。rareの既定privileged、TTY・stdin、既定CMD、`/rtr/run` bindを確認した。データプレーンはpcapInt。管理サービスのポート公開はなし。Containerlabのホスト名登録は一時マウント名前空間内のhostsファイルへ隔離。初回はSSH設定断片がホストに一時生成されdestroyで消えた。後続ケースではSSH設定先も一時マウントに隔離した。本文の管理IPv4は、同じ内部ブリッジだけに参加したプローブコンテナからのTCP 23。ローカルCLIは `127.0.0.1:2323`。各deployは105秒、destroyは65秒を上限とした。

## 判定

| 項目 | 1a | 1b | 3 |
|---|---|---|---|
| Zero-link deployment | PASS | PASS | PASS |
| Management CLI readiness（ローカル、認証後） | PASS | PASS | PASS |
| Hardware configuration | PASS | PASS | PASS |
| Software configuration | PASS | PASS | PASS |
| Management IPv4（隔離ブリッジ上のCLI） | PASS | FAIL | PASS |
| One-link deployment | PASS | PASS | PASS |
| Interface mapping | PASS | PASS | PASS |
| IPv4 connectivity（双方向に応答あり） | PASS | PASS | PASS |
| Destroy | PASS | PASS | PASS |
| Cleanup（専用ネットワークの追加削除を含む） | PASS | PASS | PASS |

### Test A — ゼロリンク

全候補でdeploy終了0、running、`CLAB_INTFS=0` を確認。既定CMDからJavaを起動し、HW/SWを生成し、認証したローカルCLIで `show version` と `show interfaces summary` に応答した。管理 `ethernet255` はup。作成した設定、版、ローカルCLI応答はPhase 1CのDocker直接起動所見と整合した。管理ブリッジのパケット経路は今回追加した検証。

1a・3では稼働Javaに設定適用エラー1件が出て、管理ヘルパーの再起動をログで観測した。CLI応答後にpcapIntを確認した。1bの最初の製品側エラーは、イメージ内に存在しない `/rtr/rtr-hw.txt` のコピー失敗。後続のHW検出で代わりの設定を生成し、旧起動スクリプトはアドレス追加エラー後も続行した。1bはbootmarker方式を持たない。

1a・3は隔離ブリッジからTCP 23の認証と読み取り専用コマンドに成功した。3の最初のゼロリンクではローカルCLI応答直後のプローブでログインプロンプトを得られず、起動後に待機を入れた再試行と2ノード試験で応答を確認した。初回の不応答の詳細原因は未確認。1bはゼロリンクと2ノードの両方でログインプロンプトに到達せず、少なくともゼロリンクと2ノードR1でプローブ側のneighborがREACHABLEだった。ARP解決後、ログインに至らない地点までは確認済みで、TCPとアプリケーションの詳細な切り分けは未実施。

最初の1bゼロリンクでは、試験側の資格情報伏字処理が稼働版の製品名の一部も伏字にし、自動判定が誤ってFAILになった。ログ上は認証後に状態表示まで応答していた。伏字の境界判定を修正し、独立した初回起動をやり直してPASSを確認した。

### Test B — 同一候補2ノード、データリンク1本

3、1a、1bの順に試験。3候補ともdeploy終了0、両ノードの `CLAB_INTFS=1`。Linux `eth1` はUP/LOWER_UPで、pcapIntの `ifc1.sh` は `eth1` を参照し、生成HW行のMACはLinuxと一致した。HWの論理名は1a・3が `ether1`、1bが `eth1`、CLIでは全候補が `ethernet1` と表示しupだった。

専用VRFに `198.18.0.1/30` と `198.18.0.2/30` を実行時に設定し、同一ラボの反対ノードに限って、各方向3回のpingを実施した。全候補でR1→R2は2/3、R2→R1は3/3応答。最初の方向の1パケット損失は記録したが、ARPの初回解決との因果は未検証。両ノードのローカルCLIは疎通試験後も応答した。

1a・3は起動時に `ifc1.sh` と `ifc255.sh` の再起動を各ノードで記録し、試験終了前には両pcapIntプロセスを観測した。1bでは同再起動ログを観測せず、両プロセスを確認した。ヘルパーの個別終了コードや長時間安定性は未検証。

### Destroyとcleanup

| 候補 | ゼロリンク deploy / destroy | 2ノード deploy / destroy |
|---|---:|---:|
| 1a | 411 / 245 ms | 590 / 321 ms |
| 1b | 385 / 249 ms | 670 / 331 ms |
| 3 | 468 / 250 ms | 653 / 329 ms |

表は最終評価に使ったdeployとdestroy。予備試行を含む8ラボで通常の `destroy --cleanup` は終了0。対象コンテナ、ネットワーク名前空間参照、設定が置かれたラボディレクトリ、観測した関連PIDの残留は確認されなかった。データリンクの両端は削除されたノード名前空間内にあり、関連namespace参照も消えた。事前作成した内部ブリッジはdestroy後に空で残ったため、対象ネットワークだけを明示削除した。destroyの結果からJavaのgraceful shutdownは判定していない。Phase 1Cの通常停止FAILと根本原因未実証を維持する。

## 証跡、容量、次の範囲

Docker保存先の空きは最初のdeploy前12.104 GiB、終了時12.098 GiB。保持イメージ4件（4.506 GB）と既定ネットワーク3件は開始時と一致。証跡は 作業ツリー外のRun ID別非公開領域。トポロジー、生成設定の抜粋とhash、識別子、起動・CLI・疎通・cleanup結果、実行条件、SHA256SUMSを保存した。

Phase 1D-2はレビューと明示承認を得て、まず1bの管理IPv4をARP、TCP、CLIの順に切り分け、1a・3のヘルパー再起動を短い時系列で追う。必要に応じ、管理IPv6、個別ファイルbind、保存・再起動、p4emuと多ポートを独立ケースで評価する。シグナル伝播と初期化復旧は専用の後続検証で扱う。
