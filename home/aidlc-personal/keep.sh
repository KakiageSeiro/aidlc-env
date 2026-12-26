# setup.sh と save.sh が読み込む。学びと PBT を対象リポジトリに残すかの設定。
#
#   git config aidlc-personal.keepLearnings true   学びとコード知識を残す
#   git config aidlc-personal.keepPbt true         PBT のテストと記録を残す
#
# 既定はどちらも false（残さない）。対象リポジトリの全ワークツリーに効き、コミットされない。
# --global を付けると、すべての対象リポジトリの既定になる。

SPACE="aidlc/spaces/default"
PROJECT="$SPACE/memory/project.md"

keep_setting() {
  local value rc=0
  value="$(git config --type=bool --get "aidlc-personal.$1")" || rc=$?
  case "$rc" in
    0) echo "$value" ;;
    1) echo false ;;
    *) echo "aidlc-personal.$1 には true か false を入れてください" >&2; return 1 ;;
  esac
}

is_tracked() { [ -n "$(git ls-files -- "$1")" ]; }

# aidlc/ を隠す行。残すものだけを git に見せる（親を除外すると中を戻せないので、1 段ずつ開ける）
aidlc_excludes() {
  if [ "$KEEP_LEARNINGS" = false ] && [ "$KEEP_PBT" = false ]; then
    echo '/aidlc/'
    return
  fi
  printf '%s\n' '/aidlc/*' '!/aidlc/spaces/' '/aidlc/spaces/*' "!/$SPACE/" "/$SPACE/*"
  if [ "$KEEP_LEARNINGS" = true ]; then
    printf '%s\n' "!/$SPACE/memory/" "/$SPACE/memory/*" "!/$PROJECT" "!/$SPACE/codekb/"
  fi
  if [ "$KEEP_PBT" = true ]; then
    echo "!/$SPACE/pbt/"
  fi
}

KEEP_LEARNINGS="$(keep_setting keepLearnings)"
KEEP_PBT="$(keep_setting keepPbt)"
