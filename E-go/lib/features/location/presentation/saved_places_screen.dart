import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:e_go/app/app_state.dart';
import 'package:e_go/features/location/data/saved_places_store.dart';
import 'package:e_go/features/location/domain/location_model.dart';
import 'package:e_go/features/location/presentation/location_selection_target.dart';
import 'package:e_go/mock_data/mock_data.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Design constants (matches DESIGN.md + reference screenshot)
// ─────────────────────────────────────────────────────────────────────────────
const Color _kBackground = Color(0xFFF5F7FA);
const Color _kNavy = Color(0xFF142B45);
const Color _kYellow = Color(0xFFFFC928);
const Color _kWhite = Color(0xFFFFFFFF);
const Color _kCardBorder = Color(0xFFE5E9EF);
const Color _kSectionLabel = Color(0xFF8490A0);
const Color _kDivider = Color(0xFFE5E9EF);
const Color _kMuted = Color(0xFF8490A0);

const String _kFontManrope = 'Manrope';
const String _kFontInter = 'Inter';

// ─────────────────────────────────────────────────────────────────────────────
// Icon helper: map SavedPlaceType → navy-on-white icon
// ─────────────────────────────────────────────────────────────────────────────
IconData _iconForPlace(SavedPlace place) {
  if (place.type == SavedPlaceType.home) return Icons.home;
  if (place.type == SavedPlaceType.work) return Icons.work_outline;
  final code = place.icon.codePoint;
  // Remap common legacy icons to visually distinct alternatives
  if (code == Icons.bookmark.codePoint) return Icons.account_balance;
  if (code == Icons.star.codePoint) return Icons.train;
  if (code == Icons.place.codePoint) return Icons.location_on;
  return place.icon;
}

// ─────────────────────────────────────────────────────────────────────────────
// SavedPlacesScreen
// ─────────────────────────────────────────────────────────────────────────────

/// Production Saved Place screen.
///
/// When [selectionTarget] is supplied the screen is operating in
/// location-selection mode: tapping a card writes the saved location into
/// the correct booking field (pickup or destination) in [AppState] and
/// pops the route. When [selectionTarget] is null the screen is in
/// management mode: cards navigate forward to editing, not booking.
class SavedPlacesScreen extends StatefulWidget {
  const SavedPlacesScreen({
    super.key,
    this.selectionTarget,
    this.store,
  });

  /// Non-null when opened as part of the booking flow.
  final LocationSelectionTarget? selectionTarget;

  /// Injectable store (for testing).
  final SavedPlacesStore? store;

  @override
  State<SavedPlacesScreen> createState() => _SavedPlacesScreenState();
}

class _SavedPlacesScreenState extends State<SavedPlacesScreen> {
  late final SavedPlacesStore _store;

