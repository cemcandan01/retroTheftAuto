class_name Hud
extends CanvasLayer
## Cash, wanted stars and the robbery progress bar.

const STAR_ON := Color("ffc94a")
const STAR_OFF := Color(0.08, 0.07, 0.15, 0.7)
const OUTLINE := Color("0b0a14")

@onready var _cash: Label = $Cash
@onready var _stars: Control = $Stars
@onready var _rob: ProgressBar = $Robbery
@onready var _rob_label: Label = $Robbery/Label

var _shown_stars := 0


func _ready() -> void:
	_stars.draw.connect(_draw_stars)
	Game.cash_changed.connect(_on_cash)
	_on_cash(Game.cash)
	_rob.visible = false
	for s in get_tree().get_nodes_in_group(&"shops"):
		_connect_shop(s as Shop)
	get_tree().node_added.connect(func(n: Node) -> void: if n is Shop: _connect_shop.call_deferred(n))


func _process(_delta: float) -> void:
	# Game.wanted can be swapped (new run); poll instead of holding a signal to a stale object.
	if Game.wanted.stars != _shown_stars:
		_shown_stars = Game.wanted.stars
		_stars.queue_redraw()


func _connect_shop(s: Shop) -> void:
	if not s.robbery_progress.is_connected(_on_rob_progress):
		s.robbery_progress.connect(_on_rob_progress)


func _on_cash(cash: int) -> void:
	_cash.text = "$%d" % cash


func _on_rob_progress(ratio: float) -> void:
	_rob.visible = ratio > 0.0
	_rob.value = ratio * 100.0


func _draw_stars() -> void:
	for i in 3:
		var c := Vector2(14 + i * 26, 12)
		var pts := PackedVector2Array()
		for k in 10:
			var r := 10.0 if k % 2 == 0 else 4.2
			pts.append(c + Vector2.from_angle(-PI / 2 + k * PI / 5) * r)
		_stars.draw_colored_polygon(pts, STAR_ON if i < _shown_stars else STAR_OFF)
		pts.append(pts[0])
		_stars.draw_polyline(pts, OUTLINE, 1.0)
