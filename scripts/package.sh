#!/usr/bin/env bash
#
# Builds a deterministic tarball of the skill catalog.
# Output: codeably-skills-${VERSION}.tar.gz + .sha256 sidecar
#
# Determinism contract:
#  - sorted file order
#  - fixed mtime (epoch 0)
#  - fixed uid/gid/owner/group
#  - no extended attributes / xattrs / acls
#
# Any rebuild of the same source tree must produce a byte-equal archive.

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
REPO_ROOT="$( cd "${SCRIPT_DIR}/.." && pwd )"
cd "${REPO_ROOT}"

# Never package a catalog that would break the loader (p0325): every path that
# builds a tarball — release-please, manual recovery, edge, local — goes
# through here, so the guard cannot be bypassed.
bash "${SCRIPT_DIR}/validate-skills.sh"

VERSION="${1:-${GITHUB_REF_NAME:-edge}}"
OUTPUT_DIR="${OUTPUT_DIR:-${REPO_ROOT}/dist}"
mkdir -p "${OUTPUT_DIR}"

ARCHIVE_NAME="codeably-skills-${VERSION}.tar.gz"
ARCHIVE_PATH="${OUTPUT_DIR}/${ARCHIVE_NAME}"

# Source directories included in the release. Sorted so the manifest is stable.
# baselines/ went with 4.0.0: its only consumer reached it through the retired
# SkillRound machinery. principles/ moved out of skills/coding to the root in the
# same release — it is shared content, not a skill, and the masters-only catalog
# has no category directories left to hold it.
# references/ (4.1.0) holds the methodology every master used to carry its own
# copy of; a master citing {{ref:<slug>}} does not render without it.
SOURCES=(patterns principles references skills)

# Filter the manifest deterministically (newline-separated, sorted).
MANIFEST_FILE="$(mktemp)"
trap 'rm -f "${MANIFEST_FILE}"' EXIT

for src in "${SOURCES[@]}"; do
  if [[ -d "${src}" ]]; then
    find "${src}" -type f >> "${MANIFEST_FILE}"
  fi
done

if [[ ! -s "${MANIFEST_FILE}" ]]; then
  echo "package.sh: no source files found in ${SOURCES[*]}" >&2
  exit 2
fi

LC_ALL=C sort -o "${MANIFEST_FILE}" "${MANIFEST_FILE}"

# GNU tar has --mtime, --owner, --group, --numeric-owner; BSD tar via libarchive
# also accepts --uid/--gid. We use the GNU-flavored options that gtar (Linux)
# and bsdtar (macOS via Homebrew) both honor.
if tar --version 2>&1 | grep -qi "gnu tar"; then
  TAR=tar
elif command -v gtar >/dev/null 2>&1; then
  TAR=gtar
else
  echo "package.sh: GNU tar required (install via 'brew install gnu-tar' on macOS)" >&2
  exit 3
fi

# GNU tar consumes positional flags in order — --no-recursion must precede
# --files-from to apply to the manifest paths. Manifest is pre-sorted so we
# don't need --sort=name (which only affects tar's own dir walks anyway).
"${TAR}" \
  --no-recursion \
  --owner=0 \
  --group=0 \
  --numeric-owner \
  --mtime='@0' \
  --format=gnu \
  --create \
  --gzip \
  --file="${ARCHIVE_PATH}" \
  --files-from="${MANIFEST_FILE}"

# SHA256 sidecar (bsdsum and coreutils sha256sum both produce the same content).
if command -v sha256sum >/dev/null 2>&1; then
  ( cd "${OUTPUT_DIR}" && sha256sum "${ARCHIVE_NAME}" ) > "${ARCHIVE_PATH}.sha256"
elif command -v shasum >/dev/null 2>&1; then
  ( cd "${OUTPUT_DIR}" && shasum -a 256 "${ARCHIVE_NAME}" ) > "${ARCHIVE_PATH}.sha256"
else
  echo "package.sh: neither sha256sum nor shasum available" >&2
  exit 4
fi

echo "${ARCHIVE_PATH}"
echo "${ARCHIVE_PATH}.sha256"
