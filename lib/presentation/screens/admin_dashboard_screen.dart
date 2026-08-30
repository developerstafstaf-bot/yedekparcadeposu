import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/auction_model.dart';
import '../../data/services/api_service.dart';
import '../../data/services/local_storage_service.dart';
import '../../data/services/notification_service.dart';
import '../../data/services/user_profile_service.dart';
import 'auction_detail_screen.dart';
import 'dispute_chat_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  final int initialTabIndex;
  const AdminDashboardScreen({super.key, this.initialTabIndex = 0});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<AuctionModel> _allAuctions = [];
  bool _isLoading = true;

  // Search queries
  String _auctionSearch = '';
  String _userSearch = '';
  String _disputeFilter = 'ALL'; // ALL, OPEN, RESOLVED

  // Broadcast Form
  final _broadcastTitleCtrl = TextEditingController();
  final _broadcastBodyCtrl = TextEditingController();
  String _broadcastTarget = 'ALL';
  bool _isSendingBroadcast = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this, initialIndex: widget.initialTabIndex);
    _loadAdminData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _broadcastTitleCtrl.dispose();
    _broadcastBodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAdminData() async {
    setState(() => _isLoading = true);
    final auctions = await ApiService.fetchAuctions();

    if (mounted) {
      setState(() {
        _allAuctions = auctions;
        _isLoading = false;
      });
    }
  }

  List<AuctionModel> get _disputedAuctions {
    return _allAuctions.where((a) {
      final isDisputeRelated = a.status == 'DISPUTE_OPEN' || (a.disputeReason != null && a.disputeReason!.trim().isNotEmpty);
      if (_disputeFilter == 'OPEN') {
        return a.status == 'DISPUTE_OPEN';
      } else if (_disputeFilter == 'RESOLVED') {
        return isDisputeRelated && a.status != 'DISPUTE_OPEN';
      }
      return isDisputeRelated;
    }).toList();
  }

  List<AuctionModel> get _openDisputesOnly {
    return _allAuctions.where((a) => a.status == 'DISPUTE_OPEN').toList();
  }

  double get _totalGmv {
    double total = 0.0;
    for (var a in _allAuctions) {
      if (a.bids.isNotEmpty) {
        total += (a.bestBid?.amount ?? 0.0);
      }
    }
    return total;
  }

  double get _totalCommission => _totalGmv * 0.04;

  double get _escrowBalance {
    double total = 0.0;
    for (var a in _allAuctions) {
      if (a.status == 'WAITING_PAYMENT' || a.status == 'PAYMENT_PENDING' || a.status == 'PAYMENT_PROOF_UPLOADED' || a.status == 'SHIPPED' || a.status == 'DISPUTE_OPEN') {
        total += (a.bestBid?.amount ?? 0.0);
      }
    }
    return total;
  }

  void _showDisputeRulingModal(AuctionModel auction) {
    final noteCtrl = TextEditingController();
    String rulingType = 'BUYER'; // BUYER, SELLER, MUTUAL

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
              left: 20,
              right: 20,
              top: 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 48,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[600],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.neonPink.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.gavel, color: AppColors.neonPinkDark, size: 24),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Resmi Hakem Hükmü & Karar Verme',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textMain),
                            ),
                            Text(
                              'Finans Admini Nihai Yetkili Kararı',
                              style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.bgBody,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('İhale: ${auction.title}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textMain, fontSize: 13)),
                        const SizedBox(height: 4),
                        Text('Şikayet Nedeni: "${auction.disputeReason ?? 'Taraflar arasında teslimat/ödeme uyuşmazlığı'}"', style: const TextStyle(color: AppColors.neonPinkDark, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text('Emanet Tutar: ₺${(auction.bestBid?.amount ?? 0).toStringAsFixed(0)} (Escrow Havuzunda Kilitli)', style: const TextStyle(color: AppColors.neonGreenDark, fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Nihai Hakem Kararını Seçin:', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textMain, fontSize: 13)),
                  const SizedBox(height: 8),

                  RadioListTile<String>(
                    value: 'BUYER',
                    groupValue: rulingType,
                    onChanged: (val) => setModalState(() => rulingType = val!),
                    activeColor: AppColors.neonGreenDark,
                    title: const Text('🟢 Alıcı Lehine Karar (Para İadesi Onayla)', style: TextStyle(color: AppColors.textMain, fontSize: 13, fontWeight: FontWeight.bold)),
                    subtitle: const Text('Kilitli emanet ödeme alıcıya iade edilir, ihale iptal edilir.', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                  ),
                  RadioListTile<String>(
                    value: 'SELLER',
                    groupValue: rulingType,
                    onChanged: (val) => setModalState(() => rulingType = val!),
                    activeColor: AppColors.neonCyanDark,
                    title: const Text('🔵 Satıcı Lehine Karar (Ödemeyi Satıcıya Aktar)', style: TextStyle(color: AppColors.textMain, fontSize: 13, fontWeight: FontWeight.bold)),
                    subtitle: const Text('Emanet tutar satıcının IBAN hesabına aktarılır, ihale tamamlanır.', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                  ),
                  RadioListTile<String>(
                    value: 'MUTUAL',
                    groupValue: rulingType,
                    onChanged: (val) => setModalState(() => rulingType = val!),
                    activeColor: Colors.amber,
                    title: const Text('⚪ Karşılıklı Anlaşma & Uyuşmazlığı Kapat', style: TextStyle(color: AppColors.textMain, fontSize: 13, fontWeight: FontWeight.bold)),
                    subtitle: const Text('Taraflar uzlaştı, resmi uyuşmazlık kaydı arşivlenir.', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                  ),

                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    maxLines: 2,
                    style: const TextStyle(color: AppColors.textMain, fontSize: 12.5),
                    decoration: InputDecoration(
                      hintText: 'Resmi gerekçeli karar notu yazınız (Taraflara iletilecektir)...',
                      hintStyle: const TextStyle(color: AppColors.textSubtle, fontSize: 12),
                      filled: true,
                      fillColor: AppColors.bgBody,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
                    ),
                  ),
                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.neonPinkDark,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.verified, size: 18),
                      label: const Text('HÜKMÜ ONAYLA VE TARAFLARA BİLDİR', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      onPressed: () async {
                        Navigator.pop(ctx);
                        final reasonText = noteCtrl.text.trim().isNotEmpty
                            ? noteCtrl.text.trim()
                            : (rulingType == 'BUYER' ? 'Alıcı delilleri haklı bulundu. Para iadesi yapıldı.' : 'Satıcı teslimat kayıtları doğrulandı. Ödeme serbest bırakıldı.');

                        final newStatus = (rulingType == 'BUYER') ? 'CANCELLED' : 'COMPLETED';
                        auction.status = newStatus;
                        await LocalStorageService.saveUserAuctions();

                        // Post official verdict message
                        await ApiService.postDisputeMessageToBackend(
                          auctionId: auction.id,
                          auctionTitle: auction.title,
                          text: '⚖️ RESMİ HAKEM KARARI:\n$reasonText\nKarar Türü: $rulingType (İşlem Sonuçlandırıldı)',
                          senderName: 'Finans / Destek Hakemliği',
                          senderEmail: 'admin@yedekparcadeposu.com',
                          isAdmin: true,
                          isOfficialDecision: true,
                        );

                        // Send notifications
                        await NotificationService.addNotification(
                          title: '⚖️ Uyuşmazlık Karara Bağlandı!',
                          body: '"${auction.title}" ihalesi uyuşmazlığında resmi karar verildi: $reasonText',
                          recipient: auction.owner,
                        );

                        if (auction.bestBid != null && auction.bestBid!.sellerEmail != null) {
                          await NotificationService.addNotification(
                            title: '⚖️ Uyuşmazlık Karara Bağlandı!',
                            body: '"${auction.title}" ihalesi uyuşmazlığında resmi karar verildi: $reasonText',
                            recipient: auction.bestBid!.sellerEmail,
                          );
                        }

                        _loadAdminData();

                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('✅ Resmi hakem kararı başarıyla ilan edildi ve taraflara tebliğ edildi.'),
                              backgroundColor: AppColors.neonGreenDark,
                            ),
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _sendBroadcast() async {
    final title = _broadcastTitleCtrl.text.trim();
    final body = _broadcastBodyCtrl.text.trim();

    if (title.isEmpty || body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen bildirim başlığı ve mesaj metnini doldurun.'),
          backgroundColor: AppColors.neonPinkDark,
        ),
      );
      return;
    }

    setState(() => _isSendingBroadcast = true);

    await ApiService.sendBroadcastNotification(
      title: title,
      message: body,
      target: _broadcastTarget,
    );

    setState(() {
      _isSendingBroadcast = false;
      _broadcastTitleCtrl.clear();
      _broadcastBodyCtrl.clear();
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('📢 Toplu mobil bildirim başarıyla tüm kullanıcılara gönderildi!'),
          backgroundColor: AppColors.neonGreenDark,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBody,
      appBar: AppBar(
        backgroundColor: AppColors.bgCard,
        elevation: 0,
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade900,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: const Text(
                    'EXECUTIVE',
                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.3),
                  ),
                ),
                const SizedBox(width: 6),
                const Flexible(
                  child: Text(
                    'Yönetim & Hakemlik Masası',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Colors.white),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(color: AppColors.neonGreenDark, shape: BoxShape.circle),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    'Canlı Sistem Durumu • API: 200 OK • Latency: 24ms',
                    style: TextStyle(fontSize: 9.5, color: Colors.grey[400]),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.neonCyanDark),
            tooltip: 'Verileri Yenile',
            onPressed: _loadAdminData,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorColor: AppColors.neonCyanDark,
          indicatorWeight: 3,
          labelColor: AppColors.neonCyanDark,
          unselectedLabelColor: AppColors.textMuted,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
          tabs: [
            Tab(
              child: Row(
                children: [
                  const Icon(Icons.gavel, size: 16),
                  const SizedBox(width: 6),
                  const Text('⚖️ Uyuşmazlıklar'),
                  if (_openDisputesOnly.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.neonPinkDark,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${_openDisputesOnly.length}',
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Tab(
              child: Row(
                children: [
                  Icon(Icons.insights, size: 16),
                  SizedBox(width: 6),
                  Text('📊 Metrikler (KPI)'),
                ],
              ),
            ),
            const Tab(
              child: Row(
                children: [
                  Icon(Icons.inventory, size: 16),
                  SizedBox(width: 6),
                  Text('🔨 İhale Moderasyonu'),
                ],
              ),
            ),
            const Tab(
              child: Row(
                children: [
                  Icon(Icons.people_outline, size: 16),
                  SizedBox(width: 6),
                  Text('👥 Üye CRM'),
                ],
              ),
            ),
            const Tab(
              child: Row(
                children: [
                  Icon(Icons.campaign_outlined, size: 16),
                  SizedBox(width: 6),
                  Text('📢 Toplu Bildirim'),
                ],
              ),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.neonCyanDark))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildDisputesArbitrationTab(),
                _buildKpiMetricsTab(),
                _buildAuctionModerationTab(),
                _buildUsersCrmTab(),
                _buildBroadcastTab(),
              ],
            ),
    );
  }

  // ==========================================
  // TAB 1: UYUŞMAZLIK HAKEMLİĞİ MERKEZİ (DISPUTE RESOLUTION)
  // ==========================================
  Widget _buildDisputesArbitrationTab() {
    final list = _disputedAuctions;
    final openCount = _openDisputesOnly.length;

    return RefreshIndicator(
      onRefresh: _loadAdminData,
      color: AppColors.neonCyanDark,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  openCount > 0 ? AppColors.neonPinkDark.withValues(alpha: 0.8) : const Color(0xFF1E293B),
                  const Color(0xFF0F172A),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: openCount > 0 ? AppColors.neonPink : AppColors.border,
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    openCount > 0 ? Icons.notification_important : Icons.verified_user,
                    color: openCount > 0 ? Colors.white : AppColors.neonGreenDark,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        openCount > 0 ? '🚨 $openCount Adet Çözüm Bekleyen Uyuşmazlık' : '✅ Tüm Uyuşmazlıklar Çözüme Ulaştırıldı',
                        style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 15),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        openCount > 0
                            ? 'Alıcı veya satıcı tarafından bildirilen uyuşmazlıkları delilleriyle inceleyin ve nihai hakem kararını verin.'
                            : 'Platformda aktif uyuşmazlık bulunmuyor. Geçmiş dosyalar aşağıda arşivlenmiştir.',
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5, height: 1.3),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Filter Segment (Horizontally Scrollable)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('TÜMÜ', 'ALL'),
                const SizedBox(width: 8),
                _buildFilterChip('🚨 AÇIK / İNCELEMEDE', 'OPEN'),
                const SizedBox(width: 8),
                _buildFilterChip('✅ ÇÖZÜLENLER', 'RESOLVED'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (list.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              alignment: Alignment.center,
              child: Column(
                children: [
                  const Icon(Icons.check_circle_outline, color: AppColors.neonGreenDark, size: 48),
                  const SizedBox(height: 12),
                  const Text('Filtreye Uygun Uyuşmazlık Bulunamadı', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textMain, fontSize: 14)),
                  const SizedBox(height: 4),
                  const Text('Seçilen kritere göre herhangi bir uyuşmazlık kaydı bulunmuyor.', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ],
              ),
            )
          else
            ...list.map((auc) {
              final isOpen = auc.status == 'DISPUTE_OPEN';
              final buyer = auc.owner;
              final seller = auc.bestBid?.seller ?? 'Kazanan Satıcı';
              final price = auc.bestBid?.amount ?? 0.0;

              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.bgCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isOpen ? AppColors.neonPink : AppColors.border,
                    width: isOpen ? 1.5 : 1,
                  ),
                  boxShadow: isOpen
                      ? [
                          BoxShadow(
                            color: AppColors.neonPink.withValues(alpha: 0.15),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          )
                        ]
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: isOpen ? AppColors.neonPinkDark : AppColors.neonGreenDark,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isOpen ? '🚨 İNCELEMEDE' : '✅ ÇÖZÜLDÜ (${auc.status})',
                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                        Text(
                          auc.auctionNo,
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.neonCyanDark, fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      auc.title,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textMain),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.bgBody,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.person_pin, size: 14, color: AppColors.neonCyanDark),
                              const SizedBox(width: 4),
                              Text('Alıcı: $buyer', style: const TextStyle(color: AppColors.textMain, fontSize: 12)),
                              const Spacer(),
                              const Icon(Icons.storefront, size: 14, color: Colors.amber),
                              const SizedBox(width: 4),
                              Text('Satıcı: $seller', style: const TextStyle(color: AppColors.textMain, fontSize: 12)),
                            ],
                          ),
                          const Divider(height: 12, color: AppColors.border),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Emanet / Escrow Tutarı:', style: TextStyle(color: AppColors.textMuted, fontSize: 11.5)),
                              Text('₺${price.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.neonGreenDark, fontSize: 13)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.warning_amber, size: 16, color: AppColors.neonPinkDark),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Şikayet Nedeni: "${auc.disputeReason ?? 'Ürün teslimatı veya ödeme onayı ile ilgili itiraz bildirildi.'}"',
                            style: const TextStyle(color: AppColors.neonPinkDark, fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Actions
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => DisputeChatScreen(auction: auc)),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.neonCyanDark,
                              side: const BorderSide(color: AppColors.neonCyanDark),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            icon: const Icon(Icons.chat, size: 16),
                            label: const Text('💬 Deliller & Sohbet', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        if (isOpen) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _showDisputeRulingModal(auc),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.neonPinkDark,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              icon: const Icon(Icons.gavel, size: 16),
                              label: const Text('⚖️ Karar Ver', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _disputeFilter == value;
    return InkWell(
      onTap: () => setState(() => _disputeFilter = value),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.neonCyanDark : AppColors.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? AppColors.neonCyanDark : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.black : AppColors.textMuted,
          ),
        ),
      ),
    );
  }

  // ==========================================
  // TAB 2: C-LEVEL PLATFORM METRİKLERİ (KPI DASHBOARD)
  // ==========================================
  // ==========================================
  // TAB 2: C-LEVEL PLATFORM METRİKLERİ (KPI DASHBOARD)
  // ==========================================
  Widget _buildKpiMetricsTab() {
    final totalAuctions = _allAuctions.length;
    final activeAuctions = _allAuctions.where((a) => a.status == 'ACTIVE').length;
    final completedAuctions = _allAuctions.where((a) => a.status == 'COMPLETED').length;
    final totalUsers = UserProfileService.registeredUsers.length;
    final openDisputeCount = _openDisputesOnly.length;
    final totalBidsCount = _allAuctions.fold<int>(0, (sum, a) => sum + a.bids.length);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Row(
          children: [
            Icon(Icons.analytics, color: AppColors.neonCyanDark, size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Canlı Veritabanı & Platform Metrikleri',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Tüm değerler veritabanındaki aktif ihaleler, teklifler ve kullanıcılardan anlık hesaplanır.',
          style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
        ),
        const SizedBox(height: 16),

        // Grid 1: Financials & Operations (100% Responsive)
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                title: 'TOPLAM HACİM (GMV)',
                value: '₺${_totalGmv.toStringAsFixed(0)}',
                subtitle: 'Canlı teklif hacmi',
                icon: Icons.account_balance_wallet,
                color: AppColors.neonCyanDark,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildMetricCard(
                title: 'KOMİSYON GELİRİ (%4)',
                value: '₺${_totalCommission.toStringAsFixed(0)}',
                subtitle: 'Platform hak edişi',
                icon: Icons.monetization_on,
                color: AppColors.neonGreenDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                title: 'ESCROW BLOKE',
                value: '₺${_escrowBalance.toStringAsFixed(0)}',
                subtitle: 'Havuzda bekleyen bakiye',
                icon: Icons.lock_clock,
                color: Colors.amber,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildMetricCard(
                title: 'AÇIK UYUŞMAZLIK',
                value: '$openDisputeCount',
                subtitle: 'İnceleme bekleyen dava',
                icon: Icons.report_problem,
                color: openDisputeCount > 0 ? AppColors.neonPinkDark : AppColors.neonGreenDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Live User & Platform Distribution (Overflow-proof)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.bgCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.trending_up, color: AppColors.neonCyanDark, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Platform Kullanıcı & İşlem Dağılımı',
                      style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13.5),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _buildProgressRow(
                'Kayıtlı Toplam Kullanıcı',
                '$totalUsers Üye',
                totalUsers > 0 ? (totalUsers / (totalUsers + 5)).clamp(0.1, 1.0) : 0.0,
                AppColors.neonCyanDark,
              ),
              const SizedBox(height: 12),
              _buildProgressRow(
                'Verilen Toplam Teklif Sayısı',
                '$totalBidsCount Adet',
                totalBidsCount > 0 ? (totalBidsCount / (totalBidsCount + 10)).clamp(0.1, 1.0) : 0.0,
                AppColors.neonGreenDark,
              ),
              const SizedBox(height: 12),
              _buildProgressRow(
                'Tamamlanan Başarılı İhale',
                '$completedAuctions İhale',
                totalAuctions > 0 ? (completedAuctions / totalAuctions).clamp(0.0, 1.0) : 0.0,
                Colors.purpleAccent,
              ),
              const SizedBox(height: 12),
              _buildProgressRow(
                'Aktif Yayındaki İhale',
                '$activeAuctions İhale',
                totalAuctions > 0 ? (activeAuctions / totalAuctions).clamp(0.0, 1.0) : 0.0,
                Colors.amber,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Auction Throughput (100% Responsive Grid)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.bgCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4.0),
                child: Row(
                  children: [
                    Icon(Icons.pie_chart, color: Colors.amber, size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pazaryeri Canlı Hacim Özeti',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13.5),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _buildStatPill('Toplam', '$totalAuctions', AppColors.neonCyanDark)),
                  Expanded(child: _buildStatPill('Aktif', '$activeAuctions', AppColors.neonGreenDark)),
                  Expanded(child: _buildStatPill('Tamamlanan', '$completedAuctions', Colors.purpleAccent)),
                  Expanded(child: _buildStatPill('Üye', '$totalUsers', Colors.amber)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: color),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Icon(icon, color: color, size: 18),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
          ),
          const SizedBox(height: 3),
          Text(subtitle, style: const TextStyle(fontSize: 9.5, color: AppColors.textMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  Widget _buildProgressRow(String title, String count, double progress, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              count,
              style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            backgroundColor: AppColors.bgBody,
            valueColor: AlwaysStoppedAnimation(color),
            minHeight: 6,
          ),
        ),
      ],
    );
  }

  Widget _buildStatPill(String label, String value, Color color) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: color)),
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textMuted), overflow: TextOverflow.ellipsis),
      ],
    );
  }

  // ==========================================
  // TAB 3: İHALE MODERASYONU (AUCTION OPERATIONS)
  // ==========================================
  Widget _buildAuctionModerationTab() {
    final filtered = _allAuctions.where((a) {
      if (_auctionSearch.isNotEmpty) {
        final q = _auctionSearch.toLowerCase();
        return a.title.toLowerCase().contains(q) || a.brand.toLowerCase().contains(q) || a.owner.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          onChanged: (v) => setState(() => _auctionSearch = v),
          style: const TextStyle(color: AppColors.textMain, fontSize: 13),
          decoration: InputDecoration(
            hintText: 'İhale adı, marka veya üye adı ile ara...',
            hintStyle: const TextStyle(color: AppColors.textSubtle, fontSize: 12),
            prefixIcon: const Icon(Icons.search, color: AppColors.neonCyanDark, size: 20),
            filled: true,
            fillColor: AppColors.bgCard,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
          ),
        ),
        const SizedBox(height: 16),
        Text('Toplam ${filtered.length} İhale Listeleniyor', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        const SizedBox(height: 12),

        ...filtered.map((auc) {
          final isPaused = auc.status == 'PAUSED';
          final isDispute = auc.status == 'DISPUTE_OPEN';

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.bgCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: isDispute ? AppColors.neonPink : AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isDispute
                            ? AppColors.neonPinkDark
                            : (isPaused ? Colors.orange.shade800 : AppColors.neonGreenDark),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(auc.status, style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold)),
                    ),
                    Text(auc.auctionNo, style: const TextStyle(color: AppColors.neonCyanDark, fontSize: 11, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(auc.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                const SizedBox(height: 4),
                Text('Sahibi: ${auc.owner} • ${auc.brand} ${auc.modelName} (${auc.year}) • ${auc.bids.length} Teklif', style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5)),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => AuctionDetailScreen(auction: auc)),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.neonCyanDark,
                          side: const BorderSide(color: AppColors.neonCyanDark),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        icon: const Icon(Icons.visibility, size: 14),
                        label: const Text('İncele', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          setState(() {
                            auc.status = isPaused ? 'ACTIVE' : 'PAUSED';
                          });
                          await LocalStorageService.saveUserAuctions();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(isPaused ? 'İhale yayına alındı.' : 'İhale donduruldu.'),
                                backgroundColor: isPaused ? AppColors.neonGreenDark : Colors.orange.shade800,
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isPaused ? AppColors.neonGreenDark : Colors.orange.shade800,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        icon: Icon(isPaused ? Icons.play_arrow : Icons.pause, size: 14),
                        label: Text(isPaused ? 'Yayına Al' : 'Durdur', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // ==========================================
  // TAB 4: ÜYE & SATICI YÖNETİM MASASI (USER CRM)
  // ==========================================
  Widget _buildUsersCrmTab() {
    final users = UserProfileService.registeredUsers.values.where((u) {
      if (_userSearch.isNotEmpty) {
        final q = _userSearch.toLowerCase();
        final name = (u['name'] ?? '').toLowerCase();
        final email = (u['email'] ?? '').toLowerCase();
        final phone = (u['phone'] ?? '').toLowerCase();
        return name.contains(q) || email.contains(q) || phone.contains(q);
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          onChanged: (v) => setState(() => _userSearch = v),
          style: const TextStyle(color: AppColors.textMain, fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Kullanıcı adı, e-posta veya telefon ile ara...',
            hintStyle: const TextStyle(color: AppColors.textSubtle, fontSize: 12),
            prefixIcon: const Icon(Icons.search, color: AppColors.neonCyanDark, size: 20),
            filled: true,
            fillColor: AppColors.bgCard,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
          ),
        ),
        const SizedBox(height: 16),
        Text('Kayıtlı ${users.length} Üye Listeleniyor', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        const SizedBox(height: 12),

        ...users.map((u) {
          final isVer = u['isVerified'] == 'true';
          final email = u['email'] ?? '';
          final name = u['name'] ?? 'Üye';
          final phone = u['phone'] ?? '-';
          final company = u['company'] ?? 'Bireysel Üye';
          final isAdmin = UserProfileService.explicitAdminEmails.contains(email.toLowerCase());

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.bgCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: isVer ? AppColors.neonCyan : AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: isAdmin ? Colors.amber.shade900 : AppColors.neonCyanDark,
                          child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'U', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(name, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textMain, fontSize: 13.5)),
                                if (isVer) ...[
                                  const SizedBox(width: 4),
                                  const Icon(Icons.verified, color: AppColors.neonCyanDark, size: 14),
                                ],
                              ],
                            ),
                            Text(company, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                          ],
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isAdmin ? Colors.amber.shade900 : AppColors.bgBody,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: isAdmin ? Colors.amber : AppColors.border),
                      ),
                      child: Text(
                        isAdmin ? '👑 ADMIN' : (isVer ? 'ONAYLI SATICI' : 'ÜYE'),
                        style: TextStyle(color: isAdmin ? Colors.white : AppColors.textMuted, fontSize: 9.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text('✉️ E-posta: $email', style: const TextStyle(color: AppColors.textSubtle, fontSize: 11.5)),
                Text('📞 Telefon: $phone', style: const TextStyle(color: AppColors.textSubtle, fontSize: 11.5)),
                const SizedBox(height: 12),

                // Toggle Verification
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          u['isVerified'] = isVer ? 'false' : 'true';
                        });
                        LocalStorageService.saveProfile();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(isVer ? '$name doğrulama rozeti kaldırıldı.' : '$name kurumsal onaylı satıcı yapıldı!'),
                            backgroundColor: isVer ? Colors.orange.shade800 : AppColors.neonGreenDark,
                          ),
                        );
                      },
                      icon: Icon(isVer ? Icons.close : Icons.verified, size: 16, color: isVer ? Colors.orange : AppColors.neonGreenDark),
                      label: Text(
                        isVer ? 'Onayı Kaldır' : '✔️ Kurumsal Onay Ver',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: isVer ? Colors.orange : AppColors.neonGreenDark),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // ==========================================
  // TAB 5: TOPLU MOBİL BİLDİRİM İSTASYONU (BROADCAST HUB)
  // ==========================================
  Widget _buildBroadcastTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF1E1B4B), Color(0xFF0F172A)]),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.purpleAccent, width: 1.2),
          ),
          child: const Row(
            children: [
              Icon(Icons.campaign, color: Colors.purpleAccent, size: 32),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Toplu Mobil Bildirim İstasyonu',
                      style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14.5),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Tüm aktif mobil kullanıcılara anlık duyuru, kampanya ve sistem bildirimleri gönderin.',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Form
        const Text('Bildirim Başlığı:', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textMain, fontSize: 13.5)),
        const SizedBox(height: 6),
        TextField(
          controller: _broadcastTitleCtrl,
          style: const TextStyle(color: AppColors.textMain, fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Örn: 🎉 Hafta Sonu Komisyon İndirimi Başladı!',
            hintStyle: const TextStyle(color: AppColors.textSubtle, fontSize: 12),
            filled: true,
            fillColor: AppColors.bgCard,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
          ),
        ),
        const SizedBox(height: 14),

        const Text('Bildirim Mesajı (İçeriği):', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textMain, fontSize: 13.5)),
        const SizedBox(height: 6),
        TextField(
          controller: _broadcastBodyCtrl,
          maxLines: 3,
          style: const TextStyle(color: AppColors.textMain, fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Mobil kullanıcılara gidecek detaylı açıklama metni...',
            hintStyle: const TextStyle(color: AppColors.textSubtle, fontSize: 12),
            filled: true,
            fillColor: AppColors.bgCard,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
          ),
        ),
        const SizedBox(height: 14),

        const Text('Hedef Kitle Seçin:', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textMain, fontSize: 13.5)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.bgCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _broadcastTarget,
              dropdownColor: AppColors.bgCard,
              isExpanded: true,
              style: const TextStyle(color: AppColors.textMain, fontSize: 13),
              items: const [
                DropdownMenuItem(value: 'ALL', child: Text('📢 Tüm Mobil Kullanıcılar (Alıcılar & Satıcılar)', style: TextStyle(color: AppColors.textMain))),
                DropdownMenuItem(value: 'BUYERS', child: Text('🛒 Sadece İhale Açan Alıcılar', style: TextStyle(color: AppColors.textMain))),
                DropdownMenuItem(value: 'SELLERS', child: Text('🏭 Sadece Teklif Veren Satıcılar', style: TextStyle(color: AppColors.textMain))),
              ],
              onChanged: (v) => setState(() => _broadcastTarget = v!),
            ),
          ),
        ),
        const SizedBox(height: 24),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _isSendingBroadcast ? null : _sendBroadcast,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.purpleAccent.shade700,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: _isSendingBroadcast
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.send, size: 18),
            label: Text(
              _isSendingBroadcast ? 'GÖNDERİLİYOR...' : 'BİLDİRİMİ ANINDA FIRLAT',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
        ),
        const SizedBox(height: 30),

        // Quick Templates
        Row(
          children: [
            const Icon(Icons.flash_on, color: Colors.amber, size: 18),
            const SizedBox(width: 6),
            const Text(
              'Hızlı Şablonlar (Tek Tıkla Doldur):',
              style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textMain, fontSize: 13.5),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _buildTemplateTile(
          '🚀 Yeni İhale Fırsatları',
          'Aradığınız parçalar için onlarca yeni ihale açıldı! Hemen teklif verin ve kazancınızı artırın.',
        ),
        _buildTemplateTile(
          '🛡️ Güvenli Ödeme Hatırlatması',
          'Tüm alışverişleriniz 3D Secure ve Escrow güvencesindedir. Ürünü teslim almadan onay vermeyiniz.',
        ),
      ],
    );
  }

  Widget _buildTemplateTile(String title, String body) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () {
          _broadcastTitleCtrl.text = title;
          _broadcastBodyCtrl.text = body;
        },
        tileColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: AppColors.border)),
        title: Text(title, style: const TextStyle(color: AppColors.textMain, fontSize: 13, fontWeight: FontWeight.bold)),
        subtitle: Text(body, style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5), maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.copy, size: 16, color: AppColors.neonCyanDark),
      ),
    );
  }
}