  List<SavedPlace> _places = const [];
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _store = widget.store ?? SavedPlacesStore();
    _loadPlaces();
  }

  // ── Data loading ───────────────────────────────────────────────────────────

  Future<void> _loadPlaces() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final places = await _store.load();
      if (!mounted) return;
      setState(() {
        _places = places;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _places = SavedPlacesStore.defaultSavedPlaces;
        _loading = false;
        _loadError = 'Could not load saved places.';
      });
    }
  }

  // ── Sections ───────────────────────────────────────────────────────────────

  List<SavedPlace> get _favourites =>
      _places.where((p) => p.isFavouritePlace).toList();

  List<SavedPlace> get _others =>
      _places.where((p) => !p.isFavouritePlace).toList();

  // ── Selection (booking-flow mode) ──────────────────────────────────────────

  void _selectPlace(SavedPlace place) {
    final target = widget.selectionTarget;
    if (target == null) return; // management mode — do nothing on card tap

    final appState = context.read<AppState>();
    final location = SavedLocation(
      id: place.id,
      label: place.label,
      subtitle: place.address,
      coordinate: place.coordinate ?? MockData.jhargramCenter,
      icon: _iconForPlace(place),
      type: place.type == SavedPlaceType.home
          ? PlaceType.residential
          : PlaceType.other,
    );

    if (target.isPickup) {
      appState.setPickupLocation(location);
    } else {
      appState.setDestinationLocation(location);
    }

    Navigator.of(context).pop();
  }

  // ── Delete + Undo ──────────────────────────────────────────────────────────

  void _deletePlace(SavedPlace place) {
    final index = _places.indexOf(place);
    setState(() {
      _places = List<SavedPlace>.from(_places)..remove(place);
    });
    _store.deletePlace(place.id);

    // Dismiss any existing snackbar before showing a new one
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        backgroundColor: _kNavy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        duration: const Duration(seconds: 4),
        content: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: _kYellow,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check,
                size: 16,
                color: _kNavy,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Place removed',
                style: TextStyle(
                  fontFamily: _kFontInter,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: _kWhite,
                ),
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: 'UNDO',
          textColor: _kYellow,
          onPressed: () => _undoDelete(place, index),
        ),
      ),
    );
  }

  Future<void> _undoDelete(SavedPlace place, int originalIndex) async {
    await _store.restorePlace(place, index: originalIndex);
    if (!mounted) return;
    final restored = await _store.load();
    if (!mounted) return;
    setState(() {
      _places = restored;
    });
  }

  // ── Edit ───────────────────────────────────────────────────────────────────

  Future<void> _editPlace(SavedPlace place) async {
    final labelCtrl = TextEditingController(text: place.label);
    final addressCtrl = TextEditingController(text: place.address);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _kWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          'Edit place',
          style: const TextStyle(
            fontFamily: _kFontManrope,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _kNavy,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dialogField(
              controller: labelCtrl,
              label: 'Place name',
              autofocus: true,
            ),
            const SizedBox(height: 12),
            _dialogField(
              controller: addressCtrl,
              label: 'Address',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: TextStyle(
                fontFamily: _kFontInter,
                color: _kMuted,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _kYellow,
              foregroundColor: _kNavy,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              if (labelCtrl.text.trim().isNotEmpty) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text(
              'Save',
              style: TextStyle(fontFamily: _kFontInter, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;
    final label = labelCtrl.text.trim();
    if (label.isEmpty) return;

    final updated = place.copyWith(
      label: label,
      address: addressCtrl.text.trim().isEmpty
          ? place.address
          : addressCtrl.text.trim(),
      updatedAt: DateTime.now(),
    );

    await _store.updatePlace(updated);
    if (!mounted) return;
    final refreshed = await _store.load();
    if (!mounted) return;
    setState(() {
      _places = refreshed;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Place updated'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  Widget _dialogField({
    required TextEditingController controller,
    required String label,
    bool autofocus = false,
  }) {
    return TextField(
      controller: controller,
      autofocus: autofocus,
      style: const TextStyle(
        fontFamily: _kFontInter,
        fontSize: 15,
        color: _kNavy,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          fontFamily: _kFontInter,
          color: _kMuted,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _kCardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _kNavy, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }

  // ── Add a new place ────────────────────────────────────────────────────────

  Future<void> _addNewPlace() async {
    final labelCtrl = TextEditingController();
    final addressCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _kWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Add a new place',
          style: TextStyle(
            fontFamily: _kFontManrope,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _kNavy,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dialogField(
              controller: labelCtrl,
              label: 'Place name (e.g. Gym, Library)',
              autofocus: true,
            ),
            const SizedBox(height: 12),
            _dialogField(
              controller: addressCtrl,
              label: 'Address in Jhargram',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: TextStyle(
                fontFamily: _kFontInter,
                color: _kMuted,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _kYellow,
              foregroundColor: _kNavy,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              if (labelCtrl.text.trim().isNotEmpty) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text(
              'Add',
              style: TextStyle(fontFamily: _kFontInter, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;
    final label = labelCtrl.text.trim();
    if (label.isEmpty) return;

    final newPlace = SavedPlace(
      id: 'place-${DateTime.now().millisecondsSinceEpoch}',
      label: label,
      address: addressCtrl.text.trim().isEmpty
          ? 'Jhargram area'
          : addressCtrl.text.trim(),
      icon: Icons.location_on,
      type: SavedPlaceType.other,
      coordinate: MockData.jhargramCenter,
      createdAt: DateTime.now(),
      isFavourite: false,
    );

    await _store.addPlace(newPlace);
    if (!mounted) return;
    final refreshed = await _store.load();
    if (!mounted) return;
    setState(() {
      _places = refreshed;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Place saved successfully!'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  // ── Options menu (three-dot) ───────────────────────────────────────────────

  void _showOptions(BuildContext context, SavedPlace place) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _kWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFCFD5DC),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Place name label
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Text(
                place.label,
                style: const TextStyle(
                  fontFamily: _kFontManrope,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _kNavy,
                ),
              ),
            ),
            const Divider(height: 1, thickness: 1, color: _kDivider),
            _OptionTile(
              icon: Icons.edit_outlined,
              label: 'Edit place',
              onTap: () {
                Navigator.pop(context);
                _editPlace(place);
              },
            ),
            _OptionTile(
              icon: Icons.delete_outline,
              label: 'Delete place',
              color: const Color(0xFFDC2626),
              onTap: () {
                Navigator.pop(context);
                _deletePlace(place);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBackground,
      // ── Header (matches Your rides header exactly) ──────────────────────
      appBar: AppBar(
        backgroundColor: _kBackground,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _kNavy, size: 24),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Go back',
          splashRadius: 20,
        ),
        title: const Text(
          'Saved Place',
          style: TextStyle(
            fontFamily: _kFontManrope,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: _kNavy,
            letterSpacing: -0.3,
          ),
        ),
        centerTitle: true,
        actions: const [SizedBox(width: 48)],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1.0),
          child: Divider(height: 1.0, thickness: 1.0, color: _kDivider),
        ),
      ),
      // ── Body ─────────────────────────────────────────────────────────────
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _buildBody(),
      // ── Fixed bottom CTA ─────────────────────────────────────────────────
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildBody() {
    if (_places.isEmpty) {
      return _buildEmptyState();
    }

    final favourites = _favourites;
    final others = _others;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      children: [
        // ── Error banner (non-fatal) ──────────────────────────────────────
        if (_loadError != null) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3CD),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFFEBA0)),
            ),
            child: Text(
              _loadError!,
              style: const TextStyle(
                fontFamily: _kFontInter,
                fontSize: 13,
                color: Color(0xFF856404),
              ),
            ),
          ),
        ],

        // ── FAVOURITES section ────────────────────────────────────────────
        if (favourites.isNotEmpty) ...[
          _SectionLabel(label: 'FAVOURITES'),
          const SizedBox(height: 10),
          ...favourites.map((p) => _PlaceCard(
                place: p,
                onTap: widget.selectionTarget != null
                    ? () => _selectPlace(p)
                    : null,
                onOptions: () => _showOptions(context, p),
              )),
          const SizedBox(height: 20),
        ],

        // ── OTHER SAVED PLACES section ────────────────────────────────────
        if (others.isNotEmpty) ...[
          _SectionLabel(label: 'OTHER SAVED PLACES'),
          const SizedBox(height: 10),
          ...others.map((p) => _PlaceCard(
                place: p,
                onTap: widget.selectionTarget != null
                    ? () => _selectPlace(p)
                    : null,
                onOptions: () => _showOptions(context, p),
              )),
        ],
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFFF0F2F5),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.bookmark_border,
                size: 36,
                color: _kMuted,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No saved places yet',
              style: TextStyle(
                fontFamily: _kFontManrope,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: _kNavy,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Save Home, Work and frequent destinations\nfor faster booking.',
              style: TextStyle(
                fontFamily: _kFontInter,
                fontSize: 14,
                color: _kMuted,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: _kWhite,
          border: Border(top: BorderSide(color: _kDivider, width: 1)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: SizedBox(
          width: double.infinity,
          height: 58,
          child: ElevatedButton(
            key: const Key('add-new-place-button'),
            onPressed: _addNewPlace,
            style: ElevatedButton.styleFrom(
              backgroundColor: _kYellow,
              foregroundColor: _kNavy,
              elevation: 0,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text(
              'Add a new place',
              style: TextStyle(
                fontFamily: _kFontInter,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _kNavy,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _SectionLabel
// ─────────────────────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontFamily: _kFontInter,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: _kSectionLabel,
        letterSpacing: 0.8,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _PlaceCard
// Reference: 60×60 navy icon container, white card, ~20px radius, ~120px min
// ─────────────────────────────────────────────────────────────────────────────

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({
    required this.place,
    required this.onOptions,
    this.onTap,
  });

  final SavedPlace place;
  final VoidCallback onOptions;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final icon = _iconForPlace(place);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: _kWhite,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          splashColor: const Color(0x0F142B45),
          highlightColor: const Color(0x08142B45),
          child: Container(
            constraints: const BoxConstraints(minHeight: 90),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _kCardBorder, width: 1),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // ── 60×60 navy icon container ──────────────────────────────
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: _kNavy,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    icon,
                    size: 26,
                    color: _kWhite,
                  ),
                ),
                const SizedBox(width: 16),
                // ── Name + Address ─────────────────────────────────────────
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        place.label,
                        style: const TextStyle(
                          fontFamily: _kFontManrope,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _kNavy,
                          letterSpacing: -0.1,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (place.address.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          place.address,
                          style: const TextStyle(
                            fontFamily: _kFontInter,
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            color: _kMuted,
                            height: 1.4,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                // ── Three-dot button ───────────────────────────────────────
                SizedBox(
                  width: 40,
                  height: 40,
                  child: IconButton(
                    key: Key('options-${place.id}'),
                    padding: EdgeInsets.zero,
                    icon: const Icon(
                      Icons.more_vert,
                      size: 20,
                      color: _kMuted,
                    ),
                    tooltip: 'Options',
                    onPressed: onOptions,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _OptionTile — row inside the bottom-sheet options menu
// ─────────────────────────────────────────────────────────────────────────────

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? _kNavy;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 22, color: effectiveColor),
            const SizedBox(width: 16),
            Text(
              label,
              style: TextStyle(
                fontFamily: _kFontInter,
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: effectiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
