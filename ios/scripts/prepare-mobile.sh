#!/bin/sh
set -eu
for f in attacker.go clienthello.go page.go reloc.go server.go settings.go; do
  sed 's/^package main$/package relocmobile/' "$f" > "ios/mobile/$f"
done
mkdir -p ios/mobile/web
cp web/index.html ios/mobile/web/index.html
echo "mobile package prepared"
