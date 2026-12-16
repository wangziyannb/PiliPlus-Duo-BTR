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

branch="sync/$UPSTREAM_KEY-$sha"
existing=$(gh pr list --repo "$GITHUB_REPOSITORY" --base release --head "$branch" --state all --json number --jq '.[0].number // empty')
if [[ -z "$existing" ]]; then
  if ! git ls-remote --exit-code origin "refs/heads/$branch" > /dev/null; then
    # Keep the integration repo's workflows, release scripts and project overview.
    # The tag remains a parent, so later merges retain the upstream ancestry.
    scratch=$(mktemp -d)
    trap 'rm -rf "$scratch"' EXIT
    export GIT_INDEX_FILE="$scratch/index"
    git read-tree "$sha"
    git restore --source=HEAD --staged -- .github README.md CLAUDE.md
    tree=$(git write-tree)
    tip=$sha
    if [[ "$tree" != "$(git rev-parse "$sha^{tree}")" ]]; then
      tip=$(git -c user.name='github-actions[bot]' \
        -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
        commit-tree "$tree" -p "$sha" -m "Keep integration workflows and documentation for $UPSTREAM $tag")
    fi
    git push origin "$tip:refs/heads/$branch"
  fi
  body=$(mktemp)
  printf '上游 [%s %s](https://github.com/%s/releases/tag/%s)\n\n提交 [%s](https://github.com/%s/commit/%s)\n\n请用 Create a merge commit 合入，以保留上游历史。\n' \
    "$UPSTREAM" "$tag" "$UPSTREAM" "$tag" "$sha" "$UPSTREAM" "$sha" > "$body"
  gh pr create --repo "$GITHUB_REPOSITORY" --base release --head "$branch" \
    --title "Sync $UPSTREAM_KEY $tag" --body-file "$body"
fi
