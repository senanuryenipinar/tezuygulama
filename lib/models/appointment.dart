enum AppointmentStatus {
  pending,
  completed,
  cancelled,
}

class Appointment {
  final String businessName;
  final DateTime date;
  final String time;
  final String staffId;
  final String staffName;
  final AppointmentStatus status;

  Appointment({
    required this.businessName,
    required this.date,
    required this.time,
    required this.staffId,
    required this.staffName,
    required this.status,
  });

  // ✅ EKSİK OLAN BUYDU
  Appointment copyWith({
    String? businessName,
    DateTime? date,
    String? time,
    String? staffId,
    String? staffName,
    AppointmentStatus? status,
  }) {
    return Appointment(
      businessName: businessName ?? this.businessName,
      date: date ?? this.date,
      time: time ?? this.time,
      staffId: staffId ?? this.staffId,
      staffName: staffName ?? this.staffName,
      status: status ?? this.status,
    );
  }
}
