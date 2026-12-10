Compreendo perfeitamente! Para um portfólio e para facilitar a leitura da equipe de chão de fábrica, a documentação precisa ser **visualmente atrativa**. Como o GitHub não aceita códigos HTML de cor direta (como `<span style="color:red">`), a melhor prática da indústria para adicionar "cor" e vida ao Markdown é o uso estratégico de **emojis, ícones e destaques visuais** (blockquotes).

Reestruturei o documento usando ícones para categorizar cada termo, cores nos títulos e caixas de destaque. 

Substitua o conteúdo do seu `GLOSSARIO.md` por este:

---

# 📚 Glossário de Termos Técnicos — Usina VHP

Este documento explica, em linguagem simples e direta, os termos técnicos usados na nossa aplicação de monitoramento, automação e relatórios. 

Foi escrito pensando em profissionais da área de elétrica e automação industrial (OT) que estão começando a interagir com conceitos de Tecnologia da Informação (IT), redes e desenvolvimento de software.

> 💡 **Como usar:** sempre que aparecer uma palavra desconhecida no código, na documentação ou nos logs do sistema, consulte este guia.

---

## 🗺️ Índice
1. [🏗️ Infraestrutura & DevOps](#1-️-infraestrutura--devops)
2. [🏭 Comunicação Industrial & Redes](#2-️-comunicação-industrial--redes)
3. [🗄️ Banco de Dados](#3-️-banco-de-dados)
4. [💻 Desenvolvimento & APIs](#4-️-desenvolvimento--apis)
5. [🔒 Segurança da Informação](#5-️-segurança-da-informação)
6. [🚀 Termos Específicos do Projeto](#6-️-termos-específicos-do-projeto)

---

## 1. 🏗️ Infraestrutura & DevOps

| Ícone | Termo | Explicação simples | Por que usamos? |
| :---: | :--- | :--- | :--- |
| 🐳 | **Docker** | Ferramenta que cria "caixas isoladas" (contêineres) onde os programas rodam. Cada caixa tem seu próprio sistema e rede. | Se um programa quebrar, não afeta os outros. Facilita a migração para outro computador. |
| 📦 | **Contêiner** | A "caixa" rodando na memória criada pelo Docker. | Temos 4 rodando: `influxdb3-core`, `nodered`, `grafana` e `influxdb3-explorer`. |
| 💿 | **Imagem** | O "molde" ou "CD de instalação" de onde o contêiner é criado. | Exemplo: `influxdb:3.11-core` é a imagem oficial que baixamos. |
| 🎼 | **Docker Compose** | Ferramenta que lê o arquivo `docker-compose.yml` e sobe todos os contêineres conectados. | Facilita a inicialização: em vez de 4 comandos, usamos apenas `docker compose up -d`. |
| 🔗 | **Bind Mount** | Uma pasta do Windows que é "emprestada" para dentro do contêiner. | Garante que nossos dados (como fluxos do Node-RED e bancos do InfluxDB) fiquem salvos mesmo se a caixa for apagada. |
| 🩺 | **Healthcheck** | Teste automático que o Docker faz para ver se o serviço está realmente pronto. | Impede que o Node-RED tente conectar no InfluxDB antes dele estar funcionando. |
| 📜 | **Log** | Mensagens que o programa escreve contando o que está fazendo (informação, aviso ou erro). | Vistos com `docker compose logs <nome>`. Essenciais para diagnóstico. |

---

## 2. 🏭 Comunicação Industrial & Redes

| Ícone | Termo | Explicação simples | Por que usamos? |
| :---: | :--- | :--- | :--- |
| 🔌 | **Modbus/TCP** | Protocolo de comunicação industrial dos anos 70, rodando sobre rede Ethernet (porta 502). | Padrão da indústria. O CLP da Fábrica atua como Mestre e os outros CLPs como Escravos. |
| 🕸️ | **Topologia de Agregação** | Estratégia de centralizar a coleta em um único ponto (o CLP da Fábrica) em vez de ler de 5 CLPs diferentes. | Evita sobrecarga na rede industrial e previne perda de pacotes. |
| 🆔 | **Unit ID** | Número de identificação do escravo no barramento Modbus (1 a 247). | Usamos o valor 255 (padrão TCP para "qualquer um"). |
| 📏 | **Float32 (CDAB)** | Número decimal de 32 bits que ocupa 2 registradores Modbus consecutivos. | O CLP Citrino usa a ordem de bytes invertida (word-swapped). **Testar novamente se trocar de CLP.** |
| 🌐 | **IP** | Endereço único de um dispositivo na rede. | Nossos CLPs têm IPs como `192.168.6.231`. |
| 🚪 | **Porta** | "Número do apartamento" dentro de um IP. | Ex: Grafana usa a 3000; Node-RED usa a 1880; Modbus usa a 502. |
| 🌉 | **Bridge Network** | Rede virtual privada criada pelo Docker. | Os contêineres se enxergam pelo nome (`influxdb3-core`) sem precisar de IP fixo. |

---

## 3. 🗄️ Banco de Dados

| Ícone | Termo | Explicação simples | Por que usamos? |
| :---: | :--- | :--- | :--- |
| 📈 | **Série Temporal** | Conjunto de dados atrelados a uma data/hora (ex: temperatura às 14h32). | Nosso banco (InfluxDB) é otimizado para milhões de leituras ao longo do tempo. |
| 📊 | **Measurement** | Equivalente a uma "tabela" do banco. | Ex: `plc_data` ou `temperatura`. |
| 🏷️ | **Tag** | Etiqueta de texto que identifica a origem do dado. | Serve para filtrar queries (ex: `setor=Caldeira`). |
| 🔢 | **Field** | O valor numérico ou booleano medido em si. | Ex: `78.5` (temperatura) ou `1` (status ligado). |
| ⏱️ | **Timestamp** | Data e hora em que a medição ocorreu. | O InfluxDB grava em **UTC**. A conversão para o horário de Brasília é feita na visualização. |
| 🗄️ | **Retenção** | Tempo que o banco guarda os dados antes de apagar. | No nosso caso, **2 anos**, para comparação de safras. |

---

## 4. 💻 Desenvolvimento & APIs

| Ícone | Termo | Explicação simples | Por que usamos? |
| :---: | :--- | :--- | :--- |
| 🔴 | **Node-RED** | Ferramenta de programação visual onde arrastamos "blocos" (nós) e os conectamos com "fios". | Usado para coleta dos CLPs e lógica do Bot do Telegram. |
| 🔌 | **API** | Interface de Programação de Aplicações. É um "garçom" que leva pedidos e traz respostas de um sistema. | Usamos a **API do Telegram** para o bot enviar mensagens. |
| 🔄 | **Long Polling** | Técnica onde o nosso sistema pergunta ao Telegram "tem mensagem nova?" de tempos em tempos. | Permite a comunicação sem precisar abrir portas no firewall da usina. |
| 📄 | **JSON** | Formato de texto estruturado usado para trocar dados entre sistemas. | Usado nos fluxos do Node-RED e retorno da API do Telegram. |
| 📝 | **YAML** | Formato de texto simples para configuração, baseado em indentação. | Usado no arquivo `autorizados.yaml` (Whitelist do bot). |
| 🎨 | **MarkdownV2** | Linguagem de formatação de texto (negrito, itálico) usada no Telegram. | Formata os relatórios e mensagens do bot de forma bonita. |
| ⚙️ | **Variável de Ambiente** | Configuração passada ao sistema na inicialização (não fica no código). | Ex: `.env` guarda senhas e tokens com segurança. |

---

## 5. 🔒 Segurança da Informação

| Ícone | Termo | Explicação simples | Por que usamos? |
| :---: | :--- | :--- | :--- |
| 🛡️ | **Whitelist** | Lista de "convidados autorizados". Se não estiver na lista, é bloqueado. | O bot do Telegram só responde aos `chat_id` listados em `autorizados.yaml`. |
| 🔑 | **Token de Bot** | Chave secreta gerada pelo BotFather no Telegram. | Permite que o Node-RED se autentique como o bot oficial. **Nunca deve ser exposto.** |
| 🔐 | **`.env`** | Arquivo que guarda senhas e tokens secretos fora do código-fonte. | Mantém a segurança do repositório (ignorado no `.gitignore`). |
| ⚔️ | **IT / OT** | *Information Technology* (TI) e *Operational Technology* (Automação/Chão de fábrica). | A arquitetura foi desenhada para garantir que a rede OT não fique exposta à internet. |

---

## 6. 🚀 Termos Específicos do Projeto

> 🏭 **UNS (Unified Namespace):** 
> Padrão de nomenclatura das variáveis no banco. Exemplo: `Fabrica.BrixXarope.Valor`.

> 📋 **POP (Procedimento Operacional Padrão):** 
> Manuais passo a passo para situações do dia a dia (ex: "se o banco corromper, faça X"). Ficam em `docs/POPs/`.

> 👑 **CLP Mestre (Fábrica):** 
> O controlador `192.168.6.231`. Ele agrega os dados dos outros 4 CLPs e é o único lido pelo Node-RED.

---

> ⚠️ **Atenção:** Este documento será atualizado conforme a aplicação crescer. Se você encontrar um termo técnico que não está aqui, avise o responsável para que seja adicionado.

---
**Última atualização:** 10/12/2026  
**Responsável:** Rodrigo Dos Santos Honda