@description ReaClassical
@author chmaha
@version 27.0.37
@changelog
  ~ Jump to Time announces which take you landed in or between
  ! Previous/next item moves from the edit cursor instead of a take selected elsewhere
  ! Find Take keeps the recording folder armed in vertical workflow and F9 returns to it
  ! Find Take no longer disarms the current folder when the take is in that folder
  ! F9 during playback just stops instead of treating it as the end of a recording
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
