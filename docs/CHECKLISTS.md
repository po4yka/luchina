# Checklists

This document describes the ready-made checklists, the marks and the storage. The code is in [Checklists.swift](../Luchina/Data/Checklists.swift) and [ChecklistsView.swift](../Luchina/Features/ChecklistsView.swift). The text is in [Checklists.json](../Luchina/Resources/Checklists.json).

## Lists

| List | Kind | Marks |
| --- | --- | --- |
| Leaving home | Do now | On this iPhone, also with a locked plan |
| Power cut | Prepare for a threat | In the plan |
| Storm | Prepare for a threat | In the plan |
| Emergency bag | Pack | In the plan |
| Home safety | Check regularly | In the plan |
| Family communication | Check regularly | In the plan |
| Returning home | Do now | On this iPhone, also with a locked plan |
| Power is back | Do now | On this iPhone, also with a locked plan |
| Earthquake | Prepare for a threat | In the plan |
| Wildfire | Prepare for a threat | In the plan |
| Severe cold | Prepare for a threat | In the plan |
| Car | Pack | In the plan |
| Hike | Pack | In the plan |
| Baby | Pack | In the plan |
| Pet | Pack | In the plan |
| Family drill | Check regularly | In the plan |
| Medical devices without power | Check regularly | In the plan |

There is no list for a first aid kit, because no guide gives its contents. It needs the [medical content review](SPECIFICATION.md#medical-content-review) first.

Open **Now → Checklists**. In the Evacuation mode, **Leaving home** replaces the link to all supplies in the priorities. In the Preparation mode, **Power cut** and **Storm** are the first priorities. With an unlocked plan, the list has a link to the supplies.

## Lists of the user

With an unlocked plan, the user can create up to 50 lists with a name of up to 80 characters. Such a list has only the items of the user. The user can edit, move and remove the items, rename the list and delete it. A check, its interval and the reminder work as in the ready-made lists. A list of the user never shows while the plan is locked.

## Rehearsal and satellite connection

The steps of the [offline rehearsal and the satellite screen](EXPERIENCE.md) use the same rows and the same public file as the lists for now. Their steps depend on the saved map, the iPhone and the countries, so they are in the code and not in `Checklists.json`. The rehearsal needs each step, so its steps have no **Not needed**. The app moves the marks of an earlier version to the file one time. It keeps the old marks if it cannot write the file.

## Paper

**Print or share PDF** makes an A4 document with the note, the groups and a box for each item. [ChecklistPaper.swift](../Luchina/Features/ChecklistPaper.swift) draws it. A ready-made list prints without authentication, with empty boxes. The marks and the items of the user get on the paper only after the user selects them. The user can select each language that the list has. After a lock, the app closes a preview with private text.

## Rules

- Each item has no mark, or it is done or not needed. The app shows how many items are left. It never tells the user that the household is ready.
- A mark does not change the supplies or the plan. A value of the plan, such as the number of contacts in another region, shows next to the item and does not set the mark.
- The user can save the date of a check when each item has a mark. The marks stay until the user clears them. The date and the items of the user stay after that.
- The user can add items of up to 200 characters to each list. They are always in the plan.
- A list for an urgent situation starts with the reason not to use it. Do not make a checklist from a guide in which a mark delays the action, such as CPR.
- The note of a list for an urgent situation or a threat is red. The first guide of its `basis` opens from the note.

## Next check

The user selects the time between two checks for each list that has a date. Without a selection, a list uses the interval of the supplies. The time starts from the saved date, not from a mark. The next check is due at 09:00 on that day. If the saved date is in the future, the clock was wrong and the check is due.

The [reminder](../Luchina/Features/ReviewView.swift) for dates of supplies and documents also uses the nearest check. Thus one notification covers all of them, and it has no name of a list. iOS gets only the nearest date. The app sets the next one after the user unlocks the plan, because the dates are in the plan. The user turns it on in **Review and reminders**, and that screen shows each list that is due. Now and the readiness check show the number of these lists.

## Shopping list

**Add to the shopping list** adds the things of each item without a mark, one of each. A name in each language counts. It does not add a thing with the same name and group from the shopping list or the supplies. The supplies calculate water, food and power, so the lists do not add them. A purchase does not set a mark.

## Storage

The encrypted plan has the marks, the dates and the items of the user. A plan with the optional field `checklists` uses version 10. A plan without it keeps version 8, or version 9 with the private book, so an older app can still open it. The decoder rejects checklists in an older version, and version 10 without checklists. A plan with an interval of a checklist uses version 11, because a version 10 reader would remove the interval. A plan with a list of the user uses version 12, because an older reader would remove the name. A backup contains the checklists. The agreed plan that goes to other iPhones does not.

The marks of **Leaving home**, **Returning home** and **Power is back** must work without authentication. They are in a [protected local file](../Luchina/Data/LocalFile.swift) that is not in a backup. The file has only the IDs of the ready-made items. A person who holds the unlocked iPhone can see these marks, and the screen tells the user. If the file is not readable, a mark does not replace it. **Clear all marks** does.

## Text

The ready-made lists are in English and Russian. In each other language of the guides, the app shows them in English. The interface around them has 28 languages.

- `id` identifies a list or an item. If the meaning of an item changes, give it a new ID. Thus an old mark does not apply to the new text.
- `basis` names each guide step that supports the text. The `code` identifies the wording of that step in both languages, so markup does not change it. After a change of the wording, compare the texts and then set the new code.
- `fact` is `contact` or `point`. It selects the value of the plan next to the item.
- `buy` gives the short names and the supply groups of the things for the shopping list.
- Do not write a number in a text. Keep it in the value table of the guide.

If a guide is withdrawn, the app hides each item that it supports. A list without the support for its note does not show.

[ChecklistReview.json](../Luchina/Resources/ChecklistReview.json) records the checks of the text by models from two vendors. This is not a professional review. Each finding needs a resolution. After a change of the text, repeat the check and set `content` to the code that the verifier gives.

```sh
python3 scripts/verify-checklists.py
```

`python3 -B -m unittest discover -s scripts/tests` includes this check in CI.
