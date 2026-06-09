# Lab Azure — Canada Central (Terraform)

Ambiente de testes com VNet, 4 subnets, 2 web servers Windows/IIS atrás de Load
Balancer, SQL Database e Storage Account, ambos acessíveis apenas por Private Endpoint.

## Topologia

| Recurso | Detalhe |
|---|---|
| Região | `canadacentral` |
| VNet | `10.59.0.0/16` |
| Subnet servidores | `10.59.1.0/24` |
| Subnet banco de dados | `10.59.2.0/24` (Private Endpoint SQL) |
| Subnet web | `10.59.3.0/24` (VMs web + NAT Gateway) |
| Subnet serviços | `10.59.4.0/24` (Private Endpoint Storage) |
| VMs web | 2x Windows Server 2022 + IIS, sem IP público |
| Load Balancer | Standard regional, health probe HTTP:80, regra HTTP |
| SQL Database | DTU **Basic** (ver nota abaixo), sem acesso público |
| Storage Account | Standard **LRS**, sem acesso público |

## Pré-requisitos

- Terraform >= 1.5
- Azure CLI autenticada (`az login`)
- Provider `azurerm` 4.x (subscription_id é obrigatório)

## Como usar

```bash
cp terraform.tfvars.example terraform.tfvars
# edite subscription_id e admin_password

terraform init
terraform plan
terraform apply
```

Ao final, abra `http://<load_balancer_ip_publico>` no navegador. A cada refresh o
balanceador pode entregar uma VM diferente (WEB01 / WEB02), e a página mostra nome
do servidor, região e IP privado.

## Decisões e observações

- **"DTU Developer" → Basic.** O modelo DTU do Azure SQL **não possui** um tier
  chamado *Developer* (existem apenas Basic, S0–S12, P1–P15). Usei **Basic** como
  tier de dev/teste. Se quiser auto-pause real para reduzir custo, troque por
  vCore serverless: `sku_name = "GP_S_Gen5_1"` em `database.tf`.

- **Web servers em Windows.** Como o requisito cita a porta 3389 (RDP), assumi
  Windows Server + IIS. A página é publicada por Custom Script Extension. Para
  Linux/nginx, troque `azurerm_windows_virtual_machine` por
  `azurerm_linux_virtual_machine` e a regra de bloqueio passaria a ser a porta 22.

- **Sem IP público nas VMs.** Entrada via Load Balancer; saída via NAT Gateway.
  Isso atende "não liberar 3389 externo" e mantém as VMs sem exposição direta.
  Para administrar as VMs, recomendo adicionar **Azure Bastion** (não expõe 3389).

- **NSG.** Portas 80 e 443 liberadas na subnet web; 3389 negado a partir da
  Internet (gestão interna via VNet continua permitida pela regra default).

- **443 no Load Balancer.** A regra de balanceamento criada é HTTP:80, que é a
  funcional (o IIS sobe em 80 sem certificado). A 443 está liberada no NSG; para
  balancear HTTPS basta um certificado/binding TLS no IIS e uma `azurerm_lb_rule`
  adicional na 443.

- **Private Endpoints.** Incluí as Private DNS Zones
  (`privatelink.database.windows.net` e `privatelink.blob.core.windows.net`) com
  link na VNet, para que SQL e Storage resolvam para o IP privado de dentro da rede.

- **Senha.** `admin_password` é reutilizada nas VMs e no SQL. Em produção,
  separe-as e use Key Vault. Requer 12–123 caracteres com 3 das 4 categorias.
