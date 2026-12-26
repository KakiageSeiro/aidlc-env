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
# 対象リポジトリに残す設定（keep.sh）のものは、リポジトリが正本なので控えに取り込まない。
# 写しを .history/<日時>/ に取り、コミットか push が済んでいなければ、次の setup.sh で知らせる。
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
# 設定の値が不正でも、学びを失わないように止めず、既定（控えに取る）で進む
. "$HERE/keep.sh" || true
KEEP_LEARNINGS="${KEEP_LEARNINGS:-false}"
KEEP_PBT="${KEEP_PBT:-false}"

STAMP="$(date +%Y%m%d-%H%M%S)-$$"
HIST="$HERE/.history/$STAMP"
mkdir -p "$HIST"
# アプリから消すと出力を見る間もなくターミナルが閉じるので、出力を控えにも残す
exec > >(tee -a "$HIST/save.log") 2>&1
say "書き戻します: $WT"
mkdir -p "$HERE/space/codekb"
cp -R "$HERE/space" "$HIST/"
say "書き戻す前の控えを $HIST に残しました"

KEPT=""  # 対象リポジトリに残すもの

# 学び
if [ -f "$PROJECT" ]; then
  cp "$PROJECT" "$HIST/worktree-project.md"
fi
if [ "$KEEP_LEARNINGS" = true ] || is_tracked "$PROJECT"; then
  KEPT="$KEPT $PROJECT"
elif [ -f "$PROJECT" ]; then
  /usr/bin/python3 "$HERE/merge_memory.py" save "$WT" \
    || say "学びを取り込めませんでした。ワークツリーの版は $HIST/worktree-project.md にあります"
fi

# コード知識（ワークツリーにあるものを上書き。控えにだけあるものは残す）
if [ "$KEEP_LEARNINGS" = true ] || is_tracked "$SPACE/codekb"; then
  KEPT="$KEPT $SPACE/codekb"
  if [ -d "$SPACE/codekb" ]; then cp -R "$SPACE/codekb" "$HIST/worktree-codekb"; fi
elif [ -d "$SPACE/codekb" ]; then
  cp -R "$SPACE/codekb/." "$HERE/space/codekb/"
fi

# PBT の記録（残さないときは ~/aidlc-personal/pbt/log.md にあるので、することは無い）
if [ "$KEEP_PBT" = true ] || is_tracked "$SPACE/pbt"; then
  KEPT="$KEPT $SPACE/pbt"
  if [ -d "$SPACE/pbt" ]; then cp -R "$SPACE/pbt" "$HIST/worktree-pbt"; fi
fi

# 残すものが、コミットと push まで済んでいるか
if [ -n "$KEPT" ]; then
  LEFT="$(git status --short -uall -- $KEPT)"
  if [ -n "$(git remote)" ]; then
    LEFT="$LEFT$(git log --format='%nまだ push していない: %h %s' HEAD --not --remotes -- $KEPT)"
  fi
  if [ -n "$LEFT" ]; then
    printf '%s\n%s\n' "$WT" "$LEFT" > "$HIST/NOT_COMMITTED"
    say "注意: コミットか push が済んでいない学びか PBT の記録があります。写しは $HIST にあります"
    printf '%s\n' "$LEFT"
  else
    say "対象リポジトリに残すものは、すべて push 済みです"
  fi
fi

CHANGES="$(diff -r "$HIST/space" "$HERE/space" || true)"
if [ -n "$CHANGES" ]; then
  say "書き戻しました。前の控えとの違い:"
  printf '%s\n' "$CHANGES"
else
  say "書き戻しました。前の控えと違いはありません"
fi
