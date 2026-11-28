import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:e_go/app/app_state.dart';
import 'package:e_go/app/router.dart';
import 'package:e_go/core/mock_pricing.dart';
import 'package:e_go/features/booking/data/booking_repository.dart';

/// E-GO Trip Completed Screen.
///
/// Designed strictly to match the E-GO mobile design system and reference specs.
/// Reconciles all ride data from authoritative [RideRecord], [VehicleOption],
/// and [MockDriver] models.
class TripCompletedScreen extends StatefulWidget {
  const TripCompletedScreen({
    super.key,
    this.initialShowRatingSheet = false,
  });

  /// Optional flag to automatically open the rating bottom sheet on load.
  final bool initialShowRatingSheet;

  @override
  State<TripCompletedScreen> createState() => _TripCompletedScreenState();
}

class _TripCompletedScreenState extends State<TripCompletedScreen> {
  bool _copied = false;
  bool _fareBreakdownExpanded = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialShowRatingSheet) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openRatingModal(context);
        }
      });
    }
  }

  void _copyTripId(String tripId) {
    if (tripId.isEmpty || tripId == '—') return;
    Clipboard.setData(ClipboardData(text: tripId));
    setState(() {
      _copied = true;
    });

    Future.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) {
        setState(() {
          _copied = false;
        });
      }
    });
  }

  void _openRatingModal(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return _TripRatingBottomSheet(
          driverName: context.read<AppState>().assignedDriver?.name ??
              context.read<AppState>().currentRide?.driver?.name,
        );
      },
    );
  }

  void _handleBackToHome(BuildContext context) {
    final appState = context.read<AppState>();
    appState.completeTripAndReturnHome();
    Navigator.pushNamedAndRemoveUntil(
      context,
      EGoRouter.home,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final ride = appState.currentRide;
    final vehicle = appState.selectedVehicle;
    final driver = appState.assignedDriver ?? ride?.driver;

    // Authoritative Fare
    final fareBreakdown = ride?.fareBreakdown ?? vehicle?.fareBreakdown;
    final double? totalFare = fareBreakdown?.totalFare;
    final String formattedFare = totalFare != null
        ? totalFare.toStringAsFixed(totalFare.truncateToDouble() == totalFare ? 0 : 2)
        : '—';

    // Authoritative Trip Details
    final vehicleName = vehicle?.name ??
        (ride?.vehicleType == VehicleType.toto
            ? 'E-Rickshaw'
            : ride?.vehicleName ?? 'E-Rickshaw');
    final vehicleNumber = driver?.vehicleNumber;

    final fromLocation = ride?.pickupLocation.label ??
        appState.pickupLocation?.label ??
        'Pickup location';

    final toLocation = ride?.destinationLocation.label ??
        appState.destinationLocation?.label ??
        'Destination';

    final driverName = driver?.name ?? 'Driver details unavailable';

    final paymentMethodLabel = (ride?.paymentMethod == PaymentMethod.upi ||
            appState.paymentMethod == PaymentMethod.upi)
        ? 'UPI'
        : 'Cash';

    final tripId = ride?.tripId ??
        ride?.id ??
        appState.createdOrderId ??
        '—';

    final isRated = ride?.rating != null && ride!.rating! > 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA), // Cloud White
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24.0,
                          vertical: 16.0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const SizedBox(height: 8),

                            // 2.1 Success Indicator
                            _buildSuccessIndicator(),

                            const SizedBox(height: 20),

                            // 2.2 Completion Heading
                            _buildHeadingSection(),

                            const SizedBox(height: 24),

                            // 2.3 Total Fare Card (with expandable breakdown)
                            _buildFareCard(
                              formattedFare: formattedFare,
                              breakdown: fareBreakdown,
                              paymentMethodLabel: paymentMethodLabel,
                            ),

                            const SizedBox(height: 16),

                            // PHASE 3 — Trip Details Card
                            _buildTripDetailsCard(
                              vehicleName: vehicleName,
                              vehicleNumber: vehicleNumber,
                              fromLocation: fromLocation,
                              toLocation: toLocation,
                              driverName: driverName,
                              paymentMethod: paymentMethodLabel,
                              tripId: tripId,
                            ),

                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),

                    // PHASE 4 & 5 — Bottom CTAs
                    _buildBottomActionSection(
                      context: context,
                      isRated: isRated,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSuccessIndicator() {
    return Container(
      width: 84,
      height: 84,
      decoration: BoxDecoration(
        color: const Color(0xFF16A34A), // Success green
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xFF15803D), // Deep green border
          width: 2.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A15803D),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: const Center(
        child: Icon(
          Icons.check_rounded,
          color: Colors.white,
          size: 44,
        ),
      ),
    );
  }

  Widget _buildHeadingSection() {
    return Column(
      children: [
        const Text(
          "You've arrived!",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: Color(0xFF142B45), // Deep Navy
            letterSpacing: -0.5,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Your trip is complete.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: Color(0xFF8490A0), // Muted grey
          ),
        ),
      ],
    );
  }

  Widget _buildFareCard({
    required String formattedFare,
    required FareBreakdown? breakdown,
    required String paymentMethodLabel,
  }) {
    return InkWell(
      onTap: () {
        if (breakdown != null) {
          setState(() {
            _fareBreakdownExpanded = !_fareBreakdownExpanded;
          });
        }
      },
      borderRadius: BorderRadius.circular(22),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF16A34A), // Success green matching reference
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: const Color(0xFF15803D),
            width: 1,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            const Text(
              'TOTAL FARE',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '₹$formattedFare',
              style: const TextStyle(
                fontFamily: 'Manrope',
                fontSize: 40,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.5,
                height: 1.1,
              ),
            ),
            if (breakdown != null && _fareBreakdownExpanded) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.only(top: 12),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: Color(0xFF166534),
                      width: 1,
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    _buildBreakdownRow(
                      'Base fare',
                      '₹${breakdown.baseFare.toStringAsFixed(0)}',
                    ),
                    const SizedBox(height: 6),
                    _buildBreakdownRow(
                      'Distance (${breakdown.distanceKm.toStringAsFixed(1)} km)',
                      '₹${breakdown.distanceFare.toStringAsFixed(0)}',
                    ),
                    const SizedBox(height: 6),
                    _buildBreakdownRow(
                      'Platform fee',
                      '₹${breakdown.platformFee.toStringAsFixed(0)}',
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.only(top: 6),
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(
                            color: Color(0xFF166534),
                            width: 1,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total ($paymentMethodLabel)',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            '₹${breakdown.totalFare.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBreakdownRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            color: Color(0xFFBBF7D0), // Soft light green
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildTripDetailsCard({
    required String vehicleName,
    required String? vehicleNumber,
    required String fromLocation,
    required String toLocation,
    required String driverName,
    required String paymentMethod,
    required String tripId,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFE5E9EF),
          width: 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08142B45),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Row 1 — Vehicle
          _buildDetailRow(
            icon: const Icon(
              Icons.pedal_bike_rounded,
              size: 19,
              color: Color(0xFF142B45),
            ),
            label: 'Vehicle',
            valueWidget: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  vehicleName,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF142B45),
                  ),
                ),
                if (vehicleNumber != null && vehicleNumber.isNotEmpty)
                  Text(
                    vehicleNumber,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF8490A0),
                      letterSpacing: 0.2,
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE5E9EF)),

          // Row 2 — From
          _buildDetailRow(
            icon: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: const Color(0xFF142B45),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0x20142B45),
                  width: 3,
                ),
              ),
            ),
            label: 'From',
            value: fromLocation,
          ),
          const Divider(height: 1, color: Color(0xFFE5E9EF)),

          // Row 3 — To
          _buildDetailRow(
            icon: const Icon(
              Icons.location_on,
              size: 20,
              color: Color(0xFFFFC928), // Yellow destination marker
            ),
            label: 'To',
            value: toLocation,
          ),
          const Divider(height: 1, color: Color(0xFFE5E9EF)),

          // Row 4 — Driver
          _buildDetailRow(
            icon: const Icon(
              Icons.person_outline_rounded,
              size: 20,
              color: Color(0xFF142B45),
            ),
            label: 'Driver',
            value: driverName,
          ),
          const Divider(height: 1, color: Color(0xFFE5E9EF)),

          // Row 5 — Payment
          _buildDetailRow(
            icon: const Icon(
              Icons.payments_outlined,
              size: 20,
              color: Color(0xFF142B45),
            ),
            label: 'Payment',
            value: paymentMethod,
          ),
          const Divider(height: 1, color: Color(0xFFE5E9EF)),

          // Row 6 — Trip ID
          _buildDetailRow(
            icon: const Icon(
              Icons.receipt_long_outlined,
              size: 20,
              color: Color(0xFF142B45),
            ),
            label: 'Trip ID',
            valueWidget: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    tripId,
                    style: const TextStyle(
                      fontFamily: 'Courier', // Monospace feel
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF142B45),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 4),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    InkWell(
                      key: const Key('copy_trip_id_button'),
                      onTap: () => _copyTripId(tripId),
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.all(4.0),
                        child: Icon(
                          _copied ? Icons.check : Icons.copy_rounded,
                          size: 15,
                          color: _copied
                              ? const Color(0xFF16A34A)
                              : const Color(0xFF8490A0),
                        ),
                      ),
                    ),
                    if (_copied)
                      Positioned(
                        top: -24,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF142B45),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Copied!',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow({
    required Widget icon,
    required String label,
    String? value,
    Widget? valueWidget,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 13.5),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: Center(child: icon),
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Color(0xFF8490A0),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: valueWidget ??
                  Text(
                    value ?? '—',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF142B45),
                    ),
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActionSection({
    required BuildContext context,
    required bool isRated,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Primary Button: Rate your ride / Rated
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              key: const Key('rate_ride_button'),
              onPressed: isRated ? null : () => _openRatingModal(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFC928), // Toto Gold
                foregroundColor: const Color(0xFF142B45),
                disabledBackgroundColor: const Color(0xFFFFF0B8),
                disabledForegroundColor: const Color(0x88142B45),
                elevation: 0,
                shape: roundedRectangleRadius(9999),
                shadowColor: const Color(0x73FFC928),
              ),
              child: Text(
                isRated ? 'Ride Rated ★' : 'Rate your ride',
                style: const TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Secondary Action: Back to home
          InkWell(
            key: const Key('back_to_home_button'),
            onTap: () => _handleBackToHome(context),
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 6.0, horizontal: 16.0),
              child: Text(
                'Back to home',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF8490A0),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),

          // Home Indicator
          Container(
            width: 128,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0x33142B45),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}

