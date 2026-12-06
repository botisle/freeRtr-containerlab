#!/bin/bash

set -o pipefail

TRG=/rtr
SOURCE=http://www.freertr.org
export LC_ALL=C

fail() {
    printf 'freeRtr install: %s failed: %s\n' "$1" "$2" >&2
    exit 1
}

run() {
    local stage=$1
    shift
    "$@" || fail "$stage" "$*"
}

download() {
    local name=$1 destination=$2
    run download wget -O "$destination" "$SOURCE/$name"
    [ -s "$destination" ] || fail download "$name is empty"
}

# rtr.ver lists the JAR on line 2 and names archives in subsequent entries.
# The first digest after the size is SHA-512.
verify_download() {
    local name=$1 path=$2 entry=$3 size digest other actual
    if [[ ! $entry =~ ^[0-9]+-[[:xdigit:]]{128}-[[:xdigit:]]{128}$ ]]; then
        fail checksum "$name has missing, duplicate, or malformed metadata"
    fi
    IFS=- read -r size digest other <<< "$entry"
    actual=$(stat -c %s -- "$path") || fail checksum "$name size"
    [ "$size" = "$actual" ] || fail checksum "$name size mismatch"
    printf '%s  %s\n' "$digest" "$path" | sha512sum --check --status ||
        fail checksum "$name SHA-512 mismatch"
    printf 'freeRtr install: checksum verified: %s\n' "$name"
}

archive_entry() {
    # Named records have exactly three fields. Search all fields for the
    # exact filename so a shifted or duplicate record cannot look absent.
    awk -v name="$1" '
        {
            for (i = 1; i <= NF; i++) {
                if ($i == name) {
                    count++
                    if (NF != 3 || i != 3 || $2 !~ /^[0-9]+$/) invalid = 1
                    entry = $1
                }
            }
        }
        END {
            if (invalid || count > 1) exit 2
            if (count == 1) print entry
        }
    ' "$TMP/rtr.ver" || fail checksum "$1 has unreadable, duplicate or malformed metadata"
}

# Use an empty directory for each attempt. No stale inputs or absent-file
# cleanup are needed before extraction.
validator=$(realpath -e -- "$(dirname -- "$0")/validate-rtr.sh") || fail prepare validate-rtr.sh
TMP=$(mktemp -d /root/install.rtr.XXXXXXXX) || fail prepare mktemp
trap 'rm -rf -- "$TMP" || fail cleanup "$TMP"' EXIT

download rtr.ver "$TMP/rtr.ver"
download rtr.zip "$TMP/rtr.zip"
entry=$(archive_entry rtr.zip) || fail checksum rtr.zip
verify_download rtr.zip "$TMP/rtr.zip" "$entry"
run extract unzip -oq "$TMP/rtr.zip" -d "$TMP"

download install-sw.txt "$TMP/misc/default.cfg"
entry=$(archive_entry install-sw.txt) || fail checksum install-sw.txt
if [ -n "$entry" ]; then
    verify_download install-sw.txt "$TMP/misc/default.cfg" "$entry"
else
    printf 'freeRtr install: no upstream checksum for install-sw.txt\n'
fi
run prepare cd "$TMP/src"
run prepare ./d.sh
download rtr.jar "$TMP/src/rtr.jar"
entry=$(sed -n '2p' "$TMP/rtr.ver") || fail checksum rtr.jar
verify_download rtr.jar "$TMP/src/rtr.jar" "$entry"

arch=$(uname -m) || fail prepare architecture
# A 32-bit Debian image may share a 64-bit kernel. Select the distribution
# for the userspace ABI in that case, retaining uname for other platforms.
debian_arch=$(dpkg --print-architecture) || fail prepare Debian architecture
case "$debian_arch" in
    i386) arch=i686 ;;
    armhf) arch=armv7l ;;
esac
for component in fwd ifc ser utl snd; do
    archive="$component-$arch.tgz"
    path="$TMP/binImg/$archive"
    download "$archive" "$path"
    entry=$(archive_entry "$archive") || fail checksum "$archive"
    verify_download "$archive" "$path" "$entry"
    run extract tar -xzf "$path" -C "$TMP/binTmp"
done

# Inspect only this attempt's files before touching the installation.
run prepare cp -- "$TMP/src/rtr.jar" "$TMP/rtr.ver" "$TMP/binTmp/"
bash "$validator" "$TMP/binTmp" || {
    status=$?
    printf 'freeRtr install: staged artifact validation failed (status %s)\n' "$status" >&2
    exit "$status"
}

run prepare mkdir -p "$TRG"

cat > "$TRG/update.sh" <<'EOF' || fail configure update.sh
#!/bin/sh
sudo apt update
sudo apt dist-upgrade
sudo apt remove apparmor
sudo apt autoremove
sudo apt clean
sudo sync
sudo fstrim -v -a -m 1M
#sudo e4defrag /
EOF
run configure chmod +x "$TRG/update.sh"

echo Configuring freeRtr to $TRG directory

printf '%s\n' net.ipv6.conf.all.disable_ipv6=1 net.ipv6.conf.default.disable_ipv6=1 > /etc/sysctl.d/disableipv6.conf || fail configure disableipv6.conf
printf '%s\n' kernel.panic=10 > /etc/sysctl.d/panic.conf || fail configure panic.conf

run place cp -- "$TMP/binTmp/rtr.jar" "$TMP/binTmp/rtr.ver" "$TRG/"
shopt -s nullglob
for artifact in "$TMP/binTmp/"*.bin "$TMP/binTmp/"*.so; do
    run place cp -- "$artifact" "$TRG/"
done

printf 'freeRtr install: distribution files placed in %s\n' "$TRG"
