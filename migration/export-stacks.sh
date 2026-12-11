#!/bin/bash
set -euo pipefail
umask 077
cd "$HOME"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mapfile -t ids < <(docker ps -aq)
docker inspect "${ids[@]}" > "$tmp/containers.json"
docker network inspect $(docker network ls -q) > "$tmp/networks.json"
docker volume inspect $(docker volume ls -q) > "$tmp/volumes.json"
docker ps --format '{{.Names}}' > "$tmp/running.txt"
docker inspect "${ids[@]}" --format '{{index .Config.Labels "com.docker.compose.project.config_files"}}' | sort -u |
while IFS= read -r path; do
    case "$path" in
        /data/compose/*)
            dest="$tmp${path%/*}"
            mkdir -p "$dest"
            docker cp "portainer:$path" "$dest/"
            # Portainer creates stack.env only for stacks with environment entries.
            if docker cp "portainer:${path%/*}/stack.env" "$dest/" 2>"$tmp/copy-error"; then :
            elif ! grep -qi 'could not find\|no such file' "$tmp/copy-error"; then cat "$tmp/copy-error" >&2; exit 1; fi ;;
    esac
done
rm -f "$tmp/copy-error"
tar -C "$tmp" -czf - containers.json networks.json volumes.json running.txt data | gpg --batch --yes --recipient-file migration/recipient.asc --encrypt -o "$tmp/stacks.gpg.tmp" 3>/dev/null
mv "$tmp/stacks.gpg.tmp" migration/stacks.tar.gz.gpg
