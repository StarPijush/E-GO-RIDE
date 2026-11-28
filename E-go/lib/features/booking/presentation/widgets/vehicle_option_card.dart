import 'package:flutter/material.dart';
import 'package:e_go/core/mock_pricing.dart';
import 'package:e_go/features/booking/data/vehicle_repository.dart';
import 'vehicle_icon_widgets.dart';

/// Commercial-grade ride option card matching the Rapido reference hierarchy
/// styled cleanly with E-GO's Deep Navy (#142B45) and Warm Yellow (#FFC928) identity.
class VehicleOptionCard extends StatelessWidget {
  const VehicleOptionCard({
    super.key,
    required this.vehicle,
    required this.isSelected,
    required this.fareReady,
    required this.onTap,
    this.onInfoTap,
    this.arrivalMinutesOverride,
    this.tripMinutesEstimate,
    this.discountAmount = 0,
    this.clock,
  });

  final VehicleOption vehicle;
  final bool isSelected;
  final bool fareReady;
  final VoidCallback onTap;
  final VoidCallback? onInfoTap;
  final int? arrivalMinutesOverride;
  final int? tripMinutesEstimate;
  final double discountAmount;
  final DateTime Function()? clock;

  bool get _isToto => vehicle.type == VehicleType.toto;

  String get _displayName => _isToto ? 'E-Rickshaw' : 'Bike';

  int get _capacity => _isToto ? 3 : 1;

  String get _description =>
      _isToto ? 'Personal E-Rickshaw' : 'Quick Bike rides';

  int get _arrivalMins =>
      arrivalMinutesOverride ?? vehicle.fareBreakdown.estimatedArrivalMinutes;

  String get _etaText => '$_arrivalMins mins away';

  String get _capacityText =>
      _capacity == 1 ? '1 passenger' : '$_capacity passengers';

  String _dropClockText() {
    final now = (clock ?? DateTime.now)();
    final travelMins = tripMinutesEstimate ?? (_isToto ? 8 : 6);
    final dropAt = now.add(Duration(minutes: _arrivalMins + travelMins));
    final h24 = dropAt.hour;
    final h12 = h24 == 0 ? 12 : (h24 > 12 ? h24 - 12 : h24);
    final period = h24 >= 12 ? 'pm' : 'am';
    final min = dropAt.minute.toString().padLeft(2, '0');
    return 'Drop $h12:$min $period';
  }

  @override
  Widget build(BuildContext context) {
    final fare = vehicle.fareBreakdown;
    final rawTotal = fare.totalFare;
    final effectiveTotal =
        discountAmount > 0 ? (rawTotal - discountAmount).clamp(10.0, rawTotal) : rawTotal;
    final fareText = fareReady ? effectiveTotal.toStringAsFixed(0) : '--';
    final hasDiscount = fareReady && discountAmount > 0 && effectiveTotal < rawTotal;
    final dropText = _dropClockText();

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '$_displayName, $_capacityText, $_etaText, $dropText, ₹$fareText, $_description',
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFFFAFBFD) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected
                    ? const Color(0xFF142B45)
                    : const Color(0xFFE2E8F0),
                width: isSelected ? 1.8 : 1.0,
              ),
              boxShadow: [
                if (isSelected)
                  BoxShadow(
                    color: const Color(0xFF142B45).withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  )
                else
                  BoxShadow(
                    color: const Color(0xFF142B45).withValues(alpha: 0.02),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 48,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: _isToto
                        ? const Color(0xFFFFF9E6)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _isToto
                          ? const Color(0xFFFFC928).withValues(alpha: 0.4)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Center(
                    child: _isToto
                        ? const TotoIconWidget(size: 40)
                        : const BikeIconWidget(size: 40),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              _displayName,
                              style: const TextStyle(
                                fontFamily: 'Manrope',
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF142B45),
                                height: 1.15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (!_isToto) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE6F7F0),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'FASTEST',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.3,
                                  color: Color(0xFF0D8364),
                                  height: 1.0,
                                ),
                              ),
                            ),
                          ],
                          if (isSelected) ...[
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.check_circle,
                              size: 16,
                              color: Color(0xFF142B45),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _description,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF64748B),
                          height: 1.15,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$_etaText · $dropText · $_capacityText',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF64748B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            const Text(
                              '₹',
                              style: TextStyle(
                                fontFamily: 'Manrope',
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF142B45),
                              ),
                            ),
                            const SizedBox(width: 1),
                            Text(
                              fareText,
                              style: const TextStyle(
                                fontFamily: 'Manrope',
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF142B45),
                                height: 1.0,
                              ),
                            ),
                          ],
                        ),
                        if (hasDiscount)
                          Text(
                            '₹${rawTotal.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              color: Color(0xFF94A3B8),
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 2),
                    Material(
                      color: Colors.transparent,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onInfoTap,
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(
                            Icons.info_outline,
                            size: 17,
                            color: Color(0xFF94A3B8),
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
