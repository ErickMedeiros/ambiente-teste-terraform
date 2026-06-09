locals {
  iis_script = templatefile("${path.module}/scripts/setup-iis.ps1.tpl", {
    location = var.location
  })
}

resource "azurerm_network_interface" "web" {
  count               = 2
  name                = "${var.prefix}-nic-web0${count.index + 1}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = var.tags

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = azurerm_subnet.web.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_windows_virtual_machine" "web" {
  count                 = 2
  name                  = "${var.prefix}-vm-web0${count.index + 1}"
  computer_name         = "WEB0${count.index + 1}"
  location              = azurerm_resource_group.rg.location
  resource_group_name   = azurerm_resource_group.rg.name
  size                  = var.vm_size
  admin_username        = var.admin_username
  admin_password        = var.admin_password
  network_interface_ids = [azurerm_network_interface.web[count.index].id]
  tags                  = var.tags

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
  }

  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2022-datacenter-azure-edition"
    version   = "latest"
  }
}

# Instala IIS e publica a pagina HTML de identificacao em cada VM.
# O script e gravado em disco (UTF-8) e executado; evita problemas de
# escaping de aspas no commandToExecute.
resource "azurerm_virtual_machine_extension" "iis" {
  count                      = 2
  name                       = "install-iis"
  virtual_machine_id         = azurerm_windows_virtual_machine.web[count.index].id
  publisher                  = "Microsoft.Compute"
  type                       = "CustomScriptExtension"
  type_handler_version       = "1.10"
  auto_upgrade_minor_version = true
  tags                       = var.tags

  settings = <<SETTINGS
{
  "commandToExecute": "powershell -ExecutionPolicy Unrestricted -Command \"[IO.File]::WriteAllText('C:\\setup-iis.ps1',[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('${base64encode(local.iis_script)}'))); & 'C:\\setup-iis.ps1'\""
}
SETTINGS
}
