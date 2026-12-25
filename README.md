# ml-dev-env

One command to set up a Python dev environment on Ubuntu, Debian (including
WSL2) or macOS: uv, Ruff, ty and Claude Code, plus optional tools.

```bash
git clone https://github.com/MicheleLiverani/ml-dev-env.git
cd ml-dev-env
./setup.sh
```

Run it as your normal user; it asks for `sudo` when needed. It prints every
command before running it, stops at the first error, and ends with a summary.
To keep a log: `./setup.sh | tee setup.log`.

Run it again at any time. It upgrades uv, Python patch releases, Ruff and ty,
and skips everything else that is already installed.

## What it does

1. **Base tools:** `git`, `curl`, `whiptail` (and Homebrew on macOS)
2. **uv**
3. **Python**
4. **Ruff and ty**
5. **Claude Code** with the `astral`, `docker-skills` and `security-guidance` plugins
6. **Configuration** (below)
7. **Optional tools**, chosen from a menu: Docker, VS Code, jq, ripgrep, fd, fzf,
   bat, tree, htop, tmux, gh, ShellCheck, prek, Betterleaks

## What it changes in your home folder

| File | Change |
| --- | --- |
| `~/.claude/CLAUDE.md` | Adds one marked block |
| `~/.claude/settings.json` | Adds missing settings: format hook, `.env` read protection, no commit attribution |
| `~/.claude/hooks/python-format.sh` | Formats and lints each Python file Claude edits |
| `~/.claude/skills/numpy-docstrings/` | NumPy docstring skill |
| `~/.config/ruff/ruff.toml` | Added only if you have none |
| VS Code user settings | Adds missing settings, if you choose VS Code; also removes Copilot |

Your own values always win, and a changed file is first copied to
`<file>.backup-<date>`.

## Start a project

```bash
uv init my-project
cp -R ml-dev-env/templates/. my-project/
```

Replace `my-project` and `my_project` with your project's name in
`pyproject.toml`, `Dockerfile` and `CLAUDE.md`. Then, in the project folder:

```bash
uv sync
uvx prek install
```

Add a first test in `tests/` (pytest fails when there are none) and commit
`uv.lock`. The templates cover Ruff, ty, pytest, Docker, Git hooks, GitHub
Actions and Dependabot.
