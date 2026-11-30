# iOS feedback and UI conventions

Research notes, Nov 29, 2026. Feeds `/docs/design-system.md`. Sources at the bottom; confidence noted where a claim isn't from Apple.

## What Apple says

**Typography** (HIG, Typography)
- Use the built-in text styles. They give hierarchy and Dynamic Type for free, including larger accessibility sizes and Bold Text.
- Minimize the number of typefaces. Mixing them "can obscure your information hierarchy."
- Avoid Ultralight, Thin and Light weights. Prefer Regular, Medium, Semibold, Bold.
- iOS default size is 17 pt, minimum 11 pt.
- In a running app the system font adjusts tracking at every size. Manual tracking is a mockup concern, not an app one.
- Layouts must adapt to every text size. Test with Larger Accessibility Text Sizes on.

**Haptics** (HIG, Playing haptics)
- Use system patterns for their documented meaning. Don't repurpose one.
- Keep a clear cause and effect, and use it consistently.
- Pair haptics with visual feedback, matching intensity and sharpness.
- Avoid overuse. "Often, the best haptic experience is one that people may not be conscious of, but miss when it's turned off."
- Prefer short haptics for discrete events.
- Make haptics optional.
- Haptics can disrupt the camera, gyroscope or microphone.
- Standard controls (switches, sliders, pickers) already play haptics. Don't add a second one.

The three iOS families: **notification** (success, warning, error) reports the outcome of a task; **impact** is a physical metaphor, like a view snapping into place; **selection** is for a value that's changing.

## What well-regarded apps do

- System behavior is the reference most apps copy: a tick at each step of the volume slider and a firmer one at the end, a medium impact on toggles, a warning on shake to undo, a selection tick in the special-character drawer, a medium impact when a list row lifts to reorder. (UX Collective, Haptique; medium confidence, from 2021.)
- Design roundups for 2026 treat subtle springs and haptics on commit as table stakes, not polish. They cite Things 3, Flighty, Linear and Streaks as the bar. (Gummble; low confidence, no per-app detail.)
- Journaling apps get praised for restraint. Reviewers single out Apple Journal's "visual restraint" and Day One's typography and spacing, and none of them mention haptics. In this category the writing surface matters more than feedback. (AppsTested, bestjournalingapps.com, MacStories.)
- In iOS 27, Liquid Glass was toned down: less default transparency, with an emphasis on legibility. The apps Apple featured (Fantastical, Carrot Weather, AllTrails, Trello) use glass for tab bars, toolbars and floating search, and keep content solid. (Wikipedia, MacRumors.)

## What this means for Engel

**Typography: done in this pass.** System text styles only. No bundled fonts, all-caps, tracking or italic emphasis.

**Haptics: proposed, not built.** Use SwiftUI `sensoryFeedback`.

| Event | Feedback | Why |
| --- | --- | --- |
| Picking green or red on the sort screen | `.selection` | A value changing |
| Saving a sorted fragment | `.impact(weight: .light)` | Neutral confirmation, the same for red and green |
| Control sort (mine / not mine) | `.selection` | A value changing |
| Filter chips | `.selection` | A value changing |
| Starting a voice recording | `.impact(weight: .medium)` | Physical start, played before the mic opens |
| Stopping a recording | `.impact(weight: .light)` | Physical stop |
| Mic denied, save failed | `.error` | A failed outcome |
| Confirming delete everything | `.warning` | A destructive outcome |
| Examen closes | none | No reward loop |
| AI question, hypothesis, letter arriving | none | Nothing AI-generated should feel like an event |

Rules for Engel:
- **Never use `.success` for sorting.** A success tick on green and nothing on red would quietly reward one globe. That breaks "never moralize."
- Don't add haptics to native `Toggle`, `Picker` or `Slider`. They already have them.
- Add a Haptics switch in Settings, on by default.
- Play the record-start haptic before the audio session starts, so it isn't picked up in the recording.

**UI conventions worth adopting next** (not done; each one fixes a bug from the tap-through):
- Replace the custom floating `GlassNavBar` with a system `TabView`. In iOS 27 it gets Liquid Glass, standard haptics and accessibility for free.
- Use a system `NavigationStack` title and toolbar in Settings and the detail screens, in place of hand-drawn headers and back buttons.
- Build Settings as a `Form` / inset-grouped `List`.
- Add `.scrollDismissesKeyboard(.interactively)` and a keyboard toolbar Done button on Write.
- Keep the globes and the sort surface custom and solid, as the build spec says.

## Sources

- [Apple HIG: Typography](https://developer.apple.com/design/human-interface-guidelines/typography)
- [Apple HIG: Playing haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics)
- [Create with Swift: sensory feedback modifier](https://www.createwithswift.com/providing-feedback-sensory-feedback-modifier/)
- [UX Collective: Haptique, a guide to haptic feedback](https://medium.com/design-bootcamp/haptique-a-guide-to-haptic-feedback-53d17e91b7f7)
- [Gummble: Best iOS app design inspiration 2026](https://gummble.com/inspiration/ios)
- [AppsTested: Best journaling apps 2026](https://appstested.com/best-journaling-apps/)
- [Apple Journal vs Day One 2026](https://bestjournalingapps.com/blog/apple-journal-vs-day-one/)
- [MacStories: Apple's Journal app](https://www.macstories.net/reviews/apples-journal-app-journaling-for-all/)
- [MacRumors: Liquid Glass design gallery update](https://www.macrumors.com/2026/04/06/apple-liquid-glass-design-gallery-update/)
- [Wikipedia: Liquid Glass](https://en.wikipedia.org/wiki/Liquid_Glass)
- [Apple Design Awards 2026](https://www.apple.com/newsroom/2026/06/apple-reveals-winners-of-the-2026-apple-design-awards/)
