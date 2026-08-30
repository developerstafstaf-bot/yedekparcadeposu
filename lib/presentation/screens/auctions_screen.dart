import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/auction_model.dart';
import '../../data/services/api_service.dart';
import '../../data/services/local_storage_service.dart';
import '../../data/services/user_profile_service.dart';
import '../widgets/auction_card_widget.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/loading_spinner_widget.dart';
import 'admin_dashboard_screen.dart';

class AuctionsScreen extends StatefulWidget {
  const AuctionsScreen({super.key});

  @override
  State<AuctionsScreen> createState() => _AuctionsScreenState();
}

class _AuctionsScreenState extends State<AuctionsScreen> {
  List<AuctionModel> _allAuctions = [];
  bool _isLoading = true;
  String _selectedStatus = 'ALL';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadLiveAuctions();
  }

  Future<void> _loadLiveAuctions() async {
    setState(() => _isLoading = true);
    await ApiService.fetchSystemSettings(); // Fetch dynamic backend logo & settings
    final list = await ApiService.fetchAuctions();
    if (mounted) {
      setState(() {
        _allAuctions = list;
        _isLoading = false;
      });
    }
  }

  bool _isMyAuction(AuctionModel auction) {
    return UserProfileService.isOwner(auction.owner, ownerId: auction.ownerId);
  }

  List<AuctionModel> get _filteredAuctions {
    return _allAuctions.where((auction) {
      // Exclude DISPUTE_OPEN from public showcase
      if (auction.status == 'DISPUTE_OPEN') return false;

      final isMyAuc = _isMyAuction(auction);
      final hasMyBid = auction.bids.any((b) => UserProfileService.isBidMine(b));
      final isWonByMe = auction.bids.any((b) => UserProfileService.isBidMine(b) && (auction.winnerBidId == b.id || (auction.winnerBidId == null && auction.status == 'COMPLETED')));

      // Filter by User Interested Brands from Profile OR User-Created Auctions (Sayı Kısıtlamasız)
      if (_selectedStatus == 'INTERESTED') {
        final isInterestedBrand = UserProfileService.interestedBrands.any(
          (b) => b.trim().toLowerCase() == auction.brand.trim().toLowerCase() ||
                 auction.brand.toLowerCase().contains(b.toLowerCase()) ||
                 b.toLowerCase().contains(auction.brand.toLowerCase())
        );

        if (!isMyAuc && !isInterestedBrand && !hasMyBid) return false;
      } else if (_selectedStatus == 'MY_WON_BIDS') {
        if (!isWonByMe) return false;
      } else if (_selectedStatus == 'MY_BIDS') {
        if (!hasMyBid) return false;
      } else if (_selectedStatus == 'PAYMENT_PENDING') {
        final isPaymentStage = auction.status == 'PAYMENT_PENDING' ||
                               auction.status == 'PAYMENT_PROOF_UPLOADED' ||
                               auction.status == 'PAYMENT_APPROVED' ||
                               auction.status == 'SHIPPED';
        if (!isPaymentStage) return false;
      } else if (_selectedStatus != 'ALL' && auction.status != _selectedStatus) {
        if (!isMyAuc && !hasMyBid) return false;
      }

      // Search Query Filter
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase().trim();
        final text = '${auction.auctionNo} ${auction.title} ${auction.brand} ${auction.modelName} ${auction.category} ${auction.city} ${auction.district} ${auction.description}'.toLowerCase();
        if (!text.contains(q)) return false;
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredAuctions;

    return Scaffold(
      backgroundColor: AppColors.bgBody,
      appBar: AppBar(
        backgroundColor: AppColors.bgCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        toolbarHeight: 126,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildLogoWidget(),
            Transform.translate(
              offset: const Offset(0, -8),
              child: const Text(
                'İhale Usulü Otomotiv Yedek Parça Pazaryeri',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: AppColors.neonCyanDark,
                  height: 1.0,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: ApiService.isBackendConnected ? AppColors.neonGreenBg : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: ApiService.isBackendConnected ? AppColors.neonGreen : Colors.orange,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: ApiService.isBackendConnected ? AppColors.neonGreenDark : Colors.orange,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    ApiService.isBackendConnected ? 'Canlı Bağlı' : 'Çevrimdışı',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.bold,
                      color: ApiService.isBackendConnected ? AppColors.neonGreenDark : Colors.orange.shade900,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Sticky Fixed Header: Search Input & Filter Chips
          Container(
            color: AppColors.bgBody,
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
            child: Column(
              children: [
                // Fixed Compact Search Bar
                TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'Parça adı, marka veya model ara...',
                    prefixIcon: const Icon(Icons.search, color: AppColors.textMuted, size: 20),
                    filled: true,
                    isDense: true,
                    fillColor: AppColors.bgCard,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
                const SizedBox(height: 6),

                // Fixed Compact Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildStatusChip('HEPSİ', 'ALL'),
                      _buildStatusChip('⭐ İLGİLENDİĞİM MARKALAR (${UserProfileService.interestedBrands.length})', 'INTERESTED'),
                      _buildStatusChip('🏆 KAZANDIKLARIM & SATIŞLARIM', 'MY_WON_BIDS'),
                      _buildStatusChip('🏷️ TEKLİF VERDİKLERİM', 'MY_BIDS'),
                      _buildStatusChip('TEKLİF ALIYOR', 'ACTIVE'),
                      _buildStatusChip('KAZANAN SEÇİLDİ', 'WINNER_SELECTED'),
                      _buildStatusChip('ÖDEME / KARGO', 'PAYMENT_PENDING'),
                      _buildStatusChip('TAMAMLANDI', 'COMPLETED'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Scrollable Auction List Below
          Expanded(
            child: _isLoading
                ? const AppLoadingSpinner(message: 'Güncel İhaleler Yükleniyor...')
                : RefreshIndicator(
                    onRefresh: _loadLiveAuctions,
                    color: AppColors.neonCyanDark,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                itemCount: filtered.isEmpty ? 2 : filtered.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 👑 VIP Executive Admin Cockpit Banner (Visible only to Admin)
                        if (UserProfileService.currentIsAdmin) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF78350F), Color(0xFF0F172A)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.amber, width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.amber.withValues(alpha: 0.25),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.shield, color: Colors.amber, size: 20),
                                    const SizedBox(width: 6),
                                    const Expanded(
                                      child: Text(
                                        'EXECUTIVE ADMIN COCKPIT',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                          color: Colors.amber,
                                          fontSize: 12.5,
                                          letterSpacing: 0.3,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.amber.shade900,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        '👑 YÖNETİCİ',
                                        style: TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Yönetici Kontrol Masası devrede. Uyuşmazlıkları inceleyin ve yönetin.',
                                  style: TextStyle(color: Colors.white, fontSize: 11.5, height: 1.3),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(builder: (context) => const AdminDashboardScreen(initialTabIndex: 0)),
                                          );
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.neonPinkDark,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                        ),
                                        icon: const Icon(Icons.gavel, size: 15),
                                        label: const FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text('⚖️ Uyuşmazlıklar', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(builder: (context) => const AdminDashboardScreen(initialTabIndex: 1)),
                                          );
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.amber.shade800,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                        ),
                                        icon: const Icon(Icons.insights, size: 15),
                                        label: const FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text('📊 Yönetim Masası', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],

                        // User Guidance Announcement Card (Pazaryeri Kullanım Rehberi)
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.bgCard,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.neonCyan, width: 1.4),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.lightbulb_outline, color: AppColors.neonCyanDark, size: 22),
                                  SizedBox(width: 8),
                                  Text(
                                    'Pazaryeri Nasıl Çalışır?',
                                    style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: AppColors.textMain),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Buyer Guide Card
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: AppColors.bgSubtle,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: AppColors.neonCyan.withValues(alpha: 0.5)),
                                      ),
                                      child: const Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Icon(Icons.shopping_bag_outlined, size: 18, color: AppColors.neonCyanDark),
                                              SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  'Parçaya İhtiyacım Var',
                                                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: AppColors.textMain),
                                                ),
                                              ),
                                            ],
                                          ),
                                          SizedBox(height: 6),
                                          Text(
                                            'İhale Oluştur sekmesinden talebinizi açın, en uygun teklifleri toplayın.',
                                            style: TextStyle(fontSize: 12, color: AppColors.textMain, height: 1.35),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),

                                  // Seller Guide Card
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: AppColors.bgSubtle,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: AppColors.neonGreen.withValues(alpha: 0.5)),
                                      ),
                                      child: const Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Icon(Icons.build_circle_outlined, size: 18, color: AppColors.neonGreenDark),
                                              SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  'Elinde Parça Mı Var?',
                                                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: AppColors.textMain),
                                                ),
                                              ),
                                            ],
                                          ),
                                          SizedBox(height: 6),
                                          Text(
                                            'Canlı ihaleleri inceleyin, hemen teklif sunup kazanan satıcı olun.',
                                            style: TextStyle(fontSize: 12, color: AppColors.textMain, height: 1.35),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Section Title Header
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Canlı İhale İlanları',
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textMain),
                              ),
                              Text(
                                '${filtered.length} İhale',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }

                  if (filtered.isEmpty) {
                    return EmptyStateWidget(
                      icon: Icons.search_off_rounded,
                      title: 'Kriterlerinize Uygun İhale Bulunamadı',
                      description: _searchQuery.isNotEmpty
                          ? '"$_searchQuery" araması için sonuç bulunamadı. Lütfen farklı bir arama yapınız.'
                          : 'Seçilen filtrede veya ilgilendiğiniz markalarda aktif ihale bulunmuyor.',
                      tipMessage: _selectedStatus == 'INTERESTED'
                          ? 'Profilinizdeki İlgilendiğim Araç Markalarını genişleterek daha fazla ihale listeleyebilirsiniz.'
                          : 'Aradığınız yedek parça bulunamadıysa hemen yeni bir ihale talebi oluşturabilirsiniz.',
                      actionButtonText: _searchQuery.isNotEmpty ? '🔍 Aramayı Temizle' : null,
                      onActionButtonPressed: _searchQuery.isNotEmpty
                          ? () => setState(() => _searchQuery = '')
                          : null,
                    );
                  }

                  final item = filtered[index - 1];
                  return AuctionCardWidget(
                    auction: item,
                    onUpdate: () => setState(() {}),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String label, String statusKey) {
    final isSelected = _selectedStatus == statusKey;

    return Padding(
      padding: const EdgeInsets.only(right: 6.0),
      child: ChoiceChip(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        labelPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
        checkmarkColor: AppColors.neonCyan,
        label: Text(
          label,
          textAlign: TextAlign.center,
        ),
        selected: isSelected,
        onSelected: (selected) {
          if (selected) setState(() => _selectedStatus = statusKey);
        },
        selectedColor: AppColors.bgDarkHeader,
        backgroundColor: AppColors.bgCard,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : AppColors.textMuted,
          fontSize: 10.5,
          fontWeight: FontWeight.bold,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isSelected ? AppColors.neonCyan : AppColors.border,
          ),
        ),
      ),
    );
  }

  Widget _buildLogoWidget() {
    final localLogo = LocalStorageService.localBackendLogoFile;
    if (localLogo != null) {
      return Image.file(
        localLogo,
        height: 85,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => _buildNetworkOrAssetLogo(),
      );
    }
    return _buildNetworkOrAssetLogo();
  }

  Widget _buildNetworkOrAssetLogo() {
    if (ApiService.customLogoUrl != null && ApiService.customLogoUrl!.isNotEmpty) {
      return Image.network(
        ApiService.customLogoUrl!,
        height: 85,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => _buildAssetOrVectorLogo(),
      );
    }
    return _buildAssetOrVectorLogo();
  }

  Widget _buildAssetOrVectorLogo() {
    return Image.asset(
      'assets/logo.png',
      height: 85,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.bgDarkHeader,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.neonCyan, width: 1.5),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.directions_car, color: AppColors.neonCyan, size: 22),
              SizedBox(width: 6),
              Text(
                'YedekParçaDeposu',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

extension FilterExtension<T> on List<T> {
  List<T> filter(bool Function(T element) test) {
    final result = <T>[];
    for (var element in this) {
      if (test(element)) result.add(element);
    }
    return result;
  }
}
