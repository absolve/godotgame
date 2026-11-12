# Mario New (Godot 4) 开发计划

## 项目概述

基于旧项目 mario1 (Godot 3) 重新实现的 SMB 游戏，使用 Godot 4 引擎。本计划详细规划了迁移和开发的各个阶段、功能模块及技术决策。

## 当前实现进度

- 关卡与图块：旧版 JSON 解析、`static/brick/box/pipe/collision` 图块（砖块可顶碎、箱子可顶出内容物）、
  旗杆（滑杆→走开→时间分结算）、相机跟随与回退限制。
- 马里奥：站立/行走/跳跃/下落/蹲下 + 旗杆两段表演状态 + `DeadJump` 死亡跳跃；
  掉坑/时间到死亡、大→小受伤与 300ms 无敌闪烁已接；双键位（P1/P2）与手柄映射；
  形态碰撞体已按 DESIGN §2.3 恢复为 22×32 / 22×60 / 22×30 三型即时切换，
  大图帧集 `sprite/mario_big_frames.tres`（素材取自 mario1）已接入；变身动画状态仍未做。
- 物品：蘑菇 / 1UP / 火花 / 星星 / 金币（出箱升起、金币弹出）——外观为 Polygon2D 占位；
  星星无敌（12s 配色闪烁 + 触敌反杀 + BGM 切换）与火球发射/反弹/击杀已实现。
- 敌人：`Enemy` 基类（走地、撞墙转向、被踩压扁、翻转坠落）+ `Goomba`、`Koopa` 场景，
  按相机范围动态生成/出屏回收；踩敌反弹 240、`combo` 连击按 `SCORE_LIST` 递进加分、侧碰走受伤；
  Koopa 壳链路完整（踩成壳 → 踢出滑行 330 → 滑行壳连杀按 `KOOPA_SCORE` 计分 → 再踩停下 → 10s 复活），
  接触反应已下放给敌人（`onStompedByMario` / `onTouchedByMario`）；敌人间相撞转向未实现（DESIGN §9 第 3 条）。
- 渲染：`shader/palette_swap.gdshader` 4 槽调色板置换，火花花拾取已切到火焰配色。
- 系统：`Game`（分数/金币/生命/关卡信号）、`Settings`（按键、窗口、音量存档）；
  HUD 已接线（分数、金币、TIME、LIVES、WORLD），倒计时取 JSON `time` 起算；
  欢迎菜单可方向键选择 + 确认键进关（1 人游戏）；掉命→重生、游戏结束→回欢迎的流转通道已通。
- 关底：`castleFlag` 生成城堡并升旗、按剩余时间个位放烟花、镜头移到城堡后弹通关结算画面；
  `bg` 装饰图块已接（89 帧图集，1-1 用 23 种共 239 个）。
- 尚未实现：变身动画状态、敌人间相撞转向、物品/敌人正式素材、接 1-2（MS-8）。

---

## 一、旧项目功能模块分析

### 1.1 核心系统

| 模块 | 文件 | 功能描述 |
|------|------|----------|
| 游戏状态管理 | `game.gd` | 全局游戏数据（分数、金币、生命）、信号系统、配置管理 |
| 常量定义 | `constants.gd` | 游戏状态、实体类型、物理参数、图块属性定义 |
| 自定义碰撞检测 | `mapNew.gd` | Rect2 相交检测、左右上下碰撞处理 |

### 1.2 玩家系统 (Mario)

| 状态 | 说明 |
|------|------|
| stand/walk | 站立/行走 |
| jump/fall | 跳跃/下落 |
| crouch | 蹲下（大马里奥） |
| poleSliding | 旗杆滑动 |
| walkingToCastle | 走向城堡 |
| small2big/big2small | 大小变化 |
| big2fire | 获得火力 |
| grabVine/autoGrabVine | 爬藤蔓 |
| swim | 水下游泳 |
| onBoard | 跳板弹跳 |
| pipeIn/pipeOut | 进出水管 |

### 1.3 地图系统

- **关卡数据**：JSON 格式存储，包含地图尺寸、背景类型、音乐、马里奥位置、图块数据
- **图块类型**：brick（砖块）、box（箱子）、pipe（水管）、bg（背景）、collision（碰撞体）
- **动态加载**：敌人和特殊对象根据摄像机位置动态生成
- **迷宫系统**：可扩展的迷宫区域，支持分段加载

