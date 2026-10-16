class LessonSection {
  final String heading;
  final String body;

  const LessonSection({
    required this.heading,
    required this.body,
  });

  factory LessonSection.fromJson(Map<String, dynamic> json) {
    return LessonSection(
      heading: json['heading'] as String,
      body: json['body'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'heading': heading,
    'body': body,
  };
}

class Lesson {
  final String id;
  final String title;
  final String category; // 'health' | 'communication'
  final List<String> tags;
  final int estimatedMinutes;
  final String hook;
  final List<LessonSection> sections;
  final String? example;
  final String? commonMistake;
  final String reflection;
  final String takeaway;
  final String source;
  final String reviewDate;
  final String publishedAt;

  const Lesson({
    required this.id,
    required this.title,
    required this.category,
    required this.tags,
    required this.estimatedMinutes,
    required this.hook,
    required this.sections,
    this.example,
    this.commonMistake,
    required this.reflection,
    required this.takeaway,
    required this.source,
    required this.reviewDate,
    required this.publishedAt,
  });
}

class UserStreak {
  final String userId;
  int currentStreak;
  int longestStreak;
  String? lastCompletedDate;

  UserStreak({
    required this.userId,
    required this.currentStreak,
    required this.longestStreak,
    this.lastCompletedDate,
  });

  factory UserStreak.fromJson(Map<String, dynamic> json) {
    return UserStreak(
      userId: json['userId'] as String? ?? 'local',
      currentStreak: json['currentStreak'] as int? ?? 0,
      longestStreak: json['longestStreak'] as int? ?? 0,
      lastCompletedDate: json['lastCompletedDate'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'currentStreak': currentStreak,
    'longestStreak': longestStreak,
    'lastCompletedDate': lastCompletedDate,
  };
}

class OnboardingData {
  final String focusArea; // 'health' | 'communication' | 'both'
  final String lessonTime; // 'morning' | 'evening' | 'surprise'
  final String? name;

  const OnboardingData({
    required this.focusArea,
    required this.lessonTime,
    this.name,
  });

  factory OnboardingData.fromJson(Map<String, dynamic> json) {
    return OnboardingData(
      focusArea: json['focusArea'] as String? ?? 'both',
      lessonTime: json['lessonTime'] as String? ?? 'morning',
      name: json['name'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'focusArea': focusArea,
    'lessonTime': lessonTime,
    if (name != null) 'name': name,
  };
}
