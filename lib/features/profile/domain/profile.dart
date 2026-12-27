import 'dart:typed_data';

enum Verification { pending, approved, rejected }

class DietitianProfile {
  const DietitianProfile({
    required this.id,
    required this.name,
    this.title = '',
    this.bio = '',
    this.city = '',
    this.phone = '',
    this.showPhone = false,
    this.photoUrl = '',
    this.documentPath = '',
    this.education = const [],
    this.certificates = const [],
    this.specialties = const [],
    this.languages = const [],
    this.experienceYears = 0,
    this.accepting = true,
    this.verification = Verification.pending,
    this.ratingSum = 0,
    this.ratingCount = 0,
    this.inviteCode = '',
  });

  final String id, name, title, bio, city, phone, photoUrl, documentPath, inviteCode;
  final bool showPhone, accepting;
  final List<String> education, certificates, specialties, languages;
  final int experienceYears, ratingSum, ratingCount;
  final Verification verification;

  double get rating => ratingCount == 0 ? 0 : ratingSum / ratingCount;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    return q.isEmpty ||
        [name, city, title, ...specialties, ...languages]
            .any((s) => s.toLowerCase().contains(q));
  }
}

class HealthProfile {
  const HealthProfile({
    this.birthYear = 0,
    this.gender = '',
    this.heightCm,
    this.weightKg,
    this.targetKg,
    this.activity = '',
    this.goal = '',
    this.allergies = '',
    this.conditions = '',
    this.medications = '',
    this.dislikes = '',
    this.notes = '',
    this.consent = false,
  });

  final int birthYear;
  final String gender, activity, goal, allergies, conditions, medications, dislikes, notes;
  final double? heightCm, weightKg, targetKg;
  final bool consent;

  double? get bmi {
    final h = heightCm, w = weightKg;
    if (h == null || w == null || h <= 0) return null;
    return w / ((h / 100) * (h / 100));
  }
}

class Measurement {
  const Measurement({required this.at, required this.weightKg, this.waistCm});
  final DateTime at;
  final double weightKg;
  final double? waistCm;
}

abstract interface class DietitianRepository {
  Stream<DietitianProfile?> watch(String id);
  Stream<List<DietitianProfile>> watchListed();
  Future<DietitianProfile?> findByCode(String code);
  Future<void> save(DietitianProfile profile);
  Future<void> uploadPhoto(String id, Uint8List bytes);
  Future<void> uploadDocument(String id, Uint8List bytes);
}

abstract interface class HealthRepository {
  Stream<HealthProfile> watch(String clientId);
  Future<void> save(String clientId, HealthProfile profile);
  Stream<List<Measurement>> watchMeasurements(String clientId);
  Future<void> addMeasurement(String clientId, Measurement m);
}
