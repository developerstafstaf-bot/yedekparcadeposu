# YedekParçaDeposu — Mobil Mimari (arch_mobile.md)

## 📌 Genel Bakış
Bu belge, YedekParçaDeposu projesinin Flutter LTS ile geliştirilen bağımsız mobil uygulamasına (`mobile_flutter`) ait mimari, ödeme altyapısı ve teknik tasarım standartlarını içerir.

---

## 💳 Sıfır Mağaza Komisyonlu Hibrit Ödeme Mimarisi (Banka Havalesi/EFT & Kredi Kartı)

### ⚖️ Mağaza Komisyon Muafiyeti (Apple App Store & Google Play Policy)
- Apple App Store Guideline 3.1.3(e) & 3.1.5 ile Google Play Payments kurallarına göre **Fiziksel Otomotiv Yedek Parçaları** mağaza içi dijital satın alım (In-App Purchase) kapsamına **GİRMEZ.**
- Bu nedenle Apple veya Google'a %15-%30 mağaza komisyonu **ÖDENMEZ.** %0 mağaza komisyonu ile harici ödeme kanalları kullanılır.

### 🏦 Yöntem 1: Banka Havalesi / EFT (Escrow — Güvenli Havuz)
1. Kazanan teklif seçildiğinde alıcıya platformun IBAN adresi (`PaymentConfig.companyIban`) sunulur.
2. Alıcı bankadan transfer yapıp dekont fotoğrafını sisteme yükler (`PAYMENT_PROOF_UPLOADED`).
3. Para platform güvencesinde tutulur. Kargo ve teslimat onaylanınca satıcıya aktarılır.

### 💳 Yöntem 2: Kredi Kartı / Banka Kartı (PayTR / Iyzico 3D Secure Sanal POS)
1. Alıcı Havale/EFT yerine Kredi Kartı sekmesini seçebilir.
2. 3D Secure güvenli kart ödeme altyapısı (PayTR / Iyzico) ile ödeme doğrudan platform hesabına aktarılır.
3. Koda eklenen `PaymentConfig.isCreditCardEnabled` bayrağı sayesinde sanal POS entegrasyonu istenildiği an tek bir ayarlama ile devreye alınır.

---

## 🔄 İhale Süreç Adımları (5-Step State Pipeline)
1. **Teklif (ACTIVE):** İhale aktif, teklifler toplanıyor.
2. **Kazanan (WINNER_SELECTED):** Kazanan satıcı seçildi. *(İstendiğinde seçim iptal edilip ihale yeniden aktifleştirilebilir).*
3. **Ödeme (PAYMENT_PENDING / PAYMENT_PROOF_UPLOADED):** Havale/EFT Dekontu veya Kredi Kartı ödemesi yapıldı.
4. **Kargo (SHIPPED):** Satıcı kargo takip numarasını girdi.
5. **Teslimat (COMPLETED):** Alıcı ürünü onayladı, ihale başarıyla tamamlandı.

---

## 🎨 Tasarım Sistemi (Feraş Light + Neon Accent)
- **Arka Plan:** Açık Ferah Gri/Mavi (`#F4F6FB`)
- **Kartlar:** Beyaz (`#FFFFFF`)
- **Neon Aksanlar:**
  - Canlı Neon Yeşil (`#00E66B` / `#00B8FF`)
  - Canlı Neon Siyan (`#00B8FF`)
  - Canlı Neon Pembe (`#FF007F`)
