terraform {
  required_version = ">= 1.7, < 2.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
  resource_provider_registrations = "none"
}

resource "azurerm_resource_group" "lab" {
  name     = local.group_name
  location = "koreacentral"
  tags     = local.tags
}

resource "azurerm_virtual_network" "lab" {
  name                = "vnet-score"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  address_space       = [local.space]
}

resource "azurerm_subnet" "tier" {
  for_each             = local.tiers
  name                 = "snet-${each.key}"
  resource_group_name  = azurerm_resource_group.lab.name
  virtual_network_name = azurerm_virtual_network.lab.name
  address_prefixes     = [local.prefixes[each.key]]
}

output "resource_group" {
  value = azurerm_resource_group.lab.name
}

output "subnets" {
  value = { for key, subnet in azurerm_subnet.tier : key => subnet.address_prefixes[0] }
}
