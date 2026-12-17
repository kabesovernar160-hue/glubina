"""Send team notifications to a Telegram group from GitHub Actions.

Events:
  push to main          -> who pushed and the commit list
  issue with `wip`      -> opened: "X начал", closed: "X закончил"
  issue with `handoff`  -> opened: "Передача: X -> @nick", closed: "Y принял передачу"
  issue with `task`     -> opened: "Задача для @nick от X", closed: "Y закрыл задачу"
  comment on `task`/`handoff` issue -> who wrote and the start of the text

GitHub logins are mapped to names and Telegram nicks via .github/team.json.
Needs TG_TOKEN and TG_CHAT_ID; without them it does nothing and exits 0.
Standard library only.
"""

import json
import os
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path

TEAM_FILE = Path(__file__).resolve().parent.parent / "team.json"
MAX_COMMITS = 15
MAX_LENGTH = 4000
WIP_PREFIX = "В работе:"
HANDOFF_PREFIX = "Передача:"
TASK_PREFIX = "Задача:"
MAX_COMMENT = 500


def load_team():
    try:
        data = json.loads(TEAM_FILE.read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        print(f"team.json not read: {error}")
        return {}
    team = {}
    for member in data.get("members", []):
        login = (member.get("github") or "").strip().lower()
        if login:
            team[login] = member
    return team


TEAM = load_team()


def nick(login):
    """@telegram if known, otherwise the name or the GitHub login."""
    member = TEAM.get((login or "").lower(), {})
    telegram = (member.get("telegram") or "").strip().lstrip("@")
    if telegram:
        return "@" + telegram
    return (member.get("name") or "").strip() or login or "кто-то"


def person(login):
    """Name with @telegram, e.g. 'Ернар (@ernar)'."""
    member = TEAM.get((login or "").lower(), {})
    name = (member.get("name") or "").strip()
    telegram = (member.get("telegram") or "").strip().lstrip("@")
    if name and telegram:
        return f"{name} (@{telegram})"
    return name or (f"@{telegram}" if telegram else login or "кто-то")


def strip_prefix(title, prefix):
    title = (title or "").strip()
    if title.lower().startswith(prefix.lower()):
        return title[len(prefix) :].strip()
    return title


def section(body, heading):
    """Text under '## heading' up to the next heading."""
    lines = (body or "").replace("\r\n", "\n").split("\n")
    collected = []
    inside = False
    for line in lines:
        match = re.match(r"^#{1,6}\s*(.+?)\s*$", line)
        if match:
            if inside:
                break
            inside = match.group(1).strip().lower().startswith(heading.lower())
            continue
        if inside:
            collected.append(line)
    return "\n".join(collected).strip()


def label_names(issue):
    return {label.get("name") for label in issue.get("labels", [])}


def push_message(event):
    commits = event.get("commits") or []
    if not commits:
        return None
    who = person(event.get("sender", {}).get("login"))
    lines = [f"{who} отправил в main, коммитов: {len(commits)}"]
    for commit in commits[:MAX_COMMITS]:
        first_line = (commit.get("message") or "").splitlines()[0] if commit.get("message") else ""
        lines.append(f"- {commit.get('id', '')[:7]} {first_line}")
    if len(commits) > MAX_COMMITS:
        lines.append(f"... и ещё {len(commits) - MAX_COMMITS}")
    compare = event.get("compare")
    if compare:
        lines.append(compare)
    lines.append("")
    lines.append("Заберите: git pull")
    return "\n".join(lines)


def issue_messages(event):
    action = event.get("action")
    issue = event.get("issue") or {}
    labels = label_names(issue)
    author = issue.get("user", {}).get("login")
    sender = event.get("sender", {}).get("login")
    url = issue.get("html_url", "")
    messages = []

    if "wip" in labels:
        task = strip_prefix(issue.get("title"), WIP_PREFIX)
        if action == "opened":
            messages.append(f"{person(author)} начал: {task}\n{url}")
        elif action == "closed":
            messages.append(f"{person(author)} закончил: {task}\n{url}")

    if "handoff" in labels:
        title = strip_prefix(issue.get("title"), HANDOFF_PREFIX)
        if action == "opened":
            assignees = [a.get("login") for a in issue.get("assignees") or []]
            target = ", ".join(nick(login) for login in assignees) or "кому угодно"
            lines = [f"Передача: {person(author)} -> {target}"]
            if title:
                lines.append(title)
            next_steps = section(issue.get("body"), "Что дальше")
            if next_steps:
                lines.append("")
                lines.append("Что дальше:")
                lines.append(next_steps)
            lines.append("")
            lines.append(url)
            messages.append("\n".join(lines))
        elif action == "closed":
            messages.append(f"{person(sender)} принял передачу: {title}\n{url}")

    if "task" in labels:
        title = strip_prefix(issue.get("title"), TASK_PREFIX)
        if action == "opened":
            assignees = [a.get("login") for a in issue.get("assignees") or []]
            target = ", ".join(nick(login) for login in assignees) or "кому угодно"
            lines = [f"Задача для {target} от {person(author)}: {title}"]
            need = section(issue.get("body"), "Что нужно")
            if need:
                lines.append("")
                lines.append(need)
            lines.append("")
            lines.append(url)
            messages.append("\n".join(lines))
        elif action == "closed":
            messages.append(f"{person(sender)} закрыл задачу: {title}\n{url}")

    return messages


def comment_messages(event):
    issue = event.get("issue") or {}
    labels = label_names(issue)
    if event.get("action") != "created" or not labels & {"task", "handoff"}:
        return []
    comment = event.get("comment") or {}
    text = (comment.get("body") or "").strip()
    if len(text) > MAX_COMMENT:
        text = text[: MAX_COMMENT - 3] + "..."
    who = person(comment.get("user", {}).get("login"))
    title = issue.get("title") or ""
    url = comment.get("html_url") or issue.get("html_url", "")
    return [f"{who} в «{title}»:\n{text}\n{url}"]


def send(token, chat_id, text):
    if len(text) > MAX_LENGTH:
        text = text[: MAX_LENGTH - 3] + "..."
    payload = json.dumps(
        {
            "chat_id": chat_id,
            "text": text,
            "link_preview_options": {"is_disabled": True},
        }
    ).encode("utf-8")
    request = urllib.request.Request(
        f"https://api.telegram.org/bot{token}/sendMessage",
        data=payload,
        headers={"Content-Type": "application/json"},
    )
    try:
        with urllib.request.urlopen(request, timeout=20) as response:
            response.read()
        return True
    except urllib.error.HTTPError as error:
        detail = error.read().decode("utf-8", "replace")
        print(f"::warning::Telegram API error {error.code}: {detail}")
    except urllib.error.URLError as error:
        print(f"::warning::Telegram not reachable: {error.reason}")
    return False


def main():
    token = os.environ.get("TG_TOKEN", "").strip()
    chat_id = os.environ.get("TG_CHAT_ID", "").strip()
    if not token or not chat_id:
        print("TG_TOKEN or TG_CHAT_ID is not set, skipping.")
        return 0

    event_name = os.environ.get("GITHUB_EVENT_NAME", "")
    event_path = os.environ.get("GITHUB_EVENT_PATH", "")
    try:
        event = json.loads(Path(event_path).read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        print(f"::warning::Event payload not read: {error}")
        return 0

    if event_name == "push":
        message = push_message(event)
        messages = [message] if message else []
    elif event_name == "issues":
        messages = issue_messages(event)
    elif event_name == "issue_comment":
        messages = comment_messages(event)
    else:
        messages = []

    if not messages:
        print(f"Nothing to send for {event_name}.")
    for text in messages:
        send(token, chat_id, text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
