class BidModel {
  final String id;
  final String seller;
  final String? sellerId;
  final String? sellerEmail;
  final String? sellerPhone;
  final String? sellerCity;
  final String? sellerDistrict;
  final double? sellerRatingAvg;
  final int? sellerRatingCount;
  final double amount;
  final String note;
  final String time;
  final String? photoUrl;
  final String partCondition; // 'SIFIR' veya 'IKINCI_EL'
  final String? partBrand; // Parça Markası / OEM Kodu
  final String? warranty; // Garanti Durumu
  final String? deliveryTime; // Teslimat & Kargo Şekli

  BidModel({
    required this.id,
    required this.seller,
    this.sellerId,
    this.sellerEmail,
    this.sellerPhone,
    this.sellerCity,
    this.sellerDistrict,
    this.sellerRatingAvg,
    this.sellerRatingCount,
    required this.amount,
    required this.note,
    required this.time,
    this.photoUrl,
    String? partCondition,
    this.partBrand,
    this.warranty,
    this.deliveryTime,
  }) : partCondition = partCondition ?? 'IKINCI_EL';
}
