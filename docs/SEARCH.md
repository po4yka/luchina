# Search

One field in Guides and in Urgent searches the guides, the unlocked plan, the saved maps and the installed books. The search works without internet, with a locked plan, and with no map or book installed. It implements LUC-075.

## Order and labels

The results are in sections. The order is fixed:

1. The emergency numbers of the region.
2. Guides. An urgent guide that matches the text well is before all other guides. An urgent guide with a much weaker match than another guide keeps the normal order.
3. Your plan. Only while the plan is unlocked.
4. Map places. One section for each saved map, with the area in the header. The footer gives the date of the data, the attribution and a note that the data does not show if a place is open.
5. Reference material. Each page has a label with the book and its date. A permanent notice says that Luchina did not review the books and that they are not instructions for an emergency.

Books are always last. If no guide matches, the app says that there are no results in the guides, and the notice above the books stays. The search does not show a distance to a place, because it does not know the position of the user. A place opens on its map. Its details show a distance from the middle of the visible map until the user selects a position there. This map is separate from the map tab, which keeps its area and its route.

## Water and ice

[WaterSearch](../Luchina/Features/Search/WaterSearch.swift) checks short reports before the general index removes pronouns. It uses the complete phrases in the two guide languages and the names in all nine interface languages. Additional English and Russian rules distinguish a swimmer from a witness, a river from a rip current, and a missing person from someone already out of the water. A known urgent match has the same destination in the list and in answers. If the card is hidden, show the regional call when available. Without a verified number, do not substitute a similar guide.

[WaterGuideTests](../LuchinaTests/WaterGuideTests.swift) checks roles, changed conditions, hidden destinations and the absence of a regional number. Keep the general [query controls](../LuchinaTests/Fixtures/search-queries.json) when adding a more specific water term.

## Guides and urgent terms

