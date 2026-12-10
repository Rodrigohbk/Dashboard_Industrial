Excelente correção! Você está absolutamente certo. Eu havia aplicado uma regra genérica de subtração (-1), mas a **FERTRON utiliza um mapeamento matemático específico (Offset)** para comunicar o CLP Citrino com o Supervisório. 

Essa é uma informação crucial de engenharia de automação. O cálculo real é:
*   **RM (Reais / Float32 - FP:)**: `(Número RM * 2) + 52001 = Endereço Modbus`. *(Nota: O CSV já traz o resultado dessa conta na coluna do supervisório)*.
*   **WM (Word Memory / Bits - 4X:)**: `Número WM + 7001 = Endereço Modbus`. *(Ex: WM 4000.14 + 7001 = 11001.14)*.
*   **DM (Double Memory)**: `(Número DM * 2) + 32001 = Endereço Modbus`.

Atualizei o documento `MAPA_VARIAVEIS.md` com essa regra de ouro da FERTRON, deixando a documentação tecnicamente impecável para a equipe de automação e para os recrutadores. 

Substitua o conteúdo do seu `MAPA_VARIAVEIS.md` por este:

---

# 🗺️ Mapa de Variáveis — Data Historian VHP

Este documento é o **catálogo definitivo** das variáveis coletadas dos CLPs da usina. Ele serve como a ponte de comunicação entre a Automação (endereços Modbus) e a TI (nomenclatura UNS no InfluxDB).

> ⚠️ **REGRA DE OURO DA ARQUITETURA:** 
> O Node-RED lê **exclusivamente** do CLP Centralizador da Fábrica (`192.168.6.231`). A coluna "IP Origem" indica de qual CLP de campo a informação se originou antes de ser agregada pelo CLP mestre.

---

## 📏 Regras de Nomenclatura (UNS)

Todas as variáveis seguem o padrão **Unified Namespace (UNS)** para facilitar a busca no banco de dados (InfluxDB) e a montagem dos relatórios (Telegram) e dashboards (Grafana). 

**Formato:** `Setor.Equipamento.Grandeza` (Ex: `Moenda.Rotacao.VPM`)

---

## ⚙️ Convenções de Endereçamento e Coleta (Padrão FERTRON)

A comunicação entre o CLP Citrino FX e o Supervisório (IHM) utiliza um mapeamento de memória específico (Offset). Para realizar a leitura via Modbus/TCP no Node-RED, aplicamos as seguintes regras matemáticas:

| Parâmetro | Valor / Regra | Observação |
| :--- | :--- | :--- |
| **Protocolo** | Modbus/TCP | Comunicação sobre Ethernet industrial |
| **Porta / Unit ID** | Porta `502` / Unit ID `255` | Padrão adotado pelo supervisório e CLPs Citrino |
| **Function Code** | `FC 3` (Read Holding Registers) | **Estritamente Leitura.** O sistema nunca escreve nos CLPs. |
| **Ordem Float32** | `CDAB` (Word-swapped) | `reg2` = palavra alta, `reg1` = palavra baixa |
| **Taxa de Amostragem** | **7 segundos** | Realizado pelo Node-RED em *polling* escalonado |
| **Timezone** | Armazenamento em **UTC** | Conversão para `America/Sao_Paulo` nas queries de saída |

### 🧮 Fórmulas de Conversão de Memória (Citrino FX)

> 📌 **Como descobrir o endereço Modbus a ser lido no Node-RED:**
> *   **Variáveis Reais (Float32 / `FP:` no CSV):** Utiliza a memória `RM`. 
>     Fórmula: `(Número RM * 2) + 52001 = Endereço Modbus`.
>     *Exemplo:* RM 1 ➔ `(1 * 2) + 52001 = 52003`.
> *   **Variáveis Inteiras / Status (Bit / `4X:` no CSV):** Utiliza a memória `WM`. 
>     Fórmula: `Número WM + 7001 = Endereço Modbus` (mantendo o ponto do bit).
>     *Exemplo:* WM 4000.14 ➔ `4000 + 7001 = 11001.14`.
> *   **Variáveis Inteiras Longas (Double):** Utiliza a memória `DM`.
>     Fórmula: `(Número DM * 2) + 32001 = Endereço Modbus`.

---

## 🗃️ Catálogo Completo de Variáveis (MVP)

Abaixo estão listadas todas as variáveis mapeadas e ativas no sistema, divididas por setor responsável. *(O endereço "Supervisório" já reflete o cálculo final de Offset para facilitar a configuração no Node-RED).*

