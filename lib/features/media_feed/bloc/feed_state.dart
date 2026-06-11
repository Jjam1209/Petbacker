import 'package:equatable/equatable.dart';
import '../data/moment_model.dart';

enum FeedStatus { initial, loading, loaded, loadingMore, error, noMore }

class FeedState extends Equatable {
  final FeedStatus status;
  final List<Moment> moments;
  final String? nextTag;
  final String? errorMessage;

  const FeedState({
    this.status = FeedStatus.initial,
    this.moments = const [],
    this.nextTag,
    this.errorMessage,
  });

  bool get isInitialLoading => status == FeedStatus.loading && moments.isEmpty;
  bool get isLoadingMore => status == FeedStatus.loadingMore;
  bool get hasReachedMax => status == FeedStatus.noMore || nextTag == null;

  FeedState copyWith({
    FeedStatus? status,
    List<Moment>? moments,
    String? nextTag,
    String? errorMessage,
    bool clearTag = false,
  }) {
    return FeedState(
      status: status ?? this.status,
      moments: moments ?? this.moments,
      nextTag: clearTag ? null : (nextTag ?? this.nextTag),
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, moments, nextTag, errorMessage];
}
