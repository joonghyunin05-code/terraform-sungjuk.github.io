"""Run from the Terraform project directory, after apply."""
import subprocess, json, os, ipaddress, shlex
from pathlib import Path
def build(outputs, directory):
    def value(k):
        return outputs[k]['value']
    web,db,private=[str(ipaddress.IPv4Address(value(k))) for k in ['web_ip','db_ip','web_private']]
    if (private,db)!=('10.42.1.10','10.42.2.10'):
        raise ValueError('Unexpected private IPs')
    key=Path(value('key_path')).expanduser().resolve()
    if not key.is_file() or key.stat().st_mode & 0o077:
        raise ValueError('Check key path and chmod 600')
    directory.mkdir(mode=0o700, exist_ok=True)
    cfg=directory/'ssh.conf'
    if any(ch in str(key)+str(directory) for ch in ['"', '\n','%','\\']):
        raise ValueError('Use plain directory names')
    cfg.write_text(f"""Host score-web
 HostName {web}
Host score-db
 HostName {db}
 ProxyJump score-web
Host score-web score-db
 User azureuser
 IdentityFile "{key}"
 IdentitiesOnly yes
 StrictHostKeyChecking ask
 UserKnownHostsFile "{directory}/known_hosts"
 ConnectTimeout 15
 ServerAliveInterval 30
""")
    inv={'all':{'vars':{'ansible_user':'azureuser','ansible_ssh_common_args':'-F '+shlex.quote(str(cfg)),
                        'web_private':private,'db_private':db,'db_dns':'db.score.test'},
                'children':{'webservers':{'hosts':{'web01':{'ansible_host':'score-web'}}},
                            'dbservers':{'hosts':{'db01':{'ansible_host':'score-db'}}}}}}
    (directory/'hosts.yml').write_text(json.dumps(inv,indent=2)+'\n')
if __name__=='__main__':
    os.umask(0o077)
    build(json.loads(subprocess.check_output(['terraform','output','-json'])),Path.cwd()/'.run')
    print('Inventory ready: .run/hosts.yml and .run/ssh.conf')
