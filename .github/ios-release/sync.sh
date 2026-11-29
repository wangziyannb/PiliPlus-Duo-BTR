#!/usr/bin/env bash
set -euo pipefail
tag=$(gh api "repos/$UPSTREAM/releases/latest" --jq .tag_name)
git check-ref-format "refs/tags/$tag"
git fetch --no-tags "https://github.com/$UPSTREAM.git" "refs/tags/$tag"
sha=$(git rev-parse 'FETCH_HEAD^{commit}')
if git merge-base --is-ancestor "$sha" HEAD; then
  echo "$UPSTREAM $tag is already included."
  exit 0
fi

# A branch at the upstream commit lets GitHub display conflicts normally and
# keeps the original parents when the maintainer selects Create a merge commit.
branch="sync/$UPSTREAM_KEY-$sha"
existing=$(gh pr list --repo "$GITHUB_REPOSITORY" --base release --head "$branch" --state all --json number --jq '.[0].number // empty')
if [[ -z "$existing" ]]; then
  if ! git ls-remote --exit-code origin "refs/heads/$branch" > /dev/null; then
    git push origin "$sha:refs/heads/$branch"
  fi
  body=$(mktemp)
  printf '上游 [%s %s](https://github.com/%s/releases/tag/%s)\n\n提交 [%s](https://github.com/%s/commit/%s)\n\n请用 Create a merge commit 合入，以保留上游历史。\n' \
    "$UPSTREAM" "$tag" "$UPSTREAM" "$tag" "$sha" "$UPSTREAM" "$sha" > "$body"
  gh pr create --repo "$GITHUB_REPOSITORY" --base release --head "$branch" \
    --title "Sync $UPSTREAM_KEY $tag" --body-file "$body"
fi
