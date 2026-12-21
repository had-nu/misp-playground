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
12. [Casos de uso](#12-casos-de-uso-práticos-cti)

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
- **Exposição de dados**: Trabalhar com avisos sintéticos e metadados minimizados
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

> Usa a conta de administração apenas para configurar o laboratório. Cria uma conta de analista sem privilégios de administração para os exercícios. A imagem pode reaplicar a palavra-passe de `ADMIN_PASSWORD` no arranque. Guarda-a num gestor de palavras-passe.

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

O Compose instala os serviços. A seleção de feeds é manual. Confirma os nomes disponíveis e o acesso exigido por cada fonte antes de os ativar. A tabela descreve a configuração proposta.

| Feed | Estado esperado |
|------|-----------------|
| CIRCL OSINT Feed | ativação manual |
| The Botvrij.eu Data | ativação manual |
| abuse.ch URLhaus | ativação manual |
| abuse.ch MalwareBazaar | ativação manual |

### 4.2. Ver eventos importados

**Event Actions → List Events**

Aqui vês todos os eventos importados dos feeds. Usa os filtros:
- **Org**: para filtrar por organização
- **Date**: intervalo de datas
- **Tag**: para filtrar por tag (ex: `tlp:green`)

### 4.3. Forçar fetch manual

Começa por um feed autorizado e verifica a origem, o formato, o espaço disponível e o estado da tarefa. A cache permite procurar correspondências sem importar os eventos. Para os consultar em **List Events**, importa os dados do feed selecionado e confirma a conclusão da tarefa. Evita importar todos de uma vez.

---

## 5. Criar um Evento Manual

1. **Event Actions → Add Event**
2. Preencher:
   - **Org**: organização local do exercício
   - **Distribution**: Your organisation only
   - **Threat Level**: conforme o caso (Low/Medium/High/Undefined)
   - **Analysis**: Initial / Ongoing / Complete
3. Clicar **Submit**
4. Adicionar atributos (IoCs) ao evento:
   - Clicar **Add Attribute**
   - Escolher **Type** (ip-dst, domain, md5, url, etc.)
   - Colar o valor
   - Adicionar **Tags** (ex: marcação TLP indicada pela fonte)
5. Mantém o evento em rascunho e revê as correlações locais. Antes de publicar, confirma a origem dos dados, a autorização de partilha e a distribuição do evento e de cada atributo.

### Exemplo de treino com um IP reservado para documentação

```
Tipo:         ip-dst
Valor:        192.0.2.42
Categoria:    Network activity
Para IDS:     false
Comentário:   Dado sintético de laboratório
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
4. Escolher o cluster (ex: `T1071.001 - Web Protocols`)
5. Clicar **Add**

### 6.3. Tags Importantes

As tags mais comuns no contexto CTI:

| Tag | Significado |
|-----|-------------|
| `TLP:RED` | Apenas os destinatários individuais. |
| `TLP:AMBER+STRICT` | Só dentro da organização e por necessidade de conhecer. |
| `TLP:AMBER` | Organização e clientes que precisam da informação para se proteger. |
| `TLP:GREEN` | Comunidade relevante, sem divulgação pública. |
| `TLP:CLEAR` | Divulgação sem restrições de TLP, respeitando outros direitos aplicáveis. |
| `workflow:state="draft"` | Evento em rascunho. |

Segue o [TLP 2.0 da FIRST](https://www.first.org/tlp/). Respeita a marcação da fonte e confirma a taxonomia disponível na instância. A classificação de partilha, as permissões de distribuição no MISP e a confiança analítica são decisões distintas.

---

## 7. Correlações e Gráficos

### 7.1. O que são correlações?

O MISP pode correlacionar atributos coincidentes em eventos diferentes, conforme o tipo, a configuração e a visibilidade. Isto permite descobrir ligações entre ameaças aparentemente não relacionadas.

### 7.2. Ver correlações

1. Abrir um evento
2. Clicar **View Correlation Graph**
3. Vês um grafo com eventos ligados pelos mesmos IoCs

### 7.3. Interpretar o grafo

- **Nós**: eventos ou atributos
- **Arestas**: IoCs partilhados entre eventos
- **Cores**: diferentes organizações

Três feeds podem republicar o mesmo relatório. Compara a fonte original, a data, o contexto e a possibilidade de infraestrutura partilhada. Regista o que sustenta a conclusão e o que a pode contrariar.

---

## 8. API — Exemplos Práticos

### 8.1. Chave dedicada

Se alguma chave publicada anteriormente foi usada, revoga-a na instância, verifica os registos de utilização e substitui-a nos clientes autorizados. Remove a antiga variável `ADMIN_KEY` do ambiente. O histórico do Git e as cópias antigas podem reter o valor.

No perfil da conta de analista, abre **Auth keys**. Cria uma chave só de leitura com prazo de validade. Guarda-a no gestor de palavras-passe. Usa uma chave distinta, com permissão de escrita limitada à organização do laboratório, apenas no exercício 8.3.

O cliente [misp-api.sh](misp-api.sh) pede a chave sem a mostrar. Lê o cabeçalho pela entrada padrão do curl e só contacta o MISP local. Funciona a partir de Fish ou Bash com `bash`, `curl` e `jq` instalados. Não uses rastreio de comandos nem partilhes os resultados sem revisão.

### 8.2. Consultar até 20 eventos visíveis

```sh
bash misp-api.sh events
```

### 8.3. Criar um evento sintético e um atributo

Passo opcional com escrita. Cada execução cria um rascunho local limitado à organização. O IP de documentação tem `to_ids=false`. Se a segunda operação falhar, revê o evento já criado antes de repetir.

```sh
bash misp-api.sh demo
```

### 8.4. Procurar um atributo

```sh
bash misp-api.sh search 192.0.2.42
```

A consulta usa `POST /attributes/restSearch` e devolve até 50 ocorrências. Uma resposta vazia significa que a consulta não encontrou correspondências visíveis. Erros de autenticação ou formato exigem diagnóstico.

### 8.5. Listar feeds

```sh
bash misp-api.sh feeds
```

Usa a interface do ponto 4 para importar dados autorizados. Consulta o [guia da API MISP](https://www.circl.lu/doc/misp/automation/).

---

## 9. Manutenção Diária

### 9.1. Verificar se está tudo a funcionar

```bash
# Containers vivos?
docker compose ps

# Últimos logs (ver se há erros)
docker compose logs --tail 20 misp-core

# Espaço livre na pasta de trabalho
df -h .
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

### 9.3. Atualização dos feeds

Aplica a sequência do ponto 4 a cada fonte. Confirma a hora da última importação concluída.

### 9.4. Cópia de segurança

Executa estes passos na raiz do projeto. Reserva espaço para a base de dados e os ficheiros. Suspende quaisquer processos externos que escrevam no laboratório. O primeiro comando interrompe a interface e os trabalhadores do MISP. O serviço `db` deve permanecer ativo.

```sh
docker compose stop misp-core
sh backup.sh
```

O script cria uma pasta privada em `backups/`, exporta a base de dados com [mariadb-dump](https://mariadb.com/docs/server/clients-and-utilities/backup-restore-and-import-clients/mariadb-dump), arquiva `.env`, `docker-compose.yml` e `data/`, e verifica as somas SHA-256. Se aparecer `INCOMPLETO`, preserva o original e corrige a causa da falha. Se faltar acesso a ficheiros, pede ao responsável do sistema uma cópia com as permissões adequadas. Evita alterações recursivas de permissões.

Para retomar o serviço existente, mesmo após uma falha da cópia, usa o comando seguinte. Se estiveres a tratar de uma credencial exposta, resolve primeiro a configuração antiga para evitar reaplicá-la.

```sh
docker compose start misp-core
```

Guarda a cópia cifrada fora da pasta de trabalho. O arquivo contém segredos e pode incluir logs. Numa instalação anterior, preserva também eventuais chaves GPG em `/var/www/MISP/.gnupg` antes de recriar o contentor. Esse diretório não está nos volumes deste projeto.

**Teste de restauro.** Usa outra máquina isolada ou um projeto Compose com nome, porta, diretório e volume próprios. Na pasta da cópia, verifica `sha256sum -c SHA256SUMS`. Extrai o arquivo para um diretório vazio. Revê os segredos, a configuração e as permissões antes de iniciar apenas a base de dados. Importa `database.sql` numa base vazia. Só então inicia a aplicação e compara eventos, atributos e anexos com a origem. Regista a data e o resultado. Uma soma válida só confirma a integridade dos ficheiros.

---

## 10. O Que Fazer Quando Algo Corre Mal

Começa por verificações sem alteração dos dados. Os logs antigos podem conter credenciais. Lê-os localmente e oculta dados sensíveis antes de pedir ajuda.

```sh
sh lab.sh check
docker compose ps -a
docker compose logs --tail 30 db misp-core
df -h .
```

### 10.1. Ligação à base de dados

Confirma que `db` está saudável e que o nome do projeto é o habitual. Compara em privado a configuração inicial e a atual. Alterar `.env` não muda a palavra-passe de uma base já inicializada. Recupera o segredo correto no gestor ou planeia uma rotação coordenada, com uma cópia verificada. Nunca imprimas o ficheiro de configuração.

### 10.2. Erro CSRF

Usa sempre `http://localhost:8080`. Confirma a hora do sistema, limpa apenas os cookies desta origem e inicia uma nova sessão. Verifica a persistência de `data/misp-config` e o estado do Redis. Preserva as chaves e o salt.

### 10.3. MariaDB indisponível

Verifica o espaço livre, os logs, as permissões e o volume associado ao projeto. Se houver suspeita de corrupção, preserva uma cópia a frio do volume antes de tentar recuperar os dados numa instância separada.

### 10.4. Reinícios sucessivos

Confirma a ordem de arranque e o estado do Redis e da MariaDB. Distingue uma primeira inicialização demorada de uma falha repetida. Revê a última alteração antes de reiniciar.

### 10.5. Laboratório novo

Usa outra pasta, outro nome de projeto e outro volume. Mantém a instância original intacta. A porta 8080 tem de estar livre no host para arrancar a segunda cópia.

---

## 11. Glossário

| Termo | Definição |
|-------|-----------|
| **Atributo** | Um IoC individual (IP, hash, domínio, etc.) |
| **Correlação** | Ligação entre dois eventos que partilham o mesmo IoC |
| **Evento** | Conjunto de atributos que descreve uma ameaça |
| **Feed** | Fonte externa de IoCs (CIRCL, URLhaus, etc.) |
| **Galáxia** | Matriz de conhecimento (MITRE ATT&CK, etc.) |
| **IoC** | Observação que pode indicar comprometimento e requer contexto |
| **MISP** | Malware Information Sharing Platform |
| **Organização** | Entidade que publica eventos no MISP |
| **Tag** | Etiqueta para classificar eventos/atributos (ex: tlp:red) |
| **Taxonomia** | Conjunto de tags organizadas por categoria |
| **TTP** | Tactic, Technique, Procedure — como um adversário opera |
| **Warninglist** | Lista de valores que exigem atenção a possíveis falsos positivos |

---

## 12. Casos de Uso Práticos (CTI)

### UC1 — Avaliar uma exposição de credenciais

O exercício usa apenas dados sintéticos. Uma fonte reporta uma exposição que menciona `fornecedor.example` e `192.0.2.42`.

1. Cria um evento privado de treino com a referência do relatório fictício e a data da observação.
2. Adiciona o domínio e o IP como atributos de teste sem os enviar para IDS. Mantém o evento em rascunho.
3. Procura sobreposições e identifica a fonte original de cada observação.

Que evidência distinguiria infraestrutura do fornecedor de infraestrutura do atacante? Que medida de proteção seria proporcional à informação disponível?

### UC2 — Avaliar uma alegação de comando e controlo

Um canal público atribui um domínio a um grupo. Usa `c2.example` para representar o domínio. Não o abras.

```sh
bash misp-api.sh search c2.example
```

Regista a alegação e a respetiva fonte. A ausência de resultados pode decorrer da cobertura dos feeds ou da visibilidade da conta. Que evidência independente seria necessária antes de associar o grupo ao evento?

### UC3 — Correlacionar metadados de malware

Seleciona um SHA-256 já presente num evento autorizado e procura o valor no MISP com o comando do ponto 8.4. Não descarregues amostras. Compara os metadados disponíveis em MalwareBazaar e URLhaus, se as fontes estiverem ativas. Distingue a identificação de um ficheiro da execução desse ficheiro num sistema. Associa uma técnica ATT&CK apenas quando houver evidência do comportamento.

### UC4 — Monitorizar um fornecedor

Pesquisa `ExampleCorp Portal` em **List Events**. Regista produto, versão, origem do aviso e data. Compara a versão afetada com o inventário de treino antes de recomendar uma atualização. Que informação falta para estimar a exposição? Quem pode receber o relatório segundo as restrições da fonte?

### UC5 — Minimizar dados sensíveis

Simula dois avisos de exposição com o mesmo identificador fictício de incidente. Regista a referência, a data, o número agregado de contas afetadas e a ação recomendada. Exclui palavras-passe, tokens, endereços pessoais, hashes de credenciais e ficheiros de origem. Desativar a opção IDS não oculta um atributo.

Consegues identificar relatórios duplicados sem armazenar dados pessoais? Define quem pode consultar a análise e quando deve ser eliminada.

### UC6 — Verificar a independência das fontes

Pesquisa o mesmo valor em dois feeds autorizados. Compara as datas de observação e publicação, a entidade que recolheu o dado e as referências citadas. Se os dois feeds reproduzem um único relatório, conta uma fonte primária. Documenta uma explicação alternativa e a próxima verificação.

Termina cada caso com uma conclusão curta, o nível de confiança justificado, a ação recomendada e os limites de partilha.
