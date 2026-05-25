Guardian Paladin Helper
Version: 0.1.0

Goal
-----
This addon starts as a focused Protection Paladin rotation helper for WoW 3.3.5.
It is intentionally separated from healer watch, macros, and talent guides so each
feature can be tested without breaking the rest.

Objetivo
--------
Este addon empieza como asistente visual de rotacion para Paladin Proteccion en
WoW 3.3.5. Esta separado de healer watch, macros y guia de talentos para probar
cada parte sin romper las otras.

Commands / Comandos
-------------------
/gph
  Show or hide the panel.

/gph mode 969
  Use the 969 Protection rotation priority.

/gph mode single
  Use a single target priority.

/gph mode aoe
  Use an area priority.

/gph reset
  Reset the panel position.

Current scope / Alcance actual
------------------------------
1. Movable visual panel.
2. Full rotation priority display with a WoW-style mode dropdown.
3. Cooldown-aware next spell recommendation.
4. Learned-spell filtering based on the real spellbook.
5. Visual talent comparison panel through /gph talents.
6. Simple success/miss feedback when the player casts a spell from the active
   rotation.
7. Optional key binding for the visual talent guide in the normal keyboard menu.
8. Compact combat panel, separate movable talent guide, and basic cleanse/move alerts.

Not included yet / No incluido todavia
--------------------------------------
1. Healer watch and party threat warnings.
2. Macro creation.
3. Talent guide.
4. Native action bar glow.
5. Raid mode.

Technical notes / Notas tecnicas
--------------------------------
- Spell IDs are used first, then spell names as fallback.
- The addon does not cast protected spells automatically.
- The frame position is stored in GuardianPaladinHelperDB.
