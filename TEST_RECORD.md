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

### Day 2 深化（第二轮）

对照设计文档 4.2 / 5.1 / 6.2 节，对 Day 2 做深，新增 `tests/day2_suite.gd`（42 项断言，全通过）：

**剧情（core/story.gd）**：
- 清晨家中观察、电梯手机解密、街头撞杀、碎镜女鬼、公司立项等节点文本按文档补全细节。
- 尾随节点新增文档要求的第三解法"停在亮处等她先开口"（`tailSafe` 标记），与"承认过错"并列为安全解；"挑衅她"仍触发死法04。

**状态机（core/state.gd）**：
- 新增 Day2 语义判定函数：`cat_helped()`、`xiaoman_hostile()`、`night_line()`、`zhixia_protected()`、`phone_unlocked()`，供表现层与测试共用，避免各场景自行判读 flag。
- Day2 死法 retry 落点显式化：02→car、03→coffee、04→tail、05→bar、20→coffee、21→cook（与原默认行为一致）。

**表现层（core/game.gd）**：
- 手机三账号聊天记录对齐设计文档 6.2 全文（工作号沈曼、家人号林微/糖霜、隐身小号小满/Scarlet/清欢/B/【00】），临港新闻对齐 6.1。
- 实现"输错两次回看门缝片段"（01:00 门缝 0414 数字格）与"已解锁直接填入"（`meta.phoneUnlocked` 跨周目保留）。
- 修复手机长文本溢出面板缺陷：`layout_lines()` 精确排版 + 滚动裁剪，W/S 或鼠标滚轮翻阅（隐身小号需 9 页）。

| Day2 用例组 | 断言数 | 结果 |
|---|---|---|
| 主线（立项/救猫/线A/护女/跨日） | 9 | ✅ |
| 死法 03/04/05/20/21 | 11 | ✅ |
| 尾随三解法 | 5 | ✅ |
| 夜间双线状态隔离 | 7 | ✅ |
| 救猫两步语义 | 2 | ✅ |
| retry 落点 | 6 | ✅ |
| 手机解锁跨周目 | 3 | ✅ |

**带画面验证**：手机密码界面（门缝回看数字格）、工作账号、隐身小号滚动到末页（ Scarlet/清欢/B/【00】全在面板内）均渲染正确，无溢出、无乱码。

### Day 3 深化（第三轮）

对照设计文档 4.3 节，对 Day 3 做深，新增 `tests/day3_suite.gd`（47 项断言，全通过）：

**剧情（core/story.gd）**：
- 按文档补全工位收稿（进度 2/4）、杂物室连环机关动线（废纸藏彩带利器→扫把远程挑翻货架顺势假摔）、古镜女鬼异变（空白脸长出轮廓）、货车双路线（由杀转囚 vs 眼镜女鬼独立线）、玄关三女对峙、厨房剁肉拷问、医药箱与梳妆镜凝视。
- rack 节点"公开揭穿"新增 `shenConfronted` 标记（彻底交恶），与"留体面"(`discreet`)、"借机勒索"(`extort`) 形成三分支。

**状态机（core/state.gd）**：
- 新增 Day3 语义判定：`su_tang_saved()`、`shen_discreet()`、`shen_confronted()`、`extorted()`、`day3_rescue_line()`。
- Day3 死法 retry 落点显式化：06→draft、07→paper、08→bang、09→kitchen、22→truck、23→door，与文档 7.3「07、08 回各自机关前，22 回货车前」一致。

**表现层（core/game.gd）**：
- `line_text()` 增加 rack 三分支反馈文本（揭穿/勒索/留体面各异）与 truck 救人文案（后背撞伤、手机摔碎、苏棠由杀转囚）。

| Day3 用例组 | 断言数 | 结果 |
|---|---|---|
| 主线（收稿/机关/古镜/救人/玄关/厨房/跨日） | 9 | ✅ |
| 死法 06/07/08/09/22/23 | 16 | ✅ |
| rack 三分支语义 | 6 | ✅ |
| 货车双路线隔离 | 4 | ✅ |
| Day3 语义判定 | 4 | ✅ |
| retry 落点 | 7 | ✅ |
| 执念与腐蚀 | 3 | ✅ |

**带画面验证**：杂物室拍门 QTE（古镜黑影/货架/连续按E 0/6/倒计时5秒/HUD DAY03 机能74）渲染正确；door/truck/rack 条件文本返回值断言正确。

### Day 4 深化（第四轮）

对照设计文档 4.4 / 5.1 / 5.2 节，对 Day 4 做深，新增 `tests/day4_suite.gd`（55 项断言，全通过）：

