import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/brand_image_archive.dart';
import '../../data/models/auction_model.dart';
import '../../data/models/bid_model.dart';
import '../../data/repositories/mock_auction_repository.dart';
import '../../data/services/api_service.dart';
import '../../data/services/local_storage_service.dart';
import '../../data/services/notification_service.dart';
import '../../data/services/payment_service.dart';
import '../../data/services/user_profile_service.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/state_pipeline_widget.dart';
import 'dispute_chat_screen.dart';
import 'profile_screen.dart';

class AuctionDetailScreen extends StatefulWidget {
  final AuctionModel auction;

  const AuctionDetailScreen({super.key, required this.auction});

  @override
  State<AuctionDetailScreen> createState() => _AuctionDetailScreenState();
}

class _AuctionDetailScreenState extends State<AuctionDetailScreen> {
  late bool showPartImage;
  String? _bidPhotoUrl;
  final TextEditingController _bidAmountController = TextEditingController();
  final TextEditingController _bidNoteController = TextEditingController();
  final TextEditingController _bidPartBrandController = TextEditingController();
  final TextEditingController _bidWarrantyController = TextEditingController();
  final TextEditingController _bidDeliveryTimeController = TextEditingController();
  final TextEditingController _directChatInputController = TextEditingController();
  final ScrollController _directChatScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    showPartImage = false; // Vitrin default car image, toggle to part image
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToChatBottom(animated: false);
    });
  }

  @override
  void dispose() {
    _bidAmountController.dispose();
    _bidNoteController.dispose();
    _bidPartBrandController.dispose();
    _bidWarrantyController.dispose();
    _bidDeliveryTimeController.dispose();
    _directChatInputController.dispose();
    _directChatScrollController.dispose();
    super.dispose();
  }

  void _scrollToChatBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_directChatScrollController.hasClients) {
        if (animated) {
          _directChatScrollController.animateTo(
            _directChatScrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        } else {
          _directChatScrollController.jumpTo(
            _directChatScrollController.position.maxScrollExtent,
          );
        }
      }
    });
  }

  void _showSnackBar(String text, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? AppColors.neonPinkDark : AppColors.neonGreenDark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  bool _isAuctionOwnedByCurrentUser(String owner, {String? ownerId}) {
    return UserProfileService.isOwner(owner, ownerId: ownerId ?? widget.auction.ownerId);
  }



  void _withdrawMyBid(BidModel bid) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.remove_circle_outline, color: AppColors.neonPinkDark),
            SizedBox(width: 8),
            Text('Teklifi İptal Et', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'Bu ihale için verdiğiniz ₺${bid.amount.toStringAsFixed(0)} tutarındaki teklifinizi geri çekmek istediğinizden emin misiniz?',
          style: const TextStyle(fontSize: 13, color: AppColors.textMain),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.neonPinkDark,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              setState(() {
                widget.auction.bids.removeWhere((b) => b.id == bid.id);
              });
              if (MockAuctionRepository.customBidsStore.containsKey(widget.auction.id)) {
                MockAuctionRepository.customBidsStore[widget.auction.id]!.removeWhere((b) => b.id == bid.id);
              }
              await ApiService.withdrawBid(bid.id);
              await LocalStorageService.saveUserAuctions();

              NotificationService.addNotification(
                title: '❌ Teklif İptal Edildi',
                body: '"${widget.auction.title}" ihalesindeki ₺${bid.amount.toStringAsFixed(0)} teklifiniz geri çekildi.',
              );

              if (mounted) {
                _showSnackBar('Teklifiniz başarıyla iptal edildi ve ihaleden geri çekildi.');
              }
            },
            child: const Text('Teklifi İptal Et', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _selectWinner(BidModel bid) async {
    setState(() {
      widget.auction.status = 'WINNER_SELECTED';
      widget.auction.winnerBidId = bid.id;
    });

    await LocalStorageService.saveUserAuctions();
    await ApiService.selectWinner(widget.auction.id, bid.id, auctionTitle: widget.auction.title);

    final cleanSeller = bid.seller.replaceAll('(Siz)', '').trim();
    NotificationService.addNotification(
      title: '🏆 Kazanan Satıcı Seçildi!',
      body: '"${widget.auction.title}" ihalesinde ₺${bid.amount.toStringAsFixed(0)} tutarındaki teklif kazanan olarak seçildi.',
      recipient: cleanSeller,
    );

    _showSnackBar('Kazanan satıcı başarıyla seçildi! 48 saatlik ödeme süreci başladı.');
  }

  Future<void> _cancelWinnerSelection(AuctionModel auction) async {
    setState(() {
      auction.status = 'ACTIVE';
      auction.winnerBidId = null;
    });

    await LocalStorageService.saveUserAuctions();
    await ApiService.cancelWinner(auction.id, auctionTitle: auction.title);

    NotificationService.addNotification(
      title: '🔄 Kazanan Seçimi İptal Edildi',
      body: '"${auction.title}" ihalesinde kazanan seçimi iptal edildi. İhale yeniden tekliflere açıldı.',
      recipient: auction.owner,
    );

    _showSnackBar('Kazanan seçimi iptal edildi. İhale yeniden aktif hale getirildi ve teklif almaya devam ediyor!');
  }

  void _openEditAuctionModal() {
    if (!_isAuctionOwnedByCurrentUser(widget.auction.owner)) {
      _showSnackBar('Yalnızca kendi açtığınız ihaleyi düzenleyebilirsiniz.', isError: true);
      return;
    }

    final titleCtrl = TextEditingController(text: widget.auction.title);
    final descCtrl = TextEditingController(text: widget.auction.description);
    final cityCtrl = TextEditingController(text: widget.auction.city);
    final districtCtrl = TextEditingController(text: widget.auction.district);
    String selectedCategory = widget.auction.category;

    final categories = ['Kaporta', 'Motor', 'Aydınlatma', 'Şanzıman', 'Elektrik', 'İç Aksam', 'Jant / Lastik', 'Diğer'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            top: 16,
            left: 16,
            right: 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.edit_note, color: AppColors.neonCyanDark),
                        SizedBox(width: 8),
                        Text('İhalemi Düzenle', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 8),
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: 'İhale Başlığı',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: categories.contains(selectedCategory) ? selectedCategory : categories.first,
                  decoration: InputDecoration(
                    labelText: 'Kategori',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    isDense: true,
                  ),
                  items: categories.map((cat) => DropdownMenuItem(value: cat, child: Text(cat))).toList(),
                  onChanged: (val) {
                    if (val != null) setModalState(() => selectedCategory = val);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: cityCtrl,
                        decoration: InputDecoration(
                          labelText: 'İl',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: districtCtrl,
                        decoration: InputDecoration(
                          labelText: 'İlçe',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Yedek Parça Açıklaması',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      if (titleCtrl.text.trim().isEmpty) {
                        _showSnackBar('İhale başlığı boş bırakılamaz.', isError: true);
                        return;
                      }

                      setState(() {
                        widget.auction.title = titleCtrl.text.trim();
                        widget.auction.category = selectedCategory;
                        widget.auction.city = cityCtrl.text.trim();
                        widget.auction.district = districtCtrl.text.trim();
                        widget.auction.description = descCtrl.text.trim();
                      });

                      await LocalStorageService.saveUserAuctions();

                      NotificationService.addNotification(
                        title: '✏️ İhaleniz Güncellendi',
                        body: '"${widget.auction.title}" ihalenizdeki bilgiler başarıyla güncellendi.',
                      );

                      if (mounted) {
                        Navigator.pop(ctx);
                        _showSnackBar('İhaleniz başarıyla güncellendi ve bildirimi iletildi!');
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.neonCyanDark,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Değişiklikleri Kaydet', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auction = widget.auction;
    final best = auction.bestBid;
    final isCompleted = auction.status == 'COMPLETED';

    final isMyAuction = _isAuctionOwnedByCurrentUser(auction.owner);

    return Scaffold(
      backgroundColor: AppColors.bgBody,
      appBar: AppBar(
        backgroundColor: AppColors.bgCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 20, color: AppColors.textMain),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          auction.title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.textMain,
          ),
        ),
        actions: [
          if (isMyAuction)
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: TextButton.icon(
                onPressed: _openEditAuctionModal,
                icon: const Icon(Icons.edit_note, size: 18, color: AppColors.neonCyanDark),
                label: const Text('Düzenle', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.neonCyanDark)),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Box & Dual Gallery Switcher
            Container(
              color: AppColors.bgCard,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(
                      showPartImage
                          ? auction.partImage
                          : (auction.image.isNotEmpty ? auction.image : BrandImageArchive.getCarImageForBrand(auction.brand)),
                      height: 220,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Container(
                          height: 220,
                          color: AppColors.bgSubtle,
                          child: const Center(
                            child: CircularProgressIndicator(color: AppColors.neonCyanDark),
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) => Image.network(
                        BrandImageArchive.getCarImageForBrand(auction.brand),
                        height: 220,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Dual Toggle Switcher (Araç / Parça)
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => setState(() => showPartImage = false),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: !showPartImage ? AppColors.bgDarkHeader : AppColors.bgSubtle,
                            foregroundColor: !showPartImage ? Colors.white : AppColors.textMain,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.directions_car, size: 16, color: AppColors.neonGreen),
                          label: const Text('Araç Görseli', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => setState(() => showPartImage = true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: showPartImage ? AppColors.bgDarkHeader : AppColors.bgSubtle,
                            foregroundColor: showPartImage ? Colors.white : AppColors.textMain,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.build, size: 16, color: AppColors.neonCyan),
                          label: const Text('Parça Görseli', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // State Machine Pipeline
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: StatePipelineWidget(currentStatus: auction.status),
            ),
            const SizedBox(height: 16),

            // Info Card
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.bgCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${auction.brand} • ${auction.modelName} (${auction.year})',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.neonCyanDark),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.bgDarkHeader,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.neonCyan),
                        ),
                        child: Text(
                          'İhale No: ${auction.auctionNo}',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    auction.title,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textMain),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    auction.description,
                    style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 14),
                  const Divider(color: AppColors.border),
                  const SizedBox(height: 10),

                  _buildInfoRow('İhale Sahibi:', auction.owner),
                  _buildInfoRow('Konum:', '${auction.city} / ${auction.district}'),
                  _buildInfoRow('Kategori:', auction.category),
                  _buildInfoRow(
                    'İstenen Parça Durumu:',
                    auction.partConditionPreference == 'SIFIR'
                        ? '✨ Yalnızca Sıfır'
                        : (auction.partConditionPreference == 'IKINCI_EL'
                            ? '♻️ Yalnızca İkinci El / Çıkma'
                            : '✨ Sıfır & ♻️ İkinci El / Çıkma'),
                    isAccent: true,
                  ),
                  _buildInfoRow(
                    'En Düşük Teklif:',
                    isCompleted
                        ? '🔒 Gizli (Tamamlandı)'
                        : (best != null ? '₺${best.amount.toStringAsFixed(0)}' : 'Teklif Yok'),
                    isAccent: !isCompleted && best != null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Action Panel Based on State Machine
            _buildStateActionPanel(auction),
            _buildDisputeActionButton(auction),
            _buildWinnerBuyerChatWidget(auction),
            const SizedBox(height: 16),

            // Bids Timeline Header
            // Bids Timeline Header (Responsive Layout)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'İhaleye Verilen Teklifler (${auction.bids.length})',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textMain),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (auction.status == 'ACTIVE' || auction.status == 'EXPIRED') ...[
                    const SizedBox(width: 8),
                    if (isMyAuction) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.bgSubtle,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.lock_outline, size: 13, color: AppColors.textMuted),
                            SizedBox(width: 4),
                            Text('Kendi İhaleniz', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                    ] else ...[
                      ElevatedButton.icon(
                        onPressed: () => _openAddBidSheet(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.neonCyanDark,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Teklif Ver', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Bids List or Completed Privacy Notice
            if (isCompleted)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.bgSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.admin_panel_settings, size: 36, color: AppColors.neonCyanDark),
                    SizedBox(height: 8),
                    Text(
                      'Kamuya Açık Gizlilik Politikası',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textMain),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Tamamlanmış ihalelerde kamuya açık olarak teklif fiyatları, satıcı bilgileri ve kazanan teklif ayrıntıları gösterilmez.',
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else if (auction.bids.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: EmptyStateWidget(
                  icon: Icons.gavel_outlined,
                  title: 'Henüz Teklif Verilmedi',
                  description: 'Bu ihale için satıcılar tarafından henüz bir fiyat teklifi iletilmedi.',
                  tipMessage: isMyAuction
                      ? 'İhaleniz aktif durumdadır. Satıcılar parçayı inceledikçe teklifler burada anlık olarak görünecektir.'
                      : 'Aranan parça stoklarınızda mevcutsa aşağıdaki buton ile hemen ilk teklifinizi sunabilirsiniz.',
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: auction.bids.length,
                itemBuilder: (context, index) {
                  final bid = auction.bids[index];
                  final isWinner = auction.winnerBidId == bid.id;
                  final canSelect = isMyAuction && (auction.status == 'ACTIVE' || auction.status == 'EXPIRED');
                  final isMyBid = bid.seller.contains('Siz') || 
                                  (UserProfileService.currentUserName.isNotEmpty && 
                                   (bid.seller.toLowerCase().contains(UserProfileService.currentUserName.toLowerCase()) || 
                                    UserProfileService.currentUserName.toLowerCase().contains(bid.seller.toLowerCase())));

                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _openBidDetailInspectionModal(bid, auction),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isWinner ? AppColors.neonGreenBg : AppColors.bgCard,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isWinner ? AppColors.neonGreen : AppColors.border,
                          width: isWinner ? 1.5 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 4, offset: const Offset(0, 2)),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              if (bid.photoUrl != null && bid.photoUrl!.isNotEmpty)
                                GestureDetector(
                                  onTap: () => _openFullScreenImageDialog(bid.photoUrl!, title: '${bid.seller} - Parça Fotoğrafı'),
                                  child: Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: _buildImagePreview(bid.photoUrl!, width: 44, height: 44, fit: BoxFit.cover),
                                      ),
                                      Positioned(
                                        right: 2,
                                        bottom: 2,
                                        child: Container(
                                          padding: const EdgeInsets.all(2),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(alpha: 0.65),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: const Icon(Icons.zoom_in, color: Colors.white, size: 10),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                CircleAvatar(
                                  backgroundColor: AppColors.bgDarkHeader,
                                  radius: 16,
                                  child: Text(
                                    bid.seller.substring(0, 2).toUpperCase(),
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                                  ),
                                ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            bid.seller,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.bold,
                                              color: isWinner ? AppColors.neonGreenDark : AppColors.textMain,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: bid.partCondition == 'SIFIR'
                                                ? AppColors.neonCyanBg
                                                : Colors.amber.shade900,
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(
                                              color: bid.partCondition == 'SIFIR'
                                                  ? AppColors.neonCyan
                                                  : Colors.amber.shade500,
                                              width: 1.0,
                                            ),
                                          ),
                                          child: Text(
                                            bid.partCondition == 'SIFIR' ? '✨ Sıfır Parça' : '♻️ İkinci El / Çıkma',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w900,
                                              color: bid.partCondition == 'SIFIR'
                                                  ? AppColors.neonCyanDark
                                                  : Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${bid.note} • ${bid.time}',
                                      style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '₺${bid.amount.toStringAsFixed(0)}',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.neonGreenDark),
                              ),
                            ],
                          ),

                          // Additional info badges row (Brand, Warranty, Delivery, Photo)
                          const SizedBox(height: 8),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                if (bid.partBrand != null && bid.partBrand!.isNotEmpty) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.bgSubtle,
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: AppColors.border),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.sell_outlined, size: 10.5, color: AppColors.textMuted),
                                        const SizedBox(width: 3),
                                        Text(bid.partBrand!, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                if (bid.warranty != null && bid.warranty!.isNotEmpty) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.bgSubtle,
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: AppColors.border),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.verified_outlined, size: 10.5, color: AppColors.neonGreenDark),
                                        const SizedBox(width: 3),
                                        Text(bid.warranty!, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.neonGreenDark)),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                if (bid.deliveryTime != null && bid.deliveryTime!.isNotEmpty) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.bgSubtle,
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: AppColors.border),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.local_shipping_outlined, size: 10.5, color: AppColors.neonCyanDark),
                                        const SizedBox(width: 3),
                                        Text(bid.deliveryTime!, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.neonCyanDark)),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                if (bid.photoUrl != null && bid.photoUrl!.isNotEmpty) ...[
                                  GestureDetector(
                                    onTap: () => _openFullScreenImageDialog(bid.photoUrl!, title: '${bid.seller} - Parça Fotoğrafı'),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppColors.neonCyanBg,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(color: AppColors.neonCyan),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.camera_alt_outlined, size: 10.5, color: AppColors.neonCyanDark),
                                          SizedBox(width: 3),
                                          Text('📷 Fotoğraflı Parça (Büyüt 🔍)', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.neonCyanDark)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),

                          // Detailed Inspection Button & Winner Selection
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _openBidDetailInspectionModal(bid, auction),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.neonCyanDark,
                                    side: const BorderSide(color: AppColors.neonCyanDark, width: 1.2),
                                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                                    minimumSize: Size.zero,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  icon: const Icon(Icons.manage_search_outlined, size: 15),
                                  label: const Text('🔍 Teklif & Parça Ayrıntılarını İncele', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                ),
                              ),
                              if (canSelect && !isWinner) ...[
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  onPressed: () => _selectWinner(bid),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.neonGreenDark,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
                                    minimumSize: Size.zero,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  icon: const Icon(Icons.emoji_events_outlined, size: 14),
                                  label: const Text('Kazanan Seç', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ],
                          ),

                          if (isMyBid && auction.status == 'ACTIVE') ...[
                            const SizedBox(height: 4),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () => _withdrawMyBid(bid),
                                icon: const Icon(Icons.delete_outline, size: 14, color: AppColors.neonPinkDark),
                                label: const Text('Teklifimi İptal Et / Geri Çek', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.neonPinkDark)),
                              ),
                            ),
                          ],
                          if (isMyAuction && isWinner && auction.status == 'WINNER_SELECTED') ...[
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () => _cancelWinnerSelection(auction),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.neonPinkDark,
                                  side: const BorderSide(color: AppColors.neonPinkDark),
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                ),
                                icon: const Icon(Icons.undo, size: 15),
                                label: const Text('Kazanan Seçimini İptal Et & İhaleye Devam Et', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isAccent = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: isAccent ? AppColors.neonGreenDark : AppColors.textMain,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStateActionPanel(AuctionModel auction) {
    final bool isMyAuction = _isAuctionOwnedByCurrentUser(auction.owner);

    if (auction.status == 'WINNER_SELECTED') {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.neonCyanBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.neonCyan),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kazanan Seçildi — Ödeme Bekleniyor',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.neonCyanDark),
            ),
            const SizedBox(height: 4),
            Text(
              isMyAuction
                  ? 'Kazanan satıcıyı seçtiniz. 48 saat içerisinde ödeme yapıp dekont yükleyiniz.'
                  : 'İhaleyi kazandınız! Alıcının 48 saat içerisinde dekont yüklemesi bekleniyor.',
              style: const TextStyle(fontSize: 12, color: AppColors.textMain),
            ),
            _buildDeliveryAddressActionCard(auction, isMyAuction),
            _buildWinnerPartInspectionCard(auction),
            if (auction.paymentRejectionReason != null && auction.paymentRejectionReason!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.neonPinkBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.neonPink),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, size: 18, color: AppColors.neonPinkDark),
                        SizedBox(width: 6),
                        Text('Son Yüklenen Dekont Satıcı Tarafından Reddedildi!', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.neonPinkDark)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Satıcının Red Nedeni: "${auction.paymentRejectionReason}"',
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textMain, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    const Text('Lütfen banka transferini kontrol edip doğru dekontu yeniden yükleyiniz.', style: TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            Column(
              children: [
                if (isMyAuction) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _openPaymentModal(auction),
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonCyanDark, foregroundColor: Colors.white),
                      icon: const Icon(Icons.payment, size: 18),
                      label: const Text('Ödeme Yap / Dekont Yükle (EFT / Kredi Kartı)', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _cancelWinnerSelection(auction),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.neonPinkDark,
                        side: const BorderSide(color: AppColors.neonPinkDark),
                      ),
                      icon: const Icon(Icons.undo, size: 16),
                      label: const Text('Seçimi İptal Et & İhaleye Devam Et', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      );
    } else if (auction.status == 'PAYMENT_PENDING' || auction.status == 'PAYMENT_PROOF_UPLOADED') {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.neonGreenBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.neonGreen),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isMyAuction ? 'Ödeme Dekontunuz Yüklendi — Satıcı Onayı Bekleniyor' : 'Alıcı Ödeme Dekontunu Yükledi — Hesabınızı Kontrol Edin',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.neonGreenDark),
            ),
            const SizedBox(height: 4),
            Text(
              isMyAuction
                  ? 'Ödeme dekontunuz satıcıya iletildi. Satıcının banka hesabını kontrol edip ödemeyi onaylaması bekleniyor.'
                  : 'Alıcı ödemeyi yaptığını beyan etmiştir. Hesabınızı kontrol ettikten sonra ödemeyi onaylayınız.',
              style: const TextStyle(fontSize: 12, color: AppColors.textMain),
            ),
            const SizedBox(height: 10),

            // Dekont İnceleme / Görüntüleme Kartı (Tıklanabilir)
            InkWell(
              onTap: () => _openViewDekontModal(auction),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.neonGreenDark.withValues(alpha: 0.5), width: 1.2),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 4, offset: const Offset(0, 2)),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: AppColors.neonGreenBg, borderRadius: BorderRadius.circular(8)),
                      child: const Icon(Icons.receipt_long, color: AppColors.neonGreenDark, size: 22),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  auction.paymentProofFileName ?? 'banka_havale_dekont.pdf',
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.textMain),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                decoration: BoxDecoration(color: AppColors.neonGreenBg, borderRadius: BorderRadius.circular(4)),
                                child: const Text('YÜKLENDİ', style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.bold, color: AppColors.neonGreenDark)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          const Text('Banka ve ödeme dekontunu detaylı incelemek için dokununuz 🔍', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.neonGreenDark),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            _buildDeliveryAddressActionCard(auction, isMyAuction),
            _buildWinnerPartInspectionCard(auction),
            const SizedBox(height: 10),

            if (!isMyAuction) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    auction.status = 'PAYMENT_APPROVED';
                    await LocalStorageService.saveUserAuctions();
                    await ApiService.approvePayment(auction.id, auctionTitle: auction.title);

                    NotificationService.addNotification(
                      title: '💳 Ödemeniz Onaylandı!',
                      body: '"${auction.title}" ihalesi için yaptığınız ödeme satıcı tarafından onaylandı. Kargo gönderimi bekleniyor.',
                      recipient: auction.owner,
                    );

                    _showSnackBar('Ödeme onaylandı! Şimdi kargo gönderim bilgilerini girebilirsiniz.');
                    setState(() {});
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonGreenDark, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12)),
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: const Text('💳 Ödemeyi Onayla (Hesabıma Para Geçti)', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _openRejectPaymentProofModal(auction),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.neonPinkDark,
                    side: const BorderSide(color: AppColors.neonPinkDark),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text('❌ Ödeme Dekontunu Reddet / Hesabıma Para Geçmedi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ),
            ] else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.bgDarkHeader,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.neonGreen),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.hourglass_top_rounded, size: 16, color: AppColors.neonGreen),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Satıcının hesabına geçen tutarı onaylaması bekleniyor. Satıcı onayladığında kargo takip bilgisi burada yayınlanacaktır.',
                        style: TextStyle(fontSize: 11, color: Colors.white, height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _openViewDekontModal(auction),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.neonGreenDark,
                    side: const BorderSide(color: AppColors.neonGreenDark),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.remove_red_eye_outlined, size: 16),
                  label: const Text('📄 Yüklediğim Dekontu Görüntüle', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ),
            ],
          ],
        ),
      );
    } else if (auction.status == 'PAYMENT_APPROVED') {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.neonCyanBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.neonCyan),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.verified, color: AppColors.neonCyanDark, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '💳 Ödeme Onaylandı — Kargo Gönderimi Bekleniyor',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.neonCyanDark),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              isMyAuction
                  ? 'Ödemeniz satıcı tarafından onaylandı! Satıcının kargo takip bilgilerini sisteme girmesi bekleniyor.'
                  : 'Alıcının ödemesini onayladınız. Parçayı alıcının teslimat adresine kargolayınız.',
              style: const TextStyle(fontSize: 12, color: AppColors.textMain),
            ),
            _buildDeliveryAddressActionCard(auction, isMyAuction),
            _buildWinnerPartInspectionCard(auction),
            const SizedBox(height: 12),
            if (!isMyAuction) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _openShippingDetailsModal(auction),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonCyanDark, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12)),
                  icon: const Icon(Icons.local_shipping, size: 18),
                  label: const Text('🚚 Kargo Gönderim Bilgilerini Gir & Kargoya Ver', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ],
        ),
      );
    } else if (auction.status == 'SHIPPED') {
      final company = auction.shippingCompany ?? 'Yurtiçi Kargo';
      final tracking = auction.trackingNumber ?? 'Henüz Girilmedi';
      final note = auction.shippingNote ?? '';

      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.neonCyanBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.neonCyan),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.local_shipping, color: AppColors.neonCyanDark, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '🚚 Ürün Kargoya Verildi ($company)',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.neonCyanDark),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.bgDarkHeader,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.neonCyan),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Kargo Firması: $company',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: tracking));
                          _showSnackBar('Kargo takip numarası kopyalandı!');
                        },
                        child: const Row(
                          children: [
                            Icon(Icons.copy, size: 13, color: AppColors.neonCyan),
                            SizedBox(width: 4),
                            Text('Kopyala', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.neonCyan)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    'Takip No: $tracking',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.neonCyan, fontFamily: 'monospace'),
                  ),
                  if (note.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Gönderi Notu: $note',
                      style: const TextStyle(fontSize: 11, color: Colors.white70),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            _buildDeliveryAddressActionCard(auction, isMyAuction),
            _buildWinnerPartInspectionCard(auction),
            const SizedBox(height: 10),
            if (isMyAuction) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    setState(() => auction.status = 'COMPLETED');
                    await LocalStorageService.saveUserAuctions();
                    await ApiService.completeAuction(auction.id, auctionTitle: auction.title);

                    NotificationService.addNotification(
                      title: '⭐ İhale Süreci Tamamlandı!',
                      body: '"${auction.title}" teslimatı alıcı tarafından onaylandı ve alışveriş süreci başarıyla tamamlandı.',
                      recipient: auction.owner,
                    );
                    _showSnackBar('Tebrikler! İhale ve teslimat süreci tamamlandı.');
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonGreenDark, foregroundColor: Colors.white),
                  icon: const Icon(Icons.inventory_2, size: 18),
                  label: const Text('Ürünü Sorunsuz Teslim Aldım & Alışverişi Tamamla', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ] else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.bgDarkHeader,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.neonCyan),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.local_shipping_outlined, size: 16, color: AppColors.neonCyan),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Kargo alıcıya ulaştırılmak üzere yoldadır. Alıcının teslim onayı vermesi bekleniyor.',
                        style: TextStyle(fontSize: 11, color: Colors.white, height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    } else if (auction.status == 'COMPLETED') {
      final isMyAuction = _isAuctionOwnedByCurrentUser(auction.owner);

      BidModel? winBid;
      if (auction.winnerBidId != null) {
        winBid = auction.bids.firstWhere((b) => b.id == auction.winnerBidId, orElse: () => auction.bids.first);
      } else if (auction.bids.isNotEmpty) {
        winBid = auction.bestBid ?? auction.bids.first;
      }

      final myRatingScore = isMyAuction ? auction.buyerRatingScore : auction.sellerRatingScore;
      final myRatingComment = isMyAuction ? auction.buyerRatingComment : auction.sellerRatingComment;
      final otherRatingScore = isMyAuction ? auction.sellerRatingScore : auction.buyerRatingScore;
      final otherRatingComment = isMyAuction ? auction.sellerRatingComment : auction.buyerRatingComment;

      final targetName = isMyAuction
          ? (winBid != null ? winBid.seller.replaceAll('(Siz)', '').replaceAll('(Kazanan Satıcı)', '').trim() : 'Satıcı')
          : auction.owner.replaceAll('(Siz)', '').replaceAll('(İhale Sahibi)', '').trim();

      final otherRole = isMyAuction ? 'Satıcı' : 'Alıcı';

      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.neonGreenBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.neonGreen),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.stars_rounded, color: Colors.amber.shade700, size: 22),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    '🏆 İhale Tamamlandı! Karşılıklı Değerlendirme & Yorum',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.neonGreenDark),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              isMyAuction
                  ? 'Ürün teslimatı başarıyla tamamlandı. Satıcıyı değerlendirerek puan ve yorum bırakabilirsiniz.'
                  : 'Alıcı ürün teslimatını onayladı ve işlem tamamlandı. Alıcıyı değerlendirerek puan ve yorum bırakabilirsiniz.',
              style: const TextStyle(fontSize: 11.5, color: AppColors.textMain),
            ),
            const SizedBox(height: 10),

            // My rating status
            if (myRatingScore != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: AppColors.neonGreenDark, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '⭐ Puanınız: $myRatingScore / 5 ($otherRole: $targetName)',
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.textMain),
                          ),
                          if (myRatingComment != null && myRatingComment.isNotEmpty)
                            Text(
                              '"$myRatingComment"',
                              style: const TextStyle(fontSize: 10.5, fontStyle: FontStyle.italic, color: AppColors.textMuted),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ] else ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _openRatingModal(auction),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber.shade700,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.star, size: 18),
                  label: Text('⭐ $otherRole ($targetName) İçin Yıldız Ver & Yorum Yap', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                ),
              ),
              const SizedBox(height: 8),
            ],

            // Other party rating status
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.bgDarkHeader,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    otherRatingScore != null ? Icons.verified_user : Icons.schedule,
                    size: 14,
                    color: otherRatingScore != null ? AppColors.neonGreenDark : AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      otherRatingScore != null
                          ? '💬 $otherRole ($targetName) da sizi değerlendirdi: ⭐ $otherRatingScore / 5 ${otherRatingComment != null && otherRatingComment.isNotEmpty ? '• "$otherRatingComment"' : ''}'
                          : '⏳ $otherRole ($targetName) tarafından değerlendirme bekleniyor.',
                      style: const TextStyle(fontSize: 11, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    } else if (auction.status == 'DISPUTE_OPEN') {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.neonPinkBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.neonPink),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Uyuşmazlık Kaydı Açık', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.neonPinkDark)),
            const SizedBox(height: 4),
            const Text('Finans admini tarafından inceleme yürütülmektedir.', style: TextStyle(fontSize: 12, color: AppColors.textMain)),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => DisputeChatScreen(auction: auction)),
                  );
                },
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonPinkDark, foregroundColor: Colors.white),
                icon: const Icon(Icons.chat_bubble_outline, size: 18),
                label: const Text('Destek Konuşmasına Git', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  bool _isWinningSeller(AuctionModel auction, BidModel? winnerBid) {
    if (winnerBid == null) return false;
    return UserProfileService.isBidMine(winnerBid);
  }

  Widget _buildDisputeActionButton(AuctionModel auction) {
    // Uyuşmazlık zaten açılmışsa durum paneli (_buildStateActionPanel) tek yetkili olarak butonu gösterir.
    if (auction.status == 'DISPUTE_OPEN') {
      return const SizedBox.shrink();
    }

    // Anlaşmazlık / Destek Talebi bildir butonu yalnızca ihale süreci sonlandığında (kazanan belli olduğunda)
    // ihaleyi açan alıcı ile ihaleyi kazanan satıcı ekranına çıkmalı, diğer kullanıcılar görmemeli!
    final bool isWinnerDetermined = 
        auction.status == 'WINNER_SELECTED' ||
        auction.status == 'WAITING_PAYMENT' ||
        auction.status == 'PAYMENT_PENDING' ||
        auction.status == 'PAYMENT_PROOF_UPLOADED' ||
        auction.status == 'PAYMENT_APPROVED' ||
        auction.status == 'SHIPPED' ||
        auction.status == 'COMPLETED';

    if (!isWinnerDetermined) {
      return const SizedBox.shrink();
    }

    final bool isBuyer = _isAuctionOwnedByCurrentUser(auction.owner);

    BidModel? winnerBid;
    if (auction.winnerBidId != null && auction.bids.isNotEmpty) {
      try {
        winnerBid = auction.bids.firstWhere((b) => b.id == auction.winnerBidId);
      } catch (_) {
        if (auction.bids.isNotEmpty) winnerBid = auction.bids.first;
      }
    } else if (auction.bids.isNotEmpty) {
      winnerBid = auction.bestBid ?? auction.bids.first;
    }

    final bool isWinningSeller = _isWinningSeller(auction, winnerBid);
    final bool isAdmin = UserProfileService.currentIsAdmin;

    // KESİN YALITIM: Yalnızca ihaleyi açan alıcı veya ihaleyi kazanan satıcı (ya da platform hakemi admin) görebilir.
    if (!isBuyer && !isWinningSeller && !isAdmin) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () => _showOpenDisputeDialog(auction),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.neonPink,
            side: const BorderSide(color: AppColors.neonPink, width: 1.5),
            padding: const EdgeInsets.symmetric(vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: const Icon(Icons.warning_amber_rounded, size: 18),
          label: const Text(
            '🚨 Anlaşmazlık / Destek Talebi Bildir',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
      ),
    );
  }

  void _showOpenDisputeDialog(AuctionModel auction) {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AppColors.neonPink, width: 1.5)),
        title: const Row(
          children: [
            Icon(Icons.report_problem, color: AppColors.neonPinkDark),
            SizedBox(width: 8),
            Text('Anlaşmazlık / Destek Talebi', style: TextStyle(color: AppColors.textMain, fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'İhale, ödeme veya ürün teslimatı ile ilgili yaşadığınız sorunu açıklayın. Finans adminimiz inceleme başlatacaktır.',
              style: TextStyle(color: AppColors.textMain, fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              maxLines: 4,
              style: const TextStyle(color: AppColors.textMain, fontSize: 13, fontWeight: FontWeight.w500),
              decoration: InputDecoration(
                hintText: 'Sorun açıklaması (örn: Hatalı parça gönderildi, ödeme onaylanmadı...)',
                hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                fillColor: AppColors.bgSubtle,
                filled: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.neonPinkDark, width: 1.5)),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              final reasonText = reasonCtrl.text.trim();
              Navigator.pop(ctx);
              setState(() {
                auction.status = 'DISPUTE_OPEN';
                auction.disputeReason = reasonText;
              });

              // Send dispute notification to Django Backend Database
              await ApiService.openDisputeOnBackend(
                auctionId: auction.id,
                auctionTitle: auction.title,
                reason: reasonText,
                email: UserProfileService.currentEmail,
                userName: UserProfileService.currentUserName,
              );
              await LocalStorageService.saveUserAuctions();

              _showSnackBar('🚨 Anlaşmazlık kaydı açıldı ve sisteme iletildi! Destek ekranına yönlendiriliyorsunuz.');
              if (mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => DisputeChatScreen(auction: auction, initialReason: reasonText)),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonPinkDark, foregroundColor: Colors.white),
            icon: const Icon(Icons.send, size: 16),
            label: const Text('Talebi Başlat ve Bağlan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildWinnerBuyerChatWidget(AuctionModel auction) {
    if (auction.winnerBidId == null && auction.status == 'ACTIVE' && auction.status == 'EXPIRED' && auction.status == 'CANCELLED') {
      return const SizedBox.shrink();
    }

    BidModel? winnerBid;
    if (auction.winnerBidId != null && auction.bids.isNotEmpty) {
      try {
        winnerBid = auction.bids.firstWhere((b) => b.id == auction.winnerBidId);
      } catch (_) {
        if (auction.bids.isNotEmpty) winnerBid = auction.bids.first;
      }
    } else if (auction.bids.isNotEmpty && auction.status != 'ACTIVE' && auction.status != 'CANCELLED' && auction.status != 'EXPIRED') {
      winnerBid = auction.bestBid ?? auction.bids.first;
    }

    if (winnerBid == null) return const SizedBox.shrink();

    // AUTOMATIC ROLE DETECTION:
    // Auction Owner is ALWAYS Buyer, Winning Seller is ALWAYS Seller.
    final bool isBuyer = _isAuctionOwnedByCurrentUser(auction.owner);

    final buyerName = auction.owner.replaceAll('(Siz)', '').replaceAll('(Alıcı)', '').trim();
    final sellerName = winnerBid.seller.replaceAll('(Siz)', '').replaceAll('(Satıcı)', '').replaceAll('(Kazanan Satıcı)', '').trim();

    final myEmail = UserProfileService.currentEmail.toLowerCase().trim();
    final myName = UserProfileService.currentUserName.replaceAll('(Siz)', '').trim();
    final recipientName = isBuyer ? sellerName : buyerName;

    final messages = MockAuctionRepository.directMessagesStore[auction.id] ?? [];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.neonCyanDark, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.neonCyan.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: AppColors.bgDarkHeader,
              borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Row(
              children: [
                const Icon(Icons.chat_bubble, color: AppColors.neonCyan, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '💬 İhale Özel İletişim (Alıcı ↔️ Satıcı)',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Alıcı: $buyerName  •  Satıcı: $sellerName',
                        style: const TextStyle(fontSize: 10.5, color: AppColors.neonCyan),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isBuyer ? AppColors.neonCyanBg : AppColors.neonGreenBg,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: isBuyer ? AppColors.neonCyan : AppColors.neonGreen),
                  ),
                  child: Text(
                    isBuyer ? '👤 Alıcısınız' : '🏪 Satıcısınız',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isBuyer ? AppColors.neonCyanDark : AppColors.neonGreenDark),
                  ),
                ),
              ],
            ),
          ),
          Container(
            constraints: const BoxConstraints(maxHeight: 260, minHeight: 70),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.forum_outlined, size: 28, color: AppColors.textMuted),
                          const SizedBox(height: 6),
                          Text(
                            'Henüz mesaj yazılmadı. $recipientName kişisiyle kargo ve teslimat detaylarını buradan mesajlaşabilirsiniz.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                  )
                : RawScrollbar(
                    thumbVisibility: true,
                    controller: _directChatScrollController,
                    thumbColor: AppColors.neonCyanDark.withValues(alpha: 0.6),
                    radius: const Radius.circular(8),
                    thickness: 4,
                    child: ListView.builder(
                      controller: _directChatScrollController,
                      shrinkWrap: true,
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: messages.length,
                      itemBuilder: (ctx, idx) {
                        final msg = messages[idx];
                        final msgSenderEmail = (msg['senderEmail']?.toString() ?? '').toLowerCase().trim();
                        final msgSenderName = (msg['senderName']?.toString() ?? msg['sender']?.toString() ?? '').trim();
                        final msgSenderRole = msg['senderRole']?.toString() ?? '';
                        final text = msg['text']?.toString() ?? '';
                        final time = msg['time']?.toString() ?? 'Az önce';
                        final bool isSystem = msgSenderRole == 'SYSTEM' || msg['senderId'] == 'system-bot' || msgSenderName.contains('Sistemi') || msgSenderName.contains('Uyarısı');

                        // EXACT USER IS_ME DETECTION:
                        bool isMe = false;
                        if (!isSystem) {
                          if (msgSenderEmail.isNotEmpty && myEmail.isNotEmpty) {
                            isMe = (msgSenderEmail == myEmail);
                          } else {
                            if (isBuyer) {
                              isMe = msgSenderRole == 'BUYER' || msgSenderName.contains('Alıcı') || msgSenderName == myName;
                            } else {
                              isMe = msgSenderRole == 'SELLER' || msgSenderName.contains('Satıcı') || msgSenderName == myName;
                            }
                          }
                        }

                        final String bubbleTitle;
                        if (isSystem) {
                          bubbleTitle = '🤖 Sistem Uyarısı';
                        } else if (isMe) {
                          bubbleTitle = 'Siz (${isBuyer ? 'Alıcı' : 'Satıcı'})';
                        } else {
                          bubbleTitle = (msgSenderRole == 'BUYER' || msgSenderName.contains('Alıcı'))
                              ? '👤 Alıcı ($buyerName)'
                              : '🏪 Kazanan Satıcı ($sellerName)';
                        }

                        return Align(
                          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            constraints: BoxConstraints(maxWidth: MediaQuery.of(ctx).size.width * 0.75),
                            decoration: BoxDecoration(
                              color: isMe
                                  ? AppColors.neonCyanDark
                                  : (isSystem ? AppColors.neonPinkBg : AppColors.bgSubtle),
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(12),
                                topRight: const Radius.circular(12),
                                bottomLeft: Radius.circular(isMe ? 12 : 0),
                                bottomRight: Radius.circular(isMe ? 0 : 12),
                              ),
                              border: Border.all(
                                color: isMe
                                    ? AppColors.neonCyan
                                    : (isSystem ? AppColors.neonPink : AppColors.border),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                              children: [
                                Text(
                                  bubbleTitle,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: isMe
                                        ? Colors.white70
                                        : (isSystem ? AppColors.neonPinkDark : AppColors.neonCyanDark),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  text,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: isMe ? Colors.white : AppColors.textMain,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  time,
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: isMe ? Colors.white60 : AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _directChatInputController,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendDirectChatMessage(
                      auction,
                      isBuyer: isBuyer,
                      buyerName: buyerName,
                      sellerName: sellerName,
                    ),
                    decoration: InputDecoration(
                      hintText: '$recipientName kişisine mesaj yazınız...',
                      hintStyle: const TextStyle(fontSize: 12),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.neonCyanDark,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => _sendDirectChatMessage(
                    auction,
                    isBuyer: isBuyer,
                    buyerName: buyerName,
                    sellerName: sellerName,
                  ),
                  child: const Text('💬 Gönder', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendDirectChatMessage(
    AuctionModel auction, {
    required bool isBuyer,
    required String buyerName,
    required String sellerName,
  }) async {
    final text = _directChatInputController.text.trim();
    if (text.isEmpty) return;

    final now = DateTime.now();
    final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    final myEmail = UserProfileService.currentEmail.toLowerCase().trim();
    final myName = UserProfileService.currentUserName.replaceAll('(Siz)', '').trim();
    final role = isBuyer ? 'BUYER' : 'SELLER';
    final mySenderName = isBuyer ? '$buyerName (Alıcı)' : '$sellerName (Kazanan Satıcı)';
    final recipientName = isBuyer ? sellerName : buyerName;

    final newMsg = {
      'id': 'msg-${now.millisecondsSinceEpoch}',
      'senderEmail': myEmail,
      'senderName': myName,
      'sender': mySenderName,
      'senderRole': role,
      'text': text,
      'time': timeStr,
      'createdAt': now.toIso8601String(),
    };

    MockAuctionRepository.directMessagesStore.putIfAbsent(auction.id, () => []).add(newMsg);
    await LocalStorageService.saveUserAuctions();

    NotificationService.addNotification(
      title: '💬 Yeni İhale Mesajı',
      body: '"${auction.title}" ihalesi için $mySenderName: "$text"',
      recipient: recipientName,
    );

    _directChatInputController.clear();
    setState(() {});
    _scrollToChatBottom(animated: true);
  }

  void _openShippingDetailsModal(AuctionModel auction) {
    String selectedCompany = 'Yurtiçi Kargo';
    final trackingCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    final List<String> companies = [
      'Yurtiçi Kargo',
      'MNG Kargo',
      'Aras Kargo',
      'Sürat Kargo',
      'PTT Kargo',
      'Trendyol Express',
      'HepsiJet',
      'Özel Kurye / Elden Teslim',
    ];

    final buyerAddress = (auction.deliveryAddress != null && auction.deliveryAddress!.trim().isNotEmpty)
        ? auction.deliveryAddress!.trim()
        : UserProfileService.getDeliveryAddressFor(auction.owner, ownerId: auction.ownerId).trim();
    final buyerName = auction.owner.replaceAll('(Siz)', '').replaceAll('(İhale Sahibi)', '').replaceAll('(Alıcı)', '').trim();
    final buyerPhone = UserProfileService.userPhoneStore[auction.ownerId.toLowerCase().trim()] ??
        UserProfileService.userPhoneStore[auction.owner.toLowerCase().trim()] ??
        '+90 (535) 123 45 67';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.local_shipping, color: AppColors.neonCyanDark),
                        SizedBox(width: 8),
                        Text('Kargo Gönderim Bilgilerini Gir', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                const SizedBox(height: 4),
                const Text('Alıcının kargoyu anlık takip edebilmesi için gerçek kargo ve takip bilgilerini giriniz.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                const Divider(height: 20),

                // Alıcı Açık Adres ve İletişim Kartı
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.pin_drop, color: AppColors.neonCyanDark, size: 16),
                          const SizedBox(width: 6),
                          const Expanded(
                            child: Text(
                              '📍 Alıcı Teslimat Adresi',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (buyerAddress.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: () {
                                final fullText = 'Alıcı: $buyerName\nTel: $buyerPhone\nŞehir: ${auction.city} / ${auction.district}\nAdres: $buyerAddress';
                                Clipboard.setData(ClipboardData(text: fullText));
                                _showSnackBar('📋 Alıcı ve teslimat adresi panoya kopyalandı!');
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.neonCyanBg,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: AppColors.neonCyan),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.copy, size: 11, color: AppColors.neonCyanDark),
                                    SizedBox(width: 3),
                                    Text('Kopyala', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.neonCyanDark)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('Alıcı: $buyerName  •  Tel: $buyerPhone', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textMain)),
                      const SizedBox(height: 2),
                      Text(
                        buyerAddress.isNotEmpty ? '$buyerAddress (${auction.city} / ${auction.district})' : '⚠️ Alıcı henüz açık adres girmemiştir.',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: buyerAddress.isNotEmpty ? FontWeight.normal : FontWeight.bold,
                          color: buyerAddress.isNotEmpty ? AppColors.textMain : Colors.amber.shade900,
                        ),
                      ),
                    ],
                  ),
                ),

                const Text('📦 Kargo Firması Seçiniz *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppColors.bgSubtle,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedCompany,
                      isExpanded: true,
                      dropdownColor: AppColors.bgCard,
                      items: companies.map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 13)))).toList(),
                      onChanged: (val) {
                        if (val != null) setModalState(() => selectedCompany = val);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                const Text('🔢 Kargo Takip Numarası *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                TextField(
                  controller: trackingCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Örn: 98749201234',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 14),

                const Text('📝 Gönderi Notu (İsteğe Bağlı)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Örn: Balonlu ambalaj ile paketlendi, kırılabilir etiketli.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonGreenDark),
                    icon: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                    label: const Text('📦 Kargoya Verildi Olarak Kaydet & Alıcıya Bildir', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12.5)),
                    onPressed: () async {
                      final trackingNo = trackingCtrl.text.trim();
                      if (trackingNo.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Lütfen kargo takip numarasını giriniz.'), backgroundColor: AppColors.neonPinkDark),
                        );
                        return;
                      }

                      auction.shippingCompany = selectedCompany;
                      auction.trackingNumber = trackingNo;
                      auction.shippingNote = noteCtrl.text.trim();
                      auction.status = 'SHIPPED';

                      await LocalStorageService.saveUserAuctions();
                      await ApiService.shipAuction(
                        auction.id,
                        company: selectedCompany,
                        tracking: trackingNo,
                        note: noteCtrl.text.trim(),
                        auctionTitle: auction.title,
                      );

                      NotificationService.addNotification(
                        title: '🚚 İhaleniz Kargoya Verildi!',
                        body: '"${auction.title}" ihalesi $selectedCompany ($trackingNo) ile kargolandı.',
                        recipient: auction.owner,
                      );

                      Navigator.pop(ctx);
                      _showSnackBar('Ödeme onaylandı ve kargo takip bilgisi alıcıya iletildi!');
                      setState(() {});
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openRejectPaymentProofModal(AuctionModel auction) {
    final reasonCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.cancel_outlined, color: AppColors.neonPinkDark),
                      SizedBox(width: 8),
                      Text('Ödeme Dekontunu Reddet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.neonPinkDark)),
                    ],
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const SizedBox(height: 4),
              const Text('Alıcının yüklediği ödeme dekontunu onaylamıyorsanız reddetme nedenini açıklayınız.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              const Divider(height: 20),

              const Text('❌ Reddetme Nedeni *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              TextField(
                controller: reasonCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Örn: Banka hesabıma ödeme geçmedi / Dekont tutarı yetersiz / Okunamıyor.',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonPinkDark),
                  icon: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                  label: const Text('❌ Dekontu Reddet & Alıcıya Bildir', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                  onPressed: () async {
                    final reason = reasonCtrl.text.trim();
                    if (reason.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Lütfen reddetme nedenini açıklayınız.'), backgroundColor: AppColors.neonPinkDark),
                      );
                      return;
                    }

                    auction.paymentRejectionReason = reason;
                    auction.status = 'WINNER_SELECTED';

                    await LocalStorageService.saveUserAuctions();
                    await ApiService.rejectPayment(auction.id, reason, auctionTitle: auction.title);

                    final now = DateTime.now();
                    final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
                    final systemMsg = {
                      'id': 'msg-${now.millisecondsSinceEpoch}',
                      'sender': UserProfileService.currentUserName,
                      'senderId': UserProfileService.currentUserId,
                      'text': '⚠️ Satıcı ödeme dekontunu reddetti! Red Nedeni: "$reason". Lütfen banka hesabını kontrol edip yeni dekont yükleyiniz.',
                      'time': timeStr,
                      'createdAt': now.toIso8601String(),
                    };
                    MockAuctionRepository.directMessagesStore.putIfAbsent(auction.id, () => []).add(systemMsg);

                    NotificationService.addNotification(
                      title: '❌ Ödeme Dekontunuz Reddedildi!',
                      body: '"${auction.title}" ihalesi için ödeme dekontunuz satıcı tarafından reddedildi. Nedeni: "$reason"',
                      recipient: auction.owner,
                    );

                    Navigator.pop(ctx);
                    _showSnackBar('Ödeme dekontu reddedildi ve alıcı bilgilendirildi.', isError: true);
                    setState(() {});
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openDekontFilePickerModal(AuctionModel auction, BuildContext parentCtx) {
    String? selectedFileName;
    String? selectedFileType;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.upload_file, color: AppColors.neonCyanDark),
                      SizedBox(width: 8),
                      Text('Ödeme Dekontu Yüklenecek Dosya', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const SizedBox(height: 4),
              const Text('Ödeme dekontunuzu fotoğraf galerinizden, kameradan veya belgelerinizden seçiniz.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              const Divider(height: 20),

              if (selectedFileName == null) ...[
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: AppColors.neonCyanBg, borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.photo_library, color: AppColors.neonCyanDark),
                  ),
                  title: const Text('📱 Galeriden Fotoğraf Seç', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  subtitle: const Text('Ekran görüntüsü veya dekont resmini galerinizden yükleyin', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  onTap: () {
                    setModalState(() {
                      selectedFileName = 'dekont_banka_transferi_${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}.jpg';
                      selectedFileType = 'IMAGE';
                    });
                  },
                ),
                const SizedBox(height: 6),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: AppColors.neonGreenBg, borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.picture_as_pdf, color: AppColors.neonGreenDark),
                  ),
                  title: const Text('📁 Dosyalardan PDF / Belge Seç', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  subtitle: const Text('Banka mobil uygulamasından indirdiğiniz PDF dekont dosyasını seçin', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  onTap: () {
                    setModalState(() {
                      selectedFileName = 'banka_dekont_transfer_${auction.auctionNo.replaceAll('#', '')}.pdf';
                      selectedFileType = 'PDF';
                    });
                  },
                ),
                const SizedBox(height: 6),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: AppColors.neonYellowBg, borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.camera_alt, color: AppColors.neonYellowDark),
                  ),
                  title: const Text('📷 Kameradan Fiş / Dekont Çek', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  subtitle: const Text('Banka fişini doğrudan kameranızla fotoğraflayın', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  onTap: () {
                    setModalState(() {
                      selectedFileName = 'kamera_dekont_foto_${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}.jpg';
                      selectedFileType = 'CAMERA';
                    });
                  },
                ),
              ] else ...[
                // Selected File Card Preview
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.bgDarkHeader,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.neonCyan),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        selectedFileType == 'PDF' ? Icons.picture_as_pdf : Icons.image,
                        size: 32,
                        color: selectedFileType == 'PDF' ? AppColors.neonPinkDark : AppColors.neonCyan,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Seçilen Dekont Dosyası:', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                            Text(
                              selectedFileName!,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const Text('🟢 Yüklemeye Hazır (Doğrulandı)', style: TextStyle(fontSize: 10, color: AppColors.neonGreenDark, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh, color: AppColors.neonCyan),
                        onPressed: () => setModalState(() => selectedFileName = null),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonCyanDark),
                    icon: const Icon(Icons.send, color: Colors.white, size: 18),
                    label: const Text('📄 Dekontu Satıcıya Gönder & Onaya Sun', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    onPressed: () async {
                      auction.paymentProofFileName = selectedFileName;
                      auction.paymentProofUrl = selectedFileName;
                      auction.paymentProofUploadedAt = DateTime.now();
                      auction.paymentRejectionReason = null;
                      auction.status = 'PAYMENT_PROOF_UPLOADED';

                      await LocalStorageService.saveUserAuctions();
                      await ApiService.uploadPaymentProof(
                        auction.id,
                        selectedFileName!,
                        auctionTitle: auction.title,
                        fileUrl: selectedFileName,
                      );

                      NotificationService.addNotification(
                        title: '🧾 Ödeme Dekontu Yüklendi!',
                        body: '"${auction.title}" ihaleniz için $selectedFileName havale dekontu yüklendi. Satıcı onayı bekleniyor.',
                        recipient: auction.owner,
                      );

                      Navigator.pop(ctx);
                      Navigator.pop(parentCtx);

                      _showSnackBar('"$selectedFileName" başarıyla yüklendi ve satıcı onayına sunuldu!');
                      setState(() {});
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _openViewDekontModal(AuctionModel auction) {
    BidModel? winBid;
    if (auction.winnerBidId != null) {
      winBid = auction.bids.firstWhere((b) => b.id == auction.winnerBidId, orElse: () => auction.bids.first);
    } else if (auction.bids.isNotEmpty) {
      winBid = auction.bestBid ?? auction.bids.first;
    }

    final double amount = winBid?.amount ?? 0.0;
    final String sellerName = winBid != null
        ? winBid.seller.replaceAll('(Siz)', '').replaceAll('(Kazanan Satıcı)', '').trim()
        : 'Satıcı';
    final String sellerEmail = winBid?.sellerEmail ?? 'destek@yedekparcadeposu.com';
    final String buyerName = auction.owner.replaceAll('(Siz)', '').replaceAll('(İhale Sahibi)', '').trim();
    final String fileName = auction.paymentProofFileName ?? 'banka_transfer_dekont_${auction.auctionNo.replaceAll('#', '')}.pdf';
    final bool isPdf = fileName.toLowerCase().endsWith('.pdf');
    final String uploadDate = auction.paymentProofUploadedAt != null
        ? '${auction.paymentProofUploadedAt!.day.toString().padLeft(2, '0')}.${auction.paymentProofUploadedAt!.month.toString().padLeft(2, '0')}.${auction.paymentProofUploadedAt!.year} ${auction.paymentProofUploadedAt!.hour.toString().padLeft(2, '0')}:${auction.paymentProofUploadedAt!.minute.toString().padLeft(2, '0')}'
        : 'Bugün (Doğrulandı)';

    final bool isMyAuction = _isAuctionOwnedByCurrentUser(auction.owner);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.9),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Modal Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: AppColors.neonGreenBg, borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.receipt_long, color: AppColors.neonGreenDark, size: 22),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Resmi Banka Ödeme Dekontu', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textMain)),
                            Text('İhale No: ${auction.auctionNo}', style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
                          ],
                        ),
                      ],
                    ),
                    IconButton(icon: const Icon(Icons.close, color: AppColors.textMuted), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                const Divider(height: 20),

                // Bank Receipt Visual Slip (Resmi Banka EFT / Havale Belgesi Görünümü)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade300, width: 1.2),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, 4)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Bank Header & Watermark
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: AppColors.neonCyanDark,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.account_balance, color: Colors.white, size: 18),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('TÜRKİYE BANKALAR BİRLİĞİ', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.grey)),
                                  const Text('EFT / HAVALE DEKONTU', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.textMain)),
                                ],
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.neonGreenBg,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.neonGreenDark),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_circle, color: AppColors.neonGreenDark, size: 12),
                                SizedBox(width: 4),
                                Text('İŞLEM BAŞARILI', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: AppColors.neonGreenDark)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Divider(height: 1, thickness: 1),
                      const SizedBox(height: 14),

                      // Amount Hero Display
                      Center(
                        child: Column(
                          children: [
                            const Text('TRANSFER EDİLEN TOPLAM TUTAR', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
                            const SizedBox(height: 4),
                            Text(
                              '₺${amount.toStringAsFixed(0)}',
                              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.neonGreenDark, letterSpacing: -0.5),
                            ),
                            const Text('TRY (Türk Lirası) • Masrafsız / Hızlı Transfer', style: TextStyle(fontSize: 10.5, color: Colors.grey)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Details Grid
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          children: [
                            _buildDekontDetailRow('Gönderen (Alıcı):', '$buyerName (${auction.ownerId.isNotEmpty ? auction.ownerId : UserProfileService.currentEmail})'),
                            const Divider(height: 12),
                            _buildDekontDetailRow('Alıcı (Satıcı):', '$sellerName ($sellerEmail)'),
                            const Divider(height: 12),
                            _buildDekontDetailRow('İhale Başlığı:', auction.title),
                            const Divider(height: 12),
                            _buildDekontDetailRow('Açıklama / Not:', 'İhale No: ${auction.auctionNo} - Parça Bedeli'),
                            const Divider(height: 12),
                            _buildDekontDetailRow('İşlem Referans No:', 'REF-${DateTime.now().millisecondsSinceEpoch.toString().substring(3)}'),
                            const Divider(height: 12),
                            _buildDekontDetailRow('Transfer Tarihi:', uploadDate),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Attached File Pill
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: isPdf ? const Color(0xFFFFF1F2) : const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: isPdf ? const Color(0xFFFDA4AF) : const Color(0xFF86EFAC)),
                        ),
                        child: Row(
                          children: [
                            Icon(isPdf ? Icons.picture_as_pdf : Icons.image, color: isPdf ? AppColors.neonPinkDark : AppColors.neonGreenDark, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(fileName, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                                  Text(isPdf ? 'Dijital İmzalı PDF Belgesi' : 'Fotoğraf Dekont Belgesi', style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
                                ],
                              ),
                            ),
                            const Icon(Icons.verified_user, color: AppColors.neonGreenDark, size: 16),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textMain,
                          side: const BorderSide(color: AppColors.border),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: const Text('İndir / Kaydet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                        onPressed: () {
                          _showSnackBar('"$fileName" cihazınıza başarıyla indirildi.');
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.neonCyanDark,
                          side: const BorderSide(color: AppColors.neonCyanDark),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.share, size: 18),
                        label: const Text('Paylaş', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                        onPressed: () {
                          _showSnackBar('Dekont paylaşım bağlantısı oluşturuldu.');
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Buyer / Seller contextual actions
                if (isMyAuction) ...[
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openDekontFilePickerModal(auction, context);
                      },
                      icon: const Icon(Icons.replay, size: 16, color: AppColors.neonYellowDark),
                      label: const Text('🔄 Yeni / Farklı Dekont Yükle & Güncelle', style: TextStyle(color: AppColors.neonYellowDark, fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                  ),
                ] else ...[
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.neonGreenDark,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.check_circle, size: 18),
                          label: const Text('💳 Ödemeyi Onayla', style: TextStyle(fontWeight: FontWeight.bold)),
                          onPressed: () async {
                            Navigator.pop(ctx);
                            auction.status = 'PAYMENT_APPROVED';
                            await LocalStorageService.saveUserAuctions();
                            await ApiService.approvePayment(auction.id, auctionTitle: auction.title);

                            NotificationService.addNotification(
                              title: '💳 Ödemeniz Onaylandı!',
                              body: '"${auction.title}" ihalesi için yaptığınız ödeme satıcı tarafından onaylandı. Kargo gönderimi bekleniyor.',
                              recipient: auction.owner,
                            );

                            _showSnackBar('Ödeme onaylandı! Şimdi kargo gönderim bilgilerini girebilirsiniz.');
                            setState(() {});
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.neonPinkDark,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.cancel, size: 18),
                          label: const Text('❌ Reddet', style: TextStyle(fontWeight: FontWeight.bold)),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _openRejectPaymentProofModal(auction);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDekontDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.textMain),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  void _showIbanRequiredDialog(String actionGoal) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.account_balance_outlined, color: AppColors.neonPinkDark, size: 22),
            SizedBox(width: 8),
            Text('IBAN Bilgisi Zorunludur', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          ],
        ),
        content: Text(
          '$actionGoal için banka IBAN bilgilerinizi profilinizden tanımlamanız gerekmektedir.\n\nLütfen profilinizden IBAN ve banka hesap bilgilerinizi ekleyiniz.',
          style: const TextStyle(fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Vazgeç', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.neonCyanDark,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.account_balance_wallet, size: 16, color: Colors.white),
            label: const Text('Profilime Git & IBAN Ekle', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            onPressed: () {
              Navigator.pop(dialogCtx);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showLocationRequiredDialog(String actionGoal) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Colors.amber, width: 1.5),
        ),
        title: const Row(
          children: [
            Icon(Icons.location_off, color: Colors.amber, size: 22),
            SizedBox(width: 8),
            Text('Konum Bilgisi Zorunludur', style: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.bold, fontSize: 15)),
          ],
        ),
        content: Text(
          '$actionGoal için lütfen öncelikle profilinizden İl ve İlçe konum bilgilerinizi tanımlayınız.',
          style: const TextStyle(color: AppColors.textMain, fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Vazgeç', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber.shade800,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.person, size: 16, color: Colors.white),
            label: const Text('Profilime Git & Konum Ekle', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            onPressed: () {
              Navigator.pop(dialogCtx);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
            },
          ),
        ],
      ),
    );
  }

  void _openAddBidSheet() {
    if (_isAuctionOwnedByCurrentUser(widget.auction.owner)) {
      _showSnackBar('Kendi açtığınız ihaleye teklif veremezsiniz.', isError: true);
      return;
    }

    if (!UserProfileService.hasValidIban()) {
      _showIbanRequiredDialog('İhalelere teklif verebilmek');
      return;
    }

    if (!UserProfileService.hasLocationInfo()) {
      _showLocationRequiredDialog('İhalelere teklif verebilmek');
      return;
    }

    String selectedOfferCondition = widget.auction.partConditionPreference == 'IKINCI_EL' ? 'IKINCI_EL' : 'SIFIR';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        final mediaQuery = MediaQuery.of(context);
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              constraints: BoxConstraints(
                maxHeight: mediaQuery.size.height * 0.85,
              ),
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: mediaQuery.viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  const Text('Satıcı Olarak Teklif Ver', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textMain)),
                  const SizedBox(height: 14),

                  // Seller Part Condition Choice (Single Select Only)
                  const Text('Satılacak Parçanın Durumu (Tek Seçim Yapınız)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setSheetState(() => selectedOfferCondition = 'SIFIR'),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                            decoration: BoxDecoration(
                              color: selectedOfferCondition == 'SIFIR'
                                  ? AppColors.neonCyanDark
                                  : AppColors.bgSubtle,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selectedOfferCondition == 'SIFIR'
                                    ? AppColors.neonCyan
                                    : AppColors.border,
                                width: selectedOfferCondition == 'SIFIR' ? 1.8 : 1,
                              ),
                              boxShadow: selectedOfferCondition == 'SIFIR'
                                  ? [BoxShadow(color: AppColors.neonCyan.withValues(alpha: 0.3), blurRadius: 8)]
                                  : [],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '✨ Sıfır Parça',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w900,
                                    color: selectedOfferCondition == 'SIFIR' ? Colors.white : AppColors.textMain,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setSheetState(() => selectedOfferCondition = 'IKINCI_EL'),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                            decoration: BoxDecoration(
                              color: selectedOfferCondition == 'IKINCI_EL'
                                  ? Colors.amber.shade900
                                  : AppColors.bgSubtle,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selectedOfferCondition == 'IKINCI_EL'
                                    ? Colors.amber.shade500
                                    : AppColors.border,
                                width: selectedOfferCondition == 'IKINCI_EL' ? 1.8 : 1,
                              ),
                              boxShadow: selectedOfferCondition == 'IKINCI_EL'
                                  ? [BoxShadow(color: Colors.amber.shade700.withValues(alpha: 0.35), blurRadius: 8)]
                                  : [],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '♻️ İkinci El / Çıkma',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w900,
                                    color: selectedOfferCondition == 'IKINCI_EL' ? Colors.white : AppColors.textMain,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  TextField(
                    controller: _bidAmountController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Teklif Tutarı (₺) *',
                      hintText: 'Örn: 1450',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: _bidPartBrandController,
                    decoration: InputDecoration(
                      labelText: 'Parça Markası / OEM No (İsteğe Bağlı)',
                      hintText: 'Örn: Bosch, Valeo, Orijinal Mopar, Magneti Marelli',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: _bidWarrantyController,
                    decoration: InputDecoration(
                      labelText: 'Garanti Kapsamı & Süresi (İsteğe Bağlı)',
                      hintText: 'Örn: 1 Yıl Birebir Değişim Garantili / 6 Ay Satıcı Garantisi',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: _bidDeliveryTimeController,
                    decoration: InputDecoration(
                      labelText: 'Teslimat & Kargo Süresi (İsteğe Bağlı)',
                      hintText: 'Örn: Aynı Gün Ücretsiz Kargo / 1-2 İş Günü / Elden Teslim',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: _bidNoteController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Teklif Notu & Açıklama (İsteğe Bağlı)',
                      hintText: 'Örn: Orijinal kutusunda, faturalı ve montaja hazır sorunsuz parça.',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),

              // Seller Part Photo Upload Box
              const Text('Sunulacak Parça Fotoğrafı Yükle', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              StatefulBuilder(
                builder: (context, setSheetState) {
                  return GestureDetector(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        backgroundColor: AppColors.bgCard,
                        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                        builder: (ctx) => Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('Satılacak Parçanın Fotoğrafı', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 12),
                              ListTile(
                                leading: const Icon(Icons.camera_alt, color: AppColors.neonCyanDark),
                                title: const Text('Kameradan Fotoğraf Çek'),
                                onTap: () async {
                                  Navigator.pop(ctx);
                                  try {
                                    final picker = ImagePicker();
                                    final picked = await picker.pickImage(source: ImageSource.camera, maxWidth: 1200, maxHeight: 1200, imageQuality: 85);
                                    if (picked != null) {
                                      setSheetState(() => _bidPhotoUrl = picked.path);
                                    } else {
                                      setSheetState(() => _bidPhotoUrl = 'https://images.unsplash.com/photo-1617814076367-b759c7d7e738?auto=format&fit=crop&w=800&q=80');
                                    }
                                  } catch (_) {
                                    setSheetState(() => _bidPhotoUrl = 'https://images.unsplash.com/photo-1617814076367-b759c7d7e738?auto=format&fit=crop&w=800&q=80');
                                  }
                                },
                              ),
                              ListTile(
                                leading: const Icon(Icons.photo_library, color: AppColors.neonGreenDark),
                                title: const Text('Galeriden Fotoğraf Seç'),
                                onTap: () async {
                                  Navigator.pop(ctx);
                                  try {
                                    final picker = ImagePicker();
                                    final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1200, maxHeight: 1200, imageQuality: 85);
                                    if (picked != null) {
                                      setSheetState(() => _bidPhotoUrl = picked.path);
                                    } else {
                                      setSheetState(() => _bidPhotoUrl = 'https://images.unsplash.com/photo-1603584173870-7f23fdae1b7a?auto=format&fit=crop&w=800&q=80');
                                    }
                                  } catch (_) {
                                    setSheetState(() => _bidPhotoUrl = 'https://images.unsplash.com/photo-1603584173870-7f23fdae1b7a?auto=format&fit=crop&w=800&q=80');
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    child: Container(
                      height: 80,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.bgSubtle,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _bidPhotoUrl != null ? AppColors.neonGreen : AppColors.border,
                          width: _bidPhotoUrl != null ? 1.5 : 1,
                        ),
                      ),
                      child: _bidPhotoUrl != null
                          ? Row(
                              children: [
                                ClipRRect(
                                  borderRadius: const BorderRadius.horizontal(left: Radius.circular(9)),
                                  child: _buildImagePreview(_bidPhotoUrl!, width: 100, height: 80, fit: BoxFit.cover),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('✓ Parça Fotoğrafı Eklendi', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.neonGreenDark)),
                                      Text('Fotoğrafı değiştirmek veya silmek için dokunun', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close, size: 18, color: AppColors.neonPinkDark),
                                  onPressed: () {
                                    setSheetState(() => _bidPhotoUrl = null);
                                  },
                                ),
                              ],
                            )
                          : const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_a_photo, color: AppColors.neonCyanDark, size: 24),
                                SizedBox(height: 4),
                                Text('📷 Parça Fotoğrafı Yükle / Seç', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                              ],
                            ),
                    ),
                  );
                },
              ),
              // Commission & Deduction Info Box
              Container(
                margin: const EdgeInsets.only(top: 14, bottom: 12),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.neonPinkBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.neonPink),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: AppColors.neonPinkDark),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Komisyonlar ve kesintiler satıcıdan temin edilecektir.',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.neonPinkDark),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    final text = _bidAmountController.text.trim();
                    final amount = double.tryParse(text);
                    if (amount == null || amount <= 0) {
                      _showSnackBar('Geçerli bir teklif tutarı giriniz.', isError: true);
                      return;
                    }

                    final cleanName = UserProfileService.currentUserName.replaceAll('(Siz)', '').trim();
                    final newBid = BidModel(
                      id: 'bid-${DateTime.now().millisecondsSinceEpoch}',
                      seller: cleanName,
                      sellerId: UserProfileService.currentUserId,
                      sellerEmail: UserProfileService.currentEmail.toLowerCase().trim(),
                      sellerPhone: UserProfileService.currentPhone,
                      sellerCity: UserProfileService.currentCity,
                      sellerDistrict: UserProfileService.currentDistrict,
                      sellerRatingAvg: UserProfileService.ratingAvg,
                      sellerRatingCount: UserProfileService.ratingCount,
                      amount: amount,
                      note: _bidNoteController.text.trim().isEmpty ? 'Sorunsuz ve garantili parça' : _bidNoteController.text.trim(),
                      time: 'Az önce',
                      photoUrl: _bidPhotoUrl,
                      partCondition: selectedOfferCondition,
                      partBrand: _bidPartBrandController.text.trim().isNotEmpty ? _bidPartBrandController.text.trim() : null,
                      warranty: _bidWarrantyController.text.trim().isNotEmpty ? _bidWarrantyController.text.trim() : null,
                      deliveryTime: _bidDeliveryTimeController.text.trim().isNotEmpty ? _bidDeliveryTimeController.text.trim() : null,
                    );

                    setState(() {
                      if (!widget.auction.bids.any((b) => b.id == newBid.id)) {
                        widget.auction.bids.insert(0, newBid);
                      }
                    });

                    // Persist bid in customBidsStore memory repository
                    final customList = MockAuctionRepository.customBidsStore.putIfAbsent(widget.auction.id, () => []);
                    if (!customList.any((b) => b.id == newBid.id)) {
                      customList.insert(0, newBid);
                    }

                    // Sync bid to userCreatedAuctions if applicable
                    try {
                      final userAuc = MockAuctionRepository.userCreatedAuctions.firstWhere((a) => a.id == widget.auction.id);
                      if (!userAuc.bids.any((b) => b.id == newBid.id)) {
                        userAuc.bids.insert(0, newBid);
                      }
                    } catch (_) {}

                    LocalStorageService.saveUserAuctions();
                    ApiService.postBid(
                      auctionId: widget.auction.id,
                      amount: amount,
                      note: _bidNoteController.text.trim(),
                      partCondition: selectedOfferCondition,
                      photoUrl: _bidPhotoUrl,
                      partBrand: _bidPartBrandController.text.trim().isNotEmpty ? _bidPartBrandController.text.trim() : null,
                      warranty: _bidWarrantyController.text.trim().isNotEmpty ? _bidWarrantyController.text.trim() : null,
                      deliveryTime: _bidDeliveryTimeController.text.trim().isNotEmpty ? _bidDeliveryTimeController.text.trim() : null,
                      sellerCity: UserProfileService.currentCity,
                      sellerPhone: UserProfileService.currentPhone,
                    );

                    _bidAmountController.clear();
                    _bidNoteController.clear();
                    _bidPartBrandController.clear();
                    _bidWarrantyController.clear();
                    _bidDeliveryTimeController.clear();
                    _bidPhotoUrl = null;

                    Navigator.pop(context);
                    _showSnackBar('Teklifiniz (${selectedOfferCondition == 'SIFIR' ? '✨ Sıfır' : '♻️ İkinci El'}) başarıyla iletildi!');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.neonCyanDark,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Teklifi Gönder', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      );
    },
    );
  },
);
}

  void _openPaymentModal(AuctionModel auction) {
    int selectedPaymentTab = 0; // 0: Havale/EFT, 1: Kredi Kartı

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final mediaQuery = MediaQuery.of(context);
            return Container(
              constraints: BoxConstraints(
                maxHeight: mediaQuery.size.height * 0.85,
              ),
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: mediaQuery.viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Ödeme Seçenekleri (Güvenli Ödeme)',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textMain),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => Navigator.pop(context),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Payment Method Switcher Tabs (Havale / Kredi Kartı)
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setModalState(() => selectedPaymentTab = 0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: selectedPaymentTab == 0 ? AppColors.bgDarkHeader : AppColors.bgSubtle,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: selectedPaymentTab == 0 ? AppColors.neonCyan : AppColors.border),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.account_balance, size: 16, color: selectedPaymentTab == 0 ? AppColors.neonCyan : AppColors.textMuted),
                                const SizedBox(width: 6),
                                Text(
                                  'Banka Havale / EFT',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: selectedPaymentTab == 0 ? Colors.white : AppColors.textMain,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setModalState(() => selectedPaymentTab = 1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: selectedPaymentTab == 1 ? AppColors.bgDarkHeader : AppColors.bgSubtle,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selectedPaymentTab == 1 
                                    ? (PaymentConfig.isCreditCardEnabled ? AppColors.neonGreen : AppColors.neonPink) 
                                    : AppColors.border,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.credit_card, 
                                  size: 16, 
                                  color: selectedPaymentTab == 1 
                                      ? (PaymentConfig.isCreditCardEnabled ? AppColors.neonGreen : AppColors.neonPink) 
                                      : AppColors.textMuted,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  PaymentConfig.isCreditCardEnabled ? 'Kredi Kartı (PayTR)' : 'Kredi Kartı (Pasif)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: selectedPaymentTab == 1 
                                        ? Colors.white 
                                        : (PaymentConfig.isCreditCardEnabled ? AppColors.textMain : AppColors.textMuted),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Payment Mode Status Banner (Dynamic P2P Direct vs Platform Escrow)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: PaymentConfig.isEscrowModeEnabled ? AppColors.neonGreenBg : AppColors.bgSubtle,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: PaymentConfig.isEscrowModeEnabled ? AppColors.neonGreen : AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          PaymentConfig.isEscrowModeEnabled ? Icons.shield_outlined : Icons.handshake_outlined,
                          size: 16,
                          color: PaymentConfig.isEscrowModeEnabled ? AppColors.neonGreenDark : AppColors.textMain,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            PaymentConfig.isEscrowModeEnabled
                                ? '🛡️ Havuz (Escrow) Modu Aktif (%${PaymentConfig.platformCommissionPercent.toStringAsFixed(0)} Komisyonlu)'
                                : '🤝 Doğrudan Satıcı Modu (Ödemeler Doğrudan Satıcı IBAN Hesabına Yapılır)',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: PaymentConfig.isEscrowModeEnabled ? AppColors.neonGreenDark : AppColors.textMain,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // TAB 1: Havale / EFT Section
                  if (selectedPaymentTab == 0) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.bgSubtle,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  PaymentConfig.isEscrowModeEnabled
                                      ? 'Güvenli Platform Escrow IBAN'
                                      : 'Satıcının IBAN Adresi (Doğrudan Alıcı ➔ Satıcı)',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.neonCyanDark),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.bgDarkHeader,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: AppColors.neonCyan),
                                ),
                                child: Text(
                                  'İhale No: ${auction.auctionNo}',
                                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: AppColors.neonCyan),
                                ),
                              ),
                            ],
                          ),
                          SelectableText(
                            PaymentConfig.isEscrowModeEnabled 
                                ? PaymentConfig.platformIban 
                                : (UserProfileService.userIban.isEmpty ? '⚠️ IBAN Henüz Tanımlanmamış' : UserProfileService.userIban),
                            style: TextStyle(
                              fontSize: 13, 
                              fontWeight: FontWeight.w900, 
                              fontFamily: 'monospace',
                              color: (!PaymentConfig.isEscrowModeEnabled && UserProfileService.userIban.isEmpty) ? AppColors.neonPinkDark : AppColors.textMain,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            PaymentConfig.isEscrowModeEnabled 
                                ? '${PaymentConfig.platformBankName} • ${PaymentConfig.platformAccountHolder}'
                                : (UserProfileService.userBankName.isEmpty ? 'Satıcı profilden banka bilgilerini henüz girmedi.' : '${UserProfileService.userBankName} • ${UserProfileService.userAccountHolder}'), 
                            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // MANDATORY EFT AUCTION NO WARNING BOX
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.neonYellowBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.neonYellow, width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.warning_amber_rounded, size: 18, color: AppColors.neonYellowDark),
                              SizedBox(width: 6),
                              Text(
                                '⚠️ HAVALE / EFT AÇIKLAMA UYARISI',
                                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: AppColors.neonYellowDark),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          RichText(
                            text: TextSpan(
                              style: const TextStyle(fontSize: 11.5, color: AppColors.textMain, height: 1.4),
                              children: [
                                const TextSpan(text: 'EFT / Havale yaparken açıklama (not) kısmına mutlaka '),
                                TextSpan(
                                  text: 'İhale No: ${auction.auctionNo}',
                                  style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.neonPinkDark, backgroundColor: Color(0xFFFFE6E6)),
                                ),
                                const TextSpan(text: ' yazılmalıdır. Açıklamada ihale numarası bulunmayan ödemeler satıcı ve sistem tarafından doğrulanamaz!'),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: 'İhale No: ${auction.auctionNo} - ${auction.title}'));
                                _showSnackBar('İhale No (${auction.auctionNo}) kopyalandı!');
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.textMain,
                                side: const BorderSide(color: AppColors.neonYellowDark),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              icon: const Icon(Icons.copy, size: 14, color: AppColors.neonYellowDark),
                              label: Text('İhale No (${auction.auctionNo}) Kopyala', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _openDekontFilePickerModal(auction, context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.neonCyanDark,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.upload_file, size: 18),
                        label: const Text('📄 Dosya / Fotoğraflarımdan Dekont Seç & Yükle', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],

                  // TAB 2: Kredi Kartı (PayTR / Iyzico Sanal POS) Section
                  if (selectedPaymentTab == 1) ...[
                    if (!PaymentConfig.isCreditCardEnabled) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.bgSubtle,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Column(
                          children: [
                            Icon(Icons.block, size: 36, color: AppColors.neonPinkDark),
                            SizedBox(height: 8),
                            Text(
                              'Kredi Kartı (PayTR Sanal POS) Şu An Pasiftir',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.neonPinkDark),
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Sistem yöneticisi henüz Kredi Kartı (PayTR/Sanal POS) ödeme altyapısını aktifleştirmemiştir. Ödemenizi lütfen Banka Havale / EFT yöntemi ile doğrudan satıcı hesabına gerçekleştiriniz.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 11.5, color: AppColors.textMain, height: 1.4),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppColors.neonGreenBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.neonGreen),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.shield_outlined, size: 16, color: AppColors.neonGreenDark),
                            SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'PayTR / Iyzico 3D Secure Güvenli Ödeme Altyapısı',
                                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.neonGreenDark),
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextField(
                        decoration: InputDecoration(
                          labelText: 'Kart Üzerindeki İsim',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Kart Numarası (16 Hane)',
                          prefixIcon: const Icon(Icons.credit_card, size: 18),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              decoration: InputDecoration(
                                labelText: 'SKT (AA/YY)',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'CVC Kodu',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            setState(() => auction.status = 'PAYMENT_PROOF_UPLOADED');
                            NotificationService.addNotification(
                              title: '💳 Kredi Kartı Ödemesi Alındı!',
                              body: '"${auction.title}" ihaleniz için 3D Secure kredi kartı ödemesi başarıyla gerçekleşti.',
                              recipient: auction.owner,
                            );
                            _showSnackBar('Kredi kartı 3D Secure ödemesi başarıyla gerçekleşti!');
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.neonGreenDark,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.lock_outline, size: 18),
                          label: const Text('Kredi Kartı ile 3D Secure Öde', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ],

                  // Common Responsive Cancel Button at the Bottom
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textMuted,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      icon: const Icon(Icons.close, size: 16),
                      label: const Text('Vazgeç / İptal Et', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
  }

  void _openRatingModal(AuctionModel auction) {
    final isMyAuction = _isAuctionOwnedByCurrentUser(auction.owner);

    BidModel? winBid;
    if (auction.winnerBidId != null) {
      winBid = auction.bids.firstWhere((b) => b.id == auction.winnerBidId, orElse: () => auction.bids.first);
    } else if (auction.bids.isNotEmpty) {
      winBid = auction.bestBid ?? auction.bids.first;
    }

    final targetName = isMyAuction
        ? (winBid != null ? winBid.seller.replaceAll('(Siz)', '').replaceAll('(Kazanan Satıcı)', '').trim() : 'Satıcı')
        : auction.owner.replaceAll('(Siz)', '').replaceAll('(İhale Sahibi)', '').trim();

    final targetRole = isMyAuction ? 'Satıcı' : 'Alıcı';

    int selectedScore = 5;
    final commentController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final mediaQuery = MediaQuery.of(context);
            return Container(
              constraints: BoxConstraints(
                maxHeight: mediaQuery.size.height * 0.85,
              ),
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: mediaQuery.viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '⭐ $targetRole Değerlendir ($targetName)',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textMain),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () => Navigator.pop(context),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.bgSubtle,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'İhale: ${auction.title}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Değerlendirilecek $targetRole: $targetName',
                            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Star Selection Row
                    const Text('Puanınız (1 - 5 Yıldız):', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        final starValue = index + 1;
                        return IconButton(
                          iconSize: 36,
                          icon: Icon(
                            starValue <= selectedScore ? Icons.star_rounded : Icons.star_outline_rounded,
                            color: Colors.amber.shade700,
                          ),
                          onPressed: () => setModalState(() => selectedScore = starValue),
                        );
                      }),
                    ),
                    const SizedBox(height: 10),

                    // Comment TextField
                    TextField(
                      controller: commentController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Yorum ve Deneyiminiz (İsteğe Bağlı)',
                        hintText: isMyAuction
                            ? 'Satıcının kargo hızı, parça kalitesi ve iletişimi nasıldı?'
                            : 'Alıcının ödeme hızı, teslimat onayı ve iletişimi nasıldı?',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final comment = commentController.text.trim();
                          if (isMyAuction) {
                            auction.buyerRatingScore = selectedScore;
                            auction.buyerRatingComment = comment;
                          } else {
                            auction.sellerRatingScore = selectedScore;
                            auction.sellerRatingComment = comment;
                          }

                          await LocalStorageService.saveUserAuctions();

                          await ApiService.submitRating(
                            reviewerEmail: UserProfileService.currentEmail,
                            reviewee: targetName,
                            auctionTitle: auction.title,
                            score: selectedScore,
                            comment: comment,
                          );

                          NotificationService.addNotification(
                            title: '⭐ Yeni Bir Değerlendirme Aldınız!',
                            body: '"${auction.title}" ihalesinde $targetRole olarak $selectedScore yıldız ve yorum aldınız: "${comment.isNotEmpty ? comment : 'Harika alışveriş!'}"',
                            recipient: targetName,
                          );

                          Navigator.pop(context);
                          _showSnackBar('⭐ $selectedScore yıldızlı değerlendirmeniz başarıyla gönderildi ve kaydedildi!');
                          setState(() {});
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amber.shade700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.send, size: 18),
                        label: const Text('Değerlendirmeyi Gönder', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textMuted,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                        icon: const Icon(Icons.close, size: 16),
                        label: const Text('Vazgeç', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openBidDetailInspectionModal(BidModel bid, AuctionModel auction) {
    final isMyAuction = _isAuctionOwnedByCurrentUser(auction.owner);
    final canSelect = isMyAuction && (auction.status == 'ACTIVE' || auction.status == 'EXPIRED');
    final isWinner = auction.winnerBidId == bid.id;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        final mediaQuery = MediaQuery.of(ctx);
        return Container(
          constraints: BoxConstraints(
            maxHeight: mediaQuery.size.height * 0.90,
          ),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: mediaQuery.viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.neonCyanBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.manage_search_outlined, color: AppColors.neonCyanDark, size: 20),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Teklif & Parça Ayrıntıları',
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: AppColors.textMain),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.pop(ctx),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Top Price & Status Card
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isWinner ? AppColors.neonGreenBg : AppColors.bgSubtle,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isWinner ? AppColors.neonGreen : AppColors.border, width: isWinner ? 1.5 : 1),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Teklif Edilen Fiyat', style: TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 2),
                          Text(
                            '₺${bid.amount.toStringAsFixed(0)}',
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.neonGreenDark),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: bid.partCondition == 'SIFIR' ? AppColors.neonCyanBg : Colors.amber.shade900,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: bid.partCondition == 'SIFIR' ? AppColors.neonCyan : Colors.amber.shade500),
                            ),
                            child: Text(
                              bid.partCondition == 'SIFIR' ? '✨ Sıfır Parça' : '♻️ İkinci El / Çıkma',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: bid.partCondition == 'SIFIR' ? AppColors.neonCyanDark : Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text('🕒 ${bid.time}', style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Part Photo Section
                if (bid.photoUrl != null && bid.photoUrl!.isNotEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('📷 Sunulan Parçanın Fotoğrafı', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                      TextButton.icon(
                        onPressed: () => _openFullScreenImageDialog(bid.photoUrl!, title: '${bid.seller} - Parça Fotoğrafı'),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(Icons.fullscreen, size: 15, color: AppColors.neonCyanDark),
                        label: const Text('Tam Ekran', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.neonCyanDark)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () => _openFullScreenImageDialog(bid.photoUrl!, title: '${bid.seller} - Parça Fotoğrafı'),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: _buildImagePreview(
                            bid.photoUrl!,
                            width: double.infinity,
                            height: 200,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.75),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.zoom_in, color: Colors.white, size: 15),
                                SizedBox(width: 4),
                                Text('Fotoğrafı Büyüt & İncele 🔍', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Technical & Commercial Details Card
                const Text('🏷️ Parça & Garanti Özellikleri', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.bgSubtle,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      _buildInspectionRow('Parça Markası / OEM Kodu', bid.partBrand ?? 'Orijinal Standart Üretim'),
                      const Divider(height: 14),
                      _buildInspectionRow('Garanti Kapsamı', bid.warranty ?? 'Firma & Satıcı Güvencesinde'),
                      const Divider(height: 14),
                      _buildInspectionRow('Kargo & Teslimat Süresi', bid.deliveryTime ?? '1-2 İş Gününde Kargoda'),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Seller Store & Contact Info Card
                const Text('🏢 Satıcı Firma & Güvenilirlik Bilgileri', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.bgSubtle,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      _buildInspectionRow('Satıcı / Mağaza', '${bid.seller} (Doğrulanmış Üye)'),
                      const Divider(height: 14),
                      _buildInspectionRow('Konum (Şehir / İlçe)', '${bid.sellerCity ?? 'İstanbul'} / ${bid.sellerDistrict ?? 'Kadıköy Oto Sanayi'}'),
                      const Divider(height: 14),
                      _buildInspectionRow('Satıcı İtibarı & Puanı', '⭐ ${bid.sellerRatingAvg != null ? bid.sellerRatingAvg!.toStringAsFixed(1) : '5.0'} (${bid.sellerRatingCount ?? 1} Değerlendirme)'),
                      if (bid.sellerPhone != null && bid.sellerPhone!.isNotEmpty) ...[
                        const Divider(height: 14),
                        _buildInspectionRow('İletişim Telefonu', bid.sellerPhone!),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Seller Note Box
                const Text('📝 Satıcının Teklif Açıklaması & Notları', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.amber.shade300),
                  ),
                  child: Text(
                    bid.note.isNotEmpty ? '"${bid.note}"' : '"Parça sorunsuz ve montaja hazırdır."',
                    style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: AppColors.textMain, height: 1.4),
                  ),
                ),
                const SizedBox(height: 16),

                // Action Buttons for Auction Owner
                if (isMyAuction) ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _openBidQuestionModal(bid, auction);
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.neonCyanDark,
                            side: const BorderSide(color: AppColors.neonCyanDark),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.chat_bubble_outline, size: 18),
                          label: const Text('Satıcıya Soru Sor', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                      if (canSelect && !isWinner) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _selectWinner(bid);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.neonGreenDark,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            icon: const Icon(Icons.emoji_events_outlined, size: 18),
                            label: const Text('Kazanan Seç', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ] else ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openBidQuestionModal(bid, auction);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.neonCyanDark,
                        side: const BorderSide(color: AppColors.neonCyanDark),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.chat_bubble_outline, size: 18),
                      label: const Text('Satıcıyla İletişime Geç', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInspectionRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain),
          ),
        ),
      ],
    );
  }

  void _openBidQuestionModal(BidModel bid, AuctionModel auction) {
    final msgController = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        final mediaQuery = MediaQuery.of(ctx);
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: mediaQuery.viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.chat_bubble_outline, color: AppColors.neonCyanDark, size: 20),
                        const SizedBox(width: 8),
                        Text('Satıcıya Mesaj İlet (${bid.seller})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                    IconButton(icon: const Icon(Icons.close, size: 20), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '"${auction.title}" ihalesindeki ₺${bid.amount.toStringAsFixed(0)} tutarındaki teklif için satıcıya soru sorabilir veya bilgi talep edebilirsiniz.',
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: msgController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Mesajınız & Sorunuz',
                    hintText: 'Örn: Parçanın montaj garantisi var mı? Kargo ne zaman çıkar?',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final text = msgController.text.trim();
                      if (text.isEmpty) return;

                      final cleanSender = UserProfileService.currentUserName.replaceAll('(Siz)', '').trim();
                      final msgList = MockAuctionRepository.directMessagesStore.putIfAbsent(auction.id, () => []);
                      msgList.add({
                        'id': 'msg-${DateTime.now().millisecondsSinceEpoch}',
                        'sender': cleanSender,
                        'senderName': cleanSender,
                        'senderEmail': UserProfileService.currentEmail,
                        'senderRole': 'BUYER',
                        'text': '[$cleanSender ➔ ${bid.seller} (Teklif: ₺${bid.amount.toStringAsFixed(0)})]: $text',
                        'time': 'Az önce',
                      });

                      NotificationService.addNotification(
                        title: '💬 İhale Sahibinden Yeni Mesaj!',
                        body: '"${auction.title}" ihalesindeki ₺${bid.amount.toStringAsFixed(0)} teklifiniz için ihale sahibi soru sordu: "$text"',
                        recipient: bid.seller,
                      );

                      LocalStorageService.saveUserAuctions();
                      Navigator.pop(ctx);
                      _showSnackBar('Mesajınız "${bid.seller}" satıcısına başarıyla iletildi!');
                      setState(() {});
                      _scrollToChatBottom(animated: true);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.neonCyanDark,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.send, size: 16),
                    label: const Text('Mesajı Gönder', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDeliveryAddressActionCard(AuctionModel auction, bool isMyAuction) {
    final buyerAddress = (auction.deliveryAddress != null && auction.deliveryAddress!.trim().isNotEmpty)
        ? auction.deliveryAddress!.trim()
        : UserProfileService.getDeliveryAddressFor(auction.owner, ownerId: auction.ownerId).trim();
    final buyerName = auction.owner.replaceAll('(Siz)', '').replaceAll('(İhale Sahibi)', '').replaceAll('(Alıcı)', '').trim();
    final buyerPhone = UserProfileService.userPhoneStore[auction.ownerId.toLowerCase().trim()] ??
        UserProfileService.userPhoneStore[auction.owner.toLowerCase().trim()] ??
        (isMyAuction ? UserProfileService.currentPhone : '+90 (535) 123 45 67');

    if (isMyAuction) {
      // BUYER / AUCTION OWNER PERSPECTIVE
      if (buyerAddress.isEmpty) {
        return Container(
          margin: const EdgeInsets.only(top: 8, bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.amber.shade700, width: 1.4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.location_off_rounded, color: Colors.amber.shade900, size: 20),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      '⚠️ Açık Teslimat Adresiniz Tanımlı Değil!',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Satıcının parçayı kargolayabilmesi için açık teslimat adresinizi tanımlamanız gerekmektedir.',
                style: TextStyle(fontSize: 11.5, color: Colors.black87),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _openEditDeliveryAddressModal(auction),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber.shade800,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.edit_location_alt, size: 16),
                  label: const Text('📍 Açık Teslimat Adresini Tanımla', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ),
            ],
          ),
        );
      } else {
        return Container(
          margin: const EdgeInsets.only(top: 8, bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.neonCyanDark.withValues(alpha: 0.5)),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 4, offset: const Offset(0, 2)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Icon(Icons.location_on, color: AppColors.neonCyanDark, size: 18),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      '📍 Teslimat / Kargo Adresiniz:',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.textMuted),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _openEditDeliveryAddressModal(auction),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.neonCyanDark,
                      side: const BorderSide(color: AppColors.neonCyanDark),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    icon: const Icon(Icons.edit, size: 12),
                    label: const Text('Düzenle', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Text(
                  '$buyerAddress\n(${auction.city} / ${auction.district})',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textMain, height: 1.3),
                ),
              ),
            ],
          ),
        );
      }
    } else {
      // SELLER PERSPECTIVE
      return Container(
        margin: const EdgeInsets.only(top: 8, bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.neonCyanDark, width: 1.2),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6, offset: const Offset(0, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.local_shipping_outlined, color: AppColors.neonCyanDark, size: 18),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    '📦 Alıcının Teslimat & Kargo Bilgileri',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (buyerAddress.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () {
                      final fullShippingText = 'Alıcı: $buyerName\nTel: $buyerPhone\nŞehir: ${auction.city} / ${auction.district}\nAdres: $buyerAddress';
                      Clipboard.setData(ClipboardData(text: fullShippingText));
                      _showSnackBar('📋 Alıcı ve kargo teslimat adresi kopyalandı!');
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.neonCyanBg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.neonCyan),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.copy, size: 11, color: AppColors.neonCyanDark),
                          SizedBox(width: 3),
                          Text('Kopyala', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.neonCyanDark)),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const Divider(height: 14),
            _buildDeliveryDetailRow('Alıcı Adı Soyadı:', buyerName),
            _buildDeliveryDetailRow('İletişim Telefonu:', buyerPhone),
            _buildDeliveryDetailRow('İl / İlçe:', '${auction.city} / ${auction.district}'),
            const SizedBox(height: 4),
            const Text('Açık Kargo Adresi:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
            const SizedBox(height: 3),
            if (buyerAddress.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Text(
                  buyerAddress,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain, height: 1.3),
                ),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, size: 15, color: Colors.amber.shade900),
                        const SizedBox(width: 6),
                        const Expanded(
                          child: Text(
                            'Alıcı henüz profilinde açık adres belirtmemiştir.',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          final cleanSender = UserProfileService.currentUserName.replaceAll('(Siz)', '').trim();
                          final msgList = MockAuctionRepository.directMessagesStore.putIfAbsent(auction.id, () => []);
                          msgList.add({
                            'id': 'msg-${DateTime.now().millisecondsSinceEpoch}',
                            'sender': cleanSender,
                            'senderName': cleanSender,
                            'senderEmail': UserProfileService.currentEmail,
                            'senderRole': 'SELLER',
                            'text': 'Merhaba, ürününüzü kargoya verebilmemiz için lütfen açık teslimat adresinizi ihale sayfasından veya profilinizden güncelleyiniz.',
                            'time': 'Az önce',
                          });

                          NotificationService.addNotification(
                            title: '📍 Teslimat Adresi Talebi!',
                            body: '"${auction.title}" ihalesini kazanan satıcı kargo gönderimi için açık adresinizi girmenizi talep etti.',
                            recipient: auction.owner,
                          );

                          LocalStorageService.saveUserAuctions();
                          _showSnackBar('Alıcıya açık adresini girmesi için bildirim ve mesaj gönderildi!');
                          setState(() {});
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.amber.shade900,
                          side: BorderSide(color: Colors.amber.shade800),
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(Icons.send, size: 12),
                        label: const Text('💬 Alıcıdan Açık Adres Talep Et', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    }
  }

  Widget _buildDeliveryDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 6,
            child: Text(
              value,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.textMain),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  void _openEditDeliveryAddressModal(AuctionModel auction) {
    final currentAddr = (auction.deliveryAddress != null && auction.deliveryAddress!.trim().isNotEmpty)
        ? auction.deliveryAddress!.trim()
        : UserProfileService.getDeliveryAddressFor(auction.owner, ownerId: auction.ownerId).trim();

    final addressCtrl = TextEditingController(text: currentAddr.isNotEmpty ? currentAddr : UserProfileService.deliveryAddress);
    final districtCtrl = TextEditingController(text: auction.district.isNotEmpty ? auction.district : UserProfileService.currentDistrict);
    String selectedCity = auction.city.isNotEmpty ? auction.city : UserProfileService.currentCity;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        final mediaQuery = MediaQuery.of(ctx);
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: mediaQuery.viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.edit_location_alt, color: AppColors.neonCyanDark, size: 22),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Açık Teslimat Adresini Düzenle',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textMain),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () => Navigator.pop(modalCtx),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Satıcının parçayı kargolayabilmesi için teslimat adresinizi eksiksiz giriniz. Bu bilgi profilinize de otomatik kaydedilecektir.',
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                    const Divider(height: 20),

                    // City & District Row
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Şehir (İl) *', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                decoration: BoxDecoration(
                                  color: AppColors.bgSubtle,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: selectedCity,
                                    isExpanded: true,
                                    menuMaxHeight: 300,
                                    items: [
                                      'Adana', 'Adıyaman', 'Afyonkarahisar', 'Ağrı', 'Amasya', 'Ankara', 'Antalya', 'Artvin',
                                      'Aydın', 'Balıkesir', 'Bilecik', 'Bingöl', 'Bitlis', 'Bolu', 'Burdur', 'Bursa', 'Çanakkale',
                                      'Çankırı', 'Çorum', 'Denizli', 'Diyarbakır', 'Edirne', 'Elazığ', 'Erzincan', 'Erzurum',
                                      'Eskişehir', 'Gaziantep', 'Giresun', 'Gümüşhane', 'Hakkari', 'Hatay', 'Isparta', 'Mersin',
                                      'İstanbul', 'İzmir', 'Kars', 'Kastamonu', 'Kayseri', 'Kırklareli', 'Kırşehir', 'Kocaeli',
                                      'Konya', 'Kütahya', 'Malatya', 'Manisa', 'Kahramanmaraş', 'Mardin', 'Muğla', 'Muş',
                                      'Nevşehir', 'Niğde', 'Ordu', 'Rize', 'Sakarya', 'Samsun', 'Siirt', 'Sinop', 'Sivas',
                                      'Tekirdağ', 'Tokat', 'Trabzon', 'Tunceli', 'Şanlıurfa', 'Uşak', 'Van', 'Yozgat', 'Zonguldak',
                                      'Aksaray', 'Bayburt', 'Karaman', 'Kırıkkale', 'Batman', 'Şırnak', 'Bartın', 'Ardahan',
                                      'Iğdır', 'Yalova', 'Karabük', 'Kilis', 'Osmaniye', 'Düzce'
                                    ].map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 13)))).toList(),
                                    onChanged: (val) {
                                      if (val != null) setModalState(() => selectedCity = val);
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('İlçe *', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                              const SizedBox(height: 4),
                              TextField(
                                controller: districtCtrl,
                                decoration: InputDecoration(
                                  hintText: 'Örn: Kadıköy',
                                  hintStyle: const TextStyle(fontSize: 12),
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Delivery Address Multi-line TextField
                    const Text('Açık Kargo Teslimat Adresi *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: addressCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Örn: Örnek Mahallesi, Sanayi Caddesi No: 42 Daire: 5 (Kapı Kodu: 1234)',
                        hintStyle: const TextStyle(fontSize: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final newAddress = addressCtrl.text.trim();
                          final newDistrict = districtCtrl.text.trim().isNotEmpty ? districtCtrl.text.trim() : 'Merkez';
                          if (newAddress.isEmpty) {
                            _showSnackBar('Lütfen açık teslimat adresinizi giriniz.', isError: true);
                            return;
                          }

                          auction.deliveryAddress = newAddress;
                          auction.city = selectedCity;
                          auction.district = newDistrict;

                          UserProfileService.deliveryAddress = newAddress;
                          UserProfileService.currentCity = selectedCity;
                          UserProfileService.currentDistrict = newDistrict;
                          UserProfileService.setDeliveryAddressFor(auction.owner, newAddress, ownerId: auction.ownerId);

                          await LocalStorageService.saveProfile();
                          await LocalStorageService.saveUserAuctions();

                          Navigator.pop(modalCtx);
                          _showSnackBar('📍 Açık teslimat adresiniz başarıyla güncellendi!');
                          setState(() {});
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.neonGreenDark,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.check, size: 18),
                        label: const Text('Adresi Kaydet ve Güncelle', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Profile Link Shortcut
                    SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        onPressed: () {
                          Navigator.pop(modalCtx);
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const ProfileScreen()),
                          );
                        },
                        style: TextButton.styleFrom(foregroundColor: AppColors.neonCyanDark),
                        icon: const Icon(Icons.person_outline, size: 16),
                        label: const Text('👤 Profil Ayarlarıma Git', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildWinnerPartInspectionCard(AuctionModel auction) {
    BidModel? winnerBid;
    if (auction.winnerBidId != null && auction.bids.isNotEmpty) {
      try {
        winnerBid = auction.bids.firstWhere((b) => b.id == auction.winnerBidId);
      } catch (_) {
        winnerBid = auction.bids.first;
      }
    } else if (auction.bids.isNotEmpty && auction.status != 'ACTIVE' && auction.status != 'CANCELLED' && auction.status != 'EXPIRED') {
      winnerBid = auction.bestBid ?? auction.bids.first;
    }

    if (winnerBid == null) return const SizedBox.shrink();

    final hasPhoto = winnerBid.photoUrl != null && winnerBid.photoUrl!.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.neonCyanDark.withValues(alpha: 0.7), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_outlined, color: AppColors.neonGreenDark, size: 18),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  '🏆 Kazanan Teklif & Sunulan Parça',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: AppColors.textMain),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: winnerBid.partCondition == 'SIFIR' ? AppColors.neonCyanBg : Colors.amber.shade900,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: winnerBid.partCondition == 'SIFIR' ? AppColors.neonCyan : Colors.amber.shade500,
                  ),
                ),
                child: Text(
                  winnerBid.partCondition == 'SIFIR' ? '✨ Sıfır' : '♻️ Çıkma',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    color: winnerBid.partCondition == 'SIFIR' ? AppColors.neonCyanDark : Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 14),

          // Seller's Uploaded Part Photo Inspection
          if (hasPhoto) ...[
            GestureDetector(
              onTap: () => _openFullScreenImageDialog(winnerBid!.photoUrl!, title: '${winnerBid.seller} - Parça Fotoğrafı'),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: _buildImagePreview(
                      winnerBid.photoUrl!,
                      width: double.infinity,
                      height: 150,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.zoom_in, color: Colors.white, size: 13),
                          SizedBox(width: 4),
                          Text('Fotoğrafı Büyüt 🔍', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.neonCyanBg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.neonCyan),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.camera_alt, color: AppColors.neonCyanDark, size: 11),
                          SizedBox(width: 3),
                          Text('Satıcının Yüklediği Görsel', style: TextStyle(color: AppColors.neonCyanDark, fontSize: 9.5, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],

          _buildDeliveryDetailRow('Satıcı / Mağaza:', winnerBid.seller),
          _buildDeliveryDetailRow('Teklif Tutarı:', '₺${winnerBid.amount.toStringAsFixed(0)}'),
          if (winnerBid.partBrand != null && winnerBid.partBrand!.isNotEmpty)
            _buildDeliveryDetailRow('Marka / OEM:', winnerBid.partBrand!),
          if (winnerBid.warranty != null && winnerBid.warranty!.isNotEmpty)
            _buildDeliveryDetailRow('Garanti:', winnerBid.warranty!),
          if (winnerBid.deliveryTime != null && winnerBid.deliveryTime!.isNotEmpty)
            _buildDeliveryDetailRow('Teslimat:', winnerBid.deliveryTime!),

          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _openBidDetailInspectionModal(winnerBid!, auction),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.neonCyanDark,
                side: const BorderSide(color: AppColors.neonCyanDark),
                padding: const EdgeInsets.symmetric(vertical: 7),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: const Icon(Icons.manage_search, size: 16),
              label: const Text('🔍 Teklif & Parça Detaylarını Tam İncele', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreview(String photoUrl, {double? width, double? height, BoxFit fit = BoxFit.cover}) {
    if (photoUrl.startsWith('http://') || photoUrl.startsWith('https://')) {
      return Image.network(
        photoUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (c, o, s) => Container(
          width: width,
          height: height,
          color: AppColors.bgSubtle,
          child: const Center(child: Icon(Icons.broken_image, color: AppColors.textMuted)),
        ),
      );
    } else {
      final file = File(photoUrl);
      if (file.existsSync()) {
        return Image.file(
          file,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (c, o, s) => Container(
            width: width,
            height: height,
            color: AppColors.bgSubtle,
            child: const Center(child: Icon(Icons.broken_image, color: AppColors.textMuted)),
          ),
        );
      }
      return Image.network(
        photoUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (c, o, s) => Container(
          width: width,
          height: height,
          color: AppColors.bgSubtle,
          child: const Center(child: Icon(Icons.broken_image, color: AppColors.textMuted)),
        ),
      );
    }
  }

  void _openFullScreenImageDialog(String imageUrl, {String title = 'Parça Fotoğrafı'}) {
    showDialog(
      context: context,
      builder: (dCtx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.85),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.camera_alt_outlined, color: AppColors.neonCyan, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        title,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white, size: 20),
                    onPressed: () => Navigator.pop(dCtx),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
            ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
              child: Container(
                color: Colors.black,
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(dCtx).size.height * 0.70,
                ),
                child: InteractiveViewer(
                  panEnabled: true,
                  minScale: 0.8,
                  maxScale: 4.0,
                  child: Center(
                    child: _buildImagePreview(imageUrl, fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white24),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.pinch_outlined, color: AppColors.neonCyan, size: 15),
                  SizedBox(width: 6),
                  Text('Yakınlaştırmak için iki parmağınızla büyütün', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
