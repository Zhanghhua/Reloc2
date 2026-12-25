#!/bin/sh
# 把仓库根目录核心代码复制进 mobile/ 并改包名，供 gomobile bind。
# 在仓库根目录执行。生成文件不入库 (见 .gitignore)。
set -eu
for f in attacker.go clienthello.go page.go reloc.go server.go settings.go; do
  sed 's/^package main$/package relocmobile/' "$f" > "ios-vpn/mobile/$f"
done
mkdir -p ios-vpn/mobile/web
cp web/index.html ios-vpn/mobile/web/index.html
echo "mobile package prepared"
