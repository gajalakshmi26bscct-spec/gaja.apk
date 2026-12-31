import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../../data/services/notification_service.dart';
import '../widgets/app_card.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  final _notificationService = NotificationService();

  @override
  void initState() {
    super.initState();
    FirebaseMessaging.onMessage.listen((message) {
      if (!mounted) return;
      final title = message.notification?.title ?? 'RATIONWISE update';
      final body = message.notification?.body ??
          message.data['message']?.toString() ??
          'Your ration information has changed.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$title: $body'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: () async {
              final snapshot =
                  await _notificationService.notifications.first;
              await _notificationService
                  .markAllAsRead(snapshot.docs);
            },
            child: const Text('Mark all read'),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _notificationService.notifications,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final notifications = snapshot.data!.docs;
          if (notifications.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.notifications_none_rounded, size: 52),
                  SizedBox(height: 12),
                  Text('No notifications yet'),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            itemCount: notifications.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final notification = notifications[index];
              final data = notification.data();
              final isRead = data['isRead'] == true;
              final type = data['type'] as String? ?? 'update';
              final createdAt = data['createdAt'] as Timestamp?;
              return InkWell(
                onTap: () =>
                    _notificationService.markAsRead(notification.id),
                borderRadius: BorderRadius.circular(20),
                child: AppCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isRead
                              ? Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest
                              : const Color(0xFFDCEFE3),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          type == 'stock_available'
                              ? Icons.inventory_2_outlined
                              : type == 'distribution'
                                  ? Icons.calendar_month_outlined
                                  : Icons.notifications_outlined,
                          color: isRead
                              ? Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant
                              : const Color(0xFF176B45),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data['title'] as String? ?? 'RATIONWISE',
                              style: TextStyle(
                                fontWeight: isRead
                                    ? FontWeight.w600
                                    : FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              data['message'] as String? ?? '',
                              style:
                                  Theme.of(context).textTheme.bodySmall,
                            ),
                            if (createdAt != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                _formatTime(createdAt),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (!isRead)
                        const Padding(
                          padding: EdgeInsets.only(left: 8),
                          child: CircleAvatar(
                            radius: 4,
                            backgroundColor: Color(0xFF176B45),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _formatTime(Timestamp timestamp) {
    final date = timestamp.toDate();
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}
