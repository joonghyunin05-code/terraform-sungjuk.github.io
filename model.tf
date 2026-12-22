variable "lab_id" {
  type = string
  validation {
    condition     = can(regex("^[a-z0-9]{3,16}$", var.lab_id))
    error_message = "영문 소문자와 숫자 3~16자를 사용하세요."
  }
}

variable "stage" {
  type    = string
  default = "practice"
}

locals {
  group_name = "rg-tfa-score-${var.lab_id}"
  space      = "10.42.0.0/16"
  tiers      = { web = 1, db = 2 }
  prefixes   = { for k, n in local.tiers : k => cidrsubnet(local.space, 8, n) }
  tags       = { Stage = var.stage }
}
variable "admin_cidr" {
  type = string
  validation {
    condition     = can(cidrnetmask(var.admin_cidr)) && endswith(var.admin_cidr, "/32") && var.admin_cidr != "0.0.0.0/32"
    error_message = "관리자 공인 IPv4 하나를 /32로 지정하세요."
  }
}
variable "vm_size" {
  type    = string
  default = "Standard_B2als_v2"
}
variable "public_key" {
  type    = string
  default = "~/.ssh/score8.pub"
}
locals {
  ips     = { for k, prefix in local.prefixes : k => cidrhost(prefix, 10) }
  sources = { web = var.admin_cidr, db = "${local.ips.web}/32" }
  ports   = { web = ["22"], db = ["22"] } # TODO ① DB 허용 포트
}
