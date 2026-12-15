@description ReaClassical
@author chmaha
@version 27.0.39
@changelog
  = Document track delay and pre-fader sends, with a new Mission Control screenshot
  + Track delay for mixer, aux and submix tracks, with new RCDelay plugin
  + Pre-fader/post-fader option for sends to aux and submix tracks
  ! Mixer snapshots match FX by plugin instead of slot, and keep each send's pre/post-fader mode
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
