#!/usr/bin/env bash
# Đếm dòng code thêm mới của một task, so với commit gốc, gồm cả phần chưa commit.
# Không tính test, tài liệu, lockfile và file tự sinh.
#
#   count-lines.sh [commit gốc, mặc định HEAD] [trần, mặc định 400]
#
# Thoát 0 nếu trong trần, 1 nếu vượt, 2 nếu gọi sai.
set -u

base="${1:-HEAD}"
limit="${2:-400}"

root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "Không phải git repo" >&2; exit 2; }
cd "$root" || exit 2
git rev-parse --verify -q "$base^{commit}" >/dev/null || { echo "Không có commit: $base" >&2; exit 2; }
case "$limit" in ''|*[!0-9]*) echo "Trần phải là số: $limit" >&2; exit 2 ;; esac

{
  git -c core.quotePath=false diff --numstat -M "$base" --
  git ls-files --others --exclude-standard -z |
    while IFS= read -r -d '' f; do
      grep -Iq . "$f" 2>/dev/null || continue # bỏ file rỗng và file nhị phân
      printf '%s\t0\t%s\n' "$(awk 'END { print NR }' "$f")" "$f"
    done
} | awk -F'\t' -v limit="$limit" '
  $1 == "-" || $1 == 0 { next }
  {
    p = $3
    if (p ~ /(^|\/)(tests?|__tests__|__snapshots__|e2e|docs|dist|build|generated|node_modules|\.feature-work)\//) next
    if (p ~ /[._](test|spec)\.[A-Za-z]+$/ || p ~ /(^|\/)test_[^\/]*\.py$/) next
    if (p ~ /\.(md|mdx|txt|snap|svg|lock)$/ || p ~ /(^|\/)(package-lock\.json|pnpm-lock\.yaml|go\.sum)$/) next
    printf "%6d  %s\n", $1, p
    total += $1
  }
  END {
    printf "%6d  TỔNG (trần %d)\n", total, limit
    if (total > limit) { print "VƯỢT TRẦN"; exit 1 }
  }
'
