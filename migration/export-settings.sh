#!/bin/bash
# Exporta os arquivos de configuração legíveis pelo administrador, sem copiar bancos ativos.
set -euo pipefail
cd "$HOME"
umask 077
tmp=$(mktemp)
trap 'unlink "$tmp"' EXIT
sudo -v
sudo find config sftpgo/config .config/systemd/user -type d \( -iname cache -o -iname logs -o -iname metadata -o -iname media -o -iname backups -o -iname incomplete -o -iname downloads -o -iname drivers -o -iname codecs \) -prune -o -type f \( -iname '*.xml' -o -iname '*.conf' -o -iname '*.ini' -o -iname '*.toml' -o -iname '*.yaml' -o -iname '*.yml' -o -iname '*.json' -o -iname '*.service' -o -iname '*.timer' -o -iname '*.env' -o -name '.env' \) -print0 |
sudo tar --null --files-from=- -czf - |
gpg --batch --yes --recipient-file migration/recipient.asc --encrypt -o "$tmp"
mv "$tmp" migration/settings.tar.gz.gpg
trap - EXIT
