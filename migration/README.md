# Migração do servidor Debian
Use o mesmo usuário e caminho /home/jpoliveirauai no disco novo. Confira UID e GID antes de restaurar os volumes. Instale Docker Engine, Docker Compose, Git, GnuPG e Python 3. Em uma máquina confiável, use a chave privada correspondente a recipient.asc. Guarde uma cópia dessa chave fora dos dois discos. O repositório contém apenas a chave pública.

## Estrutura e stacks
Descriptografe em um diretório privado. O inventário de contêineres contém credenciais.

    umask 077
    mkdir -p ~/restauracao/stacks
    gpg --decrypt migration/stacks.tar.gz.gpg | tar -xz -C ~/restauracao/stacks
    gpg --decrypt migration/layout.json.gpg | python3 migration/layout.py restore

Execute a restauração da estrutura como jpoliveirauai no servidor novo. O script usa a pasta pessoal do usuário atual. A mídia original requer uma cópia separada. Reponha os arquivos nos caminhos originais antes de iniciar os serviços.

Em stacks/data/compose estão os projetos efetivamente implantados pelo Portainer. containers.json mapeia projeto, imagem, comando e montagens. networks.json registra drivers, sub-redes e gateways. volumes.json registra os nomes dos volumes e running.txt identifica os serviços ativos. Recrie as redes externas usadas pelas stacks com os mesmos nomes e sub-redes. O Compose do Portainer fica em config/portainer/docker-compose.yaml. Os caminhos /data/compose/5/data e /data/compose/5/letsencrypt no host contêm o estado do proxy.

Para atualizar apenas os inventários após mudanças, execute migration/export-stacks.sh e regenere layout.json.gpg com python3 migration/layout.py save e gpg --encrypt --recipient-file migration/recipient.asc.

O arquivo settings.tar.gz.gpg contém as configurações textuais selecionadas em config/, sftpgo/config e .config/systemd/user. Para inspecionar em uma pasta vazia, use:

    mkdir -m 700 ~/restauracao/settings
    gpg --decrypt migration/settings.tar.gz.gpg | tar -xz -C ~/restauracao/settings

Para recuperar os dados completos dos aplicativos, incluindo bancos e certificados, é preciso também restaurar o estado persistente antes de subir as stacks.

## Estado persistente no disco novo

A pasta state-*/ contém um arquivo tar comprimido com Zstandard e cifrado com OpenPGP, dividido em partes para o GitHub. Escolha uma única pasta de captura. No computador de recuperação, importe a chave privada em seu chaveiro com `gpg --import /caminho/recovery-private.asc`. Com Bash, confira as partes e teste a leitura integral antes de restaurar.

    set -o pipefail
    cd migration/state-AAAAmmddTHHMMSSZ
    sha256sum -c SHA256SUMS
    cat state.gpg.* | gpg --decrypt | zstd -dc | tar -tf - > /dev/null

Com os serviços parados **no disco novo**, instale Docker e crie o volume com `docker volume create portainer_data`. Confira se o Mountpoint é /var/lib/docker/volumes/portainer_data/_data. Se mudou, extraia primeiro em uma pasta de preparação e copie o conteúdo para o Mountpoint real. O arquivo usa caminhos relativos à raiz e registra proprietários, permissões, ACLs e atributos estendidos. Para restaurar no disco novo, a partir da pasta das partes e com a chave disponível:

    cat state.gpg.* | gpg --decrypt | zstd -dc | sudo tar --numeric-owner --acls --xattrs -xpf - -C /

A cópia inclui config/ do usuário, sftpgo/config, o volume portainer_data e os dois diretórios ativos do Nginx Proxy Manager em /data/compose/5. A mídia, os downloads incompletos do slskd, as prévias de vídeo e os caches regeneráveis do Plex ficam fora da cópia. Os arquivos .torrent e .fastresume do qBittorrent ficam no pacote.

Para este servidor, recrie as redes externas com os dados de networks.json. Confira primeiro se já existem e se as sub-redes estão livres no novo host.

    docker network create --subnet=172.60.0.0/24 --gateway=172.60.0.1 yams_network
    docker network create --subnet=172.20.0.0/16 --gateway=172.20.0.1 server-network
    docker network create --subnet=172.19.0.0/16 --gateway=172.19.0.1 passive_income_network
    docker compose -p portainer -f ~/config/portainer/docker-compose.yaml up -d

Restaure a estrutura e os links com layout.py e recoloque a mídia antes de ativar as stacks no Portainer. Para a stack de proxy preserve /data/compose/5 no host, pois a definição usa caminhos relativos. Use os projetos do inventário de stacks e confira nomes, variáveis de ambiente e imagens contra containers.json. Verifique o acesso ao Sonarr, ao qBittorrent e ao Plex e confira os anúncios dos torrents depois de restaurar a mídia. O backup cobre as configurações dos serviços Docker e não inclui a instalação Debian nem as camadas de imagens. Para uma nova captura, reserve uma janela de manutenção e execute migration/export-state.sh.

### Painel do SFTPGo

A stack sftp_go publica o painel web em 8090:8080 e o SFTP em 2022:2022. O painel da rede local fica em http://192.168.1.7:8090/web/admin/login. Ao restaurar a captura state-20261211T123144Z, use o Compose atualizado de stacks/data/compose/31/docker-compose.yml na stack sftp_go do Portainer antes de implantá-la. Essa captura do volume do Portainer é anterior à correção da porta.
