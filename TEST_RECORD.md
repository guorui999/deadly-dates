# 《七日情债》全游戏测试记录

## 一、测试环境

- **引擎**：Godot v4.8.stable.official.6b1d9928d（`F:/AI/Godot/Godot_v4.8-stable_win64_console.exe`）
- **渲染**：Compatibility（OpenGL 3.3，NVIDIA GeForce RTX 3050 Laptop GPU）
- **基准分辨率**：1920×1080（窗口覆盖 1152×648）
- **中文字体**：Microsoft YaHei / SimHei / Noto Sans CJK SC（系统自带，无许可风险）；英文 Arial、代码 Consolas（系统自带）

## 二、关键修复

### 1. 剧情解析器 get_slice bug（core/story.gd）

**问题**：Godot 4.8 中 `String.get_slice(":", 1)` 对无分隔符字符串返回**原字符串**而非空字符串，导致 60 条无冒号边的 flag 被错误设为与目标节点同名，污染了 5 处逻辑判定：

| 误设边 | 污染 flag | 后果 |
|---|---|---|
| `coffee[转账三千]>cat` | cat | 安顿旅店被误判为 catHelped，夏小满/苏棠错误和解 |
| `tail[承认过错]>call` | call | Day2 尾随被误判为 Day5 linCall，林微错误和解 |
| `fruit[折返公司]>night` | night | 折返公司误 +10 执念 |
| `rain[送她回家]>xia` | xia | 未陪诊被误判为 xiaStayed |
| `film[核对伤痕]>ji` / `stay[答应留宿]>school` | ji / school | 纪绯/许清欢错误和解 |

**修复**：改用 `find(":")` + `substr` 精确拆分 target 与 flag，无冒号边 flag 正确为空。

### 2. 测试入口 run_tests（core/game.gd）

原为空函数，现实现核心自检（真结局判定、flag 解析、27 画稿齐全、死法覆盖），并改用 `load()` 兼容导出（tests/ 导出时被排除）。

## 三、测试结果

### 状态机测试（tests/suite.gd，`--script tests/suite.gd`）

| 用例 | 预期 | 结果 |
|---|---|---|
| 7.4-1 基准全和解 | 破镜重生(30)，6人 | ✅ |
| 7.4-2 长廊逃走 | 体面的退场(29)，5人 | ✅ |
| 7.4-3 清吧清水线 | 血色假面之家(28)，林微未和解 | ✅ |
| 7.4-4 放弃母带 | 血色假面之家(28)，无p4 | ✅ |
| 7.4-5 回避来电 | 体面的退场(29) | ✅ |
| 7.4-6 喝便签咖啡 | 地下室的永恒(16) | ✅ |
| 7.4-7 戴项圈 | 精致的猎犬(17) | ✅ |
| 7.4-8 灭口 | 门框上的头颅(18) | ✅ |
| 7.4-9 全不和解 | 镜渊吞噬(27) | ✅ |
| 7.4-10 补偿纪绯+校园 | 血色假面之家(28)，2人 | ✅ |
| 死法 03/04/05/06/07/09/10/11/12/13/20/21/22/23/24/25/26 | 各自死法 | ✅ 16/16 |

**机制触发死法**（由 game.gd QTE 触发，retry 落点已核对）：01(回light)、02(回car)、08(回bang)、14(回shoot)、15(回cloth)、19(回bed)、27(回chair/当前)。retry 落点全部符合设计文档 7.3。

### 存档测试（tests/save_suite.gd）

| 用例 | 结果 |
|---|---|
| save/resume 往返一致 | ✅ |
| 日回溯（回到 Day 起始节点，撤销后续快照） | ✅ |
| 跨周目永久档案（画稿保留，f 清空） | ✅ |
| 损坏档恢复（.bak 回退） | ✅ |
| 已读片段记录 | ✅ |

### 带画面运行验证（非 headless，OpenGL 实际渲染）

| 场景 | 结果 |
|---|---|
| 主菜单（标题/按钮/林微持刀立绘） | ✅ 无乱码无渲染错误 |
| Day1 拖行 → 关灯 → 门缝 → 屏息全流程 | ✅ 真实按键驱动，非跳关 |
| 屏息 QTE（心率条/持刀林微/操作提示） | ✅ |
| 封镜机制场景 | ✅ |

### 导出验证

- `dist/DeadlyDates.exe`（约 105MB，embed_pck）导出成功
- 导出版本启动 8 秒无崩溃、无资源加载错误
- 导出版本 `--check-dd` 显示 "testkit missing"（预期：测试代码不在发行版内）

## 四、未验证项

1. **全 27 死法的带画面 QTE 实操**：状态机级已 100% 覆盖，机制映射与 retry 落点已静态核对，但 02/08/14/15/19/27 等 QTE 的**逐帧画面表现**未逐一截图（headless 无法模拟实时输入时序）。
2. **连续七天完整通关的真人操作**：自动化已验证 Day1 全流程 + 状态机覆盖 Day1-7 全部路线，但未做"真人连续玩七天"的端到端手测。
3. **音效**：sound.gd 为程序化合成音效，headless 无法播放验证，需真人佩戴耳机核对（心跳、脚步声、死亡音效）。

## 五、启动方式

```bash
# 开发模式（源码运行）
F:/AI/Godot/Godot_v4.8-stable_win64_console.exe --path F:/个人资料/恐怖恋爱游戏/deadly-dates

# 完整回归测试
F:/AI/Godot/Godot_v4.8-stable_win64_console.exe --headless --path . --script tests/suite.gd
F:/AI/Godot/Godot_v4.8-stable_win64_console.exe --headless --path . --script tests/save_suite.gd

# 核心自检
F:/AI/Godot/Godot_v4.8-stable_win64_console.exe --headless --path . -- --check-dd

# 发行版
dist/DeadlyDates.exe
```

## 六、操作说明

- A/D 或方向键：左右移动；Shift：快走；长按 E：调查/确认；W/回车：进入互动；P：手机；Esc：暂停/返回
- 屏息：按住空格或鼠标左键；躲车：←/A；拍门：连按 E；蒙眼：按住空格下降、松开上升；封镜：走到反光面长按 E；录音：A/D 对齐波形 + E 锁定
- 手机密码：0414
