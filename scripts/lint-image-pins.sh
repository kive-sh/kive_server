#!/bin/sh
set -eu
root=$(CDPATH= cd "$(dirname "$0")/.." && pwd)
kube="$root/kive_server/kube.yml.tpl.bt"
job="$root/kive_server/job.conf.bt"
fail=0

if ! grep -qE '@sha256:[0-9a-f]{64}' "$kube"; then
	echo "lint-image-pins: digest pin required in $kube" >&2
	fail=1
fi
if grep -q 'auto_update(true)' "$job"; then
	echo "lint-image-pins: auto_update(true) forbidden in $job" >&2
	fail=1
fi
exit "$fail"