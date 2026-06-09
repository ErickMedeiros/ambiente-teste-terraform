variable "subscription_id" {
  type        = string
  description = "ID da subscription Azure onde os recursos serao criados (obrigatorio no azurerm 4.x)."
}

variable "location" {
  type        = string
  default     = "canadacentral"
  description = "Regiao do Azure."
}

variable "prefix" {
  type        = string
  default     = "lab"
  description = "Prefixo aplicado ao nome dos recursos."
}

variable "admin_username" {
  type        = string
  default     = "azureadmin"
  description = "Usuario administrador local das VMs Windows."
}

variable "admin_password" {
  type        = string
  sensitive   = true
  description = "Senha usada nas VMs e no SQL Server. Requer 12-123 caracteres com 3 das 4 categorias (maiuscula, minuscula, numero, simbolo)."
}

variable "sql_admin_login" {
  type        = string
  default     = "sqladmin"
  description = "Login administrador do SQL Server."
}

variable "vm_size" {
  type        = string
  default     = "Standard_D2s_v3"
  description = "Tamanho das VMs web."
}

variable "tags" {
  type = map(string)
  default = {
    ambiente = "teste"
    projeto  = "lab-canadacentral"
    iac      = "terraform"
  }
}
