import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/auction_model.dart';
import '../models/bid_model.dart';
import '../repositories/mock_auction_repository.dart';
import 'notification_service.dart';
import 'user_profile_service.dart';

class LocalStorageService {
  static File? _profileFile;
  static File? _auctionsFile;
  static File? _localBackendLogoFile;

  static File? get localBackendLogoFile => (_localBackendLogoFile != null && _localBackendLogoFile!.existsSync()) ? _localBackendLogoFile : null;

  static Future<void> init() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      _profileFile = File('${dir.path}/ypd_user_profile.json');
      _auctionsFile = File('${dir.path}/ypd_user_auctions.json');
      _localBackendLogoFile = File('${dir.path}/ypd_backend_logo.png');

      await loadProfile();
      await loadUserAuctions();
      await NotificationService.init();
    } catch (e) {
      // Memory fallback if storage unaccessible
    }
  }

  static Future<void> saveBackendLogoBytes(List<int> bytes) async {
    if (_localBackendLogoFile == null) return;
    try {
      await _localBackendLogoFile!.writeAsBytes(bytes);
    } catch (_) {}
  }

  static String savedRememberedEmail = '';
  static String savedRememberedPassword = '';
  static bool savedRememberMeChoice = true;

  static Future<void> saveLoginCredentials(String email, String password, bool remember) async {
    savedRememberedEmail = remember ? email : '';
    savedRememberedPassword = remember ? password : '';
    savedRememberMeChoice = remember;
    await saveProfile();
  }

  static Future<void> saveProfile() async {
    if (_profileFile == null) return;
    try {
      final data = {
        'currentUserName': UserProfileService.currentUserName,
        'currentEmail': UserProfileService.currentEmail,
        'currentPhone': UserProfileService.currentPhone,
        'currentCompany': UserProfileService.currentCompany,
        'currentCity': UserProfileService.currentCity,
        'currentDistrict': UserProfileService.currentDistrict,
        'isLoggedIn': UserProfileService.isLoggedIn,
        'isEmailVerified': UserProfileService.isEmailVerified,
        'ratingAvg': UserProfileService.ratingAvg,
        'ratingCount': UserProfileService.ratingCount,
        'completedTransactionsCount': UserProfileService.completedTransactionsCount,
        'currentAvatarUrl': UserProfileService.currentAvatarUrl,
        'currentLocalAvatarPath': UserProfileService.currentLocalAvatarPath,
        'interestedBrands': UserProfileService.interestedBrands,
        'userBrandsStore': UserProfileService.userBrandsStore,
        'deliveryAddress': UserProfileService.deliveryAddress,
        'invoiceType': UserProfileService.invoiceType,
        'companyTitle': UserProfileService.companyTitle,
        'taxOffice': UserProfileService.taxOffice,
        'taxNumber': UserProfileService.taxNumber,
        'userBankName': UserProfileService.userBankName,
        'userIban': UserProfileService.userIban,
        'userAccountHolder': UserProfileService.userAccountHolder,
        'userNameStore': UserProfileService.userNameStore,
        'userPhoneStore': UserProfileService.userPhoneStore,
        'userCompanyStore': UserProfileService.userCompanyStore,
        'userCityStore': UserProfileService.userCityStore,
        'userDistrictStore': UserProfileService.userDistrictStore,
        'userDeliveryAddressStore': UserProfileService.userDeliveryAddressStore,
        'userInvoiceTypeStore': UserProfileService.userInvoiceTypeStore,
        'userCompanyTitleStore': UserProfileService.userCompanyTitleStore,
        'userTaxOfficeStore': UserProfileService.userTaxOfficeStore,
        'userTaxNumberStore': UserProfileService.userTaxNumberStore,
        'userIbanStore': UserProfileService.userIbanStore,
        'userBankNameStore': UserProfileService.userBankNameStore,
        'userAccountHolderStore': UserProfileService.userAccountHolderStore,
        'userRatingAvgStore': UserProfileService.userRatingAvgStore,
        'userRatingCountStore': UserProfileService.userRatingCountStore,
        'userTransactionsStore': UserProfileService.userTransactionsStore,
        'userReviewsListStore': UserProfileService.userReviewsListStore,
        'userEmailVerifiedStore': UserProfileService.userEmailVerifiedStore,
        'registeredUsers': UserProfileService.registeredUsers,
        'pushNotificationEnabled': UserProfileService.pushNotificationEnabled,
        'emailNotificationEnabled': UserProfileService.emailNotificationEnabled,
        'savedRememberedEmail': savedRememberedEmail,
        'savedRememberedPassword': savedRememberedPassword,
        'savedRememberMeChoice': savedRememberMeChoice,
      };
      await _profileFile!.writeAsString(json.encode(data));
    } catch (e) {
      // Ignore
    }
  }

  static Future<void> loadProfile() async {
    if (_profileFile == null) return;
    if (!await _profileFile!.exists()) {
      await saveProfile();
      return;
    }
    try {
      final content = await _profileFile!.readAsString();
      if (content.trim().isEmpty) return;
      final Map<String, dynamic> data = json.decode(content);

      if (data['userBrandsStore'] != null) {
        final Map<String, dynamic> storeMap = data['userBrandsStore'];
        storeMap.forEach((key, value) {
          if (value is List) {
            UserProfileService.userBrandsStore[key.toLowerCase().trim()] = value.map((e) => e.toString()).toList();
          }
        });
      }

      void loadStringMap(String keyName, Map<String, String> targetMap) {
        if (data[keyName] != null && data[keyName] is Map) {
          final Map<String, dynamic> storeMap = data[keyName];
          storeMap.forEach((k, v) => targetMap[k.toLowerCase().trim()] = v.toString());
        }
      }

      loadStringMap('userNameStore', UserProfileService.userNameStore);
      loadStringMap('userPhoneStore', UserProfileService.userPhoneStore);
      loadStringMap('userCompanyStore', UserProfileService.userCompanyStore);
      loadStringMap('userCityStore', UserProfileService.userCityStore);
      loadStringMap('userDistrictStore', UserProfileService.userDistrictStore);
      loadStringMap('userDeliveryAddressStore', UserProfileService.userDeliveryAddressStore);
      loadStringMap('userInvoiceTypeStore', UserProfileService.userInvoiceTypeStore);
      loadStringMap('userCompanyTitleStore', UserProfileService.userCompanyTitleStore);
      loadStringMap('userTaxOfficeStore', UserProfileService.userTaxOfficeStore);
      loadStringMap('userTaxNumberStore', UserProfileService.userTaxNumberStore);
      loadStringMap('userIbanStore', UserProfileService.userIbanStore);
      loadStringMap('userBankNameStore', UserProfileService.userBankNameStore);
      loadStringMap('userAccountHolderStore', UserProfileService.userAccountHolderStore);

      if (data['userRatingAvgStore'] != null && data['userRatingAvgStore'] is Map) {
        final Map<String, dynamic> storeMap = data['userRatingAvgStore'];
        storeMap.forEach((key, value) {
          UserProfileService.userRatingAvgStore[key.toLowerCase().trim()] = (value as num).toDouble();
        });
      }
      if (data['userRatingCountStore'] != null && data['userRatingCountStore'] is Map) {
        final Map<String, dynamic> storeMap = data['userRatingCountStore'];
        storeMap.forEach((key, value) {
          UserProfileService.userRatingCountStore[key.toLowerCase().trim()] = (value as num).toInt();
        });
      }
      if (data['userTransactionsStore'] != null && data['userTransactionsStore'] is Map) {
        final Map<String, dynamic> storeMap = data['userTransactionsStore'];
        storeMap.forEach((key, value) {
          UserProfileService.userTransactionsStore[key.toLowerCase().trim()] = (value as num).toInt();
        });
      }
      if (data['userReviewsListStore'] != null && data['userReviewsListStore'] is Map) {
        final Map<String, dynamic> storeMap = data['userReviewsListStore'];
        storeMap.forEach((key, value) {
          if (value is List) {
            final List<Map<String, dynamic>> list = [];
            for (var item in value) {
              if (item is Map) {
                final Map<String, dynamic> m = {};
                item.forEach((k, v) => m[k.toString()] = v);
                list.add(m);
              }
            }
            UserProfileService.userReviewsListStore[key.toLowerCase().trim()] = list;
          }
        });
      }

      if (data['userEmailVerifiedStore'] != null) {
        final Map<String, dynamic> storeMap = data['userEmailVerifiedStore'];
        storeMap.forEach((key, value) {
          UserProfileService.userEmailVerifiedStore[key.toLowerCase().trim()] = value == true;
        });
      }
      if (data['registeredUsers'] != null) {
        final Map<String, dynamic> regMap = data['registeredUsers'];
        regMap.forEach((key, val) {
          if (val is Map) {
            final Map<String, String> userMap = {};
            val.forEach((k, v) => userMap[k.toString()] = v.toString());
            UserProfileService.registeredUsers[key.toLowerCase().trim()] = userMap;
          }
        });
      }

      UserProfileService.setUser(
        name: (data['currentUserName'] != null && data['currentUserName'].toString().isNotEmpty) ? data['currentUserName'] : 'Ahmet Yılmaz',
        email: (data['currentEmail'] != null && data['currentEmail'].toString().isNotEmpty) ? data['currentEmail'] : 'ahmet@ornek.com',
        phone: (data['currentPhone'] != null && data['currentPhone'].toString().isNotEmpty) ? data['currentPhone'] : '+90 (535) 123 45 67',
        company: (data['currentCompany'] != null && data['currentCompany'].toString().isNotEmpty) ? data['currentCompany'] : 'Yılmaz Oto Yedek Parça',
        city: data['currentCity'] ?? 'İstanbul',
        district: data['currentDistrict'] ?? 'Kadıköy',
        isVerified: data['isEmailVerified'] ?? true,
        rating: (data['ratingAvg'] as num?)?.toDouble() ?? 4.9,
        reviews: (data['ratingCount'] as num?)?.toInt() ?? 48,
        transactions: (data['completedTransactionsCount'] as num?)?.toInt() ?? 32,
        saveToDisk: false,
      );

      UserProfileService.isLoggedIn = data['isLoggedIn'] ?? true;

      if (data['savedRememberedEmail'] != null) {
        savedRememberedEmail = data['savedRememberedEmail'].toString();
      }
      if (data['savedRememberedPassword'] != null) {
        savedRememberedPassword = data['savedRememberedPassword'].toString();
      }
      if (data['savedRememberMeChoice'] != null) {
        savedRememberMeChoice = data['savedRememberMeChoice'] == true;
      }

      if (data['currentAvatarUrl'] != null) {
        UserProfileService.currentAvatarUrl = data['currentAvatarUrl'];
      }
      if (data['currentLocalAvatarPath'] != null) {
        UserProfileService.currentLocalAvatarPath = data['currentLocalAvatarPath'];
      }
      if (data['interestedBrands'] != null) {
        final List<dynamic> bList = data['interestedBrands'];
        UserProfileService.interestedBrands = bList.map((e) => e.toString()).toList();
      }

      UserProfileService.deliveryAddress = data['deliveryAddress'] ?? 'Kadıköy Sanayi Sitesi A Blok No: 14, Kadıköy / İstanbul';
      UserProfileService.invoiceType = data['invoiceType'] ?? 'Bireysel';
      UserProfileService.companyTitle = data['companyTitle'] ?? 'Yılmaz Oto Yedek Parça San. Tic. Ltd. Şti.';
      UserProfileService.taxOffice = data['taxOffice'] ?? 'Kadıköy V.D.';
      UserProfileService.taxNumber = data['taxNumber'] ?? '9876543210';
      UserProfileService.userBankName = data['userBankName'] ?? '';
      UserProfileService.userIban = data['userIban'] ?? '';
      UserProfileService.userAccountHolder = data['userAccountHolder'] ?? '';
      UserProfileService.pushNotificationEnabled = data['pushNotificationEnabled'] ?? true;
      UserProfileService.emailNotificationEnabled = data['emailNotificationEnabled'] ?? true;
    } catch (e) {
      // Ignore
    }
  }

  static Future<void> saveUserAuctions() async {
    if (_auctionsFile == null) return;
    try {
      final aucList = MockAuctionRepository.userCreatedAuctions.map((a) {
        return {
          'id': a.id,
          'title': a.title,
          'brand': a.brand,
          'model_name': a.modelName,
          'year': a.year,
          'category': a.category,
          'city': a.city,
          'district': a.district,
          'owner': a.owner,
          'ownerId': a.ownerId,
          'status': a.status,
          'winnerBidId': a.winnerBidId,
          'image': a.image,
          'partImage': a.partImage,
          'description': a.description,
          'shippingCompany': a.shippingCompany,
          'trackingNumber': a.trackingNumber,
          'shippingNote': a.shippingNote,
          'paymentRejectionReason': a.paymentRejectionReason,
          'paymentProofUrl': a.paymentProofUrl,
          'paymentProofFileName': a.paymentProofFileName,
          'paymentProofUploadedAt': a.paymentProofUploadedAt?.toIso8601String(),
          'buyerRatingScore': a.buyerRatingScore,
          'buyerRatingComment': a.buyerRatingComment,
          'sellerRatingScore': a.sellerRatingScore,
          'sellerRatingComment': a.sellerRatingComment,
          'deliveryAddress': a.deliveryAddress,
          'expiresAt': a.expiresAt.toIso8601String(),
          'bids': a.bids.map((b) => {
            'id': b.id,
            'seller': b.seller.replaceAll('(Siz)', '').trim(),
            'sellerId': b.sellerId,
            'sellerEmail': b.sellerEmail,
            'sellerPhone': b.sellerPhone,
            'sellerCity': b.sellerCity,
            'sellerDistrict': b.sellerDistrict,
            'sellerRatingAvg': b.sellerRatingAvg,
            'sellerRatingCount': b.sellerRatingCount,
            'amount': b.amount,
            'note': b.note,
            'time': b.time,
            'photoUrl': b.photoUrl,
            'partCondition': b.partCondition,
            'partBrand': b.partBrand,
            'warranty': b.warranty,
            'deliveryTime': b.deliveryTime,
          }).toList(),
        };
      }).toList();

      final bidsMap = <String, List<Map<String, dynamic>>>{};
      MockAuctionRepository.customBidsStore.forEach((aucId, bidsList) {
        bidsMap[aucId] = bidsList.map((b) => {
          'id': b.id,
          'seller': b.seller.replaceAll('(Siz)', '').trim(),
          'sellerId': b.sellerId,
          'sellerEmail': b.sellerEmail,
          'sellerPhone': b.sellerPhone,
          'sellerCity': b.sellerCity,
          'sellerDistrict': b.sellerDistrict,
          'sellerRatingAvg': b.sellerRatingAvg,
          'sellerRatingCount': b.sellerRatingCount,
          'amount': b.amount,
          'note': b.note,
          'time': b.time,
          'photoUrl': b.photoUrl,
          'partCondition': b.partCondition,
          'partBrand': b.partBrand,
          'warranty': b.warranty,
          'deliveryTime': b.deliveryTime,
        }).toList();
      });

      final payload = {
        'auctions': aucList,
        'bidsStore': bidsMap,
        'directMessagesStore': MockAuctionRepository.directMessagesStore,
        'disputeMessagesStore': MockAuctionRepository.disputeMessagesStore,
      };

      await _auctionsFile!.writeAsString(json.encode(payload));
    } catch (e) {
      // Ignore
    }
  }

  static Future<void> loadUserAuctions() async {
    if (_auctionsFile == null || !await _auctionsFile!.exists()) return;
    try {
      final content = await _auctionsFile!.readAsString();
      if (content.trim().isEmpty) return;
      final dynamic decoded = json.decode(content);

      List<dynamic> list = [];
      Map<String, dynamic> bidsStore = {};

      if (decoded is Map<String, dynamic>) {
        list = decoded['auctions'] ?? [];
        bidsStore = decoded['bidsStore'] ?? {};
      } else if (decoded is List) {
        list = decoded;
      }

      for (var item in list) {
        List<BidModel> loadedBids = [];
        if (item['bids'] != null && item['bids'] is List) {
          loadedBids = (item['bids'] as List).map((b) => BidModel(
            id: b['id']?.toString() ?? 'b-0',
            seller: (b['seller']?.toString() ?? 'Satıcı').replaceAll('(Siz)', '').trim(),
            sellerId: b['sellerId']?.toString() ?? b['seller_id']?.toString(),
            sellerEmail: b['sellerEmail']?.toString() ?? b['seller_email']?.toString(),
            sellerPhone: b['sellerPhone']?.toString() ?? b['seller_phone']?.toString(),
            sellerCity: b['sellerCity']?.toString() ?? b['seller_city']?.toString(),
            sellerDistrict: b['sellerDistrict']?.toString() ?? b['seller_district']?.toString(),
            sellerRatingAvg: (b['sellerRatingAvg'] as num?)?.toDouble() ?? (b['seller_rating_avg'] as num?)?.toDouble(),
            sellerRatingCount: (b['sellerRatingCount'] as num?)?.toInt() ?? (b['seller_rating_count'] as num?)?.toInt(),
            amount: (b['amount'] as num?)?.toDouble() ?? 0.0,
            note: b['note']?.toString() ?? '',
            time: b['time']?.toString() ?? 'Az önce',
            photoUrl: b['photoUrl']?.toString() ?? b['photo_url']?.toString(),
            partCondition: b['partCondition']?.toString() ?? b['part_condition']?.toString() ?? 'IKINCI_EL',
            partBrand: b['partBrand']?.toString() ?? b['part_brand']?.toString(),
            warranty: b['warranty']?.toString(),
            deliveryTime: b['deliveryTime']?.toString() ?? b['delivery_time']?.toString(),
          )).toList();
        }

        final auc = AuctionModel(
          id: item['id']?.toString() ?? 'auc-0',
          title: item['title']?.toString() ?? 'İhale',
          brand: item['brand']?.toString() ?? 'Marka',
          modelName: item['model_name']?.toString() ?? 'Model',
          year: (item['year'] as num?)?.toInt() ?? 2020,
          category: item['category']?.toString() ?? 'Kaporta',
          city: item['city']?.toString() ?? 'İstanbul',
          district: item['district']?.toString() ?? 'Kadıköy',
          owner: (item['owner']?.toString() ?? 'Ahmet Yılmaz').replaceAll('(Siz)', '').trim(),
          ownerId: item['ownerId']?.toString() ?? item['owner_email']?.toString() ?? item['owner']?.toString() ?? 'usr-1001',
          status: item['status']?.toString() ?? 'ACTIVE',
          winnerBidId: item['winnerBidId']?.toString() ?? item['winner_bid']?.toString() ?? item['winner_bid_id']?.toString(),
          image: item['image']?.toString() ?? '',
          partImage: item['partImage']?.toString() ?? '',
          description: item['description']?.toString() ?? '',
          shippingCompany: item['shippingCompany']?.toString(),
          trackingNumber: item['trackingNumber']?.toString(),
          shippingNote: item['shippingNote']?.toString(),
          paymentRejectionReason: item['paymentRejectionReason']?.toString(),
          paymentProofUrl: item['paymentProofUrl']?.toString(),
          paymentProofFileName: item['paymentProofFileName']?.toString(),
          paymentProofUploadedAt: item['paymentProofUploadedAt'] != null ? DateTime.tryParse(item['paymentProofUploadedAt'].toString()) : null,
          buyerRatingScore: (item['buyerRatingScore'] as num?)?.toInt(),
          buyerRatingComment: item['buyerRatingComment']?.toString(),
          sellerRatingScore: (item['sellerRatingScore'] as num?)?.toInt(),
          sellerRatingComment: item['sellerRatingComment']?.toString(),
          deliveryAddress: item['deliveryAddress']?.toString() ?? item['delivery_address']?.toString(),
          expiresAt: DateTime.tryParse(item['expiresAt']?.toString() ?? '') ?? DateTime.now().add(const Duration(days: 3)),
          bids: loadedBids,
        );

        if (!MockAuctionRepository.userCreatedAuctions.any((a) => a.id == auc.id)) {
          MockAuctionRepository.userCreatedAuctions.add(auc);
        }
        if (loadedBids.isNotEmpty) {
          MockAuctionRepository.customBidsStore[auc.id] = loadedBids;
        }
      }

      bidsStore.forEach((aucId, bidsJson) {
        if (bidsJson is List) {
          final List<BidModel> bList = bidsJson.map((b) => BidModel(
            id: b['id']?.toString() ?? 'b-0',
            seller: (b['seller']?.toString() ?? 'Satıcı').replaceAll('(Siz)', '').trim(),
            sellerId: b['sellerId']?.toString() ?? b['seller_id']?.toString(),
            sellerEmail: b['sellerEmail']?.toString() ?? b['seller_email']?.toString(),
            sellerPhone: b['sellerPhone']?.toString() ?? b['seller_phone']?.toString(),
            sellerCity: b['sellerCity']?.toString() ?? b['seller_city']?.toString(),
            sellerDistrict: b['sellerDistrict']?.toString() ?? b['seller_district']?.toString(),
            sellerRatingAvg: (b['sellerRatingAvg'] as num?)?.toDouble() ?? (b['seller_rating_avg'] as num?)?.toDouble(),
            sellerRatingCount: (b['sellerRatingCount'] as num?)?.toInt() ?? (b['seller_rating_count'] as num?)?.toInt(),
            amount: (b['amount'] as num?)?.toDouble() ?? 0.0,
            note: b['note']?.toString() ?? '',
            time: b['time']?.toString() ?? 'Az önce',
            photoUrl: b['photoUrl']?.toString() ?? b['photo_url']?.toString(),
            partCondition: b['partCondition']?.toString() ?? b['part_condition']?.toString() ?? 'IKINCI_EL',
            partBrand: b['partBrand']?.toString() ?? b['part_brand']?.toString(),
            warranty: b['warranty']?.toString(),
            deliveryTime: b['deliveryTime']?.toString() ?? b['delivery_time']?.toString(),
          )).toList();

          MockAuctionRepository.customBidsStore[aucId] = bList;
        }
      });

      if (decoded is Map<String, dynamic> && decoded['directMessagesStore'] != null) {
        final Map<String, dynamic> msgMap = decoded['directMessagesStore'];
        msgMap.forEach((aucId, msgList) {
          if (msgList is List) {
            MockAuctionRepository.directMessagesStore[aucId] = msgList.map((m) => Map<String, dynamic>.from(m)).toList();
          }
        });
      }

      if (decoded is Map<String, dynamic> && decoded['disputeMessagesStore'] != null) {
        final Map<String, dynamic> dispMap = decoded['disputeMessagesStore'];
        dispMap.forEach((aucId, msgList) {
          if (msgList is List) {
            MockAuctionRepository.disputeMessagesStore[aucId] = msgList
                .map((m) => Map<String, dynamic>.from(m))
                .where((m) => !(m['text']?.toString() ?? '').contains('uyuşmazlık kaydınız oluşturulmuştur. Tarafların açıklamaları, dekont ve kargo kayıtları incelenmektedir'))
                .toList();
          }
        });
      }
    } catch (e) {
      // Ignore
    }
  }
}
