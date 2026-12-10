# 🚚 POP-004 — Migrar a Aplicação para Outro Computador

**🎯 Objetivo:** Transferir a aplicação completa (código, configurações e dados) do ambiente de desenvolvimento para o computador definitivo de produção (ou troca de hardware).
**⏱️ Tempo estimado:** 30 a 60 minutos.
**👤 Responsável:** Pessoa treinada em infraestrutura/TI.

---

## 🛠️ Pré-requisitos no computador novo (Destino)

Antes de iniciar, o PC de destino deve atender aos seguintes requisitos:

- [ ] **Docker Desktop** instalado e atualizado.
- [ ] **Backend WSL2** ativado (Settings → General → "Use the WSL 2 based engine").
- [ ] **Acesso à rede industrial:** O PC deve estar na mesma sub-rede dos CLPs (ex: `192.168.6.0/24`).
- [ ] **Espaço em disco:** Mínimo de 20 GB livres.
- [ ] **Portas livres:** 1880, 3000, 8080 e 8181 (verifique com `netstat -ano`).

---

## 📦 Parte 1 — Preparar o computador antigo (Origem)

### 1.1. Desligar a Aplicação com segurança
Abra o PowerShell na pasta do projeto e execute:
```bash
docker compose down
```

### 1.2. Compactar a pasta inteira
Vá para a pasta pai e crie um arquivo `.zip` contendo tudo (códigos, bancos e configurações):

```powershell
cd ..
Compress-Archive -Path ".\Aplicacao Grafana V2.0" -DestinationPath ".\Aplicacao_Historica_$(Get-Date -Format 'yyyy-MM-dd').zip"
```

> 🚨 **ALERTA CRÍTICO:** Antes de fechar o `.zip`, confirme visualmente se o arquivo **`.env`** (com o token do Telegram e senhas) está dentro da pasta. Se ele não for copiado, o bot não funcionará no PC novo.

### 1.3. Transferir
Copie o arquivo `.zip` gerado para um HD externo ou pendrive.
> 💡 **Dica:** Se o banco de dados já tiver muitos meses de coleta, o `.zip` pode ficar com vários GB. Se preferir, use um cabo crossover ou rede local para transferir via `robocopy`.

---

## 💻 Parte 2 — Instalar no computador novo (Destino)

### 2.1. Descompactar
No PC novo, copie o `.zip` para a mesma unidade (ex: `C:\`) e descompacte:
```powershell
Expand-Archive -Path "C:\Aplicacao_Historica_2026-12-10.zip" -DestinationPath "C:\"
```

### 2.2. Corrigir permissões dos volumes (Passo crucial)
Os arquivos vindos de outro Windows podem perder a referência de permissão dos usuários internos do Docker (UID 1500 e UID 1000). Execute os comandos abaixo **um por um**:

**Para o InfluxDB (UID 1500):**
```powershell
docker run --rm --user root -v "${PWD}\Aplicacao Grafana V2.0\data\influxdb3:/mnt/data" influxdb:3.11-core chown -R 1500:1500 /mnt/data
```

**Para o Node-RED (UID 1000):**
```powershell
docker run --rm --user root -v "${PWD}\Aplicacao Grafana V2.0\data\nodered:/mnt/data" nodered/node-red:4.1.13-22 chown -R 1000:1000 /mnt/data
```
*(Se der erro, entre na pasta `Aplicacao Grafana V2.0` no PowerShell antes de rodar os comandos, e remova o nome da pasta do caminho).*

### 2.3. Subir a aplicação
```bash
cd "C:\Aplicacao Grafana V2.0"
docker compose up -d
```
Aguarde de **3 a 5 minutos**. O InfluxDB precisará fazer a leitura inicial dos dados antigos.

---

## ⚙️ Parte 3 — Configurar Início Automático (Windows)

Para que a coleta e o bot voltem a funcionar sozinhos após uma queda de energia ou reinicialização do Windows:

1. Abra o **Agendador de Tarefas** do Windows.
2. Clique em **Criar Tarefa Básica**.
3. **Nome:** `Iniciar Data Historian VHP`
4. **Gatilho:** "Ao fazer logon no computador" (ou "Na inicialização").
5. **Ação:** "Iniciar um programa"
   - **Programa:** `C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe`
   - **Argumentos:** `-Command "cd 'C:\Aplicacao Grafana V2.0'; docker compose up -d"`
6. Salve e teste reiniciando o computador.

---

## ✅ Parte 4 — Testes Pós-Migração

Não considere a migração concluída até validar todos os itens abaixo:

- [ ] Os contêineres mostram `Up (healthy)` no `docker compose ps`.
- [ ] O Node-RED abre (`http://localhost:1880`) e os fluxos estão intactos.
- [ ] O Node-RED consegue ler o CLP (mensagens aparecem no Debug).
- [ ] O Grafana abre e os dashboards carregam os dados históricos corretos.
- [ ] O arquivo `config/autorizados.yaml` manteve os gestores cadastrados.
- [ ] O Bot do Telegram responde ao comando `/start` no celular de um gestor.

---

## 🚑 Se algo deu errado

| Sintoma | Causa Provável | Solução |
| :--- | :--- | :--- |
| InfluxDB reinicia em loop | Permissões erradas nos arquivos. | Rodar os comandos `chown` novamente (Passo 2.2). |
| Node-RED abre, mas não tem fluxos | A pasta `data/nodered` não foi copiada. | Reimportar o `.zip` ou o `flows.json`. |
| Erro `401 Unauthorized` no bot | Falta do arquivo `.env` ou token vazio. | Recriar o `.env` com os tokens corretos. |
| Grafana sem dados | Token do InfluxDB expirou na migração. | Recriar o token e atualizar (POP-003). |
| Bot não responde aos comandos | O Node-RED ainda está inicializando o Telegram. | Aguardar 2 minutos ou checar os logs. |

---
**Última atualização:** 10/12/2026  
**Responsável:** Rodrigo Dos Santos Honda