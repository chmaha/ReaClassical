@description ReaClassical
@author chmaha
@version 27.0.36
@changelog
  ~ Update ReaClassical always updates in place, with no separate major versions
  ~ New installs use a folder named ReaClassical, without the version number
  = Remove version numbers from the manual and fix the Build Edit List link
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
