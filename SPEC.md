# freeRtr-containerlab 仕様案

**PHASE 2A COMPLETE — WORKSTREAM B COMMITTED**

## 範囲と基準

対象はlinux/amd64のイメージ生成・公開、Dockerの起動・正常停止・reload、Containerlab v0.83.0のrare kindによるpcapInt/p4emu、通常のrunディレクトリと個別HW/SWファイルbind。Phase 2AのWorkstream B（A-4）はレビュー承認・検証・commit済み（`f38b5544e1d2357d6cdfee8071144fa5a0c33ef8`）。Phase 2B、Workstream A・C・Dおよび後続Phaseは未承認・未着手。

- 実験baselineとPhase 1E確認時のupstream mainは `249034c5f47b5de5dbb2b3ca3d27fe2e2b2740f2`。PR #17はOpen・未マージ、head `4563fc12237b71a0f3f4e1e694e50d4f8a8990d2`。
- Candidate 3は同一baselineにPR #17を適用した正常系基準。freeRtr v26.12.6-cur、linux/amd64 manifest `sha256:062946a66828c339e94031e9c8ee621bc20e7414c4c5a2c313f55c7d2ba0dcfe`。新しい成果物の版、依存とdigestは個別に記録する。
- A-2は既存PR #17を採用予定。Bの完全な正常系には取得先修正が必要。Aの公開はBと実行ゲートを満たした成果物に限る。C・Dは同じ起動経路に触れるためC→Dで統合して回帰する。後日upstreamが変化した場合は実験基準と実装先を別に記録し、差分と再検証範囲をレビューする。

## 確認済み事項と優先順位

| 項目 | 判断 | Phase 2の選定 |
|---|---|---|
| A-1 | GitHubの非活動で現行公開workflowが停止 | A。maintainer用復旧手順と手動起動経路 |
| A-2 | 旧アーカイブ404、ネイティブ部品欠落 | PR #17。現行修正の検証結果を既存PRへ還元 |
| A-3 | `latest` が2023年の旧イメージを指す | A。検証済み現行イメージへ明示昇格する方針 |
| A-4 | 壊れた成果物でDocker build終了0 | B。最優先で必須処理の失敗伝播と成果物ゲート |
| B-2a | 個別bindでHW/SWのrenameがEBUSY | C。設定保全と安全な反映 |
| B-2b | Dockerだけの再起動ではrareのvethとCLIが復帰しない | ドキュメントと公式Containerlab restartの回帰。リンクはContainerlabが管理 |
| B-3a | Docker正常停止に失敗し8試行で137 | D。停止・reloadの明示的な監督 |

未実証事項は、PID 1と停止137の因果、reloadの終了コード契約、初回パケット損失の直接原因、過去の短命ヘルパーの異常終了、旧latestの管理TCP/CLIの失敗点、初期化失敗からの復旧。Candidate 3の設定集計1件は成功したwrite出力と対応し、ヘルパー再起動文言は初回起動と整合する。B-1の表示だけの変更は保留。2023年版の修復、ARP/近隣探索の調整、多ポート・欠番、任意のDPDK/XDP/音声依存、非amd64、Containerlab/freeRtr本体変更は対象外。 [証拠と確度](docs/investigation/PHASE_1E_ROOT_CAUSE_AND_DESIGN.md)

## 設計・互換性要件

- **A 公開**。現行workflowだけにdefault branchでの `workflow_dispatch` と運用手順を追加する。既存GHCR認証・署名主体・旧workflowの状態を維持する。PRはbuild・検証のみ。通常ビルドと必要な起動スモークを同じamd64実行manifestでゲートし、成功後に候補を転送、対象digestを署名・検証して可変タグを昇格させる。main/nightlyと既存のsemver経路を維持し、latestは承認された既定ブランチの検証済み候補に明示昇格。版・source revision・実行manifest・署名対象digestを対応づける。並行昇格を直列化し、失敗時の旧タグ照合・復旧を手順化する。非活動による停止はmaintainerが再有効化して復旧する。
- **B Installer**。必須取得・展開・配置を独立して判定し、工程と成果物を記録して非ゼロで止める。壊れた入力を使い回さず、該当する提供元checksumを照合する。無い一時ファイルの削除は許容し、権限やI/O障害は失敗とする。最終イメージにゼロバイトでない可読JARと対応版、`pcapInt.bin`、`p4emu.bin`、両経路に必要な共有オブジェクトを収録し、実行属性、amd64 ABI、loader・動的依存を確認。ファイルの総数は受け入れ閾値にしない。
- **C 設定**。生成・変更を別の作業領域で完了し、HW/SWの編集結果を確認してから保存先へ反映する。変更対象は製品が管理する項目に限定し、ユーザーのstanzaと設定ファイルの権限・所有者を保持する。通常ファイルは同一FS上の置換、個別bindはinodeを維持して反映。反映前に両原本とメタデータを保護したバックアップを確保し、書き込み権限・容量・並行更新を検査する。途中失敗で復元を試み、検証済みの復元ができない場合はバックアップと中断状態を維持し、管理IPのflushやJava起動へ進まず明示非ゼロで停止する。プロセス強制終了や電源断を跨ぐ複数bindファイルの原子性は保証対象外とし、中断検知・復旧手順を用意。通常のCLI writeは従来のホストSWパスへ反映する。
- **D ライフサイクル**。exec形式CMDから初期化と常駐Javaを監督する起動ラッパーを起動。Java終了値を直後に保存し、意図したreloadと停止・異常終了を分ける。TERM/INTでは再起動を抑止し、Javaに転送して管理対象の子を待機・回収する。既存のCLI reload、初期化用reload、TTYと設定保存を維持する。停止が正常に終わらなかった場合は診断可能な結果を返す。Containerlabのvethを製品側から再生成しない。
- **運用境界**。リンク付きrareの再起動はv0.83.0以降の該当制限下で `containerlab restart` または `stop` / `start` を使う。Dockerだけのrestartはゼロリンク基準に限定。失われたリンクの復旧には事前の設定バックアップを確認してContainerlabのredeployを検討する。管理アクセスは隔離ネットワーク内で試験する。

