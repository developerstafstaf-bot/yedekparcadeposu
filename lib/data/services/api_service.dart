import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/utils/brand_image_archive.dart';
import '../models/auction_model.dart';
import '../models/bid_model.dart';
import '../repositories/mock_auction_repository.dart';
import 'notification_service.dart';
import 'payment_service.dart';
import 'local_storage_service.dart';
import 'user_profile_service.dart';

class ApiService {
  static String activeConnectedUrl = 'http://127.0.0.1:8000/api';
  static bool isBackendConnected = false;
  static String? customLogoUrl;

  /// Fetch live auctions from Django Backend REST API & merge local state
  /// Fetch live auctions from Django Backend REST API & merge local state
  static Future<List<AuctionModel>> fetchAuctions() async {
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    for (var url in candidateUrls) {
      try {
        final cleanBase = url.replaceAll(RegExp(r'/+$'), '');
        final response = await http.get(Uri.parse('$cleanBase/auctions/')).timeout(
          const Duration(seconds: 3),
        );

        if (response.statusCode == 200) {
          isBackendConnected = true;
          activeConnectedUrl = cleanBase;
          fetchSystemSettings(); // Fetch dynamic logo from backend
          final List<dynamic> data = json.decode(response.body);
          final remoteAuctions = data.map((jsonItem) => _parseAuctionFromJson(jsonItem)).toList();

          final List<AuctionModel> combined = [];

          // 1. Authoritative remote Django auctions from DB (ordered by -created_at)
          for (var remote in remoteAuctions) {
            // Reconcile with local userCreatedAuctions if matching by title or id
            final localMatchIdx = MockAuctionRepository.userCreatedAuctions.indexWhere(
              (a) => a.id == remote.id || (a.title.trim().toLowerCase() == remote.title.trim().toLowerCase() && a.brand.trim().toLowerCase() == remote.brand.trim().toLowerCase())
            );
            if (localMatchIdx != -1) {
              final local = MockAuctionRepository.userCreatedAuctions[localMatchIdx];
              if (remote.winnerBidId == null && local.winnerBidId != null) {
                remote.winnerBidId = local.winnerBidId;
                if (remote.status == 'ACTIVE') {
                  remote.status = local.status;
                }
              }
              if (remote.paymentProofFileName == null && local.paymentProofFileName != null) {
                remote.paymentProofFileName = local.paymentProofFileName;
                remote.paymentProofUrl = local.paymentProofUrl;
                remote.paymentProofUploadedAt = local.paymentProofUploadedAt;
                if (remote.status == 'ACTIVE' || remote.status == 'WINNER_SELECTED') {
                  remote.status = local.status;
                }
              }
              if (remote.shippingCompany == null && local.shippingCompany != null) {
                remote.shippingCompany = local.shippingCompany;
                remote.trackingNumber = local.trackingNumber;
                remote.shippingNote = local.shippingNote;
                if (remote.status != 'COMPLETED' && local.status == 'SHIPPED') {
                  remote.status = 'SHIPPED';
                }
              }
              if (local.status == 'COMPLETED') {
                remote.status = 'COMPLETED';
              }
              if (remote.paymentRejectionReason == null && local.paymentRejectionReason != null) {
                remote.paymentRejectionReason = local.paymentRejectionReason;
              }
              if (remote.buyerRatingScore == null && local.buyerRatingScore != null) {
                remote.buyerRatingScore = local.buyerRatingScore;
                remote.buyerRatingComment = local.buyerRatingComment;
              }
              if (remote.sellerRatingScore == null && local.sellerRatingScore != null) {
                remote.sellerRatingScore = local.sellerRatingScore;
                remote.sellerRatingComment = local.sellerRatingComment;
              }
              MockAuctionRepository.userCreatedAuctions[localMatchIdx] = remote;
            }

            combined.add(remote);
          }

          // 2. Add any locally-created auctions not yet synced to backend
          for (var userAuc in MockAuctionRepository.userCreatedAuctions) {
            final existsInCombined = combined.any(
              (a) => a.id == userAuc.id || (a.title.trim().toLowerCase() == userAuc.title.trim().toLowerCase() && a.brand.trim().toLowerCase() == userAuc.brand.trim().toLowerCase())
            );
            if (!existsInCombined) {
              combined.insert(0, userAuc);
            }
          }

          // 3. Fallback sample mock auctions if totally empty
          if (combined.isEmpty) {
            for (var local in MockAuctionRepository.sampleAuctions) {
              if (!combined.any((a) => a.id == local.id)) {
                combined.add(local);
              }
            }
          }

          _mergeCustomBids(combined);
          LocalStorageService.saveUserAuctions();
          return combined;
        }
      } catch (e) {
        // Try next candidate URL in list
      }
    }

    isBackendConnected = false;

    final List<AuctionModel> fallback = [];
    for (var userAuc in MockAuctionRepository.userCreatedAuctions) {
      if (!fallback.any((a) => a.id == userAuc.id)) {
        fallback.add(userAuc);
      }
    }
    for (var local in MockAuctionRepository.sampleAuctions) {
      if (!fallback.any((a) => a.id == local.id)) {
        fallback.add(local);
      }
    }
    _mergeCustomBids(fallback);
    return fallback;
  }

