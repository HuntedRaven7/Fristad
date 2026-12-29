# Aan de slag

Fristad wordt geïnstalleerd met behulp van een ISO. Je kunt kiezen tussen een installatie op de volledige schijf, die de hele schijf overneemt, of een installatie in vrije ruimte, die Fristad in de niet-toegewezen ruimte op een schijf plaatst — zo dual boot je naast Windows of een ander OS (zie [installatie voor dual boot](50-dual-boot-install.md) — let op dat je eerst BitLocker in Windows moet uitschakelen). In beide gevallen gebruikt de installatie standaard volledige versleuteling, en de optie voor de volledige schijf wist de geselecteerde schijf, dus zorg ervoor dat je een back-up maakt voordat je een bestaande schijf gebruikt!

Op een Apple Silicon Mac installeer je in plaats daarvan vanuit macOS, zonder ISO of USB-stick. Zie [Fristad voor Apple Silicon](44-mac-support.md#fristad-for-apple-silicon).

[Download de Fristad ISO](https://github.com/HuntedRaven7/Fristad) eerst, zet hem op een USB-stick (gebruik [Rufus](https://rufus.ie/) op Windows, [balenaEtcher](https://etcher.balena.io/) op Mac, of [caligula](https://github.com/ifd3f/caligula) op Linux), en start op vanaf de stick.

Schakel **Secure Boot** uit in je UEFI-instellingen voordat je vanaf de USB-stick opstart, maar laat **TPM 2.0** aan staan. Je kunt [Secure Boot instellen](48-security.md#secure-boot) zodra Fristad is geïnstalleerd.

Beantwoord vervolgens de configuratievragen en bevestig ze zoals hier:

 ![install-config](images/install-config.webp)

Selecteer vervolgens een schijf voor je installatie, leun achterover en kijk hoe de installatieshow voorbijrolt. Op de snelste moderne machines kan het in minder dan een minuut klaar zijn, maar zelfs op een oudere computer zou het niet meer dan 5 minuten moeten duren.

 ![install-done](images/install-done.webp)

Nu ben je klaar om te Fristad'en!

### Gebruik een bekabeld of 2.4ghz-toetsenbord!

Met de volledige schijfversleuteling kun je bij het opstarten het wachtwoord niet invoeren vanaf een Bluetooth-toetsenbord. Net zoals je geen Bluetooth-toetsenbord kunt gebruiken om de BIOS op een PC te openen. Je hebt een toetsenbord nodig dat een 2.4ghz-dongle of een kabel gebruikt (wat sowieso veel fijner is voor de latency!). Zelf ben ik dol op de [Lofree Flow84](https://www.lofree.co/products/lofree-flow-the-smoothest-mechanical-keyboard)!

### Installeren voor een andere eigenaar

Als je een machine instelt voor iemand anders — een familielid, een nieuwe medewerker, een koper — moet je de persoonlijke vragen niet namens hen beantwoorden. Druk op `Ctrl + C` in het allereerste scherm van het installatieprogramma (de toetsenbordselectie), en Fristad biedt aan om de machine in plaats daarvan voor te bereiden voor een andere eigenaar. Het systeem wordt meteen geïnstalleerd, maar alle persoonlijke instellingen — toetsenbordindeling, gebruikersnaam, wachtwoord — worden uitgesteld tot de machine voor de eerste keer opstart. De schijf is nog steeds versleuteld, en het wachtwoord dat de nieuwe eigenaar bij die eerste keer opstarten kiest, wordt ook het versleutelingswachtwoord. (Een machine die je al hebt gebruikt, kan ook zonder herinstallatie worden overgedragen — zie [de computer resetten](48-security.md).)

### Onbeheerde installaties

De ISO kan ook volledig zelfstandig installeren — geen toetsenbord, geen wizard — wanneer de configuratie op een tweede schijf wordt aangeleverd. Dat is de manier om Fristad te behandelen als basisimage voor VM's en machineparken. Zie [onbeheerde installaties](51-unattended-installs.md).

### Versleuteling

Fristad wordt altijd geïnstalleerd met versleuteling. Dat is de veilige, verantwoorde keuze voor elke computer die mogelijk verloren kan raken of gestolen kan worden. Je wilt niet dat iemand met toegang tot je hardware bij je gegevens kan!

Voor een machine die moet opstarten zonder dat er iemand is om het schijfwachtwoord in te typen, zoals een machine op afstand of een machine die je aan een agent hebt overgedragen, schakel je in plaats daarvan [Inloggen zonder wachtwoord](48-security.md#passwordless-login) in.

### Taal

Fristad spreekt 50 talen — dezelfde set als https://github.com/HuntedRaven7/Fristad — en Engels is de standaardtaal. Om te wisselen open je het Fristad-menu en ga je naar _Instellingen > Regio > Taal_, of voer je `fristad language <code>` uit in een terminal (`fristad language list` toont de codes). Het menu, het bureaublad en Fristad's eigen meldingen veranderen onmiddellijk van taal, en elke applicatie die je daarna opent, volgt ook. Apps die al open waren, wisselen zodra je ze opnieuw start.

Om de taal te behouden maar datums, tijden, getallen, geld, eenheden en papierformaten te schrijven zoals een andere regio dat doet (bijvoorbeeld Engels met Europese datums en een 24-uursklok), kies je een regio onder _Instellingen > Regio > Opmaak_, waar elke keuze een voorbeeld toont, of voer je `fristad region formats <code>` uit (`fristad region formats list` toont de codes). _Zelfde als taal_ gaat terug naar de opmaak van de taal zelf. Net als bij het wisselen van taal bereikt dit de apps die je daarna opent.

Fristad is er in twee edities. De China-editie heeft Fristad's China-mirrors en apps die in het vasteland van China werken in plaats van geblokkeerde apps, met hun sneltoetsen; de globale editie is al het andere. Het installatieprogramma kiest de China-editie op basis van een tijdzone in het vasteland van China. Om te wisselen kies je _China_ of _Globaal_ onder _Instellingen > Regio > Editie_, of voer je `fristad region set cn` of `fristad region set global` uit. Het voegt meteen de apps en sneltoetsen van de editie toe en werkt het systeem bij vanaf de mirrors ervan; ontwikkelaarstools zoals npm, pip en Go volgen na je volgende herstart.

### Hulp als je vastloopt

Als je vastloopt, vind je meestal wel iemand die wil helpen in het _#fristad-help_-kanaal op [de community-Discord](https://github.com/HuntedRaven7/Fristad/discussions).
