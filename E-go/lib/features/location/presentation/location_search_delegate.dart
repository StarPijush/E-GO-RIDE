import 'dart:async';

import 'package:flutter/material.dart';
import 'package:e_go/app/theme/index.dart';
import 'package:e_go/features/location/data/location_repository.dart';
import 'package:e_go/features/location/domain/location_model.dart';
import 'package:e_go/shared/widgets/common.dart';

/// E-GO location search delegate for destination search.
class EGoLocationSearchDelegate extends SearchDelegate<LocationSearchResult?> {
  EGoLocationSearchDelegate({required this.repository});

  final LocationRepository repository;

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear, color: EGoColors.grey500),
          onPressed: () => query = '',
          tooltip: 'Clear',
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back, color: EGoColors.onSurface),
      onPressed: () => close(context, null),
      tooltip: 'Back',
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildSearchResults(context);
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return _buildSearchResults(context);
  }

  Widget _buildSearchResults(BuildContext context) {
    return _DebouncedSearchResults(
      key: ValueKey(query),
      query: query,
      repository: repository,
      onSelect: (result) => close(context, result),
    );
  }

  @override
  ThemeData appBarTheme(BuildContext context) {
    return Theme.of(context).copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: EGoColors.white,
        foregroundColor: EGoColors.onSurface,
        elevation: 0,
        surfaceTintColor: EGoColors.white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: EGoTypography.bodyMedium.copyWith(color: EGoColors.grey500),
        border: InputBorder.none,
        contentPadding: EdgeInsets.zero,
      ),
    );
  }
}

class _DebouncedSearchResults extends StatefulWidget {
  const _DebouncedSearchResults({
    super.key,
    required this.query,
    required this.repository,
    required this.onSelect,
  });

  final String query;
  final LocationRepository repository;
  final ValueChanged<LocationSearchResult> onSelect;

  @override
  State<_DebouncedSearchResults> createState() =>
      _DebouncedSearchResultsState();
}

class _DebouncedSearchResultsState extends State<_DebouncedSearchResults> {
  Timer? _timer;
  List<LocationSearchResult> _results = const [];
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _scheduleSearch();
  }

  void _scheduleSearch() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 250), _search);
  }

  Future<void> _search() async {
    try {
      final results = await widget.repository.searchPlaces(widget.query);
      if (!mounted) return;
      setState(() {
        _results = results;
        _loading = false;
        _failed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    if (_failed) {
      return EGoEmptyState(
        icon: const Icon(Icons.error_outline),
        title: 'Search failed',
        subtitle: 'Please try again',
      );
    }
    if (_results.isEmpty && widget.query.isNotEmpty) {
      return EGoEmptyState(
        icon: const Icon(Icons.location_off),
        title: 'No results found',
        subtitle: 'Try a different search term',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(EGoSpacing.lg),
      itemCount: _results.length,
      separatorBuilder: (_, __) => const SizedBox(height: EGoSpacing.xs),
      itemBuilder: (context, index) => _LocationSearchResultTile(
        result: _results[index],
        onTap: () => widget.onSelect(_results[index]),
      ),
    );
  }
}

class _LocationSearchResultTile extends StatelessWidget {
  const _LocationSearchResultTile({required this.result, required this.onTap});

  final LocationSearchResult result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final iconData = iconForPlaceType(result.type);

    return Material(
      color: Colors.transparent,
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(EGoSpacing.sm),
          decoration: BoxDecoration(
            color: EGoColors.brandPrimaryLight,
            borderRadius: BorderRadius.circular(EGoSpacing.radiusMedium),
          ),
          child: Icon(
            iconData,
            color: EGoColors.brandPrimary,
            size: EGoSpacing.iconMedium,
          ),
        ),
        title: Text(
          result.name,
          style: EGoTypography.bodyMedium,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          result.hasUnverifiedCoordinates
              ? '${result.address} · Coordinates unverified'
              : result.address,
          style: EGoTypography.bodySmall.copyWith(
            color: EGoColors.onSurfaceVariant,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(
          Icons.chevron_right,
          color: EGoColors.grey400,
          size: EGoSpacing.iconMedium,
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(EGoSpacing.radiusLarge),
        ),
        tileColor: EGoColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: EGoSpacing.md,
          vertical: EGoSpacing.xs,
        ),
      ),
    );
  }
}
