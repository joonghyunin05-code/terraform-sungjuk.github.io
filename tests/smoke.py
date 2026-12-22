import urllib.request as u, urllib.parse, urllib.error, re, secrets
client=u.build_opener(u.HTTPCookieProcessor())
url='http://127.0.0.1/'
def page(data=None, expected=200):
    try:
        with client.open(url, None if data is None else urllib.parse.urlencode(data).encode(), timeout=12) as response:
            code, body=response.status,response.read().decode()
    except urllib.error.HTTPError as e:
        code, body=e.code,''
    if code!=expected: raise RuntimeError(f'HTTP {code}, expected {expected}')
    return body
def check(ok, label):
    if not ok: raise RuntimeError(label)
    print('PASS',label)
first=page()
token=re.search('name="csrf" value="([0-9a-f]+)"',first)[1]
no='T'+secrets.token_hex(5).upper()
data=dict(csrf=token,student_no=no,name='가상학생',op='insert',kor=90,eng=80,math=70)
page(dict(data,csrf=''),403)
page(dict(data,kor=101),422)
print('PASS CSRF 403 / range 422')
created=False
try:
    html=page(data)
    created=True
    def row(html):
        return next((s for s in html.split('</tr>') if '<td>'+no+'</td>' in s),'')
    check('<td>240</td><td>80.00</td>' in row(html),'insert/read 240 80.00')
    page(data,409)
    print('PASS duplicate 409')
    check('<td>270</td><td>90.00</td>' in row(page(dict(data,op='update',math=100))),'update 270 90.00')
finally:
    if created: check(no not in page(dict(data,op='delete')),'delete')
