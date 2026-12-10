# 🚑 POP-002 — Recuperar de Queda de Energia (WAL Corrompido)

**🎯 Objetivo:** Recuperar a aplicação após um desligamento abrupto ou queda de energia.
**⏱️ Quando usar:** Quando o InfluxDB ficar em status `Restarting` (reiniciando em loop) ou quando os logs mostrarem a mensagem `"corrupt WAL file"`.
**⏱️ Tempo estimado:** 10 minutos.
**👤 Responsável:** Pessoa treinada em infraestrutura/TI.

---

## 🧠 O que é o WAL e por que ele corrompe?

O **WAL** (*Write-Ahead Log*) é o "rascunho" do InfluxDB. Antes de gravar os dados definitivamente no disco (em formato Parquet), o banco anota tudo nesse arquivo temporário. 

Se a energia cair no exato milissegundo em que uma anotação está sendo feita, o arquivo fica incompleto ("corrompido"). Na maioria das vezes, o InfluxDB se recupera sozinho ignorando a última linha. Mas, se houver uma colisão de nomes de arquivos, ele entra em *loop* de reinicialização e precisa de intervenção manual.

---

## 🔍 Como identificar o problema

Abra o PowerShell na pasta do projeto e verifique os logs do InfluxDB:
```bash
docker compose logs influxdb3-core --tail 50
```
Procure por mensagens em vermelho ou amarelo, como:
> `ERROR invoking shutdown: a WAL file this process was writing already exists`
> `WARN Skipping corrupt WAL file error=Invalid wal file identifier`

Se essas mensagens aparecerem e o contêiner estiver reiniciando sozinho, siga o procedimento abaixo.

---

## 🛠️ Procedimento de Recuperação

### 1️⃣ Parar todos os serviços
Garanta que nada está sendo escrito no banco:
```bash
docker compose down
```

### 2️⃣ Apagar apenas os WALs corrompidos
> 🛡️ **NÃO HÁ PERDA DE DADOS:** Este passo apaga apenas o "rascunho" que ficou corrompido. Os dados históricos já gravados nos arquivos `.parquet` estão seguros.

No PowerShell, execute:
```powershell
Remove-Item -Path ".\data\influxdb3\node0\wal\*" -Force -Recurse
```
*(Se a pasta estiver vazia ou não existir, ignore este passo).*

### 3️⃣ Ajustar as permissões (UID 1500)
O InfluxDB roda internamente com o usuário `1500`. Às vezes, ao apagar o WAL pelo Windows, as permissões da pasta podem ficar inconsistentes. Vamos corrigir usando um contêiner temporário:

> 💡 **Atenção:** Execute o comando abaixo como **uma única linha** no PowerShell.

```powershell
docker run --rm --user root -v "${PWD}\data\influxdb3:/mnt/data" influxdb:3.11-core chown -R 1500:1500 /mnt/data
```

### 4️⃣ Subir a aplicação novamente
```bash
docker compose up -d
```

### 5️⃣ Aguardar e Verificar
1. Aguarde de **2 a 3 minutos**.
2. Verifique o status:
```bash
docker compose ps
```

---

## 🚨 Se o problema persistir (Último Recurso)

Se o InfluxDB continuar reiniciando mesmo após apagar o WAL, pode ser que o catálogo (estrutura inicial do banco) tenha sido corrompido. Neste caso extremo:
1. Pare tudo: `docker compose down`
2. Vá até a pasta `data\influxdb3\node0\` e delete as pastas `wal` e `catalog`.
3. Suba novamente: `docker compose up -d`
> ⚠️ **Aviso:** Isso pode fazer o banco perder os dados recentes não consolidados, mas restaura a operação do sistema.

---

## 🛡️ Como evitar que isso aconteça novamente

1. **Instalar um Nobreak (UPS):** Essencial para o PC industrial. Um modelo de 600 VA é suficiente para dar tempo de desligar com segurança.
2. **Desligamento Controlado:** Sempre que for desligar o computador para manutenção, use primeiro `docker compose down`.
3. **Configuração do Windows:** (Avançado) Configurar o desligamento automático do Windows via USB do Nobreak.

---

## ✅ Checklist de Sucesso

- [ ] O comando `docker compose ps` mostra o InfluxDB como `Up (healthy)`.
- [ ] Os logs (`docker compose logs influxdb3-core`) não mostram mais erros de WAL.
- [ ] O Grafana voltou a plotar os dados em tempo real.
- [ ] O Bot do Telegram voltou a responder aos comandos.

---
**Última atualização:** 10/12/2026  
**Responsável:** Rodrigo Dos Santos Honda