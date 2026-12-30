#!/bin/sh
# Gives app repos what their homebrew.yml workflow needs to start this tap's
# Bump workflow: the GitHub App's ID (variable TAP_APP_ID) and private key (secret
# TAP_APP_PRIVATE_KEY). Run it again with a new key to rotate it.
#
#   scripts/set-app-secrets.sh <app-id> <key.pem>            # woma and markraw
#   scripts/set-app-secrets.sh <app-id> <key.pem> woma ...   # only these repos
#
#   OWNER    the repos' owner (default carlosrberto)
#   GH_USER  the gh account to use (default OWNER; empty for gh's active one)
set -eu

fail() {
	echo "set-app-secrets: $*" >&2
	exit 1
}

[ $# -ge 2 ] || fail "usage: scripts/set-app-secrets.sh <app-id> <key.pem> [repo...]"
app_id=$1
key=$2
shift 2
[ $# -gt 0 ] || set -- woma markraw

owner="${OWNER:-carlosrberto}"
gh_user="${GH_USER-$owner}"

case $app_id in
'' | *[!0-9]*) fail "'$app_id' isn't an App ID (a number, on the App's settings page)" ;;
esac
[ -f "$key" ] || fail "no file at $key"
openssl rsa -in "$key" -passin pass: -check -noout >/dev/null 2>&1 || fail "$key isn't a valid RSA private key"

if [ -n "$gh_user" ]; then
	GH_TOKEN=$(gh auth token --user "$gh_user") || fail "gh has no token for $gh_user (gh auth login, or GH_USER=)"
	export GH_TOKEN
fi

# Every repo is checked before any is changed.
for repo in "$@"; do
	admin=$(gh api "repos/$owner/$repo" --jq .permissions.admin) || fail "can't read $owner/$repo"
	[ "$admin" = true ] || fail "no admin access to $owner/$repo"
done

for repo in "$@"; do
	gh variable set TAP_APP_ID --repo "$owner/$repo" --body "$app_id"
	gh secret set TAP_APP_PRIVATE_KEY --repo "$owner/$repo" <"$key"
	echo "set-app-secrets: $owner/$repo done"
done

echo "set-app-secrets: keep $key somewhere safe, or delete it: GitHub can't show it again, but you can generate another"
