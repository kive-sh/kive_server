#!/bin/sh
# Pin kive container image digest in kive_server/kube.yml.tpl.bt.
#
# Usage: pin-image.sh <version_tag> [registry] [digest]
set -eu
tag=${1:?version tag required}
registry=${2:-ghcr.io/kive-sh}
digest=${3:-}

if [ -z "$digest" ]; then
	ref="${registry}/kive:${tag}"
	digest=$(docker buildx imagetools inspect "$ref" --format '{{.Manifest.Digest}}')
fi
case "$digest" in
	sha256:*) ;;
	*) digest="sha256:${digest}" ;;
esac

job_dir=$(CDPATH= cd "$(dirname "$0")/.." && pwd)/kive_server
kube="$job_dir/kube.yml.tpl.bt"
python3 - "$kube" "kive" "$tag" "$digest" <<'PY'
import re
import sys

path, name, tag, digest = sys.argv[1:5]
text = open(path, encoding="utf-8").read()
replacement = (
	f'{{{{/* {name}:{tag} */}}}}\n'
	f'{{{{ $image := printf "%s/{name}@{digest}" $imageRegistry -}}}}'
)
new_text, n = re.subn(
	r'\{\{- /\* ' + re.escape(name) + r':[^\n]*\*/ -}}\s*\n\{\{- \$image := printf "%s/' + re.escape(name) + r'@sha256:[0-9a-f]{64}" \$imageRegistry -\}\}',
	replacement,
	text,
	count=1,
)
if n == 0:
	new_text, n = re.subn(
		r'\{\{- \$image := printf "%s/' + re.escape(name) + r':[^"]+" \$imageRegistry -\}\}',
		replacement,
		text,
		count=1,
	)
if n != 1:
	raise SystemExit(f"pin-image: expected one $image line in {path}, got {n}")
open(path, "w", encoding="utf-8").write(new_text)
print(f"pinned {name}@{digest} in {path}")
PY