# 🌐 Infraestrutura de Rede e Segurança (IT/OT)

Este documento detalha as decisões estratégicas de infraestrutura, as configurações de firewall e as práticas de segurança adotadas para garantir que o Data Historian e o Bot do Telegram operem de forma resiliente e isolada na Usina de Cana de Açucar.

> 🎯 **Público-alvo:** Equipe de TI (Redes e Infraestrutura), Automação e Recrutadores Técnicos.

---

## 🏗️ 1. Decisões Estratégicas de Arquitetura

Para garantir a segurança do ambiente industrial (OT) sem perder a usabilidade para a gestão (IT), o projeto adota três pilares:

1. **Isolamento de Rede (IT/OT):** O servidor (`AL-FABRICA` - `192.168.6.226`) fica na Rede Industrial e não possui acesso à internet. Apenas a Rede Administrativa consome os dados via navegador.
2. **Segurança em Comunicações (HTTPS Local):** Como o servidor está offline, não é possível usar certificados públicos (Let's Encrypt). A solução foi implementar o **Caddy** como Proxy Reverso, criando uma Autoridade Certificadora (CA) local.
3. **Comunicação Outbound (Bot Telegram):** Para o bot funcionar sem expor portas de entrada (NAT), utilizamos a técnica de *Long Polling*. O servidor inicia conexões seguras (HTTPS) para fora, garantindo a comunicação com o Telegram sem comprometer o firewall industrial.

---

## 🛡️ 2. Configuração do Firewall Sophos e GPO

As seguintes configurações devem ser solicitadas à equipe de TI de Redes da usina:

### 2.1. Regras de Firewall no Sophos

| Direção | Origem | Destino | Porta (TCP) | Propósito |
| :--- | :--- | :--- | :--- | :--- |
| **Inbound** | Rede Administrativa | `192.168.6.226` | **443** | Acesso definitivo ao Grafana via HTTPS (Caddy). |
| **Inbound** | Rede Administrativa | `192.168.6.226` | **3000** | Acesso temporário ao Grafana (HTTP) para testes de MVP. |
| **Inbound** | Rede Administrativa | `192.168.6.226` | **80** | Redirecionamento HTTP para HTTPS. |
| **Outbound** | `192.168.6.226` | `api.telegram.org` | **443** | **NOVO:** Permite que o Node-RED faça o Long Polling do Bot. |

> ⚠️ **Segurança Outbound:** A regra para `api.telegram.org` deve ser feita preferencialmente via objeto FQDN (Domain Name), garantindo que o servidor se comunique apenas com a API oficial do Telegram, e não com qualquer IP da internet.

### 2.2. DNS e Certificado Local (GPO)

1. **DNS (Sophos):** Criar uma entrada do tipo A na zona interna.
   - *Nome:* `historico.alianca`
   - *IP:* `192.168.6.226`
2. **GPO (Active Directory):** Distribuir o certificado raiz `root.crt` (gerado pelo Caddy) via GPO para os computadores da Rede Administrativa. Isso evita o aviso de "Site Não Seguro" nos navegadores.
   - *Caminho na GPO:* Configuração do Computador > Configurações de Segurança > Autoridades de Certificação Raiz Confiáveis.

---

## 🖥️ 3. Configuração do Computador de Destino (AL-FABRICA)

Para garantir que o sistema Docker (WSL2) suba automaticamente após uma queda de energia, o Windows 10 Pro exige ajustes específicos:

### 3.1. Resiliência de Energia e Inicialização
- **Desativar Inicialização Rápida:** Evita que o WSL2 entre em estado de hibernação, o que corrompe o Docker.
  - *Caminho:* Painel de Controle > Opções de Energia.
- **Agendador de Tarefas (Task Scheduler):**
  - *Tarefa 1 (1 min após logon):* Iniciar o Docker Desktop em modo *headless*: `"C:\Program Files\Docker\Docker\Docker Desktop.exe" --headless`.
  - *Tarefa 2 (3 min após logon):* Subir os containers: `cd /d "C:\Monitoramento" && docker compose up -d`.

### 3.2. Segurança e Antivírus (Windows Defender)
Bancos de dados de séries temporais realizam milhares de escritas por segundo. O antivírus deve ser configurado para ignorar essas pastas, sob risco de corrupção de dados e lentidão extrema.
- **Exclusões necessárias:** `C:\Program Files\Docker`, `C:\ProgramData\Docker`, `C:\ProgramData\DockerDesktop` e `C:\Monitoramento` (ou o caminho da pasta `data/` do projeto).

### 3.3. Firewall Local do Windows (Inbound)
Para que a própria máquina e a rede acessem os serviços, as portas devem ser liberadas localmente. Execute no PowerShell (como Administrador):

```powershell
New-NetFirewallRule -DisplayName "Monitoramento - Grafana" -Direction Inbound -Protocol TCP -LocalPort 3000 -Action Allow -Profile Any
New-NetFirewallRule -DisplayName "Monitoramento - Caddy HTTPS" -Direction Inbound -Protocol TCP -LocalPort 443 -Action Allow -Profile Any
New-NetFirewallRule -DisplayName "Monitoramento - Caddy HTTP" -Direction Inbound -Protocol TCP -LocalPort 80 -Action Allow -Profile Any
New-NetFirewallRule -DisplayName "Monitoramento - Node-RED" -Direction Inbound -Protocol TCP -LocalPort 1880 -Action Allow -Profile Any
New-NetFirewallRule -DisplayName "Monitoramento - Explorer" -Direction Inbound -Protocol TCP -LocalPort 8080 -Action Allow -Profile Any
```

---

## 🚨 4. Plano de Contingência (Port Proxy WSL2)

O Docker Desktop no Windows 10 geralmente gerencia o redirecionamento de portas do WSL2 para o Windows. Porém, em algumas atualizações do Windows, o tráfego externo para o container pode ser bloqueado.

Se, após a instalação, os gestores não conseguirem acessar o Grafana pelo IP `192.168.6.226:3000`, execute o comando abaixo no PowerShell (Admin) para forçar o redirecionamento (lembre-se de substituir `<IP_WSL>` pelo IP da máquina virtual do WSL obtido via `ip addr` no terminal Linux):

```powershell
netsh interface portproxy add v4tov4 listenport=3000 listenaddress=0.0.0.0 connectport=3000 connectaddress=<IP_WSL>
```

---

## ✅ Checklist de Homologação de Infraestrutura

- [ ] O firewall Sophos permite o tráfego para o IP `192.168.6.226` nas portas definidas.
- [ ] O firewall Sophos permite a saída (Outbound) para `api.telegram.org:443`.
- [ ] O DNS `historico.alianca` resolve corretamente na rede.
- [ ] O certificado `root.crt` foi instalado via GPO e o navegador exibe o cadeado verde.
- [ ] O Docker sobe automaticamente 3 minutos após o Windows ligar.
- [ ] O Bot do Telegram responde aos comandos sem que o servidor tenha IP público.
- [ ] A pasta de dados está nas exclusões do Windows Defender.

---

**Última atualização:** 10/12/2026  
**Responsável:** Rodrigo Dos Santos Honda