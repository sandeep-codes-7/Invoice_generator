import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import 'package:invoice_generator/models/business_info.dart';
import 'package:invoice_generator/models/invoice.dart';
import 'package:invoice_generator/models/invoice_item.dart';
import 'package:invoice_generator/services/pdf_service.dart';
import 'package:invoice_generator/widgets/add_item_sheet.dart';
import 'package:invoice_generator/widgets/item_tile.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Retailer info controllers
  final _retailerNameCtrl = TextEditingController();
  final _retailerPhoneCtrl = TextEditingController();
  final _retailerAddressCtrl = TextEditingController();

  final List<InvoiceItem> _items = [];
  bool _loading = false;

  final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹');

  @override
  void dispose() {
    _retailerNameCtrl.dispose();
    _retailerPhoneCtrl.dispose();
    _retailerAddressCtrl.dispose();
    super.dispose();
  }

  // ── Build Invoice ───────────────────────────────────────────────────────
  Invoice _buildInvoice() => Invoice(
    id: const Uuid().v4().substring(0, 8).toUpperCase(),
    business: kBusinessInfo,
    retailerName: _retailerNameCtrl.text.trim().isEmpty
        ? 'Walk-in Customer'
        : _retailerNameCtrl.text.trim(),
    retailerPhone: _retailerPhoneCtrl.text.trim(),
    retailerAddress: _retailerAddressCtrl.text.trim(),
    items: List.unmodifiable(_items),
    date: DateTime.now(),
  );

  bool get _canGenerate => _items.isNotEmpty;

  // ── Actions ─────────────────────────────────────────────────────────────
  Future<Uint8List> _getPdfBytes() => PdfService.buildPdf(_buildInvoice());

  Future<void> _preview() async {
    final bytes = await _getPdfBytes();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _PdfPreviewScreen(bytes: bytes),
      ),
    );
  }

  Future<void> _download() async {
    setState(() => _loading = true);
    try {
      final bytes = await _getPdfBytes();
      final fileName =
          'invoice_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf';
      final file = await PdfService.saveToDownloads(bytes, fileName);
      if (!mounted) return;
      if (file != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Saved to ${file.path}'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ));
      } else {
        _showError('Storage permission denied.');
      }
    } catch (e) {
      _showError('Failed to save: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _share() async {
    setState(() => _loading = true);
    try {
      final bytes = await _getPdfBytes();
      final fileName =
          'invoice_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf';
      final file = await PdfService.saveToDownloads(bytes, fileName);
      if (!mounted) return;
      if (file != null) {
        await Share.shareXFiles([XFile(file.path)],
            subject: 'Invoice from ${kBusinessInfo.name}');
      }
    } catch (e) {
      _showError('Share failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  void _addItem() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => AddItemSheet(
        onAdd: (item) => setState(() => _items.add(item)),
      ),
    );
  }

  // ── UI ───────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Invoice Generator'),
        actions: [
          if (_items.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: 'Clear all items',
              onPressed: () => setState(() => _items.clear()),
            ),
        ],
      ),
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              // ── Business banner ─────────────────────────────────────────
              SliverToBoxAdapter(
                child: _BusinessBanner(),
              ),

              // ── Retailer form ───────────────────────────────────────────
              SliverToBoxAdapter(
                child: _RetailerForm(
                  nameCtrl: _retailerNameCtrl,
                  phoneCtrl: _retailerPhoneCtrl,
                  addressCtrl: _retailerAddressCtrl,
                ),
              ),

              // ── Items header ────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding:
                  const EdgeInsets.fromLTRB(16, 20, 16, 4),
                  child: Row(
                    children: [
                      Text('Items',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold)),
                      const Spacer(),
                      if (_items.isNotEmpty)
                        Text('${_items.length} item(s)',
                            style: TextStyle(
                                fontSize: 12, color: cs.outline)),
                    ],
                  ),
                ),
              ),

              // ── Item list ───────────────────────────────────────────────
              _items.isEmpty
                  ? SliverToBoxAdapter(child: _EmptyItems())
                  : SliverList(
                delegate: SliverChildBuilderDelegate(
                      (ctx, i) => ItemTile(
                    item: _items[i],
                    index: i,
                    onDelete: () =>
                        setState(() => _items.removeAt(i)),
                  ),
                  childCount: _items.length,
                ),
              ),

              // ── Summary ─────────────────────────────────────────────────
              if (_items.isNotEmpty)
                SliverToBoxAdapter(child: _SummaryCard(items: _items)),

              // ── Action buttons ──────────────────────────────────────────
              SliverToBoxAdapter(
                child: _ActionButtons(
                  enabled: _canGenerate && !_loading,
                  loading: _loading,
                  onPreview: _preview,
                  onDownload: _download,
                  onShare: _share,
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
          if (_loading)
            const Center(child: CircularProgressIndicator()),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addItem,
        icon: const Icon(Icons.add),
        label: const Text('Add Item'),
      ),
    );
  }
}

