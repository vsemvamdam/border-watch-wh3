# Border Watch

A single-player campaign mod for **Total War: WARHAMMER III**. Check the two counters under the minimap before ending your turn. Click to visit each visible enemy army without moving your own troops.

![Border Watch on the campaign map](screenshots/01-home.jpg)

| Counter | Armies shown |
| --- | --- |
| Home | Visible enemy armies in your regions. An exclamation mark flags a siege. |
| Border | Visible enemy armies in regions next to yours. These may be out of attack range. |

Hover for the region, faction and siege status. Left-click to advance and right-click to go back. Each list starts with besieging armies and keeps its own position. The tooltip follows the selected army and shows up to seven entries.

## Installation

- **Steam** — [Subscribe on the Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3866824484) and enable Border Watch in the mod manager.
- **Manual** — Download [border_watch.pack](https://github.com/vsemvamdam/border-watch-wh3/releases/latest/download/border_watch.pack) and put it in the game's `data` folder. Enable it in the mod manager.

Use one copy at a time. Expand the minimap on your turn and close any open lists below it. To remove the mod, disable it and unsubscribe or remove the local pack.

## Compatibility

Tested on the Immortal Empires campaign map in version 9.0.6.0.

- Single-player campaigns with a standard campaign minimap. Disabled in the prologue and multiplayer.
- No extra mod dependencies. No changes to campaign balance or saved state.
- Only factions at war with you count. Standalone heroes, settlement garrisons and armies at sea are excluded. You need to hold a region for the counters to have a border to check.
- The mod includes English, Russian, French, German, Italian, Spanish, Brazilian Portuguese, Polish, Czech, Turkish, Korean and both Chinese scripts. If another mod renames the Ice Court, the language check may fall back to English.
- If the counters are missing, expand the minimap, check the load list and try disabling any mods that replace the minimap. Check `lua_mod_log.txt` in the game directory for `[Border Watch]`.

![Border army near Vitevo](screenshots/02-border.jpg)

## Build

Run `python src/build.py dist` with Python 3.11 or later. This writes `dist/border_watch.pack` using the standard library. The pack contains the campaign script and two UI layouts. The game supplies its own button textures.

Optional checks require the Python package lupa. Run `python tests/check.py` to simulate campaign events and check the counters and camera navigation.

## Пограничный дозор

Два счётчика под мини-картой показывают видимые армии фракций, с которыми вы воюете. «В землях» учитывает ваши регионы, «У границ» — соседние. Восклицательный знак предупреждает об осаде в ваших землях. Соседство не гарантирует, что противник сможет атаковать на следующем ходу.

Наведите курсор на счётчик, чтобы увидеть список армий. ЛКМ переводит камеру к следующей цели, ПКМ возвращает к предыдущей. Осады идут первыми.

Подпишитесь на мод в Мастерской или положите файл `border_watch.pack` из релиза в папку `data` игры. Включите одну копию в менеджере модов. Откройте одиночную кампанию и разверните мини-карту в свой ход. Пролог и сетевая игра не поддерживаются.
