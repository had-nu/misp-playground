# SPEC — MISP Self-Hosted Lab para Supply Chain CTI

**Versão:** 0.1
**Autor:** André Ataíde
**Data:** 2026-05-21
**Estado:** rascunho para implementação manual

---

## 1. Objectivo

Levantar uma instância MISP local, reproduzível, com persistência de dados, sincronizada com quatro feeds OSINT públicos relevantes para análise supply chain. A instância serve dois propósitos:

1. Ambiente de trabalho para análise CTI futura (whitepaper TeamPCP, monthly briefs).
2. Plataforma destino do parser OSV→MISP (entregável separado, fora desta SPEC).

Esta SPEC cobre apenas o levantamento da plataforma MISP e a configuração de feeds. O parser tem SPEC própria.

## 2. Fora do Escopo

Esta primeira iteração não cobre:

- Galaxy clusters customizados
- Integração com OpenCTI ou STIX export pipelines
- Exposição externa (HTTPS público, certificados Let's Encrypt)
- Sincronização entre instâncias MISP (server-to-server sync)
- User management além do admin inicial

São iterações posteriores, não bloqueiam este entregável.

## 3. Ambiente alvo

- **Host**: Garuda Linux (Arch-based)
- **Container runtime**: Docker + docker-compose v2
- **Network**: bind apenas a `127.0.0.1` — instância não exposta na rede local nem na internet
- **Storage**: volumes Docker named, montados em `~/lab/misp/data/`
- **Recursos mínimos**: 4GB RAM disponível para o stack, 20GB disco livre

Pré-requisitos no host (confirmar antes de começar):
```
docker --version              # >= 24.0
docker compose version        # >= 2.20
free -h                       # >= 4GB livre
df -h ~                       # >= 20GB livre em $HOME
```

## 4. Arquitectura

Quatro containers, todos numa rede Docker interna:

```
┌─────────────────────────────────────────────┐
│  misp-core         (web UI, port 80→8080)   │
│  ├─ Apache + PHP                            │
│  └─ MISP application                        │
├─────────────────────────────────────────────┤
│  misp-modules      (enrichment/import)      │
├─────────────────────────────────────────────┤
│  db                (MariaDB 10.11)          │
├─────────────────────────────────────────────┤
│  redis             (Redis 7)                │
└─────────────────────────────────────────────┘
```

Acesso UI: `http://localhost:8080` (apenas localhost).

## 5. Estrutura de directórios

```
~/lab/misp/
├── docker-compose.yml
├── .env                         # secrets, não commitar
├── .env.example                 # template público, commitar
├── data/
│   ├── mariadb/                 # persistência DB
│   ├── misp-files/              # /var/www/MISP/app/files
│   ├── misp-config/             # /var/www/MISP/app/Config
│   ├── misp-logs/               # /var/www/MISP/app/tmp/logs
│   └── misp-certs/              # /var/www/MISP/app/webroot/cert
├── README.md                    # quick start, decisões
└── notes.md                     # caderno pessoal, não commitar
```

`data/` vai para `.gitignore`. Apenas `docker-compose.yml`, `.env.example`, `README.md` são commitados.

## 6. Imagens Docker — decisão e versões

**Decisão**: usar `ghcr.io/misp/misp-docker` (repositório oficial mantido pela equipa MISP), **não** `coolacid/misp-docker` (deprecated desde 2023, sem updates de segurança recentes).

Pinning de versões (não usar `:latest`):

```yaml
misp-core:     ghcr.io/misp/misp-docker/misp-core:v2.5.x
misp-modules:  ghcr.io/misp/misp-docker/misp-modules:v3.0.x
mariadb:       mariadb:10.11
redis:         redis:7.2-alpine
```

Verificar a versão estável corrente em `https://github.com/MISP/misp-docker/releases` antes de fixar — preencher a versão exacta no `docker-compose.yml`.

## 7. Configuração — variáveis de ambiente

`.env.example` (template público, sem secrets):

```bash
# MISP Core
MYSQL_HOST=db
MYSQL_DATABASE=misp
MYSQL_USER=misp
MYSQL_PASSWORD=CHANGE_ME
MYSQL_ROOT_PASSWORD=CHANGE_ME

# MISP application
BASE_URL=http://localhost:8080
ADMIN_EMAIL=admin@local.lab
ADMIN_PASSWORD=CHANGE_ME
ADMIN_KEY=                          # gerar com `openssl rand -hex 20`
ADMIN_ORG=ANDRE_LAB

# Redis
REDIS_HOST=redis
REDIS_PASSWORD=CHANGE_ME

# Locale
TZ=Europe/Lisbon
```

`.env` real (no host, NÃO commitar): substituir todos os `CHANGE_ME` por valores fortes. Gerar passwords com `openssl rand -base64 24`.

Confirmar `.env` em `.gitignore` antes do primeiro commit.

## 8. docker-compose.yml — estrutura essencial

Esqueleto a montar, com os pontos críticos sinalizados:

```yaml
services:
  db:
    image: mariadb:10.11
    restart: unless-stopped
    environment:
      - MYSQL_DATABASE=${MYSQL_DATABASE}
      - MYSQL_USER=${MYSQL_USER}
      - MYSQL_PASSWORD=${MYSQL_PASSWORD}
      - MYSQL_ROOT_PASSWORD=${MYSQL_ROOT_PASSWORD}
    volumes:
      - ./data/mariadb:/var/lib/mysql
    healthcheck:
      test: ["CMD", "healthcheck.sh", "--connect", "--innodb_initialized"]
      interval: 10s
      timeout: 5s
      retries: 10
    networks:
      - misp

  redis:
    image: redis:7.2-alpine
    restart: unless-stopped
    command: redis-server --requirepass ${REDIS_PASSWORD}
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 5s
      timeout: 3s
      retries: 5
    networks:
      - misp

  misp-modules:
    image: ghcr.io/misp/misp-docker/misp-modules:v3.0.x
    restart: unless-stopped
    depends_on:
      redis:
        condition: service_healthy
    networks:
      - misp

  misp-core:
    image: ghcr.io/misp/misp-docker/misp-core:v2.5.x
    restart: unless-stopped
    depends_on:
      db:
        condition: service_healthy
      redis:
        condition: service_healthy
      misp-modules:
        condition: service_started
    ports:
      - "127.0.0.1:8080:80"           # CRÍTICO: bind localhost only
    environment:
      - BASE_URL=${BASE_URL}
      - MYSQL_HOST=${MYSQL_HOST}
      - MYSQL_DATABASE=${MYSQL_DATABASE}
      - MYSQL_USER=${MYSQL_USER}
      - MYSQL_PASSWORD=${MYSQL_PASSWORD}
      - REDIS_HOST=${REDIS_HOST}
      - REDIS_PASSWORD=${REDIS_PASSWORD}
      - ADMIN_EMAIL=${ADMIN_EMAIL}
      - ADMIN_PASSWORD=${ADMIN_PASSWORD}
      - ADMIN_KEY=${ADMIN_KEY}
      - ADMIN_ORG=${ADMIN_ORG}
    volumes:
      - ./data/misp-files:/var/www/MISP/app/files
      - ./data/misp-config:/var/www/MISP/app/Config
      - ./data/misp-logs:/var/www/MISP/app/tmp/logs
      - ./data/misp-certs:/var/www/MISP/app/webroot/cert
    networks:
      - misp

networks:
  misp:
    driver: bridge
```

**Pontos críticos a verificar manualmente após escrever o ficheiro**:

1. `ports: "127.0.0.1:8080:80"` — sem o prefixo `127.0.0.1`, MISP fica exposto a toda a LAN. Não esquecer.
2. `depends_on` com `condition: service_healthy` — sem isto, MISP arranca antes do MariaDB estar pronto e falha sem recuperar.
3. Volumes — todos relativos a `./data/` para portabilidade. Sem volumes absolutos.
4. Confirmar versões reais das imagens antes do primeiro `docker compose up`.

## 9. Permissões nos volumes

O utilizador dentro do container `misp-core` corre como `www-data` (UID 33). Antes do primeiro arranque, criar os directórios e dar ownership:

```bash
mkdir -p ~/lab/misp/data/{mariadb,misp-files,misp-config,misp-logs,misp-certs}
sudo chown -R 33:33 ~/lab/misp/data/misp-files ~/lab/misp/data/misp-config \
                    ~/lab/misp/data/misp-logs ~/lab/misp/data/misp-certs
```

MariaDB usa o UID 999. Não tocar nas permissões de `mariadb/` — o container ajusta sozinho.

Se em algum momento aparecer erro de write permission nos logs MISP, confirmar com:
```bash
ls -ln ~/lab/misp/data/misp-files | head
```

## 10. Sequência de arranque

Primeira vez:

```bash
cd ~/lab/misp
docker compose pull                    # download das imagens, ~3GB
docker compose up -d                   # arranque em background
docker compose logs -f misp-core       # acompanhar inicialização
```

A primeira inicialização leva 5-10 minutos: o `misp-core` cria schema do DB, popula default settings, gera certificados internos. Esperar até ver na log:

```
MISP is ready
```

ou equivalente. Se aparecer loop de "waiting for database", verificar `docker compose logs db` — provavelmente passwords inconsistentes entre `.env` e o que o MariaDB já persistiu numa tentativa anterior (apagar `data/mariadb/` e recomeçar nesse caso, mas só nesse).

Acesso: `http://localhost:8080`
Login inicial: email e password do `.env` (`ADMIN_EMAIL`, `ADMIN_PASSWORD`)

Após primeiro login MISP força mudança da password. Mudar e guardar em password manager.

## 11. Configuração inicial via UI

Após login, na ordem:

1. **Administration → List Organisations** — confirmar que `ANDRE_LAB` existe; se não, criar.
2. **Administration → List Users** — o admin user já existe; confirmar que `role` é `admin`.
3. **Administration → Server Settings & Maintenance**:
   - Aba **MISP settings**: verificar `MISP.baseurl` = `http://localhost:8080`
   - Aba **Diagnostics**: todos os checks devem estar verdes excepto possivelmente STIX export (depende da versão)
4. **Galaxies → Update Galaxies** — fetch dos galaxies oficiais (MITRE ATT&CK, threat actors, ransomware, etc.). Demora ~2 minutos.
5. **Event Actions → List Taxonomies → Update Taxonomies** — fetch das taxonomias. Habilitar pelo menos: `tlp`, `admiralty-scale`, `pap`, `workflow`. Outras conforme apareçam relevantes.
6. **Event Actions → List Object Templates → Update Objects** — fetch dos templates de objects.
7. **Event Actions → List Warninglists → Update Warninglists → Enable all warninglists** — reduz false positives em IoCs (RFC1918, sinkholes conhecidos, etc.).

## 12. Feeds — selecção e configuração

**Sync Actions → List Feeds**.

Os feeds default vêm carregados mas todos desabilitados. Habilitar **apenas** estes quatro nesta primeira iteração:

| Feed | Tipo | Justificação |
|---|---|---|
| CIRCL OSINT Feed | MISP JSON | Curado pelo CIRCL, alta qualidade, supply chain coverage decente |
| The Botvrij.eu Data | MISP JSON | Mantido pelo NCSC-NL, sinal limpo |
| abuse.ch URLhaus | CSV | Volume alto, útil para demonstrar processing pipeline |
| abuse.ch MalwareBazaar | CSV | Hashes de malware recente, complementa URLhaus |

Para cada feed:
1. Click no feed → **Enable** + **Caching enabled**
2. **List Feeds → Fetch and store all feed data** (botão no topo) — apenas após habilitar os quatro
3. Cron job de fetch periódico: deixar para iteração posterior (manual fetch chega para esta SPEC)

CIRCL tem ~80k events. O primeiro fetch demora 1-3 horas em background — deixar correr, não bloqueia outro trabalho.

**Não habilitar** nesta iteração: Feodo Tracker, SSL Blacklist, Threatview, OpenPhish, e os restantes feeds default. Razão: cada feed adicional duplica events com baixo retorno marginal para o caso de uso supply chain.

## 13. Verificação de sucesso

A instalação está completa quando todas estas afirmações são verdadeiras:

- [ ] `docker compose ps` mostra os 4 containers em estado `running` e `healthy`
- [ ] `http://localhost:8080` carrega o login MISP
- [ ] Login com admin funciona após reset inicial de password
- [ ] **Galaxies** populadas (visível em **Galaxies → List Galaxies** — pelo menos 30+ galaxies listadas, incluindo "Mitre ATT&CK - Attack Pattern")
- [ ] **Taxonomies** populadas com `tlp` habilitada
- [ ] **Feeds** mostra 4 feeds em estado `enabled`
- [ ] **Events → List Events** mostra eventos vindos dos feeds após o primeiro fetch completar (typicamente >1000 events do CIRCL sozinho)
- [ ] Correlation graph num event qualquer mostra ligações (botão "View Correlation Graph" num event)
- [ ] Containers reiniciados (`docker compose restart`) voltam ao estado funcional sem perda de dados

## 14. Capturas de ecrã a tirar (para README e Medium)

Durante a verificação, capturar:

1. Dashboard inicial após login, com events count visível
2. Página **List Feeds** mostrando os 4 feeds habilitados
3. Um event detail page com galaxy cluster ATT&CK aplicado manualmente (escolher um event de malware do MalwareBazaar e adicionar tag `misp-galaxy:mitre-attack-pattern="..."`)
4. Página de correlation graph
5. Output de `docker compose ps` no terminal

Guardar em `~/lab/misp/screenshots/` (não commitar — usar apenas no Medium post).

## 15. Riscos e contingências

| Risco | Probabilidade | Mitigação |
|---|---|---|
| MariaDB falha por incompatibilidade de passwords entre `.env` e estado persistido | Média | Se acontecer, apagar `data/mariadb/` e relançar. Acontece quando se muda `.env` após primeiro arranque. |
| Primeira inicialização do MISP timeout antes de "ready" | Baixa | Aumentar healthcheck retries para 20. Logs em `data/misp-logs/`. |
| Feed CIRCL fetch falha por rate limit | Baixa | Fetch é idempotente — re-correr. |
| Disco enche durante feed sync | Média | Monitorizar `df -h` durante primeiro fetch. CIRCL ocupa ~3GB no DB. |
| Containers MISP corrompem em shutdown abrupto | Baixa | `docker compose down` graciosamente antes de reboot do host. |

**Estratégia de fallback** (se até sábado meio-dia o stack não estiver estável):
Simplificar para apenas o parser OSV→MISP em dry-run mode, usando a instância pública de teste do CIRCL para validar a estrutura dos events. Repo permanece público, README documenta o estado real. O CV pode referir o parser como peça principal — é o diferenciador analítico, não o MISP em si.

## 16. Critério de aceitação para commit público

O repo `had-nu/cti-misp-supplychain` (ou nome equivalente) só vai público quando:

1. `.gitignore` confirma exclusão de `.env`, `data/`, `notes.md`, `screenshots/`
2. `.env.example` está limpo (sem secrets reais)
3. `README.md` tem: descrição, arquitectura, quick start, decisões justificadas, roadmap, licença
4. `docker-compose.yml` valida com `docker compose config` sem erros
5. Cold start funcional: a partir do repo recém-clonado, copiar `.env.example` para `.env`, preencher, `docker compose up -d`, esperar, login funciona

Esta SPEC fica também no repo, em `docs/SPEC.md`, como documentação da implementação.

## 17. Próximas iterações (fora desta SPEC)

Documentar no README como roadmap:

- **v0.2** — Parser OSV→MISP (SPEC separada)
- **v0.3** — Galaxy cluster custom para TTPs supply chain CI/CD
- **v0.4** — STIX 2.1 export bridge para OpenCTI
- **v0.5** — Cron-based feed sync + retention policy
- **v1.0** — HTTPS via reverse proxy (Caddy ou Traefik), exposição controlada para uso remoto

---

**Notas operacionais para implementação**:

Imprime esta SPEC ou tem-na aberta num segundo monitor. Marca os checks da secção 13 à medida que avanças. Se algo desviar da SPEC, anota em `notes.md` — vai informar a SPEC v0.2.

Estimativa total de trabalho activo: 3-4 horas. Tempo de relógio incluindo fetch do CIRCL em background: 5-6 horas. O fetch corre sozinho enquanto fazes outra coisa.