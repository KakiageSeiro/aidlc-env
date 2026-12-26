#!/usr/bin/env python3
"""このリポジトリの中身を、自分のホームから使えるようにする。

  python3 install.py            何をするかを見せるだけ（何も変えない）
  python3 install.py --apply    実際に入れる

- 何度流しても同じ結果になる。入っているものは飛ばす。
- ~/aidlc-personal と自作のフックは、このリポジトリへのシンボリックリンクにする。
- 同じ名前の別のものが 1 つでもあれば、何も変えずに止まる。
- ~/.claude/settings.json は控えを取ってから、足りない項目だけを足す。
- AI-DLC の本体、Orca、Claude Code、scala-cli は入れない（PROMPT.md の手順で入れる）。
"""
import json
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

KIT = Path(__file__).resolve().parent
HOME = Path.home()
CLAUDE = HOME / ".claude"
SETTINGS = CLAUDE / "settings.json"
RIKAI = HOME / ".local/src/rikai_wo_akiramenai_set"
VERSIONS = json.loads((KIT / "versions.json").read_text(encoding="utf-8"))
APPLY = "--apply" in sys.argv[1:]

# (フックの時点, matcher, 命令)
HOOKS = [
    ("PreToolUse", "Bash", "~/.claude/hooks/bash-guard.sh"),
    ("PostToolUse", "AskUserQuestion", "~/.claude/hooks/decision-log.sh askuser"),
    ("Stop", None, "~/.claude/hooks/decision-log.sh rikai-sync"),
    ("SessionStart", "compact", "~/.claude/hooks/compact-japanese-reminder.sh"),
]


def say(mark, msg):
    print(f"[{mark}] {msg}", flush=True)


def stop(msg):
    sys.exit("[中止] " + msg)


def run(*cmd, **kw):
    r = subprocess.run(cmd, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                       stderr=subprocess.STDOUT, universal_newlines=True, **kw)
    if r.returncode != 0:
        stop(f"失敗しました: {' '.join(map(str, cmd))}\n{r.stdout}")
    return r.stdout


def links():
    """(リポジトリの中の実物, リンクを置く場所) の一覧。"""
    yield KIT / "home/aidlc-personal", HOME / "aidlc-personal"
    for src in sorted((KIT / "home/claude-hooks").glob("*.sh")):
        yield src, CLAUDE / "hooks" / src.name


def linked(src, dst):
    return dst.is_symlink() and dst.resolve() == src.resolve()


def load_settings():
    if not SETTINGS.exists():
        return {}
    try:
        data = json.loads(SETTINGS.read_text(encoding="utf-8"))
    except ValueError as e:
        stop(f"{SETTINGS} を読めません: {e}")
    if not isinstance(data, dict):
        stop(f"{SETTINGS} の形が想定と違います")
    return data


def same_command(a, b):
    def norm(c):
        return c.replace("$HOME", str(HOME)).replace("~/", str(HOME) + "/").replace('"', "").strip()
    return norm(a) == norm(b)


def missing_hooks(settings):
    out = []
    for event, matcher, command in HOOKS:
        groups = settings.get("hooks", {}).get(event, [])
        if not any(g.get("matcher") == matcher and same_command(h.get("command", ""), command)
                   for g in groups for h in g.get("hooks", [])):
            out.append((event, matcher, command))
    return out


def installed_plugins():
    data = json.loads(run("claude", "plugin", "list", "--json"))
    return {p["id"]: p.get("version") for p in data}


def marketplaces():
    return {m["name"] for m in json.loads(run("claude", "plugin", "marketplace", "list", "--json"))}


