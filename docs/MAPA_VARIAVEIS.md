# 🗺️ Mapa de Variáveis — Data Historian VHP

Este documento é o **catálogo definitivo** das variáveis coletadas dos CLPs da usina. Ele serve como a ponte de comunicação entre a Automação (endereçamento de memória do CLP) e a TI (nomenclatura UNS no InfluxDB).

> ⚠️ **REGRA DE OURO DA ARQUITETURA:** 
> O Node-RED lê **exclusivamente** do CLP Centralizador da Fábrica (`192.168.6.231`). A coluna "IP Origem" indica de qual CLP de campo a informação se originou antes de ser agregada pelo CLP mestre.

---

## 📏 Regras de Nomenclatura (UNS)

Todas as variáveis seguem o padrão **Unified Namespace (UNS)** para facilitar a busca no banco de dados (InfluxDB) e a montagem dos relatórios (Telegram) e dashboards (Grafana). 
**Formato:** `Setor.Equipamento.Grandeza` (Ex: `Moenda.Rotacao.VPM`)

---

## ⚙️ Convenções e Matemática de Endereçamento FERTRON

O mapeamento não é um simples "-1". O CLP Citrino FX utiliza offsets de memória específicos para se comunicar via Modbus com o supervisório (IHM). 

### Fórmulas de Conversão (Citrino ➔ Modbus)

| Tipo de Variável no CLP | Fórmula de Conversão para Modbus (0-based) | Exemplo Real do Projeto |
| :--- | :--- | :--- |
| **RM** (Float / 32 bits) | `(Número RM * 2) + 52000` | `RM 1` ➔ `(1*2)+52000` = **52002** |
| **WM** (Word / Bit / Status) | `Número WM + 7001` | `WM 4000.14` ➔ `4000+7001` = **11001** (bit 14) |
| **DM** (Double Memory) | `(Número DM * 2) + 32001` | `DM 100` ➔ `(100*2)+32001` = **32201** |

> 💡 **Nota sobre o Supervisório:** O software supervisório exibe os endereços no formato `FP:52003` ou `4X:11001.14`. Esses valores já incluem a conversão de base 1 do próprio supervisório. O Node-RED utiliza o endereço calculado pela fórmula acima.

### Parâmetros da Conexão

| Parâmetro | Valor / Regra | Observação |
| :--- | :--- | :--- |
| **Protocolo** | Modbus/TCP | Comunicação sobre Ethernet industrial |
| **Porta / Unit ID** | Porta `502` / Unit ID `255` | Padrão adotado pelo supervisório e CLPs Citrino |
| **Function Code** | `FC 3` (Read Holding Registers) | **Estritamente Leitura.** O sistema nunca escreve nos CLPs. |
| **Ordem Float32** | `CDAB` (Word-swapped) | `reg2` = palavra alta, `reg1` = palavra baixa |
| **Taxa de Amostragem** | **7 segundos** | Realizado pelo Node-RED em *polling* escalonado |
| **Timezone** | Armazenamento em **UTC** | Conversão para `America/Sao_Paulo` nas queries de saída |

---

## 🗃️ Catálogo Completo de Variáveis (MVP)

Abaixo estão listadas todas as variáveis mapeadas e ativas no sistema, divididas por setor responsável.

### 🌾 Moenda
*IP Origem Principal: `192.168.6.224`*

| Tag UNS | Endereço Supervisório | Memória CLP | Fórmula Modbus (Node-RED) |
| :--- | :--- | :--- | :--- |
| `Moenda.PrimeiroAcionamento.RPM` | FP:52023 | RM 11 | (11*2)+52000 = 52022 |
| `Moenda.Rotacao.VPM` | FP:52223 | RM 111 | (111*2)+52000 = 52222 |
| `Moenda.Desfibrador.RPM` | FP:52005 | RM 2 | (2*2)+52000 = 52004 |
| `Moenda.AguaEmbebicao.Temperatura` | FP:52007 | RM 3 | (3*2)+52000 = 52006 |
| `Moenda.TanqueEmbebicao.Nivel` | FP:52009 | RM 4 | (4*2)+52000 = 52008 |
| `Moenda.TotalizadorAguaEmbebicao.Vazao` | FP:53079 | RM 539 | (539*2)+52000 = 53078 |
| `Moenda.TotalizadorAguaEmbebicaoANT.Vazao` | FP:53081 | RM 540 | (540*2)+52000 = 53080 |
| `Moenda.Terno01.Nivel` | FP:53081 | RM 540 | (540*2)+52000 = 53080 |
| `Moenda.AguaEmbebicao.Vazao` | FP:52013 | RM 6 | (6*2)+52000 = 52012 |
| `Moenda.EmOperacao.Status` | 4X:8191.1 | WM 1190.1 | 1190+7001 = 8191 (Bit 1) |

