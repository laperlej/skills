---
name: writing-for-humans
description: >
  Write prose a person can read once and act on: name the reader, put plain words before identifiers, keep one
  idea per sentence, cut what the reader won't act on or already knows, and check long text with a reader who
  has none of your context. Use whenever you write prose for a person rather than for a machine: commit
  messages and commit bodies, pull request descriptions, docs and READMEs, design notes and proposals, issue
  and ticket comments, Slack or chat messages, release notes, and replies to a request someone made of you.
---

# Writing for humans

Applies to any prose that leaves the session: commit messages, pull request descriptions, docs, design notes,
issue comments, Slack or chat messages, and replies to a request.

## The failure this prevents

Agents write for themselves: a reader who already knows the code, the incident and the last two hours of
conversation. Every known fact gets packed into each sentence, and the reader has to unpack it. The result is
accurate, dense and hard to read. Symptoms:

- **Too many ideas per sentence**, often with a clause wedged in the middle.
- **Mechanism before meaning**: the API parameter or file name comes before what the change does.
- **Details the reader won't act on**: limits, edge cases and internals that belong in the code.
- **Jargon as shorthand**: precise phrases nobody would say out loud ("authorizes tags on a create request
  against `ec2:CreateTags`").
- **No reader in mind**: written to be complete, not to be understood.

## Before any prose leaves your hands

1. **Name the reader and what they need to come away with.** A maintainer reading `git log` needs what changed
   and why it matters, in two breaths. A reviewer needs what to check. An on-call engineer needs what to do.
2. **Plain words first, identifiers second.** Say what happens in everyday words, then name the API, file or
   flag in backticks where the reader needs it. Keep an identifier in a title when it's what people will
   search for.
3. **One idea per sentence.** Aim for 25 words or fewer; go longer only for a list or a long identifier. Split
   any sentence with a clause wedged in the middle.
4. **Cut detail the reader won't act on.** If it only matters to someone reading the code, leave it to the code.
   Never cut a risk, caveat, rollback step or safety note: those are things the reader acts on.
5. **Check how it would sound said aloud.** If you would never say it that way to a colleague, rewrite it.
6. **Match the venue.** Before writing for a repo, read a few of its maintainers' recent commits or PRs and
   follow their form (structure, length, backticks). Maintainers' style beats contributors'. A project's own
   written conventions, such as a commit-message format or a PR template, win over this skill.
7. **Would the reader already know this? If yes, cut it.**

## Replying to a request

The person asked for something. Give it to them; they don't need the story of how you got it.

- **Lead with the result.** Don't restate their request, their command, or the steps you took.
- **Don't report your process.** Checks you ran, retries, cleanup and verification stay out unless the reader needs
  them to trust or use the result.
- **Flag only what blocks them.** Raise a problem only if it changes what they get or what they have to do next. Fix
  small slips silently, like a missing flag in their command or a typo. A colleague wouldn't point those out.

Calibration, a reply to "please run this and send me last week's sign-ups":

Too much (retells the ask, flags a slip that changed nothing):

> Here's the list: 1,204 users signed up between November 17 and 23 (842 on web, 362 on mobile). All have a
> verified email. Test accounts are excluded. Note: the `--out` flag in your command needs a file name, i.e.
> `--out signups.csv`.

Right:

> Here you go: 1,204 sign-ups last week (842 on web, 362 on mobile).

## Cold-reader check

A checklist can't catch the "already knows everything" blind spot; a reader without your context can.

**When:** any text longer than a few lines that someone else will read cold. That means commit bodies (where
the venue uses them), PR descriptions, docs, design notes and proposals. Skip it for one-line titles, short
issue comments and chat replies.

**How:** spawn a fresh subagent (no fork, no conversation context) and give it **only the text**, not the diff
or your notes. That is the point: the reader of `git log` or a PR description often won't open the diff either.
Ask it to:
- say in its own words, in two or three sentences, what changed and why;
- list anything it had to guess or read twice.

If its summary is wrong, or it had to guess at something the reader needs, the prose failed: fix the text. Don't
add an explanation next to it.

## Calibration example

An open-source commit body, for a repo whose commits have bodies.

Too dense (accurate, but written for someone who already knows):

> Pass the data volume's tags, which `DescribeVolumes` already returns, plus
> `rabbitmq-queue-migration:purpose=pre-migration` as a `TagSpecification` on `CreateSnapshot`. Reserved `aws:`
> keys are skipped and at most 49 volume tags are copied to stay within EC2's 50-tag limit.

Readable (same change, written for the reader):

> Migration snapshots have no tags today. Without asking the broker, you can't tell which cluster a snapshot
> belongs to, and an IAM policy can't limit a node to its own cluster's snapshots.
>
> Copy the data volume's tags onto each snapshot when it is created, and add a
> `rabbitmq-queue-migration:purpose` tag so migration snapshots stand out from other snapshots of the same
> volume. Tagging a snapshot at creation needs `ec2:CreateTags`, so the example IAM policy now includes it.

The second version says what's wrong, then what the change does, in plain words. Identifiers appear only where
the reader needs them, and the tag-limit detail moved to the code.

For a repo whose commits are a title only, the same thinking gives: `Tag migration snapshots with the data
volume's tags`.
