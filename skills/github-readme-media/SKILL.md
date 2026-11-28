---
name: github-readme-media
description: Put a screenshot, GIF or demo video in a GitHub README, issue or PR from the command line, with the same user-attachments URL that drag-and-drop in the web editor gives. Use when adding a showcase video or image to a README, when asked to upload media to GitHub without a browser, or when a user-attachments URL returns 404 and you need to know whether the upload worked.
---

# Media in a GitHub README from the CLI

GitHub's markdown only plays a video inline when it is hosted as a `user-attachments`
asset, the kind the web editor creates when you drop a file into it. A video committed to
the repository or attached to a release renders as a plain link. Images work from the
repository too, but uploading them the same way keeps large binaries out of git history.

There is no documented API for these uploads. There is an undocumented endpoint that
takes the `gh` CLI's token, and `scripts/upload.sh` calls it.

## 1. Upload

```sh
gh auth status                                  # must be logged in
scripts/upload.sh --repo OWNER/REPO demo.mp4 screenshot.png
```

- Without `--repo`, the script uses the repository of the current directory.
- The token must be able to push to that repository.
- Images (png, jpg, gif, webp, svg) and videos (mp4, mov, webm) only. Anything else is
  rejected by the script before upload.
- Each upload is public as soon as the README that references it is. There is no delete
  call: do not upload anything you would not publish.

The script prints one line per file: `![name](url)` for an image, `[name.mp4](url)` for
a video. Paste it into the README on a line of its own. A video line on its own, as a
bare URL or as a `[name](url)` link, renders as a player; the same URL inside a sentence
renders as a plain link.

## 2. A 404 on the bare URL is not a failed upload

`curl https://github.com/user-attachments/assets/<uuid>` returns 404, logged in or not,
for an upload that worked. GitHub's renderer rewrites the URL to a short-lived signed
`private-user-images.githubusercontent.com` link when it renders the markdown. Checking
the bare URL and concluding the upload failed leads to uploading the same file again and
again.

Verify through the renderer instead, after pushing the README:

```sh
gh api repos/OWNER/REPO/readme -H "Accept: application/vnd.github.html" |
  grep -o 'src="https://private-user-images[^"]*"' | head -n 1
```

Download that `src` (decode `&amp;` to `&`) and compare it with the local file.
Matching bytes mean the README shows exactly what you uploaded.

## 3. Keep the token out of argv

Never pass the token as `curl -H "Authorization: …"`: a process's arguments are
readable by other processes on the machine. `upload.sh` feeds the header through a curl
config on stdin (`curl -K -`). Keep it that way if you change the script.

## 4. Re-recording

Uploads cannot be replaced in place. A new recording is a new upload and a new URL: edit
the README line, and leave the old asset alone; nothing links to it once the README
changes.
