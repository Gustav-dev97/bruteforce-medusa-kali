#!/bin/bash
# =====================================================================
# 01_descoberta_nmap.sh
# Etapa 1 - Reconhecimento e descoberta de serviços na Metasploitable 2
# Execute a partir do Kali Linux, dentro da rede interna (host-only)
# =====================================================================

# Substitua pelo IP da sua VM Metasploitable 2 (descubra com netdiscover/arp-scan
# ou verifique o IP configurado no VirtualBox > Rede > Host-only)
ALVO="192.168.56.102"

echo "[*] Verificando hosts ativos na rede host-only..."
sudo nmap -sn 192.168.56.0/24

echo "[*] Escaneamento completo de portas e versões no alvo $ALVO..."
nmap -sS -sV -p- "$ALVO" -oN scan_completo.txt

echo "[*] Verificação específica dos serviços usados no desafio (FTP 21, HTTP 80, SMB 139/445):"
nmap -sV -p 21,80,139,445 "$ALVO" -oN scan_servicos.txt

echo "[*] Concluído. Resultados salvos em scan_completo.txt e scan_servicos.txt"
