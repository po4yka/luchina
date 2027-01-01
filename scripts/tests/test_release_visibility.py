"""Users see each finished feature in the release. See "Product constraints" in AGENTS.md."""

from pathlib import Path
import re
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[2]
SIMULATOR = "DEBUG && targetEnvironment(simulator)"
# The number of conditions in each file. They only give data or hardware to the tests.
# Do not add a screen, a guide, a scene or a tool that a release does not have.
TEST_HELPERS = {
    ("Luchina/App/GuideLibrary.swift", SIMULATOR): 2,
    ("Luchina/App/LuchinaApp.swift", SIMULATOR): 3,
    ("Luchina/Data/Energy.swift", SIMULATOR): 1,
    ("Luchina/Data/LocalFile.swift", SIMULATOR): 1,
    ("Luchina/Data/NetworkCheck.swift", SIMULATOR): 1,
    ("Luchina/Data/Packages/PackageFolder.swift", SIMULATOR): 1,
    ("Luchina/Data/Packages/PackageStore.swift", SIMULATOR): 1,
    ("Luchina/Data/RoomSamples.swift", "DEBUG"): 1,
    ("Luchina/Data/Tracks.swift", SIMULATOR): 1,
    ("Luchina/Data/Vault.swift", SIMULATOR): 2,
    ("Luchina/Features/Answers/AnswerModel.swift", "DEBUG"): 2,
    ("Luchina/Features/Belongings/RecordPhotos.swift", SIMULATOR): 2,
    ("Luchina/Features/Documents/DocumentsView.swift", SIMULATOR): 2,
    ("Luchina/Features/Exchange/CodeView.swift", SIMULATOR): 3,
    ("Luchina/Features/Experience/PublicSettings.swift", SIMULATOR): 1,
    ("Luchina/Features/Family/ContactAlarms.swift", SIMULATOR): 2,
    ("Luchina/Features/MedicalCard/MedicalCardView.swift", SIMULATOR): 1,
    ("Luchina/Features/MedicineImport.swift", SIMULATOR): 1,
    ("Luchina/Features/Sharing/FileTransfer.swift", SIMULATOR): 1,
    ("Luchina/Features/Sharing/FilesView.swift", SIMULATOR): 1,
    ("Luchina/Features/Speech/SpeechInput.swift", "DEBUG"): 2,
    ("Luchina/Features/Tools/NoticeView.swift", SIMULATOR): 3,
    ("Luchina/Features/Tools/SensorSimulation.swift", SIMULATOR): 1,
    ("Luchina/Features/Tools/SignalLight.swift", SIMULATOR): 3,
    ("Luchina/Features/Tools/SignalSound.swift", SIMULATOR): 1,
    ("Luchina/Features/Translation/TranslationView.swift", "DEBUG"): 2,
    ("Shared/PublicFunction.swift", SIMULATOR): 2,
}
# These conditions depend on the platform and not on the build type.
PLATFORM = re.compile(r"!?(targetEnvironment|canImport|os|arch|compiler|swift)\([^()]*\)")
REVEALS = re.compile(r"""["-]show(Hidden|Unapproved|Unreleased|Internal|Debug)\w*""", re.I)


def conditions(text):
    """Return each condition that can make a release different from another build type."""
    found = re.findall(r"^[ \t]*#(?:if|elseif)[ \t]+(.+?)[ \t]*(?://.*)?$", text, re.M)
    return [c for c in found if not all(PLATFORM.fullmatch(part.strip()) for part in re.split(r"&&|\|\|", c))]


def sources():
    names = subprocess.check_output(["git", "ls-files", "-co", "--exclude-standard", "Luchina/*.swift", "LuchinaWidgets/*.swift", "Shared/*.swift",
                                     "Packages/*.swift"], cwd=ROOT, text=True).split("\n")
    return {name: (ROOT / name).read_text() for name in names if name and (ROOT / name).exists()}


class ReleaseVisibilityTests(unittest.TestCase):
    def test_only_the_listed_test_helpers_depend_on_the_build_type(self):
        actual = {}
        for name, text in sources().items():
            for condition in conditions(text):
                key = (name, condition)
                actual[key] = actual.get(key, 0) + 1
        self.assertEqual(actual, TEST_HELPERS, "A release must have each feature. Remove the condition. "
                         "Change TEST_HELPERS only for a helper that gives data or hardware to a test")

    def test_no_launch_argument_shows_hidden_content(self):
        found = {name: match[0] for name, text in sources().items() if (match := REVEALS.search(text))}
        self.assertEqual(found, {}, "Show the content to all users, or do not merge it")

    def test_the_check_finds_a_new_condition(self):
        self.assertEqual(conditions("#if DEBUG\n  #if BETA || DEBUG // a preview\n#elseif !RELEASE\n"),
                         ["DEBUG", "BETA || DEBUG", "!RELEASE"])
        self.assertEqual(conditions("#if targetEnvironment(simulator)\n#if os(iOS) && !canImport(UIKit)\n"), [])
        self.assertTrue(REVEALS.search('arguments.contains("-showHiddenGuides")'))


if __name__ == "__main__":
    unittest.main()
