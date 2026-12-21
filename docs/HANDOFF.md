# 从这里接手风栖农场

当前可复现的发行基线为 **1.115.0-dev**。更新位于 `main` 分支。更早的 1.x 记录是研发笔记，不能据此推断存在同名 Git 标签。

## 1.115.0 行走镜头修正

普通步行使用固定朝向和距离，默认俯角约 46.4°。原先在树木、居民、田边和黄昏海岸附近自动转动或拉远，连续经过时会反复摆动。现在由 `farm.gd` 的 `update_camera` 同步跟随实际水平位移，只平滑高度与专用镜头的切换。前景遮挡继续用淡出和人物轮廓处理。手动缩放、拍照、钓鱼、田垄视图和剧情镜头仍可改变构图。

用 `python3 tools/check.py sticktest row42` 检查东岸横移、松手停步及田垄操作。手机上还需确认树下与商铺门口的人物可见性。iPhone 13 从 1.114.0 覆盖安装到 1.115.0（125），已验证启动和运行进程，未验证存档内容。

## 先走一条短路线

用 Godot 4.8 打开 [project.godot](../project.godot)，导入后按 F5。新建角色，走到农舍、菜地和烤炉街，留意下一步是通过场景和人物发现，还是靠菜单猜出来的。完整说明见 [玩法说明](../玩法说明.txt)。

最近这条故事线适合做跨系统回归。下表含剧透。

| 玩家做什么 | 游戏应该记住什么 | 代码入口 |
| --- | --- | --- |
| 带胡萝卜在街上找何满，翻看七号枝牌拓印 | 取消不扣材料，确认后留一只面包，另一只单独包好，标出收件人 | [first_walk.gd](../first_walk.gd) |
| 走到许婆或程汐面前，问斜口或钉孔，递面包 | 追问是草稿。交付才记下问题和关系变化。次日读信仍可改问题 | [road_dialogue.gd](../road_dialogue.gd) |
| 去白鹭林观察旧沟，切到水尺和橘树再回取景框 | 查看线索暂停捕鱼。标记随照片保存，可跳过调查。林岫按所见回应 | [reed_watch.gd](../reed_watch.gd) |
| 比对枝牌或追查水路，带着新问题去见赵伯 | 这是调查方向，尚未决定填沟。两条路线都能继续主线 | [ditch_notes.gd](../ditch_notes.gd) 与 [furnace_letters.gd](../furnace_letters.gd) |
| 回水尺前的桌子挑熟橘或干草 | 每日一次，带走两份或留给村民。后者影响交情及当日、次日闲聊 | [bank_work.gd](../bank_work.gd) |

## 已经做出的选择

- **世界连续。** 地区按需加载，玩家沿道路、地标和门口找人。主线引导优先标路，保留沿途发现。测试用传送不能用来证明玩家走得通。
- **任务给生活留下痕迹。** 设计以可追踪的回信、住处陈设、人物回应和翌日变化为主。对白克制，优先让人物说出具体经历。轻战斗和收藏为生活玩法服务。借鉴同类游戏的节奏，使用原创角色、文本和资产。
- **家是常用入口。** 两室、收纳、电视小游戏和相框要可找到。三款小游戏各 18 关，翻牌预览 3 秒。默认相框为《雨后归家》，玩家选图按角色留在本机，取下应能恢复风景。
- **手感优先。** 手机左摇杆、右互动，保留其他操作方式。切菜单释放摇杆，不能在松手时误点地面。取景、对话和近景交互退出时恢复人物、镜头、视野和触控。钓鱼应从可达岸边发起，检查方向、瞄准和鱼的变化。
- **发布与开发分开。** 源码版本、公开包、各平台实装版本可能不同。已验证安卓包签名和下载完整性。未证明最新真机续档、帧率和 iOS 安装效果。不要把旧版设备记录当现状。

## 改哪里

| 范围 | 建议起点 |
| --- | --- |
| 新建、载入、时钟、农田 | [enroll.gd](../enroll.gd)、[farm.gd](../farm.gd) 的 read_farm、save_game、restore、[furrow.gd](../furrow.gd) |
| 手机输入和取景 | [thumbstick.gd](../thumbstick.gd)、[journal.gd](../journal.gd)、farm.gd 的 frame_field、fit_field、release_controls、_input |
| 大地图、路径、交互点 | [bay.gd](../bay.gd) 的 PLACES、can_walk、nearest、activate、new_day，配合 [travel.gd](../travel.gd)、[residents.gd](../residents.gd) |
| 主线、分支和人物 | [town.gd](../town.gd) 的 MAIN、PEOPLE、LINES、ENDINGS，[correspondence.gd](../correspondence.gd) 的 story_page、complete、meet、wipe、close，[shared_notes.gd](../shared_notes.gd) |
| 家居、相片、小游戏 | [interior.gd](../interior.gd)、[family_photo.gd](../family_photo.gd)、[arcade_rules.gd](../arcade_rules.gd)、[iOS 桥接说明](../iOS相册桥接/README.md) |
| 经济、钓鱼、矿洞 | [market.gd](../market.gd)、[angling.gd](../angling.gd)、[bank_session.gd](../bank_session.gd)、[cavern.gd](../cavern.gd) |
| 场景和表现 | [studio.gd](../studio.gd)、[scenery.gd](../scenery.gd)、[farm_atmosphere.gd](../farm_atmosphere.gd)、[pavement_camera.gd](../pavement_camera.gd) |

## 容易踩的坑

1. 主线数组以 0 开始。M04 对应推进前的 `story.m == 3`，完成后读 `choices[3]`。读旧档时先确认长度。JSON 数字读回可能是浮点，比较居民编号时检查类型。
2. 主存档数组开头依次为天数、金币、种子、收获、田地、时钟，第七项是剧情字典。兼容六项旧档。写盘有临时文件与备份恢复。改造前看 farm.gd，不要凭字段名重建整个存档。market_snapshot 只复制其明确包含的字段。
3. 坐标由 1280×800 的中心画布换算。室外可以扩展屏幕，平板和宽屏的偏移方向不同。不要对同一事件重复减边距。分拣桌曾漏掉编号底部，复测时点边缘。
4. 验证结果有上下文。旧的次日对话测试曾直接推进日期、移动 NPC。它能证明状态传递，无法证明玩家亲自走回家、上床、翌日找人这条路完全顺畅。

后续按 [迭代计划](ROADMAP.md) 选题，参照 [验证说明](QA.md)。要查当初为什么改，见 [历史资料](history/README.md)。
