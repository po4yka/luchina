# Home plan

Open Family → Home plan. The plan shows the rooms of one floor, the ways out that you marked, the exits, a fire extinguisher, the shutoffs and a meeting point. The first step of the guide [Home fire safety and escape plan](../Luchina/Resources/Guides/home-fire-plan.json) also opens it.

## What the app does

- Scan rooms with LiDAR, or draw them on any iPhone. In a drawing, move the corners with a finger or with buttons.
- Mark the doors and windows. For each room, select the ways out. A note can describe another way.
- Mark exits, fire extinguishers and the shutoffs for gas, water and electricity. A mark is in a room or has a note that tells where it is.
- Select a meeting point from the family plan.
- See the drawing and the same data as text. VoiceOver reads the text.
- Print or share an A4 plan after a preview.

## What the app does not do

- It does not calculate a route and does not call a way safe. The user marks each way out.
- It shows a room as **Not marked yet** if it has fewer than two different ways out. This is a missing entry, not an assessment. The app does not say that a plan is complete.
- It does not know if a door or a window opens, or if a person can get out through it.
- One plan shows one floor. It has no stairs between floors.
- The heights of a drawn room are assumptions. No screen shows them as measurements.

## Shared room layer

Other features use the same rooms. The model has no RoomPlan type, so tests and each iPhone can read it.

| Part | Location |
| --- | --- |
| `ScannedRoom`, `FloorPoint`, `RoomParts` and the conversion | [Rooms.swift](../Luchina/Data/Rooms.swift) |
| `RoomScanner`, a full-screen view for one or more rooms, and `RoomScan`, its state without a camera | [RoomScanner.swift](../Luchina/Features/Rooms/RoomScanner.swift) |
| `HomePlan`: places, ways out, marks and the meeting point | [HomePlan.swift](../Luchina/Data/HomePlan.swift) |
| The drawing for the screen and for paper | [HomeDrawing.swift](../Luchina/Features/Rooms/HomeDrawing.swift) |
| Synthetic rooms for tests | [RoomSamples.swift](../Luchina/Data/RoomSamples.swift) |

All lengths are in metres. A point is seen from above: `x` grows to the right and `y` grows down. The points of a room start at its own upper left corner. The conversion turns all rooms of one walk by the same angle, so the longest wall is horizontal. Rooms of one walk have the same `space`, and `origin` gives their positions to each other. A curved wall becomes a straight one.

Remove a room only with `Household.removeRoom`. Then the home plan also removes the marks and the ways out of the room.

## Storage and privacy

A home plan shows how to get into a home. It is a part of the encrypted snapshot of the household, in the optional fields `rooms` and `home` of version 8. See [versioned local data](ARCHITECTURE.md#versioned-local-data).

- The app gets only the measured parts from RoomPlan. It saves no image and no 3D model.
- Backups and the sealed family copy contain the home plan, because they contain the complete household. The user can send the family copy to a trusted iPhone.
- The plan that trusted iPhones agree on does not contain it.
- The user selects the content of the PDF. The PDF is not encrypted.
- The app writes no home data to logs.

## Verification

[RoomTests](../LuchinaTests/RoomTests.swift) check the conversion, the drawing, the storage and the states of a scan. [HomePlanTests](../LuchinaTests/HomePlanTests.swift) check the places, the ways out, the paper and the limits of the exchange. [HomePlanFlowTests](../LuchinaUITests/HomePlanFlowTests.swift) draw a room and mark the plan in the interface. The debug launch argument `-sampleRooms` with `-isolatedInventoryTests` starts with two synthetic rooms.

A simulator has no LiDAR. No physical iPhone has checked a scan yet. On an iPhone Pro with LiDAR, do these steps:

1. Turn on airplane mode. Open Family → Home plan → Scan rooms. iOS must ask for the camera only now. Refuse it, and check the message and the button for the iPhone settings.
2. Allow the camera. Scan a room with a door and a window. Select **Finish the room**. Compare the area, the doors and the windows with the room.
3. Select **Scan the next room**, go through the door and scan the next room. Save both. The rooms must be next to each other on the plan, with the door in the same place.
4. Measure two walls with a tape measure and compare them with the scan.
5. During a scan, select **Urgent** and close the guides. The camera must be off, and the finished rooms must still be there.
6. Start a scan again and press the side button. After you unlock the iPhone, the plan must be locked and the camera must be off.
7. Cover the camera for some seconds, or finish without a complete room. Check the message and scan again.
8. Print the plan on A4 paper and compare the drawing with the screen.
