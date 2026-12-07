import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:flutter/material.dart';
import 'package:garbage_collection_app/screens/admin/admin_widgets.dart';

class AdminUsersTab extends StatefulWidget {
  final LocalDatabase firestore;

  const AdminUsersTab({super.key, required this.firestore});

  @override
  State<AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends State<AdminUsersTab> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              labelText: 'Search users by name, email, or phone',
              border: OutlineInputBorder(),
            ),
            onChanged: (value) =>
                setState(() => _search = value.trim().toLowerCase()),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: widget.firestore.collection('users').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const AdminMessage(
                  icon: Icons.error_outline,
                  message: 'Unable to load users. Please try again.',
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final users = snapshot.data!.docs.where((doc) {
                final data = doc.data();
                final searchable = [
                  data['fname'],
                  data['lname'],
                  data['email'],
                  data['phone_number'],
                ].whereType<String>().join(' ').toLowerCase();
                return searchable.contains(_search);
              }).toList();

              if (users.isEmpty) {
                return const AdminMessage(
                  icon: Icons.people_outline,
                  message: 'No matching users found.',
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.only(bottom: 20),
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final user = users[index];
                  final data = user.data();
                  final name = [data['fname'], data['lname']]
                      .whereType<String>()
                      .where((part) => part.isNotEmpty)
                      .join(' ');
                  final role = data['role'] ?? 'customer';
                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Icon(
                          role == 'admin'
                              ? Icons.admin_panel_settings_outlined
                              : Icons.person_outline,
                        ),
                      ),
                      title: Text(name.isEmpty ? 'Unnamed user' : name),
                      subtitle: Text(
                        [
                              data['email'],
                              data['phone_number'],
                              data['address'],
                              'Role: $role',
                            ]
                            .whereType<String>()
                            .where((value) => value.isNotEmpty)
                            .join('\n'),
                      ),
                      isThreeLine: true,
                      trailing: PopupMenuButton<String>(
                        tooltip: 'User actions',
                        onSelected: (action) {
                          if (action == 'edit') {
                            _editUser(context, user.id, data);
                          } else if (action == 'reset') {
                            _sendPasswordReset(
                              context,
                              data['email'] as String?,
                            );
                          } else {
                            _setRole(context, user.id, action);
                          }
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit details'),
                          ),
                          const PopupMenuItem(
                            value: 'reset',
                            child: Text('Send password reset link'),
                          ),
                          if (role != 'admin')
                            const PopupMenuItem(
                              value: 'admin',
                              child: Text('Make admin'),
                            ),
                          if (role != 'collector')
                            const PopupMenuItem(
                              value: 'collector',
                              child: Text('Make collector'),
                            ),
                          if (role != 'customer')
                            const PopupMenuItem(
                              value: 'customer',
                              child: Text('Make customer'),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _sendPasswordReset(BuildContext context, String? email) async {
    if (email == null || email.isEmpty) {
      showAdminMessage(context, 'This user does not have an email address.');
      return;
    }
    try {
      await LocalAuth.instance.sendPasswordReset(email);
      if (context.mounted) {
        showAdminMessage(context, 'Password recovery email sent.');
      }
    } catch (error) {
      if (context.mounted) {
        showAdminMessage(context, 'Could not reset password: $error');
      }
    }
  }

  Future<void> _setRole(
    BuildContext context,
    String userId,
    String role,
  ) async {
    try {
      await widget.firestore.collection('users').doc(userId).update({
        'role': role,
      });
      if (context.mounted) {
        showAdminMessage(context, 'User role updated to $role.');
      }
    } catch (error) {
      if (context.mounted) {
        showAdminMessage(context, 'Could not update role: $error');
      }
    }
  }

  Future<void> _editUser(
    BuildContext context,
    String userId,
    Map<String, dynamic> data,
  ) async {
    final firstName = TextEditingController(
      text: data['fname'] as String? ?? '',
    );
    final lastName = TextEditingController(
      text: data['lname'] as String? ?? '',
    );
    final phone = TextEditingController(
      text: data['phone_number'] as String? ?? '',
    );
    final address = TextEditingController(
      text: data['address'] as String? ?? '',
    );
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit user'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AdminTextField(controller: firstName, label: 'First name'),
                AdminTextField(controller: lastName, label: 'Last name'),
                AdminTextField(controller: phone, label: 'Phone'),
                AdminTextField(controller: address, label: 'Address'),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      try {
        await widget.firestore.collection('users').doc(userId).update({
          'fname': firstName.text.trim(),
          'lname': lastName.text.trim(),
          'phone_number': phone.text.trim(),
          'address': address.text.trim(),
        });
        if (context.mounted) {
          showAdminMessage(context, 'User updated.');
        }
      } catch (error) {
        if (context.mounted) {
          showAdminMessage(context, 'Could not update user: $error');
        }
      }
    }
    firstName.dispose();
    lastName.dispose();
    phone.dispose();
    address.dispose();
  }
}
