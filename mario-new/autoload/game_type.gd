extends Node
## GameType —— 全局类型与常量定义（autoload 单例）。
##
## 移植自旧版 mario1/scripts/constants.gd 的类型定义，字符串常量改为枚举。
## 角色/敌人的状态常量不再保留：改为节点式状态机的状态节点（DESIGN.md §3.1）。
## 物理数值见 DESIGN.md §4，实现对应模块时再列入。

const BLOCK_SIZE: int = 32
const MARIO_ACCELERATION: float = 240.0
const MARIO_RUN_ACCELERATION: float = 400.0
const MARIO_WALK_MAX_SPEED: float = 170.0
const MARIO_RUN_MAX_SPEED: float = 330.0
const MARIO_SLIDE_FRICTION: float = 700.0
const MARIO_CROUCH_FRICTION: float = 440.0
const MARIO_GRAVITY: float = 1800.0
const MARIO_JUMP_GRAVITY: float = 1000.0
const MARIO_JUMP_SPEED: float = 500.0
const MARIO_MAX_FALL_SPEED: float = 900.0
const MARIO_DEATH_GRAVITY: float = 1000.0     # DESIGN.md §4.1 marioDeathGravity
const MARIO_DEATH_JUMP_SPEED: float = 400.0   # 旧版无常量，取跳起初速 80% 的手感档，验证后回写 §4.1

## 对象类型（旧 constants.gd:147-196）
enum ObjType {
	Empty,
	Mario,
	Goomba,
	Koopa,
	Mushroom,
	Star,
	Fireflower,
	Coin,
	Mushroom1Up,
	Fireball,
	Coins6,
	Box,
	Brick,
	BrickPiece,
	Pipe,
	Bg,
	Pole,
	CheckPoint,
	CastlePos,
	Plant,
	PipeIn,
	PipeOut,
	BigCoin,
	Platform,
	Collision,
	Beetle,
	CastleFlag,
	SpinFireball,
	Bridge,
	Bowser,
	Fire,
	Axe,
	Vine,
	JumpingBoard,
	Cheapcheap,
	Bloober,
	Podoboo,
	BulletBill,
	Lakitu,
	HammerBro,
	Bubble,
	Spiny,
	Hammer,
	Cannon,
	LinkPlatform,
	StaticPlatform,
	Flyingfish,
	Figures,
	Maze,
	MazeGate,
}

## 方向（旧 constants.gd:198-202）
enum Direction {
	Left,
	Right,
	Up,
	Down,
}

## 游戏流程状态（旧 constants.gd:10-22，Game 单例使用）
enum GameState {
	StateChange,
	StartState,
	Freeze,
	FlagDown,
	InCastle,
	Pause,
	GameEnd,
	NextLevel,
	GameIdle,
	GameRestart,
	NextSublevel,
	LoadSublevel,
}

## 箱子状态（旧 constants.gd:24-27）
enum BoxState {
	Resting,
	Bumped,
	Opened,
}

## 物品状态（旧 constants.gd:29-33，蘑菇/星星等简单物品用）
enum ItemState {
	Growing,
	Moving,
	Stop,
	Jumping,
}

const SCORE_LIST: Array[int] = [100, 200, 400, 500, 800, 1000, 2000, 4000, 5000, 8000]
const KOOPA_SCORE: Array[int] = [500, 800, 1000, 2000, 4000, 5000, 8000]

## 敌人参数（DESIGN.md §4.3；栗子怪速度为新增档，验证手感后回写本表）
const ENEMY_GRAVITY: float = 1800.0
const ENEMY_MAX_FALL_SPEED: float = 900.0
const ENEMY_SPAWN_AHEAD_DISTANCE: float = 64.0   # 相机右缘再往前该距离即生成
const ENEMY_DESPAWN_BEHIND_DISTANCE: float = 320.0  # 落后相机左缘该距离则回收
const SHELL_SLIDE_SPEED: float = 330.0           # 旧 koopa.gd slidingSpeed
const STOMP_BOUNCE_SPEED: float = 240.0          # 旧版 marioJumpMinSoeed（DESIGN.md §4.1）
const LEVEL_FLOOR_Y: float = 480.0               # 低于此 y 视为掉出关卡（mari0 self.y >= 15 tile）

