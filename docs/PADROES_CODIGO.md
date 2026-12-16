```markdown
# 💻 Padrões de Código — Node-RED VHP

Este documento estabelece as regras de desenvolvimento para os fluxos do Node-RED na Usina VHP. Seguir este padrão garante que qualquer pessoa da equipe consiga ler, manter e evoluir a aplicação sem precisar fazer "arqueologia" no código.

> 💡 **Filosofia de Desenvolvimento:** "O código deve ser escrito para ser lido por humanos, e executado por máquinas."

---

## 🥇 1. Regras de Ouro

### 1.1. Nomenclatura e Idioma
*   **Variáveis em Português:** O time é brasileiro. Use `temperaturaCaldeira`, nunca `boilerTemp`.
*   **Tags UNS:** Use o padrão `Setor.Equipamento.Grandeza` (ex: `Moenda.Rotacao.VPM`).
*   **Nós (Nodes):** Nomes curtos, descritivos e com emojis para facilitar a identificação visual no canvas (ex: `⚙️ Decodifica e Formata`, `🚨 Erros`).

### 1.2. Ferramentas de Debug
NUNCA utilize `console.log()` ou `node.log()`. No Node-RED, use:
*   🟡 `node.warn("mensagem")`: Aviso amarelo no nó (para dados inesperados que não quebram o fluxo).
*   🔴 `node.error("mensagem", msg)`: Erro vermelho no nó (para falhas críticas).
*   🟢 `node.status({fill:"green", shape:"dot", text:"OK"})`: Exibe o status visual debaixo do nó.

### 1.3. Validação de Dados (Fail-Fast)
Sempre valide o que chega do Modbus antes de processar. Se o payload estiver vazio ou no formato errado, aborte a execução silenciosamente (ou gere um warn) para não derrubar a fila.

```javascript
// ✅ Padrão VHP de validação
if (!msg.payload || msg.payload.length < 2) {
    node.warn('Payload Modbus inesperado: ' + JSON.stringify(msg.payload));
    return null; 
}
```

---

## 🏗️ 2. Padrões Específicos do Projeto

O fluxo da VHP utiliza uma arquitetura em duas etapas: **Geração de Sequência** e **Decodificação**. 

### 2.1. Metadados Centralizados (`flow.set`)
Para não repetir informações, o fluxo usa um objeto central de metadados (`vars_meta_mestre`) armazenado no contexto do fluxo. A função que gera as sequências faz isso automaticamente.

| Propriedade | Tipo | Descrição |
| :--- | :--- | :--- |
| `name` | String | Nome da Tag UNS |
| `addr` | Integer | Endereço Modbus calculado (Regra FERTRON — ver `docs/MAPA_VARIAVEIS.md`) |
| `qty` | Integer | Quantidade de registradores (`2` para `f32`/`i32`; `1` para `bit`) |
| `type` | String | `'f32'` (Float 32 bits / memória RM), `'i32'` (Inteiro 32 bits / memória DM) ou `'bit'` (Status / memória WM) |
| `bit` | Integer | (Opcional) Posição do bit a ser extraído (obrigatório quando `type = 'bit'`) |

> 📌 **Quando usar cada `type`:**
> - **`'f32'`** → variáveis de memória **`RM`** (número real, com vírgula).
> - **`'i32'`** → variáveis de memória **`DM`** (número inteiro de 32 bits, ex.: totalizadores, contadores, potência inteira).
> - **`'bit'`** → variáveis de memória **`WM`** (liga/desliga, status, alarme).

### 2.2. Conversão de Float32 e Int32 (Word-swapped CDAB)
> ⚠️ **ATENÇÃO CRÍTICA:** O CLP Citrino FX usa a ordem invertida de palavras (**CDAB**). Isso vale tanto para `f32` (RM) quanto para `i32` (DM). A decodificação deve ser feita obrigatoriamente conforme os blocos abaixo.

**Float32 (`f32` / memória RM) — via alocação de Buffer:**

```javascript
const reg_low  = msg.payload[0];
const reg_high = msg.payload[1];
const buf = Buffer.alloc(4);
buf.writeUInt16BE(reg_high & 0xFFFF, 0); // High word primeiro
buf.writeUInt16BE(reg_low  & 0xFFFF, 2); // Low word depois
const valorFloat = buf.readFloatBE(0);
```

**Int32 (`i32` / memória DM) — via montagem bit-a-bit:**

```javascript
const reg_low  = msg.payload[0];
const reg_high = msg.payload[1];
// CDAB: palavra alta = segundo registro lido, palavra baixa = primeiro
let raw = ((reg_high & 0xFFFF) << 16) | (reg_low & 0xFFFF);
// Inteiro 32 bits com sinal (DINT). Se o valor for sempre positivo,
// remover o if abaixo para tratar como unsigned.
if (raw & 0x80000000) raw = raw - 0x100000000;
const valorInt = raw;
```

> 💡 **Por que não usar Buffer no `i32`?** O `Buffer.readInt32BE` também funciona com o mesmo swap, mas a montagem bit-a-bit é mais explícita para quem lê o código e deixa claro o tratamento de sinal (DINT vs unsigned). Se o time preferir uniformidade, é aceitável trocar por `buf.readInt32BE(0)` desde que o swap seja idêntico ao do `f32`.

### 2.3. Payload do InfluxDB
O objeto enviado ao InfluxDB deve seguir estritamente a estrutura abaixo para garantir a gravação correta no banco:

```javascript
msg.measurement = 'plc_data';
msg.tags = { plc: 'mestre_231' };
msg.payload = {
    fields: { [varName]: valorFinal },
    timestamp: Date.now()
};
```

### 2.4. Onde consultar endereço e manutenção
Este documento trata do **como codificar**. Para saber **qual endereço usar** e **como adicionar/alterar/excluir uma variável**, consulte:

- **`docs/MAPA_VARIAVEIS.md`** — fórmulas de endereço (0-based), catálogo de tags UNS ↔ endereço CLP Mestre.
- **`docs/POPs/POP-007-Manutencao-Variaveis.md`** — procedimento operacional (para não programadores) de incluir, alterar e excluir variáveis.

---

## 📜 3. Cabeçalho Obrigatório de Funções

Toda função (`function node`) que contenha lógica complexa deve começar com o seguinte bloco de comentários:

```javascript
/**
 * ============================================================
 *  FUNÇÃO: <nome curto>
 * ============================================================
 *  AUTOR:      <seu nome>
 *  DATA:       <AAAA-MM-DD>
 *  VERSÃO:     <1.0, 1.1, 2.0>
 *
 *  O QUE FAZ:
 *    <descrição em 1 ou 2 frases>
 *
 *  POR QUE ESTÁ ASSIM:
 *    <ex: "Usa Buffer pois o CLP Citrino envia os floats invertidos">
 *
 *  ENTRADA:   msg.payload = <formato esperado>
 *  SAÍDA:     msg.payload = <formato retornado>
 * ============================================================
 */
