class_name SteamLobbySearchQueryUI extends PanelContainer

@export var lobby_name_label: RichTextLabel
@export var lobby_id_label: RichTextLabel
@export var host_label: RichTextLabel
@export var join_button: Button

signal join_requested(lobby_id: int)
