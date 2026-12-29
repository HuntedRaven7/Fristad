# Kom godt i gang

Fristad installeres ved hjælp af en ISO. Du kan vælge mellem en installation på hele disken, som overtager hele drevet, eller en installation i ledig plads, som lægger Fristad i den ikke-allokerede plads på et drev — det er sådan, du dual-booter ved siden af Windows eller et andet OS (se [installation med dual boot](50-dual-boot-install.md) — bemærk, at du først skal slå BitLocker fra i Windows). Uanset hvad er installationen som standard med fuld kryptering, og valget med hele disken vil slette det valgte drev, så sørg for at tage en backup, før du bruger et eksisterende drev!

På en Apple Silicon Mac installerer du i stedet fra macOS, uden nogen ISO eller USB-nøgle. Se [Fristad til Apple Silicon](44-mac-support.md#fristad-for-apple-silicon).

[Download Fristad ISO'en](https://github.com/HuntedRaven7/Fristad) først, læg den på en USB-nøgle (brug [Rufus](https://rufus.ie/) på Windows, [balenaEtcher](https://etcher.balena.io/) på Mac eller [caligula](https://github.com/ifd3f/caligula) på Linux), og boot fra nøglen.

Slå **Secure Boot** fra i dine UEFI-indstillinger, før du booter fra USB-nøglen, men lad **TPM 2.0** være slået til. Du kan [opsætte Secure Boot](48-security.md#secure-boot), når Fristad er installeret.

Besvar derefter konfigurationsspørgsmålene, og bekræft dem sådan her:

 ![install-config](images/install-config.webp)

Vælg derefter et drev til din installation, og læn dig tilbage og se installationsshowet køre. Det kan være færdigt på under et minut på de hurtigste moderne maskiner, men det bør ikke tage mere end 5 minutter selv på en ældre computer.

 ![install-done](images/install-done.webp)

Nu er du klar til Fristad!

### Brug et kablet eller 2.4ghz-tastatur!

Krypteringen af hele disken lader dig ikke indtaste adgangskoden fra et Bluetooth-tastatur ved opstart. Ligesom du ikke kan bruge et Bluetooth-tastatur til at komme ind i BIOS på en PC. Du skal bruge et tastatur, der enten bruger en 2.4ghz-dongle eller et kabel (hvilket alligevel er meget rarere med hensyn til forsinkelse!). Jeg elsker personligt [Lofree Flow84](https://www.lofree.co/products/lofree-flow-the-smoothest-mechanical-keyboard)!

### Installation til en anden ejer

Hvis du sætter en maskine op til en anden — et familiemedlem, en ny medarbejder, en køber — bør du ikke besvare de personlige spørgsmål på deres vegne. Tryk på `Ctrl + C` på installatørens allerførste skærm (tastaturvalget), og Fristad vil i stedet tilbyde at klargøre maskinen til en anden ejer. Systemet installeres med det samme, men al den personlige opsætning — tastaturlayout, brugernavn, adgangskode — udskydes, til maskinen booter første gang. Drevet er stadig krypteret, og den adgangskode, den nye ejer vælger ved den første boot, bliver også krypteringsadgangskoden. (En maskine, du allerede har brugt, kan også overdrages uden en geninstallation — se [nulstilling af computeren](48-security.md).)

### Installationer uden opsyn

ISO'en kan også installere helt af sig selv — intet tastatur, ingen guide — når den får sin konfiguration på et andet drev. Det er måden at behandle Fristad som et basisimage til VM'er og maskinparker på. Se [installationer uden opsyn](51-unattended-installs.md).

### Kryptering

Fristad installeres altid med kryptering. Det er det sikre, ansvarlige valg for enhver computer, der overhovedet kan blive væk eller stjålet. Du vil ikke have, at nogen med adgang til din hardware kan få fat i dine data!

Til en maskine, der skal boote, uden at nogen er der til at indtaste diskadgangskoden, som en fjernmaskine eller en, du har overladt til en agent, skal du i stedet slå [login uden adgangskode](48-security.md#passwordless-login) til.

### Sprog

Fristad taler 50 sprog — det samme sæt som https://github.com/HuntedRaven7/Fristad — og engelsk er standarden. For at skifte skal du åbne Fristad-menuen og gå til _Opsætning > Region > Sprog_, eller køre `fristad language <code>` i en terminal (`fristad language list` viser koderne). Menuen, skrivebordet og Fristads egne notifikationer skifter sprog med det samme, og alle programmer, du åbner bagefter, følger også med. Programmer, der allerede var åbne, skifter, når du genstarter dem.

For at beholde sproget, men skrive datoer, tidspunkter, tal, penge, enheder og papirstørrelser, som en anden region gør (f.eks. engelsk med europæiske datoer og 24-timers ur), skal du vælge en region under _Opsætning > Region > Formater_, hvor hvert valg viser et eksempel, eller køre `fristad region formats <code>` (`fristad region formats list` viser koderne). _Samme som sprog_ går tilbage til sprogets egne formater. Som ved et sprogskift når det frem til de programmer, du åbner bagefter.

Fristad fås i to udgaver. Kina-udgaven har Fristads Kina-spejle og programmer, der virker i Fastlandskina, i stedet for blokerede programmer, med deres genvejstaster; den globale udgave er alt det andet. Installatøren vælger Kina-udgaven ud fra en tidszone i Fastlandskina. For at skifte skal du vælge _Kina_ eller _Global_ under _Opsætning > Region > Udgave_, eller køre `fristad region set cn` eller `fristad region set global`. Det tilføjer udgavens programmer og genvejstaster og opdaterer systemet fra dens spejle med det samme; udviklerværktøjer som npm, pip og Go følger efter din næste genstart.

### Hjælp, hvis du sidder fast

Hvis du sidder fast, kan du som regel finde nogen, der vil hjælpe, i kanalen _#fristad-help_ på [fællesskabets Discord](https://github.com/HuntedRaven7/Fristad/discussions).
