import '../models/bid_model.dart';
import 'local_storage_service.dart';

class UserProfileService {
  static String currentUserId = 'usr-1001';
  static String _currentUserNameFallback = 'Ahmet Yılmaz';
  static String _currentEmailFallback = 'ahmet@ornek.com';
  static String _currentPhoneFallback = '+90 (535) 123 45 67';
  static String _currentCompanyFallback = 'Yılmaz Oto Yedek Parça';

  static String get currentUserName {
    final key = currentEmail.toLowerCase().trim();
    return userNameStore[key] ?? registeredUsers[key]?['name'] ?? _currentUserNameFallback;
  }

  static set currentUserName(String val) {
    _currentUserNameFallback = val;
    final key = currentEmail.toLowerCase().trim();
    userNameStore[key] = val;
    if (registeredUsers.containsKey(key)) {
      registeredUsers[key]!['name'] = val;
    }
  }

  static String get currentEmail => _currentEmailFallback;
  static set currentEmail(String val) {
    _currentEmailFallback = val.toLowerCase().trim();
  }

  static String get currentPhone {
    final key = currentEmail.toLowerCase().trim();
    return userPhoneStore[key] ?? registeredUsers[key]?['phone'] ?? _currentPhoneFallback;
  }

  static set currentPhone(String val) {
    _currentPhoneFallback = val;
    final key = currentEmail.toLowerCase().trim();
    userPhoneStore[key] = val;
    if (registeredUsers.containsKey(key)) {
      registeredUsers[key]!['phone'] = val;
    }
  }

  static String get currentCompany {
    final key = currentEmail.toLowerCase().trim();
    return userCompanyStore[key] ?? registeredUsers[key]?['company'] ?? _currentCompanyFallback;
  }

  static set currentCompany(String val) {
    _currentCompanyFallback = val;
    final key = currentEmail.toLowerCase().trim();
    userCompanyStore[key] = val;
    if (registeredUsers.containsKey(key)) {
      registeredUsers[key]!['company'] = val;
    }
  }

  static String _currentCityFallback = 'İstanbul';
  static String _currentDistrictFallback = 'Kadıköy';

  static String get currentCity {
    final key = currentEmail.toLowerCase().trim();
    final stored = userCityStore[key] ?? registeredUsers[key]?['city'];
    if (stored != null && stored.trim().isNotEmpty) return stored.trim();
    return _currentCityFallback;
  }

  static set currentCity(String val) {
    if (val.trim().isNotEmpty) _currentCityFallback = val.trim();
    final key = currentEmail.toLowerCase().trim();
    userCityStore[key] = val;
    if (registeredUsers.containsKey(key)) {
      registeredUsers[key]!['city'] = val;
    }
    LocalStorageService.saveProfile();
  }

  static String get currentDistrict {
    final key = currentEmail.toLowerCase().trim();
    final stored = userDistrictStore[key] ?? registeredUsers[key]?['district'];
    if (stored != null && stored.trim().isNotEmpty) return stored.trim();
    return _currentDistrictFallback;
  }

  static set currentDistrict(String val) {
    if (val.trim().isNotEmpty) _currentDistrictFallback = val.trim();
    final key = currentEmail.toLowerCase().trim();
    userDistrictStore[key] = val;
    if (registeredUsers.containsKey(key)) {
      registeredUsers[key]!['district'] = val;
    }
    LocalStorageService.saveProfile();
  }

  static bool isLoggedIn = true;
  static bool isAdmin = false;

  static final Map<String, bool> userEmailVerifiedStore = {
    'ahmet@ornek.com': true,
    'admin@yedekparcadeposu.com': true,
    'test6@gmail.com': false,
    'test7@gmail.com': false,
  };

  static bool get isEmailVerified {
    final key = currentEmail.toLowerCase().trim();
    return userEmailVerifiedStore[key] ?? false;
  }

  static set isEmailVerified(bool value) {
    final key = currentEmail.toLowerCase().trim();
    userEmailVerifiedStore[key] = value;
    if (registeredUsers.containsKey(key)) {
      registeredUsers[key]!['isVerified'] = value ? 'true' : 'false';
    }
    LocalStorageService.saveProfile();
  }

