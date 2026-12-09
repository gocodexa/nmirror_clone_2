import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../ads/ad_manager.dart';
import '../screens/app_start_gate.dart';
import 'package:provider/provider.dart';
import 'logic/profile_provider.dart';
import 'repository/api_repo.dart';
import 'repository/data_provider.dart';
import 'repository/reels_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MobileAds.instance.initialize();
  AdManager.instance.init();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  runApp(const MovieApp());
}

class MovieApp extends StatelessWidget {
  const MovieApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => HitvProvider(repository: HitvRepository()),
        ),
        ChangeNotifierProvider(
          create: (_) => MovieProfileProvider(),
        ),
        ChangeNotifierProvider<ReelsProvider>(
          lazy: false, // create at app start to check cache and load/fetch immediately
          create: (_) => ReelsProvider(),
        ),
      ],
      child: MaterialApp(
        title: 'N-mirror Movie Hub',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.dark,
        theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: const Color(0xFF111216),
          primaryColor: const Color(0xFF00D26A),
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF00D26A),
            secondary: Color(0xFFE50914),
            surface: Color(0xFF1A1C24),
          ),
          splashColor: const Color(0xFF00D26A).withOpacity(0.1),
          highlightColor: Colors.transparent,
        ),
        home: const EntryGateScreen(),
      ),
    );
  }
}
