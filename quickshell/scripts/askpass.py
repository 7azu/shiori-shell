#!/usr/bin/env python3
"""Asks the running shell for an answer to an ssh/git prompt (services/AskpassState).

Called by hypr/scripts/ssh-askpass (= $SSH_ASKPASS) with the prompt text as the first argument.
Sends one JSON line to the shell's socket and waits for the answer line; the card is the shell's
password dialog (windows/polkit/PolkitDialog).

Exit codes: 0 = answered (the text is on stdout), 1 = cancelled, 2 = the shell is not reachable
(no socket, the dialog is switched off) -> the caller asks in its own way (pinentry-qt).
"""

import json
import os
import socket
import sys

# Programs between ssh and the app that started it; the dialog names the app ("git wants ...")
SKIP = {"ssh", "ssh-add", "ssh-askpass", "askpass.py", "python3", "python", "bash", "sh", "dash",
        "timeout", "env", "setsid", "nice"}
# Where to stop looking: an interactive shell or terminal (ssh typed by hand), or the unlock of the
# sync (bash/sh are skipped: git may start ssh through sh)
SHELLS = {"zsh", "fish", "kitty", "foot", "alacritty", "wezterm", "tmux", "nvim",
          "ssh-unlock.sh"}


def comm(pid):
    try:
        with open(f"/proc/{pid}/comm") as f:
            return f.read().strip()
    except OSError:
        return ""


def parent(pid):
    try:
        with open(f"/proc/{pid}/stat") as f:
            # Field 4 after the name in parentheses (the name may contain spaces)
            return int(f.read().rsplit(")", 1)[1].split()[1])
    except (OSError, IndexError, ValueError):
        return 0


def requester():
    """The app that wants the answer: ssh's parent unless that is a shell or terminal, else ssh."""
    pid = os.getppid()
    asker = ""
    for _ in range(6):
        name = comm(pid)
        if not name:
            break
        if name in ("ssh", "ssh-add", "ssh-keygen", "git", "scp", "sftp", "rsync") and not asker:
            asker = name
        elif asker:
            if name in SHELLS:
                return asker
            if name not in SKIP:
                return name
        pid = parent(pid)
        if pid <= 1:
            break
    return asker


def main():
    prompt = sys.argv[1] if len(sys.argv) > 1 else ""
    path = os.environ.get("SHIORI_ASKPASS_SOCKET") or os.path.join(
        os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "shiori-askpass.sock")
    request = {
        "prompt": prompt,
        "kind": os.environ.get("SSH_ASKPASS_PROMPT", ""),
        "app": requester(),
    }
    try:
        conn = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        conn.connect(path)
    except OSError:
        return 2
    with conn:
        conn.sendall((json.dumps(request) + "\n").encode())
        data = b""
        while not data.endswith(b"\n"):
            chunk = conn.recv(4096)
            if not chunk:
                # The shell went away (restart) without an answer
                return 1
            data += chunk
    try:
        answer = json.loads(data.decode())
    except ValueError:
        return 1
    if not answer.get("ok"):
        return 1
    sys.stdout.write(str(answer.get("text", "")) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
