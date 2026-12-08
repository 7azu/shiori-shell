<h1 align="center">shiori-shell</h1>

<p align="center">
  A desktop shell and dotfiles for <a href="https://hyprland.org">Hyprland</a>, built with
  <a href="https://quickshell.org">Quickshell</a>.<br>
  Every color comes from your wallpaper.
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#installation">Installation</a> ·
  <a href="#keybindings">Keybindings</a> ·
  <a href="#configuration">Configuration</a> ·
  <a href="#extras">Extras</a> ·
  <a href="#uninstall">Uninstall</a>
</p>

![Desktop](docs/screenshots/desktop.jpg)

Change the wallpaper, and the bar, terminals, editor, GTK and Qt apps and a few more follow with a smooth fade.

<p align="center">
  <img src="docs/clips/wallpaper.webp" width="49%" alt="Wallpaper change: the whole desktop fades to the new colors">
  <img src="docs/clips/language.webp" width="49%" alt="Language tool: videos with subtitles">
</p>
<p align="center">
  <img src="docs/clips/vpn.webp" width="49%" alt="VPN picker with a globe">
  <img src="docs/clips/bluetooth.webp" width="49%" alt="Bluetooth picker">
</p>
<p align="center">
  <img src="docs/clips/lock.webp" width="49%" alt="Power menu and lock screen">
  <img src="docs/clips/settings.webp" width="49%" alt="Settings window: one page per area, every change is saved at once">
</p>

<details>
<summary>More screenshots</summary>

| | |
|---|---|
| ![Wallpaper picker](docs/screenshots/wallpaper-picker.jpg) | ![Music picker](docs/screenshots/music.jpg) |
| ![Language choice](docs/screenshots/language-choice.jpg) | ![Calendar](docs/screenshots/calendar.jpg) |
| ![Bluetooth](docs/screenshots/bluetooth.jpg) | ![Power menu](docs/screenshots/power-menu.jpg) |
| ![App launcher](docs/screenshots/launcher.jpg) | |

</details>

## Features

**Bar**
- Workspaces, active window, clock with calendar, notifications (grouped by app, kept across a restart, a warning when the battery runs low)
- Drawer with shortcuts to the pickers (clipboard, trash, Wi-Fi, Bluetooth, apps, language tool)
- Tray: the programs that keep running in the background (Steam, chat apps) as icons right of the gear.
  A click brings one up, a right-click opens a small menu with Open and Exit; "Tray" in the launcher (or a
  shortcut you give it) lists them for the keyboard
- Dropdowns for audio, system stats (CPU, GPU, RAM, disks), VPN, battery, sync, and the usage
  limits of Claude Code and Codex
- Screen dropdown: a night light that follows sunset and sunrise (or your own times), and keep awake,
  which stops the automatic lock for a while
- Calendar (a click on the clock) with the weather: now, the next days, and the day you select
- The logo on the left: a click opens the drawer with the pickers. Icons are switched on and off in
  the settings (a hidden icon also turns its feature off) and dragged into another order there by the
  lines at the left of each row.
- On a narrow monitor the bar makes room by itself: the workspaces move aside, and if that is not
  enough the icons on the right fold into one button and take turns with the workspaces (the open
  drawer takes its turn too).

**Pickers** (full-screen, keyboard first)
- App launcher and task manager. The launcher's search also finds shell actions (night light, lock, Wi-Fi …)
  and does more by its first character: `=` calculates, `:` finds emoji, `?` searches the web, `>` runs a
  command, `/` finds files. What you start often comes first. The search is forgiving, here and in the other
  pickers: initials (`vsc` for Visual Studio Code) and letters with gaps find it too.
- Wallpapers, including animated ones (GIF, video) and an online search on wallhaven.cc
- Music library for MPD, sorted by most played, name or recently added (`Alt + S` switches)
- Clipboard history (with pinned entries that survive clearing), trash, Wi-Fi, Bluetooth
- VPN picker with a globe

**Language learning tool**
- Videos with subtitles that follow the speech and translate line by line
- A reader for your own books in any language, with translation into English
- Transliteration for Cyrillic and Greek
- For Japanese: furigana, a dictionary and the free library Aozora Bunko

**Windows and tools**
- Lock screen (with the weather and which apps sent a notification while it was locked), power menu,
  workspace overview (right-click the workspaces)
