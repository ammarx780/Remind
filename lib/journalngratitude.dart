import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ionicons/ionicons.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/dialog_utils.dart';
import 'login_signup_screen.dart';
import 'core/services/user_stats_service.dart';
import 'services/analytics_service.dart';
import 'package:uuid/uuid.dart';
import 'core/theme/screen_header.dart';
import 'core/theme/animated_gradient_bg.dart';

// ══════════════════════════════════════════════════════════════════════════════
// ENUMS
// ══════════════════════════════════════════════════════════════════════════════

enum GratWriteMode { guided, freeWrite }

// ══════════════════════════════════════════════════════════════════════════════
// CONSTANTS
// ══════════════════════════════════════════════════════════════════════════════

const _brandBlue = Color(0xFF5B8FD8);
const _textPrimary = Color(0xFF2D3142);
const _textSecondary = Color(0xFF6B7280);
const _bgPage = Color(0xFFF5F7FA);
const _journalColor = Color(0xFF5B8FD8);
const _journalLight = Color(0xFFEEF4FF);
const _gratitudeColor = Color(0xFF10B981);
const _gratitudeLight = Color(0xFFECFDF5);
const _trashRetentionDays = 7;

const _journalPrompts = [
  "What's been occupying your thoughts today?",
  "Describe something that challenged you recently.",
  "What do you wish was different right now?",
  "Write about a moment that made you pause.",
  "What are you carrying that you haven't said out loud?",
  "What would you tell yourself six months ago?",
];

// ══════════════════════════════════════════════════════════════════════════════
// DATA MODEL
// ══════════════════════════════════════════════════════════════════════════════

class Entry {
  String id;
  String content;
  DateTime timestamp;
  String type; // 'journal' | 'gratitude'
  DateTime? deletedAt;
  List<String> gratitudeLines;

  Entry({
    required this.id,
    required this.content,
    required this.timestamp,
    required this.type,
    this.deletedAt,
    List<String>? gratitudeLines,
  }) : gratitudeLines = gratitudeLines ?? [];

  bool get isExpired {
    if (deletedAt == null) return false;
    return DateTime.now().difference(deletedAt!).inDays >= _trashRetentionDays;
  }

  String get displayContent {
    if (type == 'gratitude' && gratitudeLines.isNotEmpty) {
      return gratitudeLines.where((l) => l.trim().isNotEmpty).join(' · ');
    }
    return content;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'content': content,
    'timestamp': timestamp.millisecondsSinceEpoch,
    'type': type,
    'deletedAt': deletedAt?.millisecondsSinceEpoch,
    'gratitudeLines': gratitudeLines,
  };

