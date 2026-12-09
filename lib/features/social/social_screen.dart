import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase_bootstrap.dart';
import '../history/history_controller.dart';
import 'challenge_screens.dart';
import 'social_models.dart';
import 'social_service.dart';

class SocialScreen extends ConsumerWidget {
  const SocialScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(firebaseReadyProvider)) return const _SetupNeeded();
    final auth = ref.watch(authStateProvider);
    return auth.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Oturum durumu alınamadı: $e')),
      data: (user) => user == null ? const _AuthForm() : const _SocialHome(),
    );
  }
}

class _SetupNeeded extends StatelessWidget {
  const _SetupNeeded();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Sosyal', style: textTheme.headlineMedium),
        const SizedBox(height: 12),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Arkadaşlarla challenge için Firebase bağlantısı gerekiyor ve bu '
              'cihazda henüz yapılandırılmamış. Kurulum adımları için '
              'docs/FIREBASE_SETUP.md dosyasına bak.',
            ),
          ),
        ),
      ],
    );
  }
}

class _AuthForm extends ConsumerStatefulWidget {
  const _AuthForm();

  @override
  ConsumerState<_AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends ConsumerState<_AuthForm> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  bool _signUp = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final service = ref.read(socialServiceProvider);
    if (service == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_signUp) {
        await service.signUp(
          email: _email.text,
          password: _password.text,
          displayName: _name.text,
        );
      } else {
        await service.signIn(email: _email.text, password: _password.text);
      }
    } on SocialException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Bir hata oluştu: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Sosyal', style: textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          _signUp
              ? 'Arkadaşlarınla challenge yapmak için hesap oluştur.'
              : 'Arkadaşlarınla challenge yapmak için giriş yap.',
        ),
        const SizedBox(height: 16),
        if (_signUp) ...[
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Görünen ad'),
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: const InputDecoration(labelText: 'E-posta'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _password,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Şifre'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_signUp ? 'Hesap oluştur' : 'Giriş yap'),
        ),
        TextButton(
          onPressed: _busy ? null : () => setState(() => _signUp = !_signUp),
          child: Text(_signUp ? 'Zaten hesabım var' : 'Hesap oluştur'),
        ),
        const SizedBox(height: 8),
        Text(
          'Koşu kayıtların cihazında kalır. Challenge\'lara yalnızca özet ilerlemen '
          '(mesafe, koşu sayısı veya süre) katıldığın kişilerle paylaşılır.',
          style: textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _SocialHome extends ConsumerWidget {
  const _SocialHome();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 0),
            child: Row(
              children: [
                Expanded(child: Text('Sosyal', style: textTheme.headlineMedium)),
                IconButton(
                  tooltip: 'Çıkış yap',
                  icon: const Icon(Icons.logout),
                  onPressed: () => ref.read(socialServiceProvider)?.signOut(),
                ),
              ],
            ),
          ),
          const TabBar(tabs: [Tab(text: 'Challenge'), Tab(text: 'Arkadaşlar')]),
          const Expanded(
            child: TabBarView(children: [_ChallengesTab(), _FriendsTab()]),
          ),
        ],
      ),
    );
  }
}

class _ChallengesTab extends ConsumerStatefulWidget {
  const _ChallengesTab();

  @override
  ConsumerState<_ChallengesTab> createState() => _ChallengesTabState();
}

class _ChallengesTabState extends ConsumerState<_ChallengesTab> {
  @override
  void initState() {
    super.initState();
    // Sekme açılınca kendi ilerlemeni arka planda güncelle (en iyi çaba).
    Future.microtask(() async {
      try {
        final service = ref.read(socialServiceProvider);
        final records = await ref.read(historyProvider.future);
        await service?.syncAllProgress(records);
      } catch (_) {
        // Çevrimdışıysa sonra tekrar denenir.
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final challenges = ref.watch(challengesProvider);
    final me = ref.watch(authStateProvider).valueOrNull?.uid;
    final now = DateTime.now();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FilledButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Yeni challenge'),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const CreateChallengeScreen()),
          ),
        ),
        const SizedBox(height: 12),
        challenges.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Challenge\'lar yüklenemedi: $e'),
          data: (list) {
            if (list.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Henüz challenge yok. Arkadaşlarını ekleyip ilk challenge\'ı başlat!',
                ),
              );
            }
            return Column(
              children: [
                for (final c in list)
                  Card(
                    child: ListTile(
                      leading: Icon(
                        c.hasEnded(now) ? Icons.emoji_events_outlined : Icons.flag_outlined,
                      ),
                      title: Text(c.title),
                      subtitle: Text(
                        '${c.type.label}: ${c.type.format(c.target)}\n'
                        '${formatDay(c.start)} - ${formatDay(c.end)}'
                        '${c.hasEnded(now) ? ' · Bitti' : (c.isActive(now) ? ' · Devam ediyor' : ' · Başlamadı')}'
                        '${c.creatorUid == me ? '' : '\nOluşturan: ${c.participantNames[c.creatorUid] ?? ''}'}',
                      ),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ChallengeDetailScreen(challenge: c),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _FriendsTab extends ConsumerStatefulWidget {
  const _FriendsTab();

  @override
  ConsumerState<_FriendsTab> createState() => _FriendsTabState();
}

class _FriendsTabState extends ConsumerState<_FriendsTab> {
  final _code = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _add() async {
    final service = ref.read(socialServiceProvider);
    if (service == null || _busy) return;
    setState(() => _busy = true);
    try {
      final friend = await service.addFriendByCode(_code.text);
      _code.clear();
      if (mounted) _toast('${friend.displayName} arkadaş olarak eklendi');
    } on SocialException catch (e) {
      if (mounted) _toast(e.message);
    } catch (e) {
      if (mounted) _toast('Arkadaş eklenemedi: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final profile = ref.watch(myProfileProvider).valueOrNull;
    final myCode = profile?['friendCode'] as String?;
    final friends = ref.watch(friendsProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Arkadaş kodun', style: textTheme.titleMedium),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(myCode ?? '...', style: textTheme.headlineSmall),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Kopyala',
                      icon: const Icon(Icons.copy),
                      onPressed: myCode == null
                          ? null
                          : () async {
                              await Clipboard.setData(ClipboardData(text: myCode));
                              if (mounted) _toast('Kod kopyalandı');
                            },
                    ),
                  ],
                ),
                Text(
                  'Bu kodu arkadaşınla paylaş; o da kodu girerek seni ekleyebilir.',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _code,
                textCapitalization: TextCapitalization.characters,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: 'Arkadaşının kodu',
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(width: 12),
            FilledButton(
              onPressed: _busy ? null : _add,
              child: const Text('Ekle'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Arkadaşların', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        friends.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Arkadaşlar yüklenemedi: $e'),
          data: (list) => list.isEmpty
              ? const Text('Henüz arkadaşın yok.')
              : Column(
                  children: [
                    for (final f in list)
                      ListTile(
                        leading: CircleAvatar(
                          child: Text(
                            f.displayName.isEmpty ? '?' : f.displayName[0].toUpperCase(),
                          ),
                        ),
                        title: Text(f.displayName),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
