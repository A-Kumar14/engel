# Design System

## Color
Monochrome. Follow the system appearance; there is no in-app appearance setting (HIG `dark-mode.md` › Best practices).
| Role | Value |
| --- | --- |
| Background | System background: white in light mode, black in dark |
| Text | `.primary`, `.secondary`, `.tertiary` (label colors) |
| Accent and primary actions | The label color: black capsule in light mode, white in dark |
| Cards and tiles | `.fill.quinary` |
| Globe signal (dots, fills) | `systemGreen`, `systemRed` |
| Globe signal as text | `greenInk` / `redInk` in `Tokens.swift`, darker in light mode for contrast |
- Green and red are signal colors only. Never as backgrounds, never on controls.
- No painted backgrounds under bars; let the scroll edge effect work.
- Constellation is the one always-dark screen: an immersive visualization, which `dark-mode.md` allows.

## Typography
- System font only (SF Pro), through SwiftUI text styles so Dynamic Type and Bold Text work. No bundled fonts.
- Hierarchy comes from text style, weight and color (`ink`, `inkDim`), not from letter-spacing or case.
- Weights: Regular and Semibold. Bold only for screen titles. Never Light, Thin or Ultralight.
- Title-style capitalization for buttons, menu items, navigation titles and tab labels (HIG `buttons.md`, `menus.md`). Sentence case for section headers, body text and footnotes. No all-caps, no tracking, no italics for emphasis.
- `.monospacedDigit()` for timers and counts that change in place.

## Spacing Scale
- `4, 8, 12, 16, 20, 24, 32, 40, 48, 64, 80, 120`

## Globes
- Each globe is a tile on Home: signal dot and name, the count, the latest fragment. Tapping zooms into the globe.
- No gradients, glows, particles or pulsing. Color is the dot.

## Type Hierarchy
| Role | Text style |
| --- | --- |
| Screen title | `.largeTitle.bold()` |
| Section or card title | `.title2.bold()` or `.headline` |
| Fragment text, reading text | `.body` (`.title3` when a single fragment is the focus) |
| Button label | `.headline` |
| Secondary line, metadata | `.subheadline` or `.footnote` in `inkDim` |
| Tags, timestamps, small labels | `.caption` |

## Buttons
System button styles only. No hand-drawn button backgrounds, borders or shadows.
- Prominent buttons set `.foregroundStyle(Color(.systemBackground))` on the label. The accent is the label color, so without it the label is white on white in dark mode.
- Liquid Glass only on the floating functional layer (bars, the bottom action row, sheets). Buttons inside scrolling content use `.borderedProminent` / `.bordered`.
| Use | Style |
| --- | --- |
| One primary action per screen (Save, Continue, Write) | `.glassProminent`, `.controlSize(.large)`, capsule |
| Secondary action next to it (Record, Stash, Back) | `.glass`, capsule |
| Toolbar actions | Plain `Button` / `Menu` in `.toolbar`; the system draws the glass |
| Small inline actions (tags, Add) | `.bordered`, `.controlSize(.small)`, capsule |
| Destructive | `role: .destructive` in a `Form`, `Menu` or alert |
| Tappable content (rows, cards, globe tiles) | `.plain` |
- Group neighbouring glass buttons in a `GlassEffectContainer`.
- Selection among a few options: a segmented `Picker`, or glass buttons where the selected one is `.glassProminent` with a tint.
- Navigation, titles and back buttons come from `NavigationStack`, never drawn by hand. Tabs are a system `TabView`.

## Motion
- System animations only: `.smooth` for layout and state, `.snappy` for small value changes.
- Counts use `.contentTransition(.numericText())`; symbols use `.symbolEffect` and `.contentTransition(.symbolEffect(.replace))`.
- Opening a globe uses the zoom navigation transition from its field.
- Respect Reduce Motion; the system animations above already do.

## Inputs
- Editable fields use `.body` and system text field styles.

## Cards
- Background `.fill.quinary`, corner radius 22, padding 16. No borders, no shadows, no glass.
