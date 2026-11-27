import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'main.dart';
import 'scores.dart';
import 'sound.dart';

Route<T> fadeRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 450),
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (_, anim, _, child) {
      final a = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(a), child: child),
      );
    },
  );
}

// ---------------------------------------------------------------------------
// Splash
// ---------------------------------------------------------------------------

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void initState() {
    super.initState();
    _c.forward().then((_) {
      if (mounted) Navigator.of(context).pushReplacement(fadeRoute(const MenuScreen()));
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Backdrop(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            final title = Curves.easeOut.transform(((t - 0.45) / 0.25).clamp(0.0, 1.0));
            final bar = ((t - 0.3) / 0.65).clamp(0.0, 1.0);
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandTitle(),
                  const SizedBox(height: 18),
                  const Logo(),
                  const SizedBox(height: 28),
                  Opacity(
                    opacity: title,
                    child: Transform.translate(
                      offset: Offset(0, 12 * (1 - title)),
                      child: Text('Slide. Merge. Reach 2048.',
                          style: font(size: 17, weight: FontWeight.w500, color: Palette.muted)),
                    ),
                  ),
                  const SizedBox(height: 36),
                  Opacity(
                    opacity: title,
                    child: Container(
                      width: 160,
                      height: 4,
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(color: Palette.glass, borderRadius: BorderRadius.circular(4)),
                      child: FractionallySizedBox(
                        widthFactor: bar,
                        child: Container(
                          decoration: BoxDecoration(gradient: Palette.accent, borderRadius: BorderRadius.circular(4)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Menu
// ---------------------------------------------------------------------------

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  int _best = 0;

  /// A game was left unfinished: Play continues it.
  bool _hasSave = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _best = prefs.getInt('best') ?? 0;
        _hasSave = prefs.containsKey('game');
      });
    }
  }

  Future<void> _open(Widget page) async {
    Sfx.instance.play('merge3', volume: 0.6);
    await Navigator.of(context).push(fadeRoute(page));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Backdrop(
        child: SafeArea(
          child: Stack(
            children: [
              const Positioned(top: 12, right: 16, child: SoundButton()),
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const BrandTitle(),
                        const SizedBox(height: 16),
                        const Logo(),
                        const SizedBox(height: 22),
                        Text('Slide. Merge. Reach 2048.',
                            style: font(size: 16, weight: FontWeight.w500, color: Palette.muted)),
                        const SizedBox(height: 26),
                        Glass(
                          radius: 20,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.emoji_events_rounded, color: Palette.gold, size: 24),
                              const SizedBox(width: 10),
                              Text('BEST', style: font(size: 12, color: Palette.muted, spacing: 2)),
                              const SizedBox(width: 12),
                              Text('$_best', style: font(size: 24, weight: FontWeight.w800)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 36),
                        PrimaryButton(
                          label: _hasSave ? 'Continue' : 'Play',
                          icon: Icons.play_arrow_rounded,
                          big: true,
                          onTap: () => _open(const GameScreen()),
                        ),
                        const SizedBox(height: 18),
                        MenuButton(
                          icon: Icons.leaderboard_rounded,
                          label: 'High Scores',
                          onTap: () => _open(const HighScoresScreen()),
                        ),
                        const SizedBox(height: 12),
                        MenuButton(
                          icon: Icons.help_outline_rounded,
                          label: 'How to Play',
                          onTap: () => showHowToPlay(context),
                        ),
                      ],
                    ),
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

/// Wide glass button used for secondary menu actions.
class MenuButton extends StatelessWidget {
  const MenuButton({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Glass(
            radius: 18,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            child: Row(
              children: [
                Icon(icon, color: Palette.gold, size: 22),
                const SizedBox(width: 14),
                Expanded(child: Text(label, style: font(size: 16, weight: FontWeight.w700))),
                const Icon(Icons.chevron_right_rounded, color: Palette.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void showHowToPlay(BuildContext context) {
  Sfx.instance.play('move', volume: 0.6);
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (context) => Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
      decoration: BoxDecoration(
        color: Palette.bgMid,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Palette.glassBorder),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How to Play', style: font(size: 24, weight: FontWeight.w800)),
            const SizedBox(height: 18),
            _step(Icons.swipe_rounded, 'Swipe up, down, left or right. Every tile slides that way.'),
            _step(Icons.join_full_rounded, 'Two tiles with the same number join into one: 2 + 2 = 4.'),
            _step(Icons.emoji_events_rounded, 'Keep joining until you make the 2048 tile.'),
            _step(Icons.undo_rounded, 'Made a mistake? Undo takes back your last move.'),
            const SizedBox(height: 10),
            Center(child: PrimaryButton(label: 'Got it', onTap: () => Navigator.pop(context))),
          ],
        ),
      ),
    ),
  );
}

Widget _step(IconData icon, String text) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(gradient: Palette.accent, borderRadius: BorderRadius.circular(11)),
          child: Icon(icon, color: Palette.darkInk, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Text(text, style: font(size: 15, weight: FontWeight.w400, color: Palette.text, height: 1.4)),
          ),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// High scores
// ---------------------------------------------------------------------------

class HighScoresScreen extends StatefulWidget {
  const HighScoresScreen({super.key});

  @override
  State<HighScoresScreen> createState() => _HighScoresScreenState();
}

class _HighScoresScreenState extends State<HighScoresScreen> {
  List<int>? _scores;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await ScoreBook.top();
    if (mounted) setState(() => _scores = s);
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Palette.bgMid,
        title: Text('Clear scores?', style: font(size: 20, weight: FontWeight.w800)),
        content: Text('This removes all saved high scores on this device.',
            style: font(size: 15, weight: FontWeight.w400, color: Palette.muted)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('Cancel', style: font(color: Palette.muted))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text('Clear', style: font(color: Palette.coral))),
        ],
      ),
    );
    if (ok == true) {
      await ScoreBook.clear();
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scores = _scores;
    return Scaffold(
      body: Backdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        GlassIconButton(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Back',
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                        Expanded(
                          child: Center(
                            child: Text('High Scores', style: font(size: 24, weight: FontWeight.w800)),
                          ),
                        ),
                        GlassIconButton(
                          icon: Icons.delete_outline_rounded,
                          tooltip: 'Clear scores',
                          onTap: (scores?.isEmpty ?? true) ? null : _reset,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Expanded(
                      child: scores == null
                          ? const SizedBox()
                          : scores.isEmpty
                              ? _empty()
                              : ListView.separated(
                                  itemCount: scores.length,
                                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                                  itemBuilder: (context, i) => _row(i, scores[i]),
                                ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _empty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.emoji_events_outlined, color: Palette.muted, size: 56),
          const SizedBox(height: 14),
          Text('No scores yet', style: font(size: 20, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('Finish a game and it will show up here.',
              style: font(size: 15, weight: FontWeight.w400, color: Palette.muted)),
        ],
      ),
    );
  }

  Widget _row(int i, int score) {
    const medals = [Color(0xFFFFD36E), Color(0xFFD7DCE8), Color(0xFFE0A170)];
    final medal = i < 3 ? medals[i] : null;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + i * 60),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 20 * (1 - t)), child: child),
      ),
      child: Glass(
        radius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: medal ?? Palette.glass,
              ),
              child: Text('${i + 1}',
                  style: font(size: 16, weight: FontWeight.w800, color: medal != null ? Palette.darkInk : Palette.text)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(i == 0 ? 'Best game' : 'Game', style: font(size: 15, color: Palette.muted)),
            ),
            Text('$score', style: font(size: 24, weight: FontWeight.w800, color: medal ?? Palette.text)),
          ],
        ),
      ),
    );
  }
}

/// The game's name, "GLOW", shown above the 2048 tiles so together they read "Glow 2048".
class BrandTitle extends StatelessWidget {
  const BrandTitle({super.key});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (r) => Palette.accent.createShader(r),
      child: Text('GLOW', style: font(size: 34, weight: FontWeight.w800, color: Colors.white, spacing: 16)),
    );
  }
}