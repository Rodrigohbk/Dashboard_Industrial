# POP-007 — Manutenção de Variáveis de Coleta (Incluir, Alterar e Excluir)

**🎯 Objetivo:** Ensinar o passo a passo para adicionar, alterar ou remover uma variável do sistema de coleta (Node-RED → InfluxDB), com segurança e sem causar impacto em produção.  
**⏱️ Quando usar:** Sempre que for necessário coletar um novo dado do CLP, corrigir um endereço errado ou desativar uma variável que não é mais usada.  
**👤 Responsável:** Equipe de TI / Automação.

> ⚠️ **Este POP foi escrito para pessoas NÃO programadoras.** Cada passo tem a explicação do que fazer e do porquê. Em caso de dúvida, **pare e pergunte** antes de clicar em "Deploy".

---

## 🧠 Como funciona a coleta (para entender o problema)

Imagine que o Node-RED tem uma **lista de compras** com 98 itens. A cada 7 segundos, ele percorre essa lista e pergunta ao CLP Mestre: *"Qual é o valor de cada item?"*

Cada item da lista é uma linha parecida com esta:

```javascript
{ name: 'Caldeira.VaporSaida.Vazao', addr: 53300, qty: 2, type: 'f32' },
```

Traduzindo para o português:

| Campo | Significado | Exemplo |
| :--- | :--- | :--- |
| `name` | Nome do dado (padrão UNS) | `Caldeira.VaporSaida.Vazao` |
| `addr` | Endereço da "gaveta" no CLP Mestre | `53300` |
| `qty` | Quantas gavetas ler | `2` = número real/inteiro · `1` = liga/desliga |
| `type` | Como ler | `f32` = número com vírgula · `i32` = inteiro · `bit` = liga/desliga |
| `bit` | Só quando `type` = `bit`: qual das 16 posições | `14` |

**Onde tudo isso mora?** Num único lugar: **o nó `Gerar Sequências`** dentro da aba `Mestre Centralizador 231` do Node-RED. É o **único lugar** que você precisa editar. O resto do fluxo (Sequencer, Decodifica, InfluxDB) lê essa lista sozinho.

**Regra de ouro:** todo endereço é do **CLP Mestre da Fábrica (`192.168.6.231`)** — não dos CLPs de campo. E o endereço é calculado em "0-based" (o famoso **−1**).

---

## 🗂️ Antes de começar: 3 coisas para saber

1. **Tudo vem do CLP Mestre (`192.168.6.231`).** O Node-RED nunca fala com os CLPs de campo. Se você tem o endereço de um CLP de campo, ele não serve aqui.
2. **A conta é 0-based (−1).** O CSV do supervisório mostra o endereço "1-based" (ex.: `FP:52003`). O Node-RED precisa do "0-based" (1 a menos). Use as fórmulas do **Passo 1**.
3. **Você só edita um lugar:** o nó **`Gerar Sequências`**. Não mexa no `Sequencer Mestre`, no `Decodifica e Formata` nem no `InfluxDB`.

---

## 🔍 Passo 1 — Descobrir o endereço (a conta de padeiro)

O CLP Citrino FX usa três tipos de memória. Cada uma tem sua fórmula:

| Memória | Tipo do dado | Fórmula (0-based) | Exemplo |
| :--- | :--- | :--- | :--- |
| `RM` | Número real (float32) | `addr = (RM × 2) + 52000` | RM 1 → 52002 |
| `WM` | Liga/desliga (bit) | `addr = WM + 7000` (+ posição do bit) | WM 4000.14 → 11000.14 |
| `DM` | Número inteiro (int32) | `addr = (DM × 2) + 32000` | DM 643 → 33286 |

**Atenção ao off-by-one:** o CSV do supervisório usa `52001 / 7001 / 32001`. As fórmulas acima usam **`52000 / 7000 / 32000`** (1 a menos). Se você usar a do CSV, o valor vem **`0`** ou errado.

