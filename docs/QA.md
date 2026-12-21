# 验证与发布

## 在本地复现

需要 Godot 4.8 编辑器和 Python 3。在仓库根目录运行。找不到 Godot 时把环境变量 `GODOT` 设为编辑器可执行文件的绝对路径。

```sh
python3 tools/check.py
python3 tools/check.py --list
python3 tools/check.py fieldtest fishtest hometest
python3 tools/check.py --all
```

默认跑 test、storytest、sticktest、walk22。脚本复制根目录下的脚本、场景和资源，临时副本内将 GDScript 的 `user://` 改向独立测试目录。退出时删除副本。若运行资源迁到子目录，需同步更新复制清单。完整导入和真机读档仍需单独验证。

每组启动独立的无窗口进程，以固定 30 FPS 推进模拟，最长 5200 帧。脚本同时检查进程退出状态、错误和警告、[预期成功标记](../tools/checks.json) 及重复次数。基线为 24 组、89 个成功标记，多个标记可能来自同一路径的不同阶段。固定步长不能用于推断真机帧率。

| 改动 | 相关组 |
| --- | --- |
| 启动、存档、主线、城镇 | test、storytest、town21、walk22 |
| 摇杆、过桥、路线与手势 | sticktest、baytest、trail22、shore18 |
| 种植、收获、田垄 | fieldtest、row42 |
| 钓鱼、海岸、雨声 | fishtest、coast18、rain35 |
| 家居、结伴、交谈 | hometest、outing29、talk33 |
| 加工、料理、摊位 | embers23、skillet38、lunch34、stoop36 |
| 水路、公地、后期剧情 | flow25、low24、civic27、commons28 |

## 需要亲自操作的回归

- 新建测试角色和旧测试档各一次。建档、退出重入、上床过夜后继续。检查首日任务、背包、角色隔离和相片。不要用唯一一份玩家存档做迁移实验。
- 从浮灯渡口找何满，尝试取消、询问、交付、离开、隔日回信。在白鹭衔鱼时进出对照两次，收回后还能拍照。两种调查方向都要能继续找到赵伯。
- 分拣桌测试熟橘与干草、点错、退出、点编号下缘、带走和赠送。核对当日不能重复领取，次日可重新做。送给村民后实走去见她。另用可丢弃的测试存档模拟写入失败，确认物品和交情一起回滚。
- 手机横屏、4:3 平板、桌面键鼠各走一遍。截下画面和手指落点，记录错位或遮挡。检查相册选择、取消、裁切、取下。无窗口测试不会打开系统相册。

## 发布基线

[Android 1.114.0-dev](https://mdpic.bj.bcebos.com/WindFarm-1.114.0-dev.apk) 使用包名 `studio.windfarm.meadow`，版本码 124，最低 API 24，ARM64。文件大小 57,872,758 字节。SHA-256 为 `f7e78cafb1712cfa6bfdf32e699a47b8ded2aa4987a3e3b9a632a5516c221a12`。

本次已比对旧版签名证书，检查 APK v2/v3、对齐、压缩包完整性和默认相框，并验证公网及局域网回下载。尚未证明移动端覆盖升级成功。仓库不提供发布签名。iOS 接入见 [相册桥接](../iOS相册桥接/README.md)。下一次发布先查现有版本码和签名，保留上版安装包。上传后重新下载，检查哈希、签名和二维码识别结果，再更新发布说明。
