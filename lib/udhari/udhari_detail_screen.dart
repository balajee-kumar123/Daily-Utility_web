import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'udhari_messenger.dart';
import 'udhari_models.dart';
import 'udhari_service.dart';

class UdhariDetailScreen extends StatefulWidget {
  final String personId;
  final bool openNewEntryOnStart;

  const UdhariDetailScreen({
    super.key,
    required this.personId,
    this.openNewEntryOnStart = false,
  });

  @override
  State<UdhariDetailScreen> createState() => _UdhariDetailScreenState();
}

class _EntryRowData {
  final UdhariEntry entry;
  final double runningBalance;

  const _EntryRowData({required this.entry, required this.runningBalance});
}

class _UdhariDetailScreenState extends State<UdhariDetailScreen> {
  final UdhariService _service = UdhariService.instance;

  UdhariPerson? get _person => _service.getPersonById(widget.personId);

  @override
  void initState() {
    super.initState();
    if (widget.openNewEntryOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openEntrySheet(initialIsGave: true);
      });
    }
  }

  List<_EntryRowData> _buildDisplayRows(UdhariPerson person) {
    final asc = List<UdhariEntry>.from(person.entries)
      ..sort((a, b) {
        final cmp = a.date.compareTo(b.date);
        return cmp != 0 ? cmp : a.id.compareTo(b.id);
      });

    double running = 0;
    final rows = <_EntryRowData>[];
    for (final e in asc) {
      running += e.isGave ? e.amount : -e.amount;
      if (running.abs() < 0.005) running = 0;
      rows.add(_EntryRowData(entry: e, runningBalance: running));
    }
    return rows.reversed.toList();
  }

  Future<void> _openEntrySheet({
    bool initialIsGave = true,
    UdhariEntry? existing,
  }) async {
    final savedEntry = await showModalBottomSheet<UdhariEntry>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _EntryFormSheet(
        personId: widget.personId,
        initialIsGave: existing?.isGave ?? initialIsGave,
        existing: existing,
      ),
    );
    if (!mounted) return;
    setState(() {});

    // Nayi entry save hote hi turant WhatsApp / SMS inform sheet kholega
    if (savedEntry != null && existing == null && _person != null) {
      await UdhariMessenger.showInstantInformSheet(
        context,
        person: _person!,
        latestEntry: savedEntry,
        onPhoneUpdated: () {
          if (mounted) setState(() {});
        },
      );
    }
  }

  Future<void> _settleFullBalance(UdhariPerson person) async {
    final bal = person.balance;
    if (bal == 0) return;
    final isGaveNeeded = bal < 0;
    final settleAmt = bal.abs();

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Hisab Clear Karein?'),
        content: Text(
          '${person.name} ke khate mein ${formatRupees(settleAmt)} ki ${isGaveNeeded ? "Maine Diya" : "Maine Liya"} entry jod kar balance ₹0 kar diya jayega.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F766E),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Clear ₹0'),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) return;
    final entry = _service.addEntry(
      personId: person.id,
      isGave: isGaveNeeded,
      amount: settleAmt,
      note: 'Hisab Clear (Settled)',
      date: DateTime.now(),
    );
    setState(() {});
    if (entry != null) {
      await UdhariMessenger.showInstantInformSheet(
        context,
        person: person,
        latestEntry: entry,
        onPhoneUpdated: () {
          if (mounted) setState(() {});
        },
      );
    }
  }

  Future<void> _openEditPersonDialog(UdhariPerson person) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => _EditPartyDialog(person: person),
    );
    if (updated == true && mounted) {
      setState(() {});
    }
  }

  Future<void> _confirmDeletePerson(UdhariPerson person) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Party Delete Karein?'),
        content: Text(
          '"${person.name}" aur unki saari ${person.entries.length} entries delete ho jayengi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      _service.deletePerson(person.id);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final person = _person;
    if (person == null) {
      return const Scaffold(body: SizedBox.shrink());
    }

    final bal = person.balance;
    final days = person.pendingDays;
    final since = person.pendingSinceDate;

    final balColor = bal > 0
        ? const Color(0xFF15803D)
        : bal < 0
            ? const Color(0xFFB91C1C)
            : const Color(0xFF475569);
    final balBg = bal > 0
        ? const Color(0xFFDCFCE7)
        : bal < 0
            ? const Color(0xFFFEE2E2)
            : const Color(0xFFE2E8F0);
    final balLabel = bal > 0
        ? 'Aapko Lena Hai'
        : bal < 0
            ? 'Aapko Dena Hai'
            : 'Hisab Clear Hai';

    final rows = _buildDisplayRows(person);

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5FB),
      appBar: AppBar(
        foregroundColor: Colors.white,
        elevation: 1,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0F766E), Color(0xFF0D9488)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              person.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            Text(
              person.phone.isNotEmpty ? person.phone : 'Number saved nahi hai',
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Call',
            onPressed: () => UdhariMessenger.callPerson(
              context,
              person,
              onPhoneUpdated: () {
                if (mounted) setState(() {});
              },
            ),
            icon: const Icon(Icons.call_rounded),
          ),
          IconButton(
            tooltip: 'Edit Party',
            onPressed: () => _openEditPersonDialog(person),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete Party',
            onPressed: () => _confirmDeletePerson(person),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          // Top Summary & Direct Remind Card
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: balColor.withAlpha(64), width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(10),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: balBg,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            balLabel,
                            style: TextStyle(
                              color: balColor,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (bal != 0) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 14,
                                color: days >= 15
                                    ? const Color(0xFFB91C1C)
                                    : const Color(0xFFD97706),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${formatDaysAgo(days)}${since != null ? ' (${formatShortDate(since)})' : ''}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: days >= 15
                                      ? const Color(0xFFB91C1C)
                                      : const Color(0xFFB45309),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          formatRupees(bal),
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: balColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Direct 1-Tap WhatsApp, SMS & Settle Bar
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => UdhariMessenger.sendViaWhatsApp(
                          context,
                          person,
                          onPhoneUpdated: () {
                            if (mounted) setState(() {});
                          },
                        ),
                        icon: const Icon(Icons.chat_rounded, size: 16),
                        label: const Text(
                          'WhatsApp',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => UdhariMessenger.sendViaSms(
                          context,
                          person,
                          onPhoneUpdated: () {
                            if (mounted) setState(() {});
                          },
                        ),
                        icon: const Icon(Icons.sms_rounded, size: 16),
                        label: const Text(
                          'SMS',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    if (bal != 0) ...[
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => _settleFullBalance(person),
                        icon: const Icon(Icons.done_all_rounded, size: 16),
                        label: const Text(
                          'Clear',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0F766E),
                          side: const BorderSide(color: Color(0xFF0F766E)),
                          padding: const EdgeInsets.symmetric(
                            vertical: 9,
                            horizontal: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          // Column Headers
          if (rows.isNotEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 22, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(
                      'ENTRY & DIN',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.black45,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      'DIYA',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      'LIYA',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF15803D),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Entries List
          Expanded(
            child: rows.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.receipt_long_rounded,
                            size: 56,
                            color: Colors.grey.shade300,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Abhi koi entry nahi hai.\nNeeche "MAINE DIYA ₹" dabakar amount daalo — save hote hi WhatsApp/SMS option khul jayega!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final row = rows[index];
                      final e = row.entry;
                      final rb = row.runningBalance;
                      final entryAge = daysSince(e.date);

                      return Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _openEntrySheet(existing: e),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        e.note.isEmpty
                                            ? (e.isGave
                                                ? 'Udhar diya'
                                                : 'Jama mila')
                                            : e.note,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${formatShortDate(e.date)} • ${formatDaysAgo(entryAge)}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF1F5F9),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          rb == 0
                                              ? 'Bal: ₹0'
                                              : 'Bal: ${formatRupees(rb)} ${rb > 0 ? 'Lena' : 'Dena'}',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: rb > 0
                                                ? const Color(0xFF15803D)
                                                : rb < 0
                                                    ? const Color(0xFFB91C1C)
                                                    : const Color(0xFF475569),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    e.isGave ? formatRupees(e.amount) : '',
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: Color(0xFFDC2626),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    !e.isGave ? formatRupees(e.amount) : '',
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: Color(0xFF15803D),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Bottom Action Buttons
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _openEntrySheet(initialIsGave: true),
                      icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                      label: const Text(
                        'MAINE DIYA ₹',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _openEntrySheet(initialIsGave: false),
                      icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                      label: const Text(
                        'MAINE LIYA ₹',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF15803D),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryFormSheet extends StatefulWidget {
  final String personId;
  final bool initialIsGave;
  final UdhariEntry? existing;

  const _EntryFormSheet({
    required this.personId,
    required this.initialIsGave,
    this.existing,
  });

  @override
  State<_EntryFormSheet> createState() => _EntryFormSheetState();
}

class _EntryFormSheetState extends State<_EntryFormSheet> {
  final UdhariService _service = UdhariService.instance;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;
  late bool _isGave;
  late DateTime _selectedDate;
  String? _errorText;

  static const List<int> _quickAmounts = [100, 200, 500, 1000, 2000];
  static const List<String> _quickNotes = [
    'Cash',
    'UPI',
    'Chai/Khana',
    'Petrol',
    'Kiraya',
    'Saman',
  ];

  @override
  void initState() {
    super.initState();
    _isGave = widget.initialIsGave;
    _selectedDate = widget.existing?.date ?? DateTime.now();
    _amountCtrl = TextEditingController(
      text: widget.existing == null
          ? ''
          : (widget.existing!.amount % 1 == 0
              ? widget.existing!.amount.toInt().toString()
              : widget.existing!.amount.toStringAsFixed(2)),
    );
    _noteCtrl = TextEditingController(text: widget.existing?.note ?? '');
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (!mounted || picked == null) return;
    setState(() => _selectedDate = picked);
  }

  void _save() {
    final amount = double.tryParse(_amountCtrl.text.trim());
    if (amount == null || amount <= 0) {
      setState(() => _errorText = '0 se bada sahi amount daalo.');
      return;
    }

    if (widget.existing == null) {
      final created = _service.addEntry(
        personId: widget.personId,
        isGave: _isGave,
        amount: amount,
        note: _noteCtrl.text,
        date: _selectedDate,
      );
      Navigator.pop(context, created);
    } else {
      _service.updateEntry(
        personId: widget.personId,
        entryId: widget.existing!.id,
        isGave: _isGave,
        amount: amount,
        note: _noteCtrl.text,
        date: _selectedDate,
      );
      Navigator.pop(context, widget.existing);
    }
  }

  void _deleteEntry() {
    if (widget.existing == null) return;
    _service.deleteEntry(
      personId: widget.personId,
      entryId: widget.existing!.id,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final accent = _isGave ? const Color(0xFFDC2626) : const Color(0xFF15803D);
    final isEdit = widget.existing != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isEdit ? 'Entry Edit Karein' : 'Nayi Entry',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (isEdit)
                  TextButton.icon(
                    onPressed: _deleteEntry,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: Color(0xFFDC2626),
                    ),
                    label: const Text(
                      'Delete',
                      style: TextStyle(color: Color(0xFFDC2626)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    showCheckmark: false,
                    label: Center(
                      child: Text(
                        'Maine Diya (+Lena)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: _isGave ? Colors.white : Colors.black87,
                        ),
                      ),
                    ),
                    selected: _isGave,
                    selectedColor: const Color(0xFFDC2626),
                    backgroundColor: const Color(0xFFF1F5F9),
                    onSelected: (_) => setState(() => _isGave = true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    showCheckmark: false,
                    label: Center(
                      child: Text(
                        'Maine Liya (+Dena)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: !_isGave ? Colors.white : Colors.black87,
                        ),
                      ),
                    ),
                    selected: !_isGave,
                    selectedColor: const Color(0xFF15803D),
                    backgroundColor: const Color(0xFFF1F5F9),
                    onSelected: (_) => setState(() => _isGave = false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountCtrl,
              autofocus: !isEdit,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
              decoration: InputDecoration(
                prefixText: '₹ ',
                labelText: 'Amount',
                errorText: _errorText,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: accent, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 8),
            // 1-Tap Quick Amount Chips
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: _quickAmounts.map((amt) {
                return ActionChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    '₹$amt',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      _amountCtrl.text = amt.toString();
                      _errorText = null;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _noteCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Note / Reason (optional)',
                hintText: 'e.g. Cash, UPI, Chai, Kiraya...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 6),
            // 1-Tap Quick Note Chips
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: _quickNotes.map((tag) {
                return ActionChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(tag, style: const TextStyle(fontSize: 11)),
                  onPressed: () => setState(() => _noteCtrl.text = tag),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today_rounded, size: 16),
                label: Text(
                  'Date: ${formatShortDate(_selectedDate)} (${formatDaysAgo(daysSince(_selectedDate))})',
                ),
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                isEdit ? 'Update Entry' : 'Save & Inform',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditPartyDialog extends StatefulWidget {
  final UdhariPerson person;

  const _EditPartyDialog({required this.person});

  @override
  State<_EditPartyDialog> createState() => _EditPartyDialogState();
}

class _EditPartyDialogState extends State<_EditPartyDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.person.name);
    _phoneCtrl = TextEditingController(text: widget.person.phone);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Naam likhna zaroori hai.');
      return;
    }
    UdhariService.instance.updatePerson(
      personId: widget.person.id,
      name: name,
      phone: _phoneCtrl.text,
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Party Edit Karein'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: () async {
              final picked = await UdhariMessenger.pickDeviceContact();
              if (picked != null) {
                setState(() {
                  if (picked.name.isNotEmpty) _nameCtrl.text = picked.name;
                  if (picked.phone.isNotEmpty) _phoneCtrl.text = picked.phone;
                  _error = null;
                });
              }
            },
            icon: const Icon(Icons.contacts_rounded, size: 18),
            label: const Text('Phone Contacts se Update Karein'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: 'Naam',
              errorText: _error,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Mobile Number',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}