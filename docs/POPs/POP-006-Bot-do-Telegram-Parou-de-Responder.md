# 🚑 POP-007 — Bot do Telegram Parou de Responder (Troubleshooting)

**🎯 Objetivo:** Diagnosticar e resolver problemas quando o Bot da Usina VHP não responde aos comandos (`/start`, `/painel`, etc.) ou não envia os relatórios automáticos.
**⏱️ Quando usar:** Sempre que os gestores relatarem lentidão, silêncio ou erros no aplicativo do Telegram.
**👤 Responsável:** Equipe de TI / Automação.

---

## 🧠 Como o Bot funciona (para entender o problema)

O nosso bot utiliza uma técnica chamada **Long Polling**. O container do Node-RED não fica "ouvindo" a internet esperando alguém mandar mensagem. Em vez disso, ele faz uma requisição para a API do Telegram a cada poucos segundos perguntando: *"Tem mensagem nova pra mim?"*. 

Se o container parar, a internet cair, ou o Token expirar, esse ciclo é interrompido e o bot fica "mudo".

---

## 🔍 Passo 1 — A triagem rápida (O Básico)

Antes de abrir os logs, verifique o óbvio:

1. **O Docker está rodando?** (Ícone da baleia aceso na bandeja do Windows).
2. **O Node-RED está online?** Acesse `http://localhost:1880`. A interface carrega normalmente?
   *(Se não carregar, o problema não é o bot, mas sim o container do Node-RED. Consulte o POP-001).*
3. **A internet do PC voltou?** Abra o navegador e tente acessar `google.com`. *(Lembrando que no PC de produção a regra do Firewall Sophos precisa estar ativa).*
4. **O deploy foi feito?** Se alguém mexeu no Node-RED recentemente, a interface pode estar mostrando um botão vermelho escrito **Deploy** no canto superior direito. Clique nele.

---

## 🕵️ Passo 2 — Lendo os logs (A Investigação)

A melhor forma de descobrir o que está errado é olhar o que o Node-RED está "falando". Abra o PowerShell na pasta do projeto e execute:

```bash
docker compose logs -f nodered
```

Procure pelas linhas que contêm a palavra **`[telegram]`** ou **`[error]`**. 

---

## 🚦 Passo 3 — Identificando o Erro (Tabela de Diagnóstico)

Cruze a mensagem que aparecer no seu terminal com a tabela abaixo:

| Mensagem no Log | Significado | Solução |
| :--- | :--- | :--- |
| `ETELEGRAM: 401 Unauthorized` | O Token do bot foi revogado ou está incorreto. | Siga o **POP-003** para gerar um novo Token no BotFather. |
| `ETELEGRAM: 409 Conflict` | Há **duas ou mais instâncias** do Node-RED tentando rodar o mesmo bot ao mesmo tempo. | Feche outras abas do navegador, outros Docker ou computadores rodando o mesmo projeto. O Telegram não permite duas conexões simultâneas por bot. |
| `ETELEGRAM: 400 Bad Request: can't parse entities` | Erro na formatação MarkdownV2. Algum caractere especial (como `!`, `.` ou `-`) não foi escapado com `\`. | Verifique os últimos nós de função editados no Node-RED (ex: `/start`, `/ajuda`) e garanta que os caracteres foram escapados. |
| `[AUTH] Chat XXXXX NAO autorizado` | O usuário mandou mensagem, o bot recebeu, mas bloqueou. | O `chat_id` não está na whitelist. Siga o **POP-005** para adicionar o gestor. |
| `Whitelist nao carregada: ENOENT` | O arquivo `autorizados.yaml` foi apagado, movido ou o caminho está errado. | O bot bloqueia todos por segurança. Verifique se o arquivo existe na pasta `config/` e se o caminho no `.env` está correto. |
| `Connect Timeout` ou `ENOTFOUND` | O container Node-RED não consegue acessar a `api.telegram.org`. | O firewall (Sophos) ou a internet do PC caíram. Verifique a regra de saída HTTPS na porta 443. |

---

## 🛠️ Passo 4 — O Bot respondeu, mas demora muito (Latência)

Se o bot envia as mensagens, mas demora mais de 10 segundos:

1. **O banco está lento?** Se o gestor pediu `/historico 7d`, o bot precisa consultar muitos dados no InfluxDB. Em dias com muito volume, isso pode demorar.
2. **Sobrecarga de polling:** Abra o Node-RED e veja se o nó de coleta Modbus (7s) e o bot estão rodando na mesma aba. Separar as abas (uma para coleta, uma para bot) ajuda o processamento.
3. **Internet instável:** O Long Polling depende de conexão contínua. Se a internet oscilar, o bot demora a reconectar.

---

## ✅ Checklist de Sucesso

Após aplicar a solução, valide os itens abaixo:

- [ ] O log não mostra mais mensagens de erro em vermelho.
- [ ] Ao enviar `/start` pelo seu celular, o bot responde em menos de 3 segundos.
- [ ] Ao enviar `/ajuda`, a lista de comandos é retornada corretamente.
- [ ] O log do Node-RED registra `[SEND] OK chat=... nome=... cmd=...`.

---

## 🧹 Último Recurso (Reinicialização Forçada)

Se nenhuma das soluções acima funcionar e o bot continuar em silêncio (sem erros visíveis nos logs), faça o "reset" do serviço:

1. Vá na pasta `scripts/`.
2. Dê um duplo clique no arquivo **`reiniciar_bot.bat`**.
3. Aguarde 15 segundos e teste novamente.

---
**Última atualização:** 10/12/2026  
**Responsável:** Rodrigo Dos Santos Honda