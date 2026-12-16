# 🗺️ Mapa de Variáveis — Data Historian VHP

Este documento é o **catálogo de referência cruzada** entre o que existe no InfluxDB (tags UNS / fields) e o que existe no CLP Mestre Centralizador (endereços Modbus). Ele é a fonte para consulta rápida e auditoria — **não** contém procedimento operacional.

> ⚠️ **REGRA DE OURO DA ARQUITETURA:**
> O Node-RED lê **exclusivamente** do CLP Centralizador da Fábrica (`192.168.6.231`). Todos os endereços listados abaixo são **endereços de memória do CLP Mestre** — não dos CLPs de campo.

> 🔀 **Caminho da informação (resumo):** CLPs de campo (Moenda `224`, Caldeira `220`, Evaporação `228`, Gerador `65`) → **CLP Mestre da Fábrica (`192.168.6.231`)** → Node-RED → InfluxDB. O CLP Mestre agrega os dados dos CLPs de campo em sua própria memória; o Node-RED lê apenas do Mestre. Cada CLP de campo possui endereçamento próprio (não listado aqui). A justificativa arquitetural (topologia de agregação) está detalhada em `docs/ARQUITETURA.md`.

> 📌 **FONTE DE VERDADE:** os valores da coluna **"Endereço Modbus (addr)"** refletem exatamente o array `vars` do nó `Gerar Sequências` do fluxo Node-RED em produção. Em caso de divergência entre este documento e o fluxo, **o fluxo prevalece** — e este documento deve ser corrigido.

> 🛠️ **Para ADICIONAR, MODIFICAR ou EXCLUIR uma variável**, siga o procedimento formal em [`docs/POPs/POP-007_Manutencao_Variaveis.md`](POPs/POP-007_Manutencao_Variaveis.md). Este documento é apenas o catálogo.

---

## 📏 Regras de Nomenclatura (UNS)

Todas as variáveis seguem o padrão **Unified Namespace (UNS)** para facilitar a busca no banco de dados (InfluxDB) e a montagem dos relatórios (Telegram) e dashboards (Grafana).

**Formato:** `Setor.Equipamento.Grandeza` (Ex: `Moenda.Rotacao.VPM`)

No InfluxDB, cada tag UNS vira um **field** dentro da measurement `plc_data`, com tag `plc=mestre_231`.

---

## ⚙️ Convenções de Endereçamento e Coleta (Padrão FERTRON)

| Parâmetro | Valor / Regra | Observação |
| :--- | :--- | :--- |
| **Protocolo** | Modbus/TCP | Comunicação sobre Ethernet industrial |
| **Porta / Unit ID** | Porta `502` / Unit ID `255` | Padrão adotado pelo supervisório e CLPs Citrino |
| **Function Code** | `FC 3` (Read Holding Registers) | **Estritamente Leitura.** O sistema nunca escreve nos CLPs. |
| **Ordem Float32** | `CDAB` (Word-swapped) | `reg2` = palavra alta, `reg1` = palavra baixa |
| **Ordem Int32 (DM)** | `CDAB` (Word-swapped) | Mesma inversão de palavras do float32 |
| **Tipos suportados** | `f32`, `i32`, `bit` | `f32`/`i32` → `qty: 2`; `bit` → `qty: 1` + campo `bit` |
| **Taxa de Amostragem** | **7 segundos** | Realizado pelo Node-RED em *polling* escalonado |
| **Timezone** | Armazenamento em **UTC** | Conversão para `America/Sao_Paulo` nas queries de saída |

### 🧮 Fórmulas de Conversão de Memória (Citrino FX) — **0-based**

> ⚠️ **ATENÇÃO — OFF-BY-ONE:** o CSV do supervisório usa endereçamento **1-based** (`FP:`, `4X:`). O Node-RED opera **0-based** (endereço enviado no frame Modbus). As fórmulas abaixo usam **52000 / 7000 / 32000** (não 52001 / 7001 / 32001). Aplicar a fórmula 1-based gera leitura deslocada em 1 registrador — normalmente resultando em `0` ou valor corrompido.

