import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../models/expense.dart';
import '../services/app_state.dart';
import '../services/location_service.dart';
import '../theme/app_theme.dart';
import '../widgets/expense_map_card.dart';
import 'camera_receipt_screen.dart';

/// Screen 4: Quick-Log Numpad on crisp Warm Ivory (#FAF9FC) contrast surface,
/// matching Phone 2 in the Slate, Champagne & Lavender studio.
class AddExpenseScreen extends StatefulWidget {
  final AppState appState;
  final Expense? existingExpense;

  const AddExpenseScreen({
    super.key,
    required this.appState,
    this.existingExpense,
  });

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  String _rawDigits = '';
  late final TextEditingController _titleController;
  late ExpenseCategory _selectedCategory;

  String? _receiptPath;
  String? _locationName;
  double? _latitude;
  double? _longitude;

  bool _fetchingLocation = false;
  bool _showMapPreview = false;
  bool _saving = false;
  final MapController _mapController = MapController();

  bool get _isEditing => widget.existingExpense != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingExpense;
    _rawDigits = existing != null ? existing.amount.round().toString() : '';
    _titleController = TextEditingController(text: existing?.title ?? '');
    _selectedCategory = existing?.category ?? ExpenseCategory.food;
    _receiptPath = existing?.receiptPath;
    _locationName = existing?.locationName;
    _latitude = existing?.latitude;
    _longitude = existing?.longitude;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  double get _numericAmount => double.tryParse(_rawDigits) ?? 0;

  String get _formattedAmount {
    final val = _numericAmount.round();
    return 'Rs. ${NumberFormat('#,##0', 'en_US').format(val)}';
  }

  void _onKeyTap(String key) {
    setState(() {
      if (key == 'C') {
        _rawDigits = '';
      } else if (key == 'BS') {
        if (_rawDigits.isNotEmpty) {
          _rawDigits = _rawDigits.substring(0, _rawDigits.length - 1);
        }
      } else if (_rawDigits.length < 7) {
        if (_rawDigits == '0') {
          _rawDigits = key;
        } else {
          _rawDigits += key;
        }
      }
    });
  }

