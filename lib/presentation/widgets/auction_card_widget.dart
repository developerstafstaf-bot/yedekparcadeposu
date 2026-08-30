import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/brand_image_archive.dart';
import '../../data/models/auction_model.dart';
import '../../data/services/user_profile_service.dart';
import '../screens/auction_detail_screen.dart';

class AuctionCardWidget extends StatelessWidget {
  final AuctionModel auction;
  final VoidCallback? onUpdate;

  const AuctionCardWidget({
    super.key,
    required this.auction,
    this.onUpdate,
  });

  Map<String, dynamic> _getStatusMeta(String status) {
    switch (status) {
      case 'ACTIVE':
        return {'label': 'Teklif Alıyor', 'bg': AppColors.neonCyan, 'text': Colors.white};
      case 'WINNER_SELECTED':
        return {'label': 'Kazanan Seçildi', 'bg': const Color(0xFF9D4EDD), 'text': Colors.white};
      case 'PAYMENT_PENDING':
      case 'PAYMENT_PROOF_UPLOADED':
        return {'label': 'Ödeme Sürecinde', 'bg': AppColors.neonYellow, 'text': AppColors.textMain};
      case 'SHIPPED':
        return {'label': 'Kargoya Verildi', 'bg': AppColors.neonCyanDark, 'text': Colors.white};
      case 'COMPLETED':
        return {'label': 'Tamamlandı', 'bg': AppColors.neonGreenDark, 'text': Colors.white};
      case 'DISPUTE_OPEN':
        return {'label': 'Uyuşmazlık Açık', 'bg': AppColors.neonPink, 'text': Colors.white};
      default:
        return {'label': status, 'bg': AppColors.neonCyan, 'text': Colors.white};
    }
  }

  bool _isAuctionOwnedByCurrentUser(AuctionModel auction) {
    return UserProfileService.isOwner(auction.owner, ownerId: auction.ownerId);
  }

  @override
  Widget build(BuildContext context) {
    final statusMeta = _getStatusMeta(auction.status);
    final isMyAuction = _isAuctionOwnedByCurrentUser(auction);
    final isInterestedBrand = UserProfileService.interestedBrands.any(
      (b) => b.trim().toLowerCase() == auction.brand.trim().toLowerCase() ||
             auction.brand.toLowerCase().contains(b.toLowerCase()) ||
             b.toLowerCase().contains(auction.brand.toLowerCase()),
    );
    final best = auction.bestBid;
    final isCompleted = auction.status == 'COMPLETED';

    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AuctionDetailScreen(auction: auction),
          ),
        );
        if (onUpdate != null) onUpdate!();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Stack with Badge & Location
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  child: Image.network(
                    auction.image.isNotEmpty ? auction.image : BrandImageArchive.getCarImageForBrand(auction.brand),
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        height: 180,
                        color: AppColors.bgSubtle,
                        child: const Center(
                          child: CircularProgressIndicator(color: AppColors.neonCyanDark, strokeWidth: 2),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return Image.network(
                        BrandImageArchive.getCarImageForBrand(auction.brand),
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      );
                    },
                  ),
                ),

                // Status Badge
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusMeta['bg'] as Color,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      statusMeta['label'] as String,
                      style: TextStyle(
                        color: statusMeta['text'] as Color,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                // Interested Brand / Owner Badge
                if (isMyAuction || isInterestedBrand)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.bgDarkHeader,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isMyAuction ? AppColors.neonGreen : AppColors.neonCyan,
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.star,
                            color: isMyAuction ? AppColors.neonGreen : Colors.amber,
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isMyAuction ? 'Benim İhalem' : 'İlgilendiğin Marka',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Location Badge
                Positioned(
                  bottom: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.75),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.location_on, size: 12, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(
                          auction.city,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Body Info
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${auction.brand.toUpperCase()} • ${auction.modelName} (${auction.year})',
                          style: const TextStyle(
                            color: AppColors.neonCyanDark,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.bgSubtle,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          auction.auctionNo,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    auction.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textMain,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.bgSubtle,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.neonCyan.withValues(alpha: 0.4)),
                        ),
                        child: Text(
                          'İstenen: ${auction.partConditionPreference == "SIFIR" ? "✨ Sıfır Parça" : (auction.partConditionPreference == "IKINCI_EL" ? "♻️ İkinci El / Çıkma" : "✨ Sıfır & ♻️ İkinci El / Çıkma")}',
                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: AppColors.neonCyanDark),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Timer Bar
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.neonCyanBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.neonCyan.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.timer_outlined, size: 14, color: AppColors.neonCyanDark),
                            SizedBox(width: 4),
                            Text(
                              'Kalan Süre:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.neonCyanDark,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          auction.expiresAt.isBefore(DateTime.now()) ? 'Süre Doldu' : '2 Gün Kalan',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.neonCyanDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  const Divider(height: 1, color: AppColors.border),
                  const SizedBox(height: 12),

                  // Footer Price & Action Button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Mevcut Teklif',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          isCompleted
                              ? const Row(
                                  children: [
                                    Icon(Icons.lock, size: 14, color: AppColors.textMuted),
                                    SizedBox(width: 4),
                                    Text(
                                      'Gizli (Tamamlandı)',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                )
                              : Text(
                                  best != null ? '₺${best.amount.toStringAsFixed(0)}' : 'Teklif Yok',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.neonGreenDark,
                                  ),
                                ),
                        ],
                      ),

                      ElevatedButton.icon(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AuctionDetailScreen(auction: auction),
                            ),
                          );
                          if (onUpdate != null) onUpdate!();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.bgDarkHeader,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 0,
                        ),
                        icon: const Text(
                          'İncele',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        label: const Icon(Icons.arrow_forward, size: 14),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