### 1.4 敌人系统

| 敌人类型 | 特性 |
|----------|------|
| Goomba | 基础敌人，左右行走 |
| Koopa | 壳状态、滑行、复活 |
| Plant | 水管中弹出 |
| Beetle | 甲壳虫敌人 |
| Bloober | 乌贼，水下敌人 |
| Lakitu | 天上云朵，扔 Spiny |
| HammerBro | 投掷锤子 |
| Bowser | 关底 Boss |
| CheapCheap | 飞鸟 |
| Podoboo | 火焰喷射 |
| BulletBill | 炮弹 |
| FlyingFish | 飞鱼 |

### 1.5 物品系统

| 物品 | 效果 |
|------|------|
| Mushroom | 变大 |
| Fireflower | 获得火力 |
| Star | 无敌 |
| Mushroom1up | 加一条命 |
| Coin | 加金币 |
| BigCoin | 大金币 |

### 1.6 UI系统

- 分数显示 (`score.tscn`)
- 时间倒计时 (`title.tscn`)
- 生命/金币显示
- 欢迎界面与四玩家信息栏布局已在 Godot 4 中建立；菜单已可进关，信息栏已接 `Game` 信号（MS-1）
- 暂停菜单 (`pauseLayer.tscn`)
- 设置界面 (`setting.tscn`, `mainSetting.tscn`)

### 1.7 音效系统

- BGM：overworld、underground、castle、star 等
- SFX：跳跃、金币、踩敌人、砖块撞击等

---

## 二、Godot 3 → Godot 4 迁移注意事项

### 2.1 API 变更

| Godot 3 | Godot 4 |
|----------|----------|
| `KinematicBody2D` | `CharacterBody2D` |
| `move_and_slide()` | `move_and_slide()` (参数变化) |
| `set_process_input()` | 直接重写 `_input()` |
| `set_physics_process()` | 直接重写 `_physics_process()` |
| `yield()` | `await` |
| `File` | `FileAccess` |
| `OS.get_system_time_msecs()` | `Time.get_ticks_msec()` |
| `ConfigFile` | `ConfigFile` (API 基本不变) |
| `VisualServer.set_default_clear_color()` | `RenderingServer.set_default_clear_color()` |
| `InputEventKey.scancode` | `InputEventKey.keycode` |

### 2.2 输入系统

- 输入映射配置方式变化，需重新配置 `project.godot` 中的 `[input]` 部分
- `InputMap` API 基本保持一致

### 2.3 动画系统

- AnimationPlayer 使用方式基本不变
- 动画信号 `animation_finished`、`frame_changed` 保持一致

### 2.4 碰撞系统架构决策

**方案 A：保留自定义 Rect2 碰撞系统**

- 优势：与原项目行为完全一致，物理响应精确可控
- 实施：复用 mapNew.gd 的碰撞检测逻辑，适配 Godot 4 API
- 劣势：mapNew.gd 2116 行手写碰撞维护成本高

**方案 B：使用 Godot 4 内置物理引擎（已采用）**

- 优势：利用引擎原生特性，物理阻挡与交互检测分离，维护成本低
- 风险：需要重新调整碰撞体和物理参数，行为可能不一致

**决策（2026-11-11 更新）**：采用**方案 B**，使用引擎内置物理系统。
主角 = `CharacterBody2D` 基本形状（与静态物体碰撞）+ 两个 `Area2D`
（身体区域检测活动物体交互、大形态头顶区域检测顶块）。
详细设计见 [DESIGN.md](DESIGN.md) §2，物理参数以旧版常量为准（DESIGN.md §4）。

---

## 三、开发阶段规划

### Phase 1: 基础框架搭建

**目标**：创建项目结构，配置基础设置，建立核心基础设施

| 任务 | 描述 | 优先级 |
|------|------|--------|
| P1-01 | 创建 Godot 4 项目配置 (`project.godot`) | 高 |
| P1-02 | 设置输入映射（方向键、跳跃、动作） | 高 |
| P1-03 | 创建 Autoload 脚本：Game、Constants、SoundsUtil | 高 |
| P1-04 | 配置渲染设置（像素完美、拉伸模式） | 中 |
| P1-05 | 复制资源文件（图标、音效、字体） | 中 |

### Phase 2: 核心基础类

**目标**：实现游戏的基础类和工具类

