# Local patches vs upstream `3d3f/ii-sddm-theme`

This fork tracks upstream `https://github.com/3d3f/ii-sddm-theme` and adds the
divergences below. Run `git fetch upstream && git merge upstream/main` to pull in
new upstream releases.

| File | Change | Reason |
| --- | --- | --- |
| `Main.qml` | Keeps animated WebP/GIF backgrounds; video backgrounds use the static placeholder unless explicitly opted in (`PlayVideoBackground`, default false) | The QtMultimedia FFmpeg H.264 decoder crashed the greeter during login teardown on the laptop; live video remains opt-in |
| `Components/UserButton.qml` | Always-visible dropdown; appends an **"Other user"** row after `userModel`; `selectionChanged()` / `accepted()` signals; guards `lastIndex` and falls back to "Other user" when SDDM scans zero accounts | User list stays a dropdown; "Other user" reveals the free-form username field; a broken SDDM user scan no longer leaves a blank selector |
| `Components/InputLogin.qml` | Extra username `TextField` above the password field, shown only for "Other user"; login uses the typed name in that case, the dropdown selection otherwise; trim/lowercase rules preserved | Allow authenticating arbitrary usernames without giving up the dropdown |
| `Components/Input.qml` | Wires `selectUser` selection/accepted signals to focus the active field | Keyboard focus follows the chosen user source |
| `Components/BatteryIndicator.qml` | New: shell-style "bar" battery pill (fill level, percentage number clipped inside, bolt while charging, error colour at ≤20%) polled from `/sys/class/power_supply` via `XMLHttpRequest`; hides itself when no battery is readable | SDDM exposes no battery API to QML; reading local files needs `QML_XHR_ALLOW_FILE_READ=1` in the greeter environment (set by end4-pC's `scripts/sddm/merge-sddm-conf.py`) |
| `Components/IILoginInterface.qml` | Battery pill between the password input and the system buttons, matching the pill row | Same battery readout in the ii login layout, without widening the login form on battery-less machines |
| `Components/WaffleLoginInterface.qml` | Battery glyph at the bottom-right, left of the layout/power buttons, in white; anchored at the root above the lock-screen layer | Mirrors the Windows lock-screen battery spot, visible before and after unlocking in the waffle layout |
| `Components/InputLogin.qml` | Password field, Password/PIN toggle and circular login button now share one pill block (focus/error border, no inner inset pill); toggle cycles password ↔ PIN (digits-only, numeric hint, same MaterialShape figures in both modes) and clears the field | The arrow button used to float in its own separate pill; one block reads as a single login field, and PIN entry no longer needs a full password keyboard |
| `Components/Waffle/PasswordField.qml` | Same cyclic Password/PIN toggle inside the field block (Fluent pin/password glyphs, digits-only in PIN mode) | Parity with the ii login field |
| `Components/Waffle/RevealButton.qml` | Removed `PropertyChanges` targeting the non-existent `passwordFieldPin` | Dangling upstream references; the field's own `echoMode` binding already handles reveal |
| `Components/UserButton.qml` | Button now toggles the popup; `CloseOnPressOutsideParent` replaces `CloseOnPressOutside`; arrow keys move the highlighted row | Pressing the button while open closed the popup on press and the click handler reopened it, so the dropdown could never be closed from its own button |
| `Components/Colors.qml` | Custom colour palette | Matches the rest of the desktop theme |
| `iiMatugen/sddm-theme-apply.sh`, `Matugen/sddm-theme-apply.sh`, `noMatugen/sddm-theme-apply.sh` | Video wallpapers build a 1280x720 30 fps H.264 proxy plus a poster placeholder and leave `PlayVideoBackground` at its default false (opt-in); `iiMatugen` also keeps the root-aware `run_root` helper | Poster/preview available for video wallpapers without starting the unstable FFmpeg decoder in the greeter |
| `Components/Settings.qml` + variant `Settings.qml` templates | Defaults synced to the live end4-pC theme choices: `cookie` clock, `dot` second hand, `hh:mm:ss`, quotes off, plus `digital_adaptiveAlignment` / `digital_font_family` used by `DigitalClock.qml` | A fresh install renders the same greeter parameters as the configured desktop |
| `setup.sh` | `sudo -n` for non-interactive setup | Allows the installer to run without prompting for a password |

Per-device generated files (`Components/Settings.qml`, `iiMatugen/Settings.qml`,
`noMatugen/Settings.qml`, `Matugen/Settings.qml`, `Themes/ii-sddm.conf`, and
`Backgrounds/*`) are **not** stored in this fork. They are generated locally and
preserved by the `end4-pC` installer (`install.sh:install_sddm_theme()`).
