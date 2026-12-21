extends RefCounted

# Session-only aggregates. No device identifiers, player text, files or telemetry.
static var menu_ms := -1
static var loads := {}
static var endings := {}
static var exhausted := 0
static var restarts := 0
static var errors := {}
static var plays := 0
static var victories := 0
static var hints := 0
static var save_failures := 0
static var memory_warnings := 0
static var runtime_errors := 0
static var pictures := 0
static var peak_image_ms := 0

static func ready_menu() -> void:
	if menu_ms<0: menu_ms = Time.get_ticks_msec()

static func loaded(name: String, elapsed: int) -> void:
	var row: Array = loads.get(name,[0,0])
	row[0] += 1
	row[1] = maxi(row[1],elapsed)
	loads[name] = row

static func finish(number: int) -> void:
	endings[number] = endings.get(number,0)+1

static func failed(code: String) -> void:
	errors[code] = errors.get(code,0)+1

static func summary() -> String:
	var lines := PackedStringArray(["仅本次运行，退出清空，不上传。耗时单位为毫秒。",
		"引擎启动至主菜单　%d"%menu_ms,
		"写入失败　%d 次　　日志求助　%d 次"%[save_failures,hints],
		"乐园开局　%d 次　　获胜　%d 次"%[plays,victories]])
	lines.append("三消耗尽步数或无解　%d 次　　基础谜题重开　%d 次"%[exhausted,restarts])
	for number in endings: lines.append("第 %d 关到达结局　%d 次"%[number,endings[number]])
	for code in errors: lines.append("资源错误 %s　%d 次"%[code,errors[code]])
	if loads: lines.append("\n场景加载完成次数与最长等待")
	for key in loads: lines.append("%s　%d 次　最长 %d"%[key,loads[key][0],loads[key][1]])
	return "\n".join(lines)