| 任务 | 描述 | 优先级 |
|------|------|--------|
| P2-01 | 实现 `object.gd` 基类（CharacterBody2D，类型/状态/方向） | 高 |
| P2-02 | 实现 `Constants.gd` 常量定义 | 高 |
| P2-03 | 实现 `Game.gd` 全局状态管理 | 高 |
| P2-04 | 实现 `SoundsUtil.gd` 音效管理 | 中 |

### Phase 3: 地图系统

**目标**：实现地图加载、渲染和碰撞检测

| 任务 | 描述 | 优先级 |
|------|------|--------|
| P3-01 | [x] 实现地图数据解析（JSON 加载，未支持类型跳过） | 高 |
| P3-02 | [x] 配置静态图块物理层与碰撞体（DESIGN.md §2.7） | 高 |
| P3-03 | [x] 实现 brick、box、pipe、collision 基础图块 | 高 |
| P3-04 | [x] 实现单向跟随相机与回退限制 | 高 |
| P3-05 | 实现动态敌人生成 | 中 |
| P3-06 | 实现迷宫系统 | 低 |

### Phase 4: 玩家系统 (Mario)

**目标**：实现马里奥的完整控制逻辑和状态机

| 任务 | 描述 | 优先级 |
|------|------|--------|
| P4-01 | [x] 实现基本移动（站立、行走、跑动、跳跃、下落） | 高 |
| P4-02 | [x] 实现大小变化（small2big、big2small） | 高 |
| P4-03 | [x] 实现火力状态（big2fire、发射火球） | 高 |
| P4-04 | [x] 实现无敌状态 | 中 |
| P4-05 | [x] 实现蹲下动作 | 中 |
| P4-06 | 实现水下游泳 | 中 |
| P4-07 | 实现爬藤蔓 | 低 |
| P4-08 | 实现跳板弹跳 | 低 |
| P4-09 | 实现旗杆滑动和城堡入场 | 低 |
| P4-10 | 实现进出水管 | 低 |

### Phase 5: 敌人系统

**目标**：实现各类敌人的 AI 行为

| 任务 | 描述 | 优先级 |
|------|------|--------|
| P5-01 | [x] 实现基础敌人基类 (`Enemy.gd`) | 高 |
| P5-02 | [x] 实现 Goomba | 高 |
| P5-03 | [x] 实现 Koopa（含壳状态、滑行、复活） | 高 |
| P5-04 | 实现 Plant（水管植物） | 中 |
| P5-05 | 实现 Beetle | 中 |
| P5-06 | 实现 Bloober（水下） | 中 |
| P5-07 | 实现 Lakitu 和 Spiny | 低 |
| P5-08 | 实现 HammerBro | 低 |
| P5-09 | 实现 Bowser（关底 Boss） | 低 |
| P5-10 | 实现其他敌人（CheapCheap、Podoboo、BulletBill） | 低 |

### Phase 6: 物品系统

**目标**：实现各类物品及其效果

| 任务 | 描述 | 优先级 |
|------|------|--------|
| P6-01 | [x] 实现物品基类 | 高 |
| P6-02 | [x] 实现蘑菇（变大） | 高 |
| P6-03 | 实现火焰花 | 高 |
| P6-04 | 实现星星（无敌） | 高 |
| P6-05 | [x] 实现 1UP 蘑菇 | 中 |
| P6-06 | 实现金币和大金币 | 中 |
| P6-07 | [x] 实现箱子内容生成 | 高 |

### Phase 7: UI 和游戏流程

**目标**：实现游戏界面和流程控制

| 任务 | 描述 | 优先级 |
|------|------|--------|
| P7-01 | [x] 实现分数显示 | 高 |
| P7-02 | [x] 实现时间倒计时 | 高 |
| P7-03 | [x] 实现生命和金币显示 | 高 |
| P7-04 | 实现暂停菜单 | 中 |
| P7-05 | 实现设置界面 | 中 |
| P7-06 | [x] 实现关卡切换流程（通关结算已接，跨关卡切换留 MS-8） | 高 |
| P7-07 | [x] 实现游戏结束/通关画面 | 中 |

### Phase 8: 测试和优化

**目标**：测试各功能模块，修复 Bug，优化性能

