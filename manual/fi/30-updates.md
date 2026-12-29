# Päivitykset

Fristad ja pakettisi pysyvät ajan tasalla Fristad-valikon kohdasta _Päivitys > Fristad_ (`Super + Space`).


Kun uusia julkaisuja ilmestyy, kellosi oikealle puolelle ilmestyy ympyränuolikuvake. Napsauta sitä, niin päivitysprosessi käynnistyy.

![update-available](images/update-available.webp)

### Neljä kanavaa


Mutta jos haluat auttaa havaitsemaan nämä mahdolliset ongelmat, voit käyttää edge-kanavaa. Se pitää Fristad-pakettisi seuraamassa uusimpia kehitysversioita ja antaa sinun päivittää uusimpiin Arch-paketteihin heti, kun ne ovat saatavilla. Tee näin vain, jos olet kokenut Linux-käyttäjä ja tiedät, miten ongelmiin joutunut järjestelmä palautetaan.

Ennen jokaista uutta suurta julkaisua teemme lopullisen validoinnin RC-kanavalla. Jos olet kiinnostunut auttamaan viimeistelyssä, tule viettämään aikaa Discordissa kanavalle #fristad-release-candidates.

Lopuksi on dev-kanava, joka linkittää Fristadn suoraan lähdekoodin git-työkopioon kansiossa `~/fristad` yhdistettynä edge-paketteihin. Käytä tätä kanavaa vain, jos olet kokenut Linux-käyttäjä, työskentelet suoraan Fristadn parissa ja olet valmis sietämään rikkoutumista.

Voit vaihtaa kanavien välillä Fristad-valikon kohdasta _Päivitys > Kanava_ (tai terminaalissa komennolla `fristad channel set <stable|rc|edge|dev>`, ja komennolla `fristad channel current` näet, millä kanavalla olet).

### Ytimien vaihtaminen

Fristad käynnistyy omalla `linux-fristad`-ytimellään, mutta voit pitää sen rinnalla asennettuna muitakin, kuten Archin vakio-`linux`-ytimen tai testaamasi kokeellisen version. Kun ytimiä on useampi kuin yksi, Fristad-valikon _Päivitys > Ydin_ listaa ne ja näyttää valintamerkin sen vieressä, joka käynnistyy oletuksena. Valitse toinen, syötä salasanasi kerran, niin se käynnistyy seuraavan uudelleenkäynnistyksen jälkeen. Muut ytimet pysyvät käynnistysvalikossa, joten voit silti valita sellaisen käsin, jos uudesta oletuksesta on sinulle harmia. Terminaalissa `fristad kernel` näyttää nykyisen oletuksen, `fristad kernel list` asennetut ytimet ja `fristad kernel set <kernel>` vaihtaa ytimen.

### Laiteohjelmistopäivitykset

Pakettisi eivät ole ainoa asia, joka vanhenee. Monet kannettavat ja oheislaitteet toimittavat BIOS-, SSD- ja telakka-laiteohjelmistonsa Linux Vendor Firmware Servicen kautta, ja Fristad-valikon _Päivitys > Laiteohjelmisto_ hakee ja asentaa kaiken, mitä laitteistollesi on odottamassa. Se asentaa `fwupd`:n ensimmäisellä käyttökerralla. Moni laiteohjelmisto voidaan kirjoittaa vain uudelleenkäynnistyksen aikana, joten älä ylläty, jos sinua pyydetään käynnistämään kone uudelleen.

Kun sinun täytyy muuttaa jotain asetusta itse BIOSissa, pidä `Alt` pohjassa järjestelmävalikossa (`Super + Escape`), niin _Käynnistä uudelleen_ muuttuu muotoon _Käynnistä uudelleen BIOSiin_, joka käynnistää koneen suoraan laiteohjelmiston asetuksiin ilman, että sinun täytyy osua oikeaan näppäimeen käynnistyksen aikana. Terminaalissa komento on `fristad system firmware`.

### Varoitus suorista pacman/yay-päivityksistä

Jos Arch on sinulle jo tuttu, saatat tuntea houkutusta ajaa vain `pacman -Syu` tai `yay -Syu` itse, mutta jos teet niin, ohitat tilannekuvan, migraatiot ja asetuspäivitykset, jotka Fristad ajaa yhdessä uusien pakettien kanssa. Siksi Fristad itse asiassa pysäyttää suoran järjestelmäpäivityksen ja ohjaa sinut sen sijaan käyttämään komentoa `fristad update`. (Jos todella tiedät, mitä teet, suoja kertoo, miten sen voi ohittaa yksittäisen toimenpiteen ajaksi.)

### Huonojen päivitysten palauttaminen

Jos sinulla on koskaan ongelma päivityksen tekemisen jälkeen, voit palauttaa järjestelmäsi päivitystä ennen otettuun tilannekuvaan. Käynnistä vain uudelleen ja valitse käynnistyslatausvalikosta tilannekuva ajalta ennen päivityksen aloittamista.

![bootloader](images/bootloader.webp)

Jos asetustiedostosi ovat jotenkin vioittuneet, voit myös tehdä Fristadn uudelleenasennuksen terminaalissa komennolla `fristad reinstall`. Tämä asentaa uudelleen kaikki Fristadn oletuspaketit, siirtää sinut stable-kanavalle (Apple Siliconilla edge-kanavalle), alentaa liian uusien pakettien version ja nollaa kaikki asetustiedostot. Huomaa, että kaikki Fristadn oletuksiin tekemäsi omat asetusmuutokset korvataan tämän myötä!
