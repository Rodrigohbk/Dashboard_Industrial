# 📜 Histórico de Alterações (Changelog)

Todas as mudanças notáveis neste projeto serão documentadas neste arquivo.

O formato é baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.0.0/),
e este projeto adere ao [Versionamento Semântico](https://semver.org/lang/pt-BR/).

---

## [Não Lançado]
### Planejado para a próxima versão
- 🤖 **Bot:** Implementação das consultas SQL reais para os comandos `/painel`, `/historico` e `/indicadores`.
- 📊 **Grafana:** Criação dos dashboards de OEE e Eficiência Global.
- 🖼️ **Telegram:** Envio de relatórios em formato de imagem (gráficos gerados via Grafana Image Renderer).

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
- **MINOR (Ex: 1.1.0):** Novas funcionalidades que não quebram o que já existe (ex: adição do bot do Telegram).
- **PATCH (Ex: 1.0.1):** Correções de bugs ou ajustes de documentação/scripts.

---
**Última atualização:** 10/12/2026  
**Responsável:** Rodrigo Dos Santos Honda