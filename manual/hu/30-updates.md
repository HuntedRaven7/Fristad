# Frissítések

Az Fristad és a csomagjaid az Fristad menüben (`Super + Space`) található _Update > Fristad_ ponttal tarthatók naprakészen.


Amikor új kiadások jelennek meg, egy kör alakú nyíl ikon jelenik meg az órádtól jobbra. Kattints rá, és a frissítési folyamat elindul.

![update-available](images/update-available.webp)

### Négy csatorna


De ha szeretnél segíteni ezeknek a lehetséges problémáknak a kiszúrásában, futhatsz az edge csatornán. Ez az Fristad csomagjaidat a legújabb fejlesztői buildek követésén tartja, és lehetővé teszi, hogy a legújabb Arch csomagokra frissíts, amint elérhetővé válnak. Csak akkor tedd ezt, ha tapasztalt Linux-felhasználó vagy, és tudod, hogyan kell helyreállítani egy problémás rendszert.

Minden új nagyobb kiadás előtt az RC csatornán végezzük el a végső ellenőrzést. Ha érdekel, hogy segíts az utolsó simításokban, gyere, és lógj velünk a Discord #fristad-release-candidates csatornáján.

Végül ott van a dev csatorna, amely közvetlenül egy `~/fristad` mappában lévő, a forráskódból készült git checkouthoz köti az Fristadt, az edge csomagokkal kombinálva. Csak akkor használd ezt a csatornát, ha tapasztalt Linux-felhasználó vagy, közvetlenül az Fristadn dolgozol, és hajlandó vagy elviselni a törést.

Csatornák között az Fristad menü _Update > Channel_ pontjával válthatsz (vagy terminálban az `fristad channel set <stable|rc|edge|dev>` paranccsal, az `fristad channel current` paranccsal pedig megnézheted, hol vagy éppen).

### Kernelek közötti váltás

Az Fristad a saját `linux-fristad` kerneljével indul, de mellette másokat is telepítve tarthatsz, például az alap Arch `linux` kernelt vagy egy kísérleti buildet, amelyet éppen tesztelsz. Ha egynél több van, az Fristad menü _Update > Kernel_ pontja felsorolja őket, és egy pipa jelöli azt, amelyik alapértelmezetten indul. Válassz egy másikat, add meg egyszer a jelszavadat, és a következő újraindítás után azzal fog indulni. A többi kernel a boot menüben marad, így kézzel is választhatsz közülük, ha az új alapértelmezett gondot okoz. Terminálban az `fristad kernel` mutatja meg az aktuális alapértelmezettet, az `fristad kernel list` a telepítetteket, az `fristad kernel set <kernel>` pedig a váltásra szolgál.

### Firmware-frissítések

Nem csak a csomagjaid avulhatnak el. Sok laptop és periféria a Linux Vendor Firmware Service-en keresztül kínálja a BIOS-, SSD- és dokkoló-firmware-t, és az Fristad menü _Update > Firmware_ pontja letölti és telepíti mindazt, ami a hardveredre vár. Az első futtatáskor telepíti az `fwupd` csomagot. Sok firmware csak újraindítás közben írható fel, ezért ne lepődj meg, ha erre kér.

Amikor magában a BIOS-ban kell módosítanod egy beállítást, tartsd lenyomva az `Alt` billentyűt a rendszermenüben (`Super + Escape`), és a _Reboot_ _Reboot to BIOS_ ponttá változik, amely közvetlenül a firmware-beállításba indít újra, anélkül hogy induláskor el kellene kapnod a megfelelő billentyűt. Terminálból ez az `fristad system firmware`.

### Figyelmeztetés a közvetlen pacman/yay frissítésekről

Ha már ismered az Archot, csábító lehet egyszerűen magad futtatni a `pacman -Syu` vagy `yay -Syu` parancsot, de ha így teszel, lemaradsz a pillanatképről, a migrációkról és a konfigurációs frissítésekről, amelyeket az Fristad az új csomagokkal együtt futtat. Ezért az Fristad valójában leállít egy közvetlen rendszerfrissítést, és helyette az `fristad update` parancshoz irányít. (Ha tényleg tudod, mit csinálsz, a védelmi mechanizmus elárulja, hogyan kerülheted meg egyetlen tranzakció erejéig.)

### Rossz frissítések visszaállítása

Ha frissítés után valaha is problémád adódik, visszaállíthatod a rendszeredet a frissítés előtt készített pillanatképre. Csak indítsd újra, és válaszd ki a boot betöltőmenüben azt a pillanatképet, amely a frissítés elindítása előtti állapotot rögzíti.

![bootloader](images/bootloader.webp)

Ha a konfigurációs fájljaid valahogyan megsérültek, terminálban az `fristad reinstall` paranccsal Fristad-újratelepítést is végezhetsz. Ez újratelepíti az összes alapértelmezett Fristad csomagot, a stable csatornára tesz (Apple Silicon esetén edge csatornára), visszaminősít minden túl új csomagot, és visszaállítja az összes konfigurációs fájlt. Vedd figyelembe, hogy ezzel az Fristad alapértelmezéseihez fűzött összes saját konfigurációs módosításod felülíródik!