def main():
    for tool in ("claude", "git", "jq"):
        if shutil.which(tool) is None:
            stop(f"{tool} が見つかりません。先に入れてください")

    # 先に全部を調べ、衝突があれば何も変えずに止まる
    todo, clash = [], []
    for src, dst in links():
        if linked(src, dst):
            continue
        if dst.exists() or dst.is_symlink():
            clash.append(dst)
        else:
            todo.append((src, dst))
    if clash:
        stop("同じ名前の別のものがあります。どうするかを決めてから流し直してください:\n"
             + "\n".join(f"  {p}" for p in clash))
    settings = load_settings()
    hooks = missing_hooks(settings)
    want = VERSIONS["rikai"]["commit"]
    if RIKAI.exists() and run("git", "rev-parse", "HEAD", cwd=RIKAI).strip() != want:
        stop(f"{RIKAI} が別の版です。{want} に合わせるかを決めてください")
    plugins, markets = installed_plugins(), marketplaces()
    for pid, key in (("rikai@rikai-wo-akiramenai", "rikai"), ("yomiyasu@yomiyasu", "yomiyasu")):
        if pid in plugins and plugins[pid] != VERSIONS[key]["version"]:
            stop(f"{pid} は {plugins[pid]} が入っています。{VERSIONS[key]['version']} に替えるかを決めてください")

    mark = "入れる" if APPLY else "予定"
    # 1. リンク
    for src, dst in todo:
        say(mark, f"リンク {dst} -> {src}")
        if APPLY:
            dst.parent.mkdir(parents=True, exist_ok=True)
            dst.symlink_to(src)
    if not todo:
        say("済み", "リンクはそろっています")

    # 2. rikai と yomiyasu。確認済みのコミットに固定する
    if "rikai@rikai-wo-akiramenai" in plugins:
        say("済み", "rikai")
    else:
        say(mark, f"rikai {VERSIONS['rikai']['version']}（{want[:10]}）を {RIKAI} に取得して登録")
        if APPLY:
            if not RIKAI.exists():
                RIKAI.parent.mkdir(parents=True, exist_ok=True)
                run("git", "clone", "--quiet", VERSIONS["rikai"]["repo"], str(RIKAI))
                run("git", "checkout", "--quiet", "--detach", want, cwd=RIKAI)
            if "rikai-wo-akiramenai" not in markets:
                run("claude", "plugin", "marketplace", "add", str(RIKAI))
            run("claude", "plugin", "install", "rikai@rikai-wo-akiramenai")
    if "yomiyasu@yomiyasu" in plugins:
        say("済み", "yomiyasu")
    else:
        y = VERSIONS["yomiyasu"]
        say(mark, f"yomiyasu {y['version']}（{y['commit'][:10]}）を登録")
        if APPLY:
            if "yomiyasu" not in markets:
                run("claude", "plugin", "marketplace", "add", f"{y['repo']}#{y['commit']}")
            run("claude", "plugin", "install", "yomiyasu@yomiyasu")

    # 3. フックの登録。claude コマンドも settings.json を書くので、読み直してから足す
    for event, matcher, command in hooks:
        say(mark, f"フック {event}{'（' + matcher + '）' if matcher else ''}: {command}")
    if not hooks:
        say("済み", "フックは登録済みです")
    elif APPLY:
        settings = load_settings()
        if SETTINGS.exists():
            backup = SETTINGS.with_name("settings.json.bak-" + time.strftime("%Y%m%d-%H%M%S"))
            shutil.copy2(SETTINGS, backup)
            say("控え", str(backup))
        for event, matcher, command in missing_hooks(settings):
            group = {"hooks": [{"type": "command", "command": command}]}
            if matcher:
                group["matcher"] = matcher
            settings.setdefault("hooks", {}).setdefault(event, []).append(group)
        target = SETTINGS.resolve()  # 設定をリンクで管理している環境でも、リンクを壊さない
        target.parent.mkdir(parents=True, exist_ok=True)
        tmp = target.with_name(f".settings.json.{os.getpid()}")
        tmp.write_text(json.dumps(settings, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        if target.exists():
            shutil.copymode(target, tmp)
        os.replace(tmp, target)

    print("\n入れました。次は check.py で確かめてください。" if APPLY
          else "\nまだ何も変えていません。この内容でよければ --apply を付けて流してください。")


if __name__ == "__main__":
    main()
