```markdown
# Data Historian & Automação de Relatórios — Usina VHP

[![Docker](https://img.shields.io/badge/Docker-2496ED?style=for-the-badge&logo=docker&logoColor=white)](https://www.docker.com/)
[![Node-RED](https://img.shields.io/badge/Node--RED-8F0000?style=for-the-badge&logo=node-red&logoColor=white)](https://nodered.org/)
[![InfluxDB](https://img.shields.io/badge/InfluxDB_3_Core-22ADF6?style=for-the-badge&logo=influxdb&logoColor=white)](https://www.influxdata.com/)
[![Grafana](https://img.shields.io/badge/Grafana-F46800?style=for-the-badge&logo=grafana&logoColor=white)](https://grafana.com/)
[![Telegram Bot API](https://img.shields.io/badge/Telegram_Bot-26A5E4?style=for-the-badge&logo=telegram&logoColor=white)](https://core.telegram.org/bots/api)

Aplicação de nível industrial para coleta (via Modbus/TCP), armazenamento (Time-Series Database) e visualização de dados do processo produtivo da usina. O sistema roda de forma isolada em containers Docker e integra-se a um bot de Telegram para envio automatizado de relatórios de fechamento de turno e consultas em tempo real.

**Status atual:** MVP Operacional (Historian rodando, Bot integrado e autenticação validada)
**Última atualização:** 10/12/2026

---

## 📖 Índice

1. [O que essa aplicação faz](#o-que-essa-aplicação-faz)
2. [Tech Stack](#tech-stack)
3. [Arquitetura da Solução (IT/OT)](#arquitetura-da-solução)
4. [Para quem está chegando agora](#para-quem-está-chegando-agora)
5. [Início rápido](#início-rápido)
6. [Estrutura de pastas](#estrutura-de-pastas)
7. [Segurança e Credenciais](#segurança-e-credenciais)
8. [Documentação detalhada](#documentação-detalhada)

---

## O que essa aplicação faz

1. **Coleta:** O Node-RED lê dados de CLPs da usina via Modbus/TCP a cada 7 segundos.
2. **Armazenamento:** Os dados são gravados com timestamp (UTC) no InfluxDB 3 Core, uma base de dados otimizada para séries temporais.
3. **Visualização:** Dashboards dinâmicos e painéis de controle construídos no Grafana para acompanhamento em tempo real.
4. **Notificação (Bot Telegram):** 
   - Envio automático de relatórios nos fechamentos dos turnos A (15h), B (00h) e C (06h).
   - Comandos sob demanda (`/painel`, `/historico`) para gestores autorizados via chat privado.
   - Formatação de mensagens com MarkdownV2 e conversão de UTC para o horário de Brasília.

### Fluxo resumido

```text
[CLP] --(Modbus/TCP)--> [Node-RED] --(HTTP)--> [InfluxDB 3 Core] --> [Grafana]
                              |
                              +--(HTTPS/Long Polling)--> [Telegram API] --> [Gestores]
```

---

## Tech Stack

**Infraestrutura & DevOps**
* Docker & Docker Compose (isolamento de rede, volumes, healthchecks)
* Redes isoladas (Bridge Network) para segurança IT/OT

**Back-end & Integração**
* Node-RED (JavaScript, automação de fluxo de dados)
* API do Telegram (Long Polling para ambientes sem IP público)
* Parsing de configurações via YAML (`js-yaml`)

**Dados & Visualização**
* InfluxDB 3 Core (SQL para queries de agregação `FIRST/LAST/MIN/MAX`)
* Grafana (Dashboards e painéis)

---

## Arquitetura da Solução

O projeto foi desenhado respeitando as boas práticas de **Redes Industriais e Segurança (IT/OT)**:
* **Comunicação Outbound:** O container Node-RED não expõe portas para a internet. Ele inicia conexões seguras (HTTPS) para a API do Telegram (Long Polling), contornando firewalls industriais e garantindo a segurança do ambiente.
* **Alta Disponibilidade:** Volumes mapeados (`bind mounts`) para garantir persistência dos dados.
* **Whitelist de Acesso:** O bot só responde a usuários pré-autorizados via arquivo `autorizados.yaml`.

---

## Para quem está chegando agora

Se você **nunca mexeu** com Docker, Node-RED ou InfluxDB, siga esta ordem:
1. Leia o **[GLOSSARIO.md](docs/GLOSSARIO.md)** — termos técnicos em linguagem simples.
2. Leia o **[ARQUITETURA.md](docs/ARQUITETURA.md)** — desenho e papel de cada componente.
3. Leia o **[MANUTENCAO.md](docs/MANUTENCAO.md)** — como ligar, desligar e resolver problemas.
4. Consulte os **[POPs](docs/POPs/)** — procedimentos operacionais passo a passo.

---

## Início rápido

Abra o **PowerShell** e execute:

```bash
cd C:\caminho\para\Aplicacao Grafana V2.0
docker compose up -d
```
Aguarde 1 a 2 minutos. Para verificar se tudo está saudável:
```bash
docker compose ps
```
Para desligar tudo:
```bash
docker compose down
```

---

## Estrutura de pastas

A árvore de diretórios foi organizada para separar código, dados persistentes e configurações:

| Pasta / Arquivo | O que tem dentro | Backup necessário? |
|---|---|---|
| `config/` | Caddyfile e `autorizados.yaml` (Whitelist do bot) | ✅ Sim (Versionado) |
| `data/nodered/` | `flows.json` e `settings.js` (Código do bot e coleta) | ✅ Sim (Versionado) |
| `data/influxdb3/` | Banco de dados histórico (Séries temporais) | ⚠️ Apenas via rotina de backup |
| `data/grafana/` | Banco de dados interno e dashboards | ⚠️ Apenas via exportação JSON |
| `docs/` | Documentação, CSVs de mapeamento e POPs | ✅ Sim (Versionado no Git) |
| `scripts/` | Scripts `.bat` e `.ps1` (reiniciar, validar) | ✅ Sim (Versionado) |
| `.env` | Segredos (senhas, tokens de acesso) | 🚫 NUNCA (Ignorado no .gitignore) |

---

## Segurança e Credenciais

As senhas e tokens **não ficam expostos no código**. Eles são gerenciados via arquivo `.env` na raiz do projeto.

| Serviço | Endereço | Usuário | Senha |
|---|---|---|---|
| Node-RED | http://localhost:1880 | — | — |
| Grafana | http://localhost:3000 | admin | *(definida no .env)* |
| InfluxDB Explorer | http://localhost:8080 | — | — |
| InfluxDB API | http://localhost:8181 | — | *(token no .env)* |

**Configuração do Bot Telegram:**
Para adicionar um novo gestor, basta editar o arquivo `config/autorizados.yaml`, adicionar o `chat_id` do usuário e reiniciar o serviço com o script `scripts/reiniciar_bot.bat`.

---

## Documentação detalhada

* 📐 [Arquitetura técnica e ADRs](docs/ARQUITETURA.md)
* 📋 [Mapa de variáveis dos CLPs e InfluxDB](docs/MAPA_VARIAVEIS.md)
* 🔧 [Manual de manutenção](docs/MANUTENCAO.md)
* 📚 [Glossário de termos](docs/GLOSSARIO.md)
* ⚙️ [Procedimentos Operacionais Padrão (POPs)](docs/POPs/)

---
*Desenvolvido para o ambiente industrial da Usina VHP. Foco em resiliência, segurança cibernética e usabilidade.*
```