| 任务 | 描述 | 优先级 |
|------|------|--------|
| P8-01 | [x] 新建测试关卡，验证基础移动和地形碰撞 | 高 |
| P8-02 | 测试敌人行为 | 高 |
| P8-03 | 测试物品效果 | 高 |
| P8-04 | 测试关卡切换 | 中 |
| P8-05 | 性能优化（对象池、渲染优化） | 中 |
| P8-06 | 音效测试和调整 | 低 |

---

## 四、目录结构规划

`script/` 与 `scene/` 按类别一一对应，共用基类留在根部（详见 [DESIGN.md](DESIGN.md) §7）：

```
mario-new/
├── project.godot              # 项目配置
├── DEVELOPMENT_PLAN.md        # 开发计划（本文档）
├── DESIGN.md                  # 开发设计文档（碰撞/主角技术方案）
├── CODE_STYLE.md              # 编码规范
├── icon.svg                   # 图标
├── autoload/                  # 全局单例
│   ├── game.gd                # Game：全局游戏状态
│   └── game_type.gd           # GameType：类型枚举与常量
├── font/                      # 字体资源
├── sprite/                    # 精灵资源
├── sound/                     # 音效资源
├── theme/                     # 主题资源
├── level/                     # 关卡数据（沿用旧版 JSON 格式）
│   ├── 1-1.json
│   ├── 1-2.json
│   └── ...
├── scene/                     # 场景文件（与 script/ 同名对应）
│   ├── object.tscn            # 动态对象基类（CharacterBody2D）
│   ├── static.tscn            # 静态对象基类（StaticBody2D）
│   ├── player/                # mario.tscn
│   ├── enemy/                 # goomba / koopa / plant / ...
│   ├── item/                  # mushroom / fireflower / star / coin / ...
│   ├── map/                   # map / brick / box / pipe / bg / ...
│   ├── fx/                    # brickPiece / firework / bubble / ...
│   └── ui/                    # welcome / score / pause_layer / ...
└── script/                    # 脚本文件（与 scene/ 同名对应）
    ├── object.gd              # 动态对象基类
    ├── player/                # mario.gd
    ├── enemy/                 # enemy.gd 基类 + 各敌人
    ├── item/                  # item.gd 基类 + 各物品
    ├── map/                   # map.gd / brick.gd / box.gd / ...
    ├── fx/
    └── ui/                    # welcome.gd / ...
```

---

## 五、关键技术实现要点

### 5.1 碰撞检测系统

采用 Godot 4 内置物理引擎（方案 B），**物理阻挡与交互检测分离**：

1. 静态地形（地面/墙/水管/砖块/箱子）用 `StaticBody2D`，layer = terrain
2. 主角/敌人/物品用 `CharacterBody2D` + `move_and_slide()` 解算物理阻挡
3. 主角三个碰撞体（详见 [DESIGN.md](DESIGN.md) §2.2）：
   - `bodyShape`：基本形状，与静态地形碰撞（小 22×32 / 大 22×60 / 蹲 22×30）
   - `bodyArea`：Area2D，检测敌人/物品/投射物 → 踩敌/受伤/拾取
   - `headArea`：Area2D，大形态头顶顶块检测 → 砖块破碎/箱子顶撞
4. 顶块保留旧版边缘修正规则（水平重叠 <3px 时推出而非顶撞，旧 mario1.gd:1180-1207）
5. 物理层规划见 DESIGN.md §2.7（terrain/player/enemy/item/projectile/playerArea/bumpable）

### 5.2 状态机模式

采用**节点式状态机**管理马里奥和敌人的行为（复用 boxHead-remake 的现成框架，
`script/fsm/state.gd` + `state_machine.gd`，详见 [DESIGN.md](DESIGN.md) §3.1）：

- 每个状态是 StateMachine 下的一个 Node，脚本 `extends State`
- 状态实现 `enter()` / `exit()` / `physicsUpdate()`，每帧更新由机器转发
- 状态切换调用 `transitionTo(&"状态名", msg)`，由 StateMachine 统一执行
- 宿主只保留共享能力，状态通过 `actor` 访问宿主

### 5.3 动态资源加载

- 图块图标在游戏启动时通过 `Constants.loadIcon()` 动态加载
- 关卡数据通过 JSON 文件异步加载
- 敌人和特殊对象根据摄像机位置动态生成和销毁

### 5.4 对象池优化

为频繁创建和销毁的对象（如火焰球、气泡、砖块碎片）实现对象池，减少内存分配开销。

---

## 六、开发建议

