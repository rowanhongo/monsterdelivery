# Monster Delivery

Hatch baby monsters in your incubator, deliver them across dangerous islands to their giant
monster parents, dodge the Totally Unevil Neighbour Gang (TUNG), and fill your Baby Book.

Roblox game, built with Rojo. Spec: [docs/SPEC.md](docs/SPEC.md). Decisions:
[docs/DECISIONS.md](docs/DECISIONS.md).

## Setup

Tools are pinned in `rokit.toml` (Rojo, Wally, Selene, StyLua).

```bash
rokit install
```

```bash
wally install
```

## Build, lint, serve

```bash
rojo build -o build.rbxl
```

```bash
stylua --check src
```

```bash
selene src
```

```bash
rojo serve default.project.json --port 34873
```

### Connecting Studio

Anime Nexus serves on Rojo's default port 34872. Monster Delivery uses **34873**, so both
can run side by side.

1. Open the Monster Delivery place in Studio.
2. In the Rojo plugin, set the host to `localhost` and the port to `34873`. The plugin
   remembers the last port, so it may still show 34872.
3. Click **Connect**. The plugin should name the project `monster-delivery`. If it names
   `anime-nexus-online`, it is on the wrong port.

If Connect says "Couldn't connect", check that the server is up:

```bash
curl http://localhost:34873/api/rojo
```

The place is not published yet, so Studio reports place ID 0. `default.project.json` has no
`servePlaceIds` lock. Add the place ID there once the place is published.

## Layout

| Path | Becomes | What |
|---|---|---|
| `src/server/init.server.luau` | `ServerScriptService.Server` (Script, RunContext Server) | the one server Script: requires every `services/*`, runs `init()` then `start()` |
| `src/server/services/<Name>/` | ModuleScripts | one service per system |
| `src/server/dev/` | ModuleScript | Studio-only test commands |
| `src/client/init.client.luau` | `ReplicatedStorage.Client` (Script, RunContext Client) | the one client Script: same loader over `controllers/*` |
| `src/client/controllers/<Name>/` | ModuleScripts | one controller per screen/system |
| `src/shared/config/` | `ReplicatedStorage.Shared.config` | every number |
| `src/shared/content/` | | species and island data |
| `src/shared/route/` | | route generator, solver, schedule (pure functions) |
| `src/shared/net/` | | every remote, declared once |
| `src/shared/util/` | | Logger, Signal, Clock, Rng, Device, AudioBus |
| `src/replicatedfirst/` | `ReplicatedFirst` | loading screen |
| `Packages/`, `ServerPackages/` | `ReplicatedStorage.Packages`, `ServerScriptService.ServerPackages` | Wally output, not committed |

Rules: no scripts in Workspace (use CollectionService tags: `Incubator`, `HouseDoor`,
`SpringPad`, `TungSpot`); every remote in `shared/net/definitions.luau` and validated on the
server; every number in `shared/config/`; saved data through the `Data` service only;
structured logs through `shared/util/Logger`.
