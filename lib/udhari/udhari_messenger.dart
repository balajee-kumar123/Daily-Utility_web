import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:url_launcher/url_launcher.dart';

import 'udhari_models.dart';
import 'udhari_service.dart';

class UdhariMessenger {
  /// Phone contacts se 1 tap mein naam + number pick karein
  static Future<({String name, String phone})?> pickDeviceContact({
    BuildContext? context,
  }) async {
    void showMsg(String text) {
      debugPrint('UdhariContactPicker: $text');
      if (context != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(text)),
        );
      }
    }

    try {
      final status = await FlutterContacts.permissions.request(
        PermissionType.read,
      );
      final allowed = status == PermissionStatus.granted ||
          status == PermissionStatus.limited;
      if (!allowed) {
        showMsg('Contacts permission allow nahi hai ($status). App Settings se on karein.');
        return null;
      }

      final id = await FlutterContacts.native.showPicker();
      if (id == null || id.isEmpty) return null;

      final contact = await FlutterContacts.get(
        id,
        properties: {ContactProperty.name, ContactProperty.phone},
      );
      if (contact == null) {
        showMsg('Contact details read nahi ho paaye.');
        return null;
      }

      final name = (contact.displayName ?? '').trim();
      final phone =
          contact.phones.isNotEmpty ? contact.phones.first.number.trim() : '';

      if (name.isEmpty && phone.isEmpty) {
        showMsg('Is contact mein naam ya number nahi mila.');
        return null;
      }

      return (name: name, phone: phone);
    } catch (e) {
      showMsg('Contact error: $e');
      return null;
    }
  }
  

  static String _formatWhatsAppNumber(String rawPhone) {
    final digits = rawPhone.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    if (digits.length == 10) return '91$digits';
    if (digits.length == 11 && digits.startsWith('0')) {
      return '91${digits.substring(1)}';
    }
    return digits;
  }

  static String _formatSmsNumber(String rawPhone) {
    final trimmed = rawPhone.trim();
    final hasPlus = trimmed.startsWith('+');
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    return hasPlus ? '+$digits' : digits;
  }

  /// Seedha WhatsApp chat kholega pre-filled message ke saath
  static Future<void> sendViaWhatsApp(
    BuildContext context,
    UdhariPerson person, {
    String? customMessage,
    VoidCallback? onPhoneUpdated,
  }) async {
    var phone = person.phone.trim();
    if (phone.isEmpty) {
      final saved = await _askPhoneDialog(context, person, onPhoneUpdated);
      if (!context.mounted) return;
      if (saved == null || saved.isEmpty) return;
      phone = saved;
    }

    final message =
        customMessage ?? UdhariService.instance.buildSmartMessage(person);
    final waNumber = _formatWhatsAppNumber(phone);
    final uri = Uri.parse(
      'https://wa.me/$waNumber?text=${Uri.encodeComponent(message)}',
    );

    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'WhatsApp open nahi ho paya — check karein ki WhatsApp installed hai.',
          ),
        ),
      );
    }
  }

  /// Seedha SMS app kholega pre-filled message ke saath (bina internet bhi chalega)
  static Future<void> sendViaSms(
    BuildContext context,
    UdhariPerson person, {
    String? customMessage,
    VoidCallback? onPhoneUpdated,
  }) async {
    var phone = person.phone.trim();
    if (phone.isEmpty) {
      final saved = await _askPhoneDialog(context, person, onPhoneUpdated);
      if (!context.mounted) return;
      if (saved == null || saved.isEmpty) return;
      phone = saved;
    }

    final message =
        customMessage ?? UdhariService.instance.buildSmartMessage(person);
    final smsNumber = _formatSmsNumber(phone);
    final uri = Uri.parse(
      'sms:$smsNumber?body=${Uri.encodeComponent(message)}',
    );

    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('SMS app open nahi ho paya.')),
      );
    }
  }

  /// 1-tap Phone Call
  static Future<void> callPerson(
    BuildContext context,
    UdhariPerson person, {
    VoidCallback? onPhoneUpdated,
  }) async {
    var phone = person.phone.trim();
    if (phone.isEmpty) {
      final saved = await _askPhoneDialog(context, person, onPhoneUpdated);
      if (!context.mounted) return;
      if (saved == null || saved.isEmpty) return;
      phone = saved;
    }

    final clean = _formatSmsNumber(phone);
    final uri = Uri(scheme: 'tel', path: clean);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Agar kisi party ka mobile number save nahi tha toh turant save karke aage badhe
  static Future<String?> _askPhoneDialog(
    BuildContext context,
    UdhariPerson person,
    VoidCallback? onPhoneUpdated,
  ) async {
    final phoneCtrl = TextEditingController();
    String? error;

    final result = await showDialog<String>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text('${person.name} ka Number Daalein'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await pickDeviceContact();
                      if (picked != null && picked.phone.isNotEmpty) {
                        phoneCtrl.text = picked.phone;
                        setDialogState(() => error = null);
                      }
                    },
                    icon: const Icon(Icons.contacts_rounded, size: 18),
                    label: const Text('Phone Contacts se Chunein'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: phoneCtrl,
                    autofocus: true,
                    keyboardType: TextInputType.phone,
                    onChanged: (_) {
                      if (error != null) setDialogState(() => error = null);
                    },
                    decoration: InputDecoration(
                      labelText: 'Mobile Number',
                      hintText: 'e.g. 9876543210',
                      errorText: error,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    final digits = phoneCtrl.text.replaceAll(RegExp(r'\D'), '');
                    if (digits.length < 10) {
                      setDialogState(
                        () => error = 'Kam se kam 10 digit number daalo.',
                      );
                      return;
                    }
                    UdhariService.instance.updatePerson(
                      personId: person.id,
                      name: person.name,
                      phone: phoneCtrl.text.trim(),
                    );
                    onPhoneUpdated?.call();
                    Navigator.pop(dialogCtx, phoneCtrl.text.trim());
                  },
                  child: const Text('Save & Send'),
                ),
              ],
            );
          },
        );
      },
    );

    phoneCtrl.dispose();
    return result;
  }

  /// Entry save hote hi turant WhatsApp / SMS bhejne ka sheet
  static Future<void> showInstantInformSheet(
    BuildContext context, {
    required UdhariPerson person,
    UdhariEntry? latestEntry,
    VoidCallback? onPhoneUpdated,
  }) async {
    final msgCtrl = TextEditingController(
      text: UdhariService.instance.buildSmartMessage(
        person,
        latestEntry: latestEntry,
      ),
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        final days = person.pendingDays;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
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
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.check_circle_rounded,
                        color: Color(0xFF15803D),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            latestEntry != null
                                ? 'Entry Save Ho Gayi!'
                                : '${person.name} ko Remind Karein',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            person.balance > 0
                                ? 'Baaki: ${formatRupees(person.balance)} • ${formatDaysAgo(days)}'
                                : person.balance < 0
                                ? 'Dena hai: ${formatRupees(person.balance.abs())}'
                                : 'Hisab Clear (₹0)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: msgCtrl,
                  minLines: 3,
                  maxLines: 5,
                  style: const TextStyle(fontSize: 14, height: 1.4),
                  decoration: InputDecoration(
                    labelText: 'Ready Message (chahein toh edit karein)',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final text = msgCtrl.text.trim();
                          Navigator.pop(sheetCtx);
                          await sendViaWhatsApp(
                            context,
                            person,
                            customMessage: text,
                            onPhoneUpdated: onPhoneUpdated,
                          );
                        },
                        icon: const Icon(Icons.chat_rounded, size: 19),
                        label: const Text(
                          'WhatsApp',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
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
                        onPressed: () async {
                          final text = msgCtrl.text.trim();
                          Navigator.pop(sheetCtx);
                          await sendViaSms(
                            context,
                            person,
                            customMessage: text,
                            onPhoneUpdated: onPhoneUpdated,
                          );
                        },
                        icon: const Icon(Icons.sms_rounded, size: 19),
                        label: const Text(
                          'SMS Bhejo',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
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
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: msgCtrl.text.trim()),
                        );
                        if (!sheetCtx.mounted) return;
                        Navigator.pop(sheetCtx);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Message copied!')),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Copy'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(sheetCtx),
                      child: const Text('Abhi Nahi'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    msgCtrl.dispose();
  }
}
