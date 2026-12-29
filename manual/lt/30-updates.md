# Atnaujinimai

Fristad ir jūsų paketai atnaujinami per _Atnaujinti > Fristad_ Fristad meniu (`Super + Space`).


Kai pasirodo nauji leidimai, laikrodžio dešinėje atsiras apskritos rodyklės piktograma. Spustelėkite ją ir atnaujinimo procesas prasidės.

![update-available](images/update-available.webp)

### Keturi kanalai


Bet jei norite padėti pastebėti tas galimas problemas, galite naudoti edge kanalą. Tada jūsų Fristad paketai seks naujausias kūrimo versijas ir galėsite atnaujinti į naujausius Arch paketus, vos tik jie pasirodys. Tai darykite tik jei esate patyrę su Linux ir mokate atkurti problemų turinčią sistemą.

Prieš kiekvieną naują stambų leidimą atliksime galutinį patikrinimą naudodami RC kanalą. Jei norite padėti su galutiniu šlifavimu, užsukite į #fristad-release-candidates Discord platformoje.

Galiausiai yra dev kanalas, kuris susieja Fristad tiesiogiai su šaltinio kodo git kopija `~/fristad`, kartu su edge paketais. Šį kanalą naudokite tik jei esate patyręs Linux naudotojas, tiesiogiai dirbate su Fristad ir esate pasirengęs taikstytis su gedimais.

Kanalus galite perjungti Fristad meniu pasirinkę _Atnaujinti > Kanalas_ (arba terminale `fristad channel set <stable|rc|edge|dev>`, o `fristad channel current` parodys, kuriame esate).

### Branduolio keitimas

Fristad paleidžia savo `linux-fristad` branduolį, bet šalia jo galite laikyti įdiegtus kitus, pavyzdžiui, standartinį Arch `linux` branduolį arba eksperimentinę versiją, kurią testuojate. Kai jų yra daugiau nei vienas, _Atnaujinti > Branduolys_ Fristad meniu išvardija juos su varnele prie to, kuris paleidžiamas pagal numatytuosius nustatymus. Pasirinkite kitą, vieną kartą įveskite slaptažodį ir jis bus paleistas po kito perkrovimo. Kiti branduoliai liks įkrovos meniu, todėl vis tiek galėsite pasirinkti vieną rankiniu būdu, jei naujasis numatytasis sukels problemų. Terminale `fristad kernel` parodo dabartinį numatytąjį, `fristad kernel list` – kas įdiegta, o `fristad kernel set <kernel>` – perjungia.

### Programinės aparatinės įrangos atnaujinimai

Jūsų paketai nėra vienintelis dalykas, kuris pasensta. Daugelis nešiojamųjų kompiuterių ir išorinių įrenginių gauna BIOS, SSD ir doko programinę aparatinę įrangą per Linux Vendor Firmware Service, o _Atnaujinti > Programinė aparatinė įranga_ Fristad meniu atsisiųs ir įdiegs viską, kas laukia jūsų aparatinei įrangai. Pirmą kartą paleidus, bus įdiegtas `fwupd`. Daug programinės aparatinės įrangos galima įrašyti tik perkraunant, todėl nenustebkite, jei jūsų paprašys tai padaryti.

Kai reikia pakeisti nustatymą pačiame BIOS, sistemos meniu (`Super + Escape`) laikykite `Alt` ir _Paleisti iš naujo_ virs _Paleisti iš naujo į BIOS_ – taip sistema perkraus tiesiai į programinės aparatinės įrangos sąranką, nereikės įkrovos metu gaudyti reikiamo klavišo. Iš terminalo tai yra `fristad system firmware`.

### Įspėjimas dėl tiesioginių pacman/yay atnaujinimų

Jei jau pažįstate Arch, gali kilti pagunda tiesiog pačiam paleisti `pacman -Syu` arba `yay -Syu`, bet jei taip padarysite, praleisite momentinę kopiją, migracijas ir konfigūracijos atnaujinimus, kuriuos Fristad paleidžia kartu su naujais paketais. Todėl Fristad iš tikrųjų sustabdys tiesioginį sistemos atnaujinimą ir vietoj to nukreips jus į `fristad update`. (Jei tikrai žinote, ką darote, apsauga pasakys, kaip ją apeiti vienai operacijai.)

### Blogų atnaujinimų atšaukimas

Jei po atnaujinimo kada nors kils problemų, galite grąžinti sistemą į momentinę kopiją, padarytą prieš atnaujinimą. Tiesiog perkraukite ir įkrovos meniu pasirinkite momentinę kopiją iš laikotarpio prieš pradedant atnaujinimą.

![bootloader](images/bootloader.webp)

Jei jūsų konfigūracijos failai kaip nors buvo sugadinti, taip pat galite iš naujo įdiegti Fristad terminale naudodami `fristad reinstall`. Tai iš naujo įdiegs visus numatytuosius Fristad paketus, perjungs jus į stable (Apple Silicon atveju – edge), pažemins visus per naujus paketus ir atkirs visus konfigūracijos failus į pradinę būseną. Atkreipkite dėmesį, kad tai atlikus visi jūsų padaryti Fristad numatytųjų nustatymų pakeitimai bus perrašyti!
