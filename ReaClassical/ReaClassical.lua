@description ReaClassical
@author chmaha
@version 27.0.46
@changelog
  + One-time donation message after saving, and a support link in Statistics
  ! Update REAPER checks download certificates and says when curl is missing
  ! Linux: explain how to fix ReaPack when libxml2.so.2 is missing
  = Add Linux instructions for when ReaPack does not load.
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
