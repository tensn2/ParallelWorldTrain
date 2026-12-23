extends Node2D

const W := 1152.0
const H := 648.0
const BG := Color("0b1220")
const PANEL := Color("121d31")
const PANEL_2 := Color("182944")
const CYAN := Color("67e8f9")
const AMBER := Color("fbbf24")
const RED := Color("fb7185")
const GREEN := Color("86efac")
const MUTED := Color("9fb2c8")

var mode := "train"
var fuel := 72
var crystal := 4
var hull := 68
var supplies := 9
var signal_strength := 0
var explore_step := 0
var attack_step := 0
var message := "列车停靠在出生锚域。先检查车厢，再决定是否下车。"
var toast_timer := 0.0
var player_pos := Vector2(0, 0)
var interactables := [Vector2(0, 0), Vector2(0, 0)]

func _ready() -> void:
	queue_redraw()

func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				set_mode("train")
			KEY_2:
				set_mode("explore")
			KEY_3:
				set_mode("attack")
			KEY_SPACE:
				handle_primary()
			KEY_E:
				handle_interact()
			KEY_R:
				handle_repair()
			KEY_ESCAPE:
				set_mode("train")
			KEY_W, KEY_A, KEY_S, KEY_D:
				move_player(event.keycode)

func set_mode(next: String) -> void:
	mode = next
	if mode == "train":
		message = "列车停靠在出生锚域。整理资源并准备外勤。"
	elif mode == "explore":
		explore_step = 0
		player_pos = Vector2(440, 430)
		message = "废弃换乘站外围仍在坍塌。收集材料，找到定界炉维护室。"
	elif mode == "attack":
		attack_step = 0
		message = "预警！掠夺列车切入轨道。关闭车门或启动炮位。"
	toast_timer = 3.0
	queue_redraw()

func handle_primary() -> void:
	if mode == "train":
		if fuel < 10:
			message = "燃料不足，无法离站。先完成外勤或拆解废料。"
		else:
			fuel -= 4
			set_mode("explore")
	elif mode == "explore":
		if explore_step < 3:
			explore_step += 1
			supplies += 2
			message = ["你从站厅翻出净水和电池。", "破碎隧道里有可用的墙板。", "定界炉维护室的门锁失效了。"][explore_step - 1]
		else:
			crystal += 2
			signal_strength = 1
			set_mode("attack")
			message = "小型异界兽被击退。你读取到 0132 号列车的旧记录，但返回月台时袭击已经开始。"
	elif mode == "attack":
		if attack_step == 0:
			attack_step = 1
			message = "炮位锁定登车点。下一步要在车厢内守住定界炉。"
		elif attack_step == 1:
			attack_step = 2
			hull = max(0, hull - 8)
			message = "敌人撞开外墙，车体受损。你赶在炉芯暴露前清空车门。"
		else:
			attack_step = 3
			supplies = max(0, supplies - 1)
			message = "袭击结束。掠夺者撤离，车厢留下了可追踪的信标。"
			set_mode("train")
	toast_timer = 4.0
	queue_redraw()

func handle_interact() -> void:
	if mode == "train":
		message = "车厢网格：储物箱、工作台、炮位。按 R 维修，按空格出发。"
	elif mode == "explore":
		if explore_step >= 2:
			message = "维护室终端：记录片段标记了一个禁区坐标。按空格读取并返回列车。"
		else:
			message = "这里没有可用交互物。沿着蓝色标记继续深入。"
	elif mode == "attack":
		message = "炮位控制台：按空格执行当前防守指令。"
	toast_timer = 3.0
	queue_redraw()

func handle_repair() -> void:
	if mode != "train":
		message = "只有回到列车后才能维修。"
	elif supplies >= 3 and hull < 100:
		supplies -= 3
		hull = min(100, hull + 18)
		message = "你用废弃站墙板加固外墙。车体耐久恢复。"
	else:
		message = "维修需要 3 个材料，或车体已经处于满耐久。"
	toast_timer = 3.0
	queue_redraw()