  static const List<String> explicitAdminEmails = [
    'admin@yedekparcadeposu.com',
    'destek@yedekparcadeposu.com',
    'finans@yedekparcadeposu.com',
    'admin@gmail.com',
    'admin@admin.com',
    'admin@yparca.com',
  ];

  static bool get currentIsAdmin {
    final cleanEmail = currentEmail.toLowerCase().trim();
    return isAdmin == true || explicitAdminEmails.contains(cleanEmail) || cleanEmail.startsWith('admin@');
  }

  static final Map<String, double> userRatingAvgStore = {
    'ahmet@ornek.com': 4.9,
    'test6@gmail.com': 5.0,
    'test7@gmail.com': 0.0,
    'admin@yedekparcadeposu.com': 5.0,
  };

  static final Map<String, int> userRatingCountStore = {
    'ahmet@ornek.com': 48,
    'test6@gmail.com': 1,
    'test7@gmail.com': 0,
    'admin@yedekparcadeposu.com': 12,
  };

  static final Map<String, int> userTransactionsStore = {
    'ahmet@ornek.com': 32,
    'test6@gmail.com': 1,
    'test7@gmail.com': 0,
    'admin@yedekparcadeposu.com': 15,
  };

  static final Map<String, List<Map<String, dynamic>>> userReviewsListStore = {
    'ahmet@ornek.com': [
      {'reviewer': 'Oto Tamir Ticaret', 'rating': 5.0, 'comment': 'Çok hızlı kargo ve dürüst satıcı. Parça birebir orijinal çıktı.', 'date': '12.08.2026'},
      {'reviewer': 'Sanayi Parça Deposu', 'rating': 4.8, 'comment': 'Ödeme hemen onaylandı, iletişim mükemmel.', 'date': '05.08.2026'},
    ],
    'test6@gmail.com': [
      {'reviewer': 'Ahmet Yılmaz', 'rating': 5.0, 'comment': 'Hızlı alışveriş, teşekkürler.', 'date': '20.08.2026'},
    ],
    'test7@gmail.com': [],
    'admin@yedekparcadeposu.com': [
      {'reviewer': 'Sistem Testi', 'rating': 5.0, 'comment': 'Platform yöneticisi doğrulandı.', 'date': '01.08.2026'},
    ],
  };

  static double get ratingAvg {
    final key = currentEmail.toLowerCase().trim();
    return userRatingAvgStore[key] ?? 0.0;
  }

  static set ratingAvg(double val) {
    final key = currentEmail.toLowerCase().trim();
    userRatingAvgStore[key] = val;
    LocalStorageService.saveProfile();
  }

  static int get ratingCount {
    final key = currentEmail.toLowerCase().trim();
    return userRatingCountStore[key] ?? 0;
  }

  static set ratingCount(int val) {
    final key = currentEmail.toLowerCase().trim();
    userRatingCountStore[key] = val;
    LocalStorageService.saveProfile();
  }

  static int get completedTransactionsCount {
    final key = currentEmail.toLowerCase().trim();
    return userTransactionsStore[key] ?? 0;
  }

  static set completedTransactionsCount(int val) {
    final key = currentEmail.toLowerCase().trim();
    userTransactionsStore[key] = val;
    LocalStorageService.saveProfile();
  }

  static List<Map<String, dynamic>> get currentReviewsList {
    final key = currentEmail.toLowerCase().trim();
    return userReviewsListStore[key] ?? [];
  }

  // PER-USER PROFILE FIELD MAP STORES (100% Isolated Per Email)
  static final Map<String, String> userNameStore = {
    'ahmet@ornek.com': 'Ahmet Yılmaz',
    'test6@gmail.com': 'Test 6 Kullanıcısı',
    'test7@gmail.com': 'Test 7 Kullanıcısı',
    'admin@yedekparcadeposu.com': 'Finans Admini',
  };

