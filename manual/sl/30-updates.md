# Posodobitve

Fristad in tvoje pakete posodabljaš prek _Posodobitev > Fristad_ v meniju Fristad (`Super + Space`).


Ko izidejo nove izdaje, se bo desno od tvoje ure prikazala ikona krožne puščice. Klikni jo in postopek posodobitve se bo začel.

![update-available](images/update-available.webp)

### Štirje kanali


Če pa želiš pomagati odkriti te morebitne težave, lahko uporabljaš kanal edge. Tako bodo tvoji paketi Fristad sledili najnovejšim razvojnim gradnjam, pakete Arch pa boš lahko posodobil na najnovejše takoj, ko bodo na voljo. To naredi le, če imaš izkušnje z Linuxom in znaš obnoviti sistem, ki ima težave.

Pred vsako novo večjo izdajo bomo končno preverjanje opravili na kanalu RC. Če želiš pomagati pri zadnjem poliranju, se pridi družiti v #fristad-release-candidates na Discordu.

Na koncu je tu še kanal dev, ki Fristad poveže neposredno z git izvodom izvorne kode v `~/fristad`, v kombinaciji s paketi edge. Ta kanal uporabljaj le, če si izkušen uporabnik Linuxa, delaš neposredno na Fristadju in si pripravljen sprejeti, da se lahko stvari pokvarijo.

Med kanali lahko preklapljaš prek _Posodobitev > Kanal_ v meniju Fristad (ali z `fristad channel set <stable|rc|edge|dev>` v terminalu, s `fristad channel current` pa preveriš, kje si).

### Preklapljanje med jedri

Fristad zažene svoje jedro `linux-fristad`, zraven pa imaš lahko nameščena tudi druga, kot je privzeto jedro Arch `linux` ali poskusna gradnja, ki jo preizkušaš. Ko jih je več kot eno, jih _Posodobitev > Jedro_ v meniju Fristad prikaže s kljukico ob tistem, ki se zažene privzeto. Izberi drugo, enkrat vnesi svoje geslo in po naslednjem ponovnem zagonu se bo zagnalo to. Druga jedra ostanejo v zagonskem meniju, zato lahko eno še vedno izbereš ročno, če ti novo privzeto povzroča težave. V terminalu z `fristad kernel` vidiš trenutno privzeto jedro, z `fristad kernel list` tista, ki so nameščena, z `fristad kernel set <kernel>` pa preklopiš.

### Posodobitve vdelane programske opreme

Tvoji paketi niso edino, kar zastara. Številni prenosniki in periferne naprave ponujajo vdelano programsko opremo za BIOS, SSD in priklopne postaje prek Linux Vendor Firmware Service, _Posodobitev > Vdelana programska oprema_ v meniju Fristad pa bo prenesla in namestila vse, kar za tvojo strojno opremo čaka. Ob prvem zagonu namesti `fwupd`. Veliko vdelane programske opreme je mogoče zapisati le med ponovnim zagonom, zato ne bodi presenečen, če ga bo zahtevala.

Ko moraš spremeniti nastavitev v samem BIOS-u, drži `Alt` v sistemskem meniju (`Super + Escape`) in _Ponovni zagon_ se bo spremenil v _Ponovni zagon v BIOS_, ki se znova zažene naravnost v nastavitve vdelane programske opreme, ne da bi moral ob zagonu ujeti pravo tipko. Iz terminala je to `fristad system firmware`.

### Opozorilo o neposrednih posodobitvah s pacman/yay

Če Arch že poznaš, te bo morda zamikalo, da bi sam zagnal kar `pacman -Syu` ali `yay -Syu`, a če to narediš, boš izpustil posnetek stanja, migracije in posodobitve konfiguracije, ki jih Fristad zažene skupaj z novimi paketi. Zato bo Fristad neposredno nadgradnjo sistema dejansko ustavil in te namesto tega napotil na `fristad update`. (Če res veš, kaj počneš, ti bo varovalo povedalo, kako ga obideš za eno samo transakcijo.)

### Povrnitev po slabih posodobitvah

Če imaš po posodobitvi kdaj težave, lahko sistem povrneš na posnetek stanja, narejen pred posodobitvijo. Preprosto znova zaženi računalnik in v zagonskem meniju izberi posnetek stanja iz časa, preden si začel posodobitev.

![bootloader](images/bootloader.webp)

Če so se tvoje konfiguracijske datoteke nekako poškodovale, lahko z `fristad reinstall` v terminalu izvedeš tudi ponovno namestitev Fristadja. To bo znova namestilo vse privzete pakete Fristad, te postavilo na stable (edge na Apple Silicon), znižalo različico vseh paketov, ki so prenovi, in ponastavilo vse konfiguracijske datoteke. Upoštevaj, da bodo pri tem prepisane vse tvoje uporabniške spremembe konfiguracije privzetih nastavitev Fristadja!
