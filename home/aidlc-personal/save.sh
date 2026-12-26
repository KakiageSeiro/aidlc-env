#!/usr/bin/env bash
# ワークツリーを消す前に、AI-DLC の学びとコード知識を控えに書き戻す。
#
#   ~/aidlc-personal/save.sh [<ワークツリーの絶対パス>]
#   ~/aidlc-personal/save.sh --retry    保留（pending/）になった学びをもう一度マージする
#
# 引数が無いときは ORCA_WORKTREE_PATH（Orca のアーカイブスクリプトから呼んだとき）、
# それも無ければ今いるディレクトリを使う。AI-DLC が入っていないワークツリーでは何もしない。
# 書き戻す前の控えは .history/<日時>/ に、出力は .history/<日時>/save.log に残す。
#
# 学び（project.md）は、始めたときの版・いまの版・控えの 3 つを比べて取り込む（merge_memory.py）。
# 両方で別々に変わったものだけを AI でマージし、決められなければ控えを変えずに pending/ に残す。
#
# 自作のプラグイン（scalafmt、rikai の差し込み）の正本は plugins/personal にあるので、
# ワークツリーから書き戻さない。直すときは plugins/personal を直して setup.sh を流す。
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
if [ "${1:-}" = "--retry" ]; then
  exec /usr/bin/python3 "$HERE/merge_memory.py" retry
fi
WT="${1:-${ORCA_WORKTREE_PATH:-$PWD}}"
cd "$WT"

say() { printf '==> [aidlc-personal] %s\n' "$*"; }

if [ ! -f .claude/tools/data/aidlc-manifest.json ]; then
  say "AI-DLC が入っていないので何もしません: $WT"
  exit 0
fi

STAMP="$(date +%Y%m%d-%H%M%S)-$$"
HIST="$HERE/.history/$STAMP"
mkdir -p "$HIST"
# アプリから消すと出力を見る間もなくターミナルが閉じるので、出力を控えにも残す
exec > >(tee -a "$HIST/save.log") 2>&1
say "書き戻します: $WT"
mkdir -p "$HERE/space/codekb"
cp -R "$HERE/space" "$HIST/"
say "書き戻す前の控えを $HIST に残しました"

SPACE="aidlc/spaces/default"

# 学び
if [ -f "$SPACE/memory/project.md" ]; then
  cp "$SPACE/memory/project.md" "$HIST/worktree-project.md"
  /usr/bin/python3 "$HERE/merge_memory.py" save "$WT" \
    || say "学びを取り込めませんでした。ワークツリーの版は $HIST/worktree-project.md にあります"
fi

# コード知識（ワークツリーにあるものを上書き。控えにだけあるものは残す）
if [ -d "$SPACE/codekb" ]; then
  cp -R "$SPACE/codekb/." "$HERE/space/codekb/"
fi

CHANGES="$(diff -r "$HIST/space" "$HERE/space" || true)"
if [ -n "$CHANGES" ]; then
  say "書き戻しました。前の控えとの違い:"
  printf '%s\n' "$CHANGES"
else
  say "書き戻しました。前の控えと違いはありません"
fi
