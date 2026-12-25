class BodyProportions {
  const BodyProportions({
    this.shoulderScale = 1.0,
    this.waistScale = 0.98,
    this.limbThickness = 1.0,
    this.heightScale = 1.0,
  });

  final double shoulderScale;
  final double waistScale;
  final double limbThickness;
  final double heightScale;

  BodyProportions copyWith({
    double? shoulderScale,
    double? waistScale,
    double? limbThickness,
    double? heightScale,
  }) =>
      BodyProportions(
        shoulderScale: shoulderScale ?? this.shoulderScale,
        waistScale: waistScale ?? this.waistScale,
        limbThickness: limbThickness ?? this.limbThickness,
        heightScale: heightScale ?? this.heightScale,
      );

  Map<String, dynamic> toJson() => {
        'shoulderScale': shoulderScale,
        'waistScale': waistScale,
        'limbThickness': limbThickness,
        'heightScale': heightScale,
      };

  factory BodyProportions.fromJson(Map<String, dynamic> j) => BodyProportions(
        shoulderScale: (j['shoulderScale'] as num?)?.toDouble() ?? 1.0,
        waistScale: (j['waistScale'] as num?)?.toDouble() ?? 0.98,
        limbThickness: (j['limbThickness'] as num?)?.toDouble() ?? 1.0,
        heightScale: (j['heightScale'] as num?)?.toDouble() ?? 1.0,
      );
}

class AthleteProfile {
  const AthleteProfile({
    this.displayName = 'Athlete',
    this.signedInEmail,
    this.heightCm = 178,
    this.weightKg = 76,
    this.age = 24,
    this.sex = 'Male',
    this.experienceLevel = 'Intermediate',
    this.daysPerWeek = 4,
    this.sessionMinutes = 35,
    this.sleepQuality = 'Good (7-8h)',
    this.activityLevel = 'Moderate',
    this.primaryGoal = 'Build Muscle',
    this.optionalFocus = 'Chest & Push-Ups',
    this.gear = const ['Bodyweight', 'Pull-Up Bar'],
    this.injuries = const [],
    this.prs = const {'pushup': 22, 'pullup': 7, 'squat': 45, 'plank': 75},
    this.baselineMaxes = const {'pushup': 20, 'pullup': 6, 'squat': 40, 'plank': 60},
    this.proportions = const BodyProportions(),
    this.scanPhotos = const {},
    this.geminiApiKey = '',
    this.onboardingComplete = false,
  });

  final String displayName;
  final String? signedInEmail;
  final int heightCm;
  final double weightKg;
  final int age;
  final String sex;
  final String experienceLevel;
  final int daysPerWeek;
  final int sessionMinutes;
  final String sleepQuality;
  final String activityLevel;
  final String primaryGoal;
  final String optionalFocus;
  final List<String> gear;
  final List<String> injuries;
  final Map<String, int> prs;
  final Map<String, int> baselineMaxes;
  final BodyProportions proportions;
  final Map<String, String> scanPhotos; // front, left, back, right -> local file path
  final String geminiApiKey;
  final bool onboardingComplete;

  double get bmi {
    final hM = (heightCm / 100.0).clamp(1.2, 2.4);
    return weightKg / (hM * hM);
  }

