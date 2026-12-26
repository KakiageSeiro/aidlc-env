#!/usr/bin/env python3
"""sbt が書き出したクラスの場所を、scala-cli の --classpath に渡せる形にする。

  sbt "print <モジュール>/Runtime/fullClasspath" の出力 | classpath.py <リポジトリの絶対パス>

sbt 1（絶対パス）と sbt 2（${OUT} などの変数入り）の両方を読む。
Scala の標準ライブラリは scala-cli が入れるので、sbt の起動用フォルダのものは除く。
"""
import os
import re
import sys
from pathlib import Path

if len(sys.argv) != 2:
    sys.exit(__doc__)

repo = Path(sys.argv[1]).resolve()
cache = os.environ.get("COURSIER_CACHE") or str(Path.home() / "Library/Caches/Coursier/v1")
variables = {"${OUT}": str(repo / "target/out"), "${CSR_CACHE}": cache}

paths = []
for line in sys.stdin:
    m = re.match(r"\s*\* Attributed\((.+)\)\s*$", line)
    if not m:
        continue
    p = re.sub(r">sha256-.*$", "", m.group(1))
    if p.startswith("${SBT_BOOT}"):
        continue
    for name, value in variables.items():
        p = p.replace(name, value)
    paths.append(p)

if not paths:
    sys.exit("クラスの場所が 1 つも見つかりません。sbt の出力を確かめてください")
missing = [p for p in paths if not Path(p).exists()]
if missing:
    sys.exit("実在しないパスがあります:\n" + "\n".join(missing[:10]))
print(":".join(paths))
