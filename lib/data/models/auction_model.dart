import 'bid_model.dart';

class AuctionModel {
  final String id;
  String title;
  final String brand;
  final String modelName;
  final int year;
  String category;
  String city;
  String district;
  final String owner;
  final String ownerId; // Unique User ID
  String status; // ACTIVE, WINNER_SELECTED, PAYMENT_PENDING, PAYMENT_PROOF_UPLOADED, SHIPPED, COMPLETED, DISPUTE_OPEN, CANCELLED, PAUSED
  final String image;
  final String partImage;
  String description;
  final DateTime expiresAt;
  final List<BidModel> bids;
  String partConditionPreference; // 'SIFIR', 'IKINCI_EL', 'HER_IKISI'
  String? winnerBidId;
  String? shippingCompany;
  String? trackingNumber;
  String? shippingNote;
  String? paymentRejectionReason;
  String? disputeReason;
  String? paymentProofUrl;
  String? paymentProofFileName;
  DateTime? paymentProofUploadedAt;
  int? buyerRatingScore;
  String? buyerRatingComment;
  int? sellerRatingScore;
  String? sellerRatingComment;
  String? deliveryAddress;

  AuctionModel({
    required this.id,
    required this.title,
    required this.brand,
    required this.modelName,
    required this.year,
    required this.category,
    required this.city,
    required this.district,
    required this.owner,
    String? ownerId,
    required this.status,
    required this.image,
    required this.partImage,
    required this.description,
    required this.expiresAt,
    required this.bids,
    String? partConditionPreference,
    this.winnerBidId,
    this.shippingCompany,
    this.trackingNumber,
    this.shippingNote,
    this.paymentRejectionReason,
    this.disputeReason,
    this.paymentProofUrl,
    this.paymentProofFileName,
    this.paymentProofUploadedAt,
    this.buyerRatingScore,
    this.buyerRatingComment,
    this.sellerRatingScore,
    this.sellerRatingComment,
    this.deliveryAddress,
  })  : ownerId = ownerId ?? 'usr-1001',
        partConditionPreference = partConditionPreference ?? 'HER_IKISI';

  BidModel? get bestBid {
    if (bids.isEmpty) return null;
    return bids.reduce((min, b) => b.amount < min.amount ? b : min);
  }

  String get auctionNo {
    final cleanDigits = id.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanDigits.isNotEmpty) {
      final numVal = int.tryParse(cleanDigits);
      if (numVal != null) {
        // Sequential IDs (1 - 99,999,999) pad to minimum 4 digits dynamically
        if (numVal < 100000000) {
          return '#IH-${numVal.toString().padLeft(4, '0')}';
        }
        // Timestamp fallback IDs: last 6 digits (e.g. #IH-189201)
        final last6 = cleanDigits.substring(cleanDigits.length - 6);
        return '#IH-$last6';
      }
    }
    final shortStr = id.length > 6 ? id.substring(id.length - 6) : id;
    return '#IH-${shortStr.toUpperCase()}';
  }
}
