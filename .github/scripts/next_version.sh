#!/usr/bin/env bash
# Stampa "version=X.Y.Z" per la prossima release.
# - avviato da un tag: la versione è quella del tag
# - avviato a mano: ultimo tag vX.Y.Z, aumentato secondo BUMP
set -euo pipefail

if [[ "${GITHUB_REF_TYPE:-}" == "tag" ]]; then
  version="${GITHUB_REF_NAME#v}"
else
  last=$(git tag -l 'v*' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -n 1 || true)
  IFS=. read -r major minor patch <<< "${last:-v0.0.0}"
  major="${major#v}"
  case "${BUMP:-patch}" in
    major) version="$((major + 1)).0.0" ;;
    minor) version="$major.$((minor + 1)).0" ;;
    patch) version="$major.$minor.$((patch + 1))" ;;
    *) echo "BUMP non valido: $BUMP" >&2; exit 1 ;;
  esac
fi

if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Versione non valida: $version (serve vX.Y.Z)" >&2
  exit 1
fi
echo "version=$version"
