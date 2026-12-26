G&A Dental • Kamera iç parametreleri • iOS 17+
Bu deneysel araç görüntü dosyası kaydetmez. Kamera izniyle gelen canlı karelerin üst verisinden 20 örnek alıp yerel JSON oluşturur. Görüntü göndermez. Kamera sabit odakta kalmalıdır. JSON'u kullanıcı isterse paylaşır. Kamera iznini iOS ayarlarından kapatabilirsiniz.

iPhone'da Pythonista 3 yüklüyse
GA_Kamera.py dosyasını Dosyalar'a kaydedin. Pythonista 3'te içe aktarın, açın ve ▶︎ ile çalıştırın. Kamera iznini verin. Ana kamerayı iyi aydınlatılmış laboratuvar modeline normal tarama mesafesinde sabit tutun. Açılan paylaşım ekranında Dosyalar'a Kaydet'i seçin. Çıktı Pythonista Documents içinde de kalır. Bu betik iOS üzerinde denenmedi. Uygulamanın izinlerine, Objective-C köprüsüne ve kamera moduna bağlıdır. Sırf bu betik için ücretli yazılım almayın.

Native iOS
Reader.swift ve project.yml proje kaynağıdır. XcodeGen ile xcodegen generate komutu Xcode projesi üretir. Mac'te Xcode Personal Team seçip benzersiz bundle ID ayarlayın, kendi iPhone'unuzu hedefleyip çalıştırın. GitHub Actions için paketin içeriği depo kökünde, .github/workflows/build.yml dahil olmalıdır. İş akışı yalnız imzasız derleme kontrolü yapar. GitHub kullanımı hesap planındaki macOS işlem dakikalarını tüketebilir. Uygulama imzalanmadı. TestFlight veya App Store yüklemesi yapılmaz.

Veri
cameraMatrix satırları [[fx,0,cx],[0,fy,cy],[0,0,1]]. Birim piksel. width ve height ham kamera tamponu içindir. lensPosition göreli lens ayarıdır. Model, yakınlaştırma, lens, odak, kırpma, döndürme ve çözünürlük aynı olmadan başka çekime doğrudan uygulanmaz. G&A eski kayıtlarına otomatik aktarılmaz. Lens distorsiyonu ve MUA dönüşümü ölçülmez. Bu yüzden calibrated ve clinicalUse false. Destek yoksa değer uydurulmaz. test_reader.py yalnız sentetik bayt dizileriyle Python ayrıştırıcısını sınar.
