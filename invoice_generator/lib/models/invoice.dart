import 'package:invoice_generator/models/business_info.dart';
import 'package:invoice_generator/models/invoice_item.dart';

class Invoice {
  final String id;
  final BusinessInfo business;
  final String retailerName;
  final String retailerPhone;
  final String retailerAddress;
  final List<InvoiceItem> items;
  final DateTime date;

  const Invoice({
    required this.id,
    required this.business,
    required this.retailerName,
    required this.retailerPhone,
    required this.retailerAddress,
    required this.items,
    required this.date,
  });

  double get subtotal => items.fold(0, (s, i) => s + i.total);
  double get tax => subtotal * 0.18; // 18% GST
  double get grandTotal => subtotal + tax;
}