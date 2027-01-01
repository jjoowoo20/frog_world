#!/usr/bin/env bash
# 웹으로 배포한다: 공개용으로 빌드해서 gh-pages 브랜치에 올린다.
#   bash tool/deploy.sh          빌드하고 올리기
#   bash tool/deploy.sh --skip-build   이미 빌드한 build/pages 올리기
set -euo pipefail
cd "$(dirname "$0")/.."

if [ "${1:-}" != "--skip-build" ]; then
  # Git Bash가 /frog_world/를 윈도우 경로로 바꾸지 못하게 한다.
  MSYS_NO_PATHCONV=1 flutter build web --release --no-wasm-dry-run \
    --base-href /frog_world/ --output build/pages
fi

# 빌드 기록에는 이 컴퓨터의 경로가 들어 있으니 올리지 않는다.
rm -f build/pages/.last_build_id
find build/pages -name '*.symbols' -delete
touch build/pages/.nojekyll
if grep -rlaF "$(basename "$HOME")" build/pages; then
  echo "이 컴퓨터의 사용자 이름이 들어 있어 멈춥니다." >&2
  exit 1
fi

# 지난 빌드는 남기지 않고, 늘 커밋 하나짜리 브랜치로 올린다.
export GIT_INDEX_FILE="$PWD/build/pages.index"
rm -f "$GIT_INDEX_FILE"
git --work-tree=build/pages add -A -f .
tree=$(git write-tree)
commit=$(git commit-tree "$tree" -m "웹 배포: $(git rev-parse --short HEAD)")
rm -f "$GIT_INDEX_FILE"
git push --force origin "$commit:refs/heads/gh-pages"
