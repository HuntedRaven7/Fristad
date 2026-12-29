# Alustamine

Fristad paigaldatakse ISO abil. Saad valida täisketta paigalduse vahel, mis võtab kogu ketta üle, või vaba ruumi paigalduse vahel, mis paneb Fristad ketta jaotamata ruumi — nii saad topeltbuutida Windowsi või mõne muu operatsioonisüsteemi kõrvale (vaata [topeltbuudiga paigaldus](50-dual-boot-install.md) — pane tähele, et Windowsis pead esmalt BitLockeri välja lülitama). Mõlemal juhul on paigaldus vaikimisi täielikult krüptitud ja täisketta valik pühib valitud ketta puhtaks, nii et olemasoleva ketta kasutamisel tee kindlasti enne varukoopia!

Apple Silicon Macil paigaldad selle asemel macOS-ist, ilma ISO või USB-mälupulgata. Vaata [Fristad Apple Siliconile](44-mac-support.md#fristad-for-apple-silicon).

[Laadi esmalt alla Fristad ISO](https://github.com/HuntedRaven7/Fristad), pane see USB-mälupulgale (kasuta Windowsis [Rufus](https://rufus.ie/), Macis [balenaEtcher](https://etcher.balena.io/) või Linuxis [caligula](https://github.com/ifd3f/caligula)) ja buudi pulgalt.

Lülita enne USB-mälupulgalt buutimist UEFI sätetes **Secure Boot** välja, kuid jäta **TPM 2.0** sisse. [Secure Booti saad seadistada](48-security.md#secure-boot) siis, kui Fristad on paigaldatud.

Seejärel vasta konfiguratsiooniküsimustele ja kinnita need nii:

 ![install-config](images/install-config.webp)

Seejärel vali paigaldamiseks ketas, istu maha ja vaata paigaldusetendust. Kiireimatel tänapäevastel masinatel saab sellega valmis alla minutiga, kuid isegi vanemal arvutil ei tohiks see võtta üle 5 minuti.

 ![install-done](images/install-done.webp)

Nüüd oled Fristadks valmis!

### Kasuta juhtmega või 2.4ghz klaviatuuri!

Täisketta krüptimine ei lase sul käivitamisel parooli Bluetoothi klaviatuurilt sisestada. Nii nagu sa ei saa PC-l Bluetoothi klaviatuuri BIOS-i sisenemiseks kasutada. Sul on vaja klaviatuuri, mis kasutab kas 2.4ghz donglit või kaablit (mis on latentsuse poolest nagunii palju meeldivam!). Mulle endale meeldib väga [Lofree Flow84](https://www.lofree.co/products/lofree-flow-the-smoothest-mechanical-keyboard)!

### Teisele omanikule paigaldamine

Kui seadistad masinat kellelegi teisele — pereliikmele, uuele töötajale, ostjale — ei tohiks sa isiklikele küsimustele tema eest vastata. Vajuta paigaldaja päris esimesel ekraanil (klaviatuuri valikul) `Ctrl + C` ja Fristad pakub selle asemel võimalust valmistada masin ette teise omaniku jaoks. Süsteem paigaldatakse kohe, kuid kogu isiklik seadistus — klaviatuuripaigutus, kasutajanimi, parool — lükatakse edasi ajani, mil masin esimest korda käivitub. Ketas on endiselt krüptitud ja paroolist, mille uus omanik sellel esimesel käivitamisel valib, saab ka krüptimisparool. (Masina, mida oled juba kasutanud, saab üle anda ka ilma uuesti paigaldamata — vaata [arvuti lähtestamine](48-security.md).)

### Järelevalveta paigaldused

ISO saab paigaldada ka täiesti iseseisvalt — ilma klaviatuuri, ilma viisardita — kui sellele antakse konfiguratsioon teisel kettal. Nii saad käsitleda Fristad't VM-ide ja masinapargi masinate baaskujutisena. Vaata [järelevalveta paigaldused](51-unattended-installs.md).

### Krüptimine

Fristad paigaldatakse alati krüptimisega. See on turvaline ja vastutustundlik valik iga arvuti puhul, mis võib kaduma minna või varastatud saada. Sa ei taha, et keegi, kellel on juurdepääs sinu riistvarale, saaks sinu andmetele ligi!

Masina puhul, mis peab käivituma nii, et kedagi pole kettaparooli sisestamas, näiteks kaugmasin või masin, mille oled agendile üle andnud, lülita selle asemel sisse [paroolita sisselogimine](48-security.md#passwordless-login).

### Keel

Fristad räägib 50 keelt — sama komplekti nagu https://github.com/HuntedRaven7/Fristad — ja vaikekeel on inglise keel. Vahetamiseks ava Fristad menüü ja mine _Setup > Region > Language_ või käivita terminalis `fristad language <code>` (`fristad language list` näitab koode). Menüü, töölaud ja Fristad enda teavitused vahetavad keelt kohe ning iga rakendus, mille pärast seda avad, järgneb samuti. Rakendused, mis olid juba avatud, vahetuvad, kui need taaskäivitad.

Et keelt säilitada, kuid kirjutada kuupäevad, kellaajad, numbrid, raha, ühikud ja paberisuurused nii, nagu teine piirkond seda teeb (näiteks inglise keel Euroopa kuupäevade ja 24-tunnise kellaga), vali piirkond jaotuses _Setup > Region > Formats_, kus iga valik näitab näidist, või käivita `fristad region formats <code>` (`fristad region formats list` näitab koode). _Same as language_ viib tagasi keele enda vormingute juurde. Nagu keelevahetuski, jõuab see rakendusteni, mille pärast seda avad.

Fristad tuleb kahes väljaandes. Hiina väljaandel on Fristad Hiina peeglid ja rakendused, mis töötavad Mandri-Hiinas blokeeritud rakenduste asemel, koos nende kiirklahvidega; globaalne väljaanne on kõik muu. Paigaldaja valib Hiina väljaande Mandri-Hiina ajavööndi järgi. Vahetamiseks vali _Setup > Region > Edition_ alt _China_ või _Global_ või käivita `fristad region set cn` või `fristad region set global`. See lisab väljaande rakendused ja kiirklahvid ning uuendab süsteemi kohe selle peeglitest; arendajatööriistad nagu npm, pip ja Go järgnevad pärast järgmist taaskäivitust.

### Abi, kui jääd hätta

Kui jääd hätta, leiad tavaliselt kellegi, kes on valmis aitama, [kogukonna Discordi](https://github.com/HuntedRaven7/Fristad/discussions) _#fristad-help_ kanalist.