**核心修复——执念检查点（设计文档 5.1 缺失机制）**：
- 原实现把"确认离开办公层"做成无条件死 16，与文档"达到 75 立即结算 16"不符。现实现两处检查点：午休确认离开(`pink` 的 checkObsession 边)、线 B 脱身后(`night→school:night`)，`obsession()>=75` 才结算 16；低执念则继续剧情。
- 执念值加 0~100 截断（文档 5.1"数值截断到上下限"）。
- 边界验证：救猫+救人未拆图=80→触发16；未救猫+救人=75(临界)→触发16；裸执念20→继续进 fruit 不死；拆图后=40→安全。

**剧情（core/story.gd）**：
- 按文档补全便签咖啡/地牢图纸、豪宅五连考验（醒酒茶/泳池/浴池/玄关/留宿）、折返公司线、暴雨校园三重救赎文本。
- **补上缺失交互**：`plan` 节点设 `pin` 模式，玩家须实际输入 0414 打开图纸（文档 4.4 要求），输入后走"当面拒绝"边；输入 0414 → advance() → choose(0)，与状态机路径兼容。

**状态机（core/state.gd）**：
- 新增 Day4 语义判定：`dungeon_broken()`、`shen_man_passed()`、`line_b_night()`、`promise_made()`、`evidence_found()`、`evidence_skipped()`、`xia_stayed()`、`obsession_critical()`。
- Day4 死法 retry 显式化：10→fruit、11→pool、12→wine、13→night、24→tea、25→foyer（16 按原因回触发节点）。

**表现层（core/game.gd）**：
- `line_text()` 增加 plan/night/stay/usb/pink 条件文本（拆图纸、线B安抚与承诺、豪宅通过、取证、执念临界）。

| Day4 用例组 | 断言数 | 结果 |
|---|---|---|
| 主线（图纸/豪宅五连/暴雨三重救赎） | 7 | ✅ |
| 死法16喝咖啡(双重解锁) | 3 | ✅ |
| 执念检查点边界(80/75/20/40) | 7 | ✅ |
| 死法 10/11/12/13/24/25 | 12 | ✅ |
| 豪宅五连 / 线B隔离与承诺 | 8 | ✅ |
| 取证与陪诊语义 | 5 | ✅ |
| 语义判定 / retry / 执念腐蚀 | 13 | ✅ |

**带画面验证**：图纸 pin 密码界面（四位框/数字键盘/办公室背景/HUD DAY04 机能60）、豪宅场景（沈曼立绘/镜中黑影/醒酒茶选项）、暴雨校园（雨夜/许清欢/414 借阅卡）均渲染正确，无乱码。

### Day 5 深化（第五轮）

对照设计文档 4.5 / 5.1 / 5.2 节，对 Day 5 做深，新增 `tests/day5_suite.gd`（50 项断言，全通过）：

**剧情（core/story.gd）**：
- 按文档补全会议室电锯（纪绯点名、隐身小号未读、原主清空两周记录）、B1 血色十人餐桌蒙眼镇定、第十席回放、长廊纪绯真相、校园护女、厨房可乐鸡翅来电、午夜五镜与画室第六面镜。
- 会议室新增三分支：随组出发、先回消息（`jiReply`）、躲到沈曼身后（`escape`，灵魂腐蚀 +15）；长廊第三分支“先认债再赔偿”与签署承诺同写 `jiAmends`。

**核心修复——林微和解前置语义隔离**：
- 厨房来电改由专属 `linCall` 写入，不再依赖语义模糊的 `call`；Day3 厨房坦诚补 `frank` 标记。林微和解严格按设计文档 5.1 取 `home + protect + frank + linCall + paid`。
- 测试显式断言主线中 `call` 不存在、`linCall` 存在，防止 Day2 尾随旧标记复活。

**状态机（core/state.gd）**：
- 新增 Day5 语义判定：`ji_amends()`、`ji_escaped()`、`ji_replied()`、`film_saved()`、`tenth_seat_checked()`、`school_help()`、`lin_call()`、`mirrors_sealed()`、`day3_frank()`。
- Day5 死法 retry 显式化：14→shoot（蒙眼前）、15→cloth（取布前），与文档 7.3 一致。

**表现层（core/game.gd）**：
- `line_text()` 增加 saw / ji / class / wings / studio 条件文本：回消息的电锯声、赔偿后本名签收、长廊逃开的余响、未取证护女、林微接电话后的全家福、封镜后画室第六面镜。

| Day5 用例组 | 断言数 | 结果 |
|---|---|---|
| 主线（电锯/餐桌/长廊/护女/来电/封镜/跨日） | 11 | ✅ |
| 会议室三分支（含逃避腐蚀 +15） | 6 | ✅ |
| 纪绯长廊三分支 | 4 | ✅ |
| 死法 14/15 与 retry | 6 | ✅ |
| 成片进度门槛 2/4→3/4→4/4 | 4 | ✅ |
| 无证据护女（护女与平反解耦） | 3 | ✅ |
| linCall 语义隔离（Day2 call 不顶替） | 4 | ✅ |
| Day3 厨房坦诚前置 | 3 | ✅ |
| 语义判定初始态 / 腐蚀 / retry | 9 | ✅ |

