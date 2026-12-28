import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'udhari/udhari_detail_screen.dart';
import 'udhari/udhari_messenger.dart';
import 'udhari/udhari_models.dart';
import 'udhari/udhari_service.dart';

class UdhariScreen extends StatefulWidget {
  const UdhariScreen({super.key});

  @override
  State<UdhariScreen> createState() => _UdhariScreenState();
}

class _UdhariScreenState extends State<UdhariScreen> {
  final UdhariService _service = UdhariService.instance;
  final TextEditingController _searchCtrl = TextEditingController();
  String _filter = 'All'; // All, Lena, Dena, Clear

  @override
  void initState() {
    super.initState();
    _loadSavedData();
  }

  Future<void> _loadSavedData() async {
    await _service.init();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<UdhariPerson> get _filteredPersons {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _service.persons.where((p) {
      final matchesQuery = q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          p.phone.toLowerCase().contains(q);
      if (!matchesQuery) return false;

      final b = p.balance;
      switch (_filter) {
        case 'Lena':
          return b > 0;
        case 'Dena':
          return b < 0;
        case 'Clear':
          return b == 0;
        default:
          return true;
      }
    }).toList();
  }

  Future<void> _openAddPersonDialog() async {
    final created = await showDialog<UdhariPerson>(
      context: context,
      builder: (_) => const _AddPartyDialog(),
    );
    if (created == null || !mounted) return;
    setState(() {});
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UdhariDetailScreen(
          personId: created.id,
          openNewEntryOnStart: true,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openBackupSheet() async {
    final restored = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _BackupSheet(),
    );
    if (restored == true && mounted) {
      setState(() {});
    }
  }

  Widget _summaryCol(String label, String value, Color color, {String? sub}) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
          if (sub != null)
            Text(
              sub,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final toGet = _service.totalToGet;
    final toGive = _service.totalToGive;
    final net = _service.netBalance;
    final list = _filteredPersons;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5FB),
      appBar: AppBar(
        foregroundColor: Colors.white,
        elevation: 1,
        title: const Text(
          'Udhari Khata',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.3),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0F766E), Color(0xFF0D9488)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Backup / Restore',
            onPressed: _openBackupSheet,
            icon: const Icon(Icons.save_alt_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          // Top Summary Card
          Container(
            margin: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF0D9488).withAlpha(56)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(10),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                _summaryCol(
                  'Lena Hai',
                  formatRupees(toGet),
                  const Color(0xFF15803D),
                ),
                Container(width: 1, height: 34, color: Colors.grey.shade200),
                _summaryCol(
                  'Dena Hai',
                  formatRupees(toGive),
                  const Color(0xFFB91C1C),
                ),
                Container(width: 1, height: 34, color: Colors.grey.shade200),
                _summaryCol(
                  'Net Hisab',
                  formatRupees(net),
                  net > 0
                      ? const Color(0xFF15803D)
                      : net < 0
                          ? const Color(0xFFB91C1C)
                          : const Color(0xFF475569),
                  sub: net > 0
                      ? 'Lena'
                      : net < 0
                          ? 'Dena'
                          : 'Clear',
                ),
              ],
            ),
          ),

