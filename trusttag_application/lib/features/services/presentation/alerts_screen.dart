import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:trusttag_application/features/ownership/models/transfer_model.dart';
import 'package:trusttag_application/features/ownership/services/transfer_service.dart';
import 'package:trusttag_application/resource/resource.dart';
import 'package:trusttag_application/widgets/animated_pressable.dart';

class AlertsScreen extends StatefulWidget {
  final bool isTab;

  const AlertsScreen({super.key, this.isTab = false});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  final _transferService = TransferService();

  Future<void> _handleTransferDialog(
    BuildContext context,
    String transferId, [
    DocumentReference? notifRef,
  ]) async {
    try {
      final transferDoc = await FirebaseFirestore.instance
          .collection('transfers')
          .doc(transferId)
          .get();

      if (!transferDoc.exists || !mounted) return;

      final transfer = TransferRequest.fromFirestore(transferDoc);

      if (transfer.status != 'Pending') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('This transfer has already been ${transfer.status.toLowerCase()}.'),
          ),
        );
        return;
      }

      final currentUid = FirebaseAuth.instance.currentUser?.uid;
      final currentEmail = FirebaseAuth.instance.currentUser?.email?.toLowerCase();

      // If the current user initiated this transfer/request, they cannot accept/reject their own request
      if (transfer.initiatorId != null && transfer.initiatorId == currentUid) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You initiated this transfer. Waiting for the recipient to respond.'),
            backgroundColor: Colors.blue,
          ),
        );
        return;
      }

      final isRecipient = (transfer.toUserId != null && transfer.toUserId == currentUid) ||
          (currentEmail != null && transfer.toUserEmail.toLowerCase() == currentEmail);
      final dialogTitle = isRecipient ? 'Ownership Transfer' : 'Ownership Request Received';
      final dialogDescription = isRecipient
          ? '${transfer.fromUserName} wants to transfer ownership of ${transfer.productName} to you.'
          : '${transfer.toUserName} (${transfer.toUserEmail}) is requesting ownership of your product:';
      final approveButtonText = isRecipient ? 'Accept Ownership' : 'Approve & Transfer';
      final successFeedback = isRecipient
          ? 'Ownership accepted! ${transfer.productName} is now in your products.'
          : 'Ownership transfer approved! ${transfer.productName} has been transferred to ${transfer.toUserName}.';

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.swap_horiz, color: AppColors.accentBlue),
              const SizedBox(width: 8),
              Flexible(child: Text(dialogTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dialogDescription,
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transfer.productName,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    if (transfer.serialNumber.isNotEmpty)
                      Text(
                        'Serial / IMEI: ${transfer.serialNumber}',
                        style: const TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isRecipient
                    ? 'Accepting will transfer this product to your My Products list with verified status.'
                    : 'Approving will transfer ownership to ${transfer.toUserName} and remove it from your products list.',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  await _transferService.rejectTransfer(transfer);
                  if (notifRef != null) {
                    await notifRef.update({'isUnread': false});
                  }
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Transfer request declined.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error declining: $e')),
                  );
                }
              },
              child: Text(isRecipient ? 'Decline' : 'Reject Request', style: const TextStyle(color: Colors.red)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CAF50),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  await _transferService.acceptTransfer(transfer);
                  if (notifRef != null) {
                    await notifRef.update({'isUnread': false});
                  }
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(successFeedback),
                      backgroundColor: Colors.green,
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error approving transfer: $e')),
                  );
                }
              },
              child: Text(approveButtonText),
            ),
          ],
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load transfer: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final user = FirebaseAuth.instance.currentUser;
    final uid = user?.uid;
    final email = user?.email?.trim().toLowerCase();

    if (uid == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: const Center(child: Text('Please log in to view alerts.')),
      );
    }

    // Stream 1: Pending transfers where current user is recipient or owner
    return StreamBuilder<List<TransferRequest>>(
      stream: _transferService.getUserPendingTransfersStream(),
      builder: (context, transferSnapshot) {
        final pendingTransfers = transferSnapshot.data ?? [];
        
        // Incoming transfers specifically pending action from the current user:
        // Rule: The user who initiated the transfer CANNOT accept/reject their own request.
        // - If Owner initiated transfer -> ONLY Recipient (toUser) can Accept/Decline.
        // - If Buyer requested ownership -> ONLY Owner (fromUser) can Approve/Reject.
        final actionableTransfers = pendingTransfers.where((t) {
          // Never prompt the initiator to accept/reject their own action
          if (t.initiatorId != null && t.initiatorId == uid) {
            return false;
          }

          final isRecipient = (t.toUserId != null && t.toUserId == uid) ||
              (email != null && email.isNotEmpty && t.toUserEmail.trim().toLowerCase() == email);

          // If initiator was toUserId (buyer), then fromUserId (owner) is the one who acts
          if (t.initiatorId != null && t.initiatorId == t.toUserId) {
            return t.fromUserId == uid;
          }

          // Otherwise, if owner initiated (or default), recipient is the one who acts
          return isRecipient;
        }).toList();

        // Stream 2: Notifications collection
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('notifications')
              .where(
                Filter.or(
                  Filter('userId', isEqualTo: uid),
                  Filter('userEmail', isEqualTo: email ?? ''),
                ),
              )
              .snapshots(),
          builder: (context, notifSnapshot) {
            final notifDocs = notifSnapshot.data?.docs ?? [];
            final sortedNotifDocs = List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(notifDocs)
              ..sort((a, b) {
                final aTime = (a.data()['createdAt'] as Timestamp?)?.toDate() ?? DateTime(2000);
                final bTime = (b.data()['createdAt'] as Timestamp?)?.toDate() ?? DateTime(2000);
                return bTime.compareTo(aTime);
              });

            // Calculate total unread/pending count
            final unreadNotifCount = sortedNotifDocs.where((d) => (d.data())['isUnread'] == true).length;
            final totalActionCount = actionableTransfers.length + unreadNotifCount;

            return Scaffold(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              appBar: AppBar(
                automaticallyImplyLeading: false,
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: widget.isTab
                    ? null
                    : Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: CircleAvatar(
                          backgroundColor: Colors.blue.withValues(alpha: 0.1),
                          child: IconButton(
                            icon: Icon(Icons.arrow_back, color: isDark ? Colors.white : Colors.black, size: 20),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),
                      ),
                title: Text(
                  'Notifications & Alerts',
                  style: TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.bold),
                ),
                actions: [
                  if (unreadNotifCount > 0)
                    TextButton(
                      onPressed: () async {
                        try {
                          final batch = FirebaseFirestore.instance.batch();
                          for (final doc in sortedNotifDocs) {
                            if (doc.data()['isUnread'] == true) {
                              batch.update(doc.reference, {'isUnread': false});
                            }
                          }
                          await batch.commit();
                        } catch (_) {}
                      },
                      child: const Text('Mark all read', style: TextStyle(fontSize: 12)),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: totalActionCount > 0 ? Colors.red.withValues(alpha: 0.1) : Colors.blue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Center(
                        child: Text(
                          totalActionCount > 0
                              ? '$totalActionCount New'
                              : (sortedNotifDocs.isNotEmpty ? '${sortedNotifDocs.length} Total' : '0 New'),
                          style: TextStyle(
                            color: totalActionCount > 0 ? Colors.red : Colors.blue,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              body: (actionableTransfers.isNotEmpty || sortedNotifDocs.isNotEmpty)
                  ? ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        // PENDING OWNERSHIP TRANSFERS BANNER/CARDS
                        if (actionableTransfers.isNotEmpty) ...[
                          Row(
                            children: [
                              const Icon(Icons.swap_horiz, color: Colors.orange, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                'Pending Transfer Actions (${actionableTransfers.length})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: Colors.orange,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ...actionableTransfers.map((transfer) {
                            final isRecipient = (transfer.toUserId != null && transfer.toUserId == uid) ||
                                (email != null && email.isNotEmpty && transfer.toUserEmail.trim().toLowerCase() == email);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: AnimatedPressable(
                                onTap: () {
                                  if (transfer.id != null) {
                                    _handleTransferDialog(context, transfer.id!);
                                  }
                                },
                                child: _buildNotificationCard(
                                  context: context,
                                  icon: Icons.swap_horiz,
                                  iconColor: Colors.orange,
                                  title: isRecipient ? 'Incoming Product Transfer' : 'Ownership Request Received',
                                  description: isRecipient
                                      ? '${transfer.fromUserName} wants to transfer ${transfer.productName} (SN: ${transfer.serialNumber}) to you. Tap to Accept or Decline.'
                                      : '${transfer.toUserName} requested ownership of ${transfer.productName}. Tap to review and approve.',
                                  time: _formatNotificationTime(transfer.createdAt),
                                  isUnread: true,
                                  actionHint: isRecipient ? 'Tap to Accept / Decline' : 'Tap to Approve / Reject',
                                ),
                              ),
                            );
                          }),
                          const SizedBox(height: 12),
                          const Divider(),
                          const SizedBox(height: 12),
                        ],

                        // GENERAL NOTIFICATIONS LIST
                        if (sortedNotifDocs.isNotEmpty) ...[
                          if (actionableTransfers.isNotEmpty)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 10.0),
                              child: Text(
                                'General Updates',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.grey),
                              ),
                            ),
                          ...sortedNotifDocs.map((doc) {
                            final data = doc.data();
                            final title = data['title'] as String? ?? 'Notification';
                            final description = data['description'] as String? ?? '';
                            final type = data['type'] as String? ?? 'general';
                            final targetId = data['targetId'] as String?;
                            final isUnread = data['isUnread'] as bool? ?? false;
                            final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
                            final time = _formatNotificationTime(createdAt);

                            IconData icon = Icons.notifications_none;
                            Color iconColor = Colors.blue;

                            if (type.contains('approved') || title.contains('Approved') || title.contains('Registered') || title.contains('Verified')) {
                              icon = Icons.check_circle_outline;
                              iconColor = Colors.green;
                            } else if (type.contains('rejected') || title.contains('Rejected')) {
                              icon = Icons.cancel_outlined;
                              iconColor = Colors.red;
                            } else if (type.contains('transfer') || type.contains('request')) {
                              icon = Icons.swap_horiz;
                              iconColor = Colors.orange;
                            }

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: AnimatedPressable(
                                onTap: () async {
                                  try {
                                    await doc.reference.update({'isUnread': false});
                                  } catch (_) {}

                                  if (type == 'transfer_request' && targetId != null && targetId.isNotEmpty) {
                                    if (context.mounted) {
                                      _handleTransferDialog(context, targetId, doc.reference);
                                    }
                                  }
                                },
                                child: _buildNotificationCard(
                                  context: context,
                                  icon: icon,
                                  iconColor: iconColor,
                                  title: title,
                                  description: description,
                                  time: time,
                                  isUnread: isUnread,
                                  actionHint: (type == 'transfer_request' && data['userEmail'] == email)
                                      ? 'Tap to review & respond'
                                      : null,
                                ),
                              ),
                            );
                          }),
                        ],
                      ],
                    )
                  : Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.blue.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.notifications_none_outlined, size: 48, color: Colors.blue),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'No Notifications Yet',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'You will receive real-time updates when you register products or when ownership transfers are requested.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey, fontSize: 13, height: 1.5),
                            ),
                          ],
                        ),
                      ),
                    ),
            );
          },
        );
      },
    );
  }

  String _formatNotificationTime(DateTime? dateTime) {
    if (dateTime == null) return 'Recent';
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year}';
  }

  Widget _buildNotificationCard({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
    required String time,
    bool isUnread = false,
    String? actionHint,
  }) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isUnread
              ? AppColors.accentBlue.withValues(alpha: 0.3)
              : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.06)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left linear accent bar indicating unread status
              Container(
                width: 4,
                color: isUnread ? AppColors.accentBlue : Colors.transparent,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: iconColor.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, color: iconColor, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Text(
                                    title,
                                    style: TextStyle(
                                      fontWeight: isUnread ? FontWeight.bold : FontWeight.w600,
                                      fontSize: 15,
                                      color: isDark ? Colors.white : const Color(0xFF1A237E),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  time,
                                  style: TextStyle(
                                    color: isUnread ? AppColors.accentBlue : Colors.grey,
                                    fontSize: 12,
                                    fontWeight: isUnread ? FontWeight.w600 : FontWeight.normal,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              description,
                              style: TextStyle(
                                color: isDark ? Colors.white70 : Colors.black87,
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                            if (actionHint != null) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.touch_app_outlined, size: 14, color: Colors.orange),
                                    const SizedBox(width: 6),
                                    Text(
                                      actionHint,
                                      style: const TextStyle(
                                        color: Colors.orange,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
