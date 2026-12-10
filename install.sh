
#!/bin/sh
set -eu

case "$(uname -m)" in
    x86_64|amd64) ARCH=amd64 ;;
    aarch64|arm64) ARCH=arm64 ;;
    *) echo "Unsupported architecture"; exit 1 ;;
esac

[ "$(uname -s)" = Linux ] || exit 1
[ "$(id -u)" = 0 ] || {
    echo "Run installer with sudo"
    exit 1
}

REPO="https://github.com/JipayDz/deployctl/releases"
VERSION="${1:-latest}"

if [ "$VERSION" = "latest" ]; then
    URL=$(curl -fsSL -o /dev/null -w '%{url_effective}' "$REPO/latest")
    case "$URL" in
        "$REPO/tag/"*) VERSION="${URL##*/}" ;;
        *) echo "No release found"; exit 1 ;;
    esac
fi

printf '%s\n' "$VERSION" | grep -Eq '^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$'

ASSET="deployctl-linux-$ARCH"
BASE_URL="$REPO/download/$VERSION"
TMP_DIR=$(mktemp -d)
STAGED=""

cleanup() {
    rm -rf "$TMP_DIR"
    if [ -n "$STAGED" ]; then
        rm -f "$STAGED"
    fi
}

trap cleanup EXIT
trap 'exit 1' HUP INT TERM

echo "Installing deployctl $VERSION ($ARCH)..."

cd "$TMP_DIR"

curl -fsSL "$BASE_URL/$ASSET" -o "$ASSET"
curl -fsSL "$BASE_URL/SHA256SUMS" -o SHA256SUMS

awk -v asset="$ASSET" '$2 == asset { print; n++ } END { if (n != 1) exit 1 }' SHA256SUMS > checksum
sha256sum -c checksum

install -d -m 0755 /usr/local/bin
STAGED=$(mktemp /usr/local/bin/.deployctl.XXXXXX)

install -m 0755 "$ASSET" "$STAGED"
"$STAGED" version
mv -fT "$STAGED" /usr/local/bin/deployctl

echo "Installation successful!"
/usr/local/bin/deployctl version

