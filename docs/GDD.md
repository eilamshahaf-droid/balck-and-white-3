# Godministration: Game Design Document

The repo's copy of the Designer's page (https://claude.ai/artifact/3SbaznH5KKjxk2jop61iBf), which is the source: owned by the Game Designer thread, with Eilam as Creative Director. Synced from the page's v46 on 2026-12-22. The last section, "The rules as built", is the Programmer's and says what the game does today (Pre-Alpha 0.39.0); where the two differ in a number, the build is the newer one.

Working title (formerly Spin Cycle). PC, Godot 4, toy-like 3D with tilt-shift. The god's hand is a white cloth glove and is the whole interface.

A comedy about a god nobody asked for, up against a city run by paperwork. Win a district one building at a time, either by taking its offices over or by winning its people over.

---

## 1. The pitch

You play a god nobody asked for, in a city run by paperwork. It starts when a City Hall clerk, refused his holiday for half a year, quits in a rage and asks the god to destroy City Hall. The god answers in the only language left: a letter saying the necessary forms are missing, and that to produce them he must do as the god says. That clerk becomes the Secretary of the god's tiny Committee, and narrates everything in deadpan meeting minutes.

It is a comedy, and it is meant to feel considered, not like a fast takeover of everything. The player has time to put into each building and the people in it. There is no good or evil, and there is no cult taking over: the god stands for resistance to bureaucracy.

**The hand is the whole interface.** It lifts only Reps, the Fixer, inspectors and street props. It never converts anyone and never builds anything itself.

### The interface and the look

The interface is **the god's desk**: stationery on the model builder's table, coming out of the glove. The numbers sit on a strip of tape, the next step on an index card held by a peg, the actions on kraft tags at the glove's fingertip, and exposure on its own red dial. The title screen is a City Hall form, Form 1-A. The look of the city belongs to the art bible, docs/ART.md. This is a PC game; the browser only carries test builds.

## 2. The story and two ways to resist

Every district can be won in two ways, and the way you play shows in the ending.

### The opening scene

The game opens on a short scene, in the narrator's deadpan voice.

> **Narrator:** In the whole universe there is one thing that even God has no answer to...
>
> *The camera drops through the clouds and zooms in on City Hall.*
>
> **The Secretary, from inside City Hall, shouting:** I asked for holiday days half a year ago! I won't work like this. I quit!
>
> *Music. He storms home. At home he opens the closet: inside is an altar in the shape of a hand.*
>
> **The Secretary:** God, I need a holiday. Destroy City Hall so I can finally go on mine.
>
> *Light streams from the altar. A letter is found in the statue's hand, and the Secretary takes it.*
>
> **The Secretary, reading:** After considering your request, the necessary forms are missing. To produce them you will have to do as I say before we can approve the request.
>
> **Narrator:** Bureaucracy. Even God cannot defeat it.

The forms the god is missing are the paperwork the player makes, and the key buildings are where they are kept. The Secretary used to work in City Hall, so he knows the building code and its habits.

### How the story moves

The story advances through the way you play, in two voices and no letters. On the **control** way, every key building you take lets you choose one of three divine decrees. The decrees change how the city looks, and through them the player watches the god turn selfish: for the first key building, say, statues of the god on the street corners, a gold stamp on every shop sign, or queue lines painted on the pavements. On the **freedom** way the player sees the story through the Secretary's reactions to what the city is becoming as it grows freer: people repainting their doors, a street party, a cafe that opens without a permit, each with a dry line.

The ending is chosen by the way the district is actually won. A player who leaned one way and won the other way hears the Secretary point out the contradiction.

### Control

You take the offices over yourself. It is fast and focused, with little spreading out, an allegory for the few who dictate the rule. In the end you hold City Hall, and you grant only the Secretary's own request: a god gone more selfish, and the game laughs at you. In play: the Fixer opens key buildings, Reps are sent from door to door, and fear rooms hold residents in place.

### Freedom

People follow you because they choose to. It needs a real majority and it is slower, and the time goes into the buildings and the people: Managers who stay, homes people like, shops that earn. In the end the Secretary's request is granted for everyone: nobody needs a permit for anything, and the whole city goes on holiday.

### What the two ways are made of

Both ways are paid for from the same pocket, upkeep, so they pull against each other. Winning the people means running homes and utilities, and the upkeep of those utilities eats the paperwork and money that the key buildings' special talents need. Chasing key buildings leaves little for the people. A player who focuses on the majority can use fewer talents and takes fewer key buildings, and the other way round.

Two dials decide how you grow. **Impression** is a requirement, not a bonus: what the buildings around a door make its residents think of you. An ordinary building asks for a certain impression before a Rep can take it, and every building you take raises what the rest ask for, so each step is a little harder than the last. Impression comes from your buildings nearby and from the rooms in them that serve people: homes, shops and utilities. It shows only while the hand is over a building.

**Fear** is power. Fear rooms (the Guard Room first) help the player cope with the consequences of the Fixer's actions and make him more efficient. Outside decorations help protect against the problems the city sends, and the player pays for that instead of for impression. Space is the price: the bays given to fear rooms are not homes, so they cost residents, and the player chooses between rooms that add power and rooms that add impression. Fear that is not kept up, because upkeep is unpaid, stops working.

Key buildings ask for no impression. The Fixer's way in is the control way and skips the requirement; the freedom way has to climb it.

That is how a demanding luxury building can be taken over without meeting its needs: plan enough fear to keep its people at bay, and spend the time on the win condition. The control way leans on fear. The freedom way leans on impression and welfare, and takes a real majority.

### The opposition

**City Hall** answers work with inspectors who demand paperwork, and answers every miracle with a form and a fine. **Residents** who cling to what is familiar are slow to come round. The game laughs at the system, never at the people stuck in it. There is no rival cult and no police.

## 3. The first district: the Slums

One district of 97 buildings in nine large blocks, plus the core. The only stage for now.

The player starts with the main **Office** at the edge of the Slums. Buildings are taken one at a time, within the reach of the ones you hold. A block of eight to thirteen buildings has one **key building**, nine in all, except the Office's own block. When all the ordinary buildings of a block are yours the block is complete: followers come to it faster, its upkeep is half, and inspectors do not audit it.

### People

Followers are a number per building, in one pool. A building has room by its rooms, starts half full when taken and fills by itself, and no building is ever empty. People work only where they live, so a shop or an office needs homes in the same building. **Clerks** at desks make **paperwork**; **sellers** in shops make **money**, and each further seller in a shop brings less and is paid the same, so only those worth their pay are taken on. A follower with no role is only counted.

### Reps

A **Rep** is trained at the Office from one follower for 30 paperwork. Only Reps work on buildings, two at a time, one more per Training Room. A Rep at a door fills the building's bar and stays on as its **Manager**, so every building costs a Rep. The bar fills by the building's size and the Reps at the door, twice as fast under the hand. Sending a Rep with a click is the main way; setting him down at the door by hand is the faster one. Inside a block, the neighbours of your buildings fill slowly by themselves and then only need a Rep.

People in the field cost paperwork all the time: a Rep 0.1 a second, a Manager 0.025, the Fixer 0.2. A clerk makes 0.25, and at most twelve clerks count. When the paperwork reaches 0, every ten seconds one Rep who is not a Manager goes back to being a plain follower, and then the Fixer. Nothing else is lost.

### Reach and impression

A Rep works only within your **reach**, which grows slowly with your followers and has no limit: 1 building away at first, 2 at 60 followers, 3 at 240, 4 at 540. That is one more reason to build homes. A key building must border one of yours before a Rep can take it, but the Fixer can go to any of them.

A building's **impression** counts every building of yours within that reach as 1, plus 1 for each home, 2 for each shop and 5 for each Laundry Room in it. It changes only when something is built or taken, never with time. The next ordinary building asks for 3, plus 0.3 for each ordinary building you hold past the second.

### Winning

The district is won with 80% of its key buildings (control), or 30% of them together with 60% of the district's people (freedom). The district's people are your followers plus the residents of every building not yours, so real growth means more buildings.

## 4. Rooms: the vertical plan

Each building of yours is a grid you can plan, like a dollhouse.

A building is a grid of bays and floors. An empty place is a plain flat for one follower, so planning can be ignored. Rooms are shapes fitted in for money and sometimes paperwork. They are never turned: each orientation is its own kind of room with its own furniture. There are twenty kinds, six of them orientations of older ones: a Tall Family Flat, a Tall Laundry Room, a Tall Shop, a mirrored Desk Room, a flipped Training Room and a Wide Archive. A room is only its content; it cannot be stretched or reshaped, and every room has one level.

Every floor has one stairs place that nothing fits over; the stairs climb two floors and then change column. Some rooms must touch another (an Archive a Desk Room; a Vault and a Stock Room a shop), and a room leaned on cannot be taken out. More floors, by decree, add rows. The Office has six. Until the first building is taken, a room taken out of the Office pays back all that was paid for it, so the first plan can be corrected (provisional since 2026-12-22, awaiting Eilam); after that only a part comes back.

### Prices and upkeep

A Shop costs $150. Each room already bought in a building makes the next one there a quarter dearer; the Training Room, the Archive and the Vault keep their price, and so do the first four rooms bought in the Office. A Family Flat houses five and a Row Flat nine, the only homes the Slums offer, so the puzzle is in the offices.

Paperwork and money stop at what the Archives and Vaults hold, 150 and $600 with none. Every building of yours costs $4 a minute in upkeep, scaled by the money you have (nothing at $0, in full from $250), so a poor player can always recover. Some rooms cost money a minute: the Guard Room, the Stock Room and the Laundry Room, the Slums' utility. When it cannot be paid, the dearest room closes until there is money again. A **loan** at the Office turns paperwork into money now, paid back from the takings.

### Furnishing

Furnishing is a sandbox: a purposeless, enjoyable corner for players who want to invest in how their buildings look, and it affects nothing in play. Furniture snaps to half-metre squares and turns a quarter at a time; chairs, stools and rugs take no space, so a chair fits under a table; pictures and clocks slide along the back wall only. The main pieces show what the room is.

## 5. Exposure, inspectors and the Fixer

The one brake on the player, and the one way into a key building.

Reps at work, buildings taken and the Fixer's actions raise **exposure**, which fades. **Inspectors** are City Hall clerks who come on a timer, the first after two and a half minutes and then every two, and exposure decides how many come at once, from one to four. Each walks to one of your buildings and takes 15 paperwork plus 1 for every building you hold. If you are short he takes what there is and leaves; he does not come back for the rest (provisional since 2026-12-22, awaiting Eilam). No building is lost and no Rep is held. The hand can lift and throw an inspector; he gets up and walks again, and gives up after two and a half minutes. Guard Rooms make his visits cheaper, and **Bury the File** at the Office spends paperwork to lower exposure, a little dearer each time.

### Key buildings and special talents

A key building demands that you manage special talents. You break into it, and then you can perform actions with it. The actions need money and paperwork and raise attention to you. Training these talents needs a special Training Room. The Fixer is the first talent, trained at the Office for 80 paperwork, one at a time.

The player plants the Fixer in a building, the way a Rep is set down at a door. A wheel menu then lets the player choose the Fixer's actions. Every action costs exposure and paperwork and gives progress on the conversion side, the key building's bar. Above a certain exposure the Fixer cannot act at all, so the player has to let things calm down or deal with the consequences.

This is a small game of balance. The player can work with small actions that raise little but must be done more often, with short breaks to let exposure fade, or with intensive actions that leave consequences to deal with. Divine powers (faith) can ease the situation or help cope with the consequences. Bury the File at the Office, paid in paperwork, is the other way to calm things down.

Actions on the wheel range from quiet (small progress, little exposure) to loud (big progress, a lot of exposure), so the control and freedom choice happens again at small scale. Once the bar is full the key building is open, and a Rep takes it like any other building. A key building you have taken becomes a new office: it makes much-needed paperwork, trains special talents, brings special upkeeps and special moves for taking more key buildings, and sends no more inspectors.

Each key building has its own set of actions with their own jokes: at the landlord's office the Fixer forges a lease, at the post office he loses a form. A loud action sends an inspector out from another key building, and if there is no paperwork for him the Fixer is sent back and the bar loses 30%. A Guard Room anywhere of yours covers for him: a fifth less exposure from his actions, and 15% of the bar lost in place of 30%. A quiet action costs 20 paperwork and $20, adds 3% exposure and fills 15% of the bar; a loud one costs 60 paperwork and $60, adds 12% and fills 45%. Each action takes 30 seconds, and the 70% exposure gate applies. A key building the Fixer leaves slowly loses its bar, so the player cannot park paperwork in quiet actions far away and stop taking buildings.

## 6. Divine powers

Faith: the slowest resource, and the one that asks the most of the people in a building.

Miracles are paid for in **faith**, a third resource beside paperwork and money. Faith comes only from a **Shrine**, a room with a demanding shape that must sit in a building with enough followers living in it, has an upkeep, and produces more slowly than anything else. So the god's powers are tied to the buildings and people the player has planned, and there is no separate stock to wait for.

The Shrine sits in the **first building the player takes**, which makes faith the learning curve of the opening. A building with an altar can hold no shop and no office, so the player needs a separate building for those.

Divine powers help the player cheat a little. They act on hostile forces, chiefly inspectors, and on the physical world. They never move the bureaucracy: a power never takes a building, fills the bar or cancels a notice. City Hall answers every use with a form and a $150 fine, which gives money that sits at its ceiling a use.

The hand and the powers divide the work. The hand carries an inspector away for seconds, and it should feel like Sisyphus: each throw makes him get up sooner, so a player who only uses the hand is always busy. A power buys minutes: it is what the player reaches for to give themselves some time. The first five:

- **A yawn** sends the inspectors in range to sleep for a minute.
- **Every phone rings at once** and the inspectors of a block stop to answer for 45 seconds.
- **A smell of fresh bread** makes a block's followers work a fifth harder for two minutes.
- **A rain of frogs** turns inspectors on foot back for a minute.
- **A block party** doubles a block's money for a minute and a half.

## 7. The city, in seven stages

One city, seven districts, each a stage, each harder than the last. A later stage is harder by its numbers (residents, buildings, reactions), never by new rules.

1. **Slums**: The cult's home. Cheap to win, poor in everything but time.
2. **Workers**: Factory and shift workers with just enough to lose.
3. **Students**: A university quarter. Curious, broke and hard to keep.
4. **Gentrification**: Old tenants and new money share one street.
5. **Tourism and nightlife**: Crowds that never sleep and never stay.
6. **Financial**: Towers of money and sceptics, guarded by police.
7. **Old civic district**: City Hall. Win it and the city is yours.

Pacing is slow on purpose: minutes and hours, never seconds, and nothing pauses by itself (Space is the player's own pause). For now the work is the Slums alone, and the first target is ten good opening minutes, not a full stage.

## 8. The faces in the street

Eight kinds of resident give each district its look. They are faces, not mechanics: they have no needs and no traits of their own.

### Who lives where

| | Slums | Workers | Students | Gentrification | Nightlife | Financial | Old civic |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Homeless | X | | | | | | |
| Blue collar | X | X | | | | | |
| Student | | | X | X | | | |
| Bohemian | | | | X | X | | |
| Pink collar | | | | | X | X | |
| Clubber | | | | | X | | |
| Pensioner | | | | | | X | X |
| White collar | | | | | | X | X |

The Slums hold only homeless and blue collar people. Each later district brings new people and drops others.

## 9. Decided, not yet built

- **The planner as a doll's house.** A double click on a building of yours opens its rooms as a cutaway doll's house: the camera goes to its front, the background blurs, and the furnished rooms show in the building itself. Room colours by kind: blue homes, red fear, yellow shops, purple offices; the strength of the colour is the level.
- **The block system.** Shapes get harder as blocks get more advanced: basic blocks are 1, 2 or 3 in a row; advanced are L, S, T and 4 in a row; luxury are plus, C, 2 by 3, 3 by 2 with a tail and 4 high. Basic blocks house simple people and give basic income. Advanced ones must sit near some blocks or away from others (an advanced home dislikes a basic home or a utility; a storage room belongs by a shop, an archive by an office), so price, upkeep, space and fit form the difficulty curve. Advanced homes want a level, and an elevator on their floors in place of the stairs; an advanced shop wants an energy block; the most advanced residents want a boiler, a gym and a laundry in the building.
- **Wider buildings.** A bigger, wider building has more blocks but takes longer to convert, which is riskier and trickier. Adding a floor adds a row and costs more money and paperwork each time.
- **The utility rule.** Utility blocks cost money, paperwork or both a minute. When you cannot keep up, the utility is shut and the blocks that depend on it take a hit to income, or their residents lose faith because comfort is unmet, and eventually leave. A shut utility opens again when the income is balanced.
- **Upkeep in full**: utilities that also cost paperwork; dependents who earn less or leave when a utility is closed.
- **Outside decoration**: switchable inside the planner view. Click and drag locks an item under each window (flowers, camera, air conditioner), for tiny, capped bonuses that cost a little money. They help impression or protect the building from hostile forces. Until then, windows stay clean: planters and shutters are kept for this mechanic.
- **Utility rooms that climb.** A utility room gains levels and changes what it is: a laundry at the lowest level, a gym or a spa higher up, and some buildings need more than one utility room.
- **More places for furnishing.** Small items on marked spots of a table or a shelf, and later pieces that hang from the ceiling. Decoration only, like the rest.
- **The player's own walls.** Walls that divide a building along its grid lines, for looks only.
- **Dictating one plan** to similar buildings.
- **Stamp and tear**: the hand's two verbs, your own rules in place of City Hall's, or no rules.
- **Missions** that give special coins, optional bonuses that push the player's style: operations (the Fixer opens a set of buildings without being noticed) and dilemmas (an extreme believer to restrain, channel or fling away with a dry remark).

## 10. The first ten minutes

One new thing at a time, never two. The next-step card shows one real step at a time. Later stages build on the same lesson with more kinds of rooms.

1. **The opening scene**: Five panels tell the scene above. The first run only, and skippable.
2. **The empty Office**: The player starts with an empty Office, $600, 100 paperwork and one free Rep, and builds a Shop, a Desk Room and two Family Flats. That costs exactly $600 and 50 paperwork, and shows that people work where they live.
3. **The first building**: The player sends the Rep, and the bar at the neighbour's door fills, twice as fast under the hand. The first buildings ask for almost no impression, and the number is there whenever the hand is over a building.
4. **The Training Room**: The player saves for it, and learns that Reps are trained and that people in the field cost paperwork.
5. **The inspector**: He comes on his timer and demands paperwork. The hand lifts and throws him, and he comes back: throwing never solves anything for good. This is where the player learns what exposure is. The first time he finds too little paperwork, the card asks for a second Desk Room (provisional since 2026-12-22, awaiting Eilam).
6. **The key building**: The player trains the Fixer for 80 paperwork and uses his wheel, quiet and loud, with exposure nearing the gate. The ten minutes end without a win and with a clear goal: one key building of nine.

Divine powers and the Shrine are not part of the ten minutes; faith is the slowest resource.

## 11. Starting numbers

Every number is provisional and lives in the game's data files, so it can change without touching code. Eilam's own play decides the balance.

- **30** paperwork to train a Rep
- **80** paperwork to train the Fixer
- **20 / 60** paperwork for a quiet / loud Fixer action, 30 seconds each
- **+25%** on the next room's price for each room bought in the building
- **15 + 1** paperwork an inspector takes, plus one for each building held
- **120 s** between inspectors, the first at 150 s
- **150 / $600** paperwork and money ceiling with no Archive or Vault
- **0** time limits on a stage

Paperwork is the short resource: Reps, the Fixer, inspectors and Bury the File all draw on it. Money is short at the start, when every room bought makes the next one dearer. The first district is the shortest and teaches the game; later districts grow toward three to four hours.

## 12. Parked for later districts

These tables were part of the old design. The current game does not use them, but later districts may bring back traits and needs. The tables of traits, assets and believer needs per resident kind are on the Designer's page.

## 13. Left out

Decided against, and gone from the game: landmarks, murals and the Vandalist; awareness, heat, police and arrests; complaints, condemnation and the bulldozer; seats and debt; needs and traits per person; street conversion; abandoned buildings; the upgrade wheel; a good and evil meter; three worlds; the end-of-world backstory; the creature; lifting trees; plague and bedbugs; conversion by miracle; a rival cult.

## 14. The rules as built (the Programmer's)

What Pre-Alpha 0.42.4 does. Numbers live in `data/*.tres`.

- **Map.** One district, the Slums: 97 buildings in nine large blocks (8 to 13 buildings) plus the core. Every block but the Office's own has one key building (nine in all). Buildings are taken one at a time, only within the influence radius of one you hold. A block whose ordinary buildings are all yours is complete: followers come to it faster, its buildings cost half the upkeep, and inspectors don't audit it.
- **The opening.** The opening scene (five panels) shows on the first run only. You start with $600 and 100 paperwork, an empty Office and one free Rep. The mission card follows the first ten minutes: a Shop, a Desk Room and two Family Flats in the Office (its first four rooms bought keep their base price, so this costs exactly $600 and 50 paperwork), send the Rep, take the first building, save up for a Training Room, throw the inspector, train the Fixer, open a key building, then "Key buildings: 1 of 9".
- **Followers are a number per building**, one pool. A building has room by its rooms; taken, it starts half full and fills by itself. No building is ever empty.
- **People work where they live.** Roles fill themselves: clerks at desks (paperwork), sellers in shops (money; each further seller in a shop brings less and is paid the same, so only those worth their pay are taken on). A building puts to work no more than it houses. A follower with no role is only counted.
- **Reps.** Trained at the Office from one follower for 30 paperwork. Two may be out at once, one more per Training Room; a Manager no longer counts. Only Reps work on buildings; the Secretary stays at the Office. Every Rep costs 0.1 paperwork a second, a Manager 0.025, the Fixer 0.2 (a clerk makes 0.25; at most 12 clerks count). With the paperwork at 0, every 10 seconds one Rep who isn't a Manager goes back to being a follower, then the Fixer; nothing else is lost.
- **Influence radius.** Reps work up to 1 + floor(sqrt(followers / 60)) borders from your buildings (2 at 60, 3 at 240, 4 at 540; no cap). Key buildings must border yours.
- **Taking a building.** "Send a Rep" from the wheel, or set a Rep down at its door. The bar fills by the building's size and the Reps at the door, twice as fast under the hand (the god's attention; training too). Inside a block the neighbours of your buildings fill slowly by themselves and then only need a Rep. A lost building keeps 60% of its bar.
- **Impression** (the gate on ordinary buildings). A building's impression: every building of yours within the influence radius counts 1, plus 1 a home, 2 a shop, 5 a Laundry Room in it. The next ordinary building needs 3 + 0.3 x (ordinary buildings held - 2). Short of it, Send a Rep refuses with the numbers and what to fit. It shows only on the card under the hand. Key buildings and the Office skip it.
- **Rooms (the vertical plan).** A double click on a building of yours opens its rooms. A building is a grid of bays and floors. An empty place is a plain flat for one follower, so planning can be ignored. Rooms are shapes fitted in for money and sometimes paperwork, and are never turned: each way round is a kind of its own (0.28.0: Tall Family Flat, Tall Laundry Room, mirrored Desk Room, flipped Training Room, Wide Archive, Tall Shop). Every floor has one stairs place that nothing fits over; the stairs climb two floors and then change column. Some rooms must touch another (an Archive a Desk Room; a Vault and a Stock Room a shop), and a room leaned on can't be taken out. More floors (a decree, paperwork and money) add rows. The Slums offer the basic homes only (Family Flat, Row Flat); the puzzle is in the offices. A room taken out pays back half its money; in the main Office, until the first building is taken, its exact money and paperwork. No refund goes past what the vaults and archives hold. A home brings its first people once in each place. A Training Room can't be taken out while a Rep is using its place. The editor shows the building as a dollhouse with its front off. Twenty kinds in `data/rooms.tres`.
- **Ceilings.** Paperwork and money stop at what the Archives and Vaults hold (150 and $600 with none).
- **Upkeep.** Every building of yours costs $4 a minute (half in a complete block), scaled by the money in hand: nothing at $0, all of it from $250, so a Committee short of money can always save up for a Laundry Room. Some rooms cost money a minute in full (Guard Room, Stock Room, the Laundry Room). When that can't be paid the dearest room closes until there is money again.
- **A loan** at the Office: paperwork for money now, paid back from the takings or at once by the money miracle's banknotes.
- **Exposure and inspectors.** Reps at work, buildings taken and the Fixer's actions raise exposure; it fades. Inspectors come on a timer: the first at 150 s, then every 120 s, 1 + floor(exposure x 3) at once. Each walks from the nearest key building to a building of yours (not the Office; the least secure first) and takes 15 + 1 paperwork per building you hold (a Guard Room divides it). Short of it, he takes what there is and does not come back (`return_seconds` 0 in `data/inspectors.tres`; provisional). No building is lost and no Rep is held. The hand can lift and throw him; he gets up and walks again (shorter each throw), and gives up after two and a half minutes. "Bury the File" at the Office spends paperwork to lower exposure, dearer each time.
- **Key buildings and the Fixer.** A Rep can't take a key building until the Fixer (trained at the Office, 80 paperwork, one at a time) has opened it. Set him down at any key building, or choose Send the Fixer on its wheel. At the door, its wheel offers that building's own three actions with their jokes (`data/fixer.tres`): two quiet (20 paperwork, $20, +3% exposure, 15% of the bar) and one loud (60 paperwork, $60, +12%, 45%), 30 seconds each, faster under the hand. A loud one sends an inspector to his door from another key building: with no paperwork for him, the Fixer goes back to the Office and the bar loses 30%. From 70% exposure he starts nothing. While he is elsewhere a bar falls back 2% a minute. A Guard Room in any building of yours covers for him: 20% less exposure from his actions, 15% of the bar lost instead of 30%. A full bar opens the building; a Rep takes it like any other, and yours, it is an office (desks, archive, vault, training room) that sends no more inspectors.
- **Winning the district.** 80% of the key buildings (control), or 30% of them and 60% of the district's people (freedom). The district's people are your followers plus the residents of every building not yours; followers you make room for count in the total too, so real growth means more buildings.
- **Pause** is the player's own (Space); the hand, the wheels and the room editor go on working. Nothing pauses by itself.
- **Saving.** One city, saved by itself every half minute and on leaving; Continue on the title screen goes back to it, New Game asks before replacing it.
- **Names on screen**: Member, Rep (a Manager once in a building), Clerk, the Secretary, the Fixer, the Committee.
- **Pace.** By Eilam's direction his own play is the balance check; the bot (`tests/pace_sim`) is not rerun for each round. Its last full runs (0.22.2, before the economy round) won the Slums in 78 to 86 minutes.

Not built yet from the page: faith and the Shrine (four old miracles still cost paperwork), the five divine powers, special talents beyond the Fixer, fear rooms beyond the Guard Room's two effects, and everything in section 9.
