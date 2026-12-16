# rex-config

My config for [Rex](https://www.superlogical.com/rex), a terminal whose sessions
run on a server and stay alive when the app quits.

It gives Rex the keys I already use in two other tools, so the same move does
the same thing everywhere:

- **[Ghostty](https://github.com/rashedInt32/ghostty-config)**, my other
  terminal: `cmd` and `ctrl` chords for panes, tabs and font size.
- **[sluice](https://github.com/rashedInt32/sluice)**, my tmux-style session
  manager: a `ctrl+a` prefix, then one key.

Everything is in [`init.lua`](init.lua). Every binding there has a comment that
says what it does and why it sits on that key. Start with the header of that
file if you want to read the config itself.

## Keys

`prefix` means: press `ctrl+a`, let go, then press the key. A capital letter
means shift, so `prefix+T` is `ctrl+a`, then `shift+t`.

### Sessions and projects

| Key | What it does |
| --- | --- |
| `prefix+s` | Pick a project folder and open it as a session. An open project is reused, never opened twice. |
| `prefix+g`, `prefix+t` | Pick a git worktree of the current repo and open it as a session. A branch without a worktree gets one. A new name creates the branch too. |
| `prefix+y` | Go to the Claude Code session of the current folder. The first press starts it. |
| `prefix+f` | List every session and go to the one I pick. |
| `prefix+1` … `prefix+9` | Go to a session by number. |
| `cmd+shift+j`, `cmd+shift+k` | Next and previous session. No prefix, one chord per step. |
| `prefix+J`, `prefix+K` | The same, behind the prefix. |
| `prefix+0` | Back to where I was, across panes, tabs and sessions. |
| `prefix+L` | Jump to the next agent that needs me: blocked first, then errors, then finished. |

### Tabs

| Key | What it does |
| --- | --- |
| `cmd+t`, `prefix+c` | New tab in this session. |
| `prefix+n`, `prefix+p` | Next and previous tab of this session only, wrapping. |
| `prefix+w` | List this session's tabs and go to the one I pick. |
| `prefix+,` | Rename this tab. |
| `prefix+shift+1` … `9` | Go to a tab by number. |

### Panes

| Key | What it does |
| --- | --- |
| `cmd+h` `cmd+j` `cmd+k` `cmd+l` | Focus the pane on that side. `ctrl+j` and `ctrl+k` also work, as in Ghostty. |
| `ctrl+shift+h/j/k/l` | Split, with the new pane on that side. |
| `ctrl+-`, `ctrl+=` | Split below, split right. |
| `cmd+shift+enter`, `prefix+z` | Zoom the focused pane, and back. |
| `prefix+shift+arrow` | Swap the pane with its neighbour on that side. |
| `prefix+x` | Close the pane. |
| `prefix+r` | Resize mode: `h/j/k/l` or arrows resize, shift for bigger steps, `=` balances, `enter` or `escape` leaves. |
| `prefix+m` | Move mode: `h/j/k/l` or arrows move the pane to that side, `enter` or `escape` leaves. |

### App and look

| Key | What it does |
| --- | --- |
| `prefix+b` | Show or hide the sidebar. |
| `prefix+u` | Show or hide Activity: every running agent and its state. |
| `prefix+h` | Pane title bars always shown, or only under the pointer. |
| `prefix+T` | Next of my dark themes. |
| `cmd+=`, `cmd+-`, `cmd+0` | Font bigger, smaller, reset. |
| `cmd+shift+r` | Reload this config. |
| `cmd+,`, `prefix+S` | Settings. |
| `prefix+?` | Command palette. |
| `ctrl+j`, `ctrl+k` in a list | Move the highlight down and up in the command palette, the session switcher and View Activity, like fzf. Outside those lists they still move between panes. |
| `prefix+N` | New window. |
| `prefix+d` | Close the window. |
| `prefix`, then `ctrl+a` | Send a real `ctrl+a` to the program in the pane. |
| `cmd+shift+n` | Next session. It sits under `cmd+shift+j`, and I kept hitting it by mistake when it was New Window. |

## What else is in here

| File | What it is |
| --- | --- |
| `init.lua` | The keys, my own actions, and the resume rules. |
| `events.lua` | A script that runs all the time. It shows a macOS notification when a program in a pane starts a local server, with its URL. |
| `bin/rex-events` | Starts `events.lua`. `init.lua` runs it on every load, and it replaces the copy that was running, so there is only ever one. |
| `bin/rex-pick` | Runs a sluice picker in fzf inside a floating pane. The pickers in `init.lua` use Rex's own palette and only fall back to this. |
| `bin/rex-summon.swift` | A small tool for a global hotkey: show Rex, or hide it when a Rex window is in front. |
| `themes/` | My dark themes, in Ghostty's theme format. |

### The pickers

`prefix+s`, `g`, `f` and `w` are Lua actions that show their list in Rex's
command palette. It opens fully drawn, faster than a terminal picker can start.
They name sessions like my sluice scripts do, so one project is one session in
both tools. Rex shows the name in CAPS with spaces: `full-stack-effect` is
`FULL STACK EFFECT` in the sidebar. The pickers find a session in either
spelling.

### Resume rules

After a server restart Rex can start programs again. `init.lua` adds rules for
`ssh`, `lazygit` and `nvim`. Neovim comes back inside its saved session through
[persistence.nvim](https://github.com/folke/persistence.nvim). Claude Code
keeps the two environment variables my zsh wrapper sets for it in Rex.

## What you need

- Rex for Mac. I run app 1.0.1 with server 1.0.2-preview.2.
- [sluice](https://github.com/rashedInt32/sluice) for `prefix+s`: the project
  list comes from `sluice projects`. The fzf fallbacks use the scripts sluice
  installs in `~/.config/sluice/bin`.
- `git` for the worktree picker. `fzf` and `jq` for the fzf fallbacks.
- persistence.nvim, if you want Neovim to come back with its session.

Without sluice, everything except `prefix+s` and the fzf fallbacks still works.

## Install

```sh
# Keep your own config first, if you have one.
mv ~/.config/rex ~/.config/rex.old

git clone https://github.com/rashedInt32/rex-config.git ~/.config/rex
rex config check && rex config reload
```

### Themes

Rex keeps its look in the app's settings, not in `init.lua`. So the themes need
one manual step:

1. Import each file in `themes/` under Settings > Themes > Import Theme.
2. Select one, then read its ID:
   `defaults read com.superlogical.rex Workspace.darkThemeID`
3. Put your IDs in the `my_themes` list in `init.lua`. Mine are from my machine
   and will not exist on yours.

Skip this if you don't want `prefix+T`.

### The summon hotkey

```sh
swiftc -O ~/.config/rex/bin/rex-summon.swift -o ~/.config/rex/bin/rex-summon
```

Then call `~/.config/rex/bin/rex-summon` from a hotkey tool. I use a
[Karabiner](https://karabiner-elements.pqrs.org) `shell_command` on Hyper+R.
Pass another app's bundle ID as the first argument to summon that app instead.

## What is not in here

Font, padding, theme choice, sidebar and every other setting of the look live
in the app's preferences. Rex does not read them from `init.lua` yet.

## Things I learned the hard way

These held on Rex server 1.0.2-preview.2. Rex moves fast, so check before you
rely on one.

- A session created with a `command` runs it through a login shell that skips
  `~/.zshrc`. Set `interactive = true` in the terminal options, or the command
  may not be on `PATH`.
- `init.lua` has no timers. `rex.after` and `rex.every` only exist in scripts
  run with `rex do`. That is why `events.lua` is its own long-running script.
- `rex.on` in `init.lua` never fires. Event handlers also belong in a
  `rex do … --all` script.
- In such a script, `session.view` at the top level fails with a 409. Call it
  from `rex.after(0, …)`.
- A resume rule with a matcher such as `rex.match.any` next to a fixed `run`
  shows a warning on every config load. That is why only plain `nvim` and
  `nvim .` are resumed.
- With the tabs in a sidebar, Rex's own next-tab action walks into the next
  session. `tab_step` in `init.lua` stays inside the session.
- New Rex terminals start at 80x24 and get their real size a moment later. A
  picker that draws at once draws twice. `init.lua` remembers the size per
  window shape and creates the pane at that size.

## Related

- [ghostty-config](https://github.com/rashedInt32/ghostty-config), my Ghostty config
- [sluice](https://github.com/rashedInt32/sluice), sessions and prefix keys on top of zmx
- [mitosis](https://github.com/rashedInt32/mitosis), the rest of my Mac setup
