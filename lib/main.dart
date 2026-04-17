import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const HebWordsFinder());
}

class HebWordsFinder extends StatelessWidget {
  const HebWordsFinder({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: MaterialApp(
        title: 'מוצא מילים',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF1565C0),
            brightness: Brightness.light,
          ),
          useMaterial3: true,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
