import 'dart:async';
import 'package:flutter/foundation.dart';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'menu.dart';
import 'scores.dart';
import 'sound.dart';

/// Tests switch this off because they cannot download fonts.
bool kUseGoogleFonts = true;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Fonts ship inside the app (assets/google_fonts), so the game looks right offline and never
  // contacts Google's font servers. Their OFL licences show on the licence page.
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(() async* {
    for (final f in const ['OFL-outfit.txt']) {
      yield LicenseEntryWithLineBreaks(['google_fonts'], await rootBundle.loadString('assets/google_fonts/$f'));
    }
  });
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  Sfx.instance.init();
  runApp(const Game2048App());
}

class Game2048App extends StatelessWidget {
  const Game2048App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '2048 Glow',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Palette.bgDeep,
      ),
      home: const SplashScreen(),
    );
  }
}

// ---------------------------------------------------------------------------
// Look & feel
// ---------------------------------------------------------------------------

class Palette {
  static const bgTop = Color(0xFF2A1B4A);
  static const bgMid = Color(0xFF15102A);
  static const bgDeep = Color(0xFF0B0816);
  static const text = Color(0xFFF7F3FF);
  static const muted = Color(0xFFA79DC4);
  static const glass = Color(0x14FFFFFF);
  static const glassBorder = Color(0x1FFFFFFF);
  static const gold = Color(0xFFFFD36E);
  static const coral = Color(0xFFFF7A59);
  static const darkInk = Color(0xFF2B2140);

  static const accent = LinearGradient(
    colors: [gold, coral],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class TileStyle {
  const TileStyle(this.top, this.bottom, this.text, {this.glow = 0});
  final Color top;
  final Color bottom;
  final Color text;
  final double glow; // 0..1
}

TileStyle tileStyle(int v) {
  switch (v) {
    case 2:
      return const TileStyle(Color(0xFFFBF7F0), Color(0xFFEDE4D3), Palette.darkInk);
    case 4:
      return const TileStyle(Color(0xFFFBEBCB), Color(0xFFF0D29C), Palette.darkInk);
    case 8:
      return const TileStyle(Color(0xFFFFC27A), Color(0xFFFF934F), Colors.white);
    case 16:
      return const TileStyle(Color(0xFFFF9466), Color(0xFFFF5F5F), Colors.white);
    case 32:
      return const TileStyle(Color(0xFFFF6B8B), Color(0xFFE73C7E), Colors.white);
    case 64:
      return const TileStyle(Color(0xFFE557B0), Color(0xFFB4199E), Colors.white, glow: 0.3);
    case 128:
      return const TileStyle(Color(0xFFB46CF2), Color(0xFF7B2CBF), Colors.white, glow: 0.5);
    case 256:
      return const TileStyle(Color(0xFF8C7BFF), Color(0xFF5A3FE0), Colors.white, glow: 0.55);
    case 512:
      return const TileStyle(Color(0xFF63A4FF), Color(0xFF3A5BD9), Colors.white, glow: 0.6);
    case 1024:
      return const TileStyle(Color(0xFF3FE0D0), Color(0xFF14A0AE), Colors.white, glow: 0.7);
    case 2048:
      return const TileStyle(Color(0xFFFFE08A), Color(0xFFF5A623), Palette.darkInk, glow: 1);
    default:
      return const TileStyle(Color(0xFF3A3150), Color(0xFF1A1428), Palette.gold, glow: 1);
  }
}

TextStyle font({
  double size = 14,
  FontWeight weight = FontWeight.w600,
  Color color = Palette.text,
  double? height,
  double? spacing,
  List<Shadow>? shadows,
}) {
  final base = TextStyle(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: spacing,
    shadows: shadows,
  );
  return kUseGoogleFonts ? GoogleFonts.outfit(textStyle: base) : base;
}

/// Deep gradient background with two soft light blooms.
class Backdrop extends StatelessWidget {
  const Backdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.bgTop, Palette.bgMid, Palette.bgDeep],
          stops: [0, 0.45, 1],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(top: -120, left: -80, child: _Bloom(color: Color(0x40FF7A59), size: 320)),
          const Positioned(bottom: -140, right: -100, child: _Bloom(color: Color(0x307B61FF), size: 380)),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _Bloom extends StatelessWidget {
  const _Bloom({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }
}

class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.radius = 16, this.padding});
  final Widget child;
  final double radius;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Palette.glass,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Palette.glassBorder),
      ),
      child: child,
    );
  }
}