```

**Regras do cabeçalho:**
- A **VERSÃO** deve ser incrementada a cada alteração relevante (ex.: 2.0 → 2.1 ao adicionar suporte a `i32`).
- O campo **POR QUE ESTÁ ASSIM** deve explicar decisões não óbvias (CDAB, proteção contra `NaN`, tratamento de sinal, etc.) — é o que evita "arqueologia" no futuro.
- O campo **DATA** é a data da **última alteração**, não da criação.

---

## 🌟 4. Exemplo Completo (Padrão VHP)

Abaixo, o exemplo real (simplificado) do nó `Decodifica e Formata`, **versão 2.1**, que serve como referência de excelência para todo o projeto. Inclui suporte a `f32`, `i32` e `bit`.

```javascript
/**
 * ============================================================
 *  FUNÇÃO: Decodifica e Formata
 * ============================================================
 *  AUTOR:      Rodrigo Honda
 *  DATA:       2026-12-16
 *  VERSÃO:     2.1
 *
 *  O QUE FAZ:
 *    Recebe a resposta bruta do Modbus, consulta os metadados da
 *    variável e converte para Float32 (CDAB), Inteiro 32 bits
 *    (CDAB) ou extrai Bit. Monta o payload do InfluxDB.
 *
 *  POR QUE ESTÁ ASSIM:
 *    O Citrino FX envia floats e inteiros de 32 bits com as
 *    palavras trocadas (CDAB). Adicionado suporte a 'i32' para
 *    variáveis em memória DM (DINT), como totalizadores e
 *    contadores inteiros.
 *
 *  ENTRADA:   msg.payload = [reg1, reg2]
 *  SAÍDA:     msg.payload = { fields: {...}, timestamp: ... }
 * ============================================================
 */

if (!msg.modbusRequest) return null;
const varName = msg.modbusRequest.name;
const meta = flow.get('vars_meta_mestre') || [];
const varInfo = meta.find(v => v.name === varName);

if (!varInfo || !Array.isArray(msg.payload) || msg.payload.length === 0) return null;

const varType = varInfo.type;
const bitPos = varInfo.bit || 0;
let val = null;

if (varType === 'f32') {
    if (msg.payload.length < 2) return null;
    const reg_low  = msg.payload[0];
    const reg_high = msg.payload[1];
    const buf = Buffer.alloc(4);
    buf.writeUInt16BE(reg_high & 0xFFFF, 0);
    buf.writeUInt16BE(reg_low  & 0xFFFF, 2);
    val = buf.readFloatBE(0);

} else if (varType === 'i32') {
    if (msg.payload.length < 2) return null;
    const reg_low  = msg.payload[0];
    const reg_high = msg.payload[1];
    // CDAB: palavra alta = segundo registro lido, palavra baixa = primeiro
    let raw = ((reg_high & 0xFFFF) << 16) | (reg_low & 0xFFFF);
    // Inteiro 32 bits com sinal (DINT). Se potência for sempre positiva, remover este if.
    if (raw & 0x80000000) raw = raw - 0x100000000;
    val = raw;

} else if (varType === 'bit') {
    const word = msg.payload[0];
    val = (word >> bitPos) & 1;
}

if (val === null || !Number.isFinite(val)) return null;

msg.measurement = 'plc_data';
msg.tags = { plc: 'mestre_231' };
msg.payload = {
    fields: { [varName]: val },
    timestamp: Date.now()
};

return msg;
```

> 💡 **Observação:** o nó `Decodifica e Formata` **não** precisa ser alterado para novas variáveis. Ele já suporta `f32`, `i32` e `bit`. Para adicionar uma variável, edite **apenas** o array `vars` no nó `Gerar Sequências` (ver POP-007).

---

## 📜 Histórico de Alterações

| Data | Alteração | Responsável |
| :--- | :--- | :--- |
| 10/12/2026 | Criação do documento (versão 2.0 do `Decodifica e Formata` — `f32` + `bit`). | Rodrigo Honda |
| 16/12/2026 | Suporte a `i32` documentado (seção 2.1 com tipos e quando usar; seção 2.2 com bloco CDAB de `i32`; seção 2.4 com referência ao MAPA e POP-007; seção 4 atualizada para versão 2.1 do exemplo). | Rodrigo Honda |

---
**Última atualização:** 16/12/2026
**Responsável:** Rodrigo Dos Santos Honda
```