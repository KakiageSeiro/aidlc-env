---
target: requirements-analysis
plugin: personal
fragments:
  - anchor: after-step:6
    order: 100
  - anchor: after-step:10
    order: 100
---

## fragment: after-step:6

### Step 6a (personal): 質問をウィザードで一問ずつ見せる（rikai 2_design）

質問ファイルを書き終えたら、stage-protocol の質問の流れに入る前に、`rikai:rikai_wo_akiramenai_2_design`
スキルの進め方で、質問ファイルの質問をブラウザのウィザード（一画面一問、比較表・推奨・その他・補足メモ付き）で見せる。

- 聞くのは、質問ファイルに書いた質問だけ。前提が他の質問の答えに依存する質問は、次のラウンドに回す。
  コードや設定を読めば分かる事実は聞かない。
- rikai の画面データは、`rikai ui-data` が示す置き場所（プロジェクトの外の rikai のキャッシュ）に書いてよい。この手順がその置き場所を名指ししている。
- ウィザードで人が「先に学びたい」を選んだら、`rikai:rikai_wo_akiramenai_3_learn` で学んでから、その問いに戻る。
- ウィザードの答えは、ブラウザから届く。チャットでの人の返事ではないので、そのまま記録しない。
  受け取ったら、問いごとに選ばれた選択肢と補足メモをチャットで一覧にして見せ、
  「この内容で記録してよいか」を人に確かめる。人がチャットで確かめたら、その返事を答えとして、
  stage-protocol の流れどおり質問ファイルの `[Answer]:` に書き、記録のコマンドで記録する。
  人が直したい点を言ったら、直してから記録する。
- 人が「ウィザードは要らない」と言ったら、この手順を飛ばして stage-protocol の質問の流れで聞く。
- `rikai ui` が動かない（scala-cli が無い、画面が開かない、時間切れなど）ときは、理由を一行伝えて、
  stage-protocol の質問の流れで聞く。直そうとして待たせない。

## fragment: after-step:10

### Step 10a (personal): 他の人と見る（rikai 6_share）

要件を書き終えたあと、人が他の人と見ながら議論したいと言ったときだけ、`rikai:rikai_wo_akiramenai_6_share`
で要件を 1 枚の HTML にまとめる。こちらから毎回は勧めない。完了の案内（Step 12）で、使えることを一行だけ添える。
