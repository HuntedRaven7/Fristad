# Ažuriranja

Fristad i vaši paketi održavaju se ažurnima putem _Ažuriranje > Fristad_ u izborniku Fristad (`Super + Space`).


Kada budu objavljena nova izdanja, desno od vašeg sata pojavit će se ikona kružne strelice. Kliknite je i postupak ažuriranja će započeti.

![update-available](images/update-available.webp)

### Četiri kanala


Ali ako želite pomoći u uočavanju tih potencijalnih problema, možete koristiti kanal edge. To će vaše Fristad pakete održavati na najnovijim razvojnim buildovima i omogućuje vam ažuriranje na najnovije Arch pakete čim postanu dostupni. To biste trebali činiti samo ako ste iskusni s Linuxom i znate kako oporaviti sustav koji ima problema.

Prije svakog novog većeg izdanja, završnu ćemo validaciju provoditi pomoću kanala RC. Ako ste zainteresirani pomoći u završnom dotjerivanju, dođite družiti se u #fristad-release-candidates na Discordu.

Na kraju, tu je kanal dev, koji Fristad povezuje izravno s git checkoutom izvornog koda u `~/fristad`, u kombinaciji s paketima edge. Ovaj kanal trebali biste koristiti samo ako ste iskusan korisnik Linuxa, radite izravno na Fristadju i spremni ste tolerirati lomove.

Između kanala možete se prebacivati pomoću _Ažuriranje > Kanal_ iz izbornika Fristad (ili `fristad channel set <stable|rc|edge|dev>` u terminalu, uz `fristad channel current` da vidite gdje ste).

### Prebacivanje kernela

Fristad podiže vlastiti kernel `linux-fristad`, ali uz njega možete imati instalirane i druge, poput standardnog Arch kernela `linux` ili eksperimentalnog builda koji testirate. Kada ih ima više od jednog, _Ažuriranje > Kernel_ u izborniku Fristad navodi ih s kvačicom pored onoga koji se podiže prema zadanim postavkama. Odaberite drugi, jednom unesite lozinku i on će se podići nakon sljedećeg ponovnog pokretanja. Ostali kerneli ostaju u izborniku za podizanje sustava, pa i dalje možete ručno odabrati jedan ako vam novi zadani stvara probleme. U terminalu, `fristad kernel` prikazuje trenutni zadani, `fristad kernel list` što je instalirano, a `fristad kernel set <kernel>` služi za prebacivanje.

### Ažuriranja firmwarea

Nisu samo vaši paketi ono što zastarijeva. Mnogi prijenosnici i periferni uređaji isporučuju BIOS, SSD i firmware za dock putem Linux Vendor Firmware Service, a _Ažuriranje > Firmware_ u izborniku Fristad dohvatit će i instalirati sve što vaš hardver čeka. Pri prvom pokretanju instalira `fwupd`. Dosta firmwarea može se zapisati samo tijekom ponovnog pokretanja, pa se nemojte iznenaditi ako vas zatraži jedno.

Kada trebate promijeniti postavku u samom BIOS-u, držite `Alt` u izborniku sustava (`Super + Escape`) i _Ponovno pokretanje_ pretvara se u _Ponovno pokretanje u BIOS_, što ponovno pokreće izravno u postavke firmwarea bez potrebe da hvatate pravu tipku pri podizanju sustava. Iz terminala, to je `fristad system firmware`.

### Upozorenje o izravnim pacman/yay ažuriranjima

Ako ste već upoznati s Archom, možda ćete doći u iskušenje da sami samo pokrenete `pacman -Syu` ili `yay -Syu`, ali ako to učinite, propustit ćete snapshot, migracije i ažuriranja konfiguracije koje Fristad pokreće zajedno s novim paketima. Zato će Fristad zapravo zaustaviti izravnu nadogradnju sustava i uputiti vas na `fristad update`. (Ako doista znate što radite, zaštita će vam reći kako je zaobići za jednu transakciju.)

### Vraćanje loših ažuriranja

Ako ikada imate problem nakon što napravite ažuriranje, možete vratiti sustav na snapshot snimljen prije ažuriranja. Samo ponovno pokrenite i odaberite snapshot u izborniku za podizanje sustava iz vremena prije nego što ste započeli ažuriranje.

![bootloader](images/bootloader.webp)

Ako su vaše konfiguracijske datoteke nekako oštećene, možete također izvršiti ponovnu instalaciju Fristadja pomoću `fristad reinstall` u terminalu. To će ponovno instalirati sve zadane Fristad pakete, staviti vas na stable (edge na Apple Silicon) i vratiti na stariju verziju sve pakete koji su previše novi, te resetirati sve konfiguracijske datoteke. Imajte na umu da će sve vaše korisničke promjene konfiguracije zadanih postavki Fristadja pri tome biti prepisane!