**带画面验证**：会议室电锯与三选项、餐桌蒙眼镇定条（HUD DAY05 机能45，金色 20–80 区）、第十席波形对齐（0/1）、纪绯长廊、厨房来电、午夜封镜（计数 3/5）、画室碎镜均渲染正确，无乱码、无文本溢出、无控件重叠。

### Day 6 深化（第六轮）

对照设计文档 4.6 / 5.1 / 5.2 / 7.2 节，对 Day 6 做深，新增 `tests/day6_suite.gd`（46 项断言，全通过）：

**剧情（core/story.gd）**：
- 补全撤资通知、伊甸纯白套房与宝石丝巾、录音棚《诅咒主题曲》、两副耳机试听、黄昏街口传单风暴文本。
- `team` 三分支：独自去（死法26）、只带苏棠（`suOnly`，避开26但不算避嫌）、带上整个组（`group`）；`collar` 手镜反击写 `whiteCracked`；`record` 新增第三条小样分支；`flyer` 护住周小念照片写 `photo`。

**核心修复——沈曼和解前置补齐“带全组同行”**：
- `allies()` 中沈曼条件由 `discreet + passed` 改为 `shen_discreet() + shen_man_passed() + all_group()`，与设计文档 5.1 一致；仅带苏棠不再误判和解。

**状态机（core/state.gd）**：
- 新增 Day6 语义判定：`all_group()`、`su_only()`、`white_cracked()`、`master_done()`、`demo_taken()`、`photo_protected()`、`corruption_tier()`。
- 死法 retry 显式化：17→collar（项圈前）、26→team（撤资通知前）。

**表现层（core/game.gd）**：
- `team` / `collar` / `listen` / `flyer` 条件文本按同行、手镜反击、小样分支与护照片分流。
- 放弃母带改为**二次确认**（首次仅提示“作品将停在 3/4，再按一次确认”），状态机测试不受影响。
- 录音 QTE 提示补“错拍保留重试”；灵魂腐蚀每跨过一个 25 倍数，在下一安全区（listen/flyer/move/whisper）闪现一次【00】光标，层级记入 `meta.zeroTier` 跨周目保留。

| Day6 用例组 | 断言数 | 结果 |
|---|---|---|
| 主线（避嫌/项圈/母带/试听/传单/跨日） | 11 | ✅ |
| 死法 26 独自前往 | 3 | ✅ |
| 死法 17 戴项圈（双重解锁） | 4 | ✅ |
| 仅带苏棠的同行隔离 | 5 | ✅ |
| 放弃母带（进度3/4、腐蚀+10、双分支） | 9 | ✅ |
| 进度门槛 3/4→4/4 | 3 | ✅ |
| 语义初始态 / retry | 5 | ✅ |
| 腐蚀 25 层级 | 4 | ✅ |
| 传单护照片 | 2 | ✅ |

**带画面验证**：撤资三选项、白瑾手镜反击文本、录音棚二次确认横幅、四段波形对齐（0/4）、试听小样分支、【00】光标闪现、传单护照片均渲染正确，HUD DAY06 机能30，无乱码或文本溢出。

### Day 7 深化（第七轮）

对照设计文档 4.7 / 5.1 / 5.2 / 7.2 / 7.3 节，对 Day 7 做深，新增 `tests/day7_suite.gd`（49 项断言，全通过）：

**剧情（core/story.gd）**：
- 补全破旧旅馆 72 万欠条、卖房替灾与陈凯庆功宴撞红衣顾青岚、深夜陈凯来电、卧室门第十席、异化伊甸第十把椅子、原主残魂、深渊锁链终局文本。
- `debt` 三分支：灭口（死法18）、签字卖房还债（`paid`）、当众揭穿白瑾伪装再卖房（`exposed`，同样还清债务）；`gu` 坦承（`told`）/ 回避（`avoid`，腐蚀+20）。

**核心修复——林微和解前置改为债务语义判定**：
- `allies()` 中林微条件由裸 `"paid" in f` 改为 `debt_paid()`（`paid` 或 `exposed`），使"揭穿白瑾再卖房"分支也能正确达成林微和解，与设计文档 5.1 一致。

**状态机（core/state.gd）**：
- 新增 Day7 语义判定：`debt_paid()`、`bai_exposed()`、`gu_told()`、`call_avoided()`、`gu_resolved()`（护女+坦承）、`soul_crushed()`、`mirror_shattered()`、`mirror_survived()`。
- 严格按 5.2 重写 `to=="end"` 结局公式：先判破镜存活（已还债+n≥2+抹杀残魂+碎镜），再按 n 与心结分流——n=6+母带+心结解→30；林微在场+n≥4+母带→29；否则→28；人数不足或操作失败→27。
- 死法 retry 显式化：18→debt（旅馆决策前）、人数不足27→chair（第十席前）、QTE失败27→soul/rush 本段前、28/29/30→chair（终局前）。