  Future<void> _editTitleDialog() async {
    final tempController = TextEditingController(text: _titleController.text);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text(
          'Expense note',
          style: TextStyle(
            color: AppColors.lightText,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: TextField(
          controller: tempController,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          style: const TextStyle(color: AppColors.lightText, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'e.g. Lunch with friends',
            hintStyle: const TextStyle(color: AppColors.lightMuted),
            filled: true,
            fillColor: AppColors.lightBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.lightBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.lightBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.mintDark),
            ),
          ),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.lightMuted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(tempController.text),
            child: const Text(
              'Done',
              style: TextStyle(
                color: AppColors.mintDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    tempController.dispose();
    if (result != null && mounted) {
      setState(() => _titleController.text = result.trim());
    }
  }

  Future<void> _openReceiptScanner() async {
    final capturedPath = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => const CameraReceiptScreen(),
      ),
    );
    if (capturedPath != null && mounted) {
      setState(() => _receiptPath = capturedPath);
    }
  }

  Future<void> _captureGpsLocation() async {
    setState(() => _fetchingLocation = true);
    try {
      final result = await LocationService.instance.getCurrentLocation();
      if (!mounted) return;
      setState(() {
        _locationName = result.placeName;
        _latitude = result.latitude;
        _longitude = result.longitude;
        _showMapPreview = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          _mapController.move(LatLng(result.latitude, result.longitude), 15.0);
        } catch (_) {}
      });
    } on LocationServiceException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), behavior: SnackBarBehavior.floating),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to read GPS right now.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _fetchingLocation = false);
    }
  }

  Future<void> _pickLocationOnMap(LatLng point) async {
    setState(() {
      _latitude = point.latitude;
      _longitude = point.longitude;
      _locationName = 'Looking up address...';
    });
    final placeName = await LocationService.instance.reverseGeocodeCoordinates(
      point.latitude,
      point.longitude,
    );
    if (!mounted) return;
    setState(() => _locationName = placeName);
  }

  Future<void> _saveExpense() async {
    if (_numericAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tap the numpad to enter an amount.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final title = _titleController.text.trim().isEmpty
        ? _selectedCategory.label
        : _titleController.text.trim();

    setState(() => _saving = true);

    final expense = Expense(
      id: widget.existingExpense?.id,
      userId: widget.existingExpense?.userId,
      title: title,
      amount: _numericAmount,
      category: _selectedCategory,
      date: widget.existingExpense?.date ?? DateTime.now(),
      receiptPath: _receiptPath,
      locationName: _locationName,
      latitude: _latitude,
      longitude: _longitude,
    );

    String? budgetAlert;
    if (_isEditing) {
      budgetAlert = await widget.appState.updateExpense(expense);
    } else {
      budgetAlert = await widget.appState.addExpense(expense);
    }

    if (!mounted) return;
    setState(() => _saving = false);

    if (budgetAlert != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(budgetAlert),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    Navigator.of(context).pop(expense);
  }

  @override
  Widget build(BuildContext context) {
    final hasLocation = _locationName != null || _latitude != null;
    final notePreview = _titleController.text.trim().isNotEmpty
        ? _titleController.text.trim()
        : (hasLocation
            ? '${_selectedCategory.label} · $_locationName'
            : 'Add a note (optional)');

    return Theme(
      data: Theme.of(context).copyWith(
        brightness: Brightness.light,
        scaffoldBackgroundColor: AppColors.lightBg,
      ),
      child: Scaffold(
        backgroundColor: AppColors.lightBg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            child: Column(
              children: [
                // Top Row: X close · NEW ENTRY · GPS Pill
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.lightBorder),
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 17,
                          color: AppColors.lightText,
                        ),
                      ),
                    ),
                    Text(
                      _isEditing ? 'EDIT ENTRY' : 'NEW ENTRY',
                      style: const TextStyle(
                        color: AppColors.lightMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.0,
                      ),
                    ),
                    GestureDetector(
                      onTap: _fetchingLocation
                          ? null
                          : () {
                              if (hasLocation) {
                                setState(() => _showMapPreview = !_showMapPreview);
                              } else {
                                _captureGpsLocation();
                              }
                            },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: hasLocation
                              ? AppColors.mintSoftLight
                              : Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: hasLocation
                                ? AppColors.mintDark.withValues(alpha: 0.3)
                                : AppColors.lightBorder,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_fetchingLocation)
                              const SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.8,
                                  color: AppColors.mintDark,
                                ),
                              )
                            else
                              Icon(
                                hasLocation
                                    ? Icons.location_on_rounded
                                    : Icons.location_on_outlined,
                                size: 13,
                                color: hasLocation
                                    ? AppColors.mintDark
                                    : AppColors.lightMuted,
                              ),
                            const SizedBox(width: 4),
                            Text(
                              _fetchingLocation
                                  ? 'GPS...'
                                  : hasLocation
                                      ? 'GPS On'
                                      : 'Use GPS',
                              style: TextStyle(
                                color: hasLocation
                                    ? AppColors.mintDark
                                    : AppColors.lightMuted,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                // Optional collapsible live mini-map when GPS is on
                if (_showMapPreview && hasLocation) ...[
                  const SizedBox(height: 12),
                  ExpenseMiniMap(
                    mapController: _mapController,
                    center: (_latitude != null && _longitude != null)
                        ? LatLng(_latitude!, _longitude!)
                        : kDefaultMapCenter,
                    zoom: 15.0,
                    height: 128,
                    interactive: true,
                    onTapLocation: _pickLocationOnMap,
                    markers: [
                      if (_latitude != null && _longitude != null)
                        Marker(
                          point: LatLng(_latitude!, _longitude!),
                          width: 40,
                          height: 40,
                          child: ExpensePinWidget(
                            category: _selectedCategory,
                            selected: true,
                          ),
                        ),
                    ],
                    topLeftBadge: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.navyDark.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Tap map to move pin',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    topRightAction: GestureDetector(
                      onTap: () => setState(() => _showMapPreview = false),
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.keyboard_arrow_up_rounded,
                          size: 18,
                          color: AppColors.lightText,
                        ),
                      ),
                    ),
                  ),
                ],

                // Hero Amount Display + Tappable Note Pill
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Amount in PKR',
                        style: TextStyle(
                          color: AppColors.lightMuted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formattedAmount,
                        style: const TextStyle(
                          color: AppColors.lightText,
                          fontSize: 34,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.8,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: _editTitleDialog,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppColors.lightBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.edit_outlined,
                                size: 13,
                                color: AppColors.lightMuted,
                              ),
                              const SizedBox(width: 6),
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 210),
                                child: Text(
                                  notePreview,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _titleController.text.isNotEmpty
                                        ? AppColors.lightText
                                        : AppColors.lightMuted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 4-Pill Category Rail
                Row(
                  children: [
                    for (int i = 0; i < ExpenseCategory.values.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: _LightCategoryPill(
                          label: ExpenseCategory.values[i] ==
                                  ExpenseCategory.shopping
                              ? 'Shop'
                              : ExpenseCategory.values[i].label,
                          selected:
                              _selectedCategory == ExpenseCategory.values[i],
                          onTap: () => setState(
                            () => _selectedCategory = ExpenseCategory.values[i],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 12),

                // Tactile 3x4 Custom Numpad
                _NumpadGrid(onKeyTap: _onKeyTap),

                const SizedBox(height: 12),

                // Bottom Bar: Scan Receipt button + Full-width Record Expense CTA
                Row(
                  children: [
                    GestureDetector(
                      onTap: _openReceiptScanner,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: _receiptPath != null
                              ? AppColors.mintSoftLight
                              : Colors.white,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: _receiptPath != null
                                ? AppColors.mintDark
                                : AppColors.lightBorder,
                          ),
                        ),
                        child: Icon(
                          _receiptPath != null
                              ? Icons.check_circle_outline_rounded
                              : Icons.document_scanner_outlined,
                          size: 20,
                          color: _receiptPath != null
                              ? AppColors.mintDark
                              : AppColors.lightText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _saving ? null : _saveExpense,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.mint,
                            foregroundColor: AppColors.navyDark,
                          ),
                          child: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.navyDark,
                                  ),
                                )
                              : Text(
                                  _isEditing
                                      ? 'Update Expense'
                                      : 'Record Expense',
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LightCategoryPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LightCategoryPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.navyDark : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.navyDark : AppColors.lightBorder,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.lightMuted,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _NumpadGrid extends StatelessWidget {
  final ValueChanged<String> onKeyTap;

  const _NumpadGrid({required this.onKeyTap});

  @override
  Widget build(BuildContext context) {
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['C', '0', 'BS'],
    ];

    return Column(
      children: [
        for (int r = 0; r < rows.length; r++) ...[
          if (r > 0) const SizedBox(height: 8),
          Row(
            children: [
              for (int c = 0; c < 3; c++) ...[
                if (c > 0) const SizedBox(width: 8),
                Expanded(
                  child: _PadKey(
                    label: rows[r][c],
                    onTap: () => onKeyTap(rows[r][c]),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _PadKey extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PadKey({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isAction = label == 'C' || label == 'BS';
    return Material(
      color: isAction ? Colors.transparent : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 46,
          decoration: isAction
              ? null
              : BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.lightBorder),
                ),
          alignment: Alignment.center,
          child: label == 'BS'
              ? const Icon(
                  Icons.backspace_outlined,
                  size: 18,
                  color: AppColors.lightMuted,
                )
              : Text(
                  label == 'C' ? 'Clear' : label,
                  style: TextStyle(
                    color: isAction ? AppColors.lightMuted : AppColors.lightText,
                    fontSize: isAction ? 12 : 17,
                    fontWeight: isAction ? FontWeight.w600 : FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
        ),
      ),
    );
  }
}
