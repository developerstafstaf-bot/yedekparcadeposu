import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/constants/app_colors.dart';
import 'data/services/api_service.dart';
import 'data/services/local_storage_service.dart';
import 'data/services/user_profile_service.dart';
import 'presentation/screens/login_screen.dart';
import 'presentation/screens/main_navigation_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalStorageService.init();
  if (UserProfileService.isLoggedIn && UserProfileService.currentEmail.isNotEmpty) {
    ApiService.fetchUserProfileFromBackend(UserProfileService.currentEmail);
  }
  ApiService.fetchAuctions();
  runApp(const YedekParcaApp());
}

class YedekParcaApp extends StatelessWidget {
  const YedekParcaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'YedekParcaDeposu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.bgBody,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.neonCyanDark,
          primary: AppColors.neonCyanDark,
          secondary: AppColors.neonGreenDark,
          surface: AppColors.bgCard,
        ),
        textTheme: GoogleFonts.interTextTheme(Theme.of(context).textTheme),
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.bgCard,
          elevation: 0,
          titleTextStyle: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textMain,
          ),
        ),
      ),
      home: UserProfileService.isLoggedIn ? const MainNavigationScreen() : const LoginScreen(),
    );
  }
}
