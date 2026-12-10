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
| `addr` | Integer | Endereço Modbus calculado (Regra FERTRON) |
| `qty` | Integer | Quantidade de registradores (2 para float, 1 para bit) |
| `type` | String | `'f32'` (Float 32 bits) ou `'bit'` (Status) |
| `bit` | Integer | (Opcional) Posição do bit a ser extraído (se for status) |

### 2.2. Conversão de Float32 (Word-swapped CDAB)
> ⚠️ **ATENÇÃO CRÍTICA:** O CLP Citrino FX usa a ordem invertida de bytes (CDAB). A decodificação deve ser feita obrigatoriamente via alocação de Buffer, conforme abaixo:

```javascript
const reg_low  = msg.payload[0];
const reg_high = msg.payload[1];
const buf = Buffer.alloc(4);
buf.writeUInt16BE(reg_high & 0xFFFF, 0); // High word primeiro
buf.writeUInt16BE(reg_low  & 0xFFFF, 2); // Low word depois
const valorFloat = buf.readFloatBE(0);
```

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

---

## 🌟 4. Exemplo Completo (Padrão VHP)

Abaixo, o exemplo real (simplificado) do nó `Decodifica e Formata`, que serve como referência de excelência para todo o projeto.

```javascript
/**
 * ============================================================
 *  FUNÇÃO: Decodifica e Formata
 * ============================================================
 *  AUTOR:      Rodrigo Honda
 *  DATA:       2026-12-10
 *  VERSÃO:     2.0
 *
 *  O QUE FAZ:
 *    Recebe a resposta bruta do Modbus, consulta os metadados da
 *    variável e converte para Float32 (CDAB) ou extrai Bit.
 *    Monta o payload no padrão aceito pelo InfluxDB.
 *
 *  POR QUE ESTÁ ASSIM:
 *    O Citrino FX não envia floats em big-endian padrão. O Buffer
 *    inverte as palavras (reg_high e reg_low) para leitura correta.
 *
 *  ENTRADA:   msg.payload = [reg1, reg2]
 *  SAÍDA:     msg.payload = { fields: {...}, timestamp: ... }
 * ============================================================
 */

// 1. Validação inicial
if (!msg.modbusRequest) return null;
const varName = msg.modbusRequest.name;
const meta = flow.get('vars_meta_mestre') || [];
const varInfo = meta.find(v => v.name === varName);

if (!varInfo || !Array.isArray(msg.payload) || msg.payload.length === 0) {
    node.warn('Falha ao decodificar: metadados ou payload ausentes.');
    return null;
}

const varType = varInfo.type;
const bitPos = varInfo.bit || 0;
let val = null;

// 2. Decodificação
if (varType === 'f32') {
    if (msg.payload.length < 2) return null;
    // Buffer swap (CDAB) para Citrino FX
    const reg_low  = msg.payload[0];
    const reg_high = msg.payload[1];
    const buf = Buffer.alloc(4);
    buf.writeUInt16BE(reg_high & 0xFFFF, 0);
    buf.writeUInt16BE(reg_low  & 0xFFFF, 2);
    val = buf.readFloatBE(0);
} else if (varType === 'bit') {
    // Extração de bit (Status)
    const word = msg.payload[0];
    val = (word >> bitPos) & 1;
}

// 3. Proteção contra dados corrompidos (NaN / Infinity)
if (val === null || !Number.isFinite(val)) {
    node.warn('Valor inválido descartado: ' + varName);
    return null;
}

// 4. Formatação de saída (InfluxDB)
msg.measurement = 'plc_data';
msg.tags = { plc: 'mestre_231' };
msg.payload = {
    fields: { [varName]: val },
    timestamp: Date.now()
};

node.status({fill:"green", shape:"dot", text: varName + ": " + val});
return msg;
```

---
**Última atualização:** 10/12/2026  
**Responsável:** Rodrigo Dos Santos Honda