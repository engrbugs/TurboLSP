# TurboLSP

Practical AutoLISP tools that make everyday AutoCAD work faster, cleaner, and more consistent.

A focused toolkit for the repetitive parts of drafting: selecting, editing, organizing, converting, cleaning, and preparing drawings. Each command is designed to be easy to remember and quick to run from the command line.

TurboLSP helps reduce routine clicks, keeps common workflows close at hand, and turns multi-step drawing operations into simple commands.

---

## Installation

1. Download `CAD.lsp`
2. Place it in a trusted AutoCAD Support folder
3. Load it using one of the following methods:
   - `APPLOAD`
   - Startup Suite
   - Command line: `(load "CAD.lsp")`

---

## Commands

The commands are grouped by workflow so common tools can be found quickly.

### Core Drawing Tools
| Command | Description |
|---------|-------------|
| `FF`    | Flatten selected objects to Z = 0 |
| `TH`    | Change text height of selected TEXT / MTEXT |
| `ZZ`    | Zoom to selected objects |

### Selection
| Command | Description |
|---------|-------------|
| `S`     | Select objects and set them as previous selection |
| `SSS`   | Restore and highlight previous selection |
| `QQ`    | Start MOVE with previous selection |
| `EE`    | Select Similar → Erase |
| `II`    | Select Similar → Isolate |
| `SEAM`  | Select Similar → Move |
| `JL`    | Join selected lines and polylines |
| `SA`    | Select all objects on a picked object's layer |
| `REVERSESELECT` | Retain only preselected objects completely inside a window |
| `POINT-LAYOUT` | Place evenly spaced points along a selected polyline with end offsets |

### Layers
| Command | Description |
|---------|-------------|
| `DF`    | Move selection to DEFPOINTS |
| `DEF`   | Set current layer to DEFPOINTS |
| `NP`    | Move selection to non-plot layer (`!NONPLOT`) |
| `NL`    | Create a new non-plotting layer |
| `LC`    | Freeze layers of selected objects |
| `LU`    | Thaw all layers |
| `ML`    | Apply one object's layer to selected target objects |
| `LYI`   | Isolate a selected object's layer |
| `LYU`   | Remove layer isolation |
| `EALL`  | Erase all objects on a selected layer after confirmation |

### Text
| Command | Description |
|---------|-------------|
| `FSC`   | Find text by exact content (supports wildcards) |
| `DC`    | Copy text content from one object to another |
| `AD`    | Increment trailing number (preserves zero padding) |
| `NOW`   | Update date text to today (`YYYY-MM-DD` or `YYYY MMM DD`) |
| `MT`    | Convert TEXT → MTEXT |
| `TX`    | Convert MTEXT → TEXT |

### Blocks
| Command | Description |
|---------|-------------|
| `QB`            | Quick Block – create unique block from selection |
| `BURSTATTACK`   | Make all blocks explodable + burst everything (requires Express Tools) |
| `SETEXPLOSIVES` | Set explodable flag on selected block definitions |
| `CB`            | Count selected blocks |

### Cleanup
| Command | Description |
|---------|-------------|
| `PP`          | Quick Purge (All) + Regen |
| `AUDITFIX`    | Audit and automatically repair drawing errors |
| `XALLMTEXT`   | Explode all MTEXT in the drawing |
| `XDELWIPEOUT` | Delete all WIPEOUT objects |
| `ZONEKEEPER`  | Keep only objects inside a rectangular zone |

### Other
| Command | Description |
|---------|-------------|
| `CrosshairToggle` | Toggle pickbox size between 3 and 8 |
| `TAGS`            | Insert filename + folder as field text |
| `RP`              | Repeat the next command until canceled |
| `UCSW`            | Restore World UCS and plan view |

---

## Notes

- Most commands use short aliases for fast command-line use.
- `BURSTATTACK` requires Express Tools (`BURST`).
- `PP`, `EALL`, `AUDITFIX`, and `ZONEKEEPER` can make broad drawing changes; save a backup first.
- `ZONEKEEPER` is powerful — use carefully on important drawings.
- Layer `!NONPLOT` is used for non-plotting objects. Change it if your office uses a different standard.

The tools are intended to complement existing AutoCAD commands, making high-frequency drafting workflows easier to repeat and standardize.

---

## License

MIT License. Free to use, modify, and share.

---

## Credits

Created around practical drafting workflows and repeatable drawing maintenance.
