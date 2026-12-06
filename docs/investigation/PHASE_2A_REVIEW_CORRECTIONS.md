# Phase 2A.1 — Installerレビュー指摘の修正

**PHASE 2A.1 COMPLETE — REVIEW PASS — READY FOR COMMIT APPROVAL**

PR #17はOpen・未マージ、headは `4563fc12237b71a0f3f4e1e694e50d4f8a8990d2`、upstream mainは `249034c5f47b5de5dbb2b3ca3d27fe2e2b2740f2`。開始時に検証済み保全マニフェスト、3ファイルのバイト列とmodeを照合した。実装branch `fix/installer-error-handling` のHEADはPR headのまま、この報告の試験時点で製品差分は未コミットだった。

## 修正と再レビュー

| 指摘 | 修正 |
|---|---|
| P1 amd64固定ゲート | 対象ユーザー空間のBash ELFを参照し、class、byte order、machine、該当ABI flags、PT_INTERPを照合。ネイティブloaderで依存一覧を解決。amd64実行ファイルのinterpreterは完全一致、その他のABIでは同一loader inodeを指す別名も許容。 |
| P2 JAR起動契約 | ZIPの検査に加え、必須クラス、単一manifest、メインセクションの単一の `Main-Class: org.freertr.router` を検査。CRLF/CRを正規化し、継続行を展開し、最終行の終端改行を要求する。 |
| P2 checksumレコード | 名前付きレコードは `size-SHA512-第2digest 種別 ファイル名` の3列。対象名の正確なトークンを全列で探して位置・列数・種別と件数を検査。サイズ・SHA-512の比較を維持し、必須レコードの欠落と任意レコード未提供を区別。 |
| P2 既存成果物による欠落隠蔽 | 新規JAR・版情報と展開物を同じ新規領域で検査してから `/rtr` を操作。必須ファイルのsymlinkを拒否し、最終イメージで同じ検査を再実行。 |
| P3 最終イメージに検査スクリプトが残る、cleanup一般 | 前回から維持。 |

既存の `uname -m` による配布名選択を基本とし、Debian i386とarmhfでは64bitカーネル上でも、保持メタデータに実在する `i686` と `armv7l` を使う。取得先と分割セットは維持した。aarch64、s390xの配布名と、正常JAR・保持ソースのmanifestを確認した。ELF検査の参照loaderまたは依存一覧機能が利用不能なら2で停止し、成果物の不一致は1で停止する。非amd64のELF合成fixtureは判定ロジックの検証であり、各配布物の完全性、実機loader、実ビルド・起動、CPU機能互換性は未検証。選定したABI flags以外の全アーキテクチャ固有属性を静的に保証するものではない。

checksumは既存形式と正確なファイル名トークンを対象とする。未知の将来形式の全面判定、配布元の真正性は検査対象外。JAR検査は入口の静的契約を確認し、全Javaバイトコードの妥当性までは検査しない。同一 `/rtr` に対する並行インストール・中断時の原子的置換は保証対象外。

独立subagentが前回P1とP2の修正を確認し、新規P0/P1を指摘しなかった。再レビューで見つかった必須ファイルsymlinkと、終端改行なしのmanifest行の受理を修正し、両方にfixtureを追加した。

## 検証

小型fixture 25件は全PASS。ELFはamd64・arm64・armhf・s390xの合致・異種機械、ARM float ABI不一致、参照不能を確認。JARは正常継続行、manifest欠落、Main-Class欠落・不一致・終端改行なし、必須クラス欠落を確認。メタデータは正常、欠落、任意未提供、重複、サイズ不正・不一致、SHA-512不正、列ずれを確認。必須成果物symlinkも拒否した。

| 試験 | 修正後の結果 |
|---|---|
| R01 凍結入力 | Docker build 0。Phase 2Aの同一凍結入力のPR #17 Controlと最終107成果物のSHA-256が一致。Controlの再ビルドとライブ入力ビルドは省略。 |
| R02 既存異常系 | 404、転送途絶、壊れたアーカイブ、配置拒否を再実行し、各build 1。 |
| R03 既存異常系 | SHA-512不一致、必須欠落、空JAR、異種ELF、依存欠落を再実行し、各build 1。任意成果物欠落はbuild 0。 |
| R03 追加 stale | 旧pcapIntが既設の `/rtr` にある状態で、新規アーカイブからpcapIntを除去してchecksumを整合させた。新規領域の検査でbuild 1、既設全通常ファイルのSHA-256は不変。 |
| R04 起動回帰 | 修正版凍結イメージで隔離DockerとContainerlab v0.83.0 rareゼロリンクを再実行。認証済みCLI、freeRtr v26.12.6-cur、HW/SWとbootmarker生成を確認。rare destroy 0。 |

fixtureはPhase 2Aと同じ保持済み依存イメージ・凍結配布物を利用し、ネットワークを無効にした試験用Dockerfileで実行した。製品Dockerfileの検査順（installer前に検査スクリプトを配置、cleanup後に最終ゲート）を反映した。追加fixtureは非公開証跡に保存し、製品worktreeには含めない。保存容量はビルド前約9.46 GiB、終了時約9.27 GiB。既存候補とPhase 2Aイメージを保持。Phase 2Bは承認待ち。

## 最終化

Phase 2A.1の修正・再検証・独立再レビューをユーザーが承認し、製品3ファイルを `f38b5544e1d2357d6cdfee8071144fa5a0c33ef8` に保存した。追加ビルド・runtime試験は実施していない。Phase 2Bは未承認・未着手。 [引き継ぎ](HANDOFF.md)