  static void _mergeCustomBids(List<AuctionModel> list) {
    for (var auc in list) {
      if (MockAuctionRepository.customBidsStore.containsKey(auc.id)) {
        final customBids = MockAuctionRepository.customBidsStore[auc.id]!;
        for (var b in customBids) {
          if (!auc.bids.any((existing) => existing.id == b.id)) {
            auc.bids.insert(0, b);
          }
        }
      }

      // Also check userCreatedAuctions for bids
      try {
        final userAucMatch = MockAuctionRepository.userCreatedAuctions.firstWhere((a) => a.id == auc.id);
        if (userAucMatch.bids.isNotEmpty) {
          for (var b in userAucMatch.bids) {
            if (!auc.bids.any((existing) => existing.id == b.id)) {
              auc.bids.insert(0, b);
            }
          }
        }
      } catch (_) {}
    }
  }

  static String get baseUrl => activeConnectedUrl;

  /// Post a new auction to Django REST API with full candidate URL fallback
  static Future<bool> createAuction(AuctionModel auction) async {
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    final payload = {
      'title': auction.title,
      'brand': auction.brand,
      'model_name': auction.modelName,
      'model_year': auction.year,
      'category': auction.category,
      'city': auction.city,
      'district': auction.district,
      'description': auction.description,
      'status': 'ACTIVE',
      'image_url': auction.image,
      'owner_email': UserProfileService.currentEmail,
      'owner_username': UserProfileService.currentUserName,
      'owner_id': UserProfileService.currentUserId,
    };

    for (var url in candidateUrls) {
      try {
        final cleanBase = url.replaceAll(RegExp(r'/+$'), '');
        final response = await http.post(
          Uri.parse('$cleanBase/auctions/'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode(payload),
        ).timeout(const Duration(seconds: 3));

        if (response.statusCode == 201 || response.statusCode == 200) {
          isBackendConnected = true;
          activeConnectedUrl = cleanBase;

          try {
            final data = json.decode(response.body);
            if (data is Map && data['id'] != null) {
              // Update in-memory userCreatedAuctions with authoritative backend object
              final idx = MockAuctionRepository.userCreatedAuctions.indexWhere((a) => a.id == auction.id);
              if (idx != -1) {
                MockAuctionRepository.userCreatedAuctions[idx] = _parseAuctionFromJson(data as Map<String, dynamic>);
              }
              await LocalStorageService.saveUserAuctions();
            }
          } catch (_) {}

          return true;
        }
      } catch (e) {
        // Try next candidate URL
      }
    }
    return false;
  }

  /// Post a new bid to Django REST API
  static Future<bool> postBid({
    required String auctionId,
    required double amount,
    required String note,
    String partCondition = 'IKINCI_EL',
    String? photoUrl,
    String? partBrand,
    String? warranty,
    String? deliveryTime,
    String? sellerCity,
    String? sellerPhone,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/bids/'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'auction': auctionId,
          'amount': amount,
          'note': note,
          'part_condition': partCondition,
          'photo_url': photoUrl,
          'part_brand': partBrand,
          'warranty': warranty,
          'delivery_time': deliveryTime,
          'seller_city': sellerCity,
          'seller_phone': sellerPhone,
        }),
      );
      return response.statusCode == 201 || response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Withdraw/Delete bid from Django REST API
  static Future<bool> withdrawBid(String bidId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/bids/$bidId/'),
      );
      return response.statusCode == 204 || response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Select winning bid for auction on Django backend
  static Future<bool> selectWinner(String auctionId, String bidId, {String? auctionTitle}) async {
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    for (var url in candidateUrls) {
      try {
        final cleanBase = url.replaceAll(RegExp(r'/+$'), '');
        final response = await http.post(
          Uri.parse('$cleanBase/select-winner/'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'auction_id': auctionId,
            'auction_title': auctionTitle ?? '',
            'bid_id': bidId,
          }),
        ).timeout(const Duration(seconds: 3));

        if (response.statusCode == 200 || response.statusCode == 201) {
          isBackendConnected = true;
          activeConnectedUrl = cleanBase;
          return true;
        }
      } catch (e) {
        // Try next candidate URL
      }
    }
    return false;
  }

  /// Cancel winning bid for auction on Django backend
  static Future<bool> cancelWinner(String auctionId, {String? auctionTitle}) async {
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    for (var url in candidateUrls) {
      try {
        final cleanBase = url.replaceAll(RegExp(r'/+$'), '');
        final response = await http.post(
          Uri.parse('$cleanBase/cancel-winner/'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'auction_id': auctionId,
            'auction_title': auctionTitle ?? '',
          }),
        ).timeout(const Duration(seconds: 3));

        if (response.statusCode == 200 || response.statusCode == 201) {
          isBackendConnected = true;
          activeConnectedUrl = cleanBase;
          return true;
        }
      } catch (e) {
        // Try next candidate URL
      }
    }
    return false;
  }

  /// Upload payment receipt on Django backend
  static Future<bool> uploadPaymentProof(String auctionId, String fileName, {String? auctionTitle, String? fileUrl}) async {
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    for (var url in candidateUrls) {
      try {
        final cleanBase = url.replaceAll(RegExp(r'/+$'), '');
        final response = await http.post(
          Uri.parse('$cleanBase/upload-payment-proof/'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'auction_id': auctionId,
            'auction_title': auctionTitle ?? '',
            'file_name': fileName,
            'file_url': fileUrl ?? fileName,
          }),
        ).timeout(const Duration(seconds: 3));

        if (response.statusCode == 200 || response.statusCode == 201) {
          isBackendConnected = true;
          activeConnectedUrl = cleanBase;
          return true;
        }
      } catch (e) {
        // Try next candidate URL
      }
    }
    return false;
  }

  /// Approve payment on Django backend
  static Future<bool> approvePayment(String auctionId, {String? auctionTitle}) async {
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    for (var url in candidateUrls) {
      try {
        final cleanBase = url.replaceAll(RegExp(r'/+$'), '');
        final response = await http.post(
          Uri.parse('$cleanBase/approve-payment/'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'auction_id': auctionId,
            'auction_title': auctionTitle ?? '',
          }),
        ).timeout(const Duration(seconds: 3));

        if (response.statusCode == 200 || response.statusCode == 201) {
          isBackendConnected = true;
          activeConnectedUrl = cleanBase;
          return true;
        }
      } catch (e) {
        // Try next candidate URL
      }
    }
    return false;
  }

  /// Reject payment receipt on Django backend
  static Future<bool> rejectPayment(String auctionId, String reason, {String? auctionTitle}) async {
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    for (var url in candidateUrls) {
      try {
        final cleanBase = url.replaceAll(RegExp(r'/+$'), '');
        final response = await http.post(
          Uri.parse('$cleanBase/reject-payment/'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'auction_id': auctionId,
            'auction_title': auctionTitle ?? '',
            'reason': reason,
          }),
        ).timeout(const Duration(seconds: 3));

        if (response.statusCode == 200 || response.statusCode == 201) {
          isBackendConnected = true;
          activeConnectedUrl = cleanBase;
          return true;
        }
      } catch (e) {
        // Try next candidate URL
      }
    }
    return false;
  }

  /// Ship auction product on Django backend
  static Future<bool> shipAuction(String auctionId, {required String company, required String tracking, String note = '', String? auctionTitle}) async {
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    for (var url in candidateUrls) {
      try {
        final cleanBase = url.replaceAll(RegExp(r'/+$'), '');
        final response = await http.post(
          Uri.parse('$cleanBase/ship-auction/'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'auction_id': auctionId,
            'auction_title': auctionTitle ?? '',
            'company': company,
            'tracking': tracking,
            'note': note,
          }),
        ).timeout(const Duration(seconds: 3));

        if (response.statusCode == 200 || response.statusCode == 201) {
          isBackendConnected = true;
          activeConnectedUrl = cleanBase;
          return true;
        }
      } catch (e) {
        // Try next candidate URL
      }
    }
    return false;
  }

  /// Complete auction on Django backend
  static Future<bool> completeAuction(String auctionId, {String? auctionTitle}) async {
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    for (var url in candidateUrls) {
      try {
        final cleanBase = url.replaceAll(RegExp(r'/+$'), '');
        final response = await http.post(
          Uri.parse('$cleanBase/complete-auction/'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'auction_id': auctionId,
            'auction_title': auctionTitle ?? '',
          }),
        ).timeout(const Duration(seconds: 3));

        if (response.statusCode == 200 || response.statusCode == 201) {
          isBackendConnected = true;
          activeConnectedUrl = cleanBase;
          return true;
        }
      } catch (e) {
        // Try next candidate URL
      }
    }
    return false;
  }

  /// Submit star rating and review on Django backend
  static Future<bool> submitRating({
    required String reviewerEmail,
    required String reviewee,
    required String auctionTitle,
    required int score,
    required String comment,
  }) async {
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    for (var url in candidateUrls) {
      try {
        final cleanBase = url.replaceAll(RegExp(r'/+$'), '');
        final response = await http.post(
          Uri.parse('$cleanBase/submit-rating/'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'reviewer_email': reviewerEmail,
            'reviewee': reviewee,
            'auction_title': auctionTitle,
            'score': score,
            'comment': comment,
          }),
        ).timeout(const Duration(seconds: 3));

        if (response.statusCode == 200 || response.statusCode == 201) {
          isBackendConnected = true;
          activeConnectedUrl = cleanBase;
          return true;
        }
      } catch (e) {
        // Try next candidate URL
      }
    }
    return false;
  }

  /// Open dispute on Django backend database & update status to DISPUTE_OPEN
  static Future<bool> openDisputeOnBackend({
    required String auctionId,
    String? auctionTitle,
    required String reason,
    required String email,
    String? userName,
  }) async {
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    for (final base in candidateUrls) {
      try {
        final response = await http.post(
          Uri.parse('$base/open-dispute/'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'auction_id': auctionId,
            'auction_title': auctionTitle ?? '',
            'reason': reason,
            'email': email,
            'user_name': userName ?? '',
          }),
        ).timeout(const Duration(seconds: 4));

        if (response.statusCode == 200 || response.statusCode == 201) {
          activeConnectedUrl = base;
          return true;
        }
      } catch (_) {}
    }
    return false;
  }

  /// Fetch dispute messages from Django backend
  static Future<List<Map<String, dynamic>>> fetchDisputeMessagesFromBackend(String auctionId, {String? auctionTitle}) async {
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    for (final base in candidateUrls) {
      try {
        final queryParam = auctionTitle != null && auctionTitle.isNotEmpty
            ? 'auction_id=$auctionId&auction_title=${Uri.encodeComponent(auctionTitle)}'
            : 'auction_id=$auctionId';

        final response = await http.get(
          Uri.parse('$base/dispute-messages/?$queryParam'),
        ).timeout(const Duration(seconds: 3));

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          if (data['status'] == 'success' && data['messages'] is List) {
            final List<dynamic> list = data['messages'];
            return list.map((m) => Map<String, dynamic>.from(m as Map)).toList();
          }
        }
      } catch (_) {}
    }
    return [];
  }

  /// Post a dispute message to Django backend
  static Future<bool> postDisputeMessageToBackend({
    required String auctionId,
    String? auctionTitle,
    required String text,
    required String senderName,
    required String senderEmail,
    bool isAdmin = false,
    bool isOfficialDecision = false,
  }) async {
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    for (final base in candidateUrls) {
      try {
        final response = await http.post(
          Uri.parse('$base/dispute-messages/'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'auction_id': auctionId,
            'auction_title': auctionTitle ?? '',
            'text': text,
            'sender_name': senderName,
            'sender_email': senderEmail,
            'is_admin': isAdmin,
            'is_official_decision': isOfficialDecision,
          }),
        ).timeout(const Duration(seconds: 4));

        if (response.statusCode == 200 || response.statusCode == 201) {
          activeConnectedUrl = base;
          return true;
        }
      } catch (_) {}
    }
    return false;
  }

  /// Helper to convert Django REST API Json DTO into AuctionModel
  static AuctionModel _parseAuctionFromJson(Map<String, dynamic> json) {
    List<BidModel> bidsList = [];
    if (json['bids'] != null) {
      final List<dynamic> bidsJson = json['bids'];
      bidsList = bidsJson.map((b) {
        final rawAmount = b['amount'];
        double parsedAmount = 0.0;
        if (rawAmount is num) {
          parsedAmount = rawAmount.toDouble();
        } else if (rawAmount is String) {
          parsedAmount = double.tryParse(rawAmount) ?? 0.0;
        }

        return BidModel(
          id: b['id']?.toString() ?? 'bid-0',
          seller: b['seller_name']?.toString() ?? b['seller']?.toString() ?? 'Satıcı',
          sellerId: b['seller_id']?.toString() ?? b['sellerId']?.toString(),
          sellerEmail: b['seller_email']?.toString() ?? b['sellerEmail']?.toString(),
          sellerPhone: b['seller_phone']?.toString() ?? b['sellerPhone']?.toString(),
          sellerCity: b['seller_city']?.toString() ?? b['sellerCity']?.toString(),
          sellerDistrict: b['seller_district']?.toString() ?? b['sellerDistrict']?.toString(),
          sellerRatingAvg: (b['seller_rating_avg'] as num?)?.toDouble() ?? (b['sellerRatingAvg'] as num?)?.toDouble(),
          sellerRatingCount: (b['seller_rating_count'] as num?)?.toInt() ?? (b['sellerRatingCount'] as num?)?.toInt(),
          amount: parsedAmount,
          note: b['note']?.toString() ?? '',
          time: b['created_at'] != null ? b['created_at'].toString().substring(0, 10) : 'Yeni',
          photoUrl: b['photo_url']?.toString() ?? b['photoUrl']?.toString(),
          partCondition: b['part_condition']?.toString() ?? b['partCondition']?.toString() ?? 'IKINCI_EL',
          partBrand: b['part_brand']?.toString() ?? b['partBrand']?.toString(),
          warranty: b['warranty']?.toString(),
          deliveryTime: b['delivery_time']?.toString() ?? b['deliveryTime']?.toString(),
        );
      }).toList();
    }

    final String brandName = json['brand']?.toString() ?? '';
    final String rawImg = json['image_url']?.toString() ?? '';
    final String carImg = rawImg.trim().isNotEmpty
        ? rawImg
        : BrandImageArchive.getCarImageForBrand(brandName);
    final String partImg = json['part_image_url'] ?? 'https://images.unsplash.com/photo-1600792880447-9f7959074092?auto=format&fit=crop&w=600&q=80';

    final rawYear = json['model_year'];
    int parsedYear = 2020;
    if (rawYear is num) {
      parsedYear = rawYear.toInt();
    } else if (rawYear is String) {
      parsedYear = int.tryParse(rawYear) ?? 2020;
    }

    return AuctionModel(
      id: json['id']?.toString() ?? 'auc-0',
      title: json['title']?.toString() ?? 'İhale',
      brand: json['brand']?.toString() ?? 'Marka',
      modelName: json['model_name']?.toString() ?? 'Model',
      year: parsedYear,
      category: json['category']?.toString() ?? 'Kaporta',
      city: json['city']?.toString() ?? 'İstanbul',
      district: json['district']?.toString() ?? 'Kadıköy',
      owner: json['owner_name']?.toString().isNotEmpty == true
          ? json['owner_name'].toString()
          : (json['owner_email']?.toString() ?? 'Alıcı'),
      ownerId: json['owner_email']?.toString() ?? json['owner_id']?.toString() ?? json['owner']?.toString() ?? 'usr-${json['id']}',
      status: json['status']?.toString() ?? 'ACTIVE',
      winnerBidId: json['winner_bid']?.toString() ?? json['winner_bid_id']?.toString() ?? json['winnerBidId']?.toString(),
      paymentProofFileName: json['payment_proof_file_name']?.toString() ?? json['paymentProofFileName']?.toString(),
      paymentProofUrl: json['payment_proof_url']?.toString() ?? json['paymentProofUrl']?.toString(),
      paymentRejectionReason: json['payment_rejection_reason']?.toString() ?? json['paymentRejectionReason']?.toString(),
      shippingCompany: json['shipping_company']?.toString() ?? json['shippingCompany']?.toString(),
      trackingNumber: json['tracking_number']?.toString() ?? json['trackingNumber']?.toString(),
      shippingNote: json['shipping_note']?.toString() ?? json['shippingNote']?.toString(),
      buyerRatingScore: (json['buyer_rating_score'] as num?)?.toInt() ?? (json['buyerRatingScore'] as num?)?.toInt(),
      buyerRatingComment: json['buyer_rating_comment']?.toString() ?? json['buyerRatingComment']?.toString(),
      sellerRatingScore: (json['seller_rating_score'] as num?)?.toInt() ?? (json['sellerRatingScore'] as num?)?.toInt(),
      sellerRatingComment: json['seller_rating_comment']?.toString() ?? json['sellerRatingComment']?.toString(),
      deliveryAddress: json['delivery_address']?.toString() ?? json['deliveryAddress']?.toString(),
      image: carImg,
      partImage: partImg,
      description: json['description']?.toString() ?? '',
      expiresAt: json['expires_at'] != null ? DateTime.parse(json['expires_at'].toString()) : DateTime.now().add(const Duration(days: 2)),
      bids: bidsList,
      disputeReason: json['dispute_reason']?.toString(),
    );
  }

  /// Fetch live notifications (including broadcast notifications from admin)
  static Future<List<Map<String, dynamic>>> fetchNotifications() async {
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    final currentEmail = UserProfileService.currentEmail.trim().toLowerCase();
    final currentUsername = UserProfileService.currentUserName.replaceAll('(Siz)', '').trim().toLowerCase();
    final queryStr = currentEmail.isNotEmpty
        ? '?email=$currentEmail'
        : (currentUsername.isNotEmpty ? '?username=$currentUsername' : '');

    for (var targetUrl in candidateUrls) {
      try {
        final response = await http.get(Uri.parse('$targetUrl/notifications/$queryStr')).timeout(
          const Duration(seconds: 3),
        );

        if (response.statusCode == 200) {
          final List<dynamic> data = json.decode(response.body);

          if (data.isEmpty) {
            break;
          }

          final remoteList = data.map((item) {
            String timeStr = 'Yeni';
            if (item['created_at'] != null) {
              final raw = item['created_at'].toString();
              timeStr = raw.contains('T') ? raw.replaceFirst('T', ' ').substring(0, 16) : raw.substring(0, 10);
            }
            final isBroad = item['type'] == 'BROADCAST';
            final rec = item['recipient_email'] ?? item['recipient_username'] ?? item['recipient']?.toString();

            return {
              'id': item['id']?.toString() ?? 'notif-${DateTime.now().millisecondsSinceEpoch}',
              'title': item['title']?.toString() ?? 'Bildirim',
              'body': item['body']?.toString() ?? item['message']?.toString() ?? '',
              'recipient': rec?.toString().toLowerCase().trim(),
              'time': timeStr,
              'isUnread': !(item['is_read'] ?? false),
              'isBroadcast': isBroad,
            };
          }).toList();

          for (var r in remoteList) {
            final key = '${r['title']}_${r['body']}';
            if (!NotificationService.userNotifications.any((n) => n['id']?.toString() == r['id']?.toString() || '${n['title']}_${n['body']}' == key)) {
              NotificationService.userNotifications.insert(0, r);
            }
          }
          await NotificationService.saveNotifications();
          NotificationService.updateUnreadCount();
          break;
        }
      } catch (e) {
        // Try next candidate URL
      }
    }

    NotificationService.updateUnreadCount();
    return NotificationService.getNotificationsForUser(UserProfileService.currentUserName);
  }

  /// Fetch dynamic system logo & settings from Django backend
  static Future<void> fetchSystemSettings() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/system-settings/')).timeout(
        const Duration(seconds: 3),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        if (data.isNotEmpty) {
          final settings = data.first;
          final baseHost = activeConnectedUrl.replaceAll('/api', '');
          if (settings['logo'] != null && settings['logo'].toString().isNotEmpty) {
            final logoPath = settings['logo'].toString();
            if (logoPath.startsWith('http')) {
              customLogoUrl = logoPath;
            } else if (logoPath.startsWith('/')) {
              customLogoUrl = '$baseHost$logoPath';
            } else {
              customLogoUrl = '$baseHost/media/$logoPath';
            }
          } else if (settings['logo_url'] != null && settings['logo_url'].toString().isNotEmpty) {
            customLogoUrl = settings['logo_url'].toString();
          }

          if (customLogoUrl != null && customLogoUrl!.isNotEmpty) {
            http.get(Uri.parse(customLogoUrl!)).then((imgRes) {
              if (imgRes.statusCode == 200 && imgRes.bodyBytes.isNotEmpty) {
                LocalStorageService.saveBackendLogoBytes(imgRes.bodyBytes);
              }
            }).catchError((_) {});
          }

          if (settings['escrow_mode_enabled'] != null) {
            PaymentConfig.isEscrowModeEnabled = settings['escrow_mode_enabled'] == true;
          }
          if (settings['credit_card_gateway_active'] != null) {
            PaymentConfig.isCreditCardEnabled = settings['credit_card_gateway_active'] == true;
          }
          if (settings['platform_commission_percent'] != null) {
            PaymentConfig.platformCommissionPercent = (settings['platform_commission_percent'] as num).toDouble();
          }
          if (settings['platform_iban'] != null && settings['platform_iban'].toString().isNotEmpty) {
            PaymentConfig.platformIban = settings['platform_iban'].toString();
          }
        }
      }
    } catch (e) {
      // Keep fallback
    }
  }

  /// Register new user on Django Backend REST API
  static Future<void> registerUserOnBackend({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
    ];

    for (var url in candidateUrls) {
      try {
        final uri = Uri.parse(url.endsWith('/register/') ? url : '$url/register/');
        final response = await http.post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'name': name,
            'email': email,
            'phone': phone,
            'password': password,
            'company': UserProfileService.currentCompany,
            'city': UserProfileService.currentCity,
            'district': UserProfileService.currentDistrict,
          }),
        ).timeout(const Duration(seconds: 3));

        if (response.statusCode == 200 || response.statusCode == 201) {
          isBackendConnected = true;
          activeConnectedUrl = url;
          break;
        }
      } catch (e) {
        // Try next candidate URL
      }
    }
  }

  /// Fetch & sync full profile and bank IBAN from Django Backend REST API
  static Future<void> fetchUserProfileFromBackend(String email) async {
    if (email.trim().isEmpty) return;
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    for (var url in candidateUrls) {
      try {
        final cleanBase = url.replaceAll('/register/', '').replaceAll('/sync-profile/', '').replaceAll(RegExp(r'/+$'), '');
        final uri = Uri.parse('$cleanBase/sync-profile/?email=${Uri.encodeComponent(email.toLowerCase().trim())}');
        final response = await http.get(uri).timeout(const Duration(seconds: 3));

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          if (data['status'] == 'success') {
            isBackendConnected = true;
            activeConnectedUrl = cleanBase;

            final key = email.toLowerCase().trim();
            if (data['first_name'] != null && data['first_name'].toString().isNotEmpty) {
              UserProfileService.userNameStore[key] = data['first_name'].toString();
            }
            if (data['phone_number'] != null && data['phone_number'].toString().isNotEmpty) {
              UserProfileService.userPhoneStore[key] = data['phone_number'].toString();
            }
            if (data['company_name'] != null && data['company_name'].toString().isNotEmpty) {
              UserProfileService.userCompanyStore[key] = data['company_name'].toString();
            }
            if (data['city'] != null && data['city'].toString().isNotEmpty) {
              UserProfileService.userCityStore[key] = data['city'].toString();
            }
            if (data['district'] != null && data['district'].toString().isNotEmpty) {
              UserProfileService.userDistrictStore[key] = data['district'].toString();
            }
            if (data['bank_name'] != null && data['bank_name'].toString().isNotEmpty) {
              UserProfileService.userBankNameStore[key] = data['bank_name'].toString();
            }
            if (data['iban'] != null && data['iban'].toString().isNotEmpty) {
              UserProfileService.userIbanStore[key] = data['iban'].toString();
            }
            if (data['account_holder'] != null && data['account_holder'].toString().isNotEmpty) {
              UserProfileService.userAccountHolderStore[key] = data['account_holder'].toString();
            }

            await LocalStorageService.saveProfile();
            break;
          }
        }
      } catch (e) {
        // Try next candidate URL
      }
    }
  }

  /// Sync updated profile / bank IBAN info to Django Backend REST API
  static Future<void> updateUserProfileOnBackend({
    String? bankName,
    String? iban,
    String? accountHolder,
    String? name,
    String? phone,
    String? company,
    String? city,
    String? district,
  }) async {
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    final payload = {
      'email': UserProfileService.currentEmail,
      'name': name ?? UserProfileService.currentUserName,
      'phone': phone ?? UserProfileService.currentPhone,
      'company': company ?? UserProfileService.currentCompany,
      'city': city ?? UserProfileService.currentCity,
      'district': district ?? UserProfileService.currentDistrict,
      'bank_name': bankName ?? UserProfileService.userBankName,
      'iban': iban ?? UserProfileService.userIban,
      'account_holder': accountHolder ?? UserProfileService.userAccountHolder,
    };

    for (var url in candidateUrls) {
      try {
        final cleanBase = url.replaceAll('/register/', '').replaceAll('/sync-profile/', '').replaceAll(RegExp(r'/+$'), '');
        final uri = Uri.parse('$cleanBase/sync-profile/');
        final res = await http.post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: json.encode(payload),
        ).timeout(const Duration(seconds: 3));

        if (res.statusCode == 200 || res.statusCode == 201) {
          isBackendConnected = true;
          activeConnectedUrl = cleanBase;
          break;
        }
      } catch (e) {
        // Try next candidate URL
      }
    }
  }

  /// Fetch Silicon Valley executive platform analytics from Django backend
  static Future<Map<String, dynamic>> fetchAdminAnalytics() async {
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    for (var url in candidateUrls) {
      try {
        final cleanBase = url.replaceAll(RegExp(r'/+$'), '');
        final uri = Uri.parse('$cleanBase/admin/analytics/');
        final res = await http.get(uri).timeout(const Duration(seconds: 3));

        if (res.statusCode == 200) {
          final data = json.decode(res.body);
          if (data is Map<String, dynamic>) {
            return data;
          }
        }
      } catch (_) {}
    }

    return {};
  }

  /// Send platform broadcast announcement to all or targeted mobile users
  static Future<bool> sendBroadcastNotification({
    required String title,
    required String message,
    String target = 'ALL',
  }) async {
    // 1. Immediately create local notification with broadcast flag
    await NotificationService.addNotification(
      title: title,
      body: message,
      isBroadcast: true,
    );

    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    for (var url in candidateUrls) {
      try {
        final cleanBase = url.replaceAll(RegExp(r'/+$'), '');
        final uri = Uri.parse('$cleanBase/broadcasts/');
        final res = await http.post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'title': title,
            'message': message,
            'target': target,
            'is_sent': true,
          }),
        ).timeout(const Duration(seconds: 3));

        if (res.statusCode == 200 || res.statusCode == 201) {
          return true;
        }
      } catch (_) {}
    }

    return true;
  }

  /// Resolve a dispute from admin panel / dispute chat (Karara Bağla)
  static Future<bool> resolveDispute({
    required String auctionId,
    required String decision, // 'BUYER_FAVOR' | 'SELLER_FAVOR' | 'CANCEL_RESET'
    String? adminNote,
    String? adminName,
    String? adminEmail,
  }) async {
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    final payload = {
      'auction_id': auctionId,
      'decision': decision,
      'admin_note': adminNote ?? '',
      'admin_name': adminName ?? UserProfileService.currentUserName,
      'admin_email': adminEmail ?? UserProfileService.currentEmail,
    };

    for (var url in candidateUrls) {
      try {
        final cleanBase = url.replaceAll(RegExp(r'/+$'), '');
        final uri = Uri.parse('$cleanBase/resolve-dispute/');
        final res = await http.post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: json.encode(payload),
        ).timeout(const Duration(seconds: 3));

        if (res.statusCode == 200 || res.statusCode == 201) {
          isBackendConnected = true;
          activeConnectedUrl = cleanBase;
          return true;
        }
      } catch (_) {}
    }
    return false;
  }

  /// Manage user admin permissions from Flutter (MAKE_ADMIN, MAKE_STAFF, REMOVE_ADMIN)
  static Future<bool> manageUserRole({
    dynamic userId,
    String? email,
    String? username,
    required String action, // 'MAKE_ADMIN' | 'MAKE_STAFF' | 'REMOVE_ADMIN'
  }) async {
    final candidateUrls = [
      activeConnectedUrl,
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://10.0.2.2:8000/api',
      'http://192.168.1.109:8000/api',
    ];

    final payload = {
      if (userId != null) 'user_id': userId,
      if (email != null) 'email': email,
      if (username != null) 'username': username,
      'action': action,
    };

    for (var url in candidateUrls) {
      try {
        final cleanBase = url.replaceAll(RegExp(r'/+$'), '');
        final uri = Uri.parse('$cleanBase/manage-user-role/');
        final res = await http.post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: json.encode(payload),
        ).timeout(const Duration(seconds: 3));

        if (res.statusCode == 200 || res.statusCode == 201) {
          isBackendConnected = true;
          activeConnectedUrl = cleanBase;
          return true;
        }
      } catch (_) {}
    }
    return false;
  }
}


