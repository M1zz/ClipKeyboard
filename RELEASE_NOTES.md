# 릴리즈 노트

App Store 의 "이 버전의 새로운 기능" 에 그대로 올라가는 글이다.
DeployBar 가 배포할 때 이 파일의 `## <버전>` 절을 읽어 간다.

쓰는 법은 `CLAUDE.md` 의 "릴리즈 노트 작성 규칙" 을 따른다.
한 줄에 한 문장, 3~5줄, 글머리표와 이모지는 쓰지 않는다.
버전별 긴 기록과 심사 메모는 `docs/release-notes/` 에 있다.

**절 제목에 언어 이름을 적는다.** DeployBar 가 제목을 보고 언어를 가른다.
한국어 이름·영어 이름·현지 이름·로케일 코드를 다 알아본다. 제목이 언어를 말하지 않으면
본문 글자로 판별하는데 그때는 한글·가나·라틴만 갈리므로 중국어·러시아어가 조용히 버려진다.
`deploy.env` 의 `LOCALES` 에 없는 언어는 대조 대상이 아니니, 언어를 늘리면 거기에도 넣는다.

**확인**: `DeployBar --reponotes 클립키보드 5.0.8` 로 무엇을 읽어 가는지 미리 볼 수 있다.

## 2026.53.2

### 앱스토어 (한국어)

Pro는 티켓 사진에서 날짜와 좌석을 채워요
알림을 켜면 하루 전과 그날 아침에 알려요
찍어 둔 사진을 골라 단축어를 만들어요
사진에서 고른 글에 이름도 지어 드려요

### App Store (en-US)

Pro fills in date and seat from tickets
Reminders a day before and that morning
Pick a saved photo to make a snippet
Text picked from a photo gets a name

### App Store (en-GB)

Pro fills in date and seat from tickets
Reminders a day before and that morning
Pick a saved photo to make a snippet
Text picked from a photo gets a name

### App Store (zh-Hans)

Pro 可从票的照片中填入日期和座位
开启通知后，前一天和当天早上会提醒
可从相册选照片来新建短语
从照片中选取的文字会自动取名

### App Store (zh-Hant)

Pro 可從票的照片中填入日期和座位
開啟通知後，前一天和當天早上會提醒
可從相簿選照片來新增短語
從照片中選取的文字會自動命名

### App Store (Russian)

Pro берёт дату и место с фото билета
Напомним за день и утром того же дня
Создавайте фразы из готовых фото
Тексту с фото сразу подбирается название

### App Store (ja)

Proはチケットの写真から日付と座席を入力
通知をオンにすると前日と当日の朝にお知らせ
保存済みの写真を選んで定型文を作れます
写真から選んだ文字に名前も付きます

### App Store (es-MX)

Pro toma fecha y asiento de tu boleto
Te avisamos un día antes y esa mañana
Crea frases con fotos que ya tienes
El texto de la foto ya trae un título

### App Store (de-DE)

Pro liest Datum und Platz vom Ticketfoto
Erinnerung am Vortag und am Morgen
Textbausteine aus vorhandenen Fotos
Text aus Fotos bekommt einen Namen

### App Store (Thai)

Pro เติมวันที่และที่นั่งจากรูปตั๋วให้
เตือนก่อนหนึ่งวันและเช้าวันงาน
เลือกรูปที่มีอยู่มาสร้างข้อความด่วนได้
ข้อความที่เลือกจากรูปมีชื่อให้เลย

### App Store (Vietnamese)

Pro điền ngày và số ghế từ ảnh chụp vé
Nhắc trước một ngày và sáng hôm đó
Chọn ảnh có sẵn để tạo cụm từ
Chữ chọn từ ảnh được đặt tên sẵn

### App Store (fr-FR)

Pro lit date et place sur vos billets
Rappel la veille et le matin même
Créez à partir de vos photos existantes
Le texte choisi sur la photo a un titre

### App Store (Italian)

Pro legge data e posto dal biglietto
Promemoria il giorno prima e al mattino
Crea frasi dalle foto che hai già
Il testo preso dalla foto ha un nome

### App Store (pt-BR)

O Pro lê data e assento do ingresso
Lembrete na véspera e na manhã do dia
Crie frases com fotos que você já tem
O texto escolhido na foto já ganha nome

### App Store (Czech)

Pro vyplní datum i místo z fotky lístku
Připomenutí den předem a ráno v ten den
Vytvořte frázi z uložené fotky
Text vybraný z fotky dostane i název

### App Store (Danish)

Pro finder dato og plads på billetten
Påmindelse dagen før og samme morgen
Lav fraser ud fra fotos, du allerede har
Tekst valgt i et foto får et navn

### App Store (Greek)

Το Pro βρίσκει ημερομηνία και θέση
Υπενθύμιση μια μέρα πριν και το πρωί
Φτιάξτε φράσεις από έτοιμες φωτογραφίες
Το κείμενο της φωτογραφίας παίρνει όνομα

### App Store (Finnish)

Pro poimii lipun kuvasta ajan ja paikan
Muistutus päivää ennen ja samana aamuna
Luo fraaseja tallennetuista kuvista
Kuvasta valittu teksti saa nimen

### App Store (Indonesian)

Pro mengisi tanggal dan kursi dari tiket
Pengingat sehari sebelumnya dan pagi itu
Buat frasa dari foto yang sudah ada
Teks dari foto langsung diberi nama

### App Store (Norwegian Bokmål)

Pro finner dato og sete på billetten
Påminnelse dagen før og samme morgen
Lag fraser fra bilder du allerede har
Tekst valgt i et bilde får et navn

### App Store (Dutch)

Pro haalt datum en stoel van je ticket
Herinnering de dag ervoor en die ochtend
Maak fragmenten van bestaande foto's
Tekst uit een foto krijgt een naam

### App Store (Polish)

Pro odczyta datę i miejsce z biletu
Przypomnienie dzień wcześniej i rano
Twórz frazy ze zdjęć, które już masz
Tekst wybrany ze zdjęcia dostaje nazwę

### App Store (Swedish)

Pro hittar datum och plats på biljetten
Påminnelse dagen före och samma morgon
Skapa fraser från foton du redan har
Text som väljs i ett foto får ett namn

### App Store (Turkish)

Pro biletten tarihi ve koltuğu doldurur
Bir gün önce ve o sabah hatırlatır
Kayıtlı fotoğraflardan ifade oluşturun
Fotoğraftan seçilen metne ad da verilir

### App Store (Arabic)

يملأ Pro التاريخ والمقعد من صورة التذكرة
تذكير قبل يوم وفي صباح اليوم نفسه
أنشئ عبارة من صورة محفوظة لديك
النص المختار من الصورة يحصل على اسم

## 2026.53.1

### 앱스토어 (한국어)

키보드에서 실수로 스친 항목은 입력되지 않아요
잘못 넣은 글은 한 번에 되돌릴 수 있어요
Siri에게 더 편한 말로 부탁할 수 있어요
새로 설치해도 이미지를 바로 붙일 수 있어요
글 중간으로 커서를 옮겨 끼워 넣을 수 있어요

### App Store (en-US)

Brushing an item no longer inserts it
Undo a wrong insert in one tap
Ask Siri in more natural ways
Attach images after a fresh install
Move the cursor mid-text to insert words

### App Store (en-GB)

Brushing an item no longer inserts it
Undo a wrong insert in one tap
Ask Siri in more natural ways
Attach images after a fresh install
Move the cursor mid-text to insert words

### App Store (zh-Hans)

不小心划过的项目不会被输入
输错的内容可一键撤销
可以用更自然的说法让 Siri 帮忙
全新安装后也能添加图片了
可把光标移到文字中间插入内容

### App Store (zh-Hant)

不小心滑過的項目不會被輸入
輸錯的內容可一鍵還原
可以用更自然的說法請 Siri 幫忙
全新安裝後也能加入圖片了
可把游標移到文字中間插入內容

### App Store (Russian)

Случайно задетые элементы не вставляются
Отмена ошибочной вставки одним касанием
Просите Siri более естественными фразами
Фото снова можно прикреплять
Курсор можно ставить в середину текста

### App Store (ja)

かすっただけの項目は入力されません
間違えた入力はワンタップで取り消せます
Siriにもっと自然な言い方で頼めます
新規インストール後も画像を追加できます
文の途中にカーソルを移して入力できます

### App Store (es-MX)

Lo que rozas sin querer ya no se inserta
Deshaz una inserción errónea con un toque
Pídeselo a Siri con frases más naturales
Ya puedes adjuntar imágenes otra vez
Mueve el cursor a mitad del texto

### App Store (de-DE)

Versehentliches Streifen fügt nichts ein
Falsche Eingabe mit einem Tipp rückgängig
Bitte Siri mit natürlicheren Sätzen
Bilder lassen sich wieder anhängen
Cursor mitten im Text platzieren

### App Store (Thai)

รายการที่เผลอปัดโดนจะไม่ถูกป้อน
ยกเลิกข้อความที่ใส่ผิดได้ในแตะเดียว
สั่ง Siri ด้วยคำพูดที่เป็นธรรมชาติขึ้น
ติดตั้งใหม่แล้วก็แนบรูปภาพได้อีกครั้ง
ย้ายเคอร์เซอร์ไปกลางข้อความเพื่อแทรกได้

### App Store (Vietnamese)

Mục lỡ chạm lướt qua sẽ không được chèn
Hoàn tác nội dung chèn nhầm chỉ một chạm
Nhờ Siri bằng những câu nói tự nhiên hơn
Cài mới vẫn thêm được ảnh vào cụm từ
Đưa con trỏ vào giữa câu để chèn chữ

### App Store (fr-FR)

Un élément effleuré n'est plus inséré
Annulez une insertion erronée d'un geste
Parlez à Siri plus naturellement
Joignez à nouveau des images
Placez le curseur au milieu du texte

### App Store (Italian)

Sfiorare un elemento non lo inserisce più
Annulla un inserimento errato con un tocco
Chiedi a Siri con frasi più naturali
Puoi di nuovo allegare immagini
Sposta il cursore in mezzo al testo

### App Store (pt-BR)

Toques sem querer não inserem mais nada
Desfaça uma inserção errada com um toque
Peça à Siri com frases mais naturais
Anexe imagens de novo após reinstalar
Mova o cursor para o meio do texto

### App Store (Czech)

Omylem zavaděná položka se už nevloží
Chybné vložení vrátíte jedním klepnutím
Řekněte si Siri přirozenějšími větami
Obrázky lze znovu přikládat
Kurzor lze přesunout doprostřed textu

### App Store (Danish)

Et strejf over et element indsætter intet
Fortryd en forkert indsættelse med ét tryk
Spørg Siri med mere naturlige sætninger
Du kan igen vedhæfte billeder
Flyt markøren ind midt i teksten

### App Store (Greek)

Ό,τι αγγίξετε κατά λάθος δεν εισάγεται
Αναίρεση λάθος εισαγωγής με ένα άγγιγμα
Μιλήστε στο Siri με πιο φυσικές φράσεις
Μπορείτε ξανά να επισυνάπτετε εικόνες
Μετακινήστε τον κέρσορα μέσα στο κείμενο

### App Store (Finnish)

Hipaistu kohde ei enää lisäänny
Kumoa väärä lisäys yhdellä napautuksella
Pyydä Siriltä luontevammilla lauseilla
Kuvia voi taas liittää
Siirrä kohdistin keskelle tekstiä

### App Store (Indonesian)

Item tersenggol tidak lagi dimasukkan
Urungkan sisipan yang salah sekali ketuk
Minta ke Siri dengan kalimat lebih alami
Gambar bisa dilampirkan lagi
Pindahkan kursor ke tengah teks

### App Store (Norwegian Bokmål)

Et streif setter ikke lenger inn noe
Angre feil innsetting med ett trykk
Spør Siri med mer naturlige setninger
Du kan legge ved bilder igjen
Flytt markøren midt i teksten

### App Store (Dutch)

Licht aangeraakt wordt niet ingevoegd
Foute invoeging in één tik ongedaan
Vraag het Siri met natuurlijkere zinnen
Je kunt weer afbeeldingen toevoegen
Zet de cursor midden in de tekst

### App Store (Polish)

Przypadkowe muśnięcie nic już nie wstawia
Cofnij błędny wpis jednym stuknięciem
Poproś Siri bardziej naturalnymi słowami
Znów można dodawać obrazy
Kursor można ustawić w środku tekstu

### App Store (Swedish)

Ett snudd infogar inte längre något
Ångra en felaktig infogning med ett tryck
Be Siri med mer naturliga fraser
Bifoga bilder igen efter ny installation
Flytta markören mitt i texten

### App Store (Turkish)

Yanlışlıkla değilen öğe artık eklenmiyor
Yanlış eklemeyi tek dokunuşla geri alın
Siri'den daha doğal cümlelerle isteyin
Yeniden görsel eklenebiliyor
İmleci metnin ortasına taşıyabilirsiniz

### App Store (Arabic)

ما تلمسه بالخطأ لم يعد يُدرج
تراجع عن الإدخال الخاطئ بلمسة واحدة
اطلب من Siri بعبارات أكثر طبيعية
يمكنك إرفاق الصور مجددًا بعد تثبيت جديد
حرّك المؤشر إلى وسط النص للإضافة

## 2026.52.2

### 앱스토어 (한국어)

Pro라면 공유한 카드 사진에서 번호를 읽어요
기프티콘은 번호와 만료일까지 함께 담아요
만료되기 전에 미리 알려 드려요
기간이 지난 쿠폰은 지울지 물어봐요
키보드 높이가 낮아지던 문제를 고쳤어요

### App Store (en-US)

With Pro, share a card photo to read its number
Gift coupons save with their number and expiry
Get a reminder before a coupon expires
Expired coupons ask if you want to delete them
Fixed the keyboard getting shorter over time

### App Store (en-GB)

With Pro, share a card photo to read its number
Gift vouchers save with their number and expiry
Get a reminder before a voucher expires
Expired vouchers ask if you want to delete them
Fixed the keyboard getting shorter over time

### App Store (zh-Hans)

Pro 用户分享银行卡照片即可识别卡号
礼品券会连同券码和到期日一起保存
到期之前会提前提醒您
过期的券会询问是否删除
修复了键盘高度逐渐变矮的问题

### App Store (zh-Hant)

Pro 用戶分享卡片照片即可辨識卡號
禮券會連同號碼和到期日一起儲存
到期之前會提前提醒您
過期的禮券會詢問是否刪除
修正了鍵盤高度逐漸變矮的問題

### App Store (Russian)

В Pro номер карты читается прямо с фото
Купоны сохраняются с номером и сроком
Напомним до того, как купон истечёт
Спросим, удалить ли просроченный купон
Клавиатура больше не становится ниже

### App Store (ja)

Proならカードの写真を共有して番号を読み取れます
ギフト券は番号と期限をまとめて保存できます
期限が切れる前にお知らせします
期限切れのギフト券は削除するか確認します
キーボードがだんだん低くなる問題を直しました

### App Store (es-MX)

Con Pro, comparte la foto y lee el número
Los cupones se guardan con número y fecha
Te avisamos antes de que venza un cupón
Te preguntamos si borrar los cupones vencidos
El teclado ya no pierde altura con el uso

### App Store (de-DE)

Mit Pro die Kartennummer aus dem Foto lesen
Gutscheine mit Nummer und Ablaufdatum sichern
Erinnerung, bevor ein Gutschein abläuft
Abgelaufene Gutscheine auf Nachfrage löschen
Die Tastatur wird nicht mehr niedriger

### App Store (Thai)

Pro อ่านหมายเลขจากรูปบัตรที่แชร์ได้
บันทึกคูปองพร้อมหมายเลขและวันหมดอายุ
แจ้งเตือนก่อนคูปองหมดอายุ
คูปองหมดอายุแล้วจะถามว่าจะลบไหม
แก้ปัญหาแป้นพิมพ์เตี้ยลงเรื่อย ๆ

### App Store (Vietnamese)

Với Pro, chia sẻ ảnh thẻ để đọc số thẻ
Phiếu quà tặng lưu kèm mã và hạn dùng
Nhắc bạn trước khi phiếu hết hạn
Phiếu hết hạn sẽ hỏi bạn có muốn xóa không
Đã sửa lỗi bàn phím bị thấp dần

### App Store (fr-FR)

Avec Pro, lisez le numéro sur la photo de carte
Les bons cadeaux gardent leur code et leur date
Un rappel avant l’expiration de vos bons
L’app propose de supprimer les bons expirés
Le clavier ne perd plus de hauteur

### App Store (Italian)

Con Pro leggi il numero dalla foto della carta
I buoni si salvano con codice e scadenza
Un promemoria prima che il buono scada
Ti chiediamo se eliminare i buoni scaduti
La tastiera non si abbassa più con l’uso

### App Store (pt-BR)

Com o Pro, leia o número na foto do cartão
Cupons são salvos com número e validade
Avisamos antes de o cupom vencer
Perguntamos se quer apagar cupons vencidos
O teclado não fica mais baixo com o uso

### App Store (Czech)

S Pro přečtete číslo karty ze sdílené fotky
Poukazy se uloží s číslem i platností
Upozorníme vás, než poukaz vyprší
U prošlých poukazů se zeptáme na smazání
Klávesnice se už postupně nesnižuje

### App Store (Danish)

Med Pro læses kortnummeret fra et delt foto
Gavekort gemmes med nummer og udløbsdato
Få besked, før et gavekort udløber
Vi spørger, om udløbne gavekort skal slettes
Tastaturet bliver ikke længere lavere

### App Store (Greek)

Με το Pro διαβάζεται ο αριθμός από φωτογραφία
Τα κουπόνια κρατούν αριθμό και λήξη
Υπενθύμιση πριν λήξει ένα κουπόνι
Σας ρωτάμε αν θα διαγραφούν όσα έληξαν
Το πληκτρολόγιο δεν χαμηλώνει πια

### App Store (Finnish)

Pro lukee kortin numeron jaetusta kuvasta
Lahjakortit tallentuvat numeron ja päivän kera
Muistutus ennen kuin lahjakortti vanhenee
Kysymme, poistetaanko vanhentuneet kortit
Näppäimistö ei enää madallu käytössä

### App Store (Indonesian)

Dengan Pro, nomor terbaca dari foto kartu
Voucher disimpan dengan nomor dan masa berlaku
Pengingat sebelum voucher kedaluwarsa
Voucher kedaluwarsa akan ditanya untuk dihapus
Keyboard tidak lagi makin pendek

### App Store (Norwegian Bokmål)

Med Pro leses kortnummeret fra et delt bilde
Gavekort lagres med nummer og utløpsdato
Få beskjed før et gavekort utløper
Vi spør om utløpte gavekort skal slettes
Tastaturet blir ikke lenger lavere

### App Store (Dutch)

Met Pro lees je het nummer van een kaartfoto
Cadeaubonnen bewaar je met code en datum
Een herinnering voordat een bon verloopt
We vragen of verlopen bonnen weg mogen
Het toetsenbord wordt niet meer lager

### App Store (Polish)

W Pro odczytasz numer karty ze zdjęcia
Kupony zapisują się z numerem i terminem
Przypomnimy, zanim kupon straci ważność
Zapytamy, czy usunąć przeterminowane kupony
Klawiatura nie robi się już coraz niższa

### App Store (Swedish)

Med Pro läses kortnumret från ett delat foto
Presentkort sparas med nummer och utgångsdatum
Få en påminnelse innan ett presentkort går ut
Vi frågar om utgångna presentkort ska raderas
Tangentbordet blir inte längre lägre

### App Store (Turkish)

Pro ile kart fotoğrafından numarayı okuyun
Hediye kuponları kod ve son tarihle kaydedilir
Kuponun süresi dolmadan hatırlatırız
Süresi dolan kuponu silelim mi diye sorarız
Klavyenin giderek alçalması düzeltildi

### App Store (Arabic)

مع Pro يُقرأ رقم البطاقة من صورتها
تُحفظ القسائم مع رقمها وتاريخ انتهائها
نذكّرك قبل انتهاء صلاحية القسيمة
نسألك عن حذف القسائم المنتهية
أصلحنا تناقص ارتفاع لوحة المفاتيح

## 2026.52.1

### 앱스토어 (한국어)

스페이스를 누른 채 밀면 커서가 움직여요
키보드에서 고른 글을 바로 단축어로 담아요
다음에 넣을 단축어를 먼저 보여 드려요
사진 속 글자로 단축어를 만들 수 있어요
카드번호 같은 중요한 값은 잠가서 보관해요

### App Store (en-US)

Hold the space bar and slide to move the cursor
Save selected text as a snippet from the keyboard
The snippet you need next now shows up first
Make a snippet from text in a photo
Sensitive values like card numbers stay locked

### App Store (en-GB)

Hold the space bar and slide to move the cursor
Save selected text as a snippet from the keyboard
The snippet you need next now shows up first
Make a snippet from text in a photo
Sensitive values like card numbers stay locked

### App Store (zh-Hans)

按住空格键滑动就能移动光标
在键盘里直接把选中的文字存为短语
下一个要用的短语会先显示出来
可以用照片里的文字创建短语
银行卡号等重要内容会加锁保存

### App Store (zh-Hant)

按住空白鍵滑動就能移動游標
在鍵盤裡直接把選取的文字存成片語
下一個要用的片語會先顯示出來
可以用照片裡的文字建立片語
卡號等重要內容會上鎖保存

### App Store (Russian)

Удерживайте пробел и ведите пальцем, курсор сдвинется
Сохраняйте выделенный текст прямо с клавиатуры
Следующая нужная заготовка появляется первой
Создавайте заготовки из текста на фото
Важные данные, например номера карт, под замком

### App Store (ja)

空白キーを長押しして動かすとカーソルが動きます
キーボードで選んだ文をそのまま保存できます
次に使いそうな定型文を先に出します
写真の文字から定型文を作れます
カード番号などの大事な値は鍵をかけて保管します

### App Store (es-MX)

Mantén la barra espaciadora y desliza el cursor
Guarda el texto elegido desde el teclado
El fragmento que necesitas después sale primero
Crea fragmentos con el texto de una foto
Los datos sensibles, como tarjetas, van bloqueados

### App Store (de-DE)

Leertaste halten und wischen bewegt den Cursor
Markierten Text direkt in der Tastatur speichern
Der nächste passende Baustein steht jetzt vorn
Erstelle Textbausteine aus Text in Fotos
Sensible Werte wie Kartennummern bleiben gesperrt

### App Store (Thai)

กดเว้นวรรคค้างแล้วเลื่อนเพื่อย้ายเคอร์เซอร์
บันทึกข้อความที่เลือกได้จากแป้นพิมพ์
ข้อความที่จะใช้ต่อไปจะแสดงก่อน
สร้างข้อความลัดจากตัวอักษรในรูป
ข้อมูลสำคัญเช่นเลขบัตรจะถูกล็อกไว้

### App Store (Vietnamese)

Giữ phím cách rồi trượt để di chuyển con trỏ
Lưu đoạn chữ đã chọn ngay từ bàn phím
Mẫu cần dùng tiếp theo hiện lên trước
Tạo mẫu từ chữ trong ảnh
Dữ liệu quan trọng như số thẻ được khóa lại

### App Store (fr-FR)

Maintenez la barre d'espace pour déplacer le curseur
Enregistrez le texte choisi depuis le clavier
L'extrait utile ensuite s'affiche en premier
Créez un extrait à partir du texte d'une photo
Les données sensibles, comme les cartes, sont verrouillées

### App Store (Italian)

Tieni premuto spazio e scorri per muovere il cursore
Salva il testo scelto direttamente dalla tastiera
Il prossimo frammento utile compare per primo
Crea frammenti dal testo di una foto
I dati sensibili, come le carte, restano bloccati

### App Store (pt-BR)

Segure o espaço e deslize para mover o cursor
Salve o texto escolhido direto no teclado
O próximo atalho útil aparece primeiro
Crie atalhos com o texto de uma foto
Dados sensíveis, como cartões, ficam bloqueados

### App Store (Czech)

Podržte mezerník a tahem posuňte kurzor
Vybraný text uložíte přímo z klávesnice
Další potřebný úryvek se ukáže jako první
Vytvořte úryvek z textu na fotce
Citlivé údaje, třeba čísla karet, jsou zamčené

### App Store (Danish)

Hold mellemrum og træk for at flytte markøren
Gem valgt tekst direkte fra tastaturet
Den næste tekstbid du skal bruge vises først
Lav tekstbidder af tekst i et foto
Følsomme data som kortnumre holdes låst

### App Store (Greek)

Κρατήστε το διάστημα και σύρετε για να πάει ο κέρσορας
Αποθηκεύστε επιλεγμένο κείμενο από το πληκτρολόγιο
Το επόμενο απόσπασμα εμφανίζεται πρώτο
Φτιάξτε απόσπασμα από κείμενο σε φωτογραφία
Ευαίσθητα στοιχεία, όπως κάρτες, μένουν κλειδωμένα

### App Store (Finnish)

Pidä välilyöntiä ja liu'uta kohdistinta
Tallenna valittu teksti suoraan näppäimistöltä
Seuraavaksi tarvittava teksti näkyy ensin
Luo tekstipätkä kuvan tekstistä
Arkaluontoiset tiedot, kuten korttinumerot, lukitaan

### App Store (Indonesian)

Tahan spasi lalu geser untuk memindahkan kursor
Simpan teks terpilih langsung dari papan ketik
Potongan teks berikutnya muncul lebih dulu
Buat potongan teks dari tulisan di foto
Data penting seperti nomor kartu tetap terkunci

### App Store (Norwegian Bokmål)

Hold mellomrom og dra for å flytte markøren
Lagre valgt tekst rett fra tastaturet
Neste tekstbit du trenger vises først
Lag tekstbiter av tekst i et bilde
Sensitive data som kortnumre holdes låst

### App Store (Dutch)

Houd de spatiebalk vast en schuif de cursor
Bewaar gekozen tekst direct vanuit het toetsenbord
Het volgende fragment dat je nodig hebt staat vooraan
Maak fragmenten van tekst in een foto
Gevoelige gegevens zoals kaartnummers blijven op slot

### App Store (Polish)

Przytrzymaj spację i przesuń, aby ruszyć kursorem
Zapisuj zaznaczony tekst prosto z klawiatury
Następny potrzebny fragment pojawia się pierwszy
Twórz fragmenty z tekstu na zdjęciu
Ważne dane, jak numery kart, są zablokowane

### App Store (Swedish)

Håll ned mellanslag och dra för att flytta markören
Spara markerad text direkt från tangentbordet
Nästa textsnutt du behöver visas först
Skapa textsnuttar av text i ett foto
Känsliga uppgifter som kortnummer hålls låsta

### App Store (Turkish)

Boşluk tuşunu basılı tutup kaydırarak imleci oynatın
Seçtiğiniz metni doğrudan klavyeden kaydedin
Sıradaki metin kısayolu önce görünür
Fotoğraftaki yazıdan metin kısayolu oluşturun
Kart numarası gibi önemli bilgiler kilitli kalır

### App Store (Arabic)

اضغط مطولًا على المسافة واسحب لتحريك المؤشر
احفظ النص المحدد مباشرة من لوحة المفاتيح
يظهر أولًا النص الذي ستحتاجه بعد ذلك
أنشئ نصًا محفوظًا من كلام داخل صورة
البيانات الحساسة مثل أرقام البطاقات تبقى مقفلة

## 2026.51.3

### 앱스토어 (한국어)

설정에서 친구에게 앱을 소개할 수 있어요
개발자가 만든 다른 앱을 설정에서 모두 볼 수 있어요
앱이 더 안정적으로 열려요

### App Store (en-US, en-US)

Share the app with a friend from Settings
See all of the developer's other apps in Settings
The app now opens more reliably

### App Store (en-GB)

Share the app with a friend from Settings
See all of the developer's other apps in Settings
The app now opens more reliably

### App Store (zh-Hans, zh-Hans)

可在设置中把这款 App 推荐给朋友
可在设置中查看开发者的全部其他 App
App 打开更稳定

### App Store (zh-Hant, zh-Hant)

可在設定中把這款 App 推薦給朋友
可在設定中查看開發者的所有其他 App
App 開啟更穩定

### App Store (Russian, ru)

В настройках можно рассказать о приложении другу
В настройках видны все другие приложения разработчика
Приложение открывается стабильнее

### App Store (ja, ja)

設定から友だちにアプリを紹介できます
開発者のほかのアプリを設定ですべて見られます
アプリがより安定して開きます

### App Store (es-MX, es-MX)

Recomienda la app a un amigo desde Configuración
Ve todas las otras apps del desarrollador en Configuración
La app ahora se abre con más estabilidad

### App Store (de-DE, de-DE)

Empfiehl die App in den Einstellungen weiter
Alle anderen Apps des Entwicklers in den Einstellungen
Die App startet jetzt zuverlässiger

### App Store (Thai, th)

