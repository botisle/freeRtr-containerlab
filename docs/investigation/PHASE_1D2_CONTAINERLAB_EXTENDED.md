# Phase 1D-2 — Containerlab rare追加互換性

**PHASE 1D-2 COMPLETE — EXTENDED VALIDATION RECORDED**

Run ID `phase1d2-20261206t132627z-xdd4zdjh`。Phase 1D-1はユーザー承認済み。作業ブランチは `investigation/build-and-startup`、HEADは `249034c5f47b5de5dbb2b3ca3d27fe2e2b2740f2`。Docker client/server 29.9.2-2、Ubuntu 24.04.5 LTS x86_64、overlayfs。Phase 1D-1で再配置したContainerlab v0.83.0（`fb20edd45`）を保持バイナリのSHA-256と照合して使用した。

1aのOCI index `9b12917ae3ab…`、1bの `856254eb8dfb…`、3の `5b9bc0ed1724…` はPhase 1C・1D-1の保持識別子と一致。3は `freertr-phase1b:pr17-phase1b-20261206t094440z-hdhv5l`、実行manifestは `sha256:062946a66828c339e94031e9c8ee621bc20e7414c4c5a2c313f55c7d2ba0dcfe`。全実行は3、pull policyはNever。1a・1bは既存記録を参照し、2は起動対象外。管理・データ疎通は専用の内部ブリッジまたは専用vethに限定した。公開ポートなし。1D-1との識別子対応は [基本互換性報告](PHASE_1D1_CONTAINERLAB_BASIC.md) を参照。

## 判定

| 検証 | 判定 | 根拠 |
|---|---|---|
| A 起動準備 | PASS | HW/SW生成、ローカルCLI、管理IPv4 CLIを順に観測 |
| A 設定適用エラー集計 | PASS（設定適用） | 成功した `do write` の出力が1件として数えられる |
| A ヘルパー初回起動 | PASS | 初回起動ログに後続のpcapInt PIDを対応づけた。採取間隔未満の子プロセス終了はUNKNOWN |
| B 管理IPv6 | PASS | OOB /64、同一内部ブリッジのTCP 23からCLI応答 |
| C-1 pcapInt | PASS | ARP学習前後を確認。双方向IPv4とIPv6応答 |
| C-2 p4emu | PASS | READMEのpcapと独立のp4emu＋INIT_VRF条件でHW/SW、プロセス、双方向IPv4/IPv6、ローカルCLIを確認 |
| D ゼロリンクで設定保存・再起動 | PASS | CLI write、ホストファイルと再起動後のマーカー、CLI応答 |
| D 1リンクでDocker停止・再起動 | FAIL（CLI復帰） | 設定は保持。Docker start後にeth1が復帰せず、起動がリンク待機 |
| E 個別ファイルbind | FAIL（起動時編集） | renameはEBUSY。最小設定の読み込み・ローカルCLI・writeはPASS |
| 1b 管理IPv4 | FAIL（既存観測） | IP設定とARPを確認。TCP接続成立はUNKNOWN、CLI応答なし |

## A — Candidate 3の起動時系列

ゼロリンクのDocker StartedAtは13:26:28.213 UTC。HW検出プロセスを28.367秒、ハードウェア検出用Javaを29.275秒に観測。管理初期化は29.664秒、dataplane初期化は32.013秒、最終の稼働Javaは34.524秒に観測した。35.257秒にSW設定の `do write` が `% success` を出し、同時に「1 errors found」を記録。35.260秒にboot completed、35.676秒にローカルCLI応答、36.611秒に `restarting process ifc255.sh`、36.828秒にそのJavaの子pcapInt PIDを観測した。管理IPv4の認証済み応答は39.047秒。Docker StartedAtからローカルCLIまで約7.46秒、管理IPv4まで約10.83秒で、ポーリングの初回成功時刻を示す。

イメージ内に保持された対応ソースでは、`cfgInit.executeSWcommands` がコマンドの出力を検出すると件数を加算する。各採取ログの件数1に対応する出力は成功した `do write` だった。したがってこのカウントから設定適用失敗を判定できない。以前の1aでも近接した成功表示を記録しているが、今回の対応ソースと時系列の直接照合は3に限定した。

`cfgPrcss.doRound` は子プロセス生成前に `restarting process` を出す。最終Javaに属する管理ヘルパーの最初の観測に先行するため、今回の一度の表示は通常の起動シーケンスと整合する。ヘルパーの異常終了を示す別の証拠は得ていない。定常時の異常終了や短命プロセスの個別終了コードはUNKNOWN。初期化中のCLI不応答は、有限時間内にローカル・管理の両方が準備された。

## B・C — 管理とデータ

