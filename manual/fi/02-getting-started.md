# Aloittaminen

Fristad asennetaan ISO-tiedoston avulla. Voit valita täyden levyn asennuksen, joka ottaa koko aseman haltuunsa, tai vapaan tilan asennuksen, joka sijoittaa Fristadn aseman varaamattomaan tilaan — näin teet kaksoiskäynnistyksen Windowsin tai toisen käyttöjärjestelmän rinnalla (katso [kaksoiskäynnistysasennus](50-dual-boot-install.md) — huomaa, että sinun on ensin poistettava BitLocker käytöstä Windowsissa). Joka tapauksessa asennus käyttää oletuksena täyttä salausta, ja täyden levyn vaihtoehto pyyhkii valitun aseman, joten muista ottaa varmuuskopio ennen kuin käytät olemassa olevaa asemaa!

Apple Silicon Macilla asennat sen sen sijaan macOS:stä, ilman ISO-tiedostoa tai USB-tikkua. Katso [Fristad Apple Siliconille](44-mac-support.md#fristad-for-apple-silicon).

[Lataa Fristad ISO](https://github.com/HuntedRaven7/Fristad) ensin, laita se USB-tikulle (käytä [Rufus](https://rufus.ie/) Windowsissa, [balenaEtcher](https://etcher.balena.io/) Macilla tai [caligula](https://github.com/ifd3f/caligula) Linuxissa) ja käynnistä tietokone tikulta.

Poista **Secure Boot** käytöstä UEFI-asetuksissasi ennen USB-tikulta käynnistämistä, mutta jätä **TPM 2.0** päälle. Voit [ottaa Secure Bootin käyttöön](48-security.md#secure-boot), kun Fristad on asennettu.

Vastaa sitten määrityskysymyksiin ja vahvista ne näin:

 ![install-config](images/install-config.webp)

Valitse sitten asema asennustasi varten, istu alas ja katso asennusesityksen etenemistä. Se voi valmistua alle minuutissa nopeimmilla nykyaikaisilla koneilla, mutta sen ei pitäisi kestää yli 5 minuuttia edes vanhemmalla tietokoneella.

 ![install-done](images/install-done.webp)

Nyt olet valmis Fristadyn!

### Käytä langallista tai 2.4ghz-näppäimistöä!

Täyden levyn salaus ei anna sinun syöttää salasanaa Bluetooth-näppäimistöltä käynnistyksen yhteydessä. Aivan kuten et voi käyttää Bluetooth-näppäimistöä PC:n BIOSiin siirtymiseen. Tarvitset näppäimistön, joka käyttää joko 2.4ghz-vastaanotinta tai kaapelia (mikä on muutenkin paljon mukavampaa viiveen kannalta!). Itse rakastan [Lofree Flow84](https://www.lofree.co/products/lofree-flow-the-smoothest-mechanical-keyboard) -näppäimistöä!

### Asentaminen toiselle omistajalle

Jos valmistelet konetta jollekin toiselle — perheenjäsenelle, uudelle työntekijälle, ostajalle — sinun ei pitäisi vastata henkilökohtaisiin kysymyksiin heidän puolestaan. Paina `Ctrl + C` asennusohjelman aivan ensimmäisessä näytössä (näppäimistön valinta), niin Fristad tarjoaa mahdollisuuden valmistella koneen sen sijaan toiselle omistajalle. Järjestelmä asentuu heti, mutta kaikki henkilökohtainen määritys — näppäimistöasettelu, käyttäjänimi, salasana — lykkääntyy, kunnes kone käynnistyy ensimmäisen kerran. Asema on silti salattu, ja salasanasta, jonka uusi omistaja valitsee ensimmäisellä käynnistyksellä, tulee myös salauksen salasana. (Jo käyttämäsi kone voidaan luovuttaa myös ilman uudelleenasennusta — katso [tietokoneen nollaaminen](48-security.md).)

### Valvomattomat asennukset

ISO voi myös asentua täysin itsestään — ilman näppäimistöä, ilman ohjattua toimintoa — kun sen määritys annetaan sille toisella asemalla. Se on tapa käsitellä Fristada peruslevykuvana VM-koneille ja konelaivueille. Katso [valvomattomat asennukset](51-unattended-installs.md).

### Salaus

Fristad asennetaan aina salauksen kanssa. Se on turvallinen ja vastuullinen valinta jokaiselle tietokoneelle, joka voi mahdollisesti kadota tai tulla varastetuksi. Et halua kenenkään, jolla on pääsy laitteistoosi, pääsevän käsiksi tietoihisi!

Koneelle, jonka on käynnistyttävä ilman, että kukaan on paikalla kirjoittamassa levyn salasanaa, kuten etäkoneelle tai koneelle, jonka olet luovuttanut agentille, ota sen sijaan käyttöön [Salasanaton kirjautuminen](48-security.md#passwordless-login).

### Kieli

Fristad puhuu 50 kieltä — samaa joukkoa kuin https://github.com/HuntedRaven7/Fristad — ja englanti on oletus. Vaihtaaksesi avaa Fristad-valikko ja siirry kohtaan _Asetukset > Alue > Kieli_ tai aja `fristad language <code>` päätteessä (`fristad language list` näyttää koodit). Valikko, työpöytä ja Fristadn omat ilmoitukset vaihtavat kielen välittömästi, ja jokainen sen jälkeen avaamasi sovellus seuraa perässä. Jo auki olleet sovellukset vaihtavat, kun käynnistät ne uudelleen.

Säilyttääksesi kielen mutta kirjoittaaksesi päivämäärät, ajat, numerot, rahat, yksiköt ja paperikoot toisen alueen tavalla (esimerkiksi englanti eurooppalaisilla päivämäärillä ja 24 tunnin kellolla), valitse alue kohdasta _Asetukset > Alue > Muodot_, jossa jokaisen valinnan kohdalla näkyy esimerkki, tai aja `fristad region formats <code>` (`fristad region formats list` näyttää koodit). _Sama kuin kieli_ palaa kielen omiin muotoihin. Kielen vaihdon tavoin se koskee sovelluksia, jotka avaat sen jälkeen.

Fristadsta on kaksi versiota. Kiina-versiossa on Fristadn Kiina-peilit ja sovellukset, jotka toimivat Manner-Kiinassa estettyjen tilalla, niiden pikanäppäimineen; maailmanlaajuinen versio on kaikki muu. Asennusohjelma valitsee Kiina-version Manner-Kiinan aikavyöhykkeen perusteella. Vaihtaaksesi valitse _Kiina_ tai _Globaali_ kohdasta _Asetukset > Alue > Versio_ tai aja `fristad region set cn` tai `fristad region set global`. Se lisää version sovellukset ja pikanäppäimet ja päivittää järjestelmän sen peileistä heti; kehittäjätyökalut, kuten npm, pip ja Go, seuraavat seuraavan uudelleenkäynnistyksesi jälkeen.

### Apua, jos olet jumissa

Jos jäät jumiin, löydät yleensä jonkun halukkaan auttamaan _#fristad-help_-kanavalta [yhteisön Discordissa](https://github.com/HuntedRaven7/Fristad/discussions).