แนะนำแอปให้เพื่อนได้จากการตั้งค่า
ดูแอปอื่นทั้งหมดของนักพัฒนาได้ในการตั้งค่า
แอปเปิดได้เสถียรขึ้น

### App Store (Vietnamese, vi)

Giới thiệu ứng dụng cho bạn bè từ Cài đặt
Xem mọi ứng dụng khác của nhà phát triển trong Cài đặt
Ứng dụng mở ổn định hơn

### App Store (fr-FR, fr-FR)

Recommandez l’app à un ami depuis les Réglages
Toutes les autres apps du développeur dans les Réglages
L’app s’ouvre de façon plus fiable

### App Store (Italian, it)

Consiglia l’app a un amico dalle Impostazioni
Tutte le altre app dello sviluppatore nelle Impostazioni
L’app ora si apre in modo più affidabile

### App Store (pt-BR, pt-BR)

Indique o app a um amigo pelos Ajustes
Veja todos os outros apps do desenvolvedor nos Ajustes
O app agora abre com mais estabilidade

### App Store (Czech, cs)

V Nastavení můžete aplikaci doporučit příteli
V Nastavení najdete všechny další aplikace vývojáře
Aplikace se nyní otevírá spolehlivěji

### App Store (Danish, da)

Anbefal appen til en ven fra Indstillinger
Se alle udviklerens andre apps i Indstillinger
Appen åbner nu mere stabilt

### App Store (Greek, el)

Προτείνετε την εφαρμογή σε φίλο από τις Ρυθμίσεις
Όλες οι άλλες εφαρμογές του δημιουργού στις Ρυθμίσεις
Η εφαρμογή ανοίγει πλέον πιο σταθερά

### App Store (Finnish, fi)

Suosittele sovellusta ystävälle Asetuksista
Näe kehittäjän kaikki muut sovellukset Asetuksissa
Sovellus avautuu nyt vakaammin

### App Store (Indonesian, id)

Rekomendasikan app ke teman dari Pengaturan
Lihat semua app lain dari pengembang di Pengaturan
App kini terbuka lebih stabil

### App Store (Norwegian, nb)

Anbefal appen til en venn fra Innstillinger
Se alle utviklerens andre apper i Innstillinger
Appen åpnes nå mer stabilt

### App Store (Dutch, nl)

Raad de app aan een vriend aan via Instellingen
Bekijk alle andere apps van de ontwikkelaar in Instellingen
De app opent nu betrouwbaarder

### App Store (Polish, pl)

Poleć aplikację znajomemu w Ustawieniach
Wszystkie inne aplikacje twórcy znajdziesz w Ustawieniach
Aplikacja otwiera się teraz stabilniej

### App Store (Swedish, sv)

Tipsa en vän om appen från Inställningar
Se utvecklarens alla andra appar i Inställningar
Appen öppnas nu stabilare

### App Store (Turkish, tr)

Uygulamayı Ayarlar’dan bir arkadaşınıza önerin
Geliştiricinin diğer tüm uygulamalarını Ayarlar’da görün
Uygulama artık daha kararlı açılıyor

### App Store (Arabic, ar)

يمكنك التوصية بالتطبيق لصديق من الإعدادات
شاهد جميع تطبيقات المطوّر الأخرى في الإعدادات
يفتح التطبيق الآن بثبات أكبر

## 2026.51.2

### 앱스토어 (한국어)

카드를 짧게 누르면 바로 복사돼요
텍스트 대치 문구가 여럿이면 키보드 위에서 골라요
되돌린 낱말은 다시 바뀌지 않아요
Plus와 Pro 구독을 선물할 수 있어요

### App Store (en-US, en-US)

A quick tap on a card now copies it right away
Pick from several text replacements above the keys
Words you undo stay the way you typed them
You can now gift Plus and Pro subscriptions

### App Store (en-GB)

A quick tap on a card now copies it straight away
Choose between text replacements above the keys
Words you undo stay as you typed them
You can now gift Plus and Pro subscriptions

### App Store (zh-Hans, zh-Hans)

轻点卡片即可立即复制
同一缩写有多个替换词时可在键盘上方选择
撤销过的词不会再次被替换
现在可以赠送 Plus 和 Pro 订阅

### App Store (zh-Hant, zh-Hant)

輕點卡片即可立即拷貝
同一縮寫有多個替代字詞時可在鍵盤上方選擇
已還原的字詞不會再被替換
現在可以贈送 Plus 與 Pro 訂閱

### App Store (Russian, ru)

Короткое нажатие на карточку сразу копирует её
Несколько вариантов замены текста можно выбрать над клавишами
Отменённая замена больше не повторяется
Теперь можно дарить подписки Plus и Pro

### App Store (ja, ja)

カードを軽くタップするだけですぐコピーできます
ユーザ辞書の候補が複数あるときはキーの上で選べます
取り消した単語は再び変換されません
Plus と Pro のサブスクリプションを贈れるようになりました

### App Store (es-MX, es-MX)

Toca una tarjeta y se copia al instante
Elige entre varios reemplazos de texto sobre el teclado
Las palabras que deshaces ya no se vuelven a cambiar
Ahora puedes regalar suscripciones Plus y Pro

### App Store (de-DE, de-DE)

Kurz auf eine Karte tippen kopiert sie sofort
Mehrere Textersetzungen über den Tasten auswählen
Rückgängig gemachte Wörter bleiben, wie du sie getippt hast
Plus und Pro Abos lassen sich jetzt verschenken

### App Store (Thai, th)

แตะการ์ดสั้นๆ ก็คัดลอกได้ทันที
เลือกคำแทนที่ได้จากแถบเหนือแป้นเมื่อมีหลายคำ
คำที่คุณย้อนกลับแล้วจะไม่ถูกแทนที่อีก
ตอนนี้ส่งสมาชิก Plus และ Pro เป็นของขวัญได้แล้ว

### App Store (Vietnamese, vi)

Chạm nhanh vào thẻ là sao chép ngay
Chọn giữa nhiều cụm thay thế văn bản ngay trên phím
Từ bạn đã hoàn tác sẽ không bị thay lại
Giờ bạn có thể tặng gói Plus và Pro

### App Store (fr-FR, fr-FR)

Un simple toucher sur une carte la copie aussitôt
Choisissez parmi plusieurs remplacements au-dessus des touches
Les mots annulés ne sont plus remplacés à nouveau
Vous pouvez désormais offrir un abonnement Plus ou Pro

### App Store (Italian, it)

Basta un tocco su una scheda per copiarla subito
Scegli tra più sostituzioni testo sopra i tasti
Le parole annullate non vengono più sostituite
Ora puoi regalare gli abbonamenti Plus e Pro

### App Store (pt-BR, pt-BR)

Um toque rápido no cartão já copia o texto
Escolha entre várias substituições de texto acima das teclas
Palavras desfeitas não são trocadas de novo
Agora você pode presentear assinaturas Plus e Pro

### App Store (Czech, cs)

Krátké klepnutí na kartu ji hned zkopíruje
Více nahrazení textu vyberete nad klávesami
Vrácená slova se už znovu nenahrazují
Předplatné Plus a Pro teď můžete darovat

### App Store (Danish, da)

Et kort tryk på et kort kopierer det med det samme
Vælg mellem flere teksterstatninger over tasterne
Ord, du fortryder, bliver ikke erstattet igen
Nu kan du give Plus og Pro i gave

### App Store (Greek, el)

Ένα σύντομο πάτημα σε κάρτα την αντιγράφει αμέσως
Επιλέξτε ανάμεσα σε πολλές αντικαταστάσεις πάνω από τα πλήκτρα
Οι λέξεις που αναιρείτε δεν αλλάζουν ξανά
Τώρα μπορείτε να χαρίσετε συνδρομή Plus και Pro

### App Store (Finnish, fi)

Lyhyt napautus kopioi kortin heti
Valitse useasta tekstikorvauksesta näppäinten yläpuolelta
Perutut sanat eivät enää vaihdu uudelleen
Voit nyt antaa Plus- ja Pro-tilauksen lahjaksi

### App Store (Indonesian, id)

Ketuk kartu sebentar untuk langsung menyalinnya
Pilih dari beberapa pengganti teks di atas tombol
Kata yang Anda batalkan tidak diganti lagi
Kini Anda bisa menghadiahkan langganan Plus dan Pro

### App Store (Norwegian, nb)

Et kort trykk på et kort kopierer det med en gang
Velg blant flere teksterstatninger over tastene
Ord du angrer, blir ikke byttet ut igjen
Nå kan du gi Plus og Pro i gave

### App Store (Dutch, nl)

Even op een kaart tikken kopieert hem meteen
Kies uit meerdere tekstvervangingen boven de toetsen
Woorden die je ongedaan maakt, worden niet opnieuw vervangen
Je kunt nu Plus en Pro cadeau doen

### App Store (Polish, pl)

Krótkie dotknięcie karty od razu ją kopiuje
Wybieraj spośród kilku zastąpień tekstu nad klawiszami
Cofnięte słowa nie są już ponownie zamieniane
Teraz możesz podarować subskrypcję Plus i Pro

### App Store (Swedish, sv)

Ett kort tryck på ett kort kopierar det direkt
Välj bland flera textersättningar ovanför tangenterna
Ord du ångrar ersätts inte igen
Nu kan du ge bort Plus och Pro i present

### App Store (Turkish, tr)

Karta kısaca dokunmak onu hemen kopyalar
Birden çok metin değiştirme arasında tuşların üstünden seçin
Geri aldığınız sözcükler yeniden değiştirilmez
Artık Plus ve Pro aboneliğini hediye edebilirsiniz

### App Store (Arabic, ar)

نقرة قصيرة على البطاقة تنسخها فورًا
اختر من بين عدة بدائل للنص فوق المفاتيح
الكلمات التي تتراجع عنها لا تُستبدل مرة أخرى
يمكنك الآن إهداء اشتراك Plus أو Pro

## 2026.51.1

### 앱스토어 (한국어)

다른 앱에서 복사한 글도 임시함에 바로 들어가요
영국 영어로 설정한 기기에서도 영어로 보여요
베타 테스터로 새 기능을 먼저 써 볼 수 있어요
안내 창을 더 보기 편하게 다듬었어요

### App Store (en-US, en-US)

Text you copy in other apps now lands in your inbox
Fixed the app showing Korean on UK English devices
Join the beta to try new features first
Cleaner, easier to read notices

### App Store (en-GB)

Text you copy in other apps now lands in your inbox
Fixed the app showing Korean on UK English devices
Join the beta to try new features first
Cleaner, easier to read notices

### App Store (zh-Hans, zh-Hans)

在其他应用中复制的文字也会直接进入收件箱
修复了英式英语设备上显示韩语的问题
加入测试版，抢先体验新功能
提示窗口更清晰易读

### App Store (zh-Hant, zh-Hant)

在其他 App 中複製的文字也會直接進入收件匣
修正了英式英文裝置上顯示韓文的問題
加入測試版，搶先體驗新功能
提示視窗更清楚易讀

### App Store (Russian, ru)

Текст, скопированный в других приложениях, теперь сразу попадает во входящие
Исправлено: на устройствах с британским английским приложение показывалось на корейском
Станьте бета-тестером и пробуйте новые функции первыми
Уведомления стали аккуратнее и удобнее

### App Store (ja, ja)

ほかのアプリでコピーしたテキストも受信箱に入るようになりました
イギリス英語の端末で韓国語が表示される問題を修正しました
ベータテスターになって新機能をいち早く試せます
お知らせの画面を見やすく整えました

### App Store (es-MX, es-MX)

El texto que copias en otras apps ahora llega a tu bandeja
Corregimos que la app apareciera en coreano en dispositivos con inglés británico
Únete a la beta y prueba primero las funciones nuevas
Avisos más limpios y fáciles de leer

### App Store (de-DE, de-DE)

Text, den du in anderen Apps kopierst, landet jetzt im Eingang
Behoben: Auf Geräten mit britischem Englisch erschien die App auf Koreanisch
Werde Betatester und probiere neue Funktionen zuerst aus
Übersichtlichere, leichter lesbare Hinweise

### App Store (Thai, th)

ข้อความที่คัดลอกจากแอปอื่นจะเข้ากล่องรับทันที
แก้ไขปัญหาแอปแสดงภาษาเกาหลีบนอุปกรณ์ที่ตั้งภาษาอังกฤษแบบอังกฤษ
เข้าร่วมเบต้าเพื่อลองฟีเจอร์ใหม่ก่อนใคร
ปรับหน้าต่างแจ้งเตือนให้อ่านง่ายขึ้น

### App Store (Vietnamese, vi)

Văn bản sao chép từ ứng dụng khác giờ vào thẳng hộp thư đến
Sửa lỗi ứng dụng hiện tiếng Hàn trên thiết bị dùng tiếng Anh Anh
Tham gia thử nghiệm beta để dùng tính năng mới trước
Thông báo gọn gàng, dễ đọc hơn

### App Store (fr-FR, fr-FR)

Le texte copié dans d'autres apps arrive maintenant dans votre boîte de réception
Correction de l'app affichée en coréen sur les appareils en anglais britannique
Rejoignez la bêta pour essayer les nouveautés en premier
Des notifications plus claires et plus lisibles

### App Store (Italian, it)

Il testo copiato in altre app ora arriva nella posta in arrivo
Risolto il problema dell'app in coreano sui dispositivi in inglese britannico
Partecipa alla beta e prova per primo le nuove funzioni
Avvisi più puliti e facili da leggere

### App Store (pt-BR, pt-BR)

O texto que você copia em outros apps agora vai para a caixa de entrada
Corrigimos o app aparecendo em coreano em aparelhos com inglês britânico
Entre no beta e teste os novos recursos primeiro
Avisos mais limpos e fáceis de ler

### App Store (Czech, cs)

Text zkopírovaný v jiných aplikacích teď přistane ve schránce
Opraveno zobrazení v korejštině na zařízeních s britskou angličtinou
Přidejte se k betě a vyzkoušejte novinky jako první
Přehlednější a čitelnější oznámení

### App Store (Danish, da)

Tekst, du kopierer i andre apps, lander nu i din indbakke
Rettet: appen blev vist på koreansk på enheder med britisk engelsk
Bliv betatester og prøv nye funktioner først
Pænere og lettere at læse beskeder

### App Store (Greek, el)

Το κείμενο που αντιγράφετε σε άλλες εφαρμογές πηγαίνει πλέον στα εισερχόμενα
Διορθώθηκε η εμφάνιση στα κορεατικά σε συσκευές με βρετανικά αγγλικά
Γίνετε δοκιμαστής beta και δοκιμάστε πρώτοι τις νέες λειτουργίες
Πιο καθαρές και ευανάγνωστες ειδοποιήσεις

### App Store (Finnish, fi)

Muissa apeissa kopioimasi teksti tulee nyt saapuneisiin
Korjattu: sovellus näkyi koreaksi brittienglantia käyttävissä laitteissa
Liity betaan ja kokeile uusia ominaisuuksia ensimmäisenä
Selkeämmät ja helppolukuisemmat ilmoitukset

### App Store (Indonesian, id)

Teks yang kamu salin di aplikasi lain kini langsung masuk ke kotak masuk
Memperbaiki aplikasi yang tampil dalam bahasa Korea di perangkat berbahasa Inggris Britania
Ikut beta untuk mencoba fitur baru lebih dulu
Pemberitahuan lebih rapi dan mudah dibaca

### App Store (Norwegian, nb)

Tekst du kopierer i andre apper havner nå i innboksen
Rettet: appen ble vist på koreansk på enheter med britisk engelsk
Bli betatester og prøv nye funksjoner først
Ryddigere og lettere å lese varsler

### App Store (Dutch, nl)

Tekst die je in andere apps kopieert, komt nu in je inbox
Opgelost: de app verscheen in het Koreaans op apparaten met Brits Engels
Doe mee aan de bèta en probeer nieuwe functies als eerste
Overzichtelijkere, beter leesbare meldingen

### App Store (Polish, pl)

Tekst skopiowany w innych aplikacjach trafia teraz do skrzynki
Naprawiono wyświetlanie po koreańsku na urządzeniach z brytyjskim angielskim
Dołącz do bety i testuj nowe funkcje jako pierwszy
Czytelniejsze i bardziej przejrzyste powiadomienia

### App Store (Swedish, sv)

Text du kopierar i andra appar hamnar nu i inkorgen
Åtgärdat: appen visades på koreanska på enheter med brittisk engelska
Bli betatestare och prova nya funktioner först
Snyggare och lättare att läsa meddelanden

### App Store (Turkish, tr)

Başka uygulamalarda kopyaladığınız metin artık gelen kutusuna düşüyor
İngiliz İngilizcesi kullanan cihazlarda uygulamanın Korece görünmesi düzeltildi
Beta testine katılın, yeni özellikleri ilk siz deneyin
Daha sade ve kolay okunan bildirimler

### App Store (Arabic, ar)

النص الذي تنسخه في تطبيقات أخرى يصل الآن إلى صندوق الوارد
إصلاح ظهور التطبيق بالكورية على الأجهزة المضبوطة على الإنجليزية البريطانية
انضم إلى النسخة التجريبية وجرّب الميزات الجديدة أولًا
إشعارات أوضح وأسهل في القراءة

## 2026.50.3

### 앱스토어 (한국어)

링크와 연락처를 QR 코드로 보여 줄 수 있어요
새 단축어를 만들 때 어떻게 보일지 미리 보여요
붙여넣은 글의 모양을 알아보고 이름을 채워 줘요
더 안정적이고 매끄럽게 다듬었어요

### App Store (en-US, en-US)

Show links and contacts as a QR code
Preview a snippet while you create it
Pasted text gets a fitting name for you
Smoother and more reliable overall

### App Store (en-GB)

Show links and contacts as a QR code
Preview a snippet while you create it
Pasted text gets a fitting name for you
Smoother and more reliable overall

### App Store (zh-Hans, zh-Hans)

链接和联系人可以用二维码展示
新建短语时，可以预览显示效果
自动识别粘贴的内容并填好名称
整体更稳定、更流畅

### App Store (zh-Hant, zh-Hant)

連結和聯絡人可以用 QR 碼顯示
新增短語時，可以預覽顯示效果
自動辨識貼上的內容並填好名稱
整體更穩定、更流暢

### App Store (Russian, ru)

Покажите ссылку или контакт QR-кодом
Предпросмотр фразы прямо при создании
Вставленный текст сам получает название
Работает стабильнее и плавнее

### App Store (ja, ja)

リンクや連絡先をQRコードで見せられます
定型文を作りながら見え方を確認できます
貼り付けた内容を見分けて名前を付けます
全体の安定性と動作を改善しました

### App Store (es-MX, es-MX)

Muestra enlaces y contactos en código QR
Vista previa de la frase al crearla
El texto pegado recibe nombre solo
Más estable y fluida en general

### App Store (de-DE, de-DE)

Links und Kontakte als QR-Code zeigen
Vorschau beim Anlegen eines Bausteins
Eingefügter Text erhält passenden Namen
Insgesamt stabiler und flüssiger

### App Store (Thai, th)

แสดงลิงก์และรายชื่อติดต่อเป็น QR ได้
ดูตัวอย่างข้อความด่วนได้ขณะสร้าง
ข้อความที่วางจะถูกจำแนกและตั้งชื่อให้
เสถียรและลื่นไหลยิ่งขึ้น

### App Store (Vietnamese, vi)

Hiển thị liên kết và liên hệ bằng mã QR
Xem trước cụm từ ngay khi đang tạo
Nội dung dán được nhận biết và đặt tên
Ổn định và mượt mà hơn

### App Store (fr-FR, fr-FR)

Affichez liens et contacts en code QR
Aperçu de la phrase pendant sa création
Le texte collé est reconnu et nommé
Plus stable et plus fluide

### App Store (Italian, it)

Mostra link e contatti con un codice QR
Anteprima della frase mentre la crei
Il testo incollato riceve subito un nome
Più stabile e fluida in generale

### App Store (pt-BR, pt-BR)

Mostre links e contatos com um QR code
Veja a prévia do snippet enquanto cria
O texto colado é reconhecido e nomeado
Mais estável e fluido no geral

### App Store (Czech, cs)

Odkazy a kontakty ukážete jako QR kód
Náhled fráze už při jejím vytváření
Vložený text se rozpozná a sám pojmenuje
Celkově stabilnější a plynulejší

### App Store (Danish, da)

Vis links og kontakter som en QR-kode
Se en forhåndsvisning, mens du opretter
Indsat tekst genkendes og får et navn
Mere stabil og flydende generelt

### App Store (Greek, el)

Δείξτε συνδέσμους και επαφές με QR
Προεπισκόπηση φράσης ενώ τη δημιουργείτε
Το επικολλημένο κείμενο παίρνει όνομα
Πιο σταθερή και ομαλή συνολικά

### App Store (Finnish, fi)

Näytä linkit ja yhteystiedot QR-koodina
Esikatsele fraasia jo luodessasi sitä
Liitetty teksti tunnistetaan ja nimetään
Entistä vakaampi ja sujuvampi

### App Store (Indonesian, id)

Tampilkan tautan dan kontak via kode QR
Lihat pratinjau frasa saat membuatnya
Teks tempelan dikenali dan diberi nama
Lebih stabil dan lancar

### App Store (Norwegian, nb)

Vis lenker og kontakter som en QR-kode
Se forhåndsvisning mens du lager frasen
Innlimt tekst gjenkjennes og får navn
Mer stabil og smidig generelt

### App Store (Dutch, nl)

Toon links en contacten als QR-code
Bekijk een voorbeeld tijdens het maken
Geplakte tekst wordt herkend en benoemd
Over het geheel stabieler en soepeler

### App Store (Polish, pl)

Pokaż linki i kontakty jako kod QR
Podgląd frazy już podczas jej tworzenia
Wklejony tekst sam dostaje nazwę
Stabilniej i płynniej w całej aplikacji

### App Store (Swedish, sv)

Visa länkar och kontakter som en QR-kod
Förhandsvisa frasen medan du skapar den
Inklistrad text känns igen och får namn
Stabilare och smidigare överlag

### App Store (Turkish, tr)

Bağlantı ve kişileri QR kodla gösterin
İfadeyi oluştururken önizlemesini görün
Yapıştırılan metin tanınır, adı konur
Genel olarak daha kararlı ve akıcı

### App Store (Arabic, ar)

اعرض الروابط وجهات الاتصال كرمز QR
عاين العبارة أثناء إنشائها
يتعرف على النص الملصق ويسميه تلقائيًا
أكثر ثباتًا وسلاسة بشكل عام

## 2026.50.2

### 앱스토어 (한국어)

여러 개를 가져올 때 훑어보고 고른 것만 담아요
업데이트하면 새로 좋아진 점을 바로 보여 드려요
더 안정적이고 매끄럽게 다듬었어요

### App Store (en-US, en-US)

Review bulk imports and keep only what you pick
See what's new right after each update
Smoother and more reliable overall

### App Store (en-GB)

Review bulk imports and keep only what you pick
See what's new right after each update
Smoother and more reliable overall

### App Store (zh-Hans, zh-Hans)

批量导入时，先浏览再只保留选中的
每次更新后，立即看到新的改进
整体更稳定、更流畅

### App Store (zh-Hant, zh-Hant)

批次匯入時，先瀏覽再只保留選取的
每次更新後，立刻看到新的改進
整體更穩定、更流暢

### App Store (Russian, ru)

При импорте оставляйте только нужное
После обновления сразу видно, что нового
Приложение стало стабильнее и плавнее

### App Store (ja, ja)

まとめて取り込むとき選んだものだけ残せます
アップデート後に新しくなった点をすぐ確認できます
全体の安定性と動きを改善しました

### App Store (es-MX, es-MX)

Revisa la importación y quédate con lo elegido
Descubre las novedades justo al actualizar
Más estable y fluida en general

### App Store (de-DE, de-DE)

Beim Import nur Ausgewähltes übernehmen
Neuerungen siehst du direkt nach dem Update
Insgesamt stabiler und flüssiger

### App Store (Thai, th)

นำเข้าหลายรายการ แล้วเก็บเฉพาะที่เลือก
ดูสิ่งใหม่ได้ทันทีหลังอัปเดต
ทำงานเสถียรและลื่นไหลขึ้น

### App Store (Vietnamese, vi)

Nhập nhiều mục, chỉ giữ những gì bạn chọn
Xem ngay điểm mới sau mỗi lần cập nhật
Ổn định và mượt mà hơn

### App Store (fr-FR, fr-FR)

Importez en lot et gardez seulement vos choix
Découvrez les nouveautés dès la mise à jour
Plus stable et plus fluide

### App Store (Italian, it)

Nell'importazione tieni solo ciò che scegli
Scopri le novità subito dopo l'aggiornamento
Più stabile e fluida in generale

### App Store (pt-BR, pt-BR)

Revise a importação e fique só com o escolhido
Veja as novidades logo depois de atualizar
Mais estável e fluido no geral

### App Store (Czech, cs)

Při hromadném importu ponechte jen vybrané
Novinky uvidíte hned po aktualizaci
Celkově stabilnější a plynulejší

### App Store (Danish, da)

Gennemse importen og behold kun det valgte
Se nyhederne lige efter opdateringen
Generelt mere stabil og smidig

### App Store (Greek, el)

Στην εισαγωγή κρατήστε μόνο όσα διαλέγετε
Δείτε τι νέο υπάρχει μόλις ενημερώσετε
Πιο σταθερή και ομαλή λειτουργία

### App Store (Finnish, fi)

Tuonnissa säilytät vain valitsemasi
Näet uudistukset heti päivityksen jälkeen
Vakaampi ja sujuvampi kokonaisuus

### App Store (Indonesian, id)

Tinjau impor massal, simpan yang dipilih saja
Lihat yang baru langsung setelah memperbarui
Lebih stabil dan lancar

### App Store (Norwegian, nb)

Se gjennom importen og behold det du velger
Se nyhetene rett etter oppdateringen
Mer stabil og jevnere i bruk

### App Store (Dutch, nl)

Bekijk de import en houd alleen je keuze
Zie direct na de update wat er nieuw is
Stabieler en soepeler in gebruik

### App Store (Polish, pl)

Przy imporcie zachowasz tylko wybrane
Nowości zobaczysz zaraz po aktualizacji
Stabilniejsze i płynniejsze działanie

### App Store (Swedish, sv)

Granska importen och behåll bara det du väljer
Se nyheterna direkt efter uppdateringen
Stabilare och smidigare överlag

### App Store (Turkish, tr)

Toplu içe aktarmada yalnızca seçtiklerinizi tutun
Güncellemeden hemen sonra yenilikleri görün
Daha kararlı ve akıcı çalışma

### App Store (Arabic, ar)

راجع الاستيراد واحتفظ بما تختاره فقط
اطّلع على الجديد فور التحديث
أداء أكثر استقرارًا وسلاسة

## 2026.50.1

### 앱스토어 (한국어)

복사한 글로 단축어를 만들면 이름을 지어 줘요
쿠폰 이미지의 만료일을 미리 알려 줘요
Siri에게 단축어 값을 물어볼 수 있어요
공유로 저장할 때 꺼지던 문제를 고쳤어요
맥에서 처음 켜면 쓰는 법을 함께 해 봐요

### App Store (en-US)

Name suggestions for text you copied
Reminders before coupon images expire
Ask Siri to read out a snippet
Fixed a crash when saving from Share
New first-run walkthrough on Mac

### App Store (en-GB)

Name suggestions for text you copied
Reminders before coupon images expire
Ask Siri to read out a snippet
Fixed a crash when saving from Share
New first-run walkthrough on Mac

### App Store (zh-Hans)

用复制的文字创建短语时会自动起名
提前提醒优惠券图片的到期日
可以让 Siri 告诉你短语的内容
修复了通过共享保存时闪退的问题
在 Mac 上首次打开时会带你上手

### App Store (zh-Hant)

用拷貝的文字建立短語時會自動命名
提前提醒優惠券圖片的到期日
可以請 Siri 告訴你短語的內容
修正透過分享儲存時閃退的問題
在 Mac 上首次開啟時會帶你上手

### App Store (Russian)

Имя фрагмента подбирается по тексту
Напомним до истечения купона на фото
Siri может зачитать ваш фрагмент
Сохранение через «Поделиться» без сбоев
На Mac при первом запуске есть обучение

### App Store (Japanese)

コピーした文から定型文を作ると名前を提案します
クーポン画像の期限が近づくとお知らせします
Siriに定型文の内容を聞けます
共有から保存するときに落ちる問題を修正しました
Macでは初回起動時に使い方を案内します

### App Store (es-MX)

Nombre sugerido al guardar texto copiado
Te avisamos antes de que venza un cupón
Pídele a Siri que lea un fragmento
Guardar desde Compartir ya no falla
Nueva guía de primeros pasos en Mac

### App Store (de-DE)

Namensvorschlag für kopierten Text
Erinnerung, bevor Gutscheine ablaufen
Siri liest dir ein Snippet vor
Absturz beim Sichern über Teilen behoben
Neue Einführung beim ersten Start am Mac

