echo "Ensure installed pacman signing keyrings are trusted"

(( EUID == 0 )) || [[ " $(id -nG) " == *" wheel "* ]] || exit 0

if (( EUID != 0 )) && ! sudo -n true 2>/dev/null; then
  echo "Waiting for sudo authorization to verify pacman signing keyrings. Run fristad update as a wheel user."
  exit 75
fi

"$FRISTAD_PATH/bin/fristad-update-keyring" --local