  AthleteProfile copyWith({
    String? displayName,
    String? signedInEmail,
    int? heightCm,
    double? weightKg,
    int? age,
    String? sex,
    String? experienceLevel,
    int? daysPerWeek,
    int? sessionMinutes,
    String? sleepQuality,
    String? activityLevel,
    String? primaryGoal,
    String? optionalFocus,
    List<String>? gear,
    List<String>? injuries,
    Map<String, int>? prs,
    Map<String, int>? baselineMaxes,
    BodyProportions? proportions,
    Map<String, String>? scanPhotos,
    String? geminiApiKey,
    bool? onboardingComplete,
  }) =>
      AthleteProfile(
        displayName: displayName ?? this.displayName,
        signedInEmail: signedInEmail ?? this.signedInEmail,
        heightCm: heightCm ?? this.heightCm,
        weightKg: weightKg ?? this.weightKg,
        age: age ?? this.age,
        sex: sex ?? this.sex,
        experienceLevel: experienceLevel ?? this.experienceLevel,
        daysPerWeek: daysPerWeek ?? this.daysPerWeek,
        sessionMinutes: sessionMinutes ?? this.sessionMinutes,
        sleepQuality: sleepQuality ?? this.sleepQuality,
        activityLevel: activityLevel ?? this.activityLevel,
        primaryGoal: primaryGoal ?? this.primaryGoal,
        optionalFocus: optionalFocus ?? this.optionalFocus,
        gear: gear ?? this.gear,
        injuries: injuries ?? this.injuries,
        prs: prs ?? this.prs,
        baselineMaxes: baselineMaxes ?? this.baselineMaxes,
        proportions: proportions ?? this.proportions,
        scanPhotos: scanPhotos ?? this.scanPhotos,
        geminiApiKey: geminiApiKey ?? this.geminiApiKey,
        onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      );

  Map<String, dynamic> toJson() => {
        'displayName': displayName,
        'signedInEmail': signedInEmail,
        'heightCm': heightCm,
        'weightKg': weightKg,
        'age': age,
        'sex': sex,
        'experienceLevel': experienceLevel,
        'daysPerWeek': daysPerWeek,
        'sessionMinutes': sessionMinutes,
        'sleepQuality': sleepQuality,
        'activityLevel': activityLevel,
        'primaryGoal': primaryGoal,
        'optionalFocus': optionalFocus,
        'gear': gear,
        'injuries': injuries,
        'prs': prs,
        'baselineMaxes': baselineMaxes,
        'proportions': proportions.toJson(),
        'scanPhotos': scanPhotos,
        'geminiApiKey': geminiApiKey,
        'onboardingComplete': onboardingComplete,
      };

  factory AthleteProfile.fromJson(Map<String, dynamic> j) => AthleteProfile(
        displayName: j['displayName'] as String? ?? 'Athlete',
        signedInEmail: j['signedInEmail'] as String?,
        heightCm: (j['heightCm'] as num?)?.toInt() ?? 178,
        weightKg: (j['weightKg'] as num?)?.toDouble() ?? 76.0,
        age: (j['age'] as num?)?.toInt() ?? 24,
        sex: j['sex'] as String? ?? 'Male',
        experienceLevel: j['experienceLevel'] as String? ?? 'Intermediate',
        daysPerWeek: (j['daysPerWeek'] as num?)?.toInt() ?? 4,
        sessionMinutes: (j['sessionMinutes'] as num?)?.toInt() ?? 35,
        sleepQuality: j['sleepQuality'] as String? ?? 'Good (7-8h)',
        activityLevel: j['activityLevel'] as String? ?? 'Moderate',
        primaryGoal: j['primaryGoal'] as String? ?? 'Build Muscle',
        optionalFocus: j['optionalFocus'] as String? ?? 'Chest & Push-Ups',
        gear: (j['gear'] as List<dynamic>? ?? ['Bodyweight', 'Pull-Up Bar'])
            .map((e) => e.toString())
            .toList(),
        injuries: (j['injuries'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
        prs: (j['prs'] as Map<String, dynamic>? ??
                {'pushup': 22, 'pullup': 7, 'squat': 45, 'plank': 75})
            .map((k, v) => MapEntry(k, (v as num).toInt())),
        baselineMaxes: (j['baselineMaxes'] as Map<String, dynamic>? ??
                {'pushup': 20, 'pullup': 6, 'squat': 40, 'plank': 60})
            .map((k, v) => MapEntry(k, (v as num).toInt())),
        proportions: j['proportions'] is Map<String, dynamic>
            ? BodyProportions.fromJson(j['proportions'] as Map<String, dynamic>)
            : const BodyProportions(),
        scanPhotos: (j['scanPhotos'] as Map<String, dynamic>? ?? {})
            .map((k, v) => MapEntry(k, v.toString())),
        geminiApiKey: j['geminiApiKey'] as String? ?? '',
        onboardingComplete: j['onboardingComplete'] as bool? ?? false,
      );
}
