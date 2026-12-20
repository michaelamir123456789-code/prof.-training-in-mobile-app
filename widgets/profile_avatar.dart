// profile_avatar.dart - the round "initial letter" picture of the user.
//   UserAvatar        = just the circle (used on the profile screen)
//   ProfileAvatarButton = the circle as a button in the home app bar
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/firestore_service.dart';

// A circle with the first letter of the username (or "?" if none yet).
class UserAvatar extends StatelessWidget {
  final String username;
  final double radius;
  const UserAvatar({super.key, required this.username, this.radius = 16});

  @override
  Widget build(BuildContext context) {
    ColorScheme scheme = Theme.of(context).colorScheme;
    String initial = username.isEmpty ? "?" : username[0].toUpperCase();

    return CircleAvatar(
      radius: radius,
      backgroundColor: scheme.primaryContainer,
      foregroundColor: scheme.onPrimaryContainer,
      child: Text(
        initial,
        style: TextStyle(fontSize: radius * 0.9, fontWeight: FontWeight.w700),
      ),
    );
  }
}

// The avatar as a button. It reads the username from Firestore by itself.
class ProfileAvatarButton extends StatefulWidget {
  final VoidCallback onTap;
  const ProfileAvatarButton({super.key, required this.onTap});

  @override
  State<ProfileAvatarButton> createState() => _ProfileAvatarButtonState();
}

class _ProfileAvatarButtonState extends State<ProfileAvatarButton> {
  // Created ONCE, so it is not restarted on every rebuild.
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> profileStream;

  @override
  void initState() {
    super.initState();
    profileStream = FirestoreService.profileStream();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: profileStream,
      builder: (context, snapshot) {
        String username = "";
        if (snapshot.hasData) {
          username = (snapshot.data!.data()?["username"] as String?) ?? "";
        }
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: IconButton(
            tooltip: "Profile",
            onPressed: widget.onTap,
            icon: UserAvatar(username: username),
          ),
        );
      },
    );
  }
}
