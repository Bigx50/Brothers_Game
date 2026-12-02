# Brothers: script

The one source for every word in the game. Owner: Writer. Line ids are `<speaker>_<place>_NN`. The programmer shows lines with `tr()` by id from `game/text/lines.csv` (made from this file once the Godot project exists).

Status: **draft 2 (2026-10-27), waiting for Bear.** Callouts and Shaman Lord lines are filled in. Cutscene beats and the ending wait for the cutscene list in the full brief.

## Tone

- Saturday-morning cartoon brawler: loud, warm, funny, and proud. Four brothers who obviously love each other and tease each other.
- Arcade punch: callouts are short and shouted. Two to five words, ALL CAPS on screen for big moments (the prototype does this).
- Heart under the noise: the fight is for their village and family. The ending should feel earned and a little emotional, not jokey.
- Hmong pride, never a joke at the culture's expense. The Shaman Lord goes all out (Bear, 2026-10-27): creepy, drawn from Hmong ghost stories, played straight, never mocking.
- Never mean between brothers. Teasing, yes; put-downs, no.

## Brother voices

These come only from the prototype (colors, play styles, and face types in the code) and the brief. They describe the **game characters' attitude**, not how the real brothers talk. Real speech habits, catchphrases, or nicknames wait for Bear.

| Brother | Prototype traits | Game voice (draft) | Real facts needed from Bear |
|---|---|---|---|
| Long (Bear), gold | Fast, determined, "fastest feet in the family", default pick | Leads the charge. Quick, eager, first one in. | None for now (made-up shouts OK) |
| PaChai, green | Reliable, honest, "all heart", grin | Steady and warm, the one who checks on everybody. | None for now |
| Anong, blue | Longest reach, calm | Cool head, few words, dry humor. | None for now |
| Phouma, red | Heavy, slow and deliberate, cool, glasses | Unbothered and confident; big hits, small words. Belly is a light joke; glasses are real. | None for now |

## Shared lines (carried over from the prototype)

| Id | Speaker | Where | Text |
|---|---|---|---|
| all_battlecry_01 | Any brother (pitch per brother) | Stage start | Let's do this, Bro! |
| ui_banner_battlecry_01 | Screen banner | Stage start | LET'S DO THIS, BRO! |

## Per-brother callouts (draft for Bear)

Bear, 2026-10-27: players are the brothers as adults; made-up attack shouts are fine for now; "bro" sometimes; no Hmong phrase yet; Phouma's belly can be a light joke, and he really wears glasses. Special names are from the prototype. Specials marked Later are second specials (not in the first playable).

### Long (gold, fastest)
| Id | Where | Text |
|---|---|---|
| long_join_01 | Player joins | Long's in! Try to keep up. |
| long_special_01 | Golden Dragon Rush cut-in | GOLDEN DRAGON RUSH! |
| long_special_02 | Hundred Fists Barrage cut-in (Later) | HUNDRED FISTS! |
| long_taunt_01 | Combo of 10+ | Fastest feet in the family! |
| long_taunt_02 | Enemy wave cleared | Too slow! Next! |
| long_hurt_01 | Knocked down | Okay. Now I'm mad. |
| long_food_01 | Eats Egg Roll | Egg roll! Nobody saw that. |

### PaChai (green, reliable)
| Id | Where | Text |
|---|---|---|
| pachai_join_01 | Player joins | PaChai here. I got you, bro. |
| pachai_special_01 | Whirlwind Sweep cut-in | WHIRLWIND SWEEP! |
| pachai_special_02 | Rising Tiger cut-in (Later) | RISING TIGER! |
| pachai_taunt_01 | Combo of 10+ | Helmet on. Let's work. |
| pachai_taunt_02 | Enemy wave cleared | Everybody good? Good. |
| pachai_hurt_01 | Knocked down | Okay... that one counted. |
| pachai_food_01 | Eats Egg Roll | Back in it. Thanks, egg roll. |

### Anong (blue, long reach)
| Id | Where | Text |
|---|---|---|
| anong_join_01 | Player joins | Anong. Stay out of my reach. |
| anong_special_01 | Blazing Fist cut-in | BLAZING FIST! |
| anong_special_02 | Thunderclap Wave cut-in (Later) | THUNDERCLAP WAVE! |
| anong_taunt_01 | Combo of 10+ | You're already too close. |
| anong_taunt_02 | Picks up pipe | Even more reach. Perfect. |
| anong_hurt_01 | Knocked down | Hm. Lucky. |
| anong_food_01 | Eats Egg Roll | Fine. One egg roll. |

### Phouma (red, heavy)
| Id | Where | Text |
|---|---|---|
| phouma_join_01 | Player joins | Phouma's here. Belly's warmed up. |
| phouma_special_01 | Quake Slam cut-in | QUAKE SLAM! |
| phouma_special_02 | Ancestor's Suplex cut-in (Later) | ANCESTOR'S SUPLEX! |
| phouma_taunt_01 | Combo of 10+ | That's not a belly. That's armor. |
| phouma_taunt_02 | Enemy launched | Glasses stayed on. You didn't. |
| phouma_hurt_01 | Knocked down | My glasses! ...Still on. We're good. |
| phouma_food_01 | Eats Egg Roll | Finally. The belly approves. |

