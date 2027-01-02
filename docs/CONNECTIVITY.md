# Network check and energy

This guide describes the network check, the user reports, the battery estimate and the daily budget of version 0.7. The rules are in [network.rs](../Core/src/network.rs) and [energy.rs](../Core/src/energy.rs). Swift collects observations in [NetworkCheck](../Luchina/Data/NetworkCheck.swift) and [EnergyStore](../Luchina/Data/Energy.swift).

## Network check

The check starts only after a tap. [Updates from public sources](SPECIFICATION.md#public-sources) have separate rules and never start this check. The check works with a locked plan. It does not change the mode, does not run again without a tap and does not run in the background. If the user cancels the check or leaves the screen, there is no result.

### Requests

One check sends at most five requests. All start together, so a slow network needs the time of one request. A request has 5 seconds without data and 7 seconds in total.

| Request | Purpose |
| --- | --- |
| `GET http://captive.apple.com/hotspot-detect.html` | Compares the page with the known page of Apple. The app reads at most 4096 bytes. |
| `HEAD https://<regional site>/`, one or two | Gives evidence for DNS, TLS and HTTP. |
| `HEAD https://www.who.int/` and `HEAD https://www.apple.com/` | Gives the same evidence for sites that are not specific to a country. |

The app does not follow redirects. It has no cookies and no cache. The headers `User-Agent: NetworkCheck` and `Accept-Language: *` replace the default values, which contain the name of the app and the languages of the user. No household value is in a request.

The sign-in page needs a request without encryption, because a router can change only such a page. [Info.plist](../Luchina/Info.plist) permits this for `captive.apple.com` only.

If iOS reports no path, or a satellite path with very low capacity, the app sends nothing.

### Observations

Each row shows the time, the evidence, what stays unknown and a suggested action. All rows except the path show the hosts.

| Observation | Evidence | Unknown |
| --- | --- | --- |
| Path | The first path that iOS reports | A path does not prove internet access. With a VPN, the results describe the VPN. |
| Sign-in page | The known page, another page or no answer | Another page does not prove that a sign-in is necessary. |
| DNS | iOS found an address for the site name | iOS can use a saved address. |
| TLS | iOS accepted the certificate | The information of the site can be incorrect. |
| Site | The HTTP status or the type of the failure | The place of the server and the state of the full site. |

A status from 200 to 399 is an answer. Another status is an answer with an error, because the connection to the server worked.

### Conclusions

The first applicable row gives the conclusion.

| Conclusion | Rule | Next step |
| --- | --- | --- |
| No network connection | iOS reports no path | Calls or SMS if the user reported that they work. If not, check airplane mode, Wi-Fi and mobile data. |
| Not clear | The path has very low capacity | Check again in a few minutes. |
| All sites answered | Each site gave an answer without an error | Send important updates. |
| A sign-in page is possible | The known page came back with other content | Look for a sign-in request in the Wi-Fi settings. |
| Only some sites answered without an error | At least one site gave an answer without an error | Use the services that answer. |
| No network connection | iOS reports for each site that there is no connection | The same as in the first row. |
| Site names were not found | iOS found no name, and the known page gave no answer | Try another network. |
| Secure connections fail | TLS failed for each site | Check the date and time. Do not ignore certificate warnings. |
| No site answered | Each site failed, and the known page gave no answer | Calls or SMS if the user reported that they work. If both do not work, only the family plan. Without a report, try a call or an SMS. |
| Not clear | All other combinations | Check again in a few minutes. |

The check never names a cause, such as blocking. It does not state where a server is and does not offer a bypass. A failure of some sites can come from the sites, the network, DNS, a VPN or a filter.

### Reports of the user

The app cannot test calls, SMS or card payments. The user can report if they work. A report shows its time. It is current for two hours. After that it is marked as old and does not change the next step. A report with a time in the future is also old. Two hours is a decision of this project, not a measured value.

## Hosts

[Regions.json](../Luchina/Resources/Regions.json) contains the regional sites. `scripts/verify-regions.py` fails if a site is missing in this register.

A site must be public, stable and not sensitive. Its name must not show an interest in politics, health, religion or emergency services. For this reason, the list has universities, national libraries, academies and public institutions. A regional site is a site for the country. Its server can be in another country or behind a shared network.

Each host sees the IP address, the time, the header values above and the parameters of the connection. The local network and the DNS service can see the host names. The regional names can show the country that the user selected.

| Profile | Hosts | Type |
| --- | --- | --- |
| European Union | `europa.eu`, `www.ecb.europa.eu` | Portal of the Union, central bank |
| Georgia | `www.tsu.ge`, `iliauni.edu.ge` | Universities |
| Russia | `www.msu.ru`, `www.rsl.ru` | University, state library |
| Armenia | `www.ysu.am`, `www.sci.am` | University, academy of sciences |
| Azerbaijan | `www.ada.edu.az`, `khazar.org` | Universities |
| Kazakhstan | `nu.edu.kz`, `www.nlrk.kz` | University, national library |
| Kyrgyzstan | `www.knu.kg`, `www.auca.kg` | Universities |
| Tajikistan | `tnu.tj` | University |
| Turkmenistan | `tdu.edu.tm` | University |
| Uzbekistan | `tuit.uz` | University |
| Ukraine | `kpi.ua`, `www.nbuv.gov.ua` | University, national library |
| Moldova | `usm.md`, `www.bnrm.md` | University, national library |
| Belarus | `www.gstu.by`, `www.belstu.by` | Universities |
| All regions | `www.who.int`, `www.apple.com` | World Health Organization, and a site with a worldwide audience |
| All regions, sign-in page | `captive.apple.com` | Apple uses this page for the same purpose |

On 26 December 2026, each site gave status 200 with a valid certificate to a `HEAD` request at least one time. All requests came from one connection. No site was checked from inside its country.

These sites were not selected:

- `www.wikipedia.org`: Turkmenistan [blocked Wikipedia in 2019](https://www.accessnow.org/turkmenistan-internet-shutdowns/), and its current state is not known. A request could show an attempt to open a blocked site. A search on 27 December 2026 found no report of a block of `www.who.int`.
- `www.un.org` refused the request with status 403.
- `bsu.by`, `utm.md`, `krsu.edu.kg` and `www.unec.edu.az` refused the request with status 403.
- `www.knu.ua` did not give a stable answer to these headers.
- `www.kaznu.kz` did not give an answer in time. `www.nuu.uz` had a certificate problem, and `nuu.uz` was not stable.

Tajikistan, Turkmenistan and Uzbekistan have one site each, because no second site gave a stable answer.

### Remaining risks of the hosts

A review on 27 December 2026 looked at 15 of the hosts. It found no legal ban on a visit to one of these home pages, but it is not a legal opinion. These risks remain:

- In the occupied territories of Ukraine, [people report phone checks and a filter for Ukrainian services](https://kyivindependent.com/russias-digital-crackdown-in-occupied-ukraine-is-further-cutting-families-off-from-each-other/). A request to `kpi.ua` or `www.nbuv.gov.ua` can show an interest in Ukraine. The app makes no history of the requests, but the network can see the names.
- `iliauni.edu.ge` belongs to a university in a [public dispute about the state reform](https://www.timeshighereducation.com/node/742173). Its address can change, and its name is less neutral than the name of a library.

For these reasons, the screen names each host before the user taps, and no request of the network check starts without a tap.

## Energy

### Charge history

The app records the battery level when it opens, when it goes to the background and when iOS reports a change. It keeps the readings of the last 7 days and at most 500 readings. The chart starts a new line after each time without a record. The app gives no value for that time.

iOS gives an app only an approximate level, usually in steps of 5 percent. [Developer reports](https://developer.apple.com/forums/thread/732903) describe these steps. iOS does not give the battery use of other apps, the battery capacity or the battery condition.

### Time left

The estimate uses the readings since the last known charge, from the last 24 hours. It needs all these conditions:

- The iPhone is not connected to power, and the newest reading is at most one hour old.
- The level fell by at least 10 percent in at least 30 minutes.
- No gap between two readings is longer than 6 hours, and the level did not rise. A charge during the night is not visible, so a night without a reading ends the measurement.
- The iPhone did not restart, and its clock did not change by more than one minute. Each reading contains the calculated start time of the system to find such a change.

The result is a range. Each difference of two levels can be incorrect by 5 percent. The fastest use in the period gives the lower limit. The use in the full period gives the upper limit. If the user charged the iPhone while the app was closed and the level is still lower than before, the app cannot see this charge.

### External batteries and daily budget

The user enters the capacity and the charge of up to 20 external batteries. A capacity in mAh refers to cells of 3.7 V. The app expects that 50 to 75 percent of the energy on the label reaches the iPhone. A [manufacturer](https://service.anker.com/article-description/Why-is-the-Rated-Capacity-of-Power-Banks-Lower-Than-Expected) describes the losses. The lower limit has a safety margin of this project.

iOS does not give the capacity of the iPhone battery, so the user must enter it. Without it, the budget does not include external batteries.

The daily budget is the current charge plus the lowest expected external charge, divided by the days without power. The app compares the budget with the measured use only after a measurement of 6 hours or more.

External batteries are not the same data as the power category in Supplies. The app does not copy values between them, so it does not count one battery two times.

### Low power mode

When the low power mode of iOS turns on while the app is open, the app pauses running package downloads. The user can continue a download or start a new one. If the mode was on before, downloads continue. The package screen shows this reason next to a paused download. After a position that is at most 15 seconds old and has an accuracy of 50 metres or better, the compass asks iOS only for an accuracy of 100 metres. The updates do not stop, because the screen must not show an old position as the present one, and true north needs them. In all modes, the energy screen suggests a connection only at the contact times of the family plan. It shows the next time only with an open plan. The app does no work and contacts nobody in the background.

## Storage

The history, the external batteries, the budget and the user reports are in `Application Support/Energy` and `Application Support/ServiceReports`. The files have complete file protection and are outside backups. They are not in the encrypted plan, and the plan format stays 6. These are the reasons:

- The app must record and show them while the plan is locked.
- They contain no name, contact, address or message.
- An old charge level has no use after a restore.
- A new plan format adds a migration risk without a benefit for this data.

Each person with access to the unlocked iPhone can see these values. The history shows when the app was open. The user can delete the energy data on the energy screen. The app does not replace a damaged energy file until the user deletes it. A damaged report file has only values that become old in two hours, so the next report replaces it. Before this, the app reads the file again to keep the reports of a file that was not readable for a short time. To delete a report, the user selects Unknown.

## Tests

`cargo test --manifest-path Core/Cargo.toml --locked` checks the rules. [ConnectivityTests](../LuchinaTests/ConnectivityTests.swift) uses a server on the same computer for errors, redirects, a slow network, a changed sign-in page and a canceled check. [EnergyTests](../LuchinaTests/EnergyTests.swift) checks the limits and the storage. [ConnectivityFlowTests](../LuchinaUITests/ConnectivityFlowTests.swift) checks both screens with a locked plan. Automated tests do not send requests to public hosts.

## Open checks

- Measure heat and battery use on a physical iPhone. A simulator has no battery.
- Do the check on a network with a real sign-in page, with a VPN and in low power mode on a physical iPhone.
- Check each regional site from inside its country, and repeat this check before each release.
- Ask speakers of each language to review the translations.
