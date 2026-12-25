# ml-dev-env

Configuration for a Python dev environment on Ubuntu, Debian (including WSL2) or
macOS: Claude Code, VS Code and Ruff settings, plus Python, Ruff, ty and optional
command-line tools.

You install uv, Claude Code, VS Code and Docker yourself, as shown below.
`setup.sh` does not install or upgrade them.

## 1. Install the main tools

Only uv is required. The script configures Claude Code and VS Code if it finds
them; if you add one later, run the script again.

### uv

Ubuntu, Debian, WSL2 and macOS ([docs](https://docs.astral.sh/uv/getting-started/installation/)):

```bash
curl -fsSL https://astral.sh/uv/install.sh | sh
```

### Claude Code

Ubuntu, Debian, WSL2 and macOS ([docs](https://code.claude.com/docs/en/setup)):

```bash
curl -fsSL https://claude.ai/install.sh | bash
```

Then run `claude` once to log in.

### VS Code

- **Ubuntu, Debian** ([docs](https://code.visualstudio.com/docs/setup/linux));
  on ARM, replace `x64` with `arm64`:

  ```bash
  curl -fL "https://code.visualstudio.com/sha/download?build=stable&os=linux-deb-x64" -o /tmp/code.deb
  sudo apt install /tmp/code.deb
  ```

- **macOS** ([docs](https://code.visualstudio.com/docs/setup/mac)), with
  [Homebrew](https://brew.sh): `brew install --cask visual-studio-code`
- **WSL2** ([docs](https://code.visualstudio.com/docs/remote/wsl)): install it in
  Windows, not in WSL. In PowerShell, opening a new window before the second command:

  ```powershell
  winget install Microsoft.VisualStudioCode
  code --install-extension ms-vscode-remote.remote-wsl
  ```

### Docker

- **Ubuntu, Debian, WSL2** (docs: [Ubuntu](https://docs.docker.com/engine/install/ubuntu/),
  [Debian](https://docs.docker.com/engine/install/debian/)):

  ```bash
  . /etc/os-release
  sudo install -m 0755 -d /etc/apt/keyrings
  sudo curl -fsSL "https://download.docker.com/linux/$ID/gpg" -o /etc/apt/keyrings/docker.asc
  sudo chmod a+r /etc/apt/keyrings/docker.asc
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/$ID $VERSION_CODENAME stable" |
    sudo tee /etc/apt/sources.list.d/docker.list
  sudo apt update
  sudo apt install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  ```

  To use Docker without `sudo` (this grants root access), run
  `sudo usermod -aG docker $USER`, then log out and back in.

- **macOS** ([docs](https://docs.docker.com/desktop/setup/install/mac-install/)):
  `brew install --cask docker-desktop`

## 2. Run the setup

In a new terminal:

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
