import 'package:flutter/material.dart';
import 'package:invoice_generator/screens/home_screen.dart';
import 'package:invoice_generator/theme/app_theme.dart';

void main() => runApp(const InvoiceApp());

class InvoiceApp extends StatelessWidget {
  const InvoiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Invoice Generator',
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      home: const HomeScreen(),
    );
  }
}