  static final Map<String, String> userPhoneStore = {
    'ahmet@ornek.com': '+90 (535) 123 45 67',
    'test6@gmail.com': '+90 (536) 123 45 67',
    'test7@gmail.com': '+90 (537) 123 45 67',
    'admin@yedekparcadeposu.com': '+90 (530) 000 00 00',
  };

  static final Map<String, String> userCompanyStore = {
    'ahmet@ornek.com': 'Yılmaz Oto Yedek Parça',
    'test6@gmail.com': 'Test6 Sanayi',
    'test7@gmail.com': 'Test7 Sanayi',
    'admin@yedekparcadeposu.com': 'YedekParçaDeposu A.Ş.',
  };

  static final Map<String, String> userCityStore = {
    'ahmet@ornek.com': 'İstanbul',
    'test6@gmail.com': 'Ankara',
    'test7@gmail.com': 'İzmir',
    'admin@yedekparcadeposu.com': 'İstanbul',
  };

  static final Map<String, String> userDistrictStore = {
    'ahmet@ornek.com': 'Kadıköy',
    'test6@gmail.com': 'Çankaya',
    'test7@gmail.com': 'Konak',
    'admin@yedekparcadeposu.com': 'Beşiktaş',
  };

  static final Map<String, String> userDeliveryAddressStore = {
    'ahmet@ornek.com': 'Kadıköy Sanayi Sitesi A Blok No: 14, Kadıköy / İstanbul',
  };

  static final Map<String, String> userInvoiceTypeStore = {};
  static final Map<String, String> userCompanyTitleStore = {};
  static final Map<String, String> userTaxOfficeStore = {};
  static final Map<String, String> userTaxNumberStore = {};

  static String get deliveryAddress {
    final key = currentEmail.toLowerCase().trim();
    return userDeliveryAddressStore[key] ?? '';
  }

  static set deliveryAddress(String val) {
    final key = currentEmail.toLowerCase().trim();
    userDeliveryAddressStore[key] = val;
    LocalStorageService.saveProfile();
  }

  static String getDeliveryAddressFor(String identifier, {String? ownerId}) {
    final cleanOwnerId = (ownerId ?? '').toLowerCase().trim();
    if (cleanOwnerId.isNotEmpty && userDeliveryAddressStore.containsKey(cleanOwnerId)) {
      final addr = userDeliveryAddressStore[cleanOwnerId];
      if (addr != null && addr.trim().isNotEmpty) return addr.trim();
    }

    final cleanId = identifier.replaceAll('(Siz)', '').replaceAll('(Alıcı)', '').replaceAll('(İhale Sahibi)', '').trim().toLowerCase();
    if (cleanId.isNotEmpty && userDeliveryAddressStore.containsKey(cleanId)) {
      final addr = userDeliveryAddressStore[cleanId];
      if (addr != null && addr.trim().isNotEmpty) return addr.trim();
    }

    for (final entry in registeredUsers.entries) {
      final user = entry.value;
      final uMail = (user['email'] ?? '').toLowerCase().trim();
      final uName = (user['name'] ?? '').toLowerCase().trim();
      final uId = (user['userId'] ?? '').toLowerCase().trim();

      if (uMail == cleanOwnerId || uId == cleanOwnerId || uMail == cleanId || uName == cleanId) {
        if (userDeliveryAddressStore.containsKey(uMail) && userDeliveryAddressStore[uMail]!.trim().isNotEmpty) {
          return userDeliveryAddressStore[uMail]!.trim();
        }
      }
    }

    if (isOwner(identifier, ownerId: ownerId)) {
      return deliveryAddress;
    }

    return '';
  }

  static void setDeliveryAddressFor(String identifier, String address, {String? ownerId}) {
    final cleanOwnerId = (ownerId ?? '').toLowerCase().trim();
    if (cleanOwnerId.isNotEmpty && cleanOwnerId.contains('@')) {
      userDeliveryAddressStore[cleanOwnerId] = address;
    }
    final cleanId = identifier.replaceAll('(Siz)', '').replaceAll('(Alıcı)', '').replaceAll('(İhale Sahibi)', '').trim().toLowerCase();
    if (cleanId.contains('@')) {
      userDeliveryAddressStore[cleanId] = address;
    }
    if (isOwner(identifier, ownerId: ownerId)) {
      deliveryAddress = address;
    }
    LocalStorageService.saveProfile();
  }

