import 'package:material_ui/material_ui.dart';

import 'screens/login_screen.dart';
import 'screens/products_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  String? token;
  String? username;

  void onLoginSuccess(String t, String u) {
    setState(() {
      token = t;
      username = u;
    });
  }

  void logout() {
    setState(() {
      token = null;
      username = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: token == null
          ? LoginScreen(onLoginSuccess: onLoginSuccess)
          : ProductsScreen(
              token: token!,
              username: username!,
              onLogout: logout,
            ),
    );
  }
}