---

### 🔥 Caldeira
*IP Origem Principal: `192.168.6.220` (algumas via `192.168.6.228`)*

| Tag UNS | Endereço Supervisório | Memória CLP | Fórmula Modbus (Node-RED) |
| :--- | :--- | :--- | :--- |
| `Caldeira.VaporSaida.Vazao` | FP:52003 | RM 1 | (1*2)+52000 = 52002 |
| `Caldeira.Desaerador.Pressao` | FP:52021 | RM 10 | (10*2)+52000 = 52020 |
| `Caldeira.VaporEscape.Pressao` | FP:52023 | RM 11 | (11*2)+52000 = 52022 |
| `Caldeira.Desaerador.Temperatura` | FP:52023 | RM 11 | (11*2)+52000 = 52022 |
| `Caldeira.AguaAbrandada.Vazao` | FP:52025 | RM 12 | (12*2)+52000 = 52024 |
| `Caldeira.VaporSuperAquecido.Temperatura` | FP:52027 | RM 13 | (13*2)+52000 = 52026 |
| `Caldeira.AguaBruta.Vazao` | FP:52039 | RM 19 | (19*2)+52000 = 52038 |
| `Caldeira.AguaEntrada.Vazao` | FP:52005 | RM 2 | (2*2)+52000 = 52004 |
| `Caldeira.RedutoraVapor.Valvula` | FP:52479 | RM 239 | (239*2)+52000 = 52478 |
| `Caldeira.ControleTemperaturaDesaerador.Valvula` | FP:52571 | RM 285 | (285*2)+52000 = 52570 |
| `Caldeira.CondensadoEscapeV1.Vazao` | FP:52071 | RM 35 | (35*2)+52000 = 52070 |
| `Caldeira.Master.Pressao` | FP:52009 | RM 4 | (4*2)+52000 = 52008 |
| `Caldeira.Balao.Nivel` | FP:53001 | RM 500 | (500*2)+52000 = 53000 |
| `Caldeira.TotalizadorAguaBruta.Vazao` | FP:53085 | RM 542 | (542*2)+52000 = 53084 |
| `Caldeira.TotalizadorAguaBrutaANT.Vazao` | FP:53087 | RM 543 | (543*2)+52000 = 53086 |
| `Caldeira.TotalizadorAguaEntrada.Vazao` | FP:53091 | RM 545 | (545*2)+52000 = 53090 |
| `Caldeira.RedutoraVapor.Valvula_546` | FP:53093 | RM 546 | (546*2)+52000 = 53092 |
| `Caldeira.TotalizadorCondensado.Vazao` | FP:53097 | RM 548 | (548*2)+52000 = 53096 |
| `Caldeira.TotalizadorCondensadoANT.Vazao` | FP:53099 | RM 549 | (549*2)+52000 = 53098 |
| `Caldeira.TotalizadorAguaAbrandada.Vazao` | FP:53103 | RM 551 | (551*2)+52000 = 53102 |
| `Caldeira.TotalizadorAguaAbrandadaANT.Vazao` | FP:53105 | RM 552 | (552*2)+52000 = 53104 |
| `Caldeira.TotalizadorVapor.Vazao` | FP:53109 | RM 554 | (554*2)+52000 = 53108 |
| `Caldeira.TotalizadorVaporANT.Vazao` | FP:53111 | RM 555 | (555*2)+52000 = 53110 |
| `Caldeira.AguaAlimentacao.Pressao` | FP:52013 | RM 6 | (6*2)+52000 = 52012 |
| `Caldeira.AguaAbrandada.Nivel` | FP:52015 | RM 7 | (7*2)+52000 = 52014 |
| `Caldeira.AguaClarificada.Nivel` | FP:52017 | RM 8 | (8*2)+52000 = 52016 |
| `Caldeira.Desaerador.Nivel` | FP:52019 | RM 9 | (9*2)+52000 = 52018 |

---

### 🍬 Fábrica (Processo)
*IP Origem Principal: `192.168.6.228` (Evaporação) e `192.168.6.231` (Fábrica)*

