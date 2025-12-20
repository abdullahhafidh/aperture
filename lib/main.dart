import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:aperture/providers/domain_provider.dart';
import 'package:aperture/providers/api_provider.dart';
import 'package:aperture/services/database_service.dart';
import 'package:aperture/screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize database (only for non-web platforms)
  final databaseService = DatabaseService();
  try {
    await databaseService.initDatabase();
  } catch (e) {
    // Web platform - database will use shared_preferences
    // ignore: avoid_print
    print('Database initialization skipped on web: $e');
  }
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DomainProvider()),
        ChangeNotifierProvider(create: (_) => ApiProvider()),
      ],
      child: MaterialApp(
        title: 'Aperture - API Manager',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
        ),
        home: const HomeScreen(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

