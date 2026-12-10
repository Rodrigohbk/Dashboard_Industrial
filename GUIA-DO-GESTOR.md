# 📱 Guia do Gestor — Bot Telegram e Dashboards Grafana

**🎯 Objetivo:** Orientar os gestores da Usina de Cana de Açucar sobre como utilizar o Bot do Telegram e os Dashboards do Grafana para acompanhar a produção em tempo real, de forma simples e rápida.

> 💡 **Público-alvo:** Gestores, supervisores e coordenadores da operação.

---

## 📖 Índice
1. [🤖 Bot do Telegram: Seu Assistente de Bolso](#1-️-bot-do-telegram-seu-assistente-de-bolso)
2. [📊 Grafana: Seus Dashboards de Produção](#2-️-grafana-seus-dashboards-de-produção)
3. [🚑 Solução de Problemas Comuns](#3-️-solução-de-problemas-comuns)

---

## 1. 🤖 Bot do Telegram: Seu Assistente de Bolso

O Bot da Usina VHP foi criado para levar as informações do processo até você, sem que precise abrir um computador. Ele funciona 24 horas por dia, 7 dias por semana.

### 1.1. Como começar
1. Abra o Telegram no seu celular.
2. Na barra de busca, digite **`@UsinaAliancaBot`**.
3. Toque em **Iniciar** ou envie o comando **`/start`**.
4. Você receberá uma mensagem de boas-vindas. A partir daí, o bot estará pronto para uso.

### 1.2. Comandos Disponíveis
Para interagir, basta digitar uma barra (`/`) e escolher o comando. O bot também sugere os comandos automaticamente.

| Comando | O que faz | Quando usar |
| :--- | :--- | :--- |
| **`/start`** | Inicia a conversa e confirma seu acesso. | Primeira vez que usar o bot. |
| **`/ajuda`** | Mostra a lista de todos os comandos disponíveis. | Se esquecer algum comando. |
| **`/painel`** | Envia um resumo em tempo real dos principais indicadores (Moenda, Caldeira, Fábrica, Geração). | Para uma "foto" rápida da usina. |
| **`/historico`** | Mostra o comparativo dos últimos 3 turnos (A, B e C). | Para analisar a performance entre turnos. |
| **`/indicadores`** | *(Em desenvolvimento)* Mostrará os KPIs de eficiência global. | Em breve. |

### 1.3. Entendendo os Emojis e Cores
O bot utiliza emojis para facilitar a leitura rápida. Preste atenção especial às cores de status:

| Emoji | Significado | O que fazer |
| :--- | :--- | :--- |
| 🔴 | **Em Operação / Produzindo** | Tudo normal. O equipamento está ativo. |
| 🟢 | **Inativo / Parado** | Verifique se é uma parada programada ou um problema. |

> ⚠️ **Atenção:** Esta convenção de cores é **intencional** e reflete o padrão da operação da Usina VHP. Não é um erro.

### 1.4. Relatórios Automáticos de Turno
Você não precisa pedir. O bot envia automaticamente um relatório completo nos fechamentos de turno:
- **Turno A:** às **15:00**
- **Turno B:** às **00:00**
- **Turno C:** às **06:00**

O relatório contém os totais do turno, médias, mínimos e máximos (Pressão Master e pH) e o status individual das centrífugas (Massa A e Massa B).

---

## 2. 📊 Grafana: Seus Dashboards de Produção

O Grafana é a ferramenta de visualização detalhada. Ele é acessado pelo navegador do computador ou do celular (via rede local).

### 2.1. Como fazer login
Cada gestor possui uma credencial individual para garantir a segurança e a rastreabilidade dos acessos. 

1. No navegador, acesse: **`http://192.168.6.226:3000`** *(Endereço do servidor AL-FABRICA. Futuramente, será usado um endereço de DNS mais amigável).*
2. Na tela de login, insira:
   - **Usuário:** *(O e-mail ou login fornecido a você pelo administrador do sistema)*
   - **Senha:** *(Sua senha pessoal)*
3. Clique em **Log in**.

> 🔒 *Esqueceu a senha? Entre em contato com a equipe de TI da usina para redefini-la.*

### 2.2. Navegando pelos Dashboards (Os 3 Níveis de Visão)

A interface do Grafana foi organizada em três níveis para facilitar sua análise: **Visão Geral**, **Setores** e **Variáveis Específicas**. 

#### Nível 1: Visão Geral (Panorama da Usina)
É a "tela inicial" da operação. Nela, você visualiza **todos os dados instantâneos** (em tempo real) de cada setor (Moenda, Caldeira, Fábrica e Geração) lado a lado.
*   **Para que serve:** Saber rapidamente como a usina está agora. Os cards mostram o valor atual de cada variável (ex: 3783 RPM, 51.3 °C) e o status (ex: ATIVO).

#### Nível 2: Setor (Histórico do Setor)
Ao clicar em um dos blocos da Visão Geral (ex: no bloco "MOENDA"), você é levado para o dashboard do Setor.
*   **Para que serve:** Ver o **histórico de comportamento** daquele setor específico (ex: nas últimas 6 horas). Aqui os dados são exibidos em gráficos de linha contínua, permitindo identificar tendências, paradas ou oscilações.

#### Nível 3: Variável Específica (Análise Detalhada)
Dentro de um Setor, se você precisar analisar um equipamento ou sensor específico, pode acessar o dashboard de Variável.
*   **Para que serve:** Focar em **um único dado**. O gráfico mostra a linha do tempo apenas daquela variável (ex: Pressão Master da Caldeira) e exibe no rodapé a **Mínima, Máxima e Média** do período selecionado, facilitando a tomada de decisão.

### 2.3. Recursos Essenciais do Dashboard
A interface do Grafana oferece ferramentas para personalizar sua análise:

| Recurso | Como usar | Para que serve |
| :--- | :--- | :--- |
| **🕒 Time Picker (Seletor de Tempo)** | No canto superior direito, clique no intervalo de tempo (ex: "Last 6 hours"). | Alterar o período dos gráficos (última hora, últimas 24 horas, últimos 7 dias, etc.). |
| **🔄 Auto Refresh** | Ao lado do Time Picker, escolha um intervalo (ex: 5s, 10s). | Fazer o dashboard se atualizar sozinho, como um supervisório. |
| **🔍 Zoom** | Clique e arraste o mouse sobre uma área do gráfico. | Dar zoom em um período específico para análise detalhada. |
| **📤 Exportar** | Clique no ícone de **Share** (compartilhar) no topo. | Baixar o dashboard em JSON ou gerar um link para compartilhar com outro gestor. |

---

**Última atualização:** 10/12/2026  
**Responsável:** Rodrigo Dos Santos Honda