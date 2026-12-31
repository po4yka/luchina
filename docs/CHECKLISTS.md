# Checklists

This document describes the ready-made checklists, the marks and the storage. The code is in [Checklists.swift](../Luchina/Data/Checklists.swift) and [ChecklistsView.swift](../Luchina/Features/ChecklistsView.swift). The text is in [Checklists.json](../Luchina/Resources/Checklists.json).

## Lists

| List | Kind | Marks |
| --- | --- | --- |
| Leaving home | Do now | On this iPhone, also with a locked plan |
| Emergency bag | Pack | In the plan |
| Home safety | Check regularly | In the plan |
| Family communication | Check regularly | In the plan |

Open **Now → Checklists**. In the Evacuation mode, **Leaving home** replaces the link to all supplies in the priorities. With an unlocked plan, the list has a link to the supplies.

## Rules

- Each item has no mark, or it is done or not needed. The app shows how many items are left. It never tells the user that the household is ready.
- A mark does not change the supplies or the plan. A value of the plan, such as the number of contacts in another region, shows next to the item and does not set the mark.
- The user can save the date of a check when each item has a mark. The marks stay until the user clears them. The date and the items of the user stay after that.
- The user can add items of up to 200 characters to each list. They are always in the plan.
- A list for an urgent situation starts with the reason not to use it. Do not make a checklist from a guide in which a mark delays the action, such as CPR.
- The lists have no reminders in this version.

## Storage

The encrypted plan has the marks, the dates and the items of the user. A plan with the optional field `checklists` uses version 10. A plan without it keeps version 8, or version 9 with the private book, so an older app can still open it. The decoder rejects checklists in an older version, and version 10 without checklists. A backup contains the checklists. The agreed plan that goes to other iPhones does not.

The marks of **Leaving home** must work without authentication. They are in a [protected local file](../Luchina/Data/LocalFile.swift) that is not in a backup. The file has only the IDs of the ready-made items. A person who holds the unlocked iPhone can see these marks, and the screen tells the user. If the file is not readable, a mark does not replace it. **Clear all marks** does.

## Text

The lists have the same languages as the guides. The interface around them has nine languages.

- `id` identifies a list or an item. If the meaning of an item changes, give it a new ID. Thus an old mark does not apply to the new text.
- `basis` names each guide step that supports the text. The `code` identifies the text of that step in both languages. After a change of the step, compare the texts and then set the new code.
- `fact` is `contact` or `point`. It selects the value of the plan next to the item.
- Do not write a number in a text. Keep it in the value table of the guide.

If a guide is withdrawn, the app hides each item that it supports. A list without the support for its note does not show.

[ChecklistReview.json](../Luchina/Resources/ChecklistReview.json) records the checks of the text by models from two vendors. This is not a professional review. Each finding needs a resolution. After a change of the text, repeat the check and set `content` to the code that the verifier gives.

```sh
python3 scripts/verify-checklists.py
```

`python3 -B -m unittest discover -s scripts/tests` includes this check in CI.
