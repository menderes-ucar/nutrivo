import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../data/firestore_profile_repositories.dart';
import '../domain/profile.dart';

final dietitianRepositoryProvider = Provider<DietitianRepository>((ref) =>
    FirestoreDietitianRepository(
        ref.watch(firestoreProvider), ref.watch(storageProvider)));
final healthRepositoryProvider = Provider<HealthRepository>(
    (ref) => FirestoreHealthRepository(ref.watch(firestoreProvider)));

final dietitianProvider = StreamProvider.autoDispose.family<DietitianProfile?, String>(
    (ref, id) => ref.watch(dietitianRepositoryProvider).watch(id));
final listedDietitiansProvider = StreamProvider.autoDispose(
    (ref) => ref.watch(dietitianRepositoryProvider).watchListed());
final healthProvider = StreamProvider.autoDispose.family<HealthProfile, String>(
    (ref, id) => ref.watch(healthRepositoryProvider).watch(id));
final measurementsProvider = StreamProvider.autoDispose
    .family<List<Measurement>, String>(
        (ref, id) => ref.watch(healthRepositoryProvider).watchMeasurements(id));