1. **从简单到复杂**：先实现基础移动和碰撞，再逐步添加复杂功能
2. **测试驱动**：每个模块完成后立即测试，确保行为符合预期
3. **保持一致性**：尽量保持与原项目相同的物理参数和游戏手感
4. **代码复用**：对于逻辑相同的部分，提取基类或工具函数
5. **文档注释**：关键逻辑添加必要注释，便于后续维护

---

## 七、里程碑

**当前里程碑目标：1-1 可玩**——从欢迎界面进入关卡，跑到旗杆、正常死亡与重生、全程有 HUD 与音效。

### 7.1 已达成基线（原 M1、M2 及部分内容）

| 状态 | 内容 |
| --- | --- |
| 已完成 | 工程框架、Autoload、节点式状态机、关卡 JSON 解析、地形碰撞与相机限制、移动/跳跃/跑动手感 |
| 已完成 | 砖块/箱子顶撞（含碎砖与出道具）、物品五类与出箱升起、旗杆全流程、调色板着色器、双玩家键位 + 手柄 |
| 已完成 | MS-1 游戏循环骨架：关卡倒计时、HUD 全量接线、欢迎菜单进关、掉命→重生/游戏结束流转 |
| 已完成 | MS-2 死亡与受伤：`DeadJump` 状态、掉坑与时间到触发、大→小 + 300ms 无敌闪烁、命尽回欢迎 |
| 已完成 | MS-3 敌人与踩敌：`Enemy` + Goomba、相机范围生成/回收、踩敌反弹与连击计分、侧碰受伤 |
| 已完成 | MS-4 大形态：三型碰撞体即时切换与脚底补偿、大图帧集与蹲下帧、`Crouch` 状态与起身空间检测、headArea 移除 |
| 已完成 | MS-5 Koopa 与壳：四状态壳链路、滑行击杀与 `KOOPA_SCORE` 连杀、翻转坠落、10s 复活 |
| 已完成 | MS-6 星星无敌与火球：12s 无敌 + 四配色闪烁 + 触敌反杀、火球发射/反弹/击杀、`SoundUtil` 与 21 个音频素材、低时间加速 BGM |
| 已完成 | MS-7 关底收尾：城堡与 bg 装饰、镜头移交、升旗、按个位数放烟花、通关结算画面与回欢迎 |

### 7.2 里程碑明细（MS-1 ~ MS-7 均已完成，保留作为范围与验收记录）