### 🌾 Moenda
*IP Origem Principal: `192.168.6.224`*

| Tag UNS | Endereço Supervisório | Memória CLP (RM/WM) | IP Origem |
| :--- | :--- | :--- | :--- |
| `Moenda.PrimeiroAcionamento.RPM` | FP:52023 | RM 11 | 192.168.6.224 |
| `Moenda.Rotacao.VPM` | FP:52223 | RM 111 | 192.168.6.224 |
| `Moenda.Desfibrador.RPM` | FP:52005 | RM 2 | 192.168.6.224 |
| `Moenda.AguaEmbebicao.Temperatura` | FP:52007 | RM 3 | 192.168.6.224 |
| `Moenda.TanqueEmbebicao.Nivel` | FP:52009 | RM 4 | 192.168.6.224 |
| `Moenda.TotalizadorAguaEmbebicao.Vazao` | FP:53079 | RM 539 | 192.168.6.231 |
| `Moenda.TotalizadorAguaEmbebicaoANT.Vazao` | FP:53081 | RM 540 | 192.168.6.231 |
| `Moenda.Terno01.Nivel` | FP:53081 | RM 540 | 192.168.6.224 |
| `Moenda.AguaEmbebicao.Vazao` | FP:52013 | RM 6 | 192.168.6.224 |
| `Moenda.EmOperacao.Status` | 4X:8191.1 | WM 1190.1 | 192.168.6.224 |

---

### 🔥 Caldeira
*IP Origem Principal: `192.168.6.220` (algumas via `192.168.6.228`)*

| Tag UNS | Endereço Supervisório | Memória CLP (RM) | IP Origem |
| :--- | :--- | :--- | :--- |
| `Caldeira.VaporSaida.Vazao` | FP:52003 | RM 1 | 192.168.6.220 |
| `Caldeira.Desaerador.Pressao` | FP:52021 | RM 10 | 192.168.6.220 |
| `Caldeira.VaporEscape.Pressao` | FP:52023 | RM 11 | 192.168.6.228 |
| `Caldeira.Desaerador.Temperatura` | FP:52023 | RM 11 | 192.168.6.220 |
| `Caldeira.AguaAbrandada.Vazao` | FP:52025 | RM 12 | 192.168.6.220 |
| `Caldeira.VaporSuperAquecido.Temperatura` | FP:52027 | RM 13 | 192.168.6.220 |
| `Caldeira.AguaBruta.Vazao` | FP:52039 | RM 19 | 192.168.6.220 |
| `Caldeira.AguaEntrada.Vazao` | FP:52005 | RM 2 | 192.168.6.220 |
| `Caldeira.RedutoraVapor.Valvula` | FP:52479 | RM 239 | 192.168.6.220 |
| `Caldeira.ControleTemperaturaDesaerador.Valvula` | FP:52571 | RM 285 | 192.168.6.220 |
| `Caldeira.CondensadoEscapeV1.Vazao` | FP:52071 | RM 35 | 192.168.6.228 |
| `Caldeira.Master.Pressao` | FP:52009 | RM 4 | 192.168.6.220 |
| `Caldeira.Balao.Nivel` | FP:53001 | RM 500 | 192.168.6.220 |
| `Caldeira.TotalizadorAguaBruta.Vazao` | FP:53085 | RM 542 | 192.168.6.231 |
| `Caldeira.TotalizadorAguaBrutaANT.Vazao` | FP:53087 | RM 543 | 192.168.6.231 |
| `Caldeira.TotalizadorAguaEntrada.Vazao` | FP:53091 | RM 545 | 192.168.6.231 |
| `Caldeira.RedutoraVapor.Valvula_546` | FP:53093 | RM 546 | 192.168.6.231 |
| `Caldeira.TotalizadorCondensado.Vazao` | FP:53097 | RM 548 | 192.168.6.231 |
| `Caldeira.TotalizadorCondensadoANT.Vazao` | FP:53099 | RM 549 | 192.168.6.231 |
| `Caldeira.TotalizadorAguaAbrandada.Vazao` | FP:53103 | RM 551 | 192.168.6.231 |
| `Caldeira.TotalizadorAguaAbrandadaANT.Vazao` | FP:53105 | RM 552 | 192.168.6.231 |
| `Caldeira.TotalizadorVapor.Vazao` | FP:53109 | RM 554 | 192.168.6.231 |
| `Caldeira.TotalizadorVaporANT.Vazao` | FP:53111 | RM 555 | 192.168.6.231 |
| `Caldeira.AguaAlimentacao.Pressao` | FP:52013 | RM 6 | 192.168.6.220 |
| `Caldeira.AguaAbrandada.Nivel` | FP:52015 | RM 7 | 192.168.6.220 |
| `Caldeira.AguaClarificada.Nivel` | FP:52017 | RM 8 | 192.168.6.220 |
| `Caldeira.Desaerador.Nivel` | FP:52019 | RM 9 | 192.168.6.220 |

