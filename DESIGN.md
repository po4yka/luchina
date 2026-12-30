# Luchina interface design

Luchina helps people use a household plan without internet access. On Now, the user can identify the current mode, find the next action and record a status. Keep these tasks usable in low light, with large text and with one hand.

Follow the [Apple Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/), [accessibility guidance](https://developer.apple.com/design/human-interface-guidelines/accessibility) and [Liquid Glass guidance](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass) for iPhone on iOS 27.3.

## Setup and settings

Use the same native form for initial setup and later changes. Show the language in its own language. Show the current country and home country in the selected language. Keep formats, guide language, saved destinations and the home time zone independent. Let the user search by name or code and keep Worldwide easy to find. The preview shows the currency for new entries and the availability of regional information.

During setup, keep Urgent and the manual network check available. On Now, show Settings even when the plan is locked. Preview changes inside the form. Apply them on Continue or Save. Cancel must preserve the previous selection. Follow the [language and region rules](docs/LOCALIZATION.md) for fallback behavior.

## Navigation

Use five stable tabs with one `NavigationStack` per tab inside the system `TabView`. Keep locked tabs visible. Use large titles for root screens and inline titles for forms and individual steps. Communication opens from Now or setup.

| Screen | Information | Main action |
| --- | --- | --- |
| Now | Mode, next action, status, communication, supplies and family | Select a mode or record a status |
| Family | Next contact, state of each member with its age, meeting points, my updates and the plan | Enter a report, add a status, edit the plan or print it |
| Supplies | Target, limiting resource, daily needs and inventory | Record a batch, review purchases or update rates |
| Map | Coordinate diagram and list of all landmarks | Add or edit a meeting point |
| Guides | Regional information, search and offline steps | Open a guide and follow one step at a time |
| Communication | Check state, time, site responses and the user's observation about calls | Start a check |

Use `NavigationLink` for a detail view and system disclosure indicators. Change the selected tab for a cross-tab action. Present Urgent in a sheet so that the user can return to an unfinished form. Keep the call in the toolbar of each step, so that it stays on the screen. Put the sourced mobile numbers below the instruction, because rows above it push it off a landscape screen. Label each service and preserve leading zeros. Keep landline instructions separate. Include the region in the visible and spoken labels.

Give each link in a list its own row. Use a sheet with Cancel and Save for an edit. If the draft changed, ask before Cancel closes the sheet, and do not let a swipe close it. Keep the system appearance of authentication and message composition.

## Visual rules

| Element | Rule |
| --- | --- |
| Surfaces | Use the backgrounds, margins and separators of `List`, `Form` and `Section`. |
| Materials | Let iOS draw toolbars, tabs and sheets. Keep guide controls below the scrolling list so they cannot cover the instructions. Use `GlassEffectContainer`, `.glass` and `.glassProminent`. |
| Typography | Use system Dynamic Type styles. Use large title for the main value, title 2 for a mode or step, body or headline for a label, subheadline for detail and footnote for sources and dates. Use monospaced digits for changing values. |
| Color | Use primary and secondary text. Use system blue for actions, red for urgency or expiration, orange for attention and green for a confirmed site response. Repeat the meaning in text or a symbol. |
| Symbols | Use SF Symbols consistently for the same status. The sun shows normal mode. Do not use the flame from the app icon as a status symbol. |
| App icon | A thin vertical splinter (*luchina*) with one flame shows light that needs no electricity. Use a white background, an orange flame with a yellow core and a graphite splinter. In the dark appearance, use a near-black background and a light splinter. Keep the slanted cut on the splinter and the gap below the flame. The core must be the brightest part of the flame in all appearances. Edit `Luchina/AppIcon.icon` in Icon Composer and let the system draw highlights and shadows. |
| Build icons | Debug, Beta and RC builds use blueprint versions of the app icon: blue for Debug, orange with a BETA label for Beta and purple with an RC label for RC. Use one system hue for each build type, with a white drawing on a grid. In the dark appearance, use a near-black background and draw the lines in the build hue. If the flame or the splinter changes in `AppIcon.icon`, change it in `AppIconDebug.icon`, `AppIconBeta.icon` and `AppIconRC.icon` too. |
| Motion | Use system transitions. Respect Reduce Motion and Reduce Transparency. Avoid flashing, repeated pulses and automatic step changes. |

## Interactive 3D examples

Open Now → Tools → 3D examples to study an object offline. Use the same scene in Height and slope, Compass or a related guide step. Put **Show in 3D** below the instruction and its controls. Keep the call and step controls available. Closing the example must preserve the current step, speech, timer and rhythm. The example must work with the plan locked. Use fictional data and a virtual camera. A scene must never start a sensor or change a measurement.

| Access | Example | What to show |
| --- | --- | --- |
| Tools | Object height | Hold the sight line at the base and top. Keep the ring on the extension of the long edge as the phone turns. |
| Tools | Flashlight | Separate the lens, seal, reflector, cell and cap along one axis. Show the spring and both marks on the cell. |
| Tools | Compass | Pause after a quarter turn. The marks on the case move with the scale. The needle still points north. |
| Tools and guide | Meeting points | Match the round and square markers to the tower entrance and the fountain rim as the markers change height. |
| Tools and guide | Check-in time | Set both clock hands together. Fill the time, time zone and contact fields as each object reaches the plan. |
| Tools and guide | Plan copies | Leave one copy in place. Each reader looks at their sheet as it arrives. Keep the wait and decision symbols on each sheet. |
| Tools and guide | Local status | Align the entry with a slot on one phone. Seat it before the lock closes. Keep it on that phone. |
| Tools and guide | SMS draft | Underline the text in sequence before attaching the recipient. The envelope stays in its tray. |
| Tools and guide | Waiting for a reply | Keep the recipient's screen empty if delivery is unknown. In the second example, form the reply on that screen before it returns. |
| Tools | Packing a backpack | Fold the front down to show the compartments. Retract the antenna before lowering the radio. Close the front after packing. |
| Tools | Apartment | Fold the roof back and lower the front walls. Swing the door about its hinges to show the clearance. |
| Tools | Water filter | Follow the drops through the cutaway to the bowl. A ripple starts at contact. The model cannot establish water safety. |
| Tools | Hand | Follow the knuckles as the palm cups. The little finger starts to curl first. The thumb moves across the fingers last. |
| Tools | Body movement | Compare the hip, knee and ankle from the side. The hips move back as the arms move forward. Keep both soles on the platform. |
| Tools | Passing a case | Follow each wrist to its handle. Both people hold the case as it settles. Release the first grip only after the second grip closes. |

The player puts the model first. Under it are the caption of the current step, the slider with one dot for each still pose, and buttons for previous step, play, next step and slower playback. At accessibility text sizes the controls come before the caption. The description follows. One Liquid Glass menu floats over the model and holds each camera action: the viewpoints, zoom, highlight and reset. Controls in the scrolling content do not use glass. With Reduce Motion, the list of still poses replaces the slider and the buttons.

All scenes use one soft studio: a picture of a bright room, a warm main light, a fill light and a cool point light behind. The shadow map is wider than the scene, so each shadow has a soft edge. A faint patch on the floor keeps a mat or a board from floating. Increase Contrast removes the patch.

Show the [active sequences](Luchina/Resources/GuideScenes.json) only with the exact bundled guides. Check the version, content code and step count. When the reader changes steps, collapse the example and reset playback. Hide the old model when a guide changes or is withdrawn. Label the six examples **Objects and people**. The human movements illustrate joint motion and contact. They give no medical instructions.

Group the [first 145 studies](docs/guide-scenes/people/README.md) into 29 hand studies, 55 body movements, 31 interactions, 18 first aid studies and 12 other movement studies. Show the review notice before the model. State that the first aid studies have no medical review and that playback cannot show the required speed or force. In a guide, put the model name below **Show in 3D**. Use the guide language for the name, description and pose captions. Use the interface language for controls. Keep all names visible when a step has several models. Give each model one button. In the outdoor collection, open a paused player in a sheet and return to the same step. From other routes, open one paused player below the names. Reset it when the reader selects the other model. Match each [study](Luchina/Resources/StudySources.json) to the exact bundled step. Hide it on a regional replacement, a change of source or a withdrawal.

The [Safety examples](docs/guide-scenes/README.md) section adds 15 studies. Use a section view to expose contact inside an object. Keep a fixed reference in view when a route changes or water rises. Mark only the part of the path that the person has travelled. Compare conditions at the same point in the movement. Use fictional shapes for private details. Leave the decision to the reader when a model cannot verify an identity, a diagnosis or a safe outcome.

Group the 81 [home, camp and roadside studies](docs/guide-scenes/README.md#home-camp-and-roadside) by source guide. In the gallery, keep the title, scope and full step in the selected guide language below the player. Use the interface language for the gallery model, controls and comparison. Change the condition at the current pose. For example, in the stove model, keep the hinge fixed and move the log through the opening before the door closes. In the road model, change the vehicle count and direction in the diagram together. A heat cue, a report symbol and a clock cannot confirm a temperature, a sent message or permission to leave.

In the 88 [outdoor studies](docs/guide-scenes/README.md#snow-water-and-natural-hazards), keep a shore, trunk, ground layer or landmark fixed. Separate drift from the movement of the person. Show where the hands take the load and where they let go. Keep a contact shadow on the support surface as a foot lifts. In a cutaway, show which material moves and which part stays in place. Show signal intervals on a silent strip without flashes. A drawing cannot predict an escape path, load capacity, time to rescue or a safe water level. Keep all values and conditions in the source step.

For [care, search and personal safety](docs/guide-scenes/README.md#care-search-and-personal-safety), show the condition for an action as well as the action. Keep the exit, support or contact surface in view. A link shows an option. It must never imply a reply, consent, dispatch or arrival. For a private step, use anonymous figures, blank sheets and opaque screens. Keep private images on the example device. Never replay an assault. Show the complete source step under the model in review mode.

For [hands and objects](docs/guide-scenes/people/README.md#hands-and-objects), show which surface carries the load. Keep the length of each finger segment constant. Close the pads on the object before it moves. Keep the support still when the other hand slides a cover or lifts a dressing. When contact is unsafe, keep a visible gap. Show force through the response of the object or the material. The model cannot measure force. Keep the same point on the timeline when the reader changes conditions.

Start with the [viewer test for the step](docs/ROADMAP.md#phase-4-guide-coverage). The reader must be able to trace a cause, find a contact or distinguish two outcomes. When the outcome depends on a choice, let the reader compare it without changing real data. Keep a result unknown until the example supplies the missing evidence. Do not use a countdown, a check mark or a moving decoration to imply success.

Use a three-quarter view with an orthographic camera. Keep the full movement in view at the initial scale. Use soft light, rounded edges and a neutral background. One fixed studio light gives each scene the same look on every iPhone. Mark the active part with amber and a change of shape or position. Do not dress a person in amber. Make the people of a scene different in sex, age, face and hair, so that a reader can tell them apart at once. Give them calm, friendly faces with clear eyes, large simple locks of hair and loose clothes. Loose cloth must not hide the hands or the place that they touch. Use light skin for each person because it is easier to see on the screen. Give the helper a warmer tone than the patient so that the hands stay clear on the face and the chest. Use matte cloth with soft folds and calm colors, and give each person in a scene a different shirt. In the dark appearance, use a gray mat so that the scene does not glare at night. With Increase Contrast, make pale parts darker on the light background and dark parts lighter on the dark background. Reserve Liquid Glass for the controls. Give the model more space in the gallery. Keep its view compact inside a guide.

Start with a still view. Let the user play, pause, replay, slow down or move to a specific position. Drag horizontally to rotate and pinch to zoom. Use **Highlight moving parts** beside the viewpoint menu. A tap on the view changes nothing. The highlight shows moving parts and the skin of the person who acts in amber. All other parts become neutral. The patient stays neutral when only a helper moves them. Put the playback controls directly below the caption so that the tab bar does not cover them. Show the same parts throughout the motion, including when the user pauses. Offer viewpoint and zoom buttons, and a way to reset the view. Preserve progress when the view changes.

Give each public example its own key poses in [SceneTimeline.swift](Luchina/Features/Visualizations/SceneTimeline.swift). A pose sets a caption, the time to reach it and the pause. Bring all parts to rest in each pose. The caption changes when the motion to its pose starts, so give the reader about a second for each 20 characters. Reserve the height of the longest caption. With Reduce Motion, offer the poses as buttons. The internal examples keep three positions: the start, middle and end. Keep descriptions and controls in SwiftUI for VoiceOver and Dynamic Type. Stop playback when the example goes out of view or the app becomes inactive.

### Model library

- For each part, include its full travel in the camera frame. Project these bounds into the selected view before playback. Use the same frame for both reply examples. Leave space for movement without changing the camera scale as the reader moves the slider.
- Define the outline of a round part in [SceneDrawing.swift](Luchina/Features/Visualizations/SceneDrawing.swift). Trace height from bottom to top and measure radius as a fraction of the outer radius. Return along the inside of a hollow part. The [mesh builder](Luchina/Features/Visualizations/SceneMeshes.swift) keeps the bore open, splits sharp edges and shares the same geometry between parts of a similar radius. It rounds a shallow bend in the outline of a solid part and keeps an upright wall straight. It selects the number of segments from the largest radius of the part during the motion. Keep each scene below 300,000 triangles.
- Draw the base first and the detail after it. Where flat faces of different colors share a plane, the renderer puts the part drawn later above the other to prevent flicker. If parts have the same color, separate their faces in the scene.
- Use [surface finishes](Luchina/Features/Visualizations/SceneMaterials.swift) to distinguish metal, glass, rubber, fabric, wood and skin. Keep bright highlights small enough to see the shape through them. Keep the lens transparent so the reflector remains visible. Use a soft contact shadow at each support. Move it with the object and keep it on the receiving plane. The main light casts shadows onto other parts.
- In the [human models](Luchina/Features/Visualizations/HumanScenes.swift), keep the soles on the platform and rotate each finger segment around the previous joint. When two people pass a case, keep the first grip closed until the second person grasps both rails. Check the hold from above. A side view can hide a gap between a palm and the handle.
- For [body movement](Luchina/Features/Visualizations/BodyStudies.swift), set the support and wrist target first. Solve the elbow position with the fixed arm lengths in [`AdultFigure`](Luchina/Features/Visualizations/HumanScenes.swift). The shoulder can move a short distance towards a hand beyond the straight arm. If the hand is still too far, move the person. Move the elbow with the load to keep the wrist aligned. When the fingers change to an almost opposite direction, turn the hand as one frame with `simd_slerp`. Give a full turn of the hand at least 0.15 seconds at normal speed. For [hand movements](Luchina/Features/Visualizations/HandStudies.swift), align the fingertip or knuckle with the contact surface before the mechanism moves. When [people walk together](Luchina/Features/Visualizations/PairStudies.swift), keep each supporting foot fixed until the other foot lands. Use a second view to check any contact hidden by a person or object.
- In [Body movements](docs/guide-scenes/people/README.md#body-movements), show the support that takes the load. For a crawl, keep the supporting hand and opposite knee in view. For a slide, show both soles against the ground. For a necessary jump clear of a vehicle, show the gap to the sill before the feet land. After a fall, keep the initial check separate from the example of getting up without injury.
- For a change of posture, keep the support visible while the person moves. For a symptom or location, keep the body still if movement would imply a test. Use a fixed reference to compare eyelids, arm height or the position of the chest. The viewer must be able to distinguish a marker from a wound or an instruction to touch the body.
- In [Working together](docs/guide-scenes/people/README.md#working-together) and the two comparisons in **Body movements**, keep the camera and the playback position when the viewer compares situations. Stop motion when the viewer changes the switch. Include both paths in the camera bounds. Keep the same mesh order for a different expression, posture or object. Apply the time curve once per movement so that the hands reach the support before the load moves.
- Show how a person carries weight through visible contacts. Keep the feet on the floor until the next step, the pelvis level on a seat and the knees on their pads. When the purpose is observation or a conversation, show the direction of the gaze and leave a clear space between the people. Use a schematic view if an external view hides a contact.
- For a [story with people](Luchina/Features/Visualizations/SceneStory.swift), give the key poses and let the shared code set the order of the parts. The eyes and the head start first, then the trunk, then the arm and the hand. A person who kneels moves one knee after the other. Give each step a `point`, the place where it happens. The helpers look at it. Choose the focus so that no other body is between the camera and this point. For compressions, use a near view from the side.
- In a pause, the helpers in a story breathe, blink and move their weight a little. The patient stays still. These movements use their own clock. They do not change the playback position. With Reduce Motion, they stop.
- For [two adults](Luchina/Features/Visualizations/RecoveryStudies.swift), carry the end pose of each step into the next one. Keep the helper on both knees. Follow the contact at the cheek through the turn. Show the conditions for this example in each view.
- Use separate head, trunk and limb proportions for the [school-age child](Luchina/Features/Visualizations/ChildStudies.swift) and the [infant](Luchina/Features/Visualizations/InfantStudies.swift). Keep the back of the child's head on the support as the chin moves. For the infant, follow the hand, forearm and thigh as a chain of supports. Keep the head with the trunk as the hands change position. Separate examples that have different starting conditions.
- In the three human previews, **Show joint motion** pauses playback at the selected pose. Keep the camera, scale, supports and held objects in place. Use the same joint positions for the outer surface and the [motion diagram](Luchina/Features/Visualizations/HumanJoints.swift). Keep both views available with Reduce Motion.
- Show the eight wrist bones, five metacarpals and fourteen phalanges in the hand study. Use a simpler diagram for the whole body. The bands show the volume of the chest and the curve of the spine. Their count has no anatomical meaning. The diagrams do not indicate force or prescribe a movement.
- Use the same fictional [participants](Luchina/Features/Visualizations/MeetingPlanScenes.swift) on the plan and in the [status examples](Luchina/Features/Visualizations/StatusScenes.swift). Identify each person by hair and clothing. Keep the portrait separate from the message so it does not imply delivery.
- In the [equipment models](Luchina/Features/Visualizations/InstrumentScenes.swift), check the inside diameter, clearance, axis and order of travel. Show the spring expanding as the cap comes off. The compass scale and housing turn together. The needle and the external north mark stay fixed.

## Shared controls and states

Keep reusable controls in [Components.swift](Luchina/App/Components.swift).

- `DetailLabel` groups its title and detail for VoiceOver. Use `LabeledContent` for a value and label. Let names, addresses and times wrap.
- `EntryField` keeps a visible label after entry. Show units, limits and required fields where needed. A prompt supplies no value. `Editor` keeps the draft after a failed save and lets the user retry.
- `UnlockView` explains which data will become available. Show progress and allow a retry. Hide names, addresses, quantities and status history while locked.
- Use `ContentUnavailableView` for an empty diagram or search. Keep landmarks without coordinates in the list.
- Before completion, show the number of known categories. After completion, show progress toward the target. Distinguish a known zero from a missing estimate. Keep the date and units near the value.
- Distinguish an idle check, a pending check, a response, no response and insufficient evidence. Show hosts and the IP disclosure before the request.
- Distinguish a local check-in from an SMS draft. Never promise delivery or emergency assistance.

## Supply actions

When a category has a daily rate and no batch, show Add batch. Open the batch form with that category and its unit. The accessibility hint must describe the same action. After a change in household size, show Check daily use until the user confirms the individual rates. Keep saved purchases and their prices visible. Mark the uncovered quantity as a separate shortfall. Show the same quantities in the share preview, except for purchases already marked as bought.

## Medicine cabinet

Keep the household estimate in Daily needs. Open the private package list separately from Supplies. Use a searchable list, native forms and a destructive confirmation for removal. Show the source image with the proposed lines. Keep picture retention off until the user selects it. Show both values before replacement. The outage list puts the storage place and conditions next to the package name. Use text and symbols for warnings. Keep Urgent below the scrolling form in editors. It must not cover any field.

## Interface review

Check both appearances on a compact iPhone and a Pro Max. Test long translations and accessibility text sizes. Keep primary targets at least 44 × 44 points and keep the last row clear of the bottom bar. Use VoiceOver to check heading order, selected options, fields, coordinate labels and step changes. Hide decorative symbols from speech. Follow the [verification scenarios](docs/TESTING.md) for offline, locked and failure states.
