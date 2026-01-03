# things-cli

A Swift CLI for Things 3 with GTD sync support.

## Installation

```bash
swift build -c release
cp .build/release/things-cli ~/.local/bin/
```

## Usage

```bash
# List to-dos
things-cli list inbox
things-cli list today
things-cli list anytime

# Show a specific to-do
things-cli show <id>

# Add a new to-do
things-cli add "Task title" --tags "Home,Work" --when today

# Complete a to-do
things-cli complete <id>

# Uncomplete (reopen) a to-do
things-cli uncomplete <id>

# Delete a to-do
things-cli delete <id>

# List all tags
things-cli tags

# Set tags on a to-do
things-cli set-tags <id> --tags "Tag1,Tag2"

# List projects
things-cli projects

# List areas
things-cli areas

# Search (opens Things app)
things-cli search "query"
```

## GTD Sync Support

The CLI supports GTD metadata storage in notes:

```bash
things-cli add "Call Bob" --gtd-id "gtd-123" --context "@calls"
```

This stores metadata in the todo notes field:
```
---
gtd-id: gtd-123
context: @calls
```

## JSON Output

All commands output JSON for easy parsing:

```json
[
  {
    "id": "ABC123",
    "title": "Task title",
    "notes": "",
    "status": "open",
    "dueDate": null,
    "tags": ["Home"],
    "project": "",
    "area": ""
  }
]
```

## Requirements

- macOS 13+
- Things 3

## License

MIT
