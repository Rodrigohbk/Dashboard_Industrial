# 📘 Relatório de Consolidação do SDLC e Estado Atual — Data Historian VHP

**Metodologia:** Ágil (Scrum adaptado) + SDLC clássico  
**Versão do Incremento Atual:** `2.1.0` (Comandos Setoriais em Produção via HTTP SQL)  
**Status:** Frente A (Infra/Coleta/Bot Auth) e Frente B (Consultas Setoriais) operacionais; relatórios agendados e comandos analíticos em evolução.

---

## 1. 🎯 Alinhamento entre Planejamento (Sprint 0/Backlog) e Produção

| Frente / Épico | Planejado Originalmente | Consolidado em Produção (Fluxo + Compose) | Status |
| :--- | :--- | :--- | :--- |
| **Infraestrutura Docker** | 4 containers + rede isolada + healthchecks + bind mounts | ✅ `influxdb3-core`, `nodered`, `grafana`, `influxdb3-explorer`; `caddy` em profile `futuro`; rede `monitoring-net`; volumes em `./data/*` | ✅ Concluído |
| **Segurança de Credenciais** | Remover senhas hardcoded, usar `.env` e `.gitignore` cirúrgico | ✅ `NODE_RED_CREDENTIAL_SECRET`, `GF_SECURITY_ADMIN_PASSWORD`, `TELEGRAM_BOT_TOKEN`, `INFLUXDB_TOKEN` via `.env`; `Token.txt` deletado | ✅ Concluído |
| **Auth Bot Telegram** | Whitelist para 20–50 gestores em conversa privada | ✅ `config/autorizados.yaml` lido via `js-yaml` no `settings.js` (`globalContext`); `S2: Auth Guard` bloqueia não autorizados | ✅ Concluído |
| **Comandos Básicos** | `/start`, `/ajuda` em MarkdownV2 | ✅ Implementados com escape rigoroso e atualizados com lista de comandos setoriais | ✅ Concluído |
| **Comandos Setoriais** | `/caldeira`, `/moenda`, `/fabrica`, `/gerador` (inicialmente como placeholders) | ✅ **Implementados com consulta SQL real no InfluxDB e formatação mobile-first** | ✅ Concluído (Incremento 2.1) |
| **Comando `/painel`** | Snapshot geral dos 6 blocos | ⏳ Placeholder ("Em desenvolvimento") | 🔄 Backlog |
| **Comandos Analíticos** | `/historico` e `/indicadores` | ⏳ Placeholders; dependem de definição de KPIs/ladder no CLP | 🔄 Backlog (Fase 2) |
| **Relatórios Automáticos de Turno** | 3 crons (15:00, 00:00, 06:00) + broadcast | ⏳ Ainda não implementados no fluxo atual (será a próxima etapa da Frente B) | 🔄 Em andamento |

---

## 2. 🧠 Decisões Arquiteturais e Aprendizados (ADRs & Lições Aprendidas)

### 2.1. Acesso a Dados: HTTP Request Direto + API SQL v3
*   **Problema:** `node-red-contrib-influxdb3` é write-only. O pacote `node-red-contrib-influxdb3-read` apresentou falhas (`No SQL query provided`, `AxiosError`) e instabilidade na leitura de payload.
*   **Decisão:** Abandonar o nó de leitura de terceiros e usar o nó nativo **`http request`** com `POST` para `http://influxdb3-core:8181/api/v3/query_sql`.
*   **Implementação atual:**
    *   `ret: "txt"` + `JSON.parse` defensivo no nó de formatação.
    *   Body JSON: `{ db: 'vhp_mvp', q: sql, format: 'json' }`.
    *   Header: `Authorization: Bearer ${INFLUXDB_TOKEN}` (variável injetada no `docker-compose.yml` no serviço `nodered` e lida via `env.get('INFLUXDB_TOKEN')`).
    *   Preservação de `msg.chatId` antes de sobrescrever `msg.payload`.
