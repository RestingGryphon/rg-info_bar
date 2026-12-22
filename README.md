# WoW Info Bar (`wow-info_bar`)

A lightweight, modular, Titan Panel–style top-of-screen information bar for **World of Warcraft Classic Forever** (`_forever_`, 1.15.x) with multi-flavor compatibility guards.

## Design Philosophy

- **Single-responsibility telemetry bar:** Read-only information and quick UI telemetry only. No mail notifications, no auto-sell gray junk, and no auto-repair vendor automation.
- **Zero external dependencies:** 100% pure self-contained Lua (`local ADDON_NAME, ns = ...`). No Ace3, no LibStub, no LibDataBroker.
- **Combat-safe & multi-flavor guarded:** All Classic/Retail API differences (containers, items, maps, professions, options panel) and Blizzard top-frame adjustments are cleanly guarded.

## Installation

1. Copy or clone the `wow-info_bar` folder into your WoW Classic Forever AddOns directory:
   ```text
   C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\wow-info_bar
   ```
2. Verify that `wow-info_bar.toc` sits directly inside that folder:
   ```text
   C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\wow-info_bar\wow-info_bar.toc
   ```
3. Launch or `/reload` World of Warcraft and ensure **WoW Info Bar** is enabled in the AddOns list.

## Slash Commands

Use `/wib` or `/wowinfobar`:

| Command | Description |
| --- | --- |
| `/wib` or `/wib options` | Open the in-game Options panel |
| `/wib help` | Show available slash commands |
| `/wib show` | Show the top info bar |
| `/wib hide` | Hide the top info bar |
| `/wib toggle <id>` | Toggle a module on/off (e.g. `/wib toggle gold`) |
| `/wib reset-session` | Reset session counters (gold, XP, honor, elapsed time) |
| `/wib alts` | Print a summary of tracked characters to chat |

You can also **right-click** the bar background (or any module without a custom right-click action) to open a quick context menu.

## Built-in Modules

| ID | Default Zone | Description |
| --- | --- | --- |
| `location` | Left | Zone/subzone & live `(X, Y)` coordinates; left-click inserts `[Zone (X, Y)]` into chat. |
| `bags` | Left | Free/total normal bag slots (excluding quivers, ammo pouches, soul/special bags); tooltip breaks down every bag. |
| `durability` | Left | Lowest & average equipped durability % + informational repair cost estimate (no auto-repair). |
| `gold` | Left | Character gold, session net `+/-`, and gold/hr; tooltip lists tracked alts, realm total, and grand total. |
| `xp` | Left | Level, XP %, rested XP %, XP/hr, and time-to-level ETA (shows `Lv <max> (Max)` at cap). |
| `honor` | Left | Classic PvP rank, session HKs & honor; tooltip shows today, this week, and lifetime HKs. |
| `hearthstone` | Center | Bind location and live Hearthstone (`6948`) cooldown (`Ready` or countdown). |
| `ammo` | Center | Auto-hiding tracker for equipped ammo, Warlock Soul Shards, and carried class reagents. |
| `alts` | Right | Realm alt count; tooltip lists level, zone, gold, free bags, rested %, hearthstone, professions (`Name rank/max`), and last seen. |
| `performance` | Right | Live FPS and Home/World latency; tooltip shows bandwidth & top 12 addons by memory; left-click runs garbage collection. |
| `volume` | Right | Master volume % or `Muted`; mouse wheel adjusts volume in 5% steps; left-click mutes/unmutes. |
| `clock` | Right | Local or Server time (12h/24h); tooltip shows both clocks, session time, and `/played` if observed; left-click toggles Local/Server. |

## Adding a New Module

1. Create a new file in `Modules/MyModule.lua` and add `Modules\MyModule.lua` to `wow-info_bar.toc`.
2. Register your module with `ns:RegisterModule(def)`:

```lua
local _, ns = ...

ns:RegisterModule({
    id = "mymodule",
    label = "My Module",
    defaultSide = "RIGHT",   -- "LEFT", "CENTER", or "RIGHT"
    defaultOrder = 50,
    defaultEnabled = true,
    events = { "PLAYER_ENTERING_WORLD" },
    interval = 5,            -- optional periodic OnUpdate interval in seconds

    OnInit = function(self, db)
        -- Called once after SavedVariables are loaded
    end,

    OnEvent = function(self, event, ...)
        self:Refresh()
    end,

    OnUpdate = function(self, elapsed)
        -- Return text (and optional hidden boolean), or call self:SetText(...)
        return "Hello: 42", false
    end,

    OnTooltip = function(self, tooltip)
        tooltip:AddLine("My Module", 1, 0.82, 0)
        tooltip:AddDoubleLine("Status", "OK", 0.8, 0.8, 0.8, 0.2, 1, 0.2)
    end,

    OnClick = function(self, button)
        if button == "LeftButton" then
            ns.Print("Clicked My Module!")
        end
    end,

    OnMouseWheel = function(self, delta)
        -- Optional mouse wheel handler
    end,
})
```

## License

MIT License — see [LICENSE](LICENSE).
