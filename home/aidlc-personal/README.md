# aidlc-personal

対象リポジトリのワークツリーに個人で入れる AI-DLC（v2.12.0）の、自分で足したものの控え。
チームには共有しない（対象リポジトリにコミットしない）。

## 中身

| 置き場所 | 中身 | 戻し方 |
|---|---|---|
| `plugins/personal/` | 自作の AI-DLC プラグインの正本（下の表） | `setup.sh` がビルドして、ワークツリーだけに入れる |
| `plugins/personal/dist/claude/` | ビルドしたもの（`setup.sh` が毎回作り直す。Claude Code のマーケットプレイス `personal` としても登録済み） | — |
| `space/memory/project.md` | 作業で残した学び | `aidlc/spaces/default/memory/` へコピー |
| `space/codekb/` | リポジトリごとのコード知識 | `aidlc/spaces/default/codekb/` へコピー |
| `keep.sh` | 学びと PBT を対象リポジトリに残すかの設定を読む。`setup.sh` と `save.sh` が使う | — |
| `pbt/` | PBT の手順（`guide.md`）、テストを書かせる依頼文のひな形、sbt のクラスの場所の変換。`log.md` は使う・使わないの判断と結果の記録（最初の判断のときに作られる） | プラグインの手順がここを直接読む |
| `merge_memory.py` | `project.md` を 3 つの版で比べて取り込む。`setup.sh` と `save.sh` が呼ぶ | — |
| `.base/` | ワークツリーごとの、始めたときの `project.md`（起点） | — |
| `pending/` | 自動で取り込めなかった学び。無ければフォルダは空か、まだ無い | `save.sh --retry` |
| `.history/` | `save.sh` が書き戻す前の控え、消したワークツリーの `project.md`、そのときの出力（`save.log`） | — |

控えに入れないもの: `aidlc/repos.json`（作業ごとに対象の worktree を登録し直す）、
`aidlc/spaces/default/intents/`（作業記録）、`aidlc.settings.local.json`（確認の切り替え）。

### プラグイン personal の中身

| ファイル | 差し込み先 | 中身 |
|---|---|---|
| `sensors/aidlc-scalafmt.md`、`tools/aidlc-sensor-scalafmt.ts` | Code Generation、Build and Test | 書いた Scala / sbt を sbt-scalafmt で確かめる（advisory） |
| `contributions/inception/requirements-analysis.md` | Step 6 の後、Step 10 の後 | 質問を rikai 2_design のウィザードで見せる（答えはチャットで確かめてから記録）。3_learn へ寄り道。6_share は頼まれたときだけ |
| `contributions/construction/functional-design.md` | Step 2 の後 | 同上 |
| 同上 | Step 5 の前 | PBT を使うかを決め、使わない理由も見せる。性質を自然言語で書いて人に確認する。6_share は頼まれたときだけ |
| `contributions/construction/code-generation.md` | Step 3 の前（計画の承認の前） | 機能設計を飛ばした作業では、ここで PBT の判断と性質の確認をする。計画を rikai 1_plan の PFD で見せる。3_learn へ寄り道 |
| 同上 | Step 4 の前（計画の承認の後） | 確認済みの性質を、実装を見られない AI（ツールなしの `claude -p`）がテストにする |
| 同上 | Step 4 の後（まとめと AI-DLC のレビューの前） | PBT をリポジトリの外から流し、わざと壊した版で失敗するかも見る。残す設定なら、対象リポジトリにテストを足す。そのあと、計画を知らないエージェント 1 人の独立レビュー。不要なコード、コメント、代替値、テスト、頼まれていない変更を見て、確かめた指摘だけ直す（直しは最大 2 回） |
| `contributions/construction/build-and-test.md` | Step 11 の前 | 4_review と 5_followup を案内する（どちらも人が打つコマンド）。残す設定なら、コミットするものも案内する |

`pbt/` の手順だけを直すときは、版を上げたり `setup.sh` を流したりしなくてよい（次に使うときに読まれる）。

プラグインを直すときは `plugins/personal/` を直し、`.aidlc-plugin/plugin.json` の `version` を上げてから
`setup.sh` を流す（Claude Code はプラグインを版ごとにコピーして読むため）。

## 学びと PBT を対象リポジトリに残す設定

既定では、どちらも対象リポジトリに残さない。残したいときは、対象リポジトリの中で次を流す。

```bash
git config aidlc-personal.keepLearnings true   # 学び（project.md）とコード知識（codekb）
git config aidlc-personal.keepPbt true         # PBT のテストと、判断・結果の記録
```

