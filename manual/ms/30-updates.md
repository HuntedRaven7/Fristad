# Kemas Kini

Fristad dan pakej anda dikekalkan terkini melalui _Kemas Kini > Fristad_ dalam menu Fristad (`Super + Space`).


Apabila keluaran baharu dibuat, ikon anak panah bulat akan muncul di sebelah kanan jam anda. Klik ikon tersebut dan proses kemas kini akan bermula.

![update-available](images/update-available.webp)

### Empat saluran


Tetapi jika anda ingin membantu mengesan isu-isu yang berpotensi itu, anda boleh menggunakan saluran edge. Saluran itu akan memastikan pakej Fristad anda menjejaki binaan pembangunan terkini, dan membolehkan anda mengemas kini kepada pakej Arch terkini sebaik sahaja ia tersedia. Anda patut melakukan ini hanya jika anda berpengalaman dengan Linux, dan tahu cara memulihkan sistem yang bermasalah.

Sebelum sebarang keluaran utama baharu, kami akan melakukan pengesahan akhir menggunakan saluran RC. Jika anda berminat untuk membantu dengan sentuhan akhir, mari sertai kami di #fristad-release-candidates di Discord.

Akhir sekali, terdapat saluran dev, yang menghubungkan Fristad terus kepada checkout git bagi kod sumber dalam `~/fristad`, digabungkan dengan pakej edge. Anda patut menggunakan saluran ini hanya jika anda pengguna Linux yang berpengalaman, bekerja secara langsung pada Fristad, dan sanggup menerima kerosakan.

Anda boleh bertukar antara saluran menggunakan _Kemas Kini > Saluran_ daripada menu Fristad (atau `fristad channel set <stable|rc|edge|dev>` dalam terminal, dengan `fristad channel current` untuk melihat saluran semasa anda).

### Bertukar kernel

Fristad membut kernel `linux-fristad` miliknya sendiri, tetapi anda boleh mengekalkan kernel lain yang dipasang bersebelahan dengannya, seperti kernel `linux` Arch stok atau binaan eksperimen yang sedang anda uji. Apabila terdapat lebih daripada satu, _Kemas Kini > Kernel_ dalam menu Fristad menyenaraikannya dengan tanda semak di sebelah kernel yang membut secara lalai. Pilih yang lain, masukkan kata laluan anda sekali, dan ia akan membut selepas but semula yang seterusnya. Kernel lain kekal dalam menu but, jadi anda masih boleh memilih satu secara manual jika lalai baharu itu menyusahkan anda. Dalam terminal, gunakan `fristad kernel` untuk melihat lalai semasa, `fristad kernel list` untuk melihat apa yang dipasang, dan `fristad kernel set <kernel>` untuk bertukar.

### Kemas kini perisian tegar

Pakej anda bukan satu-satunya perkara yang menjadi lapuk. Banyak komputer riba dan peranti tambahan menghantar perisian tegar BIOS, SSD, dan dok melalui Linux Vendor Firmware Service, dan _Kemas Kini > Perisian Tegar_ dalam menu Fristad akan mengambil dan memasang apa sahaja yang telah menunggu untuk perkakasan anda. Ia memasang `fwupd` pada kali pertama anda menjalankannya. Banyak perisian tegar hanya boleh ditulis semasa but semula, jadi jangan terkejut jika anda diminta untuk melakukannya.

Apabila anda perlu menukar tetapan dalam BIOS itu sendiri, tahan `Alt` dalam menu sistem (`Super + Escape`) dan _But Semula_ bertukar menjadi _But Semula ke BIOS_, yang memulakan semula terus ke dalam persediaan perisian tegar tanpa perlu menekan kekunci yang betul pada masa but. Daripada terminal, gunakan `fristad system firmware`.

### Amaran tentang kemas kini pacman/yay secara langsung

Jika anda sudah biasa dengan Arch, anda mungkin tergoda untuk hanya menjalankan `pacman -Syu` atau `yay -Syu` sendiri, tetapi jika anda berbuat demikian, anda akan terlepas snapshot, migrasi, dan kemas kini konfigurasi yang dijalankan oleh Fristad bersama-sama pakej baharu. Itulah sebabnya Fristad sebenarnya akan menghentikan naik taraf sistem secara langsung dan mengarahkan anda kepada `fristad update` sebaliknya. (Jika anda benar-benar tahu apa yang anda lakukan, pengawal itu akan memberitahu anda cara memintasnya untuk satu transaksi.)

### Mengundur kemas kini yang bermasalah

Jika anda pernah menghadapi masalah selepas melakukan kemas kini, anda boleh mengundurkan sistem anda kepada snapshot yang diambil sebelum kemas kini. Hanya mulakan semula dan pilih snapshot dalam menu pemuatan but dari sebelum anda memulakan kemas kini.

![bootloader](images/bootloader.webp)

Jika entah bagaimana fail konfigurasi anda telah rosak, anda juga boleh melakukan pemasangan semula Fristad menggunakan `fristad reinstall` dalam terminal. Ini akan memasang semula semua pakej Fristad lalai, meletakkan anda pada stable (edge pada Apple Silicon) dan menurunkan taraf sebarang pakej yang terlalu baharu, serta menetapkan semula semua fail konfigurasi. Ambil perhatian bahawa semua perubahan konfigurasi pengguna anda terhadap lalai Fristad akan ditulis ganti apabila anda melakukan ini!
