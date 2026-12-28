#!/bin/bash
# E ruan ditarin e hapit te dega "raporti-<hapi>", që të lexohet pa hyrë te Actions.
cd r && git init -q -b "raporti-$1" && git config user.name github-actions && git config user.email github-actions@users.noreply.github.com
echo "$GITHUB_SHA" > commit.txt; git add -A; git commit -qm "$1, $GITHUB_RUN_NUMBER"
git push -qf "https://x-access-token:$2@github.com/$GITHUB_REPOSITORY" "raporti-$1"
