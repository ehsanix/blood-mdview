#!/bin/sh
# Adds a built file to the release of the current tag. Usage: publish.sh BUILT-FILE NAME-ENDING
set -eu
v="${GITHUB_REF_NAME#v}"
grep -q "version: \"$v\"" package.blood || { echo "::error::The tag is $GITHUB_REF_NAME, but package.blood has another version"; exit 1; }
mv "$1" "Bloodview-$v-$2"
# The other system may have made the release already.
gh release view "$GITHUB_REF_NAME" >/dev/null 2>&1 \
    || gh release create "$GITHUB_REF_NAME" --verify-tag --title "Bloodview $v" --notes-file .github/release-notes.md \
    || gh release view "$GITHUB_REF_NAME" >/dev/null
gh release upload "$GITHUB_REF_NAME" "Bloodview-$v-$2" --clobber