---

### 🍬 Fábrica (Processo)
*IP Origem Principal: `192.168.6.228` (Evaporação) e `192.168.6.231` (Fábrica)*

| Tag UNS | Endereço Supervisório | Memória CLP (RM) | IP Origem |
| :--- | :--- | :--- | :--- |
| `Fabrica.PH.Medicao` | FP:52001 | RM 0 | 192.168.6.228 |
| `Fabrica.MassaB.Nivel` | FP:52003 | RM 1 | 192.168.6.231 |
| `Fabrica.V1.Pressao` | FP:52025 | RM 12 | 192.168.6.228 |
| `Fabrica.Dosado.Nivel` | FP:52027 | RM 13 | 192.168.6.228 |
| `Fabrica.Xarope.Nivel` | FP:52027 | RM 13 | 192.168.6.231 |
| `Fabrica.Clarificado.Vazao` | FP:52031 | RM 15 | 192.168.6.228 |
| `Fabrica.BrixXarope.Valor` | FP:52033 | RM 16 | 192.168.6.228 |
| `Fabrica.Decantador.Temperatura` | FP:52005 | RM 2 | 192.168.6.228 |
| `Fabrica.MassaA.Nivel` | FP:52007 | RM 3 | 192.168.6.231 |
| `Fabrica.Dosado.Vazao` | FP:52077 | RM 38 | 192.168.6.228 |
| `Fabrica.Filtrado.Vazao` | FP:52079 | RM 39 | 192.168.6.228 |
| `Fabrica.Xarope.Vazao` | FP:52081 | RM 40 | 192.168.6.228 |
| `Fabrica.TotalizadorLodo.Vazao` | FP:52825 | RM 412 | 192.168.6.231 |
| `Fabrica.TotalizadorLodoEND.Vazao` | FP:52827 | RM 413 | 192.168.6.231 |
| `Fabrica.Lodo.Vazao` | FP:52085 | RM 42 | 192.168.6.228 |
| `Fabrica.TotalizadorMelFinal.Vazao` | FP:53049 | RM 524 | 192.168.6.231 |
| `Fabrica.TotalizadorMelFinalEND.Vazao` | FP:53051 | RM 525 | 192.168.6.231 |
| `Fabrica.TotalizadorXarope.Vazao` | FP:53055 | RM 527 | 192.168.6.231 |
| `Fabrica.TotalizadorXaropeANT.Vazao` | FP:53057 | RM 528 | 192.168.6.231 |
| `Fabrica.TotalizadorFiltrado.Vazao` | FP:53061 | RM 530 | 192.168.6.231 |
| `Fabrica.TotalizadorFiltradoANT.Vazao` | FP:53063 | RM 531 | 192.168.6.231 |
| `Fabrica.TotalizadorClarificado.Vazao` | FP:53067 | RM 533 | 192.168.6.231 |
| `Fabrica.TotalizadorClarificadoANT.Vazao` | FP:53069 | RM 534 | 192.168.6.231 |
| `Fabrica.TotalizadorDosado.Vazao` | FP:53073 | RM 536 | 192.168.6.231 |
| `Fabrica.TotalizadorDosadoANT.Vazao` | FP:53075 | RM 537 | 192.168.6.231 |
| `Fabrica.Clarificado.Nivel` | FP:52015 | RM 7 | 192.168.6.228 |
| `Fabrica.AguaBruta.Pressao` | FP:52017 | RM 8 | 192.168.6.228 |
| `Fabrica.MelFinal.Vazao` | FP:52017 | RM 8 | 192.168.6.231 |

#### 🟢 Status das Centrífugas (Massa A e Massa B)
*IP Origem: `192.168.6.231` (Fábrica)*