### App Store (Thai)

ตั้งชื่อให้เมื่อสร้างจากข้อความที่คัดลอก
เตือนก่อนคูปองในรูปภาพหมดอายุ
ให้ Siri บอกข้อความที่บันทึกไว้ได้
แก้ปัญหาแอปปิดเองเมื่อบันทึกจากการแชร์
บน Mac มีแนะนำวิธีใช้เมื่อเปิดครั้งแรก

### App Store (Vietnamese)

Gợi ý tên khi tạo từ văn bản đã sao chép
Nhắc trước khi phiếu giảm giá hết hạn
Nhờ Siri đọc nội dung đoạn văn đã lưu
Đã sửa lỗi thoát khi lưu từ Chia sẻ
Có hướng dẫn khi mở lần đầu trên Mac

### App Store (fr-FR)

Un nom est proposé pour le texte copié
Rappel avant l’expiration d’un coupon
Demandez à Siri de lire un snippet
Correction d’un plantage au partage
Nouveau guide de démarrage sur Mac

### App Store (Italian)

Nome suggerito per il testo copiato
Promemoria prima che scada un coupon
Chiedi a Siri di leggere uno snippet
Risolto un crash salvando da Condividi
Nuova guida al primo avvio su Mac

### App Store (pt-BR)

Nome sugerido para o texto copiado
Lembrete antes de um cupom vencer
Peça à Siri para ler um trecho
Salvar pelo Compartilhar não falha mais
Novo guia de primeiros passos no Mac

### App Store (Czech)

Návrh názvu pro zkopírovaný text
Připomínka před vypršením kupónu
Siri vám přečte uložený úryvek
Opraven pád při ukládání ze sdílení
Nový průvodce prvním spuštěním na Macu

### App Store (Danish)

Navneforslag til kopieret tekst
Påmindelse før en kupon udløber
Bed Siri om at læse et tekststykke op
Rettede et nedbrud ved lagring fra Del
Ny introduktion ved første start på Mac

### App Store (Greek)

Προτείνουμε όνομα για ό,τι αντιγράψατε
Υπενθύμιση πριν λήξει ένα κουπόνι
Το Siri σάς διαβάζει ένα απόσπασμα
Διόρθωση σφάλματος στην Κοινή χρήση
Νέος οδηγός πρώτης εκκίνησης σε Mac

### App Store (Finnish)

Nimiehdotus kopioidulle tekstille
Muistutus ennen kupongin vanhenemista
Pyydä Siriä lukemaan tallennettu teksti
Jaosta tallentaminen ei enää kaadu
Uusi aloitusopastus Macissa

### App Store (Indonesian)

Saran nama untuk teks yang disalin
Pengingat sebelum kupon kedaluwarsa
Minta Siri membacakan cuplikan
Perbaikan crash saat simpan dari Bagikan
Panduan baru saat pertama buka di Mac

### App Store (Norwegian)

Navneforslag for kopiert tekst
Påminnelse før en kupong utløper
Be Siri lese opp en tekstbit
Fikset en krasj ved lagring fra Del
Ny innføring ved første start på Mac

### App Store (Dutch)

Naamsuggestie voor gekopieerde tekst
Herinnering voordat een coupon verloopt
Vraag Siri een snippet voor te lezen
Crash bij bewaren via Deel verholpen
Nieuwe rondleiding bij de start op Mac

### App Store (Polish)

Propozycja nazwy dla skopiowanego tekstu
Przypomnienie przed wygaśnięciem kuponu
Poproś Siri o odczytanie wstawki
Zapis z Udostępnij już się nie zawiesza
Nowy samouczek na start na Macu

### App Store (Swedish)

Namnförslag för kopierad text
Påminnelse innan en kupong går ut
Be Siri läsa upp en textbit
Fixade en krasch vid sparande från Dela
Ny introduktion vid första start på Mac

### App Store (Turkish)

Kopyalanan metin için ad önerisi
Kupon süresi dolmadan önce hatırlatma
Siri’den kayıtlı metni okumasını isteyin
Paylaş’tan kaydederken çökme giderildi
Mac’te ilk açılışta yeni tanıtım

### App Store (Arabic)

اقتراح اسم عند الإنشاء من نص منسوخ
تذكير قبل انتهاء صلاحية القسيمة
اطلب من Siri قراءة مقتطف محفوظ
أصلحنا توقفًا عند الحفظ من المشاركة
جولة تعريفية جديدة عند أول تشغيل على Mac

## 2026.49.2

### 앱스토어 (한국어)

설정에서 켜면 자주 치는 말을 단축어로 권해요
내가 정한 낱말이 자판 위에 추천으로 떠요
자판 버튼을 숨기고 클립보드로만 쓸 수 있어요
친 말은 이 아이폰 밖으로 나가지 않아요

### App Store (en-US)

Turn it on to get snippet ideas from what you type
Add your own words to the suggestion bar
Hide the typing keys and use it as a clipboard
What you type never leaves your iPhone

### App Store (en-GB)

Turn it on to get snippet ideas from what you type
Add your own words to the suggestion bar
Hide the typing keys and use it as a clipboard
What you type never leaves your iPhone

### App Store (zh-Hans)

在设置中开启后，常打的话会被推荐为快捷短语
可自己添加词语，打字时显示在推荐栏
可隐藏打字按钮，只当剪贴板使用
你打的字不会离开这台 iPhone

### App Store (zh-Hant)

在設定中開啟後，常打的話會被推薦為快捷短語
可自行加入詞語，打字時顯示在建議列
可隱藏打字按鈕，只當剪貼簿使用
你打的字不會離開這台 iPhone

### App Store (Russian)

Включите, и частые фразы станут подсказками
Добавляйте свои слова в строку подсказок
Скройте клавиши и пользуйтесь только буфером
Набранный текст не покидает ваш iPhone

### App Store (Japanese)

設定でオンにすると、よく打つ言葉をスニペットに提案
自分で決めた単語がキーボードの候補に出ます
入力キーを隠してクリップボード専用にできます
入力した文字はこのiPhoneの外に出ません

### App Store (es-MX)

Actívalo y te sugerimos fragmentos de lo que escribes
Agrega tus propias palabras a la barra de sugerencias
Oculta las teclas y úsalo solo como portapapeles
Lo que escribes nunca sale de tu iPhone

### App Store (de-DE)

Einschalten und Textbausteine aus Getipptem erhalten
Eigene Wörter in der Vorschlagsleiste
Tasten ausblenden und nur als Zwischenablage nutzen
Was du tippst, verlässt dein iPhone nie

### App Store (Thai)

เปิดในการตั้งค่า แล้วคำที่พิมพ์บ่อยจะถูกแนะนำเป็นข้อความด่วน
เพิ่มคำของคุณเองให้ขึ้นในแถบคำแนะนำ
ซ่อนปุ่มพิมพ์และใช้เป็นคลิปบอร์ดอย่างเดียวได้
สิ่งที่คุณพิมพ์ไม่ออกไปนอก iPhone เครื่องนี้

### App Store (Vietnamese)

Bật lên để được gợi ý đoạn mẫu từ những gì bạn gõ
Thêm từ của riêng bạn vào thanh gợi ý
Ẩn phím gõ và chỉ dùng làm bảng nhớ tạm
Những gì bạn gõ không rời khỏi iPhone

### App Store (fr-FR)

Activez-le pour des extraits tirés de ce que vous tapez
Ajoutez vos propres mots à la barre de suggestions
Masquez les touches et gardez juste le presse-papiers
Ce que vous tapez ne quitte jamais votre iPhone

### App Store (Italian)

Attivalo per avere frammenti da ciò che scrivi
Aggiungi le tue parole alla barra dei suggerimenti
Nascondi i tasti e usalo solo come appunti
Ciò che scrivi non lascia mai il tuo iPhone

### App Store (pt-BR)

Ative para receber sugestões de atalhos do que você digita
Adicione suas próprias palavras à barra de sugestões
Oculte as teclas e use só como área de transferência
O que você digita nunca sai do seu iPhone

### App Store (Czech)

Po zapnutí navrhne zkratky z toho, co píšete
Přidejte vlastní slova do lišty návrhů
Skryjte klávesy a používejte jen schránku
Co napíšete, nikdy neopustí váš iPhone

### App Store (Danish)

Slå det til og få tekstbidder ud fra det, du skriver
Føj dine egne ord til forslagslinjen
Skjul tasterne og brug den kun som udklipsholder
Det, du skriver, forlader aldrig din iPhone

### App Store (Greek)

Ενεργοποιήστε το για προτάσεις από ό,τι πληκτρολογείτε
Προσθέστε δικές σας λέξεις στη γραμμή προτάσεων
Κρύψτε τα πλήκτρα και χρησιμοποιήστε μόνο το πρόχειρο
Ό,τι πληκτρολογείτε δεν φεύγει από το iPhone σας

### App Store (Finnish)

Ota käyttöön ja saat pikatekstejä kirjoittamastasi
Lisää omia sanoja ehdotuspalkkiin
Piilota näppäimet ja käytä vain leikepöytänä
Kirjoittamasi ei koskaan lähde iPhonestasi

### App Store (Indonesian)

Aktifkan untuk saran cuplikan dari yang Anda ketik
Tambahkan kata Anda sendiri ke bilah saran
Sembunyikan tombol ketik dan pakai sebagai papan klip saja
Yang Anda ketik tidak pernah keluar dari iPhone

### App Store (Norwegian)

Slå det på og få tekstbiter fra det du skriver
Legg til egne ord i forslagslinjen
Skjul tastene og bruk den bare som utklippstavle
Det du skriver, forlater aldri iPhonen din

### App Store (Dutch)

Zet het aan voor tekstfragmenten uit wat je typt
Voeg je eigen woorden toe aan de suggestiebalk
Verberg de toetsen en gebruik alleen het klembord
Wat je typt, verlaat je iPhone nooit

### App Store (Polish)

Włącz, by dostawać skróty z tego, co piszesz
Dodaj własne słowa do paska podpowiedzi
Ukryj klawisze i używaj tylko schowka
To, co piszesz, nigdy nie opuszcza iPhone'a

### App Store (Swedish)

Slå på för textsnuttar utifrån det du skriver
Lägg till egna ord i förslagsraden
Dölj tangenterna och använd bara urklipp
Det du skriver lämnar aldrig din iPhone

### App Store (Turkish)

Açtığınızda sık yazdıklarınız kısayol olarak önerilir
Öneri çubuğuna kendi kelimelerinizi ekleyin
Tuşları gizleyip yalnızca pano olarak kullanın
Yazdıklarınız iPhone'unuzdan asla çıkmaz

### App Store (Arabic)

فعّلها لتقترح عليك اختصارات مما تكتبه كثيرًا
أضف كلماتك الخاصة إلى شريط الاقتراحات
أخفِ أزرار الكتابة واستخدمه كحافظة فقط
ما تكتبه لا يغادر جهاز iPhone أبدًا

## 2026.49.1

### 앱스토어 (한국어)

겹치던 정보를 걷어내 화면이 더 깔끔해졌어요
검색 결과에 보안 단축어 내용이 보이지 않아요
Face ID가 안 맞으면 기기 암호로 열 수 있어요
의견을 남기는 창이 새로워졌어요

### App Store (en-US)

Cleaner screens with no repeated information
Secure snippets stay hidden in search results
Use your passcode when Face ID does not match
A fresh new window for sharing feedback

### App Store (en-GB)

Cleaner screens with no repeated information
Secure snippets stay hidden in search results
Use your passcode when Face ID does not match
A fresh new window for sharing feedback

### App Store (zh-Hans)

界面更简洁，不再重复显示信息
搜索结果中不再显示加密短语的内容
面容 ID 未通过时可改用设备密码
全新的意见反馈窗口

### App Store (zh-Hant)

畫面更簡潔，不再重複顯示資訊
搜尋結果中不再顯示加密短語的內容
Face ID 未通過時可改用裝置密碼
全新的意見回饋視窗

### App Store (Russian)

Экраны стали чище, без повторов
Защищённые фрагменты скрыты в поиске
Если Face ID не сработал, введите код-пароль
Новое окно для ваших отзывов

### App Store (Japanese)

重複していた情報を整理し画面がすっきりしました
検索結果にセキュリティ定型文の中身が出なくなりました
Face IDが合わないときはパスコードで開けます
ご意見を送る画面が新しくなりました

### App Store (es-MX)

Pantallas más limpias, sin información repetida
Los fragmentos seguros ya no se ven al buscar
Usa tu código si Face ID no te reconoce
Nueva ventana para enviar tus comentarios

### App Store (de-DE)

Aufgeräumtere Ansichten ohne Doppeltes
Geschützte Snippets bleiben in der Suche verborgen
Klappt Face ID nicht, hilft der Gerätecode
Neues Fenster für dein Feedback

### App Store (Thai)

หน้าจอสะอาดตาขึ้น ไม่มีข้อมูลซ้ำ
ข้อความปลอดภัยไม่แสดงในผลการค้นหาแล้ว
ถ้า Face ID ไม่ผ่าน ใช้รหัสเครื่องแทนได้
หน้าต่างส่งความคิดเห็นแบบใหม่

### App Store (Vietnamese)

Màn hình gọn hơn, không còn thông tin lặp lại
Đoạn văn bảo mật không còn hiện khi tìm kiếm
Dùng mật mã máy khi Face ID không khớp
Cửa sổ gửi góp ý hoàn toàn mới

### App Store (fr-FR)

Des écrans plus clairs, sans doublons
Les snippets sécurisés restent masqués en recherche
Utilisez votre code si Face ID échoue
Nouvelle fenêtre pour partager votre avis

### App Store (Italian)

Schermate più pulite, senza informazioni ripetute
Gli snippet protetti non compaiono nella ricerca
Usa il codice se Face ID non ti riconosce
Nuova finestra per inviare il tuo parere

### App Store (pt-BR)

Telas mais limpas, sem informações repetidas
Trechos seguros não aparecem mais na busca
Use o código do aparelho se o Face ID falhar
Nova janela para enviar sua opinião

### App Store (Czech)

Přehlednější obrazovky bez opakování
Zabezpečené úryvky se ve hledání nezobrazují
Když Face ID selže, použijte kód
Nové okno pro zpětnou vazbu

### App Store (Danish)

Mere overskuelige skærme uden gentagelser
Sikre tekststykker vises ikke i søgning
Brug din kode, hvis Face ID ikke virker
Nyt vindue til din feedback

### App Store (Greek)

Πιο καθαρές οθόνες χωρίς επαναλήψεις
Τα ασφαλή αποσπάσματα δεν φαίνονται στην αναζήτηση
Αν αποτύχει το Face ID, βάλτε τον κωδικό
Νέο παράθυρο για τα σχόλιά σας

### App Store (Finnish)

Selkeämmät näkymät ilman toistoa
Suojatut tekstit eivät näy haussa
Jos Face ID ei toimi, käytä pääsykoodia
Uusi ikkuna palautteen antamiseen

### App Store (Indonesian)

Layar lebih rapi tanpa info berulang
Cuplikan aman tak lagi tampil di pencarian
Pakai kode sandi jika Face ID gagal
Jendela baru untuk mengirim masukan

### App Store (Norwegian)

Ryddigere skjermer uten gjentakelser
Sikre tekstbiter vises ikke i søk
Bruk koden hvis Face ID ikke virker
Nytt vindu for tilbakemeldinger

### App Store (Dutch)

Overzichtelijkere schermen zonder herhaling
Beveiligde snippets blijven verborgen bij zoeken
Gebruik je toegangscode als Face ID faalt
Nieuw venster om je feedback te delen

### App Store (Polish)

Czytelniejsze ekrany bez powtórzeń
Bezpieczne wstawki nie pojawiają się w wynikach
Gdy Face ID zawiedzie, użyj kodu
Nowe okno do przesyłania opinii

### App Store (Swedish)

Renare skärmar utan upprepningar
Säkra textbitar syns inte i sökningen
Använd lösenkoden om Face ID inte fungerar
Nytt fönster för din feedback

### App Store (Turkish)

Tekrar eden bilgiler olmadan daha sade ekranlar
Güvenli metinler artık aramada görünmüyor
Face ID olmazsa cihaz parolasıyla açın
Görüş bildirmek için yeni pencere

### App Store (Arabic)

شاشات أوضح بلا معلومات مكررة
لم تعد المقتطفات الآمنة تظهر في البحث
استخدم رمز الجهاز إذا لم يتعرف Face ID عليك
نافذة جديدة لمشاركة رأيك

## 5.1.29

### 앱스토어 (한국어)

보낸 의견이 채택되면 감사 선물을 드려요
더 안정적으로 움직이도록 다듬었어요
자잘한 문제를 고쳤어요

### App Store (en-US)

Get a thank-you gift when we use your idea
Smoother and more reliable overall
Small fixes and improvements

### App Store (en-GB)

Get a thank-you gift when we use your idea
Smoother and more reliable overall
Small fixes and improvements

### App Store (zh-Hans)

你的建议被采纳后，会收到一份感谢礼物
整体运行更加稳定流畅
修复了一些小问题

### App Store (zh-Hant)

你的建議被採納後，會收到一份感謝禮物
整體運作更加穩定流暢
修正了一些小問題

### App Store (Russian)

Если мы примем ваш отзыв, вас ждёт подарок
Приложение работает стабильнее
Исправлены мелкие ошибки

### App Store (Japanese)

ご意見が採用されるとお礼のギフトが届きます
全体的に動作がより安定しました
細かな不具合を修正しました

### App Store (es-MX)

Si adoptamos tu idea, te enviamos un regalo
Funciona de forma más estable y fluida
Correcciones y pequeñas mejoras

### App Store (de-DE)

Danke-Geschenk für umgesetzte Vorschläge
Läuft jetzt stabiler und flüssiger
Kleine Fehler behoben

### App Store (Thai)

รับของขวัญเมื่อเรานำไอเดียของคุณไปใช้
ทำงานได้ลื่นไหลและเสถียรขึ้น
แก้ไขปัญหาเล็กน้อย

### App Store (Vietnamese)

Nhận quà khi góp ý của bạn được chọn
Hoạt động ổn định và mượt mà hơn
Sửa một số lỗi nhỏ

### App Store (fr-FR)

Un cadeau si nous retenons votre idée
Plus stable et plus fluide
Petites corrections et améliorations

### App Store (Italian)

Un regalo se scegliamo la tua idea
Più stabile e fluida
Piccole correzioni e migliorie

### App Store (pt-BR)

Ganhe um presente se usarmos sua ideia
Mais estável e fluido
Pequenas correções e melhorias

### App Store (Czech)

Za přijatý návrh dostanete dárek
Stabilnější a plynulejší chod
Drobné opravy a vylepšení

### App Store (Danish)

Få en gave, når vi bruger din idé
Kører mere stabilt og glat
Små rettelser og forbedringer

### App Store (Greek)

Ένα δώρο αν υιοθετήσουμε την ιδέα σας
Πιο σταθερή και ομαλή λειτουργία
Μικρές διορθώσεις και βελτιώσεις

### App Store (Finnish)

Saat lahjan, kun toteutamme ideasi
Toimii vakaammin ja sujuvammin
Pieniä korjauksia ja parannuksia

### App Store (Indonesian)

Dapatkan hadiah saat ide Anda kami pakai
Berjalan lebih stabil dan lancar
Perbaikan kecil dan peningkatan

### App Store (Norwegian)

Få en gave når vi bruker ideen din
Kjører mer stabilt og jevnt
Små rettelser og forbedringer

### App Store (Dutch)

Een cadeau als we jouw idee gebruiken
Werkt stabieler en soepeler
Kleine verbeteringen en reparaties

### App Store (Polish)

Prezent, gdy wykorzystamy Twój pomysł
Działa stabilniej i płynniej
Drobne poprawki i ulepszenia

### App Store (Swedish)

Få en gåva när vi använder din idé
Går stabilare och smidigare
Små rättningar och förbättringar

### App Store (Turkish)

Fikriniz kullanılırsa size bir hediye
Daha kararlı ve akıcı çalışıyor
Küçük düzeltmeler ve iyileştirmeler

### App Store (Arabic)

هدية شكر عندما نعتمد اقتراحك
أداء أكثر ثباتًا وسلاسة
إصلاحات وتحسينات صغيرة

## 5.1.28

### 앱스토어 (한국어, ko)

복사한 글과 만들다 만 단축어가 임시함 탭에 모여요
키보드에서도 만들다 만 단축어를 이어 쓸 수 있어요
자주 넣는 복사 글은 단축어로 저장하자고 알려 드려요
자판을 누르는 순간 진동과 소리가 더 또렷해요

### App Store (en-US, en-US)

Copies and unfinished phrases gather in To Sort
Finish unfinished phrases right from the keyboard
Text you paste often can be saved as a phrase
Keys now click and buzz the moment you touch

### App Store (en-GB, en-GB)

Copies and unfinished phrases gather in To Sort
Finish unfinished phrases right from the keyboard
Text you paste often can be saved as a phrase
Keys now click and buzz the moment you touch

### App Store (zh-Hans, zh-Hans)

复制的文字和未完成的短语都汇集在待整理
在键盘上也能继续写未完成的短语
常插入的复制文字会提示你保存为短语
按下按键的瞬间就有更清晰的振动和声音

### App Store (zh-Hant, zh-Hant)

複製的文字和未完成的短語都匯集在待整理
在鍵盤上也能繼續寫未完成的短語
常插入的複製文字會提示你儲存為短語
按下按鍵的瞬間就有更清晰的震動和聲音

### App Store (ru, ru)

Копии и черновики фраз собраны в К разбору
Черновик фразы можно дописать с клавиатуры
Частые вставки можно сохранить как фразу
Отклик клавиш звучит сразу при касании

### App Store (ja, ja)

コピーした文と作りかけのフレーズを仕分け待ちに
作りかけのフレーズをキーボードから続けて書けます
よく入れるコピーはフレーズ保存をおすすめします
キーに触れた瞬間、振動と音がくっきり返ります

### App Store (es-MX, es-MX)

Copias y frases a medias juntas en Por ordenar
Termina tus frases a medias desde el teclado
Lo que pegas seguido puede guardarse como frase
Las teclas responden al instante al tocarlas

### App Store (de-DE, de-DE)

Kopien und Entwürfe sammeln sich in Zu sortieren
Entwürfe direkt auf der Tastatur fertigschreiben
Oft Eingefügtes lässt sich als Phrase sichern
Tasten reagieren sofort mit Klick und Vibration

### App Store (th, th)

ข้อความที่คัดลอกและวลีที่ค้างไว้อยู่ในรอจัดการ
เขียนวลีที่ค้างไว้ต่อได้จากแป้นพิมพ์
ข้อความที่ใส่บ่อยจะชวนให้บันทึกเป็นวลี
แตะปุ่มแล้วสั่นและมีเสียงชัดขึ้นทันที

### App Store (vi, vi)

Văn bản đã chép và cụm từ dở nằm ở Cần sắp xếp
Viết tiếp cụm từ còn dở ngay trên bàn phím
Văn bản hay chèn sẽ được gợi ý lưu thành cụm từ
Phím rung và kêu rõ hơn ngay khi chạm

### App Store (fr-FR, fr-FR)

Copies et phrases inachevées réunies dans À trier
Terminez vos phrases inachevées au clavier
Un texte souvent collé peut devenir une phrase
Les touches répondent dès que vous les touchez

### App Store (it, it)

Copie e frasi incompiute raccolte in Da riordinare
Completa le frasi incompiute dalla tastiera
Il testo che incolli spesso diventa una frase
I tasti rispondono appena li tocchi

### App Store (pt-BR, pt-BR)

Cópias e frases inacabadas ficam em Para organizar
Termine frases inacabadas direto no teclado
Textos que você cola sempre viram frases
As teclas respondem assim que você toca

### App Store (cs, cs)

Kopie a rozepsané fráze najdete v K roztřídění
Rozepsanou frázi dopíšete i z klávesnice
Často vkládaný text lze uložit jako frázi
Klávesy odpoví hned při dotyku

### App Store (da, da)

Kopier og halvfærdige sætninger i Til sortering
Skriv halvfærdige sætninger færdige på tastaturet
Tekst du ofte indsætter kan gemmes som sætning
Tasterne svarer straks, når du rører dem

### App Store (el, el)

Αντίγραφα και πρόχειρα στο Προς ταξινόμηση
Συνεχίστε πρόχειρες φράσεις από το πληκτρολόγιο
Κείμενο που επικολλάτε συχνά γίνεται φράση
Τα πλήκτρα αποκρίνονται μόλις τα αγγίξετε

### App Store (fi, fi)

Kopiot ja keskeneräiset fraasit Lajiteltavissa
Viimeistele keskeneräiset fraasit näppäimistöllä
Usein liitetyn tekstin voi tallentaa fraasiksi
Näppäimet vastaavat heti kosketukseen

### App Store (id, id)

Salinan dan frasa setengah jadi ada di Perlu Dipilah
Lanjutkan frasa setengah jadi dari keyboard
Teks yang sering ditempel bisa disimpan jadi frasa
Tombol langsung bergetar dan berbunyi saat disentuh

### App Store (nb, nb)

Kopier og uferdige fraser samles i Til sortering
Skriv ferdig uferdige fraser fra tastaturet
Tekst du ofte limer inn kan lagres som frase
Tastene svarer med en gang du rører dem

### App Store (nl, nl)

Kopieën en halve zinnen staan in Te sorteren
Maak halve zinnen af vanaf het toetsenbord
Vaak geplakte tekst kun je als zin bewaren
Toetsen reageren meteen als je ze aanraakt

### App Store (pl, pl)

Kopie i szkice fraz trafiają do Do uporządkowania
Szkic frazy dokończysz z poziomu klawiatury
Często wklejany tekst zapiszesz jako frazę
Klawisze reagują od razu po dotknięciu

### App Store (sv, sv)

Kopior och halvfärdiga fraser samlas i Att sortera
Skriv klart halvfärdiga fraser från tangentbordet
Text du ofta klistrar in kan sparas som fras
Tangenterna svarar direkt när du rör dem

### App Store (tr, tr)

Kopyalar ve yarım ifadeler Ayıklanacaklar'da
Yarım ifadeleri klavyeden tamamlayabilirsiniz
Sık yapıştırdığınız metni ifade olarak kaydedin
Tuşlar dokunduğunuz anda yanıt veriyor

### App Store (ar, ar)

النسخ والعبارات غير المكتملة في للترتيب
أكمل العبارات غير المكتملة من لوحة المفاتيح
يمكنك حفظ النص الذي تلصقه كثيرًا كعبارة
تستجيب المفاتيح فور لمسها

## 5.1.27

### 앱스토어 (한국어, ko)

할인 기간에는 앱을 열 때 소식을 알려 드려요
처음 구독하면 할인된 값으로 시작할 수 있어요
원하지 않으면 3일 동안 보지 않을 수 있어요
단축어를 길게 눌러 언제든 순서를 바꿀 수 있어요

### App Store (en-US, en-US)

The app now tells you when a sale is on
New subscribers start at a lower price
You can hide the sale notice for 3 days
Long press a phrase to reorder your list

### App Store (en-GB, en-GB)

The app now tells you when a sale is on
New subscribers start at a lower price
You can hide the sale notice for 3 days
Long press a phrase to reorder your list

### App Store (zh-Hans, zh-Hans)

优惠期间打开应用时会通知你
首次订阅可以优惠价开始
也可以选择3天内不再显示
长按短语即可随时调整顺序

### App Store (zh-Hant, zh-Hant)

優惠期間開啟 App 時會通知你
首次訂閱可用優惠價開始
也可以選擇3天內不再顯示
長按短語即可隨時調整順序

### App Store (ru, ru)

Приложение сообщит о скидках при запуске
Новая подписка по сниженной цене
Уведомление можно скрыть на 3 дня
Удерживайте фразу, чтобы менять порядок

### App Store (ja, ja)

セール期間中はアプリを開くとお知らせします
初めての登録なら割引価格で始められます
お知らせは3日間非表示にできます
フレーズを長押しすればいつでも並べ替えできます

### App Store (es-MX, es-MX)

La app te avisa cuando hay ofertas
Tu primera suscripción tiene descuento
Puedes ocultar el aviso durante 3 días
Mantén presionada una frase para reordenar

### App Store (de-DE, de-DE)

Die App zeigt dir laufende Angebote
Neue Abos starten zum reduzierten Preis
Du kannst den Hinweis 3 Tage ausblenden
Halte eine Phrase gedrückt, um sie zu sortieren

### App Store (th, th)

ช่วงลดราคา เราจะแจ้งเมื่อคุณเปิดแอป
สมัครครั้งแรกเริ่มได้ในราคาพิเศษ
ซ่อนการแจ้งเตือนได้ 3 วัน
กดค้างที่วลีเพื่อจัดลำดับใหม่ได้ทุกเมื่อ