| Memória | Tipo | Fórmula (0-based) | Exemplo |
| :--- | :--- | :--- | :--- |
| `RM` | Float32 | `addr = (RM × 2) + 52000` | RM 1 → 52002 |
| `WM` | Bit | `addr = WM + 7000` (+ posição do bit) | WM 4000.14 → 11000.14 |
| `DM` | Int32 | `addr = (DM × 2) + 32000` | DM 643 → 33286 |

**Conversão inversa (auditoria):** `RM = (addr − 52000) / 2` · `WM = addr − 7000` · `DM = (addr − 32000) / 2`

---

## 🗃️ Catálogo Completo de Variáveis (MVP)

> ℹ️ **Coluna "IP Origem" = `192.168.6.231` (CLP Mestre)** em todas as linhas. O sub-cabeçalho de cada setor indica o **CLP de campo** de onde o dado se origina antes de ser agregado pelo Mestre.

### 🌾 Moenda
*CLP de campo: `192.168.6.224`*

| Tag UNS | Tipo | Endereço Modbus (addr) | Memória CLP Mestre | IP Origem |
| :--- | :--- | :--- | :--- | :--- |
| `Moenda.PrimeiroAcionamento.RPM` | f32 | 53240 | RM 620 | 192.168.6.231 |
| `Moenda.Rotacao.VPM` | f32 | 53242 | RM 621 | 192.168.6.231 |
| `Moenda.Desfibrador.RPM` | f32 | 53244 | RM 622 | 192.168.6.231 |
| `Moenda.AguaEmbebicao.Temperatura` | f32 | 53246 | RM 623 | 192.168.6.231 |
| `Moenda.TanqueEmbebicao.Nivel` | f32 | 53248 | RM 624 | 192.168.6.231 |
| `Moenda.TotalizadorAguaEmbebicao.Vazao` | f32 | 53078 | RM 539 | 192.168.6.231 |
| `Moenda.TotalizadorAguaEmbebicaoANT.Vazao` | f32 | 53080 | RM 540 | 192.168.6.231 |
| `Moenda.Terno01.Nivel` | f32 | 53250 | RM 625 | 192.168.6.231 |
| `Moenda.AguaEmbebicao.Vazao` | f32 | 53252 | RM 626 | 192.168.6.231 |
| `Moenda.EmOperacao.Status` | bit | 7600.1 | WM 600.1 | 192.168.6.231 |

---

### 🔥 Caldeira
*CLP de campo: `192.168.6.220` (algumas variáveis originadas via `192.168.6.228`)*

