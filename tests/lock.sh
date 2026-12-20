#!/bin/sh
# Exercise the extracted lock only, with no mailbox access.
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export XDG_CACHE_HOME="$tmp"
sed -n '/^lockbase=/,/^# Run only if/p' bin/mailsync >"$tmp/lock"
test -s "$tmp/lock"
cat >>"$tmp/lock" <<'SH'
if [ "$1" = hold ]; then
	printf 'ready\n' >"$XDG_CACHE_HOME/ready"
	read -r reply <"$XDG_CACHE_HOME/go"
	[ "$reply" = done ]
fi
SH
mkfifo "$tmp/ready" "$tmp/go"
sh "$tmp/lock" hold &
owner=$!
read -r signal <"$tmp/ready"
test "$signal" = ready
if sh "$tmp/lock" try; then exit 1; fi
printf 'done\n' >"$tmp/go"
wait "$owner"
sh "$tmp/lock" try
lock="$tmp/mutt-wizard/mailsync.pid"
sh "$tmp/lock" hold &
owner=$!
read -r signal <"$tmp/ready"
test "$signal" = ready
exec 3>"$tmp/go"
kill -TERM "$owner"
exec 3>&-
if wait "$owner"; then exit 1; fi
test ! -e "$lock"
printf '999999 old\n' >"$lock"
if sh "$tmp/lock" try; then exit 1; fi
test "$(cat "$lock")" = '999999 old'
