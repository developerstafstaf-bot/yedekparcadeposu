import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/brand_image_archive.dart';
import '../../data/models/auction_model.dart';
import '../../data/repositories/mock_auction_repository.dart';
import '../../data/services/api_service.dart';
import '../../data/services/local_storage_service.dart';
import '../../data/services/notification_service.dart';
import '../../data/services/user_profile_service.dart';
import 'profile_screen.dart';

class CreateAuctionScreen extends StatefulWidget {
  final VoidCallback? onAuctionCreated;
  const CreateAuctionScreen({super.key, this.onAuctionCreated});

  @override
  State<CreateAuctionScreen> createState() => _CreateAuctionScreenState();
}

class _CreateAuctionScreenState extends State<CreateAuctionScreen> {
  final _titleController = TextEditingController();
  final _modelController = TextEditingController();
  final _yearController = TextEditingController();
  final _districtController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _brand = 'Renault';
  String _category = 'Kaporta';
  String _city = 'İstanbul';
  int _durationHours = 72;
  bool _acceptNewPart = true;
  bool _acceptUsedPart = true;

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

  static const List<String> _carBrandsInTurkey = [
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
    'Diğer Marka',
  ];

  bool _hasCustomCarImage = false;
  String _carImagePreview = '';
  String _partImagePreview = 'https://images.unsplash.com/photo-1600792880447-9f7959074092?auto=format&fit=crop&w=600&q=80';

  @override
  void initState() {
    super.initState();
    _carImagePreview = BrandImageArchive.getCarImageForBrand(_brand);
    if (UserProfileService.currentCity.isNotEmpty && _citiesInTurkey.contains(UserProfileService.currentCity)) {
      _city = UserProfileService.currentCity;
    }
    if (UserProfileService.currentDistrict.isNotEmpty) {
      _districtController.text = UserProfileService.currentDistrict;
    }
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
            Text('Konum Bilgisi Zorunludur', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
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

  Future<void> _submitAuction() async {
    if (!UserProfileService.hasValidIban()) {
      _showIbanRequiredDialog('İhale yayınlayabilmek');
      return;
    }

    if (!UserProfileService.hasLocationInfo()) {
      _showLocationRequiredDialog('İhale yayınlayabilmek');
      return;
    }

    if (_titleController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen gerekli tüm alanları doldurunuz.'),
          backgroundColor: AppColors.neonPinkDark,
        ),
      );
      return;
    }

    final carImg = _hasCustomCarImage && _carImagePreview.isNotEmpty
        ? _carImagePreview
        : BrandImageArchive.getCarImageForBrand(_brand);
    final partImg = _partImagePreview;

    String pref = 'HER_IKISI';
    if (_acceptNewPart && !_acceptUsedPart) {
      pref = 'SIFIR';
    } else if (!_acceptNewPart && _acceptUsedPart) {
      pref = 'IKINCI_EL';
    }

    final newAuc = AuctionModel(
      id: 'auc-${DateTime.now().millisecondsSinceEpoch}',
      title: _titleController.text,
      brand: _brand,
      modelName: _modelController.text.isEmpty ? 'Model' : _modelController.text,
      year: int.tryParse(_yearController.text) ?? 2020,
      category: _category,
      city: _city,
      district: _districtController.text.trim().isEmpty ? 'Merkez' : _districtController.text.trim(),
      owner: UserProfileService.currentUserName.trim().isNotEmpty
          ? UserProfileService.currentUserName.trim()
          : UserProfileService.currentEmail.trim(),
      ownerId: UserProfileService.currentEmail.trim().isNotEmpty
          ? UserProfileService.currentEmail.trim()
          : UserProfileService.currentUserId,
      status: 'ACTIVE',
      image: carImg,
      partImage: partImg,
      description: _descriptionController.text.isEmpty ? 'Satıcıdan yedek parça tanımı.' : _descriptionController.text,
      expiresAt: DateTime.now().add(Duration(hours: _durationHours)),
      partConditionPreference: pref,
      bids: [],
    );

    MockAuctionRepository.userCreatedAuctions.insert(0, newAuc);
    await LocalStorageService.saveUserAuctions();
    await ApiService.createAuction(newAuc);

    NotificationService.addNotification(
      title: '📢 İhaleniz Başarıyla Yayınlandı!',
      body: '"${newAuc.title}" ihaleniz yayına alındı. Satıcılardan teklifler toplanıyor.',
      recipient: UserProfileService.currentEmail,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Yeni ihaleniz fotoğraflarıyla birlikte başarıyla oluşturuldu!'),
        backgroundColor: AppColors.neonGreenDark,
      ),
    );

