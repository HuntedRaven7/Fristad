echo "Relink agent skill symlinks to default/agents/skills/fristad"

mkdir -p ~/.agents/skills ~/.claude/skills ~/.codex/skills ~/.pi/agent/skills
ln -sfn "$FRISTAD_PATH/default/agents/skills/fristad" ~/.agents/skills/fristad
ln -sfn "$FRISTAD_PATH/default/agents/skills/fristad" ~/.claude/skills/fristad
ln -sfn "$FRISTAD_PATH/default/agents/skills/fristad" ~/.codex/skills/fristad
ln -sfn "$FRISTAD_PATH/default/agents/skills/fristad" ~/.pi/agent/skills/fristad