### App Store (vi, vi)

Khi có ưu đãi, ứng dụng sẽ báo cho bạn
Lần đăng ký đầu tiên có giá ưu đãi
Bạn có thể ẩn thông báo trong 3 ngày
Nhấn giữ một cụm từ để sắp xếp lại

### App Store (fr-FR, fr-FR)

L’app vous prévient pendant les promos
Premier abonnement à prix réduit
Vous pouvez masquer l’annonce 3 jours
Appui long sur une phrase pour la déplacer

### App Store (it, it)

L’app ti avvisa quando c’è un’offerta
Con il primo abbonamento parti scontato
Puoi nascondere l’avviso per 3 giorni
Tieni premuta una frase per riordinarle

### App Store (pt-BR, pt-BR)

O app avisa quando há promoção
A primeira assinatura tem desconto
Você pode ocultar o aviso por 3 dias
Toque e segure uma frase para reordenar

### App Store (cs, cs)

Během slev vám dáme vědět po otevření
Noví předplatitelé začnou se slevou
Oznámení můžete na 3 dny skrýt
Podržením fráze změníte jejich pořadí

### App Store (da, da)

Appen fortæller dig, når der er udsalg
Nye abonnenter starter til nedsat pris
Du kan skjule beskeden i 3 dage
Hold en sætning nede for at ændre rækkefølgen

### App Store (el, el)

Η εφαρμογή σας ενημερώνει για προσφορές
Οι νέοι συνδρομητές ξεκινούν με έκπτωση
Μπορείτε να την κρύψετε για 3 μέρες
Πατήστε παρατεταμένα μια φράση για αναδιάταξη

### App Store (fi, fi)

Alennuksista kerrotaan, kun avaat apin
Uudet tilaajat aloittavat alennushintaan
Ilmoituksen voi piilottaa 3 päiväksi
Järjestä fraaseja painamalla niitä pitkään

### App Store (id, id)

App memberi tahu saat ada diskon
Pelanggan baru mulai dengan harga diskon
Pemberitahuan bisa disembunyikan 3 hari
Tekan lama frasa untuk mengubah urutan

### App Store (nb, nb)

Appen sier fra når det er salg
Nye abonnenter starter til redusert pris
Du kan skjule meldingen i 3 dager
Hold inne en frase for å endre rekkefølgen

### App Store (nl, nl)

De app laat weten wanneer er korting is
Nieuwe abonnees beginnen met korting
Je kunt de melding 3 dagen verbergen
Houd een zin ingedrukt om de volgorde te wijzigen

### App Store (pl, pl)

Aplikacja powie Ci o promocjach
Nowi subskrybenci zaczną w niższej cenie
Powiadomienie możesz ukryć na 3 dni
Przytrzymaj frazę, aby zmienić kolejność

### App Store (sv, sv)

Appen berättar nu när det är rea
Nya prenumeranter börjar till lägre pris
Du kan dölja meddelandet i 3 dagar
Håll ned en fras för att ändra ordningen

### App Store (tr, tr)

Uygulama indirimleri size haber verir
Yeni aboneler indirimli başlayabilir
Bildirimi 3 gün gizleyebilirsiniz
Sırayı değiştirmek için ifadeye basılı tutun

### App Store (ar, ar)

نخبرك بالعروض عند فتح التطبيق
المشتركون الجدد يبدؤون بسعر مخفّض
يمكنك إخفاء التنبيه لمدة 3 أيام
اضغط مطولًا على عبارة لتغيير الترتيب

## 5.1.26

### 앱스토어 (한국어)

App Store 세일 소식에서 바로 요금제가 열려요
```
아랍어를 지원해요.
키보드에서 아랍어 자판으로 바로 칠 수 있어요.
오른쪽에서 왼쪽으로 쓰는 화면을 다듬었어요.
복사한 글 칩과 단축어 칩이 더 잘 구분돼요.
```

### 앱스토어 (아랍어)

عروض App Store تفتح الخطط مباشرة
```
التطبيق متوفر الآن باللغة العربية.
اكتب بالعربية مباشرةً من لوحة المفاتيح.
حسّنّا عرض الشاشات من اليمين إلى اليسار.
صار التمييز بين المنسوخ والعبارات أسهل.
```

## 5.1.25

### 앱스토어 (한국어)

```
앱을 열 때 동기화와 백업이 쉬던 문제를 고쳤어요.
목록 위 안내가 뜰 때 화면이 더 가벼워졌어요.
앱을 여는 과정이 더 안정적이에요.
```

### App Store (English)

```
Sync and backup no longer skip at start.
The list stays smooth when tips appear.
Opening the app is more reliable.
```

### App Store (en-GB)

```
Sync and backup no longer skip at start.
The list stays smooth when tips appear.
Opening the app is more reliable.
```

### 앱스토어 (중국어 간체)

```
修复了打开应用时同步和备份偶尔暂停的问题。
列表上方出现提示时，画面更流畅。
打开应用更稳定。
```

### 앱스토어 (중국어 번체)

```
修正了開啟 App 時同步和備份偶爾暫停的問題。
列表上方出現提示時，畫面更流暢。
開啟 App 更穩定。
```

### 앱스토어 (러시아어)

```
Синхронизация и копия не пропускаются.
Список плавный при появлении подсказок.
Приложение открывается надёжнее.
```

### App Store (Japanese, ja)

```
起動時に同期とバックアップが休む問題を直しました。
リストの上に案内が出ても画面が軽くなりました。
アプリがより安定して開きます。
```

### App Store (Spanish, es-MX)

```
Ya no se omite la sincronización.
La lista va fluida cuando salen avisos.
La app abre de forma más estable.
```

### App Store (German, de-DE)

```
Sync und Backup setzen nicht mehr aus.
Die Liste bleibt flüssig bei Hinweisen.
Die App startet zuverlässiger.
```

### App Store (Thai, th)

```
แก้การซิงค์และสำรองข้อมูลที่หยุดตอนเปิด
รายการลื่นขึ้นเมื่อมีคำแนะนำด้านบน
เปิดแอปได้เสถียรขึ้น
```

### App Store (Vietnamese, vi)

```
Sửa lỗi đồng bộ và sao lưu bị bỏ qua.
Danh sách mượt hơn khi có gợi ý ở trên.
Mở ứng dụng ổn định hơn.
```

### App Store (French, fr-FR)

```
Synchro et sauvegarde ne sautent plus.
La liste reste fluide avec les conseils.
L’app s’ouvre de façon plus fiable.
```

### App Store (Italian, it)

```
Sync e backup non saltano più all’avvio.
L’elenco resta fluido con i consigli.
L’app si apre in modo più affidabile.
```

### App Store (Portuguese, pt-BR)

```
Sincronização e backup não pulam mais.
A lista fica fluida quando surgem dicas.
O app abre de forma mais estável.
```

### App Store (Czech, cs)

```
Synchronizace a záloha se nevynechají.
Seznam je plynulý i s tipy nahoře.
Aplikace se otevírá spolehlivěji.
```

### App Store (Danish, da)

```
Synk og backup springes ikke over mere.
Listen er flydende, når der vises tips.
Appen åbner mere stabilt.
```

### App Store (Greek, el)

```
Ο συγχρονισμός δεν παραλείπεται πια.
Ομαλή λίστα όταν εμφανίζονται συμβουλές.
Η εφαρμογή ανοίγει πιο σταθερά.
```

### App Store (Finnish, fi)

```
Synkronointi ei enää jää väliin.
Luettelo on sulava, kun vinkkejä näkyy.
Sovellus avautuu vakaammin.
```

### App Store (Indonesian, id)

```
Sinkron dan cadangan tak lagi terlewat.
Daftar tetap lancar saat tips muncul.
Aplikasi terbuka lebih stabil.
```

### App Store (Norsk bokmål, nb)

```
Synkronisering og kopi hoppes ikke over.
Listen er jevn når tips vises øverst.
Appen åpnes mer stabilt.
```

### App Store (Dutch, nl)

```
Sync en back-up slaan niet meer over.
De lijst blijft soepel bij tips.
De app opent betrouwbaarder.
```

### App Store (Polish, pl)

```
Synchronizacja i kopia nie są pomijane.
Lista działa płynnie przy wskazówkach.
Aplikacja otwiera się stabilniej.
```

### App Store (Swedish, sv)

```
Synk och kopia hoppas inte över.
Listan är mjuk när tips visas högst upp.
Appen öppnas mer stabilt.
```

### App Store (Turkish, tr)

```
Eşzamanlama ve yedek artık atlanmıyor.
İpuçları çıkınca liste akıcı kalıyor.
Uygulama daha kararlı açılıyor.
```

## 5.1.24

### 앱스토어 (한국어)

```
복사한 글이 키보드 위에 떠 있고 X로 닫을 수 있어요.
자판 위 빈칸을 없애 키보드가 더 깔끔해졌어요.
중국어 자판으로 한자를 칠 수 있어요.
템플릿 단축어 테두리가 고른 키 색을 따라요.
```

### App Store (English)

```
Copied text stays above the keys. Tap X to hide it.
The empty bar above the keys is gone.
Type Chinese characters on the Chinese keyboards.
Template snippets now match your key color.
```

### App Store (en-GB)

```
Copied text stays above the keys. Tap X to hide it.
The empty bar above the keys is gone.
Type Chinese characters on the Chinese keyboards.
Template snippets now match your key colour.
```

### 앱스토어 (중국어 간체)

```
复制的文字会留在键盘上方，点 X 即可关闭。
去掉了按键上方的空白栏。
中文键盘现在可以输入汉字。
模板短语的边框会跟随所选按键颜色。
```

### 앱스토어 (중국어 번체)

```
複製的文字會留在鍵盤上方，點 X 即可關閉。
移除了按鍵上方的空白列。
中文鍵盤現在可以輸入漢字。
範本短語的邊框會跟隨所選按鍵顏色。
```

### 앱스토어 (러시아어)

```
Скопированный текст висит над клавишами, X скрывает.
Пустая полоса над клавишами исчезла.
На китайских раскладках можно вводить иероглифы.
Рамка шаблонов теперь в цвет клавиш.
```

### App Store (Japanese, ja)

```
コピーした文がキーの上に出て、Xで閉じられます。
キーの上の空いたすき間をなくしました。
中国語キーボードで漢字を入力できます。
テンプレート定型文の枠が選んだキーの色になります。
```

### App Store (Spanish, es-MX)

```
Lo copiado queda sobre el teclado; ciérralo con X.
Quitamos la barra vacía sobre las teclas.
Escribe caracteres chinos en los teclados chinos.
Las plantillas usan el color de tecla que elijas.
```

### App Store (German, de-DE)

```
Kopierter Text bleibt über den Tasten, X blendet aus.
Die leere Leiste über den Tasten ist weg.
Auf chinesischen Tastaturen Schriftzeichen tippen.
Vorlagen übernehmen deine Tastenfarbe.
```

### App Store (Thai, th)

```
ข้อความที่คัดลอกจะอยู่เหนือแป้น แตะ X เพื่อปิด
เอาแถบว่างเหนือแป้นพิมพ์ออกแล้ว
พิมพ์อักษรจีนบนแป้นพิมพ์ภาษาจีนได้แล้ว
กรอบข้อความด่วนแบบแม่แบบใช้สีปุ่มที่เลือก
```

### App Store (Vietnamese, vi)

```
Văn bản đã sao chép nằm trên bàn phím, chạm X để ẩn.
Đã bỏ thanh trống phía trên các phím.
Gõ được chữ Hán trên bàn phím tiếng Trung.
Viền mẫu cụm từ theo màu phím bạn chọn.
```

### App Store (French, fr-FR)

```
Le texte copié reste au-dessus des touches, X le masque.
La barre vide au-dessus des touches a disparu.
Saisissez des caractères chinois sur les claviers chinois.
Les modèles prennent la couleur de touche choisie.
```

### App Store (Italian, it)

```
Il testo copiato resta sopra i tasti, X lo chiude.
Via la barra vuota sopra i tasti.
Scrivi caratteri cinesi con le tastiere cinesi.
I modelli seguono il colore tasti scelto.
```

### App Store (Portuguese, pt-BR)

```
O texto copiado fica sobre as teclas; feche com X.
A barra vazia sobre as teclas sumiu.
Digite caracteres chineses nos teclados chineses.
Os modelos seguem a cor de tecla escolhida.
```

### App Store (Czech, cs)

```
Zkopírovaný text zůstane nad klávesami, X ho skryje.
Prázdný pruh nad klávesami zmizel.
Na čínských klávesnicích teď napíšete znaky.
Šablony mají barvu kláves, kterou zvolíte.
```

### App Store (Danish, da)

```
Kopieret tekst bliver over tasterne, X skjuler den.
Den tomme bjælke over tasterne er væk.
Skriv kinesiske tegn på de kinesiske tastaturer.
Skabeloner følger din valgte tastfarve.
```

### App Store (Greek, el)

```
Το κείμενο που αντιγράψατε μένει πάνω από τα πλήκτρα.
Η κενή γραμμή πάνω από τα πλήκτρα αφαιρέθηκε.
Γράψτε κινεζικούς χαρακτήρες στα κινεζικά πληκτρολόγια.
Τα πρότυπα παίρνουν το χρώμα πλήκτρων που διαλέγετε.
```

### App Store (Finnish, fi)

```
Kopioitu teksti pysyy näppäinten yllä, X piilottaa sen.
Tyhjä palkki näppäinten yltä on poistettu.
Kirjoita kiinan merkkejä kiinan näppäimistöillä.
Mallipohjat saavat valitsemasi näppäinvärin.
```

### App Store (Indonesian, id)

```
Teks salinan tetap di atas tombol, ketuk X untuk tutup.
Bilah kosong di atas tombol kini hilang.
Ketik aksara Tionghoa di papan ketik Mandarin.
Templat mengikuti warna tombol pilihanmu.
```

### App Store (Norsk bokmål, nb)

```
Kopiert tekst blir over tastene, X skjuler den.
Den tomme linjen over tastene er borte.
Skriv kinesiske tegn på de kinesiske tastaturene.
Maler følger tastefargen du velger.
```

### App Store (Dutch, nl)

```
Gekopieerde tekst blijft boven de toetsen, X verbergt.
De lege balk boven de toetsen is weg.
Typ Chinese tekens op de Chinese toetsenborden.
Sjablonen volgen je gekozen toetskleur.
```

### App Store (Polish, pl)

```
Skopiowany tekst zostaje nad klawiszami, X go ukrywa.
Zniknął pusty pasek nad klawiszami.
Pisz chińskie znaki na chińskich klawiaturach.
Szablony mają wybrany przez ciebie kolor klawiszy.
```

### App Store (Swedish, sv)

```
Kopierad text ligger kvar ovanför tangenterna, X döljer.
Den tomma raden ovanför tangenterna är borta.
Skriv kinesiska tecken på de kinesiska tangentborden.
Mallar följer tangentfärgen du väljer.
```

### App Store (Turkish, tr)

```
Kopyalanan metin tuşların üstünde kalır, X ile kapat.
Tuşların üstündeki boş şerit kaldırıldı.
Çince klavyelerde Çince karakter yazabilirsin.
Şablonlar seçtiğin tuş rengini alır.
```

## 5.1.23

### 앱스토어 (한국어)

```
방금 복사한 글이 키보드 위에 떠서 바로 넣어요.
길게 누르면 필요한 부분만 골라 넣어요.
단축어 내용 앞부분만 쳐도 바로 찾아 줘요.
다 쓴 줄을 편집 화면에서 되살릴 수 있어요.
```

### App Store (English)

```
Text you just copied shows above the keys.
Long-press it to paste only the part you need.
Type the start of a snippet to find it fast.
Bring back used lines from the edit screen.
```

### App Store (en-GB)

```
Text you just copied shows above the keys.
Long-press it to paste only the part you need.
Type the start of a snippet to find it fast.
Bring back used lines from the edit screen.
```

### 앱스토어 (중국어 간체)

```
刚复制的文字会出现在键盘上方。
长按即可只粘贴需要的部分。
输入短语内容的开头就能快速找到。
用过的行可在编辑页面恢复。
```

### 앱스토어 (중국어 번체)

```
剛複製的文字會出現在鍵盤上方。
長按即可只貼上需要的部分。
輸入短語內容的開頭就能快速找到。
用過的行可在編輯頁面恢復。
```

### 앱스토어 (러시아어)

```
Только что скопированный текст над клавишами.
Удерживайте, чтобы вставить только нужное.
Начните печатать фразу, и она найдется.
Использованные строки можно вернуть.
```

### App Store (Japanese, ja)

```
コピーしたばかりの文がキーの上に出ます。
長押しで必要な部分だけ選んで入力できます。
定型文の書き出しを打つだけで見つかります。
使い終えた行を編集画面で戻せます。
```

### App Store (Spanish, es-MX)

```
Lo que acabas de copiar aparece sobre el teclado.
Mantén presionado para pegar solo una parte.
Escribe el inicio de una frase para hallarla.
Recupera las líneas usadas al editar.
```

### App Store (German, de-DE)

```
Gerade Kopiertes erscheint über den Tasten.
Lange drücken, um nur einen Teil einzufügen.
Baustein finden, indem du den Anfang tippst.
Benutzte Zeilen beim Bearbeiten zurückholen.
```

### App Store (Thai, th)

```
ข้อความที่เพิ่งคัดลอกจะขึ้นเหนือแป้นพิมพ์
แตะค้างเพื่อวางเฉพาะส่วนที่ต้องการ
พิมพ์ต้นข้อความด่วนก็หาเจอทันที
กู้บรรทัดที่ใช้แล้วคืนได้ในหน้าแก้ไข
```

### App Store (Vietnamese, vi)

```
Văn bản vừa sao chép hiện ngay trên bàn phím.
Nhấn giữ để chỉ dán phần bạn cần.
Gõ phần đầu cụm từ là tìm thấy ngay.
Khôi phục dòng đã dùng trong màn hình sửa.
```

### App Store (French, fr-FR)

```
Le texte copié s'affiche au-dessus des touches.
Appui long pour n'en coller qu'une partie.
Tapez le début d'une phrase pour la trouver.
Récupérez les lignes utilisées en édition.
```

### App Store (Italian, it)

```
Il testo appena copiato appare sopra i tasti.
Tieni premuto per incollarne solo una parte.
Scrivi l'inizio di una frase per trovarla.
Recupera le righe usate durante la modifica.
```

### App Store (Portuguese, pt-BR)

```
O texto que você copiou aparece sobre as teclas.
Toque e segure para colar só uma parte.
Digite o início de uma frase para achá-la.
Recupere linhas usadas ao editar.
```

### App Store (Czech, cs)

```
Právě zkopírovaný text se ukáže nad klávesami.
Podržením vložíte jen potřebnou část.
Frázi najdete, když napíšete její začátek.
Použité řádky obnovíte při úpravách.
```

### App Store (Danish, da)

```
Tekst, du lige har kopieret, vises over tasterne.
Hold fingeren nede for kun at indsætte en del.
Skriv starten af en frase for at finde den.
Hent brugte linjer tilbage, når du redigerer.
```

### App Store (Greek, el)

```
Ό,τι μόλις αντιγράψατε εμφανίζεται πάνω από τα πλήκτρα.
Πατήστε παρατεταμένα για επικόλληση μέρους.
Γράψτε την αρχή μιας φράσης για να τη βρείτε.
Επαναφέρετε χρησιμοποιημένες γραμμές.
```

### App Store (Finnish, fi)

```
Juuri kopioimasi teksti näkyy näppäinten yllä.
Pitkä painallus liittää vain tarvittavan osan.
Löydä fraasi kirjoittamalla sen alku.
Palauta käytetyt rivit muokatessa.
```

### App Store (Indonesian, id)

```
Teks yang baru disalin muncul di atas tombol.
Tekan lama untuk menempel bagian yang perlu saja.
Ketik awal frasa untuk langsung menemukannya.
Pulihkan baris terpakai saat mengedit.
```

### App Store (Norsk bokmål, nb)

```
Tekst du nettopp kopierte, vises over tastene.
Hold inne for å lime inn bare en del.
Skriv starten på en frase for å finne den.
Hent tilbake brukte linjer når du redigerer.
```

### App Store (Dutch, nl)

```
Net gekopieerde tekst staat boven de toetsen.
Houd ingedrukt om maar een deel te plakken.
Typ het begin van een fragment om het te vinden.
Haal gebruikte regels terug bij bewerken.
```

### App Store (Polish, pl)

```
Skopiowany tekst pojawia się nad klawiszami.
Przytrzymaj, by wkleić tylko potrzebną część.
Wpisz początek frazy, by ją szybko znaleźć.
Przywracaj użyte wiersze podczas edycji.
```

### App Store (Swedish, sv)

```
Text du nyss kopierat visas ovanför tangenterna.
Håll nedtryckt för att klistra in en del.
Skriv början av en fras för att hitta den.
Ta tillbaka använda rader när du redigerar.
```

### App Store (Turkish, tr)

```
Az önce kopyaladığın metin tuşların üstünde.
Basılı tutarak yalnızca gereken kısmı yapıştır.
İfadenin başını yaz, hemen bulunsun.
Kullanılan satırları düzenlerken geri getir.
```

## 5.1.22

### 앱스토어 (한국어)

```
제목 옆 화살표를 눌러 카테고리를 골라요.
단축어와 카테고리에 아이콘을 붙일 수 있어요.
설정 맨 위에서 원하는 항목을 찾을 수 있어요.
VoiceOver를 켜면 앱을 소리로 안내해요.
직접 고른 키 색이 키보드에 그대로 나와요.
```

### App Store (English)

```
Tap the arrow by the title to switch category.
Add icons to your snippets and categories.
Search Settings to find any option fast.
VoiceOver now gives a short spoken tour.
Your chosen key color now shows as is.
```

### App Store (en-GB)

```
Tap the arrow by the title to switch category.
Add icons to your snippets and categories.
Search Settings to find any option fast.
VoiceOver now gives a short spoken tour.
Your chosen key colour now shows as is.
```

### 앱스토어 (중국어 간체)

```
点标题旁的箭头即可选择分类。
可以为短语和分类添加图标。
在设置顶部搜索，快速找到所需选项。
开启 VoiceOver 时会用语音简要介绍应用。
自选的按键颜色会原样显示在键盘上。
```

### 앱스토어 (중국어 번체)

```
點標題旁的箭頭即可選擇分類。
可以為短語和分類加上圖示。
在設定頂端搜尋，快速找到所需選項。
開啟 VoiceOver 時會以語音簡要介紹 App。
自選的按鍵顏色會原樣顯示在鍵盤上。
```

### 앱스토어 (러시아어)

```
Категорию выбирайте стрелкой у заголовка.
Добавляйте значки к фразам и категориям.
В Настройках появился поиск.
С VoiceOver приложение кратко озвучит себя.
Выбранный цвет клавиш теперь без примесей.
```

### App Store (Japanese, ja)

```
タイトル横の矢印からカテゴリを選べます。
定型文とカテゴリにアイコンを付けられます。
設定の一番上から項目を検索できます。
VoiceOverでアプリを音声で短く案内します。
選んだキーの色がそのまま表示されます。
```

### App Store (Spanish, es-MX)

```
Elige la categoría con la flecha del título.
Agrega íconos a tus frases y categorías.
Busca cualquier opción en Ajustes.
Con VoiceOver, la app se presenta en voz.
El color de tecla que elijas se ve tal cual.
```

### App Store (German, de-DE)

```
Kategorie über den Pfeil am Titel wählen.
Symbole für Textbausteine und Kategorien.
Einstellungen jetzt mit Suche.
Mit VoiceOver gibt es eine kurze Sprachtour.
Deine Tastenfarbe wird jetzt exakt gezeigt.
```

### App Store (Thai, th)

```
แตะลูกศรข้างชื่อเพื่อเลือกหมวดหมู่
ใส่ไอคอนให้ข้อความด่วนและหมวดหมู่ได้
ค้นหาตัวเลือกได้จากด้านบนของการตั้งค่า
เปิด VoiceOver แล้วแอปจะแนะนำตัวด้วยเสียง
สีปุ่มที่คุณเลือกจะแสดงตามนั้นเลย
```

### App Store (Vietnamese, vi)

```
Chạm mũi tên cạnh tiêu đề để chọn danh mục.
Thêm biểu tượng cho cụm từ và danh mục.
Tìm nhanh mọi tùy chọn trong Cài đặt.
Bật VoiceOver để nghe giới thiệu ngắn về app.
Màu phím bạn chọn hiển thị đúng như vậy.
```

### App Store (French, fr-FR)

```
La flèche du titre change de catégorie.
Ajoutez des icônes aux phrases et catégories.
Une recherche en haut des Réglages.
Avec VoiceOver, l'app se présente à voix.
Vos touches gardent la couleur choisie.
```

### App Store (Italian, it)

```
Cambia categoria con la freccia del titolo.
Aggiungi icone a frasi e categorie.
Cerca qualsiasi opzione in Impostazioni.
Con VoiceOver l'app si presenta a voce.
Il colore tasti scelto appare così com'è.
```

### App Store (Portuguese, pt-BR)

```
Escolha a categoria pela seta do título.
Adicione ícones a frases e categorias.
Busque qualquer opção nos Ajustes.
Com o VoiceOver, o app se apresenta em voz.
A cor das teclas escolhida aparece como é.
```

### App Store (Czech, cs)

```
Kategorii vyberete šipkou u nadpisu.
Frázím a kategoriím můžete dát ikony.
V Nastavení teď můžete vyhledávat.
S VoiceOverem vás aplikace krátce provede.
Vybraná barva kláves se zobrazí přesně.
```

### App Store (Danish, da)

```
Vælg kategori med pilen ved titlen.
Giv dine fraser og kategorier ikoner.
Søg efter indstillinger øverst.
Med VoiceOver får du en kort talt rundtur.
Din valgte tastfarve vises nu præcist.
```

### App Store (Greek, el)

```
Επιλέξτε κατηγορία με το βέλος του τίτλου.
Εικονίδια για φράσεις και κατηγορίες.
Αναζήτηση στις Ρυθμίσεις.
Με το VoiceOver ακούτε μια σύντομη ξενάγηση.
Τα πλήκτρα κρατούν το χρώμα που διαλέγετε.
```

### App Store (Finnish, fi)

```
Valitse kategoria otsikon nuolesta.
Lisää kuvakkeita fraaseihin ja kategorioihin.
Etsi asetuksia hakukentästä.
VoiceOver esittelee apin lyhyesti ääneen.
Valitsemasi näppäinväri näkyy sellaisenaan.
```

### App Store (Indonesian, id)

```
Pilih kategori lewat panah di samping judul.
Beri ikon pada frasa dan kategori.
Cari opsi apa pun di Pengaturan.
Dengan VoiceOver, app memperkenalkan diri.
Warna tombol pilihanmu tampil apa adanya.
```

### App Store (Norsk bokmål, nb)

```
Velg kategori med pilen ved tittelen.
Gi frasene og kategoriene dine ikoner.
Søk etter innstillinger øverst.
Med VoiceOver får du en kort talt omvisning.
Tastefargen du velger vises nå nøyaktig.
```

### App Store (Dutch, nl)

```
Kies een categorie via de pijl bij de titel.
Geef je fragmenten en categorieën een icoon.
Zoek snel in Instellingen.
Met VoiceOver krijg je een korte rondleiding.
Je gekozen toetskleur blijft precies zo.
```

### App Store (Polish, pl)

```
Kategorię wybierzesz strzałką przy tytule.
Dodawaj ikony do fraz i kategorii.
Szukaj opcji na górze Ustawień.
Z VoiceOver aplikacja krótko się przedstawi.
Wybrany kolor klawiszy widać bez zmian.
```

### App Store (Swedish, sv)

```
Välj kategori med pilen vid rubriken.
Ge dina fraser och kategorier ikoner.
Sök bland inställningarna högst upp.
Med VoiceOver får du en kort talad rundtur.
Tangentfärgen du väljer visas nu exakt.
```

### App Store (Turkish, tr)

```
Kategoriyi başlıktaki oktan seç.
İfadelere ve kategorilere simge ekle.
Ayarlar'da istediğin seçeneği ara.
VoiceOver ile uygulama kendini sesle tanıtır.
Seçtiğin tuş rengi artık aynen görünür.
```

## 5.1.21

### 앱스토어 (한국어)

```
카테고리를 한 화면에 모아 보고 눌러서 들어가요.
단축어 칸에서 내용을 미리 볼 수 있어요.
목록을 격자나 리스트로 골라 볼 수 있어요.
일본어 플릭 자판을 쓸 수 있어요.
사용 기록은 설정 안으로 옮겼어요.
```

### App Store (English)

```
Browse all categories on one screen.
Preview snippet content on each card.
View your snippets as a grid or a list.
Type Japanese with a flick keyboard.
Your record has moved into Settings.
```

### App Store (en-GB)

