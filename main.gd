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
var explore_zone := 0
var station_salvaged := false
var tunnel_salvaged := false
var maintenance_boss_defeated := false
var maintenance_record_read := false
var maintenance_boss_round := 0
var carriage_level := 1
var fuel_capacity := 72
var trade_completed := false
var chapter_complete := false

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
			KEY_T:
				handle_trade()
			KEY_U:
				handle_upgrade()
			KEY_ESCAPE:
				set_mode("train")
			KEY_W, KEY_A, KEY_S, KEY_D:
				move_player(event.keycode)

func set_mode(next: String) -> void:
	mode = next
	if mode == "train":
		message = "列车停靠在出生锚域。整理资源并准备外勤。"
	elif mode == "explore":
		player_pos = Vector2(440, 430)
		explore_zone = 0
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
		if explore_zone == 1 and not station_salvaged:
			station_salvaged = true
			explore_step = max(explore_step, 1)
			supplies += 3
			message = "你在废弃站厅拆出净水、电池和一组备用弹药。站厅的广播突然响了一秒。"
		elif explore_zone == 2 and not tunnel_salvaged:
			tunnel_salvaged = true
			explore_step = max(explore_step, 2)
			supplies += 2
			hull = min(100, hull + 4)
			message = "破碎换乘隧道里找到可用墙板。你把它带回列车，车体临时修复 4 点。"
		elif explore_zone == 3 and not maintenance_boss_defeated:
			maintenance_boss_round += 1
			if maintenance_boss_round >= 3:
				maintenance_boss_defeated = true
				message = "你完成三轮压制，击穿异界兽的晶壳。维护室暂时安全。"
			else:
				message = "小型异界兽冲向炉芯。第 %d 轮压制完成，还需要继续守住维护室。" % maintenance_boss_round
		elif explore_zone == 3 and maintenance_boss_defeated and not maintenance_record_read:
			maintenance_record_read = true
			explore_step = 3
			crystal += 2
			signal_strength = 1
			set_mode("attack")
			message = "你读取到 0132 号列车的旧记录，但返回月台时袭击已经开始。"
		else:
			message = "这里暂时没有新的可搜刮目标。沿着蓝色通道前往下一片区域。"
	elif mode == "attack":
		if attack_step == 0:
			attack_step = 1
			message = "炮位锁定登车点。下一步要在车厢内守住定界炉。"
		elif attack_step == 1:
			attack_step = 2
			var damage := 4 if carriage_level >= 2 else 8
			hull = max(0, hull - damage)
			message = "敌人撞开外墙，车体受损 %d 点。你赶在炉芯暴露前清空车门。" % damage
		else:
			attack_step = 3
			supplies = max(0, supplies - 1)
			chapter_complete = true
			set_mode("train")
			message = "袭击结束。掠夺者撤离，车厢留下了可追踪的信标。第一章结尾：0132 号旧记录指向禁区坐标。"
	toast_timer = 4.0
	queue_redraw()

func handle_interact() -> void:
	if mode == "train":
		message = "车厢网格：储物箱、工作台、炮位。按 R 维修，按空格出发。"
	elif mode == "explore":
		if explore_zone == 0:
			message = "列车停靠月台。前方是废弃站厅，蓝色通道通往维护室。"
		elif explore_zone == 1:
			message = "站厅搜刮点：按空格拆解柜台。广播残留着陌生的求救声。"
		elif explore_zone == 2:
			message = "破碎换乘隧道：按空格拆下墙板。脚下的轨道通往维护室。"
		elif not maintenance_boss_defeated:
			message = "维护室深处有异界兽守着炉芯。按空格进行战斗。"
		elif not maintenance_record_read:
			message = "维护室终端已解锁。按空格读取 0132 号列车的旧记录。"
		else:
			message = "记录已读取。返回月台时敌袭已经开始。"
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

func handle_trade() -> void:
	if mode != "train":
		message = "只有停靠在锚域时才能和站厅商人交易。"
	elif supplies >= 2:
		supplies -= 2
		fuel = min(fuel_capacity, fuel + 8)
		trade_completed = true
		message = "你用 2 份物资换到 8 单位燃料。商人提醒你，下一处锚域的回收价会变化。"
	else:
		message = "交易需要 2 份物资。先去废弃换乘站搜刮。"
	toast_timer = 3.0
	queue_redraw()