    _titleController.clear();
    _modelController.clear();
    _yearController.clear();
    _districtController.clear();
    _descriptionController.clear();

    if (widget.onAuctionCreated != null) {
      widget.onAuctionCreated!();
    }
  }

  void _pickSampleImage(bool isCar) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isCar ? 'Araç Fotoğrafı Yükleme / Seçme' : 'Yedek Parça Fotoğrafı Yükleme / Seçme',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textMain),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: AppColors.neonCyanDark),
                title: const Text('Kameradan Fotoğraf Çek'),
                subtitle: const Text('Cihaz kamerasını açar'),
                onTap: () {
                  if (isCar) setState(() => _hasCustomCarImage = true);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Kamera simüle edildi. Fotoğraf yüklendi!')),
                  );
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.photo_library, color: AppColors.neonGreenDark),
                title: const Text('Galeriden Fotoğraf Seç'),
                subtitle: const Text('Cihaz galerisinden görsel seçer'),
                onTap: () {
                  if (isCar) setState(() => _hasCustomCarImage = true);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Galeri simüle edildi. Görsel eklendi!')),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBody,
      appBar: AppBar(
        backgroundColor: AppColors.bgCard,
        elevation: 0,
        title: const Text(
          'Yeni İhale Oluştur',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.textMain),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.bgCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Konum (İl / Şehir)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: _city,
                          isExpanded: true,
                          menuMaxHeight: 300,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                            prefixIcon: const Icon(Icons.location_on_outlined, color: AppColors.neonCyanDark, size: 20),
                          ),
                          items: _citiesInTurkey
                              .map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 12.5))))
                              .toList(),
                          onChanged: (val) => setState(() => _city = val!),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('İlçe', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _districtController,
                          decoration: InputDecoration(
                            hintText: 'Örn: Kadıköy, Ostim...',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Marka', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: _brand,
                          isExpanded: true,
                          menuMaxHeight: 320,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                            prefixIcon: const Icon(Icons.directions_car_outlined, color: AppColors.neonCyanDark, size: 20),
                          ),
                          items: _carBrandsInTurkey
                              .map((brand) => DropdownMenuItem(value: brand, child: Text(brand, style: const TextStyle(fontSize: 12.5))))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _brand = val;
                                if (!_hasCustomCarImage) {
                                  _carImagePreview = BrandImageArchive.getCarImageForBrand(_brand);
                                }
                              });
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Model Yılı', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _yearController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            hintText: '2018',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                            prefixIcon: const Icon(Icons.calendar_today_outlined, color: AppColors.neonCyanDark, size: 18),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              const Text('Parça Kategorisi', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                items: ['Kaporta', 'Motor', 'Şanzıman', 'Fren', 'Elektrik', 'İç Aksam', 'Diğer']
                    .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                    .toList(),
                onChanged: (val) => setState(() => _category = val!),
              ),
              const SizedBox(height: 16),

              const Text('Kabul Edilen Parça Durumu (İkisi de Seçilebilir)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.bgSubtle,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.neonCyan.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: CheckboxListTile(
                        value: _acceptNewPart,
                        dense: true,
                        activeColor: AppColors.neonCyanDark,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('✨ Sıfır Parça', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                        onChanged: (val) {
                          if (val != null) {
                            if (!val && !_acceptUsedPart) return;
                            setState(() => _acceptNewPart = val);
                          }
                        },
                      ),
                    ),
                    Expanded(
                      child: CheckboxListTile(
                        value: _acceptUsedPart,
                        dense: true,
                        activeColor: AppColors.neonCyanDark,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('♻️ İkinci El / Çıkma', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                        onChanged: (val) {
                          if (val != null) {
                            if (!val && !_acceptNewPart) return;
                            setState(() => _acceptUsedPart = val);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              const Text('Parça Adı (İhale Başlığı)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              TextField(
                controller: _titleController,
                keyboardType: TextInputType.text,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Örn: Sol Ön Çamurluk, Turbo Şarj, M Tech Ön Tampon Komple...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  prefixIcon: const Icon(Icons.build_outlined, color: AppColors.neonCyanDark, size: 20),
                ),
              ),
              const SizedBox(height: 16),

              const Text('İhale Yayın Süresi (Teklif Alma)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              DropdownButtonFormField<int>(
                initialValue: _durationHours,
                isExpanded: true,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  prefixIcon: const Icon(Icons.timer_outlined, color: AppColors.neonCyanDark, size: 20),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
                items: const [
                  DropdownMenuItem(value: 24, child: Text('1 Gün (Hızlı İhale)', style: TextStyle(fontSize: 12.5))),
                  DropdownMenuItem(value: 48, child: Text('2 Gün', style: TextStyle(fontSize: 12.5))),
                  DropdownMenuItem(value: 72, child: Text('3 Gün (Standart)', style: TextStyle(fontSize: 12.5))),
                  DropdownMenuItem(value: 120, child: Text('5 Gün', style: TextStyle(fontSize: 12.5))),
                  DropdownMenuItem(value: 168, child: Text('7 Gün (1 Hafta)', style: TextStyle(fontSize: 12.5))),
                  DropdownMenuItem(value: 720, child: Text('1 Ay (30 Gün - Uzun Süreli)', style: TextStyle(fontSize: 12.5))),
                ],
                onChanged: (val) => setState(() => _durationHours = val!),
              ),
              const SizedBox(height: 16),

              // Photo Upload Section
              const Text('Fotoğraf Yükleme', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.neonCyanDark)),
              const SizedBox(height: 4),
              const Text('Alıcıların ihaleyi incelemesi için Araç ve Parça görsellerini ekleyiniz.', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
              const SizedBox(height: 12),

              Row(
                children: [
                  // Car Image Picker Card
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _pickSampleImage(true),
                      child: Container(
                        height: 120,
                        decoration: BoxDecoration(
                          color: AppColors.bgSubtle,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.neonCyan, width: 1.5),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.add_a_photo, color: AppColors.neonCyanDark, size: 28),
                            const SizedBox(height: 6),
                            const Text('🚗 Araç Fotoğrafı', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                            const SizedBox(height: 2),
                            const Text('Yükle / Seç', style: TextStyle(fontSize: 10, color: AppColors.neonCyanDark)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Spare Part Image Picker Card
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _pickSampleImage(false),
                      child: Container(
                        height: 120,
                        decoration: BoxDecoration(
                          color: AppColors.bgSubtle,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.neonGreen, width: 1.5),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.build_circle_outlined, color: AppColors.neonGreenDark, size: 28),
                            const SizedBox(height: 6),
                            const Text('⚙️ Parça Fotoğrafı', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                            const SizedBox(height: 2),
                            const Text('Yükle / Seç', style: TextStyle(fontSize: 10, color: AppColors.neonGreenDark)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              const Text('Detaylı Açıklama', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              TextField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Parça durumu, OEM kodu, uyumluluk...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _submitAuction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.bgDarkHeader,
                    foregroundColor: AppColors.neonGreen,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    side: const BorderSide(color: AppColors.neonGreen, width: 2),
                  ),
                  icon: const Icon(Icons.gavel, color: AppColors.neonGreen),
                  label: const Text('İhaleyi Yayına Al', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
