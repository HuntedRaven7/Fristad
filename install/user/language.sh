# A language the install media preset (/etc/fristad/language) becomes this
# user's desktop language; the system step generated its locale.
code=
[[ -r /etc/fristad/language ]] && read -r code </etc/fristad/language
if [[ -n $code ]]; then
  "$FRISTAD_PATH/bin/fristad-language" seed "$code" || echo "Could not set the preset language $code" >&2
fi
