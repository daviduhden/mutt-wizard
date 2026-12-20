#!/bin/sh
# Use only the configuration filters and generated fixture files.
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sed -n '/^rewrite() {$/,/^}$/p; /^delete_block() {$/,/^}$/p' bin/mw >"$tmp/filters"
# shellcheck disable=SC1091
. "$tmp/filters"
export fulladdr=target@example.org
for kind in msmtp mpop; do
	for format in marked legacy; do
		for who in first target last; do
			sed -e 's/\$fulladdr/'"$who"'@example.org/g' \
				-e 's/\$tlsline/# tls_starttls/' -e 's/\$mpoptls/tls_starttls on/' \
				"share/$kind-temp" >"$tmp/block"
			if [ "$format" = legacy ]; then sed '/^# mw-end /d' "$tmp/block" >"$tmp/$who"
			else cp "$tmp/block" "$tmp/$who"; fi
		done
		for neighbors in none before after both; do
			: >"$tmp/before"
			echo '# keep' >"$tmp/after"
			case $neighbors in before|both) cat "$tmp/first" >"$tmp/before" ;; esac
			case $neighbors in after|both) cat "$tmp/last" >>"$tmp/after" ;; esac
			cat "$tmp/before" "$tmp/target" "$tmp/after" >"$tmp/config"
			cat "$tmp/before" "$tmp/after" >"$tmp/expected"
			delete_block "$tmp/config" "$kind"
			cmp "$tmp/expected" "$tmp/config"
		done
		sed '2d' "$tmp/target" >"$tmp/expected"
		cp "$tmp/expected" "$tmp/config"
		if delete_block "$tmp/config" "$kind"; then exit 1; fi
		cmp "$tmp/expected" "$tmp/config"
	done
done
