#!/bin/bash
set -eu
input=$(cat)
cmd=$(echo "$input" | jq -r '.tool_input.command // empty')
[ -z "$cmd" ] && exit 0

# 1. Reject command chaining: && or ;
#    Strip quoted strings to avoid false positives
stripped=$(echo "$cmd" | sed "s/'[^']*'//g" | sed 's/"[^"]*"//g')
if echo "$stripped" | grep -qE '&&|;'; then
  echo "BLOCKED: コマンド連結(&&, ;)は禁止。1コマンドずつ実行してください。" >&2
  exit 2
fi

# 2. Reject git -C
if echo "$cmd" | grep -qE '^\s*git\s+-C\b'; then
  echo "BLOCKED: git -C は禁止。cd で移動してから実行してください。" >&2
  exit 2
fi

# 3. Reject gh api with write methods (-X / --method)
if echo "$cmd" | grep -qE '^\s*gh\s+api\b' && echo "$cmd" | grep -qE '(-X|--method)\s'; then
  echo "BLOCKED: gh api の書き込みメソッド(-X/--method)は禁止。read(GET)のみ許可されています。" >&2
  exit 2
fi

# 3b. gh api はフィールド指定があると -X なしでも POST になる (graphql は 3c で判定)
if echo "$cmd" | grep -qE '^\s*gh\s+api\b' \
  && ! echo "$cmd" | grep -qE '^\s*gh\s+api\s+graphql\b' \
  && echo "$cmd" | grep -qE '(^|\s)(-f|-F|--field|--raw-field|--input)(\s|=)'; then
  echo "BLOCKED: gh api のフィールド指定(-f/-F/--field/--raw-field/--input)は -X なしでも POST になるため禁止。read(GET)のみ許可されています。" >&2
  exit 2
fi

# 3c. gh api graphql の mutation は書き込み (query は許可)
if echo "$cmd" | grep -qE '^\s*gh\s+api\s+graphql\b' && echo "$cmd" | grep -qE '\bmutation\b'; then
  echo "BLOCKED: gh api graphql の mutation は禁止。query(read)のみ許可されています。" >&2
  exit 2
fi

exit 0
