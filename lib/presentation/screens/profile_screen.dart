import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/auction_model.dart';
import '../../data/models/bid_model.dart';
import '../../data/services/api_service.dart';
import '../../data/services/local_storage_service.dart';
import '../../data/services/notification_service.dart';
import '../../data/services/user_profile_service.dart';
import 'auction_detail_screen.dart';
import 'admin_dashboard_screen.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const List<String> _allTurkeyBrands = [
    'Alfa Romeo',
    'Audi',
    'BMW',
    'Chery',
    'Chevrolet',
    'Citroën',
    'Cupra',
    'Dacia',
    'DFSK',
    'DS Automobiles',
    'Fiat',
    'Ford',
    'Honda',
    'Hyundai',
    'Isuzu',
    'Jaguar',
    'Jeep',
    'Kia',
    'Lada',
    'Land Rover',
    'Lexus',
    'Mazda',
    'Mercedes-Benz',
    'MG',
    'MINI',
    'Mitsubishi',
    'Nissan',
    'Opel',
    'Peugeot',
    'Porsche',
    'Renault',
    'Seat',
    'Škoda',
    'Smart',
    'SsangYong / KGM',
    'Subaru',
    'Suzuki',
    'Togg',
    'Toyota',
    'Volkswagen',
    'Volvo',
    'Diğer',
  ];

  static const List<String> _citiesInTurkey = [
    'İstanbul',
    'Ankara',
    'İzmir',
    'Bursa',
    'Antalya',
    'Adana',
    'Konya',
    'Gaziantep',
    'Kocaeli',
    'Mersin',
    'Diyarbakır',
    'Kayseri',
    'Eskişehir',
    'Samsun',
    'Trabzon',
    'Balıkesir',
    'Aydın',
    'Manisa',
    'Denizli',
    'Sakarya',
    'Muğla',
    'Tekirdağ',
    'Erzurum',
    'Malatya',
    'Sivas',
    'Batman',
    'Kahramanmaraş',
    'Şanlıurfa',
    'Van',
    'Elazığ',
    'Hatay',
    'Diğer İl',
  ];

  late List<String> _selectedBrands;
  String _userName = 'Ahmet Yılmaz';
  String _companyName = 'Yılmaz Oto Yedek Parça';
  String _userPhone = '+90 (532) 548 42 42';
  String _selectedCity = 'İstanbul';
  String _selectedDistrict = 'Kadıköy';

  String _deliveryAddress = 'Atatürk Cad. No:42 D:8, Kadıköy / İstanbul';
  String _invoiceType = 'CORPORATE';
  String _companyTitle = 'Yılmaz Oto Yedek Parça Ltd. Şti.';
  String _taxOffice = 'Kadıköy V.D.';
  String _taxNumber = '9876543210';

  bool _pushNotificationEnabled = true;
  bool _emailNotificationEnabled = true;
  bool _isEmailVerified = false;

  @override
  void initState() {
    super.initState();
    _selectedBrands = List.from(UserProfileService.interestedBrands);
    _userName = UserProfileService.currentUserName;
    _companyName = UserProfileService.currentCompany;
    _userPhone = UserProfileService.currentPhone;
    _selectedCity = UserProfileService.currentCity;
    _selectedDistrict = UserProfileService.currentDistrict;
    _isEmailVerified = UserProfileService.isEmailVerified;
    _deliveryAddress = UserProfileService.deliveryAddress;
    _invoiceType = UserProfileService.invoiceType;
    _companyTitle = UserProfileService.companyTitle;
    _taxOffice = UserProfileService.taxOffice;
    _taxNumber = UserProfileService.taxNumber;
    _pushNotificationEnabled = UserProfileService.pushNotificationEnabled;
    _emailNotificationEnabled = UserProfileService.emailNotificationEnabled;

    ApiService.fetchUserProfileFromBackend(UserProfileService.currentEmail).then((_) {
      if (mounted) {
        setState(() {
          _userName = UserProfileService.currentUserName;
          _companyName = UserProfileService.currentCompany;
          _userPhone = UserProfileService.currentPhone;
          _selectedCity = UserProfileService.currentCity;
          _selectedDistrict = UserProfileService.currentDistrict;
          _isEmailVerified = UserProfileService.isEmailVerified;
          _deliveryAddress = UserProfileService.deliveryAddress;
          _invoiceType = UserProfileService.invoiceType;
          _companyTitle = UserProfileService.companyTitle;
          _taxOffice = UserProfileService.taxOffice;
          _taxNumber = UserProfileService.taxNumber;
        });
      }
    });
  }

  void _syncBrands() {
    UserProfileService.interestedBrands = List.from(_selectedBrands);
  }

  void _openBrandSelectorModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'İlgilendiğim Araç Markaları',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textMain),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: AppColors.textMuted),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            _selectedBrands = List.from(_allTurkeyBrands);
                            _syncBrands();
                          });
                          setModalState(() {});
                        },
                        icon: const Icon(Icons.select_all, size: 18, color: AppColors.neonCyanDark),
                        label: const Text('Hepsini Seç', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.neonCyanDark)),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            _selectedBrands.clear();
                            _syncBrands();
                          });
                          setModalState(() {});
                        },
                        icon: const Icon(Icons.clear_all, size: 18, color: AppColors.neonPinkDark),
                        label: const Text('Hepsini Temizle', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.neonPinkDark)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  Expanded(
                    child: ListView.builder(
                      itemCount: _allTurkeyBrands.length,
                      itemBuilder: (context, index) {
                        final brand = _allTurkeyBrands[index];
                        final isChecked = _selectedBrands.contains(brand);

                        return CheckboxListTile(
                          activeColor: AppColors.neonCyanDark,
                          title: Text(brand, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textMain)),
                          value: isChecked,
                          onChanged: (val) {
                            setState(() {
                              if (val == true) {
                                if (!_selectedBrands.contains(brand)) _selectedBrands.add(brand);
                              } else {
                                _selectedBrands.remove(brand);
                              }
                              _syncBrands();
                            });
                            setModalState(() {});
                          },
                        );
                      },
                    ),
                  ),

                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.neonCyanDark,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Kaydet ve Kapat', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openEditProfileModal() {
    final nameCtrl = TextEditingController(text: _userName);
    final companyCtrl = TextEditingController(text: _companyName);
    final phoneCtrl = TextEditingController(text: _userPhone);
    final districtCtrl = TextEditingController(text: _selectedDistrict);
    final addressCtrl = TextEditingController(text: _deliveryAddress.isNotEmpty ? _deliveryAddress : UserProfileService.deliveryAddress);
    
    // Automatically detect existing city (e.g. Istanbul) without requiring user to re-click
    String? currentCityVal = _selectedCity.trim().isNotEmpty 
        ? _selectedCity.trim() 
        : UserProfileService.currentCity.trim();
    if (!_citiesInTurkey.contains(currentCityVal)) {
      currentCityVal = 'İstanbul';
    }
    String? tempCity = currentCityVal;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.bgCard,
          title: const Row(
            children: [
              Icon(Icons.edit, color: AppColors.neonCyanDark),
              SizedBox(width: 8),
              Text('Profil Ayarlarını Düzenle', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textMain)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Ad Soyad', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: companyCtrl,
                  decoration: const InputDecoration(labelText: 'Firma / İş Yeri Adı (İsteğe Bağlı)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Telefon No', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: tempCity,
                  isExpanded: true,
                  menuMaxHeight: 320,
                  hint: const Text('İl Seçiniz', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                  decoration: const InputDecoration(
                    labelText: 'Şehir (İl) *',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                  ),
                  items: _citiesInTurkey.map((city) {
                    return DropdownMenuItem(
                      value: city,
                      child: Text(city, style: const TextStyle(fontSize: 13, color: AppColors.textMain)),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() => tempCity = val);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: districtCtrl,
                  decoration: const InputDecoration(
                    labelText: 'İlçe',
                    hintText: 'Örn: Kadıköy, Ostim, Bornova',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: addressCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Açık Teslimat Adresi (Kargo İçin)',
                    hintText: 'Örn: Mahalle, Cadde, Sokak No, Daire...',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonCyanDark),
              onPressed: () {
                final chosenCity = (tempCity != null && tempCity!.trim().isNotEmpty) ? tempCity!.trim() : 'İstanbul';
                final newDistrict = districtCtrl.text.trim().isEmpty ? 'Merkez' : districtCtrl.text.trim();
                final newAddress = addressCtrl.text.trim();
                setState(() {
                  _userName = nameCtrl.text.trim();
                  _companyName = companyCtrl.text.trim();
                  _userPhone = phoneCtrl.text.trim();
                  _selectedCity = chosenCity;
                  _selectedDistrict = newDistrict;
                  _deliveryAddress = newAddress;
                });
                UserProfileService.currentUserName = nameCtrl.text.trim();
                UserProfileService.currentCompany = companyCtrl.text.trim();
                UserProfileService.currentPhone = phoneCtrl.text.trim();
                UserProfileService.currentCity = chosenCity;
                UserProfileService.currentDistrict = newDistrict;
                UserProfileService.deliveryAddress = newAddress;
                LocalStorageService.saveProfile();
                ApiService.updateUserProfileOnBackend(
                  name: nameCtrl.text.trim(),
                  company: companyCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
                  city: chosenCity,
                  district: newDistrict,
                );
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('✅ Profil ve teslimat adresi bilgileriniz başarıyla güncellendi!'), backgroundColor: AppColors.neonGreenDark),
                );
              },
              child: const Text('Kaydet', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _openNotificationSettingsModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Bildirim Tercihleri', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const Divider(),
              SwitchListTile(
                activeColor: AppColors.neonCyanDark,
                title: const Text('Mobil Push Bildirimleri'),
                subtitle: const Text('Yeni teklif ve kargo durumlarını anında bildir'),
                value: _pushNotificationEnabled,
                onChanged: (val) {
                  setState(() => _pushNotificationEnabled = val);
                  UserProfileService.pushNotificationEnabled = val;
                  LocalStorageService.saveProfile();
                  setModalState(() {});
                },
              ),
              SwitchListTile(
                activeColor: AppColors.neonCyanDark,
                title: const Text('E-posta Bülteni & Duyurular'),
                subtitle: const Text('İhale özetlerini haftalık e-posta olarak al'),
                value: _emailNotificationEnabled,
                onChanged: (val) {
                  setState(() => _emailNotificationEnabled = val);
                  UserProfileService.emailNotificationEnabled = val;
                  LocalStorageService.saveProfile();
                  setModalState(() {});
                },
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonCyanDark),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Kaydet', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openAddressesAndBillingModal() {
    final addressCtrl = TextEditingController(text: _deliveryAddress);
    final companyCtrl = TextEditingController(text: _companyTitle);
    final taxOfficeCtrl = TextEditingController(text: _taxOffice);
    final taxNumberCtrl = TextEditingController(text: _taxNumber);
    String tempInvoiceType = _invoiceType;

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
                        Icon(Icons.location_city, color: AppColors.neonCyanDark),
                        SizedBox(width: 8),
                        Text('Adreslerim & Fatura Bilgileri', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                const Divider(),

                const Text('📍 Teslimat Adresi (Kargo)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                TextField(
                  controller: addressCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'Açık teslimat adresiniz...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                const Text('🧾 Fatura Türü', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('👤 Bireysel', style: TextStyle(fontWeight: FontWeight.bold)),
                        selected: tempInvoiceType == 'INDIVIDUAL',
                        selectedColor: AppColors.neonCyanBg,
                        onSelected: (val) => setModalState(() => tempInvoiceType = 'INDIVIDUAL'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('🏢 Kurumsal (Şirket)', style: TextStyle(fontWeight: FontWeight.bold)),
                        selected: tempInvoiceType == 'CORPORATE',
                        selectedColor: AppColors.neonGreenBg,
                        onSelected: (val) => setModalState(() => tempInvoiceType = 'CORPORATE'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (tempInvoiceType == 'CORPORATE') ...[
                  const Text('Şirket Unvanı', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: companyCtrl,
                    decoration: const InputDecoration(hintText: 'Örn: Yılmaz Oto Ltd. Şti.', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Vergi Dairesi', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            TextField(
                              controller: taxOfficeCtrl,
                              decoration: const InputDecoration(hintText: 'Kadıköy V.D.', border: OutlineInputBorder()),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Vergi Numarası', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            TextField(
                              controller: taxNumberCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(hintText: '10 Hane', border: OutlineInputBorder()),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonCyanDark),
                    onPressed: () {
                      setState(() {
                        _deliveryAddress = addressCtrl.text;
                        _invoiceType = tempInvoiceType;
                        _companyTitle = companyCtrl.text;
                        _taxOffice = taxOfficeCtrl.text;
                        _taxNumber = taxNumberCtrl.text;
                      });
                      UserProfileService.deliveryAddress = addressCtrl.text;
                      UserProfileService.invoiceType = tempInvoiceType;
                      UserProfileService.companyTitle = companyCtrl.text;
                      UserProfileService.taxOffice = taxOfficeCtrl.text;
                      UserProfileService.taxNumber = taxNumberCtrl.text;
                      LocalStorageService.saveProfile();
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Adres ve fatura bilgileriniz başarıyla kaydedildi.'),
                          backgroundColor: AppColors.neonGreenDark,
                        ),
                      );
                    },
                    child: const Text('Kaydet ve Güncelle', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openBankAccountModal() {
    final bankCtrl = TextEditingController(text: UserProfileService.userBankName);
    final ibanCtrl = TextEditingController(text: UserProfileService.userIban);
    final holderCtrl = TextEditingController(text: UserProfileService.userAccountHolder);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20, right: 20, top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.account_balance, color: AppColors.neonCyanDark),
                  SizedBox(width: 8),
                  Text('Banka Hesap Bilgilerim (Havale / EFT)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 6),
              const Text('Alıcıların doğrudan ödeme yapabilmesi için banka ve IBAN bilgilerinizi giriniz.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              const Divider(height: 24),
              const Text('Banka Adı', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              TextField(
                controller: bankCtrl,
                decoration: const InputDecoration(hintText: 'Örn: Ziraat Bankası, Garanti BBVA', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              const Text('Hesap Sahibi Adı Soyadı / Unvan', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              TextField(
                controller: holderCtrl,
                decoration: const InputDecoration(hintText: 'Örn: Ahmet Yılmaz', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              const Text('IBAN Numarası (26 Hane)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              TextField(
                controller: ibanCtrl,
                decoration: const InputDecoration(hintText: 'TRXX XXXX XXXX XXXX XXXX XXXX XX', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonCyanDark),
                  onPressed: () {
                    final newBank = bankCtrl.text.trim();
                    final newIban = ibanCtrl.text.trim();
                    final newHolder = holderCtrl.text.trim();

                    UserProfileService.userBankName = newBank;
                    UserProfileService.userIban = newIban;
                    UserProfileService.userAccountHolder = newHolder;
                    LocalStorageService.saveProfile();
                    ApiService.updateUserProfileOnBackend(
                      bankName: newBank,
                      iban: newIban,
                      accountHolder: newHolder,
                    );

                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Banka hesap bilgileriniz başarıyla güncellendi!'),
                        backgroundColor: AppColors.neonGreenDark,
                      ),
                    );
                    setState(() {});
                  },
                  child: const Text('Kaydet ve Güncelle', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLogoutConfirmationDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        title: const Row(
          children: [
            Icon(Icons.logout, color: AppColors.neonPinkDark),
            SizedBox(width: 8),
            Text('Çıkış Yap', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textMain)),
          ],
        ),
        content: const Text(
          'Hesabınızdan çıkış yapmak istediğinize emin misiniz? Tekrar giriş yaparak ihalelerinizi yönetebilirsiniz.',
          style: TextStyle(fontSize: 13, color: AppColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonPinkDark),
            onPressed: () {
              Navigator.pop(ctx);
              UserProfileService.logout();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Hesabınızdan güvenle çıkış yapıldı.'),
                  backgroundColor: AppColors.neonPinkDark,
                ),
              );
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
                (route) => false,
              );
            },
            child: const Text('Çıkış Yap', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _openVerifyEmailModal() {
    final codeCtrl = TextEditingController();
    bool codeSent = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.mark_email_read_outlined, color: AppColors.neonCyanDark),
                      SizedBox(width: 8),
                      Text('E-posta Adresi Doğrulama', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const Divider(),
              Text(
                'E-posta Adresiniz: ${UserProfileService.currentEmail}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textMain),
              ),
              const SizedBox(height: 8),
              const Text(
                'İhalelerinize gelen teklifleri ve kargo güncellemelerini anında e-posta ile almak için lütfen e-postanızı doğrulayın.',
                style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              if (!codeSent)
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonCyanDark),
                    icon: const Icon(Icons.send_outlined, color: Colors.white, size: 18),
                    label: const Text(' Doğrulama Kodu Gönder', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    onPressed: () {
                      setModalState(() => codeSent = true);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('6 haneli doğrulama kodu ${UserProfileService.currentEmail} adresine gönderildi! (Kod: 123456)'),
                          backgroundColor: AppColors.neonCyanDark,
                        ),
                      );
                    },
                  ),
                )
              else ...[
                const Text('6 Haneli Doğrulama Kodu', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                TextField(
                  controller: codeCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(
                    hintText: 'Örn: 123456',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonGreenDark),
                    onPressed: () {
                      if (codeCtrl.text.trim().length < 4) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Lütfen geçerli 6 haneli doğrulama kodunu giriniz.'), backgroundColor: AppColors.neonPinkDark),
                        );
                        return;
                      }
                      UserProfileService.isEmailVerified = true;
                      setState(() {
                        _isEmailVerified = true;
                      });
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Tebrikler! E-posta adresiniz başarıyla doğrulandı.'),
                          backgroundColor: AppColors.neonGreenDark,
                        ),
                      );
                    },
                    child: const Text('Kodu Onayla ve Doğrula', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImageFromDevice(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          UserProfileService.currentLocalAvatarPath = image.path;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Telefonunuzdan seçtiğiniz profil fotoğrafı başarıyla yüklendi!'),
              backgroundColor: AppColors.neonGreenDark,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Fotoğraf seçilirken bir hata oluştu.'),
            backgroundColor: AppColors.neonPinkDark,
          ),
        );
      }
    }
  }

  void _openAvatarPickerModal() {
    final presetAvatars = [
      {'title': '👨‍🔧 Garaj Ustası', 'url': 'https://images.unsplash.com/photo-1560250097-0b93528c311a?auto=format&fit=crop&w=300&q=80'},
      {'title': '🏭 Parça Deposu', 'url': 'https://images.unsplash.com/photo-1581092160607-ee22621dd758?auto=format&fit=crop&w=300&q=80'},
      {'title': '🏎️ Otomotiv Tutkunu', 'url': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=300&q=80'},
      {'title': '💼 Kurumsal Yönetici', 'url': 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?auto=format&fit=crop&w=300&q=80'},
      {'title': '⚙️ Servis Müdürü', 'url': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=300&q=80'},
      {'title': '🚗 Parça Uzmanı', 'url': 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=300&q=80'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20, right: 20, top: 20,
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
                      Icon(Icons.camera_alt, color: AppColors.neonCyanDark),
                      SizedBox(width: 8),
                      Text('Profil Fotoğrafı Yükle', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const Divider(),
              const Text('📱 Telefonunuzdan Yükleyin', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.neonCyanDark,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.photo_library, color: Colors.white, size: 18),
                      label: const Text('Galeri', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _pickImageFromDevice(ImageSource.gallery);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.neonGreenDark,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
                      label: const Text('Kamera', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _pickImageFromDevice(ImageSource.camera);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text('📷 Veya Hazır Profil Simgelerinden Seçin', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              SizedBox(
                height: 85,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: presetAvatars.length,
                  itemBuilder: (context, idx) {
                    final item = presetAvatars[idx];
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          UserProfileService.currentAvatarUrl = item['url'];
                        });
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Profil fotoğrafınız "${item['title']}" olarak güncellendi!'), backgroundColor: AppColors.neonGreenDark),
                        );
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 12),
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 26,
                              backgroundImage: NetworkImage(item['url']!),
                            ),
                            const SizedBox(height: 4),
                            Text(item['title']!.split(' ')[0], style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (UserProfileService.currentAvatarUrl != null || UserProfileService.currentLocalAvatarPath != null) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.neonPinkDark),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.delete_outline, color: AppColors.neonPinkDark, size: 18),
                    label: const Text('Mevcut Profil Fotoğrafını Kaldır', style: TextStyle(color: AppColors.neonPinkDark, fontWeight: FontWeight.bold)),
                    onPressed: () {
                      setState(() {
                        UserProfileService.currentAvatarUrl = null;
                        UserProfileService.currentLocalAvatarPath = null;
                      });
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Profil fotoğrafı kaldırıldı, harf simgesine dönüldü.')),
                      );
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

  void _openMyAuctionsHistoryModal() async {
    final all = await ApiService.fetchAuctions();
    final myAuctions = all.where((a) => UserProfileService.isOwner(a.owner, ownerId: a.ownerId)).toList();

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          height: MediaQuery.of(ctx).size.height * 0.85,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.gavel, color: AppColors.neonCyanDark),
                      const SizedBox(width: 8),
                      Text('Açtığım İhaleler & İlan Yönetimi (${myAuctions.length})', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const Divider(),
              if (myAuctions.isEmpty)
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.gavel_outlined, size: 48, color: AppColors.textMuted),
                        const SizedBox(height: 12),
                        const Text(
                          'Henüz bir ihale açmadınız.',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textMain),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Yedek parça almak için "İhale Oluştur" sekmesinden kolayca ilan verebilirsiniz.',
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    itemCount: myAuctions.length,
                    itemBuilder: (context, idx) {
                      final item = myAuctions[idx];
                      final isPaused = item.status == 'PAUSED';
                      final isCancelled = item.status == 'CANCELLED';

                      String badgeText = '🟢 Yayında';
                      Color badgeColor = AppColors.neonCyanDark;
                      Color badgeBg = AppColors.neonCyanBg;
                      Color borderColor = AppColors.border;

                      if (isCancelled) {
                        badgeText = '❌ İptal Edildi';
                        badgeColor = AppColors.neonPinkDark;
                        badgeBg = AppColors.neonPink.withValues(alpha: 0.15);
                        borderColor = AppColors.neonPinkDark;
                      } else if (isPaused) {
                        badgeText = '⏸️ Durduruldu';
                        badgeColor = Colors.orange.shade800;
                        badgeBg = Colors.orange.shade900.withValues(alpha: 0.2);
                        borderColor = Colors.orange.shade700;
                      } else if (item.status == 'WINNER_SELECTED') {
                        badgeText = '🏆 Kazanan Seçildi';
                        badgeColor = AppColors.neonCyanDark;
                      } else if (item.status == 'COMPLETED') {
                        badgeText = '⭐ Tamamlandı';
                        badgeColor = AppColors.neonGreenDark;
                        badgeBg = AppColors.neonGreenBg;
                      }

                      return Card(
                        color: AppColors.bgSubtle,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: borderColor),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(item.image, width: 48, height: 48, fit: BoxFit.cover),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(item.title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isCancelled ? AppColors.textMuted : AppColors.textMain, decoration: isCancelled ? TextDecoration.lineThrough : null), maxLines: 1),
                                        const SizedBox(height: 2),
                                        Text('${item.brand} • ${item.bids.length} Teklif • ${item.city}', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: badgeBg,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: badgeColor),
                                    ),
                                    child: Text(
                                      badgeText,
                                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: badgeColor),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              const Divider(height: 1, color: AppColors.border),
                              const SizedBox(height: 8),

                              // MANAGEMENT ACTION BUTTONS
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.neonCyanDark,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 6),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                      icon: const Icon(Icons.visibility_outlined, size: 14),
                                      label: const Text('İhale İncele', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                      onPressed: () {
                                        Navigator.pop(ctx);
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(builder: (context) => AuctionDetailScreen(auction: item)),
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  if (isCancelled) ...[
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.neonGreenDark,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(vertical: 6),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                        ),
                                        icon: const Icon(Icons.refresh, size: 14),
                                        label: const Text('🔄 Yeniden Aktifleştir', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                        onPressed: () async {
                                          item.status = 'ACTIVE';
                                          await LocalStorageService.saveUserAuctions();

                                          NotificationService.addNotification(
                                            title: '🔄 İhaleniz Yeniden Yayına Alındı',
                                            body: '"${item.title}" ihaleniz yeniden aktif hale getirildi ve teklif kabul etmeye başladı.',
                                            recipient: item.owner,
                                          );

                                          setModalState(() {});
                                          if (mounted) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              const SnackBar(
                                                content: Text('İhaleniz yeniden aktif hale getirildi ve bildirimi yayınlandı!'),
                                                backgroundColor: AppColors.neonGreenDark,
                                              ),
                                            );
                                          }
                                        },
                                      ),
                                    ),
                                  ] else ...[
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: isPaused ? AppColors.neonGreenDark : Colors.orange.shade800,
                                          side: BorderSide(color: isPaused ? AppColors.neonGreenDark : Colors.orange.shade800),
                                          padding: const EdgeInsets.symmetric(vertical: 6),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                        ),
                                        icon: Icon(isPaused ? Icons.play_arrow : Icons.pause, size: 14),
                                        label: Text(isPaused ? '▶️ Yayına Al' : '⏸️ Durdur', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                        onPressed: () async {
                                          final isCurrentlyPaused = item.status == 'PAUSED';
                                          item.status = isCurrentlyPaused ? 'ACTIVE' : 'PAUSED';
                                          await LocalStorageService.saveUserAuctions();

                                          NotificationService.addNotification(
                                            title: isCurrentlyPaused ? '▶️ İhaleniz Yeniden Yayına Alındı' : '⏸️ İhaleniz Geçici Olarak Durduruldu',
                                            body: isCurrentlyPaused
                                                ? '"${item.title}" ihaleniz yeniden aktif hale getirildi ve teklif kabul etmeye başladı.'
                                                : '"${item.title}" ihaleniz geçici olarak durduruldu ve tekliflere kapatıldı.',
                                            recipient: item.owner,
                                          );

                                          setModalState(() {});
                                          if (mounted) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: Text(isCurrentlyPaused ? 'İhaleniz yayına alındı ve bildirimi gönderildi.' : 'İhaleniz durduruldu ve bildirimi gönderildi.'),
                                                backgroundColor: isCurrentlyPaused ? AppColors.neonGreenDark : Colors.orange.shade800,
                                              ),
                                            );
                                          }
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.neonPinkDark,
                                        side: const BorderSide(color: AppColors.neonPinkDark),
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                      icon: const Icon(Icons.cancel_outlined, size: 14),
                                      label: const Text('❌ İptal Et', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                      onPressed: () {
                                        showDialog(
                                          context: context,
                                          builder: (dialogCtx) => AlertDialog(
                                            backgroundColor: AppColors.bgCard,
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                            title: const Row(
                                              children: [
                                                Icon(Icons.cancel_outlined, color: AppColors.neonPinkDark),
                                                SizedBox(width: 8),
                                                Text('İhaleyi İptal Et', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                              ],
                                            ),
                                            content: Text(
                                              '"${item.title}" ihaleniz iptal edilecek ancak profil geçmişinizde saklanmaya devam edecektir. Emin misiniz?',
                                              style: const TextStyle(fontSize: 13),
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.pop(dialogCtx),
                                                child: const Text('Vazgeç', style: TextStyle(color: AppColors.textMuted)),
                                              ),
                                              ElevatedButton(
                                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonPinkDark),
                                                onPressed: () async {
                                                  Navigator.pop(dialogCtx);
                                                  item.status = 'CANCELLED';
                                                  await LocalStorageService.saveUserAuctions();

                                                  NotificationService.addNotification(
                                                    title: '❌ İhaleniz Yayından Kaldırıldı & İptal Edildi',
                                                    body: '"${item.title}" ihaleniz yayından kaldırıldı ve profil geçmişinizde arşivlendi.',
                                                    recipient: item.owner,
                                                  );

                                                  setModalState(() {});
                                                  if (mounted) {
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      const SnackBar(
                                                        content: Text('İhaleniz iptal edildi, profil geçmişinizde saklanmaya devam ediyor!'),
                                                        backgroundColor: AppColors.neonPinkDark,
                                                      ),
                                                    );
                                                  }
                                                },
                                                child: const Text('Evet, İptal Et', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openMyBidsHistoryModal() async {
    final all = await ApiService.fetchAuctions();
    final List<Map<String, dynamic>> myBiddedAuctions = [];

    for (var auc in all) {
      for (var b in auc.bids) {
        if (UserProfileService.isBidMine(b)) {
          myBiddedAuctions.add({'auction': auc, 'bid': b});
        }
      }
    }

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.80,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.local_offer_outlined, color: AppColors.neonGreenDark),
                    const SizedBox(width: 8),
                    Text('Katıldığım İhaleler (${myBiddedAuctions.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
              ],
            ),
            const Divider(),
            if (myBiddedAuctions.isEmpty)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.request_quote_outlined, size: 48, color: AppColors.textMuted),
                      const SizedBox(height: 12),
                      const Text(
                        'Henüz bir ihaleye teklif vermediniz.',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textMain),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'İhaleler sekmesindeki ilanlara parça teklifi vererek satış yapabilirsiniz.',
                        style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: myBiddedAuctions.length,
                  itemBuilder: (context, idx) {
                    final item = myBiddedAuctions[idx];
                    final AuctionModel auc = item['auction'];
                    final BidModel bid = item['bid'];

                    final isWinner = auc.winnerBidId == bid.id || (auc.winnerBidId == null && auc.status == 'COMPLETED');
                    final isCompleted = auc.status == 'COMPLETED';
                    final needsRating = isCompleted && auc.sellerRatingScore == null;

                    return Card(
                      color: AppColors.bgSubtle,
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: isWinner ? (needsRating ? Colors.amber.shade400 : AppColors.neonGreen) : AppColors.border),
                      ),
                      child: ListTile(
                        onTap: () {
                          Navigator.pop(ctx);
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => AuctionDetailScreen(auction: auc)),
                          );
                        },
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(auc.image, width: 48, height: 48, fit: BoxFit.cover),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(auc.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textMain), maxLines: 1),
                            ),
                            if (isWinner) ...[
                              const SizedBox(width: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: needsRating ? Colors.amber.shade100 : AppColors.neonGreenBg,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: needsRating ? Colors.amber.shade700 : AppColors.neonGreen),
                                ),
                                child: Text(
                                  needsRating ? '⭐ YILDIZ VER' : (isCompleted ? '✅ TAMAMLANDI' : '🏆 KAZANDINIZ'),
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                    color: needsRating ? Colors.amber.shade900 : AppColors.neonGreenDark,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text('Teklifiniz: ₺${bid.amount.toStringAsFixed(0)} • ${bid.time}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.neonGreenDark)),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.bgDarkHeader,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text('Detay', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white)),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBody,
      appBar: AppBar(
        backgroundColor: AppColors.bgCard,
        elevation: 0,
        title: const Text('Profilim', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.textMain)),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: AppColors.neonCyanDark),
            onPressed: _openEditProfileModal,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // 🛡️ VIP Executive Admin Banner (Only visible to Admin)
            if (UserProfileService.currentIsAdmin) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF78350F), Color(0xFF0F172A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.amber, width: 1.5),
                  boxShadow: [
                    BoxShadow(color: Colors.amber.withValues(alpha: 0.25), blurRadius: 12, offset: const Offset(0, 4)),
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
                            'EXECUTIVE ADMIN HUB',
                            style: TextStyle(fontWeight: FontWeight.w900, color: Colors.amber, fontSize: 12.5, letterSpacing: 0.3),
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
                      'Yönetici Kontrol Masası, Canlı Platform Analitiği ve Uyuşmazlık Hakemlik Merkezi aktif.',
                      style: TextStyle(color: Colors.white, fontSize: 11.5, height: 1.3),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const AdminDashboardScreen()),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amber.shade800,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.dashboard_customize, size: 16),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '🚀 YÖNETİCİ & UYUŞMAZLIK PANELİNE GİT',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // User Header Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.bgCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _openAvatarPickerModal,
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 38,
                          backgroundColor: AppColors.bgDarkHeader,
                          backgroundImage: UserProfileService.currentLocalAvatarPath != null
                              ? FileImage(File(UserProfileService.currentLocalAvatarPath!)) as ImageProvider
                              : (UserProfileService.currentAvatarUrl != null
                                  ? NetworkImage(UserProfileService.currentAvatarUrl!) as ImageProvider
                                  : null),
                          child: (UserProfileService.currentLocalAvatarPath == null && UserProfileService.currentAvatarUrl == null)
                              ? Text(
                                  UserProfileService.avatarInitials,
                                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                                )
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.neonCyanDark,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.bgCard, width: 2),
                            ),
                            child: const Icon(Icons.camera_alt, size: 14, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(_userName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.textMain)),
                  const SizedBox(height: 4),
                  Text('@${_userName.toLowerCase().replaceAll(' ', '')} • Alıcı & Onaylı Satıcı', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.neonCyanDark)),
                  const SizedBox(height: 4),
                  Text('$_selectedCity / $_selectedDistrict • ${_companyName.trim().isEmpty ? "Bireysel Üye" : _companyName.trim()}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  const SizedBox(height: 16),

                  // Stats Row
                  Row(
                    children: [
                      GestureDetector(
                        onTap: _openReviewsListModal,
                        child: _buildStatBox(
                          UserProfileService.ratingCount == 0 ? 'Yeni Üye' : '${UserProfileService.ratingAvg} ★',
                          '${UserProfileService.ratingCount} Değerlendirme',
                          AppColors.neonGreenDark,
                        ),
                      ),
                      const SizedBox(width: 6),
                      _buildStatBox(
                        '${UserProfileService.completedTransactionsCount}',
                        'Tamamlanan İşlem',
                        AppColors.neonCyanDark,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: GestureDetector(
                          onTap: _isEmailVerified ? null : _openVerifyEmailModal,
                          child: _buildStatBox(
                            _isEmailVerified ? 'Onaylı ✓' : 'Onaysız ⚠️',
                            _isEmailVerified ? 'E-posta Doğrulandı' : 'E-posta Doğrula 📩',
                            _isEmailVerified ? AppColors.neonGreenDark : Colors.orange.shade800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Interested Brands Multi-Select Tag List Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.bgCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.neonCyan.withValues(alpha: 0.5), width: 1.2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.stars, color: AppColors.neonCyanDark, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            'İlgilendiğim Araç Markaları (${_selectedBrands.length})',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textMain),
                          ),
                        ],
                      ),
                      InkWell(
                        onTap: _openBrandSelectorModal,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.neonCyanBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.neonCyan),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.edit, size: 13, color: AppColors.neonCyanDark),
                              SizedBox(width: 4),
                              Text('Düzenle', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.neonCyanDark)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  _selectedBrands.isEmpty
                      ? Container(
                          padding: const EdgeInsets.all(12),
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: AppColors.bgSubtle,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Henüz ilgilendiğiniz bir marka seçilmedi. Düzenle butonundan marka ekleyebilirsiniz.',
                            style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                            textAlign: TextAlign.center,
                          ),
                        )
                      : Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _selectedBrands.map((brand) {
                            return Chip(
                              backgroundColor: AppColors.bgSubtle,
                              side: const BorderSide(color: AppColors.neonCyan, width: 1),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              labelPadding: const EdgeInsets.only(left: 6, right: 0),
                              avatar: const Icon(Icons.directions_car_outlined, size: 15, color: AppColors.neonCyanDark),
                              label: Text(
                                brand,
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.textMain),
                              ),
                              deleteIcon: const Icon(Icons.cancel, size: 16, color: AppColors.neonPinkDark),
                              onDeleted: () {
                                setState(() {
                                  _selectedBrands.remove(brand);
                                  _syncBrands();
                                });
                              },
                            );
                          }).toList(),
                        ),
                ],
              ),
            ),
            // İhale ve Teklif Geçmişim Kartı
            Container(
              decoration: BoxDecoration(
                color: AppColors.bgCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.neonCyan.withValues(alpha: 0.5), width: 1.2),
              ),
              child: Column(
                children: [
                  _buildActionTile(Icons.gavel_outlined, 'Açtığım İhaleler Geçmişi', 'İlan verdiğiniz tüm ihaleleriniz ve durumları', _openMyAuctionsHistoryModal),
                  const Divider(height: 1, color: AppColors.border),
                  _buildActionTile(Icons.local_offer_outlined, 'Katıldığım İhaleler & Tekliflerim', 'Parça satışı için teklif verdiğiniz ihaleler', _openMyBidsHistoryModal),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Profil ve Hesap Ayarları Listesi
            Container(
              decoration: BoxDecoration(
                color: AppColors.bgCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  if (UserProfileService.currentIsAdmin) ...[
                    _buildActionTile(Icons.admin_panel_settings, '🛡️ Executive Admin Command Center', 'Canlı platform metrikleri, ciro ve sistem kontrolleri', () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminDashboardScreen()));
                    }),
                    const Divider(height: 1, color: AppColors.border),
                    _buildActionTile(Icons.gavel, '⚖️ Uyuşmazlık Hakemliği Masası', 'Alıcı & satıcı uyuşmazlıkları ve nihai karar paneli', () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminDashboardScreen(initialTabIndex: 0)));
                    }),
                    const Divider(height: 1, color: AppColors.border),
                    _buildActionTile(Icons.campaign, '📢 Toplu Mobil Duyuru Gönder', 'Tüm kullanıcılara anlık push bildirim fırlatın', () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminDashboardScreen(initialTabIndex: 4)));
                    }),
                    const Divider(height: 1, color: AppColors.border),
                  ],
                  _buildActionTile(Icons.person_outline, 'Profil Bilgilerini Düzenle', 'Ad, telefon ve şehir ayarları', _openEditProfileModal),
                  const Divider(height: 1, color: AppColors.border),
                  _buildActionTile(Icons.account_balance_outlined, 'Banka Hesap Bilgilerim (IBAN)', 'Ödemelerin alınacağı banka ve IBAN bilgileri', _openBankAccountModal),
                  const Divider(height: 1, color: AppColors.border),
                  _buildActionTile(Icons.notifications_outlined, 'Bildirim Tercihleri', 'Push ve e-posta bildirimleri', _openNotificationSettingsModal),
                  const Divider(height: 1, color: AppColors.border),
                  _buildActionTile(Icons.lock_outline, 'Hesap ve Şifre Ayarları', 'Hesap şifrenizi ve güvenlik tercihlerinizi yenileyin', _openChangePasswordModal),
                  const Divider(height: 1, color: AppColors.border),
                  _buildActionTile(Icons.location_city_outlined, 'Adreslerim & Fatura', 'Teslimat ve fatura adresleri', _openAddressesAndBillingModal),
                  const Divider(height: 1, color: AppColors.border),
                  _buildActionTile(Icons.gavel_outlined, 'KVKK Aydınlatma Metni', 'Kişisel verilerin korunması ve haklarınız', () {
                    _showLegalDialog(
                      '📜 KVKK Aydınlatma Metni',
                      'YedekParçaDeposu A.Ş. olarak 6698 sayılı KVKK uyarınca kişisel verileriniz (Ad, E-posta, Telefon, Konum) ihale ve ödeme süreçlerini yürütmek amacıyla güvenle işlenmektedir.',
                      'https://yedekparcadeposu.com/kvkk/',
                    );
                  }),
                  const Divider(height: 1, color: AppColors.border),
                  _buildActionTile(Icons.security_outlined, 'Gizlilik Politikası', 'Gizlilik şartları ve kullanım kuralları', () {
                    _showLegalDialog(
                      '🛡️ Gizlilik Politikası & Kullanım Şartları',
                      'Kullanıcı verileriniz uçtan uca şifrelenir. Platform kuralları gereği yanıltıcı ilanlar ve sahte teklifler yasaktır.',
                      'https://yedekparcadeposu.com/privacy/',
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 🚪 Çıkış Yap Butonu Card
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.bgCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.neonPink.withValues(alpha: 0.5), width: 1.2),
              ),
              child: ListTile(
                onTap: _showLogoutConfirmationDialog,
                leading: const Icon(Icons.logout, color: AppColors.neonPinkDark, size: 22),
                title: const Text('Çıkış Yap', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.neonPinkDark)),
                subtitle: const Text('Hesabınızdan güvenli şekilde oturumu kapatın', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                trailing: const Icon(Icons.chevron_right, color: AppColors.neonPinkDark),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _openReviewsListModal() {
    final reviews = UserProfileService.currentReviewsList;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.65,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.star, color: Colors.amber, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      'Değerlendirmeler & Yorumlar (${UserProfileService.ratingAvg} ★)',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textMuted),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (reviews.isEmpty)
              const Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.rate_review_outlined, size: 48, color: AppColors.textMuted),
                      SizedBox(height: 12),
                      Text('Henüz değerlendirme yapılmadı.', style: TextStyle(fontSize: 14, color: AppColors.textMuted, fontWeight: FontWeight.bold)),
                      SizedBox(height: 4),
                      Text('Tamamlanan ihaleler sonrasında yorumlar burada görünecektir.', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    ],
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: reviews.length,
                  itemBuilder: (ctx, index) {
                    final r = reviews[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.bgSubtle,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(r['reviewer'] ?? 'Kullanıcı', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.neonCyanDark)),
                              Row(
                                children: [
                                  const Icon(Icons.star, color: Colors.amber, size: 14),
                                  const SizedBox(width: 2),
                                  Text('${r['rating']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(r['comment'] ?? '', style: const TextStyle(fontSize: 12, color: AppColors.textMain)),
                          const SizedBox(height: 4),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(r['date'] ?? '', style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showLegalDialog(String title, String content, String webUrl) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.neonCyanDark, width: 1.5),
        ),
        title: Row(
          children: [
            const Icon(Icons.gavel, color: AppColors.neonCyanDark, size: 22),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15))),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                content,
                style: const TextStyle(color: AppColors.textMain, fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.bgSubtle,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.language, color: AppColors.neonCyan, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Web Adresi: $webUrl',
                        style: const TextStyle(fontSize: 11, color: AppColors.neonCyan, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.neonCyanDark,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Anladım / Kapat', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _openChangePasswordModal() {
    final currentPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.lock_reset, color: AppColors.neonCyanDark, size: 22),
                      SizedBox(width: 8),
                      Text('Hesap ve Şifre Ayarları', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.textMuted),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Mevcut Şifre', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(50, 24),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _openForgotPasswordModal();
                    },
                    child: const Text(
                      'Şifremi Unuttum?',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.neonCyanDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              TextField(
                controller: currentPassCtrl,
                obscureText: obscureCurrent,
                decoration: InputDecoration(
                  hintText: 'Mevcut şifreniz',
                  prefixIcon: const Icon(Icons.lock_outline, color: AppColors.textMuted, size: 18),
                  suffixIcon: IconButton(
                    icon: Icon(obscureCurrent ? Icons.visibility_off : Icons.visibility, color: AppColors.textMuted, size: 18),
                    onPressed: () => setModalState(() => obscureCurrent = !obscureCurrent),
                  ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
              const SizedBox(height: 12),
              const Text('Yeni Şifre', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain)),
              const SizedBox(height: 4),
              TextField(
                controller: newPassCtrl,
                obscureText: obscureNew,
                decoration: InputDecoration(
                  hintText: 'En az 6 karakterli yeni şifre',
                  prefixIcon: const Icon(Icons.lock_reset, color: AppColors.neonCyanDark, size: 18),
                  suffixIcon: IconButton(
                    icon: Icon(obscureNew ? Icons.visibility_off : Icons.visibility, color: AppColors.textMuted, size: 18),
                    onPressed: () => setModalState(() => obscureNew = !obscureNew),
                  ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
              const SizedBox(height: 12),
              const Text('Yeni Şifre (Tekrar)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain)),
              const SizedBox(height: 4),
              TextField(
                controller: confirmPassCtrl,
                obscureText: obscureConfirm,
                decoration: InputDecoration(
                  hintText: 'Yeni şifrenizi tekrar giriniz',
                  prefixIcon: const Icon(Icons.check_circle_outline, color: AppColors.neonCyanDark, size: 18),
                  suffixIcon: IconButton(
                    icon: Icon(obscureConfirm ? Icons.visibility_off : Icons.visibility, color: AppColors.textMuted, size: 18),
                    onPressed: () => setModalState(() => obscureConfirm = !obscureConfirm),
                  ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.neonCyanDark,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    final curr = currentPassCtrl.text.trim();
                    final newP = newPassCtrl.text;
                    final confP = confirmPassCtrl.text;

                    if (curr.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Lütfen mevcut şifrenizi giriniz.'), backgroundColor: AppColors.neonPinkDark),
                      );
                      return;
                    }
                    if (newP.length < 6) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Yeni şifre en az 6 karakter olmalıdır.'), backgroundColor: AppColors.neonPinkDark),
                      );
                      return;
                    }
                    if (newP != confP) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Yeni şifreler eşleşmiyor! Lütfen kontrol ediniz.'), backgroundColor: AppColors.neonPinkDark),
                      );
                      return;
                    }

                    // Save new password locally
                    LocalStorageService.saveLoginCredentials(UserProfileService.currentEmail, newP, true);
                    Navigator.pop(ctx);

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('✅ Şifreniz başarıyla güncellendi! Yeni şifreniz kaydedildi.'),
                        backgroundColor: AppColors.neonGreenDark,
                      ),
                    );
                  },
                  child: const Text('Şifreyi Güncelle & Kaydet', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openForgotPasswordModal() {
    final emailCtrl = TextEditingController(text: UserProfileService.currentEmail);
    final phoneCtrl = TextEditingController(text: UserProfileService.currentPhone);
    final otpCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    
    int currentStep = 1;
    String selectedMethod = 'email';
    bool isSending = false;
    bool obscureNew = true;
    bool obscureConfirm = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.lock_person_outlined, color: AppColors.neonCyanDark, size: 22),
                      SizedBox(width: 8),
                      Text('Şifre Sıfırlama', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.textMuted),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (currentStep == 1) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.bgSubtle,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: AppColors.neonCyanDark, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Mevcut şifrenizi hatırlamıyorsanız, kayıtlı e-posta veya telefonunuza 6 haneli doğrulama kodu göndererek şifrenizi yenileyebilirsiniz.',
                          style: TextStyle(fontSize: 11.5, color: AppColors.textMain, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Doğrulama Kanalı Seçin', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setModalState(() => selectedMethod = 'email'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                          decoration: BoxDecoration(
                            color: selectedMethod == 'email' ? AppColors.neonCyanBg : AppColors.bgSubtle,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selectedMethod == 'email' ? AppColors.neonCyanDark : AppColors.border,
                              width: selectedMethod == 'email' ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.email_outlined, size: 18, color: selectedMethod == 'email' ? AppColors.neonCyanDark : AppColors.textMuted),
                              const SizedBox(width: 6),
                              Text('E-posta ile', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: selectedMethod == 'email' ? AppColors.neonCyanDark : AppColors.textMain)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setModalState(() => selectedMethod = 'sms'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                          decoration: BoxDecoration(
                            color: selectedMethod == 'sms' ? AppColors.neonCyanBg : AppColors.bgSubtle,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selectedMethod == 'sms' ? AppColors.neonCyanDark : AppColors.border,
                              width: selectedMethod == 'sms' ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.sms_outlined, size: 18, color: selectedMethod == 'sms' ? AppColors.neonCyanDark : AppColors.textMuted),
                              const SizedBox(width: 6),
                              Text('SMS ile', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: selectedMethod == 'sms' ? AppColors.neonCyanDark : AppColors.textMain)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (selectedMethod == 'email') ...[
                  const Text('Kayıtlı E-posta Adresi', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      hintText: 'ornek@email.com',
                      prefixIcon: const Icon(Icons.alternate_email, color: AppColors.textMuted, size: 18),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                ] else ...[
                  const Text('Kayıtlı Telefon Numarası', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      hintText: '05XX XXX XX XX',
                      prefixIcon: const Icon(Icons.phone_android, color: AppColors.textMuted, size: 18),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.neonCyanDark,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: isSending
                        ? null
                        : () async {
                            setModalState(() => isSending = true);
                            await Future.delayed(const Duration(milliseconds: 900));
                            setModalState(() {
                              isSending = false;
                              currentStep = 2;
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  selectedMethod == 'email'
                                      ? '📩 6 haneli şifre sıfırlama kodu ${emailCtrl.text.trim()} adresine gönderildi!'
                                      : '📱 6 haneli şifre sıfırlama kodu ${phoneCtrl.text.trim()} numarasına SMS olarak iletildi!',
                                ),
                                backgroundColor: AppColors.neonGreenDark,
                              ),
                            );
                          },
                    child: isSending
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Doğrulama Kodu Gönder', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                  ),
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.neonGreenBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.neonGreen),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline, color: AppColors.neonGreenDark, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          selectedMethod == 'email'
                              ? '${emailCtrl.text.trim()} adresine 6 haneli kod iletildi.'
                              : '${phoneCtrl.text.trim()} numarasına SMS kodu iletildi.',
                          style: const TextStyle(fontSize: 11.5, color: AppColors.neonGreenDark, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text('6 Haneli Doğrulama Kodu', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                const SizedBox(height: 4),
                TextField(
                  controller: otpCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: InputDecoration(
                    hintText: 'Örn: 482910',
                    prefixIcon: const Icon(Icons.pin_outlined, color: AppColors.neonCyanDark, size: 18),
                    counterText: '',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 10),
                const Text('Yeni Şifre', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                const SizedBox(height: 4),
                TextField(
                  controller: newPassCtrl,
                  obscureText: obscureNew,
                  decoration: InputDecoration(
                    hintText: 'En az 6 karakterli yeni şifre',
                    prefixIcon: const Icon(Icons.lock_reset, color: AppColors.neonCyanDark, size: 18),
                    suffixIcon: IconButton(
                      icon: Icon(obscureNew ? Icons.visibility_off : Icons.visibility, color: AppColors.textMuted, size: 18),
                      onPressed: () => setModalState(() => obscureNew = !obscureNew),
                    ),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 10),
                const Text('Yeni Şifre (Tekrar)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                const SizedBox(height: 4),
                TextField(
                  controller: confirmPassCtrl,
                  obscureText: obscureConfirm,
                  decoration: InputDecoration(
                    hintText: 'Yeni şifrenizi tekrar giriniz',
                    prefixIcon: const Icon(Icons.check_circle_outline, color: AppColors.neonCyanDark, size: 18),
                    suffixIcon: IconButton(
                      icon: Icon(obscureConfirm ? Icons.visibility_off : Icons.visibility, color: AppColors.textMuted, size: 18),
                      onPressed: () => setModalState(() => obscureConfirm = !obscureConfirm),
                    ),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.neonGreenDark,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      final otp = otpCtrl.text.trim();
                      final newP = newPassCtrl.text;
                      final confP = confirmPassCtrl.text;

                      if (otp.length < 4) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Lütfen geçerli bir doğrulama kodu giriniz.'), backgroundColor: AppColors.neonPinkDark),
                        );
                        return;
                      }
                      if (newP.length < 6) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Yeni şifre en az 6 karakter olmalıdır.'), backgroundColor: AppColors.neonPinkDark),
                        );
                        return;
                      }
                      if (newP != confP) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Yeni şifreler eşleşmiyor! Lütfen kontrol ediniz.'), backgroundColor: AppColors.neonPinkDark),
                        );
                        return;
                      }

                      // Save new password
                      LocalStorageService.saveLoginCredentials(UserProfileService.currentEmail, newP, true);
                      Navigator.pop(ctx);

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('🎉 Şifreniz başarıyla sıfırlandı ve güncellendi!'),
                          backgroundColor: AppColors.neonGreenDark,
                        ),
                      );
                    },
                    child: const Text('Şifreyi Sıfırla ve Kaydet', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: () => setModalState(() => currentStep = 1),
                    child: const Text('Geri Dön (Kanal Değiştir)', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatBox(String title, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.bgSubtle,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: color),
              textAlign: TextAlign.center,
              maxLines: 1,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: AppColors.textMuted),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionTile(IconData icon, String title, String subtitle, VoidCallback onTap) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: AppColors.neonCyanDark, size: 22),
      title: Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppColors.textMain)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted, size: 18),
    );
  }
}