| Tag UNS | Tipo | Endereço Modbus (addr) | Memória CLP Mestre | IP Origem |
| :--- | :--- | :--- | :--- | :--- |
| `Caldeira.VaporSaida.Vazao` | f32 | 53300 | RM 650 | 192.168.6.231 |
| `Caldeira.Desaerador.Pressao` | f32 | 53302 | RM 651 | 192.168.6.231 |
| `Caldeira.VaporEscape.Pressao` | f32 | 53224 | RM 612 | 192.168.6.231 |
| `Caldeira.Desaerador.Temperatura` | f32 | 53304 | RM 652 | 192.168.6.231 |
| `Caldeira.AguaAbrandada.Vazao` | f32 | 53306 | RM 653 | 192.168.6.231 |
| `Caldeira.VaporSuperAquecido.Temperatura` | f32 | 53308 | RM 654 | 192.168.6.231 |
| `Caldeira.AguaBruta.Vazao` | f32 | 53310 | RM 655 | 192.168.6.231 |
| `Caldeira.AguaEntrada.Vazao` | f32 | 53312 | RM 656 | 192.168.6.231 |
| `Caldeira.RedutoraVapor.Valvula` | f32 | 53314 | RM 657 | 192.168.6.231 |
| `Caldeira.ControleTemperaturaDesaerador.Valvula` | f32 | 53316 | RM 658 | 192.168.6.231 |
| `Caldeira.CondensadoEscapeV1.Vazao` | f32 | 53226 | RM 613 | 192.168.6.231 |
| `Caldeira.Master.Pressao` | f32 | 53318 | RM 659 | 192.168.6.231 |
| `Caldeira.Balao.Nivel` | f32 | 53320 | RM 660 | 192.168.6.231 |
| `Caldeira.TotalizadorAguaBruta.Vazao` | f32 | 53084 | RM 542 | 192.168.6.231 |
| `Caldeira.TotalizadorAguaBrutaANT.Vazao` | f32 | 53086 | RM 543 | 192.168.6.231 |
| `Caldeira.TotalizadorAguaEntrada.Vazao` | f32 | 53090 | RM 545 | 192.168.6.231 |
| `Caldeira.TotalizadorAguaEntradaANT.Vazao` | f32 | 53092 | RM 546 | 192.168.6.231 |
| `Caldeira.TotalizadorCondensado.Vazao` | f32 | 53096 | RM 548 | 192.168.6.231 |
| `Caldeira.TotalizadorCondensadoANT.Vazao` | f32 | 53098 | RM 549 | 192.168.6.231 |
| `Caldeira.TotalizadorAguaAbrandada.Vazao` | f32 | 53102 | RM 551 | 192.168.6.231 |
| `Caldeira.TotalizadorAguaAbrandadaANT.Vazao` | f32 | 53104 | RM 552 | 192.168.6.231 |
| `Caldeira.TotalizadorVapor.Vazao` | f32 | 53108 | RM 554 | 192.168.6.231 |
| `Caldeira.TotalizadorVaporANT.Vazao` | f32 | 53110 | RM 555 | 192.168.6.231 |
| `Caldeira.AguaAlimentacao.Pressao` | f32 | 53322 | RM 661 | 192.168.6.231 |
| `Caldeira.AguaAbrandada.Nivel` | f32 | 53324 | RM 662 | 192.168.6.231 |
| `Caldeira.AguaClarificada.Nivel` | f32 | 53326 | RM 663 | 192.168.6.231 |
| `Caldeira.Desaerador.Nivel` | f32 | 53328 | RM 664 | 192.168.6.231 |

---

### 🍬 Fábrica (Processo)
*CLP de campo: `192.168.6.228` (Evaporação) e `192.168.6.231` (Fábrica)*

