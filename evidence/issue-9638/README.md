# Evidence for trycua/cua#9638

Sanitized artifacts from a KDE Plasma 6.8.4 / KWin 6.8.4 (Wayland) reproduction on Fedora 45 with Cua Driver 0.73.7 and the Cua KWin helper (protocol 2), 2026-12-15.

- `group1-final.png` — final KWrite text after the 8-call "user moving the physical mouse" group: `base:A0-R1-R2-R4-R5-R6-R7-R8-` (the `R3-` characters are missing). A Cua virtual cursor is visible.
- `group2-final.png` — final KWrite text after the 8-call "no user input" group: `base:A0-S2-S3-S4-S5-S7-S8-` (`S1-` and `S6-` missing). A Cua virtual cursor is visible.
- `trial-log.csv` — sanitized per-call log: group, token, tool exit/result, whether the token was present in KWrite, whether the physical pointer moved, active-window sequence and timing.

Both groups used foreground `type_text` of 3 ASCII characters to an inactive KWrite window with Firefox as the previously active window. All 16 calls reported success. The full-screen recordings are not published because they contain unrelated desktop content; these PNGs are cropped to the KWrite editor area only and the CSV contains no credentials or personal data.

Related issue: https://github.com/trycua/cua/issues/9638
