import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:invoice_generator/models/invoice_item.dart';

class ItemTile extends StatelessWidget {
  final InvoiceItem item;
  final int index;
  final VoidCallback onDelete;

  const ItemTile({
    super.key,
    required this.item,
    required this.index,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final currency =
    NumberFormat.currency(locale: 'en_IN', symbol: '₹');

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: cs.primaryContainer,
          child: Text(
            '${index + 1}',
            style: TextStyle(
                color: cs.onPrimaryContainer, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(item.description,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
            '${item.quantity} × ${currency.format(item.unitPrice)}',
            style: TextStyle(fontSize: 12, color: cs.outline)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              currency.format(item.total),
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: cs.primary, fontSize: 14),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: onDelete,
              color: cs.error,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}