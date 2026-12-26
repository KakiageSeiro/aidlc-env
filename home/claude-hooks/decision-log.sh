#!/bin/bash
# 設計判断の回答を、ワークツリーの外（rikai の記録の置き場）に自動で控える。
# 決定の記録（rikai の decisions）はモデルが手順を守ったときにしか残らないため、
# 回答そのものをフックで必ず残し、あとで棚卸しと判断軸の抽出に使う。
#
#   decision-log.sh askuser     PostToolUse（AskUserQuestion）: 質問と回答を JSONL に追記する
#   decision-log.sh rikai-sync  Stop: rikai の画面の回答（キャッシュ）を控えに写す
#
# 置き場: ${XDG_DATA_HOME:-~/.local/share}/rikai/<プロジェクト>/answers/
#   プロジェクト名は rikai と同じ決め方（ワークツリーでも元のリポジトリ名）。
#   git の外では作業フォルダの名前を使う。
# 失敗しても会話を止めない（常に終了コード 0）。
set -u

mode="${1:-}"
input="$(cat)"
root="${XDG_DATA_HOME:-$HOME/.local/share}/rikai"
cache_root="${XDG_CACHE_HOME:-$HOME/.cache}/rikai"

project_of() {
  local dir="$1" common
  common="$(cd "$dir" 2>/dev/null && git rev-parse --path-format=absolute --git-common-dir 2>/dev/null)"
  if [ -n "$common" ]; then
    basename "$(dirname "$common")"
  else
    basename "$dir"
  fi
}

askuser() {
  local cwd project dir
  cwd="$(printf '%s' "$input" | jq -r '.cwd // empty')"
  [ -n "$cwd" ] || cwd="$PWD"
  project="$(project_of "$cwd")"
  dir="$root/$project/answers"
  mkdir -p "$dir"
  branch="$(cd "$cwd" 2>/dev/null && git branch --show-current 2>/dev/null)"
  printf '%s' "$input" | jq -c \
    --arg ts "$(date '+%Y-%m-%dT%H:%M:%S%z')" \
    --arg project "$project" \
    --arg branch "$branch" \
    '{ts: $ts, project: $project, branch: $branch, cwd: .cwd,
      session_id: .session_id, transcript_path: .transcript_path,
      tool_input: .tool_input, tool_response: .tool_response}' \
    >> "$dir/askuser-$(date +%Y-%m).jsonl"
}

# rikai の画面は回答をキャッシュ（~/.cache/rikai/<プロジェクト>/ui/*.answer.json）に書く。
# キャッシュは消えうるので、回答と、その元の画面データ（質問）を控えに写す。
rikai_sync() {
  [ -d "$cache_root" ] || return 0
  local ans base proj dest data
  for ans in "$cache_root"/*/ui/*.answer.json; do
    [ -f "$ans" ] || continue
    proj="$(basename "$(dirname "$(dirname "$ans")")")"
    dest="$root/$proj/answers/ui"
    base="$(basename "$ans")"
    if [ ! -f "$dest/$base" ] || [ "$ans" -nt "$dest/$base" ]; then
      mkdir -p "$dest"
      cp -p "$ans" "$dest/$base"
      data="${ans%.answer.json}.json"
      if [ -f "$data" ]; then
        cp -p "$data" "$dest/$(basename "$data")"
      fi
    fi
  done
}

case "$mode" in
  askuser) askuser 2>/dev/null ;;
  rikai-sync) rikai_sync 2>/dev/null ;;
esac
exit 0
