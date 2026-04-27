import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AcceptInviteScreen extends StatefulWidget {
  const AcceptInviteScreen({super.key, required this.token});

  final String token;

  @override
  State<AcceptInviteScreen> createState() => _AcceptInviteScreenState();
}

class _AcceptInviteScreenState extends State<AcceptInviteScreen> {
  bool _processing = false;
  String? _message;

  Future<void> _acceptInvite() async {
    if (widget.token.isEmpty) {
      setState(() => _message = 'Missing invitation token.');
      return;
    }

    setState(() {
      _processing = true;
      _message = null;
    });
    try {
      final response = await Supabase.instance.client.rpc(
        'accept_team_invitation',
        params: {'invite_token': widget.token},
      );
      final ok = response is Map && response['ok'] == true;
      if (!ok) {
        throw Exception('Invite is invalid or expired.');
      }
      if (!mounted) return;
      setState(() => _message = 'Invite accepted. Your account is now connected.');
      Future<void>.delayed(const Duration(milliseconds: 700), () {
        if (!mounted) return;
        context.go('/app/settings');
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _message = 'Could not accept invite. Please check the link and try again.');
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Join Team')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'You were invited to join a SabiTax workspace.',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.token.isEmpty
                        ? 'Invite link is missing a token.'
                        : 'Invite token detected and ready to verify.',
                    style: const TextStyle(color: Color(0xFF6B7280)),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _processing ? null : _acceptInvite,
                    icon: const Icon(Icons.verified_outlined),
                    label: Text(_processing ? 'Joining...' : 'Join Team'),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 10),
                    Text(_message!),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
