extends Polygon2D

# The bite is at the crest of the fold. Let the broad, raised end of
# the falling scarf hang down alongside the fringed end.
const BITE := Vector2(450, 56)
const COLS := 10
const ROWS := 12
const LENGTH := 72.0 # in the cat sprite's unscaled coordinates
var rest := PackedVector2Array()
var swing := 0.0
var angular_speed := 0.0

func _init() -> void:
	texture = preload("res://assets/market/scarf_falling.png")
	var coords := PackedVector2Array()
	var faces: Array[PackedInt32Array] = []
	for row in ROWS + 1:
		for col in COLS + 1:
			var fraction := Vector2(float(col)/COLS, float(row)/ROWS)
			coords.append(texture.get_size() * fraction)
			# Simulate the original cloth geometry even with smaller mobile textures.
			var p := Vector2(864,722) * fraction - BITE
			rest.append(Vector2(p.x * 0.058 - maxf(p.y, 0.0) * 0.012, p.y * 0.098 + absf(p.x) * 0.039))
			if row < ROWS and col < COLS:
				var i := row * (COLS + 1) + col
				faces.append(PackedInt32Array([i, i+1, i+COLS+2, i+COLS+1]))
	uv = coords
	polygons = faces
	reset()

func reset() -> void:
	swing = 0
	angular_speed = 0
	polygon = rest

func advance(delta: float, speed: Vector2, grounded: bool, clearance: float) -> void:
	# Keep momentum in world space, even when the mouth anchor flips.
	# Air drag opposes travel, gravity pulls the scarf back under the bite.
	var gravity := 1.0 if grounded else clampf(1.0-speed.y/500.0, 0.15, 1.6)
	var drag := speed.x / 390.0
	var torque := drag*cos(swing) - gravity*sin(swing)
	angular_speed += (104.0*torque - 13.0*angular_speed)*delta
	swing = clampf(swing + angular_speed*delta, -1.3, 1.3)
	var points := PackedVector2Array()
	for p in rest:
		var depth := clampf(p.y/LENGTH, 0, 1)
		var angle := swing - angular_speed * 0.022 * depth
		# Pin the fold and let the free ends trail more than the fabric at the muzzle.
		var bend := angle * (0.42 + 0.58 * depth)
		var pos := Vector2(p.x - p.y * sin(bend), p.y * cos(bend * 0.72))
		if grounded and pos.y > clearance:
			pos.x -= signf(swing)*(pos.y-clearance)*0.45
			pos.y = clearance + (pos.y-clearance)*0.08
		points.append(pos)
	polygon = points
