# 🔐 POP-003 — Troca de Tokens (InfluxDB e Telegram)

**🎯 Objetivo:** Criar/renovar tokens de acesso e atualizar os serviços que dependem deles.
**⏱️ Quando usar:**
- Após um reset completo do InfluxDB (ver POP-002).
- Após migrar para outro computador.
- Se um token for perdido, comprometido ou exposto acidentalmente.
**👤 Responsável:** Pessoa treinada em infraestrutura/TI.

---

## 🧠 O que é o Token?

Um token é como uma "senha de máquina" que permite a comunicação entre sistemas. Nossa aplicação usa dois tipos:
1.  **Token do InfluxDB:** Permite que o Node-RED grave dados e que o Grafana leia os dados.
2.  **Token do Bot Telegram:** Permite que o Node-RED envie e receba mensagens em nome do bot da usina.

> ⚠️ **Regra de Ouro:** Tokens nunca devem ser salvos em códigos públicos (GitHub) ou compartilhados no WhatsApp. Eles ficam armazenados no arquivo `.env`.

---

## 🗄️ Parte 1 — Token do InfluxDB

> 💡 O InfluxDB **só mostra o token uma vez**, no momento da criação. Por isso, se precisar gerar um novo, terá que atualizar todos os serviços que o utilizam.

### 1.1. Gerar um novo Token no InfluxDB
1. Abra o PowerShell na pasta do projeto.
2. Verifique se o InfluxDB está rodando (`docker compose ps`).
3. Execute o comando para criar o token de admin:
   ```bash
   docker exec -it influxdb3-core influxdb3 create token --admin
   ```
4. Copie o valor retornado (começa com `apiv3_...`). **Guarde-o em local seguro.**

### 1.2. Atualizar o Node-RED (Gravação)
1. Abra o Node-RED: `http://localhost:1880`
2. Localize o nó cinza de configuração `InfluxDB 3 Core (vhp_mvp)` (duplo clique).
3. Substitua o campo **Token** pelo novo valor.
4. Clique em **Update** e depois em **Deploy**.
5. Verifique a aba Debug para confirmar que não há erros de conexão.

### 1.3. Atualizar o Grafana (Leitura)
1. Abra o Grafana: `http://localhost:3000` e faça login.
2. Menu lateral → **Connections** → **Data sources**.
3. Clique em **InfluxDB Usina**.
4. Procure o campo **Token**, apague o antigo e cole o novo.
5. Clique em **Save & test**. Deve aparecer "Data source is working".

### 1.4. Atualizar o Explorer (Administração)
1. Abra o Explorer: `http://localhost:8080`.
2. Vá em **Settings** ou **Connections**.
3. Atualize o token da conexão e salve.

---

## 🤖 Parte 2 — Token do Bot Telegram

> 💡 O token do Telegram é gerado pelo **@BotFather**. Se o token atual vazar ou o bot parar de responder com erro `401 Unauthorized`, é preciso revogar o antigo e gerar um novo.

### 2.1. Revogar o Token Antigo no Telegram
1. No aplicativo do Telegram, procure o **@BotFather** (verifique o selo de verificado).
2. Envie o comando:
   ```text
   /revoke
   ```
3. O BotFather perguntará de qual bot você deseja revogar o token. Selecione o seu bot (ex: `UsinaAliancaBot`).
4. Ele enviará uma mensagem confirmando a revogação e fornecerá um **novo Token**. Copie-o.

### 2.2. Atualizar o arquivo `.env` e Reiniciar o Serviço
1. Na raiz do projeto no Windows, abra o arquivo `.env` no Bloco de Notas.
2. Localize a linha:
   ```text
   TELEGRAM_BOT_TOKEN=token_antigo_aqui
   ```
3. Substitua pelo token novo gerado pelo BotFather.
4. Salve o arquivo.
5. No PowerShell, reinicie o Node-RED para aplicar a mudança:
   ```bash
   docker compose restart nodered
   ```

### 2.3. Testar o Bot
1. Abra o Telegram e envie `/start` para o seu bot.
2. Se ele responder normalmente com a mensagem de boas-vindas, o token novo está funcionando!

---

## 🛡️ Onde guardar os tokens com segurança

-   **Recomendado:** Cofre de senhas digital (Bitwarden, KeePass, 1Password).
-   **Aceitável:** Arquivo `.txt` criptografado com senha.
-   **NUNCA:** Deixar em texto plano em arquivos do projeto (com exceção do `.env` local, que deve estar listado no `.gitignore`).

---

## ✅ Checklist de Sucesso

- [ ] O Node-RED está enviando dados para o InfluxDB sem erros no Debug.
- [ ] O Grafana exibe "Data source is working" e plota os gráficos.
- [ ] O Bot do Telegram responde ao comando `/start` enviado pelo celular.
- [ ] O arquivo `.env` está atualizado e **não** foi enviado para o GitHub.

---
**Última atualização:** 10/12/2026  
**Responsável:** Rodrigo Dos Santos Honda