/// Gold gradient pill button with a press-down effect.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({super.key, required this.label, required this.onTap, this.icon, this.big = false});
  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool big;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.95 : 1,
        duration: const Duration(milliseconds: 90),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: widget.big ? 48 : 20, vertical: widget.big ? 18 : 12),
          decoration: BoxDecoration(
            gradient: Palette.accent,
            borderRadius: BorderRadius.circular(40),
            boxShadow: [
              BoxShadow(color: Palette.coral.withValues(alpha: 0.45), blurRadius: 24, offset: const Offset(0, 8)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, color: Palette.darkInk, size: widget.big ? 26 : 20),
                const SizedBox(width: 8),
              ],
              Text(widget.label,
                  style: font(size: widget.big ? 22 : 16, weight: FontWeight.w800, color: Palette.darkInk)),
            ],
          ),
        ),
      ),
    );
  }
}

class GlassIconButton extends StatelessWidget {
  const GlassIconButton({super.key, required this.icon, required this.onTap, this.tooltip});
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Palette.glass,
              border: Border.all(color: Palette.glassBorder),
            ),
            child: Icon(icon, color: enabled ? Palette.text : Palette.muted.withValues(alpha: 0.4), size: 22),
          ),
        ),
      ),
    );
  }
}

class SoundButton extends StatelessWidget {
  const SoundButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: Sfx.instance.enabled,
      builder: (context, on, _) => GlassIconButton(
        icon: on ? Icons.volume_up_rounded : Icons.volume_off_rounded,
        tooltip: on ? 'Sound on' : 'Sound off',
        onTap: Sfx.instance.toggle,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Home
// ---------------------------------------------------------------------------

/// Four tiles spelling 2 0 4 8 that drop in one after another.
class Logo extends StatelessWidget {
  const Logo({super.key});

  @override
  Widget build(BuildContext context) {
    const digits = ['2', '0', '4', '8'];
    const values = [2, 16, 128, 2048];
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1200),
      builder: (context, t, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 4; i++)
            Builder(builder: (context) {
              final local = ((t - i * 0.15) / 0.55).clamp(0.0, 1.0);
              final y = Curves.easeOutBack.transform(local);
              final style = tileStyle(values[i]);
              return Opacity(
                opacity: local,
                child: Transform.translate(
                  offset: Offset(0, (1 - y) * -40),
                  child: Transform.rotate(
                    angle: (i.isEven ? -1 : 1) * 0.06,
                    child: Container(
                      width: 68,
                      height: 68,
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: _tileDecoration(style, 16),
                      alignment: Alignment.center,
                      child: Text(digits[i], style: font(size: 40, weight: FontWeight.w900, color: style.text)),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

BoxDecoration _tileDecoration(TileStyle s, double radius) {
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [s.top, s.bottom],
    ),
    boxShadow: [
      BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 5)),
      if (s.glow > 0) BoxShadow(color: s.bottom.withValues(alpha: 0.55 * s.glow), blurRadius: 22),
    ],
  );
}

// ---------------------------------------------------------------------------
// Game
// ---------------------------------------------------------------------------

enum Dir { left, right, up, down }

class Tile {
  Tile({required this.id, required this.value, required this.r, required this.c});

  final int id;
  int value;
  int r;
  int c;

  /// Tile was merged into another one and is removed after the slide.
  bool dead = false;

  /// Value this tile gets once the slide animation finishes.
  int? pendingValue;
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  static const int size = 4;
  static const Duration slide = Duration(milliseconds: 120);

  final Random _rng = Random();
  final FocusNode _focus = FocusNode();
  final Sfx _sfx = Sfx.instance;

  List<Tile> _tiles = [];
  int _nextId = 0;
  int _score = 0;
  int _best = 0;
  int _bestAtStart = 0;
  int _lastGain = 0;
  int _gainTick = 0;
  bool _busy = false;
  Dir? _queued;
  bool _won = false;
  bool _keepPlaying = false;
  bool _over = false;

  // One step of undo.
  List<(int, int, int)>? _undoTiles;
  int _undoScore = 0;

  Offset _dragDelta = Offset.zero;
  bool _dragHandled = false;

  @override
  void initState() {
    super.initState();
    _loadBest();
    _restoreOrNew();
  }

  // ---- Saved game: closing the app keeps the board ----

  static const _saveKey = 'game';

  /// Saves the board after every change. A finished game is not kept.
  Future<void> _saveGame() async {
    final prefs = await SharedPreferences.getInstance();
    if (_over) {
      await prefs.remove(_saveKey);
      return;
    }
    final tiles = [for (final t in _tiles) if (!t.dead) '${t.pendingValue ?? t.value},${t.r},${t.c}'];
    await prefs.setString(_saveKey, '$_score|$_won|$_keepPlaying|${tiles.join(';')}');
  }

  /// Continues the saved board if there is one, otherwise deals a new game.
  Future<void> _restoreOrNew() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_saveKey);
    if (!mounted) return;
    try {
      if (raw == null) throw const FormatException('no save');
      final parts = raw.split('|');
      final tiles = [
        for (final t in parts[3].split(';'))
          if (t.isNotEmpty)
            Tile(
              id: _nextId++,
              value: int.parse(t.split(',')[0]),
              r: int.parse(t.split(',')[1]),
              c: int.parse(t.split(',')[2]),
            ),
      ];
      if (tiles.isEmpty) throw const FormatException('empty board');
      setState(() {
        _tiles = tiles;
        _score = int.parse(parts[0]);
        _won = parts[1] == 'true';
        _keepPlaying = parts[2] == 'true';
        _over = !_canMove();
      });
    } catch (_) {
      _newGame(silent: true);
    }
  }

  @override
  void dispose() {
    _record();
    _focus.dispose();
    super.dispose();
  }

  bool _recorded = false;

  /// Saves the current game to the high-score list once.
  void _record() {
    if (_recorded || _score <= 0) return;
    _recorded = true;
    ScoreBook.add(_score);
  }

  Future<void> _loadBest() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _best = prefs.getInt('best') ?? 0;
      _bestAtStart = _best;
    });
  }

