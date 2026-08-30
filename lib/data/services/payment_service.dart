class PaymentConfig {
  /// Controls whether Platform Escrow & Commission mode is active (Phase 2).
  /// If false (Initial Launch Phase): Buyer pays directly to Seller's IBAN via EFT dekont.
  /// If true (Phase 2): Buyer pays to Platform Escrow, platform deducts commission and transfers to seller.
  static bool isEscrowModeEnabled = false;

  /// Controls whether Credit Card (PayTR / Iyzico) gateway tab is active
  static bool isCreditCardEnabled = false;

  /// Platform Commission percentage (when escrow mode is enabled)
  static double platformCommissionPercent = 5.0;

  /// Platform IBAN (Used in Escrow Mode)
  static String platformIban = 'TR68 0006 2000 0001 2345 6789 01';
  static String platformBankName = 'Garanti BBVA - Kurumsal Platform Hesabı';
  static String platformAccountHolder = 'YedekParçaDeposu A.Ş.';

  /// Sample Direct Seller IBAN (Used in Initial Direct P2P Mode)
  static String sampleSellerIban = 'TR34 0006 2000 0009 8765 4321 09';
  static String sampleSellerBankName = 'İş Bankası - Satıcı Doğrudan Hesabı';

  /// Legacy alias getters for backwards compatibility
  static String get companyIban => isEscrowModeEnabled ? platformIban : sampleSellerIban;
  static String get companyBankName => isEscrowModeEnabled ? platformBankName : sampleSellerBankName;
  static String get companyTitle => isEscrowModeEnabled ? platformAccountHolder : 'Doğrudan Satıcı Hesabı';
}

enum PaymentMethodType {
  eft,
  creditCard,
}

class PaymentService {
  /// Simulates or sends payment transaction to backend
  static Future<bool> processPayment({
    required String auctionId,
    required PaymentMethodType method,
    required double amount,
    String? note,
    String? proofPhotoUrl,
  }) async {
    await Future.delayed(const Duration(milliseconds: 800));
    return true;
  }
}
