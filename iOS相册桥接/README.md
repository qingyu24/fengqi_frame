# 风栖农场 iOS 家庭照桥接

每次 Godot 重新导出 Xcode 工程后，在构建前运行下列命令。参数是包含一个 `.xcodeproj` 的导出目录。

```sh
python3 add.py /path/to/native14
```

脚本可重复运行，更新工程已有的 `dummy.cpp` 和 `dummy.swift` 中带标记的桥接代码，保留签名、隐私声明及工程设置。桥接使用 iOS 14 引入的系统单张照片选择器，工程最低系统版本由导出配置决定。

## 消息约定

1. 玩家主动点击选择照片后，Godot 将新的 1 到 64 位 ASCII 十进制数字串写入临时文件，关闭后原子改名为 `user://windfarm_pick.request`。编号每次不同，末尾无换行。
2. 原生层通过目录事件接收请求。选择成功后原子发布 `user://windfarm_pick.<编号>.jpg`。玩家取消、滑动关闭或读取失败时发布同名 `.cancel` 空文件。发布后删除对应请求。
3. Godot 读取结果后立即删除结果文件。主动撤销时删除请求，迟到的回调不会替换下一次的结果。旧进程遗留的请求在启动时丢弃。
4. 桥接只处理系统选择器交给游戏的图片，按 EXIF 方向绘制在 sRGB 画布上，最长边不超过 1600 像素，转为不带原照片定位信息的 JPEG。临时输出排除系统备份。玩家最终确认后的家庭照由游戏存档逻辑负责。

## 开发验证

在 Mac 上运行以下离线测试。测试仅生成四色图，覆盖 JPEG、HEIC、PNG 的 8 种 EXIF 方向、图片尺寸、GPS 元数据移除、异常数据、文件事件、撤销及过期结果处理。

```sh
swiftc -swift-version 5 Bridge.swift tests/main.swift -o /tmp/windfarm-photo-test
/tmp/windfarm-photo-test
```

在本机以 Xcode 27.3、iPhoneOS 27.3 SDK 验证过 iOS 14.0 的 Swift 类型检查，以及导出工程 iOS 16.0 目标的 arm64 Release 无签名构建。系统选择器的实际呈现和设备相册返回流程尚未做真机测试。
