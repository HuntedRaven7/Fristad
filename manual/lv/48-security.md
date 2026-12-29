# Drošība

Fristad drošību uztver ārkārtīgi nopietni. Šī ir domāta kā operētājsistēma, ko varat izmantot, lai veiktu _Īstu Darbu_ _Īstajā Pasaulē_. Kur klēpjdatora pazaudēšana nevar izraisīt drošības ārkārtas situāciju. Tāpēc lūk, ko mēs darām:

1. *Pilna diska šifrēšana vienmēr ir ieslēgta*: Tas ir vissvarīgākais solis jūsu datu fiziskajai aizsardzībai. Ja jūsu dators tiek pazaudēts vai nozagts, dati ir pilnībā šifrēti, izmantojot standarta LUKS (Linux Unified Key Setup).
2. *Ugunsmūris pēc noklusējuma ir iespējots*: Viss ienākošais trafiks pēc noklusējuma ir bloķēts, ar dažiem izņēmumiem: ports 53317 priekš [LocalSend](https://localsend.org/); DNS pieprasījumi uz datora paša resolver Docker bridge adresē (172.17.0.1), kas pieņemti no privāto adrešu diapazoniem, ko Docker piešķir saviem konteineriem; un multicast DNS (ports 5353), kas ļauj printeriem un citām ierīcēm jūsu tīklā atrast vienai otru un arī paziņo tur jūsu datora nosaukumu. Papildus tiem ugunsmūris saglabā UFW standarta atļaujas ping, adreses iegūšanai no jūsu rūtera (DHCP) un UPnP atklāšanai. Pat ssh ir izslēgts, līdz to ieslēdzat caur _Setup > Security > SSHD_, kas autorizē jūsu SSH atslēgu, izslēdz pieteikšanos ar paroli un tikai tad atver 22. portu (ar ātruma ierobežojumu pret brutāla spēka uzbrukumiem). Mēs pat ierobežojam Docker piekļuvi, izmantojot [ufw-docker](https://github.com/chaifeng/ufw-docker) iestatījumu, lai novērstu jūsu konteineru nejaušu pakļaušanu pasaulei.
3. *Arch vienmēr ir jaunākie atjauninājumi*: Arch, pamatā esošā distro, uz kuras Fristad ir būvēts, ir rolling distribution. Tas nozīmē, ka jebkura drošības ievainojamība, kas tiek atklāta un izlabota jebkurā pakotnē, ir ātri pieejama instalēšanai, izmantojot `fristad-update`. Tādā veidā jūs vienmēr izmantojat visa jaunākās, visdrošākās versijas.
4. *Fristad uztur savas pakotnes un spoguli*: Fristad pēc noklusējuma paļaujas tikai uz pakotnēm no Arch paša core/extra/multilib repozitorijiem (Arch Linux ARM uz ARM iekārtām) un sava Fristad Package Repository. Jūs varat instalēt programmatūru tieši no AUR, bet bāzes instalācija to nedara — tikai dažas izvēles instalācijas, piemēram, trešo pušu pārlūki, ņem no AUR.
5. *Cloudflare mūs aizsargā no DDoS*: Fristad izplatīšanas infrastruktūra — ISO, Fristad pakotnes, Arch spogulis — ir aizsargāta aiz Cloudflare iespaidīgā DDoS vairoga un viesota viņu CDN. Tas nodrošina izcilu pieejamību.

## Paroļu maiņa

Jums ir divas paroles šifrētā instalācijā: viena, kas atbloķē disku palaišanas laikā, un viena, ar kuru piesakāties un lietojat `sudo`. Setup padara tās vienādas. _Update > Password_ Fristad izvēlnē maina abas vienlaikus, tāpēc tās paliek vienādas: tā prasa pašreizējo diska paroli, pēc tam jauno, maina diska paroli un pēc tam iestata jūsu pieteikšanās paroli, lai tā sakristu. Bez diska šifrēšanas tā maina tikai jūsu pieteikšanās paroli. Ja maiņa tiek pārtraukta, palaidiet _Update > Password_ vēlreiz: tā prasa paroli, kas tagad atbloķē disku, pabeidz maiņu un iestata jūsu pieteikšanās paroli uz to. Lai mainītu cita šifrēta diska paroli, palaidiet terminālī `fristad-drive-password`.

## Jau lietotas iekārtas nodošana citam

Ja nododat savu iekārtu kādam citam, jums tā nav jāpārinstalē. Palaidiet _Remove > Factory Reset_ Fristad izvēlnē, ierakstiet `reset`, lai apstiprinātu, ievadiet diska šifrēšanas paroli, ja tiek prasīts, un pārstartējiet. Tas izdzēš katru lietotāja kontu un visu `/home`, atmet visas pakotnes un sistēmas izmaiņas, ko esat veicis kopš instalēšanas, un notīra iekārtas identitāti — tīkla savienojumus, host atslēgas un visu. Tas, kas palaižas atpakaļ, ir iestatīšanas vednis no pirmās palaišanas, gatavs jaunajam īpašniekam ievadīt savu vārdu un paroli, kas arī atbloķē disku, ja tas ir šifrēts.

Tas darbojas, atjaunojot bāzes momentuzņēmumu, ko instalētājs uzņem, tāpēc tas ir pieejams tikai iekārtās, kas instalētas no Fristad ISO. Un diskā, kas instalēts bez šifrēšanas, kā vecāki instalētāji atļāva, atiestatīšana ir dzēšana, nevis droša izdzēšana, tāpēc, ja dati bija sensitīvi, tā vietā veiciet svaigu instalāciju.

## sudo bez paroles

Dažreiz vēlaties, lai `sudo` pārstātu prasīt, visbiežāk, kad AI agents jūsu vietā veic garu sistēmas darbu. _Setup > Security > Passwordless Sudo_ prasa, cik ilgi atļaut piekļuvi: **15 minūtes**, **1 Hour**, **1 Day** vai **Permanently**. Sarkana brīdinājuma ikona parādās blakus citiem izvēlnes joslas indikatoriem, kamēr piekļuve ir aktīva. Noklikšķiniet uz tās vai palaidiet komandu vēlreiz, lai piekļuvi izslēgtu. Varat arī norādīt savu minūšu skaitu (no 1 līdz 1440) ar `fristad-sudo-passwordless 30` vai izmantot `fristad-sudo-passwordless permanent`.

Laikā ierobežota piekļuve automātiski beidzas, tostarp tūlīt pēc atsākšanas no miega režīma, kas šķērsoja termiņu. Datora restartēšana to beidz priekšlaicīgi. Pastāvīga piekļuve saglabājas pēc pārstartēšanas un paliek iespējota, līdz to atspējojat.

Fristad iestatījumu pakotnes atjaunināšana vai noņemšana izbeidz jebkuru pagaidu piešķiršanu, pirms mainās tās derīguma termiņa atbalsts. Ja komanda ziņo par autorizācijas vai sakopšanas kļūdu, novērsiet to, pirms mēģināt iespējot citu piešķiršanu; kļūda nenozīmē, ka piekļuve bez paroles ir neaktīva.

Skatieties uz šo skaidrām acīm: kamēr tas ir ieslēgts, jebkas, kas darbojas kā jūsu lietotājs, var darīt jebko kā root, bez prasīšanas. Tas ir viss mērķis, un tas ir arī viss risks.

## Pieteikšanās bez paroles

Dažām iekārtām jāpalaižas, kad tur nav neviena, kas ievadītu diska paroli: attāla iekārta, mājas serveris vai tāda, ko esat nodevis agentam. _Setup > Security > Passwordless Login_ ievieto atslēgu, kas atbloķē disku, palaišanas attēlā, tāpēc iekārta palaižas tieši uz jūsu darbvirsmu, uz **Next boot**, **Next 3 boots** vai **Always**. Pamodināšana no miega arī pārstāj prasīt jūsu paroli. Palaidiet to vēlreiz, lai to izslēgtu, kas noņem atslēgu no diska.

Kamēr tas ir ieslēgts, šifrēšana vairs neaizsargā iekārtu pret kādu, kurš to paņem: atslēga ceļo tai līdzi. Ieslēdziet to tikai uz tik ilgu laiku, cik jums to vajag.

## Secure Boot

Secure Boot liek jūsu datoram pārbaudīt, vai bootloader un kernel ir parakstīti, pirms tas tos palaiž. Dažām spēlēm to vajag, piemēram, [Fortnite](26-gaming.md#fortnite). Tas darbojas lielākajā daļā Intel un AMD PC. Macs, Steam Deck un HP ZBook Ultra G3a 16 ir izslēgti. ZBook vajag miega režīma risinājumu, kas konfliktē ar Secure Boot.

### Pirms sākat

- Ja arī lietojat Windows ar BitLocker, [apturiet BitLocker](#windows-and-bitlocker), pirms maināt jebko savos UEFI iestatījumos.
- Palaidiet `fristad update` un pārstartējiet, ja tas to prasa.
- Savos UEFI iestatījumos ieslēdziet **TPM 2.0** (bieži sauktu Intel PTT vai AMD fTPM) un **IOMMU** (Intel VT-d vai AMD-Vi).
- Jūsu UEFI iestatījumiem jāļauj jums notīrīt Secure Boot atslēgas. Daži klēpjdatori, piemēram, daudzi Razer Blades, to neļauj un vēl nevar lietot Secure Boot.
- Palaidiet `fristad-boot-backend`. Ja tas rāda `limine`, tālāk norādīto soļu vietā lietojiet _Setup > Security > Secure Boot_ Fristad izvēlnē (`Super + Space`). Tas vispirms pārceļ jūsu datoru uz systemd-boot, palaišanas ielādētāju, kas Secure Boot nepieciešams, kas prasa divas pārstartēšanas un ko nevar atsaukt, pēc tam soli pa solim palīdz ieslēgt Secure Boot. Pārcelšana izdzēš jūsu vecākos momentuzņēmumus, un Windows var pazust no palaišanas izvēlnes, tāpēc pirms sākat pārliecinieties, ka jūsu datora paša palaišanas izvēlne var palaist Windows. Ja tā izvēlnes vienuma tur nav, Secure Boot šajā instalācijā nav pieejams.
- Hibernācija nedarbojas, kamēr Secure Boot ir ieslēgts, un dažus vecākus momentuzņēmumus nevar atjaunot.

### Secure Boot ieslēgšana

1. Pārbaudiet, vai jūsu dators ir gatavs.

   ```bash
   sudo fristad boot secure --check
   ```

   Ja tas neko neizdrukā, jūs esat gatavs. Ja tas ziņo par problēmu, novērsiet to (skatiet [Problēmu novēršana](#troubleshooting)) un palaidiet pārbaudi vēlreiz.

2. Ja jau esat iestatījis Fristad Secure Boot un saglabājis tā atslēgas vai pārvaldāt savas atslēgas ar `sbctl`, pārejiet pie 3. soļa. Ja paļaujaties uz citām pielāgotām Secure Boot atslēgām, apstājieties šeit un sazinieties ar to, kurš pārvalda tās atslēgas. To notīrīšana var apturēt citas operētājsistēmas palaišanu. Citādi pārstartējiet savos UEFI iestatījumos ar `systemctl reboot --firmware-setup`, notīriet visas Secure Boot atslēgas, kā parādīts tālāk tabulā, pēc tam saglabājiet un izejiet.

3. Atpakaļ Fristad ieslēdziet Secure Boot un pārstartējiet:

   ```bash
   sudo fristad boot secure enable
   ```

4. Lielākā daļa datoru pēc šī paši ieslēdz Secure Boot. Ja jūsējais to nedara, ieslēdziet to savos UEFI iestatījumos. ASUS platēs arī iestatiet **OS Type** uz **Windows UEFI Mode**.

5. Pārbaudiet, ka tas darbojas. Katrai rindai jārāda `PASS`:

   ```bash
   sudo fristad boot secure status
   ```

6. Ja apturējāt BitLocker, palaidiet Windows un [ieslēdziet to atpakaļ](#windows-and-bitlocker).

### Secure Boot atslēgu notīrīšana

Izvēlieties opciju, kas notīra **visas** atslēgas. Neizvēlieties **Restore Factory Keys**, **Reset All Keys** vai **Reset BIOS Defaults**. Izvēlņu nosaukumi dažādos modeļos atšķiras, tāpēc pārbaudiet sava datora rokasgrāmatu, ja nevarat to atrast.

| Zīmols | Kur to atrast |
|---|---|
| **Dell / Alienware** | _Boot Configuration > Secure Boot > Expert Key Management_: iespējojiet **Custom Mode**, pēc tam **Delete All Keys**. Atstājiet Custom Mode ieslēgtu. Ja pēc tam palaišanas laikā ekrāns paliek melns galddatorā ar grafikas karti, pievienojiet monitoru mātesplatei tā vietā. |
| **Lenovo / ThinkPad** | _Security > Secure Boot_: **Clear All Secure Boot Keys**. Dažos modeļos **Reset to Setup Mode** tās visas nenotīra. |
| **ASUS** | _Boot > Secure Boot_: iestatiet **Secure Boot Mode** uz **Custom**, pēc tam _Key Management > Clear Secure Boot Keys_. |
| **MSI** | _Settings > Security > Secure Boot_: iestatiet **Secure Boot Mode** uz **Custom**, izslēdziet **Provision Factory Default Keys**, pēc tam _Key Management > Delete All Secure Boot Variables_. |
| **Gigabyte / AORUS** | _Boot > Secure Boot_: iestatiet **Secure Boot Mode** uz **Custom**, pēc tam _Key Management > Reset to Setup Mode_. Atbildiet nē, ja tas piedāvā **Reset without saving**. |
| **ASRock** | _Security > Secure Boot_: iestatiet **Secure Boot Mode** uz **Custom**, pēc tam _Key Management > Clear Secure Boot Keys_. |
| **HP / OMEN** | _Security > Secure Boot Configuration_: **Clear All Secure Boot Keys**, pēc tam apstipriniet, kad pārstartējat. |
| **Framework** | _Security > Secure Boot > Erase all Secure Boot Settings_. Atstājiet **Enforce Secure Boot** ieslēgtu. |

### Windows un BitLocker

Ja arī lietojat Windows ar BitLocker, saglabājiet savu 48 ciparu atkopšanas atslēgu kaut kur citur, nevis šajā datorā. Pirms maināt jebkādus UEFI iestatījumus, atveriet termināli kā administrators Windows un palaidiet:

```powershell
manage-bde -protectors -disable C: -RebootCount 0
```

Kad esat gatavs ieslēgt BitLocker atpakaļ, palaidiet Windows no sava datora paša palaišanas izvēlnes un palaidiet šo administratora terminālī.

```powershell
manage-bde -protectors -enable C:
```

### Secure Boot izslēgšana

1. Ja lietojat Windows ar BitLocker, vispirms [apturiet to](#windows-and-bitlocker).
2. Pārstartējiet savos UEFI iestatījumos ar `systemctl reboot --firmware-setup` un iestatiet **Secure Boot** uz **Disabled**.
3. Atpakaļ Fristad palaidiet:

   ```bash
   sudo fristad boot secure disable
   ```

4. Ja apturējāt BitLocker, palaidiet Windows un [ieslēdziet to atpakaļ](#windows-and-bitlocker).

### Problēmu novēršana

| Problēma | Risinājums |
|---|---|
| Pārbaude piemin DKMS moduļus | Secure Boot nevar ielādēt draiverus, ko jūsu dators pats uzbūvējis. Noņemiet `-dkms` pakotni, ko tā nosauc, un tās palikušo mapi `/var/lib/dkms`, vai aizstājiet to ar Fristad parakstīto versiju, piemēram, `linux-fristad-nvidia-open` priekš `nvidia-open-dkms`. Xbox kontrolieriem palaidiet `fristad install gaming xbox-controllers`. Parakstītiem draiveriem nepieciešams `linux-fristad` kā jūsu vienīgais kernel, un tas nedrīkst būt aizturēts no atjauninājumiem. |
| Trūkst TPM 2.0 | Ieslēdziet **TPM 2.0** (Intel PTT vai AMD fTPM) savos UEFI iestatījumos. Ja ir PCR bank iestatījums, izvēlieties **SHA-256**. |
| IOMMU nav pieejams | Ieslēdziet **Intel VT-d** vai **AMD-Vi** savos UEFI iestatījumos. |
| `iommu.passthrough=0 missing or overridden` | Palaidiet `sudo fristad-boot-rebuild` un pārstartējiet. |
| `immutable` atslēgas kļūda reģistrēšanas laikā | Jūsu firmware, iespējams, notīrīja tikai vienu atslēgu. Ja iestatāt ar jaunām atslēgām, lietojiet opciju, kas notīra **visas** Secure Boot atslēgas. |
| `SecureBoot=0` pēc pārstartēšanas | Ieslēdziet **Secure Boot** savos UEFI iestatījumos. ASUS platēs arī iestatiet **OS Type** uz **Windows UEFI Mode**. |
| `extra signature` kļūda | Cits rīks, piemēram, `sbctl sign`, atkārtoti parakstīja Fristad palaišanas failus. Palaidiet `sudo fristad boot secure status` un lietojiet `sudo sbctl remove-file <path>` katram ceļam, kas norādīts `sbctl tracking` rindā. Ja kļūda nosauc kernel, pārinstalējiet to ar `sudo pacman -S linux-fristad`. Ja tā nosauc ielādētāju, palaidiet `sudo pacman -S systemd-boot-fristad-signed`. Pēc tam palaidiet `sudo fristad-boot-rebuild`. Nelietojiet `sbctl sign` Fristad failiem. |
| Rūpnīcas atiestatīšana vai momentuzņēmuma atjaunošana atsakās darboties | Vispirms [izslēdziet Secure Boot](#turn-off-secure-boot). |

## Parakstīšanas atslēgas