### Any brother
| Id | Speaker | Where | Text |
|---|---|---|---|
| all_lowhp_01 | Brother below 25% health | HUD shout | Bro, I need food! |
| all_revive_01 | Brother helped up (if the rules add it) | Teammate assist | Get up, bro. We're not done. |

Duo team-up cries: waiting for the Designer to say which pair does which of the six Duos.

## Bamboo Hollow mini-boss

| Id | Speaker | Where | Text |
|---|---|---|---|
| troll_intro_01 | Forest Troll | Mini-boss appears | FOUR SNACKS. ONE TROLL. |
| troll_hurt_01 | Forest Troll | Below half health | Snacks... hit back?! |
| long_troll_01 | Long | Troll defeated | Bamboo's clear. Shaman's next. |

## Evil Hmong Shaman Lord (Stage 3, Later)

Bear, 2026-10-27: "go all out on the Shaman Lord" using Hmong ghost stories and hauntings. Players are adults, so he can be truly creepy, but still cartoon. Folklore used (sources at the end of this section):
- Hmong belief that a person has many souls, which can be lost or stolen.
- Poj ntxoog, a feared forest spirit linked to tigers and were-tigers.
- Dab tuag, the undead.
- The Otherworld, reached through caves, with a bridge over water where people and spirits meet.

| Id | Speaker | Where | Text |
|---|---|---|---|
| shaman_intro_01 | Shaman Lord | Boss appears | Four brothers. So many souls. |
| shaman_intro_02 | Shaman Lord | Boss appears | I only need one from each of you. |
| long_shaman_01 | Long | Boss appears | Not today. Not our village. |
| shaman_summon_01 | Shaman Lord | Summons forest spirits | Poj Ntxoog! Your tigers are hungry! |
| shaman_taunt_01 | Shaman Lord | Hits a brother | One soul loosened. Eleven to go. |
| shaman_taunt_02 | Shaman Lord | Brother knocked out | Lost in the forest. Forever. |
| shaman_phase2_01 | Shaman Lord | Phase 2 starts (Wrath of the Shaman) | I walk the bridge between worlds! |
| shaman_phase2_02 | Shaman Lord | Phase 2 starts | Follow me, brothers. If you dare. |
| shaman_minions_01 | Shaman Lord | MINIONS RISE | Rise, dab tuag! Rise, my dead! |
| phouma_shaman_01 | Phouma | Phase 2 starts | Ghosts? Cool. I punch ghosts too. |
| pachai_shaman_01 | PaChai | Phase 2 starts | Stay together. He wants us split up. |
| anong_shaman_01 | Anong | Phase 2 starts | Breathe. He's just loud. |
| shaman_hurt_01 | Shaman Lord | Below half health | Mortal fists? IMPOSSIBLE! |
| shaman_defeat_01 | Shaman Lord | SHAMAN DEFEATED | My spirits... leave me...? |
| all_shaman_win_01 | All brothers | After defeat | Brothers, bro! |

Sources:
- Nicholas Tapp, "Hmong Religion," Asian Folklore Studies (Poj ntxoog/Pog Ntxoog, were-tigers, the Otherworld through caves, the bridge where souls and spirits meet): https://asianethnology.org/article/148615-hmong-religion.pdf
- AsAmNews, "The 12-soul deep, 5,000-year-old roots of Hmong scary storytelling" (2023-10-31) (dab tuag, poj ntxoog, dab tsog, shamans bringing souls back): https://asamnews.com/2023/10/31/hmong-ghost-stories-hmong-scary-stories-hmong-scary-storytelling-halloween2023/
- Not used on purpose: dab tsog, the night spirit that sits on sleepers' chests. AsAmNews ties it to the real sleep deaths of Hmong refugee men in the US (1977 to 1982). It could hit close to home, so it's Bear's call.

## Screen words carried over from the prototype

For the UI/UX Designer to confirm or replace. Move and food names are the Designer's (brief and `assets.json`); they're listed here only so the text lives in one place.

