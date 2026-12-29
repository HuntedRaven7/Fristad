# Mac palaikymas

## Fristad, skirta Apple Silicon

Fristad, skirta Apple Silicon, yra oficialus Omacom sprendimas, pirmą kartą išleistas kartu su Fristad 4.5. Ji įdiegiama šalia macOS, o paleidžiant Mac pasirenkate vieną iš dviejų.

Gavote pranešimą apie Fristad Mac? Eikite į [Perėjimas iš Fristad Mac](#coming-from-fristad-mac).

Ji veikia šiuose Mac kompiuteriuose:

| Mac | Lustai |
| --- | --- |
| MacBook Air | M1, M2, M3 |
| MacBook Pro | M1, M1 Pro, M1 Max, M2, M2 Pro, M2 Max, M3, M3 Pro, M3 Max |
| MacBook Neo | A18 Pro |
| Mac mini | M1, M2, M2 Pro |
| Mac Studio | M1 Max, M1 Ultra, M2 Max, M2 Ultra |
| iMac | M1, M3 |
| Mac Pro | M2 Ultra |

M4 ir naujesni Mac kompiuteriai dar nepalaikomi. M4 palaikymas testuojamas edge kanale ir pasirodys kitas. Diegimo programa patikrina jūsų Mac prieš ką nors pakeisdama.

Bet kuriame Apple Silicon Mac kompiuteryje, įskaitant M4 ir naujesnius, Fristad galite paleisti virtualioje mašinoje su [Try Fristad](https://github.com/omacom/try-fristad).

### Ko jums reikia

- macOS 15 Sequoia arba naujesnės versijos ir administratoriaus paskyros
- Laisvos vietos diske Fristad. Diegimo programa pasiūlo dydį ir leidžia jį pakeisti.
- Mac atsarginės kopijos, maitinimo ir interneto ryšio. Diegimas atsisiunčia kelis gigabaitus.

### Diegimas

Diegiate iš macOS. Įdiekite Fristad Installer su [Homebrew](https://brew.sh):

```sh
brew install omacom/mac/fristad
```

Arba atsisiųskite Fristad Installer iš [https://github.com/HuntedRaven7/Fristad](https://github.com/HuntedRaven7/Fristad#install) ir atidarykite ją.

Diegimo programa patikrina jūsų Mac, parodo planą ir atlaisvina vietos Fristad sumažindama macOS skaidinį. macOS lieka diske, o USB disko nereikia. Baigus pirmąjį etapą, ji padeda užbaigti sąranką macOS Recovery: išjunkite, laikykite maitinimo mygtuką, kol pasirodys „Loading startup options“, pasirinkite Fristad ir atlikite veiksmus.

Per pirmąjį paleidimą Fristad paprašo slaptažodžio, kuriuo šifruojamas jos diskas. Atkūrimo rakto nėra: jei pamiršite slaptažodį, jūsų Fristad failų atkurti nepavyks.

Norėdami vėliau perjungti tarp Fristad ir macOS, išjunkite, tada laikykite maitinimo mygtuką, kol pasirodys paleidimo parinktys, ir pasirinkite vieną.

### Perėjimas iš Fristad Mac

Fristad Mac dabar yra Fristad, skirtos Apple Silicon, dalis, ir palaikomas kiekvienas Mac, kuriame ji veikė. Jūsų dabartinis diegimas veikia toliau, o jo sistemos paketai vis dar atnaujinami, tačiau Fristad atnaujinimų jis daugiau nebegaus. Termino nėra ir atnaujinimo vietoje nėra: pasidarote atsarginę kopiją, pašalinate seną diegimą, įdiegiate iš naujo ir atkuriate. 2–5 veiksmai atliekami macOS, todėl prieš paleisdami iš naujo atidarykite šį puslapį telefone.

1. **Pasidarykite atsarginę kopiją iš Fristad, ne Mac kompiuteryje.** Pašalinus seną diegimą jis ištrinamas, o macOS negali skaityti Fristad disko. Nukopijuokite savo namų aplanką į išorinį diską arba kitą kompiuterį, įskaitant SSH ir GPG raktus, naršyklės profilius ir nepaskelbtą darbą. Išsaugokite paketų sąrašą su `pacman -Qqe > ~/packages.txt`. Pasidarykite ir macOS atsarginę kopiją, nes tiek šalinant, tiek diegiant keičiamas jos disko dydis.
2. **Paleiskite Mac su macOS.** Išjunkite, laikykite maitinimo mygtuką, kol pasirodys paleidimo parinktys, ir pasirinkite macOS.
3. **Įdiekite Fristad Installer**, kaip parodyta skyriuje [Diegimas](#installing).
4. **Pašalinkite seną diegimą.** Atidarykite Fristad Installer ir pasirinkite Installation > Remove Fristad. Ji parodo, ką ištrins, ir grąžina vietą macOS. Jei ji neatpažįsta jūsų diegimo, sustoja nepakeitusi disko. Pagalbos klauskite [Discord](https://github.com/HuntedRaven7/Fristad/discussions), o ne trinkite skaidinius ranka, nes taip galite ištrinti macOS.
5. **Įdiekite Fristad, skirtą Apple Silicon**, naudodami diegimo programą.
6. **Atkurkite failus.** Grąžinkite nustatymus po dalį, o ne kopijuokite visą `~/.config` ant naujų numatytųjų, nes seni nustatymai gali juos perrašyti.

### Naudinga žinoti

- M1 ir M2 MacBook kompiuteriuose iš miego režimo pažadinkite atidarydami dangtį arba paspausdami maitinimo mygtuką.
- Klausimai ar problemos: klauskite mūsų [Discord](https://github.com/HuntedRaven7/Fristad/discussions).

[Diegimo programos README](https://github.com/HuntedRaven7/fristad-mac-installer#readme) aprašomi leidimų kanalai, diegimo programos atnaujinimas ir Fristad pašalinimas.

## Intel Mac kompiuteriai

Atlikę paprastą bandymą, vien įdiegę Fristad 2019 m. MacBook Pro pasiekėme 36% našumo padidėjimą.

 ![macbook-fristad](images/macbook-fristad.webp)

### Fristad diegimas Mac kompiuteryje

Fristad šiuo metu palaiko buvimą **vienintele** įdiegta OS. Diegimo metu diskas bus išvalytas, o MacOS nebebus galima paleisti.

Jei norėsite, vėliau ją vis tiek galėsite atkurti per Internet Recovery.

Šioje dalyje laikysime, kad jau peržiūrėjote [Darbo pradžia](02-getting-started.md) ir turite paruoštą USB diską. Jei ne, eikite ir padarykite tai dabar.

#### Secure Boot išjungimas

Norint paleisti paleidžiamąjį USB, taip pat ir OS, būtina išjungti Apple Secure Boot. Norėdami ją išjungti, atlikite šiuos veiksmus:

1. Išjunkite Mac
2. Įjunkite jį ir _nedelsdami_ paspauskite bei laikykite Command-R, kol pamatysite įkėlimo ekraną
3. Pasirinkite savo naudotoją ir, jei būsite paraginti, įveskite slaptažodį
4. Patekę į atkūrimo ekraną, meniu juostoje pasirinkite **Utilities > Startup Security Utility**
5. Kai būsite paraginti, įveskite slaptažodį tapatybei patvirtinti
6. Secure Boot parinktyse pasirinkite „No Security“
7. External Boot parinktyse pasirinkite „Allow booting from external or removable media“

#### Diegimo pradžia

1. Įkiškite USB diską
2. Paleiskite Mac iš naujo ir _nedelsdami_ paspauskite bei laikykite Option, kol pamatysite paleidimo įrenginių ekraną
3. Pasirinkite oranžinį EFI Boot įrenginį
4. Atlikite [diegimą kaip įprasta](02-getting-started.md)

Diegimo programa aptinka Mac aparatinę įrangą ir automatiškai pritaiko reikiamus pataisymus: Broadcom Wi-Fi tvarkykles ir programinę-aparatinę įrangą, FaceTime HD kameros tvarkyklę kompiuteriuose su Broadcom 1570 (jos programinė-aparatinė įranga atsisiunčiama iš Apple, kai Mac prisijungia prie interneto, nes diegimo programa veikia neprisijungusi), SPI klaviatūros tvarkyklę MacBook modeliuose, kuriems jos reikia, ir NVMe pristabdymo pataisymą tiems patiems modeliams.

### Žinomi apribojimai

Bendruomenės nariai nuolat dirba ieškodami šių iššūkių sprendimų, todėl jei tai jums kelia problemų, prisijunkite prie #fristad-on-other mūsų [Discord](https://github.com/HuntedRaven7/Fristad/discussions) ir pažiūrėkite, ar nėra naujausių jų sprendimo būdų.

#### FaceTime HD kamera

Kameros tvarkyklė užstrigdo kompiuterį, jei ji įkelta Mac užmigdant, todėl ji pirmiausia iškeliama. Jos negalima iškelti, kol programa laiko kamerą atidarytą, todėl užmigdymas atšaukiamas pranešimu, kuriame įvardijama programa: uždarykite ją ir užmigdykite dar kartą. Tai apima automatinį užmigdymą esant kritiniam akumuliatoriaus lygiui ir pristabdymą, po kurio užmigdomas, kuris atmetamas prieš pristabdant. Įprastą pristabdymą atmeta pati tvarkyklė, kol kamera atidaryta, be pranešimo.

Kameros programinė-aparatinė įranga atsisiunčiama iš Apple, todėl kamera veikia tik tada, kai Mac jau buvo prisijungęs prie interneto. Atsisiuntimas prasideda paleidžiant ir kartojamas kas 15 minučių, kol problema yra tinklas; jei Apple failas pasikeitė, jis sustoja ir laukia Fristad atnaujinimo. Jei kamera nepasirodo, `journalctl -u facetimehd-firmware-fetcher` pasako, kodėl, `sudo systemctl restart facetimehd-firmware-fetcher` bando dar kartą, o paleidimas iš naujo įkelia tvarkyklę, jei atsisiuntimas baigėsi, bet kameros vis dar nėra.

#### Įrenginiai su T1 lustu

Apple T1 lustas buvo pristatytas 2016 m. pabaigoje ir naudotas tik pirmos kartos MacBook Pro modeliuose su Touch Bar.
- MacBook Pro 13 colių (2016, du Thunderbolt 3 prievadai) – Modelis: A1706
- MacBook Pro 13 colių (2016, keturi Thunderbolt 3 prievadai) – Modelis: A1708
- MacBook Pro 15 colių (2016) – Modelis: A1707

#### Žinomos problemos

- Touch Bar neveikia
- Garsas neveikia

#### Įrenginiai su T2 lustu

Apple T2 Security Chip buvo pristatytas 2017 m. T2 lustas buvo nutrauktas pereinant prie Apple silicon (M serijos lustų) nuo 2020 m.

- iMac Pro (2017) – Modelis: A1862
- MacBook Pro 13 colių (2018, keturi Thunderbolt 3 prievadai) – Modelis: A1989
- MacBook Pro 15 colių (2018) – Modelis: A1990
- MacBook Air (Retina, 13 colių, 2018) – Modelis: A1932
- Mac mini (2018) – Modelis: A1998
- MacBook Pro 13 colių (2019, du Thunderbolt 3 prievadai) – Modelis: A2159
- MacBook Pro 13 colių (2019, keturi Thunderbolt 3 prievadai) – Modelis: A2178
- MacBook Pro 15 colių (2019) – Modelis: A1990
- iMac (Retina 5K, 27 colių, 2020) – Modelis: A2115 (iMac20,1 and iMac20,2)
- MacBook Pro 13 colių (2020, du Thunderbolt 3 prievadai) – Modelis: A2265
- MacBook Pro 15 colių (2020) – Modelis: A1990

Šiuose modeliuose diegimo programa automatiškai nustato pataisytą `linux-t2` branduolį, T2 garso konfigūraciją, Apple Broadcom Wi-Fi/Bluetooth programinę-aparatinę įrangą ir ventiliatoriaus valdymą per `t2fanrd`. Touch Bar veikia naudodama branduolyje įtaisytą Boot Camp stiliaus palaikymą.

#### iMac Retina 5K (2017)

2017 m. 27 colių iMac neturi T2 lusto, todėl diegimo programa jį nustato kaip kitus Intel Mac kompiuterius.

- iMac (Retina 5K, 27 colių, 2017) – Modelis: A1419

#### Žinomos problemos

- Ekranas neveikia savo natūraliąja 5120×2880 raiška: panelė sudaryta iš dviejų plytelių, o standartinė tvarkyklė apšviečia tik vieną
- Garsas neveikia
- Ryškumo valdymas neturi jokio poveikio
- Miego režimas užstrigdo kompiuterį; jį atkuria tik maitinimo ciklas

Šiam modeliui skirtas bendruomenės pataisų įrankis sutvarko ekraną, garsą ir ryškumą: [fristad-imac18-3](https://github.com/ahmadtv/fristad-imac18-3).
