$ErrorActionPreference = "Stop"

# Instala o IIS
Install-WindowsFeature -Name Web-Server -IncludeManagementTools

# Coleta informacoes do servidor
$hostname  = $env:COMPUTERNAME
$privateIp = (Get-NetIPAddress -AddressFamily IPv4 |
    Where-Object { $_.IPAddress -like "10.59.*" } |
    Select-Object -First 1 -ExpandProperty IPAddress)
$location  = "${location}"
$so        = (Get-CimInstance Win32_OperatingSystem).Caption
$dataHora  = Get-Date -Format "dd/MM/yyyy HH:mm:ss"

$html = @"
<!DOCTYPE html>
<html lang="pt-BR">
<head>
  <meta charset="UTF-8">
  <title>$hostname - Servidor Web</title>
  <style>
    body { font-family: Segoe UI, Arial, sans-serif; background:#0b1f33; color:#e6edf3; margin:0; }
    .card { max-width:640px; margin:60px auto; background:#10263f; border-radius:14px;
            padding:40px; box-shadow:0 12px 40px rgba(0,0,0,.4); }
    h1 { color:#4ea1ff; margin-top:0; }
    .badge { display:inline-block; background:#1f6feb; padding:4px 12px;
             border-radius:20px; font-size:13px; }
    table { width:100%; border-collapse:collapse; margin-top:24px; }
    td { padding:12px 8px; border-bottom:1px solid #21436b; }
    td.label { color:#8ab4f8; font-weight:600; width:45%; }
  </style>
</head>
<body>
  <div class="card">
    <h1>Servidor Web - $hostname</h1>
    <span class="badge">Ambiente de Testes - Azure</span>
    <table>
      <tr><td class="label">Nome do servidor</td><td>$hostname</td></tr>
      <tr><td class="label">Regiao Azure</td><td>$location</td></tr>
      <tr><td class="label">IP privado (rede local)</td><td>$privateIp</td></tr>
      <tr><td class="label">Sistema operacional</td><td>$so</td></tr>
      <tr><td class="label">Data/hora do deploy</td><td>$dataHora</td></tr>
    </table>
  </div>
</body>
</html>
"@

# Publica a pagina e remove a default do IIS
Set-Content -Path "C:\inetpub\wwwroot\index.html" -Value $html -Encoding UTF8
Remove-Item -Path "C:\inetpub\wwwroot\iisstart.htm" -ErrorAction SilentlyContinue
