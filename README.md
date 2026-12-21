# 风栖农场 · 第十三封回信

Godot 4.8 的 3D 农场游戏。当前源码对应 Android 1.115.0-dev，版本码 125。

## 继续开发

先看 [Agent 协作入口](AGENTS.md) 和 [当前开发交接](docs/HANDOFF.md)。[迭代计划](docs/ROADMAP.md) 列出下一步建议和验收条件，[验证说明](docs/QA.md) 给出测试命令。[历史资料索引](docs/history/README.md) 收录设计书、历版记录和 26 篇试玩复盘，含剧透。

## 启动

用 Godot 4.8 打开 `project.godot`，等资源导入后按 F5。主场景为 `farm.tscn`。macOS 上也可在安装 Godot 后运行 `./启动农场.command`。操作、剧情和玩法见 [玩法说明](玩法说明.txt)。

## 导出

安装相同版本的导出模板。Android 使用 JDK 17 和 Android SDK，在 Godot 编辑器中配置路径。发布构建由环境提供 `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`、`GODOT_ANDROID_KEYSTORE_RELEASE_USER` 和 `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`。签名文件不随源码分发。覆盖已有安装需要原发布签名。使用独立签名测试时请改用不同的应用标识。

```sh
godot --headless --path . --import
godot --headless --path . --export-release Android ../WindFarm.apk
```

macOS、Windows 和 Web 预设见 `export_presets.cfg`。iOS 需要通过 Godot 导出 Xcode 工程，照片选择桥接见 [iOS 相册桥接](iOS相册桥接/README.md)。

## 存档与资源

存档和自选相片位于设备本地。默认相框为风景插画 `family.png`。字体授权见 [OFL.txt](OFL.txt)。仓库不含发行包、个人存档、签名身份或运行缓存。

## 局域网安装 Android 版

在配有 Xcode 命令行工具和 Python 3 的 Mac 上，运行 `./tools/install-lan.command` 构建二维码工具。将导出的安装包放到 `发行包/WindFarm.apk`，在可信网络中打开 `发行包/开启安卓下载.command`，用同一局域网的手机扫码。切换 Wi-Fi 后重新运行，下载完成后运行 `发行包/停止安卓下载.command`。仅提供 APK 下载，不提供仓库目录浏览。
