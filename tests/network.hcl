variables {
 lab_id = "group01"
 admin_cidr = "203.0.113.12/32"
}
run "ip" {
 command = plan
 assert {
 condition = local.ips.web=="10.42.1.10" && local.ips.db=="10.42.2.10"
 error_message = "서브넷과 호스트 번호 오류"
 }
}
run "filter" {
 command = plan
 assert {
 condition = local.sources.web==var.admin_cidr && local.sources.db=="10.42.1.10/32" && join(",",local.ports.web)=="22" && join(",",local.ports.db)=="22,3306"
 error_message = "인바운드 정책을 검토하세요."
 }
}
run "range" {
 command = plan
 variables { admin_cidr = "0.0.0.0/0" }
 expect_failures = [var.admin_cidr]
}
