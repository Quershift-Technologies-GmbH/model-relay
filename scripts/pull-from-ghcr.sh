#!/usr/bin/env bash
# Zieht ein per relay.yml gespiegeltes Modell aus GHCR in ein Zielverzeichnis.
#
# Laeuft auf einem Cluster-Node ohne HuggingFace-Zugang. Braucht nur `oras`
# (oder Docker, um oras als Container zu fahren) und Zugriff auf ghcr.io.
#
# Wiederaufsetzbar: Dateien, deren SHA256 stimmt, werden uebersprungen. Ein
# abgebrochener Lauf kostet also nur die eine unfertige Datei.
set -euo pipefail

PKG="${1:?Aufruf: $0 <paketname> <zielverzeichnis> [owner]}"
DEST="${2:?Aufruf: $0 <paketname> <zielverzeichnis> [owner]}"
OWNER="${3:-quershift-technologies-gmbh}"
REPO="ghcr.io/${OWNER}/${PKG}"

if command -v oras >/dev/null 2>&1; then
  oras_cmd() { oras "$@"; }
else
  # Fallback ohne lokale Installation — das Image liegt auf ghcr.io, das offen ist.
  oras_cmd() {
    docker run --rm -v "$DEST:$DEST" -w "$DEST" \
      ghcr.io/oras-project/oras:v1.2.0 "$@"
  }
fi

mkdir -p "$DEST"
cd "$DEST"

echo "== Index lesen: ${REPO}:index"
rm -f index.json
oras_cmd pull "${REPO}:index"
COUNT=$(jq -r '.count' index.json)
echo "   $COUNT Dateien laut Index"

ok=0; pulled=0; failed=0
while read -r f; do
  name="$(basename "$f")"
  tag="$(echo "$name" | tr -c 'A-Za-z0-9._-' '-' | sed 's/^[.-]*//')"

  if [ -f "$name" ] && [ -f "$name.sha256" ] && sha256sum -c "$name.sha256" >/dev/null 2>&1; then
    echo "  ok        $name (bereits vorhanden)"
    ok=$((ok+1)); continue
  fi

  echo "  hole      $name"
  if oras_cmd pull "${REPO}:${tag}" >/dev/null 2>&1; then
    if sha256sum -c "$name.sha256" >/dev/null 2>&1; then
      echo "  geprueft  $name"
      pulled=$((pulled+1))
    else
      echo "  PRUEFSUMME FALSCH  $name"
      failed=$((failed+1))
    fi
  else
    echo "  FEHLER    $name (Tag $tag)"
    failed=$((failed+1))
  fi
done < <(jq -r '.files[]' index.json)

echo
echo "== $((ok+pulled))/$COUNT vorhanden  (neu: $pulled, vorher da: $ok, fehlgeschlagen: $failed)"
[ "$failed" -eq 0 ] || { echo "Unvollstaendig — Skript einfach erneut starten."; exit 1; }
echo "Vollstaendig in $DEST"
