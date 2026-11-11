# Mario New

基于 Godot 4 引擎重新实现的超级马里奥兄弟 (SMB) 游戏。

## 🎮 项目概述

本项目是基于旧项目 [mario1](file:///f:/godotgame/mario1)（Godot 3）的 Godot 4 重制版，旨在利用新版引擎特性，同时保持原有的游戏手感和玩法体验。

## 🛠️ 技术栈

- **引擎**: Godot 4.7 (GL Compatibility)
- **语言**: GDScript
- **渲染**: Direct3D 12 (Windows)
- **物理**: Godot 内置 2D 物理（CharacterBody2D + Area2D，物理阻挡与交互检测分离）

## 📁 项目结构

`script/` 与 `scene/` 按类别一一对应，共用基类留在根部（详见 [DESIGN.md](DESIGN.md) §7）。

```
mario-new/
├── project.godot              # 项目配置文件
├── icon.svg                   # 项目图标
├── .editorconfig              # 编辑器配置（Tab/LF/UTF-8）
├── .gitignore                 # Git 忽略规则
├── DEVELOPMENT_PLAN.md        # 开发计划文档
├── DESIGN.md                  # 开发设计文档（碰撞系统/主角设计）
├── CODE_STYLE.md              # 编码规范文档
├── default_bus_layout.tres    # 音频总线布局
├── autoload/                  # 自动加载脚本（全局单例）
│   ├── game.gd                # Game：游戏全局状态管理
│   └── game_type.gd           # GameType：游戏类型和常量定义
│   └── settings.gd            # Settings：按键、显示和音量配置存档
├── font/                      # 字体资源
│   └── PressStart2P.ttf       # 像素字体（沿用旧项目 UI 字体）
├── scene/                     # 场景文件（与 script/ 同名对应）
│   ├── object.tscn            # 动态对象基类场景（CharacterBody2D）
│   ├── static.tscn            # 静态图块基类场景（StaticBody2D）
│   ├── player/mario.tscn      # 复用 object.tscn 的马里奥与状态机场景组合
│   ├── fsm/                   # 可复用状态机与 State 基类场景
│   ├── map/level_map.tscn     # 关卡加载
│   ├── map/camera_follow.tscn # 独立的跟随相机
│   ├── test/test_level.tscn   # 操作测试关卡
│   ├── enemy/                 # 预留：敌人场景
│   ├── item/                  # 预留：物品场景
│   ├── fx/                    # 预留：特效场景
│   └── ui/                    # 界面场景
│       ├── welcome.tscn       # 欢迎界面（菜单仅展示）
│       └── title.tscn         # 游戏 HUD（四玩家信息栏预留）
├── script/                    # 游戏脚本（与 scene/ 同名对应）
│   ├── object.gd              # 动态对象基类（CharacterBody2D）
│   ├── fsm/                   # 通用节点式状态机脚本
│   ├── player/                # 主角脚本
│   │   └── mario_states/      # 各状态脚本
│   ├── enemy/                 # 预留：敌人脚本
│   ├── item/                  # 预留：物品脚本
│   ├── map/                   # 地图、相机、静态图块脚本
│   ├── fx/                    # 预留：特效脚本
│   └── ui/                    # 界面脚本
│       ├── welcome.gd         # 欢迎界面
│       └── title.gd           # 分数、金币、关卡和时间显示
├── level/                     # 关卡数据（沿用旧版 JSON 格式）
├── sound/                     # 音效资源
│   └── blockbreak.ogg         # 砖块破坏音效
├── sprite/                    # 精灵资源
│   ├── active_option.png      # 选项激活图标
│   ├── logo.png               # 欢迎界面标题图
│   ├── mario_small.png        # 旧版小马里奥精灵图
│   └── mario_small_frames.tres # 站立、行走、跳跃动画帧
└── theme/                     # 主题资源
```

## ✅ 已完成

### 基础框架
- [x] 项目配置 (`project.godot`) - Godot 4.7，640x480 视口，GL Compatibility 渲染
- [x] 输入映射配置（p1_left/right/up/down、p1_jump=X、p1_action=Z，沿用旧版 WASD+方向键）
- [x] Autoload 注册（Game、GameType）
- [x] 2D 物理层配置（terrain/player/enemy/item/projectile/playerArea/bumpable）
- [x] 音频总线布局
- [x] 开发设计文档（DESIGN.md）与编码规范（CODE_STYLE.md）

### 核心类
- [x] `game_type.gd` - 游戏常量和类型定义（敌人类型、物品类型、方向常量、分数列表）
- [x] `object.gd` - 动态对象基类，继承自 `CharacterBody2D`
- [x] `static.tscn` / `static_tile.gd` - 可复用静态图块基类与碰撞形状

### 基础可玩流程
- [x] 读取旧版 JSON 关卡数据，支持砖块、箱子、水管和碰撞块
- [x] 跳过暂未实现的敌人、背景装饰等图块类型
- [x] 相机向右跟随，并限制玩家退回到已滚出屏幕的区域
- [x] Mario 站立、行走、跑动、跳跃和下落状态
- [x] 新建操作测试场景，可直接验证键盘操作
- [x] 欢迎界面视觉布局（菜单选项暂不接入功能）
- [x] HUD 左侧纵向排列四名玩家的分数、金币位置

### 配置存档
- [x] 使用 ConfigFile 持久化按键、窗口模式和各音频总线音量
- [x] 支持恢复项目默认按键映射

### 资源准备
- [x] 字体、音效与精灵资源导入

## ❌ 未完成

当前主角使用旧版小马里奥精灵图并具备站立、行走、跳跃动画；敌人交互及变身等仍未实现。
设置保存在编辑器的 `user://settings.cfg`；导出运行时保存在游戏可执行文件旁的 `settings.cfg`。
当前尚无设置 UI，后续界面可通过 `Settings` 单例的设置方法修改并自动保存。

### 地图系统
- [x] 地图数据解析（JSON 加载，未实现图块类型跳过）
- [x] 引擎物理碰撞配置（物理层/碰撞体，见 DESIGN.md §2）
- [x] 砖块、箱子、水管、碰撞块占位渲染
- [x] 摄像机单向跟随与回退限制
- [ ] 动态敌人生成
- [ ] 迷宫系统

### 玩家系统 (Mario)
- [x] 基本移动（站立、行走、跑动、跳跃、下落）
- [ ] 大小变化（small2big、big2small）
- [ ] 火力状态（big2fire、发射火球）
- [ ] 无敌状态
- [ ] 蹲下动作
- [ ] 水下游泳
- [ ] 爬藤蔓
- [ ] 跳板弹跳
- [ ] 旗杆滑动和城堡入场
- [ ] 进出水管

### 敌人系统
- [ ] 敌人基类
- [ ] Goomba
- [ ] Koopa（壳状态、滑行、复活）
- [ ] Plant（水管植物）
- [ ] Beetle
- [ ] Bloober（水下）
- [ ] Lakitu 和 Spiny
- [ ] HammerBro
- [ ] Bowser（关底 Boss）
- [ ] 其他敌人

### 物品系统
- [ ] 物品基类
- [ ] 蘑菇（变大）
- [ ] 火焰花
- [ ] 星星（无敌）
- [ ] 1UP 蘑菇
- [ ] 金币和大金币
- [ ] 箱子内容生成

### UI 和游戏流程
- [x] 分数、金币、关卡和时间 HUD 基础显示
- [x] 欢迎界面视觉布局（菜单操作未实现）
- [ ] 分数/时间游戏逻辑与计分接线
- [ ] 暂停菜单
- [ ] 设置界面
- [ ] 关卡切换流程
- [ ] 游戏结束/通关画面

### 音效系统
- [ ] 音效管理器
- [ ] BGM 播放
- [ ] 各类 SFX

## 📝 开发文档

- [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md) — 开发计划（阶段/里程碑）
- [DESIGN.md](DESIGN.md) — 开发设计文档（碰撞系统、主角设计、物理参数）
- [CODE_STYLE.md](CODE_STYLE.md) — 编码规范（写代码前必读）

## 🚀 运行项目

1. 使用 Godot 4.7 或更高版本打开项目
2. 默认主场景为 `scene/ui/welcome.tscn`；测试关卡可从 `scene/test/test_level.tscn` 单独运行
3. A/D 或方向键移动，Z 跑动，X 跳跃

## 📜 许可证

本项目仅供学习和参考使用。