*   **Lição de Infra:** Containers conversam por nome de serviço (`influxdb3-core:8181`), nunca `localhost`.

### 2.2. Consulta SQL no InfluxDB 3 Core
*   **Limite de arquivos Parquet:** O InfluxDB 3 Core limita a consulta a ~432 arquivos Parquet. Por isso, toda query inclui obrigatoriamente `WHERE time >= now() - INTERVAL '1 hour'`.
*   **Função de agregação:** Uso de `SELECTOR_LAST("Coluna", time)['value'] AS alias` combinado com `MAX(time) AS ultima_coleta`. Isso permite obter o último valor não-nulo de cada variável independentemente, em uma única linha de resultado.
*   **Discrepância Schema vs CSV:**
    *   Alguns campos no banco não possuem espaço no final (`Concessionaria.Potencia`, `Fabrica.TotalizadorMelFinalEND.Vazao`), diferente do CSV original.
    *   Foram adicionadas variáveis não previstas inicialmente na PoC, como `Fabrica.CaldoMoenda.Vazao` e totalizadores associados.

### 2.3. UX Mobile-First e Formatação MarkdownV2
*   **Escape rígido:** Função `esc()` centralizada para os 18 caracteres reservados (`_ * [ ] ( ) ~ \` > # + - = | { } . !`), usando barra dupla no JS (`\\!`, `\\.`).
*   **Hierarquia visual:** Uso de **blockquotes** do Telegram (`>`) para indentar itens de dados, além de emojis por seção (`🔥`, `♨️`, `💧`, `⚡`, etc.) e negrito nos valores.
*   **Conversão de tempo:** Armazenamento UTC → formatação `America/Sao_Paulo` com `Intl.DateTimeFormat('pt-BR', ...)`, exibida uma única vez no topo (`⏱️ Coleta: ...`). Correção defensiva: se a string ISO não terminar com `Z` ou offset, adiciona-se `Z`.
*   **Regra BR-01 (cores invertidas):** `fmtStatus()` retorna `🔴 PRODUZINDO` para `>= 0.5` e `🟢 INATIVO` para `< 0.5`.
*   **Limite de 4096 caracteres:** O comando `/fabrica` já implementa divisão em **2 mensagens sequenciais** (`1/2` processo/centrífugas e `2/2` totalizadores) via `node.send(msg1); node.send(msg2); return null;`.

### 2.4. Tratamento de Erros e Confiabilidade no Fluxo
*   **Fim do loop de Catch:** O `catch` global causava `Message exceeded maximum number of catches`. Foi removido; o tratamento de erro agora é **inline** dentro de cada nó `Format` (verificando `msg.error`, `statusCode >= 400`, falha de `JSON.parse` ou ausência de dados), enviando um cartão de erro pelo Telegram.
*   **Saída de erro do Sender:** O nó `S6: Sender` tem `haserroroutput: true` (2 saídas) — sucesso segue para log/auditoria, erro segue direto para Debug, sem realimentar catch.
*   **Fallback de dados vazios:** Se `rows.length === 0` ou `!rows[0].ultima_coleta`, envia aviso amigável (`Sem dados nas últimas leituras.`).

---

## 3. 📊 Cobertura de Variáveis nos Comandos Setoriais (101 campos)

| Setor | Variáveis coletadas na query | Destaques do escopo implementado |
| :--- | :---: | :--- |
| **Caldeira** | 27 | Pressão Master, Vapor Saída/Escape/Superaquecido, Bálo, Desaerador, Águas Bruta/Entrada/Abrandada, Redutora, Totalizadores + `ANT` |
| **Moenda** | 10 | Rotação VPM, Primeiro Acionamento, Desfibrador, Status operação (BR-01), Embebição (temp/vazão/níveis), Totalizador + `ANT` |
| **Fábrica** | 43 | 12 status individuais (BMA 01–06, KONT 01–06), PH, Brix, níveis/vazões (Caldo Moenda, Dosado, Clarificado, Filtrado, Xarope, Mel Final, Lodo), Totalizadores + `END`/`ANT` |
| **Gerador + Concessionária** | 21 | G1 e G2 (RPM, tensão, corrente, freq, potência), G1+G2, Concessionária, Totalizadores G1/G2/G1+G2 + `ANT` |

