#!/usr/bin/env bash
# Test the shipped package in a disposable Arch container, never on the host.
set -euo pipefail
if [[ $# != 1 ]]; then
   echo "usage: $0 package.pkg.tar.zst" >&2
   exit 2
fi
package=$(realpath "$1")
test -f "$package"
docker run --rm -i \
   --mount "type=bind,src=$package,dst=/tmp/qf.pkg.tar.zst,readonly" \
   "${QF_TEST_IMAGE:-archlinux:base}" bash -s <<'TEST'
set -euo pipefail
pacman -Syu --noconfirm man-db
pacman -U --noconfirm /tmp/qf.pkg.tar.zst
version=$(pacman -Q quickfind-linux | awk '{print $2}')
version=${version%-1}
test "$(command -v qf)" = /usr/local/bin/qf
qf --help | grep -F "version $version"
pacman -Qkk quickfind-linux
man -w qf | grep -E '/usr/local/(share/)?man/man1/qf\.1'
MANWIDTH=100 man -P cat qf > /tmp/qf-man.txt
grep -F "$version" /tmp/qf-man.txt
grep -F 'pacman -R quickfind-linux' /tmp/qf-man.txt
test -f /usr/share/licenses/quickfind-linux/LICENSE
mkdir -p /tmp/qf-search /tmp/qf-members
touch /tmp/qf-search/disk.txt /tmp/qf-members/archived.txt
tar -cf /tmp/qf-search/example.tar -C /tmp/qf-members archived.txt
qf -b -cf '*.txt' /tmp/qf-search > /tmp/qf-results.txt
grep -F disk.txt /tmp/qf-results.txt
grep -F archived.txt /tmp/qf-results.txt
# Reinstallation exercises pacman's handling of the same installed paths.
pacman -U --noconfirm /tmp/qf.pkg.tar.zst
pacman -Qkk quickfind-linux
pacman -R --noconfirm quickfind-linux
if pacman -Q quickfind-linux >/dev/null 2>&1; then
   echo 'Package is still registered after removal' >&2
   exit 1
fi
hash -r
if command -v qf; then
   echo 'qf is still on PATH after removal' >&2
   exit 1
fi
test ! -e /usr/local/bin/qf
test ! -e /usr/local/man/man1/qf.1
test ! -e /usr/local/man/man1/qf.1.gz
test -L /usr/local/share/man
test ! -e /usr/share/licenses/quickfind-linux
test -f /tmp/qf-search/disk.txt
test -f /tmp/qf-search/example.tar
echo 'Package installation, manual, search, reinstallation, and removal passed.'
TEST
