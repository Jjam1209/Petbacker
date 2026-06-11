import 'package:equatable/equatable.dart';

abstract class FeedEvent extends Equatable {
  const FeedEvent();
  @override
  List<Object?> get props => [];
}

class FeedLoadInitial extends FeedEvent {
  const FeedLoadInitial();
}

class FeedLoadMore extends FeedEvent {
  const FeedLoadMore();
}

class FeedRefreshed extends FeedEvent {
  const FeedRefreshed();
}
