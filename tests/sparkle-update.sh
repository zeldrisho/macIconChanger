#!/bin/bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TEST_DIR="$(mktemp -d "${TMPDIR:-/tmp}/iconchanger-sparkle-test.XXXXXX")"
trap 'rm -rf "$TEST_DIR"' EXIT

mkdir -p "$TEST_DIR/IconChanger/Resources"
cp "$REPO_ROOT/scripts/update-sparkle.py" "$TEST_DIR/update-sparkle.py"

cat > "$TEST_DIR/IconChanger/Resources/sparkle.xml" <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<rss xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle" version="2.0">
    <channel>
        <title>IconChanger</title>
    </channel>
</rss>
XML

cat > "$TEST_DIR/CHANGELOG.md" <<'MARKDOWN'
## What's Changed

- fix: escape <script>alert("unsafe")</script> & keep release notes readable
* feat: GitHub-generated release note
MARKDOWN

(
    cd "$TEST_DIR"
    SPARKLE_VERSION="1.5.0-pre.1" \
    SPARKLE_BUILD="40105005001" \
    SPARKLE_PUBDATE="Mon, 27 Jul 2026 00:00:00 +0000" \
    SPARKLE_DOWNLOAD_URL="https://example.com/IconChanger.dmg" \
    SPARKLE_ED_SIG="test-signature" \
    SPARKLE_DMG_SIZE="1234" \
    SPARKLE_REPO="zeldrisho/macIconChanger" \
    python3 update-sparkle.py >/dev/null
)

validate_appcast() {
    python3 "$REPO_ROOT/scripts/validate-appcast.py" \
        "$1" \
        "1.5.0-pre.1" \
        "40105005001" \
        "test-signature" \
        "1234" \
        "https://example.com/IconChanger.dmg"
}

APPCAST="$TEST_DIR/IconChanger/Resources/sparkle.xml"
validate_appcast "$APPCAST" >/dev/null

# The same valid release entry must be rejected if its XML declares a DTD.
awk 'NR == 2 { print "<!DOCTYPE rss>" } { print }' "$APPCAST" > "$TEST_DIR/dtd.xml"
if validate_appcast "$TEST_DIR/dtd.xml" > "$TEST_DIR/dtd.log" 2>&1; then
    echo "FAIL: appcast validator accepted a DTD" >&2
    exit 1
fi
grep -F 'Unsafe appcast XML:' "$TEST_DIR/dtd.log" >/dev/null

grep -Fq 'https://github.com/zeldrisho/macIconChanger' \
    "$TEST_DIR/IconChanger/Resources/sparkle.xml"

first_appcast_sha="$(
    shasum -a 256 "$TEST_DIR/IconChanger/Resources/sparkle.xml" |
        awk '{print $1}'
)"

(
    cd "$TEST_DIR"
    SPARKLE_VERSION="1.5.0-pre.1" \
    SPARKLE_BUILD="40105005001" \
    SPARKLE_PUBDATE="Tue, 28 Jul 2026 00:00:00 +0000" \
    SPARKLE_DOWNLOAD_URL="https://example.com/IconChanger.dmg" \
    SPARKLE_ED_SIG="test-signature" \
    SPARKLE_DMG_SIZE="1234" \
    SPARKLE_REPO="zeldrisho/macIconChanger" \
    python3 update-sparkle.py >/dev/null
)

second_appcast_sha="$(
    shasum -a 256 "$TEST_DIR/IconChanger/Resources/sparkle.xml" |
        awk '{print $1}'
)"
[[ "$second_appcast_sha" == "$first_appcast_sha" ]] || {
    echo "FAIL: republishing identical metadata changed the appcast" >&2
    exit 1
}

if grep -Fq '<script>' "$TEST_DIR/IconChanger/Resources/sparkle.xml"; then
    echo "FAIL: release notes were inserted as executable markup" >&2
    exit 1
fi

grep -Fq '&lt;script&gt;alert(&quot;unsafe&quot;)&lt;/script&gt; &amp;' \
    "$TEST_DIR/IconChanger/Resources/sparkle.xml"
grep -Fq '<li><strong>New:</strong> GitHub-generated release note</li>' \
    "$TEST_DIR/IconChanger/Resources/sparkle.xml"

python3 - "$REPO_ROOT/IconChanger/Info.plist" <<'PY'
import plistlib
import sys

with open(sys.argv[1], "rb") as handle:
    info = plistlib.load(handle)
assert info["SUFeedURL"] == (
    "https://zeldrisho.github.io/macIconChanger/"
    "IconChanger/Resources/sparkle.xml"
)
assert info["SUPublicEDKey"] == "7uEFlIwqAaLM649HZgyKnA8xcPNRFi3qM5rZChxBJX8="
PY

echo "PASS: fork Sparkle feed, key, and metadata are configured"