- An optional [login screen](#login-screen) in the look of the lock screen, instead of logging in on the console
- While you are away: the screen turns darker, then locks, the monitors go off; standby can be added (each step adjustable)
- Screenshot editor and video editor (trim, crop, compress with HandBrake)
- Encrypted folders (gocryptfs) that unlock with a password in the file browser and yazi
- Calculator, volume and brightness popups, notification toasts
- A password dialog in the look of the shell when an app asks for administrator rights (polkit), and for
  the passphrase of your SSH key (`SSH_ASKPASS`, also for ssh/git in a terminal)
- A settings window for all of it (`Super + ,` or the gear in the bar): bar and features, window gaps,
  borders, blur and animation speed, monitors, shortcuts, what happens while you are away, and more
- Audio visualizer on the desktop

**Colors from the wallpaper** (with [pywal](https://github.com/dylanaraps/pywal))
- Hyprland borders, Quickshell, kitty, Neovim, yazi, rmpc, tmux, cava
- GTK and Qt apps, cursor, fcitx5
- Steam (Millennium), Zen Browser, Helium, Vesktop, Obsidian, OBS, Telegram, OpenRGB, each only when installed

**Dotfiles** for Hyprland (Lua config), kitty, Neovim, tmux, yazi, MPD, rmpc, fastfetch and the starship prompt.

## Requirements

**Arch Linux.** The installer uses pacman; other distributions are planned.

Everything else comes with the installer, including Hyprland and Quickshell. If you already have them,
they need to be at least **Hyprland 0.57.1** (for the Lua config, `hyprland.lua`) and **Quickshell 0.3.2**.
Distributions with an older Hyprland (for example Debian stable) are not supported.

## Installation

```sh
git clone https://github.com/7azu/shiori-shell.git ~/shiori-shell
cd ~/shiori-shell
./install.sh
```

You enter your sudo password once at the start. Then the installer:

1. **Installs the packages** without asking: Hyprland, Quickshell, pywal, terminal tools, music (MPD, rmpc,
   cava), the fcitx5 input method, video and language tools, Bluetooth, battery and sync tools.
   - They come with a full system update (`pacman -Syu`), as Arch expects.
   - pywal is only in the AUR now. The installer takes its maintained continuation `python-pywal16` and
     sets up `paru` when you have neither `paru` nor `yay`.
   - Parts you do not use can be switched off later in the settings (`Super + ,`, page "Bar & Features").
2. **Links the configs** into `~/.config`. Anything already there is moved to
   `~/.config-backup-shiori-<date>` first.
3. **Sets up the rest**: the lock screen (`/etc/pam.d/quickshell-lock`), Bluetooth, the tmux plugins, the
   starship prompt and fastfetch in `~/.bashrc` / `~/.zshrc`, and the start of Hyprland after logging in on
   tty1 when you have no login screen. With Arch's default PAM rules a cancelled password dialog counts as
   a failed login (three lock the account for 10 minutes), so it also writes `/etc/pam.d/polkit-1`: your
   `system-auth` with only wrong passwords counted. On a fresh install this happens by itself; on a machine
   that already had the shell, or that has its own polkit rules, it asks first.
4. **Asks for three extras**: [Zen Browser](#zen-browser) in the wallpaper colors, the
   [VPN killswitch](#vpn-killswitch) and the [login screen](#login-screen) (both off by default).

Then log out and log in again: Hyprland starts (with a login screen, choose Hyprland there; if you chose
the shell's own login screen, reboot). The first start uses the default wallpaper
(`~/Pictures/Wallpaper/shiori-default.jpg`, credits in `THIRD_PARTY.md`) and takes the colors from it.
Put your own wallpapers into `~/Pictures/Wallpaper` and pick one with `Super + W`, or search wallhaven.cc
right in the picker.

| Option | What it does |
|---|---|
| `--check` | only report missing programs, links and files |
| `--dry-run` | show what would happen, change nothing |
| `--no-packages` | only link the configs and set up the files |
| `--yes` | take the default answer for every question |
| `--verbose` | show the full output of pacman and the AUR helper instead of a spinner |
| `--uninstall` | remove the links and what the installer set up (asks before deleting any data) |

**Updating:** the repo stays where you cloned it, and `~/.config` only links to it. `git pull` updates everything.

## Keybindings

`Super` is the main key.

**Shell**

| Keys | Action |
|---|---|
| `Super + Space` | App launcher |
| `Super + W` | Wallpaper picker |
| `Super + M` | Music picker |
| `Super + G` | Clipboard history |
| `Super + X` | Trash |
| `Super + V` | VPN picker |
| `Super + J` | Language learning tool |
| `Super + T` | Task manager |
| `Super + N` | Notifications |
| `Super + K` | Calendar |
| `Super + P` | Power menu |
| `Super + ,` | Settings |
| `Super + Ctrl + L` | Lock screen |
| `Super + S` | Screenshot |
| `Super + Shift + S` | Screenshot into the editor |
| `Super + Shift + Q` | Restart the shell |

**Apps, windows and workspaces**

| Keys | Action |
|---|---|
| `Super + Q` | Terminal (kitty) |
| `Super + E` | File manager (yazi) |
| `Super + Shift + N` | Neovim |
| `Super + C` | Close window |
| `Super + B` | Toggle floating |
| `Super + F` / `Super + Shift + F` | Fullscreen / maximize |
| `Super + D` | Home workspace layout |
| `Super + H/L`, arrows | Move focus |
| `Super + Shift + H/J/K/L` | Move window |
| `Super + 1 … 0` | Switch workspace |
| `Super + Shift + 1 … 0` | Move window to workspace |

Media, volume, brightness and calculator keys work as expected.

These are the defaults. The settings window has a page **Shortcuts**: click a shortcut and press the new
keys, `Backspace` removes it, and the main modifier can be switched from Super to Alt for all of them. A
shortcut that is already taken says by what and offers to replace it. Groups (`Super + 1 … 0`, focus and
move keys) and the special keys follow the main modifier but are not changed one by one. "Toggle night
light", "Toggle keep awake" and "Open tray" have no keys at first; give them some on that page if you want them.

All bindings are in `hypr/modules/keybindings.lua`. More shell actions (Wi-Fi, Bluetooth, airplane mode,
moving the bar) can be bound with `hl.dsp.global("quickshell:<name>")`; the names are listed in
`quickshell/shell.qml`. Put bindings of your own into `~/.config/shiori-shell/hypr.lua`.

## Configuration

Your own settings live in `~/.config/shiori-shell/`, outside the repo, so `git pull` never touches them.

The settings window (`Super + ,`, the gear in the bar or the gear in a dropdown) edits them for you: which
bar icons and features are on, keyboard shortcuts, folders, sync entries, translation, your own app
icons, the audio visualizer and the starry sky. Every change is saved at once and can be undone. It writes the same files
described below, so editing them by hand keeps working.

### settings.json

Merged over `quickshell/defaults/settings.json` key by key and reloaded on save. In paths, `~`, `$HOME`
and the XDG folders (`$PICTURES`, `$MUSIC`, `$DOCUMENTS`, `$DOWNLOAD`, `$VIDEOS`, `$DESKTOP`) are expanded.

```json
{
  "folders": {
    "wallpapers": "$PICTURES/Wallpaper",
    "screenshots": "$PICTURES/Screenshots",
    "music": "$MUSIC"
  },
  "sync": [
    { "id": "notes", "name": "Notes", "type": "git", "path": "~/Documents/Notes" },
    { "id": "drive", "name": "Drive", "type": "rclone", "remote": "gdrive:",
      "folders": [["~/Pictures", "Pictures"]] },
    { "id": "dots", "name": "Dotfiles", "type": "command",
      "check": ["~/bin/dots", "--check"], "run": ["~/bin/dots"] }
  ]
}
```

**`desktop`**: `"visualizer": false` turns the audio wave on workspace 1 off, `"stars"` is `"off"`, `"calm"`
or `"animated"` for the sky in the power menu, lock screen and workspace overview.

**`lock`**: `"weather": false` and `"notifications": false` take the weather and the notification count
off the lock screen. The count only ever shows which apps sent something, never a title or text.

**`launcher`**: `"searchUrl"` is the address that `?` in the launcher opens, with `%s` for what you typed
(default `https://duckduckgo.com/?q=%s`).

**`night`**: the night light of the screen dropdown (needs `hyprsunset`, which the installer brings).
- `"mode"` is `"off"`, `"auto"` or `"on"`; the dropdown and a click on the bar icon change it.
- `"schedule"` says when `auto` keeps the screen warm: `"sun"` (sunset to sunrise) or `"custom"`
  (`"from": "20:00"`, `"until": "07:00"`). `auto` warms the screen slowly over half an hour.
- `"temperature"` is the color temperature at full warmth in Kelvin, `2000` to `6000` (default `4000`).
- The sun times come from your time zone, nothing is asked on the network. For exact times put your place
  into `~/.config/quickshell-local/location.json` as `{"lat": 48.1, "lon": 11.6}`.

**`idle`**: minutes without input for each step: `"dim"` (darker, default 3), `"lock"` (4), `"screenOff"`
(monitors off, 8), `"suspend"` (standby, 25, off by default: `"suspendOn": true` turns it on).
`"lockOn": false` (and so on) turns a step off; the settings
window has a switch beside each. Videos, games, calls and Keep awake hold them back.

**`polkit`**: `"ownDialog": false` leaves the password prompt (when an app asks for administrator rights)
to hyprpolkitagent. With `true` (default) the shell asks itself; while the shell is not running,
hyprpolkitagent takes over by itself. The same switch covers SSH: `hypr/scripts/ssh-askpass` asks in the
shell's dialog, and in a pinentry-qt window when the shell is not running or the switch is off.

**`weather`**: the weather in the calendar. `"place"` is a town or city (`"Tokyo"`); empty uses the main
city of your time zone. `"unit"` is `"c"` or `"f"`, `"enabled": false` hides it. The forecast comes from
Open-Meteo without an account: only the coordinates of the place are sent, and only when the calendar opens or the screen locks.

**`keys`**: your keyboard shortcuts, written by the Shortcuts page. `"mod": "ALT"` makes Alt the main
modifier, `"binds": { "terminal": "SUPER + Return", "trash": "" }` gives one shortcut other keys or
turns it off. The names are the first argument of each `keys.bind` in `hypr/modules/keybindings.lua`.

**`folders`**: where wallpapers, screenshots, music, language material and notes are.
- When you change `music`, change `music_directory` in `mpd/mpd.conf` to match.
- `projects` (your code folder) gives Neovim `Space fp`, a dashboard entry and, with the `claude` CLI,
  the tmux project layout.

**`nvim`**: `"dashboard"` adds your own entries to the Neovim start screen (before Quit). Each entry has
`key`, `label`, an optional `icon` and `open` (a file), `project` (a folder) or both. With `project`, Neovim
changes into that folder and, inside tmux, opens the project layout there, even when `open` is a file
outside the project, such as a to-do note in your notes:
`{ "key": "t", "label": "My project: to-do", "open": "~/notes/todo.md", "project": "~/code/my-project" }`.

`"projectNotes": "~/notes"` turns on project notes in Neovim. A Markdown note whose frontmatter
names a folder (`project: ~/code/my-project`) belongs to that project, wherever it lies, such as a to-do
note in your notes. Opening it changes Neovim into the folder and, inside tmux with the `claude` CLI, opens
the project layout there. `:ProjectNotes` and the start screen button `s` "Project notes" list only those
notes under the folder. Without the setting all of this is off.

**`sync`**: one row per entry in the sync dropdown. Without entries there is no sync icon.
- Types: `git` (commit, fetch, merge, push), `rclone` (bisync of folders), `command` (your own script).
- `"sshKey": true` unlocks your SSH key before a sync, `"sshKey": "~/.ssh/<key>"` uses that key instead
  (without a passphrase it is used directly and no passphrase window appears; with one it is unlocked in the agent).

**`icons`**: your own icons for apps or windows (files in `~/.config/shiori-shell/icons`).

**`tray`**: `"hidden"` lists tray programs you do not want to see, by their id (`["Fcitx"]`). The tray panel
writes it: `H` or the last line of a program's menu hides it, the chip "hidden" brings it back.

**`translation`**: how the language tool translates book chapters and subtitle lines into English, from
any language. Set `provider` to one of these, or leave it on `auto`, which takes the first one that is ready
(in this order):

| `provider` | Needs |
|---|---|
| `claude` / `codex` | the [Claude Code](https://claude.com/claude-code) or [Codex](https://github.com/openai/codex) CLI, logged in |
| `ollama` | a local [Ollama](https://ollama.com) server with `ollamaModel` pulled (default `qwen2.5:7b`) |
| `deepl` | a [DeepL API](https://www.deepl.com/pro-api) key (the free plan works) in `$DEEPL_AUTH_KEY` or in `~/.config/shiori-shell/deepl.key` |
| `argos` | nothing: offline, no account. Set up on the first translation (about 270 MB in `~/.local/share`), rougher than the others |
| `off` | no translation |

### Hyprland

- **`~/.config/shiori-shell/hypr.lua`** is loaded last by `hyprland.lua`: the place for your own window
  rules, keybindings and autostart.
- **`~/.config/shiori-shell/stage-music`** (optional, an executable file): started at login in place of rmpc
  in the music spot of the terminal stage on workspace 1. It has to open one window with the class
  `kitty-stage-music`; `hypr/modules/home.lua` places that window like the rmpc terminal.
- **Window look**: gaps, border size and colors (from the wallpaper or your own), corners, opacity,
  shadow, blur and animation speed are on the Windows page of the settings window, with a live preview.
  They are stored under `"windows"` in `settings.json`, read by `hypr/modules/style.lua` and sent to
  Hyprland at once (`hyprctl eval`), no reload needed.
- **Monitors**: without a config, every monitor uses its preferred mode. Arrange them, and set
  resolution, refresh rate, scale and rotation, on the Monitors page of the settings window: it tries a
  change for 15 s before keeping it and saves to `hypr/modules/displays.lua` (ignored by git). By hand:
  copy `hypr/modules/monitors.example.lua` to `hypr/modules/monitors.lua` (also ignored by git;
  displays.lua is loaded after it).

### Terminal

New terminals start with fastfetch: a braille picture next to the system info. The installer adds it to
`~/.bashrc` / `~/.zshrc`, unless your shell config already runs it. To use your own picture (needs chafa):

```sh
~/.config/fastfetch/bin/animefetch-art IMAGE [WIDTH]
```

### Optional programs

Features whose program is missing are hidden, not broken. Run `./install.sh --check` to see what is installed.

## Extras

### Colors for your own programs

pywal writes `~/.cache/wal/colors.json` only when a wallpaper change is over, so a program that waits for
that file changes its colors late. At the start of every color change the shell therefore writes
`~/.cache/wal/colors-fade.json`: `{"at": <start, Unix time in ms>, "ms": <length of the fade>, "colors":
[16 colors, color0 = background, color15 = text]}`. A program that can fade by itself (a CSS transition,
for example) reads it and changes together with the rest of the desktop.

### Zen Browser

Zen follows the wallpaper colors with two extras, both set up by `./install.sh` (it offers to install Zen;
a Zen installed before gets the same setup):

1. The mod **Transparent Zen** (by sameerasw), downloaded from Zen's mod store into your profile. It draws the color.
2. **zen-live**, so the colors change live instead of Zen restarting.

If you install Zen later, run `./install.sh` again (or `sudo ~/.config/wal/zen-live/install.sh` and add the
mod in Zen's settings under Mods). The settings (fonts, website colors) go into your Zen profile on the next
wallpaper change.

### VPN

The VPN picker lists every WireGuard connection of NetworkManager, from any provider. The plus button
imports `.conf` files.

The file name has to contain the two-letter country code of the server, otherwise the picker cannot
assign a flag or a place on the globe. The code may stand anywhere in the name, set apart by a dash,
dot, `#` or similar: `NL#12.conf`, `wg-NL-FREE-12.conf` and `se-got-wg-001.conf` become `vpn-nl`,
`vpn-nl-2` and `vpn-se`. Most providers name their files like this already; rename a file such as
`home.conf` to `home-de.conf` before importing it. A file without a country code still works: it
becomes `vpn-<file name>` and shows up in the list without a flag.

### VPN killswitch

The VPN picker works with NetworkManager alone. The killswitch is optional: it blocks all traffic
outside the VPN and needs root parts (nftables rules, a boot service and a sudo rule for exactly four
`nft` commands). Install it only if you want it, with `./install.sh` or
`sudo quickshell/scripts/install-killswitch.sh`.

The rules let any WireGuard tunnel through. Connections imported with the plus button work with every
server port. For a connection you set up by hand whose server does not use port 51820, add the port in
`quickshell/system/vpn-killswitch.nft` and run the install script again.

### Encrypted folders

The folder browser of the image and video editors and yazi can open encrypted folders made with
[gocryptfs](https://github.com/rfjakob/gocryptfs). A folder counts as a vault when a hidden folder with
the same name in lowercase sits next to it and contains `gocryptfs.conf`:

```sh
mkdir ~/Vault ~/.vault
gocryptfs -init ~/.vault
```

Entering `~/Vault` asks for the password. Leaving it (or quitting yazi with `q`) locks it again, and
gocryptfs locks it by itself after 3 minutes without use. In yazi, `Ctrl+L` locks it right away. No
previews of files inside a vault are written to the disk. Without such a folder nothing of this shows up.

### Wallpaper Engine

Animated scene wallpapers from Steam's Wallpaper Engine work in the wallpaper picker. They are not installed
by default, because they need the paid Wallpaper Engine on Steam:

```sh
paru -S linux-wallpaperengine-git
```

### Login screen

Without it you log in on the console (tty1) and Hyprland starts by itself. The login screen replaces that
with the lock screen's look: your wallpaper and colors, the clock, your picture. It is new and has only
been tested on Arch Linux so far.

The installer asks for it (the default is no; `./install.sh --greeter` sets it up without asking). To add
it later:

```sh
~/.config/quickshell/greeter/setup.sh
```

This installs [greetd](https://sr.ht/~kennylevinsen/greetd/), which checks the password and starts the
session; the shell only draws the screen in front of it. It appears from the next boot.

- **Accounts and sessions**: with several accounts, the arrows beside the name or `Tab` switch between them.
  With several sessions installed, a click on the pill in the upper left corner switches.
- **What it shows of you**: the login screen runs as its own user and cannot read your home folder. A copy
  of your wallpaper, its colors, your picture, the keyboard layout and the monitor arrangement is kept in
  `/var/lib/shiori-greeter/<you>/` and refreshed on every wallpaper change. Everybody on the computer can
  read that copy, like the login screen itself shows it.
- **After changes to the shell** (an update, your own edits): the login screen runs from its own copy in
  `/usr/local/share/shiori-greeter`, owned by root. `greeter/setup.sh --update` copies it again, and so
  does running `./install.sh` again. When the copy is older than the shell, a notification says so after you
  log in (`greeter/outdated.sh`, once per session), and `./install.sh --check` tells you too.
- **If it cannot start** twice in a row, greetd's plain text login appears instead. `Ctrl + Alt + F2` always
  gives you a console.
- **Remove it**: `greeter/setup.sh --remove` brings back the login on the console (greetd stays installed).

Another login screen (SDDM, GDM ...) has to be switched off first; the script tells you how.

## Uninstall

Log out of Hyprland and run from a TTY:

```sh
./install.sh --uninstall
```

It undoes what the installer set up:

- removes the links in `~/.config` and moves your old configs back from `~/.config-backup-shiori-<date>`
- takes its lines out of your shell startup files (prompt, fastfetch, Hyprland autostart)
- removes `/etc/pam.d/quickshell-lock`, its `/etc/pam.d/polkit-1` (your own one comes back if there was
  one) and, if installed, the VPN killswitch, zen-live and the login screen (you log in on the console
  again)

The shell's caches and your settings in `~/.config/shiori-shell` are only deleted if you say so. Packages
stay installed (it shows how to remove them). Delete the repo afterwards.

## Bugs and ideas

Found a bug or have an idea? [Open an issue](https://github.com/7azu/shiori-shell/issues/new/choose):
the forms ask for what helps the most. For a bug that is

- the output of `hyprctl version | head -1` and `qs --version`
- the output of `./install.sh --check` (it changes nothing)
- the last lines of the shell's log, right after the problem: `qs log --tail 200`

Pull requests are welcome too. For something bigger, open an issue first so we can talk about it.

## License

GPL-3.0, see [LICENSE](LICENSE). Fonts, flags and some templates come from other projects and keep
their own licenses: see [THIRD_PARTY.md](THIRD_PARTY.md).
