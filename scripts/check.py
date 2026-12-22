"""Offline checks. Execute from the root of the ZIP with the venv active."""
import os, sys, subprocess, tempfile, yaml
from pathlib import Path
from inventory import build
def require(ok, msg):
    if not ok: sys.exit('CHECK: '+msg)
for p in [Path('model.tf'), *Path('roles').rglob('*.yml'), *Path('roles').rglob('*.j2')]:
    require('TODO' not in p.read_text(), str(p))
def tasks(role):
    return yaml.safe_load(Path(f'roles/{role}/tasks/main.yml').read_text())
def args(role,module):
    return next(t[module] for t in tasks(role) if module in t)
require(args('common','ansible.builtin.apt')['state']=='present','common package state')
require('require_secure_transport=ON' in Path('roles/mysql/templates/score.cnf.j2').read_text(),'TLS')
u=args('mysql','ansible.mysql.mysql_user')
require(u['host']=='{{ web_private }}' and u['priv']=='sungjuk.score:SELECT,INSERT,UPDATE,DELETE' and 'ssl' in u['tls_requires'],'DB account')
require('php-mysql' in args('web','ansible.builtin.apt')['name'],'PDO')
require(args('verify','ansible.builtin.uri')['status_code']==200,'HTTP')
with tempfile.TemporaryDirectory() as d:
    d=Path(d)
    key=d/'dummy'
    key.touch(mode=0o600)
    vals=dict(web_ip='192.0.2.1',web_private='10.42.1.10',db_ip='10.42.2.10',key_path=str(key))
    build({k:{'value':v} for k,v in vals.items()},d)
    inv=yaml.safe_load((d/'hosts.yml').read_text())
    require(inv['all']['children']['dbservers']['hosts']['db01']['ansible_host']=='score-db','inventory')
    cfg=subprocess.check_output(['ssh','-T','-G','-F',str(d/'ssh.conf'),'score-db'],text=True)
    require('proxyjump score-web' in cfg and 'hostname 10.42.2.10' in cfg,'SSH')
subprocess.run(['terraform','fmt','-check'],check=True)
print('PASS roles / inventory / SSH / fmt')
