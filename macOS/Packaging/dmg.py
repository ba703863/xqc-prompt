"""Layout for dmgbuild. No Finder scripting or Automation grant needed."""
import os
app = defines["app"]
files = [app]
symlinks = {"Applications": "/Applications"}
icon_locations = {"Rage Prompt.app": (157, 205), "Applications": (483, 205)}
icon = os.path.join(app, "Contents", "Resources", "RagePrompt.icns")
background = defines["background"]
window_rect = ((180, 170), (640, 380))
icon_size = 103
text_size = 14
show_status_bar = False
show_pathbar = False
show_sidebar = False
show_toolbar = False
show_tab_view = False
default_view = "icon-view"
format = "UDZO"
