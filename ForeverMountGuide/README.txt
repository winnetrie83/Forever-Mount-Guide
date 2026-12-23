Forever Mount Guide 1.5.0-beta.4 | WoW Forever 1.60.1

Exit the game. Replace the ForeverMountGuide folder inside
World of Warcraft\_forever_\Interface\AddOns. Leave WTF untouched.
Your existing guide favorites remain available.

Open Collections > Mounts (Shift+P). The guide is enabled by default.
Use the top-right button to switch between Blizzard View and Mount Guide.
The choice is saved across sessions. No Blizzard files are changed.

Open Filter and check the groups you want to include. Changes apply immediately.
For missing mounts only, leave Not Collected checked and clear Collected and
Unknown. Include multiple sources or factions. Shared mounts match either
faction. Favorites Only narrows the current selection. Reset clears all filters
and the search. Done closes the menu.
Search by mount, zone, NPC, quest, mount or spell ID.
Scroll over the list one row at a time or drag the scrollbar.
The top counter covers the full guide. The number at the right shows matches.
Favorites are personal guide bookmarks. Mount works for collected mounts
outside combat, subject to normal riding and area restrictions.

Guide preview: scroll to zoom, left-drag horizontally to turn or vertically to tilt, and
drag with the right button to pan. Click Reset View or press the middle
mouse button to restore the initial view. Full View expands the preview.
Show Info restores the source panel. The bear starts farther away.
The guide uses its own camera for mounts with a display ID. Switch to
Blizzard View for the original controls.
Model data and journal source text depend on the client.
The guide uses English with localized client names and labels where available.

Commands
/fmg          Open the guide. If the journal is unavailable, use a separate window.
/fmg off      Restore the original Mounts view.
/fmg window   Open a standalone copy of the interface until closed.
/fmg refresh  Read the collection again while the guide is visible.
/fmg debug    Print counts and integration status after opening Mounts.

The 82 built-in entries are supplemented by additional journal entries.
Not Collected does not imply currently obtainable. Prices and reputation
requirements may change. Unknown indicates missing collection data.
Sources: https://www.azebott.com/mounts and the in-game C_MountJournal API.

1.5.0-beta.4 - Automatic discovery
Checks mount IDs 1-10000 alongside GetMountIDs. Hidden mounts are included by default.
Scanning runs while the guide is open, pauses during combat and resumes on reopening.
Extra entries appear under Journal. Search nosource for entries without guide or journal directions.
Results depend on client support and may include unavailable entries. Native filters stay unchanged.
/fmg debug shows scan progress. /fmg refresh restarts discovery while the guide is open.
/fmg hidden toggles extra hidden mounts and saves the choice across sessions and characters. Search hidden with filters reset. Hidden entries are unconfirmed and count towards the total only while included. /fmg debug reports overlaps, duplicates, invalid rows and hidden extras.

Faction labels use the client restriction when available. No faction lock
does not guarantee availability. A guide label is an acquisition hint only.
Search for Horde only, Alliance only, faction unknown or hidden.
Hover for faction and ID. Duplicate names show IDs. Scroll for journal
descriptions, IDs and current usability for collected mounts when available.
Missing artwork and the five Devilsaur placeholders on 1.60.1 use a question mark.
/fmg preview toggles the selected mount's artwork preference. /fmg refresh
retries failed loads. /fmg debug also reports selected mount data.
