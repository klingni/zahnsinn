#!/usr/bin/env bash
# Trägt die Baunummer (Anzahl der Commits) in die Versionsnummer ein: 0.6.dev → 0.6.53
# Aufruf: tools/stamp_version.sh [Projektordner] [Baunummer]; gibt die Versionsnummer aus.
# Nur für den Web-Build gedacht – die Änderung an project.godot nicht einchecken.
set -euo pipefail
PROJECT="${1:-.}/project.godot"
BUILD="${2:-$(git rev-list --count HEAD)}"
grep -qE '^config/version="[0-9.]+\.dev"$' "$PROJECT" || { echo "Keine Entwicklungsversion in $PROJECT" >&2; exit 1; }
sed -i -E "s/^(config\/version=\"[0-9.]+)\.dev\"$/\1.${BUILD}\"/" "$PROJECT"
sed -nE 's/^config\/version="(.*)"$/\1/p' "$PROJECT"
