import 'package:equatable/equatable.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/money.dart';

/// A reusable service preset for client bookings.
class ServiceOffering extends Equatable {
  const ServiceOffering({
    required this.id,
    required this.name,
    required this.priceMinor,
    required this.currencyCode,
    required this.durationMinutes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final int priceMinor;
  final String currencyCode;
  final int durationMinutes;
  final DateTime createdAt;
  final DateTime updatedAt;

  Currency get currency => CurrencyCatalog.byCode(currencyCode);

  Money get price => Money(minorUnits: priceMinor, currency: currency);

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'price_minor': priceMinor,
        'currency_code': currencyCode,
        'duration_minutes': durationMinutes,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  factory ServiceOffering.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final priceMinor = json['price_minor'];
    final currencyCode = json['currency_code'];
    final durationMinutes = json['duration_minutes'];
    final createdAt = json['created_at'];
    final updatedAt = json['updated_at'];

    if (id is! String ||
        id.isEmpty ||
        name is! String ||
        name.trim().isEmpty ||
        priceMinor is! int ||
        priceMinor <= 0 ||
        currencyCode is! String ||
        currencyCode.isEmpty ||
        durationMinutes is! int ||
        durationMinutes < 5 ||
        durationMinutes > 1440 ||
        createdAt is! String ||
        updatedAt is! String) {
      throw const FormatException('Invalid service catalog entry.');
    }

    return ServiceOffering(
      id: id,
      name: name.trim(),
      priceMinor: priceMinor,
      currencyCode: currencyCode,
      durationMinutes: durationMinutes,
      createdAt: DateTime.parse(createdAt),
      updatedAt: DateTime.parse(updatedAt),
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        priceMinor,
        currencyCode,
        durationMinutes,
        createdAt,
        updatedAt,
      ];
}
