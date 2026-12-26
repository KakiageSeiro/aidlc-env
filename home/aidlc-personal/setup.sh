#!/usr/bin/env bash
# 対象リポジトリのワークツリーに、自分用の AI-DLC を入れて控えを戻す。
#
#   ~/aidlc-personal/setup.sh [<ワークツリーの絶対パス>]
#
# 引数が無いときは ORCA_WORKTREE_PATH（Orca のセットアップスクリプトから呼んだとき）、
# それも無ければ今いるディレクトリを使う。何度流しても同じ結果になる。
#
# 自作の拡張（scalafmt のチェック、rikai の差し込み）は AI-DLC のプラグイン
# plugins/personal として入れる。段階の定義を直接は書き換えない。
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
WT="${1:-${ORCA_WORKTREE_PATH:-$PWD}}"
cd "$WT"

PLUGIN_SRC="$HERE/plugins/personal"
PLUGIN_DIST="$PLUGIN_SRC/dist/claude"

say() { printf '==> [aidlc-personal] %s\n' "$*"; }

if [ ! -d .git ] && [ ! -f .git ]; then
  echo "git のワークツリーではありません: $WT" >&2
  exit 1
fi
. "$HERE/keep.sh"

# 1. AI-DLC を入れる（入っていれば飛ばす）
if [ -f .claude/tools/data/aidlc-manifest.json ]; then
  say "AI-DLC はもう入っています"
  FRESH=""
else
  say "AI-DLC を入れます"
  aidlc config --harness claude --mcp none --yes
  FRESH="--fresh"
fi

# 2. AI-DLC のファイルを git から隠す（チームに見せないため .gitignore ではなく info/exclude に書く。
#    info/exclude は同じリポジトリの全ワークツリーで共通）
EXCLUDE="$(git rev-parse --git-path info/exclude)"
mkdir -p "$(dirname "$EXCLUDE")"
hide() { grep -qxF -- "$1" "$EXCLUDE" 2>/dev/null || printf '%s\n' "$1" >> "$EXCLUDE"; }
[ ! -s "$EXCLUDE" ] || [ -z "$(tail -c 1 "$EXCLUDE")" ] || echo >> "$EXCLUDE"
hide '# AI-DLC（個人導入）'
for p in '/.claude/**/aidlc*' /.claude/CLAUDE.md /.claude/settings.local.json \
  /.claude/settings.local.json.example /.claude/hooks/review-freeze-command.ts \
  /.claude/hooks/runtime-integrity.ts /.claude/hooks/system-install.ts /.claude/tools/data/ \
  /.gitattributes /aidlc.settings.json /aidlc.settings.local.json /repos.local.json \
  /.aidlc/ /OUTCOMES.md; do
  hide "$p"
done
#    aidlc/ の行は、残す設定（keep.sh）に合わせて毎回作り直す
OTHERS="$(grep -vE '^!?/aidlc/' "$EXCLUDE" || true)"
{ printf '%s\n' "$OTHERS"; aidlc_excludes; } > "$EXCLUDE"
say "対象リポジトリに残す設定: 学び=$KEEP_LEARNINGS PBT=$KEEP_PBT"
#    AI-DLC が書き換えるファイルは、リポジトリにあれば変更を隠し、無ければ除外する
for f in .claude/settings.json .gitignore; do
  if git ls-files --error-unmatch "$f" >/dev/null 2>&1; then
    git update-index --skip-worktree "$f"
  else
    hide "/$f"
  fi
done

# 3. 自作のプラグインを、このワークツリーだけに入れる（Claude Code の local スコープ）
say "自作のプラグイン（personal）を入れます"
aidlc engine plugin validate "$PLUGIN_SRC" >/dev/null
aidlc engine plugin build claude "$PLUGIN_DIST" --plugin-root "$PLUGIN_SRC" >/dev/null
# どれも入力を待たせない（</dev/null）。止まったときに理由が見えるよう、出力は捨てない
if ! claude plugin marketplace list --json </dev/null | jq -e 'any(.[]; .name == "personal")' >/dev/null; then
  claude plugin marketplace add "$PLUGIN_DIST" </dev/null
fi
claude plugin marketplace update personal </dev/null || true
claude plugin install personal@personal --scope local </dev/null \
  || claude plugin update personal@personal --scope local </dev/null \
  || say "プラグインを入れられませんでした。上の出力を確かめてください"

# 4. プラグインを合成する（段階の定義へ差し込み、段階の定義を作り直す）
aidlc engine plugin sync

# 5. 学びとコード知識を戻す
#    学びは、戻した時点の版を起点として .base/ に記録する（save.sh が比べるのに使う）。
#    流し直したときは、このワークツリーで増えた学びを先に控えへ取り込んでから戻す。
#    対象リポジトリに残すとき（または、もうコミットされているとき）は、リポジトリの版が正本なので、
#    控えで上書きしない。まだ何もコミットされていない最初の 1 回だけ、控えを出発点として入れる。
mkdir -p "$SPACE/memory" "$SPACE/codekb" "$HERE/space/codekb"
if is_tracked "$PROJECT" || { [ "$KEEP_LEARNINGS" = true ] && [ -z "$FRESH" ]; }; then
  /usr/bin/python3 "$HERE/merge_memory.py" record-base "$WT"
  say "学びは、対象リポジトリの project.md をそのまま使います"
else
  /usr/bin/python3 "$HERE/merge_memory.py" restore "$WT" $FRESH \
    || say "project.md を戻せませんでした。上の出力を確かめてください"
  [ "$KEEP_LEARNINGS" = false ] \
    || say "注意: 控えにはほかの対象リポジトリの学びも入っています。コミットする前に中身を確かめてください"
fi
if is_tracked "$SPACE/codekb" || { [ "$KEEP_LEARNINGS" = true ] && [ -z "$FRESH" ]; }; then
  say "コード知識は、対象リポジトリのものをそのまま使います"
else
  cp -R "$HERE/space/codekb/." "$SPACE/codekb/"
  say "コード知識を戻しました"
fi
if [ "$KEEP_LEARNINGS" = false ] && { is_tracked "$PROJECT" || is_tracked "$SPACE/codekb"; }; then
  say "注意: 残さない設定ですが、学びがコミットされています。やめるなら git rm --cached で外してください"
fi
/usr/bin/python3 "$HERE/merge_memory.py" pending || true
for f in "$HERE"/.history/*/NOT_COMMITTED; do
  [ -f "$f" ] || continue
  say "注意: コミットか push をしないまま消したワークツリーの記録があります: $(dirname "$f")（取り込んだら NOT_COMMITTED を消す）"
done

# 6. 点検（警告は止めない。info/exclude が作業記録を隠す警告は意図どおり）
say "aidlc engine plugin list"
aidlc engine plugin list || true
say "aidlc doctor"
aidlc doctor || say "doctor が指摘を出しました。上の出力を確かめてください"

# 7. git から見えていないことを確かめる（残す設定にしたものは出てよい）
if [ "$KEEP_LEARNINGS" = true ] || [ "$KEEP_PBT" = true ]; then
  if [ -n "$(git status --short -uall -- "$SPACE")" ]; then
    say "コミットの対象になる学びと PBT の記録:"
    git status --short -uall -- "$SPACE"
  fi
fi
if [ -n "$(git status --short -uall -- . ":(exclude)$SPACE")" ]; then
  say "注意: git status に出ているファイルがあります"
  git status --short -uall -- . ":(exclude)$SPACE"
else
  say "git status に、隠すべきファイルは出ていません。完了しました"
fi