func move_player(key: Key) -> void:
	if mode != "explore":
		return
	var dir := Vector2.ZERO
	if key == KEY_W: dir.y -= 1
	if key == KEY_S: dir.y += 1
	if key == KEY_A: dir.x -= 1
	if key == KEY_D: dir.x += 1
	player_pos += dir * 18.0
	player_pos.x = clamp(player_pos.x, 330.0, 960.0)
	player_pos.y = clamp(player_pos.y, 220.0, 500.0)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, W, H), BG)
	draw_header()
	if mode == "train":
		draw_train()
	elif mode == "explore":
		draw_explore()
	else:
		draw_attack()
	draw_footer()
	if toast_timer > 0:
		draw_rect(Rect2(28, H - 112, W - 56, 42), Color(0.04, 0.09, 0.15, 0.96), true)
		draw_string(ThemeDB.fallback_font, Vector2(48, H - 84), message, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)

func draw_header() -> void:
	draw_rect(Rect2(0, 0, W, 82), Color("0e192b"), true)
	draw_string(ThemeDB.fallback_font, Vector2(32, 34), "0132 号界域列车", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, CYAN)
	draw_string(ThemeDB.fallback_font, Vector2(32, 61), "出生锚域 · 废弃换乘站  /  垂直切片", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, MUTED)
	var stats := ["燃料 %d" % fuel, "定界晶 %d" % crystal, "车体 %d%%" % hull, "物资 %d" % supplies]
	var x := 620.0
	for s in stats:
		draw_rect(Rect2(x, 22, 112, 34), PANEL_2, true)
		draw_string(ThemeDB.fallback_font, Vector2(x + 12, 44), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		x += 122.0

func draw_footer() -> void:
	draw_string(ThemeDB.fallback_font, Vector2(32, H - 26), "[1]列车  [2]外勤  [3]袭击  [WASD]移动  [E]交互  [R]维修  [空格]执行", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, MUTED)

func draw_train() -> void:
	draw_string(ThemeDB.fallback_font, Vector2(38, 126), "列车整理", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(38, 153), "把列车当作家、移动基地和即将被攻破的战场。", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, MUTED)
	# track and train
	draw_rect(Rect2(58, 400, 1036, 10), Color("26364f"), true)
	for i in range(14):
		draw_rect(Rect2(64 + i * 78, 410, 42, 8), Color("1b2940"), true)
	# engine
	draw_rect(Rect2(112, 270, 230, 120), Color("243b5a"), true)
	draw_rect(Rect2(132, 292, 112, 56), Color("101a2a"), true)
	draw_rect(Rect2(266, 292, 48, 56), AMBER, true)
	draw_string(ThemeDB.fallback_font, Vector2(130, 372), "定界炉 / 动力炉", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	# carriage grid
	draw_rect(Rect2(390, 248, 520, 142), PANEL_2, true)
	for c in range(8):
		for r in range(2):
			draw_rect(Rect2(410 + c * 58, 268 + r * 54, 48, 44), Color("203654") if (c + r) % 2 == 0 else Color("1d304a"), true)
	draw_rect(Rect2(410, 268, 48, 44), Color("355f79"), true)
	draw_string(ThemeDB.fallback_font, Vector2(424, 297), "箱", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	draw_rect(Rect2(526, 322, 48, 44), Color("69583b"), true)
	draw_string(ThemeDB.fallback_font, Vector2(537, 350), "台", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(410, 430), "基础车厢  /  等级 1  /  可自由布置", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, MUTED)
	draw_rect(Rect2(936, 274, 94, 82), Color("3b2738"), true)
	draw_string(ThemeDB.fallback_font, Vector2(953, 316), "炮位", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, RED)
	draw_string(ThemeDB.fallback_font, Vector2(952, 340), "待机", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	draw_rect(Rect2(38, 474, 410, 86), PANEL, true)
	draw_string(ThemeDB.fallback_font, Vector2(58, 505), "当前目标", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, AMBER)
	draw_string(ThemeDB.fallback_font, Vector2(58, 532), "完成维护室调查，带回定界晶。", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(58, 555), "随后将触发第一次列车袭击。", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, MUTED)

func draw_explore() -> void:
	draw_string(ThemeDB.fallback_font, Vector2(38, 126), "外勤探索 · 废弃换乘站", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(38, 153), "WASD移动，空格执行搜刮/调查。风险会随深入增加。", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, MUTED)
	# map area
	draw_rect(Rect2(300, 190, 700, 340), Color("111d2b"), true)
	draw_rect(Rect2(320, 380, 190, 110), Color("2a3d57"), true)
	draw_string(ThemeDB.fallback_font, Vector2(340, 420), "列车停靠月台", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	draw_rect(Rect2(560, 230, 180, 130), Color("263a4d"), true)
	draw_string(ThemeDB.fallback_font, Vector2(580, 270), "废弃站厅", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	draw_rect(Rect2(760, 380, 200, 110), Color("3a3148"), true)
	draw_string(ThemeDB.fallback_font, Vector2(780, 420), "定界炉维护室", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, AMBER)
	# tunnel path
	draw_line(Vector2(500, 425), Vector2(560, 295), Color("4e7596"), 14)
	draw_line(Vector2(740, 295), Vector2(760, 425), Color("4e7596"), 14)
	# player marker
	draw_circle(player_pos, 12, CYAN)
	draw_circle(player_pos, 22, Color(CYAN, 0.18))
	# objectives
	draw_rect(Rect2(38, 205, 220, 265), PANEL, true)
	draw_string(ThemeDB.fallback_font, Vector2(58, 238), "探索进度", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, AMBER)
	var labels := ["[ ] 搜刮站厅", "[ ] 穿过破碎隧道", "[ ] 读取维护室记录"]
	for i in range(3):
		var done := explore_step > i
		draw_string(ThemeDB.fallback_font, Vector2(58, 285 + i * 46), ("[x] " if done else "[ ] ") + labels[i].substr(4), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, GREEN if done else Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(58, 432), "空格：推进当前节点", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, MUTED)
	draw_string(ThemeDB.fallback_font, Vector2(58, 454), "E：查看附近对象", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, MUTED)

func draw_attack() -> void:
	draw_string(ThemeDB.fallback_font, Vector2(38, 126), "列车袭击 · 预警 / 登车 / 反击", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(38, 153), "每个阶段都会留下真实后果。优先保护定界炉。", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, MUTED)
	# train defense view
	draw_rect(Rect2(140, 240, 820, 176), PANEL_2, true)
	for i in range(5):
		draw_rect(Rect2(180 + i * 150, 270, 120, 112), Color("243b5a") if i == 0 else Color("1f334d"), true)
		draw_string(ThemeDB.fallback_font, Vector2(198 + i * 150, 330), "车头" if i == 0 else ("车厢 %d" % i), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		if i == 0:
			draw_circle(Vector2(240, 300), 14, AMBER)
	# enemy markers
	for pos in [Vector2(260, 195), Vector2(610, 195), Vector2(820, 195)]:
		draw_circle(pos, 14, RED)
		draw_line(pos + Vector2(0, 14), Vector2(pos.x, 240), RED, 3)
	draw_string(ThemeDB.fallback_font, Vector2(180, 460), "敌人从门和外墙进入", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, RED)
	draw_string(ThemeDB.fallback_font, Vector2(180, 488), "当前阶段：" + ("预警" if attack_step == 0 else ("登车" if attack_step == 1 else "反击")), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, AMBER)
	draw_string(ThemeDB.fallback_font, Vector2(180, 516), "空格：执行防守指令", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, MUTED)
