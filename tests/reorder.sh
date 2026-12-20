#!/bin/sh
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" TMPDIR="$tmp"
export XDG_CONFIG_HOME="$tmp/config"
export XDG_CACHE_HOME="$tmp/cache" XDG_DATA_HOME="$tmp/data" XDG_STATE_HOME="$tmp/state"
export GNUPGHOME="$tmp/gpg" PASSWORD_STORE_DIR="$tmp/pass"
mkdir -p "$XDG_CONFIG_HOME/mutt/accounts"
target="$tmp/original"
ln -s "$target" "$XDG_CONFIG_HOME/mutt/muttrc"
{
	echo 'set editor=vi'
	echo "source $XDG_CONFIG_HOME/mutt/accounts/a@example.org.muttrc"
	for n in 1 2; do
		name=a
		if [ "$n" = 2 ]; then name=b; fi
		echo "macro index,pager i$n '<enter-command>source $XDG_CONFIG_HOME/mutt/accounts/$name@example.org.muttrc<enter>'"
	done
} >"$tmp/before"
cp "$tmp/before" "$target"
cat >"$tmp/edit" <<'SH'
#!/bin/sh
cp "$HOME/edited" "$1"
SH
chmod 700 "$tmp/edit"
export EDITOR="$tmp/edit"
for edit in '1 a@example.org' '1 a@example.org 1 b@example.org' \
	'1 a@example.org 2 c@example.org' '2 b@example.org 3 b@example.org'; do
	echo "$edit" | awk '{ for (i=1; i<=NF; i+=2) print $i, $(i+1) }' >"$tmp/edited"
	if sh bin/mw -r; then exit 1; fi
	cmp "$tmp/before" "$target"
done
if EDITOR=false sh bin/mw -r; then exit 1; fi
cmp "$tmp/before" "$target"
printf '%s\n' '2 a@example.org' '1 b@example.org' >"$tmp/edited"
sh bin/mw -r
test -L "$XDG_CONFIG_HOME/mutt/muttrc"
grep -Fx 'set editor=vi' "$target"
grep -Fx "source $XDG_CONFIG_HOME/mutt/accounts/b@example.org.muttrc" "$target"
grep '^macro index,pager i2 .*a@example\.org\.muttrc' "$target"
