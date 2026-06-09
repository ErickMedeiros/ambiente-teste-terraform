resource "azurerm_mssql_server" "sql" {
  name                          = "${var.prefix}-sqlsrv-${random_string.suffix.result}"
  resource_group_name           = azurerm_resource_group.rg.name
  location                      = azurerm_resource_group.rg.location
  version                       = "12.0"
  administrator_login           = var.sql_admin_login
  administrator_login_password  = var.admin_password
  public_network_access_enabled = true
  minimum_tls_version           = "1.2"
  tags                          = var.tags
}

resource "azurerm_mssql_database" "db" {
  name           = "${var.prefix}-sqldb"
  server_id      = azurerm_mssql_server.sql.id
  sku_name       = "Basic" # modelo DTU - tier de entrada para dev/teste
  collation      = "SQL_Latin1_General_CP1_CI_AS"
  max_size_gb    = 2       # limite do tier Basic
  zone_redundant = false
  tags           = var.tags
}