```
Browse all categories on one screen.
Preview snippet content on each card.
View your snippets as a grid or a list.
Type Japanese with a flick keyboard.
Your record has moved into Settings.
```

### 앱스토어 (중국어 간체)

```
所有分类排在同一页，点一下即可进入。
短语卡片上可以预览内容。
列表可在网格和列表之间切换。
新增日语滑动输入键盘。
使用记录移到了设置里。
```

### 앱스토어 (중국어 번체)

```
所有分類排在同一頁，點一下即可進入。
短語卡片上可以預覽內容。
列表可在網格和列表之間切換。
新增日語滑動輸入鍵盤。
使用記錄移到了設定裡。
```

### 앱스토어 (러시아어)

```
Все категории теперь на одном экране.
Текст фразы виден прямо на карточке.
Фразы можно показать сеткой или списком.
Появилась японская клавиатура с флик-вводом.
История использования теперь в Настройках.
```

### App Store (Japanese, ja)

```
カテゴリを1画面にまとめ、タップで開けます。
定型文のカードで内容をプレビューできます。
一覧をグリッドとリストで切り替えられます。
日本語のフリック入力に対応しました。
利用記録は設定の中に移動しました。
```

### App Store (Spanish, es-MX)

```
Todas tus categorías en una sola pantalla.
Mira el contenido de cada frase en su tarjeta.
Elige ver tus frases en cuadrícula o lista.
Escribe en japonés con el teclado flick.
Tu historial ahora está en Ajustes.
```

### App Store (German, de-DE)

```
Alle Kategorien auf einem Bildschirm.
Der Inhalt steht direkt auf der Karte.
Textbausteine als Raster oder Liste zeigen.
Schreib Japanisch mit der Flick-Tastatur.
Nutzungsverlauf jetzt in den Einstellungen.
```

### App Store (Thai, th)

```
ดูทุกหมวดหมู่ได้ในหน้าจอเดียว
ดูตัวอย่างเนื้อหาบนการ์ดข้อความด่วนได้
เลือกดูรายการแบบตารางหรือแบบรายการได้
พิมพ์ภาษาญี่ปุ่นด้วยแป้นแบบปัดได้แล้ว
บันทึกการใช้งานย้ายไปอยู่ในการตั้งค่า
```

### App Store (Vietnamese, vi)

```
Xem mọi danh mục trên một màn hình.
Xem trước nội dung ngay trên thẻ cụm từ.
Chọn xem danh sách dạng lưới hoặc danh sách.
Gõ tiếng Nhật bằng bàn phím vuốt.
Lịch sử dùng đã chuyển vào Cài đặt.
```

### App Store (French, fr-FR)

```
Toutes vos catégories sur un seul écran.
Aperçu du contenu sur chaque carte.
Affichez vos phrases en grille ou en liste.
Écrivez en japonais avec le clavier flick.
Votre historique se trouve dans Réglages.
```

### App Store (Italian, it)

```
Tutte le categorie in un'unica schermata.
Anteprima del contenuto su ogni scheda.
Mostra le frasi in griglia o in elenco.
Scrivi in giapponese con la tastiera flick.
Il tuo storico ora è in Impostazioni.
```

### App Store (Portuguese, pt-BR)

```
Todas as categorias em uma só tela.
Veja o conteúdo de cada frase no cartão.
Mostre suas frases em grade ou em lista.
Escreva em japonês com o teclado flick.
Seu histórico agora fica em Ajustes.
```

### App Store (Czech, cs)

```
Všechny kategorie na jedné obrazovce.
Náhled obsahu přímo na kartě fráze.
Zobrazte fráze jako mřížku nebo seznam.
Pište japonsky na klávesnici s tahy.
Váš záznam najdete nově v Nastavení.
```

### App Store (Danish, da)

```
Se alle kategorier på én skærm.
Se indholdet direkte på hvert kort.
Vis dine fraser som gitter eller liste.
Skriv japansk med flick-tastaturet.
Din historik ligger nu i Indstillinger.
```

### App Store (Greek, el)

```
Όλες οι κατηγορίες σε μία οθόνη.
Προεπισκόπηση περιεχομένου σε κάθε κάρτα.
Δείτε τις φράσεις σε πλέγμα ή λίστα.
Γράψτε ιαπωνικά με πληκτρολόγιο flick.
Το ιστορικό σας είναι πλέον στις Ρυθμίσεις.
```

### App Store (Finnish, fi)

```
Kaikki kategoriat yhdellä näytöllä.
Esikatsele sisältöä suoraan kortista.
Näytä fraasit ruudukkona tai luettelona.
Kirjoita japania pyyhkäisynäppäimistöllä.
Käyttöhistoria on nyt Asetuksissa.
```

### App Store (Indonesian, id)

```
Semua kategori dalam satu layar.
Lihat pratinjau isi langsung di kartu.
Tampilkan frasa sebagai kisi atau daftar.
Ketik bahasa Jepang dengan papan ketik flick.
Riwayat pemakaian kini ada di Pengaturan.
```

### App Store (Norsk bokmål, nb)

```
Se alle kategorier på én skjerm.
Se innholdet rett på hvert kort.
Vis frasene som rutenett eller liste.
Skriv japansk med flick-tastaturet.
Bruksloggen din ligger nå i Innstillinger.
```

### App Store (Dutch, nl)

```
Al je categorieën op één scherm.
Bekijk de inhoud direct op elke kaart.
Toon je snippets als raster of lijst.
Typ Japans met het flick-toetsenbord.
Je gebruiksoverzicht staat nu in Instellingen.
```

### App Store (Polish, pl)

```
Wszystkie kategorie na jednym ekranie.
Podgląd treści bezpośrednio na karcie.
Pokaż frazy jako siatkę lub listę.
Pisz po japońsku na klawiaturze flick.
Twoja historia jest teraz w Ustawieniach.
```

### App Store (Swedish, sv)

```
Se alla kategorier på en skärm.
Förhandsvisa innehållet direkt på kortet.
Visa dina fraser som rutnät eller lista.
Skriv japanska med flick-tangentbordet.
Din historik finns nu i Inställningar.
```

### App Store (Turkish, tr)

```
Tüm kategoriler tek ekranda.
İçeriği doğrudan kartın üzerinde gör.
İfadelerini ızgara veya liste olarak göster.
Japoncayı kaydırmalı klavyeyle yaz.
Kaydınız artık Ayarlar'da.
```

## 5.1.20

### 앱스토어 (한국어)

```
단축어에 쓰면 지우기를 켤 수 있어요.
누를 때마다 윗줄 하나가 들어가고 지워져요.
교환 코드를 한 번에 하나씩 나눠 줄 때 좋아요.
설정에서 답장 5개 세트를 한 번에 넣을 수 있어요.
설정의 단축어에서 카드를 누르면 메뉴, 길게 누르면 복사로 바꿀 수 있어요.
```

### App Store (English)

```
Snippets can now delete themselves as you use them.
Each tap inserts the top line and removes it.
Great for handing out redeem codes one at a time.
Add a set of five seller replies from Settings.
In Settings, you can make a tap open a card's menu and a long-press copy it.
```

### App Store (en-GB)

```
Snippets can now delete themselves as you use them.
Each tap inserts the top line and removes it.
Great for handing out redeem codes one at a time.
Add a set of five seller replies from Settings.
In Settings, you can make a tap open a card's menu and a long-press copy it.
```

### 앱스토어 (중국어 간체)

```
短语新增“用一次删一行”选项。
每次点击只输入最上面一行，然后自动删除。
给别人发兑换码时，一次只发一个。
可在设置中一键添加 5 条卖家常用回复。
可在设置中改为点一下打开菜单，长按复制。
```

### 앱스토어 (중국어 번체)

```
短語新增「用一次刪一行」選項。
每次點一下只輸入最上面一行，然後自動刪除。
分送兌換碼時，一次只送出一組。
可在設定中一鍵加入 5 則賣家常用回覆。
可在設定中改為點一下打開選單，長按複製。
```

### 앱스토어 (러시아어)

```
Фразу можно настроить так, чтобы она удалялась по мере использования.
Каждое нажатие вставляет верхнюю строку и убирает её.
Удобно раздавать промокоды по одному.
В настройках можно добавить набор из пяти ответов для продавцов.
В настройках можно выбрать: нажатие открывает меню, удержание копирует.
```

### App Store (Japanese, ja)

```
使うたびに消える定型文を作れるようになりました。
タップするたびに一番上の行だけが入力され、消えます。
引き換えコードを一つずつ配るときに便利です。
設定から販売者向けの返信5つをまとめて追加できます。
設定で、タップでメニュー、長押しでコピーに切り替えられます。
```

### App Store (Spanish, es-MX)

```
Ahora un atajo puede borrarse a medida que lo usas.
Cada toque inserta la primera línea y la elimina.
Ideal para repartir códigos canjeables de uno en uno.
Agrega cinco respuestas para vendedores desde Ajustes.
En Configuración puedes hacer que tocar abra el menú y mantener presionado copie.
```

### App Store (German, de-DE)

```
Textbausteine können sich jetzt beim Benutzen selbst löschen.
Jedes Tippen fügt die oberste Zeile ein und entfernt sie.
Praktisch, um Einlösecodes einzeln weiterzugeben.
In den Einstellungen gibt es ein Set mit fünf Verkäufer-Antworten.
In den Einstellungen kannst du festlegen: Tippen öffnet das Menü, gedrückt halten kopiert.
```

### App Store (Thai, th)

```
ตั้งค่าให้ข้อความลัดลบตัวเองเมื่อใช้แล้วได้
แตะแต่ละครั้งจะใส่บรรทัดบนสุดแล้วลบออก
เหมาะกับการแจกโค้ดแลกของทีละโค้ด
เพิ่มชุดคำตอบสำหรับผู้ขาย 5 ข้อความได้จากการตั้งค่า
ในการตั้งค่า เปลี่ยนให้แตะเพื่อเปิดเมนูและกดค้างเพื่อคัดลอกได้
```

### App Store (Vietnamese, vi)

```
Cụm từ tắt giờ có thể tự xóa sau mỗi lần dùng.
Mỗi lần chạm sẽ chèn dòng trên cùng rồi xóa dòng đó.
Tiện khi phát mã đổi thưởng cho từng người.
Thêm bộ 5 câu trả lời cho người bán trong Cài đặt.
Trong Cài đặt, có thể đổi thành nhấn để mở menu, nhấn giữ để sao chép.
```

### App Store (French, fr-FR)

```
Un raccourci peut maintenant s'effacer au fil de son utilisation.
Chaque appui insère la première ligne puis la supprime.
Pratique pour distribuer des codes promo un par un.
Ajoutez cinq réponses pour vendeurs depuis les Réglages.
Dans Réglages, vous pouvez choisir : toucher ouvre le menu, un appui long copie.
```

### App Store (Italian, it)

```
Ora una frase rapida può cancellarsi man mano che la usi.
Ogni tocco inserisce la prima riga e la elimina.
Comodo per distribuire codici promozionali uno alla volta.
Aggiungi cinque risposte per venditori dalle Impostazioni.
In Impostazioni puoi scegliere: un tocco apre il menu, tenere premuto copia.
```

### App Store (Portuguese, pt-BR)

```
Agora um atalho pode se apagar conforme você o usa.
Cada toque insere a primeira linha e a remove.
Ótimo para distribuir códigos de resgate um por vez.
Adicione cinco respostas para vendedores nos Ajustes.
Em Ajustes, você pode fazer o toque abrir o menu e o toque longo copiar.
```

### App Store (Czech, cs)

```
Zkratku lze nastavit tak, aby se při používání mazala.
Každé klepnutí vloží horní řádek a odstraní ho.
Hodí se k rozdávání slevových kódů po jednom.
V Nastavení přidáte sadu pěti odpovědí pro prodejce.
V Nastavení lze zvolit, že klepnutí otevře nabídku a dlouhé stisknutí kopíruje.
```

### App Store (Danish, da)

```
En genvej kan nu slette sig selv, efterhånden som du bruger den.
Hvert tryk indsætter den øverste linje og fjerner den.
Praktisk til at dele indløsningskoder ud én ad gangen.
Tilføj et sæt med fem sælgersvar fra Indstillinger.
I Indstillinger kan du vælge, at et tryk åbner menuen, og et langt tryk kopierer.
```

### App Store (Greek, el)

```
Μια συντόμευση μπορεί πλέον να διαγράφεται καθώς τη χρησιμοποιείς.
Κάθε πάτημα εισάγει την πρώτη γραμμή και την αφαιρεί.
Βολικό για να μοιράζεις κωδικούς εξαργύρωσης έναν έναν.
Πρόσθεσε πέντε απαντήσεις για πωλητές από τις Ρυθμίσεις.
Στις Ρυθμίσεις μπορείτε να ορίσετε το πάτημα να ανοίγει το μενού και το παρατεταμένο πάτημα να αντιγράφει.
```

### App Store (Finnish, fi)

```
Pikafraasi voi nyt poistaa itsensä käytön myötä.
Jokainen napautus lisää ylimmän rivin ja poistaa sen.
Kätevä, kun jaat lunastuskoodeja yksi kerrallaan.
Lisää viiden myyjävastauksen sarja asetuksista.
Asetuksissa voit valita, että napautus avaa valikon ja pitkä painallus kopioi.
```

### App Store (Indonesian, id)

```
Pintasan kini bisa terhapus sendiri saat dipakai.
Setiap ketukan memasukkan baris teratas lalu menghapusnya.
Cocok untuk membagikan kode penukaran satu per satu.
Tambahkan lima balasan untuk penjual dari Pengaturan.
Di Pengaturan, Anda bisa mengatur ketuk untuk membuka menu dan tekan lama untuk menyalin.
```

### App Store (Norsk bokmål, nb)

```
En snarvei kan nå slette seg selv etter hvert som du bruker den.
Hvert trykk setter inn den øverste linjen og fjerner den.
Praktisk for å dele ut innløsningskoder én om gangen.
Legg til et sett med fem selgersvar fra Innstillinger.
I Innstillinger kan du velge at et trykk åpner menyen og et langt trykk kopierer.
```

### App Store (Dutch, nl)

```
Een snelkoppeling kan zichzelf nu wissen terwijl je hem gebruikt.
Elke tik voegt de bovenste regel in en verwijdert die.
Handig om inwisselcodes één voor één uit te delen.
Voeg vijf antwoorden voor verkopers toe via Instellingen.
In Instellingen kun je kiezen dat tikken het menu opent en ingedrukt houden kopieert.
```

### App Store (Polish, pl)

```
Skrót może teraz usuwać się w miarę używania.
Każde stuknięcie wstawia górny wiersz i go usuwa.
Przydatne przy rozdawaniu kodów promocyjnych pojedynczo.
W Ustawieniach dodasz zestaw pięciu odpowiedzi dla sprzedawców.
W Ustawieniach możesz wybrać: dotknięcie otwiera menu, przytrzymanie kopiuje.
```

### App Store (Swedish, sv)

```
En genväg kan nu radera sig själv allt eftersom du använder den.
Varje tryck infogar översta raden och tar bort den.
Praktiskt för att dela ut inlösningskoder en i taget.
Lägg till fem säljarsvar från Inställningar.
I Inställningar kan du välja att ett tryck öppnar menyn och ett långt tryck kopierar.
```

### App Store (Turkish, tr)

```
Kısayollar artık kullandıkça kendini silebiliyor.
Her dokunuş en üstteki satırı ekler ve siler.
Hediye kodlarını tek tek dağıtmak için ideal.
Ayarlar'dan satıcılar için beş yanıtlık set ekleyin.
Ayarlar'da dokunmanın menüyü açmasını, basılı tutmanın kopyalamasını seçebilirsiniz.
```

## 5.1.19

### 앱스토어 (한국어)

```
키가 커지고 키보드의 빈 공간이 줄었어요.
자주 복사하는 단축어를 Siri가 제안해 줘요.
첫 연습의 계좌번호가 가짜 예시라고 알려 줘요.
배경 사진이 다른 곳을 가리던 문제를 고쳤어요.
설정과 결제 화면이 더 깔끔해졌어요.
```

### App Store (English)

```
Bigger keys, less empty space on the keyboard.
Siri now suggests snippets you often copy.
Practice now says its account number is fake.
Fixed background photos covering other parts.
Settings and the upgrade screen look cleaner.
```

### App Store (en-GB)

```
Bigger keys, less empty space on the keyboard.
Siri now suggests snippets you often copy.
Practice now says its account number is fake.
Fixed background photos covering other parts.
Settings and the upgrade screen look cleaner.
```

### 앱스토어 (중국어 간체)

```
按键变大了，键盘上的空白更少。
Siri 会推荐你常复制的短语。
新手练习会说明其中的账号是虚构的。
修复了背景图片遮挡其他内容的问题。
设置和购买页面更简洁了。
```

### 앱스토어 (중국어 번체)

```
按鍵變大了，鍵盤上的空白更少。
Siri 會建議你常拷貝的短語。
新手練習會說明其中的帳號是虛構的。
修正了背景圖片遮擋其他內容的問題。
設定和購買頁面更簡潔了。
```

### 앱스토어 (러시아어)

```
Клавиши стали крупнее, а пустого места меньше.
Siri предложит фразы, которые вы часто копируете.
В обучении видно, что номер счёта ненастоящий.
Исправлено: фоновое фото закрывало другие элементы.
Настройки и экран покупки стали проще.
```

### App Store (Japanese, ja)

```
キーが大きくなり、キーボードの余白が減りました。
よくコピーする定型文をSiriが提案します。
最初の練習の口座番号が架空だと明記しました。
背景写真がほかの部分を覆う問題を修正しました。
設定と購入画面がすっきりしました。
```

### App Store (Spanish, es-MX)

```
Teclas más grandes y menos espacio vacío.
Siri te sugiere las frases que copias seguido.
La práctica inicial aclara que la cuenta es ficticia.
La foto de fondo ya no tapa otras partes de la pantalla.
Ajustes y pantalla de compra más claros.
```

### App Store (German, de-DE)

```
Größere Tasten, weniger leerer Platz.
Siri schlägt oft kopierte Textbausteine vor.
Die Übung zeigt klar, dass die Kontonummer erfunden ist.
Das Hintergrundfoto verdeckt keine anderen Bereiche mehr.
Einstellungen und Kaufseite sind übersichtlicher.
```

### App Store (Thai, th)

```
ปุ่มใหญ่ขึ้น และพื้นที่ว่างบนแป้นพิมพ์น้อยลง
Siri แนะนำข้อความด่วนที่คุณคัดลอกบ่อย
แบบฝึกตอนเริ่มใช้บอกชัดว่าเลขบัญชีเป็นของปลอม
แก้ปัญหารูปพื้นหลังบังส่วนอื่นของหน้าจอ
หน้าการตั้งค่าและหน้าซื้อดูเรียบง่ายขึ้น
```

### App Store (Vietnamese, vi)

```
Phím to hơn, bàn phím ít khoảng trống hơn.
Siri gợi ý các cụm từ bạn hay sao chép.
Phần tập dùng ghi rõ số tài khoản chỉ là giả.
Đã sửa lỗi ảnh nền che các phần khác.
Cài đặt và màn hình mua gọn gàng hơn.
```

### App Store (French, fr-FR)

```
Touches plus grandes, moins d’espace vide.
Siri suggère les phrases que vous copiez souvent.
L’entraînement précise que le numéro de compte est fictif.
L’image de fond ne masque plus le reste de l’écran.
Réglages et écran d’achat plus clairs.
```

### App Store (Italian, it)

```
Tasti più grandi e meno spazio vuoto.
Siri suggerisce le frasi che copi più spesso.
La prova iniziale chiarisce che il conto è finto.
La foto di sfondo non copre più il resto dello schermo.
Impostazioni e acquisto più ordinati.
```

### App Store (Portuguese, pt-BR)

```
Teclas maiores e menos espaço vazio.
A Siri sugere as frases que você mais copia.
O treino inicial avisa que o número da conta é fictício.
A foto de fundo não cobre mais o resto da tela.
Ajustes e tela de compra mais limpos.
```

### App Store (Czech, cs)

```
Větší klávesy a méně prázdného místa.
Siri navrhne fráze, které často kopírujete.
Úvodní cvičení jasně říká, že číslo účtu je smyšlené.
Fotka na pozadí už nezakrývá zbytek obrazovky.
Přehlednější nastavení i obrazovka nákupu.
```

### App Store (Danish, da)

```
Større taster og mindre tom plads.
Siri foreslår fraser, du ofte kopierer.
Øvelsen viser tydeligt, at kontonummeret er opdigtet.
Baggrundsfotoet dækker ikke længere resten af skærmen.
Indstillinger og købsskærm er mere enkle.
```

### App Store (Greek, el)

```
Μεγαλύτερα πλήκτρα, λιγότερος κενός χώρος.
Η Siri προτείνει φράσεις που αντιγράφετε συχνά.
Η εξάσκηση λέει καθαρά ότι ο λογαριασμός είναι φανταστικός.
Η φωτογραφία φόντου δεν καλύπτει πια την υπόλοιπη οθόνη.
Πιο απλές ρυθμίσεις και οθόνη αγοράς.
```

### App Store (Finnish, fi)

```
Isommat näppäimet ja vähemmän tyhjää tilaa.
Siri ehdottaa usein kopioimiasi fraaseja.
Harjoitus kertoo selvästi, että tilinumero on keksitty.
Taustakuva ei enää peitä muuta näkymää.
Asetukset ja ostonäkymä ovat selkeämpiä.
```

### App Store (Indonesian, id)

```
Tombol lebih besar, ruang kosong lebih sedikit.
Siri menyarankan frasa yang sering Anda salin.
Latihan awal menegaskan nomor rekeningnya palsu.
Foto latar tidak lagi menutupi bagian lain layar.
Pengaturan dan layar pembelian lebih rapi.
```

### App Store (Norsk bokmål, nb)

```
Større taster og mindre tom plass.
Siri foreslår fraser du ofte kopierer.
Øvelsen sier tydelig at kontonummeret er oppdiktet.
Bakgrunnsbildet dekker ikke lenger resten av skjermen.
Innstillinger og kjøpsskjerm er enklere.
```

### App Store (Dutch, nl)

```
Grotere toetsen en minder lege ruimte.
Siri stelt fragmenten voor die je vaak kopieert.
De oefening zegt duidelijk dat het rekeningnummer nep is.
De achtergrondfoto bedekt de rest van het scherm niet meer.
Instellingen en aankoopscherm zijn overzichtelijker.
```

### App Store (Polish, pl)

```
Większe klawisze i mniej pustego miejsca.
Siri podpowie frazy, które często kopiujesz.
Ćwiczenie jasno mówi, że numer konta jest fikcyjny.
Zdjęcie w tle nie zasłania już reszty ekranu.
Prostsze ustawienia i ekran zakupu.
```

### App Store (Swedish, sv)

```
Större tangenter och mindre tomt utrymme.
Siri föreslår fraser du ofta kopierar.
Övningen visar tydligt att kontonumret är påhittat.
Bakgrundsbilden täcker inte längre resten av skärmen.
Inställningar och köpskärm är tydligare.
```

### App Store (Turkish, tr)

```
Tuşlar büyüdü, boş alan azaldı.
Siri sık kopyaladığınız ifadeleri önerir.
Alıştırma, hesap numarasının sahte olduğunu belirtir.
Arka plan fotoğrafı artık ekranın kalanını kapatmıyor.
Ayarlar ve satın alma ekranı sadeleşti.
```

## 5.1.18

### 앱스토어 (한국어)

```
단축어가 매일, 그리고 업데이트 직전에 자동으로 백업돼요.
백업은 iCloud나 파일에서 언제든 되살릴 수 있어요.
Siri에게 단축어 이름을 말하면 바로 복사해요. Spotlight에서도 찾아요.
배경 사진을 쓸 때 목록 양옆이 잘리던 문제를 고쳤어요.
```

### App Store (English)

```
Your snippets now back up daily and right before updates.
Restore a backup from iCloud or a file anytime.
Tell Siri a snippet’s name to copy it, or find it in Spotlight.
Fixed list edges being cut off with a background photo.
```

### 앱스토어 (중국어 간체)

```
短语每天以及更新前都会自动备份。
可随时从 iCloud 或文件恢复备份。
对 Siri 说出短语名称即可复制，也能在 Spotlight 中找到。
修复了设置背景图片后列表左右两侧被截断的问题。
```

### 앱스토어 (중국어 번체)

```
短語每天以及更新前都會自動備份。
可隨時從 iCloud 或檔案還原備份。
對 Siri 說出短語名稱即可拷貝，也能在 Spotlight 中找到。
修正了設定背景圖片後列表左右兩側被截斷的問題。
```

### 앱스토어 (러시아어)

```
Фразы теперь сохраняются каждый день и перед обновлением.
Копию можно восстановить из iCloud или из файла.
Назовите фразу Siri, и она скопируется. Ищите её и в Spotlight.
Исправлено: с фоновым фото края списка обрезались.
```

### App Store (Japanese, ja)

```
定型文が毎日とアップデート直前に自動でバックアップされます。
バックアップはiCloudやファイルからいつでも復元できます。
Siriに名前を言うだけで定型文をコピー。Spotlightでも探せます。
背景写真を使うとリストの左右が切れる問題を修正しました。
```

### App Store (Spanish, es-MX)

```
Tus frases se respaldan cada día y justo antes de actualizar.
Restaura un respaldo desde iCloud o un archivo cuando quieras.
Dile a Siri el nombre de una frase para copiarla o búscala en Spotlight.
Corregimos los bordes de la lista cortados con foto de fondo.
```

### App Store (German, de-DE)

```
Textbausteine werden täglich und vor jedem Update gesichert.
Sicherungen lassen sich aus iCloud oder einer Datei wiederherstellen.
Nenne Siri den Namen eines Bausteins zum Kopieren, auch in Spotlight.
Mit Hintergrundfoto waren die Listenränder abgeschnitten. Behoben.
```

### App Store (Thai, th)

```
ข้อความด่วนสำรองอัตโนมัติทุกวันและก่อนอัปเดต
กู้คืนข้อมูลสำรองจาก iCloud หรือไฟล์ได้ทุกเมื่อ
บอกชื่อข้อความด่วนกับ Siri เพื่อคัดลอก หรือค้นหาใน Spotlight
แก้ปัญหาขอบรายการถูกตัดเมื่อใช้รูปพื้นหลัง
```

### App Store (Vietnamese, vi)

```
Cụm từ được sao lưu tự động mỗi ngày và trước khi cập nhật.
Khôi phục bản sao lưu từ iCloud hoặc tệp bất cứ lúc nào.
Nói tên cụm từ với Siri để sao chép, hoặc tìm trong Spotlight.
Đã sửa lỗi hai bên danh sách bị cắt khi dùng ảnh nền.
```

### App Store (French, fr-FR)

```
Vos phrases sont sauvegardées chaque jour et avant chaque mise à jour.
Restaurez une sauvegarde depuis iCloud ou un fichier.
Dites le nom d’une phrase à Siri pour la copier, ou trouvez-la dans Spotlight.
Les bords de la liste ne sont plus coupés avec une photo de fond.
```

### App Store (Italian, it)

```
Le frasi vengono salvate ogni giorno e prima di ogni aggiornamento.
Ripristina un backup da iCloud o da un file quando vuoi.
Di’ a Siri il nome di una frase per copiarla, o cercala in Spotlight.
Risolti i bordi dell’elenco tagliati con una foto di sfondo.
```

### App Store (Portuguese, pt-BR)

```
Suas frases ganham backup todo dia e antes de cada atualização.
Restaure um backup do iCloud ou de um arquivo quando quiser.
Diga à Siri o nome de uma frase para copiá-la, ou ache no Spotlight.
Corrigimos as bordas da lista cortadas com foto de fundo.
```

### App Store (Czech, cs)

```
Fráze se zálohují každý den a těsně před aktualizací.
Zálohu obnovíte z iCloudu nebo ze souboru.
Řekněte Siri název fráze a zkopíruje ji. Najdete ji i ve Spotlightu.
Opraveno ořezávání okrajů seznamu s fotkou na pozadí.
```

### App Store (Danish, da)

```
Dine fraser sikkerhedskopieres hver dag og lige før opdateringer.
Gendan en sikkerhedskopi fra iCloud eller en fil.
Sig navnet på en frase til Siri for at kopiere den, eller find den i Spotlight.
Rettet afskårne kanter på listen med baggrundsfoto.
```

### App Store (Greek, el)

```
Οι φράσεις σας αποθηκεύονται κάθε μέρα και πριν από κάθε ενημέρωση.
Επαναφέρετε αντίγραφο από το iCloud ή από αρχείο.
Πείτε στη Siri το όνομα μιας φράσης για αντιγραφή ή βρείτε τη στο Spotlight.
Διορθώθηκαν οι κομμένες άκρες της λίστας με φωτογραφία φόντου.
```

### App Store (Finnish, fi)

