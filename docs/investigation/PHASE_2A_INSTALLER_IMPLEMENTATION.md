# Phase 2A — Installer reliability

対象はWorkstream B（A-4）。開始時の調査HEADとupstream mainは `249034c5f47b5de5dbb2b3ca3d27fe2e2b2740f2`。PR #17はOpen・未マージ、headは `4563fc12237b71a0f3f4e1e694e50d4f8a8990d2`、直接の親はbaseline。差分は `install-rtr.sh` のみで、Phase 1Bと一致。調査文書は公開範囲を点検し、作業ツリー外の証跡への環境固有パスを一般化してローカルcommit `6c0bf721cba6c6c9411e5755490cf3161b7f5721` に保全した。製品差分はPR #17 headを指す独立worktreeの `fix/installer-error-handling` に置き、レビュー待ちとした。推奨配置先への移動はファイルシステム境界で失敗したため、独立worktreeを一時領域に保持し、差分を証跡にも保存した。

## 実装

従来はwget、tar、cpが失敗した後も処理が続き、最後の成功コマンドがDocker RUNを成功させ得た。今回、空の一時領域を作り、必須取得、配布情報照合、展開、準備、配置の失敗を工程名と対象付きの非ゼロへ変換した。存在しない事前ファイルの削除は必要なくなり、終了時に専用領域だけを削除する。PR #17のfwd/ifc/ser/utl/sndの取得先と順序は維持。

`rtr.ver` のサイズ・SHA-512・第2ダイジェストの形式を確認し、サイズとSHA-512をJAR、ZIP、対象5アーカイブで照合する。JARは2行目、アーカイブは名前付きレコードを使う。期待値欠落、重複、不正形式は失敗。`install-sw.txt` は名前付きレコードがある場合に照合し、今回の配布メタデータには該当行がないことを明示した。配布元と同じ経路で取得するchecksumは内容の整合性を検証する。

`Dockerfile` はcleanup・既存COPYの後に `validate-rtr.sh` を実行する。必須は `rtr.jar`（ZIP整合性とルーターclass）、`rtr.ver`（版ヘッダ）、`pcapInt.bin`、`p4emu.bin`、`libp4pcap.so`、`libp4full.so`。pcapIntは管理とpcap dataplane、p4emuと共有オブジェクトはp4 dataplaneの実測構成と依存関係に基づく。ELF64 little-endian/x86-64、種別、実行権限、amd64のPT_INTERP、動的依存を確認する。既存のPerlとglibc loader、unzipを使用し、新たなパッケージ依存は追加していない。任意のDPDK/XDP等のバイナリは必須一覧に含めない。

## R01–R03と基本回帰

ControlはPR #17、Treatmentはその上のWorkstream B差分。凍結したPhase 1B Candidate 3内の配布ファイルを使用し、同じ保持amd64依存イメージから既設の成果物を取り除いた試験用派生ビルドで、ネットワークを無効にして比較した。依存インストールは既存のパッケージセットを再利用し、installerとcleanupは実行した。wget用shimは同じ入力を読み出し、故障注入時だけ指定した操作を失敗させた。製品Dockerfileによるライブ入力ビルドは別枠であり、凍結比較と取得日時・APTの同一性を仮定しない。

| 試験 | 条件 | 最終Docker build |
|---|---|---|
| R01 | 同じ凍結入力のControl・Treatment | 両方0。収録107ファイル（JAR、版、92 bin、13 so）のSHA-256とパッケージ一覧が一致 |
| R01 | 製品Dockerfileとライブ入力 | 0。凍結Treatmentとの成果物107件および解決済みパッケージ一覧は実測で一致 |
| R02 | 取得404、転送途絶 | 各1。downloadとファイルを報告 |
| R02 | 不正tar、配置拒否 | 各1。extractまたはplaceと対象を報告 |
| R03 | checksum不一致 | 1。ifcアーカイブのSHA-512不一致 |
| R03 | 必須p4emu欠落、空JAR、pcapIntの異種ELF、libpcap欠落 | 各1。cleanup後のゲートから対象と判定理由を報告 |
| R03 | 任意DPDK/XDP成果物を削除 | 0。必須ゲートは通過 |
| R04 | 凍結TreatmentとライブイメージそれぞれのDocker・Containerlab v0.83.0 rareゼロリンク | 全4試行deploy 0。認証済みCLIはv26.12.6-curと管理状態を返し、HW/SWとbootmarkerを生成。rare destroyは各0 |

予備試行では検査スクリプトのPerl変数の宣言位置とControl fixtureの実行modeを修正して再試験した。上表は修正後の結果。R05以降の完全回帰、停止とreload、個別bind、公開タグは本Phaseの実装範囲外。失敗注入用のDockerfile・shimは証跡に保存し、製品差分に含めない。同等の自動検査をupstreamで維持する場合は、配布物を同梱しない小型fixtureをレビュー対象にする。

試験開始前のDocker保存先の空きは約12.096 GiB、ライブビルド後は約9.465 GiB。既存候補イメージを保持した。

## 最終化

Phase 2A.1の修正・再検証・独立再レビューをユーザーが承認し、製品3ファイルを `f38b5544e1d2357d6cdfee8071144fa5a0c33ef8` に保存した。追加ビルド・runtime試験は実施していない。Phase 2Bは未承認・未着手。 [引き継ぎ](HANDOFF.md)
