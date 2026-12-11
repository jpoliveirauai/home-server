#!/bin/bash
# Executar como dono do HOME. Requer janela de manutenção.
set -euo pipefail
umask 077
cd "$HOME"
sudo -v
work=$(mktemp -d)
mapfile -t active < <(docker ps --format '{{.Names}}')
(("${#active[@]}" > 0))
resume() {
    local failed=0
    for name in gluetun "${active[@]}"; do
        printf '%s\n' "${active[@]}" | grep -Fxq "$name" || continue
        if [[ $(docker inspect -f '{{.State.Running}}' "$name") != true ]]; then
            docker start "$name" >/dev/null || failed=1
        fi
    done
    return "$failed"
}
trap resume EXIT
if printf '%s\n' "${active[@]}" | grep -Fxq qbittorrent; then docker stop -t 90 qbittorrent >/dev/null; fi
docker stop -t 90 "${active[@]}" >/dev/null
echo 'Contêineres parados. Copiando estado.'
pdir=$(docker volume inspect -f '{{.Mountpoint}}' portainer_data)
hosthome=${HOME#/}
src=("$hosthome/config" "$hosthome/sftpgo/config" "${pdir#/}" data/compose/5/data data/compose/5/letsencrypt)
# Os diretórios de mídia, downloads, logs e caches regeneráveis ficam fora da cópia.
opts=(--exclude='*/slskd/incomplete' --exclude='*/slskd/downloads' --exclude='*/Plex Media Server/Media' --exclude='*/Plex Media Server/Drivers' --exclude='*/Plex Media Server/Codecs' --exclude='*/Plex Media Server/Crash Reports' --exclude='*/Cache' --exclude='*/Caches' --exclude='*/Logs' --exclude='*/logs' --exclude='*/sftpgo/config/core' --exclude='*/slskd/data/search.db*')
for ext in mkv avi mp4 m4v mov ts m2ts mpg mpeg webm wmv iso vob srt ass ssa sub idx vtt sup flac mp3; do opts+=("--exclude=*.$ext"); done
sudo tar --acls --xattrs --numeric-owner --ignore-case "${opts[@]}" -C / -cf - "${src[@]}" | zstd -q -T2 -3 > "$work/state.tar.zst"
resume
trap - EXIT
echo 'Contêineres religados. Cifrando cópia.'
mkdir "$work/parts"
gpg --batch --recipient-file migration/recipient.asc --compress-algo none --encrypt --output - "$work/state.tar.zst" | split -b 45M -d -a 4 - "$work/parts/state.gpg."
(cd "$work/parts" && sha256sum state.gpg.* > SHA256SUMS)
dest="migration/state-$(date -u +%Y%m%dT%H%M%SZ)"
mv "$work/parts" "$dest"
unlink "$work/state.tar.zst"
rmdir "$work"
echo "$dest"
