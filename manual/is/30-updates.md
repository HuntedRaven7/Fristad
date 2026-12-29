# Uppfærslur

Fristad og pakkarnir þínir eru haldnir uppfærðum í gegnum _Update > Fristad_ í Fristad-valmyndinni (`Super + Space`).


Þegar nýjar útgáfur koma út birtist tákn með hringör hægra megin við klukkuna þína. Smelltu á það og uppfærsluferlið hefst.

![update-available](images/update-available.webp)

### Fjórar rásir


En ef þú vilt hjálpa til við að koma auga á þessi hugsanlegu vandamál geturðu keyrt á edge-rásinni. Það heldur Fristad-pökkunum þínum í takt við nýjustu þróunarútgáfur og gerir þér kleift að uppfæra í nýjustu Arch-pakkana um leið og þeir verða fáanlegir. Þú ættir aðeins að gera þetta ef þú hefur reynslu af Linux og veist hvernig á að endurheimta kerfi sem lendir í vandræðum.

Fyrir hverja nýja stóra útgáfu munum við framkvæma lokaúttekt með RC-rásinni. Ef þú hefur áhuga á að hjálpa til við lokafráganginn, komdu þá og vertu með í #fristad-release-candidates á Discord.

Að lokum er dev-rásin, sem tengir Fristad beint við git-úttekt á frumkóðanum í `~/fristad`, ásamt edge-pökkunum. Þú ættir aðeins að nota þessa rás ef þú ert reyndur Linux-notandi, vinnur beint að Fristad og ert tilbúinn að þola bilanir.

Þú getur skipt á milli rása með _Update > Channel_ í Fristad-valmyndinni (eða `fristad channel set <stable|rc|edge|dev>` í skelinni, með `fristad channel current` til að sjá hvar þú ert).

### Að skipta um kjarna

Fristad ræsir sinn eigin `linux-fristad` kjarna, en þú getur haft aðra uppsetta við hliðina á honum, eins og staðlaða Arch `linux` kjarnann eða tilraunaútgáfu sem þú ert að prófa. Þegar það er fleiri en einn listar _Update > Kernel_ í Fristad-valmyndinni þá upp með hak við þann sem ræsist sjálfgefið. Veldu annan, sláðu inn lykilorðið þitt einu sinni, og hann ræsist eftir næstu endurræsingu. Hinir kjarnarnir eru áfram í ræsivalmyndinni, svo þú getur samt valið einn handvirkt ef nýja sjálfgefna valið veldur þér vandræðum. Í skelinni er það `fristad kernel` til að sjá núverandi sjálfgefna kjarnann, `fristad kernel list` fyrir það sem er uppsett, og `fristad kernel set <kernel>` til að skipta.

### Fastbúnaðaruppfærslur

Pakkarnir þínir eru ekki það eina sem verður úrelt. Margar fartölvur og jaðartæki senda frá sér BIOS-, SSD- og tengikvíarfastbúnað í gegnum Linux Vendor Firmware Service, og _Update > Firmware_ í Fristad-valmyndinni sækir og setur upp allt sem vélbúnaðurinn þinn á í bið. Það setur upp `fwupd` í fyrsta skipti sem þú keyrir það. Mikið af fastbúnaði er aðeins hægt að skrifa við endurræsingu, svo vertu ekki hissa ef þú verður beðinn um eina slíka.

Þegar þú þarft að breyta stillingu í BIOS-inu sjálfu skaltu halda `Alt` inni í kerfisvalmyndinni (`Super + Escape`) og _Reboot_ breytist í _Reboot to BIOS_, sem endurræsir beint inn í uppsetningu fastbúnaðarins án þess að þú þurfir að ná réttum takka við ræsingu. Í skelinni er það `fristad system firmware`.

### Viðvörun um beinar pacman/yay-uppfærslur

Ef þú þekkir Arch nú þegar gætir þú freistast til að keyra bara `pacman -Syu` eða `yay -Syu` sjálfur, en ef þú gerir það missir þú af skyndimyndinni, flutningunum og stillingauppfærslunum sem Fristad keyrir ásamt nýjum pökkum. Þess vegna mun Fristad í raun stöðva beina kerfisuppfærslu og benda þér á `fristad update` í staðinn. (Ef þú veist virkilega hvað þú ert að gera mun vörðurinn segja þér hvernig þú getur sniðgengið hann fyrir eina einstaka aðgerð.)

### Að afturkalla slæmar uppfærslur

Ef þú lendir einhvern tíma í vandræðum eftir að hafa uppfært geturðu afturkallað kerfið þitt í skyndimyndina sem tekin var fyrir uppfærsluna. Endurræstu bara og veldu skyndimyndina í ræsivalmyndinni frá því áður en þú byrjaðir uppfærsluna.

![bootloader](images/bootloader.webp)

Ef stillingarskrárnar þínar hafa einhvern veginn skemmst geturðu líka endursett Fristad með `fristad reinstall` í skelinni. Þetta mun endursetja alla sjálfgefna Fristad-pakka, setja þig á stable (edge á Apple Silicon) og lækka útgáfu allra pakka sem eru of nýir, og endurstilla allar stillingarskrár. Athugaðu að allar breytingar þínar á notandastillingum á sjálfgefnum stillingum Fristad verða yfirskrifaðar þegar þetta er gert!
