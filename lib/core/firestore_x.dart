import 'package:cloud_firestore/cloud_firestore.dart';

typedef Json = Map<String, dynamic>;

extension JsonX on Json {
  String str(String k) => this[k] as String? ?? '';
  int integer(String k) => (this[k] as num?)?.toInt() ?? 0;
  double? number(String k) => (this[k] as num?)?.toDouble();
  bool flag(String k, [bool or = false]) => this[k] as bool? ?? or;
  List<String> strings(String k) => List<String>.from(this[k] as List? ?? const []);
  DateTime date(String k) => (this[k] as Timestamp?)?.toDate() ?? DateTime.now();
}

extension QueryX on Query<Json> {
  Stream<List<T>> watchAs<T>(T Function(String id, Json data) map) =>
      snapshots().map((s) => [for (final d in s.docs) map(d.id, d.data())]);
}
