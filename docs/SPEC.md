# SPEC — MISP Self-Hosted Lab para Supply Chain CTI

**Versão:** 0.1
**Autor:** André Ataíde
**Data:** 2026-05-21
**Estado:** requisitos do laboratório local. Usa o [README](../README.md) para a instalação e o [playbook](../PLAYBOOK.md) para a operação.

---

## 1. Objectivo

Levantar uma instância MISP local, reproduzível, com persistência de dados, preparada para consultar quatro feeds OSINT públicos relevantes para análise supply chain. A instância serve dois propósitos:

1. Ambiente de trabalho para análise CTI futura (whitepaper TeamPCP, monthly briefs).
2. Plataforma destino do parser OSV→MISP (entregável separado, fora desta SPEC).

Esta SPEC cobre apenas o levantamento da plataforma MISP e a configuração de feeds. O parser tem SPEC própria.

## 2. Fora do Escopo

Esta primeira iteração não cobre:

- Galaxy clusters customizados
- Integração com OpenCTI ou STIX export pipelines
- Exposição externa (HTTPS público, certificados Let's Encrypt)
- Sincronização entre instâncias MISP (server-to-server sync)
- Gestão centralizada de identidades

São iterações posteriores, não bloqueiam este entregável.

## 3. Ambiente alvo

- **Host**: Garuda Linux (Arch-based)
- **Container runtime**: Docker + docker-compose v2
- **Network**: bind apenas a `127.0.0.1` com HTTP para uso local num host de confiança
- **Storage**: volume Docker nomeado para MariaDB e montagens em `./data/` para o MISP
- **Recursos mínimos**: 4GB RAM disponível para o stack, 20GB disco livre

Pré-requisitos no host (confirmar antes de começar):
```
docker --version              # >= 28.0 recomendado
docker compose version        # >= 2.20
free -h                       # >= 4GB livre
df -h ~                       # >= 20GB livre em $HOME
```

## 4. Arquitectura

Quatro containers, todos numa rede Docker bridge com saída de rede:

```
┌─────────────────────────────────────────────┐
│  misp-core         (web UI, port 80→8080)   │
│  ├─ nginx + PHP                             │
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

## 5. Estrutura e persistência

A raiz do repositório contém a definição do Compose, o modelo de ambiente e os scripts de apoio. A base de dados reside no volume nomeado `mariadb_data`. A pasta `data/` contém `misp-files`, `misp-config`, `misp-logs` e `misp-certs`. Preserva o nome do projeto ao atualizar uma instalação. O volume físico pode ter o prefixo do projeto.

## 6. Imagens

As versões aplicáveis estão em [docker-compose.yml](../docker-compose.yml). A referência de implementação é o [MISP Docker usado para a versão 2.5.38](https://github.com/MISP/misp-docker/tree/ebc16172bfd9ea271279772ca412820c368c368e). Avalia novas versões numa cópia isolada, incluindo alterações de arquitetura, volumes e migrações de esquema.

## 7. Configuração e segredos

Usa [o modelo do ambiente](../.env.example). Em instalações novas, `sh lab.sh init` cria uma configuração privada. Em instalações existentes conserva os valores originais até planear a rotação. A [configuração da imagem](https://github.com/MISP/misp-docker/blob/ebc16172bfd9ea271279772ca412820c368c368e/core/files/configure_misp.sh) pode reaplicar credenciais durante o arranque.

A geração automática da chave de administração, a impressão de credenciais em texto simples durante a configuração e a configuração automática de GPG ficam desativadas. Revoga manualmente chaves antigas que possam ter sido divulgadas.

## 8. Controlos de arranque

- A [interpolação obrigatória do Compose](https://docs.docker.com/reference/compose-file/interpolation/) interrompe a configuração se um campo necessário estiver em falta ou vazio.
- O único mapeamento de portas do Docker deve ser `127.0.0.1:8080:80`. Base de dados, Redis e módulos não publicam portas no host.
- A MariaDB e o Redis têm verificações de saúde. O Redis exige uma resposta `PONG` autenticada e recebe a configuração pela entrada padrão. A palavra-passe não integra a linha de comando.
- O estado de arranque dos módulos não atesta que o enriquecimento funciona. Confirma a disponibilidade na interface.

## 9. Permissões e cópias

Restringe `.env` ao proprietário e preserva as permissões dos dados persistentes. Não alteres proprietários em massa. Segue o [procedimento de cópia](../PLAYBOOK.md#94-cópia-de-segurança) antes de qualquer migração. Protege também os chaveiros externos que uma instalação anterior possa ter usado.

## 10. Arranque e diagnóstico

Depois de preparar o ambiente, executa `sh lab.sh check` e `sh lab.sh up`. Valida com `docker compose ps -a`. Se a base de dados não responder, preserva o volume e investiga credenciais, espaço e permissões. Mantém os logs no host.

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
7. **Event Actions → List Warninglists → Update Warninglists** — ativa as listas relevantes para o exercício e investiga as correspondências.

## 12. Feeds

Seleciona as quatro fontes propostas no README consoante a disponibilidade e a autorização. Começa por uma fonte, verifica se precisas de autenticação, distingue cache de importação e confirma o estado da tarefa. Regista lacunas de cobertura. Evita importar amostras e segredos.

## 13. Critérios de aceitação

- [ ] `sh lab.sh check` confirma a configuração local sem revelar credenciais.
- [ ] Os quatro serviços estão em execução e as verificações de saúde da MariaDB e do Redis passam.
- [ ] A interface abre em `http://localhost:8080` e permite autenticação com a conta configurada.
- [ ] Uma chave de leitura de uma conta de analista permite pesquisar dados de teste.
- [ ] As taxonomias, as galáxias e as listas de aviso necessárias estão disponíveis.
- [ ] Estão registadas a proveniência e as limitações dos feeds ativados.
- [ ] Um exercício com dados sintéticos demonstra correlação sem partilha externa.
- [ ] Os eventos e anexos persistem após reinício. Uma cópia foi restaurada em ambiente separado.

## 14. Capturas de ecrã a tirar (para README e Medium)

Durante a verificação, capturar:

1. Dashboard inicial após login, com events count visível
2. Página **List Feeds** mostrando os 4 feeds habilitados
3. Um event detail page com galaxy cluster ATT&CK aplicado manualmente (escolher um event de malware do MalwareBazaar e adicionar tag `misp-galaxy:mitre-attack-pattern="..."`)
4. Página de correlation graph
5. Output de `docker compose ps` no terminal

Guarda as capturas em `screenshots/`, fora do controlo de versões. Só publica exemplos revistos e sanitizados, sem dados pessoais, segredos ou detalhes de infraestrutura privada.

## 15. Riscos e contingências

| Risco | Medida |
| --- | --- |
| Chave incluída num exemplo | Revogar, rever utilização e substituir nos clientes autorizados. |
| Credenciais divergentes | Recuperar a configuração funcional. Planear rotação coordenada sem apagar dados. |
| Falha no arranque | Confirmar diagnósticos e integridade do volume antes de qualquer alteração. |
| Limites de um feed | Suspender novas tentativas até ao intervalo autorizado. |
| Falta de espaço | Interromper importações e preservar os dados. |

## 16. Critério de aceitação para commit público

Revê os ficheiros preparados para commit. Exclui segredos, cópias, logs e dados locais. Valida o Compose com dados de teste. Distingue sempre os testes de configuração de um ensaio completo de instalação.

## 17. Próximas iterações (fora desta SPEC)

Documentar no README como roadmap:

- **v0.2** — Parser OSV→MISP (SPEC separada)
- **v0.3** — Galaxy cluster custom para TTPs supply chain CI/CD
- **v0.4** — STIX 2.1 export bridge para OpenCTI
- **v0.5** — Cron-based feed sync + retention policy
- **v1.0** — HTTPS via reverse proxy (Caddy ou Traefik), exposição controlada para uso remoto
