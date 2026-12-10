# Arquitetura da Aplicação — Usina VHP

Este documento descreve a topologia, o fluxo de dados e as decisões de engenharia de software (ADRs) aplicadas ao sistema de monitoramento e automação da Usina VHP. O projeto atua na fronteira entre **IT (Information Technology)** e **OT (Operational Technology)**, garantindo coleta de dados industriais com segurança cibernética.

## 1. Visão Geral da Topologia

O ecossistema é dividido em três camadas principais: **Coleta (Edge)**, **Armazenamento & Processamento** e **Apresentação**. 

Para otimizar o tráfego na rede industrial, adotamos uma **Topologia de Agregação**. O Node-RED realiza a coleta em um único ponto (CLP Mestre da Fábrica), que já centraliza as informações dos demais CLPs da usina.

```mermaid
graph TD
    subgraph Campo["Camada de Campo (OT) - Rede Industrial"]
        CLP_Master["CLP Fábrica<br>(Mestre / Agregador)"]
        CLP_Caldeira["CLP Caldeira"]
        CLP_Moenda["CLP Moenda"]
        CLP_Evap["CLP Evaporação"]
        CLP_Gerador["CLP Gerador"]

        CLP_Caldeira <-->|"Modbus/TCP"| CLP_Master
        CLP_Moenda <-->|"Modbus/TCP"| CLP_Master
        CLP_Evap <-->|"Modbus/TCP"| CLP_Master
        CLP_Gerador <-->|"Modbus/TCP"| CLP_Master
    end

    subgraph Docker["Servidor Industrial - Docker Host"]
        NR["Node-RED<br>Coleta & Automação"]
        DB[("InfluxDB 3 Core<br>Historian")]
        GF["Grafana<br>Dashboards"]
        EXP["InfluxDB Explorer<br>Admin"]
    end

    subgraph Externo["Camada Externa (IT)"]
        TG["Telegram API<br>Cloud"]
        User(("Gestores<br>Celular"))
    end

    NR <-->|"Modbus/TCP:502<br>IP: 192.168.6.231"| CLP_Master
    NR -->|"HTTP:8181"| DB
    DB -->|"SQL / Flight SQL"| GF
    DB -->|"SQL"| EXP
    NR <-->|"HTTPS:443<br>Long Polling"| TG
    TG <-->|"Mensagens"| User
```

---

## 2. Componentes em Detalhe

### 2.1. CLPs (Controladores Lógicos Programáveis)
São **5 CLPs Citrino FX (FERTRON)** distribuídos pelos setores. Todos respondem a requisições via protocolo **Modbus/TCP** na porta 502, com Unit ID 255.

| Setor | IP | Nome no Projeto |
| :--- | :--- | :--- |
| Caldeira | `192.168.6.220` | Caldeira |
| Moenda | `192.168.6.224` | Moenda |
| Evaporação | `192.168.6.228` | Evaporacao |
| Fábrica | `192.168.6.231` | Fabrica |
| Gerador | `192.168.6.65` | Gerador |

### 2.2. Node-RED (Coleta e Automação)
**O que faz:** Atua como o "cérebro" da aplicação. Realiza o *polling* (leitura) dos CLPs a cada 7 segundos, formata as mensagens e grava no InfluxDB. Além disso, hospeda o fluxo lógico do **Bot do Telegram**.
*   **Organização:** Uma aba por setor, uma aba "Shared" para funções reutilizáveis e uma aba exclusiva para o Bot.
*   **Acesso:** `http://localhost:1880` (ou IP do servidor).

### 2.3. InfluxDB 3 Core (Armazenamento Time-Series)
**O que faz:** Banco de dados otimizado para séries temporais. Armazena todos os dados do processo com precisão de milissegundos.
*   **Retenção:** 2 anos (permite comparações entre safras).
*   **Fuso Horário:** Os dados são gravados em **UTC** e convertidos para `America/Sao_Paulo` nas queries de visualização/relatórios.
*   **Volume Docker:** `data/influxdb3`

### 2.4. Grafana (Visualização)
**O que faz:** Renderiza os dashboards operacionais e painéis de KPI.
*   **Fonte de Dados:** Conectado ao InfluxDB via SQL + Flight SQL.
*   **Acesso:** `http://localhost:3000` (Credenciais gerenciadas via `.env`).
*   **Volume Docker:** `data/grafana`