| Tag UNS | Endereço Supervisório | Memória CLP | Fórmula Modbus (Node-RED) |
| :--- | :--- | :--- | :--- |
| `Fabrica.PH.Medicao` | FP:52001 | RM 0 | (0*2)+52000 = 52000 |
| `Fabrica.MassaB.Nivel` | FP:52003 | RM 1 | (1*2)+52000 = 52002 |
| `Fabrica.V1.Pressao` | FP:52025 | RM 12 | (12*2)+52000 = 52024 |
| `Fabrica.Dosado.Nivel` | FP:52027 | RM 13 | (13*2)+52000 = 52026 |
| `Fabrica.Xarope.Nivel` | FP:52027 | RM 13 | (13*2)+52000 = 52026 |
| `Fabrica.Clarificado.Vazao` | FP:52031 | RM 15 | (15*2)+52000 = 52030 |
| `Fabrica.BrixXarope.Valor` | FP:52033 | RM 16 | (16*2)+52000 = 52032 |
| `Fabrica.Decantador.Temperatura` | FP:52005 | RM 2 | (2*2)+52000 = 52004 |
| `Fabrica.MassaA.Nivel` | FP:52007 | RM 3 | (3*2)+52000 = 52006 |
| `Fabrica.Dosado.Vazao` | FP:52077 | RM 38 | (38*2)+52000 = 52076 |
| `Fabrica.Filtrado.Vazao` | FP:52079 | RM 39 | (39*2)+52000 = 52078 |
| `Fabrica.Xarope.Vazao` | FP:52081 | RM 40 | (40*2)+52000 = 52080 |
| `Fabrica.TotalizadorLodo.Vazao` | FP:52825 | RM 412 | (412*2)+52000 = 52824 |
| `Fabrica.TotalizadorLodoEND.Vazao` | FP:52827 | RM 413 | (413*2)+52000 = 52826 |
| `Fabrica.Lodo.Vazao` | FP:52085 | RM 42 | (42*2)+52000 = 52084 |
| `Fabrica.TotalizadorMelFinal.Vazao` | FP:53049 | RM 524 | (524*2)+52000 = 53048 |
| `Fabrica.TotalizadorMelFinalEND.Vazao` | FP:53051 | RM 525 | (525*2)+52000 = 53050 |
| `Fabrica.TotalizadorXarope.Vazao` | FP:53055 | RM 527 | (527*2)+52000 = 53054 |
| `Fabrica.TotalizadorXaropeANT.Vazao` | FP:53057 | RM 528 | (528*2)+52000 = 53056 |
| `Fabrica.TotalizadorFiltrado.Vazao` | FP:53061 | RM 530 | (530*2)+52000 = 53060 |
| `Fabrica.TotalizadorFiltradoANT.Vazao` | FP:53063 | RM 531 | (531*2)+52000 = 53062 |
| `Fabrica.TotalizadorClarificado.Vazao` | FP:53067 | RM 533 | (533*2)+52000 = 53066 |
| `Fabrica.TotalizadorClarificadoANT.Vazao` | FP:53069 | RM 534 | (534*2)+52000 = 53068 |
| `Fabrica.TotalizadorDosado.Vazao` | FP:53073 | RM 536 | (536*2)+52000 = 53072 |
| `Fabrica.TotalizadorDosadoANT.Vazao` | FP:53075 | RM 537 | (537*2)+52000 = 53074 |
| `Fabrica.Clarificado.Nivel` | FP:52015 | RM 7 | (7*2)+52000 = 52014 |
| `Fabrica.AguaBruta.Pressao` | FP:52017 | RM 8 | (8*2)+52000 = 52016 |
| `Fabrica.MelFinal.Vazao` | FP:52017 | RM 8 | (8*2)+52000 = 52016 |

#### 🟢 Status das Centrífugas (Massa A e Massa B)
*IP Origem: `192.168.6.231` (Fábrica)*

| Tag UNS | Endereço Supervisório (Bit) | Memória CLP | Fórmula Modbus (Node-RED) |
| :--- | :--- | :--- | :--- |
| `Fabrica.BMA01MassaA.Status` | 4X:11001.14 | WM 4000.14 | 4000+7001 = 11001 (Bit 14) |
| `Fabrica.BMA02MassaA.Status` | 4X:11001.15 | WM 4000.15 | 4000+7001 = 11001 (Bit 15) |
| `Fabrica.BMA03MassaA.Status` | 4X:11002.0 | WM 4001.0 | 4001+7001 = 11002 (Bit 0) |
| `Fabrica.BMA04MassaA.Status` | 4X:11002.1 | WM 4001.1 | 4001+7001 = 11002 (Bit 1) |
| `Fabrica.BMA05MassaA.Status` | 4X:11002.2 | WM 4001.2 | 4001+7001 = 11002 (Bit 2) |
| `Fabrica.BMA06MassaA.Status` | 4X:11002.13 | WM 4001.13 | 4001+7001 = 11002 (Bit 13) |
| `Fabrica.KONT01MassaB.Status` | 4X:11001.11 | WM 4000.11 | 4000+7001 = 11001 (Bit 11) |
| `Fabrica.KONT02MassaB.Status` | 4X:11001.12 | WM 4000.12 | 4000+7001 = 11001 (Bit 12) |
| `Fabrica.KONT03MassaB.Status` | 4X:11002.15 | WM 4000.13 | 4000+7001 = 11001 (Bit 15) |
| `Fabrica.KONT04MassaB.Status` | 4X:11003.5 | WM 4002.5 | 4002+7001 = 11003 (Bit 5) |
| `Fabrica.KONT05MassaB.Status` | 4X:11003.6 | WM 4002.6 | 4002+7001 = 11003 (Bit 6) |
| `Fabrica.KONT06MassaB.Status` | 4X:11003.8 | WM 4002.8 | 4002+7001 = 11003 (Bit 8) |

