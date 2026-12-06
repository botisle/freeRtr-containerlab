# Phase 1B — Upstream baselineとPR #17のビルド比較

実施日 2026-12-06 UTC。Phase 1A承認後、A-2をローカルビルドと静的検査で比較した。

## 固定した基準と差分

| 候補 | Source SHA |
|---|---|
| Candidate 2、upstream main | `249034c5f47b5de5dbb2b3ca3d27fe2e2b2740f2` |
| Candidate 3、PR #17 head | `4563fc12237b71a0f3f4e1e694e50d4f8a8990d2` |

開発ブランチは `investigation/build-and-startup`。開始時の追跡ファイルに差分なし。ローカルHEADとローカル・リモートのupstream mainはCandidate 2に一致。PR #17はOpen・未マージで、headの直接の親はCandidate 2。Gitの差分は `install-rtr.sh` 1件のみ。旧アーカイブのwget・tar各1回を、fwd/ifc/ser/utl/sndの分割5本ずつに変更。 [PR差分](https://github.com/rare-freertr/freeRtr-containerlab/pull/17/files)

開発ツリー外の一時Gitリポジトリに両参照を取得し、候補ごとにDockerfileと、そのCOPYに必要なルートの9ファイルのみをGit archiveで独立したディレクトリへ展開した。調査文書、証跡、ラボ成果物はコンテキストに含めていない。原本のDockerfileは変更せず、検証用の共通コピーでFROMのみ固定した。候補ごとのソースSHA、差分、ファイルhash、検証用Dockerfileの差分を証跡に収録した。

## 環境と比較条件

Ubuntu 24.04.5 LTS、x86_64、4 CPU、RAM 15 GiB（開始時13 GiB利用可能）。Docker client/server 29.9.2-2、Buildx v0.38.1、既定 `docker` driver、BuildKit v0.34.0。Buildxの状態を一時領域へ指定。Docker保存先は `/var/lib/docker`、overlayfs。開始時はイメージ・コンテナ・キャッシュとも0。

両候補は同じ `linux/amd64` のDebian sid manifest `sha256:cf37f6d96046c3478f10bfaa54e79acfad87431c7d571e3d319e42acb910f274` を使用。両BuildKitログで同じFROM解決を確認した。追加build引数なし、`--no-cache --progress plain --load`、候補ごとの時間上限18分。直列に実行し、ローカル専用タグを使用した。

## 入力の一致

ビルドログからHTTP応答と取得時刻を抽出し、イメージに残った取得物のSHA-256を比較した。実際のビルドで共通4点はすべてHTTP 200。APTのsid InRelease、amd64 Packages索引、インストール済み206パッケージの名前・architecture・版は一致した。APT依存の失敗は観測しなかった。コンテナ内のJREは OpenJDK 25.0.5.1+2-1。

| 共通入力 | 両候補で一致したSHA-256 |
|---|---|
| rtr.zip | `8f35ac4beb100f9130221802b89c5e5132fd497afa7770bf1ce3e3bf59d0e70c` |
| install-sw.txt | `763221a79e1fb5f806e579244693dca152fc122e836c149e06d385120c56c5f2` |
| rtr.jar | `c8a449c56d1800c2a42560d66ee2b29a254195ce4b120214e16de33d6046bf7f` |
| rtr.ver | `e9fa108d9ae6ee58b6152d451b61f83361870e598852b9a45c1174271e196afc` |

旧 `rtr-x86_64.tgz` はCandidate 2のビルドで404。Candidate 3の `fwd`、`ifc`、`ser`、`utl`、`snd` の `-x86_64.tgz` はすべて200で保存され、同じ `rtr.ver` 内のhash情報と照合できた。JARとZIPも同情報に一致。HTTP配布とAPTはライブ入力で、将来の再現性や配布元の真正性は未検証。別途実施したホストのZIP取得はHTTP 200後にタイムアウトしたが、両ビルドには完全な同一ZIPが残った。

## ビルド結果と判定

Run IDは `phase1b-20261206t094440z-hdhv5l`。ローカルタグは下記の接頭辞にRun IDを連結したもの。DockerのイメージIDとローカルのOCI index digestは各候補で同じ値。

