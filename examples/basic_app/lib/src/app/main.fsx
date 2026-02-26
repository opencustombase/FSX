@import 'package:flutter/material.dart';
@import '../pages/home/home_page.fsx' as HomePage;
@import '../pages/auth/login_page.fsx' as LoginPage;
@import '../pages/dashboard/dashboard_page.fsx' as DashboardPage;

@code {
final appTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF0F172A),
    brightness: Brightness.light,
  ),
  scaffoldBackgroundColor: const Color(0xFFF8FAFC),
  appBarTheme: const AppBarTheme(
    centerTitle: false,
    elevation: 0,
    backgroundColor: Color(0xFFF8FAFC),
    foregroundColor: Color(0xFF0F172A),
    titleTextStyle: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      color: Color(0xFF0F172A),
    ),
  ),
  cardTheme: CardThemeData(
    color: Colors.white,
    elevation: 1.5,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    isDense: true,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Color(0xFF0F172A), width: 1.4),
    ),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      minimumSize: const Size.fromHeight(46),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      textStyle: const TextStyle(fontWeight: FontWeight.w600),
    ),
  ),
);

final routes = <String, WidgetBuilder>{
  '/home': (_) => Scaffold(
        appBar: AppBar(title: const Text('Home')),
        body: HomePage(),
      ),
  '/login': (_) => Scaffold(
        appBar: AppBar(title: const Text('Login')),
        body: LoginPage(),
      ),
  '/main': (_) => Scaffold(
        appBar: AppBar(title: const Text('Main')),
        body: DashboardPage(),
      ),
};
}
<MaterialApp
  debugShowCheckedModeBanner={false}
  theme={appTheme}
  initialRoute="/home"
  routes={routes}
></MaterialApp>
