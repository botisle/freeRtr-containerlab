# Phase 1C — Docker起動・ライフサイクル比較

**PHASE 1C COMPLETE — STARTUP COMPARISON RECORDED**

Run ID `phase1c-20261206t7JHIJZ`。2026-12-06 12:19:44 UTCに環境採取を開始し、12:27:14 UTCにDockerの最終確認を終了。開始時のブランチは `investigation/build-and-startup`、HEADは `249034c5f47b5de5dbb2b3ca3d27fe2e2b2740f2`。originは `botisle/freeRtr-containerlab`、upstreamは `rare-freertr/freeRtr-containerlab`。既存未追跡文書6件を確認。終了時も追跡ファイルの差分はなく、指定の調査文書4件を更新・追加した。

## 候補と実測バージョン

公開参照は `ghcr.io/rare-freertr/freertr-containerlab` の固定OCI indexで、実行対象はlinux/amd64。Dockerの既定inspectが返すIDを記録した。公開物では `image inspect --platform linux/amd64` のIDが下表の実行manifestに一致する。実行manifestは作成したコンテナの `ImageManifestDescriptor` で確認した。2・3はPhase 1Bのローカルタグと記録IDに一致し、レジストリからの再取得やビルドは不要だった。

| 候補 | Docker既定ID / OCI index（各値に `sha256:` が付く） | linux/amd64 manifest（同） |
|---|---|---|
| 1a main / nightly | `9b12917ae3ab61ab6f52c1c358793042abe39764e903711b34fee9cca1b53a2f` | `cebfc7ea26c72fa629b5ce2837076535200e73d64c3e4c1a735f7ce8707b7638` |
| 1b latest | `856254eb8dfb0e4c1d5fa0011d9a98b6e151eb0338c238bcad6663602cf8b492` | `e0f5721ae9e02170a51895b9c8a2c4486969766092c7ab865ef2628b9175e154` |
| 2 baseline | `e99cc052b619c89c8f0d48b729d3bd76d85f8b514c792b62309d3dd27bd523b9` | `5cc5360c8892fe06a357fc000425c9dcc90d6ef55278f14089359b067cafe197` |
| 3 PR #17 | `5b9bc0ed172445df06203bcdafcaefe2723acc3fe600cce5a52e45105ded8570` | `062946a66828c339e94031e9c8ee621bc20e7414c4c5a2c313f55c7d2ba0dcfe` |

ローカルタグは `freertr-phase1b:baseline-phase1b-20261206t094440z-hdhv5l` と `freertr-phase1b:pr17-phase1b-20261206t094440z-hdhv5l`。

| 候補 | Created (UTC) / source revision | rtr.ver | 稼働CLIの報告版 | OpenJDK | /rtrの.bin / .so |
|---|---|---|---|---|---:|
| 1a | 2026-06-27 21:35:19 / `249034c5f47b5de5dbb2b3ca3d27fe2e2b2740f2`（ラベル） | freeRouter v26.6.27-cur | 同左 | 25.0.4-ea+4-1 | 73 / 15 |
| 1b | 2023-10-12 03:36:18 / `c5f17ee48710beee0ea4ea66362e5879c9050ef5`（ラベル） | freeRouter-rare v23.10.11-cur | 同左 | 17.0.9-ea+6 | 30 / 0 |
| 2 | 2026-12-06 09:47:14 / baseline（Phase 1B来歴） | freeRouter v26.12.6-cur（1B） | NOT TESTED | 25.0.5.1+2-1（1B） | 0 / 0 |
| 3 | 2026-12-06 09:50:03 / `4563fc12237b71a0f3f4e1e694e50d4f8a8990d2`（Phase 1B来歴） | freeRouter v26.12.6-cur | 同左 | 25.0.5.1+2-1 | 92 / 13 |

2・3にはOCI revisionラベルがない。1a・1b・3の `pcapInt.bin` は実行属性つきx86-64 ELFで、コンテナ内の `ldd` に未解決依存は出なかった。1b・3では稼働プロセスも観測した。1aの瞬間サンプルではヘルパーPIDを捕捉できず、ログにヘルパー再起動が出た。1bの共有ライブラリ件数はイメージ直下の数で、OS側のlibpcap等は解決した。

## 環境と条件

Ubuntu 24.04.5 LTS、x86_64、Docker client/server 29.9.2-2、daemon疎通あり、overlayfs。RAM 15 GiB、開始時の利用可能量は約14 GiB。開始時はローカルイメージ2件、コンテナ0件、既定ネットワーク3件、ビルドキャッシュ32件（2.291 GB）。

専用内部ブリッジに一度に1候補を接続し、公開ポートなし。候補別の空の書き込み可能なディレクトリを `/rtr/run` にマウントした。追加権限は NET_ADMIN と NET_RAW、その他のcapabilityをdropし、no-new-privilegesを設定。データプレーンリンク0、管理用 `eth0` 1本、`CLAB_INTFS=0`、`DATAPLANE_TYPE=pcapInt`、TTY・stdin有効、Docker再起動ポリシー無効。CLIはコンテナ内の `127.0.0.1:2323` の転送経由で認証し、`show version` と `show interfaces summary` を実行した。起動コマンドに20秒、readinessは最大30回の有限プローブ（各9秒以下、間隔約1秒）を設定した。

独自Entrypointなし。CMDは全候補で `/bin/sh -c /rtr/start-rtr.sh`。1a・3の5本の起動関連スクリプトはSHA-256が一致し、HW検出・管理・dataplane初期化を経て `routerc` で起動。1bは旧世代で、`DATAPLANE_TYPE` を参照せず、HW検出をpcapで実行し、生成した `hwdet-all.sh` から `router` を起動する。旧世代固有のシリアル補助プロセスも内部に現れた。

