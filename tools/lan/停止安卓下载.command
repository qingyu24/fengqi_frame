#!/bin/zsh
cd "$(dirname "$0")"
for pid in $(/usr/sbin/lsof -nP -tiTCP:8870 -sTCP:LISTEN); do
  cmd=$(/bin/ps -p "$pid" -o command=)
  if [[ "$cmd" == *"$PWD/扫码工具/android_lan.py"* ]]; then kill -TERM "$pid"; fi
done
echo '安卓下载服务已停止。'
