"""The switch LUCHINA_WIFI_AWARE selects one of two folders. See "Wi-Fi Aware" in docs/SHARING.md."""

from pathlib import Path
import plistlib
import re
import unittest

APP = Path(__file__).resolve().parents[2] / "Luchina"


def read(name):
    return plistlib.loads((APP / name).read_bytes())


class WiFiAwareTests(unittest.TestCase):
    def test_the_two_folders_differ_only_in_wifi_aware(self):
        service = {"_luchina-file._tcp": {"Publishable": {}, "Subscribable": {}}}
        for name, added in (("Info.plist", {"WiFiAwareServices": service}),
                            ("Luchina.entitlements", {"com.apple.developer.wifi-aware": ["Publish", "Subscribe"]})):
            self.assertEqual(read(f"WiFiAware/{name}"), read(name) | added, f"Make the same change in Luchina/{name} and Luchina/WiFiAware/{name}")
            self.assertFalse(added.keys() & read(name).keys())

    def test_one_setting_selects_both_files(self):
        project = (APP.parent / "project.yml").read_text()
        folder = "Luchina/$(WIFI_AWARE_FOLDER_$(LUCHINA_WIFI_AWARE))"
        self.assertIn(f"INFOPLIST_FILE: {folder}Info.plist\n", project)
        self.assertIn(f"CODE_SIGN_ENTITLEMENTS: {folder}Luchina.entitlements\n", project)
        # Two values could sign one build type without the capability.
        self.assertEqual(len(re.findall(r'^ +LUCHINA_WIFI_AWARE: "(?:YES|NO)"$', project, re.M)), 1)

    def test_the_app_uses_the_declared_service(self):
        text = (APP / "Features/Sharing/ShareChannel.swift").read_text()
        name = re.search(r'static let awareService = "([^"]+)"', text)[1]
        self.assertEqual([name], list(read("WiFiAware/Info.plist")["WiFiAwareServices"]))


if __name__ == "__main__":
    unittest.main()
