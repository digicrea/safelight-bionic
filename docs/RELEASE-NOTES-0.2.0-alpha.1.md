# SafeLight Bionic 0.2.0-alpha.1 — development draft

**Status:** not released; end-to-end testing pending
**Target component version:** 0.2.0
**Branch:** `feature/basic-adjustments-0.2.0`

## Planned addition

This development branch adds the MCP tool `safelight_basic_set_adjustments`, scoped specifically to SafeLight's **BASIC** panel.

Supported controls:

- Exposure
- Contrast
- Highlights
- Shadows
- Whites
- Blacks
- Texture
- Clarity
- Dehaze
- Vibrance
- Saturation

Example request:

```text
Exposure +1, Contrast +1.5, Saturation +2
```

## Behaviour and safeguards

- Applies to the one photograph currently open in SafeLight's Develop module.
- Changes only controls explicitly supplied in the request.
- Does not control White Balance, Detail, Effects, HSL or other panels.
- Supports target values (`set`) and explicitly requested relative changes (`adjust`). A signed value alone is interpreted as a target.
- Preserves finite decimal values; does not round to the slider's UI step.
- Validates all requested values and ranges before writing any values.
- Commits one complete request as one SafeLight history step, so it can be undone.
- Does not modify original photo files.

## Implementation status

The MCP tool, Bridge command validation and SafeLight extension handler have been added to the development branch. The existing protocol envelope remains version 0.1; the component version is 0.2.0.

## Validation still required

- Python syntax and MCP tool schema checks.
- SafeLight extension load and listener start on the ThinkPad.
- One command changing Exposure, Contrast (including a decimal such as 1.5) and Saturation together.
- Verification that the Develop controls display the exact requested values.
- Verification that unspecified BASIC controls remain unchanged.
- Verification that White Balance, Detail and other panel values remain unchanged.
- Verification that all changes form one Undo step and that Undo restores the previous values.
- Error tests for no active photo, unsupported parameter, invalid type and out-of-range values.
- Auto Tone regression test to confirm the existing 0.1.0 functionality remains intact.

**Do not tag or publish this draft as a release until the runtime tests above have passed.**
