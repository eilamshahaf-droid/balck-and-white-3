# Godministration: Game Design Document

The repo's copy of the Designer's page (https://claude.ai/artifact/3SbaznH5KKjxk2jop61iBf), which is the source: owned by the Game Designer thread, with Eilam as Creative Director. Synced on 2026-12-23.

**Two economies.** On 2026-12-23 Eilam moved the game to the economy of his own document, and sections 1 to 11 describe that one. It is first built as a separate trial of the first ten minutes, on its own branch. Until Eilam has played it and says yes, `main` and `alpha` keep the previous economy, which section 14, "The rules as built", describes. Don't bring this file's economy into `main` before that.

Working title (formerly Spin Cycle). PC, Godot 4, toy-like 3D with tilt-shift. The god's hand is a white cloth glove and is the whole interface.

A comedy about a god nobody asked for, up against a city run by paperwork. Win a district block by block, either by taking its offices over or by building homes so good that the blocks around them come over by themselves.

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

The forms the god is missing are the paperwork the player makes, and the office buildings are where they are kept. The Secretary used to work in City Hall, so he knows the building code and its habits.

### How the story moves

The story advances through the way you play, in two voices and no letters. On the **control** way, every office building you take lets you choose one of three divine decrees. The decrees change how the city looks, and through them the player watches the god turn selfish: for the first one, say, statues of the god on the street corners, a gold stamp on every shop sign, or queue lines painted on the pavements. On the **freedom** way the player sees the story through the Secretary's reactions to what the city is becoming as it grows freer: people repainting their doors, a street party, a cafe that opens without a permit, each with a dry line.

The ending is chosen by the way the district is actually won: free if at least four blocks are still free at the end, control otherwise. A player who leaned one way and won the other way hears the Secretary point out the contradiction.

### Control

You take the offices over yourself. It is fast and focused, with little spreading out, an allegory for the few who dictate the rule. In the end you hold City Hall, and you grant only the Secretary's own request: a god gone more selfish, and the game laughs at you. In play: the Fixer opens a block's office building, Reps take it, the block's buildings sign over, and fear rooms hold residents in place.

### Freedom

People come over because they choose to. The time goes into the buildings: homes people envy, the utilities they need, shops that pay for it all. Whole blocks join by themselves and stay free. In the end the Secretary's request is granted for everyone: nobody needs a permit for anything, and the whole city goes on holiday.

### What the two ways are made of

Both ways are paid for from the same pocket, upkeep, so they pull against each other. Homes and their utilities eat the money and paperwork that Reps and the Fixer need, and the other way round. Both ways need the same first buildings, so a player can start before choosing, switch later, and win with a mixture.

**Impressiveness** is what your homes are worth in the eyes of the neighbours. It is the freedom way's force: it brings closed blocks over from outside. The control way does not need it.

**Fear** is what lets a player house demanding residents without serving them. Fear rooms keep a home's workers when its needs are not met, but its impressiveness is still halved. So fear holds workers for the conqueror and gives the builder nothing, and the places it takes are not homes.

### The opposition

**City Hall** answers work with inspectors who demand paperwork, and answers every miracle with a form and a fine. **Residents** who cling to what is familiar are slow to come round. The game laughs at the system, never at the people stuck in it. There is no rival cult and no police.

## 3. The district

A district is a set of blocks, and every block ends up either taken or free.

The Slums, the first district, have 8 blocks; the last district has 12. A block has 5 to 7 buildings, and very few have up to 10. In each block one building is the **office building**, which belongs to the city's representative and controls the block. You start with one open block of your own, and your **headquarters** is its office building.

| State of a block | How it gets there | What you get | Counts toward |
| --- | --- | --- | --- |
| Closed | The start, for every block but yours | Nothing. Its office sends inspectors | Neither way |
| Taken | The Fixer opens its office building and Reps take it | A second office, and access to every building in the block | Control |
| Free | Your impressiveness convinces it, building by building | An ally: no upkeep, no planning, no inspectors | Freedom |
| Free, then converted | You take buildings in a free block, without a fight | Access to its buildings | Neither way, but it is still settled |

### Winning

The Slums need seven blocks settled, taken or free in any mixture. When six are, the last one gives up by itself, so nobody has to mop up. The free ending needs at least four blocks still free at the end; anything else is the control ending, so nobody frees the city and then swallows it.

### Taking a block

1. **Train**: A Secret Office trains the Fixer and a Rep Center trains two Reps.
2. **Open it**: The Fixer goes to an office building that borders one of your blocks or a free one. His actions fill its bar, with exposure as the limit.
3. **Take it**: Two Reps at the open door take the building in 75 seconds. One Rep alone needs twice as long.
4. **Sign the rest over**: The ordinary buildings of the block come over one at a time, the nearest first, or the one the player points at. It takes 3 seconds for each place in its grid, 75 seconds for a 5 by 5 building, and a Rep at the door halves that.

Reps move on when a building is yours. An office you have taken stands and holds its block even if nothing is built there, so a conqueror who doesn't build is not punished. Building a little still pays, because every Rep Center and Secret Office needs homes, a mail room and an office behind it to carry its upkeep.

### Freeing a block

You choose one closed block that borders one of yours or a free one, and the impressiveness of all your homes, your **pull**, works on that block alone. Every 40 points bring one of its buildings over, the nearest first; a block of seven asks for 280, about fourteen small apartments. A home counts once its residents have moved in. A building takes 50 seconds to join, and up to twice as fast as the pull grows to twice what the whole block asks. While an inspector is inspecting one of your buildings nobody joins. When the last one joins, the office shuts down.

Each block you free raises the price of the next by 15 points a building, because people come to expect more. So lv.1 homes win the first blocks and better homes win the last ones. A block you take by force doesn't raise it, so a player who mixes the two ways is not punished. Buildings that joined stay, whatever happens later. If your homes close, the next buildings wait until your pull is back.

### When the two ways meet

If the Fixer opens a block that is partly free, its free buildings become ordinary again and sign over like the rest. If you convert a free block its buildings sign over one at a time, with no Fixer, and its office building comes last and becomes a second office. The block then counts toward neither ending.

### The special building

Three of the eight blocks have an empty plot. If such a block becomes free, you can build one thing there, and only there: a special building of three modules. A module costs $400 and needs 60 people from its block. It is also your only say over free people: you give them no orders, but you choose what they build together. If the block is taken instead, the plot becomes a City Hall car park. If a free block is converted later, its special building closes.

| Module | Bonus |
| --- | --- |
| Tool Library | Rooms cost 30% less |
| Night School | A building joins you in 45 seconds, not 50 |
| Notice Board | Adds 100 points to your pull |
| Waiting Room | Inspectors sit here first, so each one inspects you for half as long. Opens in the Workers district |

Each kind stands once in a building, and a second of the same kind in the district gives half.

## 4. Rooms and residents

Each building of yours is a grid you fill with rooms, like a doll's house. This is where the game is played.

A double click on a building of yours moves the camera to its front, blurs the city and opens it as a cutaway. The grid is the building's own bays and floors; a bigger building holds more and takes longer to win. In the Slums an ordinary building is 4 or 5 bays wide and 4 or 5 floors high, and an office building is 5 by 5. Every floor has one staircase place that nothing fits over. Rooms are shapes, and they get harder to fit as they get better. They are never turned: each way round is its own room.

### Residents

A building comes with 2 lv.0 residents in each place. They only count; they do nothing. A room replaces the residents of the places it takes, a room taken out brings them back, and a new floor brings its own. Homes bring residents of lv.1 to lv.4, who fill a new home within a minute and work in the other rooms.

- **Everyone works in the building he lives in.** A room with workers missing gives less in proportion.
- **A higher resident can do a lower job,** never the other way round. The game places them by itself: utilities first, then the room that earns most.
- **Unmet needs** halve a home's residents and its impressiveness, once however many are missing, and never below one resident. From lv.2 up they also work one level lower, so a fine shop can't run on one unhappy neighbour (provisional since 2026-12-23, awaiting Eilam).
- **The player sees what is missing.** In the planner a home says which room it wants, and a shop or an office shows how many workers it has out of how many. In the city a small paper flag stands on a building with something missing, and the tag under the hand says what.

### What goes where

| Building | Homes | Utilities | Fear | Shops | Offices | Training | Storage |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Headquarters | Yes | Yes | Yes | No | Yes | Yes | Paperwork |
| Taken office building | Yes | Yes | Yes | No | Yes | Yes | Paperwork |
| Ordinary building | Yes | Yes | Yes | Yes | No | No | Money |

So paperwork comes from offices and money comes from shops, always in different buildings. Shops must touch the ground. Offices can't.

### Homes

| Home | Shape | Cost | Houses | Impressive | Upkeep a second | Needs |
| --- | --- | --- | --- | --- | --- | --- |
| Small apartment lv.1 | `##` | $100 | 2 lv.1 | 20 | none | Mail room |
| Row apartment lv.1 | `###` | $180 | 4 lv.1 | 20 | none | Mail room |
| Normal apartment lv.2 | `# / #` | $300 | 2 lv.2 | 45 | $0.1 | + Laundry |
| Cozy apartment lv.2 | `## / .#` | $450 | 3 lv.2 | 70 | $0.3 | + Laundry |
| Fancy apartment lv.3 | `## / ##` | $650 | 2 lv.3 | 150 | $0.7 | + Gym, elevator |
| Penthouse lv.4 | `### / ..#` | $1,200 | 2 lv.4 | 350 | $2.5, 1.5 PW | + Spa |

PW is paperwork. A home on the top floor with its needs met is 10% more impressive. A lv.3 or lv.4 home that touches a lv.1 home or a shop is 10% less.

### Shops and offices

| Room | Shape | Cost | Workers | Gives a second | Upkeep a second |
| --- | --- | --- | --- | --- | --- |
| Corner shop lv.1 | `#` | $150 | 2 lv.1 | $1 | none |
| Barber shop lv.1 | `##` | $180 | 4 lv.1 | $1.8 * | none |
| Stationery shop lv.2 | `###` | $400 | 4 lv.1, 2 lv.2 | $3.5 | none |
| Clothing shop lv.2 | `.# / ##` | $450 | 4 lv.1, 3 lv.2 | $4.2 | none |
| Homegoods shop lv.3 | `..# / ###` | $450, 70 PW | 4 lv.1, 2 lv.2, 1 lv.3 | $9.5 * | none |
| Electronics shop lv.4 | `#. / ## / .#` | $800, 100 PW | 4 lv.2, 3 lv.3, 1 lv.4 | $14 * | none |
| Small office lv.1 | `# / #` | $150, 50 PW | 2 lv.1 | 2 PW | $0.5 |
| Medium office lv.2 | `## / #.` | $300, 120 PW | 2 lv.1, 2 lv.2 | 4 PW | $1.2 |
| Big office lv.3 | `## / #. / #.` | $550, 200 PW | 2 lv.2, 2 lv.3 | 10 PW | $2.5 |
| Top office lv.4 | `.# / ## / #.` | $1,000, 350 PW | 2 lv.2, 2 lv.3, 2 lv.4 | 15 PW | $5 |

\* In use since 2026-12-23. Eilam's document has $1.4, $6 and $8.2.

### Utilities

| Room | Shape | Cost | Upkeep a second | Workers | Extra |
| --- | --- | --- | --- | --- | --- |
| Mail room lv.1 | `#` | $70, 10 PW | $0.2 | none | Every home needs one in the building |
| Laundry room lv.2 | `# / #` | $150, 25 PW | $0.5 | 1 lv.1 | none |
| Gym lv.3 | `##` | $260, 45 PW | $1.2, 1 PW | 2 lv.1 | A home that touches it is 2% more impressive |
| Spa lv.4 | `# / # / #` | $500, 100 PW | $2, 2 PW | 2 lv.1, 1 lv.2 | 5% for all homes, less 0.5% for each further home, down to 1% |
| Elevator | `#` | $80, 20 PW | $0.1 | none | Replaces a staircase; lv.3 and lv.4 homes need it on their floor |

### Training and storage

| Room | Shape | Cost | Upkeep a second | Gives |
| --- | --- | --- | --- | --- |
| Rep Center | `#. / ##` | $300 | $0.4, 0.5 PW | 2 Reps |
| Secret Office | `### / .#.` | $800 | $0.8, 1 PW | 1 Fixer; one in each office building |
| Storage | `.# / .# / ##` or `### / #..` or `## / .# / .#` | $500 | $0.5, 0.3 PW | Holds $500 more beside a shop, or 150 PW more beside an office |

Training costs nothing more and takes 30 seconds, because the room's upkeep pays for the unit. If the room closes or is lost, its Reps or Fixer go too. A shop or an office has room for one storage beside it.

### Fear rooms

| Room | Shape | Cost | Upkeep a second | Points |
| --- | --- | --- | --- | --- |
| Guard Room lv.1 | `#` | $180 | $0.3 | 1 |
| Camera Room lv.2 | `# / #` | $320, 40 PW | $0.6, 0.5 PW | 2 |
| Security Office lv.4 | `## / ##` | $600, 100 PW | $1.2, 1 PW | 4 |

A home whose needs are unmet keeps all its residents, at their own level, if its building has as many fear points as the home's level. Its impressiveness is still halved. An inspector takes 10% less for each point in the building he visits, and never less than half. A home that touches a fear room is 10% less impressive.

### Money and upkeep

No room in the headquarters earns money, but for the start the building pays **$1.50 a second** and its own rooms cost no money upkeep. It is the Secretary's unused holiday pay. When the first block is taken or free City Hall notices, gives two minutes' notice, and stops both. The first small office costs no paperwork, so nobody is left without a way to make any.

With no storage the player holds up to $1,000 and 200 paperwork. When upkeep can't be paid, rooms that cost the missing resource close one by one: training, fear and storage first, then offices, then homes with upkeep, and utilities last, so one bad minute doesn't empty a building. A closed room stays closed until the player opens it again, so the game never spends the last money behind the player's back. A room taken out pays back half its price, and all of it within 30 seconds of being placed. A new floor costs $150 and 20 paperwork, and half as much again for each further floor in that building.

### Outside decorations

In the same view the player can turn to the building's front and drag small things under its windows, where they lock into place: a flower box ($15, 1% more impressive), an air conditioner ($20, 1% more from its shops) or a camera ($25, an inspector takes 1% less), each up to 10% in one building.

### Furnishing

Furnishing is a sandbox: a purposeless, enjoyable corner for players who want to invest in how their buildings look, and it affects nothing in play. Furniture snaps to half-metre squares and turns a quarter at a time; chairs, stools and rugs take no space, so a chair fits under a table; pictures and clocks slide along the back wall only. The main pieces show what the room is.

## 5. Exposure, inspectors and the Fixer

The one brake on the player, and the one way into a closed block by force.

The Fixer's actions and taking an office building raise **exposure**, which fades. Signing over and freeing are quiet. **Inspectors** are City Hall clerks who come from closed blocks on a timer, the first after five minutes and then every two, and exposure decides how many come at once, from one to four. Each walks to one of your buildings and takes 45 paperwork plus 3 for every building you hold. He inspects for 45 seconds, paid or not. If you are short he takes what there is and leaves; he does not come back for the rest (provisional since 2026-12-22, awaiting Eilam). The hand can lift and throw an inspector; he gets up and walks again, and gives up after two and a half minutes. Fear rooms make his visits cheaper, and **Bury the File** at the headquarters spends paperwork to lower exposure, a little dearer each time. A settled block sends no more inspectors.

### City Hall appeals

From the third settled block on, each time the player settles one, City Hall tries to get something back. A clerk with a suitcase leaves the nearest closed office and needs about two minutes. In a block you took he goes for the office building, in a block you freed for one building at its edge, and a red ribbon shows which. Carry him off to buy time, pay 100 paperwork at the door, or put a Rep there. In a free block enough pull does it too: the residents send him away themselves.

If nobody answers, a taken block stops counting until the Fixer opens its office again, from a bar that starts half full, and the rooms wait inside. A free block loses that one building, and it can join again. In the first district he leaves the headquarters alone. Later he can go for it, and another office building you hold becomes the headquarters.

### The Fixer

The Fixer is trained in a Secret Office. The hand sets him down at the office building of a closed block, and his actions appear beside the glove. Every action costs money, paperwork and exposure and fills part of the building's bar. Above 70% exposure he cannot act at all, so the player has to let things calm down or deal with the consequences.

This is a small game of balance: small actions that raise little and must be done more often, with breaks to let exposure fade, or intensive ones that leave consequences to deal with. A quiet action costs 20 paperwork and $20, adds 3% exposure and fills 15% of the bar; a loud one costs 60 paperwork and $60, adds 12% and fills 45%. Each takes 30 seconds. A loud action sends an inspector to him, and if there is no paperwork for the inspector the Fixer is sent back and the bar loses 30%. A fear room anywhere of yours covers for him: a fifth less exposure from his actions, and 15% of the bar lost in place of 30%. A bar he leaves slowly empties.

Each office building has its own set of actions with their own jokes: at the landlord's office the Fixer forges a lease, at the post office he loses a form. Once the bar is full the building is open and Reps can take it. Then it is an office like your headquarters: it makes paperwork, trains Reps and a Fixer of its own, and sends no more inspectors.

### What the hand does

| The player | What happens |
| --- | --- |
| Double-clicks a building they hold | The camera moves to its front and opens the planner |
| Holds the button on a building in an open block | “Sign it over”: it goes to the front of the line |
| Holds the button on the office of a closed block | “Win this block over”: the pull works on this block |
| Sets the Fixer down at that office | The Fixer's actions appear beside the glove |
| Sets a Rep down at a door | The bar there fills twice as fast |
| Lifts an inspector | He is carried off or thrown |

A ring on the ground shows the state of each block. A closed one has none; around the block being won there is blank tape, and a part of it turns to colour with every building that joins; a taken block has straight gold tape and a free one crooked strips in many colours. A block that is joining you is a petition to City Hall, which the neighbours sign one by one. The tag under the hand shows two numbers: your pull, and what the next building asks for.

## 6. Divine powers

Faith: the slowest resource, and the one that asks the most of the people in a building. It comes after the economy above works, and is not part of the first trial.

Miracles are paid for in **faith**, a third resource beside paperwork and money. Faith comes only from a **Shrine**, a room with a demanding shape that must sit in a building with enough residents living in it, has an upkeep, and produces more slowly than anything else. So the god's powers are tied to the buildings and people the player has planned, and there is no separate stock to wait for.

The Shrine sits in the **first building the player takes**, which makes faith the learning curve of the opening. A building with an altar can hold no shop and no office, so the player needs a separate building for those.

Divine powers help the player cheat a little. They act on hostile forces, chiefly inspectors, and on the physical world. They never move the bureaucracy: a power never takes a building, wins a block or fills the bar. City Hall answers every use with a form and a $150 fine, which gives money that sits at its ceiling a use.

The hand and the powers divide the work. The hand carries an inspector away for seconds, and it should feel like Sisyphus: each throw makes him get up sooner, so a player who only uses the hand is always busy. A power buys minutes: it is what the player reaches for to give themselves some time. The first five:

- **A yawn** sends the inspectors in range to sleep for a minute.
- **Every phone rings at once** and the inspectors of a block stop to answer for 45 seconds.
- **A smell of fresh bread** makes the residents of a block work a fifth harder for two minutes.
- **A rain of frogs** turns inspectors on foot back for a minute.
- **A block party** doubles a block's money for a minute and a half.

## 7. The city, in seven stages

One city, seven districts, each a stage, each harder than the last by its numbers and its rooms, never by new rules.

| District | Who and what | Blocks | Best rooms | First ask |
| --- | --- | --- | --- | --- |
| Slums | Where the Committee starts. Cheap to win, poor in everything but time | 8 | Lv.2 | 40 |
| Workers | Factory and shift workers with just enough to lose | 8 | Lv.2 | 50 |
| Students | A university quarter. Curious, broke and hard to keep | 9 | Lv.3 | 80 |
| Gentrification | Old tenants and new money share one street | 10 | Lv.3 | 110 |
| Tourism and nightlife | Crowds that never sleep and never stay | 10 | Lv.3 | 140 |
| Financial | Towers of money and sceptics | 11 | Lv.4 | 180 |
| Old civic | City Hall. Win it and the city is yours | 12 | Lv.4 | 220 |

Pacing is slow on purpose: minutes and hours, never seconds, and nothing pauses by itself (Space is the player's own pause). For now the work is the Slums alone, and the first target is ten good opening minutes, not a full stage. In every district the better rooms open as blocks are settled. “First ask” is the pull that brings over one building of the first block.

## 8. The faces in the street

Eight kinds of resident give each district its look. They are faces, not mechanics: they have no needs and no traits of their own.

### Who lives where

|  | Slums | Workers | Students | Gentrification | Nightlife | Financial | Old civic |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Homeless | Yes |  |  |  |  |  |  |
| Blue collar | Yes | Yes |  |  |  |  |  |
| Student |  |  | Yes | Yes |  |  |  |
| Bohemian |  |  |  | Yes | Yes |  |  |
| Pink collar |  |  |  |  | Yes | Yes |  |
| Clubber |  |  |  |  | Yes |  |  |
| Pensioner |  |  |  |  |  | Yes | Yes |
| White collar |  |  |  |  |  | Yes | Yes |

The Slums hold only homeless and blue collar people. Each later district brings new people and drops others.

## 9. Later

Decided, and waiting until the first ten minutes are good.

- **More places for furnishing.** Small items on marked spots of a table or a shelf, and later pieces that hang from the ceiling. Decoration only, like the rest.
- **The player's own walls.** Walls that divide a building along its grid lines, for looks only.
- **Dictating one plan** to similar buildings.
- **Stamp and tear**: the hand's two verbs, your own rules in place of City Hall's, or no rules.
- **Missions** that give special coins, optional bonuses that push the player's style: operations (the Fixer opens a set of offices without being noticed) and dilemmas (an extreme believer to restrain, channel or fling away with a dry remark).

## 10. The first ten minutes

One new thing at a time, never two. The next-step card shows one real step at a time.

After the opening scene (five panels, the first run only, skippable) the player has $700, 100 paperwork and an empty headquarters of 5 by 5.

| Minute | What the player does | What it teaches |
| --- | --- | --- |
| 0 | Mail room, small apartment and small office in the headquarters | Homes need a mail room, offices need workers |
| 1 | The first building next door signs over | Blocks are taken building by building |
| 1 to 4 | Mail room, row apartment and two corner shops there | Paperwork comes from offices, money from shops |
| 3 | Points at a neighbour block, and its first building joins | Homes win people over |
| 4 to 8 | Fills the next buildings with homes and shops | Each building has its own workers |
| 5 | The first inspector arrives, and the hand throws him | The hand is yours to use |
| 8 to 10 | Saves for a Rep Center and a Secret Office, or builds more homes | The two ways part here |
| 12 to 20 | The first block is free, or the first office is taken. The holiday pay stops | Each way pays off |

Only lv.1 rooms are open at first. Lv.2 opens when the first block is taken or free, so the laundry puzzle arrives as a reward.

### The first trial

These minutes are first built as a separate game, and the live one changes only after Eilam has played it. The map is the player's own block with six ordinary buildings from 4 by 4 to 5 by 5, and three closed blocks around it. In it: the headquarters' income, residents, all lv.1 homes, shops and offices, the mail room, the Rep Center, the Secret Office, taking and freeing a block, and inspectors. Not in it: rooms above lv.1, fear rooms, storage, the special building, outside decorations, losing buildings and the ending. It reaches its goal when the first block is taken or free, and the player can go on.

## 11. Starting numbers

Every number is provisional and lives in the game's data files, so it can change without touching code. A simulation finds the starting values, and Eilam's own play decides the balance. The numbers of the rooms are in their tables above.

- **$700 / 100** money and paperwork at the start
- **$1.50** a second from the headquarters, until two minutes after the first settled block
- **$1,000 / 200** money and paperwork ceiling with no storage
- **75 s** to sign over a 5 by 5 building, half with a Rep at the door
- **40 + 15** points of pull for a building in a closed block, plus 15 for each block freed
- **20 / 60** paperwork for a quiet / loud Fixer action, 30 seconds each
- **45 + 3** paperwork an inspector takes, plus three for each building held
- **0** time limits on a stage

The two ways should take about the same time (in the simulation 30 to 40 minutes for a district, with no hesitation), and no player should wait more than two minutes with nothing useful to do. The first district is the shortest and teaches the game; later districts grow toward three to four hours.

## 12. Parked for later districts

These tables were part of the old design. The current game does not use them, but later districts may bring back traits and needs. The tables of traits, assets and believer needs per resident kind are on the Designer's page.

## 13. Left out

Decided against, and gone from the design: landmarks, murals and the Vandalist, awareness, heat, police and arrests, complaints, condemnation and the bulldozer, seats and debt, needs and traits per person, street conversion, abandoned buildings, the upgrade wheel, good and evil meter, three worlds, end-of-world backstory, the creature, lifting trees, plague and bedbugs, conversion by miracle, a rival cult, managers who stay in buildings, the influence radius, prices that climb with every room, the loan, winning by a share of the people.

## 14. The rules as built (the Programmer's)

What Pre-Alpha 0.42.5 does. Numbers live in `data/*.tres`.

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
