# Aggiornamenti

Fristad e i tuoi pacchetti vengono mantenuti aggiornati tramite _Update > Fristad_ nel menu di Fristad (`Super + Space`).


Quando vengono pubblicate nuove release, a destra dell'orologio apparirà un'icona con una freccia circolare. Cliccala e il processo di aggiornamento si avvierà.

![update-available](images/update-available.webp)

### Fristad canali


Ma se vuoi aiutare a individuare quei potenziali problemi, puoi usare il canale edge. In questo modo i tuoi pacchetti Fristad seguiranno le build di sviluppo più recenti e potrai aggiornare ai pacchetti Arch più recenti non appena saranno disponibili. Dovresti farlo solo se hai esperienza con Linux e sai come ripristinare un sistema che presenta problemi.

Prima di ogni nuova major release, faremo la validazione finale utilizzando il canale RC. Se ti interessa aiutare con le rifiniture finali, vieni a trovarci in #fristad-release-candidates su Discord.

Infine, c'è il canale dev, che collega Fristad direttamente a un checkout git del codice sorgente in `~/fristad`, combinato con i pacchetti edge. Dovresti usare questo canale solo se sei un utente Linux esperto, lavori direttamente su Fristad e sei disposto a tollerare malfunzionamenti.

Puoi passare da un canale all'altro utilizzando _Update > Channel_ nel menu di Fristad (oppure `fristad channel set <stable|rc|edge|dev>` nel terminale, con `fristad channel current` per vedere dove ti trovi).

### Cambiare kernel

Fristad avvia il proprio kernel `linux-fristad`, ma puoi tenerne altri installati accanto, come il kernel `linux` standard di Arch o una build sperimentale che stai testando. Quando ne è presente più di uno, _Update > Kernel_ nel menu di Fristad li elenca con un segno di spunta accanto a quello che viene avviato per impostazione predefinita. Scegline un altro, inserisci la password una volta e verrà avviato dopo il prossimo riavvio. Gli altri kernel rimangono nel menu di avvio, quindi puoi comunque sceglierne uno manualmente se il nuovo predefinito ti crea problemi. Nel terminale, usa `fristad kernel` per vedere il predefinito attuale, `fristad kernel list` per vedere cosa è installato e `fristad kernel set <kernel>` per cambiarlo.

### Aggiornamenti firmware

I tuoi pacchetti non sono l'unica cosa che diventa obsoleta. Molti laptop e periferiche distribuiscono firmware per BIOS, SSD e dock tramite il Linux Vendor Firmware Service, e _Update > Firmware_ nel menu di Fristad scaricherà e installerà tutto ciò che è in attesa per il tuo hardware. La prima volta che lo esegui installa `fwupd`. Molti firmware possono essere scritti solo durante un riavvio, quindi non sorprenderti se te ne viene chiesto uno.

Quando devi modificare un'impostazione nel BIOS stesso, tieni premuto `Alt` nel menu di sistema (`Super + Escape`) e _Reboot_ si trasformerà in _Reboot to BIOS_, che riavvia direttamente nella configurazione del firmware senza dover premere il tasto giusto al momento dell'avvio. Dal terminale, usa `fristad system firmware`.

### Avvertenza sugli aggiornamenti diretti con pacman/yay

Se hai già familiarità con Arch, potresti essere tentato di eseguire semplicemente `pacman -Syu` o `yay -Syu` da solo, ma se lo fai perderai lo snapshot, le migrazioni e gli aggiornamenti di configurazione che Fristad esegue insieme ai nuovi pacchetti. È per questo che Fristad bloccherà effettivamente un aggiornamento di sistema diretto e ti indirizzerà invece a `fristad update`. (Se sai davvero quello che stai facendo, la protezione ti indicherà come aggirarla per una singola operazione.)

### Ripristino in caso di aggiornamenti problematici

Se dopo un aggiornamento dovessi mai avere un problema, puoi ripristinare il sistema allo snapshot creato prima dell'aggiornamento. Basta riavviare e selezionare nel menu di avvio lo snapshot precedente all'inizio dell'aggiornamento.

![bootloader](images/bootloader.webp)

Se in qualche modo i tuoi file di configurazione sono stati danneggiati, puoi anche eseguire una reinstallazione di Fristad utilizzando `fristad reinstall` nel terminale. Questo reinstallerà tutti i pacchetti predefiniti di Fristad, ti riporterà su stable (edge su Apple Silicon), effettuerà il downgrade di eventuali pacchetti troppo recenti e reimposterà tutti i file di configurazione. Tieni presente che, così facendo, tutte le modifiche apportate alla configurazione utente rispetto ai valori predefiniti di Fristad verranno sovrascritte!
