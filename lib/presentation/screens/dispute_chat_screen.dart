import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/auction_model.dart';
import '../../data/models/bid_model.dart';
import '../../data/repositories/mock_auction_repository.dart';
import '../../data/services/api_service.dart';
import '../../data/services/local_storage_service.dart';
import '../../data/services/notification_service.dart';
import '../../data/services/user_profile_service.dart';

class DisputeChatScreen extends StatefulWidget {
  final AuctionModel? auction;
  final String? initialReason;

  const DisputeChatScreen({
    super.key,
    this.auction,
    this.initialReason,
  });

  @override
  State<DisputeChatScreen> createState() => _DisputeChatScreenState();
}

class _DisputeChatScreenState extends State<DisputeChatScreen> {
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String get _auctionKey => widget.auction?.id ?? 'global-dispute';

  List<Map<String, dynamic>> get _messages {
    return MockAuctionRepository.disputeMessagesStore[_auctionKey] ?? [];
  }

  @override
  void initState() {
    super.initState();
    _cleanSampleMessages();
    _fetchBackendDisputeMessages();
  }

  void _cleanSampleMessages() {
    // Remove any hardcoded sample/template messages
    final current = MockAuctionRepository.disputeMessagesStore[_auctionKey];
    if (current != null) {
      current.removeWhere((m) {
        final text = (m['text']?.toString() ?? '');
        return text.contains('uyuşmazlık kaydınız oluşturulmuştur. Tarafların açıklamaları, dekont ve kargo kayıtları incelenmektedir');
      });
    }
  }

  Future<void> _fetchBackendDisputeMessages() async {
    if (widget.auction == null) return;
    final remoteMsgs = await ApiService.fetchDisputeMessagesFromBackend(
      widget.auction!.id,
      auctionTitle: widget.auction!.title,
    );

    if (mounted) {
      setState(() {
        final current = MockAuctionRepository.disputeMessagesStore.putIfAbsent(_auctionKey, () => []);
        current.removeWhere((m) {
          final text = (m['text']?.toString() ?? '');
          return text.contains('uyuşmazlık kaydınız oluşturulmuştur. Tarafların açıklamaları, dekont ve kargo kayıtları incelenmektedir');
        });

        for (final r in remoteMsgs) {
          final text = r['text']?.toString() ?? '';
          final alreadyExists = current.any((c) => (c['text']?.toString() ?? '') == text);
          if (!alreadyExists) {
            current.add(r);
          }
        }
      });
      LocalStorageService.saveUserAuctions();
    }
  }

