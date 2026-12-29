# Bermula

Fristad dipasang menggunakan ISO. Anda boleh memilih antara pemasangan penuh cakera, yang mengambil alih keseluruhan pemacu, atau pemasangan ruang kosong, yang meletakkan Fristad dalam ruang yang belum diperuntukkan pada pemacu — begitulah cara anda melakukan dwi-but bersama Windows atau OS lain (lihat [pemasangan dwi-but](50-dual-boot-install.md) — ambil perhatian bahawa anda perlu mematikan BitLocker dalam Windows terlebih dahulu). Walau apa pun, pemasangan secara lalai menggunakan penyulitan penuh, dan pilihan penuh cakera akan memadam pemacu yang dipilih, jadi pastikan anda membuat sandaran sebelum menggunakan pemacu sedia ada!

Pada Mac Apple Silicon, anda memasang dari macOS sebaliknya, tanpa ISO atau batang USB. Lihat [Fristad untuk Apple Silicon](44-mac-support.md#fristad-for-apple-silicon).

[Muat turun ISO Fristad](https://github.com/HuntedRaven7/Fristad) terlebih dahulu, letakkannya pada batang USB (gunakan [Rufus](https://rufus.ie/) pada Windows, [balenaEtcher](https://etcher.balena.io/) pada Mac, atau [caligula](https://github.com/ifd3f/caligula) pada Linux), dan but daripadanya.

Matikan **Secure Boot** dalam tetapan UEFI anda sebelum membut batang USB, tetapi biarkan **TPM 2.0** hidup. Anda boleh [menyediakan Secure Boot](48-security.md#secure-boot) setelah Fristad dipasang.

Kemudian jawab soalan konfigurasi, dan sahkannya seperti ini:

 ![install-config](images/install-config.webp)

Kemudian pilih pemacu untuk pemasangan anda, dan duduk berehat sambil menonton pertunjukan pemasangan berlangsung. Ia boleh selesai dalam masa kurang seminit pada mesin moden terpantas, tetapi tidak sepatutnya mengambil masa lebih daripada 5 minit walaupun pada komputer yang lebih lama.

 ![install-done](images/install-done.webp)

Sekarang anda sudah bersedia untuk Fristad!

### Gunakan papan kekunci berwayar atau 2.4ghz!

Penyulitan penuh cakera tidak akan membenarkan anda memasukkan kata laluan daripada papan kekunci Bluetooth semasa permulaan. Sama seperti anda tidak boleh menggunakan papan kekunci Bluetooth untuk memasuki BIOS pada PC. Anda memerlukan papan kekunci yang sama ada menggunakan dongle 2.4ghz atau kabel (yang jauh lebih baik untuk kependaman lagipun!). Saya sendiri amat menyukai [Lofree Flow84](https://www.lofree.co/products/lofree-flow-the-smoothest-mechanical-keyboard)!

### Memasang untuk pemilik lain

Jika anda menyediakan mesin untuk orang lain — ahli keluarga, pekerja baharu, pembeli — anda tidak sepatutnya menjawab soalan peribadi bagi pihak mereka. Tekan `Ctrl + C` pada skrin pertama pemasang (pemilihan papan kekunci), dan Fristad akan menawarkan untuk menyediakan mesin untuk pemilik lain sebaliknya. Sistem dipasang serta-merta, tetapi semua persediaan peribadi — susun atur papan kekunci, nama pengguna, kata laluan — ditangguhkan sehingga mesin dibut buat kali pertama. Pemacu masih disulitkan, dan kata laluan yang dipilih pemilik baharu pada but pertama itu menjadi kata laluan penyulitan juga. (Mesin yang telah anda gunakan juga boleh diserahkan tanpa pemasangan semula — lihat [menetapkan semula komputer](48-security.md).)

### Pemasangan tanpa pengawasan

ISO juga boleh memasang sepenuhnya dengan sendiri — tanpa papan kekunci, tanpa wizard — apabila konfigurasinya diberikan pada pemacu kedua. Itulah cara untuk melayan Fristad sebagai imej asas untuk VMs dan mesin armada. Lihat [pemasangan tanpa pengawasan](51-unattended-installs.md).

### Penyulitan

Fristad sentiasa dipasang dengan penyulitan. Ia pilihan yang selamat dan bertanggungjawab untuk mana-mana komputer yang mungkin hilang atau dicuri. Anda tidak mahu sesiapa yang mempunyai akses kepada perkakasan anda dapat mendapatkan data anda!

Untuk mesin yang perlu dibut tanpa sesiapa di sana untuk menaip kata laluan cakera, seperti mesin jauh atau mesin yang telah anda serahkan kepada ejen, hidupkan [Log masuk tanpa kata laluan](48-security.md#passwordless-login) sebaliknya.

### Bahasa

Fristad bertutur dalam 50 bahasa — set yang sama seperti https://github.com/HuntedRaven7/Fristad — dan bahasa Inggeris ialah lalainya. Untuk bertukar, buka menu Fristad dan pergi ke _Setup > Region > Language_, atau jalankan `fristad language <code>` dalam terminal (`fristad language list` menunjukkan kod-kodnya). Menu, desktop, dan pemberitahuan Fristad sendiri bertukar bahasa serta-merta, dan setiap aplikasi yang anda buka selepas itu turut mengikutinya. Aplikasi yang sudah dibuka akan bertukar setelah anda memulakannya semula.

Untuk mengekalkan bahasa tetapi menulis tarikh, masa, nombor, wang, unit dan saiz kertas mengikut cara rantau lain (bahasa Inggeris dengan tarikh Eropah dan jam 24 jam, contohnya), pilih rantau di bawah _Setup > Region > Formats_, di mana setiap pilihan menunjukkan contoh, atau jalankan `fristad region formats <code>` (`fristad region formats list` menunjukkan kod-kodnya). _Same as language_ kembali kepada format bahasa itu sendiri. Seperti pertukaran bahasa, ia sampai kepada aplikasi yang anda buka selepas itu.

Fristad didatangkan dalam dua edisi. Edisi China mempunyai cermin China Fristad, dan aplikasi yang berfungsi di tanah besar China sebagai ganti aplikasi yang disekat, bersama kekunci pintas mereka; edisi global ialah segala-galanya yang lain. Pemasang memilih edisi China berdasarkan zon masa tanah besar China. Untuk bertukar, pilih _China_ atau _Global_ di bawah _Setup > Region > Edition_, atau jalankan `fristad region set cn` atau `fristad region set global`. Ia menambahkan aplikasi dan kekunci pintas edisi itu serta mengemas kini sistem daripada cerminnya serta-merta; alat pembangun seperti npm, pip dan Go menyusul selepas anda memulakan semula seterusnya.

### Bantuan jika anda tersangkut

Jika anda tersangkut, anda biasanya boleh menemui seseorang yang sudi membantu dalam saluran _#fristad-help_ di [Discord komuniti](https://github.com/HuntedRaven7/Fristad/discussions).
