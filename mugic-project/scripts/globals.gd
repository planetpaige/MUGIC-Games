extends Node
# this script should be an autoloaded global
# so any of the signals can be used/emitted

# emitted when Play or something is pressed
signal connection_menu_opened

# emitted when Setting button is pressed
signal settings_opened

# emitted when Main Menu button is pressed
signal main_menu_opened

# emitted when entering a game or backing out of one
signal level_select_opened

# emitted when closing the app
signal app_quit
