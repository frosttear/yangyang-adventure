extends RefCounted

const G := preload("res://game/arcade/arcade_puzzles.gd")
const K := G.Kind
const VERSION := 1
const WEEK := [K.BOX,K.PHOTO,K.ICE,K.MIRROR,K.HANOI,K.RAIN,K.SIGN]
const FRIENDS := ["小熊","兮兮","兔子","水獭","枫叶","Gakki","仔仔"]
const LETTERS := [
	"下午要来两车苹果，帮我把仓库腾一腾吧。",
	"风把照片吹散了。你还记得我们站在哪儿吗？",
	"两辆雪橇都得停好，我才敢把信往上放。",
	"河面上有两道光。一动，倒影也跟着动！",
	"我想把套板收在右边，大的可别压着小的。",
	"雨又下起来了，快来搭把手，咱们撑起雨篷！",
	"先拼好路牌，再帮我收套板。两件事一起算！"]
var day: int
var weekday: int
var second := false
var first_moves := 0
var scored := false
var assisted := false

func _init(date: int) -> void:
	day = date
	weekday = (day+3)%7

func kind() -> int:
	return K.HANOI if second else WEEK[weekday]

func rng() -> RandomNumberGenerator:
	var random := RandomNumberGenerator.new()
	random.seed = (VERSION*10000000+day)*32+kind()
	return random

func level() -> int:
	if weekday==6: return 0
	if kind()==K.RAIN: return 0
	return rng().randi_range(0,2) if kind()==K.MIRROR else 1

func shuffle(values: Array,random: RandomNumberGenerator) -> void:
	for i in range(values.size()-1,0,-1):
		var j := random.randi_range(0,i)
		var value = values[j]
		values[j] = values[i]
		values[i] = value

func prepare(arcade) -> void:
	var random := rng()
	var difficulty := level()
	var game = arcade.game
	var mill = arcade.mill
	match kind():
		K.BOX:
			arcade.minimum_pushes = G.crates(mill,difficulty,random.randi_range(0,G.CRATES[difficulty].size()-1),random.randi_range(0,3))
		K.PHOTO:
			mill.start(G.Mill.Stage.PHOTO)
			arcade.photo_size = Vector2i(5,4)
			mill.state = range(20)
			shuffle(mill.state,random)
			if mill.state==range(20): mill.state.reverse()
		K.ICE:
			game.start(G.Snow.Stage.FIRST)
			var cells := range(49).filter(func(i): return i not in G.Snow.ROCKS)
			for attempt in 101:
				shuffle(cells,random)
				game.state = cells.slice(0,2) if attempt<100 else G.Snow.START[2].duplicate()
				if game.route(6,true): break
		K.SIGN:
			game.start(G.Snow.Stage.SIGN)
			var middle := [1,2,3,4]
			shuffle(middle,random)
			game.grooves = [0]+middle+[5]
			game.state = [1,2,3,4,5]
			shuffle(game.state,random)
			if game.solved(): game.state.reverse()
		K.HANOI:
			game.start(G.Snow.Stage.SIGN)
			while true:
				game.state = []
				for i in difficulty+3: game.state.append(random.randi_range(0,2))
				if G.hanoi_distance(game.state,2)>=[5,11][difficulty]: break
	arcade.initial = (mill.state if kind()<=K.PHOTO else game.state).duplicate()

static func date_label(date: int) -> String:
	return Time.get_date_string_from_unix_time(date*86400).substr(5)

static func score_line(row: Array) -> String:
	return "最佳 %s   ·   辅助 %s"%[str(row[1]) if row[1]>=0 else "—",str(row[2]) if row[2]>=0 else "—"]