> **Nota de manutenção:** Os nós `Format` contêm logs temporários de diagnóstico (`node.log('[SETOR] Format executou')`) para validação; devem ser removidos após homologação.

---

## 4. 🧪 Marcos do Ciclo de Desenvolvimento (SDLC)

1.  **Planejamento & Requisitos:** Definição de 20–50 gestores, 3 turnos (15h/00h/06h), comandos somente leitura, formato MarkdownV2, BR-01 (cores invertidas) e BR-02 (total do turno vs. dia).
2.  **Design/Arquitetura:** Topologia de Agregação (leitura exclusiva no CLP Mestre 231), isolamento Docker e Long Polling para Telegram.
3.  **Construção Frente A:** Subida dos containers, reestruturação de pastas (`data/`, `config/`, `scripts/`, `docs/`), whitelist YAML, bot respondendo `/start`.
4.  **Spike/Prova de Conceito Frente B:** Superação de erros 401 (token) e falhas do `influxdb3-read`; adoção de `http request` + `SELECTOR_LAST`; validação da PoC da Caldeira com 3 variáveis.
5.  **Incremento Atual (Produção):** Expansão validada para os 4 setores (`/caldeira`, `/moenda`, `/fabrica`, `/gerador`) com formatação rica, tratamento de erro inline e resposta multi-mensagem na Fábrica.
6.  **Documentação:** Consolidação de README, ARQUITETURA, GLOSSÁRIO, MANUTENÇÃO, MAPA_VARIAVEIS, PADROES_CODIGO, REDE_E_FIREWALL, GUIA_GESTOR e POPs 001–006.

---

## 5. 📌 Próximos Passos Sugeridos (Backlog Atualizado)

Para fechar a **Frente B (MVP Completo do Bot)**:
1.  **Testar e Homologar os 4 comandos setoriais** no Telegram (incluindo o `/fabrica` com 2 mensagens).
2.  **Remover logs temporários** (`node.log`) dos nós `Format`.
3.  **Implementar o Agendador de Turnos (S7):**
    *   Crons: `0 15 * * *`, `0 0 * * *`, `0 6 * * *` (`America/Sao_Paulo`).
    *   Calcular janela do turno (`inicio_iso` / `fim_iso`) e iterar sobre todos os `chat_id` ativos da whitelist.
    *   Reutilizar os mesmos blocos de consulta/formatacão setoriais (ou consolidado) para montar o relatório de fechamento.
4.  **Atualizar `CHANGELOG.md` para `v2.1.0`** e registrar a decisão arquitetural do uso de `http request` + `SELECTOR_LAST` no `ARQUITETURA.md`.
5.  **Implementar `/painel`** (opcional no MVP, se o tempo permitir): versão resumida com snapshot dos 4 setores em uma ou duas mensagens.

---

## 6. 🧾 Ações Práticas para o Repositório

Para manter a documentação sincronizada com a produção:
*   Salvar este relatório em `docs/RELATORIO_SDLC.md`.
*   Atualizar `CHANGELOG.md` com a entrada `[2.1.0]`.
*   Adicionar no `docs/ARQUITETURA.md` uma subseção **"Estratégia de Consulta SQL no InfluxDB 3 Core"** descrevendo `SELECTOR_LAST`, janela de `1 hour` (limite Parquet) e `http request`.
*   Confirmar que o `.env` de produção está com `INFLUXDB_TOKEN` preenchido e que o `.gitignore` cobre `data/`, `.env` e credenciais.