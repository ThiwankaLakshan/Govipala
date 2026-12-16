import 'json_helpers.dart';

class UserStats {
  final int totalUsers;
  final int farmers;
  final int owners;
  final int bothRoles;
  final int admins;
  final int activeUsers;
  final int suspendedUsers;

  const UserStats({
    required this.totalUsers,
    required this.farmers,
    required this.owners,
    required this.bothRoles,
    required this.admins,
    required this.activeUsers,
    required this.suspendedUsers,
  });

  factory UserStats.fromJson(Map<String, dynamic> json) {
    return UserStats(
      totalUsers: parseInt(json['total_users']),
      farmers: parseInt(json['farmers']),
      owners: parseInt(json['owners']),
      bothRoles: parseInt(json['both_roles']),
      admins: parseInt(json['admins']),
      activeUsers: parseInt(json['active_users']),
      suspendedUsers: parseInt(json['suspended_users']),
    );
  }
}

class MachineStats {
  final int totalMachines;
  final int activeMachines;
  final int inactiveMachines;

  const MachineStats({
    required this.totalMachines,
    required this.activeMachines,
    required this.inactiveMachines,
  });

  factory MachineStats.fromJson(Map<String, dynamic> json) {
    return MachineStats(
      totalMachines: parseInt(json['total_machines']),
      activeMachines: parseInt(json['active_machines']),
      inactiveMachines: parseInt(json['inactive_machines']),
    );
  }
}

class BookingStats {
  final int totalBookings;
  final int pendingBookings;
  final int confirmedBookings;
  final int inProgressBookings;
  final int completedBookings;
  final int cancelledBookings;
  final int bookingsToday;

  const BookingStats({
    required this.totalBookings,
    required this.pendingBookings,
    required this.confirmedBookings,
    required this.inProgressBookings,
    required this.completedBookings,
    required this.cancelledBookings,
    required this.bookingsToday,
  });

  factory BookingStats.fromJson(Map<String, dynamic> json) {
    return BookingStats(
      totalBookings: parseInt(json['total_bookings']),
      pendingBookings: parseInt(json['pending_bookings']),
      confirmedBookings: parseInt(json['confirmed_bookings']),
      inProgressBookings: parseInt(json['in_progress_bookings']),
      completedBookings: parseInt(json['completed_bookings']),
      cancelledBookings: parseInt(json['cancelled_bookings']),
      bookingsToday: parseInt(json['bookings_today']),
    );
  }
}

class AdminDashboardStats {
  final UserStats users;
  final MachineStats machines;
  final BookingStats bookings;

  const AdminDashboardStats({
    required this.users,
    required this.machines,
    required this.bookings,
  });

  factory AdminDashboardStats.fromJson(Map<String, dynamic> json) {
    return AdminDashboardStats(
      users: UserStats.fromJson(json['users'] as Map<String, dynamic>? ?? {}),
      machines: MachineStats.fromJson(json['machines'] as Map<String, dynamic>? ?? {}),
      bookings: BookingStats.fromJson(json['bookings'] as Map<String, dynamic>? ?? {}),
    );
  }
}