func handle_upgrade() -> void:
	if mode != "train":
		message = "回到列车后才能升级基础车厢。"
	elif carriage_level >= 2:
		message = "基础车厢已经是等级 2。炮位联动和扩容效果已生效。"
	elif crystal >= 4 and supplies >= 4:
		crystal -= 4
		supplies -= 4
		carriage_level = 2
		fuel_capacity = 100
		fuel = min(fuel_capacity, fuel + 12)
		message = "基础车厢升级完成。燃料上限提升到 100，袭击时外墙损伤降低。"
	else:
		message = "升级需要 4 枚定界晶和 4 份物资。"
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
	if Rect2(320, 380, 190, 110).has_point(player_pos):
		explore_zone = 0
	elif Rect2(560, 230, 180, 130).has_point(player_pos):
		explore_zone = 1
	elif Rect2(500, 295, 270, 150).has_point(player_pos):
		explore_zone = 2
	elif Rect2(760, 380, 200, 110).has_point(player_pos):
		explore_zone = 3
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, W, H), BG)
	draw_header()
	if mode == "train":
		draw_train()
	elif mode == "explore":
		draw_explore_map()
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
	var stats := ["燃料 %d/%d" % [fuel, fuel_capacity], "定界晶 %d" % crystal, "车体 %d%%" % hull, "物资 %d" % supplies]
	var x := 620.0
	for s in stats:
		draw_rect(Rect2(x, 22, 112, 34), PANEL_2, true)
		draw_string(ThemeDB.fallback_font, Vector2(x + 12, 44), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		x += 122.0

func draw_footer() -> void:
	draw_string(ThemeDB.fallback_font, Vector2(32, H - 26), "[1]列车  [2]外勤  [3]袭击  [WASD]移动  [E]交互  [R]维修  [T]交易  [U]升级  [空格]执行", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, MUTED)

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
	draw_string(ThemeDB.fallback_font, Vector2(410, 430), "基础车厢  /  等级 %d  /  可自由布置" % carriage_level, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, MUTED)
	draw_string(ThemeDB.fallback_font, Vector2(410, 456), "[T] 交易物资换燃料    [U] 升级车厢 4晶 + 4物资", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, CYAN)
	draw_rect(Rect2(936, 274, 94, 82), Color("3b2738"), true)
	draw_string(ThemeDB.fallback_font, Vector2(953, 316), "炮位", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, RED)
	draw_string(ThemeDB.fallback_font, Vector2(952, 340), "待机", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	draw_rect(Rect2(38, 474, 720, 86), PANEL, true)
	draw_string(ThemeDB.fallback_font, Vector2(58, 505), "当前目标", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, AMBER)
	if chapter_complete:
		draw_string(ThemeDB.fallback_font, Vector2(58, 532), "第一章完成：旧记录指向禁区坐标。准备选择下一段路线。", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		draw_string(ThemeDB.fallback_font, Vector2(58, 555), "交易和升级会影响下一次外勤的燃料与防守压力。", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, MUTED)
	else:
		draw_string(ThemeDB.fallback_font, Vector2(58, 532), "完成维护室调查，带回定界晶。", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		draw_string(ThemeDB.fallback_font, Vector2(58, 555), "随后将触发第一次列车袭击。", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, MUTED)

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

func draw_explore_map() -> void:
	var zone_names := ["列车停靠月台", "废弃站厅", "破碎换乘隧道", "定界炉维护室"]
	draw_string(ThemeDB.fallback_font, Vector2(38, 126), "外勤探索 · 出生锚域·废弃换乘站", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(38, 153), "WASD移动 · 当前区域：" + zone_names[explore_zone] + " · 空格执行搜刮/战斗/调查", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, MUTED)
	draw_rect(Rect2(300, 190, 700, 340), Color("111d2b"), true)
	draw_rect(Rect2(320, 380, 190, 110), Color("2a3d57"), true)
	draw_string(ThemeDB.fallback_font, Vector2(340, 420), "列车停靠月台", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(340, 447), "起点 / 可返回", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, MUTED)
	draw_rect(Rect2(560, 230, 180, 130), Color("263a4d"), true)
	draw_string(ThemeDB.fallback_font, Vector2(580, 270), "废弃站厅", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(580, 298), "搜刮点", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GREEN if station_salvaged else AMBER)
	draw_rect(Rect2(760, 380, 200, 110), Color("3a3148"), true)
	draw_string(ThemeDB.fallback_font, Vector2(780, 420), "定界炉维护室", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, AMBER)
	draw_string(ThemeDB.fallback_font, Vector2(780, 447), "Boss / 记录终端", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GREEN if maintenance_record_read else RED)
	draw_line(Vector2(500, 425), Vector2(560, 295), Color("4e7596"), 20)
	draw_line(Vector2(740, 295), Vector2(760, 425), Color("4e7596"), 20)
	draw_string(ThemeDB.fallback_font, Vector2(590, 415), "破碎换乘隧道", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(590, 440), "墙板搜刮点", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GREEN if tunnel_salvaged else AMBER)
	draw_circle(Vector2(650, 300), 10, GREEN if station_salvaged else AMBER)
	draw_circle(Vector2(650, 415), 10, GREEN if tunnel_salvaged else AMBER)
	draw_circle(Vector2(860, 400), 10, GREEN if maintenance_record_read else RED)
	draw_circle(player_pos, 12, CYAN)
	draw_circle(player_pos, 22, Color(CYAN, 0.18))
	draw_rect(Rect2(38, 205, 240, 300), PANEL, true)
	draw_string(ThemeDB.fallback_font, Vector2(58, 238), "探索进度", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, AMBER)
	var labels := ["搜刮站厅", "穿过换乘隧道", "击退维护室异界兽", "读取 0132 号记录"]
	var done_flags := [station_salvaged, tunnel_salvaged, maintenance_boss_defeated, maintenance_record_read]
	for i in range(4):
		var done: bool = done_flags[i]
		draw_string(ThemeDB.fallback_font, Vector2(58, 280 + i * 42), ("[x] " if done else "[ ] ") + labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, GREEN if done else Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(58, 465), "空格：执行当前区域动作", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, MUTED)
	draw_string(ThemeDB.fallback_font, Vector2(58, 485), "E：查看附近对象", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, MUTED)