> ⚠️ **Regra de Negócio (BR-01):** `1` significa **Operando** (🔴) e `0` significa **Inativo** (🟢).

---

### ⚡ Geração e Concessionária
*IP Origem Principal: `192.168.6.65`*

| Tag UNS | Endereço Supervisório | Memória CLP | Fórmula Modbus (Node-RED) |
| :--- | :--- | :--- | :--- |
| `Concessionaria.Tensao` | FP:54007 | RM 1003 | (1003*2)+52000 = 54006 |
| `Concessionaria.Corrente` | FP:54013 | RM 1006 | (1006*2)+52000 = 54012 |
| `Concessionaria.Potencia` | FP:54021 | RM 1010 | (1010*2)+52000 = 54020 |
| `Concessionaria.Frequencia` | FP:54053 | RM 1026 | (1026*2)+52000 = 54052 |
| `Gerador.G2.PotenciaAtiva` | FP:53887 | RM 943 | (943*2)+52000 = 53886 |
| `Gerador.G1.RPM` | FP:52001 | RM 0 | (0*2)+52000 = 52000 |
| `Gerador.G1.Tensao` | FP:54067 | RM 1033 | (1033*2)+52000 = 54066 |
| `Gerador.G1.Corrente` | FP:54073 | RM 1036 | (1036*2)+52000 = 54072 |
| `Gerador.G1.Frequencia` | FP:54113 | RM 1056 | (1056*2)+52000 = 54112 |
| `Gerador.G2.Frequencia` | FP:54213 | RM 1106 | (1106*2)+52000 = 54212 |
| `Gerador.G2.Tensao` | FP:54225 | RM 1112 | (1112*2)+52000 = 54224 |
| `Gerador.G2.Corrente` | FP:54235 | RM 1117 | (1117*2)+52000 = 54234 |
| `Gerador.G2.RPM` | FP:52041 | RM 20 | (20*2)+52000 = 52040 |
| `Gerador.G1.PotenciaAtiva` | FP:54087 | RM 1043 | (1043*2)+52000 = 54086 |
| `Gerador.TotalizadorG1.PotenciaAtiva` | FP:53043 | RM 521 | (521*2)+52000 = 53042 |
| `Gerador.TotalizadorG1ANT.PotenciaAtiva` | FP:53045 | RM 522 | (522*2)+52000 = 53044 |
| `Gerador.TotalizadorG2.PotenciaAtiva` | FP:57143 | RM 571 | (571*2)+52000 = 53142 |
| `Gerador.TotalizadorG1G2.PotenciaAtiva` | FP:53149 | RM 574 | (574*2)+52000 = 53148 |
| `Gerador.TotalizadorG1G2ANT.PotenciaAtiva`| FP:53151 | RM 575 | (575*2)+52000 = 53150 |
| `Gerador.G1MAISG2.PotenciaAtiva` | FP:53155 | RM 577 | (577*2)+52000 = 53154 |

---

## ➕ Procedimento para Adicionar Nova Variável

Se a operação precisar de um novo dado no futuro, siga este fluxo de trabalho:

1. **Mapeamento:** Localize a tag no CSV original do supervisório.
2. **Memória:** Identifique se é RM (Float), WM (Bit) ou DM.
3. **Cálculo:** Aplique a fórmula FERTRON para achar o endereço Modbus (0-based).
4. **Nomenclatura:** Defina a tag UNS (`Setor.Equipamento.Grandeza`).
5. **Node-RED:** Adicione o registrador no nó Modbus (respeitando a ordem CDAB para floats).
6. **Validação:** Teste por 1 minuto e compare o valor no Grafana com o supervisório físico.
7. **Documentação:** Adicione a nova variável na tabela deste documento com a data do teste.

---
**Última atualização:** 10/12/2026  
**Responsável:** Rodrigo Dos Santos Honda