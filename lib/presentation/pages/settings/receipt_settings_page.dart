import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/receipt_settings_service.dart';
import '../../../core/style/app_colors.dart';
import '../../../core/utils/app_toast.dart';
import '../../../domain/entities/business_entity.dart';
import '../../../domain/entities/product_variant.dart';
import '../../../domain/entities/transaction_entity.dart';
import '../../blocs/business/business_bloc.dart';
import '../../widgets/pro_badge.dart';
import '../../widgets/upgrade_pro_sheet.dart';
import '../checkout/widgets/receipt_image_widget.dart';

class ReceiptSettingsPage extends StatefulWidget {
  const ReceiptSettingsPage({super.key});

  @override
  State<ReceiptSettingsPage> createState() => _ReceiptSettingsPageState();
}

class _ReceiptSettingsPageState extends State<ReceiptSettingsPage> {
  final _receiptService = ReceiptSettingsService();
  final _picker = ImagePicker();

  late bool _showLogo;
  String? _customLogoPath;
  late bool _showWatermark;
  late ReceiptFontSize _fontSize;
  late TextEditingController _headerMsgController;
  late TextEditingController _footerMsgController;
  late TextEditingController _footerNoteController;
  late TextEditingController _socialWifiController;

  late bool _showAddress;
  late bool _showPhone;
  late bool _showCashierName;
  late bool _showCustomerName;
  late bool _showTableNumber;
  late bool _showItemNotes;

  bool _showLivePreview = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final cfg = _receiptService.config;
    _showLogo = cfg.showLogo;
    _customLogoPath = cfg.customLogoPath;
    _showWatermark = cfg.showWatermark;
    _fontSize = cfg.fontSize;
    _headerMsgController = TextEditingController(text: cfg.headerMessage);
    _footerMsgController = TextEditingController(text: cfg.footerMessage);
    _footerNoteController = TextEditingController(text: cfg.footerNote);
    _socialWifiController = TextEditingController(text: cfg.socialMediaOrWifi);

