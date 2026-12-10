# POP-001 — Ligar, Desligar e Verificar a Aplicação

**🎯 Objetivo:** Executar as operações básicas do dia a dia para garantir a disponibilidade do Historian e do Bot do Telegram.
**⏱️ Tempo estimado:** 3 a 5 minutos.
**👤 Responsável:** Qualquer pessoa com acesso ao computador industrial.

---

## 🛠️ Pré-requisitos

1. O **Docker Desktop** deve estar instalado e em execução (verifique o ícone da baleia 🐳 na bandeja do sistema, próximo ao relógio do Windows).
2. É necessário ter acesso à pasta raiz do projeto no Windows.

---

## 🟢 Procedimento: Ligar a aplicação

1. Abra a pasta raiz do projeto no Windows Explorer.
2. Clique na barra de endereço superior do Explorer, digite `powershell` e pressione **Enter**. *(Isso abrirá o terminal já na pasta correta).*
3. Execute o comando abaixo para subir todos os serviços:
   ```bash
   docker compose up -d
   ```
4. Aguarde as mensagens de confirmação. Você deverá ver algo como:
   ```text
   ✔ Container influxdb3-core  Healthy
   ✔ Container nodered         Started
   ✔ Container grafana         Started
   ✔ Container influxdb3-explorer Started
   ```

> ⏳ **Aguarde de 1 a 3 minutos** antes de tentar acessar os sistemas. O Docker precisa que o InfluxDB fique "Healthy" (saudável) para depois ligar o Node-RED e o Grafana.

---

## 🟡 Procedimento: Verificar se está tudo funcionando

No terminal (PowerShell), execute:

```bash
docker compose ps
```

### 🔍 Entendendo os Status

| Status Exibido | Significado | Ação Necessária |
| :--- | :--- | :--- |
| `Up (healthy)` | ✅ Serviço funcionando perfeitamente. | Nenhuma. |
| `Up (health: starting)` | ⏳ Ainda iniciando. | Aguardar 1 minuto e verificar novamente. |
| `Up` (sem health) | ✅ Rodando (o Explorer não possui healthcheck nativo). | Nenhuma. |
| `Restarting` | 🚨 O serviço está reiniciando em loop. | Consultar POP-002 (WAL corrompido). |
| `Exited` | 🚨 O serviço parou. | Verificar os logs com `docker compose logs <nome>`. |

### 🌐 Testando os acessos (via Navegador)

| Serviço | Endereço | O que deve aparecer | Observação |
| :--- | :--- | :--- | :--- |
| **Node-RED** | [http://localhost:1880](http://localhost:1880) | Tela com os fluxos de coleta e bot. | Aqui você verifica se o bot está enviando mensagens. |
| **Grafana** | [http://localhost:3000](http://localhost:3000) | Tela de login. | Use as credenciais do arquivo `.env`. |
| **Explorer** | [http://localhost:8080](http://localhost:8080) | Tela inicial de consulta SQL. | Usado para testes de banco de dados. |

---

## 🔴 Procedimento: Desligar a aplicação

1. No PowerShell, execute:
   ```bash
   docker compose down
   ```
2. Aguarde de 5 a 10 segundos.
3. Todos os contêineres serão encerrados.

> ⚠️ **REGRA CRÍTICA DE SEGURANÇA:** 
> Sempre que possível, utilize `docker compose down` antes de desligar o computador. Isso desliga o banco de dados de forma limpa. Se a energia cair sem aviso, siga o POP-002 na próxima inicialização.
> 
> 💾 **Nota sobre dados:** O comando `down` remove os contêineres, mas **os dados são 100% preservados** nas pastas da sua máquina (graças ao Bind Mount configurado em `data/`).

---

## ✅ Checklist de Sucesso

- [ ] O comando `docker compose ps` mostra os 4 serviços como `Up` ou `healthy`.
- [ ] O Node-RED abre no navegador.
- [ ] O Grafana carrega os dashboards (se estiver na máquina de dev, acessar via IP).
- [ ] O Bot do Telegram responde a um comando `/start`.

---

## 🚑 O que fazer se não funcionou?

| Sintoma | Causa Provável | Solução |
| :--- | :--- | :--- |
| Docker Desktop não abre | Instabilidade do Windows ou WSL2. | Reinicie o computador. |
| `docker compose up` dá erro de porta | Outro programa está usando a porta 3000 ou 1880. | Rode `netstat -ano \| findstr :3000` no CMD para ver qual programa é. |
| Contêiner em `Restarting` (loop infinito) | Queda de energia ou corrupção. | Consulte o **POP-002**. |
| A interface abre, mas o bot não responde | Token do Telegram inválido ou expirado. | Consulte o **POP-006**. |

---
**Última atualização:** 10/12/2026  
**Responsável:** Rodrigo Dos Santos Honda