| Tag UNS | Tipo | Endereço Modbus (addr) | Memória CLP Mestre | IP Origem |
| :--- | :--- | :--- | :--- | :--- |
| `Fabrica.PH.Medicao` | f32 | 53200 | RM 600 | 192.168.6.231 |
| `Fabrica.MassaB.Nivel` | f32 | 52002 | RM 1 | 192.168.6.231 |
| `Fabrica.V1.Pressao` | f32 | 53202 | RM 601 | 192.168.6.231 |
| `Fabrica.Dosado.Nivel` | f32 | 53204 | RM 602 | 192.168.6.231 |
| `Fabrica.Xarope.Nivel` | f32 | 52026 | RM 13 | 192.168.6.231 |
| `Fabrica.Clarificado.Vazao` | f32 | 53206 | RM 603 | 192.168.6.231 |
| `Fabrica.BrixXarope.Valor` | f32 | 53208 | RM 604 | 192.168.6.231 |
| `Fabrica.Decantador.Temperatura` | f32 | 53210 | RM 605 | 192.168.6.231 |
| `Fabrica.MassaA.Nivel` | f32 | 52006 | RM 3 | 192.168.6.231 |
| `Fabrica.Dosado.Vazao` | f32 | 53212 | RM 606 | 192.168.6.231 |
| `Fabrica.Filtrado.Vazao` | f32 | 53214 | RM 607 | 192.168.6.231 |
| `Fabrica.Xarope.Vazao` | f32 | 53216 | RM 608 | 192.168.6.231 |
| `Fabrica.TotalizadorLodo.Vazao` | f32 | 52824 | RM 412 | 192.168.6.231 |
| `Fabrica.TotalizadorLodoEND.Vazao` | f32 | 52826 | RM 413 | 192.168.6.231 |
| `Fabrica.Lodo.Vazao` | f32 | 53218 | RM 609 | 192.168.6.231 |
| `Fabrica.TotalizadorMelFinal.Vazao` | f32 | 53048 | RM 524 | 192.168.6.231 |
| `Fabrica.TotalizadorMelFinalEND.Vazao` | f32 | 53050 | RM 525 | 192.168.6.231 |
| `Fabrica.TotalizadorXarope.Vazao` | f32 | 53054 | RM 527 | 192.168.6.231 |
| `Fabrica.TotalizadorXaropeANT.Vazao` | f32 | 53056 | RM 528 | 192.168.6.231 |
| `Fabrica.TotalizadorFiltrado.Vazao` | f32 | 53060 | RM 530 | 192.168.6.231 |
| `Fabrica.TotalizadorFiltradoANT.Vazao` | f32 | 53062 | RM 531 | 192.168.6.231 |
| `Fabrica.TotalizadorClarificado.Vazao` | f32 | 53066 | RM 533 | 192.168.6.231 |
| `Fabrica.TotalizadorClarificadoANT.Vazao` | f32 | 53068 | RM 534 | 192.168.6.231 |
| `Fabrica.TotalizadorDosado.Vazao` | f32 | 53072 | RM 536 | 192.168.6.231 |
| `Fabrica.TotalizadorDosadoANT.Vazao` | f32 | 53074 | RM 537 | 192.168.6.231 |
| `Fabrica.Clarificado.Nivel` | f32 | 53220 | RM 610 | 192.168.6.231 |
| `Fabrica.AguaBruta.Pressao` | f32 | 53222 | RM 611 | 192.168.6.231 |
| `Fabrica.MelFinal.Vazao` | f32 | 52016 | RM 8 | 192.168.6.231 |

#### 🟢 Status das Centrífugas (Massa A e Massa B)
*CLP de campo: `192.168.6.231` (Fábrica)*

| Tag UNS | Tipo | Endereço Modbus (addr) | Memória CLP Mestre (WM) | IP Origem |
| :--- | :--- | :--- | :--- | :--- |
| `Fabrica.BMA01MassaA.Status` | bit | 11000.14 | WM 4000.14 | 192.168.6.231 |
| `Fabrica.BMA02MassaA.Status` | bit | 11000.15 | WM 4000.15 | 192.168.6.231 |
| `Fabrica.BMA03MassaA.Status` | bit | 11001.0 | WM 4001.0 | 192.168.6.231 |
| `Fabrica.BMA04MassaA.Status` | bit | 11001.1 | WM 4001.1 | 192.168.6.231 |
| `Fabrica.BMA05MassaA.Status` | bit | 11001.2 | WM 4001.2 | 192.168.6.231 |
| `Fabrica.BMA06MassaA.Status` | bit | 11001.13 | WM 4001.13 | 192.168.6.231 |
| `Fabrica.KONT01MassaB.Status` | bit | 11000.11 | WM 4000.11 | 192.168.6.231 |
| `Fabrica.KONT02MassaB.Status` | bit | 11000.12 | WM 4000.12 | 192.168.6.231 |
| `Fabrica.KONT03MassaB.Status` | bit | 11000.13 | WM 4000.13 | 192.168.6.231 |
| `Fabrica.KONT04MassaB.Status` | bit | 11002.5 | WM 4002.5 | 192.168.6.231 |
| `Fabrica.KONT05MassaB.Status` | bit | 11002.6 | WM 4002.6 | 192.168.6.231 |
| `Fabrica.KONT06MassaB.Status` | bit | 11002.8 | WM 4002.8 | 192.168.6.231 |

> ⚠️ **Regra de Negócio (BR-01):** para os status acima, `1` significa **Operando** (🔴) e `0` significa **Inativo** (🟢).

---

### ⚡ Geração e Concessionária
*CLP de campo: `192.168.6.65` (medição) / `192.168.6.231` (totalizadores)*

