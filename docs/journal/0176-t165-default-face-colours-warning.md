# 0176 - T-165: a startup warning for a Customize-saved `default` face with colours

- **Date:** 2026-12-07
- **Commits:** the commit naming T-165 (`lisp/init-ui.el`, `init.el`,
  `test/init-ui-test.el`)
- **Tier:** 2
- **Decisions:** D-220
- **Done when:** (the row, agreed with the plan 2026-12-07) (1) after `custom.el` loads, a
  `user` spec for `default` with `:background`, `:foreground` or `:inverse-video` gives
  one `display-warning` at `:warning` naming `custom-file`, the attributes and the fix;
  (2) no warning when the spec sets only font attributes or there is none; (3) ERT
  tests for (1) and (2) with a temporary `custom-file`; (4) `make test` passes on the
  Mac. **Status:** met.

> Plain English for a reader who does not read Emacs Lisp fluently: why a dark theme
> once kept a white text area, and how Emacs now says so at startup.

## What + why
`M-x customize-face default`, used to pick a font, saves every attribute of the face,
its colours too. A face saved with Customize wins over every theme (D-040's order), so
the owner's dark theme kept the light theme's white text area (2026-11-30, D-220). The
config now checks, once `custom.el` has loaded, whether the saved `default` face sets
`:background`, `:foreground` or `:inverse-video`, and warns:

    The 'default' face saved with Customize in ~/.emacs.d/custom.el sets :background,
    :foreground.  A face saved there wins over every theme, so the text area keeps
    these colours under any theme.  Fix: remove them from the 'default' entry of
    'custom-set-faces' in that file and keep the font attributes (D-220).

A warning, not an error: Emacs still starts (DESIGN 5 stops only for a missing module
or package).

## Concepts (Emacs Lisp) explained
- **Where Customize keeps a saved face**: `custom-set-faces` records each face's spec
  under the `user` theme in the face symbol's `theme-face` property, a list of
  `(THEME SPEC)`; the check reads the `user` entry, not the face's current colours
  (which a theme also sets).
- **A face spec's two shapes**: each entry is `(DISPLAY . PLIST)` or the older
  `(DISPLAY PLIST)`; the check reads both, and every display's entry.
- **`display-warning`**: shows the text in the `*Warnings*` buffer at the given level;
  the tests replace it for their duration to collect the warnings.

## Key files walked
- `lisp/init-ui.el` - `emacs-cpp-ui--saved-default-colours` (the attributes),
  `emacs-cpp-ui-check-default-face` (the warning).
- `init.el` - the call right after `(load custom-file nil t)`.
- `test/init-ui-test.el` - `init-ui-test--check-with-custom-file` (a temporary
  `custom-file` with a `lexical-binding` cookie, which Emacs 31 asks for; the saved
  specs put back afterwards); `init-ui-default-face-colours-warned`,
  `init-ui-default-face-font-only-not-warned` (also that `init.el` calls the check after
  the load).

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** Customize writes the face through `custom-set-faces`, which records it
  under the `user` theme. **Would break if:** a `custom.el` set the face with
  `set-face-attribute`; that is not Customize's form and is not checked.
- **Risk:** a `default` face with colours chosen on purpose warns at every start; the
  fix is to drop them (D-220 names no opt-out).

## How to verify
- `make test` on the Mac: 242 tests, 0 unexpected, 2 skipped.
- By hand: `M-x customize-face RET default RET`, set a background, Save; restart Emacs:
  the `*Warnings*` buffer names `custom.el` and `:background`.
