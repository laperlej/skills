---
name: herdr-plugin-testing
description: Drive and verify a herdr plugin end to end against a throwaway herdr server. Use when testing, debugging, or automating any herdr plugin (a herdr-plugin.toml with actions, popups or panes): isolating a test server from the session you work in, linking the plugin, triggering its keybinding, faking agent states, asserting on rendered cells, checking multi-client behaviour, or recording a demo of it.
---

# Testing a herdr plugin

A herdr plugin is an ordinary program that herdr launches in a terminal pane or popup,
and it talks back to herdr over the socket API. Unlike a zellij plugin, it links and runs
natively, so unit tests work. Test it in three layers:

1. Unit tests for logic and rendering (`cargo test`, with ratatui's `TestBackend` or
   your framework's equivalent).
2. Socket tests that call the herdr API directly against a throwaway server.
3. End-to-end tests that drive a real herdr client: press the keybinding, read the
   popup back.

Use [`tui-test`](https://github.com/microsoft/tui-test) as the terminal driver for the
third layer. Read its own guide for CLI syntax (`tui-test skill`, or `tui-test usage` for
the cheatsheet) rather than copying flags into your helpers.

## 1. Never test against the server you are working in

If you run inside a herdr pane, herdr has set `HERDR_SOCKET_PATH`, `HERDR_PANE_ID`,
`HERDR_TAB_ID`, `HERDR_WORKSPACE_ID`, `HERDR_ENV` and `HERDR_BIN_PATH`. Every `herdr`
command you run, including the ones you meant for a test server, follows them to your
live session.

- `herdr server` refuses with "herdr server is already running" and prints your live
  socket. That is the good case.
- `herdr workspace create`, `plugin link` or `server stop` succeed, against your real
  session. `server stop` ends every pane you have open.

Start the test server with those variables removed and a throwaway home:

```sh
DEMO=$(mktemp -d)
isolated() {
    env -u HERDR_SOCKET_PATH -u HERDR_PANE_ID -u HERDR_TAB_ID -u HERDR_WORKSPACE_ID \
        -u HERDR_ENV -u HERDR_SESSION -u HERDR_BIN_PATH \
        HOME="$DEMO" XDG_CONFIG_HOME="$DEMO/.config" XDG_DATA_HOME="$DEMO/.local/share" \
        XDG_STATE_HOME="$DEMO/.local/state" ZDOTDIR="$DEMO" "$@"
}
isolated herdr server &                        # socket: $DEMO/.config/herdr/herdr.sock
h() { isolated HERDR_SOCKET_PATH="$DEMO/.config/herdr/herdr.sock" herdr "$@"; }
```

A named session (`--session`) is not enough isolation: installed and linked plugins,
their config directories and their enabled state are global to the user. Linking a
development plugin from a named session registers it in every session you have. Only a
separate `HOME` keeps the test plugin out of your real setup.

## 2. Prepare the throwaway home

A fresh home shows setup screens that sit on top of whatever you meant to test:

| Without | What you get |
|---|---|
| `onboarding = false` in `config.toml` | herdr's first-run dialog. Pressing Enter through it lands in Settings, not the workspace. |
| a `.zshrc` (or `ZDOTDIR`) | zsh's new-user wizard fills every new pane. |
| `[ui] window_title = "herdr: {workspace}"` | the default title is `{hostname}: {workspace}`, and tui-test draws it in screenshots and recordings. |

Put the plugin's keybinding in the same `config.toml`, then link the plugin:

```toml
onboarding = false

[ui]
window_title = "herdr: {workspace}"

[[keys.command]]
key = "prefix+f"
type = "plugin_action"
command = "my-plugin.open"
```

```sh
h plugin link /abs/path/to/plugin      # does NOT run [[build]]: build first yourself
cat > "$(h plugin config-dir my-plugin)/config.toml" <<'EOF'
# the plugin's own settings for this test
EOF
```

`plugin link` never runs the manifest's build steps, and nothing checks that the
commands exist. With the binary missing, the link succeeds, `plugin action invoke`
returns `ok`, and the keybinding silently does nothing. The only trace is in
`h plugin log list --plugin my-plugin` (`"status": "failed"`, `No such file or
directory`). Check that log whenever a key press shows nothing.

## 3. Drive a real client

```sh
tui-test --session t run --cols 110 --rows 30 --no-wait-ready \
    sh -c "env -u HERDR_SOCKET_PATH ... HOME='$DEMO' ... herdr"
tui-test --session t expect text "<a workspace label>" --timeout 10000
```

- Guard before asserting: wait for text the herdr UI is known to show, then for text your
  popup is known to render. Never assume the screen you read is your plugin's.
- A keybinding can only invoke a plugin **action**. To show a popup, the action calls
  `plugin.pane.open` (CLI: `herdr plugin pane open`). Test the whole chain from the key,
  not just the pane command.
- Send the prefix and the key as two separate presses: `key press ctrl+b`, then
  `key press f`. The client consumes them, so `pane send-keys` can never trigger a
  binding.
- A popup is not a pane. It has no pane id, is missing from `pane list` and `pane read`,
  and does not receive `HERDR_PANE_ID`. Read it from the client's screen.
- Commands in the manifest that contain a `/` (e.g. `bin/my-plugin`) resolve from the
  plugin directory; bare names resolve on `PATH`.

## 4. Replace the binary by rename

While a popup is open, its binary is running. `cp new bin/my-plugin` fails with
"Text file busy", and a build step that copies in place breaks a running popup. Stage the
file next to it and `mv -f` it into place, both in your test loop and in the plugin's
install script.

## 5. Read state, not text, for anything visual

Selection, focus and highlights are colours. `tui-test text` drops them, so a cursor test
that compares text passes whether the cursor moved or not. Use `tui-test cells` and
compare `bg`/`fg`.

Use `cells` also to learn what herdr itself draws before copying it. Herdr's sidebar
draws agent states with its theme's RGB colours (`●` working, blocked and done in
different colours, `○` idle, `·` no agent); read them rather than guessing glyphs.

Every keystroke assertion needs a positive control: a key whose effect is visibly
different. Without one, "nothing changed" passes for input that never arrived.

## 6. Fake agents instead of running them

```sh
h pane report-agent <pane_id> --source test --agent claude --state working
h pane report-agent <pane_id> --source test --agent claude --state blocked
```

- The state shows up in `workspace list`, the sidebar, and `agent_status` everywhere.
- `idle` after `working` reports `done` until something focuses that workspace, then
  `idle`. A test that sets `idle` and expects `idle` fails until it focuses the workspace.

## 7. API facts that break tests

- **API focus moves every attached client.** `workspace.focus`, `tab.focus` and
  `pane.focus` change the view of every client attached to the server. Clicking in
  herdr's own sidebar moves only that client. To see it, attach a second tui-test session
  to the same server and read both screens after your plugin switches. No API call
  targets a single client.
- `layout.apply` takes `tab_id` **or** `workspace_id`, never both
  (`invalid_target`). With `tab_id` it replaces the tab, and the replacement goes to the
  **end** of the tab list with a new id. To lay out a new workspace, replace its first
  tab before adding the others, or the first tab ends up last.
- A layout pane whose `command` exits closes, and the tab loses that pane.

## 8. Recording a demo

`tui-test record start out.gif` records without extra tools; `.mp4` needs `ffmpeg` on
`PATH`. Two things decide whether the recording looks like herdr:

- tui-test's default palette renders bright ANSI colours harshly (bright blue is
  `#0000ff`). Pass a `--config` file with a `[profiles.default.colors]` table (`black`,
  `red`, …, `bright_white`, `foreground`, `background`) set to herdr's theme, so the
  plugin's palette colours sit with herdr's RGB ones.
- Script the whole recording against the throwaway home from section 1: fixture folders,
  fake agents, typed queries with a short sleep per character. It can then be re-recorded
  after every UI change.

## 9. Teardown

Stop the throwaway server through its own socket and close the tui-test sessions, even
when the test fails:

```sh
tui-test --session t close
h server stop        # h() pins HERDR_SOCKET_PATH to the throwaway socket
rm -rf "$DEMO"
```

Check `h` before running `server stop`. Without the pinned socket, it stops the server
your own session runs in.
