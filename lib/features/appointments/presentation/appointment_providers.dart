import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../auth/domain/auth.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/firestore_appointment_repository.dart';
import '../domain/appointment.dart';

final appointmentRepositoryProvider = Provider<AppointmentRepository>(
    (ref) => FirestoreAppointmentRepository(ref.watch(firestoreProvider)));

final appointmentsProvider =
    StreamProvider.autoDispose<List<Appointment>>((ref) {
  final me = ref.watch(meProvider);
  return ref
      .watch(appointmentRepositoryProvider)
      .watchFor(me.id, asDietitian: me.role == UserRole.dietitian);
});
