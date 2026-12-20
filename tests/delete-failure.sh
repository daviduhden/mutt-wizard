#!/bin/sh
# Exercise deletion with isolated configurations and a fake pass command.
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" TMPDIR="$tmp" GNUPGHOME="$tmp/gpg"
export XDG_CONFIG_HOME="$tmp/config" XDG_CACHE_HOME="$tmp/cache"
export XDG_DATA_HOME="$tmp/data" XDG_STATE_HOME="$tmp/state"
export MBSYNCRC="$tmp/mbsyncrc" MPOPRC="$tmp/mpoprc" PASSWORD_STORE_DIR="$tmp/pass"
name=test@example.org
profile="$XDG_CONFIG_HOME/mutt/accounts/$name.muttrc"
mail="$XDG_DATA_HOME/mail/$name"
mkdir -p "$tmp/bin" "$PASSWORD_STORE_DIR/work" "$mail" "$XDG_CONFIG_HOME/mutt/accounts"
export PATH="$tmp/bin:$PATH"
cat >"$tmp/bin/pass" <<'SH'
#!/bin/sh
set -eu
test "$*" = "rm -f work/test@example.org"
test -f "$HOME/ready"
rm "$PASSWORD_STORE_DIR/$3.gpg"
SH
chmod 700 "$tmp/bin/pass"
echo '# mw-pass-prefix: work/' >"$profile"
echo "source $profile" >"$XDG_CONFIG_HOME/mutt/muttrc"
touch "$mail/keep" "$PASSWORD_STORE_DIR/work/$name.gpg"
echo "IMAPStore $name-remote" >"$MBSYNCRC"
touch "$tmp/ready"
if sh bin/mw -D "$name" -X; then exit 1; fi
test -f "$mail/keep"
test -f "$profile"
test -f "$PASSWORD_STORE_DIR/work/$name.gpg"
rm "$tmp/ready"
echo '# End profile' >>"$MBSYNCRC"
if sh bin/mw -D "$name" -X; then exit 1; fi
test -f "$mail/keep"
test -f "$profile"
touch "$tmp/ready"
sh bin/mw -D "$name" -X
test ! -e "$mail"
test ! -e "$profile"
test ! -e "$PASSWORD_STORE_DIR/work/$name.gpg"
