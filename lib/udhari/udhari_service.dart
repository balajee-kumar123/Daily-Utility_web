import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'udhari_models.dart';

class UdhariService {
  UdhariService._();
  static final UdhariService instance = UdhariService._();

  static const String _storageKey = 'daily_utility_udhari_khata_v1';

  final List<UdhariPerson> _persons = [];
  int _counter = 0;
  bool _initialized = false;

  String _nextId() => '${DateTime.now().microsecondsSinceEpoch}_${++_counter}';

  List<UdhariPerson> get persons => List.unmodifiable(_persons);

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.trim().isNotEmpty) {
        importJson(raw, saveAfter: false);
      }
    } catch (_) {}
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, exportJson());
    } catch (_) {}
  }

  UdhariPerson? getPersonById(String id) {
    for (final p in _persons) {
      if (p.id == id) return p;
    }
    return null;
  }

  double get totalToGet {
    double sum = 0;
    for (final p in _persons) {
      final b = p.balance;
      if (b > 0) sum += b;
    }
    return sum;
  }

  double get totalToGive {
    double sum = 0;
    for (final p in _persons) {
      final b = p.balance;
      if (b < 0) sum += b.abs();
    }
    return sum;
  }

  double get netBalance {
    final net = totalToGet - totalToGive;
    return net.abs() < 0.005 ? 0 : net;
  }

  UdhariPerson addPerson({required String name, String phone = ''}) {
    final person = UdhariPerson(
      id: _nextId(),
      name: name.trim(),
      phone: phone.trim(),
    );
    _persons.insert(0, person);
    unawaited(_persist());
    return person;
  }

  void updatePerson({
    required String personId,
    required String name,
    String phone = '',
  }) {
    final person = getPersonById(personId);
    if (person == null) return;
    person.name = name.trim();
    person.phone = phone.trim();
    unawaited(_persist());
  }

  void deletePerson(String personId) {
    _persons.removeWhere((p) => p.id == personId);
    unawaited(_persist());
  }

  UdhariEntry? addEntry({
    required String personId,
    required bool isGave,
    required double amount,
    required String note,
    required DateTime date,
  }) {
    final person = getPersonById(personId);
    if (person == null) return null;
    final entry = UdhariEntry(
      id: _nextId(),
      isGave: isGave,
      amount: amount,
      note: note.trim(),
      date: date,
    );
    person.entries.add(entry);
    unawaited(_persist());
    return entry;
  }

  void updateEntry({
    required String personId,
    required String entryId,
    required bool isGave,
    required double amount,
    required String note,
    required DateTime date,
  }) {
    final person = getPersonById(personId);
    if (person == null) return;
    final idx = person.entries.indexWhere((e) => e.id == entryId);
    if (idx == -1) return;
    person.entries[idx] = person.entries[idx].copyWith(
      isGave: isGave,
      amount: amount,
      note: note.trim(),
      date: date,
    );
    unawaited(_persist());
  }

  void deleteEntry({required String personId, required String entryId}) {
    final person = getPersonById(personId);
    if (person == null) return;
    person.entries.removeWhere((e) => e.id == entryId);
    unawaited(_persist());
  }

  /// Inform ya Reminder message automatically banata hai (dinon ke hisaab se)
  String buildSmartMessage(UdhariPerson person, {UdhariEntry? latestEntry}) {
    final name = person.name.trim();
    final bal = person.balance;
    final days = person.pendingDays;
    final since = person.pendingSinceDate;

    // Agar abhi-abhi nayi entry dali hai toh inform message banao
    if (latestEntry != null) {
      final entryAmt = formatRupees(latestEntry.amount);
      final dateStr = formatShortDate(latestEntry.date);
      final notePart =
          latestEntry.note.isNotEmpty ? ' (${latestEntry.note})' : '';
      final entryDays = daysSince(latestEntry.date);
      final timeInfo =
          entryDays == 0 ? 'aaj ($dateStr)' : '$dateStr ($entryDays din pehle)';

      if (latestEntry.isGave) {
        final totalPart = bal > 0
            ? ' Kul baaki (Lena): ${formatRupees(bal)}${days > 0 ? ' ($days din se)' : ''}.'
            : '';
        return 'Namaste $name, $timeInfo ko aapko $entryAmt$notePart udhar diya gaya hai.$totalPart';
      } else {
        final statusPart = bal > 0
            ? ' Ab kul ${formatRupees(bal)} baaki hai.'
            : bal == 0
                ? ' Ab hisab bilkul clear (₹0) ho gaya hai!'
                : ' Ab mujhe aapko ${formatRupees(bal.abs())} dena hai.';
        return 'Namaste $name, $timeInfo ko aapse $entryAmt$notePart jama mila.$statusPart';
      }
    }

    // Normal Reminder message (kitne din ho gaye ke saath)
    if (bal > 0) {
      final amt = formatRupees(bal);
      final sinceText = since != null ? ' (${formatShortDate(since)} se)' : '';
      if (days <= 0) {
        return 'Namaste $name, aaj aapke khate mein $amt udhar darj hai. Kripya suvidha anusar bhugtan kar dein. Dhanyawad!';
      } else if (days == 1) {
        return 'Namaste $name, yaad dilana tha ki aapke khate mein $amt baaki hai (kal se$sinceText). Kripya suvidha anusar bhugtan kar dein. Dhanyawad!';
      } else {
        return 'Namaste $name, yaad dilana tha ki aapke khate mein $amt baaki hai, jise liye hue $days din ho gaye hain$sinceText. Kripya jald bhugtan kar dein. Dhanyawad!';
      }
    } else if (bal < 0) {
      return 'Namaste $name, hamare hisab ke anusar mujhe aapko ${formatRupees(bal.abs())} dena hai.';
    }
    return 'Namaste $name, hamara khata hisab bilkul clear (₹0) hai. Dhanyawad!';
  }

  String exportJson() {
    return jsonEncode(_persons.map((p) => p.toJson()).toList());
  }

  String? importJson(String raw, {bool saveAfter = true}) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'JSON backup text khaali hai.';
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! List) return 'Invalid format: JSON list honi chahiye.';
      final parsed = <UdhariPerson>[];
      for (final item in decoded) {
        if (item is! Map) return 'Invalid party data mila.';
        final rawPerson =
            UdhariPerson.fromJson(Map<String, dynamic>.from(item));
        final fixedEntries = rawPerson.entries
            .map((e) => e.id.isEmpty ? e.copyWith(id: _nextId()) : e)
            .toList();
        parsed.add(
          UdhariPerson(
            id: rawPerson.id.isEmpty ? _nextId() : rawPerson.id,
            name: rawPerson.name.isEmpty ? 'Unknown' : rawPerson.name,
            phone: rawPerson.phone,
            entries: fixedEntries,
          ),
        );
      }
      _persons
        ..clear()
        ..addAll(parsed);
      if (saveAfter) unawaited(_persist());
      return null;
    } catch (_) {
      return 'JSON read nahi hua — format check karke dobara paste karo.';
    }
  }
}