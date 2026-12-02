#!/bin/bash

set -euo pipefail

GLAB_PROJECT_ID=34675721
THIS_DIR=$(dirname "$(readlink -f "$0")")

read -r cur_version cur_sha256_amd64_tgz cur_sha256_arm64_tgz < <(yq -r '[.args.version.default, .args.versionSha256Amd64Tgz.default, .args.versionSha256Arm64Tgz.default] | @tsv' "$THIS_DIR/gitlab.yaml")

latest_tag=$(glab api --hostname gitlab.com "projects/$GLAB_PROJECT_ID/releases/permalink/latest" | jq -r '.tag_name')
if [ -z "$latest_tag" ]; then
  echo "Unable to fetch metadata about latest glab release..." >&2
  exit 1
fi

latest_version=${latest_tag#v}
if [ "$cur_version" == "$latest_version" ]; then
  echo "Already up-to-date (glab v$cur_version)"
  exit 0
fi

echo "Updating glab: v$cur_version -> v$latest_version"
latest_sha256=$(curl -fsSL "https://gitlab.com/gitlab-org/cli/-/releases/$latest_tag/downloads/checksums.txt" | grep -E "_linux_(amd|arm)64\.tar\.gz")
latest_sha256_amd64_tgz=$(grep -F _linux_amd64.tar.gz <<<"$latest_sha256" | cut -d' ' -f1)
latest_sha256_arm64_tgz=$(grep -F _linux_arm64.tar.gz <<<"$latest_sha256" | cut -d' ' -f1)

sed -i \
  -e "s@default: \"$cur_version\"@default: \"$latest_version\"@" \
  -e "s@default: \"$cur_sha256_amd64_tgz\"@default: \"$latest_sha256_amd64_tgz\"@" \
  -e "s@default: \"$cur_sha256_arm64_tgz\"@default: \"$latest_sha256_arm64_tgz\"@" \
  "$THIS_DIR/gitlab.yaml"