> 💡 **Para conferir o contrário (auditoria):**  
> - `RM = (addr − 52000) / 2`  
> - `WM = addr − 7000`  
> - `DM = (addr − 32000) / 2`

---

## 🔍 Passo 2 — Definir o `type` e o `qty`

| Memória de origem | `type` | `qty` | Precisa de `bit`? |
| :--- | :--- | :--- | :--- |
| `RM` (real) | `'f32'` | `2` | Não |
| `DM` (inteiro) | `'i32'` | `2` | Não |
| `WM` (liga/desliga) | `'bit'` | `1` | Sim: posição 0–15 |

---

## 🅰️ CASO A — INCLUIR uma variável nova

### A1. Anote o que você vai incluir

Preencha esta "ficha" antes de abrir o Node-RED:

- **Nome (UNS):** `Setor.Equipamento.Grandeza` → ex.: `Caldeira.NovoSensor.Temperatura`
- **Memória do CLP:** RM / WM / DM → ex.: `RM 700`
- **Endereço calculado (Passo 1):** ex.: `(700 × 2) + 52000 = 53400`
- **Tipo (Passo 2):** ex.: `f32`
- **Quantidade:** ex.: `2`
- **Setor (para colocar na seção certa):** ex.: `Caldeira`

### A2. Abrir o nó no Node-RED

1. Acesse `http://localhost:1880` no navegador.
2. Clique na aba **`Mestre Centralizador 231`** (canto superior).
3. Dê **duplo clique** no nó **`Gerar Sequências (94)`** (o retângulo no meio do canvas).
4. Vai abrir uma janela com um **texto grande** (é a lista de compras). **Não se assuste** — é só uma lista.

### A3. Encontrar o lugar certo dentro da lista

Role o texto até achar a seção do setor da sua variável. As seções são marcadas por comentários (linhas que começam com `//`), assim:

```javascript
// --- CALDEIRA (Floats) ---
// --- GERADOR (Floats) ---
// --- MOENDA (Floats + Bit) ---
```

Encontrou? Ótimo. Sua linha vai **logo abaixo** desse comentário, junto com as outras do mesmo setor.

### A4. Copiar, colar e editar

Copie uma linha existente do mesmo setor (de preferência do mesmo tipo) e ajuste só o que precisa. Exemplo de linha nova:

```javascript
{ name: 'Caldeira.NovoSensor.Temperatura', addr: 53400, qty: 2, type: 'f32' },
```

**Regrinhas de ouro:**

- A linha **termina com vírgula** (`,`).
- Não apague nem mexa nas outras linhas.
- Não mexa em nada **fora** do bloco que começa com `const vars = [` e termina com `];`.
- Os nomes (`name`) ficam entre **aspas simples** (`'...'`).
- O nome do dado usa **ponto** entre as partes (`Setor.Equipamento.Grandeza`), nunca espaço nem `_` entre setor/equipamento.

### A5. Deploy

1. Feche a janela do nó (clique fora dela).
2. No canto superior direito, clique no botão **`Deploy`** (ele fica laranja quando há alteração pendente).
3. Aguarde a confirmação verde: *"Successfully deployed"*.

### A6. Validar (não pule!)

1. No Node-RED, ative a aba de **Debug** (ícone de bug, à direita).
2. Aguarde **7 segundos** (um ciclo de poll).
3. Procure uma linha com `msg.payload.fields`. Clique nela.
4. Ache sua variável e confira o valor. **Compare com o supervisório físico.**
5. **Critério de aceite:** o valor é plausível e bate com o supervisório por **pelo menos 1 minuto** (≈ 8 ciclos).

### A7. Documentar

1. Abra `docs/MAPA_VARIAVEIS.md`.
2. Na tabela do setor correto, **adicione uma linha** com sua nova variável (Tag UNS, Tipo, Endereço Modbus, Memória CLP Mestre, IP Origem = `192.168.6.231`).
3. Na seção **"Histórico de Alterações"** (final do documento), adicione a data e a descrição.