デュアルスタック内部ブリッジでDockerが管理IPv6 `fd42:d2:192::11/64` を割り当てた。Linux `eth0` のMACとHWの管理インターフェースが対応し、初期化後にLinux側管理アドレスはflushされた。freeRtr `ethernet255` のOOBにIPv4とIPv6が載り、IPv6の同一ブリッジ内プローブは認証後に状態を表示。同じラボのIPv4も別プローブで成功した。ネットワーク外からの到達性はNOT TESTED。

pcapIntは両ノードのLinux `eth1` とfreeRtr `ethernet1` を接続した。独立したARP試行で、初回ping前のR1のARP表は空。R1→R2の初回は2/3、直後の表にはR2の動的エントリーがあり、後続の両方向は3/3だった。ARP学習と初回損失は同じ時間窓で観測され、学習後の採取範囲で継続損失はなかった。個々のパケット欠落の因果は未確定。IPv6は最初のR1→R2が1/3、同方向再試行と逆方向は3/3。IPv6近隣探索との因果は未検証。

p4emuはREADMEの `DATAPLANE_TYPE=p4emu` と `INIT_VRF=true` を使用。両ノードでp4emuプロセス、CORE/OOBのexport、`eth1` → `sdn1`、管理 `sdn255`、両インターフェースupを確認。IPv4・IPv6とも初回R1→R2は1/3、再試行と逆方向は3/3。ローカル管理CLIは応答した。p4emuのブリッジ経由管理CLIはNOT TESTED。先行試行のCLIプローブはpcapIntの `ethernet255` だけで成功判定しており、p4emuが返した `sdn255` を認識できなかった。対応を修正して独立ラボで再測定した。

## D・E — 保存と個別bind

通常のrunディレクトリに対し、CLIで `loopback123` と説明 `D2-PERSIST-MARKER` を追加し、writeの成功とホストSWファイルへの反映を確認。ゼロリンクは同一コンテナのDocker start後にCLIが応答し、説明とインターフェースが残った。bootmarkerのinode・時刻は一致した。HW/SWのhashは変化し、管理eth0のMAC再割当てに対応してHWの管理MACが更新された。ユーザー設定のマーカーは保持された。1リンクではDocker stop後に同一コンテナをstartした際にLinux `eth1` が戻らず、`CLAB_INTFS=1` のリンク待機でCLIが復帰しなかった。ホスト側の保存済み設定は保持された。2回のDocker停止は10.182秒と10.181秒で、いずれも終了137。シグナル伝播の因果は未検証。

公式rareガイドのHW/SW個別bindに、管理転送と確認用loopbackを含むテスト専用ファイルを使用した。deployは終了0。最初の互換性エラーは `perl -i.bak` がbind先のHWをrenameする際の `Device or resource busy`。続く `sed -i` も同様に失敗した。テスト用loopbackはロードされ、ローカルCLIが応答し、CLIで説明を変更してwriteするとホストSWへ反映された。この組み合わせでは、ファイルへの書き込みとファイル置換を分けて評価する必要がある。個別bind上の全管理ネットワーク機能はNOT TESTED。 [公式rareガイド](https://containerlab.dev/manual/kinds/rare-freertr/#user-defined-config)

## 1bとPhase 1Eの判断材料

1bの既存証跡ではOOB設定生成とローカルCLI成功、プローブのARP REACHABLE、管理ブリッジ経由のログインプロンプト欠落まで確認済み。TCPハンドシェイクの証拠がないため、管理サービスとTCPの切り分けはUNKNOWN。旧版を再起動しての調査は今回省いた。

Phase 1Eでは、まず個別bindでの起動時の設定編集方式と、Docker再起動とContainerlabリンク再構成の契約を決める。次に確認済みのgraceful shutdownとA-4の失敗伝播を別の修正候補として評価する。起動時エラー集計とヘルパー開始ログは診断の誤判定を生むため、判定文言・readinessの改善候補とする。1bの管理経路、長時間安定性、多ポート、故意の初期化失敗からの回復は後続調査とする。個別bindで観測したrename失敗を、起動パスすべてに共通する失敗とは扱わない。

## 証跡と終了状態

非公開証跡は 作業ツリー外のRun ID別非公開領域。トポロジー、設定抜粋・hash、識別子、時系列、CLI・疎通、停止とdestroy、ソース抜粋、SHA256SUMSを保存。13:26:27–13:30:13 UTCに7ラボを試験し、destroyは全件終了0（244–385 ms）。空の専用ネットワークだけを追加削除し、試験コンテナ、ネットワーク、namespace参照、採取PIDの残留を確認しなかった。Docker保存先は環境確認時約12.10 GiB、最終destroy後約12.10 GiB。保持イメージ4件、既定ネットワーク3件。追跡ファイル差分なし。Phase 1Eは承認待ち。