```
Fraasit varmuuskopioidaan joka päivä ja juuri ennen päivitystä.
Palauta varmuuskopio iCloudista tai tiedostosta.
Kerro Sirille fraasin nimi, niin se kopioidaan. Löydät sen myös Spotlightista.
Korjattu listan reunojen leikkautuminen taustakuvan kanssa.
```

### App Store (Indonesian, id)

```
Frasa dicadangkan otomatis setiap hari dan sebelum pembaruan.
Pulihkan cadangan dari iCloud atau file kapan saja.
Sebut nama frasa ke Siri untuk menyalinnya, atau cari di Spotlight.
Memperbaiki tepi daftar yang terpotong saat memakai foto latar.
```

### App Store (Norsk bokmål, nb)

```
Frasene sikkerhetskopieres hver dag og rett før oppdateringer.
Gjenopprett en sikkerhetskopi fra iCloud eller en fil.
Si navnet på en frase til Siri for å kopiere den, eller finn den i Spotlight.
Rettet avkuttede kanter i listen med bakgrunnsbilde.
```

### App Store (Dutch, nl)

```
Je fragmenten krijgen elke dag en vlak voor een update een back-up.
Zet een back-up terug vanuit iCloud of een bestand.
Noem de naam van een fragment tegen Siri om het te kopiëren, of zoek in Spotlight.
Afgesneden lijstranden bij een achtergrondfoto opgelost.
```

### App Store (Polish, pl)

```
Frazy są kopiowane zapasowo codziennie i tuż przed aktualizacją.
Przywróć kopię z iCloud lub z pliku.
Powiedz Siri nazwę frazy, by ją skopiować, albo znajdź ją w Spotlight.
Naprawiono ucięte brzegi listy przy zdjęciu w tle.
```

### App Store (Swedish, sv)

```
Dina fraser säkerhetskopieras varje dag och strax före uppdateringar.
Återställ en säkerhetskopia från iCloud eller en fil.
Säg en fras namn till Siri för att kopiera den, eller hitta den i Spotlight.
Åtgärdat avklippta kanter i listan med bakgrundsbild.
```

### App Store (Turkish, tr)

```
İfadeleriniz her gün ve güncellemeden hemen önce yedekleniyor.
Yedeği iCloud’dan veya bir dosyadan geri yükleyin.
Kopyalamak için Siri’ye ifadenin adını söyleyin ya da Spotlight’ta bulun.
Arka plan fotoğrafıyla liste kenarlarının kesilmesi düzeltildi.
```

## 5.1.17

### 앱스토어 (한국어)

```
단축어 카드를 끌어다 놓아 스택으로 묶을 수 있어요.
키보드 진동을 끌 수 있어요.
키보드와 사용법이 앱에서 고른 언어를 따라요.
카테고리에서 만든 단축어가 그 자리에 바로 보여요.
천지인으로 쓰다 지울 때 글자가 겹치던 문제를 고쳤어요.
```

### App Store (English)

```
Drag one snippet onto another to make a stack.
You can now turn off keyboard vibration.
The keyboard and guide follow your app language.
New snippets stay in the category you added them to.
Fixed doubled letters when deleting on the 10-key layout.
```

### 앱스토어 (중국어 간체)

```
拖动短语卡片即可组成短语堆。
现在可以关闭键盘振动。
键盘和使用指南会跟随 App 语言。
在分类中新建的短语会直接显示在该分类里。
修复了十键输入删除时文字重复的问题。
```

### 앱스토어 (중국어 번체)

```
拖動短語卡片即可組成短語堆。
現在可以關閉鍵盤震動。
鍵盤和使用指南會跟隨 App 語言。
在分類中新增的短語會直接顯示在該分類裡。
修正了十鍵輸入刪除時文字重複的問題。
```

### 앱스토어 (러시아어)

```
Перетащите фразу на другую, чтобы собрать стопку.
Вибрацию клавиатуры теперь можно отключить.
Клавиатура и справка следуют языку приложения.
Новые фразы сразу видны в своей категории.
Исправлено удвоение букв при удалении на 10 клавишах.
```

### App Store (Japanese, ja)

```
定型文カードをドラッグしてスタックにまとめられます。
キーボードの振動をオフにできます。
キーボードと使い方がアプリの言語に合わせて表示されます。
カテゴリで作った定型文がその場ですぐ表示されます。
10キーで削除すると文字が重なる問題を修正しました。
```

### App Store (Spanish, es-MX)

```
Arrastra una frase sobre otra para crear una pila.
Ya puedes desactivar la vibración del teclado.
El teclado y la guía siguen el idioma de la app.
Las frases nuevas aparecen en su categoría al instante.
Corregidas letras dobles al borrar en el teclado de 10 teclas.
```

### App Store (German, de-DE)

```
Ziehe Textbausteine aufeinander, um Stapel zu bilden.
Die Tastaturvibration lässt sich jetzt ausschalten.
Tastatur und Anleitung folgen der App-Sprache.
Neue Textbausteine erscheinen direkt in ihrer Kategorie.
Doppelte Buchstaben beim Löschen auf der 10er-Tastatur behoben.
```

### App Store (Thai, th)

```
ลากข้อความด่วนมาวางซ้อนกันเพื่อสร้างสแตกได้
ปิดการสั่นของแป้นพิมพ์ได้แล้ว
แป้นพิมพ์และคู่มือใช้ภาษาตามที่ตั้งในแอป
ข้อความด่วนใหม่แสดงในหมวดหมู่นั้นทันที
แก้ตัวอักษรซ้ำเมื่อลบบนแป้น 10 ปุ่ม
```

### App Store (Vietnamese, vi)

```
Kéo cụm từ này lên cụm từ khác để tạo ngăn xếp.
Giờ bạn có thể tắt rung bàn phím.
Bàn phím và hướng dẫn theo ngôn ngữ của ứng dụng.
Cụm từ mới hiện ngay trong danh mục đã tạo.
Sửa lỗi lặp chữ khi xóa trên bàn phím 10 phím.
```

### App Store (French, fr-FR)

```
Glissez une phrase sur une autre pour créer une pile.
Vous pouvez désactiver la vibration du clavier.
Le clavier et le guide suivent la langue de l’app.
Les nouvelles phrases s’affichent dans leur catégorie.
Lettres doublées corrigées à l’effacement sur le pavé à 10 touches.
```

### App Store (Italian, it)

```
Trascina una frase su un’altra per creare una pila.
Ora puoi disattivare la vibrazione della tastiera.
Tastiera e guida seguono la lingua dell’app.
Le nuove frasi appaiono subito nella loro categoria.
Risolte le lettere doppie cancellando sul tastierino a 10 tasti.
```

### App Store (Portuguese, pt-BR)

```
Arraste uma frase sobre outra para criar uma pilha.
Agora dá para desligar a vibração do teclado.
O teclado e o guia seguem o idioma do app.
Frases novas aparecem direto na categoria certa.
Corrigidas letras duplicadas ao apagar no teclado de 10 teclas.
```

### App Store (Czech, cs)

```
Přetažením fráze na jinou vytvoříte zásobník.
Vibrace klávesnice teď jde vypnout.
Klávesnice a návod se řídí jazykem aplikace.
Nové fráze se hned zobrazí ve své kategorii.
Opraveno zdvojení písmen při mazání na 10 klávesách.
```

### App Store (Danish, da)

```
Træk en frase hen på en anden for at lave en stak.
Nu kan du slå tastaturets vibration fra.
Tastatur og vejledning følger appens sprog.
Nye fraser vises straks i deres kategori.
Rettet dobbelte bogstaver ved sletning på 10-tastaturet.
```

### App Store (Greek, el)

```
Σύρετε μια φράση πάνω σε άλλη για να φτιάξετε στοίβα.
Μπορείτε πλέον να κλείσετε τη δόνηση πληκτρολογίου.
Πληκτρολόγιο και οδηγός ακολουθούν τη γλώσσα της εφαρμογής.
Οι νέες φράσεις εμφανίζονται αμέσως στην κατηγορία τους.
Διορθώθηκαν διπλά γράμματα στη διαγραφή με 10 πλήκτρα.
```

### App Store (Finnish, fi)

```
Vedä fraasi toisen päälle, niin syntyy pino.
Näppäimistön värinän voi nyt laittaa pois.
Näppäimistö ja ohje seuraavat apin kieltä.
Uudet fraasit näkyvät heti omassa kategoriassaan.
Korjattu kaksoiskirjaimet poistettaessa 10-näppäimistöllä.
```

### App Store (Indonesian, id)

```
Seret satu frasa ke frasa lain untuk membuat tumpukan.
Kini getaran keyboard bisa dimatikan.
Keyboard dan panduan mengikuti bahasa app.
Frasa baru langsung muncul di kategorinya.
Memperbaiki huruf ganda saat menghapus di keyboard 10 tombol.
```

### App Store (Norsk bokmål, nb)

```
Dra en frase over på en annen for å lage en stabel.
Nå kan du slå av tastaturvibrering.
Tastatur og veiledning følger appspråket.
Nye fraser vises straks i kategorien sin.
Rettet doble bokstaver ved sletting på 10-tastaturet.
```

### App Store (Dutch, nl)

```
Sleep een fragment op een ander om een stapel te maken.
Je kunt de toetsenbordtril nu uitzetten.
Toetsenbord en uitleg volgen de taal van de app.
Nieuwe fragmenten staan meteen in hun categorie.
Dubbele letters bij wissen op het 10-toetsenbord opgelost.
```

### App Store (Polish, pl)

```
Przeciągnij frazę na inną, aby utworzyć stos.
Wibracje klawiatury można już wyłączyć.
Klawiatura i poradnik używają języka aplikacji.
Nowe frazy od razu widać w ich kategorii.
Naprawiono podwójne litery przy usuwaniu na 10 klawiszach.
```

### App Store (Swedish, sv)

```
Dra en fras till en annan för att skapa en stapel.
Nu kan du stänga av tangentbordets vibration.
Tangentbord och guide följer appens språk.
Nya fraser syns direkt i sin kategori.
Åtgärdat dubbla bokstäver vid radering på 10-tangentbordet.
```

### App Store (Turkish, tr)

```
Bir ifadeyi diğerinin üzerine sürükleyip yığın yapın.
Klavye titreşimi artık kapatılabiliyor.
Klavye ve kılavuz uygulama dilini izliyor.
Yeni ifadeler hemen kendi kategorisinde görünüyor.
10 tuşlu klavyede silerken çift harf sorunu düzeltildi.
```

## 5.1.16

### 앱스토어 (한국어)

```
키보드가 조금 더 높아져 누르기 편해요.
다른 키보드를 켜 두지 않아도 키보드 높이가 늘 같아요.
키보드 아래 띠를 쓰는 법을 설정에서 알려 드려요.
글자가 한 번 더 들어가던 문제를 고쳤어요.
```

### App Store (English)

```
The keyboard is a bit taller and easier to tap.
Its height stays the same, with or without other keyboards.
Settings now explain how to use the strip below the keyboard.
Fixed a letter sometimes being typed twice.
```

### 앱스토어 (중국어 간체)

```
键盘稍微变高了，按起来更顺手。
无论是否添加其他键盘，键盘高度都保持一致。
设置里新增了用好键盘下方那一栏的方法。
修复了偶尔多输入一个字的问题。
```

### 앱스토어 (중국어 번체)

```
鍵盤稍微變高了，按起來更順手。
無論是否加入其他鍵盤，鍵盤高度都保持一致。
設定裡新增了善用鍵盤下方那一欄的方法。
修正了偶爾多輸入一個字的問題。
```

### 앱스토어 (러시아어)

```
Клавиатура стала чуть выше, по клавишам легче попадать.
Её высота не меняется, есть ли другие клавиатуры или нет.
В настройках появилась подсказка о нижней полосе клавиатуры.
Исправлено повторное появление последней буквы.
```

### App Store (Japanese, ja)

```
キーボードが少し高くなり、押しやすくなりました。
ほかのキーボードの有無に関係なく、高さがいつも同じです。
キーボード下の帯の使い方を設定で案内します。
文字が二重に入力されることがある問題を直しました。
```

### App Store (Spanish, es-MX)

```
El teclado es un poco más alto y más cómodo.
Su altura es la misma, tengas o no otros teclados.
Ajustes ahora explica cómo usar la franja inferior.
Corregimos una letra que a veces se escribía dos veces.
```

### App Store (German, de-DE)

```
Die Tastatur ist etwas höher und leichter zu treffen.
Ihre Höhe bleibt gleich, mit oder ohne andere Tastaturen.
Die Einstellungen erklären jetzt die Leiste darunter.
Ein Buchstabe wird nicht mehr doppelt eingegeben.
```

### App Store (Thai, th)

```
คีย์บอร์ดสูงขึ้นเล็กน้อย กดง่ายขึ้น
ความสูงคงเดิมเสมอ ไม่ว่าจะมีคีย์บอร์ดอื่นหรือไม่
ในการตั้งค่ามีวิธีใช้แถบใต้คีย์บอร์ดแล้ว
แก้ปัญหาตัวอักษรถูกพิมพ์ซ้ำ
```

### App Store (Vietnamese, vi)

```
Bàn phím cao hơn một chút, dễ bấm hơn.
Chiều cao luôn như nhau, dù có bàn phím khác hay không.
Cài đặt nay hướng dẫn cách dùng dải bên dưới bàn phím.
Đã sửa lỗi đôi khi một chữ bị gõ hai lần.
```

### App Store (French, fr-FR)

```
Le clavier est un peu plus haut et plus facile à taper.
Sa hauteur reste la même, avec ou sans autres claviers.
Les réglages expliquent la bande sous le clavier.
Une lettre n’est plus saisie deux fois.
```

### App Store (Italian, it)

```
La tastiera è un po’ più alta e più comoda.
L’altezza resta uguale, con o senza altre tastiere.
Le impostazioni spiegano come usare la striscia in basso.
Risolto il problema di una lettera inserita due volte.
```

### App Store (Portuguese, pt-BR)

```
O teclado ficou um pouco mais alto e fácil de tocar.
A altura é sempre a mesma, com ou sem outros teclados.
Os ajustes explicam como usar a faixa abaixo do teclado.
Corrigimos uma letra que às vezes saía duas vezes.
```

### App Store (Czech, cs)

```
Klávesnice je o něco vyšší a lépe se na ní píše.
Její výška je stejná, ať máte jiné klávesnice, nebo ne.
Nastavení vysvětluje, jak využít pruh pod klávesnicí.
Opravili jsme občasné zdvojení písmene.
```

### App Store (Danish, da)

```
Tastaturet er lidt højere og nemmere at ramme.
Højden er den samme, med eller uden andre tastaturer.
Indstillinger forklarer, hvordan du bruger bjælken nederst.
Et bogstav bliver ikke længere skrevet to gange.
```

### App Store (Greek, el)

```
Το πληκτρολόγιο είναι λίγο ψηλότερο και πιο άνετο.
Το ύψος μένει ίδιο, με ή χωρίς άλλα πληκτρολόγια.
Οι ρυθμίσεις εξηγούν τη λωρίδα κάτω από το πληκτρολόγιο.
Διορθώθηκε ένα γράμμα που γραφόταν δύο φορές.
```

### App Store (Finnish, fi)

```
Näppäimistö on hieman korkeampi ja helpompi käyttää.
Korkeus pysyy samana, oli muita näppäimistöjä tai ei.
Asetukset kertovat, miten alapalkkia voi käyttää.
Korjattu kirjain, joka joskus tuli kahdesti.
```

### App Store (Indonesian, id)

```
Keyboard sedikit lebih tinggi dan lebih mudah diketuk.
Tingginya selalu sama, ada atau tidak keyboard lain.
Pengaturan kini menjelaskan cara memakai strip di bawahnya.
Memperbaiki huruf yang kadang terketik dua kali.
```

### App Store (Norsk bokmål, nb)

```
Tastaturet er litt høyere og lettere å treffe.
Høyden er den samme, med eller uten andre tastaturer.
Innstillinger forklarer hvordan du bruker feltet nederst.
En bokstav blir ikke lenger skrevet to ganger.
```

### App Store (Dutch, nl)

```
Het toetsenbord is iets hoger en makkelijker te raken.
De hoogte blijft gelijk, met of zonder andere toetsenborden.
Instellingen leggen uit hoe je de balk eronder gebruikt.
Een letter wordt niet meer dubbel getypt.
```

### App Store (Polish, pl)

```
Klawiatura jest nieco wyższa i wygodniejsza.
Jej wysokość jest stała, z innymi klawiaturami lub bez.
Ustawienia wyjaśniają, jak używać paska pod klawiaturą.
Naprawiono podwójne wpisywanie litery.
```

### App Store (Swedish, sv)

```
Tangentbordet är lite högre och lättare att träffa.
Höjden är densamma, med eller utan andra tangentbord.
Inställningar förklarar hur du använder fältet längst ned.
En bokstav skrivs inte längre två gånger.
```

### App Store (Turkish, tr)

```
Klavye biraz daha uzun ve basması daha kolay.
Başka klavye olsa da olmasa da yüksekliği hep aynı.
Ayarlar, klavyenin altındaki şeridin kullanımını anlatıyor.
Bir harfin bazen iki kez yazılması düzeltildi.
```

## 5.1.15

### 앱스토어 (한국어)

```
요금제가 무료, Plus, Pro 세 가지로 정리됐어요.
Plus와 Pro는 연 구독과 평생 중에 고를 수 있어요.
구독 중이면 언제든 평생으로 바꿀 수 있어요.
모든 앱을 평생 여는 언제나 평생 패스가 생겼어요.
펼친 iPhone Duo에서 새 단축어와 수정이 오른쪽 화면에 열려요.
```

### App Store (English)

```
Plans are now simply Free, Plus and Pro.
Choose yearly or lifetime for Plus and Pro.
Subscribers can switch to lifetime anytime.
A new Forever Pass unlocks all our apps for life.
On an unfolded iPhone Duo, new and edited snippets open on the right side.
```

### 앱스토어 (중국어 간체)

```
方案整理为免费、Plus 和 Pro 三种。
Plus 和 Pro 可选年订阅或终身买断。
订阅中也能随时改为终身买断。
新增永久通行证，所有应用终身解锁。
在展开的 iPhone Duo 上，新建和编辑短语会在右侧打开。
```

### 앱스토어 (중국어 번체)

```
方案整理為免費、Plus 和 Pro 三種。
Plus 和 Pro 可選年訂閱或終身買斷。
訂閱中也能隨時改為終身買斷。
新增永久通行證，所有 App 終身解鎖。
在展開的 iPhone Duo 上，新增和編輯短語會在右側打開。
```

### 앱스토어 (러시아어)

```
Тарифы теперь простые: Free, Plus и Pro.
Plus и Pro можно взять на год или навсегда.
Подписку легко заменить покупкой навсегда.
Новый вечный пропуск открывает все наши приложения.
На развёрнутом iPhone Duo новые и изменяемые фразы открываются справа.
```

### App Store (Japanese, ja)

```
プランが無料、Plus、Proの3つになりました。
PlusとProは年額か買い切りを選べます。
サブスク中でもいつでも買い切りに切り替えられます。
すべてのアプリがずっと使える永久パスが登場しました。
開いた iPhone Duo では、定型文の作成と編集が右側に開きます。
```

### App Store (Spanish, es-MX)

```
Los planes ahora son Gratis, Plus y Pro.
Elige Plus o Pro anual o de por vida.
Si tienes suscripción, cámbiate a de por vida cuando quieras.
Nuevo pase de por vida para todas nuestras apps.
En un iPhone Duo abierto, crear y editar frases se abre en el lado derecho.
```

### App Store (German, de-DE)

```
Die Tarife heißen jetzt Kostenlos, Plus und Pro.
Plus und Pro gibt es als Jahresabo oder einmalig.
Im Abo kannst du jederzeit auf einmalig wechseln.
Ein neuer Pass schaltet alle unsere Apps dauerhaft frei.
Auf einem aufgeklappten iPhone Duo öffnen sich neue und bearbeitete Textbausteine rechts.
```

### App Store (Thai, th)

```
แพ็กเกจจัดใหม่เป็น ฟรี Plus และ Pro
เลือก Plus และ Pro แบบรายปีหรือซื้อขาดได้
สมาชิกรายปีเปลี่ยนเป็นแบบซื้อขาดได้ทุกเมื่อ
มีบัตรผ่านตลอดชีพใหม่ ปลดล็อกทุกแอปของเรา
บน iPhone Duo ที่กางออก การสร้างและแก้ไขข้อความด่วนจะเปิดทางขวา
```

### App Store (Vietnamese, vi)

```
Các gói nay gọn lại thành Miễn phí, Plus và Pro.
Plus và Pro có gói năm hoặc trọn đời.
Đang đăng ký vẫn chuyển sang trọn đời lúc nào cũng được.
Thẻ trọn đời mới mở khóa mọi ứng dụng của chúng tôi.
Trên iPhone Duo mở ra, tạo và sửa cụm từ mở ở bên phải.
```

### App Store (French, fr-FR)

```
Les formules sont désormais Gratuit, Plus et Pro.
Plus et Pro existent en annuel ou à vie.
Abonné, vous pouvez passer à vie à tout moment.
Nouveau pass à vie pour toutes nos apps.
Sur un iPhone Duo déplié, créer et modifier une phrase s’ouvre à droite.
```

### App Store (Italian, it)

```
I piani ora sono Gratis, Plus e Pro.
Scegli Plus o Pro annuale oppure a vita.
Se sei abbonato puoi passare a vita quando vuoi.
Nuovo pass a vita per tutte le nostre app.
Su un iPhone Duo aperto, creare e modificare frasi si apre a destra.
```

### App Store (Portuguese, pt-BR)

```
Os planos agora são Grátis, Plus e Pro.
Escolha Plus ou Pro anual ou vitalício.
Assinantes podem mudar para vitalício quando quiserem.
Novo passe vitalício para todos os nossos apps.
Em um iPhone Duo aberto, criar e editar frases abre do lado direito.
```

### App Store (Czech, cs)

```
Tarify jsou nově Zdarma, Plus a Pro.
Plus i Pro můžete mít na rok nebo navždy.
Předplatné můžete kdykoli změnit na doživotní.
Nová doživotní propustka odemkne všechny naše aplikace.
Na rozloženém iPhonu Duo se nové a upravované fráze otevírají vpravo.
```

### App Store (Danish, da)

```
Abonnementerne er nu Gratis, Plus og Pro.
Vælg Plus eller Pro årligt eller for livet.
Abonnenter kan skifte til livstid når som helst.
Nyt livstidspas åbner alle vores apps.
På en udfoldet iPhone Duo åbner nye og redigerede fraser i højre side.
```

### App Store (Greek, el)

```
Τα πακέτα είναι πλέον Δωρεάν, Plus και Pro.
Επιλέξτε Plus ή Pro ετήσια ή εφάπαξ.
Οι συνδρομητές περνούν σε εφάπαξ όποτε θέλουν.
Νέο ισόβιο πάσο για όλες τις εφαρμογές μας.
Σε ανοιχτό iPhone Duo, η δημιουργία και η επεξεργασία φράσεων ανοίγει δεξιά.
```

### App Store (Finnish, fi)

```
Tilaukset ovat nyt Ilmainen, Plus ja Pro.
Plus ja Pro ovat saatavilla vuodeksi tai pysyvästi.
Tilaajana voit vaihtaa pysyvään milloin vain.
Uusi ikuinen passi avaa kaikki sovelluksemme.
Avatussa iPhone Duossa fraasin luonti ja muokkaus avautuvat oikealle.
```

### App Store (Indonesian, id)

```
Paket kini jadi Gratis, Plus, dan Pro.
Pilih Plus atau Pro tahunan atau seumur hidup.
Pelanggan bisa beralih ke seumur hidup kapan saja.
Pass seumur hidup baru membuka semua aplikasi kami.
Di iPhone Duo yang dibuka, membuat dan mengedit frasa terbuka di sisi kanan.
```

### App Store (Norsk bokmål, nb)

```
Abonnementene heter nå Gratis, Plus og Pro.
Velg Plus eller Pro årlig eller for livet.
Abonnenter kan bytte til livstid når som helst.
Nytt livstidspass åpner alle appene våre.
På en utbrettet iPhone Duo åpnes nye og redigerte fraser på høyre side.
```

### App Store (Dutch, nl)

```
De abonnementen zijn nu Gratis, Plus en Pro.
Kies Plus of Pro per jaar of levenslang.
Abonnees kunnen altijd overstappen naar levenslang.
Nieuwe levenslange pas opent al onze apps.
Op een opengevouwen iPhone Duo openen nieuwe en bewerkte fragmenten aan de rechterkant.
```

### App Store (Polish, pl)

```
Plany to teraz Darmowy, Plus i Pro.
Plus i Pro kupisz na rok lub na zawsze.
Subskrypcję możesz w każdej chwili zamienić na dożywotnią.
Nowa dożywotnia przepustka otwiera wszystkie nasze aplikacje.
Na rozłożonym iPhonie Duo tworzenie i edycja fraz otwiera się po prawej.
```

### App Store (Swedish, sv)

```
Planerna heter nu Gratis, Plus och Pro.
Välj Plus eller Pro per år eller för alltid.
Prenumeranter kan byta till livstid när som helst.
Nytt livstidspass öppnar alla våra appar.
På en utfälld iPhone Duo öppnas nya och redigerade fraser till höger.
```

### App Store (Turkish, tr)

```
Planlar artık Ücretsiz, Plus ve Pro.
Plus ve Pro yıllık ya da ömür boyu alınabilir.
Abonelikten istediğiniz an ömür boyuna geçebilirsiniz.
Yeni ömür boyu geçiş tüm uygulamalarımızı açar.
Açık bir iPhone Duo’da ifade oluşturma ve düzenleme sağ tarafta açılır.
```

## 5.1.14

### 앱스토어 (한국어)

```
새로 설치하면 하얀 화면에서 하나씩 해 보며 시작해요.
필요한 기능은 쓸 때가 오면 그 자리에서 알려 드려요.
펼친 iPhone Duo에서 새 단축어와 수정이 오른쪽 화면에 열려요.
설정의 무료 안내와 Pro 화면이 다른 메뉴처럼 열려요.
지금 쓰시던 화면과 단축어는 그대로예요.
```

### App Store (English)

```
New installs start on a clean, simple screen you try step by step.
Features show up right when you need them.
On an unfolded iPhone Duo, new and edited snippets open on the right side.
The free plan and Pro screens in Settings open like every other menu.
Your current screens and snippets stay exactly as they are.
```

### 앱스토어 (중국어 간체)

```
新安装时从简洁的空白界面开始，一步步试着用。
需要的功能会在用到时当场告诉你。
在展开的 iPhone Duo 上，新建和编辑短语会在右侧打开。
设置里的免费说明和 Pro 页面像其他菜单一样打开。
你现在的界面和短语都保持不变。
```

### 앱스토어 (중국어 번체)

```
新安裝時從簡潔的空白畫面開始，一步步試著用。
需要的功能會在用到時當場告訴你。
在展開的 iPhone Duo 上，新增和編輯短語會在右側打開。
設定裡的免費說明和 Pro 頁面像其他選單一樣打開。
你現在的畫面和短語都保持不變。
```

### 앱스토어 (러시아어)

```
Новая установка начинается с чистого экрана, где всё пробуется по шагам.
Нужные функции появляются, когда они действительно нужны.
На развёрнутом iPhone Duo новые и изменяемые фразы открываются справа.
Экраны бесплатного режима и Pro в настройках открываются как обычные меню.
Ваши экраны и фразы остаются как были.
```

### App Store (Japanese, ja)

```
新しくインストールすると、まっさらな画面でひとつずつ試しながら始まります。
必要な機能は、使うときにその場でお知らせします。
開いた iPhone Duo では、定型文の作成と編集が右側に開きます。
設定の無料案内と Pro の画面がほかのメニューと同じように開きます。
今お使いの画面と定型文はそのままです。
```

### App Store (Spanish, es-MX)

```
Las instalaciones nuevas empiezan en una pantalla limpia que pruebas paso a paso.
Las funciones aparecen justo cuando las necesitas.
En un iPhone Duo abierto, crear y editar frases se abre en el lado derecho.
Las pantallas del plan gratis y de Pro en Ajustes se abren como cualquier otro menú.
Tus pantallas y frases actuales siguen igual.
```

### App Store (German, de-DE)

```
Neuinstallationen beginnen auf einem leeren, schlichten Bildschirm, Schritt für Schritt.
Funktionen erscheinen genau dann, wenn du sie brauchst.
Auf einem aufgeklappten iPhone Duo öffnen sich neue und bearbeitete Textbausteine rechts.
Die Seiten zur kostenlosen Nutzung und zu Pro in den Einstellungen öffnen sich wie jedes andere Menü.
Deine bisherigen Ansichten und Textbausteine bleiben, wie sie sind.
```

### App Store (Thai, th)