  void _sendMessage() {
    final text = _msgController.text.trim();
    if (text.isEmpty) return;

    final now = DateTime.now();
    final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final bool isAdmin = UserProfileService.currentIsAdmin;
    final currentUserName = UserProfileService.currentUserName.replaceAll('(Siz)', '').trim();
    final currentUserEmail = UserProfileService.currentEmail.toLowerCase().trim();
    final isBuyer = widget.auction != null ? UserProfileService.isOwner(widget.auction!.owner) : true;
    final roleTag = isAdmin ? 'Admin' : (isBuyer ? 'Alıcı' : 'Satıcı');

    final String senderLabel = isAdmin
        ? '🛡️ Finans / Destek Admin'
        : '$currentUserName ($roleTag)';

    final newMsg = {
      'id': 'disp-msg-${now.millisecondsSinceEpoch}',
      'sender': senderLabel,
      'senderEmail': currentUserEmail,
      'text': text,
      'isAdmin': isAdmin,
      'time': timeStr,
      'createdAt': now.toIso8601String(),
    };

    setState(() {
      MockAuctionRepository.disputeMessagesStore.putIfAbsent(_auctionKey, () => []).add(newMsg);
    });

    LocalStorageService.saveUserAuctions();

    if (widget.auction != null) {
      // Post to Django Backend Database with fallback
      ApiService.postDisputeMessageToBackend(
        auctionId: widget.auction!.id,
        auctionTitle: widget.auction!.title,
        text: text,
        senderName: senderLabel,
        senderEmail: currentUserEmail,
        isAdmin: isAdmin,
      );

      final recipient = isBuyer
          ? (widget.auction!.bestBid?.seller ?? 'Satıcı')
          : widget.auction!.owner;
      NotificationService.addNotification(
        title: '🚨 Uyuşmazlık Mesajı',
        body: '"${widget.auction!.title}" ihalesi uyuşmazlığında yeni mesaj: "$text"',
        recipient: recipient,
      );
    }

    _msgController.clear();

    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _resolveDispute(String decisionType) {
    String decisionText = '';
    String snackMsg = '';

    if (decisionType == 'APPROVE_PAYMENT') {
      decisionText = '⚖️ HAKEM KARARI: Alıcının ödeme dekontu onaylandı. İhale süreci devam ediyor (Kargolama Aşamasında).';
      snackMsg = 'İhale ödemesi onaylandı. Kargolama sürecine geçildi.';
      if (widget.auction != null) {
        widget.auction!.status = 'PAYMENT_APPROVED';
      }
    } else if (decisionType == 'CANCEL_REFUND') {
      decisionText = '⚖️ HAKEM KARARI: İhale iptal edilmiştir. Ücret alıcıya iade edilecektir.';
      snackMsg = 'İhale iptal edildi ve iade başlatıldı.';
      if (widget.auction != null) {
        widget.auction!.status = 'CANCELLED';
      }
    } else {
      decisionText = '⚖️ HAKEM KARARI: Taraflara kontrol ve ek belge için 24 saat ek süre tanımlanmıştır.';
      snackMsg = '24 saat ek süre tanımlandı.';
    }

    final now = DateTime.now();
    final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    final decisionMsg = {
      'id': 'disp-decision-${now.millisecondsSinceEpoch}',
      'sender': '⚖️ Finans Admin (Resmi Karar)',
      'senderEmail': 'destek@yedekparcadeposu.com',
      'text': decisionText,
      'isAdmin': true,
      'isOfficialDecision': true,
      'time': timeStr,
      'createdAt': now.toIso8601String(),
    };

    setState(() {
      MockAuctionRepository.disputeMessagesStore.putIfAbsent(_auctionKey, () => []).add(decisionMsg);
    });

    LocalStorageService.saveUserAuctions();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(snackMsg),
        backgroundColor: decisionType == 'CANCEL_REFUND' ? AppColors.neonPinkDark : AppColors.neonGreenDark,
      ),
    );

    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final myEmail = UserProfileService.currentEmail.toLowerCase().trim();
    final myName = UserProfileService.currentUserName.replaceAll('(Siz)', '').trim();

    String titleText = 'Uyuşmazlık Destek Paneli';
    String subtitleText = 'Finans Admini & Destek Hakemliği';

    if (widget.auction != null) {
      final auc = widget.auction!;
      titleText = auc.title;
      final buyerName = auc.owner.replaceAll('(Siz)', '').replaceAll('(Alıcı)', '').trim();
      
      BidModel? winBid;
      if (auc.winnerBidId != null && auc.bids.isNotEmpty) {
        try {
          winBid = auc.bids.firstWhere((b) => b.id == auc.winnerBidId);
        } catch (_) {
          if (auc.bids.isNotEmpty) winBid = auc.bids.first;
        }
      } else if (auc.bids.isNotEmpty) {
        winBid = auc.bestBid ?? auc.bids.first;
      }
      final sellerName = winBid != null
          ? winBid.seller.replaceAll('(Siz)', '').replaceAll('(Satıcı)', '').replaceAll('(Kazanan Satıcı)', '').trim()
          : 'Satıcı';

      subtitleText = 'Alıcı: $buyerName  •  Satıcı: $sellerName';
    }

    final msgs = _messages;

