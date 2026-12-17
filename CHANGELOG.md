---

# 📜 Histórico de Alterações (Changelog)

Todas as mudanças notáveis neste projeto serão documentadas neste arquivo.

O formato é baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.0.0/),
e este projeto adere ao [Versionamento Semântico](https://semver.org/lang/pt-BR/).

---

## [Não Lançado]
### Planejado para a próxima versão
- ⏰ **Bot (Agendador S7):** Implementação dos relatórios automáticos de fechamento de turno (crons às 15:00, 00:00 e 06:00 em `America/Sao_Paulo`) com broadcast para todos os gestores da whitelist.
- 🤖 **Bot (Comandos):** Implementação do `/painel` (snapshot consolidado) e evolução de `/historico` e `/indicadores` (dependentes de rotinas em ladder no CLP).
- 🧹 **Refatoração:** Remoção dos logs temporários de diagnóstico (`node.log('[SETOR] Format executou')`) após homologação.
- 📊 **Grafana:** Criação dos dashboards de OEE, estabilidade operacional e Eficiência Global.
- 🖼️ **Telegram:** Envio de relatórios em formato de imagem (gráficos gerados via Grafana Image Renderer).
- 🌐 **Infraestrutura:** Ativação do perfil `futuro` do Caddy (HTTPS local via `historico.alianca` + GPO) e regra Outbound no Sophos.

---

## [2.1.0] - 2026-12-17
### 🚀 Adicionado
- **Comandos Setoriais com Consulta SQL Real:** Implementação completa das respostas dinâmicas para `/caldeira` (27 vars), `/moenda` (10 vars), `/fabrica` (43 vars) e `/gerador` + Concessionária (21 vars), totalizando **101 campos** consultados em `vhp_mvp`.
- **Arquitetura de Consulta HTTP Nativa:** Substituição do nó de leitura de terceiros por `http request` (`POST` para `http://influxdb3-core:8181/api/v3/query_sql`) com corpo JSON `{ db, q, format: 'json' }`.
- **Agregação Inteligente (`SELECTOR_LAST`):** Uso de SQL nativo do InfluxDB 3 Core para extrair o último valor não-nulo de cada coluna independentemente, dentro da janela de `1 hour` (respeitando o limite de arquivos Parquet do banco).
- **Tratamento de Erro Inline no Telegram:** Cartões de erro amigáveis enviados diretamente ao gestor em caso de HTTP 4xx/5xx, falha de `JSON.parse` ou ausência de dados, contornando o antigo loop de `catch`.
- **Divisão Automática de Mensagens:** O comando `/fabrica` divide a resposta em 2 mensagens sequenciais (`1/2` Processo e Centrífugas; `2/2` Totalizadores) via `node.send()`, respeitando o limite de 4.096 caracteres do Telegram.
- **UX Mobile-First Avançada:** Uso de *blockquotes* (`>`) do MarkdownV2 para hierarquia visual, agrupamento por emojis, unidades explícitas e conversão de timestamp UTC para `America/Sao_Paulo` exibida uma única vez no topo.
- **Relatório de Consolidação SDLC:** Documentação do estado da arte da engenharia de software, ADRs e lições aprendidas (alinhamento Planejamento × Produção).
- **Novo POP-007 — Manutenção de Variáveis de Coleta (Incluir, Alterar e Excluir):** Procedimento operacional documentando o ciclo de vida completo de variáveis Modbus (mapeamento no CSV do supervisório, cálculo do Offset FERTRON, cadastro na função de sequência, query SQL, formatação no bot e validação cruzada com o supervisório físico).

### 🔄 Modificado
- **`/start` e `/ajuda`:** Atualizados para apresentar os 9 comandos ativos (`/start`, `/ajuda`, `/painel`, `/historico`, `/indicadores`, `/caldeira`, `/moenda`, `/fabrica`, `/gerador`) com formatação revisada.
- **`docker-compose.yml`:** Inclusão da variável de ambiente `INFLUXDB_TOKEN=${INFLUXDB_TOKEN}` no serviço `nodered`, garantindo autenticação segura sem token hardcoded no fluxo.
- **`S6: Sender`:** Habilitada a saída de erro dedicada (`haserroroutput: true`), isolando falhas de envio para auditoria sem realimentar o nó `catch`.
- **Catálogo de Variáveis:** Atualização das queries para refletir o schema real do banco, corrigindo divergências de nomenclatura em relação aos CSVs originais.
- **Suite de POPs:** Consolidada em 7 documentos numerados (`POP-001` a `POP-007`), cobrindo operação básica, recuperação de desastres, troca de tokens, migração, whitelist, troubleshooting e manutenção de variáveis.

### 🔧 Corrigido
- **Regra de Negócio BR-01:** Aplicação da convenção invertida de status da usina (`🔴 PRODUZINDO` quando `status >= 0.5` e `🟢 INATIVO` quando `status < 0.5`) nos comandos `/moenda` e `/fabrica` (centrífugas BMA/KONT).
- **Loop de Erros (`Message exceeded maximum number of catches`):** Eliminação do ciclo de captura infinita causado pelo `catch` global acoplado ao sender.
- **Divergência de Schema CSV × Banco:** Ajuste de colunas sem espaço final (`Concessionaria.Potencia`, `Fabrica.TotalizadorMelFinalEND.Vazao`) e inclusão de variáveis reais de processo (`Fabrica.CaldoMoenda.Vazao` e totalizadores associados).
- **Instabilidade do `node-red-contrib-influxdb3-read`:** Abandono do pacote de leitura que retornava `No SQL query provided` / `AxiosError`, migrando para a API HTTP nativa do InfluxDB 3 Core.
- **Autenticação HTTP 401:** Resolução do erro `"the request was not authenticated"` com envio do header `Authorization: Bearer <token>` a partir da variável de ambiente.

---

## [2.0.0] - 2026-12-10
### 🚀 Adicionado
- **Integração com o Bot do Telegram:** O Node-RED agora atua como um bot de comunicação assíncrona (via Long Polling), permitindo o envio de relatórios e comandos sem expor portas da rede industrial.
- **Controle de Acesso (Whitelist):** Implementação de arquivo `config/autorizados.yaml` para restringir o uso do bot apenas a gestores autorizados.
- **Documentação de API:** Inclusão de diagramas de arquitetura em Mermaid (IT/OT) e novo README focado em portfólio.
- **Scripts de Manutenção:** Criação dos arquivos `reiniciar_bot.bat` e `validar_autorizados.bat`.
- **Novos POPs (Procedimentos Operacionais Padrão):**
  - POP-005 — Adicionar ou Remover Gestor.
  - POP-006 — Solução de Problemas no Bot do Telegram.
- **Padrões de Código:** Criação do `PADROES_CODIGO.md` documentando as regras de JavaScript e decodificação de Buffer (CDAB) no Node-RED.

### 🔄 Modificado
- **Reestruturação de Diretórios:** Separação de arquivos de configuração (`config/`), dados persistentes (`data/`), scripts (`scripts/`) e documentação (`docs/`).
- **Atualização do Mapa de Variáveis:** Documentação completa das 94 variáveis do MVP, incluindo a regra de conversão matemática de endereços da FERTRON (Offset).
- **Fluxo do Node-RED:** Otimização do fluxo de coleta para arquitetura de Topologia de Agregação (leitura centralizada no CLP Mestre).

### 🔒 Segurança
- **Migração de Credenciais:** As senhas do Grafana, Token do InfluxDB, Token do Telegram e Chaves de Criptografia foram removidas do arquivo `docker-compose.yml` e movidas para o arquivo `.env` (que está no `.gitignore`).
- **MarkdownV2:** Correção de vulnerabilidades de escape no envio de mensagens via Telegram para evitar erros `400 Bad Request`.

---

## [1.0.0] - 2026-09-30
### 🚀 Adicionado
- **Infraestrutura Base:** Configuração do ambiente Docker Compose com 4 containers (InfluxDB 3 Core, Node-RED, Grafana e InfluxDB Explorer).
- **Historian de Dados:** Coleta inicial de variáveis via Modbus/TCP do CLP Centralizador da Fábrica (`192.168.6.231`).
- **Visualização:** Dashboards iniciais de processo no Grafana.
- **Documentação Inicial:** Criação dos manuais base (GLOSSARIO, ARQUITETURA, MANUTENCAO, MAPA_VARIAVEIS).
- **POPs Iniciais:**
  - POP-001 — Ligar/Desligar.
  - POP-002 — Recuperar WAL corrompido.
  - POP-003 — Troca de token.
  - POP-004 — Migração de computador.

### 🔧 Corrigido
- **Healthchecks Docker:** Implementação de verificações de saúde para garantir que o Node-RED só suba após o InfluxDB estar 100% pronto.
- **Hardware:** Ajuste na leitura de floats do CLP Citrino para a ordem de bytes CDAB (Word-swapped).

---

## Formato de Versionamento Utilizado

- **MAJOR (Ex: 2.0.0):** Mudanças incompatíveis na API ou arquitetura (ex: migração de banco, mudança total de estrutura de pastas).
- **MINOR (Ex: 1.1.0):** Novas funcionalidades que não quebram o que já existe (ex: adição do bot do Telegram ou novos comandos).
- **PATCH (Ex: 1.0.1):** Correções de bugs ou ajustes de documentação/scripts.

---
**Última atualização:** 17/12/2026  
**Responsável:** Rodrigo Dos Santos Honda
---