  Future<void> _saveBest() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('best', _best);
  }

  void _newGame({bool silent = false}) {
    if (!silent) _sfx.play('undo', volume: 0.6);
    _record();
    setState(() {
      _recorded = false;
      _tiles = [];
      _score = 0;
      _bestAtStart = _best;
      _won = false;
      _keepPlaying = false;
      _over = false;
      _undoTiles = null;
      _spawn();
      _spawn();
    });
    _saveGame();
  }

  void _spawn() {
    final taken = {for (final t in _tiles) t.r * size + t.c};
    final empty = [for (var i = 0; i < size * size; i++) if (!taken.contains(i)) i];
    if (empty.isEmpty) return;
    final pos = empty[_rng.nextInt(empty.length)];
    _tiles.add(Tile(
      id: _nextId++,
      value: _rng.nextDouble() < 0.9 ? 2 : 4,
      r: pos ~/ size,
      c: pos % size,
    ));
  }

  (int, int) _cell(Dir d, int line, int k) {
    switch (d) {
      case Dir.left:
        return (line, k);
      case Dir.right:
        return (line, size - 1 - k);
      case Dir.up:
        return (k, line);
      case Dir.down:
        return (size - 1 - k, line);
    }
  }

  void _move(Dir d) {
    if (_busy) {
      _queued = d; // remember a fast second swipe instead of dropping it
      return;
    }
    if (_over || (_won && !_keepPlaying)) return;

    final snapshot = [for (final t in _tiles) (t.value, t.r, t.c)];
    final snapshotScore = _score;

    final grid = <int, Tile>{for (final t in _tiles) t.r * size + t.c: t};
    var moved = false;
    var gained = 0;
    var biggest = 0;

    for (var line = 0; line < size; line++) {
      final cells = [for (var k = 0; k < size; k++) _cell(d, line, k)];
      final lineTiles = [
        for (final (r, c) in cells)
          if (grid[r * size + c] != null) grid[r * size + c]!
      ];

      var target = 0;
      Tile? last;
      var lastMerged = false;
      for (final t in lineTiles) {
        if (last != null && !lastMerged && last.value == t.value) {
          t.r = last.r;
          t.c = last.c;
          t.dead = true;
          last.pendingValue = last.value * 2;
          gained += last.value * 2;
          biggest = max(biggest, last.value * 2);
          lastMerged = true;
          moved = true;
        } else {
          final (r, c) = cells[target];
          if (t.r != r || t.c != c) moved = true;
          t.r = r;
          t.c = c;
          target++;
          last = t;
          lastMerged = false;
        }
      }
    }

    if (!moved) return;

    _sfx.play('move', volume: 0.5);
    _undoTiles = snapshot;
    _undoScore = snapshotScore;
    _busy = true;
    setState(() {}); // start the slide

    Timer(slide, () {
      if (!mounted) return;
      var justWon = false;
      setState(() {
        _tiles.removeWhere((t) => t.dead);
        for (final t in _tiles) {
          if (t.pendingValue != null) {
            t.value = t.pendingValue!;
            t.pendingValue = null;
            if (t.value == 2048 && !_won) {
              _won = true;
              justWon = true;
            }
          }
        }
        if (gained > 0) {
          _score += gained;
          _lastGain = gained;
          _gainTick++;
        }
        if (_score > _best) {
          _best = _score;
          _saveBest();
        }
        _spawn();
        _over = !_canMove();
        _busy = false;
      });

      if (justWon) {
        _sfx.play('win');
        _sfx.haptic(HapticKind.heavy);
      } else if (_over) {
        _record();
        _sfx.play('over');
        _sfx.haptic(HapticKind.heavy);
      } else if (gained > 0) {
        final step = (log(biggest) / ln2).round() - 2; // 4 -> 0, 8 -> 1 ...
        _sfx.play('merge${step.clamp(0, 5)}', volume: 0.8);
        _sfx.haptic(biggest >= 128 ? HapticKind.medium : HapticKind.light);
      }

      _saveGame();
      final next = _queued;
      _queued = null;
      if (next != null) _move(next);
    });
  }

  bool _canMove() {
    if (_tiles.length < size * size) return true;
    final grid = <int, int>{for (final t in _tiles) t.r * size + t.c: t.value};
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        final v = grid[r * size + c];
        if (c + 1 < size && grid[r * size + c + 1] == v) return true;
        if (r + 1 < size && grid[(r + 1) * size + c] == v) return true;
      }
    }
    return false;
  }

  void _undo() {
    final snap = _undoTiles;
    if (snap == null || _busy) return;
    _sfx.play('undo', volume: 0.7);
    setState(() {
      _tiles = [for (final (v, r, c) in snap) Tile(id: _nextId++, value: v, r: r, c: c)];
      _score = _undoScore;
      _over = false;
      _undoTiles = null;
    });
    _saveGame();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    Dir? d;
    if (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.keyA) d = Dir.left;
    if (k == LogicalKeyboardKey.arrowRight || k == LogicalKeyboardKey.keyD) d = Dir.right;
    if (k == LogicalKeyboardKey.arrowUp || k == LogicalKeyboardKey.keyW) d = Dir.up;
    if (k == LogicalKeyboardKey.arrowDown || k == LogicalKeyboardKey.keyS) d = Dir.down;
    if (d == null) return KeyEventResult.ignored;
    _move(d);
    return KeyEventResult.handled;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_dragHandled) return;
    _dragDelta += details.delta;
    if (_dragDelta.distance < 24) return;
    _dragHandled = true;
    final dx = _dragDelta.dx, dy = _dragDelta.dy;
    if (dx.abs() > dy.abs()) {
      _move(dx > 0 ? Dir.right : Dir.left);
    } else {
      _move(dy > 0 ? Dir.down : Dir.up);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Backdrop(
        child: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (_) {
              _dragDelta = Offset.zero;
              _dragHandled = false;
            },
            onPanUpdate: _onPanUpdate,
            child: SafeArea(
              child: LayoutBuilder(builder: (context, box) {
                final boardSize = [box.maxWidth - 32, 460.0, box.maxHeight - 290]
                    .reduce(min)
                    .clamp(220.0, 460.0);
                return Center(
                  child: SizedBox(
                    width: boardSize,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _topBar(),
                        const SizedBox(height: 18),
                        _scores(),
                        const SizedBox(height: 18),
                        _board(boardSize),
                        const SizedBox(height: 22),
                        _actions(),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return Row(
      children: [
        GlassIconButton(
          icon: Icons.arrow_back_rounded,
          tooltip: 'Home',
          onTap: () => Navigator.of(context).maybePop(),
        ),
        Expanded(
          child: Center(
            child: ShaderMask(
              shaderCallback: (r) => Palette.accent.createShader(r),
              child: Text('2048 Glow', style: font(size: 28, weight: FontWeight.w900, color: Colors.white)),
            ),
          ),
        ),
        const SoundButton(),
      ],
    );
  }

  Widget _scores() {
    return Row(
      children: [
        Expanded(child: _scorePill('SCORE', _score, showGain: true)),
        const SizedBox(width: 12),
        Expanded(child: _scorePill('BEST', _best, icon: Icons.emoji_events_rounded)),
      ],
    );
  }

  Widget _scorePill(String label, int value, {bool showGain = false, IconData? icon}) {
    return Glass(
      radius: 18,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Column(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 14, color: Palette.gold),
                    const SizedBox(width: 4),
                  ],
                  Text(label, style: font(size: 12, color: Palette.muted, spacing: 2)),
                ],
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(end: value.toDouble()),
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOut,
                builder: (context, v, _) => Text('${v.round()}', style: font(size: 26, weight: FontWeight.w800)),
              ),
            ],
          ),
          if (showGain && _gainTick > 0)
            Positioned(
              right: 0,
              top: 0,
              child: IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(_gainTick),
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 700),
                  builder: (context, t, _) => Opacity(
                    opacity: (1 - t).clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(0, -18 * t),
                      child: Text('+$_lastGain',
                          style: font(size: 15, weight: FontWeight.w800, color: Palette.gold)),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _actions() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GlassIconButton(icon: Icons.undo_rounded, tooltip: 'Undo', onTap: _undoTiles == null ? null : _undo),
        const SizedBox(width: 16),
        PrimaryButton(label: 'New game', icon: Icons.refresh_rounded, onTap: _newGame),
      ],
    );
  }

  Widget _board(double boardSize) {
    const gap = 10.0;
    final cell = (boardSize - gap * (size + 1)) / size;
    double pos(int i) => gap + i * (cell + gap);

    // Dead tiles first so the surviving tile is drawn on top.
    final ordered = [..._tiles]..sort((a, b) => (b.dead ? 1 : 0) - (a.dead ? 1 : 0));

    return Container(
      width: boardSize,
      height: boardSize,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: const Color(0x1AFFFFFF),
        border: Border.all(color: Palette.glassBorder),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 40, offset: const Offset(0, 20)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Stack(
          children: [
            for (var r = 0; r < size; r++)
              for (var c = 0; c < size; c++)
                Positioned(
                  left: pos(c),
                  top: pos(r),
                  width: cell,
                  height: cell,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0x0FFFFFFF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0x0AFFFFFF)),
                    ),
                  ),
                ),
            for (final t in ordered)
              AnimatedPositioned(
                key: ValueKey(t.id),
                duration: slide,
                curve: Curves.easeOutCubic,
                left: pos(t.c),
                top: pos(t.r),
                width: cell,
                height: cell,
                child: TileView(value: t.value, size: cell),
              ),
            if (_over || (_won && !_keepPlaying)) _overlay(),
          ],
        ),
      ),
    );
  }

  Widget _overlay() {
    final win = _won && !_keepPlaying;
    final newBest = _score > _bestAtStart && _score > 0;
    return Positioned.fill(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
        builder: (context, v, child) => BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8 * v, sigmaY: 8 * v),
          child: Opacity(opacity: v, child: Transform.scale(scale: 0.94 + 0.06 * v, child: child)),
        ),
        child: Container(
          color: Palette.bgDeep.withValues(alpha: 0.55),
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(win ? Icons.auto_awesome_rounded : Icons.grid_off_rounded,
                  color: win ? Palette.gold : Palette.muted, size: 40),
              const SizedBox(height: 10),
              Text(win ? 'You made 2048!' : 'No moves left',
                  textAlign: TextAlign.center, style: font(size: 30, weight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text('Score $_score', style: font(size: 18, weight: FontWeight.w500, color: Palette.muted)),
              if (newBest) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(gradient: Palette.accent, borderRadius: BorderRadius.circular(20)),
                  child: Text('NEW BEST',
                      style: font(size: 12, weight: FontWeight.w800, color: Palette.darkInk, spacing: 1.5)),
                ),
              ],
              const SizedBox(height: 22),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (win)
                    TextButton(
                      onPressed: () {
                        setState(() => _keepPlaying = true);
                        _saveGame();
                      },
                      child: Text('Keep going', style: font(size: 16, color: Palette.text)),
                    ),
                  PrimaryButton(label: 'Play again', icon: Icons.refresh_rounded, onTap: _newGame),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TileView extends StatelessWidget {
  const TileView({super.key, required this.value, required this.size});

  final int value;
  final double size;

  @override
  Widget build(BuildContext context) {
    final digits = '$value'.length;
    final fontSize = size * (digits <= 2 ? 0.46 : digits == 3 ? 0.37 : 0.29);
    final s = tileStyle(value);
    final radius = size * 0.2;

    // Keyed by value: a new tile or a merge rebuilds this and replays the pop.
    return TweenAnimationBuilder<double>(
      key: ValueKey(value),
      tween: Tween(begin: 0.4, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
      child: Container(
        decoration: _tileDecoration(s, radius),
        child: Stack(
          children: [
            // Glossy highlight on the top half.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: size * 0.5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.white.withValues(alpha: 0.28), Colors.white.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
            Center(
              child: Text(
                '$value',
                style: font(
                  size: fontSize,
                  weight: FontWeight.w800,
                  color: s.text,
                  shadows: s.text == Colors.white
                      ? [Shadow(color: Colors.black.withValues(alpha: 0.25), offset: const Offset(0, 2), blurRadius: 4)]
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
