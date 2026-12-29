# Aktualizácie

Fristad a svoje balíčky udržiavate aktuálne cez _Update > Fristad_ v ponuke Fristad (`Super + Space`).


Keď vyjdú nové vydania, napravo od vašich hodín sa objaví ikona kruhovej šípky. Kliknite na ňu a proces aktualizácie sa spustí.

![update-available](images/update-available.webp)

### Štyri kanály


Ak by ste však chceli pomôcť odhaliť tieto potenciálne problémy, môžete bežať na kanáli edge. Vaše balíčky Fristad tak budú sledovať najnovšie vývojové zostavy a budete môcť aktualizovať na najnovšie balíčky Arch hneď, ako budú k dispozícii. Mali by ste to robiť iba vtedy, ak máte skúsenosti s Linuxom a viete, ako obnoviť systém, ktorý má problémy.

Pred každým novým hlavným vydaním budeme vykonávať finálne overovanie pomocou kanála RC. Ak máte záujem pomôcť s finálnym dolaďovaním, príďte posedieť do #fristad-release-candidates na Discorde.

Nakoniec je tu kanál dev, ktorý prepája Fristad priamo s git checkoutom zdrojového kódu v `~/fristad` v kombinácii s balíčkami edge. Tento kanál by ste mali používať iba vtedy, ak ste skúsený používateľ Linuxu, pracujete priamo na Fristad a ste ochotní znášať rozbitie systému.

Medzi kanálmi môžete prepínať pomocou _Update > Channel_ v ponuke Fristad (alebo `fristad channel set <stable|rc|edge|dev>` v termináli, pričom pomocou `fristad channel current` zistíte, kde sa nachádzate).

### Prepínanie kernelov

Fristad bootuje svoj vlastný kernel `linux-fristad`, ale popri ňom môžete mať nainštalované aj ďalšie, napríklad štandardný kernel Arch `linux` alebo experimentálnu zostavu, ktorú testujete. Keď ich je viac ako jeden, _Update > Kernel_ v ponuke Fristad ich vypíše s fajkou vedľa toho, ktorý sa bootuje predvolene. Vyberte iný, raz zadajte svoje heslo a po ďalšom reštarte sa nabootuje ten. Ostatné kernely zostanú v ponuke bootovania, takže si stále môžete jeden vybrať ručne, ak vám nový predvolený robí problémy. V termináli slúži `fristad kernel` na zobrazenie aktuálneho predvoleného, `fristad kernel list` na to, čo je nainštalované, a `fristad kernel set <kernel>` na prepnutie.

### Aktualizácie firmvéru

Nielen vaše balíčky zastarávajú. Mnoho notebookov a periférií dodáva firmvér BIOS, SSD a dokov cez Linux Vendor Firmware Service a _Update > Firmware_ v ponuke Fristad stiahne a nainštaluje všetko, čo má váš hardvér pripravené. Pri prvom spustení nainštaluje `fwupd`. Veľa firmvéru sa dá zapísať iba počas reštartu, takže sa nečudujte, ak vás o jeden požiada.

Keď potrebujete zmeniť nastavenie v samotnom BIOSe, podržte `Alt` v systémovej ponuke (`Super + Escape`) a _Reboot_ sa zmení na _Reboot to BIOS_, čo reštartuje priamo do nastavenia firmvéru bez toho, aby ste museli pri bootovaní zachytiť ten správny kláves. Z terminálu je to `fristad system firmware`.

### Varovanie pred priamymi aktualizáciami cez pacman/yay

Ak už Arch poznáte, možno vás bude lákať jednoducho si sami spustiť `pacman -Syu` alebo `yay -Syu`, ale ak to urobíte, prídete o snapshot, migrácie a aktualizácie konfigurácie, ktoré Fristad spúšťa spolu s novými balíčkami. Preto Fristad priamu aktualizáciu systému skutočne zastaví a namiesto toho vás nasmeruje na `fristad update`. (Ak naozaj viete, čo robíte, táto ochrana vám povie, ako ju obísť pre jednu transakciu.)

### Vrátenie zlých aktualizácií

Ak budete mať po vykonaní aktualizácie niekedy problém, môžete svoj systém vrátiť späť na snapshot vytvorený pred aktualizáciou. Stačí reštartovať a v ponuke zavádzača vybrať snapshot spred spustenia aktualizácie.

![bootloader](images/bootloader.webp)

Ak sa vaše konfiguračné súbory nejakým spôsobom poškodili, môžete pomocou `fristad reinstall` v termináli vykonať aj preinštalovanie Fristad. Tým sa preinštalujú všetky predvolené balíčky Fristad, prepne vás na stable (edge na Apple Silicon), downgradujú sa všetky balíčky, ktoré sú príliš nové, a obnovia sa všetky konfiguračné súbory. Upozorňujeme, že týmto sa prepíšu všetky vaše používateľské zmeny konfigurácie voči predvoleným nastaveniam Fristad!