```
ติดตั้งใหม่จะเริ่มจากหน้าจอโล่ง ๆ ให้ลองทีละขั้น
ฟีเจอร์ที่ต้องใช้จะบอกตรงนั้นเมื่อถึงเวลาใช้
บน iPhone Duo ที่กางออก การสร้างและแก้ไขข้อความด่วนจะเปิดทางขวา
หน้าการใช้ฟรีและ Pro ในการตั้งค่าเปิดเหมือนเมนูอื่น
หน้าจอและข้อความด่วนที่ใช้อยู่ยังเหมือนเดิม
```

### App Store (Vietnamese, vi)

```
Cài mới sẽ bắt đầu từ màn hình trống, thử từng bước một.
Tính năng cần thiết sẽ được giới thiệu đúng lúc bạn cần.
Trên iPhone Duo mở ra, tạo và sửa cụm từ mở ở bên phải.
Màn hình dùng miễn phí và Pro trong Cài đặt mở như các menu khác.
Màn hình và cụm từ bạn đang dùng vẫn giữ nguyên.
```

### App Store (French, fr-FR)

```
Une nouvelle installation commence sur un écran vierge, à essayer pas à pas.
Les fonctions apparaissent au moment où vous en avez besoin.
Sur un iPhone Duo déplié, créer et modifier une phrase s’ouvre à droite.
Les écrans de l’usage gratuit et de Pro dans Réglages s’ouvrent comme les autres menus.
Vos écrans et vos phrases restent tels quels.
```

### App Store (Italian, it)

```
Le nuove installazioni partono da uno schermo pulito da provare passo dopo passo.
Le funzioni compaiono proprio quando ti servono.
Su un iPhone Duo aperto, creare e modificare frasi si apre a destra.
Le schermate dell’uso gratuito e di Pro in Impostazioni si aprono come gli altri menu.
Le tue schermate e frasi restano come sono.
```

### App Store (Portuguese, pt-BR)

```
Instalações novas começam em uma tela limpa, para testar passo a passo.
Os recursos aparecem bem na hora em que você precisa.
Em um iPhone Duo aberto, criar e editar frases abre do lado direito.
As telas do uso grátis e do Pro em Ajustes abrem como qualquer outro menu.
Suas telas e frases atuais continuam iguais.
```

### App Store (Czech, cs)

```
Nová instalace začíná na čisté obrazovce, kde si vše vyzkoušíte krok za krokem.
Funkce se objeví právě ve chvíli, kdy je potřebujete.
Na rozloženém iPhonu Duo se nové a upravované fráze otevírají vpravo.
Obrazovky bezplatného používání a Pro v Nastavení se otevírají jako ostatní nabídky.
Vaše obrazovky a fráze zůstávají beze změny.
```

### App Store (Danish, da)

```
Nye installationer starter på en ren skærm, du prøver trin for trin.
Funktioner dukker op, lige når du har brug for dem.
På en udfoldet iPhone Duo åbner nye og redigerede fraser i højre side.
Skærmene for gratis brug og Pro i Indstillinger åbner som alle andre menuer.
Dine nuværende skærme og fraser er uændrede.
```

### App Store (Greek, el)

```
Οι νέες εγκαταστάσεις ξεκινούν από μια καθαρή οθόνη που δοκιμάζετε βήμα βήμα.
Οι λειτουργίες εμφανίζονται τη στιγμή που τις χρειάζεστε.
Σε ανοιχτό iPhone Duo, η δημιουργία και η επεξεργασία φράσεων ανοίγει δεξιά.
Οι οθόνες δωρεάν χρήσης και Pro στις Ρυθμίσεις ανοίγουν όπως τα άλλα μενού.
Οι οθόνες και οι φράσεις σας μένουν όπως ήταν.
```

### App Store (Finnish, fi)

```
Uusi asennus alkaa tyhjältä näytöltä, jolla kokeilet asiat askel kerrallaan.
Toiminnot tulevat esiin juuri silloin, kun tarvitset niitä.
Avatussa iPhone Duossa fraasin luonti ja muokkaus avautuvat oikealle.
Ilmaisen käytön ja Pron näkymät avautuvat asetuksissa kuten muutkin valikot.
Nykyiset näkymäsi ja fraasisi pysyvät ennallaan.
```

### App Store (Indonesian, id)

```
Instalasi baru dimulai dari layar bersih yang dicoba langkah demi langkah.
Fitur muncul tepat saat Anda membutuhkannya.
Di iPhone Duo yang dibuka, membuat dan mengedit frasa terbuka di sisi kanan.
Layar penggunaan gratis dan Pro di Pengaturan terbuka seperti menu lainnya.
Layar dan frasa yang Anda pakai sekarang tetap sama.
```

### App Store (Norsk bokmål, nb)

```
Nye installasjoner starter på en ren skjerm du prøver steg for steg.
Funksjoner dukker opp akkurat når du trenger dem.
På en utbrettet iPhone Duo åpnes nye og redigerte fraser på høyre side.
Skjermene for gratis bruk og Pro i Innstillinger åpnes som andre menyer.
Skjermene og frasene du bruker nå, er som før.
```

### App Store (Dutch, nl)

```
Nieuwe installaties beginnen op een leeg scherm dat je stap voor stap probeert.
Functies verschijnen precies wanneer je ze nodig hebt.
Op een opengevouwen iPhone Duo openen nieuwe en bewerkte fragmenten aan de rechterkant.
De schermen voor gratis gebruik en Pro in Instellingen openen zoals elk ander menu.
Je huidige schermen en fragmenten blijven zoals ze zijn.
```

### App Store (Polish, pl)

```
Nowa instalacja zaczyna się od czystego ekranu, który poznajesz krok po kroku.
Funkcje pojawiają się wtedy, gdy ich potrzebujesz.
Na rozłożonym iPhonie Duo tworzenie i edycja fraz otwiera się po prawej.
Ekrany darmowego korzystania i Pro w Ustawieniach otwierają się jak inne menu.
Twoje obecne ekrany i frazy zostają bez zmian.
```

### App Store (Swedish, sv)

```
Nya installationer börjar på en ren skärm som du provar steg för steg.
Funktioner dyker upp precis när du behöver dem.
På en utfälld iPhone Duo öppnas nya och redigerade fraser till höger.
Skärmarna för gratis användning och Pro i Inställningar öppnas som andra menyer.
Dina nuvarande skärmar och fraser är oförändrade.
```

### App Store (Turkish, tr)

```
Yeni kurulumlar, adım adım denediğiniz sade bir ekranla başlar.
Özellikler tam ihtiyaç duyduğunuz anda karşınıza çıkar.
Açık bir iPhone Duo’da ifade oluşturma ve düzenleme sağ tarafta açılır.
Ayarlar’daki ücretsiz kullanım ve Pro ekranları diğer menüler gibi açılır.
Şu anki ekranlarınız ve ifadeleriniz olduğu gibi kalır.
```

## 5.1.13

### 앱스토어 (한국어)

```
키보드가 iPhone 기본 키보드와 같은 모양이 됐어요.
천지인도 iPhone과 같은 배열로 바뀌었어요.
단축어를 넣으면 쓰던 키보드로 돌아가요.
처음 쓰는 화면이 한결 가벼워졌어요.
전체 접근을 켜고 오면 바로 확인돼요.
```

### App Store (English)

```
The keyboard now looks just like the iPhone keyboard.
The Korean Cheonjiin layout now matches iPhone.
After a snippet, you're back on your own keyboard.
Getting started feels lighter and calmer.
Full Access is confirmed as soon as you come back.
```

### 앱스토어 (중국어 간체)

```
键盘外观现在与 iPhone 自带键盘一致。
韩文天地人布局也与 iPhone 相同。
输入短语后，会切回你原来的键盘。
初次使用的界面更简洁了。
打开完全访问后返回，立即就能确认。
```

### 앱스토어 (중국어 번체)

```
鍵盤外觀現在與 iPhone 內建鍵盤一致。
韓文天地人配置也與 iPhone 相同。
輸入短語後，會切回你原本的鍵盤。
初次使用的畫面更簡潔了。
開啟完整取用後返回，立即就能確認。
```

### 앱스토어 (러시아어)

```
Клавиатура теперь выглядит как стандартная на iPhone.
Корейская раскладка Чхонджиин теперь как на iPhone.
После вставки фразы вернётся ваша клавиатура.
Первые шаги стали проще и спокойнее.
Полный доступ виден сразу, как только вы вернётесь.
```

### App Store (Japanese, ja)

```
キーボードがiPhone標準と同じ見た目になりました。
韓国語の天地人もiPhoneと同じ配列になりました。
定型文を入力すると、元のキーボードに戻ります。
はじめての画面がすっきりしました。
フルアクセスをオンにして戻ると、すぐに反映されます。
```

### App Store (Spanish, es-MX)

```
El teclado ahora se ve igual que el del iPhone.
La distribución coreana Cheonjiin ya es como en iPhone.
Al insertar una frase, vuelves a tu teclado.
Empezar es más sencillo y tranquilo.
El acceso total se confirma en cuanto regresas.
```

### App Store (German, de-DE)

```
Die Tastatur sieht jetzt aus wie die iPhone-Tastatur.
Das koreanische Cheonjiin-Layout entspricht dem iPhone.
Nach einem Textbaustein bist du wieder auf deiner Tastatur.
Der Einstieg ist schlichter und ruhiger.
Vollzugriff wird sofort erkannt, wenn du zurückkommst.
```

### App Store (Thai, th)

```
แป้นพิมพ์หน้าตาเหมือนแป้นพิมพ์ของ iPhone แล้ว
แป้นพิมพ์เกาหลีเชียนจีจัดวางแบบเดียวกับ iPhone
ใส่ข้อความด่วนแล้วจะกลับไปที่แป้นพิมพ์เดิม
หน้าจอเริ่มต้นใช้งานเรียบง่ายขึ้น
เปิดการเข้าถึงทั้งหมดแล้วกลับมา จะเห็นผลทันที
```

### App Store (Vietnamese, vi)

```
Bàn phím giờ trông giống hệt bàn phím iPhone.
Bố cục Cheonjiin tiếng Hàn nay giống trên iPhone.
Chèn cụm từ xong, bạn quay lại bàn phím của mình.
Màn hình bắt đầu gọn gàng và nhẹ nhàng hơn.
Bật truy cập đầy đủ rồi quay lại là được xác nhận ngay.
```

### App Store (French, fr-FR)

```
Le clavier ressemble désormais à celui de l’iPhone.
La disposition coréenne Cheonjiin est comme sur iPhone.
Après une phrase, vous revenez à votre clavier.
Les premiers pas sont plus simples et plus calmes.
L’accès complet est confirmé dès votre retour.
```

### App Store (Italian, it)

```
La tastiera ora è identica a quella di iPhone.
Il layout coreano Cheonjiin ora è come su iPhone.
Dopo una frase torni alla tua tastiera.
I primi passi sono più semplici e tranquilli.
L’accesso completo viene confermato appena torni.
```

### App Store (Portuguese, pt-BR)

```
O teclado agora é igual ao teclado do iPhone.
O layout coreano Cheonjiin agora é como no iPhone.
Depois de inserir uma frase, você volta ao seu teclado.
Começar a usar ficou mais simples e tranquilo.
O acesso total é confirmado assim que você volta.
```

### App Store (Czech, cs)

```
Klávesnice teď vypadá stejně jako na iPhonu.
Korejské rozložení Cheonjiin je teď jako na iPhonu.
Po vložení fráze se vrátíte ke své klávesnici.
Začátky jsou jednodušší a klidnější.
Plný přístup se potvrdí hned po návratu.
```

### App Store (Danish, da)

```
Tastaturet ligner nu iPhones eget tastatur.
Det koreanske Cheonjiin-layout er nu som på iPhone.
Når du har indsat en frase, er du tilbage på dit tastatur.
Det er blevet enklere og roligere at komme i gang.
Fuld adgang bekræftes, så snart du kommer tilbage.
```

### App Store (Greek, el)

```
Το πληκτρολόγιο μοιάζει πλέον με αυτό του iPhone.
Η κορεατική διάταξη Τσεονζίν είναι πλέον όπως στο iPhone.
Μετά από μια φράση επιστρέφετε στο πληκτρολόγιό σας.
Τα πρώτα βήματα είναι πιο απλά και πιο ήρεμα.
Η πλήρης πρόσβαση επιβεβαιώνεται μόλις επιστρέψετε.
```

### App Store (Finnish, fi)

```
Näppäimistö näyttää nyt samalta kuin iPhonen oma.
Korealainen Cheonjiin-asettelu on nyt kuin iPhonessa.
Fraasin jälkeen palaat omaan näppäimistöösi.
Alkuun pääsee nyt helpommin ja rauhallisemmin.
Täysi käyttö vahvistuu heti, kun palaat.
```

### App Store (Indonesian, id)

```
Papan ketik kini tampak sama seperti papan ketik iPhone.
Tata letak Cheonjiin Korea kini sama seperti di iPhone.
Setelah memasukkan frasa, Anda kembali ke papan ketik Anda.
Langkah awal kini lebih sederhana dan tenang.
Akses Penuh langsung terkonfirmasi begitu Anda kembali.
```

### App Store (Norsk bokmål, nb)

```
Tastaturet ser nå ut akkurat som iPhone-tastaturet.
Den koreanske Cheonjiin-layouten er nå som på iPhone.
Etter en frase er du tilbake på ditt eget tastatur.
Det er blitt enklere og roligere å komme i gang.
Full tilgang bekreftes med en gang du kommer tilbake.
```

### App Store (Dutch, nl)

```
Het toetsenbord ziet er nu uit als dat van de iPhone.
De Koreaanse Cheonjiin-indeling is nu zoals op iPhone.
Na een fragment ben je terug op je eigen toetsenbord.
Beginnen is eenvoudiger en rustiger geworden.
Volledige toegang wordt bevestigd zodra je terugkomt.
```

### App Store (Polish, pl)

```
Klawiatura wygląda teraz jak klawiatura iPhone’a.
Koreański układ Cheonjiin jest teraz jak na iPhonie.
Po wstawieniu frazy wracasz do swojej klawiatury.
Pierwsze kroki są prostsze i spokojniejsze.
Pełny dostęp jest potwierdzany zaraz po powrocie.
```

### App Store (Swedish, sv)

```
Tangentbordet ser nu ut precis som iPhones.
Den koreanska Cheonjiin-layouten är nu som på iPhone.
Efter en fras är du tillbaka på ditt eget tangentbord.
Det har blivit enklare och lugnare att komma igång.
Full åtkomst bekräftas så fort du kommer tillbaka.
```

### App Store (Turkish, tr)

```
Klavye artık iPhone klavyesiyle aynı görünüyor.
Korece Cheonjiin düzeni artık iPhone’daki gibi.
Bir ifade ekledikten sonra kendi klavyenize dönersiniz.
Başlangıç ekranları daha sade ve sakin.
Tam erişim, geri döndüğünüz anda onaylanır.
```

## 5.1.12

### 앱스토어 (한국어)

```
Plus와 Pro 중 나에게 맞는 것을 고를 수 있어요.
복사하고 버튼 한 번이면 키보드에 담겨요.
키보드에 지우기 키가 늘 보여요.
키보드에서 템플릿 값을 앱으로 가서 바로 더해요.
전체 접근이 꺼져 있으면 켜는 법을 알려 드려요.
```

### App Store (English)

```
Choose between Plus and Pro.
Copy, then save it with one button.
The delete key is now always on the keyboard.
Add template values right from the keyboard.
We show you how to turn on Full Access.
```

### 앱스토어 (중국어 간체)

```
现在可以在 Plus 和 Pro 之间选择。
复制后按一下按钮，就能放进键盘。
键盘上始终显示删除键。
在键盘上可直接跳到 App 添加模板值。
未开启完全访问时，会告诉你如何开启。
```

### 앱스토어 (중국어 번체)

```
現在可以在 Plus 和 Pro 之間選擇。
複製後按一下按鈕，就能放進鍵盤。
鍵盤上始終顯示刪除鍵。
在鍵盤上可直接跳到 App 新增範本值。
未開啟完整取用時，會告訴你如何開啟。
```

### 앱스토어 (러시아어)

```
Теперь можно выбрать Plus или Pro.
Копируйте и сохраняйте одной кнопкой.
Клавиша удаления всегда на клавиатуре.
Добавляйте значения шаблонов прямо с клавиатуры.
Подскажем, как включить полный доступ.
```

### App Store (Japanese, ja)

```
PlusとProから選べるようになりました。
コピーしてボタンひとつでキーボードへ。
削除キーがいつもキーボードに表示されます。
キーボードからアプリでテンプレート値を追加。
フルアクセスを有効にする方法をご案内します。
```

### App Store (Spanish, es-MX)

```
Ahora puedes elegir entre Plus y Pro.
Copia y guárdalo con un solo botón.
La tecla de borrar siempre está a la vista.
Agrega valores de plantilla desde el teclado.
Te mostramos cómo activar el acceso total.
```

### App Store (German, de-DE)

```
Wähle jetzt zwischen Plus und Pro.
Kopieren und per Taste ablegen.
Die Löschtaste ist immer sichtbar.
Vorlagenwerte direkt von der Tastatur ergänzen.
Wir zeigen, wie du vollen Zugriff aktivierst.
```

### App Store (Thai, th)

```
เลือกได้ระหว่าง Plus และ Pro
คัดลอกแล้วกดปุ่มเดียว เก็บไว้บนแป้นพิมพ์
ปุ่มลบแสดงบนแป้นพิมพ์ตลอดเวลา
เพิ่มค่าเทมเพลตในแอปได้จากแป้นพิมพ์
แนะนำวิธีเปิดการเข้าถึงแบบเต็ม
```

### App Store (Vietnamese, vi)

```
Giờ bạn có thể chọn Plus hoặc Pro.
Sao chép và lưu bằng một nút.
Phím xóa luôn hiện trên bàn phím.
Thêm giá trị mẫu trong ứng dụng từ bàn phím.
Hướng dẫn bật Cho phép truy cập đầy đủ.
```

### App Store (French, fr-FR)

```
Choisissez entre Plus et Pro.
Copiez et gardez d'un seul bouton.
La touche Effacer est toujours visible.
Ajoutez des valeurs de modèle depuis le clavier.
On vous montre comment activer l’accès complet.
```

### App Store (Italian, it)

```
Ora puoi scegliere tra Plus e Pro.
Copia e salva con un solo tasto.
Il tasto Cancella è sempre visibile.
Aggiungi valori ai modelli dalla tastiera.
Ti mostriamo come attivare l’accesso completo.
```

### App Store (Portuguese, pt-BR)

```
Agora você escolhe entre Plus e Pro.
Copie e guarde com um só botão.
A tecla de apagar fica sempre visível.
Adicione valores de modelo a partir do teclado.
Mostramos como ativar o acesso total.
```

### App Store (Czech, cs)

```
Nově si vyberete mezi Plus a Pro.
Zkopírujte a uložte jedním tlačítkem.
Klávesa mazání je vždy na klávesnici.
Hodnoty šablon přidáte přímo z klávesnice.
Ukážeme vám, jak zapnout plný přístup.
```

### App Store (Danish, da)

```
Vælg nu mellem Plus og Pro.
Kopiér og gem med ét tryk.
Slettetasten er altid på tastaturet.
Tilføj skabelonværdier direkte fra tastaturet.
Vi viser dig, hvordan du slår fuld adgang til.
```

### App Store (Greek, el)

```
Επιλέξτε ανάμεσα σε Plus και Pro.
Αντέγραψε και κράτα το με ένα κουμπί.
Το πλήκτρο διαγραφής φαίνεται πάντα.
Προσθέστε τιμές προτύπων από το πληκτρολόγιο.
Σας δείχνουμε πώς ενεργοποιείτε πλήρη πρόσβαση.
```

### App Store (Finnish, fi)

```
Valitse nyt Plus tai Pro.
Kopioi ja tallenna yhdellä napilla.
Poistonäppäin näkyy aina näppäimistöllä.
Lisää pohjien arvoja suoraan näppäimistöltä.
Neuvomme, miten täysi käyttöoikeus kytketään.
```

### App Store (Indonesian, id)

```
Kini bisa pilih Plus atau Pro.
Salin, lalu simpan dengan satu tombol.
Tombol hapus selalu tampil di keyboard.
Tambah nilai template dari keyboard.
Kami tunjukkan cara mengaktifkan Akses Penuh.
```

### App Store (Norsk bokmål, nb)

```
Velg nå mellom Plus og Pro.
Kopier og lagre med ett trykk.
Slettetasten er alltid på tastaturet.
Legg til malverdier rett fra tastaturet.
Vi viser deg hvordan du slår på full tilgang.
```

### App Store (Dutch, nl)

```
Kies nu tussen Plus en Pro.
Kopieer en bewaar met één knop.
De wistoets staat altijd op het toetsenbord.
Voeg sjabloonwaarden toe vanaf het toetsenbord.
We laten zien hoe je volledige toegang aanzet.
```

### App Store (Polish, pl)

```
Teraz wybierzesz między Plus a Pro.
Skopiuj i zapisz jednym przyciskiem.
Klawisz usuwania jest zawsze widoczny.
Dodawaj wartości szablonów z klawiatury.
Pokażemy, jak włączyć pełny dostęp.
```

### App Store (Swedish, sv)

```
Välj nu mellan Plus och Pro.
Kopiera och spara med en knapp.
Raderingstangenten syns alltid.
Lägg till mallvärden direkt från tangentbordet.
Vi visar hur du slår på full åtkomst.
```

### App Store (Turkish, tr)

```
Artık Plus ve Pro arasında seçim yapın.
Kopyalayın, tek tuşla klavyeye kaydedin.
Silme tuşu her zaman klavyede görünür.
Şablon değerlerini klavyeden ekleyin.
Tam Erişimi nasıl açacağınızı gösteriyoruz.
```

## 5.1.11

### 앱스토어 (한국어)

```
최근 탭에 복사한 글이 저절로 쌓여요.
최근 항목은 왼쪽으로 밀어서 지울 수 있어요.
카드번호, 여권번호를 맞는 모양으로 적어 줘요.
템플릿 값을 고르다가 바로 새 값을 더해요.
```

### App Store (English)

```
Copied text now appears in Recent.
Swipe left to delete a recent item.
Card and passport numbers auto-format.
Add new template values on the spot.
```

### 앱스토어 (중국어 간체)

```
复制的内容会自动出现在“最近”中。
在最近项目上左滑即可删除。
卡号、护照号会自动排成正确格式。
选择模板值时可直接添加新值。
```

### 앱스토어 (중국어 번체)

```
複製的內容會自動出現在「最近」中。
在最近項目上左滑即可刪除。
卡號、護照號碼會自動排成正確格式。
選擇範本值時可直接新增新值。
```

### 앱스토어 (러시아어)

```
Скопированное теперь появляется в «Недавних».
Смахните влево, чтобы удалить запись.
Номера карт и паспортов форматируются сами.
Новое значение шаблона можно добавить сразу.
```

### App Store (Japanese, ja)

```
コピーした内容が「最近」に自動でたまります。
最近の項目は左にスワイプして削除できます。
カード番号やパスポート番号を正しい形に整えます。
テンプレートの値を選ぶときに新しい値を追加できます。
```

### App Store (Spanish, es-MX)

```
Lo que copias ya aparece en Recientes.
Desliza a la izquierda para borrar un reciente.
Tarjetas y pasaportes se formatean solos.
Agrega un valor nuevo desde la plantilla.
```

### App Store (German, de-DE)

```
Kopierte Texte erscheinen jetzt unter „Zuletzt“.
Nach links wischen löscht einen Eintrag.
Karten- und Passnummern werden richtig formatiert.
Neue Vorlagenwerte direkt hinzufügen.
```

### App Store (Thai, th)

```
ข้อความที่คัดลอกจะแสดงในแท็บล่าสุดทันที
ปัดซ้ายเพื่อลบรายการล่าสุดได้
เลขบัตรและหนังสือเดินทางจัดรูปแบบให้อัตโนมัติ
เพิ่มค่าใหม่ได้ทันทีขณะเลือกค่าในเทมเพลต
```

### App Store (Vietnamese, vi)

```
Nội dung đã sao chép tự hiện trong Gần đây.
Vuốt sang trái để xóa một mục gần đây.
Số thẻ và số hộ chiếu tự định dạng đúng.
Thêm giá trị mới ngay khi chọn mẫu.
```

### App Store (French, fr-FR)

```
Ce que vous copiez apparaît dans Récents.
Balayez à gauche pour supprimer un élément.
Numéros de carte et de passeport bien formatés.
Ajoutez une valeur depuis le modèle.
```

### App Store (Italian, it)

```
Ciò che copi ora compare in Recenti.
Scorri a sinistra per eliminare un elemento.
Numeri di carta e passaporto formattati da soli.
Aggiungi un nuovo valore dal modello.
```

### App Store (Portuguese, pt-BR)

```
O que você copia agora aparece em Recentes.
Deslize para a esquerda para apagar um item.
Cartão e passaporte já saem formatados.
Adicione um novo valor direto no modelo.
```

### App Store (Czech, cs)

```
Zkopírovaný text se teď objeví v Nedávných.
Přejetím doleva položku smažete.
Čísla karet a pasů se naformátují sama.
Novou hodnotu šablony přidáte hned.
```

### App Store (Danish, da)

```
Det, du kopierer, vises nu under Seneste.
Stryg til venstre for at slette et element.
Kort- og pasnumre formateres automatisk.
Tilføj en ny værdi direkte fra skabelonen.
```

### App Store (Greek, el)

```
Ό,τι αντιγράφετε εμφανίζεται στα Πρόσφατα.
Σύρετε αριστερά για να διαγράψετε στοιχείο.
Κάρτες και διαβατήρια μορφοποιούνται σωστά.
Προσθέστε νέα τιμή από το πρότυπο.
```

### App Store (Finnish, fi)

```
Kopioimasi teksti näkyy nyt Viimeisimmissä.
Poista kohde pyyhkäisemällä vasemmalle.
Kortin- ja passinnumerot muotoillaan oikein.
Lisää uusi arvo suoraan mallista.
```

### App Store (Indonesian, id)

```
Teks yang disalin kini muncul di Terbaru.
Geser ke kiri untuk menghapus item.
Nomor kartu dan paspor diformat otomatis.
Tambah nilai baru langsung dari template.
```

### App Store (Norsk bokmål, nb)

```
Det du kopierer, vises nå under Nylige.
Sveip til venstre for å slette et element.
Kort- og passnumre formateres automatisk.
Legg til en ny verdi rett fra malen.
```

### App Store (Dutch, nl)

```
Wat je kopieert, staat nu bij Recent.
Veeg naar links om een item te verwijderen.
Kaart- en paspoortnummers netjes opgemaakt.
Voeg direct een nieuwe waarde toe.
```

### App Store (Polish, pl)

```
Skopiowany tekst pojawia się w Ostatnich.
Przesuń w lewo, aby usunąć element.
Numery kart i paszportów formatują się same.
Nową wartość dodasz prosto z szablonu.
```

### App Store (Swedish, sv)

```
Det du kopierar visas nu under Senaste.
Svep åt vänster för att radera ett objekt.
Kort- och passnummer formateras automatiskt.
Lägg till ett nytt värde direkt från mallen.
```

### App Store (Turkish, tr)

```
Kopyaladıklarınız artık Son Kullanılanlar'da.
Bir öğeyi silmek için sola kaydırın.
Kart ve pasaport numaraları kendiliğinden biçimlenir.
Şablondan hemen yeni bir değer ekleyin.
```

## 5.1.10

### 앱스토어 (한국어)

```
키보드가 열리다 꺼지던 문제를 고쳤어요.
키보드가 더 빨리 뜨고 부드럽게 움직여요.
사진을 넣은 단축어가 공간을 덜 차지해요.
폴란드어, 튀르키예어 등 10개 언어를 새로 지원해요.
예시 문구가 이제 쓰는 언어로 나와요.
```

### App Store (English)

```
Fixed a crash when opening the keyboard.
The keyboard opens faster and smoother.
Photo snippets now take up less space.
10 new languages, including Polish.
Examples now show in your language.
```

### 앱스토어 (중국어 간체)

```
修复了键盘打开时闪退的问题。
键盘弹出更快，滑动更流畅。
带图片的短语占用空间更少。
新增波兰语、土耳其语等 10 种语言。
示例文字现在会以你的语言显示。
```

### 앱스토어 (중국어 번체)

```
修正了鍵盤開啟時閃退的問題。
鍵盤跳出更快，滑動更流暢。
含圖片的短語佔用空間更少。
新增波蘭文、土耳其文等 10 種語言。
範例文字現在會以你的語言顯示。
```

### 앱스토어 (러시아어)

```
Исправлен вылет при открытии клавиатуры.
Клавиатура открывается быстрее.
Фразы с фото занимают меньше места.
Ещё 10 языков, включая польский.
Примеры теперь на вашем языке.
```

### App Store (Japanese, ja)

