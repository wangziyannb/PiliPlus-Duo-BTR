#!/usr/bin/env bash
set -euo pipefail
tag=$1
sha=$2
out=$3
mkdir -p "$out"
out=$(cd "$out" && pwd)
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/Payload"
ditto build/ios/iphoneos/Runner.app "$stage/Payload/Runner.app"
app="$stage/Payload/Runner.app"
plist="$app/Info.plist"
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$plist")" == com.lemontea.piliplus ]]
build=$(git rev-list --count "$sha")
version_series=$(git show "$sha:pubspec.yaml" | sed -nE 's/^version:[[:space:]]*([0-9]+\.[0-9]+)\..*/\1/p')
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$plist")" == "$build" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist")" == "$version_series.$build" ]]
while IFS= read -r -d '' framework; do
  codesign --force --sign - --preserve-metadata=identifier,entitlements "$framework"
  codesign --verify "$framework"
done < <(find "$app/Frameworks" -depth -type d -name '*.framework' -print0)
name="PiliPlus_ios_${tag}_${sha:0:9}_unsigned.ipa"
(cd "$stage" && /usr/bin/zip -qry "$out/$name" Payload)
(cd "$out" && shasum -a 256 "$name" > "$name.sha256")