          // Search Box
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _searchCtrl.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.clear_rounded, size: 18),
                      ),
                hintText: 'Naam ya phone number search karo...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
              ),
            ),
          ),

          // Filter Chips
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
            child: Row(
              children: ['All', 'Lena', 'Dena', 'Clear'].map((f) {
                final selected = _filter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      f == 'Lena'
                          ? 'Lena Hai'
                          : f == 'Dena'
                              ? 'Dena Hai'
                              : f,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : Colors.black87,
                      ),
                    ),
                    selected: selected,
                    selectedColor: const Color(0xFF0F766E),
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: selected
                          ? const Color(0xFF0F766E)
                          : Colors.grey.shade300,
                    ),
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                );
              }).toList(),
            ),
          ),

          // Parties List
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 58,
                            color: Colors.grey.shade300,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _service.persons.isEmpty
                                ? 'Abhi khate mein koi naam nahi hai.\nNeeche "+ Contact Jodein" dabakar shuru karo.'
                                : 'Is filter ya search mein koi naam nahi mila.',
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
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 88),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final p = list[index];
                      final bal = p.balance;
                      final days = p.pendingDays;
                      final balColor = bal > 0
                          ? const Color(0xFF15803D)
                          : bal < 0
                              ? const Color(0xFFB91C1C)
                              : const Color(0xFF475569);

                      final ageBg = days >= 30
                          ? const Color(0xFFFEE2E2)
                          : days >= 7
                              ? const Color(0xFFFEF3C7)
                              : const Color(0xFFE0F2FE);
                      final ageFg = days >= 30
                          ? const Color(0xFFB91C1C)
                          : days >= 7
                              ? const Color(0xFFB45309)
                              : const Color(0xFF0369A1);

                      return Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    UdhariDetailScreen(personId: p.id),
                              ),
                            );
                            if (mounted) setState(() {});
                          },
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 22,
                                  backgroundColor:
                                      const Color(0xFF0D9488).withAlpha(32),
                                  child: Text(
                                    getInitials(p.name),
                                    style: const TextStyle(
                                      color: Color(0xFF0F766E),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      if (bal != 0)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: ageBg,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            formatDaysAgo(days),
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: ageFg,
                                            ),
                                          ),
                                        )
                                      else
                                        Text(
                                          p.entries.isEmpty
                                              ? 'Abhi koi entry nahi'
                                              : 'Hisab clear hai',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      formatRupees(bal),
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: balColor,
                                      ),
                                    ),
                                    Text(
                                      bal > 0
                                          ? 'Lena hai'
                                          : bal < 0
                                              ? 'Dena hai'
                                              : 'Clear',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: balColor,
                                      ),
                                    ),
                                  ],
                                ),
                                if (bal > 0) ...[
                                  const SizedBox(width: 4),
                                  IconButton(
                                    tooltip: 'WhatsApp Remind',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 34,
                                      minHeight: 34,
                                    ),
                                    onPressed: () =>
                                        UdhariMessenger.sendViaWhatsApp(
                                      context,
                                      p,
                                      onPhoneUpdated: () {
                                        if (mounted) setState(() {});
                                      },
                                    ),
                                    icon: const Icon(
                                      Icons.chat_rounded,
                                      color: Color(0xFF16A34A),
                                      size: 20,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'SMS Remind',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 34,
                                      minHeight: 34,
                                    ),
                                    onPressed: () => UdhariMessenger.sendViaSms(
                                      context,
                                      p,
                                      onPhoneUpdated: () {
                                        if (mounted) setState(() {});
                                      },
                                    ),
                                    icon: const Icon(
                                      Icons.sms_rounded,
                                      color: Color(0xFF2563EB),
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddPersonDialog,
        backgroundColor: const Color(0xFF0F766E),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text(
          'Contact Jodein',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

class _AddPartyDialog extends StatefulWidget {
  const _AddPartyDialog();

  @override
  State<_AddPartyDialog> createState() => _AddPartyDialogState();
}

class _AddPartyDialogState extends State<_AddPartyDialog> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFromContacts() async {
    final picked = await UdhariMessenger.pickDeviceContact(context: context);
    if (!mounted || picked == null) return;
    setState(() {
      if (picked.name.isNotEmpty) _nameCtrl.text = picked.name;
      if (picked.phone.isNotEmpty) _phoneCtrl.text = picked.phone;
      _error = null;
    });
  }

  void _create() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Naam likhna zaroori hai.');
      return;
    }
    final person = UdhariService.instance.addPerson(
      name: name,
      phone: _phoneCtrl.text,
    );
    Navigator.pop(context, person);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Naya Contact Jodein'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton.icon(
            onPressed: _pickFromContacts,
            icon: const Icon(Icons.contacts_rounded, size: 19),
            label: const Text(
              'Phone Contacts se Chunein',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEEF2FF),
              foregroundColor: const Color(0xFF3730A3),
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 11),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            decoration: InputDecoration(
              labelText: 'Naam',
              hintText: 'e.g. Rahul, Roommate, Dukan',
              errorText: _error,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Mobile Number (WhatsApp / SMS ke liye)',
              hintText: 'e.g. 9876543210',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0F766E),
            foregroundColor: Colors.white,
          ),
          onPressed: _create,
          child: const Text('Aage Badhein →'),
        ),
      ],
    );
  }
}

class _BackupSheet extends StatefulWidget {
  const _BackupSheet();

  @override
  State<_BackupSheet> createState() => _BackupSheetState();
}

class _BackupSheetState extends State<_BackupSheet> {
  final TextEditingController _jsonCtrl = TextEditingController();
  String? _statusMsg;
  bool _isError = false;

  @override
  void dispose() {
    _jsonCtrl.dispose();
    super.dispose();
  }

  Future<void> _copyBackup() async {
    final json = UdhariService.instance.exportJson();
    await Clipboard.setData(ClipboardData(text: json));
    if (!mounted) return;
    setState(() {
      _isError = false;
      _statusMsg = 'Full backup copy ho gaya!';
    });
  }

  void _restoreBackup() {
    final err = UdhariService.instance.importJson(_jsonCtrl.text);
    if (err != null) {
      setState(() {
        _isError = true;
        _statusMsg = err;
      });
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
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
            const SizedBox(height: 14),
            const Text(
              'Khata Backup & Restore',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Aapka data phone mein automatically save rehta hai. Naye phone mein shift karne ke liye JSON backup le sakte hain.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _copyBackup,
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copy Backup (JSON)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _jsonCtrl,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Restore karne ke liye JSON paste karo',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _restoreBackup,
              icon: const Icon(Icons.restore_rounded, size: 18),
              label: const Text('Restore Data'),
            ),
            if (_statusMsg != null) ...[
              const SizedBox(height: 8),
              Text(
                _statusMsg!,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _isError
                      ? const Color(0xFFB91C1C)
                      : const Color(0xFF15803D),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}