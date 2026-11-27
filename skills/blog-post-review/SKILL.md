---
name: blog-post-review
description: >
  Pre-publish review of a technical blog post for a developer audience: title and
  description, heading structure, internal and external links, Open Graph and X card
  metadata, and a distribution plan for Hacker News, Reddit, lobste.rs, X, LinkedIn and
  repo READMEs. Use when asked to review, proofread, audit or check a draft post or
  article before publishing, when asked about a post's title, slug, meta description,
  social preview or link card, when asked where to post or how to announce a post, or
  when asked about SEO, keywords or discoverability for a blog.
---

# Blog post review

Run this against a draft before it ships. Report findings as `file:line` plus the fix.
Do not rewrite the post unless asked.

## The traffic model this checklist is ordered by

Do not reorder these without new evidence.

- One aggregator hit dwarfs everything else. A 722-point HN post drew ~97.6k unique
  visitors in a week against an 80 to 200 pageviews/day baseline
  (luke.hsiao.dev/blog/2023-hn-traffic).
- Search contributes ~0 for a new post on a low-authority domain. Ahrefs' 2023 study of
  ~14B pages put 96.55% at zero Google traffic (modeled estimates, their own index).
  Published cases where search dominates had volume behind them: 600 posts for 60%
  organic, or weekly posting for two years for 56.8%.
- Compounding is real but small in absolute terms. Hsiao's baseline went from 80 to 200
  up to ~650 pageviews/day after the spike, and stayed there.
- Framing beats keywords on aggregators. Same topic, opposite outcomes: "Zellij New WASM
  Plugin System" took 185 points; Microsoft's own "Show HN: TUI Test" took 3 points with
  0 comments. No on-page SEO closes that gap.

So: spend review effort on the title, the first screen, and the submission plan. Spend
almost none on keyword placement.

### Measurement trap

HN sends no `Referer`. In the Hsiao data 146,587 of ~160k pageviews logged as "direct"
while `news.ycombinator.com` logged 864. Any claim that a dev blog's traffic is "mostly
direct" or "mostly search" from default analytics is probably misread. Flag it if the
draft or the author asserts one.

## 1. Title

The title is the headline on HN, the link text on Reddit, the `<h1>`, the `<title>`, and
the only line most people read. One string, four jobs.

- Name the concrete thing and the concrete outcome. "Driving a Zellij plugin from an AI
  agent with tui-test" beats "Thoughts on terminal testing".
  Without it: nothing to click on, and no query it answers.
- Put the searchable noun in it, once, because it reads better that way. Tool names and
  error strings are what people paste into search.
  Without it: the post is unfindable later even if the spike lands.
- Lead with the specific side. "Zellij" has a community; "terminal multiplexer" does not.
  Without it: no existing audience recognizes it in a feed.
- Cut "testing" and "best practices" from the front if a more surprising noun is
  available. Testing framings measurably underperform on HN (3 points, above).
  Without it: correct title, dead submission.
- 50 to 65 characters for full display in search results. Do not pad to reach it.
- No colon-subtitle stacking, no "A Deep Dive", no "Ultimate Guide".

## 2. Description and slug

- Write a `description` of 120 to 155 characters that states what the reader will be able
  to do afterwards. It is the LinkedIn card body and the search snippet.
  Without it: the platform grabs the first sentence, which is usually context-setting.
- Slug: 3 to 5 words, hyphenated, no dates, no stop words. Never change it after
  publishing; if you must, 301 the old one.
  Without it: every inbound link and every aggregator comment thread breaks.

## 3. Headings and the first screen

- State the result in the first 3 sentences: what you built, what it replaced, what
  happened. No scene-setting, no "in this post we will".
  Without it: HN readers bounce before the point and comment on the title alone.
- One `<h1>`. Then `<h2>` per phase of the work, `<h3>` only inside one.
  Without it: no in-page navigation and no section anchors to link to.