| Id | Where | Text |
|---|---|---|
| ui_title_01 | Title | BROTHERS |
| ui_title_sub_01 | Title | A BEAT-'EM-UP FOR FOUR BROTHERS |
| ui_title_tribute_01 | Title | A tribute for PaChai · Phouma · Anong · Long |
| ui_title_press_01 | Title | PRESS ANY BUTTON |
| ui_select_01 | Brother select | CHOOSE YOUR BROTHER |
| ui_ready_01 | Stage start | GET READY… |
| ui_stage1_name_01 | Stage 1 card | BAMBOO HOLLOW |
| ui_combo_01 | HUD | COMBO x{n} |
| ui_duo_ready_01 | HUD | DUO READY! |
| ui_meter_low_01 | HUD | NOT ENOUGH METER |
| ui_wave_clear_01 | HUD | WAVE CLEAR |
| ui_stage_clear_01 | Results | STAGE CLEAR |
| ui_results_time_01 | Results | CLEAR TIME |
| ui_results_combo_01 | Results | MAX COMBO |
| ui_results_health_01 | Results | HEALTH BONUS |
| ui_results_wave_01 | Results | WAVE BONUS |
| ui_results_total_01 | Results | STAGE TOTAL |
| ui_pause_retry_01 | Pause | RETRY STAGE |
| ui_pause_quit_01 | Pause | QUIT TO TITLE |
| ui_skip_01 | Cutscene | PRESS ANY BUTTON TO SKIP |
| ui_thanks_01 | Credits | Thanks for playing BROTHERS |

Later (stages 2 and 3, from the prototype): NIGHT MARKET ROW, SHAMAN'S PEAK, EVIL HMONG SHAMAN LORD, THE SHAMAN RAGES, Phase 2: Wrath of the Shaman, MINIONS RISE, The final ritual begins, SHAMAN DEFEATED, THE VILLAGE REJOICES, TRUE HEROES OF THIS WORLD.

## Cutscenes

Waiting for the cutscene list in the full brief. The ending ("The Village Rejoices") goes to Bear through the Producer before it's final.

## Open questions for Bear (via Producer)

1. Use dab tsog (the chest-sitting night spirit) for the Shaman Lord, or leave it out? (See the note above.)
2. The Shaman Lord says each brother has 12 souls ("Eleven to go"), from the folklore. OK?

Answered 2026-10-27: players are the brothers as adults; made-up shouts for now; "bro" sometimes; no Hmong phrase yet; go all out on the Shaman Lord; Phouma's belly can be a light joke.

## Changes

- 2026-10-27: First draft. Tone, voice guide, prototype lines carried over, placeholder callout ids, questions for Bear.
- 2026-10-27: Draft 2. Bear's answers added. Every brother callout written (join, specials, taunts, knockdown, food), plus the Forest Troll and Shaman Lord lines with folklore sources. Two new questions for Bear.

## System UI labels (Milestone 1 additions)

Added for Milestone 1 HUD, progression, pause, and stage flow so zero player-facing strings are hardcoded in GDScript.

| Id | Where | Text |
|---|---|---|
| ui_brother_long_01 | Roster / HUD | LONG |
| ui_brother_pachai_01 | Roster / HUD | PACHAI |
| ui_brother_anong_01 | Roster / HUD | ANONG |
| ui_brother_phouma_01 | Roster / HUD | PHOUMA |
| ui_role_long_01 | Brother select | GOLD · FAST STRIKER |
| ui_role_pachai_01 | Brother select | GREEN · ALL-ROUNDER |
| ui_role_anong_01 | Brother select | BLUE · LONG REACH |
| ui_role_phouma_01 | Brother select | RED · HEAVY GRAPPLER |
| ui_stat_str_01 | Stats / Level Up | STR |
| ui_stat_def_01 | Stats / Level Up | DEF |
| ui_stat_spi_01 | Stats / Level Up | SPI |
| ui_stat_agi_01 | Stats / Level Up | AGI |
| ui_hud_hp_01 | HUD | HP |
| ui_hud_sp_01 | HUD | SP |
| ui_hud_lv_01 | HUD | LV {n} |
| ui_hud_xp_01 | HUD | XP {cur}/{max} |
| ui_hud_go_01 | HUD | GO! -> |
| ui_hud_boss_troll_01 | Boss HP Bar | FOREST TROLL |
| ui_hud_pipe_01 | HUD | PIPE x{n} |
| ui_hud_controls_01 | HUD / Select | MOVE: WASD/ARROWS · ATK: J · JUMP: K/SPACE · SPEC: L · SPEC2: I · GRAB: U · PAUSE: ESC |
| ui_select_start_01 | Brother select | PRESS ENTER / J TO FIGHT |
| ui_select_back_01 | Brother select | ESC: BACK |
| ui_select_spec1_01 | Brother select | SPECIAL 1: {name} |
| ui_select_spec2_01 | Brother select | LV 5 SPECIAL: {name} |
| ui_select_locked_01 | Brother select | LOCKED (LV 5) |
| ui_select_unlocked_01 | Brother select | UNLOCKED |
| ui_pause_title_01 | Pause | PAUSED |
| ui_pause_resume_01 | Pause | RESUME |
| ui_game_over_01 | Defeat | KNOCKED OUT |
| ui_level_up_01 | Results | LEVEL UP! |
| ui_stat_points_01 | Results | STAT POINTS: {n} |
| ui_results_xp_01 | Results | XP EARNED |
| ui_results_continue_01 | Results | PLAY AGAIN |
| ui_results_select_01 | Results | SWITCH BROTHER |
| ui_special2_locked_01 | HUD | UNLOCKS AT LV 5 |