// ── Business Banner ──────────────────────────────────────────────────────────
class _BusinessBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: cs.primary,
            radius: 22,
            child: Icon(Icons.store, color: cs.onPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(kBusinessInfo.name,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: cs.onPrimaryContainer)),
                Text(kBusinessInfo.phone,
                    style: TextStyle(
                        fontSize: 12, color: cs.onPrimaryContainer)),
                Text('GST: ${kBusinessInfo.gstNumber}',
                    style: TextStyle(
                        fontSize: 11, color: cs.onPrimaryContainer)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Retailer Form ────────────────────────────────────────────────────────────
class _RetailerForm extends StatelessWidget {
  final TextEditingController nameCtrl, phoneCtrl, addressCtrl;
  const _RetailerForm(
      {required this.nameCtrl,
        required this.phoneCtrl,
        required this.addressCtrl});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Retailer / Bill To',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          TextFormField(
            controller: nameCtrl,
            decoration: const InputDecoration(
                labelText: 'Retailer Name',
                prefixIcon: Icon(Icons.person_outline)),
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: phoneCtrl,
            decoration: const InputDecoration(
                labelText: 'Phone',
                prefixIcon: Icon(Icons.phone_outlined)),
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: addressCtrl,
            decoration: const InputDecoration(
                labelText: 'Address',
                prefixIcon: Icon(Icons.location_on_outlined)),
            maxLines: 2,
          ),
        ],
      ),
    );
  }
}

// ── Empty state ──────────────────────────────────────────────────────────────
class _EmptyItems extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Column(
      children: [
        Icon(Icons.receipt_long_outlined,
            size: 56, color: Colors.grey.shade300),
        const SizedBox(height: 8),
        Text('No items yet',
            style: TextStyle(color: Colors.grey.shade500)),
        const SizedBox(height: 4),
        Text('Tap + Add Item to get started',
            style:
            TextStyle(fontSize: 12, color: Colors.grey.shade400)),
      ],
    ),
  );
}

// ── Summary Card ─────────────────────────────────────────────────────────────
class _SummaryCard extends StatelessWidget {
  final List<InvoiceItem> items;
  const _SummaryCard({required this.items});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹');
    final subtotal = items.fold(0.0, (s, i) => s + i.total);
    final tax = subtotal * 0.18;
    final grand = subtotal + tax;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _row('Subtotal', currency.format(subtotal), context),
            _row('GST 18%', currency.format(tax), context),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Grand Total',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                Text(currency.format(grand),
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: cs.primary)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
        Text(value, style: const TextStyle(fontSize: 13)),
      ],
    ),
  );
}

// ── Action Buttons ───────────────────────────────────────────────────────────
class _ActionButtons extends StatelessWidget {
  final bool enabled, loading;
  final VoidCallback onPreview, onDownload, onShare;

  const _ActionButtons(
      {required this.enabled,
        required this.loading,
        required this.onPreview,
        required this.onDownload,
        required this.onShare});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: enabled ? onPreview : null,
            icon: const Icon(Icons.visibility_outlined),
            label: const Text('Preview Invoice'),
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14)),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: enabled ? onDownload : null,
                  icon: const Icon(Icons.download_outlined),
                  label: const Text('Download'),
                  style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: enabled ? onShare : null,
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Share'),
                  style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── PDF Preview Screen ───────────────────────────────────────────────────────
class _PdfPreviewScreen extends StatelessWidget {
  final Uint8List bytes;
  const _PdfPreviewScreen({required this.bytes});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Invoice Preview')),
      body: PdfPreview(
        build: (_) => bytes,
        canDebug: false,
        canChangeOrientation: false,
        canChangePageFormat: false,
        allowSharing: true,
        allowPrinting: true,
      ),
    );
  }
}