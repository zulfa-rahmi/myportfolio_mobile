import 'package:json_annotation/json_annotation.dart';

part 'experience.g.dart';

/// Experience entry that mirrors the DRF `ExperienceSerializer`.
///
/// Server-controlled fields (id, labels, star info) are never sent back in
/// POST/PUT bodies, hence `includeToJson: false`.
@JsonSerializable(fieldRename: FieldRename.snake)
class Experience {
  const Experience({
    this.id,
    required this.title,
    required this.organization,
    required this.description,
    this.category = 'full-time',
    this.categoryDisplay = '',
    this.thumbnail,
    required this.startedAt,
    this.endedAt,
    this.isCurrent = false,
    this.startedLabel = '',
    this.endedLabel,
    this.starCount = 0,
    this.isStarred = false,
    this.starredByNames = const <String>[],
  });

  factory Experience.fromJson(Map<String, dynamic> json) =>
      _$ExperienceFromJson(json);

  @JsonKey(includeToJson: false)
  final String? id;

  final String title;
  final String organization;
  final String description;

  /// Server value, e.g. `internship` or `full-time`.
  @JsonKey(defaultValue: 'full-time')
  final String category;

  @JsonKey(includeToJson: false, defaultValue: '')
  final String categoryDisplay;

  /// Optional thumbnail URL (nullable on the server).
  final String? thumbnail;

  /// ISO date (`yyyy-MM-dd`), the format expected by DRF `DateField`.
  ///
  /// Nullable because the API can return `null` for entries without a start
  /// date; the form always supplies a value when creating a new entry.
  final String? startedAt;
  final String? endedAt;

  @JsonKey(defaultValue: false)
  final bool isCurrent;

  @JsonKey(includeToJson: false, defaultValue: '')
  final String startedLabel;

  @JsonKey(includeToJson: false)
  final String? endedLabel;

  @JsonKey(includeToJson: false, defaultValue: 0)
  final int starCount;

  @JsonKey(includeToJson: false, defaultValue: false)
  final bool isStarred;

  @JsonKey(includeToJson: false, defaultValue: <String>[])
  final List<String> starredByNames;

  Map<String, dynamic> toJson() => _$ExperienceToJson(this);

  /// Human readable category, falling back to the raw server value.
  String get categoryLabel =>
      categoryDisplay.isEmpty ? category : categoryDisplay;

  /// Period such as `Jan 2025 - Sekarang`. Missing dates are left out.
  String get periodLabel {
    final start = startedLabel.isNotEmpty ? startedLabel : (startedAt ?? '');
    final end = isCurrent ? 'Sekarang' : (endedLabel ?? '');

    if (start.isEmpty && end.isEmpty) return '-';
    if (start.isEmpty) return end;
    if (end.isEmpty) return start;
    return '$start - $end';
  }
}
