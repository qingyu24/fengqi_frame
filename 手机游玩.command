#!/bin/zsh
cd "$(dirname "$0")" || exit 1
if [[ -d "发行包/web" ]]; then cd 发行包; fi
exec /usr/bin/python3 -u - <<'PY'
import http.server,subprocess,pathlib,ipaddress,sys,shutil,urllib.parse,os
def local_address():
    for device in ['en0','en1','en2','en3','en4','en5','en6','en7','en8']:
        ip=subprocess.run(['/usr/sbin/ipconfig','getifaddr',device],capture_output=True,text=True).stdout.strip()
        if ip and any(ipaddress.ip_address(ip) in ipaddress.ip_network(n) for n in ['10.0.0.0/8','172.16.0.0/12','192.168.0.0/16']):
            return ip
    return None
ip='127.0.0.1' if os.environ.get('FARM_LOCAL_ONLY')=='1' else local_address()
if not ip:
    sys.exit('未找到局域网地址，请先连接家庭 Wi-Fi 再试。')
base=pathlib.Path(__file__).resolve().parent
root=base/'web'
files={'/'+p.name:p for p in root.glob('index.*') if p.is_file() and not p.is_symlink() and p.suffix in ['.html','.js','.png','.pck','.wasm']}
if '/index.html' not in files:
    sys.exit('未发现 web 目录。请先完整解压发行包。')
files['/']=files['/index.html']
if (base/'WindFarm.apk').is_file() and not (base/'WindFarm.apk').is_symlink():files['/WindFarm.apk']=base/'WindFarm.apk'
class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        key=urllib.parse.urlsplit(self.path).path
        if key not in files:
            self.send_error(404)
            return
        p=files[key]
        self.send_response(200)
        self.send_header('Content-Type',{'.wasm':'application/wasm','.js':'text/javascript','.html':'text/html; charset=utf-8','.png':'image/png','.apk':'application/vnd.android.package-archive'}.get(p.suffix,'application/octet-stream'))
        self.send_header('Content-Length',str(p.stat().st_size))
        self.send_header('Cache-Control','no-cache')
        self.end_headers()
        try:
            with p.open('rb') as f:shutil.copyfileobj(f,self.wfile)
        except (BrokenPipeError,ConnectionResetError):pass
    def log_message(self,*args): pass
for port in range(8860,8870):
    try:
        server=http.server.ThreadingHTTPServer((ip,port),Handler)
        break
    except OSError: continue
else:sys.exit('端口正忙，请关闭此前打开的连接服务后再试。')
print('风栖农场  ·  手机游玩\n仅在可信局域网运行。同一网络内的设备可以获取游戏文件。\n请横屏，在手机或 iPad 浏览器打开以下网址\n')
print('  http://%s:%s/'%(ip,port))
if '/WindFarm.apk' in files:print('\n安卓安装包下载地址\n  http://%s:%s/WindFarm.apk'%(ip,port))
print('\n游玩期间保持电脑唤醒。按 Ctrl+C 停止。')
try:server.serve_forever()
except KeyboardInterrupt:pass
finally:server.server_close()
PY