## 火球参数（旧 fireball.gd:8-9、mario1.gd:15、constants.gd fireballGravity/maxYVel）
const FIREBALL_SPEED: float = 550.0
const FIREBALL_BOUNCE_SPEED: float = 400.0
const FIREBALL_GRAVITY: float = 1600.0
const FIREBALL_MAX_FALL_SPEED: float = 900.0
const FIREBALL_SHOOT_COOLDOWN: float = 0.2   # 旧 shootDelay=200ms
const FIREBALL_MAX_ALIVE: int = 2            # 旧 getPlayerBulletCount < 2

## 星星无敌（旧 constants.gd invincibleEndime=720 帧 → 秒制；闪烁节奏按帧换算）
const STAR_INVINCIBLE_TIME: float = 12.0
const STAR_FLASH_INTERVAL: float = 0.05

## 图块 JSON 中属于敌人的类型 → 生成场景
var ENEMY_SPAWN_SCENES: Dictionary[String, PackedScene] = {
	"goomba": preload("res://scene/enemy/goomba.tscn"),
	"koopa": preload("res://scene/enemy/koopa.tscn"),
}
const BRICK_SCORE: int = 50
const COIN_SCORE: int = 200

const BRICK_PIECE_SCENE: PackedScene = preload("res://scene/fx/brick_piece.tscn")
const BOX_OPENED_COLOR: Color = Color(0.45, 0.42, 0.35, 1)

## 调色板置换槽位（源色取自 sprite/mario_small.png 实际用色，第 4 槽留给后续素材）
const MARIO_COLOR_SLOTS: Array[Color] = [
	Color(0.416, 0.420, 0.016, 1.0),
	Color(0.694, 0.204, 0.145, 1.0),
	Color(0.890, 0.616, 0.145, 1.0),
	Color(0.984, 0.839, 0.643, 1.0),
]
## 正常形态：目标色与源色一致（不换色）
const MARIO_PALETTE_NORMAL: Array[Color] = [
	Color(0.416, 0.420, 0.016, 1.0),
	Color(0.694, 0.204, 0.145, 1.0),
	Color(0.890, 0.616, 0.145, 1.0),
	Color(0.984, 0.839, 0.643, 1.0),
]
## 火焰形态：深色衣物转红、红帽衫转白（占位配色，待正式素材校正）
const MARIO_PALETTE_FIRE: Array[Color] = [
	Color(0.694, 0.204, 0.145, 1.0),
	Color(0.984, 0.969, 0.937, 1.0),
	Color(0.890, 0.616, 0.145, 1.0),
	Color(0.984, 0.839, 0.643, 1.0),
]

## 形态外观枚举
enum Costume {
	Normal,
	Fire,
}

## 星星无敌闪烁的四套配色（旧版 red/green/black/white 四张贴表）：
## 只替换第 2 槽（帽子与上衣），其余槽位保持原色
const MARIO_PALETTE_STAR_0: Array[Color] = [
	Color(0.416, 0.420, 0.016, 1.0),
	Color(0.694, 0.204, 0.145, 1.0),
	Color(0.890, 0.616, 0.145, 1.0),
	Color(0.984, 0.839, 0.643, 1.0),
]
const MARIO_PALETTE_STAR_1: Array[Color] = [
	Color(0.416, 0.420, 0.016, 1.0),
	Color(0.160, 0.620, 0.240, 1.0),
	Color(0.890, 0.616, 0.145, 1.0),
	Color(0.984, 0.839, 0.643, 1.0),
]
const MARIO_PALETTE_STAR_2: Array[Color] = [
	Color(0.416, 0.420, 0.016, 1.0),
	Color(0.130, 0.130, 0.130, 1.0),
	Color(0.890, 0.616, 0.145, 1.0),
	Color(0.984, 0.839, 0.643, 1.0),
]
const MARIO_PALETTE_STAR_3: Array[Color] = [
	Color(0.416, 0.420, 0.016, 1.0),
	Color(0.950, 0.950, 0.950, 1.0),
	Color(0.890, 0.616, 0.145, 1.0),
	Color(0.984, 0.839, 0.643, 1.0),
]
## 数组套数组只能声明为无类型内层（CODE_STYLE §3.2）
var STAR_PALETTES: Array[Array] = [
	MARIO_PALETTE_STAR_0,
	MARIO_PALETTE_STAR_1,
	MARIO_PALETTE_STAR_2,
	MARIO_PALETTE_STAR_3,
]

