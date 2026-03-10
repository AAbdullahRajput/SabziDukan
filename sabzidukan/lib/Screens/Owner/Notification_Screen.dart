import 'owner_constants.dart';
import 'package:flutter/material.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});
  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  bool _isUrdu = false;

  final List<Map<String, dynamic>> notifications = [
    {'icon': Icons.warning_rounded, 'color': Color(0xFFEF4444), 'title': 'Overdue: Karim Store', 'urdu': '\u06a9\u0631\u06cc\u0645 \u0627\u0633\u0679\u0648\u0631 \u0648\u0627\u062c\u0628 \u0627\u0644\u0627\u062f\u0627', 'body': 'Payment of Rs 8,500 is overdue', 'bodyUrdu': 'Rs 8,500 \u06a9\u06cc \u0627\u062f\u0627\u0626\u06cc\u06af\u06cc \u0628\u0627\u0642\u06cc \u06c1\u06d2', 'time': '2 min ago', 'read': false},
    {'icon': Icons.edit_rounded, 'color': Color(0xFFF59E0B), 'title': 'Record edited by Ahmed', 'urdu': '\u0627\u062d\u0645\u062f \u0646\u06d2 \u0631\u06cc\u06a9\u0627\u0631\u0688 \u0628\u062f\u0644\u0627', 'body': 'Sale record 1023 was edited', 'bodyUrdu': '\u0631\u06cc\u06a9\u0627\u0631\u0688 1023 \u0628\u062f\u0644\u0627 \u06af\u06cc\u0627', 'time': '15 min ago', 'read': false},
    {'icon': Icons.shopping_cart_rounded, 'color': Color(0xFF40C074), 'title': 'New sale recorded', 'urdu': '\u0646\u0626\u06cc \u0641\u0631\u0648\u062e\u062a \u062f\u0631\u062c', 'body': 'Ahmed recorded a sale of Rs 3,200', 'bodyUrdu': '\u0627\u062d\u0645\u062f \u0646\u06d2 Rs 3,200 \u06a9\u06cc \u0641\u0631\u0648\u062e\u062a \u062f\u0631\u062c \u06a9\u06cc', 'time': '1 hr ago', 'read': true},
    {'icon': Icons.person_add_rounded, 'color': Color(0xFF3B82F6), 'title': 'New customer added', 'urdu': '\u0646\u06cc\u0627 \u06af\u0627\u06c1\u06a9 \u0634\u0627\u0645\u0644', 'body': 'Tariq Store was added by Usman', 'bodyUrdu': '\u0639\u062b\u0645\u0627\u0646 \u0646\u06d2 \u0637\u0627\u0631\u0642 \u0627\u0633\u0679\u0648\u0631 \u0634\u0627\u0645\u0644 \u06a9\u06cc\u0627', 'time': '2 hr ago', 'read': true},
    {'icon': Icons.summarize_rounded, 'color': Color(0xFF8B5CF6), 'title': 'Daily summary ready', 'urdu': '\u0631\u0648\u0632\u0627\u0646\u06c1 \u062e\u0644\u0627\u0635\u06c1 \u062a\u06cc\u0627\u0631', 'body': 'End-of-day report for 09 Mar is ready', 'bodyUrdu': '09 \u0645\u0627\u0631\u0686 \u06a9\u06cc \u0631\u067e\u0648\u0631\u0679 \u062a\u06cc\u0627\u0631 \u06c1\u06d2', 'time': 'Yesterday', 'read': true},
  ];

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(
            context: context,
            titleEn: 'Notifications',
            titleUr: '\u0627\u0637\u0644\u0627\u0639\u0627\u062a',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: notifications.length,
              itemBuilder: (_, i) {
                final n = notifications[i];
                final isRead = n['read'] as bool;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isRead ? Colors.white : (n['color'] as Color).withOpacity(0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isRead ? const Color(0xFFE8EFE9) : (n['color'] as Color).withOpacity(0.3),
                      width: 1.5,
                    ),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
                  ),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: 42, height: 42,
                      decoration: BoxDecoration(
                        color: (n['color'] as Color).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Center(child: Icon(n['icon'] as IconData, color: n['color'] as Color, size: 20)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(
                          _isUrdu ? n['urdu'] as String : n['title'] as String,
                          style: TextStyle(fontSize: 13, fontWeight: isRead ? FontWeight.w600 : FontWeight.w800, color: textDark),
                        )),
                        if (!isRead) Container(width: 8, height: 8, decoration: BoxDecoration(color: n['color'] as Color, shape: BoxShape.circle)),
                      ]),
                      const SizedBox(height: 3),
                      Text(
                        _isUrdu ? n['bodyUrdu'] as String : n['body'] as String,
                        style: const TextStyle(fontSize: 11.5, color: textMuted, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(n['time'] as String, style: const TextStyle(fontSize: 10, color: textMuted, fontWeight: FontWeight.w600)),
                    ])),
                  ]),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}
