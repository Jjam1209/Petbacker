import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_theme.dart';
import '../bloc/feed_bloc.dart';
import '../bloc/feed_event.dart';
import '../bloc/feed_state.dart';
import '../data/feed_repository.dart';
import 'moment_card.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  late final FeedBloc _bloc;
  final ScrollController _scrollController = ScrollController();

  // Preload trigger: when 5th-from-last item becomes visible
  static const int _preloadThreshold = 5;

  @override
  void initState() {
    super.initState();
    _bloc = FeedBloc(repo: FeedRepository());
    _bloc.add(const FeedLoadInitial());
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;

    // Estimate position of 5th-from-last item:
    // We trigger when within ~5 card heights from the end
    const cardEstimatedHeight = 320.0;
    final triggerOffset = maxScroll - (cardEstimatedHeight * _preloadThreshold);

    if (currentScroll >= triggerOffset) {
      _bloc.add(const FeedLoadMore());
    }
  }

  @override
  void dispose() {
    _bloc.close();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _bloc,
      child: Scaffold(
        backgroundColor: AppTheme.bg,
        body: RefreshIndicator(
          color: AppTheme.primary,
          backgroundColor: AppTheme.surfaceElevated,
          onRefresh: () async {
            _bloc.add(const FeedRefreshed());
            // Wait for state to reflect loaded
            await _bloc.stream.firstWhere(
              (s) =>
                  s.status == FeedStatus.loaded ||
                  s.status == FeedStatus.error ||
                  s.status == FeedStatus.noMore,
            );
          },
          child: CustomScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              // App bar
              SliverAppBar(
                floating: true,
                pinned: true,
                elevation: 0,
                backgroundColor: AppTheme.bg.withValues(alpha: 0.8),
                flexibleSpace: ClipRRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(color: Colors.transparent),
                  ),
                ),
                title: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.secondary, Color(0xFF00A080)],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.dynamic_feed_rounded,
                          color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Moments',
                      style: GoogleFonts.outfit(
                        color: AppTheme.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
                actions: [
                  BlocBuilder<FeedBloc, FeedState>(
                    builder: (context, state) => Padding(
                      padding: const EdgeInsets.only(right: 16),
                      child: Center(
                        child: _ItemCountBadge(count: state.moments.length),
                      ),
                    ),
                  ),
                ],
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(1),
                  child: Container(height: 1, color: AppTheme.border.withValues(alpha: 0.5)),
                ),
              ),

              // Content
              BlocBuilder<FeedBloc, FeedState>(
                builder: (context, state) {
                  if (state.isInitialLoading) {
                    return _ShimmerList();
                  }

                  if (state.status == FeedStatus.error && state.moments.isEmpty) {
                    return SliverFillRemaining(
                      child: _ErrorView(
                        message: state.errorMessage ?? 'Failed to load feed',
                        onRetry: () => _bloc.add(const FeedLoadInitial()),
                      ),
                    );
                  }

                  if (state.moments.isEmpty) {
                    return SliverFillRemaining(
                      child: _EmptyView(),
                    );
                  }

                  return SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        if (index < state.moments.length) {
                          return MomentCard(
                            moment: state.moments[index],
                            index: index,
                          );
                        }
                        // Footer
                        return _Footer(state: state);
                      },
                      childCount: state.moments.length + 1,
                    ),
                  );
                },
              ),
            // Bottom padding for the floating nav bar
            const SliverToBoxAdapter(
              child: SizedBox(height: 90),
            ),
          ],
        ),
      ),
    ),
    );
  }
}

class _ItemCountBadge extends StatelessWidget {
  final int count;
  const _ItemCountBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    if (count == 0) return const SizedBox();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.secondary.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.secondary.withOpacity(0.3)),
      ),
      child: Text(
        '$count',
        style: GoogleFonts.outfit(
          color: AppTheme.secondary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ShimmerList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (_, __) => const MomentCardShimmer(),
        childCount: 5,
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  final FeedState state;
  const _Footer({required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.isLoadingMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  color: AppTheme.primary,
                  strokeWidth: 2.5,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Loading more moments...',
                style: GoogleFonts.outfit(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (state.status == FeedStatus.noMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.done_all_rounded,
                  color: AppTheme.secondary, size: 28),
              const SizedBox(height: 8),
              Text(
                'You\'re all caught up!',
                style: GoogleFonts.outfit(
                  color: AppTheme.textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (state.status == FeedStatus.error) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Failed to load more',
              style: GoogleFonts.outfit(
                color: AppTheme.textMuted,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () =>
                  context.read<FeedBloc>().add(const FeedLoadMore()),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Retry'),
              style: TextButton.styleFrom(foregroundColor: AppTheme.primary),
            ),
          ],
        ),
      );
    }

    return const SizedBox(height: 24);
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.accent.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.wifi_off_rounded,
                  color: AppTheme.accent, size: 44),
            ),
            const SizedBox(height: 20),
            Text(
              'Failed to Load Feed',
              style: GoogleFonts.outfit(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: AppTheme.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inbox_rounded,
              color: AppTheme.textMuted, size: 48),
          const SizedBox(height: 16),
          Text(
            'No moments found',
            style: GoogleFonts.outfit(
              color: AppTheme.textMuted,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}
