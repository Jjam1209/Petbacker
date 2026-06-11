import 'dart:convert';

class MomentMedia {
  final String mediaFilename;
  final String contentType;

  const MomentMedia({
    required this.mediaFilename,
    required this.contentType,
  });

  factory MomentMedia.fromJson(Map<String, dynamic> json) {
    return MomentMedia(
      mediaFilename: json['media_filename']?.toString() ?? '',
      contentType: json['content_type']?.toString() ?? '',
    );
  }

  /// Returns true if this is a displayable image (not video)
  bool get isImage => contentType == 'image';
}

class Moment {
  final String id;
  final String title;
  final String description;
  final String creatorUsername;
  final String creatorAvatar;
  final String shareUrl;
  final String createdTime;
  final int commentCount;
  final int thumbsUpCount;
  final List<MomentMedia> medias;

  const Moment({
    required this.id,
    required this.title,
    required this.description,
    required this.creatorUsername,
    required this.creatorAvatar,
    required this.shareUrl,
    required this.createdTime,
    required this.commentCount,
    required this.thumbsUpCount,
    required this.medias,
  });

  /// First image URL (prefers images over videos)
  String? get firstImageUrl {
    if (medias.isEmpty) return null;
    // Prefer actual images
    final imageMedia = medias.where((m) => m.isImage).toList();
    if (imageMedia.isNotEmpty) return imageMedia.first.mediaFilename;
    return null; // don't show video thumbnails
  }

  /// Total image count
  int get imageCount => medias.where((m) => m.isImage).length;

  /// Clean description - strips JSON pet data etc.
  String get cleanDescription {
    final raw = description.trim();
    if (raw.isEmpty) return '';
    // If it looks like JSON, don't display it
    if (raw.startsWith('{') || raw.startsWith('[')) return '';
    return raw;
  }

  bool get hasContent =>
      title.isNotEmpty || cleanDescription.isNotEmpty || firstImageUrl != null;

  factory Moment.fromJson(Map<String, dynamic> json) {
    final mediaList = (json['medias'] as List<dynamic>? ?? [])
        .map((m) => MomentMedia.fromJson(m as Map<String, dynamic>))
        .toList();

    final creator = json['creator'] as Map<String, dynamic>? ?? {};

    return Moment(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString().trim() ?? '',
      description: json['description']?.toString().trim() ?? '',
      creatorUsername: creator['standard_username']?.toString() ?? 'Anonymous',
      creatorAvatar: creator['avatarImage']?.toString() ?? '',
      shareUrl: json['share_url']?.toString() ?? '',
      createdTime: json['created_time']?.toString() ?? '',
      commentCount: int.tryParse(json['comment_count']?.toString() ?? '0') ?? 0,
      thumbsUpCount: int.tryParse(json['thumbs_up_count']?.toString() ?? '0') ?? 0,
      medias: mediaList,
    );
  }
}
