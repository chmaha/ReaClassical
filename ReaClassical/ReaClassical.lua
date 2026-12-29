@description ReaClassical
@author chmaha
@version 27.0.43
@changelog
  + Overdub guides are now set per REF track: check Guide in Mission Control, or press G in Track Setup > Mixer Control. You can have several, and they have their own color
  ~ The "REF = Overdub Guide" preference is gone. In projects where it was on, all REF tracks become guides automatically
  ~ Alt+B switches all guides off and on if the project has any. Otherwise it compares your mix with the last used REF, as before
  ! Rendering from the DDP Metadata Editor now includes unmuted guides (never in M: Stems). The label changes to "Render + REF:" and screen reader users hear "with reference"
  ! Find Take, the Source Audition Manager and moving or zooming to markers no longer mute the guide
  = Document per-track overdub guides and including them in renders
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
