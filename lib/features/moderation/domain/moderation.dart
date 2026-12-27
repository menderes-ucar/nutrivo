enum ReportReason { spam, abuse, fake, other }

class Report {
  const Report({
    this.id = '',
    required this.reporterId,
    required this.targetId,
    required this.targetName,
    required this.reason,
    this.details = '',
    this.evidence = '',
  });
  final String id, reporterId, targetId, targetName, details, evidence;
  final ReportReason reason;
}

class Review {
  const Review({required this.clientId, required this.stars, required this.comment});
  final String clientId, comment;
  final int stars;
}

abstract interface class ModerationRepository {
  Future<void> report(Report report);
  Stream<Set<String>> watchBlocked(String uid);
  Future<void> setBlocked(String uid, String otherId, bool blocked);
  Stream<List<Review>> watchReviews(String dietitianId);
  Future<void> review(String dietitianId, Review review);
}
