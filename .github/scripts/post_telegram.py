"""Send one post from .github/posts/<name>/ to the Telegram group.

The folder holds text.txt and up to 10 pictures (jpg, png), sent as an album in the order
of their names. The pictures go first, then the text.

POST is the folder name. Needs TG_TOKEN and TG_CHAT_ID. Standard library only.
"""

import json
import os
import re
import sys
import urllib.error
import urllib.request
import uuid
from pathlib import Path

POSTS = Path(__file__).resolve().parent.parent / "posts"
MAX_TEXT = 4096
MAX_PICTURES = 10
TYPES = {".jpg": "image/jpeg", ".jpeg": "image/jpeg", ".png": "image/png"}


def call(token, method, body, content_type):
    request = urllib.request.Request(
        f"https://api.telegram.org/bot{token}/{method}",
        data=body,
        headers={"Content-Type": content_type},
    )
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            answer = json.load(response)
    except urllib.error.HTTPError as error:
        sys.exit(f"{method}: HTTP {error.code} {error.read().decode('utf-8', 'replace')[:300]}")
    except urllib.error.URLError as error:
        sys.exit(f"{method}: {error.reason}")
    if not answer.get("ok"):
        sys.exit(f"{method}: {answer.get('description')}")
    print(f"{method}: sent")


def multipart(fields, files):
    boundary = uuid.uuid4().hex
    parts = []
    for name, value in fields.items():
        head = f'--{boundary}\r\nContent-Disposition: form-data; name="{name}"\r\n\r\n'
        parts += [head.encode(), value.encode("utf-8"), b"\r\n"]
    for name, path in files.items():
        head = (
            f'--{boundary}\r\nContent-Disposition: form-data; name="{name}"; filename="{path.name}"\r\n'
            f"Content-Type: {TYPES[path.suffix.lower()]}\r\n\r\n"
        )
        parts += [head.encode("utf-8"), path.read_bytes(), b"\r\n"]
    parts.append(f"--{boundary}--\r\n".encode())
    return b"".join(parts), f"multipart/form-data; boundary={boundary}"


def send_pictures(token, chat_id, pictures):
    if len(pictures) == 1:
        body, kind = multipart({"chat_id": chat_id}, {"photo": pictures[0]})
        call(token, "sendPhoto", body, kind)
        return
    files = {f"photo{index}": path for index, path in enumerate(pictures)}
    media = [{"type": "photo", "media": f"attach://{name}"} for name in files]
    body, kind = multipart({"chat_id": chat_id, "media": json.dumps(media)}, files)
    call(token, "sendMediaGroup", body, kind)


def main():
    name = os.environ.get("POST", "").strip()
    if not re.fullmatch(r"[A-Za-z0-9_-]+", name) or not (POSTS / name).is_dir():
        sys.exit(f"No such post: {name!r}")
    token = os.environ.get("TG_TOKEN", "").strip()
    chat_id = os.environ.get("TG_CHAT_ID", "").strip()
    if not token or not chat_id:
        sys.exit("TG_TOKEN or TG_CHAT_ID is not set")

    text = (POSTS / name / "text.txt").read_text(encoding="utf-8").strip()
    pictures = sorted(p for p in (POSTS / name).iterdir() if p.suffix.lower() in TYPES)
    # Checked before anything is sent, so a bad post never goes out half way.
    if not text or len(text) > MAX_TEXT:
        sys.exit(f"The text must have 1 to {MAX_TEXT} characters, it has {len(text)}")
    if len(pictures) > MAX_PICTURES:
        sys.exit(f"At most {MAX_PICTURES} pictures, the post has {len(pictures)}")

    if pictures:
        send_pictures(token, chat_id, pictures)
    body = json.dumps({"chat_id": chat_id, "text": text}).encode("utf-8")
    call(token, "sendMessage", body, "application/json")


if __name__ == "__main__":
    main()