The [outdoor collections](GUIDES.md#outdoor-survival) share this index. **Outdoor survival** is a navigation entry. A search still covers the full visible catalog. Each outdoor guide has search words in all nine interface languages and sample questions in English and Russian.

For injury guides, an exact match with a search name or an example phrase selects that guide in the guide list and in the question search. The comparison ignores case and punctuation and treats Russian ё and е alike. It uses the interface language, the guide language and English. For example, “рана груди засасывает воздух” selects `open-chest`. If the guide is unavailable, the list shows a general notice. A dangerous phrase or an urgent subject can still give a verified regional call. Without a verified number the app gives no substitute guide. Other queries use the ordinary index.

For domestic and sexual violence, the full Russian or English phrase can identify an event that the title omits. Compare complete words after case folding, punctuation removal and the Russian ё to е conversion. A whole example from `GuidePhrases.json` moves its visible guide to the front. An extra symptom prevents this shortcut. The ordinary search then ranks the full query. A hidden exact target gives only the regional emergency call, or no result where the app has no number. The shortcut does not open a guide, make a call or save a query.

The search reads only the guides that the user can open. The title and the text of a withdrawn guide are not in the index, so the app shows neither its title nor a count.

In a region with verified numbers, the terms of urgent subjects for people also belong to the emergency call. Thus an urgent term finds the call, also when the matching guide is withdrawn. The app never shows the title of a withdrawn guide. If a visible urgent guide is the best match, it is before the call. If the best match is a withdrawn urgent guide, the call is first, and not a visible guide with a similar name. In a region without verified numbers, there is no emergency call in the results. If the best match there is a withdrawn urgent guide, the search finds no guide, because a similar guide can be wrong. If all known words of the query are in the name of the call, for example “emergency call”, and not in the title of another guide, the call is before all guides. In a region without verified numbers, such a query finds no guide.

The entry of the call has the words of different emergencies, so "chlorine for water" finds it although no urgent guide has both words. The call then gives way to an ordinary guide that has each word of the subject in its title, names or terms. If an urgent guide is near, or if no ordinary guide has all the words, the call keeps its place. Do not relax this rule: with a weaker one, "My baby is turning blue" found a guide about trackers first.

For a complete English or Russian example from a digital guide, the search ignores punctuation, case and the Russian spelling difference between е and ё.
Search and Answers use the same complete examples and visible titles.
For a digital guide, Answers requires a score of at least 0.75 for a regular link and also a certain subject for a passage. Emergency results use their own rules.
It opens the first step with its safety conditions. An unrelated question that includes "phone" must not select a surveillance warning.
A hidden immediate example gives only the available emergency call. A hidden title cannot become a link.
For a longer or different multiword query, a digital phrase needs a similarity of at least 0.75 to move to the front.
This rule does not change a first emergency result or an exact first title. It does not apply to phrases marked as dangerous or text with a danger signal.
The threshold is a ranking choice. It does not estimate the probability that an incident occurred.
The tests for the content examples measure coverage of those examples. They do not measure independent search accuracy.

[SearchTerms.json](../Luchina/Resources/SearchTerms.json) contains the search words for each guide in nine languages. It is not a part of the reviewed content, because the app never shows it. `names` are the usual names of the subject. `terms` are other words that a person can write. The index reads each word of `names` alone. Thus `names` must contain only words that tell the subject, and not a sentence: with “i lost my parents”, the word “lost” also selected this guide for “lost consciousness”. Put a sentence in `exact`. If only two or three words together tell the subject, write them as one word, for example `caughtinavalanche`. The guide itself contains terms in English and Russian, so an entry gives them for the other seven languages, and more words for English and Russian where they are necessary. An urgent guide needs `names` in all nine languages. The tests find a missing entry, and an entry without a guide.

For [food topics](FOOD.md), a complete name, an alternative in `exact` or a complete example phrase selects the guide. The match ignores case, punctuation, repeated spaces and the differences between е and ё in Russian and ß and ss in German. Ambiguous and longer queries go through the regular index. Use names, titles and keywords for food searches. The precautions in a step can describe a different emergency. For botulism, wild food and meal planning, match individual words only in the subject names. An unavailable non-urgent topic gives no substitute. An unavailable urgent topic gives only the regional call if one exists. The same rules apply to nearby matches for questions.

In the abduction collection, `phrase` identifies a reader’s role in the interface language. English and Russian also use the examples in [GuidePhrases.json](../Luchina/Resources/GuidePhrases.json). Only an unambiguous whole phrase can select one guide directly. Case, punctuation and the distinction between е and ё have no effect. A longer sentence goes to the ordinary search. For example, difficulty speaking can be a sign of a stroke.

For a role with a specific phrase, the ordinary word index uses the subject names. This keeps general words about family, travel and calls out of the match. The general captivity guide also keeps its title and terms. The word index omits the step text of this collection. A complete title still finds its guide. For an ordinary question, the answer search needs a match on the subject before it can use steps from this collection. A reference to a train and an airport alone cannot establish forced travel. An unavailable urgent match returns the emergency call if the region has one. The same rule applies to a dangerous phrase for a nonurgent guide. A quick close clears the search. A background transition clears any nonempty search, including a phrase for an unavailable guide.

The prefix `call.` identifies a subject without a guide. For example, `call.birth` gives the regional call first, or no result without a verified number. Such keys have no review record or list entry. When a guide covers the subject, move the search words and example phrases to its key.

The previous `call.suicide` queries now test two routes. A person who needs help can find `suicidal-thoughts`. A person who is worried about someone else can find `suicide-concern`. A separate guide covers `self-harm-risk`. The original queries still test the call when the guides are unavailable.

The search uses the words in the language of the interface, in the language of the guides and in English.

The [translations of the guides](GUIDE_TRANSLATIONS.md) also give words: the title, the terms and the steps. A translator writes them for one guide and does not compare them with the other guides. For example, the German terms of the guide about pregnancy contain “Blutung”, the word for bleeding. Thus the title and the terms of a translation go into a separate part of the index with less weight, and the English title and terms stay in the index. A translated word finds its guide, but the words of `SearchTerms.json` decide between two guides. If an urgent guide is hidden, its translated terms lead to the emergency call.

Before you add a word to `SearchTerms.json`, check its other meanings. “Stillen” is also “to breastfeed” in German, and “perso” is also “lost” in Italian. If only two or three words together tell the subject, put the complete query in `exact`. One joined word in `names` also finds the guide from its first letters, while the reader writes.

An optional `exact` array gives whole queries for one guide. The app ignores case, punctuation, extra spaces and the difference between Russian е and ё. Use a complete phrase when a shared word alone can suggest a different emergency. For `lightning-strike` and `swept-away`, the word index uses only hazard names. The app also compares complete entries from [GuidePhrases.json](../Luchina/Resources/GuidePhrases.json) for these two subjects. This keeps words such as “hit” and “current” out of the list of isolated triggers.

An exact match selects the same guide in the list, in question suggestions and in subject detection. An unavailable urgent guide gives the regional call if there is one. An unavailable nonurgent guide or a missing call gives no guide for that exact query. A situation filter in Extreme weather has no effect on search.

For first aid, a unique exact name can select the guide before general ranking. For an explicit electric shock with absent breathing, show electrical safety before CPR, including for a child. Otherwise, a child or infant with an explicit report of absent breathing needs the child CPR guide even if the choking guide is hidden. Use the same route for search, related questions and urgent answers. If the CPR guide is unavailable, show the emergency call if the region has a verified number. Otherwise report that the guide is unavailable. Never substitute adult CPR.

### Fire and smoke

Keep separate entries for a burning vehicle and a wildfire around a vehicle,
a swollen battery and a smoking battery, and a smoke injury and outdoor haze.
Keep the trail guide under Natural disasters. Use trail and hiking terms to
distinguish it from a wildfire near a home. Keep the home storage system in
the power group. Use its storage terms for search. A house fire alone does not
identify a storage system. Use signs such as arcing, sparks or a burning socket
to distinguish a wiring fault from a person who received an electric shock.
Use the complete example phrases in both guide languages before ranking single
words. Match the full title of a visible fire guide before ranking its words.
Index the scenario names separately from low-weight words in the full
instructions. For example, a breathing check by itself does not imply smoke.
When a withdrawn urgent fire guide wins, show only the regional call if available.
For a multiword search that selects an immediate fire guide, keep that guide and
any call result. A second set of instructions can contradict the first one.
Test both the list and the example phrases in `GuideSearchTests`.

### Children, older adults and pets

The 30 new subjects have a search name in each interface language. The app checks those names separately. It uses separate indexes for their examples in English and Russian and for animal care. This keeps the terms of a new scenario from changing the weights for unrelated questions. For a complete title, keyword list or step copied from a guide, the index returns all exact matches in catalog order. It uses only the guides available in the selected language and region. A withdrawn version can never supply an instruction. When a single word occurs in several instructions, the search also checks the titles and search terms. A word in the body alone cannot select a subject from several guides. The emergency call keeps its priority.

A question about a sick animal can find veterinary guides. If the guide is hidden, do not substitute a human emergency call or first aid for a person. A bite to a person and a question about an injured child still use the search for people. [Search tests](../LuchinaTests/SearchTests.swift) check the distinction with the complete catalog and a catalog with only the app guides.

## Ranking

[search.rs](../Core/src/search.rs) makes an index in memory. It does these steps:

- It changes each word to one form in Latin letters. Thus "pozhar" finds "пожар", and a Georgian word in Latin letters finds the Georgian word.
- It accepts another ending of a word, the last part of a compound word and the start of a word that the user still writes. In the text of a guide, two words of five letters that differ only in the last letter are not one word if one ends in a vowel and the other in a consonant. This rule is not for the title, the names and the terms. Thus "météo" does not find "meter".
- It accepts one spelling error in a word of four to eight letters and two errors in a longer word. A four-letter word accepts only a missing or an additional letter. A number must be correct.
- It joins two or three words that together are a word of a title or a name. Thus "heat stroke" finds "heatstroke" and not a stroke, and "to die" has a meaning although "die" is an article in German.
- A word for a person, a child or a blow, and the German word for a fall, is the subject only if no other word of the text finds an entry. Thus "mom phone" finds the contact "Mom" in the plan, and "mom has a stroke" finds the guide for a stroke.
- "Himself" and similar English words help only an entry that another word of the text finds. Thus "wants to kill himself" gives the emergency call, and "burned herself" can still find the burn.
- It splits a French or Italian article from its word, so "l'eau" finds "eau".
- Some words have one meaning in all languages: baby, child, pain, smell and "does not breathe". A baby is also a child. The word "child" has a small weight and does not make a guide urgent, because it does not tell the subject. "Not breathing" or "no pulse" is a meaning of its own, so an unconscious person who does not breathe gets the guide for resuscitation and not the recovery position. "Cannot breathe" does not have this meaning, because the person can be conscious. The words for a husband, a wife or a partner have no weight beside another subject, because they tell who needs help and not what occurred.
- The guides for a child and for an infant have all the words of the guide for an adult. Thus a text about a child never gives the guide for an adult first. The word "son" can also be about an adult. The guide for a child is first then, and its title tells this.
- A word for a person, such as "husband" or "neighbour", helps only a guide that also has another word of the text. Thus "mon mari s'étouffe" finds the guide for choking and not "raz-de-marée", and "nonna caduta" still finds the guide for a fall. These words are compared by spelling, because "Vater" and "water" have one form in the index.
- A word for a blow, such as "hit", "удар" or "golpe", follows the same rule, because it is a part of many emergencies. The other word tells the subject: the current, the lightning, the heat or the head.
- Two words that together are a word of a title or a name count as this word. Thus "heat stroke" finds the guide for heatstroke, and "stroke" finds the guide for a stroke.
- The last part of a compound word has the value of a spelling error. Thus "кровотечение" is stronger than "течение".
- A word that only the title or the terms of a translation have gets the weight of a spelling error. It must be correct, although another ending is permitted. It does not tell the subject of a complete text: “died” in the terms about grief must not hide “I want to die”.
- A rare word has more weight than a frequent one. If a word is in a translation and also in the checked words of a guide, the matches in other translations and in steps count less. Words of degree, such as "strong" and "very", have none. A name has more weight than a term, and a term has more weight than the text of the guide.
- A result that is not urgent must contain more than half of the weight of the known words. Thus a text with two different subjects can find neither of them. If only the text of its steps has the words, the result must have more than half of all words. Thus “concert tickets” does not find a guide that tells about bus tickets.
- In the text of a guide, two forms of a word must have more equal letters than in a name. Thus “recette” does not find “recede”.

The index has no files. The app makes it when the list of guides opens, and again when the language or the set of guides changes. Thus the first letter does not wait for it.

## Private data

The app makes the list of private records from the unlocked plan for each search. It finds people, pets, contacts, meeting points, medicines, supplies and documents by their text fields. It does not search the content of a document. The app does not write the text, the index or the results to a file or a log, and it keeps no recent searches.

The records disappear when the plan is locked or hidden, and also while the app is not active, so that the app switcher does not show them. A record that is open asks for the identity after a lock. It does not close itself, because a guide can be above it. A lock closes the search and removes the text. Only a guide with a rhythm hides the plan without a lock, and then the text stays. Records and map places open above the tab in their own stack, so that one cover hides all screens of that stack while the plan is hidden or the app is not active.

## Maps and books

The app reads the list of places of each saved map at the first search and removes it from memory when the field is empty. It shows at most 10 places for each map. The best name is first. Then come the places of a kind that matches the text, for example a pharmacy for "medicines". Water that is not for drinking is always last, and results with water show a warning. `SearchTerms.json` has the words for each kind with the prefix `place.`. The search in books uses the index in the book, as [Books](BOOKS.md) describes, and shows at most 10 pages for each book. If no title of a manual has all the words, a line shows the words that the titles match.

A damaged list of places or a damaged book gets its own message. The other sources continue. A book that gives no answer in 10 seconds also gets the message. If a damaged index keeps the library busy without an end, nothing can stop it: one processor core stays busy until iOS suspends or closes the app. Later searches in this book wait in its own queue and do not start more work. The other books, the maps, the guides and the plan continue. The app keeps the places of all saved maps in memory while the field has a text. The search in maps and books starts 150 ms after the last letter and does not block the interface. One letter searches only the guides.

## Decision: no Tantivy

The project compared Tantivy 0.27.0 with a small search in Rust. A test library for the ARM64 simulator, built for release and without symbols, had 324,688 bytes without Tantivy and 5,184,480 bytes with it. Tantivy adds 4.86 MB.

| Criterion | Tantivy | Small search |
| --- | --- | --- |
| Size in the test library | 4.86 MB more | A part of the Luchina core |
| Word forms | English, Russian, German, French, Spanish, Italian. Not Polish, Ukrainian or Georgian | One general rule for all nine languages |
| Transliteration and urgent order | Need own code | Included |
| Large sets of text | Good | Not made for them |

The guides are about 80 short texts. The books have their own index, and the places have their own search. Thus Tantivy gives no benefit that is worth its size. Compare it again if the app must search thousands of its own texts.

## Control set

[search-queries.json](../LuchinaTests/Fixtures/search-queries.json) has 1743 queries: 1218 urgent texts, 414 other texts and 111 texts that have no guide. Each language has between 118 and 154 urgent texts with spelling errors, other word forms and other writing systems. The file also has 46 texts about a birth or a suicide, 215 texts that need the correct first guide, about falls, knife wounds, electric shock, lightning, heatstroke, head injury and choking, ten persons and eight life-threatening conditions for each language. A test joins each person with each condition, and the first guide must be the same as without the person.

A reviewer who did not write the search made two sets of new queries in all nine languages, before the words of the search were read. All 80 guides were visible.

| Set | Correct guide first, before the corrections | After the corrections |
| --- | --- | --- |
| First set, 104 queries. The corrections used it | 80 (77 %) | 97 (93 %) |
| Second set, 68 queries. It was measured before a change for it | 46 (68 %) | 65 (96 %) |

In the 65 of 68, one of the three other texts gave the emergency call first, and two gave a wrong guide. After that, all queries became a part of the control set, and words were added for the three texts. All 749 urgent texts now have a correct first guide. This shows that the search did not get worse. It does not show the quality for new queries.

Limits of the control set:

- Two authors wrote the queries. No native speaker checked them.
- The [specification](SPECIFICATION.md) requires 200 questions for each language. The set does not have them, so the release targets are not measured.
- 15 of the 111 texts without a guide find a guide, because a word such as "hotel" is in its text. The test permits one third of them in each language.
- An ordinary word that is also a word of a guide can be stronger than the condition. For example, a text with "kitchen" and "stroke" can show the guide for a cooking fire first. The control set does not measure this.

## Measurements

A debug build measured these times in the iPhone Air simulator on a Mac that also ran other builds. They are not times of an iPhone.

| Source | Data | First use | One search |
| --- | --- | --- | --- |
| Guides | All 51 guides, Russian | 21 ms | 0.4 ms median, 1.1 ms maximum |
| Places | Andorra, 320 places, 31 KB | 3 ms | 1 to 4 ms |
| Places | The same places 200 times, 64,000 places, 6.5 MB | 474 ms | 31 to 116 ms |
| Book | Russian Wikivoyage, 122 MB | 12 to 108 ms | 1 to 28 ms |

The pause of 150 ms after the last letter comes in addition. The guides and the plan are searched on the main thread. All other work is on other threads.

The memory of the test process grew from 126.3 MB to 143.2 MB. The 64,000 places used 16.6 MB of this. The guides, the places of Andorra and the book used less than 1 MB together.

The search adds 67 KB to the Luchina core. The project linked the release core for the ARM64 simulator with and without the search, removed the unused code and the symbols, and compared the files. The search words add 108 KB before compression. The size of the Swift code and of the complete release app was not measured.

## Checks

| Check | Content |
| --- | --- |
| Rust tests in [search.rs](../Core/src/search.rs) | Order, spelling errors, word forms, writing systems and random input |
| [Search tests](../LuchinaTests/SearchTests.swift) | The control set in nine languages, withdrawn guides, the plan after a lock, and damaged or missing sources |
| [Search UI tests](../LuchinaUITests/SearchFlowTests.swift) | All public sources with a locked plan, a private record that disappears after a lock, a closed keyboard above an open guide, and the first step with the largest text |
