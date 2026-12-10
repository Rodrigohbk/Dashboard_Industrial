# 🛡️ POP-005 — Adicionar ou Remover Gestor (Whitelist do Telegram)

**🎯 Objetivo:** Autorizar um novo celular a receber relatórios e enviar comandos ao Bot, ou revogar o acesso de um usuário que saiu da empresa.
**⏱️ Tempo estimado:** 5 minutos.
**👤 Responsável:** Qualquer pessoa com acesso à pasta do projeto no Windows (não precisa saber programar).

---

## 🧠 O que é a Whitelist?

Por questões de **segurança da informação (IT/OT)**, nosso Bot do Telegram não responde a qualquer pessoa que o encontre. Ele utiliza uma técnica chamada **Whitelist (Lista de Permissões)**. 

Apenas os números de identificação (Chat ID) que estiverem listados no arquivo `config/autorizados.yaml` podem interagir com o bot.

---

## 🔍 Passo 1 — Como descobrir o Chat ID de um novo gestor?

Antes de adicionar alguém na lista, você precisa saber o "número de telefone" do Telegram dessa pessoa (o Chat ID).

**Opção A (Mais fácil):**
1. Peça para o gestor abrir o Telegram e procurar o bot **@userinfobot**.
2. Ele deve enviar qualquer mensagem (ex: "Oi") para este bot.
3. O bot responderá instantaneamente com o número do `Id` (ex: `987654321`). Anote este número.

**Opção B (Pelo Node-RED):**
1. Peça para o gestor enviar `/start` para o nosso bot da usina.
2. Abra o PowerShell na pasta do projeto e digite: `docker compose logs nodered --tail 50`
3. Procure por uma linha que dirá: `[AUTH] Chat 987654321 NAO autorizado. Cmd: /start`. O número é o Chat ID.

---

## 🟢 Passo 2 — Adicionar um novo Gestor

1. Abra o Windows Explorer e navegue até a pasta `config/` do projeto.
2. Clique com o botão direito no arquivo `autorizados.yaml` e escolha **Abrir com → Bloco de Notas**.
3. Vá até o final do arquivo. Copie um bloco de gestor existente e cole logo abaixo.
4. Altere os dados, mantendo a **indentação (2 espaços)**:

```yaml
gestores:
  - chat_id: "111111111"
    nome: "João Silva - Gerente"
    ativo: 1
  - chat_id: "987654321"       # <-- Número que você descobriu no Passo 1
    nome: "Maria Souza - Turno A"  # <-- Nome para identificação nos logs
    ativo: 1                   # <-- 1 significa "Ativado"
```
5. Salve o arquivo e feche o Bloco de Notas.

---

## 🔴 Passo 3 — Remover (Desativar) um Gestor

> ⚠️ **Regra de Ouro:** Nunca apague a linha de um gestor antigo, a menos que seja estritamente necessário. Para auditoria futura, prefira **desativá-lo**.

1. Abra o arquivo `config/autorizados.yaml` no Bloco de Notas.
2. Encontre o bloco do gestor que deseja bloquear.
3. Altere a linha `ativo: 1` para `ativo: 0`.

```yaml
  - chat_id: "555555555"
    nome: "Carlos - Gerente Antigo"
    ativo: 0                   # <-- 0 significa "Bloqueado/Inativo"
```
4. Salve o arquivo e feche.

---

## 🚀 Passo 4 — Validar e Aplicar as Mudanças

Como o arquivo YAML é muito sensível a erros de digitação (espaços a mais, falta de aspas), **nunca reinicie o bot sem validar**.

1. Vá até a pasta `scripts/`.
2. Dê um duplo clique no arquivo **`validar_autorizados.bat`**.
3. Uma tela preta abrirá. Se estiver tudo certo, aparecerá a mensagem: `OK - N gestores ativos` e listará os nomes.
   * *(Se aparecer ERRO em vermelho, significa que você errou a indentação do YAML. Corrija no Bloco de Notas e valide novamente).*
4. Se a validação passou, dê um duplo clique no arquivo **`reiniciar_bot.bat`**.
5. Aguarde 15 segundos. O bot terá recarregado a lista em memória.

---

## ✅ Checklist de Sucesso

- [ ] O script `validar_autorizados.bat` rodou sem erros de sintaxe.
- [ ] O script `reiniciar_bot.bat` foi executado e aguardou 15 segundos.
- [ ] O novo gestor consegue enviar `/start` no Telegram e recebe resposta.
- [ ] O gestor desativado, ao enviar mensagem, não recebe resposta (e o log do Node-RED mostra `NAO autorizado`).

---

## 🚑 O que fazer se não funcionou?

| Sintoma | Causa Provável | Solução |
| :--- | :--- | :--- |
| O script de validação mostra ERRO | Erro de digitação no YAML (tabs em vez de espaços, aspas faltando). | Abra o arquivo no Bloco de Notas e verifique se está idêntico ao modelo do Passo 2. |
| Bot não responde ao novo gestor | O Node-RED não foi reiniciado após a alteração. | Rode o `reiniciar_bot.bat` novamente. |
| Bot não responde a ninguém | Arquivo YAML ficou totalmente inválido. | Por segurança, o bot bloqueia *todos* se o YAML estiver quebrado. Corrija o arquivo. |
| O gestor desativado continua recebendo | O Node-RED não recarregou a lista. | Rode o `reiniciar_bot.bat`. |

---
**Última atualização:** 10/12/2026  
**Responsável:** Rodrigo Dos Santos Honda