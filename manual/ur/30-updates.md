# اپ ڈیٹس

Fristad مینیو (`Super + Space`) میں _Update > Fristad_ کے ذریعے Fristad اور آپ کے پیکیجز کو اپ ڈیٹ رکھا جاتا ہے۔


جب نئی ریلیزز آتی ہیں، تو آپ کی گھڑی کے دائیں جانب ایک دائرے والے تیر کا آئیکن ظاہر ہوگا۔ اس پر کلک کریں اور اپ ڈیٹ کا عمل شروع ہو جائے گا۔

![update-available](images/update-available.webp)

### چار چینلز


لیکن اگر آپ ان ممکنہ مسائل کو تلاش کرنے میں مدد کرنا چاہتے ہیں، تو آپ edge چینل پر چل سکتے ہیں۔ اس سے آپ کے Fristad پیکیجز تازہ ترین development builds کو فالو کرتے رہیں گے، اور آپ تازہ ترین Arch پیکیجز جیسے ہی دستیاب ہوں انہیں اپ ڈیٹ کر سکیں گے۔ آپ کو یہ صرف اسی صورت میں کرنا چاہیے جب آپ Linux کے تجربہ کار ہوں، اور جانتے ہوں کہ مسائل والے سسٹم کو کیسے بحال کرنا ہے۔

کسی بھی نئی بڑی ریلیز سے پہلے، ہم RC چینل کا استعمال کرتے ہوئے حتمی جانچ کریں گے۔ اگر آپ حتمی پالش میں مدد کرنے میں دلچسپی رکھتے ہیں، تو Discord پر #fristad-release-candidates میں آ کر ہمارے ساتھ وقت گزاریں۔

آخر میں، dev چینل ہے، جو Fristad کو براہِ راست `~/fristad` میں موجود source code کے git checkout سے جوڑتا ہے، edge پیکیجز کے ساتھ ملا کر۔ آپ کو یہ چینل صرف اسی صورت میں استعمال کرنا چاہیے جب آپ تجربہ کار Linux صارف ہوں، براہِ راست Fristad پر کام کر رہے ہوں، اور خرابی برداشت کرنے کے لیے تیار ہوں۔

آپ Fristad مینیو سے _Update > Channel_ کا استعمال کرتے ہوئے چینلز کے درمیان سوئچ کر سکتے ہیں (یا terminal میں `fristad channel set <stable|rc|edge|dev>`، اور آپ کہاں ہیں یہ دیکھنے کے لیے `fristad channel current` کے ساتھ)۔

### کرنلز تبدیل کرنا

Fristad اپنا `linux-fristad` کرنل بوٹ کرتا ہے، لیکن آپ اس کے ساتھ دوسرے کرنل بھی انسٹال رکھ سکتے ہیں، جیسے stock Arch `linux` کرنل یا کوئی تجرباتی build جسے آپ آزما رہے ہوں۔ جب ایک سے زیادہ ہوں، تو Fristad مینیو میں _Update > Kernel_ انہیں فہرست میں دکھاتا ہے اور جو بطورِ default بوٹ ہوتا ہے اس کے ساتھ ایک check کا نشان ہوتا ہے۔ کوئی دوسرا منتخب کریں، ایک بار اپنا password درج کریں، اور یہ اگلی restart کے بعد بوٹ ہو جائے گا۔ دوسرے کرنلز boot مینیو میں رہتے ہیں، اس لیے اگر نیا default آپ کو پریشانی دے تو آپ پھر بھی ہاتھ سے ایک منتخب کر سکتے ہیں۔ Terminal میں، موجودہ default دیکھنے کے لیے `fristad kernel`، جو انسٹال ہے اس کے لیے `fristad kernel list`، اور سوئچ کرنے کے لیے `fristad kernel set <kernel>` ہے۔

### Firmware اپ ڈیٹس

صرف آپ کے پیکیجز ہی پرانے نہیں ہوتے۔ بہت سے laptops اور peripherals BIOS، SSD، اور dock firmware Linux Vendor Firmware Service کے ذریعے بھیجتے ہیں، اور Fristad مینیو میں _Update > Firmware_ آپ کے hardware کے لیے جو بھی انتظار میں ہے وہ fetch اور انسٹال کر دے گا۔ یہ پہلی بار چلانے پر `fwupd` انسٹال کرتا ہے۔ بہت سا firmware صرف reboot کے دوران ہی لکھا جا سکتا ہے، اس لیے اگر آپ سے reboot کے لیے کہا جائے تو حیران نہ ہوں۔

جب آپ کو خود BIOS میں کوئی setting تبدیل کرنے کی ضرورت ہو، تو system مینیو (`Super + Escape`) میں `Alt` دبائے رکھیں اور _Reboot_ بدل کر _Reboot to BIOS_ ہو جائے گا، جو boot پر صحیح key پکڑے بغیر براہِ راست firmware setup میں restart کر دیتا ہے۔ Terminal سے، یہ `fristad system firmware` ہے۔

### براہِ راست pacman/yay اپ ڈیٹس کے بارے میں انتباہ

اگر آپ پہلے سے Arch سے واقف ہیں، تو آپ کا دل چاہ سکتا ہے کہ بس خود `pacman -Syu` یا `yay -Syu` چلا دیں، لیکن اگر آپ ایسا کرتے ہیں، تو آپ وہ snapshot، migrations، اور configuration اپ ڈیٹس چھوڑ دیں گے جو Fristad نئے پیکیجز کے ساتھ مل کر چلاتا ہے۔ اسی لیے Fristad درحقیقت براہِ راست system upgrade کو روک دے گا اور اس کے بجائے آپ کو `fristad update` کی طرف بھیج دے گا۔ (اگر آپ واقعی جانتے ہیں کہ آپ کیا کر رہے ہیں، تو guard آپ کو بتائے گا کہ اسے ایک ہی transaction کے لیے کیسے bypass کرنا ہے۔)

### خراب اپ ڈیٹس کو واپس پلٹنا

اگر اپ ڈیٹ کرنے کے بعد آپ کو کبھی کوئی مسئلہ پیش آئے، تو آپ اپنے سسٹم کو اپ ڈیٹ سے پہلے لیے گئے snapshot پر واپس لے جا سکتے ہیں۔ بس restart کریں اور boot loading مینیو میں اپ ڈیٹ شروع کرنے سے پہلے والا snapshot منتخب کریں۔

![bootloader](images/bootloader.webp)

اگر کسی طرح آپ کی configuration files خراب ہو گئی ہوں، تو آپ terminal میں `fristad reinstall` کا استعمال کرتے ہوئے Fristad reinstall بھی انجام دے سکتے ہیں۔ یہ تمام default Fristad پیکیجز دوبارہ انسٹال کر دے گا، آپ کو stable پر رکھ دے گا (Apple Silicon پر edge) اور جو پیکیجز بہت نئے ہیں انہیں downgrade کر دے گا، اور تمام configuration files کو reset کر دے گا۔ نوٹ کریں کہ ایسا کرنے سے Fristad defaults میں آپ کی تمام user config تبدیلیاں overwrite ہو جائیں گی!
