# claude-dance 💃

A small pixel-art Claude pops up on your macOS screen and dances every time Claude Code finishes a reply.

It's a single Swift file hooked into Claude Code's `Stop` hook. When a reply ends, a transparent window slides in, Claude dances for a few seconds, and the window slides away. It never takes focus and clicks pass straight through it, so you can keep working.

<p align="center"><img src="docs/demo.gif" alt="Claude dancing on the macOS screen" width="416"></p>

## Features

- **10 dance styles**: `bounce`, `wiggle`, `spin`, `jump`, `windmill`, `drive` (Claude rides a car across the screen), `snowman` (Claude builds a snowman in a Santa hat), `dragon` (Claude flies in a black dragon costume and breathes fire), `dragon-roar` (the dragon Claude roars a pillar of fire), `dragon-xmas` (the dragon Claude in a Santa hat breathes snow to build a snowman)
- **7 screen positions**: top, top corners, bottom, bottom corners, or center
- **Custom speech bubble** text, or a random default phrase
- **Adjustable duration** from 1 to 60 seconds
- **Stays out of the way**: no Dock icon, no focus stealing, clicks go through the window, and it shows on every Space and over full-screen apps
- **Lightweight**: no dependencies, one Swift file, built locally with `swiftc`

## Requirements

- macOS
- Xcode Command Line Tools (`xcode-select --install`)
- [Claude Code](https://claude.com/claude-code)

## Installation

```bash
git clone https://github.com/<your-username>/claude-dance.git
cd claude-dance
bash install.sh
```

The install script:

1. Compiles `ClaudeDance.swift` into `~/.claude/claude-dance/ClaudeDance`
2. Backs up your `~/.claude/settings.json` to `settings.json.bak-dance`
3. Adds a `Stop` hook to `settings.json` (or updates the existing one)
4. Plays a preview dance

Restart Claude Code afterward. Claude will dance at the end of every reply.

If you set `CLAUDE_CONFIG_DIR`, the script installs there instead of `~/.claude`.

## Options

Any options you pass to `install.sh` are saved into the hook, so every dance uses them:

```bash
bash install.sh "Done!" --style drive --position bottom-right --duration 6
```

| Option | Values | Default |
| --- | --- | --- |
| `[message]` (first argument) | Any text for the speech bubble | A random built-in phrase |
| `--style` | `bounce` `wiggle` `spin` `jump` `windmill` `drive` `snowman` `dragon` `dragon-roar` `dragon-xmas` | Random every time |
| `--position` | `top` `top-left` `top-right` `bottom` `bottom-left` `bottom-right` `center` | `top` |
| `--duration` | Seconds, from `1` to `60` | `10` |

To change the options, run `install.sh` again with the new ones. It rebuilds the binary and replaces the hook. Run it with no options to go back to the defaults.

You can also run the binary directly to try a style:

```bash
~/.claude/claude-dance/ClaudeDance "Hello" --style snowman --position center
```

## How it works

`install.sh` adds this entry to `~/.claude/settings.json`:

```json
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "nohup ~/.claude/claude-dance/ClaudeDance >/dev/null 2>&1 &",
            "timeout": 5
          }
        ]
      }
    ]
  }
}
```

The binary starts in the background, so the hook returns right away and never slows Claude Code down. It draws everything with Core Graphics in a borderless, transparent, click-through window, then quits by itself when the dance ends.

## Uninstall

1. Remove the `ClaudeDance` entry from `hooks.Stop` in `~/.claude/settings.json`, or restore the backup at `~/.claude/settings.json.bak-dance`
2. Delete the install folder:

   ```bash
   rm -rf ~/.claude/claude-dance
   ```

## Contributing

Issues and pull requests are welcome. New dance styles are especially welcome: add a case to `DanceStyle` and its movement in `DanceView.draw`.

## License

<!-- TODO: choose a license (e.g. MIT) and add a LICENSE file -->

---

This is an unofficial fan project and is not affiliated with or endorsed by Anthropic.