| Tag UNS | Endereço Supervisório (Bit) | Memória CLP (WM) |
| :--- | :--- | :--- |
| `Fabrica.BMA01MassaA.Status` | 4X:11001.14 | WM 4000.14 |
| `Fabrica.BMA02MassaA.Status` | 4X:11001.15 | WM 4000.15 |
| `Fabrica.BMA03MassaA.Status` | 4X:11002.0 | WM 4001.0 |
| `Fabrica.BMA04MassaA.Status` | 4X:11002.1 | WM 4001.1 |
| `Fabrica.BMA05MassaA.Status` | 4X:11002.2 | WM 4001.2 |
| `Fabrica.BMA06MassaA.Status` | 4X:11002.13 | WM 4001.13 |
| `Fabrica.KONT01MassaB.Status` | 4X:11001.11 | WM 4000.11 |
| `Fabrica.KONT02MassaB.Status` | 4X:11001.12 | WM 4000.12 |
| `Fabrica.KONT03MassaB.Status` | 4X:11002.15 | WM 4000.13 |
| `Fabrica.KONT04MassaB.Status` | 4X:11003.5 | WM 4002.5 |
| `Fabrica.KONT05MassaB.Status` | 4X:11003.6 | WM 4002.6 |
| `Fabrica.KONT06MassaB.Status` | 4X:11003.8 | WM 4002.8 |

> ⚠️ **Regra de Negócio (BR-01):** Lembrando que para os status acima, `1` significa **Operando** (🔴) e `0` significa **Inativo** (🟢).

---

### ⚡ Geração e Concessionária
*IP Origem Principal: `192.168.6.65`*

| Tag UNS | Endereço Supervisório | Memória CLP (RM) | IP Origem |
| :--- | :--- | :--- | :--- |
| `Concessionaria.Tensao` | FP:54007 | RM 1003 | 192.168.6.65 |
| `Concessionaria.Corrente` | FP:54013 | RM 1006 | 192.168.6.65 |
| `Concessionaria.Potencia` | FP:54021 | RM 1010 | 192.168.6.65 |
| `Concessionaria.Frequencia` | FP:54053 | RM 1026 | 192.168.6.65 |
| `Gerador.G2.PotenciaAtiva` | FP:53887 | RM 943 | 192.168.6.65 |
| `Gerador.G1.RPM` | FP:52001 | RM 0 | 192.168.6.65 |
| `Gerador.G1.Tensao` | FP:54067 | RM 1033 | 192.168.6.65 |
| `Gerador.G1.Corrente` | FP:54073 | RM 1036 | 192.168.6.65 |
| `Gerador.G1.Frequencia` | FP:54113 | RM 1056 | 192.168.6.65 |
| `Gerador.G2.Frequencia` | FP:54213 | RM 1106 | 192.168.6.65 |
| `Gerador.G2.Tensao` | FP:54225 | RM 1112 | 192.168.6.65 |
| `Gerador.G2.Corrente` | FP:54235 | RM 1117 | 192.168.6.65 |
| `Gerador.G2.RPM` | FP:52041 | RM 20 | 192.168.6.65 |
| `Gerador.G1.PotenciaAtiva` | FP:54087 | RM 1043 | 192.168.6.65 |
| `Gerador.TotalizadorG1.PotenciaAtiva` | FP:53043 | RM 521 | 192.168.6.231 |
| `Gerador.TotalizadorG1ANT.PotenciaAtiva` | FP:53045 | RM 522 | 192.168.6.231 |
| `Gerador.TotalizadorG2.PotenciaAtiva` | FP:53143 | RM 571 | 192.168.6.231 |
| `Gerador.TotalizadorG1G2.PotenciaAtiva` | FP:53149 | RM 574 | 192.168.6.231 |
| `Gerador.TotalizadorG1G2ANT.PotenciaAtiva`| FP:53151 | RM 575 | 192.168.6.231 |
| `Gerador.G1MAISG2.PotenciaAtiva` | FP:53155 | RM 577 | 192.168.6.231 |

---

## ➕ Procedimento para Adicionar Nova Variável

Se a operação precisar de um novo dado no futuro, siga este fluxo de trabalho:

1. **Mapeamento:** Localize a tag no CSV original do supervisório.
2. **Endereço:** Identifique o IP do CLP de origem e o endereço (`FP:` ou `4X:`).
3. **Aplicar a Fórmula FERTRON:** Use as regras de offset (`(RM*2)+52001` para float; `WM+7001` para bit) para chegar no endereço Modbus exato.
4. **Nomenclatura:** Defina a tag UNS (`Setor.Equipamento.Grandeza`).
5. **Node-RED:** Adicione o registrador no nó Modbus (respeitando a ordem CDAB para floats).
6. **Validação:** Teste por 1 minuto e compare o valor no Grafana com o supervisório físico.
7. **Documentação:** Adicione a nova variável na tabela deste documento com a data do teste.

---
**Última atualização:** 10/12/2026  
**Responsável:** Rodrigo Dos Santos Honda