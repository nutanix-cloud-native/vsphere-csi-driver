#!/bin/sh
# Compare installed Photon packages to minimum VERSION-RELEASE values.
# Packages that are not installed are skipped. The rpm CLI is installed only
# when it is missing, and removed again afterward.
#
# Usage: check-rpm-min.sh pkg min [pkg min ...]
set -eu

if [ "$#" -lt 2 ] || [ $(($# % 2)) -ne 0 ]; then
  echo "usage: $0 pkg min [pkg min ...]" >&2
  exit 2
fi

rpm_was_installed=0
if command -v rpm >/dev/null 2>&1; then
  rpm_was_installed=1
else
  tdnf -y install rpm
fi

while [ "$#" -ge 2 ]; do
  pkg=$1
  min=$2
  shift 2
  if ! rpm -q "$pkg" >/dev/null 2>&1; then
    echo "$pkg is not installed; not applying floor $min"
    continue
  fi
  ver=$(rpm -q --qf '%{VERSION}-%{RELEASE}' "$pkg")
  cmp=$(rpm --eval "%{lua:print(rpm.vercmp('${ver}', '${min}'))}")
  if [ "$cmp" -lt 0 ]; then
    echo "ERROR: $pkg ${ver} is older than required ${min}" >&2
    exit 1
  fi
  echo "$pkg ${ver} satisfies >= ${min}"
done

if [ "$rpm_was_installed" -eq 0 ]; then
  tdnf -y remove rpm
fi
