import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/theme/app_theme.dart';
import '../data/moment_model.dart';

class MomentCard extends StatelessWidget {
  final Moment moment;
  final int index;

  const MomentCard({super.key, required this.moment, required this.index});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Media with floating tags
          if (moment.firstImageUrl != null)
            Stack(
              children: [
                _MediaImage(url: moment.firstImageUrl!),
                // Gradient overlay at the bottom of the image for contrast
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          AppTheme.surfaceCard.withValues(alpha: 0.8),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.6, 1.0],
                      ),
                    ),
                  ),
                ),
                // Creator Badge floating over image
                Positioned(
                  left: 16,
                  bottom: 16,
                  right: 16,
                  child: _CreatorRow(moment: moment),
                ),
                // Image count badge floating top right
                if (moment.imageCount > 1)
                  Positioned(
                    top: 16,
                    right: 16,
                    child: GlassContainer(
                      borderRadius: 20,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      blur: 15,
                      color: Colors.black.withValues(alpha: 0.3),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.photo_library_rounded,
                              color: Colors.white, size: 14),
                          const SizedBox(width: 6),
                          Text(
                            '1 / ${moment.imageCount}',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),

          // Content section
          Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: moment.firstImageUrl != null ? 16 : 20,
              bottom: 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // If no image, show creator here
                if (moment.firstImageUrl == null) ...[
                  _CreatorRow(moment: moment, darkText: true),
                  const SizedBox(height: 16),
                ],

                // Title
                if (moment.title.isNotEmpty)
                  Text(
                    moment.title,
                    style: GoogleFonts.outfit(
                      color: AppTheme.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                      letterSpacing: 0.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                if (moment.title.isNotEmpty &&
                    moment.cleanDescription.isNotEmpty)
                  const SizedBox(height: 8),

                // Description
                if (moment.cleanDescription.isNotEmpty)
                  Text(
                    moment.cleanDescription,
                    style: GoogleFonts.outfit(
                      color: AppTheme.textSecondary,
                      fontSize: 14,
                      height: 1.5,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),

                const SizedBox(height: 16),

                // Interaction bar
                _InteractionBar(moment: moment),
              ],
            ),
          ),
        ],
      ),
    )
        .animate(delay: Duration(milliseconds: 30 * (index % 10)))
        .fadeIn(duration: 500.ms)
        .slideY(begin: 0.08, curve: Curves.easeOutQuart);
  }
}

class _InteractionBar extends StatelessWidget {
  final Moment moment;
  const _InteractionBar({required this.moment});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              _InteractionButton(
                icon: Icons.favorite_rounded,
                count: moment.thumbsUpCount > 0 ? moment.thumbsUpCount : null,
                color: AppTheme.accent,
              ),
              const SizedBox(width: 16),
              _InteractionButton(
                icon: Icons.chat_bubble_rounded,
                count: moment.commentCount > 0 ? moment.commentCount : null,
                color: AppTheme.secondary,
              ),
            ],
          ),
          Icon(Icons.share_rounded, color: AppTheme.textMuted, size: 20),
        ],
      ),
    );
  }
}

class _InteractionButton extends StatelessWidget {
  final IconData icon;
  final int? count;
  final Color color;

  const _InteractionButton({
    required this.icon,
    this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon,
            color: count != null ? color : AppTheme.textMuted, size: 20),
        if (count != null) ...[
          const SizedBox(width: 6),
          Text(
            '$count',
            style: GoogleFonts.outfit(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ],
    );
  }
}

class _CreatorRow extends StatelessWidget {
  final Moment moment;
  final bool darkText;
  const _CreatorRow({required this.moment, this.darkText = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Avatar
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
                color: darkText
                    ? AppTheme.border
                    : Colors.white.withValues(alpha: 0.5),
                width: 2),
            boxShadow: [
              if (!darkText)
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 8,
                )
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: moment.creatorAvatar.isNotEmpty
              ? CachedNetworkImage(
                  imageUrl: moment.creatorAvatar,
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => const _AvatarFallback(),
                  placeholder: (_, __) => const _AvatarFallback(),
                )
              : const _AvatarFallback(),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                moment.creatorUsername,
                style: GoogleFonts.outfit(
                  color: darkText ? AppTheme.textPrimary : Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  shadows: darkText
                      ? null
                      : [
                          const Shadow(
                            color: Colors.black54,
                            blurRadius: 4,
                          )
                        ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (moment.createdTime.isNotEmpty)
                Text(
                  _formatTime(moment.createdTime),
                  style: GoogleFonts.outfit(
                    color: darkText
                        ? AppTheme.textMuted
                        : Colors.white.withValues(alpha: 0.8),
                    fontSize: 12,
                    shadows: darkText
                        ? null
                        : [
                            const Shadow(
                              color: Colors.black54,
                              blurRadius: 4,
                            )
                          ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatTime(String raw) {
    try {
      final dt = DateTime.parse(raw);
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      if (diff.inDays < 7) return '${diff.inDays}d ago';
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return raw;
    }
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.surfaceElevated,
      child: const Icon(Icons.person_rounded,
          color: AppTheme.textMuted, size: 20),
    );
  }
}

class _MediaImage extends StatelessWidget {
  final String url;
  const _MediaImage({required this.url});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 4 / 3, // slightly taller ratio for more immersive feel
      child: CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        placeholder: (_, __) => Shimmer.fromColors(
          baseColor: AppTheme.surfaceElevated,
          highlightColor: AppTheme.border,
          child: Container(color: AppTheme.surfaceElevated),
        ),
        errorWidget: (_, __, ___) => Container(
          color: AppTheme.surfaceElevated,
          child: const Center(
            child: Icon(Icons.broken_image_rounded,
                color: AppTheme.textMuted, size: 40),
          ),
        ),
      ),
    );
  }
}

class MomentCardShimmer extends StatelessWidget {
  const MomentCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppTheme.surfaceCard,
      highlightColor: AppTheme.surfaceElevated,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 4 / 3,
              child: Container(color: AppTheme.surfaceElevated),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 16,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    height: 14,
                    width: MediaQuery.of(context).size.width * 0.6,
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    height: 40,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