  static String get invoiceType {
    final key = currentEmail.toLowerCase().trim();
    return userInvoiceTypeStore[key] ?? 'Bireysel';
  }

  static set invoiceType(String val) {
    final key = currentEmail.toLowerCase().trim();
    userInvoiceTypeStore[key] = val;
    LocalStorageService.saveProfile();
  }

  static String get companyTitle {
    final key = currentEmail.toLowerCase().trim();
    return userCompanyTitleStore[key] ?? '';
  }

  static set companyTitle(String val) {
    final key = currentEmail.toLowerCase().trim();
    userCompanyTitleStore[key] = val;
    LocalStorageService.saveProfile();
  }

  static String get taxOffice {
    final key = currentEmail.toLowerCase().trim();
    return userTaxOfficeStore[key] ?? '';
  }

  static set taxOffice(String val) {
    final key = currentEmail.toLowerCase().trim();
    userTaxOfficeStore[key] = val;
    LocalStorageService.saveProfile();
  }

  static String get taxNumber {
    final key = currentEmail.toLowerCase().trim();
    return userTaxNumberStore[key] ?? '';
  }

  static set taxNumber(String val) {
    final key = currentEmail.toLowerCase().trim();
    userTaxNumberStore[key] = val;
    LocalStorageService.saveProfile();
  }

  static final Map<String, String> userIbanStore = {};
  static final Map<String, String> userBankNameStore = {};
  static final Map<String, String> userAccountHolderStore = {};

  static final Map<String, Map<String, String>> registeredUsers = {
    'ahmet@ornek.com': {
      'userId': 'usr-ahmet',
      'name': 'Ahmet Yılmaz',
      'email': 'ahmet@ornek.com',
      'phone': '+90 (535) 123 45 67',
      'cleanPhone': '5351234567',
      'password': '123456',
      'company': 'Yılmaz Oto Yedek Parça',
      'isVerified': 'true',
    },
    'test6@gmail.com': {
      'userId': 'usr-test6',
      'name': 'Test 6 Kullanıcısı',
      'email': 'test6@gmail.com',
      'phone': '+90 (536) 123 45 67',
      'cleanPhone': '5361234567',
      'password': '123456',
      'company': 'Test6 Sanayi',
      'isVerified': 'false',
    },
    'test7@gmail.com': {
      'userId': 'usr-test7',
      'name': 'Test 7 Kullanıcısı',
      'email': 'test7@gmail.com',
      'phone': '+90 (537) 123 45 67',
      'cleanPhone': '5371234567',
      'password': '123456',
      'company': 'Test7 Sanayi',
      'isVerified': 'false',
    },
    'admin@yedekparcadeposu.com': {
      'userId': 'usr-admin',
      'name': 'Finans Admini',
      'email': 'admin@yedekparcadeposu.com',
      'phone': '+90 (530) 000 00 00',
      'cleanPhone': '5300000000',
      'password': '123456',
      'company': 'YedekParçaDeposu A.Ş.',
      'isVerified': 'true',
    },
  };

  static Map<String, String>? findUserByEmailOrPhone(String identifier) {
    final cleanInput = identifier.toLowerCase().trim();
    if (cleanInput.isEmpty) return null;

    final isEmailInput = cleanInput.contains('@');

    if (isEmailInput) {
      // 1. STRICT EXACT EMAIL EQUALITY MATCHING ONLY - No fallback to phone search!
      return registeredUsers[cleanInput];
    } else {
      // 2. STRICT EXACT 10-DIGIT PHONE MATCHING ONLY (Must be 10 digits starting with 5)
      String cleanDigits = cleanInput.replaceAll(RegExp(r'\D'), '');
      if (cleanDigits.startsWith('0')) cleanDigits = cleanDigits.substring(1);
      if (cleanDigits.startsWith('90')) cleanDigits = cleanDigits.substring(2);

      if (cleanDigits.length == 10 && cleanDigits.startsWith('5')) {
        for (final user in registeredUsers.values) {
          final uClean = user['cleanPhone'] ?? '';
          if (uClean == cleanDigits) {
            return user;
          }
        }
      }
    }

    return null;
  }

