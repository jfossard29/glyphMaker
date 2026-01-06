extends RefCounted

class Glyph:
	var name: String
	var points: Array[Vector2]

	func _init(n: String, p: Array[Vector2]):
		name = n
		points = p

var templates: Array[Glyph] = [
	Glyph.new("Triangle", [
		Vector2(0, 0),
		Vector2(50, -100),
		Vector2(100, 0),
		Vector2(0, 0)
	]),
	Glyph.new("Lightning", [
		Vector2(0, 0),
		Vector2(40, -60),
		Vector2(20, -60),
		Vector2(60, -120),
		Vector2(30, -40)
	])
]
