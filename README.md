# claude-skills

Personal collection of Claude Code skills and commands.

## Structure

```
claude-skills/
├── skills/
│   └── <skill-name>/
│       └── SKILL.md          ← skill prompt loaded by Claude Code
└── commands/
    └── <skill-name>.md       ← slash command definition
```

## Skills

| Skill | Command | Description |
|-------|---------|-------------|
| [make-svg](skills/make-svg/SKILL.md) | `/make-svg` | Convert a Mermaid `.mmd` file to a professionally styled, self-contained SVG |
| [m365-eligibility-renew](skills/m365-eligibility-renew/SKILL.md) | `/m365-eligibility-renew` | Renew expired and expiring M365 eligibilities via M365 Pulse Identity Hub (Playwright) |

## Installing on a new machine

Run the install script to symlink (or copy) skills and commands into `~/.claude`:

```bash
bash install.sh
```

Or manually:

```bash
# Copy skills
cp -r skills/* ~/.claude/skills/

# Copy commands
cp commands/* ~/.claude/commands/
```

## Adding a new skill

1. Create `skills/<skill-name>/SKILL.md`
2. Create `commands/<skill-name>.md` (the slash command definition)
3. Add a row to the table above
4. Run `install.sh` to apply locally
