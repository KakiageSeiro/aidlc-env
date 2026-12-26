---
target: build-and-test
plugin: personal
adds:
  sensors:
    - scalafmt
fragments:
  - anchor: before-step:11
    order: 100
  - anchor: in:Sensors
    order: 100
---

## fragment: before-step:11

### Step 10a (personal): 変更を理解する手順の案内（rikai 4_review / 5_followup）

完了の案内（Step 11）の前に、次の 2 つを人に一度だけ案内する。どちらも人が自分で打つコマンドで、
こちらから呼ぶことはできない（rikai の取り決め）。案内するだけで、待たずに Step 11 に進む。

- **4_review（変更を読む順にたどるレビュー）**: 変更がコミット済みなら、
  `/rikai:rikai_wo_akiramenai_4_review <base>..<head>` で、変更を「入口 → ドメイン」の読む順にたどれる。
  未コミットなら、コミットしてから使えることを伝える（コミットは人の許可を得てから行う）。
  - コードが別リポジトリ（`aidlc/repos.json` に登録した worktree）にあるときは、4_review を流す前に
    そのリポジトリの worktree へ `cd` する。rikai はいるディレクトリのリポジトリを解析するため。
    そのリポジトリで `rikai init` がまだなら、先に流す（起点はローカルの git 参照で、push されない）。
- **5_followup（溜まった理解の負債を返す）**: 一区切りついたら `/rikai:rikai_wo_akiramenai_5_followup` を使えることを伝える。

### Step 10b (personal): 対象リポジトリに残すものの案内

AI-DLC のプロジェクトのルートで `git config --type=bool --get aidlc-personal.keepLearnings` と
`git config --type=bool --get aidlc-personal.keepPbt` を流す。どちらも `true` でなければ、何も言わずに Step 11 に進む。

`true` のものがあれば、`git status --short -uall -- aidlc/spaces/default` の結果を見せ、コミットと push をしないまま
ワークツリーを消すと、リポジトリには残らないことを伝える。コミットは人の許可を得てから行う。
学びとコード知識には、ほかのリポジトリの情報が混ざっていないかを、コミットの前に人に見てもらう。

## fragment: in:Sensors

`scalafmt`（personal プラグイン）は、ここで書く Scala / sbt のテストコードも、そのリポジトリの
`.scalafmt.conf` どおりの書式かを確かめる。
