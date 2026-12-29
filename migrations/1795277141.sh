echo "Remove the launchers of local image, video and music models"

# Image, video and music models no longer get a launcher of their own: Fantasi
# lists them itself. The sync takes away the ones made before that, and leaves
# the coding models' alone. Without fristad-local-ai no model can be read.
if fristad-cmd-present fristad-local-ai; then
  fristad-models-launchers
fi
