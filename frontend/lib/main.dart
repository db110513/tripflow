import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/trip_provider.dart';
import 'screens/login_screen.dart';
import 'screens/trips_screen.dart';

void main() {
  FlutterError.onError = (FlutterErrorDetails details) {
    debugPrint('=== FLUTTER ERROR ===');
    debugPrint(details.exceptionAsString());
    if (details.stack != null) {
      debugPrint(details.stack.toString());
    }
    FlutterError.presentError(details);
  };

  runApp(const TripFlowApp());
}

class TripFlowApp extends StatefulWidget {
  const TripFlowApp({super.key});

  @override
  State<TripFlowApp> createState() => _TripFlowAppState();
}

class _TripFlowAppState extends State<TripFlowApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final AuthProvider _authProvider = AuthProvider();
  final TripProvider _tripProvider = TripProvider();

  @override
  void dispose() {
    _authProvider.dispose();
    _tripProvider.dispose();
    super.dispose();
  }

  void _handleAuthSuccess() {
    debugPrint(
      'Auth success. Token present: ${_authProvider.token != null && _authProvider.token!.isNotEmpty}, '
      'isAdmin: ${_authProvider.isAdmin}',
    );
    _tripProvider.fetchTrips(token: _authProvider.token);
    _navigatorKey.currentState?.pushReplacement(
      MaterialPageRoute(
        builder: (_) => TripsScreen(
          authProvider: _authProvider,
          tripProvider: _tripProvider,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: _authProvider),
        ChangeNotifierProvider<TripProvider>.value(value: _tripProvider),
      ],
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        title: 'TripFlow',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
          useMaterial3: true,
        ),
        home: LoginScreen(
          authProvider: _authProvider,
          onLoginSuccess: _handleAuthSuccess,
        ),
      ),
    );
  }
}