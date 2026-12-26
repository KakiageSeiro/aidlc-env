---
id: scalafmt
kind: deterministic
command: bun {{HARNESS_DIR}}/tools/aidlc-sensor-scalafmt.ts
default_severity: advisory
description: Runs the repository's own sbt-scalafmt (sbt scalafmtCheckRepo) and fails when it reports the edited Scala or sbt file; fires on Scala and sbt code writes
category: code-quality
matches: "**/*.{scala,sbt}"
input_schema:
  file_path: string
output_schema:
  pass: boolean
  violations:
    - file: string
      line: number
      rule: string
      message: string
timeout_seconds: 180
---

# scalafmt sensor

書き込まれた Scala / sbt のファイルが、そのリポジトリの `.scalafmt.conf` どおりの書式かを
リポジトリ自身の sbt-scalafmt で確かめる。CI の lint（scalafmt の check）と同じ判定を、
push の前に返すためのもの。scalafmt の CLI は要らない（版は sbt-scalafmt が `.scalafmt.conf`
の `version` に合わせて取ってくる）。

- 対象のビルド: ファイルから上へたどって最初に見つかる、`build.sbt` と
  `project/build.properties` の両方がある場所。そこに `.scalafmt.conf` が無ければ、
  確かめずに合格にする。
- 流すもの: その場所で `sbt --batch --no-colors scalafmtCheckRepo`（`CI=true`）。
  sbt-scalafmt にはファイル 1 つだけを確かめるタスクが無いので、リポジトリ全体を確かめ、
  出力のうち `scalafmt:` を含み、書き込まれたファイルの絶対パスを含む行があれば不合格にする。
  ほかのファイルだけが指摘されたときは合格にする（そのファイルが書き込まれたときに指摘される）。
- sbt の場所: 環境変数 `AIDLC_SBT_BIN`、無ければ PATH の `sbt`。見つからないときは
  exit 127（tool-unavailable）で、合格扱いになる。sbt がファイルを名指しせずに失敗したときは
  exit 1（could-not-run）。
- 所要時間: 中規模のリポジトリ（sbt 1.13）で 1 回およそ 11 秒（sbt の起動込み）。
- scalafix は対象外（semanticdb が要り、コンパイルを伴うため）。

## Failure mode

書式がずれていると `SENSOR_FAILED` になり、sbt-scalafmt の指摘行が
`<record>/.aidlc-engine/sensors/<stage-slug>/scalafmt-<fire-id>.md` に残る。