    _showAddress = cfg.showAddress;
    _showPhone = cfg.showPhone;
    _showCashierName = cfg.showCashierName;
    _showCustomerName = cfg.showCustomerName;
    _showTableNumber = cfg.showTableNumber;
    _showItemNotes = cfg.showItemNotes;
  }

  @override
  void dispose() {
    _headerMsgController.dispose();
    _footerMsgController.dispose();
    _footerNoteController.dispose();
    _socialWifiController.dispose();
    super.dispose();
  }

  ReceiptConfig get _currentConfig => ReceiptConfig(
    showLogo: _showLogo,
    customLogoPath: _customLogoPath,
    showWatermark: _showWatermark,
    fontSize: _fontSize,
    headerMessage: _headerMsgController.text,
    footerMessage: _footerMsgController.text,
    footerNote: _footerNoteController.text,
    socialMediaOrWifi: _socialWifiController.text,
    showAddress: _showAddress,
    showPhone: _showPhone,
    showCashierName: _showCashierName,
    showCustomerName: _showCustomerName,
    showTableNumber: _showTableNumber,
    showItemNotes: _showItemNotes,
  );

  Future<void> _pickLogo(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 600,
        maxHeight: 600,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() {
          _customLogoPath = picked.path;
          _showLogo = true;
        });
      }
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Gagal memilih gambar: $e');
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _isSaving = true);
    try {
      final bState = context.read<BusinessBloc>().state;
      final isPro = bState.businessInfo?.isPro ?? false;
      final safeConfig = isPro
          ? _currentConfig
          : _currentConfig.copyWith(showLogo: false, showWatermark: true);
      await _receiptService.saveConfig(safeConfig);
      if (mounted) {
        AppToast.showSuccess(context, 'Pengaturan struk berhasil disimpan');
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'Gagal menyimpan pengaturan: $e');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _resetSettings() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E293B) : AppColors.surface;
    final borderColor = isDark ? const Color(0xFF334155) : AppColors.border;
    final textPrimary = isDark ? Colors.white : AppColors.textPrimary;
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: borderColor),
        ),
        title: Text(
          'Reset Pengaturan Struk?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        content: Text(
          'Semua format struk akan dikembalikan ke pengaturan standar.',
          style: TextStyle(fontSize: 13.5, color: textSecondary, height: 1.45),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            style: OutlinedButton.styleFrom(
              foregroundColor: textSecondary,
              side: BorderSide(color: borderColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Reset',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _receiptService.resetToDefault();
      final cfg = _receiptService.config;
      setState(() {
        _showLogo = cfg.showLogo;
        _customLogoPath = cfg.customLogoPath;
        _showWatermark = cfg.showWatermark;
        _fontSize = cfg.fontSize;
        _headerMsgController.text = cfg.headerMessage;
        _footerMsgController.text = cfg.footerMessage;
        _footerNoteController.text = cfg.footerNote;
        _socialWifiController.text = cfg.socialMediaOrWifi;
        _showAddress = cfg.showAddress;
        _showPhone = cfg.showPhone;
        _showCashierName = cfg.showCashierName;
        _showCustomerName = cfg.showCustomerName;
        _showTableNumber = cfg.showTableNumber;
        _showItemNotes = cfg.showItemNotes;
      });
      if (mounted) {
        AppToast.showSuccess(
          context,
          'Pengaturan struk dikembalikan ke standar',
        );
      }
    }
  }

  TransactionEntity _getSampleTransaction() {
    final now = DateTime.now();
    return TransactionEntity(
      id: 'sample_id',
      transactionCode: 'INV-20260922001',
      customerName: 'Budi Santoso',
      subtotal: 50000,
      taxAmount: 5000,
      discountAmount: 0,
      totalAmount: 55000,
      amountPaid: 60000,
      changeAmount: 5000,
      createdAt: now,
      createdBy: 'Kasir Utama',
      notes: 'Dine In (Meja 05)',
      payments: [
        PaymentDetail(type: PaymentType.cash, amount: 60000, timestamp: now),
      ],
      items: const [
        TransactionItem(
          id: 's1',
          productId: 'p1',
          productName: 'Kopi Susu Senja',
          selectedVariant: ProductVariant(
            id: 'v1',
            name: 'Regular',
            price: 25000,
          ),
          selectedModifiers: [
            ModifierOption(id: 'm1', name: 'Less Sugar', price: 0),
          ],
          notes: 'Tidak pakai es batu',
          quantity: 2,
          price: 25000,
          costPrice: 12000,
          subtotal: 50000,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : AppColors.background;
    final surfaceColor = isDark ? const Color(0xFF1E293B) : AppColors.surface;
    final borderColor = isDark ? const Color(0xFF334155) : AppColors.border;
    final textPrimary = isDark ? Colors.white : AppColors.textPrimary;
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary;

    final businessInfo = context.watch<BusinessBloc>().state.businessInfo;
    final isPro = businessInfo?.isPro ?? false;
    final isWide = MediaQuery.of(context).size.width >= 860;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: surfaceColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Kustomisasi Struk',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: textPrimary,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: borderColor),
        ),
        actions: [
          if (!isWide)
            IconButton(
              tooltip: _showLivePreview
                  ? 'Sembunyikan Preview'
                  : 'Tampilkan Preview',
              icon: Icon(
                _showLivePreview
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 21,
                color: textSecondary,
              ),
              onPressed: () =>
                  setState(() => _showLivePreview = !_showLivePreview),
            ),
          IconButton(
            tooltip: 'Reset ke Standar',
            icon: Icon(Icons.restore_rounded, size: 21, color: textSecondary),
            onPressed: _resetSettings,
          ),
          const SizedBox(width: 4),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: surfaceColor,
          border: Border(top: BorderSide(color: borderColor)),
        ),
        child: SafeArea(
          child: Center(
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveSettings,
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Simpan Pengaturan',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: isWide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 6,
                  child: _buildFormList(
                    businessInfo: businessInfo,
                    isDark: isDark,
                    isPro: isPro,
                    includeInlinePreview: false,
                  ),
                ),
                VerticalDivider(width: 1, thickness: 1, color: borderColor),
                Expanded(
                  flex: 5,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: _buildPreviewPanel(businessInfo, isDark),
                  ),
                ),
              ],
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: _buildFormList(
                  businessInfo: businessInfo,
                  isDark: isDark,
                  isPro: isPro,
                  includeInlinePreview: _showLivePreview,
                ),
              ),
            ),
    );
  }

  Widget _buildFormList({
    required BusinessInfo? businessInfo,
    required bool isDark,
    required bool isPro,
    required bool includeInlinePreview,
  }) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        if (includeInlinePreview) ...[
          _buildPreviewPanel(businessInfo, isDark),
          const SizedBox(height: 24),
        ],

        // Section 1: Tampilan & Branding
        _buildSectionTitle('Tampilan & Branding', isDark),
        const SizedBox(height: 8),
        _buildGroupedCard(
          isDark: isDark,
          children: [
            _buildFontSizeSection(isDark),
            _buildCardDivider(isDark),
            _buildLogoSection(businessInfo, isDark, isPro),
            _buildCardDivider(isDark),
            _buildSwitchRow(
              isDark: isDark,
              title: 'Watermark Laci POS',
              subtitle: isPro
                  ? 'Matikan untuk mencetak struk bersih tanpa watermark'
                  : 'Upgrade ke Pro untuk menghapus watermark struk',
              trailingBadge: const ProBadge(),
              value: isPro ? _showWatermark : true,
              onChanged: (val) {
                if (!isPro) {
                  showUpgradeProSheet(
                    context,
                    featureName: 'Logo Toko & Bebas Watermark',
                  );
                  return;
                }
                setState(() => _showWatermark = val);
              },
            ),
          ],
        ),
        const SizedBox(height: 22),

        // Section 2: Header & Kontak Toko
        _buildSectionTitle('Header & Kontak Toko', isDark),
        const SizedBox(height: 8),
        _buildGroupedCard(
          isDark: isDark,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: _buildLabeledInput(
                isDark: isDark,
                label: 'Tagline / Pesan Pembuka',
                hint: 'Contoh: Spesialis Kopi Susu & Roti Bakar',
                controller: _headerMsgController,
              ),
            ),
            _buildCardDivider(isDark),
            _buildSwitchRow(
              isDark: isDark,
              title: 'Alamat Toko',
              value: _showAddress,
              onChanged: (val) => setState(() => _showAddress = val),
            ),
            _buildCardDivider(isDark),
            _buildSwitchRow(
              isDark: isDark,
              title: 'Nomor Telepon',
              value: _showPhone,
              onChanged: (val) => setState(() => _showPhone = val),
            ),
          ],
        ),
        const SizedBox(height: 22),

        // Section 3: Rincian Transaksi
        _buildSectionTitle('Rincian Transaksi', isDark),
        const SizedBox(height: 8),
        _buildGroupedCard(
          isDark: isDark,
          children: [
            _buildSwitchRow(
              isDark: isDark,
              title: 'Nama Kasir',
              value: _showCashierName,
              onChanged: (val) => setState(() => _showCashierName = val),
            ),
            _buildCardDivider(isDark),
            _buildSwitchRow(
              isDark: isDark,
              title: 'Nama Pelanggan',
              value: _showCustomerName,
              onChanged: (val) => setState(() => _showCustomerName = val),
            ),
            _buildCardDivider(isDark),
            _buildSwitchRow(
              isDark: isDark,
              title: 'Nomor Meja / Tipe Pesanan',
              value: _showTableNumber,
              onChanged: (val) => setState(() => _showTableNumber = val),
            ),
            _buildCardDivider(isDark),
            _buildSwitchRow(
              isDark: isDark,
              title: 'Catatan Khusus Item',
              value: _showItemNotes,
              onChanged: (val) => setState(() => _showItemNotes = val),
            ),
          ],
        ),
        const SizedBox(height: 22),

        // Section 4: Footer & Catatan Penutup
        _buildSectionTitle('Footer & Pesan Penutup', isDark),
        const SizedBox(height: 8),
        _buildGroupedCard(
          isDark: isDark,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildLabeledInput(
                    isDark: isDark,
                    label: 'Pesan Terima Kasih',
                    hint: 'Contoh: TERIMA KASIH TELAH BERBELANJA!',
                    controller: _footerMsgController,
                  ),
                  const SizedBox(height: 16),
                  _buildLabeledInput(
                    isDark: isDark,
                    label: 'Catatan / Kebijakan Retur',
                    hint: 'Contoh: Barang yang sudah dibeli tidak dapat ditukar',
                    controller: _footerNoteController,
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  _buildLabeledInput(
                    isDark: isDark,
                    label: 'Media Sosial / Wi-Fi Toko',
                    hint: 'Contoh: IG: @lacicafe · WiFi: KopiNikmat',
                    controller: _socialWifiController,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPreviewPanel(BusinessInfo? businessInfo, bool isDark) {
    final wellBg = isDark ? const Color(0xFF0B1120) : const Color(0xFFF1F5F9);
    final borderColor = isDark ? const Color(0xFF334155) : AppColors.border;
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Preview Struk',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: textSecondary,
                ),
              ),
              Text(
                _fontSize == ReceiptFontSize.large
                    ? 'Font: Lebih Besar'
                    : 'Font: Standar',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
          decoration: BoxDecoration(
            color: wellBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Center(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: ReceiptImageWidget(
                  transaction: _getSampleTransaction(),
                  businessInfo: businessInfo,
                  config: _currentConfig,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _buildGroupedCard({
    required bool isDark,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : AppColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _buildCardDivider(bool isDark) {
    return Divider(
      height: 1,
      thickness: 1,
      color: isDark ? const Color(0xFF334155) : AppColors.divider,
    );
  }

  Widget _buildFontSizeSection(bool isDark) {
    final borderColor = isDark ? const Color(0xFF334155) : AppColors.border;
    final textPrimary = isDark ? Colors.white : AppColors.textPrimary;
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary;

    Widget buildSegment({
      required ReceiptFontSize value,
      required String label,
      required String helper,
      required double sampleSize,
    }) {
      final isSelected = _fontSize == value;
      return Expanded(
        child: InkWell(
          onTap: () => setState(() => _fontSize = value),
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? (isDark ? Colors.white : AppColors.darkCharcoal)
                  : (isDark ? const Color(0xFF0F172A) : AppColors.background),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected
                    ? (isDark ? Colors.white : AppColors.darkCharcoal)
                    : borderColor,
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  height: 24,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Aa',
                      style: TextStyle(
                        fontSize: sampleSize,
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                        color: isSelected
                            ? (isDark ? AppColors.textPrimary : Colors.white)
                            : AppColors.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? (isDark ? AppColors.textPrimary : Colors.white)
                              : textPrimary,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        helper,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: isSelected
                              ? (isDark
                                    ? AppColors.textSecondary
                                    : Colors.white.withValues(alpha: 0.78))
                              : textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ukuran Font',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Berlaku untuk cetak thermal & struk gambar',
            style: TextStyle(fontSize: 12, color: textSecondary),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              buildSegment(
                value: ReceiptFontSize.standard,
                label: 'Standar',
                helper: 'Ringkas',
                sampleSize: 14,
              ),
              const SizedBox(width: 10),
              buildSegment(
                value: ReceiptFontSize.large,
                label: 'Lebih Besar',
                helper: 'Jelas dibaca',
                sampleSize: 19,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLogoSection(
    BusinessInfo? businessInfo,
    bool isDark,
    bool isPro,
  ) {
    final borderColor = isDark ? const Color(0xFF334155) : AppColors.border;
    final textPrimary = isDark ? Colors.white : AppColors.textPrimary;
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary;

    final hasCustomLogo =
        _customLogoPath != null && File(_customLogoPath!).existsSync();
    final hasStoreLogo =
        businessInfo?.logoUrl != null &&
        businessInfo!.logoUrl!.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSwitchRow(
          isDark: isDark,
          title: 'Logo Toko di Struk',
          subtitle: isPro
              ? 'Tampilkan logo pada bagian atas struk'
              : 'Cetak logo toko membutuhkan paket Pro',
          trailingBadge: const ProBadge(),
          value: isPro ? _showLogo : false,
          onChanged: (val) {
            if (!isPro) {
              showUpgradeProSheet(
                context,
                featureName: 'Logo Toko & Bebas Watermark',
              );
              return;
            }
            setState(() => _showLogo = val);
          },
        ),
        if (_showLogo && isPro)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF0F172A)
                        : AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: hasCustomLogo
                      ? Image.file(File(_customLogoPath!), fit: BoxFit.cover)
                      : (hasStoreLogo
                            ? CachedNetworkImage(
                                imageUrl: businessInfo.logoUrl ?? '',
                                fit: BoxFit.cover,
                                errorWidget: (context, url, error) => Icon(
                                  Icons.store_rounded,
                                  size: 24,
                                  color: textSecondary,
                                ),
                              )
                            : Icon(
                                Icons.receipt_long_rounded,
                                size: 24,
                                color: textSecondary,
                              )),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hasCustomLogo
                            ? 'Logo kustom aktif'
                            : (hasStoreLogo
                                  ? 'Memakai logo toko utama'
                                  : 'Belum ada logo'),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _buildSmallOutlineAction(
                            icon: Icons.photo_library_outlined,
                            label: 'Galeri',
                            color: textPrimary,
                            borderColor: borderColor,
                            onTap: () => _pickLogo(ImageSource.gallery),
                          ),
                          _buildSmallOutlineAction(
                            icon: Icons.camera_alt_outlined,
                            label: 'Kamera',
                            color: textPrimary,
                            borderColor: borderColor,
                            onTap: () => _pickLogo(ImageSource.camera),
                          ),
                          if (hasCustomLogo)
                            _buildSmallOutlineAction(
                              icon: Icons.close_rounded,
                              label: 'Hapus',
                              color: AppColors.error,
                              borderColor: AppColors.error.withValues(
                                alpha: 0.35,
                              ),
                              onTap: () =>
                                  setState(() => _customLogoPath = null),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSmallOutlineAction({
    required IconData icon,
    required String label,
    required Color color,
    required Color borderColor,
    required VoidCallback onTap,
  }) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 15, color: color),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: borderColor),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Widget _buildSwitchRow({
    required bool isDark,
    required String title,
    String? subtitle,
    Widget? trailingBadge,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final textPrimary = isDark ? Colors.white : AppColors.textPrimary;
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary;

    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: textPrimary,
                          ),
                        ),
                      ),
                      if (trailingBadge != null) ...[
                        const SizedBox(width: 8),
                        trailingBadge,
                      ],
                    ],
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Switch.adaptive(
              value: value,
              activeTrackColor: AppColors.primary,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabeledInput({
    required bool isDark,
    required String label,
    required String hint,
    required TextEditingController controller,
    int maxLines = 1,
  }) {
    final borderColor = isDark ? const Color(0xFF334155) : AppColors.border;
    final fillColor = isDark ? const Color(0xFF0F172A) : AppColors.background;
    final textPrimary = isDark ? Colors.white : AppColors.textPrimary;
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: TextStyle(fontSize: 13.5, color: textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontSize: 13,
              color: textSecondary.withValues(alpha: 0.75),
            ),
            filled: true,
            fillColor: fillColor,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.5,
              ),
            ),
          ),
          onChanged: (_) => setState(() {}),
        ),
      ],
    );
  }
}
