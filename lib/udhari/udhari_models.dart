String formatRupees(double amount) {
  final absVal = amount.abs();
  final isWhole = (absVal - absVal.roundToDouble()).abs() < 0.005;
  final raw = isWhole ? absVal.round().toString() : absVal.toStringAsFixed(2);
  final parts = raw.split('.');
  final intPart = parts[0];

  String formattedInt;
  if (intPart.length <= 3) {
    formattedInt = intPart;
  } else {
    final last3 = intPart.substring(intPart.length - 3);
    final rest = intPart.substring(0, intPart.length - 3);
    final buffer = StringBuffer();
    for (int i = 0; i < rest.length; i++) {
      if (i > 0 && (rest.length - i) % 2 == 0) {
        buffer.write(',');
      }
      buffer.write(rest[i]);
    }
    formattedInt = '${buffer.toString()},$last3';
  }

  final decPart = parts.length > 1 ? '.${parts[1]}' : '';
  return '₹$formattedInt$decPart';
}

String formatShortDate(DateTime dt) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
}

int daysSince(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(date.year, date.month, date.day);
  final diff = today.difference(target).inDays;
  return diff < 0 ? 0 : diff;
}

String formatDaysAgo(int days) {
  if (days <= 0) return 'Aaj';
  if (days == 1) return 'Kal (1 din)';
  return '$days din ho gaye';
}

String getInitials(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts[0][0].toUpperCase();
  return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
}

class UdhariEntry {
  final String id;
  final bool isGave; // true = Maine Diya (Lena), false = Maine Liya (Dena)
  final double amount;
  final String note;
  final DateTime date;

  const UdhariEntry({
    required this.id,
    required this.isGave,
    required this.amount,
    required this.note,
    required this.date,
  });

  UdhariEntry copyWith({
    String? id,
    bool? isGave,
    double? amount,
    String? note,
    DateTime? date,
  }) {
    return UdhariEntry(
      id: id ?? this.id,
      isGave: isGave ?? this.isGave,
      amount: amount ?? this.amount,
      note: note ?? this.note,
      date: date ?? this.date,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'isGave': isGave,
        'amount': amount,
        'note': note,
        'date': date.toIso8601String(),
      };

  factory UdhariEntry.fromJson(Map<String, dynamic> json) {
    final rawAmount = json['amount'];
    final amount = rawAmount is num
        ? rawAmount.toDouble()
        : (double.tryParse(rawAmount?.toString() ?? '') ?? 0.0);
    return UdhariEntry(
      id: (json['id'] ?? '').toString(),
      isGave: json['isGave'] == true,
      amount: amount,
      note: (json['note'] ?? '').toString(),
      date: DateTime.tryParse((json['date'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}

class UdhariPerson {
  final String id;
  String name;
  String phone;
  final List<UdhariEntry> entries;

  UdhariPerson({
    required this.id,
    required this.name,
    this.phone = '',
    List<UdhariEntry>? entries,
  }) : entries = entries ?? [];

  /// Positive = Aapko lena hai | Negative = Aapko dena hai
  double get balance {
    double total = 0;
    for (final e in entries) {
      total += e.isGave ? e.amount : -e.amount;
    }
    return total.abs() < 0.005 ? 0 : total;
  }

  double get totalGave {
    double sum = 0;
    for (final e in entries) {
      if (e.isGave) sum += e.amount;
    }
    return sum;
  }

  double get totalGot {
    double sum = 0;
    for (final e in entries) {
      if (!e.isGave) sum += e.amount;
    }
    return sum;
  }

  DateTime? get lastActivityDate {
    if (entries.isEmpty) return null;
    DateTime latest = entries.first.date;
    for (final e in entries) {
      if (e.date.isAfter(latest)) latest = e.date;
    }
    return latest;
  }

  /// Current pending udhari kis date se chal rahi hai
  DateTime? get pendingSinceDate {
    if (entries.isEmpty || balance == 0) return null;
    final asc = List<UdhariEntry>.from(entries)
      ..sort((a, b) {
        final cmp = a.date.compareTo(b.date);
        return cmp != 0 ? cmp : a.id.compareTo(b.id);
      });

    double running = 0;
    DateTime? cycleStart;
    for (final e in asc) {
      final prev = running;
      running += e.isGave ? e.amount : -e.amount;
      if (running.abs() < 0.005) {
        running = 0;
        cycleStart = null;
      } else if (prev == 0 || (prev > 0 && running < 0) || (prev < 0 && running > 0)) {
        cycleStart = e.date;
      }
    }
    return cycleStart ?? asc.last.date;
  }

  int get pendingDays {
    final since = pendingSinceDate;
    if (since == null) return 0;
    return daysSince(since);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'entries': entries.map((e) => e.toJson()).toList(),
      };

  factory UdhariPerson.fromJson(Map<String, dynamic> json) {
    final rawEntries = json['entries'];
    final list = <UdhariEntry>[];
    if (rawEntries is List) {
      for (final item in rawEntries) {
        if (item is Map) {
          list.add(UdhariEntry.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return UdhariPerson(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      entries: list,
    );
  }
}