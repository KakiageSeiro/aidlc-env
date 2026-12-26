# aidlc-env

AI-DLC（[awslabs/aidlc-workflows](https://github.com/awslabs/aidlc-workflows)）を個人で使うための環境一式。
対象リポジトリには何もコミットせず、Orca のワークツリーごとに AI-DLC と自作プラグインを入れる。

## 入れ方

このリポジトリを、動かさない場所に clone し、Claude Code に次の 1 行を貼る。

> `<clone した場所>/PROMPT.md` を読み、「AI への指示」のとおりに環境を作ってください。

## 中身

| 置き場所 | 中身 |
|---|---|
| `PROMPT.md` | 環境を作る手順（AI への指示） |
| `install.py` | `home/` へのリンクを張り、プラグインとフックを入れる。`--apply` を付けるまで何も変えない |
| `check.py` | 環境がそろったかを ○ × で出す |
| `versions.json` | 確かめた版 |
| `home/aidlc-personal/` | `~/aidlc-personal` のリンク先。くわしくは[中の README](home/aidlc-personal/README.md) |
| `home/claude-hooks/` | `~/.claude/hooks/` に置くフックのリンク先 |

## 学びと PBT を残すか

既定では、学びも PBT も対象リポジトリに残さない。`git config aidlc-personal.keepLearnings true` と
`git config aidlc-personal.keepPbt true` で、対象リポジトリごとに残すように変えられる。
くわしくは[中の README](home/aidlc-personal/README.md#学びと-pbt-を対象リポジトリに残す設定)。

## 直すとき

`~/aidlc-personal` と自作のフックは、このリポジトリへのシンボリックリンク。ファイルを直すと、すぐ動作に反映される。

- ブランチを切り替えると、動作もそのブランチの版に変わる。
- このフォルダを動かすとリンクが切れる。
- 学び、コード知識、履歴は `home/aidlc-personal/` の中にたまるが、`.gitignore` で外している。
  `git clean -x` を流すと消えるので、流さない。別の PC には引き継がれない。