| 項目 | Candidate 2 | Candidate 3 |
|---|---|---|
| ビルドUTC | 09:45:10–09:47:41（151秒） | 09:47:44–09:50:30（166秒） |
| Build execution | PASS（0） | PASS（0） |
| タグ接頭辞 | `freertr-phase1b:baseline-` | `freertr-phase1b:pr17-` |
| イメージID / OCI index digest | `sha256:e99cc052b619c89c8f0d48b729d3bd76d85f8b514c792b62309d3dd27bd523b9` | `sha256:5b9bc0ed172445df06203bcdafcaefe2723acc3fe600cce5a52e45105ded8570` |
| サイズ（bytes） | 1,233,238,435 | 1,241,602,675 |
| Artifact completeness | FAIL。必須ヘルパー欠落 | PASS。対象のpcapInt・p4emuに必要なファイルを確認 |
| Artifact consistency | PASS。取得・収録された共通物の範囲 | PASS。共通物と分割5本、収録した105ファイルを照合 |
| Architecture compatibility | UNKNOWN。イメージはamd64、必須ELF欠落 | PASS。必須ELFはx86-64 |
| Static dependency validation | UNKNOWN。必須ELF欠落 | PASS。対象2方式のloader・DT_NEEDEDを確認 |
| Runtime functionality | NOT TESTED | NOT TESTED |

両候補に同一のJAR 4,660,045 bytes、CRC検査済み、class major 65と、同一の `rtr.ver` 24,540 bytes、`freeRouter v26.12.6-cur` を確認。起動、共通関数、HW検出・管理・dataplaneスクリプトと既定SW設定も同じ。直接起動するスクリプトに実行権限があり、sourceするfunctions.shは読み取り可能。

Candidate 2は `/rtr` に `.bin`・`.so` 各0。Candidate 3は `.bin` 92本、`.so` 13本。取得したアーカイブ内の対応105ファイルと収録物のSHA-256は一致した。 `pcapInt.bin` 14,520 bytesと `p4emu.bin` 14,200 bytesはともに0755、ELF64 x86-64、interpreterはイメージ内の `/lib64/ld-linux-x86-64.so.2`。対象の依存はlibc、libpcap、p4emuのlibcrypto・`libp4pcap.so`・`libp4full.so`。p4emuのRUNPATHは `$ORIGIN/`。必須性は [管理HW設定](../../functions.sh#L83-L87) と、取得ZIPの `src/org/freertr/user/userHwext.java:390–391` で確認した。

任意の音声、DPDK、io_uring、XDP用の一部の実行ファイルでは、ALSA等の音声ライブラリ、librte、liburing、libxdpの依存が未解決。XDP等の5個のカーネル用オブジェクトはLinux BPF形式。静的検査はloader・依存ファイルの存在を対象とし、実際のロード、シンボル版、dlopen、生成されたリンク経由の挙動は未検証。

## 失敗伝播とPR #17の効果

観測された最初の非ゼロコマンドは両候補とも、クリーンな領域で存在しない `rtr.zip` を消す `rm`。成果物を損なった最初の失敗はCandidate 2の旧アーカイブ取得（09:47:12 UTC、HTTP 404）。続いてtarが欠落ファイルを開けず、binとsoのcpが失敗した。スクリプトは完了メッセージまで進み、そのRUN、APT clean、起動ファイルCOPY、イメージexportが成功。Dockerは0を返し、必要なヘルパーを欠くイメージが生成された。 [インストーラー](../../install-rtr.sh#L6-L24) · [配置と完了メッセージ](../../install-rtr.sh#L47-L54)

**PR #17によるビルドおよび成果物生成の改善を確認**。共通入力が一致したこの実行で、PRは失敗した単一アーカイブを取得可能な5本に置き換え、対象2方式に必要なネイティブ成果物を生成した。PR後も古い名前のrmと失敗を伝播しない構造は残る。今回、分割取得・展開・コピーに失敗は観測されておらず、今後の入力障害で不完全なイメージが生成され得るとの判断は静的分析。A-1、A-3、B-1〜B-3の解決はこの実行の範囲外。

## 容量、証跡、Phase 1C

Docker保存先の空きGiBは、実験開始前17.91、2開始前17.91、2終了後15.90、3開始前15.90、3終了後14.17、実験終了時14.17。終了時はローカルイメージ2件（Docker集計2.287 GB）、ビルドキャッシュ32件（2.291 GB）、コンテナ0件。未起動の検査用コンテナは当Run分のみ削除し、イメージ2件は保持した。

raw evidenceはPublic Forkの作業ツリー外で管理する。ログ・差分・一覧・SHA-256マニフェストは公開用要約から分離した。

Phase 1Cはユーザー承認後、同じdigestを確認してCandidate 3と公開1a・1bのDocker直接起動を比較する。Candidate 2は前提成果物欠落の対照として扱う。隔離環境でTTY、権限、CLAB_INTFS、永続領域を記録し、有限の待ち時間内で設定生成、Java、管理CLI、最初の失敗点、停止・再起動を評価する。Containerlabのdeploy比較はPhase 1D。