  static void registerUser({
    required String name,
    required String email,
    required String phone,
    required String password,
    String? company,
  }) {
    final cleanMail = email.toLowerCase().trim();
    final cleanDigits = phone.replaceAll(RegExp(r'\D'), '');
    String cleanP = cleanDigits;
    if (cleanP.startsWith('0')) cleanP = cleanP.substring(1);
    if (cleanP.startsWith('90')) cleanP = cleanP.substring(2);

    final generatedUserId = 'usr-${cleanMail.replaceAll(RegExp(r'\W'), '')}';

    final userData = {
      'userId': generatedUserId,
      'name': name,
      'email': cleanMail,
      'phone': phone,
      'cleanPhone': cleanP,
      'password': password,
      'company': company ?? 'Kayıtlı Üye',
      'isVerified': 'false',
    };

    registeredUsers[cleanMail] = userData;
    userEmailVerifiedStore[cleanMail] = false;
    LocalStorageService.saveProfile();
  }

  static String get userIban {
    final key = currentEmail.toLowerCase().trim();
    return userIbanStore[key] ?? '';
  }

  static set userIban(String value) {
    final key = currentEmail.toLowerCase().trim();
    userIbanStore[key] = value;
    LocalStorageService.saveProfile();
  }

  static String get userBankName {
    final key = currentEmail.toLowerCase().trim();
    return userBankNameStore[key] ?? '';
  }

  static set userBankName(String value) {
    final key = currentEmail.toLowerCase().trim();
    userBankNameStore[key] = value;
    LocalStorageService.saveProfile();
  }

  static String get userAccountHolder {
    final key = currentEmail.toLowerCase().trim();
    return userAccountHolderStore[key] ?? '';
  }

  static set userAccountHolder(String value) {
    final key = currentEmail.toLowerCase().trim();
    userAccountHolderStore[key] = value;
    LocalStorageService.saveProfile();
  }

  static bool pushNotificationEnabled = true;
  static bool emailNotificationEnabled = true;

