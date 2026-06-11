import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/feed_repository.dart';
import 'feed_event.dart';
import 'feed_state.dart';

class FeedBloc extends Bloc<FeedEvent, FeedState> {
  final FeedRepository _repo;

  FeedBloc({required FeedRepository repo})
      : _repo = repo,
        super(const FeedState()) {
    on<FeedLoadInitial>(_onLoadInitial);
    on<FeedLoadMore>(_onLoadMore);
    on<FeedRefreshed>(_onRefreshed);
  }

  Future<void> _onLoadInitial(
    FeedLoadInitial event,
    Emitter<FeedState> emit,
  ) async {
    if (state.status == FeedStatus.loading) return;
    emit(state.copyWith(status: FeedStatus.loading, moments: [], clearTag: true));
    try {
      final result = await _repo.fetchMoments();
      final hasMore = result.nextTag != null && result.moments.isNotEmpty;
      emit(FeedState(
        status: hasMore ? FeedStatus.loaded : FeedStatus.noMore,
        moments: result.moments,
        nextTag: result.nextTag,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: FeedStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onLoadMore(
    FeedLoadMore event,
    Emitter<FeedState> emit,
  ) async {
    // Guard: don't load if already loading, errored, or no more pages
    if (state.isLoadingMore ||
        state.status == FeedStatus.error ||
        state.hasReachedMax) return;

    emit(state.copyWith(status: FeedStatus.loadingMore));
    try {
      final result = await _repo.fetchMoments(tagHeader: state.nextTag);
      final newMoments = [...state.moments, ...result.moments];
      final hasMore = result.nextTag != null && result.moments.isNotEmpty;
      emit(FeedState(
        status: hasMore ? FeedStatus.loaded : FeedStatus.noMore,
        moments: newMoments,
        nextTag: result.nextTag,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: FeedStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onRefreshed(
    FeedRefreshed event,
    Emitter<FeedState> emit,
  ) async {
    add(const FeedLoadInitial());
  }
}
