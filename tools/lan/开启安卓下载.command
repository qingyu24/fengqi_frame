#!/bin/zsh
set -eu
cd "${0:A:h}"
tool="$PWD/扫码工具/android_lan.py"
ip=$(/usr/bin/python3 "$tool" --address)
echo '仅在可信 Wi-Fi 下开启，扫码下载完毕后按 Control+C 或运行「停止安卓下载」。'
for pid in $(/usr/sbin/lsof -nP -tiTCP:8870 -sTCP:LISTEN); do
  cmd=$(/bin/ps -p "$pid" -o command=) || continue
  [[ "$cmd" == *"$tool"* ]] || continue
  if /usr/sbin/lsof -nP -a -p "$pid" -iTCP:8870 -sTCP:LISTEN -Fn | /usr/bin/grep -Fxq "n$ip:8870"; then
    echo '当前网络的扫码下载已开启。'
    exec /usr/bin/python3 "$tool" --qr-only "$@"
  fi
  echo '网络已更换，正在更新本机下载地址。'
  kill -TERM "$pid"
  for i in {1..25};do
    kill -0 "$pid" 2>/dev/null || break
    sleep .1
  done
done
exec /usr/bin/python3 -u "$tool" "$@"