```
キーボードを開くと落ちる問題を修正しました。
キーボードの表示と動きが速くなりました。
画像付き定型文の保存容量が減りました。
ポーランド語、トルコ語など10言語を追加。
例文がお使いの言語で表示されます。
```

### App Store (Spanish, es-MX)

```
Ya no se cierra al abrir el teclado.
El teclado abre más rápido y fluido.
Frases con foto ocupan menos espacio.
Ahora en 10 idiomas más, como polaco.
Los ejemplos ahora salen en tu idioma.
```

### App Store (German, de-DE)

```
Ein Absturz der Tastatur ist behoben.
Die Tastatur öffnet schneller.
Textbausteine mit Bild sind kleiner.
10 neue Sprachen, etwa Polnisch.
Beispiele sind jetzt in deiner Sprache.
```

### App Store (Thai, th)

```
แก้ปัญหาคีย์บอร์ดปิดเองตอนเปิด
คีย์บอร์ดเปิดเร็วขึ้นและลื่นขึ้น
ข้อความด่วนที่มีรูปใช้พื้นที่น้อยลง
เพิ่มอีก 10 ภาษา เช่น โปแลนด์ ตุรกี
ตัวอย่างข้อความแสดงเป็นภาษาของคุณแล้ว
```

### App Store (Vietnamese, vi)

```
Sửa lỗi bàn phím bị thoát khi mở.
Bàn phím mở nhanh và mượt hơn.
Cụm từ có ảnh chiếm ít dung lượng hơn.
Thêm 10 ngôn ngữ như Ba Lan, Thổ Nhĩ Kỳ.
Văn bản mẫu nay theo ngôn ngữ của bạn.
```

### App Store (French, fr-FR)

```
Le clavier ne plante plus à l'ouverture.
Le clavier s'ouvre plus vite.
Les phrases avec image pèsent moins.
10 langues de plus, dont le polonais.
Exemples affichés dans votre langue.
```

### App Store (Italian, it)

```
La tastiera non si chiude più all'avvio.
La tastiera si apre più in fretta.
Le frasi con foto occupano meno spazio.
10 nuove lingue, tra cui il polacco.
Gli esempi ora sono nella tua lingua.
```

### App Store (Portuguese, pt-BR)

```
O teclado não fecha mais ao abrir.
O teclado abre mais rápido.
Frases com foto ocupam menos espaço.
Mais 10 idiomas, como polonês.
Exemplos agora aparecem no seu idioma.
```

### App Store (Czech, cs)

```
Klávesnice už při otevření nepadá.
Klávesnice se otevírá rychleji.
Fráze s obrázky zabírají méně místa.
Nově i česky a v dalších 9 jazycích.
Ukázky jsou nyní ve vašem jazyce.
```

### App Store (Danish, da)

```
Rettet nedbrud, når tastaturet åbnes.
Tastaturet åbner hurtigere.
Fraser med billeder fylder mindre.
Nu på dansk og 9 andre nye sprog.
Eksempler vises nu på dit sprog.
```

### App Store (Greek, el)

```
Διορθώθηκε κλείσιμο του πληκτρολογίου.
Το πληκτρολόγιο ανοίγει πιο γρήγορα.
Φράσεις με εικόνα πιάνουν λιγότερο χώρο.
Τώρα και στα ελληνικά, μαζί με 9 ακόμα.
Τα παραδείγματα είναι στη γλώσσα σας.
```

### App Store (Finnish, fi)

```
Korjattu näppäimistön kaatuminen.
Näppäimistö aukeaa nopeammin.
Kuvafraasit vievät vähemmän tilaa.
Nyt suomeksi ja 9 muulla kielellä.
Esimerkit näkyvät nyt omalla kielelläsi.
```

### App Store (Indonesian, id)

```
Keyboard tak lagi tertutup saat dibuka.
Keyboard terbuka lebih cepat.
Frasa bergambar kini lebih hemat ruang.
Kini ada bahasa Indonesia dan 9 lainnya.
Contoh teks kini dalam bahasa Anda.
```

### App Store (Norsk bokmål, nb)

```
Retter krasj når tastaturet åpnes.
Tastaturet åpner raskere.
Fraser med bilder tar mindre plass.
Nå på norsk og 9 andre nye språk.
Eksempler vises nå på ditt språk.
```

### App Store (Dutch, nl)

```
Toetsenbord crasht niet meer bij openen.
Het toetsenbord opent sneller.
Fragmenten met foto nemen minder ruimte.
Nu in het Nederlands en 9 andere talen.
Voorbeelden staan nu in je eigen taal.
```

### App Store (Polish, pl)

```
Naprawiono zamykanie się klawiatury.
Klawiatura otwiera się szybciej.
Frazy ze zdjęciem zajmują mniej miejsca.
Teraz po polsku i w 9 innych językach.
Przykłady są teraz w Twoim języku.
```

### App Store (Swedish, sv)

```
Tangentbordet kraschar inte längre.
Tangentbordet öppnas snabbare.
Fraser med bilder tar mindre plats.
Nu på svenska och 9 andra nya språk.
Exempel visas nu på ditt språk.
```

### App Store (Turkish, tr)

```
Klavyenin açılırken kapanması giderildi.
Klavye artık daha hızlı açılıyor.
Görselli ifadeler daha az yer kaplıyor.
Türkçe dahil 10 yeni dil eklendi.
Örnekler artık kendi dilinizde.
```

## 5.1.9

### 앱스토어 (한국어)

```
빈칸 값이 길면 세로 목록으로 보여요.
보낸 의견에 온 답장을 앱에서 읽어요.
프랑스어, 이탈리아어, 포르투갈어도 지원해요.
앱이 더 빨리 열려요.
```

### App Store (English)

```
Long blank values now show as a list.
Read feedback replies in the app.
Now in French, Italian and Portuguese.
The app opens faster.
```

### 앱스토어 (중국어 간체)

```
空位的值较长时，改为竖向列表显示。
可以在应用里查看反馈的回复。
新增法语、意大利语和葡萄牙语。
应用打开得更快了。
```

### 앱스토어 (중국어 번체)

```
空位的值較長時，改為直向列表顯示。
可以在 App 裡查看意見的回覆。
新增法文、義大利文和葡萄牙文。
App 開啟得更快了。
```

### 앱스토어 (러시아어)

```
Длинные значения полей идут списком.
Ответы на отзывы теперь в приложении.
Добавлены французский и ещё два языка.
Приложение открывается быстрее.
```

### App Store (Japanese, ja)

```
長い入力欄の値は縦のリストで表示します。
送ったご意見への返信をアプリで読めます。
フランス語、イタリア語、ポルトガル語に対応。
アプリの起動が速くなりました。
```

### App Store (Spanish, es-MX)

```
Los campos largos se ven en lista.
Ve las respuestas a tus comentarios.
Ahora en francés, italiano y portugués.
La app abre más rápido.
```

### App Store (German, de-DE)

```
Lange Werte erscheinen als Liste.
Antworten auf Feedback in der App.
Drei neue Sprachen, etwa Französisch.
Die App startet schneller.
```

### App Store (Thai, th)

```
ค่ายาวในช่องกรอกแสดงเป็นรายการ
อ่านคำตอบความคิดเห็นของคุณได้ในแอป
รองรับฝรั่งเศส อิตาลี และโปรตุเกส
แอปเปิดเร็วขึ้น
```

### App Store (Vietnamese, vi)

```
Giá trị dài hiện thành danh sách dọc.
Xem trả lời góp ý ngay trong ứng dụng.
Thêm tiếng Pháp, tiếng Ý, Bồ Đào Nha.
Ứng dụng mở nhanh hơn.
```

### App Store (French, fr-FR)

```
Les valeurs longues sont en liste.
Les réponses à vos avis, dans l'app.
En français, italien et portugais.
L'app s'ouvre plus vite.
```

### App Store (Italian, it)

```
I valori lunghi ora sono in elenco.
Leggi le risposte al tuo feedback.
Ora in francese, italiano e portoghese.
L'app si apre più in fretta.
```

### App Store (Portuguese, pt-BR)

```
Valores longos agora aparecem em lista.
Veja as respostas ao seu feedback.
Agora em francês, italiano e português.
O app abre mais rápido.
```

## 5.1.8

### 앱스토어 (한국어)

```
키보드 맨 앞에 최근 탭이 생겼어요.
복사한 글을 키보드에서 바로 저장해요.
저장하기 전에 무엇이 들어갈지 보여요.
복사한 글이 30일 동안 남아요.
목록이 제목 밑에 가려지던 문제를 고쳤어요.
```

### App Store (English)

```
A new Recent tab, first on the keyboard.
Save copied text from the keyboard.
See what will be saved before you tap.
Copied text now stays for 30 days.
Fixed the list hiding under the title.
```

### 앱스토어 (중국어 간체)

```
键盘最前面新增“最近”标签。
在键盘上直接保存复制的文字。
保存前就能看到要存入的内容。
复制的文字可保留 30 天。
修复了列表偶尔被标题遮住的问题。
```

### 앱스토어 (중국어 번체)

```
鍵盤最前面新增「最近」標籤。
在鍵盤上直接儲存複製的文字。
儲存前就能看到要存入的內容。
複製的文字可保留 30 天。
修正了列表偶爾被標題遮住的問題。
```

### 앱스토어 (러시아어)

```
На клавиатуре новая вкладка «Недавние».
Сохраняйте текст прямо с клавиатуры.
Видно, что сохранится, ещё до нажатия.
Скопированное хранится 30 дней.
Список не прячется под заголовком.
```

### App Store (Japanese, ja)

```
キーボードの先頭に「最近」タブが加わりました。
コピーした文章をキーボードから保存できます。
保存する前に中身を確かめられます。
コピーした文章が30日間残ります。
一覧がタイトルの下に隠れる問題を直しました。
```

### App Store (Spanish, es-MX)

```
Nueva pestaña Recientes en el teclado.
Guarda lo que copiaste desde el teclado.
Ve qué se guardará antes de tocar.
Lo que copias se queda 30 días.
La lista ya no se oculta bajo el título.
```

### App Store (German, de-DE)

```
Neuer Tab „Zuletzt“ ganz vorn.
Kopierten Text in der Tastatur sichern.
Du siehst vorher, was gesichert wird.
Kopierter Text bleibt jetzt 30 Tage.
Der Titel verdeckt die Liste nicht mehr.
```

### App Store (Thai, th)

```
คีย์บอร์ดมีแท็บล่าสุดอยู่หน้าสุดแล้ว
บันทึกข้อความที่คัดลอกได้จากคีย์บอร์ด
เห็นก่อนแตะว่าจะบันทึกอะไร
ข้อความที่คัดลอกอยู่ได้ 30 วัน
แก้ปัญหารายการถูกหัวข้อบังบางครั้ง
```

### App Store (Vietnamese, vi)

```
Bàn phím có thêm tab Gần đây ở đầu.
Lưu văn bản đã chép ngay trên bàn phím.
Thấy trước nội dung sẽ được lưu.
Văn bản sao chép được giữ 30 ngày.
Đã sửa lỗi danh sách bị tiêu đề che.
```

## 5.1.7

### 앱스토어 (한국어)

```
단축어를 100번 넣을 때까지 모든 기능이 무료예요.
일본어, 스페인어, 프랑스어 등 여덟 언어로도 쓸 수 있어요.
업무와 개인 카테고리를 미리 만들어 뒀어요.
다크 모드에서 키보드 키가 또렷하게 보여요.
키보드가 뜰 때 가끔 닫히던 문제를 고쳤어요.
```

### App Store (English)

```
Every feature is free for 100 inserts.
Eight new languages, Japanese included.
Work and Personal categories are ready.
Keys are easier to see in Dark Mode.
The keyboard no longer closes on open.
```

### 앱스토어 (중국어 간체)

```
前 100 次输入，所有功能全部免费。
新增日语、西班牙语、法语等八种语言。
已预先建好“工作”和“个人”分类。
深色模式下，键盘按键更清晰。
修复了键盘打开时偶尔关闭的问题。
```

### 앱스토어 (중국어 번체)

```
前 100 次輸入，所有功能全部免費。
新增日文、西班牙文、法文等八種語言。
已預先建好「工作」和「個人」分類。
深色模式下，鍵盤按鍵更清晰。
修正了鍵盤開啟時偶爾關閉的問題。
```

### 앱스토어 (러시아어)

```
Все функции бесплатны первые 100 раз.
Восемь новых языков, включая японский.
Категории «Работа» и «Личное» готовы.
Клавиши лучше видны в тёмном режиме.
Клавиатура больше не закрывается сама.
```

### App Store (Japanese, ja)

```
最初の100回の入力まで、すべての機能が無料です。
日本語、スペイン語、フランス語など8つの言語に対応しました。
「仕事」と「プライベート」のカテゴリを用意しました。
ダークモードでキーが見やすくなりました。
キーボードを開くと閉じてしまうことがある問題を修正しました。
```

### App Store (Spanish, es-MX)

```
Todo gratis en tus primeras 100 veces.
Ocho idiomas nuevos, incluido español.
Nuevas categorías: Trabajo y Personal.
Las teclas se ven mejor en modo oscuro.
El teclado ya no se cierra al abrirse.
```

### App Store (German, de-DE)

```
Die ersten 100 Eingaben: alles gratis.
Acht neue Sprachen, auch Deutsch.
Neue Kategorien: Arbeit und Privat.
Tasten im Dunkelmodus besser sichtbar.
Die Tastatur schließt sich nicht mehr.
```

### App Store (Thai, th)

```
ใช้ทุกฟีเจอร์ฟรีใน 100 ครั้งแรก
เพิ่ม 8 ภาษาใหม่ รวมถึงภาษาไทย
มีหมวดหมู่งานและส่วนตัวให้พร้อมใช้
ปุ่มคีย์บอร์ดเห็นชัดขึ้นในโหมดมืด
แก้ปัญหาคีย์บอร์ดปิดเองตอนเปิด
```

### App Store (Vietnamese, vi)

```
Miễn phí mọi tính năng 100 lần đầu.
Thêm 8 ngôn ngữ, có cả tiếng Việt.
Có sẵn danh mục Công việc và Cá nhân.
Phím dễ nhìn hơn ở chế độ tối.
Bàn phím không còn tự đóng khi mở.
```

### App Store (French, fr-FR)

```
Tout est gratuit pour 100 insertions.
Huit nouvelles langues, dont le français.
Catégories Travail et Perso déjà prêtes.
Touches plus lisibles en mode sombre.
Le clavier ne se ferme plus à l’ouverture.
```

### App Store (Italian, it)

```
Tutto gratis per i primi 100 inserimenti.
Otto nuove lingue, incluso l’italiano.
Categorie Lavoro e Personale già pronte.
Tasti più leggibili in modalità scura.
La tastiera non si chiude più all’apertura.
```

### App Store (Portuguese, pt-BR)

```
Tudo grátis nas primeiras 100 inserções.
Oito idiomas novos, incluindo português.
Categorias Trabalho e Pessoal já prontas.
Teclas mais visíveis no modo escuro.
O teclado não fecha mais ao abrir.
```

## 5.1.6

### 앱스토어 (한국어)

```
복사하면 누른 카드에 바로 복사됨이 표시돼요.
구매 복원을 누르면 결과를 바로 알려 드려요.
iCloud 동기화가 더 안정적으로 동작해요.
앱 안의 키보드가 실제 키보드와 똑같이 보여요.
키보드 글자가 흐려 보이던 문제를 고쳤어요.
```

### App Store (English)

```
The card you tap now shows that it was copied.
Restore Purchases now tells you how it went.
iCloud sync is more reliable.
The keyboard inside the app matches the real one.
Keyboard labels no longer look blurry.
```

### 앱스토어 (중국어 간체)

```
复制后，点按的卡片上会直接显示已复制。
恢复购买后会清楚告诉你结果。
iCloud 同步更加稳定。
应用内的键盘与实际键盘完全一致。
修复了键盘文字看起来模糊的问题。
```

### 앱스토어 (중국어 번체)

```
複製後，點按的卡片上會直接顯示已複製。
回復購買後會清楚告訴你結果。
iCloud 同步更加穩定。
App 內的鍵盤與實際鍵盤完全一致。
修正了鍵盤文字看起來模糊的問題。
```

### 앱스토어 (러시아어)

```
Нажатая карточка сразу показывает, что текст скопирован.
Восстановление покупок теперь сообщает результат.
Синхронизация iCloud стала надёжнее.
Клавиатура в приложении выглядит как настоящая.
Надписи на клавиатуре больше не размыты.
```

## 5.1.5

### 앱스토어 (한국어)

```
목록 맨 위에서 나에게 꼭 필요한 단축어 세 가지를 빈칸만 채워 만들 수 있어요.
계좌, 송금 정보, 명함, 학번처럼 불쑥 묻는 것은 키보드 빠른 줄 같은 자리에 늘 있어요.
설정의 나에게 맞추기에서 먼저 챙겨 드리는 세 가지를 볼 수 있어요.
시, 분, 초를 따로 넣어 {시}:{분}:{초} 처럼 원하는 모양으로 적을 수 있어요.
```

### App Store (English)

```
Create the three snippets you need most right from the top of your list, just fill in the blanks.
Things people ask for out of the blue, like your bank account, payment details or student ID, always sit in the same spot on the keyboard quick row.
See the three things we set up first for you in Settings under Fit to Me.
Insert the hour, minute, and second separately, like {hour}:{minute}:{second}.
```

### 앱스토어 (중국어 간체)

```
在列表顶部填好空格，就能创建你最需要的三条短语。
银行账户、收款信息、名片、学号这类随时会被问到的内容，会一直固定在键盘快捷栏的同一位置。
在设置的为我调整中，可以看到优先为你准备的三项。
时、分、秒可以分别插入，按 {hour}:{minute}:{second} 这样随意排列。
```

### 앱스토어 (중국어 번체)

```
在列表頂部填好空格，就能建立你最需要的三條短語。
銀行帳戶、收款資訊、名片、學號這類隨時會被問到的內容，會一直固定在鍵盤快捷列的同一位置。
在設定的為我調整中，可以看到優先為你準備的三項。
時、分、秒可以分別插入，依 {hour}:{minute}:{second} 這樣隨意排列。
```

### 앱스토어 (러시아어)

```
Создавайте три самые нужные фразы прямо в начале списка, просто заполнив поля.
То, что спрашивают внезапно, например номер счёта, платёжные данные или номер студенческого, всегда стоит на одном месте в быстрой строке клавиатуры.
В настройках, в разделе Под меня, видно три вещи, которые мы готовим для вас первыми.
Часы, минуты и секунды можно вставлять по отдельности, например {hour}:{minute}:{second}.
```

## 5.1.4

### 앱스토어 (한국어)

```
쓰임새를 고르지 않아도 저장한 단축어를 보고 알아서 맞춰요.
매주·매달 같은 때 쓰는 단축어는 그때가 오면 키보드 맨 앞에 서요.
같은 글을 자주 복사하면 단축어로 저장하자고 알려 드려요.
금액처럼 새로 친 값도 그 자리에서 저장해 둘 수 있어요.
카드가 살짝 떠 보이고, 누르면 쫀득하게 반응해요.
```

### App Store (English)

```
No need to pick a profile. The app adapts to the snippets you save.
Snippets you use weekly or monthly move to the front of the keyboard when their time comes.
Copy the same text often and we will offer to save it as a snippet.
Amounts you type can be saved right where you type them.
Cards lift off the background and squish softly when tapped.
```

### 앱스토어 (중국어 간체)

```
无需选择使用类型，应用会根据你保存的短语自动调整。
每周或每月固定使用的短语，到时间会排在键盘最前面。
经常复制同一段文字时，会提醒你保存为短语。
新输入的金额可以就地保存下来。
卡片微微浮起，按下时会有柔软的回弹。
```

### 앱스토어 (중국어 번체)

```
無需選擇使用類型，App 會根據你儲存的短語自動調整。
每週或每月固定使用的短語，到時間會排在鍵盤最前面。
經常複製同一段文字時，會提醒你儲存為短語。
新輸入的金額可以就地儲存下來。
卡片微微浮起，按下時會有柔軟的回彈。
```

### 앱스토어 (러시아어)

```
Больше не нужно выбирать профиль: приложение подстраивается под ваши фразы.
Фразы, которые вы используете раз в неделю или месяц, в нужный день встают первыми на клавиатуре.
Если вы часто копируете один и тот же текст, приложение предложит сохранить его как фразу.
Введённую сумму можно сохранить прямо там, где вы её набрали.
Карточки слегка приподняты и мягко пружинят при нажатии.
```

## 5.1.3

### 앱스토어 (한국어)

```
보내기 키를 설정에서 켜고 끌 수 있어요.
새 단축어는 적는 대로 임시저장돼요.
키보드에서 금액 칸이 비어 있어 바로 적어요.
카테고리를 넘길 때 목록이 흔들리지 않아요.
스택이 쌓인 카드로 보여 한눈에 구별돼요.
```

### App Store (English)

```
Turn the send key on or off in Settings.
Drafts save as you type a new snippet.
Amount fields start empty on the keyboard.
Lists stay steady as you swipe categories.
Stacks now look like a pile of cards.
```

### 앱스토어 (중국어 간체)

```
发送键可以在设置里打开或关闭。
新建短语时会边写边自动保存草稿。
键盘上的金额栏默认留空，直接输入。
左右切换分类时列表不再晃动。
短语堆显示为叠起的卡片，一眼就能认出。
```

### 앱스토어 (중국어 번체)

```
傳送鍵可以在設定裡開啟或關閉。
新增短語時會邊寫邊自動儲存草稿。
鍵盤上的金額欄預設留空，直接輸入。
左右切換分類時清單不再晃動。
短語堆顯示為疊起的卡片，一眼就能認出。
```

### 앱스토어 (러시아어)

```
Клавишу отправки можно включить в настройках.
Новая фраза сохраняется как черновик.
Поле суммы на клавиатуре теперь пустое.
Список не дёргается при смене категорий.
Стопки фраз выглядят как стопка карточек.
```

## 5.1.2

### 앱스토어 (한국어)

```
키보드 높이를 기본 키보드와 같게 맞출 수 있어요.
지우기와 보내기 키, 단축어 높이도 원하는 만큼 조절해요.
여러 값을 묶은 단축어 스택은 칸마다 이름이 붙어요.
빈칸에 넣어 둔 값의 순서가 더 이상 뒤집히지 않아요.
목록을 열고 편집할 때 화면이 덜컹이지 않아요.
```

### App Store (English)

```
Match the keyboard height to your system one.
Resize the delete and send keys, and snippet height.
A snippet stack now gives every slot a name.
Saved blank values keep the order you put them in.
The list stays still while you open and edit it.
```

### 앱스토어 (중국어 간체)

```
可以把键盘高度调成和系统键盘一样。
删除键、发送键和短语高度都能调。
短语堆的每一格现在都有名字。
填空里存过的值不再颠倒顺序。
打开和编辑列表时画面不再抖动。
```

### 앱스토어 (중국어 번체)

```
可以把鍵盤高度調成和系統鍵盤一樣。
刪除鍵、傳送鍵和短語高度都能調。
短語堆的每一格現在都有名字。
填空裡存過的值不再顛倒順序。
開啟和編輯清單時畫面不再抖動。
```

### 앱스토어 (러시아어)

```
Высота клавиатуры совпадает с системной.
Клавиши удаления, отправки и высота фраз настраиваются.
У каждой ячейки стопки фраз теперь есть имя.
Сохранённые значения полей держат свой порядок.
Список не дёргается, когда вы его открываете и правите.
```

## 5.1.1

### 앱스토어 (한국어)

```
설정을 갈래별로 정리해 찾기 쉬워졌습니다.
앱을 켤 때 화면이 흔들리지 않습니다.
키보드 미리보기가 한 번에 부드럽게 오르내립니다.
갈래를 넘기다 엉뚱한 곳으로 가지 않습니다.
Pro로 누리는 혜택을 한눈에 볼 수 있습니다.
```

### App Store (English)

```
Settings are now neatly grouped.
The app no longer jolts when it opens.
Keyboard preview now slides smoothly.
Swiping categories no longer jumps away.
See the Pro benefits you're using.
```

### 앱스토어 (중국어 간체)

```
设置按分类整理，更好找了。
打开 App 时画面不再晃动。
键盘预览会整体顺滑地升起和收起。
左右切换分类时不再跳到别处。
可以一眼看到正在享受的 Pro 权益。
```

### 앱스토어 (중국어 번체)

```
設定依分類整理，更好找了。
開啟 App 時畫面不再晃動。
鍵盤預覽會整體順暢地升起和收起。
左右切換分類時不再跳到別處。
可以一眼看到正在享受的 Pro 權益。
```

### 앱스토어 (러시아어)

```
Настройки удобно разложены по разделам.
При запуске экран больше не дёргается.
Превью клавиатуры движется плавно.
Смена категорий свайпом стала точной.
Видно, какие преимущества Pro у вас.
```

## 5.1.0

### 앱스토어 (한국어)

```
지구본을 눌러 다른 키보드로 넘어갑니다.
길게 누르면 이모지 키보드로 바로 갑니다.
지구본이 언제나 같은 자리에 있습니다.
보던 갈래가 그대로 열립니다.
단축어가 늘면 최근 쓴 것이 위에 뜹니다.
```

### App Store (English)

```
Tap the globe to switch keyboards.
Press and hold to jump straight to emoji.
The globe now always stays in place.
It opens on the category you were using.
Recent snippets show up as you add more.
```

### 앱스토어 (중국어 간체)

```
点地球键即可切换到其他键盘。
长按可直接切换到表情键盘。
地球键现在一直在原来的位置。
打开时还是上次看的分类。
短语变多后，最近用过的会排在上面。
```

### 앱스토어 (중국어 번체)

```
點地球鍵即可切換到其他鍵盤。
長按可直接切換到表情鍵盤。
地球鍵現在一直在原來的位置。
開啟時還是上次看的分類。
短語變多後，最近用過的會排在上面。
```

### 앱스토어 (러시아어)

```
Нажмите глобус, чтобы сменить клавиатуру.
Удерживайте, чтобы сразу открыть эмодзи.
Глобус теперь всегда на своём месте.
Открывается та категория, где вы были.
Частые фразы поднимаются наверх.
```

## 5.0.9

### 앱스토어 (한국어)

```
키보드에 보내기 키가 생겼습니다.
잠근 단축어도 여러 값 중에 골라 넣습니다.
키보드에서 사진이 붙여넣어집니다.
글과 사진을 함께 담아도 사진이 빠지지 않습니다.
함께 쓰면 좋은 앱을 설정에서 소개합니다.
```

### App Store (English)

```
The keyboard now has a send key.
Locked snippets let you pick which value goes in.
Images paste from the keyboard.
Snippets with text and a photo keep both.
Settings introduces apps worth pairing with this one.
```

### 앱스토어 (중국어 간체)

```
键盘上有发送键了。
锁住的短语也能挑一条值再填。
图片可以从键盘粘贴了。
图文一起存的短语，图片不会丢了。
设置里介绍了值得搭配使用的应用。
```

### 앱스토어 (중국어 번체)

```
鍵盤上有傳送鍵了。
鎖住的短語也能挑一條值再填。
圖片可以從鍵盤貼上了。
圖文一起存的短語，圖片不會不見了。
設定裡介紹了值得搭配使用的應用程式。
```

### 앱스토어 (러시아어)

```
На клавиатуре появилась клавиша отправки.
В закрытой фразе можно выбрать нужное значение.
Картинки вставляются прямо с клавиатуры.
Во фразе с текстом и фото фото больше не теряется.
В настройках собраны приложения, подходящие друг другу.
```

## 5.0.8

### 앱스토어 (한국어)

```
키보드에 지우기 키가 생겼습니다.
복사한 글에서 필요한 부분만 붙입니다.
키보드에서 빈칸을 한 칸씩 채웁니다.
날짜와 시간 서식을 직접 만듭니다.
번역이 모든 기기에서 되고 러시아어가 더해졌습니다.
```

### App Store (English)

```
The keyboard now has a delete key.
Paste only the part you need.
Fill placeholders one at a time.
Build your own date and time formats.
Translation on any device, plus Russian.
```


### 앱스토어 (중국어 간체)

```
键盘上有删除键了。
复制的内容里只粘贴需要的那部分。
键盘里的空位一个一个填。
日期和时间的样式可以自己做。
翻译在所有设备上都能用，还新增了俄语。
```

### 앱스토어 (중국어 번체)

```
鍵盤上有刪除鍵了。
複製的內容裡只貼上需要的那部分。
鍵盤裡的空位一個一個填。
日期和時間的樣式可以自己做。
翻譯在所有裝置上都能用，還新增了俄語。
```

### 앱스토어 (러시아어)

```
На клавиатуре появилась клавиша удаления.
Из скопированного вставляется только нужная часть.
Пустые поля заполняются по одному.
Формат даты и времени можно собрать самому.
Перевод работает на любом устройстве, добавлен русский.
```