---

## 🅱️ CASO B — ALTERAR uma variável existente

> ⚠️ **Alto risco.** Alterar `addr`, `type` ou `name` afeta o histórico do InfluxDB e pode quebrar dashboards do Grafana ou relatórios do Telegram. **Comunique a equipe antes.**

### B1. Identificar o que muda

| Situação real | O que mudar |
| :--- | :--- |
| Variável mudou de endereço no CLP | só `addr` |
| Tipo do dado mudou (ex.: era real, virou inteiro) | `type` (e `addr` se o endereço também mudar) |
| Nome da tag vai mudar | `name` — **evite**; prefira criar uma nova (ver B4) |

### B2. Fazer a troca

1. Abra o nó **`Gerar Sequências`** (igual ao A2).
2. Encontre a linha da variável. Use `Ctrl+F` (buscar) do navegador — digite o nome dela.
3. Altere só o campo necessário. Exemplo (mudança de tipo):

```javascript
// ANTES
{ name: 'Gerador.G2.PotenciaAtiva', addr: 53158, qty: 2, type: 'f32' },
// DEPOIS
{ name: 'Gerador.G2.PotenciaAtiva', addr: 53158, qty: 2, type: 'i32' },
```

4. **Deploy** (igual ao A5).
5. **Validar** (igual ao A6).
6. **Avaliar impacto:**
   - Abra o Grafana e veja se o painel que usa essa variável continua coerente.
   - Se houver relatório do bot Telegram usando essa variável, avise o gestor.
7. **Documentar:** atualize a linha no `MAPA_VARIAVEIS.md` e registre no Histórico.

### B3. Caso especial — mudança de endereço

O histórico antigo no InfluxDB **não é reinterpretado**. O gráfico vai mostrar um "degrau" na data da mudança. Isso é **esperado** — anote a data no painel do Grafana, se necessário.

### B4. Caso especial — renomear a tag

**Evite em produção.** Renomear quebra **todos** os consumidores: painéis do Grafana, relatórios do bot Telegram, qualquer consulta salva. Se for inevitável:

- Crie uma variável nova com o nome novo (CASO A) **mantendo a antiga**;
- Migre os consumidores um a um;
- Desative a antiga depois (CASO C).

---

## 🅲 CASO C — EXCLUIR uma variável

> ⚠️ A exclusão **não** apaga o histórico do InfluxDB por padrão. A variável só para de receber pontos novos.

### C1. Confirmar que ninguém usa

Antes de excluir, confirme com a equipe:

- Não está em nenhum painel ativo do Grafana?
- Não está em nenhum relatório do bot Telegram?
- Ninguém consulta essa variável manualmente?

Se a resposta for "sim" para qualquer uma, **não exclua ainda** — primeiro ajuste o consumidor.

### C2. Comentar em vez de apagar (recomendado)

Em vez de apagar a linha, **comente** colocando `//` no começo. Assim:

```javascript
// DESATIVADA em 16/12/2026 - motivo: sensor removido
// { name: 'Moenda.SensorAntigo.Vazao', addr: 53299, qty: 2, type: 'f32' },
```

Vantagens: reversível em segundos (basta remover o `//`), e o histórico fica registrado na própria lista.

### C3. Deploy e validar

1. **Deploy** (igual ao A5).
2. Verifique nos **Erros ⚠️** que o poll segue normal (ciclo de 7 s, sem erros em vermelho).

### C4. Documentar

1. No `MAPA_VARIAVEIS.md`, **remova** a linha da tabela do setor (ou mova para uma seção **"Variáveis Desativadas"**, se o time decidir criar).
2. Registre no **Histórico de Alterações**: data, motivo, responsável.

### C5. Sobre o histórico no InfluxDB

- **Padrão: manter.** O histórico continua lá, só não recebe mais pontos. Bom para auditoria.
- **Excluir histórico (raro):** só com aprovação e backup. Envolve SQL `DELETE` direto no InfluxDB — **não** é feito por este POP.