    return Scaffold(
      backgroundColor: AppColors.bgBody,
      appBar: AppBar(
        backgroundColor: AppColors.bgCard,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 20, color: AppColors.textMain),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titleText,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textMain),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              subtitleText,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Banner Notice
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: AppColors.neonPinkBg,
            child: Row(
              children: [
                const Icon(Icons.shield, color: AppColors.neonPinkDark, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    UserProfileService.currentIsAdmin
                        ? 'Finans / Destek Admin Yetkili Modu — Karar verilene kadar işlem dondurulmuştur.'
                        : '🚨 İhale uyuşmazlık sürecindedir. Finans admini tarafların açıklamalarını incelemektedir.',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.neonPinkDark),
                  ),
                ),
              ],
            ),
          ),

          // Admin Decision Action Bar (Only visible to Platform / Finance Admin)
          if (UserProfileService.currentIsAdmin)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: AppColors.bgCard,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('⚖️ Hakem / Admin Kararı Bağla:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => _resolveDispute('APPROVE_PAYMENT'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.neonGreenDark,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.check_circle_outline, size: 14, color: Colors.white),
                          label: const Text('🟢 Ödemeyi Onayla & Kargoya Geç', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white)),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: () => _resolveDispute('CANCEL_REFUND'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.neonPinkDark,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.cancel_outlined, size: 14, color: Colors.white),
                          label: const Text('🔴 İhaleyi İptal Et & Ücret İade', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white)),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () => _resolveDispute('ADD_TIME'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.amber.shade800,
                            side: BorderSide(color: Colors.amber.shade800),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: Icon(Icons.timer, size: 14, color: Colors.amber.shade800),
                          label: Text('🟡 24s Ek Süre Ver', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.amber.shade800)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // Messages List
          Expanded(
            child: msgs.isEmpty
                ? const Center(
                    child: Text('Henüz uyuşmazlık mesajı bulunmuyor.', style: TextStyle(color: AppColors.textMuted)),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: msgs.length,
                    itemBuilder: (context, index) {
                      final msg = msgs[index];
                      final isAdmin = msg['isAdmin'] == true;
                      final isOfficial = msg['isOfficialDecision'] == true;
                      final senderEmail = (msg['senderEmail']?.toString() ?? '').toLowerCase().trim();
                      final sender = msg['sender']?.toString() ?? '';
                      final text = msg['text']?.toString() ?? '';
                      final time = msg['time']?.toString() ?? 'Az önce';

                      // Exact IS_ME check:
                      bool isMe = false;
                      if (!isAdmin && !isOfficial) {
                        if (senderEmail.isNotEmpty && myEmail.isNotEmpty) {
                          isMe = (senderEmail == myEmail);
                        } else {
                          isMe = sender.contains(myName);
                        }
                      }

                      final Color bubbleBg;
                      final Color borderColor;
                      final Color textColor;
                      final Alignment bubbleAlignment;

                      if (isOfficial) {
                        bubbleBg = AppColors.neonPinkBg;
                        borderColor = AppColors.neonPinkDark;
                        textColor = AppColors.neonPinkDark;
                        bubbleAlignment = Alignment.center;
                      } else if (isAdmin) {
                        bubbleBg = Colors.white;
                        borderColor = AppColors.neonPink;
                        textColor = AppColors.textMain;
                        bubbleAlignment = Alignment.centerLeft;
                      } else if (isMe) {
                        bubbleBg = AppColors.neonCyanDark;
                        borderColor = AppColors.neonCyan;
                        textColor = Colors.white;
                        bubbleAlignment = Alignment.centerRight;
                      } else {
                        bubbleBg = AppColors.bgDarkHeader;
                        borderColor = AppColors.borderStrong;
                        textColor = Colors.white;
                        bubbleAlignment = Alignment.centerLeft;
                      }

                      final String bubbleTitle = isMe
                          ? 'Siz'
                          : sender;

                      return Align(
                        alignment: bubbleAlignment,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
                          decoration: BoxDecoration(
                            color: bubbleBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: borderColor, width: isOfficial ? 1.5 : 1.0),
                            boxShadow: [
                              if (isAdmin || isOfficial)
                                BoxShadow(color: AppColors.neonPink.withValues(alpha: 0.15), blurRadius: 8),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                            children: [
                              Text(
                                bubbleTitle,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isMe
                                      ? Colors.white70
                                      : (isAdmin || isOfficial ? AppColors.neonPinkDark : AppColors.neonCyan),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                text,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: textColor,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 4),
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

          // Input Box
          Container(
            padding: const EdgeInsets.all(12),
            color: AppColors.bgCard,
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgController,
                      style: const TextStyle(color: AppColors.textMain, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Uyuşmazlık mesajınız veya belge açıklaması...',
                        hintStyle: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                        fillColor: AppColors.bgSubtle,
                        filled: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.neonCyanDark,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: _sendMessage,
                    child: const Icon(Icons.send, color: Colors.white, size: 18),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