  /// Check by User ID, Email, Username, or Name match if an auction belongs to current user
  static bool isOwner(String targetOwnerStr, {String? ownerId}) {
    if (!isLoggedIn) return false;

    final myId = currentUserId.trim().toLowerCase();
    final myEmail = currentEmail.trim().toLowerCase();
    final myName = currentUserName
        .replaceAll('(Siz)', '')
        .replaceAll('(İhale Sahibi)', '')
        .replaceAll('(Alıcı)', '')
        .replaceAll('(Satıcı)', '')
        .trim()
        .toLowerCase();
    final explicitOwnerId = (ownerId ?? '').trim().toLowerCase();

    // 1. Email check (highest reliability)
    if (myEmail.isNotEmpty) {
      if (explicitOwnerId.isNotEmpty && (explicitOwnerId == myEmail || explicitOwnerId.contains(myEmail) || myEmail.contains(explicitOwnerId))) {
        return true;
      }
      final cleanExplicit = explicitOwnerId.replaceAll(RegExp(r'\s+|_'), '');
      final cleanEmail = myEmail.replaceAll(RegExp(r'\s+|_'), '');
      if (cleanExplicit.isNotEmpty && (cleanExplicit == cleanEmail || cleanExplicit.contains(cleanEmail))) {
        return true;
      }
    }

    // 2. Strict User ID match
    if (myId.isNotEmpty) {
      if (explicitOwnerId.isNotEmpty && (explicitOwnerId == myId || explicitOwnerId == 'usr-$myId' || 'usr-$explicitOwnerId' == myId)) {
        return true;
      }
    }

    // 3. Username or target string match
    final cleanOwner = targetOwnerStr
        .replaceAll('(Siz)', '')
        .replaceAll('(İhale Sahibi)', '')
        .replaceAll('(Alıcı)', '')
        .replaceAll('(Satıcı)', '')
        .trim()
        .toLowerCase();

    if (cleanOwner.isNotEmpty) {
      if (myEmail.isNotEmpty) {
        final emailPrefix = myEmail.split('@')[0];
        if (cleanOwner == myEmail || cleanOwner == emailPrefix) return true;
        final normOwner = cleanOwner.replaceAll(RegExp(r'\s+|_'), '');
        final normPrefix = emailPrefix.replaceAll(RegExp(r'\s+|_'), '');
        if (normOwner == normPrefix || normOwner.contains(normPrefix) || normPrefix.contains(normOwner)) {
          return true;
        }
      }
      if (myName.isNotEmpty) {
        if (cleanOwner == myName) return true;
        final normOwner = cleanOwner.replaceAll(RegExp(r'\s+|_'), '');
        final normMyName = myName.replaceAll(RegExp(r'\s+|_'), '');
        if (normOwner.isNotEmpty && (normOwner == normMyName || normOwner.contains(normMyName) || normMyName.contains(normOwner))) {
          return true;
        }
      }
      if (myId.isNotEmpty && (cleanOwner == myId || cleanOwner == 'usr-$myId' || 'usr-$cleanOwner' == myId)) {
        return true;
      }
    }

    // 4. Check registeredUsers store for matching user details
    for (var u in registeredUsers.values) {
      final uEmail = (u['email'] ?? '').toString().toLowerCase().trim();
      final uName = (u['name'] ?? '').toString().toLowerCase().trim();
      final uId = (u['userId'] ?? '').toString().toLowerCase().trim();

      if (uEmail == myEmail || (myId.isNotEmpty && uId == myId)) {
        if (explicitOwnerId.isNotEmpty && (explicitOwnerId == uEmail || explicitOwnerId == uName || explicitOwnerId == uId)) {
          return true;
        }
        if (cleanOwner.isNotEmpty && (cleanOwner == uEmail || cleanOwner == uName || cleanOwner == uName.replaceAll(RegExp(r'\s+|_'), ''))) {
          return true;
        }
      }
    }

    return false;
  }

  /// Strictly check if a bid belongs to the current logged-in user
  static bool isBidMine(BidModel bid) {
    if (!isLoggedIn) return false;
    final myEmail = currentEmail.trim().toLowerCase();
    final myId = currentUserId.trim().toLowerCase();
    final myName = currentUserName.replaceAll('(Siz)', '').trim().toLowerCase();

    // 1. Strict email match
    if (bid.sellerEmail != null && bid.sellerEmail!.trim().isNotEmpty) {
      final sMail = bid.sellerEmail!.trim().toLowerCase();
      if (sMail == myEmail || sMail.contains(myEmail) || myEmail.contains(sMail)) return true;
    }

    // 2. Strict ID match
    if (bid.sellerId != null && bid.sellerId!.trim().isNotEmpty) {
      final bidId = bid.sellerId!.trim().toLowerCase();
      if (bidId == myId || bidId == 'usr-$myId' || 'usr-$bidId' == myId || (myEmail.isNotEmpty && bidId == myEmail)) {
        return true;
      }
    }

    // 3. Strict exact name or email string match
    final cleanSeller = bid.seller
        .replaceAll('(Siz)', '')
        .replaceAll('(Kazanan Satıcı)', '')
        .replaceAll('(Satıcı)', '')
        .trim()
        .toLowerCase();

    if (cleanSeller.isNotEmpty) {
      if (myEmail.isNotEmpty && (cleanSeller == myEmail || cleanSeller == myEmail.split('@')[0])) return true;
      if (myName.isNotEmpty) {
        if (cleanSeller == myName) return true;
        final normSeller = cleanSeller.replaceAll(RegExp(r'\s+|_'), '');
        final normMyName = myName.replaceAll(RegExp(r'\s+|_'), '');
        if (normSeller.isNotEmpty && (normSeller == normMyName || normSeller.contains(normMyName) || normMyName.contains(normSeller))) {
          return true;
        }
      }
    }

    return false;
  }

