import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/services/api_service.dart';
import '../../data/services/local_storage_service.dart';
import '../../data/services/user_profile_service.dart';
import 'main_navigation_screen.dart';
import '../widgets/loading_spinner_widget.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Login Form Controllers (Empty by default for first time login)
  final _loginEmailController = TextEditingController();
  final _loginPasswordController = TextEditingController();
  bool _obscureLoginPassword = true;
  bool _rememberMe = true;

  // Register Form Controllers
  final _regNameController = TextEditingController();
  final _regEmailController = TextEditingController();
  final _regPhoneController = TextEditingController();
  final _regPasswordController = TextEditingController();
  bool _obscureRegPassword = true;

  @override
  void initState() {
    super.initState();
    final bool hasSavedCredentials = LocalStorageService.savedRememberedEmail.isNotEmpty;
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: hasSavedCredentials ? 0 : 1,
    );
    if (hasSavedCredentials) {
      _loginEmailController.text = LocalStorageService.savedRememberedEmail;
      _loginPasswordController.text = LocalStorageService.savedRememberedPassword;
      _rememberMe = LocalStorageService.savedRememberMeChoice;
    }
    _loadBackendLogo();
  }

  Future<void> _loadBackendLogo() async {
    await ApiService.fetchSystemSettings();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    _regNameController.dispose();
    _regEmailController.dispose();
    _regPhoneController.dispose();
    _regPasswordController.dispose();
    super.dispose();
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

  Future<void> _handleLogin() async {
    final inputVal = _loginEmailController.text.trim();
    final password = _loginPasswordController.text.trim();

    if (inputVal.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen e-posta / telefon ve şifrenizi giriniz.'),
          backgroundColor: AppColors.neonPinkDark,
        ),
      );
      return;
    }

    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hatalı şifre! Şifreniz en az 6 karakter olmalıdır.'),
          backgroundColor: AppColors.neonPinkDark,
        ),
      );
      return;
    }

    bool isEmail = inputVal.contains('@');
    bool isPhone = false;
    String cleanPhone = '';

    if (isEmail) {
      if (!inputVal.contains('.')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lütfen geçerli bir e-posta adresi giriniz (Örn: ahmet@ornek.com).'),
            backgroundColor: AppColors.neonPinkDark,
          ),
        );
        return;
      }
    } else {
      cleanPhone = inputVal.replaceAll(RegExp(r'\D'), '');
      if (cleanPhone.startsWith('0')) {
        cleanPhone = cleanPhone.substring(1);
      }
      if (cleanPhone.length == 10 && cleanPhone.startsWith('5')) {
        isPhone = true;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lütfen geçerli bir e-posta adresi veya 10 haneli cep telefonu giriniz (Örn: 5351234567).'),
            backgroundColor: AppColors.neonPinkDark,
          ),
        );
        return;
      }
    }

    LoadingOverlay.show(context, message: 'Giriş Yapılıyor & Doğrulanıyor...');
    await Future.delayed(const Duration(milliseconds: 500));

    final foundUser = UserProfileService.findUserByEmailOrPhone(inputVal);

    if (foundUser == null) {
      if (mounted) LoadingOverlay.hide(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ Giriş başarısız! E-posta adresi veya telefon numarası sistemde bulunamadı. Lütfen bilgilerinizi kontrol ediniz veya kayıt olunuz.'),
          backgroundColor: AppColors.neonPinkDark,
        ),
      );
      return;
    }

    final expectedPassword = foundUser['password'] ?? '';
    if (password != expectedPassword) {
      if (mounted) LoadingOverlay.hide(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ Hatalı şifre! Girilen şifre kayıtlı hesapla uyuşmuyor.'),
          backgroundColor: AppColors.neonPinkDark,
        ),
      );
      return;
    }

    final userEmail = foundUser['email'] ?? inputVal;
    final userPhone = foundUser['phone'] ?? '+90 (535) 123 45 67';
    final formattedName = foundUser['name'] ?? inputVal;
    final company = foundUser['company'] ?? 'Kayıtlı Üye';

    if (_rememberMe) {
      LocalStorageService.saveLoginCredentials(userEmail, password, true);
    } else {
      LocalStorageService.saveLoginCredentials('', '', false);
    }

    final bool userIsVerified = (foundUser['isVerified'] == 'true');

    final userId = foundUser['userId'];

    final bool isStaffAdmin = UserProfileService.explicitAdminEmails.contains(userEmail.toLowerCase().trim()) || userEmail.toLowerCase().trim().startsWith('admin@');

    UserProfileService.setUser(
      userId: userId,
      name: formattedName,
      email: userEmail,
      phone: userPhone,
      company: company,
      isVerified: userIsVerified,
      adminFlag: isStaffAdmin,
    );

    await LocalStorageService.loadUserAuctions();
    await ApiService.fetchUserProfileFromBackend(userEmail);
    await ApiService.fetchAuctions();

    if (mounted) LoadingOverlay.hide(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isStaffAdmin
              ? '👑 Hoş geldiniz Sayın Yönetici ($formattedName)! Executive Admin ve Uyuşmazlık Masası aktif.'
              : 'Hoş geldiniz $formattedName! Oturum başarıyla açıldı.',
        ),
        backgroundColor: isStaffAdmin ? Colors.amber.shade800 : AppColors.neonGreenDark,
        duration: const Duration(seconds: 3),
      ),
    );

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
      (route) => false,
    );
  }

  Future<void> _handleRegister() async {
    if (_regNameController.text.isEmpty || _regEmailController.text.isEmpty || _regPasswordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen gerekli tüm kayıt bilgilerini doldurunuz.'),
          backgroundColor: AppColors.neonPinkDark,
        ),
      );
      return;
    }

    String phoneRaw = _regPhoneController.text.trim().replaceAll(RegExp(r'\D'), '');
    if (phoneRaw.startsWith('0')) {
      phoneRaw = phoneRaw.substring(1);
    }

    if (phoneRaw.length != 10 || !phoneRaw.startsWith('5')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen cep telefonunuzu başında 0 olmadan 10 hane olarak giriniz (Örn: 5351234567).'),
          backgroundColor: AppColors.neonPinkDark,
        ),
      );
      return;
    }

    final newName = _regNameController.text.trim();
    final newEmail = _regEmailController.text.trim();
    final newPassword = _regPasswordController.text;
    final newPhone = '+90 $phoneRaw';

    LoadingOverlay.show(context, message: 'Yeni Hesap Oluşturuluyor...');

    UserProfileService.registerUser(
      name: newName,
      email: newEmail,
      phone: newPhone,
      password: newPassword,
      company: 'Yeni Katılan Üye',
    );

    UserProfileService.setUser(
      name: newName,
      email: newEmail,
      phone: newPhone,
      company: 'Yeni Katılan Üye',
      isVerified: false,
      rating: 0.0,
      reviews: 0,
      transactions: 0,
    );

    await ApiService.registerUserOnBackend(
      name: newName,
      email: newEmail,
      phone: newPhone,
      password: newPassword,
    );
    await ApiService.fetchAuctions();

    if (mounted) LoadingOverlay.hide(context);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Sayın $newName, hesabınız başarıyla oluşturuldu! Hoş geldiniz.'),
        backgroundColor: AppColors.neonGreenDark,
      ),
    );

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBody,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              const SizedBox(height: 20),

              // Logo & App Header
              Center(
                child: Column(
                  children: [
                    _buildLogoWidget(),
                    Transform.translate(
                      offset: const Offset(0, -10),
                      child: const Text(
                        'İhale Usulü Otomotiv Yedek Parça Pazaryeri',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.neonCyanDark,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Login / Register Tab Controller Container
              Container(
                decoration: BoxDecoration(
                  color: AppColors.bgCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    TabBar(
                      controller: _tabController,
                      indicatorColor: AppColors.neonCyanDark,
                      indicatorWeight: 3,
                      labelColor: AppColors.neonCyanDark,
                      unselectedLabelColor: AppColors.textMuted,
                      labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      tabs: const [
                        Tab(text: 'Giriş Yap'),
                        Tab(text: 'Kayıt Ol'),
                      ],
                    ),
                    SizedBox(
                      height: 480,
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          // 1. GİRİŞ YAP TAB
                          Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('E-posta veya Cep Telefonu Numarası', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: _loginEmailController,
                                  keyboardType: TextInputType.emailAddress,
                                  decoration: InputDecoration(
                                    hintText: 'ahmet@ornek.com veya 5351234567',
                                    prefixIcon: const Icon(Icons.person_outline, color: AppColors.neonCyanDark),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                  ),
                                  onChanged: (val) {
                                    if (val.startsWith('0') && !val.contains('@')) {
                                      _loginEmailController.text = val.substring(1);
                                      _loginEmailController.selection = TextSelection.fromPosition(TextPosition(offset: _loginEmailController.text.length));
                                    }
                                  },
                                ),
                                const SizedBox(height: 16),

                                const Text('Şifre', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: _loginPasswordController,
                                  obscureText: _obscureLoginPassword,
                                  decoration: InputDecoration(
                                    hintText: '••••••••',
                                    prefixIcon: const Icon(Icons.lock_outline, color: AppColors.neonCyanDark),
                                    suffixIcon: IconButton(
                                      icon: Icon(_obscureLoginPassword ? Icons.visibility_off : Icons.visibility, color: AppColors.textMuted),
                                      onPressed: () => setState(() => _obscureLoginPassword = !_obscureLoginPassword),
                                    ),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                  ),
                                ),
                                const SizedBox(height: 8),

                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Checkbox(
                                          value: _rememberMe,
                                          activeColor: AppColors.neonCyanDark,
                                          onChanged: (val) => setState(() => _rememberMe = val!),
                                        ),
                                        const Text('Beni Hatırla', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                                      ],
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Şifre sıfırlama e-postası adresinize gönderildi.')),
                                        );
                                      },
                                      child: const Text('Şifremi Unuttum?', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.neonCyanDark)),
                                    ),
                                  ],
                                ),
                                const Spacer(),

                                SizedBox(
                                  width: double.infinity,
                                  height: 48,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.neonCyanDark,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      elevation: 2,
                                    ),
                                    onPressed: _handleLogin,
                                    child: const Text('Giriş Yap ve Başla', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // 2. KAYIT OL TAB
                          Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Ad Soyad / Firma Adı', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  TextField(
                                    controller: _regNameController,
                                    decoration: InputDecoration(
                                      hintText: 'Ahmet Yılmaz veya Yılmaz Oto',
                                      prefixIcon: const Icon(Icons.person_outline, color: AppColors.neonCyanDark),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                    ),
                                  ),
                                  const SizedBox(height: 12),

                                  const Text('E-posta Adresi', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  TextField(
                                    controller: _regEmailController,
                                    keyboardType: TextInputType.emailAddress,
                                    decoration: InputDecoration(
                                      hintText: 'ahmet@ornek.com',
                                      prefixIcon: const Icon(Icons.email_outlined, color: AppColors.neonCyanDark),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                    ),
                                  ),
                                  const SizedBox(height: 12),

                                  const Text('Cep Telefonu Numarası (Başına 0 Koymadan)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  TextField(
                                    controller: _regPhoneController,
                                    keyboardType: TextInputType.phone,
                                    maxLength: 10,
                                    decoration: InputDecoration(
                                      hintText: '5XX XXX XX XX (Başına 0 Koymayın)',
                                      prefixIcon: const Icon(Icons.phone_android_outlined, color: AppColors.neonCyanDark),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                      counterText: '',
                                    ),
                                    onChanged: (val) {
                                      if (val.startsWith('0')) {
                                        _regPhoneController.text = val.substring(1);
                                        _regPhoneController.selection = TextSelection.fromPosition(TextPosition(offset: _regPhoneController.text.length));
                                      }
                                    },
                                  ),
                                  const SizedBox(height: 12),

                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppColors.neonCyanBg,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: AppColors.neonCyan),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(Icons.stars, color: AppColors.neonCyanDark, size: 18),
                                        SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Tek hesap ile hem ihale açıp parça alabilir, hem de teklif verip parça satabilirsiniz.',
                                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.textMain),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),

                                  const Text('Parola', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  TextField(
                                    controller: _regPasswordController,
                                    obscureText: _obscureRegPassword,
                                    decoration: InputDecoration(
                                      hintText: 'En az 6 karakter',
                                      prefixIcon: const Icon(Icons.lock_outline, color: AppColors.neonCyanDark),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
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
                                      onPressed: _handleRegister,
                                      child: const Text('Üye Ol ve Giriş Yap', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                                    ),
                                  ),
                                  const SizedBox(height: 10),

                                  Center(
                                    child: Wrap(
                                      alignment: WrapAlignment.center,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        const Text(
                                          'Kayıt olarak ',
                                          style: TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                                        ),
                                        GestureDetector(
                                          onTap: () => _showLegalDialog(
                                            '📜 KVKK Aydınlatma Metni',
                                            'YedekParçaDeposu A.Ş. olarak 6698 sayılı KVKK uyarınca kişisel verileriniz (Ad, E-posta, Telefon, Konum) ihale ve ödeme süreçlerini yürütmek amacıyla güvenle işlenmektedir.',
                                            'https://yedekparcadeposu.com/kvkk/',
                                          ),
                                          child: const Text(
                                            'KVKK Aydınlatma Metni',
                                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.neonCyanDark, decoration: TextDecoration.underline),
                                          ),
                                        ),
                                        const Text(
                                          ' ve ',
                                          style: TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                                        ),
                                        GestureDetector(
                                          onTap: () => _showLegalDialog(
                                            '🛡️ Gizlilik Politikası & Kullanım Şartları',
                                            'Kullanıcı verileriniz uçtan uca şifrelenir. Platform kuralları gereği yanıltıcı ilanlar ve sahte teklifler yasaktır.',
                                            'https://yedekparcadeposu.com/privacy/',
                                          ),
                                          child: const Text(
                                            'Gizlilik Politikası',
                                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.neonCyanDark, decoration: TextDecoration.underline),
                                          ),
                                        ),
                                        const Text(
                                          '\'nı kabul etmiş olursunuz.',
                                          style: TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogoWidget() {
    Widget logoChild;
    final localBackendLogo = LocalStorageService.localBackendLogoFile;

    if (localBackendLogo != null) {
      logoChild = Image.file(
        localBackendLogo,
        height: 110,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => _buildNetworkOrAssetLogo(),
      );
    } else {
      logoChild = _buildNetworkOrAssetLogo();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.neonCyan.withValues(alpha: 0.12),
            blurRadius: 18,
            spreadRadius: 2,
          ),
        ],
      ),
      child: logoChild,
    );
  }

  Widget _buildNetworkOrAssetLogo() {
    if (ApiService.customLogoUrl != null && ApiService.customLogoUrl!.isNotEmpty) {
      return Image.network(
        ApiService.customLogoUrl!,
        height: 110,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => _buildAssetOrVectorLogo(),
      );
    }
    return _buildAssetOrVectorLogo();
  }

  Widget _buildAssetOrVectorLogo() {
    return Image.asset(
      'assets/mobil.png',
      height: 110,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.bgDarkHeader,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.neonCyan, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: AppColors.neonCyan.withValues(alpha: 0.2),
                blurRadius: 12,
                spreadRadius: 2,
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.directions_car, color: AppColors.neonGreen, size: 28),
              SizedBox(width: 8),
              Text(
                'YedekParçaDeposu',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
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
