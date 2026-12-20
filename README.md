# Projeto: Ataques de Força Bruta com Medusa em Ambiente Controlado

Projeto desenvolvido para o desafio de código **"Criando um Ataque Brute Force de senhas com Medusa e Kali Linux"** do bootcamp de Cyber Segurança — Santander / DIO.

> ⚠️ **Aviso legal e ético:** todos os testes deste repositório foram executados **exclusivamente em laboratório próprio e isolado** (rede host-only, sem acesso à internet ou a redes de terceiros), utilizando máquinas virtuais intencionalmente vulneráveis (**Metasploitable 2** e **DVWA**) criadas para fins educacionais. Realizar ataques de força bruta contra sistemas reais, de terceiros ou sem autorização expressa é **crime** (no Brasil, enquadrado na Lei 12.737/2012 e no Código Penal). Este material tem fins **exclusivamente educacionais** de Segurança Ofensiva (Red Team) e Defensiva (Blue Team).

---

## 📌 Objetivo

Simular, documentar e compreender ataques de força bruta contra três serviços diferentes, utilizando o **Medusa** a partir do **Kali Linux**:

1. **FTP** (porta 21) — na Metasploitable 2
2. **Formulário de login web** (DVWA) — automação de tentativas via HTTP
3. **SMB** (porta 445) — enumeração de usuários + password spraying

E, a partir dos resultados, propor **medidas de mitigação** realistas.

---

## 🧪 Ambiente de Laboratório

| Componente | Função | Configuração de rede |
|---|---|---|
| **Kali Linux** (VM atacante) | Execução do Nmap, Medusa, enum4linux | Adaptador **Host-only** (ex: `vboxnet0`) |
| **Metasploitable 2** (VM alvo) | Serviços vulneráveis: FTP, SMB, DVWA (via Apache/PHP) | Mesmo adaptador **Host-only** |

### Por que rede Host-only?

A rede host-only isola completamente as VMs da internet e da rede física do host, garantindo que os ataques simulados **não escapem do ambiente de laboratório** — um requisito ético e de segurança fundamental para esse tipo de exercício.

### Passos de configuração (VirtualBox)

1. Criar uma rede Host-only: `Arquivo > Configurações de Rede do Host` (ou `Gerenciador de Redes Host-only`), criando por exemplo `vboxnet0` com range `192.168.56.0/24`.
2. Em cada VM (Kali e Metasploitable 2): `Configurações > Rede > Adaptador 1 > Conectado a: Rede Exclusiva do Host (Host-only Adapter) > vboxnet0`.
3. Iniciar as duas VMs e confirmar o IP de cada uma com `ifconfig` (Metasploitable 2 usa interfaces antigas) ou `ip a` (Kali).
4. Testar conectividade: `ping 192.168.56.102` (IP de exemplo da Metasploitable 2) a partir do Kali.

IP utilizado nos exemplos deste repositório: `192.168.56.102` (Metasploitable 2) — **ajuste para o IP real da sua VM**.

---

## 🛠️ Ferramentas Utilizadas

- **Kali Linux** — distribuição para testes de segurança
- **Nmap** — descoberta de hosts e serviços
- **Medusa** — ferramenta de força bruta paralela (login cracking)
- **enum4linux** — enumeração de usuários e compartilhamentos SMB
- **DVWA** (Damn Vulnerable Web Application) — aplicação web intencionalmente vulnerável
- **Metasploitable 2** — VM Linux intencionalmente vulnerável

---

## 📁 Estrutura do Repositório

```
projeto-bruteforce/
├── README.md
├── listas_palavras/
│   ├── usuarios.txt          # lista de palavras de usuários comuns
│   ├── senhas.txt             # lista de palavras de senhas comuns/fracas
│   └── usuarios_smb.txt       # gerada dinamicamente pela enumeração SMB
├── scripts/
│   ├── 01_descoberta_nmap.sh      # reconhecimento de serviços
│   ├── 02_bruteforce_ftp.sh       # força bruta FTP
│   ├── 03_bruteforce_dvwa.sh      # força bruta no formulário web (DVWA)
│   └── 04_enum_smb.sh             # enumeração SMB + password spraying
└── imagens/
    └── (capturas de tela dos testes)
```

---

## 🔎 Etapa 1 — Reconhecimento (Nmap)

Antes de qualquer ataque, é necessário identificar os serviços ativos no alvo.

```bash
# Descobrir hosts ativos na rede host-only
sudo nmap -sn 192.168.56.0/24

# Escanear portas e versões do alvo
nmap -sV -p 21,80,139,445 192.168.56.102
```

**Resultado esperado:** portas abertas como `21/tcp (ftp)`, `80/tcp (http)`, `139/tcp` e `445/tcp (netbios-ssn/microsoft-ds)`.

Script completo: [`scripts/01_descoberta_nmap.sh`](scripts/01_descoberta_nmap.sh)

---

## 🔐 Etapa 2 — Força Bruta em FTP

O serviço FTP da Metasploitable 2 (vsftpd, nesta versão vulnerável) aceita múltiplas tentativas de login sem bloqueio, tornando-o um alvo didático para força bruta.

```bash
medusa -h 192.168.56.102 -U listas_palavras/usuarios.txt -P listas_palavras/senhas.txt -M ftp -t 3 -f
```

