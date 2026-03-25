import 'package:flutter/material.dart';
import 'package:smart_attendance/core/constants/app_colors.dart';

/// ============================================================
/// SKELETON LOADING WIDGET
///
/// Provides shimmer effect for loading states
/// ============================================================

class SkeletonLoading extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;
  final Color? baseColor;
  final Color? highlightColor;

  const SkeletonLoading({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.borderRadius = 8,
    this.baseColor,
    this.highlightColor,
  });

  @override
  State<SkeletonLoading> createState() => _SkeletonLoadingState();
}

class _SkeletonLoadingState extends State<SkeletonLoading>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _animation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              stops: [
                (_animation.value - 0.3).clamp(0.0, 1.0),
                _animation.value.clamp(0.0, 1.0),
                (_animation.value + 0.3).clamp(0.0, 1.0),
              ],
              colors: [
                widget.baseColor ?? Colors.grey[300]!,
                widget.highlightColor ?? Colors.grey[100]!,
                widget.baseColor ?? Colors.grey[300]!,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Skeleton for list items
class SkeletonListItem extends StatelessWidget {
  final bool showAvatar;
  final bool showSubtitle;
  final double avatarSize;

  const SkeletonListItem({
    super.key,
    this.showAvatar = true,
    this.showSubtitle = true,
    this.avatarSize = 48,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          if (showAvatar) ...[
            const SkeletonLoading(width: 48, height: 48, borderRadius: 24),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SkeletonLoading(width: 150, height: 14),
                if (showSubtitle) ...[
                  const SizedBox(height: 8),
                  const SkeletonLoading(width: 100, height: 12),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Skeleton for card
class SkeletonCard extends StatelessWidget {
  final int itemCount;
  final double height;

  const SkeletonCard({super.key, this.itemCount = 3, this.height = 120});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(
            itemCount,
            (index) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SkeletonLoading(
                width: index == 0 ? 100 : double.infinity,
                height: 14,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Skeleton for data table
class SkeletonDataTable extends StatelessWidget {
  final int rows;
  final int columns;

  const SkeletonDataTable({super.key, this.rows = 5, this.columns = 4});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Header row
        Row(
          children: List.generate(
            columns,
            (index) => Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: SkeletonLoading(height: 20, borderRadius: 4),
              ),
            ),
          ),
        ),
        // Data rows
        ...List.generate(
          rows,
          (rowIndex) => Row(
            children: List.generate(
              columns,
              (colIndex) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: SkeletonLoading(height: 16, borderRadius: 4),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Skeleton for profile
class SkeletonProfile extends StatelessWidget {
  const SkeletonProfile({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Avatar
          const Center(
            child: SkeletonLoading(width: 100, height: 100, borderRadius: 50),
          ),
          const SizedBox(height: 24),
          // Name
          const Center(
            child: SkeletonLoading(width: 150, height: 24, borderRadius: 4),
          ),
          const SizedBox(height: 32),
          // Info items
          for (var i = 0; i < 5; i++) ...[
            const SkeletonLoading(
              width: double.infinity,
              height: 48,
              borderRadius: 8,
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

/// Shimmer overlay for images
class ShimmerImage extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const ShimmerImage({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SkeletonLoading(
        width: width,
        height: height,
        baseColor: Colors.grey[400],
        highlightColor: Colors.grey[200],
      ),
    );
  }
}

/// Loading shimmer wrapper
class ShimmerWrapper extends StatelessWidget {
  final bool isLoading;
  final Widget child;
  final Widget? loadingChild;

  const ShimmerWrapper({
    super.key,
    required this.isLoading,
    required this.child,
    this.loadingChild,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return loadingChild ?? const _DefaultLoadingIndicator();
    }
    return child;
  }
}

class _DefaultLoadingIndicator extends StatelessWidget {
  const _DefaultLoadingIndicator();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(color: AppColors.emeraldPrimary),
    );
  }
}
