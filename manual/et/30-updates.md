# Uuendused

Fristad ja sinu paketid hoitakse ajakohasena Fristad menüü valiku _Uuendus > Fristad_ kaudu (`Super + Space`).


Kui uued väljaanded ilmuvad, ilmub sinu kellast paremale ringikujulise noole ikoon. Klõpsa seda ja uuendusprotsess käivitub.

![update-available](images/update-available.webp)

### Neli kanalit


Aga kui soovid aidata neid võimalikke probleeme märgata, võid kasutada edge kanalit. See hoiab sinu Fristad paketid uusimate arendusversioonide jälil ja laseb sul uuendada uusimatele Arch pakettidele kohe, kui need saadaval on. Peaksid seda tegema ainult siis, kui oled Linuxiga kogenud ja tead, kuidas probleemidega süsteemi taastada.

Enne iga uut suuremat väljaannet teeme lõplikku valideerimist RC kanali abil. Kui oled huvitatud lõpliku lihvimisega aitamisest, tule veeda aega Discordi kanalis #fristad-release-candidates.

Lõpuks on dev kanal, mis seob Fristad otse lähtekoodi git väljavõttega kaustas `~/fristad`, koos edge pakettidega. Peaksid seda kanalit kasutama ainult siis, kui oled kogenud Linuxi kasutaja, töötad otse Fristad kallal ja oled valmis purunemist taluma.

Kanalite vahel saad vahetada Fristad menüü valiku _Uuendus > Kanal_ abil (või terminalis käsuga `fristad channel set <stable|rc|edge|dev>`, kusjuures `fristad channel current` näitab, kus sa oled).

### Kernelite vahetamine

Fristad käivitab oma `linux-fristad` kerneli, aga võid selle kõrvale paigaldatuna hoida teisi, nagu Archi standardse `linux` kerneli või katsetatava eksperimentaalse versiooni. Kui neid on rohkem kui üks, loetleb Fristad menüü valik _Uuendus > Kernel_ need üles koos linnukesega selle kõrval, mis vaikimisi käivitub. Vali teine, sisesta üks kord oma parool ja see käivitub pärast järgmist taaskäivitust. Teised kernelid jäävad alglaadimismenüüsse, nii et saad ikka käsitsi ühe valida, kui uus vaikesäte sulle probleeme tekitab. Terminalis on `fristad kernel` praeguse vaikesätte nägemiseks, `fristad kernel list` selleks, mis on paigaldatud, ja `fristad kernel set <kernel>` vahetamiseks.

### Püsivara uuendused

Sinu paketid pole ainsad asjad, mis aeguvad. Paljud sülearvutid ja välisseadmed edastavad BIOS-i, SSD ja doki püsivara Linux Vendor Firmware Service kaudu ning Fristad menüü valik _Uuendus > Püsivara_ toob ja paigaldab ära kõik, mis sinu riistvara ootab. See paigaldab `fwupd` esimesel korral, kui seda käivitad. Palju püsivara saab kirjutada ainult taaskäivituse ajal, nii et ära imesta, kui sinult üht küsitakse.

Kui pead BIOS-is endas mõnda sätet muutma, hoia süsteemimenüüs (`Super + Escape`) all klahvi `Alt` ja _Taaskäivita_ muutub valikuks _Taaskäivita BIOS-i_, mis taaskäivitub otse püsivara häälestusse, ilma et peaksid alglaadimisel õiget klahvi tabama. Terminalist on see `fristad system firmware`.

### Hoiatus otseste pacman/yay uuenduste kohta

Kui oled Archiga juba tuttav, võib sul tekkida kiusatus käivitada lihtsalt ise `pacman -Syu` või `yay -Syu`, aga kui sa seda teed, jääd ilma hetktõmmisest, migratsioonidest ja konfiguratsiooniuuendustest, mida Fristad koos uute pakettidega käivitab. Seepärast peatab Fristad tegelikult otsese süsteemiuuenduse ja suunab sind hoopis käsu `fristad update` juurde. (Kui sa tõesti tead, mida teed, ütleb valve sulle, kuidas sellest ühe tehingu korral mööda pääseda.)

### Vigaste uuenduste tagasivõtmine

Kui sul kunagi pärast uuendamist probleem tekib, saad oma süsteemi taastada uuenduse eel tehtud hetktõmmisele. Lihtsalt taaskäivita ja vali alglaadimismenüüst hetktõmmis ajast enne uuenduse alustamist.

![bootloader](images/bootloader.webp)

Kui sinu konfiguratsioonifailid on kuidagi rikutud, saad terminalis käsuga `fristad reinstall` teha ka Fristad uuesti paigaldamise. See paigaldab uuesti kõik Fristad vaikepaketid, paneb sind stable kanalile (Apple Siliconil edge kanalile) ja alandab kõik liiga uued paketid ning lähtestab kõik konfiguratsioonifailid. Pane tähele, et kõik sinu kasutaja konfiguratsioonimuudatused Fristad vaikesätetele kirjutatakse seda tehes üle!
