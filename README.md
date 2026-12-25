# ml-dev-env

Configuration for a Python dev environment on Ubuntu, Debian (including WSL2) or
macOS: Claude Code, VS Code and Ruff settings, plus Python, Ruff, ty and optional
command-line tools.

## Requirements

Install these yourself; `setup.sh` does not install or upgrade them:

- [uv](https://docs.astral.sh/uv/) (required)
- [Claude Code](https://code.claude.com/docs/)
- [VS Code](https://code.visualstudio.com/docs) (on WSL2, installed in Windows with
  the WSL extension)
- [Docker](https://docs.docker.com/)

The script configures Claude Code and VS Code if it finds them. If you add one
later, run the script again.

## Run the setup

```bash
git clone https://github.com/MicheleLiverani/ml-dev-env.git
cd ml-dev-env
./setup.sh
```

Run it as your normal user; it asks for `sudo` when needed. It prints every
command before running it, stops at the first error, and ends with a summary.
To keep a log: `./setup.sh | tee setup.log`.

Run it again at any time. It upgrades Python patch releases, Ruff and ty, updates
the configuration, and skips everything else that is already installed.

It goes through these steps:

1. **Base tools:** `git`, `curl`, `whiptail` (and Homebrew on macOS)
2. **Python**, through uv
3. **Ruff and ty**, through uv
4. **Configuration** (below), including the `astral`, `docker-skills` and
   `security-guidance` plugins for Claude Code and the VS Code extensions
5. **Optional tools**, chosen from a menu: jq, ripgrep, fd, fzf, bat, tree, htop,
   tmux, gh, ShellCheck, prek, Betterleaks

## What it changes in your home folder

| File | Change |
| --- | --- |
| `~/.claude/CLAUDE.md` | Adds one marked block |
| `~/.claude/settings.json` | Adds missing settings: format hook, `.env` read protection, no commit attribution |
| `~/.claude/hooks/python-format.sh` | Formats and lints each Python file Claude edits |
| `~/.claude/skills/numpy-docstrings/` | NumPy docstring skill |
| `~/.config/ruff/ruff.toml` | Added only if you have none |
| VS Code user settings | Adds missing settings, if VS Code is installed (on WSL2, prints them for you to add) |

If VS Code is installed, the script also adds the extensions listed in
`templates/.vscode/extensions.json` and removes the Copilot extensions.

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
