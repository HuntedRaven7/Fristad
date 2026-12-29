# Command Metadata

Read this before adding or changing commands in `bin/`.

Commands in `bin/` can declare CLI metadata in comments near the top of the
file. `bin/fristad` scans the first 80 lines, and tests expect command metadata
to remain valid.

Supported metadata keys:

- `# fristad:group=...` - override the command group inferred from the filename
- `# fristad:name=...` - override the command name inferred from the filename
- `# fristad:summary=...` - short help text
- `# fristad:args=...` - usage arguments
- `# fristad:subcommand=<args> — <summary>` - one line per subcommand, for a command that takes subcommands (`fristad bar use <id>`, `fristad bar reset`, ...); listings and help show each on its own row with its own summary, and `args` is derived from them
- `# fristad:examples=...` - examples separated with ` | `
- `# fristad:alias=...` / `# fristad:aliases=...` - alternate routes
- `# fristad:hidden=true` - hide from default command listings
- `# fristad:requires-sudo=true` - mark commands that require sudo

Only use `fristad:examples` where there are args that need explaining.

Prefer explicit metadata for user-facing commands. Keep routes consistent with
the filename unless there is a deliberate alias or compatibility route.

Example:

```bash
# fristad:summary=Take a screenshot
# fristad:args=[smart|region|windows|fullscreen] [slurp|copy]
# fristad:examples=fristad screenshot | fristad capture screenshot region
```