  /// Check if logged in user has configured a valid bank IBAN
  static bool hasValidIban() {
    return userIban.trim().isNotEmpty;
  }

  /// Check if logged in user has configured location (City and District)
  static bool hasLocationInfo() {
    return currentCity.trim().isNotEmpty && currentDistrict.trim().isNotEmpty;
  }

  static final Map<String, List<String>> userBrandsStore = {};
  static final Map<String, String?> _userAvatarsStore = {};
  static final Map<String, String?> _userLocalAvatarPathsStore = {};

  static const List<String> defaultAllBrands = [
    'BMW', 'Mercedes-Benz', 'Audi', 'Volkswagen', 'Ford', 'Renault', 
    'Togg', 'Toyota', 'Honda', 'Hyundai', 'Peugeot', 'Fiat', 'Volvo', 'Porsche'
  ];

  static String? get currentAvatarUrl {
    final key = currentEmail.toLowerCase().trim();
    return _userAvatarsStore[key];
  }

  static set currentAvatarUrl(String? url) {
    final key = currentEmail.toLowerCase().trim();
    _userAvatarsStore[key] = url;
    if (url != null) _userLocalAvatarPathsStore[key] = null;
    LocalStorageService.saveProfile();
  }

  static String? get currentLocalAvatarPath {
    final key = currentEmail.toLowerCase().trim();
    return _userLocalAvatarPathsStore[key];
  }

  static set currentLocalAvatarPath(String? path) {
    final key = currentEmail.toLowerCase().trim();
    _userLocalAvatarPathsStore[key] = path;
    if (path != null) _userAvatarsStore[key] = null;
    LocalStorageService.saveProfile();
  }

  static List<String> get interestedBrands {
    final key = currentEmail.toLowerCase().trim();
    if (!userBrandsStore.containsKey(key) || userBrandsStore[key] == null) {
      userBrandsStore[key] = List.from(defaultAllBrands);
    }
    return userBrandsStore[key]!;
  }

  static set interestedBrands(List<String> brands) {
    final key = currentEmail.toLowerCase().trim();
    userBrandsStore[key] = List.from(brands);
    LocalStorageService.saveProfile();
  }

  static String get avatarInitials {
    final parts = currentUserName.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (parts.isNotEmpty && parts[0].isNotEmpty) {
      return parts[0][0].toUpperCase();
    }
    return 'YP';
  }

  static void setUser({
    required String name,
    required String email,
    required String phone,
    String? userId,
    String? company,
    String? city,
    String? district,
    bool isVerified = false,
    bool? adminFlag,
    double rating = 0.0,
    int reviews = 0,
    int transactions = 0,
    bool saveToDisk = true,
  }) {
    final keyMail = email.toLowerCase().trim();
    currentUserId = userId ?? registeredUsers[keyMail]?['userId'] ?? 'usr-${keyMail.replaceAll(RegExp(r'\W'), '')}';
    currentUserName = name;
    currentEmail = keyMail;
    currentPhone = phone;
    if (company != null && company.isNotEmpty) currentCompany = company;
    if (city != null && city.isNotEmpty) currentCity = city;
    if (district != null && district.isNotEmpty) currentDistrict = district;
    isLoggedIn = true;
    userEmailVerifiedStore[keyMail] = isVerified;
    if (registeredUsers.containsKey(keyMail)) {
      registeredUsers[keyMail]!['isVerified'] = isVerified ? 'true' : 'false';
    }
    isAdmin = adminFlag ?? explicitAdminEmails.contains(keyMail);
    ratingAvg = rating;
    ratingCount = reviews;
    completedTransactionsCount = transactions;
    if (saveToDisk) {
      LocalStorageService.saveProfile();
    }
  }

  static void logout() {
    isLoggedIn = false;
    LocalStorageService.saveProfile();
  }
}
