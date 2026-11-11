# Mario New 编码规范（Code Style）

> 本文档是本项目的**唯一编码规范**：手写代码、AI 生成代码、代码审查一律以它为准。
> 目的是让不同时间、不同人（或不同 AI）写出来的代码风格保持一致，降低阅读与维护成本。
> 底稿参照 `F:\boxHead-remake\code_design.md`，按本项目情况裁剪。

| 项目 | 内容 |
| --- | --- |
| 适用项目 | mario-new（Godot 4.7，GDScript，GL Compatibility，640×480） |
| 文档版本 | v1.0 |
| 更新日期 | 2026-11-11 |
| 主要依据 | Godot 官方《GDScript style guide》《Static typing in GDScript》+ 本项目既定约定 |
| 数值依据 | **技术设计见 [DESIGN.md](DESIGN.md)**（§4 物理参数表、§2.7 物理层）。数值/规则改动请以 DESIGN.md 为准，不要凭手感改 |

> ⚠️ **务必注意**：文中标注「**本项目约定**」的条目，是对 Godot 官方风格的**有意偏离**。
> 生成或审查代码时**不要**按官方默认风格去"纠正"它（例如把 camelCase 改成 snake_case、
> 把内置虚函数挪到文件开头、把显式类型改成 `:=`），否则会破坏全文一致性。
>
> 本项目是全新工程，**没有历史包袱**：所有文件（含从 mario1 移植的代码）一律按本规范执行。
> 旧项目 mario1 的 camelCase 命名习惯与本规范一致，移植时主要补**显式类型**和**脚本顺序**。

---

## 目录