| ID | 里程碑 | 范围 | 验收标准 | 主要涉及文件 | 预估 | 依赖 |
| --- | --- | --- | --- | --- | --- | --- |
| MS-1 | 游戏循环骨架 | `Game` 计时与生命闭环、HUD 接线、welcome 开局 | 进入 1-1 后时间从 400 递减；分数/金币/生命实时显示；任意键从欢迎界面进入关卡 | `autoload/game.gd`、`script/ui/title.gd`、`script/ui/welcome.gd`、`script/map/level_map.gd` | 0.5–1 天 | 无 |
| MS-2 | 死亡与受伤 | `Dead` 状态、掉坑判定、大→小、受伤无敌帧（旧版 300ms） | 跳坑死亡 → 扣命 → 重生；大形态受伤变小并闪烁；命尽进 GameOver | `script/player/mario_states/mario_dead.gd`、`script/player/mario.gd` | 0.5–1 天 | MS-1 |
| MS-3 | 敌人基类 + Goomba | `Enemy` 基类（走地/撞墙转向/被踩/被杀）、Goomba 场景、按相机范围动态生成、踩敌反弹与连击计分 | 1-1 的 16 只 Goomba 全部可踩可杀，踩后反弹 `-240`、连击按 `SCORE_LIST` 加分；侧碰触发受伤 | `script/enemy/enemy.gd`、`script/enemy/goomba.gd`、`scene/enemy/goomba.tscn`、`script/map/level_map.gd`、`script/player/mario.gd` | 1–2 天 | MS-2 |
| MS-4 | 大形态身体与素材 | `mario_big_frames` 素材、`bodyShape` 三型切换（22×32 / 22×60 / 22×30）、脚底不变补偿、`Crouch` 状态 | 变大后显示大马里奥；1 格高通道挡住大形态；蹲姿（30 高）可滑进同一通道；头顶无空间时不起身 | `sprite/mario_big_frames.tres`、`script/player/mario.gd`、`script/player/mario_states/mario_crouch.gd`、`scene/player/mario.tscn` | 1 天 | MS-2 |
| MS-5 | Koopa 与壳 | 壳状态机（被踩→壳→踢→滑行）、滑行撞敌连杀计分 | 1-1 那只 Koopa 行为完整：踩成壳、踢出、滑行杀敌得分、静止壳再次受伤 | `script/enemy/koopa.gd`、`scene/enemy/koopa.tscn`、`script/enemy/enemy.gd` | 1 天 | MS-3 |
| MS-6 | 星星/火焰效果 + 音效 | 无敌计时与击杀表现（翻转坠落）、火球发射与反弹、`SoundUtil` autoload 与音效表 | 吃星 12s 无敌且触敌即杀、BGM 切 star 并在结束切回；火焰形态可发火球杀敌（冷却 0.2s、同屏 2 发）；顶砖/碎砖/吃道具/金币/跳跃/踩敌/死亡/踢壳/旗杆/游戏结束均有音效，剩余 ≤100s 切加速版 BGM | `script/player/mario_states/`、`script/fx/fireball.gd`、`autoload/sound_util.gd`、`sound/` | 1 天 | MS-3、MS-4 |
| MS-7 | 关底收尾 | `castleFlag`/`bg` 装饰图块、旗杆后走进城堡、通关结算画面 | 完整一遍 1-1：起→跳→顶砖→吃蘑菇→踩敌→旗杆→时间分→城堡降旗→结算画面显示总分与金币→可重开 | `script/map/static_tile.gd`、`script/map/level_map.gd`、`script/ui/`、`scene/ui/` | 1 天 | MS-1 ~ MS-6 |
| MS-8 | 扩展项（未开始） | 接 1-2 与多关卡进度存档、变身动画状态（Small2Big/Big2Small/Big2Fire）、敌人间相撞转向、物品与敌人正式素材替换 | 1-1 通关后可进 1-2；变身有动画且期间不穿模；栗子怪相遇会转向 | `script/map/level_map.gd`、`script/player/mario_states/`、`sprite/` | 3~5 天 | MS-7 |

**合计**：5.5–7 天。**进度**：MS-1 ~ MS-7 全部完成（2026-11-11），**1-1 可玩里程碑达成**；
后续 MS-8 起为扩展项（接 1-2、变身动画、敌人间相撞转向、物品/敌人正式素材）。

### 7.3 范围假设与验证口径

- **敌人范围**按推荐取 Goomba + Koopa（1-1 实际出现 16 + 1）；Plant/BulletBill 等留到 1-1 之后。
- **过关之后**已按推荐做"通关结算画面"（MS-7）；接 1-2 与多关卡存档列为 MS-8。
- 每个里程碑收尾统一跑
  `F:/Godot_v4.7.2-stable_win64_console.exe --headless --editor --path . --quit`
  确认无 `Parse Error` / `Failed to load`，并用临时 `--script` 测试脚本做行为断言后删除。
- 数值改动（受伤无敌帧、无敌时长、火球参数等）落地时回写 DESIGN.md §4 参数表。
- 原 M1–M6 的粗粒度排期保留在 §三 各 Phase 作为功能清单索引，本表为执行顺序的唯一依据。

---

## 八、风险评估

| 风险 | 影响 | 应对策略 |
|------|------|----------|
| 引擎物理手感与旧版不一致 | 高 | 以 DESIGN.md §4 参数表为起点，逐项对照旧版验证（DESIGN.md §9 待验证清单） |
| 物理参数需要重新调整 | 中 | 复用原项目参数，微调优化并回写 DESIGN.md |
| 音效系统 API 变化 | 低 | 使用 Godot 4 的 AudioStreamPlayer |
| 关卡数据格式兼容性 | 低 | 原 JSON 格式可直接使用 |

---

## 九、参考资料

- [DESIGN.md](DESIGN.md) — 开发设计文档（碰撞系统、主角设计、物理参数）
- [CODE_STYLE.md](CODE_STYLE.md) — 编码规范
- [Godot 4 官方文档](https://docs.godotengine.org/en/stable/)
- [Godot 3 → 4 迁移指南](https://docs.godotengine.org/en/stable/tutorials/migration/migration_3_to_4.html)
- 旧项目代码：`f:\godotgame\mario1\`
- 编码规范底稿：`F:\boxHead-remake\code_design.md`