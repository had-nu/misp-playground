# Playbook — MISP para Análise CTI (Juniors)

Guia passo-a-passo para qualquer pessoa com conhecimentos básicos de Linux usar esta instância MISP.

---

## Índice

1. [O que é o MISP?](#1-o-que-é-o-misp)
2. [Aceder ao MISP](#2-aceder-ao-misp)
3. [Navegar na Interface](#3-navegar-na-interface)
4. [Consultar Eventos dos Feeds](#4-consultar-eventos-dos-feeds)
5. [Criar um Evento Manual](#5-criar-um-evento-manual)
6. [Usar Galáxias e Tags](#6-usar-galáxias-e-tags)
7. [Correlações e Gráficos](#7-correlações-e-gráficos)
8. [API — Exemplos Práticos](#8-api--exemplos-práticos)
9. [Manutenção Diária](#9-manutenção-diária)
10. [O Que Fazer Quando Algo Corre Mal](#10-o-que-fazer-quando-algo-corre-mal)
11. [Glossário](#11-glossário)

---

## 1. O que é o MISP?

**MISP** (Malware Information Sharing Platform) é uma plataforma open-source para compartilhar e correlacionar Indicadores de Compromisso (IoCs) e inteligência de ameaças (CTI).

Pensa nisto como uma **base de dados colaborativa de ameaças** onde podes:
- Importar IoCs de feeds públicos (CIRCL, URLhaus, etc.)
- Correlacionar automaticamente IoCs entre eventos diferentes
- Enriquecer dados com tags e galáxias (MITRE ATT&CK, etc.)
- Exportar em STIX, JSON, CSV, etc.

### Casos de Uso Comuns

- **OSINT**: Colectar IoCs de fontes públicas e correlacionar com dados internos
- **Dark Web Intel**: Importar leaks/dumps e cruzar com feeds existentes
- **Supply Chain CTI**: Monitorizar ameaças a fornecedores e parceiros
- **Incident Response**: Documentar e partilhar indicadores de incidentes

---

## 2. Aceder ao MISP

### 2.1. Verificar se o MISP está no ar

```bash
# No terminal do servidor
docker compose ps
```

Deverás ver 4 containers com estado `Up`:
```
misp-playground-db-1            healthy
misp-playground-misp-core-1     Up
misp-playground-misp-modules-1  Up
misp-playground-redis-1         healthy
```

### 2.2. Abrir no browser

Abre `http://localhost:8080` no teu browser.

### 2.3. Fazer login

| Campo | Valor |
|-------|-------|
| Email | `admin@local.lab` |
| Password | (a que está no `.env`) |

> **Na primeira vez**, o MISP obriga a mudar a password. Escolhe uma password forte (ex: `openssl rand -hex 16`) e **guarda-a num gestor de passwords**.

### 2.4. O que vês no Dashboard

Após login, vês o dashboard com:
- **Event count**: número de eventos (0 se os feeds ainda não acabaram de importar)
- **Recent events**: últimos eventos criados
- **Galaxy clusters**: clusters de galáxias carregadas

---

## 3. Navegar na Interface

### Menu Principal

```
Event Actions     → gestão de eventos, taxonomias, warninglists
Galaxies          → MITRE ATT&CK, threat actors, etc.
Sync Actions      → feeds (CIRCL, URLhaus, etc.)
Administration    → users, configurações do servidor
```

### Atalhos de Teclado

| Tecla | Acção |
|-------|-------|
| `L` | Ir para lista de eventos |
| `E` | Criar novo evento |
| `?` | Mostrar ajuda |

---

## 4. Consultar Eventos dos Feeds

### 4.1. Ver estado dos feeds

**Sync Actions → List Feeds**

Aqui vês os 4 feeds configurados:

| Feed | Estado esperado |
|------|-----------------|
| CIRCL OSINT Feed | enabled, caching |
| The Botvrij.eu Data | enabled, caching |
| abuse.ch URLhaus | enabled, caching |
| abuse.ch MalwareBazaar | enabled, caching |

### 4.2. Ver eventos importados

**Event Actions → List Events**

Aqui vês todos os eventos importados dos feeds. Usa os filtros:
- **Org**: para filtrar por organização
- **Date**: intervalo de datas
- **Tag**: para filtrar por tag (ex: `tlp:green`)

### 4.3. Forçar fetch manual

Se quiseres forçar a importação imediata:
- **Sync Actions → List Feeds** → botão **"Fetch and store all feed data"**

> O CIRCL tem ~80k eventos. O primeiro fetch demora 1-3 horas.

---

## 5. Criar um Evento Manual

1. **Event Actions → Add Event**
2. Preencher:
   - **Org**: ANDRE_LAB
   - **Distribution**: Your organisation only
   - **Threat Level**: conforme o caso (Low/Medium/High/Undefined)
   - **Analysis**: Initial / Ongoing / Complete
3. Clicar **Submit**
4. Adicionar atributos (IoCs) ao evento:
   - Clicar **Add Attribute**
   - Escolher **Type** (ip-dst, domain, md5, url, etc.)
   - Colar o valor
   - Adicionar **Tags** (ex: `tlp:amber`, `osint:source="twitter"`)
5. **Publish** o evento para ficar visível nas correlações

### Exemplo Prático: Adicionar um IP malicioso

```
Tipo:         ip-dst
Valor:        185.220.101.42
Categoria:    Network activity
Tags:         tlp:red, estimative-language:likelihood-probability="likely"
```

---

## 6. Usar Galáxias e Tags

### 6.1. O que são Galáxias?

Galáxias são matrizes de conhecimento que podes ligar a eventos. As principais:

| Galáxia | Uso |
|---------|-----|
| MITRE ATT&CK | TTPs de adversários |
| Threat Actor | Grupos de ameaça conhecidos |
| Ransomware | Famílias de ransomware |

### 6.2. Ligar uma Galáxia a um Evento

1. Abrir o evento
2. Clicar **Galaxy** → **Add Galaxy**
3. Procurar a galáxia (ex: `mitre-attack-pattern`)
4. Escolher o cluster (ex: `T1071.001 - Application Layer Protocol`)
5. Clicar **Add**

### 6.3. Tags Importantes

As tags mais comuns no contexto CTI:

| Tag | Significado |
|-----|-------------|
| `tlp:red` | Não partilhar |
| `tlp:amber` | Partilhar internamente |
| `tlp:green` | Partilhar com a comunidade |
| `tlp:white` | Público |
| `pap:white` | Pode ser usado publicamente |
| `admiralty-scale:source-reliability="C"` | Fiabilidade média |
| `workflow:state="draft"` | Evento em rascunho |

---

## 7. Correlações e Gráficos

### 7.1. O que são correlações?

Quando dois eventos diferentes contêm o mesmo IoC, o MISP mostra automaticamente a correlação. Isto permite descobrir ligações entre ameaças aparentemente não relacionadas.

### 7.2. Ver correlações

1. Abrir um evento
2. Clicar **View Correlation Graph**
3. Vês um grafo com eventos ligados pelos mesmos IoCs

### 7.3. Interpretar o grafo

- **Nós**: eventos ou atributos
- **Arestas**: IoCs partilhados entre eventos
- **Cores**: diferentes organizações

Se vires um IP que aparece em 3 eventos diferentes de feeds diferentes, isso é um **sinal forte** de que o IP é realmente malicioso.

---

## 8. API — Exemplos Práticos

A API MISP permite automatizar consultas e importações.

### 8.1. Configuração

```bash
# Guardar a API key (está no .env como ADMIN_KEY)
export MISP_KEY="aee19997c0d2f0bb73fd39898858a0fde0392baf"
export MISP_URL="http://localhost:8080"
```

### 8.2. Listar eventos

```bash
curl -s -H "Authorization: $MISP_KEY" \
  -H "Accept: application/json" \
  "$MISP_URL/events" | jq '.response | length'
```

### 8.3. Criar evento + atributo via API

```bash
# Criar evento
EVENT_ID=$(curl -s -X POST -H "Authorization: $MISP_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "Event": {
      "info": "IP suspeito observado em scan",
      "threat_level_id": 2,
      "analysis": 0,
      "distribution": 0,
      "date": "2026-05-22"
    }
  }' "$MISP_URL/events" | jq -r '.Event.id')

echo "Evento criado: $EVENT_ID"

# Adicionar atributo
curl -s -X POST -H "Authorization: $MISP_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "Attribute": {
      "type": "ip-dst",
      "value": "185.220.101.42",
      "category": "Network activity",
      "to_ids": true,
      "distribution": 0
    }
  }' "$MISP_URL/attributes/add/$EVENT_ID" | jq '.Attribute.value'
```

### 8.4. Procurar IoC

```bash
IOC="185.220.101.42"
curl -s -H "Authorization: $MISP_KEY" \
  -H "Accept: application/json" \
  "$MISP_URL/attributes/restSearch/value/$IOC" | jq '.response | length'
# Se >0, o IoC existe na base de dados
```

### 8.5. Listar feeds e forçar fetch

```bash
# Listar feeds
curl -s -H "Authorization: $MISP_KEY" "$MISP_URL/feeds" | jq '.[].Feed | {id, name, enabled}'

# Forçar fetch de todos os feeds
curl -s -X POST -H "Authorization: $MISP_KEY" "$MISP_URL/feeds/fetchFromAllFeeds"
```

---

## 9. Manutenção Diária

### 9.1. Verificar se está tudo a funcionar

```bash
# Containers vivos?
docker compose ps

# Últimos logs (ver se há erros)
docker compose logs --tail 20 misp-core

# Espaço em disco (CIRCL ocupa ~3GB no DB)
df -h ~
```

### 9.2. Actualizações periódicas

```bash
# Actualizar galaxies, taxonomies, objects, warninglists
docker compose exec misp-core /var/www/MISP/app/Console/cake admin updateGalaxies
docker compose exec misp-core /var/www/MISP/app/Console/cake admin updateTaxonomies
docker compose exec misp-core /var/www/MISP/app/Console/cake admin updateObjectTemplates 1
docker compose exec misp-core /var/www/MISP/app/Console/cake admin updateWarningLists
```

> Fazer isto semanalmente para manter as galáxias actualizadas.

### 9.3. Forçar fetch dos feeds

Pela UI: **Sync Actions → List Feeds** → botão "Fetch and store all feed data"

### 9.4. Backup

```bash
# Parar stack
docker compose down

# Backup do volume MariaDB
sudo tar -czvf ~/misp-backup-$(date +%Y%m%d).tar.gz \
  /var/lib/docker/volumes/misp-playground_mariadb_data/

# Backup dos configs
tar -czvf ~/misp-config-backup-$(date +%Y%m%d).tar.gz \
  /home/hadnu/workspace/portfolios/CTI/misp-playground/data/misp-config/

# Reiniciar
docker compose up -d
```

---

## 10. O Que Fazer Quando Algo Corre Mal

### 10.1. "Cannot find database connection"

```bash
# O database.php tem a password errada
docker compose exec misp-core cat /var/www/MISP/app/Config/database.php | grep password
# Se a password não corresponder ao .env, corrigir:
docker compose exec misp-core sed -i "s/PASSWORD_ANTIGA/PASSWORD_NOVA/g" /var/www/MISP/app/Config/database.php
docker compose restart misp-core
```

### 10.2. "CSRF Error" ao fazer login

A password pode ter caracteres especiais (`/`, `+`, `$`). Regenerar com:
```bash
openssl rand -hex 16
```
Actualizar no `.env`, apagar config, reiniciar:
```bash
rm -rf data/misp-config/
docker compose down -v
docker compose up -d
```

### 10.3. MariaDB não arranca

```bash
# Ver logs
docker compose logs db

# Se for erro de permissão ou password, limpar volume e recomeçar
docker compose down -v
docker compose up -d
```

### 10.4. Container restart em loop

```bash
# Ver o que o MISP está a dizer
docker compose logs misp-core --tail 50

# Problema comum: MISP arranca antes do DB estar pronto
# Verificar se o healthcheck do db está a funcionar
docker compose logs db --tail 10
```

### 10.5. Quero recomeçar do zero

```bash
docker compose down -v
rm -rf data/
docker compose up -d
```

---

## 11. Glossário

| Termo | Definição |
|-------|-----------|
| **Atributo** | Um IoC individual (IP, hash, domínio, etc.) |
| **Correlação** | Ligação entre dois eventos que partilham o mesmo IoC |
| **Evento** | Conjunto de atributos que descreve uma ameaça |
| **Feed** | Fonte externa de IoCs (CIRCL, URLhaus, etc.) |
| **Galáxia** | Matriz de conhecimento (MITRE ATT&CK, etc.) |
| **IoC** | Indicator of Compromise — evidência de que um sistema foi comprometido |
| **MISP** | Malware Information Sharing Platform |
| **Organização** | Entidade que publica eventos no MISP |
| **Tag** | Etiqueta para classificar eventos/atributos (ex: tlp:red) |
| **Taxonomia** | Conjunto de tags organizadas por categoria |
| **TTP** | Tactic, Technique, Procedure — como um adversário opera |
| **Warninglist** | Lista de IoCs conhecidos como benignos (RFC1918, etc.) |

---

## 12. Casos de Uso Práticos (CTI)

### UC1 — Cruzar Dark Web Leak com Feeds OSINT

**Cenário**: Encontraste um dump de credenciais num fórum dark web (ex: um paste com 5000 emails:passwords). Queres saber se algum desses IPs/domínios já foi reportado como malicioso nos feeds.

**Passos:**

1. **Criar evento manual** para o leak:
   - **Event Actions → Add Event**
   - Info: `"Leak de credenciais - Forum X - 2026-05"`
   - Threat Level: High
   - Analysis: Initial

2. **Adicionar atributos** — os IPs/domínios do dump:
   - Escolhe os IPs e domínios como `ip-dst` e `domain`
   - Cola os valores (podes adicionar vários de uma vez)
   - Tags: `tlp:red`, `osint:type="leak"`

3. **Publicar** o evento e ver correlações:
   - **View Correlation Graph** — se algum IP já existir nos feeds CIRCL ou URLhaus, aparece automaticamente
   - Isso significa que um IP do teu leak já é conhecido como malicioso — **sinal forte de atividade hostil**

4. **Documentar** no evento:
   - Adicionar galaxy MITRE ATT&CK `T1589.001` (Credential Acquisition)
   - Adicionar tag `estimative-language:likelihood-probability="high"`

**Perguntas para estudo:**
- Quantos eventos dos feeds CIRCL referenciam IPs que também aparecem no teu leak?
- Que outras organizações estão a reportar esses IPs?
- Que tipo de malware está associado a esses IPs?

---

### UC2 — OSINT: Rastrear um Actor de Ameaça Mencionado no Telegram

**Cenário**: Num canal Telegram de CTI, viram que o grupo `APT-C-XX` está a usar um novo domínio de C2. Queres documentar e ver se já há mais informação.

**Passos:**

1. **Procurar o grupo na galáxia:**
   - **Galaxies → List Galaxies** → procurar por `threat-actor`
   - Ver se o grupo já existe. Se não existe, podes sugerir adicionar

2. **Criar evento:**
   - Criar evento com info: `"Novo domínio C2 do grupo APT-C-XX"`
   - Adicionar `domain` como atributo
   - Adicionar tag `tlp:amber`

3. **Cruzar com feeds** usando a API:
   ```bash
   DOMINIO="malicioso.example.com"
   curl -s -H "Authorization: $MISP_KEY" \
     -H "Accept: application/json" \
     "http://localhost:8080/attributes/restSearch/value/$DOMINIO" | \
     jq '.response[].Attribute | {event_id: .event_id, value: .value, type: .type}'
   ```

4. **Se o domínio não existe nos feeds:**
   - É um IoC fresco (zero-day) — documentar como `osint:first-seen`
   - Se existir, vê em que eventos aparece e qual a origem

**Perguntas para estudo:**
- Quantos eventos do CIRCL estão ligados a este actor?
- Que TTPs do MITRE ATT&CK estão associadas?
- Há correlação com outros domínios?

---

### UC3 — Análise de Malware com MalwareBazaar + URLhaus

**Cenário**: O feed MalwareBazaar importou um hash de um malware recente. Queres perceber o comportamento e os IoCs associados.

**Passos:**

1. **Encontrar eventos do MalwareBazaar:**
   - **Event Actions → List Events**
   - Filtro **Org**: ANDRE_LAB (os feeds aparecem como da tua org)

2. **Explorar um evento de malware:**
   - Abrir um evento que contenha um hash (md5/sha1/sha256)
   - Ver os atributos: o MalwareBazaar fornece o hash, tipo de ficheiro, e às vezes tags

3. **Enriquecer manualmente:**
   - Adicionar galaxy `mitre-attack-pattern` (ex: `T1204` — User Execution)
   - Adicionar galaxy `ransomware` se aplicável
   - Verificar no URLhaus se o mesmo hash está associado a URLs de download
   - **Sync Actions → List Feeds** → clicar no URLhaus → "Fetch and store all feed data" (se ainda não está em cache)

4. **Criar correlação cruzada:**
   ```bash
   # Procurar o hash nos dois feeds
   HASH="<sha256_do_malware>"
   curl -s -H "Authorization: $MISP_KEY" \
     "http://localhost:8080/attributes/restSearch/value/$HASH" | \
     jq '.response[].Event | {info: .info, org: .orgc_id, date: .date}'
   ```

**Perguntas para estudo:**
- O hash aparece no MalwareBazaar e no URLhaus? O que isso indica?
- Quantos IPs/domínios diferentes estão associados a este malware?
- Que técnica MITRE ATT&CK está mais associada a este tipo de malware?

---

### UC4 — Supply Chain: Monitorizar um Fornecedor

**Cenário**: A empresa usa o software `ExampleCorp Portal` (um software de gestão documental). Queres monitorizar vulnerabilidades e ameaças relacionadas.

**Passos:**

1. **Criar um saved filter** para `ExampleCorp`:
   - **Event Actions → List Events**
   - Search: `ExampleCorp`
   - Guardar o filtro (se o MISP tiver essa funcionalidade)

2. **Adicionar tags de supply chain**:
   - Criar evento com info: `"Vulnerabilidades ExampleCorp Portal"`
   - Adicionar tag `tlp:green` (podes partilhar com o fornecedor)
   - Adicionar galaxy `vulnerability` com CVE aplicável

3. **Cruzar com feeds CIRCL**:
   - Procurar `ExampleCorp` nos eventos do feed CIRCL:
   ```bash
   curl -s -H "Authorization: $MISP_KEY" \
     "http://localhost:8080/events" | \
     jq '.response[] | select(.Event.info | test("ExampleCorp"; "i")) | {id: .Event.id, info: .Event.info}'
   ```

4. **Criar inteligência accionável**:
   - Se houver CVE, adicionar galaxy `vulnerability` com o CVE
   - Adicionar tag `admiralty-scale:source-reliability="A"` (fonte fiável)
   - Se o fornecedor já lançou patch, adicionar tag `workflow:state="complete"`

**Perguntas para estudo:**
- Quantos eventos relacionados a software de gestão documental existem nos feeds?
- Que outros CVEs partilham a mesma técnica MITRE ATT&CK?
- Como classificarias a exposição da tua empresa a estas vulnerabilidades?

---

### UC5 — Dark Web Intel: Coleção de Leaks

**Cenário**: Recolhes regularmente leaks de fóruns dark web (via manual scraping ou terceiros). Queres organizar a inteligência no MISP.

**Passos:**

1. **Criar uma estrutura consistente**:
   - Usar sempre o mesmo template mental:
     - Event: `"Leak - NomeFonte - YYYY-MM"`
     - Tags: `tlp:red`, `osint:type="leak"`, `pap:red`
     - Galaxy: `threat-actor` se o leak for atribuído a um grupo

2. **Adicionar todos os IoCs**:
   - Emails: tipo `email`
   - IPs: tipo `ip-dst`
   - Domínios: tipo `domain`
   - Passwords: tipo `text` (com flag `to_ids: false` para não gerar correlações falsas)

3. **Analisar correlações**:
   - **View Correlation Graph** — ver que eventos partilham IoCs
   - Se um email dum leak aparece num evento de phishing, isso é uma correlação valiosa

4. **Métricas de colecção**:
   ```bash
   # Quantos eventos de leak criei este mês?
   curl -s -H "Authorization: $MISP_KEY" \
     "http://localhost:8080/events" | \
     jq '[.response[].Event | select(.info | test("Leak"))] | length'
   ```

**Perguntas para estudo:**
- Qual a percentagem de IoCs de leaks que já existem nos feeds CIRCL?
- Que leaks têm maior sobreposição entre si?
- Há algum IP que apareça em leaks diferentes com anos de diferença?

---

### UC6 — Investigação: Correlação Cruzada entre Feeds

**Cenário**: Queres testar o poder de correlação do MISP. Vais pegar num IoC do feed URLhaus e ver se ele aparece também no CIRCL.

**Passos:**

1. **Extrair um IoC do URLhaus**:
   - **Sync Actions → List Feeds** → clicar em URLhaus → "Fetch and store all feed data"
   - Após o fetch, **Event Actions → List Events**
   - Filtrar por eventos recentes do URLhaus
   - Abrir um evento e copiar um atributo (ex: `ip-dst` ou `domain`)

2. **Pesquisar o mesmo IoC no CIRCL**:
   ```bash
   IP="<ip_do_urlhaus>"
   curl -s -H "Authorization: $MISP_KEY" \
     "http://localhost:8080/attributes/restSearch/value/$IP" | \
     jq '.response[].Event | {info: .info, org: .orgc_id, tags: [.Tag[].name]}'
   ```

3. **Interpretar o resultado**:
   - **Cenário A**: O IP existe nos 2 feeds → alta confiança (`tlp:red`, `estimative-language:likelihood-probability="very-likely"`)
   - **Cenário B**: Só num feed → confiança média, investigar mais
   - **Cenário C**: Em nenhum → IoC novo? Ou já expirou?

**Perguntas para estudo:**
- Qual a percentagem de IoCs do URLhaus que também estão no CIRCL?
- Que tipo de IoC tem maior overlap entre feeds?
- Como decides o nível de confiança de um IoC?

---

> **Nota**: Este playbook é um documento vivo. Se encontrares um erro ou omissão, actualiza ou reporta.
