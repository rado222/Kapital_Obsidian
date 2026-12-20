import 'package:equatable/equatable.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/financial_transaction.dart';

class Client extends Equatable {
  const Client({
    required this.id,
    required this.name,
    required this.colorArgb,
    required this.createdAt,
    required this.updatedAt,
    this.phone,
    this.note,
  });

  final String id;
  final String name;
  final String? phone;
  final String? note;
  final int colorArgb;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts[0].substring(0, 1)}${parts[1].substring(0, 1)}'
        .toUpperCase();
  }

  @override
  List<Object?> get props => [id, name, phone, note, colorArgb];
}

enum AppointmentStatus {
  scheduled('scheduled', 'Запланирован', 'Scheduled'),
  completed('completed', 'Оплачено', 'Paid'),
  cancelled('cancelled', 'Отменён', 'Cancelled');

  const AppointmentStatus(this.storageKey, this.labelRu, this.labelEn);
  final String storageKey;
  final String labelRu;
  final String labelEn;

  String label(bool isEn) => isEn ? labelEn : labelRu;

  static AppointmentStatus fromKey(String key) {
    return AppointmentStatus.values.firstWhere(
      (e) => e.storageKey == key,
      orElse: () => AppointmentStatus.scheduled,
    );
  }
}

class ClientAppointment extends Equatable {
  const ClientAppointment({
    required this.id,
    required this.clientId,
    required this.serviceTitle,
    required this.scheduledAt,
    required this.durationMinutes,
    required this.priceMinor,
    required this.currency,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.accountId,
    this.transactionId,
    this.note,
  });

  final String id;
  final String clientId;
  final String serviceTitle;
  final DateTime scheduledAt;
  final int durationMinutes;
  final int priceMinor;
  final Currency currency;
  final AppointmentStatus status;
  final String? accountId;
  final String? transactionId;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  Money get price => Money(minorUnits: priceMinor, currency: currency);

  @override
  List<Object?> get props => [
        id,
        clientId,
        serviceTitle,
        scheduledAt,
        durationMinutes,
        priceMinor,
        currency.code,
        status,
        accountId,
        transactionId,
        note,
      ];
}

class ClientRevenueStat extends Equatable {
  const ClientRevenueStat({
    required this.client,
    required this.totalRevenueInBase,
    required this.completedVisitsCount,
    required this.upcomingCount,
    this.upcomingAppointments = const [],
    this.allAppointments = const [],
    this.incomeTransactions = const [],
    this.lastVisitAt,
  });

  final Client client;
  final Money totalRevenueInBase;
  final int completedVisitsCount;
  final int upcomingCount;
  final List<ClientAppointment> upcomingAppointments;
  final List<ClientAppointment> allAppointments;
  final List<FinancialTransaction> incomeTransactions;
  final DateTime? lastVisitAt;

  int get paymentCount => incomeTransactions.length;

  Money get averagePaymentInBase => paymentCount > 0
      ? Money(
          minorUnits: totalRevenueInBase.minorUnits ~/ paymentCount,
          currency: totalRevenueInBase.currency,
        )
      : Money.zero(totalRevenueInBase.currency);

  ClientAppointment? get nextAppointment =>
      upcomingAppointments.isEmpty ? null : upcomingAppointments.first;

  @override
  List<Object?> get props => [
        client,
        totalRevenueInBase,
        completedVisitsCount,
        upcomingCount,
        upcomingAppointments,
        allAppointments,
        incomeTransactions,
        lastVisitAt,
      ];
}

/// Reusable price and duration defaults for services offered to clients.
///
/// Appointments keep their own title, price, currency, and duration snapshots,
/// so editing a catalog entry never changes historical bookings.
class ServiceOffering extends Equatable {
  const ServiceOffering({
    required this.id,
    required this.name,
    required this.priceMinor,
    required this.currency,
    required this.durationMinutes,
    this.description,
    this.isActive = true,
  });

  final String id;
  final String name;
  final String? description;
  final int priceMinor;
  final Currency currency;
  final int durationMinutes;
  final bool isActive;

  Money get price => Money(minorUnits: priceMinor, currency: currency);

  factory ServiceOffering.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final priceMinor = json['price_minor'];
    final currencyCode = json['currency_code'];
    final durationMinutes = json['duration_minutes'];

    if (id is! String || id.trim().isEmpty ||
        name is! String || name.trim().isEmpty ||
        priceMinor is! int || priceMinor < 0 ||
        currencyCode is! String ||
        durationMinutes is! int ||
        durationMinutes < 5 || durationMinutes > 1440) {
      throw const FormatException('Invalid service catalog entry.');
    }

    return ServiceOffering(
      id: id,
      name: name.trim(),
      description: json['description'] is String
          ? (json['description'] as String).trim()
          : null,
      priceMinor: priceMinor,
      currency: CurrencyCatalog.byCode(currencyCode),
      durationMinutes: durationMinutes,
      isActive: json['is_active'] is bool ? json['is_active'] as bool : true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'price_minor': priceMinor,
        'currency_code': currency.code,
        'duration_minutes': durationMinutes,
        'is_active': isActive,
      };

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        priceMinor,
        currency.code,
        durationMinutes,
        isActive,
      ];
}
