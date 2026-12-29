# Actualizaciones

Fristad y tus paquetes se mantienen actualizados mediante _Actualizar > Fristad_ en el menú de Fristad (`Super + Space`).


Cuando haya nuevas versiones, aparecerá un ícono de flecha circular a la derecha de tu reloj. Haz clic en él y comenzará el proceso de actualización.

![update-available](images/update-available.webp)

### Cuatro canales


Pero si quieres ayudar a detectar esos posibles problemas, puedes usar el canal edge. Eso mantendrá tus paquetes de Fristad siguiendo las compilaciones de desarrollo más recientes y te permitirá actualizar a los paquetes más recientes de Arch en cuanto estén disponibles. Solo debes hacer esto si tienes experiencia con Linux y sabes cómo recuperar un sistema que tenga problemas.

Antes de cada nuevo lanzamiento importante, haremos la validación final usando el canal RC. Si te interesa ayudar con los últimos detalles, date una vuelta por #fristad-release-candidates en Discord.

Por último, está el canal dev, que vincula Fristad directamente a una copia del código fuente obtenida con git en `~/fristad`, combinada con los paquetes edge. Solo debes usar este canal si eres un usuario experimentado de Linux, trabajas directamente en Fristad y estás dispuesto a tolerar que algo se rompa.

Puedes cambiar de canal usando _Actualizar > Canal_ desde el menú de Fristad (o `fristad channel set <stable|rc|edge|dev>` en la terminal, con `fristad channel current` para ver en cuál estás).

### Cambiar de kernel

Fristad arranca con su propio kernel `linux-fristad`, pero puedes mantener otros instalados junto a él, como el kernel `linux` estándar de Arch o una compilación experimental que estés probando. Cuando haya más de uno, _Actualizar > Kernel_ en el menú de Fristad los enumera con una marca junto al que arranca por defecto. Elige otro, ingresa tu contraseña una vez y arrancará después del próximo reinicio. Los demás kernels permanecen en el menú de arranque, así que todavía puedes elegir uno manualmente si el nuevo predeterminado te da problemas. En la terminal, usa `fristad kernel` para ver el predeterminado actual, `fristad kernel list` para ver qué está instalado y `fristad kernel set <kernel>` para cambiar.

### Actualizaciones de firmware

Tus paquetes no son lo único que se queda obsoleto. Muchas laptops y periféricos distribuyen firmware para el BIOS, el SSD y el dock a través del Linux Vendor Firmware Service, y _Actualizar > Firmware_ en el menú de Fristad descargará e instalará lo que tu hardware tenga en espera. Instala `fwupd` la primera vez que lo ejecutas. Mucho firmware solo se puede escribir durante un reinicio, así que no te sorprendas si se te pide uno.

Cuando necesites cambiar un ajuste en el propio BIOS, mantén presionada `Alt` en el menú del sistema (`Super + Escape`) y _Reiniciar_ se convertirá en _Reiniciar al BIOS_, que reinicia directamente en la configuración del firmware sin tener que presionar la tecla correcta al arrancar. Desde la terminal, usa `fristad system firmware`.

### Advertencia sobre las actualizaciones directas con pacman/yay

Si ya conoces Arch, podrías sentir la tentación de ejecutar simplemente `pacman -Syu` o `yay -Syu` por tu cuenta, pero si lo haces, te perderás la instantánea, las migraciones y las actualizaciones de configuración que Fristad ejecuta junto con los paquetes nuevos. Por eso Fristad en realidad detendrá una actualización directa del sistema y te dirigirá a `fristad update`. (Si de verdad sabes lo que haces, la protección te dirá cómo omitirla para una sola transacción).

### Revertir actualizaciones problemáticas

Si alguna vez tienes un problema después de hacer una actualización, puedes revertir tu sistema a la instantánea tomada antes de la actualización. Solo reinicia y elige en el menú de arranque la instantánea de antes de que comenzaras la actualización.

![bootloader](images/bootloader.webp)

Si de algún modo tus archivos de configuración se dañaron, también puedes realizar una reinstalación de Fristad usando `fristad reinstall` en la terminal. Esto reinstalará todos los paquetes predeterminados de Fristad, te pondrá en stable (edge en Apple Silicon) y degradará cualquier paquete que sea demasiado nuevo, y restablecerá todos los archivos de configuración. ¡Ten en cuenta que al hacer esto se sobrescribirán todos los cambios que hayas hecho en tu configuración respecto a los valores predeterminados de Fristad!
