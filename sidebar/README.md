# PMDO Widescreen Sidebar

This directory contains the runtime-owned language resources shipped with
the integrated EOTA sidebar. The engine has matching built-in English and German
fallbacks, so a missing or damaged resource file cannot prevent PMDO from
starting.

User settings are stored in `CONFIG/WidescreenSidebar.xml`, independently of
the official `Config.xml`. Removing the sidebar executable and this directory
therefore leaves the official PMDO installation untouched.

The Settings page offers:

- `Display`: Off, Move, or Duplicate. Move removes the matching in-game HP and
  clear-map HUD only while a usable sidebar is actually present; Duplicate
  leaves the original HUD intact.
- `Position`: Left, Right, or Split. Split keeps the 4:3 game centered and uses
  both sides only when each panel has at least 96 logical pixels; otherwise it
  safely falls back to the left.
- `Window format`: Classic or Wide. This changes the windowed canvas only.
  Fullscreen uses whatever side space the display provides.

The 320x240 gameplay render target never changes. Mouse input outside that
core is ignored, and loading screens, cutscenes, modal map detail, and title
screens retain their native behavior. Invalid XML disables the sidebar with
safe Classic/Left defaults; valid settings are saved atomically.
