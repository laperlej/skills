---
name: zellij-plugin-testing
description: Drive and verify a zellij plugin end to end in a live zellij session. Use when testing, debugging, or automating any zellij plugin (a wasm32-wasip1 plugin that cannot run as an ordinary binary): starting a throwaway session under a pty, loading a plugin from a layout, sending keys to the plugin or to zellij keybinds, asserting on rendered cells, cursor or selection, or when a plugin test passes but proves nothing.
---

# Testing a zellij plugin

A zellij plugin runs inside zellij as WebAssembly. It has no host-side entry point, so
`cargo test` does not link (zellij's host functions are undefined off wasm) and
`cargo check` against the host target proves nothing about behaviour. The only real
verification is: start a session, load the plugin, send input, read the screen back.

Use [`tui-test`](https://github.com/microsoft/tui-test) as the terminal driver. It has to
be on `PATH` first: take the prebuilt binary for your target from
https://github.com/microsoft/tui-test/releases/tag/0.1.1, not from npm, where
`@microsoft/tui-test` is the Node bindings and declares no `bin` key.

Install its own skill once and follow it for CLI syntax:

```sh
tui-test skill --add
```

Do not re-document `tui-test` flags here or in your own test helpers; read them from that
skill so they cannot drift.

## 1. Build the plugin

Build for wasm and note the absolute path of the artifact; a layout cannot reference a
relative path reliably.

```sh
cargo build   # target set to wasm32-wasip1 in .cargo/config.toml
ls -l "$PWD"/target/wasm32-wasip1/debug/*.wasm
```

If the build fails with `can't find crate for 'core'`, a non-rustup `rustc` (Homebrew,
distro) is earlier in `PATH` and has no wasm std. The error names neither the toolchain
nor `PATH`. Re-run as `rustup run stable cargo build`.

## 2. Start a throwaway session under a pty

```sh
TERM=xterm-256color script -q /dev/null zellij --session test -n /abs/path/test.kdl &
```

- Without a pty wrapper (`script`, or tui-test's own spawn) zellij refuses to start or
  renders nothing readable.
- `zellij -s NAME -n layout.kdl` **creates** a session from a layout.
  `--session X --layout Y` **attaches** and fails when the session does not exist. Pick
  the create form for a fresh test or the run aborts before any assertion.
- Use a session name unique to the test run and kill it in teardown
  (`zellij delete-session <name> --force`). A leftover session from a previous run gets
  attached to instead of created, so the test runs against stale plugin code.

## 3. Load the plugin from a layout file

Plugin configuration reaches a plugin **only** through a layout. There is no CLI flag for
it, so a test that sets options any other way silently tests the defaults.

Put every KDL child node on its own line:

```kdl
layout {
    pane {
        plugin location="file:/abs/path/to/plugin.wasm" {
            some_option true
        }
    }
}
```

Written inline as `{ some_option true }`, the node fails to parse. Zellij does not abort:
it leaves the session showing something else, usually the startup tip pane. Assertions
then run against the wrong surface and report a plausible-looking failure that has
nothing to do with the plugin.

Guard against that: before asserting anything, wait for a string the plugin is known to
render and fail the test if it does not appear. Never assume the pane you read is the
plugin's.

## 4. Clear the permission prompt once

On first load of a given plugin URL, the pane shows `Allow? (y/n)`. Answer `y`.

The grant is cached per plugin URL, so later runs skip the prompt. A test that
unconditionally waits for `Allow?` hangs forever on the second run. Make the prompt
optional: answer it if it appears within a short timeout, otherwise continue.

Changing the wasm path (debug vs release, a copy under a new name) makes a new URL and
brings the prompt back, so do not hard-code "no prompt" either.

## 5. Send input down the right path

Input and output take different paths, and using the wrong one looks like a no-op rather
than an error.

| Target | How to send | Why |
|---|---|---|
| Keys the plugin handles (`j`, `k`, digits, `Enter`) | `zellij action write-chars <s>` | Writes into the focused pane, which the plugin reads. |
| Zellij keybinds (e.g. a `LaunchOrFocusPlugin` binding) | real terminal input: `tui-test key press alt+o` | The zellij client consumes keybinds before any pane sees them, so `write-chars` can never trigger one. |

- `tui-test key` requires its subcommand. A bare `tui-test key j` writes nothing and
  reports nothing: no error, no output, a test that appears to pass.
- Do **not** use `zellij action launch-or-focus-plugin` in a test. It hangs and never
  returns, taking the whole run with it. Trigger the keybind as terminal input instead.
- Special keys (`Esc`, `Tab`, arrows) go through `tui-test key press`, not `write-chars`,
  which would deliver their literal characters.

## 6. Read the screen back with cell attributes, not text

`zellij action dump-screen <file>` strips every escape byte. It records which rows exist
and nothing else.

This matters because selection, cursor and highlight in a plugin are usually a background
colour, not a character. Against `dump-screen` the cursor is invisible: a test that moves
the cursor and diffs the dumped text sees identical output in the pass and fail cases, so
it passes while proving nothing. Never assert on cursor, selection, focus or any colour
state from `dump-screen`.

Assert on per-cell attributes instead. `tui-test cells` returns `bg`, `fg`, `bold` and
`inverse` per cell for a region; the selected row is the one whose `bg` is not `default`.
Get the exact invocation from the tui-test skill.

Keep `dump-screen` only for what it can actually answer: which text rows are present, in
what order.

## 7. Every keystroke test needs a positive control

If input goes nowhere, most assertions still hold: the screen simply did not change, and
an "expected state unchanged" check passes. Pair every input assertion with a keystroke
whose effect is visibly different, and fail the test when that effect does not appear.

Without a control you cannot distinguish "the plugin behaved correctly" from "the key
never arrived".

## 8. Plugin API facts that break tests

- `Event::Visible` may never fire. Do not write a test, or plugin logic, that waits on it.
- `Event::SessionUpdate` is event-driven, not periodic. Nothing arrives while the session
  is idle and a burst arrives when tabs or panes change. A test that waits for an update
  without causing one times out.
- A plugin instance's identity includes its configuration. Two keybinds pointing at the
  same wasm with different options produce two independent instances, each with its own
  state. Asserting on one after driving the other reads a stale pane.
- `LaunchOrFocusPlugin` focuses the tab holding the existing instance, which moves focus
  away from the tab under test. Add `move_to_focused_tab true` to bring the plugin to the
  current tab instead.
- Anything a plugin derives from a rebuilt collection (index maps, shortcut tables) must
  be rebuilt in the same pass. Appending instead leaves the first render's mapping live
  and silently routes input to the wrong item: no crash, no log, wrong result. Cover
  shortcut maps with a test that rebuilds the underlying list first.
- Identifiers are not uniformly stable. In zellij, sessions key on name and panes on pane
  id, but a tab reports its **position**, so test state that must survive a tab move
  cannot key on a tab identifier.

## 9. Teardown

Kill the session and the pty wrapper even when the test fails, or the next run attaches
to a session running the previous build:

```sh
zellij kill-session <name> 2>/dev/null
zellij delete-session <name> --force 2>/dev/null
```
