#!/usr/bin/env python3
"""環境がそろったかを ○ × で出す。何も変えない。

  python3 check.py                             この PC の準備
  python3 check.py <対象のワークツリーの絶対パス>  上に加えて、ワークツリーの中身

× が 1 つでもあれば終了コード 1。「人」の行は、機械では確かめられないので自分の目で見る。
"""
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

import install  # 同じフォルダの install.py（読み込むだけでは何もしない）

V = install.VERSIONS
bad = 0


def row(ok, name, note=""):
    global bad
    bad += not ok
    print(f"{'○' if ok else '×'} {name}" + (f"  … {note}" if note else ""))


def out(*cmd, **kw):
    try:
        r = subprocess.run(cmd, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, universal_newlines=True, timeout=120, **kw)
    except (OSError, subprocess.TimeoutExpired) as e:
        return 1, str(e)
    return r.returncode, r.stdout.strip()


def machine():
    print("この PC")
    for tool, why in (("claude", "Claude Code"), ("git", ""), ("jq", "自作のフックが使う"),
                      ("scala-cli", "rikai の画面と PBT が使う"), ("aidlc", "AI-DLC"), ("orca", "Orca")):
        row(shutil.which(tool) is not None, tool, why)
    _, v = out("aidlc", "--version")
    row(V["aidlc"] in v, f"AI-DLC が {V['aidlc']}", v.splitlines()[0] if v else "")
    lack = [str(d) for s, d in install.links() if not install.linked(s, d)]
    row(not lack, "~/aidlc-personal と自作のフックのリンク",
        "このリポジトリを指していない: " + ", ".join(lack) if lack else "")
    hooks = install.missing_hooks(install.load_settings())
    row(not hooks, "フックの登録", ", ".join(h[2] for h in hooks))
    code, text = out("claude", "plugin", "list", "--json")
    try:
        plugins = {p["id"]: p for p in json.loads(text)} if code == 0 else {}
    except ValueError:
        plugins = {}
    for pid, key in (("rikai@rikai-wo-akiramenai", "rikai"), ("yomiyasu@yomiyasu", "yomiyasu")):
        p = plugins.get(pid, {})
        row(p.get("version") == V[key]["version"] and p.get("enabled") is not False,
            f"{key} {V[key]['version']}", f"いまは {p.get('version', '未導入')}")
    if (install.RIKAI / ".git").exists():
        _, head = out("git", "rev-parse", "HEAD", cwd=str(install.RIKAI))
        row(head == V["rikai"]["commit"], "rikai のコミット", head[:10])


def worktree(wt):
    print(f"\nワークツリー {wt}")
    stages = wt / ".claude/aidlc-common/stages"
    row((wt / ".claude/tools/data/aidlc-manifest.json").is_file(), "AI-DLC が入っている")
    want = {
        "inception/requirements-analysis.md": ["Step 6a (personal)", "Step 10a (personal)"],
        "construction/functional-design.md": ["Step 2a (personal)", "Step 4a (personal)", "Step 4b (personal)"],
        "construction/code-generation.md": ["Step 2a (personal)", "Step 2b (personal)", "Step 3a (personal)",
                                            "Step 4a (personal)", "Step 4b (personal)"],
        "construction/build-and-test.md": ["Step 10a (personal)", "Step 10b (personal)"],
    }
    for name, heads in want.items():
        p = stages / name
        text = p.read_text(encoding="utf-8") if p.is_file() else ""
        lack = [h for h in heads if not re.search("^### " + re.escape(h), text, re.M)]
        row(not lack, f"差し込み {name}", "無い: " + ", ".join(lack) if lack else f"{len(heads)} か所")
    row((wt / "aidlc/spaces/default/memory/project.md").is_file(), "学びのファイル（project.md）")
    space = "aidlc/spaces/default"
    keep = {}
    for key, name in (("keepLearnings", "学び"), ("keepPbt", "PBT")):
        code, v = out("git", "config", "--type=bool", "--get", f"aidlc-personal.{key}", cwd=str(wt))
        row(code in (0, 1), f"設定 aidlc-personal.{key}", v if code > 1 else f"{name}を対象リポジトリに{'残す' if v == 'true' else '残さない'}")
        keep[key] = v == "true"
    # 残す設定のものは git に見えてよい
    hide = [f":(exclude){space}"] if any(keep.values()) else []
    code, st = out("git", "status", "--short", "-uall", "--", ".", *hide, cwd=str(wt))
    row(code == 0 and not st, "git status に、隠すべきファイルが出ない", st.replace("\n", " / ")[:300])
    for key, path in (("keepLearnings", f"{space}/memory/project.md"), ("keepPbt", f"{space}/pbt/log.md")):
        code, _ = out("git", "check-ignore", "-q", "--no-index", path, cwd=str(wt))
        row((code == 1) == keep[key], f"設定が反映されている（{path}）",
            "" if (code == 1) == keep[key] else "設定を変えたあと setup.sh を流していない")


machine()
if len(sys.argv) > 1:
    worktree(Path(sys.argv[1]).resolve())
print("""
人が見るところ
人 Orca の対象リポジトリの設定（セットアップ、アーカイブ、起動の待ち合わせ、コマンドの出どころ）
人 Claude Code でフォルダを信頼し、一言送ったあと、aidlc doctor に「hooks have not run」が出ないか
人 Claude Code を再起動したか""")
sys.exit(1 if bad else 0)
