import 'package:flutter/material.dart';
import 'package:linkup/ui/screens/home/home_screen.dart';
import 'package:linkup/ui/screens/nearby_devices_screen.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'bluetooth/manager/bluetooth_manager.dart';


final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Init Hive and open boxes
  await Hive.initFlutter();
  await Hive.openBox('messages'); // messages per deviceId (List<String>)
  await Hive.openBox('handshaken_devices'); // storing basic device info

  runApp(const LinkUpApp());
}

class LinkUpApp extends StatelessWidget {
  const LinkUpApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => BluetoothManager()..initHive(), // initialize manager & load stored devices
      child: MaterialApp(
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        title: 'LinkUp 2.0',
        theme: ThemeData(primarySwatch: Colors.green),
        home: const MainScreen(),
        routes: {
          // route helper for named navigation if you want to use pushNamed
          '/bluetooth': (_) => const NearbyDevicesScreen(),
        },
      ),
    );
  }
}

/// MainScreen: Bottom navigation between Home and Nearby
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    HomeScreen(),
    NearbyDevicesScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.devices), label: 'Nearby'),
        ],
      ),
    );
  }
}