  factory Entry.fromJson(Map<String, dynamic> map) => Entry(
    id: map['id']?.toString() ?? '',
    content: map['content']?.toString() ?? '',
    timestamp: DateTime.fromMillisecondsSinceEpoch(
      (map['timestamp'] as num?)?.toInt() ?? 0,
    ),
    type: map['type']?.toString() ?? 'journal',
    deletedAt:
        map['deletedAt'] != null
            ? DateTime.fromMillisecondsSinceEpoch(
              (map['deletedAt'] as num).toInt(),
            )
            : null,
    gratitudeLines:
        (map['gratitudeLines'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList(),
  );
}

// ══════════════════════════════════════════════════════════════════════════════
// STORAGE SERVICE — routes to Firebase or SharedPreferences
// ══════════════════════════════════════════════════════════════════════════════

class _StorageService {
  static final _auth = FirebaseAuth.instance;
  static DatabaseReference get _db =>
      FirebaseDatabase.instanceFor(
        app: Firebase.app(),
        databaseURL:
            const String.fromEnvironment('FIREBASE_DATABASE_URL'),
      ).ref();

  static bool get _isLoggedIn {
    final u = _auth.currentUser;
    return u != null && !u.isAnonymous;
  }

  static String? get _uid => _auth.currentUser?.uid;
  static const _secureStorage = FlutterSecureStorage();

  // ── Load ──
  static Future<List<Entry>> loadEntries() async {
    if (_isLoggedIn && _uid != null) {
      return _loadFromFirebase();
    }
    return _loadFromLocal();
  }

  static Future<List<Entry>> _loadFromFirebase() async {
    final entries = <Entry>[];
    try {
      final snap = await _db.child('users/$_uid/entries').get();
      if (snap.exists && snap.value != null) {
        final data = Map<String, dynamic>.from(snap.value as Map);
        for (final v in data.values) {
          entries.add(Entry.fromJson(Map<String, dynamic>.from(v as Map)));
        }
      }
    } catch (_) {}
    entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return entries;
  }

  static Future<List<Entry>> _loadFromLocal() async {
    final raw = await _secureStorage.read(key: 'journal_entries');
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final entries =
          list
              .map((e) => Entry.fromJson(Map<String, dynamic>.from(e)))
              .toList();
      entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return entries;
    } catch (_) {
      return [];
    }
  }

  // ── Migration ──
  static Future<void> migrateLocalToFirebase() async {
    if (!_isLoggedIn || _uid == null) return;

    final localEntries = await _loadFromLocal();
    if (localEntries.isEmpty) return;

    try {
      final updates = <String, dynamic>{};
      for (final e in localEntries) {
        updates['users/$_uid/entries/${e.id}'] = e.toJson();
      }
      await _db.update(updates);

      // Clear local storage after successful migration
      await _secureStorage.delete(key: 'journal_entries');
    } catch (e) {
      debugPrint('Migration failed: $e');
    }
  }

  // ── Save single entry ──
  static Future<void> saveEntry(Entry e) async {
    if (_isLoggedIn && _uid != null) {
      try {
        await _db.child('users/$_uid/entries/${e.id}').set(e.toJson());
      } catch (_) {}
    } else {
      await _persistLocal(null);
    }
  }

  // ── Update single entry ──
  static Future<void> updateEntry(Entry e) async => saveEntry(e);

  // ── Delete from remote ──
  static Future<void> deleteEntry(String entryId) async {
    if (_isLoggedIn && _uid != null) {
      try {
        await _db.child('users/$_uid/entries/$entryId').remove();
      } catch (_) {}
    } else {
      await _persistLocal(null);
    }
  }

  // ── Persist full local list (anonymous) ──
  static Future<void> persistLocal(List<Entry> entries) async =>
      _persistLocal(entries);

  static Future<void> _persistLocal(List<Entry>? entries) async {
    if (entries == null) return;
    await _secureStorage.write(
      key: 'journal_entries',
      value: jsonEncode(entries.map((e) => e.toJson()).toList()),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// ROOT — Journal nav tab entry point
// ══════════════════════════════════════════════════════════════════════════════

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => JournalScreenState();
}

class JournalScreenState extends State<JournalScreen> {
  final List<Entry> _entries = [];
  final List<Entry> _trash = [];
  bool _loaded = false;
  String? _queuedAction;

  @override
  void initState() {
    super.initState();
    _loadData();
    UserStatsService.instance.addListener(_handleServiceChange);
  }

  @override
  void dispose() {
    UserStatsService.instance.removeListener(_handleServiceChange);
    super.dispose();
  }

  void _handleServiceChange() {
    final action = UserStatsService.instance.pendingAction;
    if (action != null) {
      UserStatsService.instance.consumeAction();
      openAction(action);
    }
  }

  void openAction(String action) {
    if (!_loaded) {
      _queuedAction = action;
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => _WriteScreen(
              type: action,
              entries: _entries,
              trash: _trash,
              onAddEntry: _addEntry,
              onUpdateEntry: _updateEntry,
              onMoveToTrash: _moveToTrash,
              onRestore: _restore,
              onPermanentDelete: _permanentDelete,
              onPurgeExpired: _purgeExpired,
            ),
      ),
    );
  }

  Future<void> _loadData() async {
    // Quiet migration if logged in
    final u = FirebaseAuth.instance.currentUser;
    if (u != null && !u.isAnonymous) {
      await _StorageService.migrateLocalToFirebase();
    }

    final loaded = await _StorageService.loadEntries();
    if (!mounted) return;
    setState(() {
      _entries.clear();
      _trash.clear();
      _entries.addAll(loaded.where((e) => e.deletedAt == null));
      _trash.addAll(loaded.where((e) => e.deletedAt != null));
      _loaded = true;
    });

    if (_queuedAction != null) {
      final act = _queuedAction!;
      _queuedAction = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => openAction(act));
    }
  }

  void _addEntry(Entry e) {
    setState(() => _entries.insert(0, e));
    _StorageService.saveEntry(e);
    _persistIfAnon();
    if (e.type == 'journal') {
        UserStatsService.instance.incrementJournalCount();
        AnalyticsService.logSession(ActivitySession(
          id: const Uuid().v4(),
          type: 'journaling',
          timestamp: DateTime.now(),
          duration: const Duration(minutes: 2), // Default to 2 minutes
          explicitMoodDelta: 1, // Let's pretend the user gets a boost!
        ));
    }
  }

  void _updateEntry(Entry e) {
    setState(() {});
    _StorageService.updateEntry(e);
    _persistIfAnon();
  }

  void _moveToTrash(Entry e) {
    setState(() {
      _entries.remove(e);
      e.deletedAt = DateTime.now();
      _trash.insert(0, e);
    });
    _StorageService.deleteEntry(e.id);
    _persistIfAnon();
  }

  void _restore(Entry e) {
    setState(() {
      _trash.remove(e);
      e.deletedAt = null;
      _entries.insert(0, e);
    });
    _StorageService.saveEntry(e);
    _persistIfAnon();
  }

  void _permanentDelete(Entry e) {
    setState(() => _trash.remove(e));
    _persistIfAnon();
  }

  void _purgeExpired() {
    _trash.removeWhere((e) => e.isExpired);
  }

  void _persistIfAnon() {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null || u.isAnonymous) {
      final all = [..._entries, ..._trash];
      _StorageService.persistLocal(all);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Material(
        color: _bgPage,
        child: Center(child: CircularProgressIndicator(color: _brandBlue)),
      );
    }
    return Material(
      color: Colors.transparent,
      child: AnimatedGradientBackground(
        child: Stack(
          children: [
            // Massive decorative vector watermark
            Positioned(
              bottom: -40,
              right: -40,
              child: Icon(
                Ionicons.book_outline,
                size: 300,
                color: _brandBlue.withValues(alpha: 0.05),
              ),
            ),
            SafeArea(
              bottom: false,
              child: _LandingScreen(
                entries: _entries,
                trash: _trash,
                onAddEntry: _addEntry,
                onUpdateEntry: _updateEntry,
                onMoveToTrash: _moveToTrash,
                onRestore: _restore,
                onPermanentDelete: _permanentDelete,
                onPurgeExpired: _purgeExpired,
                onRefresh: _loadData,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// LANDING SCREEN
// ══════════════════════════════════════════════════════════════════════════════

class _LandingScreen extends StatefulWidget {
  final List<Entry> entries;
  final List<Entry> trash;
  final void Function(Entry) onAddEntry;
  final void Function(Entry) onUpdateEntry;
  final void Function(Entry) onMoveToTrash;
  final void Function(Entry) onRestore;
  final void Function(Entry) onPermanentDelete;
  final VoidCallback onPurgeExpired;
  final VoidCallback? onRefresh;

  const _LandingScreen({
    required this.entries,
    required this.trash,
    required this.onAddEntry,
    required this.onUpdateEntry,
    required this.onMoveToTrash,
    required this.onRestore,
    required this.onPermanentDelete,
    required this.onPurgeExpired,
    this.onRefresh,
  });

  @override
  State<_LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<_LandingScreen> {
  bool _anonBannerDismissed = false;

  bool get _showAnonBanner {
    if (_anonBannerDismissed) return false;
    final u = FirebaseAuth.instance.currentUser;
    return (u == null || u.isAnonymous) && widget.entries.isNotEmpty;
  }

  void _open(String type) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => _WriteScreen(
              type: type,
              entries: widget.entries,
              trash: widget.trash,
              onAddEntry: widget.onAddEntry,
              onUpdateEntry: widget.onUpdateEntry,
              onMoveToTrash: widget.onMoveToTrash,
              onRestore: widget.onRestore,
              onPermanentDelete: widget.onPermanentDelete,
              onPurgeExpired: widget.onPurgeExpired,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Fixed header ──
        _LandingHeader(),

        // ── Body content ──
        Expanded(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
            children: [
              // Anonymous user banner
              if (_showAnonBanner) ...[
                _AnonBanner(
                  onDismiss: () => setState(() => _anonBannerDismissed = true),
                  onSignIn: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const LoginSignupScreen(),
                      ),
                    );
                    if (mounted) {
                      widget.onRefresh?.call();
                    }
                  },
                ),
                const SizedBox(height: 20),
              ],

              _ModeCard(
                type: 'journal',
                title: 'Journal',
                subtitle: 'Write freely.\nNo judgment here.',
                icon: Ionicons.book_outline,
                color: _journalColor,
                bgColor: _journalLight,
                lastEntry:
                    widget.entries.where((e) => e.type == 'journal').isNotEmpty
                        ? widget.entries.firstWhere((e) => e.type == 'journal')
                        : null,
                onTap: () => _open('journal'),
              ),
              const SizedBox(height: 20),
              _ModeCard(
                type: 'gratitude',
                title: 'Gratitude',
                subtitle: 'Notice the good.\nCount your blessings.',
                icon: Ionicons.heart_outline,
                color: _gratitudeColor,
                bgColor: _gratitudeLight,
                lastEntry:
                    widget.entries
                            .where((e) => e.type == 'gratitude')
                            .isNotEmpty
                        ? widget.entries.firstWhere(
                          (e) => e.type == 'gratitude',
                        )
                        : null,
                onTap: () => _open('gratitude'),
              ),
              const SizedBox(height: 28),
              _StatsRow(entries: widget.entries, trash: widget.trash),
              const SizedBox(height: 32),

              const SizedBox(height: 120),
            ],
          ),
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// LANDING HEADER
// ══════════════════════════════════════════════════════════════════════════════

class _LandingHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ScreenHeader(
      imagePath: 'assets/images/headers/journal_header.png',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Journal',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.7),
                letterSpacing: 1.1,
              ),
            ),
            const Text(
              'Your Writing Space',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: -0.5,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Express, reflect, and grow.',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// MODE CARD
// ══════════════════════════════════════════════════════════════════════════════

class _ModeCard extends StatelessWidget {
  final String type;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final Entry? lastEntry;
  final VoidCallback onTap;

  const _ModeCard({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.lastEntry,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.80),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.10),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.5),
                width: 1.5,
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -18,
                  bottom: -18,
                  child: Icon(
                    icon,
                    size: 110,
                    color: color.withValues(alpha: 0.055),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: bgColor,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(icon, color: color, size: 22),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: bgColor,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Open',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: color,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Ionicons.arrow_forward,
                                  size: 12,
                                  color: color,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 13,
                          color: _textSecondary,
                          height: 1.45,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (lastEntry != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: bgColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Ionicons.time_outline,
                                size: 13,
                                color: color.withValues(alpha: 0.7),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  lastEntry!.displayContent,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: color.withValues(alpha: 0.8),
                                    fontWeight: FontWeight.w600,
                                  ),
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
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// STATS ROW
// ══════════════════════════════════════════════════════════════════════════════

class _StatsRow extends StatelessWidget {
  final List<Entry> entries;
  final List<Entry> trash;
  const _StatsRow({required this.entries, this.trash = const []});

  @override
  Widget build(BuildContext context) {
    final journalCount = entries.where((e) => e.type == 'journal').length;
    final gratitudeCount = entries.where((e) => e.type == 'gratitude').length;

    final allEntries = [...entries, ...trash];
    final days =
        allEntries
            .map((e) {
              final d = e.timestamp;
              return DateTime(d.year, d.month, d.day);
            })
            .toSet()
            .toList()
          ..sort((a, b) => b.compareTo(a));

    int streak = 0;
    DateTime check = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    
    // If user hasn't logged today, allow streak to continue from yesterday
    if (days.isNotEmpty && days.first != check) {
      final yesterday = check.subtract(const Duration(days: 1));
      if (days.first == yesterday) {
        check = yesterday;
      }
    }

    for (final d in days) {
      if (d == check) {
        streak++;
        check = check.subtract(const Duration(days: 1));
      } else if (d.isAfter(check)) {
        continue; // Multiple logs in one day
      } else {
        break;
      }
    }

    return Row(
      children: [
        _StatChip(
          value: '$journalCount',
          label: 'Journal\nEntries',
          icon: Ionicons.book_outline,
          color: _journalColor,
        ),
        const SizedBox(width: 12),
        _StatChip(
          value: '$gratitudeCount',
          label: 'Gratitude\nNotes',
          icon: Ionicons.heart_outline,
          color: _gratitudeColor,
        ),
        const SizedBox(width: 12),
        _StatChip(
          value: '$streak',
          label: 'Day\nStreak',
          icon: Ionicons.flame_outline,
          color: const Color(0xFFF59E0B),
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;

  const _StatChip({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.5),
                width: 1.5,
              ),
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 10,
                    color: _textSecondary,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// ANONYMOUS USER BANNER
// ══════════════════════════════════════════════════════════════════════════════

class _AnonBanner extends StatelessWidget {
  final VoidCallback onDismiss;
  final VoidCallback onSignIn;

  const _AnonBanner({required this.onDismiss, required this.onSignIn});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFF59E0B).withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Ionicons.alert_circle_outline,
            size: 18,
            color: Color(0xFFF59E0B),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your data may not persist',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF92400E),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'You\'re using ReMind without an account. '
                  'Your entries are stored locally and may be lost '
                  'if you uninstall the app or change devices.',
                  style: TextStyle(
                    fontSize: 12,
                    color: const Color(0xFF92400E).withValues(alpha: 0.8),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: onSignIn,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: _brandBlue,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Sign In to Save',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onDismiss,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(
                Ionicons.close,
                size: 16,
                color: const Color(0xFF92400E).withValues(alpha: 0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// GRATITUDE BENEFITS BANNER — dismissible onboarding prompt
// ══════════════════════════════════════════════════════════════════════════════

class _GratitudeBenefitsBanner extends StatelessWidget {
  final VoidCallback onDismiss;

  const _GratitudeBenefitsBanner({required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_gratitudeLight, Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _gratitudeColor.withValues(alpha: 0.2),
          width: 1.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Ionicons.sparkles_outline, size: 18, color: _gratitudeColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Why Gratitude?',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _gratitudeColor,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Practicing gratitude can improve your mood, reduce '
                  'stress, and increase overall happiness. Taking a few '
                  'moments each day to notice the good helps rewire your '
                  'brain for positivity.',
                  style: TextStyle(
                    fontSize: 12,
                    color: _textPrimary,
                    height: 1.45,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Write what you\'re thankful for — big or small.',
                  style: TextStyle(
                    fontSize: 11,
                    color: _textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onDismiss,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(
                Ionicons.close,
                size: 16,
                color: _textSecondary.withValues(alpha: 0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// WRITE SCREEN
// ══════════════════════════════════════════════════════════════════════════════

class _WriteScreen extends StatefulWidget {
  final String type;
  final List<Entry> entries;
  final List<Entry> trash;
  final void Function(Entry) onAddEntry;
  final void Function(Entry) onUpdateEntry;
  final void Function(Entry) onMoveToTrash;
  final void Function(Entry) onRestore;
  final void Function(Entry) onPermanentDelete;
  final VoidCallback onPurgeExpired;

  const _WriteScreen({
    required this.type,
    required this.entries,
    required this.trash,
    required this.onAddEntry,
    required this.onUpdateEntry,
    required this.onMoveToTrash,
    required this.onRestore,
    required this.onPermanentDelete,
    required this.onPurgeExpired,
  });

  @override
  State<_WriteScreen> createState() => _WriteScreenState();
}

class _WriteScreenState extends State<_WriteScreen> {
  final _controller = TextEditingController();
  final _freeWriteCtrl = TextEditingController();
  final List<TextEditingController> _gratCtrl = [
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];

  bool _showPrompt = true;
  bool _showGuideBanner = true;
  int _promptIndex = 0;
  bool _hasText = false;
  GratWriteMode _gratMode = GratWriteMode.guided;

  bool get _isJournal => widget.type == 'journal';
  Color get _color => _isJournal ? _journalColor : _gratitudeColor;
  Color get _bgColor => _isJournal ? _journalLight : _gratitudeLight;

  List<Entry> get _myEntries =>
      widget.entries.where((e) => e.type == widget.type).toList();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
    _freeWriteCtrl.addListener(_onTextChanged);
    for (final c in _gratCtrl) {
      c.addListener(_onTextChanged);
    }
  }

  void _onTextChanged() {
    bool has;
    if (_isJournal) {
      has = _controller.text.trim().isNotEmpty;
    } else if (_gratMode == GratWriteMode.freeWrite) {
      has = _freeWriteCtrl.text.trim().isNotEmpty;
    } else {
      has = _gratCtrl.any((c) => c.text.trim().isNotEmpty);
    }
    if (has != _hasText) setState(() => _hasText = has);
  }

  @override
  void dispose() {
    _controller.dispose();
    _freeWriteCtrl.dispose();
    for (final c in _gratCtrl) {
      c.dispose();
    }
    super.dispose();
  }

  Future<bool> _confirmLeave() async {
    if (!_hasText) return true;
    final result = await DialogUtils.showCustomDialog(
      context: context,
      title: 'Discard Entry?',
      message: 'You have written something. Are you sure you want to discard it?',
      confirmLabel: 'Discard',
      confirmColor: AppTheme.errorRed,
      icon: Ionicons.trash_outline,
      iconColor: AppTheme.errorRed,
    );
    return result ?? false;
  }

  void _nextPrompt() {
    setState(() => _promptIndex = (_promptIndex + 1) % _journalPrompts.length);
    HapticFeedback.selectionClick();
  }

  void _saveEntry() {
    if (!_hasText) return;
    HapticFeedback.mediumImpact();

    final Entry entry;
    if (_isJournal) {
      entry = Entry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: _controller.text.trim(),
        timestamp: DateTime.now(),
        type: 'journal',
      );
      _controller.clear();
    } else if (_gratMode == GratWriteMode.freeWrite) {
      final text = _freeWriteCtrl.text.trim();
      entry = Entry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: text,
        timestamp: DateTime.now(),
        type: 'gratitude',
        gratitudeLines: [text],
      );
      _freeWriteCtrl.clear();
    } else {
      final lines =
          _gratCtrl
              .map((c) => c.text.trim())
              .where((t) => t.isNotEmpty)
              .toList();
      entry = Entry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: lines.join('\n'),
        timestamp: DateTime.now(),
        type: 'gratitude',
        gratitudeLines: lines,
      );
      for (final c in _gratCtrl) {
        c.clear();
      }
    }

    widget.onAddEntry(entry);
    setState(() {});
    FocusScope.of(context).unfocus();
    _showToast('Entry saved');
  }

  void _showToast(String msg) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
        backgroundColor: const Color(0xFF2D3142),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showUndoToast(Entry entry) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Moved to trash',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
            GestureDetector(
              onTap: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                widget.onRestore(entry);
                setState(() {});
              },
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  'UNDO',
                  style: TextStyle(
                    color: _brandBlue,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF2D3142),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _openEntry(Entry entry) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => _EntryDetailScreen(
              entry: entry,
              color: _color,
              bgColor: _bgColor,
              onUpdate: (e) {
                widget.onUpdateEntry(e);
                setState(() {});
              },
              onDelete: (e) {
                widget.onMoveToTrash(e);
                setState(() {});
                _showUndoToast(e);
              },
            ),
      ),
    );
  }

  void _openHistory() {
    widget.onPurgeExpired();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => _HistoryScreen(
              type: widget.type,
              entries: widget.entries,
              trash: widget.trash,
              color: _color,
              bgColor: _bgColor,
              onUpdate: (e) {
                widget.onUpdateEntry(e);
                setState(() {});
              },
              onMoveToTrash: (e) {
                widget.onMoveToTrash(e);
                setState(() {});
              },
              onRestore: (e) {
                widget.onRestore(e);
                setState(() {});
              },
              onPermanentDelete: widget.onPermanentDelete,
              onPurgeExpired: widget.onPurgeExpired,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recent = _myEntries.take(3).toList();
    final totalCount = _myEntries.length;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _confirmLeave();
        if (shouldPop && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: _bgPage,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _WriteHeader(
                isJournal: _isJournal,
                color: _color,
                onBack: () async {
                  if (await _confirmLeave() && context.mounted) {
                    Navigator.pop(context);
                  }
                },
              ),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
                  children: [
                    // Journal writing prompt
                    if (_isJournal && _showPrompt) ...[
                      _PromptCard(
                        prompt: _journalPrompts[_promptIndex],
                        color: _color,
                        bgColor: _bgColor,
                        onRefresh: _nextPrompt,
                        onDismiss: () => setState(() => _showPrompt = false),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Gratitude guidance banner
                    if (!_isJournal && _showGuideBanner) ...[
                      _GratitudeBenefitsBanner(
                        onDismiss:
                            () => setState(() => _showGuideBanner = false),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Gratitude mode toggle
                    if (!_isJournal) ...[
                      _GratModeToggle(
                        mode: _gratMode,
                        color: _color,
                        onChanged: (m) {
                          setState(() => _gratMode = m);
                          _onTextChanged();
                        },
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Input card
                    if (_isJournal)
                      _JournalInputCard(controller: _controller, color: _color)
                    else if (_gratMode == GratWriteMode.freeWrite)
                      _JournalInputCard(
                        controller: _freeWriteCtrl,
                        color: _color,
                      )
                    else
                      _GratitudeInputCard(
                        controllers: _gratCtrl,
                        color: _color,
                        bgColor: _bgColor,
                      ),

                    const SizedBox(height: 20),
                    _SaveButton(
                      enabled: _hasText,
                      color: _color,
                      onTap: _saveEntry,
                    ),
                    const SizedBox(height: 32),
                    _ViewHistorySection(onPressed: _openHistory),

                    if (recent.isNotEmpty) ...[
                      const SizedBox(height: 32),
                      _SectionHeader(
                        title: 'Recent Entries',
                        count: totalCount,
                        color: _color,
                        showSeeAll: totalCount > 3,
                        onSeeAll: _openHistory,
                      ),
                      const SizedBox(height: 12),
                      ...recent.map(
                        (e) => _EntryCard(
                          entry: e,
                          color: _color,
                          bgColor: _bgColor,
                          onTap: () => _openEntry(e),
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 40),
                      _EmptyState(isJournal: _isJournal, color: _color),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ViewHistorySection extends StatelessWidget {
  final VoidCallback onPressed;
  const _ViewHistorySection({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton.icon(
        onPressed: onPressed,
        icon: const Icon(Ionicons.archive_outline, size: 16),
        label: const Text(
          'View History & Trash',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        style: TextButton.styleFrom(
          foregroundColor: _brandBlue,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// GRATITUDE MODE TOGGLE — Guided vs Free Write
// ══════════════════════════════════════════════════════════════════════════════

class _GratModeToggle extends StatelessWidget {
  final GratWriteMode mode;
  final Color color;
  final ValueChanged<GratWriteMode> onChanged;

  const _GratModeToggle({
    required this.mode,
    required this.color,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _tab('Guided', GratWriteMode.guided),
          const SizedBox(width: 4),
          _tab('Free Write', GratWriteMode.freeWrite),
        ],
      ),
    );
  }

  Widget _tab(String label, GratWriteMode m) {
    final active = mode == m;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onChanged(m);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow:
                active
                    ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.1),
                        blurRadius: 4,
                      ),
                    ]
                    : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                m == GratWriteMode.guided
                    ? Ionicons.list_outline
                    : Ionicons.create_outline,
                size: 14,
                color: active ? color : _textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: active ? color : _textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// WRITE HEADER
// ══════════════════════════════════════════════════════════════════════════════

class _WriteHeader extends StatelessWidget {
  final bool isJournal;
  final Color color;
  final VoidCallback onBack;

  const _WriteHeader({
    required this.isJournal,
    required this.color,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -10,
            top: -10,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 16, 20),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(
                    Ionicons.chevron_back,
                    color: Colors.white,
                    size: 22,
                  ),
                  onPressed: onBack,
                ),
                const SizedBox(width: 4),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isJournal ? 'Journal' : 'Gratitude',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      isJournal
                          ? 'Write freely · No judgment'
                          : 'Notice the good around you',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.7),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// PROMPT CARD
// ══════════════════════════════════════════════════════════════════════════════

class _PromptCard extends StatelessWidget {
  final String prompt;
  final Color color;
  final Color bgColor;
  final VoidCallback onRefresh;
  final VoidCallback onDismiss;

  const _PromptCard({
    required this.prompt,
    required this.color,
    required this.bgColor,
    required this.onRefresh,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.15), width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Ionicons.bulb_outline, size: 17, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Writing Prompt',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: color,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  prompt,
                  style: const TextStyle(
                    fontSize: 13,
                    color: _textPrimary,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Column(
            children: [
              GestureDetector(
                onTap: onDismiss,
                child: Icon(
                  Ionicons.close,
                  size: 16,
                  color: _textSecondary.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: onRefresh,
                child: Icon(Ionicons.refresh_outline, size: 16, color: color),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// JOURNAL INPUT CARD
// FIX: Removed the accent strip (was the "line" artifact), added proper
// internal padding so text doesn't start at the far corner,
// removed double-border by setting all TextField borders to InputBorder.none.
// ══════════════════════════════════════════════════════════════════════════════

class _JournalInputCard extends StatelessWidget {
  final TextEditingController controller;
  final Color color;

  const _JournalInputCard({required this.controller, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(color: color.withValues(alpha: 0.15), width: 1.5),
      ),
      // FIX: Proper padding on all sides so text has room to breathe.
      padding: const EdgeInsets.all(16),
      child: TextField(
        controller: controller,
        maxLines: 8,
        minLines: 6,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        style: const TextStyle(fontSize: 15, height: 1.65, color: _textPrimary),
        decoration: InputDecoration(
          hintText: "What's on your mind today...",
          hintStyle: TextStyle(
            color: Colors.grey[400],
            fontStyle: FontStyle.italic,
            fontSize: 15,
          ),
          // FIX: All border states set to none so no second border appears
          // when the field is focused or in any other state.
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          filled: false,
          isDense: true,
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// GRATITUDE INPUT CARD
// ══════════════════════════════════════════════════════════════════════════════

class _GratitudeInputCard extends StatelessWidget {
  final List<TextEditingController> controllers;
  final Color color;
  final Color bgColor;

  const _GratitudeInputCard({
    required this.controllers,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    final hints = [
      'A person in my life...',
      'Something that happened today...',
      'Something I often take for granted...',
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(color: color.withValues(alpha: 0.15), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Text(
              'Today I am grateful for...',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: color,
                letterSpacing: 0.2,
              ),
            ),
          ),
          ...List.generate(3, (i) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '${i + 1}',
                            style: TextStyle(
                              fontSize: 12,
                              color: color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: controllers[i],
                          textCapitalization: TextCapitalization.sentences,
                          style: const TextStyle(
                            fontSize: 15,
                            color: _textPrimary,
                            height: 1.4,
                          ),
                          decoration: InputDecoration(
                            hintText: hints[i],
                            hintStyle: TextStyle(
                              color: Colors.grey[400],
                              fontStyle: FontStyle.italic,
                              fontSize: 13,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < 2)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Divider(
                      height: 1,
                      color: color.withValues(alpha: 0.08),
                    ),
                  ),
              ],
            );
          }),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// SAVE BUTTON
// ══════════════════════════════════════════════════════════════════════════════

class _SaveButton extends StatelessWidget {
  final bool enabled;
  final Color color;
  final VoidCallback onTap;

  const _SaveButton({
    required this.enabled,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 52,
      decoration: BoxDecoration(
        color: enabled ? color : const Color(0xFFE8EAF0),
        borderRadius: BorderRadius.circular(16),
        boxShadow:
            enabled
                ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ]
                : [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Ionicons.checkmark_circle_outline,
                  size: 18,
                  color: enabled ? Colors.white : Colors.grey[400],
                ),
                const SizedBox(width: 8),
                Text(
                  'Save Entry',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: enabled ? Colors.white : Colors.grey[400],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// SECTION HEADER
// ══════════════════════════════════════════════════════════════════════════════

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;
  final Color color;
  final bool showSeeAll;
  final VoidCallback onSeeAll;

  const _SectionHeader({
    required this.title,
    required this.count,
    required this.color,
    required this.showSeeAll,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 18,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: _textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
        const Spacer(),
        if (showSeeAll)
          GestureDetector(
            onTap: onSeeAll,
            child: Text(
              'See All',
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// ENTRY CARD
// ══════════════════════════════════════════════════════════════════════════════

class _EntryCard extends StatelessWidget {
  final Entry entry;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  const _EntryCard({
    required this.entry,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isJournal = entry.type == 'journal';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: color.withValues(alpha: 0.08),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              children: [
                Positioned(
                  right: -10,
                  bottom: -10,
                  child: Icon(
                    isJournal ? Ionicons.book_outline : Ionicons.heart_outline,
                    size: 64,
                    color: color.withValues(alpha: 0.045),
                  ),
                ),
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 4,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.5),
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(18),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 16, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: bgColor,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                DateFormat(
                                  'EEE, MMM d · h:mm a',
                                ).format(entry.timestamp),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: color.withValues(alpha: 0.8),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              entry.displayContent,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                color: _textPrimary,
                                fontWeight: FontWeight.w500,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Ionicons.chevron_forward,
                        size: 14,
                        color: Colors.grey[400],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// EMPTY STATE
// ══════════════════════════════════════════════════════════════════════════════

class _EmptyState extends StatelessWidget {
  final bool isJournal;
  final Color color;

  const _EmptyState({required this.isJournal, required this.color});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isJournal ? Ionicons.book_outline : Ionicons.heart_outline,
              size: 30,
              color: color.withValues(alpha: 0.4),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isJournal ? 'Your story begins here.' : 'Notice the good.',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Colors.grey[500],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isJournal
                ? 'Write your first journal entry above.'
                : 'Add your first gratitude note above.',
            style: TextStyle(fontSize: 12, color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// ENTRY DETAIL / EDIT SCREEN
// FIX: Single container border only — no double-border on edit.
// FIX: Top padding accounts for notch height.
// FIX: Discard changes confirmation before leaving edit mode.
// ══════════════════════════════════════════════════════════════════════════════

class _EntryDetailScreen extends StatefulWidget {
  final Entry entry;
  final Color color;
  final Color bgColor;
  final void Function(Entry) onUpdate;
  final void Function(Entry) onDelete;

  const _EntryDetailScreen({
    required this.entry,
    required this.color,
    required this.bgColor,
    required this.onUpdate,
    required this.onDelete,
  });

  @override
  State<_EntryDetailScreen> createState() => _EntryDetailScreenState();
}

class _EntryDetailScreenState extends State<_EntryDetailScreen> {
  late final TextEditingController _ctrl;
  late final List<TextEditingController> _gratCtrl;
  bool _isEditing = false;
  bool _hasChanges = false;

  late bool _isFreeWrite;

  bool get _isJournal => widget.entry.type == 'journal';

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.entry.content);
    _ctrl.addListener(_checkChanges);

    // Detect if Free Write: gratitude type and either empty or only 1 line
    _isFreeWrite =
        !_isJournal &&
        (widget.entry.gratitudeLines.isEmpty ||
            widget.entry.gratitudeLines.length == 1);

    final lines =
        widget.entry.gratitudeLines.isNotEmpty
            ? widget.entry.gratitudeLines
            : widget.entry.content.split('\n');

    _gratCtrl = List.generate(3, (i) {
      final c = TextEditingController(text: i < lines.length ? lines[i] : '');
      c.addListener(_checkChanges);
      return c;
    });
  }

  void _checkChanges() {
    final bool changed;
    if (_isJournal) {
      changed = _ctrl.text.trim() != widget.entry.content.trim();
    } else {
      final current = _gratCtrl
          .map((c) => c.text.trim())
          .where((t) => t.isNotEmpty)
          .join('\n');
      changed = current != widget.entry.content.trim();
    }
    if (changed != _hasChanges) setState(() => _hasChanges = changed);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    for (final c in _gratCtrl) {
      c.dispose();
    }
    super.dispose();
  }

  Future<bool> _confirmLeave() async {
    if (!_isEditing || !_hasChanges) return true;
    final result = await DialogUtils.showCustomDialog(
      context: context,
      title: 'Discard Changes?',
      message: 'You have unsaved changes. They will be lost.',
      confirmLabel: 'Discard',
      confirmColor: AppTheme.errorRed,
      icon: Ionicons.trash_outline,
      iconColor: AppTheme.errorRed,
    );
    return result ?? false;
  }

  void _saveChanges() {
    if (_isJournal) {
      widget.entry.content = _ctrl.text.trim();
    } else {
      final lines =
          _gratCtrl
              .map((c) => c.text.trim())
              .where((t) => t.isNotEmpty)
              .toList();
      widget.entry.content = lines.join('\n');
      widget.entry.gratitudeLines = lines;
    }
    widget.onUpdate(widget.entry);
    setState(() {
      _isEditing = false;
      _hasChanges = false;
    });
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Changes saved',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        backgroundColor: widget.color,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _confirmLeave();
        if (shouldPop && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: _bgPage,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ── Top bar with notch padding ──
              Container(
                color: Colors.white,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 4, 8, 12),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(
                              Ionicons.chevron_back,
                              color: _textPrimary,
                            ),
                            onPressed: () async {
                              if (await _confirmLeave() && context.mounted) {
                                Navigator.pop(context);
                              }
                            },
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _isJournal
                                      ? 'Journal Entry'
                                      : 'Gratitude Note',
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: _textPrimary,
                                  ),
                                ),
                                Text(
                                  DateFormat(
                                    'EEEE, MMMM d · h:mm a',
                                  ).format(widget.entry.timestamp),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[500],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Edit / Save / Cancel
                          if (!_isEditing)
                            IconButton(
                              icon: Icon(
                                Ionicons.create_outline,
                                color: widget.color,
                              ),
                              onPressed:
                                  () => setState(() => _isEditing = true),
                              tooltip: 'Edit',
                            )
                          else ...[
                            if (_hasChanges)
                              TextButton(
                                onPressed: _saveChanges,
                                child: Text(
                                  'Save',
                                  style: TextStyle(
                                    color: widget.color,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            IconButton(
                              icon: Icon(
                                Ionicons.close_outline,
                                color: Colors.grey[500],
                              ),
                              onPressed: () async {
                                if (_hasChanges) {
                                  final discard = await DialogUtils.showCustomDialog(
                                    context: context,
                                    title: 'Discard Changes?',
                                    message: 'Unsaved changes will be lost.',
                                    confirmLabel: 'Discard',
                                    confirmColor: AppTheme.errorRed,
                                    icon: Ionicons.trash_outline,
                                    iconColor: AppTheme.errorRed,
                                  );
                                  if (discard == true) {
                                    // Reset controllers to original content.
                                    _ctrl.text = widget.entry.content;
                                    final lines =
                                        widget.entry.gratitudeLines.isNotEmpty
                                            ? widget.entry.gratitudeLines
                                            : widget.entry.content.split('\n');
                                    for (int i = 0; i < _gratCtrl.length; i++) {
                                      _gratCtrl[i].text =
                                          i < lines.length ? lines[i] : '';
                                    }
                                    setState(() {
                                      _isEditing = false;
                                      _hasChanges = false;
                                    });
                                  }
                                } else {
                                  setState(() => _isEditing = false);
                                }
                              },
                              tooltip: 'Cancel',
                            ),
                          ],
                          // Delete
                          IconButton(
                            icon: const Icon(
                              Ionicons.trash_outline,
                              color: AppTheme.errorRed,
                            ),
                            onPressed: _onDeletePress,
                            tooltip: 'Delete',
                          ),
                        ],
                      ),
                    ),
                    Divider(
                      height: 1,
                      color: Colors.grey.withValues(alpha: 0.12),
                    ),
                  ],
                ),
              ),

              // ── Content ──
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      // FIX: Single border only. No double-border —
                      // TextField borders are all InputBorder.none below.
                      border: Border.all(
                        color:
                            _isEditing
                                ? widget.color.withValues(alpha: 0.4)
                                : Colors.grey.withValues(alpha: 0.1),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _isJournal
                            ? TextField(
                              controller: _ctrl,
                              enabled: _isEditing,
                              maxLines: null,
                              keyboardType: TextInputType.multiline,
                              textCapitalization: TextCapitalization.sentences,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 1.7,
                                color: _textPrimary,
                              ),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                disabledBorder: InputBorder.none,
                                filled: false,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                            )
                            : _buildGratitudeDetail(),

                        // Suble "Move to Trash" button at the bottom of the card
                        if (!_isEditing) ...[
                          const SizedBox(height: 32),
                          Center(
                            child: TextButton.icon(
                              onPressed: _onDeletePress,
                              icon: const Icon(
                                Ionicons.trash_outline,
                                size: 16,
                              ),
                              label: const Text(
                                'Move to Trash',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: AppTheme.errorRed.withValues(
                                  alpha: 0.7,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                              ),
                            ),
                          ),
                        ],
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

  void _onDeletePress() {
    DialogUtils.showCustomDialog(
      context: context,
      title: 'Move to Trash?',
      message: 'Auto-deleted after $_trashRetentionDays days.',
      confirmLabel: 'Trash',
      confirmColor: AppTheme.errorRed,
      icon: Ionicons.trash_outline,
      iconColor: AppTheme.errorRed,
    ).then((confirmed) {
      if (confirmed == true && mounted) {
        final deleteCb = widget.onDelete;
        final currentEntry = widget.entry;

        Navigator.pop(context); // Close detail screen

        // The parent callback remains valid after the detail route closes.
        deleteCb(currentEntry);
      }
    });
  }

  Widget _buildGratitudeDetail() {
    if (_isFreeWrite) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'I am grateful for...',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: widget.color,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            enabled: _isEditing,
            maxLines: null,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(
              fontSize: 15,
              height: 1.6,
              color: _textPrimary,
            ),
            decoration: const InputDecoration(
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              filled: false,
              isDense: true,
              contentPadding: EdgeInsets.zero,
              hintText: 'What are you grateful for?',
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'I am grateful for...',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: widget.color,
          ),
        ),
        const SizedBox(height: 12),
        ...List.generate(3, (i) {
          final c = _gratCtrl[i];
          if (!_isEditing && c.text.trim().isEmpty) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: widget.color.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        fontSize: 12,
                        color: widget.color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: c,
                    enabled: _isEditing,
                    maxLines: null,
                    textCapitalization: TextCapitalization.sentences,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      color: _textPrimary,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      filled: false,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// HISTORY SCREEN
// FIX: _purgeExpired() is called via addPostFrameCallback in initState
// so it never triggers setState() during the build phase.
// ══════════════════════════════════════════════════════════════════════════════

class _HistoryScreen extends StatefulWidget {
  final String type;
  final List<Entry> entries;
  final List<Entry> trash;
  final Color color;
  final Color bgColor;
  final void Function(Entry) onUpdate;
  final void Function(Entry) onMoveToTrash;
  final void Function(Entry) onRestore;
  final void Function(Entry) onPermanentDelete;
  final VoidCallback onPurgeExpired;

  const _HistoryScreen({
    required this.type,
    required this.entries,
    required this.trash,
    required this.color,
    required this.bgColor,
    required this.onUpdate,
    required this.onMoveToTrash,
    required this.onRestore,
    required this.onPermanentDelete,
    required this.onPurgeExpired,
  });

  @override
  State<_HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<_HistoryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  List<Entry> get _active =>
      widget.entries.where((e) => e.type == widget.type).toList();

  List<Entry> get _trashed =>
      widget.trash.where((e) => e.type == widget.type).toList();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    // FIX: Defer the purge call to after the first frame so we never
    // call setState() during the build phase. This eliminates the
    // "setState() called during build" red screen error entirely.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onPurgeExpired();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openEntry(Entry entry) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => _EntryDetailScreen(
              entry: entry,
              color: widget.color,
              bgColor: widget.bgColor,
              onUpdate: (e) {
                widget.onUpdate(e);
                setState(() {});
              },
              onDelete: (e) {
                widget.onMoveToTrash(e);
                setState(() {});
                _showUndoToast(e);
              },
            ),
      ),
    );
  }

  void _showUndoToast(Entry entry) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Moved to trash',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            GestureDetector(
              onTap: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                widget.onRestore(entry);
                setState(() {});
              },
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  'UNDO',
                  style: TextStyle(
                    color: _brandBlue,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF333333),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _confirmPermanentDelete(Entry entry) {
    DialogUtils.showCustomDialog(
      context: context,
      title: 'Delete Permanently?',
      message: 'This cannot be undone.',
      confirmLabel: 'Delete Forever',
      confirmColor: AppTheme.errorRed,
      icon: Ionicons.trash_outline,
      iconColor: AppTheme.errorRed,
    ).then((confirmed) {
      if (confirmed == true) {
        widget.onPermanentDelete(entry);
        setState(() {});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: widget.bgColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              color: Colors.white,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Ionicons.chevron_back,
                            color: _textPrimary,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Text(
                          widget.type == 'journal'
                              ? 'Journal History'
                              : 'Gratitude History',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: _textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TabBar(
                    controller: _tabController,
                    labelColor: widget.color,
                    unselectedLabelColor: Colors.grey,
                    indicatorColor: widget.color,
                    indicatorWeight: 2.5,
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                    tabs: [
                      Tab(text: 'All (${_active.length})'),
                      Tab(text: 'Trash (${_trashed.length})'),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // ── Active entries ──
                  _active.isEmpty
                      ? _EmptyState(
                        isJournal: widget.type == 'journal',
                        color: widget.color,
                      )
                      : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
                        itemCount: _active.length,
                        itemBuilder:
                            (_, i) => _EntryCard(
                              entry: _active[i],
                              color: widget.color,
                              bgColor: widget.bgColor,
                              onTap: () => _openEntry(_active[i]),
                            ),
                      ),

                  // ── Trash ──
                  _trashed.isEmpty
                      ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Ionicons.trash_outline,
                              size: 52,
                              color: Colors.grey[300],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Trash is empty',
                              style: TextStyle(
                                color: Colors.grey[500],
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Entries auto-delete after $_trashRetentionDays days.',
                              style: TextStyle(
                                color: Colors.grey[400],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      )
                      : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
                        itemCount: _trashed.length,
                        itemBuilder: (_, i) {
                          final entry = _trashed[i];
                          final daysLeft = (_trashRetentionDays -
                                  DateTime.now()
                                      .difference(entry.deletedAt!)
                                      .inDays)
                              .clamp(0, _trashRetentionDays);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: Colors.grey.withValues(alpha: 0.1),
                                  width: 1.5,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        12,
                                        16,
                                        10,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: AppTheme.errorRed
                                                      .withValues(alpha: 0.08),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  'Deletes in $daysLeft day${daysLeft == 1 ? '' : 's'}',
                                                  style: const TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppTheme.errorRed,
                                                  ),
                                                ),
                                              ),
                                              const Spacer(),
                                              Text(
                                                DateFormat(
                                                  'MMM d',
                                                ).format(entry.timestamp),
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey[400],
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            entry.displayContent,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: _textPrimary.withValues(
                                                alpha: 0.55,
                                              ),
                                              height: 1.4,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Divider(
                                      height: 1,
                                      color: Colors.grey.withValues(
                                        alpha: 0.08,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextButton.icon(
                                            onPressed: () {
                                              widget.onRestore(entry);
                                              setState(() {});
                                            },
                                            icon: const Icon(
                                              Ionicons.refresh_outline,
                                              size: 15,
                                            ),
                                            label: const Text('Restore'),
                                            style: TextButton.styleFrom(
                                              foregroundColor: widget.color,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          width: 1,
                                          height: 24,
                                          color: Colors.grey.withValues(
                                            alpha: 0.15,
                                          ),
                                        ),
                                        Expanded(
                                          child: TextButton.icon(
                                            onPressed:
                                                () => _confirmPermanentDelete(
                                                  entry,
                                                ),
                                            icon: const Icon(
                                              Ionicons.trash_outline,
                                              size: 15,
                                            ),
                                            label: const Text('Delete'),
                                            style: TextButton.styleFrom(
                                              foregroundColor:
                                                  AppTheme.errorRed,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


