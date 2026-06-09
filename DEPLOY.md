# Guia de Implantação

Ambiente Azure com VNet, 2 VMs Windows/IIS, Load Balancer, SQL Database e Storage Account, provisionado via Terraform.

## Pré-requisitos

| Ferramenta | Versão mínima | Observação |
|---|---|---|
| Terraform | >= 1.5 | Usar **64-bit** (`windows_amd64` ou `linux_amd64`) |
| Azure CLI | qualquer | Para autenticação (`az login`) |
| WSL 2 + Ubuntu | qualquer | Necessário em ambientes Windows com inspeção SSL corporativa |

> **Atenção — Windows com inspeção SSL (IDS/DLP):** Se sua máquina possui ferramentas de segurança corporativa com inspeção TLS (ex.: `nllbIDSAgent`, Zscaler, Symantec DLP), o Terraform **não consegue se comunicar com os providers** via Windows nativo. Execute todos os comandos `terraform` de dentro do **WSL 2**.

---

## Estrutura do Projeto

```
.
├── compute.tf              # VMs Windows + extensão IIS
├── database.tf             # SQL Server + SQL Database
├── loadbalancer.tf         # Load Balancer Standard
├── network.tf              # VNet, subnets, NAT Gateway
├── outputs.tf              # Outputs pós-deploy
├── security.tf             # NSG (HTTP/HTTPS liberados, RDP bloqueado)
├── storage.tf              # Storage Account
├── variables.tf            # Variáveis com valores default
├── versions.tf             # Providers e versões
├── scripts/
│   └── setup-iis.ps1.tpl   # Script de instalação do IIS
├── terraform.tfvars.example
└── DEPLOY.md
```

---

## 1. Clonar o Repositório

```bash
git clone https://github.com/ErickMedeiros/ambiente-teste-terraform.git
cd ambiente-teste-terraform
```

---

## 2. Configurar Variáveis

Copie o arquivo de exemplo e preencha com seus valores:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edite o `terraform.tfvars`:

```hcl
subscription_id = "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"  # ID da sua subscription Azure
admin_password  = "SuaSenha@Segura123"                     # Mínimo 12 chars, maiúscula, minúscula, número e símbolo
```

> **Nunca commite o `terraform.tfvars`** — ele está no `.gitignore` por conter dados sensíveis.

---

## 3. Autenticar no Azure

```bash
az login
az account set --subscription "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
```

---

## 4. Inicializar o Terraform

```bash
terraform init
```

Providers instalados:
- `hashicorp/azurerm ~> 4.0`
- `hashicorp/random ~> 3.6`

---

## 5. Planejar o Deploy

```bash
terraform plan
```

Revise os recursos que serão criados antes de aplicar.

---

## 6. Aplicar

```bash
terraform apply -auto-approve
```

Tempo estimado: **8 a 15 minutos** (VMs e extensão IIS são os recursos mais demorados).

Ao final, os outputs exibem:

```
load_balancer_ip_publico = "x.x.x.x"
sql_server_fqdn          = "lab-sqlsrv-xxxxxx.database.windows.net"
storage_account_nome     = "labsaxxxxxx"
web_vms_ip_privado       = ["10.59.3.x", "10.59.3.x"]
```

Acesse `http://<load_balancer_ip_publico>` para validar. A cada refresh o Load Balancer pode entregar WEB01 ou WEB02.

---

## Topologia

```
Internet
    │
    ▼
[Public IP] ──► [Load Balancer Standard]
                        │  HTTP :80
              ┌─────────┴─────────┐
              ▼                   ▼
         [lab-vm-web01]     [lab-vm-web02]
         Windows 2022        Windows 2022
         IIS + HTML          IIS + HTML
              │                   │
              └─────────┬─────────┘
                        │ snet-web (10.59.3.0/24)
                   [NAT Gateway] ──► Internet (saída)
                        │
                   [lab-vnet 10.59.0.0/16]
                        │
              ┌─────────┴──────────────┐
         snet-servidores          SQL Server
         (10.59.1.0/24)      Storage Account
```

| Recurso | Detalhe |
|---|---|
| Região | `canadacentral` |
| VNet | `10.59.0.0/16` |
| Subnet servidores | `10.59.1.0/24` |
| Subnet web (VMs + NAT) | `10.59.3.0/24` |
| VMs | 2x Windows Server 2022, `Standard_D2s_v3` |
| Load Balancer | Standard, health probe HTTP:80 |
| SQL Database | DTU Basic, 2 GB |
| Storage Account | Standard LRS |

---

## Decisões de Arquitetura

- **Sem Private Endpoints:** removidos por instabilidade da API `Microsoft.Network` na região Canada Central (HTTP 500 recorrente). SQL e Storage acessíveis via endpoint público com TLS 1.2.
- **VM size `Standard_D2s_v3`:** o SKU original `Standard_B2s` não estava disponível no Canada Central por restrição de capacidade.
- **Sem IP público nas VMs:** entrada via Load Balancer; saída via NAT Gateway. RDP bloqueado da Internet pelo NSG.
- **IIS via Custom Script Extension:** o script é codificado em Base64 e executado no boot da VM, evitando problemas de escaping.

---

## Destruir o Ambiente

```bash
terraform destroy -auto-approve
```

> Em caso de state lock após cancelamento forçado, use: `terraform destroy -auto-approve -lock=false`

---

## Problemas Conhecidos

| Problema | Causa | Solução |
|---|---|---|
| `Plugin did not respond` / `x509: certificate signed by unknown authority` | Inspeção TLS corporativa interceptando comunicação do provider | Executar via WSL 2 |
| `SkuNotAvailable: Standard_B2s` | Capacidade esgotada no Canada Central | Já corrigido para `Standard_D2s_v3` em `variables.tf` |
| Private endpoint travado (50+ min) | HTTP 500 na API `Microsoft.Network/privateEndpoints` | Private endpoints removidos do projeto |
| State lock após `Ctrl+C` | Lock não liberado ao matar o processo | `terraform destroy -lock=false` |