**Parâmetros:**
- `-h` → host alvo
- `-U` / `-P` → listas de palavras de usuários e senhas
- `-M ftp` → módulo do Medusa para o protocolo FTP
- `-t 3` → número de threads (tentativas simultâneas)
- `-f` → interrompe assim que a primeira credencial válida for encontrada

**Validação do acesso encontrado:**

```bash
ftp 192.168.56.102
# informar usuário e senha encontrados pelo Medusa
```

Script completo: [`scripts/02_bruteforce_ftp.sh`](scripts/02_bruteforce_ftp.sh)

---

## 🌐 Etapa 3 — Automação de Tentativas no Formulário Web (DVWA)

O DVWA, configurado com nível de segurança **"low"**, não possui proteção contra força bruta (sem CAPTCHA, sem limite de tentativas, sem bloqueio de IP).

1. Acessar `http://192.168.56.102/dvwa/login.php` e capturar manualmente (via DevTools/Burp) o cookie `PHPSESSID` da sessão.
2. Executar o Medusa com o módulo `web-form`:

```bash
medusa -h 192.168.56.102 -U listas_palavras/usuarios.txt -P listas_palavras/senhas.txt -M web-form \
  -m FORM:"/dvwa/login.php:username=&password=&Login=Login:F=Login failed" \
  -m COOKIE:"PHPSESSID=<cookie_capturado>" -t 3
```

**Parâmetros do módulo `web-form`:**
- `FORM` → define o caminho do formulário e os campos (`username`, `password`, botão `Login`)
- `F=` → texto que aparece na página quando o login **falha** (usado pelo Medusa para diferenciar sucesso de falha)
- `COOKIE` → necessário porque o DVWA usa sessão/token CSRF

**Validação:** login manual no navegador com a credencial encontrada.

Script completo: [`scripts/03_bruteforce_dvwa.sh`](scripts/03_bruteforce_dvwa.sh)

---

## 🗂️ Etapa 4 — Enumeração de Usuários e Password Spraying em SMB

### Enumeração de usuários

```bash
enum4linux -a 192.168.56.102
```

Esse comando extrai, entre outras informações, a lista de usuários do sistema via SMB (RID cycling), que é usada como lista de palavras de usuários para o ataque seguinte.

### Password Spraying

Diferente do força bruta tradicional (muitas senhas em um usuário), o **password spraying** testa **uma ou poucas senhas comuns contra muitos usuários**, reduzindo o risco de bloqueio de conta por tentativas excessivas:

```bash
medusa -h 192.168.56.102 -U listas_palavras/usuarios_smb.txt -p "123456" -M smbnt -t 3
```

Script completo: [`scripts/04_enum_smb.sh`](scripts/04_enum_smb.sh)

---

## 📸 Evidências

As capturas de tela de cada etapa (scan do Nmap, execução do Medusa, credenciais encontradas e validação de acesso) estão organizadas na pasta [`imagens/`](imagens/).

> *Adicione aqui suas próprias capturas, por exemplo:*
> - `imagens/01-nmap-scan.png`
> - `imagens/02-medusa-ftp.png`
> - `imagens/03-medusa-dvwa.png`
> - `imagens/04-enum4linux-smb.png`

---

## 🛡️ Recomendações de Mitigação

| Vulnerabilidade observada | Recomendação de mitigação |
|---|---|
| Sem limite de tentativas de login (FTP, DVWA, SMB) | Implementar **bloqueio de conta** após N tentativas falhas (ex: fail2ban, account lockout policy) |
| Senhas fracas/padrão nos serviços | Política de senhas fortes (tamanho mínimo, complexidade, verificação contra listas de senhas vazadas) |
| Ausência de MFA | Habilitar **autenticação multifator (MFA)** em serviços críticos |
| Enumeração de usuários via SMB | Restringir **sessões nulas/anônimas** (RestrictAnonymous no Windows / configuração `smb.conf` no Samba) |
| Tráfego de autenticação sem criptografia (FTP) | Substituir FTP por **SFTP/FTPS**; usar HTTPS no DVWA |
| Falta de monitoramento | Implementar **IDS/IPS** e alertas para múltiplas tentativas de autenticação falhas (ex: Fail2ban, Wazuh, Suricata) |
| Rate limiting ausente na aplicação web | Implementar CAPTCHA e limitação de requisições por IP/usuário |

---

## 🎓 Aprendizados

- Força bruta tradicional, automação em formulários web e password spraying são técnicas distintas, cada uma com cenário de uso e indicadores de detecção diferentes.
- O **Medusa** permite abstrair diferentes protocolos (FTP, HTTP, SMB) usando o mesmo fluxo de trabalho, através de seus módulos (`-M`).
- Ambientes como **Metasploitable 2** e **DVWA** são fundamentais para treinar essas técnicas de forma **segura e legal**, sem expor sistemas reais.
- A defesa eficaz contra força bruta combina múltiplas camadas: política de senha, bloqueio de contas, MFA e monitoramento ativo.

---

## 📚 Referências

- [Medusa — Documentação Oficial](http://www.foofus.net/jmk/medusa/medusa.html)
- [Kali Linux — Site Oficial](https://www.kali.org/)
- [DVWA — Damn Vulnerable Web Application](http://www.dvwa.co.uk/)
- [Nmap — Manual Oficial](https://nmap.org/book/)
- Bootcamp de Cyber Segurança — Santander / Digital Innovation One (DIO)

---

## 👤 Autor

Projeto desenvolvido como parte do desafio de código do bootcamp **Santander - Cyber Segurança (DIO)**.
