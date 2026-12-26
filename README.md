# HMRP Framework

A custom FiveM roleplay framework you can deploy as a **txAdmin recipe**. Every resource is written from scratch for HMRP. The only third-party resources are [oxmysql](https://github.com/overextended/oxmysql), the database driver, and [pma-voice](https://github.com/AvarianKnight/pma-voice), which handles proximity voice and phone call audio.

| Resource | What it does |
|---|---|
| `hmrp-core` | Players, multi-character selection, jobs and grades, duty, economy (cash, bank, society accounts, paychecks, transfers, transaction log), hunger and thirst, death and respawn, HUD, notifications, callbacks, admin commands |
| `hmrp-inventory` | Inventory with slots and weight limits, hotbar (keys 1–5), drag and drop UI, shops, job stashes, personal stashes, vehicle trunks and gloveboxes, ground drops, giving items, searching players, weapons with ammo tracking (one ammo item loads one full magazine), usable and consumable items |
| `hmrp-banking` | Bank branches and ATMs: savings accounts with interest, shared accounts with members, transfers, statements, debit cards with PINs (stealable!), ATM daily limits, society management for bosses, invoices/billing |
| `hmrp-appearance` | Character creator (heritage, face, hair, makeup, clothes) that opens for every new character, the look saved per character and shown on the selection screen, clothing stores, barbers and saved outfits |
| `hmrp-phone` | Smartphone: calls (voice via pma-voice), text messages with location sharing, contacts, mobile banking, a Garage app (locate and valet, with hmrp-garage), a Services app for requesting police/EMS/mechanic/taxi, the *Pulse* social feed, and settings (wallpaper, silent mode, hidden caller ID) |
| `hmrp-radio` | Handheld radio on pma-voice: channels 1–500 with decimals, job-locked channels for police and EMS, presets, volume, mic clicks, talking animation |
| `hmrp-chat` | Roleplay chat that replaces the default chat: `/me` and `/do` (also shown above your head), `/try`, `/roll`, `/whisper`, `/shout`, local and global OOC, private messages, paid adverts, reports to staff, a staff channel and announcements. Plain text goes to local OOC. Command suggestions with parameter help, message history, colour-coded message types, and a window that fades when idle. Works with scripts written for the default chat |
| `hmrp-hud` | HUD: money, job, status rings beside the minimap (health, armour, hunger, thirst, stress, oxygen, voice range), radio channel, compass with street and area, and a vehicle panel with speed, gear, RPM, fuel, engine damage, mileage (odometer saved per plate), seatbelt and lights. Replaces the basic HUD in hmrp-core |
| `hmrp-fuel` | Fuel use while driving (based on RPM and vehicle class), engine cuts out when empty, refuelling at every gas station pump (cash or bank), jerry cans, `/setfuel` for admins |
| `hmrp-dealership` | Three dealerships: Puerto del Sol Marine (10 civilian boats) and Los Santos Aviation at LSIA (8 helicopters, 15 planes; no armed, military, police or cargo aircraft), and Premium Deluxe Motorsport with showroom cars and a catalog of 487 vehicles (every car, motorcycle and bicycle up to The Chop Shop, without emergency, military, armoured, weaponised, novelty or job vehicles) with a live 3D preview, stats and colours, timed test drives, buying with cash or bank (the car is delivered outside with a unique plate and a full tank), owned vehicles saved to the database, `/givecar` for admins |
| `hmrp-garage` | Public garages (Legion Square, Pink Cage, Sandy Shores, Paleto) that keep mods, colours, fuel and damage, an impound lot for lost vehicles, and a **Garage** phone app to locate your vehicles (GPS) or have a valet drop one off near you for a fee. `/impound` for admins |
| `hmrp-vehiclekeys` | Vehicle keys as a **Vehicle Key** inventory item (the plate is in its metadata, so keys can be handed over like any item). Keys are given when you buy a car, take it out of a garage or have it delivered, and taken back when you park it. Lock/unlock with `L`, the engine won't start without keys, hotwiring, lockpicks, temporary keys for test drives and carjacking |
| `hmrp-mechanic` | Mechanic businesses, each with its own shops, staff and society account (Cruisin Craftsman at Benny's and LS Customs Burton, Sandy Shores Motors in Harmony): parts that wear out as you drive (radiator, transmission, brakes, clutch, axle, fuel tank, tyres) with symptoms you can feel, a diagnostic tablet, part-by-part repairs using parts ordered on the shop computer, a full customisation menu (performance, paint including **28 pearl flip paints** (a base colour with a contrasting pearl that shows as the light moves), custom RGB, and chameleon paints if you add a chameleon paint pack (`ChameleonPackInstalled` in `hmrp-mechanic/shared/mods.lua`), body kits, wheels, xenons, neons, tint, plates, liveries, extras) with a live camera, invoices with commission, job vehicles, staff management for the owner, repair kits, and self-service stations when no mechanic is on duty. Advanced work: **nitrous** (fitted kits, refill bottles, HUD gauge, exhaust flames), **engine swaps** with new sounds, a **tuning laptop** (ECU, gearing, brake and grip balance, suspension, anti-roll, launch control), **stance** (camber, track width, ride height), a **dyno** with power/torque sheets, **car lifts**, **work orders** (vehicles stored at the shop until the owner collects them), **flatbed towing** to the impound, and a **service history** per plate |
| `hmrp-doorlock` | Locks for building doors, double doors and gates. Doors open by job (with a lowest grade and optional on-duty check), job type, item (keycards, optionally single use), citizen ID or keypad code; some can be lockpicked with a skill check that may alert the police. Doors can lock themselves again after a set time. Admins add, edit and delete doors in game with `/doorlock` by aiming at them, and the doors are saved in the database. Comes with the Mission Row police station doors |
| `hmrp-crafting` | Crafting for everything except weapons and ammo (they are refused even if added to a recipe). Workbenches at the scrapyards, Parts Benches for mechanics at Benny's and LS Customs, a Recycling Station that breaks items down into materials, and **portable workbenches** players can set up anywhere (saved in the database). A crafting window with categories, search, materials you have and need, tools that are kept, blueprints, quantity up to 10, and **crafting levels** that unlock recipes as you earn XP. Materials are sold at the Hardware Store |
| `hmrp-idcard` | ID card and licenses: Driver's, Weapon, SAMS, SASP, Pilot, Boat, Hunting and Fishing. Using one shows the card on screen to you and everyone next to you, with **Hailmary RP** and the license name across the top, the holder's photo, name, date of birth, license number, issue and expiry dates, and a stamp when it is expired or revoked. Every new character gets an ID card and a driver's license. Buy, renew and reprint at the City Hall licensing desk; weapon, SAMS and SASP licenses are issued by police and EMS ranks. The boat and aircraft dealers ask for a valid boat or pilot license |
| `hmrp-postals` | 646 postal codes (100 to 745) placed along the real road network, numbered south to north. The HUD shows your nearest postal next to the street name. `/postal 245` sets a waypoint (it clears itself when you arrive), `/postal` alone clears it. **F5** opens the postal map: a full map of the island with every postal, district names, your position and heading, your waypoint, search, and click-a-postal-to-route |
| `hmrp-postalmap` | The same postal codes drawn on the game's own pause menu map and minimap, in the HMRP dark map style with district names. Drag and drop: stop it to get the original GTA map back |
| `hmrp-weather` | Server-controlled weather and time: everyone sees the same sky, and GTA's own random weather is switched off. Weather changes on its own every 15–30 minutes in believable steps (clouds build before rain, storms ease into clearing) with a smooth 45-second transition, a synced clock (GTA speed, slower, or the server's real time), a snow season with tyre and footprint tracks, blackouts, and weather and time remembered across restarts |
| `hmrp-loadscreen` | Loading screen: Hailmary RP logo (`html/logo.webp`) and neon theme, staff team card (name, position, picture, role), live loading progress, rotating tips, rules, controls, the player's name and player count, optional background slides or video and music (`html/config.js`, files in `html/media`). Stays up until character select opens |
| `hmrp-dispatch` | Police and EMS dispatch: detects gunshots, fights, carjacking, lockpicking, hotwiring, people going down and serious crashes (when a local witnesses it), with the suspect's gender and description, their vehicle (colour, model, plate or part of it), direction, street and postal. Alert cards, map blips, respond key, recent calls list, `/911`, `/311`, panic button, officer down. Other scripts can raise any alert |
| `hmrp-ui` | UI library for every script: notifications, progress bars and circles (with animations, props and control locks), a radial menu (with a built-in Vehicle menu), context menus, alert and input dialogs, text UI prompts and skill checks. Hides the game's own notification feed, help box and HUD text. The framework's notifications and progress bars use it |
| `hmrp-target` | Third-eye targeting (hold **Left ALT**) for global peds, vehicles, objects and players, plus models, specific entities, and sphere or box zones |
| `hmrp-example` | A template in `[custom]` that shows how to write your own scripts against the framework |

---

## 1. Deploying with txAdmin

1. Start FXServer with txAdmin and open the setup page.
2. Choose **Popular Recipes → Remote URL Template** and paste:
   ```
   https://raw.githubusercontent.com/allan021577/hmrp_framework/main/recipe.yaml
   ```
   If the default branch is not `main`, replace it with the branch name. The recipe also downloads this repository's **default branch**.
3. Fill in your license key and the MySQL/MariaDB details. The deployer creates the database and runs `sql/hmrp.sql`.
4. Start the server. Your txAdmin admin account is added to `group.admin` automatically.

What the recipe does:
- downloads the default cfx resources into `resources/[cfx-default]`
- downloads oxmysql into `resources/[ox]`
- downloads pma-voice v7.0.0 into `resources/[voice]`
- copies `resources/[hmrp]`, `resources/[custom]` and `server.cfg`
- creates the tables
- fills in the `{{variables}}` in `server.cfg`

### Manual install (without the recipe)
1. Copy `resources/[hmrp]` and `resources/[custom]` into your server's `resources` folder, and install `oxmysql` and `pma-voice`.
2. Run `sql/hmrp.sql` on your database.
3. Use `server.cfg` as a template and replace the `{{...}}` placeholders yourself.

> **Do not** `ensure spawnmanager` or `basic-gamemode`. `hmrp-core` handles spawning and character selection.

---

## 2. Player controls

| Key / command | Action |
|---|---|
| `T` | Open the chat. Start with `/` to see commands, `Tab` completes, `↑`/`↓` for your last messages, `Page Up`/`Page Down` scroll, `Esc` closes |
| `/me` `/do` | Describe what your character does / the scene (seen by players within 20 m, and above your head) |
| `/try` `/roll` | Try an action with a 50% chance, or roll dice (`/roll`, `/roll 20`, `/roll 2d6`) |
| `/whisper` `/shout` | Say something to players within 3 m / 40 m |
| `/looc` `/ooc` | Local (20 m) or global out of character chat. Plain text in chat is local OOC |
| `/pm [id] [message]` `/r` | Private message a player, reply to the last one |
| `/911 [message]` `/911a` `/311` | Call emergency services (your location is sent), anonymously, or the non-emergency line |
| `G` (police / EMS) | Respond to the newest dispatch call: sets a waypoint and tells other units you are going |
| `Page Up` or `/dispatch` | Recent dispatch calls, with respond and waypoint buttons. `/dispatchmute` hides alert cards |
| `/panic` | Panic button (on-duty police and EMS) |
| `/ad` `/report` | Post an advert to everyone ($100 from the bank), send a report to online staff |
| `/clear` `/chatmode` | Clear your chat; chat window when closed: `auto` (fades), `always` or `off` |
| `F1` | Phone (or use the phone item). `Esc` puts it away; you can keep walking while it's open |
| `TAB` | Inventory (opens the glovebox when you're in a vehicle) |
| Use ammo, or `R` with an empty gun | Loads one full magazine into the gun in your hands (one ammo item = one magazine, whatever the magazine size) |
| `1`–`5` | Use hotbar slots |
| `Z` | Show the hotbar |
| Hold `Left ALT` | Target eye. Left click to choose an option |
| Push to talk | Voice chat uses the game's own push-to-talk key (GTA settings → Voice Chat, `N` by default) |
| `F11` | Change how far your voice carries (whisper / normal / shout) |
| Hold `CAPS LOCK` | Talk on the radio (radio must be on and on a channel) |
| `/radio` | Open the radio (or use the radio item). `/radio 101.5` turns it on and joins; `/radio off` turns it off |
| `X` | Hands up (other players can search you). While a progress bar is showing, `X` cancels it instead |
| `E` | Lock or unlock the door you're next to, or open its keypad (rebind it in Settings > Key Bindings > FiveM). The third eye has Lock, Unlock, Use keypad and Pick the lock options on doors too |
| `E` (at a bench) | Open the crafting window. `Esc` closes it, `Enter` crafts. `X` cancels crafting part-way (finished copies are kept) |
| `F3` | Radial menu. Click an item, `Backspace` or right click goes back, `Esc` closes. In a vehicle it has engine, doors, windows and seats; on-duty mechanics get a Mechanic menu |
| `E` (when dead) | Respawn at the hospital once the timer ends |
| `/shuff` | Slide from the front passenger seat into the driver's seat. Passengers no longer move over by themselves when the driver gets out (`Config.DisableSeatShuffle` in hmrp-core). Riders also don't get a helmet put on automatically on bikes (`Config.DisableAutoHelmet`) |
| `/logout` | Back to character selection |
| `/duty` `/job` `/cid` `/balance` | Job and character info |
| `/pay [id] [amount]` | Give cash to a nearby player |
| `/bill [id] [amount] [reason]` | Send an invoice (paid to your job's society if you're on duty in a billing job) |
| `/invoices` | View and pay your invoices from anywhere |
| `/togglehud` | Hide or show the HUD |
| `/hud` | HUD settings: mph or km/h, compass on/off, minimap on foot, size |
| Dealership salesperson or showroom car (target or `E`) | Open the vehicle catalog: drag to turn the car, pick a colour, test drive it, or buy it |
| Garage attendant (target or `E`) | See your vehicles and take out the ones parked there |
| `E` while driving in a garage area, or target a vehicle | Store the vehicle (only your own) |
| Impound lot attendant | Pay the release fee (cash or bank) to get a lost vehicle back |
| Phone → Garage | Every vehicle you own and where it is. **Locate** sets a GPS waypoint, **Deliver** has a valet drop it off near you (fee, plus the impound fee if it was impounded) |
| `L` | Lock or unlock the nearest vehicle you have keys for (or the one you're in) |
| Use a **Vehicle Key** in the inventory | Lock or unlock that key's vehicle if it's within 25 m |
| `H` (driver seat, no keys) | Hotwire the vehicle (8 s, 40% chance) |
| Use a **Lockpick** next to a locked vehicle | Try to open the doors (50% chance; the pick can break) |
| Gas pump (target or `E`) | Refuel the closest vehicle: pick an amount, pay cash or bank, and stay next to it while it fills. You can also buy a jerry can there |
| Mechanic shop points (target or `E`) | Toggle duty, shop computer (order parts, manage staff), parts shelf, personal locker, shop vehicles |
| Target a vehicle → **Diagnose** (or `/diagnose`) | On-duty mechanics: open the tablet with every part's condition and repair the worn ones (needs the parts in your pockets) |
| Target a vehicle in a shop bay → **Customise** | Mechanics: open the customisation menu. Drag to look around, scroll to zoom. **Finish** installs it and can invoice the driver. When no mechanic is on duty anyone can use it (self-service, prices x1.35) |
| Target a vehicle at a self-service station → **Self-service repair** | Sandy Shores, Paleto and La Mesa: pay to bring the car back up to driving condition |
| Use a **Repair Kit** / **Advanced Repair Kit** / **Cleaning Kit** | Patch the engine enough to reach a mechanic / a bigger roadside repair (mechanics) / wash the car |
| Target a vehicle → **Tuning laptop** (or `/laptop`, or use the item) | Mechanics with a Tuning Laptop: engine swaps and nitrous (in a bay), tune and stance (anywhere), dyno runs (on the dyno spot), history |
| Hold `Left Shift` while driving | Nitrous, if the vehicle has a kit fitted. The bottle level shows on the HUD |
| Use a **Nitrous Bottle** next to a vehicle | Refill its nitrous |
| Hold throttle + brake while stopped, let go of the brake | Launch control (when switched on in the tune) |
| Lift controls (target or `E`) | Mechanics: raise or lower the car parked on the lift. Under-car repairs are quicker on a raised lift |
| Target a vehicle in a bay → **Book in (work order)** | Store a customer's vehicle at the shop with notes. The shop computer's **Work orders** tab brings it out, parks it again and marks it ready (with an invoice to the owner) |
| Shop front desk → **Collect my vehicle** | Owners pick up booked-in vehicles |
| Target a vehicle → **Load onto flatbed** / target the flatbed → **Unload** | On-duty mechanics and police. At the impound lot, **Impound vehicle** sends it to the impound and pays a towing fee |
| Phone → Services → Mechanic | Pick a reason (breakdown, tow, out of fuel, flat tyre, locked out, upgrades) and send your location to every on-duty mechanic |
| Use an **ID card** or any **license** | Show it on screen to you and everyone within 3 m (8 seconds; `Backspace` puts it away) |
| City Hall licensing desk (target or `E`) | Apply for, renew or reprint your ID card and licenses (paid in cash, or from the bank if you're short) |
| `/issuelicense [id] [type]` `/revokelicense [id or citizen ID] [type]` `/checklicenses [id]` | Police and EMS ranks that can issue a license (and admins): issue or renew one, revoke one, or list what a player holds. Types: `driver`, `weapon`, `sams`, `sasp`, `pilot`, `boat`, `hunting`, `fishing`, `id_card` |
| `B` (in a vehicle) | Seatbelt. Unbelted occupants can go through the windscreen in a crash above 45 mph; you can't get out while buckled |
| Clothing store (target or `E`) | Browse clothes, or open **My outfits** to save, wear and delete outfits (free) |
| Barber (target or `E`) | Hair, beard, eyebrows, makeup and eye colour |
| `A` / `D` in the creator | Rotate your character. `Esc` cancels (not allowed while creating a new character) |

On the character selection screen, click a character to preview their look. A new character goes straight into the creator.

Every key can be rebound in **Settings → Key Bindings → FiveM**.

### Admin commands (need the `hmrp.admin` ACE)
`/givemoney [id] [cash|bank] [amount]`, `/removemoney`, `/setmoney`, `/setjob [id] [job] [grade]`, `/revive [id]`, `/setstatus [id] [hunger|thirst|stress] [0-100]`, `/car [model]`, `/dv`, `/tp [x y z | id]`, `/tpm`, `/coords`, `/setfuel [0-100]` (vehicle you're in), `/givecar [id] [model]` (owned vehicle, saved to the database), `/impound` (sends the vehicle you're in or next to to the impound), `/givekeys [id]` (key item for the vehicle you're in; `/car` vehicles come with temporary keys), `/skin [id]` (opens the full creator for free on yourself or a player), `/fixcar` (fully repairs the vehicle you're in, every part included), `/setpart [part] [0-100]` (sets one part's condition on the vehicle you're in, for testing), `/setnitro [0-100|off]` (fits nitrous to the vehicle you're in and sets the bottle), `/cleartuning` (removes the engine swap, tune, stance and nitrous from the vehicle you're in), `/setcraftxp [id] [xp]` (sets a player's crafting XP and so their level), `/doorlock` (door menu: add a door by aiming at it, then lock, unlock, teleport to, edit or delete doors), `/staff [message]` (staff chat; staff also see `/report`s), `/announce [message]`, `/clearall` (clears everyone's chat), `/toggleooc` (turns global OOC on or off), `/weather [type]` (no type: show it), `/freezeweather`, `/time [hour] [minute]`, `/freezetime`, `/morning` `/noon` `/evening` `/night`, `/blackout`, `/snow` (snow season on/off)

```cfg
add_ace group.admin hmrp.admin allow
add_principal identifier.fivem:123456 group.admin
```

---

## 3. Configuration

| File | Contents |
|---|---|
| `hmrp-core/shared/config.lua` | Spawn, character limit, accounts, paychecks, hunger and thirst, death |
| `hmrp-appearance/shared/config.lua` | Clothing store and barber locations, prices, blips, max saved outfits |
| `hmrp-phone/shared/config.lua` | Open key, item requirement, ring time, voice resource, message limits, Services jobs, feed name and limits, wallpapers |
| `hmrp-radio/shared/config.lua` | Max channel, job-locked channel ranges, default volume, number of presets, optional keybinds |
| `hmrp-hud/shared/config.lua` | Default units and layout, starting mileage range, engine warning level, seatbelt key and eject speed |
| `hmrp-fuel/shared/config.lua` | Price per %, refuel speed, how fast fuel is used (overall and per vehicle class), starting fuel, station locations, jerry can price and amount |
| `hmrp-dealership/shared/vehicles.lua` | Vehicles for sale: model, name, price, category |
| `hmrp-dealership/shared/config.lua` | Each dealership (cars, boats, aircraft): positions (salesperson, preview, delivery, test drive), the categories it sells, showroom vehicles, test drive length, an optional license (boat and pilot by default), payment methods, colours, plate pattern |
| `hmrp-garage/shared/config.lua` | Garage locations (attendant, parking area, bays), impound location and fee, valet fee, delay, drop-off distance and cooldown, locate on/off |
| `hmrp-vehiclekeys/shared/config.lua` | Lock key and range, whether the engine needs keys, carjack keys, hotwire time/chance, lockpick time/chance/break chance |
| `hmrp-mechanic/shared/config.lua` | Shops (owning `job`, blip, duty, computer, shelf, locker, bays, vehicle spawn), grade needed for performance parts, ordering and the advanced kit, self-service stations and markup, parts cost to the shop, job vehicles, how fast each part wears per km and in crashes, symptom thresholds, kit amounts, prices per vehicle class |
| `hmrp-mechanic/shared/config.lua` (part 2) | Grades for nitrous, tuning, swaps and work orders; lift, pickup desk and dyno positions per shop; nitrous key, power, drain and wear; engine swaps (sound, power, price); tuning step sizes, labour and launch control; lift height and repair speed-up; towing jobs, flatbed offset, impound reward; log webhook |
| `hmrp-mechanic/shared/parts.lua` | Repairable parts: item used, amount, time, grade, animation, and parts catalog prices |
| `hmrp-mechanic/shared/mods.lua` | Customisation prices and the paint lists (metallic, matte, metals, pearl flip, chameleon) |
| `hmrp-weather/shared/config.lua` | Weather cycle (what each weather can turn into, how often), transition time, snow season, clock speed or real time, start time |
| `hmrp-banking/shared/config.lua` | Bank locations, ATM models, account limits, savings interest, card fee, ATM daily limit, invoice jobs and commission |
| `hmrp-core/shared/jobs.lua` | Jobs, grades, salaries, boss grades, which bosses can use the society bank account (`bankAuth`), off-duty pay (`offDutyPay`). Jobs: Civilian, San Andreas State Police (`sasp`, 16 ranks from Cadet to Commissioner), EMS (`sams`), Cruisin Craftsman (`cruisincraftsman`, runs the hmrp-mechanic shops), Sandy Shores Motors (`sandyshoresmotors`), DOJ (`doj`), Taxi |
| `hmrp-inventory/shared/config.lua` | Slots and weight, starting items, shops, stashes, trunk sizes |
| `hmrp-inventory/shared/items.lua` | Every item definition |
| `hmrp-doorlock/shared/config.lua` | Prompt key, third eye on or off, default distance, animation, admin access to every door, sounds, lockpick item, difficulty, break and police alert chances, keypad lockout, and the doors kept in the file (fields are explained at the top of `Config.Doors`) |
| `hmrp-crafting/shared/config.lua` | Prompt key, third eye, use distance, most copies per craft, XP needed for each level, bench types (name, icon, prop, animation, job, placing item), fixed bench locations and blips, portable bench limits, item icons, categories |
| `hmrp-crafting/shared/recipes.lua` | Every recipe: bench types, category, what you get, materials, tools, blueprint, time, level and XP (fields are explained at the top) |
| `hmrp-idcard/shared/config.lua` | The name printed on every card (`Config.ServerName = 'Hailmary RP'`), show distance and time, each license (card name, colours, icon, City Hall price, reprint price, days until it expires, who can issue it, job it is for), starting licenses, City Hall position |
| `hmrp-postals/shared/config.lua` | Postal map key (F5), distance units (miles or kilometres), how close you must get before a postal waypoint clears |
| `hmrp-ui/shared/config.lua` | Accent colour, corner rounding and font; notification position, duration and sounds; progress position and cancel key; radial key and hold mode; text UI position; which native GTA notifications and HUD text to hide |
| `hmrp-target/client/config.lua` | Key, distances, debug zones |

**Item images:** place `<itemname>.png` in `hmrp-inventory/html/images/`. A placeholder made from the label is shown until you do.

**Extra money accounts:** add an entry to `Config.Accounts` (for example `crypto = { label = 'Crypto', default = 0 }`). It is saved and synced, and works with `AddMoney`/`RemoveMoney` automatically.

---

## 4. Writing custom scripts

Copy `resources/[custom]/hmrp-example`, rename it, and it starts automatically through `ensure [custom]`.

```lua
-- fxmanifest.lua
shared_script '@hmrp-core/import.lua'   -- gives you the global HMRP table
dependencies { 'hmrp-core' }
```

### Server

```lua
local Player = HMRP.Functions.GetPlayer(source)        -- nil if not logged in
Player.PlayerData.citizenid
Player.PlayerData.charinfo.firstname
Player.PlayerData.job          -- { name, label, grade, gradeLabel, salary, isBoss, bankAuth, offDutyPay, onDuty, type }
Player.PlayerData.metadata     -- { hunger, thirst, stress, isDead, ... }

Player.Functions.GetMoney('cash')
Player.Functions.AddMoney('bank', 500, 'Reason for log')     -- true/false
Player.Functions.RemoveMoney('cash', 50, 'Bought a thing')   -- false if not enough
Player.Functions.SetMoney('bank', 0, 'Reset')
Player.Functions.SetJob('sasp', 7)
Player.Functions.SetDuty(true)
Player.Functions.SetMetadata('stress', 20)
Player.Functions.AddStatus('hunger', 25)
Player.Functions.GetData()     -- live PlayerData (the field above is a snapshot when used across resources)

HMRP.Functions.GetPlayerByCitizenId('HMABC123')
HMRP.Functions.GetPlayers()                       -- list of sources
HMRP.Functions.GetPlayersByJob('sasp', true)    -- on duty only
HMRP.Functions.HasPermission(source, 'admin')     -- ACE hmrp.admin
HMRP.Functions.Notify(source, 'Hello', 'success') -- info|success|error|warning
HMRP.Functions.CreateCallback('my:cb', function(source, cb, arg1) cb('result') end)
HMRP.Functions.AddCommand('hello', 'Say hi', {}, nil, function(source, args) end)
HMRP.Functions.Revive(source)

HMRP.Functions.GetSocietyBalance('sasp')
HMRP.Functions.AddSocietyMoney('sasp', 1000, 'Fine payment')
HMRP.Functions.RemoveSocietyMoney('sasp', 1000, 'Equipment')
exports['hmrp-core']:TransferMoney(source, 'HMABC123', 500, 'bank', function(ok, msgOrName) end)
```

> Callbacks you register from another resource must not `Wait`/`await` before calling `cb`. If you need to, wrap the body in `CreateThread(function() ... cb(x) end)`.

### Client

```lua
local pd = HMRP.Functions.GetPlayerData()
local result = HMRP.Functions.AwaitCallback('my:cb', 'arg1')   -- blocking (needs import.lua)
HMRP.Functions.TriggerCallback('my:cb', function(result) end, 'arg1')
HMRP.Functions.Notify('Hi', 'info')
exports['hmrp-core']:HasJob('sasp', 0, true)          -- job, minGrade, requireDuty
exports['hmrp-core']:HasJob({ sasp = 0, sams = 1 })
exports['hmrp-core']:IsLoggedIn()
exports['hmrp-core']:IsDead()
```

### Events

| Side | Event | Args |
|---|---|---|
| server | `hmrp:server:playerLoaded` | Player |
| server | `hmrp:server:playerUnloaded` | source, citizenid |
| server | `hmrp:server:moneyChanged` | source, account, amount, action, balance, reason |
| server | `hmrp:server:jobChanged` | source, job, oldJob |
| server | `hmrp:server:dutyChanged` | source, onDuty |
| server | `hmrp:server:playerDied` / `playerRevived` | source |
| server | `hmrp:server:characterCreated` / `characterDeleted` | source, citizenid |
| client | `hmrp:client:playerLoaded` | PlayerData |
| client | `hmrp:client:onLogout` | |
| client | `hmrp:client:onPlayerDataUpdate` | PlayerData |
| client | `hmrp:client:jobChanged` | job, oldJob |
| client | `hmrp:client:moneyChanged` | account, amount, action, balance |
| client | `hmrp:client:onDeath` / `onRevive` | |
| client | `hmrp-inventory:client:updated` | inventory payload |

State bags (readable everywhere): `Player(src).state.citizenid`, `.job` (`{ name, grade, type, onDuty }`), `.isDead`, `.handsUp`.

### Inventory (server)

`inv` is a player server id **or** an inventory id such as `'stash:police_evidence'` or `'trunk:ABC123'`.

```lua
local Inv = exports['hmrp-inventory']
Inv:AddItem(inv, 'water', 2, metadata, slot)    -- true | false, reason ('too_heavy','no_space',...)
Inv:RemoveItem(inv, 'water', 1, metadata, slot)
Inv:GetItemCount(inv, 'water')
Inv:HasItem(inv, 'lockpick', 1)
Inv:CanCarryItem(inv, 'water', 5)
Inv:GetSlot(inv, slot)  /  Inv:SetMetadata(inv, slot, metadata)
Inv:ClearInventory(inv, { 'id_card' })            -- keep list
Inv:GetInventoryItems(inv)
Inv:RegisterUsableItem('lockpick', function(source, itemName, item) end)
Inv:RegisterStash('gang_stash', 'Gang Stash', 50, 200000, vector3(...), { ballas = 0 }, false)
Inv:OpenInventory(source, 'stash', 'gang_stash')  -- also 'shop', 'trunk', 'player', 'drop'
Inv:DropItemAt(source, 'water', 1)
```

Items with `consume = {...}` in `items.lua` work without any code. Weapons equip and holster from the inventory, and ammo is stored on the weapon's metadata. Use an ammo item to reload.

### Inventory (client)
`exports['hmrp-inventory']:HasItem('lockpick')`, `HasItem({ lockpick = 1, screwdriver = 1 })`, `GetItemCount(name)`, `GetPlayerItems()`, `OpenInventory(type, data)`, `CloseInventory()`, `IsOpen()`

### Banking

- **Checking** is the character's hmrp-core `bank` balance, so paychecks, shops and every script that uses `AddMoney('bank', ...)` keep working.
- **Savings and shared accounts** have numbers like `AC12345678`. Transfers accept a citizen ID (that person's checking account) or an account number.
- **Cards:** order one at a bank, then use it at any ATM with the PIN. Whoever holds the card and knows the PIN can withdraw from the owner's account. After 3 wrong PINs the card locks. Ordering a replacement cancels the old card.
- **Mobile banking:** the phone's Bank app shows the checking balance and recent activity, sends transfers and pays invoices. Savings, shared and society accounts still need a branch. Turn it off with `Config.Mobile.enabled` in hmrp-banking.
- **Invoices:** job invoices go to the society account, and the employee who sent it gets a commission. Personal invoices go to the sender's checking account.

Server exports are **async** and take a callback, because they query the database. Account ids are a citizen ID, `society:<job>` or `AC########`.

```lua
local Bank = exports['hmrp-banking']
Bank:GetAccount('AC12345678', function(acc) end)             -- { id, type, label, balance, owner }
Bank:AddAccountMoney('society:sasp', 500, 'Fine', function(ok) end)
Bank:RemoveAccountMoney(citizenid, 100, 'Parking ticket', function(ok) end)
Bank:TransferBetweenAccounts('society:mechanic', citizenid, 250, 'Bonus', function(ok, err) end)
Bank:CreateInvoice(citizenid, 500, 'Speeding', 'sasp', nil, function(ok, idOrErr) end)
-- 7th argument: the sender's citizen ID, so a job invoice pays them commission
Bank:CreateInvoice(citizenid, 500, 'Brake job', 'cruisincraftsman', 'Sam Wrench', cb, senderCitizenid)
-- event: AddEventHandler('hmrp-banking:server:invoicePaid', function(id, payerCid, society, amount) end)
```

Client: `exports['hmrp-banking']:OpenBank()` (only works at a branch), `OpenATM()`, `OpenInvoices()`

### Appearance

```lua
-- server
exports['hmrp-appearance']:OpenFreeEditor(source)             -- full creator, no charge
exports['hmrp-appearance']:GetSkin(citizenid, function(skin) end)
-- client
exports['hmrp-appearance']:OpenWardrobe()                     -- outfits menu (e.g. from a house or job locker)
exports['hmrp-appearance']:GetSkin()                          -- current saved skin table
exports['hmrp-appearance']:ApplySkin(skin)                    -- apply to the player (not saved); ApplySkin(ped, skin) for any ped
exports['hmrp-appearance']:ReloadSkin()                       -- re-apply the saved skin (e.g. after a job uniform)
exports['hmrp-appearance']:IsEditorOpen()
```

### Phone

```lua
-- server
exports['hmrp-phone']:SendMessage('Fleeca Bank', '5551234567', 'Your card is ready')   -- text from a name or number
exports['hmrp-phone']:SendServiceAlert('sasp', { title = 'Store robbery', message = '24/7 on Grove St', coords = vector3(x, y, z) })
exports['hmrp-phone']:IsInCall(source)
-- client
exports['hmrp-phone']:OpenPhone()
exports['hmrp-phone']:ClosePhone()
exports['hmrp-phone']:IsOpen()
exports['hmrp-phone']:IsInCall()
exports['hmrp-phone']:Notify('Garage', 'Your car is ready')                         -- in-phone banner
```

**Voice in calls** uses pma-voice, which the recipe installs and `server.cfg` starts. Players on a call hear each other anywhere on the map. Without pma-voice, calls still connect and ring but have no audio. Any voice resource with `addPlayerToCall` / `removePlayerFromCall` exports works; set `Config.Calls.voiceResource`.

The radio talk key is set to Caps Lock in `server.cfg` (`voice_defaultRadio CAPITAL`), because pma-voice's default, Left ALT, is the target-eye key.

The phone number is the character's number (`hmrp_characters.phone`). The phone item is only needed to open the phone, so a stolen phone doesn't carry the owner's messages.

### Radio

Channels 1–10 are job-locked by default (1–5 State Police (SASP), 6–8 EMS, 9–10 joint), and the player must be on duty. The checks are registered with pma-voice itself, so a modded client can't join a locked channel by calling pma-voice directly. Players are dropped from the channel when they lose the radio item, go off duty or change job. Presets, volume and mic clicks are saved on the player's PC.

```lua
-- server
exports['hmrp-radio']:SetChannel(source, 101.5)   -- 0 removes them from the radio
exports['hmrp-radio']:GetChannel(source)
-- client
exports['hmrp-radio']:Open()
exports['hmrp-radio']:IsOn()
exports['hmrp-radio']:GetChannel()
```

### HUD

- **Fuel:** the HUD reads `Entity(vehicle).state.fuel`, which hmrp-fuel keeps up to date (ox_fuel uses the same state, and LegacyFuel's export is also supported).
- **Mileage:** the driver's game measures distance and reports it to the server every 10 seconds. The server caps each report at a realistic speed and stores the total per number plate. A vehicle seen for the first time gets a random starting reading (`Config.Mileage.startMin` / `startMax`; set both to 0 for new cars). Everyone in the vehicle sees the same odometer.
- **Engine:** shows engine health as a percentage. The gauge turns orange and the ENGINE light flashes at 40% or below.
- When `hmrp-hud` is stopped, the basic HUD in hmrp-core comes back automatically.

```lua
-- server
exports['hmrp-hud']:GetMileage(plate, function(km) end)
exports['hmrp-hud']:SetMileage(plate, km)
-- client
exports['hmrp-hud']:IsVisible()
exports['hmrp-hud']:SetVisible(false)    -- e.g. for cutscenes
exports['hmrp-hud']:IsBelted()
```

### Postals

- The postal codes, the map image and the district labels are generated from GTA V's road network by `tools/postal-map` (see its README to regenerate them, for example with different spacing).
- Distances on the HUD and the map follow `Config.Units`.
- `hmrp-postalmap` puts the same postals on the pause menu map and the minimap. Its textures are built by `tools/postal-map` too, so after regenerating the postals rebuild them as well, or the pause map shows the old codes.

```lua
-- client
exports['hmrp-postals']:GetPostal()                    -- '245', 120.5  (code, metres) where you stand
exports['hmrp-postals']:GetNearestPostal(coords)       -- code, metres
exports['hmrp-postals']:SetPostalWaypoint('245')       -- true / false
-- server (dispatch, 911, MDT)
exports['hmrp-postals']:GetPostal(source)              -- a player's nearest postal
exports['hmrp-postals']:GetNearestPostal(coords)
exports['hmrp-postals']:GetPostalCoords('245')         -- vector3 or nil
```

### Dispatch

- Alert types, codes, priorities, blips, who receives them and cooldowns are in `hmrp-dispatch/shared/config.lua` (`Config.Alerts`). Store, bank, jewelry, ATM and house robberies, drug sales, drug labs, explosions, fires, overdoses, medical emergencies, reckless driving and suspicious persons are already set up for future scripts.
- Automatic detection, its chances, witnesses, quiet zones (gun ranges) and the job types that are never reported (on-duty police) are in `Config.Detect`, `Config.RequireWitness`, `Config.QuietZones` and `Config.ExemptJobTypes`.
- A detected crime is only reported if a local is close enough to see or hear it. Police and EMS see the alert only while on duty.
- Who gets what: State Police (`sasp`) get police calls, SAMS (`sams`) get medical calls (person down, injured, overdose, medical emergency), both get calls that need both (911, crashes, fires, explosions, officer down, panic). A person down who was shot, stabbed, beaten, run over or caught in an explosion goes to both. `Config.Police`, `Config.EMS` and `Config.Emergency` set this.
- Medical calls detected automatically: a player going down (with the cause: gunshot, stab wound, assault, hit by a vehicle, collision, fall, drowning, burns, explosion) and serious vehicle collisions (`Config.Detect.persondown`, `Config.Detect.vehiclecrash`).
- Phone Services requests to State Police and EMS arrive as dispatch calls (`Config.DispatchServices` in hmrp-phone). Without a shared location, the call is placed roughly with a search radius. The caller is told when the first unit responds.

```lua
-- client (the player doing the crime): describes them automatically
exports['hmrp-dispatch']:Alert('storerobbery', {
    message = 'Silent alarm at 24/7 Innocence Blvd',
    coords = vector3(25.7, -1347.3, 29.5),   -- optional, within 150 m (default: where the player is)
    fields = { { label = 'Store', value = '24/7 #4' } },
    witness = false,                          -- true: only if a local sees it
})
exports['hmrp-dispatch']:GetSuspect()         -- { gender, description = {...}, weapon, vehicle = { model, color, plate, class }, street, direction }

-- server: any alert type (also ones clients may not send)
exports['hmrp-dispatch']:CreateAlert({
    type = 'bankrobbery', source = src,       -- or coords = vector3(...) without a suspect
    message = 'Vault alarm', suspect = true, witness = false,
    -- optional: code, title, priority (1-3), blip = { sprite, colour, scale, radius, time }, jobs = { 'sasp' }, jobTypes = { 'leo' }, fields
})
exports['hmrp-dispatch']:GetAlerts()          -- recent alerts (for an MDT)
AddEventHandler('hmrp-dispatch:server:alertCreated', function(alert) end)
```

A new kind of alert only needs an entry in `Config.Alerts` (`client = true` if a client script sends it).

### Fuel

Fuel is 0–100 (% of the tank) and lives in `Entity(vehicle).state.fuel`, so every player sees the same level. The driver's game uses it up: more at high RPM, nothing with the engine off, and nothing for bicycles. At 0 the engine cuts out. A vehicle driven for the first time starts with 25–80%.

```lua
-- server (vehicle entity)
exports['hmrp-fuel']:GetFuel(vehicle)
exports['hmrp-fuel']:SetFuel(vehicle, 100)
-- client (same names as LegacyFuel, so most scripts work unchanged)
exports['hmrp-fuel']:GetFuel(vehicle)
exports['hmrp-fuel']:SetFuel(vehicle, 100)
```

To give spawned vehicles a full tank (e.g. from a garage or job script), call `SetFuel` after spawning.

### Dealership

Bought vehicles go into `hmrp_player_vehicles` (citizenid, plate, model, props JSON with colours, state, garage, fuel, engine, body, price). hmrp-garage stores and takes out vehicles from this table. Spawned owned vehicles carry `Entity(vehicle).state.owner = citizenid`.

```lua
-- server
exports['hmrp-dealership']:GetVehicles(citizenid, function(rows) end)
local plate = exports['hmrp-dealership']:GeneratePlate()             -- unused 8-character plate
local plate = exports['hmrp-dealership']:GiveVehicle(citizenid, 'sultan', 0)   -- saves it, does not spawn it
```

To add a vehicle for sale, add a line to `shared/vehicles.lua`. Add-on vehicles work too, as long as the model is streamed on the server.

**Check the positions in-game.** The salesperson, preview, delivery and test drive spots in `shared/config.lua` are set for the Pillbox Hill showroom but have not been checked on a live server. Stand on each spot and use `/coords` to correct them.

### Garage

A vehicle is always in one of three states: `garaged` (with the garage id), `out` (in the world), or `impound`. A vehicle marked `out` that isn't in the world any more (left out at a server restart, deleted, or despawned) goes to the impound the next time its owner looks for it. Storing a vehicle saves its mods, colours, extras, fuel, engine and body health; taking it out puts them back.

The phone app talks to the garage server, so it appears only while hmrp-garage is running (`Config.Garage` in hmrp-phone's config turns it off). Valet delivery picks a road spot 25–70 m from the player, charges on drop-off, and refunds if the vehicle can't be spawned. A vehicle somebody is sitting in can't be delivered.

```lua
-- server
exports['hmrp-garage']:GetVehicles(citizenid, function(list) end)     -- plate, label, state, location, fuel, engine, body
exports['hmrp-garage']:FindVehicle(plate)                             -- entity in the world, or nil
exports['hmrp-garage']:SetVehicleState(plate, 'impound')              -- or ('garaged', 'legion') / 'out'
-- client
local props = exports['hmrp-garage']:GetVehicleProperties(vehicle)
exports['hmrp-garage']:SetVehicleProperties(vehicle, props)
```

**Check the positions in-game** the same way as the dealership: the garage attendants, parking areas, bays and the impound lot are set for well-known car parks but haven't been checked on a live server.

Boats are stored at the marinas (La Puerta, Paleto Cove) and helicopters and planes at the hangars (LSIA, Sandy Shores Airfield); each garage's `kind` says what it takes. A lost boat or aircraft isn't towed to the impound lot: it is recovered at any marina or hangar for the impound fee. The phone valet only delivers cars, but it can still locate boats and aircraft. They refuel at the fuel docks in `hmrp-fuel/shared/config.lua`: stop there, stay in the seat and press `E`.

### Vehicle keys

A key is the `vehiclekey` item with metadata `{ plate = '42KTR381', vehicle = 'Karin Sultan' }`. Having keys means holding that item, or having temporary keys (kept by the server, cleared when you log out). Bicycles and hotwired vehicles don't need keys.

When keys change hands automatically:

| Event | Keys |
| --- | --- |
| Buy a vehicle at the dealership, or `/givecar` | Key item given |
| Test drive | Temporary keys, taken back when it ends |
| Take a vehicle out of a garage or the impound | Key item given (unless you already have one) |
| Store a vehicle in a garage | Every key for that plate is taken from the player storing it |
| Valet delivery from the phone | Key item given when it's dropped off |
| Pull an NPC out of their car | Temporary keys |

If your pockets are full, you get temporary keys instead and are told to make room. Copies you've given to someone else stay with them when you park.

```lua
-- server
exports['hmrp-vehiclekeys']:GiveKeys(source, plate, 'Karin Sultan')  -- key item
exports['hmrp-vehiclekeys']:RemoveKeys(source, plate)                -- all key items + temporary keys for the plate
exports['hmrp-vehiclekeys']:HasKeys(source, plate)
exports['hmrp-vehiclekeys']:GiveTempKeys(source, plate)              -- e.g. job vehicles
exports['hmrp-vehiclekeys']:RemoveTempKeys(source, plate)
exports['hmrp-vehiclekeys']:SetLocked(vehicle, true)
-- client
exports['hmrp-vehiclekeys']:HasKeys(vehicleOrPlate)
```

### Mechanic

Each vehicle has a condition per part (0–100), saved per plate in `hmrp_vehicle_condition`. Engine and body use the game's own health. Worn parts change how the car drives:

| Part | Below about 50% |
| --- | --- |
| Brakes | Longer stopping distance |
| Tyres | Less grip, and a chance of a blowout when very worn |
| Axle | The car pulls to one side |
| Radiator | The engine overheats and loses health |
| Fuel tank | Leaks fuel |
| Transmission | Slips and loses power |
| Clutch | Weak pulling away |

Mechanic grades: 0 Apprentice, 1 Mechanic (performance parts, ordering, advanced kit), 2 Senior Mechanic, 3 Owner (staff management). Parts are bought on the shop computer with the society account and delivered to your pockets. Customising a car charges the shop for parts (`Config.PartsCost`, 35% of the price), and the mechanic can invoice the driver for the full price (they get the banking commission).

```lua
-- server
exports['hmrp-mechanic']:GetCondition(vehicle)          -- { radiator = 87.5, brakes = 40, ... }
exports['hmrp-mechanic']:SetPart(vehicle, 'brakes', 100)
exports['hmrp-mechanic']:Diagnose(vehicle)              -- { plate, parts = { {key, label, value, item, count}, ... }, mileage, fuel, owned }
AddEventHandler('hmrp-mechanic:server:repaired', function(src, plate, part) end)
AddEventHandler('hmrp-mechanic:server:customised', function(src, plate, cart, price) end)
-- client: extra handling changes that stack with wear (multipliers per handling field)
exports['hmrp-mechanic']:SetHandlingLayer(vehicle, 'myscript', { fBrakeForce = 1.2 })
```

Part 2 adds:

```lua
-- server
exports['hmrp-mechanic']:GetTuning(vehicle)                -- { swap, tune = {...}, stance = {...}, nitrous, nitro }
exports['hmrp-mechanic']:SetTuning(vehicle, data, nitro)    -- saved per plate for owned vehicles
exports['hmrp-mechanic']:AddHistory(plate, 'custom', 'Washed and waxed', 150)
exports['hmrp-mechanic']:GetShop('bennys')                 -- { label, coords }
-- client
exports['hmrp-mechanic']:OpenLaptop(vehicle)
exports['hmrp-mechanic']:DynoSheet(vehicle)                -- { hp, hpRpm, tq, tqRpm, redline, points }
```

State bags: `Entity(veh).state.tuning` (swap, tune, stance, nitrous), `state.nitro` (bottle 0–100, read by hmrp-hud), `state.nitroOn`, `state.lifted`. hmrp-garage has a new vehicle state, `workshop` (booked in at a mechanic: no valet, shown as *At the mechanic* in the phone), and a `SpawnStored(plate, coords, cb)` export. Dyno figures are an estimate from handling, upgrades and the tune, not the game's real numbers. Engine swap sounds use the sound of a game vehicle, set by `audio` in the config.

Set `Config.Logs.webhook` to a Discord webhook to log engine swaps, nitrous, work orders, impounds and admin changes.

Chameleon paints need game build 2944 or newer (the recipe sets `sv_enforceGameBuild 3095`). Some vehicle models don't show them.

### Crafting (server)

```lua
local level, xp = exports['hmrp-crafting']:GetCraftingLevel(source)
exports['hmrp-crafting']:AddCraftingXP(source, 50)
local ok, why = exports['hmrp-crafting']:CanCraft(source, 'repairkit', 2)
AddEventHandler('hmrp-crafting:server:crafted', function(src, recipeId, benchType) end)
AddEventHandler('hmrp-crafting:server:levelUp', function(src, level) end)
```

Client: `exports['hmrp-crafting']:IsCrafting()`. To add a recipe, add an entry to `shared/recipes.lua`; any item in `hmrp-inventory/shared/items.lua` can be an output or a material. Recipes that name an unknown item are skipped with a warning in the server console.

### ID cards and licenses (server)

```lua
exports['hmrp-idcard']:HasLicense(source, 'pilot_license')     -- true if valid (not expired or revoked); also takes a citizen ID
exports['hmrp-idcard']:GetLicenses(source)                     -- { driver_license = { number, status, expires }, ... }
exports['hmrp-idcard']:IssueLicense(source, 'hunting_license', 'Park Ranger', function(ok, numberOrReason) end)
exports['hmrp-idcard']:RevokeLicense(source, 'weapon_license', function(ok) end)
```

`HasLicense` and `GetLicenses` answer straight away for characters who are online. A card's details are in its item metadata; the `hmrp_licenses` table is the record behind it, so a revoked or expired card still shows, with a stamp across it. A card's photo is its real owner, taken live from their character, if they are the one showing it or are standing nearby; otherwise it shows a blank outline. To add a license, add an item to `hmrp-inventory/shared/items.lua` and an entry with the same name to `Config.Licenses`.

### Door locks (server)

```lua
exports['hmrp-doorlock']:SetDoorState('mrpd_front', true)      -- lock (false unlocks)
exports['hmrp-doorlock']:GetDoorState('mrpd_front')            -- true when locked
exports['hmrp-doorlock']:HasDoorAccess(source, 'mrpd_cells')
-- add a door from your own script (same fields as Config.Doors; not saved, removed when your resource stops)
exports['hmrp-doorlock']:AddDoor({ id = 'house_12', label = 'House 12', citizenids = { 'ABC12345' },
    doors = { { model = `v_ilev_fh_frontdoor`, coords = vec3(7.52, 539.53, 176.18) } } })
exports['hmrp-doorlock']:RemoveDoor('house_12')
AddEventHandler('hmrp-doorlock:server:stateChanged', function(id, locked, src) end)   -- src is nil for automatic changes
```

Client: `exports['hmrp-doorlock']:GetClosestDoor(5.0)`, `GetDoor(id)`, `CanOpenDoor(id)`, `UseDoor(id, locked)` (asks the server, which checks access).

### UI (hmrp-ui)

Add `shared_script '@hmrp-ui/import.lua'` to your fxmanifest and use the global `UI`. The functions that wait for the player (`Progress`, `Alert`, `Input`, `SkillCheck`) pause your own thread until they finish, so call them from a thread or event handler. `HMRP.Functions.Notify` already goes through hmrp-ui.

```lua
-- notifications (client), and from the server with UI.Notify(source, ...)
UI.Notify('Saved', 'success')
UI.Notify({ title = 'Bank', description = 'You paid $50', type = 'info', icon = 'fas fa-building-columns', duration = 6000 })

-- progress bar / circle: true if it finished, false if cancelled
if UI.Progress({
    label = 'Drinking water', duration = 4000, canCancel = true, icon = 'fas fa-bottle-water',
    anim = { dict = 'mp_player_intdrink', clip = 'loop_bottle' },
    prop = { model = 'prop_ld_flow_bottle', bone = 18905, pos = vec3(0.12, 0.008, 0.03), rot = vec3(240.0, -60.0, 0.0) },
    disable = { move = false, car = true, combat = true },
}) then print('done') end
UI.ProgressCircle({ label = 'Searching', duration = 3000 })

-- radial menu
UI.RegisterRadial({ id = 'sasp', title = 'Police', items = {
    { id = 'cuff', label = 'Cuff', icon = 'fas fa-handcuffs', onSelect = function() end },
} })
UI.AddRadialItem({ id = 'sasp', label = 'Police', icon = 'fas fa-shield-halved', menu = 'sasp',
    canShow = function() return HMRP.Functions.GetPlayerData().job.name == 'sasp' end })

-- context menu
UI.RegisterContext({ id = 'shop', title = 'Shop', options = {
    { title = 'Water', description = '$5', icon = 'fas fa-bottle-water', onSelect = function() end, metadata = { { label = 'Weight', value = '0.5 kg' } } },
    { title = 'More', icon = 'fas fa-list', menu = 'shop_more' },
} })
UI.ShowContext('shop')

-- dialogs
if UI.Alert({ header = 'Sell vehicle?', content = 'You get **$18,500**', cancel = true }) == 'confirm' then end
local v = UI.Input('Invoice', {
    { type = 'input', label = 'Reason', required = true },
    { type = 'number', label = 'Amount', min = 1, required = true },
    { type = 'select', label = 'Pay from', options = { { value = 'cash', label = 'Cash' }, { value = 'bank', label = 'Bank' } } },
    { type = 'checkbox', label = 'Send a receipt' },
})  -- v = { 'Brake job', 1200, 'bank', true } or nil
-- row types: input, number, textarea, select, multi-select, checkbox, slider, color, date, time

-- text UI and skill checks
UI.ShowTextUI('Open the shop', { key = 'E', icon = 'fas fa-store' })
UI.HideTextUI()
local ok = UI.SkillCheck({ 'easy', 'medium', 'hard' }, { 'e', 'w' })
```

Without the import you can call the exports directly: `exports['hmrp-ui']:Notify(...)`, `ShowTextUI`, `AddRadialItem`, `RegisterContext`, `ShowContext`, and, for the waiting ones, `StartProgress(data, cb)`, `Alert(data, cb)`, `Input(heading, rows, options, cb)`, `SkillCheck(difficulty, keys, cb)`.

Icons are [Font Awesome 6](https://fontawesome.com/icons) classes, loaded from a CDN by the players' game.

### Target (client)

```lua
local option = {
    name = 'unique_name',
    label = 'Do the thing',
    icon = 'fas fa-hand',             -- Font Awesome 6 class
    distance = 2.0,
    job = { sasp = 0 },             -- or 'sasp'
    items = 'lockpick',               -- or { lockpick = 1 }
    canInteract = function(entity, distance, coords, name) return true end,
    onSelect = function(data) end,    -- data = { entity, coords, distance, zone, name, netId }
    -- or: event = 'client:event', serverEvent = 'server:event', command = 'cmd'
}
exports['hmrp-target']:AddGlobalPed({ option })      -- AddGlobalVehicle / AddGlobalObject / AddGlobalPlayer
exports['hmrp-target']:AddModel({ `prop_atm_01` }, { option })
exports['hmrp-target']:AddEntity(netId, { option })   -- networked entity
exports['hmrp-target']:AddLocalEntity(handle, { option })
local id = exports['hmrp-target']:AddSphereZone({ name = 'x', coords = vec3(...), radius = 1.5, options = { option } })
local id = exports['hmrp-target']:AddBoxZone({ name = 'y', coords = vec3(...), size = vec3(2, 2, 2), rotation = 45.0, options = { option } })
exports['hmrp-target']:RemoveZone(id or 'name')
exports['hmrp-target']:RemoveGlobalPed('unique_name')  -- and RemoveModel / RemoveEntity / RemoveLocalEntity
exports['hmrp-target']:DisableTargeting(true)
```

When a resource stops, every option it registered is removed automatically.

---

## 5. Database

| Table | Contents |
|---|---|
| `hmrp_users` | One row per Rockstar license (`max_characters` can be raised per user) |
| `hmrp_characters` | Characters, accounts (JSON), job, position, metadata, inventory |
| `hmrp_transactions` | Every money change (turn off with `Config.LogTransactions`) |
| `hmrp_inventories` | Stashes, trunks and gloveboxes (empty ones are deleted) |
| `hmrp_society_accounts` | Job (society) bank balances |
| `hmrp_bank_accounts` / `_members` / `_account_transactions` | Savings and shared accounts, their members, and history |
| `hmrp_bank_cards` | One debit card per character (bcrypt-hashed PIN) |
| `hmrp_bank_invoices` | Invoices and their status |
| `hmrp_appearance` | One saved look (JSON) per character |
| `hmrp_phone_contacts` | Contacts per character |
| `hmrp_phone_messages` | Text messages between numbers (each side can delete its copy) |
| `hmrp_phone_calls` | Call history |
| `hmrp_phone_posts` | Pulse feed posts |
| `hmrp_phone_settings` | Phone settings per character |
| `hmrp_vehicle_mileage` | Odometer reading per number plate (km) |
| `hmrp_player_vehicles` | Owned vehicles (from the dealership or `/givecar`): saved properties, fuel, damage, and whether each is garaged, out or impounded |
| `hmrp_outfits` | Saved outfits (clothes and props only) |
| `hmrp_vehicle_condition` | Wear of each vehicle part, per plate (JSON) |
| `hmrp_vehicle_tuning` | Engine swap, tune, stance and nitrous per plate (JSON) |
| `hmrp_mechanic_workorders` | Vehicles booked in at mechanic shops |
| `hmrp_crafting_benches` | Portable workbenches players have set up (owner and position). Crafting XP is saved in each character's metadata |
| `hmrp_licenses` | Every ID card and license issued: holder, number, rank and department for SAMS/SASP, issue and expiry dates, who issued it, revoked or not |
| `hmrp_doors` | Doors made in game with `/doorlock`, and whether each is locked |
| `hmrp_mechanic_history` | Service history per plate (repairs, upgrades, swaps, tunes, work orders, tows) |

The banking tables are also created automatically when `hmrp-banking` starts, so existing servers only need to add `ensure hmrp-banking`. The same goes for the appearance tables and `ensure hmrp-appearance`, and for the phone tables and `ensure hmrp-phone`, and for the mileage table and `ensure hmrp-hud`, and for the doors table and `ensure hmrp-doorlock`, and for the benches table and `ensure hmrp-crafting`, and for the licenses table and `ensure hmrp-idcard`.
