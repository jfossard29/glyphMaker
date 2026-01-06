extends Node2D

@export var line_width := 4.0
@export var placeholder_alpha := 0.3
@export var choice_panel_size := Vector2(80, 80)
@export var glyph_scale_in_choice := 0.6

var points: Array[Vector2] = []
var drawing := false
var current_glyph_template = null  # Stocke l'objet Glyph directement
var selected_choice_panel: Panel = null

@onready var recognizer = preload("res://Scripts/glyphs/dollar_recognizer.gd").new()
@onready var templates = preload("res://Scripts/glyphs/glyph_templates.gd").new()
@onready var canvas_layer: CanvasLayer = $Interface
@onready var dessin_panel: Panel = $Interface/Dessin
@onready var choix_container: HBoxContainer = $Interface/Panel/MarginContainer/Choix

func _ready():
	recognizer.load_templates(templates.templates)
	setup_choice_panels()

func setup_choice_panels():
	# Créer un panel pour chaque template
	for i in range(templates.templates.size()):
		var template = templates.templates[i]
		
		# Créer le panel de choix
		var choice_panel = Panel.new()
		choice_panel.name = "ChoicePanel_" + str(i)
		choice_panel.custom_minimum_size = choice_panel_size
		choice_panel.mouse_filter = Control.MOUSE_FILTER_PASS
		
		# Ajouter un stylebox pour le panel (doit être unique par panel)
		var style_normal = StyleBoxFlat.new()
		style_normal.bg_color = Color(0.2, 0.2, 0.2, 0.8)
		style_normal.border_color = Color(0.5, 0.5, 0.5)
		choice_panel.add_theme_stylebox_override("panel", style_normal)
		
		# Créer un node2D pour dessiner la glyphe miniature
		var glyph_preview = Node2D.new()
		glyph_preview.name = "GlyphPreview"
		glyph_preview.position = choice_panel_size / 2
		glyph_preview.z_index = 1
		choice_panel.add_child(glyph_preview)
		
		# Connecter le signal de clic
		choice_panel.gui_input.connect(_on_choice_panel_input.bind(choice_panel))
		
		# Stocker l'index du template dans les metadata
		choice_panel.set_meta("template_index", i)
		
		choix_container.add_child(choice_panel)
		
		# Dessiner la miniature
		draw_glyph_preview(glyph_preview, template.points)
	
	# Sélectionner le premier par défaut
	if choix_container.get_child_count() > 0:
		select_choice_panel(choix_container.get_child(0))

func draw_glyph_preview(preview_node: Node2D, template_points: Array):
	# Calculer le bounding box des points
	if template_points.size() == 0:
		return
	
	var min_pos = template_points[0]
	var max_pos = template_points[0]
	
	for point in template_points:
		min_pos.x = min(min_pos.x, point.x)
		min_pos.y = min(min_pos.y, point.y)
		max_pos.x = max(max_pos.x, point.x)
		max_pos.y = max(max_pos.y, point.y)
	
	var size = max_pos - min_pos
	var center = (min_pos + max_pos) / 2
	
	# Échelle pour adapter à la taille du panel
	var scale_factor = min(
		(choice_panel_size.x * glyph_scale_in_choice) / max(size.x, 1),
		(choice_panel_size.y * glyph_scale_in_choice) / max(size.y, 1)
	)
	
	# Créer un Line2D pour la preview
	var line = Line2D.new()
	line.width = 2
	line.default_color = Color.WHITE
	line.antialiased = true
	
	for point in template_points:
		var scaled_point = (point - center) * scale_factor
		line.add_point(scaled_point)
	
	preview_node.add_child(line)

func _on_choice_panel_input(event: InputEvent, panel: Panel):
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			select_choice_panel(panel)

func select_choice_panel(panel: Panel):
	# Désélectionner l'ancien panel
	if selected_choice_panel:
		var old_style = selected_choice_panel.get_theme_stylebox("panel")
		if old_style is StyleBoxFlat:
			old_style.border_color = Color(0.5, 0.5, 0.5)
	
	# Sélectionner le nouveau panel
	selected_choice_panel = panel
	var template_index = panel.get_meta("template_index")
	current_glyph_template = templates.templates[template_index]
	
	# Mettre en surbrillance
	var style = panel.get_theme_stylebox("panel")
	if style is StyleBoxFlat:
		style.border_color = Color(0.2, 0.8, 1.0)
	
	# Redessiner pour afficher le placeholder
	queue_redraw()
	
	print("Glyphe sélectionnée :", current_glyph_template.name)

func _input(event):
	if not dessin_panel:
		return
	
	# Vérifier si la souris est dans le panel de dessin
	var mouse_pos = get_viewport().get_mouse_position()
	var panel_rect = dessin_panel.get_global_rect()
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if panel_rect.has_point(mouse_pos):
				drawing = event.pressed
				if drawing:
					points.clear()
				else:
					recognize()
				queue_redraw()
	elif event is InputEventMouseMotion and drawing:
		if panel_rect.has_point(mouse_pos):
			points.append(mouse_pos)
			queue_redraw()

func _draw():
	if not dessin_panel:
		return
	
	# Dessiner le placeholder de la glyphe sélectionnée
	if current_glyph_template != null:
		draw_placeholder()
	
	# Dessiner le trait en cours
	if points.size() > 1:
		draw_polyline(points, Color.WHITE, line_width)

func draw_placeholder():
	var template_points = current_glyph_template.points
	if template_points.size() == 0:
		return
	
	# Calculer le bounding box
	var min_pos = template_points[0]
	var max_pos = template_points[0]
	
	for point in template_points:
		min_pos.x = min(min_pos.x, point.x)
		min_pos.y = min(min_pos.y, point.y)
		max_pos.x = max(max_pos.x, point.x)
		max_pos.y = max(max_pos.y, point.y)
	
	var size = max_pos - min_pos
	var center = (min_pos + max_pos) / 2
	
	# Position et taille du panel de dessin
	var panel_rect = dessin_panel.get_global_rect()
	var panel_center = panel_rect.get_center()
	
	# Échelle pour adapter au panel (80% de la taille disponible)
	var scale_factor = min(
		(panel_rect.size.x * 0.8) / max(size.x, 1),
		(panel_rect.size.y * 0.8) / max(size.y, 1)
	)
	
	# Transformer les points pour le dessin
	var transformed_points: PackedVector2Array = []
	for point in template_points:
		var scaled_point = (point - center) * scale_factor
		transformed_points.append(panel_center + scaled_point)
	
	# Dessiner avec une couleur semi-transparente
	var placeholder_color = Color(0.5, 0.5, 0.8, placeholder_alpha)
	if transformed_points.size() > 1:
		draw_polyline(transformed_points, placeholder_color, line_width + 2)

func recognize():
	if points.size() < 10:
		return
	
	var result = recognizer.recognize(points)
	print("Glyphe reconnue :", result.name, " score :", result.score)
	
	# Vérifier si c'est la bonne glyphe
	if result.name == current_glyph_template.name:
		if result.score > 0.7:
			print("✓ Correct ! Bien joué !")
		else:
			print("→ C'est proche, mais essaie d'être plus précis")
	else:
		print("✗ Ce n'est pas la bonne glyphe")
