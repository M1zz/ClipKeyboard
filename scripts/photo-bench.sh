#!/bin/sh
# 카드 사진 읽기 채점(맥에서 Vision 으로). 사진 읽기 규칙을 고쳤으면 돌린다.
set -e
cd "$(dirname "$0")/.."
OUT=$(mktemp -d)
trap 'rm -rf "$OUT"' EXIT
swiftc -O scripts/photo-bench/main.swift \
  ClipKeyboardShareExtension/PhotoReader.swift Shared/CardPhotoParser.swift Shared/PhotoValueFinder.swift Shared/TicketPhotoParser.swift \
  $(git ls-files | grep -E '^(ClipKeyboard|Shared)/.*/?(ShortcutSuggester|CardDetails|ImageDateFinder)\.swift$') \
  -o "$OUT/bench"
"$OUT/bench"