## 判定

| 項目 | 1a | 1b | 2 | 3 |
|---|---|---|---|---|
| Image availability | PASS | PASS | PASS | PASS |
| Artifact completeness（対象pcap経路） | PASS | PASS | FAIL | PASS |
| Actual freeRtr version | PASS | PASS | NOT TESTED | PASS |
| Docker startup | PASS | PASS | NOT TESTED | PASS |
| Hardware configuration | PASS | PASS | NOT TESTED | PASS |
| Software configuration | PASS | PASS | NOT TESTED | PASS |
| Management initialization（OOB構成と内部CLI経路） | PASS | PASS | NOT TESTED | PASS |
| Management CLI readiness | PASS | PASS | NOT TESTED | PASS |
| Normal stop（10秒猶予で正常終了） | FAIL | FAIL | NOT TESTED | FAIL |
| Restart（同一コンテナでCLIを再確認） | PASS | PASS | NOT TESTED | PASS |
| Configuration persistence（ファイルの存在と基本設定） | PASS | PASS | NOT TESTED | PASS |
| Cleanup | PASS | PASS | PASS（未起動の識別用コンテナ） | PASS |

1a・1b・3でshellとJavaを観測し、Dockerは初回・再起動ともrunning、観測時のExitCodeは0、RestartCountは0だった。3候補とも認証後のCLIが応答し、管理 `ethernet255` はupと報告した。この経路はLinuxループバックからのCLI到達性を示す。管理 `eth0` 経由のパケット転送、IPv6、補助プロセスの長時間安定性は **NOT TESTED**。

| 候補 | 初回の生成と最初の異常 | 停止 初回 / 再起動後 | 再起動後の設定 |
|---|---|---|---|
| 1a | HW/SWとbootmarkerを生成。HW検出の正常な終了表示に続き、稼働Javaは設定適用で1件のエラーを集計し、起動を続行。続いて `ifc255.sh` の再起動を記録。個別のエラー内容とヘルパー再起動の原因はUNKNOWN。 | 10.165秒 / 10.160秒、両方137 | 既存HW生成物のバックアップとdataplane不変をログで確認。初回時刻のbootmarker、HW/SW、管理設定1件ずつを停止後に確認。初回の設定hashはUNKNOWN。 |
| 1b | 最初の失敗は存在しないイメージ内 `/rtr/rtr-hw.txt` のコピー。HW検出で代わりのHWを生成し、SWも生成。続く生成スクリプトでIPv6 sysctl書き込み、既設定アドレスの追加、ulimitが失敗したが、CLIは応答。 | 10.186秒 / 10.170秒、両方137 | 既存HW生成物のバックアップと停止後のHW/SW・管理設定を確認。bootmarker方式は旧世代にない。初回の設定hashはUNKNOWN。 |
| 3 | HW/SWとbootmarkerを生成。設定適用で1件のエラーを集計して起動を続行し、`ifc255.sh` の再起動を記録。その後pcapIntプロセスを観測。個別のエラー内容とヘルパー再起動の原因はUNKNOWN。 | 10.199秒 / 10.164秒、両方137 | bootmarkerの同一inode・mtimeを確認。HW/SWは同サイズ・構成項目を維持し、inodeとhashが変化。自動書き換えの具体的な内容はUNKNOWN。 |

全候補で停止後はコンテナPID 0、OOMKilled false。10秒猶予と137は強制終了と整合する。Java個別の終了コード・shutdown完了は取得できなかった。採取したshell、Java、その他のPIDは終了後に残っていなかった。固定条件での正常停止失敗と、Candidate 2のA-4を確認済みとして扱う。PID 1のシグナル伝播が停止結果を生むという説明は静的分析に基づく仮説。1bは公開年の異なるJRE・成果物・起動処理を含み、差分の原因を単一変更へ帰属できない。

予備試行では1aのマウント先のアクセス条件によりmkdir・bootmarker作成から失敗した。書き込み可能なディレクトリを作り直して独立した初回試行に置き換えた。認証対応前のプローブでは1bのログインプロンプトまで到達した。最終比較では認証と旧CLIのページ送りを扱った。設定採取のファイル列挙にシェル互換性の誤りがあり、1a・1bの初回hashに欠測がある。生成した構成項目と停止後の読み取り専用検査でファイル保持を確認した。任意のユーザー設定変更の永続化は **NOT TESTED**。

## 容量、証跡、移行条件

Docker保存先の空き（GiB）は1a pull前後14.175→13.079、1b pull前後13.079→12.106。最終比較の試験前後は1a 12.101→12.101、1b 12.101→12.100、3 12.100→12.100。2は保持イメージの照合と未起動検査のみ。終了時約12.100 GiB、イメージ4件（4.506 GB）、コンテナ0件、既定ネットワーク3件、ビルドキャッシュ32件。今回作成したコンテナと専用ネットワークを削除し、候補4イメージを保持した。

非公開証跡は作業ツリー外の 作業ツリー外のRun ID別非公開領域 に保存。環境、固定参照、時刻、選択したinspect、ログ、CLI・プロセス・設定・停止結果、SHA256SUMSを含む。

Phase 1Dに進む条件は、この比較のユーザーレビューと明示承認、保持イメージの再照合、隔離されたrare v0.83.0環境の確保。まず同じゼロデータリンク条件で既定CMDとOOB初期化・管理CLI・停止を直接Docker基準と比較する。次に管理IPv4/IPv6、pcapIntの1リンク、個別ファイルbind、設定保存とdestroy後cleanupを分けて確認し、p4emu・多ポート・故意の初期化失敗は後続ケースとして扱う。