### 2.5. Telegram Bot API (Notificação e Interface Mobile)
**O que faz:** Interface de comunicação assíncrona com os gestores da usina.
*   **Segurança:** Utiliza **Long Polling** em vez de Webhooks. O container inicia a conexão HTTPS para fora, sem expor portas da rede industrial para a internet.
*   **Autenticação:** Validação estrita de `chat_id` via arquivo `config/autorizados.yaml`.
*   **Comandos:** `/start`, `/ajuda`, `/painel`, `/historico`.
*   **Relatórios Automáticos:** Disparos agendados (Cron) nos fechamentos de turno (15h, 00h, 06h) formatados em MarkdownV2.

---

## 3. Decisões de Arquitetura (ADRs)

### Por que a Coleta é Centralizada no CLP da Fábrica? (Topologia de Agregação)
Durante o mapeamento da rede, identificamos que os 5 CLPs da usina já estavam interligados via Modbus TCP, sendo o CLP da Fábrica o **mestre** da rede, responsável por consolidar os dados e calcular os totalizadores da usina.
*   **O Problema:** Se o Node-RED iniciasse requisições de *polling* para os 5 CLPs simultaneamente a cada 7 segundos, o tráfego de broadcast na rede industrial aumentaria drasticamente, podendo causar latência ou perda de pacotes no supervisório da usina.
*   **A Solução:** Decidimos centralizar a coleta. O Node-RED conecta-se **exclusivamente** ao CLP da Fábrica (IP `192.168.6.231`), de onde extrai as informações consolidadas de toda a usina.
*   **Benefícios:** Redução drástica do tráfego Modbus TCP, menor latência, menor risco de indisponibilidade da rede OT e simplificação do fluxo de dados (apenas um *endpoint* de coleta).

### Por que Docker e Bind Mounts?
*   **Isolamento e Portabilidade:** O `docker-compose.yml` documenta toda a infraestrutura como código (IaC).
*   **Bind Mounts:** Usamos pastas locais mapeadas em vez de volumes nomeados. Isso permite que a equipe de manutenção faça backup dos bancos de dados e códigos apenas copiando as pastas (`data/nodered`, `data/influxdb3`) pelo Windows Explorer.
*   **Contraponto:** Exige atenção às permissões de UID (1500 para InfluxDB, 1000 para Node-RED).

### Por que Healthcheck + depends_on?
Após quedas de energia, os contêineres sobem simultaneamente. Sem o healthcheck, o Node-RED tentaria conectar ao InfluxDB antes dele estar pronto (erro `ECONNREFUSED`). A configuração `condition: service_healthy` garante a ordem de inicialização.

### Por que Long Polling no Telegram (e não Webhook)?
O ambiente industrial da Usina VHP possui firewalls rigorosos e não permite a abertura de portas (NAT) para a internet. O **Long Polling** permite que o Node-RED faça requisições de saída (HTTPS 443) para a API do Telegram. Isso garante a comunicação bidirecional sem comprometer a segurança IT/OT da rede industrial.

### Por que YAML para a Whitelist do Bot?
Pensando na manutenibilidade (Manutenção por profissionais não desenvolvedores), a lista de gestores autorizados foi implementada em um arquivo YAML comentado (`autorizados.yaml`), permitindo inclusões e exclusões com um simples Bloco de Notas e reinício do container.

### Por que TLS Desabilitado na Comunicação InfluxDB <-> Grafana?
A comunicação entre os containers do Grafana e do InfluxDB ocorre exclusivamente através da rede privada virtual do Docker (`bridge network`). Como essa rede está isolada do Windows host e da rede da usina, o tráfego não é interceptável, dispensando o overhead de criptografia TLS interna.

### Tratamento de Tipos de Dados no CLP
O Citrino FX usa ordem **word-swapped (CDAB)** para floats de 32 bits (descoberto empiricamente). Outros modelos de CLP podem usar ordem diferente. Qualquer substituição de hardware exige revisão do bloco de leitura no Node-RED.

---

## 4. Roadmap e Melhorias Planejadas

| Melhoria | Prazo Estimado | Impacto | Status |
| :--- | :--- | :--- | :--- |
| Nobreak (UPS) no PC Industrial | Curto Prazo | Alto | ⏳ Pendente |
| Backup automático diário dos volumes | Curto Prazo | Alto | ⏳ Pendente |
| Rotinas de Cálculo OEE e Eficiência | Médio Prazo | Alto | 🔄 Em modelagem |
| Renderização de Gráficos no Telegram | Médio Prazo | Médio | 🔄 Em estudo |
| Reverse Proxy (Caddy) com HTTPS local | Médio Prazo | Alto | ⏳ Pendente |

---

**Última atualização:** 10/12/2026  
**Responsável:** Rodrigo Dos Santos Honda