# MISP Playground — CTI Supply Chain Lab

Laboratório local para organizar indicadores, comparar fontes e avaliar ameaças à cadeia de fornecimento. O [playbook](PLAYBOOK.md) inclui seis exercícios de análise e exemplos com dados sintéticos. Não introduzas credenciais comprometidas, dados pessoais ou amostras de malware.

## Instalações existentes

**Revê estes pontos antes de recriar os serviços.**

1. Se usaste uma chave que apareceu num exemplo público, revoga-a no MISP. Revê os registos de utilização, substitui a chave nos clientes autorizados e retira `ADMIN_KEY` do ambiente. Remover um exemplo do Git não revoga a chave. O Compose desta revisão já não a fornece ao MISP.
2. Confirma que tens uma [cópia de segurança](PLAYBOOK.md#94-cópia-de-segurança) recuperável. Preserva o nome do projeto, o volume `mariadb_data`, a pasta `data/` e o `.env` existente. O método de cópia exige a base de dados acessível. Se usaste GPG, preserva o chaveiro antigo antes de recriar o contentor. A configuração automática de GPG fica desligada neste laboratório.
3. Revê em privado os logs anteriores e os backups. Se contiverem segredos expostos, trata-os como comprometidos. Coordena a rotação com os serviços que os usam. A [imagem MariaDB](https://mariadb.com/docs/server/server-management/automated-mariadb-deployment-and-administration/docker-and-mariadb/mariadb-server-docker-official-image-environment-variables) aplica as credenciais de inicialização apenas a uma base nova.
4. Confirma que és o proprietário de `.env`, aplica `chmod 600 .env` e executa `sh lab.sh check`. Resolve erros antes de usar `sh lab.sh up`. A configuração de arranque pode reaplicar `ADMIN_PASSWORD`. Se já usas uma palavra-passe diferente, alinha a configuração antes de reiniciar.

## Primeira instalação

Usa um host local de confiança com Docker Engine atualizado, Compose v2, OpenSSL, jq e GNU Coreutils. Recomenda-se Docker Engine 28 ou posterior devido à [limitação de isolamento do localhost em versões anteriores](https://docs.docker.com/engine/network/port-publishing/). Os comandos funcionam em Fish e Bash.

```sh
git clone https://github.com/had-nu/misp-playground.git
cd misp-playground
sh lab.sh init
sh lab.sh check
sh lab.sh up
docker compose ps
```

O comando `init` gera quatro segredos independentes com OpenSSL e cria `.env` com acesso restrito ao proprietário. Recusa substituir uma configuração existente. Também podes preencher o [modelo](.env.example) manualmente, com valores alfanuméricos distintos e aleatórios. O Compose rejeita campos obrigatórios vazios. O comando `up` executa ainda as validações de `check`, incluindo valores antigos de exemplo, permissões e portas.

Abre [localhost:8080](http://localhost:8080) quando a aplicação estiver pronta. O email inicial é `admin@local.lab`. Consulta `ADMIN_PASSWORD` localmente num editor privado. Para a API, cria uma chave dedicada no perfil de uma conta de analista. Segue o [guia de acesso](PLAYBOOK.md#8-api--exemplos-práticos).

Para testar as proteções sem iniciar serviços, executa `sh test-config.sh`. O teste usa uma pasta temporária e credenciais próprias.

## Arquitetura e limites

| Serviço | Imagem | Função |
| --- | --- | --- |
| `misp-core` | `ghcr.io/misp/misp-docker/misp-core:v2.5.38` | Aplicação e interface web |
| `misp-modules` | `ghcr.io/misp/misp-docker/misp-modules:v3.0.7` | Módulos de enriquecimento e importação |
| `db` | `mariadb:10.11` | Dados persistentes no volume `mariadb_data` |
| `redis` | `redis:7.2-alpine` | Cache e filas de trabalho |

A rede `misp` é uma bridge Docker com saída para a Internet. Só o serviço web publica uma porta, em `127.0.0.1:8080`. A interface usa HTTP local. Mantém o laboratório fora de redes partilhadas, túneis e proxies públicos. Configuração, ficheiros, logs e certificados persistem em `data/`.

As variáveis dos contentores continuam acessíveis a administradores do Docker. Nunca partilhes `.env`, saídas completas de `docker compose config` ou `docker inspect`, cópias de segurança ou logs sem revisão. Para validar sem imprimir a configuração usa `docker compose config --quiet`.

As versões do MISP foram mantidas para preservar a instalação de quatro serviços. Uma atualização deve ser ensaiada numa cópia isolada. A [arquitetura mais recente do projeto oficial](https://github.com/MISP/misp-docker#breaking-changes) separa o nginx do serviço principal.

## Fontes para os exercícios

| Fonte | Dados a avaliar |
| --- | --- |
| CIRCL OSINT Feed | Eventos MISP |
| Botvrij.eu | Eventos MISP |
| URLhaus | Metadados de URLs |
| MalwareBazaar | Metadados de ficheiros e hashes |

A seleção é manual em **Sync Actions → List Feeds**. Verifica a disponibilidade, os termos e o acesso de cada fonte. Ativar a cache e importar eventos são operações diferentes. Confirma o resultado antes de assumir cobertura.

## Operação

```sh
docker compose ps -a
docker compose logs --tail 30 misp-core
docker compose stop
docker compose start
```

Para manutenção, cópias de segurança e diagnóstico, consulta os pontos 9 e 10 do [playbook](PLAYBOOK.md). Não elimines volumes ou configurações para tentar resolver falhas de login. A [especificação](docs/SPEC.md) descreve o âmbito do laboratório.

## Roadmap

A evolução prevista inclui o parser OSV para MISP, clusters de técnicas de CI/CD, exportação STIX 2.1 para OpenCTI, retenção e sincronização de feeds e uma revisão da arquitetura antes de qualquer acesso remoto.

## Licença

GPL-3.0
