# Mario New 开发设计文档（Design）

> 本文档记录 **Godot 4 重制版的技术设计**，以主角与碰撞系统为核心。
> 阶段排期、里程碑见 [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md)；编码风格见 [CODE_STYLE.md](CODE_STYLE.md)。
> 数值与规则的依据是旧项目 `F:\godotgame\mario1`（Godot 3）源码，文中以 `旧文件:行号` 标注出处。

| 项目 | 内容 |
| --- | --- |
| 适用项目 | mario-new（Godot 4.7，GDScript，GL Compatibility，640×480） |
| 文档版本 | v1.0 |
| 更新日期 | 2026-11-11 |
| 旧版参照 | `F:\godotgame\mario1`（Godot 3，自定义 Rect2 碰撞） |
| 规范参照 | `F:\boxHead-remake\code_design.md`（编码规范底稿） |

---

## 目录

- [1. 重制目标与关键决策](#1-重制目标与关键决策)
- [2. 碰撞系统设计（核心）](#2-碰撞系统设计核心)
- [3. 主角设计](#3-主角设计)
- [4. 物理参数表](#4-物理参数表)
- [5. 地图与图块](#5-地图与图块)
- [6. 敌人与物品](#6-敌人与物品)
- [7. 目录结构](#7-目录结构)
- [8. 旧版 → 新版对照](#8-旧版--新版对照)
- [9. 待验证问题](#9-待验证问题)

---

## 1. 重制目标与关键决策

### 1.1 目标

- 用 Godot 4 重制旧版 mario1（SMB 1 代），**保持原版手感与玩法规则**。
- 关卡 JSON 数据格式**沿用旧版**，不做格式迁移（`mario1/levels/*.json`）。
- 物理数值（重力、速度、加速度）**直接复用旧版常量**，单位 px/s、px/s²，与 Godot 4 一致。

### 1.2 关键决策记录

| # | 决策 | 说明 | 日期 |
| --- | --- | --- | --- |
| D1 | **碰撞改用引擎内置物理**（方案 B） | 推翻 DEVELOPMENT_PLAN §2.4 原先的方案 A（自定义 Rect2）。主角用 `CharacterBody2D` + 两个 `Area2D`，静态地形用 `StaticBody2D`。详见 §2 | 2026-11-11 |
| D2 | 图块尺寸 32px，屏高 15 块 | 沿用旧版 `mapNew.gd:6` `blockSize=32`、`mapNew.gd:8` `heightNun=15`；视口 640×480 = 20×15 块 | 2026-11-11 |
| D3 | 主角节点原点 = 身体中心 | 沿用旧版 `object.gd` 的 rect 语义（rect 偏移 = -size/2，position 即中心）；形态切换时移动 position 保持**脚底世界坐标不变** | 2026-11-11 |
| D4 | 可交互图块用独立场景 | 砖块/箱子/水管等需要单独行为（顶撞、破碎、进出），继承 `static.tscn`；纯地形后续可合批 TileMapLayer 优化（§5.3） | 2026-11-11 |
| D5 | 命名与代码风格沿用 boxHead 规范 | camelCase 变量/函数、显式类型、脚本顺序约定等，见 CODE_STYLE.md；与旧版 mario1 的 camelCase 习惯一致，移植代码改动小 | 2026-11-11 |
| D6 | **状态机复用 boxHead 的节点式 FSM** | `script/fsm/state.gd` + `state_machine.gd` 已从 `F:\boxHead-remake` 移植；主角/敌人行为拆到 StateMachine 下的状态节点，不写枚举分发长链（§3.1） | 2026-11-11 |

> **D1 的理由**：旧版自定义 Rect2 碰撞（`mapNew.gd` 2116 行）维护成本高；
> 引擎物理免费提供斜面/滑动/碰撞法线等信息，Area2D 天然适合"交互检测"。
> 代价是手感需要重新调校——以 §4 参数表为起点，对照旧版逐项验证。

---

## 2. 碰撞系统设计（核心）

### 2.1 总体方案

**物理阻挡与交互检测分离**：

- **物理阻挡**（谁也不能穿过谁）：`CharacterBody2D.move_and_slide()` + `StaticBody2D`，由引擎解算。
- **交互检测**（踩敌、受伤、吃物品、顶砖块）：`Area2D` 重叠信号，只产生事件、不产生物理阻挡。

这样"马里奥撞到敌人"不会像撞墙一样被弹开，而是走踩敌/受伤判定——与 SMB 原作行为一致。

### 2.2 主角碰撞结构（两个碰撞体）

```text
mario (CharacterBody2D, script/player/mario.gd)
├── shape (CollisionShape2D)          # ① bodyShape：与静态地形物理碰撞
├── body_area (Area2D)                # ② bodyArea：与活动物体交互检测
│   └── body_shape (CollisionShape2D)
├── ani (AnimatedSprite2D)            # 动画（小/大两套帧集 + 调色板材质）
├── StateMachine (Node, fsm/state_machine.gd)   # 节点式状态机（§3.1）
│   ├─ Stand / Walk / Jump / Fall / Crouch / DeadJump / FlagSlide / FlagWalk（extends State）
└── ...（音效节点等）
```

| 碰撞体 | 职责 | 碰撞层 (layer) | 扫描掩码 (mask) | 形态 |
| --- | --- | --- | --- | --- |
| **bodyShape**（节点名 `shape`） | 与静态地形（地面/墙/水管/砖块/箱子）物理碰撞，`move_and_slide()` 解算 | player (2) | terrain (1) | 小/大/蹲下 三型切换 |
| **bodyArea**（节点名 `body_area`） | 检测敌人、物品 → 踩敌/受伤/拾取判定 | player (2) | enemy (4) \| item (8) = 12 | 与 bodyShape 共用同一 shape 资源 |

> **与最初设计的两处偏差（MS-4 定稿）**
> 1. **headArea 已删除**：顶块改为在上升段用 `get_slide_collision()` 定位具体图块
>    （法线朝下即撞顶，见 §2.5），Area 方案既晚一帧又与物理阻挡重复。
> 2. **bodyArea 直接用 layer=player(2)、mask=12**，没有单独占 playerArea(32)：
>    它只负责"报告接触"，不需要被别的对象扫描；将来若需要敌人反向检测玩家区域，再拆独立层（§9）。

### 2.3 碰撞形状尺寸（沿用旧版 rect）

旧版 `mario1.gd:458-465` 的三个 rect（position 为中心，偏移 = -size/2）：

| 形态 | 旧版 Rect2 | 新版 RectangleShape2D | 备注 |
| --- | --- | --- | --- |
| 小 (small) | `(-11, -16, 22, 32)` | 22 × 32 | 初始形态 |
| 大 (big) | `(-11, -30, 22, 60)` | 22 × 60 | 吃蘑菇后 |
| 蹲下 (crouch) | `(-11, -15, 22, 30)` | 22 × 30 | 仅大形态可蹲 |

- bodyShape 的 `CollisionShape2D` 节点位置固定 `(0, 0)`，形状居中，切换时只换 shape 引用
  （`shapeSmall/shapeBig/shapeCrouch` 三个子资源在 Inspector 里赋给 `Mario` 的导出变量）。
- bodyArea 与 bodyShape **共用同一 shape 资源**（只读引用，不改尺寸），因此多玩家实例安全。
- 帧集：`sprite/mario_small.png`（14 帧 32×32）与 `sprite/mario_big.png`（19 帧 32×64，取自旧项目 mario1），
  两表同列对齐：walk=0/1/2、jump·fall=4、crouch=5、stand=6，
  即 `mario_small_frames.tres` / `mario_big_frames.tres` 用相同 x 偏移、不同 region 高度。
- headArea 形状：**22 × 6**，节点位置 `(0, -27)`（覆盖大形态头顶 -30 ~ -24 的 6px）。
  宽度与身体一致，边缘修正交给代码（§2.5 的 <3px 规则）。

### 2.4 形态切换时的碰撞体调整

原则：**脚底世界坐标不变**。实现为通用式（`Mario.applyForm()`），不再手写每档补偿值：

```text
position.y += (旧形状高度 - 新形状高度) / 2
```

| 切换 | 形状变化 | position.y 补偿 | ani.position.y（帧底缘对齐） |
| --- | --- | --- | --- |
| small → big | 22×32 → 22×60 | **-14** | -2（帧高 64） |
| big → small | 22×60 → 22×32 | **+14** | 0（帧高 32） |
| big → crouch | 22×60 → 22×30 | **+15** | -17 |
| crouch → big | 22×30 → 22×60 | **-15** | -2 |

- 三型形状资源（`shapeSmall/shapeBig/shapeCrouch`）与两套帧集（`framesSmall/framesBig`）
  都在 `mario.tscn` 的 Inspector 里赋值，代码只切换引用、不改尺寸，
  因此多实例共享同一 shape 资源也是安全的（MS-4 起去掉了原来的 `duplicate()` 兜底）。
- `ani.position.y = (形状高度 - 帧高度) / 2`：素材底缘正好落在碰撞体底缘上，
  旧版靠 `_on_ani_frame_changed` 跳 -15/0/20 的动画偏移在新版不再影响 `position`。
- 蹲姿受伤退回小形态时，`hurt()` 会显式离开 `Crouch` 状态，避免小形态卡在蹲姿。
- 变身动画状态（Small2Big/Big2Small）与"变身期间暂停物理"仍待后续（当前为瞬时切换）。

### 2.5 顶块判定流程（slide 碰撞 + 边缘修正）

旧版 `ceilcollide()`（`mario1.gd:1180-1207`）的规则，新版实现为一条通路（大小形态共用）：

1. **触发**：`Mario.updateAirMovement()` 在 `move_and_slide()` 之后，若本帧仍在上升
   （移动前 `velocity.y < 0`）就调 `tryBumpCeiling()`，遍历 `get_slide_collision(i)`，
   取法线朝下（`normal.y >= 0.7`）且 collider 是 `BumpableTile` 的那一块——collider 本身就是"顶到了哪一块"。
2. **边缘修正**：若身体与块的水平重叠 **< 3px**（`correctBumpEdge()`），不顶块，
   而是把马里奥水平推出到块边缘（对应旧版 `position.x = obj.getRight() + getSize()/2` 一类写法）。
3. **顶撞**：重叠 ≥ 3px 时 `velocity.y = BUMP_FALL_SPEED`（旧版 `yVel = 1`）后调 `tile.startBumped(isBig)`：
   - 箱子 → 顶出内容物（`Resting`→`Opened`，重复顶只弹跳）；
   - 砖块 → 大形态破碎（4 块碎片）/ 小形态只弹跳；
   - 其余（桥/炮台）→ 只播撞击音效（音效待 MS-6）。

> **为什么不用 headArea**：Area 信号在物理步结束时 flush，比碰撞晚一帧；
> 且实测上升撞顶时 `is_on_ceiling()` 返回 false，靠它当闸门会漏触发。
> slide 碰撞既给出时机又给出对象，`headArea` 已从场景移除（§2.2）。

### 2.6 踩敌 / 受伤 / 拾取判定（bodyArea）

旧版按碰撞方向分流：`floorCollide` → `jumpOnEnemy`（`mario1.gd:1138-1142`），
侧向/头顶接触 → 受伤（`mario1.gd:1146-1170`）。新版用 bodyArea 重叠 + 相对位置还原：

```text
bodyArea 与 enemy 重叠时（Mario.interactEnemy）：
  若 velocity.y > 0（下落）且 马里奥脚底 不低於 敌人中心 → 踩敌：
      enemy.onStompedByMario(mario)      # 基类默认踩死；Koopa 按状态分流转壳/踢出/停下
      马里奥反弹 velocity.y = -240（STOMP_BOUNCE_SPEED）
      combo++，按 GameType.getComboScore(combo) 取 SCORE_LIST 档位（落地清零）
  否则 → enemy.onTouchedByMario(mario)：
      基类默认 mario.hurt()（受伤无敌帧内 hurt() 自行忽略；大→小，小→死亡）
      Koopa 静止壳/复活壳 → 踢出滑行 + 500 分，不受伤
      星星无敌期间的反杀在 MS-6 接入
```

- 物品（蘑菇/火花/星星/1UP/大金币）：bodyArea `body_entered` → `getItem()`，无方向判定。
- 投射物：bodyArea 检测到敌方火球/锤子 → 受伤判定；**己方火球按来源过滤，不伤害自己**。
- 可踩敌人列表沿用旧版：goomba、koopa、bulletBill、hammerBro、beetle、flyingfish、lakitu
  （`mario1.gd:1138-1141`）；**spiny/plant/bloober/cheapcheap 不可踩**（接触即伤，`mario1.gd:1146-1147`）。

### 2.7 物理层规划（project.godot → layer_names/2d_physics）

| 位值 | 层号 | 名称 | 谁在用 |
| ---: | ---: | --- | --- |
| 1 | 1 | terrain | 静态地形：地面/墙/水管/砖块/箱子（StaticBody2D） |
| 2 | 2 | player | 主角 bodyShape |
| 4 | 3 | enemy | 敌人本体（CharacterBody2D） |
| 8 | 4 | item | 物品本体（蘑菇会走、金币静止） |
| 16 | 5 | projectile | 火球/锤子等投射物本体 |
| 32 | 6 | playerArea | 主角 bodyArea / headArea |
| 64 | 7 | bumpable | 可顶撞标记层：砖块/箱子/桥/炮台**额外**叠加 |

各碰撞体的 layer / mask 配置（**在场景 Inspector 里设置**，不写代码）：

| 对象 | layer | mask | 说明 |
| --- | ---: | ---: | --- |
| mario.bodyShape | 2 | 1 | 只与地形物理碰撞；敌人/物品不阻挡马里奥 |
| mario.bodyArea | 32 | 28 (4\|8\|16) | monitoring，monitorable 可关 |
| mario.headArea | 32 | 64 | monitoring，仅大形态启用 |
| 敌人本体 | 4 | 1 | 只与地形碰撞（走地、撞墙转向）；与马里奥的交互走 Area |
| 物品本体 | 8 | 1 | 蘑菇/星星落地行走；金币无碰撞形状也可 |
| 火球（己方/敌方） | 16 | 5 (1\|4) | `move_and_collide()`：撞地反弹、撞敌消灭 |
| 砖块/箱子/桥/炮台 | 65 (1\|64) | 0 | 既阻挡（terrain）又可顶（bumpable） |
| 地面/水管/装饰碰撞 | 1 | 0 | 纯阻挡 |

> **敌人之间**是否物理碰撞：旧版敌人互相穿过（转向靠检测），新版默认 mask 只含 terrain，
> 如需"敌人相撞转向"再给敌人 mask 加 enemy 位或用小 Area 探测，见 §9。

### 2.8 相机与回退限制

- 相机节点封装在独立场景 `scene/map/camera_follow.tscn`，由关卡场景实例化并配置玩家目标与地图宽度。
- 相机只沿 X 轴移动，初始视口左缘对齐地图左边界；玩家越过屏幕约 1/3 处后相机向右跟随。
- 相机默认不向左回滚。玩家允许退到当前视口左缘，但不能退回已经滚出视口的地图区域。
- 地图末端限制相机与玩家位置；地图宽度从 `mapSize`（格数）换算为像素。

---

## 3. 主角设计

### 3.1 状态机（节点式 FSM，复用 boxHead）

**框架**：`script/fsm/state.gd`（`State`）+ `state_machine.gd`（`StateMachine`），
已从 `F:\boxHead-remake\box-head-remake\script\fsm\` 移植（GDQuest 风格，决策 D6）。

**结构**：Mario 场景复用 `scene/fsm/state_machine.tscn`，通用 `State` 基类场景为
`scene/fsm/state.tscn`。具体状态以 Node 子节点挂载对应 `extends State` 脚本，
与 AwesomeTanks2 的 FSM 场景组织方式一致：

```text
[mario (CharacterBody2D, mario.gd)]
└─ [StateMachine (state_machine.gd, initialState="Stand")]
    ├─ Stand / Walk / Jump / Fall / Crouch        ← Node + extends State
    ├─ Small2Big / Big2Small / Big2Fire           ← 变身状态节点
    ├─ DeadJump                                   ← 死亡（非受控）
    ├─ Swim / OnBoard / GrabVine / AutoGrabVine   ← 特殊环境
    └─ PoleSliding / SitBottomOfPole / WalkingToCastle / PipeIn / WalkInPipe / PipeOut / Stop / OnlyWalk
```

状态清单沿用旧版（`mario1.gd:167-209`），按实现优先级：

| 状态节点 | 说明 | 优先级 |
| --- | --- | --- |
| Stand / Walk | 站立 / 行走（含跑、滑行减速） | P1 |
| Jump / Fall | 跳跃 / 下落（可变跳高：上升段用 jumpGravity） | P1 |
| Crouch | 蹲下（仅大形态） | P2 |
| Small2Big / Big2Small / Big2Fire | 变身动画状态，期间暂停物理 | P1 |
| DeadJump | 死亡跳跃（抛物线出屏） | P1 |
| Swim | 水下游泳（独立重力/速度参数） | P2 |
| PoleSliding / SitBottomOfPole / WalkingToCastle | 旗杆结算流程 | P3 |
| PipeIn / WalkInPipe / PipeOut | 进出水管 | P3 |
| GrabVine / AutoGrabVine | 爬藤蔓 | P3 |
| OnBoard | 跳板弹跳 | P3 |
| Stop / OnlyWalk | 剧情锁定 / 强制行走 | P3 |

**职责划分**（与 boxHead 的 zombie 一致）：

- **宿主 mario.gd 只保留共享能力**：移动/动画播放、碰撞体形态切换（§2.4）、顶块/踩敌判定（§2.5/§2.6）、
  火力标记、无敌计时。状态通过 `actor` 访问宿主：

  ```gdscript
  extends State
  ## Walk —— 行走状态。

  var m: Mario:
  	get:
  		return actor as Mario

  func physicsUpdate(delta: float) -> void:
  	m.applyRunAccel(delta)
  	if m.velocity.y > 0:
  		transitionTo(&"Fall")
  ```

- **状态只声明"想去哪"**：`transitionTo(&"Jump", {"keepSpeed": true})`，
  切换由 StateMachine 统一执行（exit 旧 → enter 新 → 广播 `stateChanged`）；参数走 `msg` 字典，
  状态之间不互相引用。
- **每帧更新由机器转发**：`physicsUpdate(delta)` / `processUpdate(delta)`，
  宿主里不再写 `match status` 分发长链；`stateTime` 由机器累加，状态内计时直接用。
- **非受控状态**（变身/死亡/旗杆/水管）：状态内不读输入、不调 `move_and_slide()`；
  需要整体暂停时用 `fsm.enabled = false`（对应旧版 `active=false`）。
- **初始状态延迟启动**：StateMachine 用 `call_deferred` 启动首个状态，
  等宿主 `_ready` 跑完（子节点 `_ready` 早于父节点，立刻 enter 会拿到空的 `@onready`）。
- 火力状态（fire）是**标记**不是状态：big && fire 时换动画索引（旧版 aniIndex=2），可发射火球。
- 敌人 AI 同样用这套 FSM（`script/enemy/enemy_states/`），状态少的小敌人（goomba）可只挂 Walk/Dead 两个节点。

### 3.2 移动手感要点（旧版规则移植）

- **可变跳高**：起跳 `velocity.y = -500`，上升段重力 1000；松开跳跃键或开始下落后重力 1800
  （旧 `mario1.gd:510-513`，jumpGravity vs marioGravity）。
- **滑行减速**：按反方向时用 slideFriction=700 减速并播滑行音效/动画（旧 `mario1.gd:352-356`）。
- **跑**：按住 action 键加速到 runMax=330（加速度 400）；松开回落到 walkMax=170。
- **空中控制**：空中仍可左右加速（旧版如此，保持）。
- **水下**：重力 800、最大下落 220、每次按跳跃上浮（swim 状态），定期吐气泡。

### 3.3 无敌与受伤

| 类型 | 时长 | 来源 |
| --- | --- | --- |
| 星星无敌 | 720 帧 ≈ 12s（旧 `mario1.gd:25` invincibleEndime=720，按 60fps） | 吃星星 |
| 受伤无敌帧 | 300ms（旧 `mario1.gd:30` hurtInvincibleEndime=300） | big2small 后 |

- 星星无敌期间接触敌人反杀；受伤无敌帧期间忽略一切伤害。
- 无敌闪烁用 ani 的 modulate/visibility 交替，不新建节点。

**MS-6 落地说明**：
- 星星无敌计时走秒制：`GameType.STAR_INVINCIBLE_TIME = 12.0`（旧 720 帧），
  闪烁节奏 `STAR_FLASH_INTERVAL = 0.05s` 轮换 `STAR_PALETTES` 四套配色
  （复用 §5.4 的调色板着色器，等价于旧版 red/green/black/white 四张贴表）。
- 入口 `Mario.startInvincible(duration)`：切 BGM 到 `star`；`Mario.updateInvincibility()` 在宿主
  `_physics_process` 内推进，结束时 `applyPalette()` 回落到形态配色并把 BGM 切回 `Game.levelBgmName`。
- 反杀路径：`interactEnemy()` 优先判 `starActive` → `killEnemyByStar()`（`startDeathJump` + 固定 100 分 + shoot 音）；
  `hurt()` 与 `die()` 同时把无敌状态清零，避免死亡后残留配色/BGM。
- 火球：`Mario.shootFireball()` 由 action 键的 just-pressed 触发，冷却 0.2s、同屏上限 2 发；
  `Fireball`（layer=projectile 16、mask=terrain|enemy 5）用 slide 碰撞判定：地面反弹、墙面消失、撞顶转为下落。
- 低时间提醒：`Game.lowTimeReached`（剩余 ≤ 100s，一次性）→ `SoundUtil.setLowTime(true)` →
  BGM 换同名 `Fast` 变体。

**MS-2 落地说明**（已实现部分）：
- 死亡触发点：掉出关卡（`Mario.PIT_DEATH_Y = 480`，对齐 mari0 `self.y >= 15` tile）、时间到（`Game.timeUp`）、
  小形态触敌（`hurt()` 分流，触敌本身在 MS-3 接入）。
- `DeadJump` 状态内 `controlEnabled = false` 且 `collision_mask = 0`：不读输入、穿砖直落，
  越过 `PIT_DEATH_Y` 后 `Game.loseLife()` 一次（`deathHandled` 闩锁），由关卡侧重载场景重生。
- 受伤无敌帧 300ms，闪烁节奏 0.05s 切换 `ani.visible`；期间 `hurt()` 直接返回，免疫二次伤害。
- 大/火焰形态受伤：`setBigMode(false)` + `setCostume(Normal)`，退回小人而非直接死亡（§2.6）。

---

## 4. 物理参数表

全部取自旧版 `constants.gd:218-251`，单位 px/s（速度）、px/s²（加速度/重力）。
**移植时先原样照搬，手感验证后再微调；改动必须回写本表并注明原因。**

### 4.1 马里奥

| 常量 | 值 | 说明 |
| --- | ---: | --- |
| acceleration | 240 | 行走加速度 |
| runAcceleration | 400 | 奔跑加速度 |
| marioWalkMaxSpeed | 170 | 行走最大速度 |
| marioRunMaxSpeed | 330 | 奔跑最大速度 |
| slideFriction | 700 | 反向滑行减速度 |
| crouchFriction | 440 | 蹲下移动减速度 |
| marioGravity | 1800 | 常规重力 |
| marioJumpGravity | 1000 | 跳跃上升段重力（可变跳高） |
| marioJumpSpeed | 500 | 起跳初速度 |
| marioMaxYVel | 900 | 最大下落速度 |
| marioDeathGravity | 1000 | 死亡跳跃重力 |
| marioDeathJumpSpeed | 400 | 死亡起跳初速（新增：旧版无常量，取跳起初速 80% 档，MS-2 落地后按手感校正本行） |
| marioJumpMinSoeed | 240 | 踩敌最小反弹速度（旧版拼写如此，新版改名 stompBounceSpeed） |

### 4.2 水下

| 常量 | 值 | 说明 |
| --- | ---: | --- |
| marioUnderWaterGravity | 800 | 水下重力 |
| underwatermarioMaxYVel | 220 | 水下最大下沉速度 |
| underwaterAcceleration | 180 | 水下行走加速度 |
| underwaterRunAcceleration | 300 | 水下奔跑加速度 |
| underwaterWalkMaxSpeed | 180 | 水下行走最大速度 |
| underwaterRunMaxSpeed | 280 | 水下奔跑最大速度 |
| underwaterMaxHeight | 64 | 水下最大上浮高度 |

### 4.3 敌人与投射物

| 常量 | 值 | 说明 |
| --- | ---: | --- |
| enemyGravity | 1800 | 敌人重力 |
| enemyJumpGravity | 1000 | 敌人跳跃重力 |
| enemyMaxVel | 900 | 敌人最大速度 |
| bowserGravity | 300 | Bowser 重力（跳跃频繁） |
| fireballGravity | 1600 | 火球重力 |
| fireballMaxYVel | 900 | 火球最大下落速度 |
| boxGravity | 1800 | 箱子重力 |
| bubbleMaxVel | 190 | 气泡上浮速度 |

敌人行为参数（取自旧版脚本常量，非 `constants.gd`）：

| 常量 | 值 | 旧版出处 | 说明 |
| --- | ---: | --- | --- |
| enemySpeed | 55 | `enemy.gd:12` | Goomba / Koopa 行走速度（新版 `walkSpeed` 导出，可在子场景调） |
| slidingSpeed | 330 | `koopa.gd:4` | 龟壳滑行速度（`GameType.SHELL_SLIDE_SPEED`） |
| reviveTime | 600 帧 → 10s | `koopa.gd:9` | 壳变回乌龟；新版改秒制（CODE_STYLE §7.2） |
| reviveWarn | 剩余 200 帧 | `koopa.gd:63` | 起身阶段 `revive` 的起点（≈7s） |
| deathJump yVel / xVel | -300 / ±45 | `enemy.gd:40-45` | 翻转坠落初速（`Enemy.DEATH_JUMP_*`） |
| deathJumpGravity | 1200 | `constants.gd:241` | 翻转坠落重力 |
| shellKickScore | 500 | `mario1.gd:906` | 踢出静止壳的固定得分 |
| koopaScore | 500,800,…,8000 | `constants.gd:6` | 滑行壳连杀计分，超出表尾改为加命 |

火球与星星参数（MS-6，旧 `fireball.gd:8-9`、`mario1.gd:15`、`constants.gd:25`）：

| 常量 | 值 | 说明 |
| --- | ---: | --- |
| fireballSpeed | 550 | 火球水平速度 |
| fireballBounceSpeed | 400 | 落地反弹初速（旧 ySpeed） |
| fireballGravity / maxFall | 1600 / 900 | 见上表 |
| fireballShootCooldown | 0.2s | 旧 shootDelay=200ms |
| fireballMaxAlive | 2 | 同屏火球上限（旧 getPlayerBulletCount<2） |
| fireballLifetime | 4.0s | 新版兜底回收（旧版靠出屏销毁） |
| starInvincibleTime | 12.0s | 旧 invincibleEndime=720 帧 → 秒制 |
| starFlashInterval | 0.05s | 四套配色轮换节奏 |
| lowTimeSeconds | 100.0 | 剩余时间低于此值切加速版 BGM |

关底收尾参数（MS-7，mari0 `variables.lua:328-334` 换算为 px 与秒）：

| 常量 | 值 | 说明 |
| --- | ---: | --- |
| castleFlagHeight | 48 | 旗帜升起行程（旧 1.5 tile） |
| castleFlagSpeed | 96 | 升旗速度（旧 3 tile/s） |
| fireworkDelay | 0.55 | 相邻两发烟花间隔 |
| fireworkEndTime | 2.0 | 最后一发后的停留 |
| fireworkScores | 500 / 1000 / 2000 | 每发烟花加分（按序号取模） |
| blockedTime（FlagWalk） | 0.25 | 城堡前被挡 0.25s 即算进门（1-1 有台阶） |

---

### 4.4 图块与物品参数（新增，非旧版常量）

| 常量 | 值 | 说明 |
| --- | ---: | --- |
| brickScore | 50 | 顶碎一块砖 |
| coinScore | 200 | 吃一枚金币 |
| coinsPerLife | 100 | 多少金币加一命（Game） |
| bumpHopHeight / bumpHopTime | 8 / 0.06s | 顶撞视觉弹跳 |
| brickPieceGravity | 1200 | 碎片重力 |
| brickPieceLifetime | 2.0s | 碎片自弃 |
| itemMoveSpeed | 60 | 蘑菇行走速度 |
| itemEmergeDuration | 1.0s（星星 0.5s） | 出箱升起时长 |
| starBounceSpeed | 350 | 星星落地反跳速度 |
| coinPopHeight / pop / hold / fall | 40 / 0.28 / 0.5 / 0.34s | 金币出场节奏 |

### 5. 地图与图块

### 5.1 关卡数据

- 沿用旧版 JSON（`mario1/levels/*.json`）：`bg`（背景类型）、`data`（图块数组，
  每项含 `type/x/y/spriteIndex/offsetX/offsetY`）、音乐、马里奥出生点等。
- 坐标口径：`x/y` 为**图块格坐标**（32px/格），加载时换算 `position = (x*32+16, y*32+16)`（格中心）。
- 关卡文件放 `level/` 目录，命名沿用 `1-1.json`、`1-2.json`…

### 5.2 图块实现

| 图块 | 基类 | 碰撞层 | 行为 |
| --- | --- | --- | --- |
| 地面/墙/装饰碰撞 (collision) | static.tscn (StaticBody2D) | terrain | 纯阻挡 |
| 砖块 (brick) | static.tscn | terrain + bumpable | 大形态顶碎（生成 brickPiece）、小形态顶起弹回 |
| 箱子 (box) | static.tscn | terrain + bumpable | 顶出内容物（蘑菇/火花/星星/金币），resting→empty |
| 水管 (pipe) | static.tscn | terrain | 阻挡；可进入的水管检测"站在管口+按下"触发 pipeIn |
| 背景 (bg) | bg.tscn（Node2D + AnimatedSprite2D） | 无碰撞 | 纯渲染，spriteIndex 即动画名 |
| 平台 (platform/staticPlatform/linkPlatform) | AnimatableBody2D | terrain | 移动/联动平台，站上去随动 |

- 静态图块基类 `static.tscn` 是 `StaticBody2D + CollisionShape2D + Polygon2D`；
  `StaticTile.configure()` 负责摆位、碰撞层与入组（`brick`/`box`/`pipe`/`collision`）。
  有行为的图块用**专用子场景**：`scene/map/brick.tscn`、`scene/map/box.tscn`
  继承 `static.tscn`，脚本继承 `BumpableTile`（`script/map/bumpable_tile.gd`，统一 `startBumped` 接口）；
  加载器按类型查 `GameType`/`level_map.SUPPORTED_TILE_SCENES` 选场景。
- 砖块：大形态顶碎（`Game.brickBroken` + 4 块 `fx/brick_piece.tscn` 碎片，手动重力、2s 自弃）；
  小形态只让 `visual` 上下弹 8px（不移动碰撞体，避免穿透）。
- 箱子：顶一次吐内容物并转 `Opened`（外观转灰），内容物由 JSON `spriteIndex` 映射 `GameType.BOX_CONTENT`
  （1-1 约定：0=金币、3=蘑菇）；物品从箱顶 `emergeFromBox()` 出场，金币是弹出-停留-下落-消失。
- 固定图块适合 `StaticBody2D`；
  会移动的平台后续应使用 `AnimatableBody2D`，不应复用静态基类。
- 动态对象（敌人/物品/马里奥）继承 `object.tscn`（CharacterBody2D + shape）。
- 背景装饰 `bg`：`scene/map/bg.tscn`（Node2D + AnimatedSprite2D，`z_index=-10`，无碰撞），
  `spriteIndex` 直接是 `sprite/bg_frames.tres` 的动画名（图集 16 列 × 32px，共 89 帧，取自旧项目 `icon/bg#N.png`）。
- 关底城堡 `castleFlag`：`scene/map/castle.tscn`（占位建筑 + 旗杆 + `sprite/castle_flag.png` 旗面），
  底边贴地表线、中心对齐标记格，升旗由 `Castle.raiseFlag()` 驱动。

**MS-7 落地说明（关底收尾）**：
- 触发链：`FlagWalk` 走到 `flagX + FLAG_WALK_DISTANCE`，**或被地形挡住持续 0.25s** 即视为进城堡
  （1-1 城堡前有一格 `collision` 台阶，走不满 6 tile），随后隐藏马里奥并 `Game.finishLevel()`。
- 结算后 `LevelMap.onLevelFinished()` 串起：镜头 `focusOn(castle.x)` → `castle.raiseFlag()`（48px / 96px/s）
  → 按 `Game.fireworkCount` 每 0.55s 放一发烟花 → 停留 2s → 挂上 `scene/ui/level_clear.tscn`。
- 烟花数量沿用旧规则：抓杆时剩余时间的个位为 1/3/6 才放，否则为 0；
  每发按 `FIREWORK_SCORES`（500/1000/2000）加分并飘字。
- 结算画面显示 WORLD/SCORE/COINS/LIVES，确认后回欢迎界面；接 1-2 留给 MS-8。

### 5.3 加载与性能

- 沿用旧版**按摄像机范围动态生成/销毁**敌人和特殊对象（`mapNew.gd` 的 spawn 逻辑）。
- 图块：首版按 JSON 逐块实例化场景（与旧版一致，实现简单）；
  若性能不足，再把纯地形图块合批到 `TileMapLayer`（带碰撞），交互图块保持独立场景。
- 尚未实现的敌人、背景装饰和特殊图块类型在首版加载时跳过，不阻止地图其余内容加载。
- 频繁创建销毁的对象（火球、气泡、砖块碎片）用对象池（DEVELOPMENT_PLAN §5.4）。

---

### 5.4 调色板置换着色器（`shader/palette_swap.gdshader`）

占位素材阶段用**换色代替重画**：`canvas_item` 着色器提供 4 组槽位
（`source_colors[4]` / `target_colors[4]`，容差 `tolerance` 默认 0.22，欧氏距离取最近槽位），
命中即替换 RGB 并保留贴图 alpha；未命中槽位（源色 alpha=0 或超出容差）保持原色。

- 挂载：`mario.tscn` 的 `ani` 上挂 `ShaderMaterial`；`Mario._ready` 先 `duplicate()` 材质，
  避免多玩家实例共享同一份 shader 参数（与 `pickupShape` 同一类坑）。
- 数据：`GameType.MARIO_COLOR_SLOTS`（取自 `sprite/mario_small.png` 实际用色）、
  `MARIO_PALETTE_NORMAL`（目标=源，等效不换色）、`MARIO_PALETTE_FIRE`。
- 入口：`Mario.setCostume(GameType.Costume.Fire)` → `applyPalette()`，火焰花拾取即调用它；
  星星无敌期间由 `applyStarPalette()` 临时接管 `target_colors`，结束后回到形态配色。
- 待办：正式素材到位后按最终配色校正槽位与容差（当前第 4 槽留给未启用的第四色）。

---

## 6. 敌人与物品

### 6.1 敌人基类

`script/enemy/enemy.gd` 继承 object.gd（CharacterBody2D）：

- 本体 layer=enemy、mask=terrain：走地、撞墙转向由 `move_and_slide()` + `is_on_wall()` 驱动。
- 死亡方式：被踩（stomp）、被火球/星星打死（startDeathJump 翻转坠落）、被壳撞死。
- 敌人**不物理阻挡马里奥**（mask 不含 player），交互全走马里奥的 bodyArea。
- 各敌人差异（壳状态、投掷、飞行）在子脚本实现，清单见 DEVELOPMENT_PLAN §1.4。

**MS-3 落地说明**：
- `Enemy` 基类已实现走地 / `is_on_wall()` 转向 / `stomp()` 压扁退场；
  `Goomba` 子类目前只补 `type` 标记，差异在子场景 Inspector 里调（`walkSpeed`）。
- 出场摆放：`LevelMap.makeEnemySpawn()` 读 JSON 图块的 `x/y/dir`，位置取图块中心、
  朝向 `left → dir = -1`；`Enemy._ready` 消费 `spawnPosition / spawnDir`。
- 生成与回收（§5.3 的敌人部分）在 `LevelMap.updateEnemySpawns()`：
  相机右缘 + `ENEMY_SPAWN_AHEAD_DISTANCE` 内生成，
  落后相机左缘 `ENEMY_DESPAWN_BEHIND_DISTANCE` 或低于 `LEVEL_FLOOR_Y` 回收。
- 踩敌/受伤分流落在 `Mario.interactEnemy()`：`velocity.y > 0` 且脚底不低於敌人中心才算踩到，
  否则 `hurt()`。踩中后 `combo++`（落地归零）并按 `GameType.getComboScore(combo)` 取 `SCORE_LIST` 档位。
- 交互区沿用 MS 之前的简化布局：`bodyArea`（layer=player 2、mask=enemy|item = 12），
  与上表设想的 `playerArea(32)` 独立层不同，待需要区分"角色区域"时再拆（见 §9）。
- 尚未接入：星星/火球击杀的调用方（MS-6，`startDeathJump` 本体已由 MS-5 实现）、不可踩名单（spiny/plant）。

**MS-5 落地说明（Koopa 与壳）**：
- `Koopa`（`script/enemy/koopa.gd`）沿用旧版四状态：`walking / shell / revive / sliding`，
  走 `Enemy.updateEnemyMovement()` 覆盖：walking 55、sliding 330、shell/revive 静止。
- 接触分流交给敌人自己（`Enemy.onStompedByMario` / `onTouchedByMario`，基类默认=踩死/受伤）：
  - 踩 walking → 变壳（转向反转、静止、连杀计数清零、壳形状 24×16）；
  - 踩或侧碰 shell/revive → 踢出滑行，方向为"离开马里奥"，固定 500 分，马里奥水平速度衰减 1/4；
  - 踩 sliding → 停下回 shell（旧版同规则，连杀计数清零）；
  - 侧碰 walking / sliding → 马里奥受伤。
- 滑行壳的击杀用子节点 `hit_area`（layer 0、mask=enemy）报告接触，只有 `status == sliding` 才生效；
  被击杀者走 `Enemy.startDeathJump(knockDir)`（翻转坠落：yVel −300、xVel ±45、重力 1200、
  `collision_layer = 0`、`visual.scale.y = -1`，掉出 `LEVEL_FLOOR_Y` 回收），
  计分用 `KOOPA_SCORE` 递进，超出表尾改为加命（旧 `koopa.gd:232-238`）。
- 复活计时改成秒制（CODE_STYLE §7.2）：`SHELL_REVIVE_TIME = 10s`（旧 600 帧），
  剩余 200 帧（≈3.33s）时进入 `revive` 阶段（旧 `koopa.gd:63`）。
- 壳形态更矮，靠 `bodyShape.position` 在 24×32（y=−8）与 24×16（y=0）间切换保持脚底同一高度。

### 6.2 物品基类

`script/item/item.gd` 继承 object.gd：

- layer=item、mask=terrain；蘑菇/星星/1UP 落地后行走（撞墙转向），火花/金币静止。
- 被 bodyArea 检测 → `getItem()` 生效；箱子顶出时从块位置生成、向上弹出。

---

## 7. 目录结构

`script/` 与 `scene/` **按类别一一对应**（CODE_STYLE §6.1）；被多类别共用的基类留在根部。

```text
mario-new/
├── project.godot
├── DEVELOPMENT_PLAN.md         # 开发计划（阶段/里程碑）
├── DESIGN.md                   # 本文档（技术设计）
├── CODE_STYLE.md               # 编码规范
├── autoload/                   # 全局单例（PascalCase 注册名）
│   ├── game.gd                 # Game：分数/金币/生命/全局信号
│   └── game_type.gd            # GameType：类型枚举/常量/分数表
├── scene/                      # 场景
│   ├── object.tscn             # 动态对象基类（CharacterBody2D + shape）
│   ├── static.tscn             # 静态对象基类（StaticBody2D + shape + ani）
│   ├── player/                 # mario.tscn（bodyShape + bodyArea + headArea）
│   ├── enemy/                  # goomba / koopa / plant / bowser ...
│   ├── item/                   # mushroom / fireflower / star / coin ...
│   ├── map/                    # map / brick / box / pipe / bg / platform ...
│   ├── fx/                     # brickPiece / firework / bubble / fireball ...
│   └── ui/                     # welcome / score / pause_layer / setting ...
├── script/                     # 脚本（与 scene/ 同名对应）
│   ├── object.gd               # 动态对象基类
│   ├── fsm/                    # 通用节点式状态机（移植自 boxHead）
│   │   ├── state.gd            # State：状态基类
│   │   └── state_machine.gd    # StateMachine：状态机
│   ├── player/                 # mario.gd
│   │   └── mario_states/       # 主角各状态节点脚本（extends State）
│   ├── enemy/                  # enemy.gd 基类 + 各敌人
│   │   └── enemy_states/       # 敌人状态节点脚本
│   ├── item/                   # item.gd 基类 + 各物品
│   ├── map/                    # map.gd / brick.gd / box.gd / pipe.gd ...
│   ├── fx/                     # fireball / brick_piece ...
│   ├── audio/                  # sound_util.tscn（autoload 场景）
│   └── ui/                     # welcome.gd / title.gd ...
├── level/                      # 关卡 JSON（沿用旧版格式）
├── shader/                     # 着色器（palette_swap.gdshader 调色板置换）
├── sprite/                     # 精灵资源
├── sound/                      # 音效资源
├── font/                       # 字体
└── theme/                      # 主题
```

---

## 8. 旧版 → 新版对照

| 旧版（mario1） | 新版（mario-new） |
| --- | --- |
| `object.gd` extends Node2D + `rect: Rect2` | `object.gd` extends CharacterBody2D + CollisionShape2D |
| `xVel/yVel` + 手写积分 | `velocity: Vector2` + `move_and_slide()` |
| `mask: Array`（类型字符串列表）+ `checkMask()` | `collision_layer/mask` 位掩码（§2.7） |
| `mapNew.gd` Rect2.intersects 全量检测 | 引擎物理 broadphase，无需手写 |
| `leftCollide()/rightCollide()` | `is_on_wall()` + `get_slide_collision().normal` |
| `floorCollide()` | `is_on_floor()` + bodyArea 踩敌判定（§2.6） |
| `ceilcollide()` | headArea（大形态）/ slide collision（小形态）（§2.5） |
| `constants.gd` 字符串状态/类型 | 状态 → FSM 状态节点（§3.1）；类型 → `game_type.gd` 枚举 |
| `_update()` if/elif 状态分发长链 | StateMachine 转发 `physicsUpdate()` 给当前状态 |
| `active` 标记暂停物理 | 非受控状态不调 `move_and_slide()` / `fsm.enabled = false` |
| `SoundsUtil` 场景单例（Node2D + 每个音效一个播放器） | `SoundUtil` autoload 场景（bgm 播放器 + 6 个音效播放器轮询池），逻辑名表在 `autoload/sound_util.gd` |

---

## 9. 待验证问题

实现过程中需要实测确认的点（确认后回写本文档）：

1. ~~**headArea 触发时序**~~ → **已定**：不使用 headArea，顶块改走上升段 slide 碰撞（§2.5），节点已删。
2. **bodyArea 尺寸**：目前与 bodyShape 完全等大（22 宽），贴墙时是否会误触墙后敌人，待实测。
3. **敌人相撞转向**：MS-5 查证旧版——**敌人之间会接触并转向**（`goomba.gd:95-103`、`koopa.gd:220-241`：
   非滑行状态撞到 goomba/koopa/beetle/spiny 就 `turnLeft/turnRight`，滑行中的壳则把对方击杀），
   原以为"敌人互相穿过"不成立。新版目前 mask 只含 terrain，尚未实现敌人间转向，
   需决定：给 `Enemy` 加 `sense_area`（mask=enemy）复刻旧行为，还是维持穿过（观感差异：两只栗子怪会重叠同行）。
4. ~~**蹲下穿低缝**~~ → **已验证（MS-4）**：蹲姿 22×30 能进入 32px 高的通道；
   蹲姿不能主动加速（沿用旧版"只按 crouchFriction 减速"），需靠惯性滑入或蹲跳进入。
5. **顶块边缘修正**：<3px 规则在引擎物理下的手感（move_and_slide 本身有滑动，可能与旧版推出行为叠加）。
6. **平台随动**：AnimatableBody2D 平台上的马里奥随动（`move_and_slide` 的 platform 行为）是否符合旧版。
7. **大形态 22 宽的接缝卡位**：bodyShape 从早期调试用的 14×16 恢复为 22×60 后，
   大形态在相邻砖缝/水管接缝处是否会被两块碰撞体对夹（此前讨论过的 wedging），
   需要实测；若出现，按 §3 讨论补最小穿透推出（或给砖块用合并碰撞形状）。
8. **蹲姿滑行距离**：`crouchFriction=440` 下从跑步速度滑行的距离是否够钻进一格通道（旧版同参数，待手感确认）。
9. **蹲跳**：旧版蹲姿按跳跃可直接起跳并保持蹲姿碰撞体（`mario1.gd:513`），新版暂未实现，待确认是否需要。