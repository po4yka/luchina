"""Keep every visual design tied to the source that the reviewer saw."""

import contextlib
import io
import json
from pathlib import Path
import runpy
import unittest
from unittest import mock
import warnings

verifier = runpy.run_path(str(Path(__file__).resolve().parents[1] / "verify-guide-scenes.py"))


class GuideSceneTests(unittest.TestCase):
    def setUp(self):
        self.groups, self.active = verifier["read"]()

    def check(self):
        return verifier["check"](self.groups, self.active)

    def test_all_bundled_steps(self):
        counts, families, waiting = self.check()
        if waiting:
            warnings.warn(f"{len(waiting)} guides need a new scene design: {', '.join(sorted(waiting))}")
        files = (verifier["RESOURCES"] / "Guides").glob("*.json")
        steps = sum(len(verifier["load"](file)["steps"]) for file in files if file.stem not in waiting)
        self.assertEqual(sum(families.values()), steps)
        self.assertEqual(sum(counts[group, "active"] for group in self.groups),
                         sum(len(guide["steps"]) for guide in self.active.values()))

    def test_discreet_designs_include_the_second_interface(self):
        data = (verifier["RESOURCES"] / "Guides" / "after-assault.json").read_bytes()
        shared = verifier["GUIDES"]
        ordinary = shared["digest"](data, shared["interface"]())
        self.assertNotEqual(ordinary, shared["content"](data))
        source = json.loads(data)
        guide = next(g["after-assault"] for g in self.groups.values() if "after-assault" in g)
        # The bundled design can wait for a review after a text change. Only the code is under test here.
        guide.update(version=source["version"], content=shared["content"](data), steps=guide["steps"][:1] * len(source["steps"]))
        self.assertNotIn("after-assault", self.check()[2])
        guide["content"] = ordinary
        self.assertRegex(self.check()[2]["after-assault"], "stale design")

    def test_a_changed_or_new_guide_waits_for_a_design(self):
        self.groups["plan"]["go-bag"]["content"] = "stale"
        self.groups["plan"]["go-bag"]["steps"].pop()
        del self.groups["immediate"]["earthquake"]
        waiting = self.check()[2]
        self.assertRegex(waiting["go-bag"], "stale design for version")
        self.assertEqual(waiting["earthquake"], "missing design")

    def test_the_script_names_the_waiting_guides(self):
        self.groups["plan"]["go-bag"]["content"] = "stale"
        output = io.StringIO()
        with (mock.patch.dict(verifier["main"].__globals__, read=lambda: (self.groups, self.active),
                              check_people=lambda *_: (0, 0, [])),
              mock.patch("sys.argv", ["verify-guide-scenes.py", "go-bag"]), contextlib.redirect_stdout(output)):
            verifier["main"]()
        self.assertRegex(output.getvalue(), "Warning: go-bag: stale design")

    def test_missing_design_of_an_active_guide(self):
        del self.groups["plan"]["meeting-point"]
        with self.assertRaisesRegex(ValueError, "Missing designs"):
            self.check()

    def test_movement_storyboards(self):
        boards, studies = verifier["read_people"]()
        total, linked, hidden = verifier["check_people"](self.groups, boards, studies)
        self.assertEqual((total, linked), (200, 202))
        self.assertEqual(boards["pair"]["fell-through-ice/2"]["scene"], "iceVoice")
        self.assertNotIn("iceVoice", hidden)
        self.assertEqual(boards["body"]["home-fire/3"]["scene"], "smokeCrawl")
        self.assertEqual(boards["hand"]["home-fire/2"]["scene"], "doorBackCheck")
        statuses = verifier["coverage"](verifier["RESOURCES"], studies)
        withdrawn = [name for (group, _, name), (_, state) in statuses.items()
                     if group == "Study" and state == "withdrawn"]
        self.assertCountEqual(hidden, withdrawn, "The app hides these studies. Compare each one with the current step and "
                              "renew its code in StudySources.json, or delete the study")
        for group, count in (("pair", 70), ("body", 86), ("hand", 43)):
            self.assertEqual(sum(row["scene"] is not None for row in boards[group].values()), count)
        self.assertEqual(len(studies), 478)
        # Two object studies now share one step. Count and verify both studies.
        self.assertEqual(boards["objects"]["tick-bite/3"], "tickLift")
        self.assertNotIn("tick-bite/2", boards["objects"])
        self.assertNotIn("tickTips", boards["objects"].values())
        revisions = verifier["load"](verifier["DESIGNS"] / "revisions.json")
        companions = {scene for scene, row in revisions.items() if row.get("companion") == "tickLift"}
        self.assertEqual(companions, {"tickTips"})
        self.assertEqual(len(set(boards["objects"].values()) | companions), 275)

    def test_fire_studies_match_current_guides_and_steps(self):
        guides = {"after-fire", "battery-fire", "battery-warning", "clothes-on-fire", "vehicle-fire",
                  "cooking-fire", "electrical-fire", "home-fire", "home-fire-plan", "oven-fire",
                  "public-building-fire", "smoke-inhalation", "stairwell-smoke", "trapped-by-fire",
                  "wildfire-near-home", "wildfire-preparation", "wildfire-smoke", "wildfire-trapped"}
        boards, studies = verifier["read_people"]()
        fire_studies = [s for s in studies.values() if s["guide"] in guides]
        self.assertEqual(len(fire_studies), 24)
        self.assertEqual(len({(s["guide"], s["step"]) for s in fire_studies}), 21)
        # The power cut guide is outside Fire and smoke. Keep both of its cooking checks.
        guides.add("cook-without-power")
        self.assertFalse(guides.intersection(self.check()[2]))
        scenes = {name: f"{s['guide']}/{s['step']}" for name, s in studies.items() if s["guide"] in guides}
        self.assertEqual(len(scenes), 26)
        self.assertFalse(set(scenes).intersection(verifier["check_people"](self.groups, boards, studies)[2]))
        steps = {f"{name}/{i}" for group in self.groups.values() for name, row in group.items() if name in guides
                 for i, step in enumerate(row["steps"], 1) if not step[2].startswith("Text first.")}
        details = boards["body"]["clothes-on-fire/1"]["details"]
        self.assertEqual(details, ["strideStop", "faceCoverDrop", "coveredRoll"])
        self.assertCountEqual((step for name, step in scenes.items() if name not in details), steps)
        self.assertEqual(scenes["stopDropRoll"], "clothes-on-fire/1")
        self.assertEqual(scenes["doorBackCheck"], "home-fire/2")
        self.assertEqual(scenes["smokeCrawl"], "home-fire/3")
        self.assertEqual(scenes["vehicleExit"], "vehicle-fire/2")
        self.assertEqual(scenes["packExit"], "battery-fire/1")
        self.assertEqual(scenes["swollenCell"], "battery-warning/3")
        self.assertEqual(scenes["watchPan"], "cook-without-power/5")
        self.assertEqual(scenes["tinBeforeHeat"], "cook-without-power/7")

    def test_wildfire_split_preserves_the_same_available_model_only_at_the_reviewed_step(self):
        moves = {
            "wildfireLights": (2, "wildfire-trapped", 2),
            "smokeRoom": (6, "wildfire-smoke", 2),
            "clearLot": (8, "wildfire-preparation", 2),
            "wildfireDrill": (9, "wildfire-preparation", 1),
            "buriedHeat": (10, "after-fire", 1),
            "wetRubble": (11, "after-fire", 3),
        }
        self.assertEqual(verifier["WILDFIRE_MOVES"], moves)
        actual = verifier["coverage"](verifier["RESOURCES"])
        for scene, (number, guide, step) in moves.items():
            old = ("Study", "wildfire-near-home", scene)
            new = ("Study", guide, scene)
            before, after = {old: (number, "available")}, {new: actual[new]}
            with self.subTest(scene=scene), contextlib.redirect_stdout(io.StringIO()) as output:
                verifier["compare"](before, after)
                self.assertIn(f"- Study `wildfire-near-home/{number}` → `{guide}/{step}`", output.getvalue())
                for invalid in [
                    {new: (step + 1, "available")},
                    {new: (step, "source changed")},
                    {new: (step, "missing step")},
                    {("Study", guide, "replacement"): (step, "available")},
                    {("Study", "other-guide", scene): (step, "available")},
                    {("Public", guide, scene): (step, "available")},
                    {},
                ]:
                    with self.assertRaisesRegex(SystemExit, "Lost 1"):
                        verifier["compare"](before, invalid)
                with self.assertRaisesRegex(SystemExit, "Lost 1"):
                    verifier["compare"]({old: (number + 1, "available")}, after)

    def test_motion_details_cannot_bypass_the_primary_study_or_step_check(self):
        for change, error in [
            ({"scene": None}, "details need a primary"),
            ({"details": []}, "nonempty list"),
            ({"details": ["stopDropRoll"]}, "invalid study"),
            ({"details": ["coolPatch"]}, "wrong step"),
        ]:
            with self.subTest(change=change):
                boards, studies = verifier["read_people"]()
                boards["body"]["clothes-on-fire/1"].update(change)
                with self.assertRaisesRegex(ValueError, error):
                    verifier["check_people"](self.groups, boards, studies)

    def test_water_studies_match_the_current_instructions(self):
        boards, studies = verifier["read_people"]()
        expected = {"heater-water/4": "waterCircuits", "water-supply/2": "separateWater",
                    "handwashing-station/2": "washStation", "toilet-without-water/4": "linedBucket",
                    "sewage-spill/12": "cleanBoundary"}
        for key, scene in expected.items():
            self.assertEqual(boards["objects"][key], scene)
            source = studies[scene]
            self.assertEqual(f"{source['guide']}/{source['step']}", key)
            path = verifier["RESOURCES"] / "Guides" / (source["guide"] + ".json")
            self.assertEqual(source["content"], verifier["GUIDES"]["content"](path.read_bytes()))

    def test_home_and_camp_studies_cover_each_visual_step(self):
        guides = {"camp-site", "campfire", "campfire-out", "camping-carbon-monoxide", "wood-stove",
                  "mercury-spill", "radiation-emergency", "strong-wind",
                  "road-crash", "unexploded-device"}
        self.assert_visual_coverage(guides, 76, companions=[("road-crash", 1)])

    def test_outdoor_studies_cover_each_visual_step_once(self):
        guides = {"emergency-shelter", "avalanche", "landslide", "lightning", "altitude-sickness",
                  "cold-water", "fell-through-ice", "person-in-water", "river-crossing", "rip-current",
                  "tsunami", "lost-outdoors", "distress-signals", "ice-self-rescue", "after-drowning",
                  "self-rescue-water", "spot-drowning", "submerged-person", "swept-downstream",
                  "man-overboard", "capsized-boat", "life-jacket", "sinking-car", "ice-safety",
                  "drifting-ice", "pet-in-water", "cut-off-by-tide"}
        self.assert_visual_coverage(guides, 104)

    def test_new_outdoor_guides_have_one_study_at_the_selected_step(self):
        first = {"lost-child-outdoors", "report-coordinates", "hiking-kit", "trip-plan",
                 "avalanche-self", "canyon-flood", "swept-downstream", "river-rescue",
                 "stranded-injury", "rockfall", "whiteout", "trail-wildfire", "forest-night",
                 "out-of-water", "exposed-heat", "wet-clothes", "bear-encounter", "wild-animals",
                 "find-water", "camp-hygiene"}
        second = {"separated-hiker", "wilderness-no-signal", "await-rescue", "map-compass"}
        self.assert_visual_coverage(first | second, 24)
        _, studies = verifier["read_people"]()
        actual = {(s["guide"], s["step"]) for s in studies.values() if s["guide"] in first | second}
        self.assertEqual(actual, {(g, 1) for g in first} | {(g, 2) for g in second})

    def test_care_and_search_studies_cover_each_visual_step(self):
        guides = {"armed-attack", "intruder-at-home", "kidnapped", "missing-child", "nosebleed",
                  "ransom-demand", "robbery", "snake-bite", "tick-bite", "under-attack"}
        self.assert_visual_coverage(guides, 58, companions=[("tick-bite", 3)])
        _, studies = verifier["read_people"]()
        for scene in ("tickTips", "tickLift"):
            self.assertEqual((studies[scene]["guide"], studies[scene]["step"]), ("tick-bite", 3))

    def test_personal_safety_studies_cover_each_visual_step_once(self):
        guides = {"abuse-warning-signs", "after-assault", "after-sexual-assault", "after-strangulation",
                  "being-followed", "danger-at-home", "help-someone-abused", "intimate-image-threats",
                  "safer-meeting", "spiked-drink", "violence-at-home-now"}
        self.assert_visual_coverage(guides, 31)

    def assert_visual_coverage(self, guides, count, companions=()):
        _, studies = verifier["read_people"]()
        expected = {(key, index) for rows in self.groups.values() for key, row in rows.items() if key in guides
                    for index, step in enumerate(row["steps"], 1) if not step[2].startswith("Text first.")}
        actual = [(row["guide"], row["step"]) for row in studies.values() if row["guide"] in guides]
        self.assertEqual(len(expected), count)
        self.assertCountEqual(actual, [*expected, *companions])

    def test_revised_studies_need_both_the_original_and_current_step(self):
        boards, studies = verifier["read_people"]()
        rows = verifier["load"](verifier["DESIGNS"] / "revisions.json")
        self.assertEqual(len(rows), 114)
        for scene, field, value, error in [
            ("cabinBreath", "designStep", 4, "original design"),
            ("cabinBreath", "step", 5, "wrong step"),
            ("tickTips", "companion", "tickClean", "missing companion"),
            ("smokeCrawl", "companion", "crashPerimeter", "missing companion"),
            ("crashWarningLights", "companion", "crashReport", "missing companion"),
            ("iceVoice", "check", "", "viewer check"),
        ]:
            with (self.subTest(scene=scene, field=field), mock.patch.dict(rows[scene], {field: value}),
                  self.assertRaisesRegex(ValueError, error)):
                verifier["check_people"](self.groups, boards, studies, rows)

    def test_report_shows_both_actions_on_the_same_step(self):
        for guide, number, pair in [
            ("tick-bite", 3, ("tickTips", "tickLift")),
            ("choking-infant", 3, ("infantSupport", "infantBack")),
            ("road-crash", 1, ("crashPerimeter", "crashWarningLights")),
        ]:
            output = io.StringIO()
            with (self.subTest(guide=guide), mock.patch("sys.argv", ["verify-guide-scenes.py", guide]),
                  contextlib.redirect_stdout(output)):
                verifier["main"]()
                step = output.getvalue().split(f"{number}. ", 1)[1].split(f"\n{number + 1}. ", 1)[0]
                for name in pair:
                    self.assertIn(f"gallery study: {name}", step)

    def test_a_study_needs_an_exact_visual_step(self):
        for change, error in [
            (lambda b, s: b["objects"].pop("intruder-at-home/6"), "without a storyboard"),
            (lambda b, s: b["objects"].update({"nosebleed/1": "forwardSeat"}), "expected a nonhuman"),
            (lambda b, s: s["roomSurvey"].update(step=4), "wrong step"),
            (lambda b, s: b["objects"].update({"missing-child/5": "tickLift"}), "invalid study|wrong step"),
        ]:
            with self.subTest(error=error):
                boards, studies = verifier["read_people"]()
                change(boards, studies)
                with self.assertRaisesRegex(ValueError, error):
                    verifier["check_people"](self.groups, boards, studies)

    def test_a_study_waits_for_a_comparison_after_a_text_change(self):
        boards, studies = verifier["read_people"]()
        hidden = set(verifier["check_people"](self.groups, boards, studies)[2])
        self.assertNotIn("insideLatch", hidden)
        studies["insideLatch"]["content"] = "old"
        self.assertEqual(set(verifier["check_people"](self.groups, boards, studies)[2]), hidden | {"insideLatch"})
        # A step can disappear from the guide. Only a hidden study can stay without a storyboard.
        del boards["objects"]["intruder-at-home/6"]
        verifier["check_people"](self.groups, boards, studies)

    def test_text_first_cannot_enable_a_study(self):
        boards, studies = verifier["read_people"]()
        guide = next(g["tick-bite"] for g in self.groups.values() if "tick-bite" in g)
        guide["steps"][2][2] = "Text first. Check the exact instruction."
        with self.assertRaisesRegex(ValueError, "text steps cannot have a gallery study"):
            verifier["check_people"](self.groups, boards, studies)

    def test_each_movement_stays_with_its_source(self):
        for change, error in [
            (lambda b, s: b["body"].pop("earthquake/6"), "check storyboards"),
            (lambda b, s: b["hand"]["go-bag/4"].update(view=" "), "incomplete storyboard"),
            (lambda b, s: b["body"]["earthquake/6"].update(b["body"]["earthquake/4"]), "duplicate storyboard"),
            (lambda b, s: b["pair"]["pets/2"].update(content="stale"), "stale storyboard"),
            (lambda b, s: s["pillowCover"].update(step=6), "wrong step"),
            (lambda b, s: s["alarmPress"].update(step=True), "wrong step"),
            (lambda b, s: b["hand"]["go-bag/4"].update(scene=None), "without a storyboard"),
        ]:
            with self.subTest(error=error):
                boards, studies = verifier["read_people"]()
                change(boards, studies)
                with self.assertRaisesRegex(ValueError, error):
                    verifier["check_people"](self.groups, boards, studies)

    def test_extra_step(self):
        steps = self.groups["plan"]["share-status"]["steps"]
        steps.append(steps[-1])
        with self.assertRaisesRegex(ValueError, "incomplete design"):
            self.check()

    def test_missing_viewer_test(self):
        self.groups["plan"]["meeting-point"]["steps"][1].pop()
        with self.assertRaisesRegex(ValueError, "meeting-point/2: missing design or viewer test"):
            self.check()

    def test_stale_content_in_either_record(self):
        for label in ("active", "design"):
            with self.subTest(label=label):
                groups, active = verifier["read"]()
                record = active if label == "active" else groups["plan"]
                record["share-status"]["content"] = record["meeting-point"]["content"]
                with self.assertRaisesRegex(ValueError, f"stale {label}"):
                    verifier["check"](groups, active)

    def test_a_plan_cannot_enable_a_hidden_guide(self):
        self.active["go-bag"] = self.groups["plan"]["go-bag"]
        with self.assertRaisesRegex(ValueError, "Only bundled app guides"):
            self.check()

    def test_a_text_decision_never_enables_a_model(self):
        self.groups["plan"]["share-status"]["steps"][2][2] = "Text first. Delivery is unknown."
        with self.assertRaisesRegex(ValueError, "share-status/3: a text decision"):
            self.check()
