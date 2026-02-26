@import 'package:flutter/material.dart';
@import '../pages/home/home_page.fsx' as HomePage;
@import '../pages/auth/login_page.fsx' as LoginPage;

@code {
final routes = <String, WidgetBuilder>{
  '/home': (_) => HomePage(),
  '/login': (_) => LoginPage(),
};
}

<MaterialApp
  debugShowCheckedModeBanner={false}
  initialRoute="/home"
  routes={routes}
></MaterialApp>