**表现层（core/game.gd）**：
- `debt`/`move`/`gu`/`whisper` 条件文本按还债、揭穿白瑾、坦承/回避来电分流；`debt` 入场闪现"身体机能 15"。
- `voices()` 终局觉醒片段：周晚晴依还债结果登场、顾青岚仅心结解时转向白瑾、林微未和解时沈曼台词止于"你不是他"、人数不足显示"没有人能拉住另一条锁链"。

| Day7 用例组 | 断言数 | 结果 |
|---|---|---|
| 主线流转与破镜存活 | 12 | ✅ |
| 灭口与死法18（双重解锁+retry） | 4 | ✅ |
| 揭穿白瑾分支 | 2 | ✅ |
| 回避来电（腐蚀+20、失去真结局） | 4 | ✅ |
| 顾青岚心结双前提 | 3 | ✅ |
| 真结局心结门槛 | 4 | ✅ |
| n=4 边界（体面的退场） | 3 | ✅ |
| 人数不足27（retry回第十席） | 3 | ✅ |
| 破镜存活四前提 | 3 | ✅ |
| retry 落点 | 8 | ✅ |
| 腐蚀压缩灵魂对抗窗口（2.4→2.2→1.4秒） | 3 | ✅ |

**带画面验证**：旅馆还债三选项、出租屋来电、出租屋陈凯庆功宴反噬文本、终局觉醒 voices（沈曼片段）、灵魂对抗 QTE（反向箭头+1/3+倒计时）、冲刺碎镜 QTE（第二段目标+闪避提示+倒计时）、破镜重生结局页均渲染正确，HUD DAY07 机能15，无乱码、无文本溢出、无标点落行首。

## 四、未验证项

1. **全 27 死法的带画面 QTE 实操**：状态机级已 100% 覆盖，机制映射与 retry 落点已静态核对；14（餐桌镇定条）、15（封镜计数）、Day6 四段波形对齐已截图确认静态画面，但 02/08/14/15/19/27 等 QTE 的**逐帧手感与真人时序**未验证（headless 无法模拟实时输入）。
2. **连续七天完整通关的真人操作**：自动化已验证 Day1 全流程 + 状态机覆盖 Day1-7 全部路线，但未做"真人连续玩七天"的端到端手测。
3. **音效**：sound.gd 为程序化合成音效，headless 无法播放验证，需真人佩戴耳机核对（心跳、脚步声、死亡音效）。

## 五、启动方式

```bash
# 开发模式（源码运行）
F:/AI/Godot/Godot_v4.8-stable_win64_console.exe --path F:/个人资料/恐怖恋爱游戏/deadly-dates

# 完整回归测试
F:/AI/Godot/Godot_v4.8-stable_win64_console.exe --headless --path . --script tests/suite.gd
F:/AI/Godot/Godot_v4.8-stable_win64_console.exe --headless --path . --script tests/save_suite.gd
F:/AI/Godot/Godot_v4.8-stable_win64_console.exe --headless --path . --script tests/day2_suite.gd
F:/AI/Godot/Godot_v4.8-stable_win64_console.exe --headless --path . --script tests/day3_suite.gd
F:/AI/Godot/Godot_v4.8-stable_win64_console.exe --headless --path . --script tests/day4_suite.gd
F:/AI/Godot/Godot_v4.8-stable_win64_console.exe --headless --path . --script tests/day5_suite.gd
F:/AI/Godot/Godot_v4.8-stable_win64_console.exe --headless --path . --script tests/day6_suite.gd
F:/AI/Godot/Godot_v4.8-stable_win64_console.exe --headless --path . --script tests/day7_suite.gd

# 核心自检
F:/AI/Godot/Godot_v4.8-stable_win64_console.exe --headless --path . -- --check-dd

# 发行版
dist/DeadlyDates.exe
```

## 六、操作说明

- A/D 或方向键：左右移动；Shift：快走；长按 E：调查/确认；W/回车：进入互动；P：手机；Esc：暂停/返回
- 屏息：按住空格或鼠标左键；躲车：←/A；拍门：连按 E；蒙眼：按住空格下降、松开上升；封镜：走到反光面长按 E；录音：A/D 对齐波形 + E 锁定
- 手机密码：0414（输错两次可回看门缝；解锁后按 E/回车可直接填入）
- 手机界面：↑↓/←→ 切换账号，W/S 或鼠标滚轮翻阅长聊天记录，E 返回