---

## 🚦 Diagnóstico — o valor chegou errado

Se depois de incluir ou alterar o valor vier **`0`** ou estranho, use esta tabela:

| Sintoma no debug | Significado | Solução |
| :--- | :--- | :--- |
| Valor `0` (ou `~0`) para `f32`/`i32` | Endereço off-by-one (1 registrador a mais ou a menos) | Recalcule com a fórmula **0-based** (Passo 1). Teste `addr ± 1`. |
| Valor `0` onde antes era um inteiro | O `type` não foi alterado | Confirme `type: 'f32'` ou `'i32'` conforme o caso. |
| Valor `1e-40` ou `NaN` | Ordem de palavras trocada | O decodificador pode estar lendo como ABCD em vez de CDAB. Chame o responsável técnico. |
| Tag não aparece no debug | Nome escrito errado ou vírgula faltando | Confira o nome entre aspas simples e a vírgula no final da linha. |
| Erro em vermelho no `Erros ⚠️` | Erro de sintaxe na linha nova | Volte no nó, confira chaves `{ }`, aspas `' '` e vírgula. |
| Timeout ou fila | Bloco grande demais | Verifique se a nova variável não sobrecarregou o poll. |

**Debug bruto (se precisar ir mais fundo):**

1. Conecte um nó **debug** temporário na **saída do `Sequencer Mestre`**.
2. Filtre por `msg.modbusRequest.name` = nome da sua variável.
3. Veja os dois números crus (`msg.payload`):
   - `[0x0578, 0x0000]` → palavra baixa primeiro → **CDAB confirmado** (problema é o endereço).
   - `[0x0000, 0x0578]` → palavra alta primeiro → **ABCD** (chame o responsável técnico).
4. Remova o debug temporário depois.

---

## ✅ Checklist de Sucesso

Após qualquer operação (incluir, alterar ou excluir), valide:

- [ ] O botão **Deploy** ficou cinza (não tem alteração pendente).
- [ ] A aba **Debug** mostra a variável com valor plausível (nos casos A e B).
- [ ] O valor **bate com o supervisório físico** por pelo menos 1 minuto (nos casos A e B).
- [ ] O log **Erros ⚠️** está limpo (sem linhas vermelhas).
- [ ] O `MAPA_VARIAVEIS.md` foi atualizado (tabela do setor + Histórico).
- [ ] Ninguém do time relatou problema em painel do Grafana ou relatório do bot.

---

## 🧹 Rollback (se der problema)

Se a operação causar erro, timeout ou valor errado em produção:

1. Volte no nó **`Gerar Sequências`**.
2. **Desfaça** o que você fez:
   - **Inclusão** → apague a linha nova.
   - **Alteração** → restaure os valores antigos (`addr`, `type`, `qty`, `name`).
   - **Exclusão** → tire o `//` da linha comentada.
3. **Deploy**.
4. Confirme nos **Erros ⚠️** que o poll voltou ao normal (7 s, sem erros).
5. Registre o rollback no **Histórico de Alterações** do `MAPA_VARIAVEIS.md`.

> ⚠️ **Nunca** apague uma variável existente para "abrir espaço" — o tamanho da lista não é problema. Só mexa na linha da sua operação.

---

## 📎 Referências

- [`docs/MAPA_VARIAVEIS.md`](../MAPA_VARIAVEIS.md) — catálogo de variáveis (UNS ↔ endereço CLP).
- [`docs/ARQUITETURA.md`](../ARQUITETURA.md) — por que tudo vem do CLP Mestre (`192.168.6.231`).
- [`docs/PADROES_CODIGO.md`](../PADROES_CODIGO.md) — padrões técnicos (decodificação CDAB, payload InfluxDB).

---

**Última atualização:** 16/12/2026  
**Responsável:** Rodrigo Dos Santos Honda