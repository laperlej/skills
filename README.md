# laperlej/skills

A [Claude Code](https://claude.com/claude-code) plugin marketplace holding reusable agent
skills extracted from real projects. Each skill is procedural: it tells an agent what to
do and pairs every rule with the failure it prevents, with a bias toward the silent
failures where a check passes while proving nothing.

The repository is both the marketplace and the plugin: `.claude-plugin/marketplace.json`
lists one plugin whose source is the repository root, and every skill lives under
`skills/`.

## Install

```sh
claude plugin marketplace add laperlej/skills
claude plugin install laperlej-skills@laperlej-skills
```

The first command registers the marketplace; the second installs the plugin, after which
its skills load automatically whenever a task matches a skill's description. Update later
with `claude plugin marketplace update laperlej-skills`, and remove with
`claude plugin uninstall laperlej-skills@laperlej-skills`.

## Skills

### `zellij-plugin-testing`

End-to-end testing of a [zellij](https://zellij.dev) plugin. A zellij plugin compiles to
`wasm32-wasip1` and runs inside zellij, so `cargo test` does not link and the only real
verification is to start a session, load the plugin, send input and read the screen back.

The skill covers starting a throwaway session under a pty, passing plugin configuration
through a layout file, clearing the one-time permission prompt, routing keys to the plugin
versus to zellij's own keybinds, and asserting on rendered cell attributes rather than
stripped text. It defers to [`tui-test`](https://github.com/microsoft/tui-test) for
terminal driving and tells the agent to install that tool's own skill
(`tui-test skill --add`) instead of restating its CLI.

## Layout

```
.claude-plugin/
  marketplace.json   marketplace manifest; one plugin, source "./"
  plugin.json        plugin manifest
skills/
  zellij-plugin-testing/
    SKILL.md
README.md
```

## License

MIT
