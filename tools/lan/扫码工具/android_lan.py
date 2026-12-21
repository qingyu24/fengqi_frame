#!/usr/bin/python3
import pathlib,sys,subprocess,ipaddress,os,http.server,urllib.parse,shutil,socket
from contextlib import closing
base=pathlib.Path(__file__).resolve().parent
root=base.parent
apk=root/'WindFarm.apk'
path='/WindFarm.apk'
if not apk.is_file() or apk.is_symlink():sys.exit('没有找到安装包 WindFarm.apk')
def conf(device,field):
    return subprocess.run(['/usr/sbin/ipconfig',field,device],text=True,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL).stdout.strip()
def local():
    for i in range(10):
        dev='en'+str(i)
        ip=conf(dev,'getifaddr')
        if not ip:continue
        if not any(ipaddress.ip_address(ip) in ipaddress.ip_network(x) for x in ('10.0.0.0/8','172.16.0.0/12','192.168.0.0/16')):continue
        mask=subprocess.run(['/usr/sbin/ipconfig','getoption',dev,'subnet_mask'],text=True,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL).stdout.strip() or '255.255.255.0'
        return ip,ipaddress.ip_network(ip+'/'+mask,strict=False)
    sys.exit('请连接家庭 Wi-Fi 后重新开启。')
ip,net=local()
if '--address' in sys.argv:
    print(ip)
    sys.exit(0)
class Share(http.server.ThreadingHTTPServer):
    def verify_request(self,request,client_address):
        return ipaddress.ip_address(client_address[0]) in net
class Handler(http.server.BaseHTTPRequestHandler):
    def do_HEAD(self):self.serve(False)
    def do_GET(self):self.serve(True)
    def serve(self,body):
        if self.path!=path or not apk.is_file() or apk.is_symlink():
            self.send_error(404);return
        try:
            with apk.open('rb') as file:
                st=os.fstat(file.fileno())
                self.send_response(200)
                self.send_header('Content-Type','application/vnd.android.package-archive')
                self.send_header('Content-Disposition','attachment; filename="WindFarm.apk"')
                self.send_header('Content-Length',str(st.st_size))
                self.send_header('Cache-Control','no-store, no-cache, must-revalidate')
                self.send_header('X-Content-Type-Options','nosniff')
                self.end_headers()
                if body:shutil.copyfileobj(file,self.wfile,262144)
        except (BrokenPipeError,ConnectionResetError):pass
    def log_message(self,*args):pass
if '--qr-only' not in sys.argv:
    try:server=Share((ip,8870),Handler)
    except OSError:sys.exit('端口已在使用，请先关闭旧的下载服务。')
url='http://'+ip+':8870'+path
tmp=root/'新二维码.png'
subprocess.run([str(base/'makeQR'),url,str(tmp)],check=True)
tmp.replace(root/'安卓下载二维码.png')
print('风栖农场 · 安卓版  |  '+url+'\n同一局域网的设备可以获取安装包。仅在可信网络使用。',flush=True)
if '--no-preview' not in sys.argv:subprocess.run(['/usr/bin/open',str(root/'安卓下载二维码.png')])
if '--qr-only' in sys.argv:sys.exit(0)
try:server.serve_forever()
except KeyboardInterrupt:pass
finally:server.server_close()
