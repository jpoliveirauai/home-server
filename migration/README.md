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
