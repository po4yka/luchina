# Earthquake check of a room

The check gives a list of things to look at and fix in one room before an earthquake. It is a list for inspection. It gives no score and no result for the room. The screen says that the list does not show that a room, a place in it or the building is safe.

Open it from "Get ready", from the steps about furniture in the guide "Prepare for an earthquake", or from the editor of a saved room in the home plan. The guide itself stays public. The rooms are in the encrypted plan, so the check asks the user to unlock it. The urgent guides do not have the link.

## Two ways to fill the list

| Room | Source of the items |
| --- | --- |
| A room from a scan | The [rules](../Luchina/Data/QuakeRules.swift) read the furniture, doors, openings and windows of the [shared room model](../Luchina/Data/Rooms.swift). The user can add what the scan missed. |
| A room without a scan | The user turns on the lines that are true for the room. This works on each iPhone. |

On an iPhone with LiDAR, "Scan a room" opens the shared scanner and adds the rooms to the home plan.

Both ways use the same subjects. Pictures and mirrors, things on shelves, lamps and hanging plants, the water heater and the strength of the wall are always in the list, because a scan does not find them.

Each item is "To do", "Done" or "Not applicable". The user can add up to 50 items. A mark of a scanned item belongs to the furniture in that scan. A new scan has new furniture, so its items start as "To do". If the user turns an answer off, its mark goes too.

## Rules for a scanned room

The app calculates on the floor plan, in metres. No source that we read gives a distance for homes. The sources also disagree about a height. Thus these limits are the app's own way to select things to look at. They are not safety limits, and the screen says so.

| Rule | Limit of the app |
| --- | --- |
| Tall furniture | Storage furniture with its top 1.2 m or more above the floor. This includes a cupboard that hangs on the wall. A fridge is always in the list, and it counts as tall from the same height. |
| Television | Each television, at any height. |
| Bed or seat near a window | The gap on the floor plan is 1 m or less. The rule does not use the height of the window. |
| Bed or seat that furniture could fall on | The furniture covers its own height in front and behind, and 0.5 m at its sides. The scan does not say which side is the front. |
| Furniture that could fall across a door | The same area touches a door or an opening. |

An item outside these limits is not safe because of that. The scan can also miss furniture or give a wrong size.

If the rules select nothing, the screen says so and still shows the limits.

## Claims and sources

Checked on 2026-12-31. The text is in our own words.

| Advice in the app | Source and section |
| --- | --- |
| Fix tall furniture to a stud or another solid part of the wall. It can tip over. | USGS, [Putting Down Roots in Earthquake Country](https://pubs.usgs.gov/gip/2005/15/), step 1, furniture. FEMA, [E-74](https://www.fema.gov/sites/default/files/2020-07/fema_earthquakes_reducing-the-risks-of-nonstructural-earthquake-damage-a-practical-guide-fema-e-74.pdf), 6.5.2.1 |
| Fix the fridge with a strap for appliances. Follow its manual. | USGS, the same guide, kitchen. Manual: Tokyo Fire Department, [handbook on furniture](https://www.tfd.metro.tokyo.lg.jp/content/000010472.pdf) |
| Fix the television, and also its stand. | Ready.gov, [Earthquakes](https://www.ready.gov/earthquakes), Protect Your Home. Stand: Tokyo Fire Department, the same handbook |
| Move beds away from windows. | Ministry of Emergency Situations of Kyrgyzstan, [advice for the home](https://www.mchs.gov.kg/ru/news/grazhdanam-rekomenduetsya-imet-trevozhnyi-chemodanchik/) |
| Look at seats near a window. | No source for seats. The app applies the advice for beds and says so on the screen. |
| Keep tall furniture away from beds and seats. | USGS, the same guide, step 1. Beds: Ministry of Emergency Situations of Kyrgyzstan, the same page |
| Keep the way out clear of furniture that can fall. If you cannot move it, fix it. | FEMA E-74, 6.5.2.1. FEMA, [P-530](https://www.fema.gov/sites/default/files/2020-08/fema_earthquakes_fema-p-530-earthquake-safety-at-home-march-2020.pdf), Low Cost Tasks. Ministry of Emergency Situations of Kyrgyzstan, the same page |
| Take heavy pictures and mirrors down from above beds and seats. | US CDC, [Preparing for Earthquakes](https://www.cdc.gov/earthquakes/safety/index.html), Secure hazards in your home |
| Hang other pictures on closed hooks in a solid part of the wall. | FEMA P-530. USGS, the same guide |
| Move heavy and breakable things to low shelves. | Ready.gov, the same page |
| Fit latches on cupboard doors. | US CDC, the same section |
| Look at heavy lamps and hanging plants. Use light pots. | FEMA P-530. Light pots: US CDC, the same section |
| Fix the water heater with metal straps. | USGS, the same guide |
| Leave work on gas pipes to a qualified specialist. | FEMA P-530 recommends a licensed plumber for flexible connections. The app uses a general term, because the trade differs between countries. |
| Plasterboard alone does not hold heavy furniture. | FEMA E-74, 6.5.2.1. USGS, the same guide |
| Ask a specialist if you are not sure. Ask the owner first if you rent. | Tokyo Fire Department, the same handbook. Owner: New Zealand, [Make your home safer](https://getready.govt.nz/prepared/household/make-your-home-safer) |

Tokyo Fire Department says that no standard height or weight exists. FEMA E-74 asks about bookshelves from 5 feet (about 1.5 m). The app starts at 1.2 m to show more furniture.

These checks used models. They are not a professional review. No structural engineer checked the rules.

## Data

A scanned room has an optional `quake` field. Rooms without a scan are in the optional `quakeRooms` field of the plan. Both came with version 8 of the plan. Older plans open without them. The plan saves only the answers, the marks and the user's items. The app calculates the found items again each time.

## Open checks

- A scan on a physical iPhone Pro: the kinds, sizes and positions that RoomPlan gives for real furniture.
- The marks after a second scan of the same room.
- VoiceOver on a physical iPhone.