## 受け入れ条件と回帰マトリクス

| ID・適用 | 試験 | PASS条件 |
|---|---|---|
| R01 B/A | amd64正常ビルド | 終了0。必須リスト、JARと版、ヘルパー、権限・ABI・依存を最終イメージで確認 |
| R02 B/A | 404・転送途絶・壊れたアーカイブ・コピー失敗 | 各ケース非ゼロ、失敗工程と対象がログで特定でき、成功扱いと公開なし。無い一時ファイル削除だけは正常系を妨げない |
| R03 B/A | 必須物の欠落・空ファイル・間違ったABI・依存欠落・提供checksum不一致 | どのケースもゲートで失敗し可変タグ未変更。任意成果物の欠落は必須リストに従って判定 |
| R04 C/D/A | Dockerゼロリンクとrareゼロリンク | HW/SWが生成・読込され、各90秒以内に認証済みローカルCLIが版と状態を返す。runningだけでは合格しない |
| R05 C/D/A | rare管理IPv4とIPv6 | 隔離管理ブリッジから各90秒以内にOOB CLI。割当IP/prefixとHWインターフェース対応を各プロトコルで照合 |
| R06 C/D/A | pcapIntとp4emuの2ノード1リンク | 各方式で正しいeth1対応とリンクup。隣接解決後IPv4/IPv6とも各方向3/3応答。初回損失は別記録 |
| R07 C/D | 通常runのwrite・ゼロリンク再起動 | テスト設定をホストSWと再起動後CLIで確認、bootmarker保持。管理MAC等の正当な設定差分とユーザー設定差分を照合 |
| R08 C | 個別HW/SW bind、再起動、CLI write | 正常系でEBUSYなし、管理・ユーザー設定保持、既存inode・mode・owner維持、CLI writeがホストに反映 |
| R09 C | 個別bindの権限・途中書き込み・2ファイル目失敗・競合 | 変更前検査で拒否、または両原本を復元し非ゼロ。復元不能時は保護コピーと復元情報を保持、起動続行なし。半適用構成で成功しない |
| R10 D | Docker正常停止と初期化中の停止 | 10秒猶予内、SIGKILL/137なし。常駐Javaまたは初期化子への配送と終了を観測。ヘルパー・残留PIDおよび停止後の再起動なし |
| R11 D | freeRtrの意図したCLI reload、起動時reload、異常終了 | 既存意図を固定ビルドで観測し、reloadでは新Javaが設定保持・CLI再開、停止とは区別。異常終了で無条件rebootや無限高速再起動なし |
| R12 C/D | v0.83.0のrare 2ノードで公式restart | 同一対象ノードのeth1が復元、設定とCLI保持、warm IPv4が両方向3/3。Docker-onlyを代用しない |
| R13 C/D | Containerlab destroy | 終了0、対象コンテナ・リンク・namespace・子プロセスが消え、フォルダは指定オプションどおり。専用内部ネットワークの残留は追加の対象限定cleanupで解消 |
| R14 A | 公開・復旧・タグ整合 | eventごとの公開可否、停止→手動復旧手順を検査。PR・build/検証/署名失敗時に可変タグを昇格させない。成功時にタグが検証・署名済みdigestを解決し、版とrevisionを追跡可能 |

90秒はPhase 2の初期受け入れ上限。1D-2の測定値は比較基準として別途保持。公開経路では最低R01・R04とR05の管理経路が通過し、統合変更には全関連行が必要。実レジストリの書き込み・署名はmaintainer承認経路でのみ試験し、それまではローカルの非公開検証と判定の代替試験を使用する。

## 証跡とupstream方針

ユーザー管理下の隔離環境で候補ごとに固定イメージ、source SHA、対象manifest、期待と観測、停止コード、ログ要約を採取する。raw evidenceとSHA256SUMSをPublic Forkの外に保管する。公開差分には再現に必要な合成fixtureと許可された要約のみ含める。秘密、ホスト固有情報、既存生成ラボ成果物を取り込まない。

PR #17に独立評価を還元し、BはPR取り込み後または明示依存として提案する。CとDは起動経路の重複箇所をレビューし、別の受け入れ条件で段階的に提出し、Aは検証ゲートの後に公開方針と運用をまとめる。作成・投稿・公開には各段階のユーザー承認が必要。ForkのActions無効を維持する。 [実装計画](docs/investigation/IMPLEMENTATION_PLAN.md) · [PR #17向け未投稿案](docs/investigation/PR17_VALIDATION_COMMENT_DRAFT.md)