RoundedRectangleBorder roundedRectangleRadius(double radius) {
  return RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(radius),
  );
}

/// Rating Modal Bottom Sheet matching the HTML reference:
/// Title: "How was your ride?"
/// Subtitle: "Your feedback helps keep rides with [Driver] safe and reliable."
/// Star rating 1 to 5 with descriptions.
/// Selectable feedback tags.
/// Submit rating button.
class _TripRatingBottomSheet extends StatefulWidget {
  const _TripRatingBottomSheet({
    this.driverName,
  });

  final String? driverName;

  @override
  State<_TripRatingBottomSheet> createState() => _TripRatingBottomSheetState();
}

class _TripRatingBottomSheetState extends State<_TripRatingBottomSheet> {
  int _rating = 0;
  final Set<String> _selectedTags = {};
  bool _isSubmitting = false;

  static const List<String> _availableTags = [
    'Safe driving',
    'Friendly driver',
    'Smooth ride',
    'On-time pickup',
    'Clean vehicle',
    'Affordable fare',
  ];

  String _getRatingDescription(int rating) {
    switch (rating) {
      case 1:
        return 'Poor';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      case 4:
        return 'Very good';
      case 5:
        return 'Excellent';
      default:
        return 'Select rating';
    }
  }

  void _toggleTag(String tag) {
    setState(() {
      if (_selectedTags.contains(tag)) {
        _selectedTags.remove(tag);
      } else {
        _selectedTags.add(tag);
      }
    });
  }