- 対象リポジトリの**全ワークツリー**に効く。設定はコミットされないので、PC ごとに入れる。
  `--global` を付けると、すべての対象リポジトリの既定になる（リポジトリごとの設定が優先）。
- これから作るワークツリーには、そのまま効く。もうあるワークツリーでは、外のターミナルで `setup.sh` を流し直す。
- 今の値は `check.py <ワークツリー>` で見られる。戻すときは `git config --unset aidlc-personal.keepLearnings` のようにする。

| 設定 | 残さない（既定） | 残す |
|---|---|---|
| `keepLearnings` | `~/aidlc-personal/space/` に控え、ワークツリーごとに出し入れする | `aidlc/spaces/default/` の `memory/project.md` と `codekb/` が git に見える。リポジトリの版が正本になり、控えとは出し入れしない |
| `keepPbt` | テストは作業の終わりに消す。記録は `~/aidlc-personal/pbt/log.md` | テストを対象リポジトリのテストに足す（ScalaCheck の依存が要る）。記録は `aidlc/spaces/default/pbt/log.md` |

残すときに気をつけること:

- **コミットと push は人がする。** しないままワークツリーを消すと、リポジトリには残らない。`save.sh` が写しを
  `.history/<日時>/` に取り、次の `setup.sh` が知らせる。
- 初めて `keepLearnings` を有効にしたワークツリーには、今までの控えが出発点として入る。控えはすべての対象リポジトリで
  共通なので、**ほかのリポジトリの学びが混ざっていないか、コミットの前に見る**。
- 学びをコミットしたあとで設定を戻しても、コミット済みのものは残る。やめるなら `git rm --cached` で外す。

## 新しいワークツリーで始める

Orca のセットアップスクリプトに入れてあるので、対象リポジトリのワークツリーを作るだけでよい。
手で流すときは外のターミナルで `~/aidlc-personal/setup.sh <ワークツリーの絶対パス>`。
AI-DLC は `.claude/tools/` への書き込みを Claude Code に許さないので、Claude Code の中では流さない。

1. ワークツリーを作る（`setup.sh` が流れる）
2. 起動した Claude Code で `/aidlc refactor <作業の説明>` のように始める。対象リポジトリの worktree は最初に登録する

## ワークツリーを消すとき

Orca のアーカイブスクリプトに入れてあるので、アプリから消しても、`orca worktree rm --run-hooks` で
消しても `save.sh` が流れ、学びとコード知識が控えに書き戻される（CLI で `--run-hooks` を付けないと流れない）。
出力は `.history/<日時>/save.log` に残る。

### 学び（project.md）の取り込み方

始めたときの版（起点）、消すときの版、いまの控えの 3 つを、学びの ID（`cid`）ごとに比べる。

| 起点と比べた変化 | 処理 |
|---|---|
| どちらかで追加 | 残す |
| 片方だけで変更・削除 | その変更を採る |
| 両方で別々に変わった | AI（`claude -p`、ツールなし、1 回あたり最大 120 秒）でマージする |

見出しなど学び以外の行が両方で変わったときは、先に git の 3 方向マージで合わせ、同じ場所が衝突したら AI に頼む。

次のときは控えを変えず、`pending/` に残す。次の `setup.sh` が知らせるので、`save.sh --retry` でもう一度マージする。

- AI が失敗した、時間切れになった、返事から学びや見出しが消えていた
- 学びが 3 件以上まとめて消えている（ファイルが初期化された疑い）。`--retry` でも取り込まないので、
  中身を見て手で直し、`pending/` の中のフォルダを消す
- 起点の記録が無く、同じ学びの内容が食い違っている

コード知識（codekb）は比べずに上書きする。並行して同じファイルを直したときは、`.history/` の前の控えから戻す。

## AI-DLC を更新するとき

1. `aidlc update` で新しい版を入れる
2. 各ワークツリーで `aidlc config --force` を流し、`setup.sh` を流す
   （プラグインの差し込みは `aidlc engine plugin sync` が新しい版の段階の定義に当て直す。
   差し込み先の Step の番号が変わっていたら、`plugins/personal/contributions/` の anchor を直す）

## Orca の設定（対象リポジトリの設定。CLI の `orca repo set` では変えられない）

- セットアップスクリプト: `~/aidlc-personal/setup.sh`
- エージェントの起動: 「セットアップを待つ」（`wait-for-setup`）
- アーカイブスクリプト: `~/aidlc-personal/save.sh`
- コマンドの出どころ: 「ローカルのみ」（`local-only`）。リポジトリの `orca.yaml` は対象リポジトリにコミットが要り、チームに見えるので使わない
