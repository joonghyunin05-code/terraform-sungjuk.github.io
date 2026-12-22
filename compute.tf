locals {
  rg     = azurerm_resource_group.lab.name
  region = azurerm_resource_group.lab.location
}
resource "azurerm_public_ip" "pip" {
  for_each            = toset(["web", "nat"])
  name                = "pip-${each.key}"
  resource_group_name = local.rg
  location            = local.region
  allocation_method   = "Static"
  sku                 = "Standard"
}
resource "azurerm_nat_gateway" "db" {
  name                = "nat-db"
  location            = local.region
  resource_group_name = local.rg
  sku_name            = "Standard"
}
resource "azurerm_nat_gateway_public_ip_association" "db" {
  nat_gateway_id       = azurerm_nat_gateway.db.id
  public_ip_address_id = azurerm_public_ip.pip["nat"].id
}
resource "azurerm_subnet_nat_gateway_association" "db" {
  subnet_id      = azurerm_subnet.tier["db"].id
  nat_gateway_id = azurerm_nat_gateway.db.id
}
resource "azurerm_network_security_group" "tier" {
  for_each            = local.tiers
  name                = "nsg-${each.key}"
  location            = local.region
  resource_group_name = local.rg
  security_rule {
    name                       = "AllowLab"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_ranges    = local.ports[each.key]
    source_address_prefix      = local.sources[each.key]
    destination_address_prefix = "*"
  }
  security_rule {
    name                       = "DenyRemaining"
    priority                   = 200
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}
resource "azurerm_network_interface" "tier" {
  for_each            = local.tiers
  name                = "nic-${each.key}"
  location            = local.region
  resource_group_name = local.rg
  ip_configuration {
    name                          = "primary"
    subnet_id                     = azurerm_subnet.tier[each.key].id
    private_ip_address_allocation = "Static"
    private_ip_address            = local.ips[each.key]
    public_ip_address_id          = each.key == "web" ? azurerm_public_ip.pip["web"].id : null
  }
}
resource "azurerm_network_interface_security_group_association" "tier" {
  for_each                  = local.tiers
  network_interface_id      = azurerm_network_interface.tier[each.key].id
  network_security_group_id = azurerm_network_security_group.tier[each.key].id
}
resource "azurerm_linux_virtual_machine" "tier" {
  for_each                        = local.tiers
  name                            = "ubuntu-${each.key}"
  resource_group_name             = local.rg
  location                        = local.region
  size                            = var.vm_size
  admin_username                  = "azureuser"
  disable_password_authentication = true
  network_interface_ids           = [azurerm_network_interface.tier[each.key].id]
  admin_ssh_key {
    username   = "azureuser"
    public_key = trimspace(file(pathexpand(var.public_key)))
  }
  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
  }
  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }
  depends_on = [azurerm_network_interface_security_group_association.tier, azurerm_nat_gateway_public_ip_association.db, azurerm_subnet_nat_gateway_association.db]
}
output "web_ip" {
  value = azurerm_public_ip.pip["web"].ip_address
}
output "db_ip" {
  value = local.ips.db
}
output "key_path" {
  value = trimsuffix(pathexpand(var.public_key), ".pub")
}
output "web_private" {
  value = azurerm_network_interface.tier["web"].private_ip_address
}
