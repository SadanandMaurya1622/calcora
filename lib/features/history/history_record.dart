import 'dart:convert';

class HistoryRecord {
  const HistoryRecord({
    required this.id,
    required this.type,
    required this.input,
    required this.created,
    this.favorite = false,
    this.currency = 'INR',
  });
  final String id, type, currency;
  final Map<String, dynamic> input;
  final DateTime created;
  final bool favorite;
  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'input': jsonEncode(input),
    'created': created.toIso8601String(),
    'favorite': favorite ? 1 : 0,
    'currency': currency,
  };
  factory HistoryRecord.fromJson(Map<String, dynamic> j) => HistoryRecord(
    id: j['id'],
    type: j['type'],
    input: Map<String, dynamic>.from(jsonDecode(j['input'])),
    created: DateTime.parse(j['created']),
    favorite: j['favorite'] == 1,
    currency: j['currency'] ?? 'INR',
  );
}

String newId() => DateTime.now().microsecondsSinceEpoch.toString();