- [0. 强制规则速查（写代码前必读）](#0-强制规则速查写代码前必读)
- [1. 格式规范](#1-格式规范)
- [2. 命名规范](#2-命名规范)
- [3. 类型与静态类型](#3-类型与静态类型)
- [4. 文档注释](#4-文档注释)
- [5. 代码顺序](#5-代码顺序)
- [6. 项目架构设计](#6-项目架构设计)
- [7. Godot 最佳实践](#7-godot-最佳实践)
- [8. 提交前审查清单](#8-提交前审查清单)

---

## 0. 强制规则速查（写代码前必读）

> 完整细节见后续章节；这里是压缩版，写代码前扫一眼。

1. **节点在场景里建，不在代码里搭**（§6.3）：能预置的结构写进 `.tscn`；
   只有运行期才确定数量的（火球、敌人、砖块碎片）才用 `PackedScene` 实例化。
2. **禁止占用 Godot 内置名**（§2.2）：`name`、`position`、`scale`、`velocity`、`size` 等
   不能当变量名/参数名。
3. **`.tscn` / `.tres` 里不能写 `#` 注释**（§6.3），写了直接 `Parse Error`。
4. **所有声明写显式类型**（§3.1）。
5. **脚本顺序**（§5.1）：常量 → `@export` → 成员 → `@onready` → `_ready` → 自定义函数 → 内置虚函数。
6. **碰撞层/掩码在 Inspector 里配**（§6.8），按 DESIGN.md §2.7 的表，不要凭记忆写数字。
7. **不要用正则在 `.tscn` 里改结构**：节点块、动画这类用工具或编辑器改，正则容易误伤整段。

> 下面 12 条是最容易"跑偏"的地方，生成代码前先过一遍。

| # | 规则 | 备注 |
| --- | --- | --- |
| 1 | 函数、变量用 **camelCase** | 官方是 snake_case，**本项目不用** |
| 2 | 常量用 **CONSTANT_CASE**、类名用 **PascalCase** | 见 §2 |
| 3 | 不得占用 Godot 内置名 | 如 `position`/`scale`/`name`/`visible`/`velocity`/`get`/`set` |
| 4 | 顺序：`常量 → @export → 成员变量 → @onready → _ready → 自定义函数 → 其它内置虚函数放最后` | 本项目约定，与官方相反 |
| 5 | 成员 / 参数 / 返回值**显式声明类型** | 局部变量可省略类型；不用 `:=` 推断 |
| 6 | 私有成员**不加 `_` 前缀**（引擎回调除外） | `var shootDelay`，不是 `var _shootDelay` |
| 7 | 场景能设的属性在**编辑器 Inspector** 里设 | 不要全塞进代码 |
| 8 | 可复用功能先做**基础场景 + 基础脚本** | 子类只覆盖差异 |
| 9 | 缩进 **Tab**、行宽 ≤ 100、**UTF-8 无 BOM**、**LF** 换行 | 见 §1.1 |
| 10 | 注释符号后**必须一个空格**：`# 文字`、`## 文字` | 被注释掉的代码除外：`#print(...)` |
| 11 | **`.tscn` / `.tres` 里绝对不能写 `#` 注释** | 会整个场景加载失败，见 §6.3 |
| 12 | 成员声明**连续写，中间不空行** | 同一类别内部不空行；类别之间可空一行，见 §1.3 |

---

## 1. 格式规范

### 1.1 文件与编码

- 换行用 **LF**（`\n`），不要 CRLF。
- 文件结尾保留**一个**换行。
- 编码 **UTF-8，无 BOM**。
  > **⚠️ 踩过的坑**（boxHead 项目）：用 PowerShell `Set-Content -Encoding utf8` 改 `.tscn` 会写入
  > **UTF-8 BOM**，Godot 直接报 `Parse Error: Expected '['`，场景加载不出来。
  > 脚本化改 `.tscn` 时务必用无 BOM 编码（Python 默认无 BOM）。
- 缩进用 **Tab**，不用空格（`.editorconfig` 已配置）。
- 保存前用编辑器格式化：脚本编辑器内 `Ctrl + Alt + L`。

### 1.2 缩进

- 每个代码块比外层多一级缩进。
- 换行的**连续行**用**两级**缩进，以便与普通代码块区分。
- **例外**：数组、字典、枚举的续行只用**一级**缩进。

```gdscript
# 好：普通连续行用 2 级缩进
var need: float = clampf(level * 2.5,
		level * 1.2, 999)

# 好：数组 / 字典 / 枚举用 1 级缩进
const DIRS: Array[Vector2] = [
	Vector2(1, 0),
	Vector2(0, 1),
]
```

### 1.3 空行

- 函数之间空**两行**；函数内部用**一行**分隔逻辑段落。
- 成员声明块内部（signal/enum/const/export/var/@onready）**不空行**。
  同类成员连续写，不要一个变量一个空行：

  ```gdscript
  # 好：连续声明
  @onready var ani: AnimatedSprite2D = $ani
  @onready var bodyArea: Area2D = $bodyArea
  @onready var headArea: Area2D = $headArea

  # 不好：每个变量之间夹空行，浪费纵向空间
  @onready var ani: AnimatedSprite2D = $ani

  @onready var bodyArea: Area2D = $bodyArea
  ```

- 例外：**不同类别**的成员块之间可以空一行（例如 `@export` 块 → `@onready` 块）。
- `##` 文档注释紧贴它所描述的成员，注释与成员之间不空行。

### 1.4 行宽

- 单行**不超过 100 字符**，尽量控制在 80 以内（便于并排看代码）。

### 1.5 一行一语句

```gdscript
# 好
if hp <= 0:
	die()

# 坏
if hp <= 0: die()
```

唯一例外是三元表达式：

```gdscript
nextState = "attack" if inRange else "chase"
```

### 1.6 多行语句排版

长条件、长表达式用**括号**换行（优于反斜杠），并把 `and` / `or` 放在**续行行首**。

```gdscript
if (
		position.x > 200 and position.x < 400
		and velocity.y > 0
):
	pass
```

> 旧版 mario1 大量用反斜杠 `\` 续行，移植时改成括号换行。

### 1.7 不要多余的括号

```gdscript
# 好
if hasTarget():
	return

# 坏
if (hasTarget()):
	return
```

### 1.8 布尔运算符

用 `and` / `or` / `not`，不要 `&&` / `||` / `!`。

> 旧版 mario1 存在 `if !obj._dead` 这类写法，移植时**顺手改成 `not`**。

### 1.9 注释

- 普通注释用 `#`、文档注释用 `##`，符号后**必须跟一个空格**。
- 被注释掉的**代码不加空格**：`#print("disabled")`。
- 优先把注释写在**独立一行**；行尾注释只用于很短的说明。
- 注释用中文，说明**为什么**这么做，而不是复述代码在做什么。
- 数值型常量旁注明出处（例如 `# 旧版：constants.gd:235`），便于日后对照 DESIGN.md 校正。
- 默认不写注释；只有"为什么"不明显时才写（隐藏约束、反直觉的修正、旧版行为对照）。

### 1.10 空白 / 引号 / 数字

- 运算符两侧、逗号后各留一个空格；不要为"对齐"加多余空格。
- 字符串默认用**双引号**；仅当能减少转义时才用单引号。
- 浮点数不省略前后 0：写 `0.234`、`13.0`（不写 `.234`、`13.`）。
- 十六进制用小写：`0xff0000`。
- 大数字用下划线分隔：`1_234_567`（小于 100 万的数一般不必）。

### 1.11 尾随逗号

多行数组 / 字典 / 枚举的最后一项**加尾随逗号**（便于 diff 与增删条目）；单行列表**不加**。

---

## 2. 命名规范

### 2.1 总表

| 对象 | 本项目约定 | 示例 | 来源 |
| --- | --- | --- | --- |
| 函数 | **camelCase** | `func startBumped()` | 本项目约定（官方为 snake_case） |
| 变量 | **camelCase** | `var shootDelay` | 本项目约定（官方为 snake_case） |
| 私有函数 / 变量 | **camelCase，不加 `_` 前缀** | `var hasHit`、`func playJumpSound()` | 本项目约定（官方为 `_snake_case`） |
| 常量 | **CONSTANT_CASE** | `const BLOCK_SIZE = 32` | 官方 |
| 类名 `class_name` | **PascalCase** | `class_name Mario` | 官方 |
| 节点名 | **camelCase** | `bodyArea`、`headArea`、`ani` | 本项目约定（官方为 PascalCase） |
| 枚举名 | **PascalCase** | `enum MarioState` | 官方 |
| 枚举成员 | **PascalCase** | `MarioState.Small2Big` | 官方 |
| 信号 | **camelCase，过去式** | `signal marioDead` | 官方过去式 + 本项目 camelCase |
| Autoload 单例 | **PascalCase** | `Game`、`GameType`、`SoundUtil` | 官方 |
| 脚本 / 场景文件名 | **snake_case** | `mario.gd`、`brick_piece.tscn` | 官方（避免跨平台大小写问题） |

> **例外**：**Godot 引擎回调必须保留 `_` 前缀**（`_ready`、`_process`、`_physics_process`、
> `_input`、`_draw`、`_exit_tree`、`_notification`、`_init` 等），它们由引擎按名字调用，改名即失效。
>
> **另一个例外**：编辑器信号面板自动生成的回调仍是 `_on_xxx_yyy`（如 `_on_ani_animation_finished`），
> 方法名写死在 `.tscn` 的 `[connection method=...]` 里。**不要为了统一风格去改**，
> 那需要同时改场景文件，收益极低。代码里 `.connect()` 的回调统一命名 `onXxxYyy`。
>
> **与旧版的差异**：旧版 mario1 的状态/类型用字符串常量（`constants.stand`、`constants.goomba`）。
> 新版**状态**改用节点式状态机的**状态节点名**（`transitionTo(&"Walk")`，节点名 PascalCase，见 §6.6）；
> **类型**改用枚举（`GameType.ObjType.Goomba`），枚举名 PascalCase
> （不再沿用 boxHead 的 camelCase 枚举名——本项目没有历史枚举包袱）。

### 2.2 禁止占用 Godot 内置名（强制）

自定义变量 / 函数**不得**与 Godot 内置属性、方法、常量、信号重名，否则会产生遮蔽（shadowing）警告，
严重时导致运行期行为异常。

常见必须避开的名称（非完整清单）：

- **节点通用**：`name`、`owner`、`process_mode`、`scene_file_path`
- **`Node2D`**：`position`、`global_position`、`rotation`、`scale`、`skew`、`transform`、`z_index`、`visible`、`modulate`
- **`Control`**：`size`、`pivot_offset`、`focus_mode`、`theme`、`text`
- **`CollisionObject2D`**：`collision_layer`、`collision_mask`
- **`CharacterBody2D`**：`velocity`、`move_and_slide`、`move_and_collide`、`is_on_floor`
- **`Area2D`**：`monitoring`、`monitorable`、`area_entered`、`body_entered`
- **常见方法**：`get`、`set`、`connect`、`call`、`free`、`queue_free`、`duplicate`、`to_string`
- **全局函数**：`abs`、`min`、`max`、`clamp`、`lerp`、`randf`、`randi`、`print`、`range`、`sign`、`snapped`

> 拿不准就去 Godot 类文档里搜同名项；编辑器出现 "shadowed variable" 警告即说明已踩线。
> 旧版的 `var dir`、`var status`、`var type`、`var combo` 都是安全的，可沿用。
> 旧版 `object.gd` 的 `var rect` 在新版已无意义（形状交给 CollisionShape2D），不要保留。

### 2.3 函数参数不得与成员变量同名（强制）

参数名与成员变量同名会产生**遮蔽**：函数体内引用的是参数，而不是你以为的成员。

```gdscript
# ❌ 错：参数 speed 遮蔽了成员 speed
func setSpeed(speed: float) -> void:
	maxSpeed = speed          # 语义混乱

# ✅ 对：换个参数名，语义也更清楚
func setSpeed(newSpeed: float) -> void:
	maxSpeed = newSpeed
```

| 场景 | 做法 |
|---|---|
| 参数与成员同名 | 给参数换个更具体的名字（`speed` → `newSpeed`、`damage` → `dmg`） |
| 参数确实用不到 | 加下划线前缀（`_delta`、`_body`） |
| 布尔参数 | 用 `is` / `has` / `can` / `from` 开头（`isDead`、`fromFireball`） |

### 2.4 同类对象的交互接口必须统一（强制）

所有"能被消灭"的敌人、所有"能被顶撞"的图块，各自使用**同一套方法签名**，
否则调用方（马里奥踩敌、火球命中、头顶顶撞）会因参数不匹配在运行时报
`Invalid call to function ... Expected N argument(s)`。

```gdscript
## 敌人统一接口（示例，实现时按 DESIGN.md §6 细化）
func stomp() -> void            # 被踩
func hitByFireball() -> void    # 被火球/星星打死

## 可顶撞图块统一接口
func startBumped(isBig: bool) -> void   # 被顶撞（旧版 box1.gd 同名方法）
```

- 新增同类对象时，直接复制基类签名，不要自创。
- 用不到的参数加下划线前缀，避免未使用警告。

---

## 3. 类型与静态类型

### 3.1 所有声明都写显式类型（本项目约定）

> 官方风格是「能推断就用 `:=`」，**本项目相反**：为了可读性与统一，
> **成员变量、函数参数、返回值**一律写显式类型，不使用 `:=` 推断。
> **例外**：函数内部的**局部变量**可以不写类型（如 `var count = 0`）。

```gdscript
# 好
@export var shootDelay: int = 200
var maxSpeed: float = 170.0
var target: Node2D = null
var enemies: Array[Node2D] = []

const DIRS: Array[Vector2] = [Vector2(1, 0)]

func heal(amount: int) -> void:
	pass

func sum(a: float, b: float) -> float:
	return a + b
```

```gdscript
# 坏：用 := 或干脆不写类型
@export var shootDelay := 200
func heal(amount):
	pass
```

> 旧版 mario1 全部是无类型声明（`var big = false`），移植时**必须补类型**
> （`var isBig: bool = false`），这是移植工作的主要改动之一。

### 3.2 具体类型标注

- 变量 / 参数 / 返回值：`名字: 类型`；返回类型用 `-> 类型`。
- 数组元素类型：`Array[Vector2]`；字典键值类型：`Dictionary[String, int]`。
  **不支持嵌套**，如 `Array[Array[int]]` 是非法的。
- 即使不做泛型约束，成员变量也至少写 `Array` / `Dictionary`，不要留裸 `var`（局部变量除外）。
- `$路径` 无法被推断类型，必须显式声明：

```gdscript
@onready var ani: AnimatedSprite2D = $ani
```

### 3.3 空值安全

- 用 `as` 强转会**静默变 `null`**：拿到结果后必须判空再使用。
- 对象可能已被释放时，先用 `is_instance_valid()` 判断再访问。

```gdscript
var enemy := body as Enemy
if enemy == null:
	return
```

### 3.4 建议开启的警告

「项目设置 → Debug → GDScript」（需开启高级设置）中启用：
`UNTYPED_DECLARATION`、`INFERRED_DECLARATION` 以及 `UNSAFE_*` 系列，让编辑器帮忙盯住类型问题。

---

## 4. 文档注释

### 4.1 写法

- 文档注释用 `##`，写在**被说明成员的正上方**。
- 推荐分三块：**脚本类概述 / 脚本类详细描述 / 特殊标记**，块与块之间用一行空的 `##` 分隔。
- 普通块内注释用 `#`；只有会被导出到文档的内容才用 `##`。

```gdscript
class_name Mario
extends "res://script/object.gd"
## 马里奥主角脚本（枚举状态机版本）。
##
## 碰撞结构：bodyShape（静态地形）+ bodyArea（活动物体交互）+ headArea（大形态顶块）。
## 碰撞体尺寸与形态切换见 DESIGN.md §2.3 / §2.4。
```

### 4.2 特殊标记

| 用途 | 标记 |
| --- | --- |
| 文字教程 | `@tutorial: https://example.com` |
| 已弃用 | `@deprecated` / `@deprecated: 请改用 [AnotherClass]。` |
| 实验性 | `@experimental` |

### 4.3 交叉引用

文档注释内用 BBCode 引用其它符号，方便在编辑器里跳转：
`[method _ready]`、`[member isBig]`、`[signal marioDead]`、`[Mario]`、`[b]粗体[/b]`。

---

## 5. 代码顺序

### 5.1 脚本内顺序（本项目约定）

> **本项目约定**：常量/导出/成员在前，`_ready` 之后先写**自定义函数**，
> 其它 Godot 内置虚函数（`_process` / `_physics_process` / `_input` …）**放最后**。
> 这与官方推荐（`_init` / `_ready` 在最前、内置函数紧随）**正好相反**——生成代码时不要"纠正"它。

```text
01. @tool / @icon / @static_unload
02. class_name
03. extends
04. ## 类文档注释
05. signals
06. enums
07. constants
08. @export 变量
09. 普通成员变量（public 在前，private 在后；private 不加 `_` 前缀）
10. @onready 变量
11. _ready()（或初始化函数）
12. 自定义函数（public 在前，private 在后）
13. 其它 Godot 内置虚函数 / 回调（放最后）：
      _init / _enter_tree / _process / _physics_process /
      _input / _unhandled_input / _draw / _notification / _exit_tree ……
14. 内部类（inner class）
```

示例：

```gdscript
class_name Mario
extends "res://script/object.gd"
## 马里奥主角脚本。

const STOMP_BOUNCE_SPEED: float = 240.0   # 旧版：constants.gd:251 marioJumpMinSoeed

@export var playerId: int = 1

var isBig: bool = false
var isFire: bool = false

@onready var ani: AnimatedSprite2D = $ani
@onready var bodyArea: Area2D = $bodyArea
@onready var headArea: Area2D = $headArea
@onready var fsm: StateMachine = $StateMachine

func _ready() -> void:
	pass

# ---- 自定义函数放前面 ----
func startBumped(isBigMario: bool) -> void:
	pass


# ---- Godot 内置虚函数放最后 ----
func _physics_process(delta: float) -> void:
	pass
```

### 5.2 成员变量与局部变量

- 只在单个方法里用到的值，**不要**提成成员变量，就写成局部变量。
- 局部变量**就近声明**，靠近首次使用处。
- `@onready` 只用于缓存节点引用（它在 `_ready` 之前求值），不要在 `_init` 里用 `$路径`。

---

## 6. 项目架构设计

### 6.1 目录结构

完整目录树见 **DESIGN.md §7**。核心规则：

1. **`script/` 与 `scene/` 的目录结构一一对应**：同一个类别用同名子目录，
   `scene/enemy/goomba.tscn` ↔ `script/enemy/goomba.gd`，找场景就能找到脚本。
2. **新文件放对应类别的子目录**（player / enemy / item / map / fx / ui；通用框架放 `fsm/`）；
   移动/改名文件后必须同步更新所有引用
   （`preload` / `load` 的 `res://` 路径、`extends` 的路径、`.tscn` 的 `[ext_resource path]`、
   `project.godot` 的 autoload、`change_scene_to_file` 的字符串）。**别忘了 `.gd.uid` 边车要一起搬。**
3. 只有被多个类别共用的基础场景/脚本才留在 `scene/`、`script/` 根部
   （当前是 `object.tscn` / `object.gd` / `static.tscn`）。
4. 场景名与脚本名对应（`goomba.tscn` ↔ `goomba.gd`），便于查找。

> **移动文件的标准做法**：改完用
> `F:/Godot_v4.7.2-stable_win64_console.exe --headless --editor --path . --quit`
> 跑一遍，确认没有 `Parse Error` / `Failed to load`。

### 6.2 复用：基础场景 + 基础脚本（本项目约定）

> 出现可复用的功能时，**先做一份基础场景 + 基础脚本**，后续同类对象继承 / 实例化它，只覆盖差异。

现有映射（新增同类对象时挂到对应基类下）：

| 基类场景 / 脚本 | 子类 | 关系 |
| --- | --- | --- |
| `scene/object.tscn` + `script/object.gd`（CharacterBody2D） | mario、各敌人、各物品、火球 | 继承场景 |
| `scene/static.tscn`（StaticBody2D） | brick、box、pipe、collision | 继承场景 |

- **数值差异优先在子场景的 Inspector 里改**，不要在子脚本里重新赋值。
- 只有**行为差异**才在子脚本里覆盖方法。
- 基类优先加 `class_name`，子类写 `extends BaseName`；
  基类没有 `class_name` 时才用路径继承 `extends "res://script/xxx.gd"`。

### 6.3 节点与属性设置（本项目约定）

> **节点一律在 `.tscn` 里创建，不要在脚本里用 `Node.new()` + `add_child()` 去搭结构。**

能在编辑器里画出来的东西，就属于场景：

| 情况 | 做法 |
|---|---|
| 结构固定、场景里能预置的节点（碰撞体、Area、相机、UI、动画……） | **`.tscn` 里创建** |
| 数量和内容在运行期才确定（火球、敌人、砖块碎片、掉落物） | 代码实例化 `PackedScene` |

```gdscript
# 好：节点在场景里，脚本只拿引用
@onready var headArea: Area2D = $headArea

# 坏：场景里本来就能画出来，却在代码里造
headArea = Area2D.new()
headArea.name = "headArea"
add_child(headArea)
```

理由：

- 结构能在编辑器里**看见**，调碰撞形状/调层不用跑游戏
- 实例化 `PackedScene` 比 `new()` + 一堆属性赋值更快、更不容易漏
- 代码只管**逻辑**，不负责**搭场景**，职责清晰

> 在场景里添加节点时，属性**尽量在编辑器 Inspector 里直接设置**，不要全用代码赋值。

- 位置、形状尺寸、碰撞层/掩码、动画帧、主题等**静态属性** → Inspector。
- 只有**运行期才确定**的值才在代码里设置（如形态切换时改 `shape.size`，见 DESIGN.md §2.4）。

> **⚠️ 场景资源文件里不能写注释。** `.tscn` / `.tres` 是 Godot 的**文本资源格式**，
> 它**不支持 `#` 注释** —— 写了会让整个资源报 `Parse Error`，场景直接加载失败。
> 要给某个属性留说明，写到**脚本的 `##` 文档注释**、DESIGN.md 或提交信息里。
>
> 同理，脚本化改 `.tscn` 时不要引入 **UTF-8 BOM**（见 §1.1）。

### 6.4 单例（Autoload）

- 跨场景共享的状态与事件放在 `autoload/`，用 **PascalCase** 注册名，全局直接访问
  （`Game`、`GameType`、`Settings`、`SoundUtil`）。
- Autoload 可以是场景（如 `SoundUtil="*res://scene/audio/sound_util.tscn"`），
  这样音频播放器等节点结构仍遵守「节点在场景里建」的约定（§6.3）。
- 单例之间不要强耦合；对外用 `signal` 暴露事件，其它系统监听而非直接调用。
- 注意：**Autoload 的枚举值不是编译期常量**，所以用它做 key 的表只能写 `var`，不能写 `const`。
- 全局游戏数据（分数/金币/生命/关卡进度）只放 `Game`，不要散落在各场景。

### 6.5 数据与逻辑分离

- 物理数值、分数表、敌人表集中在 `GameType` 与 DESIGN.md §4，逻辑只读数据，不硬编码分支。
- 目标：**新增条目只加数据、不改逻辑**。
- 关卡数据沿用旧版 JSON（DESIGN.md §5.1），加载逻辑与图块行为分离。

### 6.6 状态机（本项目约定）

主角与敌人 AI 用**节点式状态机**（`script/fsm/`，移植自 boxHead），不要写成一长串 `if state == ...`：

```text
[mario (CharacterBody2D, script: player/mario.gd)]
└─ [StateMachine (script: fsm/state_machine.gd)]
    ├─ Stand / Walk / Jump / Fall / Crouch / Dead ...   ← 每个是 Node + extends State
```

- 状态脚本 `extends State`，实现 `enter()` / `exit()` / `physicsUpdate()` / `processUpdate()`。
- 状态**只声明"想去哪"**，调用 `transitionTo(&"状态名", msg)`；切换由 `StateMachine` 统一执行。
- 状态自身不持有宿主逻辑，通过 `actor` 访问宿主（`var m: Mario: get: return actor as Mario`）。
- 需要传参就用 `msg` 字典（如 `{"keepSpeed": true}`），不要状态之间直接互相引用。
- FSM 基类场景统一复用 `scene/fsm/state_machine.tscn` 与 `scene/fsm/state.tscn`；
  角色场景实例化 StateMachine，具体状态作为其 Node 子节点挂载 `extends State` 脚本，
  脚本放在对应类别的 `xxx_states/` 子目录中。
- 宿主只保留共享能力（移动/动画/碰撞判定），`@onready var fsm: StateMachine = $StateMachine`，
  外部强制切状态用 `fsm.transitionTo(&"Dead")`，整体暂停用 `fsm.enabled = false`。
- 状态机用法细节见 DESIGN.md §3.1；框架源码注释（`state_machine.gd` 头部）有完整约定。

### 6.7 信号驱动

- 模块间通信优先用 `signal`，少用直接引用。
- 信号名用**过去式 + camelCase**：`marioDead`、`marioStateChanged`、`brickBroken`、`itemCollected`。
- 在 `_ready()` 里连接；连接到节点的信号会在节点释放时自动断开，无需手动 `disconnect`。
- Area2D 的 `body_entered` / `area_entered` 回调里**先判类型再处理**（§3.3）。

### 6.8 分组与物理层

- 同类对象入组，方便批量查找：`mario`、`enemy`、`item`、`brick`、`box`。
- 物理层严格按 **DESIGN.md §2.7** 的表使用（terrain / player / enemy / item / projectile /
  playerArea / bumpable），在 Inspector 里配置，不要凭记忆写数字。
- **碰撞层/掩码是静态属性**：在场景里设好；只有运行期变化（如 headArea 启用/禁用）才用代码。
- 形态切换碰撞体尺寸时，遵守"脚底世界坐标不变"原则（DESIGN.md §2.4）。

### 6.9 国际化

- 玩家可见文案预留 `tr()`（UI 以数字为主：分数/时间/金币，文案量少）。
- 暂不建 `lang/` 翻译表；需要时再补，**不要硬编码中文到 UI 节点**。

---

## 7. Godot 最佳实践

### 7.1 节点引用

- 用 `@onready` + `$路径` 缓存节点引用，不要在 `_process` 里反复 `get_node()`。
- `$路径` 只在父节点**已就绪**（`_ready` 之后）时才可用，`_init` 里不能用。

### 7.2 生命周期与性能

- 不需要每帧更新的节点，用 `set_process(false)` / `set_physics_process(false)` 关掉回调。
- 移动 / 动画优先用 `Tween`、`AnimationPlayer`，少在 `_process` 里手写插值。
- 计时用 `Timer` 节点或 `await get_tree().create_timer(秒).timeout`，少用自增计数
  （旧版的 `bubbletimer += 1` 这类帧计数移植时改成秒制）。
- `_process` / `_physics_process` 里避免分配对象（新建 `Vector2(...)`、数组、拼接字符串）。
- 物理移动一律走 `move_and_slide()`（CharacterBody2D），**不要**手动改 `position` 做常规移动；
  只有形态切换补偿、顶块边缘修正这类"瞬时调整"才直接改 `position`（DESIGN.md §2.4 / §2.5）。

### 7.3 资源加载

- 固定路径的资源用 `preload()`（编译期加载，路径写错立即报错）。
- 只有运行期才知道路径的才用 `load()`（如关卡 JSON）。
- 频繁复用的场景 / 资源缓存到常量或成员变量，不要每次使用都 `load`。
- ⚠️ `preload` 的路径是**硬编码**的：移动场景文件后务必同步改（见 §6.1 规则 2）。

### 7.4 信号连接

```gdscript
func _ready() -> void:
	bodyArea.body_entered.connect(onBodyEntered)
	Game.marioDead.connect(onMarioDead)
```

- 优先在代码里 `.connect()`（便于检索），或使用编辑器「节点 → 信号」面板连接。
- 回调命名统一 `onXxxYyy`（camelCase）。**编辑器连的信号仍是 `_on_xxx`，不要改**（见 §2.1）。
- ⚠️ 在**编辑器**里连的信号，方法名写死在 `.tscn` 的 `[connection ... method=...]` 里，改名时必须一起改。

### 7.5 安全与健壮性

- 对象可能已被释放时，先用 `is_instance_valid(node)` 判断再访问。
- 节点 `free()` 之后读取它的成员**不会报错，但会静默变 `null`**；需要的数据必须在 `free()` **之前**取出。
- `await` 之后要确认目标仍然有效，再继续操作。
- 释放节点用 `queue_free()`，不要直接 `free()`。
- 需要下一帧再执行用 `call_deferred()`（物理回调里增删碰撞体/节点时尤其需要）。
- 除法/取模前先确认分母不为 0。

---

## 8. 提交前审查清单

- [ ] 命名：函数/变量 camelCase，常量 CONSTANT_CASE，类/枚举 PascalCase，信号过去式。
- [ ] 私有成员**没有** `_` 前缀；Godot 引擎回调**保留** `_`。
- [ ] 没有与 Godot 内置名（属性 / 方法 / 全局函数）重名。
- [ ] 成员变量 / 参数 / 返回值类型全部显式声明；无 `:=` 推断、无裸 `var`（局部变量可省略类型）。
- [ ] 脚本顺序：`常量 → @export → 成员 → @onready → _ready → 自定义函数 → 其它内置虚函数放最后`。
- [ ] 静态属性（含碰撞层/掩码）都在场景 Inspector 里设置，没有堆在代码里。
- [ ] 可复用逻辑已抽成「基础场景 + 基础脚本」，没有重复造轮子。
- [ ] 行为走节点式状态机（`StateMachine` + `State` 子节点），没有写回 `if state == ...` 分发长链。
- [ ] Tab 缩进、行宽 ≤ 100、**UTF-8 无 BOM**、LF 换行。
- [ ] 注释：`#` / `##` 后有空格；文档注释用 `##` 写在成员上方。
- [ ] 模块间用信号通信；信号在 `_ready` 中连接。
- [ ] 无 `get_node()` 出现在 `_process`；无用回调已 `set_process(false)`。
- [ ] 节点释放 / `await` 之后访问做了有效性判断；除法做了除零保护。
- [ ] **移动或改名文件后**，所有引用（`preload` / `load` / `.tscn` 的 `[ext_resource]` / autoload /
      `change_scene_to_file`）已同步更新，`.gd.uid` 边车一起搬。
- [ ] `.tscn` / `.tres` 里**没有 `#` 注释**，且文件**没有 BOM**。
- [ ] 数值改动已与 DESIGN.md §4 核对过，或回写了 DESIGN.md 并说明原因。
- [ ] 跑过 `F:/Godot_v4.7.2-stable_win64_console.exe --headless --editor --path . --quit`，
      无 `Parse Error` / `Failed to load`。