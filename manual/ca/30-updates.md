# Actualitzacions

Fristad i els teus paquets es mantenen actualitzats mitjançant _Actualitza > Fristad_ al menú d'Fristad (`Super + Space`).


Quan es publiquin noves versions, apareixerà una icona de fletxa circular a la dreta del teu rellotge. Fes-hi clic i s'iniciarà el procés d'actualització.

![update-available](images/update-available.webp)

### Quatre canals


Però si vols ajudar a detectar aquests possibles problemes, pots fer servir el canal edge. Això mantindrà els teus paquets d'Fristad seguint les últimes compilacions de desenvolupament i et permetrà actualitzar als últims paquets d'Arch tan aviat com estiguin disponibles. Només ho hauries de fer si tens experiència amb Linux i saps com recuperar un sistema que té problemes.

Abans de qualsevol versió major nova, farem la validació final utilitzant el canal RC. Si t'interessa ajudar amb el poliment final, vine a passar l'estona a #fristad-release-candidates al Discord.

Finalment, hi ha el canal dev, que enllaça Fristad directament amb una còpia git del codi font a `~/fristad`, combinada amb els paquets edge. Només hauries d'utilitzar aquest canal si ets un usuari experimentat de Linux, treballes directament a Fristad i estàs disposat a tolerar trencaments.

Pots canviar entre canals utilitzant _Actualitza > Canal_ des del menú d'Fristad (o `fristad channel set <stable|rc|edge|dev>` al terminal, amb `fristad channel current` per veure on ets).

### Canviar de nucli

Fristad arrenca amb el seu propi nucli `linux-fristad`, però pots mantenir-ne d'altres instal·lats al seu costat, com el nucli estàndard d'Arch `linux` o una compilació experimental que estiguis provant. Quan n'hi ha més d'un, _Actualitza > Nucli_ al menú d'Fristad els enumera amb una marca al costat del que arrenca per defecte. Tria'n un altre, introdueix la teva contrasenya una vegada i arrencarà després del proper reinici. Els altres nuclis romanen al menú d'arrencada, de manera que encara en pots triar un manualment si el nou per defecte et dona problemes. Al terminal, és `fristad kernel` per veure el per defecte actual, `fristad kernel list` per al que està instal·lat i `fristad kernel set <kernel>` per canviar.

### Actualitzacions de firmware

Els teus paquets no són l'única cosa que queda obsoleta. Molts portàtils i perifèrics distribueixen firmware de BIOS, SSD i dock a través del Linux Vendor Firmware Service, i _Actualitza > Firmware_ al menú d'Fristad obtindrà i instal·larà allò que el teu maquinari tingui pendent. Instal·la `fwupd` la primera vegada que l'executes. Molt de firmware només es pot escriure durant un reinici, així que no et sorprenguis si te'n demanen un.

Quan necessitis canviar un ajust al mateix BIOS, mantén premuda `Alt` al menú del sistema (`Super + Escape`) i _Reinicia_ es converteix en _Reinicia al BIOS_, que reinicia directament a la configuració del firmware sense haver d'encertar la tecla correcta a l'arrencada. Des del terminal, és `fristad system firmware`.

### Advertiment sobre les actualitzacions directes amb pacman/yay

Si ja coneixes Arch, potser tindràs la temptació d'executar simplement `pacman -Syu` o `yay -Syu` tu mateix, però si ho fas, et perdràs la instantània, les migracions i les actualitzacions de configuració que Fristad executa juntament amb els paquets nous. Per això Fristad aturarà de fet una actualització directa del sistema i t'indicarà `fristad update` en lloc d'això. (Si realment saps el que fas, la protecció et dirà com ometre-la per a una única transacció.)

### Revertir actualitzacions defectuoses

Si mai tens un problema després de fer una actualització, pots revertir el teu sistema a la instantània presa abans de l'actualització. Només cal que reiniciïs i triïs la instantània al menú de càrrega d'arrencada d'abans que comencessis l'actualització.

![bootloader](images/bootloader.webp)

Si d'alguna manera els teus fitxers de configuració s'han corromput, també pots fer una reinstal·lació d'Fristad utilitzant `fristad reinstall` al terminal. Això reinstal·larà tots els paquets per defecte d'Fristad, et posarà a stable (edge a Apple Silicon) i rebaixarà qualsevol paquet que sigui massa nou, i restablirà tots els fitxers de configuració. Tingues en compte que, en fer això, se sobreescriuran tots els canvis de configuració d'usuari que hagis fet als valors per defecte d'Fristad!
