# Country support for 0.2

The app bundle contains 39 country mappings and Worldwide. The scope includes all 27 EU member states and twelve other countries. These groups describe product coverage. They make no claim about political membership outside the EU. Other system regions remain selectable with general resources.

**Scope of verification.** The table records the public sources checked on 2026-12-25 for the [bundled summaries](../Luchina/Resources/Regions.json). Each summary is available in English and Russian. The app does not check the caller's location, coverage, operator language or ability to place a call. The register covers selected mobile call targets. It is not an exhaustive directory of local services. No test calls are permitted.

### Gas leaks in Georgia

On 2026-12-29, [SOCAR Georgia Gas](https://www.socargas.ge/en/in-case-of-emergency) listed 114 for its network and Sakorggazi. The gas guides give this number as text only for customers in the service area. The region selection does not identify the supplier. For an immediate threat to people, [112 Georgia](https://112.gov.ge/?lang=en&page_id=1715) is the emergency contact. Make the call from a safe place. Other regions keep their own emergency contacts. No test call is necessary.

## European Union

The [EU facts page](https://european-union.europa.eu/principles-countries-history/facts-and-figures-european-union_en) and [member list](https://www.government.nl/themes/international-cooperation/european-union/eu-eea-efta-and-schengen-area-countries) establish the group. The [European Commission](https://digital-strategy.ec.europa.eu/en/policies/112) confirms free emergency calls to 112 from mobile and fixed phones across the EU for police, fire or ambulance services. Use the shared `eu` profile only for these explicit mappings.

| Code | Country | Code | Country | Code | Country |
| --- | --- | --- | --- | --- | --- |
| AT | Austria | BE | Belgium | BG | Bulgaria |
| HR | Croatia | CY | Cyprus | CZ | Czechia |
| DK | Denmark | EE | Estonia | FI | Finland |
| FR | France | DE | Germany | GR | Greece |
| HU | Hungary | IE | Ireland | IT | Italy |
| LV | Latvia | LT | Lithuania | LU | Luxembourg |
| MT | Malta | NL | Netherlands | PL | Poland |
| PT | Portugal | RO | Romania | SK | Slovakia |
| SI | Slovenia | ES | Spain | SE | Sweden |

National alternatives, text access and separately coded territories require individual review. A language or currency never adds a country to this group.

## Individual profiles and Worldwide

| Code | Country | Mobile targets and limits | Source |
| --- | --- | --- | --- |
| AM | Armenia | 112 for the Ministry of Internal Affairs emergency center. No claim about specific medical dispatch. | [Ministry of Internal Affairs](https://mia.gov.am/en/emergency-call-management) |
| AZ | Azerbaijan | 112 for emergency rescue. The source lists Azercell, Bakcell and Nar Mobile. It lists Baku, Sumgayit and Absheron for landlines. | [Ministry of Emergency Situations](https://fhn.gov.az/en/contacts/telephone-service-112) |
| BY | Belarus | Fire 101, police 102, ambulance 103. Verify against a national service before release. | [UK Foreign, Commonwealth & Development Office](https://www.gov.uk/foreign-travel-advice/belarus/getting-help) |
| GE | Georgia | 112 for police, rescue and ambulance. Mobile calls require coverage. Describe the event and answer questions. [112Georgia](https://112.gov.ge/?lang=en&page_id=22696) supports chat, a silent alarm with GPS and video calls for deaf and hard of hearing people. | [112 Georgia](https://112.gov.ge/?lang=en&page_id=1715) |
| KZ | Kazakhstan | Emergency 112, fire 101, police 102, ambulance 103. | [Civil Aviation Administration](https://caa.gov.kz/ru/tiaca) |
| KG | Kyrgyzstan | 112 for emergency services. | [Ministry of Emergency Situations](https://www.mchs.gov.kg/ky/news/112-kyzmaty-sizdi-zhana-zhakyndarynyzdy-saktait/img/) |
| MD | Moldova | 112 for the national emergency call service. | [National 112 service](https://papyrus.112.md/docs/Portal_ghidul_utilizatorului.pdf#page=3) |
| RU | Russia | 112 for emergencies. Give your name and the event location. Explain the event and answer questions. | [EMERCOM, Tatarstan office](https://16.mchs.gov.ru/deyatelnost/press-centr/novosti/5544366) |
| TJ | Tajikistan | 112 to report an emergency. | [Committee for Emergency Situations](https://www.khf.tj/node/6103) |
| TM | Turkmenistan | Mobile fire 001, police 002, ambulance 003. The guide lists landline 01, 02 and 03 separately. | [National directory, page 29](https://saylav.gov.tm/en/books/47/read#page=29) and [UK travel advice](https://www.gov.uk/foreign-travel-advice/turkmenistan/getting-help) |
| UA | Ukraine | 112 for emergency services. No claim about calls without cellular service. | [Ministry of Internal Affairs](https://mvs.gov.ua/news/sluzba-112-mvs-ekstrenu-dopomogu-mozna-viklikati-navit-bez-mobilnogo-zviazku) |
| UZ | Uzbekistan | 112 to report an emergency. | [Ministry of Emergency Situations](https://gov.uz/ru/fvv/news/view/163002) |
| 001 | Worldwide | General guides. No emergency call link or suggested currency. The [emergency call of the iPhone](#regions-without-a-verified-number) is shown. | Product fallback |

### Regions without a verified number

If the selected region has no verified number, the app does not guess one. The place of the call buttons shows how to call emergency services with the buttons of the iPhone. Apple describes this action in [Use SOS to contact emergency services on your iPhone](https://support.apple.com/en-us/104992), read on 2 January 2027. iOS makes the call, not Luchina. Apple gives a different action for India, so the text names it. The call needs a mobile network. Apple does not say which number the iPhone calls, so the app does not say it.

Claude Opus 5.6 translated the text into the 27 other languages. OpenAI gpt-6.3-astra compared each translation with English. Its corrections for German, Spanish, Portuguese, Romanian, Swedish and Hungarian are in the app. This was a model check, not a professional review.

## Water suppliers in Georgia

When the selected region is `GE`, the first step of `no-running-water`, `tap-water-notice`, `water-restored` and `sewer-backup` shows the [supplier list](../Luchina/App/RegionalCatalog.swift). The interface language does not select a supplier. The reader must check the supplier name on the bill. The numbers are available offline as text, separate from emergency calls. The link to the [GNERC register](https://gnerc.org/en/sector-participants/water/bazris-monatsileta-reestri-water) needs a connection.

| Supplier | GNERC local number | International format |
| --- | --- | --- |
| Georgian Water and Power | 2 93 11 11 | +995 32 2 93 11 11 |
| [United Water Supply Company of Georgia](https://www.water.gov.ge/page/contact) | 2 93 00 00 | +995 32 2 93 00 00 |

Sources checked on 2026-12-29. The [national numbering plan](https://www.itu.int/dms_pub/itu-t/oth/02/02/T02020000500006PDFE.pdf#page=1) gives country code 995 and Tbilisi area code 32. Omit the [domestic prefix 0](https://comcom.ge/en/regulation/sixshiruli-da-numeraciis-resursi/numbering-resources/satelefono-kodebi) after +995. The area code identifies the phone line. It does not establish which company serves a home. This list covers only two suppliers. The register still lists Mtskhetis Tskali separately. The [GNERC annual report, page 70](https://gnerc.org/files/Annual%20Reports/Reports%20English/2020%20En.pdf#page=70) records its merger with Georgian Water and Power, so the app omits that entry.

## Satellite functions

[Satellite.json](../Luchina/Resources/Satellite.json) contains the countries in which Apple offers each function. Sources checked on 2026-12-31. `scripts/verify-regions.py` keeps a second copy of the lists, so a change needs a new review of the source.

| Function | Countries and territories | Source and limits |
| --- | --- | --- |
| Emergency SOS | AD, AT, AU, BE, CA, CH, DE, ES, FR, GB, IE, IS, IT, JP, LU, MX, NL, NO, NZ, PT, US, and the territories BL, GP, IM, MF, MQ, PM, PR and VI | [Apple, 2026-10-05](https://support.apple.com/en-us/101573). Visitors can use it. |
| Messages | CA, JP, MX, US | [Apple, 2026-05-15](https://support.apple.com/en-us/120930). The page does not name territories or visitors. |
| Roadside assistance | AU, GB, PR, US | [Apple, 2025-11-04](https://support.apple.com/en-us/105098). Visitors can use it. The provider sets the price and the area. |

The [general page](https://support.apple.com/en-us/105097) of 2026-09-29 gives the model limit, the countries of purchase without the functions, the free period of two years, the view of the sky, the limit of 62° latitude and the demo. The Messages page does not name Kyrgyzstan as a country of purchase without the functions. The other three pages name it, so the app does too.

## Helplines

A guide shows the helplines of the selected region that name this guide. The lines come after the emergency numbers in a separate section. They are never emergency contacts, and the emergency call menu does not contain them. If other regions have a line for the guide and the selected region has none, the app says so. It shows the hours and the languages only if a source gives them. A line that is not open 24 hours must have hours. Sources checked on 2026-12-27 unless the row gives another date.

| Code | Number | Who it helps | Source and limits |
| --- | --- | --- | --- |
| eu | 116 000 | Missing children and their families | [European Commission](https://commission.europa.eu/strategy-and-policy/policies/justice-and-fundamental-rights/rights-child/combating-violence-against-children-and-ensuring-child-protection_en): operational in all 27 EU countries. The page gives no hours. [Missing Children Europe](https://missingchildreneurope.eu/hotline-116-000/) lists an operator in each of them. |
| AM | 099 887808 | People who face domestic violence and need shelter | [Women’s Support Center](https://womensupportcenter.com/contact-us/): 24 hours for shelter protection. A non-governmental organization with a mobile number. The screen says so. The [ministry](https://welfare.gov.am/en/support-center-services-for-survivors-of-domestic-and-family-violence-1) lists the same number for Yerevan and other numbers for the provinces. |
| AZ | 152 | People affected by human trafficking | [Ministry of Internal Affairs](https://mia.gov.az/en/menu/153/). The page gives no hours. |
| AZ | 116 111 | Women and girls who face violence | [State Committee for Family, Women and Children Affairs](https://www.family.gov.az/en/post/3126/24-saat-fealiyyet-gosterecek-qadin-destek-xetti-xidmeti-yaradilib): 24 hours, shared with the line for children. [Azercell](https://azercell.com/en/about-us/press-releases/news/qadin-destk-xettine-zenglerin-sayi-iki-defe-artib.html) confirms it in 2026. Calls are free only for its subscribers. |
| GE | 116 006 | Violence against women, domestic violence and human trafficking | [112 Georgia](https://112.gov.ge/?page_id=7650&lang=en): 24 hours, free, anonymous. Georgian, English, Russian, Azerbaijani, Turkish, Armenian, Arabic and Persian. The [operator](https://atipfund.moh.gov.ge/eng/list/show/482-116-006) and its [trafficking leaflet](https://atipfund.moh.gov.ge/res/docs/one-pager-trefikingi-eng.pdf) confirm this service for human trafficking. The [Georgian ministry page](https://mia.police.ge/ge/projects/adamianit-vachroba) also lists it. The English ministry page gives a different number. Use the number from the operator. [UK travel advice](https://www.gov.uk/guidance/information-for-uk-nationals-affected-by-domestic-abuse-in-georgia) also names sexual violence. |
| KG | 5200 | Domestic violence | [Ministry of Labour, Social Security and Migration](https://mlsp.gov.kg/ru/2026/12/01/v-bishkeke-obsudili-rol-smi-v-protivodejstvii-gendernomu-nasiliyu/): free and confidential. The page gives no hours. The [half-year report](https://mlsp.gov.kg/ru/2026/07/27/bolee-34-tysyachi-obrashhenij-po-voprosam-nasiliya-postupilo-na-telefon-doveriya-5200-s-nachala-goda/) also counts calls about stalking. |
| KZ | 111 | Family matters, and the rights of women and children | [Government portal](https://www.gov.kz/situations/677/1457?lang=ru): 24 hours, in Kazakh and Russian. |
| MD | 0 8008 8008 | Domestic violence, and violence against women and girls | [National agency against violence](https://anpcv.gov.md/en/asistenta.html): free, 24 hours. The specialized service covers domestic and sexual violence. |
| MD | 116 111 | Children and parents who need support | Same page: free, 24 hours. Protection from all forms of violence, also online. |
| MD | 0 800 77777 | People affected by human trafficking | Same page: free, 8:00 to 20:00 each day. Advice about safe migration. |
| RU | 8 800 7000 600 | Women and girls who face violence | [Helpline for women](https://woman-help.online/): domestic violence, 24 hours, free, anonymous. A non-governmental organization, and the screen says so. The page has notices for December 2026. Older pages of others give shorter hours. |
| RU | 8 800 2000 122 | Children and parents who need support | [Fund for children in difficult situations](https://fond-detyam.ru/detskiy-telefon-doveriya/): free, psychological support in 87 regions, 24 hours in 82 of them. This line does not specialize in violence. |
| UA | 1547 | Domestic violence and human trafficking | [Government contact center](https://1547.ukc.gov.ua). The page gives no hours. A [ministry text from 2023](https://www.kmu.gov.ua/news/yakshcho-vy-postrazhdaly-vid-domashnoho-nasylstva-abo-staly-ioho-svidkom-telefonuite-na-hariachu-liniiu-15-47) gives 24 hours, but it is too old to show. |
| UZ | 1146 | Domestic violence and human trafficking | [National Agency for Social Protection](https://ihma.uz/en/contact/boglanish). [Decree UP-146](https://lex.uz/en/docs/8371302) adds human trafficking from 2026-09-01. A [note to the law](https://lex.uz/acts/4494712) gives 24 hours. |

The countries of the common EU profile have their own lines for violence. The field `countries` limits a line to its country. Many operators are associations with public funding, so the source is the page of the operator or of the authority.

| Code | Number | Who it helps | Hours | Languages | Source |
| --- | --- | --- | --- | --- | --- |
| AT | 0800 222 555 | Women and girls who face violence | 24 hours | de, en | [oesterreich.gv.at](https://www.oesterreich.gv.at/de/themen/notfaelle_unfaelle_und_kriminalitaet/hilfe-bei-gewalt/2/Seite.290501/frauenhelpline). The [operator](https://www.frauenhelpline.at/de/unsere-sprachen) gives the languages. |
| BE | 0800 30 030 | Domestic violence | 08:00–20:00 | fr | [ecouteviolencesconjugales.be](https://www.ecouteviolencesconjugales.be/qui-sommes-nous/presentation/) |
| BE | 1712 | People who face violence | weekdays 09:00–18:00 | nl | [1712.be](https://www.1712.be/nl) |
| BG | 0800 18 676 | People who face violence. Free call | 24 hours | Not shown | [prb.bg](https://prb.bg/sgp/bg/8415) |
| BG | +359 2 981 76 86 | People who face domestic or sexual violence, and people affected by human trafficking | 24 hours | Not shown | [animusassociation.org](https://animusassociation.org/programi-uslugi/goreshta-linia/) |
| HR | 0800 655 222 | Women and girls who face violence | 24 hours | Not shown | [zenskapomocsada.hr](https://zenskapomocsada.hr/) |
| CY | 1440 | Domestic violence | 24 hours | Not shown | [domviolence.org.cy](https://domviolence.org.cy/en/1440-2/) |
| CZ | 116 016 | Women and girls who face violence | 24 hours | Not shown | [rosacentrum.cz](https://www.rosacentrum.cz/hledam-pomoc/telefonicka-krizova-pomoc/) |
| DK | 1888 | Domestic violence | 24 hours | Not shown | [levudenvold.dk](https://levudenvold.dk/) |
| EE | 116 006 | People who face violence | 24 hours | et, ru, en | [sotsiaalkindlustusamet.ee](https://sotsiaalkindlustusamet.ee/abivajav-laps-ja-taiskasvanu/abi-vagivalla-ohvrile/ohvriabi-kriisitelefon-116006) |
| FI | 116 016 | Domestic violence, Women and girls who face violence | 24 hours | fi, sv, en | [nollalinja.fi](https://nollalinja.fi/en/about-nollalinja/) |
| FR | 3919 | Women and girls who face violence | 24 hours | Not shown | [service-public.gouv.fr](https://www.service-public.gouv.fr/particuliers/actualites/A16929?lang=en) |
| DE | 116 016 | Women and girls who face violence | 24 hours | Not shown | [hilfetelefon.de](https://www.hilfetelefon.de/das-hilfetelefon/beratung/telefon-beratung/) |
| GR | 15900 | Women and girls who face violence | 24 hours | Not shown | [isotita.gr](https://isotita.gr/thlefoniki-grammi-sos/) |
| HU | 06 80 20 55 20 | Domestic violence | 24 hours | Not shown | [police.hu](https://www.police.hu/hu/ugyintezes/mit-tegyek) |
| IE | 1800 341 900 | Domestic violence | 24 hours | Not shown | [womensaid.ie](https://www.womensaid.ie/get-help/talk-to-us/) |
| IT | 1522 | Women and girls who face violence | 24 hours | it, en, fr, es, ar, de | [pariopportunita.gov.it](https://www.pariopportunita.gov.it/it/numeri-utili/1522-numero-antiviolenza-e-antistalking/) |
| LV | 116 006 | People who face violence | 12:00–22:00 | Not shown | [lm.gov.lv](https://www.lm.gov.lv/lv/vardarbibai-patik-klusums-nekluse) |
| LT | 0 800 66366 | Women and girls who face violence | 24 hours | Not shown | [pagalbosmoterimslinija.lt](https://pagalbosmoterimslinija.lt/psichologine-pagalba-telefonu/) |
| LU | 2060 1060 | People who face violence | 24 hours | Not shown | [violence.lu](https://violence.lu/en/i-am-a-victim) |
| MT | 179 | Domestic violence | 24 hours | Not shown | [fsws.gov.mt](https://fsws.gov.mt/appogg/support-line/) |
| NL | 0800 2000 | Domestic violence | 24 hours | Not shown | [veiligthuis.nl](https://www.veiligthuis.nl/nl) |
| PL | 800 120 002 | Domestic violence | 24 hours | Not shown | [niebieskalinia.info](https://niebieskalinia.info/) |
| PT | 800 202 148 | Domestic violence | 24 hours | Not shown | [cig.gov.pt](https://www.cig.gov.pt/area-portal-da-violencia/portal-violencia-domestica/servico-de-informacao-as-vitimas-de-violencia-domestica/) |
| RO | 0800 500 333 | Domestic violence, human trafficking | 24 hours | Not shown | [anes.gov.ro](https://anes.gov.ro/) |
| SK | 0800 212 212 | Women and girls who face violence | 24 hours | Not shown | [employment.gov.sk](https://www.employment.gov.sk/sk/linka/) |
| SI | 080 11 55 | Women and girls who face violence | 24 hours | Not shown | [drustvo-sos.si](https://drustvo-sos.si/) |
| ES | 016 | Women and girls who face violence | 24 hours | es, ca, eu, gl, en, fr, de, pt, zh, ru, ar, ro, bg and 40 more | [violenciagenero.igualdad.gob.es](https://violenciagenero.igualdad.gob.es/informacion-3/recursos/telefono016/) |
| SE | 116 016 | Women and girls who face violence | 24 hours | Not shown | [kvinnofridslinjen.se](https://kvinnofridslinjen.se/en/) |

Both Bulgarian numbers belong to the hotline of the association Animus. The app shows both by an owner decision, although the sources disagree. The [prosecutor’s office of Sofia](https://prb.bg/sgp/bg/8415) lists 0800 18 676 as a free line for victims of violence, open 24 hours, in a text under an order of 2025-09-18. The [services page](https://animusassociation.org/programi-uslugi/) of the association lists both numbers. The hotline page and the [contact page](https://animusassociation.org/kontakt/) give only the Sofia number. The government announced the contract for the free number for one year on 2024-06-18, and no notice of a new contract was found. Check both numbers again before each release. The Sofia number has the international form, so it works from a Bulgarian mobile phone and from abroad. No source says that it is free. The number 116 016 is not common to the EU: it is confirmed only in Czechia, Germany, Finland and Sweden.

Belarus, Tajikistan and Turkmenistan have no line. Do not add these numbers without a current page of an authority or of the line:

- **Belarus, 8 801 100 8 801** — the operator, Gender Perspectives, was [liquidated by a court on 2021-09-28](https://wave-network.org/statement-from-belarusian-wave-member-gender-perspectives/). Clinic websites still show the number, but no page was found that names a new operator.
- **Tajikistan, 1313** — the news agency Asia-Plus reported that [it stopped](https://asiaplustj.info/en/node/355238) and that the state committee opened a [contact center](https://asiaplustj.info/ru/node/352687) in September 2025. Its number, (37) 221-40-30, occurs only in the news.
- **Turkmenistan, +993 12 229389** — [UK advice](https://www.gov.uk/guidance/turkmenistan-information-for-victims-of-rape-and-sexual-assault) lists it without hours. The only hours, Monday to Friday, are from a [UNFPA text of 2022](https://turkmenistan.unfpa.org/en/news/ngo-keyik-okara-bring-critical-relief-women-amid-domestic-violence).
- **Azerbaijan, 860** — it needs the prefix 012 from a mobile phone, and its sources are from 2020 and 2022.

For violence guides, show the documented audience with each line. A domestic violence service applies when the event involves violence at home or in a relationship. A support line cannot replace medical care after neck pressure, blocked breathing, suspected spiking or sexual assault. The child guides use lines for children, families, domestic violence or violence in general. Never substitute a missing-child line. A country without an applicable line shows the absence of a verified service.

### Digital safety

The selected country determines the lines, independent of the interface language.
For tracking or threats, use a violence support line only if its stated audience fits the situation.
A child support line can also help with image threats. The Armenian shelter line applies only to the departure plan among these guides.
These services do not provide bank or account recovery.

| Country | Number | Scope and local hours | Evidence checked on 2026-12-29 |
| --- | --- | --- | --- |
| ES | 017 | Free cybersecurity support for individuals and families, daily 08:00–23:00. Keep the leading zero. | [Spanish government, INCIBE](https://www.lamoncloa.gob.es/serviciosdeprensa/notasprensa/transformacion-digital-y-funcion-publica/paginas/2026/140726-telefono-017-ayuda-ciberseguridad.aspx?mode=Dark) and [hours](https://www.lamoncloa.gob.es/serviciosdeprensa/notasprensa/transformacion-digital-y-funcion-publica/paginas/2026/110526-lopez-seguridad-digital.aspx) |
| FR | 3018 | Online abuse affecting young people up to age 25. Includes families and helpers. Free, daily 09:00–23:00. | [e-Enfance, service operator](https://e-enfance.org/numero-3018/besoin-daide/) |

To add a line, record it here and in `HELPLINES` in `scripts/verify-regions.py`.

## Help without speaking

The data in `Regions.json` use an exact country code, even for countries with a shared emergency profile. The app shows the text in the guide language, with a country label in the interface language. It does not send a message, open an app, request location or promise a response. The instructions are available offline. The services and source links can require connectivity. A region without a record shows that the app has no verified text service there.

| Region | Type | Scope and source |
| --- | --- | --- |
| GE | Emergency | [112Georgia](https://112.gov.ge/?lang=en&page_id=22696) has Chat. GPS can send the location, including by SMS when mobile data runs out. SOS requires GPS and dispatches police. |
| FR | Emergency | [Urgence 114 eligibility](https://info.urgence114.fr/faqia/) covers a real inability to speak safely. SMS is a last resort. The [instructions](https://info.urgence114.fr/mode-emploi/) specify the address and the retry after one minute without a reply. |
| ES | Support | The [Ministry of Equality](https://violenciagenero.igualdad.gob.es/informacion-3/recursos/telefono016/) offers the 016 online chat for women who face violence. Some phones omit a call to this line from their history. |
| IT | Support | The [1522 app](https://www.1522.eu/per-te/app.html) has a chat for women who face violence or stalking. |
| DE | Support | [Hilfetelefon Gewalt gegen Frauen](https://www.hilfetelefon.de/das-hilfetelefon/angebot-im-ueberblick/) offers online counselling. |

On 2026-12-29, OpenAI gpt-6.3-astra and NVIDIA Nemotron 3.5 Super VL checked the five records in English and Russian against the source passages. After the first checks, the text gives the SMS location risk in Georgia, the address and retry procedure in France, and links to both French sources. The violence guides show only the conditional call-history warning. Quick close cannot erase external records. Both models checked the revised records. This was a model review. No one placed a call or sent a message.

## Review before distribution

Review the source and the exact written and spoken wording for each country and language. Confirm leading zeros on screen, in the link and in speech. Document conflicts and withhold disputed claims. Do not promise coverage, an answer in a particular language or successful dispatch. Check carrier and territory limits again before release. The project has no external reviewers, so compare each claim with a primary source of that country.

The current data share one review date. Update this date only after checking the full set. Introduce per-record dates and review history before independent downloadable updates. The summaries use the repository license. Linked originals retain their own terms.
