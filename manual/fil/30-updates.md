# Mga Update

Pinapanatiling napapanahon ang Fristad at ang iyong mga package sa pamamagitan ng _Update > Fristad_ sa menu ng Fristad (`Super + Space`).


Kapag may mga bagong release, may lalabas na icon na bilog na arrow sa kanan ng iyong orasan. I-click ito at magsisimula ang proseso ng pag-update.

![update-available](images/update-available.webp)

### Apat na channel


Pero kung gusto mong tumulong na matukoy ang mga posibleng isyung iyon, puwede kang tumakbo sa edge na channel. Pananatilihin nitong sumusunod ang iyong mga package ng Fristad sa pinakabagong development builds, at hahayaan kang mag-update sa pinakabagong mga package ng Arch sa sandaling maging available na ang mga ito. Dapat mo lang itong gawin kung may karanasan ka na sa Linux, at alam mo kung paano bawiin ang isang system na nagkaproblema.

Bago ang anumang bagong major release, gagawa kami ng panghuling validation gamit ang RC na channel. Kung interesado kang tumulong sa panghuling pagpulido, makisama ka sa #fristad-release-candidates sa Discord.

Panghuli, nariyan ang dev na channel, na direktang nag-uugnay sa Fristad sa isang git checkout ng source code sa `~/fristad`, kasama ng mga edge na package. Dapat mo lang gamitin ang channel na ito kung isa kang bihasang user ng Linux, direktang nagtatrabaho sa Fristad, at handang tiisin ang pagkasira.

Puwede kang lumipat sa pagitan ng mga channel gamit ang _Update > Channel_ mula sa menu ng Fristad (o `fristad channel set <stable|rc|edge|dev>` sa terminal, kasama ng `fristad channel current` para makita kung nasaan ka).

### Pagpapalit ng mga kernel

Ginagamit ng Fristad sa pag-boot ang sarili nitong `linux-fristad` kernel, pero puwede kang magpanatili ng iba pang naka-install sa tabi nito, tulad ng stock na Arch `linux` kernel o isang experimental na build na sinusubukan mo. Kapag higit sa isa ang nariyan, inililista sila ng _Update > Kernel_ sa menu ng Fristad na may check sa tabi ng isa na nagbu-boot bilang default. Pumili ng iba, ilagay ang iyong password nang isang beses, at magbu-boot ito pagkatapos ng susunod na pag-restart. Mananatili ang iba pang kernel sa boot menu, kaya puwede ka pa ring pumili ng isa nang mano-mano kung magbibigay sa iyo ng problema ang bagong default. Sa terminal, `fristad kernel` ito para makita ang kasalukuyang default, `fristad kernel list` para sa kung ano ang naka-install, at `fristad kernel set <kernel>` para lumipat.

### Mga update sa firmware

Hindi lang ang iyong mga package ang naluluma. Maraming laptop at peripheral ang nagpapadala ng BIOS, SSD, at dock firmware sa pamamagitan ng Linux Vendor Firmware Service, at kukunin at i-i-install ng _Update > Firmware_ sa menu ng Fristad ang anumang naghihintay para sa iyong hardware. Ini-install nito ang `fwupd` sa unang beses na patakbuhin mo ito. Maraming firmware ang maisusulat lang sa panahon ng isang reboot, kaya huwag magulat kung hihilingin sa iyo ang isa.

Kapag kailangan mong baguhin ang isang setting sa BIOS mismo, pindutin nang matagal ang `Alt` sa system menu (`Super + Escape`) at ang _Reboot_ ay magiging _Reboot to BIOS_, na direktang magre-restart papunta sa firmware setup nang hindi mo kailangang abangan ang tamang key sa pag-boot. Mula sa terminal, `fristad system firmware` ito.

### Babala tungkol sa direktang mga update ng pacman/yay

Kung pamilyar ka na sa Arch, baka matukso kang patakbuhin na lang mismo ang `pacman -Syu` o `yay -Syu`, pero kung gagawin mo iyon, makakaligtaan mo ang snapshot, mga migration, at mga update sa configuration na pinapatakbo ng Fristad kasama ng mga bagong package. Kaya talagang pipigilan ng Fristad ang isang direktang pag-upgrade ng system at ituturo ka sa `fristad update` sa halip. (Kung talagang alam mo ang ginagawa mo, sasabihin sa iyo ng guard kung paano ito i-bypass para sa isang transaksyon.)

### Pag-rollback ng mga masamang update

Kung magkaproblema ka kailanman pagkatapos mag-update, puwede mong i-rollback ang iyong system sa snapshot na kinuha bago ang update. Mag-restart lang at piliin sa boot loading menu ang snapshot mula bago mo sinimulan ang update.

![bootloader](images/bootloader.webp)

Kung sakaling nasira ang iyong mga configuration file, puwede ka ring magsagawa ng muling pag-install ng Fristad gamit ang `fristad reinstall` sa terminal. Muli nitong i-i-install ang lahat ng default na package ng Fristad, ilalagay ka sa stable (edge sa Apple Silicon) at ida-downgrade ang anumang package na masyadong bago, at ire-reset ang lahat ng configuration file. Tandaan na mapapatungan ang lahat ng pagbabagong ginawa mo bilang user sa mga default ng Fristad kapag ginawa mo ito!
