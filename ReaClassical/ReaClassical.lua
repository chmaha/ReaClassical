@description ReaClassical
@author chmaha
@version 27.0.40
@changelog
  + Extend item selection with Shift+Left/Right, and collapse or clear it with 0
  ~ Previous/Next Automation Item moved to Alt+Shift+Left/Right
  ~ More actions in the ReaClassical menu, including Toggle Talkback, Jump To Track and Toggle GUI Mode
  ! "Delete marker near cursor" in the menu now announces the result
  = Document selecting several items, and correct the Toggle GUI Mode shortcut (Ctrl+U)
@metapackage
@provides
  [main] ReaClassical_*.lua
  [main=crossfade_editor] crossfade_editor/*.lua
  [nomain] lib/*.lua
  [jsfx] *.jsfx
  [rpp] *.RPP
  [theme] ReaClassical*.ReaperThemeZip
  [www] ReaClassical_remote.html
  *.ini
  *.png
  ReaClassical-*.html
@about
  These functions, along with the included custom project template and theme, provide everything you need for professional classical music editing, mixing and mastering in REAPER.
