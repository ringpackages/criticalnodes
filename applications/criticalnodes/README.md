# Critical Nodes Application (Ring + RingQt) - dashboard design

Redesigned version of the Ring/RingQt conversion of the PWCT + Harbour program
`NETAPP.PRG` (Mahmoud Samir Fayed). Same analysis, new single-window interface.

![screenshot](docs/screenshot.png)

## Run

    ring main.ring

## What changed in the UI

* One dashboard window instead of five separate windows
  * left: network settings (area, nodes, range) and a card for the selected node
  * center: interactive network view + Nodes / Connections tables
  * right: summary numbers, breakdown by method and accuracy bars
* Network view: nodes are colored by kind (critical, intermediate, leaf, isolated),
  the selected node shows its transmission range and highlighted links.
  **Click** a node to select it, **drag** it to move it - everything is analyzed again.
* Everything updates automatically (no separate "Draw Network" step); table cells
  X, Y and Range are editable.
* Open / Save menus for `.dbf` and `.txt` networks, Export to Excel (`.xlsx`).
* "Generate random network" makes a new random layout for the given settings.
* Modern theme (Segoe UI, slate/blue palette) defined as one Qt style sheet in `helpers.ring`.

## Files

| File | Purpose |
|---|---|
| `main.ring` | entry point, demo network, visual self test |
| `network.ring` | model and algorithms - no GUI |
| `dbflib/` | DBFLib (DBF/FPT reader/writer, copied from the Ring packages) |
| `helpers.ring` | colors, style sheet, widget helper functions |
| `gui.ring` | `MainWindow` and `AboutDialog` |
| `xlsxlib/` | copy of Ring's `xlsxlib` (Excel export) |
| `Networks/` | sample networks from the original project |
| `tests/` | `test_core.ring`, `test_excel.ring`, `run_selftest.ps1` |

## Tests

    cd tests
    ring test_core.ring
    ring test_excel.ring
    powershell -File run_selftest.ps1      # opens the app, saves screenshots to ..\shots