- Headings are statements, not labels. "The plugin SDK is not available under `cargo
  test`" beats "Background".
  Without it: the outline carries no information when skimmed.
- Every heading must be linkable by `id`, and anchors must be visible on hover.
  Without it: commenters quote the post instead of citing a section.
- Show the failure before the fix: the real error, the real command, the real output.
  Without it: the post reads as a tutorial for a problem nobody has.

## 4. Links

- Link every tool, spec and repo on first mention, to the primary source (repo, RFC,
  release notes), not to an aggregator mirror or a listicle.
  Without it: readers verify nothing, and reviewers assume the post is secondhand.
- Pin versions in prose next to the link: "tui-test 0.1.1 (October 2026)".
  Without it: the post silently rots and starts giving wrong instructions.
- Link to the exact file and line in your own repos, at a tag or commit SHA, not `main`.
  Without it: the link points at code that no longer contains the thing described.
- Two to four internal links to your own earlier posts, where they are genuinely the next
  thing to read. Zero is fine on a first post.
  Without it on a later post: a spike lands on one page and leaves.
- If you cite a number, link where it came from. If you cannot, cut the number.
  Without it: it is the kind of unsupported claim the audience downvotes for.

## 5. Social card metadata

Required in `<head>`:

```html
<title>…</title>
<meta name="description" content="…">
<link rel="canonical" href="https://…">
<meta property="og:type" content="article">
<meta property="og:title" content="…">
<meta property="og:description" content="…">
<meta property="og:url" content="https://…">
<meta property="og:image" content="https://…/card.png">   <!-- absolute URL -->
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:image" content="https://…/card.png">
```

- `og:image` must be an absolute `https` URL, publicly reachable with no auth or
  hotlink protection, 1200x630 (LinkedIn's full-width card wants >=1200x627), under 5MB,
  PNG or JPG.
  Without it: LinkedIn renders a small square thumbnail or no card, and relative URLs
  render nothing anywhere.
- Declare `og:image:width` and `og:image:height`. Crawlers that will not download the
  image to measure it fall back to the small card.
- Put the claim in the post text on X, not in the card metadata. X's card text rendering
  has changed at least three times since August 2023 (headlines removed, briefly
  restored in January 2024, pulled again), and current behavior is not documented by X.
  The image is the only element that has always rendered.
  Without it: the tweet is a bare image and a domain name.
- The card image must be legible at thumbnail size: 6 to 9 words of real text, or one
  screenshot of actual terminal output. No logo-on-gradient.
  Without it: the one reliably-rendered element says nothing.
- Verify both previews before announcing, not after:
  `https://www.linkedin.com/post-inspector/inspect/<urlencoded-url>` and
  `curl -sL <url> | grep -iE 'og:|twitter:'`.
  LinkedIn caches a preview for roughly 7 days (third-party reports, not official docs),
  and Post Inspector is the only documented way to re-scrape. Fix the tags first, then
  inspect once.
  Without it: a typo in `og:image` is frozen into the card for a week on the post that
  gets the most attention.
- `canonical` must be self-referential and match `og:url` exactly, including trailing
  slash and scheme.
  Without it: cross-posts to dev.to or Medium outrank the original.

## 6. Distribution

Order matters. Submit to the highest-ceiling channel first, while you are available to
answer comments.

1. **Hacker News**, as the plain title with no "Show HN" unless you are announcing a
   tool. Submit, then be in the thread for the first two hours. Answer the first
   skeptical comment with a detail from the post.
   Without presence: the thread dies and the submission never gets past /newest.
2. **The topic's own community next**, where you have standing. For a post about a Zellij
   plugin that is the Zellij Discord and `r/rust` / `r/commandline`. Mention your own
   repos only if asked; do not open with them.
   Without it: the post is read by generalists who cannot evaluate it.
3. **lobste.rs** only if you have an invite, and expect it to be small. The `zellij.dev`
   domain has one story there at 4 points; do not plan around it.
4. **X**, as a 3 to 5 post thread, not a bare link. Post 1 is the result with a number.
   Posts 2 to 4 are the mechanism, each with one screenshot or code block. Final post has
   the link.
   Without the thread: the algorithm suppresses the link post and the card shows an image
   with no claim.
5. **LinkedIn**, one post, different opening line from X, no thread, no hashtag stack
   (0 to 2 maximum). Lead with the problem in one sentence, then the link.
   Without a rewrite: the X voice reads as spam there.
6. **Resubmit nothing.** One HN submission per URL. A second looks like manipulation.

After 24 hours, find the discussion threads and link them back from the post as a dated
update, then answer anything substantive still open. Vincent Bernat automates exactly
this against the HN Algolia API and the lobste.rs domain JSON feed; the pattern is worth
copying.

## 7. Linking from repo READMEs

A README link is the one channel that keeps working after the spike. A repo with a few
dozen stars already sends more steady traffic than search does on a new domain.

- One line near the top of the README, under the description, not in a "Blog" section at
  the bottom. Say what the post explains, not that a post exists.
  Without it: zero clicks, because "Blog" is not a reason to leave the page.
- Link from the specific place the post is the answer: the testing or contributing
  section, next to the command the post explains.
  Without it: the link is decoration rather than documentation.
- Add it as a commit after the spike, not before. A README change bumps the repo in
  watchers' feeds, which is a second, smaller wave.
- If the post documents something the repo has no docs for, link it from the issue or
  discussion where people ask about it. That link keeps earning clicks for years.

## 8. Do not do these

These would make the writing worse, and the audience penalizes them.

- Do not add keyword variants to prose, headings, or alt text. Same idea twice is the
  defect, not the optimization.
- Do not add an FAQ section, a "Conclusion" that restates the post, or a
  "Key takeaways" box. Nobody asked the questions and the post already said it.
- Do not pad to a word count. Length is not a ranking input you can exploit here.
- Do not add `Article` JSON-LD unless the site already emits it correctly sitewide. A
  malformed blob is worse than none.
- Do not claim an outcome without a number, a path, a command or a failure mode next to
  it. Flag any sentence in the draft that would survive unchanged in a post about a
  different tool.
- Do not use em dashes or en dashes, intensifiers, or exclamation marks.

## Output

```
VERDICT: ship | fix first

BLOCKING
  <file>:<line>  <what is wrong>  ->  <the fix>

WORTH FIXING
  <file>:<line>  <what is wrong>  ->  <the fix>

TITLE
  current:  <…>
  stronger: <…>   (targets: <term>; recognized by: <community>)

CARD
  og:image <ok|missing|relative|too small>; previews verified: <yes|no>

DISTRIBUTION
  <ordered list, with the one-line opener for each channel>
```

Report only what you checked. Do not list what you could not find.
