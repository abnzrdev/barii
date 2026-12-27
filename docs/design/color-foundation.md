# Barii design colors — palette v1

The authoritative semantic color file is [`docs/assets/barii-colors.css`](../assets/barii-colors.css). The landing page imports it directly. Future Flutter work should map the same semantic roles into `BariiTheme` and verify both reader modes before changing a released app. The current Dart theme is intentionally untouched in this milestone.

## Source and decision

[Robi Colors palette 960](https://colors.robi.work/#p960) contains `#2B2823`, `#8FA691`, `#D4CEAA`, `#F9FADC`, and `#CC3917`. Robi's source uses the 992-entry `nice-color-palettes/1000.json` collection and 1-based deep links; the palette was selected from that dataset. Its muted sage and earthy neutral inspired this refinement. Barii retains its original warm paper/olive ink, dark reading canvas, and soft annotation highlight. Do not import the literal yellow-green background or saturated red from the reference: the existing theme is calmer and the adapted text pairs are more readable.

## Token semantics

- Paper: reading canvas. Surface: raised panels, dialogs and cards. Muted surface: secondary controls.
- Ink: primary text. Secondary ink: labels, metadata and supporting text.
- Action/on-action: primary buttons and high-emphasis links. Sage/on-sage: supporting state, selected fill or decoration. Never use white text on light sage.
- Highlight: genuine annotation state, with readable foreground. Danger: error text and warning icon, never color alone.
- Border: decorative separation. Focus: accessible keyboard indicator. Stronger control borders may use action when 3:1 contrast is required.
- Dark equivalents are explicit; do not merely invert the light palette.

## WCAG contrast, sRGB relative luminance

| Pair | Ratio |
| --- | ---: |
| Light ink on paper | 11.58:1 |
| Light secondary ink on paper | 5.78:1 |
| Light action on paper | 5.88:1 |
| Light action on white surface | 6.63:1 |
| Light ink on sage | 5.00:1 |
| Light ink on highlight | 10.72:1 |
| Light danger on paper | 5.70:1 |
| Dark ink on paper | 13.61:1 |
| Dark secondary ink on paper | 8.59:1 |
| Dark accent on paper | 6.28:1 |
| Dark ink on surface | 12.10:1 |
| Dark ink on highlight | 5.02:1 |
| Dark paper on primary | 12.34:1 |
| Dark danger on paper | 8.26:1 |

These checks are specific foreground/background pairs, not an accessibility certification. Verify actual states, large text, focus borders, and screen readers in each platform implementation.

## Design guidance

Reading is the product. Use the existing configurable serif reading text with restrained native sans-serif controls. Keep the reader clear: no page/bite totals, percentages or estimated time. Preserve offline reading, annotation offsets, typography, links, and library data. Contextual dictionary lookup should stay near the word where practical; a safe compact sheet may be needed for small touch screens. Double-tap lookup is a separate implementation milestone, not a currently shipped feature. Existing released gestures and settings must remain available.

## Landing media

The introduction film composites the two screenshots from the public v0.2.0-beta.1 release; it is not a live capture. The dictionary film uses an original explanatory illustration of verified release gestures; it is not captured app UI or a screenshot of an actual dictionary result. Replace/add runtime footage only after testing the next reader build. All captions are burned in; videos are silent.

## Recheck

Run `python3 docs/design/check_product.py` from the repository root. It verifies internal references, both video files, token import and 16 intended contrast pairs. Visual and runtime checks still require browsers.
