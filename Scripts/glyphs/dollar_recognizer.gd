extends RefCounted

const NUM_POINTS := 64
const SQUARE_SIZE := 250.0
const ORIGIN := Vector2.ZERO
const ANGLE_RANGE := PI / 4.0
const ANGLE_PRECISION := PI / 90.0

var templates := []

func load_templates(t):
	templates = t

func recognize(points: Array):
	var candidate = normalize(points)
	var best_distance = INF
	var best_template = null

	for template in templates:
		var d = distance_at_best_angle(candidate, template["points"])
		if d < best_distance:
			best_distance = d
			best_template = template

	if best_template == null:
		return {
			"name": "NONE",
			"score": 0.0
		}

	var score = 1.0 - (best_distance / (0.5 * sqrt(2 * SQUARE_SIZE * SQUARE_SIZE)))

	return {
		"name": best_template["name"],
		"score": score
	}


# ---------- NORMALISATION ----------

func normalize(points):
	var pts = resample(points, NUM_POINTS)
	pts = rotate_to_zero(pts)
	pts = scale_to_square(pts, SQUARE_SIZE)
	pts = translate_to_origin(pts)
	return pts

func resample(points, n):
	var I = path_length(points) / (n - 1)
	var D = 0.0
	var new_points = [points[0]]

	for i in range(1, points.size()):
		var d = points[i - 1].distance_to(points[i])
		if D + d >= I:
			var t = (I - D) / d
			var q = points[i - 1].lerp(points[i], t)
			new_points.append(q)
			points.insert(i, q)
			D = 0
		else:
			D += d

	while new_points.size() < n:
		new_points.append(new_points[-1])

	return new_points

func rotate_to_zero(points):
	var c = centroid(points)
	var angle = atan2(points[0].y - c.y, points[0].x - c.x)
	return rotate_by(points, -angle)

func rotate_by(points, angle):
	var c = centroid(points)
	var new_points = []
	for p in points:
		var dx = p.x - c.x
		var dy = p.y - c.y
		new_points.append(Vector2(
			dx * cos(angle) - dy * sin(angle) + c.x,
			dx * sin(angle) + dy * cos(angle) + c.y
		))
	return new_points

func scale_to_square(points, size):
	var box = bounding_box(points)
	var new_points = []
	for p in points:
		new_points.append(Vector2(
			p.x * (size / box.size.x),
			p.y * (size / box.size.y)
		))
	return new_points

func translate_to_origin(points):
	var c = centroid(points)
	return points.map(func(p): return p - c)

# ---------- DISTANCES ----------

func distance_at_best_angle(points, template):
	var a = -ANGLE_RANGE
	var b = ANGLE_RANGE
	var phi = 0.5 * (-1 + sqrt(5))

	var x1 = phi * a + (1 - phi) * b
	var x2 = (1 - phi) * a + phi * b

	var f1 = distance_at_angle(points, template, x1)
	var f2 = distance_at_angle(points, template, x2)

	while abs(b - a) > ANGLE_PRECISION:
		if f1 < f2:
			b = x2
			x2 = x1
			f2 = f1
			x1 = phi * a + (1 - phi) * b
			f1 = distance_at_angle(points, template, x1)
		else:
			a = x1
			x1 = x2
			f1 = f2
			x2 = (1 - phi) * a + phi * b
			f2 = distance_at_angle(points, template, x2)

	return min(f1, f2)

func distance_at_angle(points, template, angle):
	var new_points = rotate_by(points, angle)
	return path_distance(new_points, template)

func path_distance(a, b):
	if a.size() != b.size():
		return INF

	var d = 0.0
	for i in range(a.size()):
		d += a[i].distance_to(b[i])
	return d / a.size()

# ---------- UTILS ----------

func centroid(points):
	var c = Vector2.ZERO
	for p in points:
		c += p
	return c / points.size()

func path_length(points):
	var d = 0.0
	for i in range(1, points.size()):
		d += points[i - 1].distance_to(points[i])
	return d

func bounding_box(points):
	var min = points[0]
	var max = points[0]
	for p in points:
		min.x = min(min.x, p.x)
		min.y = min(min.y, p.y)
		max.x = max(max.x, p.x)
		max.y = max(max.y, p.y)
	return Rect2(min, max - min)
