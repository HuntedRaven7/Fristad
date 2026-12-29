# Sigurnost

Fristad sigurnost shvaća iznimno ozbiljno. Ovo treba biti operativni sustav koji možete koristiti za _Stvarni posao_ u _stvarnom svijetu_. Gdje gubitak prijenosnog računala ne može dovesti do sigurnosne krize. Evo što radimo:

1. *Šifriranje cijelog diska uvijek je uključeno*: Ovo je najvažniji korak za fizičku zaštitu vaših podataka. Ako se vaše računalo izgubi ili ga ukradu, podaci su potpuno šifrirani standardnim LUKS-om (Linux Unified Key Setup).
2. *Vatrozid je omogućen prema zadanim postavkama*: Sav dolazni promet prema zadanim je postavkama blokiran, uz nekoliko iznimki: port 53317 za [LocalSend](https://localsend.org/); DNS upiti prema vlastitom razrješivaču računala na adresi Docker bridgea (172.17.0.1), prihvaćeni iz privatnih raspona adresa koje Docker daje svojim spremnicima; i multicast DNS (port 5353), koji pisačima i drugim uređajima na vašoj mreži omogućuje da se međusobno pronađu i tamo također oglašava ime vašeg računala. Povrh toga, vatrozid zadržava standardne UFW-ove dozvole za ping, dobivanje adrese od vašeg usmjerivača (DHCP) i UPnP otkrivanje. Čak je i ssh isključen dok ga ne uključite putem _Setup > Security > SSHD_, što autorizira vaš SSH ključ, isključuje prijave lozinkom i tek tada otvara port 22 (s ograničenjem brzine protiv brute force napada). Čak zaključavamo i pristup Dockeru pomoću postavki [ufw-docker](https://github.com/chaifeng/ufw-docker) kako bismo spriječili da vaši spremnici slučajno budu izloženi svijetu.
3. *Arch uvijek ima najnovija ažuriranja*: Arch, temeljna distribucija na kojoj je izgrađen Fristad, rolling je distribucija. To znači da je svaka sigurnosna ranjivost koja se otkrije i zakrpa u bilo kojem paketu brzo dostupna za instalaciju pomoću `fristad-update`. Na taj način uvijek koristite najnovije, najsigurnije verzije svega.
4. *Fristad održava vlastite pakete i zrcalo*: Fristad se prema zadanim postavkama oslanja samo na pakete iz Archovih vlastitih repozitorija core/extra/multilib (Arch Linux ARM-ovih na ARM računalima) i vlastitog Fristad Package Repositoryja. Softver možete instalirati izravno iz AUR-a, ali osnovna instalacija to ne čini — samo nekoliko neobaveznih instalacija, poput preglednika trećih strana, povlači iz AUR-a.
5. *Cloudflare nas štiti od DDoS-a*: Distribucijska infrastruktura Fristadja — ISO-i, Fristad paketi, Arch zrcalo — zaštićena je iza Cloudflareova snažnog DDoS štita i smještena na njihovom CDN-u. To pruža izvanrednu dostupnost.

## Promjena vaših lozinki

Imate dvije lozinke na šifriranoj instalaciji: onu koja otključava pogon pri pokretanju i onu kojom se prijavljujete i koristite `sudo`. Postavljanje ih čini jednakima. _Update > Password_ u izborniku Fristad mijenja obje odjednom, pa ostaju jednake: traži trenutnu lozinku pogona, zatim novu, mijenja onu pogona i zatim postavlja vašu lozinku za prijavu da se podudara. Bez šifriranja pogona mijenja samo vašu lozinku za prijavu. Ako se promjena prekine, ponovno pokrenite _Update > Password_: tražit će lozinku koja sada otključava pogon, dovršiti promjenu i na nju postaviti vašu lozinku za prijavu. Za promjenu lozinke drugog šifriranog pogona pokrenite `fristad-drive-password` u terminalu.

## Predaja računala koje ste već koristili

Ako svoje računalo predajete nekom drugom, ne morate ga ponovno instalirati. Pokrenite _Remove > Factory Reset_ u izborniku Fristad, upišite `reset` za potvrdu, unesite lozinku za šifriranje pogona ako se to zatraži i ponovno pokrenite računalo. To briše svaki korisnički račun i sve u `/home`, odbacuje sve pakete i promjene sustava koje ste napravili od instalacije te briše identitet računala — mrežne veze, host ključeve i sve. Ono što se ponovno pokrene je čarobnjak za postavljanje od prvog pokretanja, spreman da njegov novi vlasnik unese vlastito ime i lozinku, koja također otključava pogon ako je šifriran.

Radi tako da vraća osnovnu snimku koju instalacijski program napravi, pa je dostupno samo na računalima instaliranim s Fristad ISO-a. A na pogonu instaliranom bez šifriranja, kako su stariji instalacijski programi dopuštali, vraćanje na tvorničke postavke je brisanje, a ne sigurno brisanje, pa ako su podaci bili osjetljivi, umjesto toga napravite svježu instalaciju.

## sudo bez lozinke

Ponekad želite da `sudo` prestane pitati, najčešće kada AI agent za vas obavlja dugotrajan dio posla na sustavu. _Setup > Security > Passwordless Sudo_ pita koliko dugo dopustiti pristup: **15 minuta**, **1 sat**, **1 dan** ili **Trajno**. Crvena ikona upozorenja pojavljuje se pokraj ostalih pokazatelja na traci izbornika dok je pristup aktivan. Kliknite je ili ponovno pokrenite naredbu da biste isključili pristup. Možete proslijediti i vlastiti broj minuta (od 1 do 1440) s `fristad-sudo-passwordless 30` ili upotrijebiti `fristad-sudo-passwordless permanent`.

Vremenski ograničen pristup automatski istječe, uključujući odmah nakon nastavka iz obustave koja je prešla rok. Ponovno pokretanje računala završava ga ranije. Trajni pristup preživljava ponovna pokretanja i ostaje omogućen dok ga ne onemogućite.

Ažuriranje ili uklanjanje Fristadjeva paketa postavki završava svaku privremenu dozvolu prije nego što se promijeni njezina podrška za istek. Ako naredba prijavi pogrešku autorizacije ili čišćenja, riješite je prije nego što pokušate omogućiti drugu dozvolu; pogreška ne znači da je pristup bez lozinke neaktivan.

Budite bistre glave oko ovoga: dok je uključen, sve što radi kao vaš korisnik može učiniti bilo što kao root, a da ga se ne pita. To je cijela poanta, a to je i cijeli rizik.

## Prijava bez lozinke

Neka se računala moraju pokrenuti bez ikoga tko bi upisao lozinku diska: udaljeno računalo, kućni poslužitelj ili ono koje ste predali agentu. _Setup > Security > Passwordless Login_ stavlja ključ koji otključava disk u sliku za pokretanje, pa se računalo pokreće ravno na vašu radnu površinu, za **Sljedeće pokretanje**, **Sljedeća 3 pokretanja** ili **Uvijek**. Buđenje iz spavanja također prestaje pitati za vašu lozinku. Ponovno ga pokrenite da biste ga isključili, što uklanja ključ s diska.

Dok je uključena, šifriranje više ne štiti računalo od nekoga tko ga uzme: ključ putuje s njim. Uključite je samo dok vam treba.

## Secure Boot

Secure Boot čini da vaše računalo provjeri jesu li bootloader i kernel potpisani prije nego što ih pokrene. Neke igre to trebaju, poput [Fortnite](26-gaming.md#fortnite). Radi na većini Intel i AMD PC-ja. Macovi, Steam Deck i HP ZBook Ultra G3a 16 izuzeti su. ZBook treba zaobilazno rješenje za spavanje koje je u sukobu sa Secure Bootom.

### Prije nego što počnete

- Ako također koristite Windows s BitLockerom, [obustavite BitLocker](#windows-and-bitlocker) prije nego što bilo što promijenite u svojim UEFI postavkama.
- Pokrenite `fristad update` i ponovno pokrenite računalo ako to od vas zatraži.
- U svojim UEFI postavkama uključite **TPM 2.0** (često se naziva Intel PTT ili AMD fTPM) i **IOMMU** (Intel VT-d ili AMD-Vi).
- Vaše UEFI postavke moraju vam omogućiti brisanje Secure Boot ključeva. Neki prijenosnici, poput mnogih Razer Bladeova, to ne dopuštaju i još ne mogu koristiti Secure Boot.
- Pokrenite `fristad-boot-backend`. Ako kaže `limine`, upotrijebite _Setup > Security > Secure Boot_ u izborniku Fristad (`Super + Space`) umjesto koraka u nastavku. Prvo premješta vaše računalo na systemd-boot, bootloader koji Secure Boot treba, što zahtijeva dva ponovna pokretanja i ne može se poništiti, a zatim vas vodi kroz uključivanje Secure Boota. Premještanje briše vaše starije snimke, a Windows može ispasti iz izbornika za pokretanje, pa prije nego što počnete provjerite može li vlastiti izbornik za pokretanje vašeg računala pokrenuti Windows. Ako te stavke izbornika nema, Secure Boot nije dostupan na ovoj instalaciji.
- Hibernacija ne radi dok je Secure Boot uključen, a neke starije snimke ne mogu se vratiti.

### Uključivanje Secure Boota

1. Provjerite je li vaše računalo spremno.

   ```bash
   sudo fristad boot secure --check
   ```

   Ako ne ispiše ništa, spremni ste. Ako prijavi problem, riješite ga (pogledajte [Rješavanje problema](#troubleshooting)) i ponovno pokrenite provjeru.

2. Ako ste već postavili Fristad Secure Boot i zadržali njegove ključeve ili svojim ključevima upravljate pomoću `sbctl`, preskočite na korak 3. Ako se oslanjate na druge prilagođene Secure Boot ključeve, stanite ovdje i provjerite s onim tko upravlja tim ključevima. Njihovo brisanje može spriječiti pokretanje drugog operativnog sustava. U suprotnom se ponovno pokrenite u svoje UEFI postavke pomoću `systemctl reboot --firmware-setup`, obrišite sve Secure Boot ključeve kao što je prikazano u tablici u nastavku, zatim spremite i izađite.

3. Natrag u Fristadju uključite Secure Boot i ponovno pokrenite računalo:

   ```bash
   sudo fristad boot secure enable
   ```

4. Većina računala nakon ovoga sama uključi Secure Boot. Ako vaše to ne učini, uključite ga u svojim UEFI postavkama. Na ASUS pločama također postavite **OS Type** na **Windows UEFI Mode**.

5. Provjerite radi li. Svaki redak treba reći `PASS`:

   ```bash
   sudo fristad boot secure status
   ```

6. Ako ste obustavili BitLocker, pokrenite Windows i [ponovno ga uključite](#windows-and-bitlocker).

### Brisanje Secure Boot ključeva

Odaberite opciju koja briše **sve** ključeve. Nemojte odabrati **Restore Factory Keys**, **Reset All Keys** ili **Reset BIOS Defaults**. Nazivi izbornika razlikuju se među modelima, pa provjerite priručnik svog računala ako ga ne možete pronaći.

| Marka | Gdje to pronaći |
|---|---|
| **Dell / Alienware** | _Boot Configuration > Secure Boot > Expert Key Management_: omogućite **Custom Mode**, zatim **Delete All Keys**. Ostavite Custom Mode uključenim. Ako zaslon nakon toga pri pokretanju ostane crn na stolnom računalu s grafičkom karticom, priključite monitor u matičnu ploču. |
| **Lenovo / ThinkPad** | _Security > Secure Boot_: **Clear All Secure Boot Keys**. Na nekim modelima **Reset to Setup Mode** ne briše ih sve. |
| **ASUS** | _Boot > Secure Boot_: postavite **Secure Boot Mode** na **Custom**, zatim _Key Management > Clear Secure Boot Keys_. |
| **MSI** | _Settings > Security > Secure Boot_: postavite **Secure Boot Mode** na **Custom**, isključite **Provision Factory Default Keys**, zatim _Key Management > Delete All Secure Boot Variables_. |
| **Gigabyte / AORUS** | _Boot > Secure Boot_: postavite **Secure Boot Mode** na **Custom**, zatim _Key Management > Reset to Setup Mode_. Odgovorite ne ako ponudi **Reset without saving**. |
| **ASRock** | _Security > Secure Boot_: postavite **Secure Boot Mode** na **Custom**, zatim _Key Management > Clear Secure Boot Keys_. |
| **HP / OMEN** | _Security > Secure Boot Configuration_: **Clear All Secure Boot Keys**, zatim potvrdite kada se ponovno pokrenete. |
| **Framework** | _Security > Secure Boot > Erase all Secure Boot Settings_. Ostavite **Enforce Secure Boot** uključenim. |

### Windows i BitLocker

Ako također koristite Windows s BitLockerom, spremite svoj 48-znamenkasti ključ za oporavak negdje drugdje, a ne na ovom računalu. Prije nego što promijenite bilo koju UEFI postavku, otvorite terminal kao administrator u Windowsu i pokrenite:

```powershell
manage-bde -protectors -disable C: -RebootCount 0
```

Kada budete spremni ponovno uključiti BitLocker, pokrenite Windows iz vlastitog izbornika za pokretanje vašeg računala i pokrenite ovo u administratorskom terminalu.

```powershell
manage-bde -protectors -enable C:
```

### Isključivanje Secure Boota

1. Ako koristite Windows s BitLockerom, [prvo ga obustavite](#windows-and-bitlocker).
2. Ponovno se pokrenite u svoje UEFI postavke pomoću `systemctl reboot --firmware-setup` i postavite **Secure Boot** na **Disabled**.
3. Natrag u Fristadju pokrenite:

   ```bash
   sudo fristad boot secure disable
   ```

4. Ako ste obustavili BitLocker, pokrenite Windows i [ponovno ga uključite](#windows-and-bitlocker).

### Rješavanje problema

| Problem | Rješenje |
|---|---|
| Provjera spominje DKMS module | Secure Boot ne može učitati upravljačke programe koje je vaše računalo samo izgradilo. Uklonite paket `-dkms` koji navodi i njegovu preostalu mapu u `/var/lib/dkms` ili ga zamijenite Fristadjevom potpisanom verzijom, poput `linux-fristad-nvidia-open` za `nvidia-open-dkms`. Za Xbox kontrolere pokrenite `fristad install gaming xbox-controllers`. Potpisani upravljački programi zahtijevaju da `linux-fristad` bude vaša jedina jezgra i da nije zadržana od ažuriranja. |
| Nedostaje TPM 2.0 | Uključite **TPM 2.0** (Intel PTT ili AMD fTPM) u svojim UEFI postavkama. Ako postoji postavka PCR banke, odaberite **SHA-256**. |
| IOMMU nije dostupan | Uključite **Intel VT-d** ili **AMD-Vi** u svojim UEFI postavkama. |
| `iommu.passthrough=0 missing or overridden` | Pokrenite `sudo fristad-boot-rebuild` i ponovno pokrenite računalo. |
| Pogreška `immutable` ključa tijekom upisa | Vaš firmver možda je obrisao samo jedan ključ. Ako postavljate s novim ključevima, upotrijebite opciju koja briše **sve** Secure Boot ključeve. |
| `SecureBoot=0` nakon ponovnog pokretanja | Uključite **Secure Boot** u svojim UEFI postavkama. Na ASUS pločama također postavite **OS Type** na **Windows UEFI Mode**. |
| Pogreška `extra signature` | Drugi alat, poput `sbctl sign`, ponovno je potpisao Fristadjeve datoteke za pokretanje. Pokrenite `sudo fristad boot secure status` i upotrijebite `sudo sbctl remove-file <path>` za svaku stazu navedenu u retku `sbctl tracking`. Ako pogreška navodi jezgru, ponovno je instalirajte pomoću `sudo pacman -S linux-fristad`. Ako navodi učitavač, pokrenite `sudo pacman -S systemd-boot-fristad-signed`. Zatim pokrenite `sudo fristad-boot-rebuild`. Nemojte koristiti `sbctl sign` na Fristadjevim datotekama. |
| Vraćanje na tvorničke postavke ili vraćanje snimke odbija se pokrenuti | Prvo [isključite Secure Boot](#turn-off-secure-boot). |

## Ključevi za potpisivanje


