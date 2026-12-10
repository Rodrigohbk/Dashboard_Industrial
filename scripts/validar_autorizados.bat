@echo off
cd /d "%~dp0.."
docker compose exec nodered node -e "const fs=require('fs');const y=require('js-yaml');try{const c=fs.readFileSync('/data/config/autorizados.yaml','utf8');const d=y.load(c);const a=(d.gestores||[]).filter(g=>g.ativo===1);console.log('OK - '+a.length+' gestores ativos');a.forEach(g=>console.log('  '+g.chat_id+' - '+g.nome));}catch(e){console.error('ERRO: '+e.message);process.exit(1);}"
pause
