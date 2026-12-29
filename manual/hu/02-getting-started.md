# Kezdés

Az Fristad egy ISO segítségével telepíthető. Választhatsz a teljes lemezes telepítés, amely átveszi az egész meghajtót, és a szabad helyre történő telepítés között, amely az Fristad-t a meghajtó le nem foglalt területére teszi — így indíthatsz kettős rendszerben Windows vagy egy másik OS mellett (lásd: [kettős rendszerindítású telepítés](50-dual-boot-install.md) — vedd figyelembe, hogy előbb ki kell kapcsolnod a BitLockert a Windowsban). Mindkét esetben a telepítés alapértelmezetten teljes titkosítást használ, a teljes lemezes opció pedig törli a kiválasztott meghajtót, ezért mindenképp készíts biztonsági mentést, mielőtt egy már használatban lévőt használnál!

Apple Silicon Macen ehelyett macOS alól telepítesz, ISO és USB stick nélkül. Lásd: [Fristad Apple Siliconra](44-mac-support.md#fristad-for-apple-silicon).

Először [töltsd le az Fristad ISO-t](https://github.com/HuntedRaven7/Fristad), tedd egy USB stickre (Windowson használj [Rufust](https://rufus.ie/), Macen [balenaEtchert](https://etcher.balena.io/), Linuxon [caligulát](https://github.com/ifd3f/caligula)), és bootolj a stickről.

Kapcsold ki a **Secure Boot** funkciót az UEFI-beállításokban, mielőtt az USB stickről bootolnál, de a **TPM 2.0**-t hagyd bekapcsolva. A [Secure Bootot beállíthatod](48-security.md#secure-boot), miután az Fristad települt.

Ezután válaszolj a konfigurációs kérdésekre, és erősítsd meg őket így:

 ![install-config](images/install-config.webp)

Ezután válassz ki egy meghajtót a telepítéshez, dőlj hátra, és nézd végig a telepítés műsorát. A leggyorsabb modern gépeken egy perc alatt megvan, de még egy régebbi számítógépen sem tarthat tovább 5 percnél.

 ![install-done](images/install-done.webp)

Most már készen állsz az Fristad használatára!

### Használj vezetékes vagy 2.4ghz billentyűzetet!

A teljes lemezes titkosítás nem engedi, hogy Bluetooth-billentyűzetről írd be a jelszót induláskor. Ahogy PC-n sem tudsz Bluetooth-billentyűzettel belépni a BIOS-ba. Olyan billentyűzetre lesz szükséged, amely vagy 2.4ghz dongle-t, vagy kábelt használ (ami késleltetés szempontból amúgy is sokkal jobb!). Nekem személy szerint nagyon bejön a [Lofree Flow84](https://www.lofree.co/products/lofree-flow-the-smoothest-mechanical-keyboard)!

### Telepítés másik tulajdonos számára

Ha valaki másnak állítasz be egy gépet — egy családtagnak, egy új alkalmazottnak, egy vevőnek —, ne az ő nevükben válaszold meg a személyes kérdéseket. Nyomd meg a `Ctrl + C` billentyűkombinációt a telepítő legelső képernyőjén (a billentyűzetválasztáson), és az Fristad felajánlja, hogy inkább másik tulajdonos számára készíti elő a gépet. A rendszer azonnal települ, de minden személyes beállítás — billentyűzetkiosztás, felhasználónév, jelszó — elmarad addig, amíg a gép először el nem indul. A meghajtó továbbra is titkosított, és az új tulajdonos által az első induláskor választott jelszó lesz a titkosítási jelszó is. (Egy már általad használt gép is átadható újratelepítés nélkül — lásd: [a számítógép visszaállítása](48-security.md).)

### Felügyelet nélküli telepítések

Az ISO teljesen önállóan is tud telepíteni — billentyűzet és varázsló nélkül —, ha egy második meghajtón megkapja a konfigurációját. Így érdemes az Fristad-t alap image-ként kezelni VM-ekhez és gépparkokhoz. Lásd: [felügyelet nélküli telepítések](51-unattended-installs.md).

### Titkosítás

Az Fristad mindig titkosítással települ. Ez a biztonságos, felelős választás minden olyan számítógéphez, amely esetleg elveszhet vagy ellophatják. Nem akarod, hogy bárki, aki hozzáfér a hardveredhez, hozzáférhessen az adataidhoz!

Olyan géphez, amelynek úgy kell elindulnia, hogy senki nincs ott a lemezjelszó beírásához, például egy távoli géphez vagy egy olyanhoz, amelyet egy agentnek adtál át, inkább kapcsold be a [jelszó nélküli bejelentkezést](48-security.md#passwordless-login).

### Nyelv

Az Fristad 50 nyelven beszél — ugyanazt a készletet, mint az https://github.com/HuntedRaven7/Fristad —, és az alapértelmezett az angol. A váltáshoz nyisd meg az Fristad menüt, és menj a _Setup > Region > Language_ menüpontra, vagy futtasd a `fristad language <code>` parancsot egy terminálban (az `fristad language list` megmutatja a kódokat). A menü, az asztal és az Fristad saját értesítései azonnal nyelvet váltanak, és minden utána megnyitott alkalmazás is követi őket. A már nyitva lévő alkalmazások akkor váltanak, amikor újraindítod őket.

Ha meg akarod tartani a nyelvet, de a dátumokat, időket, számokat, pénzt, mértékegységeket és papírméreteket egy másik régió szokásai szerint akarod írni (például angol európai dátumokkal és 24 órás órával), válassz egy régiót a _Setup > Region > Formats_ alatt, ahol minden választás mintát is mutat, vagy futtasd az `fristad region formats <code>` parancsot (az `fristad region formats list` megmutatja a kódokat). A _Same as language_ visszaállít a nyelv saját formátumaira. Ahogy a nyelvválasztás, ez is az utána megnyitott alkalmazásokat éri el.

Az Fristad két kiadásban érhető el. A China kiadás az Fristad kínai tükreit és olyan alkalmazásokat tartalmaz, amelyek Kína szárazföldi részén működnek a blokkoltak helyett, azok gyorsbillentyűivel; a global kiadás minden más. A telepítő a China kiadást választja ki egy kínai szárazföldi időzóna alapján. A váltáshoz válaszd a _China_ vagy a _Global_ lehetőséget a _Setup > Region > Edition_ alatt, vagy futtasd az `fristad region set cn` vagy az `fristad region set global` parancsot. Azonnal hozzáadja a kiadás alkalmazásait és gyorsbillentyűit, és frissíti a rendszert annak tükreiről; a fejlesztői eszközök, mint az npm, pip és Go, a következő újraindításod után követik.

### Segítség, ha elakadsz

Ha elakadsz, általában találsz valakit, aki szívesen segít a _#fristad-help_ csatornán [a közösségi Discordon](https://github.com/HuntedRaven7/Fristad/discussions).
