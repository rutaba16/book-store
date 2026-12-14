import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../services/admin_service.dart';
import '../../services/db.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/common.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  late Stream<QuerySnapshot<Map<String, dynamic>>> _stream = Db.users
      .snapshots();
  String _query = '';

  void _reloadStream() {
    setState(() => _stream = Db.users.snapshots());
  }

  Future<void> _run(Future<void> Function() action, String okText) async {
    final error = await runSafely(action);
    if (!mounted) return;
    showMessage(context, error ?? okText, error: error != null);
  }

  Future<void> _onAction(AppUser user, String action) async {
    switch (action) {
      case 'admin':
        await _run(
          () => AdminService.setRole(user.uid, 'admin'),
          '${user.name} is now an admin',
        );
        break;
      case 'user':
        await _run(
          () => AdminService.setRole(user.uid, 'user'),
          '${user.name} is now a normal user',
        );
        break;
      case 'block':
        final ok = await confirmDialog(
          context,
          title: 'Block ${user.name}?',
          message: 'They will be logged out and cannot use their account.',
          confirmText: 'Block',
          danger: true,
        );
        if (ok) {
          await _run(
            () => AdminService.setBlocked(user.uid, true),
            'User blocked',
          );
        }
        break;
      case 'unblock':
        await _run(
          () => AdminService.setBlocked(user.uid, false),
          'User unblocked',
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final myUid = context.watch<AuthProvider>().uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage users'),
        actions: [
          IconButton(
            tooltip: 'Refresh users',
            onPressed: _reloadStream,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ResponsiveCenter(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: TextField(
                onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                decoration: const InputDecoration(
                  hintText: 'Search by name or email',
                  prefixIcon: Icon(Icons.search_rounded, color: AppColors.muted),
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _stream,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return EmptyState(
                      icon: isPermissionError(snap.error)
                          ? Icons.lock_outline_rounded
                          : Icons.wifi_off_rounded,
                      title: 'Could not load users',
                      message: streamErrorMessage(snap.error, admin: true),
                      buttonText: 'Try again',
                      onButton: _reloadStream,
                    );
                  }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final users =
                    snap.data!.docs
                        .map(AppUser.fromDoc)
                        .where(
                          (u) =>
                              _query.isEmpty ||
                              u.name.toLowerCase().contains(_query) ||
                              u.email.toLowerCase().contains(_query),
                        )
                        .toList()
                      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

                if (users.isEmpty) {
                  return const EmptyState(
                    icon: Icons.person_search_rounded,
                    title: 'No users found',
                    message: 'Try a different search.',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  itemCount: users.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final u = users[i];
                    final isMe = u.uid == myUid;
                    final name = u.name.isEmpty ? 'No name' : u.name;
                    return SoftCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          InitialsAvatar(
                            text: initials(name),
                            seed: name,
                            size: 46,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isMe ? '$name (you)' : name,
                                  style: AppTheme.body(
                                    14.5,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  u.email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.body(
                                    12.5,
                                    color: AppColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  children: [
                                    _Badge(
                                      text: u.isAdmin ? 'Admin' : 'User',
                                      color: u.isAdmin
                                          ? AppColors.accent
                                          : AppColors.primary,
                                    ),
                                    if (u.isBlocked)
                                      const _Badge(
                                        text: 'Blocked',
                                        color: AppColors.danger,
                                      ),
                                    _Badge(
                                      text: 'Joined ${formatDate(u.createdAt)}',
                                      color: AppColors.muted,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (!isMe)
                            PopupMenuButton<String>(
                              icon: const Icon(
                                Icons.more_vert_rounded,
                                color: AppColors.muted,
                              ),
                              onSelected: (a) => _onAction(u, a),
                              itemBuilder: (_) => [
                                PopupMenuItem(
                                  value: u.isAdmin ? 'user' : 'admin',
                                  child: Text(
                                    u.isAdmin ? 'Remove admin' : 'Make admin',
                                  ),
                                ),
                                PopupMenuItem(
                                  value: u.isBlocked ? 'unblock' : 'block',
                                  child: Text(
                                    u.isBlocked ? 'Unblock' : 'Block user',
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;
  const _Badge({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
