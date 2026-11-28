#!/usr/bin/env bash
# Uploads images or videos to GitHub's user-attachments storage and prints the markdown
# to embed each one, the same URL drag-and-drop in the web editor produces.
#
#   upload.sh [--repo OWNER/REPO] FILE...
#
# Without --repo, the repository comes from the current directory's git remote. Needs
# `gh` logged in with a token that can push to that repository, and curl.
set -euo pipefail

usage() {
    sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'
}

die() {
    printf 'upload.sh: %s\n' "$*" >&2
    exit 1
}

content_type() { # extension -> mime type; the endpoint takes images and video only
    case "$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')" in
        png) echo image/png ;;
        jpg | jpeg) echo image/jpeg ;;
        gif) echo image/gif ;;
        webp) echo image/webp ;;
        svg) echo image/svg+xml ;;
        mp4) echo video/mp4 ;;
        mov) echo video/quicktime ;;
        webm) echo video/webm ;;
        *) return 1 ;;
    esac
}

urlencode() {
    local s=$1 out='' c i
    for ((i = 0; i < ${#s}; i++)); do
        c=${s:i:1}
        case "$c" in
            [a-zA-Z0-9.~_-]) out+=$c ;;
            *) out+=$(printf '%%%02X' "'$c") ;;
        esac
    done
    printf '%s' "$out"
}

repo=''
files=()
while (($#)); do
    case "$1" in
        -h | --help) usage; exit 0 ;;
        --repo) [[ -n ${2-} ]] || die "--repo needs OWNER/REPO"; repo=$2; shift 2 ;;
        --) shift; files+=("$@"); break ;;
        -*) die "unknown option $1" ;;
        *) files+=("$1"); shift ;;
    esac
done
((${#files[@]})) || { usage >&2; exit 2; }
command -v gh >/dev/null || die "gh is not installed"
command -v curl >/dev/null || die "curl is not installed"

if [[ -z $repo ]]; then
    repo=$(gh repo view --json nameWithOwner -q .nameWithOwner 2>/dev/null) ||
        die "no GitHub repository here; pass --repo OWNER/REPO"
fi
repo_id=$(gh api "repos/$repo" -q .id) || die "cannot read repos/$repo"
token=$(gh auth token) || die "gh is not logged in"

status=0
for file in "${files[@]}"; do
    [[ -f $file ]] || { echo "upload.sh: not a file: $file" >&2; status=1; continue; }
    name=$(basename -- "$file")
    if ! type=$(content_type "${name##*.}"); then
        echo "upload.sh: $name: only images and videos can be uploaded" >&2
        status=1
        continue
    fi
    # The token goes through a curl config on stdin, never argv, which other processes
    # on the machine can read.
    response=$(printf 'header = "Authorization: Bearer %s"\n' "$token" |
        curl -sS --globoff -K - -X POST --data-binary "@$file" \
            -H "Content-Type: $type" -H "Accept: application/json" -w '\n%{http_code}' \
            "https://uploads.github.com/user-attachments/assets?name=$(urlencode "$name")&content_type=$(urlencode "$type")&repository_id=$repo_id") ||
        { echo "upload.sh: $name: network error" >&2; status=1; continue; }
    code=${response##*$'\n'}
    body=${response%$'\n'*}
    url=$(printf '%s' "$body" | sed -n 's/.*"url"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
    if [[ $code != 201 || -z $url ]]; then
        echo "upload.sh: $name: HTTP $code ${body:0:200}" >&2
        status=1
        continue
    fi
    case "$type" in
        video/*) echo "[$name]($url)" ;;
        *) echo "![${name%.*}]($url)" ;;
    esac
done
exit $status