## 对象类型 → 场景（Autoload 枚举不是编译期常量，用 var；CODE_STYLE §6.4）
var OBJ_SCENES: Dictionary[ObjType, PackedScene] = {
	ObjType.Mushroom: preload("res://scene/item/mushroom.tscn"),
	ObjType.Mushroom1Up: preload("res://scene/item/mushroom_1up.tscn"),
	ObjType.Fireflower: preload("res://scene/item/fireflower.tscn"),
	ObjType.Star: preload("res://scene/item/star.tscn"),
	ObjType.Coin: preload("res://scene/item/coin.tscn"),
}

## 箱子 spriteIndex → 内容物（旧版 1-1.json 约定：0=金币、3=蘑菇）
var BOX_CONTENT: Dictionary[int, ObjType] = {
	0: ObjType.Coin,
	1: ObjType.Fireflower,
	2: ObjType.Star,
	3: ObjType.Mushroom,
	4: ObjType.Mushroom1Up,
}

## 关底收尾参数（mari0 castleflagmove / firework 段，单位换算为 px 与秒）
const CASTLE_FLAG_HEIGHT: float = 48.0         # mari0 castleflagstarty 1.5 tile
const CASTLE_FLAG_SPEED: float = 96.0          # mari0 castleflagspeed 3 tile/s
const FIREWORK_DELAY: float = 0.55             # mari0 fireworkdelay
const FIREWORK_END_TIME: float = 2.0           # mari0 endtime（最后一发后的停留）
const FIREWORK_SCORES: Array[int] = [500, 1000, 2000]

## 旗杆流程参数（移植自 mari0 mario.lua / variables.lua:320-343，单位改为 px 与秒）
const FLAG_POLE_HEIGHT: float = 288.0          # 杆高 9 tile（mari0 flag len=9）
const FLAG_POLE_X_OFFSET: float = 8.0          # 杆中心相对标记格中心（mari0 flagx+6/16）
const FLAG_SLIDE_TIME: float = 0.9             # mari0 flagdescendtime
const FLAG_CLIMB_FRAME_DELAY: float = 0.07     # mari0 flagclimbframedelay（换爬杆帧后用）
const FLAG_PAUSE_TIME: float = 0.6             # mari0 flaganimationdelay
const FLAG_WALK_DISTANCE: float = 192.0        # 走过杆右侧该距离后离场（mari0 6 tile）
const FLAG_TIME_TICK: float = 0.0166667        # 时间分结算节奏 1/60s（mari0 scoresubtractspeed）
const FLAG_TIME_SCORE: int = 50                # 每扣 1 时间的得分
## 抓杆高度分档：距杆底高度阈值（px），对照 mari0 flagvalues 换算为 (14-y)*32
## （mari0 原值 {9.81,7.31,5.81,2.94} tile，其地面基准为 14；抓得越高分数越高）
const FLAG_HEIGHT_BANDS: Array[float] = [134.0, 214.0, 262.0, 354.0]
const FLAG_SCORES: Array[int] = [100, 400, 800, 2000, 5000]

## 踩敌连击分数（旧版按 scoreList 递进，超出表尾取最高档）
func getComboScore(comboCount: int) -> int:
	if comboCount <= 0:
		return SCORE_LIST[0]
	return SCORE_LIST[mini(comboCount - 1, SCORE_LIST.size() - 1)]

## 火球击杀分数（旧 fireBallScore；键改用敌人 type 字符串，省掉枚举名大小写换算）
var fireBallScore: Dictionary[String, int] = {
	"goomba": 100,
	"koopa": 200,
	"plant": 200,
	"bloober": 200,
	"cheapcheap": 200,
	"flyingfish": 200,
	"lakitu": 200,
	"hammerBro": 1000,
	"spiny": 200,
}


## 火球击杀得分：表内敌人按旧值，其余取最低档
func getFireballScore(enemyType: String) -> int:
	return fireBallScore.get(enemyType, SCORE_LIST[0])