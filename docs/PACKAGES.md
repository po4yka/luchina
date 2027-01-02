# Packages

A package adds public content to the app: a map, satellite images, a book, guide updates, a language model or a model for speech recognition. The user starts each download. The app checks the signature and each hash before it installs a package. An installed package works offline and with a locked plan.

**Eighty-six packages are available: the maps and the satellite images of Armenia, Austria, Azerbaijan, Belarus, Belgium, Bulgaria, Croatia, Cyprus, Czechia, Denmark, Estonia, France, Georgia, Germany, Hungary, Italy, Kyrgyzstan, Latvia, Lithuania, Luxembourg, Malta, Moldova, the Netherlands, Poland, Romania, six parts of Russia (Central, North Caucasus, Northwest, South, Ural and Volga), Slovakia, Slovenia, Spain, Tajikistan, Turkmenistan, Ukraine and Uzbekistan, and the ten [models](MODELS.md).** The images of Armenia, Cyprus, France and Georgia have version 2, which corrects the [colors](MAPS.md#colors-of-neighboring-mosaics). All other packages have version 1. [PackageTrust](../Luchina/Data/Packages/PackageTrust.swift) contains the production key and the address of the [server](#hosting). A version of the app without this key refuses each package. The checks on a physical iPhone are open. See [Open the downloads](#open-the-downloads).

## Files on the server

A package has no archive. Its files are on the server with their usual names, so the app needs no archive library and no second copy of the data during installation.

```text
catalog.json
<id>/<version>/<path of each file>
```

`catalog.json` contains the signed manifest of the current version of each package. The key of an entry is the package ID.

```json
{
  "format": 1,
  "packages": {
    "map.georgia": { "manifest": "Base64 of the manifest file", "signature": "Base64 of 64 bytes" }
  }
}
```

The signature is Ed25519. It covers the text `Luchina package 1`, one line feed and the exact bytes of the manifest. The app does not normalize JSON. The catalog itself has no signature. A changed catalog can hide a package or offer an older one. It cannot supply content that the owner did not sign.

Never change a file below `<id>/<version>/`. Publish a new version.

## Manifest

```json
{
  "format": 1,
  "id": "map.georgia",
  "type": "map",
  "version": 3,
  "minimumApp": "0.9.0",
  "name": { "en": "Map of Georgia", "ru": "Карта Грузии" },
  "published": "2026-12-26",
  "reviewed": "2026-12-20",
  "languages": ["ka", "en"],
  "regions": ["GE"],
  "license": "ODbL-1.0",
  "attribution": "© OpenStreetMap contributors",
  "source": "https://www.openstreetmap.org/copyright",
  "size": 734003200,
  "files": [
    { "path": "tiles/georgia.pmtiles", "size": 734003200, "sha256": "64 lowercase hexadecimal digits" }
  ]
}
```

| Field | Rule |
| --- | --- |
| `format` | `1`. The app refuses a different number. |
| `id` | 1–64 characters: `a`–`z`, `0`–`9`, `.` and `-`. The first character is a letter or a digit. An ID never changes. |
| `type` | `map`, `book`, `document`, `guides`, `model`, `images`, `speech`, [`search`](ANSWERS.md#search-by-meaning), [`languageID`, `translation` or `ocr`](TRAVEL.md) |
| `version` | A whole number from 1. Each change of the content or the manifest needs a higher number. |
| `minimumApp` | Three numbers with dots. An earlier app refuses the package. |
| `name` | Text for each interface language. `en` is required and is the fallback. |
| `published`, `reviewed` | Dates as `YYYY-MM-DD`. `reviewed` is optional. For a map, `published` is the date of the data. For images, it is the last day of their period. |
| `languages`, `regions` | Language codes and two-letter country codes. Omit the field if it does not apply. `languages` is necessary for the type [`speech`](SPEECH.md#package). |
| `memory` | Required for `model` and the three [large translators](TRAVEL.md#translator-sets). Omit it for OPUS-MT and all other types. The memory in gigabytes that the iPhone must have, a whole number from 1 to 64. An iPhone with less memory cannot start the download. |
| `license`, `attribution`, `source` | Required text and an HTTPS address. The app shows them before the download. |
| `redistribution` | Optional. `true` only if the license permits a copy for another person. A missing value means no. Only then can the user [share](SHARING.md#share-nearby) a book. |
| `size` | The sum of the file sizes in bytes. It is the size of the download and of the installed package. |
| `files` | 1–1,000 files. Each file has 1 byte or more. The total is 1 TB or less. |

A path has at most 200 characters and 8 parts. Each part contains only `A`–`Z`, `a`–`z`, `0`–`9`, `.`, `_` and `-`, and does not start with a dot. Two paths that differ only in letter case are duplicates. A path cannot be a folder of another path. A manifest has at most 1 MiB and a catalog at most 8 MiB.

Format 1 has no dependencies. A package must work without other packages. The only exception is `images`, which adds a layer to a [map](MAPS.md#satellite-images). A dependency needs a new format number, so an earlier app refuses it.

## Checks and installation

The app does these steps in this order. A failure at any step keeps the installed version.

1. Check the signature of the manifest with each trusted key. Only then read the manifest and check each rule above.
2. Refuse a manifest for another ID, for a later app, or with a version that is not higher than the installed version. Refuse a version that is lower than the version memory.
3. Compare the size with the free space. Keep 200 MB free.
4. Download each file to `Staging/<id>/<version>/Files/`. Stop if a file is larger than its declared size.
5. Read each file in parts of 1 MiB and compare the size and the SHA-256 hash. Delete a file that is not correct, so the next attempt downloads only this file.
6. For guide updates, save the withdrawals.
7. Save the signed manifest as `Versions/<id>.json`. It is the version memory.
8. Rename the staged folder to `Installed/<id>/<version>`. The file system does this in one step.
9. Delete the earlier version and the rest of the staged files.

| Interruption | State at the next start |
| --- | --- |
| Before step 8 | The earlier version is active. The staged files stay. The app follows a transfer that still runs, or repeats step 5 if all files are there. Without a running transfer, the package is paused and the user continues it. |
| Between steps 8 and 9 | The highest version with a correct signature is active. The app deletes the other versions that it does not need. |

The app checks the signature and the file sizes again when it reads an installed package. It checks the hash of guide files each time. It does not calculate the hash of a large file again, because this takes too long at start. If an installed package is not readable, the app shows an error and deletes nothing. The user can remove it.

The version memory stays after the removal of a package. The app then accepts the same version or a higher one, but not an older one. Without this rule, a changed catalog could give the user an old map or an old guide with a known error. The memory is a signed manifest and not a number. If the app no longer trusts its key, the app ignores it, so a stolen key cannot block later packages. A new installation of the app has no memory. The withdrawals of guides also stay in effect.

The files are in `Application Support/Packages`. This folder is not in backups. The protection class is `completeUntilFirstUserAuthentication`, so a download can finish on a locked iPhone. After a restart, the files are readable only after the first unlock of the iPhone. They never depend on the lock of the plan. The withdrawal list has no protection class because it must always be readable.

## Downloads

- Two background `URLSession` sessions transfer the files. One never uses mobile data, a personal hotspot or a network in Low Data Mode. The other can use them. The user selects the second one with Use mobile data. The app moves active downloads to the other session when this choice changes.
- The transfer continues when the user leaves the app or the system ends it. If the user closes the app in the app switcher, iOS stops the transfer. The app then shows it as paused.
- Before a stopped file continues, the app asks the server for the last byte of this file. If the server does not answer in 20 seconds, the app shows the error and keeps the received part. The data for a continuation works only once, and iOS can delete the received part if the server does not answer after that. The app does not divide a large file into parts: iOS transfers all parts at the same time, and it delays the transfers that an app starts in the background.
- Pause keeps the received part of each file. If the file on the server changed, the server sends the full file again. The hash check then accepts or refuses it.
- iOS can start the app in the background when a download finishes. If this occurs before the first unlock after a restart, the saved language and region are not readable. The app then waits and reads them again after the unlock. It does not open the setup, because the setup would replace them.
- The app asks for the catalog only when the user taps Check for packages, or Download speech recognition on a screen with [speech input](SPEECH.md).

## Guide updates and withdrawal

A package of the type `guides` can contain `Guides/<id>.json`, `Reviews/<id>.json` and `withdrawals.json`. The formats are the same as in [Guides](GUIDES.md). The app shows the highest valid version of a guide that is not withdrawn. The signature of the package is the permission to show it. The app does not read the review records, so run the verifier on the guides before you sign the package. A guide can use only illustrations that are in the app.

`withdrawals.json` has the format of [GuideWithdrawals.json](../Luchina/Resources/GuideWithdrawals.json). The app adds the list and the signed manifest of its package to `Packages/Withdrawals.json` and to a second copy, `Withdrawals-copy.json`. It uses the lists of both files. At each reading, it checks the signature and the hash of each list. A list has an effect only while the app trusts its key. The app only adds lists to these files and never removes one. Therefore an older list, the removal of the package or a restart cannot show a withdrawn version again. To correct a wrong withdrawal, publish the guide with a higher version. One damaged copy has no effect. If no copy is readable, the app hides all guides from files, as it does for the bundled list, and keeps the emergency call. Only a new installation of the app corrects this state.

If a guide is open at the time of its withdrawal, the app replaces its steps with a warning and stops the speech and the rhythm. The emergency call stays on the screen. An update without a withdrawal does not change an open guide.

## Use a package in a feature

```swift
for map in PackageStore.shared.installed.values where map.manifest.type == .map {
    let tiles = map.url("tiles/georgia.pmtiles")
}
```

`url` returns `nil` if the manifest does not contain the path. An update changes the address, so read it again after a change of `installed`. A file that is already open stays readable after an update. Validate the content as untrusted input in the reader. A signature proves the origin and not the correctness of a file.

## Create a key and sign

Only the owner of the project does this. The tool uses the same rules as the app. It runs on a Mac and publishes nothing.

1. Create the key outside the repository, for example on an encrypted disk image. The tool never overwrites a key and refuses a path in a Git worktree. It prints the public key.

    ```sh
    ./scripts/package.sh create-key /Volumes/Keys/luchina-1.key
    ```

2. Put the files of the package in one folder. Write a manifest without `size` and `files`. Sign it. The tool copies the files to the output folder and updates `catalog.json` there.

    ```sh
    ./scripts/package.sh sign /Volumes/Keys/luchina-1.key manifest.json files/ output/
    ```

3. Check the output with the public key. This command checks all signatures, rules and hashes.

    ```sh
    ./scripts/package.sh verify "public key" output/
    ```

    If the folder has the full catalog but only the files of some packages, add the IDs of these packages to the command.

Keep two copies of the private key in different places. The file is not encrypted. Never put it in the repository, in a CI secret or on the server.

### Change the key

1. Create the new key. Add its public key to `PackageTrust.keys` and keep the old one. Release the app.
2. Wait until most users have this version. Then sign new versions with the new key.
3. Remove the old public key in a later release, after each package has a version with the new signature. The app no longer opens packages that only the old key signed.

If a private key is lost, do the same steps. If someone else got the key, remove its public key at once and release the app. Installed packages from this key then stop working, and the user must download them again. Its withdrawals have no effect in the new version, so a person with a stolen key cannot hide guides permanently.

Before you remove a key for any reason, copy its correct withdrawals to [GuideWithdrawals.json](../Luchina/Resources/GuideWithdrawals.json) in the same release. Otherwise a withdrawn guide can become visible again.

## Open the downloads

This point is open. The owner must complete it before a release:

- Test a background download, Wi-Fi only, mobile data and a restart on an iPhone. Include a download that finishes before the first unlock after a restart.

### Hosting

The packages are in the public dataset repository [po4yka/luchina-packages](https://huggingface.co/datasets/po4yka/luchina-packages) on Hugging Face. The owner selected it on 28 December 2026, because it has no cost and the user needs no account. The [models](MODELS.md#server) also use Hugging Face. The repository keeps the folders of [the server](#files-on-the-server), so `PackageTrust.server` is `https://huggingface.co/datasets/po4yka/luchina-packages/resolve/main`. The figures are from the pages on [storage](https://huggingface.co/docs/hub/storage-limits) and [rate limits](https://huggingface.co/docs/hub/rate-limits) on 28 December 2026.

| Point | Value |
| --- | --- |
| Storage | Free for public repositories, without a promised amount. Above some gigabytes, the content must have value for other users. |
| File size | 500 GB or less. Hugging Face recommends less than 200 GB. |
| Requests | 3,000 file requests in 5 minutes for each IP address without an account. The limit can change. |
| Continued downloads | The server sends the app to a file address that is valid for about one hour. The app continues at this address. If the address is no longer valid, the app starts the file again from the first byte. A local server with the same behavior confirmed both cases in the simulator. A pause and a continued download from Hugging Face also worked in the simulator. |

Hugging Face gives no guarantee of the service, and the address is in the app. Thus a move to a different server needs a release of the app. Keep a copy of all signed packages, so that a move needs no new build of the data. The signature protects the content on each server. Hugging Face and its delivery network see the IP address of the user and the selected files.

The alternatives are Cloudflare R2 and GitHub Releases. [R2](https://developers.cloudflare.com/r2/pricing/) has 10 GB free, then a price of $0.0185 for each GB in a month from 1 January 2027, and needs a domain. It has the same folders, so it is the first choice for a move. GitHub Releases has no folders and [limits each file](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases) to less than 2 GiB.
