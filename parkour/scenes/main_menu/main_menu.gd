extends VBoxContainer


@onready var host_menu: VBoxContainer = $"../Host"
@onready var host_input: LineEdit = $"../Host/Input"
@onready var join_menu: VBoxContainer = $"../Join"
@onready var join_input: LineEdit = $"../Join/Input"

func _ready() -> void:
	pass


func _on_host_nav_button_pressed() -> void:
	hide()
	host_menu.show()


func _on_join_nav_button_pressed() -> void:
	hide()
	join_menu.show()


func _on_back_nav_button_pressed() -> void:
	join_menu.hide()
	host_menu.hide()
	show()


func _on_host_button_pressed() -> void:
	NetworkManager.create_server(int(host_input.text))


func _on_join_button_pressed() -> void:
	NetworkManager.join_server(join_input.text.get_slice(":", 0), int(join_input.text.get_slice(":", 1)))