| Tag UNS | Tipo | Endereço Modbus (addr) | Memória CLP Mestre | IP Origem |
| :--- | :--- | :--- | :--- | :--- |
| `Concessionaria.Tensao` | f32 | 53260 | RM 630 | 192.168.6.231 |
| `Concessionaria.Corrente` | f32 | 53262 | RM 631 | 192.168.6.231 |
| `Concessionaria.Potencia` | f32 | 53264 | RM 632 | 192.168.6.231 |
| `Concessionaria.Frequencia` | f32 | 53266 | RM 633 | 192.168.6.231 |
| `Gerador.G2.PotenciaAtiva` | f32 | 53158 | RM 579 | 192.168.6.231 |
| `Gerador.G1.RPM` | f32 | 53268 | RM 634 | 192.168.6.231 |
| `Gerador.G1.Tensao` | f32 | 53270 | RM 635 | 192.168.6.231 |
| `Gerador.G1.Corrente` | f32 | 53272 | RM 636 | 192.168.6.231 |
| `Gerador.G1.Frequencia` | f32 | 53274 | RM 637 | 192.168.6.231 |
| `Gerador.G2.Frequencia` | f32 | 53276 | RM 638 | 192.168.6.231 |
| `Gerador.G2.Tensao` | f32 | 53278 | RM 639 | 192.168.6.231 |
| `Gerador.G2.Corrente` | f32 | 53280 | RM 640 | 192.168.6.231 |
| `Gerador.G2.RPM` | f32 | 53282 | RM 641 | 192.168.6.231 |
| `Gerador.G1.PotenciaAtiva` | f32 | 53284 | RM 642 | 192.168.6.231 |
| `Gerador.TotalizadorG1.PotenciaAtiva` | f32 | 53042 | RM 521 | 192.168.6.231 |
| `Gerador.TotalizadorG1ANT.PotenciaAtiva` | f32 | 53044 | RM 522 | 192.168.6.231 |
| `Gerador.TotalizadorG2.PotenciaAtiva` | f32 | 53140 | RM 570 | 192.168.6.231 |
| `Gerador.TotalizadorG2ANT.PotenciaAtiva` | f32 | 53142 | RM 571 | 192.168.6.231 |
| `Gerador.TotalizadorG1G2.PotenciaAtiva` | f32 | 53148 | RM 574 | 192.168.6.231 |
| `Gerador.TotalizadorG1G2ANT.PotenciaAtiva` | f32 | 53150 | RM 575 | 192.168.6.231 |
| `Gerador.G1MAISG2.PotenciaAtiva` | f32 | 53154 | RM 577 | 192.168.6.231 |

---

## 📜 Histórico de Alterações

| Data | Alteração | Responsável |
| :--- | :--- | :--- |
| 10/12/2026 | Criação do documento (MVP). | Rodrigo Honda |
| 16/12/2026 | Fórmulas corrigidas para 0-based; tabelas recalculadas a partir do fluxo em produção; `Gerador.G2.PotenciaAtiva` → RM 579 (addr 53158); inclusão de `Gerador.TotalizadorG2ANT.PotenciaAtiva` (addr 53142); correção de `Fabrica.KONT03MassaB.Status` (11000.13) e `Moenda.EmOperacao.Status` (7600.1); procedimento movido para POP. | Rodrigo Honda |
| 16/12/2026 | Correções pós-revisão: coluna "IP Origem" padronizada para `192.168.6.231` (CLP Mestre); descrição breve do caminho da informação adicionada; POP renumerado para **POP-007** com escopo ampliado (inclusão, modificação e exclusão). | Rodrigo Honda |

> 📌 **Observação de manutenção:** o nó `Gerar Sequências` está rotulado como `(94)`, mas o array `vars` contém atualmente **98** variáveis. Recomenda-se renomear o nó para `Gerar Sequências (98)` no próximo deploy.

---
**Última atualização:** 16/12/2026
**Responsável:** Rodrigo Dos Santos Honda