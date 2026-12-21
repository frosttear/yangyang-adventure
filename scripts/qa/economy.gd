extends SceneTree

# Isolate from storage and use the same roll, duplicate and guarantee logic as the game.
class Sim extends "res://game/collection/collection.gd":
	func reload() -> bool:
		return true

	func _commit(next: Dictionary) -> bool:
		_collection_rewards(next)
		data = next
		return true

func _initialize() -> void:
	for mode in 3:
		var results := [[],[],[],[],[]]
		for n in 400:
			var s := Sim.new()
			s.rng.seed = 92000+n
			var first := 31
			var ur := false
			for day in range(1,31):
				if mode>0: s.win(day)
				if mode==2:
					s.data.blue += 1 # daily
					if day%7==5: s.data.gold += 1
					if day%7==0: s.data.stars += 30
					if day<=8: s.data.gold += 1
				for pack in 3:
					while s.stock(pack,day):
						s.open(pack,day)
						for item in s.data.latest:
							if s.Catalog.slot(item[0])>=0 and s.Catalog.rank(item[0])>=1: first = mini(first,day)
							if s.Catalog.rank(item[0])==4: ur = true
				if day==7: results[0].append(s.data.items.size())
			results[1].append(s.data.items.size())
			results[2].append(s.data.stars)
			results[3].append(first)
			results[4].append(int(ur))
		for row in results: row.sort()
		print(mode," 7d/30d/dust/first rare wearable/UR count: ",results[0][200]," ",results[1][200]," ",results[2][200]," ",results[3][200]," ",results[4].count(1))
	quit()
