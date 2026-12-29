# Atjauninājumi

Fristad un jūsu pakotnes tiek uzturētas aktuālas, izmantojot _Atjaunināšana > Fristad_ Fristad izvēlnē (`Super + Space`).


Kad tiek izlaisti jauni laidieni, pulksteņa labajā pusē parādīsies apļa bultiņas ikona. Noklikšķiniet uz tās, un sāksies atjaunināšanas process.

![update-available](images/update-available.webp)

### Četri kanāli


Bet, ja vēlaties palīdzēt pamanīt šīs iespējamās problēmas, varat darboties edge kanālā. Tas nodrošinās, ka jūsu Fristad pakotnes seko jaunākajām izstrādes versijām, un ļaus jums atjaunināt uz jaunākajām Arch pakotnēm, tiklīdz tās kļūst pieejamas. Jums to vajadzētu darīt tikai tad, ja jums ir pieredze ar Linux un jūs zināt, kā atjaunot sistēmu, kurai radušās problēmas.

Pirms katra jauna lielā laidiena mēs veiksim galīgo pārbaudi, izmantojot RC kanālu. Ja jūs interesē palīdzēt ar pēdējo pulēšanu, nāciet pievienoties #fristad-release-candidates kanālam Discord.

Visbeidzot, ir dev kanāls, kas saista Fristad tieši ar avota koda git izrakstu `~/fristad`, apvienojumā ar edge pakotnēm. Šo kanālu vajadzētu izmantot tikai tad, ja esat pieredzējis Linux lietotājs, strādājat tieši pie Fristad un esat gatavs samierināties ar sabojāšanos.

Jūs varat pārslēgties starp kanāliem, izmantojot _Atjaunināšana > Kanāls_ Fristad izvēlnē (vai `fristad channel set <stable|rc|edge|dev>` terminālī, ar `fristad channel current`, lai redzētu, kur atrodaties).

### Kodolu pārslēgšana

Fristad palaiž savu `linux-fristad` kodolu, bet jūs varat turēt citus instalētus līdzās tam, piemēram, standarta Arch `linux` kodolu vai eksperimentālu būvējumu, kuru testējat. Kad ir vairāk nekā viens, _Atjaunināšana > Kodols_ Fristad izvēlnē uzskaita tos ar atzīmi blakus tam, kurš tiek palaists pēc noklusējuma. Izvēlieties citu, vienreiz ievadiet savu paroli, un tas tiks palaists pēc nākamās restartēšanas. Pārējie kodoli paliek palaišanas izvēlnē, tāpēc jūs joprojām varat izvēlēties kādu manuāli, ja jaunais noklusējums sagādā jums problēmas. Terminālī `fristad kernel` parāda pašreizējo noklusējumu, `fristad kernel list` parāda to, kas ir instalēts, un `fristad kernel set <kernel>` pārslēdz.

### Aparātprogrammatūras atjauninājumi

Jūsu pakotnes nav vienīgais, kas noveco. Daudzi klēpjdatori un perifērijas ierīces nodrošina BIOS, SSD un dokstaciju aparātprogrammatūru, izmantojot Linux Vendor Firmware Service, un _Atjaunināšana > Aparātprogrammatūra_ Fristad izvēlnē iegūs un instalēs visu, ko jūsu aparatūra gaida. Pirmajā palaišanas reizē tas instalē `fwupd`. Lielu daļu aparātprogrammatūras var ierakstīt tikai restartēšanas laikā, tāpēc nebrīnieties, ja jums tiks lūgts restartēt.

Kad jums nepieciešams mainīt iestatījumu pašā BIOS, turiet nospiestu `Alt` sistēmas izvēlnē (`Super + Escape`), un _Restartēt_ pārvēršas par _Restartēt uz BIOS_, kas restartē tieši uz aparātprogrammatūras iestatīšanu, bez nepieciešamības noķert pareizo taustiņu palaišanas laikā. Terminālī tas ir `fristad system firmware`.

### Brīdinājums par tiešiem pacman/yay atjauninājumiem

Ja jūs jau pārzināt Arch, jums varētu rasties kārdinājums vienkārši pašam palaist `pacman -Syu` vai `yay -Syu`, bet, ja jūs to darīsiet, jūs palaidīsiet garām momentuzņēmumu, migrācijas un konfigurācijas atjauninājumus, ko Fristad palaiž kopā ar jaunajām pakotnēm. Tāpēc Fristad faktiski apturēs tiešu sistēmas jaunināšanu un norādīs jums uz `fristad update`. (Ja jūs patiešām zināt, ko darāt, aizsargs jums pateiks, kā to apiet vienai transakcijai.)

### Sliktu atjauninājumu atcelšana

Ja pēc atjaunināšanas jums kādreiz rodas problēma, jūs varat atcelt sistēmu uz momentuzņēmumu, kas uzņemts pirms atjaunināšanas. Vienkārši restartējiet un palaišanas ielādes izvēlnē izvēlieties momentuzņēmumu no laika pirms atjaunināšanas sākšanas.

![bootloader](images/bootloader.webp)

Ja jūsu konfigurācijas faili kaut kā ir sabojāti, jūs varat arī veikt Fristad pārinstalēšanu, izmantojot `fristad reinstall` terminālī. Tas pārinstalēs visas noklusējuma Fristad pakotnes, novietos jūs stable kanālā (edge Apple Silicon) un pazeminās visas pakotnes, kas ir pārāk jaunas, kā arī atiestatīs visus konfigurācijas failus. Ņemiet vērā, ka, to darot, visas jūsu lietotāja konfigurācijas izmaiņas Fristad noklusējumos tiks pārrakstītas!
