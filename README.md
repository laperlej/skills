# laperlej/skills

A [Claude Code](https://claude.com/claude-code) plugin holding agent skills extracted
from real projects. Each skill is a procedure: it states what to do, and pairs every rule
with the failure that rule prevents.

The repository is both the marketplace and the plugin. `.claude-plugin/marketplace.json`
lists one plugin whose source is the repository root, and every skill lives under
`skills/`.

## Skills

- **`zellij-plugin-testing`** fires when you test, debug or automate a
  [zellij](https://zellij.dev) plugin: starting a throwaway session under a pty, loading
  the plugin from a layout, sending keys, and asserting on rendered cells rather than on
  stripped text.
- **`herdr-plugin-testing`** fires when you test, debug or automate a
  [herdr](https://herdr.dev) plugin: isolating a throwaway server from the session you
  work in, triggering the plugin's keybinding, faking agent states, checking what happens
  with two clients attached, and recording a demo.
- **`github-readme-media`** fires when you put a screenshot, GIF or demo video in a
  GitHub README, issue or PR without a browser. Its `scripts/upload.sh` uploads to the
  same `user-attachments` storage as the web editor's drag-and-drop, the only place a
  README video plays inline.
- **`blog-post-review`** fires when you review a draft blog post before publishing, or
  ask about its title, slug, meta description, social card, or where to submit it. It is
  ordered by what moves traffic for a developer post: title and first screen first,
  keyword placement last.
- **`writing-for-humans`** fires whenever the agent writes prose for a person: commit
  messages, pull request descriptions, docs, Slack or chat messages, and replies to a
  request. It names the reader first, puts plain words before identifiers, cuts what the
  reader won't act on or already knows, and checks long text with a reader who has none
  of the context.

## Install

```sh
claude plugin marketplace add laperlej/skills
claude plugin install laperlej-skills@laperlej-skills
```

Then restart Claude Code.

## Use

Nothing to invoke. Claude reads each skill's `description` and loads the skill when the
task matches, so "review this post before I publish it" or "my zellij plugin test passes
but proves nothing" is enough.

To check what is installed:

```sh
claude plugin list
```

Update with `claude plugin marketplace update laperlej-skills`, remove with
`claude plugin uninstall laperlej-skills@laperlej-skills`.

## Layout

```
.claude-plugin/
  marketplace.json   marketplace manifest; one plugin, source "./"
  plugin.json        plugin manifest
  icon.png           1024x1024
skills/
  zellij-plugin-testing/SKILL.md
  herdr-plugin-testing/SKILL.md
  github-readme-media/SKILL.md
  github-readme-media/scripts/upload.sh
  blog-post-review/SKILL.md
  writing-for-humans/SKILL.md
README.md
```

## License

MIT