  Future<void> _submitRating() async {
    if (_rating == 0 || _isSubmitting) return;

    setState(() {
      _isSubmitting = true;
    });

    final appState = context.read<AppState>();
    final tagsList = _selectedTags.toList();
    final comment = tagsList.isNotEmpty ? tagsList.join(', ') : null;

    try {
      await appState.submitRating(
        rating: _rating,
        comment: comment,
        tags: tagsList,
      );

      if (mounted) {
        Navigator.pop(context); // Close bottom sheet
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Thank you! Rating submitted successfully.'),
            backgroundColor: Color(0xFF142B45),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not submit rating. Please try again.'),
            backgroundColor: Color(0xFFBA1A1A),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final driverName = widget.driverName ?? 'your driver';

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        12,
        24,
        MediaQuery.of(context).viewInsets.bottom + 28,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 48,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE5E9EF),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Title & Close Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'How was your ride?',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF142B45),
                  letterSpacing: -0.2,
                ),
              ),
              InkWell(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF1F5F9),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: Color(0xFF8490A0),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Supporting Text
          RichText(
            text: TextSpan(
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                color: Color(0xFF8490A0),
              ),
              children: [
                const TextSpan(text: 'Your feedback helps keep rides with '),
                TextSpan(
                  text: driverName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF142B45),
                  ),
                ),
                const TextSpan(text: ' safe and reliable.'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 5-Star Rating Row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final starIndex = index + 1;
              final isFilled = starIndex <= _rating;

              return IconButton(
                key: Key('rating_star_$starIndex'),
                onPressed: () {
                  setState(() {
                    _rating = starIndex;
                  });
                },
                iconSize: 36,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                icon: Icon(
                  Icons.star_rounded,
                  color: isFilled
                      ? const Color(0xFFFFC928) // Gold
                      : const Color(0xFFE5E9EF), // Unselected
                ),
              );
            }),
          ),
          const SizedBox(height: 4),

          // Rating Description
          Center(
            child: Text(
              _getRatingDescription(_rating),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF142B45),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Feedback Tags Section
          const Text(
            'What went well?',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xB3142B45), // Navy 70%
            ),
          ),
          const SizedBox(height: 8),

          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _availableTags.map((tag) {
              final isSelected = _selectedTags.contains(tag);

              return InkWell(
                key: Key('tag_$tag'),
                onTap: () => _toggleTag(tag),
                borderRadius: BorderRadius.circular(9999),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFFFFF8E5)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(9999),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFFFFC928)
                          : const Color(0xFFE5E9EF),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    tag,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: const Color(0xFF142B45),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          // Submit Button
          SizedBox(
            height: 48,
            child: ElevatedButton(
              key: const Key('submit_rating_btn'),
              onPressed: (_rating == 0 || _isSubmitting)
                  ? null
                  : _submitRating,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFC928),
                foregroundColor: const Color(0xFF142B45),
                disabledBackgroundColor: const Color(0xFFFFF4D2),
                disabledForegroundColor: const Color(0x66142B45),
                elevation: 0,
                shape: roundedRectangleRadius(9999),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF142B45),
                      ),
                    )
                  : const Text(
                      'Submit rating',
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
