output "load_balancer_ip_publico" {
  description = "IP publico do Load Balancer (acesse http://<ip> para validar o balanceamento)."
  value       = azurerm_public_ip.lb.ip_address
}

output "web_vms_ip_privado" {
  description = "IPs privados das VMs web."
  value       = azurerm_network_interface.web[*].private_ip_address
}

output "sql_server_fqdn" {
  description = "FQDN do SQL Server."
  value       = azurerm_mssql_server.sql.fully_qualified_domain_name
}

output "storage_account_nome" {
  description = "Nome do Storage Account."
  value       = azurerm_storage_account.sa.name
}
