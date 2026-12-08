# CriticalNodes (RingPM package)

Critical Nodes: a wireless-network analysis application for Ring (RingQt).
It finds the nodes whose removal splits the network (critical nodes) and compares the
exact global result with the 1-hop, 2-hop and 3-hop local rules.

Converted from the PWCT / Harbour program NETAPP.PRG by Mahmoud Samir Fayed.

![screenshot](applications/criticalnodes/docs/screenshot.png)

## Install and run

    ringpm install criticalnodes
    ringpm run criticalnodes

The application is installed in `ring/applications/criticalnodes`. It can also be started with:

    cd ring/applications/criticalnodes
    ring main.ring

Dependencies (installed by RingPM): `stdlib`, `ringzip`, `ringqt`, `dbflib`, `xlsxlib`.

## How the package works

The project is laid out like the Ring folder, so the package is one zip file:

| Path | Purpose |
|---|---|
| `applications/criticalnodes/` | the application (code, sample networks, tests) |
| `package/criticalnodes.zip` | everything above, with the paths it has in the Ring folder |
| `setup.ring` | `ringpm install` runs it: extracts the zip into the Ring folder (faster than copying many files) |
| `uninstall.ring` | removes `applications/criticalnodes` |
| `main.ring` | `ringpm run`: starts the application |
| `tools/makepackage.ring` | builds the zip |

After changing the application, rebuild the zip:

    ring tools/makepackage.ring

See `applications/criticalnodes/README.md` for the application itself.
