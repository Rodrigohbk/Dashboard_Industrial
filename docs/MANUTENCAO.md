# 🛠️ Manual de Manutenção — Usina VHP

Este documento explica como manter a aplicação em funcionamento no dia a dia, incluindo operações básicas, resolução de problemas (troubleshooting) e procedimentos de emergência. 

> 💡 **Público-alvo:** Equipe de TI, Automação e Manutenção.
> ⚠️ **Pré-requisito:** Todos os comandos devem ser executados no PowerShell, dentro da pasta raiz do projeto (onde fica o arquivo `docker-compose.yml`).

---

## 🗺️ Índice
1. [Operações Básicas (Dia a Dia)](#1-️-operações-básicas-dia-a-dia)
2. [Procedimentos de Emergência](#2-️-procedimentos-de-emergência)
3. [Manutenção Preventiva](#3-️-manutenção-preventiva)
4. [Segurança e Credenciais](#4-️-segurança-e-credenciais)
5. [Manutenção Corretiva e Migração](#5-️-manutenção-corretiva-e-migração)
6. [Procedimentos Operacionais Padrão (POPs)](#6-️-procedimentos-operacionais-padrão-pops)

---

## 1. ▶️ Operações Básicas (Dia a Dia)

### 🟢 Ligar a aplicação
Abra o PowerShell na pasta do projeto e execute:
```bash
docker compose up -d
```
> ⏳ **Aguarde de 1 a 3 minutos.** O Docker subirá os serviços na ordem correta (o InfluxDB primeiro, e após ele ficar saudável, o Node-RED, Grafana e Explorer subirão).

### 🔴 Desligar a aplicação
```bash
docker compose down
```
> 💾 **Nota:** Os dados são preservados nas pastas de bind mount (`data/`). Nada é perdido ao desligar.

### 🟡 Verificar se está tudo rodando
```bash
docker compose ps
```
Todos os serviços devem aparecer com status `Up` ou `Up (healthy)`.

### 📜 Ver os logs de um serviço
```bash
docker compose logs <nome-do-servico> --tail 50
```
*Substitua `<nome-do-servico>` por: `influxdb3-core`, `nodered`, `grafana` ou `influxdb3-explorer`.*
Para acompanhar em tempo real, adicione a flag `-f` (ex: `docker compose logs -f nodered`).

### 🤖 Reiniciar o Bot do Telegram
Se você adicionou um novo gestor no arquivo `config/autorizados.yaml`, valide a sintaxe e reinicie o bot usando os scripts criados:
1. Execute `scripts\validar_autorizados.bat` (verifica se o YAML está correto).
2. Execute `scripts\reiniciar_bot.bat` (reinicia o Node-RED com os novos dados).

---

## 2. 🚑 Procedimentos de Emergência

> 🚨 **Após queda de energia:**
> Ao religar o computador, **aguarde 3 minutos sem fazer nada**. O Docker iniciará automaticamente e o InfluxDB fará a recuperação do WAL (registro de operações pendentes).
> Verifique o status com `docker compose ps`. Se algum estiver reiniciando em loop, consulte o POP-002.

> ⚠️ **Serviço que não sobe (Restarting):**
> Verifique os logs do serviço com `docker compose logs <nome> --tail 100`.
> Procure por palavras como `ERROR`, `panic`, `Permission denied` ou `corrupt`. Consulte o POP correspondente em `docs/POPs/`.

> 📊 **Grafana abre, mas os painéis dizem "No data":**
> 1. Verifique se o InfluxDB está saudável: `docker compose ps`.
> 2. Abra o Grafana, vá em **Connections → Data sources → InfluxDB Usina** e clique em **"Save & test"**.
> 3. Se falhar, reinicie o Grafana: `docker compose restart grafana`.

> 🤖 **Bot do Telegram não responde aos comandos:**
> 1. Verifique se o Node-RED está rodando (`docker compose ps`).
> 2. Abra o Node-RED (`http://localhost:1880`) e verifique se há erros no painel "Debug".
> 3. Se você editou o `autorizados.yaml` recentemente, rode o `scripts\validar_autorizados.bat`. Se houver erro no YAML, o bot bloqueia todos os acessos por segurança.

---

## 3. 📅 Manutenção Preventiva

### 📆 Semanal
- [ ] Verificar espaço em disco disponível na unidade C:.
- [ ] Verificar se os logs (`docker compose logs`) não têm erros repetitivos.
- [ ] Confirmar que os dashboards do Grafana atualizam em tempo real.
- [ ] Enviar o comando `/start` para o Bot e confirmar que ele responde.

### 📆 Mensal
- [ ] Fazer backup manual das pastas `data/nodered` e `config/`.
- [ ] Exportar os dashboards do Grafana (JSON) para a pasta `docs/dashboards/`.
- [ ] Atualizar a tabela de variáveis em `MAPA_VARIAVEIS.md` (se houve mudanças no CLP).
- [ ] Revisar senhas e tokens (ver seção de Segurança).

### 📆 Anual
- [ ] Comparar tamanho das pastas com o limite do disco.
- [ ] Revisar a política de retenção de dados no InfluxDB (atualmente 2 anos).
- [ ] Atualizar imagens Docker (com cuidado e teste prévio - ver seção 5).

---

## 4. 🔐 Segurança e Credenciais

> 🚨 **ALERTA CRÍTICO:** Nunca coloque senhas, tokens ou chaves diretamente neste documento ou no código. Todas as credenciais são gerenciadas no arquivo **`.env`** na raiz do projeto.

| Credencial | Onde está armazenada | Como alterar |
| :--- | :--- | :--- |
| **Senha do Grafana** | `.env` (`GF_SECURITY_ADMIN_PASSWORD`) | Alterar no `.env` e rodar `docker compose up -d grafana` |
| **Token do InfluxDB** | `.env` / Nos nós do Node-RED | Ver POP-003 |
| **Token do Telegram** | `.env` (`TELEGRAM_BOT_TOKEN`) | Alterar no `.env` e rodar `docker compose restart nodered` |
| **Chave Node-RED** | `.env` (`NODE_RED_CREDENTIAL_SECRET`) | **NÃO TROCAR** sem orientação. Quebra as credenciais salvas. |

> 💡 **Adicionando novos gestores ao Bot:**
> O controle de acesso (Whitelist) fica no arquivo `config/autorizados.yaml`. Para autorizar um novo celular, adicione o `chat_id` e reinicie o bot usando o script `reiniciar_bot.bat`. Não é necessário saber programar.

---

## 5. 🔄 Manutenção Corretiva e Migração

### 📦 Atualizar uma imagem Docker (com segurança)
1. Faça um backup completo das pastas `data/` e `config/`.
2. Anote a versão atual da imagem no `docker-compose.yml`.
3. Edite a tag da imagem no `docker-compose.yml` (ex: de `1.0` para `1.1`).
4. Execute `docker compose pull` (baixa a nova imagem).
5. Execute `docker compose up -d` (recria os contêineres).
6. Teste todos os acessos (Grafana, Node-RED, Bot).
7. Se falhar, reverta a tag no arquivo, rode `docker compose up -d` novamente e reporte o problema.

### 💻 Migrar para outro computador (Passo a Passo)
1. Pare a aplicação no computador antigo: `docker compose down`.
2. Copie a pasta inteira do projeto para um HD externo. *(A cópia deve incluir as pastas `data/`, `config/`, `scripts/` e os arquivos `.env` e `docker-compose.yml`)*.
3. No novo computador, instale o **Docker Desktop** (com WSL2 ativado).
4. Cole a pasta copiada exatamente no mesmo caminho.
5. Abra o PowerShell na pasta e execute: `docker compose up -d`.
6. Verifique os logs para garantir que os IPs dos CLPs e do InfluxDB não mudaram.

---

## 6. 📚 Procedimentos Operacionais Padrão (POPs)

Os POPs são manuais aprofundados para resolver problemas específicos. Eles estão localizados na pasta `docs/POPs/`:

- 📄 **POP-001** — Ligar/Desligar a aplicação e verificar status.
- 📄 **POP-002** — Recuperar de WAL corrompido (falta de energia).
- 📄 **POP-003** — Trocar token do InfluxDB e Telegram.
- 📄 **POP-004** — Migrar Aplicação para outro Computador.
- 📄 **POP-005** — Adicionar ou Remover Gestor (Whitelist).
- 📄 **POP-006** — Bot do Telegram Parou de Responder (Solução de Problemas).

---
**Última atualização:** 10/12/2026  
**Responsável:** Rodrigo Dos Santos Honda