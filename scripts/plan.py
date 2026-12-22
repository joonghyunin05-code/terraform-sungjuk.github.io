import sys,json
p=json.load(sys.stdin)
mode=sys.argv[1]
if mode not in ('create','delete') or p.get('errored') or p.get('complete') is False:
    sys.exit('STOP mode or plan')
names={'azurerm_resource_group.lab','azurerm_virtual_network.lab','azurerm_nat_gateway.db','azurerm_nat_gateway_public_ip_association.db','azurerm_subnet_nat_gateway_association.db'}
for k in ['web','db']:
    for t in ['subnet','network_security_group','network_interface','network_interface_security_group_association','linux_virtual_machine']:
        names.add(f'azurerm_{t}.tier["{k}"]')
names.update(['azurerm_public_ip.pip["web"]','azurerm_public_ip.pip["nat"]'])
ops={r['address']:r['change'] for r in p['resource_changes'] if r['change']['actions']!=['no-op']}
if set(ops)!=names or any(c['actions']!=[mode] for c in ops.values()):
    sys.exit('STOP unexpected operations or objects')
if mode=='create':
    for k,ip in [('web','10.42.1.10'),('db','10.42.2.10')]:
        nic=ops[f'azurerm_network_interface.tier["{k}"]']['after']['ip_configuration'][0]
        if nic['private_ip_address']!=ip or (k=='db' and nic.get('public_ip_address_id')):
            sys.exit('STOP NIC')
print('PASS', mode,len(names))
