# Superset Design

Native macOS app to manage Claude Code agents across repos.

## Stack
- SwiftUI + NavigationSplitView
- SwiftTerm (SPM) for embedded terminal
- Config: ~/.superset/config.json

## Sidebar
- "+ New Workspace" button opens NSOpenPanel folder picker
- Project list: color-coded circle (first letter) + name + agent count
- Colors auto-assigned from rotating palette (~8 colors)
- Click project -> launches claude in terminal area
- Right-click to remove project

## Terminal Area
- Tab bar for multiple sessions per project
- "+" to add new Claude session tab
- SwiftTerm TerminalView running PTY with `claude` in project dir
- Dark theme

## Data Model
```json
{
  "projects": [
    { "path": "/Users/me/projects/backend", "colorIndex": 0 }
  ]
}
```

## Out of Scope (v1)
- Git branch/diff stats
- Tool selector
- Tasks view
- Drag-to-reorder
